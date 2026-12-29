"""Klubba and Wrinkly as sprites, from Donkey Kong Land 2 (optional ROM), coloured after the GBA's.

There Klubba stands at the left and looks right; on the GBA it is the other way round, so he is mirrored. Wrinkly stands
as there. Every picture gets tiles of its own: dkc2/shell_shop.asm copies them when the picture changes.
"""
import numpy as np
from PIL import Image, ImageDraw

import shell_paint
import sprites_lib

# four palettes each, for object palettes 4-7: the Kong uses 0-3. Every letter is a colour
KLUBBA_COLOURS = {"L": (208, 248, 120), "G": (88, 184, 48), "D": (32, 104, 48),              # skin: light, green, shade
                  "S": (248, 224, 192), "T": (200, 136, 96), "B": (120, 64, 48), "K": (16, 24, 24)}  # club, outline
KLUBBA_PALETTES = ["LGK", "GDK", "SBK", "TBK"]
CLUB = [                                # where the club is in each picture, from the point he stands on
    [(-22, -40), (-12, -40), (-11, -33), (-6, -31), (-5, -28), (0, -20), (4, -15), (1, -9), (-4, -10), (-13, -15),
     (-19, -20), (-21, -24)],
    [(-25, -32), (-17, -32), (-15, -27), (-10, -26), (-4, -25), (0, -19), (5, -14), (2, -8), (-4, -9), (-14, -11),
     (-20, -11), (-25, -14)],
    [(-25, -24), (-17, -25), (-12, -20), (-10, -22), (-6, -20), (0, -19), (3, -12), (6, -8), (4, -4), (-2, -5),
     (-10, -6), (-18, -6), (-25, -10)],
]
KLUBBA_FEET = -6                        # below, black inside the outline becomes skin in the shade

WRINKLY_COLOURS = {"G": (144, 208, 56), "D": (56, 128, 24), "N": (248, 176, 120), "O": (184, 88, 48),   # shawl, skin
                   "W": (248, 248, 248), "S": (176, 176, 192),                                       # hair and book
                   "R": (168, 40, 40), "C": (72, 72, 96), "K": (16, 16, 24)}                         # shoes, dress
WRINKLY_PALETTES = ["GDK", "NOK", "WSK", "RCK"]
HAIR = (-24,) * 4 + (-25,) + (-28,) * 3 + (-26,)        # its lowest line in each picture
SHAWL = (-13,) * 5 + (-15,) * 3 + (-14,)                # and the shawl's


def _near(p):
    return (p[0] - 1, p[1]), (p[0] + 1, p[1]), (p[0], p[1] - 1), (p[0], p[1] + 1)


def _klubba(n, px):
    club = Image.new("L", (64, 64), 0)
    ImageDraw.Draw(club).polygon([(a + 32, b + 48) for a, b in CLUB[n]], fill=1)
    on_club = lambda q: q in px and club.getpixel((q[0] + 32, q[1] + 48))
    pic = {}
    for p, shade in px.items():
        if on_club(p):
            pic[p] = "STB"[shade - 1] if shade < 3 or all(map(on_club, _near(p))) else "K"
        else:
            inside = p[1] >= KLUBBA_FEET and all(q in px for q in _near(p))
            pic[p] = "D" if shade == 3 and inside else "LGK"[shade - 1]
    return pic


def _wrinkly(n, px):
    pic = {}
    for (x, y), shade in px.items():
        inside = all(q in px for q in _near((x, y)))
        if y <= SHAWL[n] and x <= (3 if y <= -26 or y >= -15 else 0 if y < -19 else 1):
            look = "GDK"
        elif y <= HAIR[n]:
            look = "WWS" if inside and x > 2 else "WWK"         # dark on the Game Boy, white on the GBA
        elif y <= -15 or (x >= 8 and y <= -12 and n not in (6, 7)) or (x >= 12 and y <= -9):
            look = "NOK"                                        # face, the hand on the page
        elif x >= 6 and y >= (-8 if n < 5 else -5) and y < -2:
            look = "NOK"                                        # the hand below the book
        elif y >= -2:
            look = "RRR" if inside else "RRK"
        else:
            look = "WSC" if inside else "WSK"                   # book and dress
        pic[x, y] = look[shade - 1]
    return pic


# name: (bank and address of the pictures, mirrored, point he or she stands on, colours, palettes, how to colour,
# script (picture, how long): 03:493e, 03:4cf6)
KEEPERS = {
    "klubba": ((0x1D, 0x5440), True, (140, 92), KLUBBA_COLOURS, KLUBBA_PALETTES, _klubba,
               [(0, 6), (1, 6), (2, 48), (1, 6)]),
    "wrinkly": ((0x1E, 0x59E0), False, (20, 100), WRINKLY_COLOURS, WRINKLY_PALETTES, _wrinkly,
                [(0, 12), (1, 12), (2, 12), (3, 12)] * 2 + [(4, 12), (5, 12), (6, 12), (7, 12), (8, 12)]),
}
AREA = 104, 40, 160, 104                # where the background changes with Klubba's pictures
OFF = 40                                # colours further apart than this (red, green and blue added up) need a sprite
FIRST_PALETTE = 4
MAX_TILES = 64                          # per picture: two sets of them, below the Kong's tiles
MAX_PER_LINE = 5                        # of 10: the Kong has up to 5
MAX_SPRITES = 28                        # of 40: the Kong needs up to 12


def pictures(rom, name):
    """Each picture of a keeper: {(x, y) from the point stood on: letter}."""
    (bank, addr), mirrored, _, _, _, colour, _ = KEEPERS[name]
    at = lambda b, a: b * 0x4000 + a - 0x4000
    d, p = rom.data, at(bank, addr)     # number of pictures; for each: sprites, tiles (packed far pointer); steps y, x
    step = lambda v: v - 256 if v > 127 else v
    count = d[p]
    layout, out = p + 1 + 3 * count, []
    for n in range(count):
        sprites, pointer = d[p + 1 + 3 * n], d[p + 2 + 3 * n] << 8 | d[p + 3 + 3 * n]
        tiles = at(pointer >> 11, 0x4000) + (pointer & 0x7FF) * 0x20 - (0x4000 if pointer & 0x7FF >= 0x200 else 0)
        px = {}
        x = y = 0
        for i in range(sprites):
            y, x = y + step(d[layout]), x + step(d[layout + 1])
            layout += 2
            raw = np.frombuffer(d[tiles + 32 * i:tiles + 32 * i + 32], np.uint8).reshape(16, 2)
            bits = np.unpackbits(raw, axis=1).reshape(16, 2, 8)
            for (v, u), c in np.ndenumerate(bits[:, 0] + 2 * bits[:, 1]):
                if c:                   # their palette is $6c: 1 is black, 3 white
                    px.setdefault((-1 - x - u if mirrored else x + u, y + v), 4 - int(c))
        out.append(colour(n, px))
    return out


def in_room(rom, name, room, weight):
    """A keeper as wide as Klubba needs more sprites a line than there are, so the background shows all it can of each
    picture, and sprites the rest: (the screen with the first picture, .maps, what is left of each picture)."""
    _, _, at, colours, _, _, _ = KEEPERS[name]
    pics = pictures(rom, name)
    left, top, right, bottom = AREA
    wide, high = right - left, bottom - top
    sheet = Image.new("RGB", (160, 144 + high))             # the areas of the other pictures below the screen
    places = [(left, top)] + [(i * wide, 144) for i in range(len(pics) - 1)]
    for n, (pic, (x0, y0)) in enumerate(zip(pics, places)):
        img = room.copy()
        for (x, y), ch in pic.items():
            img.putpixel((at[0] + x, at[1] + y), colours[ch])
        if n == 0:
            sheet.paste(img)
        sheet.paste(img.crop(AREA), (x0, y0))
    s = shell_paint.fit(sheet, np.pad(weight, ((0, high // 8), (0, 0)), constant_values=1))
    shown = np.asarray(s.image().convert("RGB"), int)
    rest = [{(x, y): ch for (x, y), ch in pic.items()
             if abs(shown[at[1] + y - top + y0, at[0] + x - left + x0] - colours[ch]).sum() > OFF}
            for pic, (x0, y0) in zip(pics, places)]
    maps = b""
    for x0, y0 in places:                                   # whole rows of 32: cells, then attributes
        rows = [[s.map[y * 20 + x] if x < 20 else (0, 0) for x in range(32)] for y in range(top // 8, bottom // 8)]
        for y, row in enumerate(rows):
            row[left // 8:right // 8] = s.map[(y0 // 8 + y) * 20 + x0 // 8:][:wide // 8]
        flat = [c for row in rows for c in row]
        maps += bytes(k & 255 for k, _ in flat) + bytes(at | (k >> 8) << 3 for k, at in flat)
    s.map, s.shape = s.map[:360], (18, 20)
    return s, maps, rest


def build(rom, name, out, room=None, weight=None):
    """keeper_NAME.inc, .tiles and .pal. False if there is no ROM: the keeper is in the room's picture then.
    With a room, a keeper of which most is in the background; the result is its screen."""
    label = "ShellKeeper_" + name.capitalize()
    if rom is None:
        out("keeper_%s.inc" % name, "DEF SHELL_KEEPER_%s EQU 0\n" % name.upper())
        return False
    _, _, at, colours, palettes, _, script = KEEPERS[name]
    look = sprites_lib.Look({k: tuple(v >> 3 for v in c) for k, c in colours.items()}, palettes, sprite_cost=6)
    tiles, frames, first = b"", [], []
    if room:
        screen, maps, pics = in_room(rom, name, room, weight)
        out("keeper_%s.maps" % name, maps)
    else:
        screen, pics = True, pictures(rom, name)
    for pic in pics:
        own_tiles, rows = {}, []
        price = look.sprite_cost                                # in wrong pixels: dearer sprites are fewer sprites
        while True:
            sprites = sprites_lib.cover(pic, look, price=price)
            if max(sum(y <= v < y + 16 for _, y, *_ in sprites) for v in range(-160, 160)) <= MAX_PER_LINE or price > 200:
                break
            price *= 1.1
        for v in range(-160, 160):                              # still too many: the smallest on that line goes
            while len(there := [r for r in sprites if r[1] <= v < r[1] + 16]) > MAX_PER_LINE:
                sprites.remove(min(there, key=lambda r: len(r[3])))
        for x, y, palette, own in sprites:
            data = b"".join(bytes((sum((own.get((x + c, y + r), 0) & 1) << (7 - c) for c in range(8)),
                                   sum((own.get((x + c, y + r), 0) >> 1) << (7 - c) for c in range(8)))) for r in range(16))
            n = own_tiles.setdefault(data, len(own_tiles) * 2)
            rows.append((at[1] + y + 16, at[0] + x + 8, n, palette + FIRST_PALETTE))
        if len(own_tiles) * 2 > MAX_TILES or len(rows) > MAX_SPRITES:
            raise SystemExit("%s: %d tiles, %d sprites" % (name, len(own_tiles) * 2, len(rows)))
        first.append(len(tiles))
        frames.append((len(own_tiles) * 2, rows))
        tiles += b"".join(own_tiles)
    ends, t = [], 0
    for n, ticks in script:
        t += ticks
        ends.append("%d, %d" % (t, n))
    asm = ["DEF SHELL_KEEPER_%s EQU 1" % name.upper(),
           label + ": db %d ; frames until it starts again" % t, "\tdw .palettes, %s, .pictures" % (".maps" if room else 0),
           "\tdb " + ", ".join(ends) + " ; until when, which picture",
           ".pictures: dw " + ", ".join(".p%d" % i for i in range(len(frames)))]
    for i, (n, rows) in enumerate(frames):
        asm += [".p%d: dw .tiles + %d" % (i, first[i]), "\tdb %d - 1, %d ; tiles, sprites" % (n, len(rows))]
        asm += ["\tdb %d, %d, $%02x, $%02x" % row for row in rows]
    asm += ['.palettes: INCBIN "build/gen/shell/keeper_%s.pal"' % name, "\tds ALIGN[4]",
            '.tiles: INCBIN "build/gen/shell/keeper_%s.tiles"' % name]
    if room:
        asm += ["\tds ALIGN[4]", '.maps: INCBIN "build/gen/shell/keeper_%s.maps"' % name]
        asm += ["DEF SHELL_KEEPER_ROW EQU %d" % (AREA[1] // 8), "DEF SHELL_KEEPER_ROWS EQU %d" % ((AREA[3] - AREA[1]) // 8)]
    out("keeper_%s.inc" % name, "\n".join(asm) + "\n")
    out("keeper_%s.tiles" % name, tiles)
    word = lambda c: (c[0] >> 3 | c[1] >> 3 << 5 | c[2] >> 3 << 10).to_bytes(2, "little")
    out("keeper_%s.pal" % name, b"".join(bytes(2) + b"".join(word(colours[ch]) for ch in p) for p in palettes))
    return screen
