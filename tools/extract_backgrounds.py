#!/usr/bin/env python3
"""Every room's background layers and their composite as PNG, at 1:1 pixels.

  us_NNN_<room>.png        all layers composited in priority order (not scrolled against each other)
  us_NNN_<room>_L<k>.png   layer k (BG0-BG3) alone, transparent background

Rooms without layers (placeholders, code-driven screens) get no file.
"""
import contextlib
import glob
import io
import json
import multiprocessing
import os

from common import load
from decompress import Archive
from levels import REC_SIZE, find_table, room_name
from render_bg import PaletteBank, render_record

KIND = "backgrounds"


def one(args):
    ver, i, out = args
    d = load(ver)
    ar = Archive(d)
    with contextlib.redirect_stdout(io.StringIO()) as buf:
        render_record(ver, d, ar, PaletteBank(d, ar), find_table(d)[0] + i * REC_SIZE, i, out)
    return i, [l.strip() for l in buf.getvalue().splitlines()[1:]]


def extract(ver, outdir, log):
    d = load(ver)
    s, e = find_table(d)
    n = (e - s) // REC_SIZE
    with multiprocessing.Pool() as p:
        res = p.map(one, [(ver, i, outdir) for i in range(n)], chunksize=2)
    json.dump({i: {"name": room_name(d, i), "layers": l} for i, l in res},
              open(os.path.join(outdir, "index.json"), "w"), indent=1, ensure_ascii=False)
    return {"rooms": n, "png": len(glob.glob(os.path.join(outdir, "*.png")))}
