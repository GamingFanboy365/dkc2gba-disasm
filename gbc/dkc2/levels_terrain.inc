; The ground under an object, in place of the first game's two routines (GetTerrainUnderObject in bank 0). There a map is
; 16 rows of 256 blocks, or 64 of 64. Here its rows are as long as the room is wide.

; bc = object. Sets its OBJ_TERRAIN_A and B and OBJ_GROUND_Y: the ground of the 32-pixel cell it is in, or the next below,
; or, if it is inside of something, above.
GetTerrainUnderObject::
	ld a, [$4000]
	push af
	ldh a, [hMapTerrainBank]
	ld [rROMB0], a
	level_half
	ld a, WRAM_MAP_ROWS
	ldh [rSVBK], a
	ld hl, wObjects + OBJ_Y
	add hl, bc
	ld a, [hli]
	ld h, [hl]
	ld l, a
	bit 7, h
	jr z, .got_y
	ld hl, $0000
.got_y:
	ld a, h
	cp $40
	jp nc, .no_ground
	ldh [hTerrainTemp + 2], a
	ld a, l
	ldh [hTerrainTemp + 1], a       ; + 1, + 2: its height
	add hl, hl
	add hl, hl
	add hl, hl
	ld l, h
	ld a, HIGH(wMapRows)
	adc a, $00
	ld h, a
	ld e, [hl]
	set 1, h
	ld d, [hl]
	ld a, d                         ; de = the row in the map
	or a
	jp z, .no_ground
	push bc
	ld hl, wObjects + OBJ_X
	add hl, bc
	ld a, [hli]
	ld h, [hl]
	ld l, a
	bit 7, h
	jr z, .got_x
	ld hl, $0000
.got_x:
	and $1f
	or $40
	ldh [hTerrainTemp], a
	add hl, hl
	add hl, hl
	add hl, hl
	ld l, h
	ld a, $00
	adc a, a
	ld h, a
	call LimitMapColumn
	ld a, h
	or a
	jr nz, .got_bank
	ld a, [wTerrainSplit]
	scf
	sbc a, l
	jr c, .got_bank
	ldh a, [hMapTerrainBank]
	inc a
	ld [rROMB0], a
.got_bank:
	add hl, de                      ; hl = cell, bc = cells in a row
	ldh a, [hTerrainTemp]
	ld d, a                         ; d = high byte of the column's height in any terrain type
	xor a
	ldh [hTerrainTemp], a           ; rows down from the first cell
	ld a, [wMapRomBank]
	or a
	jr nz, .in_rom
	ld a, $03
	ldh [rSVBK], a
	ld a, [hl]
	or a
	jr z, .no_ground_here
	ld e, a
	ld a, [de]
	bit 5, a
	jr z, .found
	rrca
	jr nc, .no_ground_here
.search_up:
	ldh a, [hTerrainTemp]
	dec a
	ldh [hTerrainTemp], a
	ld a, l
	sub c
	ld l, a
	ld a, h
	sbc a, b
	ld h, a
	cp HIGH(wWRAMX)
	jr c, .solid_to_top
	ld a, [hl]
	or a
	jr z, .search_up
	ld e, a
	ld a, [de]
	bit 5, a
	jr nz, .search_up
	jr .found

.no_ground_here:
	; just fallen past ground that can be jumped through, at the bottom of the cell above: CollideWithTerrain puts
	; an object back on top of it when it is less than 12 pixels below
	push hl
	ld a, l
	sub c
	ld l, a
	ld a, h
	sbc a, b
	ld h, a
	cp HIGH(wWRAMX)
	jr c, .not_above
	ld e, [hl]
	ldh a, [hTerrainTemp + 1]
	and $1f
	add a, $80 + 32 - 12 + 1
	ld l, a
	ld a, [de]
	cp l                            ; bit 7: can be jumped through
.not_above:
	pop hl
	jr c, .search_down
	ld l, a
	ld a, $ff
	ldh [hTerrainTemp], a
	ld a, l
	jr .found

.in_rom:
	call SearchRomTerrain
	jr nc, .found
	jr z, .below_map
	jr .solid_to_top

.search_down:
	ldh a, [hTerrainTemp]
	inc a
	ldh [hTerrainTemp], a
	add hl, bc
	ld a, [hl]
	or a
	jr z, .search_down
	cp BELOW_MAP
	jr z, .below_map
	ld e, a
	ld a, [de]
	bit 5, a
	jr nz, .search_down
.found:
	pop bc
	ld hl, wObjects + OBJ_TERRAIN_A
	add hl, bc
	ld [hli], a
	set 5, d
	ld a, [de]
	ld [hl], a
	res 5, d
	ld a, [de]
	and $1f
	ld e, a
	ldh a, [hTerrainTemp]
	ld l, a
	rlca
	sbc a, a
	ld h, a
	REPT 5
	add hl, hl
	ENDR
	ldh a, [hTerrainTemp + 1]
	and $e0                         ; top of the cell
	or e
	ld e, a
	ldh a, [hTerrainTemp + 2]
	ld d, a
	add hl, de
	ld d, h
	ld a, l
	jr .store

.below_map:
	pop bc
.no_ground:
	ld de, $3fff
	jr .no_terrain

.solid_to_top:
	pop bc
	ld d, $ff
.no_terrain:
	xor a
	ld hl, wObjects + OBJ_TERRAIN_A
	add hl, bc
	ld [hli], a
	ld [hl], a
	dec a
.store:
	ld hl, wObjects + OBJ_GROUND_Y
	add hl, bc
	ld [hli], a
	ld [hl], d
IF DEF(LEVELS_8MIB)
	jp EndTerrainUnderObject
ELSE
	pop af
	ld [rROMB0], a
	ret
ENDC
