#!/usr/bin/env python3
"""Dump the room table gRoomTable (100-byte records).

Record layout (see docs/notes.md):
  +0x00 u32  record index
  +0x04 ptr  internal developer name
  +0x08 u16  BG palette id (archive type 0); a level and its bonus rooms share it
  +0x0A u16  object list (type 5), 0xFFFF = none
  +0x0C u16  actor placement list (type 6)
  +0x0E u16  map data (type 7), 0xFFFF = none
  +0x10 u8   BG streaming mode (0, 1 or 2 streamed layers)
  +0x14 4 x 0x14-byte background-layer blocks {u16 metatiles, chars, map, flags; u8 priority, pad; u16 scroll
        ratio (8.8); s32 x offset, y offset}

DKC3 GBA extended this record to 0x9C bytes (level numbers, music, bonus data); DKC2 keeps those in separate tables.

Usage: tools/levels.py us|eu|jp|rom.gba
"""
import sys

from common import ROM_BASE, cstr, load, u16, u32

REC_SIZE = 100
BG_BLOCKS = 0x14


def find_table(d):
    """Return (start, end) file offsets of the record array: anchored on record 0, "SPRITE GRID"."""
    name = d.find(b"SPRITE GRID\0")
    start = d.find((ROM_BASE + name).to_bytes(4, "little")) - 4
    if name < 0 or start < 0 or u32(d, start) != 0:
        raise SystemExit("room table not found")
    n = 0
    while u32(d, start + n * REC_SIZE) == n and ROM_BASE <= u32(d, start + n * REC_SIZE + 4) < ROM_BASE + len(d):
        n += 1
    return start, start + n * REC_SIZE


def room_name(d, i):
    return cstr(d, u32(d, find_table(d)[0] + i * REC_SIZE + 4) - ROM_BASE)


def main(arg):
    d = load(arg)
    start, end = find_table(d)
    n = (end - start) // REC_SIZE
    print("# gRoomTable @ 0x%08X, %d entries of 0x%X bytes" % (ROM_BASE + start, n, REC_SIZE))
    print("# idx  rom_addr    pal  objs acts  map  mode  layers (metatiles/chars/map)              name")
    for i in range(n):
        r = start + i * REC_SIZE
        f = lambda v: "%3d" % v if v != 0xFFFF else "  -"
        lay = " ".join("/".join(f(u16(d, r + BG_BLOCKS + 20 * k + j)).strip() for j in (0, 2, 4)) for k in range(4))
        print("%4d  0x%08X  %s  %s  %s  %s  %3d   %-44s %s" % (i, ROM_BASE + r, f(u16(d, r + 8)), f(u16(d, r + 10)),
              f(u16(d, r + 12)), f(u16(d, r + 14)), d[r + 16], lay, cstr(d, u32(d, r + 4) - ROM_BASE)))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "us")
