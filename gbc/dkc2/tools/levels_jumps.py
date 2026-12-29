#!/usr/bin/env python3
"""Lists the jumps on the way from a room's start to its goal that are too much for the Kongs: levels_jumps.py [-v] [room...]

The Kongs jump as in the first game, which is shorter than in the GBA game, but the rooms are the GBA's. The way goes over
ground, ropes, hooks and barrels that shoot; enemies, tires and crates are left out, because they move. Of all ways it
takes the one that asks for the least beyond HEIGHT and LENGTH, and prints where it does so, with -v every jump and fall."""
import heapq
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import levels_ground as ground  # noqa: E402
from levels_gba import Rom, Room, gbc  # noqa: E402

HEIGHT, LENGTH = 70, 80     # a running jump on level ground that everyone can do (at best 71-74 high and 88 long)
SPEED = 88 / 44 * LENGTH / 88       # pixels per frame
GRAVITY = 2 * 72 / 22 ** 2          # up 72 pixels in 22 frames
STEP = 8
HANG = 14                   # where a Kong's position is below the hook or level rope that he holds (Diddy_StateHangHook)
REACH = 16, 24              # how near to that he must come before: his hands are above his feet
ENTRY, HOOK = 3, 41
GOALS = 95, 85               # the end of a level; the Kremkoin of a bonus room
BARRELS = 34, 35, 38, 39    # a flight out of one of them may go this far, in any direction:
FLIGHT = 320
SHAFT = 200                 # look no farther for the next place


class Way:
    def __init__(self, room):
        self.room = room
        w, h = gbc(room.width), gbc(room.height)
        solids = [p["points"] for p in room.polygons if p["mask"] & 6]
        decks = [p["points"] for p in room.polygons if not p["mask"] & 6]
        solid = np.zeros((h + 1, w), np.int32)
        self.places = []        # x, y, kind
        for x in range(w):
            c = ground.Column(solids, decks, x + 0.5)
            for a, b in c.solid:
                solid[max(a + 2, 0):max(b - 1, 0), x] = 1
            if x % STEP == STEP // 2:
                self.places += [(x, y, "ground") for y, _, _ in c.grounds if 0 <= y < h]
        for z in room.zones:
            (x0, x1), (y0, y1) = ((min(p[k] for p in z["points"]), max(p[k] for p in z["points"])) for k in (0, 1))
            if z["type"] in (5, 6):
                self.places += [(x, y, "rope") for x in {x0 + 4, (x0 + x1) // 2, x1 - 4}
                                for y in range(max(y0, 0), min(y1, h), STEP)]
            elif z["type"] == 7:
                self.places += [(x, (y0 + y1) // 2 + HANG, "rope") for x in range(x0, x1, STEP)]
        for a in room.actors:
            if a["class"] == HOOK:
                self.places.append((a["x"], a["y"] + HANG, "hook"))
            elif a["class"] in BARRELS:
                self.places.append((a["x"], a["y"] + 16, "barrel"))
        self.places = [p for p in self.places if 0 <= p[0] < w and p[1] < h]
        self.down = np.concatenate([np.zeros((1, w), np.int32), np.cumsum(solid, 0)])
        self.right = np.concatenate([np.zeros((h + 1, 1), np.int32), np.cumsum(solid, 1)], 1)
        self.columns = {}
        for k, p in enumerate(self.places):
            self.columns.setdefault(p[0] // SHAFT, []).append(k)

    def free(self, x0, y0, x1, y1, top):
        """Is there nothing solid on the way straight up, across at the line top, and down?"""
        t = max(top, 0)
        a, b = min(x0, x1), max(x0, x1)
        return (self.down[max(y0 - 2, t), x0] == self.down[t, x0] and self.down[max(y1 - 2, t), x1] == self.down[t, x1]
                and self.right[t, b + 1] == self.right[t, a])

    def beyond(self, p, q):
        """How many pixels more than HEIGHT and LENGTH it takes from p to q, with the height and length: 0 = can be done"""
        (x0, y0, kind0), (x1, y1, kind1) = p, q
        long = abs(x1 - x0)
        if kind0 == "barrel":
            return (0, 0, 0) if long + abs(y1 - y0) < FLIGHT else None
        near = (0, 0) if kind1 == "ground" else REACH
        long = max(long - near[0], 0)
        up = max(y0 - y1 - near[1], 0)
        best = None
        for h in sorted({up + 2, up + 12, 24, 48, HEIGHT, up + 40}):
            if h < up:
                continue
            top = y0 - h
            fall = max(y1 - top, 0)
            reach = SPEED * ((2 * h / GRAVITY) ** 0.5 + min((2 * fall / GRAVITY) ** 0.5, 22 + fall / 7))
            over = max(h - HEIGHT, 0) + max(long - reach, 0)
            if (best is None or over < best[0]) and self.free(x0, y0, x1, max(y1, top), top):
                best = over, max(h - 2, 0), long
        return best

    def neighbours(self, k):
        x, y, kind = self.places[k]
        for c in range(x // SHAFT - 2, x // SHAFT + 3):
            for j in self.columns.get(c, ()):
                q = self.places[j]
                dx, dy = abs(q[0] - x), q[1] - y
                if j == k:
                    continue
                if kind == q[2] and kind != "hook" and dx <= STEP and abs(dy) <= 2 * STEP:
                    yield j, 0.01, None
                elif dx <= (FLIGHT if kind == "barrel" else SHAFT) and dy > -SHAFT:
                    b = self.beyond(self.places[k], q)
                    if b:
                        yield j, 0.2 + b[0], b

    def nearest(self, x, y):
        return min(range(len(self.places)), key=lambda k: abs(self.places[k][0] - x) + abs(self.places[k][1] - y)
                   + (300 if self.places[k][1] < y - 8 else 0))

    def find(self, start, goal):
        """The way as [(place, place, beyond)], jumps and falls only"""
        cost, back, todo = {start: 0}, {}, [(0, start)]
        while todo:
            c, k = heapq.heappop(todo)
            if k == goal:
                break
            if c > cost[k]:
                continue
            for j, extra, b in self.neighbours(k):
                if c + extra < cost.get(j, 1e9):
                    cost[j] = c + extra
                    back[j] = k, b
                    heapq.heappush(todo, (c + extra, j))
        if goal != start and goal not in back:
            return None
        way, k = [], goal
        while k != start:
            j, b = back[k]
            if b:
                way.append((self.places[j], self.places[k], b))
            k = j
        return way[::-1]


def main():
    rom = Rom()
    everything = "-v" in sys.argv
    for n in [int(a) for a in sys.argv[1:] if a != "-v"] or [1, 2, 3, 4, 5, 65, 66, 67, *range(69, 80)]:
        room = Room(rom, n)
        way = Way(room)
        entry = next(a for a in room.actors if a["class"] == ENTRY and a["params"][0] == 0)
        x, y = entry["params"][4:6] if entry["params"][4] >= 0 else (entry["x"], entry["y"])
        goal = next(((a["x"], a["y"]) for c in GOALS for a in room.actors if a["class"] == c), None)
        if goal is None:
            print("room %d %s: no goal" % (n, room.name))
            continue
        jumps = way.find(way.nearest(x, y), way.nearest(*goal))
        if jumps is None:
            print("room %d %s: no way found" % (n, room.name))
            continue
        hard = [j for j in jumps if j[2][0] > 1]
        print("room %d %s: %d jumps and falls to the goal, %d too far" % (n, room.name, len(jumps), len(hard)))
        for a, b, (over, high, long) in jumps if everything else hard:
            print("  from %s %d,%d to %s %d,%d: %d high, %d long, %d too much" % (
                a[2], a[0], a[1], b[2], b[0], b[1], high, long, round(over)))


if __name__ == "__main__":
    main()
