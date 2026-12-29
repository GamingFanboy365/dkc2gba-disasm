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
| `dkc2/levels_data.asm` | level table, starts, descriptors, songs, empty object lists |
| `dkc2/levels_rom0.inc` | map loading and scrolling, instead of the first game's in bank 0 |
| `dkc2/levels.inc` | banks and RAM |

Everything is 2/3 of the GBA size, and a room's top left corner is the map's.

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
Locker, $03 Topsail Trouble, $23 Krow's Nest.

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
not those of the map.

## Adding a room

1. Its number in `LEVELS_ROOMS` (`dkc2/levels.mk`).
2. A line `level RoomNNN, kind, song` in `dkc2/levels_data.asm`; kind $07 is
   under water.
3. Its label in the empty object lists there, and, if a level number leads to
   it, a line in `DKC2_LevelTable`.

A sky or far background is drawn by the function that `BACKDROPS` in
`levels_picture.py` names for its map number. Without one it is black: only
World 1's three are there.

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
| `room`, `name`, `scale` | number, name in the GBA game, 2/3 |
| `size`, `used` | the map, in whole blocks; the part that is the room |
| `blocks`, `vertical_map` | size in blocks of 32 pixels; 64x64 map instead of 256x16 |
| `block_map` | rows of block numbers, as `ApplyMapPatch` takes them |
| `entries` | entry number or `star`: `x`, `y`, `facing` (1 right, -1 left) |
| `camera_regions` | `left`, `right`, `top`, `bottom`: what may be seen while the Kong is between left and right |
| `zones` | `type`, `param` (as in the GBA game), `name`, `box`, `points`. Names: `pit`, `climb`, `climb_drop`, `hang`, `camera`, `camera_free` |
| `polygons` | `solid`, `points`: the ground as the GBA game has it |
| `ground` | per pixel column, run lengths of the grounds in it: y, one way or not, slope * 16 |
| `water` | see below; null in dry rooms |

`check_NNN.png` shows the level with its ground: red is ground, pink a deck
that can be jumped through, blue a ceiling.

## Water with a surface

Lockjaw's Locker (4) and its two side rooms (76, 77) have a water surface. It
does not come from zones but from actors of class 44, WaterArea: the first one
sets the surface at the start, the others move it when the leading Kong gets
to one side of them. Room 4 starts dry (surface at 777, the Kong at 1) and is
flooded in steps.

Nothing uses this yet: the engine swims all through a level of kind $07.
`wRoomWater` holds the address of the room's table in bank `LEVEL_DATA_BANK`,
or 0:

```
    dw x, surface        ; one per start: the one with the Kong's x
    dw $ffff
    db type              ; bits 0-1 the side, bit 6 Lockjaw comes,
                         ; bit 7 gone if he starts at the star barrel
    dw x, y, surface, speed
    ...
    db $ff
```

A Kong is in the water if his y is at or below `surface` (it may be negative:
all is flooded). Sides: 0 left of x and above y, 1 right and above, 2 left and
below, 3 right and below. Then the surface moves to the new height at `speed`
(1/256 pixel per frame), and that trigger is used up. In the JSON the same is
in `water`: `start` by entry number, `triggers` as a list.

Which start belongs to which WaterArea was guessed from the distance between
them. The picture is the same above and below the surface.

## How the picture is made

Playfield layers and backdrop are painted into one flat picture, scaled down
in linear light. All tiles together choose 8 palettes of 4 colours; an average
colour that is off counts three times, because it shows as a square. Tiles
that look alike are merged. Tiles in front of the Kongs do without colour 0,
which is transparent there. A room lower than the screen (warp rooms, 128
lines) is continued by its reflection.

## Scrolling

A room has up to 4095 tiles, more than VRAM holds, so tiles are loaded as they
come near. `UpdateMapScroll` keeps a window of 24x21 tiles around the screen:

- WRAM bank 5, `wTilePlace`: where in VRAM each tile of the room is.
- WRAM bank 6: how many cells of the window use each VRAM tile, whose it is,
  which are free, and a ring of tiles still to copy.
- Odd tile numbers go to VRAM bank 1, even ones to bank 0. The converter
  numbers them so that no window needs more than 255 in either, and stops if
  that fails.
- Tiles are copied in VBlank by general DMA, and by HBlank DMA if there are
  too many or time is left. The map cells follow in the next VBlank.

RAM: $C380-$C3FF, and WRAM banks 5 and 6 while a level runs.

Map header, 17 bytes: bank of the blocks, bank of the terrain types, flags
(bit 0: 64x64 map); camera regions; bank and first number of the tiles; bank
of the packed maps, then the maps of block numbers low, high, and of terrain;
water table. A block is 16 cells of tile low byte and attributes (bits 0-2
palette, 3-6 tile high bits, 7 in front of sprites).

`ApplyMapPatch` (hl: address in `LEVEL_DATA_BANK`) replaces blocks in a
running level: `db column, row, width, height`, then for each block, row by
row, `dw` block number (as in the JSON's `block_map`) and `db` terrain type
(as in the packed map's third layer). `SetMapCell` does one block (b row, c column, hl to the three bytes). Both leave WRAM bank 4
mapped, as objects expect.

Banks: $CC data, $7F packed maps, $CD-$DF and $76-$7E tiles, blocks and
terrain. World 1 leaves about one bank and a half free.

## Checked

- Pirate Panic walked from start to end with jumps: stairs, slopes, barrels,
  walls, the gap in the hull and the way behind it.
- The start and star barrel of rooms 1-5, the start of 6 and of all bonus
  rooms.
- `levels_check.py` on all twenty rooms: no wrong tile, but in some runs
  one that came a frame late in Lockjaw's Locker.

## Not done

- Water with a surface, see above.
- No parallax: sky and playfield scroll as one.
- One camera region for a whole room that is higher than 512 pixels or in a
  64x64 map: Lockjaw's Locker's inner camera line is missing.
- Rooms higher than 2048 or wider than 8192 pixels stop the converter, because
  no map here is that big: Target Terror, Rickety Race, Haunted Hall;
  Kannon's Klaim, Squawks's Shaft, Slime Climb, Parrot Chute
  Panic, Windy Well, Castle Crush, Chain Link Chamber, Toxic Tower, Black Ice
  Battle.
- Ropes, hooks and pits are only in the JSON. Below the picture a Kong dies by
  the engine's own rule.
- Nothing leads to the bonus rooms or out of the levels yet: those are objects.
- Other worlds: the converter was run on all rooms and gets through all other
  levels, but only World 1's were looked at and played. Their far
  backgrounds have no `BACKDROPS` function yet.
