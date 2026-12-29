# Unused content

This page collects content in Donkey Kong Country (GBC) that the game appears never to use. It is text only: no images from the game are committed. To see the items, run

```bash
python3 tools/find_unused.py baserom.gbc unused
```

That writes a fuller report with images to `unused/`, which git ignores. The tables below come from that report; the notes are written by hand.

## How "unused" is decided

Something counts as unused when nothing the disassembly decodes refers to it. That covers code, object lists, animation scripts, frame and animation tables, level entrances and descriptors, map headers, palette preload lists and the flow script. Before an item is listed, the bytes of banks `$00`–`$0F` that aren't decoded yet are searched for its address, and any hit is reported as a *loose match*: a table there may still use it. That search has already uncovered real tables, which shrank the lists a lot. One blind spot remains: code that computes an address (for example "the frame after this one") leaves no pointer to find, so items right next to used ones deserve extra doubt.

## Sprite frames

Frames and animation scripts are given here by address: `Frame_20_XXXX` is the frame header at `$20:XXXX` and `Anim_04_XXXX` the script at `$04:XXXX`. Those are not label names. In the sources, unused frames are labelled `Frame_Unused_…` and unused scripts `Anim_Unused_…` (see `tools/autodatanames.py`), and `dkc.sym` maps each label to its address. Everything else on this page is called by its label in the sources.

104 of the 1,414 sprite frames are never shown by any animation, object, table or script found so far. Now that every byte of the main game's banks is identified, none of them has even a loose match left (its address turning up in undecoded bytes), so these are firm finds as far as the disassembly can tell.

| Frames | What they show |
|---|---|
| `Frame_20_4bac`, `4bb8`, `4bc4`, `4be2`, `4c00`, `4c18` | letter blocks H, J, L, Q, V and Z, the six letters none of the letter-block words uses (see Object data below) |
| `Frame_20_4c1e`–`4c54` | a barrel turning, ten frames |
| `Frame_20_5032`–`505c` | a DK barrel turning, eight frames |
| `Frame_20_4c7e`–`4ca2` | character pictures, among them Donkey Kong, seven frames |
| `Frame_20_5476`, `547c`, `54d6` | Rambi in two poses and a fish (probably Enguarde) |
| `Frame_20_5674`–`5686`, `56b0` | a mine cart tilting through four angles, and one more cart |
| `Frame_20_57a6`–`57b8`, `581e` | a small creature (four frames plus one related frame) |
| `Frame_20_592c`, `5932` | two thin vertical strips |
| `Frame_20_5992`, `5cce` | a "FUEL" can and an "OIL" drum |
| `Frame_20_5e18`, `5e1e` | a gorilla-like character |
| `Frame_20_5ea8`, `5ec6` | a monkey-like character |
| `Frame_20_4264` | a small cloud or splash |
| `Frame_20_4b58`–`4b7c`, `4f8a`–`4fae`, `44f8`–`451c`, `44c2`–`44e6` | the Rambi, Winky, Expresso and Enguarde animal tokens turning, seven frames each; the heads-up display shows only each token's first frame, as a still picture (`HUD_Items_Hidden`) |
| `Frame_20_60ac`–`60ee` | a coin turning, twelve frames |
| `Frame_20_4a3e`–`4a5c`, `4a62` | Croctopus: six frames of curling tentacles and a single pose, filed with his other frames |
| `Frame_20_4e10`, `5446`, `51d6`, `5278` | one more pose each for Enguarde, Rambi, Expresso and Winky, filed after each animal's other frames |

The last four groups (51 frames) were found when the finder stopped counting an animation script as used just because the script's own loop jumps back into it. Their scripts (`Anim_04_473b`, `47d9`, `4883`, `491b`, `4dc3`, `4dcf`, `4def`, `572b`, and the token scripts `4e39`, `4e4f`, `4e65`, `4e7b`) are started by nothing: no code, initialiser list or table points at them or at the `anim_speed` line just before them. Searching the whole ROM for their addresses as raw bytes turns up only coincidences (tile maps, world map markers, a list in bank `$08` that happens to sit at `$4E37`, and code in the separate front-end program). Neither emulator harvest ever showed one of their frames.

The "STOP", "ON" and "OFF" barrel signs (`Frame_20_4dda`, `4de6`, `4dec`) were on this list too, but the Stop/Go and On/Off barrels (`StopGoBarrel`, `OnOffBarrel`) load them with `ld de`, which the finder now follows. Earlier versions of this list had 89 frames. The rest turned out to be used once the tables in banks `$08` and `$0A` were decoded: the letter blocks A–Y that spell words, the credits headings ("KREDITS", "KODING", "KARACTERS", "KOLORING", "KONCEPT", "KOMMANDER"), the cast names ("KLAP TRAP", "KRUSHA", "KRITTER", "KLUMP", "KING K.ROOL") and "THE END?" in all five languages, all of which the ending draws from `CreditsCaptions` (`$0A:53BF`), and one frame in `CarrierObjectTable`.



Since nothing uses these frames, the ROM doesn't say which palette they would be drawn with. The images `find_unused.py` writes to `unused/frames/` stay gray (or use the palette where one is known). A second set in `unused/frames_guessed_palette/` borrows the palette of the nearest frame in the same graphics bank that has a known palette, and the report lists, for every guess, which palette was used and which frame it came from. Those colors are guesses, not facts from the game.

## Animation scripts

13 scripts in bank `$04` are never started (counting a script as started only when code, an initialiser list or a table points at it, or a started script jumps to it). Twelve of them hold the unused frames listed above. The thirteenth, `Anim_04_479f`, shows six Rambi frames that other scripts use, so nothing is hidden in it. An earlier version of this list named `Anim_04_4aab`, `4d21`, `4d5b` and `4d9d`; the touch handlers start those, now that the finder follows code that loads a script's address.

## Palettes

Four BG palette sets are used by none of the 128 level descriptors and have no loose match: `BGPaletteSet_0A`, `0D`, `10` and `25`. Set `$25` is nearly black, and its last palette is solid magenta, a common placeholder color. A set could still be loaded as "the level's set plus 64 bytes" (a darkened variant, say), which no pointer search can see. Ten object palettes are used by no object list, preload list or decoded code: IDs `$0D`, `$10`, `$12`, `$18`, `$1C`, `$1D` and `$3B`–`$3E`. That is the weakest claim here, since code can pick a palette from a value the tracer can't follow.

## Level blocks

Levels are built from 32×32-pixel blocks. 1,005 blocks are fully defined in the block banks but placed in no level map. Some may be swapped in by code at run time (breakable walls, switches, animated scenery), so these are candidates. Even so, some groups are clearly whole pieces of scenery. The treetop set (`LevelBlocks_93`) has 147 unplaced blocks, including what fits together as a large treehouse platform with rope bridges that no level contains.

| Block bank | Defined | Never placed | Used by maps |
|---|---|---|---|
| `LevelBlocks_90` | 629 | 24 | `MapHeader_MillstoneMayhem`, `MapHeader_TempleTempest`, `MapHeader_MillstoneMayhem_Area1`, `MapHeader_MillstoneMayhem_Area2` … |
| `LevelBlocks_93` | 655 | 147 | `MapHeader_TreeTopTown`, `MapHeader_RopeBridgeRumble`, `MapHeader_RopeBridgeRumble_Area1`, `MapHeader_UnusedRoom2` … |
| `LevelBlocks_96` | 974 | 103 | `MapHeader_SlipslideRide`, `MapHeader_SlipslideRide_Area1`, `MapHeader_SlipslideRide_Area2`, `MapHeader_SlipslideRide_Area3` … |
| `LevelBlocks_99` | 372 | 20 | `MapHeader_MineCartCarnage` |
| `LevelBlocks_9c` | 927 | 24 | `MapHeader_JungleHijinxs`, `MapHeader_OrangUtanGang`, `MapHeader_RopeyRampage`, `MapHeader_BarrelCannonCanyon` … |
| `LevelBlocks_9f` | 90 | 45 | `MapHeader_NeckysNuts`, `MapHeader_VeryGnawtysLair` |
| `LevelBlocks_a5` | 809 | 90 | `MapHeader_CoralCapers`, `MapHeader_ClamCity`, `MapHeader_CroctopusChase`, `MapHeader_PoisonPond` … |
| `LevelBlocks_ab` | 586 | 9 | `MapHeader_VultureCulture`, `MapHeader_ForestFrenzy`, `MapHeader_VultureCulture_Area1`, `MapHeader_ForestFrenzy_Area1` … |
| `LevelBlocks_b1` | 979 | 27 | `MapHeader_SnowBarrelBlast`, `MapHeader_IceAgeAlley`, `MapHeader_SnowBarrelBlast_Area1`, `MapHeader_SnowBarrelBlast_Area2` … |
| `LevelBlocks_b4` | 416 | 84 | `MapHeader_MineCartMadness` |
| `LevelBlocks_b7` | 1021 | 22 | `MapHeader_ReptileRumble`, `MapHeader_BouncyBonanza`, `MapHeader_TorchlightTrouble`, `MapHeader_ManicMincers` … |
| `LevelBlocks_bd` | 691 | 87 | `MapHeader_TrickTrackTrek`, `MapHeader_PlatformPerils`, `MapHeader_TankedUpTrouble`, `MapHeader_TrickTrackTrek_Area1` … |
| `LevelBlocks_c0` | 911 | 97 | `MapHeader_StopAndGoStation`, `MapHeader_MistyMine`, `MapHeader_LoopyLights`, `MapHeader_MistyMine_Area1` … |
| `LevelBlocks_c3` | 216 | 68 | `MapHeader_WinkyBonus`, `MapHeader_CaveMatchBonus`, `MapHeader_BouncyBonanza_Area3`, `MapHeader_JungleHijinxs_Area2` … |
| `LevelBlocks_c6` | 233 | 65 | `MapHeader_RambiBonus`, `MapHeader_SnowBarrelBlast_Area3`, `MapHeader_IceAgeAlley_Area2` |
| `LevelBlocks_c9` | 228 | 93 | `MapHeader_ExpressoBonus`, `MapHeader_RopeyRampage_Area2`, `MapHeader_JungleHijinxs_Area4`, `MapHeader_BlackoutBasement_Area2` … |

## Level tiles

Two level tilesets contain tiles that no block uses at all, placed or not: 8 in `BGTiles_Underwater` (`$84:59F0`) and 8 in `BGTiles_BonusCave` (`$89:5E10`).

## Unused rooms

Six of the 237 entrance records in bank `$04` have no pointer to them. An entrance is always taken from a pointer: `LevelTable` (the start and Star Barrel of each level), the initialiser list of an `Entrance` object (the entrance to go to and the one to come back to), the animal bonus table or the Candy's Challenge table. No code works one out; every write to `wLevelEntrance` copies one of those. None of the six addresses appears in any of them, nor as raw bytes anywhere in banks `$00`–`$0F`. They lead to five level descriptors that nothing else reaches, all set up like bonus rooms (flags `$88`, the bonus room music):

| Descriptor | Entrances | What it is |
|---|---|---|
| `LevelDesc_UnusedRoom1` | `LevelEntrance_UnusedRoom1_0`, `_1` | a small jungle room (5×6 blocks, its own map), with no objects |
| `LevelDesc_UnusedRoom2` | `LevelEntrance_UnusedRoom2` | a rope bridge in front of a waterfall, in the treetop tileset; no objects |
| `LevelDesc_UnusedRoom3` | `LevelEntrance_UnusedRoom3` | a factory room with arrow signs; no objects |
| `LevelDesc_UnusedRoom4` | `LevelEntrance_UnusedRoom4` | a second factory room that looks alike, with its own map and another palette set; no objects |
| `LevelDesc_UnusedShuffleBonus` | `LevelEntrance_UnusedShuffleBonus` | the map of `LevelDesc_CaveMatchBonus` (the bonus cave reached from Manic Mincers and Elevator Antics, whose entrance record is the one right before) with an object list of its own: a `ShuffleBonus` where the used room has a `MatchBonus` |

So the ROM holds four finished but empty rooms, and a second bonus game for a room that is in use. 

`LevelDesc_UnusedRoom1` is more than a spare room: it is what is left of a level-sized area. Its two entrance records are of the kinds only `LevelTable` otherwise uses, a level start (kind 1) and a Star Barrel restart (kind 2, with a last byte of 3). They are the one start and the one Star Barrel record in the ROM that `LevelTable` does not list, and the start position, (72, 330), lies below the room, which is only 192 pixels tall. The kiosk demo (see [`versions.md`](versions.md)) still has the objects: there the same one-screen map comes with a list of eleven objects placed at x 674 to 1391, far outside it. They are a return exit, an Expresso crate, eight banana strings in a line descending to the right, and an extra-life balloon at the end of the line, much like the Expresso room of Orang-utan Gang (`LevelDesc_OrangUtanGang_Area2`), which has the same ingredients in the same order. So the area was once a larger jungle map entered like a level; by the kiosk build its map had already been cut down to one screen, and retail then emptied the object list. Two more traces remain in retail: the two banana string shapes that list used are still in bank `$03`, used by nothing (`BananaStringUnused_006` and `BananaStringUnused_039`). The entrances are unreferenced in the kiosk build as well, so the area could not be reached there either. What the larger map looked like is not in either ROM. `tools/backgrounds.py` renders the four maps (`map_6711`, `map_6651`, `map_6831` and `map_6840`). These labels used to be called `…_LevelTable_N`, a name the generator gave them only because they follow `LevelTable`; that hid them.

## World maps

The eight world maps take their BG palettes from 128-byte blocks in bank `$0F`, spaced `$80` apart. Six blocks in that run are used by no map record:

| Block | Contents |
|---|---|
| `$499C`, `$4A1C`, `$4D9C`, `$4E1C` | one pale color throughout: blank filler |
| `$4A9C` | blank except a magenta palette and a pink ramp, typical placeholder colors |
| `$4E9C` | first half blank; second half eight clean color ramps (magenta, yellow, brown, orange, gray, blue, green, red), which looks like a test palette |

Only the first 64 bytes of each block (8 BG palettes) reach the screen, so the colors in `$4E9C`'s second half would never show even if the block were loaded. Three world tilesets have tiles no world map uses: 7 in `BGTiles_WorldMap1` (`$18:55C0`), 9 in `BGTiles_WorldMap2` (`$19:4000`) and 3 in `BGTiles_WorldMap6` (`$1B:4000`). These could still appear through the map's own code, for example as level markers.

An earlier version of this page listed two unused lists of level markers in bank `$05`, at `$45D6` and `$48CA`. That was a mistake in the decoder, which ended a marker list at an entry whose first byte is `$FF`. The game ends a list at a *location* byte of `$FF` (`WorldMap_SetUpMarkers`); an entry starting `$FF` is just a point at x = 255. The two "lists" are the second halves of DK Isle's markers (worlds 4–6 and Gang-Plank Galleon) and of world 6's, and all of them are used.

World map 7 is reached by no location in the location table, but it is not unused: it is the island map of single-player Crosshair Cranky (see below). It shows the same island as map 0 with its own markers, the seven locations of type 6, and `WorldMap_DrawGalleon` and `WorldMap_LoadGalleonTiles` check for it by number.

## Title screen

The title picks one of four slots with `[$B0C1] & 3`, but slot 3 is an exact copy of slot 2 (same map, palettes and tileset). So there are only three title pictures. The number itself only goes from 0 to 2 (`Save_ComputeSummaries`), so slot 3 is never picked. The kiosk demo has the same four slots and does count to 3, so the jungle picture comes up there twice as often as the others. The repeat could be filler or a placeholder for a fourth picture that was never made.

## Front-end picture table

`PictureTable` (149 records) ends with four placeholders, records 145–148. They point at a "map" inside the palette block and at tiles past the end of bank `$6F`'s data, so they hold no picture. The table also repeats some records back to back: the English and French main-menu text appear 7 and 8 times. That's more likely one picture reused for several menu states than unused content.

Five more pictures are loaded by nothing: 97 (Funky floating in a rubber ring among wreckage), 118 (clouds), 119 (Funky's barrel plane over the sea), 120 (a tile pattern of waves) and 131, repeated as 132 (Funky in a boat full of bananas). No constant picture number, table entry or direct reference to their maps, palettes or tiles leads to them. An earlier version of this page took the two pictures of Funky for result screens of Funky's Fishing, but every ending of that game has been played and uses the plain stone frame, picture 96. All five fit the cut game Funky Bomber much better (see [below](#what-funky-bomber-was)).

### Candy Klash and Funky Bomber

These two names belong to the Bonus menu, but the game never shows them there. The evidence, from the code, the data and running the game in an emulator:

| Check | Result |
|---|---|
| The Bonus ring as played | four entries: Funky Fishing, View Items, Hi-Score, Crosshair Cranky |
| The Bonus ring with every unlock bit at `$B0C2`–`$B0C5` set | the same four entries (only the main ring changes, gaining Link-up) |
| Which label pictures the ring reads | record 28 for Crosshair Cranky and View Items. That sheet's other words are "CANDY KLASH", "FUNKY BOMBER", "STICKER BOOK", "ALPHABET", "MAKE BANNER" and "SFX"; the first two never appear on screen. The labels for Funky Fishing and Hi-Score come from a different sheet, record 122, which belongs to the fishing game. |
| The plain-text label lists in bank `$FF` (French, German, Spanish, Italian) | the Bonus ring's slots read "Candy Clash, Funky Bomber, Crosshair Cranky, View Items" in every language |
| Instructions | bank `$FF` has instructions for Funky's Fishing and for every Crosshair Cranky mode, and none for either name |
| Code | no program or code path for either has been found; the bonus programs identified are Funky's Fishing (`$50`–`$52`), the Hi-Score screen (`$55`) and Crosshair Cranky (front end) |

So Candy Klash and Funky Bomber are not reachable in single-player play. They look like the Bonus menu's original first two entries, replaced by Funky Fishing and Hi-Score late enough that the old label graphics and text lists were left in. In the kiosk demo's link menu the item that starts the fishing game is labelled FUNKY BOMBER, while its Bonus menu already says FUNKY FISHING for the same game (seen with two linked consoles, [versions.md](versions.md)). Funky Bomber was not an earlier name for the fishing game, though: it was a game of its own, and its pictures are still on the cartridge (next section). Retail's link menu, opened the same way, reads FUNKY FISHING, VIEW ITEMS and CROSSHAIR CRANKY, so no menu of the finished game shows either name.

#### What Funky Bomber was

The front end's sprite animation table (`SpriteAnimTable`, `$F0:5A24`) has eight entries in a row, 11 to 18, that nothing draws. Every caller of `FE_DrawSpriteAnim` was checked, including the one in Crosshair Cranky that takes the number from an object, and every number that game can put there. The tiles have no other reference either.

| Entry | Picture | Frames |
|---|---|---|
| 11 (`SpriteAnim11_Plane`) | Funky's barrel plane seen from above | 1 |
| 12 (`SpriteAnim12_PlaneShadow`) | the outline of a smaller plane in one colour, a shadow | 1 |
| 13 (`SpriteAnim13_FallingBarrel`) | a barrel getting smaller, as if dropped from the plane | 4 |
| 14 (`SpriteAnim14_Ships`) | plain long shapes, pointed at one end and round at the other: 5, 3 and 2 squares of 16 pixels long, and a single square, each upright and lying down | 8 |
| 15 (`SpriteAnim15_Parachute`) | a parachute | 4 |
| 16 (`SpriteAnim16_Smoke`) | puffs rising in a column, smoke or an explosion | 4 |
| 17 (`SpriteAnim17_Splash`) | a splash in water | 7 |
| 18 | a turning piece of something round, perhaps a tyre | 7 |

With them go the unused pictures of the front end: the same plane drawn large over the sea (119), clouds (118), a pattern of waves in 16-pixel squares (120), and Funky either adrift among wreckage (97) or in a boat full of bananas (131), both with two broken ships on the horizon.

Put together they suggest a naval battle in the manner of the board game Battleship: ships of several lengths on a grid of water, a plane that drops barrels on a square, a splash for a miss and smoke for a hit, then a picture for the loser and one for the winner. Its place in the link menu fits a game for two. That reading is a guess from the pictures. There is no gameplay left: every byte of this ROM and of the kiosk demo is accounted for, and none of it is code, rules or instructions for such a game. In *Donkey Kong 2001*, which has not been disassembled, every direct call of the two routines that draw these sprites and load these pictures was checked, and none asks for them. Nothing says why the game was dropped.

The kiosk demo has the same sprites and pictures, and so does *Donkey Kong 2001* (compared byte for byte in all three). The demo adds one more trace: its View Items screen has two pages, titled FUNKY BOMBER and CANDY KLASH, with five round icons each. Funky Bomber's are TNT, a wheel or mine, two barrels and a tyre; Candy Klash's are animals. In the finished game the same table is still there with no reader (`ViewItemsPages_Unused`, `$F1:678A`).

The sprites' colours are not stored with them. Four palettes of `CrankyObjPaletteSet` (`$FE:77E1`) that no game selects, 9, 10, 11 and 18, may have been meant for this game: with palettes 8 and 9 the small plane comes out white with a brown barrel, like the large picture. That too is a guess.

#### Title sprites and "COMING SOON Q3"

The two games also have large title words drawn as sprites, in the outlined style of the front end, with versions per language. They sit in bank `$F6` (8×16 sprites), and the front end's sprite animation table (`$F0:5A24`, run by `FE_DrawSpriteAnim`) has entries for them:

| Animation | Tiles | Words, by language |
|---|---|---|
| 2 (`SpriteAnim02_FunkyBomberTitle`) | `FunkyBomberTitle` (`$F6:54E0`), `FunkyBomberTitle_French` (`$58A0`) | "FUNKY BOMBER" in English, German, Italian and Spanish, "BOMBES FUNKY" in French |
| 3 (`SpriteAnim03_CandyKlashTitle`) | `CandyKlashTitle` (`$5620`), `_German` (`$59E0`), `_French` (`$5760`), `_Italian` (`$5B20`) | "CANDY KLASH" in English and Spanish, "CANDY'S CLASH" in German, "CLASH CANDY" in French, "SCONTRO DI CANDY" (two lines) in Italian |
| 7 (`SpriteAnim07_ComingSoon`) | `ComingSoonQ3` (`$5D00`, 40 sprites) | "COMING / SOON" over a large "Q3", one version for all languages, laid out at fixed screen positions |

Each language's entry gives the sprite count, the tiles and a layout in bank `$F0` (`SpriteLayout_…`): steps of (dx, dy) from sprite to sprite for the words, and absolute positions for "COMING SOON Q3". Nothing starts these three animations. Every call of `FE_DrawSpriteAnim` with a constant number uses others, and the two that pass a number from a list (`$F1:5C89` for the Hi-Score screen, `$FE:6909` for Crosshair Cranky) don't use 2, 3 or 7. None of these tiles was read in any emulator session either. The animations get their palette from the caller (`[$ff82]`), so their colours are unknown: any coloured picture of them is a guess, and the gray tiles are the real data.

Entries 11 to 18 are unused as well (see [above](#what-funky-bomber-was)), and nothing was found that draws 26 (a tumbling stone or nut) or 32 (a banana). There is also a small leftover: the 2-sprite layout at `$F0:5C7E` is followed by four more layout steps (`SpriteLayoutUnused_SpriteAnim01`, `$F0:5C82`) that no record uses, as if it once described a 6-sprite picture.

"Q3" reads like a release quarter. Next to the two cut games' titles, the screen looks like a placeholder for Bonus entries that weren't finished yet, perhaps for a preview or demo build. (The "coming soon" graphic was noted before on The Cutting Room Floor.)

### Crosshair Cranky: Baddy Generator and Galleon Gunner

Label sheet 30 (English; sheets 83, 87, 91 and 95 in the other languages) holds eight menu words: BADDY GENERATOR, BARREL 'O KREMLINGS, WANTED, BUDDIES BEWARE, GALLEON GUNNER, ARE YOU SURE?, COPY FROM and COPY TO. The menus draw a word by label id. Text table 0 of each language (`$F0:6F21`) turns that id into a (sheet, row) pair, and the ring table at `$F1:67BF` lists each ring's label ids. Checking every ring and every direct label store gives this:

| Label | Id | Used by |
|---|---|---|
| BADDY GENERATOR | 31 | nothing |
| BARREL 'O KREMLINGS | 32 | ring 15 (Link-up Crosshair Cranky modes) |
| WANTED | 33 | ring 15 |
| BUDDIES BEWARE | 34 | ring 15 |
| GALLEON GUNNER | 35 | nothing |
| ARE YOU SURE? | 36 | the erase confirmation (`$F1:553A`) |
| COPY FROM / COPY TO | 37, 38 | rings 11 and 12 (copying a save file) |
| CANDY KLASH / FUNKY BOMBER | 10, 11 | nothing |

Four words on the sheet before it are unused as well. Picture 29 reads SOUND TEST, STAR BARRELS, DK BARRELS, TITLE, STANDARD, TYRES, NECKY'S and ON/OFF BARREL. The first three are items of the Options ring and TITLE was one in the kiosk demo. STANDARD, TYRES, NECKY'S and ON/OFF BARREL (ids 27 to 30) are in no ring of retail, the kiosk demo or the Japanese version, and no code stores their ids. Tires, Neckys and On/Off Barrels are all things in the levels, so the four may have been the choices of one menu, but nothing says which. They follow TITLE on the sheet, so they could have been its choices, but that is a guess, and TITLE counts to five. The Japanese version backs this up. Its label table (`$F0:6FCD`) points every word the menus use at a new Japanese picture, and leaves TITLE, these four, BADDY GENERATOR and GALLEON GUNNER on the old English sheets.

Ring 15 is the Link-up mode list. It reads Kremlings and Kongs, Barrel O'Kremlings, Kremling Krackdown, Buddies Beware, Wanted, the same order as the instruction texts in bank `$FF`. Its first and third words come from a newer sheet, record 122 (rows KREMLING KRACKDOWN and KREMLINGS AND KONGS, after RESTART GAME, HI-SCORE and FUNKY FISHING). So two of sheet 30's five mode words were replaced. BADDY GENERATOR is never shown, and no mode, text or code uses that name. It is most likely the old name of Kremling Krackdown or of Kremlings and Kongs, but nothing in the ROM says which.

Galleon Gunner, on the other hand, is a real mode, but a secret one. In single-player, Crosshair Cranky is played from a map of DK Isle (`CrosshairCranky`, bank `$FE`, entered with the island node number 1–6 in `h`). Running the game in PyBoy and setting the SRAM bytes involved shows how the nodes open:

| Node | Name on the banner | Opens when |
|---|---|---|
| Cranky's hut | Crosshair Cranky | always (the starting point) |
| 1 | Kremlings and Kongs | always |
| 2–5 | Barrel O'Kremlings, Kremling Krackdown, Buddies Beware, Wanted | one by one, as `[$B0C7]` rises (`FE_RaiseCrankyUnlock` raises it after a game) |
| 6 | Galleon Gunner | a galleon appears by Cranky's hut once any save file has bits 0–2 set in its byte for level `$29`. That byte is at file offset `$29` (`$B029`, `$B069` or `$B0A9`), and level `$29` is Gang-Plank Galleon (its map is the ship's deck). The check is at `$05:43F2`, in the main game's world map code, which draws this map too: it sets `wMapBossesBeaten` to 6, and the map then draws King K. Rool's galleon at full size. |

Choosing the galleon starts a shooting gallery on the side of a ship, with targets in the hull's portholes. It works and ends with the usual "You Win/You Lose" box. It is the only mode with no instruction screen: `CrankyShowInstructions` skips mode 5, and bank `$FF` has no text for it. The banner name comes from the level-name list in bank `$10` ("Galleon Gunner" is its last entry, after "Return to island map"). Link play doesn't offer it, so its menu label (id 35) is never drawn either. Galleon Gunner is a hidden reward for finishing the adventure, easy to miss and undocumented in the game, but not cut.

One more leftover sits in bank `$FE`. Each mode number is turned into an internal game number through a six-entry table. `CrankyModeToGame` uses `{4,1,3,0,2,5}`. Right before it, `CrankyModeToGame_Unused` (`$FE:40AE`) holds a different order, `{3,4,1,2,0,5}`, and nothing calls it. Read the same way, it describes a menu ordered Kremling Krackdown, Kremlings and Kongs, Barrel O'Kremlings, Wanted, Buddies Beware, Galleon Gunner. That is an earlier layout: the kiosk demo, which has no island map, offers the first five in exactly that order on a menu ring and uses this table for it (see [`versions.md`](versions.md)). The ring action that started a game from that menu, `$8A` (`FE_Action_CrankyFromRing`), is also still in retail, with no ring that uses it.

## Text

The English text bank has one line no pointer reaches: "I'm going for a nap." (`UnusedText_TextGroups_10`, `$10:62F1`). It belongs to Cranky's line "All this game play / is too much for me." In French, Italian and Spanish the matching string has a third line saying the same thing ("Je vais me coucher.", "Farò un pisolino.", "Me voy a echar una siestecita."). In English the second line ends with a 0 instead of a new line, so the string stops early and the nap line becomes a separate string nobody points to. The German text has no nap line at all ("…Ich bin reif fürs Affenhaus!"). All other strings, in all five banks, are reached.

### A missing end marker in the Spanish front-end text

The front end's text records in bank `$FF` each end with a `$87` byte. The Spanish instructions for Crosshair Cranky ("Mirilla Cranky", `FEText_MirillaCrankyMueveEl` (`$FF:601A`)) end with a new-line byte instead, so the text runs straight on into the next record, the Spanish Funky's Fishing instructions, including that record's four header bytes. The other four languages end the same text properly. `FE_DrawText` reads until it meets a `$87`, so in Spanish this screen would print the fishing instructions as well, with the header bytes drawn as stray characters. These general Crosshair Cranky instructions (text table 5, entry 5) are drawn when `FE_Main` runs with `[$c981]` = 3 (`$F1:425A`). No emulator session has reached that screen yet, so how it looks in play is unconfirmed.

## Music

`tools/music.py` follows every channel of every song through its jumps and calls and decodes whatever it reaches. That leaves 393 bytes no song reaches; in the sources they're labelled `MusUnused_…` or commented "never reached":

| What | Where | Size |
|---|---|---|
| An alternate arrangement of a section of song `$18`, the ice levels' music (Snow Barrel Blast, Ice Age Alley). On channel 2 a subroutine (`MusUnused_01`, `$01:4FA9`) plays section A, a passage nothing else uses (`MusUnused_01_Sub` (`$01:50E2`), 30 notes of a D/A pattern), section A again and section B. The song itself only ever plays A then B. Channel 3 has a matching unused subroutine (`MusUnused_02_Sub` (`$01:5560`) and the two after it). | bank `$01`: `$4FA9`–`$515B` and `$5560`–`$55A8` | 169 bytes |
| Short pieces that no jump or call reaches, up to 14 notes each (one only sets registers) | songs `$02`, `$0F`, `$10`, `$12`, `$14`, `$15`, `$16` | 181 bytes |
| An end byte after a channel's final loop jump, never reached because the loop never ends | 43 streams | 43 bytes |

The short phrases are probably leftovers of edits to those songs. The song `$18` passage is the only unused piece of real length. `tools/soundexport.py` can now play the driver's output, but it exports whole songs, so this passage has still not been heard: that would take pointing a channel of a song at it.

## Code

`ResetSoundHardware` resets the sound hardware (NR52, NR51, NR50, the wave channel) and falls into `LoadWavePattern`, which loads wave pattern 1. Nothing in the ROM calls or jumps to `$36A7`; the game uses `LoadWavePattern` directly. It's a small leftover, probably an older entry point of the sound driver. Its bytes are read all the same, as data: the ending's noise channel plays a note past the end of `NoiseNotes`, which lands on two bytes of this routine (see `docs/versions.md`).

The routines at `$F0:4707`–`$47A4` have no callers either. They step a point along a line: they take the absolute values of dx and dy and pick the direction. No call, jump, far call or table in the ROM reaches them.

A few more pieces of code in the main game's banks can't be reached:

| Where | What |
|---|---|
| `KingKRool_Touch` | an object handler (it checks `[$ffb0]`, then spawns objects from `ObjInit_KingKRool_BeginRuns_1` (`$09:4918`), `$4934` or `ObjInit_KingKRool_FakeDefeat` (`$09:4927`)). No list, table or code points to it |
| `Save_ComputeSummaries_Far` | `rst_farcall Save_ComputeSummaries` and `ret`, right after another `ret`, with no caller |
| `Obj_DoNothing_0A` | a lone `jp NextObject` after an initialiser list, with no caller |
| `$09:4DFC` | the same `jp NextObject`, sharing its first byte (`$C3`) with the end byte of the list before it |
| `$09:71F3` (`.unreached_71f3`) | 13 bytes inside `Tire_PushDown_Touch` that the `jr` before them always skips. They repeat the lines above them with different values (they test bit 7 of the player's y speed and set it to `$FD00` instead of `$0300`), so they look like an older version left in place |
| `$00:03F5`, `$00:1DB5` | a `jr` and a `ret` that nothing reaches, at the end of other code |
| `$F2:4A38`, `$F2:4A4D`, `$F2:6F25`, `$FE:4E37`, `$FE:6E52` | a `ret` (or `add a, $18`) right after a `ret`, `jr` or `jp`, in the front-end program |

Two instructions that miss their target, so that what they were meant to do never happens, are described in [`bugs.md`](bugs.md): the points `Cranky_TallyBonus` drops and the letter ring that does not turn back.

## Front-end data

Funky's Fishing's sprite animations 10 and 11 each have one more frame's data after their last frame: a 9-sprite layout and its tiles (`FishingLayoutUnused_10` (`$52:54F0`) with `FishingTilesUnused_10` (`$52:5528`), and `FishingLayoutUnused_11` (`$52:58A8`) with `FishingTilesUnused_11` (`$52:58E0`)). The animation headers stop one frame short, and no pointer anywhere reaches them (the two byte matches in banks `$50` and `$55` are an instruction and unrelated data). Put together, each looks like the animation's regular 3-sprite figure stacked three times. The kiosk demo explains them: there both animations have nine frames, and these blocks are the first three. The cast was shortened to six frames, and the tiles of the others stayed.


`ViewItemsPages_Unused` (32 bytes at `$F1:678A`, between `RingCircle` and a table read by `FE_IsRingItemHidden`) wasn't read in any emulator session, and no pointer anywhere in the ROM leads to it. It holds 10 bytes, a two-entry pointer table and the two 9-byte records it points to, so it lost its user. The kiosk demo shows what it was: the two pages of its View Items screen, titled Funky Bomber and Candy Klash (see [above](#what-funky-bomber-was)).

The Options ring has the remains of a fifth option. `OptionVariables` lists four variables, and the fourth, `wFE_OptionTitle`, has no ring item: `Ring_05` holds SFX, Sound Test, Star Barrels and DK Barrels, and no ring uses action `$13`, the one that would change it. The code for it is all there. `FE_SelectRingItem` counts option 3 from 0 to 4 where the others flip between 0 and 1, and `FE_DrawRingExtras` draws it as a digit when the Options ring's item 4 is selected, at the columns in `OptionColumns_Title`; the ring's items stop at 3. The kiosk demo shows what it was: its Options ring has a fifth item labelled TITLE with a number from 1 to 5 after it. Nothing reads the number there either (see `docs/versions.md`).

The option's digits are still there too: `BGTiles_TitleOptionDigits` (`$F1:6F40`) holds 1 to 5, the only values it had, and they are copied to VRAM whenever the menus load the words ON and OFF. (Those words are `BGTiles_LanguageWords`. `LanguageWordTiles` has a pointer to each word, but `LoadLanguageWordTiles` reads only the first and copies both words in one go, so the second pointer of each language is what goes unused.)

**Three fishing samples.** Funky's Fishing has 11 digitized samples and plays eight. `Fishing_PlaySample` is called from seven places, and between them they ask for samples 0, 3, 4, 5, 6, 7, 8 and 10. Nothing asks for 1, 2 or 9 (`data/samples/sample_01.wav`, `sample_02.wav` and `sample_09.wav`, between half a second and a second long). *Donkey Kong 2001* has the same calls with the same numbers. The kiosk demo has none of the 11 recordings.

**Sounds the sound test leaves out.** It counts from 0 to 71 and wraps around, which ends at effect `$8E`. `SoundTestEffects` goes on for five more, `$90` to `$98`, and the last two of the game's effects, `$9A` and `$9C`, aren't in it. The list and the count apparently weren't kept up as effects were added. This is no sign that the effects themselves are unused: `$92` is the small bounce on a tire, for one.

**Four entrances in Buddies Beware.** `BuddiesBeware_Entrances` lists six ways in, from the left and the right on each of the three rows. The order list only ever uses two of them: from the left on the top row, and once in every six from the right on the middle row.

## Object data

Bank `$08` holds words spelled in letter blocks (`SpellWord_…`, used by `SpellBonus`): DONKEY, KONG, COUNTRY, NINTENDO, RARE, EXPRESSO, ENGUARDE, RAMBI, WINKY, DIDDY, CANDY, FUNKY and CRANKY. Right after KONG comes RAREWARE (`SpellWord_Rareware_Unused`, `$08:4EB2`), which no object spawns. The only object that uses the KONG list (`ObjInit_SpellBonus_9`, `$0E:4019`) stops after its 8 entries (four letters and four blocks), so the eight RAREWARE letters are never reached.

8 of the 92 map patches in bank `$04` have no pointer to them (`MapPatch_Unused_1`–`8`, at `$04:6DCD`, `$6E02`, `$6E16`, `$6F8E`, `$6F9E`, `$6FAE`, `$6FBE` and `$6FFD`). The four at `$6F8E`–`$6FBE` are the same 2×2 patch with different positions. Two movement scripts in bank `$0A` (`ObjScript_Kritter_Unused_1` (`$0A:7495`) and `ObjScript_Kritter_Unused_2` (`$0A:74AC`)) have no pointer either. All of these could still be picked by code arithmetic, but no such code has turned up.

Bank `$31` ends with 31 sparkle sprite tiles (8×16, at `$31:5CA0`) after the last frame's tiles, which no frame points to.

## Sprite offset lists

An earlier version of this file listed 2.3 KB of bytes after sprite offset lists as never read. That was wrong. When an object's OAM attributes have bit 4 set, `DrawSpriteFrame` (path `.own_attrs`) reads 3 bytes per sprite instead of 2: dx, dy and a value added to that sprite's attributes, which gives each sprite its own palette. The bosses and other large objects are drawn this way. 167 of the 1,414 frames use these 3-byte lists, and the "leftover" bytes were their third bytes. The frame headers don't say which layout a list uses; `tools/gfx.py` (`sprite_layouts`) counts a list as 3-byte when the room before the next list, or the padding at the end of the bank, is exactly 3 bytes per sprite.

What remains after that are 15 short runs that nothing reads (`FrameSpritesTail_…`): one after a list in bank `$31` and fourteen 2-byte runs after lists in bank `$37`.
## Level object blocks

Bank `$03` has 16-byte blocks that no level object list points to (`BananaStringUnused_…`; the used ones, `BananaString_…`, are the banana strings the levels place), between the ones that are used.

## Checked and found complete

These turned up nothing unused, which is worth knowing too:

| What | Result |
|---|---|
| Level maps | all 112 map headers are used by level descriptors, and every byte of compressed map data in banks `$E0`–`$EC` belongs to a map |
| Level descriptors | all 128 are pointed to by at least one of the 237 entrance records (but six of those records, and so five descriptors, are themselves unreached: see Unused rooms) |
| Full screens | all 39 screen records in their banks are loaded by the flow script, with no unreferenced records next to them |
| Game states | every state in the `$0300` jump table is selected by the flow script or by code |

## Open questions

Nothing is left on this list. Every byte of the ROM is identified, and the items whose use wasn't known have all been traced to the code that reads them:

| Item | What it is | How it was settled |
|---|---|---|
| 256 tiles at `$F2:5760` (`BGTiles_BannerPieces`) | the pictures around a Make Flag banner: eight framed character portraits (`$5760`; Donkey Kong, Diddy, Cranky, Funky and Rambi are clear, the other three look like Candy, a Klap Trap and Klump), stored on their side because a banner is printed along the paper, then the KONG letters, bananas, rope and vines, once for the sides (`$5F60`) and once for the ends (`$6360`), 16 tiles each. `FE_DrawBannerBorder` repeats the side pieces; `FE_DrawBannerEndPiece` and `FE_DrawBannerStartPiece` pick two portraits each at random | seen in banners printed with an emulated Game Boy Printer |
| Four tiles at `$F7:7F60` (`BGTiles_MenuCursor`) | the corner of the frame that marks the chosen sticker or key, and an arrow. The Sticker Book loads the corner (`FE_LoadStickerFrameTile`), Make Flag both (`FE_LoadMenuFrameTiles`) | found in VRAM on both screens |
| `PrinterPacketTemplates` (`$F1:5D0A`) | three empty Game Boy Printer packets: `$88 $33`, the command, no compression, length 0 and the checksum. The commands are `$01` initialise, `$04` with no data (end of the picture) and `$0F` ask for the status | matches the packets the emulated printer received |
| `SoundTestEffects` (`$F1:6FE0`) | the sound test's list: a sound effect and which of the four slots of `wSFXQueue` it goes to (the word at `$00F6` is that variable's address). Bit 0 of the effect means "restart it if it is playing", which the sound test clears | all 72 reachable entries played, each in its slot |
| `BuddiesBeware_Entrances` (`$FE:6958`) and `BuddiesBeware_SpawnOrder` (`$FE:7BD9`) | where a buddy walks in (direction, x, y), and in which order the entrances and the targets are used | seen in play |
| `BarrelOKremlings_KindOdds` (`$FE:6CCE`) | which Kremling pops out: green four times in seven, blue two, red one. They are worth 1, 2 and 5 points (`BarrelOKremlings_KindPoints`, `$FE:47C4`) | 90 Kremlings counted: 57 green, 22 blue, 11 red |
| The 11th fishing sample, which fills bank `$56` | played when a level is reached (`Fishing_CheckNextLevel`) | seen starting at level 2 |

The names once marked tentative have all been checked against the code: `Entrance_BananaHoard` (the doorway at the start of Jungle Hijinxs, which leads to DK's banana hoard once Gang-Plank Galleon is cleared), `Player_Crawl` (formerly `Player_Carry`: low ceilings make the Kong crawl), `Player_RollPause` (formerly `Player_AfterThrow`: a second roll within the cooldown ends in a short stop) and `HUD_PartnerIcon`. Every sprite frame the game uses now has a palette; the 70 frames still drawn gray are all among the unused ones above.
