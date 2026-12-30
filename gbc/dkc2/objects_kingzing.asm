; Donkey Kong Country 2: King Zing, the boss of King Zing Sting.
;
; The Kongs are Squawks here. King Zing flies round the room on a way of its
; own; only an egg on his sting counts. After two hits he is angry and chases
; the player, letting stings fly in eight directions. The sixth hit makes him
; small: as a Zinger with four others round him, whom the eggs have to clear
; away first. Then three more hits, each time he is faster.
; GBA: gKingZingHpTable, KingZing_State*. Places, speeds and times are the
; GBA's, but for the stings, which are faster there: less can be seen here.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/objects_cart.inc"
INCLUDE "dkc2/levels.inc"

DEF ZING_STARTS_LOWER EQU 100
DEF ZING_SHOT_SPEED   EQU $0200 ; $0300 on the GBA
DEF ZING_ESCORT_BACK  EQU 400   ; frames until a beaten escort is there again
DEF ZING_RADIUS       EQU 25    ; of the ring they fly in
DEF KINGZING_LEFT     EQU 110   ; as far as a hit can throw him
DEF KINGZING_RIGHT    EQU 360

; Fields of King Zing. $06-$0b are for the terrain, which he flies through.
DEF ZING_PATH    EQU $06 ; (word) the point he flies to
DEF ZING_HOME    EQU $08 ; (word) X he swings about
DEF ZING_ANGLE   EQU $0a
DEF ZING_ESCORTS EQU $0b ; that are left
DEF ZING_STEP    EQU $2e ; (word) in Zing_Pattern
DEF ZING_NEW     EQU $30 ; not 0: first frame of the state
DEF ZING_SMALL   EQU $31 ; not 0: he is a small one now
                         ; $32: D2_TIMER
DEF ZING_FLASH   EQU $33 ; frames he cannot be hurt and is red, or ZING_ALWAYS
DEF ZING_LINE    EQU $34 ; LINE_*
DEF ZING_RATIO   EQU $35 ; shorter / longer axis * 256
DEF ZING_SLOT    EQU $36 ; slot of his own palette
DEF ZING_HOME_Y  EQU $37 ; (word)
DEF ZING_SPEED   EQU $39 ; (word) along the longer axis
DEF ZING_COUNT   EQU $3b ; frames of a chase
DEF ZING_AWAY    EQU $3c ; not 0: he is to the left of the player

DEF LINE_LEFT     EQU 0 ; bits
DEF LINE_UP       EQU 1
DEF LINE_STEEP    EQU 2 ; Y is the longer axis
DEF LINE_STRAIGHT EQU 3 ; no way along the shorter one

; Fields of an escort
DEF ESCORT_ANGLE EQU $33
DEF ESCORT_WAIT  EQU $36 ; (word) frames until it is there

SECTION "DKC2 King Zing", ROMX, BANK[DKC2_CART_BANK]

INCLUDE "build/gen/objects/kingzing_path.inc"

; ---------------------------------------------------------------------------
; What he does: routine, speed / 16 or frames, how long he cannot be hurt.
; ZING_ALWAYS = until the next step (which a hit does not bring on)
DEF ZING_ALWAYS EQU $ff
MACRO zing_step
	dw \1
	db \2, \3
ENDM
DEF ZING_STEP_SIZE EQU 4

Zing_Pattern:
FOR I, 3
	zing_step Zing_ReturnToPath, ({d:I} == 0) * $20 + ({d:I} == 1) * $12 + ({d:I} == 2) * $16, ZING_ALWAYS
	zing_step Zing_FollowPath, $10 + I * 4, 0
	zing_step Zing_Hit, 0, ZING_ALWAYS
	zing_step Zing_Stunned, 30, ZING_ALWAYS
	zing_step Zing_Turn, 0, ZING_ALWAYS
	zing_step Zing_FollowPath, $12 + I * 4, 60
	zing_step Zing_Hit, 0, ZING_ALWAYS
	zing_step Zing_Stunned, 30, ZING_ALWAYS
	IF I < 2
		zing_step Zing_Turn, 0, ZING_ALWAYS
		zing_step Zing_Chase, $08, 240
	ENDC
ENDR
	zing_step Zing_Shrink, 120, ZING_ALWAYS
	zing_step Zing_WithEscorts, $08, ZING_ALWAYS
	zing_step Zing_ChaseOn, $08, 15
	zing_step Zing_ChaseOn, $08, 0
	zing_step Zing_Dizzy, 90, ZING_ALWAYS
	zing_step Zing_ChaseOn, $0b, 120
	zing_step Zing_ChaseOn, $0b, 0
	zing_step Zing_Dizzy, 90, ZING_ALWAYS
	zing_step Zing_ChaseOn, $0e, 120
	zing_step Zing_ChaseOn, $0e, 0
	zing_step Zing_Dizzy, 90, ZING_ALWAYS
	zing_step Zing_ChaseOn, $10, 120
	zing_step Zing_ChaseOn, $10, 0
	zing_step Zing_Defeated, 0, ZING_ALWAYS

; ---------------------------------------------------------------------------
; Every frame

W4_KingZing::
	field OBJ_Y
	ld a, [hl]
	add a, ZING_STARTS_LOWER
	ld [hli], a
	jr nc, .got_y
	inc [hl]
.got_y:
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $07
	field ZING_SLOT
	ld [hl], a
	; the red one's colours, for the whole fight
	ld a, PAL_DKC2_ZINGERRED
	call AllocObjPalette
	ld [wSecondPalette], a
	; his sting
	ld d, b
	ld e, c
	push bc
	call AllocObject
	jr c, .no_sting
	push de
	ld hl, Init_KingZingSting
	call InitObject
	pop de
	field D2_A
	ld a, e
	ld [hli], a
	ld [hl], d
.no_sting:
	pop bc
	ld de, Zing_Pattern
	call Zing_EnterStep
	set_state W4_KingZingFights
	jp NextObject

W4_KingZingFights::
	; on which side of the player he is, for the next hit
	call W4_GetX
	ld a, [wPlayer + OBJ_X]
	ld l, a
	ld a, [wPlayer + OBJ_X + 1]
	ld h, a
	ld a, e
	sub l
	ld a, d
	sbc a, h
	sbc a, a
	field ZING_AWAY
	ld [hl], a

	field ZING_STEP
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call .run
	field OBJ_FLAGS
	bit 0, [hl]
	jp z, NextObject ; it was his last state
	call Zing_ShowFlash
	call AnimateObject
	jp NextObject

; State hl. Zero flag clear: this is its first frame.
.run:
	push hl
	field ZING_NEW
	ld a, [hl]
	ld [hl], $00
	or a
	ret

Zing_NextStep:
	field ZING_STEP
	ld a, [hli]
	ld d, [hl]
	add a, ZING_STEP_SIZE
	ld e, a
	jr nc, Zing_EnterStep
	inc d
Zing_EnterStep: ; de
	field ZING_STEP
	ld a, e
	ld [hli], a
	ld [hl], d
	set_byte ZING_NEW, $01
	inc de
	inc de
	inc de
	ld a, [de]
	field ZING_FLASH
	ld [hl], a
	or a
	jr nz, .got_count
	ld a, 63 ; without end: 63 frames until he moves
.got_count:
	field ZING_COUNT
	ld [hl], a
	; from standing
	xor a
	field ZING_SPEED
	ld [hli], a
	ld [hl], a
	ret

; a = speed / 16 or frames of the step
Zing_GetArg:
	field ZING_STEP
	ld a, [hli]
	ld h, [hl]
	ld l, a
	inc hl
	inc hl
	ld a, [hl]
	ret

; Red: 5 frames of 10 while he cannot be hurt
Zing_ShowFlash:
	field ZING_SLOT
	ld e, [hl]
	field ZING_FLASH
	ld a, [hl]
	or a
	jr z, .show
	cp ZING_ALWAYS
	jr z, .red
	dec [hl]
.count:
	cp 10
	jr c, .got_count
	sub 10
	jr .count
.got_count:
	cp 5
	jr c, .show
.red:
	ld a, [wSecondPalette]
	or a
	jr z, .show
	ld e, a
.show:
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $f8
	or e
	ld [hl], a
	ret

; Looks to the left (a = $20) or right (0), turning round if he does not.
Zing_Face:
	field OBJ_OAM_ATTR
	xor [hl]
	and $20
	ret z
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	ret nz ; he is turning
	set 7, [hl]
	ld de, OBJGFX_KINGZING_TURN
	field ZING_SMALL
	ld a, [hl]
	or a
	jr z, .set
	ld de, OBJGFX_ZINGER_TURN
.set:
	jp W4_SetAnim

Zing_FacePlayer:
	field ZING_AWAY
	ld a, [hl]
	cpl
	and $20
	jr Zing_Face

; The flying script
Zing_ShowFlight:
	field OBJ_ANIM_FLAGS
	res 7, [hl]
	ld de, OBJGFX_KINGZING_FLY
	field ZING_SMALL
	ld a, [hl]
	or a
	jr z, .set
	ld de, OBJGFX_ZINGER_WALK
.set:
	jp W4_SetAnim

; ---------------------------------------------------------------------------
; Along lines

; de = the point ZING_PATH - axis hl of the object; hl points at OBJ_X or
; OBJ_Y, a = 0 or 2: where it is in the point. Made positive, carry = it was not.
Zing_GetWay:
	push hl
	ld e, a
	field ZING_PATH
	ld a, [hli]
	ld h, [hl]
	add a, e
	ld l, a
	jr nc, .no_carry
	inc h
.no_carry:
	ld a, [hli]
	ld d, [hl]
	pop hl
	sub [hl]
	ld e, a
	inc hl
	ld a, d
	sbc a, [hl]
	ld d, a
	rlca
	ret nc
	xor a
	sub e
	ld e, a
	ld a, 0
	sbc a, d
	ld d, a
	scf
	ret

; The line from where he is to his point
Zing_SetLine:
	xor a
	ldh [hTempX], a ; ZING_LINE
	field OBJ_X
	xor a
	call Zing_GetWay
	jr nc, .right
	ld hl, hTempX
	set LINE_LEFT, [hl]
.right:
	srl d
	rr e ; half of it is below 256
	ld a, e
	ldh [hTempY], a
	field OBJ_Y
	ld a, 2
	call Zing_GetWay
	jr nc, .down
	ld hl, hTempX
	set LINE_UP, [hl]
.down:
	srl d
	rr e
	; e = way in Y, a = in X
	ldh a, [hTempY]
	cp e
	jr nc, .got_axes
	ld d, a
	ld a, e
	ld e, d
	ld hl, hTempX
	set LINE_STEEP, [hl]
.got_axes:
	; a = the longer one, e = the shorter
	inc e
	dec e
	jr nz, .divide
	ld hl, hTempX
	set LINE_STRAIGHT, [hl]
	xor a
	jr .got_ratio

.divide:
	; 256 * e / a; 0 stands for 256
	cp e
	jr nz, .not_even
	xor a
	jr .got_ratio
.not_even:
	ld d, a
	ld a, e
	ld l, 8
.next_bit:
	add a, a
	jr c, .fits
	cp d
	jr c, .no_fit
.fits:
	sub d
	scf
	jr .bit
.no_fit:
	or a
.bit:
	rl e
	dec l
	jr nz, .next_bit
	ld a, e
	or a
	jr nz, .got_ratio
	inc a
.got_ratio:
	field ZING_RATIO
	ld [hld], a
	ldh a, [hTempX]
	ld [hl], a ; ZING_LINE
	ret

; A frame along the line, $20/256 pixels a frame faster up to the speed of the
; step. carry = he is at the point.
Zing_Fly:
	call Zing_GetArg
	swap a
	ld d, a
	and $f0
	ld e, a
	ld a, d
	and $0f
	ld d, a ; de = the highest speed
	field ZING_SPEED
	ld a, [hl]
	add a, $20
	ld [hli], a
	jr nc, .no_carry
	inc [hl]
.no_carry:
	ld a, [hld]
	cp d
	jr c, .got_speed
	jr nz, .highest
	ld a, [hl]
	cp e
	jr c, .got_speed
.highest:
	ld a, e
	ld [hli], a
	ld [hl], d
.got_speed:
	field ZING_SPEED
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field ZING_LINE
	ld a, [hli]
	ldh [hTempX], a
	ld l, [hl]
	bit LINE_STRAIGHT, a
	push de
	ld a, l
	ld hl, 0
	call z, Cart_Scale
	pop de
	; de = along the longer axis, hl = along the shorter
	ldh a, [hTempX]
	bit LINE_STEEP, a
	jr z, .got_axes
	push de
	ld d, h
	ld e, l
	pop hl
.got_axes:
	push hl
	bit LINE_LEFT, a
	call nz, .negate
	field OBJ_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	pop de
	ldh a, [hTempX]
	bit LINE_UP, a
	call nz, .negate
	field OBJ_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	call ApplyVelocity
	; is it past the point? Then it has changed its side.
	field ZING_LINE
	ld a, [hl]
	bit LINE_STEEP, a
	jr nz, .steep
	and 1 << LINE_LEFT
	push af
	field OBJ_X
	xor a
	jr .check

.steep:
	rrca
	and 1
	push af
	field OBJ_Y
	ld a, 2
.check:
	call Zing_GetWay
	ld a, 0
	rla
	ld h, a
	ld a, e
	or d
	ld l, a
	pop af
	inc l
	dec l
	jr z, .there
	cp h
	jr nz, .there
	or a
	ret

.there:
	; to the very point
	field ZING_PATH
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_X
	call .copy
	field OBJ_Y
	call .copy
	scf
	ret

.copy:
	ld a, [de]
	inc de
	ld [hli], a
	ld a, [de]
	inc de
	ld [hl], a
	ret

.negate:
	xor a
	sub e
	ld e, a
	ld a, 0
	sbc a, d
	ld d, a
	ret

; On to the point after ZING_PATH
Zing_NextPoint:
	field ZING_PATH
	ld a, [hl]
	add a, 4
	ld [hli], a
	jr nc, .no_carry
	inc [hl]
.no_carry:
	ld a, [hld]
	cp HIGH(KingZing_Path.end)
	jp nz, Zing_SetLine
	ld a, [hl]
	cp LOW(KingZing_Path.end)
	jp nz, Zing_SetLine
	; fallthrough
Zing_FirstPoint:
	set_word ZING_PATH, KingZing_Path
	jp Zing_SetLine

Zing_FaceLine:
	field ZING_LINE
	ld a, [hl]
	bit LINE_STEEP, a
	jr z, .face
	field ZING_RATIO ; nearly straight up or down: he looks where he did
	ld d, a
	ld a, [hl]
	cp 30
	ret c
	ld a, d
.face:
	and 1 << LINE_LEFT
	swap a
	add a, a
	jp Zing_Face

; ---------------------------------------------------------------------------
; States

Zing_ReturnToPath:
	call nz, Zing_FirstPoint
	call Zing_FaceLine
	call Zing_Fly
	ret nc
	call Zing_NextPoint
	jp Zing_NextStep

Zing_FollowPath:
	call nz, Zing_SetLine ; the hit has thrown him off it
	call Zing_FaceLine
	call Zing_Fly
	ret nc
	jp Zing_NextPoint

; Thrown back
Zing_Hit:
	jr z, .fly
	ld de, OBJGFX_KINGZING_HIT
	call W4_SetAnim
	set_byte OBJ_ANIM_FLAGS, $80
	ld de, $0200
	field ZING_AWAY
	ld a, [hl]
	or a
	jr z, .got_side
	ld de, -$0200
.got_side:
	call W4_SetXVel
	set_word OBJ_YVEL, -$0200
	set_word OBJ_TARGET_YVEL, $0800
	set_word OBJ_YACCEL, $0030
	set_byte D2_TIMER, OBJGFX_KINGZING_HIT_TIME
.fly:
	call UpdateVelocity
	call ApplyVelocity
	; between the walls
	call W4_GetX
	ld hl, -KINGZING_LEFT
	add hl, de
	ld de, KINGZING_LEFT
	jr nc, .set_x
	ld de, -(KINGZING_RIGHT - KINGZING_LEFT)
	add hl, de
	jr nc, .got_x
	ld de, KINGZING_RIGHT
.set_x:
	field OBJ_X
	ld a, e
	ld [hli], a
	ld [hl], d
.got_x:
	call W4_Timer
	ret nz
	jp Zing_NextStep

Zing_Stunned:
	call nz, Zing_SetTimer
	call W4_Timer
	ret nz
	; the script that follows begins anew
	call Zing_ShowFlight
	jp Zing_NextStep

Zing_SetTimer:
	call Zing_GetArg
	field D2_TIMER
	ld [hl], a
	ret

; Himself again: the pictures of the hit backwards
Zing_Turn:
	jr z, .wait
	ld de, OBJGFX_KINGZING_RECOVER
	call W4_SetAnim
	set_byte D2_TIMER, OBJGFX_KINGZING_RECOVER_TIME
.wait:
	call W4_Timer
	ret nz
	call Zing_ShowFlight
	jp Zing_NextStep

; After the player, for as long as he is red...
Zing_Chase:
	call Zing_ChasePlayer
	field ZING_COUNT
	ld a, [hl]
	cp 2 * 82 + 1
	jr z, .fire
	cp 82 + 1
	jr z, .fire
	cp 1
	jr nz, Zing_CountChase
.fire:
	; not from outside of the picture, which is smaller than the GBA's: they came 20 to 30 frames after they could be seen
	far_call Dkc2_IsOnScreen
	call c, Zing_FireStings
	jr Zing_CountChase

; ...or until he is hit
Zing_ChaseOn:
	call Zing_ChasePlayer
Zing_CountChase:
	field ZING_COUNT
	dec [hl]
	ret nz
	call Zing_GetFlash
	or a
	ret z
	jp Zing_NextStep

; a = the third number of the step
Zing_GetFlash:
	field ZING_STEP
	ld a, [hli]
	ld h, [hl]
	ld l, a
	inc hl
	inc hl
	inc hl
	ld a, [hl]
	ret

; Every 64 frames he takes a new direction, one of eight; for the last 15 of
; them he slows down.
Zing_ChasePlayer:
	jr z, .not_new
	ld de, 0
	call W4_SetXVel
	call W4_SetYVel
.not_new:
	call Zing_FacePlayer
	field ZING_COUNT
	ld a, [hl]
	and $3f
	jr z, .steer
	cp 15
	jr nz, .move
	; stops, half as fast as he sets out
	call Zing_GetArg
	srl a
	call .set_accel
	xor a
	field OBJ_TARGET_XVEL
	ld [hli], a
	ld [hl], a
	field OBJ_TARGET_YVEL
	ld [hli], a
	ld [hl], a
	jr .move

.steer:
	call Zing_GetArg
	call .set_accel
	ld de, wPlayer + OBJ_X
	field OBJ_X
	call .get_target
	field OBJ_TARGET_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	ld de, wPlayer + OBJ_Y
	field OBJ_Y
	call .get_target
	field OBJ_TARGET_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
.move:
	call UpdateVelocity
	jp ApplyVelocity

.set_accel:
	ld e, a
	field OBJ_XACCEL
	ld a, e
	ld [hli], a
	ld [hl], 0
	field OBJ_YACCEL
	ld a, e
	ld [hli], a
	ld [hl], 0
	ret

; de = speed towards the coordinate at de from that at hl; none if they are
; less than 16 apart
.get_target:
	ld a, [de]
	sub [hl]
	inc e
	inc l
	push af
	ld a, [de]
	ld d, a
	pop af
	ld e, a
	ld a, d
	sbc a, [hl]
	ld d, a
	; -16 to 16?
	ld hl, 16
	add hl, de
	ld a, h
	or a
	jr nz, .go
	ld a, l
	cp 33
	jr nc, .go
	ld de, 0
	ret

.go:
	push de
	call Zing_GetArg
	pop de
	swap a
	ld e, a
	and $0f
	ld l, a
	ld a, e
	and $f0
	ld e, a
	bit 7, d
	ld d, l
	ret z
	jp Zing_Fly.negate

; Eight stings, one to every side
Zing_FireStings:
	ld de, .speeds
.next:
	push de
	push bc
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
	push de
	call AllocObject
	pop de
	jr c, .none_free
	push de
	ld hl, Init_KingZingShot
	call InitObject
	pop de
	field OBJ_X
	ldh a, [hTempX]
	ld [hli], a
	ldh a, [hTempX + 1]
	ld [hl], a
	field OBJ_Y
	ldh a, [hTempY]
	ld [hli], a
	ldh a, [hTempY + 1]
	ld [hl], a
	field OBJ_XVEL
	call Zing_Fly.copy
	field OBJ_YVEL
	call Zing_Fly.copy
	field OBJ_FRAME
	call Zing_Fly.copy
.none_free:
	pop bc
	pop de
	ld a, e
	add a, 6
	ld e, a
	jr nc, .no_carry
	inc d
.no_carry:
	cp LOW(.speeds_end)
	jr nz, .next
	ld a, OBJGFX_SFX_SLASH
	ld [wSFXQueue + OBJGFX_SFX_SLASH_CH], a
	ret

DEF DIAGONAL EQU ZING_SHOT_SPEED * 181 / 256
.speeds:
	dw 0, -ZING_SHOT_SPEED, OBJGFX_KINGZINGSHOT_0
	dw DIAGONAL, -DIAGONAL, OBJGFX_KINGZINGSHOT_1
	dw ZING_SHOT_SPEED, 0, OBJGFX_KINGZINGSHOT_2
	dw DIAGONAL, DIAGONAL, OBJGFX_KINGZINGSHOT_3
	dw 0, ZING_SHOT_SPEED, OBJGFX_KINGZINGSHOT_4
	dw -DIAGONAL, DIAGONAL, OBJGFX_KINGZINGSHOT_5
	dw -ZING_SHOT_SPEED, 0, OBJGFX_KINGZINGSHOT_6
	dw -DIAGONAL, -DIAGONAL, OBJGFX_KINGZINGSHOT_7
.speeds_end:

; Smoke comes out of him, then he is small
Zing_Shrink:
	call nz, Zing_SetTimer
	call W4_Timer
	jp z, Zing_NextStep
	ld a, [hl]
	cp 60
	jp z, Zing_SpawnPuff
	cp 45
	jp z, Zing_SpawnPuff
	cp 30
	ret nz
	call Zing_SpawnPuff
	set_byte ZING_SMALL, $01 ; his sting object goes with it
	set_byte OBJ_HITBOX, OBJGFX_ZINGER_BOX
	jp Zing_ShowFlight

; Four Zingers fly round him: as long as one is left he cannot be hurt.
Zing_WithEscorts:
	push af
	call nz, .spawn
	pop af
	call Zing_ChasePlayer
	field ZING_COUNT
	dec [hl]
	field ZING_ANGLE
	inc [hl]
	field ZING_ESCORTS
	ld a, [hl]
	or a
	ret nz
	jp Zing_NextStep

.spawn:
	xor a
	field ZING_ANGLE
	ld [hl], a
	field ZING_ESCORTS
	ld [hl], a
.next:
	push af ; its number
	ld d, b
	ld e, c
	push bc
	push de
	call AllocObject
	pop de
	jr c, .none_free
	push de
	ld hl, Init_KingZingEscort
	call InitObject
	pop de
	field D2_A
	ld a, e
	ld [hli], a
	ld [hl], d
	ld hl, sp + 3
	ld d, [hl]
	field ESCORT_ANGLE
	ld a, d
	rrca
	rrca
	ld [hl], a
	; one after the other, 15 frames apart
	ld a, d
	swap a
	sub d
	inc a
	field ESCORT_WAIT
	ld [hli], a
	ld [hl], 0
	pop bc
	field ZING_ESCORTS
	inc [hl]
	jr .go_on

.none_free:
	pop bc
.go_on:
	pop af
	inc a
	cp 4
	jr c, .next
	ret

; Dizzy: he trembles
Zing_Dizzy:
	jr z, .go_on
	call Zing_SetTimer
	call W4_GetX
	field ZING_HOME
	ld a, e
	ld [hli], a
	ld [hl], d
.go_on:
	field ZING_ANGLE
	ld a, [hl]
	add a, 32
	ld [hl], a
	ld d, 6
	call Zing_Swing
	field ZING_HOME
	ld d, OBJ_X
	call Zing_SetFrom
	call W4_Timer
	ret nz
	jp Zing_NextStep

; a = d * sin(a), a turn is 256
Zing_Swing:
	push de
	ld e, a
	ld d, 0
	ld hl, Zing_Sine
	add hl, de
	ld a, [hl]
	ld e, a
	rlca
	sbc a, a
	ld d, a
	sla e
	rl d
	pop af
	call Cart_Scale
	ld a, l
	ret

; field d of the object = the word at hl + a (signed)
Zing_SetFrom:
	ld e, a
	push de
	rlca
	sbc a, a
	ld d, a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	pop de
	push hl
	ld e, d
	ld d, HIGH(wObjects)
	ld h, d
	ld l, e
	add hl, bc
	pop de
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

Zing_Sine:
FOR I, 256
	db MUL(SIN(I * 256), 127.0) >> 16
ENDR

; Beaten: in wider and wider circles down and out of the picture.
Zing_Defeated:
	jr z, .fly
	set_byte OBJ_COLLISION, 0
	set_byte OBJ_LAYER, 0
	set_byte ZING_ANGLE, 64
	set_byte ZING_RATIO, 3 ; radius
	set_byte D2_TIMER, 0
	call W4_GetX
	field ZING_HOME
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_Y
	ld a, [hli]
	ld d, [hl]
	field ZING_HOME_Y
	ld [hli], a
	ld [hl], d
	ld a, OBJGFX_SFX_KUDGEL_GONE
	ld [wSFXQueue + OBJGFX_SFX_KUDGEL_GONE_CH], a
.fly:
	field D2_TIMER
	inc [hl]
	ld a, [hl]
	ld e, a
	and $0f
	push de
	call z, Zing_SpawnPuff
	pop de
	ld a, e
	and $07
	jr nz, .no_turn
	field ZING_RATIO
	inc [hl]
	field OBJ_OAM_ATTR
	ld a, [hl]
	xor $20
	ld [hl], a
.no_turn:
	; 1.25 pixels a frame
	ld a, e
	and $03
	ld a, 1
	jr nz, .got_way
	inc a
.got_way:
	field ZING_HOME_Y
	add a, [hl]
	ld [hli], a
	jr nc, .no_carry
	inc [hl]
.no_carry:
	field ZING_ANGLE
	ld a, [hl]
	add a, 6
	ld [hl], a
	push af
	call .get_swing
	field ZING_HOME_Y
	ld d, OBJ_Y
	call Zing_SetFrom
	pop af
	add a, 64
	call .get_swing
	field ZING_HOME
	ld d, OBJ_X
	call Zing_SetFrom
	; out of the picture?
	field D2_TIMER
	ld a, [hl]
	cp 200
	jr nc, .over
	field OBJ_Y
	ldh a, [hCameraY]
	ld e, a
	ld a, [hli]
	sub e
	ld e, a
	ldh a, [hCameraY + 1]
	ld d, a
	ld a, [hl]
	sbc a, d
	ret c
	jr nz, .over
	ld a, e
	cp 144 + 32
	ret c
.over:
	push bc
	rst_farcall Dkc2_SpawnKingZingPrize
	ld bc, $0000
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	jr z, .on_foot
	rst_farcall Player_LeaveAnimal
.on_foot:
	pop bc
	jp DeleteObjectForGood ; or he would be back when his place comes into view

.get_swing:
	field ZING_RATIO
	ld d, [hl]
	jp Zing_Swing

Zing_SpawnPuff:
	push bc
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
	call AllocObject
	jr c, .none_free
	ld hl, Init_KingZingPuff
	call InitObject
	field OBJ_X
	ldh a, [hTempX]
	ld [hli], a
	ldh a, [hTempX + 1]
	ld [hl], a
	field OBJ_Y
	ldh a, [hTempY]
	ld [hli], a
	ldh a, [hTempY + 1]
	ld [hl], a
.none_free:
	pop bc
	ret

W4_KingZingPuff::
	call W4_Timer
	call z, DeleteObject
	field OBJ_FLAGS
	bit 0, [hl]
	call nz, AnimateObject
	jp NextObject

; ---------------------------------------------------------------------------
; Contact

; bc = he: an egg has hit him where it hurts
Zing_CountHit:
	field ZING_FLASH
	ld a, [hl]
	or a
	ret nz
	ld a, OBJGFX_SFX_KROW_HIT
	ld [wSFXQueue + 1], a
	jp Zing_NextStep

Zing_HurtPlayer:
	rst_farcall HurtPlayer
	ret

; Zero flag set = the player touches it; else what touches it is used up.
Zing_WhatTouches:
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret z
	rst_farcall Dkc2_UseUpObject
	or 1
	ret

W4_TouchKingZing::
	call Zing_IsAtSting
	push af
	call Zing_WhatTouches
	jr z, .player
	pop af
	jr c, Zing_CountHit
	field ZING_SMALL
	ld a, [hl]
	or a
	jr nz, Zing_CountHit
	; the rest of him is hard
	ld a, OBJGFX_SFX_THUD
	ld [wSFXQueue + 3], a
	ret

.player:
	pop af
	jr Zing_HurtPlayer

; carry = the egg that touches him also touches his sting, which counts then:
; both are asked on the GBA, but here an egg is gone after the first.
; The boxes: -16 to -4 and 0 to 16 for the sting, -8 to 8 and -16 to 0 for eggs
Zing_IsAtSting:
	ld hl, hContactObject
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, wObjects + OBJ_Y
	add hl, de
	ld d, h
	ld e, l
	field OBJ_Y
	ld a, [de]
	sub [hl]
	cp 32
	ret nc
	ld a, e
	sub OBJ_Y - OBJ_X
	ld e, a
	field OBJ_X
	ld a, [de]
	sub [hl]
	ld e, a
	field OBJ_OAM_ATTR
	bit 5, [hl]
	ld a, e
	jr z, .right
	cpl
	inc a
.right:
	add a, 24
	cp 28
	ret

; His sting, as long as he is big. D2_A (word) = he.
W4_KingZingSting::
	field D2_A
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, wObjects
	add hl, de
	ld d, h
	ld e, l
	ld hl, ZING_SMALL
	add hl, de
	ld a, [hl]
	or a
	jr nz, .gone
	; at the same place, the same way round
	ld hl, OBJ_OAM_ATTR
	add hl, de
	ld a, [hl]
	field OBJ_OAM_ATTR
	ld [hl], a
	ld hl, OBJ_X
	add hl, de
	ld d, h
	ld e, l
	field OBJ_X
	call Zing_Fly.copy
	ld a, e
	add a, OBJ_Y - OBJ_X - 2
	ld e, a
	field OBJ_Y
	call Zing_Fly.copy
	jp NextObject

.gone:
	call DeleteObject
	jp NextObject

W4_TouchKingZingSting::
	call Zing_WhatTouches
	jp z, Zing_HurtPlayer
	push bc
	field D2_A
	ld a, [hli]
	ld b, [hl]
	ld c, a
	call Zing_CountHit
	pop bc
	ret

; What he shoots
W4_KingZingShot::
	call ApplyVelocity
	call DespawnIfOutOfRange
	jp NextObject

W4_TouchKingZingShot::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	jp z, Zing_HurtPlayer
	ret

; ---------------------------------------------------------------------------
; The Zingers round him. D2_A (word) = he.

W4_KingZingEscort::
	; still in that state?
	field D2_A
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, wObjects + ZING_STEP
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, [hli]
	cp LOW(Zing_WithEscorts)
	jr nz, .over
	ld a, [hl]
	cp HIGH(Zing_WithEscorts)
	jr nz, .over
	field ESCORT_WAIT
	ld a, [hli]
	ld e, a
	or [hl]
	jr z, .fly
	ld a, e
	sub 1
	ld e, a
	ld a, [hl]
	sbc a, 0
	ld [hld], a
	ld [hl], e
	or e
	jp nz, NextObject
	; there it is
	call .follow
	call Zing_SpawnPuff
	field OBJ_FLAGS
	set 4, [hl]
	set_byte OBJ_COLLISION, $04
.fly:
	call .follow
	; his picture and his side: the tiles are sent once for all of them then
	field D2_A
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, wObjects + OBJ_OAM_ATTR
	add hl, de
	ld a, [hli]
	and $20
	ldh [hTempX], a
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_FRAME
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_OAM_ATTR
	ld a, [hl]
	and ~$20
	ld e, a
	ldh a, [hTempX]
	or e
	ld [hl], a
	call DrawObject
	jp NextObject

.over:
	call DeleteObject
	jp NextObject

.follow:
	field D2_A
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, wObjects
	add hl, de
	push hl
	ld de, ZING_ANGLE
	add hl, de
	ld a, [hl]
	field ESCORT_ANGLE
	add a, [hl]
	push af
	ld d, ZING_RADIUS
	call Zing_Swing
	cpl
	inc a ; up is less
	pop de
	pop hl
	push hl
	push de
	ld de, OBJ_Y
	add hl, de
	ld d, OBJ_Y
	call Zing_SetFrom
	pop af
	add a, 64
	ld d, ZING_RADIUS
	call Zing_Swing
	pop hl
	ld de, OBJ_X
	add hl, de
	ld d, OBJ_X
	jp Zing_SetFrom

W4_TouchKingZingEscort::
	call Zing_WhatTouches
	jp z, Zing_HurtPlayer
	; one less, but only for a while
	call W4_EscortFalls
	set_byte OBJ_COLLISION, 0
	field OBJ_FLAGS
	res 4, [hl]
	field ESCORT_WAIT
	ld a, LOW(ZING_ESCORT_BACK)
	ld [hli], a
	ld [hl], HIGH(ZING_ESCORT_BACK)
	push bc
	field D2_A
	ld a, [hli]
	ld b, [hl]
	ld c, a
	field ZING_ESCORTS
	dec [hl]
	pop bc
	ret

; What falls is an object of its own
W4_EscortFalls:
	push bc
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
	call AllocObject
	jr c, .none_free
	ld hl, Init_KingZingEscortFalls
	call InitObject
	field OBJ_X
	ldh a, [hTempX]
	ld [hli], a
	ldh a, [hTempX + 1]
	ld [hl], a
	field OBJ_Y
	ldh a, [hTempY]
	ld [hli], a
	ldh a, [hTempY + 1]
	ld [hl], a
	ld a, OBJGFX_SFX_KROW_HIT
	ld [wSFXQueue + 1], a
.none_free:
	pop bc
	ret

W4_KingZingEscortFalls::
	call UpdateVelocity
	call ApplyVelocity
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; ---------------------------------------------------------------------------

Init_KingZingSting:
	obj_byte OBJ_FLAGS, $01
	obj_handler W4_KingZingSting
	obj_touch W4_TouchKingZingSting
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_HITBOX, OBJGFX_KINGZING_STING_BOX
	obj_end

Init_KingZingShot:
	obj_byte OBJ_FLAGS, $11
	obj_handler W4_KingZingShot
	obj_touch W4_TouchKingZingShot
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, OBJGFX_KINGZINGSHOT_BOX
	obj_byte OBJ_PALETTE, OBJGFX_KINGZINGSHOT_PAL
	obj_end

Init_KingZingEscort:
	obj_byte OBJ_FLAGS, $01
	obj_handler W4_KingZingEscort
	obj_touch W4_TouchKingZingEscort
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, OBJGFX_ZINGER_BOX
	obj_byte OBJ_PALETTE, OBJGFX_ZINGER_PAL
	obj_end

Init_KingZingEscortFalls:
	obj_byte OBJ_FLAGS, $11
	obj_handler W4_KingZingEscortFalls
	obj_byte OBJ_LAYER, $00
	obj_byte OBJ_PALETTE, OBJGFX_ZINGER_PAL
	obj_word OBJ_ANIM, OBJGFX_ZINGER_DEFEATED
	obj_word OBJ_TARGET_YVEL, $0800
	obj_word OBJ_YACCEL, $0030
	obj_end

Init_KingZingPuff:
	obj_byte OBJ_FLAGS, $11
	obj_handler W4_KingZingPuff
	obj_byte OBJ_LAYER, $00
	obj_byte OBJ_PALETTE, OBJGFX_PUFF_PAL
	obj_word OBJ_ANIM, OBJGFX_PUFF_ANIM
	obj_byte D2_TIMER, 18
	obj_end

; ---------------------------------------------------------------------------
; Rambi Rumble: King Zing comes after the Kong from the start of the lower half of
; the level on, along lines, until its last wall. Nothing hurts him.
; GBA: class 146, KingZingChase_Init, _StateChase, MapNav_Step

INCLUDE "build/gen/objects/kingzing_chase.inc" ; KingZing_Chase

DEF CHASE_NEXT EQU D2_A   ; (word) the next line
DEF CHASE_NEAR EQU 48     ; he waits until the Kong is not further above him

W4_KingZingWaits::
	ld de, wPlayer + OBJ_Y
	field OBJ_Y
	call W4_Distance
	jr nc, .far
	cp CHASE_NEAR
	jr nc, .far
	call MarkObjectSpawnDone
	set_word CHASE_NEXT, KingZing_Chase
	set_byte D2_TIMER, 0
	set_state W4_KingZingChase
	ld a, SONG_DKC2_BadBirdRag
	call PlaySong
	jp NextObject

.far:
	call DespawnIfOutOfRange
	jp NextObject

W4_KingZingChase::
	field D2_TIMER
	ld a, [hl]
	or a
	jr nz, .fly
	field CHASE_NEXT
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld a, [de]
	or a
	jr z, .hover ; the last line is done
	inc de
	field D2_TIMER
	ld [hl], a
	field OBJ_XVEL
	call .copy_word
	field OBJ_YVEL
	call .copy_word
	field CHASE_NEXT
	ld a, e
	ld [hli], a
	ld [hl], d
	field D2_TIMER
.fly:
	dec [hl]
	call ApplyVelocity
.hover:
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	call z, Zing_ShowFlight
	; he looks where he flies
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	jr z, .draw
	ld a, [hl]
	rlca
	sbc a, a
	and $20
	call Zing_Face
.draw:
	call AnimateObject
	jp NextObject

.copy_word:
	ld a, [de]
	inc de
	ld [hli], a
	ld a, [de]
	inc de
	ld [hl], a
	ret

; An egg or a barrel is gone and does nothing to him.
W4_TouchKingZingChase::
	call Zing_WhatTouches
	jp z, Zing_HurtPlayer
	ret
