"""Title screen: DKC2's title picture with its logo, 160 x 144, four palettes for every row of tiles.

Writes title.map (360 attributes, 360 tile numbers), title.tiles, title.fade (the rows' palettes in 8 steps from dark
to full, 576 bytes each), and title_obj.tiles and title_obj.pal: the turning letters of the first game's title.
"""
import numpy as np
from PIL import Image, ImageFilter

import shell_gba
import shell_screen as sc

LOGO_COUNTRY, LOGO_DK2 = 163, 164                       # animation banks TitleScreen_Init loads
SCALE = 0.9                                             # 240 x 160 becomes 216 x 144; 160 of the 216 are shown
LOGO_AT = (104, 44)                                     # both halves of the logo, at full size, hang here (GBA: 180, 44)
FADE_STEPS = 8
LETTERS = (0x28, 0x4200, 0x40), (0x28, 0x4300, 0x40), (0x28, 0x45C0, 0x140), (0x07, 0x6000, 0xC0)   # DKC1: bank, address, size


def picture(rom):
    """The picture, how much each tile counts for the palettes (the logo's more), and how much to dither each pixel
    (the logo not at all)."""
    img = shell_gba.title_picture(rom)
    w = round(160 / SCALE)
    img = sc.prepare(img.crop((0, 0, w, 160)), (160, 144), gamma=1.35, saturation=1.25)
    logo = Image.new("RGBA", img.size)
    for bank in (LOGO_COUNTRY, LOGO_DK2):
        im, (ox, oy) = shell_gba.sprite_frame(rom, bank)
        logo.alpha_composite(im, (LOGO_AT[0] - ox, LOGO_AT[1] - oy))
    # the thin pink seams between the letters of COUNTRY get lost among four colours: dark instead
    a = np.asarray(logo).astype(int)
    seam = (a[..., 3] >= 128) & (a[..., 0] - a[..., 1] > 25) & (a[..., 2] > 55) & (np.arange(144)[:, None] > 30)
    a[seam, :3] = 24, 4, 8
    logo = Image.fromarray(a.astype("uint8"))
    solid = logo.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
    img.paste((16, 0, 0), (0, 0), solid.filter(ImageFilter.MaxFilter(3)))       # a thin dark edge
    img.paste(logo.convert("RGB"), (0, 0), solid)
    cover = np.asarray(solid, float).reshape(18, 8, 20, 8).mean((1, 3)) / 255
    return img, np.where(cover > 0.15, 4, 1), np.where(np.asarray(solid) > 0, 0, 0.4)


def screen_map(s):
    return bytes(at | (k >> 8) << 3 for k, at in s.map) + bytes(k & 255 for k, _ in s.map)


def obj_tiles(im, colours=None, seed=1):
    """An RGBA picture, 16 lines high, to 8x16 sprite tiles and the three colours (0..31) they use."""
    a = np.asarray(im.convert("RGBA"), float)
    solid = a[..., 3] >= 128
    rgb = a[..., :3] * 31 / 255
    if colours is None:
        colours = sc._kmeans(rgb[solid], 3, np.random.default_rng(seed), None, 20)
        colours = colours[np.argsort(-colours.sum(1))]
    num = np.where(solid, sc._dist(rgb.reshape(-1, 3), np.round(colours)).argmin(1).reshape(solid.shape) + 1, 0)
    out = b""
    for x in range(0, num.shape[1], 8):
        out += b"".join(sc._pack(num[:, x:x + 8]))
    return out, np.round(colours).astype(int)


def rgb555(c):
    return int(int(c[0]) | int(c[1]) << 5 | int(c[2]) << 10).to_bytes(2, "little")


def build(rom, base, out):
    img, weight, dither = picture(rom)
    s = sc.fit_rows(img, dither=dither, max_tiles=384, weight=weight)
    out("title.map", screen_map(s))
    out("title.tiles", s.tile_bytes())
    fade = b""
    for k in range(1, FADE_STEPS + 1):
        fade += b"".join(rgb555(c * k // FADE_STEPS) for c in s.pal.reshape(-1, 3))
    out("title.fade", fade)
    # A, E, P, R, S, T, then three stages of turning, as Title_Init loads them
    out("title_obj.tiles", b"".join(base.at(*p) for p in LETTERS))
    out("title_obj.pal", base.at(0x07, 0x43FE, 16))                                 # TitleObjPalettes: plain, shining
    return img, s.image(lambda y, p: 4 * y + p % 4)
