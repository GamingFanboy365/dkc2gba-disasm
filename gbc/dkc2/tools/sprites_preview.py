#!/usr/bin/env python3
"""Pictures of the converted sprites beside the GBA originals, to judge them by eye.

Each script of sprites_table.py becomes a strip: above, the GBA frames at 2x; below, the GBC frames at 3x, built from the
tiles and offset lists that go into the ROM, so both rows have the same size on the picture. The magenta line is the
ground (y = 0 of the object), the white box the hitbox. The number is the count of 8x16 sprites.

Usage: sprites_preview.py GENDIR OUTDIR [REGEX]     one PNG per group; REGEX picks <group>_<script> names
"""
import json
import os
import re
import sys

from PIL import Image, ImageDraw

import sprites_convert as conv
import sprites_lib as lib
import sprites_table as table

BACK = (96, 136, 168)


def rgb(c):
    return tuple(v * 255 // 31 for v in c)


def gbc_pixels(f):
    """{(x, y): (r, g, b)} from the frame's tiles and offset list."""
    pals = []
    for name in f["palettes"]:
        letters, first, _ = table.PALETTES[name]
        pals.append([None, rgb(first)] + [rgb(table.COLOURS[c]) for c in letters[1:]])
    tags = {0x80 | i: k for i, n in enumerate(table.FIXED) for k, m in enumerate(f["palettes"]) if m == n}
    tags[0] = len(pals) - 1
    t, o = bytes.fromhex(f["tiles"]), bytes.fromhex(f["offsets"])
    step = 3 if f["three"] else 2
    out = {}
    x = y = 0
    for k in range(len(o) // step):
        dx, dy = (v - 256 if v > 127 else v for v in o[k * step:k * step + 2])
        x, y = x + dx, y + dy
        pal = pals[tags[o[k * step + 2]] if step == 3 else tags[0]]
        for row in range(16):
            lo, hi = t[32 * k + 2 * row], t[32 * k + 2 * row + 1]
            for col in range(8):
                v = (lo >> (7 - col) & 1) | (hi >> (7 - col) & 1) << 1
                if v:
                    assert (x + col, y + row) not in out, f["label"]
                    out[x + col, y + row] = pal[v]
    return out


def strip(title, cells, boxes):
    """cells: [(gba pixels, gbc pixels, text)]; GBA at 2x above, GBC at 3x below."""
    gx = [p[0] for g, c, _ in cells for p in g] + [p[0] * 3 // 2 for g, c, _ in cells for p in c]
    gy = [p[1] for g, c, _ in cells for p in g] + [p[1] * 3 // 2 for g, c, _ in cells for p in c] + [0]
    left, right, top, bottom = min(gx) - 2, max(gx) + 4, min(gy) - 2, max(gy) + 4
    w, h = (right - left) * 2, (bottom - top) * 2
    im = Image.new("RGB", (w * len(cells), 2 * h + 12), BACK)
    dr = ImageDraw.Draw(im)
    for i, (g, c, text) in enumerate(cells):
        ox = i * w - left * 2
        for part, px, z in ((0, g, 2), (1, c, 3)):
            oy = 12 + part * h - top * 2
            dr.line((ox - 6, oy, ox + 6, oy), fill=(255, 0, 255))
            for (x, y), col in px.items():
                dr.rectangle((ox + x * z, oy + y * z, ox + x * z + z - 1, oy + y * z + z - 1), fill=col)
        if boxes[i]:
            bw, bh, bx, by = boxes[i]
            oy = 12 + h - top * 2
            dr.rectangle((ox + (bx - bw) * 3, oy + (by - bh) * 3, ox + (bx + bw) * 3, oy + (by + bh) * 3), outline=(255, 255, 255))
        dr.text((i * w + 2, 12 + h), text, fill=(255, 255, 0))
    dr.rectangle((0, 0, im.width, 11), fill=(30, 40, 60))
    dr.text((2, 0), title, fill=(255, 255, 255))
    return im


def main():
    gen, out = sys.argv[1:3]
    want = re.compile(sys.argv[3] if len(sys.argv) > 3 else ".")
    os.makedirs(out, exist_ok=True)
    conv.gba = lib.Gba()
    rows = {r[0]: r[1:] for r in conv.hitbox_rows()}
    d = json.load(open(os.path.join(gen, "frames.json")))
    frames = {(f["group"], json.dumps(f["layers"])): f for f in d["frames"]}
    pals = {}
    groups = {}
    for group, script, ops in d["scripts"]:
        if not want.search("%s_%s" % (group, script)):
            continue
        cells, boxes, seen, box = [], [], set(), None
        for op, arg in ops:
            if op == "h":
                box = rows[arg]
            if op != "frame" or json.dumps(arg) in seen:
                continue
            seen.add(json.dumps(arg))
            f = frames[group, json.dumps(arg)]
            g = {}
            for la in arg:
                b = la[0]
                if b == "art":
                    continue
                if b not in pals:
                    pals[b] = [rgb(c) for c in conv.gba.palette(conv.gba.bank(b)[1])]
                g.update({p: pals[b][v] for p, v in conv.layer_pixels(la).items()})
            cells.append((g, gbc_pixels(f), "%d" % f["sprites"]))
            boxes.append(box)
        if cells:
            # long scripts go over several lines
            per = max(1, 1500 // (strip("", cells, boxes).width // len(cells)))
            for k in range(0, len(cells), per):
                groups.setdefault(group, []).append(strip("%s_%s" % (group, script), cells[k:k + per], boxes[k:k + per]))
    for group, strips in groups.items():
        im = Image.new("RGB", (max(s.width for s in strips), sum(s.height for s in strips)))
        y = 0
        for s in strips:
            im.paste(s, (0, y))
            y += s.height
        im.save(os.path.join(out, group + ".png"))
        print(os.path.join(out, group + ".png"), im.size)


if __name__ == "__main__":
    main()
