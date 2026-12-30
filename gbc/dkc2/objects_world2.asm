; Donkey Kong Country 2: the enemies and things of Crocodile Cauldron that
; World 1 does not have. As dkc2/objects_main.asm: speeds and distances are the
; GBA game's, handlers end in NextObject.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/levels.inc"

SECTION "DKC2 World 2 objects", ROMX, BANK[$8c]

; ---------------------------------------------------------------------------
; Helpers

; carry = the player stands on the object, which is a platform (its OBJ_Y is
; the top)
Dkc2_IsStoodOn:
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ret nc
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	ccf
	ret nc ; just jumping off
	ld de, wPlayer + OBJ_X
	field OBJ_X
	call Dkc2_Distance
	ret nc
	cp $18
	ret nc
	ld de, wPlayer + OBJ_Y
	field OBJ_Y
	call Dkc2_Distance
	ret nc
	cp $06
	ret

; Up and down by 3 pixels in 128 frames. GBA: SineOffset_Apply.
Dkc2_Sway:
	ld a, [wFrameCounter]
	and $07
	ret nz
	ld a, [wFrameCounter]
	rrca
	rrca
	rrca
	and $0f
	add a, LOW(.steps)
	ld l, a
	adc a, HIGH(.steps)
	sub l
	ld h, a
	ld a, [hl]
	or a
	ret z
	ld e, a
	rlca
	sbc a, a
	ld d, a
	field OBJ_Y
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
	ret

.steps:
	db 1, 1, 1, 0, 0, -1, -1, -1, -1, -1, -1, 0, 0, 1, 1, 1


; ---------------------------------------------------------------------------
; Klampon: walks like a Klomp. A jump on it defeats it and so does anything
; thrown; a roll or cartwheel ends in its teeth. GBA: contact group $55.

Dkc2_TouchKlampon::
	call Dkc2_IsHitForSure
	jp nz, Dkc2_HitByObject
	call Dkc2_GetPlayerHit
	cp HIT_ROLL
	jp nz, Dkc2_TouchSoftEnemy
	rst_farcall HurtPlayer
	ret

; Spiny: the other way round, a jump on it hurts. GBA: contact group $56.
Dkc2_TouchSpiny::
	call Dkc2_IsHitForSure
	jp nz, Dkc2_HitByObject
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	jp nz, Dkc2_TouchSoftEnemy
	call Dkc2_GetPlayerHit
	cp HIT_ROLL
	jp z, Dkc2_TouchSoftEnemy
	rst_farcall HurtPlayer
	ret


; ---------------------------------------------------------------------------
; Krockhead: a head in the lava to stand on.
; D2_A = 0: it stays under the Kong; if D2_B is not 0 it sinks now and then.
; D2_A = speed: throws the Kong up 16 frames after he lands on it.
; GBA: Krockhead_StateWait, _StateRise, _StateSurface, _StateSink, _StateHidden,
; _StateSnap.

DEF KROCKHEAD_WAIT   EQU 60
DEF KROCKHEAD_MOVE   EQU 43 ; frames of rising and sinking
DEF KROCKHEAD_HIDDEN EQU 40

Dkc2_Krockhead::
	field D2_A
	ld a, [hli]
	or [hl]
	jr nz, .snapper
	inc l
	ld a, [hl] ; D2_B
	or a
	jr z, .blink
	call Dkc2_Timer
	jr nz, .blink
	ld de, OBJGFX_KROCKHEAD_SINK
	call Dkc2_SetAnim
	set_byte D2_TIMER, KROCKHEAD_MOVE
	set_state Dkc2_KrockheadSink
	jr Dkc2_KrockheadFloat

.snapper:
	call Dkc2_IsStoodOn
	jr nc, .blink
	set_byte D2_TIMER, 16
	set_state Dkc2_KrockheadDip
	jr Dkc2_KrockheadFloat

.blink:
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	jr nz, Dkc2_KrockheadFloat
	call Random
	cp 4
	jr nc, Dkc2_KrockheadFloat
	ld de, OBJGFX_KROCKHEAD_BLINK
	call Dkc2_SetAnim
	field OBJ_ANIM_FLAGS
	set 7, [hl]
	; fallthrough

Dkc2_KrockheadFloat:
	rst_farcall Platform_Register
Dkc2_KrockheadDraw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; Under the Kong's weight 3 pixels down and up again, then it snaps.
Dkc2_KrockheadDip::
	call Dkc2_Timer
	jr z, .snap
	cp 8 + 1
	ld de, $0060
	jr nc, .got_speed
	ld de, -$0060
.got_speed:
	call Dkc2_SetYVel
	call ApplyVelocity
	jr Dkc2_KrockheadFloat

.snap:
	ld de, 0
	call Dkc2_SetYVel
	ld de, OBJGFX_KROCKHEAD_SNAP
	call Dkc2_SetAnim
	set_byte D2_TIMER, 45
	set_state Dkc2_KrockheadSnap
	call Dkc2_IsStoodOn
	jr nc, Dkc2_KrockheadFloat
	field D2_A
	ld a, [hli]
	ld e, a
	ld d, [hl]
	call Dkc2_LaunchPlayer
	jr Dkc2_KrockheadDraw

Dkc2_KrockheadSnap::
	call Dkc2_Timer
	jr nz, .float
	set_state Dkc2_Krockhead
.float:
	jr Dkc2_KrockheadFloat

Dkc2_KrockheadSink::
	call Dkc2_Timer
	jr z, .hide
	cp KROCKHEAD_MOVE / 2
	jr nc, Dkc2_KrockheadFloat
	jr Dkc2_KrockheadDraw

.hide:
	field OBJ_FLAGS
	res 4, [hl]
	set_byte D2_TIMER, KROCKHEAD_HIDDEN
	set_state Dkc2_KrockheadHidden
	jp Dkc2_KrockheadDraw

Dkc2_KrockheadHidden::
	call Dkc2_Timer
	jr nz, .leave
	field OBJ_FLAGS
	set 4, [hl]
	ld de, OBJGFX_KROCKHEAD_RISE
	call Dkc2_SetAnim
	set_byte D2_TIMER, KROCKHEAD_MOVE
	set_state Dkc2_KrockheadRise
.leave:
	call DespawnIfOutOfRange
	jp NextObject

Dkc2_KrockheadRise::
	call Dkc2_Timer
	jr z, .wait
	cp KROCKHEAD_MOVE / 2
	jp c, Dkc2_KrockheadFloat
	jp Dkc2_KrockheadDraw

.wait:
	set_byte D2_TIMER, KROCKHEAD_WAIT
	set_state Dkc2_Krockhead
	jp Dkc2_KrockheadFloat

; Throws the player up with speed de.
Dkc2_LaunchPlayer:
	push de
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	jr nz, .animal
	rst_farcall Kong_Bounce
.animal:
	ld hl, wPlayer + OBJ_CONTACT
	ld a, [hl]
	and ~$05
	ld [hl], a
	pop de
	ld hl, wPlayer + OBJ_YVEL
	xor a
	sub e
	ld [hli], a
	ld a, 0
	sbc a, d
	ld [hl], a
	ld a, $0e ; as a tire of the first game
	ld [wSFXQueue + 1], a
	ret


; ---------------------------------------------------------------------------
; Steam: carries balloons. No harm in it. 100 pixels high, that is 14 of the 40
; sprites there can be: its two halves are shown in turn, which also lets
; what is behind it shine through.
Dkc2_Steam::
	ld a, [wFrameCounter]
	ld e, a
	rrca
	rrca
	and $0e ; one picture for 8 frames
	add a, a
	ld d, a
	ld a, e
	add a, a
	and $02
	or d
	add a, LOW(.frames)
	ld l, a
	adc a, HIGH(.frames)
	sub l
	ld h, a
	ld a, [hli]
	ld d, [hl]
	field OBJ_FRAME
	ld [hli], a
	ld [hl], d
	call DespawnIfOutOfRange
	jp NextObject

.frames:
	steam_frames

; Hot-air balloon: rises over steam and sinks elsewhere, slower while it moves
; sideways. A Kong at its edge who walks on stays there and pushes it along.
; GBA: HotAirBalloon_StateFloat, _DriftLeft, _DriftRight (from the Kongs' code).
DEF BALLOON_EDGE EQU 4
DEF STEAM_HEIGHT EQU 100

Dkc2_Balloon::
	ld de, 0
	call Dkc2_SetTargetXVel
	call Dkc2_IsStoodOn
	jr nc, .got_drift
	ldh a, [hJoyHeld]
	bit 5, a
	jr nz, .left
	bit 4, a
	jr z, .got_drift
	; right: is he at the right edge?
	call Dkc2_GetX
	ld hl, BALLOON_EDGE
	add hl, de
	ld a, [wPlayer + OBJ_X]
	sub l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, h
	jr c, .got_drift
	ld de, $00d0
	jr .drift

.left:
	call Dkc2_GetX
	ld hl, -BALLOON_EDGE
	add hl, de
	ld a, [wPlayer + OBJ_X]
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	ld d, a
	ld a, l
	sub e
	ld a, h
	sbc a, d
	jr c, .got_drift
	ld de, -$00d0
.drift:
	; hl = where the Kong stays
	ld a, l
	ld [wPlayer + OBJ_X], a
	ld a, h
	ld [wPlayer + OBJ_X + 1], a
	xor a
	ld hl, wPlayer + OBJ_XVEL
	ld [hli], a
	ld [hl], a
	call Dkc2_SetTargetXVel
.got_drift:
	call Dkc2_IsOverSteam
	ld de, -$0040
	jr c, .got_y
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	ld de, $0060
	jr z, .got_y
	ld de, $0030
.got_y:
	field OBJ_TARGET_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	call ApplyVelocity
	call UpdateVelocity
	rst_farcall Platform_Register
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; carry = the balloon touches the steam of a jet that is there
Dkc2_IsOverSteam:
	field OBJ_X
	ld a, [hli]
	ldh [hTempX], a
	ld a, [hl]
	ldh [hTempX + 1], a
	field OBJ_Y
	ld a, [hli]
	ldh [hTempY], a
	ld a, [hl]
	ldh [hTempY + 1], a
	push bc
	ld bc, $0040
.next:
	field OBJ_KIND
	ld a, [hl]
	cp KIND_STEAM
	jr nz, .advance
	field OBJ_FLAGS
	bit 0, [hl]
	jr z, .advance
	; 0 to 39 = less than 20 pixels aside
	field OBJ_X
	ldh a, [hTempX]
	add a, 20
	ld e, a
	ldh a, [hTempX + 1]
	adc a, 0
	ld d, a
	ld a, e
	sub [hl]
	ld e, a
	inc l
	ld a, d
	sbc a, [hl]
	jr nz, .advance
	ld a, e
	cp 40
	jr nc, .advance
	; its box is 16 pixels high, the steam STEAM_HEIGHT
	field OBJ_Y
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld hl, hTempY
	ld a, e
	sub [hl]
	ld e, a
	inc l
	ld a, d
	sbc a, [hl]
	jr nz, .advance
	ld a, e
	cp STEAM_HEIGHT + 16
	jr c, .found
.advance:
	ld a, c
	add a, $40
	ld c, a
	jr nc, .next
	inc b
	bit 3, b
	jr z, .next
	or a
.found:
	pop bc
	ret


; ---------------------------------------------------------------------------
; Puftup: no Kong on foot can defeat it. D2_A = not 0 while it floats at the
; surface.
; GBA: Puftup_StateIdle, _StateSwimNoBob, _StateRise, _StateFloatAtTop.

; stays where it is
Dkc2_Puftup::
	call Dkc2_Sway
Dkc2_PuftupDraw:
	rst_farcall Water_KeepFishBelow
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; up and down between the ends of its range, large on the way up
Dkc2_PuftupPatrol::
	field OBJ_TARGET_YVEL + 1
	ld a, [hl]
	push af
	call TurnAtRangeLimit
	call UpdateVelocity
	call ApplyVelocity
	pop af
	field OBJ_TARGET_YVEL + 1
	ld e, a
	ld a, [hl]
	xor e
	rlca
	jr nc, Dkc2_PuftupDraw
	bit 7, [hl]
	ld de, OBJGFX_PUFTUP_INFLATE
	jr nz, .got_anim
	ld de, OBJGFX_PUFTUP_DEFLATE
.got_anim:
	call Dkc2_SetAnim
	jr Dkc2_PuftupDraw

; swims to and fro and is large one way: D2_B = 1 to the right, 0 to the left
Dkc2_PuftupSwims::
	field OBJ_TARGET_XVEL + 1
	ld a, [hl]
	push af
	call Dkc2_Fly
	pop af
	field OBJ_TARGET_XVEL + 1
	xor [hl]
	rlca
	jr nc, Dkc2_PuftupDraw
	; it has turned
	bit 7, [hl]
	ld de, $0100                    ; d = 1: to the right; e = attribute, the pictures look to the right
	jr z, .got_way
	ld de, $0020
.got_way:
	field OBJ_OAM_ATTR
	ld a, [hl]
	and ~$20
	or e
	ld [hl], a
	field D2_B
	ld a, [hl]
	cp d
	ld de, OBJGFX_PUFTUP_INFLATE
	jr z, .got_anim
	ld de, OBJGFX_PUFTUP_DEFLATE
.got_anim:
	call Dkc2_SetAnim
	jr Dkc2_PuftupDraw

; comes up from the deep, large for 200 frames
Dkc2_PuftupRise::
	call Dkc2_Timer
	jr z, .is_small
	dec a
	jr nz, .is_small
	ld de, OBJGFX_PUFTUP_DEFLATE
	call Dkc2_SetAnim
.is_small:
	; how far below the surface?
	ld hl, wWaterY
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_Y
	ld a, [hli]
	sub e
	ld e, a
	ld a, [hl]
	sbc a, d
	jr c, .float
	jr nz, .rise
	ld a, e
	cp 36
	jr c, .float
	cp 48
	jr nc, .rise
	field D2_A
	ld a, [hl]
	or a
	jr nz, .sway
.rise:
	set_byte D2_A, 0
	set_word OBJ_TARGET_YVEL, -$00c0
	set_byte OBJ_YACCEL, 2
	call UpdateVelocity
	call ApplyVelocity
	jp Dkc2_PuftupDraw

.float:
	set_byte D2_A, 1
	ld de, 0
	call Dkc2_SetYVel
.sway:
	call Dkc2_Sway
	jp Dkc2_PuftupDraw

Dkc2_TouchPuftup::
	call Dkc2_TouchSpikyEnemy
	field OBJ_COLLISION
	ld a, [hl]
	or a
	ret nz
	; beaten: it shoots away from the player
	call Dkc2_GetX
	ld a, [wPlayer + OBJ_X]
	sub e
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, d
	ld de, $0600
	jr c, .got_speed
	ld de, -$0600
.got_speed:
	call Dkc2_SetXVel
	set_word OBJ_YVEL, -$0200
	set_byte OBJ_YACCEL, $10
	ret


; ---------------------------------------------------------------------------
; Krook: throws a hook that comes back to him.
; D2_A = how far, D2_A + 1 = 0: stands and looks one way, 1: walks and looks
; both ways; D2_B = frames he aims before that, D2_B + 1 = pause after it.
; GBA: Krook_StateStand, _StateWalk, _StateAim, _StateThrow, _StateWaitForHook,
; _StateCatch.

Dkc2_Krook::
	rst_farcall Dkc2_LoadGreenSkin
	field KROOK_WALKS
	ld a, [hl]
	or a
	jr z, .look
	call Dkc2_Patrol
.look:
	field KROOK_PAUSE
	ld a, [hl]
	or a
	jr z, .no_pause
	dec [hl]
	jr .draw

.no_pause:
	call Dkc2_KrookSees
	jr nc, .draw
	field KROOK_AIM
	ld a, [hl]
	inc a
	field D2_TIMER
	ld [hl], a
	set_state Dkc2_KrookAim
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; carry = the player is in reach; one who walks has turned to him
Dkc2_KrookSees:
	call Dkc2_IsOnScreen
	ret nc
	; 40 pixels up, one who walks looks 80 down
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	add a, 40
	ld e, a
	ld a, [wPlayer + OBJ_Y + 1]
	adc a, 0
	ld d, a
	ld a, e
	sub [hl]
	ld e, a
	inc l
	ld a, d
	sbc a, [hl]
	jr nz, .no
	field KROOK_WALKS
	ld a, [hl]
	or a
	ld a, 40 + 40
	jr z, .got_depth
	ld a, 40 + 80
.got_depth:
	ld d, a
	ld a, e
	cp d
	jr nc, .no
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	jr nz, .no ; still turning
	field KROOK_WALKS
	ld a, [hl]
	or a
	jr nz, .turn
	; on the side he looks to?
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	inc l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	rra
	rra
	ld e, a
	field OBJ_OAM_ATTR
	ld a, [hl]
	xor e
	and $20
	ret nz
	scf
	ret

.turn:
	call Dkc2_FacePlayer
	scf
	ret

.no:
	or a
	ret

Dkc2_KrookAim::
	call Dkc2_Timer
	jr nz, .draw
	ld de, OBJGFX_KROOK_THROW
	call Dkc2_SetAnim
	set_byte D2_TIMER, 40
	set_state Dkc2_KrookThrow
.draw:
	call AnimateObject
	jp NextObject

Dkc2_KrookThrow::
	call Dkc2_Timer
	jr nz, .draw
	ld a, [wObjectFreeCount]
	or a
	jr z, .draw
	call Dkc2_KrookThrowHook
	ld de, OBJGFX_KROOK_EMPTY
	call Dkc2_SetAnim
	set_byte D2_TIMER, 150
	set_state Dkc2_KrookEmpty
.draw:
	call AnimateObject
	jp NextObject

; Waits for the hook, which ends this; the time is for one that is lost.
Dkc2_KrookEmpty::
	call Dkc2_Timer
	call z, Dkc2_KrookCatch
	call AnimateObject
	jp NextObject

Dkc2_KrookCatch:
	ld de, OBJGFX_KROOK_CATCH
	call Dkc2_SetAnim
	set_byte D2_TIMER, 15
	set_state Dkc2_KrookCatches
	ret

Dkc2_KrookCatches::
	call Dkc2_Timer
	jr nz, .draw
	set_byte KROOK_PAUSE, 120
	field KROOK_WALKS
	ld a, [hl]
	or a
	jr nz, .walk
	ld de, OBJGFX_KROOK_STAND
	call Dkc2_SetAnim
	jr .got_anim

.walk:
	call Dkc2_KrookTurnBack
	xor a
	call Dkc2_SetClassAnim
.got_anim:
	set_state Dkc2_Krook
.draw:
	call AnimateObject
	jp NextObject

; he may have turned to the player: looks where he walks to again
Dkc2_KrookTurnBack:
	field OBJ_TARGET_XVEL + 1
	ld a, [hl]
	rra
	rra
	and $20
	ld e, a
	field OBJ_OAM_ATTR
	ld a, [hl]
	and ~$20
	or e
	ld [hl], a
	ret

; bc = Krook, one slot is free
Dkc2_KrookThrowHook:
	field KROOK_RANGE
	ld a, [hl]
	sub 36 ; the way it needs to stop from $0300 with $20
	jr nc, .got_way
	xor a
.got_way:
	; frames at 3 pixels each
	ld e, -1
.divide:
	inc e
	sub 3
	jr nc, .divide
	push de
	push bc
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $20
	push af
	rst_farcall SaveObjectPosition
	call AllocObject
	ld hl, ObjInit_KrookHook
	call InitObject
	rst_farcall MoveObjectToSavedPosition
	pop af
	field OBJ_OAM_ATTR
	ld e, a
	ld a, [hl]
	and ~$20
	or e
	ld [hl], a
	pop de
	field HOOK_OWNER
	ld [hl], e
	inc l
	ld [hl], d
	pop de
	field D2_TIMER
	ld [hl], e
	ld de, $0300
	call Dkc2_SpeedForward
	call Dkc2_SetXVel
	; 14 pixels in front of him, 11 up
	ld de, 14
	call Dkc2_SpeedForward
	field OBJ_X
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
	field OBJ_Y
	ld a, [hl]
	sub 11
	ld [hli], a
	jr nc, .end
	dec [hl]
.end:
	field HOOK_OWNER
	ld a, [hli]
	ld b, [hl]
	ld c, a
	ret

DEF HOOK_OWNER EQU D2_A ; (word) his slot

ObjInit_KrookHook:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KrookHook
	obj_touch Dkc2_TouchKrookHook
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_word OBJ_ANIM, OBJGFX_KROOKHOOK_FLY
	obj_byte OBJ_PALETTE, OBJGFX_KROOKHOOK_PAL
	obj_byte OBJ_HITBOX, HITBOX_DKC2_KROOKHOOK
	obj_word OBJ_XACCEL, $0020
	obj_end

; D2_TIMER frames at full speed, then it is pulled back until it is with him
Dkc2_KrookHook::
	call Dkc2_Timer
	jr nz, .move
	; from now on towards him
	field OBJ_OAM_ATTR
	bit 5, [hl]
	ld de, -$0300
	jr z, .got_speed
	ld de, $0300
.got_speed:
	call Dkc2_SetTargetXVel
	call UpdateVelocity
.move:
	call ApplyVelocity
	; is he still waiting?
	field HOOK_OWNER
	ld a, [hli]
	ld d, [hl]
	ld e, a
	push bc
	ld b, d
	ld c, e
	field OBJ_HANDLER
	ld a, [hli]
	cp LOW(Dkc2_KrookEmpty)
	jr nz, .lost
	ld a, [hl]
	cp HIGH(Dkc2_KrookEmpty)
	jr nz, .lost
	field OBJ_X
	ld a, [hli]
	ld d, [hl]
	ld e, a
	pop bc
	; back behind his hand?
	field OBJ_XVEL + 1
	ld a, [hl]
	field OBJ_OAM_ATTR
	bit 5, [hl]
	jr nz, .thrown_left
	rlca
	jr nc, .draw ; still on its way out
	field OBJ_X
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	jr nc, .draw
	jr .caught

.thrown_left:
	rlca
	jr c, .draw
	field OBJ_X
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	jr c, .draw
.caught:
	push bc
	field HOOK_OWNER
	ld a, [hli]
	ld b, [hl]
	ld c, a
	call Dkc2_KrookCatch
	pop bc
	call DeleteObject
	jp NextObject

.lost:
	pop bc
	ld hl, ObjInit_KrookHook_Falls
	call ApplyObjInit
.draw:
	call AnimateObject
	jp NextObject

ObjInit_KrookHook_Falls:
	obj_handler Obj_MoveAndAnimate
	obj_byte OBJ_COLLISION, $00
	obj_word OBJ_XVEL, 0
	obj_word OBJ_TARGET_XVEL, 0
	obj_word OBJ_YACCEL, $0028
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_end

; Hurts; something thrown at it sends it back.
Dkc2_TouchKrookHook::
	call Dkc2_IsHitForSure
	jr nz, .turn
	rst_farcall HurtPlayer
	ret

.turn:
	set_byte D2_TIMER, 0
	ret


; ---------------------------------------------------------------------------
; Kannon: shoots by the clock, whether somebody is there or not.
; D2_B = its waits (Dkc2_Kannon_*), KANNON_SHOTS = KANNON_*.
; GBA: Kannon_StateRun..., gKannonPatternA to F, gKannonShotsA to C.
DEF KANNON_BALLS   EQU 0
DEF KANNON_BARRELS EQU 1 ; bit 0
DEF KANNON_UP      EQU 2 ; bit 1
DEF KANNON_IN_TURN EQU 4 ; bit 2: every second ball is slow; bit 3: the next is

; frames from one shot to the next, $00 and a pointer: go on there
MACRO kannon_loop
	db $00
	dw \1
ENDM
Dkc2_Kannon_Single:: ; one
	db 105
.next:
	db 244
	kannon_loop .next
Dkc2_Kannon_Quick:: ; one, sooner
	db 45
.next:
	db 124
	kannon_loop .next
Dkc2_Kannon_Three:: ; three quickly
	db 45
.next:
	db 38, 38, 124
	kannon_loop .next

DEF KANNON_FIRE EQU 10 ; frames until the shot leaves

Dkc2_Kannon::
	call Dkc2_Timer
	jr nz, .draw
	field KANNON_SHOTS
	bit 1, [hl]
	ld de, OBJGFX_KANNON_FIRE
	jr z, .got_anim
	ld de, OBJGFX_KANNON_FIREUP
.got_anim:
	call Dkc2_SetAnim
	set_byte D2_TIMER, KANNON_FIRE
	set_state Dkc2_KannonFire
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

Dkc2_KannonFire::
	call Dkc2_Timer
	jr nz, .draw
	ld a, [wObjectFreeCount]
	cp 2
	call nc, Dkc2_KannonShoot
	field KANNON_SHOTS
	bit 2, [hl]
	jr z, .same_speed
	ld a, [hl]
	xor $08
	ld [hl], a
.same_speed:
	; next wait
	field D2_B
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld a, [de]
	inc de
	or a
	jr nz, .got_wait
	ld a, [de]
	ld l, a
	inc de
	ld a, [de]
	ld d, a
	ld e, l
	ld a, [de]
	inc de
.got_wait:
	push af
	field D2_B
	ld a, e
	ld [hli], a
	ld [hl], d
	pop af
	sub KANNON_FIRE
	field D2_TIMER
	ld [hl], a
	set_state Dkc2_Kannon
.draw:
	call AnimateObject
	jp NextObject

; two slots are free
Dkc2_KannonShoot:
	call Dkc2_IsOnScreen
	jr nc, .silent
	ld a, $38 ; the first game's barrel cannon
	ld [wSFXQueue + 3], a
.silent:
	field KANNON_SHOTS
	ld a, [hl]
	push af
	push bc
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $20
	push af
	rst_farcall SaveObjectPosition
	field KANNON_SHOTS
	ld e, [hl]
	push de
	call AllocObject
	pop de
	ld hl, ObjInit_KannonBall
	bit 0, e
	jr z, .got_list
	ld hl, ObjInit_KannonBarrel
.got_list:
	call InitObject
	rst_farcall MoveObjectToSavedPosition
	pop af
	field OBJ_OAM_ATTR
	ld e, a
	ld a, [hl]
	and ~$20
	or e
	ld [hl], a
	pop de
	pop af
	push de
	bit 1, a
	jr nz, .up
	ld de, $0200
	bit 3, a
	jr z, .got_speed
	ld de, $00c0
.got_speed:
	call Dkc2_SpeedForward
	call Dkc2_SetXVel
	ld de, 8
	call Dkc2_SpeedForward
	ld a, 16
	jr .place

.up:
	ld de, -$0300
	call Dkc2_SetYVel
	ld de, 0
	ld a, 24
.place:
	push af
	field OBJ_X
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
	pop af
	ld e, a
	field OBJ_Y
	ld a, [hl]
	sub e
	ld [hli], a
	jr nc, .end
	dec [hl]
.end:
	pop bc
	ret

ObjInit_KannonBall:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KannonShot
	obj_touch Dkc2_TouchKannonBall
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_word OBJ_ANIM, OBJGFX_KANNONBALL_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_KANNONBALL_PAL
	obj_byte OBJ_HITBOX, HITBOX_DKC2_KANNONSHOT
	obj_end

ObjInit_KannonBarrel:
	obj_include ObjInit_KannonBall
	obj_touch Dkc2_TouchKannonBarrel
	obj_word OBJ_ANIM, OBJGFX_KANNONBARREL_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_KANNONBARREL_PAL
	obj_end

; Flies straight on. Barrels break on walls, balls bounce off and fall.
Dkc2_KannonShot::
	call ApplyVelocity
	field OBJ_CONTACT
	ld [hl], 0
	rst_farcall CollideWithTerrain
	field OBJ_PALETTE
	ld a, [hl]
	cp OBJGFX_KANNONBALL_PAL
	call z, Dkc2_CheckWallContact
	field OBJ_CONTACT
	bit 1, [hl]
	jr nz, .wall
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

.wall:
	call Dkc2_KannonShotEnds
	jp NextObject

; A ball falls, a barrel breaks.
Dkc2_KannonShotEnds:
	field OBJ_PALETTE
	ld a, [hl]
	cp OBJGFX_KANNONBALL_PAL
	jr z, .ball
	rst_farcall SpawnBarrelDebris
	ld a, $12
	ld [wSFXQueue + 3], a
	jp DeleteObject

.ball:
	ld hl, ObjInit_KannonBall_Falls
	jp ApplyObjInit

ObjInit_KannonBall_Falls:
	obj_include ObjInit_KrookHook_Falls
	obj_word OBJ_YVEL, -$0100
	obj_end

; Like a soft enemy.
Dkc2_TouchKannonBarrel::
	call Dkc2_IsHitForSure
	jr nz, .hit
	call Dkc2_CheckAttack
	ret nc
	rst_farcall BouncePlayer
	jr Dkc2_KannonShotEnds

.hit:
	call Dkc2_UseUpObject
	jr Dkc2_KannonShotEnds

Dkc2_TouchKannonBall::
	call Dkc2_IsHitForSure
	jr nz, Dkc2_KannonShotEnds
	rst_farcall HurtPlayer
	ret


; ---------------------------------------------------------------------------
; Mini-Necky, with the first game's pictures: flies in from the player's side
; of the screen's edge, hovers, backs off and swoops.
; GBA: MiniNecky_StateFlyIn, _StateHover, _StateBackUp, _StateSwoop. It starts
; $5400 / 256 = 84 pixels further back there, which is over the edge here too.

Dkc2_MiniNecky::
	; the player is past it already?
	call Dkc2_NeckyAhead
	jr c, .fly_in
	call DeleteObject
	jp NextObject

.fly_in:
	; starts behind its place, comes back to it
	ld de, -NECKY_WAY
	call Dkc2_NeckyMoveX
	ld de, $0200
	call Dkc2_SpeedForward
	call Dkc2_SetXVel
	ld de, 0
	call Dkc2_SetTargetXVel
	set_byte OBJ_XACCEL, 0
	set_byte D2_TIMER, NECKY_FLY
	set_state Dkc2_NeckyFlyIn
	jr Dkc2_NeckyDraw

DEF NECKY_FLY  EQU 10                       ; frames at $0200
DEF NECKY_WAY  EQU NECKY_FLY * 2 + 64       ; then it slows down by 8 a frame

Dkc2_NeckyFlyIn::
	call Dkc2_Timer
	jr nz, .move
	set_byte OBJ_XACCEL, 8
.move:
	call ApplyVelocity
	call UpdateVelocity
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	jr nz, Dkc2_NeckyDraw
	field D2_A
	ld a, [hl]
	field D2_TIMER
	ld [hl], a
	set_state Dkc2_NeckyHover
	jr Dkc2_NeckyDraw

Dkc2_NeckyHover::
	call Dkc2_Timer
	jr nz, Dkc2_NeckyDraw
	ld de, -$0100
	call Dkc2_SpeedForward
	call Dkc2_SetXVel
	ld de, 0
	call Dkc2_SetTargetXVel
	set_state Dkc2_NeckyBackUp
Dkc2_NeckyDraw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

Dkc2_NeckyBackUp::
	call ApplyVelocity
	call UpdateVelocity
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	jr nz, Dkc2_NeckyDraw
	ld de, $0400
	call Dkc2_SpeedForward
	call Dkc2_SetTargetXVel
	set_byte OBJ_XACCEL, $1b
	set_word OBJ_YVEL, $0200
	set_word OBJ_TARGET_YVEL, -$0080
	set_byte OBJ_YACCEL, $0a
	set_state Dkc2_NeckySwoop
	jr Dkc2_NeckyDraw

Dkc2_NeckySwoop::
	call ApplyVelocity
	call UpdateVelocity
	jr Dkc2_NeckyDraw

; X plus de, in the direction it looks to
Dkc2_NeckyMoveX:
	call Dkc2_SpeedForward
	field OBJ_X
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
	ret

; carry = the player is on the side it looks to
Dkc2_NeckyAhead:
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	inc l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	rra
	rra
	field OBJ_OAM_ATTR
	xor [hl]
	and $20
	ret nz
	scf
	ret


; ---------------------------------------------------------------------------
; Clapper: a seal. When a Kong jumps on him he throws him up and blows the
; water cool for D2_A frames (levels_water.asm, wWaterCool).
; D2_B = 0: throws to the left, 1: to the right.
; GBA: Clapper_StateIdle, _StateHit, _StateFreezeWater, _StateRecover; contact
; groups $4B and $4C.

DEF CLAPPER_GRAVITY EQU 50

Dkc2_Clapper::
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	jr nz, .draw
	call Random
	cp 2
	jr nc, .draw
	ld de, OBJGFX_CLAPPER_CLAP
	call Dkc2_SetAnim
	field OBJ_ANIM_FLAGS
	set 7, [hl]
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

Dkc2_TouchClapper::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	call Dkc2_GetPlayerHit
	cp HIT_STOMP
	ret nz
	knock_player $00c0, -$0450
	; the GBA's gravity for it: 52 frames in the air, so that he comes down on ice and not in the water
	ld hl, wPlayer + OBJ_YACCEL
	ld a, CLAPPER_GRAVITY
	ld [hli], a
	ld [hl], $00
	field D2_B
	bit 0, [hl]
	ld de, $00c0
	jr nz, .got_side
	ld de, -$00c0
.got_side:
	ld hl, wPlayer + OBJ_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	; also with a direction held
	ld hl, wPlayer + OBJ_TARGET_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	set_byte OBJ_COLLISION, 0
	ld de, OBJGFX_CLAPPER_HIT
	call Dkc2_SetAnim
	set_byte D2_TIMER, 40
	set_state Dkc2_ClapperHit
	ret

Dkc2_ClapperHit::
	call Dkc2_Timer
	jr nz, .draw
	field D2_A
	ld a, [hli]
	ld d, [hl]
	ld hl, wWaterCool
	ld [hli], a
	ld [hl], d
	ld de, OBJGFX_CLAPPER_BLOW
	call Dkc2_SetAnim
	set_byte D2_TIMER, 28
	set_state Dkc2_ClapperBlow
.draw:
	call AnimateObject
	jp NextObject

Dkc2_ClapperBlow::
	call Dkc2_Timer
	jr nz, .draw
	ld de, OBJGFX_CLAPPER_RECOVER
	call Dkc2_SetAnim
	field OBJ_ANIM_FLAGS
	set 7, [hl]
	set_byte OBJ_COLLISION, $04
	set_state Dkc2_Clapper
.draw:
	call AnimateObject
	jp NextObject


; ---------------------------------------------------------------------------
; Barrel cannon for one of the Kongs only: KONGBARREL_DIXIE = 1 for
; Dixie, 0 for Diddy. Else as BarrelCannon_Touch in bank $09, which goes on in
; that bank and cannot be called.

Dkc2_TouchKongBarrel::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	field KONGBARREL_DIXIE
	ld a, [wKongs]
	xor [hl]
	rrca
	ret c
; The player gets into barrel cannon bc, which goes on in bank $08.
Dkc2_EnterCannon::
	ld a, $5e
	ld [wSFXQueue + 3], a
	field OBJ_HANDLER
	ld [hl], LOW(BarrelCannon_Loaded)
	inc l
	ld [hl], HIGH(BarrelCannon_Loaded)
	set_byte OBJ_COLLISION, $00
	set_byte OBJ_ANIM_WORD + 1, $0a
	ld hl, wPlayer + OBJ_FLAGS
	res 4, [hl]
	ld hl, wPlayer + OBJ_HANDLER
	ld [hl], LOW(Player_InBarrelCannon)
	inc l
	ld [hl], HIGH(Player_InBarrelCannon)
	rst_farcall Player_DropCarried
	ld a, $05
	ld [wPlayer + PLAYER_HOLD_KIND], a
	ld hl, wPlayer + PLAYER_HELD_OBJECT
	ld a, c
	ld [hli], a
	ld [hl], b
	ld hl, wPlayer + PLAYER_STATE
	set 0, [hl]
	set 2, [hl]
	field CANNON_CAMERA
	ld a, [hli]
	ld [wCameraPlayerX], a
	ld a, [hli]
	ld [wCameraPlayerY], a
	ret
