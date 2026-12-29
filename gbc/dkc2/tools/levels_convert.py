#!/usr/bin/env python3
"""Turns rooms of Donkey Kong Country 2 (GBA) into levels for the GBC engine: levels_convert.py outdir room...

Writes to outdir (docs/levels.md describes the formats):
  bank_BBB.bin, levels_banks.inc                contents of the ROM banks with tiles, blocks, terrain and packed maps
  levels_rooms.inc                              everything else: palettes, map headers, camera regions, starts
  room_NNN.json                                 the room for other converters: sizes, starts, zones, ground
  check_NNN.png                                 the level as it will look, with its ground drawn in, to look at
"""
import json
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "..", "tools")]
import leveldata  # noqa: E402
import levels_ground as ground  # noqa: E402
import levels_picture as picture  # noqa: E402
from levels_picture import GALLEON_PALETTE  # noqa: E402
from levels_gba import BG_BLOCKS, REC_SIZE, SCALE, Rom, Room, gbc  # noqa: E402
from lzcomp import compress  # noqa: E402

BANK = 0x4000
LOOK = "--look"  # option: as if there were 256 more banks, to see what rooms look like and need
# banks for tiles, blocks, terrain and maps
RUNS = [(0xCD, 0xDF), (0x76, 0x7D), (0x90, 0x9F), (0x81, 0x8A), (0xB0, 0xCB), (0xA6, 0xAE), (0xE6, 0xEB)]
WINDOW = 24, 21                         # tiles kept in VRAM around the screen (levels.inc)
HIGH = "--8mib"  # option: a ROM of 8 MiB, where rooms that find no place in the lower half are in the upper one
UPPER_HALF = 0x100, 0x1FF
LOWER_BANKS = 90                        # of the 96 in RUNS: so much goes there by the estimate, the rest is lost in gaps
PLACES = 255                            # VRAM tiles for them in each VRAM bank
MAX_TILES = 4095
LIMITS = 0.9, 1.3, 1.9, 2.7, 4          # how much alike two tiles must be to become one; the first that gives few enough
EDGES = 5000, 4600, 4200                # too many tiles: so many are left before that, if they can be merged into few enough
MAX_BLOCKS = 4096                       # a map layer and one row more (BELOW_MAP) fill one bank of WRAM
MAX_ROWS = 511                          # wMapRows (levels.inc)
ENTRY, STAR_BARREL, WATER = 3, 14, 44   # actor classes
WATER_AT_START = 4
ZONES = {3: "pit", 5: "climb", 6: "climb_drop", 7: "hang", 9: "camera_free", 22: "camera"}


def most_tiles(numbers):
    """The most different tiles of either kind (odd, even numbers) that a window of the map (rows, cols) shows"""
    rows, cols = numbers.shape
    worst = 0
    w, h = WINDOW
    for y in range(0, max(rows - h, 0) + 1):
        use = [np.zeros(numbers.max() + 1, int), 0, 0]
        for x in range(cols):
            for t in numbers[y:y + h, x]:
                use[0][t] += 1
                if use[0][t] == 1:
                    use[1 + (t & 1)] += 1
            if x >= w:
                for t in numbers[y:y + h, x - w]:
                    use[0][t] -= 1
                    if use[0][t] == 0:
                        use[1 + (t & 1)] -= 1
            worst = max(worst, use[1], use[2])
    return worst


def number_tiles(maps):
    """maps: per room (rows, cols) of indices. Gives each tile its number for the engine, column by column: odd ones go to
    VRAM bank 1, so that no window of a room needs more than PLACES of either kind. Returns the numbers and the order."""
    order = list(dict.fromkeys(int(t) for m in maps for t in m.T.ravel()))
    number = np.zeros(max(order) + 1, int)
    number[order] = np.arange(len(order)) + 1
    return number, order


def to_2bpp(tiles):
    """(n, 64) colour numbers -> 16 bytes each"""
    t = tiles.reshape(-1, 8, 8).astype(np.uint8)
    lo = np.packbits(t & 1, axis=2)[..., 0]
    hi = np.packbits(t >> 1, axis=2)[..., 0]
    return np.stack([lo, hi], 2).reshape(-1, 16).tobytes()


class Level:
    def __init__(self, n):
        self.n = n
        self.room = Room(Rom(), n)
        self.flat, front, own = picture.flat_picture(self.room)
        self.height, self.width = self.flat.shape[:2]
        h, w = self.height // 8, self.width // 8
        self.front = front.reshape(h, 8, w, 8).mean((1, 3)) > 0.4
        self.own = picture.cut(own[..., None]).reshape(h, w, 64)
        if (self.height // 32 + 1) * (self.width // 32) > MAX_BLOCKS or self.height // 32 > MAX_ROWS:
            raise SystemExit("room %d: %dx%d blocks, more than %d" % (n, self.width // 32, self.height // 32, MAX_BLOCKS))
        # the engine sorts the objects of a tall room into squares of 128 pixels, of others into columns of 64
        self.flags = int(self.height > 512)
        self.make_ground()

    def make_ground(self):
        self.terrain, self.types, self.columns, lost = ground.terrain(self.room.polygons, self.width, self.height)
        for x in sorted({x // 32 for x, _, _ in lost}):
            some = [(k, a, b) for k, a, b in lost if k // 32 == x]
            print("room %d: columns %d-%d: ground at y %d left out, too close to %d" % (
                self.n, some[0][0], some[-1][0], some[0][1], some[0][2]))
        # a bank holds 255 types. A room with more gets two: one for its left part and one for the rest
        self.split = 0
        if len(self.types) > 255:
            seen = [set(self.terrain[:, :k].ravel()) | {0} for k in range(1, min(self.terrain.shape[1], 256))]
            rest = [set(self.terrain[:, k:].ravel()) | {0} for k in range(1, min(self.terrain.shape[1], 256))]
            most = [max(len(a), len(b)) for a, b in zip(seen, rest)]
            self.split = int(np.argmin(most)) + 1
            types = []
            for part in (self.terrain[:, :self.split], self.terrain[:, self.split:]) if min(most) > 255 else ():
                used = [0] + sorted(set(part.ravel()) - {0})
                some, own, worst = ground.fewer_types(np.searchsorted(used, part), [self.types[k] for k in used], 255)
                if len(used) > 255:
                    print("room %d: %d terrain types made 255, heights off by up to %d" % (self.n, len(used), worst))
                types += [t for t in own if t not in types]
                part[:] = np.array([types.index(t) for t in own])[some]
            if types:
                self.types = types
        size = self.room.height
        if self.flags:
            t = b = 0
            if self.room.camera:
                lim = ground.camera_limits(self.room.camera, self.width, size)
                t, b = int(lim[:, 0].min()), int(np.ceil(lim[:, 1].max()))
            self.regions = [[0, self.width, t, b or size]]
        else:
            self.regions = ground.camera_regions(ground.camera_limits(self.room.camera, self.width, size), self.width, size)
        self.regions[-1][1] = self.room.width

    def parts(self):
        """The terrain types of the columns from the split on, and of those before it"""
        return [[self.types[k] for k in sorted(set(part.ravel()) | {0})]
                for part in (self.terrain[:, self.split:], self.terrain[:, :self.split]) if part.size]

    def layers(self, block_base):
        """The three map layers, packed: numbers low, high, terrain"""
        n = self.block_map + block_base
        numbers = [np.array([b.get(t, 0) for t in self.types]) for b in self.banks]
        terrain = numbers[0][self.terrain]
        if self.split:
            terrain[:, :self.split] = numbers[1][self.terrain[:, :self.split]]
        return [compress(v.astype(np.uint8).tobytes()) for v in (n & 255, n >> 8, terrain)]

    def entrances(self):
        """number -> [x, y, facing] of the room's entry points, and the star barrel's as "star". Who comes in at the right
        edge looks to the left (-1)."""
        out = {}
        for a in self.room.actors:
            if a["class"] == ENTRY:
                p = a["params"]
                x, y = (p[4], p[5]) if p[4] >= 0 else (a["x"], a["y"])
                out[p[0]] = [gbc(x), gbc(y), 1]
            elif a["class"] == STAR_BARREL:
                out["star"] = [gbc(a["x"]), gbc(a["y"]), 1]
        for e in out.values():
            # inside of a camera region, or the engine finds none
            if e[0] > self.width * 3 // 4 and e[0] > self.width - 160:
                e[2] = -1
            e[0] = min(max(e[0], 0x11), self.regions[-1][1] - 0x11)
            # the GBA lets the Kong jump in through a deck from below it (rooms 105, 167, 168): here he stands on it
            last = max((g[0] for g in self.columns[e[0]].grounds), default=e[1])
            if last < e[1] - 1 and e[1] - last < 64:
                e[1] = last - 1
            r = next(r for r in self.regions if r[0] <= e[0] < r[1])
            e[1] = min(max(e[1], r[2] + 1), r[3] - 1)
        return out

    def water(self):
        """The water of a flooded room, or None: (surface per entry point, triggers). A trigger is an actor of the GBA
        room: when the Kong is on its side the surface moves to a new height, and the actor is gone. Type 0: the Kong is
        left of x and above y, 1: right and above, 2: left and below, 3: right and below; 4: at once for who starts there.
        See WaterArea_Update in the disassembly."""
        areas = [a for a in self.room.actors if a["class"] == WATER]
        if not areas or self.room.palette_id == GALLEON_PALETTE:        # that is full of it to the top
            return None
        starts = [a for a in areas if a["params"][2] == WATER_AT_START]
        ents = {k: min(starts, key=lambda a: abs(gbc(a["x"]) - v[0]) + abs(gbc(a["y"]) - v[1]))
                for k, v in self.entrances().items()} if starts else {}
        return ({k: gbc(a["params"][0]) for k, a in ents.items()},
                [{"type": a["params"][2], "x": gbc(a["x"]), "y": gbc(a["y"]), "surface": gbc(a["params"][0]),
                  "speed": gbc(a["params"][1]), "gone_after_star_barrel": bool(a["params"][3]),
                  "lockjaw": bool(a["params"][4])}
                 for a in areas if a["params"][2] != WATER_AT_START])

    def info(self):
        ents = self.entrances()
        water = self.water()
        zones = []
        for z in self.room.zones:
            pts = [[gbc(x), gbc(y)] for x, y in z["points"]]
            zones.append({"type": z["type"], "name": ZONES.get(z["type"], "zone_%d" % z["type"]), "param": z["param"],
                          "box": [min(p[0] for p in pts), min(p[1] for p in pts),
                                  max(p[0] for p in pts), max(p[1] for p in pts)], "points": pts})
        return {
            "room": self.n, "name": self.room.name, "scale": [SCALE, 1],
            "size": [self.width, self.height], "used": [gbc(self.room.width), gbc(self.room.height)],
            "blocks": [self.width // 32, self.height // 32], "vertical_map": bool(self.flags), "block_map": 
                (self.block_map + self.block_base).tolist(),
            "entries": {str(k): {"x": v[0], "y": v[1], "facing": v[2]} for k, v in ents.items()},
            "camera_regions": [dict(zip(("left", "right", "top", "bottom"), r)) for r in self.regions],
            "zones": zones,
            "water": water and {"start": {str(k): v for k, v in water[0].items()}, "triggers": water[1]},
            "polygons": [{"solid": bool(p["mask"] & 6), "points": [[gbc(x), gbc(y)] for x, y in p["points"]]}
                         for p in self.room.polygons],
            # per pixel column: [y, one way, slope in 1/16 pixel per pixel] of each ground from top to bottom, run lengths
            "ground": self.ground_runs(),
        }

    def ground_runs(self):
        out = []
        for c in self.columns:
            g = [[y, int(way), round(s * 16)] for y, s, way in c.grounds]
            if out and out[-1][1] == g:
                out[-1][0] += 1
            else:
                out.append([1, g])
        return out

    def check_picture(self, path):
        from PIL import Image
        h, w = self.shown.shape[:2]
        p = self.shown.reshape(h, w, 8, 8, 3).transpose(0, 2, 1, 3, 4).reshape(h * 8, w * 8, 3)
        p = (p * 8 + p // 4).astype(np.uint8)
        for y, x, flags in ground.heights(self.terrain, self.types):
            p[y, x] = {0: (255, 0, 0), 0x40: (0, 0, 255), 0x80: (255, 0, 255)}.get(flags, (0, 255, 0))
        Image.fromarray(p).save(path)


class TooMany(Exception):
    pass


class Theme:
    """Rooms that the GBA game draws with the same tiles and palettes. Here they share palettes, tiles and blocks."""

    def __init__(self, levels, edges=None):
        """edges: at most so many different tiles before those that look alike become one (picture.fewer_edges)"""
        self.levels, rooms = levels, [lv.n for lv in levels]
        cut, self.sizes = [], []
        for lv in self.levels:
            t = picture.cut(lv.flat)
            self.sizes.append(t.shape[:2])
            if edges:
                some, limit = picture.fewer_edges(t.reshape(-1, 64, 3), lv.own.reshape(-1, 64), edges)
                print("room %d: other background behind the edges of the playfield, differs by up to %.0f" % (lv.n, limit))
                t = some.reshape(t.shape)
            cut.append(np.concatenate([t.reshape(-1, 192), lv.front.reshape(-1, 1)], 1))
        u, inv, count = np.unique(np.concatenate(cut), axis=0, return_inverse=True, return_counts=True)
        pals, idx, pal_of, limit = picture.reduce(u[:, :-1].reshape(-1, 64, 3), count, u[:, -1] > 0,
                                                     LIMITS[:3] if len(rooms) > 1 else LIMITS, MAX_TILES)
        looks, look_of = np.unique(idx, axis=0, return_inverse=True)
        if len(looks) > MAX_TILES:
            raise TooMany("rooms %s: %d different tiles, the most is %d" % (rooms, len(looks), MAX_TILES))
        if limit > LIMITS[0]:
            print("rooms %s: tiles that differ by up to %.1f are one" % (rooms, limit))
        number, order = number_tiles(self.rooms(look_of.ravel()[inv.ravel()]))
        self.tiles = to_2bpp(np.concatenate([np.zeros((1, 64), np.uint8), looks[order]]))
        blocks = []
        for lv, kind in zip(self.levels, self.rooms(inv.ravel())):
            lv.pals, lv.theme = pals, self
            cell = number[look_of.ravel()[kind]]
            lv.count, lv.worst = len(np.unique(cell)), most_tiles(cell)
            if lv.worst > PLACES:
                raise SystemExit("room %d: a window needs %d tiles in one VRAM bank, the most is %d" % (
                    lv.n, lv.worst, PLACES))
            lv.shown = pals[pal_of[kind][..., None], idx[kind]]
            c = np.stack([cell & 255, pal_of[kind] | (cell >> 8 << 3) | (lv.front << 7)], 2).astype(np.uint8)
            h, w = cell.shape
            blocks.append(c.reshape(h // 4, 4, w // 4, 4, 2).transpose(0, 2, 1, 3, 4).reshape(-1, 32))
        u, inv = np.unique(np.concatenate(blocks), axis=0, return_inverse=True)
        self.blocks = u.tobytes()
        at = 0
        for lv, b in zip(self.levels, blocks):
            lv.block_map = inv.ravel()[at:at + len(b)].reshape(lv.height // 32, lv.width // 32)
            at += len(b)

    def rooms(self, cells):
        """One list of the cells of all rooms -> (rows, cols) of each room"""
        out, at = [], 0
        for h, w in self.sizes:
            out.append(cells[at:at + h * w].reshape(h, w))
            at += h * w
        return out


def fewer(levels):
    """A Theme for a room that has too many tiles"""
    for most in EDGES:
        try:
            return Theme(levels, most)
        except TooMany as e:
            why = str(e)
    raise SystemExit(why)


def make_themes(rooms):
    """One Theme for the rooms, or more if they have too many tiles for one: then the largest gets its own"""
    todo, out = [sorted((Level(n) for n in rooms), key=lambda lv: lv.width * lv.height)], []
    while todo:
        levels = todo.pop()
        try:
            out.append(Theme(levels))
        except TooMany as e:
            if len(levels) == 1:
                out.append(fewer(levels))
                continue
            todo += [levels[:-1], levels[-1:]]
    return out


def themes(rooms):
    """The rooms in groups with the same palette and tiles on the GBA, as lists"""
    rom, groups = Rom(), {}
    for n in rooms:
        a = rom.table + n * REC_SIZE
        groups.setdefault(rom.d[a + 8:a + 10] + rom.d[a + BG_BLOCKS + 2:a + BG_BLOCKS + 4], []).append(n)
    return list(groups.values())


class Space:
    """Hands out ROM: things that must lie in consecutive banks go into one of the runs of banks."""

    def __init__(self):
        self.runs = [[a, bytearray(), b + 1 - a] for a, b in RUNS]
        self.names = {}

    def put(self, data, align, what, one_bank=False, high=False):
        for first, buf, banks in self.runs:
            if high != (first == UPPER_HALF[0]):
                continue
            at = -(-len(buf) // align) * align
            if one_bank and at % BANK + len(data) > BANK:
                at = -(-at // BANK) * BANK
            if at + len(data) <= banks * BANK:
                buf += bytes(at - len(buf)) + data
                return first + at // BANK, at % BANK
        raise SystemExit("no room for %s: %d bytes" % (what, len(data)))

    def write(self, out):
        lines = []
        for first, buf, _ in self.runs:
            for k in range(0, len(buf), BANK):
                b = first + k // BANK
                name = "bank_%03x.bin" % b
                open(os.path.join(out, name), "wb").write(bytes(buf[k:k + BANK]))
                lines.append('SECTION "DKC2 levels %02x", ROMX[$4000], BANK[$%02x]\n\tINCBIN "%s/%s"\n' % (b, b, REL, name))
        return lines


REL = "build/gen/levels"


def under_water(colour):
    """The GBA lays waves and a surface over the picture; here the colours turn darker and bluer."""
    r, g, b = colour
    return r * 9 // 16, g * 13 // 16, min(31, b * 15 // 16 + 3)


# Lava Lagoon: the GBA lays colours 192-207 of this palette over the picture, 12/16 of them on 4/16 of the picture. While
# a Clapper has cooled the water it is blue. HEAT_ROOMS: where that can happen (LavaLagoonFx_Draw)
HOT_PALETTE = 0x15D
HOT_WATER = 31, 11, 0        # their average
HEAT_ROOMS = (9,)
HEAT_STEPS = 8
# Water that the GBA lays over the picture as a green colour, measured in pictures of it: per channel the part of the
# picture that is left and what is added. Slime Climb (WaterFx_DrawIce):
SLIME_PALETTE = 0x168
SLIME_WATER = (0.57, 0.45, 0.65), (-2, 6, -2.5)
# Glimmer's Galleon, where Glimmer is not and in his light (GlimmersGalleonFx_Draw):
GALLEON_DARK = (0.53, 0.53, 0.53), (0.3, 3.6, 1)
GALLEON_LIGHT = (0.9, 0.9, 0.9), (1.2, 3, 0.9)


def tinted(colour, water):
    return tuple(min(31, max(0, round(c * part + more))) for c, part, more in zip(colour, *water))


def galleon(colour, step):
    """Step 0: dark, HEAT_STEPS: in Glimmer's light"""
    a, b = tinted(colour, GALLEON_DARK), tinted(colour, GALLEON_LIGHT)
    return tuple((x * (HEAT_STEPS - step) + y * step) // HEAT_STEPS for x, y in zip(a, b))


def water_colours(room, pals):
    """The palettes as they are, and as they are under water"""
    if room.palette_id == GALLEON_PALETTE:
        return [[galleon(c, 0) for c in p] for p in pals], [[galleon(c, 0) for c in p] for p in pals]
    below = {HOT_PALETTE: lambda c: heated(c, 0), SLIME_PALETTE: lambda c: tinted(c, SLIME_WATER)}
    return pals, [[below.get(room.palette_id, under_water)(c) for c in p] for p in pals]


def heated(colour, step):
    """Step 0: hot, HEAT_STEPS: as cool as other water"""
    hot = [(w * 12 + c * 4) // 16 for w, c in zip(HOT_WATER, colour)]
    return tuple((h * (HEAT_STEPS - step) + c * step) // HEAT_STEPS for h, c in zip(hot, under_water(colour)))


def choose_half(groups, rooms):
    """The lower half of the ROM takes themes in the order of `rooms` until it is full; the others go to the upper one"""
    used = 0
    for g in sorted(groups, key=lambda g: min(rooms.index(lv.n) for lv in g.levels)):
        size = len(g.tiles) + len(g.blocks) + 2 * sum(lv.block_map.size for lv in g.levels)     # packed maps are smaller
        size = size / BANK + sum(len(p) for lv in g.levels for p in lv.parts()) / 255
        g.high = LOOK in sys.argv or HIGH in sys.argv and used + size > LOWER_BANKS
        used += 0 if g.high else size


def main():
    out, rooms = sys.argv[1], [int(a) for a in sys.argv[2:] if a not in (LOOK, HIGH)]
    if HIGH in sys.argv or LOOK in sys.argv:
        RUNS.append(UPPER_HALF)
    os.makedirs(out, exist_ok=True)
    space = Space()
    text, waters = [], []
    with ProcessPoolExecutor(3) as pool:
        groups = [g for some in pool.map(make_themes, themes(rooms)) for g in some]
    levels = sorted((lv for g in groups for lv in g.levels), key=lambda lv: lv.n)
    choose_half(groups, rooms)
    # terrain types: as many rooms as fit share a bank. A split room has two, one after the other
    banks, pairs, half = [], [], {}
    for lv in sorted(levels, key=lambda lv: not lv.split):
        lv.banks = []
        for types in lv.parts():
            for b in [] if lv.split else banks:
                if half[id(b)] != lv.theme.high:
                    continue
                new = [t for t in types if t not in b]
                if len(b) + len(new) <= 255:
                    break
            else:
                b, new = {}, types
                banks.append(b)
                half[id(b)] = lv.theme.high
            for t in new:
                b[t] = len(b)
            lv.banks.append(b)
        if len(lv.banks) == 2:
            pairs.append(lv.banks)
    where = {}
    for some in pairs + [[b] for b in banks if not any(b is c for p in pairs for c in p)]:
        data = b"".join(leveldata.to_rom("terrain", b"".join(b).ljust(BANK, b"\0")) for b in some)
        first = space.put(data, BANK, "terrain", high=half[id(some[0])])[0]
        for k, b in enumerate(some):
            where[id(b)] = first + k
    print("terrain types: %d banks" % len(banks))
    for g in sorted(groups, key=lambda g: -len(g.tiles)):
        g.tile_at = space.put(g.tiles, 16, "tiles of room %d" % g.levels[0].n, high=g.high)
        g.block_at = space.put(g.blocks, 32, "blocks of room %d" % g.levels[0].n, high=g.high)
        print("rooms %s: %d tiles, %d blocks" % (", ".join(str(lv.n) for lv in g.levels), len(g.tiles) // 16 - 1,
                                                 len(g.blocks) // 32))
    for lv in levels:
        (tile_bank, tile_at), (block_bank, block_at) = lv.theme.tile_at, lv.theme.block_at
        lv.block_base = block_at // 32
        name = "Room%03d" % lv.n
        layers = lv.layers(block_at // 32)
        map_bank, map_at = space.put(b"".join(layers), 1, "map of room %d" % lv.n, True, lv.theme.high)
        lv.map_size = sum(map(len, layers))
        text.append("DKC2_Palettes%s::" % name)
        above, below = water_colours(lv.room, lv.pals)
        for p in above:
            text.append("\trgb " + ", ".join("%d, %d, %d" % tuple(c) for c in p))
        text.append("\t; the same under water")
        for p in below:
            text.append("\trgb " + ", ".join("%d, %d, %d" % c for c in p))
        text.append("")
        text.append("DKC2_MapHeader%s::\n\tdb $%02x, $%02x, $%02x ; bank of the blocks, of the terrain, flags" % (
            name, block_bank & 255, where[id(lv.banks[0])] & 255, lv.flags | lv.theme.high << 7))
        text.append("\tdw %d, wWRAMX + %d * %d ; blocks across, end of a map layer" % (
            lv.width // 32, lv.width // 32, lv.height // 32))
        text.append("\tdw DKC2_CameraRegions%s\n\tdb $%02x ; tiles: bank, number of the first in it\n\tdw %d" % (
            name, tile_bank & 255, tile_at // 16))
        text.append("\tdb $%02x ; the map's layers: bank, block numbers low, high, terrain\n\tdw $%04x, $%04x, $%04x" % (
            (map_bank & 255,) + tuple(0x4000 + map_at + sum(map(len, layers[:k])) for k in range(3))))
        water, light = lv.water(), lv.room.palette_id == GALLEON_PALETTE
        text.append("\tdw %s ; water\n\tdb %d ; columns whose terrain is in the bank after the other's\n" % (
            "DKC2_Water" + name if water or light else "0", lv.split))
        text.append("\tds align[4]\nDKC2_CameraRegions%s::" % name)
        for k, (l, r, t, b) in enumerate(lv.regions):
            link = ["DKC2_CameraRegions%s + $%x" % (name, 16 * j + 3) if 0 <= j < len(lv.regions) else "0"
                    for j in (k - 1, k + 1)]
            text.append("\tdw %s, %d, %s, %d, 0, %d, 0, %d" % (link[0], l, link[1], r, t, b))
        text.append("")
        ents = lv.entrances()
        if light:
            waters.append("DKC2_Water%s::\n\tdw .palettes ; from dark to light\n\tdw WATER_IS_LIGHT\n.palettes:" % name)
            for step in range(HEAT_STEPS + 1):
                for p in lv.pals:
                    waters.append("\trgb " + ", ".join("%d, %d, %d" % galleon(c, step) for c in p))
            waters.append("")
        elif water:
            heat = "DKC2_WaterHeat" + name if lv.n in HEAT_ROOMS else "0"
            waters.append("DKC2_Water%s::\n\tdw %s ; palettes for hot to cool water\n\t; x of an entry point, height of the surface when the level starts there, 1 = star barrel" % (name, heat))
            for k, y in water[0].items():
                waters.append("\tdw %d, %d\n\tdb %d" % (ents[k][0], y, k == "star"))
            waters.append("\tdw $ffff\n\t; triggers: type and flags, x, y, new height, speed")
            for t in water[1]:
                waters.append("\tdb $%02x\n\tdw %d, %d, %d, %d" % (
                    t["type"] | t["gone_after_star_barrel"] << 7 | t["lockjaw"] << 6, t["x"], t["y"], t["surface"],
                    t["speed"]))
            waters.append("\tdb $ff\n")
            if lv.n in HEAT_ROOMS:
                waters.append(heat + "::")
                for step in range(HEAT_STEPS + 1):
                    for p in lv.pals:
                        waters.append("\trgb " + ", ".join("%d, %d, %d" % heated(c, step) for c in p))
                waters.append("")
        for k, (x, y, facing) in sorted(ents.items(), key=str):
            text.append("DEF Room%03d_ENTRY_%s_X EQU %d\nDEF Room%03d_ENTRY_%s_Y EQU %d\n"
                        "DEF Room%03d_ENTRY_%s_LEFT EQU $%02x" % (
                            lv.n, str(k).upper(), x, lv.n, str(k).upper(), y,
                            lv.n, str(k).upper(), 0x40 if facing < 0 else 0))
        text.append("")
        json.dump(lv.info(), open(os.path.join(out, "room_%03d.json" % lv.n), "w"))
        lv.check_picture(os.path.join(out, "check_%03d.png" % lv.n))
        print("room %d %s: %dx%d, %d tiles (%d at once in a VRAM bank), %d blocks, %d terrain types, %d camera regions, "
              "maps %d bytes" % (lv.n, lv.room.name, lv.width, lv.height, lv.count, lv.worst, len(np.unique(lv.block_map)),
                                 len(lv.types), len(lv.regions), lv.map_size))
    open(os.path.join(out, "levels_banks.inc"), "w").write("\n".join(space.write(out)))
    open(os.path.join(out, "levels_rooms.inc"), "w").write("\n".join(text))
    open(os.path.join(out, "levels_water.inc"), "w").write("\n".join(waters))
    for first, buf, banks in space.runs:
        print("banks $%02x-: %.1f of %d used" % (first, len(buf) / BANK, banks))


if __name__ == "__main__":
    main()
