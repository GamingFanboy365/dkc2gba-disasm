#!/usr/bin/env python3
"""Turns rooms of Donkey Kong Country 2 (GBA) into levels for the GBC engine: levels_convert.py outdir room...

Writes to outdir (docs/levels.md describes the formats):
  bank_BB.bin                                   contents of the ROM banks with tiles, blocks and terrain
  map_NNN_K.lz                                  map layers: block low byte, block high byte, terrain
  levels_rooms.inc, levels_maps.inc             everything else: palettes, map headers, camera regions, starts; packed maps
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
from levels_gba import Rom, Room  # noqa: E402
from lzcomp import compress  # noqa: E402

BANK = 0x4000
RUNS = [(0xCD, 0xDF), (0x76, 0x7E)]     # banks for tiles, blocks and terrain
SCALE = 2 / 3
WINDOW = 24, 21                         # tiles kept in VRAM around the screen (levels.inc)
PLACES = 255                            # VRAM tiles for them in each VRAM bank
MAX_TILES = 4095
ENTRY, STAR_BARREL, WATER = 3, 14, 44   # actor classes
WATER_AT_START = 4
ZONES = {3: "pit", 5: "climb", 6: "climb_drop", 7: "hang", 9: "camera_free", 22: "camera"}


def gbc(v):
    return round(v * SCALE)


def number_tiles(tiles):
    """tiles: (rows, cols) of indices. Gives each its number for the engine: odd ones go to VRAM bank 1, so that no
    window of the map needs more than PLACES of either kind. Returns the numbers and the largest count."""
    rows, cols = tiles.shape
    order, seen = [], set()
    for x in range(cols):
        for t in tiles[:, x]:
            if t not in seen:
                seen.add(t)
                order.append(t)
    number = np.zeros(len(seen), int)
    for k, t in enumerate(order):
        number[t] = k + 1
    if len(order) > MAX_TILES:
        raise SystemExit("%d different tiles, the most is %d" % (len(order), MAX_TILES))
    n = number[tiles]
    worst = 0
    w, h = WINDOW
    for y in range(0, max(rows - h, 0) + 1):
        use = [np.zeros(len(order) + 1, int), 0, 0]
        for x in range(cols):
            for t in n[y:y + h, x]:
                use[0][t] += 1
                if use[0][t] == 1:
                    use[1 + (t & 1)] += 1
            if x >= w:
                for t in n[y:y + h, x - w]:
                    use[0][t] -= 1
                    if use[0][t] == 0:
                        use[1 + (t & 1)] -= 1
            worst = max(worst, use[1], use[2])
    if worst > PLACES:
        raise SystemExit("a window needs %d tiles in one VRAM bank, the most is %d" % (worst, PLACES))
    return number, order, worst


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
        self.flat, front = picture.flat_picture(self.room)
        self.height, self.width = self.flat.shape[:2]
        h, w = self.height // 8, self.width // 8
        self.front = front.reshape(h, 8, w, 8).mean((1, 3)) > 0.4
        if self.height <= 512 and self.width <= 8192:
            self.flags, self.map = 0, (16, 256)
        elif self.height <= 2048 and self.width <= 2048:
            self.flags, self.map = 1, (64, 64)
        else:
            raise SystemExit("room %d: %dx%d fits no map" % (n, self.width, self.height))
        self.make_tiles()
        self.make_blocks()
        self.make_ground()

    def make_tiles(self):
        t = picture.cut(self.flat)
        h, w = t.shape[:2]
        q = np.round(t.reshape(-1, 64, 3)).astype(np.uint8)
        q = np.concatenate([q.reshape(len(q), -1), self.front.reshape(-1, 1)], 1)
        u, inv, count = np.unique(q, axis=0, return_inverse=True, return_counts=True)
        inv = inv.ravel()
        pals, idx, pal_of = picture.reduce(u[:, :-1].reshape(-1, 64, 3), count, u[:, -1] > 0)
        full = np.concatenate([pal_of[:, None], idx], 1).astype(np.uint8)
        kinds, first = np.unique(full, axis=0, return_inverse=True)
        self.pals = pals
        cells = first.ravel()[inv].reshape(h, w)
        number, order, self.worst = number_tiles(cells)
        self.tiles = to_2bpp(np.concatenate([np.zeros((1, 64), np.uint8), kinds[order][:, 1:]]))
        self.count = len(order)
        self.cell = number[cells]
        self.attr = kinds[cells][..., 0] | (self.cell >> 8 << 3) | (self.front << 7)
        self.shown = pals[kinds[cells][..., 0][..., None], kinds[cells][..., 1:]]

    def make_blocks(self):
        c = np.stack([self.cell & 255, self.attr], 2).astype(np.uint8)
        h, w = c.shape[:2]
        b = c.reshape(h // 4, 4, w // 4, 4, 2).transpose(0, 2, 1, 3, 4).reshape(h // 4 * (w // 4), 32)
        u, inv = np.unique(b, axis=0, return_inverse=True)
        self.blocks = u.tobytes()
        self.block_map = inv.reshape(h // 4, w // 4)

    def make_ground(self):
        self.terrain, self.types, self.columns, lost = ground.terrain(self.room.polygons, self.width, self.height)
        for x in sorted({x // 32 for x, _, _ in lost}):
            some = [(k, a, b) for k, a, b in lost if k // 32 == x]
            print("room %d: columns %d-%d: ground at y %d left out, too close to %d" % (
                self.n, some[0][0], some[-1][0], some[0][1], some[0][2]))
        if len(self.types) > 255:
            n = len(self.types)
            self.terrain, self.types, worst = ground.fewer_types(self.terrain, self.types, 255)
            print("room %d: %d terrain types made 255, heights off by up to %d" % (self.n, n, worst))
        size = min(self.height, max(-(-self.room.height * 2 // 3), picture.SCREEN))
        if self.flags:
            t = b = 0
            if self.room.camera:
                lim = ground.camera_limits(self.room.camera, self.width, size)
                t, b = int(lim[:, 0].min()), int(np.ceil(lim[:, 1].max()))
            self.regions = [[0, self.width, t, b or size]]
        else:
            self.regions = ground.camera_regions(ground.camera_limits(self.room.camera, self.width, size), self.width, size)
        self.regions[-1][1] = min(self.width, self.room.width * 2 // 3)

    def layers(self, block_base, type_numbers):
        """The three map layers, packed: numbers low, high, terrain"""
        rows, cols = self.block_map.shape
        n = self.block_map + block_base
        # what lies outside of the room repeats its edge
        grid = np.ix_(np.minimum(np.arange(self.map[0]), rows - 1), np.minimum(np.arange(self.map[1]), cols - 1))
        return [compress(v[grid].astype(np.uint8).tobytes())
                for v in (n & 255, n >> 8, np.array(type_numbers)[self.terrain])]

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
            r = next(r for r in self.regions if r[0] <= e[0] < r[1])
            e[1] = min(max(e[1], r[2] + 1), r[3] - 1)
        return out

    def water(self):
        """The water of a flooded room, or None: (surface per entry point, triggers). A trigger is an actor of the GBA
        room: when the Kong is on its side the surface moves to a new height, and the actor is gone. Type 0: the Kong is
        left of x and above y, 1: right and above, 2: left and below, 3: right and below; 4: at once for who starts there.
        See WaterArea_Update in the disassembly."""
        areas = [a for a in self.room.actors if a["class"] == WATER]
        if not areas:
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
            "room": self.n, "name": self.room.name, "scale": [2, 3],
            "size": [self.width, self.height], "used": [gbc(self.room.width), gbc(self.room.height)],
            "blocks": [self.width // 32, self.height // 32], "vertical_map": bool(self.flags), "block_map": (self.block_map + self.block_base).tolist(),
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
        h, w = self.cell.shape
        p = self.shown.reshape(h, w, 8, 8, 3).transpose(0, 2, 1, 3, 4).reshape(h * 8, w * 8, 3)
        p = (p * 8 + p // 4).astype(np.uint8)
        for y, x, flags in ground.heights(self.terrain, self.types):
            p[y, x] = {0: (255, 0, 0), 0x40: (0, 0, 255), 0x80: (255, 0, 255)}.get(flags, (0, 255, 0))
        Image.fromarray(p).save(path)


class Space:
    """Hands out ROM: things that must lie in consecutive banks go into one of the runs of banks."""

    def __init__(self):
        self.runs = [[a, bytearray(), b + 1 - a] for a, b in RUNS]
        self.names = {}

    def put(self, data, align, what):
        for first, buf, banks in self.runs:
            at = -(-len(buf) // align) * align
            if at + len(data) <= banks * BANK:
                buf += bytes(at - len(buf)) + data
                return first + at // BANK, at % BANK
        raise SystemExit("no room for %s: %d bytes" % (what, len(data)))

    def write(self, out):
        lines = []
        for first, buf, _ in self.runs:
            for k in range(0, len(buf), BANK):
                b = first + k // BANK
                name = "bank_%02x.bin" % b
                open(os.path.join(out, name), "wb").write(bytes(buf[k:k + BANK]))
                lines.append('SECTION "DKC2 levels %02x", ROMX[$4000], BANK[$%02x]\n\tINCBIN "%s/%s"\n' % (b, b, REL, name))
        return lines


REL = "build/gen/levels"


def main():
    out, rooms = sys.argv[1], [int(a) for a in sys.argv[2:]]
    os.makedirs(out, exist_ok=True)
    space = Space()
    text = []
    with ProcessPoolExecutor(3) as pool:
        levels = list(pool.map(Level, rooms))
    # terrain types: as many rooms as fit share a bank
    banks = []
    for lv in levels:
        for b in banks:
            new = [t for t in lv.types if t not in b]
            if len(b) + len(new) <= 256:
                break
        else:
            b, new = {}, lv.types
            banks.append(b)
        for t in new:
            b[t] = len(b)
        lv.bank = b
        if len(b) > 256:
            raise SystemExit("room %d: %d terrain types" % (lv.n, len(b)))
    where = {}
    for k, b in enumerate(banks):
        data = leveldata.to_rom("terrain", b"".join(b).ljust(0x4000, b"\0"))
        where[id(b)] = space.put(data, BANK, "terrain")[0]
    maps = []
    for lv in levels:
        tile_bank, tile_at = space.put(lv.tiles, 16, "tiles of room %d" % lv.n)
        block_bank, block_at = space.put(lv.blocks, 32, "blocks of room %d" % lv.n)
        lv.block_base = block_at // 32
        name = "Room%03d" % lv.n
        for k, m in enumerate(lv.layers(block_at // 32, [lv.bank[t] for t in lv.types])):
            open(os.path.join(out, "map_%03d_%d.lz" % (lv.n, k)), "wb").write(m)
        maps.append("DKC2_Map%s_0::\n\tINCBIN \"%s/map_%03d_0.lz\"\n.high:\n\tINCBIN \"%s/map_%03d_1.lz\"\n.terrain:\n"
                    "\tINCBIN \"%s/map_%03d_2.lz\"\n" % (name, REL, lv.n, REL, lv.n, REL, lv.n))
        text.append("DKC2_Palettes%s::" % name)
        for p in lv.pals:
            text.append("\trgb " + ", ".join("%d, %d, %d" % tuple(c) for c in p))
        text.append("\tds $40, $00\n")
        text.append("DKC2_MapHeader%s::\n\tdb $%02x, $%02x, $%02x ; bank of the blocks, of the terrain, flags" % (
            name, block_bank, where[id(lv.bank)], lv.flags))
        text.append("\tdw DKC2_CameraRegions%s\n\tdb $%02x ; tiles: bank, number of the first in it\n\tdw %d" % (
            name, tile_bank, tile_at // 16))
        text.append("\tdb BANK(DKC2_Map%s_0)\n\tdw DKC2_Map%s_0, DKC2_Map%s_0.high, DKC2_Map%s_0.terrain" % ((name,) * 4))
        water = lv.water()
        text.append("\tdw %s ; water\n" % ("DKC2_Water" + name if water else "0"))
        text.append("\tds align[4]\nDKC2_CameraRegions%s::" % name)
        for k, (l, r, t, b) in enumerate(lv.regions):
            link = ["DKC2_CameraRegions%s + $%x" % (name, 16 * j + 3) if 0 <= j < len(lv.regions) else "0"
                    for j in (k - 1, k + 1)]
            text.append("\tdw %s, %d, %s, %d, 0, %d, 0, %d" % (link[0], l, link[1], r, t, b))
        text.append("")
        ents = lv.entrances()
        if water:
            text.append("DKC2_Water%s:: ; by x of the place where he starts: height of the surface" % name)
            for k, y in water[0].items():
                text.append("\tdw %d, %d" % (ents[k][0], y))
            text.append("\tdw $ffff\n\t; triggers: type and flags, x, y, new height, speed")
            for t in water[1]:
                text.append("\tdb $%02x\n\tdw %d, %d, %d, %d" % (
                    t["type"] | t["gone_after_star_barrel"] << 7 | t["lockjaw"] << 6, t["x"], t["y"], t["surface"],
                    t["speed"]))
            text.append("\tdb $ff\n")
        for k, (x, y, facing) in sorted(ents.items(), key=str):
            text.append("DEF Room%03d_ENTRY_%s_X EQU %d\nDEF Room%03d_ENTRY_%s_Y EQU %d\n"
                        "DEF Room%03d_ENTRY_%s_LEFT EQU $%02x" % (
                            lv.n, str(k).upper(), x, lv.n, str(k).upper(), y,
                            lv.n, str(k).upper(), 0x40 if facing < 0 else 0))
        text.append("")
        json.dump(lv.info(), open(os.path.join(out, "room_%03d.json" % lv.n), "w"))
        lv.check_picture(os.path.join(out, "check_%03d.png" % lv.n))
        print("room %d %s: %dx%d, %d tiles (%d at once in a VRAM bank), %d blocks, %d terrain types, %d camera regions, "
              "maps %d bytes" % (lv.n, lv.room.name, lv.width, lv.height, lv.count, lv.worst, len(lv.blocks) // 32,
                                 len(lv.types), len(lv.regions), sum(os.path.getsize(os.path.join(
                                     out, "map_%03d_%d.lz" % (lv.n, k))) for k in range(3))))
    open(os.path.join(out, "levels_banks.inc"), "w").write("\n".join(space.write(out)))
    open(os.path.join(out, "levels_rooms.inc"), "w").write("\n".join(text))
    open(os.path.join(out, "levels_maps.inc"), "w").write("\n".join(maps))
    for first, buf, banks in space.runs:
        print("banks $%02x-: %.1f of %d used" % (first, len(buf) / BANK, banks))


if __name__ == "__main__":
    main()
