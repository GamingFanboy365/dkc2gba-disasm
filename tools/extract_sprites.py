#!/usr/bin/env python3
"""All sprite banks as PNG sheets (one row per animation, one cell per frame, transparent background).

  bank_NNN.png     every frame of the bank in its default palette, aligned on the sprite origin
  index.json       bank -> palette, frame counts, cell size, origin, actor classes that use the bank

Banks 50-77 are tile reservations without graphics and get no file.
"""
import json
import multiprocessing
import os

from PIL import Image

from actor_names import CLASSES
from actors import CLASS_REC, class_table
from anims import frame_image, palette, parse_bank
from common import load, u16, u32
from decompress import Archive, decompress

KIND = "sprites"


def one(args):
    ver, i, out = args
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
    sheet.save(os.path.join(out, "bank_%03d.png" % i))
    return i, {"palette": u16(raw, 0), "frames": [len(a) for a in anims], "cell": [w, h], "origin": [left, top]}


def extract(ver, outdir, log):
    d = load(ver)
    n = len(Archive(d).types[1])
    with multiprocessing.Pool() as p:
        idx = dict(p.map(one, [(ver, i, outdir) for i in range(n)], chunksize=4))
    ct, nc = class_table(d)
    for c in range(nc):
        b = u32(d, ct + c * CLASS_REC + 4)
        if idx.get(b):
            idx[b].setdefault("actor_classes", []).append("%d %s" % (c, CLASSES.get(c, "?")))
    json.dump(idx, open(os.path.join(outdir, "index.json"), "w"), indent=1)
    done = [v for v in idx.values() if v]
    return {"banks": len(done), "empty_banks": n - len(done), "frames": sum(sum(v["frames"]) for v in done)}
