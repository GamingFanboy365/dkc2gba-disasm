"""The ground of a room in the GBC engine's form: terrain types of 32 columns with one height each, from the polygons of
the GBA room. See docs/base/README.md (Backgrounds) and docs/levels.md."""
import math

import numpy as np

from levels_gba import RAIL, SCALE, THORNS

HURTS = 0x40                    # bit of a column's slope: thorns (THORNS in levels.inc)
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


class Thorns(list):
    """The points of brambles among the solids"""


class Column:
    """One pixel column: grounds [(y, slope, one way)], from top to bottom, and solid [(top, bottom)].
    The GBA game moves a single point through the terrain, as the GBC engine does, so ceilings need no room for the head."""

    def __init__(self, solids, decks, x):
        parts = []
        for p in solids:
            c = crossings(p, x)
            hurts = isinstance(p, Thorns)
            parts += [[a[0], b[0], a[1], hurts, hurts] for a, b in zip(c[::2], c[1::2])]
        parts.sort()
        joined = []
        for p in parts:
            if joined and p[0] <= joined[-1][1] + CLOSE:
                if p[1] > joined[-1][1]:
                    joined[-1][1], joined[-1][4] = p[1], p[4]
            else:
                joined.append(p)
        # nobody stands at the very top of a room: there a solid part is only a ceiling (a cell holds one of the two)
        self.grounds = [(round(a), s, False) for a, b, s, _, _ in joined if a > 4 or b > 32]
        self.solid = [(round(a), round(b)) for a, b, s, _, _ in joined]
        self.thorny_tops = {round(a) for a, _, _, top, _ in joined if top}
        self.thorny_ends = {round(b) for _, b, _, _, end in joined if end}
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


def coarser_thorns(a, b, across=8, down=4):
    """Nobody walks on thorns, so their outline goes in steps, which makes far fewer terrain types of it. They get smaller
    rather than larger. Cells with other ground in them stay as they are."""
    for x in range(0, a.shape[1], across):
        some, slopes = a[:, x:x + across], b[:, x:x + across]
        thorny = slopes & HURTS > 0
        for r in np.flatnonzero(thorny.any(1)):
            col = some[r]
            if not np.isin(col[~thorny[r]], (AIR, INSIDE)).all():
                continue
            kinds = np.where(np.isin(col, (AIR, INSIDE)), col, col & 0xE0)
            kind = int(np.bincount(kinds).argmax())
            if kind in (AIR, INSIDE):
                col[:], slopes[r] = kind, 0
                continue
            y = int(np.median(col[kinds == kind] & 31))
            y = y // down * down if kind & CEILING else min(-(-y // down) * down, 31)
            col[:], slopes[r] = kind | y, HURTS
    # A step can hide the surface of a few of its columns. What is solid right below air, without one, is a wall up to the
    # sky for the engine: give the inside a surface, and leave out a ceiling
    for r in range(1, a.shape[0]):
        slab = (a[r - 1] == AIR) & (a[r] & (AIR | CEILING) == CEILING)
        a[r, slab], b[r, slab] = AIR, 0
        top = (a[r - 1] == AIR) & (a[r] == INSIDE)
        for x in sorted(set(np.flatnonzero(top) // across * across)):       # the same for the whole step: fewer types
            part = a[r, x:x + across] == INSIDE
            b[r, x:x + across][part], a[r, x:x + across][part] = HURTS, 0


def walls_to_the_sky(cells, types):
    """How many columns go from air into something solid without a surface"""
    v = np.frombuffer(b"".join(types), np.uint8).reshape(-1, 64)[cells][..., :32]
    return int(((v[:-1] == AIR) & massive(v[1:])).sum())


def terrain(polygons, width, height):
    """Returns (cells, types, columns, lost): cells is a rows x columns array of indices into types (64 bytes each)."""
    solids = [(Thorns if p["kind"] == THORNS else list)((x * SCALE, y * SCALE) for x, y in p["points"]) for p in polygons if p["mask"] & 6]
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
                if not way and any(abs(y - t) <= 6 for t in c.thorny_tops):         # 6: fit_cells
                    b[r, x] |= HURTS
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
                if a[r, x] != INSIDE and limit in c.thorny_ends:
                    b[r, x] = HURTS
    coarser_thorns(a, b)
    types, cells = {bytes(np.full(32, AIR, np.uint8)) + bytes(32): 0}, np.zeros((rows, cols), int)
    for r in range(rows):
        for k in range(cols):
            t = a[r, 32 * k:32 * k + 32].tobytes() + b[r, 32 * k:32 * k + 32].tobytes()
            cells[r, k] = types.setdefault(t, len(types))
    return cells, list(types), columns, lost


def alike_types(cells, types):
    """Types that are nowhere more than a pixel apart become one, the one that is used more: a slope has as many types as
    there are heights where it enters a cell. Walls and thorns stay exact. Returns cells, types."""
    t = np.frombuffer(b"".join(types), np.uint8).reshape(-1, 64).astype(int)
    kind, slope = t[:, :32] & 0xE0, t[:, 32:]
    height = np.where(kind & AIR, t[:, :32], t[:, :32] & 31)
    steep = slope & 7
    may = ((steep < 6) & (slope & HURTS == 0) & (kind & AIR == 0)).astype(int)
    uses = np.bincount(cells.ravel(), minlength=len(t))
    kept, to = [0], np.zeros(len(t), int)
    for k in np.argsort(-uses, kind="stable"):
        if k == 0:
            continue
        q = np.array(kept[1:], int)
        both = np.minimum(may[q], may[k])
        same = (kind[q] == kind[k]) & (np.abs(height[q] - height[k]) <= both) & (np.abs(steep[q] - steep[k]) <= both) & (
            (slope[q] & ~7 == slope[k] & ~7) | (both > 0) & (np.minimum(steep[q], steep[k]) == 0))      # bit 3 says nothing at 0
        fits = q[same.all(1)]
        if len(fits):
            to[k] = to[fits[np.abs(height[fits] - height[k]).sum(1).argmin()]]
        else:
            to[k] = len(kept)
            kept.append(k)
    return to[cells], [types[k] for k in kept]


def solid_lines(t):
    """First and last line + 1 of what is solid, or below a deck, in each column of terrain types: two arrays (n, 32)"""
    v = t[:, :32].astype(int)
    air, ceiling = v & AIR > 0, v & (AIR | CEILING) == CEILING
    top = np.where(air | ceiling, 0, v & 31)
    bottom = np.where(air, np.where(v == INSIDE, 32, 0), np.where(ceiling, v & 31, 32))
    return top, bottom


def changed_lines(cells, types, now, now_types):
    """How many lines of each column (rows, columns, 32) are solid in one version of the ground and not in the other"""
    a, b = (np.frombuffer(b"".join(t), np.uint8).reshape(-1, 64) for t in (types, now_types))
    (t0, b0), (t1, b1) = ([v[c] for v in solid_lines(t)] for t, c in ((a, cells), (b, now)))
    return b0 - t0 + b1 - t1 - 2 * np.maximum(np.minimum(b0, b1) - np.maximum(t0, t1), 0)


def massive(v):
    """Solid, but without a surface on top"""
    return (v == INSIDE) | (v & (AIR | CEILING) == CEILING)


def fewer_types(cells, types, most):
    """join_types, again and again until no surface goes where that leaves a wall up to the sky (walls_to_the_sky): what has
    something solid right below it must not become air there, nor what has air above it something without a surface. And
    what hurts must go on hurting, and nothing else may"""
    before, slopes = np.hsplit(np.frombuffer(b"".join(types), np.uint8).reshape(-1, 64), 2)
    no_air, no_mass, as_sharp = np.zeros((3,) + before.shape, bool)
    while True:
        out, own, worst = join_types(cells, types, most, no_air, no_mass, as_sharp)
        after, sharp = np.split(np.frombuffer(b"".join(own), np.uint8).reshape(-1, 64)[out], 2, 2)
        walls = np.argwhere((after[:-1] == AIR) & massive(after[1:]))
        thorns = np.argwhere((sharp ^ slopes[cells]) & HURTS)
        if not len(walls) and not len(thorns):
            return out, own, worst
        for r, c, x in walls:
            upper, lower = cells[r, c], cells[r + 1, c]
            no_air[upper, x] |= before[upper, x] != AIR
            no_mass[lower, x] |= not massive(before[lower, x])
        for r, c, x in thorns:
            as_sharp[cells[r, c], x] = True


def join_types(cells, types, most, no_air, no_mass, as_sharp):
    """Joins the terrain types that differ least, but not the first, until there are no more than `most`. Returns them and the largest
    difference, in lines of a column, that came of it."""
    t = np.frombuffer(b"".join(types), np.uint8).reshape(-1, 64).astype(int)
    air = t[:, :32] & AIR > 0                        # AIR and INSIDE are kinds of their own, not heights
    f = np.where(air, t[:, :32], t[:, :32] & 0xE0)
    top, bottom = solid_lines(t)
    uses = np.bincount(cells.ravel(), minlength=len(t))
    alive = np.ones(len(t), bool)
    to = np.arange(len(t))
    # thorns, ceilings and walls may be off three times as far as what one walks on
    walked = np.where((t[:, 32:] & HURTS > 0) | air | (f == CEILING) | (t[:, 32:] & 7 >= 6), 1, 3)
    both = np.maximum(np.minimum(bottom[:, None], bottom[None]) - np.maximum(top[:, None], top[None]), 0)
    off = (bottom - top)[:, None] + (bottom - top)[None] - 2 * both         # so many lines of a column change
    off += 3 * np.maximum(off - 3, 0)
    cost = (off * np.maximum(walked[:, None], walked[None])).max(2) * 4 / 3 + 12 * (f[:, None] != f[None]).sum(2) + (t[:, None, 32:] != t[None, :, 32:]).mean(2)
    thorny = t[:, 32:] & HURTS
    cost += 12 * (thorny[:, None] != thorny[None]).sum(2)          # neither may a plank hurt nor may thorns be harmless
    cost[np.arange(len(t)), np.arange(len(t))] = 1e9
    cost[0] = cost[:, 0] = 1e9      # number 0 stays what it is: the engine takes it for air
    empty, mass = t[:, :32] == AIR, massive(t[:, :32])
    no_air, no_mass, as_sharp = no_air.copy(), no_mass.copy(), as_sharp.copy()

    def forbidden(k):
        return ((no_air[k] & empty) | (no_air & empty[k]) | (no_mass[k] & mass) | (no_mass & mass[k])
                | (as_sharp[k] | as_sharp) & (thorny[k] != thorny)).any(1)

    for k in np.flatnonzero((no_air | no_mass | as_sharp).any(1)):
        cost[k, forbidden(k)] = cost[forbidden(k), k] = 1e9
    while alive.sum() > most:
        i, j = np.unravel_index(cost.argmin(), cost.shape)
        if uses[i] < uses[j]:
            i, j = j, i
        uses[i] += uses[j]
        to[to == j] = i
        alive[j] = False
        cost[j] = cost[:, j] = 1e9
        no_air[i] |= no_air[j]
        no_mass[i] |= no_mass[j]
        as_sharp[i] |= as_sharp[j]
        cost[i, forbidden(i)] = cost[forbidden(i), i] = 1e9
    keep = np.flatnonzero(alive)
    place = {k: i for i, k in enumerate(keep)}
    out = np.vectorize(lambda c: place[to[c]])(cells)
    return out, [types[k] for k in keep], int(changed_lines(cells, types, out, [types[k] for k in keep]).max())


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
