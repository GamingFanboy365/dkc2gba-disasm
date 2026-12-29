; Cranky, Funky, Wrinkly and Swanky: a picture of the room and a text box (dkc2/tools/shell_shops.py, shell_text.py).
; wLevel holds the shop: 0 Cranky, 1 Funky, 2 Wrinkly, 3 Swanky, 10 Klubba (WorldMapLocations, type 4).
; A goes on (at Funky's: take the copter), B or Start leaves.
INCLUDE "include/common.inc"
INCLUDE "build/gen/shell/texts.inc"
INCLUDE "dkc2/shell_ram.inc"

; bank and record of the picture, song, bit of wMapFlags for the first visit (0: none), then group and number of texts:
; first visit, later, after the welcome (0 texts: nothing more)
MACRO shell_shop
	db BANK(\1)
	dw \1
	db \2, \3
	db 2 * \4, SHELL_TEXTS_\4, 2 * \5, SHELL_TEXTS_\5
	IF \6
	db 2 * \6, SHELL_TEXTS_\6
	ELSE
	db 0, 0
	ENDC
ENDM

SECTION "Shell shops", ROMX, BANK[$a0]

ShellShops:
	shell_shop ShellCrankyScreen,  $11, %001, 0, 0, 1
	shell_shop ShellFunkyScreen,   $14, %100, 6, 7, 0
	shell_shop ShellWrinklyScreen, $20, %010, 2, 3, 0
	shell_shop ShellSwankyScreen,  $11, 0,    5, 5, 0
	shell_shop ShellKlubbaScreen,  $11, %1000, 4, 14, 0

; From State_ShopInit, after the interrupts and the split are set up
ShellShop_Init::
	ld a, [wLevel]
	cp 10
	jr nz, .got_shop
	ld a, 4                                    ; Klubba
.got_shop:
	ld c, a
	add a, a
	ld b, a
	add a, a
	add a, a
	add a, b
	add a, c                                   ; * 11
	ld c, a
	ld b, 0
	ld hl, ShellShops
	add hl, bc
	ld a, [hli]
	ld b, a
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	ld a, [hli]
	push hl
	push de
	push bc
	call PlaySong
	pop bc
	pop hl
	call LoadScreen
	ld a, 1
	ldh [rVBK], a
	ld b, $40                                  ; the font
	ld de, $4000
	ld hl, $0800
	ld c, $7f
	call FarHDMACopy
	pop hl
	ld a, [hli]                                ; first visit?
	or a
	jr z, .seen
	ld b, a
	ld a, [wMapFlags]
	ld c, a
	or b
	ld [wMapFlags], a
	ld a, c
	and b
	jr z, .first
.seen:
	inc hl
	inc hl
	ld a, [hli]
	ld d, a
	ld a, [hli]
	ld e, a
	jr .got_text

.first:
	ld a, [hli]
	ld d, a
	ld a, [hli]
	ld e, a
	inc hl
	inc hl
.got_text:
	ld a, [hli]
	or a
	jr z, .got_more                            ; Cranky's hints: group 1 for World 1, 8 and on for the others
	ld b, a
	ld a, [wWorld]
	sub 2
	ld c, a
	ld a, b
	jr c, .got_more
	ld a, c
	add a, 8
	add a, a
.got_more:
	ld [wShellShopMore], a
	ld a, [hl]
	ld [wShellShopMore + 1], a
	jp LoadRandomText

ShellCrankyScreen:
	dw ShellCrankyPalettes, ShellCrankyMap, ShellCrankyTiles
ShellCrankyPalettes:
	INCBIN "build/gen/shell/cranky.pal"
ShellCrankyMap:
	INCBIN "build/gen/shell/cranky.map"
	ds ALIGN[4]
ShellCrankyTiles:
	INCBIN "build/gen/shell/cranky.tiles"
ShellFunkyScreen:
	dw ShellFunkyPalettes, ShellFunkyMap, ShellFunkyTiles
ShellFunkyPalettes:
	INCBIN "build/gen/shell/funky.pal"
ShellFunkyMap:
	INCBIN "build/gen/shell/funky.map"
	ds ALIGN[4]
ShellFunkyTiles:
	INCBIN "build/gen/shell/funky.tiles"

ShellKlubbaScreen:
	dw ShellKlubbaPalettes, ShellKlubbaMap, ShellKlubbaTiles
ShellKlubbaPalettes:
	INCBIN "build/gen/shell/klubba.pal"
ShellKlubbaMap:
	INCBIN "build/gen/shell/klubba.map"
	ds ALIGN[4]
ShellKlubbaTiles:
	INCBIN "build/gen/shell/klubba.tiles"

SECTION "Shell shops 2", ROMX, BANK[$a3]
ShellWrinklyScreen:
	dw ShellWrinklyPalettes, ShellWrinklyMap, ShellWrinklyTiles
ShellWrinklyPalettes:
	INCBIN "build/gen/shell/wrinkly.pal"
ShellWrinklyMap:
	INCBIN "build/gen/shell/wrinkly.map"
	ds ALIGN[4]
ShellWrinklyTiles:
	INCBIN "build/gen/shell/wrinkly.tiles"
ShellSwankyScreen:
	dw ShellSwankyPalettes, ShellSwankyMap, ShellSwankyTiles
ShellSwankyPalettes:
	INCBIN "build/gen/shell/swanky.pal"
ShellSwankyMap:
	INCBIN "build/gen/shell/swanky.map"
	ds ALIGN[4]
ShellSwankyTiles:
	INCBIN "build/gen/shell/swanky.tiles"

SECTION "Shell game over", ROMX, BANK[$af]
ShellGameOverScreen::
	dw ShellGameOverPalettes, ShellGameOverMap, ShellGameOverTiles
ShellGameOverPalettes:
	INCBIN "build/gen/shell/gameover.pal"
ShellGameOverMap:
	INCBIN "build/gen/shell/gameover.map"
	ds ALIGN[4]
ShellGameOverTiles:
	INCBIN "build/gen/shell/gameover.tiles"
