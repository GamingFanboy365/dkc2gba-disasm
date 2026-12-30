"""Thorns: the zones of type 20 of the GBA ROM (polygons, solid and with surface $1000: a touch hurts), as a grid of 4x4 pixels.

Used by objects_convert.py. Three tables lead to a pixel's bit, all of them without what is there twice (dkc2/objects_thorns.inc):

  Thorns_RoomNNN: db columns, rows     of squares of 64 pixels
                  dw the next part of the room, below these rows, 0 = none
                  dw squares of 64, of 32, of 16 pixels
                  db the room's squares of 64 pixels, 0 = nothing in it
  a square of 64 or 32 pixels: db the four in it, by number, 0 = nothing, 1 = full
  a square of 16 pixels:       dw 16 bits, the upper row in the low four, the left one first
"""
import os

import numpy as np

# bank, bytes that thorns may take there
BANKS = (0x8D, 9000), (0xE0, 9000), (0xE4, 7200)
MOST = 256                                            # kinds of a square that a number of 8 bits can tell
HEAD = 10


def filled(polygons, w, h):
    """True where the middle of a 4x4 square is inside of a polygon"""
    out = np.zeros((h // 4, w // 4), bool)
    ys = np.arange(h // 4) * 4 + 2
    xs = np.arange(w // 4) * 4 + 2
    for p in polygons:
        inside = np.zeros_like(out)
        for (x0, y0), (x1, y1) in zip(p, p[1:] + p[:1]):
            if y0 == y1:
                continue
            row = (ys >= min(y0, y1)) & (ys < max(y0, y1))
            cut = x0 + (ys - y0) * (x1 - x0) / (y1 - y0)
            inside ^= row[:, None] & (xs[None, :] >= cut[:, None])
        out |= inside
    return out


def squares(a, b):
    """(kinds, number of each square of b x b): kind 0 is empty, kind 1 full of ones"""
    a = np.pad(a, ((0, -a.shape[0] % b), (0, -a.shape[1] % b)))
    h, w = a.shape[0] // b, a.shape[1] // b
    c = a.reshape(h, b, w, b).transpose(0, 2, 1, 3).reshape(-1, b * b)
    kinds = [bytes(b * b), bytes([1]) * (b * b)]
    known, out = {k: i for i, k in enumerate(kinds)}, []
    for s in c:
        s = s.astype(np.uint8).tobytes()
        if s not in known:
            known[s] = len(kinds)
            kinds.append(s)
        out.append(known[s])
    return kinds, np.array(out).reshape(h, w)


def tables(a):
    """The data of a grid: (rows, columns, where the three tables begin), bytes. None if there are too many kinds of a square"""
    k16, c16 = squares(a, 4)
    k32, c32 = squares(c16, 2)
    k64, c64 = squares(c32, 2)
    if max(map(len, (k16, k32, k64))) > MOST:
        return None
    rows, columns = c64.shape
    at64 = HEAD + rows * columns
    at32 = at64 + 4 * len(k64)
    at16 = at32 + 4 * len(k32)
    bits = b"".join(sum(v << i for i, v in enumerate(k)).to_bytes(2, "little") for k in k16)
    return (rows, columns, at64, at32, at16), c64.astype(np.uint8).tobytes() + b"".join(k64) + b"".join(k32) + bits


def parts(a):
    """The tables of a room, cut into parts one below the other where one has too many kinds of squares"""
    t = tables(a)
    if t:
        return [t]
    half = a.shape[0] // 32 * 16
    return parts(a[:half]) + parts(a[half:])


def files(rooms, sizes, dest):
    """rooms: {number: Room}. Writes thorns_XX.inc for each bank; returns lines for the report"""
    left = {b: most for b, most in BANKS}
    text = {b: ["; made by dkc2/tools/objects_thorns.py from the GBA ROM"] for b in left}
    where, report = ["; made by dkc2/tools/objects_thorns.py from the GBA ROM"], []
    made = {n: parts(filled(r.thorns, *sizes[n])) for n, r in rooms.items() if r.thorns}
    size = {n: sum(HEAD + len(data) for _, data in p) for n, p in made.items()}
    for n in sorted(made, key=lambda n: -size[n]):
        bank = next((b for b in left if left[b] >= size[n]), None)
        if bank is None:
            raise SystemExit("room %d: no bank has %d bytes left for its thorns" % (n, size[n]))
        left[bank] -= size[n]
        for i, ((rows, columns, *at), data) in enumerate(made[n]):
            name = "Thorns_Room%03d" % n + ("_%d" % i if i else "")
            following = "Thorns_Room%03d_%d" % (n, i + 1) if i + 1 < len(made[n]) else "0"
            text[bank].append("%s::\n\tdb %d, %d\n\tdw %s" % (name, columns, rows, ", ".join([following] + ["%s + %d" % (name, a) for a in at])))
            text[bank] += ["\tdb " + ", ".join(map(str, data[i:i + 32])) for i in range(0, len(data), 32)]
        where.append("ThornsAt_Room%03d::\n\tdw Thorns_%02x\n\tdb $%02x\n\tdw Thorns_Room%03d" % (n, bank, bank, n))
        report.append("room %d: thorns %d bytes in bank $%02X, %d parts" % (n, size[n], bank, len(made[n])))
    for b in left:
        with open(os.path.join(dest, "thorns_%02x.inc" % b), "w") as f:
            f.write("\n".join(text[b]) + "\n")
    with open(os.path.join(dest, "thorns.inc"), "w") as f:
        f.write("\n".join(where) + "\n")
    return report
