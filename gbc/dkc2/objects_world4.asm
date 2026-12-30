; Donkey Kong Country 2: enemies of World 4, Krazy Kremland, in the bank of the
; skull carts (dkc2/objects_cart.asm), which has the helpers W4_*
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/kongs_consts.inc"
INCLUDE "dkc2/objects_cart.inc"
INCLUDE "dkc2/levels.inc"

SECTION "DKC2 level objects of World 4", ROMX, BANK[$c1]
INCLUDE "build/gen/objects/lists_4.inc"

SECTION "DKC2 World 4 objects", ROMX, BANK[DKC2_CART_BANK]

; Spiny, class 110: stands for D2_A frames (Castle Crush), then walks.
; GBA: Spiny_StateWait
W4_SpinyWaits::
	call AnimateObject
	field D2_A
	ld a, [hl]
	sub 1
	ld [hli], a
	ld a, [hl]
	sbc a, 0
	ld [hl], a
	jr nc, .waits
	set_state Dkc2_Walker
.waits:
	call DespawnIfOutOfRange
	jp NextObject

; ---------------------------------------------------------------------------
; Cat O' 9 Tails: sits and looks round; when a Kong is near it whirls after
; him, takes hold of one who is in the air, and throws him up. Then it is
; dizzy, and can be jumped on as while it sits. GBA: CatO9Tails_*
;
; D2_A = what it does, CAT_*; D2_B (word) = frames of the whirl

DEF CAT_SITS  EQU 0
DEF CAT_UP    EQU 1 ; begins to whirl
DEF CAT_CHASE EQU 2
DEF CAT_HOLDS EQU 3
DEF CAT_DIZZY EQU 4

DEF CAT_WHIRLS EQU 360 ; frames
DEF CAT_HELD   EQU 120
DEF CAT_SPEED  EQU $0280

; carry = the Kong is less than 80 pixels away, up to 60 above or 20 below it.
; CatO9Tails_IsPlayerNear
W4_CatSeesKong:
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	ld e, a
	inc l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	ld d, a
	ld hl, 79
	add hl, de
	ld a, h
	or a
	ret nz
	ld a, l
	cp 159
	ret nc
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	ld e, a
	inc l
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, [hl]
	ld d, a
	ld hl, 59
	add hl, de
	ld a, h
	or a
	ret nz
	ld a, l
	cp 59 + 20
	ret

; it moves and falls
W4_CatMove:
	call UpdateVelocity
	call ApplyVelocity
	rst_farcall CollideWithTerrain
	ret

W4_CatDraw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

W4_Cat::
	call W4_CatMove
	call W4_CatSeesKong
	jr c, .whirl
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	jr nz, W4_CatDraw ; looks round
	call Random
	cp 256 / 60
	jr nc, W4_CatDraw
	set_byte OBJ_ANIM_FLAGS, $80
	ld de, OBJGFX_CAT_LOOK
	call W4_SetAnim
	set_state W4_CatLooks
	jr W4_CatDraw

.whirl:
	ld de, OBJGFX_CAT_SPINUP
	ld a, CAT_UP
	; fallthrough

; starts to whirl with the script de; a = CAT_UP or CAT_SITS, for one who
; whirls where it is
W4_CatStarts:
	field D2_A
	ld [hl], a
	set_byte OBJ_ANIM_FLAGS, $80
	call W4_SetAnim
	set_state W4_CatSpinsUp
	jp W4_CatDraw

W4_CatLooks::
	call W4_CatMove
	call W4_CatSeesKong
	jr c, W4_Cat.whirl
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	jp nz, W4_CatDraw
	; one time out of three it whirls on the spot
	set_state W4_Cat
	call Random
	cp 256 / 3
	jp nc, W4_CatDraw
	ld de, OBJGFX_CAT_SPINUPSLOWLY
	xor a
	jr W4_CatStarts

W4_CatSpinsUp::
	call W4_CatMove
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	jp nz, W4_CatDraw
	set_word D2_B, 0
	field D2_A
	ld a, [hl]
	or a
	ld de, OBJGFX_CAT_SPIN
	jr nz, .chase
	call W4_SetAnim
	set_state W4_CatWhirls
	jp W4_CatDraw

.chase:
	ld [hl], CAT_CHASE
	call W4_SetAnim
	set_state W4_CatChases
	jp W4_CatDraw

; Counts its frames and sets how fast the pictures change. Carry = it is over.
; CatO9Tails_GetSpinSpeed
W4_CatCount:
	field D2_B
	inc [hl]
	ld a, [hli]
	jr nz, .got_time
	inc [hl]
.got_time:
	ld d, [hl]
	ld e, a ; de = time
	ld a, d
	or a
	jr z, .first
	ld a, LOW(CAT_WHIRLS)
	sub e ; frames left: 104 and less
	jr c, .over
	jr z, .over
	ld e, a
.first:
	ld a, e
	add a, 32
	jr nc, .limit
	ld a, $ff
.limit:
	ld e, 1
	cp 100
	jr nc, .got_speed
	inc e
	cp 72
	jr nc, .got_speed
	inc e
	cp 48
	jr nc, .got_speed
	ld e, 5
.got_speed:
	field OBJ_ANIM_SPEED
	ld [hl], e
	or a
	ret

.over:
	scf
	ret

W4_CatWhirls::
	call W4_CatMove
	call W4_CatCount
	jr c, W4_CatGetsDizzy
	call W4_CatSeesKong
	jp nc, W4_CatDraw
	field D2_A
	ld [hl], CAT_CHASE
	set_word D2_B, 0
	set_state W4_CatChases
	jp W4_CatDraw

W4_CatGetsDizzy:
	ld de, 0
	call W4_SetXVel
	field D2_A
	ld [hl], CAT_DIZZY
	set_byte OBJ_COLLISION, $04
	set_byte D2_TIMER, 7 * 4 + 120
	ld de, OBJGFX_CAT_SLOW
	call W4_SetAnim
	set_state W4_CatDizzy
	jp W4_CatDraw

W4_CatDizzy::
	call W4_CatMove
	call W4_Timer
	jp nz, W4_CatDraw
	field D2_A
	ld [hl], CAT_SITS
	set_state W4_Cat
	jp W4_CatDraw

W4_CatChases::
	; towards him
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	inc l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	rlca
	ld de, CAT_SPEED
	jr nc, .got_speed
	ld de, -CAT_SPEED
.got_speed:
	call W4_SetTargetXVel
	call W4_CatMove
	call W4_CatCount
	jr c, W4_CatGetsDizzy
	jp W4_CatDraw

; Dkc2_Touch
W4_TouchCat::
	field D2_A
	ld a, [hl]
	cp CAT_UP
	jr z, .begins
	cp CAT_CHASE
	jr z, .whirls
	cp CAT_HOLDS
	ret z
.soft:
	rst_farcall Dkc2_TouchSoftEnemy
	ret

.begins: ; one can still jump on it, but not roll into it
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .soft
.spiky:
	rst_farcall Dkc2_TouchSpikyEnemy
	ret

.whirls:
	ldh a, [hContactObject]
	ld hl, hContactObject + 1
	or [hl]
	jr nz, .spiky ; a barrel defeats it all the same
	ld a, [wPlayer + PLAYER_ANIMAL]
	ld hl, wPlayer + PLAYER_HOLD_KIND
	or [hl]
	ld hl, wPlayer + PLAYER_BLINK_TIMER ; not 0 while he is invincible, either (wInvincible itself outlives the room)
	or [hl]
	jr nz, .spiky
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr c, .spiky ; on the ground he is hurt
	; it takes hold of him
	field D2_A
	ld [hl], CAT_HOLDS
	set_byte OBJ_COLLISION, $00
	set_byte D2_TIMER, CAT_HELD
	set_byte OBJ_ANIM_SPEED, 1
	set_state W4_CatHoldsKong
	xor a
	ld [wPlayer + OBJ_COLLISION], a
	ld hl, wPlayer + OBJ_BANK
	ld a, BANK(Player_Held)
	ld [hli], a
	ld a, LOW(Player_Held)
	ld [hli], a
	ld [hl], HIGH(Player_Held)
	ret

W4_CatHoldsKong::
	ld de, 0
	call W4_SetTargetXVel
	call W4_CatMove
	call AnimateObject
	; he goes round with the tails: gCatO9TailsHoldX, gCatO9TailsHoldY
	field D2_TIMER
	ld a, [hl]
	rrca
	and $07
	add a, a
	add a, LOW(.places)
	ld e, a
	adc a, HIGH(.places)
	sub e
	ld d, a
	field OBJ_X
	push hl
	ld a, [de]
	inc de
	push de
	ld de, wPlayer + OBJ_X
	call .place
	pop de
	pop hl
	ld a, OBJ_Y - OBJ_X
	add a, l
	ld l, a
	ld a, [de]
	ld de, wPlayer + OBJ_Y
	call .place
	field D2_TIMER
	ld a, [hl]
	and $08
	add a, a
	add a, a
	ld e, a
	ld hl, wPlayer + OBJ_OAM_ATTR
	ld a, [hl]
	and ~$20
	or e
	ld [hl], a
	call W4_Timer
	jr nz, .draw
	; and up he goes. GBA: Diddy_StateKnockUp, a jump to one side or the other
	push bc
	ld bc, 0
	rst_farcall Player_Jump
	pop bc
	ld a, $01
	ld [wPlayer + OBJ_COLLISION], a
	call Random
	and $07 ; -$300 to $2ff
	cp 6
	jr c, .got_side
	sub 5
.got_side:
	sub 3
	ld [wPlayer + OBJ_XVEL + 1], a
	call Random
	ld [wPlayer + OBJ_XVEL], a
	; it whirls on and stops; it cannot take him again
	jp W4_CatGetsDizzy

.draw:
	call DespawnIfOutOfRange
	jp NextObject

.place: ; [de] (word) = [hl] (word) + a
	push bc
	ld c, a
	rlca
	sbc a, a
	ld b, a
	ld a, [hli]
	add a, c
	ld [de], a
	inc e
	ld a, [hl]
	adc a, b
	ld [de], a
	pop bc
	ret

.places:
	db 13, 1, 2, 2, -8, 2, -15, 1, -13, -1, -3, -3, 12, -3, 15, 1

; ---------------------------------------------------------------------------
; Life in the honeycombs: a face that now and then looks out of its cell, and a
; larva. Both only for the eye. GBA: DecorHoneyGrub_State*, DecorHoneyDrip_StateAnimate
W4_HoneyFace::
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	jr nz, W4_HoneyLarva
	call Random
	ld e, a
	field D2_A ; 1: it is out
	ld a, [hl]
	or a
	ld a, e
	jr nz, .out
	cp 256 / 100
	jr c, .emerge
	cp 256 / 100 + 256 / 40
	jr nc, W4_HoneyLarva
	ld de, OBJGFX_HONEYFACE_PEEK
	jr .show

.emerge:
	ld [hl], 1
	ld de, OBJGFX_HONEYFACE_EMERGE
	jr .show

.out:
	cp 256 / 50
	jr nc, W4_HoneyLarva
	ld [hl], 0
	ld de, OBJGFX_HONEYFACE_RETREAT
.show:
	set_byte OBJ_ANIM_FLAGS, $80
	call W4_SetAnim
	; fallthrough

W4_HoneyLarva::
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; ---------------------------------------------------------------------------
; Honey. A Kong who jumps against a wall with it sticks there until he jumps
; away from the wall; one who stands in it cannot walk, only jump. Animals do not
; mind it. One object plays all of a room, as with the ropes.
; GBA: zones of type 21; PlayerKong_UpdateDiddyOnFoot, KongData.stopOnLanding.
; The list: db number of entries, then of each
;   dw left, right, top, bottom    where his feet are when it holds him
;   db key for the jump off the wall, 0 = a floor

; At the start of a level or room
W4_SpawnHoney::
	ld a, [sLevelObjState + $fb]
	cp DKC2_ROPES_STATE
	ret nz
	push bc
	call AllocObject
	jr c, .none
	ld hl, .init
	call ApplyObjInit
	field HONEY_LIST
	ld a, [sLevelObjInit + $fb]
	ld [hli], a
	ld a, [sLevelObjInit + $1fb]
	ld [hl], a
.none:
	pop bc
	ret

.init:
	obj_byte OBJ_FLAGS, $01 ; the map shows the honey
	obj_handler W4_Honey
	obj_byte OBJ_KIND, KIND_HONEY
	obj_end

W4_Honey::
	ldh a, [hObjectRunMask]
	and $02
	jp nz, NextObject
	ld a, [wPlayer + OBJ_COLLISION]
	rrca
	jr nc, .free
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	jr nz, .free
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr c, .on_ground
	rrca
	jr nc, .free
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	or a
	jr nz, .free
	call W4_FindHoney
	jr nc, .free
	or a
	jr z, .free
	field HONEY_AWAY
	ld [hl], a
	; he looks at the wall
	ld hl, wPlayer + OBJ_OAM_ATTR
	res 5, [hl]
	cp $20
	jr z, .looks
	set 5, [hl]
.looks:
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	ld [hli], a
	ld a, [wPlayer + OBJ_X + 1]
	ld [hl], a
	set_state W4_HoneyHolds
	rst_farcall Player_GrabRope
.free:
	set_byte HONEY_FEET, 0
	jp NextObject

.on_ground:
	call W4_FindHoney
	jr nc, .free
	field HONEY_FEET
	ld a, [hl]
	ld [hl], 1
	field HONEY_X
	ld de, wPlayer + OBJ_X
	or a
	jr nz, .put_back
	ld a, [de]
	ld [hli], a
	inc e
	ld a, [de]
	ld [hl], a
	jr .stop

.put_back:
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hl]
	ld [de], a
.stop:
	xor a
	ld hl, wPlayer + OBJ_XVEL
	ld [hli], a
	ld [hl], a
	jp NextObject

; until he lets go (Rope_Released)
W4_HoneyHolds::
	jp NextObject

; Is the player in honey? Carry = yes, a = the key for the jump
W4_FindHoney:
	field HONEY_LIST
	ld a, [hli]
	ld h, [hl]
	ld l, a
	push bc
	ld a, [wPlayer + OBJ_X]
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	ld d, a
	ld b, [hl]
	inc hl
.next:
	; left <= x
	ld a, e
	sub [hl]
	inc hl
	ld a, d
	sbc a, [hl]
	inc hl
	jr c, .skip_7
	; x <= right
	ld a, [hli]
	sub e
	ld a, [hli]
	sbc a, d
	jr c, .skip_5
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	inc hl
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, [hl]
	inc hl
	jr c, .skip_3
	ld a, [wPlayer + OBJ_Y]
	ld c, a
	ld a, [hli]
	sub c
	ld a, [wPlayer + OBJ_Y + 1]
	ld c, a
	ld a, [hli]
	sbc a, c
	jr c, .skip_1
	ld a, [hl]
	pop bc
	scf
	ret

.skip_7:
	inc hl
	inc hl
.skip_5:
	inc hl
	inc hl
.skip_3:
	inc hl
	inc hl
.skip_1:
	inc hl
	dec b
	jr nz, .next
	pop bc
	or a
	ret

INCLUDE "build/gen/objects/honey.inc" ; Honey_RoomNNN

; What the objects' records point to (record 253 of the rooms), with a copy of the bananas' code
SECTION "DKC2 World 4 lists bank number", ROMX[$4000], BANK[$dc]
	db $dc
SECTION "DKC2 World 4 lists", ROMX, BANK[$dc]
INCLUDE "build/gen/objects/more_4.inc"
DEF BANANAS EQUS "Dkc2_Bananas_World4"
INCLUDE "dkc2/objects_bananas.inc"
PURGE BANANAS
