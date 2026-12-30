"""What stands and moves in World 4, Krazy Kremland (objects_convert.py takes this in and says what a module can have)"""
import os
from collections import Counter

LEVELS = (20, 21, 22, 23, 24, 25, 26)
BONUS = {20: (110, 109, 111), 21: (113, 112), 22: (114,), 23: (115,), 24: (117, 116), 25: (118, 119), 26: ()}
LISTS_BANK, BANANAS = 0xDC, "Dkc2_Bananas_World4"
OTHER_ROOMS = (166, 169, 170)

# From these X on a cart does not jump any more (SkullCart_CheckJump), nor in the zones of type 25
NO_JUMPS = {21: 0x313E, 23: 0x4650, 28: 0x40D5, 124: 0x0E1A, 113: 0x0938, 122: 0x0B7C, 115: 0x05DC, 123: 0x04B0}

CHASE_SPEED = 0x220                                   # King Zing's in Rambi Rumble (KingZingChase_StateChase)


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
    elif cls == 146:                                  # starts where his way does
        (x, y), = conv.room.paths(conv.room.rom)[p[0]][0][:1]
        conv.add(name, x, y, "Init_KingZingChase")
    elif cls == 212:
        conv.add(name, x, y, "Init_KingZing")         # W4_KingZing brings his sting, the stings he shoots and the four round him
    elif cls == 85 and conv.room.n == 26:
        pass                                          # he leaves the Kremkoin when he is beaten: Dkc2_SpawnKingZingPrize
    elif cls in (256, 257):
        pass                                          # finish(): where there is room for them
    else:
        return False
    return True


HONEY_ROOMS = 20, 25, 30, 109, 111, 118, 166


def finish(conv):
    """Life in the honeycombs, one to a cell of the engine's list and only where it has places left"""
    def cell(x, y):
        return (x >> 7, y >> 7 & 15 if conv.room.tall else 0)

    if conv.room.honey:
        conv.extra.append("\tdb $fb, DKC2_ROPES_STATE\n\tdw 0, 0, Honey_Room%03d" % conv.room.n)
    most, taken = 7 if conv.room.tall else 15, set()
    used = Counter(cell(r[0], r[1]) for r in conv.records)
    for cls, flags, x, y, p in conv.room.actors:
        if cls not in (256, 257):
            continue
        name = "DecorHoneyGrub" if cls == 256 else "DecorHoneyDrip"
        at = cell(conv.px(x), conv.px(y))
        if used[at] < most and at not in taken and len(conv.records) < 250:
            taken.add(at)
            conv.add(name, x, y, "Init_HoneyFace" if cls == 256 else "Init_HoneyLarva", *conv.look(flags & 1))


def honey_boxes(points):
    """The upright boxes (x0, x1, y0, y1) that make up a honey zone: a wall, a floor, or a corner of both"""
    edges = [(a, b) for a, b in zip(points, points[1:] + points[:1]) if a[1] != b[1]]
    levels = sorted({y for _, y in points})
    boxes = []
    for y0, y1 in zip(levels, levels[1:]):
        def ends(y):
            xs = [a[0] + (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) for a, b in edges if min(a[1], b[1]) < y < max(a[1], b[1])]
            assert len(xs) == 2, points
            return min(xs), max(xs)
        top, end = ends(y0 + 0.01), ends(y1 - 0.01)
        if y1 - y0 <= 16 and end[1] - end[0] <= 32 and max(abs(top[0] - end[0]), abs(top[1] - end[1])) > 8 and (y0 == levels[0] or y1 == levels[-1]):
            continue                                    # the slanted end of a wall
        x0, x1 = ends((y0 + y1) / 2)
        if boxes and max(abs(x0 - boxes[-1][0]), abs(x1 - boxes[-1][1])) <= 8:
            old = boxes.pop()
            x0, x1, y0 = min(x0, old[0]), max(x1, old[1]), old[2]
        boxes.append((x0, x1, y0, y1))
    return boxes


def files(rom, rooms, dest):
    from objects_convert import Room, px
    way, circle = Room(rom, 26).paths(rom)[0]
    assert circle
    with open(os.path.join(dest, "kingzing_path.inc"), "w") as f:
        f.write("; made by dkc2/tools/objects_world4.py from the GBA ROM\nKingZing_Path:\n")
        f.writelines("\tdw %d, %d\n" % (px(x), px(y)) for x, y in way)
        f.write(".end:\n")
    way, circle = Room(rom, 25).paths(rom)[0]
    assert not circle
    with open(os.path.join(dest, "kingzing_chase.inc"), "w") as f:
        f.write("; made by dkc2/tools/objects_world4.py from the GBA ROM: frames, speeds\nKingZing_Chase:\n")
        for (x0, y0), (x1, y1) in zip(way, way[1:]):
            x0, y0, x1, y1 = px(x0), px(y0), px(x1), px(y1)
            frames = round(((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5 * 256 / CHASE_SPEED)
            assert 0 < frames < 256
            f.write("\tdb %d\n\tdw %d, %d\n" % (frames, round((x1 - x0) * 256 / frames), round((y1 - y0) * 256 / frames)))
        f.write("\tdb 0\n")
    with open(os.path.join(dest, "honey.inc"), "w") as f:
        f.write("; made by dkc2/tools/objects_world4.py from the GBA ROM: left, right, top, bottom; key for a jump off the wall\n")
        for n in sorted(set(HONEY_ROOMS) & set(rooms)):
            room = Room(rom, n)
            boxes = [box for points in room.honey for box in honey_boxes(points)]
            f.write("Honey_Room%03d::\n\tdb %d\n" % (n, len(boxes)))
            for x0, x1, y0, y1 in boxes:
                away = 0
                if y1 - y0 > x1 - x0:                   # a wall
                    left, right = (any(a <= (y0 + y1) / 2 <= b for a, b in room.column(x)[1]) for x in (x0 - 4, x1 + 4))
                    assert left != right, (n, x0, x1, y0, y1)
                    away = 0x10 if left else 0x20
                    if any(abs(g - y0) <= 1 for x in (x0, (x0 + x1) / 2, x1) for g in room.column(x)[0]):
                        y0 += 2                         # who stands on top of the wall is free
                f.write("\tdw %d, %d, %d, %d\n\tdb $%02x\n" % (px(x0), px(x1), px(y0), px(y1), away))
