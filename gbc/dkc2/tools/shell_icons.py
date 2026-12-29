"""The small sprites on the world maps, in the first game's style.

Diddy (head and walk), Cranky, Funky and the Kremling are the first game's own, read from the player's DKC GBC ROM with
its palettes. The others follow the way those are made: a head turned to the right, brown fur shading round a bright
face, a broken dark outline, and a second layer of sprites for more colours. Dixie and Wrinkly have Diddy's face, with
its animation; what lies over it, Swanky and Klubba are drawn here.
"""
import numpy as np

BANK = 0x41
SETS = dict(diddy=0x4820, diddy_walk=0x4C20, cranky=0x4E20, funky=0x5020, kremling=0x5120)    # frames of 4 tiles
FUNKY_BLACK, KREMLING_JAW = (0x5340, 4), (0x5320, 2)                                           # still parts: tiles
PALETTES = 0x5380
HAIR_PALETTE = 7                                                                              # the ship's in the first game
HAIR = (31, 27, 3)                                                                            # Diddy's palette with it for skin

# In the drawings: b brown fur, d dark, s skin (these three are Diddy's palette); m beret, n its shade; y yellow hair;
# K black, W white. "," clears, "." keeps the pixel of Diddy's icon.
# A row of the screen shows ten sprites, all of it forty, so an icon is two sprites with palettes of their own, and only
# Dixie and Wrinkly have a third on top.
DIXIE = """
,,,,,,,ddddd,,,,
,,,,,ddmmmmmdd,,
,,,,ddmmmmmmmmd,
,,,dbbmmmmmmmnd,
,,,dddnnnnnnndd,
,,dy............
,dyyd...........
,dyyd...........
dyyd............
dyyd............
dyyyd...........
,dyyd...........
,dyyyd..........
,,dyyd..........
,,,dd...........
................"""
WALK = """
,,,,,,,,,,,,,,,,
,,,,,,,,,dddd,,,
,,,,,,,,dmmmmd,,
,dd,,,,dmmmmmmd,
dyyddddddnnmmnd,
,dyyyyyd........
,,ddyyd.........
,,,,dd..........
................
................
................
................
................
................
................
................"""
WRINKLY = """
,,,,,KKKKK,,,,,,
,,,KKWWWWWKK,,,,
,,KWWWsKWWWWK,,,
,KWWKsssbbKWWK,,
,KWKsKssbbbKWK,,
KWWKsKKsdbdbKK,,
KWKKKKKKKKKKK,,,
KWKs.KWWKWWK....
KWWK..KK.KK.....
,KWWK...........
,KWKs...........
,,KK............
................
................
................
................"""
SWANKY = """
,,,,KKKKKKKK,,,,
,,,KKKKKKKKKKK,,
,,KKKWWWKKKKKK,,
,,KKKKKKKKKKKKK,
,,KKKKKKKKKKKK,,
,,KsKKsssKKKKK,,
,KsKKsWKsWKsK,,,
,KsKsssssssKK,,,
,,KKsssKssKsK,,,
,,KsKsssssssKK,,
,,KKssssssssssK,
,,,KWWWWWWWWsK,,
,,,KsWWWWWWsKK,,
,,,KKssssssKK,,,
,,,,KKKssKKK,,,,
,,,,,,KKKK,,,,,,"""
KLUBBA = """
......kk...kk...
.....kggk.kggk..
....kkgggkgggk..
...kkgkkggkkgk..
..kkgggwkgwkgk..
..kkggggggggggk.
.kkgggggggkgkgk.
.kkggggggggggggk
.kkggggggggggggk
.kkgkwkkkkkkwkk.
.kkggwwkkkkwwgk.
..kkgggggggggggk
..kkkggggggggggk
...kkkggggggggk.
.....kkkkkkkkk..
................"""


def grid(tiles):
    """16 x 16 colour numbers of a frame: two sprites of 8 x 16."""
    bits = np.unpackbits(np.frombuffer(tiles, np.uint8).reshape(2, 16, 2), axis=2).reshape(2, 16, 2, 8)
    return np.hstack(list(bits[:, :, 0] + 2 * bits[:, :, 1]))


def pack(num):
    planes = [np.packbits(num >> b & 1, axis=1) for b in (0, 1)]
    return b"".join(np.stack([p[:, x] for p in planes], 1).tobytes() for x in (0, 1))


def drawing(text, face=None):
    """16 rows of 16 letters; "." is the pixel of `face`"""
    rows = text.split()
    if len(rows) != 16 or any(len(r) != 16 for r in rows):
        raise SystemExit("an icon is not 16 x 16: %s" % [len(r) for r in rows])
    return [[" bds"[face[y, x]] if c == "." and face is not None else c for x, c in enumerate(r)]
            for y, r in enumerate(rows)]


def sprite(rows, x, **colours):
    """Two tiles, from column x on; colours: the letters of each colour number, c1, c2, c3"""
    num = np.zeros((16, 16), np.uint8)
    for y, r in enumerate(rows):
        for i, c in enumerate(r[x:x + 8]):
            num[y, i] = next((k for k in (1, 2, 3) if c in colours.get("c%d" % k, "")), 0)
    return pack(num)[:32]


def tiles(base):
    """(the eight animated sets in the order of AnimateWorldMapTiles, the still tiles after the arrows and the copter)"""
    rare = lambda name, frames: base.at(BANK, SETS[name], frames * 64)
    frames = lambda name, order: [grid(rare(name, 8)[f * 64:f * 64 + 64]) for f in order]
    right = lambda d: sprite(d, 8, c1="b", c2="d", c3="s")
    dixie = [drawing(DIXIE, np.roll(g, 2, axis=1)) for g in frames("diddy", range(8))]
    walk = [drawing(WALK, g) for g in frames("diddy_walk", range(8))]
    wrinkly = [drawing(WRINKLY, g) for g in frames("diddy", (0, 1, 0, 6))]
    haired = lambda pics: b"".join(sprite(d, 0, c1="bs", c2="d", c3="y") + right(d) for d in pics)
    moving = rare("diddy", 8) + haired(dixie) + rare("diddy_walk", 8) + haired(walk) + rare("cranky", 4)
    moving += rare("funky", 4) + b"".join(sprite(d, 0, c1="Kdb", c2="s", c3="W") + right(d) for d in wrinkly)
    still = b"".join(base.at(BANK, a, n * 16) for a, n in (FUNKY_BLACK, KREMLING_JAW))
    still += sprite(dixie[0], 6, c2="m", c3="n") + sprite(walk[0], 7, c2="m", c3="n")
    still += sprite(wrinkly[0], 8, c1="K", c3="W")
    for text, colours in ((SWANKY, dict(c1="K", c2="s", c3="W")), (KLUBBA, dict(c1="k", c2="g", c3="w"))):
        still += sprite(drawing(text), 0, **colours) + sprite(drawing(text), 8, **colours)
    return moving + rare("kremling", 4), still


def palettes(base, text_palette):
    rgb = lambda c: int(c[0] | c[1] << 5 | c[2] << 10).to_bytes(2, "little")
    pal = [base.at(BANK, PALETTES + 8 * p, 8) for p in range(8)]
    pal[3] = bytes(2) + b"".join(map(rgb, text_palette))
    pal[HAIR_PALETTE] = pal[4][:6] + rgb(HAIR)
    return b"".join(pal)
