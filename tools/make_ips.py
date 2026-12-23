#!/usr/bin/env python3
"""Write patches/dkc2_<ver>_fixes.ips: the difference between baserom_<ver>.gba and build/<ver>_fixed.gba.

    python3 tools/make_ips.py us eu jp          write the patches (make patches)
    python3 tools/make_ips.py --apply PATCH ROM OUT

A patch holds only the bytes that the fixes change, so no part of the original game is in it.
"""
import sys


def make(old, new):
    assert len(old) == len(new) <= 1 << 24
    out, i = bytearray(b"PATCH"), 0
    while i < len(new):
        if old[i] == new[i]:
            i += 1
            continue
        j = i
        while j < len(new) and old[j] != new[j] and j - i < 0xFFFF:
            j += 1
        assert i != 0x454F46, "this offset spells EOF"
        out += i.to_bytes(3, "big") + (j - i).to_bytes(2, "big") + new[i:j]
        i = j
    return bytes(out + b"EOF")


def apply(patch, rom):
    assert patch[:5] == b"PATCH", "not an IPS patch"
    rom, p = bytearray(rom), 5
    while patch[p:p + 3] != b"EOF":
        off, n = int.from_bytes(patch[p:p + 3], "big"), int.from_bytes(patch[p + 3:p + 5], "big")
        p += 5
        if n:
            data, p = patch[p:p + n], p + n
        else:  # run of one byte
            n = int.from_bytes(patch[p:p + 2], "big")
            data, p = patch[p + 2:p + 3] * n, p + 3
        rom[off:off + n] = data
    return bytes(rom)


def read(path):
    with open(path, "rb") as f:
        return f.read()


def write(path, data):
    with open(path, "wb") as f:
        f.write(data)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    if sys.argv[1] == "--apply":
        write(sys.argv[4], apply(read(sys.argv[2]), read(sys.argv[3])))
        sys.exit()
    for ver in sys.argv[1:]:
        old, new = read(f"baserom_{ver}.gba"), read(f"build/{ver}_fixed.gba")
        patch = make(old, new)
        assert apply(patch, old) == new
        write(f"patches/dkc2_{ver}_fixes.ips", patch)
        print(f"patches/dkc2_{ver}_fixes.ips: {len(patch)} bytes, checked")
