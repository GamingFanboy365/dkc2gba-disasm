; Donkey Kong Country 2: K. Rool on the wall, before he leaves the Kongs to
; Kerozene.
;
; He runs in from the left, says his words and runs off again; the fight and the
; Kong's walk to the middle begin when he is gone. GBA: gKRoolAttacksStronghold,
; BossLevel_UpdateKRoolEntry. There the scene comes back until the boss is beaten;
; here it is shown once in a game, as the one of K. Rool Duel.
;
; The words are tiles of the sky, a letter in every frame. All places for tiles
; are taken, so the letters have those of Kerozene's head, which is not to be seen
; yet, and one of his palettes.

DEF KZS_SEEN    EQU 7   ; level flag: as KROOL_FLAG_SEEN
DEF KZS_Y       EQU 153
DEF KZS_FROM    EQU -32
DEF KZS_STOPS   EQU 55  ; X where he begins to stop
DEF KZS_ROW     EQU 1   ; first line of the words, row of the BG map
DEF KZS_READING EQU 180 ; frames for a page, if no button is pressed
DEF KZS_WAITS   EQU 40  ; until the lives at the top of the screen are gone
DEF KZS_TURNS   EQU 28
DEF KZS_WINDS_UP EQU 20
DEF KZS_STAGE   EQU D2_A
DEF KZS_PAGE    EQU D2_A + 1

; Is it to be shown?
Kerozene_StartScene:
	call Kerozene_SeenFlag
	and [hl]
	ret nz
	inc a
	ld [wKzScene], a
	push bc
	call AllocObject
	ld a, c
	ld [wKzKRool], a
	ld a, b
	ld [wKzKRool + 1], a
	ld hl, Init_KzKRool
	call InitObject
	call Kerozene_LoadLetters
	pop bc
	ret

; hl = the word of the level's flags that a restart leaves alone, a = the bit
Kerozene_SeenFlag:
	ld a, KZS_SEEN
	call GetBitMask
	ld a, $04
	ldh [rSVBK], a
	ld a, [wLevel]
	add a, a
	add a, a
	add a, 2
	ld l, a
	ld h, HIGH(wBonusesFound)
	ld a, e
	ret

Init_KzKRool:
	obj_byte OBJ_FLAGS, $11
	obj_handler Kerozene_KRool
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_PALETTE, PAL_DKC2_KROOL
	obj_word OBJ_X, KZS_FROM
	obj_word OBJ_Y, KZS_Y
	obj_word OBJ_ANIM, Anim_Dkc2_KRool_Run
	obj_end

Init_KzFlame:
	obj_byte OBJ_FLAGS, $11
	obj_handler Kerozene_KRoolFlame
	obj_byte OBJ_LAYER, $02
	obj_word OBJ_ANIM, Anim_Dkc2_KRoolFlame_Burn
	obj_end

	RSRESET
DEF KZS_COMES   RB 1
DEF KZS_RUNS_IN RB 1
DEF KZS_STOPPING RB 1
DEF KZS_STANDS  RB 1
DEF KZS_TALKS   RB 1
DEF KZS_READS   RB 1
DEF KZS_TURNING RB 1
DEF KZS_WINDS   RB 1
DEF KZS_LEAVES  RB 1

Kerozene_KRool::
	field KZS_STAGE
	ld a, [hl]
	call .run
	field OBJ_FLAGS
	ld a, [hl]
	or a
	call nz, AnimateObject
	jp NextObject

.run:
	add a, a
	kz_entry .stages
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jp hl

.stages:
	dw .comes, .runs, .stops, .stands, .talks, .reads, .turns, .winds_up, .leaves

.comes:
	; his other palettes into the slots his pictures ask for: his own has the first
	ld a, PAL_DKC2_COAT
	call AllocObjPalette
	ld a, PAL_DKC2_GUN
	call AllocObjPalette
	call .next
	ld de, 1024
.fast:
	call KZ_SetXVel
	kz_sound FIRE
	push bc
	call AllocObject
	ld hl, Init_KzFlame
	call InitObject
	pop bc
	ret

.next:
	field KZS_STAGE
	inc [hl]
	ret

.runs:
	call .dust
	call ApplyVelocity
	call KZ_GetX
	ld hl, -KZS_STOPS
	add hl, de
	bit 7, h
	ret nz
	set_word OBJ_TARGET_XVEL, 0
	set_word OBJ_XACCEL, 32
	jr .next

.stops:
	call ApplyVelocity
	call UpdateVelocity
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	ret nz
	ld de, Anim_Dkc2_KRool_Wait
	call KZ_SetAnim
	set_byte D2_TIMER, KZS_WAITS
	jp .next

.stands:
	call KZ_Timer
	ret nz
	call Kerozene_LettersColour
	xor a
; a = page: from its first letter on
.page:
	field KZS_PAGE
	ld [hl], a
	set_byte KZS_STAGE, KZS_TALKS
	xor a
	ld [wKzLetter], a
	jp Kerozene_ClearWords

.talks:
	call .is_pressed
	jr nz, .next_page
	field KZS_PAGE
	ld a, [hl]
	call Kerozene_SayLetter
	ret nz
	set_byte D2_TIMER, KZS_READING
	jr .next

.reads:
	call .is_pressed
	jr nz, .next_page
	call KZ_Timer
	ret nz
.next_page:
	field KZS_PAGE
	ld a, [hl]
	inc a
	cp KZ_PAGES
	jp nz, .page
	call Kerozene_ClearWords
	ld de, Anim_Dkc2_KRool_Turn
	call KZ_SetAnim
	set_byte D2_TIMER, KZS_TURNS
	set_byte KZS_STAGE, KZS_TURNING
	ret

; zero flag = no button was
.is_pressed:
	ld a, [wKzPressed]
	and $0f
	ret

.turns:
	call KZ_Timer
	ret nz
	ld de, Anim_Dkc2_KRool_Run
	call KZ_SetAnim
	set_byte D2_TIMER, KZS_WINDS_UP
	jp .next

.winds_up:
	call KZ_Timer
	ret nz
	call .next
	ld de, -1024
	jp .fast

.leaves:
	call .dust
	call ApplyVelocity
	call KZ_GetX
	ld hl, -KZS_FROM
	add hl, de
	bit 7, h
	ret z
	; the fight begins
	ld a, PAL_DKC2_GUN
	call FreeObjPalette
	ld a, PAL_DKC2_COAT
	call FreeObjPalette
	call DeleteObject
	call Kerozene_ForgetLetters
	call Kerozene_SeenFlag
	or [hl]
	ld [hl], a
	xor a
	ld [wKzScene], a
	; the barrel comes only now: beside him the sprites of a line would not do for it
	ld a, [wKongs]
	bit 1, a
	ret nz
	call Kerozene_SpawnBarrel
	ld de, 160
	jr .puff

; every 16 frames
.dust:
	field D2_TIMER
	inc [hl]
	ld a, [hl]
	and $0f
	ret nz
	call KZ_GetX
.puff:
	push bc
	push de
	call AllocObject
	ld hl, Init_KRoolDust
	ld a, BANK(Init_KRoolDust)
	call Dkc2_InitFromBank
	pop de
	field OBJ_X
	ld a, e
	ld [hli], a
	ld [hl], d
	set_word OBJ_Y, KZS_Y - 2
	pop bc
	ret

; out of his gun as long as he runs, in every other frame: he is there too
Kerozene_KRoolFlame::
	ld hl, wKzKRool
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, wObjects + KZS_STAGE
	add hl, de
	ld a, [wKzScene]
	or a
	jr z, .gone
	ld a, [hl]
	cp KZS_RUNS_IN
	jr z, .burns
	cp KZS_LEAVES
	jr nz, .gone
.burns:
	ld a, l
	sub KZS_STAGE - OBJ_X
	ld e, a
	ld d, h
	field OBJ_X
	ld a, [de]
	ld [hli], a
	inc e
	ld a, [de]
	ld [hl], a
	set_word OBJ_Y, KZS_Y
	ld a, e
	sub OBJ_X + 1 - OBJ_OAM_ATTR
	ld e, a
	ld a, [de]
	and $20
	ld e, a
	field OBJ_OAM_ATTR
	ld a, [hl]
	and ~$20
	or e
	ld [hl], a
	call AnimateObject
	field OBJ_FLAGS
	set 4, [hl]
	ld a, [wFrameCounter]
	rrca
	jp c, NextObject
	res 4, [hl]
	jp NextObject

.gone:
	call DeleteObject
	jp NextObject

; ---- the words

; The letters into the places of the head's first cells. Keeps bc.
Kerozene_LoadLetters:
	push bc
	ld a, WRAM_UPLOADS
	ldh [rSVBK], a
	ld de, KZ_LETTER_TILE
	ld bc, KZ_LETTER_PLACE
	ld a, KZ_LETTERS
.next_letter:
	push af
	call Kerozene_GetPlace
	push de
	call Kerozene_QueueTile
	pop de
	inc de
	inc bc
	pop af
	dec a
	jr nz, .next_letter
	ld a, $04
	ldh [rSVBK], a
	pop bc
	ret

; bc = place, 0-511: into wKzPlace and wKzBank
Kerozene_GetPlace:
	ld a, c
	and $01
	ld [wKzBank], a
	ld a, b
	rra
	ld a, c
	rra
	ld [wKzPlace], a
	ret

Kerozene_LettersColour:
	ld a, $04
	ldh [rSVBK], a
	ld hl, .colours
	jr Kerozene_ColourFour

.colours:
	rgb 2, 16, 2, 0, 6, 1, 31, 31, 31, 31, 31, 24

Kerozene_ColourFour:
	ld de, wBGPalettes + 4 * 8
	ld a, 8
.next_byte:
	push af
	ld a, [hli]
	ld [de], a
	inc de
	pop af
	dec a
	jr nz, .next_byte
	ld hl, wPaletteUpdate
	set 0, [hl]
	ret

; The head has its places and colours again. Keeps bc.
Kerozene_ForgetLetters:
	ld a, $04
	ldh [rSVBK], a
	ld hl, Kerozene_Palettes + 4 * 8
	call Kerozene_ColourFour
	ld a, WRAM_TILE_PLACES
	ldh [rSVBK], a
	push bc
	ld hl, $d000 + $0100 * (KZ_HEAD_GROUP * KZ_GROUP + KZ_SHOWN_HI) + KZ_HEAD_FIRST
	ld b, KZ_HEAD_CELLS
	ld a, $ff ; no picture has this tile
.next_cell:
	ld [hli], a
	dec b
	jr nz, .next_cell
	pop bc
	ld a, $04
	ldh [rSVBK], a
	xor a
	ld [wKzCell + KZ_HEAD], a
	ret

; hl = place in wKzAttributes of the first letter
Kerozene_WordsPlace:
	ldh a, [hCameraX]
	add a, 4
	rrca
	rrca
	rrca
	and $1f
	add a, KZS_ROW * 32
	ld l, a
	ld h, HIGH(wKzAttributes)
	ret

; Plain sky where they were. Keeps bc.
Kerozene_ClearWords:
	push bc
	ld a, WRAM_UPLOADS
	ldh [rSVBK], a
	ld hl, wKzAttributes + KZS_ROW * 32
	ld b, KZ_WORDS_LINES * 32
	call .clear
	ld hl, wKzNumbers + KZS_ROW * 32
	ld b, KZ_WORDS_LINES * 32
	call .clear
	ld de, $9800 + KZS_ROW * 32
	ld b, KZ_WORDS_LINES * 2
.next_row:
	call Kerozene_SendRow
	ld hl, 16
	add hl, de
	ld d, h
	ld e, l
	dec b
	jr nz, .next_row
	ld a, $04
	ldh [rSVBK], a
	pop bc
	ret

.clear:
	xor a
	ld [hli], a
	dec b
	jr nz, .clear
	ret

; 16 cells of the BG map from de on, tiles and attributes. Keeps b, de.
Kerozene_SendRow:
	ld hl, wKzNumbers - wKzAttributes
	ld c, 0
	call Kerozene_QueueRow
	ld hl, 0
	ld c, 1
	jp Kerozene_QueueRow

; a = page. The next letter appears; zero flag = that was the last. Keeps bc.
Kerozene_SayLetter:
	ld hl, Kerozene_Words
	ld de, KZ_WORDS_COLUMNS * KZ_WORDS_LINES
	or a
	jr z, .got_page
.next_page:
	add hl, de
	dec a
	jr nz, .next_page
.got_page:
	ld a, [wKzLetter]
	cp e
	ret z
	ld e, a
	add hl, de
	inc a
	ld [wKzLetter], a
	ld a, [hl]
	inc a ; a space?
	jr nz, .letter
	or $01
	ret

.letter:
	push bc
	dec a
	add a, LOW(KZ_LETTER_PLACE)
	ld c, a
	ld a, 0
	adc a, HIGH(KZ_LETTER_PLACE)
	ld b, a
	push de
	call Kerozene_GetPlace
	call Kerozene_WordsPlace
	pop de
	ld a, e
.next_line:
	cp KZ_WORDS_COLUMNS
	jr c, .got_line
	sub KZ_WORDS_COLUMNS
	ld e, a
	ld a, l
	add a, 32
	ld l, a
	ld a, e
	jr .next_line

.got_line:
	add a, l
	ld l, a
	ld a, WRAM_UPLOADS
	ldh [rSVBK], a
	ld a, [wKzBank]
	add a, a
	add a, a
	add a, a
	or $04 ; the palette
	ld [hl], a
	push hl
	ld a, h
	add a, HIGH(wKzNumbers) - HIGH(wKzAttributes)
	ld h, a
	ld a, [wKzPlace]
	ld [hl], a
	pop hl
	ld a, l
	and $f0
	ld e, a
	ld a, h
	add a, $98 - HIGH(wKzAttributes)
	ld d, a
	call Kerozene_SendRow
	ld a, $04
	ldh [rSVBK], a
	pop bc
	or $01
	ret
