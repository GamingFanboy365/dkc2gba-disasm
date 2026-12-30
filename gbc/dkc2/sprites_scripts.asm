; Animation scripts of DKC2: a second script bank beside $04. The address of a script in this bank has bit 15 set
; (AnimateObject takes it as the sign to map this bank), so Anim_Dkc2_* labels can be used wherever a script of the
; first game can: in OBJ_ANIM, obj_word and anim_jump.
INCLUDE "include/common.inc"
INCLUDE "dkc2/sprites.inc"

SECTION "DKC2 animation scripts", ROMX[$4000], BANK[BANK_DKC2_ANIMS]

	db BANK_DKC2_ANIMS ; bank number, as in every bank with code or scripts

INCLUDE "build/gen/sprites/anims.inc"


; The player's scripts have the names of the first game: Diddy is in Donkey Kong's place, Dixie in Diddy's.
; same_script engine name, DKC2 name
MACRO same_script
	DEF Anim_\1 EQU Anim_Dkc2_\2
	EXPORT Anim_\1
ENDM

; kong_scripts name, ...: Anim_DK_<name> and Anim_Diddy_<name>
MACRO kong_scripts
	REPT _NARG
		same_script DK_\1, Diddy_\1
		same_script Diddy_\1, Dixie_\1
		SHIFT
	ENDR
ENDM

	kong_scripts Idle, Walk, Run, Roll, RollOn, ArmsOut, Jump, Fall, Turn, Hurt, Recoil, Bounce
	kong_scripts PickUp, PutDown, Throw, CarryWalk, Carry, CarryJump, RopeHang, RopeTurn, RopeClimbUp, RopeSlideDown
	kong_scripts Swim, SwimStroke, Crouch, StandUp, Crawl, CrawlStop, BarrelRide, HandSlap

	; Diddy's roll is a cartwheel in DKC2: the scripts under that name as well
	DEF Anim_Dkc2_Diddy_Cartwheel EQU Anim_Dkc2_Diddy_Roll
	DEF Anim_Dkc2_Diddy_CartwheelOn EQU Anim_Dkc2_Diddy_RollOn
	EXPORT Anim_Dkc2_Diddy_Cartwheel, Anim_Dkc2_Diddy_CartwheelOn

	; the end of a bonus level or stage: 1 and 7 won, 3 and 5 lost. Diddy's are the first game's, in bank $04
	same_script Player_ExitAfterJingle_5, Dixie_Lose
	same_script Player_ExitAfterJingle_7, Dixie_Win

; The cannonball that is carried and thrown does not turn (objects_main.asm).
AnimData_Dkc2_Cannonball_Lie:
	DEF Anim_Dkc2_Cannonball_Lie EQU AnimData_Dkc2_Cannonball_Lie + $8000
	EXPORT Anim_Dkc2_Cannonball_Lie
	anim_hitbox HITBOX_DKC2_CANNONBALL
.loop:
	anim_frame Frame_Dkc2_Cannonball_Fly_1
	anim_jump .loop + $8000

; The first game's letter G has no script: this one is for the level target.
AnimData_Dkc2_PrizeLetterG:
	DEF Anim_Dkc2_PrizeLetterG EQU AnimData_Dkc2_PrizeLetterG + $8000
	EXPORT Anim_Dkc2_PrizeLetterG
.loop:
	anim_frame Frame_Letter_G
	anim_jump .loop + $8000

; Enguarde draws back and shoots ahead: the first game's pictures in Donkey Kong Land 2's order
AnimData_Dkc2_Enguarde_Charge:
	DEF Anim_Dkc2_Enguarde_Charge EQU AnimData_Dkc2_Enguarde_Charge + $8000
	EXPORT Anim_Dkc2_Enguarde_Charge
	anim_speed 3
.loop:
	anim_frame Frame_PlayerEnguarde_Stab_1
	anim_frame Frame_PlayerEnguarde_Stab_2
	anim_frame Frame_PlayerEnguarde_Stab_3
	anim_frame Frame_PlayerEnguarde_Stab_2
	anim_jump .loop + $8000

AnimData_Dkc2_Enguarde_Dash:
	DEF Anim_Dkc2_Enguarde_Dash EQU AnimData_Dkc2_Enguarde_Dash + $8000
	EXPORT Anim_Dkc2_Enguarde_Dash
	anim_speed 2
	anim_frame Frame_PlayerEnguarde_Stab_6
.loop:
	anim_frame Frame_PlayerEnguarde_1
	anim_frame Frame_PlayerEnguarde_3
	anim_frame Frame_PlayerEnguarde_5
	anim_jump .loop + $8000
