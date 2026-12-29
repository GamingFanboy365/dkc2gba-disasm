; Picking up, carrying, putting down and throwing barrels and crates, with the
; speeds of DKC2. The states are those of the engine (bank_09.asm): each calls
; its routine here. The barrel follows the hand positions of the Kong's
; animation scripts (anim_var38) until it is let go. docs/kongs.md

INCLUDE "include/common.inc"
INCLUDE "dkc2/kongs_consts.inc"

SECTION "DKC2 Kong barrels", ROMX, BANK[$57]

; kong_times: frames of Diddy, of Dixie: until something happens, until the end
MACRO kong_times
	db \1, \2, \3, \4
ENDM

KongTimes_Lift:
	kong_times BARREL_LIFT_DIDDY, BARREL_LIFT_DIDDY, BARREL_LIFT_DIXIE, BARREL_LIFT_DIXIE
KongTimes_Throw:
	kong_times BARREL_RELEASE_DIDDY, BARREL_THROW_DIDDY, BARREL_RELEASE_DIXIE, BARREL_THROW_DIXIE
KongTimes_ThrowUp:
	kong_times BARREL_RELEASE_DIDDY, BARREL_THROW_DIDDY, BARREL_RELEASE_UP_DIXIE, BARREL_THROW_DIXIE
KongTimes_PutDown:
	kong_times BARREL_DOWN_DIDDY, BARREL_DOWN_DIDDY, BARREL_DOWN_DIXIE, BARREL_DOWN_END_DIXIE


; One more frame of a move with the times in hl.
; carry: it is over. zero: this is the frame in which the thing happens
Kong_CountMove:
	ld a, [wKongs]
	rrca
	jr nc, .got_times
	inc hl
	inc hl
.got_times:
	ld a, [hli]
	ld d, a
	ld e, [hl]
	ld hl, wKongBarrelTimer
	inc [hl]
	ld a, e
	sub [hl] ; carry: past the end
	ret c
	ld a, [hl]
	cp d
	scf
	ccf ; keeps the zero flag
	ret


; The Kong keeps to the ground, or falls
Kong_GroundOrFall:
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jp nc, Kong_Fall
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jp c, Kong_Fall
	jp Kong_StandOnGround


; The speed over the ground while he lifts or puts down: what he had, but
; not above a limit
Kong_LimitSpeed::
	ld hl, wPlayer + OBJ_XVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	bit 7, d
	jr nz, .left
	ld a, e
	sub LOW(BARREL_LIFT_SPEED + 1)
	ld a, d
	sbc a, HIGH(BARREL_LIFT_SPEED + 1)
	jr c, .set
	ld de, BARREL_LIFT_SPEED
	jr .set

.left:
	ld a, e
	add a, LOW(BARREL_LIFT_SPEED)
	ld a, d
	adc a, HIGH(BARREL_LIFT_SPEED)
	jr c, .set
	ld de, -BARREL_LIFT_SPEED
.set:
	ld hl, wPlayer + OBJ_XVEL
	ld [hl], e
	inc l
	ld [hl], d
	ld hl, wPlayer + OBJ_TARGET_XVEL
	ld [hl], e
	inc l
	ld [hl], d
	xor a
	ld [wKongBarrelTimer], a
	ret

; ---------------------------------------------------------------------------
; The states. bc = 0

; Player_LiftBarrel
Kong_LiftBarrel::
	call Kong_GroundOrFall
	ld hl, KongTimes_Lift
	call Kong_CountMove
	jr nz, .move
	; from the next frame on he can walk
	xor a
	ld [wKongFlags], a
	ld [wKongJumpBuffer], a
	kong_state Player_HoldBarrel
	kong_anim $0f
.move:
	rst_farcall Player_ApplySlope_Entry
	ret


; Player_HoldBarrel and Player_HoldBarrel_InAir: with a barrel, standing,
; walking, in the air. He carries it as fast as he runs.
Kong_HoldBarrel::
	call Kong_UpdateBuffers
	xor a
	ld [wKongRollBuffer], a
	ldh a, [hJoyHeld]
	bit KONG_RUN_BIT, a
	jp z, .let_go
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jp nc, .no_ground
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jp c, .in_air
	call Kong_StandOnGround
	ld a, [wPlayer + OBJ_TERRAIN_B]
	and $07
	cp $06
	jr nc, .walk ; too steep to jump from
	ld a, [wKongJumpBuffer]
	or a
	jr nz, .jump
.walk:
	call Kong_SlopeBlocks
	jr c, .stand
	ldh a, [hJoyHeld]
	and $30
	jr z, .stand
	call Kong_FaceInput
	ld hl, KongSpeeds_Run
	call Kong_SteerX
	ld e, $0e | $80
	jr .animate

.stand:
	ld hl, KongSpeeds_Run + 2
	call Kong_SteerX.stop
	ld hl, wPlayer + OBJ_XVEL
	ld a, [hli]
	or [hl]
	jr nz, .move
	ld e, $0f
.animate:
	call Kong_SetAnimOnce
.move:
	rst_farcall Player_ApplySlope_Entry
	; no way into a low passage with a barrel
	ld a, [wPlayer + OBJ_TERRAIN_B]
	and $10
	call nz, UndoXVelocity
	ret

.let_go:
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .throw
	ldh a, [hJoyHeld]
	bit 7, a
	jr z, .throw
	kong_state Player_PutDownBarrel
	kong_anim $8c
	call Kong_LimitSpeed
	jr .move

.throw:
	ldh a, [hJoyHeld]
	and 1 << 6
	ld [wKongThrowUp], a
	xor a
	ld [wKongBarrelTimer], a
	kong_state Player_ThrowBarrel
	kong_anim $8d
	jp Kong_ThrowBarrel

.no_ground:
	call Kong_LedgeJump
	jr z, .in_air
.jump:
	call Kong_StartCarryJump
	kong_set_word OBJ_YVEL, -KONG_JUMP_SPEED
.in_air:
	call Kong_FaceInput
	ld hl, KongSpeeds_Run
	call Kong_SteerX
	call Kong_JumpGravity
	ld e, $10
	call Kong_SetAnimOnce
	rst_farcall Player_Move
	ret


; nz: the jump button was pressed in the first moments after a ledge
Kong_LedgeJump::
	ld hl, wKongFlags
	bit KONGF_JUMPED, [hl]
	jr nz, .no
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jr c, .no
	ld a, [wPlayer + OBJ_YVEL]
	sub LOW(KONG_WALK_COYOTE + 1)
	ld a, [wPlayer + OBJ_YVEL + 1]
	sbc a, HIGH(KONG_WALK_COYOTE + 1)
	jr nc, .no
	ld a, [wKongJumpBuffer]
	or a
	ret

.no:
	xor a
	ret


; A jump with something in the hands: the flags of Kong_JumpGravity and the
; button's buffer
Kong_StartCarryJump::
	xor a
	ld [wKongJumpBuffer], a
	ld a, 1 << KONGF_JUMPED
	ld [wKongFlags], a
	ret


; Player_ThrowBarrel: he stands still, in the air too
Kong_ThrowBarrel::
	xor a
	ld hl, wPlayer + OBJ_XVEL
	ld [hli], a
	ld [hl], a
	ld hl, wPlayer + OBJ_TARGET_XVEL
	ld [hli], a
	ld [hl], a
	ld hl, wPlayer + OBJ_YVEL
	ld [hli], a
	ld [hl], a
	ld hl, wPlayer + OBJ_YACCEL
	ld [hli], a
	ld [hl], a
	ld hl, KongTimes_Throw
	ld a, [wKongThrowUp]
	or a
	jr z, .count
	ld hl, KongTimes_ThrowUp
.count:
	call Kong_CountMove
	jr c, .over
	jr nz, .move
	xor a
	ld [wPlayer + PLAYER_HOLD_KIND], a
	push bc
	call Kong_GetBarrel
	call Barrel_Release
	pop bc
.move:
	rst_farcall Player_Move
	ret

.over:
	jp Kong_StandOrFall


; Player_PutDownBarrel
Kong_PutDownBarrel::
	call Kong_GroundOrFall
	ld hl, KongTimes_PutDown
	call Kong_CountMove
	jr c, .over
	jr nz, .move
	xor a
	ld [wPlayer + PLAYER_HOLD_KIND], a
	ld hl, wPlayer + OBJ_XVEL
	ld [hli], a
	ld [hl], a
	ld hl, wPlayer + OBJ_TARGET_XVEL
	ld [hli], a
	ld [hl], a
	push bc
	call Kong_GetBarrel
	rst_farcall Barrel_PutDown
	ld de, BARREL_DOWN_DX_DIDDY
	ld a, [wKongs]
	rrca
	jr nc, .place
	ld de, BARREL_DOWN_DX_DIXIE
.place:
	call Barrel_PlaceAhead
	; just above the ground, wherever the animation holds it
	ld a, [wPlayer + OBJ_Y]
	sub BARREL_DOWN_HEIGHT
	ld e, a
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, $00
	ld d, a
	ld hl, wObjects + OBJ_Y
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], d
	pop bc
.move:
	rst_farcall Player_ApplySlope_Entry
	ret

.over:
	rst_farcall Player_SetKongOnLand
	ret


; bc = the object he carries
Kong_GetBarrel:
	ld hl, wPlayer + PLAYER_HELD_OBJECT
	ld a, [hli]
	ld b, [hl]
	ld c, a
	ret

; ---------------------------------------------------------------------------
; The barrel. bc = its slot

MACRO barrel_set_word
	ld hl, wObjects + \1
	add hl, bc
	ld [hl], LOW(\2)
	inc l
	ld [hl], HIGH(\2)
ENDM

ObjInit_Dkc2_Barrel_Thrown:
	obj_byte OBJ_BANK, BANK(Barrel_Thrown)
	obj_word OBJ_HANDLER, Barrel_Thrown
	obj_byte OBJ_HITBOX, $07 ; as when it rolls
	obj_word OBJ_TARGET_YVEL, BARREL_MAX_FALL
	obj_end

; the release: x ahead of the Kong's feet, y; sideways, then upwards
BarrelRelease_Diddy:
	dw BARREL_RELEASE_DX_DIDDY, BARREL_RELEASE_DY_DIDDY
	dw BARREL_RELEASE_DX_DIDDY, BARREL_RELEASE_DY_DIDDY
BarrelRelease_Dixie:
	dw BARREL_RELEASE_DX_DIXIE, BARREL_RELEASE_DY_DIXIE
	dw BARREL_RELEASE_UP_DX_DIXIE, BARREL_RELEASE_UP_DY_DIXIE


; de = -de when the Kong looks to the left
Barrel_FaceDE:
	ld a, [wPlayer + OBJ_OAM_ATTR]
	bit 5, a
	ret z
	xor a
	sub e
	ld e, a
	ld a, $00
	sbc a, d
	ld d, a
	ret


; x of the barrel: de ahead of the Kong
Barrel_PlaceAhead:
	call Barrel_FaceDE
	ld hl, wPlayer + OBJ_X
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	ld d, h
	ld e, l
	ld hl, wObjects + OBJ_XSUB
	add hl, bc
	xor a
	ld [hli], a
	ld [hl], e
	inc l
	ld [hl], d
	ret


; Thrown to the side, or upwards with UP held
Barrel_Release:
	ld hl, ObjInit_Dkc2_Barrel_Thrown
	call ApplyObjInit
	ldh a, [hJoyHeld]
	and 1 << 6
	ld [wKongThrowUp], a
	; place
	ld hl, BarrelRelease_Diddy
	ld a, [wKongs]
	rrca
	jr nc, .got_kong
	ld hl, BarrelRelease_Dixie
.got_kong:
	ld a, [wKongThrowUp]
	or a
	jr z, .got_place
	ld de, 4
	add hl, de
.got_place:
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	call Barrel_PlaceAhead
	pop hl
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld hl, wPlayer + OBJ_Y
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	ld d, h
	ld e, l
	ld hl, wObjects + OBJ_YSUB
	add hl, bc
	xor a
	ld [hli], a
	ld [hl], e
	inc l
	ld [hl], d
	; motion
	ld a, [wKongThrowUp]
	or a
	jr nz, .up
	barrel_set_word OBJ_YVEL, 0
	barrel_set_word OBJ_XACCEL, BARREL_BRAKE
	ld de, BARREL_ROLL_SPEED
	call Barrel_SetTarget
	; a DK barrel falls at once, the others fly level first
	ld hl, wObjects + BARREL_TYPE
	add hl, bc
	ld a, [hl]
	or a
	ld de, BARREL_GRAVITY
	ld l, 0
	jr z, .set_gravity
	ld de, 0
	ld l, BARREL_NO_FALL + 1
.set_gravity:
	ld a, l
	ld hl, wObjects + BARREL_BOUNCES
	add hl, bc
	ld [hl], a
	ld hl, wObjects + OBJ_YACCEL
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], d
	ld de, BARREL_SPEED_DIDDY
	ld a, [wKongs]
	rrca
	jr nc, .set_speed
	ld de, BARREL_SPEED_DIXIE
	jr .set_speed

.up:
	barrel_set_word OBJ_YVEL, -BARREL_SPEED_UP_Y
	barrel_set_word OBJ_YACCEL, BARREL_FULL_GRAVITY
	barrel_set_word OBJ_XACCEL, BARREL_UP_BRAKE
	ld de, 0
	call Barrel_SetTarget
	xor a
	ld hl, wObjects + BARREL_BOUNCES
	add hl, bc
	ld [hl], a
	ld de, BARREL_SPEED_UP_X
.set_speed:
	call Barrel_FaceDE
	ld hl, wObjects + OBJ_XVEL
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], d
	rst_farcall Dkc2_AfterThrow ; crates, chests and other things of objects_main.asm
	ret


Barrel_SetTarget:
	call Barrel_FaceDE
	ld hl, wObjects + OBJ_TARGET_XVEL
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], d
	ret


; Player_ThrowCarried: the Kong was hit or bounced off something. The barrel
; falls out of his hands and rolls slowly on.
Kong_DropCarried::
	push bc
	call Kong_GetBarrel
	ld hl, ObjInit_Dkc2_Barrel_Thrown
	call ApplyObjInit
	barrel_set_word OBJ_YVEL, 0
	barrel_set_word OBJ_YACCEL, BARREL_FULL_GRAVITY
	barrel_set_word OBJ_XACCEL, BARREL_DROP_BRAKE
	ld de, BARREL_DROP_ROLL
	call Barrel_SetTarget
	xor a
	ld hl, wObjects + BARREL_BOUNCES
	add hl, bc
	ld [hl], a
	ld de, BARREL_DROP_SPEED
	call Barrel_Release.set_speed
	pop bc
	ret


; One frame of flight, for Barrel_Thrown
Barrel_Fly::
	ld hl, wObjects + BARREL_BOUNCES
	add hl, bc
	ld a, [hl]
	or a
	jr z, Barrel_Move
	dec [hl]
	jr nz, Barrel_Move
	barrel_set_word OBJ_YACCEL, BARREL_GRAVITY
Barrel_Move:
	call UpdateVelocity
	call ApplyVelocity
	rst_farcall CollideWithTerrain
	ret


; One frame of rolling, for Barrel_Rolling. After a throw upwards it slows
; down until it stands; then it can be picked up again.
Barrel_Roll::
	call Barrel_Move
	ld hl, wObjects + OBJ_CONTACT
	add hl, bc
	bit 0, [hl]
	ret z
	ld hl, wObjects + OBJ_XVEL
	add hl, bc
	ld a, [hli]
	or [hl]
	ret nz
	ld hl, wObjects + OBJ_TARGET_XVEL
	add hl, bc
	ld a, [hli]
	or [hl]
	ret nz
	; Barrel_PutDown moves it to the Kong
	ld hl, wObjects + OBJ_X
	add hl, bc
	ld a, [hli]
	ld d, [hl]
	ld e, a
	push de
	rst_farcall Barrel_PutDown
	pop de
	ld hl, wObjects + OBJ_X
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], d
	ret
