; Donkey Kong Country 2: wind that pushes the Kongs in the air (GBA: WindZone, GustyGladeFx_Draw,
; PlayerKong_UpdateRoomPush).
;
; One object per room plays it: Wind_Spawn makes it from the level object 252, whose list (in this bank) is
;   db kind, WIND_*
; and then what that kind needs. The player's code (Player_Move in src/bank_09.asm) asks Wind_Move for the push: a speed
; of its own that is added to his for the way of one frame only. Another kind of wind (one that blows upwards) needs an
; initialiser list in Wind_Inits; its handler sets OBJ_TARGET_XVEL, OBJ_TARGET_YVEL and how fast the wind gets there,
; OBJ_XACCEL and OBJ_YACCEL, and calls UpdateVelocity: the object's own speed is the push.
INCLUDE "include/common.inc"
INCLUDE "dkc2/levels.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/kongs_consts.inc"

DEF WIND_ZONE   EQU $30 ; (word) the one the player is in, 0 = none
DEF WIND_TIMER  EQU $32 ; frames left of the pause or of the gust
DEF WIND_BLOWS  EQU $33 ; 0 = pause, 1 = gust
DEF WIND_SECOND EQU $34 ; 0 = the first of the zone's two gusts, 1 = the second
DEF WIND_SOUND  EQU $35 ; frames until the sound starts again
DEF WIND_LEAVES EQU $36 ; (4 x 2 bytes) x + LEAF_EDGE and y + 16 on the screen, x = 0: there is none
DEF WIND_CAMERA EQU $3e ; (2 bytes) low bytes of the camera's x and y in the frame before

; A zone: left, right, top, bottom; pause before the first gust, pause after each; time and strength of the first and
; the second gust; mode: 0 = only the first, 1 = only the second, 2 and 3 = in turn, beginning with either.
; The zones stand from left to right, the last one's left end is 32767.
RSRESET
DEF ZONE_BOX      RB 8
DEF ZONE_PAUSE    RB 2
DEF ZONE_GUSTS    RB 6
DEF ZONE_MODE     RB 1
DEF ZONE_SIZE     RB 0

DEF WIND_RISES EQU $40 ; per frame, as on the GBA
DEF WIND_DIES  EQU 5
DEF WIND_SOUND_FRAMES EQU 44
DEF LEAF_COUNT EQU 4
DEF LEAF_EDGE  EQU 24 ; they come and go so far beside the screen
DEF LEAVES_RIGHT EQU 160 + 2 * LEAF_EDGE

SECTION "DKC2 World 5 bank number", ROMX[$4000], BANK[$c2]
	db $c2 ; rst_farcall restores the bank from here

SECTION "DKC2 wind", ROMX, BANK[$c2]

; At the start of a level or room
Wind_Spawn::
	xor a
	ld [wWindSlot], a
	ld a, [sLevelObjState + $fc]
	cp DKC2_ROPES_STATE
	ret nz
	push bc
	call AllocObject
	jr c, .none
	ld a, [sLevelObjInit + $fc]
	ld l, a
	ld a, [sLevelObjInit + $1fc]
	ld h, a
	ld a, [hli]
	push hl
	push af
	add a, a
	add a, LOW(Wind_Inits)
	ld l, a
	adc a, HIGH(Wind_Inits)
	sub l
	ld h, a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call ApplyObjInit
	pop af
	pop de
	push af
	field WIND_LIST
	ld a, e
	ld [hli], a
	ld [hl], d
	pop af
	or a ; WIND_SIDEWAYS
	jr nz, .none ; the others do not push
	ld a, b
	or c
	ld [wWindSlot], a
.none:
	pop bc
	ret

Wind_Inits:
	dw .zones ; WIND_SIDEWAYS
	dw .updrafts ; WIND_UP
	dw .floor ; WIND_FLOOR

.updrafts:
	obj_byte OBJ_FLAGS, $01
	obj_handler Wind_Updrafts
	obj_end

.floor:
	obj_byte OBJ_FLAGS, $01
	obj_handler CastleFloor_Rise
	obj_end

.zones:
	obj_byte OBJ_FLAGS, $01 ; it draws the leaves itself
	obj_handler Wind_Zones
	obj_byte OBJ_LAYER, $02
	obj_end


; For Player_Launched, which ends the flight at any contact: a Kong who is shot
; straight up and passes through a floor flies on.
Wind_MoveLaunched::
	call Wind_Move
	ld hl, wPlayer + OBJ_XVEL
	ld a, [hli]
	or [hl]
	ret nz
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	ret nc
	ld hl, wPlayer + OBJ_CONTACT
	res 0, [hl]
	ret

; In place of the last calls of Player_Move: moves the player (bc = 0, his slot) by his speed and the wind's
Wind_Move::
	ld a, [wWindSlot]
	or a
	jr nz, .wind
.move:
	call ApplyVelocity
	rst_farcall Player_ClampToLevel
	rst_farcall CollideWithTerrain
	ret

.wind:
	ld l, a
	and $07
	add a, HIGH(wObjects)
	ld h, a
	ld a, l
	and $c0
	add a, OBJ_XVEL
	ld l, a
	push hl
	ld a, [hli]
	ld e, a
	ld d, [hl]
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr nc, .in_the_air
	ld de, 0 ; none on the ground
.in_the_air:
	ld hl, wPlayer + OBJ_XVEL
	call .add
	pop hl
	push de
	ld a, l
	add a, OBJ_YVEL - OBJ_XVEL
	ld l, a
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld hl, wPlayer + OBJ_YVEL
	call .add
	push de
	call .move
	; his own speeds again, except where something has stopped him
	pop de
	ld hl, wPlayer + OBJ_YVEL
	call .take_back
	pop de
	ld hl, wPlayer + OBJ_XVEL
.take_back:
	ld a, [hli]
	or [hl]
	ret z
	dec l
	ld a, [hl]
	sub e
	ld [hli], a
	ld a, [hl]
	sbc a, d
	ld [hl], a
	ret

.add:
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, d
	ld [hl], a
	ret


; The zones of Gusty Glade
Wind_Zones::
	ldh a, [hObjectRunMask]
	and $02
	jr nz, .draw
	call Wind_FindZone
	field WIND_ZONE
	ld a, [hli]
	cp e
	jr nz, .enters
	ld a, [hl]
	cp d
	jr z, .no_change
.enters:
	ld a, d
	ld [hld], a
	ld [hl], e
	or e
	jr z, .calm
	; (the pause before the first gust counts as a pause that has begun)
	set_byte WIND_BLOWS, 0
	ld hl, ZONE_MODE
	add hl, de
	ld a, [hl]
	and $01
	field WIND_SECOND
	ld [hl], a
	ld hl, ZONE_PAUSE
	add hl, de
	ld a, [hl]
	field WIND_TIMER
	ld [hl], a
.no_change:
	ld a, d
	or e
	jr z, .calm
	; pauses of no frames are passed at once
	field WIND_TIMER
	ld a, [hl]
	or a
	call z, .next_part
	field WIND_TIMER
	ld a, [hl]
	or a
	call z, .next_part
	field WIND_TIMER
	dec [hl]
	field WIND_BLOWS
	ld a, [hl]
	or a
	jr z, .calm
	call .get_gust
	inc hl
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld a, WIND_RISES
	jr .got_target

.calm:
	ld de, 0
	ld a, WIND_DIES
.got_target:
	field OBJ_XACCEL
	ld [hl], a
	field OBJ_TARGET_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	call UpdateVelocity
	call Wind_Sound
.draw:
	call Wind_Leaves
	jp NextObject

; Zone de: a gust begins after a pause, a pause after a gust
.next_part:
	field WIND_BLOWS
	ld a, [hl]
	xor $01
	ld [hl], a
	jr z, .pause
	call .get_gust
	ld a, [hl]
	field WIND_TIMER
	ld [hl], a
	ret

.pause:
	ld hl, ZONE_MODE
	add hl, de
	bit 1, [hl]
	jr z, .same_gust
	field WIND_SECOND
	ld a, [hl]
	xor $01
	ld [hl], a
.same_gust:
	ld hl, ZONE_PAUSE + 1
	add hl, de
	ld a, [hl]
	field WIND_TIMER
	ld [hl], a
	ret

; hl = time and strength of the gust that is on or comes next
.get_gust:
	field WIND_SECOND
	ld a, [hl]
	or a
	ld hl, ZONE_GUSTS
	jr z, .got_gust
	ld hl, ZONE_GUSTS + 3
.got_gust:
	add hl, de
	ret


; de = the zone the player is in, 0 = none
Wind_FindZone:
	field WIND_LIST
	ld a, [hli]
	ld h, [hl]
	ld l, a
.next:
	push hl
	ld de, wPlayer + OBJ_X
	call .is_before
	jr c, .none ; so all others are further on
	ld de, wPlayer + OBJ_X
	call .is_before
	jr nc, .no
	ld de, wPlayer + OBJ_Y
	call .is_before
	jr c, .no
	ld de, wPlayer + OBJ_Y
	call .is_before
	jr nc, .no
	pop de
	ret

.no:
	pop hl
	ld de, ZONE_SIZE
	add hl, de
	jr .next

.none:
	pop hl
	ld de, 0
	ret

; Carry = the coordinate at de is less than the word at hl, which goes on by 2 (both signed)
.is_before:
	ld a, [de]
	sub [hl]
	inc hl
	inc de
	ld a, [de]
	rla
	ccf
	rra ; (bit 7 the other way round, carry as it was)
	push af
	ld d, a
	ld a, [hli]
	xor $80
	ld e, a
	pop af
	ld a, d
	sbc a, e
	ret


; A rush of air again and again while it blows
Wind_Sound:
	field WIND_SOUND
	ld a, [hl]
	or a
	jr z, .may_start
	dec [hl]
	ret

.may_start:
	call Wind_IsStrong
	ret nc
	ld [hl], WIND_SOUND_FRAMES
	dkc2_sfx WATER
	ret

; Carry = the wind is faster than 96 / 256 to either side. hl is kept
Wind_IsStrong:
	push hl
	field OBJ_XVEL
	ld a, [hli]
	ld h, [hl]
	bit 7, h
	jr z, .right
	cpl
	ld l, a
	ld a, h
	cpl
	ld h, a
	ld a, l
.right:
	inc h
	dec h
	scf
	jr nz, .done
	cp 96
	ccf
.done:
	pop hl
	ret


; Leaves in the wind. New ones come in from the side it blows from; when it stops they sink.
Wind_Leaves:
	; d, e = how far the camera has moved
	field WIND_CAMERA
	ldh a, [hCameraX]
	ld e, a
	sub [hl]
	ld [hl], e
	ld d, a
	inc l
	ldh a, [hCameraY]
	ld e, a
	sub [hl]
	ld [hl], e
	ld e, a
	; hTempX2 = how far the wind takes them, three times as fast as the push (5.5 times on the GBA)
	push de
	field OBJ_XVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ld h, d
	ld l, e
	add hl, hl
	add hl, de
	ld a, [wFrameCounter] ; the fraction, in eighths
	and $07
	swap a
	rlca
	add a, l
	ld a, h
	adc a, 0
	ldh [hTempX2], a
	pop de
	xor a
.next_leaf:
	ldh [hTempX2 + 1], a
	push de
	add a, a
	add a, LOW(wObjects) + WIND_LEAVES
	add a, c
	ld l, a
	ld a, b
	add a, HIGH(wObjects)
	ld h, a
	ldh a, [hObjectRunMask]
	and $02
	call z, .move
	ld a, [hl]
	or a
	call nz, Wind_DrawLeaf
	pop de
	ldh a, [hTempX2 + 1]
	inc a
	cp LEAF_COUNT
	jr nz, .next_leaf
	ret

.move:
	ld a, [hl]
	or a
	jr z, Wind_NewLeaf
	ldh a, [hTempX2]
	sub d
	add a, [hl]
	cp LEAVES_RIGHT
	jr nc, .gone
	ld [hl], a
	; two pixels down in three or four frames
	ldh a, [hTempX2 + 1]
	ld d, a
	ld a, [wFrameCounter]
	add a, d
	rrca
	inc l
	ld a, [hl]
	adc a, 0
	sub e
	ld [hld], a
	cp 144 + 32
	ret c
.gone:
	ld [hl], 0
	ret

; hl = its place in the list, hTempX2 + 1 = its number
Wind_NewLeaf:
	call Wind_IsStrong
	ret nc
	ldh a, [hTempX2 + 1] ; not all at once
	swap a
	rrca
	ld d, a
	ld a, [wFrameCounter]
	sub d
	and $1f
	ret nz
	push hl
	call Random
	ld e, a
	field OBJ_XVEL + 1
	bit 7, [hl]
	pop hl
	ld a, 2
	jr z, .got_x
	ld a, LEAVES_RIGHT - 2
.got_x:
	ld [hli], a
	ld a, e
	and $7f
	add a, 8
	ld [hld], a
	ret

; hl = its place in the list
Wind_DrawLeaf:
	; the object goes to where the leaf is
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_X
	ldh a, [hCameraX]
	add a, e
	ld e, a
	ldh a, [hCameraX + 1]
	adc a, 0
	push af
	ld a, e
	sub LEAF_EDGE
	ld [hli], a
	pop de
	ld a, d
	sbc a, 0
	ld [hl], a
	field WIND_LEAVES + 1
	ldh a, [hTempX2 + 1]
	add a, a
	add a, l
	ld l, a
	ld d, [hl]
	field OBJ_Y
	ldh a, [hCameraY]
	add a, d
	ld e, a
	ldh a, [hCameraY + 1]
	adc a, 0
	ld d, a
	ld a, e
	sub 16
	ld [hli], a
	ld a, d
	sbc a, 0
	ld [hl], a
	; it turns over
	ldh a, [hTempX2 + 1]
	ld d, a
	ld a, [wFrameCounter]
	rrca
	rrca
	rrca
	add a, d
	and $03
	add a, a
	add a, LOW(.frames)
	ld l, a
	adc a, HIGH(.frames)
	sub l
	ld h, a
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_FRAME
	ld a, e
	ld [hli], a
	ld [hl], d
	jp DrawObject

.frames:
	dw Frame_Dkc2_Leaf_Turn_1, Frame_Dkc2_Leaf_Turn_2, Frame_Dkc2_Leaf_Turn_3, Frame_Dkc2_Leaf_Turn_2

; The zones of the rooms, made by dkc2/tools/objects_convert.py
; ---------------------------------------------------------------------------
; Updraughts: boxes in which a falling Kong is carried up (Kong_UpdateFloat).
; One object looks after all of the room's, because many are larger than the
; screen. WIND_LIST = their list, from top to bottom:
;   dw top, bottom, left, right    $7fff = the end
; GBA: WindUpdraft_IsPlayerInside.
Wind_Updrafts::
	field WIND_LIST
	ld a, [hli]
	ld h, [hl]
	ld l, a
.next:
	ld de, wPlayer + OBJ_Y
	call Wind_IsPast
	jr c, .done
	inc hl
	call Wind_IsPast
	inc hl
	jr nc, .skip
	ld de, wPlayer + OBJ_X
	call Wind_IsPast
	jr c, .skip_right
	inc hl
	call Wind_IsPast
	jr c, .inside
	inc hl
	jr .next

.skip:
	inc hl
	inc hl
	jr .skip_word

.skip_right:
	inc hl
.skip_word:
	inc hl
	inc hl
	jr .next

.inside:
	ld a, 1
	jr .set

.done:
	xor a
.set:
	ld [wKongUpdraft], a
	jp NextObject

; Carry = the word at de is less than the one at hl. hl goes to its high byte.
Wind_IsPast:
	push de
	ld a, [de]
	sub [hl]
	inc de
	inc hl
	ld a, [de]
	sbc a, [hl]
	pop de
	ret

INCLUDE "build/gen/objects/wind.inc"
