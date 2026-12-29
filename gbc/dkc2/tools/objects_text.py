"""What a bonus room shows as sprites: the stars, which take the place of the air bubble's tiles, and the Kremling's head.

  objects_text.py <baserom.gbc> <folder for text.inc>
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sprites_lib  # noqa: E402

STAR_BANK, STAR_LETTERS = 296, "DggyyyyyDDDgyyy"   # GBA colours 1-15 as dark, gold, yellow
STAR_SCALE = 0.7                                    # 12 pixels wide on the GBA, one sprite here
STAR_ICON = 12, 12                                  # the one beside the counter, without its outline
COLOURS = {"D": 1, "g": 2, "y": 3}


def sprite(px, left, top):
    """The 32 bytes of the 8x16 sprite at left, top of a picture {(x, y): colour 1-3}"""
    out = bytearray()
    for y in range(16):
        row = [px.get((left + x, top + y), 0) for x in range(8)]
        out.append(sum((v & 1) << (7 - x) for x, v in enumerate(row)))
        out.append(sum((v >> 1) << (7 - x) for x, v in enumerate(row)))
    return bytes(out)


def star(gba, frame):
    px = sprites_lib.shrink(gba.pixels(STAR_BANK, 0, frame), STAR_LETTERS, {}, 4, STAR_SCALE)
    left = min(x for x, _ in px)
    width = max(x for x, _ in px) - left + 1
    top = min(y for _, y in px)
    left -= (8 - width) // 2
    return sprite({p: COLOURS[c] for p, c in px.items()}, left, top - 4)


def star_icon(gba):
    """The star beside the counter, as two sprites: the GBA's, enlarged to STAR_ICON and with a dark outline"""
    px = gba.pixels(STAR_BANK, 0, 0)
    left, top = min(x for x, _ in px), min(y for _, y in px)
    size = max(x for x, _ in px) - left + 1, max(y for _, y in px) - top + 1
    shade, shape = Image.new("L", size, 255), Image.new("L", size)
    for (x, y), v in px.items():
        shade.putpixel((x - left, y - top), {1: 40, 2: 120, 3: 190}.get(v, 255))
        shape.putpixel((x - left, y - top), 255)
    shade, shape = (i.resize(STAR_ICON, Image.BICUBIC) for i in (shade, shape))
    left, top = (16 - STAR_ICON[0]) // 2, (16 - STAR_ICON[1]) // 2
    out = {(x + left, y + top): 3 if shade.getpixel((x, y)) > 150 else 2
           for x in range(STAR_ICON[0]) for y in range(STAR_ICON[1]) if shape.getpixel((x, y)) > 110}
    around = lambda x, y: ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
    for p in [p for p in out if all(out.get(q) == 3 for q in around(*p))]:
        out[p] = 3                                              # no single dark dots
    for q in {q for p in out for q in around(*p)} - set(out):
        out[q] = 1
    return sprite(out, 0, 0) + sprite(out, 8, 0)


def kremling(rom):
    """The Kremling of the world map with his mouth open, as three sprites: left and right half, and the mouth, which
    has another palette with pink as its third colour."""
    def pixels(address):
        d = rom[0x41 * 0x4000 + address - 0x4000:][:32]
        return {(x, y): (d[2 * y] >> (7 - x) & 1) | (d[2 * y + 1] >> (7 - x) & 1) << 1 for y in range(16) for x in range(8)}
    head, mouth, snout = pixels(0x5120 + 3 * 64), pixels(0x5120 + 3 * 64 + 32), pixels(0x5320)
    px, pink = {}, {}
    for (x, y), v in mouth.items():
        if v == 2:
            pink[x + 8, y] = 3
        elif v:
            px[x + 8, y] = v
    for dx, part in ((7, snout), (0, head)):
        for (x, y), v in part.items():
            if v:
                px[x + dx, y] = v
                pink.pop((x + dx, y), None)
    return sprite(px, 0, 0) + sprite(px, 8, 0) + sprite(pink, 8, 0)


def db(data):
    return ["\tdb " + ", ".join("$%02x" % b for b in data[i:i + 16]) for i in range(0, len(data), 16)]


def main():
    with open(sys.argv[1], "rb") as f:
        rom = f.read()
    out = ["; made by dkc2/tools/objects_text.py from the two ROMs"]
    gba = sprites_lib.Gba()
    out += ["\tds align[4]", "StarTiles::"]
    for k in range(8):
        out += db(star(gba, k))
    out += ["StarIcon::"] + db(star_icon(gba))
    out += ["KremlingIcon::"] + db(kremling(rom))
    with open(os.path.join(sys.argv[2], "text.inc"), "w") as f:
        f.write("\n".join(out) + "\n")


if __name__ == "__main__":
    main()
