#!/usr/bin/env python3
"""Everything the title, the maps, the shops and the texts take from the GBA ROM.

usage: shell_build.py baserom_us.gba baserom.gbc OUTDIR [--dkl2 baserom_dkl2.gb] [--open-all] [--preview DIR]
"""
import argparse
import os

import shell_dkl2
import shell_end
import shell_gba
import shell_maps
import shell_mode
import shell_open
import shell_shops
import shell_splash
import shell_text
import shell_title


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom")
    ap.add_argument("base", help="Donkey Kong Country (GBC): Donkey Kong, the coins' words, PRESS START")
    ap.add_argument("outdir")
    ap.add_argument("--dkl2", help="Donkey Kong Land 2 (Game Boy): world maps, Klubba's Kiosk, Wrinkly")
    ap.add_argument("--open-all", action="store_true", help="let the player into every level, made or not")
    ap.add_argument("--preview", help="also write PNGs of the converted pictures to this folder")
    a = ap.parse_args()
    os.makedirs(a.outdir, exist_ok=True)

    def out(name, data):
        with open(os.path.join(a.outdir, name), "wb") as f:
            f.write(data if isinstance(data, bytes) else data.encode())

    rom = shell_gba.Rom(a.rom)
    rom.dkl2 = shell_dkl2.Rom(a.dkl2) if a.dkl2 else None
    base = shell_mode.Base(a.base)
    pictures = {"title": shell_title.build(rom, base, out)}
    pictures.update(shell_splash.build(rom, base, out))
    pictures.update(shell_mode.build(rom, base, out))
    open_levels = shell_open.EVERY if a.open_all else shell_open.OPEN
    shell_text.build(rom, out, open_levels)
    pictures.update(shell_shops.build(rom, base, out))
    pictures.update(shell_end.build(rom, base, shell_text.strings_of(rom), out))
    pictures.update(shell_maps.build(rom, base, out, open_levels))
    if a.preview:
        os.makedirs(a.preview, exist_ok=True)
        for name, (src, made) in pictures.items():
            src.save(os.path.join(a.preview, name + "_source.png"))
            made.save(os.path.join(a.preview, name + ".png"))


if __name__ == "__main__":
    main()
