; Donkey Kong Country 2: Krow, the boss of Krow's Nest, and his eggs.
;
; He fetches an egg out of the nest and drops it; it rolls and lies still, and
; he sweeps over the deck. An egg thrown at him (or held against him) counts.
; After two hits he flies into the mast, circles, and the nest loses eggs. The
; fourth hit defeats him.
; GBA: Krow_State*, KrowEgg_State*, KrowGhost_StateRise, gKrowPattern. Places
; and speeds are the GBA's but for what is marked "view": the GBC shows 160 x 144
; pixels, and nothing above the nest while the player is on the deck.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"

DEF KROW_DECK      EQU 202 ; Y of the deck, all of it
DEF KROW_MIDDLE    EQU 168
DEF KROW_NEST_X    EQU 156
DEF KROW_NEST_Y    EQU 54  ; above the nest
DEF KROW_NEST_LOW  EQU 69  ; the dive for the egg stops from here on
DEF KROW_RIGHT     EQU 324 ; eggs turn round here and at 12
DEF KROW_HITS_MAX  EQU 4
DEF KROW_FLAG_COIN EQU 8   ; level flag of the prize
; view: where he drops the egg, from the camera (32, 208 and 40 on the GBA)
DEF KROW_DROP_LEFT  EQU 24
DEF KROW_DROP_RIGHT EQU 136
DEF KROW_DROP_Y     EQU 40

; Fields of Krow. $06-$0a are for the terrain, which he does not touch.
DEF KROW_EGG       EQU $06 ; (word) the egg in his claws, 0 none
DEF KROW_EGG_TIME  EQU $08 ; frames until the nest loses an egg
DEF KROW_EGGS      EQU $09 ; eggs to use it has lost
DEF KROW_BAD_EGGS  EQU $0a ; eggs still to come before one to use
DEF KROW_TO_X      EQU $2e ; (word) end of the line he flies along
DEF KROW_TO_Y      EQU $30
DEF KROW_RATIO     EQU $31 ; shorter / longer axis of the line, * 256
                           ; $32: D2_TIMER
DEF KROW_DIR       EQU $33 ; bit 0 to the left, 1 up, 2 the Y axis is the longer
DEF KROW_SPEED     EQU $34 ; (word) along the longer axis
DEF KROW_MAX_SPEED EQU $36 ; / 16
DEF KROW_ACCEL     EQU $37
DEF KROW_PATH      EQU $38 ; (word) next point
DEF KROW_HITS      EQU $3a
DEF KROW_SIDE      EQU $3b ; changes with every egg and every flight to the mast

; Fields of the eggs
DEF EGG_LEFT       EQU $34 ; 1 = rolls to the left

SECTION "DKC2 Krow", ROMX, BANK[$8c]

; The paths: dw x / db y each. $ffff ends one, $fffe and an address go on there.
INCLUDE "build/gen/objects/krow_paths.inc"

MACRO krow_line ; x, y, highest speed, acceleration
	ld de, \1
	ld a, \2
	call Krow_SetLine
	krow_speed \3, \4
ENDM
MACRO krow_speed ; highest speed, acceleration; from standing
	xor a
	field KROW_SPEED
	ld [hli], a
	ld [hli], a
	ld [hl], (\1) >> 4
	inc l
	ld [hl], \2
ENDM

; ---------------------------------------------------------------------------
; Flying

; From here to x = de, y = a. He turns to that side.
Krow_SetLine:
	push af
	field KROW_TO_X
	ld [hl], e
	inc l
	ld [hl], d
	inc l
	pop af
	ld [hl], a
	ldh [hTempY], a
	xor a
	ldh [hTempX], a ; KROW_DIR
	field OBJ_X
	ld a, e
	sub [hl]
	ld e, a
	inc l
	ld a, d
	sbc a, [hl]
	ld d, a
	bit 7, d
	jr z, .right
	ld a, $01
	ldh [hTempX], a
	xor a
	sub e
	ld e, a
	ld a, $00
	sbc a, d
	ld d, a
.right:
	; de = length in X
	ld a, d
	or a
	jr nz, .turn
	ld a, e
	cp 16
	jr c, .y ; straight up or down: looks where he did
.turn:
	ldh a, [hTempX]
	swap a
	add a, a
	ld l, a
	push hl
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $df
	pop hl
	or l
	field OBJ_OAM_ATTR
	ld [hl], a
.y:
	field OBJ_Y
	ldh a, [hTempY]
	sub [hl]
	jr nc, .down
	cpl
	inc a
	ld hl, hTempX
	set 1, [hl]
.down:
	; a = length in Y
	inc d
	dec d
	jr nz, .halve
	cp e
	jr c, .x_longer
	ld d, a
	ld hl, hTempX
	set 2, [hl]
	jr .ratio

.halve:
	srl a
	srl d
	rr e
.x_longer:
	ld d, e
	ld e, a
.ratio:
	push bc
	call Dkc2_GetRatio
	ld a, c
	pop bc
	field KROW_RATIO
	ld [hli], a
	inc l
	ldh a, [hTempX]
	ld [hl], a ; KROW_DIR
	ret

; A frame along the line. carry = he is there.
Krow_Fly:
	field KROW_ACCEL
	ld a, [hld]
	ld d, a
	ld a, [hld] ; KROW_MAX_SPEED
	swap a
	ld e, a
	and $0f
	ldh [hTempY + 1], a
	ld a, e
	and $f0
	ldh [hTempY], a
	ld a, [hld] ; KROW_SPEED
	ld e, [hl]
	ld h, a
	ld l, e
	ld e, d
	ld d, $00
	add hl, de
	ld d, h
	ld e, l
	ldh a, [hTempY]
	sub e
	ldh a, [hTempY + 1]
	sbc a, d
	jr nc, .got_speed
	ldh a, [hTempY]
	ld e, a
	ldh a, [hTempY + 1]
	ld d, a
.got_speed:
	field KROW_SPEED
	ld a, e
	ld [hli], a
	ld [hl], d
	field KROW_RATIO
	push bc
	ld c, [hl]
	push de
	call Dkc2_Multiply ; hl = speed along the shorter axis
	pop de
	pop bc
	push hl
	field KROW_DIR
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
	push af
	rrca
	jr nc, .x_done
	push af
	xor a
	sub e
	ld e, a
	ld a, $00
	sbc a, d
	ld d, a
	pop af
.x_done:
	rrca
	jr nc, .y_done
	xor a
	sub l
	ld l, a
	ld a, $00
	sbc a, h
	ld h, a
.y_done:
	push hl
	field OBJ_XVEL
	ld [hl], e
	inc l
	ld [hl], d
	pop de
	field OBJ_YVEL
	ld [hl], e
	inc l
	ld [hl], d
	call ApplyVelocity
	pop de ; d = KROW_DIR
	bit 2, d
	jr nz, .check_y
	field KROW_TO_X
	push de
	ld e, l
	ld d, h
	field OBJ_X
	ld a, [de]
	sub [hl]
	inc e
	inc l
	push af
	ld a, [de]
	sbc a, [hl]
	ld h, a
	pop af
	or h
	ld a, h
	pop de
	jr z, .there
	rrc d
	jr .compare

.check_y:
	field KROW_TO_Y
	ld a, [hl]
	field OBJ_Y
	sub [hl]
	jr z, .there
	sbc a, a
	rrc d
	rrc d
.compare:
	; a bit 7 = the end is to the left or above, d bit 7 = he flies that way
	xor d
	rlca
	ret nc ; still before him
.there:
	; exactly there
	field KROW_TO_X
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	ld a, [hl]
	push af
	field OBJ_X
	ld [hl], e
	inc l
	ld [hl], d
	pop af
	field OBJ_Y
	ld [hli], a
	ld [hl], $00
	scf
	ret

; Path a from its first point on: the caller sets the speed.
Krow_StartPath:
	add a, a
	add a, LOW(Krow_Paths)
	ld l, a
	adc a, HIGH(Krow_Paths)
	sub l
	ld h, a
	ld a, [hli]
	ld e, a
	ld d, [hl]
	jr Krow_NextPoint.read

; Goes on along his path. carry = that was its end.
Krow_FollowPath:
	call Krow_Fly
	ret nc
Krow_NextPoint:
	field KROW_PATH
	ld a, [hli]
	ld d, [hl]
	ld e, a
.read:
	; de = the point
	ld a, [de]
	ld l, a
	inc de
	ld a, [de]
	ld h, a
	inc de
	inc a
	jr nz, .point
	ld a, l
	inc a
	scf
	ret z ; $ffff
	; $fffe: loop
	ld a, [de]
	ld l, a
	inc de
	ld a, [de]
	ld d, a
	ld e, l
	jr .read

.point:
	ld a, [de]
	inc de
	push hl
	push af
	field KROW_PATH
	ld [hl], e
	inc l
	ld [hl], d
	pop af
	pop de
	call Krow_SetLine
	or a
	ret

; carry = he is left of the middle of the room
Krow_IsLeft:
	field OBJ_X
	ld a, [hli]
	sub KROW_MIDDLE
	ld a, [hl]
	sbc a, $00
	ret

; ---------------------------------------------------------------------------
; His states

Dkc2_Krow::
	; the eggs of the last fight are gone
	xor a
	ld [wKrowEggs], a
	ld [wKrowBeaten], a
	; view: comes from above and waits nearer to the entrance than on the GBA,
	; where it is the middle of the room
	set_word OBJ_X, 220
	set_word OBJ_Y, 41
	krow_line 124, 126, $0180, $10
	set_state Dkc2_KrowEnter
	jp NextObject

Dkc2_KrowEnter::
	call Krow_LoadHead
	call Krow_Fly
	jr nc, Krow_Draw
	set_byte D2_TIMER, 60
	set_state Dkc2_KrowWait
Krow_Draw:
	call AnimateObject
	jp NextObject

; The palette of his face, beside the grey one that his eggs have too: it stays for the room once it is loaded.
Krow_LoadHead:
	ld a, [wSecondPalette]
	or a
	ret nz
	ld a, PAL_DKC2_KROWHEAD
	call AllocObjPalette
	ld [wSecondPalette], a
	or a
	ret nz
	ld a, PAL_DKC2_KROWHEAD ; no slot is free: try again in the next frame
	jp FreeObjPalette

Dkc2_KrowWait::
	call Dkc2_Timer
	jr nz, Krow_Draw
	call Krow_StartAttack
	jr Krow_Draw

; What he does with the hits he has.
Krow_StartAttack:
	field KROW_HITS
	ld a, [hl]
	cp 2
	jp nc, Krow_StartFlightToMast
	krow_line KROW_NEST_X, KROW_NEST_Y, $0180, $10
	set_state Dkc2_KrowToNest
	ret

Dkc2_KrowToNest::
	call Krow_Fly
	jp nc, Krow_Draw
	set_word OBJ_XVEL, 0
	set_word OBJ_TARGET_XVEL, 0
	set_word OBJ_YVEL, 0
	set_word OBJ_TARGET_YVEL, $0180
	set_word OBJ_YACCEL, $0010
	set_state Dkc2_KrowDive
	jp Krow_Draw

; Into the nest for an egg...
Dkc2_KrowDive::
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_Y
	ld a, [hl]
	cp KROW_NEST_LOW + 1
	jp c, Krow_Draw
	set_word OBJ_TARGET_YVEL, 0
	field OBJ_YVEL
	ld a, [hli]
	or [hl]
	jp nz, Krow_Draw
	call Krow_TakeEgg
	set_word OBJ_TARGET_YVEL, -$0180
	set_state Dkc2_KrowRise
	jp Krow_Draw

; ...and up again with it, then to the left or right side of what can be seen.
Dkc2_KrowRise::
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_Y
	ld a, [hl]
	cp KROW_NEST_Y + 1
	jr nc, .carry
	set_word OBJ_TARGET_YVEL, 0
	field OBJ_YVEL
	ld a, [hli]
	or [hl]
	jr nz, .carry
	call Krow_ChangeSide
	ld de, KROW_DROP_RIGHT
	jr nz, .got_side
	ld de, KROW_DROP_LEFT
.got_side:
	ldh a, [hCameraX]
	ld l, a
	ldh a, [hCameraX + 1]
	ld h, a
	add hl, de
	ld d, h
	ld e, l
	ldh a, [hCameraY]
	add a, KROW_DROP_Y
	call Krow_SetLine
	krow_speed $0180, $10
	set_state Dkc2_KrowCarry
.carry:
	call Krow_CarryEgg
	jp Krow_Draw

; zero flag = the first of two times
Krow_ChangeSide:
	field KROW_SIDE
	ld a, [hl]
	xor $01
	ld [hl], a
	dec a
	ret

Dkc2_KrowCarry::
	call Krow_Fly
	jr nc, .carry
	; looks to the middle, which is where the egg will roll
	call Krow_IsLeft
	ld e, $00
	jr c, .got_side
	ld e, $20
.got_side:
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $df
	or e
	ld [hl], a
	set_byte D2_TIMER, 12
	set_state Dkc2_KrowDrop
.carry:
	call Krow_CarryEgg
	jp Krow_Draw

Dkc2_KrowDrop::
	call Krow_CarryEgg
	call Dkc2_Timer
	jp nz, Krow_Draw
	; the egg falls
	field OBJ_OAM_ATTR
	ld a, [hl]
	swap a
	rrca
	and $01
	push bc
	push af
	call Krow_GetEgg
	pop de
	jr z, .no_egg
	field EGG_LEFT
	ld [hl], d
	ld hl, ObjInit_KrowEgg_Fall
	call ApplyObjInit
	ld hl, wKrowEggs
	inc [hl]
.no_egg:
	pop bc
	set_word KROW_EGG, 0
	set_state Dkc2_KrowWatchEgg
	jp Krow_Draw

; Waits until the egg lies still, then sweeps along the deck.
Dkc2_KrowWatchEgg::
	ld a, [wKrowEggs]
	or a
	jp nz, Krow_Draw
	call Krow_IsLeft
	sbc a, a
	and $01 ; path 1 from the left, 0 from the right
	call Krow_StartSweep
	jp Krow_Draw

Krow_StartSweep:
	call Krow_StartPath
	krow_speed $0200, 8
	set_state Dkc2_KrowSweep
	ret

Dkc2_KrowSweep::
	call Krow_FollowPath
	call c, Krow_StartAttack
	jp Krow_Draw

; After two hits: over to one side and back into the mast.
Krow_StartFlightToMast:
	call Krow_ChangeSide
	ld a, 2
	jr z, .got_path
	inc a
.got_path:
	call Krow_StartPath
	krow_speed $0200, 2
	set_state Dkc2_KrowToMast
	ret

Dkc2_KrowToMast::
	call Krow_FollowPath
	jp nc, Krow_Draw
	; bumps his head: thrown back, twigs and eggs come out of the nest
	field OBJ_OAM_ATTR
	bit 5, [hl]
	ld de, -$0200
	jr z, .got_speed
	ld de, $0200
.got_speed:
	call Dkc2_SetXVel
	set_word OBJ_TARGET_XVEL, 0
	set_word OBJ_XACCEL, 8
	set_word OBJ_YVEL, 0
	set_word OBJ_TARGET_YVEL, 0
	xor a
	field KROW_EGG_TIME
	ld [hli], a
	ld [hli], a ; KROW_EGGS
	call Random
	and $03
	ld [hl], a ; KROW_BAD_EGGS
	ld a, OBJGFX_SFX_THUD
	ld [wSFXQueue + 3], a
	call Krow_DropTwigs
	set_state Dkc2_KrowBumped
	jp Krow_Draw

Dkc2_KrowBumped::
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	jr nz, .eggs
	; round and round, on the side he is on first
	field OBJ_OAM_ATTR
	ld a, 4
	bit 5, [hl]
	jr nz, .got_path
	inc a
.got_path:
	field D2_TIMER
	ld [hl], a
	call Krow_StartPath
	krow_speed $0150, 8
	set_state Dkc2_KrowCircle
.eggs:
	call Krow_LoseEggs
	jp Krow_Draw

Dkc2_KrowCircle::
	call Krow_FollowPath
	jr Dkc2_KrowBumped.eggs

; Every 240 frames an egg jumps out of the nest: up to four that only hurt,
; then one to use. 240 frames after the second to use he sweeps the deck once.
Krow_LoseEggs:
	field KROW_EGG_TIME
	ld a, [hl]
	or a
	jr z, .now
	dec [hl]
	ret

.now:
	ld [hl], 240 - 1
	inc l
	ld a, [hli] ; KROW_EGGS
	cp 2
	jr nc, .sweep
	push hl
	ld a, [hl]
	call Dkc2_SpawnNestEgg
	pop hl
	ld a, [hl]
	or a
	jr z, .was_good
	dec [hl]
	ret

.was_good:
	call Random
	and $03
	cp $03
	jr c, .got_count
	xor a
.got_count:
	add a, 2
	ld [hld], a
	inc [hl] ; KROW_EGGS
	ret

.sweep:
	call Krow_IsLeft
	ld a, 1
	jp nc, Krow_StartSweep
	field D2_TIMER ; the circle he flies in
	ld a, [hl]
	sub 4 ; path 0 out of circle 4, 1 out of circle 5
	jp Krow_StartSweep

; ---- hits

; Anything touches him. GBA: contact group $54, message $13 from an egg.
Dkc2_TouchKrow::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	jr nz, .egg
	rst_farcall HurtPlayer
	ret

.egg:
	call Dkc2_UseUpObject
	field OBJ_COLLISION
	ld [hl], $00
	ld a, OBJGFX_SFX_KROW_HIT
	ld [wSFXQueue + 1], a
	; what he carries breaks
	push bc
	call Krow_GetEgg
	call nz, Dkc2_BreakEgg
	pop bc
	set_word KROW_EGG, 0
	ld de, OBJGFX_KROW_DEFEATED
	call Dkc2_SetAnim
	field KROW_HITS
	inc [hl]
	ld a, [hl]
	cp KROW_HITS_MAX
	jr z, .beaten
	field OBJ_X
	ld a, [hli]
	ld d, [hl]
	field KROW_TO_X
	ld [hli], a
	ld [hl], d
	set_byte D2_TIMER, 128
	set_state Dkc2_KrowHurt
	ret

.beaten:
	ld a, $01
	ld [wKrowBeaten], a
	; falls, the way he looks
	field OBJ_OAM_ATTR
	bit 5, [hl]
	ld de, $0080
	jr z, .got_speed
	ld de, -$0080
.got_speed:
	call Dkc2_SetXVel
	set_word OBJ_YVEL, 0
	set_word OBJ_YACCEL, $0014
	set_word OBJ_TARGET_YVEL, $0400
	set_state Dkc2_KrowFall
	ret

; Shakes in the air, less and less; nothing hurts then.
Dkc2_KrowHurt::
	call Dkc2_Timer
	jr z, .go_on
	ld a, [hl]
	swap a
	rrca
	and $07 ; 0-4
	ld e, a
	ld a, [hl]
	bit 2, a
	ld a, e
	jr z, .add
	cpl
	inc a
.add:
	ld e, a
	rlca
	sbc a, a
	ld d, a
	field KROW_TO_X
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	push hl
	field OBJ_X
	pop de
	ld [hl], e
	inc l
	ld [hl], d
	jp Krow_Draw

.go_on:
	set_byte OBJ_COLLISION, $04
	ld de, OBJGFX_KROW_FLY
	call Dkc2_SetAnim
	call Krow_StartAttack
	jp Krow_Draw

; ---------------------------------------------------------------------------
; His end: falls on the deck, his ghost rises, the prize comes down.

Dkc2_KrowFall::
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_Y
	ld a, [hl]
	cp KROW_DECK - OBJGFX_KROW_LIES
	jp c, Krow_Draw
	ld [hl], KROW_DECK - OBJGFX_KROW_LIES
	ld a, OBJGFX_SFX_THUD
	ld [wSFXQueue + 3], a
	ld de, OBJGFX_KROW_LIE
	call Dkc2_SetAnim
	push bc
	rst_farcall SaveObjectPosition
	call AllocObject
	jr c, .no_ghost
	ld hl, ObjInit_KrowGhost
	call InitObject
	rst_farcall MoveObjectToSavedPosition
.no_ghost:
	pop bc
	set_byte D2_TIMER, 180
	set_state Dkc2_KrowLies
	jp Krow_Draw

Dkc2_KrowLies::
	call Dkc2_Timer
	jp nz, Krow_Draw
	set_state Dkc2_KrowOver
	push bc
	call Dkc2_NewBossPrize
	jr c, .no_prize
	field OBJ_X
	ldh a, [hCameraX]
	add a, 80
	ld [hli], a
	ldh a, [hCameraX + 1]
	adc a, $00
	ld [hl], a
	field OBJ_Y
	ldh a, [hCameraY]
	ld [hl], a
.no_prize:
	pop bc
	jp Krow_Draw

; bc = the Kremkoin a boss leaves. carry = the player has it already: then the
; level just ends.
Dkc2_NewBossPrize::
	call AllocObject
	jr c, .no_prize
	ld hl, ObjInit_KrowPrize
	call InitObject
	far_call Dkc2_IsFlagSet
	jr nz, .taken
	or a
	ret

.taken:
	call DeleteObject
.no_prize:
	call Dkc2_EndBossLevel
	scf
	ret

Dkc2_KrowOver::
	jp Krow_Draw

ObjInit_KrowGhost:
	obj_byte OBJ_FLAGS, $31 ; seen in every second frame
	obj_handler Dkc2_KrowGhost
	obj_byte OBJ_PALETTE, OBJGFX_KROW_PAL
	obj_word OBJ_ANIM, OBJGFX_KROW_FLY
	obj_byte OBJ_LAYER, $00
	obj_word OBJ_YACCEL, 4
	obj_word OBJ_TARGET_YVEL, -$0100
	obj_word OBJ_XACCEL, 6
	obj_word OBJ_TARGET_XVEL, $00c0
	obj_byte D2_TIMER, 32
	obj_end

; Rises, swinging sideways.
Dkc2_KrowGhost::
	call Dkc2_Timer
	jr nz, .fly
	ld [hl], 64
	ld hl, wObjects + OBJ_TARGET_XVEL
	call NegateObjectWord
.fly:
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_Y
	ldh a, [hCameraY]
	sub 20
	cp [hl]
	jp c, Krow_Draw
	call DeleteObject
	jp NextObject

; The prize sinks to where the Kong can reach it.
ObjInit_KrowPrize:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KrowPrize
	obj_touch Dkc2_TouchKrowPrize
	obj_byte OBJ_COLLISION, $02
	obj_byte OBJ_HITBOX, OBJGFX_KREMKOIN_BOX
	obj_byte OBJ_PALETTE, OBJGFX_KREMKOIN_PAL
	obj_word OBJ_ANIM, OBJGFX_KREMKOIN_ANIM
	obj_byte D2_A, ITEM_KREMKOIN
	obj_byte ENTRANCE_FLAG, KROW_FLAG_COIN
	obj_end

Dkc2_KrowPrize::
	field OBJ_Y
	ld a, [hl]
	cp KROW_DECK - 14
	jp nc, Krow_Draw
	inc [hl]
	jp Krow_Draw

; Kudgel's: from the top of the picture to where the Kong can reach it
Dkc2_SpawnKudgelPrize::
	call Dkc2_NewBossPrize
	ret c
	set_state Dkc2_KudgelPrize
	field OBJ_X
	ldh a, [hCameraX]
	add a, 80
	ld [hli], a
	ldh a, [hCameraX + 1]
	adc a, $00
	ld [hl], a
	field OBJ_Y
	ldh a, [hCameraY]
	ld [hl], a
	ret

; Kreepy Krow's: over the middle of the last nest
Dkc2_SpawnKreepyPrize::
	call Dkc2_NewBossPrize
	ret c
	set_state Dkc2_KreepyPrize
	set_word OBJ_X, 131
	field OBJ_Y
	ldh a, [hCameraY]
	ld [hl], a
	ret

; It comes down behind who has jumped out of the nest: there is no way back up.
Dkc2_KreepyPrize::
	ld hl, wPlayer + OBJ_Y
	ld a, [hli]
	sub LOW(224)
	ld a, [hl]
	sbc a, HIGH(224)
	ld de, 136
	jr c, .in_nest
	ld de, 258
.in_nest:
	field OBJ_Y
	ld a, [hli]
	sub e
	ld a, [hld]
	sbc a, d
	jp nc, Krow_Draw
	inc [hl]
	jp nz, Krow_Draw
	inc hl
	inc [hl]
	jp Krow_Draw

; King Zing's: where the room has it
Dkc2_SpawnKingZingPrize::
	call Dkc2_NewBossPrize
	ret c
	set_state Dkc2_KrowOver
	set_word OBJ_X, 235
	set_word OBJ_Y, 344
	ret

Dkc2_KudgelPrize::
	field OBJ_Y
	ld a, [hl]
	cp 150 - 14
	jp nc, Krow_Draw
	inc [hl]
	jp Krow_Draw

Dkc2_TouchKrowPrize::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	rst_farcall Dkc2_TouchItem
; As DKC1's BossDefeated_Banana does: the level is cleared, the map goes on to
; the next world, the Kongs cheer and leave.
Dkc2_EndBossLevel::
	ld hl, wMapFlags
	set 6, [hl]
	ld a, [wWorld]
	add a, MAP_WORLDS - 1
	ld [wMapLocation], a
	rst_farcall Dkc2_MarkLevelCleared
	rst_farcall Player_WinAndExit
	ret

; ---------------------------------------------------------------------------
; Eggs. wKrowEggs = how many of them fall or roll.

; bc = the egg in Krow's claws, zero flag = there is none (or he is gone)
Krow_GetEgg:
	field KROW_EGG
	ld a, [hli]
	ld b, [hl]
	ld c, a
	or b
	ret

; A new egg for the claws of Krow bc.
Krow_TakeEgg:
	push bc
	call AllocObject
	jr nc, .got_one
	pop bc
	ret ; he flies without one

.got_one:
	ld hl, ObjInit_KrowEgg_Carried
	call InitObject
	ld d, b
	ld e, c
	pop bc
	field KROW_EGG
	ld [hl], e
	inc l
	ld [hl], d
; The egg stays in his claws, which swing with his wings.
Krow_CarryEgg:
	; number of the picture: the script has it behind two commands
	field OBJ_ANIM
	ld a, [hl]
	sub LOW(OBJGFX_KROW_FLY) + 6
	jr nc, .got_offset
	xor a
.got_offset:
	rrca
	and $7f
	cp 12
	jr c, .got_frame
	xor a
.got_frame:
	add a, LOW(.claw_x)
	ld l, a
	adc a, HIGH(.claw_x)
	sub l
	ld h, a
	ld e, [hl]
	field OBJ_OAM_ATTR
	bit 5, [hl]
	jr z, .add
	xor a
	sub e
	ld e, a
.add:
	ld a, e
	rlca
	sbc a, a
	ld d, a
	field OBJ_X
	ld a, [hli]
	add a, e
	ld e, a
	ld a, [hl]
	adc a, d
	ld d, a
	field OBJ_Y
	ld a, [hl]
	add a, 22
	push bc
	push af
	call Krow_GetEgg
	jr z, .none
	field OBJ_X
	ld [hl], e
	inc l
	ld [hl], d
	pop af
	field OBJ_Y
	ld [hl], a
	pop bc
	ret

.none:
	pop af
	pop bc
	ret

.claw_x: ; by picture
IF DEF(DKC2_LAND2) ; Donkey Kong Land 2's Krow holds them still
	ds 12, 3
ELSE
	db 4, 3, 2, 1, 0, 0, 0, 1, 2, 3, 4, 4
ENDC

ObjInit_KrowEgg_Carried:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_EggCarried
	obj_byte OBJ_PALETTE, OBJGFX_EGG_PAL
	obj_byte OBJ_HITBOX, OBJGFX_EGG_BOX
	obj_word OBJ_ANIM, OBJGFX_EGG_STILL
	obj_byte OBJ_LAYER, $01
	obj_byte D2_THROW, THROW_EGG
	obj_end

Dkc2_EggCarried::
	jp Krow_Draw

ObjInit_KrowEgg_Fall:
	obj_handler Dkc2_EggFalls
	obj_touch Dkc2_TouchBadEgg
	obj_byte OBJ_COLLISION, $04
	obj_word OBJ_ANIM, OBJGFX_EGG_TURN
	obj_byte OBJ_ANIM_TIMER, 0
	obj_word OBJ_YACCEL, $0014
	obj_word OBJ_TARGET_YVEL, $0400
	obj_end

; Falls and bounces on the deck, slower by $aa each time, until it lies still.
Dkc2_EggFalls::
	call Krow_EggIsOver
	call UpdateVelocity
	call ApplyVelocity
	call Krow_EggAtWall
	field OBJ_Y + 1
	ld a, [hld]
	or a
	jp nz, Krow_Draw ; above the room
	ld a, [hl]
	cp KROW_DECK
	jp c, Krow_Draw
	ld [hl], KROW_DECK
	ld a, OBJGFX_SFX_EGG
	ld [wSFXQueue + 1], a
	field EGG_LEFT
	ld a, [hl]
	or a
	ld de, $0100
	jr z, .got_speed
	ld de, -$0100
.got_speed:
	call Dkc2_SetXVel
	; de = its new speed up, from $aa less what it fell with
	field OBJ_YVEL
	ld a, $aa
	sub [hl]
	ld e, a
	inc l
	ld a, $00
	sbc a, [hl]
	ld d, a
	ld a, d
	cp HIGH(-$0200)
	jr nc, .rest
	field OBJ_YVEL
	ld [hl], e
	inc l
	ld [hl], d
	jp Krow_Draw

.rest:
	ld hl, wKrowEggs
	dec [hl]
	call Dkc2_EggRests
	jp Krow_Draw

; Turns round at the ends of the deck.
Krow_EggAtWall:
	field OBJ_X
	ld a, [hli]
	ld e, a
	ld d, [hl]
	field OBJ_XVEL + 1
	bit 7, [hl]
	jr nz, .left
	ld a, e
	sub LOW(KROW_RIGHT)
	ld a, d
	sbc a, HIGH(KROW_RIGHT)
	ret c
	jr .turn

.left:
	bit 7, d
	jr nz, .turn
	ld a, d
	or a
	ret nz
	ld a, e
	cp 12
	ret nc
.turn:
	field EGG_LEFT
	ld a, [hl]
	xor $01
	ld [hl], a
	ld hl, wObjects + OBJ_XVEL
	call NegateObjectWord
	ld hl, wObjects + OBJ_TARGET_XVEL
	jp NegateObjectWord

; When Krow is beaten, eggs in the air break (does not return then).
Krow_EggIsOver:
	ld a, [wKrowBeaten]
	or a
	ret z
	pop hl
	call Dkc2_BreakEgg
	jp NextObject

Dkc2_TouchBadEgg::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	rst_farcall HurtPlayer
	ret

; Lies there: the Kongs can pick it up. It hatches after 300 frames.
Dkc2_EggRests::
	ld de, OBJGFX_EGG_STILL
	call Dkc2_SetAnim
	ld hl, ObjInit_KrowEgg_Rest
	jp ApplyObjInit

ObjInit_KrowEgg_Rest:
	obj_handler Dkc2_EggLies
	obj_touch Dkc2_TouchPickUp
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_KIND, $00
	obj_word OBJ_XVEL, 0
	obj_word OBJ_TARGET_XVEL, 0
	obj_byte D2_TIMER, 300 / 2
	obj_end

Dkc2_EggLies::
	ld a, [wFrameCounter]
	rrca
	jp c, Krow_Draw
	call Dkc2_Timer ; every second frame
	jp nz, Krow_Draw
	ld de, OBJGFX_EGG_CRACK
	call Dkc2_SetAnim
	set_byte OBJ_COLLISION, $00
	set_byte D2_TIMER, 5 * 5
	set_state Dkc2_EggHatches
	jp Krow_Draw

Dkc2_EggHatches::
	call Dkc2_Timer
	jp nz, Krow_Draw
	call Dkc2_BreakEgg
	jp NextObject

; An egg out of the nest. a = 0: one to use, else one that hurts the player,
; thrown to where he is now; it falls through the deck.
Dkc2_SpawnNestEgg::
	push bc
	push af
	call AllocObject
	jr c, .none
	ld hl, ObjInit_KrowEgg_Carried
	call InitObject
	ld hl, ObjInit_KrowEgg_Fall
	call ApplyObjInit
	ld hl, ObjInit_KrowEgg_Nest
	call ApplyObjInit
	pop af
	or a
	jr z, .good
	; X speed = way / 108, the frames until it is as low as his head
	ld a, [wPlayer + OBJ_X]
	sub KROW_NEST_X
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, $00
	ld d, a
	; * 19 / 8
	ld h, d
	ld l, e
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, de
	add hl, hl
	add hl, de
	ld a, 3
.next_shift:
	sra h
	rr l
	dec a
	jr nz, .next_shift
	ld d, h
	ld e, l
	call Dkc2_SetXVel
	pop bc
	ret

.good:
	ld hl, wKrowEggs
	inc [hl]
	call Random
	ld e, a
	rlca
	sbc a, a
	ld d, a
	call Dkc2_SetXVel
	field EGG_LEFT
	ld a, d
	and $01
	ld [hl], a
	set_state Dkc2_EggFalls
	pop bc
	ret

.none:
	pop af
	pop bc
	ret

ObjInit_KrowEgg_Nest:
	obj_handler Dkc2_EggThrown
	obj_word OBJ_X, KROW_NEST_X
	obj_word OBJ_Y, 70
	obj_word OBJ_YVEL, -$0300
	obj_word OBJ_YACCEL, $0020
	; view: $400 on the GBA, where the Kongs see it come out of the nest
	obj_word OBJ_TARGET_YVEL, $0200
	obj_end

Dkc2_EggThrown::
	call Krow_EggIsOver
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_Y + 1
	ld a, [hld]
	or a
	jp nz, Krow_Draw
	ld a, [hl]
	cp 250
	jp c, Krow_Draw
	call DeleteObject
	jp NextObject

; Egg bc breaks into four pieces of shell, the first is the egg itself. Out of
; the player's hands too.
Dkc2_BreakEgg::
	call Dkc2_LeaveHands
	ld a, OBJGFX_SFX_EGG_BREAKS
	ld [wSFXQueue + 3], a
	rst_farcall SaveObjectPosition
	push bc
	ld hl, .piece_1
	ld de, OBJGFX_EGG_SHELL
	call Krow_InitPiece
	ld hl, .piece_2
	call Krow_SpawnShell
	ld hl, .piece_3
	call Krow_SpawnShell
	ld hl, .piece_4
	call Krow_SpawnShell
	pop bc
	ret

; GBA: KrowEgg_SpawnShellFragments has six, with random speeds of about these
.piece_1:
	dw $0088, -$0280
	db $28
.piece_2:
	dw -$00f8, -$0240
	db $1e
.piece_3:
	dw $0178, -$0180
	db $28
.piece_4:
	dw -$0240, -$0280
	db $2d

Krow_SpawnShell:
	ld de, OBJGFX_EGG_SHELL
; A piece with the numbers at hl and the script de, at the saved position
Krow_SpawnPiece:
	ld a, [wObjectFreeCount]
	cp $02
	ret c
	push hl
	push de
	call AllocObject
	ld hl, ObjInit_KrowPiece
	call InitObject
	rst_farcall MoveObjectToSavedPosition
	pop de
	pop hl
Krow_InitPiece:
	push hl
	call Dkc2_SetAnim
	ld hl, ObjInit_KrowPiece
	call ApplyObjInit
	pop hl
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	call Dkc2_SetXVel
	pop hl
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	ld a, [hl]
	field OBJ_YACCEL
	ld [hl], a
	field OBJ_YVEL
	ld [hl], e
	inc l
	ld [hl], d
	ret

ObjInit_KrowPiece:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KrowPiece
	obj_byte OBJ_COLLISION, $00
	obj_byte OBJ_KIND, $00
	obj_byte OBJ_PALETTE, OBJGFX_EGG_PAL
	obj_word OBJ_YACCEL, $0028
	obj_word OBJ_TARGET_YVEL, $0400
	obj_byte D2_TIMER, 70
	obj_end

Dkc2_KrowPiece::
	call UpdateVelocity
	call ApplyVelocity
	call Dkc2_Timer
	jp nz, Krow_Draw
	call DeleteObject
	jp NextObject

; Three bits of the nest fall when he flies into the mast.
Krow_DropTwigs:
	push bc
	ld de, OBJGFX_EGG_TWIGS
	ld hl, .left
	call .drop
	ld de, OBJGFX_EGG_TWIGS
	ld hl, .right
	call .drop
	ld de, OBJGFX_EGG_TWIGS
	ld hl, .middle
	call .drop
	pop bc
	ret

.drop:
	call Krow_SpawnPiece
	field OBJ_X
	ld [hl], KROW_NEST_X
	inc l
	ld [hl], $00
	field OBJ_Y
	ld [hl], 104
	inc l
	ld [hl], $00
	ret

.left:
	dw -$00c0, -$0100
	db $14
.right:
	dw $00c0, -$0140
	db $14
.middle:
	dw $0030, -$0060
	db $10
