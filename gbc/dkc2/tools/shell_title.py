"""Title screen: DKC2's title picture with its logo, 160 x 144, four palettes for every row of tiles.

Writes title.map (360 attributes, 360 tile numbers), title.tiles, title.fade (the rows' palettes in 8 steps from dark
to full, 576 bytes each), title_obj.tiles, title_obj.pal and title_obj.inc ("PRESS START").
"""
import numpy as np
from PIL import Image, ImageFilter

import shell_gba
import shell_screen as sc

LOGO_COUNTRY, LOGO_DK2, PRESS_START = 163, 164, 169     # animation banks TitleScreen_Init loads
SCALE = 0.9                                             # 240 x 160 becomes 216 x 144; 160 of the 216 are shown
LOGO_AT = (100, 40)                                     # both halves of the logo hang on this point (GBA: 180, 44)
FADE_STEPS = 8


def picture(rom):
    """The picture, and how much each tile counts for the palettes (the logo's more)."""
    img = shell_gba.title_picture(rom)
    w = round(160 / SCALE)
    img = sc.prepare(img.crop((0, 0, w, 160)), (160, 144), gamma=1.35, saturation=1.25)
    logo = Image.new("RGBA", img.size)
    for bank in (LOGO_COUNTRY, LOGO_DK2):
        im, (ox, oy) = shell_gba.sprite_frame(rom, bank)
        im = im.resize((round(im.width * SCALE), round(im.height * SCALE)), Image.LANCZOS)
        logo.alpha_composite(im, (round(LOGO_AT[0] - ox * SCALE), round(LOGO_AT[1] - oy * SCALE)))
    solid = logo.getchannel("A").point(lambda v: 255 if v >= 110 else 0)
    img.paste((16, 0, 0), (0, 0), solid.filter(ImageFilter.MaxFilter(3)))       # a thin dark edge
    img.paste(logo.convert("RGB"), (0, 0), solid)
    cover = np.asarray(solid, float).reshape(18, 8, 20, 8).mean((1, 3)) / 255
    return img, np.where(cover > 0.15, 3, 1)


def screen_map(s):
    return bytes(at | (k >> 8) << 3 for k, at in s.map) + bytes(k & 255 for k, _ in s.map)


def press_start(rom):
    """The words side by side as 8x16 sprites with one palette."""
    words = [shell_gba.sprite_frame(rom, PRESS_START, a)[0] for a in (0, 1)]
    w = (words[0].width + words[1].width + 7) // 8 * 8 + 8
    im = Image.new("RGBA", (w, 16))
    im.alpha_composite(words[0], (0, 0))
    im.alpha_composite(words[1], (words[0].width + 6, 0))
    return obj_tiles(im)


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


def build(rom, out):
    img, weight = picture(rom)
    s = sc.fit_rows(img, dither=0.4, max_tiles=384, weight=weight)
    out("title.map", screen_map(s))
    out("title.tiles", s.tile_bytes())
    fade = b""
    for k in range(1, FADE_STEPS + 1):
        fade += b"".join(rgb555(c * k // FADE_STEPS) for c in s.pal.reshape(-1, 3))
    out("title.fade", fade)
    tiles, col = press_start(rom)
    out("title_obj.tiles", tiles)
    out("title_obj.pal", bytes(2) + b"".join(map(rgb555, col)))
    return img, s.image(lambda y, p: 4 * y + p % 4)
