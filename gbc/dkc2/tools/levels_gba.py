"""What a room of Donkey Kong Country 2 (GBA) is made of, read from the ROM: background layers as pictures, the ground,
zones and camera lines (archive type 5), and the entry points. Uses the modules in ../../../tools."""
import os
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import render_bg  # noqa: E402
from actors import class_table  # noqa: E402
from common import ROM_BASE, cstr, u16, u32  # noqa: E402
from decompress import Archive  # noqa: E402
from levels import BG_BLOCKS, REC_SIZE, find_table  # noqa: E402

# GBC pixels per GBA pixel, for all of the levels: pictures, ground, placements. The view shows 160x144 of the GBA's
# 240x160 pixels, as close up as the first game. Pictures are taken pixel by pixel, so nothing but 1 works for them.
SCALE = 1

NONE = 0xFFFF
# kinds of record in a room's object list (archive type 5)
DECK, GROUND, CAMERA_LINE, RAIL, THORNS = 1, 4, 8, 11, 20               # rails of the skull carts
KNOWN_DECKS = (1, 2, 4, RAIL, THORNS)


def gbc(v):
    """A GBA position or length in GBC pixels"""
    return round(v * SCALE)


class Rom:
    def __init__(self, path=None):
        self.d = open(path or os.path.join(ROOT, "baserom_us.gba"), "rb").read()
        self.ar = Archive(self.d)
        self.table, self.table_end = find_table(self.d)
        self.pals = render_bg.PaletteBank(self.d, self.ar)
        self.sizes = self._object_sizes()

    def _object_sizes(self):
        """gObjectTypeSizes: 16-byte records, the type's number first; bytes +0xC and +0xD are the sizes of a record
        and of a point. Found by its first records, so that no address is needed."""
        k = 0
        while True:
            k = self.d.index(struct.pack("<I", 1), k)
            a = k - 16
            if a >= 0 and a % 4 == 0 and self.d[a:a + 16] == bytes(16) and all(
                    u32(self.d, a + 16 * i) == i for i in range(1, 16)) and self.d[a + 16 + 12:a + 16 + 14] == b"\x0a\x06":
                break
            k += 1
        out = {}
        i = 1
        while u32(self.d, a + 16 * i) == i:
            out[i] = (self.d[a + 16 * i + 12], self.d[a + 16 * i + 13])
            i += 1
        return out


# Squawks's Shaft: the GBA's camera never shows the left end of two platforms, so they are not painted there; ours does.
# By the number of the map: row, column, metatiles to put there
UNPAINTED = {81: ((65, 0, (103, 162, 110, 111, 103, 162)), (66, 0, (116, 117, 118, 119, 119, 119)),
                  (73, 0, (103, 162, 162)), (74, 0, (116, 119, 119)))}


class Layer:
    """One background layer: rgb (h, w, 3) and mask (h, w), at GBA size."""

    def __init__(self, rom, rec, pal, k):
        d = rom.d
        b = rec + BG_BLOCKS + 20 * k
        self.index = k
        fid, cid, mid, self.flags = struct.unpack_from("<4H", d, b)
        self.priority = d[b + 8]
        self.ratio = u16(d, b + 10) / 256
        self.offset = struct.unpack_from("<2i", d, b + 12)
        self.map = mid
        self.present = NONE not in (fid, cid, mid)
        if not self.present:
            return
        metas, wide, bytemap = render_bg.parse_fours(rom.ar.load(2, fid))
        c = np.frombuffer(bytes(rom.ar.load(4, cid)), np.uint8)
        c = c[:len(c) // 32 * 32].reshape(-1, 8, 4)
        px = np.stack([c & 15, c >> 4], 3).reshape(-1, 8, 8)
        px = np.concatenate([px, np.zeros((1, 8, 8), np.uint8)])
        blank = len(px) - 1
        m = rom.ar.load(3, mid)
        w, h = u16(m, 0), u16(m, 2)
        cells = np.frombuffer(bytes(m[4:4 + w * h * (1 if bytemap else 2)]), np.uint8 if bytemap else "<u2").reshape(h, w)
        # metatiles as 24x24 palette numbers
        mt = np.zeros((len(metas) + 1, 24, 24), np.uint8)
        for n, e9 in enumerate(metas):
            for i, e in enumerate(e9):
                if wide:
                    t, a = e
                    hf, vf, bank = a & 4, a & 8, a >> 4
                else:
                    t, hf, vf, bank = e & 0x3FF, e & 0x400, e & 0x800, e >> 12
                p = px[t if t < blank else blank]
                p = p[:, ::-1] if hf else p
                p = p[::-1] if vf else p
                mt[n, i // 3 * 8:i // 3 * 8 + 8, i % 3 * 8:i % 3 * 8 + 8] = np.where(p, p + 16 * bank, 0)
        self.cells = np.minimum(cells, len(metas))
        for row, column, some in UNPAINTED.get(mid, ()):
            self.cells[row, column:column + len(some)] = some
        pic = mt[self.cells].transpose(0, 2, 1, 3).reshape(h * 24, w * 24)
        self.mask = pic & 15 != 0
        self.rgb = pal[pic]


class Room:
    def __init__(self, rom, number):
        d = rom.d
        self.rom, self.number = rom, number
        self.rec = rom.table + number * REC_SIZE
        self.name = cstr(d, u32(d, self.rec + 4) - ROM_BASE)
        self.palette_id = u16(d, self.rec + 8)
        self.pal = np.array(rom.pals.bg_palette(self.palette_id), np.uint8)
        self.layers = [Layer(rom, self.rec, self.pal, k) for k in range(4)]
        main = self.layers[0]
        self.height, self.width = main.mask.shape
        self.polygons, self.camera, self.zones = [], [], []
        self._objects()
        self.actors = self._actors()

    def _objects(self):
        i = u16(self.rom.d, self.rec + 10)
        if i == NONE:
            return
        x = self.rom.ar.load(5, i)
        n, p, recs = struct.unpack_from("<h", x, 0)[0], 2, []
        for _ in range(n):
            kind = u16(x, p)
            size = self.rom.sizes[kind][0]
            recs.append((kind, struct.unpack_from("<%dh" % (size // 2), x, p)))
            p += size
        p = p + 3 & ~3
        for kind, r in recs:
            step = self.rom.sizes[kind][1]
            a, b = r[1], r[2]
            pts = [(a, b)]
            for _ in range(r[3]):
                dx, dy = struct.unpack_from("<2b", x, p)
                p += step
                a, b = a + 2 * dx, b + 2 * dy
                pts.append((a, b))
            if kind in KNOWN_DECKS:
                self.polygons.append({"kind": kind, "mask": r[4] & 0xFFFF, "points": pts})
            elif kind == CAMERA_LINE:
                self.camera.append(pts)
            else:
                self.zones.append({"type": kind, "param": r[8] if len(r) > 8 else None, "box": r[4:8], "points": pts})
        if p > len(x) or p + 4 <= len(x):
            raise ValueError("room %d: object list read to %d of %d bytes" % (self.number, p, len(x)))

    def _actors(self):
        d = self.rom.d
        ct, ncls = class_table(d)
        i = u16(d, self.rec + 12)
        if i >= len(self.rom.ar.types[6]):
            return []
        x = self.rom.ar.load(6, i)
        p, out = 2, []
        for _ in range(u16(x, 0)):
            cls = u16(x, p + 2)
            size = u16(d, ct + cls * 28 + 0x18)
            out.append({"class": cls, "flags": u16(x, p), "x": struct.unpack_from("<h", x, p + 4)[0],
                        "y": struct.unpack_from("<h", x, p + 6)[0],
                        "params": list(struct.unpack_from("<%dh" % ((size - 8) // 2), x, p + 8))})
            p += size
        return out
