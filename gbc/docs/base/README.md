# Donkey Kong Country (Game Boy Color) disassembly

This is a disassembly of **Donkey Kong Country** for the Game Boy Color (USA/Europe, En/Fr/De/Es/It): source that RGBDS assembles back into a byte-for-byte copy of the original ROM, with every routine, variable and table named (see Status). The project's own work is in the public domain under CC0; the game itself is not (see License):

| Field | Value |
|---|---|
| Title / game code | `DK COUNTRY` / `CGB-BDDE` |
| Cartridge | MBC5 + SRAM + battery, 4 MiB ROM (256 banks), 8 KiB SRAM |
| CGB flag | `$C0` (Game Boy Color only) |
| SHA-1 | `32522dfce902d564e69348541348afc054307f65` |

## Building

You need [RGBDS](https://rgbds.gbdev.io) (tested with 1.0.4), GNU Make and Python 3. The repository contains no ROM data. Put your own dump of the game in the repository root and name it `baserom.gbc`. The sources no longer take anything from it directly, but the game's graphics, level data and sounds are not committed: the first build runs `make extract`, which writes them from `baserom.gbc` as editable files (PNGs in `gfx/`, level maps, blocks and terrain in `data/`, the Funky's Fishing sounds as WAV files in `data/samples/`). The build converts them back. Then run:

```bash
make
```

The ROM is built as `dkc.gbc` and checked against `rom.sha1`. Set `RGBDS=/path/to/rgbds/` if the tools are not on your `PATH`.

You can also check the sources without RGBDS. `make check` re-assembles every file with a small Python assembler (`tools/check_asm.py`) and compares the result with `baserom.gbc` byte by byte. It only understands the syntax the generator writes, so it catches layout and label mistakes; it is no substitute for a real RGBDS build.

`make bugfix` builds `dkc_bugfix.gbc`, the same game with eight bugs of the original fixed. It is optional and leaves `dkc.gbc` alone; [`docs/bugs.md`](docs/bugs.md) describes the bugs and the fixes.

The folder [`gba/`](gba/README.md) holds a separate project: the same game as a native Game Boy Advance program, translated from this disassembly.

## How the sources are produced

The first pass is automatic. `tools/emit.py` (run it with `make generate`) traces the code from known entry points and writes one `src/bank_XX.asm` per bank in which it found code. Every bank with no traced code goes into `src/data_banks.asm`. The tracer starts from the reset and interrupt vectors, the entry point, the game-state jump table at `$0300`, the music command table at `$3F00`, the object initialiser lists and the start of each code bank. It follows calls and jumps across banks by watching for writes to the MBC5 bank register and calls to the game's far-call routines. Gaps it cannot reach get one cautious speculative pass: a gap is kept as code only if the whole path decodes cleanly and doesn't collide with code that is already known. Everything else is data, decoded by the claims in `tools/run_trace.py` into `db`/`dw` rows and macros, or kept in editable files (PNGs, level data, WAV samples) that the build converts.

All the manual knowledge lives in `tools/hints.py`. That file holds the extra entry points and the jump and pointer tables. Routine names are in `tools/names.py`, added bank by bank after reading each routine; the fields that belong to one object type are in `tools/objfields.py`, descriptive local labels in `tools/locallabels.py` and the high bytes of RAM pointers in `tools/rampages.py`. Objects are named after the characters they show, identified from their sprites and, for colours, checked in the emulator. Many of those names appear in this version's own text: Cranky's, Funky's and Candy's hint lines name Gnawty, Necky, Croctopus, Dumb Drum, Klap Trap, Klump, Krusha, Mincers, Slippa, Zinger and the four animal buddies, and the ending's cast sprites add Kritter and King K. Rool. The bosses otherwise appear only in level names ("Very Gnawty's Lair", "Really Gnawty Rampage", "Necky's Nuts", "Bumble B Rumble", "Necky's Revenge"). Names the GBC version never uses (Army, Bitesize, Chomps, Clambo, Manky Kong, Squawks, Queen B, Master Necky) come from the original Super Nintendo game and its manual. Where one routine serves two fights it is named after the first (`VeryGnawty` also runs Really Gnawty, `MasterNecky` also runs Master Necky Snr), and each fight's own initialiser list carries the exact name (`ReallyGnawty_Init`, `MasterNeckySnr_Init`), setting the palette and how many hits are already counted (0 or 5, so the rematches take 10); `tools/autonames.py` adds the names that follow from tables in the ROM (`MusCmd_…` and `SfxCmd_…` for the sound driver's command handlers, `GameState_XX` for the stubs of the `$0300` jump table; the routines those jump to are named by hand, `State_…`). When you identify something, add it there and regenerate. Once a generated file has been edited by hand, list it in `hints.KEEP` so the generator won't overwrite it.

## What is known so far

Bank 0 (home) holds start-up, the main loop, interrupt trampolines and the shared helpers. Boot code checks for a Game Boy Color and jumps to `NotGBC` on other hardware. It then clears memory, copies the OAM DMA routine (`OAMDMARoutine`) to `$FFC8`, and installs RAM trampolines for the VBlank (`wVBlankTrampoline`, `$C32D`) and LCD (`wLCDTrampoline`, `$C330`) interrupts. The main loop waits on `hVBlankDone` (`$FF83`, set by VBlank), then uses `hGameState` (`$FF84`) as an index into the jump table at `$0300`.

The game switches banks in two ways. Code in bank 0 often writes the bank number straight to `rROMB0` and restores it afterwards. Code banks store their own bank number at `$4000`, which lets `ld a, [$4000]` read the active bank. `rst $00` is a far call with inline arguments (`dw address`, `db bank`), wrapped by the `rst_farcall` macro.

Banks `$F0`–`$FE` hold a second, largely self-contained program with its own stack (`$CFF6`), its own HRAM layout (`$FF81` is its current-bank variable) and its own far-call routine, `FarCall_A_HL` at `$3FC0` (bank in `a`, address in `hl`). RAM names therefore differ between the two programs. `tools/ramnames.py` keeps a separate list for the front end (`wFE_…`, `hFE_…`), and Crosshair Cranky, which reuses some of the menus' RAM for its own purposes, has a third (`wCranky_…`, `hCranky_…`). Save RAM means the same to all of them, so its names are used everywhere.

The music engine lives in bank 0 too. `PlaySong` resets four channel blocks at `$D000`–`$D3FF`, and every frame `UpdateMusic` steps each channel with `UpdateMusicChannel`. That routine reads the channel's sequence: bytes from `$80` up are notes, and lower bytes are commands dispatched through the pointer table at `$3F0A`.

### Objects

Objects are `$40`-byte slots at `wObjects` (`$C800`) `+ bc`. Slot 0 is the player (`wPlayer`), and `InitObjectSlots` puts the other 31 slots on the free list at `wObjectFreeList`. `AllocObject` takes a slot from that list, clears it and returns its offset in `bc`, with carry set if none are free. Every frame `RunObjects` visits each active object, maps its `OBJ_BANK` and jumps to its `OBJ_HANDLER`. Handlers change behaviour by overwriting their own `OBJ_HANDLER` field.

The slot layout is in `include/objects.inc`, which `tools/emit.py` generates from `OBJ_FIELD_TABLE` in `tools/hints.py`. The generator writes object accesses symbolically, as `ld hl, wObjects + OBJ_X` followed by `add hl, bc`, or `[wPlayer + OBJ_X]` for the player. These fields are understood so far:

| Offset | Field | Meaning |
|---|---|---|
| `$00` | `OBJ_FLAGS` | flags (bit 2: counted in a spawn group, bit 5: flicker) |
| `$01` | `OBJ_BANK` | bank of `OBJ_HANDLER` |
| `$02` | `OBJ_HANDLER` | per-frame code |
| `$04` | `OBJ_TOUCH_HANDLER` | routine in bank `$09` that `CheckPlayerContact` jumps to when the player touches the object |
| `$06`–`$09` | `OBJ_GROUND_Y`, `OBJ_TERRAIN_A/B` | what the terrain lookup found under the object |
| `$0D`–`$15` | `OBJ_TARGET_XVEL`, `OBJ_XACCEL`, `OBJ_XVEL`, `OBJ_XSUB`, `OBJ_X` | horizontal motion |
| `$16`–`$1E` | `OBJ_TARGET_YVEL`, `OBJ_YACCEL`, `OBJ_YVEL`, `OBJ_YSUB`, `OBJ_Y` | vertical motion |
| `$1F` | `OBJ_OAM_ATTR` | sprite attributes |
| `$20`–`$26` | `OBJ_FRAME`, `OBJ_ANIM`, `OBJ_ANIM_SPEED`, `OBJ_ANIM_TIMER`, `OBJ_ANIM_FLAGS` | animation state |
| `$27` | `OBJ_SPAWN_INDEX` | entry in the level's object tables at `$A8xx`–`$AFxx` |
| `$28`, `$29` | `OBJ_HITBOX`, `OBJ_COLLISION` | hitbox number (index into `Hitboxes`); contact classes, matched against the mask of each contact check |
| `$0A`, `$0B` | `OBJ_CONTACT`, `OBJ_GROUND_DIST` | what the last terrain check found (ground, wall, platform), and the distance to the ground |
| `$2A`, `$2B` | `OBJ_PALETTE`, `OBJ_LAYER` | palette slot and sprite layer |
| `$2C` | `OBJ_KIND` | kind of enemy, or barrel or explosion, for other objects that touch it |

Positions are 24-bit fixed point (a fraction byte plus a pixel word), and velocities are in 1/256 pixel per frame. Each frame `UpdateVelocity` moves each velocity towards its target by the matching acceleration. The init lists show how that's used: falling objects start with `OBJ_TARGET_YVEL = $07FF` as their top fall speed and `OBJ_YACCEL = $0050` as gravity. The remaining 16 bytes (`$2E`–`$37` and `$3A`–`$3F`) belong to each object type, so the same byte has a different name in each: `$33` is `PLAYER_HELD_OBJECT` for the player, `CANNON_TURN_SPEED` for a barrel cannon and `KRUSHA_GRAY` for a Krusha. `tools/objfields.py` holds these names, type by type, and says which routine handles which type; `include/objects.inc` lists them with their meanings. The player's are:

| Offset | Name | Meaning |
|---|---|---|
| `$2E` | `PLAYER_STATE` | flags: camera mode, inside a cannon, Squawks along, roll extended, just hurt |
| `$2F` | `PLAYER_LOOK_AHEAD` | how far the camera looks ahead |
| `$30`, `$31`, `$32` | `PLAYER_BLINK_TIMER`, `PLAYER_LOCK_TIMER`, `PLAYER_COAST_TIMER` | frames of safety after a hit, frames before the joypad steers again, frames before the speed changes again |
| `$33` | `PLAYER_HELD_OBJECT` | slot of the barrel, rope, cart or cannon in use |
| `$35` | `PLAYER_ANIMAL` | animal friend ridden |
| `$36` | `PLAYER_ROLL_PAUSE` | frames before the next roll |
| `$37` | `PLAYER_HOLD_KIND` | what `PLAYER_HELD_OBJECT` is |
| `$3A` | `PLAYER_ENTRY` | how the area is entered |
| `$3B` | `PLAYER_BOUNCES` | enemies bounced on in a row |

Two uses keep the plain name `OBJ_VAR_xx`: `OBJ_VAR_36`, which the seven bosses' lists set and nothing reads, and `OBJ_VAR_31` in `SpellBonus_Letter_Touch`, a small bug (see [`docs/unused.md`](docs/unused.md)).

Objects are set up from initialiser lists, which `ApplyObjInit` (and `InitObject`, which calls it) applies to the object in `bc`. A list is a run of entries ending in a byte of `$81` or above:

| Bytes | Macro | Meaning |
|---|---|---|
| `ff vv` (`ff` < `$40`) | `obj_byte field, value` | set byte field `ff` |
| `$40\|ff, lo, hi` | `obj_word field, value` | set word field `ff` |
| `$80, lo, hi` | `obj_include list` | apply another list, then continue |
| `$81`–`$FF` | `obj_end` | end of list (the game uses `$81`) |

In the sources each list is named after the object it sets up, from its handler (`ObjInit_Zinger_Patrol_3`; see Names of data under Status). Code usually loads `hl` with a constant right before calling `ApplyObjInit`, so the tracer reads each list and follows its handler. Bank `$0E` is nothing but 982 consecutive lists (`$4000`–`$79F3`, the last one empty). Those are the ones level data refers to: the level spawner near `$17F0` maps bank `$0E` and calls `InitObject` with a pointer taken from the level's object table in RAM. Following these handlers is what opened up most of banks `$08`–`$0A`.

### What the objects are

Every object the levels place, and nearly every state it goes through, now has a name. The names come from watching the game: [`tools/emu`](tools/emu/README.md) runs the built ROM in mGBA, visits every level entrance and every screenful of objects, and records which routine each object runs, which touch handler it has, which frames it shows and in which palette. Two harvests (Donkey Kong standing, walking and rolling through every level; then Diddy Kong, and both crouching, slapping, climbing and swimming) saw 1,141 of the 1,415 sprite frames on screen (counting a run through K. Rool's fake Kredits) and 275 handler routines at work. The emulator is never part of the build: its findings are two text files in `tools/emu`.

A few things this settled:

- **Touch handlers live in bank `$09`**, whatever bank the object's own handler is in. `CheckPlayerContact` jumps to `OBJ_TOUCH_HANDLER` when the player overlaps the object; the routine then decides what the touch means (`Touch_Enemy`: stomp or be hurt; `Barrel_Touch`: pick up with B; `KongLetter_Touch`, `BananaBunch_Touch`, `AnimalCrate_Touch`…) and returns into the loop. Initialiser lists name them as labels.
- **Bonus rooms are four small games** in bank `$08`, each a parent object with a row of children: `SpellBonus` (letters circle a centre and must be touched in order; a blue banana reverses the circle and a green one speeds it up), `MatchBonus` (items that cycle through pictures; stop them all on the same one), `ShuffleBonus` (the prize jumps between four spots; pick where it stopped) and `StompBonus` (stomp Klaptraps and collect ten of the banana bunches they drop). `Bonus_ShowPrize` hands out the prize from `CarrierObjectTable`.
- **Doors are objects.** `Entrance` holds the entrance record to go to and the one to come back to; `BreakableWall` becomes one when a barrel hits it, after patching the map. The Star Barrel is `StarBarrel` (one per level: it sets bit 7 of the level's flags and turns into sparkles).
- **Sticker pads**: `StickerPad` waits to be found (its collision type, `$80`, is not the player's body; most likely the hand slap), `Sticker_Appear` shows the sticker and `Sticker_Count` adds it to the save. The banana bunch placed at the same spot (`StickerBananaBunch`) is drawn green while the sticker is still there, which is what Cranky's line about sticker packs turning bananas green refers to.
- **The heads-up display** is three groups of objects that slide in from the top when something is collected and back out a second later: `HUD_Bananas_…`, `HUD_Lives_…` and `HUD_Items_…` (KONG letters, animal tokens, coins, stickers).

### Animation

Objects that animate call `AnimateObject` every frame. It counts `OBJ_ANIM_TIMER` down, and when the timer runs out it runs the script at `OBJ_ANIM` (bank `$04`, `$4001`–`$5746`) until it reaches a frame. Each script entry is a word. With bit 15 clear the word points to a frame header: it goes into `OBJ_FRAME`, the timer is reloaded from `OBJ_ANIM_SPEED`, and the step ends. Otherwise the low byte is an argument and bits 8–14 pick a command, which runs straight away:

| Word | Macro | Effect |
|---|---|---|
| `$8000`, `dw` | `anim_jump script` | continue at another script (how loops are made) |
| `$81nn` | `anim_speed n` | frames per step from now on |
| `$8200`, `dw` | `anim_call routine` | call a routine, with bank `$04` mapped |
| `$8300` | `anim_clear_flag` | clear bit 7 of `OBJ_ANIM_FLAGS`, which handlers poll |
| `$84nn` | `anim_hitbox n` | set `OBJ_HITBOX`, the hitbox number |
| `$8500`, `dw` | `anim_var38 value` | set the word `OBJ_ANIM_WORD` |
| `$86nn` | `anim_xor_attr mask` | toggle `OBJ_OAM_ATTR` bits |
| `$87nn`–`$8Ann` | `anim_sfx channel, id` | play a sound effect on channel 1–4 |

Frames are 6-byte headers in bank `$20`: 1,415 of them, the first one empty (`frame_none`). `frame tiles, offsets, count` names the frame's graphics (`count` 8×8 tiles) and its sprite offset list, which are both in the bank stored in the header's last byte (`$21`–`$3A`). `DrawSpriteFrame` copies the tiles to VRAM with HDMA and draws one 8×16 sprite per pair of tiles. Each sprite is placed by a signed `(dx, dy)` pair relative to the sprite before it, starting from the object's screen position. The draw code mirrors the offsets when the object is flipped. Each graphics bank holds its frames' tiles from `$4000` up, followed by all of its offset lists. In the sources these are `Anim_…`, `Frame_…`, `FrameTiles_…` (see Graphics below) and `FrameSprites_…`, each named after the object or routine that shows it (`Anim_Zinger_1`, `Frame_Zinger_2`, `Frame_Letter_D`). Code that stores a constant into `OBJ_ANIM` or `OBJ_FRAME` is written with `LOW()`/`HIGH()` of the label.

### Graphics

Every sprite frame's tiles are a PNG at `gfx/frames/BB/AAAA.png`, named after the bank and address of the tiles. Each image is 16 pixels tall and holds the frame's 8×16 sprites side by side, in drawing order. The four grays, from white to black, are color indexes 0–3, and white (0) is transparent. The build turns each PNG into a `.2bpp` file with `rgbgfx -c dmg -Z`, and the bank sources `INCBIN` that file. Edit a PNG and the next `make` puts the change in the ROM. Keep the image size the same: the frame header's tile count and the offset list depend on it.

The PNGs are created from `baserom.gbc` by `make extract`, which the build also runs automatically when they're missing, and existing files are never overwritten. They are not committed, so the repository holds no graphics from the game. `python3 tools/gfx.py preview` assembles every frame from its sprites and offsets into `gfx/preview/`, which makes them easier to recognise. `python3 tools/compose.py` (it needs Pillow) goes further and writes `gfx/composed/`. It exports every animation script of the main game as a strip and as a GIF that plays with the script's own timing and flips, with the frames placed relative to the object so they don't jump about. It also composes the sprites of the other programs from their tiles and layouts: the front end's sprite animations, Funky's Fishing's animations and the world map's metasprites (the Kongs, the shopkeepers and King K. Rool's galleon, which the map draws bigger as more of the six worlds' bosses are beaten). The world map's colours are its own object palettes. The front end and Funky's Fishing pick a sprite's palette in the code that draws it, so their pictures are gray, with a copy in the program's own palettes in a `_colour_guess` folder. `python3 tools/colour_tiles.py` writes coloured copies of the tile sheets themselves, in `gfx/frames_colour/` and `gfx/bgtiles_colour/`, and leaves the gray originals as they are, since the build reads those. A sprite tile takes the palette of the frame that shows it (as in the previews), and a background tile the palette it is drawn with most in the rendered backgrounds. The front end's and Funky's Fishing's sprite tiles are coloured as a guess, and tiles nothing draws stay gray; each folder's `index.csv` says, per sheet, how many tiles got a colour and from where. These sheets keep the order the ROM stores the tiles in, like a VRAM viewer, except that sheets of 8×16 sprites kept with the background tiles (the world map's Kongs, the animal buddy icons) are laid out as top and bottom pairs; the assembled pictures are in `gfx/preview`, `gfx/backgrounds` and `gfx/composed`. Everything is written at the game's own size, one pixel per Game Boy pixel. `python3 tools/upscale.py` makes enlarged copies of all of it (2× by default, sharp pixels, GIF timing kept) in `gfx_2x/`. None of these pictures are used by the build; it reads only the gray sheets in `gfx/frames/` and `gfx/bgtiles/`.

### Palettes

All colors live in bank `$80`, written with `rgb r, g, b` (0–31 per channel).

| Range | Contents |
|---|---|
| `$4000`–`$41FF` | `ObjPalette_00`–`3F`: 64 object palettes of 4 colors |
| `$4200`–`$4256` | 11 preload lists (`obj_pal_preload id, …`) |
| `$4257`–`$5016` | `BGPaletteSet_00`–`36`: 55 sets of 8 BG palettes |

At run time `wBGPalettes` and `wOBJPalettes` (`$C100`/`$C180`) hold the palettes as defined. `UpdatePalettes` scales them by `wPaletteBrightness` towards black or white (`FadePalettesToBlack`/`ToWhite`) into `wBGPalettesOut`/`wOBJPalettesOut`, then uploads whatever `wPaletteUpdate` marks as changed.

The player's palette is set by `SetPlayerPalette` (`$09:68A5`) whenever it changes form: 1 Donkey Kong, 2 Diddy, 3 Rambi, `$0D` Expresso, `$12` Enguarde, `$10` Winky. `tools/frame_palettes.py` reads those calls to colour the ridden animals' frames. Large objects (the bosses among them) use 3-byte sprite lists (see Sprite offset lists in [`docs/unused.md`](docs/unused.md)): each sprite's third byte is added to the object's palette slot, and since a level loads an object's palettes in a row, sprite k shows palette (object palette + value). The boss levels load palettes 0, 1, 2, 46, 47 and the boss's own pair, and the level's object list gives the boss its palette number (`VeryGnawty_Init` gives `$20`, `ReallyGnawty_Init` `$24`). Running the boss fights in mGBA confirmed the colours. Object palettes are shared and reference-counted. An object's `OBJ_PALETTE` is a palette ID. `AllocObjPalette` gives the first object with that ID a free hardware slot (0–7) and copies colors 1–3 into it. Color 0 is transparent and never copied. Later objects with the same ID reuse the slot. `InitObject` ORs the slot into `OBJ_OAM_ATTR`, and `FreeObjPalette` releases it when the last user is deleted. `PreloadObjPalettes` fills slots 0, 1, 2… from a preload list. Levels call it, and so do a few screens set up directly by code at `$05A8`.

Levels are described in bank `$04`. `LevelTable` has two entrance pointers per level number (the start and the Star Barrel). Entrance records are 8 bytes, and there are 237 of them: the table reaches 75, and `Entrance` objects (doorways, breakable walls, barrels that blast to a bonus room) and two small tables reach all but six of the rest. Each record points to one of 128 level descriptors (12 bytes). A descriptor names the BG palette set, the OBJ preload list and the level's other data. Both are named after the level, in the game's own spelling: the text group at `$10:41CE` holds the level names in level-number order, so level `$21` is `LevelDesc_JungleHijinxs` with entrances `LevelEntrance_JungleHijinxs_0`, `_1`… `tools/levelnames.py` follows the `Entrance` objects of each level to find the areas that belong to it (`LevelDesc_JungleHijinxs_Area1`…); the four animal bonus levels are `LevelDesc_RambiBonus` and so on. The six Candy's Challenge levels, which `Shop_Leave` enters through `CandysChallengeEntrances`, are `LevelDesc_CandysChallenge1`–`6`; a bonus cave reached from two levels is `LevelDesc_CaveMatchBonus`. Six entrance records are reached by nothing at all, and the five areas behind them are named so (`LevelDesc_UnusedRoom1`–`4`, `LevelDesc_UnusedShuffleBonus`; see [`docs/unused.md`](docs/unused.md)).

`tools/frame_palettes.py` gives the palette each sprite frame is drawn with. For 1,141 frames that is the palette seen in the running game (`tools/emu/observed_palettes.txt`). For the rest it follows objects from their init lists through their handlers, touch handlers and the tables they pick animations from (95 frames), or takes the palette of the frames next to them in the same script or table (108 frames, marked as inferred). On the shop screens the per-sprite value of a large sprite counts hardware slots in that screen's preload list, not palette numbers (at Funky's Flights, Funky's second slot holds palette 1, Donkey Kong's colours; checked in mGBA); `FramePalettes.sprite_palette` handles that. `tools/gfx.py preview` uses all this to color the previews, and `gfx/preview/index.csv` says for each frame which of the three it was. Every frame the game uses has a palette. The 70 frames left gray are all unused (see [`docs/unused.md`](docs/unused.md)); 34 more unused frames are colored, but only by that neighbour rule, so their colors are guesses.

### Backgrounds

**Levels.** A level descriptor points to a map header in bank `$04` (`MapHeader_…`, 112 of them, named after their level: `MapHeader_JungleHijinxs`). The header names a block bank, a terrain bank, flags (bit 0: vertical level, bit 1: twice the size), a tileset and the map data. A level map is a grid of 32×32-pixel blocks: 16 rows × 256 columns for horizontal levels and 64 × 64 for vertical ones, doubled when flag bit 1 is set. Three compressed layers are unpacked by `Decompress` into WRAM banks 1–3 (plus 5–7 for the second half). They hold each cell's block number, its block attribute and its terrain. Each control byte n of the compression is one of these:

| n | Meaning |
|---|---|
| `$00` | end of data |
| `$01`–`$7F` | repeat the next byte n times |
| `$80`–`$BF` | copy `n & $3F` literal bytes |
| `$C0`–`$FF` | copy `n & $3F` bytes from d bytes back in the output (d is the next byte) |

Blocks are 4×4 tiles defined in a pair of block banks (`LevelBlocks_XX`). A cell's block attribute (0–7) picks one of eight sets of 128 blocks (bit 2 the bank, bits 0–1 the set) and its block number, always even, the block. In the ROM a bank is 64 pages of 256 bytes: the tile of cell k of block n in set s is at page `$40 + s + 4k`, offset 2n, and its CGB attribute at offset 2n + 1. `DrawMapArea` (horizontal) and `DrawMapArea_Vertical` (vertical) draw blocks into the BG map as the camera moves. The terrain layer works on the same 32-pixel grid. Its byte picks one of 256 terrain types in the terrain bank (`LevelTerrain_XX`); for pixel column x of the cell, page `$40 + x` holds the ground height (bits 0–4) and flags, and page `$60 + x` a second byte (`OBJ_TERRAIN_B`), as `GetTerrainUnderObject` reads them.

These are stored as editable files, written by `make extract` and converted back by the build:

| Files | Contents | Converter |
|---|---|---|
| `data/maps/BB_AAAA_blocks.bin`, `_attrs.bin`, `_terrain.bin` | each map layer decompressed: one byte per cell, 16 rows of 256 (horizontal levels) or 64 rows of 64 (vertical ones), row by row | `tools/lzcomp.py`, a packer that reproduces the game's compressed streams exactly (all 384): greedy, a run wins a tie with the nearest back copy, copies never overlap themselves, minimum length 3 |
| `data/blocks/BB.bin` | a block bank in natural order: 512 blocks of 16 (tile, attribute) pairs | `tools/leveldata.py blocks` |
| `data/terrain/BB.bin` | a terrain bank in natural order: 256 types of 32 column bytes then 32 second bytes | `tools/leveldata.py terrain` |

**Full screens.** Title, credits, ending and similar screens are 20×18 tile maps. A screen record (`Screen_…`, named after the flow script that shows it: `Screen_Ending05`) points to 8 BG palettes, the tile map (360 attribute bytes, then 360 tile numbers) and the tiles. The loader copies 128 bytes of palettes, so the "OBJ palettes" it also loads are whatever bytes follow. That's harmless, since these screens have no sprites.

**Tiles.** A tileset is 8 KB copied by HDMA into VRAM: tiles 0–127 at `$9000`, 128–255 at `$8800`, then the same in VRAM bank 1. Some tilesets overlap the next one, so each tile bank is split at every start address. Each piece is a PNG in `gfx/bgtiles/BB/AAAA.png`, 16 tiles per row (plus `AAAA_end.png` for a partial last row). PNGs are extracted from the base ROM and built with `rgbgfx -c dmg`, like the sprite frames, and are not committed.

**World maps.** The eight world maps (state `$0D`, `$1A58`) are listed in `WorldMapTable` in bank `$05`, indexed by a per-location table at `$05:491E`. A record (`WorldMap_0`–`WorldMap_7`) points to the tile map and BG palettes in bank `$0F` and to a regular 8 KB tileset in banks `$18`–`$1B`. The tile map (`WorldTileMap_…`) is a width byte n, then n columns of 18 tile numbers followed by their 18 attributes. `CopyWorldTileMap` copies it to WRAM, and `DrawWorldMapScreen` draws it as the map scrolls. The map's sprites (Kongs, level markers) get their tiles from banks `$40`–`$41` and their palettes from `$41:5380`. Bank `$05` also holds the map's metasprites (`WorldMapMetasprites`, 4-byte steps: the Kongs' and shopkeepers' heads that mark the locations, the walking Kongs, Funky's barrel plane and the galleon, `WorldMapMetasprite_DKHead`, `_Galleon1`…), each map's list copied to `$c500` (`WorldMapList_0`–`7`) and its level markers (`WorldMapMarkers_0`–`7`: x word, y, location number, 0 for a path point; a location byte of `$FF` ends the list). Then come the location table (`WorldMapLocations`, 4 bytes per location; the low 7 bits of byte 2 are the location type), the movement table (`WorldMapMoves`: per location a path for down, up, left and right, picked by the pressed direction), the arrow table (`WorldMapArrows`) and the paths themselves (lists of marker numbers, `$FF` ends).

**Title screen.** The title is a tall picture (20×36 tiles) that scrolls up under the logo (`Title_Init`, bank `$07`). `[sTitlePicture] & 3`, a byte in battery-backed RAM (`$B0C1`), picks one of four slots in `TitleTables`. Each slot names a tile map (rows of 20 tile numbers and 20 attributes, interleaved), 32 palettes, an 8 KB tileset and a palette-swap list. As the picture scrolls, `Title_UpdatePalettes` works through the list (scroll line, source palette, slot) and swaps palettes, so the full picture shows more than 8 palettes. Slot 3 repeats slot 2, so there are three pictures: underwater, in the mines and in the jungle. The byte moves on, from 0 to 2 and round again, when the main menu opens (`Save_ComputeSummaries`), so switching off at the title screen brings the same picture back.

**Flow script.** The game's overall sequence (boot, title, menus, level entry, credits) is a script in bank `$0D` (`Flow_Boot`, `Flow_Title`, `Flow_EnterLevel`, `Flow_GameOver`, `Flow_Ending` and the other `Flow_…` labels), run by `RunFlowScript`. Each byte is a game state, an offset into the jump table at `$0300`, and a few take arguments (`flow_load_screen`, `flow_wait`, `flow_play_song`, `flow_fade`, `flow_jump`). State `$61` hands control to the separate program in banks `$F0`–`$FE`.

**The ending.** Beating King K. Rool sets bit 4 of `wMapFlags`, and leaving the level starts `Flow_Ending`: 28 credit pictures with the staff names, "Thank you for playing", then an end message chosen by `State_ChooseEndingMessage` (DK's banana hoard at exactly 101%, otherwise a hint in the chosen language) and "The End". The credit pictures are staged scenes built from level scenery tiles with the characters drawn in as background tiles; [`docs/trivia.md`](docs/trivia.md) describes them and `tools/credits_tiles.py` measures what they share with the levels.

`python3 tools/backgrounds.py` renders every level map, world map and full screen to `gfx/backgrounds/` (gitignored). Each map is drawn with the BG palettes of its first descriptor, as stored in the ROM. Some levels change palettes while playing, so a render can differ from what's on screen.

### Sound, text and other data

**Sound.** `PlaySong` (`$30F1`, song number in `a`) takes the song's bank from `SongBanks` and its tempo from `SongTempos`, then sets up four channels from `SongChannels` (four stream pointers per song). There are 35 songs, with their streams in banks `$01` and `$02` (`Song20_Ch1`, with jump and call targets labelled like `Mus_Song20_Ch1_Sub_4`). Song `$00`, the silence, and song `$22` point to single end bytes in bank `$00`. `tools/music.py` decodes every stream into the macros of `include/music.inc`, which it also writes.

A music stream is a list of notes and commands. A byte from `$81` up is a note, `$80` a rest. Each is followed by a length in ticks, unless `mus_length` has set a fixed length (and `mus_length_off` clears it). The note number, after adding the channel's two transposes, indexes `NotePeriods` (63 frequency values, from `C_2` = 1, 65.4 Hz, up a semitone each). On channel 3 the same value sounds an octave lower. Channel 4's notes are 63–79, which index on into `NoiseNotes`, the 17 entries that follow: the low byte is the noise setting (NR43). Every song's percussion uses them. A byte below `$80` is a command (handler table at `$3F0A`):

| Commands | Meaning |
|---|---|
| `mus_end`, `mus_jump` (big-endian address), `mus_jump_back` (one-byte backward offset) | end of the channel, loops |
| `mus_call`, `mus_call_x n`, `mus_call_times n`; `mus_ret` and variants | counted subroutine calls (five-byte frames from `[$1e]`); the `ret` variants also clear the fixed length, the echo, the transpose or reset panning |
| `mus_sub`, `mus_sub_ret*` | a second, one-level subroutine call |
| `mus_loop n` … `mus_loop_end`, `mus_loop2 n` … `mus_loop2_end` | two levels of counted loops |
| `mus_regs`, `mus_regs2`, `mus_duty`, `mus_envelope`, `mus_duty_envelope d, e`, `mus_volume v` | channel registers: NRx1 (duty), NRx2 (envelope; `mus_volume` sets its top nibble), the length-enable bit |
| `mus_length`, `mus_length_x n`, `mus_length_off`, `mus_length_reset` | fixed note length on and off |
| `mus_transpose`, `mus_transpose_add`, `mus_transpose_all`, `mus_transpose_off`, `mus_octave_up`, `mus_key` | the channel transpose `[$28]` (or all four channels'), and a second one `[$5a]` |
| `mus_tempo`, `mus_tempo_add` | song tempo `[$c322]` |
| `mus_vibrato`, `mus_vibrato_ex`, `mus_vibrato_off`, `mus_pitch_slide`, `mus_portamento`, `mus_sweep` | pitch effects |
| `mus_wave n` | channel 3's wave pattern (`WavePatterns`) |
| `mus_echo`, `mus_echo_off`, `mus_pan_*`, `mus_note_repeat` | alternating note volumes, panning, a repeated note |

The music uses 43 of the driver's 80 commands. Never used are the panning commands, `mus_sweep`, `mus_pitch_slide`, `mus_portamento`, the echo commands, both loop levels, the one-level `mus_sub` and its returns, `mus_note_repeat`, `mus_key`, `mus_transpose_all`, `mus_tempo_add`, `mus_regs2`, `mus_length_reset`, two of the five `mus_length_x` lengths (1 and 6), volumes 11–15 and three `mus_ret` variants. The game's songs get by with calls, jumps and register changes.

Sound effects (`SFXTable`, `$02:70E4`, 79 entries, started by `StartSFX` with the effect number & `$FE`) use a smaller format. An effect starts with `sfx_header speed, NRx1, NRx2, flags`, where bits 0–5 of the flags are a fixed note length (0 for none) and bit 6 enables the length counter. Then come `sfx_note`/`sfx_rest` and five commands from the table at `$3F00`: `sfx_end`, `sfx_regs` (new NRx1, NRx2 and flags), `sfx_vibrato`, `sfx_pitch_slide` and `sfx_sweep`. The driver also keeps nine 16-byte `WavePatterns` for channel 3 in bank `$00`. `ResetSoundHardware`, a routine that resets the sound hardware and loads wave pattern 1, has no caller anywhere in the ROM.

Where songs are played, so far: levels take theirs from byte 10 of the level descriptor. `$02` is the jungle levels (and Jungle Hijinxs), `$03` the water levels, `$04` the temples, `$07` the caves, `$08` and `$17` the forest levels, `$0D` Slipslide Ride, `$10` the mines, `$12` the factory, `$15` the girder levels, `$18` the ice levels, `$16` the six bosses before the last, and `$06` Gang-Plank Galleon. `$0B` is the bonus rooms (86 descriptors). Elsewhere, `$0F` is the world map, `$14` Funky's Flights (and the world map while flying), `$11` Cranky's Cabin, `$20` Candy's Challenge and `$09` DK's banana hoard. Booting the game plays `$05` over the Rareware and Nintendo logos and then `$0E` at the language select.

`python3 tools/soundexport.py` exports all 35 songs and 79 sound effects from your own ROM into `audio/` (WAV, or FLAC with `--flac`), and each song also as MIDI. It does not interpret the song scripts itself: it runs the game's own sound driver (`InitSound`, `PlaySong`, `UpdateSound`) once a frame in a small SM83 interpreter (`tools/gbcpu.py`, `tools/sounddriver.py`) and plays what the driver writes to the sound registers through a model of the four sound channels, so vibrato, tempo changes, transposes, envelopes and wave patterns come out as the driver makes them. A looping song is written as its intro, the loop twice and an 8-second fade; `audio/index.csv` gives each loop's start and length. The loop is found from the driver's state and then moved back to the earliest point from which the notes repeat. The MIDI files have one track per channel, 16 driver ticks to a quarter note (the note lengths are multiples of 4, 8, 16 and 24 ticks), the song's tempo, pitch bends for vibrato and loop markers; their instruments are General MIDI choices and the noise channel becomes drums by rough pitch, so they are a transcription rather than the sound. A sound effect is played on the channel the code queues it on (`wSFXQueue + n`, or the channel `anim_sfx` names); 18 effects have no use the scan finds, and those are played on channel 2 and marked as guesses in the index. As a check, the language select song and the logo jingle were recorded from PyBoy and compared: the notes, their timing and the noise hits line up (spectrogram correlation 0.90 and 0.74, the strongest pitch agreeing at 83% and 72% of moments, the rest being PyBoy's coarser 8-bit output and filtering), and the MIDI notes of the world map song are the notes its script names. The ending's song (`$13`) does reach a second pass in the game: the credits (`Flow_Ending`) hold each of their 29 pictures for 360 frames plus the fades, and running them in PyBoy, the script leaves the last picture 176.3 seconds after the song starts, about a minute into the second pass. That pass plays the same tune (channel 1's transposes are back at 0 when it jumps back). The passes differ only in ways that don't change it: the vibrato runs on from pass to pass, so a note can start a few cents off, and the noise channel, which keeps the +12 transpose of the `mus_octave_up` before its first note, writes other (silent) values during the rests that open each later pass. The export loops the whole 116.6 seconds. Two songs read data that is not what it seems. The water levels' theme (`$03`) selects wave patterns `$A0` and `$E0`, past the nine in `WavePatterns`, so its wave channel plays bytes of `SongTempos` and `SongChannels`. And because of that `mus_octave_up`, the ending's noise channel plays notes 81 and 90 where its script says 69 and 78, past the end of `NoiseNotes`: note 81 reads two bytes of the code of `ResetSoundHardware`, and note 90 the `ld bc, WavePatterns` instruction inside `LoadWavePattern`. Versions that move that data sound slightly different there; see [`docs/versions.md`](docs/versions.md). The main loop calls `UpdateSound` once on every pass, before it runs the current game state, so the music keeps playing whatever the state does, pausing a level included (the pause is handled inside `State_Level`). It only falls behind when a state takes longer than a frame: each credits picture is loaded by `State_LoadScreenMap` and `State_LoadScreenTiles` running straight after one another, and in PyBoy the song loses about two frames per picture, 54 frames (0.9 seconds) over the whole credits.

**Camera regions (bank `$06`).** Each map header's `$c45c` pointer leads to a list of 16-byte boxes (`CameraRegions_…`, named after the level): left, right, top and bottom edges of four bytes each, a flags byte, a byte and a 16-bit coordinate. When bit 1 of an edge's flags is set, its first two bytes are instead the address of another box whose same edge is used (`GetCameraRegionEdge`). `UpdateCameraRegion` finds the first box that contains the player and clamps the scroll to it. The lists have no terminator.

**Level object lists (banks `$0B`/`$0C`).** The second pointer of each level descriptor names its object list (`LevelObjects_…`, named after the level), read by `LoadLevelObjects`. The list is 8-byte records (id, flags, x, y, pointer) ending in a 0 byte. `LoadLevelObjects` copies each record into the tables at `$A8xx`–`$AExx`, indexed by its id, and `SpawnLevelObjects` creates the object when it comes into range. Bits 4–5 of the flags say what the pointer is and so what the record becomes: `$00` a banana string, drawn from a 16-byte block of bits in bank `$03` (`BananaString_…`, shared between levels; `SpawnBananaString`), `$10` a group of objects, a zero-terminated list of record ids in the same bank (`LevelObjString_…`; `SpawnObjectGroup`), both copied to WRAM at `$D800` + 16 × id when the level loads, or `$20`/`$30` an object initialiser list in bank `$0E`, whose handler makes the object what it is (a Gnawty, a barrel, a KONG letter).

**Object data in banks `$04`, `$08` and `$0A`.** Several object types carry a pointer to data of their own in a field of their own type, set by their initialiser list in bank `$0E`. The sources now use labels for these pointers.

| Data | Where | Format and user |
|---|---|---|
| `MapPatch_…` (92) | `$04:6CB4`–`$705A` | block x, block y (bit 7: the second map layer), width, height, then width × height cells of block number, block attribute and terrain byte. `ApplyMapPatch` (`$0D74`) writes the patch into the level map in WRAM, so an object can open a wall or change the ground. Pointed to by `DRUM_PATCH`, `BURIED_PATCH` or `ENTRANCE_PATCH` |
| `ObjScript_…` | `$0A:7358`–`$7AF5` | small byte-code scripts, read by eleven handlers through ten interpreters (`tools/objscripts.py` lists the command sets). Command 0 jumps; the others wait, set speeds and accelerations, change the animation, throw or spawn objects. Pointed to by the types' `…_SCRIPT` fields |
| `CarrierObjectTable` | `$08:4CA0` | 17 × 8 bytes, by `BONUS_PRIZE`: sprite frame and palette of an object, and the y offset and initialiser of the object it releases (`MatchBonus_Item_Cycle at $4652` and nearby) |
| `SpellWord_…` | `$08:4E6F` | words in letter blocks for `SpellBonus` (`SPELL_WORD`, count in `SPELL_ITEMS_LEFT`): `$80` or `$81` for two kinds of plain block, or a position byte and a letter frame (`Frame_Letter_A` + 6 × n is letter n). The words are DONKEY, KONG, COUNTRY, RAREWARE, NINTENDO, RARE, EXPRESSO, ENGUARDE, RAMBI, WINKY, DIDDY, CANDY, FUNKY and CRANKY |
| `MatchPattern_…` | `$08:4F8F` | pairs of (frames, `CarrierObjectTable` index) that each part of a `MatchBonus` row steps through (`MATCH_PATTERN`, length in `MATCH_LENGTH`) |
| `AnimalMaskTable` | `$08:5D93` | four 1-bit masks, one per animal buddy (`[$c445]` bits 4–6), copied to WRAM bank 4 at `$D800`, 16 bytes a row. `TileAnimator` tests the player's position against them |
| `ObjectDigits` | `$08:62B6` | "×", "1", "2" and "3" as 8 × 5 bitmaps, drawn with one object per set bit (`SpawnObjectDigits`) |
| `SlopeVelocities` | `$08:5AE3` | x and y speeds by the slope under an object (`OBJ_TERRAIN_B`, `MineCart_SetSlopeVelocity`) |
| `CreditsCaptions` | `$0A:53BF` | the ending's captions: x position and sprite frame for the six credits headings, the five cast names and "THE END?", whose entry is 11 + the language number in `[$c30d]` |
| `Hitboxes` | `$09:429E` | 83 × 4 bytes, by `OBJ_HITBOX`: width, height and signed x and y offsets (the x offset flips with the sprite) |

Bank `$00` also holds `CharTileTable` (`$042B`), the tile number for each character from `$20` to `$FF`, used by `CharToTile`.

**Text (banks `$10`–`$14`).** One bank per language: English, German, French, Italian and Spanish. Each starts with 16 group pointers (`TextGroups_BB`), each group a list of string pointers. Strings end in 0, `$0D` is a new line, and letters above `$7F` follow code page 850 (é = `$82`, ü = `$81`, ñ = `$A4`, ß = `$E1`, Á = `$B5`; `CharTileTable` maps them to font tiles). Two signs are reused: `$` is drawn as ™ and `£` as a double quote. The groups hold Cranky's, Funky's and Candy's lines, the level and world names (group 15) and the menu words. All 259 strings in each bank are now readable `db` text.

**Digitized samples.** Funky's Fishing calls across banks through its runtime in RAM (`Fishing_FarJump` at `$CB99`, `Fishing_FarReturn` at `$CBA7`; `hints.FISHING_RAM_NAMES` names its entry points, and call sites print their targets as labels). Its one-player loop is `Fishing_OnePlayerGame`, with `Fishing_OnePlayerFrame` each frame: A casts and reels in (`Fishing_Input`), fish swim in eight slots (`Fishing_SpawnFish`, `Fishing_MoveFish`), a hooked fish rises with the line and is scored at the top (`Fishing_ReelInOne`, `Fishing_ScoreCatch`), with combos for several of a kind and a line meter that rises and falls (`Fishing_AddToMeter`). Funky's Fishing plays speech and effects as 3-bit samples. Its LCD interrupt handler (in the RAM runtime) writes the sample bytes to NR50, the master volume, with every channel holding a constant tone: while a sample plays, `Fishing_PlaySample` patches a `jr z` into the handler (`Fishing_STATPatch`), which then runs `Fishing_STATSample` (`$CCE2`) on every other scanline. Both nibbles of a byte carry the same level, so 4 is silence. `SampleTable` (`$52:41C2`) gives the bank, address and length of each of the 11 samples (three of which nothing plays, see `docs/unused.md`): five in bank `$53`, four in `$54`, one at the end of `$55` and one filling `$56`. That is a byte every other visible scanline, 72 a frame, about 4300 a second (measured in the emulator); the timer interrupt is not used. The samples are stored as WAV files, `data/samples/sample_NN.wav`, 8-bit mono at 4300 Hz with level v as 32v; `tools/samples.py` converts them back, keeping the top three bits of each sample.

**Rare logo (bank `$0D`).** `RareLogo_Init` and `RareLogo_LoadAttributes` set up the logo: `RareLogoPalettes`, 88 tiles at `$0D:5980`, an 8×11 attribute map (`RareLogoAttributes`) and corner sprites. Each frame, `RareLogo_DecodeFrame` applies the next frame of `RareLogoAnimation` to the tile map buffer. A frame is runs of n bytes to copy (n < `$80`) or `$80` + n bytes to skip, and a 0 ends it.

**Shops and DK's hoard.** Entering a location on a world map runs one of four screens in bank `$0F`, chosen by its type in `[$c30c]`. They are full screens in the usual format, loaded by `LoadScreen`: Candy's Challenge (`$43:6720`), Cranky's Cabin (`$43:6726`), Funky's Flights (`$42:75E0`) and DK's banana hoard (`$74:5490`). The shop dialogue uses the font at `$40:4000`. Bank `$40` also holds the world map's arrow and icon tiles (`$4800`) and the screen a monochrome Game Boy shows instead of the game (`NotGBCMap`, tiles at `$4A28`). Bank `$41` holds the world map's sprites and `WorldMapObjPalettes`.

### The bonus and front-end programs

Besides the adventure itself, the cartridge holds two more programs, each with its own stack, HRAM and WRAM use. They are therefore excluded from the main game's RAM names (`hints.SECOND_PROGRAM_BANKS`).

**Banks `$F0`–`$FF`: the front end and bonus system.** The flow script enters it with state `$61` (`State_FrontEnd` calls `$F1:4000`). Its text is in bank `$FF`, in five languages, and shows what it covers:

| Area | Contents |
|---|---|
| Main menu | Adventure, Bonus, Link, Print, Options |
| Save files | three files, with copy and erase |
| Options | sound test, view items, alphabet, make flag, language, and switches for sound effects, DK Barrels and Star Barrels |
| Bonus games | *Crosshair Cranky*, with its modes "Kremling Krackdown", "Kremlings and Kongs", "Barrel O'Kremlings", "Wanted" and "Buddies Beware" (instructions included) and the hidden "Galleon Gunner", and *Funky's Fishing* |
| Link play | link-cable two-player messages |
| Game Boy Printer | printer support, with status messages, a picture album and unlockable print features |

Front-end text (bank `$FF`, now readable `db` text in `FEText_…` records, named after their first words, Latin-1 accents) goes through `FE_DrawText` (`$F0:6ADA`), with a table number in `b` and an entry in `c`. `FE_GetTextPointer` looks both up in a per-language table at `$F0:6F21`, whose 3-byte entries are a bank and a big-endian address. Text records in bank `$FF` are a 4-byte header, then characters, with `$86` for a new line and `$87` at the end. Table 0 is different: it lists menu labels as (picture sheet, row) pairs, by label id. The menu rings (`FE_LoadRing`) come from a table at `$F1:67BF` indexed by ring number. Each ring is an item count followed by three bytes per item, the last being the label id that `FE_DrawRingLabel` draws.

The front end draws its sprites through one table, `SpriteAnimTable` (`$F0:5A24`, 47 entries, `FE_DrawSpriteAnim` with the entry number in `d`). Each entry has a type and points to an array of records, picked by the variant number in `[$ff82]` (for example the language, or the item on a menu ring). A record names the number of sprites, their tiles (bank `$F6`, `$F7` or `$F8`, address big-endian) and a layout in bank `$F0`. Types 2–4 also name an attribute list (one byte per sprite, added to its OAM attributes). The layout is relative for types 0, 2 and 4, a (dx, dy) step from sprite to sprite, and absolute (x, y) for types 1 and 3. Type 4 uses 8×8 sprites, the others 8×16. `tools/feanim.py` decodes the table, and the 339 tile blocks it reaches are extracted as PNGs in `gfx/frames/` like the game's sprite frames. Bank `$F3` holds 17 framed thumbnails of game scenes (5×6 or 6×5 tiles each), listed with their size and screen slot in `ThumbnailTable` (`$F1:693A`, four slots to a page). They are read while browsing stickers.

Crosshair Cranky is `CrosshairCranky` in bank `$FE`. In single-player it starts from a DK Isle map (world map 7, drawn by the main game's world map code in bank `$05`) whose nodes open one by one: Kremlings and Kongs first, then the others as `sCrankyUnlock` (`$B0C7`) rises. A sixth node, Galleon Gunner, appears only once Gang-Plank Galleon (level `$29`) has been beaten on any save file: `WorldMap_SetUpMarkers` then sets `wMapBossesBeaten` to 6, which makes the map draw King K. Rool's galleon at full size. `CrosshairCrankyLink` (`$FE:4003`) is the two-player entry, which ring 15 feeds with mode 0–4. Both turn the mode number into an internal game number through `CrankyModeToGame`. Most of its state machines dispatch on the game number through tables of `jp` instructions (now traced). `CrankyBackgrounds` (`$F5:45FB`) gives each game its background picture (pictures 138–143) and song. `CrankyPaletteChoice` picks its eight sprite palettes from `CrankyObjPaletteSet`. `CrankyTileAnimTable` (`$FE:79CF`) animates parts of the background: per game a list of slots, each a tile count, a VRAM destination and its frames, whose tiles are in bank `$F5`. Kremlings and Kongs and Kremling Krackdown animate 8 slots of 8 tiles through 5 frames, Buddies Beware 6 slots through 2 frames and Galleon Gunner 6 slots through 11 frames. Barrel O'Kremlings and Wanted have none. See `docs/unused.md` for the details and the leftovers.

**How the front end is organised** (from naming it, with the emulator to check). `FE_Enter` (`$F1:4000`) saves the main game's stack pointer and HRAM, and `FE_ReturnToGame` restores them. At start-up the front end copies small routines into RAM: far copy and far reads at `$C886`, HDMA at `$C8CD`, sprite copy at `$C8E7`, sound at `$C930`/`$C94B`, OAM DMA at `$FF87` (`hints.FE_RAM_NAMES`). It also installs its own interrupt handlers (`FE_InstallInterruptHandlers`): a VBlank and per-line STAT pair that draws the menus' colour gradient, a plain VBlank, and serial handlers for the printer and the link cable. The menus are rings of up to five items (`RingTable`). Each item's action byte either opens another ring, chooses a save file (bit 6), sets the language (bit 5), toggles an option (bit 4) or runs an action from the jump table at `$F1:4CFA` (bit 7): `FE_Action_StickerBook`, `_ViewItems`, `_MakeFlag`, `_Link`, `_EraseFile`, `_Alphabet`, `_CopyFrom`, `_CopyTo`, `_FunkysFishing`, `_CrankyFromRing`, `_SoundTest`, `_HiScore` and `_CrosshairCranky`. Action `$8A` (`FE_Action_CrankyFromRing`) starts Crosshair Cranky with the ring item as the game; no retail ring uses it, but the kiosk demo's menu of games does (see [`docs/versions.md`](docs/versions.md)). Per-ring rules (`FE_IsRingItemHidden`) hide items: Link until `sMostBonusCoins` (`$B0C5`) is set, Make Flag until `sCrankyUnlock` (`$B0C7`) reaches 6, Copy and Erase while no file is in use. Bank `$F1` also holds a complete Game Boy Printer driver (`FE_Printer_…`: `$88 $33` packets, commands 1, 2 and 4, checksums, status decoding; the CPU drops to single speed while printing) and the Sticker Book, which prints pages and sends and receives stickers by infrared (`FE_IR_…`, driver in `$F2:6760`). Bank `$F2` holds Alphabet, Make Flag (a two-line banner typed on a keyboard and printed in big letters cut from the font sheets by `LetterPieces`), and link-cable Funky's Fishing with its result screens. Crosshair Cranky (`$F5`, `$FE`) runs 32 actors from WRAM arrays through a type table (`Cranky_RunActors`): each field of an actor is a 32-byte array (`wCranky_ActorType` at `$DB00`, `wCranky_ActorX`, `wCranky_ActorY`, … up to `wCranky_ActorID` at `$DD40`), indexed by `hCranky_Actor`; it dispatches shooting, reloading with B, spawning and the end of a game through per-game jump tables, named after the games (`Cranky_Shoot_BuddiesBeware`, …). Game numbers: 0 Buddies Beware, 1 Barrel O'Kremlings, 2 Wanted, 3 Kremling Krackdown, 4 Kremlings and Kongs, 5 Galleon Gunner. Playing each game in the emulator with breakpoints on every routine confirmed which routines belong to which game. The link-play variants and the 57-step routine of actor type 18 did not run in those single-player runs, so their names come from the code alone.

Code in these banks calls across banks in two ways. `FarCall_A_HL` (`$3FC0`) takes the bank in `a` and the target in `hl`. The other way pushes the return address `$3FD5` and the target a byte at a time (`ld a, n / push af / inc sp`), puts the bank in `a` and jumps to `$3FDC`. Often the code first pushes its own continuation the same way, with the current bank from `[$ff81]`, so the target's `ret` lands in `$3FD5`, which restores the bank and returns to that continuation. Banks `$50` and `$55` do the same through a RAM routine at `$CB99`. The tracer finds these pushed return addresses by their byte pattern and follows them as code. Both programs also copy code to RAM and run it there: interrupt handlers, the far-call trampolines and Funky's Fishing's sample player (`FishingRuntime`, copied to `$CB00`). `hints.RAM_CODE` lists these blocks, and `tools/ramcode.py` disassembles each one at its RAM address. Its labels are constants (`RAMCode_BB_AAAA`, defined with `DEF … EQU` before the block and shown as comments where they fall), and relative jumps are written as `@ + n`. An RGBDS `LOAD` block would be neater, but the two programs copy different code to overlapping RAM, which the linker refuses.

The language chosen at start-up is in `wFE_Language` (`$C805`) (0 English, 1 German, 2 French, 3 Italian, 4 Spanish). Besides the text tables, it picks one of five 8-tile words in `LanguageWordTiles` (`$F1:6A1D`, tiles at `$F1:6A40`, copied by `LoadLanguageWordTiles`) and the columns of the option labels on screen, by language (`OptionLabelColumns`, `OptionColumns_…`). Other front-end tables now decoded: `StickerPages` (`$F1:6893`, the Sticker Book's five pages, each a sticker count and a list of 12-byte sticker records whose byte 8 is the sticker's number), `SubMenuSpriteLists` (`$F1:691A`, sprite animation variants with x and y), `UniqueTileMap` (`$F0:4A9D`, a 20×32 map in which every position has its own tile, so that code can draw into the tiles) and `CharTileTable_50` (`$50:6A58`, Funky's Fishing's character-to-tile map).

**Banks `$50`–`$6F`: Funky's Fishing, plus graphics shared with the front end.** Running the game in an emulator confirms it: choosing Bonus → Funky's Fishing enters `$50:4000`, which bank `$F2` far-jumps to (`FE_LinkFishing1_AfterGame` and one other place). The game installs its own runtime in RAM: `$C800` copies `$51:42F4`–`$44F0` to `$CB00`. Its far calls push the return address, the bank, the cleanup routine `$CBA7` and the target, then jump to `$CB99` with the bank in `a`. The game draws its scenery from raw 20×18 screens in bank `$51` (360 attribute bytes, then 360 tile numbers, the same layout as the main game's full screens). `Fishing_LoadScreen` loads the one-player screen at `$51:6A90` or the second version at `$51:6D60`, the palettes at `$51:7090`/`$70D0` and a 12×4 box from `$51:7030`. Every frame, its main loop also streams a 4 KB buffer from WRAM into VRAM by HDMA, which animates its sprites (fish tiles come from bank `$52`). Its pause menu ("CONTINUE", "QUIT?") is in bank `$50` in five languages. Bank `$55` is a second small program: the Bonus menu's Hi-Score screen, entered at `$55:4000` by a far jump from bank `$F1`, with its graphics at `$4840` and palettes at `$6100`. `HiScore_Start` shows the table, or with `h = 1` ranks a new score (in `bc`/`de`), runs name entry (three letters) and saves. The table sits in save RAM in three copies (`$B400`, `$B427`, `$B44E`), each with the signature `$48 $08` and a checksum; `HiScore_LoadTable` takes the first copy that checks out and writes `HiScoreDefaults` back when none does, which is what a new save does in the emulator. Banks `$53`, `$54` and `$56` hold Funky's Fishing's samples (see Sound, text and other data). Banks `$57`–`$6F` are graphics and layout data shared with the front end. Funky's Fishing's sprites are drawn from `FishingAnimTable` (`$52:41EE`, 21 animations, `Fishing_DrawAnimFrame`): each animation has a 4-byte header (a number, a second byte, the last frame's index and the bank) and 6-byte frames (sprite count, 0, tile pointer, layout pointer), with 8×16 sprite tiles (`FishingTiles_…`, PNGs in `gfx/frames/52/`) and (dx, dy) layouts (`tools/fishanim.py`). Matching each screen's tiles in VRAM against the ROM in an emulator shows which banks each screen uses:

| Screen | Tile sources |
|---|---|
| Main menu and save select | `$5B`, `$5C`, `$61`, `$66` |
| Bonus menu (Funky's Fishing, View Items, Hi-Score, Crosshair Cranky) | `$5B`, `$5C`, `$66`, `$6B`, `$6C` |
| Hi-Score | `$55`, `$5C`, `$6B`, `$6C` |
| Funky's Fishing | `$51`, `$52`, `$5C`, `$6C` |
| Crosshair Cranky | `$18`, `$40`, `$41` (it reuses the DK Isle world map and its sprites) |

Walking the menus in the emulator gives the rest of the picture:

| Screen | Where it comes from |
|---|---|
| Rareware logo | tiles in bank `$0D` (flow state `$10`) |
| Language select | tiles in bank `$5D`; its moving background map is built by code |
| Title screen | banks `$07`, `$42`, `$45` (decoded, see Title screen above) |
| Print → Sticker Book, Alphabet | maps in bank `$58`, tiles in `$5C`, `$61`, `$62`, `$40` |

The main menu ring holds Adventure, Options, Print, Bonus and a fifth entry. Bank `$58` starts with six raw 20×18 screens (`$4000`–`$50DF`, 360 attribute bytes then 360 tile numbers each), which the front end picks by number. Its "?" screen is the first of them. After `$50E0` the bank holds layouts of other sizes. The front end keeps every picture it shows in one table, `PictureTable` (`$F0:54E7`), indexed by number. It has 149 nine-byte records, each a `picture map, palettes, tiles` entry of three (bank, address) pairs. Reading every ROM byte the game touches while it builds a screen (mGBA's read watchpoints) found this table. Each picture's size in tiles is in two more tables indexed the same way, heights at `$F0:53BD` and widths at `$F0:5452`. Most pictures are 20×18, but the font sheets (pictures 58–62) are 13 to 24 tiles wide, pictures 6 and 7 are 16×16 and picture 119 is 20×32; a height of 0 marks a picture whose map is built by code. The letter pieces at `$F2:5574` cut letters out of the font sheets from rows below the listed height, so those maps run on further (21 rows for picture 58, 19 for picture 59). Maps (`PictureMap_…`, banks `$58`–`$5B`) are either width × height tile numbers drawn with attribute 0, or full maps with the attributes first: the first six records, and others whose map is followed by room for both halves (among them the Crosshair Cranky backgrounds and Funky's Fishing's end screens). Palettes (`PicturePalettes_…`) are in bank `$5B`. Tiles are laid out in VRAM like a level tileset and run on across bank boundaries; they are built from `gfx/bgtiles` PNGs like the rest. Sticker pictures are 360 tiles, which the Sticker Book shows in order with palette 0 rather than through their map. `tools/backgrounds.py` renders every picture both ways where that applies.

| Records | Contents |
|---|---|
| 0 | the main menu screen |
| 1–5 | the Sticker Book page, in five colours |
| 8–10, 14–19 | sticker pictures |
| 11–13 | printable pictures (DK's head, the DK logo, Diddy with the Nintendo sign) |
| 20–30, 72–95, 122–130 | menu text pre-drawn as pictures, in five languages |
| 31–56, 98–117, 133–137 | the Alphabet print feature: A–Z, 0–9 and accented letters, each with a character |
| 57–71, 96–97, 118–121, 131–132, 138–144 | backgrounds and banner pieces |
| 145–148 | empty placeholders (no tiles) |

Stickers are unlocked through a bitfield in save RAM at `$B0C2` (tested by `FE_TestStickerBit`, set by `FE_SetStickerBit`). Setting those bits also adds entries to the main menu, a link-cable screen among them.

### Unused content

`python3 tools/find_unused.py` lists sprite frames, animation scripts, palettes, level blocks and tiles that nothing decoded so far refers to. The findings, as text, are in [`docs/unused.md`](docs/unused.md). It writes a report and images to `unused/`, which is gitignored because the images are the game's graphics. Before calling anything unused, it searches the undecoded bytes of banks `$00`–`$0F` for its address and reports any hits. That search is how the frame and animation pointer tables in banks `$00` and `$08`–`$0A` were found. The tracer now decodes those tables (`FrameTable_…`, `AnimTable_…`), so they count as uses, as do the frames named in other decoded tables such as `CreditsCaptions` and the letter-block words.

## Status

The ROM rebuilds byte for byte, and no part of it is copied from `baserom.gbc` any more: every byte is code, a decoded structure, or an editable file that the build converts. `python3 tools/coverage.py` measures where things stand. As of the last update:

| Category | Size | Share of non-empty ROM |
|---|---|---|
| Code disassembled into readable instructions | 110 KB | 4.1% |
| Data decoded into readable structures | 346 KB | 12.9% |
| Graphics converted to editable PNGs | 1066 KB | 39.8% |
| Data converted to editable files (level maps, blocks, terrain, samples) | 1159 KB | 43.2% |
| Located and labelled, format known, still raw bytes | 0 KB | 0.0% |
| Not identified yet | 0 KB | 0.0% |

The remaining 1.4 MB is empty padding and isn't counted.

**Completion.** Measured against the plan below, the disassembly is complete: steps 1 and 2 (every byte identified, every byte decoded or converted) and step 3, the names, are all at 100%. The step-3 figure is the average of the rows in this table, which `python3 tools/coverage.py --names` prints from the generated sources (shares are rounded down, so 100% means complete):

| Names | Done | Share | Note |
|---|---|---|---|
| Routines with a name | 1,995 of 1,995 | 100% | |
| RAM variables the code reaches by address, named | all | 100% | 529 names |
| Data labels with a descriptive name | 11,739 of 11,739 | 100% | most named by `tools/autodatanames.py` from what uses them |
| Local labels with a name | 3,255 of 3,255 | 100% | 3,104 say what the code there does; the other 151 are plain exits and jumps (`.done`, `.return`, `.jp_Name`) |
| Object fields with a fixed meaning, named | 48 of 48 bytes | 100% | the other 16 bytes are named per object type: 203 names for 76 types in `tools/objfields.py` |
| Names not marked tentative | 2,557 of 2,557 | 100% | each name once marked tentative was checked against the code |

What the rows count, and what they leave out: a local label counts as named when it has any name but an address; all but the plain exits and jumps have descriptive ones. Of the object slot, the bytes the engine gives a fixed meaning are named, and the 16 bytes each handler uses for its own purposes are named per type in `tools/objfields.py`, from reading the code (they are not in the "tentative" count). A name counts as confirmed once the code that uses it has been read for it; some of the code it rests on (link play, entering a new high score) has still not been run. These are the limits of the measure, and the to-do list below picks them up.

**Names of data.** Data that used to be named by kind and address (`ObjInit_0e_4397`, `Frame_20_4f60`, `Text_10_4244`) is now named after what uses it, by `tools/autodatanames.py`, which writes `tools/datanames.py`: an object list after the object's handler (`ObjInit_Zinger_Patrol_3`), an animation after the routine or object that starts it (the player's after the move: `Anim_DK_Roll`), a sprite frame and its tiles after the animation that shows it, a level's map, map header, camera regions and object list after the level (`MapHeader_JungleHijinxs`, `LevelObjects_ElevatorAntics`), music after its song and channel (`Mus_Song20_Ch1_Sub_4`), an entry of a big table by its position (`PictureMap_041`), and text after its English words with the language added (`Text_SoYouFoundMe_German`). Data nothing uses is called so (`Frame_Unused_…`, `MusUnused_…`). Where the generator has no user to go by it falls back on the label before the data, which can mislead, so such data is named by hand in `tools/names.py` after reading what uses it (the flow scripts, tilesets by kind of level, the Sticker Book and option tables, Crosshair Cranky's tables by game…). Names in `tools/names.py` take precedence; `dkc.sym` still maps every label to its address. To refresh the names after a change, run `python3 tools/autodatanames.py`, then `make generate`, and repeat until the tool reports nothing new.

The remaining 1.4 MB of empty padding is not counted in any of these. The engine (`$00`), the gameplay banks (`$08`–`$0A`) and the front-end program (`$F0`–`$FE`) were named routine by routine, with the emulator to check what runs where; Funky's Fishing (`$50`–`$52`) and the Hi-Score screen (`$55`) the same way. The game's top-level states, the handlers of the jump table at `$0301`, are `State_…` routines named after what they do (`State_LoadLevel`, `State_Level`, `State_WorldMapWalk`, `State_FrontEnd`…); before, they sat unnamed inside unrelated routines. The names of code no emulator run reached (link play, the end of a Funky's Fishing session, entering a new high score) rest on reading alone. Local labels inside routines say what the code there does: `Player_OnGround.pressed_a`, `HurtPlayer.partner_takes_over`, `Obj_MoveToTarget.move_left`, `Fishing_HookPhysics.back_at_surface`. They come from reading each routine and are listed by routine and address in `tools/locallabels.py`, which stops the build if an entry no longer matches a label. The 151 others keep a name from the shape of the code, given by `tools/localnames.py`, because it already says it all: `.jp_Name` (a jump to the routine `Name`, most often `.jp_NextObject` in object handlers), `.return` (a `ret`) and `.done` (a plain exit: a few straight-line instructions to a `ret`). The same file has the shapes a label gets when nobody has named it (`.loop`, `.skip`, `.else`, `.continue`, `.back`); none are left in the sources. The 158 labels that other routines jump into, which are entry points of a kind, are named by hand there too (`CheckPlayerContact.next_object`, `RestoreBankAndReturn.far_jump`, `Cranky_CheckWon.win`, the sound driver's `Music_JumpHL.play_note`…). These names rest on reading the code. Where its purpose was not clear, the label says only what can be seen, a tested value for instance (`Fishing_LinkFrame.role_bb`).

**RAM.** The main game's variables in WRAM, HRAM and save RAM are named in `tools/ramnames.py`, which also writes `include/ram.inc`; every address the main game's code reads or writes directly now has a name. Each entry has a size, so a byte inside a variable is written `wLevelEntrance + 1` or `sSaveFile1 + SAVE_BONUS_COINS`. Some addresses mean different things at different times: the sprite layer buffers at `$C500`–`$C7FF` hold world map variables on the map, and the switchable WRAM at `$D000` holds map data in some banks and the sound channels in bank 4. Those are named after their direct users, with the other uses listed in `ram.inc`. HRAM bytes that many routines borrow as scratch space are named as such (`hScratch`). An `ld hl, $ff9c` followed by `add hl, de` is a constant (−100), not an address, so it stays a number; the generator only names an HRAM or I/O address loaded into `hl` when it is then used as a pointer. Save files are `$40`-byte records at `$B000` (three files, then the system record holding the title picture, the stickers found in any file, the options and the Crosshair Cranky unlock level), with backups at `$B100`, `$B200` and `$B300`. The front end's variables are in the same file, in three lists: those both parts of the front end share (its palettes, saved stack pointer and HRAM, joypad and random state), the menus' (the rings, save-file digits, Sticker Book and Make Flag state, Game Boy Printer packets and status, the infrared link) and Crosshair Cranky's (score, ammunition, crosshair, targets, link state and the actor arrays). The routines the front end copies into RAM and runs there have names too (`FE_VBlank_Menu`, `FE_STAT_Gradient`, `FE_Serial_Printer`, `Cranky_SerialHandler`…), so `jp $ccba` reads `jp FE_VBlank_Menu`. Where WRAMX banks or reused buffers make two variables overlap, the one starting nearest below an address names it. Funky's Fishing (code in banks `$50`–`$52`) has a fourth list (`wFishing_…`, `hFishing_…`): Funky, the rod and the hook (positions, speeds and their animations), the eight fish slots at `$DDA8`, the fish on the line and the catch, score, line meter, combos, levels, the pause window and its link-play state, with the packet buffers and the bank, scroll and sample variables in HRAM. Its runtime in RAM rewrites two operands of its own sample player (`Fishing_SampleBank`, `Fishing_SamplePos`), which `hints.FISHING_RAM_NAMES` names too. The Hi-Score screen (bank `$55`) runs on Funky's Fishing's runtime and shares its HRAM, joypad and palette buffers; its own list holds the table as saved (`wHiScoreRecord`: the signature, five 7-byte entries and the checksum), the names and scores unpacked from it, the score digits and the name being entered. The three save-RAM copies are `sHiScoreTable1`–`3`. $FFCF–$FFD1 keep `a` and `hl` while the runtime makes a far jump (`hFishing_FarA`, `hFishing_FarHL`). A pointer built from its high byte is written with the name too (`ld h, HIGH(sSaveFile0)`); `tools/rampages.py` says what each such byte points to, per bank and, where a page has two uses, per routine. The same goes for the pointer arithmetic around it (`or HIGH(wWRAMX)`) and for HRAM buffers passed to a routine (`ld hl, hFishing_LinkIn`). What stays a number there is one: distances such as −100, counters, coordinates and the checksum's seed.

Code banks found so far are `$00`, `$04`, `$05`, `$07`, `$08`, `$09`, `$0A`, `$0D`, `$0F`, `$50`–`$52`, `$55`, `$F0`, `$F1`, `$F2`, `$F5` and `$FE`. Decoded so far:

| Content | Coverage |
|---|---|
| Object initialiser lists | 1,199 |
| Animation scripts | 426 |
| Sprite frames | all 1,415 |
| Palettes | all |
| Level table, entrances and descriptors | all |
| Level maps, world maps and full screens | all |
| Flow script | all |
| Music and sound effect streams | all (35 songs, 79 effects) |
| Camera regions | all |
| Level object lists | all 128 |
| Text in five languages | all 259 strings per language |
| Digitized sample table | all 11 |

Every bank now has a known purpose:

| Banks | Contents |
|---|---|
| `$00` | home code: engine, objects, sound driver and its tables, flow states |
| `$01`, `$02` | music streams; sound effects (end of `$02`) |
| `$03` | level object data: banana string blocks (`BananaString_…`) and object groups (`LevelObjString_…`) |
| `$04` | level table, entrances, descriptors, map headers, animation scripts |
| `$05` | world map code and records |
| `$06` | camera regions |
| `$07` | title screen code and tables |
| `$08`–`$0A` | object handlers (gameplay code) |
| `$0E` | object initialiser lists |
| `$0B`, `$0C` | level object lists |
| `$0D` | flow script, Rare logo |
| `$0F` | shop screen code, world map tile maps and palettes |
| `$10`–`$14` | text: English, German, French, Italian, Spanish |
| `$18`–`$1B` | world map tilesets |
| `$20` | sprite frame headers |
| `$21`–`$3A` | sprite tiles and sprite offset lists (2 bytes per sprite, or 3 with a per-sprite attribute when the object's OAM attributes have bit 4 set) |
| `$40`, `$41` | dialogue font, map icons, DMG error screen; world map sprites |
| `$42`, `$43`, `$74` | title tiles; shop and banana hoard screens |
| `$44`–`$4F` | full screens loaded by the flow script; title tiles in `$45` |
| `$50`–`$52` | Funky's Fishing (code, screens, runtime, sprites) |
| `$53`, `$54`, `$56` | Funky's Fishing samples |
| `$55` | Hi-Score screen program |
| `$57`–`$6F` | front-end pictures, maps and palettes |
| `$70`–`$73`, `$75` | full screens loaded by the flow script |
| `$80` | palettes |
| `$81`–`$8A` | level tilesets |
| `$90`–`$CB` | level blocks and terrain |
| `$E0`–`$EC` | compressed level maps |
| `$F0`–`$FE` | front end and bonus system (code, sprite scripts, graphics, Crosshair Cranky) |
| `$FF` | front-end text |

### Plan

This repository covers the retail ROM only. The goal is a complete (100%) disassembly, with every byte identified and decoded and every routine named. The earlier in-store demo (`DKC DISPLAY`, game code `BDYE`) has a repository of its own, [dkcgbcdemo-disasm](https://github.com/GamingFanboy365/dkcgbcdemo-disasm). The order of work:

1. ~~Identify every byte.~~ Done: every byte of the ROM now has a known kind (code, a decoded structure, graphics, located raw data or padding). The few things that were identified but not explained have been settled since; [`docs/unused.md`](docs/unused.md) lists them under Open questions.
2. ~~Convert the located raw data into readable or editable form.~~ Done: level maps, blocks, terrain and samples are editable files; the Rare logo animation, the Funky's Fishing sprite animations and tables, the Hi-Score screen, Crosshair Cranky's pause text and the code the game copies to RAM are decoded.
3. ~~Name and document the code, system by system, including the separate program in banks `$F0`–`$FE`.~~ Done: every routine, every RAM variable the programs reach by address, every data label and every object field with a fixed meaning has a name, local labels say what they mark, and no name is left marked tentative. See Completion above for what the measure leaves out.

**To do.** The plan's three steps are done; what is left deepens them, roughly in order:

1. ~~Run the code no emulator session had reached yet, to confirm what was read from it.~~ The listed items are done: a drawn link game of Funky's Fishing, a one-player game of it played through to level 9, printing, sending stickers over the infrared port, link play in Funky's Fishing and Crosshair Cranky, the end of a fishing session and entering a new high score have been run since, with two linked consoles and a printer emulated by mGBA (see [`docs/versions.md`](docs/versions.md)).
2. ~~Name the type-specific object fields (`OBJ_VAR_xx`) per object type, starting with the player.~~ Done: `tools/objfields.py` names them for the player and every other type; only two uses are left as `OBJ_VAR_xx` (see Objects above).
3. ~~Give descriptive local labels to the most-used routines (the engine in bank `$00`, the player code in bank `$09`), where the structural names say little.~~ Done, and since then for every other code bank as well (enemies and objects, the menus, Crosshair Cranky, Funky's Fishing): see `tools/locallabels.py`. The player's animations are named after the move now (`Anim_DK_Walk`, `Frame_Diddy_Swim_2`; the 30 animation numbers are listed in `hints.PLAYER_ANIMATIONS`); other tables of animations are still named after the routine that reads them (`Anim_SpawnCollectedBanana_…`, `Anim_Enemy_HandleContact_…`).
4. ~~Write high bytes of RAM pointers symbolically (`ld h, $b0` as `HIGH(sSaveFile0)`) and the remaining HRAM buffers loaded into `hl` as their names.~~ Done: `tools/rampages.py` (see RAM above).
5. ~~Settle the open questions in [`docs/unused.md`](docs/unused.md).~~ Done: the tiles at `$F2:5760` and `$F7:7F60` and the small front-end tables all have a known use now; the list there says what each turned out to be. The mistakes in the original code that turned up along the way are tested and described in [`docs/bugs.md`](docs/bugs.md).
6. ~~Compare the game with two more versions.~~ Done, in [`docs/versions.md`](docs/versions.md): the Japanese release, *Donkey Kong 2001* (`BDDJ`), which drops the European languages for a Japanese font and text and changes three songs only as a side effect of moved data, and the USA kiosk demo (`DKC DISPLAY`, `BDYE`), an earlier build with Print, Link-Up and Bonus switched off in its menu, Red Team and Yellow Team result messages, and Crosshair Cranky still chosen from a plain menu. The demo also restarts the console once a boss is beaten. Neither ROM is in this repository; like `baserom.gbc`, each person supplies their own.
7. ~~Separately: corrections and more detail for the [`wiki/`](wiki/README.md) (see below) and the demo ROM's own repository.~~ Done: the bonus-game, item and barrel articles have been checked against the code and corrected, with new pages on [the 101%](wiki/features/completion.md), [Link play](wiki/features/link-play.md) and [Make Flag](wiki/features/make-flag.md). The demo is disassembled in [dkcgbcdemo-disasm](https://github.com/GamingFanboy365/dkcgbcdemo-disasm), and what was found out about it here has been added to its notes.

Running the ROM in an emulator (PyBoy and mGBA, used only locally and never in the build) has become part of the method. It identifies what each part of the ROM is and shows which code and data the game really touches at run time, which catches what static tracing misses and settles whether content is truly unused.

Kept apart from the disassembly, the `wiki/` folder holds AI-written articles about the game's subjects. [Its index](wiki/README.md) lists a page for every world, level, boss, enemy, animal friend, item, object and bonus game, with counts taken from the level object lists, and the [language pages](wiki/languages/README.md): German, French, Italian, Spanish and Japanese words taught from the game's names and dialogue, with the translation quirks. Articles are written drawing on this research and on public sources, in the style of video game wikis about Mario, Donkey Kong, Nintendo and the like. Information may come from such wikis, but no text is copied: their content is usually under licenses such as CC BY-SA, which cannot be released as CC0, so the articles are written from scratch and can be CC0 like the rest of the project. Nothing in it feeds back into the sources or documentation of the disassembly.

## License

The project's own work is dedicated to the public domain under [CC0 1.0 Universal](LICENSE): the tools in `tools/`, the documentation, the names, comments and notes, and the way the sources are organised. Use it for anything, with or without credit; no permission is needed.

That waiver covers only what this project made. Donkey Kong Country itself, including the code, text, music, maps and graphics that the sources reproduce from the ROM, belongs to Nintendo and Rare and is not licensed here. That is also why the repository holds no ROM and no graphics extracted from it: you supply your own `baserom.gbc`, and the build extracts what it needs.
