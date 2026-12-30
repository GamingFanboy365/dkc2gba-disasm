; Donkey Kong Country 2: what stands and rides on the rails besides the carts
; (objects_cart.asm): the race of Rickety Race, the gates of Target Terror and
; the Klanks who throw barrels there.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/objects_cart.inc"

SECTION "DKC2 things on rails", ROMX, BANK[DKC2_CART_BANK]

; Zero flag set = the object that touched is the Kong in his cart
Rail_IsCart:
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp $04
	ret

; Barrels fly in pieces where the object bc is.
Rail_Break:
	ld a, OBJGFX_SFX_BURST
	ld [wSFXQueue + OBJGFX_SFX_BURST_CH], a
	rst_farcall SpawnBarrelDebris
	ret

; ---------------------------------------------------------------------------
; Barrels with a plus or a minus: a cart that breaks one goes as fast as it can,
; or back. D2_A = the lowest speed from then on. GBA: CartObstacle, SkullCart_Update

Rail_TouchSign::
	call Rail_IsCart
	ret nz
	field D2_A
	ld a, [hli]
	ld d, [hl]
	ld e, a
	cart_field CART2_CRUISE
	ld a, e
	ld [hli], a
	ld a, d
	ld [hli], a
	rlca
	jr c, .got_speed ; minus: at that speed
	push hl
	cart_field CART2_MAX
	ld a, [hli]
	ld d, [hl]
	ld e, a
	pop hl
.got_speed:
	ld a, e
	ld [hli], a
	ld [hl], d
	call Rail_Break
	jp DeleteObjectForGood

; ---------------------------------------------------------------------------
; The race. wRace is 0 until the light is green; from then on it has two
; numbers: the Kongs' place, 10 at first, and how many are left of the rivals
; that have not been met, + 1. There is one rival at a time: who is overtaken
; brakes and stays behind, and the next one is met further on.
; GBA: SkullCartB_Init185, SkullCartB_SetupRace, StartLight_*

DEF RACE_BEGINS EQU $aa

; For the numbers 10 to 2 of rivals left: the highest and the first speed
Rail_RivalSpeeds:
	dw $03a0, $0000
	dw $03b0, $01d8
	dw $03c0, $01e0
	dw $03d0, $01e8
	dw $03e0, $022e
	dw $03f0, $01f8
	dw $0400, $02e0
	dw $0410, $02cb
	dw $0420, $0318

Rail_Rival::
	call Cart_LoadGreen
	; one at a time, but for those who fall already
	ld hl, wObjects
	ld d, 32
.search:
	push hl
	ld a, [hli]
	xor 1
	rrca
	jr c, .checked ; no object, carry set and zero clear
	ld a, [hli]
	cp BANK(Rail_RivalRides)
	jr nz, .checked
	ld a, [hli]
	cp LOW(Rail_RivalRides)
	jr nz, .checked
	ld a, [hl]
	cp HIGH(Rail_RivalRides)
.checked:
	pop hl
	jr z, .too_many
	ld a, l
	add a, OBJ_SIZE
	ld l, a
	jr nc, .same_page
	inc h
.same_page:
	dec d
	jr nz, .search
	jr .alone

.too_many:
	call DeleteObjectForGood
	jp NextObject

.alone:
	call MarkObjectSpawnDone
	; after a restart further on the race has been begun
	field RIVAL_NUMBER
	ld a, [wRace]
	or a
	jr nz, .running
	ld a, [hl]
	or a
	jr z, .got_place ; the first one waits for the light
	ld a, 10
	sub [hl]
	swap a
	or 10
	ld [wRace], a
.running:
	swap a
	and $0f
	ld e, a
	ld a, 10
	sub e
.got_place:
	add a, a
	add a, a
	add a, LOW(Rail_RivalSpeeds)
	ld e, a
	adc a, HIGH(Rail_RivalSpeeds)
	sub e
	ld d, a
	field CART2_MAX
	ld a, [de]
	ld [hli], a
	inc de
	ld a, [de]
	ld [hli], a
	inc de
	xor a
	ld [hli], a ; CART2_CRUISE
	ld [hli], a
	ld a, [de]
	ld [hli], a ; CART2_SPEED
	inc de
	ld a, [de]
	ld [hl], a
	call Cart_AddRider
	set_state Rail_RivalRides
	jp NextObject

Rail_RivalRides::
	ld a, [wRace]
	or a
	jp z, .ahead
	field CART2_MAX
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl ; CART2_CRUISE
	inc l
	inc l
	ld a, [hli]
	ld h, [hl]
	ld l, a
	; hl = speed, de = highest
	ld a, l
	sub e
	ld a, h
	sbc a, d
	jr nc, .fast_enough
	inc hl
	inc hl
	inc hl
.fast_enough:
	ld d, h
	ld e, l
	pop hl
	; it never gets slower again
	ld a, [hli]
	sub e
	ld a, [hld]
	sbc a, d
	jr nc, .got_lowest
	ld a, e
	ld [hli], a
	ld [hl], d
	dec l
.got_lowest:
	inc l
	inc l
	ld a, e
	ld [hli], a
	ld [hl], d
	; has the Kong overtaken it?
	ld de, wPlayer + OBJ_X
	field OBJ_X
	ld a, [de]
	sub [hl]
	inc e
	inc l
	ld a, [de]
	sbc a, [hl]
	jr c, .ahead
	call Rail_CountRival
	; it brakes. GBA: SkullCartB_SlowDown
	field CART2_CRUISE
	xor a
	ld [hli], a
	ld [hli], a
	ld a, [hl]
	sub $20
	ld [hli], a
	jr nc, .ahead
	dec [hl]
.ahead:
	field OBJ_CONTACT
	ld a, [hl]
	push af
	call Cart_Roll
	pop af
	rrca
	jr nc, .draw
	field OBJ_CONTACT
	bit 0, [hl]
	jr nz, .draw
	; the rail ends: it jumps. GBA: SkullCartB_StateJump
	ld de, -$0600
	field OBJ_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	ld e, $64
	call Cart_SetGravity
.draw:
	call Cart_DrawRider
	call Rail_IsRivalGone
	jp nc, NextObject
	call Rail_CountRival
	call Cart_DeleteRider
	call DeleteObject
	jp NextObject

; carry = it was overtaken and is off the screen, or fell down or left the level
Rail_IsRivalGone:
	field RIVAL_END
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_X
	ld a, e
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	ret c
	ld hl, hCameraX
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_X
	ld a, [hli]
	sub e
	ld e, a
	ld a, [hl]
	sbc a, d
	ld d, a
	field RIVAL_COUNTED
	ld a, [hl]
	or a
	jr z, .y
	ld hl, 40
	add hl, de
	ld a, h
	or a
	jr nz, .gone
	ld a, l
	cp 160 + 80
	jr nc, .gone
.y:
	field OBJ_CONTACT
	bit 0, [hl]
	jr nz, .no
	ld hl, wPlayer + OBJ_Y
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_Y
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	jr c, .no ; above him
	or a
	ret z
.gone:
	scf
	ret

.no:
	or a
	ret

; The rival bc is overtaken, beaten or gone: the Kongs gain a place, which shows
; for two seconds. GBA: StartLight_Trigger
Rail_CountRival:
	field RIVAL_COUNTED
	ld a, [hl]
	or a
	ret nz
	inc [hl]
	ld hl, wRace
	ld a, [hl]
	sub $11
	ld [hl], a
	push bc
	call AllocObject
	ld hl, .init
	call nc, InitObject
	pop bc
	ret

.init:
	obj_byte OBJ_FLAGS, $19
	obj_handler Rail_Place
	obj_byte OBJ_LAYER, 0
	obj_byte OBJ_PALETTE, OBJGFX_RACEPLACE_PAL
	obj_byte D2_TIMER, 128
	obj_end

Rail_Places:
	FOR N, 1, 10
		dw Frame_Dkc2_RacePlace_Place_{d:N}
	ENDR

; The flag with the number of the place
Rail_Place::
	field D2_A
	ld a, [wRace]
	and $0f
	ld e, a
	ld a, [hl]
	or a
	jr nz, .has_number
	ld [hl], e
	dec e
	push hl
	ld d, 0
	ld hl, Rail_Places
	add hl, de
	add hl, de
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_FRAME
	ld a, e
	ld [hli], a
	ld [hl], d
	pop hl
	jr .show

.has_number:
	cp e
	jr nz, .delete ; there is a newer one
.show:
	field D2_TIMER
	dec [hl]
	jr z, .delete
	ld a, [hl]
	and $08
	jr z, .next
	ld de, 72 << 8 | 36 ; 60 on the GBA: here the cart would be behind it
	call Rail_PutOnScreen
	call DrawObject
.next:
	jp NextObject

.delete:
	call DeleteObject
	jp NextObject

; Object bc, one that does not move with the map (OBJ_FLAGS bit 3), to column d
; of the screen; e = the line, signed
Rail_PutOnScreen:
	field OBJ_X
	ld a, d
	ld [hli], a
	ld [hl], 0
	field OBJ_Y
	ld a, e
	ld [hli], a
	rlca
	sbc a, a
	ld [hl], a
	ret

; Dkc2_Touch: the Kong's cart runs into a rival's. Coming down on it beats it;
; from behind, his own cart gets slower than it is.
; GBA: SkullCart_HandleContacts, SkullCart_BumpForward
Rail_TouchRival::
	call Rail_IsCart
	ret nz
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr c, .bump
	; is he above it? The bottom of his box above 72 % of its box
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	inc l
	ld e, a
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, [hl]
	jr nc, .bump
	ld a, e
	cp -RIVAL_LANDING
	jr nc, .bump
	; beaten
	ld a, [wRace]
	and $0f
	ld e, a
	rst_farcall Dkc2_GiveRacePrize ; uses no field that is still needed
	call Rail_CountRival
	call Cart_DefeatKlank
	; and the cart bounces off. GBA: SkullCart_StateHit
	cart_field CART2_AIR
	ld [hl], 1 << CART2_HIT_BIT
	ld hl, wPlayer + OBJ_YVEL
	ld a, LOW(-CART2_JUMP)
	ld [hli], a
	ld [hl], HIGH(-CART2_JUMP)
	ret

.bump:
	ld a, [wPlayer + OBJ_X]
	field OBJ_X
	sub [hl]
	inc l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	ret nc ; it is behind him
	ld a, [wFrameCounter]
	and $07
	jr nz, .silent
	ld a, $32
	ld [wSFXQueue + 1], a
.silent:
	field CART2_SPEED
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld a, 9 << 4
	call Cart_Scale
	ld d, h
	ld e, l
	cart_field CART2_CRUISE
	ld a, e
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	jr c, .slower
	inc l
	jr .set_speed

.slower:
	dec l
	ld a, e
	ld [hli], a
	ld a, d
	ld [hli], a
.set_speed:
	ld a, e
	ld [hli], a
	ld [hl], d
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ret c
	field OBJ_XVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld a, $c0
	call Cart_Scale
	ld a, l
	ld [wPlayer + OBJ_XVEL], a
	ld a, h
	ld [wPlayer + OBJ_XVEL + 1], a
	ret

; The light. It comes down when a Kong sits in his cart; when it is green the
; race begins. It hangs in the picture: D2_A = its line in 256ths, D2_TIMER.
Rail_StartLight::
	ld a, [wRace]
	or a
	jr nz, Rail_DeleteLight
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp $04
	jr nz, .wait
	set_word D2_A, -$2000
	set_byte OBJ_FLAGS, $19
	set_state Rail_LightComes
.wait:
	jp NextObject

Rail_DeleteLight:
	call DeleteObjectForGood
	jp NextObject

Rail_LightComes::
	ld de, $0180
	call Rail_MoveLight
	bit 7, d
	jr nz, .draw
	ld a, d
	cp $20
	jr c, .draw
	set_byte D2_TIMER, 30
	set_byte D2_B, 0
	set_state Rail_LightCounts
.draw:
	call DrawObject
	jp NextObject

Rail_Lights:
	dw Frame_Dkc2_StartLight_Off_1, Frame_Dkc2_StartLight_One_1, Frame_Dkc2_StartLight_Two_1, Frame_Dkc2_StartLight_Go_1

Rail_LightCounts::
	ld de, 0
	call Rail_MoveLight
	field D2_TIMER
	dec [hl]
	jr nz, .draw
	ld [hl], 43
	field D2_B
	ld a, [hl]
	inc [hl]
	cp 4
	jr z, .done
	push af
	cp 3
	jr nz, .not_green
	ld a, RACE_BEGINS
	ld [wRace], a
.not_green:
	or a
	jr z, .silent
	ld a, OBJGFX_SFX_TICK
	ld [wSFXQueue + OBJGFX_SFX_TICK_CH], a
.silent:
	pop af
	add a, a
	add a, LOW(Rail_Lights)
	ld l, a
	adc a, HIGH(Rail_Lights)
	sub l
	ld h, a
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_FRAME
	ld a, e
	ld [hli], a
	ld [hl], d
	jr .draw

.done:
	set_byte D2_TIMER, 30
	set_state Rail_LightLeaves
.draw:
	call DrawObject
	jp NextObject

Rail_LightLeaves::
	field D2_TIMER
	ld de, 0
	ld a, [hl]
	or a
	jr z, .up
	dec [hl]
	jr .move

.up:
	ld de, -$0180
.move:
	call Rail_MoveLight
	bit 7, d
	jr z, .draw
	ld a, d
	cp -$1f
	jp c, Rail_DeleteLight
.draw:
	call DrawObject
	jp NextObject

; It moves down by de 256ths; de = where it is then
Rail_MoveLight:
	field D2_A
	ld a, [hl]
	add a, e
	ld [hli], a
	ld e, a
	ld a, [hl]
	adc a, d
	ld [hl], a
	ld d, a
	push de
	ld e, d
	ld d, 133 ; 200 of the GBA's 240
	call Rail_PutOnScreen
	pop de
	ret

; ---------------------------------------------------------------------------
; Target Terror. A barrel with a tick or a cross moves the gate and the light
; of its group when the Kong's cart hits it: with the tick showing, the gate
; ahead is down and the light is red. D2_A = 1 with the tick, D2_B = group.
; GBA: TickBarrel_*, TargetTerrorGate_*, TargetLight_*

DEF GATE_BARREL EQU D2_A ; (word) slot of the barrel, 0 = it is not there
DEF GATE_GROUP  EQU D2_B
DEF GATE_DOWN   EQU D2_B + 1 ; 1: it is down, or on its way there; the barrel's word if it is there
DEF GATE_AT     EQU D2_TIMER ; pixels below its place; of the light: frames of blinking left
DEF GATE_DEPTH  EQU 52

Rail_TouchTick::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz ; the Kong
	field D2_A
	ld a, [hl]
	xor 1
	ld [hl], a
	call Rail_Break
	set_byte OBJ_COLLISION, 0
	set_byte OBJ_FLAGS, $01
	set_state Rail_TickIsHit
	jp MarkObjectSpawnDone

; It stays for its gate until that is behind the Kong too.
Rail_Tick::
	call AnimateObject
	jr Rail_TickStays

; hit: unseen
Rail_TickIsHit::
Rail_TickStays:
	call Rail_IsFarBehind
	call c, DeleteObject
	jp NextObject

; carry = the object bc is 512 pixels or more to the left of the Kong
Rail_IsFarBehind:
	ld de, wPlayer + OBJ_X
	field OBJ_X
	ld a, [de]
	sub [hl]
	inc e
	inc l
	ld a, [de]
	sbc a, [hl]
	jr c, .no
	cp 2
	ccf
	ret

.no:
	or a
	ret

; Finds the barrel of the gate or light bc.
Rail_FindBarrel:
	field GATE_GROUP
	ld e, [hl]
	ld hl, wObjects + D2_TOUCH
	ld d, 32
.search:
	; its touch handler is what tells it
	push hl
	ld a, l
	sub D2_TOUCH
	ld l, a
	bit 0, [hl]
	pop hl
	jr z, .next
	ld a, [hli]
	cp LOW(Rail_TouchTick)
	ld a, [hld]
	jr nz, .next
	cp HIGH(Rail_TouchTick)
	jr nz, .next
	push hl
	ld a, l
	add a, D2_B - D2_TOUCH
	ld l, a
	ld a, [hl]
	cp e
	pop hl
	jr nz, .next
	; found
	ld de, -(wObjects + D2_TOUCH)
	add hl, de
	ld d, h
	ld e, l
	field GATE_BARREL
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

.next:
	push de
	ld de, OBJ_SIZE
	add hl, de
	pop de
	dec d
	jr nz, .search
	ret

; a = 1: the gate of bc's group goes or is down
Rail_IsGateDown:
	field GATE_BARREL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	or d
	jr z, .alone
	ld hl, wObjects + D2_A
	add hl, de
	ld e, [hl]
	field GATE_DOWN
	ld [hl], e
.alone:
	field GATE_DOWN
	ld a, [hl]
	ret

Rail_Gate::
	call Rail_FindBarrel
	call Rail_IsGateDown
	or a
	jr z, .up
	ld a, GATE_DEPTH
	call Rail_LowerGate
.up:
	set_state Rail_GateMoves
	jp NextObject

; a = pixels, may be below 0
Rail_LowerGate:
	ld e, a
	rlca
	sbc a, a
	ld d, a
	field GATE_AT
	ld a, [hl]
	add a, e
	ld [hl], a
	field OBJ_Y
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
	ret

Rail_GateMoves::
	call Rail_IsGateDown
	or a
	ld e, 0
	jr z, .got_aim
	ld e, GATE_DEPTH
.got_aim:
	field GATE_AT
	ld a, [hl]
	cp e
	jr z, .there
	push af
	; it starts to move
	or a
	jr z, .starts
	cp GATE_DEPTH
	jr nz, .on_its_way
.starts:
	ld a, OBJGFX_SFX_GATE
	ld [wSFXQueue + OBJGFX_SFX_GATE_CH], a
.on_its_way:
	pop af
	ld a, 2
	jr c, .move
	ld a, -2
.move:
	call Rail_LowerGate
.there:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; Dkc2_Touch: his cart runs into the gate, which opens, and rolls back a little.
Rail_TouchGate::
	call Rail_IsCart
	ret nz
	cart_field CART2_AIR
	bit CART2_BACK_BIT, [hl]
	ret nz
	field GATE_BARREL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	or d
	jr z, .alone
	ld hl, wObjects + D2_A
	add hl, de
	ld [hl], 0
.alone:
	set_byte GATE_DOWN, 0
	; fallthrough

; The Kong's cart is thrown back. Haunted Hall's gates do that too.
; GBA: SkullCart_StateLaunch
Rail_ThrowBack::
	ld a, $36
	ld [wSFXQueue + 1], a
	cart_field CART2_AIR
	ld [hl], 1 << CART2_BACK_BIT
	ld hl, wPlayer + OBJ_XVEL
	xor a
	sub [hl]
	ld [hli], a
	ld a, 0
	sbc a, [hl]
	ld [hl], a
	ld hl, wPlayer + OBJ_CONTACT
	set 0, [hl]
	ret

; The light: red as long as the gate is down; blinks for half a second when
; that changes.
Rail_TargetLight::
	call Rail_FindBarrel
	call Rail_IsGateDown
	field D2_THROW
	ld [hl], a
	set_state Rail_TargetLightOn
	jp NextObject

Rail_TargetLightOn::
	call Rail_IsGateDown
	ld e, a
	field D2_THROW ; what it showed
	ld a, [hl]
	cp e
	jr z, .same
	ld [hl], e
	field GATE_AT
	ld [hl], 32
.same:
	field GATE_AT
	ld a, [hl]
	or a
	jr z, .steady
	dec [hl]
	bit 3, a
	jr .shown

.steady:
	ld a, e
	or a
.shown:
	call nz, AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; ---------------------------------------------------------------------------
; Klanks who ride ahead of the Kong, as fast as he, and throw a barrel at him at
; the places in THROW_AT. GBA: SkullCartB_Init186, class 187, SkullCartBarrel_*

DEF THROW_FRAMES  EQU 30
DEF THROW_STARTS  EQU 18 ; a barrel is in his hands from here ...
DEF THROW_ENDS    EQU 26 ; ... to here

Rail_Thrower::
	call Cart_LoadGreen
	call Cart_Roll ; onto its rail
	call Cart_ShowSlope
	; 104 pixels ahead of the Kong (120 on the GBA, whose screen is wider)
	ld de, wPlayer + OBJ_X
	field OBJ_X
	call W4_Distance
	jr nc, .far
	cp 104
	jr nc, .far
	call Cart_AddRider
	call MarkObjectSpawnDone
	set_byte D2_TIMER, 0
	set_state Rail_ThrowerRides
	jp NextObject

.far:
	call DespawnIfOutOfRange
	jp NextObject

Rail_ThrowerRides::
	; the speed of the Kong's cart
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp $04
	jr nz, .got_speed
	ld hl, wPlayer + OBJ_XVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	call W4_SetXVel
.got_speed:
	field OBJ_CONTACT
	bit 0, [hl]
	jr nz, .on_rail
	field D2_TIMER
	ld a, [hl]
	or a
	jr nz, .on_rail ; while he throws the cart stays up. GBA: SkullCartB_StateWindUp
	; it falls to the next rail. GBA: SkullCartB_StateFall
	field OBJ_XVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	call W4_SetTargetXVel
	call UpdateVelocity
	call ApplyVelocity
	rst_farcall CollideWithTerrain
	jr .rolled

.on_rail:
	ld de, 0
	call W4_SetYVel
	call ApplyVelocity
	call Cart_Snap
.rolled:
	call Cart_ShowSlope
	call Rail_Throws
	call Cart_DrawRider
	; its rail may be far below his: only 256 pixels to the side are too far
	ld de, wPlayer + OBJ_X
	field OBJ_X
	ld a, [de]
	sub [hl]
	inc e
	inc l
	ld a, [de]
	sbc a, [hl]
	inc a
	cp 2
	jp c, NextObject
	call Cart_DeleteRider
	call DeleteObject
	jp NextObject

; At a place to throw D2_TIMER starts to count.
Rail_Throws:
	field D2_TIMER
	ld a, [hl]
	or a
	jr nz, .goes_on
	call .is_there
	ret nc
	set_byte D2_TIMER, 1
	ret

; carry = one of his two places is reached
.is_there:
	field THROW_AT
	call .check
	ret c
	field THROW_AT + 2
.check:
	ld a, [hli]
	ld e, a
	ld a, [hld]
	ld d, a
	or e
	ret z ; carry clear
	push hl
	field OBJ_X
	ld a, e
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	pop hl
	ret nc
	xor a
	ld [hli], a
	ld [hl], a
	scf
	ret

.goes_on:
	inc [hl]
	cp THROW_FRAMES
	jr c, .busy
	ld [hl], 0
.busy:
	cp THROW_STARTS
	call z, .take
	; his picture: that of the slope is replaced after Cart_DrawRider has read it,
	; so it is told by CART2_SHOWN, from 9 on
	field D2_TIMER
	ld a, [hl]
	ld e, a
	ld d, 0
	ld hl, Rail_ThrowPictures
	add hl, de
	ld a, [hl]
	field CART2_SHOWN
	ld [hl], a
	ld a, e
	cp THROW_STARTS
	ret c
	cp THROW_ENDS + 1
	ret nc
	; the barrel in his hands
	field THROW_BARREL
	ld a, [hli]
	or [hl]
	ret z
	push de
	rst_farcall SaveObjectPosition
	pop de
	push bc
	field THROW_BARREL
	ld a, [hli]
	ld b, [hl]
	ld c, a
	push de
	rst_farcall MoveObjectToSavedPosition
	pop de
	ld a, e
	sub THROW_STARTS
	srl a
	cp 4
	jr c, .got_place
	; let go
	ld hl, Init_ThrownBarrel
	call ApplyObjInit
	pop bc
	ret

.got_place:
	add a, a
	ld e, a
	ld d, 0
	ld hl, .places
	add hl, de
	ld a, [hli]
	ld d, [hl]
	push de
	ld hl, wObjects + OBJ_X
	call .add
	pop de
	ld a, d
	ld hl, wObjects + OBJ_Y
	call .add
	pop bc
	ret

; adds a, signed, to the word at field hl
.add:
	add hl, bc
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
	ret

.places: ; gSkullCartBThrowX and _Y
	db 12, -24, 12, -36, 0, -44, -12, -42

.take:
	push bc
	ld d, b
	ld e, c
	call AllocObject
	jr c, .no_slot
	ld hl, wObjects + THROW_BARREL
	add hl, de
	ld a, c
	ld [hli], a
	ld [hl], b
	ld hl, .held
	call InitObject
	pop bc
	ret

.no_slot:
	ld hl, wObjects + THROW_BARREL
	add hl, de
	xor a
	ld [hli], a
	ld [hl], a
	pop bc
	ret

.held:
	obj_byte OBJ_FLAGS, $11
	obj_handler Obj_AnimateAndDespawn
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_PALETTE, OBJGFX_KANNONBARREL_PAL
	obj_word OBJ_ANIM, OBJGFX_KANNONBARREL_ANIM
	obj_end

; of Cart_KlankFrames: 0 to 8 = as the rail lies, 9 to 13 = he winds up, 14 on = throws
Rail_ThrowPictures:
	db 4
	FOR N, 1, THROW_FRAMES + 2
		IF N < 14
			db 9 + (N - 1) * 3 / 8
		ELIF N < 30
			db 14 + (N - 14) / 2
		ELSE
			db 4
		ENDC
	ENDR

Init_ThrownBarrel:
	obj_byte OBJ_FLAGS, $11
	obj_handler Rail_ThrownBarrel
	obj_touch Rail_TouchThrownBarrel
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_HITBOX, HITBOX_DKC2_CRATE
	obj_word OBJ_XVEL, -$0140
	obj_word OBJ_TARGET_XVEL, -$0140
	obj_word OBJ_YVEL, -$0100
	obj_word OBJ_YACCEL, $40
	obj_word OBJ_TARGET_YVEL, $0600
	obj_end

Rail_ThrownBarrel::
	call AnimateObject
	call UpdateVelocity
	call ApplyVelocity
	rst_farcall CollideWithTerrain
	call DespawnIfOutOfRange
	jp NextObject

Rail_TouchThrownBarrel::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	rst_farcall HurtPlayer
	ret
