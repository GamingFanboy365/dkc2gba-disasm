#!/usr/bin/env python3
"""The turning banana of bananas on the map and of the counter: sprite tiles $78 and $7A, which the engine replaces every
four frames (AnimateSpriteTiles, bank $41). Taken from what sprites_convert.py made of the GBA's.

Usage: objects_tiles.py <frames.json> <out file>           8 times 64 bytes: a banana and the same mirrored
"""
import json
import sys


def main():
    frames = [f for f in json.load(open(sys.argv[1]))["frames"] if f["group"] == "Banana" and f["script"] == "Spin"]
    out = bytearray()
    for f in frames:
        assert f["sprites"] == 1
        dx, dy = (v - 256 if v > 127 else v for v in bytes.fromhex(f["offsets"])[:2])
        t = bytes.fromhex(f["tiles"])
        dot = {(x + dx + 3, y + dy + 11): (t[2 * y] >> 7 - x & 1) | (t[2 * y + 1] >> 7 - x & 1) << 1
               for x in range(8) for y in range(16)}       # 3, 11: middle of the sprite
        for mirror in (0, 1):
            for y in range(16):
                row = [dot.get((7 - x if mirror else x, y), 0) for x in range(8)]
                out += bytes(sum((v >> b & 1) << 7 - x for x, v in enumerate(row)) for b in (0, 1))
    assert len(out) == 8 * 64
    with open(sys.argv[2], "wb") as f:
        f.write(out)


if __name__ == "__main__":
    main()
