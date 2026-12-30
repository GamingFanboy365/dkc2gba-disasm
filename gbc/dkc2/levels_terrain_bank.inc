; Parts of GetTerrainUnderObject (levels_terrain.inc), where the first game had DrawWorldMapColumn

; Maps the bank of the terrain types of the column of blocks hl. Keeps bc, de and hl
MapTerrainBank::
	ld a, [wMapRomBank]
	or a
	jr nz, .in_rom
	or h
	jr nz, .first
	ld a, [wTerrainSplit]
	scf
	sbc a, l
	ccf
	ld a, $00
	adc a, a
	jr .got_number

.first:
	xor a
	jr .got_number

.in_rom:
	ld a, l                         ; each 128 columns have one
	add a, a
	ld a, h
	adc a, a
.got_number:
	push hl
	ld hl, wTerrainBankNow
	ld [hl], a
	ldh a, [hMapTerrainBank]
	add a, [hl]
	ld [hl], a
	pop hl
	ld [rROMB0], a
	ret


; For GetTerrainUnderObject in a room whose map stays in ROM: a = type of ground of the cell hl. Maps the bank of the types
; again. Keeps bc, d and hl; z: nothing is there. ReadRomTerrainAbove: first hl goes up a row
ReadRomTerrainAbove::
	ld a, l
	sub c
	ld l, a
	ld a, h
	sbc a, b
	ld h, a
ReadRomTerrain::
	ld a, [wMapRomBank]
	inc a
	inc a
	ld [rROMB0], a
	ld e, [hl]
	ld a, [wTerrainBankNow]
	ld [rROMB0], a
	ld a, e
	or a
	ret
