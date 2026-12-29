#!/usr/bin/env python3
"""Coloured copies of the extracted tile sheets.

`make extract` writes the tiles gray, because the build reads them back and
the ROM stores no colour with a tile. This writes a coloured copy of every
sheet next to them, leaving the gray originals alone:

  gfx/frames_colour/<bank>/<addr>.png    sprite tiles (8x16 sprites side by side)
  gfx/bgtiles_colour/<bank>/<addr>.png   background tiles (16 per row)

Each folder has an index.csv saying, per sheet, how many tiles got a colour
and where the colour came from:

  sprites  observed / object / inferred: the frame's object palette as
           tools/frame_palettes.py works it out (as in gfx/preview);
           guess: front-end sprites in the menu palette their attribute list
           names, Funky's Fishing sprites in its object palette 0 (the
           drawing code picks the real one, so these are guesses);
           gray: no frame or animation that uses the tile was found.
  BG       the palette the tile is drawn with in the rendered levels, world
           maps, screens, title, pictures and Funky's Fishing screens (as in
           gfx/backgrounds), and for the world map's sprite tiles (stored
           with the BG tiles) the object palette of the metasprite that
           shows them. A tile drawn with several palettes takes the one
           it is drawn with most; index.csv counts such tiles. Tiles nothing
           draws stay gray.

A sheet of 8x16 sprites stored with the BG tiles (the world map's
sprites, the animal buddy icons and a few more) is laid out as top and
bottom pairs, like the sprite sheets. These are tiles in the order the ROM
stores them; the assembled pictures are in gfx/preview, gfx/backgrounds and
gfx/composed. Sprite colour 0 is transparent. Needs Pillow.

    python3 tools/colour_tiles.py
"""
import csv
import os
import sys
from collections import Counter, defaultdict

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import backgrounds as bg  # noqa: E402
import gfx  # noqa: E402
import hints  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GRAY = [(0xE8, 0xF0, 0xE8), (0xA8, 0xB8, 0xA8), (0x58, 0x68, 0x58), (0x10, 0x18, 0x10)]
off = gfx.off


def tile_rows(rom, bank, addr):
    o = off(bank, addr)
    return [[((rom[o + 2 * r + 1] >> (7 - x)) & 1) << 1 | ((rom[o + 2 * r] >> (7 - x)) & 1)
             for x in range(8)] for r in range(8)]


def pal_tuple(p):
    return tuple(tuple(c) for c in p)


# ------------------------------------------------------------------ sprites
def sprite_colours(rom):
    """{(bank, tile addr): (4 colours, source)} for 8x8 sprite tiles."""
    from frame_palettes import FramePalettes
    import feanim
    import fishanim
    from compose import palettes
    fp = FramePalettes(rom)
    observed = fp.observed()
    rank = {"observed": 0, "object": 1, "inferred": 2, "guess": 3}
    out = {}

    def put(bank, addr, cols, src):
        k = (bank, addr)
        if k not in out or rank[src] < rank[out[k][1]]:
            out[k] = (pal_tuple(cols), src)

    for (a, tiles, spr, n, gb) in gfx.frames(rom):
        if n == 0:
            continue
        pid, inferred = fp.palette_of(a)
        if pid is None:
            continue
        src = "observed" if a in observed else "inferred" if inferred else "object"
        for k, (_, _, add) in enumerate(gfx.sprite_positions(rom, gb, spr, n // 2)):
            cols = fp.colors(fp.sprite_palette(a, pid, add & 3) if add else pid)
            put(gb, tiles + 32 * k, cols, src)
            put(gb, tiles + 32 * k + 16, cols, src)
    # front end: the menu palette each sprite's attribute names (a guess)
    d = feanim.decode(rom)
    menu = palettes(rom, 0xF1, 0x65E8)
    for k, t, _ in d["entries"]:
        for _, r in d["records"][k]:
            n, tb, ta = r[0], r[1], r[2] << 8 | r[3]
            attrs = [rom[off(0xF0, (r[6] << 8 | r[7]) + i)] for i in range(n)] if t >= 2 else [0] * n
            size = 16 if t == 4 else 32
            for i in range(n):
                for h in range(0, size, 16):
                    put(tb, ta + size * i + h, menu[attrs[i] & 7], "guess")
    # Funky's Fishing: object palette 0 (a guess)
    f = fishanim.decode(rom)
    fpals = palettes(rom, 0x51, hints.FISHING["obj_palettes"])
    for a, ln in f["tiles"].items():
        for i in range(0, ln, 16):
            put(fishanim.BANK, a + i, fpals[0], "guess")
    return out


def sprite_sheets(rom):
    """[(bank, addr, bytes)] of every sprite sheet `make extract` writes."""
    import feanim
    import fishanim
    sheets = {}
    for (_, tiles, _, n, gb) in gfx.frames(rom):
        if n:
            sheets[(gb, tiles)] = max(sheets.get((gb, tiles), 0), n * 16)
    for (gb, a), ln in feanim.decode(rom)["tiles"].items():
        sheets.setdefault((gb, a), ln)
    for a, ln in fishanim.decode(rom)["tiles"].items():
        sheets.setdefault((fishanim.BANK, a), ln)
    return sorted((b, a, ln) for (b, a), ln in sheets.items())


def write_sprites(rom, outdir):
    from PIL import Image
    cols = sprite_colours(rom)
    rows = [["file", "tiles", "coloured", "source"]]
    for bank, a, ln in sprite_sheets(rom):
        n = ln // 32
        img = Image.new("RGBA", (max(1, n) * 8, 16), (0, 0, 0, 0))
        px = img.load()
        srcs = Counter()
        for k in range(n):
            for half in (0, 1):
                ta = a + 32 * k + 16 * half
                c, s = cols.get((bank, ta), (GRAY, "gray"))
                srcs[s] += 1
                for y, row in enumerate(tile_rows(rom, bank, ta)):
                    for x, v in enumerate(row):
                        if v:
                            px[8 * k + x, 8 * half + y] = c[v] + (255,)
        rel = os.path.join("%02x" % bank, "%04x.png" % a)
        os.makedirs(os.path.join(outdir, "%02x" % bank), exist_ok=True)
        img.save(os.path.join(outdir, rel))
        tot = sum(srcs.values())
        rows.append([rel, tot, tot - srcs["gray"], " ".join("%s:%d" % kv for kv in sorted(srcs.items()))])
    with open(os.path.join(outdir, "index.csv"), "w", newline="") as fh:
        csv.writer(fh).writerows(rows)
    return len(rows) - 1, sum(r[2] for r in rows[1:]), sum(r[1] for r in rows[1:])


# ------------------------------------------------------------------ BG
def bg_colours(rom):
    """{(bank, tile addr): Counter(palette)} from rendering every background."""
    seen = defaultdict(Counter)
    fishing_map = {}   # (vram bank, tile number) -> rom address, while a fishing screen renders
    draw = bg.draw_tile

    def tile_key(ts, vb, t):
        if hasattr(ts, "tile_addr"):
            b, a = ts.bank, ts.tile_addr(vb, t)
            # a picture's tiles can run on into the next bank
            return (b + (a - 0x4000) // 0x4000, 0x4000 + (a - 0x4000) % 0x4000)
        return fishing_map.get((vb, t))

    def hooked(canvas, x0, y0, ts, t, attr, pals):
        k = tile_key(ts, (attr >> 3) & 1, t)
        if k is not None:
            seen[k][pal_tuple(pals[attr & 7])] += 1
        draw(canvas, x0, y0, ts, t, attr, pals)

    render_fishing = bg.render_fishing

    def fishing(rom_, screen):
        f, b = hints.FISHING, hints.FISHING["bank"]
        fishing_map.clear()
        for (src, n, vb, dst) in f["tiles"]:
            for i in range(n):
                va = dst - 0x8000 + 16 * i
                t = (va - 0x1000) // 16 if va >= 0x1000 else 128 + (va - 0x800) // 16
                if 0x800 <= va < 0x1800:
                    fishing_map[(vb, t)] = (b, src + 16 * i)
        return render_fishing(rom_, screen)

    bg.draw_tile, bg.render_fishing, saved = hooked, fishing, bg.save
    bg.save = lambda path, canvas: None
    argv = sys.argv
    try:
        sys.argv = [argv[0], os.path.join(ROOT, "baserom.gbc"), "/nonexistent"]
        bg.main()
    finally:
        bg.draw_tile, bg.render_fishing, bg.save, sys.argv = draw, render_fishing, saved, argv
    # the world map's sprite tiles are stored with the BG tiles; colour them
    # with the object palette their metasprites use
    from compose import palettes, worldmap_sprites, worldmap_tile_addr
    pals = palettes(rom, 0x41, 0x5380)
    for k, _, _, tn, at in worldmap_sprites(rom):
        ta = worldmap_tile_addr(rom, tn, k)
        if not ta:
            continue
        addrs = [ta[1]]
        if tn < 32:
            # AnimateWorldMapTiles copies frame f of slot tn // 4 from
            # its source + 64 * f into the same four tiles (8 frames for
            # slots 0-3, 4 for slots 4-7), so every frame shares the palette
            addrs = [ta[1] + 64 * f for f in range(8 if tn < 16 else 4)]
        for a in addrs:
            for h in (0, 16):
                seen[(ta[0], a + h)][pal_tuple(pals[at & 7])] += 1
    return seen


# sheets stored with the BG tiles that hold 8x16 sprites (tile pairs)
TALL_SHEETS = {(0x41, 0x4000), (0x08, 0x7800), (0xF1, 0x6A40), (0x31, 0x5CA0), (0x1B, 0x6000)}


def write_bg(rom, outdir):
    from PIL import Image
    seen = bg_colours(rom)
    rows = [["file", "tiles", "coloured", "several_palettes"]]
    for (gb, _), pieces in sorted(bg.bg_tile_pieces(rom).items()):
        for (rel, a, n, w) in pieces:
            tall = (gb, int(os.path.basename(rel)[:4], 16)) in TALL_SHEETS
            if tall:
                # 8x16 sprites: tile 2k on top of tile 2k+1, 16 sprites a row
                w2 = min(16, (n + 1) // 2)
                spot = lambda i: ((i // 2) % 16 * 8, (i // 2) // 16 * 16 + (i % 2) * 8)  # noqa: E731
                img = Image.new("RGB", (w2 * 8, ((n + 1) // 2 + 15) // 16 * 16), GRAY[0])
            else:
                spot = lambda i: ((i % w) * 8, (i // w) * 8)  # noqa: E731
                img = Image.new("RGB", (w * 8, (n + w - 1) // w * 8), GRAY[0])
            px = img.load()
            got = several = 0
            for i in range(n):
                ta = a + 16 * i
                votes = seen.get((gb, ta))
                cols = votes.most_common(1)[0][0] if votes else GRAY
                got += bool(votes)
                several += bool(votes) and len(votes) > 1
                sx, sy = spot(i)
                for y, row in enumerate(tile_rows(rom, gb, ta)):
                    for x, v in enumerate(row):
                        px[sx + x, sy + y] = cols[v]
            out = os.path.join(outdir, os.path.relpath(rel, os.path.join("gfx", "bgtiles")))
            os.makedirs(os.path.dirname(out), exist_ok=True)
            img.save(out)
            rows.append([os.path.relpath(out, outdir), n, got, several])
    with open(os.path.join(outdir, "index.csv"), "w", newline="") as fh:
        csv.writer(fh).writerows(rows)
    return len(rows) - 1, sum(r[2] for r in rows[1:]), sum(r[1] for r in rows[1:])


def main():
    rom = open(os.path.join(ROOT, "baserom.gbc"), "rb").read()
    s = write_sprites(rom, os.path.join(ROOT, "gfx", "frames_colour"))
    print("sprite sheets: %d, %d of %d tiles coloured -> gfx/frames_colour" % s)
    b = write_bg(rom, os.path.join(ROOT, "gfx", "bgtiles_colour"))
    print("BG sheets: %d, %d of %d tiles coloured -> gfx/bgtiles_colour" % b)


if __name__ == "__main__":
    main()
