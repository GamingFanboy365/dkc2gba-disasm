"""The game over screen, and the shops' rooms with their keepers as full screens: the GBA room at 2/3 above, black for the text box below.

Writes NAME.pal (128 bytes: 8 background palettes, then the greys that fade the text in at the edges of its box), .map
and .tiles for each row of SHOPS.
"""
import struct

import numpy as np
from PIL import Image, ImageChops, ImageFilter

import shell_gba
import shell_keepers
import shell_kiosk
import shell_kollege
import shell_paint
import shell_screen as sc
import sprites_table
from shell_title import screen_map

HEIGHT = 104                        # lines of the picture: 156 at 2/3
OUTLINE = 20, 8, 4
MAX_TILES = 384                     # the font takes the last 128 of the 512

# room, animation bank of the keeper, where he stands (from the room's list of actors), brightness, and whether the GBA
# mirrors him (NpcCranky_Init and the others do when bit 0 of the placement's flags is clear): he looks at who comes in
LAYERS = {230: 231, 242: 243}       # Wrinkly's shawl and book, Klubba's club: drawn with them, on the same point
POSE = {230: (0, 15), 242: (1, 0)}  # animation and frame: she reads her book, he does not swing the club
SHOPS = {
    "cranky": (51, 226, (160, 141), 1.1, True),
    "wrinkly": (52, 230, (42, 129), 1.0, False),
    "swanky": (156, 234, (29, 127), 1.15, False),
    "funky": (54, 251, (182, 108), 1.2, True),
    "klubba": (53, 242, (154, 113), 1.25, True),
}

FIRST_GAMES = {"cranky": (52, 53, 54), "funky": (48, 1, 1)}         # sprites and palettes (bank $80) of the first game
DKL2_ROOMS = {"klubba": shell_kiosk, "wrinkly": shell_kollege}       # when there is that ROM


def picture(rom, room, bank, at, gamma, mirrored, keeper_too=True):
    img = shell_gba.room_picture(rom, room).crop((0, 0, 240, 156))
    whole = Image.new("RGB", (160, 144))
    whole.paste(sc.prepare(img, (160, HEIGHT), gamma=gamma, saturation=1.15), (0, 0))
    if not keeper_too:
        return whole, np.ones((18, 20), int)
    pose = POSE.get(bank, (0, 0))
    keeper, origin = shell_gba.sprite_frame(rom, bank, *pose)       # at full size, so that he can be made out
    if bank in LAYERS:
        more, o = shell_gba.sprite_frame(rom, LAYERS[bank], *pose)
        l, t = max(origin[0], o[0]), max(origin[1], o[1])
        both = Image.new("RGBA", (l + max(keeper.width - origin[0], more.width - o[0]),
                                  t + max(keeper.height - origin[1], more.height - o[1])))
        both.alpha_composite(more, (l - o[0], t - o[1]))
        both.alpha_composite(keeper, (l - origin[0], t - origin[1]))
        keeper, origin = both, (l, t)
    if mirrored:
        keeper, origin = keeper.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (keeper.width - origin[0], origin[1])
    x = min(max(at[0] * 2 // 3 - origin[0], 2), 158 - keeper.width)
    y = min(at[1] * 2 // 3 - origin[1] + 8, HEIGHT - 2 - keeper.height)
    mask = Image.new("L", whole.size)
    mask.paste(keeper.getchannel("A"), (x, y))
    edge = ImageChops.subtract(mask.filter(ImageFilter.MaxFilter(3)), mask)     # a dark line around him, or he is lost
    edge.paste(0, (0, HEIGHT, 160, 144))
    whole.paste(OUTLINE, (0, 0), edge)
    whole.paste(keeper, (x, y), keeper)
    cover = np.asarray(mask, float).reshape(18, 8, 20, 8).mean((1, 3))
    return whole, np.where(cover > 20, 60, 1)               # his colours count more


def game_over(rom):
    """The room's picture is 240 x 216 above empty space, so all of it fits; the words are a layer of their own."""
    layers = {n: im for _, n, im in shell_gba.room_layers(rom, 183)[0]}
    img = layers[0].crop((0, 112, 240, 328))
    img.alpha_composite(layers[1].crop((0, 0, 240, 48)), (0, 6))
    return sc.prepare(img.convert("RGB"), (160, 144), gamma=1.0, saturation=1.1)


def build(rom, base, out):
    made = {}
    greys = b"".join(struct.pack("<H", v * 0x421) for v in (8, 16, 24, 31)) + bytes(56)
    for name, row in SHOPS.items():
        if name in DKL2_ROOMS and rom.dkl2:
            source = DKL2_ROOMS[name]
            img = Image.new("RGB", (160, 144))
            img.paste(source.room(rom.dkl2))
            if name == "klubba":
                s = shell_keepers.build(rom.dkl2, name, out, img, source.WEIGHT)
            else:
                shell_keepers.build(rom.dkl2, name, out)
                s = shell_paint.fit(img, source.WEIGHT)
        else:
            if name in shell_keepers.KEEPERS:
                shell_keepers.build(None, name, out)
            img, weight = picture(rom, *row, keeper_too=name not in FIRST_GAMES)
            s = sc.fit(img, dither=0.2, max_tiles=MAX_TILES, weight=weight)
        out(name + ".pal", s.palette_bytes() + greys)
        out(name + ".map", screen_map(s))
        out(name + ".tiles", s.tile_bytes())
        made[name] = img, s.image()
    colours = b"".join(base.d[0x80 * 0x4000 + 8 * n:][:8] for n in (0, 1, 2))     # the first game's
    letters, first, _ = sprites_table.PALETTES["PINK"]
    pink = [(0, 0, 0), first] + [sprites_table.COLOURS[c] for c in letters[1:]]
    out("kongs.pal", colours + b"".join(struct.pack("<H", r | g << 5 | b << 10) for r, g, b in pink))
    for name, numbers in FIRST_GAMES.items():
        out(name + "_keeper.pal", b"".join(base.d[0x80 * 0x4000 + 8 * n:][:8] for n in numbers))
    img = game_over(rom)
    s = sc.fit(img, dither=0.4, max_tiles=512)
    out("gameover.pal", s.palette_bytes() + bytes(64))
    out("gameover.map", screen_map(s))
    out("gameover.tiles", s.tile_bytes())
    made["gameover"] = img, s.image()
    return made
