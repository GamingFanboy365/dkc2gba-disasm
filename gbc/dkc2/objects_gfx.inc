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
	gfx_enemy KABOING, Kaboing, Wait, Turn, YELLOW
	gfx KABOING_JUMP, Kaboing_Launch
	gfx KABOING_LAND, Kaboing_Land
	gfx_enemy CLICKCLACK, ClickClack, Walk, Turn, VIOLET
	gfx CLICKCLACK_BACK, ClickClack_FlipOver ; stays on its back
	gfx CLICKCLACK_HELD, ClickClack_Held
	gfx_enemy KLOBBER, Klobber, Run, Turn, GREEN
	gfx KLOBBER_POPOUT, Klobber_PopOut     ; 48 frames
	gfx KLOBBER_WITHDRAW, Klobber_Withdraw ; 48 frames
	gfx KLOBBER_BARREL, Klobber_Hidden
	gfx KLINGER_WALK, Klinger_Climb
	DEF OBJGFX_KLINGER_TURN EQUS "0"
	gfx KLINGER_DEFEATED, Klinger_Defeated
	DEF OBJGFX_KLINGER_PAL EQU PAL_DKC2_GREEN
	DEF OBJGFX_KLINGER_BOX EQU HITBOX_DKC2_KLINGER
	gfx KLINGER_SLIDE, Klinger_SlideDown
	gfx KLINGER_GRAB, Klinger_Climb
	gfx_enemy ZINGER, Zinger, Fly, Turn, BLUE
	gfx_enemy ZINGERRED, ZingerRed, Fly, Turn, BLUE
	gfx_enemy FLITTER, Flitter, Fly, Turn, BLUE
	gfx_enemy FLOTSAM, Flotsam, Swim, Turn, BLUE
	gfx_enemy LOCKJAW, Lockjaw, Swim, Turn, YELLOW
	gfx LOCKJAW_BACKUP, Lockjaw_BackUp
	gfx LOCKJAW_LUNGE, Lockjaw_Lunge
	gfx SHURI_WALK, Shuri_Fly
	DEF OBJGFX_SHURI_TURN EQUS "0"
	gfx SHURI_DEFEATED, Shuri_Defeated
	DEF OBJGFX_SHURI_PAL EQU PAL_DKC2_YELLOW
	DEF OBJGFX_SHURI_BOX EQU HITBOX_DKC2_SHURI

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
	gfx_item BUNCH, BananaBunch_Spin, YELLOW, BUNCH
	gfx_item BALLOONRED, BalloonRed_Float, YELLOW, BALLOON
	gfx_item BALLOONGREEN, BalloonGreen_Float, GREEN, BALLOON
	gfx_item BALLOONBLUE, BalloonBlue_Float, BLUE, BALLOON
	gfx_item LETTERK, KongLetter_K, YELLOW, LETTER
	gfx_item LETTERO, KongLetter_O, YELLOW, LETTER
	gfx_item LETTERN, KongLetter_N, YELLOW, LETTER
	gfx_item LETTERG, KongLetter_G, YELLOW, LETTER
	gfx_item TARGET, LevelTarget_Plate, BLUE, TARGET
	gfx TARGET_HIT, LevelTarget_Hit
	gfx TARGET_POLE, LevelTarget_Pole
	gfx_item CRATE, Crate_Stand, YELLOW, CRATE
	gfx CRATE_HELD, Crate_Held
	gfx_item CHEST, Chest_Stand, YELLOW, CHEST
	gfx_item CANNONBALL, Cannonball_Lie, GREY, CANNONBALL
	gfx_item BONUSBARREL, BonusBarrel_Stand, YELLOW, CANNON
	gfx_item WARPBARREL, WarpBarrel_Stand, YELLOW, CANNON
	gfx_item INVINCIBLE, InvincibilityBarrel_Stand, YELLOW, CANNON
	gfx_item KONGCANNON, KongCannon_Stand, GREY, KONGCANNON
	gfx_item HOOK, Hook_Hang, GREY, HOOK
	gfx_item CRATE_RAMBI, AnimalCrate_Rambi, YELLOW, ANIMALCRATE
	gfx_item CRATE_ENGUARDE, AnimalCrate_Enguarde, YELLOW, ANIMALCRATE
DEF OBJGFX_CANNON_PAL EQU PAL_DKC2_YELLOW

; one picture is enough for these
DEF OBJGFX_CRATE_RAMBI_FRAME    EQUS "Frame_Dkc2_AnimalCrate_Rambi_1"
DEF OBJGFX_CRATE_ENGUARDE_FRAME EQUS "Frame_Dkc2_AnimalCrate_Enguarde_1"
DEF OBJGFX_CRATE_BREAK          EQUS "Anim_Dkc2_AnimalCrate_Break"
DEF OBJGFX_HOOK_FRAME           EQUS "Frame_Dkc2_Hook_Hang_1"

; Sounds for wSFXQueue + 1. BUNCH and TARGET are DKC1's.
DEF OBJGFX_SFX_COIN     EQU SFX_DKC2_COIN + 1
DEF OBJGFX_SFX_KREMKOIN EQU SFX_DKC2_KREMKOIN
DEF OBJGFX_SFX_BUNCH    EQU $0a
DEF OBJGFX_SFX_TARGET   EQU $1d

ENDC
