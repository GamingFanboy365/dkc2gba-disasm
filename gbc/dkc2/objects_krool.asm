; Donkey Kong Country 2: Kaptain K. Rool, in K. Rool Duel and Krocodile Kore.
;
; He shoots cannonballs, barrels, clouds of gas; between two rounds his gun draws
; in air, and the Kongs with it. A cannonball thrown at him then jams the gun. On
; the way he sets out across the room, seen and unseen.
; GBA: gKRoolAttacks (a list of steps per room), KRool_State*, KRoolShot*,
; KRoolGas*, CapturedDonkeyKong_*. Places, speeds and times are the GBA's.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/levels.inc"

DEF LEVEL_KORE EQU $0b

DEF KROOL_GROUND  EQU 152 ; the ship's deck
DEF KORE_GROUND   EQU 143
DEF KROOL_LEFT    EQU 99  ; running, he begins to stop here
DEF KROOL_RIGHT   EQU 300
DEF KROOL_NEAR    EQU 39  ; so near he strikes when he draws in air
DEF KROOL_ROOM    EQU 480 ; both rooms are so wide
DEF KROOL_OUT     EQU 470 ; through the wall
DEF KORE_WATER_X  EQU 240 ; where he comes down in the end
DEF KORE_WATER_Y  EQU 67
DEF KROOL_FLAG_SEEN EQU 7 ; level flag: the first scene has been shown

; Fields; $32 is D2_TIMER
DEF KR_STEP  EQU $2e ; (word) in his list
DEF KR_LOOP  EQU $30 ; (word) the last NextA
DEF KR_NEW   EQU $33 ; not 0: first frame of the state
DEF KR_STATE EQU $34 ; (word) routine
DEF KR_SUB   EQU $36 ; part of the state
DEF KR_SHOW  EQU $38 ; 0 seen, 1 half, 2 not at all
DEF KR_OTHER EQU $39 ; packed slot of Donkey Kong in the scenes, else of the ball that stays spiked
DEF KR_X     EQU $3a ; (word) what the camera looks at
DEF KR_WATCH EQU $3c ; not 0: it looks there

; Shots
DEF SHOT_SPEED  EQU $2e      ; (word) up and down, or steps of the circle / 256
DEF SHOT_AGE    EQU $30      ; (word)
DEF SHOT_AMP    EQU D2_A     ; table of the circle it flies in, 0-2
DEF SHOT_ANGLE  EQU D2_A + 1 ; in 256ths
DEF SHOT_SUB    EQU D2_B     ; its fraction
DEF SHOT_DX     EQU $37      ; where on the circle it is
DEF SHOT_DY     EQU $38
DEF SHOT_LEFT   EQU $39      ; not 0: the circle runs the other way
DEF SHOT_LIFE   EQU $3b      ; for the cannonball it becomes

; Donkey Kong
DEF DK_DOES     EQU D2_A     ; DK_*
DEF DK_BOUNCED  EQU D2_A + 1
DEF DK_FALLS EQU 0 ; at his rope into the room, then waits
DEF DK_RISES EQU 1 ; out of it
DEF DK_FREE  EQU 2 ; without the rope
DEF DK_WAITS EQU 3 ; where he is
DEF DK_FEET  EQU 100

; Kinds of shots
	RSRESET
DEF SHOT_BALL         RB 1 ; at rest it can be thrown
DEF SHOT_SPIKED       RB 1 ; when its spikes are gone
DEF SHOT_PAIR         RB 1 ; two, one of which keeps them
DEF SHOT_STRAIGHT     RB 5 ; higher to lower
DEF SHOT_BARREL       RB 1 ; with a cannonball in it
DEF SHOT_BOUNCE       RB 3
DEF SHOT_BOUNCEBARREL RB 1
DEF SHOT_WEAVE        RB 3 ; flies in circles
DEF SHOT_WEAVEBARREL  RB 1
DEF SHOT_ICE          RB 3
DEF SHOT_REDGAS       RB 1 ; bounces
DEF SHOT_VIOLETGAS    RB 1 ; flies in circles
DEF SHOT_FISH         RB 1

DEF KANIM_THROWS EQU $0d ; the Kong throws a barrel
DEF KIND_GAS EQU $20 ; OBJ_KIND of a cloud: this and FX_*
DEF KROOL_MASK EQU $04 ; contact: the player and what he throws

; What a gas does to the Kong, or a scene. These bytes belong to bonus rooms, Krow
; and the animals, none of which are here.
DEF wKRoolBall    EQU wBonusLeft        ; packed slot of the cannonball to throw, 0 = none
DEF wKongFx       EQU wKrowBeaten       ; FX_*
DEF wKongFxTime   EQU wKrowEggs
DEF wKongHandler  EQU wBonusSeconds     ; (3 bytes) the player's bank and routine
DEF wKongJoy      EQU wWebPlatformDelay ; buttons while a scene holds him: held, pressed
DEF wKongPresses  EQU wWebPlatformDelay ; in the ice: how often he has struggled
DEF wKongShift    EQU wRattlyCharge     ; and where that has moved him to
DEF wKRoolLife    EQU wRattlyJump       ; frames / 4 that the cannonball has left
DEF FX_NONE   EQU 0
DEF FX_ICE    EQU 1 ; frozen
DEF FX_SLOW   EQU 2 ; half as fast
DEF FX_MIRROR EQU 3 ; left and right change places
DEF FX_HOLD   EQU 4 ; a scene: he stands still
DEF ICE_PRESSES EQU 30
DEF ICE_FLOATS  EQU 99 ; frames he hangs in the air
DEF FX_TIME     EQU 150 ; two frames each
DEF FX_WARNING  EQU 30
; WRAM bank 4, behind the list of free palette slots
DEF wKRoolPalettes EQU $d690 ; (24 bytes) slots 1-3 as they were

SECTION "DKC2 K. Rool bank number", ROMX[$4000], BANK[$c6]
	db $c6 ; rst_farcall restores the bank from here

SECTION "DKC2 K. Rool", ROMX, BANK[$c6]

DEF OBJ_LIB EQUS "KR"
INCLUDE "dkc2/objects_helpers.inc"
INCLUDE "dkc2/objects_helpers_more.inc"

MACRO kr_anim
	ld de, Anim_Dkc2_\1
	call KR_SetAnim
ENDM
MACRO kr_sound
	ld a, \1
	ld [wSFXQueue + \1_CH], a
ENDM
; Sounds; _CH = channel less 1
DEF SFX_BANG EQU $12
DEF SFX_BANG_CH EQU 3
DEF SFX_SHOT EQU OBJGFX_SFX_FIRE
DEF SFX_SHOT_CH EQU OBJGFX_SFX_FIRE_CH
DEF SFX_THUD EQU $16
DEF SFX_THUD_CH EQU 3
DEF SFX_HURT EQU OBJGFX_SFX_KROW_HIT
DEF SFX_HURT_CH EQU 1
DEF SFX_WATER EQU OBJGFX_SFX_LAVA
DEF SFX_WATER_CH EQU OBJGFX_SFX_LAVA_CH
DEF SFX_CLANG EQU OBJGFX_SFX_HOOK
DEF SFX_CLANG_CH EQU 1

; ---------------------------------------------------------------------------
; What he does: state and three numbers (word, word, byte)
DEF KR_SIZE EQU 7
MACRO kr ; state, a, b, c
	dw KRool_\1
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
	IF _NARG > 3
		db \4
	ELSE
		db 0
	ENDC
ENDM
MACRO kr_shots ; first of the kind, speed, time, which of them...
	DEF SHOTS_KIND = \1
	DEF SHOTS_SPEED = \2
	DEF SHOTS_TIME = \3
	SHIFT 3
	REPT _NARG
		kr Shoot, SHOTS_KIND + \1, SHOTS_SPEED, SHOTS_TIME
		SHIFT
	ENDR
ENDM
MACRO kr_across
	kr Run, 1024, 32
	kr Turn
ENDM

KRool_Airship:
	kr FirstIntro
	kr NextA
	kr Wait, 60
	kr Shoot, SHOT_BALL, 768
	kr Wait, 60
	kr_across
	kr Vacuum, 240, 160
	kr NextB
	kr Hit, 0, 768

	kr NextA
	kr Wait, 60
	kr Shoot, SHOT_SPIKED, 768
	kr_across
	kr_across
	kr Vacuum, 225, 160
	kr NextB
	kr Hit, 0, 768

	kr NextA
	kr Wait, 60
	kr Shoot, SHOT_PAIR, 0, 70
	kr_across
	kr_across
	kr_across
	kr Vacuum, 210, 160
	kr NextB
	kr Hit, 0, 896
	kr Finale, 0
	kr Wait, 60

	kr NextA
	kr Wait, 30
	kr Shoot, SHOT_STRAIGHT + 2, 640, 45
	kr Wait, 45
	kr Shoot, SHOT_STRAIGHT + 4, 640, 45
	kr_shots SHOT_STRAIGHT, 640, 45, 0, 2, 2, 4, 0, 4, 0
	kr Wait, 15
	kr Shoot, SHOT_BARREL, 640
	kr Wait, 60
	kr Vacuum, 210, 416
	kr NextB
	kr Hit, 0, 896
	kr Wait, 30
	kr_across

	kr NextA
	kr Wait, 30
	kr Shoot, SHOT_BOUNCE + 2, 384, 60
	kr Wait, 20
	kr_shots SHOT_BOUNCE, 384, 60, 1, 2, 1, 0, 1, 0, 1
	kr Wait, 20
	kr Shoot, SHOT_BOUNCEBARREL, 384
	kr Wait, 120
	kr Vacuum, 210, 416
	kr NextB
	kr Hit, 0, 1024
	kr Wait, 30
	kr_across

	kr NextA
	kr Wait, 30
	kr Shoot, SHOT_WEAVE + 2, 192
	kr Wait, 180
	kr Shoot, SHOT_WEAVE + 1, 200
	kr Wait, 180
	kr Shoot, SHOT_WEAVE + 0, 208
	kr Wait, 180
	kr Shoot, SHOT_WEAVE + 2, 192, 20
	kr Shoot, SHOT_WEAVE + 2, 192
	kr Wait, 180
	kr Shoot, SHOT_WEAVE + 1, 200, 20
	kr Shoot, SHOT_WEAVE + 1, 200
	kr Wait, 180
	kr Shoot, SHOT_WEAVE + 0, 208, 20
	kr Shoot, SHOT_WEAVE + 0, 208
	kr Wait, 180
	kr Shoot, SHOT_WEAVEBARREL, 256
	kr Wait, 150
	kr Vacuum, 210, 416
	kr NextB
	kr Hit, 0, 1024
	kr Finale, 0
	kr Wait, 60
	kr Show, 0

.ice: ; these names are for trying things out
	kr NextA
	kr Wait, 30
	kr Shoot, SHOT_ICE + 1, 432, 35
	kr Shoot, SHOT_ICE + 1, 432, 35
	kr Shoot, SHOT_ICE + 1, 432
	kr Wait, 60
	kr Run, 320, 3
	kr Turn
	kr Show, 1
	kr Run, 448, 5
	kr Turn
	kr Show, 2
	kr Run, 448, 5
	kr Turn
	kr Show, 1
	kr Shoot, SHOT_BALL, 768
	kr Show, 0
	kr Vacuum, 240, 560
	kr NextB
	kr Hit, 0, 1152

.red_gas:
	kr NextA
	kr_across
	kr Wait, 15
	kr Shoot, SHOT_REDGAS, 448, 35
	kr Shoot, SHOT_REDGAS, 448, 35
	kr Shoot, SHOT_REDGAS, 448
	kr Wait, 120
	kr Shoot, SHOT_STRAIGHT + 2, 640, 40
	kr Shoot, SHOT_STRAIGHT + 2, 640, 40
	kr Shoot, SHOT_STRAIGHT + 2, 640
	kr Wait, 30
	kr Shoot, SHOT_BALL, 768
	kr Vacuum, 240, 560
	kr Wait, 30
	kr NextB
	kr Hit, 0, 1152

.violet_gas:
	kr NextA
	kr_across
	kr Wait, 15
	kr Shoot, SHOT_VIOLETGAS, 208, 80
	kr Shoot, SHOT_VIOLETGAS, 208, 80
	kr Shoot, SHOT_VIOLETGAS, 208
	kr Wait, 170
	kr Wait, 170
	kr Vacuum, 240, 672
	kr GunJammed, 0
	kr Wait, 30
	kr Vacuum, 240, 672
	kr GunJammed, 0
	kr Wait, 30
	kr Vacuum, 240, 672
	kr GunJammed, 0
	kr Wait, 30
.last_round:
	kr Vacuum, 240, 672
	kr GunJammed, 1
	kr Show, 0
	kr Vacuum, 240, 672
	kr Wait, 30
	kr NextB
	kr Hit, 1, 1280
	kr Finale, 1
	kr KnockedOut

KRool_Kore:
	kr GunExplodes, 120
	kr Wait, 30
	kr Shoot, SHOT_FISH, 0
	kr Recover, 80
	kr Wait, 120

	kr NextA
	kr Shoot, SHOT_ICE + 1, 512
	kr Wait, 80
	kr_shots SHOT_STRAIGHT, 384, 70, 2, 2, 4, 0
	kr_shots SHOT_STRAIGHT, 384, 60, 4, 0
	kr Shoot, SHOT_STRAIGHT + 2, 384, 50
	kr Wait, 100
	kr Shoot, SHOT_ICE + 1, 512
	kr Shoot, SHOT_ICE + 0, 512
	kr Wait, 100
	kr Shoot, SHOT_STRAIGHT + 4, 384, 50
	kr Shoot, SHOT_STRAIGHT + 0, 384, 49
	kr Shoot, SHOT_STRAIGHT + 4, 384, 49
	kr Shoot, SHOT_STRAIGHT + 0, 384, 48
	kr Shoot, SHOT_STRAIGHT + 4, 384, 47
	kr Shoot, SHOT_STRAIGHT + 0, 384, 47
	kr Shoot, SHOT_STRAIGHT + 4, 384, 46
	kr Shoot, SHOT_STRAIGHT + 0, 384, 46
	kr Shoot, SHOT_STRAIGHT + 4, 384, 45
	kr Shoot, SHOT_STRAIGHT + 0, 384
	kr Wait, 90
	kr Shoot, SHOT_ICE + 1, 512, 45
	kr Shoot, SHOT_ICE + 1, 512, 45
	kr Shoot, SHOT_ICE + 1, 512
	kr Wait, 90
	kr Shoot, SHOT_STRAIGHT + 2, 384, 50
	FOR T, 50, 36, -2
		kr Shoot, SHOT_STRAIGHT + 2, 384, T
	ENDR
	kr Wait, 90
	kr Shoot, SHOT_ICE + 1, 384, 50
	kr Shoot, SHOT_ICE + 1, 720
	kr Wait, 80
	kr Shoot, SHOT_STRAIGHT + 2, 384, 45
	kr Shoot, SHOT_STRAIGHT + 2, 1024
	kr Wait, 90
	kr Shoot, SHOT_STRAIGHT + 2, 368, 40
	kr Shoot, SHOT_STRAIGHT + 2, 1024
	kr Shoot, SHOT_STRAIGHT + 2, 1024
	kr Wait, 100
	kr Shoot, SHOT_STRAIGHT + 2, 352, 35
	kr Shoot, SHOT_STRAIGHT + 2, 1024
	kr Shoot, SHOT_STRAIGHT + 2, 1024
	kr Shoot, SHOT_STRAIGHT + 2, 1024
	kr Wait, 110
	kr Shoot, SHOT_ICE + 2, 512, 17
	kr Shoot, SHOT_ICE + 1, 512, 17
	kr Shoot, SHOT_ICE + 0, 512
	kr Wait, 60
	kr Shoot, SHOT_STRAIGHT + 4, 512, 17
	kr Shoot, SHOT_STRAIGHT + 2, 512, 17
	kr Shoot, SHOT_STRAIGHT + 0, 512
	kr Wait, 60
	kr Shoot, SHOT_STRAIGHT + 0, 512, 17
	kr Shoot, SHOT_STRAIGHT + 2, 512, 17
	kr Shoot, SHOT_STRAIGHT + 4, 512
	kr Wait, 60
	kr Shoot, SHOT_STRAIGHT + 4, 512, 17
	kr Shoot, SHOT_STRAIGHT + 3, 512, 17
	kr Shoot, SHOT_STRAIGHT + 2, 512, 35
	kr Shoot, SHOT_STRAIGHT + 0, 512
	kr Wait, 60
	kr Shoot, SHOT_STRAIGHT + 0, 512, 17
	kr Shoot, SHOT_STRAIGHT + 1, 512, 17
	kr Shoot, SHOT_STRAIGHT + 2, 512, 35
	kr Shoot, SHOT_STRAIGHT + 4, 512
	kr Wait, 90
	kr Shoot, SHOT_BARREL, 512
	kr Wait, 60
	kr Vacuum, 240, 160
	kr Wait, 100
	kr NextB
	kr Hit, 1, 768
	kr FallsInWater

; ---------------------------------------------------------------------------
; Every frame

KRool_Start::
	xor a
	ld [wKongFx], a
	ld [wKRoolBall], a
	; his other palettes, always into the same slots: his own is in the first free one
	; already
	ld a, PAL_DKC2_COAT
	call AllocObjPalette
	ld a, PAL_DKC2_GUN
	call AllocObjPalette
	ld a, PAL_DKC2_GAS
	call AllocObjPalette
	call KRool_SaveKongPalettes
	set_byte OBJ_OAM_ATTR, $20
	ld a, [wLevel]
	cp LEVEL_KORE
	jr z, .kore
	set_word OBJ_X, 334
	set_word OBJ_Y, KROOL_GROUND
	ld de, KRool_Airship
	jr .got_place

.kore:
	set_word OBJ_X, 411
	set_word OBJ_Y, KORE_GROUND
	call KRool_SpawnBeam
	ld de, KRool_Kore
.got_place:
	call KRool_EnterStep
	set_state KRool_Fights
	jp NextObject

; What glows at the top of the stairs, into which he falls at the end (GBA class 260).
; Two halves, each seen in every other frame.
KRool_SpawnBeam:
	push bc
	call AllocObject
	ld hl, Init_KoreBeam
	call InitObject
	call AllocObject
	ld hl, Init_KoreBeamLeft
	call InitObject
	pop bc
	ret

Init_KoreBeam:
	obj_byte OBJ_FLAGS, $01
	obj_handler KRool_Beam
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, PAL_DKC2_GAS
	obj_word OBJ_X, KORE_WATER_X
	obj_word OBJ_Y, 56
	obj_word OBJ_ANIM, Anim_Dkc2_KoreBeam_Rise
	obj_end

Init_KoreBeamLeft:
	obj_include Init_KoreBeam
	obj_byte OBJ_OAM_ATTR, $20
	obj_byte D2_A, 1
	obj_end

KRool_Beam::
	field D2_A
	ld a, [wFrameCounter]
	xor [hl]
	rrca
	field OBJ_FLAGS
	res 4, [hl]
	jr c, .hidden
	set 4, [hl]
.hidden:
	call AnimateObject
	jp NextObject

KRool_Fights::
	call KRool_UpdateFx
	field KR_STATE
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call .run
	field OBJ_FLAGS
	bit 0, [hl]
	jp z, NextObject ; it was his last state
	call UpdateVelocity
	call ApplyVelocity
	call KRool_UpdateBall
	call KRool_MoveCamera
	call AnimateObject
	; how much of him is seen
	field KR_SHOW
	ld a, [hl]
	ld e, a
	field OBJ_FLAGS
	set 4, [hl]
	ld a, e
	or a
	jp z, NextObject
	dec a
	jr nz, .hidden
	ld a, [wFrameCounter]
	rrca
	jp c, NextObject
.hidden:
	res 4, [hl]
	jp NextObject

; State hl. Zero flag clear: this is its first frame.
.run:
	push hl
	field KR_NEW
	ld a, [hl]
	ld [hl], $00
	or a
	ret

KRool_NextStep:
	field KR_STEP
	ld a, [hli]
	ld d, [hl]
	add a, KR_SIZE
	ld e, a
	jr nc, KRool_EnterStep
	inc d
	; fallthrough

KRool_EnterStep: ; de
	field KR_STEP
	ld a, e
	ld [hli], a
	ld [hl], d
	ld a, [de]
	ld l, a
	inc de
	ld a, [de]
	ld d, a
	ld e, l
	field KR_STATE
	ld a, e
	ld [hli], a
	ld [hl], d
	set_byte KR_NEW, $01
	set_byte KR_SUB, 0
	ret

; The numbers of the step: de, de, a
KRool_ArgA:
	ld e, 2
	jr KRool_GetArg
KRool_ArgB:
	ld e, 4
KRool_GetArg:
	field KR_STEP
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld d, $00
	add hl, de
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ret

KRool_ArgC:
	ld e, 6
	call KRool_GetArg
	ld a, e
	ret

; zero flag = Krocodile Kore
KRool_IsKore:
	ld a, [wLevel]
	cp LEVEL_KORE
	ret

; Part a of the state, for e frames
KRool_SetSub:
	field KR_SUB
	ld [hl], a
	field D2_TIMER
	ld [hl], e
	ret

; hl = table of routines, by KR_SUB
KRool_RunSub:
	push hl
	field KR_SUB
	ld a, [hl]
	pop hl
	add a, a
	add a, l
	ld l, a
	adc a, h
	sub l
	ld h, a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jp hl

; A slot as one byte: bc -> a, a -> bc. Never 0 for objects.
KRool_PackSlot:
	ld a, c
	rlca
	rlca
	REPT 4
	add a, b
	ENDR
	ret

KRool_UnpackSlot:
	push af
	and $03
	rrca
	rrca
	ld c, a
	pop af
	rrca
	rrca
	and $07
	ld b, a
	ret

; A puff e pixels in front of him and d lower
KRool_Puff:
	ld hl, Init_KRoolPuff
; or another one: hl
KRool_SpawnHere:
	push bc
	ld a, BANK(@)
	call KR_Spawn
	pop bc
	ret

Init_KRoolPuff:
	obj_byte OBJ_FLAGS, $11
	obj_handler KRool_ShortLived
	obj_byte OBJ_LAYER, $00
	obj_byte OBJ_PALETTE, OBJGFX_PUFF_PAL
	obj_word OBJ_ANIM, OBJGFX_PUFF_ANIM
	obj_byte D2_TIMER, 18
	obj_end

Init_KRoolShock:
	obj_byte OBJ_FLAGS, $11
	obj_handler KRool_ShortLived
	obj_byte OBJ_LAYER, $00
	obj_word OBJ_ANIM, Anim_Dkc2_Shock_Burn
	obj_byte D2_TIMER, 16
	obj_end

KRool_ShortLived::
	call KR_Timer
	jr z, .gone
	call AnimateObject
	jp NextObject

.gone:
	call DeleteObject
	jp NextObject

; Three puffs one over the other: something bursts.
KRool_Burst:
	kr_sound SFX_BANG
	ld de, (-8 << 8) | 0
	call KRool_Puff
	ld de, (-22 & $ff) << 8 | 10
	call KRool_Puff
	ld de, (-30 & $ff) << 8 | (-8 & $ff)
	jp KRool_Puff

; ---------------------------------------------------------------------------
; Camera: leans to where he is, or looks at KR_X.

DEF CAMERA_LEAN EQU 44 ; 64 on the GBA's wider screen

KRool_MoveCamera:
	field KR_WATCH
	ld a, [hl]
	or a
	jr nz, .watch
	call KRool_IsLeft
	ld a, 80 + CAMERA_LEAN
	jr c, .got_place
	ld a, 80 - CAMERA_LEAN
.got_place:
	ld [wCameraPlayerX], a
	ret

.watch:
	ld a, 80
	ld [wCameraPlayerX], a
	; the shift is added to where the view stands by itself, and that is never past the
	; room's ends
	field KR_X
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call .view
	push hl
	ld a, [wPlayer + OBJ_X]
	ld l, a
	ld a, [wPlayer + OBJ_X + 1]
	ld h, a
	call .view
	pop de
	ld a, e
	sub l
	ld [wCameraShiftX], a
	ld a, d
	sbc a, h
	ld [wCameraShiftX + 1], a
	ret

; hl = the view's left edge with hl in its middle
.view:
	ld de, -80
	add hl, de
	bit 7, h
	jr z, .not_left
	ld hl, 0
.not_left:
	ld de, -(KROOL_ROOM - 160)
	add hl, de
	bit 7, h
	jr nz, .not_right
	ld hl, 0
.not_right:
	ld de, KROOL_ROOM - 160
	add hl, de
	ret

KRool_StopWatching:
	set_byte KR_WATCH, 0
	xor a
	ld [wCameraShiftX], a
	ld [wCameraShiftX + 1], a
	ret

; Looks at X position de
KRool_Watch:
	field KR_X
	ld a, e
	ld [hli], a
	ld [hl], d
	set_byte KR_WATCH, 1
	ret

; carry = he is to the left of the player
KRool_IsLeft:
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	ld e, a
	ld a, [hli]
	sub e
	ld a, [wPlayer + OBJ_X + 1]
	ld e, a
	ld a, [hl]
	sbc a, e
	ret

; ---------------------------------------------------------------------------
; Plain states

KRool_NextA:
	field KR_STEP
	ld a, [hli]
	ld d, [hl]
	field KR_LOOP
	ld [hli], a
	ld [hl], d
	jp KRool_NextStep

KRool_NextB:
	field KR_LOOP
	ld a, [hli]
	ld d, [hl]
	ld e, a
	jp KRool_EnterStep

KRool_Wait:
	jr z, .wait
	kr_anim KRool_Wait
	call KRool_ArgA
	field D2_TIMER
	ld [hl], e
.wait:
	call KR_Timer
	ret nz
	jp KRool_NextStep

KRool_Show:
	call KRool_ArgA
	field KR_SHOW
	ld [hl], e
	jp KRool_NextStep

; Runs to the other side; there a flame out of his gun drives him.
KRool_Run:
	jr z, .run
	kr_anim KRool_Run
	ld e, 20
	xor a
	jp KRool_SetSub

.run:
	ld hl, .parts
	jp KRool_RunSub

.parts:
	dw .start, .fast, .stop

.start:
	call KR_Timer
	ret nz
	call KRool_ArgA
	call KR_SpeedForward
	call KR_SetTargetXVel
	set_word OBJ_XACCEL, 32
	ld hl, Init_KRoolFlame
	call KRool_SpawnFollower
	kr_sound SFX_SHOT
	ld a, 1
	ld e, 0
	jp KRool_SetSub

.fast:
	field D2_TIMER
	inc [hl]
	ld a, [hl]
	and $0f
	jr nz, .no_dust
	ld hl, Init_KRoolDust
	ld a, BANK(@)
	ld de, (-2 & $ff) << 8
	push bc
	call KR_Spawn
	pop bc
.no_dust:
	field OBJ_OAM_ATTR
	bit 5, [hl]
	field OBJ_X
	ld a, [hli]
	ld d, [hl]
	ld e, a
	jr nz, .to_the_left
	ld hl, -(KROOL_RIGHT + 1)
	add hl, de
	ret nc
	jr .brake

.to_the_left:
	ld hl, -(KROOL_LEFT + 1)
	add hl, de
	ret c
.brake:
	ld de, 0
	call KR_SetTargetXVel
	call KRool_ArgB
	field OBJ_XACCEL
	ld a, e
	ld [hli], a
	ld [hl], d
	ld a, 2
	jp KRool_SetSub

.stop:
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	ret nz
	jp KRool_NextStep

Init_KRoolDust::
	obj_include Init_KRoolPuff
	obj_byte OBJ_LAYER, $02
	obj_end

DEF KROOL_TURNS EQU 28 ; frames of the script

KRool_Turn:
	jr z, .wait
	kr_anim KRool_Turn
	set_byte D2_TIMER, KROOL_TURNS
.wait:
	call KR_Timer
	ret nz
	jp KRool_NextStep

; ---- what goes with him: the flame, the air

; Object of list hl, which copies his place as long as it lives.
KRool_SpawnFollower:
	ld a, [wObjectFreeCount]
	or a
	ret z
	call KRool_PackSlot
	push bc
	push af
	push hl
	call AllocObject
	pop hl
	call InitObject
	pop af
	field D2_A
	ld [hl], a
	pop bc
	ret

; bc = the follower: takes his place. a = part of his state, de = the state
KRool_Follow:
	field D2_A
	ld a, [hl]
	push bc
	call KRool_UnpackSlot
	field OBJ_X
	ld a, [hli]
	ldh [hTempX], a
	ld a, [hli]
	ldh [hTempX + 1], a
	field OBJ_Y
	ld a, [hl]
	ldh [hTempY], a
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $20
	ldh [hTempY + 1], a
	field KR_STATE
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field KR_SUB
	ld a, [hl]
	pop bc
	push af
	field OBJ_X
	ldh a, [hTempX]
	ld [hli], a
	ldh a, [hTempX + 1]
	ld [hl], a
	field OBJ_Y
	ldh a, [hTempY]
	ld [hli], a
	ld [hl], $00
	field OBJ_OAM_ATTR
	ld a, [hl]
	and ~$20
	ld [hl], a
	ldh a, [hTempY + 1]
	or [hl]
	ld [hl], a
	pop af
	ret

Init_KRoolFlame:
	obj_byte OBJ_FLAGS, $01
	obj_handler KRool_Flame
	obj_byte OBJ_LAYER, $02
	obj_word OBJ_ANIM, Anim_Dkc2_KRoolFlame_Burn
	obj_end

KRool_Flame::
	call KRool_Follow
	dec a
	jr nz, KRool_FollowerGone
	ld a, e
	cp LOW(KRool_Run)
	jr nz, KRool_FollowerGone
	ld a, d
	cp HIGH(KRool_Run)
	jr nz, KRool_FollowerGone
KRool_DrawFollower: ; in every other frame: he is there too
	call AnimateObject
	field OBJ_FLAGS
	ld a, [wFrameCounter]
	rrca
	set 4, [hl]
	jp c, NextObject
	res 4, [hl]
	jp NextObject

KRool_FollowerGone:
	call DeleteObject
	jp NextObject

Init_KRoolAir:
	obj_include Init_KRoolFlame
	obj_handler KRool_Air
	obj_word OBJ_ANIM, Anim_Dkc2_KRoolAir_Blow
	obj_end

; One piece of it, seen at another place in every frame
KRool_Air::
	call KRool_Follow
	or a
	jr nz, KRool_FollowerGone
	ld a, e
	cp LOW(KRool_Vacuum)
	jr nz, KRool_FollowerGone
	ld a, d
	cp HIGH(KRool_Vacuum)
	jr nz, KRool_FollowerGone
	ld a, [wFrameCounter]
	and $03
	swap a
	add a, a ; 0-96
	add a, 16
	call KR_Mirror
	field OBJ_X
	call KR_AddSigned
	ld a, -22
	field OBJ_Y
	call KR_AddSigned
	field OBJ_FLAGS
	set 4, [hl]
	call AnimateObject
	jp NextObject

; ---- draws in air

KRool_Vacuum:
	jr z, .run
	kr_anim KRool_Suck
	set_byte OBJ_COLLISION, KROOL_MASK
	ld hl, Init_KRoolAir
	call KRool_SpawnFollower
	call KRool_ArgA
	xor a
	jp KRool_SetSub

.run:
	ld hl, .parts
	jp KRool_RunSub

.parts:
	dw .draw_in, .strike, .lift, .lower

.draw_in:
	call KR_Timer
	jp z, KRool_NextStep
	; the cannonball is not to outlive the chance
	ld a, [hl]
	and $1f
	jr nz, .no_sound
	kr_sound SFX_SHOT
.no_sound:
	field D2_TIMER
	ld a, [hl]
	rrca
	rrca
	and $3f
	ld hl, wKRoolLife
	cp [hl]
	jr nc, .got_life
	ld [hl], a
.got_life:
	call KRool_PullPlayer
	call KRool_IsPlayerNear
	ret nc
	call KRool_BreakBall
	kr_anim KRool_Aim
	ld a, 1
	ld e, 60
	jp KRool_SetSub

.strike:
	call KR_FacePlayer
	call KR_Timer
	ret nz
	kr_sound SFX_THUD
	kr_anim KRool_Lift
	ld a, 2
	ld e, 90
	jp KRool_SetSub

.lift:
	call KR_Timer
	ret nz
	kr_anim KRool_Lower
	ld a, 3
	ld e, 24
	jp KRool_SetSub

.lower:
	call KR_Timer
	ret nz
	jp KRool_NextStep

; carry = he is at most KROOL_NEAR pixels from the player along X
KRool_IsPlayerNear:
	ld de, wPlayer + OBJ_X
	field OBJ_X
	call KR_Distance
	ret nc
	cp KROOL_NEAR + 1
	ret

; Moves the player towards him, ArgB / 256 pixels, but not while he throws.
KRool_PullPlayer:
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	and $7f
	cp KANIM_THROWS
	ret z
	call KRool_ArgB
	push de
	call KRool_IsLeft
	pop de
	call c, KR_Negate
	; X, with its fraction, += de
	ld hl, wPlayer + OBJ_XSUB
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hli], a
	ld a, [hl]
	adc a, 0
	bit 7, d
	jr z, .got_high
	dec a
.got_high:
	ld [hl], a
	ret

; ---------------------------------------------------------------------------
; Shots

KRool_Shoot:
	jr z, .wait
	kr_anim KRool_Shoot
	call KRool_ArgC
	or a
	jr nz, .got_time
	ld a, 43 ; the script
.got_time:
	field D2_TIMER
	ld [hl], a
	kr_sound SFX_BANG
	ld de, (-20 & $ff) << 8 | 20
	call KRool_Puff
	call KRool_ArgA
	ld a, e
	jp KRool_SpawnShot

.wait:
	call KR_Timer
	ret nz
	jp KRool_NextStep

MACRO krool_shot ; list, Y less that of his gun, circle, speed (Y or round the circle), life of the ball in it / 4
	dw \1
	db \2, \3
	dw \4
	db \5
ENDM

KRool_Shots:
	krool_shot Init_KRoolBall, 0, 0, 0, 150
	krool_shot Init_KRoolSpiked, 0, 0, 0, 110
	krool_shot Init_KRoolSpiked, 0, 1, 0, 110
	krool_shot Init_KRoolStraight, -12, 0, 0, 0
	krool_shot Init_KRoolStraight, -6, 0, 0, 0
	krool_shot Init_KRoolStraight, 0, 0, 0, 0
	krool_shot Init_KRoolStraight, 6, 0, 0, 0
	krool_shot Init_KRoolStraight, 12, 0, 0, 0
	krool_shot Init_KRoolBarrel, 0, 0, 0, 110
	krool_shot Init_KRoolBounce, 0, 0, -$04a0, 0
	krool_shot Init_KRoolBounce, 0, 0, -640, 0
	krool_shot Init_KRoolBounce, 0, 0, -128, 0
	krool_shot Init_KRoolBounceBarrel, 0, 0, 640, 110
	krool_shot Init_KRoolWeave, 0, 0, 576, 0
	krool_shot Init_KRoolWeave, 0, 1, 832, 0
	krool_shot Init_KRoolWeave, 0, 2, 1152, 0
	krool_shot Init_KRoolWeaveBarrel, 0, 1, 1024, 225
	krool_shot Init_KRoolIce, -12, 0, 0, 0
	krool_shot Init_KRoolIce, 0, 0, 0, 0
	krool_shot Init_KRoolIce, 12, 0, 0, 0
	krool_shot Init_KRoolRedGas, 0, 0, 128, 0
	krool_shot Init_KRoolVioletGas, 0, 1, 832, 0
	krool_shot Init_KRoolFish, 0, 0, 0, 0

; Shot of kind a out of his gun, with speed ArgB
KRool_SpawnShot:
	cp SHOT_PAIR
	jr z, .pair
	cp SHOT_FISH
	jr z, .fish
	push af
	call KRool_ArgB
	pop af
	jr KRool_SpawnShotAt

.fish:
	REPT 4
		call Random
		and $7f
		add a, 192 ; to 319
		ld e, a
		ld d, $00
		rl d
		ld a, SHOT_FISH
		call KRool_SpawnShotAt
	ENDR
	ret

; one of the two keeps its spikes: KR_OTHER
.pair:
	ld de, 448
	ld a, SHOT_PAIR
	call KRool_SpawnShotAt
	push af
	ld de, 824
	ld a, SHOT_PAIR
	call KRool_SpawnShotAt
	pop de
	ld e, a
	push de
	call Random
	pop de
	rrca
	ld a, e
	jr c, .got_one
	ld a, d
.got_one:
	field KR_OTHER
	ld [hl], a
	or a
	ret z
	push bc
	call KRool_UnpackSlot
	set_byte SHOT_LIFE, 0
	pop bc
	ret

; Shot of kind a with X speed de, forward. a = its packed slot, 0 = there was none free
KRool_SpawnShotAt:
	push bc
	push af
	call KR_SpeedForward
	pop af
	push de
	; hl = the record, of 7 bytes
	ld e, a
	add a, a
	add a, e
	add a, a
	add a, e
	add a, LOW(KRool_Shots)
	ld l, a
	adc a, HIGH(KRool_Shots)
	sub l
	ld h, a
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push de ; the list
	ld a, [hli]
	sub 8
	ld d, a
	ld e, 20
	ld a, l
	ldh [hScratch], a
	ld a, h
	ldh [hScratch + 1], a
	pop hl
	ld a, BANK(@)
	call KR_Spawn
	pop de
	jr c, .none
	push de
	call KR_SetXVel
	pop de
	field SHOT_LEFT ; the circle runs the other way
	ld a, d
	and $80
	ld [hl], a
	ldh a, [hScratch]
	ld e, a
	ldh a, [hScratch + 1]
	ld d, a
	field SHOT_AMP
	ld a, [de]
	inc de
	ld [hl], a
	field SHOT_SPEED
	ld a, [de]
	ld [hli], a
	inc de
	ld a, [de]
	ld [hl], a
	inc de
	field SHOT_LIFE
	ld a, [de]
	ld [hl], a
	call KRool_PackSlot
	pop bc
	ret

.none:
	pop bc
	xor a
	ret

Init_KRoolStraight:
	obj_byte OBJ_FLAGS, $11
	obj_handler KRool_Straight
	obj_touch KRool_TouchBall
	obj_byte OBJ_COLLISION, KROOL_MASK
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, HITBOX_DKC2_KROOL_SPIKES
	obj_byte OBJ_PALETTE, PAL_DKC2_GUN
	obj_word OBJ_ANIM, Anim_Dkc2_KRoolBall_Spiked
	obj_end

Init_KRoolBall:
	obj_include Init_KRoolStraight
	obj_handler KRool_Ball
	obj_word OBJ_ANIM, Anim_Dkc2_KRoolBall_Roll
	obj_end

Init_KRoolBallBack: ; the one that bursts in his gun
	obj_include Init_KRoolStraight
	obj_word OBJ_ANIM, Anim_Dkc2_KRoolBall_Roll
	obj_end

Init_KRoolSpiked:
	obj_include Init_KRoolStraight
	obj_handler KRool_Spiked
	obj_touch KRool_TouchSpikes
	obj_end

Init_KRoolBarrel:
	obj_include Init_KRoolStraight
	obj_touch KRool_TouchBarrel
	obj_byte OBJ_HITBOX, $07
	obj_byte OBJ_PALETTE, 0
	obj_word OBJ_ANIM, Anim_Dkc2_KRoolBarrel_Roll
	obj_end

Init_KRoolBounce:
	obj_include Init_KRoolStraight
	obj_handler KRool_BounceStart
	obj_end

Init_KRoolBounceBarrel:
	obj_include Init_KRoolBarrel
	obj_handler KRool_BounceStart
	obj_end

Init_KRoolWeave:
	obj_include Init_KRoolStraight
	obj_handler KRool_WeaveStart
	obj_end

Init_KRoolWeaveBarrel:
	obj_include Init_KRoolBarrel
	obj_handler KRool_WeaveStart
	obj_end

Init_KRoolIce:
	obj_include Init_KRoolStraight
	obj_touch KRool_TouchGas
	obj_byte OBJ_KIND, KIND_GAS + FX_ICE
	obj_byte OBJ_HITBOX, HITBOX_DKC2_KROOL_GAS
	obj_byte OBJ_PALETTE, PAL_DKC2_GAS
	obj_word OBJ_ANIM, Anim_Dkc2_KRoolGas_Drift
	obj_end

Init_KRoolRedGas:
	obj_include Init_KRoolIce
	obj_handler KRool_BounceStart
	obj_byte OBJ_KIND, KIND_GAS + FX_SLOW
	obj_end

Init_KRoolVioletGas:
	obj_include Init_KRoolIce
	obj_handler KRool_WeaveStart
	obj_byte OBJ_KIND, KIND_GAS + FX_MIRROR
	obj_end

Init_KRoolFish:
	obj_byte OBJ_FLAGS, $11
	obj_handler KRool_Fish
	obj_byte OBJ_LAYER, $01
	obj_word OBJ_XACCEL, 0
	obj_word OBJ_ANIM, Anim_Dkc2_KRoolFish_Fly
	obj_byte D2_TIMER, 140
	obj_end

; carry = the shot is 40 pixels out of the room and has gone
KRool_ShotOut:
	field OBJ_X
	ld a, [hli]
	add a, 40
	ld e, a
	ld a, [hl]
	adc a, 0
	ld d, a
	ld hl, -(480 + 80)
	add hl, de
	ret nc
	call DeleteObject
	scf
	ret

; The colours of a cloud; there is one kind at a time
KRool_ColourGas:
	field OBJ_KIND
	ld a, [hl]
	sub KIND_GAS
	ret c
	call KRool_GetColours
	field OBJ_OAM_ATTR ; the slot of its palette
	ld a, [hl]
	; fallthrough

; Slot a gets the three colours de points to.
KRool_SetColours:
	and $07
	add a, a
	add a, a
	add a, a
	add a, LOW(wOBJPalettes) + 2
	ld l, a
	ld h, HIGH(wOBJPalettes)
	push bc
	ld b, 6
.next:
	ld a, [de]
	inc de
	ld [hli], a
	dec b
	jr nz, .next
	pop bc
	ld a, [wPaletteUpdate]
	or $02
	ld [wPaletteUpdate], a
	ret

; de = colours of the gas (and of who has been in it): a = FX_*
KRool_GetColours:
	ld e, a
	add a, a
	add a, e
	add a, a
	add a, LOW(KRool_GasColours - 6)
	ld e, a
	adc a, HIGH(KRool_GasColours - 6)
	sub e
	ld d, a
	ret

KRool_GasColours: ; dark, middle, light
	rgb 0, 9, 17
	rgb 4, 21, 31
	rgb 27, 31, 31
	rgb 15, 0, 0
	rgb 31, 6, 2
	rgb 31, 22, 12
	rgb 8, 0, 15
	rgb 20, 6, 29
	rgb 28, 20, 31

KRool_DrawShot:
	call KRool_ShotOut
	jp c, NextObject
	call AnimateObject
	jp NextObject

KRool_Straight::
	call KRool_ColourGas
	call ApplyVelocity
	jr KRool_DrawShot

; ---- they bounce as high as before

KRool_BounceStart::
	call KRool_ColourGas
	field SHOT_SPEED
	ld a, [hli]
	ld d, [hl]
	field OBJ_YVEL
	ld [hli], a
	ld [hl], d
	set_word OBJ_YACCEL, 40
	set_word OBJ_TARGET_YVEL, $0600
	set_state KRool_Bounce
KRool_Bounce::
	call UpdateVelocity
	call ApplyVelocity
	call KRool_IsShotDown
	jr nc, KRool_DrawShot
	field OBJ_KIND
	ld a, [hl]
	or a
	jr nz, .no_sound
	kr_sound SFX_THUD
.no_sound:
	ld hl, wObjects + OBJ_YVEL
	call NegateObjectWord
	jr KRool_DrawShot

; carry = the shot touches the ground: it is put there
KRool_IsShotDown:
	call KRool_IsKore
	ld d, KORE_GROUND - 4 ; the lowest pixel of a ball
	jr z, .got_ground
	ld d, KROOL_GROUND - 4
.got_ground:
	field OBJ_YVEL + 1
	bit 7, [hl]
	ret nz ; carry clear
	field OBJ_Y + 1
	ld a, [hld]
	or a
	ret nz ; above the room
	ld a, [hl]
	cp d
	ccf
	ret nc
	ld [hl], d
	ret

; ---- they fly in circles round a point that flies straight on

KRool_WeaveStart::
	call KRool_ColourGas
	; half a circle away from the top
	set_byte SHOT_ANGLE, 128
	ld a, 128 + 64
	call KRool_CirclePoint
	cpl
	inc a
	field SHOT_DY
	ld [hl], a
	set_state KRool_Weave
KRool_Weave::
	call ApplyVelocity
	; the angle, with its fraction
	field SHOT_SPEED
	ld a, [hli]
	ld e, a
	ld d, [hl]
	field SHOT_LEFT
	ld a, [hl]
	or a
	call nz, KR_Negate
	field SHOT_SUB
	ld a, [hl]
	add a, e
	ld [hl], a
	field SHOT_ANGLE
	ld a, [hl]
	adc a, d
	ld [hl], a
	push af
	call KRool_CirclePoint ; sine
	field SHOT_DX
	ld d, OBJ_X - SHOT_DX
	call .move
	pop af
	add a, 64
	call KRool_CirclePoint ; cosine
	cpl
	inc a
	field SHOT_DY
	ld d, OBJ_Y - SHOT_DY
	call .move
	jp KRool_DrawShot

; a = where it is to be, [hl] = where it was
.move:
	ld e, a
	sub [hl]
	ld [hl], e
	ld e, a
	ld a, l
	add a, d
	ld l, a
	ld a, e
	jp KR_AddSigned

; a = sine of angle a, times the size of the shot's circle
KRool_CirclePoint:
	push de
	rrca
	rrca
	and $3f
	ld e, a
	field SHOT_AMP
	ld a, [hl]
	swap a
	add a, a
	add a, a ; * 64
	add a, e
	add a, LOW(.sines)
	ld l, a
	adc a, HIGH(.sines)
	sub l
	ld h, a
	ld a, [hl]
	pop de
	ret

.sines:
FOR I, 64
	db ROUND(MUL(30.0, SIN(I * 1.0 / 64))) >> 16
ENDR
FOR I, 64
	db ROUND(MUL(20.0, SIN(I * 1.0 / 64))) >> 16
ENDR
FOR I, 64
	db ROUND(MUL(15.0, SIN(I * 1.0 / 64))) >> 16
ENDR

; ---- cannonballs for the Kong

; Flies 16 frames, then falls and comes to rest.
KRool_Ball::
	ld e, 16
	call KRool_FallAfter
	call KRool_MoveBall
	jr nc, KRool_DrawBall
	; de = its Y speed: 1 pixel is the last bounce
	ld a, d
	or a
	jr nz, .bounce
	ld a, e
	cp 192
	jr c, KRool_BecomeBall
.bounce:
	kr_sound SFX_THUD
	srl d
	rr e
	call KR_Negate
	field OBJ_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
KRool_DrawBall:
	call AnimateObject
	jp NextObject

; From now on it can be carried.
KRool_BecomeBall:
	call KRool_RestBall
	jr KRool_DrawBall

; After e frames the shot begins to fall and to stop.
KRool_FallAfter:
	field SHOT_AGE
	inc [hl]
	ld a, [hl]
	jr nz, .got_age
	inc l
	inc [hl]
	ret

.got_age:
	cp e
	ret nz
	inc l
	ld a, [hl]
	or a
	ret nz
	set_word OBJ_YACCEL, 16
	set_word OBJ_TARGET_YVEL, 208
	set_word OBJ_XACCEL, 32
	ld de, 0
	jp KR_SetTargetXVel

; Moves it, inside the room. carry = on the ground, de = the speed it came with
KRool_MoveBall:
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_X
	ld a, [hli]
	ld d, [hl]
	ld e, a
	push hl
	ld hl, -KROOL_BALL_LEFT
	add hl, de
	ld de, KROOL_BALL_LEFT
	jr nc, .stop
	ld de, -(KROOL_BALL_RIGHT - KROOL_BALL_LEFT)
	add hl, de
	ld de, KROOL_BALL_RIGHT
	jr nc, .in_room
.stop:
	pop hl
	ld a, d
	ld [hld], a
	ld [hl], e
	ld de, 0
	call KR_SetXVel
	jr .get_speed

.in_room:
	pop hl
.get_speed:
	field OBJ_YVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	push de
	call KRool_IsShotDown
	pop de
	ret

DEF KROOL_BALL_LEFT  EQU 24
DEF KROOL_BALL_RIGHT EQU 360

; Spikes: they draw in after a while (SHOT_LIFE: 0 = never), 320 frames, 500 with two of them
KRool_Spiked::
	ld e, 45
	call KRool_FallAfter
	call KRool_MoveBall
	jr nc, .in_the_air
	ld de, 0
	call KR_SetYVel
.in_the_air:
	field SHOT_LIFE
	ld a, [hl]
	or a
	jp z, KRool_DrawBall
	ld de, 320
	field SHOT_AMP ; the pair has 1
	ld a, [hl]
	or a
	jr z, .got_time
	ld de, 500
.got_time:
	field SHOT_AGE
	ld a, [hli]
	cp e
	jp nz, KRool_DrawBall
	ld a, [hl]
	cp d
	jp nz, KRool_DrawBall
	kr_anim KRoolBall_Retract
	kr_sound SFX_CLANG
	set_byte D2_TIMER, 21
	set_state KRool_Retract
	jp KRool_DrawBall

KRool_Retract::
	call KR_Timer
	jp nz, KRool_DrawBall
	jp KRool_BecomeBall

; Shot bc comes to rest as a cannonball that can be carried.
KRool_RestBall:
	field SHOT_LIFE
	ld a, [hl]
	ld [wKRoolLife], a
	call KRool_PackSlot
	ld [wKRoolBall], a
	ld hl, Init_KRoolRest
	jp ApplyObjInit

Init_KRoolRest:
	obj_byte OBJ_FLAGS, $11
	obj_handler KRool_BallLies
	obj_touch Dkc2_TouchPickUp
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_KIND, $00
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_HITBOX, HITBOX_DKC2_CRATE
	obj_word OBJ_XVEL, 0
	obj_word OBJ_TARGET_XVEL, 0
	obj_word OBJ_YACCEL, $0028
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_byte D2_THROW, THROW_CANNONBALL
	obj_word OBJ_ANIM, OBJGFX_CANNONBALL_ANIM
	obj_byte OBJ_ANIM_TIMER, 0
	obj_end

KRool_BallLies:: ; as Dkc2_ThrowableIdle, but it stays when it is off the screen
	rst_farcall Dkc2_MoveOnTerrain
	call AnimateObject
	jp NextObject

; His cannonball: its time, and where he lets it lie
KRool_UpdateBall:
	ld a, [wKRoolBall]
	or a
	ret z
	push bc
	call KRool_UnpackSlot
	call KRool_IsBall
	jr nz, .gone
	; put down by the Kong
	field OBJ_BANK
	ld a, [hli]
	cp BANK(Dkc2_ThrowableIdle)
	jr nz, .got_state
	ld a, [hli]
	cp LOW(Dkc2_ThrowableIdle)
	jr nz, .got_state
	ld a, [hl]
	cp HIGH(Dkc2_ThrowableIdle)
	jr nz, .got_state
	set_state KRool_BallLies
.got_state:
	ld a, [wFrameCounter]
	and $03
	jr nz, .done
	ld hl, wKRoolLife
	ld a, [hl]
	or a
	jr z, .no_time
	dec [hl]
	jr z, .no_time
	cp 30
	field OBJ_FLAGS
	res 5, [hl]
	jr nc, .done
	set 5, [hl]
.done:
	pop bc
	ret

.no_time:
	pop bc
	jp KRool_BreakBall

.gone:
	xor a
	ld [wKRoolBall], a
	pop bc
	ret

; zero flag = bc is a cannonball to throw
KRool_IsBall:
	field OBJ_FLAGS
	ld a, [hl]
	and $01
	xor $01
	ret nz
	field D2_THROW
	ld a, [hl]
	cp THROW_CANNONBALL
	ret

; What lies there of his cannonballs breaks.
KRool_BreakBall:
	ld a, [wKRoolBall]
	or a
	jr z, .other
	push bc
	call KRool_UnpackSlot
	call KRool_IsBall
	jr nz, .no_ball
	call KRool_Burst
	rst_farcall Dkc2_TakeAway
.no_ball:
	pop bc
	xor a
	ld [wKRoolBall], a
.other:
	; and the one with the spikes
	field KR_OTHER
	ld a, [hl]
	ld [hl], 0
	or a
	ret z
	push bc
	call KRool_UnpackSlot
	field OBJ_HANDLER
	ld a, [hli]
	cp LOW(KRool_Spiked)
	jr nz, .no_other
	ld a, [hl]
	cp HIGH(KRool_Spiked)
	jr nz, .no_other
	call KRool_Burst
	call DeleteObject
.no_other:
	pop bc
	ret

; ---- fish, when the gun has been under water. They harm nobody.

KRool_Fish::
	field OBJ_YACCEL
	ld a, [hl]
	or a
	jr nz, .started
	set_word OBJ_YACCEL, 25
	set_word OBJ_TARGET_YVEL, $0400
	set_word OBJ_XACCEL, 16
	ld de, 0
	call KR_SetTargetXVel
.started:
	call UpdateVelocity
	call ApplyVelocity
	call KR_Timer
	jr z, .falls
	call KRool_IsShotDown
	jr nc, .draw
	ld de, 0
	call KR_SetXVel
	call Random
	and $7f
	ld e, a
	ld d, $01
	call KR_Negate
	field OBJ_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	jr .draw

.falls:
	field OBJ_Y + 1
	ld a, [hld]
	or a
	jr nz, .draw
	ld a, [hl]
	cp 200
	jr c, .draw
	call DeleteObject
	jp NextObject

.draw:
	jp KRool_DrawBall

; ---- contact

; A jump on it throws the player up again.
KRool_TouchBall::
	call KRool_IsPlayer
	ret nz
	rst_farcall Dkc2_BounceOrHurt
	ret

KRool_TouchSpikes::
	call KRool_IsPlayer
	ret nz
	rst_farcall HurtPlayer
	ret

; A jump breaks it: there is a cannonball inside.
KRool_TouchBarrel::
	call KRool_IsPlayer
	ret nz
	far_call Dkc2_IsStomp
	jr nz, KRool_TouchSpikes
	rst_farcall BouncePlayer
	push bc
	rst_farcall SpawnBarrelDebris
	pop bc
	kr_sound SFX_BANG
	ld hl, Init_KRoolBall ; the palette of the ball
	jr KRool_TurnIntoBall

KRool_TouchGas::
	call KRool_IsPlayer
	ret nz
	ld a, [wPlayer + PLAYER_BLINK_TIMER]
	or a
	ret nz
	ld a, [wKongFx]
	and $7f
	cp FX_ICE
	ret z
	cp FX_HOLD
	ret z
	field OBJ_KIND
	ld a, [hl]
	sub KIND_GAS - $80 ; K. Rool's routine does the rest in this frame
	ld [wKongFx], a
	jp DeleteObject

; zero flag = the player touches bc
KRool_IsPlayer:
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret

; Barrel bc becomes the cannonball that was in it. It has no palette of its own.
KRool_TurnIntoBall:
	ld a, PAL_DKC2_GUN
	field OBJ_PALETTE
	ld [hl], a
	call AllocObjPalette
	ld e, a
	field OBJ_OAM_ATTR
	ld a, [hl]
	and ~$07
	or e
	ld [hl], a
	jp KRool_RestBall

; ---------------------------------------------------------------------------
; Contact with himself. GBA: message $12 from a cannonball; group $5d.

KRool_Touch::
	call KRool_IsPlayer
	jr nz, .object
	rst_farcall HurtPlayer
	ret

.object:
	; only while he draws in air
	field KR_STATE
	ld a, [hli]
	cp LOW(KRool_Vacuum)
	ret nz
	ld a, [hl]
	cp HIGH(KRool_Vacuum)
	ret nz
	field KR_SUB
	ld a, [hl]
	or a
	ret nz
	field OBJ_Y
	ld a, [hl]
	sub 36
	ld e, a
	push bc
	ld hl, hContactObject
	ld a, [hli]
	ld b, [hl]
	ld c, a
	call KRool_IsBall
	jr nz, .no_hit
	field OBJ_Y
	ld a, [hl]
	cp e
	jr c, .no_hit
	rst_farcall Dkc2_TakeAway
	pop bc
	xor a
	ld [wKRoolBall], a
	field OBJ_COLLISION
	ld [hl], a
	; on with the next Hit
	field KR_STEP
	ld a, [hli]
	ld d, [hl]
	ld e, a
.next_step:
	ld a, [de]
	cp LOW(KRool_Hit)
	jr nz, .skip
	inc de
	ld a, [de]
	dec de
	cp HIGH(KRool_Hit)
	jp z, KRool_EnterStep
.skip:
	ld hl, KR_SIZE
	add hl, de
	ld d, h
	ld e, l
	jr .next_step

.no_hit:
	pop bc
	ret

; ---------------------------------------------------------------------------
; The cannonball is in his gun: he is shaken, then it bursts and shoots the ball
; back. ArgA: 1 = the last time.

KRool_Hit:
	jr z, .run
	call KRool_EndFx
	call KRool_BreakBall
	set_byte KR_SHOW, 0
	kr_sound SFX_HURT
	kr_anim KRool_Hit
	xor a
	ld e, 24
	jp KRool_SetSub

.run:
	ld hl, .parts
	jp KRool_RunSub

.parts:
	dw .swallows, .shock, .shock_again, .smokes, .trembles

.swallows:
	call KR_Timer
	ret nz
	kr_anim KRool_Shock
	ld a, 1
	ld e, 73
	call KRool_SetSub
	ld de, (-16 & $ff) << 8
	jr .spark

.shock:
	call KR_Timer
	jr z, .again
	and $0f
	ret nz
	kr_sound SFX_CLANG
	ret

.again:
	call KRool_ArgA
	ld a, e
	or a
	ld e, 20
	jr z, .got_time
	ld e, 100
.got_time:
	ld a, 2
	call KRool_SetSub
	ld de, (-28 & $ff) << 8
.spark:
	kr_sound SFX_HURT
	ld hl, Init_KRoolShock
	jp KRool_SpawnHere

.shock_again:
	call KR_Timer
	ret nz
	call KRool_Burst
	call KRool_IsKore
	jr z, .over
	; the ball comes out again
	call KRool_ArgB
	call KR_SpeedForward
	push de
	push bc
	ld hl, Init_KRoolBallBack
	ld a, BANK(@)
	ld de, (-8 & $ff) << 8 | 20
	call KR_Spawn
	pop hl
	pop de
	push hl
	call nc, KR_SetXVel
	pop bc
	kr_anim KRool_Dark
	ld a, 3
	ld e, 96
	jp KRool_SetSub

.smokes: ; black, without his gun; a new one flashes at last
	call KR_Timer
	jr z, .new_gun
	cp 40
	jr nz, .no_gun
	kr_anim KRool_Shock
	ret

.no_gun:
	and $1f
	ret nz
	ld de, (-34 & $ff) << 8
	jp KRool_Puff

.new_gun:
	kr_sound SFX_BANG
	ld de, (-16 & $ff) << 8 | 16
	call KRool_Puff
	kr_anim KRool_Angry
	ld a, 4
	ld e, 30
	jp KRool_SetSub

.trembles:
	call KRool_Tremble
	ret nz
.over:
	set_byte OBJ_COLLISION, KROOL_MASK
	jp KRool_NextStep

; Trembles for D2_TIMER frames. zero flag = it is over
KRool_Tremble:
	call KR_Timer
	ret z
	and $03
	jr nz, .still
	ld a, [hl]
	and $04
	ld a, 2
	jr z, .move
	ld a, -2
.move:
	field OBJ_X
	call KR_AddSigned
.still:
	ld a, 1
	or a
	ret

; ---------------------------------------------------------------------------
; His gun jams: he vanishes and is back beside the player. ArgA = 1: at the other
; end, and a cannonball falls into the middle.

KRool_GunJammed:
	jr z, .run
	set_byte OBJ_COLLISION, 0
	set_byte KR_SHOW, 1
	kr_anim KRool_Angry
	xor a
	ld e, 16
	jp KRool_SetSub

.run:
	ld hl, .parts
	jp KRool_RunSub

.parts:
	dw .fades, .away

.fades:
	call KR_Timer
	ret nz
	set_byte KR_SHOW, 2
	call KRool_ArgA
	ld a, e
	or a
	ld e, 120
	ld a, 1
	jp z, KRool_SetSub
	ld e, 180
	call KRool_SetSub
	; the ball
	set_word OBJ_X, 240
	push bc
	ld hl, Init_KRoolBall
	ld a, BANK(@)
	ld de, (-40 & $ff) << 8
	call KR_Spawn
	jr c, .no_ball
	set_byte SHOT_LIFE, 90
	set_byte SHOT_AGE, 15
	call KRool_Burst
.no_ball:
	pop bc
	set_word OBJ_X, 350
	ret

.away:
	call KR_Timer
	ret nz
	call KRool_ArgA
	ld a, e
	or a
	jr nz, .got_place
	; 60 pixels to the left or to the right of him
	ld a, [wPlayer + OBJ_X]
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	ld d, a
	ld hl, -280
	add hl, de
	jr c, .left
	ld hl, -120
	add hl, de
	jr nc, .right
	push de
	call Random
	pop de
	rrca
	jr c, .left
.right:
	ld hl, 60
	jr .got_side

.left:
	ld hl, -60
.got_side:
	add hl, de
	ld d, h
	ld e, l
	field OBJ_X
	ld a, e
	ld [hli], a
	ld [hl], d
.got_place:
	call KR_FacePlayer
	set_byte KR_SHOW, 1
	set_byte OBJ_COLLISION, KROOL_MASK
	jp KRool_NextStep

; ---------------------------------------------------------------------------
; Krocodile Kore: what is left of the gun trembles and bursts, and then it works.

KRool_GunExplodes:
	jr z, .run
	kr_anim KRool_Tremble
	call KRool_ArgA
	xor a
	jp KRool_SetSub

.run:
	field KR_SUB
	ld a, [hl]
	or a
	jr nz, .trembles
	call KR_Timer
	jr z, .bursts
	and $0f
	ret nz
	; a piece falls off
	kr_sound SFX_CLANG
	ld hl, Init_KRoolBit
	ld de, (-20 & $ff) << 8 | 12
	jp KRool_SpawnHere

.bursts:
	call KRool_Burst
	kr_anim KRool_Angry
	ld a, 1
	ld e, 30
	jp KRool_SetSub

.trembles:
	call KRool_Tremble
	ret nz
	jp KRool_NextStep

KRool_Recover:
	jr z, .wait
	kr_anim KRool_Angry
	call KRool_ArgA
	field D2_TIMER
	ld [hl], e
.wait:
	call KR_Timer
	ret nz
	jp KRool_NextStep

Init_KRoolBit:
	obj_byte OBJ_FLAGS, $11
	obj_handler KRool_Bit
	obj_byte OBJ_LAYER, $00
	obj_byte OBJ_PALETTE, PAL_DKC2_GUN
	obj_word OBJ_ANIM, Anim_Dkc2_KleeverShard_B
	obj_word OBJ_YVEL, -$0200
	obj_word OBJ_YACCEL, 25
	obj_word OBJ_TARGET_YVEL, $0400
	obj_end

KRool_Bit::
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	jr nz, .started
	call Random
	ld e, a
	ld d, 0
	bit 0, a
	call z, KR_Negate
	call KR_SetXVel
.started:
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_Y + 1
	ld a, [hld]
	or a
	jr nz, .draw
	ld a, [hl]
	cp 180
	jr c, .draw
	call DeleteObject
	jp NextObject

.draw:
	jp KRool_DrawBall

; ---------------------------------------------------------------------------
; What the gases do to the Kong, and a scene that keeps him still.
; FX_SLOW, FX_MIRROR and FX_HOLD come between RunObjects and the player's routine:
; his object gets KRool_PlayerHeld as its routine, which lets the real one run (or
; not), and K. Rool puts it back after that.

KRool_UpdateFx:
	ld a, [wKongFx]
	or a
	ret z
	bit 7, a
	jr nz, .begin
	cp FX_ICE
	jp z, .ice
	cp FX_HOLD
	jr z, .held
	ld a, [wPlayer + PLAYER_BLINK_TIMER]
	or a
	jp nz, KRool_EndFx ; he was hurt
	ld a, [wFrameCounter]
	rrca
	jr c, .got_time
	ld hl, wKongFxTime
	dec [hl]
	jp z, KRool_EndFx
.got_time:
	call KRool_BlinkKong
	ld a, [wKongFx]
	cp FX_MIRROR
	jr nz, .wrap
	call KRool_IsWrapped
	call nz, KRool_SwapSides
	jr .wrap

.held: ; the buttons are as they were again
	call KRool_IsWrapped
	ret z
	ld hl, wKongJoy
	ld a, [hli]
	ldh [hJoyHeld], a
	ld a, [hl]
	ldh [hJoyPressed], a
.wrap:
	call KRool_IsWrapped
	ret z
	jp KRool_Wrap

.begin:
	and $7f
	ld e, a
	push de
	call KRool_TakeOffFx
	pop de
	ld a, e
	ld [wKongFx], a
	call KRool_TintKong
	ld a, FX_TIME
	ld [wKongFxTime], a
	ld a, [wKongFx]
	cp FX_ICE
	jr nz, KRool_Wrap
	; frozen
	xor a
	ld [wKongFxTime], a
	ld [wKongPresses], a
	ld [wKongShift], a
	push bc
	ld bc, 0
	rst_farcall Player_SetStunned
	ld de, 0
	call KR_SetXVel
	call KR_SetYVel
	pop bc
	kr_sound SFX_CLANG
	ld hl, wPlayer + OBJ_BANK
	ld de, Player_Frozen
	ld a, BANK(Player_Frozen)
	jr KRool_SetHandler

.ice:
	call KRool_BlinkKong
	ld hl, wPlayer + OBJ_HANDLER
	ld a, [hli]
	cp LOW(Player_Frozen)
	jr nz, KRool_EndFx
	ld a, [hl]
	cp HIGH(Player_Frozen)
	ret z
	; fallthrough

; It is over.
KRool_EndFx:
	call KRool_TakeOffFx
	xor a
	ld [wKongFx], a
	jp KRool_UntintKong

KRool_TakeOffFx:
	ld a, [wKongFx]
	or a
	ret z
	cp FX_ICE
	jr z, KRool_Thaw
	call KRool_IsWrapped
	ret nz
KRool_Unwrap:
	ld hl, wKongHandler
	ld a, [hli]
	ld e, [hl]
	inc l
	ld d, [hl]
	ld hl, wPlayer + OBJ_BANK
KRool_SetHandler: ; [hl] = a, de
	ld [hli], a
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

KRool_Thaw:
	ld hl, wPlayer + OBJ_HANDLER
	ld a, [hli]
	cp LOW(Player_Frozen)
	ret nz
	ld a, [hl]
	cp HIGH(Player_Frozen)
	ret nz
	ld a, BANK(Player_Hurt) ; until he lands
	ld de, Player_Hurt
	dec l
	dec l
	jr KRool_SetHandler

; The player's routine is kept and KRool_PlayerHeld runs in its place.
KRool_Wrap:
	ld hl, wPlayer + OBJ_BANK
	ld a, [hli]
	ld e, [hl]
	inc l
	ld d, [hl]
	ld hl, wKongHandler
	call KRool_SetHandler
	ld hl, wPlayer + OBJ_BANK
	ld a, BANK(KRool_PlayerHeld)
	ld de, KRool_PlayerHeld
	jr KRool_SetHandler

; zero flag = the player's routine has not run since KRool_Wrap
KRool_IsWrapped:
	ld hl, wPlayer + OBJ_BANK
	ld a, [hli]
	cp BANK(KRool_PlayerHeld)
	ret nz
	ld a, [hli]
	cp LOW(KRool_PlayerHeld)
	ret nz
	ld a, [hl]
	cp HIGH(KRool_PlayerHeld)
	ret

; A scene begins: the player stands still.
KRool_Hold:
	call KRool_EndFx
	ld a, FX_HOLD
	ld [wKongFx], a
	jr KRool_Wrap

; In the place of the player's routine. bc = 0
KRool_PlayerHeld::
	ld a, [wKongFx]
	cp FX_SLOW
	jr z, .slow
	cp FX_MIRROR
	jr z, .mirror
	cp FX_HOLD
	jr nz, .run
	ld hl, wKongJoy
	ldh a, [hJoyHeld]
	ld [hli], a
	ldh a, [hJoyPressed]
	ld [hl], a
	xor a
	ldh [hJoyHeld], a
	ldh [hJoyPressed], a
	jr .run

.mirror:
	call KRool_SwapSides
.run:
	call KRool_Unwrap
	jp RunObjects

.slow:
	ld a, [wFrameCounter]
	rrca
	jr nc, .run
	; he does nothing; what was pressed now counts in the next frame
	ldh a, [hJoyPressed]
	cpl
	ld e, a
	ldh a, [hJoyHeld]
	and e
	ldh [hJoyHeld], a
	jp NextObject

; Left and right of the buttons change places.
KRool_SwapSides:
	ldh a, [hJoyHeld]
	call .swap
	ldh [hJoyHeld], a
	ldh a, [hJoyPressed]
	call .swap
	ldh [hJoyPressed], a
	ret

.swap: ; bits 4 and 5
	ld e, a
	and $30
	jr z, .same
	cp $30
	jr z, .same
	ld a, e
	xor $30
	ret

.same:
	ld a, e
	ret

; Player_Frozen (bank 9) calls this. bc = 0.
KRool_PlayerFrozen::
	ld bc, 0
	; back from where the last press moved him
	ld hl, wKongShift
	ld a, [hl]
	or a
	jr z, .in_place
	ld [hl], 0
	cpl
	inc a
	ld hl, wPlayer + OBJ_X
	call KR_AddSigned
.in_place:
	ldh a, [hJoyPressed]
	and $03
	jr z, .no_press
	ld hl, wKongPresses
	inc [hl]
	ld a, [hl]
	cp ICE_PRESSES
	jr z, .free
	; the more, the further
	rrca
	rrca
	rrca
	and $03
	inc a
	bit 0, [hl]
	jr z, .got_shift
	cpl
	inc a
.got_shift:
	ld [wKongShift], a
	ld hl, wPlayer + OBJ_X
	call KR_AddSigned
.no_press:
	ld hl, wKongFxTime
	ld a, [hl]
	cp ICE_FLOATS
	jr nc, .falls
	inc [hl]
	ret

.falls:
	ld de, 0
	call KR_SetXVel
	rst_farcall Player_Move
	ret

.free:
	call KRool_Burst
	jp KRool_TakeOffFx

; ---- the Kong's colours. Diddy has palette 2, Dixie 1 and 3 and her hair, which
; stays as it is: K. Rool shares that one.

KRool_SaveKongPalettes:
	ld de, wKRoolPalettes
	ld hl, wOBJPalettes + 8
	jr KRool_CopyPalettes

KRool_UntintKong:
	ld hl, wKRoolPalettes
	ld de, wOBJPalettes + 8
KRool_CopyPalettes:
	ld a, $04
	ldh [rSVBK], a
	push bc
	ld b, 24
.next:
	ld a, [hli]
	ld [de], a
	inc de
	dec b
	jr nz, .next
	pop bc
	ld a, [wPaletteUpdate]
	or $02
	ld [wPaletteUpdate], a
	ret

; Every 8 frames: the other Kong may be in front now, and before the end his own
; colours come through.
KRool_BlinkKong:
	ld a, [wFrameCounter]
	and $07
	ret nz
	call KRool_UntintKong
	ld a, [wKongFx]
	cp FX_ICE
	jr z, KRool_TintKong
	ld a, [wKongFxTime]
	cp FX_WARNING
	jr nc, KRool_TintKong
	ld a, [wFrameCounter]
	bit 3, a
	ret nz
	; fallthrough

KRool_TintKong:
	ld a, [wKongFx]
	call KRool_GetColours
	lead_is_dixie
	ld a, 2
	jp nc, KRool_SetColours
	push de
	ld a, 1
	call KRool_SetColours
	pop de
	ld a, 3
	jp KRool_SetColours

; ---------------------------------------------------------------------------
; Looks at the middle between the player and Donkey Kong, or at him if that is too far
KRool_WatchBoth:
	push bc
	field KR_OTHER
	ld a, [hl]
	call KRool_UnpackSlot
	field OBJ_X
	ld a, [hli]
	ld d, [hl]
	ld e, a
	pop bc
	ld a, [wPlayer + OBJ_X]
	ld l, a
	ld a, [wPlayer + OBJ_X + 1]
	ld h, a
	push hl
	ld a, l
	sub e
	ld l, a
	ld a, h
	sbc a, d
	ld h, a
	; + 144 is less than 288?
	push de
	ld de, 144
	add hl, de
	ld de, -288
	add hl, de
	pop de
	pop hl
	jp c, KRool_Watch
	add hl, de
	srl h
	rr l
	ld d, h
	ld e, l
	jp KRool_Watch

; Donkey Kong, tied to a rope

; At x = de; y = a: starts up there. KR_OTHER = his slot
KRool_SpawnDK:
	push bc
	push af
	push de
	call AllocObject
	ld hl, Init_KRoolDK
	call InitObject
	pop de
	field OBJ_X
	ld a, e
	ld [hli], a
	ld [hl], d
	pop af
	field OBJ_Y
	ld [hli], a
	cp 240
	ld a, 0
	jr c, .got_y
	dec a
.got_y:
	ld [hl], a
	call KRool_PackSlot
	pop bc
	field KR_OTHER
	ld [hl], a
	ret

Init_KRoolDK:
	obj_byte OBJ_FLAGS, $11
	obj_handler KRool_DK
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, 0
	obj_word OBJ_YACCEL, 32
	obj_word OBJ_TARGET_YVEL, $0600
	obj_word OBJ_ANIM, Anim_Dkc2_DonkeyKong_Hang
	obj_end

; Donkey Kong gets script de, and does a (DK_*).
KRool_TellDK:
	push bc
	push af
	field KR_OTHER
	ld a, [hl]
	call KRool_UnpackSlot
	call KR_SetAnim
	pop af
	field DK_DOES
	ld [hl], a
	or a
	jr z, .done
	cp DK_WAITS
	jr z, .done
	dec a
	push af
	set_word OBJ_YACCEL, 16
	set_word OBJ_TARGET_YVEL, -$0400
	pop af ; DK_RISES
	jr z, .done
	set_word OBJ_YACCEL, 32
	set_word OBJ_TARGET_YVEL, $0600
.done:
	pop bc
	ret

KRool_DK::
	field DK_DOES
	ld a, [hl]
	or a
	jr z, .falls
	dec a
	jr z, .rises
	dec a
	jr nz, .draw ; DK_WAITS
	; free: onto the ground
	call UpdateVelocity
	call ApplyVelocity
	call KRool_IsDKDown
	jr nc, .draw
	ld de, 0
	call KR_SetYVel
	jr .draw

.falls:
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_Y + 1
	ld a, [hld]
	or a
	jr nz, .draw
	ld a, [hl]
	cp DK_FEET
	jr c, .draw
	ld [hl], DK_FEET
	; the rope is tight: once back up a little
	ld de, 0
	field DK_BOUNCED
	ld a, [hl]
	or a
	jr nz, .stop
	inc [hl]
	field OBJ_YVEL + 1
	ld [hl], HIGH(-$0100)
	jr .draw

.stop:
	call KR_SetYVel
	jr .draw

.rises:
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_Y + 1
	bit 7, [hl]
	jr z, .draw
	dec l
	ld a, [hl]
	cp -40 & $ff
	jr nc, .draw
	call DeleteObject
	jp NextObject

.draw:
	call AnimateObject
	jp NextObject

KRool_IsDKDown:
	field OBJ_Y
	ld a, [hl]
	cp KROOL_GROUND
	ccf
	ret nc
	ld [hl], KROOL_GROUND
	ret

; ---------------------------------------------------------------------------
; The first scene of K. Rool Duel, once: he beats and shoots his prisoner.

KRool_FirstIntro:
	jr z, .run
	ld a, KROOL_FLAG_SEEN
	call KRool_GetFlag
	jp nz, KRool_NextStep
	call KRool_Hold
	ld de, 304
	ld a, KROOL_GROUND - 2
	call KRool_SpawnDK
	ld de, Anim_Dkc2_DonkeyKong_Hang
	ld a, DK_WAITS
	call KRool_TellDK
	ld de, 300
	call KRool_Watch
	kr_anim KRool_Wait
	xor a
	ld e, 120
	jp KRool_SetSub

.run:
	ld hl, .parts
	jp KRool_RunSub

.parts:
	dw .waits, .poked, .poked_again, .slams, .shoots, .shoots, .shoots, .rises, .over

.waits:
	call KR_Timer
	ret nz
	ld a, 1
.poke:
	ld e, 60
	call KRool_SetSub
	kr_anim KRool_Poke
	jr .hit

.poked:
	call KR_Timer
	ret nz
	ld a, 2
	jr .poke

.poked_again:
	call KR_Timer
	ret nz
	kr_anim KRool_Slam
	ld a, 3
	ld e, 70
	call KRool_SetSub
.hit:
	kr_sound SFX_HURT
	ld de, (-24 & $ff) << 8 | 28
	call KRool_Puff
	ld de, Anim_Dkc2_DonkeyKong_Swing
	ld a, DK_WAITS
	jp KRool_TellDK

.slams:
	call KR_Timer
	ret nz
.shoot:
	field KR_SUB
	ld a, [hl]
	inc a
	ld e, 45
	call KRool_SetSub
	kr_anim KRool_Shoot
	kr_sound SFX_BANG
	ld hl, Init_KRoolBallOff
	ld de, (-8 & $ff) << 8 | 26
	call KRool_SpawnHere
	jr .hit

.shoots:
	call KR_Timer
	ret nz
	field KR_SUB
	ld a, [hl]
	cp 6
	jr nz, .shoot
	ld de, Anim_Dkc2_DonkeyKong_Hang
	ld a, DK_RISES
	call KRool_TellDK
	ld a, 7
	ld e, 60
	jp KRool_SetSub

.rises:
	call KR_Timer
	ret nz
	call KRool_StopWatching
	ld a, 8
	ld e, 30
	jp KRool_SetSub

.over:
	call KR_Timer
	ret nz
	ld a, KROOL_FLAG_SEEN
	call KRool_SetFlag
	call KRool_EndFx
	jp KRool_NextStep

; A ball that has done its work and falls out of the room
Init_KRoolBallOff:
	obj_include Init_KRoolBit
	obj_word OBJ_ANIM, Anim_Dkc2_KRoolBall_Roll
	obj_end

; level flag a. zero flag = not set
KRool_GetFlag:
	call KRool_FlagAddress
	and [hl]
	ret

KRool_SetFlag:
	call KRool_FlagAddress
	or [hl]
	ld [hl], a
	ret

; flags 0-7: hl, a = its bit
KRool_FlagAddress:
	call GetBitMask
	ld a, $04
	ldh [rSVBK], a
	ld a, [wLevel]
	add a, a
	add a, a
	add a, 2 ; the word that a restart leaves alone
	ld l, a
	ld h, HIGH(wBonusesFound)
	ld a, e
	ret

; ---------------------------------------------------------------------------
; He lies there, and Donkey Kong comes down. ArgA = 1: he breaks free.

KRool_Finale:
	jr z, .run
	set_byte OBJ_COLLISION, 0
	call KRool_Hold
	call KRool_ArgA
	ld a, e
	or a
	jr nz, .last
	call KRool_IsLeft ; between the two
	ld de, 48
	jr c, .place
	ld de, -48
	jr .place

.last: ; he is going to fly to the right
	ld de, -24
.place:
	field OBJ_X
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	ld d, h
	ld e, l
	; the two are what is to be seen, wherever the Kong is
	push de
	call KRool_Watch
	pop de
	ld a, -20 & $ff
	call KRool_SpawnDK
	call KRool_SpawnDKBarrel
	kr_anim KRool_Fall
	kr_sound SFX_THUD
	xor a
	ld e, 110
	jp KRool_SetSub

.run:
	ld hl, .parts
	jp KRool_RunSub

.parts:
	dw .lies, .laughed_at, .gets_up, .shakes, .winds_up, .struck

.lies:
	call KR_Timer
	ret nz
	ld de, Anim_Dkc2_DonkeyKong_Cheer
	ld a, DK_FALLS
	call KRool_TellDK
	ld a, 1
	ld e, 90
	jp KRool_SetSub

.laughed_at:
	call KR_Timer
	ret nz
	kr_anim KRool_GetUp
	ld a, 2
	ld e, 68
	call KRool_SetSub
	call KRool_ArgA
	ld a, e
	or a
	ret nz
	ld de, Anim_Dkc2_DonkeyKong_Hang
	ld a, DK_RISES
	jp KRool_TellDK

.gets_up:
	call KR_Timer
	ret nz
	call KRool_ArgA
	ld a, e
	or a
	jr nz, .breaks_free
	set_byte OBJ_COLLISION, KROOL_MASK
	call KRool_StopWatching
	call KRool_EndFx
	jp KRool_NextStep

.breaks_free:
	kr_sound SFX_BANG
	ld de, Anim_Dkc2_DonkeyKong_Drop
	ld a, DK_FREE
	call KRool_TellDK
	ld a, 3
	ld e, 80
	jp KRool_SetSub

.shakes:
	call KRool_Tremble
	ret nz
	ld de, Anim_Dkc2_DonkeyKong_WindUp
	ld a, DK_FREE
	call KRool_TellDK
	ld a, 4
	ld e, 18
	jp KRool_SetSub

.winds_up:
	call KR_Timer
	ret nz
	ld de, Anim_Dkc2_DonkeyKong_Punch
	ld a, DK_FREE
	call KRool_TellDK
	ld a, 5
	ld e, 6
	jp KRool_SetSub

.struck:
	call KR_Timer
	ret nz
	call KRool_Burst
	kr_sound SFX_HURT
	jp KRool_NextStep

; For who has lost his partner. It is out of the way, over the middle.
KRool_SpawnDKBarrel:
	ld a, [wKongs]
	bit 1, a
	ret nz
	push bc
	call AllocObject
	ld hl, ObjInit_DKBarrel_2
	ld a, BANK(ObjInit_DKBarrel_2)
	call Dkc2_InitFromBank
	set_word OBJ_X, 225
	set_word OBJ_Y, 96
	pop bc
	ret

; ---------------------------------------------------------------------------
; Donkey Kong has struck: K. Rool flies through the wall.

KRool_KnockedOut:
	jr z, .run
	set_byte OBJ_OAM_ATTR, $20
	kr_anim KRool_Fly
	ld de, 416
	call KR_SetXVel
	ld de, -416
	call KR_SetYVel
	set_word OBJ_TARGET_YVEL, 0
	set_word OBJ_YACCEL, 4
	xor a
	ld e, 0
	jp KRool_SetSub

.run:
	ld hl, .parts
	jp KRool_RunSub

.parts:
	dw .flies, .gone, .farewell

.flies:
	; the camera goes with him
	field OBJ_X
	ld a, [hli]
	ld d, [hl]
	ld e, a
	push de
	call KRool_Watch
	pop de
	ld hl, -KROOL_OUT
	add hl, de
	ret nc
	call KRool_Burst
	ld a, 6
.next_bit:
	push af
	ld hl, Init_KRoolBit
	ld de, (-20 & $ff) << 8
	call KRool_SpawnHere
	pop af
	dec a
	jr nz, .next_bit
	ld de, 0
	call KR_SetXVel
	call KR_SetYVel
	set_byte KR_SHOW, 2
	ld a, 1
	ld e, 90
	jp KRool_SetSub

.gone:
	call KR_Timer
	ret nz
	call KRool_WatchBoth
	ld de, Anim_Dkc2_DonkeyKong_Wave
	ld a, DK_FREE
	call KRool_TellDK
	ld a, 2
	ld e, 90
	jp KRool_SetSub

.farewell:
	call KR_Timer
	ret nz
	call KRool_StopWatching
	call KRool_EndFx
	push bc
	rst_farcall Dkc2_SpawnKudgelPrize
	pop bc
	jp DeleteObjectForGood ; or he would be back when his place comes into view

; ---------------------------------------------------------------------------
; Krocodile Kore: up out of the picture, and far away into the lagoon.

KRool_FallsInWater:
	jr z, .run
	call KRool_Hold
	set_byte OBJ_COLLISION, 0
	kr_anim KRool_Angry
	ld de, -$0200
	call KR_SetYVel
	ld a, OBJGFX_SFX_KUDGEL_GONE
	ld [wSFXQueue + OBJGFX_SFX_KUDGEL_GONE_CH], a
	xor a
	ld e, 0
	jp KRool_SetSub

.run:
	ld hl, .parts
	jp KRool_RunSub

.parts:
	dw .rises, .is_away, .falls, .steam

.rises:
	field OBJ_Y + 1
	bit 7, [hl]
	ret z
	ld de, 0
	call KR_SetYVel
	set_byte KR_SHOW, 2
	ld de, KORE_WATER_X
	call KRool_Watch
	ld a, 1
	ld e, 75
	jp KRool_SetSub

.is_away:
	call KR_Timer
	ret nz
	set_word OBJ_X, KORE_WATER_X
	set_word OBJ_Y, 0
	set_byte OBJ_LAYER, 2
	set_byte KR_SHOW, 0
	kr_anim KRoolFar_Fall
	ld de, $0100
	call KR_SetYVel
	ld a, 2
	ld e, 0
	jp KRool_SetSub

.falls:
	field OBJ_Y
	ld a, [hl]
	cp KORE_WATER_Y
	ret c
	ld de, 0
	call KR_SetYVel
	set_byte KR_SHOW, 2
	kr_sound SFX_WATER
	call KRool_Burst
	ld a, 3
	ld e, 240
	jp KRool_SetSub

.steam:
	call KR_Timer
	jr z, .over
	and $1f
	ret nz
	ld a, [hl]
	swap a
	and $03
	sub 2
	add a, a
	add a, a
	add a, a
	ld e, a
	ld d, -8 & $ff
	jp KRool_Puff

.over:
	call KRool_EndFx
	call KRool_StopWatching
	push bc
	rst_farcall Dkc2_EndBossLevel
	pop bc
	jp DeleteObjectForGood ; or he would be back when his place comes into view
