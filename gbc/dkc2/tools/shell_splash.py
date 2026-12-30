"""The pictures before a bonus room: a treasure map with the Kongs and what is to be got (GBA backgrounds 143-145).

The GBA's layers are put together anew for 160 x 144, with less in them: the map narrower and without its drawings, the
Kongs a little smaller, and none of the coins, Kremlings or stars in the corners. Writes splashN.map, .pal (the rows' palettes at full brightness) and .tiles, and
splash_obj.tiles, splash_obj.pal and splash_obj.inc: the letters, and the coin and the star that fall.
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import shell_gba
import shell_screen as sc
import shell_title

ROOMS = 143, 144, 145
KONGS = 0.85                                            # their size
DRAWINGS = 0.72                                         # how strong the map's drawings are
CORNERS = {2: ((1, 0.5, 6, 140), (2, 0.5, 12, 34))}     # layer, size, distance from the side, foot: in both corners
LINES = ("FIND THE", "KREMKOIN!"), ("DESTROY", "THEM ALL!"), ("COLLECT", "THE STARS!")
LINE_Y = 106, 122                                       # top of the letters, which move two pixels up and down
# The letters are those of the first game's menu words: picture and line of a word, and where in it the letter's inside
# begins. Inside, edge and shadow are the colours 2, 3 and 1 there.
LETTERS = {"F": (28, 1, 41), "Y": (28, 1, 67), "C": (28, 0, 41), "D": (28, 0, 64), "K": (28, 6, 56), "A": (28, 2, 107),
           "H": (28, 2, 56), "N": (28, 6, 102), "E": (28, 6, 110), "S": (28, 2, 49), "R": (28, 2, 28), "L": (28, 5, 56),
           "O": (20, 1, 68), "T": (28, 3, 85), "I": (72, 3, 53), "M": (72, 3, 57), "!": (87, 2, 109),
           # and for the names in the end (shell_end.py)
           "B": (20, 1, 61), "G": (30, 4, 30), "J": (81, 3, 91), "P": (20, 6, 81), "U": (20, 1, 85), "V": (20, 5, 74),
           "W": (30, 2, 57), "Z": (88, 4, 71), "Q": (93, 4, 87), "'": (29, 6, 97), ".": (89, 7, 53), "-": (20, 2, 85)}
# two that it does not have, drawn in its manner
DRAWN = {"&": """
.ooo...
ooooo..
oo.oo..
ooooo..
.ooo...
oooo.oo
oo.oooo
oo..oo.
ooooooo
.ooo.oo
""", "9": """
.oooo.
oooooo
oo..oo
oo..oo
oooooo
.ooooo
....oo
oo..oo
oooooo
.oooo.
"""}
TOP = 3                                                 # the first line of a letter's inside
NARROWER = {"H": 4, "T": 6}                             # a column that is left out: the inside is at most 7 wide
SPACE = 5
COIN, STAR = (294, 3), (296, 0)                         # animation banks and scripts
MAX_TILES = 380


def shrink(im, scale):
    """An RGBA picture made smaller, with hard edges."""
    a = np.asarray(im, float)
    a = np.dstack([a[..., :3] * a[..., 3:] / 255, a[..., 3]])
    size = round(im.width * scale), round(im.height * scale)
    a = np.dstack([np.asarray(Image.fromarray(a[..., k].astype("float32")).resize(size, Image.LANCZOS)) for k in range(4)])
    solid = a[..., 3] >= 128
    rgb = np.clip(a[..., :3] * 255 / np.maximum(a[..., 3:], 1), 0, 255)
    return Image.fromarray(np.dstack([rgb, solid * 255]).astype("uint8"))


def paste(img, cover, im, at):
    """With a thin dark edge, like the Kongs' own"""
    mask = Image.new("L", img.size)
    mask.paste(im.getchannel("A"), at)
    img.paste((24, 4, 0), (0, 0), mask.filter(ImageFilter.MaxFilter(3)))
    img.paste(im, at, im)
    cover.paste(255, (0, 0), mask)


def paper(layer):
    """The map, with its drawings fainter than on the GBA and without the grain: at this size that is only noise."""
    img = layer.crop((0, 0, 240, 160)).convert("RGB")
    small = lambda im: im.resize((160, 144), Image.LANCZOS)
    a = np.asarray(small(img), float)
    dark = Image.new("L", (162, 146), 255)
    dark.paste(Image.fromarray(np.where(a.mean(2) > 60, 0, 255).astype("uint8")), (1, 1))
    ImageDraw.floodfill(dark, (0, 0), 128)                  # what is dark and reaches the edge is not paper
    inside = np.asarray(dark.crop((1, 1, 161, 145))) != 128
    plain = np.median(a[inside], 0)
    inside = Image.fromarray((inside * 255).astype("uint8")).filter(ImageFilter.MinFilter(5))
    inside = np.asarray(inside.filter(ImageFilter.GaussianBlur(1.5)), float)[..., None] / 255
    drawn = np.asarray(small(img.filter(ImageFilter.MedianFilter(3))), float)
    a = a * (1 - inside) + (drawn * DRAWINGS + plain * (1 - DRAWINGS)) * inside
    return Image.fromarray(a.clip(0, 255).astype("uint8"))


def picture(rom, n):
    layers = {k: im.convert("RGBA") for _, k, im in shell_gba.room_layers(rom, ROOMS[n])[0]}
    img = paper(layers[0])
    cover = Image.new("L", img.size)
    kongs = shrink(layers[3].crop(layers[3].getbbox()), KONGS)
    for k, size, x, y in CORNERS.get(n, ()):
        im = shrink(layers[k].crop(layers[k].getbbox()), size)
        for left in x, 160 - x - im.width:
            paste(img, cover, im, (left, y - im.height))
    paste(img, cover, kongs, ((160 - kongs.width) // 2, 55 - kongs.height // 2))
    cover = np.asarray(cover, float).reshape(18, 8, 20, 8).mean((1, 3)) / 255
    return sc.prepare(img, img.size, gamma=1.25, saturation=1.2), np.where(cover > 0.2, 4, 1)


def inside(base, ch):
    """The pixels {(x, y)} of a letter without its edge"""
    if ch in DRAWN:
        return {(x, y) for y, row in enumerate(DRAWN[ch].split()) for x, c in enumerate(row) if c == "o"}
    sheet, line, left = LETTERS[ch]
    m, _, tiles = base.picture(sheet)
    b = base.at(m[0], m[1] + 40 * line, 40)
    a = np.vstack([np.hstack([base.tile(tiles, v) for v in b[i:i + 20]]) for i in (0, 20)])
    todo, out = {(x, y) for y, x in np.argwhere(a == 2)}, set()
    while todo:                                             # the parts that hang together
        part, new = set(), {todo.pop()}
        while new:
            part |= new
            new = {(x + i, y + j) for x, y in new for i in (-1, 0, 1) for j in (-1, 0, 1)} & todo
            todo -= new
        if min(x for x, _ in part) == left:
            out |= part
    assert out, ch
    cut = NARROWER.get(ch, 99)
    return {(x - left - (x - left > cut), y - TOP) for x, y in out if x - left != cut}


def letter(base, ch, last):
    """(16 x 16 colour numbers, how far it is to the next letter). Neighbours share the edge between them; only the last
    letter of a word has a shadow at its right."""
    fill = inside(base, ch)
    near = lambda s, d: {(x + i, y + j) for x, y in s for i, j in d}
    edge = near(fill, ((1, 0), (-1, 0), (0, 1), (0, -1))) - fill
    shadow = near(fill | edge, ((1, 1), (1, 0)) if last else ((0, 1),))
    a = np.zeros((16, 16), int)
    for s, v in (shadow, 1), (edge, 3), (fill, 2):
        for x, y in s:
            a[y + 1, x + 1] = v
    return a, max(x for x, _ in fill) + 2


def turning(rom, bank, script, width):
    """Eight pictures of `width` x 16 pixels, one after the other"""
    shell_gba.sprite_frame(rom, bank)
    frames = [shell_gba.sprite_frame(rom, bank, script, k)[0] for k in range(8)]
    frames = [f.crop(f.getbbox()) for f in frames]
    scale = min(1, 16 / max(f.height for f in frames), width / max(f.width for f in frames))
    out = Image.new("RGBA", (8 * width, 16))
    for k, f in enumerate(frames):
        f = shrink(f, scale)
        out.paste(f, (k * width + (width - f.width) // 2, (16 - f.height) // 2))
    return out


def build(rom, base, out):
    made = {}
    for n in range(3):
        img, weight = picture(rom, n)
        s = sc.fit_rows(img, dither=0, max_tiles=MAX_TILES, weight=weight)
        out("splash%d.map" % n, shell_title.screen_map(s))
        out("splash%d.tiles" % n, s.tile_bytes())
        out("splash%d.pal" % n, s.palette_bytes())
        made["splash%d" % n] = img, s.image(lambda y, p: 4 * y + p % 4)
    tiles, inc = b"", []
    known = {}
    for n, lines in enumerate(LINES):
        places = []
        for y, line in zip(LINE_Y, lines):
            made_line = [(c, SPACE) if c == " " else (c, letter(base, c, line[i + 1:i + 2] in ("", " ")))
                         for i, c in enumerate(line)]
            x = 80 - sum(q if c == " " else q[1] for c, q in made_line) // 2
            at_line = len(places)
            for i, (c, q) in enumerate(made_line):
                if c == " ":
                    x += q
                    continue
                for part in 0, 8:                           # the right edge of a wide letter at the end of a word
                    piece = q[0][:, part:part + 8]
                    if part == 0 or (piece == 3).any() and line[i + 1:i + 2] in ("", " "):
                        data = b"".join(sc._pack(piece))
                        if data not in known:
                            known[data] = len(tiles) // 16
                            tiles += data
                        places.append((3 * i & 15, y + 16, x + part + 8, known[data]))
                x += q[1]
            assert len(places) - at_line <= 10, line
        inc.append("SplashLetters%d:\n\tdb %d ; sprites of the letters: place in the wave, y, x, tile" % (n, len(places)))
        inc += ["\tdb %d, %d, %d, %d" % p for p in places]
    data, colours = shell_title.obj_tiles(turning(rom, *COIN, 16))
    inc.append("DEF SPLASH_COIN_TILE EQU %d" % (len(tiles) // 16))
    tiles += data
    star, _ = shell_title.obj_tiles(turning(rom, *STAR, 8), colours)
    inc.append("DEF SPLASH_STAR_TILE EQU %d" % (len(tiles) // 16))
    tiles += star
    assert len(tiles) <= 256 * 16
    pal = [(0, 0, 0), (0, 0, 0), (31, 0, 0), (31, 31, 0)]   # the letters' colours in the first game's menu
    pal += [(0, 0, 0)] + [tuple(c) for c in colours]
    out("splash_obj.tiles", tiles)
    out("splash_obj.pal", b"".join(shell_title.rgb555(c) for c in pal))
    out("splash_obj.inc", "\n".join(inc) + "\n")
    return made
