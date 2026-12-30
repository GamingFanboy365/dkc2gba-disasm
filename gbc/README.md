# Donkey Kong Country 2 for the Game Boy Color

**Work in progress.** This folder turns your own copy of Donkey Kong Country 2 (GBA, USA) into a Game Boy Color game. It
takes the graphics and levels from that ROM, adapts the moves and enemies from the disassembly in this repository, and
runs them on the engine of the Game Boy Color version of the first game.

You need the first two ROMs, [RGBDS](https://rgbds.gbdev.io) 1.0.4, GNU Make and Python 3 with NumPy and Pillow:

| Put it here | Game |
|---|---|
| `baserom_us.gba` (the folder above) | Donkey Kong Country 2 (GBA, USA) |
| `gbc/baserom.gbc` | Donkey Kong Country (GBC, USA/Europe) |
| `gbc/baserom_dkl2.gb` | optional: Donkey Kong Land 2 (Game Boy, USA/Europe), for its world maps, Klubba's Kiosk, Kong Kollege, Krow, the Krockheads, Klobbers, Kabooms, Kaboings, Krooks, Zingers and Spinies, King Zing, and the Bonus, Warp and TNT Barrels, coloured |

```bash
make -C gbc dkc2
```

That makes `gbc/dkc2.gbc`. No ROM and no graphics, music or maps from one are in this repository; please don't share the
ROM you build.

* [`docs/port.md`](docs/port.md): how it is made, and the rules the parts share
* [`docs/speed.md`](docs/speed.md): slowdown and flickering sprites
* [`docs/base/README.md`](docs/base/README.md): the disassembly of the first game that it is built on. `make -C gbc`
  without `dkc2` still rebuilds that game exactly.
