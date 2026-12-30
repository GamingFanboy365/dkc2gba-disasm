; Donkey Kong Country 2: the enemies and things of Krem Quay that the worlds
; before it do not have. As dkc2/objects_main.asm: speeds and distances are the
; GBA game's, handlers end in NextObject. The large routines all enemies share
; are in bank $8C.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/levels.inc"

SECTION "DKC2 World 3 objects bank number", ROMX[$4000], BANK[$e0]
	db $e0 ; rst_farcall restores the bank from here

SECTION "DKC2 World 3 objects", ROMX, BANK[$e0]

DEF OBJ_LIB EQUS "W3"
INCLUDE "dkc2/objects_helpers.inc"

; ---------------------------------------------------------------------------
; Helpers

W3_Draw::
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; D2_TOUCH = de, a routine in the bank of the enemies
W3_SetTouch::
	field D2_TOUCH
	ld a, e
	ld [hli], a
	ld a, d
	ld [hli], a
	ld [hl], DKC2_OBJ_CODE_BANK
	ret

; [hl] (word) += a (signed)
W3_AddSigned::
	push de
	ld e, a
	rlca
	sbc a, a
	ld d, a
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
	pop de
	ret

; de = -de
W3_Negate::
	xor a
	sub e
	ld e, a
	ld a, 0
	sbc a, d
	ld d, a
	ret

; a, made negative if the object faces left
W3_Mirror::
	field OBJ_OAM_ATTR
	bit 5, [hl]
	ret z
	cpl
	inc a
	ret

; carry = the player is at most d pixels away along X and e along Y (both
; below 127)
W3_IsPlayerWithin::
	push de
	ld de, wPlayer + OBJ_X
	field OBJ_X
	call W3_Distance
	pop de
	ret nc
	inc d
	cp d
	ret nc
	push de
	ld de, wPlayer + OBJ_Y
	field OBJ_Y
	call W3_Distance
	pop de
	ret nc
	inc e
	cp e
	ret

; a = coordinate de points to less the object's at hl; carry = it fits in a
; signed byte
W3_GetOffset::
	ld a, [de]
	sub [hl]
	ldh [hTempX2], a
	inc de
	inc l
	ld a, [de]
	sbc a, [hl]
	ld d, a
	ldh a, [hTempX2]
	ld e, a
	rlca
	sbc a, a
	cp d
	ld a, e
	scf
	ret z
	ccf
	ret

; de = word de points to less the object's at hl
W3_GetWay::
	ld a, [de]
	sub [hl]
	ldh [hTempX2], a
	inc de
	inc l
	ld a, [de]
	sbc a, [hl]
	ld d, a
	ldh a, [hTempX2]
	ld e, a
	ret

; A new object from the initialiser list hl in bank a, d pixels lower and e
; pixels further on (signed, to the side the object bc faces), looking there.
; Carry = there is no slot for it; else bc = the new object.
W3_Spawn::
	ldh [hScratch2], a
	ld a, [wObjectFreeCount]
	or a
	scf
	ret z
	push de
	push hl
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $20
	ldh [hScratch2 + 1], a
	rst_farcall SaveObjectPosition
	call AllocObject
	ldh a, [hScratch2]
	pop hl
	call Dkc2_InitFromBank
	rst_farcall MoveObjectToSavedPosition
	field OBJ_OAM_ATTR
	ldh a, [hScratch2 + 1]
	ld e, a
	ld a, [hl]
	and ~$20
	or e
	ld [hl], a
	pop de
	ld a, e
	call W3_Mirror
	field OBJ_X
	call W3_AddSigned
	ld a, d
	field OBJ_Y
	call W3_AddSigned
	or a
	ret

; A short flash where something appears or vanishes, e and d as for W3_Spawn.
W3_SpawnPuff::
	push bc
	ld hl, .init
	ld a, BANK(@)
	call W3_Spawn
	pop bc
	ret

.init:
	obj_byte OBJ_FLAGS, $11
	obj_handler W3_Puff
	obj_byte OBJ_LAYER, $00
	obj_byte OBJ_PALETTE, OBJGFX_PUFF_PAL
	obj_word OBJ_ANIM, OBJGFX_PUFF_ANIM
	obj_byte D2_TIMER, 18
	obj_end

W3_Puff::
	call W3_Timer
	jr z, .gone
	call AnimateObject
	jp NextObject

.gone:
	call DeleteObject
	jp NextObject


; ---------------------------------------------------------------------------
; Kutlass: walks, runs at a Kong who comes near, winds up and strikes with his
; swords. Then they are stuck in the ground for a while, and only then a jump or
; a roll defeats him. D2_A = walking speed.
; GBA: Kutlass_StateWalk, _StateCharge, _StateWindUp, _StateSwing; groups $54
; and $53; gKutlassSwordHitboxes.

; The green skin of a Kutlass or a Krook has a palette beside his own: it is loaded
; when the first one is met, and stays for the room, or until one of the other
; colour is met: the Kutlass of Web Woods is teal.


Dkc2_LoadGreenSkin::
	ld de, PAL_DKC2_GREEN << 8 | PAL_DKC2_TEAL
; d = palette, e = the other one
Dkc2_LoadSkin:
	ld a, [wSecondPalette]
	or a
	jr z, .load
	; is that slot d's?
	ld h, HIGH(wObjPaletteSlots)
	ld l, d
	sla l
	ld a, $04
	ldh [rSVBK], a
	ld a, [hli]
	or a
	jr z, .change
	ld a, [wSecondPalette]
	cp [hl]
	ret z
.change:
	ld a, e
	call FreeObjPalette
.load:
	push de
	ld a, d
	call AllocObjPalette
	pop de
	ld [wSecondPalette], a
	or a
	ret nz
	ld a, d ; no slot is free: try again in the next frame
	jp FreeObjPalette

DEF KUTLASS_SEES   EQU 79
DEF KUTLASS_STRIKES EQU 39
DEF KUTLASS_HIGH   EQU 39 ; up or down
DEF KUTLASS_WINDUP EQU 8 * 5 + 6 * 3 ; frames of the script; in the last 18 the swords come down
DEF KUTLASS_STUCK  EQU 148

W3_Kutlass::
	ld de, PAL_DKC2_GREEN << 8 | PAL_DKC2_TEAL
	field KUTLASS_SKIN
	ld a, [hl]
	or a
	jr z, .green
	ld de, PAL_DKC2_TEAL << 8 | PAL_DKC2_GREEN
.green:
	call Dkc2_LoadSkin
	rst_farcall Dkc2_Patrol
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	jp nz, W3_Draw ; turning
	ld de, (KUTLASS_SEES) << 8 | (KUTLASS_HIGH)
	call W3_IsPlayerWithin
	jp nc, W3_Draw
	far_call Dkc2_IsOnScreen
	jp nc, W3_Draw
	call W3_FacePlayer
	ld de, $0200
	call W3_SpeedForward
	call W3_SetXVel
	ld de, OBJGFX_KUTLASS_CHARGE
	call W3_SetAnim
	ld a, OBJGFX_SFX_CHARGE
	ld [wSFXQueue + OBJGFX_SFX_CHARGE_CH], a
	set_state W3_KutlassCharge
	jp W3_Draw

W3_KutlassCharge::
	rst_farcall Dkc2_MoveOnTerrain
	field OBJ_CONTACT
	bit 1, [hl]
	jr nz, .strike
	ld de, (KUTLASS_STRIKES) << 8 | (KUTLASS_HIGH)
	call W3_IsPlayerWithin
	jp nc, W3_Draw
.strike:
	ld de, 0
	call W3_SetXVel
	ld de, OBJGFX_KUTLASS_WINDUP
	call W3_SetAnim
	set_byte D2_TIMER, KUTLASS_WINDUP
	set_state W3_KutlassWindUp
	jp W3_Draw

W3_KutlassWindUp::
	rst_farcall Dkc2_MoveOnTerrain
	call W3_Timer
	jr z, .struck
	cp 18
	jr nz, .no_sound
	ld a, OBJGFX_SFX_SLASH
	ld [wSFXQueue + OBJGFX_SFX_SLASH_CH], a
.no_sound:
	call W3_KutlassSwords
	jp W3_Draw

.struck:
	ld de, OBJGFX_KUTLASS_SWING
	call W3_SetAnim
	ld de, Dkc2_TouchSoftEnemy
	call W3_SetTouch
	set_byte D2_TIMER, KUTLASS_STUCK
	set_state W3_KutlassStuck
	jp W3_Draw

; a = D2_TIMER: which picture of the swing, and does a sword touch the player?
W3_KutlassSwords:
	cpl
	add a, 18 + 1 ; 18 - a
	ret nc
	ld e, -1
.divide:
	inc e
	sub 3
	jr nc, .divide
	ld a, e
	add a, a
	add a, a
	add a, LOW(Kutlass_SwordBoxes)
	ld e, a
	adc a, HIGH(Kutlass_SwordBoxes)
	sub e
	ld d, a
	; fallthrough

; Hurts the player if he touches the box at de: left, right, top, bottom of it
; in front of the object, with his own size (half of 14 pixels, 24 high) and
; $80 added, as strike_box makes it.
W3_StrikeBox::
	push de
	ld de, wPlayer + OBJ_X
	field OBJ_X
	call W3_GetOffset
	pop de
	ret nc
	call W3_Mirror
	add a, $80
	ld h, a
	ld a, [de]
	inc de
	cp h
	jr z, .in_left
	ret nc
.in_left:
	ld a, [de]
	inc de
	cp h
	ret c
	push de
	ld de, wPlayer + OBJ_Y
	field OBJ_Y
	call W3_GetOffset
	pop de
	ret nc
	add a, $80
	ld h, a
	ld a, [de]
	inc de
	cp h
	ret nc
	ld a, [de]
	cp h
	ret c
	rst_farcall HurtPlayer
	ret

Kutlass_SwordBoxes:
	strike_box -32, -16, -32, -24
	strike_box -28, 8, -40, -24
	strike_box 0, 16, -48, -16
	strike_box 16, 32, -40, -16
	strike_box 16, 40, -16, 0
	strike_box 16, 40, -4, 4

W3_KutlassStuck::
	rst_farcall Dkc2_MoveOnTerrain
	call W3_Timer
	jp nz, W3_Draw
	ld de, Dkc2_TouchSpikyEnemy
	call W3_SetTouch
	field D2_A
	ld a, [hli]
	ld d, [hl]
	ld e, a
	call W3_SpeedForward
	call W3_SetTargetXVel
	ld de, OBJGFX_KUTLASS_WALK
	call W3_SetAnim
	set_state W3_Kutlass
	jp W3_Draw


; ---------------------------------------------------------------------------
; Circles: a flyer around its place. D2_A = angle (word, a turn is $10000, 0 =
; above), OBJ_XVEL = its speed, CIRCLE_RADIUS, CIRCLE_TURNS = 1: looks where it
; flies to, 0: at the player.
; GBA: Motion_UpdatePatrol, type 4 (a circle) and type 5 (a part of one).
DEF CIRCLE_X      EQU $38 ; where it is from its place
DEF CIRCLE_Y      EQU $39
DEF CIRCLE_RADIUS EQU $3a
DEF CIRCLE_TURNS  EQU $3b
DEF ARC_MIN       EQU $2e ; (word)
DEF ARC_MAX       EQU $30 ; (word)

; to and fro between ARC_MIN and ARC_MAX. OBJ_TARGET_XVEL = full speed; at an
; end it slows down, turns and is at its full speed again when it passes the
; end on its way back.
W3_Arc::
	field OBJ_TARGET_XVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld hl, wObjects + ARC_MAX
	bit 7, d
	jr z, .got_end
	call W3_Negate
	ld hl, wObjects + ARC_MIN
.got_end:
	add hl, bc
	; closer to that end than de, a frame's way?
	push bc
	ld a, [hli]
	ldh [hTempX], a
	ld a, [hl]
	ldh [hTempX + 1], a
	field D2_A
	ldh a, [hTempX]
	sub [hl]
	ld c, a
	inc l
	ldh a, [hTempX + 1]
	sbc a, [hl]
	ld b, a
	ld h, d
	ld l, e
	add hl, bc ; 0 to 2 * de then
	pop bc
	sla e
	rl d
	ld a, e
	sub l
	ld a, d
	sbc a, h
	jr c, .move
	ld hl, wObjects + OBJ_TARGET_XVEL
	call NegateObjectWord
.move:
	call UpdateVelocity
W3_Circle::
	field OBJ_XVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field D2_A
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
	push af
	call W3_RadiusSine
	field CIRCLE_X
	ld e, a
	sub [hl]
	ld [hl], e
	push af
	field OBJ_X
	call W3_AddSigned
	pop de ; d = pixels it went to the right
	pop af
	push de
	sub 64 ; -cos(a) = sin(a - a quarter)
	call W3_RadiusSine
	field CIRCLE_Y
	ld e, a
	sub [hl]
	ld [hl], e
	field OBJ_Y
	call W3_AddSigned
	pop de
	field CIRCLE_TURNS
	ld a, [hl]
	or a
	jr nz, .looks_ahead
	call W3_FacePlayer
	jp W3_Draw

.looks_ahead:
	ld a, d
	or a
	jp z, W3_Draw
	rra
	rra
	ld e, a
	field OBJ_OAM_ATTR
	ld a, [hl]
	xor e
	and $20
	jp z, W3_Draw
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	jp nz, W3_Draw
	set 7, [hl]
	ld de, OBJGFX_FLITTER_TURN
	call W3_SetAnim
	jp W3_Draw

; a = CIRCLE_RADIUS * sin(a), a turn is 256
W3_RadiusSine:
	push af
	bit 6, a
	jr z, .first_quarter
	cpl
	inc a
.first_quarter:
	and $7f
	; 0 to 64 now
	add a, LOW(.table)
	ld l, a
	adc a, HIGH(.table)
	sub l
	ld h, a
	ld d, [hl]
	field CIRCLE_RADIUS
	ld e, [hl]
	; hl = d * e
	ld h, d
	ld d, 0
	ld l, d
	ld a, 8
.next_bit:
	add hl, hl
	jr nc, .skip_add
	add hl, de
.skip_add:
	dec a
	jr nz, .next_bit
	ld de, $0080
	add hl, de
	pop af
	rlca
	ld a, h
	ret nc
	cpl
	inc a
	ret

.table: ; 256 * sin, at most 255
FOR I, 65
	DEF SINE = ROUND(MUL(256.0, SIN(I * 1.0 / 256))) >> 16
	IF SINE > 255
		DEF SINE = 255
	ENDC
	db SINE
ENDR


; ---------------------------------------------------------------------------
; Puftup that bursts: it blows itself up when a Kong comes near and shoots four
; spines when he comes nearer. D2_A = 1: these fly diagonally.
; GBA: Puftup_StateWaitForPlayer..., class 128.
DEF PUFTUP_SEES   EQU 90
DEF PUFTUP_BURSTS EQU 75

W3_PuftupWait::
	ld de, (PUFTUP_SEES) << 8 | (PUFTUP_SEES)
	call W3_IsPlayerWithin
	jp nc, W3_Draw
	far_call Dkc2_IsOnScreen
	jp nc, W3_Draw
	ld de, OBJGFX_PUFTUP_INFLATE
	call W3_SetAnim
	set_byte D2_TIMER, 38
	set_state W3_PuftupSwells
	jp W3_Draw

W3_PuftupSwells::
	call W3_Timer
	jp nz, W3_Draw
	ld de, OBJGFX_PUFTUP_BURST
	call W3_SetAnim
	set_state W3_PuftupFull
	jp W3_Draw

W3_PuftupFull::
	ld de, (PUFTUP_BURSTS) << 8 | (PUFTUP_BURSTS)
	call W3_IsPlayerWithin
	jp nc, W3_Draw
	far_call Dkc2_IsOnScreen
	jp nc, W3_Draw
	field D2_A
	ld a, [hl]
	or a
	ld hl, .axes
	jr z, .got_speeds
	ld hl, .diagonals
.got_speeds:
	ld e, 4
.next_spine:
	push de
	push hl
	push bc
	ld hl, ObjInit_PuftupSpine
	ld de, 0
	ld a, BANK(@)
	call W3_Spawn
	jr c, .no_slot
	pop de
	pop hl
	push hl
	push de
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	call W3_SetXVel
	pop hl
	ld a, [hli]
	ld e, a
	ld d, [hl]
	call W3_SetYVel
.no_slot:
	pop bc
	pop hl
	ld de, 4
	add hl, de
	pop de
	dec e
	jr nz, .next_spine
	ld a, OBJGFX_SFX_BURST
	ld [wSFXQueue + OBJGFX_SFX_BURST_CH], a
	ld de, 0
	call W3_SpawnPuff
	call DeleteObjectForGood
	jp NextObject

.axes: ; X, Y
	dw 0, -$0140, $0140, 0, 0, $0140, -$0140, 0
.diagonals:
	dw $00f0, -$00f0, $00f0, $00f0, -$00f0, $00f0, -$00f0, -$00f0

ObjInit_PuftupSpine:
	obj_byte OBJ_FLAGS, $11
	obj_handler W3_Spine
	obj_touch W3_TouchSpine
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_word OBJ_ANIM, OBJGFX_PUFTUP_SPINE
	obj_byte OBJ_PALETTE, OBJGFX_PUFTUP_PAL
	obj_byte OBJ_HITBOX, HITBOX_DKC2_PUFTUP_SPINE
	obj_end

W3_Spine::
	call ApplyVelocity
	jp W3_Draw

W3_TouchSpine::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	rst_farcall HurtPlayer
	ret


; ---------------------------------------------------------------------------
; Shuri that waits: spins faster and faster for a second when a Kong comes near,
; then flies to where he is, and on.
; GBA: Shuri_StateWait, _StateSpinUp, _StateLunge.
W3_ShuriWait::
	ld de, (90) << 8 | (110)
	call W3_IsPlayerWithin
	jp nc, W3_Draw
	far_call Dkc2_IsOnScreen
	jp nc, W3_Draw
	ld de, OBJGFX_SHURI_WALK
	call W3_SetAnim
	set_byte D2_TIMER, 60
	set_state W3_ShuriSpins
	jp W3_Draw

W3_ShuriSpins::
	call W3_Timer
	jp nz, W3_Draw
	ld a, [wPlayer + OBJ_X]
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	ld d, a
	field D2_A
	ld a, e
	ld [hli], a
	ld a, d
	ld [hli], a
	ld a, [wPlayer + OBJ_Y]
	ld [hli], a
	ld a, [wPlayer + OBJ_Y + 1]
	ld [hl], a
	rst_farcall Dkc2_AimAtTarget
	; at once
	field OBJ_TARGET_XVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	call W3_SetXVel
	field OBJ_TARGET_YVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	call W3_SetYVel
	call MarkObjectSpawnDone
	ld a, OBJGFX_SFX_SLASH
	ld [wSFXQueue + OBJGFX_SFX_SLASH_CH], a
	set_state W3_Spine
	jp W3_Draw


; ---------------------------------------------------------------------------
; Glimmer: an angler fish that swims behind the Kong and lights his way (the
; light is the levels part's). There is one at a time.
; GBA: Glimmer_StateFollow, _StateTurn.
DEF GLIMMER_BEHIND EQU 36 ; GBA: 45, which would be the edge of this screen
DEF GLIMMER_ABOVE  EQU 6

W3_Glimmer::
	; is there one already?
	push bc
	ld bc, $0080
.next_object:
	field OBJ_FLAGS
	bit 0, [hl]
	jr z, .no
	field OBJ_HANDLER
	ld a, [hli]
	cp LOW(W3_GlimmerFollows)
	jr nz, .no
	ld a, [hl]
	cp HIGH(W3_GlimmerFollows)
	jr nz, .no
	field OBJ_BANK
	ld a, [hl]
	cp BANK(@)
	jr z, .found
.no:
	ld hl, $0040
	add hl, bc
	ld b, h
	ld c, l
	bit 3, b
	jr z, .next_object
	pop bc
	call MarkObjectSpawnDone
	set_state W3_GlimmerFollows
	jp W3_Draw

.found:
	pop bc
	call DeleteObjectForGood
	jp NextObject

W3_GlimmerFollows::
	ld a, 3
	ld [wRoomLight], a ; he lights the picture (dkc2/levels_water.asm)
	; turns when the Kong turns
	ld a, [wPlayer + OBJ_OAM_ATTR]
	field OBJ_OAM_ATTR
	xor [hl]
	and $20
	jr z, .no_turn
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	jr nz, .no_turn
	set 7, [hl]
	ld de, OBJGFX_GLIMMER_TURN
	call W3_SetAnim
.no_turn:
	ld de, -GLIMMER_BEHIND
	ld a, [wPlayer + OBJ_OAM_ATTR]
	bit 5, a
	jr z, .got_side
	ld de, GLIMMER_BEHIND
.got_side:
	; de = where he should be - where he is
	ld a, [wPlayer + OBJ_X]
	add a, e
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	adc a, d
	ld d, a
	field OBJ_X
	call .difference
	push de
	ld h, $04
	call .speed
	field OBJ_TARGET_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	pop de
	ld a, d
	or e
	jr nz, .not_there_x
	field OBJ_XVEL
	xor a
	ld [hli], a
	ld [hl], a
.not_there_x:
	ld a, [wPlayer + OBJ_Y]
	sub GLIMMER_ABOVE
	ld e, a
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, 0
	ld d, a
	field OBJ_Y
	call .difference
	push de
	ld h, $05
	call .speed
	field OBJ_TARGET_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	pop de
	ld a, d
	or e
	jr nz, .not_there_y
	field OBJ_YVEL
	xor a
	ld [hli], a
	ld [hl], a
.not_there_y:
	call UpdateVelocity
	call ApplyVelocity
	call AnimateObject
	jp NextObject

; de -= [hl]
.difference:
	ld a, e
	sub [hl]
	ld e, a
	inc l
	ld a, d
	sbc a, [hl]
	ld d, a
	ret

; de = speed for the way de: 32 times as much, at least $14, at most h * $100
.speed:
	ld a, d
	or e
	ret z
	push de
	bit 7, d
	call nz, W3_Negate
	ld a, d
	or a
	jr nz, .fast
	ld a, e
	cp $28 ; * 32 is $0500
	jr nc, .fast
	rrca
	rrca
	rrca
	ld e, a
	and $1f
	ld d, a
	ld a, e
	and $e0
	ld e, a
	ld a, d
	cp h
	jr c, .got_speed
.fast:
	ld d, h
	ld e, 0
.got_speed:
	pop hl
	bit 7, h
	jp nz, W3_Negate
	ret


; ---------------------------------------------------------------------------
; Krockheads that a barrel calls. The barrel with a head on it, touched by the
; player, calls all heads of its group up; each stays for a time of its own.
; wKrockGroup = the group (0: none), wKrockTime = frames / 2 since then. A thing
; without a picture counts them.
; GBA: KrockheadBarrel_StateIdle, _StateLit; Krockhead_StateHidden120...

DEF KROCKHEAD_TIME EQU 43 ; frames of rising and of sinking

; D2_A = its group, D2_B = frames its lamp is lit / 2
W3_KrockheadBarrel::
	call W3_KrockCalled
	ld de, OBJGFX_KROCKBARREL_ANIM
	jr nc, .got_anim
	; the lamp flickers
	ld a, [wKrockTime]
	bit 2, a
	jr nz, .got_anim
	ld de, OBJGFX_KROCKBARREL_LIT
.got_anim:
	call W3_SetAnim
	jp W3_Draw

; carry = the group D2_A has been called, less than D2_B * 2 frames ago
W3_KrockCalled:
	field D2_A
	ld a, [wKrockGroup]
	cp [hl]
	jr nz, .no
	field D2_B
	ld a, [wKrockTime]
	cp [hl]
	ret

.no:
	or a
	ret

W3_TouchKrockheadBarrel::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	ld a, [wKrockGroup]
	or a
	jr nz, .counted
	push bc
	ld hl, ObjInit_KrockTimer
	ld a, BANK(@)
	ld de, 0
	call W3_Spawn
	pop bc
	ret c ; no slot: next time
	jr .sound

.counted:
	ld a, [wKrockTime]
	cp 4
	jr c, .no_sound ; he has been standing at it
.sound:
	ld a, OBJGFX_SFX_CALL
	ld [wSFXQueue + OBJGFX_SFX_CALL_CH], a
.no_sound:
	field D2_A
	ld a, [hl]
	ld [wKrockGroup], a
	xor a
	ld [wKrockTime], a
	ret

ObjInit_KrockTimer:
	obj_byte OBJ_FLAGS, $01
	obj_handler W3_KrockTimer
	obj_end

W3_KrockTimer::
	ld a, [wFrameCounter]
	rrca
	jp c, NextObject
	ld hl, wKrockTime
	inc [hl]
	ld a, [hl]
	cp 220 ; the longest one stays 190 * 2 frames
	jp c, NextObject
	xor a
	ld [wKrockGroup], a
	call DeleteObject
	jp NextObject

; D2_A = its group, D2_B = frames it stays / 2
W3_KrockheadHidden::
	call W3_KrockCalled
	jr nc, .leave
	field OBJ_FLAGS
	set 4, [hl]
	ld de, OBJGFX_KROCKHEAD_RISE
	call W3_SetAnim
	set_byte D2_TIMER, KROCKHEAD_TIME
	set_state W3_KrockheadRises
	jp W3_Draw

.leave:
	call DespawnIfOutOfRange
	jp NextObject

W3_KrockheadRises::
	call W3_Timer
	jr nz, W3_KrockheadFloat ; as on the GBA, it carries from the first frame
	set_state W3_KrockheadUp
	jr W3_KrockheadFloat

W3_KrockheadUp::
	call W3_KrockCalled
	jr c, .stay
	ld de, OBJGFX_KROCKHEAD_SINK
	call W3_SetAnim
	set_byte D2_TIMER, KROCKHEAD_TIME
	set_state W3_KrockheadSinks
	jr W3_KrockheadFloat

.stay:
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	jr nz, W3_KrockheadFloat
	call Random
	cp 4
	jr nc, W3_KrockheadFloat
	ld de, OBJGFX_KROCKHEAD_BLINK
	call W3_SetAnim
	field OBJ_ANIM_FLAGS
	set 7, [hl]
W3_KrockheadFloat:
	rst_farcall Platform_Register
	jp W3_Draw

W3_KrockheadSinks::
	call W3_Timer
	jr z, .hide
	cp KROCKHEAD_TIME / 2
	jr nc, W3_KrockheadFloat
	jp W3_Draw

.hide:
	field OBJ_FLAGS
	res 4, [hl]
	set_state W3_KrockheadHidden
	jp NextObject


; ---------------------------------------------------------------------------
; Kloak: a flying cloak. Shows itself with a puff, then goes through its list:
; hovers, throws things, flies off. D2_A = the next step, D2_B = the list.
; GBA: Kloak_NextStep and the states it starts, Kloak_ThrowObject, the paths at
; 0x087FD5EC; the things: classes 153 to 159.
DEF KLOAK_HELD EQU $38 ; (word) the slot of the thing in its hand, 0: none
DEF KLOAK_WAY  EQU $2e ; (word) X where a glide ends

DEF KLOAK_BANANAS    EQU 1
DEF KLOAK_ZINGER_AIR EQU 2 ; a Zinger where it is as high as Kloak again
DEF KLOAK_ZINGER     EQU 3 ; or where it lands
DEF KLOAK_ROLLER     EQU 4 ; a barrel that rolls on
DEF KLOAK_SPINY      EQU 5
DEF KLOAK_CLICKCLACK EQU 6
DEF KLOAK_CANNONBALL EQU 7 ; chests
DEF KLOAK_BALLOON    EQU 8
DEF KLOAK_KABOOM     EQU 9

; steps: number, value
DEF KLOAK_IDLE       EQU 0  ; frames
DEF KLOAK_THROW      EQU 2  ; KLOAK_*, 0: a barrel
DEF KLOAK_GLIDE      EQU 4  ; pixels / 4
DEF KLOAK_TURN       EQU 6
DEF KLOAK_GONE       EQU 8  ; does not come back when the place is seen again
DEF KLOAK_LEAVEX     EQU 10
DEF KLOAK_LEAVEUP    EQU 12
DEF KLOAK_LEAVEDOWN  EQU 14
DEF KLOAK_AGAIN      EQU 16 ; from the start of the list
DEF KLOAK_GLIDEUP    EQU 18 ; pixels until it slows down, as many more until it stands
DEF KLOAK_GLIDEDOWN  EQU 20

W3_KloakPath0::
	db KLOAK_IDLE, 60, KLOAK_THROW, 0, KLOAK_IDLE, 60, KLOAK_THROW, 0, KLOAK_IDLE, 60
	db KLOAK_THROW, KLOAK_BANANAS, KLOAK_GONE, 0, KLOAK_IDLE, 60, KLOAK_LEAVEX, 0
W3_KloakPath1::
	db KLOAK_IDLE, 60, KLOAK_THROW, 0, KLOAK_IDLE, 60, KLOAK_LEAVEUP, 0
W3_KloakPath2::
	db KLOAK_IDLE, 10, KLOAK_THROW, 0, KLOAK_AGAIN, 0
W3_KloakPath3::
	db KLOAK_IDLE, 60, KLOAK_THROW, KLOAK_ZINGER, KLOAK_GONE, 0, KLOAK_IDLE, 1, KLOAK_LEAVEDOWN, 0
W3_KloakPath4::
	db KLOAK_IDLE, 30, KLOAK_THROW, KLOAK_BANANAS, KLOAK_GONE, 0, KLOAK_IDLE, 20
	db KLOAK_THROW, KLOAK_ZINGER_AIR, KLOAK_IDLE, 1, KLOAK_LEAVEX, 0
W3_KloakPath5::
	db KLOAK_IDLE, 30, KLOAK_THROW, KLOAK_ROLLER, KLOAK_IDLE, 30, KLOAK_THROW, KLOAK_ROLLER
	db KLOAK_IDLE, 30, KLOAK_THROW, KLOAK_ROLLER, KLOAK_IDLE, 30, KLOAK_GLIDE, 700 / 4, KLOAK_TURN, 0
	db KLOAK_THROW, KLOAK_CANNONBALL, KLOAK_GONE, 0, KLOAK_IDLE, 30, KLOAK_LEAVEDOWN, 0
W3_KloakPath6::
	db KLOAK_IDLE, 30, KLOAK_THROW, KLOAK_CLICKCLACK, KLOAK_IDLE, 30, KLOAK_LEAVEX, 0
W3_KloakPath7::
	db KLOAK_IDLE, 30, KLOAK_THROW, KLOAK_CLICKCLACK, KLOAK_IDLE, 30, KLOAK_THROW, KLOAK_CLICKCLACK
	db KLOAK_IDLE, 30, KLOAK_GLIDE, 160 / 4, KLOAK_TURN, 0, KLOAK_THROW, KLOAK_BALLOON
	db KLOAK_GONE, 0, KLOAK_IDLE, 30, KLOAK_LEAVEUP, 0
W3_KloakPath8::
	db KLOAK_IDLE, 30, KLOAK_THROW, KLOAK_ROLLER, KLOAK_IDLE, 30, KLOAK_THROW, KLOAK_ROLLER
	db KLOAK_IDLE, 30, KLOAK_THROW, KLOAK_ZINGER, KLOAK_GONE, 0, KLOAK_IDLE, 30, KLOAK_LEAVEX, 0
W3_KloakPath9::
	db KLOAK_IDLE, 30, KLOAK_THROW, KLOAK_ROLLER, KLOAK_IDLE, 30, KLOAK_THROW, KLOAK_ROLLER
	db KLOAK_IDLE, 30, KLOAK_THROW, KLOAK_ROLLER, KLOAK_IDLE, 30
	db KLOAK_THROW, KLOAK_ZINGER_AIR, KLOAK_GONE, 0, KLOAK_IDLE, 30, KLOAK_LEAVEUP, 0

; Ghostly Grove's
W3_KloakPath10::
	db KLOAK_IDLE, 90, KLOAK_GLIDEDOWN, 40, KLOAK_THROW, KLOAK_BANANAS, KLOAK_GONE, 0, KLOAK_IDLE, 30
	db KLOAK_GLIDEUP, 40, KLOAK_IDLE, 120, KLOAK_GLIDEDOWN, 40, KLOAK_THROW, KLOAK_BALLOON, KLOAK_IDLE, 30
	db KLOAK_GLIDEUP, 40, KLOAK_IDLE, 120, KLOAK_GLIDEDOWN, 40, KLOAK_THROW, KLOAK_BALLOON, KLOAK_IDLE, 30, KLOAK_LEAVEUP, 0
W3_KloakPath11::
	db KLOAK_IDLE, 30, KLOAK_THROW, 0, KLOAK_GONE, 0, KLOAK_IDLE, 30, KLOAK_GLIDE, 80 / 4, KLOAK_TURN, 0
	db KLOAK_THROW, 0, KLOAK_IDLE, 20, KLOAK_GLIDE, 80 / 4, KLOAK_TURN, 0
	db KLOAK_THROW, KLOAK_BANANAS, KLOAK_IDLE, 30, KLOAK_LEAVEUP, 0
W3_KloakPath12::
	db KLOAK_IDLE, 30, KLOAK_THROW, KLOAK_SPINY, KLOAK_IDLE, 30, KLOAK_LEAVEUP, 0
W3_KloakPath13::
	db KLOAK_IDLE, 10, KLOAK_THROW, KLOAK_ROLLER, KLOAK_IDLE, 10, KLOAK_LEAVEUP, 0
W3_KloakPath14::
	db KLOAK_IDLE, 10, KLOAK_THROW, KLOAK_KABOOM, KLOAK_GONE, 0, KLOAK_IDLE, 10, KLOAK_LEAVEUP, 0

; Waits unseen until its place is in view: the GBA's screen is larger.
W3_Kloak::
	far_call Dkc2_IsOnScreen
	jr nc, .leave
	field OBJ_FLAGS
	set 4, [hl]
	set_byte OBJ_COLLISION, $04
	ld de, 0
	call W3_SpawnPuff
	field D2_A
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field D2_B
	ld a, e
	ld [hli], a
	ld [hl], d
	call W3_KloakNextStep
	jp W3_Draw

.leave:
	call DespawnIfOutOfRange
	jp NextObject

W3_KloakNextStep:
	field D2_A
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld a, [de]
	inc de
	cp KLOAK_AGAIN
	jr nz, .got_step
	field D2_B
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld a, [de]
	inc de
.got_step:
	push af
	ld a, [de]
	inc de
	ldh [hTempX], a
	field D2_A
	ld a, e
	ld [hli], a
	ld [hl], d
	pop af
	add a, LOW(.starts)
	ld l, a
	adc a, HIGH(.starts)
	sub l
	ld h, a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ldh a, [hTempX]
	jp hl ; a = the value

.starts:
	dw .idle, .throw, .glide, .turn, .gone, .leave_x, .leave_up, .leave_down, .idle, .glide_up, .glide_down

.idle:
	field D2_TIMER
	ld [hl], a
	set_state W3_KloakIdle
	ret

.throw:
	field D2_THROW
	ld [hl], a
	set_byte D2_TIMER, 17 * 4 ; pictures
	ld de, OBJGFX_KLOAK_THROW
	call W3_SetAnim
	set_state W3_KloakThrow
	ret

.glide:
	; the pixels, to the side it faces
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	ld d, h
	ld e, l
	call W3_SpeedForward
	field OBJ_X
	ld a, [hli]
	add a, e
	ld e, a
	ld a, [hl]
	adc a, d
	ld d, a
	field KLOAK_WAY
	ld a, e
	ld [hli], a
	ld [hl], d
	ld de, $0290
	call W3_SpeedForward
	call W3_SetTargetXVel
	set_state W3_KloakGlide
	ret

.turn:
	ld de, OBJGFX_KLOAK_TURN
	call W3_SetAnim
	set_byte D2_TIMER, 4 * 6 + 1
	set_state W3_KloakIdle
	ret

.gone:
	call MarkObjectSpawnDone
	jp W3_KloakNextStep

.leave_x:
	ld de, $0200
	call W3_SpeedForward
	call W3_SetTargetXVel
	jr .leave

.leave_up:
	ld de, -$0200
	jr .leave_y

.leave_down:
	ld de, $0200
.leave_y:
	field OBJ_TARGET_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
.leave:
	set_state W3_KloakLeaves
	ret

.glide_up:
	cpl
	inc a
	ld e, a
	ld d, $ff
	jr .glide_y

.glide_down:
	ld e, a
	ld d, 0
.glide_y:
	field OBJ_Y
	ld a, [hli]
	add a, e
	ld e, a
	ld a, [hl]
	adc a, d
	bit 7, d
	ld d, a
	field KLOAK_WAY
	ld a, e
	ld [hli], a
	ld [hl], d
	ld de, $0200
	jr z, .got_way_y
	ld de, -$0200
.got_way_y:
	field OBJ_TARGET_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	set_state W3_KloakGlideY
	ret

W3_KloakIdle::
	call W3_Timer
	call z, W3_KloakNextStep
	jp W3_Draw

W3_KloakLeaves::
	call UpdateVelocity
	call ApplyVelocity
	jp W3_Draw

W3_KloakGlide::
	call UpdateVelocity
	call ApplyVelocity
	; there?
	field KLOAK_WAY
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_X
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	rra
	rra
	xor $20 ; bit 5: X is not less
	field OBJ_OAM_ATTR
	xor [hl]
	and $20
	jp z, W3_Draw
	ld de, 0
	call W3_SetTargetXVel
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	call z, W3_KloakNextStep
	jp W3_Draw

W3_KloakGlideY::
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_YVEL
	ld a, [hli]
	or [hl]
	jr z, .stands
	field KLOAK_WAY
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_Y
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	field OBJ_YVEL + 1
	xor [hl]
	rlca
	jp c, W3_Draw ; not yet there: above it on the way down, below it on the way up
	set_word OBJ_TARGET_YVEL, 0
	jp W3_Draw

.stands:
	call W3_KloakNextStep
	jp W3_Draw

; Four frames for a picture. The thing appears with the fifth in its hand behind
; it, goes with the hand and leaves it with the twelfth.
W3_KloakThrow::
	call W3_Timer
	jr nz, .in_throw
	call W3_KloakNextStep
	jp W3_Draw

.in_throw:
	cp (17 - 4) * 4
	jp z, .take
	jp nc, W3_Draw
	cp (17 - 11) * 4
	jp z, .let_go
	jp c, W3_Draw
	; 51 to 25
	ld e, a
	and $03
	jp nz, W3_Draw
	; a picture later: the hand has moved
	ld a, (17 - 5) * 4
	sub e
	rrca ; two bytes for four frames
	add a, LOW(.moves)
	ld e, a
	adc a, HIGH(.moves)
	sub e
	ld d, a
	call .get_held
	jp nc, .end
	ld a, [de]
	inc de
	call W3_Mirror
	field OBJ_X
	call W3_AddSigned
	ld a, [de]
	field OBJ_Y
	call W3_AddSigned
.end:
	pop bc
	jp W3_Draw

.moves: ; X and Y less those of the picture before
	db -1, 3, 0, 3, 1, -1, 0, -5, 2, -10, 9, -7

; On the stack: bc. bc = the thing in its hand. Carry = it is there.
.get_held:
	pop hl
	push bc
	push hl
	field KLOAK_HELD
	ld a, [hli]
	ld b, [hl]
	ld c, a
	or b
	ret z
	field OBJ_HANDLER
	ld a, [hli]
	cp LOW(W3_KloakHeld)
	jr nz, .lost
	ld a, [hl]
	cp HIGH(W3_KloakHeld)
	scf
	ret z
.lost:
	or a
	ret

.take:
	push bc
	field D2_THROW
	ld a, [hl]
	ld e, a
	add a, a
	add a, e
	add a, LOW(.things)
	ld l, a
	adc a, HIGH(.things)
	sub l
	ld h, a
	ld a, [hli]
	ld d, [hl]
	ld e, a
	inc hl
	ld a, [hl]
	ld h, d
	ld l, e
	ld de, LOW(-17) << 8 | LOW(-24)
	call W3_Spawn
	jr c, .none
	; its number and the height
	pop de
	ld hl, wObjects + D2_THROW
	add hl, de
	ld a, [hl]
	push de
	field THROWN_KIND
	ld [hl], a
	pop de
	push de
	ld hl, wObjects + OBJ_Y
	add hl, de
	ld a, [hli]
	ld d, [hl]
	field THROWN_FROM
	ld [hli], a
	ld [hl], d
	ld hl, ObjInit_KloakHeld
	call ApplyObjInit
	pop de
	ld hl, wObjects + KLOAK_HELD
	add hl, de
	ld a, c
	ld [hli], a
	ld [hl], b
	push de
.none:
	pop bc
	jp W3_Draw

.let_go:
	call .get_held
	jr nc, .end
	ld hl, ObjInit_KloakThrown
	call ApplyObjInit
	ld de, $01c0
	call W3_SpeedForward
	call W3_SetXVel
	; the barrels hurt
	field THROWN_KIND
	ld a, [hl]
	or a
	jr z, .barrel
	cp KLOAK_ROLLER
	jr nz, .no_barrel
.barrel:
	set_byte OBJ_COLLISION, $04
.no_barrel:
	pop bc
	push bc
	field KLOAK_HELD
	xor a
	ld [hli], a
	ld [hl], a
	ld a, OBJGFX_SFX_SLASH
	ld [wSFXQueue + OBJGFX_SFX_SLASH_CH], a
	jp .end

MACRO kloak_thing ; list
	dw \1
	db BANK(\1)
ENDM
.things:
	kloak_thing ObjInit_KloakBarrel
	kloak_thing ObjInit_BananaBunch_6
	kloak_thing Init_Zinger
	kloak_thing Init_Zinger
	kloak_thing ObjInit_KloakBarrel
	kloak_thing Init_Spiny
	kloak_thing Init_ClickClack
	kloak_thing Init_KloakChestCannonball
	kloak_thing Init_KloakChestBalloon
	kloak_thing Init_Kaboom

; Fields of the things while they are held and fly
DEF THROWN_KIND EQU $3a
DEF THROWN_FROM EQU $38 ; (word) Kloak's Y

ObjInit_KloakHeld:
	obj_handler W3_KloakHeld
	obj_byte OBJ_COLLISION, $00
	obj_byte D2_TIMER, 40 ; in its hand for 28 frames; longer: Kloak is gone
	obj_end

ObjInit_KloakThrown:
	obj_handler W3_KloakThrown
	obj_word OBJ_XACCEL, $0100
	obj_word OBJ_YVEL, -$0200
	obj_word OBJ_YACCEL, $0032
	obj_word OBJ_TARGET_YVEL, $0400
	obj_end

ObjInit_KloakBarrel:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_LAYER, $01
	obj_touch W3_TouchKloakBarrel
	obj_byte OBJ_HITBOX, HITBOX_DKC2_KANNONSHOT
	obj_word OBJ_ANIM, OBJGFX_KANNONBARREL_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_KANNONBARREL_PAL
	obj_end

W3_KloakHeld::
	call W3_Timer
	jr z, .gone
	call AnimateObject
	jp NextObject

.gone:
	call DeleteObject
	jp NextObject

W3_KloakThrown::
	rst_farcall Dkc2_MoveOnTerrain
	field OBJ_CONTACT
	ld e, [hl]
	field THROWN_KIND
	ld a, [hl]
	or a
	jr z, .barrel
	cp KLOAK_ROLLER
	jr z, .roller
	cp KLOAK_ZINGER_AIR + 1
	jr c, .until_height
	bit 0, e
	jp z, W3_Draw
	cp KLOAK_ZINGER
	jr z, .becomes_zinger
	cp KLOAK_CLICKCLACK
	jr z, .becomes_clickclack
	cp KLOAK_SPINY
	jr z, .becomes_clickclack ; walks as well
	cp KLOAK_KABOOM
	ld hl, ObjInit_KloakThing_Kaboom
	jr z, .becomes
	; a chest
	ld hl, ObjInit_KloakThing_Chest
	jr .becomes

.becomes_clickclack:
	ld hl, ObjInit_KloakThing_ClickClack
	call ApplyObjInit
	ld de, $0100
	call W3_SpeedForward
	call W3_SetTargetXVel
	jp W3_Draw

.barrel:
	ld a, e
	and $03
	jp z, W3_Draw
	call W3_BreakKloakBarrel
	jp NextObject

.roller:
	bit 1, e
	jr nz, .broken
	bit 0, e
	jp z, W3_Draw
	set_byte OBJ_YACCEL, $5a
	jp W3_Draw

.broken:
	call W3_BreakKloakBarrel
	jp NextObject

.until_height:
	; falling, and as low as Kloak?
	field OBJ_YVEL + 1
	bit 7, [hl]
	jp nz, W3_Draw
	field THROWN_FROM
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_Y
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	jp c, W3_Draw
	field THROWN_KIND
	ld a, [hl]
	cp KLOAK_BANANAS
	ld hl, ObjInit_KloakThing_Bananas
	jr z, .becomes
.becomes_zinger:
	ld hl, ObjInit_KloakThing_Zinger
.becomes:
	call ApplyObjInit
	jp W3_Draw

ObjInit_KloakThing: ; stays there
	obj_word OBJ_XVEL, 0
	obj_word OBJ_YVEL, 0
	obj_word OBJ_TARGET_XVEL, 0
	obj_word OBJ_TARGET_YVEL, 0
	obj_word THROWN_FROM, 0
	obj_byte THROWN_KIND, 0
	obj_byte D2_TIMER, 0
	obj_end

ObjInit_KloakThing_Bananas:
	obj_include ObjInit_KloakThing
	obj_handler Obj_AnimateAndDespawn
	obj_byte OBJ_COLLISION, $02
	obj_byte BUNCH_COUNT, 10
	obj_end

ObjInit_KloakThing_Zinger:
	obj_include ObjInit_KloakThing
	obj_handler Dkc2_FlyerFacingPlayer
	obj_byte OBJ_COLLISION, $04
	obj_end

ObjInit_KloakThing_ClickClack:
	obj_include ObjInit_KloakThing
	obj_handler Dkc2_Walker
	obj_word OBJ_XACCEL, $0030
	obj_word OBJ_YACCEL, $0080
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_word D2_A, $0100
	obj_byte OBJ_COLLISION, $04
	obj_end

ObjInit_KloakThing_Kaboom: ; in his barrel
	obj_include ObjInit_KloakThing
	obj_handler Dkc2_KlobberBarrel
	obj_word OBJ_XACCEL, $0030
	obj_word OBJ_YACCEL, $0080
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_byte D2_TIMER, 1
	obj_byte OBJ_COLLISION, $08
	obj_end

ObjInit_KloakThing_Chest:
	obj_include ObjInit_KloakThing
	obj_handler Dkc2_ThrowableIdle
	obj_word OBJ_YACCEL, $0028
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_byte OBJ_COLLISION, $08
	obj_end

W3_BreakKloakBarrel:
	rst_farcall SpawnBarrelDebris
	ld a, OBJGFX_SFX_EGG_BREAKS
	ld [wSFXQueue + 3], a
	jp DeleteObject

; Hurts, and breaks in any case.
W3_TouchKloakBarrel::
	far_call Dkc2_IsHitForSure
	jr nz, .hit
	rst_farcall HurtPlayer
	jr W3_BreakKloakBarrel

.hit:
	rst_farcall Dkc2_UseUpObject
	jr W3_BreakKloakBarrel

; Like the other soft enemies; what it holds is gone with it.
W3_TouchKloak::
	rst_farcall Dkc2_TouchSoftEnemy
	field OBJ_COLLISION
	ld a, [hl]
	or a
	ret nz
	field KLOAK_HELD
	ld a, [hli]
	ld d, [hl]
	ld e, a
	or d
	ret z
	push bc
	ld b, d
	ld c, e
	field OBJ_HANDLER
	ld a, [hli]
	cp LOW(W3_KloakHeld)
	jr nz, .not_there
	ld a, [hl]
	cp HIGH(W3_KloakHeld)
	call z, DeleteObject
.not_there:
	pop bc
	ret


; ---------------------------------------------------------------------------
; Barrel that turns as the player wants: DKC1's barrel cannon, but LEFT and
; RIGHT turn it and it shoots after CANNON_LIMIT seconds. The number above it
; (dkc2/objects_items.asm, CANNON_OPTIONS bit 2) says how many are left.
; CANNON_AIM: high nibble as for the others, low nibble = its launch speed /
; $100. GBA: RotatableBarrel_StateLoaded...
DEF CANNON_TICKS EQU $22 ; frames left of this second
DEF CANNON_SPIN  EQU $24 ; how it goes on turning until it points to an eighth, + bit 0: then it shoots
DEF BARREL_TURNS EQU 4   ; per frame, a 16th of a turn is $10

W3_TouchTurnBarrel::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	rst_farcall Dkc2_EnterCannon
	field CANNON_LIMIT
	ld a, [hl]
	field CANNON_SECONDS
	ld [hl], a
	set_byte CANNON_TICKS, 60
	set_byte CANNON_SPIN, 0
	; it may still have been on its way back from the last shot: by other steps than BARREL_TURNS
	field OBJ_ANIM_WORD
	ld a, [hl]
	and -BARREL_TURNS & $ff
	ld [hl], a
	field CANNON_OPTIONS
	bit 1, [hl]
	jr z, .stays
	set 0, [hl] ; from now on it moves when it is empty too
.stays:
	set_state W3_TurnBarrel
	ret

W3_TurnBarrel::
	field CANNON_OPTIONS
	bit 1, [hl]
	jr z, .no_move
	rst_farcall BarrelCannon_Move
.no_move:
	field CANNON_OPTIONS
	bit 2, [hl]
	jr nz, .rides
	rst_farcall W7_RideBarrel
	jp nz, NextObject
.rides:
	field CANNON_SPIN
	bit 0, [hl]
	jr nz, .turn_on ; about to shoot
	ldh a, [hJoyHeld]
	bit 5, a
	ld d, -BARREL_TURNS
	jr nz, .turn
	bit 4, a
	ld d, BARREL_TURNS
	jr z, .turn_on
.turn:
	ld [hl], d
	jr .got_spin

.turn_on:
	; no button: on to the next eighth
	ld a, [hl]
	and ~$01
	ld d, a
	field OBJ_ANIM_WORD
	ld a, [hl]
	and $1f
	jr z, .no_spin
	ld a, d
	or a
	jr nz, .got_spin
	ld d, BARREL_TURNS
.got_spin:
	field OBJ_ANIM_WORD
	ld a, [hl]
	add a, d
	ld [hl], a
.no_spin:
	rst_farcall Dkc2_SetCannonFrame
	field CANNON_SPIN
	bit 0, [hl]
	jr nz, .check_aim
	field CANNON_OPTIONS
	bit 2, [hl]
	jr z, .check_button ; it has no time
	field CANNON_TICKS
	dec [hl]
	jr nz, .check_button
	ld [hl], 60
	ld a, OBJGFX_SFX_TICK
	ld [wSFXQueue + OBJGFX_SFX_TICK_CH], a
	field CANNON_SECONDS
	dec [hl]
	jr z, .shoot
.check_button:
	ldh a, [hJoyPressed]
	bit 0, a
	jp z, NextObject
.shoot:
	field CANNON_SPIN
	set 0, [hl]
.check_aim:
	field OBJ_ANIM_WORD
	ld a, [hl]
	and $1f
	jp nz, NextObject
	field CANNON_LIMIT
	ld a, [hl]
	field CANNON_SECONDS
	ld [hl], a
; BarrelCannon_Fire is to shoot from the direction the barrel has now.
W3_FireBarrel:
	; it gives both axes the whole speed at 45 degrees
	field CANNON_AIM
	ld a, [hl]
	and $0f
	ld d, a
	ld e, 0
	field OBJ_ANIM_WORD
	bit 5, [hl]
	jr z, .got_speed
	; * $b5 / $100
	ld hl, 0
	ld a, d
	ld de, $00b5
.add:
	add hl, de
	dec a
	jr nz, .add
	ld d, h
	ld e, l
.got_speed:
	field CANNON_LAUNCH_SPEED
	ld a, e
	ld [hli], a
	ld [hl], d
	set_byte OBJ_ANIM_WORD + 1, 1
	set_state BarrelCannon_Fire
	jp NextObject

; ---------------------------------------------------------------------------
; Barrel cannon that turns with a Kong inside, to and fro between two
; directions or on and on, and rests at every eighth that points aslant.
; CANNON_ARC = its ends in 16ths, the way between them goes clockwise from the
; high nibble to the low one; CANNON_OPTIONS bit 5: no ends. CANNON_SPIN = its
; speed (signed), CANNON_REST = frames it rests. CANNON_AIM as above.
; GBA: Barrel32_UpdateAim, BarrelCannon_RotateBetween.
DEF CANNON_ARC  EQU $23
DEF CANNON_REST EQU $25

W3_TouchSpinBarrel::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	rst_farcall Dkc2_EnterCannon
	set_byte CANNON_TICKS, 0
	field CANNON_AIM
	ld a, [hl]
	and $f0
	field OBJ_ANIM_WORD
	ld [hl], a
	set_state W3_SpinBarrel
	ret

W3_SpinBarrel::
	field CANNON_TICKS
	ld a, [hl]
	or a
	jr z, .turn
	dec [hl]
	jr .draw

.turn:
	field CANNON_SPIN
	ld e, [hl]
	field OBJ_ANIM_WORD
	ld a, [hl]
	ld d, a
	add a, e
	ld [hl], a
	xor d
	and $f0
	jr z, .draw
	; at the next 16th
	ld a, [hl]
	swap a
	and $0f
	ld d, a
	field CANNON_OPTIONS
	bit 5, [hl]
	jr nz, .no_ends
	field CANNON_ARC
	ld a, [hl]
	bit 7, e
	jr nz, .back
	inc a ; one further than the end
	xor d
	and $0f
	jr nz, .no_ends
	ld a, d
	dec a
	swap a
	and $f0
	or $0f
	jr .turn_round

.back:
	swap a
	dec a
	xor d
	and $0f
	jr nz, .no_ends
	ld a, d
	inc a
	swap a
	and $f0
.turn_round:
	field OBJ_ANIM_WORD
	ld [hl], a
	field CANNON_SPIN
	xor a
	sub [hl]
	ld [hl], a
	jr .draw

.no_ends:
	ld a, d
	and $03
	cp 2 ; 2, 6, 10, 14
	jr nz, .draw
	field CANNON_REST
	ld a, [hl]
	field CANNON_TICKS
	ld [hl], a
.draw:
	rst_farcall Dkc2_SetCannonFrame
	ldh a, [hJoyPressed]
	bit 0, a
	jp z, NextObject
	field OBJ_ANIM_WORD
	ld a, [hl]
	add a, $10
	and $e0
	ld [hl], a
	jp W3_FireBarrel

; ---------------------------------------------------------------------------
; Snapjaw, who follows the Kongs under the slime all the way up Slime Climb. He
; swims to and fro below them, faster while they are in it, and stays 40 pixels
; under its surface. Nothing defeats him. In Clapper's Cavern: W6_Snapjaw.
; GBA: WaterArea_SpawnLockjaw, class 124.
DEF SNAPJAW_BELOW EQU 144 + 20 ; as far below the top of the picture, at most
DEF SNAPJAW_DEPTH EQU 40

; At the start of a level.
W3_SpawnSnapjaw::
	ld a, [wLevel]
	cp $0a
	ret nz
	ld a, [wBonusRoom]
	or a
	ret nz
	push bc
	call AllocObject
	jr c, .none
	ld hl, .init
	call InitObject
	ld a, [wPlayer + OBJ_X]
	field OBJ_X
	ld [hli], a
	ld a, [wPlayer + OBJ_X + 1]
	ld [hl], a
	set_word OBJ_Y, 32000 ; the first frame moves him up
.none:
	pop bc
	ret

.init:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_word OBJ_XACCEL, $0010
	obj_word OBJ_XVEL, $0200
	obj_word OBJ_TARGET_XVEL, $0200
	obj_handler W3_Snapjaw
	obj_touch Dkc2_TouchRedZinger
	obj_byte OBJ_HITBOX, OBJGFX_LOCKJAW_BOX
	obj_byte OBJ_PALETTE, OBJGFX_LOCKJAW_PAL
	obj_byte D2_CLASS, D2CLASS_LOCKJAW
	obj_word OBJ_ANIM, OBJGFX_LOCKJAW_WALK
	obj_end

W3_Snapjaw::
	call W3_SnapjawSwims
	jp NextObject

W3_SnapjawSwims::
	; in the slime: faster. Carry = the player is above it.
	ld hl, wWaterY
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	inc l
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, [hl]
	rlca
	ld de, $0300
	ld a, $20
	jr nc, .got_speed
	ld de, $0200
	ld a, $10
.got_speed:
	field OBJ_XACCEL
	ld [hl], a
	; turns 16 pixels behind the player
	push de
	ld de, wPlayer + OBJ_X
	field OBJ_X
	call W3_GetWay
	field OBJ_TARGET_XVEL + 1
	bit 7, [hl]
	jr nz, .goes_left
	ld hl, 16
	add hl, de
	bit 7, h
	pop de
	jr z, .got_way
	jr .to_the_left

.goes_left:
	ld hl, -17
	add hl, de
	bit 7, h
	pop de
	jr z, .got_way
.to_the_left:
	call W3_Negate
.got_way:
	call W3_SetTargetXVel
	; up or down to the player, 2 pixels a frame
	ld de, wPlayer + OBJ_Y
	field OBJ_Y
	call W3_GetWay
	bit 7, d
	ld a, d
	jr nz, .up
	or a
	jr nz, .go_down
	ld a, e
	cp 4
	jr c, .check_limits
.go_down:
	ld a, 2
	jr .move_y

.up:
	inc a
	jr nz, .go_up
	ld a, e
	cp $fd
	jr nc, .check_limits
.go_up:
	ld a, -2
.move_y:
	field OBJ_Y
	call W3_AddSigned
.check_limits:
	ld hl, hCameraY
	ld de, SNAPJAW_BELOW
	call .get_limit
	jr nc, .not_too_low
	call .set_y
.not_too_low:
	ld hl, wWaterY
	ld de, SNAPJAW_DEPTH
	call .get_limit
	call nc, .set_y
	call UpdateVelocity
	call ApplyVelocity
	rst_farcall Dkc2_FaceMovement
	jp AnimateObject

; de = de + word [hl]; carry = that is above the object
.get_limit:
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	ld d, h
	ld e, l
	field OBJ_Y
	ld a, e
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	; the sign of the difference
	rlca
	ret

.set_y:
	field OBJ_Y
	ld a, e
	ld [hli], a
	ld [hl], d
	ret
