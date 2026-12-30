"""What stands and moves in World 6, K. Rool's Keep (objects_convert.py takes this in and says what a module can have)"""
import os
from collections import Counter

LEVELS = (33, 34, 35, 36, 37, 38, 39)
BONUS = {33: (133, 132), 34: (134, 135), 35: (137, 136), 36: (138, 139), 37: (140, 141), 38: (157,), 39: ()}
LISTS_BANK, BANANAS = 0xC5, "Dkc2_Bananas_World6"

OTHERS = {166: "where the rising floor of Castle Crush changes its speed: files()"}


def place(conv, cls, name, right, flags, x, y, p):
    if cls in (82, 165):
        conv.kinds[name] += 1                         # files() writes them down
    elif cls in (47, 48, 76):                         # as 57, 58 and 78
        conv.way(name, x, y + 20, "Init_Wall", p[0], p[1])
    elif cls == 84:
        conv.add(name, x, y, "ObjInit_BananaBunch_6", bank_0e=True)
    elif cls == 130:
        conv.add(name, x, y, "Init_PuftupSwims", *conv.patrol(x, y, right, p[4], ("range", p[2], p[3])), ("obj_byte", "D2_B", p[5]),
                 *((("obj_word", "OBJ_ANIM", "OBJGFX_PUFTUP_INFLATE"),) if right == bool(p[5]) else ()), *conv.look(right))
    elif cls == 136:                                  # as 135, but flatter
        vx, vy = p[2] * 170 >> 8, p[2] * 85 >> 8
        conv.add(name, x, y, "Init_Shuri", ("obj_word", "OBJ_TARGET_XVEL", vx if right else -vx),
                 ("obj_word", "OBJ_TARGET_YVEL", vy if flags & 2 else -vy))
    elif cls == 138:
        a, b = conv.room.paths(conv.room.rom)[p[2]][0][0]
        conv.add(name, a, b, "Init_ShuriPath", ("obj_word", "D2_A", "W6_Path_Room%03d_%d" % (conv.room.n, p[2])))
    elif cls == 197:
        conv.add(name, 120, 100, "Init_Kerozene")     # Dkc2_Kerozene puts him in his place
    elif cls == 202:
        conv.kinds[name] += 1                         # part of the room's picture: kerozene_convert.py
    elif cls in (259, 270):
        pass                                          # finish(): where there is room for them
    else:
        return False
    return True


def of_class(conv, cls):
    return [(x, y, p) for c, _, x, y, p in conv.room.actors if c == cls]


def finish(conv):
    if conv.room.n in LEVELS:
        decorate(conv)
    n = conv.room.n
    what = "Updrafts" if of_class(conv, 82) else "CastleFloor" if of_class(conv, 165) else None
    if what:
        conv.extra.append("\tdb $fc, DKC2_ROPES_STATE\n\tdw 0, 0, %s_Room%03d" % (what, n))


def decorate(conv):
    """Torches and moths, only where the engine's cells have a place left"""
    def cell(x, y):
        return (x >> 7, y >> 7 & 15 if conv.room.tall else 0)

    most = 7 if conv.room.tall else 15
    used = Counter(cell(r[0], r[1]) for r in conv.records)
    for cls, flags, x, y, p in conv.room.actors:
        if cls not in (259, 270) or used[cell(x, y)] >= most or len(conv.records) >= 250:
            continue
        used[cell(x, y)] += 1
        if cls == 259:
            conv.add("DecorFlame", x, y, "Init_Torch")
        else:
            v = p[1] if flags & 1 else -p[1]
            conv.add("AmbientFlyer", max(x, 0), y, "Init_Moth", ("obj_word", "OBJ_XVEL", v), *conv.look(flags & 1))


def path(way, speed):
    """A circle of lines for W6_FollowPath: its start, then frames and speeds of each line"""
    out = ["\tdw %d, %d" % tuple(way[0])]
    for (x0, y0), (x1, y1) in zip(way, way[1:] + way[:1]):
        long = ((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5
        frames = round(long * 256 / speed)
        assert 0 < frames < 256
        out.append("\tdb %d\n\tdw %d, %d" % (frames, round((x1 - x0) * 256 / frames), round((y1 - y0) * 256 / frames)))
    return out + ["\tdb 0"]


def files(rom, rooms, dest):
    head = "; made by dkc2/tools/objects_world6.py from the GBA ROM"
    things, paths = [head], [head]
    for n, conv in sorted(rooms.items()):
        boxes = of_class(conv, 82)
        if boxes:
            things.append("Updrafts_Room%03d::\n\tdb WIND_UP" % n)
            # from top to bottom, for Wind_Updrafts
            for x, y, p in sorted(boxes, key=lambda b: b[1] + b[2][2]):
                things.append("\tdw %d, %d, %d, %d" % (max(y + p[2], 0), y + p[3], max(x + p[0], 0), x + p[1]))
            things.append("\tdw $7fff")
        floors = of_class(conv, 165)
        if floors:
            things.append("CastleFloor_Room%03d::\n\tdb WIND_FLOOR" % n)
            things += ["\tdw %d, %d" % (y, p[0]) for _, y, p in sorted(floors, key=lambda f: f[1])] + ["\tdw $7fff"]
            things += ["\tdw %d, %d" % (y, p[0]) for _, y, p in sorted(of_class(conv, 166), key=lambda f: -f[1])] + ["\tdw $8000"]
        for k in sorted({p[2] for _, _, p in of_class(conv, 138)}):
            speed, = {p[3] for _, _, p in of_class(conv, 138) if p[2] == k}
            way, circle = conv.room.paths(rom)[k]
            assert circle
            paths += ["W6_Path_Room%03d_%d:" % (n, k)] + path(way, speed)
    for name, lines in ("room_things", things), ("shuri_paths", paths):
        with open(os.path.join(dest, name + ".inc"), "w") as f:
            f.write("\n".join(lines) + "\n")
