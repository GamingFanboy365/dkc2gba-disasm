"""Turns GBA rooms into Game Boy Color tiles: one flat picture per room, 8 palettes of 4 colours for it, and 8x8 tiles."""
import functools
import hashlib
import inspect
import itertools
import os
import pickle

import numpy as np

from sprites_lib import Gba
from levels_plants import PLANT, PLANTS

# What takes long is kept from one run to the next, by what goes in and the text of the functions that work on it
CACHE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "build", "gen", "levels_cache")


def kept(*helpers):
    """Decorator: the results of a function lie in CACHE. helpers: names of the functions that it uses"""
    def wrap(f):
        @functools.wraps(f)
        def call(*args, **named):
            key = hashlib.sha1(repr([globals()[h] if h.isupper() else inspect.getsource(globals()[h]) for h in helpers]).encode())
            key.update(inspect.getsource(f).encode())
            for a in [*args, *sorted(named.items())]:
                key.update(repr((a.shape, a.dtype)).encode() + np.ascontiguousarray(a).tobytes() if isinstance(a, np.ndarray)
                           else repr(a).encode())
            path = os.path.join(CACHE, "%s_%s.pickle" % (f.__name__, key.hexdigest()))
            if os.path.exists(path):
                os.utime(path)          # levels_convert.py takes away those that were not used for long
                return pickle.load(open(path, "rb"))
            out = f(*args, **named)
            os.makedirs(CACHE, exist_ok=True)
            with open(path + ".%d" % os.getpid(), "wb") as new:
                pickle.dump(out, new, 4)
            os.replace(new.name, path)
            return out
        return call
    return wrap

# Colours are compared as brightness and two colour differences (blue, red), with these weights.
SEE = (np.array([[0.30, 0.59, 0.11], [-0.17, -0.33, 0.50], [0.50, -0.42, -0.08]]) * [[2.0], [1.7], [2.2]]).T.astype(np.float32)
UNSEE = np.linalg.inv(SEE)


# ------------------------------------------------------------------ the flat picture
def repeat(pic, h, w):
    return pic[np.ix_(np.arange(h) % pic.shape[0], np.arange(w) % pic.shape[1])]


def sky_and_sea(layers, h, w):
    """The deck levels' clouds, horizon and sea. On the GBA this picture stands still behind the ship; here it scrolls with
    it. So the clouds go on upwards, mirrored, and the sea downwards. It repeats every 256 pixels."""
    p = layers[222].rgb[:160, :256]       # the horizon is row 80
    y = np.arange(h) - SKY_TOP
    y = np.where(y < 0, -1 - y, y)
    last = len(p) - 1
    y = np.where(y > last, last - (y - last - 1) % 56, y)
    return repeat(p[y], h, w)


def clouds(layers, h, w):
    """The rigging levels' sky repeats every 264 pixels both ways."""
    return repeat(layers[229].rgb[:264, :264], h, w)


def hold(layers, h, w):
    """The flooded hold: the ship's planks, darker and bluer, as they look through the water."""
    layer = layers[219]
    p = layer.rgb[:240, :256].astype(float)
    p[~layer.mask[:240, :256]] = 30, 60, 100        # the portholes
    # more contrast than there is, or the planks would be one colour in the end
    p = np.clip((p.mean(2, keepdims=True) * 1.4 - 40), 0, 110) * [0.45, 0.60, 0.85] + [6, 14, 40]
    return repeat(np.clip(p, 0, 255).astype(np.uint8), h, w)


def galleon(layers, h, w):
    """Glimmer's Galleon: the same planks with lanterns, one every 72 pixels, without the colour of the water (levels_convert.py,
    galleon)."""
    layer = layers[219]
    p = layer.rgb[:240, :288].copy()
    p[~layer.mask[:240, :288]] = PORTHOLE
    return repeat(p, h, w)


def few_tones(pic, mask, n):
    """Paints pic with n colours of its own, those that lie best among all in mask"""
    px = pic[mask].astype(np.float32) @ SEE
    some = np.random.default_rng(1).choice(len(px), 4000)
    c = np.percentile(px, np.arange(n) * 100 // max(n - 1, 1), 0).astype(np.float32)
    for _ in range(20):
        i = nearest(px[some], c)[0]
        c = np.stack([px[some][i == k].mean(0) if (i == k).any() else c[k] for k in range(n)])
    out = pic.copy()
    out[mask] = np.clip((c @ UNSEE)[nearest(px, c)[0]], 0, 255)
    return out


def forest(layers, h, w):
    """The bayou: trees in the mist, and dark trunks before them. On the GBA they move at a quarter and at half of the
    speed; here they are one picture that repeats every 336 pixels. That is the width of the trunks. The far picture is
    264 wide, so half of that and its reflection are used."""
    far, near = layers[223], layers[210]
    x = np.arange(336)
    x = np.minimum(x, 335 - x)
    y = np.arange(h) - h
    # their last lines are at the bottom when the view is, and upwards they go on mirrored
    at = np.where(y + 216 < 0, -1 - (y + 216), y + 216)
    # the mist has many soft tones: with only 4 colours in a tile that would show as squares
    out = few_tones(far.rgb, far.mask, 4)[at][:, x]
    at = np.where(y + 244 < 0, -1 - (y + 244), y + 244)
    mask = near.mask[at]
    out[mask] = near.rgb[at][mask]
    return repeat(out, h, w)


@kept("SEE")
def squeeze(pic, h, w):
    """Takes away rows and columns of a picture that repeats every so many pixels, until it is h x w: each time the path
    that is missed least. The GBA's far pictures are 264 wide; 256 go into whole blocks, so there are fewer of these."""
    def narrower(p):
        look = p.astype(np.float32) @ SEE if p.shape[2] == 3 else np.concatenate([p[..., :3].astype(np.float32) @ SEE, p[..., 3:] * 40.0], 2)
        n = p.shape[1]
        cost = (np.roll(look, -1, 1) - np.roll(look, 1, 1))
        cost = (cost ** 2).sum(2) + 1
        # from every column of the first row at once; a path must end where it began, as the picture repeats downwards, too
        total = np.full((n, n), 1e12, np.float32)
        total[np.arange(n), np.arange(n)] = cost[0]
        steps = []
        for row in cost[1:]:
            three = np.stack([np.roll(total, 1, 1), total, np.roll(total, -1, 1)])
            k = three.argmin(0).astype(np.int8)
            steps.append(k)
            total = np.take_along_axis(three, k[None].astype(int), 0)[0] + row
        ends = np.stack([np.roll(np.diagonal(total), 0)])
        x0 = int(ends[0].argmin())
        x, path = x0, [x0]
        for k in steps[::-1]:
            x = (x + int(k[x0, x]) - 1) % n
            path.append(x)
        keep = np.ones(p.shape[:2], bool)
        keep[np.arange(len(p)), path[::-1]] = False
        return p[keep].reshape(len(p), n - 1, -1)
    while pic.shape[1] > w:
        pic = narrower(pic)
    pic = pic.transpose(1, 0, 2)
    while pic.shape[1] > h:
        pic = narrower(pic)
    return pic.transpose(1, 0, 2)


def layer(some, h, w, size=None):
    """The first h x w pixels of a layer as rgb and, as the fourth number, mask; squeezed to size"""
    p = np.concatenate([some.rgb[:h, :w], some.mask[:h, :w, None]], 2).astype(np.uint8)
    return squeeze(p, *size) if size else p


def over(out, p):
    """Lays p, which may have a mask, over out"""
    mask = p[..., 3] > 0
    out[mask] = p[..., :3][mask]
    return out


def dim(p, part, plus=(0, 0, 0)):
    """A darker picture stands farther behind the playfield"""
    out = p.copy()
    out[..., :3] = np.clip(p[..., :3] * part + plus, 0, 255)
    return out


def rows(p, y):
    """The rows y of p; there is nothing above its first and below its last"""
    out = p[np.clip(y, 0, len(p) - 1)].copy()
    if p.shape[2] == 4:
        out[(y < 0) | (y >= len(p)), :, 3] = 0
    return out


def mirrored(y, n):
    """Rows of a picture that goes on mirrored above its first row"""
    y = np.abs(np.where(y < 0, y + 1, y)) % (2 * n)
    return np.where(y >= n, 2 * n - 1 - y, y)


def brambles(layers, h, w):
    """Sky and a thicket of brambles before it; both repeat every 264 pixels both ways."""
    return repeat(over(layer(layers[221], 264, 264)[..., :3].copy(), layer(layers[215], 264, 264)), h, w)


def close_brambles(layers, h, w):
    """The same with a part of it that repeats every 128 pixels: far fewer blocks"""
    out = over(layer(layers[221], 264, 264, (256, 256))[..., :3].copy(), layer(layers[215], 264, 264, (256, 256)))
    return repeat(out[:128, :128], h, w)


def sky(layers, h, w):
    """Clouds, seen from the castle's roof and the airship"""
    return repeat(layer(layers[221], 264, 264, (256, 256))[..., :3], h, w)


def hive(layers, h, w):
    """The wall of the hive, and before it frames of empty cells"""
    out = dim(layer(layers[224], 264, 264, (256, 256))[..., :3], 0.58)
    return repeat(over(out, dim(layer(layers[211], 288, 288, (256, 256)), 0.7)), h, w)


def fair(layers, h, w):
    """The fairground behind the roller coaster, before mountains and a forest"""
    y = np.arange(h) - h
    out = rows(layers[232].rgb[:264, :256], y + 236)
    if 218 in layers:
        out = over(out, dim(rows(layer(layers[218], 288, 256), y + 264), 0.8))
    return repeat(flat_bands(out, 4), h, w)


def flat_bands(pic, n):
    """The evening sky in n bands of one colour each, that change with the rows of tiles: then flat_edges can give what is
    behind a post just the colour that is beside it"""
    out = pic.copy()
    sky = (pic[..., 0] > 200) & (pic[..., 1] > 140) & (pic[..., 2] < 190)
    at = [y for y in range(0, len(pic), 8) if sky[y:y + 8].mean() > 0.12]
    c = np.array([np.median(pic[y:y + 8][sky[y:y + 8]], 0) for y in at])

    def off(cuts):
        return sum(((c[a:b] - np.median(c[a:b], 0)) ** 2).sum() for a, b in zip((0,) + cuts, cuts + (len(c),)))

    cuts = min(itertools.combinations(range(1, len(c)), n - 1), key=off)
    for a, b in zip((0,) + cuts, cuts + (len(c),)):
        for y in at[a:b]:
            out[y:y + 8][sky[y:y + 8]] = np.median(c[a:b], 0)
    return out


def library(layers, h, w):
    """The haunted hall: shelves full of books, a window to the forest. A stretch of 250 columns between two posts, and 6
    more of plain wall."""
    x = np.concatenate([np.arange(120, 214), np.arange(208, 370)])
    out = rows(layers[232].rgb[:264, :256], np.arange(256))
    return repeat(dim(over(out, layer(layers[231], 256, 504)[:, x]), 0.62), h, w)


def ghosts(layers, h, w):
    """The haunted forest: trees in the mist, and bare ones before them"""
    y = np.arange(h) - h
    far, near = layer(layers[230], 240, 264, (240, 256))[..., :3], layer(layers[217], 264, 264, (264, 256))
    return repeat(over(far[mirrored(y + 224, 240)], dim(rows(near, y + 264), 0.8)), h, w)


def ice(layers, h, w):
    """The wall of the ice caves"""
    return repeat(dim(layer(layers[227], 264, 264, (256, 256))[..., :3], 0.55), h, w)


def castle(layers, h, w):
    """The castle's wall with barred windows to the sky. 24 rows of its plain ledges are left out."""
    y = np.r_[8:20, 44:224][:192] % 216
    out = layer(layers[221], 264, 264, (256, 256))[:192, :192, :3]
    return repeat(dim(over(out, layer(layers[212], 216, 384)[y][:, 24:216]), 0.55), h, w)


def jungle(layers, h, w):
    """Trees in the haze, and trunks before them"""
    y = np.arange(h) - h
    far, near = layer(layers[233], 264, 264, (264, 192))[..., :3], layer(layers[216], 288, 192)
    return repeat(over(far[mirrored(y + 240, 264)], dim(near[mirrored(y + 280, 288)], 0.8)), h, w)


def crystals(layers, h, w):
    """The mine shafts' wall repeats every 192 pixels both ways."""
    return repeat(layers[225].rgb[:192, :192], h, w)


def volcano(layers, h, w):
    """The volcano levels: sky, mountains with lava falls, and rocks with the lake of lava before them. On the GBA the three
    move at different speeds; here they are one picture that repeats every 256 pixels. How high they stand behind the
    room is a guess: LAVA_EDGE is how far above the room's bottom the lake begins."""
    edge = h - LAVA_EDGE
    y = np.arange(h)
    out = np.zeros((h, 256, 3), np.uint8)
    # row of the picture that is at the edge of the lake, last row used
    for number, row, last in ((228, 207, 167), (202, 174, 287), (214, 188, 335)):
        if number not in layers:
            if number == 228:       # the boss has no picture of the sky, only its colour
                out[:] = SKY
            continue
        at = y - edge + row
        x = np.arange(256)
        if number == 228:
            x = np.minimum(x, 239)
            at = np.where(at < 0, 31 - np.abs((-1 - at) % 64 - 31.5).astype(int), at)   # the sky goes on, mirrored
        inside = np.clip(at, 0, last)
        mask = layers[number].mask[inside][:, x] & (at >= 0)[:, None]
        out[mask] = layers[number].rgb[inside][:, x][mask]
    return repeat(out, h, w)


SKY_TOP = 120   # the line of the room where the first line of the GBA's sky goes
LAVA_EDGE = 96
SKY = 189, 90, 41
# what goes behind the playfield, by the number of a layer's map (archive type 3): function to call with all layers
# The first of them that the room has draws them all.
BACKDROPS = {222: sky_and_sea, 229: clouds, 219: hold, 225: crystals, 214: volcano, 210: forest, 215: brambles, 224: hive,
             232: fair, 230: ghosts, 227: ice, 212: castle, 233: jungle, 221: sky}
# Where the edge of the playfield is, these have a flat colour behind it instead of the backdrop's own pixels: with those,
# every edge would need a tile for each part of the backdrop, two to four times as many for the room.
# Room -> number of colours to choose from
FLAT_EDGES = {**dict.fromkeys((22, 40, 158, 27, 120, 121, 29, 125, 126, 31, 131, 173, 42, 159, 44, 161, 34, 134), 2),
              **dict.fromkeys((28, 122, 123, 124, 172), 3), **dict.fromkeys((21, 113, 169, 23, 115, 170), 2)}
CLOSE_BRAMBLES = {22, 40, 158}
ALL_BEHIND = {39}         # Stronghold Showdown: the Kongs stand before the battlements
PLAIN = {39: (2, 16, 2)}  # there Kerozene's own code draws the sky (kerozene_convert.py, SKY); this is its green
DUEL = 41                 # K. Rool Duel: cleared_deck
ON_THE_GROUND = 210, 232, 230, 233       # these end at the room's last row, not at the map's
# actors that are too large to be made of sprites here: they become part of the picture. Class -> their sprite banks,
# from back to front. 72: the plants of Krockhead Klamber that one climbs
SCENERY = {72: (335, 334)}
SPRITES = Gba()
# the rooms of Glimmer's Galleon have this palette
GALLEON_PALETTE = 0x165
PORTHOLE = 100, 215, 160


def cleared_deck(lay, junk):
    """K. Rool Duel: junk stands before the deck and would hide the Kong. This is the deck without it, painted from what the
    ROM has of the deck: boards from the lines above the junk, the carpet from the gap in the junk."""
    out, mask = lay.rgb.copy(), lay.mask.copy()
    top, bottom, desk = 141, 184, 136           # first line of boards, last line of the picture, end of the desk
    for y, x in zip(*np.nonzero(junk[:bottom])):
        if y < 120:
            continue
        mask[y, x] = True
        if y < desk:                            # the tip of a banana: mirrored from the left of it
            k = x
            while junk[y, k - 3:k + 1].any():
                k -= 1
            other = 2 * k - x - 2
            out[y, x] = lay.rgb[y, k - 2 if junk[y, other] else other]
            continue
        wider = (y - 126) * 0.62                # the carpet's edges, towards the front
        if 165 - wider <= x < 315 + wider:
            free = [c for c in range(217, 262) if not junk[y, c - 1:c + 2].any()]
            u = (x - 218) % (2 * len(free))
            out[y, x] = lay.rgb[y, free[u if u < len(free) else 2 * len(free) - 1 - u]]
        else:                                   # 8 lines of boards down and up again, each time from elsewhere
            v, u = (y - top) % 16, (x + (y - top) // 8 * 37) % 200
            v, u = top + (v if v < 8 else 15 - v), 46 + (u if u < 100 else 199 - u)
            out[y, x] = lay.rgb[139 if junk[v, u] else v, u]
    return out, mask


def flat_picture(room):
    """The room as RGB 0-31 (h, w, 3), which pixels stand in front of the sprites, and which belong to the playfield, not
    to the background. The size is rounded up to whole 32-pixel blocks."""
    hh, ww = (room.height + 31) // 32 * 32, (room.width + 31) // 32 * 32
    fields = [x for x in room.layers if x.present and x.ratio == 1 and not x.flags & 0x40]
    out, front, own = np.zeros((hh, ww, 3), np.uint8), np.zeros((hh, ww), bool), np.zeros((hh, ww), bool)
    behind = {x.map: x for x in room.layers if x.present and x not in fields}
    if room.number == DUEL:
        deck, junk = sorted(fields, key=lambda x: x.map)
        deck.rgb, deck.mask = cleared_deck(deck, junk.mask)
        fields = [deck]
    number = next((n for n in BACKDROPS if n in behind), None)
    if room.number in PLAIN:
        out[:] = [c * 255 / 31 for c in PLAIN[room.number]]
    elif number:
        paint_it = close_brambles if room.number in CLOSE_BRAMBLES else galleon if room.palette_id == GALLEON_PALETTE else library if 231 in behind else BACKDROPS[number]
        low = room.height if number in ON_THE_GROUND else hh
        out[:low] = paint_it(behind, low, ww)
    low = max(f.priority for f in fields)
    for lay in sorted(fields, key=lambda x: (-x.priority, -x.index)):
        a, b = min(hh, lay.mask.shape[0]), min(ww, lay.mask.shape[1])
        m = lay.mask[:a, :b]
        out[:a, :b][m] = lay.rgb[:a, :b][m]
        own[:a, :b] |= m
        if lay.priority < low and room.number not in ALL_BEHIND:
            front[:a, :b] |= m
    scenery = [(a["class"], a["x"], a["y"]) for a in room.actors if a["class"] in SCENERY]
    if room.number in PLANTS:
        scenery = [a for a in scenery if a[0] != PLANT] + [(PLANT, x, y) for x, y in PLANTS[room.number]]
    for kind, left, top in scenery:
        for bank in SCENERY[kind]:
            colours = SPRITES.palette(SPRITES.bank(bank)[1])
            for (x, y), v in SPRITES.pixels(bank, 0, 0).items():
                x, y = left + x, top + y
                if 0 <= x < ww and 0 <= y < hh:
                    out[y, x], own[y, x] = [c * 255 // 31 for c in colours[v]], True
    out = np.round(out / 255 * 31).astype(np.uint8)
    if room.number in FLAT_EDGES:
        out = flat_edges(out, own, FLAT_EDGES[room.number], BACKDROPS.get(number) is fair)
    return out, front, own


@kept("SEE")
def flat_edges(pic, own, n, bands=False):
    """Gives the background in each tile at the edge of the playfield one colour, the most like it of n that are frequent there"""
    h, w = pic.shape[:2]
    c = pic.reshape(h // 8, 8, w // 8, 8, 3).transpose(0, 2, 1, 3, 4).reshape(-1, 64, 3).copy()
    m = own.reshape(h // 8, 8, w // 8, 8).transpose(0, 2, 1, 3).reshape(-1, 64)
    edge = np.flatnonzero(m.any(1) & ~m.all(1))
    free = ~m[edge]
    if bands:       # one of the colours that make up a large part of the background stays where there is no other
        first = c[edge][np.arange(len(edge)), free.argmax(1)]
        colours, count = np.unique(c[~m], axis=0, return_counts=True)
        large = (first[:, None] == colours[count > 0.05 * count.sum()][None]).all(2).any(1)
        mixed = ((c[edge] != first[:, None]).any(2) & free).any(1) | ~large
        edge, free = edge[mixed], free[mixed]
    look = c[edge].astype(np.float32) @ SEE
    mean = (look * free[..., None]).sum(1) / free.sum(1)[:, None]
    centre = np.median(mean, 0)[None]
    while len(centre) < n:          # each next one is what is farthest from the others, but for a few odd ones
        far = ((mean[:, None] - centre[None]) ** 2).sum(-1).min(1)
        centre = np.concatenate([centre, mean[np.argsort(far)[-1 - len(far) // 50]][None]])
    for _ in range(20):
        i = ((mean[:, None] - centre[None]) ** 2).sum(-1).argmin(1)
        centre = np.stack([mean[i == k].mean(0) if (i == k).any() else centre[k] for k in range(n)])
    some = c[edge]
    for k in range(n):
        at = free & (i == k)[:, None]
        if at.any():
            colours, count = np.unique(some[at], axis=0, return_counts=True)
            colours = colours[count >= min(count.max(), count.sum() // 40)]
            some[at] = colours[((colours.astype(np.float32) @ SEE - centre[k]) ** 2).sum(1).argmin()]
    c[edge] = some
    return c.reshape(h // 8, w // 8, 8, 8, 3).transpose(0, 2, 1, 3, 4).reshape(h, w, 3)


@kept("SEE", "MEAN")
def fewer_edges(cells, own, most=None, limit=None):
    """cells: (n, 64, 3), own: (n, 64), the pixels of the playfield. A tile at the edge of the playfield is there once for
    every part of the background behind it. This makes them fewer, so that there are at most `most` different cells: of
    those that show the same of the playfield, some get the background of another one that looks alike. It is an edge
    already, so that shows less than changing the playfield. With `limit` instead: all that differ by less become one."""
    look = cells.astype(np.float32) @ SEE
    shown = np.where(own[..., None], cells, 255).reshape(len(cells), -1)
    mixed = own.any(1) & ~own.all(1)
    rest = len(np.unique(cells[~mixed].reshape(-1, 192), axis=0))
    at = np.flatnonzero(mixed)
    kinds, first, number, count = np.unique(np.concatenate([shown[at], cells[at].reshape(len(at), -1)], 1), axis=0,
                                            return_index=True, return_inverse=True, return_counts=True)
    first, number = at[first], number.ravel()
    group = np.unique(kinds[:, :192], axis=0, return_inverse=True)[1].ravel()
    order = np.lexsort((-count, group))
    ends = np.flatnonzero(np.diff(group[order])) + 1
    groups = np.split(order, ends)
    far = []
    for g in groups:            # how unlike two of a group are: per pixel of the background, its average counts more
        v, free = look[first[g]], ~own[first[g[0]]]
        v = v[:, free].reshape(len(g), -1, 3)
        d = ((v[:, None] - v[None]) ** 2).sum(-1).mean(-1) if len(g) < 400 else np.stack(
            [((v - x) ** 2).sum(-1).mean(-1) for x in v])
        m = v.mean(1)
        far.append((d + MEAN * ((m[:, None] - m[None]) ** 2).sum(-1)) * free.mean())

    def choose(limit):
        out = np.arange(len(kinds))
        for g, d in zip(groups, far):
            kept = []
            for i in range(len(g)):
                j = kept[d[i, kept].argmin()] if kept else i
                if j != i and d[i, j] < limit:
                    out[g[i]] = g[j]
                else:
                    kept.append(i)
        return out
    low, high = 0.0, limit or 1.0
    while not limit and rest + len(np.unique(choose(high))) > most:
        low, high = high, high * 2
        if high > 1e6:
            raise SystemExit("%d different tiles, %d of them at edges: no way to make them %d" % (
                rest + len(kinds), len(kinds), most))
    for _ in range(0 if limit else 7):
        mid = (low + high) / 2
        low, high = (mid, high) if rest + len(np.unique(choose(mid))) > most else (low, mid)
    out = cells.copy()
    out[at] = cells[first[choose(high)[number]]]
    return out, high


# ------------------------------------------------------------------ palettes
def cut(pic):
    """(h, w, 3) -> (h / 8, w / 8, 64, 3)"""
    h, w = pic.shape[:2]
    return pic.reshape(h // 8, 8, w // 8, 8, -1).transpose(0, 2, 1, 3, 4).reshape(h // 8, w // 8, 64, -1)


def nearest(px, pal):
    """Index of the nearest of pal's colours for every pixel, and the squared distance."""
    d = (px * px).sum(-1)[..., None] - 2 * px @ pal.T + (pal * pal).sum(-1)
    i = d.argmin(-1)
    return i, np.take_along_axis(d, i[..., None], -1)[..., 0]


MOST = 3000     # so many tiles are enough to choose palettes by
MEAN = 3.0      # a tile whose average colour is off shows as a square, so that error counts this many times more


def cost_of(t, pals):
    """Error of each tile (n, 64, 3, already in SEE's space) with each palette (n, 8), and the colour numbers."""
    e, idx = [], []
    for p in pals:
        i, d = nearest(t, p)
        off = (t - p[i]).mean(1)
        e.append(d.sum(1) + MEAN * 64 * (off * off).sum(1))
        idx.append(i)
    return np.stack(e, 1), idx


def four_colours(px, weight, start, rounds=6):
    c = start.copy()
    for _ in range(rounds):
        i, d = nearest(px, c)
        n = np.bincount(i, weight, 4)
        for k in range(3):
            s = np.bincount(i, weight * px[:, k], 4)
            c[:, k] = np.where(n > 0, s / np.maximum(n, 1e-9), c[:, k])
        for k in np.flatnonzero(n == 0):        # an unused colour goes to the worst pixel
            c[k] = px[(d * weight).argmax()]
    return c


def fit_palettes(tiles, count, seed=1, tries=6, rounds=14):
    """8 palettes of 4 colours for the tiles (n, 64, 3), which appear count times each. Returns palettes (8, 4, 3) in
    whole steps of 0-31."""
    rng = np.random.default_rng(seed)
    if len(tiles) > MOST:
        some = rng.choice(len(tiles), MOST, False)
        tiles, count = tiles[some], count[some]
    t = tiles.astype(np.float32) @ SEE
    weight = np.sqrt(count).astype(np.float32)
    mean = np.concatenate([t.mean(1), t.std(1), np.percentile(t, (10, 90), 1).transpose(1, 0, 2).reshape(len(t), -1)], 1)
    best = None

    def refit(sel, start):
        px = t[sel]
        if len(px) > 250:
            px = px[rng.choice(len(px), 250, False, weight[sel] / weight[sel].sum())]
            w = np.ones(len(px))
        else:
            w = weight[sel]
        return four_colours(px.reshape(-1, 3), np.repeat(w, 64), start)

    def errors(pals):
        return cost_of(t, pals)[0]
    for attempt in range(tries):
        c = mean[rng.choice(len(t), 8, False, weight / weight.sum())]
        for _ in range(12):
            a = ((mean[:, None] - c[None]) ** 2).sum(-1).argmin(1)
            c = np.stack([np.average(mean[a == k], 0, weight[a == k]) if (a == k).any() else mean[rng.integers(len(t))]
                          for k in range(8)])
        pals = np.stack([refit(np.flatnonzero(a == k) if (a == k).any() else rng.choice(len(t), 9),
                               t[rng.choice(len(t), 4), rng.integers(0, 64, 4)]) for k in range(8)])
        for r in range(rounds):
            e = errors(pals)
            a = e.argmin(1)
            cost = e[np.arange(len(t)), a] * weight
            if r in (4, 7, 9):      # give up the palette that is missed least; put it where the error is largest
                rest = np.sort(e, 1)[:, 1] * weight
                loss = np.bincount(a, rest - cost, 8)
                k = loss.argmin()
                worst = np.bincount(a, cost, 8)
                worst[k] = 0
                bad = np.flatnonzero(a == worst.argmax())
                bad = bad[np.argsort(cost[bad])[len(bad) // 2:]]
                trial = pals.copy()
                trial[k] = refit(bad, t[rng.choice(bad, 4), rng.integers(0, 64, 4)])
                if (errors(trial).min(1) * weight).sum() < cost.sum() * 1.02:
                    pals = trial
                continue
            pals = np.stack([refit(np.flatnonzero(a == k), pals[k]) if (a == k).any() else pals[k] for k in range(8)])
        whole = np.clip(np.round(pals @ UNSEE), 0, 31).astype(np.float32)
        total = (errors(whole @ SEE).min(1) * weight).sum()
        if best is None or total < best[0]:
            best = total, whole
    pals = best[1]
    return np.stack([p[np.argsort((p * [2, 5, 1]).sum(1))[::-1]] for p in pals]).astype(int), best[0]


def share_colours(pals, near=2.6):
    """Colours of different palettes that nearly match become the same, so that no edge shows where one tile's sky meets
    the next."""
    c = pals.reshape(-1, 3).astype(np.float32)
    group = np.arange(len(c))
    centre = c @ SEE
    size = np.ones(len(c))
    while True:
        live = np.unique(group)
        d = ((centre[live][:, None] - centre[live][None]) ** 2).sum(-1) ** 0.5
        # two colours of one palette stay apart
        for i, a in enumerate(live):
            for j, b in enumerate(live):
                if i == j or set(np.flatnonzero(group == a) // 4) & set(np.flatnonzero(group == b) // 4):
                    d[i, j] = 1e9
        i, j = np.unravel_index(d.argmin(), d.shape)
        if d[i, j] > near:
            break
        a, b = live[i], live[j]
        centre[a] = (centre[a] * size[a] + centre[b] * size[b]) / (size[a] + size[b])
        size[a] += size[b]
        group[group == b] = a
    return np.clip(np.round(centre[group] @ UNSEE), 0, 31).astype(int).reshape(-1, 4, 3)


def paint(tiles, pals):
    """The best palette and colour numbers for each tile (n, 64, 3)."""
    t = tiles.astype(np.float32) @ SEE
    e, idx = cost_of(t, pals.astype(np.float32) @ SEE)
    a = e.argmin(1)
    return a, np.stack(idx, 1)[np.arange(len(t)), a].astype(np.uint8), e[np.arange(len(t)), a]


def merge(a, idx, pals, count, limit=0.9):
    """Tiles of one palette that look nearly alike become one: the mean squared difference stays below `limit` (a step of
    one in green is about 1) and no pixel changes much. Returns the new colour numbers."""
    look = (pals.astype(np.float32) @ SEE)[a[:, None], idx]
    out = idx.copy()
    for k in range(len(pals)):
        own = np.flatnonzero(a == k)
        own = own[np.argsort(-count[own], kind="stable")]
        kept = np.zeros((len(own), 64, 3), np.float32)
        who = []
        for t in own:
            if who:
                d = ((kept[:len(who)] - look[t]) ** 2).sum(-1)
                m = d.mean(1) + 9 * (d.max(1) > 60 * limit)
                j = m.argmin()
                if m[j] < limit:
                    out[t] = idx[who[j]]
                    continue
            kept[len(who)] = look[t]
            who.append(t)
    return out


@kept("SEE", "MEAN", "MOST", "nearest", "cost_of", "four_colours", "fit_palettes", "share_colours", "paint", "merge")
def reduce(tiles, count, front, limits, most):
    """The whole way for the different tiles (n, 64, 3) of a picture, which appear count times each: 8 palettes, the
    colour numbers of each tile, its palette, and which of `limits` was used to get at most `most` different tiles. Sprites behind the tiles marked in `front` still show through colour 0,
    so those tiles do without it, and it is the one that they miss least."""
    pals, _ = fit_palettes(tiles, count)
    pals = share_colours(pals)
    a, idx, _ = paint(tiles, pals)
    for k in range(len(pals)):
        used = np.bincount(idx[front & (a == k)].ravel(), minlength=4)
        first = used.argmin()
        if used[0] > used[first]:
            pals[k][[0, first]] = pals[k][[first, 0]]
            swap = np.arange(4)
            swap[[0, first]] = first, 0
            idx[a == k] = swap[idx[a == k]]
        c = pals[k].astype(np.float32) @ SEE
        other = 1 + ((c[1:] - c[0]) ** 2).sum(1).argmin()
        own = np.flatnonzero(front & (a == k))
        idx[own] = np.where(idx[own] == 0, other, idx[own])
    for limit in limits:
        out = idx.copy()
        for side in (front, ~front):
            out[side] = merge(a[side], idx[side], pals, count[side], limit)
        if len(np.unique(out, axis=0)) <= most:
            break
    return pals, out, a, limit
