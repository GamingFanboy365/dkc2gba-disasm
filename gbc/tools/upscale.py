#!/usr/bin/env python3
"""Enlarged copies of the extracted pictures, for viewing.

Every extracted PNG and GIF is at the game's own size: one pixel per Game
Boy pixel. This writes a copy of each, enlarged by a whole factor with
nearest-neighbour scaling (so the pixels stay sharp), into gfx_2x/ (or
gfx_<N>x/), keeping the folder layout: gfx/preview/... becomes
gfx_2x/preview/..., unused/... becomes gfx_2x/unused/... GIFs keep their
timing. The originals are not touched. Needs Pillow.

    python3 tools/upscale.py [factor]          (default 2)
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCES = [("gfx", ""), ("unused", "unused")]


def enlarge(src, dst, f):
    from PIL import Image, ImageSequence
    im = Image.open(src)
    size = (im.width * f, im.height * f)
    if getattr(im, "is_animated", False):
        frames, durs = [], []
        for fr in ImageSequence.Iterator(im):
            durs.append(fr.info.get("duration", 100))
            frames.append(fr.convert("RGBA").resize(size, Image.NEAREST))
        frames[0].save(dst, save_all=True, append_images=frames[1:], duration=durs,
                       loop=im.info.get("loop", 0), disposal=2)
    else:
        im.resize(size, Image.NEAREST).save(dst)


def main():
    f = int(sys.argv[1]) if len(sys.argv) > 1 else 2
    out_root = os.path.join(ROOT, "gfx_%dx" % f)
    n = 0
    for top, sub in SOURCES:
        base = os.path.join(ROOT, top)
        for d, dirs, files in os.walk(base):
            dirs.sort()
            for name in sorted(files):
                if not name.lower().endswith((".png", ".gif")):
                    continue
                rel = os.path.relpath(os.path.join(d, name), base)
                dst = os.path.join(out_root, sub, rel)
                os.makedirs(os.path.dirname(dst), exist_ok=True)
                enlarge(os.path.join(d, name), dst, f)
                n += 1
    print("wrote %d pictures at %dx into %s" % (n, f, out_root))


if __name__ == "__main__":
    main()
