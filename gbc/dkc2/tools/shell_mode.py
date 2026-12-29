"""File menu: the first game's mode select (Donkey Kong with the barrel and the ring of coins) on DKC2's treasure map.

Donkey Kong, the coins and the lettering come from the player's Donkey Kong Country (GBC) ROM, the map from the GBA ROM.
Writes mode.pal, mode.map, mode.tiles (the picture), mode_strip.pal (the paper's colour for every second line behind the
words), mode_labels.map, mode_labels.tiles (the words), mode_dk.tiles, mode_dk.pos, mode_dk.attr (Donkey Kong's
sprites without the pieces of grass) and mode_circle.bin (the way of the coins).
"""
import hashlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import shell_gba
import shell_screen as sc

BASE_SHA1 = open(__file__.replace("dkc2/tools/shell_mode.py", "rom.sha1")).read().split()[0]
PAPER_ROOM = 204                                # "Save Select"

# in the first game: (bank, address)
PICTURES = (0xF0, 0x54E7)
LABEL_TABLES = (0xF0, 0x6F21)
DK_SPRITE_RECORD, DK_SPRITE_LIST = (0xF0, 0x5C8A), 17
GRASS = 0, 12, 16                               # sprites that only touch up the jungle
LETTERS, LETTERS_END = 14, 10                   # "DK" on the tie; below this row it has specks that one of those covers
CIRCLE = 56, 45                                 # half width and height of the ring of coins
FADE = 30                                       # pixels around the words in which the paper becomes even

LABEL_COLUMN, LABEL_WIDTH = 3, 14               # columns of the screen the words stand in
SAVE, COPY, ERASE, OPTIONS, SFX, ARE_YOU_SURE, COPY_FROM, COPY_TO = 5, 8, 9, 4, 17, 36, 37, 38
BONUS, HI_SCORE, FISHING = 1, 40, 41
# "MUSIC TEST" is not in the first game: (label, first and last column) of its letters there, with the gap before each
MUSIC_TEST = [(16, 36, 44, 0), (18, 57, 65, -1), (18, 41, 49, -1), (3, 76, 80, -1), (8, 64, 72, -1), (18, 85, 120, 4)]
MUSIC_TEST_AT = 28                              # the song's number stands to the right of it
# MODE_LABEL_* in shell_mode.inc
LABELS = [SAVE, COPY, ERASE, OPTIONS, SFX, None, ARE_YOU_SURE, COPY_FROM, COPY_TO, BONUS, FISHING, HI_SCORE]

# Donkey Kong and the barrel, roughly: what lies outside is jungle. Inside, what is green goes too.
OUTLINE = [
    [(76, 20), (87, 20), (96, 23), (99, 27), (100, 40), (99, 53), (94, 60), (85, 63), (70, 63), (63, 60), (57, 54),
     (55, 48), (55, 35), (57, 29), (61, 25), (68, 22)],                                             # barrel
    [(55, 54), (60, 55), (65, 63), (65, 68), (63, 71), (64, 78), (70, 81), (73, 90), (71, 100), (66, 95), (59, 88),
     (54, 79), (54, 68)],                                                                           # his right arm
    [(97, 60), (102, 55), (106, 56), (105, 65), (107, 71), (107, 81), (102, 92), (96, 97), (91, 97), (93, 84),
     (97, 78), (98, 68)],                                                                           # his left arm
    [(79, 67), (83, 71), (88, 76), (90, 79), (95, 81), (95, 91), (92, 101), (88, 106), (74, 106), (69, 98), (69, 82),
     (74, 77)],                                                                                     # head
    [(70, 100), (90, 104), (89, 116), (92, 121), (97, 128), (97, 134), (85, 133), (82, 130), (79, 133), (62, 132),
     (63, 126), (68, 121), (70, 108)],                                                              # body
    [(90, 58), (100, 55), (101, 62), (96, 65)],                                                     # below the barrel
]


class Base:
    def __init__(self, path):
        self.d = open(path, "rb").read()
        if hashlib.sha1(self.d).hexdigest() != BASE_SHA1:
            raise SystemExit("%s is not Donkey Kong Country (GBC, USA/Europe)" % path)

    def at(self, bank, addr, n):
        o = bank * 0x4000 + addr - 0x4000
        return self.d[o:o + n]

    def word(self, bank, addr):
        return int.from_bytes(self.at(bank, addr, 2), "little")

    def picture(self, n):
        """(bank, address) of a picture's map, palettes and tiles."""
        r = self.at(PICTURES[0], PICTURES[1] + 9 * n, 9)
        return [(r[i], r[i + 1] | r[i + 2] << 8) for i in (0, 3, 6)]

    def tile(self, place, n):
        t = np.frombuffer(self.at(place[0], place[1] + 16 * n, 16), "uint8").reshape(8, 2)
        b = np.unpackbits(t.reshape(8, 2, 1), axis=2)
        return b[:, 0] + 2 * b[:, 1]


def colour(w):
    return [(w >> 5 * k & 31) * 255 // 31 for k in range(3)]


def jungle(base):
    """The first game's menu picture, without sprites."""
    m, p, t = base.picture(0)
    pal = np.array([colour(base.word(p[0], p[1] + 2 * i)) for i in range(32)]).reshape(8, 4, 3)
    b = base.at(m[0], m[1], 720)
    a = np.zeros((144, 160, 3), "uint8")
    for i in range(360):
        px = base.tile(t, b[360 + i] | (b[i] >> 3 & 1) << 8)
        px = px[::-1] if b[i] >> 6 & 1 else px
        px = px[:, ::-1] if b[i] >> 5 & 1 else px
        a[i // 20 * 8:i // 20 * 8 + 8, i % 20 * 8:i % 20 * 8 + 8] = pal[b[i] & 7][px]
    return a


def donkey_kong(base):
    """(picture, mask) of what the background shows of him and the barrel."""
    a = jungle(base).astype(int)
    im = Image.new("L", (160, 144))
    d = ImageDraw.Draw(im)
    for p in OUTLINE:
        d.polygon(p, fill=255, outline=255)
    inside = np.asarray(im) > 0
    im = Image.new("L", (160, 144))
    ImageDraw.Draw(im).polygon(OUTLINE[-1], fill=255, outline=255)
    shadow = np.asarray(im) > 0
    im = Image.new("L", (160, 144))
    ImageDraw.Draw(im).polygon(OUTLINE[0], fill=255, outline=255)
    barrel = np.asarray(im) > 0
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    green = g > r
    sky = (r == 255) & (g == 197) & (b == 0) & ~barrel
    black = (a == 0).all(-1)
    body = inside & ~green & ~sky & ~black
    body[97:105, 92:97] = False                 # a tile's fourth colour that a grass sprite covers
    near = np.asarray(Image.fromarray((body * 255).astype("uint8")).filter(ImageFilter.MaxFilter(5))) > 0
    mask = body | (inside & black & near)
    mask |= shadow & black
    mask[133:] &= body[133:]
    rim = (r == 255) & (g == 197) & (b == 0)    # sky along the barrel's edge
    for _ in range(4):
        out = ~mask
        beside = np.zeros_like(out)
        beside[1:] |= out[:-1]
        beside[:-1] |= out[1:]
        beside[:, 1:] |= out[:, :-1]
        beside[:, :-1] |= out[:, 1:]
        mask &= ~(rim & beside)
    gap = np.zeros_like(mask)
    gap[127:133, 76:80] = True                  # the dark gap between his feet, a sprite there
    a[gap & mask & (r > 200)] = 0
    return a.astype("uint8"), mask


def label(base, n):
    """The words of label n as 16 x 160 colour numbers (0 clear, 1 black, 2 red, 3 yellow)."""
    t = base.word(LABEL_TABLES[0], base.word(*LABEL_TABLES))
    sheet, row = base.at(LABEL_TABLES[0], t + 2 * n, 2)
    m, _, tiles = base.picture(sheet)
    b = base.at(m[0], m[1] + 40 * row, 40)
    return np.vstack([np.hstack([base.tile(tiles, v) for v in b[i:i + 20]]) for i in (0, 20)])


def paper(rom):
    img = shell_gba.room_picture(rom, PAPER_ROOM).crop((2, 13, 238, 160))
    img = sc.prepare(img, (160, 144), gamma=1.1, saturation=1.1)
    a = np.asarray(img, float)
    light = np.clip(a.mean(-1, keepdims=True) / 90, 0, 1)       # paler paper, the black around it stays
    return np.clip(a + light * 0.3 * (np.array([255, 214, 150]) - a), 0, 255)


def music_test(base):
    out = np.zeros((16, 160), int)
    x = MUSIC_TEST_AT
    for n, first, last, gap in MUSIC_TEST:
        g = label(base, n)[:, first:last + 1]
        x += gap
        part = out[:, x:x + g.shape[1]]
        part[g > 0] = g[g > 0]
        x += g.shape[1]
    return out


def labels(base, out):
    """The words, LABEL_WIDTH columns of each: a map of 2 rows a label, and the tiles, of which number 0 is blank."""
    tiles, numbers = [bytes(16)], []
    for n in LABELS:
        px = music_test(base) if n is None else label(base, n)
        x = 8 * LABEL_COLUMN
        assert not px[:, :x].any() and not px[:, x + 8 * LABEL_WIDTH:].any(), n
        for t in sc._pack(px[:, x:x + 8 * LABEL_WIDTH]):
            if t not in tiles:
                tiles.append(t)
            numbers.append(tiles.index(t))
    assert len(tiles) <= 0xE6                   # the numbers of the files and the words ON and OFF follow
    out("mode_labels.map", bytes(numbers))
    sheet = bytearray(b"".join(tiles).ljust(0x1000, b"\0"))
    sheet[0xE60:0xF00] = base.at(0xF1, 0x6F40, 0xA0)                                # 1-5, two tiles each
    sheet[0xF00:0x1000] = base.at(0xF1, 0x6A40, 0x100)                              # ON and OFF
    out("mode_labels.tiles", bytes(sheet))


def dk_sprites(base, out):
    bank, rec = DK_SPRITE_RECORD
    r = base.at(bank, rec, 8)
    assert r[0] == DK_SPRITE_LIST
    keep = [i for i in range(r[0]) if i not in GRASS]
    tiles, layout, attr = r[2] << 8 | r[3], r[4] << 8 | r[5], r[6] << 8 | r[7]
    pics = {i: base.at(r[1], tiles + 32 * i, 32) for i in keep}
    pics[LETTERS] = pics[LETTERS][:2 * LETTERS_END].ljust(32, b"\0")
    out("mode_dk.tiles", b"".join(pics.values()))
    out("mode_dk.pos", b"".join(base.at(bank, layout + 2 * i, 2) for i in keep))
    out("mode_dk.attr", bytes(base.at(bank, attr + i, 1)[0] for i in keep))


def circle():
    """The way of the coins: 90 steps of x and y, down to the right first. The coin in front is on the barrel, as in the
    first game; the circle is wider and less high, or the sixth coin would leave the screen."""
    out = []
    for i in range(90):
        t = 2 * np.pi * i / 90
        out += [int(round(CIRCLE[0] * np.sin(t))) & 255, int(round(48 - CIRCLE[1] * (1 - np.cos(t)))) & 255]
    return bytes(out)


def build(rom, base, out):
    sheet = paper(rom)
    kong, mask = donkey_kong(base)
    x0, x1 = 8 * LABEL_COLUMN, 8 * (LABEL_COLUMN + LABEL_WIDTH)
    # behind the words the paper has one colour for every second line, which the interrupt of the menu loads
    strip = np.median(sheet[:16, x0:x1].reshape(8, -1, 3), 1)
    strip = np.round((strip + strip.mean(0)) / 2 * 31 / 255).astype(int)
    out("mode_strip.pal", b"".join(int(c[0] | c[1] << 5 | c[2] << 10).to_bytes(2, "little")
                                   for c in list(strip) + [strip[-1]] * 32))
    # and around them it fades into that colour
    y, x = np.mgrid[0:144, 0:160]
    away = np.hypot(np.maximum(0, np.maximum(x0 - x, x - x1 + 1)), np.maximum(0, y - 15))
    near = np.clip(1 - away / FADE, 0, 1)[..., None] * (sheet.mean(-1, keepdims=True) > 90)
    flat = np.concatenate([np.repeat(strip, 2, 0), np.repeat(strip[-1:], 128, 0)])[:, None] * 255 / 31
    sheet = sheet + near * (flat - sheet)
    img = np.where(mask[..., None], kong, sheet)
    img[:16, x0:x1] = np.repeat(strip, 2, 0)[:, None] * 255 / 31
    src = Image.fromarray(img.astype("uint8"))
    cover = mask.reshape(18, 8, 20, 8).mean((1, 3))
    weight = np.where(cover > 0.1, 12, 1)
    dither = np.where(mask | (sheet.mean(-1) < 90), 0, 0.4)
    s = sc.fit(src, dither=dither, tries=20, max_tiles=512, weight=weight)

    words = {y * 20 + x for y in (0, 1) for x in range(LABEL_COLUMN, LABEL_COLUMN + LABEL_WIDTH)}
    edge = [i for i in range(40) if i not in words]
    # Palette 0 is the words' in the top two rows, so the paper beside them must not use it
    used = {s.map[i][1] & 7 for i in edge}
    free = next(p for p in range(8) if p not in used)
    order = [free] + [p for p in range(8) if p != free]
    pal = [order.index(p) for p in range(8)]
    # Up there the numbers 128-255 of the first VRAM bank are the only ones that show the picture's tiles
    top = list(dict.fromkeys(s.map[i][0] for i in edge))
    rest = [k for k in dict.fromkeys(s.map[i][0] for i in range(360) if i not in words) if k not in top]
    slot = {k: 128 + n for n, k in enumerate(top)}
    places = [n for n in range(384) if not 128 <= n < 128 + len(top)]
    if len(rest) > len(places):
        raise SystemExit("menu picture: %d tiles too many" % (len(rest) - len(places)))
    slot.update(zip(rest, places))
    tiles = [bytes(16)] * 512
    for k, n in slot.items():
        tiles[n] = s.tiles[k]
    at, num = bytearray(360), bytearray(360)
    for i, (k, a) in enumerate(s.map):
        if i in words:
            at[i], num[i] = 8, 0                # blank, in the second VRAM bank
        else:
            n = slot[k]
            at[i], num[i] = a & 0x60 | pal[a & 7] | (n >> 8) << 3, n & 255
    b = s.palette_bytes()
    out("mode.pal", b"".join(b[8 * p:8 * p + 8] for p in order))
    out("mode.map", bytes(at + num))
    out("mode.tiles", b"".join(tiles))
    labels(base, out)
    dk_sprites(base, out)
    out("mode_circle.bin", circle())
    return {"mode": (src, s.image())}
