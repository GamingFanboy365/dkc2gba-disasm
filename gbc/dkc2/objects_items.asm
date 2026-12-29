; Donkey Kong Country 2: items, treasure chests, the level target, barrels to
; other rooms, hooks and the ropes of the rigging.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"

SECTION "DKC2 items bank number", ROMX[$4000], BANK[$8d]
	db $8d ; rst_farcall restores the bank from here

SECTION "DKC2 items", ROMX, BANK[$8d]

; ---------------------------------------------------------------------------
; Coins and feathers. D2_A = ITEM_*, the counter they add to.
; GBA: BananaCoin, Kremkoin, DkCoin and GoldenFeather, contact group $1d.

Dkc2_TouchItem::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz ; only the player collects
	field D2_A
	ld a, [hl]
	push af
	add a, LOW(wBananaCoins)
	ld l, a
	ld h, HIGH(wBananaCoins)
	ld a, [hl]
	cp 99
	jr nc, .full
	inc [hl]
.full:
	pop af
	ld hl, Dkc2_ItemSounds
	add a, l
	ld l, a
	adc a, h
	sub l
	ld h, a
	ld a, [hl]
	ld [wSFXQueue + 1], a
	; Kremkoins and DK coins are found once: a bit of the level's bonuses
	rst_farcall SetLevelFlag
	jp DeleteObjectForGood

Dkc2_ItemSounds:
	db OBJGFX_SFX_COIN, OBJGFX_SFX_KREMKOIN, OBJGFX_SFX_KREMKOIN, OBJGFX_SFX_COIN

; First frame of a Kremkoin or DK coin: not there if it was taken before.
; ENTRANCE_FLAG = its bit in the level's bonuses (wBonusesFound), from 1.
Dkc2_FlaggedItem::
	call Dkc2_IsFlagSet
	jr nz, .taken
	set_state Obj_AnimateAndDespawn
	jp NextObject

.taken:
	call DeleteObjectForGood
	jp NextObject

; zero flag clear = the level flag ENTRANCE_FLAG is set
Dkc2_IsFlagSet::
	field ENTRANCE_FLAG
	ld a, [hl]
	or a
	ret z
	call GetBitMask ; de
	ld a, $04
	ldh [rSVBK], a
	ld a, [wLevel]
	add a, a
	add a, a
	inc a
	inc a ; the second word: a restart at the star barrel clears the first
	ld l, a
	ld h, HIGH(wBonusesFound)
	ld a, [hli]
	and e
	ld e, a
	ld a, [hl]
	and d
	or e
	ret


; ---------------------------------------------------------------------------
; Treasure chest. Lies on the ground; breaks when it is thrown at an enemy
; (Dkc2_BreakThrowable) and lets go of what is in it.
; GBA: TreasureChest_ReleaseContents: the item flies up at $400 and stays
; where it lands.

Dkc2_ReleaseChestItem::
	rst_farcall SaveObjectPosition
	field D2_B
	ld a, [hl]
	ldh [hScratch2], a
	field ENTRANCE_FLAG ; of a Kremkoin inside
	ld a, [hl]
	ldh [hScratch2 + 1], a
	push bc
	call AllocObject
	jr c, .no_room
	ldh a, [hScratch2]
	cp CHEST_K
	jr nc, .letter
.other:
	add a, a
	add a, a
	add a, LOW(.lists)
	ld l, a
	adc a, HIGH(.lists)
	sub l
	ld h, a
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	ld a, [hl]
	ld h, d
	ld l, e
	call Dkc2_InitFromBank
	rst_farcall MoveObjectToSavedPosition
	ld hl, ObjInit_ChestItem
	call ApplyObjInit
	ldh a, [hScratch2 + 1]
	field ENTRANCE_FLAG
	ld [hl], a
.no_room:
	pop bc
	ret

.letter:
	; a letter already found: bananas
	sub CHEST_K
	ld e, a
	ld d, $01
	jr z, .got_bit
.next_bit:
	sla d
	dec e
	jr nz, .next_bit
.got_bit:
	ld a, $04
	ldh [rSVBK], a
	ld a, [wLevel]
	add a, a
	add a, a
	ld l, a
	ld h, HIGH(wBonusesFound)
	ld a, [hl]
	and d
	ld a, CHEST_BUNCH
	jr nz, .other
	ldh a, [hScratch2]
	jr .other

MACRO chest_item ; list, 0 to fill up
	dw \1
	db BANK(\1), 0
ENDM
.lists:
	chest_item Init_BananaBunch ; 0: not used
	chest_item Init_Kremkoin ; 1
	chest_item Init_BananaCoin ; 2
	chest_item Init_BananaBunch ; 3
	chest_item Init_BalloonRED ; 4 red
	chest_item Init_BalloonGREEN ; 5 green
	chest_item Init_BalloonBLUE ; 6 blue
	chest_item Init_Kremkoin ; 7
	chest_item Init_LetterK ; 8 K
	chest_item Init_LetterO ; O
	chest_item Init_LetterN ; N
	chest_item Init_LetterG ; G

ObjInit_ChestItem:
	obj_byte OBJ_CONTACT, $00
	obj_handler Dkc2_FlyingItem
	obj_byte OBJ_COLLISION, $02
	obj_word OBJ_XVEL, $0000
	obj_word OBJ_TARGET_XVEL, $0000
	obj_word OBJ_YVEL, -$02ab
	obj_word OBJ_YACCEL, $001b
	obj_word OBJ_TARGET_YVEL, $0400
	obj_end

; Rises, falls, lies on the ground.
Dkc2_FlyingItem::
	rst_farcall Dkc2_MoveOnTerrain
	field OBJ_CONTACT
	bit 0, [hl]
	jr z, .draw
	set_state Dkc2_LandedItem
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; KONG letter: only there if it was not found before. DKC1's (KongLetter in
; bank $0A) has one picture, this one turns.
Dkc2_Letter::
	ld a, $04
	ldh [rSVBK], a
	ld a, [wLevel]
	add a, a
	add a, a
	ld e, a
	ld d, HIGH(wBonusesFound)
	ld a, [de]
	field LETTER_BIT
	and [hl]
	jr nz, .found
	set_byte OBJ_COLLISION, $02
	set_state Dkc2_LandedItem
	jr Dkc2_FlyingItem.draw

.found:
	call DeleteObject
	jp NextObject

Dkc2_LandedItem::
	jr Dkc2_FlyingItem.draw


; ---------------------------------------------------------------------------
; Level target. Falling onto it wins the level. With enough speed (a fall of
; 44 pixels, or a bounce) the prize over it comes down; else only the plate
; jumps. The prizes take turns, 64 frames each.
; GBA: LevelTarget_StateMain, _StateHit, _LaunchPrize; PlayerKong_HandleContacts;
; gLevelTargetPrizes.

DEF TARGET_PRIZES EQU D2_A      ; (word) list of four prizes, TARGET_*
DEF TARGET_CHILD  EQU D2_B      ; (word) slot of the prize
DEF TARGET_HOME_Y EQU $30       ; (word) where the plate lies
DEF PRIZE_STEP    EQU D2_THROW  ; number of the prize shown
DEF PRIZE_HEIGHT  EQU 53        ; GBA: 79

DEF TARGET_BUNCH       EQU 0
DEF TARGET_BALLOON     EQU 1
DEF TARGET_BANANA_COIN EQU 2
DEF TARGET_LETTER_G    EQU 3

; What each prize looks like: script, palette
Dkc2_PrizeLooks:
	dw OBJGFX_BUNCH_ANIM, OBJGFX_BUNCH_PAL
	dw OBJGFX_BALLOONRED_ANIM, OBJGFX_BALLOONRED_PAL
	dw OBJGFX_BANANACOIN_ANIM, OBJGFX_BANANACOIN_PAL
	dw OBJGFX_LETTERG_ANIM, OBJGFX_LETTERG_PAL

; Prizes of the rooms, in the order they appear.
Dkc2_Prizes_Bananas:: ; rooms 1-4
	db TARGET_BUNCH, TARGET_BALLOON, TARGET_BUNCH, TARGET_BANANA_COIN
Dkc2_Prizes_Coins:: ; room 5
	db TARGET_BANANA_COIN, TARGET_LETTER_G, TARGET_BANANA_COIN, TARGET_BUNCH

Dkc2_LevelTarget::
	field OBJ_Y
	ld a, [hli]
	ld e, a
	ld d, [hl]
	field TARGET_HOME_Y
	ld a, e
	ld [hli], a
	ld [hl], d
	rst_farcall SaveObjectPosition
	push bc
	call AllocObject
	jr c, .no_prize
	rst_farcall MoveObjectToSavedPosition
	ld hl, ObjInit_TargetPrize
	call InitObject
	pop de
	push de
	field TARGET_CHILD ; the prize knows the target
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_Y
	ld a, [hl]
	sub PRIZE_HEIGHT
	ld [hli], a
	ld a, [hl]
	sbc a, $00
	ld [hl], a
	ld h, d
	ld l, e
	ld de, wObjects + TARGET_CHILD
	add hl, de
	ld a, c
	ld [hli], a
	ld [hl], b
.no_prize:
	pop bc
	set_state Dkc2_LevelTargetIdle
	jp NextObject

Dkc2_LevelTargetIdle::
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

ObjInit_TargetPrize:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_TargetPrize
	obj_byte OBJ_LAYER, $01
	obj_byte PRIZE_STEP, $ff
	obj_byte D2_TIMER, 1
	obj_end

; The prize hangs there and changes every 64 frames.
Dkc2_TargetPrize::
	call Dkc2_IsTargetThere
	jr nz, .delete ; it has left the screen
	field D2_TIMER
	dec [hl]
	jr nz, .draw
	ld [hl], 64
	call Dkc2_NextPrize
.draw:
	call AnimateObject
	jp NextObject

.delete:
	call DeleteObject
	jp NextObject

; zero flag set = the target of prize bc is still in its slot
Dkc2_IsTargetThere:
	field TARGET_CHILD
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld hl, wObjects + OBJ_FLAGS
	add hl, de
	ld a, [hl]
	and $01
	xor $01
	ret nz
	ld hl, wObjects + D2_TOUCH
	add hl, de
	ld a, [hli]
	cp LOW(Dkc2_TouchLevelTarget)
	ret nz
	ld a, [hl]
	cp HIGH(Dkc2_TouchLevelTarget)
	ret

Dkc2_NextPrize:
	field PRIZE_STEP
	ld a, [hl]
	inc a
	and $03
	ld [hl], a
	call Dkc2_GetPrize
	add a, a
	add a, a
	add a, LOW(Dkc2_PrizeLooks)
	ld l, a
	adc a, HIGH(Dkc2_PrizeLooks)
	sub l
	ld h, a
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	ld a, [hl]
	push af
	field OBJ_ANIM
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_ANIM_TIMER
	ld [hl], $00
	pop af
; Gives the object palette a in place of the one it has.
Dkc2_SetPalette:
	push af
	field OBJ_PALETTE
	ld a, [hl]
	call FreeObjPalette
	pop af
	field OBJ_PALETTE
	ld [hl], a
	call AllocObjPalette
	ld e, a
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $f8
	or e
	ld [hl], a
	ret

; a = TARGET_* of prize bc, from its target's list
Dkc2_GetPrize:
	field PRIZE_STEP
	ld a, [hl]
	push af
	field TARGET_CHILD
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, wObjects + TARGET_PRIZES
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	pop af
	add a, l
	ld l, a
	adc a, h
	sub l
	ld h, a
	ld a, [hl]
	ret

; The player touches the target: counts only coming down.
Dkc2_TouchLevelTarget::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ret c
	ld a, [wPlayer + OBJ_YVEL + 1]
	bit 7, a
	ret nz
	ld e, a
	field OBJ_COLLISION
	ld [hl], $00
	xor a
	ldh [hContactMask], a
	ld a, OBJGFX_SFX_TARGET
	ld [wSFXQueue + 1], a
	; fast enough? $345 = a fall of 44 GBA pixels
	ld a, [wPlayer + OBJ_YVEL]
	sub $45
	ld a, e
	sbc a, $03
	jr nc, .prize
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	and $7f
	cp $0a ; bouncing off an enemy counts too
	jr z, .prize
	set_word OBJ_YVEL, -$02ab
	set_word OBJ_YACCEL, $001b
	set_word OBJ_TARGET_YVEL, $07ff
	set_state Dkc2_TargetPlateHit
	xor a
	jr .end_level

.prize:
	set_word OBJ_YVEL, -$0355
	set_state Dkc2_TargetPlateLaunched
	field TARGET_CHILD
	ld a, [hli]
	ld h, [hl]
	ld l, a
	or h
	jr z, .end_level ; no slot was free for the prize
	push bc
	ld b, h
	ld c, l
	set_state Dkc2_PrizeWaits
	field OBJ_FLAGS
	set 1, [hl] ; goes on while the level ends
	pop bc
	ld a, 1
.end_level:
	; the player hops off; the level ends when the prize is his
	ld e, a
	field OBJ_FLAGS
	set 1, [hl]
	ld a, [wItemsInFlight]
	add a, e
	ld [wItemsInFlight], a
	push bc
	rst_farcall BouncePlayer
	ld a, SONG_DKC2_LevelComplete
	call PlaySong
	pop bc
	rst_farcall Save_MarkLevelCleared
	ld a, $04
	ldh [rSVBK], a
	ld a, [wLevel]
	add a, a
	add a, a
	inc a
	ld l, a
	ld h, HIGH(wBonusesFound)
	res 7, [hl] ; the star barrel no longer counts
	push bc
	rst_farcall Player_BeginExit
	ld bc, $0000
	ld hl, ObjInit_Player_Winning
	call ApplyObjInit
	pop bc
	ret

ObjInit_Player_Winning:
	obj_handler Dkc2_PlayerWins
	obj_word OBJ_TARGET_XVEL, $0100
	obj_word OBJ_XACCEL, $0010
	obj_word OBJ_YACCEL, $0050
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_end

; The player after the target: lands, stands there until the prize has come
; down (wItemsInFlight), then the level ends as in DKC1. bc = 0.
Dkc2_PlayerWins::
	rst_farcall Dkc2_MoveOnTerrain
	call AnimateObject
	ld hl, wPlayer + OBJ_CONTACT
	bit 0, [hl]
	jr z, .next
	ld a, [wPlayer + OBJ_TARGET_XVEL + 1]
	or a
	jr z, .standing
	xor a
	ld [wPlayer + OBJ_TARGET_XVEL + 1], a
	ld [wPlayer + OBJ_XVEL], a
	ld [wPlayer + OBJ_XVEL + 1], a
	ld a, 60
	ld [wPlayer + PLAYER_LOCK_TIMER], a
	push bc
	rst_farcall Player_SetKongOnLand
	pop bc
	set_state Dkc2_PlayerWins
	ld hl, wPlayer + OBJ_FLAGS
	set 1, [hl] ; goes on while the others stand still
	jr .next

.standing:
	ld hl, wPlayer + PLAYER_LOCK_TIMER
	ld a, [hl]
	or a
	jr z, .wait
	dec [hl]
	jr .next

.wait:
	ld a, [wItemsInFlight]
	or a
	jr nz, .next
	rst_farcall Player_BeginExit
.next:
	jp NextObject

; The plate after a weak hit: jumps and bounces ($96/$100 of the speed back).
Dkc2_TargetPlateHit::
	call UpdateVelocity
	call ApplyVelocity
	call Dkc2_CompareHomeY
	jr c, .next
	; back at its place
	field TARGET_HOME_Y
	ld a, [hli]
	ld e, a
	ld d, [hl]
	field OBJ_Y
	ld a, e
	ld [hli], a
	ld [hl], d
	; speed times -5/8 (the GBA has 150/256)
	field OBJ_YVEL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld d, h
	ld e, l
	add hl, hl
	add hl, hl
	add hl, de
	srl h
	rr l
	srl h
	rr l
	srl h
	rr l
	xor a
	sub l
	ld e, a
	ld a, $00
	sbc a, h
	ld d, a
	field OBJ_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	ld a, d
	cp $ff
	jr c, .next
	ld a, e
	cp $c0
	jr c, .next
	set_state Dkc2_TargetPlateLies
.next:
	jp NextObject

Dkc2_TargetPlateLies::
	jp NextObject

; The plate after a good hit: flies up to the prize and goes on upwards.
Dkc2_TargetPlateLaunched::
	call ApplyVelocity
	field D2_TIMER
	inc [hl]
	ld a, [hl]
	cp 80
	jr c, .next
	field OBJ_FLAGS
	res 4, [hl] ; long above the screen
	field OBJ_YVEL + 1
	ld [hl], $00
	field D2_TIMER
	dec [hl]
.next:
	jp NextObject

; The prize: hit after 50 pixels, falls, and is handed over on the ground.
Dkc2_PrizeWaits::
	field RANGE_PLUS ; frames since the hit
	inc [hl]
	ld a, [hl]
	cp 15 ; 50 pixels at $355
	jr c, .draw
	rst_farcall SpawnBarrelDebris
	ld a, $12
	ld [wSFXQueue + 3], a
	ld hl, ObjInit_PrizeFalls
	call ApplyObjInit
.draw:
	jp Dkc2_TargetPrize.draw

ObjInit_PrizeFalls:
	obj_handler Dkc2_PrizeFalls
	obj_word OBJ_YVEL, $0000
	obj_word OBJ_YACCEL, $001b
	obj_word OBJ_TARGET_YVEL, $0355
	obj_byte D2_TIMER, 0
	obj_end

Dkc2_PrizeFalls::
	call UpdateVelocity
	call ApplyVelocity
	field D2_TIMER
	inc [hl]
	ld a, [hl]
	cp 32 ; 53 pixels at $1b per frame per frame
	jr c, .draw
	ld hl, wItemsInFlight
	dec [hl]
	call Dkc2_GivePrize
.draw:
	jp Dkc2_TargetPrize.draw

; The prize turns into the item itself and flies to its counter.
Dkc2_GivePrize:
	field OBJ_COLLISION
	ld [hl], $00
	field OBJ_FLAGS
	set 1, [hl]
	call Dkc2_GetPrize
	or a
	jr z, .bunch
	dec a
	jr z, .balloon
	dec a
	jr z, .coin
	; letter G
	ld a, $04
	ldh [rSVBK], a
	ld a, [wLevel]
	add a, a
	add a, a
	ld l, a
	ld h, HIGH(wBonusesFound)
	set 3, [hl]
	ld a, $07
	ld [wSFXQueue + 1], a
	jp DeleteObject

.coin:
	ld hl, wBananaCoins
	ld a, [hl]
	cp 99
	jr nc, .coin_done
	inc [hl]
.coin_done:
	ld a, OBJGFX_SFX_COIN
	ld [wSFXQueue + 1], a
	jp DeleteObject

.balloon:
	ld a, $1a
	ld [wSFXQueue + 1], a
	ld hl, wHUDFlags
	set 0, [hl]
	rst_farcall GiveExtraLife
	jp DeleteObject

.bunch:
	ld a, [wBananasPending]
	add a, 10
	ld [wBananasPending], a
	ld a, OBJGFX_SFX_BUNCH
	ld [wSFXQueue + 1], a
	jp DeleteObject

; carry = OBJ_Y is above TARGET_HOME_Y
Dkc2_CompareHomeY:
	field TARGET_HOME_Y
	ld a, [hli]
	ld e, a
	ld d, [hl]
	field OBJ_Y
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	ret


; ---------------------------------------------------------------------------
; To other rooms: bonus barrel, warp barrel, wall to break, Kong's cannon.
; D2_B = room, D2_B + 1 = entry point in it, as in the GBA placements;
; ENTRANCE_FLAG = the level flag of the bonus, 0 = none.
;
; The levels part gives the way there: when DKC2_ROOM_ENTRANCES is defined,
; build/gen/levels/room_entrances.inc has a line
;	room_entrance room, entry, LevelEntrance_x, LevelEntrance_y
; for each, y being where the player comes back to. Without a line for it, the
; barrel does nothing.

MACRO room_entrance
	db \1, \2
	dw \3, \4
ENDM

Dkc2_RoomEntrances:
IF DEF(DKC2_ROOM_ENTRANCES)
	INCLUDE "build/gen/levels/room_entrances.inc"
ENDC
	db $00

Dkc2_TouchBonusBarrel:: ; also the warp barrel
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
Dkc2_GoToRoom::
	field D2_B
	ld a, [hli]
	ld d, a
	ld e, [hl]
	ld hl, Dkc2_RoomEntrances
.next_entrance:
	ld a, [hli]
	or a
	ret z ; not known
	cp d
	jr nz, .skip
	ld a, [hl]
	cp e
	jr z, .found
.skip:
	push de
	ld de, 5
	add hl, de
	pop de
	jr .next_entrance

.found:
	inc hl
	ld a, [hli]
	ld [wLevelEntrance], a
	ld a, [hli]
	ld [wLevelEntrance + 1], a
	ld a, [hli]
	ld [wReturnEntrance], a
	ld a, [hl]
	ld [wReturnEntrance + 1], a
	ld a, $5e
	ld [wSFXQueue + 3], a
	field OBJ_COLLISION
	xor a
	ld [hl], a
	ldh [hContactMask], a
	ld hl, wPlayer + OBJ_FLAGS
	res 4, [hl] ; inside
	rst_farcall Player_DropCarried
	ld a, $05
	ld [wPlayer + PLAYER_HOLD_KIND], a
	push bc
	rst_farcall Player_ExitToEntrance
	pop bc
	ret

; A wall: a thrown or carried object breaks it, or an animal friend.
; GBA: BreakableWall_StateSolid28, _HandleMessage.
Dkc2_TouchWall::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	jr nz, .object
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	ret z
	jr .break

.object:
	rst_farcall Dkc2_UseUpObject
.break:
	ld a, $2b
	ld [wSFXQueue + 1], a
	jr Dkc2_GoToRoom

; Kong's cannon: takes a cannonball thrown into it, then the player.
; GBA: KongCannon_HandleMessage ($12: loaded, 4: entered).
Dkc2_TouchKongCannon::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	jr z, .player
	field D2_TIMER
	ld a, [hl]
	or a
	ret nz ; has one
	push bc
	push hl
	ld hl, hContactObject
	ld a, [hli]
	ld b, [hl]
	ld c, a
	field OBJ_KIND
	ld a, [hl]
	cp KIND_THROWABLE
	jr nz, .no_ball
	field D2_THROW
	ld a, [hl]
	cp THROW_CANNONBALL
	jr nz, .no_ball
	rst_farcall Dkc2_TakeAway
	pop hl
	pop bc
	ld [hl], $01 ; loaded
	ld a, $16
	ld [wSFXQueue + 3], a
	ret

.no_ball:
	pop hl
	pop bc
	ret

.player:
	field D2_TIMER
	ld a, [hl]
	or a
	ret z
	jp Dkc2_GoToRoom


; ---------------------------------------------------------------------------
; Invincibility barrel: 800 frames in which nothing hurts and every touch
; defeats. An object without a picture counts them (wInvincible) and keeps the
; player blinking. GBA: InvincibilityBarrel_HandleMessage,
; PlayerKong_HitEnemyWithTimer.

Dkc2_TouchInvincibility::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	ld a, LOW(800)
	ld [wInvincible], a
	ld a, HIGH(800)
	ld [wInvincible + 1], a
	rst_farcall SpawnBarrelDebris
	ld a, $12
	ld [wSFXQueue + 3], a
	field OBJ_COLLISION
	ld [hl], $00
	field OBJ_FLAGS
	ld [hl], $01
	set_state Dkc2_CountInvincible
	jp MarkObjectSpawnDone

Dkc2_CountInvincible::
	ld hl, wInvincible
	ld a, [hl]
	sub 1
	ld [hli], a
	ld a, [hl]
	sbc a, $00
	ld [hld], a
	or [hl]
	jr z, .end
	ld a, $02
	ld [wPlayer + PLAYER_BLINK_TIMER], a
	jp NextObject

.end:
	call DeleteObject
	jp NextObject


; ---------------------------------------------------------------------------
; Ropes. A climbing field is a piece of rigging with a rope every 16 pixels;
; a hanging rope runs from left to right and is climbed along hand over hand.
; Each is one object: DKC1's Rope, moved to where the player is.
; GBA: Zones_IsClimbRopeAt, Zones_IsHangRopeRowAt; zones of type 5 and 7.
;
; RANGE_MINUS (word) = left end, RANGE_PLUS (word) = right end, in the level.
; ROPE_TOP, ROPE_BOTTOM: as for DKC1's Rope (pixels below OBJ_Y).

DEF HANG_SPEED EQU 2 ; pixels in three frames (GBA: $100/256 pixel a frame)

Dkc2_ClimbField::
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	or a
	jp nz, .next
	call Dkc2_RopeFollowsPlayer
	jr nc, .next ; the player is beside it
	; to the middle of the nearest rope: every 16 pixels from the left end + 8
	; (a field is less than 256 pixels wide)
	field RANGE_MINUS
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_X
	ld a, [hl]
	sub e
	and $f0
	add a, $08
	add a, e
	ld [hli], a
	ld a, d
	adc a, $00
	ld [hl], a
	call Dkc2_TryGrabRope
.next:
	call DespawnIfOutOfRange
	jp NextObject

Dkc2_HangRope::
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	or a
	jr nz, .next
	call Dkc2_RopeFollowsPlayer
	jr nc, .next
	ld a, [wPlayer + OBJ_YVEL + 1]
	bit 7, a
	jr nz, .next ; catches it only coming down
	call Dkc2_TryGrabRope
.next:
	call DespawnIfOutOfRange
	jp NextObject

; Held: moves the player along, with the pad.
Dkc2_HangRopeHeld::
	ld a, [wFrameCounter]
	and $03
	jr z, .next ; three frames of four: a pixel, $c0/256 on average
	ldh a, [hJoyHeld]
	bit 5, a
	jr nz, .left
	bit 4, a
	jr z, .next
	ld de, 1
	jr .move

.left:
	ld de, -1
.move:
	field OBJ_X
	ld a, [hl]
	add a, e
	ld e, a
	inc l
	ld a, [hl]
	adc a, d
	ld d, a
	; stays between the ends
	field RANGE_MINUS
	ld a, e
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	jr c, .next
	field RANGE_PLUS
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	jr c, .next
	field OBJ_X
	ld a, e
	ld [hli], a
	ld [hl], d
.next:
	jp NextObject

Dkc2_ClimbFieldHeld::
	jp NextObject

; OBJ_X = the player's. Carry = he is between RANGE_MINUS and RANGE_PLUS.
Dkc2_RopeFollowsPlayer:
	ld a, [wPlayer + OBJ_X]
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	ld d, a
	field RANGE_MINUS
	ld a, e
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	ccf
	ret nc
	field RANGE_PLUS
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	ccf
	ret nc
	field OBJ_X
	ld a, e
	ld [hli], a
	ld [hl], d
	scf
	ret

; The player takes hold if he may and is between ROPE_TOP and ROPE_BOTTOM.
Dkc2_TryGrabRope:
	ldh a, [hObjectRunMask]
	and $02
	ret nz
	ld a, [wPlayer + OBJ_COLLISION]
	and $01
	ret z
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	ret nz
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	ld e, a
	inc l
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, [hl]
	ld d, a ; de = how far below the object he is
	field ROPE_TOP
	ld a, e
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	rlca
	ret c
	field ROPE_BOTTOM
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	rlca
	ret c
	field OBJ_KIND
	ld a, [hl]
	cp KIND_HANG_ROPE
	jr nz, .climb
	set_state Dkc2_HangRopeHeld
	jr .grab

.climb:
	set_state Dkc2_ClimbFieldHeld
.grab:
	rst_farcall Player_GrabRope
	ret

; From Rope_Released in bank $0A, ten frames after the player let go: what the
; rope does next.
Dkc2_RopeReady::
	field OBJ_KIND
	ld a, [hl]
	cp KIND_CLIMB_FIELD
	jr z, .climb_field
	cp KIND_HANG_ROPE
	jr z, .hang_rope
	set_state Rope
	ret

.climb_field:
	set_state Dkc2_ClimbField
	ret

.hang_rope:
	set_state Dkc2_HangRope
	ret


; ---------------------------------------------------------------------------
; Barrel cannons: the picture for the angle in OBJ_ANIM_WORD (bits 4-7).
; CANNON_OPTIONS: bit 3 = shoots by itself, bit 4 = arrow barrel, whose
; picture stays. For DKC1's BarrelCannon (bank $08).
Dkc2_SetCannonFrame::
	field OBJ_ANIM_WORD
	ld a, [hl]
	and $f0
	rrca
	rrca
	rrca
	field CANNON_OPTIONS
	bit 4, [hl]
	ret nz
	bit 3, [hl]
	jr z, .got_index
	add a, 2 * 16
.got_index:
	add a, LOW(.frames)
	ld l, a
	adc a, HIGH(.frames)
	sub l
	ld h, a
	ld a, [hli]
	ld e, a
	ld d, [hl]
	field OBJ_FRAME
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

.frames:
FOR N, 1, 17
	dw Frame_Dkc2_BarrelCannon_Turn_{d:N}
ENDR
FOR N, 1, 17
	dw Frame_Dkc2_AutoBarrel_Turn_{d:N}
ENDR
