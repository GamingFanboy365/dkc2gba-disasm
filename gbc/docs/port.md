# How the DKC2 version is made

`make dkc2` builds `dkc2.gbc`: Donkey Kong Country 2, put onto the engine of the Game Boy Color version of the first
game. Two ROMs of your own are needed, a third is optional, and nothing from them is in this repository:

| File | Used for |
|---|---|
| `gbc/baserom.gbc` | Donkey Kong Country (GBC), SHA-1 `32522dfce902d564e69348541348afc054307f65`: the engine's graphics, sounds and data |
| `baserom_us.gba` | Donkey Kong Country 2 (GBA, USA), SHA-1 `b0a4d59447c8d7c321bea4dc7253b0f581129ede`: DKC2's graphics, levels, placements, text and music |
| `gbc/baserom_dkl2.gb` | optional: Donkey Kong Land 2 (Game Boy), SHA-1 `89cc4f01653a6105ee5c00e10fc65aa1437fd320`: the overview's and World 1's map pictures, Klubba's Kiosk and Kong Kollege with their keepers ([shell.md](shell.md)), and the Krockheads, Krooks, Zingers, Spinies and Kabooms and the Bonus, Warp and TNT Barrels ([sprites.md](sprites.md)). Without it they come from the GBA ROM, in the colours of the first game's artists: a second edition ([style.md](style.md)) |

The moves and the behaviour of enemies come from reading the disassembly in `../asm/us` and are written anew for the GBC.

## Layout

| Path | Contents |
|---|---|
| `src/`, `include/`, `tools/` | the disassembly of the first game. Changes for DKC2 stand in `IF DEF(DKC2)` ... `ENDC`, so `make` still builds the original ROM exactly |
| `dkc2/*.asm`, `dkc2/*.inc` | new code and data, only in `dkc2.gbc` |
| `dkc2/*.mk` | rules that run the converters. A rule adds its stamp file to `DKC2_STAMPS` |
| `dkc2/tools/*.py` | converters: read the GBA ROM with the modules in `../tools`, write to `build/gen/<part>/` |
| `build/` | everything generated; never committed |
| `docs/base/` | documentation of the first game's disassembly |

## Rules that hold everywhere

* **Full size, seen from close up.** One GBA pixel is one GBC pixel: levels, positions, hitboxes and sprites. The screen
  is a window of 160x144 on what the GBA shows as 240x160, as in the first game, whose Kongs were drawn at this size too.
  Both games run at 60 frames per second.
* **The first game's feel.** Running, jumping, rolling, swimming and the camera are the first game's (`kongs.md`). The GBA's
  numbers are for what only DKC2 has. Where the closer view or the shorter jump makes a place unfair, the enemies and the
  layout give way, not the camera.
* **The first game's things stay.** Diddy, Rambi, Enguarde, bananas, barrels, barrel cannons and everything else that was
  in the first game keep its sprites. From the GBA come Dixie, the moves Diddy did not have, Zinger, and what is new in
  DKC2.
* A GBA room's top left corner is the top left corner of its GBC map; a map starts `ceil` to whole 32-pixel blocks at the
  right and the bottom.
* **Player forms.** The engine's Donkey Kong slot (form 1) plays **Diddy**, its Diddy slot (form 2) plays **Dixie**.
* **Levels.** World 1 of DKC1 has the same six places as Gangplank Galleon, so they take each other's level numbers:

| DKC1 level | DKC2 level | GBA room |
|---|---|---|
| Jungle Hijinxs | Pirate Panic | 1 |
| Ropey Rampage | Mainbrace Mayhem | 2 |
| Reptile Rumble | Gangplank Galley | 3 |
| Coral Capers | Lockjaw's Locker | 4 |
| Barrel Cannon Canyon | Topsail Trouble | 5 |
| Very Gnawty's Lair | Krow's Nest | 6 |

World 2, Crocodile Cauldron, has numbers of the first game's World 2 and its boss:

| Number | DKC2 level | GBA room | Bonus rooms | Warp room |
|---|---|---|---|---|
| `$0C` | Hot-Head Hop | 7 | 81, 82, 167 | 83 |
| `$10` | Kannon's Klaim | 8 | 84, 211, 85 | 86 |
| `$05` | Lava Lagoon | 9 | 87 | 88 |
| `$0E` | Red-Hot Ride | 10 | 89, 90 | 91 |
| `$15` | Squawks's Shaft | 11 | 92, 93, 94 | 95 |
| `$24` | Kleever's Kiln (boss) | 12 | | |

World 3, Krem Quay:

| Number | DKC2 level | GBA room | Bonus rooms |
|---|---|---|---|
| `$06` | Barrel Bayou | 13 | 96, 97 |
| `$07` | Glimmer's Galleon | 14 | 98, 99 |
| `$08` | Krockhead Klamber | 15 | 100 |
| `$09` | Rattle Battle | 16 | 101, 103, 104 |
| `$0A` | Slime Climb | 17 | 105, 106 |
| `$0D` | Bramble Blast | 18 | 107, 108 |
| `$25` | Kudgel's Kontest (boss) | 19 | |

  Numbers go up to `$2F` ([worlds.md](worlds.md)). World 1 has `$21`, `$01`,
  `$04`, `$13`, `$03` and `$23`, in the order of the table above. `LevelBonusMasks` in `src/bank_0f.asm` says which bonus
  flags a level number has.

* **New banks.** The base leaves 57 banks empty (`grep "ds \$4000" src/data_banks.asm`). They are shared out like this:

| Banks | Used by |
|---|---|
| `$76`-`$7D`, `$81`-`$8A`, `$90`-`$9F`, `$A6`-`$AE`, `$BB`-`$BE`, `$CC`-`$DB`, `$DD`, `$E6`-`$EB`, `$FD` | levels: tiles, blocks, terrain, maps, palettes |
| `$15`-`$17`, `$1C`-`$1F`, `$3B`-`$3F`, `$7E`, `$7F`, `$A4`, `$A5`, `$B0`-`$B4`, `$BF`, `$E1`-`$E3`, `$ED`-`$EF`, `$F4` | sprites and their scripts |
| `$57` | the Kongs' moves; also the water with its palettes |
| `$8C`, `$8D`, `$A2`, `$E5`, `$FA` | objects and enemies, code and lists |
| `$E0`, `$E4`; `$C0`, `$C1`, `$DC`; `$C2`, `$C3`; `$C4`, `$C5`; `$C6`-`$C8`, `$DE`, `$DF` | what World 3; 4; 5; 6; 7 and the Lost World add: code and lists |
| `$8E`, `$8F`, `$A0`, `$A3`, `$AF` | title, map, menus, text |
| `$C9`-`$CB`, `$EC`, `$4D`, `$4E` | tiles of the maps |
| `$46`-`$4D` | pictures of the end |
| `$8B`, `$A1` | the pictures before the bonus rooms |
| `$F9`, `$FB`, `$FC` | music and sound effects |
| `$B5`-`$BA` | free (the sprites may grow into them) |

`dkc2.map` has the exact places.

* Other banks of the first game's levels and sprites may be given up later with `IF !DEF(DKC2)` when their data is not used.

## Testing

`tools/emu/gbrun` runs a ROM without a window and takes commands (keys, screenshots, memory) from a script; see the top of
`tools/emu/gbrun.c`. It knows the labels in `dkc2.sym` and the RAM names in `include/`.
