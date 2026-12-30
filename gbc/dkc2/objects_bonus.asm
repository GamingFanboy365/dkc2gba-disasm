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
; What to do is said before the room, by the picture of shell_splash.asm.
DEF BONUS_FRAMES  EQU $32 ; left of this second
DEF BONUS_CLOCK   EQU $33 ; wVBlanks when it was last looked at
DEF BONUS_WAIT    EQU $34 ; frames until the clock starts

DEF BONUS_WAIT_TIME EQU 30 ; the room is faded in

SECTION "DKC2 bonus rooms", ROMX, BANK[$fa]

; At the start of a level, from Dkc2_SpawnHUD.
Dkc2_SpawnRoomThings::
	ld a, [sLevelObjState + $fd]
	cp DKC2_ROPES_STATE
	ld a, DKC2_OBJ_MORE_BANK
	jr nz, .got_bank
	ld a, [sLevelObjInit + $fd]
.got_bank:
	ld [wObjMoreBank], a
	call Dkc2_SpawnBonusRoom
	rst_farcall Dkc2_SpawnRopes
	rst_farcall W3_SpawnSnapjaw
	rst_farcall W6_SpawnSnapjaw
	rst_farcall Wind_Spawn
	rst_farcall W4_SpawnHoney
	rst_farcall Dkc2_SpawnLaunch
	rst_farcall Dkc2_StartAsAnimal
	ret

Dkc2_SpawnBonusRoom:
	call Dkc2_ForgetTiles
	xor a
	ld [wBonusRoom], a
	ld [wBonusLeft], a
	ld [wBonusStars], a
	ld [wBonusGoal], a
	ld [wBonusGoalAttr], a ; also wKrockGroup
	ld [wSecondPalette], a
	ld [wRace], a
	ld [wKackle], a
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
	ld [wBonusGoal], a
	cp BONUS_STARS
	jr nz, .no_stars
	ld a, $08
	ld [wBonusStars], a
	jr .no_enemies
.no_stars:
	cp BONUS_DEFEAT
	jr nz, .no_enemies
	ld a, PAL_DKC2_KREMLING
	call AllocObjPalette
	or $08
	ld [wBonusGoalAttr], a
.no_enemies:
	ld a, BONUS_RUNNING
	ld [wBonusRoom], a
	call AllocObject
	ld hl, .init
	call ApplyObjInit
	ret

.init:
	obj_byte OBJ_FLAGS, $01
	obj_handler Dkc2_BonusRoom
	obj_byte BONUS_FRAMES, 60
	obj_byte BONUS_WAIT, BONUS_WAIT_TIME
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
	field BONUS_WAIT
	ld a, [hl]
	or a
	jr nz, .wait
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

.wait:
	cp BONUS_WAIT_TIME
	call z, .load_icon
	field BONUS_WAIT
	dec [hl]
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
	xor a
	ld [wPlayer + OBJ_COLLISION], a
	ld [wPlayer + OBJ_TARGET_XVEL], a
	ld [wPlayer + OBJ_TARGET_XVEL + 1], a
	set_state Dkc2_BonusRoomOver
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp 4
	jr z, .in_cart
	call Dkc2_GoesBack
	jp NextObject

.in_cart: ; the cart rides on until then
	set_state Dkc2_BonusRoomOverInCart
	jp NextObject

Dkc2_BonusRoomOver::
	call Dkc2_BonusRoom.spin_stars
	; a barrel he was in when the time was over still shoots him, and an animal
	; still turns back into him
	ld hl, wPlayer + OBJ_HANDLER
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, Player_Launched
	call .is_it
	ld de, Player_OnGround
	call .is_it
	ld de, Player_InAir
	call .is_it
	jp NextObject

.is_it:
	ld a, l
	cp e
	ret nz
	ld a, h
	cp d
	ret nz
	jp Dkc2_GoesBack

Dkc2_BonusRoomOverInCart::
	call Dkc2_BonusRoom.spin_stars
	call IsMusicPlaying
	jp nz, NextObject
	set_state Dkc2_BonusRoomOver
	; unless he has fallen out of the room and is on his way already
	ld hl, wPlayer + OBJ_HANDLER
	ld a, [hli]
	cp LOW(Player_ExitWait)
	jr nz, .goes
	ld a, [hl]
	cp HIGH(Player_ExitWait)
	jp z, NextObject
.goes:
	ld hl, wPlayer + OBJ_HANDLER
	ld a, [hli]
	cp LOW(Player_ExitFade)
	jr nz, .goes_now
	ld a, [hl]
	cp HIGH(Player_ExitFade)
	jp z, NextObject
.goes_now:
	call Dkc2_GoesBack
	jp NextObject

Dkc2_GoesBack:
	; the animal comes along to the level, except from Bramble Blast's second
	; room. GBA: EnterGameMode3
	ld a, [wLevelEntrance]
	cp LOW(DKC2_Entrance_Room108_Start)
	jr nz, .comes_along
	ld a, [wLevelEntrance + 1]
	cp HIGH(DKC2_Entrance_Room108_Start)
	jr nz, .comes_along
	ld hl, wKongs
	ld a, [hl]
	and $03
	ld [hl], a
.comes_along:
	ld hl, wPlayer + OBJ_BANK
	ld a, BANK(Player_ExitAfterJingle)
	ld [hli], a
	ld a, LOW(Player_ExitAfterJingle)
	ld [hli], a
	ld [hl], HIGH(Player_ExitAfterJingle)
	ret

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

; The Kremling's head, or the large star, goes to tiles that nothing uses,
; $60-$65 of the second bank.
Dkc2_BonusRoom.load_icon:
	ld a, 1
	ldh [rVBK], a
	ld hl, KremlingIcon
	ld a, [wBonusStars]
	or a
	jr z, .got_icon
	ld hl, StarIcon ; the 32 bytes after it are the head's
.got_icon:
	ld a, h
	ldh [rHDMA1], a
	ld a, l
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
	ld bc, $0860 ; the star, in the colours of the digits
	ld e, 12
	cp BONUS_STARS
	jr z, .star
	ld a, [wBonusGoalAttr]
	ld b, a
	call .icon
	ld e, 20
	call .icon
	ld b, $09 ; the brown palette for his mouth: its third colour is pink
	jr .last
.star:
	call .icon
.last:
	ld e, 20
	call .icon
	ld e, 30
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

SECTION "DKC2 bonus room pictures", ROMX, BANK[$fa], ALIGN[4]
INCLUDE "build/gen/objects/text.inc"
