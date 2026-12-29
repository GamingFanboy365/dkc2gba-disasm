; Donkey Kong Country 2: bonus rooms. In the bank of the object lists, which
; has the room's record.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"

; A bonus room has a time limit and something to do; then its Kremkoin shows,
; and taking that wins the room. One object without a picture plays this. Its
; record (level object 254):
;   db seconds (BCD), number of enemies or bananas to get, 0 = the Kremkoin is
;   there from the start
; GBA: gBonusRooms, BonusRoom_UpdateTimer, Bonus_IsChallengeComplete,
; Kremkoin_StateHidden. Not made: the screen that says what to do.
DEF BONUS_FRAMES  EQU $32 ; left of this second
DEF BONUS_SECONDS EQU $33 ; left (BCD)

SECTION "DKC2 bonus rooms", ROMX, BANK[$fa]

; At the start of a level, from Dkc2_SpawnHUD.
Dkc2_SpawnBonusRoom::
	xor a
	ld [wBonusRoom], a
	ld [wBonusLeft], a
	ld a, [sLevelObjState + $fe]
	cp DKC2_ROPES_STATE
	ret nz
	ld a, [sLevelObjInit + $fe]
	ld l, a
	ld a, [sLevelObjInit + $1fe]
	ld h, a
	ld a, [hli]
	ld e, a
	ld a, [hl]
	ld [wBonusLeft], a
	ld a, BONUS_RUNNING
	ld [wBonusRoom], a
	call AllocObject
	ret c
	push de
	ld hl, .init
	call ApplyObjInit
	pop de
	field BONUS_SECONDS
	ld [hl], e
	ret

.init:
	obj_byte OBJ_FLAGS, $01
	obj_handler Dkc2_BonusRoom
	obj_byte BONUS_FRAMES, 60
	obj_end

Dkc2_BonusRoom::
	call .draw_seconds
	ldh a, [hObjectRunMask]
	and $02
	jp nz, NextObject
	ld a, [wBonusRoom]
	cp BONUS_WON
	jr z, .won
	field BONUS_FRAMES
	dec [hl]
	jp nz, NextObject
	ld [hl], 60
	inc l ; BONUS_SECONDS
	ld a, [hl]
	or a
	jr z, .lost
	dec a
	daa
	ld [hl], a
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
	call Dkc2_BonusRoom.draw_seconds
	jp NextObject

; Two digits at the top, as DKC1's counters are drawn.
Dkc2_BonusRoom.draw_seconds:
	field BONUS_SECONDS
	ld d, [hl]
	ldh a, [hSpriteLayerFill]
	bit 7, a
	ret nz ; no room for more sprites
	ld l, a
	ld h, HIGH(wSpriteLayer0)
	ld e, 80
	ld a, d
	swap a
	call .digit
	ld e, 89
	ld a, d
	call .digit
	ld a, l
	ldh [hSpriteLayerFill], a
	ret

.digit:
	ld [hl], 24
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
