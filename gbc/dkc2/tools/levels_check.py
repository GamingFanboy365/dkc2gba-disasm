#!/usr/bin/env python3
"""Plays a level of dkc2.gbc in tools/emu/gbrun and compares what is in VRAM with the level's map: levels_check.py [room...]

The Kong is led to many places of the room, and the view follows him there, so that columns and rows are loaded in every
direction. Every few frames each tile on the screen must be the right one, with the right palette. Then the heights of the
ground are compared."""
import os
import random
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GBC = os.path.join(HERE, "..", "..")
sys.path[:0] = [os.path.join(GBC, "tools")]
from lzcomp import decompress  # noqa: E402

ALLOWED = 2         # lines
FLOOR_ROOMS = 35, 136, 137  # as in levels_convert.py

START = """run 120
poke wLevelEntrance %s
poke hGameState 01
run 150
"""
ROOM = "peek wLevelEntrance 2\npeek hGameState 1"


class Rom:
    def __init__(self):
        self.d = open(os.path.join(GBC, "dkc2.gbc"), "rb").read()
        self.sym = {}
        for line in open(os.path.join(GBC, "dkc2.sym")):
            m = re.match(r"(\w+):(\w+) (\S+)$", line)
            if m:
                self.sym[m[3]] = int(m[1], 16), int(m[2], 16)

    def at(self, bank, address):
        return bank * 0x4000 + address - 0x4000

    def word(self, name):
        a = self.sym[name][1]
        return "%02X%02X" % (a & 255, a >> 8)


class Map:
    """A level's map, read from the ROM the way the engine does"""

    def __init__(self, rom, n):
        self.d = rom.d
        h = rom.at(*rom.sym["DKC2_MapHeaderRoom%03d" % n])
        f = self.d[h:h + 30]
        half = f[2] >> 7 << 8               # LEVELS_8MIB: banks $100-$1ff
        self.blocks, self.wide = f[0] | half, f[3] | f[4] << 8
        self.quarters, in_rom = f[7] | half, f[8] and f[8] | half
        self.tiles = (f[11] | half) * 0x4000 + 16 * (f[12] | f[13] << 8)
        if in_rom:
            self.low, self.high = (self.d[rom.at(in_rom + k, f[14] | f[15] << 8):] for k in (0, 1))
        else:
            self.low, self.high = (decompress(self.d, rom.at(f[14] | half, f[k] | f[k + 1] << 8)) for k in (15, 17))
        self.low, self.high = (x[0] if isinstance(x, tuple) else x for x in (self.low, self.high))

    def cell(self, x, y):
        k = (y >> 2) * self.wide + (x >> 2)
        n = self.low[k] | self.high[k] << 8
        b = self.blocks * 0x4000 + 8 * n + 4 * (y >> 1 & 1) + 2 * (x >> 1 & 1)
        q = self.d[b] | self.d[b + 1] << 8
        b = (self.quarters + (q & 7)) * 0x4000 + (q & 0x3FF8) + 4 * (y & 1) + 2 * (x & 1)
        tile, attr = self.d[b], self.d[b + 1]
        t = self.tiles + 16 * (tile | (attr >> 3 & 15) << 8)
        return self.d[t:t + 16], attr & 0x87


def play(rom, room, script):
    text = START % rom.word("DKC2_Entrance_Room%03d_Start" % room) + script
    r = subprocess.run([os.path.join(GBC, "tools/emu/gbrun"), "dkc2.gbc"], input=text, capture_output=True, text=True,
                       cwd=GBC)
    return r.stdout


def out_room(rom, room):
    """What ROOM shows while the room is being played"""
    return bytes.fromhex(rom.word("DKC2_Entrance_Room%03d_Start" % room)) + b"\x40"


def check(rom, room, info, seed=0, stops=30, speed=6):
    """Leads the Kong through the room at `speed` pixels a frame, faster than he runs or falls for long."""
    rng = random.Random(room + seed)
    script = []
    floor = [[g[0] for g in run] for count, run in info["ground"] for _ in range(count)]
    w, h = info["size"]
    x, y = info["entries"]["0"]["x"], info["entries"]["0"]["y"]
    count = 0
    for _ in range(stops):
        tx, ty = rng.randrange(40, max(min(w, x + 700) - 40, 41)), rng.randrange(20, h)
        while (x, y) != (tx, ty):
            x += max(-speed, min(speed, tx - x))
            # not below the picture, where he would be lost, nor far below the last ground: with none under him the
            # camera takes the top of the region for its goal
            low = next(r["bottom"] for r in info["camera_regions"] if x < r["right"])
            if x < len(floor) and floor[x]:
                low = min(low, floor[x][-1] + 17)
            ty = min(ty, low - 16)
            y = min(y + max(-speed, min(speed, ty - y)), low - 16)
            script.append("poke wPlayer+0x14 %02X%02X\npoke wPlayer+0x1d %02X%02X\nrun 1" % (
                x & 255, x >> 8, y & 255, y >> 8))
            count += 1
            if count % 7 == 0:
                script.append("poke wPlayer+0x30 FF")  # blinking: nothing hurts him
                script.append("echo LOOK\npeek hCameraX 4\npeek rSCY 2\npeek 0xC0DD 2\n" + ROOM + "\nvram 0 0x8000 0x2000\nvram 1 0x8000 0x2000")
    out = play(rom, room, "\n".join(script) + "\n").split("LOOK\n")[1:]
    m = Map(rom, room)
    bad = seen = looks = 0
    views = set()
    for part in out:
        v = bytes(int(w, 16) for w in part.split() if re.fullmatch("[0-9A-F]{2}", w))
        # what the picture shows is the view of the frame before: only its low bytes are in SCY, SCX
        cx, cy = v[0] | v[1] << 8, v[2] | v[3] << 8
        if room in FLOOR_ROOMS and v[4] == v[6]:
            v = v[:4] + v[7:8] + v[5:]      # rSCY is still that of the rising floor; levels_floor.asm keeps the room's
        v = v[:6] + v[8:]
        cx -= (cx - v[5] + 128) % 256 - 128
        cy -= (cy - v[4] + 128) % 256 - 128
        if v[6:9] != out_room(rom, room):
            print("  room %d: left by one of its exits, by time or by its goal" % room)
            break
        looks += 1
        views.add((cx, cy))
        vram = v[9:9 + 0x2000], v[9 + 0x2000:9 + 0x4000]
        for y in range(cy >> 3, (cy + 143 >> 3) + 1):
            for x in range(cx >> 3, (cx + 159 >> 3) + 1):
                k = 0x1800 + (y & 31) * 32 + (x & 31)
                t, a = vram[0][k], vram[1][k]
                p = 0x1000 + 16 * (t if t < 128 else t - 256)
                want, attr = m.cell(x, y)
                seen += 1
                if vram[a >> 3 & 1][p:p + 16] != want or a & 0x87 != attr:
                    bad += 1
                    if os.environ.get("VERBOSE"): print("   ", len(views), count, (cx, cy), (x, y), t, hex(a), hex(attr))
                    if bad < 5:
                        print("  room %d: view %d,%d tile %d,%d differs" % (room, cx, cy, x, y))
    print("room %d: %d looks at %d places, %d tiles, %d wrong" % (room, looks, len(views), seen, bad))
    return bad


def check_ground(rom, room, info):
    """Puts the Kong just above the ground at up to 200 places and compares the height the engine finds there."""
    rng = random.Random(room)
    columns = [g for count, g in info["ground"] for _ in range(count)]
    width, height = min(info["size"][0], info["used"][0]), info["size"][1]
    script, places = [], []
    for x in range(24, width - 24, max(1, width // 200)):
        some = [g[0] for g in columns[x] if 20 < g[0] < height - 20]
        if some:
            y = rng.choice(some) - 1
            places.append((x, y))
            # not moving, and with time for the engine to find him a place outside of what is solid
            script.append("poke wPlayer+0x30 FF\npoke wPlayer+0x11 0000\npoke wPlayer+0x1a 0000\n"
                          "poke wPlayer+0x14 %02X%02X\npoke wPlayer+0x1d %02X%02X\nrun 8\n"
                          "echo LOOK\npeekw wPlayer+0x14\npeekw wPlayer+0x06\n" % (x & 255, x >> 8, y & 255, y >> 8) + ROOM)
    bad = seen = 0
    for place, part in zip(places, play(rom, room, "\n".join(script) + "\n").split("LOOK\n")[1:]):
        lines = part.split("\n")
        if bytes.fromhex("".join(lines[2:4])) != out_room(rom, room):
            print("  room %d: left by one of its exits, by time or by its goal" % room)
            break
        x, y = (int(line.split("=")[1]) for line in lines[:2])
        seen += 1
        # alike terrain types are one, which moves the ground by a line, by a few in rooms with too many of them
        if not 0 <= x < len(columns) or min((abs(y - g[0]) for g in columns[x]), default=99) > ALLOWED:
            bad += 1
            print("  room %d: led to %d,%d: at x %d the ground is said to be at %d" % ((room,) + place + (x, y)))
    print("room %d: ground at %d places, %d wrong" % (room, seen, bad))
    return bad


def main():
    import json
    rom = Rom()
    rooms = [int(a) for a in sys.argv[1:]] or [1, 2, 3, 4, 5, 6]
    bad = 0
    for n in rooms:
        info = json.load(open(os.path.join(GBC, "build/gen/levels/room_%03d.json" % n)))
        bad += check(rom, n, info) + check_ground(rom, n, info)
    sys.exit(bad > 0)


if __name__ == "__main__":
    main()
