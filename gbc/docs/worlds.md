# Worlds 4 to 7 and the Lost World: who has what

All worlds are open on the map (`OPEN` in `shell_open.py`). This was the plan for the worlds from 4 on, so that several people could work side by side.

World 4: every level was played with the buttons only to its target, most of them in several runs that overlap; every
bonus room was won; places, ways and shops of its map were tried one by one.

World 5: every level was played with the buttons only to its target, three of them in several runs; every bonus room was
won, and its map was tried as that of World 4.

World 6: every level was played with the buttons only from the start to the target with both Kongs unhurt, all but Toxic Tower
in one piece; Castle Crush with Rambi from his barrel to the wall at 6202. Kerozene was beaten without a hit, in two runs.
The bonus rooms were won; in 132 and 141, where there are no enemies, and through the wall at 3732 of Castle Crush
the player could not be hurt during the trial. The ways were searched with saved states as those below.
Every place, way and shop of its map was tried, the order in which its levels open (as in the GBA's own list: Castle Crush
comes before Windy Well), the way in after Kreepy Krow and out to World 7 after Kerozene.

World 7 and the Lost World: every level and both fights with K. Rool were played with the buttons only from the start to
the target, in runs that begin where the one before ended; the bonus rooms were won. The ways were searched with saved states, so this
shows that there is a way, not how hard it is; no level was played in one piece. No way was found for Diddy alone through
bonus room 158, where a DK Barrel hangs at the start. Tried on their maps: every place and way, the
way in through Klubba's kiosks in Worlds 2, 3 and 4 with enough Kremkoins and with too few, and out again; both endings.

## Level numbers

The first game has numbers up to `$29`. DKC2 has 47 levels and bosses, which is every number from `$01` to `$2F`.
The places on the maps that are no levels start at `$30` (`WorldMapLocations`), and `$0B` is no mine cart level here.

| World | Number, level, GBA room (bonus rooms) |
|---|---|
| 4 Krazy Kremland (map 59) | `$02` Hornet Hole 20 (109-111), `$0F` Target Terror 21 (112, 113; end 169), `$11` Bramble Scramble 22 (114), `$12` Rickety Race 23 (115; end 170), `$14` Mudhole Marsh 24 (116, 117), `$16` Rambi Rumble 25 (118, 119; change 166), `$26` King Zing Sting 26 |
| 5 Gloomy Gulch (map 60) | `$17` Ghostly Grove 27 (120, 121), `$18` Haunted Hall 28 (122-124; exit 172), `$19` Gusty Glade 29 (125, 126), `$1A` Parrot Chute Panic 30 (127, 128; short cut 129), `$1B` Web Woods 31 (130, 131; change 173), `$27` Kreepy Krow 32 |
| 6 K. Rool's Keep (map 61) | `$1C` Arctic Abyss 33 (132, 133), `$1D` Windy Well 34 (134, 135), `$1E` Castle Crush 35 (136, 137), `$1F` Clapper's Cavern 36 (138, 139), `$20` Chain Link Chamber 37 (140, 141), `$22` Toxic Tower 38 (157), `$28` Stronghold Showdown 39 |
| 7 The Flying Krock (map 62) | `$2A` Screech's Sprint 40 (158), `$29` K. Rool Duel 41 |
| Lost World (map 63) | `$2B` Jungle Jinx 42 (159), `$2C` Black Ice Battle 43 (160), `$2D` Klobber Karnage 44 (161), `$2E` Fiery Furnace 45 (162), `$2F` Animal Antics 46-50 (163), `$0B` Krocodile Kore 146 |

The order of a level's bonus rooms is that of `gBonusRooms` in the GBA ROM; check it there.

## Banks below `$100`

| Banks | For |
|---|---|
| `$B0`-`$BA` | sprites (`DATA_BANKS` in `sprites_convert.py` has them; the edition without DKL2's ROM needs them) |
| `$BB`-`$BE`, `$DA`, `$DB`, `$DD`, `$FD` | rooms (`RUNS` in `levels_convert.py`) |
| `$BF` | headers of the frames that bank `$20` has no room for |
| `$C0`, `$C1` | code and lists of world 4 |
| `$C2`, `$C3` | world 5 |
| `$C4`, `$C5` | world 6 |
| `$C6`, `$C7`, `$C8` | world 7 and the Lost World |
| `$C9`, `$CA`, `$EC` | maps, shops, texts |
| `$CB` | in reserve |
| `$DC`, `$DE`, `$DF` | lists of objects of world 4, world 7, the Lost World |
| `$1FA`-`$1FE` | pictures of Kerozene |

Rooms (tiles, blocks, terrain, maps) also have `$100`-`$1F9` and what is named in `levels.md`, "ROM".

## Files

What belongs to one world stands in files of its own: `dkc2/objects_world4.asm`, `dkc2/tools/objects_world4.py`,
`dkc2/tools/sprites_world4.py` and so on. The common files only get the line that takes them in, or what more than one
world needs.

## Actor classes that have no handler yet

Each is made once, by the world named here; the others use it.

| Made with | Classes |
|---|---|
| world 4 | the cart on rails (174-176, 184-187, 190) so that world 5 can use it, 178-180, 189; 9 ExtraLifeBalloon, 59, 60, 77 BreakableWall, 67 AnimalBarrel for all animals, 79 ExitRoomWarp, 94 Zinger, 110 Spiny, 140 Cat O' 9 Tails, 146, 212 King Zing, 256, 257 honey |
| world 5 | the haunted cart (177, 181-183, 191, 193-196), 26 Squawks, 52, 53 DarkCover, 74 GhostRope, 75, 81 WindZone with the push on the Kong, 101 Kaboom, 141 Kutlass, 213 Kreepy Krow, 265, 269, 271 small animals |
| world 6 | 47, 48, 76 BreakableWall, 51, 55 DarkCover, 82 WindUpdraft, 84 BananaBunch, 100 Klobber, 106 Kruncha, 130 Puftup, 136, 138 Shuri, 165, 166 CastleFloor, 197 Kerozene, 202, 259, 270 |
| world 7, Lost World | 80 SteerableBarrel, 147, 173 Screech, 161, 162 RollingTire, 211 K. Rool, 260 |

## Object palettes

Numbers in bank `$80` for new palettes (`PALETTES` in `sprites_table.py`); the first game's that are still in use must stay,
also `$33`, `$34` (shopkeepers) and `$37`. Look for `ld a, $xx` before `AllocObjPalette` before you take one.

| World | Numbers |
|---|---|
| 4 | `$24`, `$25`, `$26`, `$27` |
| 5 | `$35`, `$36`, `$38`, `$3A` |
| 6 | `$29`, `$2B`, `$2D` |
| 7, Lost World | `$2A`, `$20`, `$21`, `$3F` |

`$2F` is the face of Krow (`KROWHEAD`, his second palette).
`$1D` is Krook's coat and hooks (`KROOK`); a Krook also needs `GREEN` for his skin (`Dkc2_LoadGreenSkin`), as a Kutlass does, so he
takes two of the four.

RAM for new objects: `$C47C` wSecondPalette, `$C47D` wObjMoreBank (world 6), `$C47E` wWindSlot (world 5); `$C0D0`-`$C0DF` levels.

Only four can be loaded at once besides the four fixed ones: Zinger and red Zinger have one each.
