; Donkey Kong Country 2: Kudgel, the boss of Kudgel's Kontest.
;
; He leaps out of the picture and comes down on the Kongs; who stands on the
; ground then cannot move for a while. Now and then he makes a TNT barrel fall
; into the middle of the room; thrown at him it counts. From the third hit on he
; also hops after the Kongs. The sixth hit is the last one.
; GBA: gKudgelPattern, Kudgel_State*, gKudgelClubHitboxes, Diddy_StateStunned.
; Places, speeds and times are the GBA's.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"

DEF KUDGEL_GROUND EQU 150 ; Y of the ground
DEF KUDGEL_MIDDLE EQU 203 ; the room is 406 pixels wide
DEF KUDGEL_LEFT   EQU 32  ; as far as he goes
DEF KUDGEL_RIGHT  EQU 374
DEF KUDGEL_REACH  EQU 100 ; so near he strikes
DEF KUDGEL_KNOCKED EQU 128 ; frames

; Fields; $32 is D2_TIMER
DEF KU_STEP  EQU $2e ; (word) in Kudgel_Pattern
DEF KU_LOOP  EQU $30 ; (word) the last WaitA
DEF KU_NEW   EQU $33 ; not 0: first frame of the state
DEF KU_STATE EQU $34 ; (word) routine
DEF KU_TNT   EQU $36 ; (word) the last TNT barrel
DEF KU_VX    EQU $38 ; (word) speed of a hop

DEF wStunTime EQU wKrowEggs ; frames the player still cannot move

SECTION "DKC2 Kudgel", ROMX, BANK[$e0]

; ---------------------------------------------------------------------------
; What he does: state, its number. Idle goes back to the last WaitA, a hit on
; to the step behind the next Idle.
MACRO kudgel_step
	dw \1
	db \2
ENDM
DEF KUDGEL_STEP_SIZE EQU 3

; comes down on the player; frames before and after
MACRO kudgel_drop
	kudgel_step Kudgel_ChooseLandingX, 0
	kudgel_step Kudgel_Raise, \1
	kudgel_step Kudgel_DropDown, 0
	IF _NARG > 1
		kudgel_step Kudgel_Shockwave, 0
		kudgel_step Kudgel_Raise, \2
	ENDC
ENDM
; lets a TNT barrel fall, then waits in the middle; time between the leaps, how
; long he waits
MACRO kudgel_tnt
	kudgel_step Kudgel_Hop, 0
	kudgel_step Kudgel_SpawnTnt, 0
	kudgel_step Kudgel_Raise, 10
	kudgel_step Kudgel_LeapUp, 0
	kudgel_step Kudgel_Raise, \1
	kudgel_step Kudgel_LandOnPlayer, 0
	kudgel_step Kudgel_WindUp, \2
	kudgel_step Kudgel_Raise, 10
	kudgel_step Kudgel_LeapUp, 0
	kudgel_step Kudgel_Idle, 0
ENDM
; the first three rounds: frames he raises the club, how long he waits
MACRO kudgel_round
	kudgel_step Kudgel_WaitA, 0
	REPT 2
		kudgel_drop \1, \1
		kudgel_step Kudgel_LeapUp, 0
	ENDR
	kudgel_drop \1, 10
	kudgel_step Kudgel_SwingClub, 0
	kudgel_tnt \1, \2
ENDM
; the others: half the time of a hop
MACRO kudgel_hop_round
	kudgel_step Kudgel_WaitA, 0
	kudgel_drop 20
	kudgel_step Kudgel_Raise, 10
	REPT 3
		kudgel_step Kudgel_HopAtPlayer, \1
		kudgel_step Kudgel_Shockwave, 0
		kudgel_step Kudgel_Raise, 10
	ENDR
	kudgel_tnt 10, 60
ENDM
MACRO kudgel_hit
	kudgel_step Kudgel_KnockedBack, 0
	kudgel_step Kudgel_LeapUp, 0
ENDM

Kudgel_Pattern:
	kudgel_step Kudgel_LandFirst, 0
	kudgel_step Kudgel_Raise, 30
	kudgel_step Kudgel_SwingClub, 0
	kudgel_step Kudgel_Raise, 30
	kudgel_step Kudgel_LeapUp, 0
	kudgel_round 30, 180
	kudgel_hit
	kudgel_round 20, 120
	kudgel_hit
	kudgel_round 10, 60
	kudgel_hit
	kudgel_hop_round 60
	kudgel_hit
	kudgel_hop_round 45
	kudgel_hit
	kudgel_hop_round 30
	kudgel_step Kudgel_LeapOffscreen, 0
	kudgel_step Kudgel_Fall, 0

; ---------------------------------------------------------------------------
; Every frame

W3_Kudgel::
	xor a
	ld [wStunTime], a
	set_word OBJ_X, 194
	set_word OBJ_Y, -12
	ld de, Kudgel_Pattern
	call Kudgel_EnterStep
	set_state W3_KudgelFights
	jp NextObject

W3_KudgelFights::
	field KU_STATE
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
	field KU_NEW
	ld a, [hl]
	ld [hl], $00
	or a
	ret

Kudgel_NextStep:
	field KU_STEP
	ld a, [hli]
	ld d, [hl]
	add a, KUDGEL_STEP_SIZE
	ld e, a
	jr nc, Kudgel_EnterStep
	inc d
	; fallthrough

Kudgel_EnterStep: ; de
	field KU_STEP
	ld a, e
	ld [hli], a
	ld [hl], d
	ld a, [de]
	ld l, a
	inc de
	ld a, [de]
	ld d, a
	ld e, l
Kudgel_EnterState: ; de
	field KU_STATE
	ld a, e
	ld [hli], a
	ld [hl], d
	set_byte KU_NEW, $01
	ret

; a = the number of the step
Kudgel_GetArg:
	field KU_STEP
	ld a, [hli]
	ld h, [hl]
	ld l, a
	inc hl
	inc hl
	ld a, [hl]
	ret

; Moves him; X stays in the room. Carry = he stands on the ground.
Kudgel_Move:
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_X
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld a, d
	or a
	jr nz, .check_right
	ld a, e
	cp KUDGEL_LEFT
	jr nc, .got_x
	ld de, KUDGEL_LEFT
	jr .set_x

.check_right:
	ld a, e
	sub LOW(KUDGEL_RIGHT)
	ld a, d
	sbc a, HIGH(KUDGEL_RIGHT)
	jr c, .got_x
	ld de, KUDGEL_RIGHT
.set_x:
	ld a, d
	ld [hld], a
	ld [hl], e
.got_x:
	field OBJ_Y
	ld a, [hli]
	cp KUDGEL_GROUND
	ccf
	ret nc
	ld a, [hl]
	or a
	ret nz ; above the room, carry clear
	dec l
	ld [hl], KUDGEL_GROUND
	ld de, 0
	call W3_SetYVel
	scf
	ret

; Zero flag clear = he is above the room
Kudgel_IsAbove:
	field OBJ_Y + 1
	bit 7, [hl]
	ret

; the speed keeps until something else is set
Kudgel_StraightY: ; de
	call W3_SetYVel
	ld de, 0
	jp W3_SetXVel

; ---------------------------------------------------------------------------
; States

Kudgel_WaitA:
	field KU_STEP
	ld a, [hli]
	ld d, [hl]
	field KU_LOOP
	ld [hli], a
	ld [hl], d
	jp Kudgel_NextStep

Kudgel_Idle:
	field KU_LOOP
	ld a, [hli]
	ld d, [hl]
	ld e, a
	jp Kudgel_EnterStep

; Raises the club for so many frames; also the time above the picture.
Kudgel_Raise:
	jr z, .wait
	ld de, OBJGFX_KUDGEL_RAISE
	call W3_SetAnim
	call Kudgel_GetArg
	field D2_TIMER
	ld [hl], a
.wait:
	call W3_Timer
	ret nz
	jp Kudgel_NextStep

Kudgel_LeapUp:
	jr z, .fly
	ld de, OBJGFX_KUDGEL_HOP
	call W3_SetAnim
	ld de, -$0300
	call Kudgel_StraightY
.fly:
	call Kudgel_Move
	call Kudgel_IsAbove
	ret z
	jp Kudgel_NextStep

; Above the player: 32 pixels to his left up to 31 to his right
Kudgel_ChooseLandingX:
	call Random
	and $3f
	sub 32
	ld e, a
	rlca
	sbc a, a
	ld d, a
	ld a, [wPlayer + OBJ_X]
	add a, e
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	adc a, d
	ld d, a
	bit 7, d
	jr z, .got_x
	ld de, KUDGEL_LEFT ; Kudgel_Move sees to the rest
.got_x:
	field OBJ_X
	ld a, e
	ld [hli], a
	ld [hl], d
	jp Kudgel_NextStep

Kudgel_LandOnPlayer:
	jr z, Kudgel_FallDown
	field OBJ_X
	ld a, LOW(KUDGEL_MIDDLE)
	ld [hli], a
	ld [hl], HIGH(KUDGEL_MIDDLE)
	; fallthrough

Kudgel_DropDown:
Kudgel_LandFirst:
	jr z, Kudgel_FallDown
	call W3_FacePlayer
	ld de, OBJGFX_KUDGEL_FALLS
	call W3_SetAnim
	ld de, $0300
	call Kudgel_StraightY
Kudgel_FallDown:
	call Kudgel_Move
	ret nc
	; fallthrough

; He has landed: dust to both sides.
Kudgel_Land:
	ld a, OBJGFX_SFX_KUDGEL_LANDS
	ld [wSFXQueue + OBJGFX_SFX_KUDGEL_LANDS_CH], a
	ld de, 0
	call W3_SetXVel
	ld hl, Init_KudgelDust
	call .dust
	ld hl, Init_KudgelDustLeft
	call .dust
	ld de, Kudgel_Landed
	jp Kudgel_EnterState

.dust:
	push bc
	ld a, BANK(@)
	ld de, 0
	call W3_Spawn
	pop bc
	ret

Kudgel_Landed:
	jr z, .wait
	ld de, OBJGFX_KUDGEL_LANDED
	call W3_SetAnim
	set_byte D2_TIMER, OBJGFX_KUDGEL_LANDED_TIME
.wait:
	call W3_Timer
	ret nz
	jp Kudgel_NextStep

; Everybody on the ground is stunned.
Kudgel_Shockwave:
	call Kudgel_StunPlayer
	jp Kudgel_NextStep

; Strikes with the club; three of the pictures hurt in front of him.
Kudgel_SwingClub:
	jr z, .swing
	ld de, OBJGFX_KUDGEL_SWING
	call W3_SetAnim
	set_byte D2_TIMER, 11 * 4
.swing:
	call W3_Timer
	jp z, Kudgel_NextStep
	ld a, [hl]
	cp 11 * 4 - 2 * 4
	jr nz, .no_sound
	ld a, OBJGFX_SFX_SLASH
	ld [wSFXQueue + OBJGFX_SFX_SLASH_CH], a
.no_sound:
	; picture = (43 - timer) / 4: 7 to 9 are those below 16 and from 4 on
	ld a, [hl]
	cp 4 * 4
	ret nc
	sub 4
	ret c
	cpl
	add a, 11 + 1 ; 11 - a: 0-11
	and $0c ; 4 bytes for each picture
	add a, LOW(Kudgel_ClubBoxes)
	ld e, a
	adc a, HIGH(Kudgel_ClubBoxes)
	sub e
	ld d, a
	jp W3_StrikeBox

Kudgel_ClubBoxes: ; gKudgelClubHitboxes, 7-9
	strike_box 32, 64, -16, 8
	strike_box 32, 80, -32, -8
	strike_box 32, 72, -36, -16

; A hop on the spot
Kudgel_Hop:
	jr z, .fly
	ld de, OBJGFX_KUDGEL_HOP
	call W3_SetAnim
	ld de, -$0300
	call Kudgel_StraightY
	set_word OBJ_TARGET_YVEL, $0300
	set_word OBJ_YACCEL, $0020
.fly:
	call Kudgel_Move
	ret nc
	jp Kudgel_Land

; Hops at the player: 60 pixels high, in twice as many frames as the number says.
Kudgel_HopAtPlayer:
	jr z, .fly
	ld de, OBJGFX_KUDGEL_HOP
	call W3_SetAnim
	call W3_FacePlayer
	; hl = the row of his speeds
	call Kudgel_GetArg
	ld hl, .slow
	cp 60
	jr z, .got_row
	ld hl, .middle
	cp 45
	jr z, .got_row
	ld hl, .fast
.got_row:
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	call W3_SetYVel
	set_word OBJ_TARGET_YVEL, $0800
	pop hl
	ld a, [hli]
	push hl
	field OBJ_YACCEL
	ld [hli], a
	ld [hl], $00
	pop hl
	; X speed = distance * what is left of the row, at most 4 pixels
	ld a, [hl]
	call Kudgel_GetHopSpeed
	call W3_SpeedForward
	call W3_SetXVel
.fly:
	call Kudgel_Move
	ret nc
	jp Kudgel_Land

; Y speed ($7800 / time), gravity (that / time), 256 / (2 * time) in 16ths
.slow:
	dw -$0200
	db $08, 34
.middle:
	dw -$02aa
	db $0f, 46
.fast:
	dw -$0400
	db $22, 68

; de = distance of the player along X * a / 16, at most $400
Kudgel_GetHopSpeed:
	ldh [hTempX], a
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	ld e, a
	inc l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	ld d, a
	rlca
	call c, W3_Negate
	ld a, d
	or a
	jr z, .near
	ld e, $ff
.near:
	ldh a, [hTempX]
	ld d, a
	ld hl, 0
	push bc
	ld c, e
	ld b, $00
	ld a, d
.multiply:
	add hl, bc
	dec a
	jr nz, .multiply
	pop bc
	ld a, 4
.divide:
	srl h
	rr l
	dec a
	jr nz, .divide
	ld d, h
	ld e, l
	ld a, d
	cp $04
	ret c
	ld de, $0400
	ret

; Lets a TNT barrel fall into the middle if there is none.
Kudgel_SpawnTnt:
	call Kudgel_HasTnt
	jp nz, Kudgel_NextStep
	ld a, [wObjectFreeCount]
	or a
	ret z ; later
	push bc
	call AllocObject
	ld hl, ObjInit_Barrel_4
	ld a, BANK(ObjInit_Barrel_4)
	call Dkc2_InitFromBank
	set_word OBJ_X, KUDGEL_MIDDLE
	set_word OBJ_Y, -4
	set_word OBJ_YVEL, 0 ; the first game's hops first
	ld d, b
	ld e, c
	pop bc
	field KU_TNT
	ld a, e
	ld [hli], a
	ld [hl], d
	jp Kudgel_NextStep

; Zero flag clear = his last TNT barrel is still there.
Kudgel_HasTnt:
	field KU_TNT
	ld a, [hli]
	ld e, a
	ld d, [hl]
	or d
	ret z
	ld hl, wObjects + OBJ_KIND
	add hl, de
	ld a, [hl]
	cp $0c
	jr nz, .gone
	ld hl, wObjects + OBJ_FLAGS
	add hl, de
	bit 0, [hl]
	ret z
	ld hl, wObjects + BARREL_TYPE
	add hl, de
	ld a, [hl]
	cp $03
	jr nz, .gone
	or a
	ret

.gone:
	xor a
	ret

; Waits with the club raised as long as there is a TNT barrel, and strikes when
; the player comes near in front of him.
Kudgel_WindUp:
	jr z, .wait
	call W3_FacePlayer
	ld de, OBJGFX_KUDGEL_RAISE
	call W3_SetAnim
	call Kudgel_GetArg
	ld e, a
	push de
	call Kudgel_HasTnt
	pop de
	jr nz, .got_time
	ld e, 0
.got_time:
	field D2_TIMER
	ld [hl], e
.wait:
	call W3_Timer
	jp z, Kudgel_NextStep
	ld de, wPlayer + OBJ_X
	field OBJ_X
	call W3_GetOffset
	ret nc
	call W3_Mirror
	cp KUDGEL_REACH + 1
	ret nc
	ld de, Kudgel_SwingClub
	jp Kudgel_EnterState

; A TNT barrel has hit him.
Kudgel_KnockedBack:
	jr z, .slide
	ld de, OBJGFX_KUDGEL_KNOCKED
	call W3_SetAnim
	set_byte D2_TIMER, KUDGEL_KNOCKED
	set_byte OBJ_COLLISION, 0
	ld de, 0
	call W3_SetYVel
	set_word OBJ_TARGET_YVEL, $0600
	set_word OBJ_YACCEL, $0020
	ld de, -$0200
	call W3_SpeedForward
	call W3_SetXVel
	set_word OBJ_TARGET_XVEL, 0
	set_word OBJ_XACCEL, $0010
.slide:
	call Kudgel_Move
	jr nc, .count
	set_word OBJ_TARGET_YVEL, 0
.count:
	call W3_Timer
	ret nz
	set_byte OBJ_COLLISION, OBJGFX_KUDGEL_MASK
	jp Kudgel_NextStep

; The last hit: up and out of the picture...
Kudgel_LeapOffscreen:
	jr z, .fly
	set_byte OBJ_COLLISION, 0
	ld de, OBJGFX_KUDGEL_KNOCKED
	call W3_SetAnim
	ld a, OBJGFX_SFX_KROW_HIT
	ld [wSFXQueue + 1], a
	ld de, -$0300
	call Kudgel_StraightY
.fly:
	call Kudgel_Move
	call Kudgel_IsAbove
	ret z
	jp Kudgel_NextStep

; ...and down past the ground, in front of everything.
Kudgel_Fall:
	jr z, .fall
	ld de, OBJGFX_KUDGEL_FALL
	call W3_SetAnim
	set_byte OBJ_LAYER, 0
	ld de, $0300
	call Kudgel_StraightY
.fall:
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_Y + 1
	ld a, [hld]
	or a
	jr z, .on_screen
	rlca
	ret c ; still above
	jr .gone

.on_screen:
	ld a, [hl]
	cp 240 ; the room is 160 pixels high, he is as high as 80
	ret c
.gone:
	ld a, OBJGFX_SFX_KUDGEL_GONE
	ld [wSFXQueue + OBJGFX_SFX_KUDGEL_GONE_CH], a
	push bc
	rst_farcall Dkc2_SpawnKudgelPrize
	pop bc
	jp DeleteObjectForGood ; or he would be back when his place comes into view

; ---------------------------------------------------------------------------
; Contact. A jump on him throws the player up again (GBA group $54), everything
; else hurts him.

W3_TouchKudgel::
	ld hl, hContactObject
	ld a, [hli]
	ld e, a
	ld d, [hl]
	or d
	jr z, .player
	ld hl, wObjects + OBJ_KIND
	add hl, de
	ld a, [hl]
	cp $0e ; it explodes
	jr z, .hit
	cp $0c
	jr nz, .no_hit
	ld hl, wObjects + BARREL_TYPE
	add hl, de
	ld a, [hl]
	cp $03
.no_hit:
	push af
	rst_farcall Dkc2_UseUpObject
	pop af
	ret nz
.hit:
	set_byte OBJ_COLLISION, 0
	; on behind the next Idle
	field KU_STEP
	ld a, [hli]
	ld d, [hl]
	ld e, a
.next_step:
	ld a, [de]
	inc de
	cp LOW(Kudgel_Idle)
	jr nz, .skip
	ld a, [de]
	cp HIGH(Kudgel_Idle)
	jr z, .found
.skip:
	inc de
	inc de
	jr .next_step

.found:
	inc de
	inc de
	jp Kudgel_EnterStep

.player:
	rst_farcall Dkc2_BounceOrHurt
	ret

; ---------------------------------------------------------------------------
; Dust beside him where he lands

Init_KudgelDust:
	obj_byte OBJ_FLAGS, $11
	obj_handler W3_KudgelDust
	obj_byte OBJ_LAYER, $00
	obj_byte OBJ_PALETTE, OBJGFX_KUDGEL_DUST_PAL
	obj_word OBJ_ANIM, OBJGFX_KUDGEL_DUST
	obj_word OBJ_XVEL, $00c0
	obj_word OBJ_TARGET_XVEL, $00c0
	obj_byte D2_TIMER, OBJGFX_KUDGEL_DUST_TIME
	obj_end

Init_KudgelDustLeft:
	obj_include Init_KudgelDust
	obj_word OBJ_XVEL, -$00c0
	obj_word OBJ_TARGET_XVEL, -$00c0
	obj_end

W3_KudgelDust::
	call W3_Timer
	jr z, .gone
	call ApplyVelocity
	call AnimateObject
	jp NextObject

.gone:
	call DeleteObject
	jp NextObject

; ---------------------------------------------------------------------------
; The Kongs, stunned: 90 frames without control. GBA: Player_Stun.
DEF STUN_TIME EQU 90

; A player who stands on the ground is stunned.
Kudgel_StunPlayer:
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ret nc
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	ret nz
	ld a, STUN_TIME
	ld [wStunTime], a
	rst_farcall Player_SetStunned
	ret

; Player_Stunned (bank 9) calls this. bc = 0.
W3_PlayerStunned::
	ld bc, 0
	ld de, 0
	call W3_SetXVel
	ld hl, wStunTime
	ld a, [hl]
	dec a
	ld [hl], a
	jr z, .over
	; trembles: 4 pixels to and fro
	and $07
	ld e, 4
	jr z, .move
	cp 4
	ret nz
	ld e, -4
.move:
	ld a, e
	field OBJ_X
	jp W3_AddSigned

.over:
	; as after a recoil
	rst_farcall Kong_Recoiling
	ret
