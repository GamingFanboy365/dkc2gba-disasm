# Title, menus, world maps and shops of the DKC2 build

Files: `dkc2/shell_*.asm` and `.inc`, `dkc2/tools/shell_*.py`, `dkc2/shell.mk`. Everything taken from the GBA ROM is
written to `build/gen/shell/`; `make dkc2-previews` also writes the converted pictures as PNG files.

## From power-on to the first level

For `tools/emu/gbrun` (keys held for 5 frames; an empty save):

| Frames to wait first | Key | Then on screen |
|---|---|---|
| 900 | START | the wheel of coins, on file 1 |
| 120 | A | file 1 opens; overview map |
| 150 | A | map of World 1, on Pirate Panic |
| 200 | A | the level (about 200 frames later) |

There are no logos and no language question before the title. In a level that is already cleared, START and then SELECT
go back to the map. On the map of World 1 with everything open: Pirate Panic RIGHT Mainbrace Mayhem RIGHT Cranky UP
Gangplank Galley (UP Wrinkly, DOWN back) LEFT Lockjaw's Locker (LEFT Swanky, LEFT back) UP Topsail Trouble LEFT Funky
LEFT Krow's Nest.

## What is where

| Part | Code | Converter |
|---|---|---|
| title | `shell_title.asm`, `shell_rows.inc` | `shell_title.py` |
| pictures before the bonus rooms | `shell_splash.asm`, `shell_rows.inc` | `shell_splash.py` |
| files, copy, erase, options | the first game's front end (`src/bank_f1.asm`), `shell_mode*.asm`/`.inc` | `shell_mode.py` |
| world maps | bank 5 with tables from `maps.inc`, `shell_map.asm`, `shell_map_sprites.inc` | `shell_maps.py` |
| shops, game over | `shell_shop.asm`, `Shop_Update` | `shell_shops.py` |
| the end | `shell_end.asm`, `.inc`, `Flow_Ending` | `shell_end.py` |
| names and shop lines | bank `$10` | `shell_text.py` |
| GBA rooms, sprites, menu font | | `shell_gba.py` |
| picture to GBC screen | `Shell_LoadScreenMap`, `Shell_LoadScreenTiles`, `LoadScreen` | `shell_screen.py` |

**Pictures.** `shell_screen.fit(picture)` gives 8 palettes, a tile map and at most 512 tiles for a picture whose sides
are multiples of 8; `weight` makes chosen tiles count more. `fit_rows` gives each tile row four palettes of its own; the
title uses it and loads palettes during the picture. A screen is 64 bytes of palettes, 360 attributes and 360 tile
numbers row by row, and the tiles in the order of `LoadTileset`.

**Title.** PRESS and START are the first game's letters, which turn from one word to the other while a light passes over
them. Tiles and colours come from the player's DKC GBC ROM; steps and times are those of `TitleSpriteFrames`.

**File menu.** This is the first game's mode select: Donkey Kong holds the barrel, the coins turn around it. Its paper is
DKC2's treasure map (GBA room 204). `RingTable` in `shell_mode_rings.inc` lists the coins:

| Wheel | Coins |
|---|---|
| first | file 1, 2, 3, copy, erase, options |
| options | sound effects on or off, music test (LEFT and RIGHT choose, A plays), bonus |
| bonus | Funky Fishing and its high scores, both the first game's; `FE_RestartFrontEnd` returns here after them |
| copy from, copy to, erase | files 1, 2, 3; then a question |

B goes back to the coin one came from. A used file shows its time and percentage, an empty one its name. `FE_Enter`
returns with a file to play; everything else stays inside the front end. Its RAM is `$C800` and up. Nothing in banks
`$F0` and `$F1` may move, so replaced code there is padded to its old length and new code stands in the free end of
bank `$F1`. Donkey Kong, the barrel, the coins and the words come from the player's DKC GBC ROM.

**Bonus rooms.** Before a bonus room comes a treasure map with the Kongs that says what to do, as on the GBA
(`BonusIntro_Init`): FIND THE KREMKOIN!, DESTROY THEM ALL! or COLLECT THE STARS!, with waving letters, coins or stars that
fall, and Swanky's music. A, B or START goes on. `shell_splash.py` puts the GBA's layers (backgrounds 143 to 145) together
anew for the smaller screen, with less in them: the map's drawings fainter, the Kongs at 85%, corner stars only in the
picture for the stars, at most three things falling, at the sides. The letters are the first game's: `LETTERS` cuts them
out of the pictures of its menu words, in the colours they have there (red, yellow edge, black shadow).
Palettes work as on the title. `Dkc2_GoToRoom` puts `SPLASH_*` into `wBonusSeconds`, which is no use before the room has
begun; `Dkc2_NextRoom` in bank 0 then takes the title's game states instead of the room's. Warp rooms have no picture.

**Maps.** A map is one row of `MAPS` in `shell_maps.py`: picture, node positions and paths are three separate inputs, so
that another source (such as the SNES version's maps) can be put in later without touching the engine code. The row also
gives the crop, the width and the places in the order in which they open. The picture fills the screen, and the
name stands over it as in the first game (`NAME_LINES`: other sprites begin below it). A place is a `WorldMapLocations` entry; type 6, the first game's Crosshair Cranky, is a world that is not open yet.

**Which levels are open.** `OPEN` in `shell_open.py` lists the levels that are made. The others stand on their map but are
shut, the way ends at the first of them, and a world whose first level is not in the list is shut on the overview.
`make dkc2 SHELL_OPEN=all` opens everything.

**Large maps.** A picture may have up to 32 x 32 tiles; the map moves in both directions with the Kong.

**Donkey Kong Land 2's maps.** With `baserom_dkl2.gb` in place `DKL2_MAPS` puts that game's pictures in place of the GBA's:
the overview, World 1 and Worlds 4 to 8. `shell_dkl2.py` reads them: the tiles are Huffman codes with the tree at `$3d00`,
the tile maps are steps from one tile number to the next. The game shows its tiles inverted (`BGP` `$1b`; `SetBgPalette`
turns that round again on a Super Game Boy), so colour 0 is black. The colours are ours: `PICTURES` fills sky and sea from
the edges and gives the rest its material by areas drawn over the picture, in hues after the GBA's maps (rooms 56 to 63).
`fit` then looks for the eight best sets of four of these colours, without mixing any. Icons are set so that no more than
ten sprites share a line; with the Kong beside an icon it can be a few more. Krem Cauldron is that game's own mix of two
worlds, so Crocodile Cauldron and Krem Quay keep the GBA pictures.

**The Lost World.** Its map is a ring (`ring`, `round_ways`): each level appears when its world's toll is paid, the ways walk
past those that are missing (`WorldMap_NextStep`), and Krocodile Kore comes when the five others and K. Rool Duel are
cleared. The place "Leave" goes back to the kiosk one came from.

**Klubba's toll.** As on the GBA he lets the Kongs into one level of the Lost World in each of Worlds 2 to 6, for 15
Kremkoins each (`ShellKlubba_Toll`, `_Offer`, `_Answer`). What is left is the Kremkoins found less 15 for each toll paid.
While the level behind his kiosk is not in `OPEN` he says that the Lost World is not open yet.

**The GBA's maps in few colours.** Scaled to a third, the GBA pictures are full of grain, and they looked busy beside the
others. A row with `areas` is painted anew (`shell_paint.py`): `snap` takes the grain out, sharpens the edges and gives each
point the nearest colour of a few materials (wall, rock, lava, wood, marsh, trees, roof; four colours each). `areas` says
where only some materials are allowed, so that the rock wall of Crocodile Cauldron takes no lava colours. The scale is the
same both ways and the icons are as large as on the other maps; both maps are 224 points wide and scroll.

**Marks.** After a level's name `Dkc2_MarkLevelName` (`coins.asm`) puts "!" when each of its bonus rooms' Kremkoins was taken
and the level cleared after that; the name is then red. A gold coin follows when its DK coin was found.

**Icons.** Diddy's head and walk, Cranky, Funky and the Kremling on the maps are the first game's, from the player's DKC
GBC ROM. Dixie and Wrinkly are Diddy's face, blinking and talking as Diddy does, under a second layer of sprites with
beret, hair (Dixie's lock at the cheek too) or glasses; Swanky and Klubba are drawn whole. The drawings are in `shell_icons.py`, as letters for pixels.

**The end.** `Dkc2_MarkLevelCleared` sets bit 4 of `wMapFlags` for K. Rool Duel and Krocodile Kore; after the level
`ShellEnd_Start` picks the script (`src/bank_0d.asm`). Both end on the title.

* After K. Rool Duel: Donkey Kong in the Flying Krock, K. Rool in his lair, Cranky, then the cast of characters: seventeen
  pictures like those of the first game's ending, with the GBA's names, sprites, rooms and song. `PAGES` lists them.
* After Krocodile Kore: the shore of Donkey Kong Island with K. Rool's ship and Funky, then the sunset with THE END.

The scenes with a text box are shops with a number of their own (`END_*` in `wLevel`). The pictures lie in banks `$46` to
`$4E`, where the first game's were. Some figures are two layers on the GBA (a Krow and his head, K. Rool and his gun):
`PAGES` takes a list for them.

**Shopkeepers.** Swanky stands in the picture as on the GBA, and so do Wrinkly and Klubba without Donkey Kong Land 2 (`LAYERS`, `POSE`).
The GBA mirrors who stands at the right (bit 0 of the placement's flags), so that he looks at the Kong who comes in. `shell_shops.py` puts a dark line around
each and lets his colours count more than the room's.

Cranky in his rocking chair and Funky with his board are the first game's objects (`ShellOldKeeper_Spawn`), with its
animations and palettes; the GBA's picture is without them (`FIRST_GAMES`).

**Donkey Kong Land 2's rooms.** With `baserom_dkl2.gb` Klubba's Kiosk and Kong Kollege are that game's pictures, coloured by
areas like its maps (`shell_kiosk.py`, mirrored; `shell_kollege.py`, as it is), and their keepers are its animated
sprites (`shell_keepers.py`). `ShellKeeper_Draw` copies a picture's tiles to VRAM bank 0 or 1 by turns when it changes and
puts its sprites into the entries `BuildOAM` left free. Klubba is wider than ten sprites on a line, less the Kong's five,
allow: the background shows each of his three pictures (`.maps`, 7 x 8 tiles, copied in the vertical blank) and sprites
only what the background's palettes get wrong. Without the ROM both are in the GBA's picture and stand still.

**The Kong in a shop.** As in the first game the one who leads stands there: at the left at Cranky's, Funky's and Klubba's,
at the right in Kong Kollege and at Swanky's (`ShellKongPlaces`). The D-pad towards his edge makes him walk out; at Funky's
A makes him jump to the copter. He is an ordinary object (`ShellKong_Update`).

**Text.** Strings are named by their number in the GBA ROM's text bank 0; the text itself is never in the repository.
DKC2 (USA) has English only: the language stays 0, so every player gets English and banks `$11`-`$14` are not reached.
Shop lines are wrapped to pages of three lines of 18 letters, names to lines of 10.

**Saves.** The layout is the first game's. `Save_Checksum` starts from another number (`$d2c2`), so a save of the first
game counts as damaged and its files come up empty. The first game keeps no coins, so ours lie beside it: `sCoins` (`$b500`,
$40 bytes for each file: a byte per level with the Kremkoins in bits 0-2 and the DK coin in bit 4, `COINS_PAID` with a bit
for each toll paid, `COINS_KIOSK` with the world of the kiosk one came through, then a checksum) and a
copy at `sCoinsCopy` (`$b600`). They are written when a coin is taken, read by `Dkc2_InitGame`, copied with the file by
`Dkc2_CopyFile`. A file without a cleared level starts with none.
**Percentage.** `Dkc2_CountCompletion` counts as the GBA does: 4 points for a level, 8 for a boss or a level of the Lost
World, 1 for each Kremkoin, DK coin and golden feather, 15 more for Krocodile Kore; a quarter of the sum is shown, 102% at
most.
The game saves by itself, as the first game does: when a level is cleared or a boss beaten, and when a Kremkoin or
DK Coin is taken. So Wrinkly sells no saves, and her lines about them are left out; she says that it saves and teaches (`LESSONS`).

## Done

* Title, file menu (start, copy, erase with a question, time and percentage), options (sound effects, music test, bonus).
* The overview and all eight maps with Diddy's and Dixie's heads and walks, the shopkeepers, the copter; the way to the next
  place after a first clear; the Lost World with Klubba's toll.
* Percentage, the end after K. Rool Duel and after Krocodile Kore, its names in the first game's menu letters (`LETTERS` in `shell_splash.py`).
* Cranky (greeting, then one of the world's six hints with its level's name, by the GBA's own list), Wrinkly, Swanky,
  Funky (flight), Klubba (shop type 10), game over.
* Of the first game's front end (banks `$F0`-`$FE`) the wheel of coins, Funky's Fishing and the high scores are used.
  Crosshair Cranky, stickers, printer and link cannot be reached.

## Not done

* More games on the bonus ring: Bag a Bug and Expresso Racing (no Crosshair Cranky). The coin that leads to it is in the
  options because the ring of files is full: 90 steps and the memory for a ring allow six coins.
* Swanky has no quiz, Cranky no coins, and Wrinkly's homework (the scrapbook) and Funky's missions are missing. Nothing costs coins.
* Swanky doesn't move: he is part of the picture. So are Klubba and Wrinkly without `baserom_dkl2.gb`.
* The scrapbook: Wrinkly's homework, with pages like the first game's sticker album.
* Of the GBA's ending: the flight of the Krock and its fall into the sea, what moves in the other scenes, Cranky's Video
  Game Heroes with what he says about them, and the staff's names.
