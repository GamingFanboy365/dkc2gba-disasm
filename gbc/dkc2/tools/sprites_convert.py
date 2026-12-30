#!/usr/bin/env python3
"""Makes the sprites of DKC2 for the GBC build (sprites_table.py says which) from baserom_us.gba.

Writes to the output folder (build/gen/sprites/):
  frames_1-2.inc      frame headers, for bank $20: Frame_Dkc2_<group>_<script>_<n>; _3: for bank $BF
  anims.inc           animation scripts, for the DKC2 script bank: Anim_Dkc2_<group>_<script>
  data.asm            the banks of tiles and sprite offset lists, from bank_XX.bin
  hitboxes.inc        rows added to Hitboxes in bank $09
  palettes.inc        colours: MACRO dkc2_obj_palette n
  sprites.inc         constants: HITBOX_DKC2_..., PAL_DKC2_...
  frames.json         everything about each frame, for sprites_preview.py
Frames are kept in cache/ under a hash of all that goes into them, so that only changed ones are made again.

Usage: sprites_convert.py OUTDIR
       sprites_convert.py --list docs/sprites.md     write the table of names between its marker lines
"""
import hashlib
import json
import math
import multiprocessing
import os
import re
import struct
import sys

import sprites_lib as lib
import shell_dkl2
import sprites_table as table

SCRIPT_BANK = 0x15
DATA_BANKS = [0x16, 0x17, 0x1C, 0x1D, 0x1E, 0x1F, 0x3B, 0x3C, 0x3D, 0x3E, 0x3F, 0xED, 0xEE, 0xEF, 0xF4, 0x7E, 0x7F, 0xA4, 0xA5,
              0xE1, 0xE2, 0xE3] + list(range(0xB0, 0xBB))        # $BB-$BE belong to the levels
FIRST_HITBOX = 83                   # the engine has 0-82
# Room for frame headers in bank $20: in place of the first game's Donkey Kong and behind everything else. The number of
# headers in the first spot is that of src/bank_20.asm, since nothing behind it may move.
HEADER_SPOTS = [68, 7894 // 6]
# When they are full: bank $BF, HEADER_BANK_2 in dkc2/sprites.inc. Bit 15 of a frame's address stands for it.
MORE_HEADERS = 0x4000 // 6
FIRST_HAND = -2                     # the first game's barrels are drawn 4 pixels lower than the GBA's, a Kong 2

gba = None
dkl2 = None                                                       # Donkey Kong Land 2, if the player has it


def numbers(text):
    """"0-3,7,5-1/2" -> [0, 1, 2, 3, 7, 5, 3, 1]"""
    out = []
    for part in text.split(","):
        m = re.fullmatch(r"(\d+)(?:-(\d+)(?:/(\d+))?)?", part)
        if not m:
            raise ValueError("frames %r" % text)
        a = int(m[1])
        b = int(m[2]) if m[2] else a
        step = int(m[3] or 1)
        out += list(range(a, b + 1, step)) if b >= a else list(range(a, b - 1, -step))
    return out


def layer(text, bank):
    """"b1/38:4,5@0,2" -> [(bank, anim, frame, x, y, turn), ...]; turn: bit 0 upside down, from bit 1 on the angle"""
    m = re.fullmatch(r"art:(\w+)@(-?\d+),(-?\d+)", text)
    if m:
        return [("art", m[1], 0, int(m[2]), int(m[3]), 0)]
    m = re.fullmatch(r"land(\d?):([\d,-]+)(?:=(\d+):([\d,-]+))?", text)      # pictures of group.land2
    if m:
        group = bank
        address, shades = group.land2[:2]
        if isinstance(address[0], tuple):
            address = address[int(m[1] or 0)]
        if not m[3]:
            if isinstance(shades, dict):
                shades = tuple(shades.items())
            return [("land", (address, shades), f, 0, 0, 0) for f in numbers(m[2])]
        kinds = (shades[0], tuple(sorted(shades[1].items())))
        return [("land", (address, kinds, (group.bank, int(m[3]), g)), f, 0, 0, 0) for f, g in zip(numbers(m[2]), numbers(m[4]), strict=True)]
    if text[:4] == "cut:":
        return [("cut", la[:2]) + la[2:] for la in layer(text[4:], bank)]
    m = re.fullmatch(r"(?:b(\d+)/)?(\d+):([\d,/-]+?)(v?)(?:r(-?\d+))?(?:@(-?\d+),(-?\d+))?", text)
    if not m:
        raise ValueError("frame %r" % text)
    b = int(m[1]) if m[1] else bank
    turn = int(m[4] == "v") | (int(m[5] or 0) & 255) << 1
    return [(b, int(m[2]), f, int(m[6] or 0), int(m[7] or 0), turn) for f in numbers(m[3])]


def turned(px, angle):
    """px turned clockwise about the object's position, angle in 256ths of a turn"""
    s, c = math.sin(angle * math.pi / 128), math.cos(angle * math.pi / 128)
    r = int(max(math.hypot(x, y) for x, y in px)) + 2
    out = {}
    for y in range(-r, r):
        for x in range(-r, r):
            u, v = x + 0.5, y + 0.5
            k = px.get((math.floor(u * c + v * s), math.floor(v * c - u * s)))
            if k is not None:
                out[x, y] = k
    return out


def coloured(land, like, kinds, shades):
    """A picture of Donkey Kong Land 2 in letters. What a pixel belongs to is looked up at the same place of the GBA's
    picture of that pose (like); its shade says which letter of that kind it gets. A kind with (address, picture, box,
    kind) instead of three shades is writing: what is white and black in that box of another picture of Donkey Kong Land 2 is
    drawn onto the middle of what is of that other kind. The kind "^" counts
    only in the top quarter of the picture, elsewhere its pixels are of no kind."""
    shades = dict(shades)
    box = lambda p: (min(x for x, _ in p), max(x for x, _ in p) + 1, min(y for _, y in p), max(y for _, y in p) + 1)
    a, b = box(land), box(like)
    out, places = {}, {}
    for (x, y), s in land.items():
        u = b[0] + (x + 0.5 - a[0]) * (b[1] - b[0]) / (a[1] - a[0])
        v = b[2] + (y + 0.5 - a[2]) * (b[3] - b[2]) / (a[3] - a[2])
        votes = {}
        for i in range(int(u) - 3, int(u) + 4):
            for j in range(int(v) - 3, int(v) + 4):
                kind = kinds[like[i, j] - 1] if (i, j) in like else "D"
                if kind != "D" and isinstance(shades[kind], str) and not (kind == "^" and 4 * (j - b[2]) >= b[3] - b[2]):
                    light = lib.luma(table.COLOURS[shades[kind][0]]) > lib.luma(table.COLOURS["O"])
                    votes[kind] = votes.get(kind, 0) + (1 if kind == "n" or (s == 1) == light else 0.45) / (
                        1 + (i + 0.5 - u) ** 2 + (j + 0.5 - v) ** 2)
        kind = max(sorted(votes), key=votes.get) if votes else min(k for k in shades if k != "^" and isinstance(shades[k], str))
        out[x, y] = shades[kind][s - 1]
        places.setdefault(kind, []).append((x, y))
    for address, f, (x0, y0, x1, y1), kind in (v for v in shades.values() if isinstance(v, tuple)):
        text = {(x, y): c for (x, y), c in dkl2.sprites(*address)[f].items() if x0 <= x < x1 and y0 <= y < y1 and c != 2}
        on = sorted(places[kind])
        ys = sorted(y for _, y in on)
        # its middle, without what sticks out
        left = (on[len(on) // 20][0] + on[-len(on) // 20][0] + 1 - x0 - x1) // 2
        top = (ys[len(ys) // 20] + ys[-len(ys) // 20] + 1 - y0 - y1) // 2
        for (x, y), c in text.items():
            if c == 1:
                out[left + x, top + y] = "W"
            elif any(text.get((x + i, y + j)) == 1 for i, j in ((-1, 0), (1, 0), (0, -1), (0, 1))) and (left + x, top + y) in out:
                out[left + x, top + y] = "D"
    return out


def shade_of(shades, f, x, y):
    """The letters of the three shades at a place: always the same ones, or {picture: ((x0, y0, x1, y1, letters), ...),
    None: letters elsewhere}; the first box that fits counts."""
    if isinstance(shades, str):
        return shades
    return next((b[4] for b in shades.get(f, ()) if b[0] <= x < b[2] and b[1] <= y < b[3]), shades[None])


def layer_pixels(la):
    """The GBA pixels of one layer, moved into place. Upside down means mirrored at the object's position, as the GBA
    does it."""
    b, a, f, dx, dy, v = la
    if b == "cut":
        return layer_pixels(a + la[2:])
    if b == "art":                                               # drawn by hand
        rows = table.ART[a]
        return {(x + dx, y + dy): c for y, row in enumerate(rows) for x, c in enumerate(row) if c != "."}
    if b == "land":
        address, shades = a[:2]
        if a[2:]:
            return {(x + dx, y + dy): c for (x, y), c in coloured(dkl2.sprites(*address)[f], gba.pixels(*a[2]), *shades).items()}
        return {(x + dx, y + dy): shade_of(dict(shades) if isinstance(shades, tuple) else shades, f, x, y)[c - 1] for (x, y), c in dkl2.sprites(*address)[f].items()}
    px = {(x + dx, (-1 - y if v & 1 else y) + dy): c for (x, y), c in gba.pixels(b, a, f).items()}
    return turned(px, v >> 1) if v > 1 else px


def parse(group, text):
    """Script text -> [(op, argument)]"""
    ops = []
    at = (0, group.dy)
    for tok in text.split():
        if tok == "|":
            ops.append(("loop", None))
        elif tok == "!":
            ops.append(("clear", None))
        elif tok in ("flip", "held"):
            ops.append((tok, None))
        elif tok[0] == ">":
            ops.append(("goto", tok[1:]))
        elif tok[:2] in ("s:", "h:"):
            ops.append((tok[0], tok[2:]))
        elif tok[:3] == "at:":
            at = tuple(int(v) for v in tok[3:].split(","))
        elif tok[:2] == "f:":                                    # a frame of the first game: its label
            _, name, which = (tok + ":").split(":")[:3]
            ops += [("frame", "Frame_" + name + ("_%d" % n if which else "")) for n in (numbers(which) if which else [0])]
        elif tok[:4] in ("pos:", "sfx:"):
            ops.append((tok[:3], [int(v, 0) for v in tok[4:].split(",")]))
        else:
            layers = [layer(t, group if t[:4] == "land" else group.bank) for t in tok.split("&")]
            n = len(layers[0])
            for k in range(1, len(layers)):
                if len(layers[k]) == 1:
                    layers[k] *= n
                if len(layers[k]) != n:
                    raise ValueError("%s: %d frames over %d in %r" % (group.name, len(layers[k]), n, tok))
            for i in range(n):
                ops.append(("frame", tuple((b, a, f, x + at[0], y + at[1], v) for b, a, f, x, y, v in (la[i] for la in layers))))
    return ops


def names_of(group):
    return list(group.palettes) + [p for p in (group.own, group.second) if p] + list(group.slots)


def key_of(look, layers, letters):
    """What the look depends on, with the colours that can be in this frame alone: a new colour makes no old frame anew"""
    used = set("gyTDb") | set("".join(look.palettes)) | {c for s, w in letters.values() for c in s}
    used |= {c for px, name in layers if name in ("art", "land") for c in px.values()}
    used |= {c for part in (look.scales or {}).values() for c in "".join(map(str, part))}
    few = {c: v for c, v in look.colours.items() if c in used}
    return look.key().replace(repr(sorted(look.colours.items())), repr(sorted(few.items())))


def look_of(group):
    names = names_of(group)
    tags = [0x80 | table.FIXED.index(p) for p in group.palettes] + ([0] if group.own else []) + ([0x40] if group.second else [])
    tags += [0x80 | slot for slot in group.slots.values()]
    return lib.Look(table.COLOURS, [table.PALETTES[p][0] for p in names], tags, group.threshold, group.scale,
                    group.cost, group.line, group.outline, names.index(group.last) if group.last else None,
                    group.scales,
                    [lib.luma(c) / 31 for c in gba.palette(gba.bank(group.bank)[1])] if group.scales else (), group.strong)


def make_frame(job):
    """(layers, look, letters, where hair is) -> {"tiles", "offsets", "three", "sprites"}; layers hold the GBA pixels."""
    layers, look, letters, hair = job
    pic = {}
    for px, name in layers:
        if name in ("art", "land"):
            pic.update(px)
            continue
        if name == "cut":
            pic = {k: c for k, c in pic.items() if k not in px}
            continue
        s, w = letters[name]
        pic.update(lib.scaly(px, s, look) if look.scales else lib.shrink(px, s, w, look.threshold, look.scale))
    if hair:
        for (x, y), c in pic.items():
            if hair[0] <= x <= hair[1] and y <= table.HAIR_Y and c in "Thb":
                pic[x, y] = "g" if c == "b" else "y"
    if look.outline:
        pic = lib.outline(pic, look)
    # the hardware shows 10 sprites per line and a Kong needs 4 of them: make sprites dearer until few enough are left
    price = look.sprite_cost
    while True:
        sprites = lib.cover(pic, look, 40, price)
        rows = [y + r for _, y, _, _ in sprites for r in range(16)]
        if max(map(rows.count, rows)) <= look.line or price > 200:
            break
        price *= 1.1 if look.strong else 1.4
    if look.last is not None:
        sprites.sort(key=lambda s: s[2] == look.last)            # the hardware drops the last ones of a full line
    tiles, offs, three = lib.encode(sprites, look)
    return {"tiles": tiles.hex(), "offsets": offs.hex(), "three": three, "sprites": len(sprites)}


def hand_positions():
    """{(bank, anim): [(x, y)]}: where each Kong's hands hold something, per frame (the game's Zones tables: one byte
    per frame, 128 = 0)."""
    addr = {}
    with open(os.path.join(lib.HERE, "..", "..", "..", "symbols", "us.sym")) as f:
        for line in f:
            m = re.match(r"([0-9A-F]{8}) (g(?:Diddy|Dixie)Zones\w+)", line)
            if m:
                addr[m[2]] = int(m[1], 16) - 0x08000000
    out = {}
    for bank, kong, sets in ((0, "Diddy", {"A": 18, "B": 19, "C": 20}), (1, "Dixie", {"A": 18, "B": 19, "C": 20, "D": 21})):
        for s, anim in sets.items():
            x, y = addr["g%sZones%sX" % (kong, s)], addr["g%sZones%sY" % (kong, s)]
            out[bank, anim] = [(gba.d[x + i] - 128, gba.d[y + i] - 128) for i in range(y - x)]
    return out


def hitbox_rows():
    """[(name, half width, half height, x, y)]"""
    rows = []
    base = 0x543898                                              # gHitboxDefs: left, right, top, bottom
    for name, v in table.HITBOXES.items():
        if isinstance(v, str):
            continue
        if isinstance(v, int):
            le, ri, to, bo = struct.unpack_from("<4h", gba.d, base + 8 * v)
            h = (bo - to + 1) // 2
            v = (max(1, round((ri - le) * 5 / 12)), h, (ri + le) // 2, bo - h)
        rows.append((name,) + tuple(v))
    return rows


def write(path, text):
    """Only when it changes, so that make does not build everything again."""
    data = text if isinstance(text, bytes) else text.encode()
    if not os.path.exists(path) or open(path, "rb").read() != data:
        with open(path, "wb") as f:
            f.write(data)


def list_names(path):
    """The table for docs/sprites.md: names, palettes and hitboxes. Needs no ROM."""
    rows = ["| GBA class (bank) | Group: scripts (frames) | Palette | Hitbox | Notes |", "|---|---|---|---|---|"]
    for g in table.GROUPS:
        names, boxes, seen = [], [], set()
        for sname, text in g.scripts.items():
            ops = parse(g, text)
            new = {a for op, a in ops if op == "frame"} - seen
            seen |= new
            names.append("`%s`%s" % (sname, " (%d)" % len(new) if new else ""))
            boxes += [a for op, a in ops if op == "h" and a not in boxes]
        rows.append("| %s (%d) | **%s**: %s | %s | %s | %s |" % (
            g.cls or "-", g.bank, g.name, ", ".join(names), "`%s`" % g.own if g.own else "any",
            ", ".join("`%s`" % b for b in boxes) or "-", g.note))
    with open(path) as f:
        text = f.read()
    a, b = "<!-- names -->\n", "<!-- end of names -->"
    i, j = text.index(a) + len(a), text.index(b)
    with open(path, "w") as f:
        f.write(text[:i] + "\n".join(rows) + "\n" + text[j:])


def main():
    global gba, dkl2
    if sys.argv[1] == "--list":
        return list_names(sys.argv[2])
    out = sys.argv[1]
    cache = os.path.join(out, "cache")
    os.makedirs(cache, exist_ok=True)
    gba = lib.Gba()
    if sys.argv[2:]:
        dkl2 = shell_dkl2.Rom(sys.argv[2])
        for g in table.GROUPS:
            g.use_land2()
    hands = hand_positions()

    # 1. read the scripts, and name each different frame after the script that shows it first
    frames = {}                                                  # (group name, layers) -> frame record
    order = []
    scripts = []
    code = open(os.path.join(lib.HERE, "sprites_lib.py"), "rb").read()
    jobs = []
    for g in table.GROUPS:
        look = look_of(g)
        used = {}
        for sname, text in g.scripts.items():
            ops = parse(g, text)
            scripts.append((g, sname, ops))
            for i, (op, arg) in enumerate(ops):
                if op != "frame" or isinstance(arg, str):
                    continue
                if arg not in used:
                    used[arg] = sum(1 for f in order if f["group"] == g.name and f["script"] == sname) + 1
                    rec = {"group": g.name, "script": sname, "label": "Frame_Dkc2_%s_%s_%d" % (g.name, sname, used[arg]),
                           "layers": [list(x) for x in arg], "palettes": names_of(g)}
                    frames[g.name, arg] = rec
                    order.append(rec)
                    layers = [(layer_pixels(la), la[0]) for la in arg]
                    if g.part:
                        layers = [({k: v for k, v in px.items() if g.part[0] <= k[0] < g.part[1]}, name) for px, name in layers]
                    letters = {b: g.letters_of(b) for _, b in layers if b not in ("art", "land", "cut")}
                    hair = table.HAIR.get(arg[0][:3])
                    key = hashlib.sha1(code + repr((g.name, hair, key_of(look, layers, letters), sorted((b, s, sorted(w.items())) for b, (s, w)
                                       in letters.items()), [(sorted(p.items()), b) for p, b in layers])).encode()).hexdigest()
                    rec["key"] = key
                    if not os.path.exists(os.path.join(cache, key)):
                        jobs.append((key, (layers, look, letters, hair)))
    if jobs:
        print("sprites: %d of %d frames to make" % (len(jobs), len(order)), flush=True)
        with multiprocessing.Pool(max(1, min(3, os.cpu_count() or 1))) as pool:
            for (key, _), res in zip(jobs, pool.imap(make_frame, [j for _, j in jobs], 8)):
                with open(os.path.join(cache, key), "w") as f:
                    json.dump(res, f)
    keep = {f["key"] for f in order}
    for name in os.listdir(cache):
        if name not in keep and not jobs == []:
            os.remove(os.path.join(cache, name))

    # 2. pack tiles and offset lists into the banks, big frames first
    data = {}                                                    # (tiles, offsets) -> (bank, tile offset, list offset)
    for f in order:
        f.update(json.load(open(os.path.join(cache, f["key"]))))
        data[f["tiles"], f["offsets"]] = None
    room = {b: 0x4000 for b in DATA_BANKS}
    content = {b: [] for b in DATA_BANKS}
    for t, o in sorted(data, key=lambda d: -len(d[0])):
        size = (len(t) + len(o)) // 2
        bank = next((b for b in DATA_BANKS if room[b] >= size), None)
        if bank is None:
            sys.exit("sprites: the %d banks are full" % len(DATA_BANKS))
        room[bank] -= size
        content[bank].append((t, o))
    asm = ["; Made by dkc2/tools/sprites_convert.py: tiles and offset lists of the DKC2 sprites\n"]
    for b in DATA_BANKS:
        blob = bytearray()
        for t, o in content[b]:
            data[t, o] = [b, len(blob)]
            blob += bytes.fromhex(t)
        for t, o in content[b]:
            data[t, o].append(len(blob))
            blob += bytes.fromhex(o)
        write(os.path.join(out, "bank_%02x.bin" % b), bytes(blob))
        if blob:
            asm.append('SECTION "DKC2 sprites $%02x", ROMX[$4000], BANK[$%02x]\n\tINCBIN "%s/bank_%02x.bin"\n' % (b, b, out, b))
    write(os.path.join(out, "data.asm"), "\n".join(asm))

    # 3. headers. Bit 7 of the tile count: three bytes per sprite in the list; bit 6: two
    same = {}                                                    # frames that came out alike share a header
    for f in order:
        same.setdefault((f["tiles"], f["offsets"], f["three"]), []).append(f)
    if len(same) > sum(HEADER_SPOTS) + MORE_HEADERS:
        sys.exit("sprites: %d frames, but there is room for %d headers" % (len(same), sum(HEADER_SPOTS) + MORE_HEADERS))
    heads = []
    for alike in same.values():
        f = alike[0]
        b, t, o = data[f["tiles"], f["offsets"]]
        n = len(f["tiles"]) // 32
        assert n, f["label"]
        if len(heads) < sum(HEADER_SPOTS):
            names = "".join("%s::\n" % g["label"] for g in alike)
        else:
            names = ".h%d:\n" % len(heads) + "".join("\tDEF %s EQU .h%d + $8000\n\tEXPORT %s\n" % (g["label"], len(heads), g["label"])
                                                    for g in alike)
        heads.append(names + "\tdw $%04x, $%04x\n\tdb $%02x, $%02x\n" % (
                     0x4000 + t, 0x4000 + o, n | (0x80 if f["three"] else 0x40), b))
    for i, spot in enumerate(HEADER_SPOTS):
        part, heads = heads[:spot], heads[spot:]
        if i == 0:
            part += ["\tds 6\n"] * (spot - len(part))
        write(os.path.join(out, "frames_%d.inc" % (i + 1)), "; Made by dkc2/tools/sprites_convert.py\n" + "".join(part))
    write(os.path.join(out, "frames_3.inc"), "; Made by dkc2/tools/sprites_convert.py\nDkc2_MoreFrames:\n" + "".join(heads))

    # 4. scripts
    text = ["; Made by dkc2/tools/sprites_convert.py"]
    for g, sname, ops in scripts:
        label = "AnimData_Dkc2_%s_%s" % (g.name, sname)
        text += ["", label + ":", "\tDEF Anim_Dkc2_%s_%s EQU %s + $8000\n\tEXPORT Anim_Dkc2_%s_%s" % (g.name, sname, label, g.name, sname)]
        held = False
        last = None
        loop = done = False
        final = None
        for op, arg in ops:
            if op == "loop":
                text.append(".loop:")
                loop = True
                last = None
            elif op == "s":
                text.append("\tanim_speed %s" % arg)
            elif op == "h":
                text.append("\tanim_hitbox HITBOX_DKC2_%s" % arg)
            elif op == "clear":
                text.append("\tanim_clear_flag")
            elif op == "flip":
                text.append("\tanim_xor_attr $20")
            elif op == "sfx":
                text.append("\tanim_sfx %d, $%02x" % tuple(arg))
            elif op == "pos":
                text.append("\tanim_var38 $%04x" % ((arg[1] & 255) << 8 | arg[0] & 255))
            elif op == "held":
                held = True
            elif op == "goto":
                text.append("\tanim_jump " + (arg[1:] if arg[0] == "=" else "Anim_Dkc2_%s_%s" % (g.name, arg)))
                done = True
            else:
                if isinstance(arg, str):
                    final = "\tanim_frame " + arg
                    text.append(final)
                    continue
                spots = hands.get(arg[0][:2], [])
                if held and arg[0][2] < len(spots):
                    x, y = spots[arg[0][2]]
                    pos = (y + FIRST_HAND & 255) << 8 | x & 255
                    if pos != last:
                        text.append("\tanim_var38 $%04x" % pos)
                        last = pos
                final = "\tanim_frame " + frames[g.name, arg]["label"]
                text.append(final)
        if not done:
            if not loop:
                text += [".loop:", final]
            text.append("\tanim_jump .loop + $8000")
    write(os.path.join(out, "anims.inc"), "\n".join(text) + "\n")

    # 5. hitboxes, palettes, constants
    rows = hitbox_rows()
    write(os.path.join(out, "hitboxes.inc"), "".join("\tdb %d, %d, %d, %d ; %d %s\n" % (w, h, x, y, FIRST_HITBOX + i, n)
                                                     for i, (n, w, h, x, y) in enumerate(rows)))
    text = ["; Made by dkc2/tools/sprites_convert.py"]
    text += ["DEF HITBOX_DKC2_%-20s EQU %d" % (r[0], FIRST_HITBOX + i) for i, r in enumerate(rows)]
    text += ["DEF HITBOX_DKC2_%-20s EQU %s" % (n, v[1:]) for n, v in table.HITBOXES.items() if isinstance(v, str)]
    text.append("DEF FIRST_HITBOX_DKC2 EQU %d" % FIRST_HITBOX)
    text += ["DEF PAL_DKC2_%-23s EQU $%02x" % (n, p[2]) for n, p in table.PALETTES.items()]
    if dkl2:
        text.append("DEF DKC2_LAND2 EQU 1                          ; there are Donkey Kong Land 2's pictures")
    write(os.path.join(out, "sprites.inc"), "\n".join(text) + "\n")
    shown = {} if dkl2 else table.TWO_ROMS
    text = ["; Made by dkc2/tools/sprites_convert.py", "MACRO dkc2_obj_palette"]
    for i, n in enumerate(table.OURS):
        letters, first, num = table.PALETTES[n]
        cols = [(0, 0, 0), first] + [shown.get(c) or table.COLOURS[c] for c in letters[1:]]
        text.append("\t%s \\1 == $%02x ; %s\n\t\trgb %s" % ("IF" if i == 0 else "ELIF", num, n,
                    ", ".join("%d, %d, %d" % c for c in cols)))
    text += ["\tELSE\n\t\tFAIL \"not a DKC2 object palette\"\n\tENDC", "ENDM"]
    write(os.path.join(out, "palettes.inc"), "\n".join(text) + "\n")

    with open(os.path.join(out, "frames.json"), "w") as f:
        json.dump({"frames": order, "scripts": [[g.name, s, [[op, a] for op, a in ops]] for g, s, ops in scripts],
                   "colours": shown}, f)
    used = sum(0x4000 - r for r in room.values())
    print("sprites: %d frames, %d headers, %d scripts, %.0f of %d KB" % (len(order), len(same), len(scripts), used / 1024, 16 * len(DATA_BANKS)))


if __name__ == "__main__":
    main()
