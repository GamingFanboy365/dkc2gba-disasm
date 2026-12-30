# DKC2's levels

`dkc2/tools/levels_convert.py outdir room...` turns rooms of the GBA game into
levels for the engine. `dkc2/levels.mk` runs it for the rooms in
`LEVELS_ROOMS`: the levels of all worlds (1-50) and their bonus and warp
rooms, 143 in all. Everything it makes goes to `build/gen/levels/`.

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
| `dkc2/levels_water.asm`, `dkc2/levels_floor.asm` | water with a surface; the rising floor and ice |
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
Kleever's Kiln. World 3: $06 Barrel Bayou, $07 Glimmer's Galleon, $08 Krockhead
Klamber, $09 Rattle Battle, $0A Slime Climb, $0D Bramble Blast, $25 Kudgel's
Kontest.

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
`levels_picture.py` names for its map number. Without one it is black.

An entry point is where the GBA's marker is (`entrances` in `levels_convert.py`).
Of 77 that are used after a bonus or warp room, 70 throw the Kong downwards on the
GBA, so he falls from there to the ground. `THROWN` names the three where he would
fall into a pit, since these throw him sideways or into a barrel: they have the
place where he lands. In rooms 49, 105 and 168 (`IN_BARREL`) he starts at the marker's place
too, in a barrel that shoots him up, and that barrel is among the room's objects.

An entry point below a deck, through which the GBA lets the Kong jump in (room
167), is moved up onto the deck.

### World 3

From the GBA's table of bonus rooms (`gBonusRooms`), in its order:

| Room | Bonus rooms | Others |
|---|---|---|
| 13 Barrel Bayou | 97, 96 | |
| 14 Glimmer's Galleon | 98, 99 | 168, the deck with the goal: room 14 has none of its own |
| 15 Krockhead Klamber | 100 | |
| 16 Rattle Battle | 101, 103, 104 | 102, where the Kongs become Rattly |
| 17 Slime Climb | 106, 105 | |
| 18 Bramble Blast | 107, 108 | |
| 19 Kudgel's Kontest | | |

103 has the colours of Slime Climb but belongs to Rattle Battle.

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

Lockjaw's Locker (4) and its two side rooms (76, 77), Lava Lagoon (9) and Slime
Climb (17) have a water surface that moves. It does not come from zones but from actors of class 44, WaterArea: the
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
guess, the GBA draws waves and a lighter surface instead). Slime Climb's are
green (`SLIME_WATER`), measured in pictures of the GBA game. Both lie in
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
them. Not made: Klomps slowed down under water.

A trigger with bit 6 calls the Snapjaw, one without sends him away. In Slime
Climb all WaterAreas have the bit, those at the start too: he is always there
(`W3_SpawnSnapjaw`). Clapper's Cavern (36) has both (`wWaterSnapjaw`, `W6_Snapjaw`).
The GBA makes him an actor of class 124 at the leading Kong's x and 180 pixels
below the top of the view, and moves him up to that line when he is lower
(`WaterArea_SpawnLockjaw`).

A table with 16 triggers is the most (`wWaterAwake`); Slime Climb has 15.

The swamp of the bayou rooms (13, 15, 19, 96, 97, 100) is no such water. Who
falls in is lost, on the GBA with a splash (`Room_HasWaterPit`), here below the
picture like in any pit.

When the leading Kong gets into the water (12 pixels deep) or out of it, a
splash stands on the surface and `SFX_DKC2_SPLASH` is heard. Only his: barrels
and enemies make none. While the surface moves, `SFX_DKC2_WATER` is played over
and over; it takes the noise channel from the music for that time.

### Hot water

Lava Lagoon's water (9) hurts from the surface on, as a touch of an enemy does:
blinking and invincible Kongs are safe (`Water_Hurt`), floating at the top is
not. On the GBA the same (`PlayerKong_ReadContacts`), with Enguarde and in every
state. Toxic Tower's (38) always hurts, Arctic Abyss's (33) never; in Clapper's
Cavern (36) it is the Snapjaw in it that does. The Clapper, a seal, cools it.
`Water_Hurt` only sets bit 1 of `wThorns`, and `Level_Tick` hurts him, as with
thorns. Called from `Water_UpdatePlayer`, `HurtPlayer` went deeper than the stack
when he lost an animal: it grew down over `hOAMDMA` (`$ffc8`), and the game crashed. As on the GBA (`LavaLagoonFx_Draw`):

- `wWaterCool` (word) is the number of frames the water stays cool. The Clapper
  is to set it to its first parameter * 15 / 64, 300 to 1200 frames.
- `wWaterBlend` goes from 0 (hot) to 256 (cool) in 32 frames when that begins,
  and back in 256 frames after it. The water hurts only at 0.
- The colours follow in 8 steps (`heated` in the converter): 12/16 of the GBA's
  orange over 4/16 of the picture when hot, those of other water when cool.

`WATER_WITHOUT_CLAPPER` in `levels.inc` set to 1 makes the water start cool and
stay so, to try the level without him. The warp room 88 looks hot but does not
hurt, on the GBA too.

### Ice

Beside water in the rooms 33, 36, 47, 132 and 139 (`ICY_ROOMS`) the ground is
slippery: the low digit of `wLevelKind` is 3 there while the Kong is not in the
water (`wWaterLandKind`). The first word of their table is `WATER_IS_ICY`.

In Clapper's Cavern (36) a Clapper makes the water ice (`ClappersCavernFx_Draw`).
Its table has `WATER_FREEZES` with the address of 9 sets of palettes (`frozen` in
the converter: the rock behind the water turns nearly white, the ground keeps the
colours it has above). `wWaterCool` is used as in Lava Lagoon; the ice comes in 32
frames and melts in 128. From its first frame to the last `wWaterFrozen` is 1,
but not while the water moves, and then

- the surface is ground for everything that stands less than 12 pixels below it
  (`Floor_UnderObject`, called at the end of `GetTerrainUnderObject` while
  `wLineIsGround` is not 0);
- a swimming Kong stays below it and cannot jump out.

A Kong has to jump on a Clapper to get it. The first one gives 270 frames, and
the 128 in which the ice melts under him; then he drops into the water and swims.
The Clapper throws him with the GBA's speed and gravity (`CLAPPER_GRAVITY`,
52 frames in the air, measured in the GBA game). With the gravity of a hit he
was in the water before it froze, and shut in under the ice with the Snapjaw.

Seen: a jump on each of the six Clappers of the room, the ice, the way across
from the first one, the melting and the swimming after it; and in Lava Lagoon
that water warming up again hurts at 0 and not at the step before. Not seen: the
whole level in one go.

### Glimmer's Galleon: dark and light

Rooms 14, 98 and 99 are under water up to the top, so they have no surface but
the kind of level $07. On the GBA green water covers the picture and it is dark,
but for a cone of light before Glimmer once he is along
(`GlimmersGalleonFx_Draw`). Here the palettes of the whole view change, in 9 steps
4 frames apart: `galleon` in the converter mixes the colours of the dark and of
the lit part, measured in pictures of the GBA game (0.53 and 0.90 of the picture
and some green).

**`wRoomLight`** (byte) is the hook: the number of frames for which there is light.
Glimmer is to set it to 2 or more in every frame in which he is there and lit;
when nobody does, it gets dark again. The rooms start dark. Only in these three
rooms may it be written: it is the same byte as `wWaterCool`. Tried by poking it.

The table of such a room has `WATER_IS_LIGHT` ($FEFF) where others have the first
entry point; its first word leads to the 9 sets of palettes. `wWaterY` is far
above the room there, so fish are never held back by a surface.

A cone would need other palettes within a line of the screen, for which there is
no time, or 4 palettes for the dark and 4 for the light in place of 8.

## The rising floor of Castle Crush

In the rooms 35, 136 and 137 (`FLOOR_ROOMS`) `castle_floor.asm` moves the floor and
writes the line on which one stands to `wFloorY`, 31 pixels below the height that the
GBA keeps for it (measured there). `levels_floor.asm` does the rest:

- That line is ground, if the room's own ground is not higher (`Floor_UnderObject`).
- The view goes no lower than 29 lines below it, as on the GBA.
- The floor is a picture of its own, 64 pixels wide and repeated, in the second BG
  map. From its line on an LCD interrupt shows that map, with 3 palettes that
  take the first 3 places of the second palette set. It has priority, so
  whatever is behind the floor is hidden, but for sprites behind its rarest colour.
  40 tiles at the end of VRAM bank 0 are kept for it (`FLOOR_PLACES`).
- It is drawn where it was a frame before, because the view and the Kong follow it
  that late; otherwise it trembled by a line.
- `rSCY` is the floor's from its line to line 152. A frame that comes late must not
  write the room's position then, so `WriteScrollEdges` waits for the next picture.

The dark strip that the GBA shows behind the floor's edge is left out.

## How the picture is made

Playfield layers and backdrop are painted into one flat picture, with the
GBA's own pixels; nothing is resampled. All tiles together choose 8 palettes
of 4 colours; an average colour that is off counts three times, because it
shows as a square. Tiles that look alike are merged. Tiles in front of the
Kongs do without colour 0, which is transparent there. A room lower than the
screen is continued by its reflection.

A room with more than 4095 tiles gets fewer in the least visible place
(`fewer_edges`): a tile at the edge of the playfield is there once for every
part of the background behind it, and of those some take the background of
another one that looks alike. What the playfield shows does not change. Only
then are tiles merged as elsewhere. Two rooms need it:

| Room | Tiles | Now | |
|---|---|---|---|
| 16 Rattle Battle | 4990 after merging | 4024 | rigging and ship's edge before the sky |
| 18 Bramble Blast | 9702 | 3802 | thorns before brambles and clouds |

The bayou's mist is painted with 4 colours (`few_tones`): its many soft tones
turned into squares.

The other rooms from world 4 on merge edges earlier (`ALIKE`): the backgrounds behind two equal edges count
as one if they differ by less than that limit, and the lowest limit that will do is taken.

The largest rooms and their bonus rooms (`FLAT_EDGES`) would have needed two to four times the tiles for the
edges in front of their backdrops. There the background in an edge tile is a single colour, one of 2 or 3
that are frequent in the backdrop. With that such a room takes 10 to 20 percent more tiles than before
black; the brambles of 22, 40 and 158 repeat every 128 pixels for the same reason. The evening sky of the
fair (21, 23 and their bonus rooms) is four flat bands that begin at tile rows (`flat_bands`), so an edge tile
in front of it needs one colour only. Beside some posts of room 23 a stripe 8 pixels wide is still a little paler than the
sky next to it.

K. Rool Duel (41) has nothing in front of the Kongs: `cleared_deck` paints the deck where the GBA has a row
of junk before it (map 174). Its view ends at line 184, where that picture ends (`VIEW_ENDS`).

Krockhead Klamber's 21 plants (class 72) are part of its picture (`SCENERY`):
stalk and foot, 137 pixels upwards from the placement. As objects they would
take 12 sprites each.

Rooms with the same palette and tiles in the GBA game (Pirate Panic, Gangplank
Galley and their bonus rooms, for instance) share palettes, tiles and blocks
in the ROM. If they have more than 4095 tiles together, the largest room gets
its own.

### The light of a room

Rattle Battle has a glaring yellow-green sky and sea on the GBA, and Rattly is
yellow and green. There his outline and shading keep him apart from them; with
three colours he was hard to see. `dkc2/tools/room_light.py` makes the sky and the
sea a deep green and the ship a little paler, in its bonus rooms, too, and on the
last deck of Glimmer's Galleon, which has their palettes. It works on the finished palettes
(`build/gen/room_palettes.inc`), so a change needs no new conversion; another
room is one line in its table `LIGHT`.

## Scrolling

A room has up to 4095 tiles, more than VRAM holds, so tiles are loaded as they
come near. `UpdateMapScroll` keeps a window of 24x21 tiles around the screen:

- WRAM bank 5, `wTilePlace`: where in VRAM each tile of the room is.
- WRAM bank 6: how many cells of the window use each VRAM tile, whose it is,
  which are free, and a ring of tiles still to copy.
- Odd tile numbers go to VRAM bank 1, even ones to bank 0. The converter
  numbers them so that no window needs more than 255 in either, and stops if
  that fails. Worlds 1 to 3 need at most 251 (room 108).
- Tiles are copied in VBlank by general DMA, and by HBlank DMA if there are
  too many or time is left. The map cells follow in the next VBlank. Two tiles
  of each VRAM bank may wait for that VBlank too, but only once: one with a new
  row and column has no time left for them, and at full speed that is nearly
  every one.

The map lies in WRAM banks 1 to 3 (block number low, high, terrain type), row
after row, as wide as the room is. WRAM bank 7 has the address of every row.
So the shape of a room does not matter, only blocks across times (blocks down
+ 1), which may be 4096, and 511 rows.

Larger rooms (20, 21, 22, 23, 28, 40, 44) keep their map in ROM, not packed: the three layers at the same
address in three banks, one after the other (`wMapRomBank`, 0 for the others). `ReadRomTerrain` and
`SearchRomTerrain` read it for the objects. `ApplyMapPatch` cannot change such a room.

RAM: $C380-$C3FF, for the water $C350-$C36D, and WRAM banks 5, 6 and 7 while a
level runs.

Map header: bank of the blocks, bank of the terrain types, flags
(bit 0: higher than 512 pixels, bit 7: banks $100 and up, see ROM); blocks across, end of the last row;
first bank of the quarters, first bank of a map in ROM or 0; camera
regions; bank and first number of the tiles; bank of the packed map, addresses
of its layers of block numbers low, high, and of terrain (a map in ROM: address of its first row); water table (bank
$57); number of columns with the second terrain bank. A block is four quarters of 16x16 pixels: words
with the bank in bits 0-2, counted from the first one, and the address in the others. A quarter
is 4 cells of tile low byte and attributes (bits 0-2 palette, 3-6 tile high
bits, 7 in front of sprites).

`ApplyMapPatch` (hl: address in `LEVEL_DATA_BANK`) replaces blocks in a
running level: `db column, row, width, height`, then for each block, row by
row, `dw` block number (as in the JSON's `block_map`) and `db` terrain type
(as in the packed map's third layer; left of the split
it is a type of the second bank). `SetMapCell` does one block (b row, c
column, hl to the three bytes). Both leave WRAM bank 4 mapped, as objects
expect. Columns and rows are bytes, so blocks beyond 255 cannot be replaced;
World 1 has none.

A terrain bank holds 255 types of 32x32 pixels. A room in ROM has one for every 128 columns of blocks
(`STRETCH`, `MapTerrainBank`). Another room with more than 255 has two: the
columns of blocks before the split use the bank after the other's
(`wTerrainSplit`). In World 1 only Lockjaw's Locker needs that (381 types, split
at column 30), so all heights are now those of the GBA's polygons.

An object that falls one pixel past ground that can be jumped through may land
in the next cell, where there is nothing: `GetTerrainUnderObject` then looks at
the last rows of the cell above too. Without that the Kong fell through some
rigging and planks, such as Mainbrace Mayhem's at 270,1887.

Where a wall (steeper than `WALL`) goes up from the ground, `clear_feet` lets the
ground go on flat below its first 13 pixels. With the GBA's slope down to the
foot a slow Kong was lifted onto the wall's first pixels, where the engine lets
him neither walk nor jump: at the first wall of Red-Hot Ride he stood fast after
150 pixels. The height of the walls is unchanged. This concerns rooms 1, 3, 4, 7,
9, 10, 67, 75 and 76.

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

In Squawks's Shaft (11) the GBA holds the view inside the shaft (x 144-410,
y 1206-2548) with zones of type 22; ours follows the Kong. So the left ends of
two platforms come into view that the GBA never shows and does not paint:
`UNPAINTED` in `levels_gba.py` adds them.

Compared with `dkc.gbc` in one run of each game (position of the Kong on the
screen, frame by frame, away from the limits):

- Standing, walking both ways, running to the right, turning, jumping and
  running jumps: the same, or 1 pixel off for a moment while his speed's
  fractions differ.
- After a roll or run begun to the left with the run button while he looks to
  the right, the first game keeps the look-ahead to the right (the Kong stays
  at x 31) until he stops. Here it turns at once (he moves to x 90). This
  comes from the Kongs' moves (`Kong_SetLook`), not from the levels.

## Thorns

Brambles, spikes and the like are records of type 20 in the GBA's lists, polygons as the ground is, with the bit $1000 in
their mask. `PlayerKong_HandleContacts` hurts a Kong that touches one. Here they are ground of which bit 6
of the slope says that it hurts (`THORNS`). `TouchThorns` in `CollideWithTerrain` notes that the player
touched it, `Level_Tick` hurts him, but not while he blinks or is hurt already: they are solid all the
same. Who hangs on Squawks may come down on them, as on the GBA, but not touch them from the side or
from below; who is Squawks himself may not touch them at all.

Nobody walks there, so their outline goes in steps of 8 columns and 4 lines (`coarser_thorns`), rather too
small than too large. With the exact outline Bramble Scramble alone would have 674 terrain types.

## ROM

Banks: $CC data, $EB palettes; part of $57 the water; tiles, blocks, terrain and maps in
`RUNS` of `levels_convert.py`: $76-$7D, $81-$8A, $90-$9F, $A6-$AE, $BB-$BE, $CD-$DB, $DD,
$E6-$EA and $FD, 69 banks, and $100-$1F9 (`UPPER_HALF`). Most of them held the first game's
levels, which are left out of this build (`IF !DEF(DKC2)`), with the part of
bank $04 that names them: level table, entrances, level descriptions, map
headers. $EC is kept for the maps, $A2 has the rooms' lists of objects.

Rooms with more terrain types than a bank holds (255; in rooms whose map stays in ROM, for each 128 columns)
have alike ones merged (`fewer_types` in `levels_ground.py`). Air and wall are never merged with each other, nor thorns with
plain ground, and walked ground counts three times as much as what is only a ceiling or a wall. `check_ground` compares the
result with the exact ground and stops the conversion if a line is off by more than 8 pixels (`MOST_OFF`; the outline of thorns 12, `THORNS_OFF`), or if
air, wall or thorns have changed places.

A column that goes from air into something solid without a surface is a wall up
to the top of the room for the engine: the Kong stops in open air. Two things made
such columns: the steps in the outline of brambles (`coarser_thorns`) and merged
types. The first gives the inside a surface now; the second merges again without
the joins that cause one (`fewer_types`, `join_types`), and `check_ground` stops
the conversion if one is left (`walls_to_the_sky`). 17 rooms had them.

Walked ground is off by up to 3 pixels in rooms 20 and 35, 2 in 22 and 40, 1 in 9, 14 and 43.

`levels_convert.py <directory> --look <rooms>` converts any rooms without
looking for space in the ROM; `check_NNN.png` in the directory shows the
picture with the grounds, the last line how many banks they take.

### All worlds

Measured with the converter on the rooms of all worlds (levels, bonus and warp
rooms; not the shops, maps, race courses and dogfights), in banks of 16 KB:

| World | Tiles | Blocks | Packed maps | Terrain | All |
|---|---|---|---|---|---|
| 1 | 17.3 | 15.2 | 1.3 | 3.7 | 37.5 |
| 2 | 14.9 | 14.2 | 1.4 | 4.2 | 34.7 |
| 3 | 27.0 | 27.0 | 2.2 | 5.1 | 61.3 |
| 4 | 9.7 | 21.3 | 2.4 | 3.5 | 36.9 |
| 5 | 12.2 | 21.0 | 2.3 | 5.0 | 40.5 |
| 6 | 7.1 | 14.2 | 2.1 | 6.7 | 30.1 |
| 7 and Lost World | 17.8 | 19.3 | 2.1 | 6.4 | 45.6 |
| all | 106 | 132 | 14 | 35 | 287 |

Worlds 4 to 7 are without their far backgrounds here. World 2 grew by 38% with
them and world 3 by 42%; if the others do too (a guess), 61 banks more, about 350.
Gaps where something does not fit into the rest of a run come on top: worlds 1 to
3 take 136 banks instead of 134.

What could be saved:

| Way | Saves | Costs |
|---|---|---|
| the same tile once for the rooms of a theme | nothing more | done already; 0.3 where a theme had to be split |
| the same tile once for a world | 7.8 | tile numbers beyond 4095 in a cell |
| the same tile once for all worlds | 14.8 | the same |
| tiles that are mirror images of others | 9.4 | 2 bits per cell, and none is free |
| tiles nearly alike, one step coarser (1.3) | 1% (measured in world 2) | can be seen |
| blocks of 4 numbers of quarters (16x16 pixels) | 45.3 | one more lookup for every 2 cells of the window: about 6% of a frame while scrolling both ways (estimate) |
| terrain packed, unpacked when the room starts | 19 | 24-30 KB of RAM in the largest rooms, up to 0.21 s |
| blocks packed the same way | 24 | 55-91 KB of RAM, 0.35-0.53 s |
| tiles packed | 17 | up to 64 KB of RAM |

Terrain cannot go to WRAM: all of its banks are taken while a level runs (1-3
map, 4 objects, 5-7 tiles and rows). The cartridge has 8 KB of save RAM, in use.
The maps are packed already; unpacking takes 0.05 s in the largest rooms of
worlds 1 and 2 and 0.11 s in Rickety Race (counted from the code's cycles at
double speed, like the other times).

All of this together leaves far more than the 96 banks of a ROM of 4 MiB. So the way
is **a ROM of 8 MiB**. It has 96 + 256 = 352 banks for about 350 and the gaps: the
quarters have to be made on the way, at the latest for world 6 or 7.

These numbers were taken before the quarters and the backdrops were made; what the finished rooms
take is in the next part.

### 8 MiB

`make dkc2` makes a ROM of 8 MiB. The rooms go to the banks below $100 in the order
of `LEVELS_ROOMS` until these are full (`choose_half`, `LOWER_BANKS`), themes that
find no place there to $100 and up. So new worlds go to the upper half by
themselves. Room 39 is always in the upper half (`ALWAYS_UPPER`), where Kerozene's
code reads it. `make dkc2 LEVELS_8MIB=` makes a ROM of 4 MiB; it stops with
"no room" since world 3 is there, unless rooms are taken out.

- The bank's ninth bit is a register of its own (`rROMB1`). Bit 7 of the flags in
  a map header says that the room's tiles, blocks, terrain and maps are all in
  the upper half; `LoadMap` keeps it in `wLevelHalf`.
- Only `levels_rom0.inc` and `levels_terrain.inc` read these: the unpacking in
  `LoadMap`, `GetBlock`, the two that copy tiles and `GetTerrainUnderObject`. They
  set the bit after mapping the bank (`level_half`) and clear it before they end
  (`low_half`).
- So `rst_farcall`, bank numbers of one byte and `ld a, [$4000]` stay as they are
  everywhere else. The interrupts of a level (OAM, water) map no bank. One that
  does would have to clear the bit and put it back.
- Code, objects, sprites, music and the headers in $CC must stay below $100.
- With all 143 rooms the lower runs are full (68.6 of 69 banks), and the upper half has
  246.4 of its 250 banks for rooms in use: about 3.5 are left. If the rooms or something else need more, this could go
  plainer, by what is seen least: `FLAT_EDGES` with 1 colour instead of 2 or 3; more rooms in `FLAT_EDGES` (the ice of 33,
  36 and 47, the castle of 35 and 37, the volcano of 45); backdrops that repeat every 128 pixels in the forest as in the brambles. How
  much each gives has not been measured; `--look` tells it.
- $1FA-$1FE are Kerozene's pictures (docs/objects.md), at the end of the upper half
  because the rooms fill it from its start.
- `rgblink` and `rgbfix` need no options (the header says 8 MiB, $08); `gbrun`
  (mGBA) runs it. Not tried on a real cartridge: whether the one to be used can
  take 8 MiB has to be looked up.
- Checked: rooms 1, 4 and 7 to 12 with `levels_check.py`: no wrong tile, and it
  names the same steep places for the ground as without the switch (which of them
  it names in room 7 changes with a single frame's delay, in both). Speed in six
  levels: at most 1 frame of 1180 lost.

More could be freed below $100: in banks $0B, $0C, $06 and $80 the first game's
object lists, camera regions and object palettes of levels are named by nothing
any more.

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

| 13 Barrel Bayou | from the ground at 7924,196 to the barrel that shoots at 8068,234: played by script, a running jump ends 12 pixels short, one out of a roll gets there. The other eight that `levels_jumps.py` names were done with running jumps by script |
| 101 Rattle Battle, first bonus room | 96 and 194 pixels up: it is Rattly's room; as Rattly played by script to the last pillar |
| 107 Bramble Blast, first bonus room | from the ground at 108,420 to the barrel at 180,352: 10 pixels more than the limits; done by script |

No way was found in 4 and 76, where he swims. In 15, 16, 17, 103 and 108 none was
found either: `levels_jumps.py` does not know the plants, Rattly, water that rises
and flights that change their direction. 14, 98 and 99 are swum. 6, 67, 72, 73, 75 and 77 have no goal of this kind.

Worlds 4 to 7 and the Lost World:

| Room | Too far |
|---|---|
| 30, 37, 41, 43 | none |
| 42 Jungle Jinx | from 7220,242 to 7324,290 and from 8156,221 to 8284,292: done by script with a running jump |
| 44 Klobber Karnage | from 1412,218 to 1516,214: done by script with a running jump |

No way was found in 20, 22, 24, 25, 27, 31, 32, 34, 35, 36, 38 and 40, where animals, moving ropes,
wind, water or the floor carry him; 21, 23, 28, 46, 47 and 48 have no goal of this kind. For
35, 136 and 137 it was computed from the polygons that the rising floor always leaves a
way to the goal: running 2 pixels a frame it is enough to stay on the floor or up to 60
pixels above it, in 137 up to 70. Enemies were not counted.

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
- World 3: `levels_check.py` on all 21 rooms: no wrong tile, and only in room 14 two
  heights that are off by one, where a swimming Kong is not drawn to the ground. The
  start of every room, 26 more places in rooms 13-18 and the star barrels of 13,
  16 and 17 were looked at. Beside pictures of the GBA game: rooms 13-18, 99, 105 and
  168. Slime Climb's water rose to seven heights in turn, with the Kong led by
  script. In 1080 frames of running or swimming, in five levels, at most 5 were lost.
- Water, by script with screenshots: the dry start of Lockjaw's Locker, falling
  in, swimming, jumping out onto the first crates, eight of its nine triggers,
  the water reaching a standing Kong, a Kong with a barrel and one with his
  partner on his shoulders, swapping above and below, Enguarde at the surface,
  pause, a lost life and the game over screen after it, rooms 76 and 77.

- `levels_check.py` on all 143 rooms, with thorns, poison and backdrops in: no wrong tile. Room 39 is drawn by Kerozene's code, so the tool
  names all of its tiles there. The heights that differ are the merged terrain types, a few slopes, and places where the tool drops him beside thorns.
  Checked again on all rooms after the last conversion, with the thorns' outline corrected and floor and ice in.
- Thorns: hurt from above, from the side and from below in rooms 22 and 44, with one Kong and with two; from above at five places each in 18, 22 and 40.
- Room 18 can be done from the start to its target by the barrels with thorns hurting, with buttons only. A script searched
  from barrel to barrel, going on from states saved on the way. On the way to the last but one barrel the enemies did not
  count; from there to the target they did.
- Poison of room 38: hurts Kong, Rattly, Squitter and Squawks in the first frame below its surface.
- Rooms 9 and 14 swum from start to target with the buttons only, blinking: 10926 and 7454
  frames. Before that a Kong who had jumped off an enemy's head under water walked on there
  (`Level_Tick` makes him swim now).
- Rising floor: standing, running, jumping, being crushed, pause and a lost life in 35; its
  line in 35, 136 and 137 looked at in 350 to 550 frames each, always in place; full speed in
  35, 1 to 2 % slower in 137.
- Ice: standing, sliding, jumping, melting and swimming below it in 36, with `wWaterCool` set by hand; and with
  the Clapper at 475,1374: 270 frames, his parameter * 15 / 64.
- Slopes of rooms 1, 3, 9, 14, 20 and 30: 225 walks over them, nobody stuck; bumps of 1 or 2 pixels in 3 and 20.
- Rooms 9, 14, 20, 35, 43, 18, 22 and 40: the open space has as many separate parts in the ROM as in the GBA's polygons.

The other levels were not played through: they need ropes, hooks, barrels or
the water.

## Not done

- No parallax: sky and playfield scroll as one.
- Pits are only in the JSON (ropes and hooks: `objects.md`). Below the picture a
  Kong dies by the engine's own rule.
<<<<<<< HEAD
- Of worlds 4 to 7 no level was played through for this file; `levels_jumps.py` has not been run on them.
=======
- Of worlds 4 to 7 no level was played through for this file.
- In 23 pale stripes stand beside some posts, and in 21 and 23 brown blocks beside the tall
  posts in the sky: cells of the sky that take the post's palette. In 23 the icon at the lower left goes behind the
  dark gaps between the planks.
>>>>>>> worktree-agent-ab43c0bc2a02839dc
- Rattle Battle's rigging in the very front, and the dark clouds before Slime Climb's
  bonus rooms, are left out like the rigging of world 1.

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
  else in these rooms' own data hurts (thorns: see there).

### Can they be crossed?

Tried on the way from start to goal, piece by piece: a search program puts Diddy
at one place of the way and looks for keys that take him to the next, blinking,
so that enemies and hot water do not end the try. That the level can be played
through in one go is not shown by this. Hot-Head Hop (7) was not part of it.

| Room | Result |
|---|---|
| 8 Kannon's Klaim | all 45 pieces, each barrel a piece of its own. From the arrow barrel at 349,1209 LEFT has to be held from the shot on: he then lands 2 pixels inside the end of the platform (196-262,1212) |
| 9 Lava Lagoon | all pieces, with the water set to the height it has there by then. From one Clapper to the next he has to swim 480 to 1850 pixels (measured along the way that was tried). Holding the run button (2.2 pixels a frame) that is always within the time the water is harmless (cool, then 256 frames warming up). Without it (1.1) the time is too short from 1541,1194 to 1639,824 and from 307,715 to 794,402, and 12 frames short from 1550,427 to the goal. Computed, not swum in one go |
| 10 Red-Hot Ride | all gaps, on the balloons. Over a steam jet he has to wait until the balloon is up again; between two jets it sinks more than it rises. Sizes and speeds of balloon and steam are the GBA's |
| 11 Squawks's Shaft | up to the crate at 246,2705 piece by piece; from there Squawks carried him to the sign at 250,232 in 1400 frames and he walked to the goal, in one go (blinking). Without Squawks y 2316 is the highest place. The goal counts only when he lands on it from above |

No place is out of reach because of ground, walls or the height of the first
game's jump.

The sizzle when a Kong falls into the lava is not made. How high the volcano stands
behind the levels is a guess (`LAVA_EDGE`), the GBA moves its three layers at
different speeds.
