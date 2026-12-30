; Teaming up. The engine keeps the second Kong only as a bit of wKongs, so he
; has no body while he follows. He gets one here for as long as he is on the
; leader's shoulders or thrown: an object of this bank, handled by the
; Partner_ states. wKongs bit 1 stays set all that time. docs/kongs.md

INCLUDE "include/common.inc"
INCLUDE "dkc2/kongs_consts.inc"
INCLUDE "dkc2/levels.inc"
INCLUDE "dkc2/kongs_anims.inc"

SECTION "DKC2 Kong team", ROMX, BANK[$57]

; partner_state label: handler of the partner object in bc (this bank)
MACRO partner_state
	ld hl, wObjects + OBJ_HANDLER
	add hl, bc
	ld [hl], LOW(\1)
	inc l
	ld [hl], HIGH(\1)
ENDM

; partner_anim script of Diddy, script of Dixie
MACRO partner_anim
	ld de, \1
	ld hl, \2
	call Partner_SetAnim
ENDM

MACRO partner_set_word
	ld hl, wObjects + \1
	add hl, bc
	ld [hl], LOW(\2)
	inc l
	ld [hl], HIGH(\2)
ENDM

; ---------------------------------------------------------------------------
; Starting and ending

; UP + SELECT on the ground: the partner climbs on the shoulders. bc = 0
Kong_TeamUp::
	ld a, [wKongs]
	bit 1, a
	ret z
	bit 3, a
	ret nz
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ret nc
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	or a
	ret nz
	ld a, [wKongTeam]
	cp TEAM_LANDED
	jp z, .call_back
	or a
	ret nz
	push bc
	call AllocObject
	jr c, .done
	ld hl, wKongPartner
	ld a, c
	ld [hli], a
	ld [hl], b
	ld hl, wObjects + OBJ_FLAGS
	add hl, bc
	ld [hl], $13 ; runs also while the others stand still, drawn
	inc l
	ld [hl], BANK(Partner_Join)
	inc l
	ld [hl], LOW(Partner_Join)
	inc l
	ld [hl], HIGH(Partner_Join)
	partner_anim KongAnim_Dkc2_Thrown_Diddy, KongAnim_Dkc2_Thrown_Dixie
	ld a, [wKongs]
	rrca
	ld a, $02
	jr nc, .set_palette
	ld a, $01
.set_palette:
	ld hl, wObjects + OBJ_PALETTE
	add hl, bc
	ld [hl], a
	call AllocObjPalette
	ld hl, wObjects + OBJ_OAM_ATTR
	add hl, bc
	ld [hl], a
	; from the left bottom corner, where swapping Kongs also come from
	ldh a, [hCameraX]
	add a, $10
	ld e, a
	ldh a, [hCameraX + 1]
	adc a, $00
	ld d, a
	ld hl, wObjects + OBJ_X
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], d
	ldh a, [hCameraY]
	add a, $8c
	ld e, a
	ldh a, [hCameraY + 1]
	adc a, $00
	ld d, a
	ld hl, wObjects + OBJ_Y
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], d
	call Partner_GetShoulders
	call Partner_StartArc
	ld a, TEAM_JOINING
	ld [wKongTeam], a
	call Kong_Freeze
	dkc2_sfx TEAM_UP
	kong_anim KANIM_TEAM_IDLE
	xor a
	ld hl, wPlayer + OBJ_XVEL
	ld [hli], a
	ld [hl], a
.done:
	pop bc
	ret

; the partner lies somewhere: call him back
.call_back:
	push bc
	call Kong_GetPartner
	call Partner_StartReturn
	pop bc
	ret


; Only objects with OBJ_FLAGS bit 1 run: the partner
Kong_Freeze:
	ldh a, [hObjectRunMask]
	and $fc
	or $02
	ldh [hObjectRunMask], a
	ret

Kong_Unfreeze:
	ld a, $01
	ldh [hObjectRunMask], a
	ret

; bc = the partner's object
Kong_GetPartner:
	ld hl, wKongPartner
	ld a, [hli]
	ld b, [hl]
	ld c, a
	ret


; The team ends without a move: the partner is only a bit again
Kong_EndTeam:: ; also called when the leader starts to swim (levels_water.asm)
	push bc
	call Kong_GetPartner
	call DeleteObject
	pop bc
Kong_ClearTeam:
	xor a
	ld [wKongTeam], a
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp KONG_HOLD_PARTNER
	ret nz
	xor a
	ld [wPlayer + PLAYER_HOLD_KIND], a
	ret


; The leader is lost, called by HurtPlayer (bank $09): the partner leads now
Kong_LoseLeader::
	ld a, [wKongTeam]
	or a
	call nz, Kong_EndTeam
	ld a, [wKongs]
	and $fd
	xor $01
	ld [wKongs], a
	ret

; ---------------------------------------------------------------------------
; The leader. bc = 0

; Partner on the shoulders: walking and jumping, no running
Kong_Team::
	ld a, [wKongTeam]
	cp TEAM_ON
	jr z, .on_shoulders
	; the partner is gone
	call Kong_ClearTeam
	rst_farcall Player_SetKongOnLand
	jp Kong_OnGround

.on_shoulders:
	call Kong_UpdateBuffers
	xor a
	ld [wKongRollBuffer], a
	ldh a, [hJoyPressed]
	bit KONG_RUN_BIT, a
	jp nz, .throw
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .no_ground
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jr c, .in_air
	call Kong_StandOnGround
	ld a, [wKongJumpBuffer]
	or a
	jr nz, .jump
	ldh a, [hJoyPressed]
	bit KONG_SWAP_BIT, a
	jr z, .walk
	ldh a, [hJoyHeld]
	bit 6, a
	jp nz, .set_down
.walk:
	call Kong_SlopeBlocks
	jr c, .stand
	ldh a, [hJoyHeld]
	and $30
	jr z, .stand
	call Kong_FaceInput
	ld hl, KongSpeeds_Walk
	call Kong_SteerX
	ld e, KANIM_TEAM_WALK
	jr .animate

.stand:
	ld hl, KongSpeeds_Walk + 2
	call Kong_SteerX.stop
	ld hl, wPlayer + OBJ_XVEL
	ld a, [hli]
	or [hl]
	jr nz, .move
	ld e, KANIM_TEAM_IDLE
.animate:
	call Kong_SetAnimOnce
.move:
	rst_farcall Player_ApplySlope_Entry
	ret

.no_ground:
	call Kong_LedgeJump
	jr z, .in_air
.jump:
	call Kong_StartCarryJump
	kong_set_word OBJ_YVEL, -KONG_CARRIED_JUMP_SPEED
	dkc2_sfx JUMP
.in_air:
	call Kong_IsCaughtByUpdraft
	jr nc, .no_updraft
	call Kong_EndTeam
	kong_state Player_InAir
	jp Kong_InAir

.no_updraft:
	call Kong_FaceInput
	ld hl, KongSpeeds_Walk
	call Kong_SteerX
	call Kong_JumpGravity
	ld e, KANIM_TEAM_JUMP
	call Kong_SetAnimOnce
	rst_farcall Player_Move
	ret

.throw:
	xor a
	ld [wKongTeamTimer], a
	ldh a, [hJoyHeld]
	and 1 << 6
	ld [wKongThrowUp], a
	kong_state Player_TeamThrow
	kong_anim KANIM_TEAM_THROW | $80
	jp Kong_TeamThrow

.set_down:
	push bc
	call Kong_GetPartner
	partner_state Partner_Leave
	partner_anim KongAnim_Dkc2_Thrown_Diddy, KongAnim_Dkc2_Thrown_Dixie
	ldh a, [hCameraX]
	add a, $10
	ld e, a
	ldh a, [hCameraX + 1]
	adc a, $00
	ld d, a
	push de
	ldh a, [hCameraY]
	add a, $8c
	ld l, a
	ldh a, [hCameraY + 1]
	adc a, $00
	ld h, a
	pop de
	call Partner_StartArc
	ld a, TEAM_LEAVING
	ld [wKongTeam], a
	call Kong_Freeze
	pop bc
	jp .move


; Start animation e unless it runs already
Kong_SetAnimOnce::
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	xor e
	and $7f
	ret z
	rst_farcall Kong_SetAnimation_E
	ret


; Throwing: the Kong stands still, in the air too. After a throw upwards he
; waits until something comes of it; the d-pad steers the partner then.
Kong_TeamThrow::
	xor a
	ld hl, wPlayer + OBJ_XVEL
	ld [hli], a
	ld [hl], a
	ld hl, wPlayer + OBJ_YVEL
	ld [hli], a
	ld [hl], a
	ld a, [wKongs]
	rrca
	ld de, TEAM_RELEASE_DIDDY << 8 | TEAM_THROW_DIDDY
	jr nc, .count
	ld de, TEAM_RELEASE_DIXIE << 8 | TEAM_THROW_DIXIE
.count:
	ld a, [wKongTeam]
	cp TEAM_THROWN
	jr nc, .released
	cp TEAM_ON
	jr nz, .over
.released:
	ld hl, wKongTeamTimer
	ld a, [hl]
	cp $ff
	jr z, .check_release
	inc [hl]
	inc a
.check_release:
	cp d
	jr z, .release
	ld l, a
	ld a, [wKongThrowUp]
	or a
	jr nz, .thrown_up
	ld a, l
	cp e
	ret c
.over:
	; the throw to the side is over, whatever the partner does
	xor a
	ld [wPlayer + PLAYER_HOLD_KIND], a
	jp Kong_StandOrFall

.thrown_up:
	ld a, [wKongTeam]
	or a
	jr z, .over
	ret

.release:
	push bc
	call Kong_GetPartner
	call Partner_Release
	pop bc
	ret


; Flying to the partner, set up by Partner_CallLeader
Kong_TeamFly::
	call ApplyVelocity
	ld hl, wKongTeamTimer
	dec [hl]
	ret nz
	; there: stand where he stood
	push bc
	call Kong_GetPartner
	ld hl, wObjects + OBJ_XSUB
	add hl, bc
	ld de, wPlayer + OBJ_XSUB
	call .copy_position
	ld hl, wObjects + OBJ_YSUB
	add hl, bc
	ld de, wPlayer + OBJ_YSUB
	call .copy_position
	pop bc
	call Kong_EndTeam
	xor a
	ld [wPlayer + PLAYER_HOLD_KIND], a
	ld hl, wPlayer + OBJ_XVEL
	ld [hli], a
	ld [hl], a
	ld hl, wPlayer + OBJ_YVEL
	ld [hli], a
	ld [hl], a
	rst_farcall CollideWithTerrain
	rst_farcall Player_SetKongOnLand
	ret

.copy_position:
REPT 3
	ld a, [hli]
	ld [de], a
	inc e
ENDR
	ret

; ---------------------------------------------------------------------------
; The partner's object. bc = its slot

; de / hl: scripts of Diddy and of Dixie; the partner is the one who does not
; lead
Partner_SetAnim:
	ld a, [wKongs]
	rrca
	jr c, .got_script
	ld d, h
	ld e, l
.got_script:
	ld hl, wObjects + OBJ_ANIM
	add hl, bc
	ld a, e
	ld [hli], a
	ld [hl], d
	ld hl, wObjects + OBJ_ANIM_TIMER
	add hl, bc
	ld [hl], $00
	ret


; de, hl = X and Y (pixels) of the place on the leader's shoulders
Partner_GetShoulders:
	ld a, [wPlayer + OBJ_X]
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	ld d, a
	ld a, [wPlayer + OBJ_Y]
	sub TEAM_HEIGHT
	ld l, a
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, $00
	ld h, a
	ret


; Set the speed so that an arc of TEAM_JOIN_TIME frames ends at de, hl
Partner_StartArc:
	push hl
	ld hl, wObjects + OBJ_X
	add hl, bc
	ld a, e
	sub [hl]
	inc l
	ld e, a
	ld a, d
	sbc a, [hl]
	ld d, a ; distance; 256 / 32 frames = 8 times that is the speed
	call .times_8
	ld hl, wObjects + OBJ_XVEL
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], d
	pop de
	ld hl, wObjects + OBJ_Y
	add hl, bc
	ld a, e
	sub [hl]
	inc l
	ld e, a
	ld a, d
	sbc a, [hl]
	ld d, a
	call .times_8
	; and up first, by what the gravity takes back
	ld hl, -(TEAM_JOIN_GRAVITY * (TEAM_JOIN_TIME + 1) / 2)
	add hl, de
	ld d, h
	ld e, l
	ld hl, wObjects + OBJ_YVEL
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], d
	partner_set_word OBJ_YACCEL, TEAM_JOIN_GRAVITY
	partner_set_word OBJ_TARGET_YVEL, $07ff
	xor a
	ld hl, wObjects + OBJ_XACCEL
	add hl, bc
	ld [hli], a
	ld [hl], a
	ld a, TEAM_JOIN_TIME
	ld [wKongTeamTimer], a
	ret

.times_8:
	ASSERT TEAM_JOIN_TIME == 32
REPT 3
	sla e
	rl d
ENDR
	ret


Partner_Join::
	call UpdateVelocity
	call ApplyVelocity
	call AnimateObject
	ld hl, wKongTeamTimer
	dec [hl]
	jp nz, NextObject
	call Kong_Unfreeze
	call Partner_Mount
	jp NextObject


; On the shoulders: the leader's state is his now too
Partner_Mount:
	partner_state Partner_OnShoulders
	partner_anim KongAnim_Dkc2_OnShoulders_Diddy, KongAnim_Dkc2_OnShoulders_Dixie
	; a throw took bit 1 away, and he could not leave while the others stand still
	ld hl, wObjects + OBJ_FLAGS
	add hl, bc
	ld [hl], $13
	ld a, TEAM_ON
	ld [wKongTeam], a
	ld a, KONG_HOLD_PARTNER
	ld [wPlayer + PLAYER_HOLD_KIND], a
	xor a
	ld [wKongFlags], a
	kong_state Player_Team
	push bc
	kong_anim KANIM_TEAM_IDLE
	pop bc
	jr Partner_FollowLeader


Partner_OnShoulders::
	; does the leader still hold him? (a cannon, the end of the level)
	ld hl, Player_Team
	call Partner_CheckLeader
	jr z, .follow
	ld hl, Player_TeamThrow
	call Partner_CheckLeader
	jr z, .follow
	ld hl, Player_Hurt ; thrown back
	call Partner_CheckLeader
	jr z, .follow
	call Kong_EndTeam
	jp NextObject

.follow:
	call Partner_FollowLeader
	call AnimateObject
	jp NextObject


; z: hl is the leader's state
Partner_CheckLeader:
	ld a, [wPlayer + OBJ_HANDLER]
	cp l
	ret nz
	ld a, [wPlayer + OBJ_HANDLER + 1]
	cp h
	ret


; To the shoulders, looking where the leader looks
Partner_FollowLeader:
	call Partner_GetShoulders
	push hl
	ld hl, wObjects + OBJ_X
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], d
	pop de
	ld hl, wObjects + OBJ_Y
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], d
Partner_FaceAsLeader:
	ld a, [wPlayer + OBJ_OAM_ATTR]
	and $20
	ld e, a
	ld hl, wObjects + OBJ_OAM_ATTR
	add hl, bc
	ld a, [hl]
	and $df
	or e
	ld [hl], a
	ret


; Set down: he leaves to where he came from
Partner_Leave::
	call UpdateVelocity
	call ApplyVelocity
	call AnimateObject
	ld hl, wKongTeamTimer
	dec [hl]
	jp nz, NextObject
	call Kong_Unfreeze
	call Kong_EndTeam
	push bc
	ld bc, $0000
	rst_farcall Player_SetKongOnLand
	pop bc
	jp NextObject


; The leader lets go
Partner_Release:
	dkc2_sfx THROW
	ld a, TEAM_THROWN
	ld [wKongTeam], a
	call Partner_FaceAsLeader
	ld hl, wObjects + OBJ_FLAGS
	add hl, bc
	ld [hl], $91 ; drawn, stands on platforms too
	; at arm's length above the leader
	ld a, [wPlayer + OBJ_Y]
	sub TEAM_THROW_DY
	ld e, a
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, $00
	ld d, a
	ld hl, wObjects + OBJ_YSUB
	add hl, bc
	xor a
	ld [hli], a
	ld a, e
	ld [hli], a
	ld [hl], d
	partner_anim KongAnim_Dkc2_Thrown_Diddy, KongAnim_Dkc2_Thrown_Dixie
	xor a
	ld hl, wObjects + OBJ_XACCEL
	add hl, bc
	ld [hli], a
	ld [hl], a
	partner_set_word OBJ_TARGET_YVEL, TEAM_MAX_FALL
	partner_set_word OBJ_YACCEL, TEAM_GRAVITY
	ld hl, wObjects + PARTNER_TIMER
	add hl, bc
	ld [hl], $00
	ld a, [wKongThrowUp]
	or a
	jr nz, .up
	partner_state Partner_ThrownAside
	partner_set_word OBJ_YVEL, $0000
	ld de, TEAM_THROW_SPEED
	ld a, [wPlayer + OBJ_OAM_ATTR]
	bit 5, a
	jr z, .set_speed
	ld de, -TEAM_THROW_SPEED
.set_speed:
	ld hl, wObjects + OBJ_XVEL
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], d
	ld hl, wObjects + OBJ_TARGET_XVEL
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], d
	; Diddy leads, so Dixie flies: she keeps her height for a while
	ld a, [wKongs]
	rrca
	ret c
	ld hl, wObjects + PARTNER_TIMER
	add hl, bc
	ld [hl], TEAM_NO_FALL
	ret

.up:
	partner_state Partner_ThrownUp
	partner_set_word OBJ_YVEL, -TEAM_THROW_UP
	partner_set_word OBJ_XVEL, $0000
	ret


; Move, and see what he hits. nz: an enemy (it is beaten by that) or thorns
Partner_Fly:
	call UpdateVelocity
	call ApplyVelocity
	rst_farcall CollideWithTerrain
	; nor does he stay in thorns
	ld hl, wObjects + OBJ_CONTACT
	add hl, bc
	ld a, [hl]
	and $03
	jr z, .no_thorns
	ld hl, wObjects + OBJ_TERRAIN_B
	add hl, bc
	ld a, [hl]
	and THORNS
	jr z, .no_thorns
	call AnimateObject
	or 1 ; nz
	ret

.no_thorns:
	call AnimateObject
	rst_farcall Partner_HitEnemies ; bank $09; leaves what is left of the mask
	ldh a, [hContactMask]
	xor $24
	ret


Partner_ThrownAside::
	; level flight?
	ld hl, wObjects + PARTNER_TIMER
	add hl, bc
	ld a, [hl]
	or a
	jr z, .fall
	dec [hl]
	partner_set_word OBJ_YACCEL, $0000
	jr .fly

.fall:
	partner_set_word OBJ_YACCEL, TEAM_GRAVITY
.fly:
	call Partner_Fly
	jr nz, Partner_Returns
	rst_farcall Dkc2_PartnerAtBarrel
	ldh a, [hTempY]
	or a
	jr nz, Partner_AtBarrel
	call Partner_OutOfSight
	jr c, Partner_Returns
	ld hl, wObjects + OBJ_CONTACT
	add hl, bc
	bit 0, [hl]
	jp z, NextObject
	ld hl, wObjects + OBJ_YVEL + 1
	add hl, bc
	bit 7, [hl]
	jp nz, NextObject
	; landed: he lies there until the leader touches him
	partner_set_word OBJ_XVEL, $0000
	partner_set_word OBJ_TARGET_XVEL, $0000
	partner_anim KongAnim_Dkc2_Dazed_Diddy, KongAnim_Dkc2_Dazed_Dixie
	partner_state Partner_Dazed
	ld a, TEAM_LANDED
	ld [wKongTeam], a
	jp NextObject


; In a barrel: the leader flies after him and gets in.
Partner_AtBarrel:
	call Partner_CallLeader
	jp NextObject

Partner_Returns:
	call Partner_StartReturn
	jp NextObject


; Thrown upwards: the d-pad steers him while the leader waits
Partner_ThrownUp::
	ld hl, Player_TeamThrow
	call Partner_CheckLeader
	jr z, .leader_waits
	call Kong_EndTeam
	jp NextObject

.leader_waits:
	call Partner_Steer
	call Partner_Fly
	jr nz, Partner_Returns
	rst_farcall Dkc2_PartnerAtBarrel
	ldh a, [hTempY]
	or a
	jr nz, Partner_AtBarrel
	call Partner_OutOfSight
	jr c, Partner_Returns
	ld hl, wObjects + OBJ_YVEL + 1
	add hl, bc
	bit 7, [hl]
	jp nz, NextObject
	call Partner_TouchesLeader
	jr c, .caught
	ld hl, wObjects + OBJ_CONTACT
	add hl, bc
	bit 0, [hl]
	jp z, NextObject
	call Partner_CallLeader
	jp NextObject

.caught:
	call Partner_Mount
	jp NextObject


; X speed from the d-pad (no brake when nothing is held, as on the GBA)
Partner_Steer:
	ld de, $0000
	ldh a, [hJoyHeld]
	and $30
	jr z, .set
	ld de, TEAM_STEER_SPEED
	bit 4, a
	jr nz, .set
	ld de, -TEAM_STEER_SPEED
.set:
	ld hl, wObjects + OBJ_TARGET_XVEL
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], d
	or a
	ld e, $00
	jr z, .set_accel
	ld e, TEAM_STEER_ACCEL
	ld hl, wObjects + OBJ_XVEL + 1
	add hl, bc
	ld a, d
	xor [hl]
	rlca
	jr nc, .set_accel
	ld a, [hld]
	or [hl]
	jr z, .set_accel
	ld e, TEAM_STEER_TURN
.set_accel:
	ld hl, wObjects + OBJ_XACCEL
	add hl, bc
	ld [hl], e
	inc l
	ld [hl], $00
	ret


; Lying where he fell
Partner_Dazed::
	call UpdateVelocity
	call ApplyVelocity
	rst_farcall CollideWithTerrain
	call AnimateObject
	call Partner_OutOfSight
	jr c, .gone
	call Partner_TouchesLeader
	jp nc, NextObject
.gone:
	; he follows again: nothing to see of him
	call Kong_EndTeam
	jp NextObject


; carry: outside the screen, with a margin of 32 pixels
Partner_OutOfSight:
	ld hl, wObjects + OBJ_X
	add hl, bc
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld hl, hCameraX
	ld a, e
	sub [hl]
	inc l
	ld e, a
	ld a, d
	sbc a, [hl]
	ld d, a
	ld hl, 32
	add hl, de
	ld de, -(160 + 64)
	add hl, de
	ret c
	ld hl, wObjects + OBJ_Y
	add hl, bc
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld hl, hCameraY
	ld a, e
	sub [hl]
	inc l
	ld e, a
	ld a, d
	sbc a, [hl]
	ld d, a
	ld hl, 64 ; more above: a throw upwards comes down again
	add hl, de
	ld de, -(144 + 96)
	add hl, de
	ret


; carry: the bodies touch
Partner_TouchesLeader:
	ld hl, wObjects + OBJ_X
	add hl, bc
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	inc l
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	ld d, a
	ld hl, 11
	add hl, de
	ld de, -23
	add hl, de
	ccf
	ret nc
	ld hl, wObjects + OBJ_Y
	add hl, bc
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	inc l
	ld e, a
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, [hl]
	ld d, a
	ld hl, 20
	add hl, de
	ld de, -41
	add hl, de
	ccf
	ret


; Back to the leader's shoulders at full speed, through everything
Partner_StartReturn:
	partner_state Partner_Return
	partner_anim KongAnim_Dkc2_Thrown_Diddy, KongAnim_Dkc2_Thrown_Dixie
	ld a, TEAM_RETURN
	ld [wKongTeam], a
	ret


Partner_Return::
	call AnimateObject
	call Partner_GetShoulders
	push hl
	ld hl, wObjects + OBJ_X
	add hl, bc
	call Partner_StepTo
	pop de
	push af
	ld hl, wObjects + OBJ_Y
	add hl, bc
	call Partner_StepTo
	pop de
	or d
	jp nz, NextObject
	; there. The leader may have started something else meanwhile
	ld hl, Player_TeamThrow
	call Partner_CheckLeader
	jr z, .mount
	ld hl, Player_OnGround
	call Partner_CheckLeader
	jr z, .check_hold
	ld hl, Player_InAir
	call Partner_CheckLeader
	jr nz, .gone
.check_hold:
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	or a
	jr nz, .gone
	ldh a, [hObjectRunMask]
	and $02
	jr nz, .gone
.mount:
	call Partner_Mount
	jp NextObject

.gone:
	call Kong_EndTeam
	jp NextObject


DEF TEAM_RETURN_STEP EQU (TEAM_RETURN_SPEED + 255) / 256 ; pixels

; Move the word at hl by at most TEAM_RETURN_STEP towards de; a = 0: there
Partner_StepTo:
	ld a, e
	sub [hl]
	inc l
	ld e, a
	ld a, d
	sbc a, [hl]
	dec l
	ld d, a
	or e
	ret z
	bit 7, d
	jr nz, .down
	ld a, d
	or a
	jr nz, .full_up
	ld a, e
	cp TEAM_RETURN_STEP
	jr c, .add_e
.full_up:
	ld de, TEAM_RETURN_STEP
.add_e:
	call .add
	ld a, 1
	ret

.down:
	ld a, d
	inc a
	jr nz, .full_down
	ld a, e
	cp LOW(-TEAM_RETURN_STEP)
	jr nc, .add_e
.full_down:
	ld de, -TEAM_RETURN_STEP
	jr .add_e

.add:
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
	ret


; He stands somewhere: the leader flies there, at TEAM_FLY_SPEED along the
; longer axis
Partner_CallLeader:
	partner_state Partner_Wait
	partner_anim KongAnim_Dkc2_OnShoulders_Diddy, KongAnim_Dkc2_OnShoulders_Dixie
	ld a, TEAM_FETCH
	ld [wKongTeam], a
	; frames for the longer way: distance * 256 / TEAM_FLY_SPEED, 3/4 of it
	ld hl, wObjects + OBJ_X
	add hl, bc
	ld de, wPlayer + OBJ_X
	call .get_way
	call .get_distance
	push af
	ld hl, wObjects + OBJ_Y
	add hl, bc
	ld de, wPlayer + OBJ_Y
	call .get_way
	call .get_distance
	pop de
	cp d
	jr nc, .got_longer
	ld a, d
.got_longer:
	ld h, a
	srl h
	srl h
	sub h
	jr nz, .got_time
	inc a
.got_time:
	ld [wKongTeamTimer], a
	ld hl, wObjects + OBJ_X
	add hl, bc
	ld de, wPlayer + OBJ_X
	call .get_speed
	ld a, l
	ld [wPlayer + OBJ_XVEL], a
	ld a, h
	ld [wPlayer + OBJ_XVEL + 1], a
	ld hl, wObjects + OBJ_Y
	add hl, bc
	ld de, wPlayer + OBJ_Y
	call .get_speed
	ld a, l
	ld [wPlayer + OBJ_YVEL], a
	ld a, h
	ld [wPlayer + OBJ_YVEL + 1], a
	kong_state Player_TeamFly
	kong_anim KANIM_TEAM_FLY | $80
	ret

; hl = speed for the way from [de] to [hl] in wKongTeamTimer frames
.get_speed:
	call .get_way
	ld a, h
	push af
	call .get_distance
	ld e, a
	push bc
	ld a, [wKongTeamTimer]
	ld b, a
	call Divide_E00_By_B
	pop bc
	pop af
	rlca
	ret nc
	jr .negate

; hl = [hl] - [de]
.get_way:
	push bc
	ld a, [de]
	ld c, a
	inc e
	ld a, [de]
	ld b, a
	ld a, [hli]
	ld h, [hl]
	sub c
	ld l, a
	ld a, h
	sbc a, b
	ld h, a
	pop bc
	ret

; a = |hl|, at most 255
.get_distance:
	bit 7, h
	call nz, .negate
	ld a, h
	or a
	ld a, l
	ret z
	ld a, $ff
	ret

.negate:
	xor a
	sub l
	ld l, a
	ld a, $00
	sbc a, h
	ld h, a
	ret


; hl = e * 256 / b
Divide_E00_By_B:
	ld h, e
	ld l, $00
	xor a
	ld d, 16
.bit:
	add hl, hl
	rla
	jr c, .take
	cp b
	jr c, .next
.take:
	sub b
	inc l
.next:
	dec d
	jr nz, .bit
	ret


Partner_Wait::
	ld hl, Player_TeamFly
	call Partner_CheckLeader
	jr z, .wait
	call Kong_EndTeam
	jp NextObject

.wait:
	call AnimateObject
	jp NextObject
