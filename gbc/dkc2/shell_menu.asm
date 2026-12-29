; File menu (three files, erase, copy) and options. Replaces the first game's menus in banks $F0-$FE.
; The words that never change are part of the picture (dkc2/tools/shell_menu.py); times, percentages, questions and
; values are 8x16 sprites.
INCLUDE "include/common.inc"

DEF MENU_FADE_SPEED EQU 8                          ; of $80

; No objects exist here, so their memory is free.
RSSET wObjects
DEF wMenuMode    RB 1                              ; MENU_...
DEF wMenuFade    RB 1                              ; 1 fading in, 2 fading out to wMenuNext, 0 neither
DEF wMenuLevel   RB 1                              ; brightness, 0 to $80
DEF wMenuNext    RB 1                              ; after fading out: MENU_FILES, MENU_OPTIONS or MENU_START
DEF wMenuCursor  RB 1                              ; 0-2 file, 3 erase, 4 copy, 5 options; in the options: line
DEF wMenuFile    RB 1                              ; the file to copy or erase
DEF wMenuAnswer  RB 1                              ; 0 no, 1 yes
DEF wMenuTarget  RB 1                              ; the file to copy to; $ff when erasing
DEF wMenuSong    RB 1                              ; music test
DEF wMenuOAM     RB 1                              ; low byte of the next free sprite

DEF MENU_FILES     EQU 0
DEF MENU_ERASE     EQU 1                           ; which file to erase?
DEF MENU_COPY_FROM EQU 2
DEF MENU_COPY_TO   EQU 3
DEF MENU_SURE      EQU 4                           ; no or yes
DEF MENU_OPTIONS   EQU 5
DEF MENU_START     EQU 6

DEF MENU_LINE_1    EQU 29                          ; top of the first file's line in the picture
DEF MENU_LINE_STEP EQU 18
DEF MENU_QUESTION  EQU 84
DEF OPTION_LINE_1  EQU 40
DEF MENU_LAST_SONG EQU $22

DEF SFX_MENU_MOVE  EQU $22
DEF SFX_MENU_OK    EQU $24

; menu_text x, y, "TEXT": letters from shell_menu.py's CHARS
FOR n, 10
	CHARMAP STRCAT("{d:n}"), 1 + n
ENDR
FOR n, 26
	CHARMAP STRSLICE("ABCDEFGHIJKLMNOPQRSTUVWXYZ", n, n + 1), 11 + n
ENDR
CHARMAP ":", 37
CHARMAP "%", 38
CHARMAP "?", 39
CHARMAP "!", 40
CHARMAP ".", 41
CHARMAP " ", $fe
CHARMAP "@", $ff                                  ; end

SECTION "Shell menu", ROMX, BANK[$8f]

; In place of State_FrontEndMainMenu
ShellMenu_Init::
	rst_farcall Save_ComputeSummaries
	xor a
	ld [wLanguage], a                          ; DKC2 (USA) has English only
	ld hl, wObjects
	ld bc, $0040
	call FillMemory
	ld a, 1
	ld [wMenuSong], a
	ld a, $61                                  ; State_FrontEnd, which runs ShellMenu_Update
	ldh [hGameState], a
	ld de, ShellMenuFilesPicture
	; fall through

; de: record of the picture: palettes, map, tiles
ShellMenu_LoadPicture:
	di
	ld a, $87
	ldh [rLCDC], a
	xor a
	ldh [rSTAT], a
	ldh [rSCX], a
	ldh [rSCY], a
	push de
	call FadePalettesToBlack                   ; a = 0: all black
	call UploadBGPalettes
	call UploadOBJPalettes
	call ClearOAM
	pop hl
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	ld hl, wBGPalettes
	ld bc, $0040
	call CopyBytes
	ld de, ShellMenuObjPalettes
	ld hl, wOBJPalettes
	ld bc, $0010
	call CopyBytes
	pop hl
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	call Shell_LoadScreenMap
	pop hl
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld b, 3
	call Shell_LoadScreenTiles
	xor a
	ldh [rVBK], a
	ld de, ShellMenuObjTiles
	ld hl, $0000
	ld c, (ShellMenuObjTiles.end - ShellMenuObjTiles) / 16 - 1
	call HDMACopy
	ld a, 1
	ld [wMenuFade], a
	xor a
	ld [wMenuLevel], a
	ldh [rIF], a
	inc a
	ldh [rIE], a
	reti

ShellMenu_Update::
	xor a
	ld [wMenuOAM], a
	ld a, [wMenuFade]
	or a
	jr z, .no_fade
	dec a
	jr z, .fade_in
; fade out
	ld a, [wMenuLevel]
	sub MENU_FADE_SPEED
	jr nc, .set_level
	xor a
	ld [wMenuFade], a
	ld a, [wMenuNext]
	ld [wMenuMode], a
	cp MENU_START
	jr z, .leave
	ld de, ShellMenuOptionsPicture
	cp MENU_OPTIONS
	jp z, ShellMenu_LoadPicture
	ld de, ShellMenuFilesPicture
	jp ShellMenu_LoadPicture

.leave:
	call ClearOAM
	jp RunFlowScript                           ; State_NewGame is next

.fade_in:
	ld a, [wMenuLevel]
	add a, MENU_FADE_SPEED
	cp $80
	jr c, .set_level
	xor a
	ld [wMenuFade], a
	ld a, $80
.set_level:
	ld [wMenuLevel], a
	call FadePalettesToBlack
	call UploadBGPalettes
	call UploadOBJPalettes
	jr .draw

.no_fade:
	call ShellMenu_Control
.draw:
	ld hl, wShadowOAM
	ld a, [wMenuMode]
	cp MENU_START
	jr nc, .rest
	cp MENU_OPTIONS
	jr nz, .files
	call ShellMenu_DrawOptions
	jr .rest

.files:
	call ShellMenu_DrawFiles
.rest:
	ld a, l                                    ; hide the unused sprites
	cp $a0
	ret nc
	ld [hl], 0
	inc l
	jr .rest

; ---------------------------------------------------------------------------
ShellMenu_Control:
	ld a, [wMenuMode]
	ld hl, .handlers
	add a, a
	ld e, a
	ld d, 0
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ldh a, [hJoyPressed]
	ld b, a
	jp hl

.handlers:
	dw .files, .which, .which, .which, .sure, .options

.files:
	ld a, b
	and $09                                    ; A or Start
	jr nz, .files_accept
	ld a, [wMenuCursor]
	ld c, a
	cp 3
	jr nc, .bottom_row
	bit 6, b                                   ; up
	jr nz, .file_up
	bit 7, b
	ret z
	inc c
	jr .move

.file_up:
	ld a, c
	or a
	ret z
	dec c
.move:
	ld a, c
	ld [wMenuCursor], a
	ld a, SFX_MENU_MOVE
	ld [wSFXQueue + 1], a
	ret

.bottom_row:
	ld a, b
	bit 6, a
	jr z, .not_up
	ld a, c                                    ; Options is below Erase and Copy
	ld c, 2
	cp 5
	jr nz, .move
	inc c
	jr .move

.not_up:
	bit 7, a
	jr z, .not_down
	ld a, c
	ld c, 5
	cp c
	ret z
	jr .move

.not_down:
	bit 5, a                                   ; left
	jr z, .not_left
	ld a, c
	cp 3
	ret z
	dec c
	jr .move

.not_left:
	bit 4, a
	ret z
	ld a, c
	cp 5
	ret z
	inc c
	jr .move

.files_accept:
	ld a, [wMenuCursor]
	cp 3
	jr c, .start
	jr z, .erase
	cp 5
	jr z, .open_options
	ld a, MENU_COPY_FROM
	jr .ask_file

.erase:
	ld a, MENU_ERASE
.ask_file:
	ld [wMenuMode], a
	xor a
	ld [wMenuCursor], a
.ok_sound:
	ld a, SFX_MENU_OK
	ld [wSFXQueue + 1], a
	ret

.open_options:
	xor a
	ld [wMenuCursor], a
	ld a, MENU_OPTIONS
.fade_to:
	ld [wMenuNext], a
	ld a, 2
	ld [wMenuFade], a
	jr .ok_sound

.start:
	ld [wSaveFile], a
	ld a, MENU_START
	jr .fade_to

; choosing a file to erase, to copy from or to copy to
.which:
	bit 1, b                                   ; B
	jr nz, .cancel
	ld a, b
	and $09
	jr nz, .which_accept
	ld a, [wMenuCursor]
	ld c, a
	bit 6, b
	jp nz, .file_up
	bit 7, b
	ret z
	ld a, c
	cp 2
	ret z
	inc c
	jp .move

.cancel:
	xor a
	ld [wMenuMode], a
	ld [wMenuCursor], a
	jr .ok_sound

.which_accept:
	ld a, [wMenuCursor]
	ld c, a
	ld a, [wMenuMode]
	cp MENU_COPY_TO
	jr z, .target_chosen
	push af
	ld a, c
	call ShellMenu_IsFileUsed
	pop de
	ret z                                      ; nothing there
	ld a, c
	ld [wMenuFile], a
	ld a, d
	cp MENU_ERASE
	ld a, MENU_COPY_TO
	jr nz, .set_mode
	ld a, $ff
.ask_sure:
	ld [wMenuTarget], a
	xor a
	ld [wMenuAnswer], a
	ld a, MENU_SURE
.set_mode:
	ld [wMenuMode], a
	jr .ok_sound

.target_chosen:
	ld a, [wMenuFile]
	cp c
	ret z
	ld a, c
	call ShellMenu_IsFileUsed
	ld a, c
	jr nz, .ask_sure
	ld [wMenuTarget], a
	jr .do_it

.sure:
	bit 1, b
	jr nz, .cancel
	ld a, b
	and $f0
	jr z, .no_change
	ld hl, wMenuAnswer
	ld a, [hl]
	xor 1
	ld [hl], a
	ld a, SFX_MENU_MOVE
	ld [wSFXQueue + 1], a
	ret

.no_change:
	ld a, b
	and $09
	ret z
	ld a, [wMenuAnswer]
	or a
	jr z, .cancel
.do_it:
	ld a, [wMenuTarget]
	inc a
	jr z, .erase_file
	call ShellMenu_CopyFile
	jr .done

.erase_file:
	call ShellMenu_EraseFile
.done:
	ld a, [sOptions]                           ; Save_ComputeSummaries clears the options
	push af
	rst_farcall Save_ComputeSummaries
	pop af
	ld [sOptions], a
	jp .cancel

.options:
	bit 1, b
	jr nz, .close_options
	bit 3, b
	jr nz, .close_options
	ld a, [wMenuCursor]
	ld c, a
	bit 6, b
	jp nz, .file_up
	bit 7, b
	jr z, .change
	ld a, c
	or a
	ret nz
	inc c
	jp .move

.close_options:
	xor a
	ld [wMenuCursor], a
	jp .fade_to                                ; MENU_FILES

.change:
	ld a, b
	and $31                                    ; A, left, right
	ret z
	ld a, c
	or a
	jr nz, .music
	ld hl, sOptions
	ld a, [hl]
	xor %100                                   ; no sound effects
	ld [hl], a
	jp .ok_sound

.music:
	ld hl, wMenuSong
	bit 0, b
	jr nz, .play
	bit 5, b
	jr z, .next_song
	ld a, [hl]
	dec a
	jr nz, .set_song
	ld a, MENU_LAST_SONG
	jr .set_song

.next_song:
	ld a, [hl]
	inc a
	cp MENU_LAST_SONG + 1
	jr c, .set_song
	ld a, 1
.set_song:
	ld [hl], a
	ret

.play:
	ld a, [hl]
	jp PlaySong

; a: file. nz: it holds a game
ShellMenu_IsFileUsed:
	push hl
	add a, a
	add a, a
	add a, LOW(wFileSummaries + $01)
	ld l, a
	ld h, HIGH(wFileSummaries)
	bit 7, [hl]
	pop hl
	ret

ShellMenu_EraseFile:
	ld a, [wMenuFile]
	ld [wSaveFile], a
	rrca
	rrca
	ld l, a
	ld h, HIGH(sSaveFile0)
	ld bc, $0040
	xor a
	call FillMemory
	rst_farcall Save_WriteFile
	ret

; wMenuFile to wMenuTarget
ShellMenu_CopyFile:
	ld a, [wMenuFile]
	rrca
	rrca
	ld e, a
	ld d, HIGH(sSaveFile0)
	ld a, [wMenuTarget]
	ld [wSaveFile], a
	rrca
	rrca
	ld l, a
	ld h, d
	ld bc, $0040
	call CopyBytes
	rst_farcall Save_WriteFile
	ret

; ---------------------------------------------------------------------------
; hl: next sprite in wShadowOAM. e: y, d: x (of the picture). Keeps bc.
ShellMenu_DrawChar:                                ; a: letter
	cp $fe
	jr z, .space
	push af
	ld a, e
	add a, 16
	ld [hli], a
	ld a, d
	add a, 8
	ld [hli], a
	pop af
	add a, a
	add a, 2                                   ; the cursor's 4 tiles come first, letters count from 1
	ld [hli], a
	ld a, 1
	ld [hli], a
.space:
	ld a, d
	add a, 8
	ld d, a
	ret

ShellMenu_DrawText:                                ; bc: text
	ld a, [bc]
	inc bc
	cp $ff
	ret z
	call ShellMenu_DrawChar
	jr ShellMenu_DrawText

; a: two BCD digits. The first is left out when it is 0 and carry is set.
ShellMenu_DrawBCD:
	push af
	jr nc, .both
	and $f0
	jr z, .second
.both:
	pop af
	push af
	swap a
	and $0f
	inc a
	call ShellMenu_DrawChar
.second:
	pop af
	and $0f
	inc a
	jr ShellMenu_DrawChar

ShellMenu_DrawCursor:                              ; e, d: position of the head
	ld c, 0
.half:
	ld a, e
	add a, 16
	ld [hli], a
	ld a, d
	add a, 8
	ld [hli], a
	ld a, c
	ld [hli], a
	xor a
	ld [hli], a
	ld a, d
	add a, 8
	ld d, a
	inc c
	inc c
	bit 2, c
	jr z, .half
	ret

ShellMenu_DrawFiles:
	ld a, [wMenuCursor]
	ld b, a
	add a, a
	ld c, a
	ld a, [wMenuMode]
	cp MENU_SURE
	jr z, .no_cursor
	ld a, c
	add a, LOW(.cursors)
	ld c, a
	ld a, HIGH(.cursors)
	adc a, 0
	ld b, a
	ld a, [bc]
	ld d, a
	inc bc
	ld a, [bc]
	ld e, a
	call ShellMenu_DrawCursor
.no_cursor:
	ld b, 0
.next_file:
	ld a, b
	add a, a
	ld e, a
	add a, a
	add a, a
	add a, a
	add a, e                                   ; * MENU_LINE_STEP
	add a, MENU_LINE_1
	ld e, a
	ld d, 44
	ld a, b
	call ShellMenu_IsFileUsed
	jr nz, .used
	push bc
	ld bc, .empty
	call ShellMenu_DrawText
	pop bc
	jr .advance

.used:
	push bc
	ld a, b
	add a, a
	add a, a
	add a, LOW(wFileSummaries + $02)
	ld c, a
	ld b, HIGH(wFileSummaries)
	ld a, [bc]                                 ; hours
	inc c
	scf
	call ShellMenu_DrawBCD
	ld a, ':'
	call ShellMenu_DrawChar
	ld a, [bc]                                 ; minutes
	or a
	call ShellMenu_DrawBCD
	ld d, 100
	dec c
	dec c
	ld a, [bc]
	and $0f                                    ; hundreds
	jr z, .below_100
	inc a
	call ShellMenu_DrawChar
	or a                                       ; clear carry
	jr .rest

.below_100:
	scf
.rest:
	dec c
	push af
	pop af
	ld a, [bc]
	call ShellMenu_DrawBCD
	ld a, '%'
	call ShellMenu_DrawChar
	pop bc
.advance:
	inc b
	ld a, b
	cp 3
	jr nz, .next_file

	ld a, [wMenuMode]
	or a
	ret z
	ld bc, .which_file
	cp MENU_ERASE
	jr z, .question
	ld bc, .copy_from
	cp MENU_COPY_FROM
	jr z, .question
	ld bc, .copy_to
	cp MENU_COPY_TO
	jr z, .question
	ld bc, .sure_no
	ld a, [wMenuAnswer]
	or a
	jr z, .question
	ld bc, .sure_yes
.question:
	ld de, 44 << 8 | MENU_QUESTION
	jp ShellMenu_DrawText

.cursors:                                          ; x, y
	db 7, 29, 7, 47, 7, 65, 13, 102, 85, 102, 34, 121
.empty:      db "EMPTY@"
.which_file: db "ERASE?@"
.copy_from:  db "COPY FROM?@"
.copy_to:    db "COPY TO?@"
.sure_no:    db "SURE?  NO@"
.sure_yes:   db "SURE? YES@"

ShellMenu_DrawOptions:
	ld a, [wMenuCursor]
	ld b, a
	add a, a
	add a, a
	ld c, a
	add a, a
	add a, a
	add a, c
	add a, OPTION_LINE_1
	ld e, a
	ld d, 9
	call ShellMenu_DrawCursor
	ld de, 124 << 8 | OPTION_LINE_1
	ld a, [sOptions]
	bit 2, a
	call .on_off
	ld a, [wMenuSong]
	ld c, 0                                    ; to BCD
.tens:
	sub 10
	jr c, .got_tens
	inc c
	jr .tens

.got_tens:
	add a, 10
	swap c
	or c
	jp ShellMenu_DrawBCD                       ; carry is clear

.on_off:                                           ; z: on
	push af
	ld bc, .on
	jr z, .got_word
	ld bc, .off
.got_word:
	call ShellMenu_DrawText
	ld d, 124
	ld a, e
	add a, 20
	ld e, a
	pop af
	ret

.on:  db "ON@"
.off: db "OFF@"

ShellMenuFilesPicture:
	dw ShellMenuFilesPalettes, ShellMenuFilesMap, ShellMenuFilesTiles
ShellMenuOptionsPicture:
	dw ShellMenuOptionsPalettes, ShellMenuOptionsMap, ShellMenuOptionsTiles
ShellMenuFilesPalettes:
	INCBIN "build/gen/shell/menu.pal"
ShellMenuOptionsPalettes:
	INCBIN "build/gen/shell/options.pal"
ShellMenuObjPalettes:
	INCBIN "build/gen/shell/menu_obj.pal"
ShellMenuFilesMap:
	INCBIN "build/gen/shell/menu.map"
ShellMenuOptionsMap:
	INCBIN "build/gen/shell/options.map"
	ds ALIGN[4]
ShellMenuFilesTiles:
	INCBIN "build/gen/shell/menu.tiles"
	ds ALIGN[4]
ShellMenuOptionsTiles:
	INCBIN "build/gen/shell/options.tiles"
	ds ALIGN[4]
ShellMenuObjTiles:
	INCBIN "build/gen/shell/menu_obj.tiles"
.end:
