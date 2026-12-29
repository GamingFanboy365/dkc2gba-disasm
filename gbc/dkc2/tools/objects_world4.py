"""What stands and moves in World 4, Krazy Kremland (objects_convert.py takes this in and says what a module can have)"""

LEVELS = (20, 21, 22, 23, 24, 25, 26)
BONUS = {20: (110, 109, 111), 21: (113, 112), 22: (114,), 23: (115,), 24: (117, 116), 25: (118, 119), 26: ()}
OTHER_ROOMS = (166, 169, 170)

# From these X on a cart does not jump any more (SkullCart_CheckJump), nor in the zones of type 25
NO_JUMPS = {21: 0x313E, 23: 0x4650, 28: 0x40D5, 124: 0x0E1A, 113: 0x0938, 122: 0x0B7C, 115: 0x05DC, 123: 0x04B0}


def cart(conv, cls, name, x, y):
    """World 5's too: Init_SkullCart193 and so on"""
    more = [("obj_word", "CART2_LAST", conv.px(NO_JUMPS[conv.room.n]))] if conv.room.n in NO_JUMPS else []
    # one such zone a cart, the next ahead of it
    zones = sorted((a, b) for a, b in conv.room.stuck if b > x)
    if zones:
        more += [("obj_word", "CART2_STUCK_FROM", conv.px(zones[0][0])), ("obj_word", "CART2_STUCK_TO", conv.px(zones[0][1]))]
    conv.add(name, x, y, "Init_SkullCart%d" % cls, *more)


def place(conv, cls, name, right, flags, x, y, p):
    if cls in (174, 175, 176):
        cart(conv, cls, name, x, y)
    elif cls == 184:
        v = p[0] if right else -p[0]
        conv.add(name, x, y, "Init_KlankCart", *(("obj_word", f, v) for f in ("CART2_MAX", "CART2_CRUISE", "CART2_SPEED")), *conv.look(right))
    elif cls == 94:                                   # flies on and on
        conv.add(name, x, y, "Init_RedZingerFlying" if p[3] else "Init_ZingerFlying",
                 *conv.patrol(x, y, right, p[2], ("walls", x - 9999, x + 9999)), *conv.look(right))
    elif cls == 110:                                  # waits p3 * 15 / 64 frames first
        conv.walker(name, "Init_SpinyWaits" if p[3] else "Init_Spiny", x, y, right, p[2], None,
                    (("obj_word", "D2_A", p[3] * 15 >> 6),) if p[3] else ())
    elif cls == 140:
        conv.add(name, x, conv.on_ground(name, x, y), "Init_CatO9Tails", *conv.look(right))
    else:
        return False
    return True
