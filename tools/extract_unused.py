#!/usr/bin/env python3
"""Graphics that no code, room or actor in the game uses (docs/unused.md), as PNG.

  replay_logo.png, faint_dust.png   the two sprite banks without any reference, every frame
  leftover_room_a.png, _b.png       Japanese ROM only: the two test rooms whose data no room record points at
"""
import os

from PIL import Image

from anims import frame_image, palette, parse_bank
from common import load, u16
from decompress import Archive, decompress

KIND = "unused"

BANKS = {"replay_logo": {"us": 339, "eu": 325, "jp": 328}, "faint_dust": {"us": 374, "eu": 360, "jp": 363}}
# name: (metatiles, tiles, tile map), palette
ROOMS = {"jp": {"leftover_room_a": ((9, 18, 268), 343), "leftover_room_b": ((26, 22, 269), 344)}}


def sheet(d, ar, index):
    raw = decompress(d, ar.types[1][index])
    pal = palette(d, ar, u16(raw, 0))
    rows = [[frame_image(f, pal) for f in a] for a in parse_bank(raw)]
    cells = [c for r in rows for c in r]
    left, top = max(o[0] for _, o in cells), max(o[1] for _, o in cells)
    w, h = max(left + im.width - o[0] for im, o in cells), max(top + im.height - o[1] for im, o in cells)
    out = Image.new("RGBA", (w * max(map(len, rows)), h * len(rows)), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, (im, o) in enumerate(r):
            out.paste(im, (x * w + left - o[0], y * h + top - o[1]))
    return out


def extract(ver, outdir, log):
    from render_bg import PaletteBank, render_layer
    d = load(ver)
    ar = Archive(d)
    os.makedirs(outdir, exist_ok=True)
    for name, index in BANKS.items():
        sheet(d, ar, index[ver]).save(os.path.join(outdir, name + ".png"))
    rooms = ROOMS.get(ver, {})
    for name, (layer, pal) in rooms.items():
        render_layer(ar, layer, PaletteBank(d, ar).bg_palette(pal))[0].save(os.path.join(outdir, name + ".png"))
    return {"sprite_banks": len(BANKS), "rooms": len(rooms)}
