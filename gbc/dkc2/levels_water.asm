; Water with a surface that moves: Lockjaw's Locker and its bonus rooms (docs/levels.md). Above the surface the first game's
; handlers for land run, below it those for swimming: this code only changes the kind of the level between the two and
; moves the Kong from one to the other. The LCD interrupt that colours the water is in levels_water_rom0.inc.
INCLUDE "include/common.inc"
INCLUDE "dkc2/levels.inc"
INCLUDE "dkc2/kongs_consts.inc"

DEF WATER_KIND EQU 7 ; low digit of wLevelKind in a level under water, 0 = an ordinary one

; Distances below the surface, in pixels, as on the GBA
DEF WATER_SWIM_DEPTH     EQU 24 ; from here on a Kong swims, and nearer to the surface he can jump out
DEF WATER_TOP_DEPTH      EQU 12 ; a swimming Kong or a fish gets no higher
DEF WATER_ENGUARDE_DEPTH EQU 14

; Lines of the screen where the colours can change: nearer to the top or bottom edge there is no time for it
DEF WATER_FIRST_LINE EQU 4
DEF WATER_LAST_LINE  EQU 136

SECTION "DKC2 water", ROMX, BANK[WATER_BANK]

; hl = height of the surface
MACRO load_surface
	ld hl, wWaterY
	ld a, [hli]
	ld h, [hl]
	ld l, a
ENDM

; Once a frame in a room that has water, and once when it is loaded
Water_Tick::
	ld a, $04 ; as the objects have it
	ldh [rSVBK], a
	ld a, [wWaterState]
	or a
	jp z, Water_Start
	call Water_CheckTrigger
	call Water_Move
	call Water_FindLine
	ld a, [wWaterOn]
	or a
	call z, Water_StartInterrupt
	jp Water_UpdatePlayer


; The height at the start is that of the entry point nearest to the Kong
Water_Start:
	inc a
	ld [wWaterState], a
	ld a, [wRoomWater]
	ld l, a
	ld a, [wRoomWater + 1]
	ld h, a
	ld bc, $7fff ; smallest distance yet
.next_entry:
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	cp $ff
	jr z, .found
	push hl
	ld hl, wPlayer + OBJ_X
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call Water_Subtract
	bit 7, h
	jr z, .got_distance
	xor a
	sub l
	ld l, a
	sbc a, a
	sub h
	ld h, a
.got_distance:
	ld a, l
	sub c
	ld a, h
	sbc a, b
	ld d, h
	ld e, l
	pop hl
	jr nc, .farther
	ld b, d
	ld c, e
	ld a, [hli]
	ld [wWaterY], a
	ld a, [hli]
	ld [wWaterY + 1], a
	ld a, [hli]
	ld [wWaterFromStar], a
	jr .next_entry

.farther:
	inc hl
	inc hl
	inc hl
	jr .next_entry

.found:
	ld a, l
	ld [wWaterTriggers], a
	ld a, h
	ld [wWaterTriggers + 1], a
	xor a
	ld [wWaterYSub], a
	ld [wWaterSpeed], a
	ld [wWaterSpeed + 1], a
	ld [wWaterTrigger], a
	ld hl, wWaterAwake
	ld [hli], a
	ld [hli], a
	ld [hli], a
	ld [hl], a
	call Water_FindLine
	; how the Kong starts: Player_EnterLevel and the like look at the kind of the level
	call Water_GetDepth
	call Water_IsSwimDepth
	jr Water_SetKind


; carry: hl is a depth at which one swims
Water_IsSwimDepth:
	ld de, WATER_SWIM_DEPTH
; carry: hl >= de
Water_IsAtLeast:
	call Water_Subtract
	ld a, h
	cpl
	rlca
	ret


; Sets the kind of the level: under water if carry is set
Water_SetKind:
	ld hl, wLevelKind
	ld a, [hl]
	jr c, .under_water
	and $f0
	ld [hl], a
	ret

.under_water:
	and $f0
	or WATER_KIND
	ld [hl], a
	ret


; hl = hl - de
Water_Subtract:
	ld a, l
	sub e
	ld l, a
	ld a, h
	sbc a, d
	ld h, a
	ret


; hl = how far the player's feet are below the surface, negative above it
Water_GetDepth:
	load_surface
	ld d, h
	ld e, l
	ld hl, wPlayer + OBJ_Y
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jr Water_Subtract


; Looks at one trigger a frame. As on the GBA, where it is an object, it counts from when the camera first comes near it;
; when the Kong is on its side then, the water moves to a new height and the trigger is gone.
Water_CheckTrigger:
	ld hl, wWaterTriggers
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, [wWaterTrigger]
	ld b, a
	ld de, 9 ; bytes of a trigger
	or a
	jr z, .got_record
.next_record:
	add hl, de
	dec a
	jr nz, .next_record
.got_record:
	ld a, [hli]
	inc a
	jr nz, .is_trigger
	ld [wWaterTrigger], a ; the last one was before it
	ret

.is_trigger:
	dec a
	ld c, a ; type and flags
	ld a, b
	inc a
	ld [wWaterTrigger], a
	; de = byte of wWaterAwake, b = its bit
	ld a, b
	ld de, wWaterAwake
	bit 3, a
	jr z, .got_byte
	inc e
.got_byte:
	and $07
	ld b, a
	ld a, $01
	jr z, .got_bit
.next_bit:
	add a, a
	dec b
	jr nz, .next_bit
.got_bit:
	ld b, a
	inc e ; wWaterGone
	inc e
	ld a, [de]
	dec e
	dec e
	and b
	ret nz
	bit 7, c
	jr z, .check_awake
	ld a, [wWaterFromStar]
	or a
	ret nz
.check_awake:
	ld a, [de]
	and b
	jr nz, .awake
	; near: the GBA's screen is larger by 40 pixels on both sides and 8 above and below
	push hl
	push de
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	ld hl, hCameraX
	call .get_offset
	ld de, -80
	call .in_range_x
	pop hl
	jr nc, .far
	ld a, [hli]
	ld e, a
	ld d, [hl]
	ld hl, hCameraY
	call .get_offset
	ld de, -88
	call .in_range_x
.far:
	pop de
	pop hl
	ret nc
	ld a, [de]
	or b
	ld [de], a
.awake:
	push de
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	ld hl, wPlayer + OBJ_X
	call .is_beyond
	pop hl
	sbc a, a
	xor c
	rrca ; bit 0 of the type: right of it
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	jr c, .wrong_side
	push hl
	ld hl, wPlayer + OBJ_Y
	call .is_beyond
	pop hl
	sbc a, a
	xor c
	and $02 ; bit 1: below it
	jr nz, .wrong_side
	; new height and speed
	ld de, wWaterTarget
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hl]
	ld [de], a
	pop de
	inc e
	inc e
	ld a, [de]
	or b
	ld [de], a
	ret

.wrong_side:
	pop de
	ret

; hl = de - [hl]
.get_offset:
	ld a, [hli]
	ld h, [hl]
	ld l, a
	push de
	ld d, h
	ld e, l
	pop hl
	jp Water_Subtract

; carry: hl is in de to de + 320
.in_range_x:
	call Water_Subtract
	ld a, h
	or a
	scf
	ret z
	dec a
	jr nz, .out_of_range
	ld a, l
	cp 320 - 256
	ret

.out_of_range:
	or a
	ret

; carry: [hl] >= de
.is_beyond:
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jp Water_IsAtLeast


; Moves the surface towards wWaterTarget by wWaterSpeed; stops there
Water_Move:
	ld hl, wWaterSpeed
	ld a, [hli]
	ld c, a
	ld b, [hl] ; bc = speed, 1/256 pixel
	or b
	ret z
	call .get_difference
	ld a, h
	or l
	jr z, .arrived
	bit 7, h
	ld hl, wWaterYSub
	jr nz, .down
	ld a, [hl]
	sub c
	ld [hli], a
	ld a, [hl]
	sbc a, b
	ld [hli], a
	jr nc, .up_moved
	dec [hl]
.up_moved:
	call .get_difference
	bit 7, h
	ret z
	jr .arrived

.down:
	ld a, [hl]
	add a, c
	ld [hli], a
	ld a, [hl]
	adc a, b
	ld [hli], a
	jr nc, .down_moved
	inc [hl]
.down_moved:
	call .get_difference
	bit 7, h
	ret nz
.arrived:
	ld hl, wWaterTarget
	ld a, [hli]
	ld [wWaterY], a
	ld a, [hl]
	ld [wWaterY + 1], a
	xor a
	ld [wWaterYSub], a
	ld [wWaterSpeed], a
	ld [wWaterSpeed + 1], a
	ret

; hl = height - target
.get_difference:
	ld hl, wWaterTarget
	ld a, [hli]
	ld d, [hl]
	ld e, a
	load_surface
	jp Water_Subtract


; Finds the line of the screen at which the colours change; WriteScrollEdges takes it over together with the camera
Water_FindLine:
	ldh a, [hCameraY]
	ld e, a
	ldh a, [hCameraY + 1]
	ld d, a
	load_surface
	call Water_Subtract
	ld b, $00 ; all under water
	bit 7, h
	jr nz, .got_line
	ld b, $ff ; all above it
	ld a, h
	or a
	jr nz, .got_line
	ld a, l
	cp WATER_LAST_LINE + 1
	jr nc, .got_line
	ld b, a
	cp WATER_FIRST_LINE
	jr nc, .got_line
	ld b, $00
.got_line:
	ld a, b
	ld [wWaterNextLine], a
	; the bubbles stay below it (Snowflakes)
	cp WATER_LAST_LINE + 1
	jr nc, .got_bubble_line
	add a, $10
.got_bubble_line:
	ld [wBubbleLine], a
	ret


Water_StartInterrupt:
	di
	ld hl, wLCDTrampoline + 1
	ld a, LOW(Water_LCDInterrupt)
	ld [hli], a
	ld [hl], HIGH(Water_LCDInterrupt)
	ld a, WATER_RESET_LINE
	ldh [rLYC], a
	ld a, $40 ; interrupt at rLYC
	ldh [rSTAT], a
	ld hl, rIF
	res 1, [hl]
	ld a, $03
	ldh [rIE], a
	ld [wWaterOn], a
	reti


; ---------------------------------------------------------------------------
; The Kongs

Water_UpdatePlayer:
	call Water_GetDepth
	ld a, [wPlayer + PLAYER_ANIMAL]
	cp $28
	jr z, .enguarde
	ld a, [wPlayer + OBJ_HANDLER]
	cp LOW(Player_Swim)
	jr nz, .not_swimming
	ld a, [wPlayer + OBJ_HANDLER + 1]
	cp HIGH(Player_Swim)
	jr z, .swimming
.not_swimming:
	call Water_IsSwimDepth
	push af
	call Water_SetKind
	pop af
	ret nc
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	ret nz
	ld hl, .can_dive
.next_handler:
	ld a, [hli]
	ld e, a
	ld a, [hli]
	or a
	ret z
	ld d, a
	ld a, [wPlayer + OBJ_HANDLER]
	cp e
	jr nz, .next_handler
	ld a, [wPlayer + OBJ_HANDLER + 1]
	cp d
	jr nz, .next_handler
	; into the water
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp $01
	jr nz, .hands_free
	ld bc, $0000
	rst_farcall Player_DropCarried
.hands_free:
	ld a, [wKongTeam]
	or a
	ld bc, $0000
	call nz, Kong_EndTeam
	ld bc, $0000
	rst_farcall Player_SetKongSwimming
	ret

; States in which the Kong starts to swim when the water reaches him. In the others something else moves him.
.can_dive:
	dw Player_OnGround, Player_InAir, Player_Crouch, Player_Crawl, Player_Roll, Player_RollPause
	dw Player_Launched, Player_HoldBarrel, Player_HoldBarrel_InAir, Player_LiftBarrel, Player_PutDownBarrel
	dw Player_ThrowBarrel, Player_Team
	dw 0

.enguarde:
	scf
	call Water_SetKind
	call Water_GetDepth
	ld bc, WATER_ENGUARDE_DEPTH
	jr Water_KeepPlayerBelow

.swimming:
	push hl
	scf
	call Water_SetKind
	pop hl
	push hl
	call Water_IsSwimDepth
	pop hl
	ret c
	; near the surface: he can jump out, or stand where it is shallow
	ldh a, [hJoyPressed]
	bit KONG_JUMP_BIT, a
	jr nz, .jump_out
	ld bc, WATER_TOP_DEPTH
	push hl
	ld d, b
	ld e, c
	call Water_IsAtLeast
	pop hl
	ret c
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, Water_KeepPlayerBelow
	call .leave_water
	or a
	jp Water_SetKind

.jump_out:
	call .leave_water
	or a
	call Water_SetKind
	ld bc, $0000
	rst_farcall Player_Jump
	ret

.leave_water:
	ld hl, wPlayer + PLAYER_STATE
	res 0, [hl] ; the camera follows the ground again
	ld bc, $0000
	rst_farcall Player_SetKongOnLand
	ret


; hl = depth of the player: no less than bc
Water_KeepPlayerBelow:
	ld d, b
	ld e, c
	push de
	call Water_IsAtLeast
	pop de
	ret c
	load_surface
	add hl, de
	ld a, l
	ld [wPlayer + OBJ_Y], a
	ld a, h
	ld [wPlayer + OBJ_Y + 1], a
	ld hl, wPlayer + OBJ_YVEL + 1
	bit 7, [hl]
	ret z
	xor a
	ld [hld], a
	ld [hl], a
	ret

; ---------------------------------------------------------------------------
; For fish, by rst_farcall once a frame with bc = object (Dkc2_Flyer, Dkc2_Lockjaw, Dkc2_Shuri): in a room with a surface
; they stay below it. The first routine also brings them back up to where they were placed while the water rises, a pixel
; every 4 frames as on the GBA.
Water_ReturnFish::
	ld a, [wRoomWater + 1]
	or a
	ret z
	ld a, [wFrameCounter]
	and $03
	jr nz, Water_KeepFishBelow
	call GetOffsetFromSpawnY ; de = its height less that
	bit 7, d
	jr nz, Water_KeepFishBelow
	ld a, d
	or a
	jr nz, .up
	ld a, e
	cp $08
	jr c, Water_KeepFishBelow ; only bobbing
.up:
	ld hl, wObjects + OBJ_Y
	add hl, bc
	ld a, [hl]
	sub $01
	ld [hli], a
	jr nc, Water_KeepFishBelow
	dec [hl]
	; fallthrough

Water_KeepFishBelow::
	ld a, [wRoomWater + 1]
	or a
	ret z
	load_surface
	ld de, WATER_TOP_DEPTH
	add hl, de
	ld d, h
	ld e, l ; de = highest place
	ld hl, wObjects + OBJ_Y
	add hl, bc
	push hl
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call Water_Subtract
	bit 7, h
	pop hl
	ret z
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

INCLUDE "build/gen/levels/levels_water.inc"
