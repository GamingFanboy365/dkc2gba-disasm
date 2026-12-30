"""What stands and moves in World 4, Krazy Kremland (objects_convert.py takes this in and says what a module can have)"""
import os

LEVELS = (20, 21, 22, 23, 24, 25, 26)
BONUS = {20: (110, 109, 111), 21: (113, 112), 22: (114,), 23: (115,), 24: (117, 116), 25: (118, 119), 26: ()}
OTHER_ROOMS = (166, 169, 170)

# From these X on a cart does not jump any more (SkullCart_CheckJump), nor in the zones of type 25
NO_JUMPS = {21: 0x313E, 23: 0x4650, 28: 0x40D5, 124: 0x0E1A, 113: 0x0938, 122: 0x0B7C, 115: 0x05DC, 123: 0x04B0}


def cart(conv, cls, name, x, y, base=None):
    """World 5's too: Init_SkullCart193 and so on"""
    more = [("obj_word", "CART2_LAST", conv.px(NO_JUMPS[conv.room.n]))] if conv.room.n in NO_JUMPS else []
    # one such zone a cart, the next ahead of it
    zones = sorted((a, b) for a, b in conv.room.stuck if b > x)
    if zones:
        more += [("obj_word", "CART2_STUCK_FROM", conv.px(zones[0][0])), ("obj_word", "CART2_STUCK_TO", conv.px(zones[0][1]))]
    conv.add(name, x, y, base or "Init_SkullCart%d" % cls, *more)


def place(conv, cls, name, right, flags, x, y, p):
    def all_of(c):                                    # their X
        return sorted((e[2] for e in conv.room.actors if e[0] == c))

    if cls in (174, 175, 176):
        cart(conv, cls, name, x, y, "Init_SkullCartStarts" if cls == 175 and x == all_of(cls)[0] else None)
    elif cls == 178:
        # down (or up) from the start, as the barrel of its group says
        kind = next((q[1] for c, _, _, _, q in conv.room.actors if c == 179 and q[2] == p[1]), 0)
        conv.add(name, x, y, "Init_CartGate", ("obj_byte", "D2_B", p[1] & 0xFF), ("obj_byte", "D2_B + 1", int(kind != 0)))
    elif cls == 179:
        conv.add(name, x, y, "Init_TickBarrel" if p[1] else "Init_CrossBarrel", ("obj_byte", "D2_B", p[2]))
    elif cls == 180:
        kind = next((q[1] for c, _, _, _, q in conv.room.actors if c == 179 and q[2] == p[1]), 0)
        conv.add(name, x, y, "Init_TargetLight", ("obj_byte", "D2_B", p[1] & 0xFF), ("obj_byte", "D2_B + 1", int(kind != 0)))
    elif cls == 185:
        conv.add(name, x, y, "Init_Rival", ("obj_byte", "RIVAL_NUMBER", all_of(185).index(x)), ("obj_word", "RIVAL_END", conv.px(conv.width)))
    elif cls == 186:                                  # throws a barrel at each class 187 before the next of his kind
        end = min((v for v in all_of(186) if v > x), default=1 << 15)
        at = [v for v in all_of(187) if x < v < end]
        assert len(at) <= 2
        if conv.room.n == 21 and x == 8997:        # its rail comes down from above the screen: only objects
            x, y = 9020, 127                          # near the screen are made, so it starts further down
        conv.add(name, x, y, "Init_Thrower", *(("obj_word", "THROW_AT + %d" % (2 * i), conv.px(v)) for i, v in enumerate(at)))
    elif cls == 187:
        pass
    elif cls == 189:
        conv.add(name, x, y, "Init_StartLight")
    elif cls in (190, 191):
        conv.add(name, x, y, "Init_PlusBarrel", *((("obj_word", "D2_A", "-$0300"),) if cls == 191 else ()))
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
    elif cls == 212:
        conv.add(name, x, y, "Init_KingZing")         # W4_KingZing brings his sting, the stings he shoots and the four round him
    elif cls == 85 and conv.room.n == 26:
        pass                                          # he leaves the Kremkoin when he is beaten: Dkc2_SpawnKingZingPrize
    else:
        return False
    return True


def files(rom, rooms, dest):
    from objects_convert import Room, px
    way, circle = Room(rom, 26).paths(rom)[0]
    assert circle
    with open(os.path.join(dest, "kingzing_path.inc"), "w") as f:
        f.write("; made by dkc2/tools/objects_world4.py from the GBA ROM\nKingZing_Path:\n")
        f.writelines("\tdw %d, %d\n" % (px(x), px(y)) for x, y in way)
        f.write(".end:\n")
