# Regional differences

What differs between the USA, Europe and Japan ROMs, found by comparing the data archives, the text and the code of all
three. **Data and text** differences are certain: they are in the ROMs. **Code** differences are read from the
disassembly and, apart from Klubba's greeting and the stolen cargo, *not* tried out in play, so treat what they do in the game as an expectation.

In short: Europe and Japan are nearly the same game. The USA version is the odd one out, with older level data, shorter
credits, an older text engine and several small bugs that the other two don't have.

## Which one is the newest?

| | USA | Europe | Japan |
|---|---|---|---|
| released | 15 November 2004 | 25 June 2004 | 1 July 2004 |
| game code | B2DE | B2DP | B2DJ |
| header version | 0 | 0 | 0 |

The USA version came out last but looks oldest inside. There is no build date in any of the ROMs, so this is a conclusion
from what is missing:

* Two texts (865 and 866) are missing in the USA version only. They sit at the very end of the list and have typing mistakes that
  the rest of the script doesn't, as if added late.
* The code fixes below are in Europe and Japan but not in USA.
* USA abbreviates the names in the credits; the others spell them out and add the localisation team.
* DKC3 GBA, made later, has the text code of Europe and Japan.

The likely explanation is that the English-only version was finished first, on its own branch, and then waited for the
Christmas season, while the translated versions were still being worked on and got the late fixes. Against a simple
"older build" speaks that USA also has a few functions of its own (saving racer states, race synchronisation).

Release dates: [Nintendo World Report](https://www.nintendoworldreport.com/news/9410/donkey-kong-country-2-european-release),
[Nintendo UK](https://nintendo.co.uk/Games/Game-Boy-Advance/Donkey-Kong-Country-2-266562.html),
[NinDB](https://nindb.net/gba/donkey-kong-country-2),
[Nintendo Life](https://www.nintendolife.com/games/gba/donkey_kong_country_2).

## Counts

| | USA | Europe | Japan |
|---|---|---|---|
| rooms | 231 | 232 | 232 |
| functions | 5162 | 5166 | 5168 |
| text strings per language | 865 | 867 | 869 |
| palettes | 473 | 473 | 476 |
| sprite banks | 391 | 391 | 394 |
| metatile sets | 101 | 101 | 102 |
| tile sets | 105 | 105 | 108 |
| tile maps | 325 | 325 | 327 |
| object lists | 198 | 198 | 200 |
| actor placement lists | 179 | 179 | 181 |

The extra room is a third `FF Options Menu`. Most of Japan's extra level data belongs to two leftover test rooms, see
[`unused.md`](unused.md#two-test-rooms-in-the-japanese-rom). Two of its extra tile sets are fonts.

## Levels (USA → Europe and Japan)

Coordinates are pixels from the top left corner of the room.

| Level | Change |
|---|---|
| Bramble Scramble, Diddy's Dash | three more groups of bonus stars: (772,940) only with the animal, (770,1326) and (1814,128). Star spawners have an extra "animal needed" field for that. |
| Bramble Scramble | two banana coins moved from (876,1083) and (900,1083) to (875,1136) and (899,1136); outline of the brambles redrawn in places |
| Pirate Panic | the walls between a slope and the next deck redrawn at x 4624 to 4988 |
| Web Woods, bonus 2 | entrance 4 px further left; Kremkoin moved by 2 px |
| Windy Well, bonus 2 | Squawks from (106,212) to (97,217); ceiling and camera line 28 px higher |
| Klobber Karnage | two zones moved and narrowed: (3664,384) to (3666,372), (5348,384) to (5192,380) |
| Arctic Abyss | one more zone, (310,374) to (506,522) |
| Squawks's Shaft | three zones resized |
| Web Woods, Ghostly Grove, Mudhole Marsh, Red-Hot Ride | camera lines redrawn or merged: 4 to 2 in Ghostly Grove and Red-Hot Ride, 8 to 3 in Mudhole Marsh |
| Hornet Hole, King Zing Sting | one zone 4 px higher; left wall moved 2 px |
| Krocodile Kore | Europe only: one more piece of terrain at the top |

## Pictures

* **Title screen and logos**: a different picture in each region; the Japanese logo is *Super Donkey Kong 2*.
* **Scrapbook photos**: USA has the names painted into the photos, Europe and Japan don't.
* **Diddy's Dash level pictures**: USA stores several of them twice, normal and darkened, where the others keep one of
  each. Sprite banks from 193 on are therefore numbered 14 lower in Europe.
* `PAUSED`, `PRESS START` and place names are sprites, so each language has its own.
* The bar in the options menu is wider in Europe and Japan. Funky's room sign differs slightly.

## Text

* **USA and Europe share one English script.** Only three things differ: the level lists 405 to 410 mark repeated names
  with A and B in Europe, some long speeches (381 to 383, 730) have other page breaks, and USA lacks two strings:
  * 865, Cranky's speech for finding every Hero Coin while K. Rool is still undefeated
  * 866, "Communication error! Incompatible version."
* **865 looks rushed in several languages**: "finshed" in English; two plain `!` for `¡` and a missing accent in Spanish.
* **Japan has its own script** in kana only, with other jokes and some clearer hints, and two extra strings (18 and
  144), which push its numbers ahead of the European ones.
* The language menu shows only the name of the language in use. Mistakes in the other lines of string 156 (the French list
  swaps Spanish and Italian) can't be seen in the game.

How the translations differ from each other fills a folder of its own: [`learn/`](../learn/README.md).
`tools/parallel_text.py` puts all six next to each other.

## Credits

USA shortens first names to initials; Europe and Japan spell them out. Instead of a single localisation credit (E.
Ellis), they list a European team: coordination Andy Fey, German Daniel Schäfers, French Estelle Ellis and Sébastien Lizon,
Spanish Miguel López Genicio, Italian Massimo Maietti. The lists for management, Japanese translation and special thanks
differ in a few names too. Europe and Japan have the same credits.

## Code: fixed in Europe and Japan, not in USA

From the disassembly. Only the first row was tried out in an emulator.

| Where | What the later code does |
|---|---|
| `KlubbaRoom_Update` | USA tests a flag the wrong way round, so Klubba's introduction (string 783) never plays. Seen in the emulator on a new save in USA and Europe; `make fixed` repairs it |
| partner's return, `PlayerKong_HandleContacts` | don't act while the Kong is being knocked away |
| `StateKnockedAway` | drops what the Kong is holding first |
| tagging in, taking over | wait while actors are frozen |
| `StateBlasted` | an extra way to recover in Glimmer's Galleon |
| `SkullCartB_Update` | one more off-screen test |
| `BossLevel_Update` | the clock stops during freezes and can't pass 59:59 |
| Expresso's races | `RaceMenu_MapTrackIndex`: the seventh track opens with the Lost World as it should; race positions are calculated differently |
| Funky's Flights | dropped cargo is meant to come back where it was (see below), bombs are capped, the timer can't fall below 0 |
| Video Game Heroes | the table is sorted |
| Intro | skipping it stops the sounds |
| Text engine | rewritten around `TextBox_NextPage` |

Also different:

* **Link cable**: the names of the linked games are `DKC2_DD`, `DKC2_ER` and `DKC2_FF` in USA, with a `J` added in Japan, so the
  two shouldn't link up. Europe doesn't contain names of this kind; it has a version check with a message for the player
  (`LinkLobby_CompareVersions`).
* **Only in USA**: `Racer_SaveState` and `Racer_LoadState`, the `RaceSync_*` functions, `Race_SetAllInputModes`, `Expresso_ApplyDrag`.
* **Object layouts**: Expresso's race data and the cargo in Funky's Flights are 8 bytes longer in Europe and Japan, and
  Europe has longer menus. The offsets are in [`symbols/structs.txt`](../symbols/structs.txt) under `shift`.
* **A slip that only Europe and Japan have**: when cargo in Funky's Flights is lost, `FlightsCargo_StartRespawn` should remember where it was,
  but it stores x and then y in the same field (`respawnX`), so `respawnY` is never set. If a Flitter is hit just after it stole the
  cargo, `FlightsCargo_Drop` uses both and the cargo jumps to the top of the room. Seen in the emulator in both versions;
  `make fixed` repairs it.
* **Japan**: its own kana drawing and name-entry keyboard.

The bugs repaired by `make fixed` ([`fixes.md`](fixes.md)) are in all three versions, except Klubba's missing introduction (USA)
and the stolen cargo (Europe and Japan).
