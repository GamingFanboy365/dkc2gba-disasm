#!/usr/bin/env python3
"""All sprite banks as PNG sheets (one row per animation, one cell per frame, transparent background).

  sheets/bank_NNN_<name>.png           every frame of the bank in its default palette, aligned on the sprite origin
  animations/bank_NNN_<name>/NN.gif    each animation with two or more frames, looping
  index.json       bank -> palette, frame counts, cell size, origin, actor classes that use the bank

<name> comes from the first identified actor class that uses the bank; banks without one have only the number.
The banks do not store frame times (the actor code does), so the GIFs all run at 70 ms a frame.

Banks 50-77 are tile reservations without graphics and get no file.
"""
import json
import multiprocessing
import os
import re

from PIL import Image

from actor_names import CLASSES
from actors import CLASS_REC, class_table
from anims import frame_image, palette, parse_bank
from common import load, u16, u32
from decompress import Archive, decompress

KIND = "sprites"
FRAME_MS = 70


def bank_names(d):
    """{bank: name} from the identified actor classes."""
    ct, nc = class_table(d)
    names = {}
    for c in range(nc):
        name = CLASSES.get(c)
        if name:
            names.setdefault(u32(d, ct + c * CLASS_REC + 4), re.sub(r"\d+$", "", name))
    names.update({0: "Kongs"} if names.get(0) == "PlayerKong" else {})
    return names


def save_gif(frames, path):
    """Transparent looping GIF: palette index 0 is the background."""
    out = []
    for im in frames:
        p = im.convert("RGB").quantize(255, dither=Image.Dither.NONE)
        table = [0, 0, 0] + p.getpalette()[:255 * 3]
        p = p.point(lambda v: min(v + 1, 255))
        p.putpalette(table)
        p.paste(0, mask=im.getchannel("A").point(lambda v: 255 if v < 128 else 0))
        out.append(p)
    out[0].save(path, save_all=True, append_images=out[1:], duration=FRAME_MS, loop=0, transparency=0, disposal=2,
                optimize=False)


def one(args):
    ver, i, out, name = args
    d = load(ver)
    ar = Archive(d)
    raw = decompress(d, ar.types[1][i])
    anims = parse_bank(raw)
    if not any(any(f["tiles"]) for a in anims for f in a):
        return i, None
    pal = palette(d, ar, u16(raw, 0))
    rows = [[frame_image(f, pal) for f in a] for a in anims]
    cells = [c for r in rows for c in r]
    left, top = max(o[0] for _, o in cells), max(o[1] for _, o in cells)
    w = max(left + im.width - o[0] for im, o in cells)
    h = max(top + im.height - o[1] for im, o in cells)
    sheet = Image.new("RGBA", (w * max(map(len, rows)), h * len(rows)), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, (im, o) in enumerate(r):
            sheet.paste(im, (x * w + left - o[0], y * h + top - o[1]))
    stem = "bank_%03d" % i + ("_" + name if name else "")
    sheet.save(os.path.join(out, "sheets", stem + ".png"))
    for y, r in enumerate(rows):
        if len(r) > 1:
            os.makedirs(os.path.join(out, "animations", stem), exist_ok=True)
            save_gif([sheet.crop((x * w, y * h, (x + 1) * w, (y + 1) * h)) for x in range(len(r))],
                     os.path.join(out, "animations", stem, "%02d.gif" % y))
    return i, {"name": name, "palette": u16(raw, 0), "frames": [len(a) for a in anims], "cell": [w, h], "origin": [left, top]}


def extract(ver, outdir, log):
    d = load(ver)
    n = len(Archive(d).types[1])
    names = bank_names(d)
    os.makedirs(os.path.join(outdir, "sheets"), exist_ok=True)
    with multiprocessing.Pool() as p:
        idx = dict(p.map(one, [(ver, i, outdir, names.get(i)) for i in range(n)], chunksize=4))
    ct, nc = class_table(d)
    for c in range(nc):
        b = u32(d, ct + c * CLASS_REC + 4)
        if idx.get(b):
            idx[b].setdefault("actor_classes", []).append("%d %s" % (c, CLASSES.get(c, "?")))
    json.dump(idx, open(os.path.join(outdir, "index.json"), "w"), indent=1)
    done = [v for v in idx.values() if v]
    return {"banks": len(done), "empty_banks": n - len(done), "frames": sum(sum(v["frames"]) for v in done)}
