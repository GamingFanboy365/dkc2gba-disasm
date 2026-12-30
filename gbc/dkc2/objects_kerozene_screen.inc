; Donkey Kong Country 2: how Kerozene, the boss of Stronghold Showdown, is
; drawn.
;
; He is wider than the screen, too much for 40 sprites, so he is part of the
; room's picture, made by dkc2/tools/kerozene_convert.py. The room fits into the
; BG map from side to side: nothing is loaded while the view moves, and the 512
; places for tiles are his alone.
;
;   rows 0-9    the sky
;   rows 10-22  he, from line 30 of the room on while he stands up
;   rows 23-31  the wall, lines 110-181 of the room
;
; The LCD interrupt changes the scroll register at the top of the battlements:
; above it he moves up and down, and the wall hides the rest of him. Under that
; line what is seen of him between the battlements is drawn anew.
; His head, his hands and those gaps are lists of cells of the BG map that have
; a tile of their own. A new picture is compared with the one that is there, and
; the tiles that differ wait in wUploads as those of other rooms do. The
; attributes go there, too, as rows of 16 cells out of WRAM.

; numbers and tables made by the tool: the split between him and the wall, tiles, cells, pictures
INCLUDE "build/gen/objects/kerozene.inc"

DEF KZ_CAMERA_Y EQU 35  ; the view does not move up or down here
DEF KZ_REST_Y   EQU 74  ; height of his head while he stands up
DEF KZ_LINE     EQU KZ_SPLIT - KZ_CAMERA_Y ; line of the screen where the wall begins
DEF KZ_TOP_AGAIN EQU 6
DEF KZ_WALL_SCY EQU 23 * 8 - KZ_LINE
DEF KZ_SKY_SCY  EQU 10 * 8 - 30 + KZ_CAMERA_Y ; + KZ_REST_Y - Y of his head
DEF KZ_LOWEST   EQU KZ_REST_Y + KZ_SKY_SCY - 2 ; Y of the head: out of sight

; WRAM bank 5: a page for each byte of a cell, for the head and the left hand,
; and once more for the right hand and the gaps
	RSRESET
DEF KZ_WANT_LO  RB 1
DEF KZ_SHOWN_LO RB 1
DEF KZ_WANT_HI  RB 1
DEF KZ_SHOWN_HI RB 1
DEF KZ_MAP_LO   RB 1
DEF KZ_MAP_HI   RB 1 ; bit 6: VRAM bank of its tile
DEF KZ_PLACE    RB 1
DEF KZ_GROUP    RB 0

; WRAM bank 7, behind wUploads
DEF wKzAttributes EQU $d800 ; (1024 bytes) as in the BG map
DEF wKzNumbers    EQU $dc00 ; (1024 bytes) of the tiles, only at the start

; Pieces of him
	RSRESET
DEF KZ_HEAD  RB 1
DEF KZ_LEFT  RB 1
DEF KZ_RIGHT RB 1
DEF KZ_GAPS  RB 1
DEF KZ_PIECES RB 0

DEF KZ_NO_PICTURE EQU $ff

; What an own level has here (snowflakes) is free: a little code, because bank 0
; is full, and the variables.
Kerozene_RamCode:
LOAD UNION "DKC2 room RAM code", WRAM0[$c480]
wKzLCD:
	push af
	ldh a, [rLYC]
	cp KZ_LINE - 1
	jr nz, .top
.wait_hblank:
	ldh a, [rSTAT]
	and $03
	jr nz, .wait_hblank
	ld a, [wKzWall]
	ldh [rSCY], a
	ld a, WATER_RESET_LINE
	jr .got_line

.top:
	cp WATER_RESET_LINE
	ld a, [wKzSky]
	ldh [rSCY], a
	ld a, KZ_LINE - 1
	jr nz, .got_line
	; once more, because WriteScrollEdges may be late
	ld a, [wKzTops]
	inc a
	ld [wKzTops], a
	ld a, KZ_TOP_AGAIN
.got_line:
	ldh [rLYC], a
	; as Water_LCDInterrupt: on at the start of a line
.wait_line:
	ldh a, [rSTAT]
	and $03
	jr z, .wait_line
	pop af
	reti

; c bytes (0 = 256) from hl in bank $100 + a to de
wKzCopy:
	ld [rROMB0], a
	ld a, $01
	ld [rROMB1], a
.next_byte:
	ld a, [hli]
	ld [de], a
	inc de
	dec c
	jr nz, .next_byte
	xor a
	ld [rROMB1], a
	ld a, BANK(Kerozene_RamCode)
	ld [rROMB0], a
	ret
wKzCodeEnd:
ENDL
DEF KZ_RAM_CODE_SIZE EQU wKzCodeEnd - wKzLCD

	RSSET $c4d0
DEF wKzSky      RB 1 ; rSCY above the wall
DEF wKzWall     RB 1 ; and from there on
DEF wKzNextSky  RB 1 ; for the next picture
DEF wKzNextWall RB 1
DEF wKzPictures RB KZ_PIECES ; the picture each piece is to show
DEF wKzLoaded   RB KZ_PIECES ; the one that was compared last
DEF wKzCell     RB KZ_PIECES ; the cell to look at next
DEF wKzWaiting  RB 1 ; tiles and rows sent in this frame: a line of the picture for each
DEF wKzTops     RB 1 ; tops of pictures since the last call
DEF wKzBase     RB 1 ; page of the piece
DEF wKzTile     RB 2
DEF wKzPlace    RB 1
DEF wKzBank     RB 1 ; VRAM bank
DEF wKzRow      RB 2 ; address of the row of attributes that has changed, high byte 0 = none
DEF wKzCount    RB 1 ; cells of the piece that are left
DEF wKzGlows    RB 1 ; not 0: his colours glow
DEF wKzGlow     RB 1 ; frame of 128
DEF wKzVarsEnd  RB 0
ASSERT wKzCodeEnd <= $c4d0

; ---------------------------------------------------------------------------
; Draws the room and makes the engine draw no other. Takes a few frames, while
; all is still black. bc is kept.
Kerozene_SetUpScreen:
	push bc
	ld hl, Kerozene_RamCode
	ld de, wKzLCD
	ld b, KZ_RAM_CODE_SIZE
.next_byte:
	ld a, [hli]
	ld [de], a
	inc de
	dec b
	jr nz, .next_byte

	ld a, $01
	ld [wLevelHalf], a ; the room is there, too
	ld a, $ff
	ld [wEdgeColumnX], a
	ld [wEdgeRowY], a
	inc a
	ld hl, wUploadHead
	ld [hli], a
	ld [hli], a
	ld [hli], a
	ld [hl], a

	; the BG map
	ld a, WRAM_UPLOADS
	ldh [rSVBK], a
	ld de, Kerozene_Map
	ld hl, wKzNumbers
	call .copy_pages
	ld hl, wKzAttributes
	call .copy_pages
	; the cells of the pieces; none shows anything yet
	ld a, WRAM_TILE_PLACES
	ldh [rSVBK], a
	ld hl, $d000
	ld bc, $0100 * 2 * KZ_GROUP
	ld a, $ff
	call FillMemory
	ld de, Kerozene_Cells
	ld hl, $d000 + $0100 * KZ_MAP_LO
	ld a, 3
	call .copy
	ld hl, $d000 + $0100 * (KZ_GROUP + KZ_MAP_LO)
	ld a, 3
	call .copy

	ld hl, wKzPictures
	ld b, KZ_PIECES * 2
	ld a, KZ_NO_PICTURE
.next_piece:
	ld [hli], a
	dec b
	jr nz, .next_piece
	xor a
	ld [wKzNextSky], a
	ld [wKzSky], a
	ld a, KZ_WALL_SCY
	ld [wKzNextWall], a
	ld [wKzWall], a

	; the tiles that stay, each at its own number
	ld a, WRAM_UPLOADS
	ldh [rSVBK], a
	ld de, 0
.next_tile:
	push de
	ld a, e
	and $01
	ld [wKzBank], a
	ld a, d
	rra
	ld a, e
	rra
	ld [wKzPlace], a
	call Kerozene_QueueTile
	pop de
	inc de
	ld a, e
	and $1f
	call z, .flush
	ld a, e
	cp LOW(KZ_STILL)
	jr nz, .next_tile
	ld a, d
	cp HIGH(KZ_STILL)
	jr nz, .next_tile
	call .flush
	ld de, $9800
.next_row:
	ld hl, wKzNumbers - wKzAttributes
	ld c, 0
	call Kerozene_QueueRow
	ld hl, 0
	ld c, 1
	call Kerozene_QueueRow
	ld a, e
	add a, 16
	ld e, a
	jr nc, .got_row
	inc d
.got_row:
	and $70
	call z, .flush
	ld a, d
	cp $9c
	jr nz, .next_row

	ld hl, Kerozene_Palettes
	ld de, wBGPalettes
	ld b, 64
.next_colour:
	ld a, [hli]
	ld [de], a
	inc de
	dec b
	jr nz, .next_colour
	ld hl, wPaletteUpdate
	set 0, [hl]

	; Water_Tick calls Kerozene_UpdateScreen from now on
	ld a, WATER_IS_OTHER
	ld [wWaterState], a
	ld [wRoomWater + 1], a
	di
	ld hl, wLCDTrampoline + 1
	ld a, LOW(wKzLCD)
	ld [hli], a
	ld [hl], HIGH(wKzLCD)
	ld a, WATER_RESET_LINE
	ldh [rLYC], a
	ld a, $40 ; interrupt at rLYC
	ldh [rSTAT], a
	ld hl, rIF
	res 1, [hl]
	ld a, $03
	ldh [rIE], a
	ei
	ld a, $04
	ldh [rSVBK], a
	pop bc
	ret

.flush:
	push de
	rst_farcall FlushTiles
	pop de
	ret

.copy_pages:
	ld a, 4
; a pages to hl, from where the entry at de says
.copy:
	ld b, a
	ld a, [de]
	ldh [hTempX], a
	inc de
	ld a, [de]
	ld c, a
	inc de
	ld a, [de]
	inc de
	push de
	ld d, h
	ld e, l
	ld h, a
	ld l, c
.next_page:
	ld c, 0
	ldh a, [hTempX]
	call wKzCopy
	dec b
	jr nz, .next_page
	pop de
	ret


; de = tile, to place wKzPlace of VRAM bank wKzBank. WRAM_UPLOADS is there. Keeps bc.
Kerozene_QueueTile:
	ld a, [wKzBank]
	add a, LOW(wUploadTail)
	ld l, a
	ld h, HIGH(wUploadTail)
	ld a, [hl]
	push hl
	ld l, a
	ld a, [wKzBank]
	add a, HIGH(wUploads)
	ld h, a
	ld a, d
	rrca
	rrca
	and $03
	add a, KZ_TILE_BANK
	ld [hli], a
	ld a, d
	and $03
	swap a
	or $40
	ld d, a
	ld a, e
	swap a
	and $0f
	or d
	ld [hli], a
	ld a, e
	and $0f
	swap a
	ld d, a
	ld a, [wKzPlace]
	and $0f
	or d
	ld [hli], a
	ld a, [wKzPlace]
	swap a
	and $0f
	bit 3, a
	jr nz, .got_page
	or $10
.got_page:
	or $80
	ld [hli], a
Kerozene_EndQueue:
	ld a, l
	pop hl
	ld [hl], a
	ret

; 16 cells of the BG map from de (address in VRAM) on, from the same place of wKzAttributes + hl, to VRAM bank c.
; Keeps de.
Kerozene_QueueRow:
	push bc
	ld a, h
	add a, d
	sub HIGH($9800) - HIGH(wKzAttributes)
	ld b, a
	ld a, c
	add a, LOW(wUploadTail)
	ld l, a
	ld h, HIGH(wUploadTail)
	ld a, c
	add a, HIGH(wUploads)
	ld c, a
	ld a, [hl]
	push hl
	ld l, a
	ld h, c
	ld [hl], BANK(Kerozene_QueueRow)
	inc l
	ld [hl], b
	inc l
	ld a, e
	swap a
	and $0f
	ld b, a
	ld a, e
	and $f0
	or b
	ld [hli], a
	ld a, d
	ld [hli], a
	ld a, l
	pop hl
	ld [hl], a
	pop bc
	ret

; ---------------------------------------------------------------------------
; Once a frame, after everything else (Water_Tick)
Kerozene_UpdateScreen::
	; the window of tiles goes where the camera is without loading any
	ld hl, hCameraX
	ld bc, $0102
	ldh a, [hMapFlags]
	and $10
	call GetWindowTarget
	ld hl, wWindowX
	ld a, e
	ld [hli], a
	ld [hl], d
	ld hl, hCameraY
	ld b, $01
	xor a
	call GetWindowTarget
	ld hl, wWindowY
	ld a, e
	ld [hli], a
	ld [hl], d

	ld a, [wKzNextSky]
	ld [wKzSky], a
	ld a, [wKzNextWall]
	ld [wKzWall], a

	call Kerozene_GlowOn

	xor a
	ld [wKzWaiting], a
	ld c, KZ_PIECES - 1
.next_piece:
	call Kerozene_IsTime
	jr nc, .done
	call Kerozene_UpdatePiece
	dec c
	bit 7, c
	jr z, .next_piece
.done:
	rst_farcall FlushTiles
	ld a, $04
	ldh [rSVBK], a
	; WriteScrollEdges sets the scroll register at the start of the next frame. If
	; this one took too long, that would be in the middle of a picture.
	ld hl, wKzTops
	ld a, [hl]
	ld [hl], 0
	cp 2
	jr nc, .wait_vblank
	ldh a, [hVBlankDone] ; the next one has come already
	or a
	jr nz, .wait_vblank
	ldh a, [rLY]
	cp 138
	ret c
.wait_picture:
	ldh a, [rLY]
	cp 144
	jr nc, .wait_picture
.wait_vblank:
	ldh a, [rLY]
	cp 144
	jr c, .wait_vblank
	xor a
	ld [wKzTops], a
	ret

; carry = there is time in this picture to send one tile more
Kerozene_IsTime:
	ld a, [wKzTops]
	cp 2
	ret nc
	ldh a, [rLY]
	push hl
	ld hl, wKzWaiting
	add a, [hl]
	pop hl
	ret c
	cp 128
	ret

; His colours go to grey light and back, 128 frames for both. GBA:
; KerozeneHead_Update
Kerozene_GlowOn:
	ld hl, wKzGlow
	ld a, [wKzGlows]
	or [hl]
	ret z
	ld a, [hl]
	inc a
	and $7f
	ld [hl], a
	ld e, a
	and $07
	ret nz
	ld a, e
	bit 6, a
	jr z, .got_level
	cpl
	and $3f
.got_level:
	; * KZ_GLOW_SIZE / 8
	srl a
	srl a
	srl a
	ld hl, Kerozene_GlowColours
	ld de, KZ_GLOW_SIZE
.next_level:
	or a
	jr z, .got_colours
	add hl, de
	dec a
	jr .next_level

.got_colours:
	ld de, wBGPalettes
	ld b, KZ_GLOW_SIZE
.next_byte:
	ld a, [hli]
	ld [de], a
	inc de
	dec b
	jr nz, .next_byte
	ld hl, wPaletteUpdate
	set 0, [hl]
	ret

; first page, first cell, cells, table of pictures
Kerozene_Pieces:
	db $d0 + KZ_HEAD_GROUP * KZ_GROUP, KZ_HEAD_FIRST, KZ_HEAD_CELLS
	dw Kerozene_HeadPictures
	db $d0 + KZ_LEFT_GROUP * KZ_GROUP, KZ_LEFT_FIRST, KZ_LEFT_CELLS
	dw Kerozene_LeftPictures
	db $d0 + KZ_RIGHT_GROUP * KZ_GROUP, KZ_RIGHT_FIRST, KZ_RIGHT_CELLS
	dw Kerozene_RightPictures
	db $d0 + KZ_GAPS_GROUP * KZ_GROUP, KZ_GAPS_FIRST, KZ_GAPS_CELLS
	dw Kerozene_GapsPictures

; c = piece, is kept
Kerozene_UpdatePiece:
	ld b, 0
	ld a, WRAM_TILE_PLACES
	ldh [rSVBK], a
	ld hl, Kerozene_Pieces
	add hl, bc
	add hl, bc
	add hl, bc
	add hl, bc
	add hl, bc
	ld d, h
	ld e, l
	ld hl, wKzPictures
	add hl, bc
	ld a, [hl]
	cp KZ_NO_PICTURE
	ret z
	ld hl, wKzLoaded
	add hl, bc
	cp [hl]
	jr z, .loaded
	ld [hl], a
	push bc
	call .load
	pop bc
	ld hl, wKzCell
	add hl, bc
	ld [hl], 0
.loaded:
	ld a, [de] ; page
	ld [wKzBase], a
	ld hl, wKzCell
	add hl, bc
	inc de
	inc de
	ld a, [de] ; cells
	sub [hl]
	ret z
	ld [wKzCount], a
	dec de
	ld a, [de]
	add a, [hl]
	ld l, a
	xor a
	ld [wKzRow + 1], a
	push bc
.next_cell:
	; is it another tile or attribute than before?
	ld a, [wKzBase]
	ld h, a
	ld e, [hl]
	inc h
	ld a, [hl]
	ld [hl], e
	xor e
	ld c, a
	inc h
	ld d, [hl]
	inc h
	ld a, [hl]
	ld [hl], d
	xor d
	ld b, a
	or c
	call nz, .change
	inc l
	ld a, [wKzCount]
	dec a
	ld [wKzCount], a
	jr z, .done
	call Kerozene_IsTime
	jr c, .next_cell
.done:
	call .end_row
	pop bc
	; the cell to go on with
	ld hl, Kerozene_Pieces + 2
	add hl, bc
	add hl, bc
	add hl, bc
	add hl, bc
	add hl, bc
	ld a, [wKzCount]
	ld e, a
	ld a, [hl]
	sub e
	ld hl, wKzCell
	add hl, bc
	ld [hl], a
	ret

; de = tile and so on, bc = what has changed in it, hl = its page KZ_SHOWN_HI. Keeps hl.
.change:
	push hl
	inc h
	ld a, [hl] ; KZ_MAP_LO
	ldh [hTempX], a
	inc h
	ld a, [hl]
	ldh [hTempY], a
	inc h
	ld a, [hl]
	ld [wKzPlace], a
	ld a, WRAM_UPLOADS
	ldh [rSVBK], a
	; is it in the same row of 16 cells as the last?
	ldh a, [hTempX]
	and $f0
	ld l, a
	ldh a, [hTempY]
	and $9b
	ld h, a
	ld a, [wKzRow]
	cp l
	jr nz, .other_row
	ld a, [wKzRow + 1]
	cp h
	jr z, .same_row
.other_row:
	push hl
	push de
	push bc
	call .end_row
	ld a, WRAM_UPLOADS
	ldh [rSVBK], a
	pop bc
	pop de
	pop hl
.same_row:
	push de
	; attribute: palette, VRAM bank, mirrored
	ld a, d
	swap a
	and $07
	bit 7, d
	jr z, .not_mirrored
	or $20
.not_mirrored:
	ld e, a
	ldh a, [hTempY]
	and $40
	ld a, 0
	jr z, .got_bank
	inc a
	set 3, e
.got_bank:
	ld [wKzBank], a
	ld a, h
	sub HIGH($9800) - HIGH(wKzAttributes)
	ld d, h
	ld h, a
	ldh a, [hTempX]
	push hl
	ld l, a
	ld a, [hl]
	cp e
	ld [hl], e
	pop hl
	jr z, .same_attribute
	ld a, l
	ld [wKzRow], a
	ld a, d
	ld [wKzRow + 1], a
.same_attribute:
	pop de
	ld a, b
	and $0f
	or c
	jr z, .same_tile
	call Kerozene_QueueTile
	ld hl, wKzWaiting
	inc [hl]
.same_tile:
	ld a, WRAM_TILE_PLACES
	ldh [rSVBK], a
	pop hl
	ret

; sends the row of attributes that has changed
.end_row:
	ld hl, wKzRow
	ld a, [hli]
	ld e, a
	ld a, [hl]
	or a
	ret z
	ld [hl], 0
	ld d, a
	ld hl, wKzWaiting
	inc [hl]
	ld a, WRAM_UPLOADS
	ldh [rSVBK], a
	ld hl, 0
	ld c, 1
	call Kerozene_QueueRow
	ld a, WRAM_TILE_PLACES
	ldh [rSVBK], a
	ret

; de = the piece in Kerozene_Pieces (is kept), a = the picture: its cells into KZ_WANT_LO and _HI
.load:
	push de
	ldh [hTempX], a
	ld a, [de]
	ld b, a    ; page
	inc de
	ld a, [de]
	ldh [hTempY], a ; first cell
	inc de
	ld a, [de]
	ld c, a    ; cells
	inc de
	ld a, [de]
	ld l, a
	inc de
	ld a, [de]
	ld h, a
	ldh a, [hTempX]
	ld e, a
	ld d, 0
	add hl, de
	add hl, de
	add hl, de
	ld a, [hli]
	ldh [hTempX], a ; bank
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld d, b
	ldh a, [hTempY]
	ld e, a
	push bc
	ldh a, [hTempX]
	call wKzCopy
	pop bc
	ld d, b
	inc d
	inc d
	ldh a, [hTempY]
	ld e, a
	ldh a, [hTempX]
	call wKzCopy
	pop de
	ret
