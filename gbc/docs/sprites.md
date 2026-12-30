# Sprites of the DKC2 version

`dkc2/tools/sprites_convert.py` makes frames, animation scripts, hitboxes and object palettes for the engine out of the
GBA ROM's sprite banks. What becomes of what is written by hand in `dkc2/tools/sprites_table.py`: colours, frame numbers,
speeds, hitboxes. `make dkc2-sprites-preview` draws every converted script beside
the GBA original (`build/preview/sprites/`).

## Using them

`INCLUDE "dkc2/sprites.inc"` gives the constants; frames and scripts are exported labels.

| Name | What it is | Where it goes |
|---|---|---|
| `Anim_Dkc2_<group>_<script>` | animation script | `OBJ_ANIM` (`obj_word`), `anim_jump` |
| `Frame_Dkc2_<group>_<script>_<n>` | one frame, `n` from 1 in the order in which the script shows new ones | `OBJ_FRAME`, `anim_frame` |
| `PAL_DKC2_<palette>` | object palette number | `OBJ_PALETTE` |
| `HITBOX_DKC2_<name>` | hitbox number | `OBJ_HITBOX`, `anim_hitbox`; the scripts set it themselves |

* A script's address has bit 15 set: that tells `AnimateObject` that it is in bank `$15` and not in `$04`. Scripts of both
  banks can jump to each other. A script in another bank is not possible; add new ones to `sprites_table.py`, or by hand to
  `dkc2/sprites_scripts.asm`.
* All sprites face **right**; bit 5 of `OBJ_OAM_ATTR` turns them. The object's position is the point the GBA uses: the
  feet for walkers and barrels, the middle for things that fly or hang. Do not turn frames upside down with bit 6: frames
  with palettes of their own (most) ignore it in their layout.
* Loops go on for ever. Others clear bit 7 of `OBJ_ANIM_FLAGS` when they are done and go on with the script that follows
  (`Turn` turns the object round and goes on with `Walk`), or keep their last picture.
* `anim_if_dixie script` is a jump that is only taken when Dixie plays.

## What stays the first game's

Whatever the first game has a sprite for keeps it, with its script and palette. `sprites_table.py` has only the rest.

| Thing | Name of the first game |
|---|---|
| Diddy | `Frame_Diddy_*`, put into scripts by `sprites_table.py` (`f:`). From the GBA are only `Dizzy`, `Team*`, `OnShoulders`, `HangRope*`, `Ropes*`, `HookHang` |
| Barrel | `Anim_Barrel_Stand`, `_Held`, `_PickUp`, `_PutDown`, `_Roll` |
| DK barrel | `Anim_DKBarrel_Stand`, `_Held`, `_PickUp`, `_PutDown`, `_Touch_1/2` |
| TNT barrel | `Anim_TNTBarrel_Stand`, `_Held`, `_PickUp`, `_PutDown`; with `baserom_dkl2.gb` they show the pictures of Donkey Kong Land 2 (`TntBarrel`) |
| Splinters, smoke | `Anim_SpawnBarrelDebris_1`-`4`, `Anim_BarrelBreak_Effect_1/2` |
| Barrel cannon, also the auto-fire one | `Frame_BarrelCannon_SetFrame_*`: two sets of 16 directions |
| Star barrel, bananas, bunch, KONG letters | drawn by the engine's own objects, which have no script label |
| Balloon | `Anim_ExtraLifeBalloon_1/2` |
| Animal crate, tokens, tyres | `Anim_AnimalCrate_*`, `Anim_AnimalToken_*`, `Anim_Tire_*`, `Anim_TireHalf_Touch_*` |
| Rambi, Enguarde, Expresso, Winky | `Anim_PlayerRambi_*`, `Anim_PlayerEnguarde_*`, `Anim_PlayerExpresso_*`, `Anim_PlayerWinky_*` |
| Squawks, Mini-Necky | `Anim_Squawks_*`, `Anim_SquawksCrate_*`, `Anim_MiniNecky_*` |

The Zinger is the one exception: with `baserom_dkl2.gb` he has the pictures of Donkey Kong Land 2, without it those of the GBA, in both cases
in the colours of the first game (`Zinger`). The one that cannot be hurt (`ZingerRed`) is the same in reds; the first game has none.
Krow, Klobber, Kaboing, Spiny, the TNT Barrel and the Bonus Barrel have the pictures of Donkey Kong Land 2, too. That game has two things not at all:

* A Warp Barrel (its warps are entered by barrels with a B, like its bonus rooms): it is the Bonus Barrel with a W drawn by hand.
* Kaboom: he is its Klobber in Kaboom's reds, with the writing of its TNT Barrel on his own.

Krook has the pictures of Donkey Kong Land 2 in the colours of the GBA (orange coat, yellow hood, green skin): both games draw him in
the same poses, so `coloured` in `sprites_convert.py` looks up in the GBA's picture what each pixel belongs to.
The first game draws no rider on Rambi and Enguarde, so neither Kong is seen on them.

## Size

Everything is as big as on the GBA, pixel for pixel. That is also about the size of the first game's sprites: Diddy stands
26 pixels high there and 27 on the GBA, and his head is 13 pixels high standing (the first game's) and teamed up (DKC2's). Only `Explosion` is smaller (0.6), because
at full size it needs more sprites than the hardware has.

## Palettes

Slots 0-3 hold the same four palettes in every level: `YELLOW`, `BROWN` and `RED`, which are the first game's own for
bananas, barrels and Diddy, and Dixie's `PINK`: brown, pink and the light side of her skin. Dixie is made of `YELLOW` (hair),
`PINK` and `BROWN` (dark fur and the shaded side of her skin). Every sprite of a DKC2 frame can use them, whatever the object's
`OBJ_PALETTE` is. Things in other colours have one palette of their own in the table below, which must be the object's
`OBJ_PALETTE`. For groups with "any" use `PAL_DKC2_YELLOW`, which is never loaded a second time. **Four slots are left**,
so at most four of the other palettes can be on the screen at once (boss levels of the first game load four at the start).
A group with `second` has two: the sprites with the third byte `$40` take the slot in `wSecondPalette`, which the object's
code must fill (`W3_Kutlass`).

| Palette | Used by |
|---|---|
| `GREY` (the first game's `$03`) | Neek, Puftup, Kannon, cannonball, Krow and egg, Kong cannon, hook, splash |
| `BRIGHT` (the first game's `$04`) | explosion |
| `ORANGE` | Kaboing, Klinger, Lockjaw, Shuri |
| `GREEN` | Klomp, Klobber, the green Krockhead, Kutlass's skin |
| `BLUE` | Flitter, Flotsam, level target |
| `TEAL`, `VIOLET` | Kruncha; Click-Clack, Kleever |
| `BURST` | the star on Bonus and Warp Barrels; the wood is `BROWN` |
| `SQUITTER`, `RATTLY` | Squitter and his web; Rattly |
| `SQUAWKS` | Squawks, with `YELLOW` for his beak and feet |
| `STEAM` | the jets under the balloons |
| `STEEL` | Kutlass, with `GREEN` as the second palette for his skin |
| `KROWHEAD` | Krow's face, his second palette beside `GREY` (`Krow_LoadHead`) |
| `KROCKHEAD` | the red Krockhead |
| `KROOL`, `COAT`, `GUN` | K. Rool: skin and hat, his red coat, the gun; shaded as in Donkey Kong Land 2 (hat, belt and folds in the dark, the colours as lights); always in slots 7, 6 and 5 (`slots`, a boss's own places), with `YELLOW` for the rest. `COAT` is Screech's too, `GUN` the tyres' and `KROOL` the traffic lights' |
| `GAS` | what he shoots, blue; `objects_krool.asm` puts red and violet in its place, and has the frozen Kong's colours. Also the light of Krocodile Kore |
| `KREMLING` | the Kremling's head beside the number of enemies in bonus rooms |

## The player

The scripts have the engine's names: `Anim_DK_*` is Diddy, `Anim_Diddy_*` is Dixie (`dkc2/sprites_scripts.asm`), so the
tables of bank `$09` are as before. While something is carried, `OBJ_ANIM_WORD` follows the hands (x in the low byte, y in
the high byte), as in the first game. The new moves are chosen in `dkc2/kongs_anims.inc`; `HeliSpin` is Dixie's only,
`Cartwheel` is Diddy's `Roll`. The lengths of `Roll`, `PickUp`, `PutDown`, `Throw` and `TeamThrow` fit the times in
`dkc2/kongs_consts.inc`: change both together, or the barrel jumps when it is let go.

**Two Kongs.** `TeamIdle`, `TeamWalk`, `TeamJump` and `TeamThrow` show the leader alone. The partner is an object of his
own `TEAM_HEIGHT` above, with `OnShoulders`, whose frames are 22 pixels lower than on the GBA for that reason; on his way
he has `Thrown`, on the ground `Dizzy`. Kong frames only use the fixed palettes, so his `OBJ_PALETTE` does not matter.

Not used by any state yet: `TeamUp`, `Land`, `HardFall`, `RopesTurn/Hang/Climb` (between two ropes), `HookHang`, `HeldUp`,
`SkullCart`. They were looked at by starting them on the standing player; whether `HookHang` meets a hook was not checked.

## All names

The number in brackets is how many frames a script has that none before it has.

<!-- names -->
| GBA class (bank) | Group: scripts (frames) | Palette | Hitbox | Notes |
|---|---|---|---|---|
| PlayerKong (0) | **Diddy**: `Idle` (12), `Walk` (6), `Run` (7), `Roll` (9), `RollOn`, `ArmsOut` (1), `Jump` (2), `Fall`, `Turn` (2), `Hurt` (10), `Recoil`, `Bounce` (5), `PickUp` (6), `PutDown`, `Throw` (6), `CarryWalk` (8), `Carry`, `CarryJump`, `RopeHang` (1), `RopeTurn` (2), `RopeClimbUp` (6), `RopeSlideDown`, `Crouch` (8), `StandUp`, `Swim` (8), `SwimStroke`, `Crawl` (7), `CrawlStop`, `BarrelRide` (6), `HandSlap`, `Thrown`, `Dizzy` (6), `HookHang` (10), `RopesTurn` (6), `RopesHang` (1), `RopesClimb` (7), `HangRope` (1), `HangRopeMove` (18), `Float` (12), `FloatEnd`, `TeamUp` (4), `TeamIdle` (2), `TeamWalk` (8), `TeamJump`, `TeamThrow`, `OnShoulders` (7) | any | `KONG`, `KONG_RUN`, `KONG_ROLL`, `KONG_JUMP`, `KONG_BOUNCE`, `KONG_LIFT`, `KONG_THROW`, `KONG_CARRY`, `KONG_ROPE`, `KONG_CROUCH`, `KONG_SWIM`, `KONG_CRAWL`, `KONG_RIDE`, `KONG_TEAM` |  |
| PlayerKong (1) | **Dixie**: `Idle` (11), `Walk` (8), `Run` (8), `Roll` (13), `RollOn`, `ArmsOut` (1), `Jump` (5), `Fall` (2), `Turn` (2), `Hurt` (13), `Recoil`, `Bounce` (8), `HeliSpin` (12), `PickUp` (11), `PutDown`, `Throw` (12), `CarryWalk` (8), `Carry` (2), `CarryJump`, `RopeHang` (1), `RopeTurn` (3), `RopeClimbUp` (6), `RopeSlideDown`, `Crouch` (7), `StandUp`, `Swim` (8), `SwimStroke`, `Crawl`, `CrawlStop`, `BarrelRide` (8), `HandSlap`, `Win` (14), `Lose` (3), `Dizzy` (3), `HookHang` (10), `RopesTurn` (6), `RopesHang` (1), `RopesClimb` (7), `HangRope` (5), `HangRopeMove` (16), `Float` (12), `FloatEnd`, `TeamUp` (4), `TeamIdle` (2), `TeamWalk` (8), `TeamJump`, `TeamThrow`, `Thrown`, `OnShoulders` (6) | any | `KONG`, `KONG_RUN`, `KONG_ROLL`, `KONG_JUMP`, `KONG_BOUNCE`, `KONG_LIFT`, `KONG_THROW`, `KONG_CARRY`, `KONG_ROPE`, `KONG_CROUCH`, `KONG_SWIM`, `KONG_CRAWL`, `KONG_RIDE`, `KONG_TEAM` |  |
| Neek (325) | **Neek**: `Walk` (8), `Turn` (3), `Defeated` (6) | `GREY` | `NEEK` |  |
| Klomp (317) | **Klomp**: `Walk` (9), `Turn` (3), `Defeated` (6) | `GREEN` | `KLOMP` |  |
| Klobber (315) | **Klobber**: `Hidden` (1), `PopOut` (11), `Run` (11), `Withdraw`, `Turn` (3), `Defeated` (1) | `GREEN` | `KLOBBER_HIDDEN`, `KLOBBER` | with `baserom_dkl2.gb` Donkey Kong Land 2's fifteen pictures |
| Kaboing (309) | **Kaboing**: `Wait` (3), `Launch` (8), `Airborne`, `Land` (5), `Turn` (2), `Defeated` (5) | `ORANGE` | `KABOING` | with `baserom_dkl2.gb` Donkey Kong Land 2's eight pictures |
| Kruncha (320) | **Kruncha**: `Walk` (11), `Turn` (2), `GetAngry` (10), `Defeated` (6) | `TEAL` | `KRUNCHA` |  |
| ClickClack (307) | **ClickClack**: `Walk` (8), `Turn` (2), `FlipOver` (8), `Dropped` (8), `Held`, `Defeated` | `VIOLET` | `CLICKCLACK` |  |
| Klinger (313) | **Klinger**: `Climb` (8), `SlideDown` (8), `Defeated` (4) | `ORANGE` | `KLINGER` |  |
| Zinger (330) | **Zinger**: `Fly` (8), `Turn` (2), `Defeated` (5) | `ZINGER` | `ZINGER` | with `baserom_dkl2.gb` Donkey Kong Land 2's eleven pictures |
| Zinger (330) | **ZingerRed**: `Fly` (8), `Turn` (2), `Defeated` (5) | `ZINGERRED` | `ZINGER` | with `baserom_dkl2.gb` Donkey Kong Land 2's eleven pictures |
| Flitter (306) | **Flitter**: `Fly` (8), `Turn` (8), `Defeated` (8) | `BLUE` | `FLITTER` |  |
| Flotsam (308) | **Flotsam**: `Swim` (6), `Turn` (8), `Defeated` (4) | `BLUE` | `FLOTSAM` | with `baserom_dkl2.gb` Donkey Kong Land 2's eleven pictures |
| Lockjaw (323) | **Lockjaw**: `Swim` (6), `Turn` (7), `BackUp` (3), `Lunge` (5), `Defeated` (1) | `ORANGE` | `LOCKJAW` |  |
| Shuri (328) | **Shuri**: `Wait` (8), `Fly` (7), `Defeated` (1) | `ORANGE` | `SHURI` |  |
| Puftup (326) | **Puftup**: `Swim` (7), `Turn` (6), `Inflate` (7), `Deflate`, `Burst`, `Defeated` (4), `Spine` (8) | `GREY` | `PUFTUP`, `PUFTUP_BIG`, `PUFTUP_SPINE` |  |
| Kannon (311) | **Kannon**: `Idle` (3), `FireBall` (6), `IdleBarrel` (1), `FireBarrel` (4), `Recoil` (2), `Defeated` (6) | `GREY` | `KANNON` |  |
| Klampon (312) | **Klampon**: `Walk` (11), `Turn` (2), `Defeated` (5) | `BLUE` | `KLAMPON` |  |
| Krockhead (318) | **Krockhead**: `Wait` (1), `Blink` (1), `Rise` (8), `Sink`, `Snap` (8) | `GREEN` | `KROCKHEAD` | the red one: `KROCKHEAD`; with `baserom_dkl2.gb` Donkey Kong Land 2's eight pictures |
| Krook (319) | **Krook**: `Walk` (11), `Turn` (2), `Stand` (2), `Throw` (11), `Empty` (3), `Catch` (3), `Defeated` (5) | `KROOK` | `KROOK` | and `GREEN`; with `baserom_dkl2.gb` Donkey Kong Land 2's pictures in the GBA's colours |
| KrookHook (319) | **KrookHook**: `Fly` (10) | `KROOK` | `KROOKHOOK` |  |
| Clapper (336) | **Clapper**: `Wait` (1), `Clap` (8), `Hit` (10), `Blow` (7), `Recover` (9) | `GREY` | `CLAPPER` |  |
| HotAirBalloon (332) | **Balloon**: `Float` (8) | `BLUE` | `BALLOON` |  |
| SteamJet (333) | **Steam**: `Low` (8), `High` (8) | `STEAM` | - | two halves, shown in turn |
| KannonBall (227) | **Cannonball**: `Fly` (8), `Spikes` (7) | `GREY` | `CANNONBALL` |  |
| Krow (362) | **Krow**: `Fly` (12), `Hold` (3), `Dive` (6), `Lie` (2), `Defeated` | `GREY` | `KROW` | his head, in `KROWHEAD`, is a layer of its own on the GBA (363); with `baserom_dkl2.gb` Donkey Kong Land 2's six pictures |
| KrowEgg (228) | **KrowEgg**: `Turn` (8), `Still`, `Crack` (5), `Shell` (8), `Twigs` (6) | `GREY` | `EGG` |  |
| Kutlass (321) | **Kutlass**: `Walk` (8), `Turn` (2), `Charge`, `WindUp` (14), `Swing` (5), `Struggle` (1), `Defeated` (3) | `STEEL` | `KUTLASS` | and `GREEN` |
| Spiny (329) | **Spiny**: `Walk` (8), `Turn` (2), `Defeated` (5) | `ORANGE` | `SPINY` | with `baserom_dkl2.gb` Donkey Kong Land 2's twelve pictures |
| Kloak (314) | **Kloak**: `Glide` (12), `Throw` (17), `Turn` (2), `Defeated` (5) | `GREEN` | `KLOAK` |  |
| Glimmer (14) | **Glimmer**: `Follow` (8), `Turn` (8) | `ORANGE` | - |  |
| KrockheadBarrel (31) | **KrockheadBarrel**: `Stand` (1), `Lit` (1) | `GREEN` | `CRATE` |  |
| RotatableBarrel (268) | **BarrelSign**: `Digit` (5) | any | - |  |
| AnimalBarrel (44) | **RattlyBarrel**: `Stand` (1) | `GREEN` | `CANNON` |  |
| AnimalBarrel (44) | **RambiBarrel**: `Stand` (1) | `GREY` | `CANNON` |  |
| AnimalBarrel (44) | **EnguardeBarrel**: `Stand` (1) | `BLUE` | `CANNON` |  |
| AnimalBarrel (44) | **SquawksBarrel**: `Stand` (1) | `GREEN` | `CANNON` |  |
| AnimalBarrel (44) | **SquitterBarrel**: `Stand` (1) | `SQUITTER` | `SQUITTERBARREL` |  |
| AmbientCritter (149) | **Frog**: `Hop` (7), `Turn` (2) | `GREEN` | - | decoration |
| Kudgel (242) | **Kudgel**: `Raise` (3), `Swing` (11), `Landed` (3), `Hop`, `Drop`, `Knocked` (2), `Fall` (2) | `GREY` | - |  |
| Kleever (346) | **Kleever**: `Slash` (16), `Turn` (3) | `VIOLET` | - |  |
| Kleever (348) | **KleeverHand**: `Sway` (4), `Throw` (8) | `ORANGE` | - | the hand of lava, behind him |
| KleeverShard (347) | **KleeverShard**: `A` (8), `B` (8), `C` (8), `D` (8), `Hilt` (8) | `VIOLET` | - |  |
| KleeverFireball (350) | **KleeverFire**: `Fly` (4), `Burst` (8) | `ORANGE` | `KLEEVER_FIRE` |  |
| KleeverPart (352) | **KleeverLava**: `Splash` (8) | `ORANGE` | - | where the hand comes out of the lava |
| - (375) | **KleeverEmbers**: `Slow` (8), `Fast` | `ORANGE` | - | something comes out of the lava or falls into it |
| Crate (33) | **Crate**: `Stand` (1), `PickUp` (3), `Held`, `PutDown` | any | `CRATE` |  |
| TreasureChest (34) | **Chest**: `Stand` (1) | any | `CHEST` |  |
| BonusBarrel (44) | **BonusBarrel**: `Stand` (1), `LetterBurst` (5) | `BURST` | `ROOMBARREL` | with `baserom_dkl2.gb` Donkey Kong Land 2's picture |
| WarpBarrel (44) | **WarpBarrel**: `Stand` (1) | `BURST` | `ROOMBARREL` | with `baserom_dkl2.gb` its Bonus Barrel with a W |
| TntBarrel (37) | **TntBarrel**:  | any | - | only with `baserom_dkl2.gb`: its pictures |
| ArrowBarrel (259) | **ArrowBarrel**: `Up` (1), `UpRight` (1), `Right` (1), `DownRight` (1), `Down` (1) | any | `ARROW` | flip the object for the directions to the left |
| DiddyBarrel (44) | **DiddyBarrel**: `Up` (1), `DownRight` (1), `UpRight` (1), `Right` (1) | any | `KONGBARREL` |  |
| DixieBarrel (44) | **DixieBarrel**: `Up` (1), `DownRight` (1), `Down` (1), `Right` (1) | any | `KONGBARREL` |  |
| InvincibilityBarrel (269) | **InvincibilityBarrel**: `Stand` (1) | any | `ROOMBARREL` |  |
| KongCannon (297) | **KongCannon**: `Stand` (1) | `GREY` | `KONGCANNON` |  |
| NoAnimalSign (266) | **NoAnimalSign**: `Rambi` (1), `Enguarde` (1), `Squawks` (1), `Rattly` (1), `Squitter` (1) | `BRIGHT` | - |  |
| BananaCoin (294) | **BananaCoin**: `Spin` (8) | any | `BANANACOIN` |  |
| Kremkoin (294) | **Kremkoin**: `Spin` (8), `Taken` (1) | any | `KREMKOIN` |  |
| DkCoin (294) | **DkCoin**: `Spin` (8), `Taken` (1) | any | `DKCOIN` |  |
| GoldenFeather (232) | **GoldenFeather**: `Float` (8) | any | `FEATHER` |  |
| BonusStar (296) | **BonusStar**: `Spin` (8) | any | `BONUSSTAR` |  |
| LevelTarget (245) | **LevelTarget**: `Plate` (1), `Hit` (1), `Pole` (1) | `BLUE` | `TARGET` |  |
| Hook (45) | **Hook**: `Hang` (1) | `GREY` | `HOOK` |  |
| AnimalCrate (260) | **AnimalCrate**: `Rattly` (1), `Squitter` (1), `Squawks` (1), `Open` (1) | any | - |  |
| SquawksEgg (11) | **SquawksEgg**: `Fly` (8) | any | `SQUAWKSEGG` |  |
| Rattly (8) | **Rattly**: `Idle` (5), `Hop` (2), `Jump` (2), `Land` (1), `Charge` | `RATTLY` | `RATTLY` |  |
| Squitter (12) | **Squitter**: `Walk` (16), `Jump` (7), `Land`, `Stand`, `Shoot` (6), `Hurt` (1) | `SQUITTER` | `SQUITTER` |  |
| SquitterWeb (13) | **SquitterWeb**: `Fly` (12), `Ball` (3), `Platform` (9), `Vanish` (3) | `SQUITTER` | - |  |
| Squawks (10) | **Squawks**: `Fly` (7), `Shoot` (3) | `SQUAWKS` | `SQUAWKS` | with `baserom_dkl2.gb` Donkey Kong Land 2's pictures of him |
| TntBarrel (38) | **Explosion**: `Burst` (8) | `BRIGHT` | - |  |
| - (40) | **Hit**: `Burst` (6) | any | - | where a hit lands |
| - (375) | **Splash**: `Up` (8) | `GREY` | - | water |
| CatO9Tails (305) | **CatO9Tails**: `Sit` (1), `Look` (11), `SpinUp` (7), `SpinUpSlowly`, `Spin` (8), `Slow`, `Turn`, `Defeated` (4) | `BLUE` | `CAT` |  |
| SkullCart (2) | **SkullCart**: `Ride` (9), `Stand` | `BONE` | `SKULLCART` | and `GREEN` |
| SkullCart (0) | **CartDiddy**: `Ride` (9) | any | `SKULLCART` |  |
| SkullCart (1) | **CartDixie**: `Ride` (9) | any | `SKULLCART` |  |
| SkullCartB (322) | **CartKlank**: `Ride` (9), `Throw` (13), `Flies` (4) | `GREY` | `SKULLCART` | and `GREEN` |
| CartObstacle (301) | **PlusCrate**: `Stand` (1) | `GREEN` | `CRATE` |  |
| TickBarrel (303) | **CrossBarrel**: `Stand` (1) | any | `CRATE` |  |
| TickBarrel (304) | **TickBarrel**: `Stand` (1) | `GREEN` | `CRATE` |  |
| TargetTerrorGate (371) | **CartGate**: `Stand` (1) | any | `CARTGATE` |  |
| TargetLight (372) | **TargetLight**: `On` (1) | any | - |  |
| StartLight (188) | **StartLight**: `Off` (1), `One` (1), `Two` (1), `Go` (1) | `GREY` | - | and `GREEN` |
| StartLight (153) | **RacePlace**: `Place` (9) | `GREY` | - | and 24, the numbers |
| DecorHoneyGrub (134) | **HoneyFace**: `Hidden` (1), `Peek` (3), `Out` (1), `Emerge` (2), `Retreat` | any | - |  |
| DecorHoneyDrip (135) | **HoneyLarva**: `Wriggle` (4) | any | - |  |
| KingZing (345) | **KingZing**: `Fly` (8), `Turn` (2), `Hit` (4), `Recover` | `ZINGER` | `KINGZING` | with `baserom_dkl2.gb` Donkey Kong Land 2's four pictures |
| KingZingStinger (326) | **KingZingShot**: `Fly` (8) | `GREY` | `KINGZING_SHOT` |  |
| GhostRope (331) | **GhostRope**: `Appear` (8), `Solid` (2) | `STEEL` | - |  |
| WindZone (148) | **Leaf**: `Turn` (3) | any | - | drawn by hand |
| Kaboom (316) | **Kaboom**: `Hidden` (1), `PopOut` (11), `Run` (11), `Withdraw`, `Turn` (3), `Defeated` (1) | `KABOOM` | `KLOBBER_HIDDEN`, `KLOBBER` | with `baserom_dkl2.gb` Donkey Kong Land 2's Klobber in his colours |
| AmbientFlyer (148) | **Bird**: `Fly` (6) | `BIRD` | - |  |
| AmbientCritter (152) | **Spider**: `Walk` (12) | any | - |  |
| PathCritter (146) | **Butterfly**: `Fly` (6) | `VIOLET` | - |  |
| KreepyKrow (362) | **KreepyKrow**: `Fly` (12), `Laugh` (12), `Turn` (3) | `GHOST` | `KROW` | his head is a layer of its own on the GBA (363); with `baserom_dkl2.gb` Donkey Kong Land 2's Krow in his colours |
| Kackle (310) | **Kackle**: `Float` (4), `Laugh` (3) | `BONE` | - | he is so large that the half with the tail is a picture of its own |
| Kackle (310) | **KackleTail**: `Float` (4), `Laugh` (3) | `BONE` | - |  |
| Kackle (310) | **KackleCap**: `Stay` (1) | `BLUE` | - |  |
| HauntedHallGate (370) | **Gate**: `FrontStay` (1), `FrontSwing` (5), `BackStay` (1), `BackSwing` (4) | any | - |  |
| MinusBarrel (302) | **MinusCrate**: `Stand` (1) | `BRIGHT` | `CRATE` |  |
| KreepyKrowPiece (377) | **Sparkle**: `Turn` (8) | `GHOST` | - |  |
| DecorFlame (138) | **Torch**: `Burn` (6) | any | - |  |
| AmbientFlyer (145) | **Moth**: `Fly` (12) | any | - | flies far away and does nothing |
| KerozeneFlame (367) | **KerozeneFlame**: `Burn` (12) | `ORANGE` | `KEROZENEFLAME` |  |
| KerozeneHead (368) | **KerozeneBreath**: `Side` (8), `Middle` (8) | `ORANGE` | - | out of his mouth |
| StrongholdStatue (136) | **KerozeneMerlon**: `Fly` (1) | `STONE` | - |  |
| KerozeneKleever (346) | **KleeverOver**: `Over` (7) | `VIOLET` | - | **Kleever** upside down |
| KRool (353) | **KRool**: `Wait` (3), `Shoot` (5), `Suck` (3), `Lift` (4), `Lower`, `Slam` (1), `Poke`, `Aim`, `Turn` (6), `Run` (1), `Hit`, `Shock` (3), `Dark` (1), `Angry`, `Fall` (9), `GetUp`, `Tremble` (1), `Fly` (3) | any | - |  |
| KRool (353) | **KRoolFar**: `Fall` (1) | any | - | far away |
| KRoolShot314 (227) | **KRoolBall**: `Roll` (8), `Spiked` (4), `Retract` (3) | any | - |  |
| KRool (358) | **KRoolFlame**: `Burn` (4) | any | - | out of his gun, that he runs with |
| KRool (357) | **KRoolAir**: `Blow` (4) | any | - | that he draws in |
| KRoolShot321 (31) | **KRoolBarrel**: `Roll` (4) | any | - |  |
| KRoolGas326 (360) | **KRoolGas**: `Drift` (4) | `GAS` | - | blue, red and violet |
| DecorKroctreeSpray (140) | **KoreBeam**: `Rise` (8), `RiseLater` | `GAS` | - | half of it, seen in every other frame |
| KRoolDrop330 (356) | **KRoolFish**: `Fly` (6) | any | - |  |
| - (369) | **Shock**: `Burn` (8) | any | - | where a cannonball burst in his gun |
| CapturedDonkeyKong (247) | **DonkeyKong**: `Hang` (3), `Swing` (3), `Cheer` (7), `Drop` (3), `Stand` (3), `WindUp` (6), `Punch` (3), `Wave` (7) | any | - |  |
| CapturedDonkeyKong (248) | **DkRope**: `Long` (1) | any | - |  |
| RollingTire (373) | **RollingTire**: `Turn0` (1), `Turn1` (1), `Turn2` (1) | `GUN` | - |  |
| Screech (327) | **Screech**: `Fly` (12), `Turn` (2) | `COAT` | `SQUAWKS` |  |
| Screech (188) | **RaceLights**: `Dark` (1), `One` (1), `Two` (1), `Go` (1) | `KROOL` | - | traffic lights |
| Screech (153) | **RaceFlag**: `First` (1), `Second` (1) | `GUN` | - | which place |
<!-- end of names -->

## How a picture is made

Each GBA colour is put into a word like "fur" or "skin", which each palette has or approximates; specks are dropped.
Then a search covers the picture with as few 8x16 sprites as it can, each in the palette that fits best, and no pixel is
drawn twice: the engine reverses the order of sprites every other frame, so overlapping ones would flicker. When more
sprites share a line than the group allows (`line`, mostly 6), the search is repeated with a higher price per sprite.

## Formats and space

* Frame headers are in bank `$20`, as the first game's, partly in place of Donkey Kong's. Bits 7 and 6 of the tile count
  say how long the entries of the sprite list are. Bit 7: three bytes, the third is `$80` + a fixed palette slot, or 0 for
  the object's palette. Bit 6: two bytes, in the object's palette. Both: two bytes, always in Diddy's slot; the first
  game's Diddy frames have this, because he is in Donkey Kong's place now.
* Tiles and sprite lists fill the banks `$16`, `$17`, `$1C`-`$1F`, `$3B`-`$3F`, `$ED`-`$EF`, `$F4`, `$7E`, `$7F`, `$A4`, `$A5`.
* Neek, Klomp, Kaboing and Flitter are shaded the way the first game shades its Kritters (`scales=` in the table, `scaly()` in
  `sprites_lib.py`): no dark line around them, the edge is the middle colour, the folds are dark, and the light breaks
  up into small specks like scales. So are Rattly and Squitter, each with a single palette of three colours as
  the first game's animals have. Squawks has two: golden beak and feet, green for the rest.
* The other converted enemies and animals get a dark outline of one pixel (`outline=True` in the table, `outline()` in
  `sprites_lib.py`), like the first game's sprites: the GBA drawings have none and would melt into a GBC background. Not
  Krow, who is dark himself; the sprites for his outline would cost his claws their colour.
* Hitboxes 83 and up are in the free space of bank `$09` (`GetHitbox`). They are the GBA's `gHitboxDefs`, 5/6 as wide: that
  is how the first game's boxes compare with the GBA's. The Kongs have the first game's Diddy boxes.
* Bank 0 has room for few hooks: `dkc2/sprites_home.inc`. **Nothing in banks 0, 4, 9 or `$20` may move**: the first game's
  code has addresses there as plain numbers (interrupt handlers, song tables, `LevelTable` and more).

## Limits

* The hardware shows 10 sprites on a line, 40 in all. No frame has more than 10 on a line by itself; two Kongs and an enemy
  together can, and then they flicker, because the engine reverses the order every frame. The Kong himself does not
  ([`speed.md`](speed.md)).
* Sprites per frame: Dixie 4-10, small enemies 4-11, Klomp and Klobber 8-14, Kruncha 7-15, Krow 14-18, Kannon 15-18; the first
  game's Klump has 10-14 and its Krusha 9-12.
* Space: 203 of 272 KB, 819 of 1383 frame headers.
* When the 1383 are used up, headers go to bank `$BF` (`HEADER_BANK_2`, `frames_3.inc`): bit 15 of such a frame's address is
  set, and `Dkc2_MapHeaderBank` in bank 0 picks the bank. In a script bit 15 means a command, but none has bit 14 set as well,
  so `AnimateObject` tells the two apart. Neither the scripts nor the handlers see a difference.
* Sprites of the worlds from 4 on stand in `dkc2/tools/sprites_world4.py` and so on, which `sprites_table.py` takes in.
* Guessed hitboxes: Puftup, Squitter and `KONG_TEAM`.
* Not seen in the game: the palettes of the boss levels, and the star barrel and an opening DK barrel since they
  have the first game's pictures again.
