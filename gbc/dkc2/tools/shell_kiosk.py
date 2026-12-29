"""Klubba's Kiosk from Donkey Kong Land 2 (optional ROM), mirrored and coloured.

On the GBA Klubba stands at the right and looks left; in Donkey Kong Land 2 it is the other way round, so the room is
mirrored here, all but the letters on the roof and on the sign. Klubba is made in shell_keepers.py.
"""
import numpy as np
from PIL import Image, ImageDraw

import shell_dkl2

ROOM_TILES, ROOM_CELLS = (0x1C, 0x4000), (0x1C, 0x4767)
HEIGHT = 104                            # what the text box leaves

# materials: white, light grey, dark grey, black
SKY = (255, 200, 88), (248, 144, 56), (216, 96, 48), (168, 56, 40)
FIELD = (255, 232, 168), (224, 136, 96), (168, 72, 64), (88, 32, 40)
PATH = (255, 232, 168), (240, 176, 112), (176, 96, 64), (88, 32, 40)
ROOF = (255, 255, 255), (232, 96, 104), (176, 40, 64), (80, 16, 40)
WALL = (255, 232, 168), (232, 152, 72), (152, 80, 40), (72, 32, 24)
GLASS = (255, 255, 255), (96, 200, 240), (152, 80, 40), (72, 32, 24)
SIGN = (255, 255, 255), (232, 96, 104), (176, 40, 64), (80, 16, 40)
PLANT = (248, 248, 160), (112, 200, 56), (32, 128, 48), (16, 56, 40)
AREAS = [                               # corners in Donkey Kong Land 2's picture; later ones win
    (SKY, [(0, 0), (160, 0), (160, 25), (0, 25)]),
    (PATH, [(0, 83), (160, 83), (160, 103), (0, 103)]),
    # the other plant is behind Klubba and stays in the field's colours, or it looks like a horn of his
    (PLANT, [(126, 32), (152, 32), (152, 62), (126, 62)]),
    (WALL, [(32, 30), (104, 30), (112, 60), (120, 87), (46, 87), (40, 40)]),
    (ROOF, [(32, 30), (42, 0), (96, 0), (113, 36), (100, 37), (84, 36), (80, 32), (56, 31), (38, 32)]),
    (GLASS, [(47, 38), (72, 38), (72, 63), (49, 63)]),
    (SIGN, [(50, 71), (72, 69), (73, 79), (51, 82)]),
]
HUT = [(33, 30), (112, 34), (103, 38), (103, 58), (106, 60), (118, 87), (48, 87), (42, 40)]     # no field shows inside
WEIGHT = np.ones((18, 20), int)          # of the tiles, for shell_paint.fit: the sign must stay readable
WEIGHT[8:11, 11:14] = 6
LETTERS = [((32, 0, 113, 36), 16), ((50, 68, 74, 83), 39)]     # box, how far right it goes: drawn there unmirrored


def _tiles(raw):
    bits = np.unpackbits(np.frombuffer(raw, np.uint8).reshape(-1, 8, 2), axis=2, bitorder="big").reshape(-1, 8, 2, 8)
    return bits[:, :, 0] + 2 * bits[:, :, 1]


def room(rom):
    """The kiosk, 160 x HEIGHT."""
    at = lambda bank, addr: bank * 0x4000 + addr - 0x4000
    tiles, cells = _tiles(rom.tiles(at(*ROOM_TILES))), rom.cells(at(*ROOM_CELLS))
    shades = 3 - tiles[cells].transpose(0, 2, 1, 3).reshape(cells.shape[0] * 8, -1)
    which = Image.new("L", shades.shape[::-1], 0)
    for i, (_, corners) in enumerate(AREAS, 1):
        ImageDraw.Draw(which).polygon(corners, fill=i)
    which = np.array(which)
    y, x = np.indices(shades.shape)
    edge = (x == 0) | (x == 159) | (y == 0)
    sky = shell_dkl2.fill((shades == 0) & (y < 30), edge)
    hut = Image.new("L", shades.shape[::-1], 0)
    ImageDraw.Draw(hut).polygon(HUT, fill=1)
    field = shell_dkl2.fill((shades == 1) & (y > 25) & (y < 83) & (np.asarray(hut) == 0), edge | (y == 30))
    which[sky], which[field] = 1, 0                             # behind everything
    img = Image.fromarray(np.array([FIELD] + [m for m, _ in AREAS], np.uint8)[which, shades])
    out = img.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    for box, right in LETTERS:
        out.paste(img.crop(box), (box[0] + right, box[1]))
    return out.crop((0, 0, 160, HEIGHT))
