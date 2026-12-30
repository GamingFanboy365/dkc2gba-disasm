; Donkey Kong Country 2: the skull carts on rails of Target Terror, Rickety
; Race and Haunted Hall, and the Klanks who ride in others. As the first game's
; mine carts: while a Kong sits in a cart, the cart's own handler rests and the
; Kong's moves both. Speeds are the GBA game's: SkullCart_* and SkullCartB_*.
;
; A list for a cart (objects_convert.py, class 174 and so on) starts with
; Init_SkullCart and gives CART2_MAX, CART2_CRUISE, CART2_SPEED and CART2_HOW.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/objects_cart.inc"

SECTION "DKC2 world 4 code bank number", ROMX[$4000], BANK[DKC2_CART_BANK]
	db DKC2_CART_BANK ; rst_farcall restores the bank from here

SECTION "DKC2 skull carts", ROMX, BANK[DKC2_CART_BANK]

DEF OBJ_LIB EQUS "W4"
INCLUDE "dkc2/objects_helpers.inc"

; ---------------------------------------------------------------------------
; Along the rails

; How the ground lies (OBJ_TERRAIN_B, bits 0-3: 3 bits how steep, bit 3 = it
; falls to the right; dkc2/tools/levels_ground.py) as an angle a:
;   what the slope adds to the speed in a frame: gSkullCartTilts * 3 / 4
;   cosine and sine of a in 256ths; a cosine of 0 stands for 256
;   the picture, 0 = the steepest rise, 4 = flat, 8 = the steepest fall
Cart_Slopes:
	db 0, 0, 0, 4
	db -3, 243, 80, 3    ; a = -13
	db -5, 213, 142, 2   ; -24
	db -5, 181, 181, 1   ; -32
	db -5, 181, 181, 1
	db -9, 126, 223, 0   ; -43
	db -9, 126, 223, 0
	db -9, 126, 223, 0
	db 0, 0, 0, 4
	db 2, 243, 80, 5     ; 13
	db 4, 213, 142, 6    ; 24
	db 4, 181, 181, 7    ; 32
	db 4, 181, 181, 7
	db 9, 126, 223, 8    ; 43
	db 9, 126, 223, 8
	db 9, 126, 223, 8

; de = row of Cart_Slopes for the ground under the object bc
Cart_GetSlope::
	field OBJ_TERRAIN_B
	ld a, [hl]
	and $0f
	add a, a
	add a, a
	add a, LOW(Cart_Slopes)
	ld e, a
	adc a, HIGH(Cart_Slopes)
	sub e
	ld d, a
	ret

; hl = de * a / 256, de signed; a = 0 stands for 256
Cart_Scale::
	or a
	jr nz, .scale
	ld h, d
	ld l, e
	ret

.scale:
	bit 7, d
	jr z, .positive
	push af
	xor a
	sub e
	ld e, a
	ld a, 0
	sbc a, d
	ld d, a
	pop af
	call .positive
	xor a
	sub l
	ld l, a
	ld a, 0
	sbc a, h
	ld h, a
	ret

.positive:
	; hla = de * a, from the lowest bit of a on
	ld hl, 0
	push bc
	ld b, 8
.next_bit:
	rrca
	jr nc, .no_add
	add hl, de
.no_add:
	srl h
	rr l
	dec b
	jr nz, .next_bit
	pop bc
	ret

; The cart hl's numbers (CART2_MAX on) for the object bc, which moves on a rail:
; changes the speed by the slope, keeps it between CART2_CRUISE and CART2_MAX
; and gives the object that speed along the rail.
; GBA: SkullCart_FollowTrack, SkullCart_SetVelFromAngle
Cart_Follow:
	push hl
	call Cart_GetSlope
	pop hl
	push de
	ld a, [de] ; more or less speed
	ld e, a
	rlca
	sbc a, a
	ld d, a
	push bc
	ld a, [hli] ; CART2_MAX
	ld c, a
	ld a, [hli]
	ld b, a
	push hl
	inc l
	inc l ; CART2_SPEED
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	ld d, h
	ld e, l
	; not above bc
	call Cart_IsLess ; bc < de
	jr nc, .below_max
	ld d, b
	ld e, c
.below_max:
	pop hl
	ld a, [hli] ; CART2_CRUISE
	ld c, a
	ld a, [hli]
	ld b, a
	push de
	ld a, c
	ld c, e
	ld e, a
	ld a, b
	ld b, d
	ld d, a ; bc = speed, de = lowest
	call Cart_IsLess
	pop bc
	jr c, .got_speed ; de = lowest
	ld d, b
	ld e, c
.got_speed:
	ld a, e
	ld [hli], a
	ld [hl], d
	pop bc
	pop hl ; row of the slope
	inc hl
	ld a, [hli]
	push hl
	push de
	call Cart_Scale
	ld d, h
	ld e, l
	call W4_SetXVel
	pop de
	pop hl
	ld a, [hl]
	or a
	jr nz, .sine
	ld h, a
	ld l, a
	jr .got_y
.sine:
	push hl
	call Cart_Scale
	pop de
	; the sine of a rise is below 0
	push hl
	ld hl, -(Cart_Slopes + 8 * 4)
	add hl, de
	pop hl
	jr c, .got_y
	xor a
	sub l
	ld l, a
	ld a, 0
	sbc a, h
	ld h, a
.got_y:
	ld d, h
	ld e, l
	call W4_SetYVel
	ret

; carry = bc < de, both signed
Cart_IsLess::
	ld a, b
	xor $80
	push hl
	ld h, a
	ld a, d
	xor $80
	ld l, a
	ld a, c
	sub e
	ld a, h
	sbc a, l
	pop hl
	ret

; After a step: puts the object bc on the rail that is up to 16 pixels above or
; below it, sets bit 0 of OBJ_CONTACT; clears it if there is none.
; GBA: SkullCart_SnapToTrack
Cart_Snap::
	field OBJ_Y
	ld a, [hl]
	sub 16
	ld [hli], a
	jr nc, .search
	dec [hl]
.search:
	call GetTerrainUnderObject
	field OBJ_Y
	ld a, [hl]
	add a, 16
	ld [hli], a
	jr nc, .restored
	inc [hl]
.restored:
	; de = height of the rail less that of the object
	ld a, [hld]
	ld d, a
	ld e, [hl]
	field OBJ_GROUND_Y
	ld a, [hli]
	sub e
	ld e, a
	ld a, [hl]
	sbc a, d
	ld d, a
	ld hl, 16
	add hl, de ; 0 to 32
	ld a, h
	or a
	jr nz, .none
	ld a, l
	cp 33
	jr nc, .none
	field OBJ_GROUND_Y
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_YSUB
	xor a
	ld [hli], a
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_CONTACT
	set 0, [hl]
	ret

.none:
	field OBJ_CONTACT
	res 0, [hl]
	; it starts to fall. GBA: SkullCart_StateFall
	field OBJ_YVEL
	xor a
	ld [hli], a
	ld [hl], a
	ld e, CART2_GRAVITY
	; fallthrough

; e = what the object bc falls faster by in a frame
Cart_SetGravity::
	field OBJ_YACCEL
	ld a, e
	ld [hli], a
	ld [hl], 0
	field OBJ_TARGET_YVEL
	ld a, LOW(CART2_FALL)
	ld [hli], a
	ld [hl], HIGH(CART2_FALL)
	ret

; The cart bc shows picture a, or on its way to it the next one, a new one
; every fourth frame at most. a = the picture shown
Cart_Turn:
	ld e, a
	field CART2_SHOWN
	ld a, [wFrameCounter]
	and $03
	ld a, [hl]
	ret nz
	cp e
	ret z
	jr c, .up
	dec a
	ld [hl], a
	ret

.up:
	inc a
	ld [hl], a
	ret

; OBJ_FRAME of the object bc = entry a of the table de
; (the other way round if the object is turned to the left)
Cart_SetFrame:
	ld l, a
	push hl
	field OBJ_OAM_ATTR
	bit 5, [hl]
	pop hl
	ld a, l
	jr z, .got_side
	ld a, 8
	sub l
.got_side:
	add a, a
	add a, e
	ld e, a
	jr nc, .got_entry
	inc d
.got_entry:
	field OBJ_FRAME
	ld a, [de]
	ld [hli], a
	inc de
	ld a, [de]
	ld [hl], a
	ret

; frames_of group: nine frames of a group made with cart() in sprites_table.py
MACRO frames_of
	FOR N, 1, 10
		dw Frame_Dkc2_\1_Ride_{d:N}
	ENDR
ENDM
Cart_Frames:
	frames_of SkullCart
Cart_DiddyFrames:
	frames_of CartDiddy
Cart_DixieFrames:
	frames_of CartDixie
Cart_KlankFrames:
	frames_of CartKlank
	; how he throws (Rail_ThrowPictures)
	FOR N, 1, 14
		dw Frame_Dkc2_CartKlank_Throw_{d:N}
	ENDR

; ---------------------------------------------------------------------------
; A cart without a rider

; It falls onto its rail and waits there.
Cart_Wait::
	call Cart_LoadGreen
	call UpdateVelocity
	call ApplyVelocity
	rst_farcall CollideWithTerrain
	field OBJ_CONTACT
	bit 0, [hl]
	jr z, .draw
	set_state Cart_Waits
.draw:
	call Cart_ShowSlope
	call DespawnIfOutOfRange
	jp NextObject

Cart_Waits::
	call DespawnIfOutOfRange
	jp NextObject

; The eye of the skull and a Klank's skin have the palette of a Kutlass's skin,
; which stays for the room once it is loaded.
Cart_LoadGreen::
	ld a, [wSecondPalette]
	or a
	ret nz
	ld a, PAL_DKC2_GREEN
	call AllocObjPalette
	ld [wSecondPalette], a
	or a
	ret nz
	ld a, PAL_DKC2_GREEN ; no slot is free: try again in the next frame
	jp FreeObjPalette

; It shows how the ground lies.
Cart_ShowSlope::
	call Cart_GetSlope
	inc de
	inc de
	inc de
	ld a, [de]
	field CART2_SHOWN
	ld [hl], a
	ld de, Cart_Frames
	jp Cart_SetFrame

; Dkc2_Touch: a Kong gets in. As MineCart_Touch.
Cart_Touch::
	ldh a, [hContactObject]
	ld hl, hContactObject + 1
	or [hl]
	ret nz
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	or a
	ret nz
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	ret nz
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	ret c ; on his way up
	set_byte OBJ_FLAGS, $10
	set_byte OBJ_COLLISION, $00
	ld hl, wPlayer + OBJ_FLAGS
	ld a, [hl]
	and $7f
	ld [hli], a
	ld a, BANK(Player_Cart)
	ld [hli], a
	ld a, LOW(Player_Cart)
	ld [hli], a
	ld [hl], HIGH(Player_Cart)
	ld hl, wPlayer + OBJ_OAM_ATTR
	res 5, [hl]
	field OBJ_XSUB
	ld de, wPlayer + OBJ_XSUB
	call .copy
	field OBJ_YSUB
	ld de, wPlayer + OBJ_YSUB
	call .copy
	field OBJ_CONTACT
	ld a, [hl]
	ld [wPlayer + OBJ_CONTACT], a
	field OBJ_TERRAIN_B
	ld a, [hl]
	ld [wPlayer + OBJ_TERRAIN_B], a
	xor a
	ld hl, wPlayer + OBJ_XACCEL
	ld [hli], a
	ld [hl], a
	ld [wPlayer + OBJ_ANIM_FLAGS], a
	; it may be on its way, without a rail below it
	field OBJ_XVEL
	ld de, wPlayer + OBJ_XVEL
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hl]
	ld [de], a
	field OBJ_YVEL
	ld de, wPlayer + OBJ_YVEL
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hl]
	ld [de], a
	ld a, c
	ld [wPlayer + PLAYER_HELD_OBJECT], a
	ld a, b
	ld [wPlayer + PLAYER_HELD_OBJECT + 1], a
	ld a, $04 ; in a cart: as the first game, HurtPlayer lets the cart stand there
	ld [wPlayer + PLAYER_HOLD_KIND], a
	ld a, $32
	ld [wSFXQueue + 1], a
	; what was a jump out of it is over; its speeds stay
	field CART2_AIR
	ld [hl], 0
	ret

.copy:
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hl]
	ld [de], a
	ret

; ---------------------------------------------------------------------------
; With a Kong in it. bc = 0, the player; called by Player_Cart in bank $09.
; GBA: SkullCart_StateRide, _StateFall, _StateJump, _LaunchRider

Cart_Ride::
	ld hl, wPlayer + OBJ_OAM_ATTR
	res 5, [hl]
	ld a, HITBOX_DKC2_CART_RIDER ; each time: the script of a jump into it may have gone on
	ld [wPlayer + OBJ_HITBOX], a
	ld a, $14 ; the first game's place for it on the screen
	ld [wCameraPlayerX], a
	cart_field CART2_AIR
	bit CART2_BACK_BIT, [hl]
	jp nz, Cart_RollsBack
	ld a, [wPlayer + OBJ_XVEL + 1]
	rlca
	ld a, $a0 - $14 ; room 123: it goes to the left after a wall
	jr c, .looks_ahead
	; Uphill the Kong leans back, out of the screen if it were not for up to 32 pixels more
	cart_field CART2_SHOWN
	ld a, 4
	sub [hl]
	jr c, .looked
	add a, a
	add a, a
	add a, a
	add a, $14
.looks_ahead:
	ld [wCameraPlayerX], a
.looked:
	call Cart_Jumps
	jp c, Cart_JumpOut
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .in_air
	cart_field CART2_HOW
	bit CART2_STEER_BIT, [hl]
	call nz, Cart_Steer
	cart_field CART2_HOW
	bit CART2_PUSHED_BIT, [hl]
	call nz, Cart_Push
	cart_field CART2_MAX
	call Cart_Follow
	call ApplyVelocity
	rst_farcall Player_ClampToLevel
	call Cart_Snap
.rolled:
	call Cart_GetSlope
	inc de
	inc de
	inc de
	ld a, [de]
	jr .draw

.in_air:
	cart_field CART2_AIR
	ld a, [hl]
	or a
	jr z, .got_gravity
	; as long as A is held it rises for longer
	bit CART2_JUMPED_BIT, a
	jr z, .falls
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jr nc, .falls
	ldh a, [hJoyHeld]
	rrca
	ld e, CART2_JUMP_GRAVITY
	jr c, .set_gravity
.falls:
	ld e, CART2_DOWN_GRAVITY
.set_gravity:
	call Cart_SetGravity
.got_gravity:
	rst_farcall Player_Move
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .flies
	cart_field CART2_AIR
	ld [hl], 0
	ld a, $32
	ld [wSFXQueue + 1], a
.flies:
	ld a, 3 ; front up
.draw:
	ldh [hScratch2], a
	push bc
	rst_farcall SaveObjectPosition
	ld hl, wPlayer + PLAYER_HELD_OBJECT
	ld a, [hli]
	ld b, [hl]
	ld c, a
	rst_farcall MoveObjectToSavedPosition
	ldh a, [hScratch2]
	call Cart_Turn
	push af
	ld de, Cart_Frames
	call Cart_SetFrame ; NextObject draws it when its slot has its turn
	pop af
	pop bc
	ld de, Cart_DiddyFrames
	ld hl, wKongs
	bit 0, [hl]
	jr z, .got_kong
	ld de, Cart_DixieFrames
.got_kong:
	jp Cart_SetFrame

; A gate threw it back: it soon rolls on. GBA: SkullCart_StateLaunch
Cart_RollsBack:
	ld hl, wPlayer + OBJ_XVEL
	ld a, [hli]
	ld d, [hl]
	add a, CART2_BACK_ACCEL
	ld e, a
	jr nc, .got_speed
	inc d
.got_speed:
	push bc
	ld bc, CART2_BACK_SPEED
	call Cart_IsLess
	pop bc
	jr nc, .set
	ld de, CART2_BACK_SPEED
	cart_field CART2_AIR
	res CART2_BACK_BIT, [hl]
.set:
	call W4_SetXVel
	ld de, 0
	call W4_SetYVel
	call ApplyVelocity
	rst_farcall Player_ClampToLevel
	jp Cart_Ride.rolled

; Rickety Race: LEFT and RIGHT brake and speed up; what is reached stays, up to
; $2ff. GBA: SkullCart_StateRide, class 175
Cart_Push:
	cart_field CART2_SPEED
	ld a, [hl]
	add a, $0a
	ld [hli], a
	ret nc
	inc [hl]
	ret

Cart_Steer:
	cart_field CART2_HOW
	bit CART2_START_BIT, [hl]
	jr z, .steer
	ld a, [wRace]
	or a
	ret z
.steer:
	cart_field CART2_SPEED
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ldh a, [hJoyHeld]
	bit 5, a
	jr z, .not_left
	ld a, e
	sub 8
	ld e, a
	jr nc, .not_left
	dec d
.not_left:
	ldh a, [hJoyHeld]
	bit 4, a
	jr z, .set
	ld a, d
	cp 3
	jr nc, .faster ; also below 0
	push bc
	cart_field CART2_CRUISE
	ld a, [hli]
	ld b, [hl]
	ld c, a
	push hl
	call Cart_IsLess ; the slowest it goes < its speed
	pop hl
	pop bc
	jr nc, .faster
	ld a, d
	ld [hld], a
	ld [hl], e
.faster:
	ld a, e
	add a, 4
	ld e, a
	jr nc, .set
	inc d
.set:
	cart_field CART2_SPEED
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

; A was pressed: the cart jumps, or carry = the Kong jumps out of it.
Cart_Jumps:
	ldh a, [hJoyHeld]
	rrca
	ret nc
	ld hl, hJoyUsed
	bit 0, [hl]
	jr nz, .no
	set 0, [hl]
	call Cart_MayJump
	jr nc, .no
	cart_field CART2_HOW
	bit CART2_PUSHED_BIT, [hl]
	jr nz, .no
	bit CART2_JUMPS_BIT, [hl]
	scf
	ret z
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ret nc
	; GBA: SkullCart_StateJump
	ld hl, wPlayer + OBJ_YVEL
	ld a, LOW(-CART2_JUMP)
	ld [hli], a
	ld [hl], HIGH(-CART2_JUMP)
	ld hl, wPlayer + OBJ_CONTACT
	res 0, [hl]
	cart_field CART2_AIR
	ld [hl], 1 << CART2_JUMPED_BIT
.no:
	or a
	ret

; Carry = there is no zone here in which one cannot jump (type 25), nor the end
; of the ride.
Cart_MayJump:
	ld a, [wPlayer + OBJ_X]
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	ld d, a
	cart_field CART2_LAST
	ld a, e
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	ret nc ; at or behind the end
	cart_field CART2_STUCK_FROM
	ld a, e
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	ret c
	cart_field CART2_STUCK_TO
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	ret ; carry = behind it

; The Kong leaves the cart, which goes on below him. GBA: SkullCart_LaunchRider
Cart_JumpOut:
	push bc
	ld hl, wPlayer + PLAYER_HELD_OBJECT
	ld a, [hli]
	ld b, [hl]
	ld c, a
	ld de, wPlayer + OBJ_CONTACT
	field OBJ_CONTACT
	ld a, [de]
	ld [hl], a
	ld de, wPlayer + OBJ_XVEL
	field OBJ_XVEL
	call Cart_CopyWord
	ld de, wPlayer + OBJ_YVEL
	field OBJ_YVEL
	call Cart_CopyWord
	ld de, wPlayer + OBJ_XVEL
	field OBJ_TARGET_XVEL
	call Cart_CopyWord
	ld e, CART2_GRAVITY
	call Cart_SetGravity
	set_byte OBJ_FLAGS, $11
	set_byte OBJ_COLLISION, $08
	set_state Cart_Empty
	pop bc
	rst_farcall Player_Jump
	ld hl, wPlayer + OBJ_FLAGS
	set 7, [hl]
	ld hl, wPlayer + OBJ_Y
	ld a, [hl]
	sub 8
	ld [hli], a
	jr nc, .got_y
	dec [hl]
.got_y:
	xor a
	ld [wPlayer + PLAYER_HOLD_KIND], a
	ld [wPlayer + OBJ_CONTACT], a ; or Cart_Empty takes him to stand somewhere
	ld hl, wPlayer + PLAYER_HELD_OBJECT
	ld [hli], a
	ld [hl], a
	ret

Cart_CopyWord:
	ld a, [de]
	ld [hli], a
	inc e
	ld a, [de]
	ld [hl], a
	ret

; The cart goes on, with the Kong in the air above it, who comes down in it again.
; As MineCart_JumpedOut; GBA: SkullCart_AttachRiders
Cart_Empty::
	call Cart_Roll
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	or a
	jr nz, .alone
	ld a, [wPlayer + OBJ_CONTACT]
	and $09 ; he stands, or holds on to something
	jr nz, .alone
	field OBJ_CONTACT
	bit 0, [hl]
	jr nz, .carry
	; it falls: he is free to go where he likes when there is no more ground
	field OBJ_GROUND_Y + 1
	ld a, [hl]
	cp HIGH($3fff)
	jr nc, .alone
	ld hl, wCameraRegion + $0e
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_Y
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	rlca
	jr nc, .alone
.carry:
	field OBJ_XSUB
	ld a, [hli]
	ld [wPlayer + OBJ_XSUB], a
	ld a, [hli]
	ld [wPlayer + OBJ_X], a
	ld a, [hl]
	ld [wPlayer + OBJ_X + 1], a
	ld hl, wPlayer + OBJ_XVEL ; what he has when it is gone
	ld [hl], LOW(CART2_RIDER_SPEED)
	inc l
	ld [hl], HIGH(CART2_RIDER_SPEED)
	ld hl, wPlayer + PLAYER_STATE
	set 1, [hl]
	jp NextObject

.alone:
	set_state Cart_RollsAway
	jp NextObject

; without a Kong
Cart_RollsAway::
	call Cart_Roll
	call DespawnIfOutOfRange
	jp NextObject

; The cart bc on its own, on its rail or in the air
Cart_Roll::
	field OBJ_CONTACT
	bit 0, [hl]
	jr z, .in_air
	field CART2_MAX
	call Cart_Follow
	call ApplyVelocity
	call Cart_Snap
	call Cart_GetSlope
	inc de
	inc de
	inc de
	ld a, [de]
	jr .show

.in_air:
	call UpdateVelocity
	call ApplyVelocity
	rst_farcall CollideWithTerrain
	ld a, 4
.show:
	call Cart_Turn
	ld de, Cart_Frames
	jp Cart_SetFrame


; ---------------------------------------------------------------------------
; A Klank in his cart, class 184: rides on at one speed; any touch is his end.
; He is an object of his own, as the first game's MineCartKrash.
; GBA: SkullCartB_Init184, SkullCartB_HandleContacts

Cart_Klank::
	call Cart_LoadGreen
	call Cart_AddRider
	set_state Cart_KlankRides
	jp NextObject

; Gives the cart bc a Klank; without a slot it stays empty.
Cart_AddRider::
	push bc
	ld d, b
	ld e, c
	call AllocObject
	jr c, .none
	ld hl, wObjects + CART2_RIDER
	add hl, de
	ld a, c
	ld [hli], a
	ld [hl], b
	ld hl, .rider
	call InitObject
.none:
	pop bc
	ret

.rider:
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, PAL_DKC2_GREY
	obj_word OBJ_FRAME, Frame_Dkc2_CartKlank_Ride_5
	obj_end

Cart_KlankRides::
	call Cart_Roll
	call Cart_DrawRider
	call DespawnIfOutOfRange
	field OBJ_FLAGS
	bit 0, [hl]
	call z, Cart_DeleteRider
	jp NextObject

; Dkc2_Touch: a Kong or his cart runs into a Klank's: that is his end, and the
; Kong goes on as if nothing were there (class 184 has no contact group).
Cart_TouchKlank::
	; fallthrough

; The cart bc goes on without support and falls; its Klank flies out of it.
; GBA: SkullCartB_StateDefeated, Klank_Update
Cart_DefeatKlank::
	rst_farcall Dkc2_CountEnemy
	call MarkObjectSpawnDone
	ld hl, .falls
	call ApplyObjInit
	ld a, $36
	ld [wSFXQueue + 1], a
	push bc
	field CART2_RIDER
	ld a, [hl]
	ld [hl], 0
	inc l
	ld b, [hl]
	ld [hl], 0
	ld c, a
	or b
	jr z, .no_rider
	ld hl, .flies
	call ApplyObjInit
.no_rider:
	pop bc
	ret

.flies:
	obj_word OBJ_XVEL, 0
	obj_byte OBJ_ANIM_TIMER, 0
	obj_word OBJ_ANIM, Anim_Dkc2_CartKlank_Flies
	obj_include .falls
	obj_handler Obj_MoveAndAnimate
	obj_end

.falls:
	obj_byte OBJ_FLAGS, $13
	obj_handler Cart_Falls
	obj_byte OBJ_COLLISION, 0
	obj_word OBJ_YVEL, -$0300
	obj_word OBJ_YACCEL, $28
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_end

Cart_Falls::
	call UpdateVelocity
	call ApplyVelocity
	call DespawnIfOutOfRange
	jp NextObject

; With the cart bc its Klank is gone, whose slot has no handler to see to that.
Cart_DeleteRider::
	push bc
	field CART2_RIDER
	ld a, [hli]
	ld b, [hl]
	ld c, a
	or b
	call nz, DeleteObject
	pop bc
	ret

; The Klank of the cart bc, a slot without a handler, is shown where it is.
Cart_DrawRider::
	field CART2_RIDER
	ld a, [hli]
	or [hl]
	ret z
	rst_farcall SaveObjectPosition
	field CART2_SHOWN
	ld a, [hl]
	ldh [hScratch2], a
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $20
	ldh [hScratch2 + 1], a
	push bc
	field CART2_RIDER
	ld a, [hli]
	ld b, [hl]
	ld c, a
	rst_farcall MoveObjectToSavedPosition
	field OBJ_OAM_ATTR
	ld a, [hl]
	and ~$20
	ld e, a
	ldh a, [hScratch2 + 1]
	or e
	ld [hl], a
	ldh a, [hScratch2]
	ld de, Cart_KlankFrames
	call Cart_SetFrame
	call DrawObject
	pop bc
	ret
