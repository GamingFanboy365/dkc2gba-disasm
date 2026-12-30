; How the Kongs move, with the first game's numbers and DKC2's moves: walking, running, jumping,
; the helicopter spin, roll and cartwheel, crouching, swimming, climbing.
; bank_09.asm keeps the engine's states (the player's OBJ_HANDLER); each of
; them calls its routine here, then checks contacts and animates as before.
; docs/kongs.md has the numbers and where they come from.

INCLUDE "include/common.inc"
INCLUDE "dkc2/kongs_consts.inc"
INCLUDE "dkc2/objects.inc"

SECTION "DKC2 Kong moves", ROMX[$4000], BANK[$57]

BankNumber_57::
	db $57 ; bank number, for rst_farcall

; How a speed is reached: highest speed, then per frame: speeding up,
; against the motion, down to the highest speed, no direction held
MACRO kong_speeds
	dw \1
	db \2, \3, \4, \5
ENDM

KongSpeeds_Walk::
	kong_speeds KONG_WALK_SPEED, KONG_WALK_ACCEL, KONG_WALK_TURN, KONG_OVER_BRAKE, KONG_BRAKE
KongSpeeds_Run::
	kong_speeds KONG_RUN_SPEED, KONG_RUN_ACCEL, KONG_RUN_TURN, KONG_OVER_BRAKE, KONG_BRAKE
KongSpeeds_Air::
	kong_speeds KONG_RUN_SPEED, KONG_AIR_ACCEL, KONG_AIR_ACCEL, KONG_AIR_ACCEL, KONG_AIR_ACCEL
KongSpeeds_Float:
	kong_speeds KONG_FLOAT_SPEED, KONG_FLOAT_ACCEL, KONG_FLOAT_TURN, KONG_AIR_ACCEL, KONG_FLOAT_BRAKE
KongSpeeds_Swim:
	kong_speeds KONG_SWIM_SPEED, KONG_SWIM_ACCEL, KONG_SWIM_TURN, KONG_SWIM_ACCEL, KONG_SWIM_BRAKE
KongSpeeds_SwimFast:
	kong_speeds KONG_SWIM_FAST, KONG_SWIM_ACCEL, KONG_SWIM_TURN, KONG_SWIM_ACCEL, KONG_SWIM_BRAKE

; ---------------------------------------------------------------------------
; Shared pieces

; At the start of a level part
Kong_ClearVars::
	ld hl, wKongFlags
	ld e, KONG_VARS_SIZE
	xor a
.clear:
	ld [hli], a
	dec e
	jr nz, .clear
	ld [wPlayer + PLAYER_BOUNCES], a ; as the engine does here
	ret


; hl = walking or running speeds, by the run button
Kong_GetSpeeds:
	ld hl, KongSpeeds_Walk
	ldh a, [hJoyHeld]
	bit KONG_RUN_BIT, a
	ret z
	ld hl, KongSpeeds_Run
	ret


; Set the target speed and the acceleration for this frame from the
; direction held and the current speed. hl = kong_speeds record
Kong_SteerX::
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	ldh a, [hJoyHeld]
	bit 4, a
	jr nz, .right
	bit 5, a
	jr nz, .left
.stop:: ; hl = the record + 2: no direction
	ld de, 3
	add hl, de
	ld de, $0000
	jr .set

.right:
	; compare the speed with the highest one
	ld a, [wPlayer + OBJ_XVEL + 1]
	rlca
	jr c, .against
	ld a, [wPlayer + OBJ_XVEL]
	sub e
	ld a, [wPlayer + OBJ_XVEL + 1]
	sbc a, d
	jr c, .set ; slower
	jr .maybe_over

.left:
	; de = -de
	xor a
	sub e
	ld e, a
	ld a, $00
	sbc a, d
	ld d, a
	ld a, [wPlayer + OBJ_XVEL + 1]
	rlca
	jr nc, .left_not_moving_left
	ld a, e
	push hl
	ld hl, wPlayer + OBJ_XVEL
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	pop hl
	jr c, .set ; the target is further left: slower than it
	jr .maybe_over

.left_not_moving_left:
	ld a, [wPlayer + OBJ_XVEL]
	push hl
	ld hl, wPlayer + OBJ_XVEL + 1
	or [hl]
	pop hl
	jr z, .set
.against:
	inc hl
	jr .set

.maybe_over:
	inc hl
	inc hl
.set:
	ld a, [hl]
	ld hl, wPlayer + OBJ_TARGET_XVEL
	ld [hl], e
	inc l
	ld [hl], d
	ld e, a
	ld a, [wLevelKind]
	and $0f
	cp $03
	jr nz, .set_accel
	ld a, e
	cp KONG_ICE_ACCEL
	jr c, .set_accel
	ld e, KONG_ICE_ACCEL
.set_accel:
	ld hl, wPlayer + OBJ_XACCEL
	ld [hl], e
	inc l
	ld [hl], $00
	ret


; Turn the Kong to the direction held, at once (in the air, in water)
Kong_FaceInput::
	ldh a, [hJoyHeld]
	bit 4, a
	jr nz, Kong_FaceRight
	bit 5, a
	ret z
Kong_FaceLeft:
	ld hl, wPlayer + OBJ_OAM_ATTR
	set 5, [hl]
Kong_LookLeft:: ; only the camera's look-ahead
	ld e, $0f
	jr Kong_SetLook

Kong_FaceRight:
	ld hl, wPlayer + OBJ_OAM_ATTR
	res 5, [hl]
Kong_LookRight::
	ld e, $00
Kong_SetLook:
	ld a, [wPlayer + PLAYER_LOOK_AHEAD]
	and $f0
	or e
	ld [wPlayer + PLAYER_LOOK_AHEAD], a
	ret


; An early press of the jump or the roll button counts for KONG_BUFFER_TIME
; frames, as long as it is held. Called once per frame in the air.
Kong_UpdateBuffers::
	ld hl, wKongJumpBuffer
	ld e, 1 << KONG_JUMP_BIT
	call .one
	ld hl, wKongRollBuffer
	ld e, 1 << KONG_RUN_BIT
.one:
	ldh a, [hJoyPressed]
	and e
	jr nz, .pressed
	ldh a, [hJoyHeld]
	and e
	jr z, .clear
	ld a, [hl]
	or a
	ret z
	dec [hl]
	ret

.pressed:
	ld [hl], KONG_BUFFER_TIME
	ld a, e
	ld hl, hJoyUsed
	or [hl]
	ld [hl], a
	ret

.clear:
	ld [hl], a
	ret


; nz: the jump button was pressed now or just before landing
Kong_JumpPressed::
	ld hl, wKongJumpBuffer
	ld e, 1 << KONG_JUMP_BIT
	jr Kong_RollPressed.check

; nz: the same for the roll button
Kong_RollPressed::
	ld hl, wKongRollBuffer
	ld e, 1 << KONG_RUN_BIT
.check:
	ldh a, [hJoyPressed]
	and e
	jr nz, .yes
	ld a, [hl]
	or a
	ret z
.yes:
	ld [hl], $00
	ld a, e
	ld hl, hJoyUsed
	or [hl]
	ld [hl], a ; nz: e is not zero
	ret


; The Kong stands: no gravity, but a small speed downwards, with which a fall
; from the next ledge starts. On ground that falls away he is put back on it.
Kong_StandOnGround::
	xor a
	ld [wKongFlags], a
	ld hl, wPlayer + OBJ_YACCEL
	ld [hli], a
	ld [hl], a
	kong_set_word OBJ_YVEL, KONG_GROUND_YVEL
	ld a, [wPlayer + OBJ_CONTACT]
	bit 2, a
	ret nz ; on a platform object: it carries the Kong
	ld hl, wPlayer + OBJ_GROUND_DIST + 1
	bit 7, [hl]
	ret z
	ld a, [wPlayer + OBJ_GROUND_Y]
	ld [wPlayer + OBJ_Y], a
	ld a, [wPlayer + OBJ_GROUND_Y + 1]
	ld [wPlayer + OBJ_Y + 1], a
	xor a
	ld [wPlayer + OBJ_YSUB], a
	ret


; Full gravity
Kong_Fall::
	kong_set_word OBJ_YACCEL, KONG_GRAVITY
Kong_SetMaxFall:
	kong_set_word OBJ_TARGET_YVEL, KONG_MAX_FALL
	ret


; Gravity of a jump: less while the button is still held since the jump, and after a bounce off an enemy
Kong_JumpGravity::
	ld hl, wKongFlags
	bit KONGF_BOUNCED, [hl]
	jr nz, .light
	bit KONGF_JUMP_CUT, [hl]
	jr nz, Kong_Fall
	ldh a, [hJoyHeld]
	bit KONG_JUMP_BIT, a
	jr nz, .light
	set KONGF_JUMP_CUT, [hl]
	jr Kong_Fall

.light:
	kong_set_word OBJ_YACCEL, KONG_GRAVITY_HELD
	jr Kong_SetMaxFall


; carry: too steep to walk up in the direction held
; (the engine's slope types 6 and 7; bit 3 is the direction)
Kong_SlopeBlocks::
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ret nc
	ld a, [wPlayer + OBJ_TERRAIN_B]
	ld e, a
	and $07
	cp $06
	ccf
	ret nc
	ldh a, [hJoyHeld]
	bit 4, a
	jr nz, .right
	bit 5, a
	ret z ; carry is still set
	bit 3, e
	scf
	ret nz
	ccf
	ret

.right:
	bit 3, e
	scf
	ret z
	ccf
	ret

; ---------------------------------------------------------------------------
; Standing, walking, running

Kong_OnGround::
	ld a, [wPlayer + OBJ_TERRAIN_B]
	and $10
	jp nz, .crawl
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .no_ground
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jp c, .fall ; something threw him up
	call Kong_StandOnGround
	jr .check_buttons

.no_ground:
	; past a ledge the Kong can still jump, until he falls fast enough
	call Kong_Fall
	ld de, KONG_WALK_COYOTE + 1
	ldh a, [hJoyHeld]
	ld l, a
	and $30
	jr z, .check_fall
	bit KONG_RUN_BIT, l
	jr z, .check_fall
	ld de, KONG_RUN_COYOTE + 1
.check_fall:
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jp c, .fall
	ld a, [wPlayer + OBJ_YVEL]
	sub e
	ld a, [wPlayer + OBJ_YVEL + 1]
	sbc a, d
	jp nc, .fall
.check_buttons:
	call Kong_JumpPressed
	jr z, .no_jump
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jp nc, Kong_JumpNow
	ld a, [wPlayer + OBJ_TERRAIN_B]
	and $07
	cp $06
	jp c, Kong_JumpNow
.no_jump:
	ld hl, wPlayer + PLAYER_ROLL_PAUSE
	ld a, [hl]
	or a
	jr z, .may_roll
	dec [hl]
	jr .no_roll

.may_roll:
	call Kong_RollPressed
	jp nz, Kong_StartRoll
.no_roll:
	ldh a, [hJoyPressed]
	bit KONG_SWAP_BIT, a
	jp nz, .swap
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .walk
	ldh a, [hJoyHeld]
	bit 7, a
	jp nz, Kong_StartCrouch
.walk:
	call Kong_SlopeBlocks
	jp c, .stand
	ldh a, [hJoyHeld]
	and $30
	jp z, .stand
	; running, he is never faster than that on the ground: a roll's speed is
	; gone at its end. Walking, it fades.
	ldh a, [hJoyHeld]
	bit KONG_RUN_BIT, a
	jr z, .steer
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ld de, KONG_RUN_SPEED
	call c, Kong_LimitXVel
.steer:
	call Kong_GetSpeeds
	call Kong_SteerX
	; the turning animation ($88) plays to its end; it also flips the Kong
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	cp $88
	jr z, .look
	ldh a, [hJoyHeld]
	bit KONG_RUN_BIT, a
	ld e, $81
	jr z, .got_anim
	ld e, $82
.got_anim:
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	xor e
	and $7f
	jr z, .check_turn
	rst_farcall Kong_SetAnimation_E
.check_turn:
	ld a, [wPlayer + OBJ_OAM_ATTR]
	and $20 ; the bit of LEFT too
	ld e, a
	ldh a, [hJoyHeld]
	bit 4, a
	ld a, $00
	jr nz, .compare
	ld a, $20
.compare:
	xor e
	jr z, .look
	kong_anim $88
.look:
	ldh a, [hJoyHeld]
	bit 4, a
	push af
	call nz, Kong_LookRight
	pop af
	call z, Kong_LookLeft
	jr .move

.stand:
	xor a
	ld hl, wPlayer + OBJ_TARGET_XVEL
	ld [hli], a
	ld [hl], a
	ld hl, KongSpeeds_Walk + 2
	call Kong_SteerX.stop
	ld hl, wPlayer + OBJ_XVEL
	ld a, [hli]
	or [hl]
	jr nz, .move
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	bit 7, a
	jr nz, .move
	or a
	jr z, .move
	kong_anim $00
.move:
	rst_farcall Player_ApplySlope_Entry
	ret

.fall:
	call Kong_StartFall
	jp Kong_InAir

.swap:
	ldh a, [hJoyHeld]
	bit 6, a
	jr nz, .team_up
	ld a, [wKongTeam]
	or a
	jr nz, .team_up ; the thrown partner still lies about: call him first
	rst_farcall Player_SwapKongs
	kong_anim $00
	jr .move

.team_up:
	call Kong_TeamUp
	jr .move

.crawl:
	kong_state Player_Crawl
	kong_anim $9c
	ld a, $06
	ld [wPlayer + PLAYER_HOLD_KIND], a
	jr .move


; After a throw: standing, or falling without another jump
Kong_StandOrFall::
	rst_farcall Player_SetKongOnLand
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ret c
	; fallthrough

; Walked off a ledge
Kong_StartFall:
	ld hl, wKongFlags
	ld [hl], 1 << KONGF_JUMP_CUT
	xor a
	ld [wKongJumpBuffer], a
	ld [wKongRollBuffer], a
	kong_state Player_InAir
	kong_anim $07
	ret

; ---------------------------------------------------------------------------
; In the air

Kong_JumpNow:
	rst_farcall Player_Jump
Kong_InAir::
	call Kong_UpdateBuffers
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .in_air
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jr c, .in_air
	rst_farcall Player_SetKongOnLand
	jp Kong_OnGround

.in_air:
	call Kong_FaceInput
	call Kong_UpdateFloat
	jp c, .move
	call Kong_UpdateSpin
	ld hl, wKongFlags
	bit KONGF_SPIN, [hl]
	jr nz, .spinning
	ld hl, KongSpeeds_Air
	call Kong_SteerX
	call Kong_JumpGravity
	; near the ground the arms come down
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jr c, .move
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	cp $07
	jr z, .move
	ld hl, wPlayer + OBJ_GROUND_DIST
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld hl, $001e
	add hl, de
	jr nc, .move
	kong_anim $07
	jr .move

.spinning:
	push bc                                    ; the object's offset
	call Kong_SteerSpin
	pop bc
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jr nc, .sinking
	call Kong_JumpGravity                      ; still rising: as high as without it
	jr .move

.sinking:
	ld hl, wKongFlags
	set KONGF_JUMP_CUT, [hl]
	kong_set_word OBJ_TARGET_YVEL, KONG_SPIN_FALL
	ld de, KONG_GRAVITY
	ld hl, wPlayer + OBJ_YVEL + 1
	ld a, [hld]
	or a
	jr nz, .slow_down
	ld a, [hl]
	cp KONG_SPIN_FALL
	jr c, .set_yaccel
.slow_down:
	ld a, [hli]
	sub LOW(KONG_SPIN_MAX_FALL)
	ld a, [hl]
	sbc a, HIGH(KONG_SPIN_MAX_FALL)
	jr c, .slow_enough
	kong_set_word OBJ_YVEL, KONG_SPIN_MAX_FALL
.slow_enough:
	ld de, KONG_SPIN_SLOW_DOWN
.set_yaccel:
	ld hl, wPlayer + OBJ_YACCEL
	ld [hl], e
	inc l
	ld [hl], d
.move:
	rst_farcall Player_Move
	ret


; carry: he falls in an updraught. For the states with something in the hands
Kong_IsCaughtByUpdraft::
	ld a, [wKongUpdraft]
	or a
	ret z
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	ccf
	ret

; An updraught carries a Kong who falls into it. carry: speeds and gravity are set for it. GBA: Diddy_StateUpdraft,
; Diddy_StateUpdraftFall
Kong_UpdateFloat:
	ld hl, wKongFlags
	bit KONGF_FLOAT, [hl]
	jr nz, .floating
	call Kong_IsCaughtByUpdraft
	ret nc
	ld hl, wKongFlags
	ld [hl], 1 << KONGF_FLOAT | 1 << KONGF_JUMP_CUT
	kong_anim KANIM_FLOAT
	ld a, [wPlayer + OBJ_YVEL + 1]
	cp HIGH(KONG_FLOAT_DIP)
	jr nc, .inside
	kong_set_word OBJ_YVEL, KONG_FLOAT_DIP
	jr .inside

.floating:
	ld a, [wKongUpdraft]
	or a
	jr nz, .inside
	; out of it: he gets upright and falls
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	cp KANIM_FLOAT_END | $80
	jr z, .fall
	cp KANIM_FLOAT_END
	jr z, .is_upright
	kong_anim KANIM_FLOAT_END | $80
	jr .fall

.is_upright:
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jr c, .fall
	ld hl, wKongFlags
	res KONGF_FLOAT, [hl]
	kong_anim $07
	or a
	ret

.fall:
	call Kong_Fall
	jr .steer

.inside:
	; the change per frame: a tenth of the speed he falls with
	ld hl, wPlayer + OBJ_YVEL
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, KONG_FLOAT_YACCEL
	bit 7, h
	jr nz, .got_change
	ASSERT KONG_FLOAT_SLOW_DOWN == 16 + 8 + 2
	add hl, hl
	ld d, h
	ld e, l
	add hl, hl
	add hl, hl
	push hl
	add hl, hl
	add hl, de
	pop de
	add hl, de
	ld a, h
	cp KONG_FLOAT_YACCEL
	jr nc, .got_change
	ld a, KONG_FLOAT_YACCEL
.got_change:
	ld hl, wPlayer + OBJ_YACCEL
	ld [hli], a
	ld [hl], 0
	ldh a, [hJoyHeld]
	ld de, -KONG_FLOAT_DOWN
	bit 7, a
	jr nz, .got_target
	ld de, -KONG_FLOAT_UP
	bit 6, a
	jr nz, .got_target
	ld de, -KONG_FLOAT_RISE
.got_target:
	ld hl, wPlayer + OBJ_TARGET_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
.steer:
	ld hl, KongSpeeds_Float
	call Kong_SteerX
	scf
	ret


; Sideways the speed changes by an eighth of what is missing. Against the way he moves he stops at once.
Kong_SteerSpin:
	ld bc, $0000
	ldh a, [hJoyHeld]
	bit 4, a
	jr nz, .right
	bit 5, a
	jr z, .got_target
	ld bc, -KONG_SPIN_SPEED
	jr .got_target

.right:
	ld bc, KONG_SPIN_SPEED
.got_target:
	ld hl, wPlayer + OBJ_TARGET_XVEL
	ld [hl], c
	inc l
	ld [hl], b
	ld hl, wPlayer + OBJ_XVEL
	ld a, b
	or c
	jr z, .same_way
	inc l
	ld a, [hld]
	xor b
	rlca
	jr nc, .same_way
	xor a
	ld [hli], a
	ld [hld], a
.same_way:
	; de = target - speed, without its sign
	ld a, c
	sub [hl]
	ld e, a
	inc l
	ld a, b
	sbc a, [hl]
	ld d, a
	rlca
	jr nc, .eighth
	xor a
	sub e
	ld e, a
	ld a, $00
	sbc a, d
	ld d, a
.eighth:
REPT 3
	srl d
	rr e
ENDR
	ld a, e
	cp $10
	jr nc, .got_step
	ld a, $10                                  ; the smallest step there is
.got_step:
	ld hl, wPlayer + OBJ_XACCEL
	ld [hli], a
	ld [hl], d
	ret


; Dixie's helicopter spin: once per jump, from the moment the button is pressed, on the way up too, as long as it is held
Kong_UpdateSpin:
	ld a, [wKongs]
	rrca
	ret nc
	ld a, [wKongFlags]
	bit KONGF_SPIN, a
	jr nz, .spinning
	bit KONGF_SPIN_USED, a
	ret nz
	ldh a, [hJoyPressed]
	bit KONG_SPIN_BIT, a
	ret z
	ld hl, wKongFlags
	set KONGF_SPIN, [hl]
	set KONGF_SPIN_USED, [hl]
	res KONGF_BOUNCED, [hl]
	xor a
	ld [wKongRollBuffer], a ; the button is used up
	kong_anim KANIM_HELISPIN | $80
.start_sound:
	dkc2_sfx SPIN
	ld a, KONG_SPIN_SOUND
	ld [wKongSpinSound], a
	ret

.spinning:
	ldh a, [hJoyHeld]
	bit KONG_SPIN_BIT, a
	jr z, .end
	ld a, [wPlayer + OBJ_CONTACT]
	bit 1, a
	jr nz, .end
	ld hl, wKongSpinSound
	dec [hl]
	ret nz
	jr .start_sound

.end:
	ld hl, wKongFlags
	res KONGF_SPIN, [hl]
	kong_anim $07
	ret


; Off an enemy: called by BouncePlayer (bank $09) in place of its launch
Kong_Bounce::
	ld a, 1 << KONGF_BOUNCED
	ld [wKongFlags], a
	xor a
	ld [wPlayer + PLAYER_LOCK_TIMER], a
	ld [wPlayer + PLAYER_COAST_TIMER], a
	kong_set_word OBJ_YVEL, -KONG_BOUNCE_SPEED
	ld a, [wKongTeam]
	cp TEAM_ON
	jr z, .team
	kong_state Player_InAir
	ret

.team:
	ld hl, wKongFlags
	set KONGF_JUMPED, [hl]
	ld a, KONG_HOLD_PARTNER ; BouncePlayer has cleared it
	ld [wPlayer + PLAYER_HOLD_KIND], a
	kong_state Player_Team
	kong_anim KANIM_TEAM_JUMP
	ret

; Thrown back: called by Player_Recoil (bank $09). d = sign of the direction.
; What he carries falls; the partner stays on the shoulders.
Kong_Recoil::
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp $01
	push de
	jr nz, .no_barrel
	push bc
	ld bc, $0000
	rst_farcall Player_ThrowCarried
	pop bc
.no_barrel:
	pop de
	xor a
	ld [wPlayer + PLAYER_HOLD_KIND], a
	ld a, 1 << KONGF_JUMP_CUT | 1 << KONGF_JUMPED
	ld [wKongFlags], a
	bit 7, d
	ld de, KONG_RECOIL_X
	jr z, .set_speed
	ld de, -KONG_RECOIL_X
.set_speed:
	ld hl, wPlayer + OBJ_XVEL
	ld [hl], e
	inc l
	ld [hl], d
	ld hl, wPlayer + OBJ_TARGET_XVEL
	ld [hl], e
	inc l
	ld [hl], d
	kong_set_word OBJ_YVEL, -KONG_RECOIL_Y
	kong_set_word OBJ_YACCEL, KONG_RECOIL_GRAVITY
	kong_set_word OBJ_TARGET_YVEL, KONG_MAX_FALL
	kong_state Player_Hurt
	kong_anim $19
	ret


; Player_Hurt: until he lands
Kong_Recoiling::
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .move
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jr c, .move
	ld a, [wKongTeam]
	cp TEAM_ON
	jr z, .team
	rst_farcall Player_SetKongOnLand
	ret

.team:
	ld a, KONG_HOLD_PARTNER
	ld [wPlayer + PLAYER_HOLD_KIND], a
	kong_state Player_Team
	kong_anim KANIM_TEAM_IDLE
	ret

.move:
	rst_farcall Player_Move
	ret

; ---------------------------------------------------------------------------
; Roll and cartwheel

; cap, acceleration, length: Diddy, Dixie
KongRoll_Speeds:
	dw DIDDY_ROLL_SPEED
	db DIDDY_ROLL_ACCEL, DIDDY_ROLL_TIME
	dw DIXIE_ROLL_SPEED
	db DIXIE_ROLL_ACCEL, DIXIE_ROLL_TIME

; hl = the leader's entry in KongRoll_Speeds
Kong_GetRollSpeeds:
	ld hl, KongRoll_Speeds
	ld a, [wKongs]
	rrca
	ret nc
	ld hl, KongRoll_Speeds + 4
	ret

Kong_StartRoll:
	xor a
	ld [wKongFlags], a
	ld [wKongRollTime], a
	ld [wKongRollChain], a
	ld a, ROLL_FLOAT
	ld [wKongRollHang], a
	ld a, LOW(KONG_ROLL_SLOW)
	ld [wKongRollCap], a
	ld a, HIGH(KONG_ROLL_SLOW)
	ld [wKongRollCap + 1], a
	kong_state Player_Roll
	kong_anim KANIM_ROLL | $80
	call Kong_RollSound
Kong_Roll::
	call Kong_JumpPressed
	jr z, .no_jump
	rst_farcall Player_Jump
	kong_set_word OBJ_YVEL, -KONG_ROLL_JUMP_SPEED
	jp Kong_InAir

.no_jump:
.check_direction:
	ldh a, [hJoyHeld]
	and $30
	jr z, .speed_up
	; with a direction held the roll is fast from then on
	ld a, [wKongRollCap]
	cp LOW(KONG_ROLL_SLOW)
	jr nz, .check_turn
	ld a, [wKongRollCap + 1]
	cp HIGH(KONG_ROLL_SLOW)
	jr nz, .check_turn
	call Kong_GetRollSpeeds
	ld a, [hli]
	ld [wKongRollCap], a
	ld a, [hl]
	ld [wKongRollCap + 1], a
.check_turn:
	ld a, [wPlayer + OBJ_OAM_ATTR]
	and $20
	ld e, a
	ldh a, [hJoyHeld]
	bit 5, a
	ld a, $00
	jr z, .compare
	ld a, $20
.compare:
	xor e
	jr z, .speed_up
	xor a
	ld hl, wPlayer + OBJ_XVEL
	ld [hli], a
	ld [hl], a
	; he turns, but as in the first game the camera only follows after the roll
	ld hl, wPlayer + OBJ_OAM_ATTR
	ld a, [hl]
	xor $20
	ld [hl], a
.speed_up:
	call Kong_GetRollSpeeds
	inc hl
	inc hl
	ld a, [hli]
	push hl
	ld hl, wPlayer + OBJ_XACCEL
	ld [hli], a
	ld [hl], $00
	ld a, [wKongRollCap]
	ld e, a
	ld a, [wKongRollCap + 1]
	ld d, a
	ld a, [wPlayer + OBJ_OAM_ATTR]
	bit 5, a
	jr z, .set_target
	xor a
	sub e
	ld e, a
	ld a, $00
	sbc a, d
	ld d, a
.set_target:
	ld hl, wPlayer + OBJ_TARGET_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	; never faster than the roll's own speed
	ld a, [wKongRollCap]
	ld e, a
	ld a, [wKongRollCap + 1]
	ld d, a
	call Kong_LimitXVel
	; hanging, on the ground or falling
	ld hl, wKongRollHang
	ld a, [hl]
	or a
	jr z, .no_hang
	dec [hl]
	xor a
	ld hl, wPlayer + OBJ_YVEL
	ld [hli], a
	ld [hl], a
	ld hl, wPlayer + OBJ_YACCEL
	ld [hli], a
	ld [hl], a
	jr .check_time

.no_hang:
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .falling
	ld a, [wKongFlags]
	push af
	call Kong_StandOnGround
	pop af
	ld [wKongFlags], a
	jr .check_time

.falling:
	call Kong_IsCaughtByUpdraft
	jr c, .updraft
	call Kong_Fall
.check_time:
	pop hl ; at the length
	ld a, [wKongRollTime]
	cp [hl]
	jr c, .roll_on
	; over: on the ground, or against a wall
	ld a, [wPlayer + OBJ_CONTACT]
	and $03
	jr nz, .stop
	xor a
	ld [wKongRollTime], a
	kong_anim KANIM_ROLL | $80
.roll_on:
	ld hl, wKongRollTime
	inc [hl]
	rst_farcall Player_Move
	ld a, [wPlayer + OBJ_TERRAIN_B]
	and $10
	ret z
	ld bc, $0000
	call UndoXVelocity ; no rolling into crawl spaces
	ret

.stop:
	rrca
	jr nc, .stop_in_air
	rst_farcall Player_SetKongOnLand
	ld a, ROLL_PAUSE
	ld [wPlayer + PLAYER_ROLL_PAUSE], a
	jp Kong_OnGround

.updraft:
	pop hl
.stop_in_air:
	call Kong_StartFall
	jp Kong_InAir


; Keep the speed within -de..de
Kong_LimitXVel:
	ld hl, wPlayer + OBJ_XVEL + 1
	ld a, [hld]
	rlca
	jr c, .left
	ld a, e
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	ret nc
	dec l
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

.left:
	ld a, [hl]
	add a, e
	inc l
	ld a, [hl]
	adc a, d
	ret c ; not below -de
	xor a
	sub e
	ld e, a
	ld a, $00
	sbc a, d
	ld [hld], a
	ld [hl], e
	ret


; A roll has hit an enemy, called by BouncePlayer (bank $09): with the button
; held it starts again, faster each time
Kong_RollHit::
	ldh a, [hJoyHeld]
	bit KONG_RUN_BIT, a
	ret z
	ld a, 1
	ld [wKongRollTime], a
	ld a, ROLL_HIT_HANG
	ld [wKongRollHang], a
	; ROLL_HIT_BOOST faster, up to eight times
	ld hl, wKongRollChain
	ld a, [hl]
	cp $08
	jr nc, .fast_enough
	inc [hl]
	ld hl, wKongRollCap
	ld a, [hl]
	add a, LOW(ROLL_HIT_BOOST)
	ld [hli], a
	ld a, [hl]
	adc a, HIGH(ROLL_HIT_BOOST)
	ld [hl], a
.fast_enough:
	kong_anim KANIM_ROLL | $80
; Dixie's twirl swishes. Diddy's cartwheel makes no sound, as in the first game.
Kong_RollSound:
	ld a, [wKongs]
	rrca
	ret nc
	dkc2_sfx TWIRL
	ret

; ---------------------------------------------------------------------------
; Crouching: the Kong slides to a stop

Kong_StartCrouch:
	kong_state Player_Crouch
	kong_anim $97
Kong_Crouch::
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .fall
	call Kong_StandOnGround
	call Kong_JumpPressed
	jp nz, Kong_JumpNow
	call Kong_RollPressed
	jp nz, Kong_StartRoll
	; speed - speed / 8, the quotient towards zero
	ld hl, wPlayer + OBJ_XVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	bit 7, d
	jr z, .divide
	ld hl, 7
	add hl, de
	ld d, h
	ld e, l
.divide:
REPT 3
	sra d
	rr e
ENDR
	ld hl, wPlayer + OBJ_XVEL
	ld a, [hl]
	sub e
	ld [hli], a
	ld e, a
	ld a, [hl]
	sbc a, d
	ld [hl], a
	ld d, a
	; -1, 0 and 1 are a stop
	inc de
	ld a, d
	or a
	jr nz, .set_target
	ld a, e
	cp 3
	jr nc, .set_target
	ld [hl], d
	dec l
	ld [hl], d
.set_target:
	; the target is the speed itself: only a steep slope changes it
	ld a, [wPlayer + OBJ_XVEL]
	ld [wPlayer + OBJ_TARGET_XVEL], a
	ld a, [wPlayer + OBJ_XVEL + 1]
	ld [wPlayer + OBJ_TARGET_XVEL + 1], a
	kong_set_word OBJ_XACCEL, $0010
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	rlca
	jr c, .move
	ldh a, [hJoyHeld]
	bit 7, a
	jr nz, .move
	rst_farcall Player_SetKongOnLand
	kong_anim $98
.move:
	rst_farcall Player_ApplySlope_Entry
	ret

.fall:
	call Kong_StartFall
	jp Kong_InAir

; ---------------------------------------------------------------------------
; Swimming

Kong_Swim::
	call Kong_FaceInput
	ld hl, KongSpeeds_Swim
	ldh a, [hJoyHeld]
	bit KONG_RUN_BIT, a
	jr z, .steer
	ld hl, KongSpeeds_SwimFast
.steer:
	call Kong_SteerX
	kong_set_word OBJ_YACCEL, KONG_SWIM_GRAVITY
	; how fast he sinks, and how strong a stroke is, by UP and DOWN
	ldh a, [hJoyHeld]
	ld hl, KongSwim_Down
	bit 7, a
	jr nz, .got_speeds
	ld hl, KongSwim_Up
	bit 6, a
	jr nz, .got_speeds
	ld hl, KongSwim_Neutral
.got_speeds:
	ld a, [hli]
	ld [wPlayer + OBJ_TARGET_YVEL], a
	ld a, [hli]
	ld [wPlayer + OBJ_TARGET_YVEL + 1], a
	ldh a, [hJoyPressed]
	bit KONG_JUMP_BIT, a
	jr z, .slow_down
	ld a, [hli]
	ld [wPlayer + OBJ_YVEL], a
	ld a, [hl]
	ld [wPlayer + OBJ_YVEL + 1], a
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	rlca
	jr c, .move
	kong_anim $96
	jr .move

.slow_down:
	; sinking faster than that: fallen into the water, or UP is held now
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jr c, .move
	ld hl, wPlayer + OBJ_TARGET_YVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld hl, wPlayer + OBJ_YVEL
	ld a, e
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	jr nc, .move
	; an eighth less per frame
	ld a, [hld]
	ld d, a
	ld e, [hl]
REPT 3
	srl d
	rr e
ENDR
	ld a, [hl]
	sub e
	ld [hli], a
	ld a, [hl]
	sbc a, d
	ld [hl], a
.move:
	rst_farcall Player_Move
	ret

; sinking speed, stroke
KongSwim_Neutral:
	dw KONG_SINK_SPEED, -KONG_STROKE
KongSwim_Up:
	dw KONG_SINK_UP, -KONG_STROKE_UP
KongSwim_Down:
	dw KONG_SINK_DOWN, -KONG_STROKE_DOWN

; ---------------------------------------------------------------------------
; Ropes: speeds for Player_OnRope (bank $09)

; The start of Player_OnRope: the player goes where the rope is. A hanging rope
; is DKC2's: he turns at once and goes hand over hand, and jumps off it as from
; the ground. Letting go (down) stays the first game's. d = 0: go on there.
Kong_OnRope::
	ld hl, wPlayer + PLAYER_HELD_OBJECT
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld hl, wObjects + OBJ_X
	add hl, de
	ld a, [hli]
	ld [wPlayer + OBJ_X], a
	ld a, [hl]
	ld [wPlayer + OBJ_X + 1], a
	ld hl, wObjects + ROPE_TOP ; only a hanging rope's is not 0
	add hl, de
	ld a, [hl]
	or a
	jr z, .climbs
	ldh a, [hJoyPressed]
	rrca
	jp c, .jump
	ldh a, [hJoyHeld]
	rlca
	jr c, .go_on
	; to where his hands are on it, from above or below
	push hl
	ld hl, wObjects + OBJ_Y
	add hl, de
	ld a, [hl]
	pop hl
	add a, [hl]
	ld hl, wPlayer + OBJ_Y
	sub [hl]
	jr z, .at_rope
	rlca ; carry: he is too low
	ld a, [hl]
	jr c, .up
	add a, 1
	ld [hli], a
	jr nc, .at_rope
	inc [hl]
	jr .at_rope

.up:
	sub 1
	ld [hli], a
	jr nc, .at_rope
	dec [hl]
.at_rope:
	xor a
	ld hl, wPlayer + OBJ_YVEL
	ld [hli], a
	ld [hl], a
	ld hl, wPlayer + OBJ_TARGET_YVEL
	ld [hli], a
	ld [hl], a
	ld a, $64 ; as on every rope
	ld [wCameraPlayerY], a
	ldh a, [hJoyHeld]
	and $30
	ld e, KANIM_HANG
	jr z, .animate
	and $10
	jr z, .left
	call Kong_FaceRight
	jr .moving

.left:
	call Kong_FaceLeft
.moving:
	ld e, KANIM_HANG_MOVE
.animate:
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	cp e
	jr z, .done
	rst_farcall Kong_SetAnimation_E
.done:
	ld d, 1
	ret

; The plants of Krockhead Klamber and Mudhole Marsh are left with a whole jump, too, to one side (GBA: Diddy_StateClimbCattail), and so are
; the ropes of ghosts
.climbs:
	ld a, [wLevel]
	cp $08
	jr z, .whole_jump
	cp $14
	jr z, .whole_jump
	ld hl, wObjects + OBJ_KIND
	add hl, de
	ld a, [hl]
	cp KIND_HONEY
	jr z, .honey
	cp KIND_GHOSTROPE
	jr nz, .go_on
.whole_jump:
	ldh a, [hJoyPressed]
	rrca
	jr nc, .go_on
	ldh a, [hJoyHeld]
	and $30
	jr nz, .jump
.go_on:
	ld d, 0
	ret

; He sticks to a wall with honey: only a jump away from it helps (GBA: Diddy_StateSkullCart, which is not about carts)
.honey:
	ldh a, [hJoyPressed]
	rrca
	jr nc, .sticks
	ld hl, wObjects + HONEY_AWAY
	add hl, de
	ldh a, [hJoyHeld]
	and [hl]
	jr z, .sticks
	ld hl, hJoyUsed
	set KONG_JUMP_BIT, [hl]
	ld de, KONG_HONEY_JUMP_X
	and $10
	jr nz, .set_honey_speed
	ld de, -KONG_HONEY_JUMP_X
.set_honey_speed:
	ld hl, wPlayer + OBJ_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	rst_farcall Player_Jump
	kong_set_word OBJ_YACCEL, KONG_GRAVITY
	kong_set_word OBJ_YVEL, -KONG_HONEY_JUMP
	jr .let_go

.sticks:
	xor a
	ld hl, wPlayer + OBJ_YVEL
	ld [hli], a
	ld [hl], a
	ld hl, wPlayer + OBJ_TARGET_YVEL
	ld [hli], a
	ld [hl], a
	ld a, $64 ; as on every rope
	ld [wCameraPlayerY], a
	ld d, 1
	ret

; Off a hanging rope or hook with a whole jump, or with DOWN by just letting go, as on the GBA. Sideways as from the
; first game's ropes.
.jump:
	ld hl, hJoyUsed
	set KONG_JUMP_BIT, [hl]
	ldh a, [hJoyHeld]
	ld de, $0000
	and $30
	jr z, .set_speed
	ld de, KONG_ROPE_JUMP_X
	and $10
	jr nz, .set_speed
	ld de, -KONG_ROPE_JUMP_X
.set_speed:
	ld hl, wPlayer + OBJ_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	rst_farcall Player_Jump
	kong_set_word OBJ_YACCEL, KONG_GRAVITY
	ldh a, [hJoyHeld]
	rlca
	jr nc, .let_go
	kong_set_word OBJ_YVEL, $0000
	ld hl, wKongFlags
	set KONGF_JUMP_CUT, [hl]
.let_go:
	rst_farcall Player_LetGoOfRope
	rst_farcall W5_GhostRopeLeft
	jp .done

Kong_ClimbUp::
	ld de, -KONG_CLIMB_SPEED
	ld l, KONG_CLIMB_ACCEL
	ldh a, [hJoyHeld]
	bit KONG_RUN_BIT, a
	jr z, Kong_SetClimbSpeed
	ld de, -KONG_CLIMB_FAST
	ld l, KONG_CLIMB_FAST_ACCEL
	jr Kong_SetClimbSpeed

Kong_SlideDown::
	ld de, KONG_SLIDE_SPEED
	ld l, KONG_SLIDE_ACCEL
	ldh a, [hJoyHeld]
	bit KONG_RUN_BIT, a
	jr z, Kong_SetClimbSpeed
	ld de, KONG_SLIDE_FAST
	ld l, KONG_CLIMB_FAST_ACCEL
	jr Kong_SetClimbSpeed

Kong_StopClimbing::
	ld de, $0000
	ld l, KONG_CLIMB_BRAKE
Kong_SetClimbSpeed:
	ld a, l
	ld hl, wPlayer + OBJ_YACCEL
	ld [hli], a
	ld [hl], $00
	ld hl, wPlayer + OBJ_TARGET_YVEL
	ld [hl], e
	inc l
	ld [hl], d
	ret
