"""Kong Kollege from Donkey Kong Land 2 (optional ROM), coloured.

It is the room the GBA has, seen from the same side, so nothing is mirrored and the colours are the GBA's: cream walls,
the alphabet's red and blue border, a purple floor and the sea outside. Wrinkly is made in shell_keepers.py.
"""
import numpy as np
from PIL import Image, ImageDraw

from shell_kiosk import _tiles

ROOM_TILES, ROOM_CELLS = (0x04, 0x72E2), (0x04, 0x722F)
HEIGHT = 104                            # what the text box leaves; the desks in front begin below

# materials: white, light grey, dark grey, black
CREAM, NIGHT, PURPLE = (255, 248, 216), (0, 0, 0), (112, 92, 132)
WALL = CREAM, (224, 200, 136), (152, 96, 64), NIGHT
BEAM = CREAM, (176, 120, 80), (104, 64, 48), NIGHT
BOARD = CREAM, (176, 176, 168), (104, 64, 48), NIGHT
WINDOW = CREAM, (72, 152, 255), (72, 60, 96), NIGHT
PLANTS = CREAM, (72, 176, 88), (72, 60, 96), (200, 88, 56)
SHELF = CREAM, (232, 160, 104), (176, 72, 56), NIGHT
RED = CREAM, (224, 88, 64), PURPLE, NIGHT
BLUE = CREAM, (32, 104, 192), PURPLE, NIGHT
FLOOR = CREAM, (224, 152, 96), PURPLE, NIGHT      # with the desks and stools
POST = CREAM, (208, 128, 80), (104, 64, 48), NIGHT
OUTSIDE = CREAM, (72, 152, 255), PURPLE, NIGHT
AREAS = [                               # corners in Donkey Kong Land 2's picture, the last ones in the area; later ones win
    (BEAM, [(0, 0), (159, 0), (159, 6), (0, 6)]),
    (RED, [(0, 67), (143, 67), (143, 78), (0, 78)]),
    (BLUE, [(0, 79), (143, 79), (143, 86), (0, 86)]),
    (FLOOR, [(0, 85), (159, 85), (159, 127), (0, 127)]),
    (BOARD, [(0, 12), (15, 12), (15, 64), (0, 64)]),
    (WINDOW, [(24, 11), (54, 11), (54, 63), (24, 63)]),
    (WINDOW, [(112, 11), (142, 11), (142, 63), (112, 63)]),
    (PLANTS, [(26, 56), (53, 56), (53, 63), (26, 63)]),
    (PLANTS, [(114, 56), (141, 56), (141, 63), (114, 63)]),
    (SHELF, [(64, 16), (102, 16), (102, 63), (64, 63)]),
    (BEAM, [(144, 24), (159, 24), (159, 31), (144, 31)]),
    (POST, [(144, 32), (151, 32), (151, 87), (144, 87)]),
    (OUTSIDE, [(152, 33), (159, 33), (159, 84), (152, 84)]),
] + [(FLOOR, [(x + a, y) for a, y in corners]) for x in (0, 48) for corners in (
    [(33, 84), (34, 75), (38, 67), (60, 72), (60, 74), (58, 80), (58, 84)],
    [(65, 85), (65, 81), (79, 81), (79, 85)])]

WEIGHT = np.ones((18, 20), int)          # of the tiles, for shell_paint.fit: no red specks on the desks
WEIGHT[8:11, 4:14] = 4


def room(rom):
    """The class room, 160 x HEIGHT."""
    at = lambda bank, addr: bank * 0x4000 + addr - 0x4000
    tiles, cells = _tiles(rom.tiles(at(*ROOM_TILES))), rom.cells(at(*ROOM_CELLS))
    shades = 3 - tiles[cells].transpose(0, 2, 1, 3).reshape(cells.shape[0] * 8, -1)
    which = Image.new("L", shades.shape[::-1], 0)
    for i, (_, corners) in enumerate(AREAS, 1):
        ImageDraw.Draw(which).polygon(corners, fill=i)
    colours = np.array([WALL] + [m for m, _ in AREAS], np.uint8)
    return Image.fromarray(colours[np.asarray(which), shades]).crop((0, 0, 160, HEIGHT))
