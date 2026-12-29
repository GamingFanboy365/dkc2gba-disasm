# Sprites of the DKC2 version

`dkc2/tools/sprites_convert.py` makes frames, animation scripts, hitboxes and object palettes for the engine out of the
GBA ROM's sprite banks. What becomes of what is written by hand in `dkc2/tools/sprites_table.py`: colours, frame numbers,
speeds, hitboxes. `make dkc2-sprites-preview` draws every script beside the GBA original (`build/preview/sprites/`).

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

## Palettes

Slots 0-3 hold the same four palettes in every level: `YELLOW`, `RED`, `PINK`, `FUR`. Every sprite of a DKC2 frame can use
them, whatever the object's `OBJ_PALETTE` is, so a barrel costs no slot. Things in other colours have one palette of their
own in the table below, which must be the object's `OBJ_PALETTE`. For groups with "any" use `PAL_DKC2_YELLOW`, which is
never loaded a second time. **Four slots are left**, so at most four of the other palettes can be on the screen at once.

| Palette | Used by |
|---|---|
| `GREY` | Neek, Puftup, Kannon, cannonball, Krow, his egg and chicks, Rambi, hook, smoke, splash |
| `GREEN` | Klomp, Klobber, Klinger, Squawks, Rattly, green balloon |
| `BLUE` | Zinger's wings, Flitter, Flotsam, level target, blue balloon |
| `TEAL`, `VIOLET`, `SEA` | Kruncha; Click-Clack; Enguarde |

## The player

The scripts have the engine's names: `Anim_DK_*` is Diddy, `Anim_Diddy_*` is Dixie (`dkc2/sprites_scripts.asm`), so the
tables of bank `$09` are as before. While something is carried, `OBJ_ANIM_WORD` follows the hands (x in the low byte, y in
the high byte), as in the first game. The new moves are chosen in `dkc2/kongs_anims.inc`; `HeliSpin` is Dixie's only,
`Cartwheel` is Diddy's `Roll`. The lengths of `Roll`, `PickUp`, `PutDown`, `Throw` and `TeamThrow` fit the times in
`dkc2/kongs_consts.inc`: change both together, or the barrel jumps when it is let go.

**Two Kongs.** `TeamIdle`, `TeamWalk`, `TeamJump` and `TeamThrow` show the leader alone. The partner is an object of his
own `TEAM_HEIGHT` above, with `OnShoulders`, whose frames are 22 pixels lower than on the GBA for that reason; on his way
he has `Thrown`, on the ground `Dizzy`. Kong frames only use the fixed palettes, so his `OBJ_PALETTE` does not matter.

**Partner icon.** The small DK barrel in the corner is `PARTNER_ICON` in `sprites_table.py`: tiles `$7C`-`$7F` of bank `$41`.

Not used by any state yet: `TeamUp`, `Land`, `HardFall`, `RopesTurn/Hang/Climb` (between two ropes), `HookHang`, `HeldUp`,
`SkullCart`. They were looked at by starting them on the standing player; whether `HookHang` meets a hook was not checked.

## The first game's own objects

In bank `$04` the scripts of barrels, DK barrels, TNT barrels, their splinters and smoke and the star barrel jump to DKC2's
(`DKBarrel_Open` in bank `$0A` has the palette for it), so these objects of the engine already look right. Everything else
the first game has still looks like the first game's until an object uses the names below: animal crate, enemies, bananas,
letters, balloons, tokens, tyres, barrel cannons, Expresso, Winky, and the sparkle of the star barrel.

## All names

The number in brackets is how many frames a script has that none before it has.

<!-- names -->
| GBA class (bank) | Group: scripts (frames) | Palette | Hitbox | Notes |
|---|---|---|---|---|
| PlayerKong (0) | **Diddy**: `Jump` (8), `Recoil`, `Bounce` (8), `Turn` (2), `RopeHang` (1), `RopeTurn` (3), `RopeClimbUp` (12), `RopeSlideDown`, `RopesTurn` (6), `RopesHang` (1), `RopesClimb` (7), `HookHang` (10), `Hang`, `InBarrel`, `HardFall` (2), `Idle` (21), `Walk` (16), `Run` (13), `Roll` (13), `RollOn`, `ArmsOut` (1), `Fall`, `Land` (3), `Teeter` (8), `Hurt` (16), `PickUp` (6), `PutDown`, `Throw` (10), `CarryWalk` (8), `Carry` (2), `CarryJump` (1), `Crouch` (9), `StandUp`, `Swim` (8), `SwimStroke`, `SwimDash` (2), `Crawl` (2), `CrawlStop`, `BarrelRide`, `HandSlap`, `Win` (11), `Lose`, `Dizzy` (6), `SkullCart`, `HeldUp` (8), `TeamUp` (4), `TeamIdle` (2), `TeamWalk` (8), `TeamJump`, `TeamThrow` (4), `Thrown`, `OnShoulders` (7) | any | `KONG`, `KONG_ROLL`, `KONG_ROPE`, `KONG_CARRY`, `KONG_CROUCH`, `KONG_SWIM`, `KONG_TEAM` |  |
| PlayerKong (1) | **Dixie**: `Jump` (8), `Recoil`, `Bounce` (8), `Turn` (2), `RopeHang` (1), `RopeTurn` (3), `RopeClimbUp` (12), `RopeSlideDown`, `RopesTurn` (6), `RopesHang` (1), `RopesClimb` (7), `HookHang` (10), `Hang`, `InBarrel`, `HardFall` (2), `Idle` (11), `Walk` (16), `Run` (16), `Roll` (13), `RollOn`, `ArmsOut` (1), `Fall`, `Land` (3), `Teeter` (8), `Hurt` (13), `HeliSpin` (12), `PickUp` (11), `PutDown`, `Throw` (12), `CarryWalk` (8), `Carry` (2), `CarryJump`, `Crouch` (7), `StandUp`, `Swim` (8), `SwimStroke`, `SwimDash` (2), `Crawl`, `CrawlStop`, `BarrelRide`, `HandSlap`, `Win` (14), `Lose` (3), `Dizzy` (3), `SkullCart`, `HeldUp` (8), `TeamUp` (4), `TeamIdle` (2), `TeamWalk` (8), `TeamJump`, `TeamThrow`, `Thrown`, `OnShoulders` (6) | any | `KONG`, `KONG_ROLL`, `KONG_ROPE`, `KONG_CARRY`, `KONG_CROUCH`, `KONG_SWIM`, `KONG_TEAM` |  |
| Neek (325) | **Neek**: `Walk` (8), `Turn` (3), `Defeated` (6) | `GREY` | `NEEK` |  |
| Klomp (317) | **Klomp**: `Walk` (9), `Turn` (3), `Defeated` (6) | `GREEN` | `KLOMP` |  |
| Klobber (315) | **Klobber**: `Hidden` (1), `PopOut` (11), `Run` (11), `Withdraw`, `Turn` (3), `Defeated` (1) | `GREEN` | `KLOBBER_HIDDEN`, `KLOBBER` |  |
| Kaboing (309) | **Kaboing**: `Wait` (3), `Launch` (8), `Airborne`, `Land` (5), `Turn` (2), `Defeated` (5) | any | `KABOING` |  |
| Kruncha (320) | **Kruncha**: `Walk` (11), `Turn` (2), `GetAngry` (10), `Defeated` (6) | `TEAL` | `KRUNCHA` |  |
| ClickClack (307) | **ClickClack**: `Walk` (8), `Turn` (2), `FlipOver` (8), `Dropped` (8), `Held`, `Defeated` | `VIOLET` | `CLICKCLACK` |  |
| Klinger (313) | **Klinger**: `Climb` (8), `SlideDown` (8), `Defeated` (4) | `GREEN` | `KLINGER` |  |
| Zinger (330) | **Zinger**: `Fly` (8), `Turn` (2), `Defeated` (5) | `BLUE` | `ZINGER` |  |
| Flitter (306) | **Flitter**: `Fly` (8), `Turn` (8), `Defeated` (8) | `BLUE` | `FLITTER` |  |
| Flotsam (308) | **Flotsam**: `Swim` (6), `Turn` (8), `Defeated` (4) | `BLUE` | `FLOTSAM` |  |
| Lockjaw (323) | **Lockjaw**: `Swim` (6), `Turn` (7), `BackUp` (3), `Lunge` (5), `Defeated` (1) | any | `LOCKJAW` |  |
| Shuri (328) | **Shuri**: `Wait` (8), `Fly` (7), `Defeated` (1) | any | `SHURI` |  |
| Puftup (326) | **Puftup**: `Swim` (7), `Turn` (6), `Inflate` (7), `Deflate`, `Burst`, `Defeated` (4), `Spine` (8) | `GREY` | `PUFTUP`, `PUFTUP_BIG`, `PUFTUP_SPINE` |  |
| Kannon (311) | **Kannon**: `Idle` (3), `FireBall` (6), `IdleBarrel` (1), `FireBarrel` (4), `Recoil` (2), `Defeated` (6) | `GREY` | `KANNON` |  |
| KannonBall (227) | **Cannonball**: `Fly` (8), `Spikes` (7) | `GREY` | `CANNONBALL` |  |
| Krow (362) | **Krow**: `Fly` (12), `Hold` (3), `Dive` (6), `Lie` (2), `Defeated` | `GREY` | `KROW` |  |
| KrowEgg (228) | **KrowEgg**: `Turn` (8), `Still`, `Crack` (5), `Shell` (8), `Twigs` (6) | `GREY` | `EGG` |  |
| MiniNecky (324) | **MiniNecky**: `FlyIn` (6), `BackUp` (4), `Swoop` (8), `Defeated` (5) | `GREY` | `MININECKY` |  |
| Barrel (31) | **Barrel**: `Stand` (1), `PickUp` (4), `Held`, `PutDown`, `Roll` (8), `Tumble` (7) | any | `BARREL` |  |
| DkBarrel17 (31) | **DkBarrel**: `Stand` (1), `Blink` (1), `PickUp` (4), `Held`, `PutDown`, `Roll` (8), `Burst` (8) | any | `BARREL` |  |
| TntBarrel (37) | **TntBarrel**: `Stand` (1), `PickUp` (4), `Held`, `PutDown` | any | `BARREL` |  |
| Crate (33) | **Crate**: `Stand` (1), `PickUp` (3), `Held`, `PutDown` | any | `CRATE` |  |
| TreasureChest (34) | **Chest**: `Stand` (1) | any | `CHEST` |  |
| AnimalCrate (260) | **AnimalCrate**: `Rambi` (1), `Enguarde` (1), `Squawks` (1), `Rattly` (1), `Squitter` (1), `Break` (1) | any | `ANIMALCRATE` |  |
| BonusBarrel (44) | **BonusBarrel**: `Stand` (1), `LetterBurst` (5) | any | `CANNON` |  |
| WarpBarrel (44) | **WarpBarrel**: `Stand` (1) | any | `CANNON` |  |
| BarrelCannon (44) | **BarrelCannon**: `Turn` (16) | any | `CANNON` | frame n + 1 points n * 22.5 degrees clockwise from up |
| AutoFireBarrel (43) | **AutoBarrel**: `Turn` (16) | any | `CANNON` | fires at once; frames as BarrelCannon |
| ArrowBarrel (259) | **ArrowBarrel**: `Up` (1), `UpRight` (1), `Right` (1), `DownRight` (1), `Down` (1) | any | `ARROW` | flip the object for the directions to the left |
| StarBarrel (30) | **StarBarrel**: `Turn` (8) | any | `STARBARREL` |  |
| InvincibilityBarrel (269) | **InvincibilityBarrel**: `Stand` (1) | any | `CANNON` |  |
| - (29) | **Debris**: `A` (8), `B` (8), `C` (8) | any | - | splinters of a barrel or crate |
| KongCannon (297) | **KongCannon**: `Stand` (1) | `GREY` | `KONGCANNON` |  |
| NoAnimalSign (266) | **NoAnimalSign**: `Rambi` (1), `Enguarde` (1), `Squawks` (1), `Rattly` (1), `Squitter` (1) | any | - |  |
| Banana (22) | **Banana**: `Spin` (8) | any | `BANANA` |  |
| BananaBunchPickup (23) | **BananaBunch**: `Spin` (6) | any | `BUNCH` |  |
| KongLetter (20) | **KongLetter**: `K` (8), `O` (8), `N` (8), `G` (8) | any | `LETTER` |  |
| BananaCoin (294) | **BananaCoin**: `Spin` (8) | any | `BANANACOIN` |  |
| Kremkoin (294) | **Kremkoin**: `Spin` (8), `Taken` (1) | any | `KREMKOIN` |  |
| DkCoin (294) | **DkCoin**: `Spin` (8), `Taken` (1) | any | `DKCOIN` |  |
| GoldenFeather (232) | **GoldenFeather**: `Float` (8) | any | `FEATHER` |  |
| ExtraLifeBalloon (18) | **BalloonRed**: `Float` (8) | any | `BALLOON` |  |
| ExtraLifeBalloon (18) | **BalloonGreen**: `Float` (8) | `GREEN` | `BALLOON` |  |
| ExtraLifeBalloon (18) | **BalloonBlue**: `Float` (8) | `BLUE` | `BALLOON` |  |
| BonusStar (296) | **BonusStar**: `Spin` (8) | any | `BANANA` |  |
| LevelTarget (245) | **LevelTarget**: `Plate` (1), `Hit` (1), `Pole` (1) | `BLUE` | `TARGET` |  |
| Hook (45) | **Hook**: `Hang` (1) | `GREY` | `HOOK` |  |
| Rambi (7) | **Rambi**: `Idle` (6), `Walk` (8) | `GREY` | `RAMBI` | without a rider |
| Rambi (0) | **RambiDiddy**: `Idle` (5), `Walk` (8), `Charge`, `Turn` (2), `Jump` (4), `Fall` (3), `InAir`, `Land` (2), `Attack` (5) | `GREY` | `RAMBI` |  |
| Rambi (1) | **RambiDixie**: `Idle` (5), `Walk` (8), `Charge`, `Turn` (2), `Jump` (4), `Fall` (3), `InAir`, `Land` (2), `Attack` (5) | `GREY` | `RAMBI` |  |
| Enguarde (9) | **Enguarde**: `Swim` (8) | `SEA` | `ENGUARDE` | without a rider |
| Enguarde (0) | **EnguardeDiddy**: `Swim` (8), `Attack` (6), `Turn` (4) | `SEA` | `ENGUARDE` |  |
| Enguarde (1) | **EnguardeDixie**: `Swim` (8), `Attack` (6), `Turn` (4) | `SEA` | `ENGUARDE` |  |
| Squawks (10) | **Squawks**: `Fly` (7), `Stand` (5), `Turn` (2) | `GREEN` | `SQUAWKS` |  |
| SquawksEgg (11) | **SquawksEgg**: `Fly` (8) | any | `SQUAWKSEGG` |  |
| Rattly (8) | **Rattly**: `Idle` (5), `Hop` (2), `Jump` (2), `Land` (1), `Charge` | `GREEN` | `RATTLY` |  |
| - (28) | **Smoke**: `Puff` (8) | `GREY` | - |  |
| - (28) | **Dust**: `Puff` (8) | any | - | smoke for any object: where a barrel breaks |
| TntBarrel (38) | **Explosion**: `Burst` (8) | any | - |  |
| - (40) | **Hit**: `Burst` (6) | any | - | where a hit lands |
| - (375) | **Splash**: `Up` (8) | `GREY` | - | water |
<!-- end of names -->

## How a picture is made smaller

A GBC pixel covers 1.5 x 1.5 GBA pixels. The GBA colours that fall into it vote, weighted by area and by how much a colour
matters (dark outlines and eyes more), and the colour is put into words like "fur" or "skin", which each palette has or
approximates. Thin lines that would break are joined. Then a search covers the picture with as few 8x16 sprites as it can,
each in the palette that fits best, and no pixel is drawn twice: the engine reverses the order of sprites every other
frame, so overlapping ones would flicker.

## Formats and space

* Frame headers are in bank `$20`, as the first game's, partly in place of its Kongs. Bit 7 of the tile count says that the
  sprite list has three bytes per sprite, bit 6 that it has two. The third byte is `$80` + a fixed palette slot, or 0 for
  the object's palette.
* Tiles and sprite lists fill the banks `$16`, `$17`, `$1C`-`$1F`, `$3B`-`$3F`, `$ED`-`$EF`, `$F4`.
* Hitboxes 83 and up are 2/3 of the GBA's `gHitboxDefs`, in the free space of bank `$09` (`GetHitbox`).
* Bank 0 has room for few hooks: `dkc2/sprites_home.inc`. **Nothing in banks 0, 4, 9 or `$20` may move**: the first game's
  code has addresses there as plain numbers (interrupt handlers, song tables, `LevelTable` and more).

## Limits

* The hardware shows 10 sprites on a line. Two Kongs on the ground beside each other and a row of bananas are more; the
  engine reverses the order every frame, so they flicker instead of missing for good.
* The space is nearly used up: 223 of 240 KB, 1314 of 1495 frame headers.
* Not seen in the game: the palettes of the boss levels, the star barrel, winning and losing in a bonus room.
