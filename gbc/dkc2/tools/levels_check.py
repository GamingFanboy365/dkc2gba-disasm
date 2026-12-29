#!/usr/bin/env python3
"""Plays a level of dkc2.gbc in tools/emu/gbrun and compares what is in VRAM with the level's map: levels_check.py [room...]

The Kong is led to many places of the room, and the view follows him there, so that columns and rows are loaded in every
direction. Every few frames each tile on the screen must be the right one, with the right palette."""
import os
import random
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GBC = os.path.join(HERE, "..", "..")
sys.path[:0] = [os.path.join(GBC, "tools")]
from lzcomp import decompress  # noqa: E402

START = """run 120
poke wLevelEntrance %s
poke hGameState 01
run 150
"""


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
        f = self.d[h:h + 19]
        self.blocks, self.wide = f[0], f[3] | f[4] << 8
        self.tiles = f[9] * 0x4000 + 16 * (f[10] | f[11] << 8)
        self.low, self.high = (decompress(self.d, rom.at(f[12], f[k] | f[k + 1] << 8)) for k in (13, 15))
        self.low, self.high = (x[0] if isinstance(x, tuple) else x for x in (self.low, self.high))

    def cell(self, x, y):
        k = (y >> 2) * self.wide + (x >> 2)
        n = self.low[k] | self.high[k] << 8
        b = self.blocks * 0x4000 + 32 * n + 8 * (y & 3) + 2 * (x & 3)
        tile, attr = self.d[b], self.d[b + 1]
        t = self.tiles + 16 * (tile | (attr >> 3 & 15) << 8)
        return self.d[t:t + 16], attr & 0x87


def play(rom, room, script):
    text = START % rom.word("DKC2_Entrance_Room%03d_Start" % room) + script
    r = subprocess.run([os.path.join(GBC, "tools/emu/gbrun"), "dkc2.gbc"], input=text, capture_output=True, text=True,
                       cwd=GBC)
    return r.stdout


def check(rom, room, info, seed=0, stops=30, speed=6):
    """Leads the Kong through the room at `speed` pixels a frame, faster than he runs or falls for long."""
    rng = random.Random(room + seed)
    script = []
    w, h = info["size"]
    x, y = info["entries"]["0"]["x"], info["entries"]["0"]["y"]
    count = 0
    for _ in range(stops):
        tx, ty = rng.randrange(40, max(min(w, x + 700) - 40, 41)), rng.randrange(20, h)
        while (x, y) != (tx, ty):
            x += max(-speed, min(speed, tx - x))
            # not below the picture, where he would be lost
            low = next(r["bottom"] for r in info["camera_regions"] if x < r["right"])
            ty = min(ty, low - 16)
            y = min(y + max(-speed, min(speed, ty - y)), low - 16)
            script.append("poke wPlayer+0x14 %02X%02X\npoke wPlayer+0x1d %02X%02X\nrun 1" % (
                x & 255, x >> 8, y & 255, y >> 8))
            count += 1
            if count % 7 == 0:
                script.append("poke wPlayer+0x30 FF")  # blinking: nothing hurts him
                script.append("echo LOOK\npeek hCameraX 4\npeek rSCY 2\nvram 0 0x8000 0x2000\nvram 1 0x8000 0x2000")
    out = play(rom, room, "\n".join(script) + "\n").split("LOOK\n")[1:]
    m = Map(rom, room)
    bad = seen = 0
    views = set()
    for part in out:
        v = bytes(int(w, 16) for w in part.split() if re.fullmatch("[0-9A-F]{2}", w))
        # what the picture shows is the view of the frame before: only its low bytes are in SCY, SCX
        cx, cy = v[0] | v[1] << 8, v[2] | v[3] << 8
        cx -= (cx - v[5] + 128) % 256 - 128
        cy -= (cy - v[4] + 128) % 256 - 128
        views.add((cx, cy))
        vram = v[6:6 + 0x2000], v[6 + 0x2000:6 + 0x4000]
        for y in range(cy >> 3, (cy + 143 >> 3) + 1):
            for x in range(cx >> 3, (cx + 159 >> 3) + 1):
                k = 0x1800 + (y & 31) * 32 + (x & 31)
                t, a = vram[0][k], vram[1][k]
                p = 0x1000 + 16 * (t if t < 128 else t - 256)
                want, attr = m.cell(x, y)
                seen += 1
                if vram[a >> 3 & 1][p:p + 16] != want or a & 0x87 != attr:
                    bad += 1
                    if bad < 5:
                        print("  room %d: view %d,%d tile %d,%d differs" % (room, cx, cy, x, y))
    print("room %d: %d looks at %d places, %d tiles, %d wrong" % (room, len(out), len(views), seen, bad))
    return bad


def main():
    import json
    rom = Rom()
    rooms = [int(a) for a in sys.argv[1:]] or [1, 2, 3, 4, 5, 6]
    bad = 0
    for n in rooms:
        bad += check(rom, n, json.load(open(os.path.join(GBC, "build/gen/levels/room_%03d.json" % n))))
    sys.exit(bad > 0)


if __name__ == "__main__":
    main()
