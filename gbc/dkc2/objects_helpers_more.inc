; More small routines for a bank with enemies, behind objects_helpers.inc: OBJ_LIB
; = the first part of their names in this bank.

; [hl] (word) += a (signed)
{OBJ_LIB}_AddSigned::
	push de
	ld e, a
	rlca
	sbc a, a
	ld d, a
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
	pop de
	ret

; de = -de
{OBJ_LIB}_Negate::
	xor a
	sub e
	ld e, a
	ld a, 0
	sbc a, d
	ld d, a
	ret

; a, made negative if the object faces left
{OBJ_LIB}_Mirror::
	field OBJ_OAM_ATTR
	bit 5, [hl]
	ret z
	cpl
	inc a
	ret

; a = coordinate de points to less the object's at hl; carry = it fits in a
; signed byte
{OBJ_LIB}_GetOffset::
	ld a, [de]
	sub [hl]
	ldh [hTempX2], a
	inc de
	inc l
	ld a, [de]
	sbc a, [hl]
	ld d, a
	ldh a, [hTempX2]
	ld e, a
	rlca
	sbc a, a
	cp d
	ld a, e
	scf
	ret z
	ccf
	ret

; de = word de points to less the object's at hl
{OBJ_LIB}_GetWay::
	ld a, [de]
	sub [hl]
	ldh [hTempX2], a
	inc de
	inc l
	ld a, [de]
	sbc a, [hl]
	ld d, a
	ldh a, [hTempX2]
	ld e, a
	ret

; A new object from the initialiser list hl in bank a, d pixels lower and e
; pixels further on (signed, to the side the object bc faces), looking there.
; Carry = there is no slot for it; else bc = the new object.
{OBJ_LIB}_Spawn::
	ldh [hScratch2], a
	ld a, [wObjectFreeCount]
	or a
	scf
	ret z
	push de
	push hl
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $20
	ldh [hScratch2 + 1], a
	rst_farcall SaveObjectPosition
	call AllocObject
	ldh a, [hScratch2]
	pop hl
	call Dkc2_InitFromBank
	rst_farcall MoveObjectToSavedPosition
	field OBJ_OAM_ATTR
	ldh a, [hScratch2 + 1]
	ld e, a
	ld a, [hl]
	and ~$20
	or e
	ld [hl], a
	pop de
	ld a, e
	call {OBJ_LIB}_Mirror
	field OBJ_X
	call {OBJ_LIB}_AddSigned
	ld a, d
	field OBJ_Y
	call {OBJ_LIB}_AddSigned
	or a
	ret
