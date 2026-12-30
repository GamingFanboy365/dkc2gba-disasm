; Donkey Kong Country 2: Kleever, the boss of Kleever's Kiln, his fire, the
; hooks across the lava and the cannonballs.
;
; A hand of lava holds the sword up beside the ground on the left and throws
; fire. A cannonball falls, thrown at him it counts, and hooks lead to the other
; side, where he goes too. After three hits the hand sinks; the sword comes up
; alone, chases the player, slashes and whirls. The sixth hit breaks it.
; GBA: gKleeverPattern, Kleever_State*, KleeverFireball_Update, BossHook_State*,
; KleeverShard_Init. Places, speeds and times are the GBA's but for what is
; marked "view": the GBC shows 160 x 144 pixels.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"

DEF KLEEVER_LEFT   EQU 185 ; where he stands in the lava
DEF KLEEVER_RIGHT  EQU 508
DEF KLEEVER_MIDDLE EQU 380
DEF KLEEVER_BELOW  EQU 408 ; Y under the lava he comes from
DEF KLEEVER_GROUND EQU 302 ; Y of the ground, which is to the left of 165
DEF KLEEVER_SHORE_LEFT  EQU 165 ; and to the right of 535
DEF KLEEVER_SHORE_RIGHT EQU 535
DEF KLEEVER_SURFACE EQU 350 ; of the lava
DEF KLEEVER_LAVA   EQU 366 ; what falls in is gone
DEF KLEEVER_UPRIGHT EQU 5  ; pictures of the sword: 0 leans back, 5 upright,
                           ; 15 level in front of him, 16-18 turning round

; Fields. $06-$0c are for the terrain, which he does not touch.
DEF KL_HAND    EQU $06 ; (word) the hand, 0 = none
DEF KL_OFFX    EQU $08 ; how far he is drawn from where he is
DEF KL_OFFY    EQU $09
DEF KL_SHAKE   EQU $0a ; not 0: pixels he shakes up and down
DEF KL_HANDPIC EQU $0b
DEF KL_THROW   EQU $0c ; 1 swings back, 2 has thrown the fire
DEF KL_STEP    EQU $2e ; (word) in Kleever_Pattern
DEF KL_LOOP    EQU $30 ; (word) the step before the first of the loop
                       ; $32: D2_TIMER
DEF KL_NEW     EQU $33 ; not 0: first frame of the state
DEF KL_STATE   EQU $34 ; (word) routine
DEF KL_AFTER   EQU $36 ; (word) state after he has turned round
DEF KL_TIME    EQU $38 ; (word) pictures * 256
DEF KL_LAYOUT  EQU $3a ; hooks that go when the player is over there, $ff none
DEF KL_PICTURE EQU $3b
DEF KL_COLOURS EQU $3c ; his own palette slot

; Fields of the hooks. $32-$37 are those of DKC1's Rope, $38 its flags.
DEF HOOK_TO_Y   EQU $2e
DEF HOOK_LAYOUT EQU $30 ; bit in wKleeverHooks
; bits 0-2: the hooks of this layout go. (Krow has the byte in his level.)
DEF wKleeverHooks EQU wKrowEggs
DEF wKleeverOver  EQU wKrowBeaten

SECTION "DKC2 Kleever", ROMX, BANK[$8c]

; ---------------------------------------------------------------------------
; What he does: state, its number. A hit goes on behind the next Restart, which
; goes back to the last SetLoop.
MACRO kleever_step
	dw \1
	db \2
ENDM
DEF KLEEVER_STEP_SIZE EQU 3

Kleever_Pattern:
	kleever_step Kleever_Hover, 60
	kleever_step Kleever_Emerge, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_Shoot, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_Shoot, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_Shoot, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_BallLeft, 0
	kleever_step Kleever_Hover, 120
	kleever_step Kleever_SetLoop, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_Shoot, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_BallLeft, 0
	kleever_step Kleever_Shoot, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_BallLeft, 0
	kleever_step Kleever_Shoot, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_BallLeft, 0
	kleever_step Kleever_Hover, 120
	kleever_step Kleever_Restart, 0
	; the first hit: to the right
	kleever_step Kleever_Hit, 1
	kleever_step Kleever_BallRight, 0
	kleever_step Kleever_SetLoop, 0
	kleever_step Kleever_Follow, 90
	kleever_step Kleever_IsAtSide, 1
	kleever_step Kleever_HooksMayGo, 0
	kleever_step Kleever_SetLoop, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_Shoot, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_BallRight, 0
	kleever_step Kleever_Shoot, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_BallRight, 0
	kleever_step Kleever_Shoot, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_BallRight, 0
	kleever_step Kleever_Hover, 120
	kleever_step Kleever_Restart, 0
	; the second: back
	kleever_step Kleever_Hit, 2
	kleever_step Kleever_BallLeft, 0
	kleever_step Kleever_SetLoop, 0
	kleever_step Kleever_Follow, 90
	kleever_step Kleever_IsAtSide, 0
	kleever_step Kleever_HooksMayGo, 1
	kleever_step Kleever_SetLoop, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_Shoot, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_BallLeft, 0
	kleever_step Kleever_Shoot, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_BallLeft, 0
	kleever_step Kleever_Shoot, 0
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_BallLeft, 0
	kleever_step Kleever_Hover, 120
	kleever_step Kleever_Restart, 0
	; the third: without the hand
	kleever_step Kleever_Hit, 3
	kleever_step Kleever_DropHooks, 1
	kleever_step Kleever_Sink, 0
	kleever_step Kleever_Emerge, 1
	kleever_step Kleever_Hooks, 2
	kleever_step Kleever_Hover, 30
	kleever_step Kleever_Chase, 0
	kleever_step Kleever_Hover, 120
	kleever_step Kleever_Whirl, 200
	kleever_step Kleever_BallRight, 0
	kleever_step Kleever_SetLoop, 0
	kleever_step Kleever_Chase, 0
	kleever_step Kleever_BallRight, 0
	kleever_step Kleever_Restart, 0
	kleever_step Kleever_Hit, 0
	kleever_step Kleever_Whirl, 200
	kleever_step Kleever_BallLeft, 0
	kleever_step Kleever_SetLoop, 0
	kleever_step Kleever_Chase, 0
	kleever_step Kleever_BallLeft, 0
	kleever_step Kleever_Restart, 0
	kleever_step Kleever_Hit, 0
	kleever_step Kleever_Whirl, 200
	kleever_step Kleever_BallRight, 0
	kleever_step Kleever_SetLoop, 0
	kleever_step Kleever_Chase, 0
	kleever_step Kleever_BallRight, 0
	kleever_step Kleever_Restart, 0
	; the last
	kleever_step Kleever_Hit, 4
	kleever_step Kleever_BreakApart, 0

; ---------------------------------------------------------------------------
; Every frame

; view: he waits until the player has come so far that he can be seen.
DEF KLEEVER_STARTS EQU 76

Dkc2_Kleever::
	xor a
	ld [wKleeverHooks], a
	ld [wKleeverOver], a
	set_word OBJ_X, KLEEVER_LEFT
	set_word OBJ_Y, KLEEVER_BELOW
	ld a, [wPlayer + OBJ_X]
	cp KLEEVER_STARTS
	jp c, NextObject
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $07
	field KL_COLOURS
	ld [hl], a
	call Kleever_NewHand
	ld de, Kleever_Pattern
	call Kleever_EnterStep
	set_state Dkc2_KleeverFights
	jp NextObject

Dkc2_KleeverFights::
	; from where he is drawn to where he is
	field KL_OFFX
	xor a
	sub [hl]
	ld e, a
	field OBJ_X
	call Kleever_AddSigned
	field KL_OFFY
	xor a
	sub [hl]
	ld e, a
	field OBJ_Y
	call Kleever_AddSigned
	call Kleever_CheckHooks
	field KL_STATE
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call .run
	field OBJ_FLAGS
	ld a, [hl]
	or a
	jp z, NextObject ; it was his last state
	call Kleever_Show
	jp NextObject

; State hl. Zero flag clear: this is its first frame.
.run:
	push hl
	field KL_NEW
	ld a, [hl]
	ld [hl], $00
	or a
	ret

; word [hl] += signed e
Kleever_AddSigned:
	ld a, e
	rlca
	sbc a, a
	ld d, a
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
	ret

; The engine works on every sprite of an object, on the screen or not. bc is only
; drawn when it is at most e (up to 47) pixels to the side of what can be seen,
; and not far above or below.
Kleever_DrawIfSeen:
	ld d, $00
	field OBJ_X
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	ldh a, [hCameraX]
	ld d, a
	ld a, l
	sub d
	ld l, a
	ldh a, [hCameraX + 1]
	ld d, a
	ld a, h
	sbc a, d
	jr nz, .hide
	ld a, e
	add a, a
	add a, 160
	cp l
	jr c, .hide
	ld d, $00
	field OBJ_Y
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	ldh a, [hCameraY]
	ld d, a
	ld a, l
	sub d
	ldh a, [hCameraY + 1]
	ld d, a
	ld a, h
	sbc a, d
	jr nz, .hide
	field OBJ_FLAGS
	set 4, [hl]
	ret

.hide:
	field OBJ_FLAGS
	res 4, [hl]
	ret

; Where and how he and his hand are drawn, and his box.
Kleever_Show:
	field KL_PICTURE
	ld a, [hl]
	inc a
	jp z, AnimateObject ; broken: the handle has a script
	dec a
	ldh [hTempX], a
	; box: as the picture, 14 and 15 as 13, turning as upright
	cp 16
	jr c, .no_turn
	ld a, KLEEVER_UPRIGHT
.no_turn:
	cp 13
	jr c, .got_box
	ld a, 13
.got_box:
	add a, OBJGFX_KLEEVER_BOXES
	field OBJ_HITBOX
	ld [hl], a
	ldh a, [hTempX]
	ld hl, Kleever_Pictures
	call Kleever_GetPicture
	field OBJ_FRAME
	ld a, e
	ld [hli], a
	ld [hl], d
	; swings in the air: 4 pixels, 128 frames (102 on the GBA)
	ld a, [wFrameCounter]
	rrca
	rrca
	and $1f
	ld hl, Kleever_Bobbing
	add a, l
	ld l, a
	adc a, h
	sub l
	ld h, a
	ld e, [hl]
	field KL_SHAKE
	ld a, [hl]
	or a
	jr z, .got_y
	ld e, a
	ld a, [wFrameCounter]
	and $02
	jr z, .got_y
	xor a
	sub e
	ld e, a
.got_y:
	push de
	call Kleever_PlaceHand
	pop de
	; the hand moves the sword while it throws
	ld d, $00
	field KL_THROW
	ld a, [hl]
	or a
	jr z, .got_offset
	ldh a, [hTempX]
	add a, a
	ld hl, .throw
	add a, l
	ld l, a
	adc a, h
	sub l
	ld h, a
	ld a, [hli]
	ld d, a
	ld a, [hl]
	add a, e
	ld e, a
	field OBJ_OAM_ATTR
	bit 5, [hl]
	jr z, .got_offset
	xor a
	sub d
	ld d, a
.got_offset:
	field KL_OFFX
	ld a, d
	ld [hli], a
	ld [hl], e
	push de
	field OBJ_Y
	call Kleever_AddSigned
	pop de
	ld e, d
	field OBJ_X
	call Kleever_AddSigned
	ld e, 44
	jp Kleever_DrawIfSeen

.throw: ; gKleeverThrowSpeedA and B: X, Y by picture 0-7
	db 29, 8, 22, 4, 16, 2, 8, 1, 0, 0, -4, 0, -8, 3, -12, 5

Kleever_Bobbing:
	db 0, 1, 2, 2, 3, 3, 4, 4, 4, 4, 4, 3, 3, 2, 2, 1
	db 0, -1, -2, -2, -3, -3, -4, -4, -4, -4, -4, -3, -3, -2, -2, -1

; de = word a of the list hl
Kleever_GetPicture:
	add a, a
	add a, l
	ld l, a
	adc a, h
	sub l
	ld h, a
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ret

Kleever_Pictures:
	kleever_frames
Kleever_HandPictures:
	kleever_hand_frames

; His hand, 42 pixels under him, and e more.
Kleever_PlaceHand:
	field KL_HAND + 1
	ld a, [hld]
	or a
	ret z
	ld h, [hl]
	push bc
	push af
	push hl
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $20
	ldh [hTempY], a
	field KL_HANDPIC
	ld a, [hl]
	ldh [hTempY + 1], a
	ld a, e
	rlca
	sbc a, a
	ld d, a
	field OBJ_Y
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	ld de, 42
	add hl, de
	push hl
	field OBJ_X
	ld a, [hli]
	ld d, [hl]
	ld e, a
	pop hl ; Y
	ld a, h
	ldh [hTempX + 1], a
	ld a, l
	pop hl ; low byte of the hand
	ld c, h
	pop hl ; high byte
	ld b, h
	push af
	field OBJ_X
	ld a, e
	ld [hli], a
	ld [hl], d
	pop af
	field OBJ_Y
	ld [hli], a
	ldh a, [hTempX + 1]
	ld [hl], a
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $df
	ld l, a
	ldh a, [hTempY]
	or l
	field OBJ_OAM_ATTR
	ld [hl], a
	ldh a, [hTempY + 1]
	ld hl, Kleever_HandPictures
	call Kleever_GetPicture
	field OBJ_FRAME
	ld a, e
	ld [hli], a
	ld [hl], d
	pop bc
	ret

Kleever_NewHand:
	push bc
	call AllocObject
	jr c, .none
	ld hl, ObjInit_KleeverHand
	call InitObject
	ld d, b
	ld e, c
	pop bc
	field KL_HAND
	ld [hl], e
	inc l
	ld [hl], d
	; the lava splashes where the hand is
	push bc
	push de
	call AllocObject
	pop de
	jr c, .none
	push de
	ld hl, ObjInit_KleeverLava
	call InitObject
	pop de
	field D2_A
	ld [hl], e
	inc l
	ld [hl], d
.none:
	pop bc
	ret

; GBA: KleeverPart
ObjInit_KleeverLava:
	obj_byte OBJ_FLAGS, $01
	obj_handler Dkc2_KleeverLava
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_PALETTE, OBJGFX_KLEEVERFIRE_PAL
	obj_word OBJ_ANIM, OBJGFX_KLEEVER_LAVA
	obj_word OBJ_Y, KLEEVER_SURFACE
	obj_word OBJ_X, KLEEVER_LEFT
	obj_end

Dkc2_KleeverLava::
	; D2_A = the hand: is it still there?
	field D2_A
	ld a, [hli]
	ld h, [hl]
	add a, LOW(wObjects)
	ld l, a
	ld a, h
	adc a, HIGH(wObjects)
	ld h, a
	bit 0, [hl]
	jr z, .gone
	inc l
	inc l
	ld a, [hl]
	cp LOW(Dkc2_KleeverHand)
	jr nz, .gone
	ld a, l
	add a, OBJ_X - OBJ_HANDLER
	ld l, a
	ld a, [hli]
	ld d, [hl]
	field OBJ_X
	ld [hli], a
	ld [hl], d
	ld e, 24
	call Kleever_DrawIfSeen
	field OBJ_FLAGS
	bit 4, [hl]
	call nz, AnimateObject
	jp NextObject

.gone:
	call DeleteObject
	jp NextObject

; Lava spouts where object bc is. hl = one of the two lists
Kleever_SpawnEmbers:
	push bc
	push hl
	field OBJ_X
	ld a, [hli]
	ld d, [hl]
	ld e, a
	call AllocObject
	pop hl
	jr c, .none
	push de
	call InitObject
	pop de
	field OBJ_X
	ld [hl], e
	inc l
	ld [hl], d
.none:
	pop bc
	ret

ObjInit_KleeverEmbers: ; when he comes up
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KleeverEmbers
	obj_byte OBJ_LAYER, $00
	obj_byte OBJ_PALETTE, OBJGFX_KLEEVERFIRE_PAL
	obj_word OBJ_ANIM, OBJGFX_KLEEVER_EMBERS_SLOW
	obj_word OBJ_Y, KLEEVER_SURFACE
	obj_byte D2_TIMER, 11 * 8 - 1
	obj_end

ObjInit_KleeverEmbers_Fast: ; when the handle falls in
	obj_include ObjInit_KleeverEmbers
	obj_word OBJ_ANIM, OBJGFX_KLEEVER_EMBERS_FAST
	obj_byte D2_TIMER, 5 * 8 - 1
	obj_end

Dkc2_KleeverEmbers::
	call AnimateObject
	call Dkc2_Timer
	call z, DeleteObject
	jp NextObject

ObjInit_KleeverHand:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KleeverHand
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, OBJGFX_KLEEVERFIRE_PAL
	obj_word OBJ_FRAME, OBJGFX_KLEEVERHAND_FRAME
	obj_word OBJ_Y, KLEEVER_BELOW + 42
	obj_word OBJ_X, KLEEVER_LEFT
	obj_end

Dkc2_KleeverHand::
	ld e, 32
	call Kleever_DrawIfSeen
	jp NextObject

; ---------------------------------------------------------------------------
; Steps

Kleever_NextStep:
	field KL_STEP
	ld a, [hli]
	ld d, [hl]
	add a, KLEEVER_STEP_SIZE
	ld e, a
	jr nc, Kleever_EnterStep
	inc d
Kleever_EnterStep: ; de
	field KL_STEP
	ld a, e
	ld [hli], a
	ld [hl], d
	ld a, [de]
	ld l, a
	inc de
	ld a, [de]
	ld d, a
	ld e, l
Kleever_EnterState: ; de
	field KL_STATE
	ld a, e
	ld [hli], a
	ld [hl], d
	set_byte KL_NEW, $01
	ret

; a = the number of the step
Kleever_GetArg:
	field KL_STEP
	ld a, [hli]
	ld h, [hl]
	ld l, a
	inc hl
	inc hl
	ld a, [hl]
	ret

Kleever_SetLoop:
	field KL_STEP
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field KL_LOOP
	ld a, e
	ld [hli], a
	ld [hl], d
	jr Kleever_NextStep

Kleever_Restart:
	field KL_LOOP
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field KL_STEP
	ld a, e
	ld [hli], a
	ld [hl], d
	jr Kleever_NextStep

; GBA: Kleever_StateIdleB. Else once more after the player.
Kleever_IsAtSide:
	call Kleever_GetArg
	or a
	ld de, KLEEVER_LEFT
	jr z, .got_side
	ld de, KLEEVER_RIGHT
.got_side:
	field OBJ_X
	ld a, [hli]
	cp e
	jr nz, Kleever_Restart
	ld a, [hl]
	cp d
	jr nz, Kleever_Restart
	jr Kleever_NextStep

; ---------------------------------------------------------------------------
; Pictures

; KL_TIME += e / 256 pictures: a = the picture it is at
Kleever_AddTime:
	field KL_TIME
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, $00
	ld [hl], a
	ret

Kleever_ClearTime:
	xor a
	field KL_TIME
	ld [hli], a
	ld [hl], a
	ret

; Upright; the hand sways.
Kleever_StandUpright:
	set_byte KL_PICTURE, KLEEVER_UPRIGHT
	ld e, $18 ; $30 on the GBA, which has twice the pictures
	call Kleever_AddTime
	and $03
	field KL_HANDPIC
	ld [hl], a
	ret

; ---------------------------------------------------------------------------
; States with the hand

Kleever_Hover:
	jr z, .go_on
	call Kleever_GetArg
	field D2_TIMER
	ld [hl], a
.go_on:
	call Kleever_StandUpright
	call Dkc2_Timer
	ret nz
	jp Kleever_NextStep

; Out of the lava. The number: 0 low, with the hand, 1 higher.
Kleever_Emerge:
	jr z, .go_on
	set_word OBJ_XVEL, 0
	set_word OBJ_TARGET_XVEL, 0
	set_word OBJ_YVEL, -$0300
	set_word OBJ_TARGET_YVEL, -$0300
	set_word OBJ_YACCEL, $0028
	ld a, OBJGFX_SFX_LAVA
	ld [wSFXQueue + OBJGFX_SFX_LAVA_CH], a
	ld hl, ObjInit_KleeverEmbers
	call Kleever_SpawnEmbers
.go_on:
	call Kleever_StandUpright
	call UpdateVelocity
	call ApplyVelocity
	call Kleever_GetArg
	or a
	ld de, 336 ; from here on slower: ends 29 pixels above
	jr z, .got_height
	ld de, 310
.got_height:
	field OBJ_Y
	ld a, e
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	ret c
	set_word OBJ_TARGET_YVEL, 0
	field OBJ_YVEL
	ld a, [hli]
	or [hl]
	ret nz
	jp Kleever_NextStep

; Goes along with the player for a while, then throws.
Kleever_Follow:
	jr z, .go_on
	call Kleever_GetArg
	field D2_TIMER
	ld [hl], a
	call Kleever_ClearTime
.go_on:
	call Kleever_FacesPlayer
	jr nz, .turn
	call Kleever_GoToPlayer
	field D2_TIMER
	ld a, [hl]
	or a
	jr z, Kleever_Shoot.go_on
	dec [hl]
	jp nz, Kleever_StandUpright
	call Kleever_ClearTime
	set_byte KL_THROW, 1
	ret

.turn:
	set_byte KL_THROW, 0
	ld de, Kleever_Follow
	jp Kleever_StartTurn

; Swings back and throws fire: 16 pictures of 5 frames.
Kleever_Shoot:
	jr z, .go_on
	call Kleever_ClearTime
	set_byte KL_THROW, 1
.go_on:
	ld e, $30
	call Kleever_AddTime
	cp 16
	jr nc, .over
	push af
	add a, a
	ld hl, .pictures
	add a, l
	ld l, a
	adc a, h
	sub l
	ld h, a
	ld a, [hli]
	ld d, [hl]
	field KL_PICTURE
	ld [hl], a
	field KL_HANDPIC
	ld [hl], d
	pop af
	cp 11
	ret c
	field KL_THROW
	ld a, [hl]
	dec a
	ret nz
	ld [hl], 2
	jp Kleever_ThrowFire

.over:
	set_byte KL_THROW, 0
	set_byte KL_PICTURE, KLEEVER_UPRIGHT
	jp Kleever_NextStep

.pictures: ; sword, hand
	db 4, 4, 3, 4, 2, 5, 1, 5, 0, 6, 0, 6, 1, 8, 2, 9
	db 3, 9, 4, 9, 5, 10, 6, 10, 7, 11, 7, 11, 6, 10, 5, 10

; zero flag = he looks to the side where the player is (or both are at one X)
Kleever_FacesPlayer:
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	ld e, a
	inc l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	ld d, a
	or e
	ret z
	ld a, d
	cpl
	rrca
	rrca
	and $20 ; to the right
	ld e, a
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $20
	xor e
	ret

; $180 to the side of the player, no farther than KLEEVER_LEFT and _RIGHT.
Kleever_GoToPlayer:
	field OBJ_X
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld a, [wPlayer + OBJ_X]
	sub e
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, d
	ld de, $0180
	jr nc, .got_speed
	ld de, -$0180
.got_speed:
	call Dkc2_SetXVel
	set_word OBJ_YVEL, 0
	call ApplyVelocity
	field OBJ_X
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, -KLEEVER_LEFT
	add hl, de
	ld de, KLEEVER_LEFT
	jr nc, .set
	ld de, -(KLEEVER_RIGHT - KLEEVER_LEFT)
	add hl, de
	ret nc
	ld de, KLEEVER_RIGHT
.set:
	field OBJ_X
	ld [hl], e
	inc l
	ld [hl], d
	ret

; Turns round where he is, then state de from its start.
Kleever_StartTurn:
	field KL_AFTER
	ld a, e
	ld [hli], a
	ld [hl], d
	ld de, Kleever_Turn
	jp Kleever_EnterState

Kleever_Turn:
	call nz, Kleever_ClearTime
	ld e, $60
	call Kleever_AddTime
	cp 3
	jr nc, .second_half
	add a, 16
	field KL_PICTURE
	ld [hl], a
	ret

.second_half:
	cp 6
	jr nc, .over
	ld e, a
	ld a, 16 + 5
	sub e
	field KL_PICTURE
	ld [hl], a
	; the other way round from the first of these on
	ld a, e
	cp 3
	ret nz
	field KL_TIME
	ld a, [hl]
	cp $60
	ret nc
	field OBJ_OAM_ATTR
	ld a, [hl]
	xor $20
	ld [hl], a
	ret

.over:
	set_byte KL_PICTURE, KLEEVER_UPRIGHT
	field KL_AFTER
	ld a, [hli]
	ld d, [hl]
	ld e, a
	jp Kleever_EnterState

; ---------------------------------------------------------------------------
; Hits

; GBA: Kleever's contact group $5c; message $12 from a cannonball
Dkc2_TouchKleever::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	jr nz, .object
	rst_farcall HurtPlayer
	ret

.object:
	call Kleever_BounceBall
	ret nz
	xor a
	field OBJ_COLLISION
	ld [hl], a
	field KL_THROW
	ld [hl], a
	; on behind the next Restart
	field KL_STEP
	ld a, [hli]
	ld d, [hl]
	ld e, a
.next_step:
	ld a, [de]
	inc de
	cp LOW(Kleever_Restart)
	jr nz, .skip
	ld a, [de]
	cp HIGH(Kleever_Restart)
	jr z, .found
.skip:
	inc de
	inc de
	jr .next_step

.found:
	inc de
	inc de
	jp Kleever_EnterStep

; The number: 1 and 2 let the hooks 0 and 1 come down after 40 frames, 2-4 let
; the hooks 0-2 go.
Kleever_Hit:
	jr z, .go_on
	ld a, OBJGFX_SFX_KROW_HIT
	ld [wSFXQueue + 1], a
	call Kleever_ClearTime
	set_byte D2_TIMER, 154
	call Kleever_GetArg
	sub 2
	cp 3
	call c, Kleever_LetHooksGo
.go_on:
	call Kleever_StandUpright
	field D2_TIMER
	ld a, [hl]
	; 4 pixels at first, 1 in the end
	ld e, 1
	cp 40
	jr c, .got_shake
	inc e
	cp 80
	jr c, .got_shake
	inc e
	cp 120
	jr c, .got_shake
	inc e
.got_shake:
	field KL_SHAKE
	ld [hl], e
	; red for 8 frames of 16
	bit 3, a
	ld e, $02
	call nz, Kleever_SetColours
	call z, Kleever_OwnColours
	field D2_TIMER
	ld a, [hl]
	cp 154 - 40
	jr nz, .no_hooks
	call Kleever_GetArg
	dec a
	cp 2
	call c, Kleever_SpawnHooks
.no_hooks:
	call Kleever_GetArg
	cp 4
	jr z, .last
	field KL_HAND + 1
	ld a, [hl]
	or a
	call z, .rise
	call Dkc2_Timer
	ret nz
	set_byte OBJ_COLLISION, $04
.over:
	set_byte KL_SHAKE, 0
	call Kleever_OwnColours
	jp Kleever_NextStep

.last:
	call Kleever_GoToMiddle
	call Dkc2_Timer
	ret nz
	jr .over

; a quarter of a pixel
.rise:
	ld a, [wFrameCounter]
	and $03
	ret nz
	ld e, -1
	field OBJ_Y
	jp Kleever_AddSigned

Kleever_OwnColours:
	field KL_COLOURS
	ld e, [hl]
; e = palette slot; clears the zero flag
Kleever_SetColours:
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $f8
	or e
	ld [hl], a
	or $01
	ret

; Half a pixel a frame to the middle of what can be seen
Kleever_GoToMiddle:
	ld a, [wFrameCounter]
	rrca
	ret c
	ldh a, [hCameraX]
	add a, 80
	ld e, a
	ldh a, [hCameraX + 1]
	adc a, $00
	ld d, a
	field OBJ_X
	call .step
	ldh a, [hCameraY]
	add a, 80
	ld e, a
	ldh a, [hCameraY + 1]
	adc a, $00
	ld d, a
	field OBJ_Y
; word [hl] one nearer to de
.step:
	ld a, [hli]
	sub e
	ld a, [hld]
	sbc a, d
	ld e, 1
	jr c, .add
	ld e, -1
.add:
	jp Kleever_AddSigned

; Down again, harmless; the hand stays there.
Kleever_Sink:
	jr z, .go_on
	set_byte OBJ_COLLISION, $00
	set_word OBJ_XVEL, 0
	set_word OBJ_YVEL, $0080
.go_on:
	call Kleever_StandUpright
	call ApplyVelocity
	field OBJ_Y
	ld a, LOW(424)
	sub [hl]
	inc l
	ld a, HIGH(424)
	sbc a, [hl]
	ret nc
	set_byte OBJ_COLLISION, $04
	field KL_HAND
	ld a, [hl]
	ld e, a
	xor a
	ld [hli], a
	ld a, [hl]
	ld [hl], $00
	or a
	jr z, .no_hand
	push bc
	ld b, a
	ld c, e
	call DeleteObject
	pop bc
.no_hand:
	jp Kleever_NextStep

; ---------------------------------------------------------------------------
; States of the sword alone

; At the player for 8 frames, again and again until he is near.
Kleever_Chase:
	jr z, .go_on
	call Kleever_AimAtPlayer
	set_byte D2_TIMER, 8
	set_byte KL_PICTURE, KLEEVER_UPRIGHT
.go_on:
	call Kleever_FacesPlayer
	jr z, .no_turn
	ld de, Kleever_Chase
	jp Kleever_StartTurn

.no_turn:
	call ApplyVelocity
	call Dkc2_Timer
	ret nz
	call Kleever_IsNearPlayer
	ld de, Kleever_DrawBack
	jp c, Kleever_EnterState
	set_byte KL_NEW, $01
	ret

; carry = he is at most 100 pixels away and 28 higher or lower.
; view: and can be seen
Kleever_IsNearPlayer:
	ldh a, [hCameraX]
	ld e, a
	ldh a, [hCameraX + 1]
	ld d, a
	field OBJ_X
	ld a, [hli]
	sub e
	ld e, a
	ld a, [hl]
	sbc a, d
	jr nz, .no
	ld a, e
	cp 156
	ret nc
	; they are on one screen: the low byte will do
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	jr nc, .got_x
	cpl
	inc a
.got_x:
	cp 101
	ret nc
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	ld e, a
	inc l
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, [hl]
	ld d, a
	ld hl, 28
	add hl, de
	ld a, h
	or a
	jr nz, .no
	ld a, l
	cp 57
	ret

.no:
	or a
	ret

; Speed $180 towards the player. GBA: Kleever_AimAtPoint gives the longer axis
; the whole speed.
Kleever_AimAtPlayer:
	xor a
; ... towards a pixels above his feet
Kleever_Aim:
	ld e, a
	ld a, [wPlayer + OBJ_Y]
	sub e
	ld e, a
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, $00
	ld d, a
	field OBJ_Y
	call .length
	ldh [hTempY], a
	push de
	ld a, [wPlayer + OBJ_X]
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	ld d, a
	field OBJ_X
	call .length
	ldh [hTempX], a
	pop hl
	; de = way along X, hl along Y: both below 256
.halve:
	ld a, d
	or h
	jr z, .fits
	srl d
	rr e
	srl h
	rr l
	jr .halve

.fits:
	push bc
	ld a, e
	cp l
	jr c, .y_longer
	ld d, e
	ld e, l
	call .shorter
	ld de, $0180
	jr .got_speeds

.y_longer:
	ld d, l
	call .shorter
	ld d, h
	ld e, l
	ld hl, $0180
.got_speeds:
	; de = X, hl = Y
	pop bc
	push hl
	ldh a, [hTempX]
	call .sign
	call Dkc2_SetXVel
	pop de
	ldh a, [hTempY]
	call .sign
	field OBJ_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_TARGET_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

; hl = $180 * e / d
.shorter:
	call Dkc2_GetRatio
	ld de, $0180
	jp Dkc2_Multiply

; de = length of de - [hl], a bit 7 = its sign
.length:
	ld a, e
	sub [hl]
	ld e, a
	inc l
	ld a, d
	sbc a, [hl]
	ld d, a
; de = -de if a bit 7
.sign:
	bit 7, a
	ret z
Kleever_Negate:
	push af
	xor a
	sub e
	ld e, a
	ld a, $00
	sbc a, d
	ld d, a
	pop af
	ret

; Away from the player, the sword back...
Kleever_DrawBack:
	jr z, .go_on
	call Kleever_ClearTime
	ld de, $0180
	call Kleever_SetForward
	field OBJ_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	call Kleever_SlowDown
	set_byte OBJ_XACCEL, 8
.go_on:
	call UpdateVelocity
	call ApplyVelocity
	ld e, $30
	call Kleever_AddTime
	ld e, a
	ld a, 4
	sub e
	jr nc, .got_picture
	xor a
.got_picture:
	field KL_PICTURE
	ld [hl], a
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	ret nz
	ld de, Kleever_Pause
	jp Kleever_EnterState

Kleever_Pause:
	jr z, .go_on
	set_byte D2_TIMER, 15
.go_on:
	call Dkc2_Timer
	ret nz
	ld de, Kleever_Slash
	jp Kleever_EnterState

; ...and forward with a stroke.
Kleever_Slash:
	jr z, .go_on
	call Kleever_ClearTime
	field OBJ_XVEL
	ld [hli], a
	ld [hl], a
	ld de, -$0400
	call Kleever_SetForward
	field OBJ_TARGET_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	set_word OBJ_XACCEL, $0030
	ld a, OBJGFX_SFX_SLASH
	ld [wSFXQueue + OBJGFX_SFX_SLASH_CH], a
.go_on:
	call UpdateVelocity
	call ApplyVelocity
	ld e, $80
	call Kleever_AddTime
	inc a
	cp 16
	jr nc, .slow
	field KL_PICTURE
	ld [hl], a
	ret

.slow:
	set_byte KL_PICTURE, 15
	call Kleever_SlowDown
	set_byte OBJ_XACCEL, $20
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	ret nz
	ld de, Kleever_SlashEnds
	jp Kleever_EnterState

; Upright again
Kleever_SlashEnds:
	call nz, Kleever_ClearTime
	ld e, $60
	call Kleever_AddTime
	ld e, a
	ld a, 14
	sub e
	field KL_PICTURE
	ld [hl], a
	cp KLEEVER_UPRIGHT
	ret nz
	jp Kleever_NextStep

; de is a speed for one who looks to the left: turned round for the right
Kleever_SetForward:
	field OBJ_OAM_ATTR
	bit 5, [hl]
	ret z
	jp Kleever_Negate

; To a stop along X, no more up and down
Kleever_SlowDown:
	xor a
	field OBJ_TARGET_XVEL
	ld [hli], a
	ld [hl], a
	field OBJ_XACCEL + 1
	ld [hl], a
	field OBJ_YVEL
	ld [hli], a
	ld [hl], a
	field OBJ_TARGET_YVEL
	ld [hli], a
	ld [hl], a
	ret

; Behind the player with one stroke after the other. A turn starts the time
; anew.
Kleever_Whirl:
	jr z, .go_on
	call Kleever_ClearTime
	call Kleever_GetArg
	field D2_TIMER
	ld [hl], a
	ld de, 0
	call Dkc2_SetXVel
	set_word OBJ_YVEL, 0
.go_on:
	field D2_TIMER
	ld a, [hl]
	and $07
	call nz, Kleever_AimAtPlayer
	call ApplyVelocity
	; $180
	field KL_TIME + 1
	inc [hl]
	ld e, $80
	call Kleever_AddTime
	cp .pictures_end - .pictures
	jr c, .got_time
	call Kleever_FacesPlayer
	ld de, Kleever_Whirl
	jp nz, Kleever_StartTurn
	call Kleever_ClearTime
.got_time:
	ld e, a
	add a, LOW(.pictures)
	ld l, a
	adc a, HIGH(.pictures)
	sub l
	ld h, a
	ld a, [hl]
	field KL_PICTURE
	ld [hl], a
	ld a, e
	and $fe
	cp 16
	jr nz, .timer
	ld a, OBJGFX_SFX_SLASH
	ld [wSFXQueue + OBJGFX_SFX_SLASH_CH], a
.timer:
	call Dkc2_Timer
	ret nz
	ld a, e
	or a
	ret nz
	jp Kleever_NextStep

.pictures:
	db 4, 4, 3, 3, 2, 2, 1, 1, 0, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15
	db 14, 14, 13, 13, 12, 12, 11, 11, 10, 10, 9, 9, 8, 8, 7, 7, 6, 6, 5, 5
.pictures_end:

; ---------------------------------------------------------------------------
; His end: the blade is in pieces, the handle flies about and into the lava.

Kleever_BreakApart:
	jr z, .go_on
	ld a, $01
	ld [wKleeverOver], a
	set_byte KL_PICTURE, $ff
	set_byte OBJ_FLAGS, $11
	ld de, OBJGFX_KLEEVER_HILT
	call Dkc2_SetAnim
	set_byte KL_OFFX, 0
	set_byte KL_OFFY, 0
	call Kleever_ClearTime
	ld a, OBJGFX_SFX_KLEEVER_BREAKS
	ld [wSFXQueue + 3], a
	ld a, 10
.next_shard:
	push af
	call Kleever_SpawnShard
	pop af
	dec a
	jr nz, .next_shard
	ld de, $0100
	call Dkc2_SetXVel
	set_word OBJ_YVEL, -$0180
	set_word OBJ_TARGET_YVEL, -$0180
	set_word OBJ_XACCEL, $0010
	set_word OBJ_YACCEL, $0010
.go_on:
	; KL_TIME = frames
	field KL_TIME
	inc [hl]
	jr nz, .got_time
	inc l
	inc [hl]
	dec l
.got_time:
	ld a, [hli]
	ld d, [hl]
	ld e, a
	srl d
	rr e
	jr c, .fly ; every second frame
	ld hl, .flight
.next_change:
	ld a, [hli]
	or a
	jr z, .fly
	cp e
	jr z, .change
	inc hl
	inc hl
	inc hl
	jr .next_change

.change:
	ld a, [hli]
	ld e, [hl]
	inc hl
	ld d, [hl]
	add a, c
	ld l, a
	ld a, b
	add a, HIGH(wObjects)
	ld h, a
	ld [hl], e
	inc l
	ld [hl], d
.fly:
	call UpdateVelocity
	call ApplyVelocity
	; gone in the lava after 450 frames
	field KL_TIME
	ld a, LOW(450)
	sub [hl]
	inc l
	ld a, HIGH(450)
	sbc a, [hl]
	ret nc
	call Kleever_IsInLava
	ret c
	ld a, OBJGFX_SFX_LAVA
	ld [wSFXQueue + OBJGFX_SFX_LAVA_CH], a
	ld hl, ObjInit_KleeverEmbers_Fast
	call Kleever_SpawnEmbers
	push bc
	call Kleever_SpawnPrize
	pop bc
	jp DeleteObjectForGood ; or he would be back when his place comes into view

; frame / 2, field, the speed it goes to. view: across it is $180, $c0 and $600
; on the GBA
.flight:
	db 30 / 2, OBJ_TARGET_XVEL
	dw -$0100
	db 60 / 2, OBJ_TARGET_YVEL
	dw $0180
	db 90 / 2, OBJ_TARGET_XVEL
	dw $0100
	db 120 / 2, OBJ_TARGET_YVEL
	dw -$0180
	db 140 / 2, OBJ_TARGET_XVEL
	dw -$0100
	db 160 / 2, OBJ_TARGET_YVEL
	dw $0180
	db 220 / 2, OBJ_TARGET_XVEL
	dw $0100
	db 250 / 2, OBJ_TARGET_YVEL
	dw -$0180
	db 330 / 2, OBJ_TARGET_XVEL
	dw -$0080
	db 380 / 2, OBJ_TARGET_YVEL
	dw $0300
	db 400 / 2, OBJ_TARGET_XVEL
	dw $0200
	db 430 / 2, OBJ_TARGET_XVEL
	dw 0
	db 0

; carry = bc is not in the lava
Kleever_IsInLava:
	field OBJ_Y
	ld a, [hli]
	sub LOW(KLEEVER_LAVA)
	ld a, [hl]
	sbc a, HIGH(KLEEVER_LAVA)
	ret

; Piece a (1-10) of the blade, from a * 6 pixels above him.
Kleever_SpawnShard:
	ld e, a
	ld a, [wObjectFreeCount]
	cp $02
	ret c
	push bc
	push de
	rst_farcall SaveObjectPosition
	call AllocObject
	ld hl, ObjInit_KleeverShard
	call InitObject
	rst_farcall MoveObjectToSavedPosition
	pop de
	push de
	ld a, e
	add a, a
	add a, e
	add a, a
	cpl
	inc a
	ld e, a
	field OBJ_Y
	call Kleever_AddSigned
	pop de
	ld a, e
	and $03
	ld hl, .shapes
	call Kleever_GetPicture
	call Dkc2_SetAnim
	; view: -$100 to $ff along X ($180 on the GBA), up to $300 upwards
	call Random
	ld e, a
	call Random
	and $01
	dec a
	ld d, a
	call Dkc2_SetXVel
	call Random
	ld e, a
	call Random
	and $01
	add a, HIGH(-$0300)
	ld d, a
	field OBJ_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	pop bc
	ret

.shapes:
	kleever_shards

ObjInit_KleeverShard:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KleeverShard
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_PALETTE, OBJGFX_KLEEVER_PAL
	obj_word OBJ_YACCEL, $0010
	obj_word OBJ_TARGET_YVEL, $0400
	obj_end

; Falls until it is in the lava. The ball that has hit him, too.
Dkc2_KleeverShard::
	call UpdateVelocity
	call ApplyVelocity
	call AnimateObject
Kleever_GoneInLava:
	call Kleever_IsInLava
	call nc, DeleteObject
	jp NextObject

; The Kremkoin, on the side where the player is.
Kleever_SpawnPrize:
	call Dkc2_NewBossPrize
	ret c
	set_state Dkc2_KleeverPrize
	ld a, [wPlayer + OBJ_X]
	sub LOW(KLEEVER_MIDDLE)
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, HIGH(KLEEVER_MIDDLE)
	ld de, 100
	jr c, .got_x
	ld de, 625
.got_x:
	field OBJ_X
	ld [hl], e
	inc l
	ld [hl], d
	field OBJ_Y
	ldh a, [hCameraY]
	ld [hli], a
	ldh a, [hCameraY + 1]
	ld [hl], a
	ret

Dkc2_KleeverPrize::
	field OBJ_Y
	ld a, [hli]
	sub LOW(KLEEVER_GROUND - 14)
	ld a, [hld]
	sbc a, HIGH(KLEEVER_GROUND - 14)
	jr nc, .draw
	inc [hl]
	jr nz, .draw
	inc l
	inc [hl]
.draw:
	call AnimateObject
	jp NextObject

; ---------------------------------------------------------------------------
; Fire

Kleever_ThrowFire:
	ld a, OBJGFX_SFX_FIRE
	ld [wSFXQueue + OBJGFX_SFX_FIRE_CH], a
	ld a, [wObjectFreeCount]
	cp $02
	ret c
	field OBJ_OAM_ATTR
	ld a, [hl]
	push bc
	push af
	rst_farcall SaveObjectPosition
	call AllocObject
	ld hl, ObjInit_KleeverFire
	call InitObject
	rst_farcall MoveObjectToSavedPosition
	pop af
	bit 5, a
	ld e, -16
	field OBJ_X
	call z, Kleever_AddSigned
	ld e, -36
	field OBJ_Y
	call Kleever_AddSigned
	ld a, 12
	call Kleever_Aim
	pop bc
	ret

ObjInit_KleeverFire:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KleeverFire
	obj_touch Dkc2_TouchKleeverFire
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $00
	obj_byte OBJ_HITBOX, OBJGFX_KLEEVERFIRE_BOX
	obj_byte OBJ_PALETTE, OBJGFX_KLEEVERFIRE_PAL
	obj_word OBJ_ANIM, OBJGFX_KLEEVERFIRE_FLY
	obj_end

; Straight on, into the ground, the lava or the end of the room.
Dkc2_KleeverFire::
	call ApplyVelocity
	ld a, [wKleeverOver]
	or a
	jr nz, .burst
	field OBJ_X
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, -8
	add hl, de
	jr nc, .burst
	ld de, -(752 - 8)
	add hl, de
	jr c, .burst
	field OBJ_Y + 1
	bit 7, [hl]
	jr nz, .delete
	call Kleever_IsInLava
	jr nc, .delete
	; the ground
	field OBJ_Y
	ld a, [hli]
	sub LOW(KLEEVER_GROUND - 4)
	ld a, [hl]
	sbc a, HIGH(KLEEVER_GROUND - 4)
	jr c, .draw
	field OBJ_X
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, -KLEEVER_SHORE_LEFT
	add hl, de
	jr nc, .burst
	ld de, -(KLEEVER_SHORE_RIGHT - KLEEVER_SHORE_LEFT)
	add hl, de
	jr nc, .draw
.burst:
	call Kleever_BurstFire
.draw:
	call AnimateObject
	jp NextObject

.delete:
	call DeleteObject
	jp NextObject

Dkc2_TouchKleeverFire::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	rst_farcall HurtPlayer
Kleever_BurstFire:
	set_byte OBJ_COLLISION, $00
	set_byte D2_TIMER, 8 * 4 - 1
	ld de, OBJGFX_KLEEVERFIRE_BURST
	call Dkc2_SetAnim
	set_state Dkc2_KleeverFireBursts
	ret

Dkc2_KleeverFireBursts::
	call Dkc2_Timer
	jr nz, Dkc2_KleeverFire.draw
	jr Dkc2_KleeverFire.delete

; ---------------------------------------------------------------------------
; Cannonballs

; One falls from the top of the room unless there is one.
Kleever_BallLeft:
	call Random
	and $1f
	add a, 88 ; 80-128 on the GBA
	ld e, a
	ld d, $00
	jr Kleever_Ball

Kleever_BallRight:
	call Random
	and $3f
	add a, LOW(576) ; 570-645
	ld e, a
	ld d, HIGH(576)
Kleever_Ball:
	push bc
	push de
	call Kleever_FindBall
	jr z, .there_is_one
	call AllocObject
	jr c, .there_is_one
	ld hl, ObjInit_KleeverBall
	call InitObject
	pop de
	field OBJ_X
	ld [hl], e
	inc l
	ld [hl], d
	jr .done

.there_is_one:
	pop de
.done:
	pop bc
	jp Kleever_NextStep

; zero flag = there is a cannonball, in slot bc
Kleever_FindBall:
	ld bc, OBJ_SIZE * 2
.next_slot:
	field OBJ_FLAGS
	bit 0, [hl]
	jr z, .no
	field D2_THROW
	ld a, [hli]
	cp THROW_CANNONBALL
	jr nz, .no
	ld a, [hli] ; D2_TOUCH
	cp LOW(Dkc2_TouchPickUp)
	jr nz, .no
	ld a, [hli]
	cp HIGH(Dkc2_TouchPickUp)
	jr nz, .no
	ld a, [hl]
	cp BANK(Dkc2_TouchPickUp)
	ret z
.no:
	ld hl, OBJ_SIZE
	add hl, bc
	ld b, h
	ld c, l
	ld a, b
	cp HIGH(OBJ_SIZE * 32)
	jr nz, .next_slot
	or a
	ret ; not zero

ObjInit_KleeverBall:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KleeverBall
	obj_touch Dkc2_TouchPickUp
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_HITBOX, HITBOX_DKC2_CRATE
	obj_word OBJ_YACCEL, $0028 SCALED
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_byte D2_THROW, THROW_CANNONBALL
	obj_word OBJ_ANIM, OBJGFX_CANNONBALL_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_CANNONBALL_PAL
	obj_end

; Unlike others it does not go when it is off the screen: it waits on the other
; side.
Dkc2_KleeverBall::
	call Dkc2_MoveOnTerrain
	ld e, 16
	call Kleever_DrawIfSeen
	jp Kleever_GoneInLava

; The object at hContactObject has hit him. zero flag = it is a cannonball: it
; flies off, also out of the player's hands.
Kleever_BounceBall:
	push bc
	ld hl, hContactObject
	ld a, [hli]
	ld b, [hl]
	ld c, a
	field D2_THROW
	ld a, [hl]
	cp THROW_CANNONBALL
	jr nz, .done
	field OBJ_KIND
	ld a, [hl]
	cp KIND_THROWABLE
	jr nz, .done
	call Dkc2_LeaveHands
	ld hl, ObjInit_KleeverBall_Off
	call ApplyObjInit
	; to the side it came from
	pop de
	push de
	ld hl, wObjects + OBJ_X
	add hl, de
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_X
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	ld de, $0100
	jr nc, .got_side
	ld de, -$0100
.got_side:
	call Dkc2_SetXVel
	xor a
.done:
	pop bc
	ret

ObjInit_KleeverBall_Off:
	obj_handler Dkc2_KleeverShard
	obj_byte OBJ_COLLISION, $00
	obj_byte OBJ_KIND, $00
	obj_byte D2_THROW, $00
	obj_word OBJ_YVEL, -$0200
	obj_word OBJ_TARGET_YVEL, $0400
	obj_word OBJ_YACCEL, $0028
	obj_end

; ---------------------------------------------------------------------------
; Hooks over the lava, in three layouts

Kleever_Hooks:
	call Kleever_GetArg
	call Kleever_SpawnHooks
	jp Kleever_NextStep

Kleever_DropHooks:
	call Kleever_GetArg
	call Kleever_LetHooksGo
	jp Kleever_NextStep

; Those of layout a go as soon as the player stands on the other side.
Kleever_HooksMayGo:
	call Kleever_GetArg
	field KL_LAYOUT
	ld [hl], a
	jp Kleever_NextStep

Kleever_CheckHooks:
	field KL_LAYOUT
	ld a, [hl]
	cp $ff
	ret z
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ret nc
	ld a, [wPlayer + OBJ_X]
	sub LOW(KLEEVER_MIDDLE)
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, HIGH(KLEEVER_MIDDLE)
	sbc a, a
	inc a
	; a = 0 on the left, 1 on the right; layout 0 leads there, 1 back
	cp [hl]
	ret z
	ld a, [hl]
	ld [hl], $ff
; Layout a goes.
Kleever_LetHooksGo:
	call Kleever_HookBit
	ld hl, wKleeverHooks
	or [hl]
	ld [hl], a
	ret

; a = 1 << a, for 0-2
Kleever_HookBit:
	add a, a
	ret nz
	inc a
	ret

Kleever_SpawnHooks:
	push bc
	push af
	call Kleever_HookBit
	ldh [hTempX], a
	; these stay
	cpl
	ld hl, wKleeverHooks
	and [hl]
	ld [hl], a
	pop af
	ld hl, .layouts
	call Kleever_GetPicture
.next_hook:
	ld a, [de]
	inc de
	ld l, a
	ld a, [de]
	inc de
	ld h, a
	or l
	jr z, .done
	ld a, [de]
	inc de
	push de
	push af
	push hl
	call AllocObject
	jr c, .full
	ldh a, [hTempX]
	push af
	ld hl, ObjInit_KleeverHook
	call InitObject
	pop af
	ldh [hTempX], a
	field HOOK_LAYOUT
	ld [hl], a
	pop de
	field OBJ_X
	ld a, e
	ld [hli], a
	ld [hl], d
	pop af
	field HOOK_TO_Y
	ld [hl], a
	; from 160 pixels above
	sub 160
	jr nc, .got_y
	xor a
.got_y:
	field OBJ_Y
	ld [hli], a
	ld [hl], $00
	pop de
	jr .next_hook

.full:
	pop hl
	pop af
	pop de
.done:
	pop bc
	ret

.layouts:
	dw .layout_0, .layout_1, .layout_2
; X (word), Y; placements of class 207 in room 12 by their parameter
INCLUDE "build/gen/objects/kleever_hooks.inc"

ObjInit_KleeverHook:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KleeverHookFalls
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_KIND, KIND_BOSSHOOK
	obj_word OBJ_FRAME, OBJGFX_HOOK_FRAME
	obj_byte OBJ_PALETTE, OBJGFX_HOOK_PAL
	obj_word OBJ_YVEL, $0400
	obj_word OBJ_TARGET_YVEL, $0400
	obj_word OBJ_YACCEL, $0020
	obj_word ROPE_TOP, 27 SCALED - 3 ; as Init_Hook
	obj_word ROPE_BOTTOM, 27 SCALED + 3
	obj_end

; Comes down and bounces at its place.
Dkc2_KleeverHookFalls::
	call UpdateVelocity
	call ApplyVelocity
	field HOOK_TO_Y
	ld a, [hl]
	ld e, a
	field OBJ_Y
	sub [hl]
	jr z, .there
	jp nc, NextObject
.there:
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
	call Kleever_Negate
	ld a, d
	ld [hld], a
	ld [hl], e
	ld a, OBJGFX_SFX_HOOK
	ld [wSFXQueue + 1], a
	jp NextObject

.rest:
	set_state Dkc2_KleeverHook
	jp NextObject

; Hangs there. The player holds on to it as to DKC1's Rope, whose own routine
; would remove it when it is off the screen.
Dkc2_KleeverHook::
	; there are up to 15 of them: each looks every fourth frame whether it is seen
	ld a, c
	rlca
	rlca
	ld hl, wFrameCounter
	add a, [hl]
	and $03
	ld e, 32
	call z, Kleever_DrawIfSeen
	field HOOK_LAYOUT
	ld a, [wKleeverHooks]
	and [hl]
	jr nz, .goes
	ld a, [wPlayer + OBJ_COLLISION]
	and $01
	jp z, NextObject
	ld a, [wPlayer + PLAYER_ANIMAL]
	ld hl, wPlayer + PLAYER_HOLD_KIND
	or [hl]
	jp nz, NextObject
	; less than 8 pixels to the side
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	ld e, a
	inc l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	ld d, a
	ld hl, 7
	add hl, de
	ld a, h
	or a
	jp nz, NextObject
	ld a, l
	cp 15
	jp nc, NextObject
	; feet at most ROPE_BOTTOM under it
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	ld e, a
	inc l
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, [hl]
	jp nz, NextObject
	field ROPE_BOTTOM
	ld a, [hl]
	cp e
	jp c, NextObject
	set_state Rope_Held
	rst_farcall Player_GrabRope
	jp NextObject

.goes:
	set_word OBJ_YVEL, 0
	set_state Dkc2_KleeverHookGoes
	jp NextObject

Dkc2_KleeverHookGoes::
	call UpdateVelocity
	call ApplyVelocity
	jp Kleever_GoneInLava
