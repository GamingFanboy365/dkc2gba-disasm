; Donkey Kong Country 2: object lists of the levels and the initialiser lists
; they name (LoadLevelObjects, InitObject in bank 0).
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "build/gen/objects/config.inc"

SECTION "DKC2 object data bank number", ROMX[$4000], BANK[$fa]
	db $fa ; rst_farcall restores the bank from here

SECTION "DKC2 object data", ROMX, BANK[$fa]

; A record of an object list: index 1-255, x, y, initialiser list in this bank.
MACRO level_object
	db \1, DKC2_OBJ_STATE
	dw \2, \3, \4
ENDM

; The same with a list of DKC1's in bank $0E.
MACRO level_object_base
	db \1, $b0
	dw \2, \3, \4
ENDM

; What every walking enemy has.
Init_Walker:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_word OBJ_XACCEL, $0020
	obj_word OBJ_YACCEL, $0080
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_end

; init_enemy name, handler, touch routine
MACRO init_enemy
	obj_handler \2
	obj_touch \3
	obj_byte OBJ_HITBOX, OBJGFX_\1_BOX
	obj_byte OBJ_PALETTE, OBJGFX_\1_PAL
	obj_word OBJ_ANIM, OBJGFX_\1_WALK
	obj_byte D2_CLASS, D2CLASS_\1
ENDM

Init_Neek::
	obj_include Init_Walker
	init_enemy NEEK, Dkc2_Walker, Dkc2_TouchSoftEnemy
	obj_end

Init_Klomp::
	obj_include Init_Walker
	init_enemy KLOMP, Dkc2_Walker, Dkc2_TouchSoftEnemy
	obj_end

Init_Bananas::
	obj_byte OBJ_FLAGS, $03
	obj_handler Dkc2_Bananas
	obj_byte OBJ_COLLISION, $00
	obj_end

IF DEF(DKC2_OBJECTS_TEST)
INCLUDE "dkc2/objects_test.inc"
ENDC
