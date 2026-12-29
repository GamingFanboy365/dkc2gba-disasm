"""Pictures to Game Boy Color backgrounds: palettes, tile map and tiles (needs Pillow and numpy).

fit(img, ...)      8 palettes of 4 colours for the whole picture
fit_rows(img, ...) 4 palettes for every row of tiles. The even rows use palettes 0-3 and the odd ones 4-7, so an
                   interrupt can load the next row's four while the current row is shown (dkc2/shell_title.asm)

How the palettes are found: every 8x8 tile starts in a group of tiles with similar colours; then in turns each group
gets the four colours that fit its pixels best (k-means) and each tile moves to the group whose colours fit it best.
Afterwards the picture is drawn with those colours, with as much error diffusion as asked for.
"""
import numpy as np
from PIL import Image

WEIGHT = np.array([0.55, 0.75, 0.40])       # how much the eye notices a difference in red, green and blue


def prepare(img, size, gamma=1.0, saturation=1.0, contrast=1.0):
    """Scale to `size` and make up for the pale colours the GBA version uses for its dark screen."""
    from PIL import ImageEnhance
    img = img.convert("RGB")
    if img.size != size:
        a = np.asarray(img, float) / 255
        # average in linear light, so thin bright lines keep their brightness
        ch = [Image.fromarray(((a[..., k] ** 2.0)).astype("float32")).resize(size, Image.LANCZOS) for k in range(3)]
        a = np.clip(np.stack([np.asarray(c) for c in ch], -1), 0, 1) ** 0.5
        img = Image.fromarray((a * 255 + 0.5).astype("uint8"))
    if gamma != 1.0:
        img = img.point([int(255 * (i / 255) ** gamma + 0.5) for i in range(256)] * 3)
    if saturation != 1.0:
        img = ImageEnhance.Color(img).enhance(saturation)
    if contrast != 1.0:
        img = ImageEnhance.Contrast(img).enhance(contrast)
    return img


def _tiles(a):
    h, w = a.shape[:2]
    return a.reshape(h // 8, 8, w // 8, 8, 3).swapaxes(1, 2).reshape(-1, 64, 3)


def _dist(px, col):
    return (((px[:, None] - col[None]) * WEIGHT) ** 2).sum(-1)


def _kmeans(px, k, rng, start=None, steps=12):
    if start is None:
        start = [px[rng.integers(len(px))]]
        for _ in range(k - 1):
            d = _dist(px, np.array(start)).min(1)
            start.append(px[rng.choice(len(px), p=d / d.sum())] if d.sum() > 0 else px[0])
    c = np.array(start, float)
    for _ in range(steps):
        n = _dist(px, c).argmin(1)
        for i in range(k):
            m = px[n == i]
            if len(m):
                c[i] = m.mean(0)
    return c


def _error(px, c):
    return _dist(px, c).min(1).sum()


def _fit_group(t, npal, rng, tries, rounds=10, weight=None):
    """t: tiles (n, 64, 3), 0..31; weight: how much each tile counts (whole numbers). Returns palettes (npal, 4, 3) and the palette of each tile."""
    n = len(t)
    weight = np.ones(n, int) if weight is None else np.asarray(weight, int)
    best = None
    mean = np.concatenate([t.mean(1), t.std(1)], 1)
    for _ in range(tries):
        # start: tiles grouped by mean colour and spread
        c = mean[rng.choice(n, min(npal, n), replace=False)]
        while len(c) < npal:
            c = np.concatenate([c, c[:1]])
        for _ in range(8):
            g = ((mean[:, None] - c[None]) ** 2).sum(-1).argmin(1)
            for p in range(npal):
                if (g == p).any():
                    c[p] = mean[g == p].mean(0)
        pal = np.zeros((npal, 4, 3))
        for r in range(rounds):
            for p in range(npal):
                px = np.repeat(t[g == p], weight[g == p], 0).reshape(-1, 3)
                if len(px) == 0:                    # an unused palette takes over the tile that fits worst
                    err = np.array([_error(t[i], pal[g[i]]) for i in range(n)])
                    i = err.argmax()
                    g[i] = p
                    px = t[i]
                if len(px) > 6000:
                    px = px[rng.choice(len(px), 6000, replace=False)]
                pal[p] = _kmeans(px, 4, rng, None if r == 0 else pal[p], 6)
            e = np.stack([_dist(t.reshape(-1, 3), pal[p]).min(1).reshape(n, 64).sum(1) for p in range(npal)], 1)
            new = e.argmin(1)
            if (new == g).all() and r:
                break
            g = new
        err = (e.min(1) * weight).sum()
        if best is None or err < best[0]:
            best = err, pal.copy(), g.copy()
    return best[1], best[2]


def _draw(a, pal, which, dither):
    """Colour numbers of every pixel; a is 0..31, which: palette by tile (rows, columns); dither may be an array."""
    h, w = a.shape[:2]
    dither = np.broadcast_to(dither, (h, w))
    out = np.zeros((h, w), int)
    work = a.astype(float).copy()
    q = np.round(pal)
    for y in range(h):
        for x in (range(w) if y % 2 == 0 else range(w - 1, -1, -1)):
            c = q[which[y // 8, x // 8]]
            v = np.clip(work[y, x], 0, 31)
            i = int((((c - v) * WEIGHT) ** 2).sum(1).argmin())
            out[y, x] = i
            if dither[y, x]:
                e = (v - c[i]) * dither[y, x]
                s = 1 if y % 2 == 0 else -1
                for dx, dy, f in ((s, 0, 7 / 16), (-s, 1, 3 / 16), (0, 1, 5 / 16), (s, 1, 1 / 16)):
                    if 0 <= x + dx < w and y + dy < h:
                        work[y + dy, x + dx] += e * f
    return out


def _pack(num):
    """(rows, columns) tile numbers' pixels to 2bpp tiles."""
    h, w = num.shape
    t = num.reshape(h // 8, 8, w // 8, 8).swapaxes(1, 2).reshape(-1, 8, 8)
    bits = 1 << np.arange(7, -1, -1)
    lo = ((t & 1) * bits).sum(2)
    hi = ((t >> 1) * bits).sum(2)
    return [bytes(np.stack([lo[i], hi[i]], 1).astype("uint8").reshape(-1)) for i in range(len(t))]


def _flip(t, x, y):
    rows = [t[i:i + 2] for i in range(0, 16, 2)]
    if y:
        rows = rows[::-1]
    b = b"".join(rows)
    return bytes(int("{:08b}".format(v)[::-1], 2) for v in b) if x else b


class Screen:
    """pal: (n, 4, 3) in 0..31; tiles: list of 16-byte tiles; map: (tile, attribute) by row and column."""

    def __init__(self, pal, packed, which, shape, max_tiles):
        self.pal, self.shape = np.clip(np.round(pal), 0, 31).astype(int), shape
        self.tiles, seen, self.map = [], {}, []
        for i, t in enumerate(packed):
            for fx, fy in ((0, 0), (1, 0), (0, 1), (1, 1)):
                f = _flip(t, fx, fy)
                if f in seen:
                    k, at = seen[f], fx << 5 | fy << 6
                    break
            else:
                k, at = len(self.tiles), 0
                seen[t] = k
                self.tiles.append(t)
            self.map.append((k, at | int(which.flat[i])))
        if len(self.tiles) > max_tiles:
            raise SystemExit("picture needs %d tiles, only %d fit" % (len(self.tiles), max_tiles))

    def palette_bytes(self):
        return b"".join(int(r | g << 5 | b << 10).to_bytes(2, "little") for r, g, b in self.pal.reshape(-1, 3))

    def tile_bytes(self):
        return b"".join(self.tiles)

    def image(self, pal_of_row=None):
        rows, cols = self.shape
        im = Image.new("RGB", (cols * 8, rows * 8))
        px = im.load()
        for n, (k, at) in enumerate(self.map):
            y, x = divmod(n, cols)
            p = (at & 7) if pal_of_row is None else pal_of_row(y, at & 7)
            t = _flip(self.tiles[k], at >> 5 & 1, at >> 6 & 1)
            for j in range(8):
                for i in range(8):
                    c = (t[2 * j] >> (7 - i) & 1) | (t[2 * j + 1] >> (7 - i) & 1) << 1
                    px[x * 8 + i, y * 8 + j] = tuple(int(v) * 255 // 31 for v in self.pal[p][c])
        return im


def fit(img, dither=0.5, tries=6, seed=1, max_tiles=512, npal=8, weight=None):
    rng = np.random.default_rng(seed)
    a = np.asarray(img.convert("RGB"), float) * 31 / 255
    t = _tiles(a)
    shape = a.shape[0] // 8, a.shape[1] // 8
    pal, g = _fit_group(t, npal, rng, tries, weight=weight if weight is None else np.asarray(weight).reshape(-1))
    which = g.reshape(shape)
    return Screen(pal, _pack(_draw(a, pal, which, dither)), which, shape, max_tiles)


def fit_rows(img, dither=0.5, tries=8, seed=1, max_tiles=512, weight=None):
    """weight: (rows, columns) of whole numbers, higher where the colours matter more.
    Palette p of row y is pal[4 * y + p]; its number in the map is p, plus 4 in odd rows."""
    rng = np.random.default_rng(seed)
    a = np.asarray(img.convert("RGB"), float) * 31 / 255
    rows, cols = a.shape[0] // 8, a.shape[1] // 8
    t = _tiles(a).reshape(rows, cols, 64, 3)
    pals, which = [], np.zeros((rows, cols), int)
    for y in range(rows):
        p, g = _fit_group(t[y], 4, rng, tries, weight=None if weight is None else weight[y])
        pals.append(p)
        which[y] = g + 4 * y
    pal = np.concatenate(pals)
    s = Screen(pal, _pack(_draw(a, pal, which, dither)), which * 0 + which % 4 + 4 * (np.arange(rows)[:, None] % 2),
               (rows, cols), max_tiles)
    return s
