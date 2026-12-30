; Water with a surface that moves: Lockjaw's Locker and its bonus rooms (docs/levels.md). Above the surface the first game's
; handlers for land run, below it those for swimming: this code only changes the kind of the level between the two and
; moves the Kong from one to the other. The LCD interrupt that colours the water is in levels_water_rom0.inc.
INCLUDE "include/common.inc"
INCLUDE "dkc2/levels.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/kongs_consts.inc"
INCLUDE "dkc2/sprites.inc"

DEF WATER_KIND EQU 7 ; low digit of wLevelKind in a level under water, 0 = an ordinary one
DEF ICE_KIND   EQU 3 ; one where the ground is slippery

; Distances below the surface, in pixels, as on the GBA
DEF WATER_SWIM_DEPTH     EQU 24 ; from here on a Kong swims, and nearer to the surface he can jump out
DEF WATER_TOP_DEPTH      EQU 12 ; a swimming Kong or a fish gets no higher
DEF WATER_ENGUARDE_DEPTH EQU 14
DEF LIGHT_FRAMES         EQU 4 ; from one shade of Glimmer's light to the next
DEF WATER_SOUND_FRAMES   EQU 60 ; length of the sound of moving water
DEF WATER_COOL_SPEED     EQU 8 ; of 256 per frame, back to hot 1 per frame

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

; Once a frame
Level_Tick::
	ld a, [wRoomWater + 1]
	or a
	call nz, Water_Tick
	; under water a Kong always swims. Without this he would walk on there after he has jumped off an enemy's head
	ld a, [wLevelKind]
	and $0f
	cp WATER_KIND
	jr nz, .on_land
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	call z, Water_UpdatePlayer.on_foot
.on_land:
	; the GBA's PlayerKong_HandleContacts: thorns hurt, but who hangs on Squawks may come down on them. Not who is Squawks
	ld hl, wThorns
	ld a, [hl]
	or a
	ret z
	ld [hl], $00
	ld b, a
	ld a, [wPlayer + PLAYER_ANIMAL]
	cp ANIMAL_SQUAWKS
	jr nz, .hurt
	ld a, [wKongs]
	bit KONGS_FORM_BIT, a
	jr nz, .hurt
	bit 1, b
	ret z
.hurt:
	ld a, [wPlayer + PLAYER_STATE]
	rlca
	ret c
	ld bc, $0000
	rst_farcall HurtPlayer
	ret


; Once a frame in a room that has water, and once when it is loaded
Water_Tick::
	ld a, $04 ; as the objects have it
	ldh [rSVBK], a
	ld a, [wWaterState]
	or a
	jp z, Water_Start
	inc a ; WATER_IS_OTHER
	jr z, .other
	inc a ; WATER_IS_FLOOR
	jp z, Floor_Tick
	sub 3
	jp nz, Water_Light
	call Water_CheckTrigger
	call Water_Move
	call Water_Heat
	call Water_Freeze
	call Water_FindLine
	ld a, [wWaterOn]
	or a
	call z, Water_StartInterrupt
	call Water_UpdatePlayer
	jp Water_Splash

.other:
	rst_farcall Kerozene_UpdateScreen
	ret


; The height at the start is that of the entry point nearest to the Kong
Water_Start:
	ld a, [wRoomWater + 1]
	cp HIGH(WATER_IS_FLOOR)
	jr nz, .is_water
	ld [wWaterState], a
	jp Floor_Start

.is_water:
	ld a, $01
	ld [wWaterState], a
	ld a, [wRoomWater]
	ld l, a
	ld a, [wRoomWater + 1]
	ld h, a
	ld a, [hli]
	ld [wWaterHeat], a
	ld b, a
	ld a, [hli]
	ld [wWaterHeat + 1], a
	rlca
	jr c, .icy
	ld a, b
	cp WATER_IS_ICY
	ld a, $00
	jr nz, .got_land_kind
	ld a, [wWaterHeat + 1]
	or a
	ld a, $00
	jr nz, .got_land_kind
.icy:
	ld a, ICE_KIND
.got_land_kind:
	ld [wWaterLandKind], a
	inc hl
	ld a, [hld]
	cp HIGH(WATER_IS_LIGHT)
	jp z, Water_StartLight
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
	ld [wWaterCool], a
	ld [wWaterCool + 1], a
	ld [wWaterBlend], a
	ld [wWaterSoundTimer], a
IF WATER_WITHOUT_CLAPPER
	inc a
ENDC
	ld [wWaterBlend + 1], a
	ld a, $ff
	ld [wWaterShade], a
	xor a
	ld hl, wWaterGone
	ld [hli], a
	ld [hli], a
	ld [hli], a
	ld [hl], a
	call Water_FindLine
	; how the Kong starts: Player_EnterLevel and the like look at the kind of the level
	call Water_GetDepth
	ld a, h
	cpl
	and $80
	ld [wWaterInside], a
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
	ld a, [wWaterLandKind]
	or [hl]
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
	; de = byte of wWaterGone, b = its bit
	ld a, b
	rrca
	rrca
	rrca
	and $03
	add a, LOW(wWaterGone)
	ld e, a
	ld d, HIGH(wWaterGone)
	ld a, b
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
	ld a, [de]
	and b
	ret nz
	bit 7, c
	jr z, .check_range
	ld a, [wWaterFromStar]
	or a
	ret nz
.check_range:
	; each time: the GBA takes the trigger away when it is out of view, and it comes back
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
	; bit 6: with it comes the Snapjaw
	ld a, c
	and $40
	jr z, .got_snapjaw
	ld a, $01
.got_snapjaw:
	ld [wWaterSnapjaw], a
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
	call .sound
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

; while it moves: the same rush again and again (GBA: effect $139)
.sound:
	ld hl, wWaterSoundTimer
	ld a, [hl]
	dec [hl]
	or a
	ret nz
	ld [hl], WATER_SOUND_FRAMES - 1
	dkc2_sfx WATER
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
	ld bc, Water_LCDInterrupt
; bc = the routine
Water_StartOwnInterrupt::
	di
	ld hl, wLCDTrampoline + 1
	ld a, c
	ld [hli], a
	ld [hl], b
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


; LeaveLevelScreen
Water_LeaveScreen::
	ld a, $01
	ldh [rIE], a
	xor a
	ldh [rSTAT], a
	ld [wWaterOn], a
	ldh a, [rLCDC]
	res 3, a ; levels_floor.asm
	ldh [rLCDC], a
	xor a
	ld hl, wBGPalettesOut
	ld bc, $0100
	jp FillMemory


; ---------------------------------------------------------------------------
; The Kongs

Water_UpdatePlayer:
	call Water_GetDepth
	push hl
	call Water_Hurt
	pop hl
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
	ret nz ; he stays on the ground
.on_foot:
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
	ld bc, WATER_TOP_DEPTH
	ld a, [wWaterFrozen]
	or a
	jp nz, Water_KeepPlayerBelow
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
; Lava Lagoon: hot water. A Clapper cools it for some time, wWaterCool; then it warms up again for 256 frames and hurts
; at the end of them. GBA: LavaLagoonFx_Draw

Water_Heat:
	ld hl, wWaterHeat + 1
	ld a, [hl]
	or a
	ret z
IF !WATER_WITHOUT_CLAPPER
	ld a, [wPlayer + PLAYER_STATE]
	rlca
	ret c ; all stands still while a Kong is lost
	ld hl, wWaterCool
	ld a, [hli]
	ld e, a
	ld d, [hl]
	or d
	jr z, .warm_up
	dec de
	ld a, d
	ld [hld], a
	ld [hl], e
	ld hl, wWaterBlend + 1
	bit 0, [hl]
	jr nz, .load_palettes
	dec l
	ld a, [hl]
	or a
	call z, .sound
	add a, WATER_COOL_SPEED
	ld [hli], a
	jr nc, .load_palettes
	ld [hl], $01
	xor a
	ld [wWaterBlend], a
	jr .load_palettes

.warm_up:
	ld hl, wWaterBlend
	ld a, [hli]
	ld e, a
	ld d, [hl]
	or d
	ret z
	dec de
	ld a, [wWaterLandKind]
	or a
	jr z, .got_blend
	dec de ; ice melts twice as fast
	ld a, e
	cp $fe
	call z, .sound
.got_blend:
	ld a, d
	ld [hld], a
	ld [hl], e
	or a
	jr nz, .load_palettes
	ld a, [wWaterLandKind]
	or a
	jr nz, .load_palettes
	ld a, e
	cp $7f
	call z, .sound ; soon it hurts
.load_palettes:
ENDC
	; blend / 32 = the palettes to show
	ld hl, wWaterBlend
	ld a, [hli]
	ld h, [hl]
	and $e0
	or h
	swap a
	srl a
	bit 3, a
	jr z, .got_shade
	ld a, $08
.got_shade:
	call Water_GetShade
	ret z
	push de
	ld hl, wBGPalettes + $40
	ld bc, $0040
	call CopyBytes
	pop de
	; a fade makes the colours of wBGPalettesOut anew every frame, otherwise they are the same as these
	ld a, [wPaletteBrightness]
	cp $80
	ret nz
	ld hl, wBGPalettesOut + $40
	ld bc, $0040
	jp CopyBytes

IF !WATER_WITHOUT_CLAPPER
.sound:
	push af
	dkc2_sfx SPLASH
	pop af
	ret
ENDC


; Clapper's Cavern: the surface is ground from when a Clapper has blown at it until the ice has melted, but not while the
; water moves
Water_Freeze:
	ld a, [wWaterHeat + 1]
	rlca
	ret nc
	ld hl, wWaterSpeed
	ld a, [hli]
	or [hl]
	ld c, $00
	jr nz, .got_state
	ld hl, wWaterBlend
	ld a, [hli]
	or [hl]
	jr z, .got_state
	inc c
.got_state:
	ld a, c
	ld [wWaterFrozen], a
	add a, a
	ld [wLineIsGround], a
	ret


; a = number of the palettes to show. Returns de = their address; z: they are loaded already
Water_GetShade:
	ld hl, wWaterShade
	cp [hl]
	ret z
	ld [hl], a
	; * 64
	ld h, $00
	ld l, a
	REPT 6
	add hl, hl
	ENDR
	ld a, [wWaterHeat]
	add a, l
	ld e, a
	ld a, [wWaterHeat + 1]
	adc a, h
	and $7f ; without WATER_FREEZES
	ld d, a
	ret


; hl = depth of the player: hot water hurts from the surface on, at any depth and in any state.
; GBA: PlayerKong_ReadContacts, Water_IsBelowSurface with 24 pixels added
Water_Hurt:
	bit 7, h
	ret nz
	ld a, [wPaletteBrightness]
	cp $80
	ret nz ; the room is still fading in
	ld a, [wWaterLandKind]
	or a
	ret nz ; icy water
	ld a, [wWaterHeat]
	ld b, a
	ld a, [wWaterHeat + 1]
	or b
	ret z
	ld a, [wWaterBlend]
	ld b, a
	ld a, [wWaterBlend + 1]
	or b
	ret nz
	; Level_Tick does it as with thorns: from here the calls go deeper than the stack, when he loses an animal
	ld hl, wThorns
	set 1, [hl]
	ret


; ---------------------------------------------------------------------------
; Glimmer's Galleon: all under water, no surface. It is dark but while there is light: Glimmer sets wRoomLight again and
; again, to the number of frames that his light lasts. On the GBA his light is a cone; here the whole view gets lighter.

Water_StartLight:
	ld a, $02
	ld [wWaterState], a
	xor a
	ld [wRoomLight], a
	ld [wWaterShade], a ; dark, as the room's own palettes
	ld [wWaterBlend], a
	ld [wWaterY], a
	ld a, $e0 ; for the fish: the surface is far above
	ld [wWaterY + 1], a
	ret

Water_Light:
	ld hl, wWaterBlend ; here 0 = dark to 8 * LIGHT_FRAMES = light
	ld a, [wRoomLight]
	or a
	jr z, .darker
	dec a
	ld [wRoomLight], a
	ld a, [hl]
	cp 8 * LIGHT_FRAMES
	ret z
	inc [hl]
	jr .show

.darker:
	ld a, [hl]
	or a
	ret z
	dec [hl]
.show:
	ld a, [hl]
	REPT 2
	srl a
	ENDR ; / LIGHT_FRAMES
	call Water_GetShade
	ret z
	ld hl, wBGPalettes
	ld bc, $0040
	call CopyBytes
	ld hl, wPaletteUpdate
	set 0, [hl]
	ret


; ---------------------------------------------------------------------------
; The splash when the player goes into the water or comes out

Water_Splash:
	ld a, [wWaterFrozen]
	or a
	ret nz
	call Water_GetDepth
	ld a, [wWaterInside]
	or a
	jr nz, .inside
	; in from a depth of WATER_TOP_DEPTH on
	ld de, WATER_TOP_DEPTH
	call Water_IsAtLeast
	ret nc
	ld a, $80
	jr .splash

.inside:
	bit 7, h
	ret z
	xor a
.splash:
	ld [wWaterInside], a
	dkc2_sfx SPLASH
	ld a, [wObjectFreeCount]
	cp $03
	ret c
	call AllocObject
	ld hl, ObjInit_Water_Splash
	call InitObject
	ld a, [wPlayer + OBJ_X]
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	ld d, a
	ld hl, wObjects + OBJ_X
	add hl, bc
	ld a, e
	ld [hli], a
	ld [hl], d
	; fallthrough

; bc = splash: at the height of the surface
Water_MoveSplash:
	load_surface
	ld d, h
	ld e, l
	ld hl, wObjects + OBJ_Y
	add hl, bc
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

Obj_WaterSplash::
	call Water_MoveSplash
	call AnimateObject
	ld hl, wObjects + OBJ_ANIM_FLAGS
	add hl, bc
	bit 7, [hl]
	jp nz, NextObject
	call DeleteObject
	jp NextObject

ObjInit_Water_Splash:
	obj_byte OBJ_FLAGS, $13
	obj_byte OBJ_BANK, BANK(Obj_WaterSplash)
	obj_word OBJ_HANDLER, Obj_WaterSplash
	obj_byte OBJ_ANIM_FLAGS, $80
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_PALETTE, PAL_DKC2_GREY
	obj_word OBJ_ANIM, Anim_Dkc2_Splash_Up
	obj_end


; ---------------------------------------------------------------------------
; For fish, by rst_farcall once a frame with bc = object (Dkc2_FlyerInWater, Dkc2_Lockjaw, Dkc2_Shuri): in a room with a surface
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
