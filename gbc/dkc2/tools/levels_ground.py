"""The ground of a room in the GBC engine's form: terrain types of 32 columns with one height each, from the polygons of
the GBA room. See docs/base/README.md (Backgrounds) and docs/levels.md."""
import math

import numpy as np

from levels_gba import RAIL, SCALE

AIR, INSIDE = 0x20, 0x21        # column without ground in this cell: look further down, or up
CEILING, ONE_WAY = 0x40, 0x80
CLOSE = 9                       # solids with a smaller gap between them count as one
WALL = 1.85                     # from this slope on it is a wall: the engine's types 6 and 7, see slope_byte
RAIL_STEEPEST = 1.8              # rails (up to 2.4) are no wall to a cart
STEP = 13                       # what is so much higher than the Kong's feet stops him, less lifts him (CollideWithTerrain)


def slope_byte(s):
    """Bits 0-2 how steep (6 and more: a wall to whoever walks up), bit 3 set where the ground falls to the right. The
    limits were measured from the first game's terrain types."""
    a = abs(s)
    k = sum(a >= limit for limit in (0.2, 0.5, 0.8, 0.95, 1.4, WALL))
    return k | (8 if k and s > 0 else 0)


def crossings(points, x):
    """Where the vertical line at x crosses a polygon: sorted (y, slope, direction of the segment)."""
    out = []
    for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
        if (ax <= x) != (bx <= x):
            s = (by - ay) / (bx - ax)
            out.append((ay + (x - ax) * s, s, 1 if bx > ax else -1))
    return sorted(out)


class Rail(list):
    """The points of a rail among the decks"""


class Column:
    """One pixel column: grounds [(y, slope, one way)], from top to bottom, and solid [(top, bottom)].
    The GBA game moves a single point through the terrain, as the GBC engine does, so ceilings need no room for the head."""

    def __init__(self, solids, decks, x):
        parts = []
        for p in solids:
            c = crossings(p, x)
            parts += [[a[0], b[0], a[1]] for a, b in zip(c[::2], c[1::2])]
        parts.sort()
        joined = []
        for p in parts:
            if joined and p[0] <= joined[-1][1] + CLOSE:
                joined[-1][1] = max(joined[-1][1], p[1])
            else:
                joined.append(p)
        # nobody stands at the very top of a room: there a solid part is only a ceiling (a cell holds one of the two)
        self.grounds = [(round(a), s, False) for a, b, s in joined if a > 4 or b > 32]
        self.solid = [(round(a), round(b)) for a, b, s in joined]
        for p in decks:
            for y, s, way in crossings(p, x):
                if way > 0 and not any(a - 2 <= y < b for a, b in self.solid):
                    if isinstance(p, Rail):
                        s = max(-RAIL_STEEPEST, min(RAIL_STEEPEST, s))
                    self.grounds.append((round(y), s, True))
        self.grounds.sort(key=lambda g: g[0])


def fit_cells(grounds, rows, lost):
    """Puts each ground into its 32-pixel cell. Only one fits, so of two in a cell one is moved over the nearest edge if
    that is a few pixels away; otherwise the lower one is left out."""
    cells = {}
    for y, s, way in grounds:
        r = y // 32
        if not 0 <= r < rows:
            continue
        if r in cells:
            other = cells[r]
            up = other[0] - (32 * r - 1)
            down = 32 * r + 32 - y
            if up <= min(down, 6) and r and r - 1 not in cells:
                cells[r - 1] = (32 * r - 1,) + other[1:]
            elif down <= 6 and r + 1 < rows:
                cells[r + 1] = (32 * r + 32, s, way)
                continue
            else:
                lost.append((y, other[0]))
                continue
        cells[r] = (y, s, way)
    return cells


def clear_feet(columns):
    """Where a wall goes up from the ground, the ground goes on below its first STEP pixels. The Kong would creep onto the
    wall there, and on ground so steep he can neither walk on nor jump. Returns the feet: (x, y, columns, rise)."""
    feet = []

    def next_to(x, y):
        """The ground of column x that goes on from height y"""
        near = [g for g in columns[x].grounds if abs(g[0] - y) <= abs(g[1]) + 2] if 0 <= x < len(columns) else []
        return min(near, key=lambda g: abs(g[0] - y)) if near else None

    for side in 1, -1:                              # walls that go up to the right, to the left
        def is_wall(g):
            return not g[2] and -g[1] * side >= WALL

        for x in range(len(columns))[::side]:
            for foot in list(columns[x].grounds):
                if is_wall(foot):
                    continue
                run, at, y = [], x + side, foot[0]
                while True:
                    g = next_to(at, y)
                    if g is None or not is_wall(g) or g[0] > foot[0]:
                        break
                    run.append((at, g))
                    at, y = at + side, g[0]
                if not run:
                    continue
                feet.append((x, foot[0], len(run), foot[0] - run[-1][1][0]))
                for at, g in run:
                    if foot[0] - g[0] >= STEP:
                        break
                    c = columns[at]
                    c.grounds[c.grounds.index(g)] = (foot[0], 0, False)
                    c.solid = [(foot[0], b) if a == g[0] and b > foot[0] else (a, b) for a, b in c.solid]
    return feet


def walks_up_from(columns, x, t, top):
    """Does the surface of a solid, at t in column x, come up from below the line `top` (between two cells) just beside x?"""
    if not (top and top - 8 <= t < top):
        return False
    if not any(abs(y - t) <= 1 and abs(s) < WALL for y, s, way in columns[x].grounds):
        return False
    return any(top <= y < top + 8 and not way and abs(s) < WALL
               for c in columns[max(x - 6, 0):x + 7] for y, s, way in c.grounds)


def terrain(polygons, width, height):
    """Returns (cells, types, columns, lost): cells is a rows x columns array of indices into types (64 bytes each)."""
    solids = [[(x * SCALE, y * SCALE) for x, y in p["points"]] for p in polygons if p["mask"] & 6]
    decks = [(Rail if p["kind"] == RAIL else list)((x * SCALE, y * SCALE) for x, y in p["points"]) for p in polygons if not p["mask"] & 6]
    rows, cols = height // 32, width // 32
    a = np.full((rows, width), AIR, np.uint8)
    b = np.zeros((rows, width), np.uint8)
    lost = []
    columns = [Column(solids, decks, x + 0.5) for x in range(width)]
    clear_feet(columns)
    for x, c in enumerate(columns):
        gone = []
        cells = fit_cells(c.grounds, rows, gone)
        lost += [(x,) + g for g in gone]
        for r in range(rows):
            top, bottom = 32 * r, 32 * r + 32
            if r in cells:
                y, s, way = cells[r]
                a[r, x] = (y - top) | (ONE_WAY if way else 0)
                b[r, x] = slope_byte(s)
                continue
            for t, limit in c.solid:
                if t >= bottom or limit <= top:
                    continue
                if limit < bottom + 8 and walks_up_from(columns, x, t, top):
                    a[r, x] = INSIDE    # as a ceiling it would stop who comes walking up the slope
                elif limit < bottom:
                    a[r, x] = CEILING | (limit - top)
                elif limit >= bottom + 8:
                    a[r, x] = INSIDE
                else:
                    a[r, x] = CEILING | 31
    types, cells = {bytes(np.full(32, AIR, np.uint8)) + bytes(32): 0}, np.zeros((rows, cols), int)
    for r in range(rows):
        for k in range(cols):
            t = a[r, 32 * k:32 * k + 32].tobytes() + b[r, 32 * k:32 * k + 32].tobytes()
            cells[r, k] = types.setdefault(t, len(types))
    return cells, list(types), columns, lost


def fewer_types(cells, types, most):
    """Joins the terrain types that differ least, but not the first, until there are no more than `most`. Returns them and the largest
    difference in height that came of it."""
    t = np.frombuffer(b"".join(types), np.uint8).reshape(-1, 64).astype(int)
    h, f = t[:, :32] & 31, t[:, :32] & 0xE0
    uses = np.bincount(cells.ravel(), minlength=len(t))
    alive = np.ones(len(t), bool)
    to = np.arange(len(t))
    cost = np.abs(h[:, None] - h[None]).max(2) * 4 + 12 * (f[:, None] != f[None]).sum(2) + (t[:, None, 32:] != t[None, :, 32:]).mean(2)
    cost[np.arange(len(t)), np.arange(len(t))] = 1e9
    cost[0] = cost[:, 0] = 1e9      # number 0 stays what it is: the engine takes it for air
    worst = 0
    while alive.sum() > most:
        i, j = np.unravel_index(cost.argmin(), cost.shape)
        worst = max(worst, cost[i, j] / 4)
        if uses[i] < uses[j]:
            i, j = j, i
        uses[i] += uses[j]
        to[to == j] = i
        alive[j] = False
        cost[j] = cost[:, j] = 1e9
    keep = np.flatnonzero(alive)
    place = {k: i for i, k in enumerate(keep)}
    return np.vectorize(lambda c: place[to[c]])(cells), [types[k] for k in keep], worst


def heights(cells, types):
    """For checking: the ground heights of the map, as (y, x, flags) of every column that has one."""
    out = []
    for r, row in enumerate(cells):
        for k, t in enumerate(row):
            for i in range(32):
                v = types[t][i]
                if not v & 0x20:
                    out.append((32 * r + (v & 31), 32 * k + i, v & 0xC0))
    return out


def camera_limits(polygons, width, height):
    """The GBA game's camera lines are solid shapes that push the corners of the view out. Returns for each column of the
    room the highest and lowest line that may be shown when an edge of the view is there."""
    out = np.zeros((width, 2))
    for x in range(width):
        parts = []
        for p in polygons:
            c = [y * SCALE for y, _, _ in crossings(p, (x + 0.5) / SCALE)]
            parts += list(zip(c[::2], c[1::2]))
        top, gaps = 0.0, []
        for a, b in sorted(parts):
            gaps.append((top, a))
            top = max(top, b)
        gaps.append((top, height))
        best = max(gaps, key=lambda g: g[1] - g[0])
        out[x] = max(best[0], 0), min(best[1], height)
    return out


# As the first game's levels have them: most of its regions are wider than 128 pixels, and none is lower than the screen
REGION_WIDTH, REGION_HEIGHT, REGION_STEP = 160, 152, 24


def camera_regions(limits, width, height, step=32):
    """Camera regions side by side: [left, right, top, bottom]. While the Kong is in one, its top and bottom limit the
    view, which follows him as in the first game. The GBA's lines slope; here each region shows all that they allow
    somewhere in it. Neighbours that differ little, or are narrow, become one."""
    regions = []
    for x in range(0, width, step):
        left = min(max(x + step // 2 - 0x50, 0), width - 160)
        part = limits[left:left + 160]
        regions.append([x, min(x + step, width), part[:, 0].min(), part[:, 1].max()])

    def more(a, b):     # what more is shown if two become one
        t, u = min(a[2], b[2]), max(a[3], b[3])
        return (a[2] - t + u - a[3]) * (a[1] - a[0]) + (b[2] - t + u - b[3]) * (b[1] - b[0])

    while len(regions) > 1:
        choice = []
        for k, (a, b) in enumerate(zip(regions, regions[1:])):
            if min(a[1] - a[0], b[1] - b[0]) < REGION_WIDTH or max(abs(a[2] - b[2]), abs(a[3] - b[3])) < REGION_STEP:
                choice.append((more(a, b), k))
        if not choice:
            break
        k = min(choice)[1]
        a, b = regions[k], regions.pop(k + 1)
        regions[k] = [a[0], b[1], min(a[2], b[2]), max(a[3], b[3])]
    for r in regions:
        r[2], r[3] = math.floor(r[2]), math.ceil(r[3])
        if r[3] - r[2] < REGION_HEIGHT:
            r[2] = max(0, r[3] - REGION_HEIGHT)
            r[3] = min(height, max(r[3], r[2] + REGION_HEIGHT))
    return regions
