; Donkey Kong Country 2: Squitter, Rattly and Squawks, their crates, and the
; signs they do not get past. As the first game's animal friends: the Kong
; becomes the animal, and himself again at the sign.
;
; Buttons: A jump, or flap; B faster, and shoot; SELECT what R does on the GBA
; (Squitter's web to stand on, Rattly's high jump, Rambi's supercharge,
; Enguarde's dash). No button makes him a Kong again; only the sign does.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/kongs_consts.inc"

SECTION "DKC2 animal friends", ROMX, BANK[$8d]

; SetX routines: bc = 0 (the player).

Dkc2_SetSquitter::
	ld e, OBJGFX_SQUITTER_PAL
	ld hl, ObjInit_PlayerSquitter
	jr Dkc2_SetAnimal

Dkc2_SetRattlyOrSquawks::
	ld a, [wPlayer + PLAYER_ANIMAL]
	cp ANIMAL_SQUAWKS
	jr z, Dkc2_SetSquawks
	or a
	jr nz, Dkc2_SetRattly
	ld a, [wKongs]
	and $f0
	cp ANIMAL_SQUAWKS & $f0 ; into another room
	jr nz, Dkc2_SetRattly
	xor a
	ld [wSquawksPurple], a
	jr Dkc2_SetSquawks

Dkc2_SetRattly::
	ld e, OBJGFX_RATTLY_PAL
	ld hl, ObjInit_PlayerRattly
Dkc2_SetAnimal:
	push hl
	rst_farcall Dkc2_SetPlayerPalette
	pop hl
	jr Dkc2_StartAnimal

Dkc2_SetSquawks::
	ld e, OBJGFX_SQUAWKS_PAL
	ld a, [wSquawksPurple]
	or a
	jr z, .green
	ld e, OBJGFX_SQUAWKSPURPLE_PAL
.green:
	rst_farcall Dkc2_SetPlayerPalette
	ld hl, ObjInit_PlayerSquawks
Dkc2_StartAnimal:
	call ApplyObjInit
	ld a, [wPlayer + PLAYER_ANIMAL]
	ld e, a
	ld a, [wKongs]
	and $03 | 1 << KONGS_FORM_BIT
	or e
	ld [wKongs], a
	rst_farcall Player_StoreFacing
	xor a
	ld hl, wWebDelay
	ld [hl], a
	ld l, LOW(wWebPlatformDelay) ; the two bytes between them are not the animals'
	ld [hli], a
	ld [hli], a ; wRattlyCharge
	ld a, [wPlayer + PLAYER_ANIMAL]
	cp ANIMAL_SQUAWKS
	jr z, .squawks
	ld [hl], 0 ; wRattlyJump
	ret

.squawks:
	; the camera follows him up and down
	ld hl, wPlayer + PLAYER_STATE
	set 0, [hl]
	ld hl, Dkc2_SquawksCamera
	call Dkc2_FindHandler
	ret z ; it is there already
	call AllocObject
	ld hl, ObjInit_SquawksCamera
	call nc, InitObject
	ld bc, 0
	ret

ObjInit_PlayerAnimal:
	obj_byte OBJ_FLAGS, $91
	obj_byte OBJ_ANIM_FLAGS, $00
	obj_byte OBJ_ANIM_TIMER, $00
	obj_word OBJ_XVEL, $0000
	obj_word OBJ_XACCEL, $0028
	obj_word OBJ_YACCEL, $0080
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_end

ObjInit_PlayerSquitter:
	obj_include ObjInit_PlayerAnimal
	obj_handler Player_Squitter
	obj_byte OBJ_HITBOX, HITBOX_DKC2_SQUITTER
	obj_word OBJ_ANIM, OBJGFX_SQUITTER_STAND
	obj_byte PLAYER_ANIMAL, ANIMAL_SQUITTER
	obj_end

ObjInit_PlayerRattly:
	obj_include ObjInit_PlayerAnimal
	obj_handler Player_Rattly
	obj_byte OBJ_HITBOX, HITBOX_DKC2_RATTLY
	obj_word OBJ_ANIM, OBJGFX_RATTLY_IDLE
	obj_word OBJ_TARGET_YVEL, RATTLY_FALL_YVEL
	obj_byte PLAYER_ANIMAL, ANIMAL_RATTLY
	obj_end

ObjInit_PlayerSquawks:
	obj_byte OBJ_FLAGS, $91
	obj_handler Player_Squawks
	obj_byte OBJ_ANIM_FLAGS, $00
	obj_byte OBJ_ANIM_TIMER, $00
	obj_byte OBJ_HITBOX, HITBOX_DKC2_SQUAWKS
	obj_word OBJ_ANIM, OBJGFX_SQUAWKS_ANIM
	obj_word OBJ_XVEL, $0000
	obj_word OBJ_YVEL, $0000
	obj_word OBJ_XACCEL, $001e
	obj_word OBJ_YACCEL, $000a
	obj_word OBJ_TARGET_YVEL, $0120
	obj_byte PLAYER_ANIMAL, ANIMAL_SQUAWKS
	obj_end

; A Kong whom an animal barrel turned into an animal stays one until its sign,
; also in the bonus rooms: he loses his partner instead of the animal, and
; without one, his life. GBA: GameState.animalForm, Diddy_StateHurt.

; From HurtPlayer: without a partner, he is himself again, to fall
Dkc2_HurtAnimal::
	ld a, [wKongs]
	bit KONGS_FORM_BIT, a
	ret z
	bit 1, a
	ret nz
	jr Dkc2_LeaveAnimal

; From HurtPlayer, while PLAYER_ANIMAL is not 0
Dkc2_LoseAnimal::
	ld a, [wKongs]
	bit KONGS_FORM_BIT, a
	jr z, Dkc2_LeaveAnimal
	rst_farcall Kong_LoseLeader
	ret

Dkc2_LeaveAnimal:
	push bc
	ld bc, 0
	rst_farcall Player_LeaveAnimal
	pop bc
	ret

; At the start of a level or room: at some star barrels and entrances one is an
; animal already. GBA: PlayerKongs_Spawn, parameter 7 of the entry points.
; On the ways back from bonus rooms: Dkc2_SpawnLaunch.
Dkc2_StartAsAnimal::
	ld a, [wLevelEntrance]
	ld e, a
	ld a, [wLevelEntrance + 1]
	ld d, a
	ld hl, AnimalEntrances
.next:
	ld a, [hli]
	or a
	ret z
	ld c, a
	ld a, [hli]
	cp e
	ld a, [hli]
	jr nz, .next
	cp d
	jr nz, .next
	ld hl, wKongs
	ld a, [hl]
	and $03
	or c
	set KONGS_FORM_BIT, a
	ld [hl], a
	ret

; animal as in PLAYER_ANIMAL, entrance; 0 ends the list
MACRO animal_entrance
	db \1
	dw \2
ENDM

AnimalEntrances:
	animal_entrance ANIMAL_SQUAWKS, DKC2_Entrance_Room011_Back3 ; from room 94. GBA: Player_SaveRiddenAnimal
	animal_entrance ANIMAL_RATTLY, DKC2_Entrance_Room016_Star
	animal_entrance ANIMAL_SQUITTER, DKC2_Entrance_Room031_Star
	animal_entrance $28, DKC2_Entrance_Room033_Star
	animal_entrance ANIMAL_SQUAWKS, DKC2_Entrance_Room038_Star
	animal_entrance $08, DKC2_Entrance_Room047_Start
	animal_entrance ANIMAL_SQUITTER, DKC2_Entrance_Room049_Star
	animal_entrance ANIMAL_RATTLY, DKC2_Entrance_Room050_Start
	db 0

; Plays script de as number a, unless it does.
Dkc2_AnimalAnim:
	ld hl, wPlayer + OBJ_ANIM_FLAGS
	cp [hl]
	ret z
	ld [hl], a
	ld hl, wPlayer + OBJ_ANIM
	ld a, e
	ld [hli], a
	ld [hl], d
	xor a
	ld [wPlayer + OBJ_ANIM_TIMER], a
	ret

; To the sides: at $0180, with B faster (c is 0 here). de = speed with B.
Dkc2_AnimalSteer:
	ldh a, [hJoyHeld]
	bit 1, a
	jr nz, .got_speed
	ld de, $0180
.got_speed:
	rst_farcall Player_SteerX
	ret

; Carry = A was just pressed and there is room to jump.
Dkc2_AnimalJumps:
	ldh a, [hJoyHeld]
	rrca
	ret nc
	ldh a, [hJoyUsed]
	bit 0, a
	jr nz, .no ; still the last press
	set 0, a
	ldh [hJoyUsed], a
	ld a, [wPlayer + OBJ_TERRAIN_B]
	and $07
	cp $06
	ret

.no:
	or a
	ret

; hl = Y speed
Dkc2_AnimalLeap:
	ld a, l
	ld [wPlayer + OBJ_YVEL], a
	ld a, h
	ld [wPlayer + OBJ_YVEL + 1], a
	ld hl, wPlayer + OBJ_CONTACT
	res 0, [hl]
	ret


; ---------------------------------------------------------------------------
; Squitter. GBA: Diddy_StateSquitter*; jumps 57 pixels high ($0480 with gravity
; $2d there).

Dkc2_SquitterJump::
	ld a, $68
	ld [wSFXQueue + 1], a
	ld hl, -$0600
	call Dkc2_AnimalLeap
	ld a, $06
	ld de, OBJGFX_SQUITTER_JUMP
	jr Dkc2_AnimalAnim

Dkc2_Squitter::
	call Dkc2_SquitterShoots
	ld de, $0260
	call Dkc2_AnimalSteer
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .in_air
	call Dkc2_AnimalJumps
	jr c, .jump
	ld hl, wPlayer + OBJ_XVEL
	ld a, [hli]
	or [hl]
	ld a, $00
	ld de, OBJGFX_SQUITTER_STAND
	jr z, .got_anim
	inc a
	ld de, OBJGFX_SQUITTER_WALK
.got_anim:
	call Dkc2_AnimalAnim
	ld hl, wPlayer + OBJ_YACCEL
	ld a, $80
	ld [hli], a
	ld [hl], $00
	rst_farcall Player_ApplySlope_Entry
	ret

.jump:
	call Dkc2_SquitterJump
.in_air:
	rst_farcall Player_SetGravity
	rst_farcall Player_Move
	ret

; B: a web that defeats enemies, one in 20 frames. SELECT: a web to stand on;
; pressed again it opens. GBA: Player_SquitterShootWeb, _SquitterWebPlatform.
Dkc2_SquitterShoots:
	ld hl, wWebDelay
	ld a, [hl]
	or a
	jr z, .shot_ready
	dec [hl]
	jr .check_platform

.shot_ready:
	ldh a, [hJoyPressed]
	bit 1, a
	jr z, .check_platform
	ld [hl], 20
	ld hl, ObjInit_Web
	call .shoot
.check_platform:
	ld hl, wWebPlatformDelay
	ld a, [hl]
	or a
	jr z, .platform_ready
	dec [hl]
	ret

.platform_ready:
	ldh a, [hJoyPressed]
	bit 2, a
	ret z
	ld hl, Dkc2_WebFlies
	call Dkc2_FindHandler
	jr z, .open
	ld hl, ObjInit_WebPlatform
.shoot:
	push hl
	rst_farcall SaveObjectPosition
	call AllocObject
	pop hl
	jr c, .done
	call InitObject
	rst_farcall MoveObjectToSavedPosition
	; its speed is added to Squitter's
	field OBJ_XVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld a, [wPlayer + OBJ_OAM_ATTR]
	and $20
	push af
	jr z, .to_right
	xor a
	sub e
	ld e, a
	ld a, 0
	sbc a, d
	ld d, a
	field OBJ_OAM_ATTR
	set 5, [hl]
.to_right:
	ld hl, wPlayer + OBJ_XVEL
	ld a, [hli]
	add a, e
	ld e, a
	ld a, [hl]
	adc a, d
	ld d, a
	field OBJ_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	; from his head
	pop af
	ld de, 12
	jr z, .got_offset
	ld de, -12
.got_offset:
	field OBJ_X
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
	; UP and DOWN bend its way
	ldh a, [hJoyHeld]
	ld e, -10
	bit 6, a
	jr nz, .got_bend
	ld e, 10
	bit 7, a
	jr nz, .got_bend
	ld e, 0
.got_bend:
	field D2_B
	ld [hl], e
	dkc2_sfx THROW
.done:
	ld bc, 0
	ret

; The web de opens; if three are open already, the oldest goes.
.open:
	ld b, d
	ld c, e
	set_state Dkc2_WebPlatform
	set_byte OBJ_LAYER, $02 ; behind him
	new_anim OBJGFX_WEB_PLATFORM
	xor a
	field OBJ_XVEL
	ld [hli], a
	ld [hl], a
	field OBJ_YVEL
	ld [hli], a
	ld [hl], a
	set_word D2_A, 300
	ld a, 30
	ld [wWebPlatformDelay], a
	call Dkc2_LimitWebs
	jr .done

; de = an object with handler hl of this bank and zero flag, or zero flag clear
Dkc2_FindHandler:
	ld a, l
	ldh [hTempY], a
	ld a, h
	ldh [hTempY + 1], a
	ld de, $0080
.next_object:
	ld hl, wObjects + OBJ_FLAGS
	add hl, de
	bit 0, [hl]
	jr z, .no
	ld hl, wObjects + OBJ_BANK
	add hl, de
	ld a, [hli]
	cp BANK(@)
	jr nz, .no
	ldh a, [hTempY]
	cp [hl]
	jr nz, .no
	inc l
	ldh a, [hTempY + 1]
	cp [hl]
	ret z
.no:
	ld hl, $0040
	add hl, de
	ld d, h
	ld e, l
	ld a, d
	cp $08
	jr nz, .next_object
	or a
	ret

; More than three webs open: the one with the least time left closes.
Dkc2_LimitWebs:
	ld bc, $0080
	ld e, 0 ; how many
	ld a, $ff
	ldh [hScratch2 + 1], a ; least time, high and low byte
	ldh [hScratch2], a
.next_object:
	field OBJ_FLAGS
	bit 0, [hl]
	jr z, .no
	field OBJ_BANK
	ld a, [hli]
	cp BANK(Dkc2_WebPlatform)
	jr nz, .no
	ld a, [hli]
	cp LOW(Dkc2_WebPlatform)
	jr nz, .no
	ld a, [hl]
	cp HIGH(Dkc2_WebPlatform)
	jr nz, .no
	field D2_A
	ld a, [hli]
	ld d, a
	or [hl]
	jr z, .no ; closing
	inc e
	ldh a, [hScratch2]
	cp d
	ldh a, [hScratch2 + 1]
	sbc a, [hl]
	jr c, .no
	ld a, d
	ldh [hScratch2], a
	ld a, [hl]
	ldh [hScratch2 + 1], a
	ld a, c
	ldh [hTempY], a
	ld a, b
	ldh [hTempY + 1], a
.no:
	ld a, c
	add a, $40
	ld c, a
	adc a, b
	sub c
	ld b, a
	cp $08
	jr nz, .next_object
	ld a, e
	cp 4
	ret c
	ldh a, [hTempY]
	ld c, a
	ldh a, [hTempY + 1]
	ld b, a
	set_word D2_A, 1
	ret

ObjInit_Web:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_LAYER, $01
	obj_handler Dkc2_Web
	obj_byte OBJ_HITBOX, OBJGFX_WEB_BOX
	obj_byte OBJ_PALETTE, OBJGFX_WEB_PAL
	obj_byte OBJ_KIND, KIND_THROWABLE
	obj_byte D2_THROW, THROW_WEB
	obj_word OBJ_XVEL, $0300
	obj_word OBJ_ANIM, OBJGFX_WEB_FLY
	obj_end

ObjInit_WebPlatform:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_LAYER, $01
	obj_handler Dkc2_WebFlies
	obj_byte OBJ_PALETTE, OBJGFX_WEB_PAL
	obj_word OBJ_XVEL, $0180
	obj_word OBJ_ANIM, OBJGFX_WEB_BALL
	obj_end

; 10/256 pixel a frame faster up or down
Dkc2_BendWeb:
	field D2_B
	ld a, [hl]
	ld e, a
	rlca
	sbc a, a
	ld d, a
	field OBJ_YVEL
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
	jp ApplyVelocity

Dkc2_Web::
	call Dkc2_BendWeb
	call Dkc2_CheckThrownContact
	field OBJ_FLAGS
	bit 0, [hl]
	jp z, NextObject ; it hit something
	jr Dkc2_AnimateFlying

Dkc2_WebFlies::
	call Dkc2_BendWeb
Dkc2_AnimateFlying:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; Open: 300 frames. GBA: SquitterWebPlatform_StatePlatform.
Dkc2_WebPlatform::
	field D2_A
	ld a, [hl]
	or a
	jr nz, .count
	inc l
	or [hl]
	jr z, .closing
	dec [hl]
	dec l
.count:
	dec [hl]
	ld a, [hli]
	or [hl]
	jr nz, .stand
	new_anim OBJGFX_WEB_VANISH
	field OBJ_ANIM_FLAGS
	set 7, [hl]
	jr .draw

.stand:
	rst_farcall Platform_Register
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

.closing:
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	jr nz, .draw
	call DeleteObject
	jp NextObject


; ---------------------------------------------------------------------------
; Rattly. He hops along as on the GBA (Diddy_StateRattly*), 16 pixels high
; ($0300, gravity $46). His jumps are Donkey Kong Land 2's, frame by frame: he
; rises at one speed while A is held, 13 frames at most, then slows down by a
; quarter of a pixel. A tap makes 49 pixels, A held 105, and 186 when he has
; coiled himself up for 36 frames, held or not. An enemy throws him up 101, or 120
; with A held.

Dkc2_RattlyJump::
	ld a, $10
	ld [wSFXQueue + 1], a
	ld hl, RATTLY_JUMP_YVEL
	ld a, 1
	jr Dkc2_RattlyLeaps

Dkc2_RattlyBounced::
	ldh a, [hJoyHeld]
	rrca
	ld hl, RATTLY_HIGH_YVEL
	jr nc, .got_speed
	ld hl, RATTLY_BOUNCE_A_YVEL
.got_speed:
	ld a, RATTLY_HOLD_ENDS
; hl = Y speed, a = wRattlyJump
Dkc2_RattlyLeaps:
	ld [wRattlyJump], a
	call Dkc2_AnimalLeap
	xor a
	ld [wPlayer + OBJ_ANIM_TIMER], a
	ld [wRattlyCharge], a
	ld a, $5c
	ld [wSFXQueue + 1], a
	ld a, $06
	ld de, OBJGFX_RATTLY_JUMP
	jp Dkc2_AnimalAnim

Dkc2_Rattly::
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr c, .lands
	ld a, [wRattlyJump]
	or a
	jr nz, .steer_jump
	ld de, $0200
	call Dkc2_AnimalSteer
	jp .in_air

; a jump goes further than he hops
.steer_jump:
	ld de, RATTLY_JUMP_XVEL
	ldh a, [hJoyHeld]
	bit 1, a
	jr z, .got_speed
	ld de, RATTLY_JUMP_B_XVEL
.got_speed:
	rst_farcall Player_SteerX
	jp .in_air

.lands:
	xor a
	ld [wRattlyJump], a
	ld de, $0200
	call Dkc2_AnimalSteer
	call Dkc2_AnimalJumps
	jr c, .jump
	ld hl, wRattlyCharge
	ldh a, [hJoyHeld]
	bit 2, a
	jr nz, .charge
	ld a, [hl]
	ld [hl], 0
	cp RATTLY_CHARGED
	jr nc, .high_jump
	ld hl, wPlayer + OBJ_TARGET_XVEL
	ld a, [hli]
	or [hl]
	jr z, .stand
	; the next hop
	ld a, $01
	ld de, OBJGFX_RATTLY_HOP
	call Dkc2_AnimalAnim
	xor a
	ld [wPlayer + OBJ_ANIM_TIMER], a
	ld hl, -$0300
	call Dkc2_AnimalLeap
	jr .in_air

.stand:
	xor a
	ld de, OBJGFX_RATTLY_IDLE
	call Dkc2_AnimalAnim
.on_ground:
	ld hl, wPlayer + OBJ_YACCEL
	ld a, $80
	ld [hli], a
	ld [hl], $00
	rst_farcall Player_ApplySlope_Entry
	ret

; SELECT held: no walking
.charge:
	ld a, [hl]
	cp RATTLY_CHARGED
	jr nc, .charged
	inc [hl]
.charged:
	xor a
	ld hl, wPlayer + OBJ_TARGET_XVEL
	ld [hli], a
	ld [hl], a
	ld a, $02
	ld de, OBJGFX_RATTLY_CHARGE
	call Dkc2_AnimalAnim
	jr .on_ground

.high_jump:
	ld a, $10
	ld [wSFXQueue + 1], a
	ld hl, RATTLY_HIGH_YVEL
	ld a, 1 << RATTLY_HIGH_BIT | 1
	call Dkc2_RattlyLeaps
	jr .in_air

.jump:
	call Dkc2_RattlyJump
.in_air:
	ld hl, wRattlyJump
	ld de, $0046
	ld a, [hl]
	or a
	jr z, .gravity ; a hop, or he walked off a ledge
	ld e, $40
	and $ff ^ 1 << RATTLY_HIGH_BIT
	cp RATTLY_HOLD_ENDS
	jr nc, .gravity
	inc [hl]
	cp RATTLY_HOLD_STARTS
	jr c, .gravity
	; not when something else, a barrel or a ceiling, has given him another speed
	ld a, HIGH(RATTLY_HIGH_YVEL + 3 * $40)
	bit RATTLY_HIGH_BIT, [hl]
	jr nz, .compare
	ldh a, [hJoyUsed]
	rrca
	jr nc, .gravity
	ld a, HIGH(RATTLY_JUMP_YVEL + 3 * $40)
.compare:
	ld hl, wPlayer + OBJ_YVEL + 1
	cp [hl]
	jr nz, .gravity
	ld e, d ; 0
.gravity:
	ld hl, wPlayer + OBJ_YACCEL
	ld a, e
	ld [hli], a
	ld [hl], d
.move:
	rst_farcall Player_Move
	ret


; ---------------------------------------------------------------------------
; Rambi's supercharge; all else about him is the first game's (PlayerRambi).
; SELECT held: he runs on the spot. Let go after RAMBI_CHARGED frames he storms
; ahead until he meets a wall or the other direction is pressed, also over a jump.
; Breakable walls give way only to this (Dkc2_TouchWall).
; GBA: Diddy_StateRambiChargeUp, _StateRambiCharge, _StateRambiChargeJump.
; Donkey Kong Land 2: RambiChargeUp, RambiChargeSpeed; the time is from there.
DEF RAMBI_CHARGED     EQU 51
DEF RAMBI_RUNS        EQU $80
DEF RAMBI_CHARGE_XVEL EQU $0380

; For PlayerRambi, which goes on by itself if wRambiCharge is 0 then
Rambi_Charge::
	call Rambi_IsCharging
	jr c, .runs
	ldh a, [hJoyHeld]
	bit 2, a
	jr z, .let_go
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .stop
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	cp $83 ; his butt with the horn
	jr z, .stop
	ld a, [hl]
	cp RAMBI_CHARGED
	jr nc, .full
	inc [hl]
.full:
	ld de, 0
	call Rambi_SetTarget
	jr Rambi_Gallop

.let_go:
	ld a, [hl]
	cp RAMBI_CHARGED
	jr c, .stop
	ld [hl], RAMBI_RUNS
	ld a, $64
	ld [wSFXQueue + 1], a
	jr .go_on

.stop:
	ld [hl], 0
	ret

.runs:
	call Rambi_MeetsWall
	jr c, Rambi_HitsWall
	call Rambi_HeldBack
	jr c, .stop
	; up a slope that is too steep to walk
	ld a, [wPlayer + OBJ_TERRAIN_B]
	ld e, a
	and $07
	cp $06
	jr c, .check_jump
	ld a, [wPlayer + OBJ_OAM_ATTR]
	rrca
	rrca
	xor e ; bit 3: rises to the left
	bit 3, a
	jr z, .stop
	jr .go_on

.check_jump:
	call Dkc2_AnimalJumps
	jr nc, .go_on
	ld a, $68
	ld [wSFXQueue + 1], a
	rst_farcall PlayerRambi_Jump
	ret

.go_on:
	call Rambi_Storm
	; fall through

; The gallop: the first game has this script, twice as fast as his walk, but
; plays it nowhere
Rambi_Gallop:
	ld a, $02
	ld de, Anim_Unused_3
	call Dkc2_AnimalAnim
	ld a, [wFrameCounter]
	and $07
	ret nz
	ld a, $60
	ld [wSFXQueue + 3], a
	ret

Rambi_HitsWall:
	xor a
	ld [wRambiCharge], a
	ld hl, wPlayer + OBJ_XVEL
	ld [hli], a
	ld [hl], a
	ld a, $5a
	ld [wSFXQueue + 3], a
	ret

; For PlayerRambi_InAir
Rambi_SteerInAir::
	call Rambi_IsCharging
	jr nc, .steer
	call Rambi_MeetsWall
	jr c, Rambi_HitsWall
	call Rambi_HeldBack
	jr nc, Rambi_Storm
	xor a
	ld [wRambiCharge], a
.steer:
	ld de, $0200
	rst_farcall Player_SteerX
	ret

; At full speed at once
Rambi_Storm:
	ld de, RAMBI_CHARGE_XVEL
	ld a, [wPlayer + OBJ_OAM_ATTR]
	bit 5, a
	jr z, Rambi_SetSpeed
	ld de, -RAMBI_CHARGE_XVEL
Rambi_SetSpeed:
	ld hl, wPlayer + OBJ_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
Rambi_SetTarget:
	ld hl, wPlayer + OBJ_TARGET_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

; hl = wRambiCharge, carry = he storms. Whatever took him out of it (a hit, a cannon,
; another room) ends it: then some frames are missing.
Rambi_IsCharging:
	ld hl, wRambiFrame
	ld a, [wFrameCounter]
	ld e, a
	sub [hl]
	ld [hl], e
	ld hl, wRambiCharge
	cp 8
	jr c, .goes_on
	ld [hl], 0
.goes_on:
	ld a, [hl]
	rlca
	ret

; Carry = there is a wall
Rambi_MeetsWall:
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	rrca
	ret

; Carry = the other direction is held
Rambi_HeldBack:
	ldh a, [hJoyHeld]
	ld e, a
	ld a, [wPlayer + OBJ_OAM_ATTR]
	bit 5, a
	ld a, e
	jr z, .right
	swap a ; bit 4 to bit 0
	rrca
	ret

.right:
	swap a ; bit 5 to bit 1
	rrca
	rrca
	ret


; ---------------------------------------------------------------------------
; Enguarde's dash. SELECT held without a direction: he draws back. Let go after
; ENGUARDE_CHARGED frames he shoots ahead for ENGUARDE_DASHES frames, or until he
; meets a wall or the other direction is pressed.
; Donkey Kong Land 2: EnguardeChargeUp, Anim_Enguarde_Dash; times and speed are from
; there. GBA: Diddy_StateEnguardeCharge, _StateEnguardeSuperDash (no end but a wall).
DEF ENGUARDE_CHARGED   EQU 36
DEF ENGUARDE_DASHES    EQU 57
DEF ENGUARDE_DASH_XVEL EQU $03f0

; For PlayerEnguarde, which only sees to up and down if wRambiCharge is not 0 then
Enguarde_Charge::
	call Rambi_IsCharging
	jr c, .dashes
	ldh a, [hJoyHeld]
	bit 2, a
	jr z, .let_go
	ld e, a
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	rlca
	ret c ; he stabs or turns
	ld a, [hl]
	or a
	jr nz, .draws_back
	ld a, e
	and $f0
	ret nz
	ld a, [hl]
.draws_back:
	cp ENGUARDE_CHARGED
	jr nc, .full
	inc [hl]
.full:
	ld de, 0
	call Rambi_SetTarget
	ld a, $16
	ld de, Anim_Dkc2_Enguarde_Charge
	jp Dkc2_AnimalAnim

.let_go:
	ld a, [hl]
	or a
	ret z
	cp ENGUARDE_CHARGED
	jr c, .over
	ld [hl], RAMBI_RUNS
	ld a, $62
	ld [wSFXQueue + 1], a
	ld a, $17
	ld de, Anim_Dkc2_Enguarde_Dash
	call Dkc2_AnimalAnim
	jr .go_on

.dashes:
	call Rambi_MeetsWall
	jr c, .wall
	call Rambi_HeldBack
	jr c, .over
	inc [hl]
	ld a, [hl]
	cp RAMBI_RUNS + ENGUARDE_DASHES
	jr nc, .over
.go_on:
	ld de, ENGUARDE_DASH_XVEL
	ld a, [wPlayer + OBJ_OAM_ATTR]
	bit 5, a
	jr z, .got_speed
	ld de, -ENGUARDE_DASH_XVEL
.got_speed:
	jp Rambi_SetSpeed

.wall:
	call Rambi_HitsWall
.over:
	xor a
	ld [wRambiCharge], a
	ld a, $15
	ld de, Anim_PlayerEnguarde_1
	jp Dkc2_AnimalAnim


; ---------------------------------------------------------------------------
; Squawks. GBA: Diddy_StateSquawks with class $19.

Dkc2_Squawks::
	ldh a, [hJoyHeld]
	bit 1, a
	ld de, $0240
	call Dkc2_AnimalSteer
	ld hl, wSquawksPurple
	ld a, [hl]
	or a
	jr nz, .purple
	; a flap: harder with UP held, hardly with DOWN
	ldh a, [hJoyPressed]
	rrca
	jr nc, .no_flap
	ld a, $68
	ld [wSFXQueue + 1], a
	ldh a, [hJoyHeld]
	ld de, -$0280
	bit 6, a
	jr nz, .flap
	ld de, -$00c0
	bit 7, a
	jr nz, .flap
	ld de, -$0180
.flap:
	ld hl, wPlayer + OBJ_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
.no_flap:
	; how fast he sinks
	ldh a, [hJoyHeld]
	ld de, $00c0
	ld l, $0a
	bit 6, a
	jr nz, .got_fall
	ld de, $0120
	bit 7, a
	jr z, .got_fall
	ld de, $0200
	ld l, $0f
.got_fall:
	ld a, l
	ld hl, wPlayer + OBJ_YACCEL
	ld [hli], a
	ld [hl], 0
	ld hl, wPlayer + OBJ_TARGET_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	; off the ground again
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .move
	ld hl, wPlayer + OBJ_YVEL
	ld a, LOW(-$00c0)
	ld [hli], a
	ld [hl], HIGH(-$00c0)
.move:
	rst_farcall Player_Move
	; B: an egg, one in 20 frames
	ld hl, wWebDelay
	ld a, [hl]
	or a
	jr z, .ready
	dec [hl]
	ret

.ready:
	ldh a, [hJoyPressed]
	bit 1, a
	ret z
	ld [hl], 20
	ld hl, wPlayer + OBJ_ANIM
	ld [hl], LOW(OBJGFX_SQUAWKS_SHOOT)
	inc l
	ld [hl], HIGH(OBJGFX_SQUAWKS_SHOOT)
	xor a
	ld [wPlayer + OBJ_ANIM_TIMER], a
	ld hl, ObjInit_SquawksEgg
	jp Dkc2_SquitterShoots.shoot

; The violet one can only sink, slower with UP and faster with DOWN held, and has
; no eggs. Some time after he has got tired (W5_SquawksTires) he leaves.
.purple:
	dec a
	jr z, .sinks
	dec [hl]
	dec a
	jr z, .leaves
.sinks:
	ldh a, [hJoyHeld]
	ld de, $00c0
	bit 6, a
	jr nz, .sink_speed
	ld de, $0100
	bit 7, a
	jr z, .sink_speed
	ld de, $0180
.sink_speed:
	ld hl, wPlayer + OBJ_YACCEL
	ld a, $0a
	ld [hli], a
	ld [hl], 0
	ld hl, wPlayer + OBJ_TARGET_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	rst_farcall Player_Move
	ret

.leaves:
	ld a, $1e
	ld [wSFXQueue + 1], a
	rst_farcall Player_LeaveAnimal
	ret

ObjInit_SquawksEgg:
	obj_include ObjInit_Web
	obj_handler Dkc2_SquawksEgg
	obj_byte OBJ_PALETTE, OBJGFX_SQUAWKSEGG_PAL
	obj_word OBJ_ANIM, OBJGFX_SQUAWKSEGG_ANIM
	obj_word OBJ_YVEL, -$0080
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_end

; Falls faster and faster. GBA: SquawksEgg_Update (there it flies off what it
; has hit).
Dkc2_SquawksEgg::
	field D2_A
	ld a, [hl]
	cp $28
	jr nc, .falls
	add a, 2
	ld [hl], a
.falls:
	ld e, a
	field OBJ_YVEL
	ld a, [hl]
	add a, e
	ld [hli], a
	jr nc, .move
	inc [hl]
.move:
	call ApplyVelocity
	call Dkc2_CheckThrownContact
	field OBJ_FLAGS
	bit 0, [hl]
	jp z, NextObject
	jp Dkc2_AnimateFlying

; Without a picture: the camera stops following up and down when the Kong is
; himself again.
ObjInit_SquawksCamera:
	obj_byte OBJ_FLAGS, $01
	obj_handler Dkc2_SquawksCamera
	obj_end

Dkc2_SquawksCamera::
	ld a, [wPlayer + PLAYER_ANIMAL]
	cp ANIMAL_SQUAWKS
	jp z, NextObject
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	or a
	jr nz, .done
	ld hl, wPlayer + PLAYER_STATE
	res 0, [hl]
.done:
	call DeleteObject
	jp NextObject


; ---------------------------------------------------------------------------
; Crates, and animals that wait without one (ANIMAL_OPEN bits 0 and 1 = 0). D2_B = the
; animal, as in PLAYER_ANIMAL. As the first game's AnimalCrate: they are back
; when the player has lost the animal, or got off.

Dkc2_AnimalWaits::
	field OBJ_SPAWN_INDEX
	ld l, [hl]
	ld h, HIGH(sLevelObjState)
	bit 2, [hl]
	jr z, .draw
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	jr nz, .hidden
	res 2, [hl]
	set_byte OBJ_COLLISION, $08
	field OBJ_FLAGS
	set 4, [hl]
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

.hidden:
	field OBJ_FLAGS
	res 4, [hl]
	set_byte OBJ_COLLISION, $00
	jr .draw

Dkc2_TouchAnimal::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	; an animal can become another one, but only in a barrel: Toxic Tower
	field ANIMAL_OPEN
	bit 1, [hl]
	jr nz, .not_riding
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	ret nz
.not_riding:
	ld a, [wPlayer + PLAYER_STATE]
	rlca
	ret c
	; from above, and not rolling; Enguarde and barrels from any side
	field ANIMAL_OPEN
	bit 1, [hl]
	jr nz, .open
	field D2_B
	ld a, [hl]
	cp $28
	jr z, .open
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	ret c
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ret c
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	and $7f
	cp $03
	ret z
	cp $04
	ret z
.open:
	set_state Dkc2_AnimalOpens
	set_byte OBJ_COLLISION, $00
	set_byte OBJ_LAYER, $00
	set_byte D2_TIMER, 1
	field ANIMAL_OPEN
	ld a, [hl]
	bit 1, a
	jr nz, .in_barrel
	rrca
	jr nc, .frozen
	set_byte D2_TIMER, 24
	new_anim OBJGFX_CRATE_OPEN
	jr .frozen

.in_barrel:
	set_byte D2_TIMER, BARREL_SHAKES
	ld a, $5e
	ld [wSFXQueue + 3], a

.frozen:
	; everything else waits
	ldh a, [hObjectRunMask]
	and $fc
	or $02
	ldh [hObjectRunMask], a
	ld hl, wPlayer + OBJ_FLAGS
	res 4, [hl]
	xor a
	ld [wPlayer + OBJ_COLLISION], a
	ldh [hContactMask], a
	rst_farcall SaveObjectPosition
	push bc
	ld bc, $0000
	rst_farcall MoveObjectToSavedPosition
	pop bc
	ret

DEF BARREL_SHAKES EQU 90 ; GBA: AnimalBarrel_StateShake

Dkc2_AnimalOpens::
	field D2_TIMER
	dec [hl]
	jr z, .opened
	; a barrel shakes a pixel to both sides
	field ANIMAL_OPEN
	bit 1, [hl]
	jr z, .no_barrel
	field D2_TIMER
	ld a, [hl]
	and $03
	cp 2 ; 3 and 1: to the right and back
	jr z, .no_barrel
	or a
	jr z, .no_barrel
	field OBJ_X
	dec a
	jr z, .back
	inc [hl]
	jr nz, .no_barrel
	inc l
	inc [hl]
	jr .no_barrel

.back:
	ld a, [hl]
	sub 1
	ld [hli], a
	jr nc, .no_barrel
	dec [hl]
.no_barrel:
	call AnimateObject
	jp NextObject

.opened:
	rst_farcall Player_DropCarried
	field OBJ_SPAWN_INDEX
	ld a, [hl]
	ld [wPlayer + PLAYER_HELD_OBJECT], a
	ld l, a
	ld h, HIGH(sLevelObjState)
	set 2, [hl]
	field ANIMAL_OPEN
	ld a, [hl]
	ldh [hScratch2 + 1], a
	field D2_B
	ld a, [hl]
	push af
	call DeleteObject
	pop af
	push bc
	ld bc, $0000
	ld [wPlayer + PLAYER_ANIMAL], a
	cp ANIMAL_SQUITTER
	jr z, .squitter
	cp $28
	jr z, .enguarde
	cp $08
	jr z, .rambi
	ldh a, [hScratch2 + 1]
	cp ANIMAL_PURPLE
	ld a, 1
	jr z, .got_colour
	xor a
.got_colour:
	ld [wSquawksPurple], a
	call Dkc2_SetRattlyOrSquawks
	jr .mounted

.squitter:
	call Dkc2_SetSquitter
	jr .mounted

.enguarde:
	ld a, [wKongs]
	and $03
	or $28
	ld [wKongs], a
	rst_farcall Player_SetEnguarde
	jr .mounted

.rambi:
	ld a, [wKongs]
	and $03
	or $08
	ld [wKongs], a
	rst_farcall Player_SetRambi
.mounted:
	pop bc
	; he stays an animal in a bonus room and on the way back to the level, but for
	; room 108 (Dkc2_GoesBack). GBA: Player_SaveRiddenAnimal
	; a barrel, not an animal: he stays one
	ldh a, [hScratch2 + 1]
	cp 2
	jr nz, .rides
	ld hl, wKongs
	set KONGS_FORM_BIT, [hl]
.rides:
	ldh a, [hObjectRunMask]
	and $fc
	or $01
	ldh [hObjectRunMask], a
	ld a, $01
	ld [wPlayer + OBJ_COLLISION], a
	jp NextObject


; ---------------------------------------------------------------------------
; No-animal sign: the animal D2_A disappears when it gets past it, for a prize
; (D2_B, CHEST_*). SIGN_LEFT: the way leads to the left. GBA: NoAnimalSign.

Dkc2_NoAnimalSign::
	field OBJ_SPAWN_INDEX
	ld l, [hl]
	ld h, HIGH(sLevelObjState)
	bit 2, [hl]
	jr nz, .draw ; has done its work
	ld a, [wPlayer + PLAYER_ANIMAL]
	ld e, a
	field D2_A
	ld a, [hl]
	cp e
	jr nz, .draw
	; not below the sign (8 pixels are left for the ground), nor above SIGN_TOP
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	sub 8
	ld e, a
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, 0
	ld d, a
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	jr c, .draw
	field SIGN_TOP
	ld a, d
	or a
	jr nz, .low_enough
	ld a, e
	cp [hl]
	jr c, .draw
.low_enough:
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	ld e, a
	ld a, [hli]
	sub e
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	ld d, a
	ld a, [hl]
	sbc a, d
	ld d, a
	or e
	jr z, .draw
	; de = sign - player
	field SIGN_LEFT
	ld a, d
	rlca
	sbc a, a ; $ff = the player is to the right
	inc a
	cp [hl]
	jr nz, .draw
	or a
	jr nz, .past_it
	field SIGN_REACH ; sign - player + reach < 0: too far
	ld a, [hli]
	add a, e
	ld a, [hl]
	adc a, d
	rlca
	jr c, .draw
.past_it:
	field OBJ_SPAWN_INDEX
	ld l, [hl]
	ld h, HIGH(sLevelObjState)
	set 2, [hl]
	call Dkc2_ReleaseChestItem
	push bc
	ld bc, $0000
	rst_farcall Player_LeaveAnimal
	pop bc
	ld a, $1e
	ld [wSFXQueue + 1], a
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject
