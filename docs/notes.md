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
Classes with a number in the name (`Barrel70`, `KRoolShot317`) are only partly identified.

Placement entry: u16 flags, u16 class, then u16 fields; x and y are the first two for the classes checked. Bonus barrels
and room warps hold the target room in the next field.

Known actor fields: `+0x10` placement, `+0x18` sprite, `+0x20` state function, `+0x7C` private data.

## Game state (`gGameState`, `0x030005D0`)

`+0x0C` player name, `+0x14` lives (likely), `+0x80` lead Kong: **1 = Dixie, 2 = Diddy**. Confirmed in an emulator:
with 2, Diddy's palette is loaded and Dixie's is not. In DKC3 the second value is Kiddy.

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

None logged yet. In-game bugs are recorded here as they turn up, and will be fixed after the disassembly is complete or
close to it. Nothing in this repository changes the game.
