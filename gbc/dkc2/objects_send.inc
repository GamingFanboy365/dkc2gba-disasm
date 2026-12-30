; Bank 0, in the gap before GameState_01 (included by src/bank_00.asm).

; Sends a tiles to VRAM, from and to where rHDMA1-4 say. The first game sends one
; after each line of the screen (HBlank DMA). This sends three a line: a general
; DMA of three takes 100 of the 167 dots that VRAM is free for at least, from the
; end of a line's drawing to the start of the next one's. The interrupts are off
; only from the drawing of a line to the end of its DMA; they are on when this
; returns. Keeps bc.
Dkc2_SendToVRAM:
	ld d, a ; tiles left
.next:
	ld e, 3
	ld a, d
	sub 3
	ld d, a
	jr nc, .got_count
	add a, 3
	ret z
	ld e, a
	ld d, 0
.got_count:
	dec e
	call DrawSpriteFrame.wait_for_line
.line:
	ldh a, [rSTAT]
	and $03
	jr nz, .line
	ld a, e
	ldh [rHDMA5], a
	ei
	jr .next
