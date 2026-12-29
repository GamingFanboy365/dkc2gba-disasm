"""World maps for the engine of the first game: records, places, paths, picture and the small sprites on them.

A map is one row of MAPS with three separate inputs, so that another source can be put in for any of them:
  picture(rom)  a Pillow image
  nodes(rom)    {node number: (x, y)}, the middle of a place, in pixels of that picture
  paths(rom)    [(node a, node b, [(x, y), ...])], the points between the two, from a to b
`crop` cuts the picture and `columns` is its width on the GBC in tiles; height, positions and steps follow from them.

Writes maps.inc (bank 5: records, WorldMapLocations, WorldMapMoves, WorldMapArrows, paths), mapN.pal/.map/.tiles and
map_obj.tiles/.pal.
"""
import math
import struct

import numpy as np
from PIL import Image

import shell_gba
import shell_screen as sc
from shell_title import obj_tiles, rgb555

BAND = 2                            # tile rows at the top that carry the name
ROWS = 18 - BAND
STEP = 13                           # pixels between two points of a path (the Kong takes 16 frames for each step)
LOCATIONS = 79

# --- GBA map rooms ----------------------------------------------------------------------------------------------------
PATH_RECORD = struct.Struct("<8h")  # 0, x, y, node (-1: only a point), up to four linked records


def gba_records(rom, resource):
    raw = rom.ar.load(7, resource)
    n, = struct.unpack_from("<H", raw)
    return [PATH_RECORD.unpack_from(raw, 2 + 16 * i) for i in range(n)]


def gba_nodes(resource):
    return lambda rom: {r[3]: (r[1], r[2]) for r in gba_records(rom, resource) if r[3] >= 0}


def gba_paths(resource):
    """(node, later node, points between them); a path may fork on its way."""
    def walk(rom):
        rec = gba_records(rom, resource)
        out = []

        def follow(start, last, at, points):
            if rec[at][3] >= 0:
                if rec[at][3] > start:
                    out.append((start, rec[at][3], points))
                return
            for k in rec[at][4:]:
                if k >= 0 and k != last:
                    follow(start, at, k, points + [rec[at][1:3]])

        for i, r in enumerate(rec):
            for link in r[4:] if r[3] >= 0 else ():
                if link >= 0:
                    follow(r[3], i, link, [])
        return out
    return walk


def ship_picture(rom):
    return shell_gba.room_picture(rom, 56).crop((0, 0, 720, 480))


ISLAND_X = 252                      # sea to the left of the island, so that it stands in the middle


def island_picture(rom):
    layers, back = shell_gba.room_layers(rom, 64)
    img = Image.new("RGBA", (1080, 984), back + (255,))
    for _, n, im in reversed(layers):
        if n == 3:                                          # sky and sea, repeating every 256 pixels
            for x in range(0, img.width, 256):
                img.alpha_composite(im.crop((0, 0, 256, im.height)), (x, 0))
        elif n != 2:                                        # layer 2: clouds in front
            img.alpha_composite(im, (ISLAND_X, 0))
    return img.convert("RGB")


def island_nodes(rom):
    return {n: (x + ISLAND_X, y) for n, (x, y) in gba_nodes(15)(rom).items()}


def island_paths(rom):
    return [(a, b, [(x + ISLAND_X, y) for x, y in p]) for a, b, p in gba_paths(15)(rom)]


# --- the maps ---------------------------------------------------------------------------------------------------------
LEVEL, WORLD, SHOP, FLIGHT, CLOSED = 1, 2, 4, 5, 6          # WorldMapLocations' types (6: see WorldMap_SetUpMarkers)
KLUBBA = 10                                                 # his shop type: 8, 9 and so on are the Kongs' sprites
FLY_FROM = "fly"                                            # a place that is not on the source map

# places, in the order in which they open: node, location, type, argument, number of the name (text group 15), side way
# (a side way is not the one taken by itself after a level).
MAPS = {
    0: dict(picture=island_picture, nodes=island_nodes, paths=island_paths, extra={},
            crop=(0, 6, 1080, 870), columns=20, gamma=1.25, saturation=0.95, detail=5,
            places=[(0, 0x2A, WORLD, 0x21, 0x22, False),
                    (1, 0x2B, WORLD, 0x0C, 0x23, False),
                    (2, 0x2C, CLOSED, 0, 0x24, False)]),
    1: dict(picture=ship_picture, nodes=gba_nodes(7), paths=gba_paths(7),
            extra={FLY_FROM: (490, 300, 0)},                # beside node 0
            crop=(0, 8, 720, 469), columns=25, gamma=1.35, saturation=1.2,
            places=[(FLY_FROM, 0x30, FLIGHT, 0x2A, 0x22, True),
                    (0, 0x21, LEVEL, 0x21, 0x21, False),    # Pirate Panic
                    (1, 0x01, LEVEL, 0x01, 0x01, False),    # Mainbrace Mayhem
                    (2, 0x3D, SHOP, 0, 0x2F, False),        # Cranky
                    (3, 0x04, LEVEL, 0x04, 0x04, False),    # Gangplank Galley
                    (4, 0x3F, SHOP, 2, 0x31, True),         # Wrinkly
                    (5, 0x13, LEVEL, 0x13, 0x13, False),    # Lockjaw's Locker
                    (6, 0x40, SHOP, 3, 0x32, True),         # Swanky
                    (7, 0x03, LEVEL, 0x03, 0x03, False),    # Topsail Trouble
                    (8, 0x3E, SHOP, 1, 0x30, False),        # Funky
                    (9, 0x36, LEVEL, 0x23, 0x28, False)]),  # Krow's Nest
    2: dict(picture=lambda rom: shell_gba.room_picture(rom, 57), nodes=gba_nodes(8), paths=gba_paths(8),
            extra={FLY_FROM: (400, 392, 0)},
            crop=(0, 0, 648, 408), columns=25, gamma=1.3, saturation=1.1,
            places=[(FLY_FROM, 0x31, FLIGHT, 0x2B, 0x23, True),
                    (0, 0x0C, LEVEL, 0x0C, 0x0C, False),    # Hot-Head Hop
                    (1, 0x44, SHOP, 3, 0x32, False),        # Swanky
                    (2, 0x10, LEVEL, 0x10, 0x10, False),    # Kannon's Klaim
                    (3, 0x42, SHOP, 1, 0x30, False),        # Funky
                    (4, 0x05, LEVEL, 0x05, 0x05, False),    # Lava Lagoon
                    (5, 0x43, SHOP, 2, 0x31, True),         # Wrinkly
                    (6, 0x0E, LEVEL, 0x0E, 0x0E, False),    # Red-Hot Ride
                    (7, 0x41, SHOP, 0, 0x2F, True),         # Cranky
                    (8, 0x15, LEVEL, 0x15, 0x15, False),    # Squawks's Shaft
                    (9, 0x37, LEVEL, 0x24, 0x29, False),    # Kleever's Kiln
                    (10, 0x45, SHOP, KLUBBA, 0x33, False)]),
}
BUTTONS = ((4, (3, 4, 5)), (0, (7, 0, 1)), (6, (5, 6, 7)), (2, (1, 2, 3)))   # down, up, left, right: arrow directions


def convert(rom, number, m):
    x0, y0, x1, y1 = m["crop"]
    img = m["picture"](rom).crop(m["crop"])
    w = m["columns"] * 8
    kx, ky = w / (x1 - x0), ROWS * 8 / (y1 - y0)
    small = sc.prepare(img, (w, ROWS * 8), gamma=m["gamma"], saturation=m["saturation"])
    whole = Image.new("RGB", (w, 144))
    whole.paste(small, (0, BAND * 8))
    on_map = lambda p: ((p[0] - x0) * kx, (p[1] - y0) * ky + BAND * 8)
    nodes = dict(m["nodes"](rom))
    paths = list(m["paths"](rom))
    for name, (x, y, beside) in m["extra"].items():
        nodes[name] = x, y
        paths.append((name, beside, []))
    nodes = {n: on_map(p) for n, p in nodes.items()}
    links = {}
    for a, b, pts in paths:
        pts = [on_map(p) for p in pts]
        links[a, b], links[b, a] = pts, pts[::-1]

    listed, index, routes = [], {}, []                      # (x, y, location); node -> number in the list
    side = [p[0] for p in m["places"] if p[5]]
    for node, location, *_ in m["places"]:
        parents = [n for n in index if (n, node) in links and (n not in side or n == FLY_FROM)]
        steps = []
        if index:
            if len(parents) != 1:
                raise SystemExit("map %d: node %s must lead on from exactly one earlier place" % (number, node))
            line = [nodes[parents[0]]] + links[parents[0], node] + [nodes[node]]
            for x, y in resample(line)[1:-1]:
                steps.append(len(listed))
                listed.append((x, y, 0))
        index[node] = len(listed)
        listed.append(nodes[node] + (location,))
        if parents:
            routes.append((parents[0], node, steps))
    return whole, listed, index, routes


def resample(line):
    lengths = [math.dist(a, b) for a, b in zip(line, line[1:])]
    total = sum(lengths)
    n = max(1, round(total / STEP))
    out, at, seg = [], 0.0, 0
    for i in range(n + 1):
        want = total * i / n
        while seg < len(lengths) - 1 and at + lengths[seg] < want:
            at += lengths[seg]
            seg += 1
        t = (want - at) / lengths[seg] if lengths[seg] else 0
        out.append(tuple(p + (q - p) * min(t, 1) for p, q in zip(line[seg], line[seg + 1])))
    return out


def direction(a, b):
    """0 up, then clockwise in eighths; and the exact angle in the same unit."""
    turn = math.atan2(b[0] - a[0], a[1] - b[1]) / (math.pi / 4) % 8
    return round(turn) % 8, turn


def build(rom, out):
    made = {}
    asm = ["; Made by dkc2/tools/shell_maps.py"]
    locations = [(0, 0, 0, 0)] * LOCATIONS
    names = [0] * LOCATIONS
    moves = [[0] * 4 for _ in range(LOCATIONS)]
    forward = [0] * LOCATIONS
    arrows = [(0, 0, 0, 0)] * LOCATIONS
    path_lines = []
    for number, m in MAPS.items():
        whole, listed, index, routes = convert(rom, number, m)
        detail = np.asarray(whole, float).mean(2).reshape(18, 8, -1, 8).std((1, 3))
        s = sc.fit(whole, dither=0.35, max_tiles=512, weight=np.where(detail > 22, m.get("detail", 1), 1))
        w = m["columns"]
        cells = [(s.map[y * w + x]) for x in range(w) for y in range(18)]
        columns = bytearray([32])
        for x in range(32):
            c = cells[min(x, w - 1) * 18:][:18]
            columns += bytes(k & 255 for k, _ in c) + bytes(at | (k >> 8) << 3 for k, at in c)
        out("map%d.map" % number, bytes(columns))
        out("map%d.pal" % number, s.palette_bytes())
        out("map%d.tiles" % number, s.tile_bytes())
        made["map%d" % number] = whole, s.image()

        asm += ["WorldMap_%d::" % number, "\tdb %d, 0" % (w * 8 - 160),
                "\tdw WorldMapMarkers_%d, ShellMap%dColumns, WorldMapList_0, ShellMap%dPalettes, ShellMap%dTiles"
                % ((number,) * 4),
                "\tdb BANK(ShellMap%dTiles)" % number,
                "WorldMapMarkers_%d::                              ; x, y, location" % number]
        for x, y, location in listed:
            asm.append("\tdb LOW(%d), HIGH(%d), %d, $%02x" % (round(x) + 8, round(x) + 8, round(y) + 16, location))
        asm.append("\tdb $ff, $ff, $ff, $ff")

        place = {p[0]: p for p in m["places"]}
        ways = {n: [] for n in place}                       # (direction, angle, path label, leads on, side way)
        for a, b, steps in routes:
            for frm, to, seq, on in ((a, b, steps, True), (b, a, steps[::-1], False)):
                label = "WorldMapPath_%02x_%02x" % (place[frm][1], place[to][1])
                path_lines.append("%s::\n\tdb %s" % (label, ", ".join(map(str, seq + [index[to], 255]))))
                first = listed[(seq + [index[to]])[0]]
                d, angle = direction(listed[index[frm]], first)
                ways[frm].append((d, angle, label, on, place[to][5]))
        for node, location, kind, arg, name, side in m["places"]:
            locations[location] = number, index[node], kind, arg
            names[location] = name
            dirs = [d for d, *_ in ways[node]]
            if len(set(dirs)) != len(dirs):
                raise SystemExit("map %d: two ways leave location $%02x in the same direction" % (number, location))
            for b, (middle, near) in enumerate(BUTTONS):
                best = [(min(abs(a - middle), 8 - abs(a - middle)), label) for d, a, label, *_ in ways[node] if d in near]
                moves[location][b] = min(best)[1] if best else 0
            bits = lambda ok: sum(1 << d for d, _, label, on, _ in ways[node] if ok(label, on))
            flight = tuple("_%02x" % p[1] for p in m["places"] if p[2] == FLIGHT) or "-"     # only open while flying
            back = bits(lambda label, on: not on and not label.endswith(flight))
            every = bits(lambda label, on: not label.endswith(flight))
            arrows[location] = every, back if kind != SHOP else every, bits(lambda label, on: True), 0
            onward = [label for *_, label, on, s in ways[node] if on and not s]
            forward[location] = onward[0] if onward and kind in (LEVEL, WORLD) else 0

    asm += ["WorldMapList_0::                                  ; below the names the map's own sprites",
            "\tdb %d, 0, HIGH(wObjectFreeList), $ff" % (BAND * 8),
            "\tds $491e - @", "WorldMapLocations::                               ; map, node, type, argument"]
    asm += ["\tdb %d, %d, %d, $%02x ; location $%02x" % (*row, i) for i, row in enumerate(locations)]
    asm += ["WorldMapLocationNames::"] + ["\tdb $%02x ; location $%02x" % (v, i) for i, v in enumerate(names)]
    asm += ["\tds $4aa9 - @", "WorldMapTable::", "\tdw " + ", ".join("WorldMap_%d" % n for n in MAPS), "\tds $4ab9 - @",
            "WorldMapMoves::                                   ; down, up, left, right"]
    asm += ["\tdw %s ; location $%02x" % (", ".join(map(str, row)), i) for i, row in enumerate(moves)]
    asm += ["WorldMapWaysOn::                                  ; walked by itself after a first clear"]
    asm += ["\tdw %s" % v for v in forward]
    asm += ["\tds $4dcf - @", "WorldMapArrows::                                  ; cleared, not cleared, flying"]
    asm += ["\tdb $%02x, $%02x, $%02x, %d ; location $%02x" % (*row, i) for i, row in enumerate(arrows)]
    asm += path_lines
    out("maps.inc", "\n".join(asm) + "\n")
    tiles, colours = sprites(rom)
    out("map_obj.tiles", tiles)
    out("map_obj.pal", colours)
    return made


# --- sprites ----------------------------------------------------------------------------------------------------------
DIDDY, DIXIE, CRANKY, FUNKY, WRINKLY, KREMLING, SWANKY, KLUBBA_HEAD = 174, 175, 176, 178, 180, 181, 182, 177      # animation banks
DIDDY_WALK, DIXIE_WALK, GYROCOPTER = 89, 90, 81
TEXT_PALETTE = [(0, 0, 0), (31, 22, 0), (31, 31, 31)]        # also the arrows and the gyrocopter

ARROWS = ["""
...22...
..2332..
.233332.
23333332
22233222
..2332..
..2222..
........""", """
.2222222
.2333332
..233332
.2333332
2333232.
23322.2.
.222....
........""", """
...22...
...232..
2222332.
23333332
23333332
2222332.
...232..
...22..."""]


def arrow_tiles():
    out = b""
    for text in ARROWS:
        rows = [[0 if c == "." else int(c) - 1 for c in line] for line in text.split()]
        rows = [[1 if v == 1 else 3 if v == 2 else 0 for v in r] for r in rows] + [[0] * 8] * 8
        out += b"".join(sc._pack(np.array(rows)))
    return out


def cells(rom, bank, frames, size=(16, 16), scale=2 / 3):
    """Frames side by side, each in a cell of its own, standing on its lower edge."""
    img = Image.new("RGBA", (size[0] * len(frames), size[1]))
    pics = [shell_gba.sprite_frame(rom, bank, 0, f) for f in frames]
    box = [min(-o[0] for _, o in pics), min(-o[1] for _, o in pics),
           max(p.width - o[0] for p, o in pics), max(p.height - o[1] for p, o in pics)]
    for i, (p, o) in enumerate(pics):
        full = Image.new("RGBA", (box[2] - box[0], box[3] - box[1]))
        full.alpha_composite(p, (-o[0] - box[0], -o[1] - box[1]))
        pics[i] = full
    used = [p.getbbox() for p in pics]
    l, t, r, b = (f(u[k] for u in used) for k, f in enumerate((min, min, max, max)))
    k = min(scale, size[0] / (r - l), size[1] / (b - t)) if scale < 1 else 1
    for i, p in enumerate(pics):
        p = p.crop((l, t, r, b))
        if k < 1:
            p = p.resize((round((r - l) * k), round((b - t) * k)), Image.LANCZOS)
        if p.width > size[0]:
            p = p.crop((p.width - size[0], 0, p.width, p.height))
        img.alpha_composite(p, (i * size[0] + (size[0] - p.width) // 2, max(0, size[1] - p.height)))
    return img


def beside(*pics):
    img = Image.new("RGBA", (sum(p.width for p in pics), 16))
    x = 0
    for p in pics:
        img.paste(p, (x, 0))
        x += p.width
    return img


def sprites(rom):
    """The order that AnimateWorldMapTiles reads: four groups of eight frames, four of four; then the fixed tiles from
    $40 on. A frame is 16 x 16."""
    heads = [cells(rom, DIDDY, (0, 1, 2, 3, 2, 1, 4, 5)), cells(rom, DIXIE, (0, 2, 3, 2, 0, 1, 0, 0)),
             cells(rom, DIDDY_WALK, (0, 1, 2, 1) * 2, scale=1), cells(rom, DIXIE_WALK, (0, 1, 2, 1) * 2, scale=1)]
    small = [cells(rom, b, (0, 1, 2, 3)) for b in (CRANKY, FUNKY, WRINKLY, KREMLING)]
    pal = [None] * 8
    pal[3] = TEXT_PALETTE
    data = {}

    def fitted(number, *pics):
        tiles, colours = obj_tiles(beside(*pics))
        pal[number] = colours[::-1]                          # dark to light, so that the font can use them as well
        out = bytearray(tiles)
        for i in range(0, len(out), 2):                      # colours 1 and 3 change places
            lo, hi = out[i], out[i + 1]
            out[i + 1] = hi & ~lo | lo & ~hi
        at = 0
        for p in pics:
            n = p.width // 8 * 32
            data[id(p)] = bytes(out[at:at + n])
            at += n

    fitted(0, heads[0], heads[2])
    fitted(1, heads[1], heads[3])
    swanky = cells(rom, SWANKY, (2,))
    klubba = cells(rom, KLUBBA_HEAD, (0,))
    for number, *p in ((2, small[0]), (4, small[1]), (6, small[2]), (5, small[3], klubba), (7, swanky)):
        fitted(number, *p)
    plane, _ = obj_tiles(cells(rom, GYROCOPTER, (0,), size=(24, 16), scale=0.6), np.array(TEXT_PALETTE, float))
    tiles = b"".join(data[id(p)] for p in heads + small)
    fixed = arrow_tiles() + plane + data[id(swanky)] + data[id(klubba)]
    colours = b"".join(bytes(2) + b"".join(map(rgb555, p)) for p in pal)
    return tiles + fixed, colours
