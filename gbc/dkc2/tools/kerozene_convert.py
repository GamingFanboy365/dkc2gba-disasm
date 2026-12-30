"""Kerozene, the boss of Stronghold Showdown, as background tiles (dkc2/objects_kerozene.asm).

He is as wide as the screen: far more than 40 sprites. So the room's picture is made anew, with him in it. From its top the
BG map holds ten rows of sky, 13 rows with his chest and head and nine with the wall; the LCD interrupt puts the first two
parts together above the top of the battlements, so that he can come up behind them. What moves are four pieces, each a list
of cells of the BG map that have a tile of their own in VRAM: his head, his hands and what is seen between the battlements.

  kerozene_convert.py <GBA ROM> <ROM of Donkey Kong Country (GBC)> <output directory> [picture.png]

Writes kerozene.inc (numbers, and the table of the pictures), kerozene_banks.inc and the banks themselves."""
import os
import re
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import levels_gba  # noqa: E402
import shell_gba  # noqa: E402
import shell_text  # noqa: E402
import sprites_lib  # noqa: E402

ROOM = 39
FIRST_BANK, BANKS = 0xFA, 5             # in the upper half of the ROM, where the room is, too
W, H = 256, 264
TOP, SPLIT, BOTTOM = 30, 110, 182       # lines of the room: his first row, the first row of the wall, the end
BODY_ROWS = 13                          # rows of his in the BG map, down to line TOP + 8 * 13
MAP_BODY, MAP_WALL = 10, 23             # their first rows in the BG map
BODY_UP = 91                            # the chest's place in its layer, when he is up
HEAD, HAND, STATUE = 365, 364, 136      # sprite banks
HEAD_AT = 120, 74
HANDS_AT = (40, 126), (198, 126)        # left, right: 3 and 6 pixels nearer to each other than on the GBA and 3 higher, so that
                                        # the fists' edges are those of tiles
STRETCHED = (1, 4), (1, 5), (1, 6)       # the arm goes out of the room here
STRETCHED_AT = (37, 126), (201, 126)
STATUES_AT = (29, 146), (219, 145)
STEP, STEPS = 8, 12                     # pictures of him on the way up: every 8 pixels, up to 96 below
# columns of the battlements that would share a tile with what is behind them
MERLON_EDGES = (56, 64), (88, 96), (104, 112), (136, 144), (152, 160), (184, 192)

SKY = 2, 16, 2                           # the GBA's green, a little darker, so that he stands out
PALETTES = [
    (SKY, (13, 2, 0), (26, 6, 0), (31, 12, 3)),                     # skin before the sky
    (SKY, (16, 5, 0), (24, 19, 1), (29, 29, 3)),                    # belly before it
    ((18, 4, 0), (30, 9, 1), (30, 17, 7), (31, 25, 12)),            # skin in the light
    ((13, 3, 0), (29, 8, 1), (27, 16, 9), (28, 25, 24)),            # teeth and horn
    ((11, 2, 0), (30, 13, 3), (29, 27, 3), (31, 28, 12)),           # belly and eyes
    (SKY, (18, 11, 16), (25, 16, 21), (31, 27, 30)),                # wall
    ((31, 27, 30), (25, 16, 21), (18, 11, 16), (16, 3, 0)),
    (SKY, (10, 21, 5), (20, 27, 11), (20, 27, 11)),                 # clouds
]
WALL, HIS_IN_WALL = (5, 6), (6, 3)       # palettes of the wall, and a colour in them that is his
CLOUDS = 7                               # their palette
# Two clouds of the sky's layer: where they are there, x, y, width, height; how many tiles they get here
SWOOSH, ARC = (208, 134, 232, 84, 10, 3), (30, 232, 160, 72, 8, 2)
# where they are in the BG map: row, column, cloud, mirrored; none in the rows of K. Rool's words. The last two are beside
# Kerozene's horn when he is up.
CLOUDS_AT = [(4, 1, SWOOSH, False), (4, 20, SWOOSH, True), (6, 11, ARC, True), (10, 3, ARC, False), (10, 19, ARC, True)]
# K. Rool's words: their string, where the font of Donkey Kong Country's shops is in its ROM, its signs from the first on
WORDS, WORDS_COLUMNS, WORDS_LINES = 73, 20, 3
FONT = 0x40 * 0x4000
SIGNS = {0: " ABCDEFGHIJKLMNO", 20: "PQRSTUVWXYZ", 44: ".,!?", 52: "'-", 61: "abcdefghijklmno", 80: "pqrstuvwxyz"}
GLOWING, GLOWS = 7, 8                    # palettes with colours of his; steps from these colours to grey light
WEIGHTS = np.array([2, 4, 3.])

HEADS = [(0, i) for i in range(7)] + [(1, i) for i in range(1, 8)]
HANDS = [(0, i) for i in range(7)] + [(1, i) for i in range(7)] + [(2, 1), (2, 3), (2, 5), (2, 7)]
RAISED, SLAM = (0, 0), (0, 6)
BEHIND = (0, 0), (0, 1), (0, 2), (2, 1), (2, 3), (2, 5), (2, 7)  # pictures of the hands behind the wall
ROWS = BODY_ROWS + (BOTTOM - SPLIT) // 8


def canvas():
    return np.zeros((H, W, 4), int)


def over(*pictures):
    out = canvas()
    for p in pictures:
        m = p[..., 3] > 0
        out[m] = p[m]
    return out


def before_sky(picture):
    """Its colours, with the sky's green where it has none"""
    out = picture[..., :3].copy()
    out[picture[..., 3] == 0] = [round(c * 255 / 31) for c in SKY]
    return out


def layer(room, k, up):
    ly, out = room.layers[k], canvas()
    n = min(H, ly.mask.shape[0] - up)
    w = min(W, ly.mask.shape[1])
    out[:n, :w, :3] = ly.rgb[up:up + n, :w]
    out[:n, :w, 3] = ly.mask[up:up + n, :w]
    out[..., :3] *= out[..., 3:]
    return out


def cloud(pale, x, y, w, h, columns, rows):
    """Colours 1 and 2 of palette CLOUDS where the cloud is, flat; without the small ones around it"""
    size = 8 * columns - 2, 8 * rows - 2
    c = pale.crop((x, y, x + w, y + h)).filter(ImageFilter.GaussianBlur(3)).resize(size, Image.BICUBIC)
    c = np.pad(np.array(c).astype(int), 1)
    c = np.where(c > 150, 2, np.where(c > 85, 1, 0))
    todo, left = [tuple(np.argwhere(c == 2)[len(np.argwhere(c == 2)) // 2])], np.zeros_like(c)
    while todo:
        y, x = todo.pop()
        if c[y, x] and not left[y, x]:
            left[y, x] = c[y, x]
            todo += [(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)]
    return left


def sky(room):
    """The sky of the BG map's rows down to his last one: number of the colour in palette CLOUDS, one byte a pixel"""
    pale = np.array(room.layers[2].rgb)[:528, :528, 0].astype(int)
    pale = Image.fromarray(((pale - pale.min()) * 255 // (pale.max() - pale.min())).astype(np.uint8))
    out = np.zeros((8 * MAP_WALL, W), int)
    for row, column, which, mirrored in CLOUDS_AT:
        c = cloud(pale, *which)
        out[8 * row:8 * row + c.shape[0], 8 * column:8 * column + c.shape[1]] = c[:, ::-1] if mirrored else c
    return out


class Scene:
    def __init__(self, path):
        room = levels_gba.Room(levels_gba.Rom(path), ROOM)
        self.gba, self.cache = sprites_lib.Gba(), {}
        self.sky = sky(room)
        self.wall = layer(room, 0, 0)
        for a, b in MERLON_EDGES:
            self.wall[100:131, a:b] = 0
        # the chest's layer goes on at the left where it ends at the right
        chest = layer(room, 1, BODY_UP)
        self.chest = canvas()
        self.chest[:165, :240] = np.roll(chest[:165, :240], 120, 1)
        self.statues = over(self.sprite(STATUE, 0, 0, STATUES_AT[0]), self.sprite(STATUE, 0, 0, STATUES_AT[1]))

    def sprite(self, bank, anim, frame, at, flip=False):
        key = bank, anim, frame, at, flip
        if key not in self.cache:
            out = canvas()
            pal = self.gba.palette(self.gba.bank(bank)[1])
            for (x, y), v in self.gba.pixels(bank, anim, frame).items():
                x, y = at[0] + (-x if flip else x), at[1] + y
                if 0 <= x < W and 0 <= y < H:
                    out[y, x] = *(c << 3 | c >> 2 for c in pal[v]), 1
            self.cache[key] = out
        return self.cache[key]

    def rows(self, head, hand, down=0, statues=False, absent=False):
        """The rows of the BG map from MAP_BODY on: (ROWS * 8, W, 3)"""
        ats = HANDS_AT if hand not in STRETCHED else STRETCHED_AT
        hands = [self.sprite(HAND, *hand, at, flip) for at, flip in zip(ats, (True, False))]
        back = over(self.chest, self.sprite(HEAD, *head, HEAD_AT), *(hands if hand in BEHIND else ()))
        front = over(*(() if hand in BEHIND else hands))
        top = over(back, front)[TOP:TOP + 8 * BODY_ROWS]
        n = SPLIT - TOP                 # farther down: seen when he is higher than usual, and then he holds on to the wall
        top[n:] = self.chest[SPLIT:SPLIT + len(top) - n]
        low = over(*(() if absent else (np.roll(back, down, 0),)), self.wall, *((self.statues,) if statues else ()), front)
        whole = np.concatenate([top, low[SPLIT:BOTTOM]])
        out = before_sky(whole)
        # a cell with him in it has no colours for clouds
        for y in range(0, n, 8):
            for x in range(0, W, 8):
                if not whole[y:y + 8, x:x + 8, 3].any():
                    out[y:y + 8, x:x + 8] = self.clouds(MAP_BODY * 8 + y, x)
        return out

    def clouds(self, y, x):
        return (np.array(PALETTES[CLOUDS]) * 255 / 31).round().astype(int)[self.sky[y:y + 8, x:x + 8]]


class Tiles:
    """Tiles in the eight palettes. A cell is a number: tile, palette << 12, mirrored << 15"""

    def __init__(self):
        self.pal = np.array(PALETTES) * 255 / 31
        self.numbers, self.data, self.known = {}, [], {}
        self.error = 0

    def add(self, rgb):
        key = rgb.tobytes()
        if key not in self.known:
            t = rgb.reshape(64, 1, 3)
            d = ((t[None] - self.pal[:, None]) ** 2 * WEIGHTS).sum(3)       # palette, pixel, colour
            e = d.min(2).sum(1)
            p = int(e.argmin())
            self.error += e[p]
            px = d[p].argmin(1).reshape(8, 8)
            self.known[key] = self.number(px, p)
        return self.known[key]

    def number(self, px, p):
        if not px.any() and PALETTES[p][0] == SKY:
            p = 0
        a, b = px.tobytes(), px[:, ::-1].tobytes()
        if a in self.numbers:
            return self.numbers[a] | p << 12
        if b in self.numbers:
            return self.numbers[b] | p << 12 | 0x8000
        n = self.numbers[a] = len(self.data)
        self.data.append(px)
        return n | p << 12

    def cells(self, rgb):
        return np.array([[self.add(rgb[y:y + 8, x:x + 8]) for x in range(0, W, 8)] for y in range(0, len(rgb), 8)])

    def encode(self):
        out = bytearray()
        for px in self.data:
            for r in px:
                out += bytes((int(sum((v & 1) << 7 - i for i, v in enumerate(r))),
                              int(sum((v >> 1) << 7 - i for i, v in enumerate(r)))))
        return bytes(out)


def merge(cells, t, too_many, keep=()):
    """Makes `too_many` tiles of the cells (row, column): number fewer. The ones that differ least become one."""
    def draw(n, p):
        return t.pal[p][t.data[n]]

    uses = {}
    for v in cells.values():
        uses.setdefault(v & 0xFFF, []).append(v >> 12 & 7)
    found = []
    for a in uses:
        for b in uses:
            if a != b and a not in keep and uses[a][0] == uses[b][0]:
                for mirrored in (0, 0x8000):
                    p = uses[a][0]
                    o = draw(b, p)[:, ::-1] if mirrored else draw(b, p)
                    found.append((len(uses[a]) * float(((draw(a, p) - o) ** 2 * WEIGHTS).sum()), a, b, mirrored))
    gone, kept = {}, set()
    for error, a, b, mirrored in sorted(found):
        if len(gone) >= too_many:
            break
        if a not in gone and b not in gone and a not in kept:
            gone[a] = b, mirrored
            kept.add(b)
    for k, v in cells.items():
        if v & 0xFFF in gone:
            b, mirrored = gone[v & 0xFFF]
            cells[k] = b | v & 0xF000 ^ mirrored
    return len(gone)


def make(path):
    s, t = Scene(path), Tiles()
    t.number(np.zeros((8, 8), int), 0)  # tile 0 is the sky
    names, scenes = [], []

    def scene(name, *a, **k):
        names.append(name)
        scenes.append(t.cells(s.rows(*a, **k)))

    heads = [t.cells(s.rows(h, SLAM)) for h in HEADS]
    for h in HANDS:
        scene("HAND_%d_%d" % h, HEADS[3], h)
    for i in range(1, STEPS + 1):
        scene("RISE_%d" % i, HEADS[3], RAISED, STEP * i)
    scene("GONE", HEADS[3], RAISED, 0, False, True)
    for h in HANDS[:4]:
        scene("STATUE_%d_%d" % h, HEADS[3], h, 0, True)
    for i in range(1, STEPS + 1):
        scene("STATUE_RISE_%d" % i, HEADS[3], RAISED, STEP * i, True)
    scene("STATUE_GONE", HEADS[3], RAISED, 0, True, True)
    for i in range(1, STEPS + 1):
        scene("LOSES_%d" % i, HEADS[3], HANDS[-1], STEP * i)

    n = (SPLIT - TOP) // 8
    pieces = []
    for name, upper, lower, pics in (("HEAD", (10, 19), (0, 0), heads), ("LEFT", (0, 10), (0, 11), scenes),
                                     ("RIGHT", (19, 32), (18, 32), scenes), ("GAPS", (0, 0), (11, 18), scenes)):
        area = [(r, c) for r in range(ROWS) for c in range(*(upper if r < n else lower)) if not n <= r < BODY_ROWS]
        cells = [(r, c) for r, c in area if len({int(p[r, c]) for p in pics}) > 1]
        cells.sort(key=lambda k: (k[0], k[1] // 16, k[1]))
        pieces.append((name, cells, [np.array([p[k] for k in cells]) for p in pics]))
    return s, t, heads, scenes, names, pieces


def main(path, base_rom, out, picture=None):
    s, t, heads, scenes, names, pieces = make(path)
    own = {k for _, cells, _ in pieces for k in cells}
    base = scenes[names.index("STATUE_GONE")]
    # what stays: the sky over him, and the cells that no piece has
    above = {(r - MAP_BODY, c): t.add(s.clouds(r * 8, c * 8)) for r in range(MAP_BODY) for c in range(32)}
    still = {(r, c): int(base[r, c]) for r in range(ROWS) for c in range(32) if (r, c) not in own}
    clouds = {v & 0xFFF for v in [*above.values(), *still.values()] if v >> 12 & 7 in (0, CLOUDS)}
    still.update(above)
    count = len({v & 0xFFF for v in still.values()} | {0})
    merged = merge(still, t, max(0, count + len(own) - 512), clouds)
    # these tiles come first, so that a tile's number is also its place in VRAM: odd ones in VRAM bank 1
    first = dict.fromkeys([0] + [v & 0xFFF for v in still.values()])
    order = {n: i for i, n in enumerate([*first, *(n for n in range(len(t.data)) if n not in first)])}
    t.data = [t.data[n] for n in order]
    renumber = np.vectorize(lambda v: order[int(v) & 0xFFF] | int(v) & 0xF000)
    places = len(first) + len(own)
    if places > 512:
        raise SystemExit("kerozene: %d tiles do not fit into VRAM" % places)

    # the BG map as it is before the fight, and the cells of the pieces
    numbers, attributes = np.zeros((32, 32), np.uint8), np.zeros((32, 32), np.uint8)
    for (r, c), v in still.items():
        v = int(renumber(v))
        numbers[r + MAP_BODY, c] = (v & 0xFFF) >> 1
        attributes[r + MAP_BODY, c] = v >> 12 & 7 | (v & 1) << 3 | v >> 15 << 5
    place = len(first)
    groups = [bytearray(3 * 256), bytearray(3 * 256)]
    text = ["; made by dkc2/tools/kerozene_convert.py", ""]
    used, where = [0, 0], {}
    for g, name in ((0, "HEAD"), (0, "LEFT"), (1, "RIGHT"), (1, "GAPS")):
        cells = next(c for n, c, _ in pieces if n == name)
        where[name] = g, used[g]
        for r, c in cells:
            i, at = used[g], 0x9800 + (r + MAP_BODY) * 32 + c
            numbers[r + MAP_BODY, c] = place >> 1
            attributes[r + MAP_BODY, c] = (place & 1) << 3
            groups[g][i] = at & 255
            groups[g][256 + i] = at >> 8 | (place & 1) << 6     # bit 6: VRAM bank
            groups[g][512 + i] = place >> 1
            used[g] += 1
            place += 1
        if used[g] > 256:
            raise SystemExit("kerozene: too many cells")

    # what goes into the banks: the tiles, then the rest where it finds room
    said, letters = speech(path, base_rom, len(t.data), len(first))
    tiles = t.encode() + letters
    tile_banks = -(-len(tiles) // 0x4000)
    banks = [bytearray(tiles[i * 0x4000:(i + 1) * 0x4000]) for i in range(tile_banks)]
    known = {}

    def put(data):
        data = bytes(data)
        if data not in known:
            n = next((i for i, b in enumerate(banks) if len(b) + len(data) <= 0x4000), len(banks))
            if n == len(banks):
                banks.append(bytearray())
            known[data] = "%d, $%04x" % (FIRST_BANK + n, 0x4000 + len(banks[n]))
            banks[n] += data
        return known[data]

    def table(label, data):
        text.append("%s:" % label)
        text.extend("\tdb %s & $ff\n\tdw %s" % tuple(put(d).split(", ")) for d in data)

    table("Kerozene_Map", [bytes(numbers.ravel()), bytes(attributes.ravel())])
    table("Kerozene_Cells", [bytes(g) for g in groups])
    text += ["", "Kerozene_Palettes:"]
    text += ["\trgb " + ", ".join(str(v) for c in p for v in c) for p in PALETTES]
    text += ["", "Kerozene_GlowColours: ; his palettes on the way to grey light, as gPalettes 171 and 173 of the GBA's ObjPaletteFade"]
    for i in range(GLOWS):
        for n, p in enumerate(PALETTES[:GLOWING]):
            colours = []
            for k, c in enumerate(p):
                grey = max(c), max(c) * 27 // 32, max(c) * 26 // 32
                if c != SKY and (n not in WALL or (n, k) == HIS_IN_WALL):
                    c = [round(v + (w - v) * i / GLOWS) for v, w in zip(c, grey)]
                colours += map(str, c)
            text.append("\trgb " + ", ".join(colours))
    text += ["DEF KZ_GLOW_SIZE EQU %d" % (GLOWING * 8)]
    text += ["", "DEF KZ_TILE_BANK EQU $%02x" % FIRST_BANK, "DEF KZ_STILL EQU %d" % len(first), "DEF KZ_SPLIT EQU %d" % SPLIT, ""]
    for name, cells, pics in pieces:
        text += ["DEF KZ_%s_GROUP EQU %d" % ((name,) + where[name][:1]), "DEF KZ_%s_FIRST EQU %d" % (name, where[name][1]),
                 "DEF KZ_%s_CELLS EQU %d" % (name, len(cells))]
        words = [renumber(p) for p in pics]
        table("Kerozene_%sPictures" % name.capitalize(), [bytes([*(w & 255), *(w >> 8)]) for w in words])
    text += [""] + ["DEF KZH_%s EQU %d" % (n, i) for i, n in enumerate(names)]
    text += [""] + ["DEF KZF_%d_%d EQU %d" % (*h, i) for i, h in enumerate(HEADS)]
    text += said
    with open(os.path.join(out, "kerozene.inc"), "w") as f:
        f.write("\n".join(text) + "\n")
    with open(os.path.join(out, "kerozene_banks.inc"), "w") as f:
        f.write("; made by dkc2/tools/kerozene_convert.py\n")
        for i, b in enumerate(banks):
            open(os.path.join(out, "kerozene_%02x.bin" % (FIRST_BANK + i)), "wb").write(b)
            f.write('SECTION "DKC2 Kerozene tiles %d", ROMX[$4000], BANK[$1%02x]\n\tINCBIN "build/gen/objects/kerozene_%02x.bin"\n'
                    % (i, FIRST_BANK + i, FIRST_BANK + i))
    print("kerozene: %d tiles, %d places in VRAM (%d of them stay, %d merged), %d banks" % (
        len(t.data), places, len(first), merged, len(banks)))
    if picture:
        show(t, still, [heads[0]] + [scenes[i] for i in (0, 3, 6, 7, 12, 17, 18, 20, 23, 30, 31, 33, 40, 50)], order, picture)


def speech(path, base, first_tile, first_place):
    """K. Rool's sentences, a page for each: (lines of the include file, the letters' tiles, which follow `first_tile`). They
    borrow the places of Kerozene's head, which nobody sees then, and his palette 4."""
    said = shell_text.strings_of(shell_gba.Rom(path))[WORDS]
    pages = [shell_text.wrap(p, WORDS_COLUMNS - 2) for p in re.split(r"(?<=[.!?])\s+", said)]
    letters = sorted(set("".join("".join(p) for p in pages)) - {" "})
    numbers = {c: n + i for n, row in SIGNS.items() for i, c in enumerate(row)}
    font = open(base, "rb").read()[FONT:FONT + 0x800]
    text = ["", "DEF KZ_LETTERS EQU %d" % len(letters), "DEF KZ_LETTER_TILE EQU %d" % first_tile,
            "DEF KZ_LETTER_PLACE EQU %d" % first_place, "DEF KZ_WORDS_COLUMNS EQU %d" % WORDS_COLUMNS,
            "DEF KZ_WORDS_LINES EQU %d" % WORDS_LINES, "DEF KZ_PAGES EQU %d" % len(pages),
            "Kerozene_Words: ; the letters, $ff = a space"]
    for page in pages:
        if len(page) > WORDS_LINES:
            raise SystemExit("kerozene: K. Rool says too much: %s" % page)
        for line in page + [""] * (WORDS_LINES - len(page)):
            line = line.center(WORDS_COLUMNS)
            text.append("\tdb " + ", ".join("$ff" if c == " " else str(letters.index(c)) for c in line))
    return text, b"".join(font[16 * numbers[c]:16 * numbers[c] + 16] for c in letters)


def show(t, still, pictures, order, path):
    def cell(v):
        px = t.data[order[int(v) & 0xFFF]]
        return t.pal[int(v) >> 12 & 7][px[:, ::-1] if int(v) & 0x8000 else px]

    def draw(cells, down=False):
        out = np.zeros(((MAP_BODY + ROWS) * 8, W, 3), np.uint8)
        for r in range(-MAP_BODY, ROWS):
            for c in range(32):
                y = (r + MAP_BODY) * 8
                out[y:y + 8, c * 8:c * 8 + 8] = cell(still.get((r, c), cells[r, c] if r >= 0 else 0))
        top = 0 if down else MAP_BODY * 8
        return np.concatenate([out[top:top + SPLIT - TOP], out[MAP_WALL * 8:]])
    pictures = [draw(c, i == 10) for i, c in enumerate(pictures)]      # the eleventh with him gone
    Image.fromarray(np.vstack([np.hstack(pictures[i:i + 5]) for i in range(0, 15, 5)])).save(path)


if __name__ == "__main__":
    main(*sys.argv[1:])
