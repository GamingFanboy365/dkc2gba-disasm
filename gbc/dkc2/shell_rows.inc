; Full-screen pictures with their own four palettes for every row of tiles (shell_title.asm, shell_splash.asm).
DEF TITLE_ROWS         EQU 18
DEF TITLE_ROW_PALETTES EQU 32                      ; bytes: 4 palettes of 4 colours

; No objects exist on this screen, so their memory is free.
DEF wShellRowPalettes  EQU wObjects                ; palettes of all rows at the current brightness
DEF wShellHandlers     EQU wObjects + $280         ; the two interrupt handlers run from here: any bank may be mapped

; Both handlers are copied to wShellHandlers and hold no address of their own code.
MACRO row_palette_handlers
\1Handlers:
\1_VBlankHandler:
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

\1_LCDHandler:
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
\1HandlersEnd:
ENDM
