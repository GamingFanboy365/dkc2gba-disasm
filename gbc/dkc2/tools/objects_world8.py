"""What stands and moves in the Lost World (objects_convert.py takes this in and says what a module can have)"""

import os

LEVELS = (42, 43, 44, 45, 46, 146)
BONUS = {42: (159,), 43: (160,), 44: (161,), 45: (162,), 46: (163,), 146: ()}
LISTS_BANK, BANANAS = 0xDF, "Dkc2_Bananas_World8"
OTHER_ROOMS = (47, 48, 49, 50)                        # the rest of Animal Antics


TIRE_FROM = 170                                       # so far above the ground the tyres begin to fall
TIRE_NEARER = 80                                      # and so much nearer to the Kong than on the GBA, where they come from out of sight as well:
                                                      # an object lives no further than 256 pixels from the left edge of the view


def place(conv, cls, name, right, flags, x, y, p):
    if cls == 161:
        conv.add(name, x, conv.on_ground(name, x, y), "Init_RollingTire", ("obj_word", "TIRE_SPEED", p[1] if right else -p[1]))
    elif cls == 162:                                  # all of them roll to the left
        x -= TIRE_NEARER
        ground = round(conv.room.ground_near(x, y, 24, 9999))
        conv.add(name, x, ground, "Init_TireSpawner", ("obj_word", "D2_A", max(y, ground - TIRE_FROM)),
                 ("obj_byte", "D2_B", p[2] * 15 >> 6), ("obj_byte", "D2_B + 1", p[1] >> 4))
    elif cls == 80:                                   # flies as the player wants. p0 frames until it shoots, p1 where to, in eighths
        seconds, first = ((p[0] - 1) // 60 + 1, (p[0] - 1) % 60 + 1) if p[0] else (0, 1)
        assert p[4] == 1280 and seconds < 6
        conv.add(name, x, y, "Init_SteerBarrel", ("obj_byte", "CANNON_OPTIONS", 0x04 if p[0] else 0), ("obj_byte", "CANNON_AIM", p[1] << 5 | 5),
                 ("obj_byte", "CANNON_SECONDS", seconds), ("obj_byte", "CANNON_LIMIT", seconds), ("obj_byte", "STEER_PART", first),
                 *conv.shot(p[2], p[3]), ("obj_word", "CANNON_CAMERA", conv.camera(x, y, -1, -1)))
    else:
        return False
    return True


def files(rom, rooms, dest):
    """Fiery Furnace's ceiling. On the GBA it is there for barrels only, Diddy_Update takes it out of the Kong's collisions (collisionMask
    bit 1): its lower edge per 16 pixels"""
    row = []
    if 45 in rooms:
        polygons = rooms[45].room.ceilings
        for x in range(8, max(a for p in polygons for a, _ in p), 16):
            ys = [y0 + (y1 - y0) * (x - x0) / (x1 - x0) for p in polygons for (x0, y0), (x1, y1) in zip(p, p[1:] + p[:1])
                  if min(x0, x1) <= x < max(x0, x1)]
            row.append(min(max(round(max(ys, default=0)), 0), 255))
    with open(os.path.join(dest, "steer.inc"), "w") as f:
        f.write("; made by dkc2/tools/objects_world8.py from the GBA ROM\nDEF STEER_CEILINGS EQU %d\n" % len(row))
        for i in range(0, len(row), 16):
            f.write("\tdb %s\n" % ", ".join(map(str, row[i:i + 16])))
