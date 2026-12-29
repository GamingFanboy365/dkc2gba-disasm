"""The small sprites on the world maps, in the first game's style.

Diddy (head and walk), Cranky, Funky and the Kremling are the first game's own, read from the player's DKC GBC ROM with
its palettes. Dixie, Wrinkly, Swanky and Klubba are drawn here to go with them: a dark outline, flat colours.
"""
import numpy as np

BANK = 0x41
SETS = dict(diddy=0x4820, diddy_walk=0x4C20, cranky=0x4E20, funky=0x5020, kremling=0x5120)    # frames of 4 tiles
FUNKY_BLACK, KREMLING_JAW = (0x5340, 4), (0x5320, 2)                                           # still parts: tiles
PALETTES = 0x5380
DIXIE_PALETTE = 7                                                                             # the ship's in the first game
DIXIE_COLOURS = (4, 1, 0), (31, 12, 12), (31, 27, 3)                                          # dark, skin, hair

# k dark, s skin, y hair, p pink (a sprite of its own on top, with Funky's palette)
DIXIE = """
......kkkkkk....
....kkppppppk...
...kppppppppppk.
..kpppppppppppk.
..kkkppppppppk..
..kyykkkkkkkk...
.kyyykksskssk...
kyyykksksskssk..
kyyyksssssssskk.
kyykkssssssssssk
kyykkssssssssssk
.kyykkssssssssk.
.kyyk.kskkkkkk..
..kkk..kssssk...
........kkkk....
................"""
DIXIE_TALKS = """
......kkkkkk....
....kkppppppk...
...kppppppppppk.
..kpppppppppppk.
..kkkppppppppk..
..kyykkkkkkkk...
.kyyykksskssk...
kyyykksksskssk..
kyyyksssssssskk.
kyykkssssssssssk
kyykkssssssssssk
.kyykkssssssssk.
.kyyk.kskkkkkk..
..kkk.kskkkkk...
......kkssssk...
........kkkk...."""
WALK_BODY = """
..........kkkk..
.........kppppk.
.........kpppppk
........kkkkkkk.
.......yyksksk..
........kksssss.
.........kkssss.
.........kkkss..
........kppkk...
.......kkppkks..
.......kkppk.s..
.......kkkkk....""".split()
TAILS = ["""
.kkk............
kyyykk..........
.kyyyykkk.......
..kkyyyyyyk.....
....kkkyyk......""".split(), """
................
..kkk...........
kkyyykkk........
kyyyyyyyyyk.....
.kkkkkyyk.......""".split()]
LEGS = ["......kkkkkk....|.....kk...kk....|.....ss....sss..".split("|"),
        "......kkkkk.....|......kk.kk.....|......sss.ss....".split("|"),
        ".......kkkk.....|........kkk.....|........sss.....".split("|"),
        "......kkkkk.....|.....kk..kk.....|.....ss..sss....".split("|")]

# k black, s skin, w white
WRINKLY = """
.....kkkkkk.....
...kkwwwwwwkk...
..kwwwwwwwwwwk..
.kwwwwwwkkkwwk..
.kwwwwkksssskk..
kwwwwkssssssk...
kwwwkkkkkkkkkkk.
kwwwkskwwkkwwkk.
kwwkssskwwkkwwk.
.kwksssskkkskkk.
.kkksssssssssssk
..kkssssssssssk.
..kwkssssssssk..
...kkksskkkkk...
.....kkssssk....
.......kkkk....."""
WRINKLY_TALKS = """
.....kkkkkk.....
...kkwwwwwwkk...
..kwwwwwwwwwwk..
.kwwwwwwkkkwwk..
.kwwwwkksssskk..
kwwwwkssssssk...
kwwwkkkkkkkkkkk.
kwwwkskwwkkwwkk.
kwwkssskwwkkwwk.
.kwksssskkkskkk.
.kkksssssssssssk
..kkssssssssssk.
..kwkskkkkkkkk..
...kkkskkkkk....
.....kksssssk...
.......kkkkk...."""
SWANKY = """
....kkkkkkkk....
..kkkkkkkkkkkk..
.kkkkwwwwkkkkkk.
.kkkwkkkkkkkkkk.
.kkkkkkssskkkk..
.kkksssssssssk..
.kskskkwskkwsk..
.ksskskkwskkwk..
..kksssssssssk..
..kkssssssssssk.
..kksssssssssssk
..kkskwwwwwwwwk.
...kkskwwwwwwk..
...kkssskkkkk...
....kkssssssk...
......kkkkkk...."""
# k black, g green, w white
KLUBBA = """
................
.....kk..kk.....
....kwwkkwwk....
...kgwkggwkgk...
..kgggggggggggk.
.kggggggggggggk.
kgggkggggggkgggk
kggggggggggggggk
kgkkkkkkkkkkkkgk
kgkwkkwkkwkkwkgk
kgkkkkkkkkkkkkgk
.kgkwkkwkkwkkgk.
.kggkkkkkkkkggk.
..kkggggggggkk..
....kkkkkkkk....
................"""


def drawing(text, colours):
    """Tiles of the letters in `colours` (for the numbers 1, 2, 3); all other pixels are clear."""
    rows = text if isinstance(text, list) else text.split()
    if len(rows) != 16 or any(len(r) != 16 for r in rows):
        raise SystemExit("an icon is not 16 x 16: %s" % [len(r) for r in rows])
    num = np.array([[colours.find(c) + 1 if c != "." and c in colours else 0 for c in r] for r in rows])
    out = bytearray()
    for x in (0, 8):
        for r in num[:, x:x + 8]:
            out += bytes(int("".join(str(int(v) >> b & 1) for v in r), 2) for b in (0, 1))
    return bytes(out)


def walk(frame):
    rows = [list(r) for r in WALK_BODY + ["." * 16] * 4]
    for y, r in enumerate(TAILS[frame // 2 % 2]):
        for x, c in enumerate(r):
            if c != "." and rows[2 + y][x] == ".":
                rows[2 + y][x] = c
    for y, r in enumerate(LEGS[frame % 4]):
        rows[13 + y] = list(r)
    rows[12] = list(".......kkkkk....")
    return ["".join(r) for r in rows]


def tiles(base):
    """(the eight animated sets in the order of AnimateWorldMapTiles, the still tiles after the arrows and the copter)"""
    rare = lambda name, frames: base.at(BANK, SETS[name], frames * 64)
    dixie = [drawing(t, "ksy") for t in (DIXIE, DIXIE_TALKS)]
    wrinkly = [drawing(t, "ksw") for t in (WRINKLY, WRINKLY_TALKS)]
    moving = rare("diddy", 8) + b"".join(dixie[f in (2, 3, 6)] for f in range(8)) + rare("diddy_walk", 8)
    moving += b"".join(drawing(walk(f), "ksy") for f in range(8)) + rare("cranky", 4) + rare("funky", 4)
    moving += wrinkly[0] * 2 + wrinkly[1] + wrinkly[0] + rare("kremling", 4)
    still = b"".join(base.at(BANK, a, n * 16) for a, n in (FUNKY_BLACK, KREMLING_JAW))
    still += drawing(DIXIE, "\0p\0") + drawing(walk(0), "\0p\0")[32:]
    still += drawing(SWANKY, "ksw") + drawing(KLUBBA, "kgw")
    return moving, still


def palettes(base, text_palette):
    rgb = lambda c: int(c[0] | c[1] << 5 | c[2] << 10).to_bytes(2, "little")
    pal = [base.at(BANK, PALETTES + 8 * p, 8) for p in range(8)]
    pal[3] = bytes(2) + b"".join(map(rgb, text_palette))
    pal[DIXIE_PALETTE] = bytes(2) + b"".join(map(rgb, DIXIE_COLOURS))
    return b"".join(pal)
