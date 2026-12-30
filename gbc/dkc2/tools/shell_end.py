"""The end: still pictures like the first game's, with the GBA's rooms, sprites, names and letters.

After K. Rool Duel the Kongs find Donkey Kong in the Flying Krock, K. Rool calls from his lair and Cranky has his say; then
the cast of characters by the GBA's own list. After Krocodile Kore: Donkey Kong Island, and the island goes down.
Writes end_NAME.pal, .map and .tiles for each picture; the two with a text box below are used by shell_shop.asm.
"""
import numpy as np
from PIL import Image, ImageChops, ImageFilter

import shell_gba
import shell_screen as sc
from shell_shops import HEIGHT, MAX_TILES
from shell_splash import shrink
from shell_title import screen_map

OUTLINE = 16, 8, 8
LINE = 17                                       # from a name to the next
GREYS = b"".join((v * 0x421).to_bytes(2, "little") for v in (8, 16, 24, 31)) + bytes(56)

# Scenery: room, its layers from the back, left and top edge of the 240 x 216 of it that are shown at 2/3
SHIP, HOLD, NEST, LAVA, SWAMP = (1, (0,), 0, 0), (3, (0,), 20, 10), (6, (0,), 60, 12), (7, (1,), 0, 60), (13, (0,), 40, 0)
FOREST, LIBRARY, KEEP, JUNGLE = (27, (2, 0), 40, 20), (28, (0,), 0, 0), (35, (0,), 60, 0), (42, (0,), 0, 0)
FAIR, BRAMBLES, CAVERN, BEACH = (21, (2,), 0, 40), (40, (0,), 60, 0), (33, (0,), 120, 100), (184, (0,), 0, 0)

# sprites: (bank, animation, frame[, palette]), mirrored, middle, foot; a list of the first is drawn as one, from the back
DIDDY, DIXIE, DONKEY = (0, 0, 0), (1, 0, 0), (247, 4, 0)
# what the GBA draws in two layers: the Krows and their heads, King Zing and his sting, K. Rool and his blunderbuss, clubs
KROW, KREEPY_KROW = [(362, 1, 3), (363, 1, 0)], [(362, 1, 0, 166), (363, 1, 0, 167)]
KING_ZING, KROOL = [(345, 1, 0), (345, 0, 0)], [(353, 6, 0), (354, 6, 0)]
KUDGEL, KLUBBA = [(243, 1, 0), (242, 1, 0, 169)], [(243, 1, 0), (242, 1, 0)]
# the numbers of the names in the GBA's text bank; the first of a group is its heading
PAGES = [
    ((120, 128, 248), SHIP, [3], [(DIDDY, False, 58, 138), (DIXIE, False, 96, 138)]),
    ((72, 160, 248), HOLD, [4, 5, 6, 7], [((325, 0, 0), True, 74, 138), ((307, 0, 0), True, 106, 138), ((329, 0, 0), True, 138, 138)]),
    ((40, 48, 112), FOREST, [8, 9, 10], [((305, 0, 0), True, 34, 138), ((306, 0, 0), True, 84, 96), ((324, 1, 0), True, 130, 120)]),
    ((88, 152, 176), SWAMP, [11, 12], [((330, 0, 0), True, 40, 96), ((327, 0, 0), True, 116, 88)]),
    ((0, 80, 136), CAVERN, [13, 14, 15, 16, 17], [((308, 0, 0), True, 24, 132), ((328, 0, 0), True, 58, 138), ((326, 0, 0), True, 88, 126),
                                                  ((323, 1, 0), True, 118, 140), ((323, 2, 0), True, 142, 120)]),
    ((120, 128, 248), SHIP, [18, 19, 20, 21], [((317, 1, 0), True, 28, 138), ((313, 0, 0), True, 80, 134), ((309, 0, 0), True, 130, 138)]),
    ((48, 0, 0), LAVA, [22, 23, 24], [((312, 0, 0), True, 20, 138), ((315, 1, 0), True, 58, 138), ((316, 1, 0), True, 92, 138), ((319, 0, 0), True, 136, 138)]),
    ((24, 16, 80), FAIR, [25, 26, 27], [((321, 0, 0), True, 30, 138), ((314, 0, 0), True, 80, 134), ((311, 0, 0), True, 132, 138)]),
    ((40, 40, 80), LIBRARY, [28, 29, 30, 31], [((320, 0, 0), True, 28, 138), ((322, 0, 0), True, 72, 138), (KLUBBA, True, 128, 138)]),
    ((112, 160, 248), NEST, [32, 33, 34], [(KROW, False, 38, 138), ((346, 0, 0), True, 120, 128)]),
    ((88, 152, 176), SWAMP, [35, 36], [(KUDGEL, True, 38, 140), (KING_ZING, True, 120, 118)]),
    ((56, 24, 24), LAVA, [49, 37], [(KREEPY_KROW, False, 40, 128), ((365, 0, 0), False, 116, 140)]),
    ((40, 8, 64), KEEP, [38], [(KROOL, True, 80, 138)]),
    ((72, 168, 248), JUNGLE, [39, 40, 41, 42], [((7, 2, 0), False, 28, 138), ((9, 0, 0), False, 82, 128), ((8, 0, 0), False, 134, 138)]),
    ((32, 72, 136), BRAMBLES, [43, 44, 45, 46], [((12, 0, 0), False, 34, 138), ((336, 0, 0), False, 88, 138), ((10, 0, 0), False, 132, 118),
                                                 ((14, 0, 0), False, 72, 104)]),
    ((120, 176, 248), BEACH, [47], [(DIXIE, False, 36, 138), (DONKEY, False, 80, 138), (DIDDY, True, 124, 138)]),
    ((120, 176, 248), BEACH, [48], [((226, 0, 0), False, 22, 138), ([(231, 0, 15), (230, 0, 15)], False, 60, 138), ((234, 0, 0), False, 98, 138),
                                    ((251, 0, 0), False, 138, 138)]),
]


def scenery(rom, sky, room, layers, x, y):
    """Over an even sky, as on the first game's pages"""
    img = Image.new("RGB", (160, 144), sky)
    found = {n: im for _, n, im in shell_gba.room_layers(rom, room)[0]}
    for n in layers:
        im = Image.new("RGBA", (240, 216))
        im.alpha_composite(found[n].crop((x, y, x + 240, y + 216)))
        im = shrink(im, 2 / 3)
        img.paste(im, (0, 0), im)
    return img


def sprite(rom, parts):
    """(picture, origin) of one frame or of several on the same point"""
    parts = [shell_gba.sprite_frame(rom, *p) for p in (parts if isinstance(parts, list) else [parts])]
    left, top = max(o[0] for _, o in parts), max(o[1] for _, o in parts)
    size = left + max(p.width - o[0] for p, o in parts), top + max(p.height - o[1] for p, o in parts)
    out = Image.new("RGBA", size)
    for p, o in parts:
        out.alpha_composite(p, (left - o[0], top - o[1]))
    box = out.getbbox()
    return out.crop(box)


def put(img, cover, im, middle, foot):
    x, y = min(max(middle - im.width // 2, 1), 159 - im.width), foot - im.height
    mask = Image.new("L", img.size)
    mask.paste(im.getchannel("A"), (x, y))
    img.paste(OUTLINE, (0, 0), mask.filter(ImageFilter.MaxFilter(3)))
    img.paste(im, (x, y), im)
    cover.paste(255, (0, 0), mask)


# The menu font has no "&": drawn here in its manner. Its core in red above and dark red below, then yellow all round
AMPERSAND = """
..........
..........
...##.....
..#..#....
..#..#....
...##.....
..##..#...
.#..#.#...
.#...#....
.#..###...
..##..#...
"""


def ampersand(rom, img, x, y):
    core = {(i, j) for j, row in enumerate(AMPERSAND.split()) for i, c in enumerate(row) if c == "#"}
    for i, j in sorted((i + dx, j + dy) for i, j in core for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
        img.putpixel((x + i, y + j + 2), shell_gba.YELLOW)
    for i, j in core:
        img.putpixel((x + i, y + j + 2), shell_gba.RED if j < 7 else shell_gba.DARK_RED)
    return x + 9


def write(rom, img, y, text):
    """The GBA's red and yellow capitals. It has no apostrophe in them: a comma, higher up"""
    text = text.upper()
    x = (160 - sum(9 if c == "&" else shell_gba.menu_glyph(rom, "," if c == "'" else c)[1] for c in text)) // 2
    for c in text:
        if c == "&":
            x = ampersand(rom, img, x, y)
        elif c == "'":
            x = shell_gba.draw_menu_text(rom, img, x, y - 11, ",")
        else:
            x = shell_gba.draw_menu_text(rom, img, x, y, c)


def fit(img, cover, max_tiles=512, letters=0, sprites=12):
    share = np.asarray(cover, float).reshape(18, 8, 20, 8).mean((1, 3))
    weight = np.where(share > 20, sprites, 1)
    weight[:letters] = 8
    s = sc.fit(img, dither=0.1, max_tiles=max_tiles, weight=weight)
    s.pal[s.pal.max(axis=-1) <= 3] = 0                              # black, also below the talking scenes
    return s


def page(rom, names, sky, scene, numbers, sprites):
    img, cover = scenery(rom, sky, *scene), Image.new("L", (160, 144))
    for what, mirrored, middle, foot in sprites:
        im = sprite(rom, what)
        put(img, cover, im.transpose(Image.FLIP_LEFT_RIGHT) if mirrored else im, middle, foot)
    for i, n in enumerate(numbers):
        write(rom, img, 4 + i * LINE + (4 if i else 0), names[n])
    return img, cover, 1 + (4 + len(numbers) * LINE + 4) // 8


# The talking scenes, above the shops' text box: room, left and top edge of the 240 x 156 of it at 2/3, sprites as above
SCENES = {
    "cabin": (0xD8, 0, 52, [(DONKEY, False, 104, 98)]),
    "lair": (0x92, 0, 12, [(KROOL, True, 122, 100)]),
    "shore": (0xB8, 190, 170, [((226, 0, 0), False, 20, 98), (DIDDY, False, 52, 92), (DIXIE, False, 82, 94),
                               ((361, 0, 0), True, 136, 66), ((81, 0, 0), True, 126, 34)]),
}
SUNSET, HORIZON = 0xCD, 88
PICTURES = 18 * 40 + 128                        # bytes of a picture without its tiles
BANKS = {bank: 0x4000 for bank in range(0x46, 0x4D)}            # bytes for them: the first game's pages were there
BANKS.update({0x4D: 0x2000, 0x4E: 0x2000})      # with the tiles of a map (shell_map.asm)


def scene(rom, room, x, y, sprites):
    img, cover = Image.new("RGB", (160, 144)), Image.new("L", (160, 144))
    part = shell_gba.room_picture(rom, room).crop((x, y, x + 240, y + 156))
    img.paste(sc.prepare(part, (160, HEIGHT), gamma=1.1, saturation=1.15), (0, 0))
    for what, mirrored, middle, foot in sprites:
        im = sprite(rom, what)
        put(img, cover, im.transpose(Image.FLIP_LEFT_RIGHT) if mirrored else im, middle, foot)
    return img, cover


def sunset(rom):
    """The Kongs look on as Krocodile Isle goes down, up to its middle in the sea"""
    img = shell_gba.room_picture(rom, SUNSET).convert("RGB")
    isle, _ = shell_gba.sprite_frame(rom, 385)
    isle = isle.crop((0, 0, isle.width, 74))
    dusk = ImageChops.multiply(isle.convert("RGB"), Image.new("RGB", isle.size, (200, 96, 72)))
    img.paste(dusk, (44, HORIZON - 74), isle)
    out = sc.prepare(img.crop((27, 0, 240, 192)), (160, 144), gamma=1.1, saturation=1.1)
    words, black = Image.new("RGB", out.size), Image.new("RGB", out.size)
    write(rom, words, 6, "The End")
    mask = ImageChops.difference(words, black).convert("L").point(lambda v: 255 if v else 0)
    out.paste(OUTLINE, (0, 0), mask.filter(ImageFilter.MaxFilter(3)))
    out.paste(words, (0, 0), mask)
    return out, mask


def build(rom, strings, out):
    """strings: the GBA's texts by number"""
    made, shots = {}, []
    for i, row in enumerate(PAGES):
        img, cover, letters = page(rom, strings, *row)
        shots.append(("ShellEnd_Page%d" % i, "end_page%d" % i, img, fit(img, cover, letters=letters), bytes(64)))
    for name, row in SCENES.items():
        img, cover = scene(rom, *row)
        shots.append(("ShellEnd_%s" % name.capitalize(), "end_" + name, img, fit(img, cover, MAX_TILES, sprites=50), GREYS))
    img, cover = sunset(rom)
    shots.append(("ShellEnd_Sunset", "end_sunset", img, fit(img, cover), bytes(64)))
    rows, room = ["; Made by dkc2/tools/shell_end.py: do not commit", "DEF SHELL_END_PAGES EQU %d" % len(PAGES)], dict(BANKS)
    share = {b: [] for b in BANKS}
    for shot in sorted(shots, key=lambda s: -len(s[3].tiles)):
        size = 6 + PICTURES + 720 + 15 + 16 * len(shot[3].tiles)
        bank = next((b for b in BANKS if room[b] >= size), None)
        if bank is None:
            raise SystemExit("the end's pictures do not fit")
        room[bank] -= size
        share[bank].append(shot)
    for bank, found in share.items():
        if found:
            rows.append('SECTION "Shell end %02x", ROMX, BANK[$%02x]' % (bank, bank))
        for label, name, img, s, more in found:
            out(name + ".pal", s.palette_bytes() + more)
            out(name + ".map", screen_map(s))
            out(name + ".tiles", s.tile_bytes())
            made[name] = img, s.image()
            rows.append("%s:: dw .pal, .map, .tiles\n.pal: INCBIN \"build/gen/shell/%s.pal\"\n.map: INCBIN \"build/gen/shell/%s.map\"\n"
                        "\tds ALIGN[4]\n.tiles: INCBIN \"build/gen/shell/%s.tiles\"" % (label, name, name, name))
    out("end.inc", "\n".join(rows) + "\n")
    return made
