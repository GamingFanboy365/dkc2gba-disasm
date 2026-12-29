; Helpers in bank 0 for the title, menu, shop and map code, in the space of the first game's front-end states.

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
