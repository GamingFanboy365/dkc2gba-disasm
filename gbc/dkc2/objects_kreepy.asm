; Donkey Kong Country 2: Kreepy Krow, the boss of World 5.
;
; He calls Mini-Neckies. All but one are ghosts; the one that is not leaves a
; barrel where it is beaten, and that thrown at him counts. Before he calls the
; next ones he sweeps over the ground twice, then the barrel breaks. After a hit
; he flies up to the next nest, hooks come down, and the player follows him
; through his eggs. The third hit is the last one.
; GBA: gKreepyKrowPhases, KreepyKrow_State*, MiniNecky_*, BossHook_*. Speeds and
; times are the GBA's. "view" marks what is changed for a picture of 160 x 144
; pixels, which shows 87 of them above the feet of a Kong.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"

; Fields. $06-$0a are for the terrain, which he does not touch.
DEF KK_TO_X   EQU $06 ; (word) end of the line he flies along
DEF KK_TO_Y   EQU $08 ; (word)
DEF KK_RATIO  EQU $0a ; shorter / longer axis of the line, * 256
DEF KK_STEP   EQU $2e ; (word) in Kreepy_Pattern
DEF KK_LOOP   EQU $30 ; (word) the last Wait
                      ; $32: D2_TIMER
DEF KK_NEW    EQU $33 ; not 0: first frame of the state
DEF KK_STATE  EQU $34 ; (word) routine
DEF KK_SPEED  EQU $36 ; (word) along the longer axis
DEF KK_MAX    EQU $38 ; / 16
DEF KK_DIR    EQU $39 ; bit 0 to the left, 1 up, 2 the Y axis is the longer
DEF KK_SIDE   EQU $3a ; of the next egg
DEF KK_SAFE   EQU $3b ; frames he still flickers and hurts nobody
DEF KK_PIT    EQU $3c ; nests the player has been in: what is under the last one is a pit

DEF KK_ACCEL  EQU $20

; of his Mini-Neckies
DEF NECKY_BARREL EQU D2_B ; 1: has the barrel

SECTION "DKC2 Kreepy Krow", ROMX, BANK[$c2]

; ---------------------------------------------------------------------------
; What he does: state, two numbers. Idle goes back to the last Wait, a hit on
; to the step behind the next Idle.
MACRO kk ; state, first number, second number
	dw \1
	IF _NARG > 1
		dw \2
	ELSE
		dw 0
	ENDC
	IF _NARG > 2
		dw \3
	ELSE
		dw 0
	ENDC
ENDM
DEF KK_STEP_SIZE EQU 6

; the places to hover at and to sweep between. view: 235 and 15 on the GBA
DEF KK_RIGHT EQU 200
DEF KK_LEFT  EQU 50

; Neckies from both sides in turn: how many, which one has the barrel, frames
; between them
MACRO kk_neckies
	FOR I, 1, (\1) + 1
		kk Kreepy_CallNecky, (I - 1) & 1, I == (\2)
		IF I == (\1)
			kk Kreepy_Hover, 230
		ELSE
			kk Kreepy_Hover, \3
		ENDC
	ENDR
	kk Kreepy_Laugh
ENDM
; Down, along the ground, up at the other end; and back. to the right first if
; the first number is 0; Y of the ground, of his place
MACRO kk_sweeps
	IF (\1)
		DEF KK_A EQUS "15"
		DEF KK_B EQUS "235"
	ELSE
		DEF KK_A EQUS "235"
		DEF KK_B EQUS "15"
	ENDC
	kk Kreepy_Fly, KK_A, \2
	kk Kreepy_Fly, KK_B, \2
	kk Kreepy_Fly, KK_B, \3
	kk Kreepy_Turn
	kk Kreepy_Fly, KK_B, \2
	kk Kreepy_Fly, KK_A, \2
	kk Kreepy_Fly, KK_A, \3
	PURGE KK_A, KK_B
ENDM

; view: 2080, 1150 and 50 on the GBA
DEF KK_Y_1 EQU 2122
DEF KK_Y_2 EQU 1166
DEF KK_Y_3 EQU 94

Kreepy_Pattern:
	kk Kreepy_Speed, $0180
	kk Kreepy_Fly, 150, KK_Y_1
	kk Kreepy_Laugh
	kk Kreepy_Turn
	kk Kreepy_Wait
	kk Kreepy_Fly, KK_RIGHT, KK_Y_1
	kk Kreepy_Turn
	kk Kreepy_Laugh
	kk_neckies 4, 4, 120
	kk_sweeps 0, 2180, KK_Y_1
	kk Kreepy_Turn
	kk Kreepy_BreakBarrels
	kk Kreepy_Laugh
	kk Kreepy_Fly, KK_LEFT, KK_Y_1
	kk Kreepy_Turn
	kk Kreepy_Laugh
	kk_neckies 4, 4, 120
	kk_sweeps 1, 2180, KK_Y_1
	kk Kreepy_Turn
	kk Kreepy_BreakBarrels
	kk Kreepy_Laugh
	kk Kreepy_Idle

	kk Kreepy_KnockedBack
	kk Kreepy_LowerHooks, 1
	kk Kreepy_Speed, $0380
	; view: at 130 on the GBA, then to this side. Here that is in the way of who is
	; shot up from the barrel under the nest
	kk Kreepy_Fly, KK_RIGHT, KK_Y_2
	kk Kreepy_Eggs, Kreepy_EggsFromAbove
	kk Kreepy_RemoveHooks, 1
	kk Kreepy_Speed, $01c0
	kk Kreepy_Wait
	kk Kreepy_Laugh
	kk Kreepy_Turn
	kk Kreepy_Laugh
	kk_neckies 6, 5, 90
	kk_sweeps 0, 1220, KK_Y_2
	kk Kreepy_BreakBarrels
	kk Kreepy_Turn
	kk Kreepy_Fly, 130, KK_Y_2
	kk Kreepy_Laugh
	kk Kreepy_Fly, KK_LEFT, KK_Y_2
	kk Kreepy_Turn
	kk Kreepy_Laugh
	kk_neckies 6, 5, 90
	kk_sweeps 1, 1220, KK_Y_2
	kk Kreepy_BreakBarrels
	kk Kreepy_Turn
	kk Kreepy_Fly, 130, KK_Y_2
	kk Kreepy_Idle

	kk Kreepy_KnockedBack
	kk Kreepy_LowerHooks, 2
	kk Kreepy_Speed, $0380
	kk Kreepy_Fly, KK_LEFT, KK_Y_3
	kk Kreepy_Eggs, Kreepy_EggsAllRound
	kk Kreepy_RemoveHooks, 2
	kk Kreepy_Speed, $0280
	kk Kreepy_Wait
	kk Kreepy_Laugh
	kk Kreepy_Turn
	kk Kreepy_Laugh
	kk_neckies 6, 5, 60
	kk_sweeps 1, 160, KK_Y_3
	kk Kreepy_BreakBarrels
	kk Kreepy_Turn
	kk Kreepy_Fly, 130, KK_Y_3
	kk Kreepy_Laugh
	kk Kreepy_Fly, KK_RIGHT, KK_Y_3
	kk Kreepy_Turn
	kk Kreepy_Laugh
	kk_neckies 6, 5, 60
	kk_sweeps 0, 160, KK_Y_3
	kk Kreepy_BreakBarrels
	kk Kreepy_Turn
	kk Kreepy_Fly, 130, KK_Y_3
	kk Kreepy_Idle

	kk Kreepy_Beaten
	kk Kreepy_Laugh
	kk Kreepy_Laugh
	kk Kreepy_Vanish

; Eggs come while the player is between two heights. Until he is above ... /
; from, to / the first side, frames between them
Kreepy_EggsFromAbove:
	dw 1300, 1550, 1940
	db 2, 100
Kreepy_EggsAllRound:
	dw 280, 500, 1010
	db 1, 80

; ---------------------------------------------------------------------------
; Every frame

W5_Kreepy::
	xor a
	ld [wKreepyHooks], a
	ld [wKrowBeaten], a
	set_word OBJ_X, 205
	set_word OBJ_Y, 2070
	set_byte KK_PIT, 0
	set_byte KK_SAFE, 90
	ld de, Kreepy_Pattern
	call Kreepy_EnterStep
	set_state W5_KreepyFights
	jp NextObject

W5_KreepyFights::
	call Kreepy_CheckPit
	field KK_SAFE
	ld a, [hl]
	or a
	jr z, .run_state
	dec [hl]
	jr nz, .run_state
	call Kreepy_IsSolid
.run_state:
	field KK_STATE
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call .run
	field OBJ_FLAGS
	bit 0, [hl]
	jp z, NextObject ; it was his last state
	call AnimateObject
	jp NextObject

; State hl. Zero flag clear: this is its first frame.
.run:
	push hl
	field KK_NEW
	ld a, [hl]
	ld [hl], $00
	or a
	ret

Kreepy_IsSolid:
	set_byte OBJ_COLLISION, $04
	field OBJ_FLAGS
	res 5, [hl]
	ret

; Flickers, touches nothing
Kreepy_IsNotSolid:
	set_byte OBJ_COLLISION, 0
	field OBJ_FLAGS
	set 5, [hl]
	ret

Kreepy_NextStep:
	field KK_STEP
	ld a, [hli]
	ld d, [hl]
	add a, KK_STEP_SIZE
	ld e, a
	jr nc, Kreepy_EnterStep
	inc d
	; fallthrough

Kreepy_EnterStep: ; de
	field KK_STEP
	ld a, e
	ld [hli], a
	ld [hl], d
	ld a, [de]
	ld l, a
	inc de
	ld a, [de]
	ld d, a
	ld e, l
	field KK_STATE
	ld a, e
	ld [hli], a
	ld [hl], d
	set_byte KK_NEW, $01
	ret

; de, hl = the numbers of the step
Kreepy_GetArgs:
	field KK_STEP
	ld a, [hli]
	ld h, [hl]
	add a, 2
	ld l, a
	jr nc, .read
	inc h
.read:
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ret

; Who has been in a nest and falls out of it is lost, as in a pit. GBA:
; RoomFx_UpdateZone3, which turns zones 1 and 2 of the room into pits.
Kreepy_CheckPit:
	ld a, [wKrowBeaten]
	or a
	ret nz
	ld hl, wPlayer + OBJ_Y
	ld a, [hli]
	ld h, [hl]
	ld l, a
	push hl
	field KK_PIT
	ld d, h
	ld e, l
	pop hl
	ld a, [de]
	cp 1
	jr z, .second_nest
	jr nc, .third_nest
	ld a, l
	sub LOW(1249)
	ld a, h
	sbc a, HIGH(1249)
	ret nc
	ld a, 1
	ld [de], a
	ret

.second_nest:
	ld a, l
	sub LOW(1290)
	ld a, h
	sbc a, HIGH(1290)
	jr nc, .lost
	ld a, l
	sub LOW(177)
	ld a, h
	sbc a, HIGH(177)
	ret nc
	ld a, 2
	ld [de], a
	ret

.third_nest:
	ld a, l
	sub LOW(224)
	ld a, h
	sbc a, HIGH(224)
	ret c
.lost:
	; not only the one in front
	ld hl, wKongs
	res 1, [hl]
	push bc
	rst_farcall HurtPlayer
	pop bc
	ret

; ---------------------------------------------------------------------------
; Flying

; From here to x = de, y = hl, from standing. He turns to that side.
Kreepy_SetLine:
	push hl
	field KK_TO_X
	ld a, e
	ld [hli], a
	ld a, d
	ld [hli], a
	pop de
	ld a, e
	ld [hli], a
	ld [hl], d
	xor a
	ldh [hTempX], a ; KK_DIR
	field KK_SPEED
	ld [hli], a
	ld [hl], a
	; lengths: hTempY (word) in X, de in Y
	field KK_TO_X
	ld d, h
	ld e, l
	field OBJ_X
	call .length
	ld a, d
	bit 7, d
	jr z, .right
	ld hl, hTempX
	set 0, [hl]
	call Kreepy_Negate
.right:
	ld a, e
	ldh [hTempY], a
	ld a, d
	ldh [hTempY + 1], a
	or a
	jr nz, .turn
	ld a, e
	cp 16
	jr c, .y ; straight up or down: looks where he did
.turn:
	ldh a, [hTempX]
	swap a
	add a, a
	ld e, a
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $df
	or e
	ld [hl], a
.y:
	field KK_TO_Y
	ld d, h
	ld e, l
	field OBJ_Y
	call .length
	bit 7, d
	jr z, .down
	ld hl, hTempX
	set 1, [hl]
	call Kreepy_Negate
.down:
	ldh a, [hTempY]
	ld l, a
	ldh a, [hTempY + 1]
	ld h, a
	; hl = in X, de = in Y; the longer one in de
	ld a, l
	sub e
	ld a, h
	sbc a, d
	jr c, .y_longer
	push hl
	ld h, d
	ld l, e
	pop de
	jr .halve

.y_longer:
	push hl
	ld hl, hTempX
	set 2, [hl]
	pop hl
.halve:
	ld a, d
	or a
	jr z, .ratio
	srl d
	rr e
	srl h
	rr l
	jr .halve

.ratio:
	ld d, e
	ld e, l
	push bc
	call Kreepy_GetRatio
	ld a, c
	pop bc
	field KK_RATIO
	ld [hl], a
	field KK_DIR
	ldh a, [hTempX]
	ld [hl], a
	ret

; de = word at de less word at hl
.length:
	ld a, [de]
	sub [hl]
	push af
	inc de
	inc hl
	ld a, [de]
	ld d, a
	pop af
	ld e, a
	ld a, d
	sbc a, [hl]
	ld d, a
	ret

Kreepy_Negate:
	xor a
	sub e
	ld e, a
	ld a, 0
	sbc a, d
	ld d, a
	ret

; c = 256 * e / d, at most $ff
Kreepy_GetRatio:
	ld a, d
	cp e
	ld c, $ff
	ret z
	ld a, e
	ld b, 8
.next_bit:
	add a, a
	jr c, .fits
	cp d
	jr c, .no_fit
.fits:
	sub d
	scf
	jr .shift_in

.no_fit:
	or a
.shift_in:
	rl c
	dec b
	jr nz, .next_bit
	ret

; hl = de * c / 256
Kreepy_Multiply:
	ld hl, $0000
	ld b, 8
.next_bit:
	srl d
	rr e
	sla c
	jr nc, .skip_add
	add hl, de
.skip_add:
	dec b
	jr nz, .next_bit
	ret

; A frame along the line. carry = he is there.
Kreepy_Advance:
	; faster, up to KK_MAX * 16
	field KK_MAX
	ld a, [hld]
	swap a
	ld e, a
	and $0f
	ld d, a
	ld a, e
	and $f0
	ld e, a
	ld a, [hld]
	ld l, [hl]
	ld h, a
	push de
	ld de, KK_ACCEL
	add hl, de
	pop de
	ld a, e
	sub l
	ld a, d
	sbc a, h
	jr c, .got_speed
	ld d, h
	ld e, l
.got_speed:
	field KK_SPEED
	ld a, e
	ld [hli], a
	ld [hl], d
	field KK_RATIO
	push bc
	ld c, [hl]
	push de
	call Kreepy_Multiply ; hl = speed along the shorter axis
	pop de
	pop bc
	push hl
	field KK_DIR
	ld a, [hl]
	pop hl
	bit 2, a
	jr z, .signs
	push de
	ld d, h
	ld e, l
	pop hl
.signs:
	; de = X speed, hl = Y speed
	bit 0, a
	push af
	call nz, Kreepy_Negate
	pop af
	push hl
	push af
	field OBJ_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	pop af
	pop de
	bit 1, a
	push af
	call nz, Kreepy_Negate
	field OBJ_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	call ApplyVelocity
	pop af
	; is he there? hl = where he is on the longer axis, de = where that is to be
	bit 2, a
	jr nz, .check_y
	rrca ; bit 7 = to the left
	push af
	field KK_TO_X
	ld d, h
	ld e, l
	field OBJ_X
	jr .compare

.check_y:
	rrca
	rrca ; bit 7 = up
	push af
	field KK_TO_Y
	ld d, h
	ld e, l
	field OBJ_Y
.compare:
	call Kreepy_SetLine.length
	pop hl ; h = that bit
	ld a, d
	or e
	jr z, .there
	ld a, d
	xor h
	rlca
	ret nc ; still before him
.there:
	; exactly there
	field KK_TO_X
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	field OBJ_X
	ld a, e
	ld [hli], a
	ld [hl], d
	pop hl
	ld a, [hli]
	ld e, a
	ld d, [hl]
	field OBJ_Y
	ld a, e
	ld [hli], a
	ld [hl], d
	scf
	ret

; ---------------------------------------------------------------------------
; States

Kreepy_Speed:
	call Kreepy_GetArgs
	ld a, e
	swap a
	and $0f
	ld e, a
	ld a, d
	swap a
	or e
	field KK_MAX
	ld [hl], a
	jp Kreepy_NextStep

Kreepy_Wait:
	field KK_STEP
	ld a, [hli]
	ld d, [hl]
	field KK_LOOP
	ld [hli], a
	ld [hl], d
	field KK_SAFE
	ld a, [hl]
	or a
	call z, Kreepy_IsSolid
	jp Kreepy_NextStep

Kreepy_Idle:
	field KK_LOOP
	ld a, [hli]
	ld d, [hl]
	ld e, a
	jp Kreepy_EnterStep

Kreepy_Fly:
	jr z, .fly
	call Kreepy_FlapWings
	call Kreepy_GetArgs
	call Kreepy_SetLine
.fly:
	call Kreepy_Advance
	ret nc
	jp Kreepy_NextStep

Kreepy_FlapWings:
	ld de, OBJGFX_KREEPY_FLY
	jp W5_SetAnim

Kreepy_Hover:
	jr z, .wait
	call Kreepy_FlapWings
	call Kreepy_GetArgs
	field D2_TIMER
	ld [hl], e
	ret

.wait:
	call W5_Timer
	ret nz
	jp Kreepy_NextStep

Kreepy_Laugh:
	jr z, .wait
	ld de, OBJGFX_KREEPY_LAUGH
	call W5_SetAnim
	set_byte D2_TIMER, OBJGFX_KREEPY_LAUGH_TIME * 2
	ret

.wait:
	call W5_Timer
	jp z, Kreepy_NextStep
	ld a, [hl]
	and $0f
	ret nz
	ld a, OBJGFX_SFX_LAUGH
	ld [wSFXQueue + OBJGFX_SFX_LAUGH_CH], a
	ret

; Turns to the player if he does not look at him
Kreepy_Turn:
	jr z, .wait
	field OBJ_OAM_ATTR
	ld a, [hl]
	push af
	call W5_FacePlayer
	pop de
	jp nc, Kreepy_NextStep
	field OBJ_OAM_ATTR
	ld [hl], d
	ld de, OBJGFX_KREEPY_TURN
	call W5_SetAnim
	set_byte D2_TIMER, OBJGFX_KREEPY_TURN_TIME
	ret

.wait:
	call W5_Timer
	ret nz
	field OBJ_OAM_ATTR
	ld a, [hl]
	xor $20
	ld [hl], a
	call Kreepy_FlapWings
	jp Kreepy_NextStep

; The barrel has hit him
Kreepy_KnockedBack:
	jr z, .fly
	call Kreepy_IsNotSolid
	; away from the player
	ld de, wPlayer + OBJ_X
	field OBJ_X
	ld a, [de]
	sub [hl]
	inc de
	inc hl
	ld a, [de]
	sbc a, [hl]
	rlca
	ld de, $0200
	jr c, .got_speed
	ld de, -$0200
.got_speed:
	call W5_SetXVel
	set_word OBJ_TARGET_XVEL, 0
	set_byte OBJ_XACCEL, $10
	set_word OBJ_YVEL, -$0180
	set_word OBJ_TARGET_YVEL, $0180
	set_byte OBJ_YACCEL, $40
	set_byte D2_TIMER, 40
	ret

.fly:
	call UpdateVelocity
	call ApplyVelocity
	; shakes
	call W5_Timer
	jp z, Kreepy_NextStep
	ld a, [hl]
	ld de, 4
	rrca
	jr c, .shake
	ld de, -4
.shake:
	field OBJ_X
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
	ret

; ---- hooks. wKreepyHooks: bit 0, 1 = those of group 0, 1 come

Kreepy_LowerHooks:
	call Kreepy_GetArgs
	ld hl, wKreepyHooks
	ld a, [hl]
	or e
	ld [hl], a
	jp Kreepy_NextStep

Kreepy_RemoveHooks:
	call Kreepy_GetArgs
	push bc
	ld bc, OBJ_SIZE
.next_object:
	field OBJ_FLAGS
	bit 0, [hl]
	jr z, .skip
	field OBJ_KIND
	ld a, [hl]
	cp KIND_BOSSHOOK
	jr nz, .skip
	field KREEPY_HOOK_GROUP
	ld a, [hl]
	and e
	jr z, .skip
	push de
	call MarkObjectSpawnDone
	call DeleteObject
	pop de
.skip:
	ld hl, OBJ_SIZE
	add hl, bc
	ld b, h
	ld c, l
	ld a, b
	cp HIGH(OBJ_SIZE * 32)
	jr nz, .next_object
	pop bc
	jp Kreepy_NextStep

W5_KreepyHook::
	; there already when its place comes into view later
	call W5_IsHookCalled
	jr z, .wait
	field OBJ_FLAGS
	set 4, [hl]
	set_state Dkc2_KleeverHook
	jp NextObject

.wait:
	set_state W5_KreepyHookWaits
	jp NextObject

; zero flag clear = its group is to come
W5_IsHookCalled:
	field KREEPY_HOOK_GROUP
	ld a, [wKreepyHooks]
	and [hl]
	ret

W5_KreepyHookWaits::
	call W5_IsHookCalled
	jp z, NextObject
	field OBJ_Y
	ld a, [hli]
	ld d, [hl]
	field KREEPY_HOOK_Y
	ld [hli], a
	ld [hl], d
	field OBJ_Y
	ld a, [hl]
	sub 160
	ld [hli], a
	ld a, [hl]
	sbc a, 0
	ld [hl], a
	field OBJ_FLAGS
	set 4, [hl]
	set_word OBJ_YVEL, $0400
	set_word OBJ_TARGET_YVEL, $0400
	set_byte OBJ_YACCEL, $20
	set_state W5_KreepyHookFalls
	jp NextObject

; Comes down and bounces at its place.
W5_KreepyHookFalls::
	call UpdateVelocity
	call ApplyVelocity
	field KREEPY_HOOK_Y
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_Y
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	jp c, NextObject
	ld a, d
	ld [hld], a
	ld [hl], e
	; up with half the speed
	field OBJ_YVEL
	ld a, [hli]
	ld e, a
	ld d, [hl]
	ld a, d
	cp $02
	jr c, .rest
	srl d
	rr e
	call Kreepy_Negate
	field OBJ_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	ld a, OBJGFX_SFX_HOOK
	ld [wSFXQueue + 1], a
	jp NextObject

.rest:
	set_state Dkc2_KleeverHook
	jp NextObject

; ---- Mini-Neckies

; from which side (1: the left), has it the barrel
Kreepy_CallNecky:
	call Kreepy_GetArgs
	ld a, l
	ldh [hTempY], a
	ld a, e
	ldh [hTempX], a
	; view: 124 or 28 from the left of the picture; 200 and 70 in the room on the
	; GBA. From the other side if the player is there, or it would come from behind him.
	ld hl, hCameraX
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	ld d, a ; 0-159
	ld a, e
	or a
	jr nz, .left
	ld a, d
	cp 92
	jr c, .got_side
	ld e, 1
	jr .got_side

.left:
	ld a, d
	cp 60
	jr nc, .got_side
	ld e, 0
.got_side:
	ld a, e
	ldh [hTempX], a
	push bc
	call AllocObject
	jr c, .none
	ld hl, .necky
	ldh a, [hTempY]
	or a
	jr nz, .got_kind
	ld hl, .ghost
.got_kind:
	call InitObject
	; 84 pixels behind its place
	ldh a, [hTempX]
	or a
	ld de, 124 + 84
	jr z, .got_x
	ld de, 28 - 84
.got_x:
	push de
	ldh a, [hTempX]
	xor $01
	swap a
	add a, a
	ld d, a
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $df
	or d
	ld [hl], a
	pop de
	ldh a, [hCameraX]
	add a, e
	ld e, a
	ldh a, [hCameraX + 1]
	adc a, d
	ld d, a
	field OBJ_X
	ld a, e
	ld [hli], a
	ld [hl], d
	; 55 above the ground
	call Kreepy_GetNest
	ld a, [hli]
	sub 55
	ld e, a
	ld a, [hl]
	sbc a, 0
	ld d, a
	field OBJ_Y
	ld a, e
	ld [hli], a
	ld [hl], d
	ld de, $0200
	call W5_SpeedForward
	call W5_SetXVel
	ld de, 0
	call W5_SetTargetXVel
.none:
	pop bc
	jp Kreepy_NextStep

.ghost: ; seen in every second frame
	obj_include .both
	obj_byte OBJ_FLAGS, $31
	obj_byte OBJ_PALETTE, OBJGFX_KREEPY_PAL
	obj_end
.necky:
	obj_include .both
	obj_byte NECKY_BARREL, 1
	obj_end
.both: ; as Init_MiniNecky
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_NeckyFlyIn
	obj_touch W5_TouchKreepyNecky
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, OBJGFX_MININECKY_BOX
	obj_byte OBJ_PALETTE, OBJGFX_MININECKY_PAL
	obj_word OBJ_ANIM, OBJGFX_MININECKY_WALK
	obj_byte D2_CLASS, D2CLASS_MININECKY
	obj_byte OBJ_XACCEL, 0
	obj_byte D2_TIMER, 10
	obj_byte D2_A, 10
	obj_end

; hl = row of the nest the player is in: Y of the ground (word), then five places
; for a barrel, X and Y less that of the ground
Kreepy_GetNest:
	ld hl, .third
	ld a, [wPlayer + OBJ_Y + 1]
	cp HIGH(700)
	ret c
	ld hl, .second
	cp HIGH(1700)
	ret c
	ld hl, .first
	ret

.first:
	dw 2193
	db 205, 0, 130, 0, 35, 1, 235, 0, 55, 1
.second:
	dw 1235
	db 130, 0, 90, 0, 170, 0, 30, -31, 234, -29
.third:
	dw 164
	db 130, 0, 105, 0, 157, 0, 30, -16, 234, -14

W5_TouchKreepyNecky::
	rst_farcall Dkc2_TouchSoftEnemy
	field OBJ_COLLISION
	ld a, [hl]
	or a
	ret nz
	field NECKY_BARREL
	ld a, [hl]
	or a
	ret z
	ld [hl], 0
	; fallthrough

; A barrel on the ground, not far from the player and not on his head
Kreepy_DropBarrel:
	push bc
	call Kreepy_GetNest
	ld a, [hli]
	ldh [hTempY], a
	ld a, [hli]
	ldh [hTempY + 1], a
	ld b, 5
.next_place:
	ld a, [wPlayer + OBJ_X]
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	ld d, a
	ld a, [hli]
	ld c, a
	ld a, e
	sub c
	ld e, a
	ld a, d
	sbc a, 0
	ld d, a
	push hl
	bit 7, d
	call nz, Kreepy_Negate
	pop hl
	ld a, d
	or a
	jr nz, .not_there
	ld a, e
	cp 24
	jr c, .not_there
	cp 77
	jr c, .found
.not_there:
	dec b
	jr z, .found
	inc hl
	jr .next_place

.found:
	; x = c, y = that of the ground + [hl]
	ld a, [hl]
	ld e, a
	rlca
	sbc a, a
	ld d, a
	ldh a, [hTempY]
	add a, e
	ld e, a
	ldh a, [hTempY + 1]
	adc a, d
	ld d, a
	ld a, c
	ldh [hTempX], a
	push de
	call AllocObject
	pop de
	jr c, .none
	push de
	ld hl, ObjInit_Barrel_11
	ld a, BANK(ObjInit_Barrel_11)
	call Dkc2_InitFromBank
	pop de
	call .place
	push de
	call AllocObject
	pop de
	jr c, .none
	push de
	ld hl, .puff
	call InitObject
	pop de
	call .place
.none:
	pop bc
	ret

.place: ; de is kept
	field OBJ_X
	ldh a, [hTempX]
	ld [hli], a
	ld [hl], 0
	field OBJ_Y
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

.puff:
	obj_byte OBJ_FLAGS, $11
	obj_handler W5_KreepyPuff
	obj_byte OBJ_LAYER, $00
	obj_byte OBJ_PALETTE, OBJGFX_PUFF_PAL
	obj_word OBJ_ANIM, OBJGFX_PUFF_ANIM
	obj_byte D2_TIMER, OBJGFX_KUDGEL_DUST_TIME
	obj_end

; Something that flies straight on for a while
W5_KreepyPuff::
	call W5_Timer
	jr z, .gone
	call ApplyVelocity
	call AnimateObject
	jp NextObject

.gone:
	call DeleteObject
	jp NextObject

; Every barrel there is breaks, out of the player's hands too.
Kreepy_BreakBarrels:
	push bc
	ld bc, OBJ_SIZE
.next_object:
	field OBJ_FLAGS
	bit 0, [hl]
	jr z, .skip
	field OBJ_KIND
	ld a, [hl]
	cp $0c
	jr nz, .skip
	field BARREL_TYPE
	ld a, [hl]
	cp $01
	jr nz, .skip
	push bc
	rst_farcall BreakBarrel
	pop bc
.skip:
	ld hl, OBJ_SIZE
	add hl, bc
	ld b, h
	ld c, l
	ld a, b
	cp HIGH(OBJ_SIZE * 32)
	jr nz, .next_object
	pop bc
	jp Kreepy_NextStep

; ---- eggs

; While the player climbs to him
Kreepy_Eggs:
	jr z, .wait
	set_byte D2_TIMER, 0
	call Kreepy_GetArgs
	ld hl, 6
	add hl, de
	ld a, [hl]
	field KK_SIDE
	ld [hl], a
	call Kreepy_FlapWings
.wait:
	call Kreepy_GetArgs
	ld h, d
	ld l, e
	call .is_above
	jp c, Kreepy_NextStep
	call .is_above
	ret c
	call .is_above
	ret nc
	push hl
	call W5_Timer
	pop hl
	ret nz
	; an egg
	inc hl
	ld e, [hl]
	field D2_TIMER
	ld [hl], e
	ld a, e
	field KK_SIDE
	ld e, [hl]
	cp 100
	jr z, .got_side ; always from above
	ld a, e
	inc a
	and $03
	ld [hl], a
.got_side:
	ld a, e
	add a, a
	add a, a
	add a, a
	add a, LOW(.sides)
	ld l, a
	adc a, HIGH(.sides)
	sub l
	ld h, a
	push bc
	push hl
	call AllocObject
	pop hl
	jr c, .no_egg
	push hl
	ld hl, .egg
	call InitObject
	pop hl
	; X, Y, speeds
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	add a, e
	ld [hli], a
	ld a, [wPlayer + OBJ_X + 1]
	adc a, d
	ld [hl], a
	pop hl
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	add a, e
	ld [hli], a
	ld a, [wPlayer + OBJ_Y + 1]
	adc a, d
	ld [hl], a
	pop hl
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	call W5_SetXVel
	pop hl
	ld a, [hli]
	ld d, [hl]
	ld e, a
	call W5_SetYVel
	ld a, OBJGFX_SFX_THROWN_EGG
	ld [wSFXQueue + OBJGFX_SFX_THROWN_EGG_CH], a
.no_egg:
	pop bc
	ret

; carry = the player is above the height at hl; hl + 2
.is_above:
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	inc hl
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, [hl]
	inc hl
	ret

.sides: ; offset from the player, speed; clockwise from below. GBA: 100, 140, 110 and 140
	dw 0, 80, 0, -$0200
	dw -100, 0, $0200, 0
	dw 0, -100, 0, $0200
	dw 100, 0, -$0200, 0

.egg:
	obj_byte OBJ_FLAGS, $11
	obj_handler W5_KreepyPuff
	obj_touch Dkc2_TouchBadEgg
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $00
	obj_byte OBJ_PALETTE, OBJGFX_KREEPY_PAL
	obj_byte OBJ_HITBOX, OBJGFX_EGG_BOX
	obj_word OBJ_ANIM, OBJGFX_EGG_TURN
	obj_byte D2_TIMER, 110
	obj_end

; ---- his end

Kreepy_Beaten:
	ld a, $01
	ld [wKrowBeaten], a
	call Kreepy_IsNotSolid
	jp Kreepy_NextStep

; Sparkles fly to all sides, he is gone; then the prize comes.
Kreepy_Vanish:
	jr z, .wait
	ld a, OBJGFX_SFX_KUDGEL_GONE
	ld [wSFXQueue + OBJGFX_SFX_KUDGEL_GONE_CH], a
	field OBJ_FLAGS
	res 4, [hl]
	set_byte D2_TIMER, 90
	rst_farcall SaveObjectPosition
	ld hl, .speeds
	ld a, 8
.next_piece:
	push af
	push bc
	push hl
	call AllocObject
	pop hl
	jr c, .no_piece
	push hl
	ld hl, .piece
	call InitObject
	rst_farcall MoveObjectToSavedPosition
	pop hl
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	call W5_SetXVel
	pop hl
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	call W5_SetYVel
	pop hl
.no_piece:
	pop bc
	pop af
	dec a
	jr nz, .next_piece
	ret

.wait:
	call W5_Timer
	ret nz
	push bc
	rst_farcall Dkc2_SpawnKreepyPrize
	pop bc
	jp DeleteObjectForGood ; or he would be back when his place comes into view

.speeds:
	dw $0180, 0, $0110, $0110, 0, $0180, -$0110, $0110
	dw -$0180, 0, -$0110, -$0110, 0, -$0180, $0110, -$0110

.piece:
	obj_byte OBJ_FLAGS, $11
	obj_handler W5_KreepyPuff
	obj_byte OBJ_LAYER, $00
	obj_byte OBJ_PALETTE, OBJGFX_KREEPY_PAL
	obj_word OBJ_ANIM, OBJGFX_SPARKLE
	obj_byte D2_TIMER, 48
	obj_end

; ---------------------------------------------------------------------------
; Contact

W5_TouchKreepy::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	jr nz, .barrel
	rst_farcall HurtPlayer
	ret

.barrel:
	rst_farcall Dkc2_UseUpObject
	call Kreepy_IsNotSolid
	ld a, OBJGFX_SFX_KROW_HIT
	ld [wSFXQueue + 1], a
	; on behind the next Idle
	field KK_STEP
	ld a, [hli]
	ld h, [hl]
	ld l, a
.next_step:
	ld a, [hli]
	cp LOW(Kreepy_Idle)
	jr nz, .skip
	ld a, [hl]
	cp HIGH(Kreepy_Idle)
	jr z, .found
.skip:
	ld de, KK_STEP_SIZE - 1
	add hl, de
	jr .next_step

.found:
	ld de, KK_STEP_SIZE - 1
	add hl, de
	ld d, h
	ld e, l
	jp Kreepy_EnterStep
