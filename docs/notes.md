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

Known actor fields: `+0x10` placement, `+0x18` sprite, `+0x20` state function, `+0x7C` private data.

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

## How sure are the names?

Functions marked `[read]` in the `.sym` files were named by hand from their code, callers and strings, not from Rare's
source, and most have not been checked in a running game. The Funky's Flights, credits-parade and boss-state names are
the least certain. Numbers in a name (`Marker75`, `FlightsEnemy297`, `KRoolPart329`) are actor classes whose identity
is not settled. `GetField14`-style names mean only the offset is known.

## What is still raw in the code area

Every function found has a name and is decoded. The remaining `.incbin`s there are data and padding: the cartridge
header, two sound jump tables, alignment bytes, and a 66 KB block at `0x080332B0` (sound pitch, envelope and vibrato
tables, sound driver error messages, background tile animations and the banana layouts used by `Bananas_InitForRoom`).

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

* Europe has 6 text banks (5 languages and the staff roll) against 2.
* Europe and Japan add a room 231, a third `FF Options Menu`.
* Europe adds two strings: a congratulation for finding every Hero Coin while K. Rool is still undefeated (865), and
  "Communication error! Incompatible version." (866). Japan has equivalents.
* Europe marks repeated level names with A/B in lists 405-410 ("Pirate Panic A"), where USA repeats the same name.
* Europe splits several of Cranky's speeches over more pages.
* Japan has 3 more animation banks, 3 more palettes and a few more backgrounds.

## In-game bugs found

`make` still builds the original games. `make fixed` builds `build/<ver>_fixed.gba` with every fix in `fixes/`.
"Emulator" means that the bug was reproduced in the original ROM and gone in the fixed one, by setting up the
situation in memory (USA version). The patched code is the same in Europe and Japan, which were not run.

### Fixed

* **Kudgel's Kontest never ends** (`fixes/kudgel_midair_defeat.s`, emulator). If the sixth hit lands while Kudgel is in
  the air, his collision with the floor stays on (+0x6C, set by the hop and drop states). Landing or the knock-back would
  clear it, but the last hit skips both. His final fall in `Kudgel_StateFallWithSfx` then stops on the floor, so
  `BossLevel_SetDefeated` is never called: no Kremkoin, no way out, and the falling sound keeps looping.
* **Dixie in Diddy's Dash** (`fixes/dash_no_dixie.s`, emulator). With WELLARD or ROCKARD on, `EnterLevel` brings the partner
  along because there are no DK Barrels, without checking the game mode.

### Known, not fixed

* **Bonus Barrels in Diddy's Dash** are still there, although bonus rooms are not part of the mode.
  `Player_EnterBonusRoom` handles it on purpose: it puts Diddy back at the exit of the bonus room, so only time is lost.
  Other entrances (`RoomWarp28_Init`, `KongCannon_Init`) check the mode and remove themselves. A design choice to revisit.

### Not in this version

* **No Animal Sign counting as a beaten enemy** in "Destroy Them All" rooms: `BonusRoom_IsEnemyGoalMet` counts only the
  classes in `Class_IsDefeatableEnemy`, and no animal is one of them. From the code, not played.

### Reported for the Super NES game, not checked here yet

Kutlass running backwards in Gusty Glade; end target failing in Lava Lagoon after a Klobber hit during a team-up throw;
thrown chest walking along a wall; wrong Kong palette after a switch; Diddy and Rattly mixed up in Topsail Trouble;
golden instruments in Hot-Head Hop; Klobber falling from the sky after being dropped in a pit; Krockhead bounce in
Mudhole Marsh; Rambi floating after Dixie's spin; crushed partner surviving the tire in Jungle Jinx; partner thrown over
the cabin door in Pirate Panic. The barrel glitch in Castle Crush, the flag crash in Rickety Race and the skipped race in
Screech's Sprint are reported as fixed or absent in the GBA version.
