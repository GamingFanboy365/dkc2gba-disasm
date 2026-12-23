#!/usr/bin/env python3
"""Find resource-archive entries that DKC2 GBA and DKC3 GBA have in common.

  shared_assets.py <dkc2 rom or version> <dkc3 rom> [--cache DIR]

Entries are compared after decompression, so a file packed differently in the two games still matches. Also compares
animation banks by their frames (tile data), which finds shared sprites inside banks that are not identical as a
whole. Palettes (type 0) are compared as 16-colour blocks. Prints Markdown.
"""
import collections
import hashlib
import multiprocessing
import os
import struct
import sys

from common import load, u16, u32
from decompress import Archive, decompress

TYPES = {0: "palettes", 1: "animation banks", 2: "metatiles", 3: "tile maps", 4: "tiles", 5: "object lists",
         6: "actor placements", 7: "map data", 8: "text", 9: "bitmaps"}
_d = None


def frames(raw, dkc3):
    """Tile data of every frame of an animation bank, in either game's bank format."""
    out = []
    for a in range(raw[2]):
        base = u32(raw, 8 + 4 * a)
        for f in range(raw[base]):
            if dkc3:
                g, _, n, size = struct.unpack_from("<4H", raw, base + 4 + 8 * f)
                end = u16(raw, base + 12 + 8 * f)
                span = raw[base + g:base + end]
                if len(span) != size:
                    span = decompress(raw, base + g)[:size]
            else:
                g, _, end, _ = struct.unpack_from("<4I", raw, base + 4 + 8 * f)
                p, q = u32(raw, base + 8 + 8 * f), u32(raw, base + 16 + 8 * f)
                size = 32 * sum(raw[base + p + 2 + 4 * k] for k in range((q - p) // 4))
                span = raw[base + g:base + end]
                if span and len(span) != size:
                    span = decompress(raw, base + g)[:size]
            if len(span) >= 128 and any(span):
                out.append(hashlib.sha1(span).digest())
    return out


def work(args):
    path, t, i, off, dkc3 = args
    global _d
    if _d is None or _d[0] != path:
        _d = (path, load(path))
    try:
        raw = decompress(_d[1], off)
    except Exception:
        return None
    return t, i, len(raw), hashlib.sha1(raw).digest(), frames(raw, dkc3) if t == 1 else []


def read(path):
    ar = Archive(load(path))
    dkc3 = ar.NTYPES == 10
    jobs = [(path, t, i, off, dkc3) for t in range(1, ar.NTYPES) for i, off in enumerate(ar.types[t])]
    with multiprocessing.Pool(max(1, (os.cpu_count() or 2) - 1)) as p:
        return [r for r in p.map(work, jobs, chunksize=8) if r]


def palettes(path):
    d = load(path)
    ar = Archive(d)
    return {i: bytes(d[o:o + 32]) for i, o in enumerate(ar.types[0]) if o + 32 <= len(d) and u16(d, o + 2) | u16(d, o + 4)
            and all(not u16(d, o + 2 * k) & 0x8000 for k in range(16))}


def main():
    a, b = sys.argv[1:3]
    A, B = read(a), read(b)
    index = collections.defaultdict(list)
    for t, i, n, h, _ in B:
        index[h].append((t, i))
    print("| Type | DKC2 entries | also in DKC3 | bytes | DKC2 -> DKC3 index |\n|---|---|---|---|---|")
    pa, pb = palettes(a), palettes(b)
    rev = {v: k for k, v in reversed(pb.items())}
    hit = [(i, rev[v]) for i, v in pa.items() if v in rev]
    print("| 0 palettes (plain) | %d | %d | %d | %s |" % (len(pa), len(hit), 32 * len(hit), " ".join("%d→%d" % x for x in hit)))
    for t in sorted({r[0] for r in A}):
        rows = [r for r in A if r[0] == t]
        same = [(i, n, index[h]) for _, i, n, h, _ in rows if h in index and n > 8]
        print("| %d %s | %d | %d | %d | %s |" % (t, TYPES[t], len(rows), len(same), sum(n for _, n, _ in same), " ".join(
            "%d→%s" % (i, "/".join(str(j) if u == t else "type%d:%d" % (u, j) for u, j in l[:2])) for i, _, l in same) or "-"))
    fb = collections.defaultdict(set)
    for t, i, _, _, fr in B:
        for h in fr:
            fb[h].add(i)
    print("\nSprite banks that share at least one frame (frames of 4 or more tiles):\n")
    print("| DKC2 bank | shared frames | of | DKC3 banks |\n|---|---|---|---|")
    total = shared = 0
    for t, i, _, _, fr in A:
        k = sum(h in fb for h in fr)
        total += len(fr)
        shared += k
        if k:
            where = collections.Counter(j for h in fr for j in fb.get(h, ()))
            print("| %d | %d | %d | %s |" % (i, k, len(fr), ", ".join(str(j) for j, _ in where.most_common(4))))
    print("\n%d of %d sprite frames are shared (%.1f%%)." % (shared, total, 100 * shared / total))


if __name__ == "__main__":
    main()
