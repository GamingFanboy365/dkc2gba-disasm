"""World maps for the engine of the first game: records, places, paths, picture and the small sprites on them.

A map is one row of MAPS with three separate inputs, so that another source can be put in for any of them:
  picture(rom)  a Pillow image
  nodes(rom)    {node number: (x, y)}, the middle of a place, in pixels of that picture
  paths(rom)    [(node a, node b, [(x, y), ...])], the points between the two, from a to b
`areas`, if there, paints it anew with a few materials (shell_paint.py). `crop` cuts the picture and `columns` is its width on the GBC in tiles; height, positions and steps follow from them.

Writes maps.inc (bank 5: records, WorldMapLocations, WorldMapMoves, WorldMapArrows, paths), mapN.pal/.map/.tiles and
map_obj.tiles/.pal.
"""
import itertools
import math
import struct

import numpy as np
from PIL import Image

import shell_dkl2
import shell_gba
import shell_icons
import shell_paint as paint
import shell_screen as sc
import shell_text
from shell_title import obj_tiles

ROWS = 18                           # of a picture that is as high as the screen; 32 at most, the background has no more
NAME_LINES = 20                     # the name of the place stands over the map; its sprites begin below, as in the first game
STEP = 13                           # pixels between two points of a path (the Kong takes 16 frames for each step)
# numbers of the places, as in dkc2/shell_places.inc: a level has its own number
MAP_WORLDS, MAP_FLIGHTS, MAP_SHOPS, LOCATIONS = 0x30, 0x38, 0x40, 0x68

# --- GBA map rooms ----------------------------------------------------------------------------------------------------
PATH_RECORD = struct.Struct("<8h")  # 0, x, y, node (-1: only a point), up to four linked records


def gba_records(rom, resource):
    raw = rom.ar.load(7, resource)
    n, = struct.unpack_from("<H", raw)
    out, at = [], 2
    for _ in range(n):
        if raw[at]:                                     # 12 bytes: the way that the roller coaster takes; not counted
            at += 12
        else:
            out.append(PATH_RECORD.unpack_from(raw, at))
            at += 16
    return out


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


# The GBA paints this sky and sea green, with clouds and waves that are paler the more red they have. Here they are blue, as over
# the levels and in the pictures of Donkey Kong Land 2: colours for shares of red in green
SKY = (0.29, (112, 184, 255)), (0.95, (255, 255, 255))
SEA = (0.40, (16, 120, 184)), (0.67, (48, 184, 216)), (0.80, (184, 244, 255))
COLD_SKY = (0.10, (40, 80, 160)), (0.72, (176, 208, 240))


def blue(img, sky, sea=None, horizon=None):
    a = np.asarray(img).astype(float)
    share = a[..., 0] / np.maximum(a[..., 1], 1)
    out = a.copy()
    lines = np.arange(a.shape[0])[:, None] < (a.shape[0] if horizon is None else horizon)
    for where, ramp in ((lines, sky), (~lines, sea)):
        if ramp:
            for k in range(3):
                made = np.interp(share, [r for r, _ in ramp], [c[k] for _, c in ramp])
                out[..., k] = np.where(where, made, out[..., k])
    return Image.fromarray(out.astype(np.uint8), "RGBA")


def castle_picture(rom, room, size, sky, skip=()):
    layers, back = shell_gba.room_layers(rom, room)
    img = Image.new("RGBA", size, back + (255,))
    for _, n, im in reversed(layers):
        if n not in skip:
            img.alpha_composite((blue(im, sky) if n == 2 else im).crop((0, 0) + size))
    return img.convert("RGB")


ISLAND_X = 252                      # sea to the left of the island, so that it stands in the middle


HORIZON = 640


def island_picture(rom):
    layers, back = shell_gba.room_layers(rom, 64)
    img = Image.new("RGBA", (1080, 984), back + (255,))
    for _, n, im in reversed(layers):
        if n == 3:                                          # sky and sea, repeating every 256 pixels
            im = blue(im, SKY, SEA, HORIZON)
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
CRANKY, FUNKY, WRINKLY, SWANKY, KLUBBA = range(5)
LEAVE = 7                                                   # the Lost World's bridge: back to the kiosk where he paid
SHOP_TYPES = 0, 1, 2, 3, 10                                 # wLevel in a shop: 4 to 9 are the first game's
FLY_FROM = "fly"                                            # a place that is not on the source map
SIDE = True                                                 # a side way is not the one taken by itself after a level

# places, in the order in which they open: node, type, what (a level's number, a world's number, a shop)[, SIDE].
MAPS = {
    0: dict(picture=island_picture, nodes=island_nodes, paths=island_paths, extra={},
            moved={6: (ISLAND_X + 233, 110)},               # out from under the name
            crop=(212, 6, 812, 966), columns=20, rows=32, gamma=1.25, saturation=0.95, detail=5,
            places=[(0, WORLD, 1), (1, WORLD, 2), (2, WORLD, 3), (3, WORLD, 4), (4, WORLD, 5), (5, WORLD, 6),
                    (6, WORLD, 7)]),
    1: dict(picture=ship_picture, nodes=gba_nodes(7), paths=gba_paths(7),
            extra={FLY_FROM: (490, 300, 0)},                # beside node 0
            moved={8: (233, 95)},                           # Funky: out from under the name
            crop=(0, 0, 720, 480), columns=27, gamma=1.35, saturation=1.2,
            places=[(FLY_FROM, FLIGHT, 0, SIDE),
                    (0, LEVEL, 0x21),                       # Pirate Panic
                    (1, LEVEL, 0x01),                       # Mainbrace Mayhem
                    (2, SHOP, CRANKY),
                    (3, LEVEL, 0x04),                       # Gangplank Galley
                    (4, SHOP, WRINKLY, SIDE),
                    (5, LEVEL, 0x13),                       # Lockjaw's Locker
                    (6, SHOP, SWANKY, SIDE),
                    (7, LEVEL, 0x03),                       # Topsail Trouble
                    (8, SHOP, FUNKY),
                    (9, LEVEL, 0x23)]),                     # Krow's Nest
    2: dict(picture=lambda rom: shell_gba.room_picture(rom, 57), nodes=gba_nodes(8), paths=gba_paths(8),
            extra={FLY_FROM: (400, 392, 0)},
            moved={5: (367, 212)},                          # Wrinkly: ten sprites a line
            crop=(0, 0, 635, 408), columns=28, gamma=1.3, fit=paint.fit,
            areas=[((paint.ROCK, paint.LAVA), ()),
                   ((paint.WALL,), [(0, 0), (224, 0), (224, 75), (195, 60), (176, 34), (166, 62), (82, 62), (50, 58),
                                    (46, 44), (30, 42), (0, 42)]),
                   ((paint.WOOD, paint.ROCK), [(168, 34), (180, 34), (212, 54), (224, 54), (224, 100), (208, 90),
                                               (196, 66), (168, 70)])],
            places=[(FLY_FROM, FLIGHT, 0, SIDE),
                    (0, LEVEL, 0x0C),                       # Hot-Head Hop
                    (1, SHOP, SWANKY),
                    (2, LEVEL, 0x10),                       # Kannon's Klaim
                    (3, SHOP, FUNKY),
                    (4, LEVEL, 0x05),                       # Lava Lagoon
                    (5, SHOP, WRINKLY, SIDE),
                    (6, LEVEL, 0x0E),                       # Red-Hot Ride
                    (7, SHOP, CRANKY, SIDE),
                    (8, LEVEL, 0x15),                       # Squawks's Shaft
                    (9, LEVEL, 0x24),                       # Kleever's Kiln
                    (10, SHOP, KLUBBA)]),
    3: dict(picture=lambda rom: shell_gba.room_picture(rom, 58), nodes=gba_nodes(9), paths=gba_paths(9),
            extra={FLY_FROM: (430, 408, 0)},
            moved={2: (42, 240), 3: (337, 105), 10: (228, 181), 11: (428, 208)},
                                                            # Funky: out from under the name; the rest: ten sprites a line
            crop=(0, 0, 672, 432), columns=28, gamma=1.0, fit=paint.fit,
            areas=[((paint.MARSH, paint.TREES, paint.WOOD, paint.ROOF), ()),
                   ((paint.MARSH, paint.WOOD), [(97, 72), (124, 72), (124, 110), (97, 110)]),       # Swanky's barrel
                   ((paint.MARSH[1:],), [(0, 132), (26, 132), (26, 144), (0, 144)])],
            places=[(FLY_FROM, FLIGHT, 0, SIDE),
                    (0, LEVEL, 0x06),                       # Barrel Bayou
                    (1, LEVEL, 0x07),                       # Glimmer's Galleon
                    (2, SHOP, WRINKLY),
                    (3, SHOP, FUNKY),
                    (4, LEVEL, 0x08),                       # Krockhead Klamber
                    (5, SHOP, CRANKY),
                    (6, SHOP, KLUBBA),
                    (7, LEVEL, 0x09),                       # Rattle Battle
                    (8, LEVEL, 0x0A),                       # Slime Climb
                    (9, SHOP, SWANKY),
                    (10, LEVEL, 0x0D),                      # Bramble Blast
                    (11, LEVEL, 0x25)]),                    # Kudgel's Kontest
    4: dict(picture=lambda rom: shell_gba.room_picture(rom, 59), nodes=gba_nodes(10), paths=gba_paths(10),
            extra={FLY_FROM: (70, 250, 0)},
            moved={4: (322, 84), 5: (538, 116), 9: (457, 330)},          # out from under the name; Klubba: ten sprites a line
            crop=(0, 0, 600, 408), columns=27, gamma=1.0, saturation=1.1,
            places=[(FLY_FROM, FLIGHT, 0, SIDE),
                    (0, LEVEL, 0x02),                       # Hornet Hole
                    (1, SHOP, WRINKLY),
                    (2, LEVEL, 0x0F),                       # Target Terror
                    (3, LEVEL, 0x11),                       # Bramble Scramble
                    (4, SHOP, FUNKY),
                    (5, LEVEL, 0x12),                       # Rickety Race
                    (6, SHOP, CRANKY),
                    (7, SHOP, SWANKY),
                    (8, LEVEL, 0x14),                       # Mudhole Marsh
                    (9, SHOP, KLUBBA, SIDE),
                    (10, LEVEL, 0x16),                      # Rambi Rumble
                    (11, LEVEL, 0x26)]),                    # King Zing Sting
    5: dict(picture=lambda rom: shell_gba.room_picture(rom, 60, skip=(3,)), nodes=gba_nodes(11), paths=gba_paths(11),
            extra={FLY_FROM: (660, 150, 0)}, moved={10: (17, 110), 8: (310, 100)},      # out from under the name
            crop=(0, 0, 696, 408), columns=28, gamma=1.0, saturation=1.1, name_lines=28,     # Parrot Chute Panic: three
            places=[(FLY_FROM, FLIGHT, 0, SIDE),
                    (0, LEVEL, 0x17),                       # Ghostly Grove
                    (1, SHOP, CRANKY),
                    (2, LEVEL, 0x18),                       # Haunted Hall
                    (3, LEVEL, 0x19),                       # Gusty Glade
                    (4, SHOP, WRINKLY, SIDE),
                    (5, SHOP, SWANKY),
                    (6, LEVEL, 0x1A),                       # Parrot Chute Panic
                    (7, SHOP, KLUBBA),
                    (8, SHOP, FUNKY),
                    (9, LEVEL, 0x1B),                       # Web Woods
                    (10, LEVEL, 0x27)]),                    # Kreepy Krow
    6: dict(picture=lambda rom: castle_picture(rom, 61, (480, 696), COLD_SKY), nodes=gba_nodes(12),
            paths=gba_paths(12), extra={FLY_FROM: (316, 676, 0)}, moved={11: (311, 90), 10: (230, 128), 5: (113, 330), 7: (190, 226)},
            crop=(0, 0, 480, 696), columns=20, rows=25, gamma=1.0, saturation=1.1,
            places=[(FLY_FROM, FLIGHT, 0, SIDE),
                    (0, LEVEL, 0x1C),                       # Arctic Abyss
                    (1, SHOP, KLUBBA, SIDE),
                    (2, SHOP, CRANKY, SIDE),
                    (3, LEVEL, 0x1E),                       # Castle Crush
                    (4, LEVEL, 0x1F),                       # Clapper's Cavern
                    (5, SHOP, WRINKLY, SIDE),
                    (6, LEVEL, 0x1D),                       # Windy Well
                    (7, LEVEL, 0x20),                       # Chain Link Chamber
                    (8, SHOP, FUNKY),
                    (9, LEVEL, 0x22),                       # Toxic Tower
                    (11, LEVEL, 0x28),                      # Stronghold Showdown
                    (10, SHOP, SWANKY, SIDE)]),
    7: dict(picture=lambda rom: castle_picture(rom, 62, (408, 480), SKY, skip=(3,)), nodes=gba_nodes(13),
            paths=gba_paths(13), extra={FLY_FROM: (268, 474, 0)}, moved={},
            crop=(0, 0, 408, 480), columns=20, rows=24, gamma=1.0, saturation=1.1,      # the haze that dims it is left out
            places=[(FLY_FROM, FLIGHT, 0, SIDE),
                    (0, LEVEL, 0x2A),                       # Screech's Sprint
                    (2, SHOP, FUNKY, SIDE),
                    (1, SHOP, WRINKLY),
                    (3, LEVEL, 0x29)]),                     # K. Rool Duel
    # Its places are a ring round the island, in no order: each is there when Klubba was paid for it (WorldMap_LostWorld)
    8: dict(picture=lambda rom: shell_gba.room_picture(rom, 63, size=(648, 384)), nodes=gba_nodes(14), paths=gba_paths(14),
            extra={}, moved={2: (199, 296)}, crop=(0, 0, 648, 384), columns=28, gamma=1.0, saturation=1.1, ring=(7, 0), off_ring=(1,),
            places=[(0, LEAVE, 0),
                    (1, LEVEL, 0x0B, SIDE),                 # Krocodile Kore
                    (2, SHOP, CRANKY),
                    (3, LEVEL, 0x2B),                       # Jungle Jinx
                    (4, LEVEL, 0x2E),                       # Fiery Furnace
                    (5, LEVEL, 0x2C),                       # Black Ice Battle
                    (6, LEVEL, 0x2D),                       # Klobber Karnage
                    (7, LEVEL, 0x2F)]),                     # Animal Antics
}


def places(number, open_levels):
    """[(node, location, type, argument, number of the name, side way)] of a map; what is not open yet is shut."""
    first = lambda world: next((p[2] for p in MAPS[world]["places"] if p[1] == LEVEL), 0) if world in MAPS else 0
    out = []
    for node, kind, what, *side in MAPS[number]["places"]:
        side = bool(side)
        if kind == LEVEL:
            place = what, LEVEL if what in open_levels else CLOSED, what, shell_text.level_name(what, what in open_levels)
        elif kind == WORLD:
            is_open = first(what) in open_levels
            place = (MAP_WORLDS + what - 1, WORLD if is_open else CLOSED, first(what),
                     shell_text.world_name(what, is_open))
        elif kind == LEAVE:
            place = MAP_SHOPS + 5 * (number - 1) + KLUBBA, CLOSED, 0xFF, shell_text.LEAVE_NAME
        elif kind == FLIGHT:
            place = MAP_FLIGHTS + number - 1, FLIGHT, MAP_WORLDS + number - 1, shell_text.world_name(number, True)
        else:
            place = MAP_SHOPS + 5 * (number - 1) + what, SHOP, SHOP_TYPES[what], shell_text.SHOP_NAMES + what
        out.append((node, *place, side))
    return out


# With the player's Donkey Kong Land 2 its pictures, coloured, take the place of the GBA's; the ways are the same, as
# straight lines. Its Krem Cauldron is no world of this game: Crocodile Cauldron keeps the picture above.
def dkl2(world, nodes, ways, rows=ROWS, extra=None):
    return dict(picture=lambda rom: shell_dkl2.picture(rom.dkl2, world), fit=paint.fit, nodes=lambda rom: nodes,
                paths=lambda rom: [(a, b, points) for a, b, *points in ways], extra=extra or {}, moved={}, crop=(0, 0, 160, rows * 8), columns=20, rows=rows,
                gamma=1, saturation=1)


DKL2_MAPS = {
    0: dkl2(0, {0: (143, 182), 1: (116, 222), 2: (68, 230), 3: (64, 172), 4: (74, 126), 5: (76, 84), 6: (75, 32)},
            [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6)], rows=32),
    1: dkl2(1, {0: (19, 79), 1: (63, 42), 2: (64, 76), 3: (64, 109), 4: (24, 128), 5: (110, 130), 6: (144, 120),
                7: (110, 93), 8: (136, 60), 9: (109, 46)},
            [(0, 1), (1, 2), (2, 3), (3, 4), (3, 5), (5, 6), (5, 7), (7, 8), (8, 9)], extra={FLY_FROM: (20, 102, 0)}),
    # up at the hives, along the roller coaster, down over the ponds and back to the hives; three rows less than there are,
    # or the names would stand over the sign's letters
    4: dkl2(3, {0: (138, 166), 1: (142, 128), 2: (122, 92), 3: (72, 54), 4: (28, 36), 5: (20, 84), 6: (24, 128),
                7: (48, 142), 8: (40, 164), 9: (16, 184), 10: (70, 184), 11: (92, 154)},
            [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 7), (7, 8), (8, 9), (8, 10), (10, 11)],
            extra={FLY_FROM: (112, 184, 0)}, rows=24),
    # along the lower way to the right, up to the hives and back through the trees to the crow's nest
    5: dkl2(4, {0: (14, 98), 1: (40, 130), 2: (62, 110), 3: (90, 130), 4: (106, 100), 5: (130, 124), 6: (134, 68),
                7: (106, 48), 8: (84, 78), 9: (58, 60), 10: (24, 40)},
            [(0, 1), (1, 2), (2, 3), (3, 4), (3, 5), (5, 6), (6, 7), (7, 8), (8, 9), (9, 10)],
            extra={FLY_FROM: (14, 130, 0)}),
    # up from the sea into the crocodiles' mouths, through the gate and up the tower
    6: dkl2(5, {0: (28, 224), 1: (10, 196), 2: (36, 174), 3: (98, 242), 4: (136, 224), 5: (150, 194), 6: (110, 204),
                7: (98, 174), 8: (66, 150), 9: (92, 118), 11: (96, 84), 10: (118, 60)},
            [(0, 1), (0, 2), (0, 3), (3, 4), (4, 5), (4, 6), (6, 7), (7, 8), (8, 9), (9, 11), (11, 10)],
            extra={FLY_FROM: (10, 246, 0)}, rows=32),
    # from the brambles to the tower and up to the ship
    7: dkl2(7, {0: (100, 130), 1: (24, 92), 2: (146, 130), 3: (98, 72)}, [(0, 1), (0, 2), (1, 3)],
            extra={FLY_FROM: (62, 134, 0)}),
    8: dkl2(6, {0: (80, 130), 1: (76, 92), 2: (44, 110), 3: (14, 126), 4: (50, 66), 5: (131, 52), 6: (142, 84), 7: (122, 110)},
            [(0, 1), (0, 2), (2, 3), (3, 4, (16, 92)), (4, 5), (5, 6), (6, 7), (7, 0)]),
}
BUTTONS = ((4, (3, 4, 5)), (0, (7, 0, 1)), (6, (5, 6, 7)), (2, (1, 2, 3)))   # down, up, left, right: arrow directions


def convert(rom, number, m):
    x0, y0, x1, y1 = m["crop"]
    img = m["picture"](rom).crop(m["crop"])
    size = m["columns"] * 8, m.get("rows", ROWS) * 8
    kx, ky = size[0] / (x1 - x0), size[1] / (y1 - y0)
    if "areas" in m:
        small = paint.snap(img, size, m["gamma"], m["areas"])
    else:
        small = sc.prepare(img, size, gamma=m["gamma"], saturation=m["saturation"])
    whole = small.convert("RGB")
    on_map = lambda p: ((p[0] - x0) * kx, (p[1] - y0) * ky)
    nodes = dict(m["nodes"](rom))
    nodes.update(m.get("moved", {}))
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
    ring = m.get("ring", ())                                # the way that closes it: last place, first
    for node, location, *_ in m["places"]:
        parents = [n for n in index if (n, node) in links and (n not in side or n == FLY_FROM)
                   and (node, n) != ring]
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
    if ring:
        steps = []
        for x, y in resample([nodes[ring[0]]] + links[ring] + [nodes[ring[1]]])[1:-1]:
            steps.append(len(listed))
            listed.append((x, y, 0))
        routes.append((*ring, steps))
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


PASS = 254                          # in a way: on from here if this place is not there (WorldMap_NextStep)


def round_ways(m, routes, index, location):
    """The ways of a map whose places stand in a ring: twice round, each way, with a label at every place, so that he goes
    on past those that are not there. The ways off the ring are as elsewhere."""
    label = lambda a, b: "WorldMapPath_%02x_%02x::" % (location[a], location[b])
    legs = {(a, b): steps for a, b, steps in routes}
    legs.update({(b, a): steps[::-1] for a, b, steps in routes})
    ring = [m["ring"][1]]
    while ring[-1] != m["ring"][0]:
        ring.append(next(b for a, b, _ in routes if a == ring[-1] and b not in m["off_ring"]))
    lines = []
    for order in ring, ring[::-1]:
        around = list(zip(order, order[1:] + order[:1]))
        for i, (a, b) in enumerate(around * 2):
            if i < len(around):
                lines.append(label(a, b))
            lines.append("\tdb " + ", ".join(map(str, legs[a, b] + [index[b], PASS])))
        lines.append("\tdb 255")
    for (a, b), steps in legs.items():
        if a in m["off_ring"] or b in m["off_ring"]:
            lines.append("%s\n\tdb %s" % (label(a, b), ", ".join(map(str, steps + [index[b], 255]))))
    return lines


HEADS = {CRANKY: ((-8, 2),), FUNKY: ((-8, 2), (0, 2)), WRINKLY: ((-8, 3),), SWANKY: ((-8, 2),), KLUBBA: ((-8, 2),)}
ARROW_LINES = -16, -12, -4, -4, 0, -4, -4, -12


def check_sprites(number, size, source, listed, index, arrows):
    """What the Game Boy shows: ten sprites on a line and forty in all, wherever the Kong stands (the names are apart from
    them). As WorldMap_DrawSprites draws them: (first line from the middle of the place, sprites side by side)."""
    for here, *_ in source:
        x, y, *_ = listed[index[here]]
        left = min(max(x - 80, 0), size[0] - 160)
        top = min(max(y - 76, 0), size[1] - 144)
        lines, count = [0] * 400, 0
        put = [(y - 8, 3)] + [(y + ARROW_LINES[d], 1) for d in range(8) if arrows[here] >> d & 1]
        for node, kind, what, *_ in source:
            if kind == LEAVE:
                kind, what = SHOP, KLUBBA
            u, v, *_ = listed[index[node]]
            if left - 8 < u < left + 168 and top - 8 < v < top + 152 and kind != FLIGHT and node != here:
                put += [(v + line, n) for line, n in (HEADS[what] if kind == SHOP else ((-8, 3),))]
        for first, n in put:
            count += n
            for line in range(round(first) + 20, round(first) + 36):
                lines[line] += n
        if max(lines) > 10 or count > 40:
            print("map %d, node %s: %d sprites, %d on line %d" % (number, here, count, max(lines), lines.index(max(lines)) - 20))


def direction(a, b):
    """0 up, then clockwise in eighths; and the exact angle in the same unit."""
    turn = math.atan2(b[0] - a[0], a[1] - b[1]) / (math.pi / 4) % 8
    return round(turn) % 8, turn


def buttons(ways):
    """For down, up, left and right the way that it takes: first one button for each way, as near to its direction as can
    be, then the buttons that are left take what is near them. ways: (direction, exact angle, label, ...)"""
    apart = lambda way, button: min(abs(way[1] - BUTTONS[button][0]), 8 - abs(way[1] - BUTTONS[button][0]))
    own = min(itertools.permutations(range(4), len(ways)),
              key=lambda got: sum(apart(way, b) ** 2 for way, b in zip(ways, got)))
    out = [0] * 4
    for b, (_, near) in enumerate(BUTTONS):
        best = [(apart(way, b), way[2]) for way in ways if way[0] in near]
        out[b] = min(best)[1] if best else 0
    for way, b in zip(ways, own):
        out[b] = way[2]
    return out


def fit(whole, m):
    detail = np.asarray(whole, float).mean(2).reshape(whole.height // 8, 8, -1, 8).std((1, 3))
    return sc.fit(whole, dither=0.35, max_tiles=512, weight=np.where(detail > 22, m.get("detail", 1), 1))


def build(rom, base, out, open_levels):
    made = {}
    asm = ["; Made by dkc2/tools/shell_maps.py"]
    locations = [(0, 0, 0, 0)] * LOCATIONS
    names = [0] * LOCATIONS
    moves = [[0] * 4 for _ in range(LOCATIONS)]
    forward = [0] * LOCATIONS
    arrows = [(0, 0, 0, 0)] * LOCATIONS
    path_lines = []
    for number, m in MAPS.items():
        if rom.dkl2:
            m = {**m, **DKL2_MAPS.get(number, {})}
        m = {**m, "places": places(number, open_levels)}
        whole, listed, index, routes = convert(rom, number, m)
        if len(listed) > 63:
            raise SystemExit("map %d: %d points, the engine counts to 63" % (number, len(listed)))
        if "fit" in m:
            s = m["fit"](whole)
        else:
            s = fit(whole, m)
        rows, w = s.shape
        out("map%d.map" % number, bytes([w, rows]) + bytes(k & 255 for k, _ in s.map)
            + bytes(at | (k >> 8) << 3 for k, at in s.map))
        out("map%d.pal" % number, s.palette_bytes())
        out("map%d.tiles" % number, s.tile_bytes())
        made["map%d" % number] = whole, s.image()

        asm += ["WorldMap_%d::" % number, "\tdb %d, %d" % (w * 8 - 160, rows * 8 - 144),
                "\tdw WorldMapMarkers_%d, ShellMap%dColumns, WorldMapList_%d, ShellMap%dPalettes, ShellMap%dTiles"
                % (number, number, m.get("name_lines", NAME_LINES), number, number),
                "\tdb BANK(ShellMap%dTiles)" % number,
                "WorldMapMarkers_%d::                              ; x + 8, y, location" % number]
        for x, y, location in listed:
            asm.append("\tdb LOW(%d), HIGH(%d), %d, $%02x" % (round(x) + 8, round(x) + 8, round(y), location))
        asm.append("\tdb $ff, $ff, $ff, $ff")

        place = {p[0]: p for p in m["places"]}
        ways = {n: [] for n in place}                       # (direction, angle, path label, leads on, side way)
        for a, b, steps in routes:
            for frm, to, seq, on in ((a, b, steps, True), (b, a, steps[::-1], False)):
                label = "WorldMapPath_%02x_%02x" % (place[frm][1], place[to][1])
                if "ring" not in m:
                    path_lines.append("%s::\n\tdb %s" % (label, ", ".join(map(str, seq + [index[to], 255]))))
                first = listed[(seq + [index[to]])[0]]
                d, angle = direction(listed[index[frm]], first)
                ways[frm].append((d, angle, label, on, place[to][5]))
        if "ring" in m:
            path_lines += round_ways(m, routes, index, {n: p[1] for n, p in place.items()})
        for node, location, kind, arg, name, side in m["places"]:
            locations[location] = number, index[node], kind, arg
            names[location] = name
            dirs = [d for d, *_ in ways[node]]
            if len(set(dirs)) != len(dirs):
                raise SystemExit("map %d: two ways leave location $%02x in the same direction" % (number, location))
            moves[location] = buttons(ways[node])
            bits = lambda ok: sum(1 << d for d, _, label, on, _ in ways[node] if ok(label, on))
            flight = tuple("_%02x" % p[1] for p in m["places"] if p[2] == FLIGHT) or "-"     # only open while flying
            back = bits(lambda label, on: not on and not label.endswith(flight))
            every = bits(lambda label, on: not label.endswith(flight))
            arrows[location] = every, back if kind != SHOP else every, bits(lambda label, on: True), 0
            if kind == CLOSED and arg == 0xFF:              # without the way to Krocodile Kore
                arrows[location] = every, bits(lambda label, on: not label.endswith("_0b")), every, 0
            onward = [label for *_, label, on, s in ways[node] if on and not s]
            forward[location] = onward[0] if onward and "ring" not in m and kind in (LEVEL, WORLD) else 0

        check_sprites(number, whole.size, MAPS[number]["places"], listed, index,
                      {p[0]: arrows[p[1]][0] for p in m["places"]})

    asm += ["; below the names the map's own sprites"]
    asm += ["WorldMapList_%d::\n\tdb %d, 0, HIGH(wObjectFreeList), $ff" % (n, n)
            for n in sorted({m.get("name_lines", NAME_LINES) for m in MAPS.values()})]
    asm += ["WorldMapLocations::                               ; map, node, type, argument"]
    asm += ["\tdb %d, %d, %d, $%02x ; location $%02x" % (*row, i) for i, row in enumerate(locations)]
    asm += ["WorldMapLocationNames::"] + ["\tdb $%02x ; location $%02x" % (v, i) for i, v in enumerate(names)]
    asm += ["WorldMapTable::", "\tdw " + ", ".join("WorldMap_%d" % n for n in MAPS),
            "WorldMapMoves::                                   ; down, up, left, right"]
    asm += ["\tdw %s ; location $%02x" % (", ".join(map(str, row)), i) for i, row in enumerate(moves)]
    asm += ["WorldMapWaysOn::                                  ; walked by itself after a first clear"]
    asm += ["\tdw %s" % v for v in forward]
    asm += ["WorldMapArrows::                                  ; cleared, not cleared, flying"]
    asm += ["\tdb $%02x, $%02x, $%02x, %d ; location $%02x" % (*row, i) for i, row in enumerate(arrows)]
    asm += path_lines
    out("maps.inc", "\n".join(asm) + "\n")
    tiles, colours = sprites(rom, base)
    out("map_obj.tiles", tiles)
    out("map_obj.pal", colours)
    return made


# --- sprites ----------------------------------------------------------------------------------------------------------
GYROCOPTER = 81                      # animation bank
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


# behind the name of a level whose DK coin was found (dkc2/coins.asm); 1 black, 2 gold, 3 white
DK_COIN = """
.111111.
12233221
12322321
13222231
12222221
12322321
12233221
.111111."""


def coin_tile():
    return b"".join(sc._pack(np.array([[0 if c == "." else int(c) for c in line] for line in DK_COIN.split()])))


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


def sprites(rom, base):
    """The order that AnimateWorldMapTiles reads: four groups of eight frames, four of four; then the still tiles from
    $40 on: arrows, copter, and the still parts of the heads. A frame is 16 x 16."""
    moving, still = shell_icons.tiles(base)
    plane, _ = obj_tiles(cells(rom, GYROCOPTER, (0,), size=(24, 16), scale=0.6), np.array(TEXT_PALETTE, float))
    still = arrow_tiles() + plane + still
    if len(still) != 0x200:
        raise SystemExit("the DK coin's tile is not $60 any more (dkc2/objects.inc, MAP_TILE_DKCOIN)")
    return moving + still + coin_tile(), shell_icons.palettes(base, TEXT_PALETTE)
