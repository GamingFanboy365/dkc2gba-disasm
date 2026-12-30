# DKC2 objects and enemies

The things placed in the levels and in their bonus,
warp and cabin rooms, made from the player's GBA ROM by `dkc2/tools/objects_convert.py`.
What the first game has keeps its own handler, art and numbers; enemies and
items only DKC2 has follow the GBA code. The Zinger looks and behaves as in DKC2.

| File | Contents |
|---|---|
| `dkc2/tools/objects_convert.py` | placements, bananas and ropes to `build/gen/objects/` |
| `dkc2/tools/objects_text.py` | the stars and the Kremling's head of the bonus rooms |
| `dkc2/tools/objects_fair.py` | what is placed differently from the GBA game, and why |
| `dkc2/objects_main.asm` (bank $8C) | enemies, crates, chests, throwing |
| `dkc2/objects_world2.asm` (bank $8C) | what World 2 adds |
| `dkc2/objects_krow.asm` (bank $8C) | Krow and his eggs, the end of a boss level |
| `dkc2/objects_kleever.asm` (bank $8C) | Kleever, his fire, the hooks over the lava |
| `dkc2/objects_world3.asm`, `dkc2/objects_kudgel.asm` (bank $E0) | what World 3 adds, and Kudgel |
| `dkc2/objects_cart.asm`, `dkc2/objects_rails.asm` (bank $C0) | the carts; race, gates, targets and the Klanks who throw |
| `dkc2/objects_world4.asm` (banks $C0, $C1) | what World 4 adds: honey, Cat O' 9 Tails; its lists |
| `dkc2/objects_kingzing.asm` (bank $C0) | King Zing, and his chase in Rambi Rumble |
| `dkc2/objects_world5.asm`, `dkc2/wind.asm` (banks $C2, $C3) | what World 5 adds; wind |
| `dkc2/objects_haunted.asm` (bank $C2) | Haunted Hall: Kackle, his clock and its barrels, the gates |
| `dkc2/objects_kreepy.asm` (bank $C2) | Kreepy Krow, his eggs and hooks |
| `dkc2/objects_world6.asm` (bank $C4) | what World 6 adds |
| `dkc2/objects_kerozene.asm`, `_screen.inc` (bank $C5) | Kerozene, his Kleevers and his fire; how he is drawn |
| `dkc2/tools/kerozene_convert.py` | his pictures, as tiles and maps, to banks $1FA-$1FE |
| `dkc2/objects_krool.asm` (bank $C6) | K. Rool, his shots and gases, Donkey Kong on his rope |
| `dkc2/objects_world7.asm` (banks $C7, $C8) | tyres, steered barrels, Screech; the lists of World 7 and the Lost World |
| `dkc2/objects_items.asm` (bank $8D) | items, level target, ways to other rooms, hooks |
| `dkc2/objects_data.asm`, `_bananas`, `_bonus`, `_ropes` (bank $FA) | lists, bananas, bonus rooms, ropes |
| `dkc2/objects_gfx.inc` | every script, frame, palette and hitbox used |
| `dkc2/objects_home.inc` | bank 0: lists from bank $FA, limits, touch dispatch |
| `dkc2/objects_draw.inc` | bank 0: what is not drawn, tiles used twice |

## State

"Seen": played in the emulator. "Untried": made and built, but not tried in the
full-size levels.

| GBA class | Handler | State |
|---|---|---|
| 4-9 ExtraLifeBalloon | DKC1 balloons | stands in its place, seen |
| 10-13 KongLetter | DKC1 letters | stands in its place, seen |
| 14 StarBarrel | DKC1 StarBarrel | seen, and the start from it after a lost life |
| 17, 18 DkBarrel | DKC1 barrels (`ObjInit_Barrel_9`, `_DKBarrel_2`) | 17 lifted, carried and thrown, seen; 18 in place |
| 19 Barrel | DKC1 barrel | lifted and carried, seen |
| 20 Crate | `Init_Crate` | lifted, breaks a wall, seen |
| 42 Cannonball | `Init_Cannonball` | carried and thrown, seen |
| 73 KongCannon | `Dkc2_TouchKongCannon` | takes a cannonball, then the Kong, seen |
| 45 TreasureChest | `Init_Chest` | thrown, opened on a red Zinger, seen; one banana (`Dkc2_ChestBanana`), feather |
| 16 BonusBarrel | `Dkc2_TouchBonusBarrel` | leads there; time over and Kremkoin lead back, seen |
| 30 WarpBarrel, 37 exit | `Dkc2_GoToRoom`, DKC1 ReturnExit | seen in rooms 67, 72 and 77 (way back: 67) |
| 28 RoomWarp28 | `Dkc2_TouchOpenWay` | open to a Kong on the ground or an animal, seen |
| 57, 58 BreakableWall | `Dkc2_TouchWall` | Rambi's supercharge, Enguarde's dash or a thrown thing breaks it, then an open way, seen |
| 34, 35, 38 barrel cannons | DKC1 BarrelCannon | auto and arrow barrels, seen |
| 41 Hook | `Init_Hook` | seen |
| ropes (zones 5, 7) | `Dkc2_Ropes` | both, up, down and sideways, seen |
| 61 AnimalCrate | DKC1 AnimalCrate; `Dkc2_AnimalWaits` for Squitter, Rattly, Squawks | seen, all five |
| 68 InvincibilityBarrel | `Dkc2_TouchInvincibility` | seen, Neeks fall at a touch; taken in Mudhole Marsh, too, at (2974, 113) |
| 85, 86, 87, 88 Kremkoin, BananaCoin, DkCoin, GoldenFeather | `Dkc2_TouchItem` | in the Lost World's bonus rooms the DK coin is what is won; Kremkoin and feather taken, the others in place; a feather found before is gone, out of a chest come bananas |
| 95 LevelTarget | `Dkc2_LevelTarget` | prize and end of the level, seen in room 1 |
| bananas | `Dkc2_Bananas` | seen; hidden ones (15) missing |
| 89-91 Zinger, red Zinger | `Dkc2_Flyer` | hurts, seen; a barrel on the yellow one untried |
| 96, 97 Neek | `Dkc2_Walker` | rolled through, jumped over, hit by a barrel, seen |
| 98 Klobber | `Dkc2_Klobber*` | wakes, pushes, back into the barrel, thrown in it, seen; thorns defeat him |
| 102, 103 Klomp | `Dkc2_Klomp` | rolled through, hit by a thrown partner, seen |
| 104, 105 ClickClack | `Dkc2_TouchClickClack` | walks, falls on its back when stomped, thrown, seen |
| 106, 107 Kruncha | `Dkc2_Kruncha` | a roll does not defeat it, a chest does, seen |
| 112 Klinger | `Dkc2_Klinger*` | seen |
| 114, 115 Flitter | `Dkc2_Flyer` | stomped, seen |
| 122, 123 Flotsam, 125 Lockjaw, 135 Shuri | `Dkc2_Flyer`, `Dkc2_Lockjaw`, `Init_Shuri` | swim and hurt; Enguarde defeats Lockjaw and Shuri when he faces them (DKC1's rule), seen |
| 133 Kaboing | `Dkc2_Kaboing*` | hops, rolled through, seen |
| 15 TntBarrel | DKC1's | lifted, carried and thrown, seen |
| 70, 71 barrel for Dixie or Diddy | `Dkc2_TouchKongBarrel` | takes only the one on it, seen with Diddy; the partner cannot be thrown in |
| 78 BreakableWall | `Dkc2_TouchWall` | untried |
| 93 Zinger in a circle | `Dkc2_ZingerCircle` | seen |
| 99 yellow Klobber | `Dkc2_KlobberSteals` | knocks out ten bananas, seen; they cannot be picked up again |
| 100 black Klobber | `W6_KlobberTakesLife` | knocks out a life, a balloon that can be caught for two seconds; not the last life; seen |
| 26 violet Squawks, 75 where he gives up | `Dkc2_Squawks`, `W5_SquawksTires` | sinks slowly and cannot rise, the way of Parrot Chute Panic, and a Kong again below the marker, seen |
| 74 GhostRope | `W5_GhostRope` | comes, can be climbed, blinks, goes; a whole jump to the side off it; seen |
| 81 WindZone | `dkc2/wind.asm` | pushes a Kong who is in the air to a side, also one shot out of a barrel; leaves show it; seen |
| 141, 142 Kutlass | `W3_Kutlass*` | runs at a Kong, strikes and is stuck with his swords in the ground for a while; 141 is teal; seen |
| 177 HauntedHallGate | `W5_Gate` | two halves, one behind the cart and one in front; slows the cart, then fast on, and Kackle stays behind; seen |
| 181 Kackle | `W5_Kackle*` | hunts the cart; his clock is that of a bonus room (`BONUS_KACKLE`) and only runs while a Kong rides; at 0 he takes one, the other jumps onto the cart and has 15 seconds more; drawn in two halves after all others (`Kackle_Draw`), so that he and not the cart goes short of sprites; seen |
| 182, 183 barrels with plus and minus | `W5_TouchClockBarrel` | add seconds to Kackle's clock, or take some; seen |
| 193-196 the carts of Haunted Hall | world 4's cart | `objects_world4.cart`; when it rolls to the left (room 123) the Kong is at the right of the screen, so that he sees where he goes; uphill he is up to 32 pixels further in; seen |
| 101 Kaboom | `Dkc2_Klobber*`, `Dkc2_KaboomExplodes` | explodes at a touch (which hurts) or a roll (which does not), stomped he can be carried and thrown as a TNT barrel, seen |
| 49-56 DarkCover | - | left out: a dark picture over a hidden place |
| 108, 109 Klampon | `Dkc2_Walker`, `Dkc2_TouchKlampon` | stomped; his jaws hurt a rolling Kong, seen |
| 113 Flitter that flies on | `Dkc2_Flyer` | seen |
| 118, 119 Krockhead | `Dkc2_Krockhead*` | rises for a Kong and carries him; the red one throws him up, seen |
| 127, 129, 131 Puftup | `Dkc2_Puftup*` | still, up and down, up with the water; puffs himself up, seen |
| 139 Mini-Necky | `Dkc2_MiniNecky` (DKC1's sprite) | flies in, hovers, swoops, seen |
| 143, 144 Krook | `Dkc2_Krook*` | throws his hook and catches it, seen |
| 149 Kannon | `Dkc2_Kannon*` | balls and barrels, to a side and up, seen; he does not hop back when he shoots |
| 163, 164 HotAirBalloon, steam | `Dkc2_Balloon`, `Dkc2_Steam` | rises over steam, sinks without, is pushed by the Kong, seen |
| 167 Clapper | `Dkc2_Clapper*` | throws the Kong back and cools the water, seen |
| 23 Rattly, 24 Enguarde, 27 Squitter | `Dkc2_AnimalWaits` | wait without a crate; after a bonus room the Kong is on foot again (a guess), seen |
| 67 AnimalBarrel | `Dkc2_TouchAnimal`, `Dkc2_AnimalOpens` | turns the Kong into its animal, also when he is another one already, seen: Rattly, Squawks, Squitter in Toxic Tower, Enguarde |
| 39 RotatableBarrel | `turning_barrel` in the converter | barrel cannons that turn, by themselves (37) or with LEFT and RIGHT (141), seen |
| 47, 48, 76 BreakableWall | as 57, 58 and 78 | broken with a cannonball or barrel in Windy Well, by Enguarde's dash in Arctic Abyss and Clapper's Cavern, by Rambi's supercharge and by the TNT barrel of the no-Squawks sign in Castle Crush, all seen; Enguarde only swimming into them does nothing |
| 82 WindUpdraft | `dkc2/wind.asm`, `Kong_UpdateFloat` | carries a floating Kong up, seen in 34, 134, 135 |
| 84 BananaBunch | DKC1's bunch | seen |
| 130 Puftup, 136, 138 Shuri | `Init_PuftupSwims`, `Init_Shuri`, `W6_FollowPath` | seen in Arctic Abyss |
| 165 CastleFloor, 166 | `dkc2/castle_floor.asm` | moves the height `wFloorY`; the ground for it is the levels' part |
| 259 DecorFlame, 270 AmbientFlyer | `Init_Torch`, `Init_Moth` | torches and moths, where the cells have a place left, seen |
| 65 NoAnimalSign | `Dkc2_NoAnimalSign` | the animal goes, a prize comes (balloon, bunch), seen for Squitter, Rambi, Squawks |
| 168 message scroll | - | missing |
| 203 Krow, 204 KrowEgg | `Dkc2_Krow*`, `Dkc2_Egg*` | won and lost from start to end, seen |
| 205 Kleever, 206 KleeverFireball, 207 BossHook, 209 KleeverShard | `Dkc2_Kleever*` | won and lost from start to end, seen |
| 208 KleeverPart, embers | `Dkc2_KleeverLava`, `Dkc2_KleeverEmbers` | lava splashes round the hand, spouts when he comes up; seen |
| 197 Kerozene, 198-202 his hands, Kleevers, fire, the statues | `Dkc2_Kerozene*` | won, also without losing a Kong, and lost from start to end, seen; below |
| 80 SteerableBarrel | `W7_SteerBarrel*` | flies where the player wants for some seconds, then shoots; seen in Fiery Furnace |
| 39 in Klobber Karnage | `W7_RideBarrel` | the two that roll on and on without a clock, below |
| 161, 162 RollingTire and what lets them fall | `W7_Tire`, `W7_TireSpawner` | roll to the Kong, bounce, push and squeeze; who falls on one is thrown up; seen in Jungle Jinx |
| 147 Screech, 173 the camera behind his finish | `W7_Screech*`, `W7_RaceBalloon` | the race, won and lost by script, seen; below |
| 211 K. Rool | `KRool_*` | below |
| 260 what glows in Krocodile Kore | `KRool_Beam` | seen |
| 265 AmbientCritter, 269 AmbientFlyer, 271 PathCritter | `Dkc2_Walker`, `Dkc2_Flyer`, `W5_Butterfly` | a spider, small birds and a butterfly that do nothing; the birds 32 lower than on the GBA, or they would pass above the screen; spider and birds seen |
| the glow behind him while he shoots | - | left out: 7 to 17 sprites more in the fullest frames |
| 25 Squawks | `Dkc2_AnimalWaits` | waits without a crate, seen |
| 29 way to another room, for an animal | `Dkc2_TouchOpenWay` | seen |
| 72 plant | a rope of its own (`place_ropes`), its picture is part of the level's | climbed, whole jumps off it, seen |
| 83 Glimmer | `W3_Glimmer*` | swims along and lights the wreck, seen |
| 92 Zinger in part of a circle | `Init_ZingerArc` | seen |
| 111 Spiny | `Dkc2_Walker` | seen |
| 116 Flitter up and down, 117 in a circle | `Dkc2_Flyer`, `Init_FlitterCircle` | stomped, seen |
| 120 Krockhead, 121 KrockheadBarrel | `Dkc2_Krockhead*` | the barrel makes the row rise for a time, seen |
| 124 where a Lockjaw comes | `W3_SpawnSnapjaw` | Snapjaw under Slime Climb's water, seen |
| 128 Puftup | `W3_Puftup*` | waits, swells, throws spines, seen |
| 134 Kaboing | `Dkc2_Kaboing*` | one hop there, one back, seen |
| 137 Shuri | `W3_Shuri*` | waits, spins, darts at the Kong, seen |
| 152 Kloak | `W3_Kloak*` | his way and what he throws, seen |
| 210 Kudgel | `Kudgel_*` | won from start to end, seen; losing untried |
| 174-176 SkullCart | `objects_cart.asm` | boarded, driven, jumped with, seen; below |
| 184, 186 Klanks in carts | `objects_cart.asm`, `objects_rails.asm` | drive; 186 throw barrels at the places 187, seen |
| 185 rivals, 189 start light, 190 plus barrel | `objects_rails.asm` | the race of Rickety Race, seen from start to end |
| 178 gate, 179 tick and cross barrels, 180 light | `objects_rails.asm` | Target Terror, seen: groups 0, 1 and 8 |
| 59, 60, 77 BreakableWall | as 57 | 59 broken by Rambi's supercharge from (1500, 1618) and with a crate (30), 77 with a barrel (27), 60 with a Kannon's ball (31), seen; below |
| 9 ExtraLifeBalloon | DKC1's blue one, three lives | taken in Bramble Scramble, seen |
| 21 ReturnBarrel | DKC1's third way into a level, `Dkc2_Launch` | below, "Ways back"; seen |
| 79 ExitRoomWarp | `Dkc2_TouchOpenWay` | the ends of Target Terror and Rickety Race, seen |
| 94 Zinger that flies on | `Init_ZingerFlying` | seen in Bramble Scramble |
| 110 Spiny that waits first | `W4_SpinyWaits` | seen in Hornet Hole |
| 140 Cat O' 9 Tails | `W4_Cat*` | whirls after the Kong, over edges too, as on the GBA; seen |
| 146 King Zing's chase | `W4_*` in `objects_kingzing.asm` | only in Rambi Rumble; hurts who does not run, seen |
| 212 King Zing | `KingZing_*` | won, without a hit too, and lost, seen; below |
| 256, 257 grubs and drops in the combs | `W4_HoneyFace`, `W4_HoneyLarva` | one to a cell of the engine's grid where it has places left, seen |
| honey (zones 21) | `W4_Honey`, `Kong_OnRope` | below |
| what is left to get in a bonus room | `Dkc2_BonusRoom` | seen |
| stars (room 71) | `objects_bananas.asm` | seen |


Bonus rooms of Worlds 3 and 4, all won. "Won" is with the buttons alone, from the start of the room:

| Won | Not won |
|---|---|
| 96-107; 108 as Squawks, 2 seconds left. In 100 two Zingers hang so high that Squitter needs a web to stand on | |
| 109-119, 169, 170 (these two: the target); 112 and 114 as Squawks between their thorns | |

World 1's: each of the ten (65, 66, 69, 70, 71, 73, 74, 76, 78, 79) was
won with the buttons alone and also left to run out of time. What to do is said by a
picture before the room, as on the GBA (docs/shell.md, "Bonus rooms"); the clock starts
when the room is on the screen.

The clock counts pictures shown (`wVBlanks`, counted in the VBlank interrupt), not
passes of the main loop, so a second is 60 pictures even where the game slows down;
measured in 20 rooms, standing and running about. It stops while the game is paused,
ticks (`SFX_DKC2_TICK`) and blinks below ten seconds. What is to be got is in the
top left corner with the number left beside it: the Kremling's head of DKC1's map
with its mouth open (`KremlingIcon`), or a large star (`StarIcon`). The banana counter moves down for it.

Clock and goal are drawn after `BuildOAM` into the first sprites of all, so the
hardware never drops them. `Dkc2_TrimSprites` keeps that many free (`wOAMReserve`)
and `Dkc2_GetFirstOAM` lets the copy that fills from the front start after them.

| Address | Name | |
|---|---|---|
| `$c34c` | `wVBlanks` | pictures shown, one byte |
| `$c34d` | `wBonusSeconds` | seconds left, BCD |
| `$c34e` | `wBonusGoal` | 0 the Kremkoin, 1 enemies, 2 stars |
| `$c34f` | `wBonusGoalAttr` | palette of the Kremling's head |
| `$c37c` | `wOAMReserve` | bytes of OAM kept free in this frame |

Room 78 was won without Rattly, by jumping on the Flitters. Room 70 runs at 30
frames per second while all five Klingers are on the screen.

On a hanging rope he turns at once and goes hand over hand
(`Kong_OnRope`, `dkc2/kongs_moves.asm`); climbing, jumping off and letting go are
the first game's (`Player_OnRope`, bank $09).

## Ways back

Who comes back from a bonus or warp room is at the entry marker's own place; its parameters 4
and 5 are where the camera begins. Most markers have a class 21 barrel around them, which
holds him and breaks: the first game's third way in (`PLAYER_ENTRY` 3). Six of these barrels
do not let him fall but shoot him to where there is ground (`launches.inc`, `Dkc2_Launch`). The
same list says where he is an animal from there on (16, 25, 31, 47-49); one that walks is shot
too, not steered until it lands. Animal Antics' bramble room (49) begins that way: Squitter
flies over the thorns from (17, 613) to 101, on the GBA to 113. The ways into Slime Climb's bonus
room 105 and the deck 168 lead to such barrels, too (`shot_in` in `objects_convert.py`). For the start
of a level the fifth argument of `level` says so. All 96 ways were begun
once without touching a button: nobody lands in a pit or a wall (in 28 he steps into a cart, which wants to be driven).

Who leaves a bonus room as an animal is one in the level too, as on the GBA (`Player_SaveRiddenAnimal`);
only room 108 gives him back on foot, and out of room 94 he comes as Squawks whatever he was in there. Seen for 78, 82, 100, 127, 135, 167.

## The carts

`objects_cart.asm`. A cart follows the rails (terrain of its own kind, from the GBA's), jumps with its Kong,
and is left at a gate or a barrel. The race of Rickety Race (`wRace`) has the GBA's rivals, start light and plus
barrels. Both levels were driven from the start to the target with the buttons
alone (Target Terror without being hit), at 59 frames per second on average, 42 at the lowest.

Different from the GBA, because less is to be seen ahead: the Klanks throw from 104 pixels, and the second
of them stands at (9020, 127).

Not made: the rival's laugh at random moments, sparks, a star where carts meet, a colour for each
rival. Known: with two carts and a Klank on one line sprites flicker (ten to a line).

## Honey

A Kong sticks to a wall of honey (`Kong_OnRope`) and gets up it by jumping off and steering back. The jump is higher
than on the GBA (`KONG_HONEY_JUMP`), because in the air he goes only $200 sideways and not $290: Hornet Hole's last
one and Rambi Rumble's second would be too far for Diddy. Rambi Rumble was played up to Rambi's barrel by each of
the two alone. The walls are boxes in record 251 of a room (`W4_Honey`). In Parrot Chute
Panic one gets to the third bonus room (30, at 144, 5414) on foot this way: up the left wall from patch to patch, then
across to the patch under the shelf, seen.

## King Zing

Path, order and the table by hits (`gKingZingHpTable`) are the GBA's. The same stretches of his path take 712 and
180 frames, on the GBA 718 and 182. He was beaten from start to end without a single hit, by a search
that only presses buttons.

Different from the GBA, because of the smaller screen: a spine flies at $200 instead of $300, so that it needs
as long from the edge to the middle, and he shoots only while he can be seen: from outside of
the picture some reached the Kong 20 frames after they came into view. 57 frames per second on average, 42 at the lowest.

## Kudgel

Leaps, blows and the barrels are those of the GBA code (`objects_kudgel.asm`). The ground shakes who stands on it when he
comes down. The Kremkoin ends the level as after Krow.

## Krow

Places, speeds, paths and order are those of the GBA code, the paths out of the
ROM (`krow_paths.inc`). Four hits with an egg, thrown or held against him:

1. Hits 1 and 2: he fetches an egg from the nest, lets it fall at one side of
   the screen, waits until it lies still, and sweeps along the deck. An egg on
   the ground hatches after 300 frames; an egg that falls or rolls hurts.
2. Hits 3 and 4: he flies into the mast and then in circles. Every 240 frames an
   egg jumps out of the nest: up to four that fall where the Kong is and through
   the deck, then one that stays to be used. After two of those he sweeps the
   deck once.
3. He falls, his ghost rises, and the Kremkoin comes down. Taking it ends the
   level as beating a boss does in DKC1; if it was taken in an earlier fight, the
   level ends without it.

Different from the GBA, because the nest's top is above the screen: he waits at
the start where he can be seen, the places where he drops the egg are inside the
160 pixels, and eggs out of the nest fall at $200 instead of $400. The screen
does not shake.

## Kleever

The steps are those of `gKleeverPattern`, places, speeds and times the GBA code's.
Six hits with a thrown cannonball:

1. Hits 1-3: a hand of lava holds the sword beside the ground at the left, the
   right and the left again, throws fire and lets a cannonball fall now and then.
   After hits 1 and 2 hooks come down that lead to the other side; he follows,
   and the hooks go once he and the Kong are over.
2. After hit 3 the hand sinks and the sword comes up alone. 15 hooks stay to the
   end. Beside the lava he comes near, draws back and slashes; after each hit he
   whirls after the Kong, who has to cross for the next ball.
3. The sixth hit breaks him. The handle leaps about, the Kremkoin comes down at
   the Kong's side and ends the level as after Krow.

Different from the GBA, because of the smaller screen: he begins when the Kong is
at x 76, where he can be seen; the pieces and the handle fly less far to the
sides. A shot bursts at the height of the ground without looking at the terrain.
Kleever's many sprites cost time: standing at his side the game keeps 60 frames
per second, over the hooks it is mostly 50-58.

## Kerozene

The steps are those of `gKerozenePatterns` (`Kerozene_Pattern`), places, speeds and
times the GBA code's. Eleven hits with a cannonball:

1. He comes up, and his fists shake the wall: who stands on it cannot move for a
   while. Twice he lets go of two Kleevers. The left one comes along the wall with
   one stroke after the other, the right one flies to and fro above, and after the
   Kong when it is the last. Each takes one hit, and only then he can be hit.
2. He sinks, comes up glowing and breathes fire from one side to the other. Two
   hits on his head, two more after his fists have come down, two while they strike
   in between.
3. For the last one he pulls himself up and drops a ball of fire that spreads along
   the wall. The Kremkoin comes down as after Kudgel.

He is wider than the screen, and 40 sprites are not enough for him, so he is part
of the room's picture. The BG map holds all of the room's width; the wall is below
it, and an interrupt at line 75 changes the scroll register, so that he moves up and
down behind the battlements. His head, his fists and the gaps between the
battlements are lists of cells with a tile of their own each; a new picture is
compared with the one that is there and the tiles that differ are sent, at most as
many as the frame has time for. The sky is the GBA's green, darker, so that he stands
out, with two of its clouds, flat and at half their size; they move with him. A cell with
him in it is plain green behind him, as it has one palette. All 512 tiles are taken:
tiles of the wall and his chest that differ least are made one (`merge`). The engine's own drawing is off (`wWaterState` =
`WATER_IS_OTHER`: `Water_Tick` calls `Kerozene_UpdateScreen`).

Different from the GBA, because of the smaller screen and the 40 sprites: his
flames are smaller and two at a time; those of the ball of fire burn 36 frames
instead of 96; a Kleever turns over in 36 frames instead of 32; he pulls himself up
10 lines instead of 24, which would tear his arms off.

Before that K. Rool runs in, says two sentences and runs off
(`objects_kerozene_scene.inc`). A button goes on to the next one, and so do three
seconds. On the GBA the scene comes back until the boss is beaten, here it is shown
once in a game, as in K. Rool Duel. The words come from the player's GBA ROM when the
game is built, the letters from the first game's shops; in VRAM they have the places
of Kerozene's head, which is not to be seen yet, and one of his palettes.
`wKzScene` stops everybody else meanwhile.

As on the GBA the Kong is led to the middle first, for 159 frames without the
player's buttons (`Kerozene_KongWalks` in the place of his routine): where he comes in
a fist would hit him. Who comes alone walks into a barrel with the other Kong, which
is there when K. Rool is gone: beside him the sprites of a line would not do for it.
A cannonball that rolls out of the room flies off, and he drops another
(`Kerozene_FindBall`); before that one missed throw could end the fight for good.

## Kreepy Krow

The steps are those of `gKreepyKrowPhases`. Three hits with a barrel:

1. From both sides in turn come Mini-Neckies, four, then six in the second and third
   nest. All but one are ghosts and hurt nobody; the one that is not leaves a barrel where
   it is beaten. After them he sweeps over the ground there and back, and the barrel breaks.
2. After hits 1 and 2 he flies up to the next nest, hooks come down one by one, and the
   way up goes over hooks and ropes to a barrel that shoots. Meanwhile his eggs fall. Who has been in a nest and falls out of it is lost, both Kongs.
3. After the third hit he is gone and the Kremkoin comes down over the nest, or below it if the Kongs have jumped out.

Different from the GBA, because of the smaller screen: he hovers 16 to 44 pixels lower, stops
at x 50 and 200 instead of 15 and 235, and waits for the Kongs at the side of the nest, not above
it, where who is shot up would fly into him.

## K. Rool

One object and one list of steps per fight (`KRool_Airship`, `KRool_Kore`), the
order, speeds and times those of the GBA's `gKRoolAttacks`. A step is a state and
three numbers. In K. Rool Duel he takes nine hits, in three parts of three; after each
part he lies there while Donkey Kong comes down on his rope.

- After his shots the gun draws in air, and the Kong with it. A cannonball thrown at
  him in that time jams the gun, which is a hit. If it is missed he goes back to
  `NextA`, the beginning of the round.
- Spiked balls hurt until they lie still and lose their spikes. Barrels break and
  leave the ball in them.
- The gases take the Kong's handler away for a time (`KRool_PlayerHeld`): blue
  freezes him until he has pressed 30 buttons, red makes him run every other frame,
  violet changes left and right. His palettes become the gas's and blink back
  shortly before the end.
- In the last round the gun jams four times by itself; only the fourth lets a ball
  fall into the middle.
- Donkey Kong breaks free and strikes him through the wall. The level ends as after
  the other bosses.

Krocodile Kore has one round: 62 shots to jump over or to run under, 11 of
them ice, a barrel with the ball, one hit. Then he flies far away into the lagoon,
comes down in the light at the top of the stairs, and the Kongs cheer.

His pictures are the largest of the game. They are cut to 8 x 16 sprites in four
palettes that always sit in the same slots (`slots` in `sprites_world7.py`), which he
shares with the Kong's hair. When he crosses the room half seen he is drawn in every
other frame, as is the light, in two halves.

To try a later round, put the address of the step before a label (`.ice`, `.red_gas`,
`.violet_gas`, `.last_round`) into `KR_STEP` while he waits.

## Screech

He sits in the thorns until Squawks has him on the left part of the screen; then
traffic lights come down, and at green he flies along his path (zone path 0 of room
40, made into `screech.inc`) at 413/256 pixels a frame, 5362 frames in all. Squawks,
with B held, does 576. Whoever comes to the end first gets the flag. A 2 for the
Kongs costs a life. `wRaceTime` counts frames from the green light on; with fewer than
4800 a balloon comes down at the end where the GBA has a camera for the album.
Squawks steered along the same path without touching anything needs 4080.
Two columns of four Zingers close his way at 566 and 798: between them there is a hole of 3 pixels, so shoot one.
A shot meets the one 20 pixels above or below the height it is shot from, for 40 to 80 pixels.

## Barrels of the Lost World

Fiery Furnace has a ceiling along the whole room that only barrels meet: the GBA takes
it out of the Kong's collisions unless he is in one (`Diddy_Update`, room 45). It is a
table here, a byte per 16 pixels (`steer.inc`), and no ground of the room.

In Klobber Karnage two barrels roll to and fro along 1000 and 2150 pixels over the
thorns, 1 pixel a frame, with no clock. A Zinger in their way hits the Kong in them,
and his partner is in the barrel then; alone he is lost (seen at the same places on the
GBA). So he has to leave for one of the barrels that hang above or below, wait there until
the rolling one has passed the Zinger, and drop back into it. It rolls on while nobody sees
it (`W7_BarrelStays`), as on the GBA.

## Lists

`DKC2_LevelObjects_RoomNNN` holds DKC1's 8-byte records (index, state, x, y,
list). State $a0 takes the initialiser list from bank $FA, $b0 from bank $0E as
in DKC1. State $e0 is not put on the grid: record 255 is the room's ropes, 254
a bonus room's seconds, the number of enemies or stars to get, and what it asks for.

- Bananas: groups of up to eight, one object each, with a bit per banana taken.
- Ropes: one object finds the rope where the player is. Rigging has a rope every
  24 pixels; neighbours with the same ends are one entry.
- Ways: `ways.inc` has the entrance of each bonus and warp room and the place
  the Kongs come back to.
- Lists with `DKC2_OBJ_MORE`: the first word names a list in bank $FA that is applied
  before, then the object's own fields. They are in the bank `wObjMoreBank` ($c47d),
  which is $E5 in worlds 1 to 3. A room whose lists are elsewhere says so in record 253:
  state $e0, and the bank in place of the list's address. The groups of bananas of such
  a room are in that bank too, with a copy of their code (`objects_bananas.inc`).
- From World 4 on each world has a module, `dkc2/tools/objects_world4.py` and so on, which says
  what its rooms are and places the classes the others do not have (head of `objects_convert.py`);
  its own files are `lists_4.inc` and so on.
- Records 251 to 255 of a room (state $e0) are no objects: 251 walls of honey, 252 what moves the Kong in all of it (wind to a
  side, updraughts or the rising floor: the first byte of its list, `WIND_*` in `wind.inc`), the bank of
  its lists, what to win in a bonus room, its ropes. So a room has 250 objects at most.
- Distances and speeds in the code are GBA numbers with `SCALED` after them;
  `scale.inc` has the size of the levels, now 1/1.

## Limits

The engine sorts the objects of a level into cells: 15 for each 128 pixels of
width, or 7 for each 128 x 128 in the rooms with a 64 x 64 map. The converter
stops if there are more; the fullest cells have 6 of 15 and 4 of 7. A room has
at most 250 objects.

There are 32 slots. A placed object only appears while more than
`DKC2_SPARE_SLOTS` (4) are free, and appears later otherwise. Objects go away
64 pixels above the screen instead of 256.

Sending a picture's tiles takes a line of the screen per tile, which is most of
the time a crowded frame needs. A picture that is drawn again in the same frame
(steam jets, Zingers, hooks) uses the tiles already sent (`objects_draw.inc`). Nor
is one sent that this VRAM bank got at the same place of the order two frames ago:
each bank has a list of 24 pictures (`SENT_TILES`, $c6a0 and $c7a0, the ends of
the sprite layers' pages). Whoever writes tiles for sprites to VRAM in another
way while a level goes on calls `Dkc2_ForgetTiles`. Steps of the game in 20
frames, with and without the list: Haunted Hall 19.1 and 17.6 (at worst 14 and 10), two
Kutlass at (5330, 215) in Gusty Glade 18.1 and 12.9, Bramble Blast 19.7 and 19.5.

Frame rate: measured by standing beside the objects of rooms 1-11. Nearly all
places run at 60; the lowest found were 30 for a moment in
Red-Hot Ride near (5180, 200), 30 in room 70 (above), and 54 at a place in room 1. Two Cats O' 9 Tails and a Zinger
in Mudhole Marsh (6064) make 45, two Kloaks and what they throw at the end of Bramble Scramble 34. About a third of such
a frame waits for tiles. Not tried: all Zingers of a room beating their wings in step, so that one picture does for all. Eight Neeks on one deck of
Mainbrace Mayhem made 45: two are left out.

## Fairness on the small screen

The camera and the jumps are the first game's: about 100 pixels are to be seen
in front of the Kong, 57 below his feet. A running jump is 71 pixels high and 88
long; from a hanging rope or hook as high and about 110 long, from a rope to
climb 27 high. `objects_fair.py` lists every change:

- An enemy can be seen for about half a second before it reaches a running Kong.
- No enemy walks where the way on leads down from out of sight.
- The Zinger of room 120, too, that a chest breaks on is 30 pixels lower, and room 121 has 12
  seconds instead of 10.
- What a barrel shoots up goes as high as on the GBA, though the first game's gravity is stronger: it flies on longer first.
- Hooks stand where they do on the GBA; their jumps can be made. A hook catches at up to 54 pixels, but
  not a Kong less than 8 below it (`HOOK_NEAR`), so that he gets from one to a row above.
- In Hornet Hole a hook at (1246, 1722) leads from honey on the ground, where nobody can run up, to honey on a wall.
- In Mudhole Marsh a Zinger hangs 47 pixels further from the edge of the bank at 6128: over it and the mud
  behind it was further than a jump. Five hooks more hang over its widest gaps.
- Haunted Hall's last ride is as short of time as the GBA's: 12 seconds and 22 more from barrels for a way of
  about 40. It was done with both Kongs, with nearly every plus barrel; else Kackle takes one.
- A level target is hit on its plate, 32 pixels left of its pole; how hard counts by the speed of the
  fall in the frame before (`Dkc2_TouchLevelTarget`).
- The Squitter barrel in Toxic Tower has a wide box: the GBA's Squawks gets 5 pixels deeper into the slit
  before it.
- In Windy Well four Zingers beside updraughts hang 16 pixels higher, one at 5041 and three at 1270: a floating
  Kong's box is 25 high here, 16 on the GBA. Below the three one still has to be low at the right moments.
- The floor of Castle Crush crushes a Kong whose head is inside of the ceiling, not one who only touches it.
- A Klobber wakes at 96 pixels instead of 128, and Klinger only slides down
  while he can be seen.
- Klobber Karnage's first pit (648-745) wants a jump out of a roll.
- Jungle Jinx's falling tyres begin no further than 248 pixels from the view's left edge and 56 above it, since an object
  lives no further away: on the GBA they come from up to 1200. They fall as long as the Kong is before them, and he needs
  them to get up the ledges at 5306, 7610 and 7711, which are 77 to 98 pixels high.
  One that falls into a pit whose far edge is higher than itself drops out of the picture (`W7_TireInPit`).
- Jungle Jinx's thorns at 698-790 take a jump from the last 13 pixels before them.
- Screech's Sprint has a hook over the thorns before Squawks's barrel. Its bonus room (158) is Dixie's: 142 pixels from
  one piece of deck to the next, below thorns that a full jump touches. A DK Barrel hangs at its beginning.
- In Fiery Furnace the last barrel that is steered runs out of time 20 pixels before the island, as on the GBA: who
  keeps to the right all the way and only goes up and down between the Zingers comes down on the Flitter at
  the island's edge, and on from there.
- The Zinger in room 73 that the chests break on hangs 30 pixels lower, and room
  71 has 45 seconds instead of 35: these Kongs climb sideways more slowly. For the same
  reason Chain Link Chamber's room 140 has 26 instead of 20.

No longer possible, all beside the way: in Mainbrace Mayhem from the rope at
(224-284, 180) to the ledge at (0-120, 202) without Dixie's spin, and from the
ledge at 264 to the rigging at 394 without a roll-jump or spin.

With more than 40 sprites in a frame the layers of sprites lose some in turn;
`Dkc2_TrimSprites` keeps the Kong from being the one.

## RAM

Counters use DKC1's animal tokens: `wBananaCoins`, `wKremkoins`, `wDkCoins`,
`wGoldenFeathers`. `wInvincible`, `wBonusRoom` and `wBonusLeft` are at $c33a-$c33d,
`wKrowEggs` and `wKrowBeaten` at $c33e-$c33f (`wBonusStars` and `wKackleAdded` are other names for `wKrowEggs`,
`wKleeverHooks` and `wKleeverOver` for these two; `wRaceTime`, `wKongFxTime` and `wKongFx` are others:
the race, and the gas that has the Kong).
Bits in the level's flags (`wBonusesFound`): 4-6 bonus rooms, 8-10 Kremkoins, 12
the hero coin, 13 the Golden Feather. In room 39 Kerozene has his code and variables
in $c480-$c4f6 and WRAM banks 5 and 6 instead of the engine's lists of tiles.

## Trying things out

`make dkc2 OBJECTS_TEST=n` (1-8) puts a small arrangement at the start of the
first level (`dkc2/objects_test.inc`).

## Animal friends

As in DKC1, the Kong becomes the animal, with all five, and is a Kong again after
the no-animal sign; Rambi and Enguarde are DKC1's. The
others are in `dkc2/objects_animals.asm`. Squitter has the place of DKC1's bird
(`PLAYER_ANIMAL` $18), Rattly of its frog ($38), Squawks is new ($48). On the
GBA Squawks carries the Kong; here the Kong turns into Squawks as well.

No button makes him a Kong again, in a crate's animal as little as in a barrel's; only the sign does, and it leaves
its prize. In the first game SELECT did it.

| Button | Squitter | Rattly | Squawks | Rambi |
|---|---|---|---|---|
| B | web that defeats enemies; held: faster | - | egg; held: faster | horn; held: faster |
| A | jump, 57 pixels | jump, 105 pixels, a tap 49 | flap; UP: harder, DOWN: hardly | jump |
| SELECT (R on the GBA) | web to stand on: shoots, then opens it | held for 36 frames, then let go: jumps 186 pixels | - | supercharge |

Supercharge (`Rambi_Charge`): SELECT held for 51 frames, as in Donkey Kong Land 2, he runs on the spot; let go, he storms
ahead at $0380, the GBA's speed, over enemies and also through a jump, until a wall stops him or the other direction
is pressed. Breakable walls (`Dkc2_TouchWall`) give way to this alone, or to something thrown, as on the GBA: chest,
crate, barrel, cannonball and a Kannon's ball, but not Squitter's web or Squawks's egg. In Web Woods a Kannon stands far
to the right of either wall (6819 for the one at 6106, 8453 for 7833): one goes back beside its ball, which flies on as
long as it is near the screen, until it strikes the wall. Played as Squitter, both. His gallop is
a script of the first game that it plays nowhere (`Anim_Unused_3`). Played: the second bonus room of Pirate Panic.

Enguarde's dash (`Enguarde_Charge`): SELECT held for 36 frames without a direction, he draws back; let go, he shoots
ahead at $03f0 for 57 frames, or until a wall or the other direction stops him. The times and the speed are Donkey Kong
Land 2's; on the GBA (`Diddy_StateEnguardeSuperDash`) only a wall ends it. It breaks walls, swimming into them does not
any more. Played: the wall in Lockjaw's Locker. The pictures are the first game's stab and swim, in Donkey Kong Land 2's
order.

UP or DOWN held at the shot bends the way of a web. Three webs are open at
most, each for 300 frames. Rattly defeats what he jumps on, Squitter and
Squawks only with what they shoot. Speeds are the GBA's (`Diddy_StateSquitter*`,
`_StateRattly*`, `_StateSquawks`); Squitter's jump has
its height with DKC1's gravity.

At some star barrels and entrances he is an animal from the start
(`AnimalEntrances`): parameter 7 of the GBA's entry points and parameter 2 of
its star barrels. On the ways back `launches.inc` says it.

An animal that comes down on an enemy jumps again at once (`Dkc2_BounceAnimal`),
Rambi and Rattly also from a red Zinger.

Rattly's jumps are those of Donkey Kong Land 2 (its `JumpControl`, `RattlySuperCrouch` and the bounce just before `05:4ff5`), measured
there frame by frame: he rises at one speed as long as A is held, 13 frames at
most, and an enemy throws him up 101 pixels, or 120 with A held. In a jump he
moves faster than he hops. Played by script: the first bonus room of Rattle
Battle, all nine pillars.
Not made: an egg flies off what it hits on the GBA, here it is gone.
