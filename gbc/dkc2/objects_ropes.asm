; Donkey Kong Country 2: rigging and hanging ropes. In the bank of the object
; lists, which has the table of the room's ropes.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"

; Rigging has a rope every ROPE_STEP pixels; a hanging rope runs from left to right
; and is climbed along hand over hand. One object plays all of a room: it looks
; for a rope where the player is, and then behaves as DKC1's Rope there.
; Level objects of their own would fill all slots in Mainbrace Mayhem.
; GBA: Zones_GetClimbRope, Zones_GetHangRopeRow (zones of type 5 and 7),
; Dixie_StateClimb, Dixie_StateHang.
;
; ROPE_LIST -> dw list of hanging ropes, then the rigging. Both lists:
;   db number of entries
;   dw left, right, top, bottom    where the player can hold on
; The ropes of a piece of rigging are at left + ROPE_STEP / 2, + ROPE_STEP...
DEF ROPE_LIST   EQU $2e ; (word)
DEF ROPE_NEXT_X EQU $30 ; (word) where the rope is that is held or swung to
DEF HANG_LEFT   EQU $38 ; (word) ends of the hanging rope that is held
DEF HANG_RIGHT  EQU $3a ; (word)
DEF HANG_TOP    EQU 27 SCALED - 3 ; a hanging rope is held 27 pixels above the feet, as on the GBA
DEF ROPE_STEP   EQU 24 SCALED
DEF ROPE_END    EQU 12 ; no lower than this above the end: the first game draws him around his position, not above it

SECTION "DKC2 ropes", ROMX, BANK[$fa]

; At the start of a level, from Dkc2_SpawnHUD: the room's ropes, if it has any.
; They are the level object 255, which is not on the engine's map of objects.
Dkc2_SpawnRopes::
	ld a, [sLevelObjState + $ff]
	cp DKC2_ROPES_STATE
	ret nz
	call AllocObject
	ret c
	ld a, [sLevelObjInit + $ff]
	ld l, a
	ld a, [sLevelObjInit + $1ff]
	ld h, a
	push hl
	ld hl, .init
	call ApplyObjInit
	pop de
	field ROPE_LIST
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

.init:
	obj_byte OBJ_FLAGS, $01 ; the map shows the ropes
	obj_handler Dkc2_Ropes
	obj_byte OBJ_KIND, KIND_ROPES
	obj_end

; Nobody holds on. Ropes are only caught in the air.
Dkc2_Ropes::
	ldh a, [hObjectRunMask]
	and $02
	jp nz, NextObject
	ld a, [wPlayer + OBJ_COLLISION]
	rrca
	jp nc, NextObject
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jp c, NextObject
	ld a, [wPlayer + PLAYER_ANIMAL]
	ld hl, wPlayer + PLAYER_HOLD_KIND
	or [hl]
	jp nz, NextObject
	ld a, [wPlayer + OBJ_X]
	ldh [hTempX], a
	ld a, [wPlayer + OBJ_X + 1]
	ldh [hTempX + 1], a
	call Dkc2_SetPlayerY
	call Dkc2_FindClimbRope
	jr nc, .no_rigging
	call Dkc2_HoldClimbRope
	field OBJ_X ; at once
	ld a, e
	ld [hli], a
	ld [hl], d
	jr .grab

.no_rigging:
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jp c, NextObject ; only coming down
	call Dkc2_FindHangRope
	jp nc, NextObject
	call Dkc2_HoldHangRope
	field OBJ_X
	ldh a, [hTempX]
	ld [hli], a
	ldh a, [hTempX + 1]
	ld [hl], a
.grab:
	rst_farcall Player_GrabRope
	jp NextObject

; hTempY = the player's Y
Dkc2_SetPlayerY:
	ld a, [wPlayer + OBJ_Y]
	ldh [hTempY], a
	ld a, [wPlayer + OBJ_Y + 1]
	ldh [hTempY + 1], a
	ret

; hTempX = OBJ_X + de
Dkc2_LookBeside:
	field OBJ_X
	ld a, [hli]
	add a, e
	ldh [hTempX], a
	ld a, [hl]
	adc a, d
	ldh [hTempX + 1], a
	ret

; Is there rigging, or a hanging rope, at hTempX, hTempY? Carry = yes, hl = its
; entry.
Dkc2_FindHangRope:
	field ROPE_LIST
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jr Dkc2_FindRope

Dkc2_FindClimbRope:
	field ROPE_LIST
	ld a, [hli]
	ld h, [hl]
	ld l, a
	inc hl
	inc hl
Dkc2_FindRope:
	ld a, [hli]
	or a
	ret z
	push bc
	ld b, a
.next:
	ldh a, [hTempX]
	sub [hl]
	inc hl
	ldh a, [hTempX + 1]
	sbc a, [hl]
	inc hl
	jr c, .skip_6
	ldh a, [hTempX]
	ld c, a
	ld a, [hli]
	sub c
	ldh a, [hTempX + 1]
	ld c, a
	ld a, [hli]
	sbc a, c
	jr c, .skip_4
	ldh a, [hTempY]
	sub [hl]
	inc hl
	ldh a, [hTempY + 1]
	sbc a, [hl]
	inc hl
	jr c, .skip_2
	ldh a, [hTempY]
	ld c, a
	ld a, [hli]
	sub c
	ldh a, [hTempY + 1]
	ld c, a
	ld a, [hli]
	sbc a, c
	jr c, .skip_0
	ld bc, -8
	add hl, bc
	pop bc
	scf
	ret

.skip_6:
	ld de, 6
	jr .skip

.skip_4:
	ld de, 4
	jr .skip

.skip_2:
	ld de, 2
.skip:
	add hl, de
.skip_0:
	dec b
	jr nz, .next
	pop bc
	or a
	ret

; hl = the rigging at hTempX: hold its rope nearest to there. Returns its X in
; de (also in ROPE_NEXT_X).
Dkc2_HoldClimbRope:
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	inc hl
	inc hl
	push hl
	; the rigging is less than 256 pixels wide
	ldh a, [hTempX]
	sub e
	call Dkc2_ModRopeStep
	ld h, a
	ldh a, [hTempX]
	sub e
	sub h
	add a, ROPE_STEP / 2
	add a, e
	ld e, a
	ld a, d
	adc a, $00
	ld d, a
	field ROPE_NEXT_X
	ld a, e
	ld [hli], a
	ld [hl], d
	pop hl
	push de
	; OBJ_Y = its top, ROPE_TOP = 0, ROPE_BOTTOM = its length
	push hl
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_Y
	ld a, e
	ld [hli], a
	ld [hl], d
	pop hl
	inc hl
	inc hl
	ld a, [hli]
	sub ROPE_END
	ld e, a
	ld a, [hl]
	sbc a, 0
	ld d, a
	; de = the lowest place: up to there, if he caught it lower
	ld hl, wPlayer + OBJ_Y
	ld a, e
	sub [hl]
	inc hl
	ld a, d
	sbc a, [hl]
	jr nc, .high_enough
	ld a, d
	ld [hld], a
	ld [hl], e
.high_enough:
	field OBJ_Y
	ld a, e
	sub [hl]
	inc hl
	ld e, a
	ld a, d
	sbc a, [hl]
	ld d, a
	field ROPE_BOTTOM
	ld a, e
	ld [hli], a
	ld a, d
	ld [hli], a
	xor a ; ROPE_TOP
	ld [hli], a
	ld [hl], a
	set_state Dkc2_ClimbRopeHeld
	pop de
	ret

; a = a modulo ROPE_STEP
Dkc2_ModRopeStep:
	sub ROPE_STEP
	jr nc, Dkc2_ModRopeStep
	add a, ROPE_STEP
	ret

; hl = the hanging rope to hold
Dkc2_HoldHangRope:
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	field HANG_LEFT
	ld a, e
	ld [hli], a
	ld [hl], d
	pop hl
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	field HANG_RIGHT
	ld a, e
	ld [hli], a
	ld [hl], d
	pop hl
	ld a, [hli]
	ld h, [hl]
	sub HANG_TOP
	ld e, a
	ld a, h
	sbc a, $00
	ld d, a
	field OBJ_Y
	ld a, e
	ld [hli], a
	ld [hl], d
	set_word ROPE_TOP, HANG_TOP + 3 ; Kong_OnRope pulls him up to there
	set_word ROPE_BOTTOM, HANG_TOP + 6
	set_state Dkc2_HangRopeHeld
	ret

; A rope of the rigging is held. Left and right, once the Kong has turned,
; go to the next rope or onto a hanging rope.
Dkc2_ClimbRopeHeld::
	; on the way to the next rope?
	field ROPE_NEXT_X
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_X
	ld a, [hl]
	cp e
	jr z, .there
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	ld de, 1
	jr c, .move
	ld de, -1
.move:
	call Dkc2_LookBeside
	field OBJ_X
	ldh a, [hTempX]
	ld [hli], a
	ldh a, [hTempX + 1]
	ld [hl], a
	jp NextObject

.there:
	call Dkc2_GetWay
	jp nc, NextObject
	call Dkc2_SetPlayerY
	push de
	call Dkc2_LookBeside
	call Dkc2_FindClimbRope
	pop de
	jr nc, .no_rope
	call Dkc2_HoldClimbRope
	jp NextObject

.no_rope:
	sra d
	rr e ; half as far
	call Dkc2_LookBeside
	call Dkc2_FindHangRope
	jr c, .hang
	; also a little above or below: the zones of the GBA are 12 pixels high, the entries here 7
	ld hl, wPlayer + OBJ_Y
	ld de, 3
	call Dkc2_LookLower
	call Dkc2_FindHangRope
	jr c, .hang
	ld hl, wPlayer + OBJ_Y
	ld de, -3
	call Dkc2_LookLower
	call Dkc2_FindHangRope
	jp nc, NextObject
.hang:
	call Dkc2_HoldHangRope
	jp NextObject

; hTempY = [hl] + de
Dkc2_LookLower:
	ld a, [hli]
	add a, e
	ldh [hTempY], a
	ld a, [hl]
	adc a, d
	ldh [hTempY + 1], a
	ret

; The way the Kong is to go: de = -ROPE_STEP or ROPE_STEP. No carry = none: the pad is not
; held or he is still turning. Which way he looks says nothing here: on a rope
; the first game turns him to the side he hangs on (Player_OnRope).
Dkc2_GetWay:
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	rlca
	ccf
	ret nc
	ldh a, [hJoyHeld]
	and $30
	ret z
	ld de, ROPE_STEP
	and $20
	scf
	ret z
	ld de, -ROPE_STEP
	ret

; A hanging rope is held: along it with the pad, a pixel a frame as on the GBA,
; or three in four frames at a smaller scale. Where rigging crosses it, the Kong holds that.
Dkc2_HangRopeHeld::
IF SCALE_NUM != SCALE_DEN
	ld a, [wFrameCounter]
	and $03
	jp z, NextObject
ENDC
	call Dkc2_GetWay
	jp nc, NextObject
	ld e, 1
	bit 7, d
	jr z, .got_step
	ld e, -1
.got_step:
	call Dkc2_LookBeside
	; stays between the ends
	field HANG_LEFT
	ldh a, [hTempX]
	sub [hl]
	inc l
	ldh a, [hTempX + 1]
	sbc a, [hl]
	jp c, NextObject
	field HANG_RIGHT
	ldh a, [hTempX]
	ld e, a
	ld a, [hli]
	sub e
	ldh a, [hTempX + 1]
	ld e, a
	ld a, [hl]
	sbc a, e
	jp c, NextObject
	field OBJ_X
	ldh a, [hTempX]
	ld [hli], a
	ldh a, [hTempX + 1]
	ld [hl], a
	call Dkc2_SetPlayerY
	call Dkc2_FindClimbRope
	jp nc, NextObject
	ld a, [hl]
	ld e, a
	ldh a, [hTempX]
	sub e
	call Dkc2_ModRopeStep
	; where the edge of a rope begins on his way: the hanging rope may end there
	ld e, ROPE_STEP / 2 - 2
	ld d, a
	ldh a, [hJoyHeld]
	bit 4, a
	jr nz, .got_edge
	ld e, ROPE_STEP / 2 + 2
.got_edge:
	ld a, d
	cp e
	jp nz, NextObject
	call Dkc2_HoldClimbRope
	jp NextObject
