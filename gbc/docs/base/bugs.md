# Bugs in the original game

Mistakes found while reading the code, each then tested in an emulator. The normal build keeps all of them, because it reproduces the retail ROM byte for byte; `make bugfix` builds a copy with all eight [fixed](#fixing-them). The Japanese version has all of them but the fishing timer. The kiosk demo has all but the fishing timer and the dropped points, and the same tests gave the same results in all three. The measurements below are from the retail ROM; the [last section](#the-other-two-versions) says how the other two were tested.

| Bug | Where | What a player sees |
|---|---|---|
| Barrel cannons halve a speed wrongly | `BarrelCannon_Fire` | four cannons shoot a little too steeply or too flat |
| The fishing timer reads the wrong entry | `Fishing_CheckNextLevel` | in Funky's Fishing, the time bar all but stops at level 9, the last |
| Klaptraps speed up unevenly | `StompBonus_Klaptrap_Stomped` | in the stomping bonus game, a Klaptrap sent left gains twice as much speed |
| A printer error goes unreported | `FE_MakeFlag_PrintNextStrip` | no message if the last strip of a flag without a border fails |
| The letter ring does not turn back | `SpellBonus_Letter_Touch` | in the spelling bonus game, nothing turns when a wrong letter is touched |
| Points still waiting are dropped | `Cranky_TallyBonus` | in a linked Crosshair Cranky game, a player can lose points at the very end |
| Opened walls are noted under the wrong number | `BreakableWall`, `Entrance` and their touch handlers | nothing |
| A line break crashes a text routine | `FE_DrawTextOnMap` | nothing, because the game never calls it |

## Barrel cannons halve a speed wrongly

A cannon can point in 16 directions. For the eight that lie between the straight and the diagonal ones, `BarrelCannon_Fire` gives one axis the full launch speed and the other half of it. The speed is a 16-bit number, and halving it takes `sra d` and then `rr e`. The code has `rl e`, which shifts the low byte the wrong way and so doubles it. A speed with a low byte of zero and an even high byte still comes out right; others don't.

Few cannons are affected. When the player fires a turning or swinging cannon, `BarrelCannon_SnapAngle` rounds its direction to one of eight, and those never need the halving. That leaves the cannons that fire in a fixed direction. Seven of them point in between, and for three of those the speed is `$0600`, which halves correctly. The other four, fired in the emulator:

| Cannon | Launch speed | Vertical speed in the game | Correct half |
|---|---|---|---|
| Tree Top Town, object `$73` | 7.25 | 3.504 down | 3.625 down |
| Barrel Cannon Canyon, object `$B9` | 4.5 | 2.996 up | 2.25 up |
| Tanked Up Trouble, object `$9D` | 4.3125 | 2.621 up | 2.156 up |
| Snow Barrel Blast, object `$90` | 7 | 3.996 up | 3.5 up |

Speeds are in pixels per frame. The largest error is at the last cannon of Barrel Cannon Canyon. With no buttons held, the Kong lands on top of a palm tree. In a test copy with `rr e`, the same shot carries on past the tree and comes down beside the EXIT sign. The levels were presumably tuned by playing them, so the shots as they are may well be what the designers settled on.

## The fishing timer reads the wrong entry

In the one-player game of Funky's Fishing, the time bar loses a step every so many frames, and each level has its own number in a nine-entry table. `Fishing_CheckNextLevel` looks the number up with the level itself, which starts at 1, so it is always one entry too far. Level 9 reads past the end of the table and gets 0, which counts as 256. The last level is therefore by far the slowest: a full bar left alone lasted 5 minutes 35 seconds there. [`versions.md`](versions.md) has the numbers for every level and a playthrough of both versions.

## Klaptraps speed up unevenly

In the stomping bonus game each stomp makes the Klaptrap faster. Its speed is a signed number, negative to the left. After a stomp that sends it right the code adds `$20`; after one that sends it left it subtracts `$40`. Nine stomps on one Klaptrap in the bonus room of Vulture Culture, with the Kong placed above it by hand each time, gave these speeds in 1/256 pixel per frame, with negative meaning left:

−192, −256, +288, −352, +384, −448, +480, −544, +576

Every turn to the left gains 64 and every turn to the right 32. The room in Temple Tempest behaves the same way.

## A printer error goes unreported

Make Flag prints a banner strip by strip. `FE_PrintWRAMImage` answers in register `b`, 1 for a failure, and every caller tests it with `ld a, b` and `or a`, except one. After the final strip of a banner without a border, `FE_MakeFlag_PrintNextStrip.end_without_border` tests the carry flag instead, which nothing has set to mean anything.

With a virtual printer that reports "too hot or cold" after a chosen strip, the message appeared for a failure after the first or second strip of a flag without a border, and for a failure on the last strip of a flag with one. When the last of the 12 strips failed without a border, the game went back to the keyboard as if all was well, although it had recorded the error (`wFE_PrinterError` was 4). Little is lost on paper: that strip is blank and only feeds the paper out.

## Opened walls are noted under the wrong number

Every object in a level has a number, and a byte in `sLevelObjState` for what has happened to it. An opened wall or doorway should set bit 2 of its own byte, so that the opening isn't drawn into the map twice. Four places compute the address of the object's number, but then have `ld l, a` where `ld l, [hl]` belongs, and use whatever `a` holds. In `BreakableWall` and `Entrance` that is the bit mask of the wall's level flag. In the two touch handlers it was 9, the ROM bank that the call just before had switched back in.

So the note goes to some other object, usually a string of bananas. The only other object that reads bit 2 is the animal crate, and no crate in any level has one of those numbers. All 31 walls and doorways that change the map were loaded with their level flags set, in the original and in a copy with the four instructions corrected. The maps came out identical. The opening is drawn twice in the original, which costs a moment and shows nothing.

## A line break crashes a text routine

`FE_DrawTextOnMap` keeps the start of the line on the stack. For a line break (`$86`) it takes that value off, moves it down a row and goes on without putting it back. When the text ends, the routine takes one value too many, which is its own return address, and jumps to a wrong place.

Nothing in the ROM calls it, so this can't happen in the game. In a test copy that used it for the "Printing..." message, whose text contains a line break, the game ran off into RAM and hung. With the line break replaced by a space, it returned and the printing went on. The routines the game does use are `FE_DrawText` and `FE_DrawTextInBox`.

## The letter ring does not turn back

In the spelling bonus game, a blue banana makes the ring of letters turn the other way. Touching a wrong letter was apparently meant to do the same before the game is lost: `SpellBonus_Letter_Touch` negates the word at offset `$31`, which is the ring's speed (`SPELL_SPEED`). But it does so in the letter's own object slot instead of the ring's, where that word is spare, so nothing visible happens. With the fix, the ring turns back while the letters fly in to the middle, which takes a bit over a second.

## Points still waiting are dropped

Crosshair Cranky changes the score one point at a time, from two counters of points still to give and to take (`wCranky_PointsToGive`, `wCranky_PointsToTake`). When a game ends, `Cranky_TallyBonus` starts by working out the difference between the two, but where it should read the first counter it writes to it (`ld [nn], a` for `ld a, [nn]`). The difference is therefore always 0 and both counters are cleared, so points still waiting are lost. Buddies Beware and Galleon Gunner skip this routine.

It can only matter in a link game, where the two scores are compared afterwards. Alone, the game is already won or lost by then. In a linked game of Kremling Krackdown, both scores were set to 20 by hand and player 1 was given 5 waiting points: the original showed a draw at 020, the fixed game "Player 1 Wins" with 025 to 020. It must be rare, though. In four link games in which both players shot at random (from a score of 30, with the waves cut to three), no points were waiting at the end.

## Fixing them

`make` builds the original game with the bugs in it. `make bugfix` builds the same game with all eight fixed, as a separate file, `dkc_bugfix.gbc`:

```bash
make bugfix
```

The fixes are listed in [`tools/bugfixes.py`](../tools/bugfixes.py), and the generator writes each one into the source next to the original code, between `IF DEF(BUGFIX)` and `ENDC`. They take exactly as many bytes as what they replace, so nothing else in the ROM moves.

| Fix | Original | Fixed | Retail | Japanese |
|---|---|---|---|---|
| Cannon speeds | `rl e` (`CB 13`) | `rr e` (`CB 1B`) | `$08:52AE`, `$08:52D9` | the same |
| Fishing timer: look-up | `ld hl, wFishing_LevelMeters` (`21 FB DE`) | `ld hl, wFishing_LevelMeters - 1` (`21 FA DE`) | `$50:595F` | already right |
| Fishing timer: table | 70, 65, 60 … 30 | 65, 60, 55 … 25 | the nine `ld a` from `$50:470F` | already right |
| Klaptraps | `sub $40` (`D6 40`) | `sub $20` (`D6 20`) | `$08:4AD0` | the same |
| Printer error | `ld a, $F1` and `ld hl, FE_EnableInterrupts_Printer` (`3E F1 21`…) | `jp .last_strip`, `nop`, `nop` (`C3 74 51 00 00`, Japanese `C3 A0 51 00 00`) | `$F2:50DF` | `$F2:510B` |
| Letter ring | `ld hl, wObjects + OBJ_VAR_31`, `call NegateObjectWord`, then the sound (11 bytes) | the sound, then `jr SpellBonus_BlueBanana_Touch.turn_back` and four `nop` (`3E 28 EA 2A C3 18 0C 00 00 00 00`, Japanese `2B` for `2A`) | `$09:4550` | `$09:4556` |
| Dropped points | `ld [wCranky_PointsToGive], a` (`EA`) | `ld a, [wCranky_PointsToGive]` (`FA`) | `$FE:458B` | `$FE:4588` |
| Opened walls | `ld l, a` (`6F`) | `ld l, [hl]` (`6E`) | `$08:55CA`, `$08:562D`, `$09:7492`, `$09:7501` | `$08:55CA`, `$08:562D`, `$09:7498`, `$09:7507` |
| Line break | `jr .next_char` (`18 BA`) | `jr .next_line` (`18 B9`) | `$F0:6BAE` | `$F0:6C3E` |

The printer fix doesn't add the missing test. The end of a banner with a border is the same code with the right test, so the banner without one now ends there too. The line break now jumps one instruction further back, to the `push bc` that puts the start of the line on the stack.

The fishing timer is fixed the way the Japanese version did it. Correcting only the look-up would also have worked, but it would have made levels 2 to 8 each 5 frames a step slower than they are. With the table moved down as well, those levels keep the speed they have, level 1 goes from 70 frames a step to 65, and level 9 from 256 to 25.

The letter ring now shares the end of the blue banana's code, which turns the ring and has nothing else to do. Fixing the dropped points has one side effect: in a game played alone that is won at 0, the counter can go up again by the points still waiting before the "You Win" box. The result stays the same.

Slowing the Klaptraps down on the left was a choice; speeding them up on the right to `$40` would make them just as even. The cannon fix changes how four shots fly, and at the end of Barrel Cannon Canyon that is easy to notice.

The fishing fix was measured in mGBA, in a scratch copy of `dkc_bugfix.gbc` that also checks for the next level on every frame, with the score raised by hand. The nine levels took 65, 60, 55, 50, 45, 40, 35, 30 and 25 frames a step, as in the Japanese version. A full bar left alone at level 9 lasted 33 seconds, and Game Over and the high-score table followed as usual. The same test on the original gave 70, 60, 55, 50, 45, 40, 35, 30 and 256.

The letter ring was tested in Candy's Challenge 4 and in the bonus rooms of Slipslide Ride and Vulture Culture, in all three versions, by putting the Kong on a wrong letter. The ring's speed went from `$0180` to `-$0180` (`$0100` in the bonus rooms), and the game ended as usual. The dropped points were tested as described above, in the retail and the Japanese version, with points to take off as well (20 with 1 to give and 4 to take became 17), and in one game played alone.

For the other five, the tests on this page were repeated on `dkc_bugfix.gbc`, on a Japanese ROM with the bytes above changed, and on the demo's own `make bugfix` build. In each, the four cannons had the correct speeds, every stomp added 32 to a Klaptrap's speed in either direction, a failed last strip showed its message with and without a border, all 31 walls used their own number, and the text routine came back from a message with several line breaks. (It drew wrong letters on the Make Flag screen, as it does without the fix.) A flag printed without errors was the same, byte for byte, as from the original.

## The other two versions

**Barrel cannons.** The same four cannons are affected in the Japanese version and the demo, with the same speeds to the last digit, and the shots land in the same places. The demo numbers the one in Tanked Up Trouble `$9E`. Its unused level also has a cannon that needs the halving, but with a speed of `$0600`, which comes out right.

**Klaptraps.** Both gain 64 for a turn to the left and 32 for one to the right. The Japanese version gave the same nine speeds as retail in both rooms. In the demo's Vulture Culture room the stomps fell at other moments, so the turns came in another order.

**The printer error.** The message is missing in both when the last of the 12 strips of a flag without a border fails, and it appears in the other cases. The demo's Print menu does nothing, so there the test needed a copy with one byte changed (`$F1:64D0` from `$FF` to `$04`), which opens it.

**Opened walls.** Both have 31 walls and doorways that change the map, and none of the maps changed when the four instructions were corrected. No animal crate has one of the wrong numbers there either.

**The line break.** Nothing calls the routine in either. Used for the "Printing..." message in a test copy, it stopped both before a byte went to the printer, and with the line break taken out the printing went on. In the Japanese version the line break is `$FE`.
