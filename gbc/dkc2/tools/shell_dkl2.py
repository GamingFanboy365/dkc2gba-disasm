"""World maps from Donkey Kong Land 2 (Game Boy), coloured for the GBC.

The ROM is optional. Its pictures have four shades and no colours, so the colours are ours: the background is found by
filling it in from the sky's and the sea's edges, everything else is one of a few materials by the areas in PICTURES.
The colours of the materials follow DKC2's own maps on the GBA, with the few strong colours for each tile that the GBC
version of the first game has.
"""
import hashlib
import itertools

import numpy as np
from PIL import Image, ImageDraw

import shell_screen as sc

SHA1 = "89cc4f01653a6105ee5c00e10fc65aa1437fd320"
WORLD_TABLE = 0x02, 0x77AD              # for each map: far pointers (high byte first) to tiles and to the tile map
HUFFMAN_TREE, HUFFMAN_ROOT = 0x3D00, 0xFE


class Rom:
    def __init__(self, path):
        with open(path, "rb") as f:
            self.data = f.read()
        if hashlib.sha1(self.data).hexdigest() != SHA1:
            raise SystemExit("%s is not Donkey Kong Land 2 (USA, Europe), SHA-1 %s" % (path, SHA1))

    def far(self, bank, addr):
        """Offset in the ROM of what a far pointer at bank:addr points to."""
        b, high, low = self.data[bank * 0x4000 + addr - 0x4000:][:3]
        return b * 0x4000 + (high << 8 | low) - 0x4000

    def tiles(self, at):
        """Huffman codes, high bit first, with one tree for the whole game; the first byte is the number of tiles."""
        tree = self.data[HUFFMAN_TREE:HUFFMAN_TREE + 0x300]
        size, at, out, node = (self.data[at] or 256) * 16, at + 1, bytearray(), HUFFMAN_ROOT
        while len(out) < size:
            for shift in range(7, -1, -1):
                one = self.data[at] >> shift & 1
                node, inner = tree[node + 0x100 * one], tree[node + 0x200] & (0x80 if one else 0x08)
                if not inner:
                    out.append(node)
                    node = HUFFMAN_ROOT
            at += 1
        return bytes(out[:size])

    def cells(self, at):
        """Width, height and tile numbers: the last number again, one less, one more, or a new one."""
        width, height = self.data[at:at + 2]
        stream = (self.data[k] >> i & 1 for k in range(at + 2, len(self.data)) for i in range(8))
        value, out = 1, []
        for _ in range(width * height):
            code = next(stream), next(stream)
            value = {(0, 0): value, (0, 1): value - 1, (1, 0): value + 1}.get(code, value) & 0xFF
            if code == (1, 1):
                value = sum(next(stream) << i for i in range(8))
            out.append(value)
        return np.array(out).reshape(height, width)

    def shades(self, world):
        """The whole picture as numbers from 0 (white) to 3 (black). The game shows its tiles inverted (BGP $1b)."""
        bank, addr = WORLD_TABLE
        raw = np.frombuffer(self.tiles(self.far(bank, addr + 6 * world)), np.uint8).reshape(-1, 8, 2)
        bits = np.unpackbits(raw, axis=2, bitorder="big").reshape(len(raw), 8, 2, 8)
        tiles = bits[:, :, 0] + 2 * bits[:, :, 1]
        cells = self.cells(self.far(bank, addr + 6 * world + 3))
        return 3 - tiles[cells].transpose(0, 2, 1, 3).reshape(cells.shape[0] * 8, -1)


# material: colours for white, light grey, dark grey and black
SKY = (128, 196, 255), (88, 160, 240), (72, 136, 216), (56, 112, 192)
SEA = (200, 252, 255), (48, 192, 216), (24, 144, 192), (16, 104, 160)
WOOD = (255, 232, 160), (240, 160, 56), (168, 84, 24), (88, 40, 16)
ROPE = (255, 240, 200), (216, 168, 104), (152, 92, 40), (88, 40, 16)
ROCK = (248, 236, 200), (192, 176, 136), (136, 112, 84), (72, 52, 40)
GREEN = (216, 240, 104), (112, 200, 56), (40, 136, 40), (16, 72, 32)
LAVA = (255, 224, 88), (248, 136, 32), (192, 48, 16), (88, 24, 16)

# number of the picture: horizon, height of sky to add on top, pixels of the smallest thing that is
# no cloud or wave, material of everything, areas of others (later ones win)
PICTURES = {
    0: dict(horizon=160, sky=0, least=150, material=ROCK, areas=[
        (GREEN, [(44, 112), (101, 112), (104, 136), (44, 136)]),
        (GREEN, [(20, 136), (44, 136), (40, 170), (20, 170)]),
        (GREEN, [(88, 136), (106, 136), (106, 170), (80, 170)]),
        (GREEN, [(28, 176), (97, 176), (92, 222), (64, 212), (32, 208)]),
        (GREEN, [(3, 198), (16, 198), (16, 220), (3, 220)]),
        (LAVA, [(43, 136), (86, 136), (84, 152), (48, 152)]),
        (WOOD, [(16, 208), (48, 208), (72, 216), (92, 222), (97, 224), (94, 246), (70, 246), (44, 238), (43, 224), (16, 224)]),
        (LAVA, [(96, 192), (113, 192), (136, 192), (152, 232), (134, 247), (106, 247), (96, 236)]),
        (WOOD, [(128, 164), (159, 164), (159, 194), (130, 194)]),
    ]),
    1: dict(horizon=64, sky=16, least=400, material=WOOD, areas=[
        (ROPE, [(0, 0), (160, 0), (160, 64), (110, 80), (88, 76), (96, 40), (48, 30), (44, 40), (0, 48)]),
    ]),
}


def fill(open_, seeds):
    """Everything in open_ that hangs together with a seed, corners too."""
    got = open_ & seeds
    while True:
        p = np.pad(got, 1)
        more = open_ & (p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
                        | p[:-2, :-2] | p[:-2, 2:] | p[2:, :-2] | p[2:, 2:])
        if (more == got).all():
            return got
        got = more


def islands(mask, least):
    """The parts of mask with at least so many pixels; the rest are clouds and waves."""
    left, keep = mask.copy(), np.zeros_like(mask)
    while left.any():
        seed = np.zeros_like(mask)
        seed.flat[left.argmax()] = True
        part = fill(left, seed)
        if part.sum() >= least:
            keep |= part
        left &= ~part
    return keep


def picture(rom, world):
    p = PICTURES[world]
    s = rom.shades(world)
    if p["sky"]:                        # the sky's own top once more above it
        s = np.vstack([s[:p["sky"]], s])
    height, width = s.shape
    y = np.arange(height)[:, None] + np.zeros(width, int) - p["sky"]
    sky = y < p["horizon"]
    edge = np.zeros_like(sky)
    edge[0], edge[-1], edge[:, 0], edge[:, -1] = True, True, True, True
    empty = fill(sky & (s == 0), edge & sky) | fill(~sky & (s == 1), edge & ~sky)
    back = ~islands(~empty, p["least"])
    material = Image.new("L", (width, height), 0)
    draw = ImageDraw.Draw(material)
    for i, (_, area) in enumerate(p["areas"], 1):
        draw.polygon([(a, b + p["sky"]) for a, b in area], fill=i)
    ramps = np.array([p["material"]] + [m for m, _ in p["areas"]] + [SKY, SEA], np.uint8)
    which = np.where(back, np.where(sky, len(ramps) - 2, len(ramps) - 1), np.asarray(material))
    return Image.fromarray(ramps[which, s])


def fit(img):
    """The best eight sets of four of the picture's own colours, so that nothing is mixed: one set after the other, then
    each once more against the other seven until nothing gets better."""
    a = np.asarray(img, int)
    colours, index = np.unique(a.reshape(-1, 3), axis=0, return_inverse=True)
    height, width = a.shape[0] // 8, a.shape[1] // 8
    tiles = index.reshape(height, 8, width, 8).transpose(0, 2, 1, 3).reshape(-1, 64)
    count = np.stack([(tiles == c).sum(1) for c in range(len(colours))], 1)
    apart = ((colours[:, None] - colours[None]) ** 2).sum(-1)
    sets = np.array(list(itertools.combinations(range(len(colours)), 4)))
    error = count @ apart[:, sets].min(2)                       # tile, set
    chosen, best = [], np.full(len(tiles), 1 << 40)
    for _ in range(8):
        chosen.append(np.minimum(best[:, None], error).sum(0).argmin())
        best = np.minimum(best, error[:, chosen[-1]])
    last = None
    while last != chosen:
        last = list(chosen)
        for k in range(8):
            rest = error[:, chosen[:k] + chosen[k + 1:]].min(1)
            chosen[k] = np.minimum(rest[:, None], error).sum(0).argmin()
    which = error[:, chosen].argmin(1).reshape(height, width)
    pal = colours[sets[chosen]] * 31 / 255
    order = pal.sum(2).argsort(1)[:, ::-1]
    pal = np.take_along_axis(pal, order[..., None], 1).round()
    return sc.Screen(pal, sc._pack(sc._draw(a * 31 / 255, pal, which, 0)), which, (height, width), 512)
