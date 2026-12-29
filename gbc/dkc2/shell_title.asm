; Title screen: a 20x18 picture with its own four palettes for every row of tiles.
; Even rows use BG palettes 0-3, odd ones 4-7. While row n is drawn, the LCD interrupt at its first line loads the
; palettes of row n + 1 into the four that row n does not use.
INCLUDE "include/common.inc"

DEF TITLE_ROWS         EQU 18
DEF TITLE_ROW_PALETTES EQU 32                      ; bytes: 4 palettes of 4 colours
DEF TITLE_FADE_STEPS   EQU 8
DEF TITLE_FADE_FRAMES  EQU 3                       ; frames per step
DEF TITLE_FADE_BYTES   EQU TITLE_ROWS * TITLE_ROW_PALETTES
DEF TITLE_LETTERS      EQU 5                       ; "PRESS", which turns into "START" and back
DEF TITLE_LETTER_X     EQU 24 + 8
DEF TITLE_LETTER_Y     EQU 122 + 16

; No objects exist on this screen, so their memory is free.
DEF wShellRowPalettes  EQU wObjects                ; palettes of all rows at the current brightness
DEF wShellHandlers     EQU wObjects + $280         ; the two interrupt handlers run from here: any bank may be mapped

SECTION "Shell title", ROMX, BANK[$8e]

ShellTitle_Init::
	di
	ld a, $87
	ldh [rLCDC], a
	xor a
	ldh [rSTAT], a
	ldh [rSCX], a
	ldh [rSCY], a
	ld a, $01
	ldh [rIE], a
	xor a
	ld hl, wBGPalettesOut                      ; black while loading
	ld bc, $0100
	call FillMemory
	call UploadBGPalettes
	call UploadOBJPalettes
	call ClearOAM
	xor a
	ld hl, wShellRowPalettes
	ld bc, TITLE_FADE_BYTES
	call FillMemory
	ld de, ShellTitleHandlers
	ld hl, wShellHandlers
	ld bc, ShellTitleHandlersEnd - ShellTitleHandlers
	call CopyBytes
	ld de, ShellTitleMap
	call Shell_LoadScreenMap
	ld de, ShellTitleTiles
	ld b, (ShellTitleTiles.end - ShellTitleTiles + 15) / 16 / 128 + 1
	call Shell_LoadScreenTiles
	xor a
	ldh [rVBK], a
	ld de, ShellTitleObjTiles
	ld hl, $0000
	ld c, (ShellTitleObjTiles.end - ShellTitleObjTiles) / 16 - 1
	call HDMACopy
	ld de, ShellTitleObjPalette
	ld hl, wOBJPalettesOut
	ld bc, 16
	call CopyBytes
	call UploadOBJPalettes
	xor a
	ld [wTitleStep], a
	ld [wTitleTimer], a
	ld [wTitleBrightness], a
	ld hl, wVBlankTrampoline + 1
	ld a, LOW(wShellHandlers)
	ld [hli], a
	ld [hl], HIGH(wShellHandlers)
	ld hl, wLCDTrampoline + 1
	ld a, LOW(wShellHandlers + ShellTitle_LCDHandler - ShellTitleHandlers)
	ld [hli], a
	ld [hl], HIGH(wShellHandlers + ShellTitle_LCDHandler - ShellTitleHandlers)
	ld a, $40 ; LYC
	ldh [rSTAT], a
	ld a, $ff
	ldh [rLYC], a
	xor a
	ldh [rIF], a
	ld a, $03 ; VBlank and STAT
	ldh [rIE], a
	ei
	ld a, $3d                                  ; State_Title
	ldh [hGameState], a
	ret

ShellTitle_Update::
	ld a, [wTitleStep]
	or a
	jp z, .fade_in
	dec a
	jp z, .wait_button
; fade out
	call .fade_timer
	ret nz
	ld a, [wTitleBrightness]
	dec a
	ld [wTitleBrightness], a
	jp nz, ShellTitle_SetBrightness
	ld hl, wShellRowPalettes
	ld bc, TITLE_FADE_BYTES
	call FillMemory                            ; a = 0: black
	di
	ld a, $01
	ldh [rIE], a
	xor a
	ldh [rSTAT], a
	ldh [rIF], a
	call UploadBGPalettes                      ; wBGPalettesOut is still black
	call ClearOAM
	call InstallInterruptTrampolines
	ei
	jp RunFlowScript

.fade_in:
	call .fade_timer
	ret nz
	ld a, [wTitleBrightness]
	inc a
	ld [wTitleBrightness], a
	cp TITLE_FADE_STEPS
	jp nz, ShellTitle_SetBrightness
	ld hl, wTitleStep
	inc [hl]
	jp ShellTitle_SetBrightness

.fade_timer:
	ld hl, wTitleTimer
	inc [hl]
	ld a, [hl]
	cp TITLE_FADE_FRAMES
	ret nz
	ld [hl], 0
	ret

.wait_button:
; As in the first game: 8 steps of 8 frames for each word, 3 to read it and 5 in which the letters turn, while a
; light passes over them.
	ld hl, wTitleTimer
	inc [hl]
	ld a, [hl]
	rrca
	rrca
	rrca
	and $0f
	ld c, a                                    ; bit 3: START
	and $07
	sub 3
	ld b, a                                    ; the letter that shines
	jr c, .words
	add a, a
	ld e, a
	ld d, 0
	ld hl, ShellTitleTurning
	add hl, de
	ld a, [hli]
	ld d, a                                    ; tile of the left half
	ld e, [hl]                                 ; attributes
	ld hl, wShadowOAM
	ld c, 0
.next_turning:
	ld a, c
	cp b
	ld a, e
	jr nz, .no_light
	inc a                                      ; the lighter palette
.no_light:
	push de
	ld e, a
	call .letter
	pop de
	jr nz, .next_turning
	jp .check_button

.words:
	ld de, ShellTitleWords
	bit 3, c
	jr z, .got_word
	ld de, ShellTitleWords + TITLE_LETTERS
.got_word:
	ld hl, wShadowOAM
	ld c, 0
.next_letter:
	ld a, [de]
	inc de
	push de
	ld d, a
	ld e, 0
	call .letter
	pop de
	jr nz, .next_letter
	jp .check_button

; two sprites. c: which letter, counted on; d: tile of the left half, e: attributes; returns z after the last one
.letter:
	ld a, TITLE_LETTER_Y
	ld [hli], a
	ld a, c
	add a, a
	add a, c
	add a, a
	add a, a
	add a, a                                   ; 24 pixels each
	add a, TITLE_LETTER_X
	ld [hli], a
	push af
	ld a, d
	ld [hli], a
	ld a, e
	ld [hli], a
	ld a, TITLE_LETTER_Y
	ld [hli], a
	pop af
	add a, 8
	ld [hli], a
	ld a, d
	xor 2                                      ; the other half
	ld [hli], a
	ld a, e
	ld [hli], a
	inc c
	ld a, c
	cp TITLE_LETTERS
	ret

.check_button:
	ldh a, [hJoyPressed]
	and $0d                                    ; A, Select or Start
	ret z
	ld a, $24
	ld [wSFXQueue + 1], a
	call ClearOAM
	ld hl, wTitleStep
	inc [hl]
	xor a
	ld [wTitleTimer], a
	ret

ShellTitleTurning:
	db 28, 0,  32, 0,  36, 0,  34, $20,  30, $20 ; tile, attributes ($20: mirrored)

ShellTitleWords:                                   ; tiles of the letters
	db 8, 16, 4, 20, 20                        ; PRESS
	db 20, 24, 0, 16, 24                       ; START

; a: brightness, 1 to TITLE_FADE_STEPS
ShellTitle_SetBrightness:
	ld hl, ShellTitleFade - TITLE_FADE_BYTES
	ld de, TITLE_FADE_BYTES
.next_step:
	add hl, de
	dec a
	jr nz, .next_step
	ld de, wShellRowPalettes
	ld c, TITLE_ROWS * TITLE_ROW_PALETTES / 16
.copy:
	REPT 16
		ld a, [hli]
		ld [de], a
		inc de
	ENDR
	dec c
	jr nz, .copy
	ret

; Both handlers are copied to wShellHandlers and hold no address of their own code.
ShellTitleHandlers:
ShellTitle_VBlankHandler:
	push af
	push bc
	push hl
	call DoOAMDMA
	ld a, $80
	ldh [rBCPS], a
	ld hl, wShellRowPalettes                   ; rows 0 and 1
	ld bc, (2 * TITLE_ROW_PALETTES) << 8 | LOW(rBCPD)
.copy:
	ld a, [hli]
	ldh [c], a
	dec b
	jr nz, .copy
	ld a, l
	ldh [hRasterPos], a
	ld a, h
	ldh [hMapSCX], a
	ld a, 8
	ldh [rLYC], a
	pop hl
	pop bc
	pop af
	reti

ShellTitle_LCDHandler:
	push af
	push bc
	push hl
	ldh a, [rLYC]
	ld b, a
	and 8                                      ; the row being drawn is odd: load palettes 0-3, else 4-7
	xor 8
	add a, a
	add a, a
	or $80
	ldh [rBCPS], a
	ld a, b
	add a, 8
	cp 8 * (TITLE_ROWS - 1)
	jr nz, .set_line
	ld a, $ff
.set_line:
	ldh [rLYC], a
	ldh a, [hRasterPos]
	ld l, a
	ldh a, [hMapSCX]
	ld h, a
	ld c, LOW(rBCPD)
	REPT 2                                     ; 16 bytes fit into one horizontal blank and the start of the next line
	:	ldh a, [rSTAT]
		and $03
		cp $03
		jr nz, :-
	:	ldh a, [rSTAT]
		and $03
		jr nz, :-
		REPT TITLE_ROW_PALETTES / 2
			ld a, [hli]
			ldh [c], a
		ENDR
	ENDR
	ld a, l
	ldh [hRasterPos], a
	ld a, h
	ldh [hMapSCX], a
	pop hl
	pop bc
	pop af
	reti
ShellTitleHandlersEnd:

ShellTitleMap:
	INCBIN "build/gen/shell/title.map"
ShellTitleObjPalette:
	INCBIN "build/gen/shell/title_obj.pal"
ShellTitleFade:
	INCBIN "build/gen/shell/title.fade"
	ds ALIGN[4]
ShellTitleTiles:
	INCBIN "build/gen/shell/title.tiles"
.end:
	ds ALIGN[4]
ShellTitleObjTiles:
	INCBIN "build/gen/shell/title_obj.tiles"
.end:
