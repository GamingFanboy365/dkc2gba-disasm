"""File menu and options: DKC2's treasure map with the words drawn on it, and the sprites for what changes.

Writes menu.pal/.map/.tiles, options.pal/.map/.tiles, menu_obj.tiles (cursor, then the letters of MENU_CHARS as 8x16
sprites) and menu_obj.pal.
"""
import numpy as np
from PIL import Image

import shell_gba
import shell_screen as sc
from shell_title import obj_tiles, rgb555, screen_map

PAPER_ROOM = 204                    # "Save Select"
HEAD = 174                          # Diddy's head from the world map
CHARS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ:%?!."


def paper(rom):
    img = shell_gba.room_picture(rom, PAPER_ROOM).crop((0, 0, 240, 160))
    return sc.prepare(img, (160, 144), gamma=1.2, saturation=1.1)


def files_picture(rom):
    img = paper(rom)
    text = lambda *a, **k: shell_gba.draw_menu_text(rom, img, *a, **k)
    text(None, 10, "SELECT SAVE SLOT", spacing=-1)
    for i in range(3):
        text(26, 29 + 18 * i, str(i + 1))
    text(30, 102, "Erase")          # two rows: the three words don't fit side by side with room for the cursor
    text(102, 102, "Copy")
    text(None, 121, "Options")
    return img


def options_picture(rom):
    img = paper(rom)
    text = lambda *a, **k: shell_gba.draw_menu_text(rom, img, *a, **k)
    text(None, 12, "OPTIONS")
    for i, s in enumerate(("Sounds", "Music Test")):
        text(28, 40 + 20 * i, s, spacing=-1)
    return img


def text_weight(img, plain):
    a, b = (np.asarray(i, int) for i in (img, plain))
    changed = (a != b).any(-1).reshape(18, 8, 20, 8).any((1, 3))
    return np.where(changed, 3, 1)


def screen(name, img, weight, out, dither=0.35):
    s = sc.fit(img, dither=dither, max_tiles=384, weight=weight)
    out(name + ".pal", s.palette_bytes())
    out(name + ".map", screen_map(s))
    out(name + ".tiles", s.tile_bytes())
    return img, s.image()


def build(rom, out):
    made = {}
    plain = paper(rom)
    for name, img in (("menu", files_picture(rom)), ("options", options_picture(rom))):
        made[name] = screen(name, img, text_weight(img, plain), out)
    head, _ = shell_gba.sprite_frame(rom, HEAD)
    cell = Image.new("RGBA", (16, 16))
    head.thumbnail((16, 16), Image.LANCZOS)
    cell.alpha_composite(head, ((16 - head.width) // 2, 16 - head.height))
    tiles, colours = obj_tiles(cell)
    for c in CHARS:
        g = np.array(shell_gba.menu_glyph(rom, c)[0][7:23])
        tiles += b"".join(sc._pack(g))
    out("menu_obj.tiles", tiles)
    rgb = [[v * 31 // 255 for v in c] for c in (shell_gba.YELLOW, shell_gba.RED, shell_gba.DARK_RED)]
    out("menu_obj.pal", bytes(2) + b"".join(map(rgb555, colours)) + bytes(2) + b"".join(map(rgb555, rgb)))
    return made
