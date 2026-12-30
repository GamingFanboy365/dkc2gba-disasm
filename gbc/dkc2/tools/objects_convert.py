#!/usr/bin/env python3
"""Object lists of the rooms for the GBC engine, from the placements (archive type 6), the banana layouts and the
rope zones (archive type 5) of the GBA ROM. docs/objects.md describes both formats.

The worlds from 4 on have a file each, objects_world4.py and so on. What such a module can have, everything but LEVELS and BONUS left
out where it is not needed (rooms by their GBA numbers; a room the levels part has not converted is passed over):
  LEVELS, BONUS, OTHER_ROOMS     its levels, {level: bonus rooms in the order of their numbers}, other rooms
  OTHERS                         {class: why nothing is made for it}
  place(conv, cls, name, right, flags, x, y, p)     a class of that world's own, for whatever room; False = not mine
  finish(conv)                   after all of a room is placed
  files(rom, rooms, dest)        writes files of its own; rooms: {room: its Converter}
  LISTS_BANK, BANANAS            a bank for what the records of its rooms point to (initialiser lists and groups of bananas; it goes to
                                 more_4.inc and so on), and the label of that bank's copy of the bananas' code (objects_bananas.inc)
The lists of objects of its rooms go to lists_4.inc and so on, which that world's objects_world4.asm takes in.

Usage: objects_convert.py <baserom_us.gba> <out dir>       writes levels.inc, lists.inc, ways*.inc, scale.inc, report.txt
"""
import glob
import importlib
import json
import math
import os
import re
import struct
import sys
from collections import Counter, defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..", "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
from actor_names import CLASSES                       # noqa: E402
from actors import class_table                        # noqa: E402
from common import ROM_BASE, load, u16                # noqa: E402
from decompress import Archive                        # noqa: E402
from levels import REC_SIZE, find_table               # noqa: E402
from objects_fair import KROCKHEADS_STAY, SECONDS, changed                  # noqa: E402

SCALE = 1                                             # size of the levels: main() reads it from the levels part's files
ROPE_STEP = 24                                        # ropes of the rigging, GBA pixels

LEVELS = tuple(range(1, 20))
# bonus rooms of each level in the order of their numbers; the other rooms (warp rooms, the cabin) have no flag
BONUS = {1: (65, 66), 2: (69, 70, 71), 3: (73, 74), 4: (76,), 5: (78, 79), 6: (),
         7: (81, 82, 167), 8: (84, 211, 85), 9: (87,), 10: (89, 90), 11: (92, 93, 94), 12: (),
         13: (97, 96), 14: (98, 99), 15: (100,), 16: (101, 103, 104), 17: (106, 105), 18: (107, 108), 19: ()}
BOSS_ROOMS = (6, 12, 19, 32, 39)
ROOMS = LEVELS + tuple(range(65, 109)) + (167, 168, 211)
# what is too much for a cell is left out in these
WORLDS_1_2 = tuple(range(1, 13)) + tuple(range(65, 96)) + (167, 211) # the others' lists of objects are in a second bank
SPINNING = (18, 37, 107)        # the barrels of these rooms turn as the GBA's do; the older ones as the first game's
UNFINISHED = tuple(range(7, 20)) + tuple(range(81, 109)) + (167, 168, 211)

# bits of the level's flags (wBonusesFound), LevelBonusMasks in src/bank_0f.asm counts the Kremkoins
FLAG_BONUS, FLAG_KREMKOIN, FLAG_DK_COIN, FLAG_FEATHER = 4, 8, 12, 13

# at most this many objects in one cell of the engine's grid, and in a level
SPREAD = 80                     # spread_bananas: so far at most, or it would come and go with the wrong part of the view
CELL_TALL, CELL_WIDE, MOST = 7, 15, 250              # 251 to 255 are the honey, the wind, the bank of the lists, the bonus room and the ropes

# These are placed by their tops, on which one stands: so far above their place on the GBA
KROCKHEAD_TOP, BALLOON_TOP = 6, 24
CATTAIL = 137                   # height of the plants one climbs

# classes that are nothing to touch or that another part makes
OTHERS = {
    3: "entry point, made by the levels part", 21: "entry point, made by the levels part",
    49: "darkness in a hidden place", 56: "darkness in a hidden place", 255: "bubbles in the lava",
    50: "darkness in a hidden place", 54: "darkness in a hidden place", 51: "darkness in a hidden place", 55: "darkness in a hidden place",
    44: "water, made by the levels part", 170: "stars of the two-player game", 171: "stars of the two-player game",
    254: "decoration", 261: "decoration", 262: "decoration", 263: "decoration", 268: "decoration",
    72: "a plant, in the picture; place_ropes lets one climb it", 169: "camera for the photo album",
}
# classes without a handler here yet
KINDS = {2: "BONUS_STARS", 3: "BONUS_DEFEAT", 4: "BONUS_FIND"}     # of bonus rooms
MISSING = {168: "message scroll"}
# parameter 0 of animal crates and signs (4 = the purple parrot, who has no crate and shares Squawks' sign)
CRATES = {0: "ObjInit_AnimalCrate_2", 1: "Init_CrateRattly", 2: "ObjInit_AnimalCrate_4", 3: "Init_CrateSquawks", 5: "Init_CrateSquitter"}
SIGNS = {0: "Rambi", 1: "Rattly", 2: "Enguarde", 3: "Squawks", 4: "Squawks", 5: "Squitter"}
PRIZES = {0: "CHEST_RED_BALLOON", 1: "CHEST_GREEN_BALLOON", 2: "CHEST_BUNCH", 3: "CHEST_BANANA_COIN", 4: "CHEST_DK_COIN",
          5: "CHEST_K", 6: "CHEST_K + 1", 7: "CHEST_K + 2", 8: "CHEST_K + 3", 9: "CHEST_FEATHER",
          10: "CHEST_TNT_BARREL"}
#   parameter 1 of signs; the other numbers are in no room of these worlds, and stop the converter


def s16(d, a):
    return struct.unpack_from("<h", d, a)[0]


def px(v):
    """GBA pixels to GBC pixels"""
    return round(v * SCALE)


speed = px                                            # 1/256 pixels per frame


# ---- the modules of the worlds from 4 on
WORLDS = {w: importlib.import_module("objects_world%d" % w) for w in range(4, 9)
          if os.path.exists(os.path.join(HERE, "objects_world%d.py" % w))}
WORLD_OF = {}                                         # room: its world, for those
for _w, _m in WORLDS.items():
    BONUS.update(_m.BONUS)
    LEVELS += tuple(_m.LEVELS)
    OTHERS.update(getattr(_m, "OTHERS", {}))
    WORLD_OF.update({n: _w for n in tuple(_m.LEVELS) + tuple(n for k in _m.BONUS.values() for n in k) + tuple(getattr(_m, "OTHER_ROOMS", ()))})
ROOMS += tuple(WORLD_OF)
UNFINISHED += tuple(WORLD_OF)


class Rom:
    def __init__(self, path):
        self.d = load(path)
        self.ar = Archive(self.d)
        self.table = find_table(self.d)[0]
        self.classes = class_table(self.d)[0]
        self.sizes = self.object_sizes()
        self.bananas = {}
        with open(os.path.join(ROOT, "symbols", "us.sym")) as f:
            names = f.read()
        for m in re.finditer(r"^([0-9A-F]{8}) gBananas_\w+_(\d+)\b", names, re.M):
            self.bananas[int(m[2])] = int(m[1], 16) - ROM_BASE
        self.bonus_rooms = int(re.search(r"^([0-9A-F]{8}) gBonusRooms\b", names, re.M)[1], 16) - ROM_BASE

    def bonus(self, n):
        """(seconds, enemies or stars to get, name of the kind) in bonus room n, None if there is nothing to win. gBonusRooms: 10 words per
        room; world, room, kind (1 cabin, 2 stars, 3 enemies, 4 find the Kremkoin, 5 warp room), ?, ?, seconds, goal..."""
        for i in range(0x58):
            r = struct.unpack_from("<7I", self.d, self.bonus_rooms + i * 0x28)
            if r[1] == n:
                return (SECONDS.get(n, r[5:])[0], r[6], KINDS[r[2]]) if r[2] in KINDS else None
        return None

    def object_sizes(self):
        """gObjectTypeSizes: per type of zone the sizes of its record and of a point"""
        d, k = self.d, 0
        while True:
            k = d.index(struct.pack("<I", 1), k)
            if k % 4 == 0 and d[k - 16:k] == bytes(16) and d[k + 12:k + 14] == b"\x0a\x06" and all(
                    struct.unpack_from("<I", d, k + 16 * i)[0] == i + 1 for i in range(15)):
                break
            k += 1
        out, i = {}, 0
        while struct.unpack_from("<I", d, k + 16 * i)[0] == i + 1:
            out[i + 1] = d[k + 16 * i + 12:k + 16 * i + 14]
            i += 1
        return out


class Room:
    def __init__(self, rom, n):
        self.n, self.bonus, self.rom = n, rom.bonus(n), rom
        rec = rom.table + n * REC_SIZE
        self.read_zones(rom, u16(rom.d, rec + 10))
        self.read_actors(rom, u16(rom.d, rec + 12))
        self.read_bananas(rom)
        self.tall = False                             # higher than 512 pixels: 128 x 128 cells of objects

    def read_zones(self, rom, i):
        """Polygons of the ground and the rope zones"""
        self.solids, self.decks, self.ropes, self.stuck, self.honey, self.ceilings = [], [], [], [], [], []
        x = rom.ar.load(5, i)
        recs, p = [], 2
        for _ in range(u16(x, 0)):
            kind = u16(x, p)
            size = rom.sizes[kind][0]
            recs.append((kind, struct.unpack_from("<%dh" % (size // 2), x, p)))
            p += size
        p = p + 3 & ~3
        for kind, r in recs:
            a, b = r[1], r[2]
            points = [(a, b)]
            for _ in range(r[3]):
                dx, dy = struct.unpack_from("<2b", x, p)
                p += rom.sizes[kind][1]
                a, b = a + 2 * dx, b + 2 * dy
                points.append((a, b))
            if kind in (1, 2, 4, 11):                                # 11: rails
                (self.solids if r[4] & 6 else self.decks).append(points)
                if kind == 2:
                    self.ceilings.append(points)
            elif kind in (5, 7):
                self.ropes.append((kind, r[8], points))
            elif kind == 21:                                         # honey
                self.honey.append(points)
            elif kind == 25:                                         # a skull cart does not jump here
                self.stuck.append((min(x for x, _ in points), max(x for x, _ in points)))

    def read_actors(self, rom, i):
        """(class, flags, x, y, parameters)"""
        x = rom.ar.load(6, i)
        self.actors, p = [], 2
        for _ in range(u16(x, 0)):
            cls = u16(x, p + 2)
            size = u16(rom.d, rom.classes + cls * 28 + 0x18)
            v = struct.unpack_from("<%dh" % ((size - 4) // 2), x, p + 4)
            self.actors.append((cls, u16(x, p), v[0], v[1], v[2:]))
            p += size

    def paths(self, rom):
        """Points that things fly along: {id: [points of the path that starts there, whether it is a circle]}"""
        x = rom.ar.load(7, u16(rom.d, rom.table + self.n * REC_SIZE + 14))
        points = [struct.unpack_from("<6h", x, 2 + 12 * k) for k in range(u16(x, 0))]
        out = {}
        for k, (_, _, _, name, _, _) in enumerate(points):
            if name < 0:
                continue
            way, n = [], k
            while n >= 0 and n not in way:
                way.append(n)
                n = points[n][4]
            out[name] = [points[w][1:3] for w in way], n == k
        return out

    def read_bananas(self, rom):
        """Middle of each banana (x, y) and whether it is hidden"""
        self.bananas = []
        a = rom.bananas.get(self.n)
        if a is None:
            return
        d = rom.d
        for g in range(s16(d, a)):
            q = struct.unpack_from("<I", d, a + 4 + 4 * g)[0] - ROM_BASE
            left, _, top, _, count = struct.unpack_from("<5h", d, q)
            for k in range(count):
                dx, dy, number = struct.unpack_from("<BBH", d, q + 10 + 4 * k)
                self.bananas.append((left + dx, top + dy - 3, number & 1))

    # ---- ground, in GBA pixels

    def column(self, x):
        """(tops of what one can stand on, [(top, bottom)] of the solid parts) at x + 1/2"""
        x += 0.5
        solid = []
        for p in self.solids:
            c = sorted(crossings(p, x))
            solid += [[a[0], b[0]] for a, b in zip(c[::2], c[1::2])]
        solid.sort()
        joined = []
        for s in solid:
            if joined and s[0] <= joined[-1][1] + 6:
                joined[-1][1] = max(joined[-1][1], s[1])
            else:
                joined.append(s)
        tops = [s[0] for s in joined]
        for p in self.decks:
            tops += [y for y, right in crossings(p, x) if right]
        return sorted(tops), joined

    def ground_near(self, x, y, up=24, down=48):
        """Ground at x nearest to y, None if there is none"""
        t = [g for g in self.column(x)[0] if y - up <= g <= y + down]
        return min(t, key=lambda g: abs(g - y)) if t else None

    def walk(self, x, y, step, width):
        """Goes from x, y in steps of 1 or -1 until a wall or the edge of the room, falling down ledges. Returns the last
        x, y."""
        while 0 <= x + step < width:
            tops, solid = self.column(x + step)
            if any(a < y - 5 < b for a, b in solid):
                break
            below = [t for t in tops if t >= y - 5]
            if not below:
                x += 100 * step                       # falls out of the room
                break
            x, y = x + step, below[0]
        return x, y

    def swim(self, x, y, step, width):
        """The same without falling"""
        while 0 <= x + step < width and not any(a <= y <= b for a, b in self.column(x + step)[1]):
            x += step
        return x

    def way_back(self, entry):
        """Where a Kong comes back to: x, y, and the parameters of the barrel that he is in there, if there is one. The marker's own place;
        its parameters 4 and 5 are where the camera begins. And the animal that he is from there on, or 6. GBA: EnterLevel, PlayerKongs_Spawn, Player_EnterBonusRoom"""
        a = next(a for a in self.actors if a[0] == 3 and a[4][0] == entry)
        near = [b for b in self.actors if b[0] == 21 and abs(b[2] - a[2]) + abs(b[3] - a[3]) < 16]
        return a[2], a[3], near[0][4] if near else None, a[4][7] if 0 <= a[4][7] < 6 else 6


def crossings(points, x):
    """[(y, whether the line goes to the right)] where a polygon crosses the vertical line at x"""
    out = []
    for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
        if (ax <= x) != (bx <= x):
            out.append((ay + (x - ax) * (by - ay) / (bx - ax), bx > ax))
    return out


class Converter:
    def __init__(self, room, level):
        self.room, self.level = room, level
        self.width = max((x for p in room.solids + room.decks for x, _ in p), default=0)
        self.records = []                             # (x, y, state, initialiser list)
        self.report, self.missing, self.kinds = [], Counter(), Counter()
        self.extra = []                               # lines of records of another kind, for finish()
        self.ways, self.bonus = [], room.bonus
        self.bonuses = {r: k for k, r in enumerate(BONUS.get(level, ()))}

    def add(self, name, x, y, base, *fields, bank_0e=False):
        """x, y in GBA pixels. fields: (macro, field, value). Lists of bank $0E can have no fields."""
        assert not (bank_0e and fields)
        self.records.append((px(x), px(y), "$b0" if bank_0e else "DKC2_OBJ_STATE", base, fields))
        self.kinds[name] += 1

    def run(self):
        for a in changed(self.room.n, self.room.actors):
            self.place(*a)
        self.place_bananas()
        self.place_ropes()
        for m in WORLDS.values():
            getattr(m, "finish", lambda conv: None)(self)

    # ---- enemies

    def on_ground(self, name, x, y):
        g = self.room.ground_near(x, y)
        if g is None:
            self.report.append("%s at %d,%d: no ground near it" % (name, x, y))
            return y
        if abs(g - y) > 12:
            self.report.append("%s at %d,%d: ground at %d" % (name, x, y, g))
        return g

    def patrol(self, x, y, right, v, limits, accel=0x10):
        """Target speed and range. limits: (range, start in it), which the GBA game makes shorter at both ends by the way
        an enemy needs to turn, or (first x, last x)."""
        if limits[0] == "range":
            _, size, start = limits
            turn = v * v / (2 * accel) / 256
            minus, plus = max(start - turn, 0), max(size - start - turn, 0)
        else:
            _, a, b = limits
            minus, plus = x - a, b - x
        v = speed(v) if right else -speed(v)
        return [("obj_word", "OBJ_TARGET_XVEL", v), ("obj_word", "RANGE_MINUS", px(minus)),
                ("obj_word", "RANGE_PLUS", px(plus))]

    def walked(self, x, y, right):
        """Where an enemy gets to that only turns at walls"""
        first = 1 if right else -1
        a, h = self.room.walk(x, y, first, self.width)
        b, _ = self.room.walk(a, h, -first, self.width) if 0 <= a < self.width else (x, y)
        c, _ = self.room.walk(x, y, -first, self.width) if not 0 <= a < self.width else (b, y)
        out = (min(x, a, b, c), max(x, a, b, c))
        return "walls", out[0] + 6, out[1] - 6        # half the enemy's width stays outside of the wall

    def walker(self, name, base, x, y, right, v, limits=None, extra=()):
        y = self.on_ground(name, x, y)
        if limits is None:
            limits = self.walked(x, y, right)
        self.add(name, x, y, base, *self.patrol(x, y, right, v, limits), *extra, *self.look(right))

    def way(self, name, x, y, base, to, entry):
        """What leads to room to; entry: where the Kongs come back to, in this room"""
        self.ways.append((to, entry))
        more = [("obj_byte", "D2_B", to), ("obj_byte", "D2_B + 1", entry)]
        if to in self.bonuses:
            more.append(("obj_byte", "ENTRANCE_FLAG", FLAG_BONUS + self.bonuses[to]))
        self.add(name, x, y, base, *more)

    def comes_along(self):
        """Animals that wait in a level also go into its bonus rooms"""
        return (("obj_byte", "ANIMAL_OPEN", 0x80),) if self.room.n in LEVELS else ()

    @staticmethod
    def px(v):
        return px(v)

    @staticmethod
    def radius(r):
        assert 0 < r < 127
        return r

    @staticmethod
    def look(right):
        """Sprites look to the right; attribute bit 5 turns them"""
        return () if right else (("obj_byte", "OBJ_OAM_ATTR", "$20"),)

    def place(self, cls, flags, x, y, p):
        name, right = CLASSES.get(cls, "class %d" % cls), bool(flags & 1)
        if cls in OTHERS:
            return
        if cls in MISSING:
            self.missing[MISSING[cls]] += 1
            return
        if any(m.place(self, cls, name, right, flags, x, y, p) for m in WORLDS.values()):
            return

        def simple(base):
            self.add(name, x, y, base, bank_0e=base.startswith("ObjInit_"))

        def hidden():
            return (("obj_byte", "OBJ_FLAGS", "$01"),) if p[0] else ()

        def kremkoin_flag():
            return FLAG_KREMKOIN + ({r: k for k, r in enumerate(BONUS.get(self.level, ()))}.get(self.room.n, 0))

        if 4 <= cls <= 9:
            # red, green, blue: those that wait for the player and fly up, then those that stay
            simple("ObjInit_ExtraLifeBalloon_%d" % (8, 10, 11, 12, 14, 15)[cls - 4])
        elif cls == 15:
            simple("ObjInit_Barrel_10")
        elif 10 <= cls <= 13:
            simple("ObjInit_KongLetter_%d" % (cls + 2))
        elif cls == 14:
            simple("ObjInit_StarBarrel")
        elif cls in (17, 19, 20, 42, 45):
            y = self.on_ground(name, x, y)
            if cls == 45:
                hits, item = p[0], p[1]
                more = [("obj_byte", "D2_A", hits), ("obj_byte", "D2_B", item)]
                if item == 1:
                    more.append(("obj_byte", "ENTRANCE_FLAG", kremkoin_flag()))
                elif item == 12:
                    more.append(("obj_byte", "ENTRANCE_FLAG", FLAG_DK_COIN))
                elif item == 13:
                    more.append(("obj_byte", "ENTRANCE_FLAG", FLAG_FEATHER))
                elif item > 14:
                    raise SystemExit("room %d: a chest with the unknown item %d" % (self.room.n, item))
                self.add(name, x, y, "Init_Chest", *more)
            else:
                simple({17: "ObjInit_Barrel_9", 19: "ObjInit_Barrel_11", 20: "Init_Crate", 42: "Init_Cannonball"}[cls])
        elif cls == 18:
            simple("ObjInit_DKBarrel_2")
        elif cls == 79:                               # the end of a level that goes on in another room
            self.way(name, x, y + 20, "Init_OpenWay", p[0], 0)
        elif cls in (16, 28, 29, 30, 37, 57, 58, 59, 60, 73, 77, 78):
            if cls == 37:
                # in these rooms (BreakableWall37_Update) it is open for an animal only
                self.add(name, x, y, "Init_AnimalExit") if self.room.n in (102, 166, 173) else simple("ObjInit_ReturnExit")
                return
            base = {16: "Init_BonusBarrel", 28: "Init_OpenWay", 29: "Init_OpenWay", 30: "Init_WarpBarrel", 73: "Init_KongCannon"}.get(cls, "Init_Wall")
            if cls in (28, 29, 57, 58, 59, 60, 77, 78):
                y += 20                               # from the GBA's middle to the bottom of the box
            self.way(name, x, y, base, p[0], p[1])
        elif cls in (34, 35, 38, 70, 71):
            self.cannon(cls, name, x, y, p)
            if cls == 38 and p[7] >= 0:               # leads to another room: the way is in the air above or below it
                assert p[1] in (0, 4)
                self.way(name, x, y + 45 if p[1] else 28, "Init_WayAbove", p[7], 0)
        elif cls == 39:
            self.turning_barrel(name, x, y, p)
        elif cls == 41:
            simple("Init_Hook")
        elif cls == 61:
            simple(CRATES[p[0]])
        elif cls == 67:
            self.add(name, x, y, "Init_%sBarrel" % SIGNS[p[0]], *self.look(right))
        elif cls in (23, 24, 25, 27):
            if cls in (23, 27):                       # the others float
                y = self.on_ground(name, x, y)
            self.add(name, x, y, {23: "Init_Rattly", 24: "Init_Enguarde", 25: "Init_Squawks", 27: "Init_Squitter"}[cls],
                     *self.comes_along(), *self.look(right))
        elif cls == 65:
            # NoAnimalSign_Update has limits for room 87, where there are other ways above and to the right of the sign
            limits = [("obj_byte", "SIGN_TOP", 153), ("obj_word", "SIGN_REACH", 369 - x)] if self.room.n == 87 else []
            self.add(name, x, y, "Init_Sign" + SIGNS[p[0]], ("obj_byte", "D2_B", PRIZES[p[1]]),
                     ("obj_byte", "SIGN_LEFT", int(right)),
                     *((("obj_byte", "ENTRANCE_FLAG", FLAG_DK_COIN),) if p[1] == 4 else ()), *limits)
        elif cls == 68:
            simple("Init_InvincibilityBarrel")
        elif cls == 203:
            # he waits at (265, 41), too far from the entrance to be there at once: Dkc2_Krow puts him in his place
            self.add(name, 128, 100, "Init_Krow")
        elif cls == 205:
            self.add(name, 128, 300, "Init_Kleever")  # Dkc2_Kleever puts him in his place
        elif cls == 210:
            self.add(name, 128, 100, "Init_Kudgel")   # W3_Kudgel puts him in his place
        elif cls == 207 and p[0] in (0, 1, 2):
            pass                                      # write_hooks; Kleever lets them down
        elif cls == 85 and self.room.n in BOSS_ROOMS:
            pass                                      # comes when the boss is beaten
        elif cls == 85:
            self.add(name, x, y, "Init_Kremkoin", ("obj_byte", "ENTRANCE_FLAG", kremkoin_flag()))
        elif cls == 86:
            self.add(name, x, y, "Init_BananaCoin", *hidden())
        elif cls == 87:
            self.add(name, x, y, "Init_DkCoin", ("obj_byte", "ENTRANCE_FLAG", FLAG_DK_COIN))
        elif cls == 88:
            simple("Init_GoldenFeather")
        elif cls == 95:
            y = self.on_ground(name, x, y)
            self.add(name, x, y, "Init_LevelTarget",
                     ("obj_word", "D2_A", "Dkc2_Prizes_Coins" if self.room.n == 5 else "Dkc2_Prizes_Bananas"))
        elif cls == 89:
            simple("Init_RedZinger" if p[2] else "Init_Zinger")
        elif cls == 90:
            red = p[5]
            self.add(name, x, y, "Init_RedZingerFlying" if red else "Init_ZingerFlying",
                     *self.patrol(x, y, right, p[4], ("range", p[2], p[3])), *self.look(right))
        elif cls == 91:
            down = flags & 2
            f = self.patrol(x, y, down, p[4], ("range", p[2], p[3]))
            f[0] = ("obj_word", "OBJ_TARGET_YVEL", f[0][2])
            self.add(name, x, y, "Init_RedZinger" if p[5] else "Init_Zinger", *f)
        elif cls in (96, 102):
            self.walker(name, {96: "Init_Neek", 102: "Init_Klomp"}[cls], x, y, right, p[2])
        elif cls in (97, 103):
            self.walker(name, {97: "Init_Neek", 103: "Init_Klomp"}[cls], x, y, right, p[4], ("range", p[2], p[3]))
        elif cls in (98, 99, 100):
            y = self.on_ground(name, x, y)
            self.add(name, x, y, {98: "Init_Klobber", 99: "Init_KlobberYellow", 100: "Init_KlobberBlack"}[cls], *self.look(right))
        elif cls in (104, 105):
            v, limits = (p[2], None) if cls == 104 else (p[4], ("range", p[2], p[3]))
            self.walker(name, "Init_ClickClack", x, y, right, v, limits, (("obj_word", "D2_A", speed(v)),))
        elif cls in (106, 107):
            v, limits = (p[2], None) if cls == 106 else (p[4], ("range", p[2], p[3]))
            self.walker(name, "Init_Kruncha", x, y, right, v, limits)
        elif cls == 112:
            top = y - p[3]
            self.add(name, x, y, "Init_Klinger", ("obj_word", "D2_A", px(top)), ("obj_word", "D2_B", px(top + p[2])),
                     *self.look(right))
        elif cls == 114:
            self.add(name, x, y, "Init_Flitter", *self.look(right))
        elif cls == 115:
            self.add(name, x, y, "Init_Flitter", *self.patrol(x, y, right, p[4], ("range", p[2], p[3])), *self.look(right))
        elif cls == 113:                              # flies on and on
            self.add(name, x, y, "Init_Flitter", *self.patrol(x, y, right, p[2], ("walls", x - 9999, x + 9999)),
                     *self.look(right))
        elif cls in (93, 117):                        # in a circle
            v, red = -p[4] if flags & 4 else p[4], cls == 93 and p[5]
            base = "Init_FlitterCircle" if cls == 117 else "Init_RedZingerCircle" if red else "Init_ZingerCircle"
            self.add(name, x, y, base, ("obj_word", "D2_A", (p[3] & 255) << 8), ("obj_word", "OBJ_XVEL", v),
                     ("obj_word", "OBJ_TARGET_XVEL", v), ("obj_byte", "$3a", self.radius(p[2])))
        elif cls == 92:                               # in a part of one
            low, high, start, v, red = p[3], p[4], p[5], p[6], p[7]
            v = -v if flags & 4 else v
            self.add(name, x, y, "Init_RedZingerArc" if red else "Init_ZingerArc", ("obj_word", "D2_A", (start & 255) << 8),
                     ("obj_word", "OBJ_XVEL", v), ("obj_word", "OBJ_TARGET_XVEL", v), ("obj_byte", "$3a", self.radius(p[2])),
                     ("obj_word", "$2e", (low & 255) << 8), ("obj_word", "$30", (high & 255) << 8))
        elif cls == 116:
            down = flags & 2
            f = self.patrol(x, y, down, p[4], ("range", p[2], p[3]))
            f[0] = ("obj_word", "OBJ_TARGET_YVEL", f[0][2])
            self.add(name, x, y, "Init_FlitterUpDown", *f)
        elif cls == 142:
            self.walker(name, "Init_Kutlass", x, y, right, p[4], ("range", p[2], p[3]), (("obj_word", "D2_A", speed(p[4])),))
        elif cls == 111:
            self.walker(name, "Init_Spiny", x, y, right, p[4], ("range", p[2], p[3]))
        elif cls == 152:
            assert 0 <= p[2] < 15                     # the lists in dkc2/objects_world3.asm
            self.add(name, x, y, "Init_Kloak", ("obj_word", "D2_A", "W3_KloakPath%d" % p[2]), *self.look(right))
        elif cls == 128:
            self.add(name, x, y, "Init_PuftupBurst", ("obj_byte", "D2_A", p[2]), *self.look(right))
        elif cls == 137:
            self.add(name, x, y, "Init_ShuriWait", *self.look(right))
        elif cls == 83:
            self.add(name, x, y, "Init_Glimmer", *self.look(right))
        elif cls == 120:
            time = p[2] if p[2] > 0 else next(b[4][2] for b in self.room.actors if b[0] == 121 and b[4][1] == p[1])
            self.add(name, x, y - KROCKHEAD_TOP, "Init_KrockheadCalled", ("obj_byte", "D2_A", p[1]), ("obj_byte", "D2_B", round(time * KROCKHEADS_STAY / 2)))
        elif cls == 121:
            self.add(name, x, y, "Init_KrockheadBarrel", ("obj_byte", "D2_A", p[1]), ("obj_byte", "D2_B", round(p[2] * KROCKHEADS_STAY / 2)))
        elif cls == 134:                              # there and back in one jump each
            assert p[2:5] == (140, 80, 512)           # Dkc2_KaboingScriptK
            y = self.on_ground(name, x, y)
            self.add(name, x, y, "Init_Kaboing", ("obj_word", "D2_A", speed(p[4] if right else -p[4])),
                     ("obj_word", "D2_B", "Dkc2_KaboingScriptK"), ("obj_byte", "D2_TIMER", 30),
                     ("obj_word", "RANGE_MINUS", 2), ("obj_word", "RANGE_PLUS", px(p[2]) - 2), *self.look(right))
        elif cls == 267:
            assert p[3] == 128
            shared = self.room.bonus and self.room.bonus[2] == "BONUS_DEFEAT"            # as green as the icon there: one palette less
            self.walker(name, "Init_Frog", x, y, right, p[3], ("range", p[1], p[2]),
                        [("obj_byte", "OBJ_PALETTE", "PAL_DKC2_KREMLING")] if shared else ())
        elif cls in (108, 109):
            v, limits = (p[2], None) if cls == 108 else (p[4], ("range", p[2], p[3]))
            self.walker(name, "Init_Klampon", x, y, right, v, limits)
        elif cls == 118:
            self.add(name, x, y - KROCKHEAD_TOP, "Init_Krockhead", ("obj_byte", "D2_B", int(p[1] == 1)),
                     *self.first_wait(p))
        elif cls == 119:
            # the same height with this engine's gravity after a bounce ($50, GBA: $46)
            self.add(name, x, y - KROCKHEAD_TOP, "Init_KrockheadSnapper", ("obj_word", "D2_A", speed(p[0] * 1.069)))
        elif cls in (127, 129, 131):
            f = ()
            if cls == 129:
                assert not p[5]                       # large on the way up
                f = self.patrol(x, y, flags & 2, p[4], ("range", p[2], p[3]))
                f[0] = ("obj_word", "OBJ_TARGET_YVEL", f[0][2])
                if not flags & 2:
                    f.append(("obj_word", "OBJ_ANIM", "OBJGFX_PUFTUP_INFLATE"))
            self.add(name, x, y, {127: "Init_Puftup", 129: "Init_PuftupPatrol", 131: "Init_PuftupRise"}[cls], *f,
                     *self.look(right))
        elif cls == 139:
            self.add(name, x, y, "Init_MiniNecky", ("obj_byte", "D2_A", max(p[2] * 15 >> 6, 1)), *self.look(right))
        elif cls in (143, 144):
            reach, delay = p[2:4] if cls == 143 else p[5:7]
            reach = 120 if reach < 0 else reach
            f = [("obj_byte", "KROOK_RANGE", px(reach)), ("obj_byte", "KROOK_AIM", min(delay * 15 >> 6, 254))]
            if cls == 143:
                self.add(name, x, self.on_ground(name, x, y), "Init_KrookStanding", *f, *self.look(right))
            else:
                self.walker(name, "Init_Krook", x, y, right, p[4], ("range", p[2], p[3]),
                            f + [("obj_byte", "KROOK_WALKS", 1)])
        elif cls == 149:
            aim, pattern, shots = p[6:9]
            assert shots < 3 and pattern < 3          # barrels, balls, or balls of two speeds in turn
            f = [("obj_word", "D2_B", "Dkc2_Kannon_" + ("Single", "Three", "Quick")[pattern]),
                 ("obj_byte", "KANNON_SHOTS", (2 if aim == 2 else 0) + (1, 0, 4)[shots]),
                 ("obj_byte", "D2_TIMER", 45 if pattern else 105)]
            if aim == 2:
                f.append(("obj_word", "OBJ_ANIM", "OBJGFX_KANNON_IDLEUP"))
            self.add(name, x, self.on_ground(name, x, y), "Init_Kannon", *f, *self.look(aim == 1))
        elif cls == 163:
            self.add(name, x, y - BALLOON_TOP, "Init_Balloon")
        elif cls == 164:
            self.add(name, x, y, "Init_Steam")
        elif cls == 167:
            y = self.on_ground(name, x, y)
            self.add(name, x, y, "Init_Clapper", ("obj_word", "D2_A", p[0] * 15 >> 6), ("obj_byte", "D2_B", p[1]),
                     *self.look(right))
        elif cls == 122:
            a = self.room.swim(x, y, -1, self.width) + 12, self.room.swim(x, y, 1, self.width) - 12
            self.add(name, x, y, "Init_Flotsam", *self.patrol(x, y, right, p[2], ("walls",) + a), *self.look(right))
        elif cls == 123:
            self.add(name, x, y, "Init_Flotsam", *self.patrol(x, y, right, p[4], ("range", p[2], p[3])), *self.look(right))
        elif cls == 125:
            self.add(name, x, y, "Init_Lockjaw", *self.patrol(x, y, right, p[4], ("range", p[2], p[3])),
                     ("obj_byte", "D2_THROW", min(speed(p[4]), 255)), *self.look(right))
        elif cls == 135:
            vx, vy = speed(p[2] * 85 >> 8), speed(p[2] * 170 >> 8)
            self.add(name, x, y, "Init_Shuri", ("obj_word", "OBJ_TARGET_XVEL", vx if right else -vx),
                     ("obj_word", "OBJ_TARGET_YVEL", vy if flags & 2 else -vy))
        elif cls == 133:
            y = self.on_ground(name, x, y)
            v, script, wait = p[2], p[4], p[5]
            # five scripts for those that move and five for those that stay; F, G and H are B, C and D again
            letter = "ABCDE"[script] if v else "BCDIJ"[script]
            self.add(name, x, y, "Init_Kaboing", ("obj_word", "D2_A", speed(v)),
                     ("obj_word", "D2_B", "Dkc2_KaboingScript" + letter), ("obj_byte", "D2_TIMER", max(wait, 1)),
                     *self.look(right))
        else:
            self.missing["%s (class %d)" % (name, cls)] += 1

    # ---- barrels to be shot from

    def cannon(self, cls, name, x, y, p):
        """AIM: high nibble at rest, low nibble the shot, in 16ths of a turn from upwards"""
        full = speed(0x700)
        move = []
        if cls in (38, 70, 71):                       # arrow barrel, or for one Kong: wait, direction, coast, lock
            rest = aim = p[1] * 2
            turn, options, coast, lock = 7, 0x08, p[2], p[3]
            if self.room.n not in WORLDS_1_2:
                coast = self.longer(coast, aim)
            elif aim == 0:                            # rises 78 pixels after that, 112 with the GBA's gravity of $38
                coast += 6
        elif cls == 35:                               # turns to its aim and shoots
            # AutoFireBarrel_ReadPlacement: p8 = 0 does not turn, 1 has 8 directions and 2 has 16
            rest, aim, coast, lock = p[10] * 2, (p[11] if p[8] and p[11] >= 0 else p[10]) * 2, p[12], p[13]
            if p[8] == 2:
                rest, aim = p[10:12]
            turn, options = 2, 0x08                   # GBA: a 16th in |p9| = 10 frames, 1.6 here
            if p[1] == 1:                             # moves along X all the time
                options |= 0x03
                v = speed(p[7])
                move = [("obj_word", "OBJ_TARGET_XVEL", -v if p[2] else v), ("obj_word", "RANGE_MINUS", px(p[6])),
                        ("obj_word", "RANGE_PLUS", px(p[4] - p[6]))]
            elif p[1]:
                raise SystemExit("room %d: a barrel that moves in the unknown way %d" % (self.room.n, p[1]))
            if self.room.n not in WORLDS_1_2:
                coast = self.longer(coast, aim)
            elif aim in (4, 12) and coast < 60:       # as above: falls 122 pixels in 28 frames, on the GBA in 33
                coast += 5
        else:                                         # waits for the jump button
            rest, aim, coast, lock = p[11] * 2, p[12] * 2, p[13], p[14]
            if p[11] < 0:                             # BarrelCannonData.aimFrom, aimTo: none, it stays as it is
                rest = p[10] * 2
                aim = rest if p[12] < 0 else aim
            turn, options = 7, 0
            if p[8] == 2:                             # swings between the two
                options, turn = 0x40, max(1, abs(p[9]) // 16)
                if p[9] < 0:                          # begins with the way back
                    rest, aim = aim, rest
            elif p[8] == 3 and self.room.n in SPINNING:
                self.spinning_barrel(name, x, y, p)
                return
            elif p[8] not in (0, 3):
                raise SystemExit("room %d: a barrel that turns in the unknown way %d" % (self.room.n, p[8]))
            elif p[8] == 3:                           # turns round and round with a Kong inside, p9 / 256 of a 16th a frame
                rest = aim = p[10] * 2
                options, turn = 0x20, round(p[9] / 16) & 255
            if p[1] == 1:                             # moves along X all the time
                options |= 0x03
                v = speed(p[7])
                move = [("obj_word", "OBJ_TARGET_XVEL", -v if p[2] else v), ("obj_word", "RANGE_MINUS", px(p[6])),
                        ("obj_word", "RANGE_PLUS", px(p[4] - p[6]))]
            elif p[1] == 5:                           # moves along X with a Kong inside
                options |= 0x02
                move = [("obj_word", "OBJ_TARGET_XVEL", speed(p[7])), ("obj_word", "RANGE_MINUS", 0),
                        ("obj_word", "RANGE_PLUS", px(p[4]))]
            elif p[1]:
                self.report.append("%s at %d,%d: moves in a way not made here (%d)" % (name, x, y, p[1]))
            if self.room.n not in WORLDS_1_2 and not options & 0x60:
                coast = self.longer(coast, aim)
        # the engine gives both axes the whole speed when it shoots at 45 degrees
        # and between those, one of them the whole and one the half
        v = round(full * (1, 0.9, 0.707, 0.9)[aim % 4]) if options not in (0x20, 0x40) else full
        camera = {0: 0x8650, 4: 0x731E, 8: 0x0A50, 12: 0x731E + 0x64}.get(aim, 0x731E if aim < 8 else 0x7381)
        base = "Init_BarrelCannon"
        if cls in (38, 70, 71):                       # pictures to the right are turned round for the left
            options |= 0x10
            base = {38: "Init_ArrowBarrel", 70: "Init_DixieBarrel", 71: "Init_DiddyBarrel"}[cls]
            frame = "Frame_Dkc2_%s_%%s_1" % base[5:] % ("Up", "UpRight", "Right", "DownRight", "Down")[min(p[1], 8 - p[1])]
            move = [("obj_word", "OBJ_FRAME", frame)] + ([("obj_byte", "OBJ_OAM_ATTR", "$20")] if p[1] > 4 else [])
        self.add(name, x, y, base,
                 ("obj_byte", "CANNON_OPTIONS", options), ("obj_byte", "CANNON_AIM", (rest << 4 | aim) & 255),
                 ("obj_byte", "CANNON_TURN_SPEED", turn), ("obj_word", "CANNON_LAUNCH_SPEED", v),
                 ("obj_byte", "CANNON_COAST_TIME", min(coast, 255)),
                 # Player_Launched counts it down before it looks: with 0 he could not be steered in the whole flight
                 ("obj_byte", "CANNON_LOCK_TIME", min(max(lock, 1), 255)),
                 ("obj_word", "CANNON_CAMERA", camera), *move)

    @staticmethod
    def camera(x, y, cx, cy):
        """Where on the screen the player is while he is in a barrel at x, y: the middle of the screen at cx, cy, or with -1 the barrel"""
        sx, sy = (80, 72) if cx < 0 else (80 + x - cx, 72 + y - cy)
        return max(32, min(sy, 126)) << 8 | max(24, min(sx, 136))

    def spinning_barrel(self, name, x, y, p):
        """Class 34 that turns with a Kong inside: W3_SpinBarrel. p10 where it starts, p11 and p12 the ends (12 = -1: none), p18 frames it
        rests aslant"""
        rate, a, b, rest = p[9], p[11] * 2, p[12] * 2, max(p[18], 0)
        assert p[17] == 256 and p[1] == 0
        if rate < 0:
            a, b = b, a                               # the arc goes clockwise
        self.add(name, x, y, "Init_SpinBarrel", ("obj_byte", "CANNON_OPTIONS", 0x20 if p[12] < 0 else 0),
                 ("obj_byte", "CANNON_AIM", p[10] * 2 << 4 & 0xF0 | 7), ("obj_byte", "CANNON_TURN_SPEED", 7),
                 ("obj_byte", "$23", (a & 15) << 4 | b & 15), ("obj_byte", "$24", round(rate / 16) & 255), ("obj_byte", "$25", rest),
                 *self.shot(p[13], p[14]), ("obj_word", "CANNON_CAMERA", self.camera(x, y, p[15], p[16])))

    @staticmethod
    def first_wait(p):
        """GBA, Krockhead_Init118: with p2 = 1 he comes up and then waits 240 frames the first time, not 60. A Kong who starts at Krockhead
        Klamber's star barrel falls onto such a one"""
        if p[1] == 0 or p[2] != 1:
            if p[1] == 1 and p[2] in (3, 4):
                raise SystemExit("a Krockhead that starts in the unknown way %d" % p[2])
            return ()
        return (("obj_byte", "D2_TIMER", 255),)

    def longer(self, coast, aim=0):
        """The first game's Kong falls faster (80 instead of 56 a frame): flights that do not go down begin with 5 frames more straight on,
        which makes them about as long and high as the GBA's. Not in Bramble Blast, where he has the GBA's weight (BarrelCannon_Fire)"""
        if self.room.n in (18, 107, 108):
            return coast
        return coast + 5 if coast < 60 and not 4 < aim < 12 else coast

    def shot(self, coast, lock):
        # Player_Launched counts it down before it looks: with 0 he could not be steered in the whole flight
        return ("obj_byte", "CANNON_COAST_TIME", self.longer(coast)), ("obj_byte", "CANNON_LOCK_TIME", min(max(lock, 1), 255))

    def turning_barrel(self, name, x, y, p):
        """Class 39, W3_TurnBarrel: the player turns it. p8 its time (0: it waits as long as he likes), p9 where it starts, p14 its speed"""
        seconds = min(p[8] // 60 + 1, 5)
        move, options = [], 0x04 if p[8] else 0
        if p[1] == 2:                                 # moves along Y all the time
            options |= 0x03
            v = speed(p[7])
            move = [("obj_word", "OBJ_TARGET_YVEL", -v if p[3] else v), ("obj_word", "RANGE_MINUS", px(p[6])),
                    ("obj_word", "RANGE_PLUS", px(p[5] - p[6]))]
        elif p[1] in (1, 5):                          # along X; 5: only once a Kong has been in it
            options |= 0x03 if p[1] == 1 else 0x02
            v = speed(p[7])
            move = [("obj_word", "OBJ_TARGET_XVEL", v if p[2] else -v), ("obj_word", "RANGE_MINUS", px(p[6])),
                    ("obj_word", "RANGE_PLUS", px(p[4] - p[6]))]
        elif p[1]:
            raise SystemExit("room %d: a barrel that moves in the unknown way %d" % (self.room.n, p[1]))
        assert p[14] & 255 == 0 and p[14] < 0x1000
        self.add(name, x, y, "Init_TurnBarrel", ("obj_byte", "CANNON_OPTIONS", options),
                 ("obj_byte", "CANNON_AIM", p[9] * 2 << 4 & 0xF0 | p[14] >> 8), ("obj_byte", "CANNON_TURN_SPEED", 7),
                 ("obj_byte", "CANNON_SECONDS", seconds), ("obj_byte", "CANNON_LIMIT", seconds),
                 *self.shot(p[10], p[11]), ("obj_word", "CANNON_CAMERA", self.camera(x, y, p[12], p[13])), *move)

    # ---- bananas

    def place_bananas(self):
        """Groups of at most 8 that are at most 112 x 48 pixels large"""
        left = sorted((px(x) - 4, px(y) - 8) for x, y, hidden in self.room.bananas if not hidden)
        self.missing["hidden banana"] += sum(h for _, _, h in self.room.bananas)
        self.count = len(left)
        while left:
            group = [left.pop(0)]
            while len(group) < 8:
                x0, y0 = min(b[0] for b in group), min(b[1] for b in group)
                x1, y1 = max(b[0] for b in group), max(b[1] for b in group)
                fits = [b for b in left if max(x1, b[0]) - min(x0, b[0]) <= 104 and max(y1, b[1]) - min(y0, b[1]) <= 32]
                if not fits:
                    break
                near = min(fits, key=lambda b: min((b[0] - g[0]) ** 2 + (b[1] - g[1]) ** 2 for g in group))
                left.remove(near)
                group.append(near)
            x0, y0 = min(b[0] for b in group), min(b[1] for b in group)
            x1, y1 = max(b[0] for b in group), max(b[1] for b in group)
            cx, cy = (x0 + x1 + 8) // 2, (y0 + y1 + 16) // 2
            self.records.append((cx, cy, "DKC2_OBJ_STATE", "Init_Bananas",
                                 (("bananas", (cx - x0, cy - y0), tuple((x - x0, y - y0) for x, y in group)),)))
            self.kinds["bananas"] += 1

    # ---- ropes

    def place_ropes(self):
        """Rigging has a rope every 24 pixels (Zones_GetGridPhase), each with an end of its own; neighbours with the same
        ends are one entry. Hanging ropes go from left to right. Entries: left, right, top, bottom of where the player can
        be to hold on (objects_ropes.asm)."""
        ropes = defaultdict(list)
        self.hanging, self.rigging = [], []
        for kind, param, points in self.room.ropes:
            xs, ys = [p[0] for p in points], [p[1] for p in points]
            if kind == 7:
                y = param + 13 + 24 * round((min(ys) + max(ys) - 2 * param - 26) / 48)
                feet = px(y + 27)       # the hands are on the rope
                self.hanging.append((px(min(xs)), px(max(xs)), feet - 3, feet + 3))
                continue
            for x in range(param + 13 + 24 * ((min(xs) - param - 13) // 24), max(xs) + 24, 24):
                # a zone may cover only a part of the 5 pixels of the rope
                spans = []
                for dx in (0, -1, 1, -2, 2):
                    c = sorted(c[0] for c in crossings(points, x + dx + 0.5))
                    if c:
                        spans = [(a, b) for a, b in zip(c[::2], c[1::2]) if b - a > 8]
                        break
                ropes[x] += spans
        for cls, _, x, y, _ in changed(self.room.n, self.room.actors):
            if cls == 72:                             # plants: a rope of their own, as high as their box on the GBA
                self.rigging.append((px(x) - 12, px(x) + 11, px(y - 98), px(y)))
        ends = []
        for x in sorted(ropes):
            joined = []
            for a, b in sorted(ropes[x]):
                if joined and a <= joined[-1][1] + 4:
                    joined[-1][1] = max(joined[-1][1], b)
                else:
                    joined.append([a, b])
            ends += [(x, a, b) for a, b in joined]
        fields = []
        for x, a, b in ends:
            for f in fields:
                if f[1] == x - 24 and abs(f[2] - a) <= 6 and abs(f[3] - b) <= 6:
                    f[1] = x
                    break
            else:
                fields.append([x, x, a, b])
        for x0, x1, a, b in fields:
            # the game puts the Kong half a step right of the left end + a multiple of the step
            step = px(ROPE_STEP)
            left, top, bottom = px(x0) - step // 2, max(px(a), 0), px(b)
            n = (x1 - x0) // ROPE_STEP + 1
            for i in range(0, n, 10):                 # less than 256 pixels each
                self.rigging.append((left + step * i, left + step * min(i + 10, n) - 1, top, bottom))
        self.kinds["rigging"] = len(self.rigging)
        self.kinds["hanging rope"] = len(self.hanging)

    # ---- limits of the engine

    def spread_bananas(self, most):
        """Where too many objects are in a cell, a group of bananas counts for the next cell, to the right or below: its
        position moves over the edge, the bananas stay where they are."""
        def cell(x, y):
            return x >> 7 & 15, y >> 7 & 15             # rows 2048 pixels apart share a cell

        cells = Counter(cell(x, y) for x, y, *_ in self.records)
        for _ in range(sum(max(n - most, 0) for n in cells.values())):
            choice = []
            for i, (x, y, _, _, fields) in enumerate(self.records):
                if cells[cell(x, y)] <= most or not fields or fields[0][0] != "bananas":
                    continue
                for dx, dy in (128 - x % 128, 0), (0, 128 - y % 128):
                    if cells[cell(x + dx, y + dy)] < most and max(dx, dy) <= SPREAD:
                        choice.append((dx + dy, i, dx, dy))
            if not choice:
                return
            _, i, dx, dy = min(choice)
            x, y, state, base, fields = self.records[i]
            (word, (left, top), spots), *more = fields
            cells[cell(x, y)] -= 1
            cells[cell(x + dx, y + dy)] += 1
            self.records[i] = x + dx, y + dy, state, base, ((word, (left + dx, top + dy), spots), *more)

    def check(self):
        tall = self.room.tall
        most = CELL_TALL if tall else CELL_WIDE

        if tall:
            self.spread_bananas(most)
        cells = Counter((x >> 7 & 15, y >> 7 & 15) if tall else (x >> 7,) for x, y, *_ in self.records)
        if self.room.n in UNFINISHED:
            kept = Counter()
            for r in list(self.records):
                c = (r[0] >> 7 & 15, r[1] >> 7 & 15) if tall else (r[0] >> 7,)
                kept[c] += 1
                if kept[c] > most:
                    self.records.remove(r)
                    self.missing["%s, too many in one place" % r[3]] += 1
            cells = kept
            for c in cells:
                cells[c] = min(cells[c], most)
        for c, n in sorted(cells.items()):
            if n > most:
                raise SystemExit("room %d: %d objects in cell %s, there is room for %d" % (self.room.n, n, c, most))
        if len(self.records) > MOST:
            raise SystemExit("room %d: %d objects, there is room for %d" % (self.room.n, len(self.records), MOST))
        return max(cells.values(), default=0), most


FORMS = {0: "$08", 1: "ANIMAL_RATTLY", 5: "ANIMAL_SQUITTER", 6: "0"}      # GBA: PlayerKongs_Spawn


def launch(p, form):
    """How a barrel shoots out a Kong who comes back: speed along X and Y, frames without weight, frames without steering.
    GBA: ReturnBarrel_ReadPlacement, Diddy_StateInBonusBarrel. p1 = direction in eighths of a turn from upwards"""
    if not p or p[1] == 4:                            # downwards: he just falls
        return 0, 0, 0, 0
    assert p[4] == 0 and p[6] < 0 and 0 <= p[1] < 8, p
    v, turn = p[5] or 0x380, p[1] * math.pi / 4        # $200 for one who rides; who has become the animal does not
    # nobody steers an animal before it is on the ground
    return speed(round(v * math.sin(turn))), speed(round(-v * math.cos(turn))), min(p[2], 255), 255 if form != 6 else min(max(p[3], 1), 255)


def write(conv, data, out, lists):
    """out: the records, in any bank; data: what they point to, in the bank of the initialiser lists. lists: what single objects have.
    Those with bananas are in that bank too, the others in one of their own (Init_More_*, + $8000 in the record). In a world with a
    LISTS_BANK all of them are in that one (Init_W6_*)"""
    world = WORLD_OF.get(conv.room.n)
    own_bank = getattr(WORLDS.get(world), "LISTS_BANK", None)
    out.append("\n; room %d: %d objects, %d bananas" % (conv.room.n, len(conv.records), conv.count))
    out.append("DKC2_LevelObjects_Room%03d::" % conv.room.n)
    for i, (x, y, state, base, fields) in enumerate(conv.records, 1):
        name = base
        if fields:
            kind = "W%d" % world if own_bank else "Room" if fields[0][0] == "bananas" else "More"
            name = lists.setdefault((base, fields), "Init_%s_%d" % (kind, len(lists) + 1))
            if kind != "Room":
                assert state == "DKC2_OBJ_STATE"
                name += " + DKC2_OBJ_MORE"
        out.append("\tdb %d, %s" % (i, state))
        out.append("\tdw %d, %d, %s" % (x, y, name))
    if conv.rigging or conv.hanging:
        out.append("\tdb $ff, DKC2_ROPES_STATE\n\tdw 0, 0, DKC2_LevelRopes_Room%03d" % conv.room.n)
    out += conv.extra
    if own_bank:
        out.append("\tdb $fd, DKC2_ROPES_STATE\n\tdw 0, 0, $%02x" % own_bank)
    if conv.bonus:
        out.append("\tdb $fe, DKC2_ROPES_STATE\n\tdw 0, 0, DKC2_LevelBonus_Room%03d" % conv.room.n)
    out.append("\tdb 0")
    if conv.bonus:
        kind = conv.bonus[2]
        data.append("DKC2_LevelBonus_Room%03d::\n\tdb $%d, %d, %s ; seconds, enemies or stars to get, kind"
                    % ((conv.room.n,) + conv.bonus[:2] + (kind,)))
    if conv.rigging or conv.hanging:
        data.append("DKC2_LevelRopes_Room%03d::\n\tdw .hanging" % conv.room.n)
        for label, ropes in (("", conv.rigging), (".hanging:", conv.hanging)):
            data += [label] if label else []
            data.append("\tdb %d" % len(ropes))
            data += ["\tdw %d, %d, %d, %d" % r for r in ropes]


def write_lists(lists, out, more, bananas=None):
    """bananas: the label of their code, for lists that are in another bank than the code of worlds 1 to 3"""
    out.append("\n; ---- groups of bananas")
    for (base, fields), name in lists.items():
        if fields[0][0] == "bananas":
            out.append("\n%s::\n\t" % name + ("dw %s\n\tobj_handler %s" % (base, bananas) if bananas else "obj_include " + base))
            _, corner, spots = fields[0]
            out.append("\tobj_word $34, .list\n\tobj_end\n.list:")
            out.append("\tdb %d, %d" % corner)
            out.append("\tdb %d, %d" % (max(s[0] for s in spots) + 8, max(s[1] for s in spots) + 16))
            out.append("\tdb " + ", ".join("%d, %d" % s for s in spots))
            out.append("\tdb $ff, $%02x" % ((1 << len(spots)) - 1))
            continue
        more.append("\n%s::\n\tdw %s" % (name, base))
        for macro, field, value in fields:
            more.append("\t%s %s, %s" % (macro, field, value))
        more.append("\tobj_end")


def write_paths(paths, name):
    """Krow's paths, for Krow_NextPoint in dkc2/objects_krow.asm"""
    out = ["; made by dkc2/tools/objects_convert.py from the GBA ROM", "Krow_Paths:"]
    out += ["\tdw .path_%d" % k for k in sorted(paths)]
    for k, (way, circle) in sorted(paths.items()):
        out.append(".path_%d:" % k)
        out += ["\tdw %d\n\tdb %d" % (px(x), px(y)) for x, y in way]
        out.append("\tdw $fffe, .path_%d" % k if circle else "\tdw $ffff")
    with open(name, "w") as f:
        f.write("\n".join(out) + "\n")


def write_hooks(actors, name):
    """Kleever's hooks by layout, for Kleever_SpawnHooks in dkc2/objects_kleever.asm"""
    out = ["; made by dkc2/tools/objects_convert.py from the GBA ROM"]
    for k in range(3):
        out.append(".layout_%d:" % k)
        out += ["\tdw %d\n\tdb %d" % (px(x), px(y)) for x, y in sorted((x, y) for c, _, x, y, p in actors if c == 207 and p[0] == k)]
        out.append("\tdw 0")
    with open(name, "w") as f:
        f.write("\n".join(out) + "\n")


def main():
    global SCALE
    rom, dest = Rom(sys.argv[1]), sys.argv[2]
    levels = {}
    for name in glob.glob(os.path.join(dest, "..", "levels", "room_*.json")):
        with open(name) as f:
            r = json.load(f)
        levels[r["room"]] = r
    num, den = r["scale"]
    SCALE = num / den
    out, lists, report = ["; made by dkc2/tools/objects_convert.py from the GBA ROM"], {}, []
    records, records3, more = out[:], out[:], out[:]
    world_records = {w: out[:] for w in WORLDS}
    world_lists = {w: {} for w, m in WORLDS.items() if hasattr(m, "LISTS_BANK")}
    done = {}
    ways, splashes, launches = [], [], []
    for n in ROOMS:
        if n not in levels:                           # a build of a few rooms (LEVELS_ROOMS), or not converted yet
            continue
        level = n if n in LEVELS else next((k for k, r in BONUS.items() if n in r), 0)
        c = Converter(Room(rom, n), level)
        c.room.tall = levels[n]["vertical_map"]
        c.run()
        fullest, most = c.check()
        write(c, out, records if n in WORLDS_1_2 else world_records[WORLD_OF[n]] if n in WORLD_OF else records3,
              world_lists.get(WORLD_OF.get(n), lists))
        done[n] = c
        ways += [(to, entry, n) for to, entry in c.ways if to in levels]       # not in a build of a few rooms
        if c.bonus:
            splashes.append((n, c.bonus[2]))
        report.append("room %d: %d objects, %d bananas, fullest cell %d of %d" % (
            n, len(c.records), c.count, fullest, most))
        report.append("  " + ", ".join("%s %d" % k for k in sorted(c.kinds.items())))
        report += ["  not made: %s %d" % k for k in sorted(c.missing.items()) if k[1]]
        report += ["  " + r for r in c.report]
    write_lists(lists, out, more)
    os.makedirs(dest, exist_ok=True)
    with open(os.path.join(dest, "levels.inc"), "w") as f:
        f.write("\n".join(out) + "\n")
    with open(os.path.join(dest, "lists.inc"), "w") as f:
        f.write("\n".join(records) + "\n")
    with open(os.path.join(dest, "lists_3.inc"), "w") as f:
        f.write("\n".join(records3) + "\n")
    for w, lines in world_records.items():
        with open(os.path.join(dest, "lists_%d.inc" % w), "w") as f:
            f.write("\n".join(lines) + "\n")
        if w in world_lists:
            lines = ["; made by dkc2/tools/objects_convert.py from the GBA ROM"]
            write_lists(world_lists[w], lines, lines, WORLDS[w].BANANAS)
            with open(os.path.join(dest, "more_%d.inc" % w), "w") as f:
                f.write("\n".join(lines) + "\n")
        getattr(WORLDS[w], "files", lambda *a: None)(rom, done, dest)
    with open(os.path.join(dest, "more.inc"), "w") as f:
        f.write("\n".join(more) + "\n")
    with open(os.path.join(dest, "scale.inc"), "w") as f:
        f.write("DEF SCALE_NUM EQU %d\nDEF SCALE_DEN EQU %d\n" % (num, den))
    write_paths(Room(rom, 6).paths(rom), os.path.join(dest, "krow_paths.inc"))
    write_hooks(Room(rom, 12).actors, os.path.join(dest, "kleever_hooks.inc"))
    head = "; made by dkc2/tools/objects_convert.py from the GBA ROM\n"

    def shot_in(n):
        """Whether the way into room n is a barrel that shoots him to a side, as at the ways back: Animal Antics' bramble room"""
        barrel = n in done and any(a[0] == 3 and a[4][0] == 0 for a in done[n].room.actors) and done[n].room.way_back(0)[2]
        return barrel and barrel[1] not in (0, 4)

    with open(os.path.join(dest, "ways.inc"), "w") as f:
        f.write(head)
        for to, entry, n in ways:
            way_in = "Back0" if shot_in(to) else "Start"
            f.write("\tdb %d, %d\n\tdw DKC2_Entrance_Room%03d_%s, DKC2_Entrance_Room%03d_Back%d\n" % (to, entry, to, way_in, n, entry))
    with open(os.path.join(dest, "splashes.inc"), "w") as f:
        f.write(head)
        for n, kind in splashes:
            f.write("\tdb %d, %s\n" % (n, kind.replace("BONUS", "SPLASH")))
    with open(os.path.join(dest, "ways_back.inc"), "w") as f:
        f.write(head)
        for n, entry in sorted({(n, entry) for _, entry, n in ways} | {(to, 0) for to, _, _ in ways if shot_in(to)}):
            at = "Room%03d_ENTRY_%d" % (n, entry)
            x, y, barrel, form = done[n].room.way_back(entry)
            regions = levels[n]["camera_regions"]     # the engine looks for the one that he is in
            x = min(max(px(x), 17), regions[-1]["right"] - 17)
            r = next(r for r in regions if r["left"] <= x < r["right"])
            y = min(max(px(y), r["top"] + 1), r["bottom"] - 1)
            f.write("DKC2_Entrance_Room%03d_Back%d::\n\tentrance Room%03d, $01 | %s_LEFT, %d, %d, %d\n" % (
                n, entry, n, at, x, y, 3 if barrel else 0))
            if barrel and barrel[1] != 4 or form != 6:
                launches.append((x, y, FORMS[form]) + launch(barrel, form))
    with open(os.path.join(dest, "launches.inc"), "w") as f:
        f.write(head)
        for r in launches:
            f.write("\tdw %d, %d\n\tdb %s\n\tdw %d, %d\n\tdb %d, %d\n" % r)
        f.write("\tdw 0\n")
    with open(os.path.join(dest, "report.txt"), "w") as f:
        f.write("\n".join(report) + "\n")


if __name__ == "__main__":
    main()
