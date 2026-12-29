; Donkey Kong Country 2: objects. Constants shared by the hooks in src/ and
; dkc2/objects_*.asm. The levels part uses the generated lists when
; DKC2_OBJECTS is defined.

IF !DEF(DKC2_OBJECTS)
DEF DKC2_OBJECTS EQU 1

; Banks of this part
DEF DKC2_OBJ_CODE_BANK  EQU $8c ; enemies
DEF DKC2_OBJ_ITEM_BANK  EQU $8d ; items, barrels, targets
DEF DKC2_OBJ_DATA_BANK  EQU $fa ; object lists and initialiser lists

; State byte of a level object whose initialiser list is in bank $FA.
; DKC1's lists use $80 (bananas), $90 (group) and $b0 (list in bank $0E).
DEF DKC2_OBJ_STATE EQU $a0

; Fields of the objects in dkc2/. $2e-$31 are RANGE_PLUS and RANGE_MINUS.
DEF D2_TIMER   EQU $32 ; frames, meaning set by the state
DEF D2_CLASS   EQU $33 ; row of Dkc2_EnemyAnims
DEF D2_TOUCH   EQU $38 ; (word) routine Dkc2_Touch calls
DEF D2_TOUCH_BANK EQU $3a ; its bank

; far_call: call a routine in another bank and keep its answer in carry and
; zero. bc is kept, a, de and hl are not. (rst_farcall loses the flags.)
MACRO far_call
	call Dkc2_FarCall
	dw \1
	db BANK(\1)
ENDM

; field: hl = field \1 of the object in bc
MACRO field
	ld hl, wObjects + (\1)
	add hl, bc
ENDM

; set_byte field, value
MACRO set_byte
	field \1
	ld [hl], \2
ENDM

; set_word field, value
MACRO set_word
	field \1
	ld [hl], LOW(\2)
	inc l
	ld [hl], HIGH(\2)
ENDM

; set_state handler: the object runs this from the next frame on
MACRO set_state
	field OBJ_BANK
	ld [hl], BANK(\1)
	inc l
	ld [hl], LOW(\1)
	inc l
	ld [hl], HIGH(\1)
ENDM

; obj_handler / obj_touch: entries of an initialiser list
MACRO obj_handler
	obj_byte OBJ_BANK, BANK(\1)
	obj_word OBJ_HANDLER, \1
ENDM

MACRO obj_touch
	obj_word OBJ_TOUCH_HANDLER, Dkc2_Touch
	obj_word D2_TOUCH, \1
	obj_byte D2_TOUCH_BANK, BANK(\1)
ENDM

ENDC
