"""What stands and moves in World 5, Gloomy Gulch (objects_convert.py takes this in and says what a module can have)"""
import os

import objects_world4

LEVELS = (27, 28, 29, 30, 31, 32)
BONUS = {27: (120, 121), 28: (122, 123, 124), 29: (125, 126), 30: (127, 128), 31: (130, 131)}
OTHER_ROOMS = (129, 172, 173)
LISTS_BANK, BANANAS = 0xC3, "Dkc2_Bananas_World5"

OTHERS = {
    52: "darkness in a hidden place", 53: "darkness in a hidden place",
}

GHOST_TOP = 82                  # height of a ghost rope above its place on the GBA
WIND_FOR = 1.0, 0.78            # how strong a wind from behind and one from the front is here: a Kong runs at 2 pixels a frame, not 2.56


def place(conv, cls, name, right, flags, x, y, p):
    if cls == 81:
        conv.kinds[name] += 1                         # files() writes them down
    elif cls == 74:
        conv.add(name, x, y - GHOST_TOP, "Init_GhostRope", ("obj_byte", "GHOST_TIMER", max(p[1], 1)), ("obj_byte", "GHOST_HIDES", p[2]),
                 ("obj_byte", "GHOST_HOLDS_FOR", p[3]))
    elif cls == 269:
        # 32 lower than on the GBA, whose screen shows more above the Kongs
        conv.add(name, x, y + 32, "Init_Bird", *conv.patrol(x, y, right, p[1], ("walls", x - 9999, x + 9999)), *conv.look(right))
    elif cls == 265:
        conv.walker(name, "Init_Spider", x, y, right, p[3], ("range", p[1], p[2]))
    elif cls == 271:
        conv.add(name, x, y, "Init_Butterfly", ("obj_byte", "D2_TIMER", 1))
    elif cls == 26:
        conv.add(name, x, y, "Init_SquawksPurple", *conv.look(right))
    elif cls == 75:
        conv.add(name, x, y, "Init_SquawksTires")
    elif cls == 141:                                          # as class 142, teal
        conv.walker(name, "Init_Kutlass", x, y, right, p[4], ("range", p[2], p[3]),
                    (("obj_word", "D2_A", p[4]), ("obj_byte", "KUTLASS_SKIN", 1)))
    elif cls == 101:
        conv.add(name, x, conv.on_ground(name, x, y), "Init_Kaboom", *conv.look(right))
    elif cls == 213:
        # he waits at (205, 2033), too far from the entrance to be there at once: W5_Kreepy puts him in his place
        conv.add(name, 128, 2100, "Init_KreepyKrow")
    elif cls == 207:
        conv.add(name, x, y, "Init_KreepyHook", ("obj_byte", "KREEPY_HOOK_GROUP", 1 << p[0]))
    elif cls in (193, 194, 195, 196):
        objects_world4.cart(conv, cls, name, x, y)
    elif cls == 177:
        for half in ("Front", "Back"):
            conv.add(name, x, y, "Init_Gate" + half)
    elif cls == 181:
        conv.add(name, x, y, "Init_Kackle", ("obj_byte", "$35", "$%02d" % p[0]))    # KACKLE_TIME, BCD
    elif cls in (182, 183):
        conv.add(name, x, y, "Init_ClockPlus" if cls == 182 else "Init_ClockMinus", ("obj_byte", "D2_A", p[0] if cls == 182 else -p[0]))
    elif cls == 191:                                  # sends the cart back
        conv.add(name, x, y, "Init_PlusBarrel", ("obj_word", "D2_A", "-$0300"))
    else:
        return False
    return True


def has_wind(conv):
    return any(a[0] == 81 for a in conv.room.actors)


def finish(conv):
    if has_wind(conv):
        conv.extra.append("\tdb $fc, DKC2_ROPES_STATE\n\tdw 0, 0, Wind_Room%03d" % conv.room.n)


def files(rom, rooms, dest):
    with open(os.path.join(dest, "wind.inc"), "w") as f:
        f.write("; made by dkc2/tools/objects_world5.py from the GBA ROM\n")
        for n, conv in sorted(rooms.items()):
            if not has_wind(conv):
                continue
            f.write("Wind_Room%03d::\n\tdb WIND_SIDEWAYS\n" % n)
            zones = sorted((x, y, p) for c, _, x, y, p in conv.room.actors if c == 81)
            ends = [x + p[0] for x, _, p in zones[1:]] + [32767]
            for (x, y, p), end in zip(zones, ends):
                assert x + p[1] <= end + 8            # some reach a little into the next; there is only one wind here
                assert max(p[4:8]) < 256
                a, b = (round(v * WIND_FOR[v < 0]) for v in p[8:10])
                f.write("\tdw %d, %d, %d, %d\n\tdb %d, %d\n\tdb %d\n\tdw %d\n\tdb %d\n\tdw %d\n\tdb %d\n"
                        % (x + p[0], min(x + p[1], end), y + p[2], y + p[3], p[4], p[5], p[6], a, p[7], b, p[10]))
            f.write("\tdw 32767\n")
