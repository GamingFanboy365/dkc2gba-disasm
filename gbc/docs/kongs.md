# The Kongs' moves

Form 1 is Diddy, form 2 is Dixie (`wKongs` bit 0; bit 1: the other Kong is
along). The engine's player states stay in `src/bank_09.asm`; in the `dkc2`
build each calls a routine in bank $57:

| File | Holds |
|---|---|
| `dkc2/kongs_consts.inc` | every number, as `kong_scaled NAME, gba value` (x 2/3), and the variables |
| `dkc2/kongs_moves.asm` | ground, air, spin, roll, crouch, swimming, climbing, being thrown back |
| `dkc2/kongs_team.asm` | the partner on the shoulders and thrown |
| `dkc2/kongs_barrels.asm` | lifting, carrying, putting down, throwing |
| `dkc2/kongs_anims.inc` | one label per move and Kong for its animation script |

Speeds are 1/256 pixel per frame, accelerations 1/256 pixel per frame per
frame. No label of bank $09 may move, because `Barrel_Touch` and
`Barrel_PutDown` hold an address as a number: replaced code is padded.

## Controls

| Button | Here | GBA |
|---|---|---|
| A | jump | A |
| B | run, roll, cartwheel, pick up; let go to throw | B |
| B while falling | Dixie's helicopter spin, as long as it is held | B |
| DOWN | crouch; with a barrel, let go of B to put it down | same |
| SELECT | swap | SELECT, L |
| UP + SELECT | pick the partner up, set down, call back | R |
| B, UP + B | with the partner on the shoulders: throw to the side, upwards | same |

`KONG_SPIN_BIT` set to 0 puts the spin on the jump button.

## Numbers

| | GBA | x 2/3 |
|---|---|---|
| Walk: highest speed, speeding up, against the motion | $190, $21, $3C | 267, 22, 40 |
| Run: the same | $290, $2D, $104 | 437, 30, 173 |
| No direction; above the highest speed | $32; $14 | 33; 13 |
| Jump; gravity; going up with A held; highest falling speed | -$550; $46; $34; $580 | -907; 47; 35; 939 |
| Speed downwards on the ground; a ledge still allows a jump up to (walk, run) | $160; $278, $390 | 235; 421, 608 |
| Early press of A or B before landing | 11 frames | 11 |
| Off an enemy | -$560 | -917 |
| Spin: falling, sideways, speeding up, turning | $99, $230, $1E, $3C | 102, 373, 20, 40 |
| Dixie's roll: speed, speeding up, frames | $280, $32, 39 | 427, 33, 39 |
| Diddy's cartwheel | $380, $3C, 24 | 597, 40, 24 |
| Either without a direction | $80 | 85 |
| Roll speeds after 1, 2 ... hits, Dixie | $340 $380 $3C0 $440 $480 $4C0 $540 $580 | |
| the same, Diddy | $440 $480 $4C0 $540 $580 $5C0 $640 $680 | |
| Crouching | speed - 1/8 per frame | same |
| Swimming: sideways (B), speeding up, turning, braking | $130 ($160), $0F, $3C, 5 | 203 (235), 10, 40, 3 |
| gravity; sinking, with UP, with DOWN | $0B; $120, $C0, $180 | 7; 192, 128, 256 |
| stroke, with UP, with DOWN | $200, $260, $1A0 | 341, 405, 277 |
| Rope: up (B), speeding up | $1A0 ($250), $0E ($14) | 277 (395), 9 (13) |
| down (B), speeding up; braking | $210 ($240), $0F ($14); $50 | 352 (384), 10 (13); 53 |
| Thrown back by an enemy: x, y, gravity | $200, -$300, $32 | 341, -512, 33 |
| Partner: thrown aside; upwards | $450; -$650 | 736; -1077 |
| steering him: speed, speeding up, turning | $200, $1E, $3C | 341, 20, 40 |
| jump with him on the shoulders | -$500 | -853 |
| leader to him; back to the leader | $200; $500 | 341; 853 |
| release after (Diddy, Dixie leads); length | 27, 32; 40, 46 frames | same |
| Barrel: carrying | as running | |
| lifting (Diddy, Dixie) | 9, 19 frames, at most $100 | same, 171 |
| throw: release after; length | 15, 32 (up 24); 30, 46 frames | same |
| throw: speed (Diddy, Dixie) | $880, $600 | 1451, 1024 |
| slows down by, to; gravity after 10 level frames | $32, $260; $14 | 33, 405; 13 |
| throw upwards: x, y, gravity, slowing | $300, -$600, $5A, $0A | 512, -1024, 60, 7 |
| dropped: speed, slowing, to | $180, 5, $80 | 256, 3, 85 |
| No harm after losing a Kong | 130 frames | 130 |

They come from the disassembly's `Diddy_State*`, `Dixie_State*`,
`PlayerKong_*` and `Barrel_*` routines and from measuring the game frame by
frame where the code alone did not say.

- **Roll.** It starts again, 171 faster, when it leaves a ledge, and hangs in
  the air for 2 frames if it is no older than 29 frames. With B held a hit
  starts it again at the next speed of the list. At its end the speed drops to
  running speed at once if B is held.
- **Spin.** Once per jump, only while falling; pressed shortly before the top
  and held, it starts there. It ends when B is let go or at a wall.
- **Weight.** Both Kongs are light: what Donkey Kong alone could defeat by
  jumping on it throws both back.
- **Hand slap.** Gone; DOWN only crouches.
- **Sounds.** `JUMP` in `Player_Jump` and for the jump with the partner,
  `CARTWHEEL` at the start of a roll and after each hit, `SPIN` again every 19
  frames, `TEAM_UP` when the partner comes, `THROW` when he is let go.

## Measured

Same input in both games, GBA value x 2/3 against this build.

| | GBA x 2/3 | GBC |
|---|---|---|
| Jump, A held: height, frames in the air | 44.6 px, 49 | 44.1 px, 48 |
| A for 3 frames | 35.2 px, 40 | 35.0 px, 39 |
| Running jump: height, frames, length | 44.6 px, 48.1, 82.1 px | 44.1 px, 47.5, 81.0 px |
| Walking jump, A held: frames, length | 49, 51.0 px | 48, 50.1 px |
| Walk 40 frames, then let go: way | 39.5 px | 39.6 px |
| Cartwheel, then running, 40 frames, then let go | 77.4 px | 77.5 px |
| Dixie's roll, then running, 52 frames | 74.2 px | 74.4 px |
| Spin: falling speed | 102 | 102 |

The speed curves of walking and rolling agree to the rounding, one frame
apart. A jump lands about a frame early because the engine counts 4 pixels
above the ground as ground. Swimming, climbing, throws and the drop were
compared as speeds per frame, not as ways.

## The partner

The engine knows the second Kong only as a bit of `wKongs` and an icon in the
corner; nobody follows on the screen. He gets an object only while he is on
the shoulders or thrown (`wKongPartner`), and `wKongTeam` (`TEAM_*`) says what
he does. He comes from the lower left, as a swapped Kong does.

- Thrown aside he defeats enemies as a barrel does and comes back; if he hits
  nothing he lies there until the leader touches him, UP + SELECT or SELECT
  calls him, or he is off the screen.
- Thrown upwards the d-pad steers him. On ground above he fetches the leader;
  otherwise he falls back on the shoulders.
- If the leader is hit, the partner leads, wherever he was.
- If the leader's state changes to anything else (a cannon, a level's end),
  the team ends and he is along again.

Swapping, losing a Kong and the DK barrel are the engine's; the time without
harm is DKC2's.

## Trying it

`tools/emu/gbrun dkc2.gbc` takes its commands from standard input.

1. `docs/shell.md` has the quickest way into a level. For any other one,
   `poke wLevel NN` before each of the 60 single `run 1` after the last A
   ($01-$1E; the first game's $07, Elevator Antics, has ropes, $11, Poison
   Pond, is under water).
2. `poke wKongs XX`: 00 Diddy, 01 Dixie, 02 and 03 the same with the other
   along. The palette follows at the next landing.
3. `poke wPlayer+0x30 FF` now and then keeps enemies away. Not in the star
   barrel of a restart: it uses the same byte as its timer.

Position: `wPlayer+0x13` (x: sub-pixel, low, high), `+0x1C` (y).

## Not done

- No partner walking behind the leader (see above).
- Joining takes 32 frames instead of 40, and a swap has the engine's length.
- The thrown partner does not catch ropes or hooks, and lies unharmed among
  enemies.
- Ice and swinging ropes, cannons and animals keep the first game's numbers,
  apart from steering after a cannon.
- Water with a surface: the engine only has levels under water throughout.
- The same rope can be caught again after 16 frames instead of 10.
- A barrel thrown upwards rolls out and then stands, to be picked up again.
  What the GBA game does with it then was not looked at.
- Animations are the first game's, so the partner covers the leader and the
  barrel jumps to its release point.
