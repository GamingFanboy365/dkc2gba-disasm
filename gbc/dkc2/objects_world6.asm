; Donkey Kong Country 2: the enemies and things of K. Rool's Keep that the worlds
; before it do not have. As dkc2/objects_main.asm: speeds and distances are the
; GBA game's, handlers end in NextObject.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/levels.inc"
INCLUDE "dkc2/kongs_consts.inc"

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


; ---------------------------------------------------------------------------
; Updraughts: boxes in which a falling Kong is carried up (Kong_UpdateFloat).
; One object looks after all of the room's, because many are larger than the
; screen. D2_A = their list, from top to bottom:
;   dw top, bottom, left, right    $7fff = the end
; GBA: WindUpdraft_IsPlayerInside.
W6_Updrafts::
	field D2_A
	ld a, [hli]
	ld h, [hl]
	ld l, a
.next:
	ld de, wPlayer + OBJ_Y
	call W6_IsPast
	jr c, .done
	inc hl
	call W6_IsPast
	inc hl
	jr nc, .skip
	ld de, wPlayer + OBJ_X
	call W6_IsPast
	jr c, .skip_right
	inc hl
	call W6_IsPast
	jr c, .inside
	inc hl
	jr .next

.skip:
	inc hl
	inc hl
	jr .skip_word

.skip_right:
	inc hl
.skip_word:
	inc hl
	inc hl
	jr .next

.inside:
	ld a, 1
	jr .set

.done:
	xor a
.set:
	ld [wKongUpdraft], a
	jp NextObject

; Carry = the word at de is less than the one at hl. hl goes to its high byte.
W6_IsPast:
	push de
	ld a, [de]
	sub [hl]
	inc de
	inc hl
	ld a, [de]
	sbc a, [hl]
	pop de
	ret


; ---------------------------------------------------------------------------
; Flies round and round along lines, for the Shuris of class 138 (GBA: MapNav_Step).
; D2_A = the path, made by objects_world6.py:
;   dw x, y               where it begins and ends
;   db frames, dw speed along X, dw speed along Y    for each line; frames = 0: the end
DEF PATH_NEXT EQU D2_B
W6_FollowPath::
	field D2_TIMER
	ld a, [hl]
	or a
	jr nz, .fly
	field PATH_NEXT
	ld a, [hli]
	ld h, [hl]
	ld l, a
	or h
	jr z, .start
	ld a, [hl]
	or a
	jr nz, .line
.start:
	field D2_A
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld d, h
	ld e, l
	field OBJ_X
	call .copy_word
	field OBJ_Y
	call .copy_word
	ld h, d
	ld l, e
.line:
	ld d, h
	ld e, l
	field D2_TIMER
	ld a, [de]
	inc de
	ld [hl], a
	field OBJ_XVEL
	call .copy_word
	field OBJ_YVEL
	call .copy_word
	field PATH_NEXT
	ld a, e
	ld [hli], a
	ld [hl], d
	field D2_TIMER
.fly:
	dec [hl]
	call ApplyVelocity
	jp W6_Draw

.copy_word:
	ld a, [de]
	inc de
	ld [hli], a
	ld a, [de]
	inc de
	ld [hl], a
	ret
