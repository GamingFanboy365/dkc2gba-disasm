"""The pictures before a bonus room: a treasure map with the Kongs and what is to be got (GBA backgrounds 143-145).

The GBA's layers are put together anew for 160 x 144, with less in them: the map narrower and without its drawings, the
Kongs a little smaller, and none of the coins, Kremlings or stars in the corners. Writes splashN.map, .pal (the rows' palettes at full brightness) and .tiles, and
splash_obj.tiles, splash_obj.pal and splash_obj.inc: the letters, and the coin and the star that fall.
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import shell_gba
import shell_screen as sc
import shell_title

ROOMS = 143, 144, 145
KONGS = 0.85                                            # their size
PLAIN = 0.75                                            # of the paper: how much of its stains is taken away
LINES = ("FIND THE", "KREMKOIN!"), ("DESTROY", "THEM ALL!"), ("COLLECT", "THE STARS!")
LINE_Y = 102, 121                                       # top of the letters, which move two pixels up and down
COIN, STAR = (294, 3), (296, 0)                         # animation banks and scripts
MAX_TILES = 380


def shrink(im, scale):
    """An RGBA picture made smaller, with hard edges."""
    a = np.asarray(im, float)
    a = np.dstack([a[..., :3] * a[..., 3:] / 255, a[..., 3]])
    size = round(im.width * scale), round(im.height * scale)
    a = np.dstack([np.asarray(Image.fromarray(a[..., k].astype("float32")).resize(size, Image.LANCZOS)) for k in range(4)])
    solid = a[..., 3] >= 128
    rgb = np.clip(a[..., :3] * 255 / np.maximum(a[..., 3:], 1), 0, 255)
    return Image.fromarray(np.dstack([rgb, solid * 255]).astype("uint8"))


def paste(img, cover, im, at):
    """With a thin dark edge, like the Kongs' own"""
    mask = Image.new("L", img.size)
    mask.paste(im.getchannel("A"), at)
    img.paste((24, 4, 0), (0, 0), mask.filter(ImageFilter.MaxFilter(3)))
    img.paste(im, at, im)
    cover.paste(255, (0, 0), mask)


def paper(layer):
    """The map without its drawings, which would only be noise at this size: its torn edge, and plain paper inside."""
    img = layer.crop((0, 0, 240, 160)).convert("RGB").resize((160, 144), Image.LANCZOS)
    a = np.asarray(img, float)
    dark = Image.new("L", (162, 146), 255)
    dark.paste(Image.fromarray(np.where(a.mean(2) > 60, 0, 255).astype("uint8")), (1, 1))
    ImageDraw.floodfill(dark, (0, 0), 128)                  # what is dark and reaches the edge is not paper
    inside = np.asarray(dark.crop((1, 1, 161, 145))) != 128
    colour = np.median(a[inside], 0)
    inside = Image.fromarray((inside * 255).astype("uint8")).filter(ImageFilter.MinFilter(5))
    inside = np.asarray(inside.filter(ImageFilter.GaussianBlur(1.5)), float)[..., None] / 255
    soft = np.asarray(img.filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.GaussianBlur(2)), float)
    a = a * (1 - inside) + (colour * PLAIN + soft * (1 - PLAIN)) * inside
    return Image.fromarray(a.clip(0, 255).astype("uint8"))


def picture(rom, n):
    layers = {k: im.convert("RGBA") for _, k, im in shell_gba.room_layers(rom, ROOMS[n])[0]}
    img = paper(layers[0])
    cover = Image.new("L", img.size)
    kongs = shrink(layers[3].crop(layers[3].getbbox()), KONGS)
    paste(img, cover, kongs, ((160 - kongs.width) // 2, 52 - kongs.height // 2))
    cover = np.asarray(cover, float).reshape(18, 8, 20, 8).mean((1, 3)) / 255
    return sc.prepare(img, img.size, gamma=1.25, saturation=1.2), np.where(cover > 0.2, 4, 1)


def letter(rom, ch):
    rows, _ = shell_gba.menu_glyph(rom, ch)
    return b"".join(sc._pack(np.array(rows[7:23])))


def turning(rom, bank, script, width):
    """Eight pictures of `width` x 16 pixels, one after the other"""
    shell_gba.sprite_frame(rom, bank)
    frames = [shell_gba.sprite_frame(rom, bank, script, k)[0] for k in range(8)]
    frames = [f.crop(f.getbbox()) for f in frames]
    scale = min(1, 16 / max(f.height for f in frames), width / max(f.width for f in frames))
    out = Image.new("RGBA", (8 * width, 16))
    for k, f in enumerate(frames):
        f = shrink(f, scale)
        out.paste(f, (k * width + (width - f.width) // 2, (16 - f.height) // 2))
    return out


def build(rom, out):
    made = {}
    for n in range(3):
        img, weight = picture(rom, n)
        s = sc.fit_rows(img, dither=0, max_tiles=MAX_TILES, weight=weight)
        out("splash%d.map" % n, shell_title.screen_map(s))
        out("splash%d.tiles" % n, s.tile_bytes())
        out("splash%d.pal" % n, s.palette_bytes())
        made["splash%d" % n] = img, s.image(lambda y, p: 4 * y + p % 4)
    tiles, inc = b"", []
    known = {}
    for n, lines in enumerate(LINES):
        places = []
        for y, line in zip(LINE_Y, lines):
            widths = [shell_gba.menu_glyph(rom, c)[1] for c in line]
            x = 80 - sum(widths) // 2
            for c, w in zip(line, widths):
                if c != " ":
                    if c not in known:
                        known[c] = len(tiles) // 16
                        tiles += letter(rom, c)
                    places.append((y + 16, x + 8, known[c]))
                x += w
        inc.append("SplashLetters%d:\n\tdb %d ; letters: y, x, tile" % (n, len(places)))
        inc += ["\tdb %d, %d, %d" % p for p in places]
    data, colours = shell_title.obj_tiles(turning(rom, *COIN, 16))
    inc.append("DEF SPLASH_COIN_TILE EQU %d" % (len(tiles) // 16))
    tiles += data
    star, _ = shell_title.obj_tiles(turning(rom, *STAR, 8), colours)
    inc.append("DEF SPLASH_STAR_TILE EQU %d" % (len(tiles) // 16))
    tiles += star
    assert len(tiles) <= 256 * 16
    pal = [(0, 0, 0)] + [tuple(v * 31 // 255 for v in c) for c in (shell_gba.YELLOW, shell_gba.RED, shell_gba.DARK_RED)]
    pal += [(0, 0, 0)] + [tuple(c) for c in colours]
    out("splash_obj.tiles", tiles)
    out("splash_obj.pal", b"".join(shell_title.rgb555(c) for c in pal))
    out("splash_obj.inc", "\n".join(inc) + "\n")
    return made
