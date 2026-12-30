; Donkey Kong Country 2: what World 5, Gloomy Gulch, has besides the worlds before it.
INCLUDE "include/common.inc"
INCLUDE "dkc2/levels.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/objects_cart.inc"
INCLUDE "dkc2/kongs_consts.inc"

SECTION "DKC2 World 5 lists bank number", ROMX[$4000], BANK[$c3]
	db $c3 ; rst_farcall restores the bank from here

SECTION "DKC2 level objects of World 5", ROMX, BANK[$c3]
INCLUDE "build/gen/objects/lists_5.inc"

; What the objects' records point to (record 253 of the rooms), with a copy of the bananas' code
SECTION "DKC2 World 5 lists", ROMX, BANK[$c3]
INCLUDE "build/gen/objects/more_5.inc"

DEF BANANAS EQUS "Dkc2_Bananas_World5"
INCLUDE "dkc2/objects_bananas.inc"
PURGE BANANAS

SECTION "DKC2 World 5 objects", ROMX, BANK[$c2]

DEF OBJ_LIB EQUS "W5"
INCLUDE "dkc2/objects_helpers.inc"

; ---------------------------------------------------------------------------
; Ropes of ghosts: they appear, hold a Kong for a while, blink and are gone again.
; The object is at the top of its rope. GBA: GhostRope_*, Diddy_StateClimbGhostRope.

DEF GHOST_PHASE EQU $2e
DEF GHOST_DELAY EQU $30 ; frames until it can be caught again

; phases
RSRESET
DEF GHOST_HIDDEN  RB 1
DEF GHOST_COMES   RB 1
DEF GHOST_HOLDS   RB 1
DEF GHOST_BLINKS  RB 1
DEF GHOST_GOES    RB 1

DEF GHOST_FADE_FRAMES  EQU 32 ; 8 pictures
DEF GHOST_BLINK_FRAMES EQU 45
DEF GHOST_LENGTH EQU 96
DEF GHOST_REACH  EQU 10 ; so far beside it he still catches it

W5_GhostRope::
	field GHOST_DELAY
	ld a, [hl]
	or a
	jr z, .no_delay
	dec [hl]
.no_delay:
	field GHOST_TIMER
	ld a, [hl]
	or a
	jr z, .next_phase
	dec [hl]
	jr nz, .show
.next_phase:
	field GHOST_PHASE
	ld a, [hl]
	inc a
	cp GHOST_GOES + 1
	jr c, .got_phase
	xor a
.got_phase:
	ld [hli], a
	call W5_GhostPhaseTime
	ld [hl], a
	field GHOST_PHASE
	ld a, [hl]
	cp GHOST_GOES
	jr z, .lets_go
	cp GHOST_COMES
	call z, W5_GhostSound
	jr .show

.lets_go: ; Player_OnRope lets him fall when he is below the end
	set_word ROPE_BOTTOM, -1
.show:
	call W5_GhostPicture
	; does the Kong catch it?
	field GHOST_PHASE
	ld a, [hl]
	cp GHOST_HOLDS
	jr z, .solid
	cp GHOST_BLINKS
	jr nz, .done
.solid:
	call W5_IsGhostCaught
	jr nc, .done
	set_word ROPE_BOTTOM, GHOST_LENGTH - 12 ; as ROPE_END in dkc2/objects_ropes.asm
	call W5_PlayerAboveEnd
	rst_farcall Player_GrabRope
.done:
	call DespawnIfOutOfRange
	jp NextObject

; a = frames of phase a. hl is kept
W5_GhostPhaseTime:
	push hl
	ld e, a
	field GHOST_HIDES
	ld a, e
	or a ; GHOST_HIDDEN
	jr z, .own
	inc hl ; GHOST_HOLDS_FOR
	cp GHOST_HOLDS
	jr z, .own
	cp GHOST_BLINKS
	ld a, GHOST_BLINK_FRAMES
	jr z, .got_time
	ld a, GHOST_FADE_FRAMES
.got_time:
	pop hl
	ret

.own:
	ld a, [hl]
	pop hl
	ret

; OBJ_FRAME for the phase and the time that is left; none while it is hidden
W5_GhostPicture:
	field GHOST_TIMER
	ld a, [hld]
	ld e, a
	ld a, [hl]
	or a
	jr z, .none
	dec a
	jr z, .comes
	dec a
	ld d, 9
	jr z, .got_picture
	dec a
	jr z, .blinks
	; goes: 7 to 0
	ld a, e
	jr .fade

.comes:
	ld a, GHOST_FADE_FRAMES - 1
	sub e
.fade:
	srl a
	srl a
	and $07
	ld d, a
	jr .got_picture

.blinks: ; the last picture is the bright one
	ld hl, .blink
	ld d, 9
.next_blink:
	ld a, [hli]
	or a
	jr z, .got_picture
	cp e
	jr c, .got_picture
	ld a, d
	xor 8 ^ 9
	ld d, a
	jr .next_blink

.got_picture:
	ld a, d
	add a, a
	add a, LOW(.pictures)
	ld l, a
	adc a, HIGH(.pictures)
	sub l
	ld h, a
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_FRAME
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_FLAGS
	set 4, [hl]
	ret

.none:
	field OBJ_FLAGS
	res 4, [hl]
	ret

.pictures:
FOR I, 1, 9
	dw Frame_Dkc2_GhostRope_Appear_{d:I}
ENDR
	dw Frame_Dkc2_GhostRope_Solid_1, Frame_Dkc2_GhostRope_Solid_2

; frames left when it changes between dark and bright: at 0, 6, 12, 18, 24, 27... on the GBA
.blink:
	db 45, 39, 33, 27, 21, 18, 15, 12, 9, 6, 3, 0

; He has jumped off rope bc: Rope_Released, which stops for a while, is not for this one
W5_GhostRopeLeft::
	ld hl, wPlayer + PLAYER_HELD_OBJECT
	ld a, [hli]
	ld h, [hl]
	ld l, a
	push bc
	ld b, h
	ld c, l
	field OBJ_KIND
	ld a, [hl]
	cp KIND_GHOSTROPE
	jr nz, .done
	set_state W5_GhostRope
	set_byte GHOST_DELAY, 20
.done:
	pop bc
	ret

; Carry = the Kong can hold on to rope bc and is where he can
W5_IsGhostCaught:
	field GHOST_DELAY
	ld a, [hl]
	or a
	ret nz
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	ld hl, wPlayer + PLAYER_ANIMAL
	or [hl]
	ret nz
	ld a, [wPlayer + OBJ_COLLISION]
	rrca
	ret nc
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ccf
	ret nc ; on the ground
	field OBJ_X
	ld de, wPlayer + OBJ_X
	call W5_Distance
	ret nc
	cp GHOST_REACH
	ret nc
	; Y less that of the top
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	inc hl
	ld e, a
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, [hl]
	ccf
	ret nc
	or a
	ret nz
	ld a, e
	cp GHOST_LENGTH
	ret

; The Kong that catches the rope lower than he can hold on goes up to there
W5_PlayerAboveEnd:
	field OBJ_Y
	ld a, [hli]
	ld d, [hl]
	add a, GHOST_LENGTH - 12
	ld e, a
	ld a, d
	adc a, 0
	ld d, a
	ld hl, wPlayer + OBJ_Y
	ld a, e
	sub [hl]
	inc hl
	ld a, d
	sbc a, [hl]
	ret nc
	ld a, d
	ld [hld], a
	ld [hl], e
	ret

; A breath of wind, when it can be seen
W5_GhostSound:
	field OBJ_X
	ld de, wPlayer + OBJ_X
	call W5_Distance
	ret nc
	dkc2_sfx WATER
	ret

; ---------------------------------------------------------------------------
; The butterfly at the end of Web Woods flies from place to place, rests at each, and away in the end.
; GBA: PathCritter_*, path 0 of the room.
DEF BUTTERFLY_LEG EQU D2_A
DEF BUTTERFLY_LEGS EQU 7

W5_Butterfly::
	call W5_Timer
	jr nz, .fly
	field BUTTERFLY_LEG
	ld a, [hl]
	inc [hl]
	cp BUTTERFLY_LEGS
	jr c, .got_leg
	ld a, BUTTERFLY_LEGS - 1
.got_leg:
	ld e, a
	add a, a
	add a, a
	add a, e
	add a, LOW(.legs)
	ld l, a
	adc a, HIGH(.legs)
	sub l
	ld h, a
	ld a, [hli]
	push af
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
	pop af
	field D2_TIMER
	ld [hl], a
.fly:
	call ApplyVelocity
	; flutters
	ld a, [wFrameCounter]
	and $03
	jr nz, .draw
	ld a, [wFrameCounter]
	bit 4, a
	ld de, 1
	jr z, .got_step
	ld de, -1
.got_step:
	field OBJ_Y
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

.legs: ; frames, speed to the right and down
	db 47
	dw 376, -82
	db 90
	dw 0, 0
	db 52
	dw 374, -103
	db 120
	dw 0, 0
	db 77
	dw 243, 296
	db 90
	dw 0, 0
	db 250
	dw 384, -96

; ---------------------------------------------------------------------------
; The way out of a room with an animal's barrel: only for the animal.
; GBA: BreakableWall37_Update.
W5_AnimalExit::
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	jr z, .closed
	ld a, $08
.closed:
	field OBJ_COLLISION
	ld [hl], a
	jp NextObject

; ---------------------------------------------------------------------------
; From here on the violet Squawks is tired: he leaves the Kong a little later.
; GBA: Marker75_Update, KongData.squawksTired.
W5_SquawksTires::
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	inc hl
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, [hl]
	jr nc, .passed
	call DespawnIfOutOfRange
	jp NextObject

.passed:
	ld a, [wPlayer + PLAYER_ANIMAL]
	cp ANIMAL_SQUAWKS
	jr nz, .done
	ld hl, wSquawksPurple
	ld a, [hl]
	dec a
	jr nz, .done
	ld [hl], SQUAWKS_TIRED + 2
.done:
	call MarkObjectSpawnDone
	call DeleteObject
	jp NextObject
