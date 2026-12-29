"""Sprite frames of DKC2 (GBA) made into sprite frames of the DKC1 (GBC) engine.

The 15 colours of a GBA palette become the few of the Game Boy Color by way of letters: every GBA colour gets a letter
(sprites_table.LETTERS), and every object palette holds three letters. A frame then goes through three steps:

  shrink   the picture in letters, one per pixel, at the size of the GBA's: the first game's own sprites are that big
           too. A few pictures are made smaller; there a pixel takes the letter that covers most of it, and letters can
           weigh more (dark lines, eyes) so that small features survive.
  cover    as few 8x16 sprites as possible over the opaque pixels, each in the palette that suits it. Where one palette
           is not enough, a further sprite takes over the pixels it can show better. No pixel is drawn by two sprites:
           the engine reverses the drawing order on every other frame, so overlapping ones would flicker.
  encode   the 2bpp tiles and the (dx, dy[, palette]) list that DrawSpriteFrame reads.

Positions are relative to the object, as on the GBA: y = -1 is the row of pixels that stands on the ground.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "..", "tools"))
import anims  # noqa: E402
from common import load, u16  # noqa: E402
from decompress import Archive, decompress  # noqa: E402

# Costs of the cover, in "wrong pixels" (a pixel shown in a neighbouring colour costs about 1).
SPRITE_COST = 8.0       # what one more sprite must be worth
LOST_COST = 0.9         # an opaque pixel left out
STRONG = 3.5            # times as wrong is a pixel of a "strong" letter in another colour


class Gba:
    """The sprite banks of the GBA ROM, unpacked when asked for."""

    def __init__(self, ver="us"):
        self.d = load(ver)
        self.ar = Archive(self.d)
        self.banks = {}

    def bank(self, i):
        if i not in self.banks:
            raw = decompress(self.d, self.ar.types[1][i])
            self.banks[i] = (anims.parse_bank(raw), u16(raw, 0))
        return self.banks[i]

    def palette(self, i):
        """16 colours of 0-31 per channel."""
        return [tuple(v >> 3 for v in c[:3]) for c in anims.palette(self.d, self.ar, i)]

    def pixels(self, bank, anim, frame):
        """{(x, y): colour index} relative to the sprite's origin. The first piece is in front, as in OAM."""
        out = {}
        f = self.bank(bank)[0][anim][frame]
        x = y = t = 0
        data = f["tiles"]
        for dx, dy, _, attr in f["pieces"]:
            x += dx
            y += dy
            w, h = anims.OAM_SIZES[(attr >> 2) & 3, attr & 3]
            for ty in range(h // 8):
                for tx in range(w // 8):
                    tile = data[32 * t:32 * t + 32]
                    t += 1
                    for k, b in enumerate(tile):
                        for half, v in ((0, b & 15), (1, b >> 4)):
                            if v:
                                out.setdefault((x + tx * 8 + (k & 3) * 2 + half, y + ty * 8 + (k >> 2)), v)
        return out


def luma(c):
    return 0.30 * c[0] + 0.55 * c[1] + 0.15 * c[2]


def distance(a, b):
    """How wrong colour b looks where a should be: 0 for the same, about 1 for a visibly different one."""
    dl = (luma(a) - luma(b)) / 31
    dr, dg, db = ((p - q) / 31 for p, q in zip(a, b))
    return min(2.0, 4 * dl * dl + 1.2 * (0.3 * dr * dr + 0.55 * dg * dg + 0.15 * db * db) ** 0.5)


class Look:
    """How a group of frames is drawn. colours: {letter: (r, g, b)}; palettes: three letters each, colours 1-3;
    tags: the byte added per sprite for each palette (see encode), or None for plain (dx, dy) lists."""

    def __init__(self, colours, palettes, tags=None, threshold=4, scale=1.0, sprite_cost=None, line=6,
                 outline=False, last=None, scales=None, luma=(), strong=""):
        self.colours = colours
        self.palettes = palettes
        self.tags = tags
        self.threshold = threshold
        self.scale = scale
        self.sprite_cost = sprite_cost or SPRITE_COST
        self.outline = outline
        self.scales = scales                                     # see scaly(); luma: brightness of the GBA's colours, 0-1
        self.luma = luma
        self.last = last                                         # number of a palette whose sprites come last
        self.line = line                                         # how many sprites may share a line, if possible
        # per palette and letter: the colour number to use, and how wrong it is
        self.index = np.zeros((len(palettes), 128), np.uint8)
        self.cost = np.zeros((len(palettes), 128))
        for p, pal in enumerate(palettes):
            for ch in colours:
                d = [0 if ch == q else 0.35 + distance(colours[ch], colours[q]) for q in pal]
                k = min(range(3), key=d.__getitem__)
                self.index[p, ord(ch)] = k + 1
                self.cost[p, ord(ch)] = d[k] * (STRONG if ch in strong else 1)
        self.strong = strong                                     # letters that must keep their colour

    def key(self):
        return repr((sorted(self.colours.items()), self.palettes, self.tags, self.threshold, self.scale,
                     self.sprite_cost, self.line, self.outline, self.scales, self.luma) + ((self.strong,) if self.strong else ()))


def shrink(px, letters, weight, threshold=4, scale=1.0):
    """{(x, y): letter} of a GBA picture, scale times as big. letters: what GBA colours 1-15 become. At scale 1 every
    pixel just gets its letter."""
    if scale == 1.0:
        return drop_specks({p: letters[v - 1] for p, v in px.items() if letters[v - 1] != "."})
    votes = {}
    k = 1 / scale
    n = 4                                                        # samples per GBA pixel and direction
    unit = 9.0 / (n * n * k * k)                                 # a GBC pixel that is fully covered gets 9
    for (x, y), v in px.items():
        ch = letters[v - 1]
        if ch == ".":
            continue
        w = weight.get(v, 1.0) * unit
        xs = [int(np.floor((x + (i + 0.5) / n) / k)) for i in range(n)]
        ys = [int(np.floor((y + (i + 0.5) / n) / k)) for i in range(n)]
        for a in xs:
            for b in ys:
                s = votes.setdefault((a, b), [0, {}])
                s[0] += unit
                s[1][ch] = s[1].get(ch, 0) + w
    limit = threshold - 1e-6
    out = {p: max(sorted(v), key=v.get) for p, (n, v) in votes.items() if n >= limit}
    # A thin line that falls between two pixels may miss the threshold twice: take a weaker pixel where it joins parts
    # that would not touch otherwise (tails, whiskers, ropes).
    ring = [(0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1)]
    for p, (n, v) in sorted(votes.items(), key=lambda t: -t[1][0]):
        if p in out or n < limit - 1.6:
            continue
        on = [(p[0] + dx, p[1] + dy) in out for dx, dy in ring]
        if sum(on) >= 2 and sum(on[i] and not on[i - 1] and not on[i - 2] for i in range(8)) >= 2:
            out[p] = max(sorted(v), key=v.get)
    return drop_specks(out)


def scaly(px, letters, look):
    """{(x, y): letter} of a picture as the first game shades its Kritters and animals: no dark line around it, the edge
    is the body's middle colour; dark in the folds; the light in short rows of specks, like scales. look.scales has for
    each digit in letters the three colours of that part from dark to light, and the brightness below which it is dark
    and above which it is light. The other letters stand for themselves. "eye": (GBA colour of the eye, colour of the
    pupil, which looks to the right)."""
    level = {}
    for (x, y), v in px.items():
        part = letters[v - 1]
        if part in look.scales:
            near = [look.luma[px[q]] for dx in range(-2, 3) for dy in range(-2, 3) if (q := (x + dx, y + dy)) in px
                    and (letters[px[q] - 1] == part or letters[px[q] - 1] not in look.scales)]
            level[x, y] = 2 * look.luma[v] - sum(near) / len(near)   # sharpened
        else:
            level[x, y] = look.luma[v]
    out = {}
    for (x, y), v in px.items():
        ch = letters[v - 1]
        if ch in look.scales:
            (dark, mid, light), low, high = look.scales[ch]
            here = level[x, y]
            sides = [level[q] for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if q in px]
            if len(sides) < 4:
                ch = dark if sides and max(sides + [here]) < low else mid
            elif here > high:
                rim = level[x, y - 1] <= high or level[x - 1, y] <= high
                ch = light if (rim and (x + 2 * y) % 4) or (not rim and (x + 2 * y) % 5 == 0) else mid
            else:
                ch = dark if here < low or (here < low + 0.14 and (x + 2 * y) % 5 == 2) else mid
        if ch != ".":
            out[x, y] = ch
    if "eye" in look.scales:
        white, pupil = look.scales["eye"]
        eye = [q for q, v in px.items() if v == white]
        if len(eye) >= 6:
            x, y = max(x for x, _ in eye) - 1, round(sum(y for _, y in eye) / len(eye))
            for q in ((x, y), (x, y + 1)):
                if q in eye:
                    out[q] = pupil
    return drop_specks(out)


def outline(pic, look):
    """The picture with a line of one pixel around it, in the dark colour that goes with what it touches."""
    dark = {}
    for pal in look.palettes:
        for ch in pal:
            dark.setdefault(ch, min(pal, key=lambda c: sum(look.colours[c])))
    out = dict(pic)
    for (x, y), ch in sorted(pic.items()):
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if q not in pic:
                out[q] = dark.get(ch, pal[0])
    return out


def drop_specks(out):
    """Without the specks of one or two pixels that touch nothing: they cost a sprite each."""
    seen = set()
    for start in list(out):
        if start in seen:
            continue
        part, todo = {start}, [start]
        while todo:
            x, y = todo.pop()
            for dx in range(-2, 3):
                for dy in range(-2, 3):
                    q = (x + dx, y + dy)
                    if q in out and q not in part:
                        part.add(q)
                        todo.append(q)
        seen |= part
        if len(part) <= 2 and len(out) > 20:
            for q in part:
                del out[q]
    return out


def spans(columns, size):
    """Start positions of the fewest intervals of `size` that cover the given sorted numbers."""
    out, end = [], None
    for c in columns:
        if end is None or c >= end:
            out.append(c)
            end = c + size
    return out


def base_covers(mask):
    """Ways to cover the mask with 8x16 boxes: rows of 16 from each phase, and columns of 8 from each phase."""
    h, w = mask.shape
    found = {}
    for phase in range(16):
        boxes = []
        y = phase - 16
        while y < h:
            band = mask[max(0, y):y + 16]
            if y + 16 > 0 and band.size:
                cols = np.flatnonzero(band.any(axis=0))
                for x in spans(cols, 8):
                    rows = np.flatnonzero(mask[max(0, y):y + 16, x:x + 8].any(axis=1))
                    top = max(0, y) + rows[0]
                    # a box may slide down as far as its first pixel, which can take work from the next band
                    boxes.append((x, y if y + 16 > max(0, y) + rows[-1] else top))
            y += 16
        found[tuple(boxes)] = None
    for phase in range(8):
        boxes = []
        for x in range(phase - 8, w, 8):
            band = mask[:, max(0, x):x + 8] if x + 8 > 0 else mask[:, :0]
            if band.size:
                boxes += [(x, y) for y in spans(np.flatnonzero(band.any(axis=1)), 16)]
        found[tuple(boxes)] = None
    return list(found)


def greedy_cover(mask):
    """Another cover: always the box that starts at the topmost uncovered row and takes the most pixels."""
    left = mask.copy()
    boxes = []
    while left.any():
        y = int(np.flatnonzero(left.any(axis=1))[0])
        cols = np.flatnonzero(left[y])
        best = None
        for x in range(cols[0] - 7, cols[0] + 1):
            n = int(left[y:y + 16, max(0, x):x + 8].sum())
            if best is None or n > best[0]:
                best = (n, x)
        x = best[1]
        boxes.append((x, y))
        left[y:y + 16, max(0, x):x + 8] = False
    return tuple(boxes)


def cover(pic, look, limit=None, price=None):
    """[(x, y, palette, {(x, y): colour number})] for a picture of letters."""
    if not pic:
        return []
    x0 = min(p[0] for p in pic)
    y0 = min(p[1] for p in pic)
    w = max(p[0] for p in pic) - x0 + 1
    h = max(p[1] for p in pic) - y0 + 1
    letters = np.zeros((h, w), np.uint8)
    for (x, y), ch in pic.items():
        letters[y - y0, x - x0] = ord(ch)
    mask = letters > 0
    cost = np.stack([np.where(mask, look.cost[p][letters], 0) for p in range(len(look.palettes))])
    price = price or look.sprite_cost
    lost = LOST_COST * max(1, price / SPRITE_COST)               # pixels stay worth a sprite when sprites get dear

    def assign(boxes, pals):
        """Owner of each pixel: the box that shows it best (the earlier one if equal), and the total cost."""
        best = np.where(mask, lost + 0.35, 0.0)
        owner = np.full((h, w), -1)
        for i, ((x, y), p) in enumerate(zip(boxes, pals)):
            ys = slice(max(0, y), max(0, y + 16))
            xs = slice(max(0, x), max(0, x + 8))
            c = cost[p][ys, xs]
            take = mask[ys, xs] & (c < best[ys, xs] - 1e-9)
            best[ys, xs] = np.where(take, c, best[ys, xs])
            owner[ys, xs] = np.where(take, i, owner[ys, xs])
        return best, owner

    def box_sum(a):
        """Sum over every 8x16 box, for x from -7 and y from -15."""
        pad = np.zeros((h + 31, w + 15))
        pad[16:16 + h, 8:8 + w] = a
        s = pad.cumsum(0).cumsum(1)
        return s[16:, 8:] - s[:-16, 8:] - s[16:, :-8] + s[:-16, :-8]

    def improve(boxes):
        boxes = list(boxes)
        pals = []
        for x, y in boxes:
            sl = (slice(None), slice(max(0, y), max(0, y + 16)), slice(max(0, x), max(0, x + 8)))
            pals.append(int(np.argmin(cost[sl].sum(axis=(1, 2)))))
        total = None
        for _ in range(12):
            best, owner = assign(boxes, pals)
            now = best.sum() + price * len(boxes)
            # one more sprite
            step = None
            if limit is None or len(boxes) < limit:
                for p in range(len(look.palettes)):
                    if len(look.palettes) == 1 and best.max() < lost:
                        break
                    g = box_sum(np.maximum(0, best - cost[p]) * mask)
                    k = int(np.argmax(g))
                    y, x = divmod(k, g.shape[1])
                    if g[y, x] > price and (step is None or g[y, x] > step[0]):
                        step = (g[y, x], x - 7, y - 15, p)
            if step:
                boxes.append((step[1], step[2]))
                pals.append(step[3])
            # sprites that are no longer worth it, and palettes that suit better now
            changed = bool(step)
            i = 0
            while i < len(boxes):
                b2, p2 = boxes[:i] + boxes[i + 1:], pals[:i] + pals[i + 1:]
                cur = assign(boxes, pals)[0].sum() + price * len(boxes)
                if assign(b2, p2)[0].sum() + price * len(b2) < cur - 1e-9:
                    boxes, pals = b2, p2
                    changed = True
                    continue
                for p in range(len(look.palettes)):
                    if p != pals[i]:
                        t = pals[:i] + [p] + pals[i + 1:]
                        if assign(boxes, t)[0].sum() + price * len(boxes) < cur - 1e-9:
                            pals = t
                            changed = True
                            break
                i += 1
            total = assign(boxes, pals)[0].sum() + price * len(boxes)
            if not changed or total >= now - 1e-9 and not step:
                break
        return total, boxes, pals

    starts = base_covers(mask) + [greedy_cover(mask)]
    starts.sort(key=len)
    fewest = len(starts[0])
    starts = [s for s in starts if len(s) <= fewest + 1][:10]
    total, boxes, pals = min((improve(s) for s in starts), key=lambda r: r[0])
    owner = assign(boxes, pals)[1]
    out = []
    for i, ((x, y), p) in enumerate(zip(boxes, pals)):
        own = {}
        for yy, xx in zip(*np.nonzero(owner == i)):
            own[int(xx) + x0, int(yy) + y0] = int(look.index[p][letters[yy, xx]])
        if own:
            out.append((x + x0, y + y0, p, own))
    # from the top left, so that the offsets stay small
    out.sort(key=lambda s: (s[1], s[0]))
    return out


def encode(sprites, look):
    """(tile data, offset list, does the list have three bytes per sprite?) of a covered frame. The third byte is the
    palette: $80 + slot for one of the fixed slots 0-3, 0 for the object's own. A frame that only uses the object's
    palette has the shorter list."""
    three = look.tags is not None and any(look.tags[p] for _, _, p, _ in sprites)
    tiles = bytearray()
    offs = bytearray()
    px = py = 0
    for x, y, p, own in sprites:
        for row in range(16):
            lo = hi = 0
            for col in range(8):
                v = own.get((x + col, y + row), 0)
                lo |= (v & 1) << (7 - col)
                hi |= (v >> 1) << (7 - col)
            tiles += bytes((lo, hi))
        assert -128 <= x - px <= 127 and -128 <= y - py <= 127
        offs += bytes(((x - px) & 255, (y - py) & 255))
        if three:
            offs.append(look.tags[p])
        px, py = x, y
    return bytes(tiles), bytes(offs), three
