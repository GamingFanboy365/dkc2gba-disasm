"""The ground of a room in the GBC engine's form: terrain types of 32 columns with one height each, from the polygons of
the GBA room. See docs/base/README.md (Backgrounds) and docs/levels.md."""
import math

import numpy as np

AIR, INSIDE = 0x20, 0x21        # column without ground in this cell: look further down, or up
CEILING, ONE_WAY = 0x40, 0x80
HEAD = 24                       # a Kong's feet stay this far below a ceiling
CLOSE = 6                       # solids with a smaller gap between them count as one


def slope_byte(s):
    """Bits 0-2 how steep (6 and more: a wall to whoever walks up), bit 3 set where the ground falls to the right. The
    limits were measured from the first game's terrain types."""
    a = abs(s)
    k = sum(a >= limit for limit in (0.2, 0.5, 0.8, 0.95, 1.4, 1.85))
    return k | (8 if k and s > 0 else 0)


def crossings(points, x):
    """Where the vertical line at x crosses a polygon: sorted (y, slope, direction of the segment)."""
    out = []
    for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
        if (ax <= x) != (bx <= x):
            s = (by - ay) / (bx - ax)
            out.append((ay + (x - ax) * s, s, 1 if bx > ax else -1))
    return sorted(out)


class Column:
    """One pixel column: grounds [(y, slope, one way)], from top to bottom, and blocked [(top, lowest place for feet)]."""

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
        self.grounds = [(round(a), s, False) for a, b, s in joined]
        self.blocked = [(round(a), round(b) + HEAD) for a, b, s in joined]
        self.solid = [(round(a), round(b)) for a, b, s in joined]
        for p in decks:
            for y, s, way in crossings(p, x):
                if way > 0 and not any(a - 2 <= y < b for a, b in self.solid):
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


def terrain(polygons, width, height, scale=2 / 3):
    """Returns (cells, types, columns, lost): cells is a rows x columns array of indices into types (64 bytes each)."""
    solids = [[(x * scale, y * scale) for x, y in p["points"]] for p in polygons if p["mask"] & 6]
    decks = [[(x * scale, y * scale) for x, y in p["points"]] for p in polygons if not p["mask"] & 6]
    rows, cols = height // 32, width // 32
    a = np.full((rows, width), AIR, np.uint8)
    b = np.zeros((rows, width), np.uint8)
    lost, columns = [], []
    for x in range(width):
        c = Column(solids, decks, x + 0.5)
        columns.append(c)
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
            for t, limit in c.blocked:
                if t >= bottom or limit <= top:
                    continue
                if limit < bottom:
                    a[r, x] = CEILING | (limit - top)
                elif any(s0 <= top + 16 < s1 for s0, s1 in c.solid) and limit >= bottom + 8:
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
    """Joins the terrain types that differ least until there are no more than `most`. Returns them and the largest
    difference in height that came of it."""
    t = np.frombuffer(b"".join(types), np.uint8).reshape(-1, 64).astype(int)
    h, f = t[:, :32] & 31, t[:, :32] & 0xE0
    uses = np.bincount(cells.ravel(), minlength=len(t))
    alive = np.ones(len(t), bool)
    to = np.arange(len(t))
    cost = np.abs(h[:, None] - h[None]).max(2) * 4 + 12 * (f[:, None] != f[None]).sum(2) + (t[:, None, 32:] != t[None, :, 32:]).mean(2)
    cost[np.arange(len(t)), np.arange(len(t))] = 1e9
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


def camera_limits(polygons, width, height, view=(240, 160), scale=2 / 3):
    """Camera lines are solid shapes that push the corners of the view out. Returns for each GBC column of the room the
    highest and lowest picture line (GBC) that may be shown when an edge of the view is there."""
    out = np.zeros((width, 2))
    for x in range(width):
        parts = []
        for p in polygons:
            c = [y for y, _, _ in crossings(p, (x + 0.5) / scale)]
            parts += list(zip(c[::2], c[1::2]))
        top, best = 0.0, (0.0, height / scale)
        gaps = []
        for a, b in sorted(parts):
            gaps.append((top, a))
            top = max(top, b)
        gaps.append((top, height / scale))
        best = max(gaps, key=lambda g: g[1] - g[0])
        out[x] = max(best[0], 0) * scale, min(best[1] * scale, height)
    return out


def camera_regions(limits, width, height, step=32, near=10):
    """Regions side by side: [left, right, top, bottom] in GBC pixels. The view is 160x144; while the player is in one,
    its top and bottom limit the view. A region ends where the limits move by more than `near`."""
    rows = []
    for x in range(0, width, step):
        cam = min(max(x + step // 2 - 0x50, 0), width - 160)
        t = max(limits[cam][0], limits[cam + 159][0])
        b = min(limits[cam][1], limits[cam + 159][1])
        rows.append([x, min(x + step, width), t, b])
    out = []
    for r in rows:
        if out and abs(r[2] - out[-1][4]) <= near and abs(r[3] - out[-1][5]) <= near:
            out[-1][1] = r[1]
            out[-1][2], out[-1][3] = min(out[-1][2], r[2]), max(out[-1][3], r[3])
        else:
            out.append(r + r[2:])
    regions = []
    for left, right, t, b, _, _ in out:
        t, b = math.floor(t), math.ceil(b)
        if b - t < 144:
            t = max(0, b - 144)
            b = max(b, t + 144)
        regions.append([left, right, t, min(b, height)])
    return regions
