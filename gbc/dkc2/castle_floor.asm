; Donkey Kong Country 2: the floor of Castle Crush that rises (GBA: CastleFloor, CastleFloorStop, classes 165 and 166).
;
; One object per room, made by Wind_Spawn (dkc2/wind.asm) from the level object 252 with the kind WIND_FLOOR; its list is
;   dw y, speed ...   $7fff     floors from the top one down: the first that is not above the entrance is the room's
;   dw y, speed ...   $8000     stops from the lowest up: at this height the floor goes on with that speed, 0 = it stays
; It writes where the floor is to wFloorY; that things stand on it, its picture and the view above it belong to the
; levels part.
INCLUDE "include/common.inc"
INCLUDE "dkc2/levels.inc"
INCLUDE "dkc2/objects.inc"

DEF FLOOR_LIST  EQU WIND_LIST ; (word) Wind_Spawn puts it there; then the next stop
DEF FLOOR_SPEED EQU $30 ; (word) 1/256 pixels per frame, upwards
DEF FLOOR_STATE EQU $33
DEF FLOOR_SOUND EQU $35 ; frames until the sound starts again

; states
RSRESET
DEF FLOOR_STARTS RB 1
DEF FLOOR_RISES  RB 1
DEF FLOOR_JOLTS  RB 1 ; down again after somebody was crushed
DEF FLOOR_WAITS  RB 1

DEF FLOOR_STAND       EQU 31 ; one stands so far below the GBA's height of the floor (measured there)
DEF FLOOR_JOLT_SPEED  EQU $0180
DEF FLOOR_JOLT_FRAMES EQU $20
DEF FLOOR_WAIT_FRAMES EQU $3c
DEF FLOOR_SOUND_FRAMES EQU 44
DEF FLOOR_HEAD_KONG   EQU 22 ; heads are so far above the feet
DEF FLOOR_HEAD_ENEMY  EQU 18

; de = a field with a word
MACRO field_word_de
	field \1
	ld a, [hli]
	ld d, [hl]
	ld e, a
ENDM

SECTION "DKC2 castle floor", ROMX, BANK[$c2]

CastleFloor_Rise::
	ldh a, [hObjectRunMask]
	and $02
	jp nz, .next ; a Kong is lost or changed
	field FLOOR_STATE
	ld a, [hl]
	or a
	jr z, .start
	dec a
	jr z, .rise
	dec a
	jr z, .jolt
	; waits
	field D2_TIMER
	dec [hl]
	jr nz, .next
	set_byte FLOOR_STATE, FLOOR_RISES
	jr .next

.jolt:
	field OBJ_YSUB
	ld a, [hl]
	add a, LOW(FLOOR_JOLT_SPEED)
	ld [hli], a
	ld a, [hl]
	adc a, HIGH(FLOOR_JOLT_SPEED)
	ld [hli], a
	jr nc, .jolted
	inc [hl]
.jolted:
	field D2_TIMER
	dec [hl]
	jr nz, .set_line
	ld [hl], FLOOR_WAIT_FRAMES
	set_byte FLOOR_STATE, FLOOR_WAITS
	jr .set_line

.start:
	call CastleFloor_Start
	jr .set_line

.rise:
	call CastleFloor_Crush
	field FLOOR_SPEED
	ld a, [hli]
	ld d, [hl]
	ld e, a
	or d
	jr z, .next
	field OBJ_YSUB
	ld a, [hl]
	sub e
	ld [hli], a
	ld a, [hl]
	sbc a, d
	ld [hli], a
	jr nc, .risen
	dec [hl]
.risen:
	call CastleFloor_Sound
	call CastleFloor_CheckStop
.set_line:
	field OBJ_Y
	ld a, [hli]
	add a, FLOOR_STAND
	ld [wFloorY], a
	ld a, [hl]
	adc a, 0
	ld [wFloorY + 1], a
.next:
	jp NextObject


; Finds the floor for this entrance and the first stop above it
CastleFloor_Start:
	field FLOOR_LIST
	ld a, [hli]
	ld h, [hl]
	ld l, a
.next_floor:
	; the player's height less the floor's: carry = he is above it
	ld a, [wPlayer + OBJ_Y]
	sub [hl]
	inc hl
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, [hl]
	inc hl
	jr c, .found
	inc hl
	inc hl
	ld a, [hli]
	ld e, a
	ld a, [hld]
	xor $7f
	jr nz, .next_floor
	; below all: the last one
	dec hl
	dec hl
.found:
	ld a, [hli]
	ld e, a
	ld a, [hld]
	ld d, a
	dec hl
	push hl
	field FLOOR_SPEED
	ld a, e
	ld [hli], a
	ld [hl], d
	pop hl
	; its height, or 16 pixels below the player when that is higher
	ld a, [hld]
	ld d, a
	ld e, [hl]
	push hl
	ld a, [wPlayer + OBJ_Y]
	add a, 16
	ld l, a
	ld a, [wPlayer + OBJ_Y + 1]
	adc a, 0
	ld h, a
	ld a, l
	sub e
	ld a, h
	sbc a, d
	jr nc, .got_y
	ld d, h
	ld e, l
.got_y:
	field OBJ_Y
	ld a, e
	ld [hli], a
	ld [hl], d
	pop hl
.find_stops:
	inc hl
	ld a, [hli]
	cp $7f
	jr z, .stops
	inc hl
	inc hl
	jr .find_stops

.stops:
	; those that are not above the floor are done
	ld a, [hli]
	ld e, a
	ld a, [hld]
	cp $80
	jr z, .got_stop
	push hl
	ld d, a
	field OBJ_Y
	ld a, e
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	pop hl
	jr c, .got_stop ; above it
	inc hl
	inc hl
	inc hl
	inc hl
	jr .stops

.got_stop:
	ld d, h
	ld e, l
	field FLOOR_LIST
	ld a, e
	ld [hli], a
	ld [hl], d
	set_byte FLOOR_STATE, FLOOR_RISES
	ret


CastleFloor_CheckStop:
	field_word_de OBJ_Y
	field FLOOR_LIST
	ld a, [hli]
	ld h, [hl]
	ld l, a
	inc hl
	ld a, [hld]
	cp $80
	ret z
	ld a, [hli]
	sub e
	ld a, [hli]
	sbc a, d
	ret c ; it is still above the floor
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	push hl
	field FLOOR_SPEED
	ld a, e
	ld [hli], a
	ld [hl], d
	pop de
	field FLOOR_LIST
	ld a, e
	ld [hli], a
	ld [hl], d
	ret


CastleFloor_Sound:
	field FLOOR_SOUND
	ld a, [hl]
	or a
	jr z, .play
	dec [hl]
	ret

.play:
	ld [hl], FLOOR_SOUND_FRAMES
	dkc2_sfx WATER
	ret


; Who stands on the floor with his head in a ceiling is crushed: the Kong is hurt, and the floor goes down a little.
; Enemies are beaten; one of the 32 slots is looked at per frame.
CastleFloor_Crush:
	push bc
	ld a, [wFrameCounter]
	and $1f
	jr z, .kong
	; * 64
	rrca
	rrca
	ld c, a
	and $07
	ld b, a
	ld a, c
	and $c0
	ld c, a
	field OBJ_FLAGS
	ld a, [hl]
	or a
	jr z, .kong
	field OBJ_COLLISION
	bit 2, [hl]
	jr z, .kong
	ld e, FLOOR_HEAD_ENEMY
	call CastleFloor_IsHeadInCeiling
	jr nc, .kong
	rst_farcall Dkc2_Defeat
.kong:
	ld bc, $0000
	ld a, [wPlayer + PLAYER_STATE]
	rlca
	jr c, .done
	ld a, [wPlayer + PLAYER_BLINK_TIMER]
	or a
	jr nz, .done
	ld e, FLOOR_HEAD_KONG
	call CastleFloor_IsHeadInCeiling
	jr nc, .done
	rst_farcall HurtPlayer
	pop bc
	set_byte FLOOR_STATE, FLOOR_JOLTS
	set_byte D2_TIMER, FLOOR_JOLT_FRAMES
	ret

.done:
	pop bc
	ret


; Object bc, e = its height: carry = it stands on the floor and its head is inside of something solid
CastleFloor_IsHeadInCeiling:
	field OBJ_CONTACT
	bit 0, [hl]
	ret z ; no carry
	; on the floor: at most 2 pixels off
	field OBJ_Y
	ld a, [wFloorY]
	sub [hl]
	inc l
	ld d, a
	ld a, [wFloorY + 1]
	sbc a, [hl]
	ld a, d
	jr z, .above
	inc d
	jr z, .on_floor
	inc d
	jr z, .on_floor
	or a
	ret

.above:
	cp 3
	ret nc
.on_floor:
	; the ground at the height of its head
	dec l
	ld a, [hl]
	push af
	sub e
	ld [hli], a
	ld a, [hl]
	push af
	sbc a, 0
	ld [hl], a
	field OBJ_GROUND_Y
	ld a, [hli]
	ld e, a
	ld d, [hl]
	inc l
	ld a, [hli]
	ld h, [hl]
	ld l, a
	push de
	push hl
	call GetTerrainUnderObject
	; inside of something the ground is above
	field OBJ_TERRAIN_B
	ld a, [hl]
	rlca
	jr c, .free ; can be jumped through
	field OBJ_Y
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_TERRAIN_A
	bit 6, [hl]
	jr nz, .ceiling
	field OBJ_GROUND_Y
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	jr .restore

.ceiling:
	; that is the ceiling's lower edge, up to 31 pixels above the head: inside is who is higher
	field OBJ_GROUND_Y
	ld a, e
	sub [hl]
	inc hl
	ld a, d
	sbc a, [hl]
	jr .restore

.free:
	or a
.restore:
	; carry = inside
	pop de
	pop hl
	push af
	push de
	ld d, h
	ld e, l
	field OBJ_GROUND_Y
	ld a, e
	ld [hli], a
	ld a, d
	ld [hli], a
	pop de
	ld a, e
	ld [hli], a
	ld [hl], d
	pop af
	ld e, 0
	rl e
	field OBJ_Y + 1
	pop af
	ld [hld], a
	pop af
	ld [hl], a
	srl e
	ret

INCLUDE "build/gen/objects/room_things.inc"
