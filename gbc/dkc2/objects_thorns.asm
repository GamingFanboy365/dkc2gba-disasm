; Thorns: thickets that hurt whom they touch. They are solid; a Kong who has just lost his partner
; stands on them until he can be hurt again. One object plays all of a room, as with the ropes.
; GBA: zones of type 20, polygons of the terrain with surface $1000; PlayerKong_HandleContacts. There as here
; only one point counts, the actor's position.
; The tables: dkc2/tools/objects_thorns.py. The rooms' data is in three banks, each with its own copy of the code.

INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"

DEF THORNS_DATA EQU $30 ; (word) Thorns_RoomNNN
DEF THORNS_X    EQU $32 ; (word) where he was last outside of them
DEF THORNS_Y    EQU $34 ; (word)
DEF THORNS_KNOWN EQU $36 ; not 0: these two are set
DEF THORNS_REACH EQU 12 ; Platform_Register: feet less than this below the platform are put on it

SECTION "DKC2 level objects of World 3 bank number", ROMX[$4000], BANK[$e4]
	db $e4 ; rst_farcall restores the bank from here

SECTION "DKC2 thorns, start", ROMX, BANK[$c0]
; At the start of a level or room, from the level object 250
Thorns_Spawn::
	ld a, [sLevelObjState + $fa]
	cp DKC2_ROPES_STATE
	ret nz
	push bc
	call AllocObject
	jr c, .none
	ld hl, .init
	call ApplyObjInit
	ld a, [sLevelObjInit + $fa]
	ld e, a
	ld a, [sLevelObjInit + $1fa]
	ld d, a
	field OBJ_HANDLER
	ld a, [de]
	ld [hli], a
	inc de
	ld a, [de]
	ld [hl], a
	inc de
	field OBJ_BANK
	ld a, [de]
	ld [hl], a
	inc de
	field THORNS_DATA
	ld a, [de]
	ld [hli], a
	inc de
	ld a, [de]
	ld [hl], a
.none:
	pop bc
	ret

.init:
	obj_byte OBJ_FLAGS, $01 ; the map shows the thorns
	obj_byte OBJ_KIND, KIND_THORNS
	obj_byte THORNS_KNOWN, 0
	obj_word OBJ_XVEL, 0
	obj_word OBJ_YVEL, 0
	obj_end

INCLUDE "build/gen/objects/thorns.inc" ; ThornsAt_RoomNNN: dw code, db bank, dw data

; \1 = the bank
MACRO thorns
SECTION "DKC2 thorns \1", ROMX, BANK[$\1]
Thorns_\1::
	ldh a, [hObjectRunMask]
	and $02
	jp nz, NextObject
	ld a, [wPlayer + OBJ_COLLISION] ; not in a barrel
	rrca
	jr nc, .forget
	ld a, [wPlayer + PLAYER_STATE]
	rlca
	jr c, .forget
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp $04 ; in a cart
	jr nz, .look
.forget:
	set_byte THORNS_KNOWN, 0
	jp NextObject

.look:
	call .get_player_x
	call .get_player_y
	call .is_inside
	jr c, .in_thorns
	; he is free: here he is put back to
	field THORNS_X
	ld de, wPlayer + OBJ_X
	ld a, [de]
	ld [hli], a
	inc e
	ld a, [de]
	ld [hli], a
	ld de, wPlayer + OBJ_Y
	ld a, [de]
	ld [hli], a
	inc e
	ld a, [de]
	ld [hli], a
	ld [hl], 1 ; THORNS_KNOWN
	; thorns under his feet carry him, and hurt
	ld e, 0
	call .find_top
	jr nc, .done
	cp 3
	jr nc, .done
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr c, .hurt
.done:
	jp NextObject

.in_thorns:
	; from above?
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jr c, .aside
	ld e, THORNS_REACH
	call .find_top
	jr c, .hurt
.aside:
	field THORNS_KNOWN
	ld a, [hl]
	or a
	jr z, .hurt
	; back to where he was: along Y, or X, or both
	call .get_player_x
	field THORNS_Y
	call .get_y
	call .is_inside
	jr nc, .back_y
	field THORNS_X
	ld e, [hl]
	inc l
	ld d, [hl]
	call .get_player_y
	call .is_inside
	call c, .put_y
	call .put_x
	jr .hurt

.back_y:
	call .put_y
.hurt:
	ld hl, wInvincible
	ld a, [hli]
	or [hl]
	jr nz, .done
	push bc
	rst_farcall HurtPlayer
	pop bc
	jr .done

.put_x:
	field THORNS_X
	ld de, wPlayer + OBJ_X
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hl]
	ld [de], a
	xor a
	ld hl, wPlayer + OBJ_XVEL
	ld [hli], a
	ld [hl], a
	ret

.put_y:
	field THORNS_Y
	ld de, wPlayer + OBJ_Y
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hl]
	ld [de], a
	xor a
	ld hl, wPlayer + OBJ_YVEL
	ld [hli], a
	ld [hl], a
	ret

; de = X
.get_player_x:
	ld hl, wPlayer + OBJ_X
	ld e, [hl]
	inc l
	ld d, [hl]
	ret

; hl = Y - 1: who stands on a line is above it
.get_player_y:
	ld hl, wPlayer + OBJ_Y
.get_y:
	ld a, [hli]
	ld h, [hl]
	ld l, a
	dec hl
	ret

; Looks for the upper edge of thorns, from e pixels above the player's feet to THORNS_REACH - 1 below them.
; Carry = there is one: the object is there as a platform, a = pixels that it is below his feet
.find_top:
	ld a, THORNS_REACH
	add a, e
	ldh [hScratch + 6], a ; pixels to go
	ldh [hScratch + 7], a
	ld hl, wPlayer + OBJ_Y
	ld a, [hli]
	ld h, [hl]
	sub e
	ld l, a
	jr nc, .next
	dec h
.next:
	push hl
	call .get_player_x_only
	call .is_inside
	pop hl
	jr c, .found
	ld de, 4
	add hl, de
	ldh a, [hScratch + 6]
	sub e
	ldh [hScratch + 6], a
	jr nz, .next
	ret ; no carry

.found:
	; already where it began, above him: that is no edge
	ldh a, [hScratch + 6]
	cp 2 * THORNS_REACH
	ret z ; no carry
	ld a, l
	and $fc
	ld e, a
	ld d, h
	field OBJ_YSUB
	xor a
	ld [hli], a
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_X
	ld de, wPlayer + OBJ_X
	ld a, [de]
	ld [hli], a
	inc e
	ld a, [de]
	ld [hl], a
	rst_farcall Platform_Register
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	ld e, a
	ld a, [hl]
	sub e ; both within 24 pixels
	bit 7, a
	jr z, .below
	xor a
.below:
	scf
	ret

; de = X, hl stays
.get_player_x_only:
	ld a, [wPlayer + OBJ_X]
	ld e, a
	ld a, [wPlayer + OBJ_X + 1]
	ld d, a
	ret

; Carry = there are thorns at de, hl (X, Y). Keeps bc.
.is_inside:
	bit 7, h
	jr nz, .outside
	push bc
	push hl
	field THORNS_DATA
	ld a, [hli]
	ld b, [hl]
	ld c, a
	pop hl
	ld a, l
	ldh [hScratch + 1], a
	ld a, e
	ldh [hScratch], a
	add hl, hl
	add hl, hl
	ld a, h ; Y / 64
	ld l, e
	ld h, d
	add hl, hl
	add hl, hl
	ld e, h ; X / 64
	ld l, c
	ld h, b
	ld c, a
.part:
	ld a, [hli] ; columns
	ld d, a
	ld a, e
	cp d
	jr nc, .no
	ld a, c
	sub [hl]
	jr c, .this_part
	ld c, a
	inc hl
	ld a, [hli]
	ld h, [hl]
	ld l, a
	or h
	jr nz, .part
	jr .no

.this_part:
	inc hl
	inc hl
	inc hl
	; hl = the three tables, behind them the room's squares
	push hl
	ld b, 0
	ld a, l
	add a, 6
	ld l, a
	jr nc, .rows
	inc h
.rows:
	ld a, e ; column
	ld e, d
	ld d, b
	inc c
	jr .count
.next_row:
	add hl, de
.count:
	dec c
	jr nz, .next_row
	ld c, a
	add hl, bc
	ld a, [hl]
	pop hl
	or a
	jr z, .no
	ld c, $20
	call .quarter
	jr z, .no
	ld c, $10
	call .quarter
	jr z, .no
	; the 16 bits of a square of 16 pixels
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld l, a
	ld h, 0
	add hl, hl
	ldh a, [hScratch + 1]
	bit 3, a
	jr z, .upper
	inc l
.upper:
	add hl, de
	ld e, [hl]
	and $04
	ld d, a
	ldh a, [hScratch]
	rrca
	rrca
	and $03
	or d
	inc a
.shift:
	srl e
	dec a
	jr nz, .shift
	pop bc
	ret ; carry = the bit

.no:
	pop bc
.outside:
	or a
	ret

; hl = where the address of a table is, a = number in it, c = bit of the coordinates that tells the quarters apart:
; a = number of the quarter, z = 0, hl = where the address of the next table is
.quarter:
	push hl
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld l, a
	ld h, 0
	add hl, hl
	ldh a, [hScratch + 1]
	and c
	jr z, .top
	inc l
.top:
	add hl, hl
	ldh a, [hScratch]
	and c
	jr z, .left
	inc l
.left:
	add hl, de
	ld a, [hl]
	pop hl
	inc hl
	inc hl
	or a
	ret

INCLUDE "build/gen/objects/thorns_\1.inc"
ENDM

	thorns 8d
	thorns e0
	thorns e4
