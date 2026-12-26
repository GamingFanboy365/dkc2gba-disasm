# How the fixes work

The technical side of `make fixed` and `patches/`. Addresses are for the USA version unless a version is named; `make fixed` prints them for each
version. What was found and how it was checked is in [`notes.md`](notes.md#in-game-bugs-found), the start-up changes are in
[`hardware.md`](hardware.md), and the code itself is in [`fixes/`](../fixes).

## How a fix gets into the ROM

The ROM has no free space, and moving code would change every address after it. So each fix replaces instructions in
place, with exactly as many bytes. `tools/apply_fixes.py` reads `fixes/*.s`, checks that the original bytes are there,
assembles the new Thumb code and writes it over them. A fix that needs more room puts its code into a function that nothing
in the ROM refers to, and the place to be fixed calls it:

| Unused function | Now holds |
|---|---|
| `Vec3_RotateEuler` `0x08004248` | start-up reset and cartridge test |
| `Room_CountPlacedEnemies` `0x08045E6C` | contact type of Kerozene's flames |
| `Diddy_StateDieFallBack` `0x080695A8` | the ground for Cranky |
| `Player_IsInUpdraftDup` `0x08081CA4` | "is a swap going on?" |
| `Grid_CellAt` `0x08015FCC` | the lowest place for the camera |
| `Room_IsPastSavedCheckpoint` `0x08027698` | "does the lead move as if alone?" |
| `Room_IsBeforeFurthestLevel` `0x0802765C` | the partner's speed behind an animal |
| `Heap_GetFreeTotalIwram` `0x08003D70` | picking up a boss's Kremkoin again |
| `Credits_DrawLine` `0x080BF3FC` | Funky's new greeting in a later world |
| `Effect_SpawnSplinters` `0x0804BA6C` | "which page comes next?" for the Gyrocopter texts |
| `WindowFx_BuildLines` `0x080CD1AC` | the new texts. Europe has five languages and also uses `DialogBox_CreateNoFrame`, `FlightsScoreFly_Init`, `Terrain_FindSegmentRight`, `BgLayer_Copy`, `AllocLargest` and `PathFollower_StepToNext` |

`tools/make_ips.py` then compares original and fixed ROM and writes only the bytes that differ.

## Boss rematches without Swanky

### How the original works

A boss level is a small state machine. `gLevelState` `0x0300024C` points to its data; +0x70 is the phase and +0x74 the phase
of the frame before, so that `BossLevel_Update` `0x0802B028` can run the set-up of a phase once.

| Phase | Handler | What happens |
|---|---|---|
| 0 | `BossLevel_StartFight` | normal fight |
| 1 | `BossLevel_StartFight` + `TimerDisplay_Draw` | rematch with the timer |
| 2 | `BossLevel_UpdateVictory` `0x0802B694` | Swanky's offer: pay 10 banana coins or leave |
| 3 | `BossLevel_UpdateKRoolEntry` `0x0802C0CC` | K. Rool's scene before Kerozene |
| 4 | `BossLevel_UpdateDialog` `0x0802BCD4` | Swanky's result: time, record, balloons |
| 5 | in `BossLevel_Update` | wait until the Kremkoin is collected |
| 6 | `BossLevel_UpdateIntro` `0x0802B270` | Cranky walks in and talks, then the level ends |

Everything about the rematch depends on one question, `Room_IsLevelCleared2` `0x0802AF74`: is the status of this level 2 or 3
(cleared by Diddy or Dixie) instead of 1? It has three callers:

* `BossLevel_Init` `0x0802AF8C`: if cleared, start in phase 2 (Swanky) instead of 0 or 3.
* `BossLevel_SetDefeated` `0x0802AF0C`: if cleared, go to phase 4 (Swanky) instead of 5 (or 6 in Krocodile Kore).
* `KRool_StateKnockedOut` `0x08093EF0`: if cleared, end in Swanky's result instead of the ending.

Phase 4 leads back to phase 2, and leaving there returns to the map of the same world. The way out of a world is
elsewhere: when the map opens, `WorldMap_CheckNewlyCleared` `0x08021D60` looks at the level just left. Only if its status
was still 1 *and* it is a boss does it set +0x207 of the map data and the next world in +0x208, which starts the walk
over the main map.

The FREEDOM cheat gives every level the status "cleared". From then on no boss win can ever pass that test, and beating the
boss no longer leads out of a world. What is left is the Gyrocopter: `SaveGame_ResetSlotState` `0x080208A0` sets flag 0xA9
together with the cheat, so it is in the START menu from the beginning, but only on the second page (R), and nothing in
the game tells the player.

### What was changed

1. **`Room_IsLevelCleared2` always answers no** (`movs r0, #0` / `bx lr`). All three callers take the way of a first win.
   Phases 1, 2 and 4 can no longer be reached, so the fee, the timer, the record and the balloons are gone with one
   change. Swanky's code and texts are still in the ROM, unused.
2. **`WorldMap_CheckNewlyCleared` +0x66: every boss win leads to the main map.** The order of the tests was changed: first
   `Room_IsBossRoom`, and only for other levels the old test for status 1. The saved status is still updated as before.
3. **The Kremkoin comes back.** Two places removed it once it was in the save file. `Kremkoin_Init` `0x08051A80` now gives
   the Kremkoin of a boss room animation 4, the look with the tick that bonus rooms use for a collected one, and
   `Kremkoin_StateHidden` `0x08051B44` lets it appear with `Kremkoin_StateIdle` when it has that animation.
   `KRool_StateKnockedOut` +0x1C2 no longer deletes it.
4. **Phase 5 waits for the pick-up.** `BossLevel_Update` +0xF8 went on to Cranky as soon as the Kremkoin was in the save file,
   which in a rematch is at once. Now only `HudKremkoin_IsFlyingId` counts: the Kremkoin flying to the counter after
   the Kongs touched it.
5. **A Kremkoin the player already has only makes its sound.** `Kremkoin_StateIdle` `0x08051BD0` hands every Kremkoin to
   `HudKremkoin_Collect`, which lets it fly to the counter and sets its bit in the save file. For one with the tick the total
   could not go up, since the bit was already set, but it looked as if it counted again. Bonus rooms leave out the counter for
   those (`Kremkoin_StateWaitChallenge`), and the new function in `Heap_GetFreeTotalIwram` does the same here. As the flight was
   also the signal of point 4, it moves on to phase 6 itself, but only from phase 5: K. Rool's Kremkoin is put on the
   player during his knock-out, when the level is still in phase 0 and the ending follows.

From there on it is the original code: phase 6, Cranky, and the map. Krocodile Kore has no Kremkoin; the original already
goes straight to phase 6 there.

The best rematch times in the save file (`gGameState` +0xC4) stay as they are. Only Swanky's screens read them.

## The Gyrocopter after Krow

### How the original works

`PauseMenu_Draw` `0x080C47C8` lists "Gyrocopter" on the second page of the map's START menu if one of two game flags is set:

| Flag | Set by |
|---|---|
| 0xA2 | finishing Aerial Loop, Funky's first mission |
| 0xA9 | Funky's greeting in a later world without Aerial Loop (string 657), or the FREEDOM cheat |

### What was changed

1. **The menu asks for the second world.** `PauseMenu_Draw` +0x536 calls `WorldTable_IsAreaUnlocked(1)` `0x080279A8` instead, which is
   true once Krow is beaten. FREEDOM marks him as beaten, so the copter is there from the start with it, as before. Nothing
   new is saved, and old save files work. One that has finished Aerial Loop but not beaten Krow has to beat him first.
2. **Cranky tells of it after Krow**, in three new pages after his old three. As with the other bosses he says it
   after every win.
3. **Funky no longer makes it a reward.** His first greeting (648) ends in an offer of work instead of a loan to proven pilots,
   and his praise after Aerial Loop (662) leaves out the two pages that hand over the copter. His greeting in a later world
   (657) is new: it still sends the player to the training mission first.

Everything about the missions is unchanged: the briefings, the Hero Coins, and the rule that Aerial Loop comes before the
missions of later worlds (681).

### New pages in old texts

The texts are in packed groups, and longer ones would not fit back. The new ones are plain text in the ROM. A text box
(`TextBox_CreateFromId` `0x0800D118`) keeps a pointer to the rest of its text at +0x28. It is now 4 bytes larger, and remembers the text id
(+0x34) and the number of pages shown (+0x36). Whenever a page is complete, the new function in `Effect_SpawnSplinters` looks at both and
moves the pointer: for 68 and 648 to the new text after page 3, for 662 past two pages after page 1. The Japanese
ids are 69, 650, 664 and 659. The French, German, Italian, Spanish and Japanese lines were written for this patch and not
checked by native speakers.

## Swapping into water

A swap sets `gActorFreeze` and clears it in its last frame. `PlayerKong_UpdateDixie` and `PlayerKong_UpdateDiddy` (+0x22) force
the swimming state on a Kong below the surface, unless `Player_IsSwitchingSwim` says that a swap under water is going on. A
swap that starts on land has its own states, known to `Player_IsSwappingKongs`, which nobody asked here. The lead dips below
the surface on the way to the partner, is torn out of the swap, and the freeze stays. The new function answers yes for both.

## Kudgel's last hit in mid-air

`Kudgel_StateLeapOffscreen` handles his defeat. His floor collision is the flag at +0x6C, set while he hops or drops, and
the last hit skips the states that clear it, so his final fall ended on the floor instead of below the arena. The fix clears
+0x6C there.

## Kerozene's flames

Flames hurt through the contact type at +0x24 of the actor (0x63). The new function sets it to 0 once the hit counter of
`KerozeneHead` (+0x2C of its data) has reached 11. `KerozeneFlame_Init` calls it for new flames, `KerozeneFlame_Update` in every
frame for those already there.

## Cranky in the air

`BossLevel_UpdateIntro` +0x1B0 asked `Terrain_GetGroundY` for the ground just off screen. That function returns the height it was
given when it finds nothing. The new function uses `Terrain_FindGroundBelow`, which returns -1 in that case, and then asks for
the ground below the player instead.

## Diddy's Dash

* `EnterLevel`: the test for WELLARD and ROCKARD, which brings the second Kong along, now comes after a test for game mode 2.
* `PlayerKong_EnterAnimalBarrel` +0x10A: calls `PlayerKong_DropHeldObject`, where the original only turned the held object round.

## The camera below the level

`Camera_Update` `0x080004A4` works out where the top left corner of the screen should go and hands the way there, from the point of
the frame before (`gCamera` +0x20/+0x24), to `Camera_ApplyZones` `0x08000B50`. That function follows the way of each of the four
corners of the screen. A corner that crosses a camera line from its inner side is pushed back out along the line's normal, and
the pushes of the corners are combined into one.

Lines beside a gap are slanted, so their push also has a vertical part, which grows with the distance behind the line. A walking
Kong moves the point a few pixels per frame. When the partner takes over after a hit, it can jump by 130 pixels or more. Then
the push is large enough to move the point from y = 218 to 256 or lower, past the lines of the floor and below the last
row of the level. From there every way up crosses the floor lines from the outside, which does not count.

The call now goes through a small function in the place of `Grid_CellAt`. If the result is lower than the level's height minus the
160 lines of the screen, it puts back the height of the frame before. The sideways part of the result stays. In a simulation of this code
with 590,000 random jumps, the alternatives (two passes, or many small steps) also changed the camera in many ordinary cases.

## Joining a thrown partner

`Dixie_StateFlyToPartner` `0x0806517C` and `Diddy_StateFlyToPartner` `0x080737A8` move the lead to the partner with collision switched off (+0x6C).
On arrival (+0x142) they copy the partner's position. But collision is not checked at a position, only on the way between two:
`Mover_Move` goes from the last place, kept in the mover (+0x74), to the new one, and a line stops only what crosses it
from the front. That last place was still the final step of the flight, which can lie inside a wall. The next move then begins
behind the wall's line and is free. The fix copies the partner's position into the mover as well.

## Barrels off the screen

`Partner_HandleContacts` `0x080780FC` first checks whether a thrown partner has left the screen and notes that it has to return to the
lead. It still goes through the list of touched objects. For a barrel (+0x24C) it plays the sound and stores the barrel as the
place to join (partner data +0x208). At the end the return wins. The fix skips the barrel when the return is already noted.

## Animal Barrels that stop working

`PlayerKong_HandleContacts` `0x080538E8` goes through everything the lead touches. An Animal Barrel gets message 4 (+0x28) and the lead goes
to `..._StateToAnimal`. If an enemy is touched in the same frame, the lead's state is then changed again, to the one for being hit. The
barrel runs later in the frame. `AnimalBarrel_HandleMessage` `0x08043860` sees the message, clears its contact flags
(0xC00 at +0x0C) and goes to `AnimalBarrel_StateEntered`. Only `..._StateToAnimal` ever removes the barrel, and nobody is in it.

The fix asks `Player_IsInBarrel` before the message is accepted. The test for "no message" was not needed next to the one for
message 4, which made room for the call.

## A partner who will not get off

A Kong thrown sideways with no ground to land on flies back in `DixiePartner_StateReturnToLead` `0x0807B248` (`DiddyPartner_...`
`0x0807F380`) and goes to `..._StateCarried`. After a throw upwards the lead is put into its team-up state at that point as well. After
a throw sideways it is not, because the lead normally still is in one. Over water it is not: `PlayerKong_UpdateDixie/Diddy` made
it swim, and from there `..._StateSwimExit` leads to the ordinary jump. `..._StateCarried` lets go only if the lead is swimming
in that very frame.

The fix replaces that question (+0x0A) with a wider one: is the lead in any state from `..._StateSwim` to `..._StateCrouch`? These are
the ordinary ones on foot and in the water, in one piece in the ROM, with the team-up states elsewhere. Then the
partner gets off the way it does in water and follows. 100 runs with team-ups and throws on land came out the same in both ROMs.

## Getting on a fast animal

`..._StateBlasted` slows a Kong down when it lands on the ground, to 400 (1.6 pixels per frame). Coming down on an animal skips this, so
the animal slides on at up to 1,792 (7 pixels per frame) and loses 8 per frame. The partner comes after it in
`DixiePartner_StateCatchUp` `0x080788C8` (`DiddyPartner_...`) at 1,280 along the longer axis, so the gap grows until the animal
is slower than that.

The function is used for every other way of catching up as well, so its own numbers stay. Near the end (+0x110) it calls
`Player_FaceMoveDirection`; the fix goes through a new function there that first multiplies both speeds by 13/8 (2,080 along the longer
axis) if `Player_IsRidingAnimal`. The animal moves as before.

## Bonus Barrels in Diddy's Dash

`BonusBarrel_Init` `0x0804BDE4` now ends with the check that `KongCannon_Init` has: in game mode 2 it calls `Actor_Destroy` on itself. The original
code reads the same pointer again for each field and builds each constant anew. Written without that, it leaves just enough
room for the check, so nothing had to move.

## Klubba's introduction (USA only)

`KlubbaRoom_Update` `0x0801C254` picks the first text box when the Kongs arrive. Game flag 8 (bit 0 of `0x0300067F`) stands for
"has met Klubba":

| | USA | Europe, Japan |
|---|---|---|
| flag 8 not set | random greeting | set flag 8, show string 783 (the introduction) |
| flag 8 set | set flag 8, show string 783 | random greeting |

`KlubbaRoom_Update` is the only code that sets the flag with a constant number, and in the USA version it only does so when the flag is set already. It
stays 0 for good and the introduction can't come up. The fix changes one instruction at `0x0801C360`, `beq` to `bne`, which is one byte
in the ROM (`08 D0` to `08 D1`) and what the other versions have. The site is marked `(us)`, so the Europe and Japan
patches don't change.

The introduction should also come up once in an existing USA save, on the next visit, because the flag was never set there.

## Stolen cargo in Funky's Flights (Europe and Japan only)

A Flitter that touches free cargo carries it off: `FlightsCargo_HandleContacts` calls `FlightsFlitter_TakeCargo` and
`FlightsCargo_StartRespawn`. For about a second it then flies back to its path. If it is hit in that time,
`FlightsFlitter_HandleMessage` calls `FlightsCargo_Drop(cargo, 1)`. In the USA version the 1 means nothing and the cargo falls
from where the Flitter is. Europe and Japan put it back where it was taken, with two new fields, but the code
that fills them has a slip:

```
FlightsCargo_StartRespawn:
	ldr r4, [r0]        @ Actor.x
	str r4, [r5, #0x10] @ respawnX
	ldr r4, [r0, #4]    @ Actor.y
	str r4, [r5, #0x10] @ respawnX again, should be #0x14
```

respawnY stays 0, so the cargo goes to (y, 0). The fix stores the second value at +0x14, which changes one halfword
(`2C 61` to `6C 61`) at `0x080A1722` (Europe) and `0x080A1E06` (Japan). The site is marked `(eu jp)`, so the USA patch doesn't change.
