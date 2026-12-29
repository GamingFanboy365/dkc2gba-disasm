; What the sprite converter offers to the rest of DKC2: HITBOX_DKC2_* (for anim_hitbox and OBJ_HITBOX) and PAL_DKC2_*
; (for OBJ_PALETTE). Frames and scripts are exported labels: Frame_Dkc2_*, Anim_Dkc2_* (docs/sprites.md).
IF !DEF(BANK_DKC2_ANIMS)
DEF BANK_DKC2_ANIMS EQU $15
DEF HEADER_BANK_2 EQU $bf ; frame headers that bank $20 has no room for

; Object palette slots 0-3 of every level: the first game's 0-2 and Dixie's; sprites of any object use them (list entries $80-$83)
; dkc2_pal_preload id, ...: a list for PreloadObjPalettes with these four and then the given ones
MACRO dkc2_pal_preload
	db 4 + _NARG, PAL_DKC2_YELLOW, PAL_DKC2_BROWN, PAL_DKC2_RED, PAL_DKC2_PINK
	IF _NARG > 0
		db \#
	ENDC
ENDM

; anim_if_dixie script: go on at another script if Dixie plays (an anim_jump with a condition)
MACRO anim_if_dixie
	db $01, $80
	dw \1
ENDM

INCLUDE "build/gen/sprites/sprites.inc"
ENDC
