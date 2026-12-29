#!/usr/bin/env python3
"""Everything the title, the maps, the shops and the texts take from the GBA ROM.

usage: shell_build.py baserom_us.gba OUTDIR [--preview DIR]
"""
import argparse
import os

import shell_gba
import shell_maps
import shell_menu
import shell_shops
import shell_text
import shell_title


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom")
    ap.add_argument("outdir")
    ap.add_argument("--preview", help="also write PNGs of the converted pictures to this folder")
    a = ap.parse_args()
    os.makedirs(a.outdir, exist_ok=True)

    def out(name, data):
        with open(os.path.join(a.outdir, name), "wb") as f:
            f.write(data if isinstance(data, bytes) else data.encode())

    rom = shell_gba.Rom(a.rom)
    pictures = {"title": shell_title.build(rom, out)}
    pictures.update(shell_menu.build(rom, out))
    shell_text.build(rom, out)
    pictures.update(shell_shops.build(rom, out))
    pictures.update(shell_maps.build(rom, out))
    if a.preview:
        os.makedirs(a.preview, exist_ok=True)
        for name, (src, made) in pictures.items():
            src.save(os.path.join(a.preview, name + "_source.png"))
            made.save(os.path.join(a.preview, name + ".png"))


if __name__ == "__main__":
    main()
