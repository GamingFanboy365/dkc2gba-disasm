"""World maps in few colours: `snap` paints a picture anew with the ramps of a few materials, `fit` finds palettes for it."""
import itertools

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import shell_screen as sc

# material: four colours, light to dark. All share a black or a dark brown, so that tiles between two materials work out.
WALL = (192, 152, 108), (144, 104, 72), (96, 68, 50), (48, 34, 30)
ROCK = (216, 176, 120), (160, 112, 72), (104, 68, 48), (48, 34, 30)
LAVA = (255, 240, 96), (255, 168, 32), (240, 88, 16), (168, 32, 16)
WOOD = (240, 176, 80), (192, 104, 40), (120, 56, 24), (48, 24, 16)
MARSH = (152, 232, 72), (88, 192, 48), (48, 136, 40), (24, 72, 32)
TREES = (168, 144, 88), (112, 92, 52), (64, 52, 32), (24, 20, 16)
ROOF = (232, 236, 248), (152, 160, 192), (88, 96, 136), (48, 24, 16)
NOTHING = 255, 0, 255                   # what render_bg leaves where a room has no picture


def _lab(a):
    """CIE Lab of colours 0..255 in the last axis."""
    a = (a / 255.0) ** 2.2
    x = a @ np.array([[.4124, .3576, .1805], [.2126, .7152, .0722], [.0193, .1192, .9505]]).T / (.9505, 1, 1.089)
    f = np.where(x > .008856, np.cbrt(x), 7.787 * x + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def snap(img, size, gamma, areas):
    """Scale without grain and with clear edges; then every point takes the nearest colour of its area's materials.
    areas: [(materials, corners in the small picture)], the first without corners; later ones win."""
    a = np.array(img.convert("RGB"))
    empty = (a == NOTHING).all(2)
    a[empty] = TREES[3]
    half = len(a) // 2                                          # below, ground instead of the dark
    a[half:][empty[half:]] = MARSH[2]
    small = sc.prepare(Image.fromarray(a).filter(ImageFilter.MedianFilter(3)), size, gamma=gamma)
    lab = _lab(np.asarray(small.filter(ImageFilter.UnsharpMask(1.2, 90, 2)), float))
    where = Image.new("L", size)
    for n, (_, corners) in enumerate(areas):
        if corners:
            ImageDraw.Draw(where).polygon(corners, fill=n)
    where, out = np.asarray(where), np.zeros(lab.shape, np.uint8)
    for n, (materials, _) in enumerate(areas):
        colours = np.array([c for m in materials for c in m])
        apart = (((lab[:, :, None] - _lab(colours.astype(float))) * (.7, 1, 1)) ** 2).sum(-1)    # hue before brightness
        out[where == n] = colours[apart.argmin(-1)][where == n]
    return Image.fromarray(out)


def fit(img, weight=None):
    """The best eight sets of four of the picture's own colours, so that nothing is mixed: one set after the other, then
    each once more against the other seven until nothing gets better. weight: how much each tile counts, by row and column."""
    a = np.asarray(img, int)
    colours, index = np.unique(a.reshape(-1, 3), axis=0, return_inverse=True)
    height, width = a.shape[0] // 8, a.shape[1] // 8
    tiles = index.reshape(height, 8, width, 8).transpose(0, 2, 1, 3).reshape(-1, 64)
    count = np.stack([(tiles == c).sum(1) for c in range(len(colours))], 1)
    apart = ((colours[:, None] - colours[None]) ** 2).sum(-1)
    sets = np.array(list(itertools.combinations(range(len(colours)), 4)))
    error = count @ apart[:, sets].min(2)                       # tile, set
    if weight is not None:
        error = error * weight.reshape(-1, 1)
    chosen, best = [], np.full(len(tiles), 1 << 40)
    for _ in range(8):
        chosen.append(np.minimum(best[:, None], error).sum(0).argmin())
        best = np.minimum(best, error[:, chosen[-1]])
    last = None
    while last != chosen:
        last = list(chosen)
        for k in range(8):
            rest = error[:, chosen[:k] + chosen[k + 1:]].min(1)
            chosen[k] = np.minimum(rest[:, None], error).sum(0).argmin()
    which = error[:, chosen].argmin(1).reshape(height, width)
    pal = colours[sets[chosen]] * 31 / 255
    order = pal.sum(2).argsort(1)[:, ::-1]
    pal = np.take_along_axis(pal, order[..., None], 1).round()
    return sc.Screen(pal, sc._pack(sc._draw(a * 31 / 255, pal, which, 0)), which, (height, width), 512)
