; Donkey Kong Country 2: bonus rooms. In the bank of the object lists, which
; has the room's record.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"

; A bonus room has a time limit and something to do; then its Kremkoin shows,
; and taking that wins the room. One object without a picture plays this. Its
; record (level object 254):
;   db seconds (BCD), number of enemies or stars to get (0 = the Kremkoin is
;   there from the start), kind (BONUS_FIND ...)
; GBA: gBonusRooms, BonusRoom_UpdateTimer, Bonus_IsChallengeComplete,
; Kremkoin_StateHidden.
; At the start two lines of text say what to do (dkc2/tools/objects_text.py);
; the clock waits for them.
DEF BONUS_FRAMES  EQU $32 ; left of this second
DEF BONUS_CLOCK   EQU $33 ; wVBlanks when it was last looked at
DEF BONUS_TEXT    EQU $34 ; frames the text still shows
DEF BONUS_KIND    EQU $35

DEF BONUS_TEXT_TIME EQU 120

SECTION "DKC2 bonus rooms", ROMX, BANK[$fa]

; At the start of a level, from Dkc2_SpawnHUD.
Dkc2_SpawnRoomThings::
	call Dkc2_SpawnBonusRoom
	rst_farcall Dkc2_SpawnRopes
	ret

Dkc2_SpawnBonusRoom:
	xor a
	ld [wBonusRoom], a
	ld [wBonusLeft], a
	ld [wBonusStars], a
	ld [wBonusGoal], a
	ld a, [sLevelObjState + $fe]
	cp DKC2_ROPES_STATE
	ret nz
	ld a, [sLevelObjInit + $fe]
	ld l, a
	ld a, [sLevelObjInit + $1fe]
	ld h, a
	ld a, [hli]
	ld [wBonusSeconds], a
	ld a, [hli]
	ld [wBonusLeft], a
	ld a, [hl]
	ld d, a
	bit 7, a ; BONUS_x_LINES
	jr z, .got_goal
	and $06
	rrca
.got_goal:
	ld [wBonusGoal], a
	cp BONUS_STARS
	jr nz, .no_stars
	ld a, $08
	ld [wBonusStars], a
.no_stars:
	cp BONUS_DEFEAT
	jr nz, .no_enemies
	ld a, PAL_DKC2_KREMLING
	push de
	call AllocObjPalette
	pop de
	or $08
	ld [wBonusGoalAttr], a
.no_enemies:
	ld a, BONUS_RUNNING
	ld [wBonusRoom], a
	; the first of the free slots: what is drawn first has all the tiles it needs
	ld a, [wObjectFreeCount]
	dec a
	add a, a
	ld l, a
	ld h, HIGH(wObjectFreeList)
	ld bc, wObjectFreeList
REPT 2
	ld a, [bc]
	push af
	ld a, [hl]
	ld [bc], a
	pop af
	ld [hli], a
	inc c
ENDR
	call AllocObject
	push de
	ld hl, .init
	call ApplyObjInit
	pop de
	field BONUS_KIND
	ld [hl], d
	ret

.init:
	obj_byte OBJ_FLAGS, $01
	obj_handler Dkc2_BonusRoom
	obj_byte BONUS_FRAMES, 60
	obj_byte BONUS_TEXT, BONUS_TEXT_TIME
	obj_end

Dkc2_BonusRoom::
	call .spin_stars
	; pictures shown since the last time. More than eight: the game was stopped
	ld a, [wVBlanks]
	ld e, a
	field BONUS_CLOCK
	ld a, e
	sub [hl]
	ld [hl], e
	cp 9
	jr c, .got_time
	ld a, 1
.got_time:
	ld d, a
	ldh a, [hObjectRunMask]
	and $02
	jp nz, NextObject
	ld a, [wBonusRoom]
	cp BONUS_WON
	jr z, .won
	field BONUS_TEXT
	ld a, [hl]
	or a
	jr nz, .show_text
	field BONUS_FRAMES
	ld a, [hl]
	sub d
	jr z, .second
	jr c, .second
	ld [hl], a
	jp NextObject

.second:
	add a, 60
	ld [hl], a
	ld hl, wBonusSeconds
	ld a, [hl]
	or a
	jr z, .lost
	dec a
	daa
	ld [hl], a
	dkc2_sfx TICK
	jp NextObject

.show_text:
	cp BONUS_TEXT_TIME
	call z, .load_icon
	field BONUS_TEXT
	dec [hl]
	push bc
	call .draw_text
	pop bc
	jp NextObject

.lost:
	ld a, SONG_DKC2_BonusLose
	jr .leave

.won:
	ld a, SONG_DKC2_BonusWin
; The Kong stops, and goes back once the song has ended.
.leave:
	push bc
	call PlaySong
	pop bc
	ld hl, wPlayer + OBJ_BANK
	ld [hl], BANK(Player_ExitAfterJingle)
	inc l
	ld [hl], LOW(Player_ExitAfterJingle)
	inc l
	ld [hl], HIGH(Player_ExitAfterJingle)
	xor a
	ld [wPlayer + OBJ_COLLISION], a
	ld [wPlayer + OBJ_TARGET_XVEL], a
	ld [wPlayer + OBJ_TARGET_XVEL + 1], a
	set_state Dkc2_BonusRoomOver
	jp NextObject

Dkc2_BonusRoomOver::
	call Dkc2_BonusRoom.spin_stars
	jp NextObject

; The stars to collect take the place of DKC1's air bubbles (tile $74 of the
; second bank): no such room is under water. 8 pictures, a new one every four
; frames.
Dkc2_BonusRoom.spin_stars:
	ld a, [wBonusStars]
	or a
	ret z
	ld a, [wFrameCounter]
	ld e, a
	and $03
	ret nz
	inc a
	ldh [rVBK], a
	ld a, e
	and $1c
	ld e, a
	ld d, 0
	ld hl, StarTiles
REPT 8 ; 32 bytes a picture
	add hl, de
ENDR
	ld a, h
	ldh [rHDMA1], a
	ld a, l
	ldh [rHDMA2], a
	ld a, HIGH($8740 - $8000)
	ldh [rHDMA3], a
	ld a, LOW($8740)
	ldh [rHDMA4], a
	ld a, $81
	ldh [rHDMA5], a
.wait_hdma:
	ldh a, [rHDMA5]
	rlca
	jr nc, .wait_hdma
	ret

; What to do, in DKC1's font. Every letter is uploaded once.
Dkc2_BonusRoom.draw_text:
	field BONUS_TEXT
	ld a, [hli]
	cp BONUS_TEXT_TIME / 2
	ld a, [hl] ; BONUS_KIND
	jr nc, .first_half
	or $01
	bit 7, a
	jr nz, .got_line
	ld a, [hl]
.first_half:
	bit 7, a
	jr z, .got_text
.got_line:
	; BONUS_x_LINES: $80, $82 or $84, 1 more for the second line
	and $07
	add a, 3
.got_text:
	add a, a
	add a, a
	add a, LOW(.texts)
	ld l, a
	adc a, HIGH(.texts)
	sub l
	ld h, a
	ld a, [hli]
	ldh [rHDMA2], a
	ld a, [hli]
	ldh [rHDMA1], a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, [hli]
	ld d, a ; tiles
	ldh a, [hSpriteTileSpace]
	sub d
	ret c
	ldh [hSpriteTileSpace], a
	ld c, a ; first tile
	ldh a, [hSpriteBufferPhase]
	and $01
	ldh [rVBK], a
	add a, a
	add a, a
	add a, a
	ldh [hSpriteAttr], a
	ld a, c
	swap a
	and $f0
	ldh [rHDMA4], a
	ld a, c
	swap a
	and $0f
	ldh [rHDMA3], a
	ld a, d
	dec a
	or $80
	ldh [rHDMA5], a
	ld a, [hli]
	ld b, a ; letters
	ldh a, [hSpriteLayerFill]
	ld e, a
	ld d, HIGH(wSpriteLayer0)
.next_letter:
	bit 7, e
	jr nz, .full
	inc e
	ld a, [hli]
	add a, 80 + 8
	ld [de], a
	dec e
	ld a, [hli]
	add a, 26 + 16
	ld [de], a
	inc e
	inc e
	ld a, [hli]
	add a, c
	ld [de], a
	inc e
	ldh a, [hSpriteAttr]
	ld [de], a
	inc e
	dec b
	jr nz, .next_letter
.full:
	ld a, e
	ldh [hSpriteLayerFill], a
.wait_text:
	ldh a, [rHDMA5]
	rlca
	jr nc, .wait_text
	ret

.texts:
	dw BonusText_Token, BonusText_Token.letters
	dw BonusText_Enemies, BonusText_Enemies.letters
	dw BonusText_Stars, BonusText_Stars.letters
	dw BonusText_Token1, BonusText_Token1.letters
	dw BonusText_Token2, BonusText_Token2.letters
	dw BonusText_Enemies1, BonusText_Enemies1.letters
	dw BonusText_Enemies2, BonusText_Enemies2.letters
	dw BonusText_Stars1, BonusText_Stars1.letters
	dw BonusText_Stars2, BonusText_Stars2.letters

; The Kremling's head goes to tiles that nothing uses, $60-$65 of the second
; bank.
Dkc2_BonusRoom.load_icon:
	ld a, 1
	ldh [rVBK], a
	ld a, HIGH(KremlingIcon)
	ldh [rHDMA1], a
	ld a, LOW(KremlingIcon)
	ldh [rHDMA2], a
	ld a, HIGH($8600 - $8000)
	ldh [rHDMA3], a
	ld a, LOW($8600)
	ldh [rHDMA4], a
	ld a, $80 | 5
	ldh [rHDMA5], a
	jp .wait_hdma

DEF COUNTERS_Y EQU 20

; After BuildOAM, over the first sprites of all, so that they are never among
; the ones the hardware drops: the seconds as two digits, blinking when there
; are less than ten, and in the corner what is to be got and how many are left.
; GBA: BonusRoom_DrawTimer.
Dkc2_DrawBonusCounters::
	ld a, [wOAMReserve]
	or a
	ret z
	ld l, a
	ld h, HIGH(wShadowOAM)
	xor a
	ld [wOAMReserve], a ; other screens use the same routines
.hide:
	dec l
	dec l
	dec l
	dec l
	ld [hl], a
	jr nz, .hide
	ld a, [wBonusSeconds]
	ld d, a
	or a
	jr z, .clock
	cp $10
	jr nc, .clock
	ld a, [wFrameCounter]
	and $0f
	cp 11
	jr nc, .goal
.clock:
	ld e, 80
	ld a, d
	swap a
	call .digit
	ld e, 89
	ld a, d
	call .digit
.goal:
	ld a, [wBonusLeft]
	or a
	ret z
	ld d, a
	ld a, [wBonusGoal]
	ld bc, $0874 ; one sprite, the star
	ld e, 14
	cp BONUS_STARS
	jr z, .star
	ld a, [wBonusGoalAttr]
	ld b, a
	ld c, $60
	ld e, 12
	call .icon
	ld e, 20
	call .icon
	ld b, $09 ; the brown palette for his mouth: its third colour is pink
	ld e, 20
.star:
	call .icon
	ld a, e
	add a, 10
	ld e, a
	ld a, d
	ld d, -1
.tens:
	inc d
	sub 10
	jr nc, .tens
	add a, 10
	ld c, a
	ld a, d
	or a
	jr z, .units
	call .digit
	ld a, e
	add a, 9
	ld e, a
.units:
	ld a, c
.digit: ; a at x = e
	ld [hl], COUNTERS_Y
	inc l
	ld [hl], e
	inc l
	and $0f
	add a, a
	add a, $60
	ld [hli], a
	xor a
	ld [hli], a
	ret

.icon: ; tile c with attributes b
	ld [hl], COUNTERS_Y
	inc l
	ld [hl], e
	inc l
	ld a, c
	ld [hli], a
	inc c
	inc c
	ld a, b
	ld [hli], a
	ret

; The Kremkoin of a bonus room: hidden until all is done.
Dkc2_HiddenKremkoin::
	ld a, [wBonusLeft]
	or a
	jr nz, .wait
	set_byte OBJ_FLAGS, $11
	set_byte OBJ_COLLISION, $02
	set_state Obj_AnimateAndDespawn
	dkc2_sfx KREMKOIN
.wait:
	call DespawnIfOutOfRange
	jp NextObject

SECTION "DKC2 bonus room text", ROMX, BANK[$fa], ALIGN[4]
INCLUDE "build/gen/objects/text.inc"
