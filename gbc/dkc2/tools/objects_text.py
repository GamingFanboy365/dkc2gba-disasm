"""What a bonus room shows as sprites: the stars, which take the place of the air bubble's tiles, and the Kremling's head.

  objects_text.py <baserom.gbc> <folder for text.inc>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sprites_lib  # noqa: E402

STAR_BANK, STAR_LETTERS = 296, "DggyyyyyDDDgyyy"   # GBA colours 1-15 as dark, gold, yellow
STAR_SCALE = 0.7                                    # 12 pixels wide on the GBA, one sprite here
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
    out += ["KremlingIcon::"] + db(kremling(rom))
    with open(os.path.join(sys.argv[2], "text.inc"), "w") as f:
        f.write("\n".join(out) + "\n")


if __name__ == "__main__":
    main()
