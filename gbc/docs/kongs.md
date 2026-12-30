# The Kongs' moves

Form 1 is Diddy, form 2 is Dixie (`wKongs` bit 0; bit 1: the other Kong is
along). The engine's player states stay in `src/bank_09.asm`; in the `dkc2`
build each calls a routine in bank $57:

| File | Holds |
|---|---|
| `dkc2/kongs_consts.inc` | every number, and the variables |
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

The levels have the GBA game's full size, and the first game's Kongs were
drawn at that size too. So what the first game can do keeps its numbers, and
only what DKC2 adds comes from the GBA game, 1:1. Both Kongs move alike, with
Diddy's numbers.

| The first game's | |
|---|---|
| Walking; running | $133; $200, both $80 per frame up and down |
| In the air | to $200, $40 per frame, run button or not |
| Jump; out of a roll | -$6A4; $80 more, as gravity starts a frame later |
| Gravity; with A still held, also on the way down | $80; $50 |
| Highest falling speed | $7FF |
| Off an enemy | -$700 with gravity $50 |
| Roll and cartwheel | $2C2 for 44 frames, half without a direction; the first 20 frames without gravity; $90 faster per hit; 10 frames until the next |
| Swimming | sideways $133, $10 per frame; sinking $80, with DOWN $186; stroke -$227, with DOWN -$117; gravity $20 |
| Rope to climb | $15B, with B $1C2; jump off it $540 sideways, -$433 |
| Barrel | thrown at $400, first upwards at $300, gravity $80, rolls on as fast |
| Thrown back by an enemy | $200, -$400, gravity $80 |

| The GBA game's | |
|---|---|
| Early press of A or B before landing | 11 frames |
| A ledge still allows a jump for | 3 frames walking, 4 running |
| Crouching | speed - 1/8 per frame |
| Hanging rope or hook: jump off it | as high as from the ground (sideways $540, the first game's); with DOWN he only lets go |
| Partner: thrown aside; upwards; gravity | $450; -$650; $46 |
| steering him: speed, speeding up, turning | $200, $1E, $3C |
| jump with him on the shoulders | -$630: the first game's jump, lower by as much as on the GBA |
| leader to him; back to the leader | $200; $500 |
| release after (Diddy, Dixie leads); length | 27, 32; 40, 46 frames |
| Barrel: lifting (Diddy, Dixie) | 9, 19 frames |
| throw: release after; length | 15, 32 (up 24); 30, 46 frames |
| throw upwards: x, y, gravity, slowing | $300, -$600, $5A, $0A |
| No harm after losing a Kong | 130 frames |

They come from the player states of bank $09 and from the GBA disassembly's
`Diddy_State*`, `Dixie_State*`, `PlayerKong_*` and `Barrel_*` routines.

- **Roll.** With B held, a hit starts it again, faster each time.
- **Spin.** Donkey Kong Land 2's (its `DixieHelicopter`), the same move on the
  same screen. It starts when B is pressed, on the way up too, and the jump
  still gets as high. It sinks at $A0; a faster fall is slowed down by $30 per
  frame, from $460 at most. Sideways the speed goes to $200 by an eighth of what
  is missing per frame; against the way she flies she stops at once. Once per
  jump, until B is let go or she meets a wall. After a fall from a ledge it works
  too, there it does not. Her pictures are the GBA's.
- **Weight.** Both Kongs are light: what Donkey Kong alone could defeat by
  jumping on it throws both back.
- **Hand slap.** Gone; DOWN only crouches.
- **Cartwheel.** Diddy's pictures change every 5 frames and it makes no sound, both as in the first game (compared frame by
  frame in Jungle Hijinxs).
- **Sounds.** `JUMP` in `Player_Jump` and for the jump with the partner,
  `TWIRL` at the start of Dixie's roll and after each hit, `SPIN` again every 19
  frames, `TEAM_UP` when the partner comes, `THROW` when he is let go.

## Measured

Diddy in the first game's Jungle Hijinxs, the same buttons in `dkc.gbc` and in
this build. Dixie's numbers are the same as Diddy's here.

| | `dkc.gbc` | `dkc2.gbc` |
|---|---|---|
| Walk 60 frames, then let go: way | 71 px | 71 px |
| Walking jump, A held: height | 61 px | 61 px |
| Walking jump, A for 3 frames: height | 43 px | 43 px |
| Roll and run, then jump: height; whole way | 64; 301 px | 64; 299 px |
| Roll 75 frames, then run: way | 235 px | 233 px |
| Jump out of a roll: height; whole way | 70; 217 px | 71; 216 px |

The largest difference at any moment is 3 pixels. The strokes and speeds of
swimming agree exactly. A spin falls at $A0 (jump held for 35 frames, B from the 35th on, no direction: 5 px above the ground after 95 frames, 16 px with the GBA's numbers), a partner thrown up rises 74 px.

## In an updraught

`wKongUpdraft` is not 0 while he is in one (`Wind_Updrafts` in `wind.asm`). A Kong who falls in it, out of a jump, a
bounce or a roll, but not in Dixie's spin, begins to float (`KONGF_FLOAT`, `Kong_UpdateFloat`): he dips with at least
$300 a frame and then rises with $80, $100 with UP and $70 with DOWN; sideways he goes at most $100. A barrel is
dropped and a partner on the shoulders is along again. Above it he gets upright (`KANIM_FLOAT_END`), falls, and is
caught again when he comes into one. The numbers are those of the GBA's `Diddy_StateUpdraft`. The state stays `Player_InAir`,
so all that hits a jumping Kong hits a floating one.

## The partner

The engine knows the second Kong only as a bit of `wKongs` and an icon in the
corner; nobody follows on the screen. He gets an object only while he is on
the shoulders or thrown (`wKongPartner`), and `wKongTeam` (`TEAM_*`) says what
he does. He comes from the lower left, as a swapped Kong does.

- Thrown aside he defeats enemies as a barrel does and comes back; if he hits
  nothing he lies there until the leader touches him, UP + SELECT or SELECT
  calls him, or he is off the screen.
- Thorns do not harm him while he flies: he comes back (`Partner_Fly`).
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
- Barrels were not measured again after they got the first game's numbers.
- The thrown partner does not catch ropes or hooks, and lies unharmed among
  enemies.
- Ice and swinging ropes, cannons and animals keep the first game's numbers,
  apart from steering after a cannon.
- A barrel thrown upwards rolls out and then stands, to be picked up again.
  What the GBA game does with it then was not looked at.
