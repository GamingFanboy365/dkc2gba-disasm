; Donkey Kong Country 2: every animation, frame, palette and hitbox the
; objects use, in one place. The names Anim_Dkc2_*, PAL_* and HITBOX_* are the
; sprite converter's (docs/sprites.md).
;
;   OBJGFX_x_WALK      animation script, loops
;   OBJGFX_x_TURN      flips the object with anim_xor_attr $20, ends in
;                      anim_clear_flag and a jump to the walk script;
;                      0 = the object is flipped at once
;   OBJGFX_x_DEFEATED  animation script while the enemy falls
;   OBJGFX_x_PAL       palette number (OBJ_PALETTE)
;   OBJGFX_x_BOX       hitbox number; the scripts set it as well

IF !DEF(OBJECTS_GFX_INC)
DEF OBJECTS_GFX_INC EQU 1

INCLUDE "dkc2/sprites.inc"

; gfx name, script
MACRO gfx
	DEF OBJGFX_\1 EQUS "Anim_Dkc2_\2"
ENDM
; gfx_enemy name, group, walk script, turn script, palette
MACRO gfx_enemy
	gfx \1_WALK, \2_\3
	gfx \1_TURN, \2_\4
	gfx \1_DEFEATED, \2_Defeated
	DEF OBJGFX_\1_PAL EQU PAL_DKC2_\5
	IF DEF(HITBOX_DKC2_\1)
		DEF OBJGFX_\1_BOX EQU HITBOX_DKC2_\1
	ENDC
ENDM

DEF OBJGFX_ZINGERRED_BOX EQU HITBOX_DKC2_ZINGER
	gfx_enemy NEEK, Neek, Walk, Turn, GREY
	gfx_enemy KLOMP, Klomp, Walk, Turn, GREEN
	gfx_enemy KRUNCHA, Kruncha, Walk, Turn, TEAL
	gfx KRUNCHA_GETANGRY, Kruncha_GetAngry ; 69 frames
	gfx KRUNCHA_ANGRY, Kruncha_Walk
	gfx_enemy KABOING, Kaboing, Wait, Turn, ORANGE
	gfx KABOING_JUMP, Kaboing_Launch
	gfx KABOING_LAND, Kaboing_Land
	gfx_enemy CLICKCLACK, ClickClack, Walk, Turn, VIOLET
	gfx CLICKCLACK_BACK, ClickClack_FlipOver ; stays on its back
	gfx CLICKCLACK_HELD, ClickClack_Held
	gfx_enemy KLOBBER, Klobber, Run, Turn, GREEN
	gfx KLOBBER_POPOUT, Klobber_PopOut     ; 48 frames
	gfx KLOBBER_WITHDRAW, Klobber_Withdraw ; 48 frames
	gfx KLOBBER_BARREL, Klobber_Hidden
	gfx_enemy KABOOM, Kaboom, Run, Turn, KABOOM
	gfx KABOOM_POPOUT, Kaboom_PopOut
	gfx KABOOM_WITHDRAW, Kaboom_Withdraw
	gfx KABOOM_BARREL, Kaboom_Hidden
	gfx TORCH_BURN, Torch_Burn
	DEF OBJGFX_TORCH_PAL EQU PAL_DKC2_YELLOW
	gfx MOTH_FLY, Moth_Fly
	DEF OBJGFX_MOTH_PAL EQU PAL_DKC2_BROWN
	gfx BIRD_ANIM, Bird_Fly
	gfx SPIDER_ANIM, Spider_Walk
	gfx BUTTERFLY_ANIM, Butterfly_Fly
	DEF OBJGFX_BARREL_CARRIED EQUS "Anim_Barrel_PickUp" ; DKC1's
	DEF OBJGFX_BARREL_PAL EQU $02
	gfx KLINGER_WALK, Klinger_Climb
	DEF OBJGFX_KLINGER_TURN EQUS "0"
	gfx KLINGER_DEFEATED, Klinger_Defeated
	DEF OBJGFX_KLINGER_PAL EQU PAL_DKC2_ORANGE
	DEF OBJGFX_KLINGER_BOX EQU HITBOX_DKC2_KLINGER
	gfx KLINGER_SLIDE, Klinger_SlideDown
	gfx KLINGER_GRAB, Klinger_Climb
	gfx_enemy ZINGER, Zinger, Fly, Turn, ZINGER
	gfx_enemy ZINGERRED, ZingerRed, Fly, Turn, ZINGERRED
	gfx_enemy FLITTER, Flitter, Fly, Turn, BLUE
	gfx_enemy FLOTSAM, Flotsam, Swim, Turn, BLUE
	gfx_enemy LOCKJAW, Lockjaw, Swim, Turn, ORANGE
	gfx LOCKJAW_BACKUP, Lockjaw_BackUp
	gfx LOCKJAW_LUNGE, Lockjaw_Lunge
	gfx SHURI_WALK, Shuri_Fly
	DEF OBJGFX_SHURI_TURN EQUS "0"
	gfx SHURI_DEFEATED, Shuri_Defeated
	DEF OBJGFX_SHURI_PAL EQU PAL_DKC2_ORANGE
	DEF OBJGFX_SHURI_BOX EQU HITBOX_DKC2_SHURI
	gfx_enemy KLAMPON, Klampon, Walk, Turn, BLUE
	gfx_enemy KROOK, Krook, Walk, Turn, KROOK
	gfx KROOK_STAND, Krook_Stand
	gfx KROOK_THROW, Krook_Throw ; 40 frames
	gfx KROOK_EMPTY, Krook_Empty
	gfx KROOK_CATCH, Krook_Catch ; 15 frames
	gfx KROOKHOOK_FLY, KrookHook_Fly
	DEF OBJGFX_KROOKHOOK_PAL EQU PAL_DKC2_KROOK
	gfx KROCKHEAD_WAIT, Krockhead_Wait
	gfx KROCKHEAD_BLINK, Krockhead_Blink
	gfx KROCKHEAD_RISE, Krockhead_Rise
	gfx KROCKHEAD_SINK, Krockhead_Sink
	gfx KROCKHEAD_SNAP, Krockhead_Snap
	gfx PUFTUP_WALK, Puftup_Swim
	DEF OBJGFX_PUFTUP_TURN EQUS "0"
	gfx PUFTUP_DEFEATED, Puftup_Defeated
	gfx PUFTUP_INFLATE, Puftup_Inflate
	gfx PUFTUP_DEFLATE, Puftup_Deflate
	DEF OBJGFX_PUFTUP_PAL EQU PAL_DKC2_GREY
	DEF OBJGFX_PUFTUP_BOX EQU HITBOX_DKC2_PUFTUP
	gfx KANNON_WALK, Kannon_Idle
	gfx KANNON_IDLEUP, Kannon_IdleBarrel
	DEF OBJGFX_KANNON_TURN EQUS "0"
	gfx KANNON_DEFEATED, Kannon_Defeated
	gfx KANNON_FIRE, Kannon_FireBall
	gfx KANNON_FIREUP, Kannon_FireBarrel
	DEF OBJGFX_KANNON_PAL EQU PAL_DKC2_GREY
	DEF OBJGFX_KANNON_BOX EQU HITBOX_DKC2_KANNON
	gfx KANNONBALL_ANIM, Cannonball_Fly
	DEF OBJGFX_KANNONBALL_PAL EQU PAL_DKC2_GREY
	DEF OBJGFX_KANNONBARREL_ANIM EQUS "Anim_Barrel_Roll" ; the first game's
	DEF OBJGFX_KANNONBARREL_PAL EQU $01

	gfx PUFTUP_BURST, Puftup_Burst
	gfx PUFTUP_SPINE, Puftup_Spine
	gfx SHURI_WAIT, Shuri_Wait
	DEF OBJGFX_SHURIRED_PAL EQU PAL_DKC2_PINK
	gfx_enemy KUTLASS, Kutlass, Walk, Turn, STEEL
	gfx KUTLASS_CHARGE, Kutlass_Charge
	gfx KUTLASS_WINDUP, Kutlass_WindUp ; 58 frames
	gfx KUTLASS_SWING, Kutlass_Swing   ; goes on with the struggle
	gfx_enemy SPINY, Spiny, Walk, Turn, ORANGE
	gfx_enemy KLOAK, Kloak, Glide, Turn, GREEN
	gfx KLOAK_THROW, Kloak_Throw       ; 17 pictures of 4 frames
	gfx GLIMMER_FOLLOW, Glimmer_Follow
	gfx GLIMMER_TURN, Glimmer_Turn
	DEF OBJGFX_GLIMMER_PAL EQU PAL_DKC2_ORANGE
	gfx FROG_WALK, Frog_Hop
	gfx FROG_TURN, Frog_Turn
	gfx FROG_DEFEATED, Frog_Hop
	DEF OBJGFX_FROG_PAL EQU PAL_DKC2_GREEN
	gfx KROCKBARREL_ANIM, KrockheadBarrel_Stand
	gfx KROCKBARREL_LIT, KrockheadBarrel_Lit
	DEF OBJGFX_KROCKBARREL_PAL EQU PAL_DKC2_GREEN
	gfx RATTLYBARREL_ANIM, RattlyBarrel_Stand
	DEF OBJGFX_RATTLYBARREL_PAL EQU PAL_DKC2_GREEN
	gfx RAMBIBARREL_ANIM, RambiBarrel_Stand
	DEF OBJGFX_RAMBIBARREL_PAL EQU PAL_DKC2_GREY
	gfx ENGUARDEBARREL_ANIM, EnguardeBarrel_Stand
	DEF OBJGFX_ENGUARDEBARREL_PAL EQU PAL_DKC2_BLUE
	gfx SQUAWKSBARREL_ANIM, SquawksBarrel_Stand
	DEF OBJGFX_SQUAWKSBARREL_PAL EQU PAL_DKC2_GREEN
	gfx SQUITTERBARREL_ANIM, SquitterBarrel_Stand
	DEF OBJGFX_SQUITTERBARREL_PAL EQU PAL_DKC2_SQUITTER
	gfx_enemy CAT, CatO9Tails, Sit, Turn, BLUE
	gfx CAT_LOOK, CatO9Tails_Look
	gfx CAT_SPINUP, CatO9Tails_SpinUp
	gfx CAT_SPINUPSLOWLY, CatO9Tails_SpinUpSlowly
	gfx CAT_SPIN, CatO9Tails_Spin
	gfx CAT_SLOW, CatO9Tails_Slow
	gfx PUFF_ANIM, Hit_Burst           ; 18 frames
	DEF OBJGFX_PUFF_PAL EQU PAL_DKC2_YELLOW

; gfx_item name, script, palette, hitbox
MACRO gfx_item
	gfx \1_ANIM, \2
	DEF OBJGFX_\1_PAL EQU PAL_DKC2_\3
	DEF OBJGFX_\1_BOX EQU HITBOX_DKC2_\4
ENDM

	gfx_item BANANACOIN, BananaCoin_Spin, YELLOW, BANANACOIN
	gfx_item KREMKOIN, Kremkoin_Spin, YELLOW, KREMKOIN
	gfx_item DKCOIN, DkCoin_Spin, YELLOW, DKCOIN
	gfx_item FEATHER, GoldenFeather_Float, YELLOW, FEATHER
	gfx_item TARGET, LevelTarget_Plate, BLUE, TARGET
	gfx TARGET_HIT, LevelTarget_Hit
	gfx TARGET_POLE, LevelTarget_Pole
	gfx_item CRATE, Crate_Stand, YELLOW, CRATE
	gfx CRATE_HELD, Crate_Held
	gfx_item CHEST, Chest_Stand, YELLOW, CHEST
	gfx_item CANNONBALL, Cannonball_Lie, GREY, CANNONBALL
	gfx_item BONUSBARREL, BonusBarrel_Stand, BURST, CANNON
	gfx_item WARPBARREL, WarpBarrel_Stand, BURST, CANNON
	gfx_item INVINCIBLE, InvincibilityBarrel_Stand, YELLOW, CANNON
	gfx_item KONGCANNON, KongCannon_Stand, GREY, KONGCANNON
	gfx_item HOOK, Hook_Hang, GREY, HOOK

	gfx CLAPPER_WAIT, Clapper_Wait
	gfx CLAPPER_CLAP, Clapper_Clap
	gfx CLAPPER_HIT, Clapper_Hit         ; 40 frames
	gfx CLAPPER_BLOW, Clapper_Blow       ; 28 frames
	gfx CLAPPER_RECOVER, Clapper_Recover
	gfx BALLOON_ANIM, Balloon_Float

	gfx SQUITTER_STAND, Squitter_Stand
	gfx SQUITTER_WALK, Squitter_Walk
	gfx SQUITTER_JUMP, Squitter_Jump
	gfx SQUITTER_SHOOT, Squitter_Shoot
	DEF OBJGFX_SQUITTER_PAL EQU PAL_DKC2_SQUITTER
	gfx WEB_FLY, SquitterWeb_Fly
	gfx WEB_BALL, SquitterWeb_Ball
	gfx WEB_PLATFORM, SquitterWeb_Platform
	gfx WEB_VANISH, SquitterWeb_Vanish
	DEF OBJGFX_WEB_PAL EQU PAL_DKC2_SQUITTER
	DEF OBJGFX_WEB_BOX EQU HITBOX_DKC2_SQUAWKSEGG
	gfx RATTLY_IDLE, Rattly_Idle
	gfx RATTLY_HOP, Rattly_Hop
	gfx RATTLY_JUMP, Rattly_Jump
	gfx RATTLY_CHARGE, Rattly_Charge
	DEF OBJGFX_RATTLY_PAL EQU PAL_DKC2_RATTLY
	gfx SQUAWKSEGG_ANIM, SquawksEgg_Fly
	DEF OBJGFX_SQUAWKSEGG_PAL EQU PAL_DKC2_YELLOW
	gfx CRATE_SQUITTER, AnimalCrate_Squitter
	gfx CRATE_RATTLY, AnimalCrate_Rattly
	gfx CRATE_SQUAWKS, AnimalCrate_Squawks
	gfx CRATE_OPEN, AnimalCrate_Open
	DEF OBJGFX_ANIMALCRATE_PAL EQU PAL_DKC2_YELLOW
	DEF OBJGFX_ANIMALCRATE_BOX EQU $0a ; the first game's crate
	DEF OBJGFX_SIGN_PAL EQU PAL_DKC2_BRIGHT

	gfx KROW_FLY, Krow_Fly
	gfx KROW_DEFEATED, Krow_Defeated
	gfx KROW_LIE, Krow_Lie
	DEF OBJGFX_KROW_PAL EQU PAL_DKC2_GREY
	DEF OBJGFX_KROW_BOX EQU HITBOX_DKC2_KROW
	DEF OBJGFX_KROW_LIES EQU 12 ; how far his position is above the ground then
	gfx_item EGG, KrowEgg_Still, GREY, EGG
	gfx EGG_STILL, KrowEgg_Still
	gfx EGG_TURN, KrowEgg_Turn
	gfx EGG_CRACK, KrowEgg_Crack ; 25 frames
	gfx EGG_SHELL, KrowEgg_Shell
	gfx EGG_TWIGS, KrowEgg_Twigs

; ---- as in the first game: its pictures, palettes and hitboxes. Its letters,
; balloons, bunches, animal crates and barrels are its own objects altogether.
DEF OBJGFX_BUNCH_ANIM EQUS "Anim_StompBonus_Bananas_1"
DEF OBJGFX_BUNCH_PAL EQU $00
DEF OBJGFX_BALLOONRED_ANIM EQUS "Anim_ExtraLifeBalloon_1"
DEF OBJGFX_BALLOONRED_PAL EQU $04
DEF OBJGFX_LETTERG_ANIM EQUS "Anim_Dkc2_PrizeLetterG" ; does not turn
DEF OBJGFX_LETTERG_PAL EQU $00
DEF OBJGFX_MININECKY_WALK EQUS "Anim_MiniNecky_1"
DEF OBJGFX_MININECKY_TURN EQUS "0"
DEF OBJGFX_MININECKY_DEFEATED EQUS "Anim_MiniNecky_1"
DEF OBJGFX_MININECKY_PAL EQU $07
DEF OBJGFX_MININECKY_BOX EQU $34
DEF OBJGFX_SQUAWKS_ANIM EQUS "Anim_Dkc2_Squawks_Fly"
DEF OBJGFX_SQUAWKS_SHOOT EQUS "Anim_Dkc2_Squawks_Shoot"
DEF OBJGFX_SQUAWKS_PAL EQU PAL_DKC2_SQUAWKS
DEF OBJGFX_SQUAWKSPURPLE_PAL EQU PAL_DKC2_PURPLE
DEF OBJGFX_CANNON_PAL EQU $01
DEF OBJGFX_CANNON_BOX EQU $45

; Kleever and his hand are shown picture by picture
MACRO kleever_frames
FOR I, 1, 17
	dw Frame_Dkc2_Kleever_Slash_{d:I}
ENDR
FOR I, 1, 4
	dw Frame_Dkc2_Kleever_Turn_{d:I}
ENDR
ENDM
MACRO kleever_hand_frames ; 0-3 sways, 4-11 throws
FOR I, 1, 5
	dw Frame_Dkc2_KleeverHand_Sway_{d:I}
ENDR
FOR I, 1, 9
	dw Frame_Dkc2_KleeverHand_Throw_{d:I}
ENDR
ENDM
MACRO kleever_shards
	dw Anim_Dkc2_KleeverShard_A, Anim_Dkc2_KleeverShard_B, Anim_Dkc2_KleeverShard_C, Anim_Dkc2_KleeverShard_D
ENDM
DEF OBJGFX_KLEEVER_FRAME     EQUS "Frame_Dkc2_Kleever_Slash_6"
DEF OBJGFX_KLEEVERHAND_FRAME EQUS "Frame_Dkc2_KleeverHand_Sway_1"
DEF OBJGFX_KLEEVER_PAL       EQU PAL_DKC2_VIOLET
DEF OBJGFX_KLEEVER_BOXES     EQU HITBOX_DKC2_KLEEVER_0 ; 14, by picture
DEF OBJGFX_KLEEVERFIRE_PAL   EQU PAL_DKC2_ORANGE
DEF OBJGFX_KLEEVERFIRE_BOX   EQU HITBOX_DKC2_KLEEVER_FIRE
	gfx KLEEVER_HILT, KleeverShard_Hilt
	gfx KLEEVER_LAVA, KleeverLava_Splash
	gfx KLEEVER_EMBERS_SLOW, KleeverEmbers_Slow ; 88 frames
	gfx KLEEVER_EMBERS_FAST, KleeverEmbers_Fast ; 40 frames
	gfx KLEEVERFIRE_FLY, KleeverFire_Fly
	gfx KLEEVERFIRE_BURST, KleeverFire_Burst ; 32 frames

MACRO turnbarrel_digits ; 1 to 5
FOR I, 1, 6
	dw Frame_Dkc2_BarrelSign_Digit_{d:I}
ENDR
ENDM

; one after the other: Dkc2_Steam shows them without a script
MACRO steam_frames
FOR I, 1, 9
	dw Frame_Dkc2_Steam_Low_{d:I}, Frame_Dkc2_Steam_High_{d:I}
ENDR
ENDM
; one picture is enough
DEF OBJGFX_HOOK_FRAME           EQUS "Frame_Dkc2_Hook_Hang_1"

; Sounds for wSFXQueue + 1. BUNCH and TARGET are DKC1's.
; Kudgel; the times are frames of the scripts
	gfx KUDGEL_RAISE, Kudgel_Raise
	gfx KUDGEL_HOP, Kudgel_Hop
	gfx KUDGEL_FALLS, Kudgel_Drop
	gfx KUDGEL_LANDED, Kudgel_Landed
	gfx KUDGEL_SWING, Kudgel_Swing
	gfx KUDGEL_KNOCKED, Kudgel_Knocked
	gfx KUDGEL_FALL, Kudgel_Fall
DEF OBJGFX_KUDGEL_LANDED_TIME EQU 8
DEF OBJGFX_KUDGEL_PAL EQU PAL_DKC2_GREY
DEF OBJGFX_KUDGEL_BOX EQU HITBOX_DKC2_KUDGEL
DEF OBJGFX_KUDGEL_MASK EQU $04
DEF OBJGFX_KUDGEL_DUST EQUS "OBJGFX_PUFF_ANIM"
DEF OBJGFX_KUDGEL_DUST_PAL EQU OBJGFX_PUFF_PAL
DEF OBJGFX_KUDGEL_DUST_TIME EQU 18

; Kreepy Krow
	gfx KACKLE_FLOAT, Kackle_Float
	gfx KACKLE_LAUGH, Kackle_Laugh
	gfx KACKLETAIL_FLOAT, KackleTail_Float
	gfx KACKLETAIL_LAUGH, KackleTail_Laugh
	gfx GATE_FRONT, Gate_FrontSwing
	gfx GATE_BACK, Gate_BackSwing
DEF OBJGFX_KACKLECAP_PAL EQU PAL_DKC2_BLUE
DEF OBJGFX_KACKLECAP_FRAME EQUS "Frame_Dkc2_KackleCap_Stay_1"
	gfx KREEPY_FLY, KreepyKrow_Fly
	gfx KREEPY_LAUGH, KreepyKrow_Laugh
	gfx KREEPY_TURN, KreepyKrow_Turn
	gfx SPARKLE, Sparkle_Turn
DEF OBJGFX_KREEPY_PAL EQU PAL_DKC2_GHOST
DEF OBJGFX_KREEPY_LAUGH_TIME EQU 24
DEF OBJGFX_KREEPY_TURN_TIME EQU 12

	gfx HONEYFACE_HIDDEN, HoneyFace_Hidden
	gfx HONEYFACE_PEEK, HoneyFace_Peek
	gfx HONEYFACE_EMERGE, HoneyFace_Emerge
	gfx HONEYFACE_RETREAT, HoneyFace_Retreat
	gfx HONEYLARVA, HoneyLarva_Wriggle
DEF OBJGFX_HONEYFACE_PAL EQU PAL_DKC2_YELLOW
DEF OBJGFX_HONEYLARVA_PAL EQU PAL_DKC2_BROWN

; King Zing; as a small one he is a Zinger
	gfx KINGZING_FLY, KingZing_Fly
	gfx KINGZING_TURN, KingZing_Turn
	gfx KINGZING_HIT, KingZing_Hit
	gfx KINGZING_RECOVER, KingZing_Recover
DEF OBJGFX_KINGZING_HIT_TIME EQU 26
DEF OBJGFX_KINGZING_RECOVER_TIME EQU 16
DEF OBJGFX_KINGZING_STING_BOX EQU HITBOX_DKC2_KINGZING_STING
FOR I, 8
	DEF J = I + 1
	DEF OBJGFX_KINGZINGSHOT_{d:I} EQUS "Frame_Dkc2_KingZingShot_Fly_{d:J}"
ENDR
DEF OBJGFX_RACEPLACE_PAL EQU PAL_DKC2_GREY
DEF OBJGFX_KINGZINGSHOT_PAL EQU PAL_DKC2_GREY
DEF OBJGFX_KINGZINGSHOT_BOX EQU HITBOX_DKC2_KINGZING_SHOT

DEF OBJGFX_SFX_COIN     EQU SFX_DKC2_COIN + 1
DEF OBJGFX_SFX_KREMKOIN EQU SFX_DKC2_KREMKOIN
DEF OBJGFX_SFX_BUNCH    EQU $0a
DEF OBJGFX_SFX_TARGET   EQU $1d
DEF OBJGFX_SFX_KROW_HIT   EQU $3c
DEF OBJGFX_SFX_EGG        EQU $1d
; for wSFXQueue + 3
DEF OBJGFX_SFX_EGG_BREAKS EQU $12
DEF OBJGFX_SFX_THUD       EQU $16
; Kleever's; _CH = channel less 1
DEF OBJGFX_SFX_KLEEVER_BREAKS EQU $12
DEF OBJGFX_SFX_HOOK       EQU $1d
DEF OBJGFX_SFX_LAVA       EQU SFX_DKC2_SPLASH
DEF OBJGFX_SFX_LAVA_CH    EQU SFX_DKC2_SPLASH_CH - 1
DEF OBJGFX_SFX_KUDGEL_LANDS EQU $16
DEF OBJGFX_SFX_KUDGEL_LANDS_CH EQU 1
DEF OBJGFX_SFX_KUDGEL_GONE EQU $14
DEF OBJGFX_SFX_KUDGEL_GONE_CH EQU 3
DEF OBJGFX_SFX_SLASH      EQU SFX_DKC2_THROW
DEF OBJGFX_SFX_SLASH_CH   EQU SFX_DKC2_THROW_CH - 1
DEF OBJGFX_SFX_FIRE       EQU SFX_DKC2_TWIRL
DEF OBJGFX_SFX_FIRE_CH    EQU SFX_DKC2_TWIRL_CH - 1

; Krem Quay's
DEF OBJGFX_SFX_CHARGE     EQU SFX_DKC2_TWIRL
DEF OBJGFX_SFX_CHARGE_CH  EQU SFX_DKC2_TWIRL_CH - 1
DEF OBJGFX_SFX_BURST      EQU $12
DEF OBJGFX_SFX_BURST_CH   EQU 3
DEF OBJGFX_SFX_CALL       EQU SFX_DKC2_CALL
DEF OBJGFX_SFX_CALL_CH    EQU SFX_DKC2_CALL_CH - 1
DEF OBJGFX_SFX_LAUGH      EQU SFX_DKC2_CALL
DEF OBJGFX_SFX_LAUGH_CH   EQU SFX_DKC2_CALL_CH - 1
DEF OBJGFX_SFX_THROWN_EGG EQU SFX_DKC2_THROW
DEF OBJGFX_SFX_THROWN_EGG_CH EQU SFX_DKC2_THROW_CH - 1
DEF OBJGFX_SFX_TICK       EQU SFX_DKC2_TICK
DEF OBJGFX_SFX_GATE       EQU $16
DEF OBJGFX_SFX_GATE_CH    EQU 1
DEF OBJGFX_SFX_TICK_CH    EQU SFX_DKC2_TICK_CH - 1

ENDC
