"""World maps from Donkey Kong Land 2 (Game Boy), coloured for the GBC.

The ROM is optional. Its pictures have four shades and no colours, so the colours are ours: the background is found by
filling it in from the sky's and the sea's edges, everything else is one of a few materials by the areas in PICTURES.
The colours of the materials follow DKC2's own maps on the GBA, with the few strong colours for each tile that the GBC
version of the first game has.
"""
import hashlib

import numpy as np
from PIL import Image, ImageDraw

SHA1 = "89cc4f01653a6105ee5c00e10fc65aa1437fd320"
WORLD_TABLE = 0x02, 0x77AD              # for each map: far pointers (high byte first) to tiles and to the tile map
HUFFMAN_TREE, HUFFMAN_ROOT = 0x3D00, 0xFE


class Rom:
    def __init__(self, path):
        with open(path, "rb") as f:
            self.data = f.read()
        if hashlib.sha1(self.data).hexdigest() != SHA1:
            raise SystemExit("%s is not Donkey Kong Land 2 (USA, Europe), SHA-1 %s" % (path, SHA1))

    def far(self, bank, addr):
        """Offset in the ROM of what a far pointer at bank:addr points to."""
        b, high, low = self.data[bank * 0x4000 + addr - 0x4000:][:3]
        return b * 0x4000 + (high << 8 | low) - 0x4000

    def tiles(self, at):
        """Huffman codes, high bit first, with one tree for the whole game; the first byte is the number of tiles."""
        tree = self.data[HUFFMAN_TREE:HUFFMAN_TREE + 0x300]
        size, at, out, node = (self.data[at] or 256) * 16, at + 1, bytearray(), HUFFMAN_ROOT
        while len(out) < size:
            for shift in range(7, -1, -1):
                one = self.data[at] >> shift & 1
                node, inner = tree[node + 0x100 * one], tree[node + 0x200] & (0x80 if one else 0x08)
                if not inner:
                    out.append(node)
                    node = HUFFMAN_ROOT
            at += 1
        return bytes(out[:size])

    def sprites(self, bank, addr, mirrored=False):
        """The pictures of a set of sprites: [{(x, y) from the object's position: 1 light, 2 middle, 3 black}]"""
        d, p = self.data, bank * 0x4000 + addr - 0x4000     # number of pictures; for each: sprites, tiles (packed far
        step = lambda v: v - 256 if v > 127 else v          # pointer); then steps y, x
        count = d[p]
        layout, out = p + 1 + 3 * count, []
        for n in range(count):
            sprites, pointer = d[p + 1 + 3 * n], d[p + 2 + 3 * n] << 8 | d[p + 3 + 3 * n]
            tiles = (pointer >> 11) * 0x4000 + (pointer & 0x1FF) * 0x20
            px = {}
            x = y = 0
            for i in range(sprites):
                y, x = y + step(d[layout]), x + step(d[layout + 1])
                layout += 2
                raw = np.frombuffer(d[tiles + 32 * i:tiles + 32 * i + 32], np.uint8).reshape(16, 2)
                bits = np.unpackbits(raw, axis=1).reshape(16, 2, 8)
                for (v, u), c in np.ndenumerate(bits[:, 0] + 2 * bits[:, 1]):
                    if c:                                   # their palette is $6c: 1 is black, 3 white
                        px.setdefault((-1 - x - u if mirrored else x + u, y + v), 4 - int(c))
            out.append(px)
        return out

    def cells(self, at):
        """Width, height and tile numbers: the last number again, one less, one more, or a new one."""
        width, height = self.data[at:at + 2]
        stream = (self.data[k] >> i & 1 for k in range(at + 2, len(self.data)) for i in range(8))
        value, out = 1, []
        for _ in range(width * height):
            code = next(stream), next(stream)
            value = {(0, 0): value, (0, 1): value - 1, (1, 0): value + 1}.get(code, value) & 0xFF
            if code == (1, 1):
                value = sum(next(stream) << i for i in range(8))
            out.append(value)
        return np.array(out).reshape(height, width)

    def shades(self, world):
        """The whole picture as numbers from 0 (white) to 3 (black). The game shows its tiles inverted (BGP $1b)."""
        bank, addr = WORLD_TABLE
        raw = np.frombuffer(self.tiles(self.far(bank, addr + 6 * world)), np.uint8).reshape(-1, 8, 2)
        bits = np.unpackbits(raw, axis=2, bitorder="big").reshape(len(raw), 8, 2, 8)
        tiles = bits[:, :, 0] + 2 * bits[:, :, 1]
        cells = self.cells(self.far(bank, addr + 6 * world + 3))
        return 3 - tiles[cells].transpose(0, 2, 1, 3).reshape(cells.shape[0] * 8, -1)


# material: colours for white, light grey, dark grey and black
SKY = (128, 196, 255), (88, 160, 240), (72, 136, 216), (56, 112, 192)
SEA = (200, 252, 255), (48, 192, 216), (24, 144, 192), (16, 104, 160)
WOOD = (255, 232, 160), (240, 160, 56), (168, 84, 24), (88, 40, 16)
ROPE = (255, 240, 200), (216, 168, 104), (152, 92, 40), (88, 40, 16)
ROCK = (248, 236, 200), (192, 176, 136), (136, 112, 84), (72, 52, 40)
GREEN = (216, 240, 104), (112, 200, 56), (40, 136, 40), (16, 72, 32)
LAVA = (255, 224, 88), (248, 136, 32), (192, 48, 16), (88, 24, 16)
# the fairground at night: green, brown and honey as on the GBA's map, whose sign has these magenta letters
NIGHT = (255, 248, 192), (112, 112, 208), (32, 32, 96), (40, 20, 24)
MEADOW = (208, 240, 128), (56, 152, 56), (24, 96, 48), (40, 20, 24)
THORNS = (255, 216, 72), (176, 128, 88), (32, 32, 96), (40, 20, 24)
WHEEL = (255, 248, 192), (240, 168, 64), (32, 32, 96), (216, 40, 56)
WHEEL_FOOT = (255, 248, 192), (56, 152, 56), (24, 96, 48), (216, 40, 56)
LAMP = (255, 224, 136), (136, 72, 40), (32, 32, 96), (40, 20, 24)        # names stand over it and the rail's start
RAIL_START = (136, 72, 40), (136, 72, 40), (40, 20, 24), (40, 20, 24)
RAIL = (255, 255, 255), (240, 168, 64), (136, 72, 40), (40, 20, 24)
POST = (255, 224, 136), (56, 152, 56), (136, 72, 40), (40, 20, 24)
FRAME = (255, 216, 72), (56, 152, 56), (16, 56, 40), (40, 20, 24)
LETTERS = (255, 88, 208), (152, 32, 136), (16, 56, 40), (40, 20, 24)
HONEY = (255, 224, 136), (240, 168, 64), (184, 96, 32), (40, 20, 24)
POND = (224, 228, 232), (40, 112, 144), (120, 124, 144), (40, 20, 24)
# the bare forest: the GBA's greens, from the gloom behind to the yellow grass in front, and its light sandy ways
GLOOM = (248, 224, 136), (120, 152, 112), (56, 88, 80), (24, 20, 28)
GRASS = (248, 224, 136), (136, 176, 56), (56, 112, 48), (24, 20, 28)
STRAW = (248, 224, 136), (208, 160, 72), (136, 128, 40), (24, 20, 28)
WAY = (248, 224, 136), (208, 160, 72), (56, 112, 48), (24, 20, 28)
MAST = (248, 224, 136), (208, 160, 72), (56, 88, 80), (24, 20, 28)
HIVE = (248, 224, 136), (232, 160, 56), (56, 88, 80), (24, 20, 28)
HOUSE = (255, 232, 72), (216, 104, 32), (136, 48, 32), (24, 20, 28)
# the keep: grey stone, lilac ice, torches behind the gates; a cold sky and sea
COLD = (152, 184, 240), (232, 240, 255), (112, 144, 216), (40, 32, 56)
ICE_SEA = (232, 240, 255), (56, 120, 192), (112, 144, 216), (40, 32, 56)
STONE = (232, 240, 255), (184, 176, 168), (112, 104, 112), (40, 32, 56)
ICE = (232, 240, 255), (152, 184, 240), (112, 104, 112), (40, 32, 56)
SLATE = (232, 240, 255), (152, 184, 240), (112, 104, 112), (80, 72, 160)
GATE = (255, 224, 104), (240, 144, 40), (240, 144, 40), (40, 32, 56)
TORCH = (255, 224, 104), (240, 144, 40), (112, 104, 112), (40, 32, 56)
HEAD = (232, 240, 255), (168, 184, 144), (96, 120, 104), (40, 32, 56)
PIER = (255, 224, 104), (208, 144, 80), (128, 72, 48), (40, 32, 56)
# the flying ship: a green crocodile with grey rotors over the clouds, the stone tower and the brambles below
HIGH = (248, 252, 255), (96, 176, 248), (64, 128, 216), (24, 32, 48)
SHIP = (248, 252, 255), (112, 200, 104), (40, 128, 72), (24, 32, 48)
ROTOR = (248, 252, 255), (96, 176, 248), (136, 144, 168), (24, 32, 48)
EYE = (232, 48, 48), (112, 200, 104), (40, 128, 72), (24, 32, 48)
TOWER = (248, 252, 255), (96, 176, 248), (168, 160, 152), (72, 40, 32)
CHAIN = (248, 252, 255), (96, 176, 248), (152, 88, 40), (72, 40, 32)
BRAMBLE = (248, 252, 255), (96, 176, 248), (200, 152, 80), (72, 40, 32)
# the Lost World: a grey crater with fire in it over blue water, the khaki head, palms' green, a sky of the lava's yellow
DAWN = (255, 224, 128), (255, 248, 216), (255, 248, 216), (40, 32, 40)
WATER = (255, 248, 216), (104, 192, 240), (40, 120, 200), (24, 64, 136)
CRATER = (255, 248, 216), (184, 168, 112), (112, 104, 112), (40, 32, 40)
FIRE = (255, 224, 128), (248, 128, 32), (200, 48, 24), (40, 32, 40)
KHAKI = (255, 224, 128), (184, 168, 112), (120, 100, 48), (40, 32, 40)
PALMS = (192, 240, 96), (96, 192, 64), (32, 128, 56), (16, 56, 40)

# number of the picture: horizon, height of sky to add on top (`top`: in this shade; else the picture's own once more), pixels of the
# smallest thing that is no cloud or wave, back: material and empty shade above and below the horizon (if not SKY's white and SEA's light grey), material of
# everything else, areas of others (later ones win; True: also over the background), `ground`: areas in the background
PICTURES = {
    0: dict(horizon=160, sky=0, least=150, material=ROCK, areas=[
        (GREEN, [(44, 112), (101, 112), (104, 136), (44, 136)]),
        (GREEN, [(20, 136), (44, 136), (40, 170), (20, 170)]),
        (GREEN, [(88, 136), (106, 136), (106, 170), (80, 170)]),
        (GREEN, [(28, 176), (97, 176), (92, 222), (64, 212), (32, 208)]),
        (GREEN, [(3, 198), (16, 198), (16, 220), (3, 220)]),
        (LAVA, [(43, 136), (86, 136), (84, 152), (48, 152)]),
        (WOOD, [(16, 208), (48, 208), (72, 216), (92, 222), (97, 224), (94, 246), (70, 246), (44, 238), (43, 224), (16, 224)]),
        (LAVA, [(96, 192), (113, 192), (136, 192), (152, 232), (134, 247), (106, 247), (96, 236)]),
        (WOOD, [(128, 164), (159, 164), (159, 194), (130, 194)]),
    ]),
    3: dict(horizon=56, sky=0, least=60, back=((NIGHT, 2), (MEADOW, 1)), material=POST, areas=[
        (THORNS, [(0, 0), (88, 0), (88, 24), (80, 56), (80, 72), (64, 75), (40, 80), (16, 80), (16, 64), (0, 56)], True),
        (WHEEL, [(118, 32), (122, 22), (134, 14), (146, 14), (159, 24), (159, 55), (120, 55)], True),
        (WHEEL_FOOT, [(122, 56), (155, 56), (150, 67), (124, 67)]),
        (LAMP, [(103, 42), (116, 42), (116, 61), (103, 61)]),
        (RAIL, [(80, 56), (92, 55), (128, 87), (159, 87), (159, 93), (128, 95), (102, 82), (94, 72), (86, 63)]),
        (RAIL_START, [(80, 56), (92, 55), (110, 71), (96, 71), (86, 63)]),
        (FRAME, [(4, 85), (20, 79), (84, 71), (96, 74), (96, 92), (88, 106), (76, 118), (68, 116), (62, 103), (50, 99),
                 (40, 104), (39, 118), (24, 128), (18, 124)]),
        (LETTERS, [(9, 90), (24, 86), (48, 82), (88, 76), (91, 80), (90, 94), (86, 101), (78, 110), (72, 111), (64, 100),
                   (49, 97), (40, 102), (34, 117), (25, 121), (21, 118), (14, 104)], True),
        (HONEY, [(86, 112), (95, 112), (98, 130), (98, 141), (102, 142), (105, 132), (113, 112), (121, 112), (126, 133),
                 (128, 136), (131, 134), (135, 124), (138, 120), (148, 120), (151, 134), (151, 144), (153, 152),
                 (157, 166), (159, 172), (159, 191), (146, 193), (134, 193), (124, 190), (116, 186), (112, 180), (112, 170), (112, 165),
                 (104, 164), (96, 167), (80, 167), (72, 162), (69, 156), (72, 146), (78, 140), (82, 130), (86, 120)], True),
        (POND, [(6, 171), (20, 170), (27, 173), (24, 177), (10, 179), (3, 175)], True),
        (POND, [(30, 163), (44, 162), (51, 165), (48, 169), (34, 171), (27, 167)], True),
        (POND, [(62, 187), (76, 186), (83, 189), (80, 193), (66, 195), (59, 191)], True),
    ]),
    4: dict(horizon=0, sky=16, top=3, least=0, back=((SKY, 0), (GRASS, 2)), material=GRASS, ground=[
        (GLOOM, [(0, 0), (159, 0), (159, 46), (140, 58), (112, 50), (96, 44), (60, 40), (40, 44), (0, 40)]),
        (STRAW, [(0, 127), (0, 100), (24, 106), (36, 122), (60, 122), (100, 115), (136, 114), (159, 104), (159, 127)]),
    ], areas=[
        (GLOOM, [(0, 0), (159, 0), (159, 46), (140, 58), (112, 50), (96, 44), (60, 40), (40, 44), (0, 40)]),
        (STRAW, [(0, 127), (0, 100), (24, 106), (36, 122), (60, 122), (100, 115), (136, 114), (159, 104), (159, 127)]),
        (WAY, [(36, 32), (50, 40), (78, 40), (78, 47), (50, 47), (36, 42)]),
        (WAY, [(5, 79), (22, 79), (24, 98), (32, 104), (48, 110), (90, 110), (128, 102), (128, 94), (136, 94), (138, 114),
               (90, 120), (50, 126), (30, 122), (8, 90)]),
        (MAST, [(20, 0), (33, 0), (34, 24), (36, 36), (30, 41), (10, 41), (6, 30)]),
        (WAY, [(126, 60), (138, 60), (142, 99), (133, 99)]),
        (HIVE, [(134, 6), (138, 6), (142, 22), (146, 28), (150, 44), (150, 57), (138, 62), (126, 62), (110, 56), (110, 46),
                (118, 42), (126, 38), (128, 24)]),
        (WAY, [(48, 74), (56, 74), (62, 80), (72, 80), (72, 110), (42, 110)]),
        (HOUSE, [(56, 64), (72, 64), (72, 78), (56, 78)]),
        (HOUSE, [(62, 87), (68, 91), (66, 100), (57, 113), (42, 110), (56, 92)]),
        (HOUSE, [(92, 75), (96, 77), (88, 98), (83, 103), (84, 90)]),
    ]),
    5: dict(horizon=160, sky=16, top=0, least=400, back=((COLD, 0), (ICE_SEA, 1)), material=STONE, areas=[
        (ICE, [(72, 85), (118, 82), (118, 116), (72, 116)]),
        (ICE, [(56, 143), (80, 143), (80, 152), (56, 152)]),
        (ICE, [(120, 143), (143, 143), (143, 152), (120, 152)]),
        (ICE, [(63, 169), (134, 169), (132, 175), (120, 183), (72, 183), (65, 178)], True),
        (SLATE, [(71, 31), (79, 47), (63, 47)]),
        (SLATE, [(118, 31), (126, 47), (111, 47)]),
        (HEAD, [(104, 208), (136, 208), (136, 240), (104, 224)]),
        (HEAD, [(48, 176), (60, 178), (66, 176), (78, 178), (84, 184), (84, 194), (88, 196), (86, 204), (76, 222), (72, 232),
                (50, 232), (48, 224), (44, 218), (46, 212), (40, 217), (36, 217), (30, 210), (28, 204), (30, 201), (40, 198),
                (48, 193), (52, 189), (50, 185)], True),
        (HEAD, [(120, 181), (134, 175), (138, 180), (143, 186), (142, 192), (141, 198), (152, 210), (158, 214), (158, 221),
                (152, 229), (142, 230), (134, 227), (120, 222), (104, 208), (104, 198), (112, 192), (116, 184)], True),
        (ICE, [(50, 226), (70, 226), (70, 247), (52, 247)]),
        (ICE, [(128, 226), (144, 232), (144, 247), (128, 240)]),
        (GATE, [(91, 146), (110, 146), (110, 167), (91, 167)]),
        (TORCH, [(81, 151), (90, 151), (90, 166), (81, 166)]),
        (TORCH, [(110, 151), (119, 151), (119, 166), (110, 166)]),
        (TORCH, [(81, 64), (88, 64), (88, 79), (81, 79)]),
        (TORCH, [(104, 64), (111, 64), (111, 79), (104, 79)]),
        (PIER, [(0, 184), (48, 184), (56, 192), (48, 197), (0, 197)]),
    ]),
    7: dict(horizon=128, sky=16, top=1, least=20, back=((HIGH, 1), (HIGH, 1)), material=SHIP, areas=[
        (ROTOR, [(0, 0), (56, 0), (56, 32), (40, 32), (40, 40), (0, 40)]),
        (ROTOR, [(0, 44), (60, 44), (60, 60), (0, 60)]),
        (ROTOR, [(56, 16), (88, 16), (88, 31), (56, 31)]),
        (ROTOR, [(94, 28), (159, 28), (159, 48), (134, 48), (134, 56), (126, 56), (126, 46), (94, 42)]),
        (ROTOR, [(132, 57), (159, 57), (159, 64), (136, 64)]),
        (ROTOR, [(48, 60), (74, 60), (74, 72), (88, 72), (106, 86), (106, 90), (48, 90)]),
        (TOWER, [(4, 64), (44, 64), (44, 100), (50, 104), (50, 127), (4, 127)]),
        (CHAIN, [(10, 64), (42, 64), (42, 75), (30, 72), (22, 77), (10, 75)]),
        (CHAIN, [(33, 104), (54, 102), (54, 109), (33, 112)]),
        (CHAIN, [(40, 86), (52, 86), (90, 114), (80, 118), (40, 98)]),
        (HIGH, [(116, 0), (159, 0), (159, 27), (116, 27)]),
        (HIGH, [(96, 92), (116, 92), (112, 103), (96, 103)]),
        (CHAIN, [(112, 72), (127, 72), (127, 90), (118, 104), (112, 104)]),
        (BRAMBLE, [(80, 103), (112, 103), (128, 110), (150, 102), (159, 106), (159, 127), (80, 127)]),
        (EYE, [(114, 57), (131, 57), (131, 65), (114, 65)]),
    ]),
    6: dict(horizon=32, sky=16, top=0, least=70, back=((DAWN, 0), (WATER, 2)), material=WATER, areas=[
        (CRATER, [(2, 38), (4, 29), (7, 21), (10, 17), (15, 17), (18, 23), (20, 32), (22, 38), (20, 40), (2, 40)], True),
        (CRATER, [(34, 38), (36, 29), (39, 21), (42, 17), (48, 17), (51, 24), (52, 32), (54, 38), (52, 40), (34, 40)], True),
        (CRATER, [(122, 38), (124, 29), (127, 21), (130, 17), (136, 17), (139, 24), (140, 32), (142, 38), (140, 40), (122, 40)], True),
        (CRATER, [(146, 38), (148, 29), (151, 21), (154, 17), (159, 17), (159, 40), (146, 40)], True),
        (CRATER, [(62, 22), (100, 22), (103, 32), (107, 40), (112, 48), (119, 56), (119, 79), (104, 79), (100, 84),
                  (92, 90), (48, 90), (48, 79), (40, 79), (40, 71), (44, 65), (46, 58), (53, 50), (57, 40), (60, 30)], True),
        (FIRE, [(68, 17), (96, 17), (100, 23), (102, 30), (92, 31), (80, 31), (80, 24), (72, 25), (71, 22)], True),
        (KHAKI, [(66, 45), (71, 44), (74, 49), (78, 45), (84, 45), (88, 52), (89, 59), (96, 61), (102, 68), (103, 80), (98, 86), (88, 90),
                 (80, 95), (76, 101), (68, 104), (56, 103), (49, 98), (47, 90), (49, 72), (50, 63), (53, 56), (62, 53)], True),
        (PALMS, [(0, 99), (10, 99), (24, 108), (40, 110), (56, 118), (68, 127), (0, 127)], True),
        (PALMS, [(159, 99), (150, 99), (136, 106), (120, 112), (104, 116), (92, 127), (159, 127)], True),
    ]),
    1: dict(horizon=64, sky=16, least=400, material=WOOD, areas=[
        (ROPE, [(0, 0), (160, 0), (160, 64), (110, 80), (88, 76), (96, 40), (48, 30), (44, 40), (0, 48)]),
    ]),
}


def fill(open_, seeds):
    """Everything in open_ that hangs together with a seed, corners too."""
    got = open_ & seeds
    while True:
        p = np.pad(got, 1)
        more = open_ & (p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
                        | p[:-2, :-2] | p[:-2, 2:] | p[2:, :-2] | p[2:, 2:])
        if (more == got).all():
            return got
        got = more


def islands(mask, least):
    """The parts of mask with at least so many pixels; the rest are clouds and waves."""
    left, keep = mask.copy(), np.zeros_like(mask)
    while left.any():
        seed = np.zeros_like(mask)
        seed.flat[left.argmax()] = True
        part = fill(left, seed)
        if part.sum() >= least:
            keep |= part
        left &= ~part
    return keep


def picture(rom, world):
    p = PICTURES[world]
    s = rom.shades(world)
    if p["sky"]:
        s = np.vstack([np.full_like(s[:p["sky"]], p["top"]) if "top" in p else s[:p["sky"]], s])
    height, width = s.shape
    y = np.arange(height)[:, None] + np.zeros(width, int) - p["sky"]
    sky = y < p["horizon"]
    edge = np.zeros_like(sky)
    edge[0], edge[-1], edge[:, 0], edge[:, -1] = True, True, True, True
    (above, high), (below, low) = p.get("back", ((SKY, 0), (SEA, 1)))
    empty = fill(sky & (s == high), edge & sky) | fill(~sky & (s == low), edge & ~sky)
    back = ~islands(~empty, p["least"])
    material, over = Image.new("L", (width, height), 0), Image.new("L", (width, height), 0)
    for i, (_, area, *always) in enumerate(p["areas"], 1):
        corners = [(a, b + p["sky"]) for a, b in area]
        ImageDraw.Draw(material).polygon(corners, fill=i)
        ImageDraw.Draw(over).polygon(corners, fill=bool(always))
    ramps = [p["material"]] + [m for m, *_ in p["areas"]] + [above, below]
    ground = Image.fromarray(np.where(sky, len(ramps) - 2, len(ramps) - 1).astype(np.uint8))
    for ramp, area in p.get("ground", ()):
        ImageDraw.Draw(ground).polygon([(a, b + p["sky"]) for a, b in area], fill=len(ramps))
        ramps.append(ramp)
    which = np.where(back & ~np.asarray(over, bool), np.asarray(ground), np.asarray(material))
    ramps = np.array(ramps, np.uint8)
    return Image.fromarray(ramps[which, s])
