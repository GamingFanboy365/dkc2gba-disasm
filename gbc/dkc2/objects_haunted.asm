; Donkey Kong Country 2: Haunted Hall. A Kong rides through it in a skull cart
; (dkc2/objects_cart.asm); between two gates Kackle hunts him, as long as his
; clock runs: when it is at 0 he takes a Kong. Barrels with a plus give time,
; those with a minus take some. GBA: Kackle_*, HauntedHallGate_*, PlusBarrel_*,
; MinusBarrel_*.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/objects_cart.inc"

; Fields of Kackle
DEF KACKLE_YSUB EQU $32 ; where he would be if he did not bob
DEF KACKLE_Y    EQU $33 ; (word)
DEF KACKLE_TIME EQU $35 ; seconds he starts with
DEF KACKLE_CAP  EQU $36 ; (word) slot with his cap, which has another palette
DEF KACKLE_TICK EQU $38 ; frames of the second that are left
DEF KACKLE_STEP EQU $39 ; frames until the clock takes the next second of a barrel

DEF KACKLE_TAIL EQU $3a ; (word) slot with the half of him behind his back
DEF KACKLE_BACK EQU 20 ; so far right of the edge he is before some of that is drawn

DEF KACKLE_SECOND  EQU 44
DEF KACKLE_BEHIND  EQU 40 ; so far he is behind the Kong
DEF KACKLE_CAMERA  EQU $24 ; the carts have $14
DEF KACKLE_SPEED   EQU $e0 ; up and down
DEF KACKLE_FAR     EQU 40 ; no farther above or below: he stays in the picture
DEF KACKLE_AGAIN   EQU $15 ; seconds after a Kong was taken

SECTION "DKC2 Haunted Hall", ROMX, BANK[$c2]

; Level object: gets his cap and his tail.
W5_Kackle::
	field OBJ_Y
	ld a, [hli]
	ld d, [hl]
	field KACKLE_Y
	ld [hli], a
	ld [hl], d
	ld e, KACKLE_CAP
	ld hl, .cap
	call .add
	ld e, KACKLE_TAIL
	ld hl, .tail
	call .add
	set_state W5_KackleWaits
	jp NextObject

; An object with the list hl, whose slot is kept in field e
.add:
	push hl
	ld d, 0
	ld hl, wObjects
	add hl, bc
	add hl, de
	ld d, h
	ld e, l
	pop hl
	push bc
	push hl
	push de
	call AllocObject
	pop de
	pop hl
	jr c, .no_slot
	ld a, c
	ld [de], a
	inc e
	ld a, b
	ld [de], a
	call InitObject
.no_slot:
	pop bc
	ret

; without handlers: Kackle_Draw draws them
.cap:
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, OBJGFX_KACKLECAP_PAL
	obj_word OBJ_FRAME, OBJGFX_KACKLECAP_FRAME
	obj_end
.tail:
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, PAL_DKC2_BONE
	obj_word OBJ_ANIM, OBJGFX_KACKLETAIL_FLOAT
	obj_end

; He waits until the Kong has gone by. GBA: Kackle_StateWait
W5_KackleWaits::
	call Kackle_Bob
	field OBJ_X
	ld a, [hli]
	add a, KACKLE_BEHIND
	ld e, a
	ld a, [hl]
	adc a, 0
	ld d, a
	ld a, [wPlayer + OBJ_X]
	sub e
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, d
	jr c, .show
	ld a, BONUS_KACKLE
	ld [wBonusRoom], a ; Dkc2_DrawBonusCounters shows the clock
	field KACKLE_TIME
	ld a, [hl]
	ld [wBonusSeconds], a
	xor a
	ld [wKackleAdded], a
	field KACKLE_TICK
	ld [hl], KACKLE_SECOND
	set_state W5_KackleHunts
	call Kackle_Laugh
.show:
	call Kackle_Show
	jp NextObject

; GBA: Kackle_StateStopped
W5_KackleStays::
	call Kackle_Bob
	call Kackle_Show
	jp NextObject

; GBA: Kackle_StateChase
W5_KackleHunts::
	ld a, [wBonusRoom]
	cp BONUS_KACKLE
	jr z, .hunts
	; the cart has reached the gate
	set_state W5_KackleStays
	jr W5_KackleStays

.hunts:
	ld a, [wPlayer + OBJ_X]
	sub KACKLE_BEHIND
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, 0
	ld d, a
	field OBJ_X
	ld a, e
	ld [hli], a
	ld [hl], d
	call Kackle_Follow
	call Kackle_Bob
	; so that he is seen the Kong is nearer to the middle; Cart_Ride has set it anew
	; Only as long as he rides: not when he has fallen into a gap or is on his way out
	ld hl, wPlayer + OBJ_HANDLER
	ld a, [hli]
	cp LOW(Player_Cart)
	jr nz, .no_ride
	ld a, [hl]
	cp HIGH(Player_Cart)
	jr nz, .no_ride
	ld a, KACKLE_CAMERA
	ld [wCameraPlayerX], a
	call Kackle_Clock
	call z, Kackle_Takes
.no_ride:
	ld a, [wFrameCounter]
	cp $40
	call z, Kackle_Laugh
	call Kackle_Show
	; he flickers when it is nearly over
	ld a, [wBonusSeconds]
	cp 5
	jr nc, .done
	ld a, [wFrameCounter]
	bit 3, a
	jr z, .done
	xor a
	ld [wKackle], a
.done:
	jp NextObject

Kackle_Laugh:
	ld de, OBJGFX_KACKLE_LAUGH
	call W5_SetAnim
	call Kackle_GetTail
	jr z, .no_tail
	push bc
	ld b, d
	ld c, e
	ld de, OBJGFX_KACKLETAIL_LAUGH
	call W5_SetAnim
	pop bc
.no_tail:
	ld a, OBJGFX_SFX_LAUGH
	ld [wSFXQueue + OBJGFX_SFX_LAUGH_CH], a
	ret

; To the height of the Kong
Kackle_Follow:
	field KACKLE_Y
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	ld e, a
	inc hl
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, [hl]
	ld d, a ; de = how far the Kong is below him
	rlca
	jr c, .up
	ld a, d
	or a
	jr nz, .far_below ; 256 or more
	ld a, e
	or a
	ret z
	cp KACKLE_FAR
	jr nc, .far_below
	field KACKLE_YSUB
	ld a, [hl]
	add a, KACKLE_SPEED
	ld [hli], a
	ret nc
	inc [hl]
	ret nz
	inc hl
	inc [hl]
	ret

.far_below:
	ld de, -KACKLE_FAR
	jr .set

.up:
	ld a, d
	inc a
	jr nz, .far_above
	ld a, e
	cp LOW(-KACKLE_FAR)
	jr c, .far_above
	field KACKLE_YSUB
	ld a, [hl]
	sub KACKLE_SPEED
	ld [hli], a
	ret nc
	ld a, [hl]
	sub 1
	ld [hli], a
	ret nc
	dec [hl]
	ret

.far_above:
	ld de, KACKLE_FAR
.set:
	ld hl, wPlayer + OBJ_Y
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	ld d, h
	ld e, l
	field KACKLE_Y
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

; OBJ_Y = KACKLE_Y, up to 8 pixels above or below. GBA: SineOffset_Init(8, 4)
Kackle_Bob:
	ld a, [wFrameCounter]
	rrca
	rrca
	and $0f
	add a, LOW(.sine)
	ld l, a
	adc a, HIGH(.sine)
	sub l
	ld h, a
	ld a, [hl]
	ld e, a
	rlca
	sbc a, a
	ld d, a
	field KACKLE_Y
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	ld d, h
	ld e, l
	field OBJ_Y
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

.sine:
	db 0, 3, 6, 7, 8, 7, 6, 3, 0, -3, -6, -7, -8, -7, -6, -3

; The clock. Zero flag = it has run out. GBA: Kackle_UpdateTimer
Kackle_Clock:
	field KACKLE_TICK
	ld e, [hl]
	ld a, [wBonusSeconds]
	or e
	ret z
	ld a, [wKackleAdded]
	or a
	jr z, .runs
	; the seconds of a barrel, one by one
	ld d, a
	inc hl ; KACKLE_STEP
	ld a, [hl]
	or a
	jr z, .step
	dec [hl]
	or a
	ret

.step:
	ld [hl], 8
	ld a, [wBonusSeconds]
	bit 7, d
	jr nz, .less
	dec d
	add a, 1
	daa
	jr .stepped

.less:
	inc d
	or a
	jr z, .at_zero
	sub 1
	daa
.stepped:
	ld [wBonusSeconds], a
	ld a, d
	ld [wKackleAdded], a
	or a
	jr nz, .tick
	field KACKLE_TICK
	ld [hl], KACKLE_SECOND
.tick:
	dkc2_sfx TICK
	or 1
	ret

.at_zero:
	ld [wKackleAdded], a
	field KACKLE_TICK
	ld [hl], 1
	or 1
	ret

.runs:
	field KACKLE_TICK
	ld a, [hl]
	or a
	jr z, .next_second
	dec [hl]
	ret nz
	ld a, [wBonusSeconds]
	or a
	call z, Kackle_Laugh
	or 1
	ret

.next_second:
	ld [hl], KACKLE_SECOND
	ld a, [wBonusSeconds]
	sub 1
	daa
	ld [wBonusSeconds], a
	jr .tick

; Time is up.
Kackle_Takes:
	ld a, [wPlayer + PLAYER_BLINK_TIMER]
	or a
	ret nz
	push bc
	rst_farcall HurtPlayer
	pop bc
	ld a, KACKLE_AGAIN
	ld [wBonusSeconds], a
	xor a
	ld [wKackleAdded], a
	field KACKLE_TICK
	ld [hl], KACKLE_SECOND
	ret

; de = the slot with his tail, zero flag = he has none
Kackle_GetTail:
	field KACKLE_TAIL
	ld a, [hli]
	ld e, a
	ld d, [hl]
	or d
	ret

; Animates him; Kackle_Draw draws him later. His cap and tail go when he goes.
Kackle_Show:
	call AnimateObject
	call Kackle_GetTail
	jr z, .no_tail
	push bc
	ld b, d
	ld c, e
	call AnimateObject
	pop bc
.no_tail:
	call DespawnIfOutOfRange
	field OBJ_FLAGS
	bit 0, [hl]
	jr z, .gone
	ld a, b
	or c
	ld [wKackle], a
	ret

.gone:
	call Kackle_GetTail
	call nz, .delete
	field KACKLE_CAP
	ld a, [hli]
	ld e, a
	ld d, [hl]
	or d
	ret z
.delete:
	push bc
	ld b, d
	ld c, e
	call DeleteObject
	pop bc
	ret

; From Dkc2_TrimSprites, when all others have been drawn. A frame has room for 96
; tiles and 40 sprites; he has 33 of these, the cart with a Kong 20, a gate 12. So
; he is the last one who gets some: first his cap, then his front, except in every
; other frame while he waits, and his tail only when it can be seen.
Kackle_Draw::
	ldh a, [hSpriteLayerFill + 2]
	push af
	ld a, [wKackle]
	ld c, a
	and $07
	ld b, a
	ld a, c
	and $c0
	ld c, a
	xor a
	ld [wKackle], a
	rst_farcall SaveObjectPosition
	call .cap
	ld a, [wBonusRoom]
	or a
	jr nz, .front_first ; behind the Kong his tail is at the edge
	ldh a, [hSpriteBufferPhase]
	rrca
	jr c, .tail_first
.front_first:
	call DrawObject
	call .tail
	jr .trim

.tail_first:
	call .tail
	call DrawObject
.trim:
	pop af
	ld d, a ; so much is the others'
	ld hl, hSpriteLayerFill
	ld a, [hli]
	add a, [hl]
	inc l
	ld e, a
	ld a, 160
	sub e
	jr c, .full
	sub 2 * 4 ; the clock
	jr c, .full
	cp d
	jr nc, .got_room
.full:
	ld a, d
.got_room:
	cp [hl]
	ret nc
	ld [hl], a
	ret

.cap:
	field KACKLE_CAP
	ld a, [hli]
	ld e, a
	ld d, [hl]
	or d
	ret z
.draw_there: ; de, at his place
	push bc
	ld b, d
	ld c, e
	rst_farcall MoveObjectToSavedPosition
	call DrawObject
	pop bc
	ret

.tail:
	field OBJ_X
	ldh a, [hCameraX]
	add a, KACKLE_BACK
	ld e, a
	ldh a, [hCameraX + 1]
	adc a, 0
	ld d, a
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	ret c ; left of the screen
	call Kackle_GetTail
	ret z
	jr .draw_there

; ---------------------------------------------------------------------------
; A gate across the rails: its halves swing when a cart comes, which goes through
; slowly and leaves fast. The front half does that; the other is only seen.
; GBA: HauntedHallGate_*, SkullCart_FollowTrack

DEF GATE_IN   EQU $32 ; not 0: a cart is in it
DEF GATE_BACK EQU $33 ; 1: the back half
DEF GATE_CART EQU $34 ; (word) which
DEF GATE_KEPT EQU $36 ; its CART2_MAX, CART2_CRUISE
DEF GATE_HOW  EQU $3a ; and CART2_HOW

DEF GATE_WIDTH EQU 22
DEF GATE_SPEED EQU $0100
DEF GATE_LEFT  EQU $0400

W5_Gate::
	call Gate_HasCart
	jr c, .cart
	field GATE_IN
	ld a, [hl]
	or a
	jr z, .done
	ld [hl], 0
	inc hl
	ld a, [hl] ; GATE_BACK
	or a
	jr nz, .done
	; the cart is as it was
	call Gate_GetCart
	field GATE_KEPT
	REPT 4
	ld a, [hli]
	ld [de], a
	inc e
	ENDR
	ld a, LOW(GATE_LEFT) ; CART2_SPEED
	ld [de], a
	inc e
	ld a, HIGH(GATE_LEFT)
	ld [de], a
	inc e
	ld a, [hl]
	ld [de], a ; CART2_HOW
	jr .done

.cart:
	field GATE_IN
	ld a, [hl]
	or a
	jr nz, .done
	inc [hl]
	inc hl
	ld a, [hl] ; GATE_BACK
	ld de, OBJGFX_GATE_BACK
	or a
	jr nz, .swing
	ld hl, wPlayer + PLAYER_HELD_OBJECT
	ld a, [hli]
	ld d, [hl]
	field GATE_CART
	ld [hli], a
	ld [hl], d
	call Gate_GetCart
	field GATE_KEPT
	REPT 2 ; CART2_MAX, CART2_CRUISE
	ld a, [de]
	ld [hli], a
	ld a, LOW(GATE_SPEED)
	ld [de], a
	inc e
	ld a, [de]
	ld [hli], a
	ld a, HIGH(GATE_SPEED)
	ld [de], a
	inc e
	ENDR
	ld a, LOW(GATE_SPEED) ; CART2_SPEED
	ld [de], a
	inc e
	ld a, HIGH(GATE_SPEED)
	ld [de], a
	inc e
	ld a, [de]
	ld [hl], a
	set CART2_PUSHED_BIT, a ; no jumps in it
	ld [de], a
	xor a
	ld [wBonusRoom], a ; Kackle stays behind
	ld a, $36
	ld [wSFXQueue + 1], a
	ld de, OBJGFX_GATE_FRONT
.swing:
	call W5_SetAnim
.done:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; de = CART2_MAX of the cart in GATE_CART
Gate_GetCart:
	field GATE_CART
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, wObjects + CART2_MAX
	add hl, de
	ld d, h
	ld e, l
	ret

; Carry = there is a Kong in his cart in the gate
Gate_HasCart:
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp $04
	jr nz, .no
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	ld e, a
	inc hl
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	ld d, a
	ld hl, GATE_WIDTH
	add hl, de
	ld a, h
	or a
	jr nz, .no
	ld a, l
	cp GATE_WIDTH * 2 + 1
	ret

.no:
	or a
	ret

; ---------------------------------------------------------------------------
; Dkc2_Touch: a barrel with D2_A seconds, which may be below 0.
W5_TouchClockBarrel::
	ldh a, [hContactObject]
	ld hl, hContactObject + 1
	or [hl]
	ret nz
	field D2_A
	ld a, [wKackleAdded]
	add a, [hl]
	ld [wKackleAdded], a
Haunted_Smash:
	rst_farcall SpawnBarrelDebris
	ld a, OBJGFX_SFX_BURST
	ld [wSFXQueue + OBJGFX_SFX_BURST_CH], a
	call MarkObjectSpawnDone
	jp DeleteObject
