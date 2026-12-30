"""What stands and moves in World 7, the Flying Krock (objects_convert.py takes this in and says what a module can have)"""

import os

LEVELS = (40, 41)
BONUS = {40: (158,), 41: ()}
LISTS_BANK, BANANAS = 0xDE, "Dkc2_Bananas_World7"
KROOL_ROOMS = (41, 146)


def place(conv, cls, name, right, flags, x, y, p):
    if cls == 211:
        conv.add(name, 128, 100, "Init_KRool")        # KRool_Start puts him in his place
    elif cls == 85 and conv.room.n in KROOL_ROOMS:
        pass                                          # the barrels he shoots are made by him
    elif cls == 147:
        conv.add(name, x, y, "Init_Screech")          # he goes to where his way begins
    elif cls == 173:                                  # a camera, and an extra life for who has its picture
        conv.add(name, x, y, "Init_RaceBalloon")
    else:
        return False
    return True


SCREECH_SPEED = 413                                   # 1/256 pixel a frame


def files(rom, rooms, dest):
    """Screech's way: pieces of at most 255 frames, dw speed along X and Y; 0 = its end"""
    out = ["; made by dkc2/tools/objects_world7.py from the GBA ROM"]
    if 40 in rooms:
        conv = rooms[40]
        points = conv.room.paths(rom)[0][0]
        out.append("DEF SCREECH_END_X EQU %d\nDEF SCREECH_X EQU %d\nDEF SCREECH_Y EQU %d\nScreechPath:" % (points[-1][0], *points[0]))
        (x, y), rest = points[0], points[1:]
        x, y = x * 256, y * 256
        for px, py in rest:
            left = max(1, round(((px * 256 - x) ** 2 + (py * 256 - y) ** 2) ** 0.5 / SCREECH_SPEED))
            while left:
                n = min(left, 255)
                vx, vy = round((px * 256 - x) / left), round((py * 256 - y) / left)
                out.append("\tdb %d\n\tdw %d, %d" % (n, vx, vy))
                x, y, left = x + n * vx, y + n * vy, left - n
        out.append("\tdb 0")
    else:
        out.append("DEF SCREECH_END_X EQU 0\nDEF SCREECH_X EQU 0\nDEF SCREECH_Y EQU 0\nScreechPath:\n\tdb 0")
    with open(os.path.join(dest, "screech.inc"), "w") as f:
        f.write("\n".join(out) + "\n")
