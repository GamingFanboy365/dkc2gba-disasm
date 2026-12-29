; File menu: what is new beside the first game's mode select, at the end of its bank $f1 (docs/shell.md).

ShellMode_InitState:
	ld a, MODE_RING_FILES
	ld [wFE_Ring], a
	ld [wModeSong], a
	xor a
	ldh [hFE_JoyInput], a
	ldh [hFE_JoyPrevious], a
	ld [wFE_OptionDKBarrels], a
	ld [wFE_OptionStarBarrels], a
	ld [wFE_OptionTitle], a
	ld a, [sOptions]
	and %100                                   ; no sound effects
	rrca
	rrca
	ld [wFE_OptionSFX], a
	jp FE_ReadSaveFilesUsed

; All the words, ON, OFF and the numbers of the files: 256 tiles in the second VRAM bank
ShellMode_LoadLabelTiles:
	ld a, $01
	ldh [rVBK], a
	ld hl, ShellModeLabelTiles
	ld bc, $8000
	ld e, 4
.next_part:
	xor a
	ldh [hFE_VBlankFlag], a
.wait_frame:
	ldh a, [hFE_VBlankFlag]
	cp $01
	jr nz, .wait_frame
	ld d, $3f
	ld a, BANK(ShellModeLabelTiles)
	call FE_HDMA
	ld a, h
	add a, $04
	ld h, a
	ld a, b
	add a, $04
	ld b, a
	dec e
	jr nz, .next_part
	ret

; The picture's own two top rows into the screen buffer: no words
ShellMode_DrawPaperTop:
	ld a, $02
	ldh [rSVBK], a
	ld a, BANK(ShellModeMap)
	ld [wFE_FarBank], a
	ld hl, ShellModeMap
	ld bc, wFE_ScreenBuffer
	call .row
	ld bc, wFE_ScreenBuffer + $20
	call .row
	ld hl, ShellModeMap + 360
	ld bc, wFE_ScreenBuffer + $400
	call .row
	ld bc, wFE_ScreenBuffer + $420
.row:
	ld de, 20
	jp FE_FarCopy

; e: MODE_LABEL_...
ShellMode_DrawWords:
	push de
	call ShellMode_DrawPaperTop
	pop de
	ld hl, ShellModeLabelMap
	ld bc, 2 * MODE_LABEL_WIDTH
	inc e
.find:
	dec e
	jr z, .found
	add hl, bc
	jr .find

.found:
	ld bc, wFE_ScreenBuffer + $400 + MODE_LABEL_COLUMN
	call .row
	ld bc, wFE_ScreenBuffer + $420 + MODE_LABEL_COLUMN
	call .row
	ld a, $01
	ldh [rSVBK], a
	ret

.row:
	ld de, MODE_LABEL_WIDTH
	jp FE_FarCopy

; The screen buffer to the BG map
ShellMode_UploadMap:
	ld a, $02
	ldh [rSVBK], a
	ld a, $01
	ldh [rVBK], a
	ld hl, wFE_ScreenBuffer
	ld bc, $9800
	ld d, $3f
	xor a
	ldh [hFE_VBlankFlag], a
.wait_frame:
	ldh a, [hFE_VBlankFlag]
	cp $01
	jr nz, .wait_frame
	call FE_HDMA
	xor a
	ldh [rVBK], a
	ld hl, wFE_ScreenBuffer + $400
	call FE_HDMA
	ld a, $01
	ldh [rSVBK], a
	ret

; Time and percentage of the file in front, or the song of the music test
ShellMode_DrawInfo:
	ld a, [wFE_Ring]
	ld bc, $2c50                               ; below the barrel, as when copying: the word ERASE is at the top
	cp MODE_RING_ERASE
	jp z, FE_DrawSaveFileInfo.draw_info
	cp MODE_RING_OPTIONS
	jp nz, FE_DrawSaveFileInfo
	ld a, [wFE_RingItem]
	dec a
	ret nz
	ld a, $05
	ldh [hFE_Scratch2 + 1], a
	ld a, [wModeSong]
	ld b, -1
.tens:
	inc b
	sub 10
	jr nc, .tens
	add a, 10
	push af
	ld a, b
	ld bc, $780f
	call .digit
	pop af
	ld bc, $800f
.digit:
	ldh [hFE_Scratch], a
	ld d, $05
	ld a, BANK(FE_DrawSpriteAnim)
	ld hl, FE_DrawSpriteAnim
	jp FarCall_A_HL

; Left and right choose a song, A plays it, B goes back to the coins
ShellMode_MusicTest:
	ld a, BANK(FE_ReadJoypadPressed)
	ld hl, FE_ReadJoypadPressed
	call FarCall_A_HL
	ldh a, [hFE_JoyInput]
	ld b, a
	ld hl, wModeSong
	bit 1, b
	jr nz, .leave
	ld a, b
	and $09
	jr nz, .play
	bit 4, b
	jr z, .not_next
	ld a, [hl]
	inc [hl]
	cp SONG_DKC2_COUNT
	jr c, .draw
	ld [hl], 1
	jr .draw

.not_next:
	bit 5, b
	jr z, .draw
	dec [hl]
	jr nz, .draw
	ld [hl], SONG_DKC2_COUNT
.draw:
	call FE_DrawMenu
	jr ShellMode_MusicTest

.play:
	ld a, [hl]
	add a, $80 | (SONG_DKC2_FIRST - 1)         ; bit 7: from the start
	call FE_PlaySong
	jr .draw

.leave:
	ld a, $0e
	jp FE_PlaySong
