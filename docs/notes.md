# Notes

Addresses are USA unless stated. `symbols/<ver>.sym` has the others.

## ROM layout

* 8 MiB, header title `RAREDKC2`, save type string `EEPROM_V124`. `main` is `0x08000234`.
* Code area: `0x08000000`-`0x080D0F20`. Developer room names and other tables follow it.
* Resource archive: directory at `0x080E7838`, base at `0x080E785C`. After it: actor classes `0x08543E2C`, room table
  `0x08546328`, world-map nodes `0x0854BD68`, sfx table `0x0854F278`, song table `0x0854F778`.

## Resource archive (`tools/decompress.py`)

The directory holds 9 offsets, one per type (DKC3 has 10; it adds bitmaps). Same compression as DKC3. All entries of
types 1-8 decompress without error in all three versions.

| Type | Content | US | EU | JP |
|---|---|---|---|---|
| 0 | palettes (plain, packed sets, `0x80000000 \| set << 8 \| n` references) | 473 | 473 | 476 |
| 1 | animation banks | 391 | 391 | 394 |
| 2 | metatiles (3x3 tiles) | 101 | 101 | 102 |
| 3 | tile maps | 325 | 325 | 327 |
| 4 | tiles | 105 | 105 | 108 |
| 5 | object lists | 198 | 198 | 200 |
| 6 | actor placements | 179 | 179 | 181 |
| 7 | map data | 42 | 42 | 42 |
| 8 | text | 2 | 6 | 2 |

### Animation bank

`+0` u16 palette, `+2` u8 animation count, `+8` u32 offset per animation. An animation is a u8 frame count, then at `+4`
`{u32 graphics, u32 pieces}` per frame plus one end record. A piece is `{s8 dx, s8 dy, u8 tiles, u8 shape << 6 | size << 2}`
with dx/dy relative to the previous piece. DKC3 packs the frame record into four u16 and the piece byte differently, so
banks are never byte-identical between the games even when the art is. Banks 50-77 have no graphics: they only reserve
OBJ tiles.

## Totals and rules read from the tables

* Kremkoins: 75 (68 bonus rooms, 7 bosses). Hero Coins: 68 (39 levels, 15 scrapbook pages; the other 14 fit 7 races and
  7 Funky missions, inferred). Golden feathers: 40 (39 levels, 1 from Cranky). Photographs: 40 on 15 pages.
* Completion (`SaveGame_GetPercent`): 34 regular levels x 4, 5 Lost World levels x 8, 8 bosses x 8, each Kremkoin and
  Hero Coin 1, 4 per ten feathers, 9 for all photographs. 408 / 4 = 102%.
* Bonus room record (`0x0854E298`, 88 x 0x28): +0 level room, +4 room, +8 type (0 change room, 1 cabin, 2 stars,
  3 destroy, 4 find, 5 warp), +0x14 seconds, +0x18 target count, +0x1C Kremkoin id, +0x20 Hero Coin id, +0x24 feather id.
* Cheats: `0x087FF5B8`, 9 x 12 bytes, flag at +0xA. Swanky's quizzes: `0x08542F94`, 18 pointers.
* `Level_StartMusic` picks a level's song with a switch on the room number. Song names are text 191.
* Overlay banks 298 and 299 tell the Diddy Barrel (class 71) from the Dixie Barrel (class 70).

The [wiki](../wiki/README.md) has these tables written out.

## Room table (`gRoomTable`, `tools/levels.py`)

100-byte records: 231 in USA, 232 in Europe and Japan.

| Offset | Meaning |
|---|---|
| +0x00 | index |
| +0x04 | developer name |
| +0x08 | u16 palette |
| +0x0A / +0x0C / +0x0E | object list / actor placements / map data (archive types 5 / 6 / 7), 0xFFFF = none |
| +0x10 | streaming mode |
| +0x14 | four 20-byte layers: u16 metatiles, tiles, map, flags; u8 priority; scroll ratio at +0xA; x/y offset at +0xC/+0x10 |

DKC3 also keeps level number, music, bonus data and parent room here; DKC2 does not. Where DKC2 keeps them is not known yet.

`gCurrentRoom` is the room to load, and `gBackground` +6 the room that is loaded.

## World-map nodes (`0x0854BD68`)

261 records of 24 bytes: four u8 neighbours (0xFF = none; which direction is which is unconfirmed), then u32 room, u32
second room (looks like the map-screen icon), u32 type (1 = level), u32 running number, u32 0x10.

## Actors

`gActorClasses`: 338 records of 28 bytes: id, sprite bank (0xFFFF = none), a small index (meaning unconfirmed), init,
update and destroy callbacks, u16 size of a placement entry. `Actor_Spawn(class, x, y)` is `0x08005B30`.
`tools/actor_names.py` holds the identified classes: sprites, placements and the game's own cast list were compared.
Classes with a number in the name (`KRoolShot317`) are only partly identified.

Placement entry: u16 flags, u16 class, then u16 fields; x and y are the first two for the classes checked. Bonus barrels
and room warps hold the target room in the next field.

Every field of an actor, and of the data each kind keeps at `Actor.data`, is listed in `symbols/structs.txt` (see
[Object fields](#object-fields)).

## Game state (`gGameState`, `0x030005D0`)

`+0x00` game mode (2 = Diddy's Dash), `+0x0C` player name, `+0x14` lives, `+0x68` current map area, `+0x95` DK coin bits,
`+0x9F` golden feather bits, `+0xA4` photo bits, `+0xE6` next frontend screen, `+0x12C`/`+0x160` best laps (save/global),
`+0x1C8`/`+0x1FC` best Flights times (save/global), `+0x248` Dash timer, `+0x260` Dash best times. `+0x80` lead Kong: **1 = Dixie, 2 = Diddy**. Confirmed in an emulator:
with 2, Diddy's palette is loaded and Dixie's is not. In DKC3 the second value is Kiddy.

## Other tables (US addresses)

| Address | Contents |
|---|---|
| `0x0854D708` | levels: 47 x 0x14; +0 level id, +2 map room, +4 room, +8 DK coin id, +0xC feather id |
| `0x0854DB74` | boss levels: 8 x 0x10; +0 id, +2 room, +4 pointer to a list of text ids, +8 Kremkoin id |
| `0x0854E298` | bonus rooms: 88 x 0x28; +4 room, +8 type, +0x1C Kremkoin id, +0x20 DK coin id, +0x24 feather id |
| `0x0854DE60` | scrapbook: 15 x 72; +0 room, +2 photo count, +4 DK coin id, +8 photo entries |
| `0x0854DC4C` | Diddy's Dash: 39 x 12; two target times (min/sec) at +2 and +6 |
| `0x080D24E4` | frontend screens: 50 x 24; fade flags, init, draw, update, vblank, destroy; indexed by `gGameState+0xE6` |
| `0x08543800`, `0x0854384C` | 19 range tests each: when a placement spawns, when an actor despawns (`Actor_SetDespawnShape`) |
| `0x087FE770` | bonus games: 12 x 16 |

Link state is at `*0x03000A58` (`+0x2C` player count, `+0xEB` own player id, `+0xD4` error).

## Variables, tables and pointers

`symbols/<ver>.sym` names every RAM variable, ROM table and hardware register the code loads as a constant. Lines whose
comment starts with `data` are data symbols. All 275 RAM variables sit at the same address in the three versions; ROM
tables move.

| RAM | Contents |
|---|---|
| `0x02000000`-`0x0203FFF8` | EWRAM heap (`gEwramHeapEnd`): rooms, tiles, decompressed data |
| `0x03000000`-`0x030005CF` | engine: input, interrupts, actors, sprites, camera, terrain, text |
| `0x030005D0`-`0x03000983` | `gGameState`, 0x3B4 bytes |
| `0x03000990`-`0x03000C1F` | screen effects, link cable, save slot copy (`gCurrentSaveSlot`), HUD, menus and shops |
| `0x03000C20`-`0x03003647` | sound driver: `gSndTrack...` arrays (16 songs at once), channels, mix buffer, its code |
| `0x03003648`-`0x03003717` | state of single bosses, mini-games and cutscenes |
| `0x03003718`-`0x030077FF` | IWRAM heap (`gIwramHeap`) |
| `0x03007800`-`0x03007FFF` | stacks and the interrupt vector (`gIrqVector`) |

* `size 0xNN` in a comment gives the size of an object. The generator then writes an address inside it as
  `gGameState+0x82`. `before 0xNN` does the same for loops that start one record early.
* `gAnim_<actor>_<action>`: 568 animation scripts. A script is known by its shape (frame data, then flags, length and a
  pointer back). **The name comes from the function that uses it**, not from looking at the picture, so `Dixie_TeamIdle`
  means "used by Dixie's team-up idle state". When one function uses several they are numbered in ROM order.
  `gAnim_HeldDixie_...` are the poses of a barrel in Dixie's hands.
* `gBananas_<level>_<room>`: 124 banana layouts, named from the table in `Bananas_InitForRoom`. `BR1`, `BR2`, `BR3` are
  bonus rooms and `LW` is the Lost World, as in the game's own room names. `gBananas_None` is the empty one.
* `gStr...`: strings, with the text in the comment.
* Families that differ only by a letter (`gKannonPatternA` to `G`, `gMapDecorAX`) are told apart by order, because what
  sets them apart is not settled.
* `REG_...`: hardware registers, with the names used in GBATEK.

Names marked `[read]` come from reading the code that uses the address. Europe and Japan were filled in by pairing the
constants of each function with the same function in the USA version, then comparing the contents.

Ordinary constants that only look like addresses, such as the copy lengths passed to `Bios_CpuSet` (`0x04000027`), stay
plain numbers.

## Object fields

`symbols/structs.txt` describes 364 kinds of objects (actors, the Kongs, sprites, effects, the camera, rooms, menus,
bosses, the saved game and so on) and about 3,470 fields. `tools/fields.py` follows which object each register points to
and `gen_asm.py` prints the result as a comment behind every load and store:

| Comment | Meaning |
|---|---|
| `Actor.flags` | a field of an object |
| `gFrameCount`, `gSineTable[i]` | a variable or table |
| `REG_BLDY` | a hardware register |
| `*(source+0x4)`, `GetResource()+0x1` | no field name: 4 bytes after what the argument `source` points to, 1 byte after what `GetResource` returned |
| `arg0`, `arg5` | an argument without a name, counted from 0 |
| `A or B` | either, depending on how the code got there |
| `local_3C[i]` | an array on the stack |

To rename a field, edit `structs.txt` and run `make regen`; never edit `asm/`. The comments cannot change the ROM.
`python3 tools/fields.py us use Actor` lists every field of an object with the functions that use it.

| Loads and stores | USA | Europe | Japan |
|---|---|---|---|
| in all | 78,387 | 78,705 | 78,726 |
| a field name | 59,936 | 60,103 | 60,092 |
| a variable, table or register | 10,258 | 10,331 | 10,281 |
| only where the pointer came from | 4,108 | 4,131 | 4,171 |
| values parked on the stack (`[sp, #0x10]`) | 4,062 | 4,119 | 4,161 |
| nothing | 23 | 21 | 21 |

`python3 tools/fields.py us kinds` prints these numbers. The third row is mostly helpers that work on any kind of data
(copying, decompression, text, scrolling), where no single field name would be right. Another 451 loads and stores in the ARM code
(sound mixer, Huffman, interrupts) are not looked at.

How sure they are:

* **Which object** was checked in an emulator (USA version): while playing a few seconds in each of 162 rooms, 14,929 of
  the labelled instructions ran. For 13,496 of them the object could be identified, and it was always the kind the
  comment says (some kinds share a layout, such as the animal buddies). The other 1,433 use objects the check could not recognise, or empty pointers. Instructions that did not
  run are unchecked.
* **What a field is for** comes from reading the code, not from watching it, so some names may be a little off.
* 194 fields marked `auto` in `structs.txt` are named by a rule, after what the code stores there, with the offset at the
  end: `text0A` holds a text sprite, `sfx58` a playing sound.

Some objects are laid out differently between versions. `structs.txt` lists moved fields under `shift` and fields that only some
versions have under `extra`:

* The menu inside Cranky's, Wrinkly's and Klubba's rooms is 4 bytes longer in Europe, and the options screen up to 8.
* Expresso's race data and the cargo in Funky's Flights are 8 bytes longer in Europe and Japan than in the USA.
* The link lobby is longer in Europe and Japan.

## How sure are the names?

Functions marked `[read]` in the `.sym` files were named by hand from their code, callers and strings, not from Rare's
source, and most have not been checked in a running game. The Funky's Flights, credits-parade and boss-state names are
the least certain. When the fields got their names, about 140 function names turned out to be wrong or
misleading and were replaced (`KRool_GetSuctionSpeed` only shows or hides a cannonball: `KRool_ShowCannonball`). They were found by
looking for "Get" functions that return nothing, "Set" functions that change nothing and the like, and by reading the short
functions of the bosses, Funky's Flights, the races and the cutscenes. More may be left in longer functions. Numbers in a name (`Marker75`, `FlightsEnemy297`, `KRoolPart329`) are actor classes whose identity
is not settled. `GetField14`-style names mean only the offset is known.

## What is still raw in the code area

Every function found has a name and is decoded. The remaining `.incbin`s there are data and padding: the cartridge
header, two sound jump tables, alignment bytes, and a 66 KB block at `0x080332B0` (sound pitch, envelope and vibrato
tables, sound driver error messages, background tile animations and the banana layouts `gBananas_...`).

Labels ending in `_Lxxxx` are places inside a function that a long jump lands on, so they are not counted as functions.

ARM code: the interrupt dispatcher, Huffman decompressor, maths helpers and the sound mixer (`SndArm_*`) are the same
code as DKC3's and were matched by their bytes. `Link_IrqDispatcher` and `Link_MultiSerialIrq` are used by the link
cable code, which copies them to RAM.

## Names carried over from DKC3

`tools/xmatch.py` matches functions by structure; the `.sym` comment gives the kind of match and its score
(`[dkc3 exact 1.00]`). Weak position-only matches were discarded. DKC3 things that do not exist here were renamed or
dropped, and `make check` rejects such names. The important ones:

* DKC3's "Toboggan" code is the **skull cart** here (Target Terror, Rickety Race, Haunted Hall). There is no toboggan in
  DKC2: DKC3 had inherited the code.
* DKC3's "Kiddy" functions are **Diddy**'s here, Bear Coins are **banana coins**, Bonus Coins are **Kremkoins**.

## Audio (`tools/extract_audio.py`)

Same driver as DKC3, 13379 Hz mix rate: 47 songs, 320 sound effects, 399 samples in every version. The driver still
contains its developer error messages; see `unused.md`.

## Regional differences

[`regional.md`](regional.md) lists them: Europe and Japan are nearly the same game, USA has older level data, text code and
several small bugs that the others don't have. For the text, `learn/` compares the translations.

* The five European languages share string numbers 0-866. USA stops at 864. Japan has two extra strings, 18 and 144:
  European `i` is Japanese `i` below 18, `i+1` up to 142, `i+2` from 143. `tools/parallel_text.py` converts.
* European text is Windows-1252: Italian uses byte 0x92 as its apostrophe.
* `gLanguage`: 0 English, 1 French, 2 German, 3 Italian, 4 Spanish.
* Sprite banks from 193 on are numbered 14 lower in Europe than in USA, and 11 lower in Japan at least from 339 on.

## In-game bugs found

`make` still builds the original games. `make fixed` builds `build/<ver>_fixed.gba` with every fix in `fixes/`, and
`patches/dkc2_<ver>_fixes.ips` holds the same changes for an original ROM (`make patches`). Each file in `fixes/` explains
its cause and change; [`fixes.md`](fixes.md) describes them all, [`hardware.md`](hardware.md) the start-up on real GBAs.

How far each one was checked (USA version, situations set up in memory):
* **reproduced**: seen in the original ROM, gone in the fixed one;
* **forced**: the state that causes it was set by hand, which shows the cause and the fix, not that it comes up in play.

Except for Klubba's greeting and the stolen cargo, Europe and Japan have the same code at these places. Their fixed ROMs were only run from power-on into Pirate Panic,
where they look the same as the originals, and through the start-up and save tests.

### Fixed

* **Boss rematches** (`fixes/boss_rematch.s`, reproduced with Kudgel). A design fault rather than a slip. Once a boss level
  counts as cleared, `BossLevel_Init` starts Swanky's offer: 10 banana coins for a timed rematch, with balloons as prizes.
  Winning it leads back to his offer, never to the main map, because `WorldMap_CheckNewlyCleared` only goes there when
  the level was not cleared before. The FREEDOM cheat marks all levels as cleared from the start, so with it no boss leads out of
  a world. The Gyrocopter does: the cheat unlocks it as well, but it is on the second page of the START menu, and nothing
  points to it. (Earlier versions of this page said that the save file was stuck.) In the fixed ROM every boss fight is the normal
  one: no fee, timer, Swanky or balloons; the Kremkoin appears, with its "already collected" look from the bonus rooms if
  the player has it; picking it up brings Cranky and then the main map. One that is already collected makes its sound but
  doesn't go to the counter again (checked in all seven rooms with a boss Kremkoin in all three versions; the total in the save file never
  went up twice). Checked for a first win, a rematch with and without
  the Kremkoin, and K. Rool's defeat up to the ending (forced). The rematch times in the save file (+0xC4) are not
  used by anything else. Krocodile Kore, which has no Kremkoin, goes straight to the talk (from the code, not played).
* **Freeze after swapping Kongs into water** (`fixes/swap_into_water.s`, reproduced in Lockjaw's Locker). Swapping on land
  while the partner is deep enough in the water stops enemies, items and the water level for good. The swap sets
  `gActorFreeze` and clears it in its last frame, but the lead sinks below the surface on the way and is forced into the
  swimming state first.
* **Kudgel's Kontest never ends** (`fixes/kudgel_midair_defeat.s`, reproduced). If the sixth hit lands while Kudgel is in
  the air, his collision with the floor stays on (+0x6C, set by the hop and drop states). Landing or the knock-back would
  clear it, but the last hit skips both. His final fall in `Kudgel_StateFallWithSfx` then stops on the floor, so
  `BossLevel_SetDefeated` is never called: no Kremkoin, no way out, and the falling sound keeps looping.
* **Dixie in Diddy's Dash** (`fixes/dash_no_dixie.s`, reproduced). With WELLARD or ROCKARD on, `EnterLevel` brings the
  partner along because there are no DK Barrels, without checking the game mode.
* **Kerozene's flames hurt after his defeat** (`fixes/kerozene_fire_after_defeat.s`, forced). He takes 11 hits. After the
  last one the victory only starts when he has sunk away, and flames that are still there can hurt or kill until then.
  Flames during the fight hurt as before.
* **Cranky walks in through the air after a boss** (`fixes/cranky_in_midair.s`, forced in Krow's Nest). He appears just off
  screen on the ground found there, and only moves sideways. With no ground at that place, `Terrain_GetGroundY` returns the
  height the search began at: the player's, who may be in mid-jump. The ground of Krow's Nest ends at x = 336, so it takes a
  Kong on the left with the camera still far to the right. About 270 tries with ordinary movement never got there
  (closest: x = 332), so this is the likely cause of what players saw, not a proven one.
* **Chest carried along as Squitter in Web Woods, Diddy's Dash** (`fixes/web_woods_held_item.s`, forced).
  `PlayerKong_EnterAnimalBarrel` leaves the held object in the Kong's hands. The other transformations drop it.

* **Klubba never introduces himself, USA only** (`fixes/klubba_greeting.s`, reproduced). On a new save the first visit to
  the toll bridge gives a short random greeting instead of string 783, in which he says his name, the price and that there is a game.
  `KlubbaRoom_Update` tests game flag 8 the wrong way round, so the flag that remembers the meeting is never set.
  With the fix the first visit gives the introduction, as the Europe ROM does under the same conditions, and later visits the
  random greetings. The tests went from the first world map straight into Klubba's room.
* **Stolen cargo jumps to the top of the room, Europe and Japan only** (`fixes/cargo_in_wrong_place.s`, reproduced in both, in the
  Kongstruction, the World 3 mission of Funky's Flights). The Flitters there steal the statue parts by themselves. Shooting one within about a second of the
  theft sent cargo from (228,301) to (301,0): its height becomes its x position, and y is 0. With the fix it stays at (228,301), and
  other Flitters can still steal it. In the USA version it falls from the Flitter, as it should. Two of the five pieces in this
  mission, at (598,167) and (963,135), would land in the solid rock of the ceiling, where the plane can't get to them. Put
  there by hand, one was stolen again by another Flitter after about half a minute and the other was still there after four
  minutes. The tests went straight from the world map into the mission, and the plane was moved next to the cargo; the shots
  were normal button presses.
* **Camera stuck at the bottom of the level** (`fixes/camera_below_level.s`, reproduced in Gangplank Galley). When a hit ends
  the lead's turn, the partner takes over where it stands. Near the end of the level, at the Kaboing beside the last gap,
  the two can be far apart, so the point the camera follows jumps more than a hundred pixels in one frame.
  `Camera_ApplyZones` can then push it down through the camera floor to below the level, and it never comes back up.
  400 runs with random buttons around that gap: 4 with a stuck camera in the original, none in the fixed ROM.
* **Walking through the wall next to a steel keg in Lockjaw's Locker** (`fixes/join_partner_in_wall.s`, reproduced). After a
  throw the lead joins the partner in a straight line, through anything in the way, and can still count as being inside
  the wall when it arrives. Random throws with Dixie in the lead at the first keg (wall at x = 1128): 6 of 1,200 got through
  in the original, none in the fixed ROM. The second keg (x = 444), the one in one of the recordings, never let a Kong
  through in 600 throws with the original either. The recording shows the same kind of join just before, so the cause is
  probably the same, but that is not proven.
* **Barrel sound off screen** (`fixes/barrel_sound_off_screen.s`, forced in Mainbrace Mayhem). A Kong thrown off the screen comes
  back to the lead, but a barrel touched there still played its sound. Barrels on the screen work as before.
* **Animal Barrel that does nothing** (`fixes/dead_animal_barrel.s`, forced in Arctic Abyss). A Kong who touches the barrel and is
  hit by an enemy in the same frame is counted as being inside, so the barrel switches off its contacts. The hit then takes
  the Kong out, and the other one swims over a barrel that is still there but no longer works. With the patrolling
  Flotsam put on the Kong in that one frame, this happened every time in the original (8 of 8) and never in the fixed ROM.
* **Partner on the shoulders of a lead who moves as if alone** (`fixes/partner_on_shoulders.s`, reproduced in Lockjaw's Locker).
  Throw the partner sideways over water, then jump out of the water while the thrown Kong is on the way back. The Kong lands on the
  lead's shoulders, but the lead walks, rolls and twirls as usual, and the team-up button does nothing until they are in
  the water again. 160 runs with random buttons: 14 in the original, none in the fixed ROM.
* **Partner runs behind an animal for seconds** (`fixes/partner_catches_up.s`, reproduced in Pirate Panic). Leave Rambi on the
  second raised deck, go back and use the hidden barrel at the start of the level: the Kongs come down on him, and he keeps the
  speed of the launch, which is higher than the partner's. She got on after 146 frames in the original and 4 in the fixed ROM.
* **Bonus Barrels in Diddy's Dash** (`fixes/dash_no_bonus_barrels.s`). Bonus rooms are not part of the mode, but their barrels were
  still there. `Player_EnterBonusRoom` handles that on purpose and throws the Kong straight back out, so only time is
  lost. All 37 now remove themselves in this mode, like `RoomWarp28_Init` and `KongCannon_Init`; in the normal game
  they lead to their bonus rooms as before.
* **Gyrocopter only after Aerial Loop** (`fixes/gyrocopter_after_krow.s`). A design change, not a bug. It can now be used as soon as Krow is
  beaten, and Cranky says so. Checked in all three versions: the menu for a new save, Krow beaten, Aerial Loop finished
  with and without Krow, and FREEDOM; the way from Krow's defeat (forced) over Cranky's talk to the map and into the copter; FREEDOM on a new
  file (the cheat's flag was set directly, not typed in), into another world and out again; all changed texts in every
  language. Compared with the fixed ROM before this change, 162 rooms, the seven missions and the talks after the other
  bosses are the same, picture for picture.
* **White screen when interrupts are left on at start-up** (`fixes/hardware_start.s`, reproduced), and fast cartridge timing
  set without a test. See [`hardware.md`](hardware.md).

Not a bug: the dazed Dixie in Topsail Trouble. A partner who was thrown and has landed waits there until the lead comes back.

### Original and fixed ROM side by side

Every room with a starting point (162) was entered in both ROMs, and the same random buttons were pressed for some ten seconds. The
lead's position came out the same in all of them, in all three versions (USA: the state as well), apart from single late frames in Klubba's
kiosks and Toxic Tower. The kiosks already drop frames in the original; the added checks cost up to 7 more out of about
400 there. This says that the fixes leave ordinary play alone. It is not a playthrough from start to end.

### Not in this version

* **No Animal Sign counting as a beaten enemy** in "Destroy Them All" rooms: `BonusRoom_IsEnemyGoalMet` counts only the
  classes in `Class_IsDefeatableEnemy`, and no animal is one of them. From the code, not played.

Glitches that are only known from the Super NES game are not tracked here.
