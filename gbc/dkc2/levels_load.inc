; Loading a room, in LEVEL_DATA_BANK, where the map headers are. The rest is in levels_rom0.inc, which has the formats too.

; hl = map header (in LEVEL_DATA_BANK): block bank, terrain bank, flags (bit 7: all in banks $100-$1ff), blocks across, end
; of the last row in a map layer, first bank of the quarters, bank of the first map layer if they stay in ROM or 0, camera
; regions, first tile (bank, number), bank of the packed map layers and the three layers, or the address of the first row in
; ROM, water table, terrain split
LoadMap::
	push hl
	ld a, $03
	ldh [rSVBK], a
	ld a, BELOW_MAP
	ld hl, wWRAMX
	ld bc, $1000
	call FillMemory
	ld a, WRAM_MAP_ROWS
	ldh [rSVBK], a
	xor a
	ld hl, wMapRows
	ld bc, $0400
	call FillMemory
	pop hl
	ld a, [hli]
	ldh [hMapBlockBank], a
	ld a, [hli]
	ldh [hMapTerrainBank], a
	ld a, [hli]
IF DEF(LEVELS_8MIB)
	ld b, a
	rlca
	and $01
	ld [wLevelHalf], a
	ld a, b
	and $7f
ENDC
	ldh [hMapFlags], a
	ld a, [hli]
	ld c, a
	ld [wMapWidth], a
	ld a, [hli]
	ld b, a
	ld [wMapWidth + 1], a
	ld a, [hli]
	ld [wWalkX], a                  ; end of a map layer
	ld a, [hli]
	ld [wWalkX + 1], a
	ld a, [hli]
	ld [wQuarterBank], a
	ld a, [hli]
	ld [wMapRomBank], a
	ld a, [hli]
	ld [wCameraRegion], a
	ld a, [hli]
	ld [wCameraRegion + 1], a
	ld de, wRoomTileBank
	REPT 3
	ld a, [hli]
	ld [de], a
	inc e
	ENDR
	ld a, [wMapRomBank]
	or a
	ld de, wWRAMX
	jr z, .got_first_row
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
.got_first_row:
	push hl
	ld hl, wMapRows
.next_row:
	ld [hl], e
	set 1, h
	ld [hl], d
	res 1, h
	inc hl
	ld a, e
	add a, c
	ld e, a
	ld a, d
	adc a, b
	ld d, a
	ld a, [wWalkX]
	cp e
	jr nz, .next_row
	ld a, [wWalkX + 1]
	cp d
	jr nz, .next_row
	pop hl
	ld a, [wMapRomBank]
	or a
	jr nz, .loaded
	ld a, [hli]
	ld c, a
	ld b, $01
.load_layer:
	push bc
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	ld a, b
	push hl
	ld hl, wWRAMX
	call UnpackLayer
	pop hl
	pop bc
	inc b
	ld a, $04
	cp b
	jr nz, .load_layer
.loaded:
	ld a, [hli]
	ld [wRoomWater], a
	ld a, [hli]
	ld [wRoomWater + 1], a
	ld a, [hl]
	ld [wTerrainSplit], a
	xor a
	ld [wWaterState], a
	ld [wWaterOn], a
	ld [wThorns], a
	ld [wLineIsGround], a
	ld [wBubbleLine], a
	ld hl, wFloorY + 3              ; wWaterSnapjaw, wWaterFrozen
	ld [hld], a
	ld [hld], a
	ld a, $7f
	ld [hld], a
	ld [hl], $ff
	ret


; DrawMapScreen: forgets all tiles, and puts the window around the camera
InitWindow::
	ld a, WRAM_TILE_PLACES
	ldh [rSVBK], a
	xor a
	ld hl, wTilePlace
	ld bc, $1000
	call FillMemory
	ld a, WRAM_TILE_LISTS
	ldh [rSVBK], a
	xor a
	ld hl, wTileUses
	ld bc, $0600
	call FillMemory
	ld hl, wFreeTiles               ; places 1-255 of both VRAM banks are free, place 0 stays unused
.fill_free:
	ld a, l
	inc a
	ld [hli], a
	or a
	jr nz, .fill_free
	bit 0, h
	jr nz, .fill_free
	ld hl, wFreeHead
	xor a
	ld [hli], a
	ld [hli], a
	dec a
	ld [hli], a
	ld [hli], a
	ld a, [wRoomWater + 1]
	cp HIGH(WATER_IS_FLOOR)
	jr nz, .all_free
	dec l
	dec l
	ld [hl], 255 - FLOOR_PLACES     ; the others are for the floor's picture: levels_floor.asm
	inc l
	inc l
.all_free:
	xor a
	ld [hli], a
	ld [hli], a
	ld [hli], a
	ld [hli], a
	ld hl, hCameraX
	ld bc, $0101
	call GetWindowTarget
	ld hl, wWindowX
	ld a, e
	ld [hli], a
	ld [hl], d
	ld hl, hCameraY
	call GetWindowTarget
	ld hl, wWindowY
	ld a, e
	ld [hli], a
	ld [hl], d
	ret


; ApplyMapPatch, with this bank mapped
PatchMap::
	ld a, [hli]
	ld c, a
	ld a, [hli]
	ld b, a
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
.next_row:
	push de
	push bc
.next_cell:
	push de
	push bc
	call SetMapCell
	pop bc
	inc c
	pop de
	dec e
	jr nz, .next_cell
	pop bc
	inc b
	pop de
	dec d
	jr nz, .next_row
	ret
