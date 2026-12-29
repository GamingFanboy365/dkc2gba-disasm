; Donkey Kong Country 2: the enemies and things of K. Rool's Keep that the worlds
; before it do not have. As dkc2/objects_main.asm: speeds and distances are the
; GBA game's, handlers end in NextObject.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/levels.inc"

SECTION "DKC2 World 6 objects bank number", ROMX[$4000], BANK[$c4]
	db $c4 ; rst_farcall restores the bank from here

SECTION "DKC2 World 6 objects", ROMX, BANK[$c4]

DEF OBJ_LIB EQUS "W6"
INCLUDE "dkc2/objects_helpers.inc"

W6_Draw::
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; ---------------------------------------------------------------------------
; The black Klobber knocks a life out of the Kong. It flies up as a balloon and
; can be caught again for two seconds. The last life stays.
; GBA: Klobber_KnockOutLife, ExtraLifeBalloon_SpawnThrown, ExtraLifeBalloon_Update.
DEF LOST_LIFE_TIME   EQU 120
DEF LOST_LIFE_BLINKS EQU 80
DEF LOST_LIFE_CATCH  EQU 100 ; not at once, or he would have it back without a move

W6_KlobberTakesLife::
	ld a, [wLives]
	or a
	ret z
	ld a, [wObjectFreeCount]
	or a
	ret z
	push bc
	rst_farcall LoseLife
	ld hl, wHUDFlags
	set 0, [hl]
	call AllocObject
	ld hl, ObjInit_LostLife
	call InitObject
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	ld [hli], a
	ld a, [wPlayer + OBJ_X + 1]
	ld [hl], a
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	sub 24
	ld [hli], a
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, 0
	ld [hl], a
	pop bc
	ret

ObjInit_LostLife:
	obj_byte OBJ_FLAGS, $11
	obj_handler W6_LostLife
	obj_word OBJ_TOUCH_HANDLER, ExtraLifeBalloon_Touch
	obj_word OBJ_ANIM, OBJGFX_BALLOONRED_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_BALLOONRED_PAL
	obj_byte OBJ_HITBOX, $01
	obj_byte OBJ_LAYER, $01
	obj_byte BALLOON_LIVES, $01
	obj_word OBJ_YVEL, -$00c8
	obj_word OBJ_YACCEL, $0020
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_byte D2_TIMER, LOST_LIFE_TIME
	obj_end

W6_LostLife::
	rst_farcall Dkc2_MoveOnTerrain
	call W6_Timer
	jr z, .gone
	cp LOST_LIFE_CATCH
	jr nz, .check_blink
	set_byte OBJ_COLLISION, $02
.check_blink:
	cp LOST_LIFE_BLINKS
	jr nz, .draw
	field OBJ_FLAGS
	set 5, [hl]
.draw:
	call AnimateObject
	jp NextObject

.gone:
	call DeleteObject
	jp NextObject
