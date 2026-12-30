#!/usr/bin/env python3
"""Turns rooms of Donkey Kong Country 2 (GBA) into levels for the GBC engine: levels_convert.py outdir room...

Writes to outdir (docs/levels.md describes the formats):
  bank_BBB.bin, levels_banks.inc                contents of the ROM banks with tiles, blocks, terrain and packed maps
  levels_rooms.inc                              everything else: map headers, camera regions, starts
  levels_palettes.inc                           palettes
  room_NNN.json                                 the room for other converters: sizes, starts, zones, ground
  check_NNN.png                                 the level as it will look, with its ground drawn in, to look at
"""
import functools
import glob
import gzip
import hashlib
import inspect
import json
import os
import pickle
import sys
import time
from concurrent.futures import ProcessPoolExecutor

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "..", "tools")]
import leveldata  # noqa: E402
import levels_ground as ground  # noqa: E402
import levels_picture as picture  # noqa: E402
from levels_picture import GALLEON_PALETTE  # noqa: E402
from levels_gba import BG_BLOCKS, REC_SIZE, SCALE, Rom, Room, gbc  # noqa: E402
import lzcomp  # noqa: E402

BANK = 0x4000
compress = functools.lru_cache(None)(lzcomp.compress)       # a second try packs the same again
WINDOW = 24, 21                         # tiles kept in VRAM around the screen (levels.inc)
PLACES = 255                            # VRAM tiles for them in each VRAM bank
MAX_TILES = 4095
ALIKE = 130, 190, 270, 400, 600         # other rooms than MANY_TILES: how unlike two backgrounds behind the same edge may be and still
                                        # become one (picture.fewer_edges), so that all worlds fit into the ROM; more if needed
MANY_TILES = {*range(1, 20), *range(65, 109), 167, 168, 211}   # worlds 1 to 3
VIEW_ENDS = {41: 184}           # K. Rool Duel: the sky would show below the floor, whose picture is lower than the room
KEEP = 12 * 3600                        # seconds: results that were not used for so long are made anew (picture.CACHE)
LIMITS = 0.9, 1.3, 1.9, 2.7, 4          # how much alike two tiles must be to become one; the first that gives few enough
EDGES = 5000, 4600, 4200, 3800, 3400    # too many tiles: so many are left before that, if they can be merged into few enough
MAX_BLOCKS = 4096                       # a map layer and one row more (BELOW_MAP) fill one bank of WRAM. A room with more
                                        # leaves its map in ROM, three banks with one layer each
STRETCH = 128                           # columns of blocks of such a room whose terrain types share a bank
MOST_OFF = 8                            # so many lines the ground may be off where a bank has no room for all terrain types
THORNS_OFF = 12                         # the same for the outline of thorns
FOR_BARRELS = {45: 2}                   # room -> kind of ground that only stops the barrels that the player steers
MAX_QUARTERS = 8                        # banks they may lie in
MAX_ROWS = 511                          # wMapRows (levels.inc)
ENTRY, STAR_BARREL, WATER = 3, 14, 44   # actor classes
WATER_AT_START = 4
WATER_TRIGGERS = 32             # places where a room's water changes (levels.inc)
ZONES = {3: "pit", 5: "climb", 6: "climb_drop", 7: "hang", 9: "camera_free", 22: "camera"}


def most_tiles(numbers):
    """The most different tiles of either kind (odd, even numbers) that a window of the map (rows, cols) shows, and the
    row and column of the window, as [(count, row, column) of the even ones, of the odd ones]"""
    rows, cols = numbers.shape
    w, h = WINDOW
    worst = [(0, 0, 0), (0, 0, 0)]
    for y in range(0, max(rows - h, 0) + 1):
        part = numbers[y:y + h]
        # each tile once per column; it is new to the windows that start behind the column where it was before
        pairs = np.unique(part.astype(np.int64).ravel() * cols + np.tile(np.arange(cols), len(part)))
        tile, col = np.divmod(pairs, cols)
        before = np.concatenate([[-1], np.where(tile[1:] == tile[:-1], col[:-1], -1)])
        first = np.maximum(before, col - w) + 1
        for odd in 0, 1:
            own = tile & 1 == odd
            n = np.cumsum(np.bincount(first[own], minlength=cols + 1) - np.bincount(col[own] + 1, minlength=cols + 1))
            x = int(n.argmax())
            if n[x] > worst[odd][0]:
                worst[odd] = int(n[x]), y, x
    return worst


def number_tiles(maps):
    """maps: per room (rows, cols) of indices. Gives each tile its number for the engine: odd ones go to VRAM bank 1, so that
    no window of a room needs more than PLACES of either kind. Returns the numbers and the order."""
    order = np.array(list(dict.fromkeys(int(t) for m in maps for t in m.T.ravel())))
    # as the fields of a chessboard: a window where every tile is another one has half of them on black fields
    votes = np.zeros(order.max() + 1, int)
    for m in maps:
        np.add.at(votes, m, 1 - 2 * (np.add.outer(np.arange(m.shape[0]), np.arange(m.shape[1])) & 1))
    ranked = order[np.argsort(-votes[order], kind="stable")]
    odd = np.zeros(len(votes), bool)
    odd[ranked[:(len(order) + 1) // 2]] = True      # numbers start with 1, and none is left out
    number = np.zeros(len(votes), int)
    number[order[odd[order]]] = np.arange((len(order) + 1) // 2) * 2 + 1
    number[order[~odd[order]]] = np.arange(len(order) // 2) * 2 + 2
    # where that is not enough some of the window change places with tiles from elsewhere
    rng = np.random.default_rng(1)
    w, h = WINDOW
    for m in maps:
        for _ in range(1000):
            worst = most_tiles(number[m])
            odd = int(worst[1][0] > worst[0][0])
            n, y, x = worst[odd]
            if n <= PLACES:
                break
            here = np.unique(m[max(y - h, 0):y + 2 * h, max(x - w, 0):x + 2 * w])
            some = np.unique(m[y:y + h, x:x + w])
            some = some[number[some] & 1 == odd]
            others = np.setdiff1d(order, here)
            others = others[number[others] & 1 != odd]
            k = min(len(others), n - PLACES + 2)
            if not k:
                break
            a, b = rng.choice(some, k, False), rng.choice(others, k, False)
            number[a], number[b] = number[b], number[a].copy()
    return number, order[np.argsort(number[order])]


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
        if self.height // 32 > MAX_ROWS:
            raise SystemExit("room %d: %d rows of blocks, more than %d" % (n, self.height // 32, MAX_ROWS))
        self.in_rom = (self.height // 32 + 1) * (self.width // 32) > MAX_BLOCKS
        # the engine sorts the objects of a tall room into squares of 128 pixels, of others into columns of 64
        self.flags = int(self.height > 512)

    # The rest of this class is not for the pictures: kept_ground, not kept_themes, looks whether it changed
    def make_ground(self):
        polygons = [p for p in self.room.polygons if p["kind"] != FOR_BARRELS.get(self.n)]
        self.terrain, self.types, self.columns, lost = ground.terrain(polygons, self.width, self.height)
        exact = self.terrain, self.types
        self.terrain, self.types = ground.alike_types(self.terrain, self.types)
        for x in sorted({x // 32 for x, _, _ in lost}):
            some = [(k, a, b) for k, a, b in lost if k // 32 == x]
            print("room %d: columns %d-%d: ground at y %d left out, too close to %d" % (
                self.n, some[0][0], some[-1][0], some[0][1], some[0][2]))
        # a bank holds 255 types. A room with more gets two: one for its left part and one for the rest
        self.split = 0
        if self.in_rom:                                 # here each STRETCH of columns has a bank
            types = self.types[:1]
            for x in range(0, self.terrain.shape[1], STRETCH):
                part = self.terrain[:, x:x + STRETCH]
                used = [0] + sorted(set(part.ravel()) - {0})
                some, own, worst = ground.fewer_types(np.searchsorted(used, part), [self.types[k] for k in used], 255)
                if len(used) > 255:
                    print("room %d: %d terrain types from column %d on made 255, heights off by up to %d" % (
                        self.n, len(used), x, worst))
                known = {t: k for k, t in enumerate(types)}
                types += [t for t in own if t not in known]
                known = {t: k for k, t in enumerate(types)}
                part[:] = np.array([known[t] for t in own])[some]
            self.types = types
        elif len(self.types) > 255:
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
        self.check_ground(*exact)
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
        for r in self.regions:
            r[3] = min(r[3], VIEW_ENDS.get(self.n, r[3]))

    def check_ground(self, terrain, types):
        """What is air must not become solid, nor the other way round, when there are fewer types"""
        walls = ground.walls_to_the_sky(self.terrain, self.types)
        if walls:
            raise SystemExit("room %d: %d pixel columns are solid right below air without a surface, a wall up to the sky" % (self.n, walls))
        off = ground.changed_lines(terrain, types, self.terrain, self.types)
        a, b = (np.frombuffer(b"".join(t), np.uint8).reshape(-1, 64)[c] for t, c in ((types, terrain), (self.types, self.terrain)))
        lost = (a[..., :32] & ground.AIR != b[..., :32] & ground.AIR) & (off > 2)
        hurts = (a[..., 32:] ^ b[..., 32:]) & ground.HURTS > 0
        if off.max() > 2:
            print("room %d: ground of %d pixel columns is off by more than 2 lines, by up to %d" % (self.n, (off > 2).sum(), off.max()))
        wrong = (off > np.where(b[..., 32:] & ground.HURTS, THORNS_OFF, MOST_OFF)) | lost | hurts
        if wrong.any():
            r, c, x = [v[0] for v in np.nonzero(wrong)]
            raise SystemExit("room %d: ground changed at %d, %d: %d lines; air or wall in %d columns, thorns in %d" % (
                self.n, 32 * c + x, 32 * r, off[r, c, x], lost.sum(), hurts.sum()))

    def parts(self):
        """The terrain types for each bank: of the columns from the split on, and of those before it; or of each stretch"""
        if self.in_rom:
            return [[self.types[k] for k in sorted(set(self.terrain[:, x:x + STRETCH].ravel()) | {0})]
                    for x in range(0, self.terrain.shape[1], STRETCH)]
        return [[self.types[k] for k in sorted(set(part.ravel()) | {0})]
                for part in (self.terrain[:, self.split:], self.terrain[:, :self.split]) if part.size]

    def layers(self, block_base):
        """The three map layers: numbers low, high, terrain. Packed, or if they stay in ROM with a row of $FF at both ends"""
        n = self.block_map + block_base
        numbers = [np.array([b.get(t, 0) for t in self.types]) for b in self.banks]
        terrain = numbers[0][self.terrain]
        for k in range(1, len(numbers) if self.in_rom else 1):
            x = STRETCH * k
            terrain[:, x:x + STRETCH] = numbers[k][self.terrain[:, x:x + STRETCH]]
        if self.split:
            terrain[:, :self.split] = numbers[1][self.terrain[:, :self.split]]
        layers = [v.astype(np.uint8).tobytes() for v in (n & 255, n >> 8, terrain)]
        if self.in_rom:
            row = b"\xff" * n.shape[1]
            return [row + v + row for v in layers]
        return [compress(v) for v in layers]

    def entrances(self):
        """number -> [x, y, facing] of the room's entry points, and the star barrel's as "star". Who comes in at the right
        edge looks to the left (-1)."""
        out = {}
        for a in self.room.actors:
            if a["class"] == ENTRY:
                p = a["params"]
                # parameters 4 and 5 are where the camera looks at first
                x, y = THROWN.get((self.n, p[0]), (a["x"], a["y"]))
                out[p[0]] = [gbc(x), gbc(y), 1]
            elif a["class"] == STAR_BARREL:
                out["star"] = [gbc(a["x"]), gbc(a["y"]), 1]
        for e in out.values():
            # inside of a camera region, or the engine finds none
            if e[0] > self.width * 3 // 4 and e[0] > self.width - 160:
                e[2] = -1
            e[0] = min(max(e[0], 0x11), self.regions[-1][1] - 0x11)
            # the GBA lets the Kong jump in through a deck from below it (room 167): here he stands on it
            last = max((g[0] for g in self.columns[e[0]].grounds), default=e[1])
            if last < e[1] - 1 and e[1] - last < 64 and self.n not in IN_BARREL:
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


# Most entries that are in the air have a ReturnBarrel (class 21), which throws him out downwards: here he falls. These throw him
# elsewhere: (room, entry) -> where he comes to. 8, 18: into the barrel above; 24: onto the bank
THROWN = {(8, 1): (318, 3464), (18, 1): (86, 1312), (24, 2): (6892, 180)}
IN_BARREL = {49, 105, 168}   # who starts here is in a barrel at the marker's place, which shoots him up; the objects have it


class FullWindow(Exception):
    pass


# (the pictures again)
class Theme:
    """Rooms that the GBA game draws with the same tiles and palettes. Here they share palettes, tiles and blocks."""

    def __init__(self, levels, edges=None):
        """edges: at most so many different tiles before those that look alike become one, or a limit from ALIKE"""
        self.levels, rooms = levels, [lv.n for lv in levels]
        often = set(rooms) & MANY_TILES
        cut, self.sizes = [], []
        for lv in self.levels:
            t = picture.cut(lv.flat)
            self.sizes.append(t.shape[:2])
            edge = lv.own.reshape(-1, 64)
            if (edges or not often) and (edge.any(1) & ~edge.all(1)).any():
                how = {"most": edges} if often else {"limit": edges or ALIKE[0]}
                some, limit = picture.fewer_edges(t.reshape(-1, 64, 3), edge, **how)
                if edges:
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
            lv.count, lv.worst = len(np.unique(cell)), max(n[0] for n in most_tiles(cell))
            if lv.worst > PLACES:
                raise FullWindow("room %d: a window needs %d tiles in one VRAM bank, the most is %d" % (
                    lv.n, lv.worst, PLACES))
            lv.shown = pals[pal_of[kind][..., None], idx[kind]]
            c = np.stack([cell & 255, pal_of[kind] | (cell >> 8 << 3) | (lv.front << 7)], 2).astype(np.uint8)
            h, w = cell.shape
            blocks.append(c.reshape(h // 2, 2, w // 2, 2, 2).transpose(0, 2, 1, 3, 4).reshape(h // 2, w // 2, 8))
        # quarters of 16x16 pixels, and blocks of 32x32 made of their numbers
        u, inv = np.unique(np.concatenate([b.reshape(-1, 8) for b in blocks]), axis=0, return_inverse=True)
        self.quarters, at = u.tobytes(), 0
        for k, b in enumerate(blocks):
            h, w = b.shape[:2]
            q = inv.ravel()[at:at + h * w].reshape(h // 2, 2, w // 2, 2)
            blocks[k] = q.transpose(0, 2, 1, 3).reshape(-1, 4)
            at += h * w
        self.blocks, inv = np.unique(np.concatenate(blocks), axis=0, return_inverse=True)
        at = 0
        for lv, b in zip(self.levels, blocks):
            lv.block_map = inv.ravel()[at:at + len(b)].reshape(lv.height // 32, lv.width // 32)
            at += len(b)

    def place(self, space):
        """Finds room for tiles, quarters and blocks. A block names its quarters by address and, in bits 0-2, bank"""
        what = " of room %d" % self.levels[0].n
        self.tile_at = space.put(self.tiles, 16, "tiles" + what, high=self.high)
        self.quarter_at = space.put(self.quarters, 8, "quarters" + what, high=self.high)
        bank, address = np.divmod(self.quarter_at[1] + 8 * self.blocks, BANK)
        if bank.max() >= MAX_QUARTERS:
            raise SystemExit("too many quarters" + what)
        self.block_at = space.put((0x4000 + address + bank).astype("<u2").tobytes(), 8, "blocks" + what, high=self.high)

    def rooms(self, cells):
        """One list of the cells of all rooms -> (rows, cols) of each room"""
        out, at = [], 0
        for h, w in self.sizes:
            out.append(cells[at:at + h * w].reshape(h, w))
            at += h * w
        return out


def fewer(levels):
    """A Theme for a room that has too many tiles"""
    for most in EDGES if levels[0].n in MANY_TILES else ALIKE[1:]:
        try:
            return Theme(levels, most)
        except (TooMany, FullWindow) as e:
            why = str(e)
            print(why)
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
        except FullWindow as e:
            print("%s; next try with fewer backgrounds behind the edges" % e)
            out.append(fewer(levels))
    return out


def kept_themes(rooms):
    """make_themes, or its results from the last time if these rooms, the ROM and the code up to this line are the same. Later
    steps (where things lie in ROM, texts) are always made anew."""
    key = hashlib.sha1(repr(rooms).encode() + hashlib.sha1(Rom().d).digest())
    for name in sorted(glob.glob(os.path.join(HERE, "levels_*.py"))):
        if os.path.basename(name) not in ("levels_convert.py", "levels_check.py", "levels_jumps.py", "levels_ground.py"):
            key.update(open(name, "rb").read())
    before, later = open(__file__, "rb").read().split(b"def kept_themes")[0].split(b"    # The rest of this class")
    key.update(before + later.split(b"# (the pictures again)")[1])
    path = os.path.join(picture.CACHE, "theme_%s.pickle.gz" % key.hexdigest())
    if os.path.exists(path):
        os.utime(path)
        with gzip.open(path) as f:
            return pickle.load(f)
    out = make_themes(rooms)
    for g in out:
        for lv in g.levels:             # large, and not needed any more
            del lv.flat, lv.own
            lv.room.layers = lv.room.rom = None
    os.makedirs(picture.CACHE, exist_ok=True)
    new = path + ".%d" % os.getpid()
    with gzip.open(new, "wb", 1) as f:
        pickle.dump(out, f, 4)
    os.replace(new, path)
    return out


def kept_ground(lv):
    """Level.make_ground, or its results from the last time in the same way"""
    key = hashlib.sha1(repr((lv.n, lv.width, lv.height, lv.in_rom, lv.flags)).encode() + hashlib.sha1(Rom().d).digest())
    for name in "levels_ground.py", "levels_gba.py":
        key.update(open(os.path.join(HERE, name), "rb").read())
    key.update(inspect.getsource(Level.make_ground).encode() + inspect.getsource(Level.check_ground).encode())
    key.update(repr((STRETCH, MOST_OFF, VIEW_ENDS, FOR_BARRELS)).encode())
    path = os.path.join(picture.CACHE, "ground_%s.pickle.gz" % key.hexdigest())
    what = "terrain", "types", "columns", "split", "regions"
    if os.path.exists(path):
        os.utime(path)
        with gzip.open(path) as f:
            return pickle.load(f)
    lv.make_ground()
    out = {k: getattr(lv, k) for k in what}
    new = path + ".%d" % os.getpid()
    with gzip.open(new, "wb", 1) as f:
        pickle.dump(out, f, 4)
    os.replace(new, path)
    return out


def themes(rooms):
    """The rooms in groups with the same palette and tiles on the GBA, as lists"""
    rom, groups = Rom(), {}
    for n in rooms:
        a = rom.table + n * REC_SIZE
        groups.setdefault(rom.d[a + 8:a + 10] + rom.d[a + BG_BLOCKS + 2:a + BG_BLOCKS + 4], []).append(n)
    return list(groups.values())


# Nothing above this line depends on where things lie in ROM (kept_themes)
LOOK = "--look"  # option: as if there were 256 more banks, to see what rooms look like and need
# banks for tiles, blocks, terrain and maps
# ($dc, $de and $df have the lists of worlds 4, 7 and 8)
RUNS = [(0xCD, 0xDB), (0xDD, 0xDD), (0xBB, 0xBE), (0xFD, 0xFD), (0x76, 0x7D), (0x90, 0x9F), (0x81, 0x8A), (0xA6, 0xAE), (0xE6, 0xEA)]
HIGH = "--8mib"  # option: a ROM of 8 MiB, where rooms that find no place in the lower half are in the upper one
UPPER_HALF = 0x100, 0x1F9               # after it: pictures of Kerozene
ALWAYS_UPPER = {39}                     # objects_kerozene_screen.inc reads his room there
LOWER_BANKS = 71                        # goes to the 69 in RUNS by the estimate, which is too high; less if it does not fit


class NoRoom(Exception):
    pass


class Space:
    """Hands out ROM. Things that must lie in consecutive banks go into one of the runs of banks, each into the smallest
    gap that will do."""

    def __init__(self):
        self.runs = [(a, bytearray((b + 1 - a) * BANK), [(0, (b + 1 - a) * BANK)]) for a, b in RUNS]

    def of_half(self, high):
        return [r for r in self.runs if high == (r[0] == UPPER_HALF[0])]

    @staticmethod
    def take(free, at, end):
        for k, (a, b) in enumerate(free):
            if a <= at and end <= b:
                free[k:k + 1] = [p for p in ((a, at), (end, b)) if p[0] < p[1]]
                return
        raise ValueError

    def put(self, data, align, what, one_bank=False, high=False):
        found = []
        for first, buf, free in self.of_half(high):
            for a, b in free:
                at = -(-a // align) * align
                if one_bank and at % BANK + len(data) > BANK:
                    at = -(-at // BANK) * BANK
                if at + len(data) <= b:
                    found.append((b - a, first, at, buf, free))
        if not found:
            raise NoRoom("no room for %s: %d bytes" % (what, len(data)))
        _, first, at, buf, free = min(found, key=lambda f: f[:3])
        buf[at:at + len(data)] = data
        self.take(free, at, at + len(data))
        return first + at // BANK, at % BANK

    def layers(self, size, what, high=False):
        """The same place in three consecutive banks, for a map that stays in ROM. Returns the bank, the place in it and what
        fills it"""
        for first, buf, free in self.of_half(high):
            for at in sorted({a % BANK for a, _ in free} | {0}):
                for bank in range(len(buf) // BANK - 2):
                    places = [(k * BANK + at, k * BANK + at + size) for k in range(bank, bank + 3)]
                    if at + size <= BANK and all(any(a <= x and y <= b for a, b in free) for x, y in places):
                        for x, y in places:
                            self.take(free, x, y)

                        def fill(some):
                            for (x, y), v in zip(places, some):
                                buf[x:y] = v
                        return first + bank, at, fill
        raise NoRoom("no room for %s: 3 times %d bytes" % (what, size))

    def used(self):
        """Per run its first bank, banks in use and banks"""
        for first, buf, free in self.runs:
            yield first, len(buf) / BANK - sum(b - a for a, b in free) / BANK, len(buf) // BANK

    def write(self, out):
        lines = []
        for first, buf, free in self.runs:
            for k in range(0, len(buf), BANK):
                if any(a <= k and k + BANK <= b for a, b in free):
                    continue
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
HURTING_ROOMS = (38,)          # water that hurts and stays as it is: the poison of Toxic Tower
HEAT_STEPS = 8
ICY_ROOMS = 33, 36, 47, 132, 139    # rooms with water where the ground is slippery: ice
FREEZING_ROOMS = (36,)              # and where a Clapper makes the water ice (ClappersCavernFx_Draw)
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


# The floor of Castle Crush, which rises (levels_floor.asm): layer map 203 of the GBA rooms, a picture that repeats every 64
# pixels. Things stand on its line 32; what is above that is only seen behind the walls there, and is left out.
FLOOR_ROOMS = 35, 136, 137
FLOOR_MAP = 203
FLOOR_LINES = 32, 72


def floor_picture():
    """Its tiles (n, 64, 3) row by row in steps of 0-31, their palettes (3, 4, 3) and the palette of each: the strip on top has the
    first, since the others are loaded while it is drawn. The first colour of a palette is the rarest: sprites show through it."""
    layer = next(x for x in Room(Rom(), FLOOR_ROOMS[0]).layers if x.map == FLOOR_MAP)
    a, b = FLOOR_LINES
    tiles = (layer.rgb[a:b, :64] / 255 * 31).reshape(-1, 8, 8, 8, 3).transpose(0, 2, 1, 3, 4).reshape(-1, 64, 3)
    seen = tiles.astype(np.float32) @ picture.SEE
    of = np.repeat([0, 1], [8, len(tiles) - 8])
    blue = tiles[8:, :, 2].mean(1) - tiles[8:, :, 0].mean(1)
    of[8:][blue.argsort()[-6:]] = 2         # the iron rings
    for _ in range(12):
        pals = []
        for k in range(3):
            px = seen[of == k].reshape(-1, 3)
            start = px[np.argsort(px[:, 0])[np.linspace(0, len(px) - 1, 6).astype(int)[1:5]]]
            pals.append(picture.four_colours(px, np.ones(len(px)), start, 12))
        pals = np.array(pals, np.float32)
        of[8:] = 1 + picture.cost_of(seen[8:], pals[1:])[0].argmin(1)
    whole = np.clip(np.round(pals @ picture.UNSEE), 0, 31).astype(int)
    idx = np.stack([picture.nearest(t, (whole[k] @ picture.SEE).astype(np.float32))[0] for t, k in zip(seen, of)])
    for k in range(3):
        order = np.argsort(np.bincount(idx[of == k].ravel(), minlength=4))
        idx[of == k] = np.argsort(order)[idx[of == k]]
        whole[k] = whole[k][order]
    return whole, of, idx


def write_floor(out):
    whole, of, idx = floor_picture()
    bits = np.unpackbits(idx.astype(np.uint8)[..., None], axis=-1)[..., -2:].reshape(-1, 8, 8, 2)
    open(os.path.join(out, "levels_floor.bin"), "wb").write(np.packbits(bits.transpose(0, 1, 3, 2)[:, :, ::-1], axis=-1).tobytes())
    with open(os.path.join(out, "levels_floor.inc"), "w") as f:
        f.write("DEF FLOOR_TILES EQU %d\nMACRO floor_palettes ; of its tiles, in rows of 8\n" % len(of))
        for row in of.reshape(-1, 8):
            f.write("\tdb %s\n" % ", ".join(map(str, row)))
        f.write("ENDM\n")
    return whole


def water_colours(room, pals):
    """The palettes as they are, and as they are under water. Where the floor rises, its own are first in the second set."""
    if room.number in FLOOR_ROOMS:
        return pals, np.concatenate([floor_picture()[0], pals[3:]])
    if room.palette_id == GALLEON_PALETTE:
        return [[galleon(c, 0) for c in p] for p in pals], [[galleon(c, 0) for c in p] for p in pals]
    below = {HOT_PALETTE: lambda c: heated(c, 0), SLIME_PALETTE: lambda c: tinted(c, SLIME_WATER)}
    return pals, [[below.get(room.palette_id, under_water)(c) for c in p] for p in pals]


def heated(colour, step):
    """Step 0: hot, HEAT_STEPS: as cool as other water"""
    hot = [(w * 12 + c * 4) // 16 for w, c in zip(HOT_WATER, colour)]
    return tuple((h * (HEAT_STEPS - step) + c * step) // HEAT_STEPS for h, c in zip(hot, under_water(colour)))


def frozen(colour, step):
    """Step 0: water, HEAT_STEPS: ice. On the GBA the water's layer covers the pink rock behind it and is nearly white
    then; the ground, which is blue, looks as it does above the water."""
    r, g, b = colour
    light = (r + g + b) / 93
    ice = (21 + 8 * light, 25 + 6 * light, 31) if r > g + 1 else colour
    return tuple(round((w * (HEAT_STEPS - step) + c * step) / HEAT_STEPS) for w, c in zip(under_water(colour), ice))


def choose_half(groups, rooms, lower):
    """The lower half of the ROM takes themes in the order of `rooms` until it is full; the others go to the upper one"""
    used = 0
    for g in sorted(groups, key=lambda g: min(rooms.index(lv.n) for lv in g.levels)):
        size = len(g.tiles) + len(g.quarters) + 2 * g.blocks.size + 2 * sum(lv.block_map.size for lv in g.levels)     # packed maps are smaller
        size = size / BANK + sum(len(p) for lv in g.levels for p in lv.parts()) / 255
        g.high = LOOK in sys.argv or HIGH in sys.argv and (used + size > lower or any(lv.n in ALWAYS_UPPER for lv in g.levels))
        used += 0 if g.high else size


def main():
    out, rooms = sys.argv[1], [int(a) for a in sys.argv[2:] if a not in (LOOK, HIGH)]
    if HIGH in sys.argv or LOOK in sys.argv:
        RUNS.append(UPPER_HALF)
    os.makedirs(out, exist_ok=True)
    for old in glob.glob(os.path.join(picture.CACHE, "*")):
        if time.time() - os.path.getmtime(old) > KEEP:
            os.remove(old)
    with ProcessPoolExecutor(3) as pool:
        groups = [g for some in pool.map(kept_themes, themes(rooms)) for g in some]
        levels = sorted((lv for g in groups for lv in g.levels), key=lambda lv: lv.n)
        for lv, some in zip(levels, pool.map(kept_ground, levels)):
            lv.__dict__.update(some)
    lower = LOWER_BANKS
    while True:
        choose_half(groups, rooms, lower)
        try:
            return lay_out(out, groups, levels)
        except NoRoom as e:
            if lower < LOWER_BANKS // 2 or HIGH not in sys.argv:
                raise SystemExit(e)
            print("%s; next try with less in the lower half" % e)
            lower -= 0.25       # there is hardly a bank to spare in both halves together


def lay_out(out, groups, levels):
    """Gives everything its place in ROM and writes the files"""
    space = Space()
    text, waters, colours = [], [], []
    # terrain types: as many rooms as fit share a bank. A split room has two, one after the other, one in ROM up to five
    banks, pairs, half = [], [], {}
    for lv in sorted(levels, key=lambda lv: (not (lv.split or lv.in_rom), -len(lv.types))):
        lv.banks = []
        for types in lv.parts():
            b, new = None, types                # the bank that has the most of them already
            for some in [] if lv.split or lv.in_rom else banks:
                if half[id(some)] == lv.theme.high:
                    more = [t for t in types if t not in some]
                    if len(some) + len(more) <= 255 and (b is None or len(more) < len(new)):
                        b, new = some, more
            if b is None:
                b, new = {}, types
                banks.append(b)
                half[id(b)] = lv.theme.high
            for t in new:
                b[t] = len(b)
            lv.banks.append(b)
        if len(lv.banks) > 1:
            pairs.append(lv.banks)
    where = {}
    for some in pairs + [[b] for b in banks if not any(b is c for p in pairs for c in p)]:
        data = b"".join(leveldata.to_rom("terrain", b"".join(b).ljust(BANK, b"\0")) for b in some)
        first = space.put(data, BANK, "terrain", high=half[id(some[0])])[0]
        for k, b in enumerate(some):
            where[id(b)] = first + k
    print("terrain types: %d banks" % len(banks))
    for lv in sorted(levels, key=lambda lv: -lv.block_map.size):
        if lv.in_rom:
            size = lv.block_map.size + 2 * lv.block_map.shape[1]
            lv.rom_map = space.layers(size, "map of room %d" % lv.n, lv.theme.high)
    for g in sorted(groups, key=lambda g: -len(g.tiles)):
        g.place(space)
        print("rooms %s: %d tiles, %d quarters, %d blocks" % (
            ", ".join(str(lv.n) for lv in g.levels), len(g.tiles) // 16 - 1, len(g.quarters) // 8, len(g.blocks)))
    for g in groups:        # their rooms have the same palettes
        colours += ["DKC2_PalettesRoom%03d::" % lv.n for lv in g.levels]
        for title, pals in zip(("", "\t; the same under water"), water_colours(g.levels[0].room, g.levels[0].pals)):
            colours.append(title)
            colours += ["\trgb " + ", ".join("%d, %d, %d" % tuple(c) for c in p) for p in pals]
        colours.append("")
    for lv in levels:
        (tile_bank, tile_at), (block_bank, block_at) = lv.theme.tile_at, lv.theme.block_at
        lv.block_base = block_at // 8
        name = "Room%03d" % lv.n
        layers = lv.layers(lv.block_base)
        across, lv.map_size = lv.width // 32, sum(map(len, layers))
        if lv.in_rom:
            map_bank, map_at, fill = lv.rom_map
            fill(layers)
            assert map_bank & 255           # 0 means that the map is not in ROM
            first_row = 0x4000 + map_at + across
        else:
            map_bank, map_at = space.put(b"".join(layers), 1, "map of room %d" % lv.n, True, lv.theme.high)
            first_row = 0xD000
        text.append("DKC2_MapHeader%s::\n\tdb $%02x, $%02x, $%02x ; bank of the blocks, of the terrain, flags" % (
            name, block_bank & 255, where[id(lv.banks[0])] & 255, lv.flags | lv.theme.high << 7))
        text.append("\tdw %d, $%04x ; blocks across, end of the last row\n\tdb $%02x, $%02x ; banks of the quarters, of the map in ROM" % (
            across, first_row + lv.block_map.size, lv.theme.quarter_at[0] & 255, map_bank & 255 if lv.in_rom else 0))
        text.append("\tdw DKC2_CameraRegions%s\n\tdb $%02x ; tiles: bank, number of the first in it\n\tdw %d" % (
            name, tile_bank & 255, tile_at // 16))
        if lv.in_rom:
            text.append("\tdw $%04x ; the first row in ROM" % first_row)
        else:
            text.append("\tdb $%02x ; the map's layers: bank, block numbers low, high, terrain\n\tdw $%04x, $%04x, $%04x" % (
                (map_bank & 255,) + tuple(0x4000 + map_at + sum(map(len, layers[:k])) for k in range(3))))
        water, light = lv.water(), lv.room.palette_id == GALLEON_PALETTE
        text.append("\tdw %s ; water\n\tdb %d ; columns whose terrain is in the bank after the other's\n" % (
            "WATER_IS_FLOOR" if lv.n in FLOOR_ROOMS else "DKC2_Water" + name if water or light else "0", lv.split))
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
            heat = "DKC2_WaterHeat" + name if lv.n in HEAT_ROOMS else "WATER_HURTS" if lv.n in HURTING_ROOMS else "WATER_IS_ICY" if lv.n in ICY_ROOMS else "0"
            if lv.n in FREEZING_ROOMS:
                heat = "DKC2_WaterHeat" + name
            if len(water[1]) > WATER_TRIGGERS:
                raise SystemExit("room %d: %d places where the water changes, more than %d" % (lv.n, len(water[1]), WATER_TRIGGERS))
            waters.append("DKC2_Water%s::\n\tdw %s%s ; palettes for hot to cool water\n\t; x of an entry point, height of the surface when the level starts there, 1 = star barrel" % (name, heat, " | WATER_FREEZES" if lv.n in FREEZING_ROOMS else ""))
            for k, y in water[0].items():
                waters.append("\tdw %d, %d\n\tdb %d" % (ents[k][0], y, k == "star"))
            waters.append("\tdw $ffff\n\t; triggers: type and flags, x, y, new height, speed")
            for t in water[1]:
                waters.append("\tdb $%02x\n\tdw %d, %d, %d, %d" % (
                    t["type"] | t["gone_after_star_barrel"] << 7 | t["lockjaw"] << 6, t["x"], t["y"], t["surface"],
                    t["speed"]))
            waters.append("\tdb $ff\n")
            if lv.n in HEAT_ROOMS + FREEZING_ROOMS:
                waters.append(heat + "::")
                for step in range(HEAT_STEPS + 1):
                    for p in lv.pals:
                        waters.append("\trgb " + ", ".join("%d, %d, %d" % (frozen if lv.n in FREEZING_ROOMS else heated)(c, step) for c in p))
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
              "maps %d bytes%s" % (lv.n, lv.room.name, lv.width, lv.height, lv.count, lv.worst, len(np.unique(lv.block_map)),
                                 len(lv.types), len(lv.regions), lv.map_size,
                                 ", in ROM" if lv.in_rom else ""))
    open(os.path.join(out, "levels_banks.inc"), "w").write("\n".join(space.write(out)))
    open(os.path.join(out, "levels_rooms.inc"), "w").write("\n".join(text))
    open(os.path.join(out, "levels_palettes.inc"), "w").write("\n".join(colours))
    open(os.path.join(out, "levels_water.inc"), "w").write("\n".join(waters))
    write_floor(out)
    for run in space.used():
        print("banks $%02x-: %.1f of %d used" % run)


if __name__ == "__main__":
    main()
