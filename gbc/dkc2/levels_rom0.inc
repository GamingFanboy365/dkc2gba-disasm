; Map drawing for DKC2's rooms, in place of the first game's in bank 0 (WriteScrollEdges to SetMapCell).
;
; The first game loads one set of 512 tiles per level. Here every tile of the room is numbered (1-4095) and copied into
; VRAM when it comes into the window around the screen; when no cell of the window shows it any more, its place is free
; for another. The map layers in WRAM banks 1 and 2 hold the low and high byte of each cell's block number, bank 3 the
; terrain as before. A room with more than 4096 blocks has the same three layers in three banks of ROM. A block is 32x32 pixels, 8 bytes in ROM: its four quarters (top left, top right, bottom left, bottom
; right), each a word: address of the quarter in its bank, and in the low 3 bits the bank, counted from the room's first. A
; quarter is 16x16 pixels, 8 bytes: 4 pairs of (low byte of the tile, attribute); bits 3-6 of the attribute are the tile's
; high bits, bits 0-2 the palette and bit 7 the priority.

; Called at the start of VBlank, or later if a frame took too long. Then new cells wait for the next VBlank, because
; writes during the picture would be lost.
WriteScrollEdges::
	ld a, [wEdgeColumnX]
	ld hl, wEdgeRowY
	and [hl]
	inc a
	jr z, .in_time
.wait_vblank:
	ldh a, [rLY]
	sub $90
	cp $04
	jr nc, .wait_vblank
.in_time:
	ldh a, [hCameraX]
	ldh [rSCX], a
	ldh a, [hCameraY]
	ldh [rSCY], a
	ld a, [wWaterNextLine]
	ld [wWaterLine], a
	ld a, [wEdgeColumnX]
	inc a
	jr z, .no_column
	xor a
	ldh [rVBK], a
	ld de, wEdgeColumn
	call .write_column
	ld a, $01
	ldh [rVBK], a
	ld de, wEdgeColumn + 1
	call .write_column
	ld a, $ff
	ld [wEdgeColumnX], a
.no_column:
	ld a, [wEdgeRowY]
	inc a
	jr z, .no_row
	xor a
	ldh [rVBK], a
	ld de, wEdgeRow
	call .write_row
	ld a, $01
	ldh [rVBK], a
	ld de, wEdgeRow + 1
	call .write_row
	ld a, $ff
	ld [wEdgeRowY], a
.no_row:
	; then as many tiles as fit
	ld a, WRAM_UPLOADS
	ldh [rSVBK], a
	xor a
	call .upload_tiles
	ld a, $01
.upload_tiles:
	ldh [rVBK], a
	ld e, a
	or HIGH(wUploads)
	ld h, a
	level_half
	ld d, HIGH(wUploadHead)
	ld a, LOW(wUploadTail)
	add a, e
	ld e, a
	ld a, [de]
	ld b, a                         ; b = tail
	dec e
	dec e
	ld a, [de]
	ld l, a                         ; l = head
.next_tile:
	ld a, l
	cp b
	jr z, .uploaded
	ldh a, [rLY]
	cp $98
	jr nc, .uploaded
	cp $90
	jr c, .uploaded
	call CopyTileNow
	jr .next_tile

.uploaded:
	ld a, l
	ld [de], a
	low_half
	ret

.write_column:
	ld hl, wEdgeColumnX
	ld a, [hli]
	ld b, a
	call GetBGMapAddress
	ld bc, $0020
	ld a, WINDOW_H / 7
.next_cells:
	push af
	REPT 7
	ld a, [de]
	inc e
	inc e
	ld [hl], a
	add hl, bc
	res 2, h
	ENDR
	pop af
	dec a
	jr nz, .next_cells
	ret

.write_row:
	ld hl, wEdgeRowX
	ld a, [hli]
	ld b, a
	call GetBGMapAddress
	ld a, l
	and $1f
	cpl
	add a, $21
	ld c, a                         ; cells up to the right edge of the BG map
	ld b, WINDOW_W
	cp b
	jr nc, .row_part
	push hl
	ld b, a
	call .row_part
	pop hl
	ld a, l
	and $e0
	ld l, a
	ld a, WINDOW_W
	sub c
	ld b, a
.row_part:
	ld a, [de]
	inc e
	inc e
	ld [hli], a
	dec b
	jr nz, .row_part
	ret


; b = BG map column, [hl] = BG map row; returns the address in hl
GetBGMapAddress::
	ld a, [hl]
	and $1f
	swap a
	rlca
	ld l, a
	and $03
	or $98
	ld h, a
	ld a, l
	and $e0
	or b
	ld l, a
	ret


; Copies the tile of the wUploads entry at hl with a DMA that stops the CPU, so only outside of the picture
CopyTileNow::
	call SetTileCopy
	xor a
	ldh [rHDMA5], a
	ret


SetTileCopy::
	ld a, [hli]
	ld [rROMB0], a
	ld a, [hli]
	ldh [rHDMA1], a
	ld a, [hli]
	ldh [rHDMA2], a
	swap a
	ldh [rHDMA4], a
	ld a, [hl]
	inc l
	ldh [rHDMA3], a
	ret


; Copies the waiting tiles, one a line while the picture is drawn; c = 4 * the number that may stay waiting, + 1
FlushTiles::
	ld c, $01
.leave_some:
	ld a, WRAM_UPLOADS
	ldh [rSVBK], a
	xor a
	call .one_bank
	ld a, $01
.one_bank:
	ldh [rVBK], a
	ld e, a
	or HIGH(wUploads)
	ld h, a
	level_half
	ld d, HIGH(wUploadHead)
	ld a, LOW(wUploadHead)
	add a, e
	ld e, a
	ld a, [de]
	ld l, a
.next_tile:
	inc e
	inc e
	ld a, [de]
	dec e
	dec e
	sub l
	cp c
	jr c, .done
	ldh a, [rLY]
	cp $90
	jr c, .in_picture
	cp $98
	jr nc, .next_line
	call CopyTileNow
	jr .next_tile

.next_line:
	ldh a, [rLY]
	or a
	jr nz, .next_line
.in_picture:
	call SetTileCopy
.wait_not_hblank:
	ldh a, [rSTAT]
	and $03
	jr z, .wait_not_hblank
	ld a, $80
	ldh [rHDMA5], a
.wait_hdma:
	ldh a, [rHDMA5]
	rlca
	jr nc, .wait_hdma
	jr .next_tile

.done:
	ld a, l
	ld [de], a
	low_half
	ret


; Moves the window along with the camera, at most one column and one row a frame. It reaches one tile past the screen,
; and two on the side that it moves to when that is left or right.
UpdateMapScroll::
	ld a, [wRoomWater + 1]
	or a
	jr z, .no_water
	rst_farcall Water_Tick
.no_water:
	; tiles that are still waiting from the frame before: a VBlank with new cells has no time for them
	ld hl, wUploadHead
	ld a, [hli]
	ld b, [hl]
	inc l                           ; wUploadTail
	sub [hl]
	ld c, a
	inc l
	ld a, b
	sub [hl]
	or c
	push af
	call MoveWindow
	pop af
	ld c, $01
	jr nz, FlushTiles.leave_some    ; they would be seen missing if they waited longer
	; copy the new tiles now if there is time left in the frame, otherwise only those that the next VBlank is too short for
	ldh a, [rLY]
	cp $60
	jr c, .copy
	ld c, 4 * 2 + 1
.copy:
	jr FlushTiles.leave_some


MoveWindow::
	ld hl, hCameraX
	ld bc, $0102                    ; tiles left of the screen: going right, going left
	ldh a, [hMapFlags]
	and $10
	call GetWindowTarget
	ld hl, wWindowX
	ld a, e
	sub [hl]
	ld c, a
	inc l
	ld a, d
	sbc a, [hl]
	ld b, a
	or c
	jr z, .rows
	bit 7, b
	jr nz, .move_left
	xor a
	call WalkWindowColumn.release
	ld hl, wWindowX
	inc [hl]
	jr nz, .right_moved
	inc l
	inc [hl]
.right_moved:
	ld a, WINDOW_W - 1
	call WalkWindowColumn
	jr .rows

.move_left:
	ld a, WINDOW_W - 1
	call WalkWindowColumn.release
	ld hl, wWindowX
	ld a, [hl]
	sub $01
	ld [hli], a
	jr nc, .left_moved
	dec [hl]
.left_moved:
	xor a
	call WalkWindowColumn
.rows:
	ld hl, hCameraY
	ld b, $01
	xor a
	call GetWindowTarget
	ld hl, wWindowY
	ld a, e
	sub [hl]
	ld c, a
	inc l
	ld a, d
	sbc a, [hl]
	ld b, a
	or c
	ret z
	bit 7, b
	jr nz, .move_up
	xor a
	call WalkWindowRow.release
	ld hl, wWindowY
	inc [hl]
	jr nz, .down_moved
	inc l
	inc [hl]
.down_moved:
	ld a, WINDOW_H - 1
	jr WalkWindowRow

.move_up:
	ld a, WINDOW_H - 1
	call WalkWindowRow.release
	ld hl, wWindowY
	ld a, [hl]
	sub $01
	ld [hli], a
	jr nc, .up_moved
	dec [hl]
.up_moved:
	xor a

; a = row of the window: takes its tiles into VRAM and hands it to WriteScrollEdges
WalkWindowRow::
	ld c, $00
	jr .start

.release:
	ld c, $01
.start:
	ld hl, wWindowY
	add a, [hl]
	ld [wWalkY], a
	ld b, a
	inc l
	ld a, $00
	adc a, [hl]
	ld [wWalkY + 1], a
	ld hl, wWindowX
	ld de, wWalkX
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hl]
	ld [de], a
	ld hl, wWalkStep
	ld a, $02
	ld [hli], a
	inc l
	ld a, WINDOW_W
	ld [hli], a
	ld [hl], c
	dec c
	jr z, ReleaseCells
	ld a, b
	and $1f
	ld [wEdgeRowY], a
	ld a, [wWindowX]
	and $1f
	ld [wEdgeRowX], a
	ld a, LOW(wEdgeRow)
	ld [wEdgePointer], a
	jp WalkCells


; a = column of the window
WalkWindowColumn::
	ld c, $00
	jr .start

.release:
	ld c, $01
.start:
	ld hl, wWindowX
	add a, [hl]
	inc l
	ld b, a
	ld [wWalkX], a
	ld a, $00
	adc a, [hl]
	ld [wWalkX + 1], a
	ld hl, wWindowY
	ld de, wWalkY
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hl]
	ld [de], a
	ld hl, wWalkStep
	ld a, $04
	ld [hli], a
	inc l
	ld a, WINDOW_H
	ld [hli], a
	ld [hl], c
	dec c
	jr z, ReleaseCells
	ld a, b
	and $1f
	ld [wEdgeColumnX], a
	ld a, [wWindowY]
	and $1f
	ld [wEdgeColumnY], a
	ld a, LOW(wEdgeColumn)
	ld [wEdgePointer], a
	jr WalkCells


; Lets the tiles of wWalkCount cells go, from wWalkX, wWalkY on. Which they are is in wShownTiles.
ReleaseCells::
	call GetShownCell
	ld a, [wWalkCount]
	ld b, a
.next_cell:
	ld a, [de]
	or a
	jr z, .advance
	ld l, a
	set 2, d
	ld a, [de]
	res 2, d
	rrca
	rrca
	rrca
	and $01
	or HIGH(wTileUses)
	ld h, a
	ld a, [hl]
	cp $ff
	jr z, .advance
	dec a
	ld [hl], a
	jr nz, .advance
	; nothing shows it any more: put it at the end of the free ones
	set 2, h                        ; wTileOwnerHigh
	bit 7, [hl]
	jr nz, .advance
	set 7, [hl]
	set 1, h                        ; wFreeTiles
	ld a, [de]
	ld c, a
	push de
	ld d, HIGH(wFreeTail)
	ld a, h
	and $01
	add a, LOW(wFreeTail)
	ld e, a
	ld a, [de]
	ld l, a
	inc a
	ld [de], a
	ld [hl], c
	pop de
.advance:
	ld a, [wWalkStep]
	bit 1, a
	jr z, .down
	ld a, e
	inc a
	xor e
	and $1f
	xor e
	ld e, a
	dec b
	jp nz, .next_cell
	ret

.down:
	ld a, e
	add a, $20
	ld e, a
	jr nc, .same_page
	inc d
	res 2, d
.same_page:
	dec b
	jp nz, .next_cell
	ret


; de = the place of the cell wWalkX, wWalkY in wShownTiles, whose bank is mapped
GetShownCell::
	ld a, WRAM_TILE_LISTS
	ldh [rSVBK], a
	ld a, [wWalkX]
	and $1f
	ld b, a
	ld hl, wWalkY
	call GetBGMapAddress
	set 6, h                        ; HIGH(wShownTiles) instead of $98
	ld d, h
	ld e, l
	ret


; Goes along wWalkCount cells of the map from wWalkX, wWalkY: takes their tiles into VRAM, and writes their numbers and
; attributes at wEdgePointer and into wShownTiles.
WalkCells::
	call GetShownCell
	ld hl, wShownPointer
	ld a, e
	ld [hli], a
	ld [hl], d
	ld a, [wWalkCount]
	ld [wWalkTotal], a
.next_block:
	call GetBlock
	ld a, WRAM_TILE_PLACES
	ldh [rSVBK], a
.next_quarter:
	ld a, [hli]                     ; de = the cell in the quarter
	ld d, [hl]
	ld e, a
	and $07
	ld hl, wQuarterBank
	add a, [hl]
	ld [rROMB0], a
	inc l                           ; wQuarterNow
	ld [hl], a
	ld a, e
	and $f8
	ld hl, wQuarterCell
	or [hl]
	ld e, a
.next_cell:
	ld a, [de]                      ; hl = place of the cell's tile
	inc e
	ld l, a
	ld a, [de]
	dec e
	ld b, a
	and $78
	rrca
	rrca
	rrca
	or HIGH(wTilePlace)
	ld h, a
	ld a, [hl]
	or a
	call z, PlaceTile
	ld c, a                         ; c = VRAM tile, l = tile
	ld a, WRAM_TILE_LISTS
	ldh [rSVBK], a
	ld a, l
	and $01
	or HIGH(wTileUses)
	ld h, a
	ld l, c
	inc [hl]
	jr nz, .counted
	dec [hl]
.counted:
	ld a, b
	and $87
	bit 0, h
	jr z, .got_attr
	or $08
.got_attr:
	ld hl, wEdgePointer
	ld l, [hl]
	ld [hl], c
	inc l
	ld [hli], a
	ld a, l
	ld [wEdgePointer], a
	ld a, WRAM_TILE_PLACES
	ldh [rSVBK], a
	ld hl, wWalkCount
	dec [hl]
	jr z, .done
	ld hl, wWalkStep
	ld a, e
	add a, [hl]
	ld e, a
	and [hl]
	jp nz, .next_cell
	; the next quarter, from its first cell in this direction
	ld a, [hli]
	ld c, a
	cpl
	and [hl]                        ; wQuarterCell
	ld [hl], a
	ld hl, wBlockPointer
	ld a, [hl]
	add a, c
	ld [hli], a
	ld h, [hl]
	ld l, a
	and c
	jr z, .leave_block
	ld a, [wBlockBankNow]
	ld [rROMB0], a
	jr .next_quarter

.leave_block:
	ld hl, wWalkX
	bit 1, c
	jr nz, .to_next_block
	ld l, LOW(wWalkY)
.to_next_block:
	ld a, [hl]
	and $fc
	add a, $04
	ld [hli], a
	jp nc, .next_block
	inc [hl]
	jp .next_block

.done:
	low_half
	; what the BG map shows there from the next VBlank on
	ld a, WRAM_TILE_LISTS
	ldh [rSVBK], a
	ld a, [wWalkTotal]
	ld b, a
	add a, a
	ld c, a
	ld a, [wEdgePointer]
	sub c
	ld e, a
	ld d, HIGH(wEdgeColumn)
	ld a, [wWalkStep]
	ld hl, wShownPointer
	bit 1, a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jr z, .next_shown_down
.next_shown:
	ld a, [de]
	inc e
	ld [hl], a
	set 2, h
	ld a, [de]
	inc e
	ld [hl], a
	res 2, h
	ld a, l
	inc a
	xor l
	and $1f
	xor l
	ld l, a
	dec b
	jr nz, .next_shown
	ret

.next_shown_down:
	ld a, [de]
	inc e
	ld [hl], a
	set 2, h
	ld a, [de]
	inc e
	ld [hl], a
	res 2, h
	ld a, l
	add a, $20
	ld l, a
	jr nc, .same_page
	inc h
	res 2, h
.same_page:
	dec b
	jr nz, .next_shown_down
	ret


; Points hl at the quarter of the block at wWalkX, wWalkY, and maps the block's bank. wQuarterCell becomes the place of the
; cell in the quarter
GetBlock::
	call GetMapCell
	level_half
	ld a, [wMapRomBank]
	or a
	jr nz, .in_rom
	inc a
	ldh [rSVBK], a
	ld c, [hl]
	inc a
	ldh [rSVBK], a
	ld b, [hl]                      ; bc = block number
	jr .got_number

.in_rom:
	ld [rROMB0], a
	ld c, [hl]
	inc a
	ld [rROMB0], a
	ld b, [hl]
.got_number:
	ld a, [wWalkY]
	ld e, a
	ld a, [wWalkX]
	ld d, a
	and $01                         ; cell in the quarter: bit 0 of x * 2, bit 0 of y * 4
	add a, a
	bit 0, e
	jr z, .got_cell
	or $04
.got_cell:
	ld [wQuarterCell], a
	ld a, d
	and $02                         ; quarter: bit 1 of x * 2, bit 1 of y * 4
	bit 1, e
	jr z, .got_quarter
	or $04
.got_quarter:
	ld e, a
	ld a, b                         ; hl = $4000 + 8 * (block modulo 2048)
	and $f8
	rrca
	rrca
	rrca
	ld d, a
	ldh a, [hMapBlockBank]
	add a, d
	ld [wBlockBankNow], a
	ld [rROMB0], a
	ld a, c
	rlca
	rlca
	rlca
	ld c, a
	and $07
	ld d, a
	ld a, b
	and $07
	add a, a
	add a, a
	add a, a
	or d
	or $40
	ld h, a
	ld a, c
	and $f8
	or e
	ld l, a
	ld [wBlockPointer], a
	ld a, h
	ld [wBlockPointer + 1], a
	ret


; hl = address of the block at wWalkX, wWalkY in the map layers. Outside of the map it is the nearest one: the window is a
; little larger than the screen.
GetMapCell::
	ld a, WRAM_MAP_ROWS
	ldh [rSVBK], a
	ld hl, wWalkY
	call .get_block_position
	ld a, h
	or HIGH(wMapRows)
	ld h, a
.next_row_up:
	set 1, h
	ld d, [hl]
	res 1, h
	ld a, d
	or a
	jr nz, .got_row
	dec hl
	jr .next_row_up

.got_row:
	ld e, [hl]
	ld hl, wWalkX
	call .get_block_position
	call LimitMapColumn
	add hl, de
	ret

.get_block_position:
	ld a, [hli]
	ld h, [hl]
	bit 7, h
	jr z, .not_negative
	xor a
	ld h, a
.not_negative:
	srl h
	rra
	srl h
	rra
	ld l, a
	ret


; hl = column of blocks: not farther right than the last one. Returns the map's width in bc.
LimitMapColumn::
	ld a, [wMapWidth]
	ld c, a
	ld a, [wMapWidth + 1]
	ld b, a
	ld a, l
	sub c
	ld a, h
	sbc a, b
	ret c
	ld h, b
	ld l, c
	dec hl
	ret


; hl = wTilePlace entry of a tile that is not in VRAM: gives it a place there and has it copied. Returns the place in a;
; keeps b, de and hl. WRAM_TILE_PLACES is mapped before and after.
PlaceTile::
	push bc
	push de
	push hl
	ld a, WRAM_TILE_LISTS
	ldh [rSVBK], a
	ld a, l
	and $01
	ld e, a                         ; e = VRAM bank
.take_free:
	ld h, HIGH(wFreeHead)
	ld a, LOW(wFreeHead)
	add a, e
	ld l, a
	ld b, [hl]
	inc l
	inc l
	ld a, [hl]
	cp b
	ld c, $00
	jp z, .placed                   ; none left: can't happen in a room that the converter has passed
	dec l
	dec l
	inc [hl]
	ld l, b
	ld a, e
	or HIGH(wFreeTiles)
	ld h, a
	ld c, [hl]                      ; c = VRAM tile
	res 1, h                        ; wTileOwnerHigh
	ld l, c
	res 7, [hl]
	res 2, h                        ; wTileUses
	ld a, [hl]
	or a
	jr nz, .take_free               ; in use again since it was let go
	set 1, h                        ; wTileOwnerLow
	ld b, [hl]
	pop de                          ; de = wTilePlace entry
	push de
	ld [hl], e
	inc h
	inc h
	ld a, [hl]
	and $0f
	or HIGH(wTilePlace)
	push af
	ld a, d
	and $0f
	ld [hl], a
	pop af
	ld h, a
	ld l, b
	ld a, WRAM_TILE_PLACES
	ldh [rSVBK], a
	ld [hl], $00                    ; the tile that was there is gone
	ld a, c
	ld [de], a
	; entry in wUploads
	ld a, WRAM_UPLOADS
	ldh [rSVBK], a
	ld h, HIGH(wUploadTail)
	ld a, e
	and $01
	ld b, a
	add a, LOW(wUploadTail)
	ld l, a
	ld a, [hl]
	add a, $04
	ld [hld], a
	dec l
	cp [hl]                         ; one more would fill the ring
	push af
	sub $04
	ld l, a
	ld a, b
	or HIGH(wUploads)
	ld h, a
	ld a, d
	and $0f
	ld d, a
	push hl
	ld hl, wRoomTileBase
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	ld d, h
	ld e, l
	pop hl
	ld a, d
	rrca
	rrca
	and $3f
	ld b, a
	ld a, [wRoomTileBank]
	add a, b
	ld [hli], a
	ld a, d                         ; source: $4000 + 16 * (tile modulo 1024)
	and $03
	ld d, a
	swap d
	ld a, e
	swap a
	and $0f
	or d
	or $40
	ld [hli], a
	ld a, c
	and $0f
	ld d, a
	ld a, e
	swap a
	and $f0
	or d
	ld [hli], a
	ld a, c                         ; target: tiles 0-127 at $9000, 128-255 at $8800
	swap a
	and $0f
	bit 3, a
	jr nz, .got_target
	or $10
.got_target:
	ld [hl], a
	pop af
	jr nz, .placed
	push bc
	call FlushTiles
	level_half
	ld a, [wQuarterNow]
	ld [rROMB0], a
	pop bc
.placed:
	ld a, WRAM_TILE_PLACES
	ldh [rSVBK], a
	ld a, c
	pop hl
	pop de
	pop bc
	ret


; hl = camera position, b, c = tiles in front of the screen for Z set and clear; returns the window's first tile in de
GetWindowTarget::
	jr z, .got_margin
	ld b, c
.got_margin:
	ld a, [hli]
	ld d, [hl]
	srl d
	rra
	srl d
	rra
	srl d
	rra
	sub b
	ld e, a
	ret nc
	dec d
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
	ldh a, [hMapTerrainBank] ; such a room has only one
	ld [rROMB0], a
	ld a, e
	or a
	ret


; The part of GetTerrainUnderObject that goes along a column of the map, for a map in ROM. hl = the object's cell, bc = cells
; in a row, d = high byte of the column in a terrain type. Returns the ground's height and flags in a, its type in e and
; carry clear, or carry: z = nothing below, nz = solid up to the top
SearchRomTerrain::
	call ReadRomTerrain
	jr z, .none_here
	ld a, [de]
	bit 5, a
	ret z
	rrca
	jr nc, .none_here
.rom_up:
	ldh a, [hTerrainTemp]
	dec a
	ldh [hTerrainTemp], a
	call ReadRomTerrainAbove
	jr z, .rom_up
	inc a
	jr z, .solid_to_top
	ld a, [de]
	bit 5, a
	jr nz, .rom_up
	ret

.none_here:
	push hl
	call ReadRomTerrainAbove
	inc a
	jr z, .none_above
	ldh a, [hTerrainTemp + 1]
	and $1f
	add a, $80 + 32 - 12 + 1
	ld l, a
	ld a, [de]
	cp l
	jr nc, .rom_above
.none_above:
	pop hl
	jr .rom_down

.rom_above:
	pop hl
	ld l, a
	ld a, $ff
	ldh [hTerrainTemp], a
	ld a, l
	ret

.rom_down:
	ldh a, [hTerrainTemp]
	inc a
	ldh [hTerrainTemp], a
	add hl, bc
	call ReadRomTerrain
	jr z, .rom_down
	inc a
	jr z, .below_map
	ld a, [de]
	bit 5, a
	jr nz, .rom_down
	ret

; z: not found
.below_map:
	scf
	ret

; nz
.solid_to_top:
	dec a
	scf
	ret


IF DEF(LEVELS_8MIB)
; The end of GetTerrainUnderObject; there is no more room next to it
EndTerrainUnderObject::
	low_half
	pop af
	ld [rROMB0], a
	ret
ENDC


; For LoadMap, which is in LEVEL_DATA_BANK: unpacks de in the room's bank c to hl in WRAM bank a
UnpackLayer::
	ldh [rSVBK], a
	ld a, c
	ld [rROMB0], a
	level_half
	call Decompress
	low_half
	ld a, LEVEL_DATA_BANK
	ld [rROMB0], a
	ret


; Loads the window around the camera and draws it. The picture is on, but black.
DrawMapScreen::
	ld a, LEVEL_DATA_BANK
	ld [rROMB0], a
	call InitWindow
	xor a
.next_column:
	push af
	call WalkWindowColumn
	call FlushTiles
	ld hl, wEdgeColumnX
	ld a, [hli]
	ld b, a
	call GetBGMapAddress
	ld de, wEdgeColumn
	ld bc, $0020
	ld a, WINDOW_H
.next_cell:
	push af
	call WriteCellSafely
	add hl, bc
	res 2, h
	pop af
	dec a
	jp nz, .next_cell
	pop af
	inc a
	cp WINDOW_W
	jr nz, .next_column
	ld a, $ff
	ld [wEdgeColumnX], a
	ld [wEdgeRowY], a
	ret


; Writes the tile and attribute at de to the BG map at hl while the picture is on
WriteCellSafely::
	xor a
	call .write
	ld a, $01
.write:
	ldh [rVBK], a
.wait:
	ldh a, [rSTAT]
	and $02
	jr nz, .wait
	ld a, [de]
	ld [hl], a
	inc e
	ret


; Changes a rectangle of blocks, but not in a room whose map stays in ROM. hl points to the data in LEVEL_DATA_BANK: column, row, width, height, then for each block
; its number (word) and terrain
ApplyMapPatch::
	ld a, [$4000]
	push af
	ld a, LEVEL_DATA_BANK
	ld [rROMB0], a
	call PatchMap
	pop af
	ld [rROMB0], a
	ret


; b = row, c = column of a block (up to 255), hl = its new number (word) and terrain, in the bank that is mapped. Returns hl after them,
; and leaves WRAM bank 4 mapped as RunObjects needs it
SetMapCell::
	ld a, [wMapRomBank]
	or a
	ret nz
	ld a, [$4000]
	push af
	ldh a, [rVBK]
	push af
	ld a, [hli]
	ld [wPatchBlock], a
	ld a, [hli]
	ld [wPatchBlock + 1], a
	ld a, [hli]
	push hl
	push af
	ld hl, wWalkCell                ; the block's position in tiles
	ld a, c
	add a, a
	add a, a
	ld [hli], a
	ld a, c
	rlca
	rlca
	and $03
	ld [hli], a
	ld a, b
	add a, a
	add a, a
	ld [hli], a
	ld a, b
	rlca
	rlca
	and $03
	ld [hl], a
	ld a, $01
	call .walk_block
	call .set_walk
	call GetMapCell
	ld a, $01
	ldh [rSVBK], a
	ld a, [wPatchBlock]
	ld [hl], a
	ld a, $02
	ldh [rSVBK], a
	ld a, [wPatchBlock + 1]
	ld [hl], a
	ld a, $03
	ldh [rSVBK], a
	pop af
	ld [hl], a
	xor a
	call .walk_block
	pop hl
	pop af
	ldh [rVBK], a
	ld a, $04
	ldh [rSVBK], a
	pop af
	ld [rROMB0], a
	ret

; a = wWalkRelease: goes through those of the block's 16 tiles that are in the window
.walk_block:
	ld [wWalkRelease], a
	ld b, $00
.next_tile:
	push bc
	call .set_walk
	ld a, b
	and $03
	ld hl, wWalkX
	add a, [hl]
	ld [hl], a
	ld a, b
	rrca
	rrca
	and $03
	ld hl, wWalkY
	add a, [hl]
	ld [hl], a
	ld hl, wWindowY
	sub [hl]
	ld c, a
	inc l
	ld a, [wWalkY + 1]
	sbc a, [hl]
	jr nz, .not_shown
	ld a, c
	cp WINDOW_H
	jr nc, .not_shown
	ld hl, wWindowX
	ld a, [wWalkX]
	sub [hl]
	ld c, a
	inc l
	ld a, [wWalkX + 1]
	sbc a, [hl]
	jr nz, .not_shown
	ld a, c
	cp WINDOW_W
	jr nc, .not_shown
	ld a, $01
	ld [wWalkCount], a
	ld a, LOW(wEdgeColumn)
	ld [wEdgePointer], a
	ld a, [wWalkRelease]
	or a
	jr z, .take
	call ReleaseCells
	jr .not_shown

.take:
	call WalkCells
	call FlushTiles
	ld a, [wWalkX]
	and $1f
	ld b, a
	ld hl, wWalkY
	call GetBGMapAddress
	ld de, wEdgeColumn
	call WriteCellSafely
.not_shown:
	pop bc
	inc b
	bit 4, b
	jr z, .next_tile
	ret

.set_walk:
	ld hl, wWalkCell
	ld de, wWalkX
	ld c, $04
.copy:
	ld a, [hli]
	ld [de], a
	inc e
	dec c
	jr nz, .copy
	ret
