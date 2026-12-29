#!/usr/bin/env python3
"""Compose the game's sprites into finished pictures and animations.

    python3 tools/compose.py [--scale N] [baserom.gbc] [outdir]   (default gfx/composed)

Pictures are at the game's own size (one pixel per game pixel) unless
--scale N asks for bigger ones; tools/upscale.py makes 2x copies of
everything.

Writes, from your own ROM (nothing here is committed):

  animations/<Anim_...>.png and .gif
      every animation script of the main game (bank $04): its frames side by
      side in a strip, and a GIF that plays them with the script's own timing
      (anim_speed frames a step, at the Game Boy's 59.7 frames a second) and
      its flips (anim_xor_attr). Frames are placed relative to the object, as
      the game draws them, so they don't jump around. Colours are the
      frame's object palette where tools/frame_palettes.py knows it, gray
      otherwise.
  frontend/SpriteAnimNN.png
      the front end's sprite animations ($F0:5A24, FE_DrawSpriteAnim): every
      variant of each, composed from its tiles and layout, in a strip.
  fishing/FishingAnimNN.png
      Funky's Fishing's sprite animations ($52:41EE, Fishing_DrawAnimFrame):
      every frame of each, in a strip.
  worldmap/WorldMapMetaspriteNN.png and .gif
      the world map's metasprites ($05:4022, WorldMap_DrawMetasprite), with
      the tiles the map loads into sprite VRAM and its object palettes
      ($41:5380): a strip of the animation frames AnimateWorldMapTiles
      swaps into the Kongs' and shopkeepers' tiles, and a GIF of them.

The front end and Funky's Fishing choose a sprite's palette in the code that
draws it, not in the animation, so those pictures are gray, plus a copy in
the program's own object palettes (palette 0 unless the animation's
attribute list says otherwise) in a *_colour_guess folder. Their timing is
also set by the calling code, so they are strips, not GIFs.

Needs Pillow (pip install pillow).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gfx  # noqa: E402
import feanim  # noqa: E402
import fishanim  # noqa: E402
import hints  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GRAY = gfx.GRAY_PREVIEW
BACK = (0x40, 0x48, 0x40)          # behind the sprites in strips and GIFs
FPS = 59.73


def off(bank, addr):
    return bank * 0x4000 + addr - 0x4000 if bank else addr


def gbc_rgb(v):
    r, g, b = v & 31, v >> 5 & 31, v >> 10 & 31
    return (r * 255 // 31, g * 255 // 31, b * 255 // 31)


def palettes(rom, bank, addr, count=8):
    """count palettes of 4 colours."""
    o = off(bank, addr)
    return [[gbc_rgb(rom[o + 8 * p + 2 * c] | rom[o + 8 * p + 2 * c + 1] << 8) for c in range(4)]
            for p in range(count)]


def tile_pixels(rom, bank, addr):
    """8x8 tile -> rows of colour indexes."""
    o = off(bank, addr)
    return [[((rom[o + 2 * r + 1] >> (7 - x)) & 1) << 1 | ((rom[o + 2 * r] >> (7 - x)) & 1) for x in range(8)]
            for r in range(8)]


class Picture:
    """Sprites placed at positions relative to an origin; colour 0 is clear."""

    def __init__(self):
        self.px = {}

    def sprite(self, rom, bank, addr, x, y, colours, tall=True, xflip=False, yflip=False):
        tiles = [tile_pixels(rom, bank, addr)]
        if tall:
            tiles.append(tile_pixels(rom, bank, addr + 16))
        rows = [r for t in tiles for r in t]
        h = len(rows)
        for r in range(h):
            for c in range(8):
                v = rows[h - 1 - r if yflip else r][7 - c if xflip else c]
                if v:
                    self.px[(x + c, y + r)] = colours[v]

    def bbox(self):
        if not self.px:
            return (0, 0, 1, 1)
        xs = [p[0] for p in self.px]
        ys = [p[1] for p in self.px]
        return (min(xs), min(ys), max(xs) + 1, max(ys) + 1)


SCALE = 1   # pixels per game pixel; --scale N for bigger copies


def strip(pics, scale=1, pad=4):
    """One image with the pictures side by side on a common box."""
    from PIL import Image
    boxes = [p.bbox() for p in pics]
    x0 = min(b[0] for b in boxes)
    y0 = min(b[1] for b in boxes)
    x1 = max(b[2] for b in boxes)
    y1 = max(b[3] for b in boxes)
    w, h = x1 - x0, y1 - y0
    img = Image.new("RGB", (len(pics) * (w + pad) + pad, h + 2 * pad), BACK)
    for k, p in enumerate(pics):
        for (x, y), c in p.px.items():
            img.putpixel((pad + k * (w + pad) + x - x0, pad + y - y0), c)
    return img.resize((img.width * scale, img.height * scale), Image.NEAREST) if scale > 1 else img


def gif(pics, durations, path, scale=None):
    scale = scale or SCALE
    from PIL import Image
    boxes = [p.bbox() for p in pics]
    x0 = min(b[0] for b in boxes)
    y0 = min(b[1] for b in boxes)
    w = max(b[2] for b in boxes) - x0 + 8
    h = max(b[3] for b in boxes) - y0 + 8
    frames = []
    for p in pics:
        img = Image.new("RGB", (w, h), BACK)
        for (x, y), c in p.px.items():
            img.putpixel((4 + x - x0, 4 + y - y0), c)
        frames.append(img.resize((w * scale, h * scale), Image.NEAREST) if scale > 1 else img)
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=durations, loop=0, disposal=2)


# ---------------------------------------------------------------- main game
class MainFrames:
    def __init__(self, rom):
        from frame_palettes import FramePalettes
        self.rom = rom
        self.fp = FramePalettes(rom)
        self.headers = {a: (tiles, spr, n, gb) for (a, tiles, spr, n, gb) in gfx.frames(rom)}

    def picture(self, a, xflip=False):
        tiles, spr, n, gb = self.headers[a]
        pic = Picture()
        if n == 0:
            return pic
        pid, _ = self.fp.palette_of(a)
        for k, (x, y, add) in enumerate(gfx.sprite_positions(self.rom, gb, spr, n // 2)):
            if pid is None:
                cols = GRAY
            else:
                cols = self.fp.colors(self.fp.sprite_palette(a, pid, add & 3) if add else pid)
            if xflip:
                x = -x - 8
            pic.sprite(self.rom, gb, tiles + 32 * k, x, y, cols, xflip=xflip)
        return pic


def anim_steps(rom, start, limit=64):
    """[(frame header, speed, xflip)] the script at start shows, following
    jumps until it loops; speed is None until an anim_speed sets it."""
    out, seen = [], set()
    a, speed, xflip = start, None, False
    while len(out) < limit and a not in seen:
        seen.add(a)
        o = off(4, a)
        v = rom[o] | rom[o + 1] << 8
        if v < 0x8000:
            out.append((v, speed, xflip))
            a += 2
            continue
        cmd, arg = v >> 8, v & 0xFF
        if cmd == 0x80:                       # anim_jump
            a = rom[o + 2] | rom[o + 3] << 8
            if a in seen:
                break
            seen.discard(a)
            continue
        if cmd == 0x81:
            speed = arg
        elif cmd == 0x86:                     # anim_xor_attr
            if arg & 0x20:
                xflip = not xflip
        a += 4 if cmd in (0x82, 0x85) else 2
        if cmd not in (0x81, 0x82, 0x83, 0x84, 0x85) and cmd < 0x86:
            break
    return out


def anim_labels():
    """(address, label) of the animation scripts, from dkc.sym."""
    out = []
    for ln in open(os.path.join(ROOT, "dkc.sym")):
        parts = ln.split()
        if len(parts) == 2 and parts[0].startswith("04:") and parts[1].startswith("Anim"):
            out.append((int(parts[0][3:], 16), parts[1]))
    return out


def main_animations(rom, outdir):
    mf = MainFrames(rom)
    os.makedirs(outdir, exist_ok=True)
    count = 0
    for a, name in anim_labels():
        steps = [(f, s, x) for f, s, x in anim_steps(rom, a) if f in mf.headers]
        if not steps:
            continue
        pics = [mf.picture(f, x) for f, s, x in steps]
        if not any(p.px for p in pics):
            continue
        strip(pics, scale=SCALE).save(os.path.join(outdir, name + ".png"))
        durs = [max(20, round(1000 * (s or 8) / FPS)) for f, s, x in steps]
        gif(pics, durs, os.path.join(outdir, name + ".gif"))
        count += 1
    return count


# ---------------------------------------------------------------- front end
def frontend(rom, outdir):
    d = feanim.decode(rom)
    menu = palettes(rom, 0xF1, 0x65E8)
    gray_dir, col_dir = os.path.join(outdir, "frontend"), os.path.join(outdir, "frontend_colour_guess")
    os.makedirs(gray_dir, exist_ok=True)
    os.makedirs(col_dir, exist_ok=True)
    count = 0
    for k, t, p in d["entries"]:
        recs = d["records"][k]
        if not recs:
            continue
        for coloured, folder in ((False, gray_dir), (True, col_dir)):
            pics = []
            for _, r in recs:
                n, tb, ta, la = r[0], r[1], r[2] << 8 | r[3], r[4] << 8 | r[5]
                attrs = [rom[off(0xF0, (r[6] << 8 | r[7]) + i)] for i in range(n)] if t >= 2 else [0] * n
                tall = t != 4
                pic = Picture()
                x = y = 0
                for i in range(n):
                    bx, by = rom[off(0xF0, la + 2 * i)], rom[off(0xF0, la + 2 * i + 1)]
                    bx = bx - 256 if bx >= 128 else bx
                    by = by - 256 if by >= 128 else by
                    if t in (1, 3):
                        x, y = bx, by
                    else:
                        x, y = x + bx, y + by
                    at = attrs[i]
                    cols = menu[at & 7] if coloured else GRAY
                    pic.sprite(rom, tb, ta + (32 if tall else 16) * i, x, y, cols, tall,
                               bool(at & 0x20), bool(at & 0x40))
                pics.append(pic)
            name = feanim.NAMES.get(k, "SpriteAnim%02d" % k)
            strip(pics, scale=SCALE).save(os.path.join(folder, name + ".png"))
        count += 1
    return count


# ---------------------------------------------------------------- Funky's Fishing
def fishing(rom, outdir):
    d = fishanim.decode(rom)
    pals = palettes(rom, 0x51, hints.FISHING["obj_palettes"])
    gray_dir, col_dir = os.path.join(outdir, "fishing"), os.path.join(outdir, "fishing_colour_guess")
    os.makedirs(gray_dir, exist_ok=True)
    os.makedirs(col_dir, exist_ok=True)
    count = 0
    for k, a in enumerate(d["table"]):
        hdr, frames = d["anims"][a]
        bank = hdr[3]
        for coloured, folder in ((False, gray_dir), (True, col_dir)):
            pics = []
            for n, _, tp, lp in frames:
                pic = Picture()
                x = y = 0
                for i in range(n):
                    dx, dy = rom[off(bank, lp + 2 * i)], rom[off(bank, lp + 2 * i + 1)]
                    x += dx - 256 if dx >= 128 else dx
                    y += dy - 256 if dy >= 128 else dy
                    pic.sprite(rom, bank, tp + 32 * i, x, y, pals[0] if coloured else GRAY)
                pics.append(pic)
            strip(pics, scale=SCALE).save(os.path.join(folder, "FishingAnim%02d.png" % k))
        count += 1
    return count


# ---------------------------------------------------------------- world map
WORLDMAP_TILE_SLOTS = 0x1EFA     # 8 source addresses in bank $41, 4 tiles each (AnimateWorldMapTiles)
WORLDMAP_TILES_64 = (0x41, 0x5220, 28)   # tiles $40-$5b (InitWorldMapGraphics)
WORLDMAP_GALLEON_SOURCES = 0x4298           # bank $05: tile sources of the growing galleon (WorldMap_LoadGalleonTiles)


def worldmap_tile_addr(rom, n, k):
    """(bank, address) of world-map sprite tile n while metasprite k is
    shown, or None."""
    if n < 32:
        slot = WORLDMAP_TILE_SLOTS + 2 * (n // 4)
        return 0x41, (rom[slot] | rom[slot + 1] << 8) + 16 * (n % 4)
    b, a, cnt = WORLDMAP_TILES_64
    if 64 <= n < 64 + cnt:
        return b, a + 16 * (n - 64)
    if 32 <= n < 53 and 14 <= k <= 19:
        # King K. Rool's galleon, drawn bigger as the worlds' bosses are beaten:
        # WorldMap_DrawGalleon shows metasprite $0d + n for
        # n bosses beaten (wMapBossesBeaten), and WorldMap_LoadGalleonTiles loads tiles 32-52
        # from bank $1B, entry n of the table at $05:4298
        e = off(5, WORLDMAP_GALLEON_SOURCES + 2 * (k - 13))
        return 0x1B, (rom[e] | rom[e + 1] << 8) + 16 * (n - 32)
    return None


def worldmap_sprites(rom):
    """Yields (metasprite, x, y, tile number, attributes) for the 21 entries."""
    table = 0x4022
    for k in range(21):
        p = rom[off(5, table + 2 * k)] | rom[off(5, table + 2 * k + 1)] << 8
        if not p:
            continue
        y = x = 0
        q = p
        while rom[off(5, q)] != 0x80:
            dy, dx, tn, at = rom[off(5, q):off(5, q) + 4]
            y += dy - 256 if dy >= 128 else dy
            x += dx - 256 if dx >= 128 else dx
            yield k, x, y, tn, at
            q += 4


def worldmap(rom, outdir):
    """Each metasprite as a strip of its animation frames (and a GIF when
    it has several): AnimateWorldMapTiles updates slot (frame counter & 7)
    with frame (counter >> 4) & 7, or & 3 for slots 4-7, so each slot
    moves on one frame every 16 frames."""
    pals = palettes(rom, 0x41, 0x5380)
    folder = os.path.join(outdir, "worldmap")
    os.makedirs(folder, exist_ok=True)
    count, missing = 0, 0
    steps = {}
    for k, x, y, tn, at in worldmap_sprites(rom):
        steps.setdefault(k, []).append((x, y, tn, at))
    for k, sprites in sorted(steps.items()):
        nf = max([8 if tn < 16 else 4 for _, _, tn, _ in sprites if tn < 32] or [1])
        pics = []
        for f in range(nf):
            pic = Picture()
            for x, y, tn, at in sprites:
                ta = worldmap_tile_addr(rom, tn, k)
                if ta is None:
                    missing += f == 0
                    continue
                a = ta[1] + (64 * (f % (8 if tn < 16 else 4)) if tn < 32 else 0)
                pic.sprite(rom, ta[0], a, x, y, pals[at & 7], True, bool(at & 0x20), bool(at & 0x40))
            pics.append(pic)
        name = os.path.join(folder, "WorldMapMetasprite%02d" % k)
        strip(pics, scale=SCALE).save(name + ".png")
        if nf > 1:
            gif(pics, [round(1000 * 16 / FPS)] * nf, name + ".gif")
        count += 1
    return count, missing


def main():
    global SCALE
    argv = sys.argv[1:]
    if "--scale" in argv:
        i = argv.index("--scale")
        SCALE = int(argv[i + 1])
        del argv[i:i + 2]
    args = [a for a in argv if not a.startswith("--")]
    rom = open(args[0] if args else os.path.join(ROOT, "baserom.gbc"), "rb").read()
    out = args[1] if len(args) > 1 else os.path.join(ROOT, "gfx", "composed")
    n = main_animations(rom, os.path.join(out, "animations"))
    print("main game: %d animations (strip + GIF)" % n)
    print("front end: %d sprite animations" % frontend(rom, out))
    print("Funky's Fishing: %d animations" % fishing(rom, out))
    c, m = worldmap(rom, out)
    print("world map: %d metasprites%s" % (c, " (%d sprites use tiles loaded elsewhere, left out)" % m if m else ""))


if __name__ == "__main__":
    main()
