; Title screen: a 20x18 picture with its own four palettes for every row of tiles.
; Even rows use BG palettes 0-3, odd ones 4-7. While row n is drawn, the LCD interrupt at its first line loads the
; palettes of row n + 1 into the four that row n does not use.
INCLUDE "include/common.inc"

DEF TITLE_ROWS         EQU 18
DEF TITLE_ROW_PALETTES EQU 32                      ; bytes: 4 palettes of 4 colours
DEF TITLE_FADE_STEPS   EQU 8
DEF TITLE_FADE_FRAMES  EQU 3                       ; frames per step
DEF TITLE_FADE_BYTES   EQU TITLE_ROWS * TITLE_ROW_PALETTES
DEF TITLE_OBJ_SPRITES  EQU 10                      ; "PRESS START"
DEF TITLE_OBJ_X        EQU 40 + 8
DEF TITLE_OBJ_Y        EQU 122 + 16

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
	ld bc, 8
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
	jr z, .fade_in
	dec a
	jr z, .wait_button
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
	jr nz, ShellTitle_SetBrightness
	ld hl, wTitleStep
	inc [hl]
	jr ShellTitle_SetBrightness

.fade_timer:
	ld hl, wTitleTimer
	inc [hl]
	ld a, [hl]
	cp TITLE_FADE_FRAMES
	ret nz
	ld [hl], 0
	ret

.wait_button:
	ld hl, wTitleTimer
	inc [hl]
	bit 5, [hl]
	jr nz, .no_text
	ld hl, wShadowOAM
	ld c, 0
.next_sprite:
	ld a, TITLE_OBJ_Y
	ld [hli], a
	ld a, c
	add a, a
	add a, a
	add a, a
	add a, TITLE_OBJ_X
	ld [hli], a
	ld a, c
	add a, a
	ld [hli], a
	xor a
	ld [hli], a
	inc c
	ld a, c
	cp TITLE_OBJ_SPRITES
	jr nz, .next_sprite
	jr .check_button

.no_text:
	call ClearOAM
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

; de: 360 attributes and 360 tile numbers in the current bank, to the BG map at $9800
Shell_LoadScreenMap::
	xor a
	ldh [rSVBK], a
	ld a, 1
	ldh [rVBK], a
	call .half
	xor a
	ldh [rVBK], a
.half:
	ld hl, wWRAMX
	call CopyScreenTileMap
	push de
	ld de, wWRAMX
	ld hl, $1800
	ld c, $23
	call HDMACopy
	pop de
	ret

; de: BG tiles in the current bank, b: how many blocks of 128. Their numbers are those of a level tileset: 0-255 from
; $9000 on and round to $8800, then the same in VRAM bank 1.
Shell_LoadScreenTiles::
	xor a
.next_vram_bank:
	ldh [rVBK], a
	ld hl, $1000
	call .block
	ret z
	ld hl, $0800
	call .block
	ret z
	ld a, 1
	jr .next_vram_bank

.block:
	push bc
	ld c, $7f
	call HDMACopy
	pop bc
	ld a, d
	add a, $08
	ld d, a
	dec b
	ret

ShellTitleMap:
	INCBIN "build/gen/shell/title.map"
ShellTitleObjPalette:
	INCBIN "build/gen/shell/title_obj.pal"
ShellTitleFade:
	INCBIN "build/gen/shell/title.fade"
	ALIGN 4
ShellTitleTiles:
	INCBIN "build/gen/shell/title.tiles"
.end:
	ALIGN 4
ShellTitleObjTiles:
	INCBIN "build/gen/shell/title_obj.tiles"
.end:
