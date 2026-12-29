; Donkey Kong Country 2: rigging and hanging ropes. In the bank of the object
; lists, which has the table of the room's ropes.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"

; Rigging has a rope every 16 pixels; a hanging rope runs from left to right
; and is climbed along hand over hand. One object plays all of a room: it looks
; for a rope where the player is, and then behaves as DKC1's Rope there.
; Level objects of their own would fill all slots in Mainbrace Mayhem.
; GBA: Zones_GetClimbRope, Zones_GetHangRopeRow (zones of type 5 and 7),
; Dixie_StateClimb, Dixie_StateHang.
;
; ROPE_LIST -> dw list of hanging ropes, then the rigging. Both lists:
;   db number of entries
;   dw left, right, top, bottom    where the player can hold on
; A piece of rigging has its ropes at left + 8, + 24, + 40...
DEF ROPE_LIST   EQU $2e ; (word)
DEF ROPE_NEXT_X EQU $30 ; (word) where the rope is that is held or swung to
DEF HANG_LEFT   EQU $38 ; (word) ends of the hanging rope that is held
DEF HANG_RIGHT  EQU $3a ; (word)
DEF HANG_TOP    EQU 15  ; a hanging rope is held 15 to 21 pixels above the feet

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
	; left + 8 + a multiple of 16; the rigging is less than 256 pixels wide
	ldh a, [hTempX]
	sub e
	and $f0
	add a, $08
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
	sub e
	ld e, a
	ld a, [hl]
	sbc a, d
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
	set_word ROPE_TOP, HANG_TOP
	set_word ROPE_BOTTOM, HANG_TOP + 6
	set_state Dkc2_HangRopeHeld
	ret

; A rope of the rigging is held. Left and right, once the Kong looks there,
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
	jp nc, NextObject
	call Dkc2_HoldHangRope
	jp NextObject

; The way the Kong is to go: de = -16 or 16. No carry = none: the pad is not
; held or he does not look there yet.
Dkc2_GetWay:
	ld a, [wPlayer + OBJ_OAM_ATTR]
	and $20
	ld h, a ; $20 = to the left
	ldh a, [hJoyHeld]
	and $30
	ret z
	and $20
	xor h
	ret nz
	ld de, 16
	bit 5, h
	jr z, .got_way
	ld de, -16
.got_way:
	scf
	ret

; A hanging rope is held: along it with the pad, two pixels in three frames
; (GBA: $100 a frame). Where rigging crosses it, the Kong holds that.
Dkc2_HangRopeHeld::
	ld a, [wFrameCounter]
	and $03
	jp z, NextObject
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
	and $0f
	cp $08 ; exactly at a rope
	jp nz, NextObject
	call Dkc2_HoldClimbRope
	jp NextObject
