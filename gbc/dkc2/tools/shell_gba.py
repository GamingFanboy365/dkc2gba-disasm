"""Pictures for the title, the maps and the shops, straight from the GBA ROM (Pillow images, GBA size).

room_picture(rom, room)       a room's background layers put together; the far layers repeat like on the GBA
title_picture(rom)            the title screen's bitmap (240 x 160), without the logo
sprite_frame(rom, bank, a, f) one frame of an animation bank with the bank's own palette: (image, origin)
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "..", "tools"))

from PIL import Image                                                    # noqa: E402

import anims                                                             # noqa: E402
import render_bg                                                         # noqa: E402
from common import load, u16                                             # noqa: E402
from decompress import Archive, decompress, static_huffman               # noqa: E402
from levels import find_table                                            # noqa: E402

SHA1 = "b0a4d59447c8d7c321bea4dc7253b0f581129ede"
TITLE_IMAGE = 0x080DDC54        # gTitleScreenImage
TITLE_PALETTE = 0x1BC           # the palette TitleScreen_Init loads


class Rom:
    def __init__(self, path):
        import hashlib
        self.d = load(path)
        if hashlib.sha1(self.d).hexdigest() != SHA1:
            raise SystemExit("%s is not Donkey Kong Country 2 (GBA, USA): expected SHA-1 %s" % (path, SHA1))
        self.ar = Archive(self.d)
        self.pals = render_bg.PaletteBank(self.d, self.ar)
        self.banks = {}


def room_layers(rom, room, palette=None):
    """[(priority, layer number, RGBA image)], nearest first, and the backdrop colour."""
    d = rom.d
    rec = find_table(d)[0] + 100 * room
    pal = rom.pals.bg_palette(palette if palette is not None else u16(d, rec + 8))
    out = []
    for n, off in enumerate(render_bg.BLOCKS):
        ids = [u16(d, rec + off + k) for k in (0, 2, 4)]
        if 0xFFFF not in ids:
            out.append((d[rec + off + 8], n, render_bg.render_layer(rom.ar, ids, pal)[0]))
    return sorted(out, key=lambda x: x[:2]), pal[0]


def room_picture(rom, room, skip=(), size=None, shift={}):
    """The room as one picture. Layers narrower than the room repeat to the right. skip: layer numbers to leave out;
    shift: {layer: (x, y)} moves one."""
    layers, back = room_layers(rom, room)
    layers = [x for x in layers if x[1] not in skip]
    w, h = size or (max(x[2].width for x in layers), max(x[2].height for x in layers))
    img = Image.new("RGBA", (w, h), back + (255,))
    for _, n, im in reversed(layers):
        x0, y0 = shift.get(n, (0, 0))
        far = im.width < w and im.width >= 240
        for x in range(x0, w if far else x0 + 1, im.width // 256 * 256 or im.width):
            img.alpha_composite(im, (x, y0)) if x >= 0 else img.alpha_composite(im.crop((-x, 0, im.width, im.height)), (0, y0))
    return img.convert("RGB")


def title_picture(rom):
    d = rom.d
    off = TITLE_IMAGE - 0x08000000
    raw = decompress(d, off)
    pal = rom.pals.bg_palette(TITLE_PALETTE)
    im = Image.new("RGB", (240, 160))
    im.putdata([pal[c] for c in raw[:240 * 160]])
    return im


def sprite_frame(rom, bank, anim=0, frame=0, palette=None):
    if bank not in rom.banks:
        raw = decompress(rom.d, rom.ar.types[1][bank])
        rom.banks[bank] = (u16(raw, 0), anims.parse_bank(raw))
    pid, an = rom.banks[bank]
    pal = anims.palette(rom.d, rom.ar, pid if palette is None else palette)
    return anims.frame_image(an[anim][frame], pal)


# The red and yellow menu font: 8 x 32 cells, four tiles one below the other (third font of GetFont's table is wider)
MENU_FONT_TILES, MENU_FONT_WIDTHS = 1, 0x087F977C       # archive type 4 entry; a table of {tile, accent, width, 0}
YELLOW, RED, DARK_RED = (247, 247, 60), (247, 60, 50), (180, 0, 0)


def menu_glyph(rom, ch):
    """Rows of colour numbers, 8 x 32 (0 clear, 1 yellow, 2 red, 3 dark red), and the width."""
    raw = rom.ar.load(4, MENU_FONT_TILES)
    e = MENU_FONT_WIDTHS - 0x08000000 + 4 * (ord(ch) - 32)
    n, w = rom.d[e], rom.d[e + 2]
    if ch == " ":
        return [[0] * 8 for _ in range(32)], w
    px = [[raw[4 + n * 128 + y * 4 + x // 2] >> 4 * (x & 1) & 15 for x in range(8)] for y in range(32)]
    return [[0 if v == 0 else 1 if v < 7 else 2 if v >= 10 else 3 for v in row] for row in px], w


def draw_menu_text(rom, img, x, y, text, spacing=0):
    """Draw onto a picture; y is the top of the capitals. x None: centred."""
    if x is None:
        x = (img.width - sum(menu_glyph(rom, c)[1] + spacing for c in text)) // 2
    px = img.load()
    for c in text:
        g, w = menu_glyph(rom, c)
        for j, row in enumerate(g[7:]):
            for i, v in enumerate(row):
                if v and 0 <= x + i < img.width and 0 <= y + j < img.height:
                    px[x + i, y + j] = (YELLOW, RED, DARK_RED)[v - 1]
        x += w + spacing
    return x
