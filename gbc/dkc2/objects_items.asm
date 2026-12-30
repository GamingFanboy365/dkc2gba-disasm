; Donkey Kong Country 2: items, treasure chests, the level target, barrels to
; other rooms, hooks and the ropes of the rigging.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/kongs_consts.inc"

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
	; the Kremkoin of a bonus room wins it, or the DK coin in the Lost World, but counts only once
	field D2_A
	ld a, [hl]
	cp ITEM_KREMKOIN
	jr z, .wins
	cp ITEM_DK_COIN
	jr nz, .count
.wins:
	ld hl, wBonusRoom
	ld a, [hl]
	or a
	jr z, .count
	ld [hl], BONUS_WON
	call Dkc2_IsFlagSet
	jp nz, DeleteObjectForGood
.count:
	call .count_item
	jp DeleteObjectForGood

.count_item:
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
	call Dkc2_SaveCoins
	field D2_A
	ld a, [hl]
	jp Dkc2_ShowCoins

Dkc2_ItemSounds:
	db OBJGFX_SFX_COIN, OBJGFX_SFX_KREMKOIN, OBJGFX_SFX_KREMKOIN, OBJGFX_SFX_COIN

; First frame of a Kremkoin or DK coin: not there if it was taken before.
; ENTRANCE_FLAG = its bit in the level's bonuses (wBonusesFound), from 1.
Dkc2_FlaggedItem::
	ld a, [wBonusRoom]
	or a
	jr z, .in_level
	; a bonus room can be won again, even if this gives nothing
	field OBJ_FLAGS
	ld [hl], $01
	set_byte OBJ_COLLISION, $00
	set_state Dkc2_HiddenKremkoin
	jp NextObject

.in_level:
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
	cp CHEST_FEATHER
	jr z, .feather
	cp CHEST_DK_COIN
	jr nc, .other
	cp CHEST_K
	jr nc, .letter
	or a
	jp z, .banana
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
	; things to carry keep their own handlers
	ldh a, [hScratch2]
	ld hl, ObjInit_ChestThing
	cp CHEST_CANNONBALL
	jr z, .fly
	cp CHEST_DK_BARREL
	jr nc, .fly
	ld hl, ObjInit_ChestItem
.fly:
	call ApplyObjInit
	ldh a, [hScratch2]
	cp CHEST_CANNONBALL
	jr z, .no_room
	cp CHEST_DK_BARREL
	jr nc, .no_room
	ldh a, [hScratch2 + 1]
	field ENTRANCE_FLAG
	ld [hl], a
.no_room:
	pop bc
	ret

.banana:
	ld hl, ObjInit_ChestBanana
	call ApplyObjInit
	rst_farcall MoveObjectToSavedPosition
	pop bc
	ret

.feather:
	; as a letter: bananas when it was found before
	ldh a, [hScratch2 + 1]
	field ENTRANCE_FLAG
	ld [hl], a
	call Dkc2_IsFlagSet
	ld a, CHEST_FEATHER
	jr z, .other
	xor a
	ldh [hScratch2 + 1], a
	ld a, CHEST_BUNCH
	jr .other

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
.lists: ; GBA: TreasureItem_Release
	chest_item ObjInit_BananaBunch_6 ; 0 is not looked up: .banana
	chest_item Init_Kremkoin ; 1
	chest_item Init_BananaCoin ; 2
	chest_item ObjInit_BananaBunch_6 ; 3
	chest_item ObjInit_ExtraLifeBalloon_12 ; 4 red
	chest_item ObjInit_ExtraLifeBalloon_14 ; 5 green
	chest_item ObjInit_ExtraLifeBalloon_15 ; 6 blue
	chest_item Init_Cannonball ; 7
	chest_item ObjInit_KongLetter_12 ; 8 K
	chest_item ObjInit_KongLetter_13 ; O
	chest_item ObjInit_KongLetter_14 ; N
	chest_item ObjInit_KongLetter_15 ; G
	chest_item Init_DkCoin ; 12
	chest_item Init_GoldenFeather ; 13
	chest_item ObjInit_Barrel_9 ; 14
	chest_item ObjInit_Barrel_10 ; 15

ObjInit_ChestThing:
	obj_byte OBJ_CONTACT, $00
	obj_word OBJ_YVEL, -$0400 SCALED
	obj_end

ObjInit_ChestItem:
	obj_byte OBJ_CONTACT, $00
	obj_handler Dkc2_FlyingItem
	obj_byte OBJ_COLLISION, $02
	obj_word OBJ_XVEL, $0000
	obj_word OBJ_TARGET_XVEL, $0000
	obj_word OBJ_YVEL, -$0400 SCALED
	obj_word OBJ_YACCEL, $0028 SCALED
	obj_word OBJ_TARGET_YVEL, $0600 SCALED
	obj_end

; One banana. It has no picture of its own: its tile is always loaded, as for
; the rows of bananas (dkc2/objects_bananas.asm).
ObjInit_ChestBanana:
	obj_byte OBJ_FLAGS, $01
	obj_handler Dkc2_ChestBanana
	obj_touch Dkc2_TouchBanana
	obj_byte OBJ_COLLISION, $02
	obj_byte OBJ_HITBOX, OBJGFX_BANANACOIN_BOX
	obj_word OBJ_YVEL, -$0400 SCALED
	obj_word OBJ_YACCEL, $0028 SCALED
	obj_word OBJ_TARGET_YVEL, $0600 SCALED
	obj_end

Dkc2_ChestBanana::
	field OBJ_CONTACT
	bit 0, [hl]
	jr nz, .draw
	rst_farcall Dkc2_MoveOnTerrain
.draw:
	call GetObjectScreenPos_Camera
	ldh a, [hSpriteX + 1]
	ld e, a
	ldh a, [hSpriteY + 1]
	or e
	jr nz, .done
	ldh a, [hSpriteLayerFill]
	bit 7, a
	jr nz, .done ; no room
	ld l, a
	ld h, HIGH(wSpriteLayer0)
	ldh a, [hSpriteY]
	sub 16 ; it stands on its position
	jr c, .done
	cp $a0
	jr nc, .done
	ld [hli], a
	ldh a, [hSpriteX]
	sub 4
	jr c, .done
	cp $a8
	jr nc, .done
	ld [hli], a
	ld a, $78
	ld [hli], a
	xor a
	ld [hli], a
	ld a, l
	ldh [hSpriteLayerFill], a
.done:
	call DespawnIfOutOfRange
	jp NextObject

Dkc2_TouchBanana::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz ; only the player collects
	ld a, $08
	ld [wSFXQueue + 1], a
	field OBJ_X
	ld a, [hli]
	ldh [hTempX], a
	ld a, [hl]
	ldh [hTempX + 1], a
	field OBJ_Y
	ld a, [hli]
	sub 8
	ldh [hTempY], a
	ld a, [hl]
	sbc a, 0
	ldh [hTempY + 1], a
	push bc
	rst_farcall SpawnCollectedBanana
	pop bc
	jp DeleteObject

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
DEF PRIZE_HEIGHT  EQU 79 SCALED
DEF TARGET_NEAR   EQU OBJ_XSUB  ; the player was in the box this frame
DEF TARGET_SPEED  EQU OBJ_XVEL  ; (word) his falling speed then; on the ground $80xx
DEF TARGET_HALF   EQU 18        ; half the plate and half a Kong
DEF TARGET_ABOVE  EQU 12        ; how far above the ground the plate is hit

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
	set_word TARGET_SPEED, $8000
	set_state Dkc2_LevelTargetIdle
	jp NextObject

Dkc2_LevelTargetIdle::
	field TARGET_NEAR
	ld a, [hl]
	ld [hl], 0
	or a
	jr nz, .near
	set_word TARGET_SPEED, $8000 ; away from it: he lands elsewhere
.near:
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
; Gives the object the TNT barrel's palette in place of the one it has.
Dkc2_SetTNTPalette::
	ld a, $01
	jr Dkc2_SetPalette

; Gives the object the wooden barrel's palette in place of the one it has.
Dkc2_SetBarrelPalette::
	ld a, OBJGFX_BARREL_PAL
; the same with palette a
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

; The player is near the target. He hits it coming down on the plate, 32 pixels
; to the left of the pole: the engine knows no boxes beside their objects, so
; the box is wide and high and the place is looked at here. Often the ground
; stops him before he has been seen in the air over the plate: then his speed
; of the frame before counts.
Dkc2_TouchLevelTarget::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	field TARGET_NEAR
	ld [hl], 1
	field TARGET_SPEED
	ld a, [hli]
	ld e, a
	ld a, [hld]
	ld d, a
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .in_air
	ld a, $80
	inc l
	ld [hl], a
	jr .got_speed

.in_air:
	ld a, [wPlayer + OBJ_YVEL]
	ld e, a
	ld [hli], a
	ld a, [wPlayer + OBJ_YVEL + 1]
	ld d, a
	ld [hl], a
.got_speed:
	bit 7, d
	ret nz
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	add a, 32 + TARGET_HALF ; only the low bytes: the box is narrower than 128
	cp 2 * TARGET_HALF
	ret nc
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	add a, TARGET_ABOVE
	cp TARGET_ABOVE + 4
	ret nc
	xor a
	field TARGET_SPEED ; the plate itself moves up and down only
	ld [hli], a
	ld [hl], a
	field OBJ_COLLISION
	ld [hl], a
	ldh [hContactMask], a
	ld a, OBJGFX_SFX_TARGET
	ld [wSFXQueue + 1], a
	; fast enough? $345 = a fall of 44 GBA pixels
	ld a, e
	sub $45
	ld a, d
	sbc a, $03
	jr nc, .prize
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	and $7f
	cp $0a ; bouncing off an enemy counts too
	jr z, .prize
	set_word OBJ_YVEL, -$0400 SCALED
	set_word OBJ_YACCEL, $0028 SCALED
	set_word OBJ_TARGET_YVEL, $07ff
	set_state Dkc2_TargetPlateHit
	xor a
	jr .end_level

.prize:
	set_word OBJ_YVEL, -$0500 SCALED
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
	rst_farcall Dkc2_MarkLevelCleared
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

; The prize: hit after 75 GBA pixels, falls, and is handed over on the ground.
Dkc2_PrizeWaits::
	field RANGE_PLUS ; frames since the hit
	inc [hl]
	ld a, [hl]
	cp 15 ; 75 pixels at $500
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
	obj_word OBJ_YACCEL, $0028 SCALED
	obj_word OBJ_TARGET_YVEL, $0500 SCALED
	obj_byte D2_TIMER, 0
	obj_end

Dkc2_PrizeFalls::
	call UpdateVelocity
	call ApplyVelocity
	field D2_TIMER
	inc [hl]
	ld a, [hl]
	cp 32 ; 79 GBA pixels at $28 per frame per frame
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
	call Dkc2_GiveLetterG
	jp DeleteObject

.coin:
	call Dkc2_GiveBananaCoin
	jp DeleteObject

.balloon:
	ld a, $1a
	ld [wSFXQueue + 1], a
	ld hl, wHUDFlags
	set 0, [hl]
	rst_farcall GiveExtraLife
	jp DeleteObject

.bunch:
	call Dkc2_GiveBunch
	jp DeleteObject

Dkc2_GiveLetterG:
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
	ret

Dkc2_GiveBananaCoin:
	ld hl, wBananaCoins
	ld a, [hl]
	cp 99
	jr nc, .coin_done
	inc [hl]
.coin_done:
	ld a, ITEM_BANANA_COIN
	call Dkc2_ShowCoins
	ld a, OBJGFX_SFX_COIN
	ld [wSFXQueue + 1], a
	ret

Dkc2_GiveBunch:
	ld a, [wBananasPending]
	add a, 10
	ld [wBananasPending], a
	ld a, OBJGFX_SFX_BUNCH
	ld [wSFXQueue + 1], a
	ret

; A rival of the race is beaten (object bc), when the Kongs were in place e.
; GBA: SkullCartB_GivePrize
Dkc2_GiveRacePrize::
	ld a, e
	cp 8
	jr nc, .banana
	cp 5
	jr nc, Dkc2_GiveBunch
	cp 4
	jr z, Dkc2_GiveBananaCoin
	cp 3
	jr z, Dkc2_GiveLetterG
	cp 2
	ret nz
	; the DK coin of this level, once
	set_byte ENTRANCE_FLAG, FLAG_DK_COIN
	call Dkc2_IsFlagSet
	ret nz
	set_byte D2_A, ITEM_DK_COIN
	jp Dkc2_TouchItem.count_item

.banana:
	ld hl, wBananasPending
	inc [hl]
	ld a, $0a
	ld [wSFXQueue + 1], a
	ret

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
; Dkc2_RoomEntrances, made by the converter: db room, entry / dw entrance of
; that room, entrance where the player comes back to (dkc2/levels_data.asm).

Dkc2_RoomEntrances:
	INCLUDE "build/gen/objects/ways.inc"
	db $00

; db bonus room, SPLASH_*
Dkc2_RoomSplashes:
	INCLUDE "build/gen/objects/splashes.inc"
	db $00

DEF ROOMBARREL_REACH EQU 22

Dkc2_TouchBonusBarrel:: ; also the warp barrel
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	; not farther to the side than on the GBA. A Squitter who comes back beside
	; the barrel would be in it again: Web Woods
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	ld e, a
	inc l
	ld a, [wPlayer + OBJ_X + 1]
	sbc [hl]
	jr nc, .right
	xor a
	sub e
	ld e, a
.right:
	ld a, e
	cp ROOMBARREL_REACH + 1
	ret nc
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
	; the picture before a bonus room
	ld hl, Dkc2_RoomSplashes
.next_splash:
	ld a, [hli]
	or a
	jr z, .no_splash
	cp d
	ld a, [hli]
	jr nz, .next_splash
	ld [wBonusSeconds], a
.no_splash:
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

; Who comes back from a bonus or warp room is in a barrel that breaks (the first game's third way in). A few barrels do not
; drop him but shoot him to where there is ground: an object without a picture waits for that moment. And at some places he
; is an animal. GBA: ReturnBarrel, Diddy_StateInBonusBarrel, PlayerKongs_Spawn.
DEF LAUNCH_DATA EQU D2_A ; (word) behind his place in Dkc2_Launches

Dkc2_SpawnLaunch::
	ld hl, Dkc2_Launches
.next:
	ld de, wPlayer + OBJ_X
	ld a, [hli]
	ld b, [hl]
	inc hl
	ld c, a
	or b
	ret z
	ld a, [de]
	cp c
	jr nz, .skip
	inc e
	ld a, [de]
	cp b
	jr nz, .skip
	ld de, wPlayer + OBJ_Y
	ld a, [de]
	cp [hl]
	jr z, .found
.skip:
	ld de, 9
	add hl, de
	jr .next

.found:
	inc hl
	ld a, [hli]
	inc e
	ld b, a
	ld a, [de]
	cp b
	ret nz
	ld a, [hli]
	or a
	jr z, .no_animal
	or 1 << KONGS_FORM_BIT
	ld b, a
	ld a, [wKongs]
	and $03
	or b
	ld [wKongs], a
.no_animal:
	ld de, 5
	add hl, de
	ld a, [hld]
	or a
	ret z ; he just falls
	ld de, -4
	add hl, de
	push hl
	call AllocObject
	pop de
	ret c
	push de
	ld hl, .init
	call ApplyObjInit
	pop de
	field LAUNCH_DATA
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

.init:
	obj_byte OBJ_FLAGS, $01
	obj_handler Dkc2_Launch
	obj_end

Dkc2_Launch::
	ld a, [wPlayer + OBJ_COLLISION] ; set when he is out
	rrca
	jp nc, NextObject
	field LAUNCH_DATA
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, wPlayer + OBJ_XVEL
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hli]
	ld [de], a
	ld de, wPlayer + OBJ_YVEL
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hli]
	ld [de], a
	ld a, [hli]
	ld [wPlayer + PLAYER_COAST_TIMER], a
	ld a, [hl]
	ld [wPlayer + PLAYER_LOCK_TIMER], a
	ld a, [wPlayer + PLAYER_ANIMAL]
	cp ANIMAL_SQUAWKS
	jr z, .sound ; flies on by himself
	cp $28 ; Enguarde swims on
	jr z, .sound
	; the rest as in BarrelCannon_Fire
	xor a
	ld hl, wPlayer + OBJ_TARGET_XVEL
	ld [hli], a
	ld [hl], a
	ld hl, wPlayer + OBJ_TARGET_YVEL
	ld [hl], LOW($07ff)
	inc l
	ld [hl], HIGH($07ff)
	ld hl, wPlayer + OBJ_YACCEL
	ld [hl], $50
	inc l
	ld [hl], a
	ld hl, wPlayer + OBJ_XACCEL
	ld [hl], $02
	inc l
	ld [hl], a
	ld [wPlayer + OBJ_CONTACT], a
	ld [wPlayer + PLAYER_HOLD_KIND], a
	ld hl, wPlayer + OBJ_HANDLER
	ld [hl], LOW(Player_Launched)
	inc l
	ld [hl], HIGH(Player_Launched)
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	jr nz, .sound ; an animal does not roll up
	rst_farcall Player_ResetAnim
.sound:
	ld a, $16
	ld [wSFXQueue + 3], a
	call DeleteObject
	jp NextObject

Dkc2_Launches: ; dw X, Y; db animal; dw speeds along X, Y; db frames without weight, frames that he cannot be steered; 0 = the end
INCLUDE "build/gen/objects/launches.inc"

; A wall: a thrown or carried object breaks it, or an animal friend.
; GBA: BreakableWall_StateSolid28, _HandleMessage.
Dkc2_TouchWall::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	jr nz, .object
	; only to Rambi's supercharge and Enguarde's dash. GBA: PlayerKong_ReadContacts, group $18
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	ret z
	ld a, [wRambiCharge]
	rlca
	ret nc
	jr .break

.object:
	ld a, [hld]
	ld e, [hl]
	ld d, a
	ldh a, [hContactMask]
	cp WALL_CONTACT
	jr z, .kannonball
	; Squitter's web and Squawks's egg do nothing to it. GBA: SquitterWeb_HandleContacts
	ld hl, wObjects + OBJ_KIND
	add hl, de
	ld a, [hl]
	cp KIND_THROWABLE
	jr nz, .use_up
	ld hl, wObjects + D2_THROW
	add hl, de
	ld a, [hl]
	cp THROW_WEB
	ret z
.use_up:
	rst_farcall Dkc2_UseUpObject
	jr .break

	; it bounces off as from the ground's walls. GBA: KannonBall_HandleContacts
.kannonball:
	ld hl, wObjects + OBJ_CONTACT
	add hl, de
	set 1, [hl]
.break:
	ld a, $2b
	ld [wSFXQueue + 1], a
	rst_farcall SpawnBarrelDebris
	set_word D2_TOUCH, Dkc2_TouchOpenWay
	ret

; A way that is open: for a Kong on the ground or an animal.
; GBA: RoomWarp28, and a wall once it is broken; PlayerKong_ReadContacts, $19, $1a.
Dkc2_TouchWayAbove::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	jp Dkc2_GoToRoom

Dkc2_TouchOpenWay::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	jp nz, Dkc2_GoToRoom
	; Glimmer's Galleon: the GBA's code asks for ground here too, but both ways
	; are 45 pixels above it. A guess: the swimming Kong gets in at the crates
	ld a, [wLevelKind]
	and $0f
	cp $07
	jp z, Dkc2_GoToRoom
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ret nc
	jp Dkc2_GoToRoom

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
; Is the thrown partner bc at a barrel that takes a Kong? [hTempY] = 1: yes, the
; leader flies after him and gets in. GBA: Partner_HandleContacts, throwTarget.

DEF BARREL_REACH_X     EQU 20 ; pixels from the barrel's middle to the partner's
DEF BARREL_REACH_ABOVE EQU 14 ; his feet above the middle
DEF BARREL_REACH_BELOW EQU 36

Dkc2_PartnerAtBarrel::
	ld de, OBJ_SIZE
.next:
	ld hl, wObjects + OBJ_FLAGS
	add hl, de
	bit 0, [hl]
	jr z, .skip
	ld hl, wObjects + OBJ_COLLISION
	add hl, de
	ld a, [hl]
	or a
	jr z, .skip
	call .takes_kong
	jr nz, .skip
	ld hl, wObjects + OBJ_X
	call .distance
	ld a, h
	or a
	jr nz, .skip
	ld a, l
	cp BARREL_REACH_X * 2
	jr nc, .skip
	ld hl, wObjects + OBJ_Y
	call .distance_y
	ld a, h
	or a
	jr nz, .skip
	ld a, l
	cp BARREL_REACH_ABOVE + BARREL_REACH_BELOW
	jr c, .in_barrel
.skip:
	ld hl, OBJ_SIZE
	add hl, de
	ld d, h
	ld e, l
	ld a, d
	cp HIGH(OBJ_SIZE * 32)
	jr c, .next
	xor a
.done:
	ldh [hTempY], a
	ret

.in_barrel:
	; into its middle, so that the leader touches it when he comes
	ld hl, wObjects + OBJ_X
	xor a
	call .move_there
	ld hl, wObjects + OBJ_Y
	ld a, 8
	call .move_there
	ld a, 1
	jr .done

; [hl + bc] = [hl + de] + a
.move_there:
	push hl
	add hl, de
	add a, [hl]
	ldh [hTempY], a
	inc hl
	ld a, 0
	adc a, [hl]
	pop hl
	add hl, bc
	inc hl
	ld [hld], a
	ldh a, [hTempY]
	ld [hl], a
	ret

; hl = [hl + bc] - [hl + de] + reach
.distance:
	call .subtract
	ld a, BARREL_REACH_X
	jr .add

.distance_y:
	call .subtract
	ld a, BARREL_REACH_ABOVE
.add:
	add a, l
	ld l, a
	ret nc
	inc h
	ret

.subtract:
	push hl
	add hl, de
	ld a, [hli]
	ldh [hTempY], a
	ld a, [hl]
	ldh [hTempY + 1], a
	pop hl
	add hl, bc
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ldh a, [hTempY]
	push de
	ld e, a
	ldh a, [hTempY + 1]
	ld d, a
	ld a, l
	sub e
	ld l, a
	ld a, h
	sbc a, d
	ld h, a
	pop de
	ret

; zero flag = object de is a barrel the leader may get into
.takes_kong:
	ld hl, wObjects + OBJ_TOUCH_HANDLER
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, l
	cp LOW(BarrelCannon_Touch)
	jr nz, .no_cannon
	ld a, h
	cp HIGH(BarrelCannon_Touch)
	ret z
.no_cannon:
	ld a, l
	cp LOW(Dkc2_Touch)
	ret nz
	ld a, h
	cp HIGH(Dkc2_Touch)
	ret nz
	ld hl, wObjects + D2_TOUCH
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	cp LOW(Dkc2_TouchBonusBarrel)
	jr nz, .no_bonus
	ld a, h
	cp HIGH(Dkc2_TouchBonusBarrel)
	ret z
.no_bonus:
	ld a, l
	cp LOW(Dkc2_TouchKongCannon)
	jr nz, .no_kong_cannon
	ld a, h
	cp HIGH(Dkc2_TouchKongCannon)
	jr nz, .no_kong_cannon
	; loaded?
	ld hl, wObjects + D2_TIMER
	add hl, de
	ld a, [hl]
	dec a
	ret
.no_kong_cannon:
	ld a, l
	cp LOW(Dkc2_TouchKongBarrel)
	ret nz
	ld a, h
	cp HIGH(Dkc2_TouchKongBarrel)
	ret nz
	; his own? (Dkc2_TouchKongBarrel)
	ld hl, wObjects + KONGBARREL_DIXIE
	add hl, de
	ld a, [wKongs]
	xor [hl]
	and $01
	ret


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


; From Rope_Released in bank $0A, ten frames after the player let go: what the
; rope does next.
Dkc2_RopeReady::
	field OBJ_KIND
	ld a, [hl]
	cp KIND_ROPES
	jr z, .ropes
	cp KIND_BOSSHOOK
	jr z, .boss_hook
	cp KIND_GHOSTROPE
	jr z, .ghost_rope
	cp KIND_HOOK
	jr z, .hook
	cp KIND_HONEY
	jr z, .honey
	set_state Rope
	ret

.hook:
	set_state Dkc2_Hook
	ret

.honey:
	set_state W4_Honey
	ret

.ghost_rope:
	set_state W5_GhostRope
	ret

.boss_hook:
	set_state Dkc2_KleeverHook
	ret

.ropes:
	set_state Dkc2_Ropes
	ret

; As the first game's Rope, but the GBA's hooks catch a Kong whose feet are up to 54 pixels under them (his box is 30
; high, theirs is 8 to 24 below their place) and pull him up. Windy Well has hooks over the top of an updraught, which
; can only be reached that way. One who jumps up from the hook to a rope over it must not be caught again.
DEF HOOK_REACH EQU 54 SCALED
DEF HOOK_NEAR  EQU 8 SCALED
Dkc2_Hook::
	ldh a, [hObjectRunMask]
	and $02
	jp nz, NextObject
	ld a, [wPlayer + OBJ_COLLISION]
	and $01
	jr z, .free
	ld a, [wPlayer + PLAYER_ANIMAL]
	ld hl, wPlayer + PLAYER_HOLD_KIND
	or [hl]
	jr nz, .free
	; at most 8 pixels to the side
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	ld e, a
	inc l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	ld d, a
	ld hl, 8
	add hl, de
	ld a, h
	or a
	jr nz, .free
	ld a, l
	cp 17
	jr nc, .free
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	ld e, a
	inc l
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, [hl]
	jr nz, .free
	ld a, e
	cp HOOK_NEAR
	jr c, .free
	cp HOOK_REACH + 1
	jr nc, .free
	field ROPE_BOTTOM
	ld a, [hl]
	cp e
	jr nc, .hold
	field OBJ_Y
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, 27 SCALED
	add hl, de
	ld a, l
	ld [wPlayer + OBJ_Y], a
	ld a, h
	ld [wPlayer + OBJ_Y + 1], a
.hold:
	set_state Rope_Held
	rst_farcall Player_GrabRope
	jp NextObject

.free:
	call DespawnIfOutOfRange
	jp NextObject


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
	field CANNON_OPTIONS
	bit 2, [hl]
	ret z
; The seconds a barrel that turns still waits, over it. (On it they would
; flicker: the order of the sprites changes with every frame.)
DEF SECONDS_ABOVE EQU 27
	field OBJ_Y
	ld a, [hl]
	push af
	sub SECONDS_ABOVE
	ld [hli], a
	ld a, [hl]
	push af
	sbc a, 0
	ld [hl], a
	field OBJ_OAM_ATTR
	ld a, [hl]
	push af
	and $88 ; palette 0 is always the yellow one
	ld [hl], a
	field CANNON_SECONDS
	ld a, [hl]
	add a, a
	add a, LOW(.digits - 2)
	ld l, a
	adc a, HIGH(.digits - 2)
	sub l
	ld h, a
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_FRAME
	ld a, [hl]
	push af
	ld a, e
	ld [hli], a
	ld a, [hl]
	push af
	ld [hl], d
	call DrawObject
	field OBJ_FRAME + 1
	pop af
	ld [hld], a
	pop af
	ld [hl], a
	field OBJ_OAM_ATTR
	pop af
	ld [hl], a
	field OBJ_Y + 1
	pop af
	ld [hld], a
	pop af
	ld [hl], a
	ret

.digits:
	turnbarrel_digits

.frames: ; to aim and fire, then those that fire by themselves
FOR N, 17, 33
	dw Frame_BarrelCannon_SetFrame_{d:N}
ENDR
FOR N, 1, 17
	dw Frame_BarrelCannon_SetFrame_{d:N}
ENDR
