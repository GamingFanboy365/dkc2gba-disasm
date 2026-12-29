"""Turns GBA rooms into Game Boy Color tiles: one flat picture per room, 8 palettes of 4 colours for it, and 8x8 tiles."""
import numpy as np

# Colours are compared as brightness and two colour differences (blue, red), with these weights.
SEE = (np.array([[0.30, 0.59, 0.11], [-0.17, -0.33, 0.50], [0.50, -0.42, -0.08]]) * [[2.0], [1.7], [2.2]]).T.astype(np.float32)
UNSEE = np.linalg.inv(SEE)


# ------------------------------------------------------------------ the flat picture
def repeat(pic, h, w):
    return pic[np.ix_(np.arange(h) % pic.shape[0], np.arange(w) % pic.shape[1])]


def sky_and_sea(layers, h, w):
    """The deck levels' clouds, horizon and sea. On the GBA this picture stands still behind the ship; here it scrolls with
    it. So the clouds go on upwards, mirrored, and the sea downwards. It repeats every 256 pixels."""
    p = layers[222].rgb[:160, :256]       # the horizon is row 80
    y = np.arange(h) - SKY_TOP
    y = np.where(y < 0, -1 - y, y)
    last = len(p) - 1
    y = np.where(y > last, last - (y - last - 1) % 56, y)
    return repeat(p[y], h, w)


def clouds(layers, h, w):
    """The rigging levels' sky repeats every 264 pixels both ways."""
    return repeat(layers[229].rgb[:264, :264], h, w)


def hold(layers, h, w):
    """The flooded hold: the ship's planks, darker and bluer, as they look through the water."""
    layer = layers[219]
    p = layer.rgb[:240, :256].astype(float)
    p[~layer.mask[:240, :256]] = 30, 60, 100        # the portholes
    # more contrast than there is, or the planks would be one colour in the end
    p = np.clip((p.mean(2, keepdims=True) * 1.4 - 40), 0, 110) * [0.45, 0.60, 0.85] + [6, 14, 40]
    return repeat(np.clip(p, 0, 255).astype(np.uint8), h, w)


def crystals(layers, h, w):
    """The mine shafts' wall repeats every 192 pixels both ways."""
    return repeat(layers[225].rgb[:192, :192], h, w)


def volcano(layers, h, w):
    """The volcano levels: sky, mountains with lava falls, and rocks with the lake of lava before them. On the GBA the three
    move at different speeds; here they are one picture that repeats every 256 pixels. How high they stand behind the
    room is a guess: LAVA_EDGE is how far above the room's bottom the lake begins."""
    edge = h - LAVA_EDGE
    y = np.arange(h)
    out = np.zeros((h, 256, 3), np.uint8)
    # row of the picture that is at the edge of the lake, last row used
    for number, row, last in ((228, 207, 167), (202, 174, 287), (214, 188, 335)):
        if number not in layers:
            if number == 228:       # the boss has no picture of the sky, only its colour
                out[:] = SKY
            continue
        at = y - edge + row
        x = np.arange(256)
        if number == 228:
            x = np.minimum(x, 239)
            at = np.where(at < 0, 31 - np.abs((-1 - at) % 64 - 31.5).astype(int), at)   # the sky goes on, mirrored
        inside = np.clip(at, 0, last)
        mask = layers[number].mask[inside][:, x] & (at >= 0)[:, None]
        out[mask] = layers[number].rgb[inside][:, x][mask]
    return repeat(out, h, w)


SKY_TOP = 120   # the line of the room where the first line of the GBA's sky goes
LAVA_EDGE = 96
SKY = 189, 90, 41
# what goes behind the playfield, by the number of a layer's map (archive type 3): function to call with all layers
BACKDROPS = {222: sky_and_sea, 229: clouds, 219: hold, 225: crystals, 214: volcano}


def flat_picture(room):
    """The room as RGB 0-31 (h, w, 3), and which pixels stand in front of the sprites. The size is rounded up to whole
    32-pixel blocks."""
    hh, ww = (room.height + 31) // 32 * 32, (room.width + 31) // 32 * 32
    fields = [x for x in room.layers if x.present and x.ratio == 1 and not x.flags & 0x40]
    out, front = np.zeros((hh, ww, 3), np.uint8), np.zeros((hh, ww), bool)
    behind = {x.map: x for x in room.layers if x.present and x not in fields}
    for number in behind:
        if number in BACKDROPS:
            out = BACKDROPS[number](behind, hh, ww).copy()
    low = max(f.priority for f in fields)
    for lay in sorted(fields, key=lambda x: (-x.priority, -x.index)):
        a, b = min(hh, lay.mask.shape[0]), min(ww, lay.mask.shape[1])
        m = lay.mask[:a, :b]
        out[:a, :b][m] = lay.rgb[:a, :b][m]
        if lay.priority < low:
            front[:a, :b] |= m
    return np.round(out / 255 * 31).astype(np.uint8), front


# ------------------------------------------------------------------ palettes
def cut(pic):
    """(h, w, 3) -> (h / 8, w / 8, 64, 3)"""
    h, w = pic.shape[:2]
    return pic.reshape(h // 8, 8, w // 8, 8, -1).transpose(0, 2, 1, 3, 4).reshape(h // 8, w // 8, 64, -1)


def nearest(px, pal):
    """Index of the nearest of pal's colours for every pixel, and the squared distance."""
    d = (px * px).sum(-1)[..., None] - 2 * px @ pal.T + (pal * pal).sum(-1)
    i = d.argmin(-1)
    return i, np.take_along_axis(d, i[..., None], -1)[..., 0]


MOST = 3000     # so many tiles are enough to choose palettes by
MEAN = 3.0      # a tile whose average colour is off shows as a square, so that error counts this many times more


def cost_of(t, pals):
    """Error of each tile (n, 64, 3, already in SEE's space) with each palette (n, 8), and the colour numbers."""
    e, idx = [], []
    for p in pals:
        i, d = nearest(t, p)
        off = (t - p[i]).mean(1)
        e.append(d.sum(1) + MEAN * 64 * (off * off).sum(1))
        idx.append(i)
    return np.stack(e, 1), idx


def four_colours(px, weight, start, rounds=6):
    c = start.copy()
    for _ in range(rounds):
        i, d = nearest(px, c)
        n = np.bincount(i, weight, 4)
        for k in range(3):
            s = np.bincount(i, weight * px[:, k], 4)
            c[:, k] = np.where(n > 0, s / np.maximum(n, 1e-9), c[:, k])
        for k in np.flatnonzero(n == 0):        # an unused colour goes to the worst pixel
            c[k] = px[(d * weight).argmax()]
    return c


def fit_palettes(tiles, count, seed=1, tries=6, rounds=14):
    """8 palettes of 4 colours for the tiles (n, 64, 3), which appear count times each. Returns palettes (8, 4, 3) in
    whole steps of 0-31."""
    rng = np.random.default_rng(seed)
    if len(tiles) > MOST:
        some = rng.choice(len(tiles), MOST, False)
        tiles, count = tiles[some], count[some]
    t = tiles.astype(np.float32) @ SEE
    weight = np.sqrt(count).astype(np.float32)
    mean = np.concatenate([t.mean(1), t.std(1), np.percentile(t, (10, 90), 1).transpose(1, 0, 2).reshape(len(t), -1)], 1)
    best = None

    def refit(sel, start):
        px = t[sel]
        if len(px) > 250:
            px = px[rng.choice(len(px), 250, False, weight[sel] / weight[sel].sum())]
            w = np.ones(len(px))
        else:
            w = weight[sel]
        return four_colours(px.reshape(-1, 3), np.repeat(w, 64), start)

    def errors(pals):
        return cost_of(t, pals)[0]
    for attempt in range(tries):
        c = mean[rng.choice(len(t), 8, False, weight / weight.sum())]
        for _ in range(12):
            a = ((mean[:, None] - c[None]) ** 2).sum(-1).argmin(1)
            c = np.stack([np.average(mean[a == k], 0, weight[a == k]) if (a == k).any() else mean[rng.integers(len(t))]
                          for k in range(8)])
        pals = np.stack([refit(np.flatnonzero(a == k) if (a == k).any() else rng.choice(len(t), 9),
                               t[rng.choice(len(t), 4), rng.integers(0, 64, 4)]) for k in range(8)])
        for r in range(rounds):
            e = errors(pals)
            a = e.argmin(1)
            cost = e[np.arange(len(t)), a] * weight
            if r in (4, 7, 9):      # give up the palette that is missed least; put it where the error is largest
                rest = np.sort(e, 1)[:, 1] * weight
                loss = np.bincount(a, rest - cost, 8)
                k = loss.argmin()
                worst = np.bincount(a, cost, 8)
                worst[k] = 0
                bad = np.flatnonzero(a == worst.argmax())
                bad = bad[np.argsort(cost[bad])[len(bad) // 2:]]
                trial = pals.copy()
                trial[k] = refit(bad, t[rng.choice(bad, 4), rng.integers(0, 64, 4)])
                if (errors(trial).min(1) * weight).sum() < cost.sum() * 1.02:
                    pals = trial
                continue
            pals = np.stack([refit(np.flatnonzero(a == k), pals[k]) if (a == k).any() else pals[k] for k in range(8)])
        whole = np.clip(np.round(pals @ UNSEE), 0, 31).astype(np.float32)
        total = (errors(whole @ SEE).min(1) * weight).sum()
        if best is None or total < best[0]:
            best = total, whole
    pals = best[1]
    return np.stack([p[np.argsort((p * [2, 5, 1]).sum(1))[::-1]] for p in pals]).astype(int), best[0]


def share_colours(pals, near=2.6):
    """Colours of different palettes that nearly match become the same, so that no edge shows where one tile's sky meets
    the next."""
    c = pals.reshape(-1, 3).astype(np.float32)
    group = np.arange(len(c))
    centre = c @ SEE
    size = np.ones(len(c))
    while True:
        live = np.unique(group)
        d = ((centre[live][:, None] - centre[live][None]) ** 2).sum(-1) ** 0.5
        # two colours of one palette stay apart
        for i, a in enumerate(live):
            for j, b in enumerate(live):
                if i == j or set(np.flatnonzero(group == a) // 4) & set(np.flatnonzero(group == b) // 4):
                    d[i, j] = 1e9
        i, j = np.unravel_index(d.argmin(), d.shape)
        if d[i, j] > near:
            break
        a, b = live[i], live[j]
        centre[a] = (centre[a] * size[a] + centre[b] * size[b]) / (size[a] + size[b])
        size[a] += size[b]
        group[group == b] = a
    return np.clip(np.round(centre[group] @ UNSEE), 0, 31).astype(int).reshape(-1, 4, 3)


def paint(tiles, pals):
    """The best palette and colour numbers for each tile (n, 64, 3)."""
    t = tiles.astype(np.float32) @ SEE
    e, idx = cost_of(t, pals.astype(np.float32) @ SEE)
    a = e.argmin(1)
    return a, np.stack(idx, 1)[np.arange(len(t)), a].astype(np.uint8), e[np.arange(len(t)), a]


def merge(a, idx, pals, count, limit=0.9):
    """Tiles of one palette that look nearly alike become one: the mean squared difference stays below `limit` (a step of
    one in green is about 1) and no pixel changes much. Returns the new colour numbers."""
    look = (pals.astype(np.float32) @ SEE)[a[:, None], idx]
    out = idx.copy()
    for k in range(len(pals)):
        own = np.flatnonzero(a == k)
        own = own[np.argsort(-count[own], kind="stable")]
        kept = np.zeros((len(own), 64, 3), np.float32)
        who = []
        for t in own:
            if who:
                d = ((kept[:len(who)] - look[t]) ** 2).sum(-1)
                m = d.mean(1) + 9 * (d.max(1) > 60 * limit)
                j = m.argmin()
                if m[j] < limit:
                    out[t] = idx[who[j]]
                    continue
            kept[len(who)] = look[t]
            who.append(t)
    return out


def reduce(tiles, count, front, limits, most):
    """The whole way for the different tiles (n, 64, 3) of a picture, which appear count times each: 8 palettes, the
    colour numbers of each tile, its palette, and which of `limits` was used to get at most `most` different tiles. Sprites behind the tiles marked in `front` still show through colour 0,
    so those tiles do without it, and it is the one that they miss least."""
    pals, _ = fit_palettes(tiles, count)
    pals = share_colours(pals)
    a, idx, _ = paint(tiles, pals)
    for k in range(len(pals)):
        used = np.bincount(idx[front & (a == k)].ravel(), minlength=4)
        first = used.argmin()
        if used[0] > used[first]:
            pals[k][[0, first]] = pals[k][[first, 0]]
            swap = np.arange(4)
            swap[[0, first]] = first, 0
            idx[a == k] = swap[idx[a == k]]
        c = pals[k].astype(np.float32) @ SEE
        other = 1 + ((c[1:] - c[0]) ** 2).sum(1).argmin()
        own = np.flatnonzero(front & (a == k))
        idx[own] = np.where(idx[own] == 0, other, idx[own])
    for limit in limits:
        out = idx.copy()
        for side in (front, ~front):
            out[side] = merge(a[side], idx[side], pals, count[side], limit)
        if len(np.unique(out, axis=0)) <= most:
            break
    return pals, out, a, limit
