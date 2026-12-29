; The picture before a bonus room: a treasure map with the Kongs, what to do in letters that wave, and coins or stars
; that fall. A, B or START goes on. GBA: BonusIntro_Init, BonusIntro_Update, TextSprite_Wave.
; Dkc2_GoToRoom puts SPLASH_* into wBonusSeconds; Dkc2_NextRoom then goes to the title's states instead of the room, and
; ShellTitle_Init and _Update come here.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/shell_rows.inc"

DEF SPLASH_FADE_FRAMES EQU 2                       ; frames per step
DEF SPLASH_FADE_STEP   EQU 4                       ; of 32 brightness levels
DEF SPLASH_ITEMS       EQU 3                       ; that fall at once

; Objects' memory again, after the handlers
DEF wSplashItems  EQU wObjects + $380              ; SPLASH_ITEMS times: falls or not, x, y (word, 8.8), speed (word)
DEF wSplashSource EQU wObjects + $3c0              ; Splash_LoadPicture runs from here

SECTION "Shell splash bank number", ROMX[$4000], BANK[$a1]
	db $a1                                     ; rst_farcall restores the bank from here

SECTION "Shell splash", ROMX, BANK[$a1]

ShellSplash_Init::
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
	ld bc, $0400
	call FillMemory
	ld de, ShellSplashHandlers
	ld hl, wShellHandlers
	ld bc, ShellSplashHandlersEnd - ShellSplashHandlers
	call CopyBytes
	ld de, Splash_LoadPicture
	ld hl, wSplashSource
	ld bc, Splash_LoadPicture.end - Splash_LoadPicture
	call CopyBytes
	call Splash_GetPicture
	ld a, [hli]
	ld b, a                                    ; bank
	ld a, [hli]
	ld e, a
	ld d, [hl]
	call wSplashSource
	xor a
	ldh [rVBK], a
	ld de, SplashObjTiles
	ld hl, $0000
	ld c, (SplashObjTiles.end - SplashObjTiles) / 16 - 1
	call HDMACopy
	ld de, SplashObjPalette
	ld hl, wOBJPalettesOut
	ld bc, 16
	call CopyBytes
	call UploadOBJPalettes
	ld a, SONG_DKC2_SwankySwing
	call PlaySong
	xor a
	ld [wTitleStep], a
	ld [wTitleTimer], a
	ld a, 32
	ld [wTitleBrightness], a                   ; how much is taken from every colour
	ld hl, wVBlankTrampoline + 1
	ld a, LOW(wShellHandlers)
	ld [hli], a
	ld [hl], HIGH(wShellHandlers)
	ld hl, wLCDTrampoline + 1
	ld a, LOW(wShellHandlers + ShellSplash_LCDHandler - ShellSplashHandlers)
	ld [hli], a
	ld [hl], HIGH(wShellHandlers + ShellSplash_LCDHandler - ShellSplashHandlers)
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

; Copied to wSplashSource. b: bank, de: a picture's map, palettes and tiles, one after the other
Splash_LoadPicture:
	ld a, b
	ld [rROMB0], a
	call Shell_LoadScreenMap
	ld hl, sWorkRAM                            ; until it is faded in
	ld bc, TITLE_ROWS * TITLE_ROW_PALETTES
	call CopyBytes
	ld b, 3
	call Shell_LoadScreenTiles
	ld a, BANK(@)
	ld [rROMB0], a
	ret
.end:

ShellSplash_Update::
	ld a, [wTitleStep]
	or a
	jr z, .fade_in
	dec a
	jr z, .wait_button
; fade out
	ld hl, wTitleTimer
	inc [hl]
	bit 0, [hl]
	ret nz
	ld hl, wTitleBrightness
	ld a, [hl]
	add a, SPLASH_FADE_STEP
	ld [hl], a
	call Splash_SetBrightness
	ld a, [wTitleBrightness]
	cp 32
	ret nz
	di
	ld a, $01
	ldh [rIE], a
	xor a
	ldh [rSTAT], a
	ldh [rIF], a
	ld [wBonusSeconds], a
	call UploadBGPalettes                      ; wBGPalettesOut is still black
	call InstallInterruptTrampolines
	jp State_LoadLevel

.fade_in:
	ld hl, wTitleTimer
	inc [hl]
	bit 0, [hl]
	ret nz
	ld hl, wTitleBrightness
	ld a, [hl]
	sub SPLASH_FADE_STEP
	ld [hl], a
	jp nz, Splash_SetBrightness
	ld hl, wTitleStep
	inc [hl]
	jp Splash_SetBrightness

.wait_button:
	ld hl, wTitleTimer
	inc [hl]
	call Splash_DrawLetters
	call Splash_MoveItems
	xor a                                      ; the rest of the sprites is not shown
.hide:
	bit 7, l
	jr z, .hide_one
	ld a, l
	cp LOW(wShadowOAMEnd)
	jr nc, .check_button
	xor a
.hide_one:
	ld [hli], a
	jr .hide

.check_button:
	ldh a, [hJoyPressed]
	and $0b                                    ; A, B or START
	ret z
	call ClearOAM
	ld hl, wTitleStep
	inc [hl]
	xor a
	ld [wTitleTimer], a
	ret

; hl = this picture's record
Splash_GetPicture:
	ld a, [wBonusSeconds]
	and $0f
	ld e, a
	add a, a
	add a, a
	add a, a
	sub e
	ld e, a
	ld d, 0
	ld hl, .pictures
	add hl, de
	ret

MACRO splash_picture ; number, what falls: 0 nothing, 1 the coin, 2 the star; its first tile
	db BANK(SplashPicture\1)
	dw SplashPicture\1, SplashLetters\1
	db \2, \3
ENDM
.pictures:
	splash_picture 0, 1, SPLASH_COIN_TILE
	splash_picture 1, 0, 0
	splash_picture 2, 2, SPLASH_STAR_TILE

; returns hl = the sprites after them
Splash_DrawLetters:
	call Splash_GetPicture
	inc hl
	inc hl
	inc hl
	ld a, [hli]
	ld e, a
	ld d, [hl]
	ld a, [de]
	ld b, a
	inc de
	ld hl, wShadowOAM
	ld a, [wTitleTimer]
	ld c, a
.next_letter:
	push hl
	ld a, c
	and $0f
	add a, LOW(.wave)
	ld l, a
	adc a, HIGH(.wave)
	sub l
	ld h, a
	ld a, [de]
	add a, [hl]
	pop hl
	inc de
	ld [hli], a
REPT 2
	ld a, [de]
	inc de
	ld [hli], a
ENDR
	xor a
	ld [hli], a
	ld a, c                                    ; the GBA's wave: 16 frames long, 3/16 further with each letter
	add a, 3
	ld c, a
	dec b
	jr nz, .next_letter
	ret

.wave:
	db 0, 1, 1, 2, 2, 2, 1, 1, 0, -1, -1, -2, -2, -2, -1, -1

; hl = the next sprites; returns hl after what it needed
Splash_MoveItems:
	push hl
	call Splash_GetPicture
	ld de, 5
	add hl, de
	ld a, [hli]
	ld c, a                                    ; sprites of one
	ld b, [hl]                                 ; first tile
	pop hl
	or a
	ret z
	ld de, wSplashItems
.next_item:
	ld a, [de]
	or a
	jr nz, .falls
	call Random
	cp 4                                       ; about once a second for each
	jr nc, .skip
	call Random
	push de
	add a, a                                   ; at the left or the right side, clear of Kongs and letters
	jr nc, .left
	and $1f
	add a, 160 - 16 - $1f
	jr .got_side

.left:
	and $1f
.got_side:
	add a, 8
	ld [de], a                                 ; x, also: it falls
	inc e
	xor a
REPT 4
	ld [de], a                                 ; y: just above the screen; speed
	inc e
ENDR
	pop de
.skip:
	ld a, e
	add a, 8
	ld e, a
	cp LOW(wSplashItems + 8 * SPLASH_ITEMS)
	jr nz, .next_item
	ret

.falls:
	push bc
	ld c, a                                    ; x
	push hl
	ld h, d
	ld l, e
	inc l
	inc l
	inc l
	ld a, [hl]                                 ; speed
	add a, $10
	ld [hli], a
	ld b, a
	jr nc, .got_speed
	inc [hl]
.got_speed:
	push bc
	ld c, [hl]
	dec l
	dec l
	dec l
	ld a, [hl]                                 ; y
	add a, b
	ld [hli], a
	ld a, [hl]
	adc a, c
	ld [hl], a
	pop bc
	ld b, a
	pop hl
	cp 144 + 16
	jr c, .draw
	xor a
	ld [de], a
	pop bc
	jp .skip

.draw: ; b = y, c = x, on the stack: tile and sprites
	ld a, b
	ld [hli], a
	ld a, c
	ld [hli], a
	ld a, [wTitleTimer]                        ; four frames a picture, not all the same
	rrca
	rrca
	push de
	srl e
	srl e
	srl e
	add a, e
	pop de
	and $07
	add a, a
	pop bc
	push bc
	bit 1, c
	jr nz, .star
	add a, a                                   ; four tiles a picture
	add a, b
	ld [hli], a
	inc a
	inc a
	ld b, a
	ld a, 1
	ld [hli], a
	push hl
	ld a, l
	sub 4
	ld l, a
	ld a, [hli]
	ld c, [hl]
	pop hl
	ld [hli], a
	ld a, c
	add a, 8
	ld [hli], a
	ld a, b
	jr .last

.star:
	add a, b
.last:
	ld [hli], a
	ld a, 1
	ld [hli], a
	pop bc
	jp .skip

; The rows' palettes from sWorkRAM, each colour less wTitleBrightness
Splash_SetBrightness:
	ld a, [wTitleBrightness]
	ld b, a
	ld de, sWorkRAM
	ld hl, wShellRowPalettes
.next_colour:
	push hl
	ld a, [de]
	ld l, a
	inc de
	ld a, [de]
	inc de
	ld h, a
	srl a
	srl a
	sub b
	jr nc, .got_blue
	xor a
.got_blue:
	add a, a
	add a, a
	ld c, a                                    ; blue
	ld a, l
	and $1f
	sub b
	jr nc, .got_red
	xor a
.got_red:
	push af
	add hl, hl
	add hl, hl
	add hl, hl
	ld a, h
	and $1f
	sub b
	jr nc, .got_green
	xor a
.got_green:
	rrca
	rrca
	rrca                                       ; the low three bits on top, the high two below
	ld l, a
	and $03
	or c
	ld h, a
	ld a, l
	and $e0
	ld l, a
	pop af
	or l
	ld c, h
	pop hl
	ld [hli], a
	ld a, c
	ld [hli], a
	ld a, h
	cp HIGH(wShellRowPalettes + TITLE_ROWS * TITLE_ROW_PALETTES)
	jr nz, .next_colour
	ld a, l
	cp LOW(wShellRowPalettes + TITLE_ROWS * TITLE_ROW_PALETTES)
	jr nz, .next_colour
	ret

	row_palette_handlers ShellSplash

INCLUDE "build/gen/shell/splash_obj.inc"
SplashObjPalette:
	INCBIN "build/gen/shell/splash_obj.pal"
	ds ALIGN[4]
SplashObjTiles:
	INCBIN "build/gen/shell/splash_obj.tiles"
.end:

ASSERT ShellSplashHandlersEnd - ShellSplashHandlers <= wSplashItems - wShellHandlers

MACRO splash_data
SplashPicture\1:                                   ; as Splash_LoadPicture reads it; 1296 bytes come before the tiles
	INCBIN "build/gen/shell/splash\1.map"
	INCBIN "build/gen/shell/splash\1.pal"
	INCBIN "build/gen/shell/splash\1.tiles"
	ds ALIGN[4]
ENDM

SECTION "Shell splash 0", ROMX, BANK[$a1], ALIGN[4]
	splash_data 0
SECTION "Shell splash 1", ROMX, BANK[$a1], ALIGN[4]
	splash_data 1
; the third in the rest of the bank of the first game's sound effects
SECTION "Shell splash 2", ROMX, BANK[$02], ALIGN[4]
	splash_data 2
