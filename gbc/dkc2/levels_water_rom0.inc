; Water with a surface: the part in bank 0. The rest is in levels_water.asm.

; The level is left: no more interrupts for the water, and all colours black
LeaveLevelScreen::
	ld a, $01
	ldh [rIE], a
	xor a
	ldh [rSTAT], a
	ld [wWaterOn], a
	ld hl, wBGPalettesOut
	ld bc, $0100
	jp FillMemory


; Water with a surface: at the line above it the palettes for under water are loaded, two lines before the end of VBlank
; those for the top of the next picture. Under water the colours take a few lines to change. The interrupted code may have
; just found the picture memory open, or be about to start a DMA before the next HBlank: it goes on at the start of a line.
Water_LCDInterrupt::
	push af
	push bc
	push hl
	ld a, $80
	ldh [rBCPS], a
	ld bc, $0800 | LOW(rBCPD)
	ld hl, wBGPalettesOut
	ldh a, [rLYC]
	cp WATER_RESET_LINE
	jr nz, .surface
	ld a, [wWaterLine]
	or a
	jr nz, .top_palette
	ld l, $40
.top_palette:
	REPT 8
	ld a, [hli]
	ldh [c], a
	ENDR
	dec b
	jr nz, .top_palette
	ld a, [wWaterLine]
	or a
	jr z, .done
	inc a
	jr z, .done
	sub $02
	ldh [rLYC], a
.done:
	pop hl
	pop bc
	pop af
	reti

.surface:
	ld l, $40
.next_palette:
	ldh a, [rSTAT]
	and $02
	jr nz, .next_palette
	REPT 8
	ld a, [hli]
	ldh [c], a
	ENDR
	dec b
	jr nz, .next_palette
	ld a, WATER_RESET_LINE
	ldh [rLYC], a
.wait_line_over:
	ldh a, [rSTAT]
	and $03
	cp $02
	jr z, .wait_line_over
.wait_line:
	ldh a, [rSTAT]
	and $03
	dec a
	jr z, .done
	dec a
	jr nz, .wait_line
	jr .done


; carry: a = OAM Y of a bubble is on the screen and below the surface of the water. Keeps a.
IsBubbleShown::
	push hl
	ld hl, wBubbleLine
	cp [hl]
	pop hl
	ccf
	ret nc
	cp $f0
	ret


; UploadBGPalettes, in the picture's HBlanks; with water the interrupt does it
UploadLevelPalettes::
	ld a, [wWaterOn]
	or a
	ret nz
	ld hl, wBGPalettesOut
	ld a, $80
	ld bc, $0800 | LOW(rBCPS)
	ldh [c], a
	inc c
.next_palette:
	ldh a, [rSTAT]
	and $03
	jr nz, .next_palette
	REPT 8
	ld a, [hli]
	ldh [c], a
	ENDR
	dec b
	jr nz, .next_palette
	ret
