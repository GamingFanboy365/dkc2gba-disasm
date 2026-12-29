; Small routines that every bank with enemies has a copy of: rst_farcall can
; take and give back nothing in a, hl and the flags. OBJ_LIB = the first part
; of their names in this bank.

; OBJ_ANIM = de, from its first command on. Zero flag clear.
{OBJ_LIB}_SetAnim::
	field OBJ_ANIM
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_ANIM_TIMER
	xor a
	ld [hl], a
	inc a ; zero flag clear
	ret

; Flips the object to face the player. Carry = it was turned.
{OBJ_LIB}_FacePlayer::
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	inc l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	; bit 7 = the player is to the left, as attribute bit 5
	rra
	rra
	ld e, a
	field OBJ_OAM_ATTR
	ld a, [hl]
	xor e
	and $20
	ret z
	xor [hl]
	ld [hl], a
	scf
	ret

; de = speed, made negative if the object faces left
{OBJ_LIB}_SpeedForward::
	field OBJ_OAM_ATTR
	bit 5, [hl]
	ret z
	xor a
	sub e
	ld e, a
	ld a, $00
	sbc a, d
	ld d, a
	ret

; Counts D2_TIMER down. Zero flag set when it has run out.
{OBJ_LIB}_Timer::
	field D2_TIMER
	ld a, [hl]
	or a
	ret z
	dec [hl]
	ret

; X speed and target = de, at once
{OBJ_LIB}_SetXVel::
	field OBJ_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_TARGET_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

; YVEL and its target = de
{OBJ_LIB}_SetYVel::
	field OBJ_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_TARGET_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

{OBJ_LIB}_GetX::
	field OBJ_X
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ret

{OBJ_LIB}_SetTargetXVel::
	field OBJ_TARGET_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

; a = distance of two coordinates, carry set if it is below 128
{OBJ_LIB}_Distance::
	ld a, [de]
	sub [hl]
	inc e
	inc l
	push af
	ld a, [de]
	ld d, a
	pop af
	push af
	ld a, d
	sbc a, [hl]
	ld d, a
	pop af
	inc d
	jr z, .negative
	dec d
	dec d
	bit 7, d
	jr z, .far ; high byte was 1 or more
	inc d
	jr nz, .far
	cp 128
	ret

.negative:
	or a
	jr z, .far ; exactly 256
	cpl
	inc a
	cp 128
	ret

.far:
	or a
	ret
