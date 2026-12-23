# Unused and leftover content

Room and class numbers are the USA ones. "Confirmed" means the data itself shows it. "Candidate" means that no use has
been **found** so far: no constant in the code, no actor class, no placement and no map node points at it. Tables and
computed indices can still use a candidate, so do not quote those as unused.

## Confirmed

* **Rooms 147 and 148, `INVALID`, and 176, `NOT USED`**: placeholder records with no palette, objects or actors.
  147 and 148 point at layer data 0, so a viewer shows garbage; 176 has no layers.
* **Audio driver error messages** (`0x08033918` onwards): about 30 developer strings, such as
  `AUDIO ERROR, too many notes on channel 0.increase polyphony RAM`, `freq of sample unusually high`,
  `requested playback freq exceeds max freq`.
* **Unreferenced functions**: 180 functions in the USA version that no branch or pointer in the ROM refers to. They are
  marked `unreferenced` in `asm/<ver>/functions.txt`. The largest group is in `0x08003C3C`-`0x08004784` (30 functions).
  They include `Snd_PauseMusic`, `Snd_ResumeMusic` and `Snd_SetTempo`. ARM functions are not checked.
  `make fixed` puts new code in four of them: `Player_IsInUpdraftDup`, `Room_CountPlacedEnemies`,
  `Diddy_StateDieFallBack` and `Vec3_RotateEuler`.

* **Actor placement list 172** (174 in Japan): three Klingers at (109,72), (157,93) and (205,45). No room uses it.
* **Tile map 15**: 20 × 262 blocks, 480 × 6288 pixels. No room uses it. It is almost empty
  except for five copies of one small piece, and its block numbers don't fit the bramble set of its neighbours.
  Probably what is left of a very tall layout that was cut.

## Unused graphics

`python3 tools/extract.py us --only unused` (or `eu`, `jp`) draws these from your own ROM.

| Graphic | Sprite bank USA / Europe / Japan | |
|---|---|---|
| **"REPLAY" logo** | 339 / 325 / 328 | red letters with a yellow edge, the same in every version. No code, actor class, table or placement refers to it. The game has no replays, so perhaps a feature that was dropped. |
| **Faint grey dust** | 374 / 360 / 363 | two short animations, 11 frames. No reference found. |

No other sprite bank turned out to be unused. Earlier versions of this page listed about 40 candidates, among them the stopwatch
marked "10" (bank 99). They are loaded through tables or by calculated numbers: the stopwatch is a pickup in Funky's Flights worth ten
seconds, and 101 to 106 are the other pickups there.

## Two test rooms in the Japanese ROM

The Japanese ROM has data for two rooms that no version can enter. No room record points at them and no code was
found that loads them.

| | Room A | Room B |
|---|---|---|
| made from | Pirate Panic | Mainbrace Mayhem |
| size | 5376 × 384 px | 576 × 2016 px |
| tile map | 268 | 269 |
| metatiles, tiles, palette | 9, 18 (Pirate Panic's), 343 | 26, 22, 344 (its own set, 745 of 756 tiles the same) |
| object list | 164: 24 entries, 8 as in Pirate Panic | 165: 29 entries, 5 as in Mainbrace Mayhem |
| actors | 166: 18 of them | 167: 5 of them |

* **Room A** is Pirate Panic's deck cut up and put together differently, with a hole broken right through the hull. A Kong cannon with its
  cannonball stands near the start, a rolling tyre lies in a pit, and nine auto-fire and arrow barrels are lined up below the ship where
  nobody could reach them.
* **Room B** is the rigging of Mainbrace Mayhem with 143 of its 2016 blocks changed, two hooks and a DK Barrel.

They look like places where somebody tried objects out. All three versions have two blanked room records called `INVALID` (147 and 148),
which may have been these two; that is a guess. Why only Japan still has the data can't be seen from the ROM. Most
likely it was simply packed along with everything else, and left out when the other two were packed.

## Unused or invisible text

* **826 and 827**, "BEST " and "RARE ": no use found (candidates).
* **156**: each language has a full list of language names, but the options menu shows only the current one.

## Candidates

* **Room 0, `SPRITE GRID`**: a plain screen-sized grid of lines, which by its name was for checking sprites. No code
  constant, map node, bonus barrel or room warp loads it.
* **Room 149, `Title Page`**: no first or second layer. No loader found (room 174 is `Rare/Nintendo Logos`).
* **Rooms 224-226, `PARADE`, `STANDARD ENDING`, `FINAL ENDING`**: records without any layer. No loader found.
* **Duplicate names**: `Save Select` is rooms 204 and 229, `FF Options Menu` 142 and 230. Both of each pair are loaded
  by code, so they are not unused.
* **Sound effects** never requested with a constant: 37, 39, 107, 108, 125, 135, 156, 171, 173, 182, 218, 219, 236,
  249, 251-254, 259, 277, 279, 285, 293, 299, 300, 309.
* **Actor classes** neither placed in a room nor spawned with a constant: 0, 5, 36, 153-158, 160, 228, 229, 244-250, 258,
  264, 266, 309, 317, 320, 321, 323-327. Most sit next to spawned classes and are probably spawned through a table (Kloak's throws, K. Rool's shots,
  Cranky's trophies). 33 (banana) was left out: bananas come from object lists.
  43 (`KrowEggProp`) is placed in one list only, that of the Japanese test room A above.

## Not unused, although DKC3 suggests it

DKC3 GBA still contains code for objects it never places. In DKC2 the same code is live: the skull cart (DKC3's "unused
toboggan"), Glimmer and the ambient critters.
