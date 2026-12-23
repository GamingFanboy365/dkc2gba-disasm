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

## Candidates

* **Room 0, `SPRITE GRID`**: a plain screen-sized grid of lines, which by its name was for checking sprites. No code
  constant, map node, bonus barrel or room warp loads it.
* **Room 149, `Title Page`**: no first or second layer. No loader found (room 174 is `Rare/Nintendo Logos`).
* **Rooms 224-226, `PARADE`, `STANDARD ENDING`, `FINAL ENDING`**: records without any layer. No loader found.
* **Duplicate names**: `Save Select` is rooms 204 and 229, `FF Options Menu` 142 and 230. Both of each pair are loaded
  by code, so they are not unused.
* **Sprite banks** without a class or a constant that loads them: 17, 39, 41, 47, 49, 98, 99, 101, 103-106, 120, 122-124,
  139, 204, 206-208, 210, 220-222, 261-265, 271-274, 303, 339, 351, 369, 374, 378, 379, 387, 389. Several are clearly picked by index
  (crate pictures 261-265, sign pictures 271-274, level pictures 204-210).
  To check first: 339, a "REPLAY" logo, and 99, a stopwatch marked "10".
* **Sound effects** never requested with a constant: 37, 39, 107, 108, 125, 135, 156, 171, 173, 182, 218, 219, 236,
  249, 251-254, 259, 277, 279, 285, 293, 299, 300, 309.
* **Actor classes** neither placed in a room nor spawned with a constant: 0, 5, 36, 153-158, 160, 228, 229, 244-250, 258,
  264, 266, 309, 317, 320, 321, 323-327. Most sit next to spawned classes and are probably spawned through a table (Kloak's throws, K. Rool's shots,
  Cranky's trophies). 33 (banana) and 43 were left out: bananas come from object lists, 43 is unresolved.

## Not unused, although DKC3 suggests it

DKC3 GBA still contains code for objects it never places. In DKC2 the same code is live: the skull cart (DKC3's "unused
toboggan"), Glimmer and the ambient critters.
