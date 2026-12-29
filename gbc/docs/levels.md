# DKC2's levels

`dkc2/tools/levels_convert.py outdir room...` turns rooms of the GBA game into
levels for the engine. `dkc2/levels.mk` runs it for the rooms in
`LEVELS_ROOMS`: World 1's six levels (1-6) and their bonus and warp rooms
(65-67, 69-79). Everything it makes goes to `build/gen/levels/`.

| File | Holds |
|---|---|
| `dkc2/tools/levels_gba.py` | reads a room of the GBA game: layers, polygons, zones, actors |
| `dkc2/tools/levels_picture.py` | one flat picture, 8 palettes, few tiles |
| `dkc2/tools/levels_ground.py` | polygons to ground heights, slopes, camera regions |
| `dkc2/tools/levels_convert.py` | puts the parts into ROM banks, writes the files |
| `dkc2/tools/levels_check.py` | plays a level and compares the screen with the map |
| `dkc2/tools/levels_jumps.py` | lists the jumps on the way to the goal that are too far |
| `dkc2/levels_data.asm` | level table, starts, descriptors, songs, empty object lists |
| `dkc2/levels_rom0.inc` | map loading and scrolling, instead of the first game's in bank 0 |
| `dkc2/levels_terrain.inc` | finding the ground, for rooms that are higher than the first game's |
| `dkc2/levels_left_out.inc` | stands in for the entrances of the first game's levels, which are left out |
| `dkc2/levels.inc` | banks and RAM |

Everything has the GBA's size: one GBA pixel is one GBC pixel, and a room's
top left corner is the map's. The scale is `SCALE` in `levels_gba.py`, with
`gbc(v)` to turn a GBA coordinate into ours; other tools import them.

## Getting into a level fast

`tools/emu/gbrun dkc2.gbc` takes these lines from standard input:

```
run 120
poke wLevel 21
poke wKongs 02
poke hGameState 04
run 350
```

That starts level $21; the Kong can be moved after about 200 frames. World 1:
$21 Pirate Panic, $01 Mainbrace Mayhem, $04 Gangplank Galley, $13 Lockjaw's
Locker, $03 Topsail Trouble, $23 Krow's Nest. World 2: $0C Hot-Head Hop, $10
Kannon's Klaim, $05 Lava Lagoon, $0E Red-Hot Ride, $15 Squawks's Shaft, $24
Kleever's Kiln.

For a star barrel or a bonus room name the start itself. Take the address of
`DKC2_Entrance_RoomNNN_Start` or `_Star` from `dkc2.sym` and poke it, low byte
first, instead of the level:

```
run 120
poke wLevelEntrance LLHH
poke hGameState 01
run 350
```

`python3 dkc2/tools/levels_check.py [room...]` does this, leads the Kong
through the room at 6 pixels a frame and counts tiles on the screen that are
not those of the map. Then it puts him just above the ground at up to 200
places and compares the height the engine finds with the JSON's. Both stop
early where he leaves the room by an exit, its goal or because time is up. If `make dkc2` misses `levels_maps.inc`, delete
`build/dkc2/levels_data.d`, which is from an older version.

## Adding a room

1. Its number in `LEVELS_ROOMS` (`dkc2/levels.mk`).
2. A line `level RoomNNN, kind, song` in `dkc2/levels_data.asm`; kind $07 is
   under water.
3. If a level number leads to it, a line in `DKC2_LevelTable` there and its
   bonus flags in `LevelBonusMasks` (`src/bank_0f.asm`).
4. Its number in the lists at the top of `dkc2/tools/objects_convert.py`.

A sky or far background is drawn by the function that `BACKDROPS` in
`levels_picture.py` names for its map number. Without one it is black; those of
worlds 1 and 2 are there.

## Objects

A room's object list is `DKC2_LevelObjects_RoomNNN`. As long as `DKC2_OBJECTS`
is not defined they are all one empty list. The part that has the lists
defines all of those labels, in any bank, and puts this in its `.mk`:

```
dkc2.gbc: RGBASM += -D DKC2_OBJECTS
```

(then build once from `touch dkc2/levels_data.asm`). It also makes the Kong
start in the star barrel (`STAR_BARREL_ENTRY` 3) instead of standing at its
place, so the list needs the barrel there. Starts as numbers:
`RoomNNN_ENTRY_0_X`, `_Y`, `_LEFT`, the same with the other entry numbers, and
`RoomNNN_ENTRY_STAR_X`.

## `room_NNN.json`

All in GBC pixels from the room's top left corner.

| Field | Holds |
|---|---|
| `room`, `name`, `scale` | number, name in the GBA game, [numerator, denominator]: [1, 1] |
| `size`, `used` | the map, in whole blocks; the part that is the room |
| `blocks`, `vertical_map` | size in blocks of 32 pixels; higher than 512 pixels |
| `block_map` | rows of block numbers, as `ApplyMapPatch` takes them |
| `entries` | entry number or `star`: `x`, `y`, `facing` (1 right, -1 left) |
| `camera_regions` | `left`, `right`, `top`, `bottom`: what may be seen while the Kong is between left and right |
| `zones` | `type`, `param` (as in the GBA game), `name`, `box`, `points`. Names: `pit`, `climb`, `climb_drop`, `hang`, `camera`, `camera_free` |
| `polygons` | `solid`, `points`: the ground as the GBA game has it |
| `ground` | per pixel column, run lengths of the grounds in it: y, one way or not, slope * 16 |
| `water` | see below; null in dry rooms |

`check_NNN.png` shows the level with its ground: red is ground, pink a deck
that can be jumped through, blue a ceiling.

`vertical_map` tells the objects' part how to sort its lists: in such a room
the engine looks for objects by squares of 128 pixels instead of by columns.
In World 1 these are 2, 4, 5, 69, 71, 76 and 79.

## Water with a surface

Lockjaw's Locker (4) and its two side rooms (76, 77) have a water surface that
moves. It does not come from zones but from actors of class 44, WaterArea: the
first one sets the surface at the start, the others move it when the leading
Kong gets to one side of them. Room 4 starts dry (surface at 1166, the Kong
falls from y 1 to the ground at 1126) and is flooded in steps.

`dkc2/levels_water.asm` (bank $57) runs once a frame at the end of
`UpdateMapScroll`, in rooms whose map header names a water table; it changes
nothing in the first game's own code for walking and swimming:

- The low digit of `wLevelKind` is 7 (under water) while the leading Kong's
  feet are 24 pixels or more below the surface, else 0. Everything in the
  engine that asks for the kind (after a swap, a hit, a cannon, an animal) then
  picks the right handler by itself.
- A Kong who gets that deep while he walks, jumps, rolls, crouches, carries a
  barrel or his partner starts to swim (`Player_SetKongSwimming`); barrel and
  partner are let go. On ropes, in barrels, when hurt or leaving, he is left
  alone until that is over.
- A swimming Kong gets no higher than 12 pixels below the surface. From less
  than 24 he jumps out with the jump button, and where the ground is that high
  he stands. These numbers are the GBA's.
- Enguarde stays 14 pixels or more below the surface (the GBA only tests him
  at that depth; what he does there was not looked into).
- Flotsam, Lockjaw and Shuri stay 12 pixels below it (`Water_ReturnFish`,
  `Water_KeepFishBelow`, called from `objects_main.asm`), and a Flotsam rises
  back to its place with the water, as on the GBA.
- Bubbles are only drawn below it (`IsBubbleShown`).

The picture below the surface is darker and bluer. The converter writes a
second set of 8 palettes behind the first (`under_water`; the colours are a
guess, the GBA draws waves and a lighter surface instead). Both lie in
`wBGPalettesOut`, so fades work on both. An LCD interrupt at the line above the
surface loads the second set, which takes the three or four lines from there
on, and one at line 152 the set for the top of the next picture
(`levels_water_rom0.inc`). In the top 4 and the bottom 7 lines of the screen
the surface is not shown: all is under water there, or all above it.

`wRoomWater` holds the address of the room's table in bank `WATER_BANK`, or 0:

```
    dw palettes          ; from hot to cool water, 0 = the water does not hurt
    dw x, surface        ; one per entry point: the nearest one counts
    db star              ; 1 = the star barrel
    ...
    dw $ffff
    db type              ; bits 0-1 the side, bit 6 Lockjaw comes,
                         ; bit 7 gone if he starts at the star barrel
    dw x, y, surface, speed
    ...
    db $ff
```

Sides: 0 left of x and above y, 1 right and above, 2 left and below, 3 right
and below. A trigger counts from when the view first comes near it (as on the
GBA, where it is an object). Once the Kong is on its side the surface moves to
the new height at `speed` (1/256 pixel per frame), and the trigger is used up.
One trigger is looked at per frame. In the JSON the same is in `water`:
`start` by entry number, `triggers` as a list.

Which start belongs to which WaterArea was guessed from the distance between
them. Not made: Klomps slowed down under water, the Lockjaws that a trigger can
call (bit 6; no trigger of Worlds 1 and 2 has it).

When the leading Kong gets into the water (12 pixels deep) or out of it, a
splash stands on the surface and `SFX_DKC2_SPLASH` is heard. Only his: barrels
and enemies make none. While the surface moves, `SFX_DKC2_WATER` is played over
and over; it takes the noise channel from the music for that time.

### Hot water

Lava Lagoon's water (9) hurts from the depth at which a Kong swims, as a touch
of an enemy does: blinking and invincible Kongs are safe (`Water_Hurt`). The
Clapper, a seal, cools it. As on the GBA (`LavaLagoonFx_Draw`):

- `wWaterCool` (word) is the number of frames the water stays cool. The Clapper
  is to set it to its first parameter * 15 / 64, 300 to 1200 frames.
- `wWaterBlend` goes from 0 (hot) to 256 (cool) in 32 frames when that begins,
  and back in 256 frames after it. The water hurts only at 0.
- The colours follow in 8 steps (`heated` in the converter): 12/16 of the GBA's
  orange over 4/16 of the picture when hot, those of other water when cool.

**The Clapper is not made yet**, and without him the level cannot be crossed. So
`WATER_WITHOUT_CLAPPER` in `levels.inc` is 1: the water starts cool and stays
so. Set it to 0 when he is there. The warp room 88 looks hot but does not hurt,
on the GBA too.

## How the picture is made

Playfield layers and backdrop are painted into one flat picture, with the
GBA's own pixels; nothing is resampled. All tiles together choose 8 palettes
of 4 colours; an average colour that is off counts three times, because it
shows as a square. Tiles that look alike are merged. Tiles in front of the
Kongs do without colour 0, which is transparent there. A room lower than the
screen is continued by its reflection.

Rooms with the same palette and tiles in the GBA game (Pirate Panic, Gangplank
Galley and their bonus rooms, for instance) share palettes, tiles and blocks
in the ROM. If they have more than 4095 tiles together, the largest room gets
its own.

## Scrolling

A room has up to 4095 tiles, more than VRAM holds, so tiles are loaded as they
come near. `UpdateMapScroll` keeps a window of 24x21 tiles around the screen:

- WRAM bank 5, `wTilePlace`: where in VRAM each tile of the room is.
- WRAM bank 6: how many cells of the window use each VRAM tile, whose it is,
  which are free, and a ring of tiles still to copy.
- Odd tile numbers go to VRAM bank 1, even ones to bank 0. The converter
  numbers them so that no window needs more than 255 in either, and stops if
  that fails. World 1 needs at most 238.
- Tiles are copied in VBlank by general DMA, and by HBlank DMA if there are
  too many or time is left. The map cells follow in the next VBlank.

The map lies in WRAM banks 1 to 3 (block number low, high, terrain type), row
after row, as wide as the room is. WRAM bank 7 has the address of every row.
So the shape of a room does not matter, only blocks across times (blocks down
+ 1), which may be 4096, and 511 rows.

RAM: $C380-$C3FF, for the water $C350-$C36D, and WRAM banks 5, 6 and 7 while a
level runs.

Map header, 22 bytes: bank of the blocks, bank of the terrain types, flags
(bit 0: higher than 512 pixels); blocks across, end of a map layer; camera
regions; bank and first number of the tiles; bank of the packed map, addresses
of its layers of block numbers low, high, and of terrain; water table (bank
$57); number of columns with the second terrain bank. A block
is 16 cells of tile low byte and attributes (bits 0-2 palette, 3-6 tile high
bits, 7 in front of sprites).

`ApplyMapPatch` (hl: address in `LEVEL_DATA_BANK`) replaces blocks in a
running level: `db column, row, width, height`, then for each block, row by
row, `dw` block number (as in the JSON's `block_map`) and `db` terrain type
(as in the packed map's third layer; left of the split
it is a type of the second bank). `SetMapCell` does one block (b row, c
column, hl to the three bytes). Both leave WRAM bank 4 mapped, as objects
expect. Columns and rows are bytes, so blocks beyond 255 cannot be replaced;
World 1 has none.

A terrain bank holds 255 types of 32x32 pixels. A room with more has two: the
columns of blocks before the split use the bank after the other's
(`wTerrainSplit`). In World 1 only Lockjaw's Locker needs that (381 types, split
at column 30), so all heights are now those of the GBA's polygons.

An object that falls one pixel past ground that can be jumped through may land
in the next cell, where there is nothing: `GetTerrainUnderObject` then looks at
the last rows of the cell above too. Without that the Kong fell through some
rigging and planks, such as Mainbrace Mayhem's at 270,1887.

## Camera

How the view follows the Kong is the first game's code, unchanged. The rooms
only set its limits, in the first game's own form: regions side by side, each
with a highest and a lowest line that may be seen.

The GBA game has solid shapes that push the corners of its view out instead,
often with sloping edges. A region allows all that those shapes allow anywhere
in it, so no limit hides what the GBA shows. Regions are at least 160 pixels
wide, and neighbours differ by at least 24 pixels. The view itself is smaller,
160x144 instead of 240x160.

Left out, because the first game's camera never does this:

| Room | GBA | Here |
|---|---|---|
| 4 Lockjaw's Locker | a camera shape across the room (x 676-1924, y 412-476) keeps the upper and the lower half apart | the view moves on over it; crates of the other half can be seen |
| 4 | camera shape along the top (x 362-1988, down to y 44) | the crates of the ceiling can be seen |
| 4 | zones at x 812-976, y -112-180 and x 1152-1316, y -26-266: the view stays at the zone's left edge, and the Kong cannot get back past it | the view follows him, he can turn back, and what lies ahead (up to x 1052 and 1392) comes into view only as he gets nearer |
| 4 | zone at x 1266-1430, y 674-820: the same with the zone's top, he cannot swim back up | the same |
| 2, 5, 6 | `camera_free` zones, where the camera shapes do not count | nothing is lost: 2 and 5 have no shapes, and 6 is open at the top |

Compared with `dkc.gbc` in one run of each game (position of the Kong on the
screen, frame by frame, away from the limits):

- Standing, walking both ways, running to the right, turning, jumping and
  running jumps: the same, or 1 pixel off for a moment while his speed's
  fractions differ.
- After a roll or run begun to the left with the run button while he looks to
  the right, the first game keeps the look-ahead to the right (the Kong stays
  at x 31) until he stops. Here it turns at once (he moves to x 90). This
  comes from the Kongs' moves (`Kong_SetLook`), not from the levels.

## ROM

Banks: $CC data; part of $57 the water; tiles, blocks, terrain and maps in
`RUNS` of `levels_convert.py`: $76-$7D, $81-$8A, $90-$9F, $A4-$AE, $B0-$CB,
$CD-$DF and $E0-$EB, 104 banks. Most of them held the first game's
levels, which are left out of this build (`IF !DEF(DKC2)`), with the part of
bank $04 that names them: level table, entrances, level descriptions, map
headers. $EC is kept for the maps, $A2 has the rooms' lists of objects.

`levels_convert.py <directory> --look <rooms>` converts any rooms without
looking for space in the ROM; `check_NNN.png` in the directory shows the
picture with the grounds, the last line how many banks they take.

What each world takes, in banks of 16 KB, main levels with bonus and warp
rooms:

| World | Banks | |
|---|---|---|
| 1 | 38.8 | in the game |
| 2 | 37 | in the game; 27 without its far backgrounds |
| 3 | 44 | without; room 16 is a guess |
| 4 | 52 | without; rooms 20-23 are guesses |
| 5 | 49 | without; room 28 is a guess |
| 6 | 32 | without |
| 7 and Lost World | 53 | without; rooms 40, 44 and 158-161 are guesses |
| all | 306 | more than the 256 of a 4 MiB ROM |

The levels of worlds 3 to 7 will take more with their backgrounds: World 2 grew
by 38%.

Worlds 1 and 2 leave 28 of the 104 banks ($B6-$CB in part, $A4-$AE, $E0-$EB): a
part of World 3, if enemies, music and pictures of later worlds need none of it.

More could be freed: in banks $0B, $0C, $06 and $80 the first game's object lists,
camera regions and object palettes of levels are named by nothing any more.

All worlds need a ROM of 8 MiB, or much plainer pictures. The MBC5 can address
512 banks, but the engine writes only the low 8 bits of a bank number.

Rooms the converter stops at: more than 4096 blocks in Hornet Hole (20),
Target Terror (21), Bramble Scramble (22), Rickety Race (23), Haunted Hall
(28), Screech's Sprint (40) and Klobber Karnage (44); more than 4095 tiles in
Rattle Battle (16).

## Jumps

The Kongs jump as in the first game: measured there, a running jump goes 71 to
74 pixels up and 88 far; the GBA's goes 67 up and 123 far. `levels_jumps.py`
looks for the way from start to goal (the Kremkoin in a bonus room) that needs
the least, over ground, ropes, hooks and barrels that shoot, and lists every
jump on it that takes more than 70 pixels up or 80 far on level ground.
Enemies, tires, crates and carried barrels are not counted as help. It does not
play the game: how near he must get to a rope or a hook (16 pixels to the
side, 24 up) is a guess.

| Room | Too far |
|---|---|
| 1, 2, 3, 5 | none |
| 65, 66, 69, 70, 71, 79 | none |
| 74 Gangplank Galley, second bonus room | from the hook at 23,169 to the one at 104,125: needs 2 pixels more than the limits; the GBA's jump is enough |
| 78 Topsail Trouble, first bonus room | from the ground at 284,224 up to 324,150: 74 high. The GBA's jump is too low for it too; Rattly stands at the start |

No way was found in 4 and 76, where he swims. 6, 67, 72, 73, 75 and 77 have no goal of this kind.

Just within the limits, so a place to look at first when the hooks work:

| Room | Jump |
|---|---|
| 3 Gangplank Galley | from the ground at 3668,256 to the hook at 3735,188; between the hooks at 5748,241 and 5828,207 |
| 5 Topsail Trouble | from 52,2554 to the hook at 102,2452; from 508,2186 to the hook at 473,2082; from 100,1978 to the hook at 35,1900 |

## Checked

- Pirate Panic played from start to end with running, jumping and turning
  only, past the target at 5285.
- Pictures of rooms 1-5 at eight or more places along the way, of the star
  barrels, and of the start of all twenty rooms.
- `levels_check.py` on all rooms of World 1: no wrong tile, no wrong height.
- Water, by script with screenshots: the dry start of Lockjaw's Locker, falling
  in, swimming, jumping out onto the first crates, eight of its nine triggers,
  the water reaching a standing Kong, a Kong with a barrel and one with his
  partner on his shoulders, swapping above and below, Enguarde at the surface,
  pause, a lost life and the game over screen after it, rooms 76 and 77.

The other levels were not played through: they need ropes, hooks, barrels or
the water.

## Not done

- No parallax: sky and playfield scroll as one.
- Pits are only in the JSON (ropes and hooks: `objects.md`). Below the picture a
  Kong dies by the engine's own rule.
- Of worlds 3 to 7 only the converter was run; their far backgrounds have no
  `BACKDROPS` function yet.

## World 2, Crocodile Cauldron

Rooms 7 to 12 and their bonus and warp rooms (81-95, 167, 211) are in the game;
their level numbers are in `port.md`. Checked:

- The six levels by number, all star barrels and all 17 side rooms: they load,
  the pictures are right, the Kong stands on the ground.
- `levels_check.py`: no wrong tile. It names a few heights in rooms 7, 9 and
  10; looked at one by one, they are steep edges he slides off, or the place
  after such a fall or a hit, not wrong ground.
- Lava Lagoon: he starts dry and jumps in; hot water with one and with two
  Kongs, cooling and warming up (in a build with `WATER_WITHOUT_CLAPPER` 0).
  The room has 478 kinds of terrain; two banks hold them, with heights that are
  off by at most one pixel.
- Lava needs no code: every pit zone (type 3) of these rooms lies at the bottom
  of the camera or below it, where a Kong dies by the engine's own rule. Nothing
  else in these rooms' own data hurts: zones of type 20, which seem to be the
  brambles of later worlds, do not occur in worlds 1 and 2.

Missing: the objects World 1 does not have (`build/gen/objects/report.txt` lists
them per room). Hot-Head Hop cannot be crossed without the crocodile heads: its
star barrel shoots the Kong out over the lava to where the first one swims. The
sizzle when a Kong falls into the lava is not made. How high the volcano stands
behind the levels is a guess (`LAVA_EDGE`), the GBA moves its three layers at
different speeds.
