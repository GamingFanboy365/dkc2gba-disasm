; What is new in World 7, the Flying Krock, and in the Lost World. K. Rool: objects_krool.asm

INCLUDE "include/common.inc"
INCLUDE "dkc2/levels.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/kongs_consts.inc"

SECTION "DKC2 level objects of World 7 and the Lost World", ROMX, BANK[$c8]
INCLUDE "build/gen/objects/lists_7.inc"
INCLUDE "build/gen/objects/lists_8.inc"

SECTION "DKC2 World 7 and Lost World objects bank number", ROMX[$4000], BANK[$c7]
BankNumber_C7::
	db $c7

SECTION "DKC2 World 7 and Lost World objects", ROMX, BANK[$c7]

DEF OBJ_LIB EQUS "W7"
INCLUDE "dkc2/objects_helpers.inc"
INCLUDE "dkc2/objects_helpers_more.inc"

; ---------------------------------------------------------------------------
; Tyres that roll through Jungle Jinx (GBA classes 161 and 162). A Kong who falls
; on one is thrown up high; from the side it pushes him along, and against a wall it
; squeezes him; one that falls on him hurts him.

DEF TIRE_RADIUS EQU 24
DEF TIRE_WIDE   EQU TIRE_RADIUS + 6   ; with half the Kong
DEF TIRE_BOUNCE EQU $0750

W7_TireSpawner::
	call DespawnIfOutOfRange
	jp c, .next
	; the Kong is past the place 42 where they fall: no more
	field TIRE_X
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, -42
	add hl, de
	ld a, [wPlayer + OBJ_X]
	sub l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, h
	rlca
	jp nc, .next
	call W7_Timer
	jp nz, .next
	field D2_B
	ld a, [hli]
	ld e, a
	ld a, [hl]
	ldh [hTempY], a
	field D2_TIMER
	ld [hl], e
	field D2_A
	ld a, [hli]
	ld d, [hl]
	ld e, a
	; not from higher than an object may be above the view
	ld hl, wDespawnRangeY
	ld a, [hli]
	ld h, [hl]
	add a, 8
	ld l, a
	jr nc, .no_carry
	inc h
.no_carry:
	ld a, e
	sub l
	ld a, d
	sbc a, h
	rlca
	jr nc, .got_y
	ld d, h
	ld e, l
.got_y:
	; the first that comes is not further away than one can live
	push de
	field TIRE_X
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld hl, wDespawnRangeX + 2
	ld a, [hli]
	ld h, [hl]
	sub 8
	ld l, a
	jr nc, .no_borrow
	dec h
.no_borrow:
	ld a, e
	sub l
	ld a, d
	sbc a, h
	jr nc, .got_x
	ld h, d
	ld l, e
.got_x:
	pop de
	ld a, [wObjectFreeCount]
	cp 6 ; something else may need one more
	jp c, .next
	push bc
	push hl
	push de
	call AllocObject
	ld hl, Init_FallingTire
	ld a, BANK(Init_FallingTire)
	call Dkc2_InitFromBank
	pop de
	field OBJ_Y
	ld a, e
	ld [hli], a
	ld [hl], d
	pop de
	field OBJ_X
	ld a, e
	ld [hli], a
	ld [hl], d
	; -(speed * 16)
	ldh a, [hTempY]
	swap a
	ld e, a
	and $0f
	ld d, a
	ld a, e
	and $f0
	ld e, a
	call W7_Negate
	field TIRE_SPEED
	ld a, e
	ld [hli], a
	ld [hl], d
	pop bc
.next:
	jp NextObject

; It falls straight down and bounces less and less.
W7_TireFalls::
	call W7_MoveTire
	field OBJ_CONTACT
	bit 0, [hl]
	jp z, W7_DrawTire
	; up with 640 less than it came down with
	field TIRE_YVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld hl, 640
	ld a, l
	sub e
	ld e, a
	ld a, h
	sbc a, d
	ld d, a
	ld a, $0e
	ld [wSFXQueue + 1], a
	field OBJ_YVEL
	bit 7, d
	jr z, .rolls
	ld a, d
	cp HIGH(-256)
	jr z, .rolls
	ld a, e
	ld [hli], a
	ld [hl], d
	jr W7_DrawTire

.rolls:
	set_state W7_Tire
	jr W7_DrawTire

W7_Tire::
	field TIRE_SPEED
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_TARGET_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	call W7_MoveTire
	call W7_TireInPit
	jp c, W7_DrawTire
	call W7_TireMeetsWall
	jp nc, W7_DrawTire
	field TIRE_STAYS
	ld a, [hl]
	or a
	field TIRE_SPEED
	ld a, [hli]
	ld d, [hl]
	ld e, a
	jr z, .hops
	call W7_Negate
	field TIRE_SPEED
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_XVEL
	xor a
	ld [hli], a
	ld [hl], a
	ld a, $16
	ld [wSFXQueue + 3], a
	jr W7_DrawTire

.hops:
	bit 7, d
	call z, W7_Negate
	field OBJ_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	; fallthrough

W7_DrawTire:
	; it turns 3/16 frame per pixel
	field OBJ_XVEL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld d, h
	ld e, l
	add hl, hl
	add hl, de
	REPT 4
	sra h
	rr l
	ENDR
	ld d, h
	ld e, l
	field TIRE_TURNED
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	bit 7, a
	jr z, .not_below
	add a, 3
.not_below:
	cp 3
	jr c, .got_frame
	sub 3
.got_frame:
	ld [hl], a
	ld de, Anim_Dkc2_RollingTire_Turn0
	or a
	jr z, .got_anim
	ld de, Anim_Dkc2_RollingTire_Turn1
	dec a
	jr z, .got_anim
	ld de, Anim_Dkc2_RollingTire_Turn2
.got_anim:
	call W7_SetAnim
	call AnimateObject
	call W7_TireMeetsKong
	call DespawnIfOutOfRange
	jp NextObject

W7_TireSinks::
	call UpdateVelocity
	call ApplyVelocity
	jr W7_DrawTire

; Carry = it falls into a pit, and the edge before it is higher than the whole tyre: from now on down out of the picture, for it
; would roll on through the earth. (Those that fall all roll to the left.)
W7_TireInPit:
	field TIRE_STAYS
	ld a, [hl]
	or a
	ret nz
	field OBJ_GROUND_Y + 1
	ld a, [hl]
	cp $3f
	ccf
	ret nc ; there is ground below it
	field TIRE_YVEL + 1
	bit 7, [hl]
	jr nz, .no
	; the ground 20 pixels further on, from 80 above it
	ld a, -20
	field OBJ_X
	call W7_AddSigned
	ld a, -80
	field OBJ_Y
	call W7_AddSigned
	call GetTerrainUnderObject
	ld a, 80
	field OBJ_Y
	call W7_AddSigned
	ld a, 20
	field OBJ_X
	call W7_AddSigned
	field OBJ_GROUND_Y
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld [hl], $3f
	field OBJ_Y
	ld a, [hli]
	sub e
	ld e, a
	ld a, [hl]
	sbc a, d
	jr nz, .no
	ld a, e
	cp TIRE_RADIUS * 2
	ccf
	ret nc
	xor a
	field OBJ_XVEL
	ld [hli], a
	ld [hl], a
	field OBJ_TARGET_XVEL
	ld [hli], a
	ld [hl], a
	set_state W7_TireSinks
	scf
	ret

.no:
	or a
	ret

W7_MoveTire:
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_YVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field TIRE_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	rst_farcall CollideWithTerrain
	ret

; Carry = there is a wall in front of it: the ground 20 pixels further on is 20 higher.
W7_TireMeetsWall:
	field OBJ_CONTACT
	bit 1, [hl]
	scf
	ret nz
	field TIRE_SPEED + 1
	bit 7, [hl]
	ld a, 20
	jr z, .got_side
	ld a, -20
.got_side:
	push af
	field OBJ_X
	call W7_AddSigned
	field OBJ_GROUND_Y
	ld a, [hli]
	ld d, [hl]
	ld e, a
	push de
	call GetTerrainUnderObject
	pop de
	field OBJ_GROUND_Y
	ld a, [hl]
	push af
	ld [hl], e
	inc l
	ld a, [hl]
	ld [hl], d
	ld d, a
	pop af
	ld e, a ; the ground there
	pop af
	push de
	cpl
	inc a
	field OBJ_X
	call W7_AddSigned
	pop de
	; Y less that ground
	field OBJ_Y
	ld a, [hli]
	sub e
	ld e, a
	ld a, [hl]
	sbc a, d
	jr nz, .no
	ld a, e
	cp 20
	ccf
	ret

.no:
	or a
	ret

; The player and the tyre
W7_TireMeetsKong:
	field TIRE_WAIT
	ld a, [hl]
	or a
	jr z, .no_wait
	dec [hl]
.no_wait:
	ld a, [wPlayer + OBJ_FLAGS]
	bit 0, a ; he is falling out of the picture
	ret z
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp $05
	ret z ; in a barrel
	ld de, wPlayer + OBJ_Y
	field OBJ_Y
	call W7_GetOffset
	ret nc
	ldh [hTempY], a ; how much lower his feet are than its lowest point
	cp TIRE_RADIUS
	jr c, .in_height
	cp -(TIRE_RADIUS * 2)
	ret c
.in_height:
	ld de, wPlayer + OBJ_X
	field OBJ_X
	call W7_GetOffset
	ret nc
	ldh [hTempX], a
	bit 7, a
	jr z, .got_way
	cpl
	inc a
.got_way:
	cp TIRE_WIDE
	ret nc
	ld e, a ; way between their middles
	ldh a, [hTempY]
	bit 7, a
	jr z, .side_or_below
	cp -(TIRE_RADIUS + 2)
	jr nc, .side
	; over its middle: round
	cp -(TIRE_RADIUS * 2 - 5)
	jr nc, .fits
	ld a, e
	cp TIRE_WIDE - 10
	ret nc
.fits:
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	ret c
	field TIRE_WAIT
	ld a, [hl]
	or a
	ret nz
	ld [hl], 10
	jp W7_HighBounce

.side_or_below:
	cp 9
	jr c, .side
	; it comes down on him
	field OBJ_YVEL + 1
	ld a, [hl]
	dec a
	rlca
	jr nc, .hurt
.side:
	; a third of it in him: he could not get out of its way
	ld a, e
	cp TIRE_WIDE - 14
	jr nc, .push
.hurt:
	rst_farcall HurtPlayer
	ret

.push:
	; out to its side
	ld a, TIRE_WIDE
	sub e
	ld e, a
	ldh a, [hTempX]
	rlca
	ld a, e
	jr nc, .got_push
	cpl
	inc a
.got_push:
	ld hl, wPlayer + OBJ_X
	call W7_AddSigned
	; and not on against it
	ldh a, [hTempX]
	ld e, a
	ld hl, wPlayer + OBJ_XVEL + 1
	ld a, [hld]
	or [hl]
	ret z
	inc l
	ld a, [hl]
	xor e
	rlca
	ret nc
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	and $7f
	cp $03
	ret z
	cp $04
	ret z
	xor a
	ld [hld], a
	ld [hl], a
	ret

; Throws the Kong up as the GBA's tyres do.
W7_HighBounce:
	push bc
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	dec a
	jr nz, .bounce
	ld bc, 0 ; with what he carries
	rst_farcall Player_Jump
	jr .up

.bounce:
	rst_farcall BouncePlayer
	xor a ; without end, so no lives for it
	ld [wPlayer + PLAYER_BOUNCES], a
.up:
	ld hl, wPlayer + OBJ_YVEL
	ld [hl], LOW(-TIRE_BOUNCE)
	inc l
	ld [hl], HIGH(-TIRE_BOUNCE)
	ld a, $0e
	ld [wSFXQueue + 1], a
	pop bc
	ret

; ---------------------------------------------------------------------------
; Barrels of Fiery Furnace that the Kong inside steers (GBA class 80,
; Dixie_StateInEightWayBarrel): they fly with the four directions for some seconds,
; and shoot him off where they point with A or when the time is over. The barrel is
; back at its place a little later. Seconds and picture as for the barrel that turns
; (dkc2/objects_items.asm, CANNON_OPTIONS bit 2).

DEF STEER_FAST    EQU 336 ; its highest speed
DEF STEER_SPEEDUP EQU 33
DEF STEER_TURN    EQU 60  ; against the way it flies
DEF STEER_BRAKE   EQU 50
DEF STEER_AWAY    EQU 50  ; frames until it is there again

W7_TouchSteerBarrel::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	rst_farcall Dkc2_EnterCannon
	field CANNON_LIMIT
	ld a, [hl]
	field CANNON_SECONDS
	ld [hl], a
	field STEER_PART
	ld a, [hl]
	field STEER_TICKS
	ld [hl], a
	call W7_GetX
	field STEER_HOME_X
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_Y
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field STEER_HOME_Y
	ld a, e
	ld [hli], a
	ld [hl], d
	ld de, 0
	call W7_SetXVel
	call W7_SetYVel
	set_state W7_SteerBarrel
	ret

W7_SteerBarrel::
	; he was hurt: out of it
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp $05
	jp nz, .left
	ldh a, [hJoyHeld]
	swap a
	and $03 ; right, left
	field OBJ_XVEL
	call W7_Steer
	ldh a, [hJoyHeld]
	rlca
	rlca
	and $03 ; up, down
	; bit 0 = down as right is
	jr z, .got_y
	cp 3
	jr z, .got_y
	xor $03
.got_y:
	field OBJ_YVEL
	call W7_Steer
	call ApplyVelocity
	call W7_SteerCeiling
	rst_farcall CollideWithTerrain
	field OBJ_CONTACT
	ld a, [hl]
	bit 1, a
	jr z, .no_wall
	push af
	xor a
	field OBJ_XVEL
	ld [hli], a
	ld [hl], a
	pop af
.no_wall:
	rrca
	jr nc, .no_ground
	field OBJ_YVEL + 1
	bit 7, [hl]
	jr nz, .no_ground
	xor a
	ld [hld], a
	ld [hl], a
.no_ground:
	rst_farcall Dkc2_SetCannonFrame
	call W7_MeetInBarrel
	jr nz, .left
	; the time
	field CANNON_LIMIT
	ld a, [hl]
	or a
	jr z, .check_button ; it has none
	field STEER_TICKS
	dec [hl]
	jr nz, .check_button
	ld [hl], 60
	field CANNON_SECONDS
	dec [hl]
	jr z, .shoot
	ld a, OBJGFX_SFX_TICK
	ld [wSFXQueue + OBJGFX_SFX_TICK_CH], a
.check_button:
	ldh a, [hJoyPressed]
	rrca
	jp nc, NextObject
.shoot:
	call W7_SteerCopy
	; its speed at 45 degrees is less on both axes
	field CANNON_AIM
	ld a, [hl]
	and $0f
	ld d, a
	ld e, 0
	field OBJ_ANIM_WORD
	bit 5, [hl]
	jr z, .got_speed
	ld hl, 0
	ld a, d
	ld de, $00b5
.add:
	add hl, de
	dec a
	jr nz, .add
	ld d, h
	ld e, l
.got_speed:
	field CANNON_LAUNCH_SPEED
	ld a, e
	ld [hli], a
	ld [hl], d
	set_byte OBJ_ANIM_WORD + 1, 1
	set_state BarrelCannon_Fire
	jp NextObject

.left:
	ld hl, wPlayer + PLAYER_STATE
	res 0, [hl]
	res 2, [hl]
	call W7_SteerHome
	jp NextObject

; The Kong in barrel bc is where it is; what he meets there hurts him. z = he is still in it.
W7_MeetInBarrel:
	rst_farcall Player_UpdateBlink ; Player_InBarrelCannon leaves it as it is
	field OBJ_X
	ld a, [hli]
	ld [wPlayer + OBJ_X], a
	ld a, [hl]
	ld [wPlayer + OBJ_X + 1], a
	field OBJ_Y
	ld a, [hli]
	ld [wPlayer + OBJ_Y], a
	ld a, [hl]
	ld [wPlayer + OBJ_Y + 1], a
	ld hl, wPlayer + OBJ_FLAGS
	set 4, [hl]
	ld a, $06 ; neither rolls nor jumps on something
	ld [wPlayer + OBJ_ANIM_FLAGS], a
	ld a, $01
	ld [wPlayer + OBJ_CONTACT], a
	push bc
	ld bc, 0
	rst_farcall Player_BarrelContact
	pop bc
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp $05
	ret nz
	ld hl, wPlayer + OBJ_FLAGS
	res 4, [hl]
	xor a
	ret

; Klobber Karnage: the two barrels that roll on and on over the thorns (GBA class 39 without a time). Zingers sit in their way:
; the Kong has to leave the barrel for one that hangs higher and come back to it. z = he is still in it.
W7_RideBarrel::
	call W7_MeetInBarrel
	ret z
	ld hl, wPlayer + PLAYER_STATE
	res 0, [hl]
	res 2, [hl]
	set_byte OBJ_COLLISION, $08
	set_state BarrelCannon
	or 1
	ret

; It rolls on where nobody sees it (GBA: RotatableBarrel_Update, room 44); the first one is no longer needed at the second one. Carry = it stays.
W7_BarrelStays::
	field CANNON_OPTIONS
	ld a, [hl]
	and $05
	xor $01
	ret nz
	field OBJ_X + 1
	ld a, [hl]
	cp HIGH(6800)
	ccf
	ret c
	ld a, [wPlayer + OBJ_X + 1]
	cp HIGH(6800)
	ret

; Another one waits for its return to where this one was, and this one is gone after its shot.
W7_SteerCopy:
	ld a, [wObjectFreeCount]
	or a
	ret z
	ld d, b
	ld e, c
	push bc
	push de
	call AllocObject
	ld hl, Init_SteerBarrel
	ld a, BANK(Init_SteerBarrel)
	call Dkc2_InitFromBank
	pop de
	; $20-$3c, and which object of the level it is
	ld hl, wObjects + $20
	add hl, de
	push hl
	ld hl, wObjects + $20
	add hl, bc
	pop de
	push bc
	ld b, $3d - $20
.next:
	ld a, l
	and $3f
	cp OBJ_SPAWN_INDEX + 1
	jr nc, .take
	cp $26
	jr c, .take
	cp OBJ_SPAWN_INDEX
	jr nz, .skip
.take:
	ld a, [de]
	ld [hl], a
.skip:
	inc hl
	inc de
	dec b
	jr nz, .next
	pop bc
	call W7_SteerHome
	pop bc
	field OBJ_SPAWN_INDEX
	ld [hl], 0
	field CANNON_OPTIONS
	set 7, [hl]
	ret

W7_SteerHome:
	field STEER_HOME_X
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_X
	ld a, e
	ld [hli], a
	ld [hl], d
	field STEER_HOME_Y
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_Y
	ld a, e
	ld [hli], a
	ld [hl], d
	set_byte OBJ_COLLISION, 0
	field OBJ_FLAGS
	res 4, [hl]
	set_byte OBJ_ANIM_WORD + 1, STEER_AWAY
	set_state W7_SteerReturns
	ret

W7_SteerReturns::
	field CANNON_LIMIT
	ld a, [hl]
	field CANNON_SECONDS
	ld [hl], a
	field CANNON_AIM
	ld a, [hl]
	and $f0
	field OBJ_ANIM_WORD
	ld [hli], a
	dec [hl]
	jr z, .there
	; it blinks at first
	ld a, [hl]
	cp 30
	jr nc, .next
	and $04
	field OBJ_FLAGS
	set 4, [hl]
	jr z, .draw
	res 4, [hl]
	jr .next

.draw:
	rst_farcall Dkc2_SetCannonFrame
.next:
	jp NextObject

.there:
	field OBJ_FLAGS
	set 4, [hl]
	set_byte OBJ_COLLISION, $08
	set_state BarrelCannon
	jp NextObject

SteerCeiling:
INCLUDE "build/gen/objects/steer.inc"

; Fiery Furnace has a ceiling for these barrels, not for a Kong who flies
W7_SteerCeiling:
	ld a, [wBonusRoom]
	or a
	ret nz
	field OBJ_X
	ld a, [hli]
	ld d, [hl]
	; / 16
	and $f0
	ld e, a
	ld a, d
	and $0f
	or e
	swap a
	ld e, a
	ld a, d
	swap a
	and $0f
	ld d, a
	ld a, e
	sub LOW(STEER_CEILINGS)
	ld a, d
	sbc HIGH(STEER_CEILINGS)
	ret nc
	ld hl, SteerCeiling
	add hl, de
	ld d, [hl]
	field OBJ_Y
	ld a, [hli]
	cp d
	ret nc
	ld a, [hl]
	or a
	ret nz
	dec l
	ld [hl], d
	field OBJ_YVEL + 1
	bit 7, [hl]
	ret z
	xor a
	ld [hld], a
	ld [hl], a
	ret

; Speed [hl] (word): a bit 0 = to the plus side, bit 1 = to the minus side
W7_Steer:
	ld e, [hl]
	inc l
	ld d, [hl]
	push hl
	rrca
	jr c, .plus
	rrca
	jr c, .minus
	; slower
	ld a, d
	or e
	jr z, .done
	bit 7, d
	jr nz, .brake_minus
	ld hl, -STEER_BRAKE
	add hl, de
	jr c, .store
	jr .stop

.brake_minus:
	ld hl, STEER_BRAKE
	add hl, de
	jr nc, .store
.stop:
	ld hl, 0
	jr .store

.plus:
	bit 7, d
	ld hl, STEER_TURN
	jr nz, .add
	ld hl, STEER_SPEEDUP
	add hl, de
	ld a, h
	cp HIGH(STEER_FAST)
	jr c, .store
	jr nz, .fast
	ld a, l
	cp LOW(STEER_FAST)
	jr c, .store
.fast:
	ld hl, STEER_FAST
	jr .store

.minus:
	bit 7, d
	ld hl, -STEER_TURN
	jr z, .add
	ld hl, -STEER_SPEEDUP
	add hl, de
	ld a, h
	cp HIGH(-STEER_FAST)
	jr c, .fast_minus
	jr nz, .store
	ld a, l
	cp LOW(-STEER_FAST)
	jr nc, .store
.fast_minus:
	ld hl, -STEER_FAST
	jr .store

.add:
	add hl, de
.store:
	ld d, h
	ld e, l
.done:
	pop hl
	ld a, d
	ld [hld], a
	ld [hl], e
	ret

; ---------------------------------------------------------------------------
; Screech, who races Squawks through Screech's Sprint (GBA class 147). He waits until
; he is on the screen; traffic lights come down, and when they are green he flies
; along his path (build/gen/objects/screech.inc). Who is first at its end gets a flag
; with a 1; if that is Screech, it is a 2 and costs a life.
; wRaceTime counts the frames: with fewer than RACE_QUICK there is still a balloon
; at the end (GBA class 173, a camera until it is in the album).

INCLUDE "build/gen/objects/screech.inc"

DEF wRaceTime   EQU wKrowEggs ; (word) only Krow's Nest uses it besides; 0 = not begun
DEF RACE_QUICK  EQU 4800
DEF RACE_NEAR   EQU 104      ; how far from the left of the screen he is when it begins

DEF RACE_NEXT   EQU D2_B     ; (word) next piece of the path
DEF RACE_OVER   EQU $38      ; 1 = Squawks was first, 2 = Screech
DEF RACE_SHOWS  EQU $39      ; frames left of the flag
DEF RACE_LIGHTS EQU $3a      ; which light is on
DEF LIGHT_X     EQU 26       ; the traffic lights on the screen
DEF LIGHT_TOP   EQU -14      ; their feet: from here
DEF LIGHT_Y     EQU 62       ; to here

W7_Screech::
	xor a
	ld [wRaceTime], a
	ld [wRaceTime + 1], a
	set_word OBJ_X, SCREECH_X
	set_word OBJ_Y, SCREECH_Y
	call AnimateObject
	; on the screen?
	field OBJ_X
	ldh a, [hCameraX]
	ld e, a
	ld a, [hli]
	sub e
	ld e, a
	ldh a, [hCameraX + 1]
	ld d, a
	ld a, [hl]
	sbc a, d
	jr nz, .next
	ld a, e
	cp RACE_NEAR
	jr nc, .next
	ld a, [wPlayer + PLAYER_ANIMAL]
	cp ANIMAL_SQUAWKS
	jr nz, .next
	ld a, [wObjectFreeCount]
	cp 3
	jr c, .next
	; the lights
	push bc
	call AllocObject
	ld hl, Init_RaceLights
	ld a, BANK(Init_RaceLights)
	call Dkc2_InitFromBank
	call W7_PlaceLights
	pop bc
	set_state W7_ScreechReady
.next:
	jp NextObject

; Until the lights are green (W7_RaceLights sets the time to 1)
W7_ScreechReady::
	call AnimateObject
	ld a, [wRaceTime]
	or a
	jr z, .next
	set_byte D2_TIMER, 0
	field RACE_NEXT
	ld [hl], LOW(ScreechPath)
	inc l
	ld [hl], HIGH(ScreechPath)
	set_state W7_ScreechFlies
.next:
	jp NextObject

W7_ScreechFlies::
	ld hl, wRaceTime
	inc [hl]
	jr nz, .counted
	inc l
	inc [hl]
.counted:
	call W7_CheckFinish
	field D2_TIMER
	ld a, [hl]
	or a
	jr nz, .fly
	field RACE_NEXT
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld a, [de]
	or a
	jr z, .finish
	inc de
	field D2_TIMER
	ld [hl], a
	field OBJ_XVEL
	REPT 2
	ld a, [de]
	inc de
	ld [hli], a
	ENDR
	field OBJ_YVEL
	REPT 2
	ld a, [de]
	inc de
	ld [hli], a
	ENDR
	field RACE_NEXT
	ld a, e
	ld [hli], a
	ld [hl], d
	; the other way round?
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	jr z, .fly
	ld a, [hl]
	rra
	rra
	ld e, a
	field OBJ_OAM_ATTR
	ld a, [hl]
	xor e
	and $20
	jr z, .fly
	new_anim Anim_Dkc2_Screech_Turn
.fly:
	field D2_TIMER
	dec [hl]
	call ApplyVelocity
	call AnimateObject
	jp NextObject

.finish:
	field RACE_OVER
	ld a, [hl]
	or a
	ld a, 2
	call z, W7_RaceResult
	ld de, 413
	call W7_SetXVel
	ld de, 0
	call W7_SetYVel
	call W7_SetTargetXVel
	set_word OBJ_XACCEL, 16
	field OBJ_OAM_ATTR
	res 5, [hl]
	new_anim Anim_Dkc2_Screech_Fly
	set_state W7_ScreechStops
	jp NextObject

W7_ScreechStops::
	call UpdateVelocity
	call ApplyVelocity
	call AnimateObject
	field RACE_OVER
	ld a, [hl]
	cp 2
	jr nz, .next
	; he has won: after the flag it costs a life
	field RACE_SHOWS
	dec [hl]
	jr nz, .next
	set_state W7_ScreechStays
	ld hl, wPlayer + OBJ_BANK
	ld a, BANK(Player_Defeated_Begin)
	ld [hli], a
	ld a, LOW(Player_Defeated_Begin)
	ld [hli], a
	ld [hl], HIGH(Player_Defeated_Begin)
.next:
	jp NextObject

W7_ScreechStays::
	call AnimateObject
	jp NextObject

; Is Squawks at the end of the path first?
W7_CheckFinish:
	field RACE_OVER
	ld a, [hl]
	or a
	ret nz
	ld a, [wPlayer + OBJ_X]
	sub LOW(SCREECH_END_X)
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, HIGH(SCREECH_END_X)
	ret c
	ld a, [wPlayer + OBJ_Y + 1]
	or a
	ret nz ; further down
	ld a, 1
	; fallthrough

; a = who was first
W7_RaceResult:
	field RACE_OVER
	ld [hl], a
	field RACE_SHOWS
	ld [hl], 128
	ld d, a
	ld a, [wObjectFreeCount]
	or a
	ret z
	push bc
	push de
	call AllocObject
	ld hl, Init_RaceFlag
	ld a, BANK(Init_RaceFlag)
	call Dkc2_InitFromBank
	pop de
	dec d
	jr z, .won
	new_anim Anim_Dkc2_RaceFlag_Second
	ld a, SONG_DKC2_BonusLose
	jr .place

.won:
	ld a, SONG_DKC2_BonusWin
.place:
	push af
	ld de, 72 | 68 << 8
	call W7_PlaceOnScreen
	pop af
	call PlaySong
	pop bc
	ret

; The object at e, d on the screen
W7_PlaceOnScreen:
	field OBJ_X
	ldh a, [hCameraX]
	add a, e
	ld [hli], a
	ldh a, [hCameraX + 1]
	adc a, 0
	ld [hl], a
	; d is signed
	field OBJ_Y
	ld a, d
	rlca
	sbc a, a
	ld e, a
	ldh a, [hCameraY]
	add a, d
	ld [hli], a
	ldh a, [hCameraY + 1]
	adc a, e
	ld [hl], a
	ret

W7_RaceFlag::
	ld de, 72 | 68 << 8
	call W7_PlaceOnScreen
	call AnimateObject
	call W7_Timer
	jr nz, .next
	call DeleteObject
.next:
	jp NextObject

W7_PlaceLights:
	field D2_A
	ld d, [hl]
	ld e, LIGHT_X
	jr W7_PlaceOnScreen

; The lights: down, one after the other, and up again. D2_A = where they are
W7_RaceLights::
	call W7_PlaceLights
	call AnimateObject
	field RACE_LIGHTS
	ld a, [hl]
	cp 4
	jr z, .up
	or a
	jr nz, .waits
	; down
	field D2_A
	ld a, [hl]
	cp LIGHT_Y
	jr z, .is_down
	ld a, [wFrameCounter]
	rrca
	ld a, 1
	adc a, 0
	add a, [hl]
	bit 7, a
	jr nz, .store
	cp LIGHT_Y
	jr c, .store
	ld a, LIGHT_Y
.store:
	ld [hl], a
	jr .next

.is_down:
	set_byte D2_TIMER, 1
	field RACE_LIGHTS
	ld [hl], 1
.waits:
	call W7_Timer
	jr nz, .next
	field RACE_LIGHTS
	ld a, [hl]
	inc [hl]
	ld de, Anim_Dkc2_RaceLights_One
	dec a
	jr z, .light
	ld de, Anim_Dkc2_RaceLights_Two
	dec a
	jr z, .light
	; go
	ld de, Anim_Dkc2_RaceLights_Go
	call W7_SetAnim
	set_byte D2_TIMER, 30
	ld a, 1
	ld [wRaceTime], a
	ld a, SONG_DKC2_BadBirdRag
	push bc
	call PlaySong
	pop bc
	ld a, OBJGFX_SFX_HOOK
	ld [wSFXQueue + 1], a
	jr .next

.light:
	call W7_SetAnim
	set_byte D2_TIMER, 43
	ld a, OBJGFX_SFX_TICK
	ld [wSFXQueue + OBJGFX_SFX_TICK_CH], a
	jr .next

.up:
	call W7_Timer
	jr nz, .next
	field D2_A
	dec [hl]
	dec [hl]
	ld a, [hl]
	cp LIGHT_TOP & $ff
	jr nz, .next
	call DeleteObject
.next:
	jp NextObject

; A balloon for who is quick
W7_RaceBalloon::
	ld a, [wRaceTime]
	ld e, a
	ld a, [wRaceTime + 1]
	ld d, a
	ld hl, -RACE_QUICK
	add hl, de
	jr c, .late
	ld hl, -(RACE_QUICK - 300)
	add hl, de
	jr nc, .draw
	field OBJ_FLAGS
	set 5, [hl] ; not long now
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

.late:
	call DeleteObjectForGood
	jp NextObject

; What the objects' records point to (record 253 of the rooms), with a copy of the bananas' code
SECTION "DKC2 World 7 lists bank number", ROMX[$4000], BANK[$de]
	db $de
SECTION "DKC2 World 7 lists", ROMX, BANK[$de]
INCLUDE "build/gen/objects/more_7.inc"
DEF BANANAS EQUS "Dkc2_Bananas_World7"
INCLUDE "dkc2/objects_bananas.inc"
PURGE BANANAS, D2_LIST, BANANA_ABOVE

; What the objects' records point to (record 253 of the rooms), with a copy of the bananas' code
SECTION "DKC2 World 8 lists bank number", ROMX[$4000], BANK[$df]
	db $df
SECTION "DKC2 World 8 lists", ROMX, BANK[$df]
INCLUDE "build/gen/objects/more_8.inc"
DEF BANANAS EQUS "Dkc2_Bananas_World8"
INCLUDE "dkc2/objects_bananas.inc"
PURGE BANANAS
