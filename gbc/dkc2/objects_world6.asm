; Donkey Kong Country 2: the enemies and things of K. Rool's Keep that the worlds
; before it do not have. As dkc2/objects_main.asm: speeds and distances are the
; GBA game's, handlers end in NextObject.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/levels.inc"
INCLUDE "dkc2/kongs_consts.inc"

SECTION "DKC2 World 6 objects bank number", ROMX[$4000], BANK[$c4]
	db $c4 ; rst_farcall restores the bank from here

SECTION "DKC2 level objects of World 6", ROMX, BANK[$c4]
INCLUDE "build/gen/objects/lists_6.inc"

; What the objects' records point to (record 253 of the rooms), with a copy of the bananas' code: their positions are read
; every frame.
SECTION "DKC2 World 6 lists bank number", ROMX[$4000], BANK[$c5]
	db $c5

SECTION "DKC2 World 6 lists", ROMX, BANK[$c5]
INCLUDE "build/gen/objects/more_6.inc"

DEF BANANAS EQUS "Dkc2_Bananas_World6"
INCLUDE "dkc2/objects_bananas.inc"
PURGE BANANAS

SECTION "DKC2 World 6 objects", ROMX, BANK[$c4]

DEF OBJ_LIB EQUS "W6"
INCLUDE "dkc2/objects_helpers.inc"

; flies straight on, far away
W6_Moth::
	call ApplyVelocity
W6_Draw::
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; ---------------------------------------------------------------------------
; The black Klobber knocks a life out of the Kong. It flies up as a balloon and
; can be caught again for two seconds. The last life stays.
; GBA: Klobber_KnockOutLife, ExtraLifeBalloon_SpawnThrown, ExtraLifeBalloon_Update.
DEF LOST_LIFE_TIME   EQU 120
DEF LOST_LIFE_BLINKS EQU 80
DEF LOST_LIFE_CATCH  EQU 100 ; not at once, or he would have it back without a move

W6_KlobberTakesLife::
	ld a, [wLives]
	or a
	ret z
	ld a, [wObjectFreeCount]
	or a
	ret z
	push bc
	rst_farcall LoseLife
	ld hl, wHUDFlags
	set 0, [hl]
	call AllocObject
	ld hl, ObjInit_LostLife
	call InitObject
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	ld [hli], a
	ld a, [wPlayer + OBJ_X + 1]
	ld [hl], a
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	sub 24
	ld [hli], a
	ld a, [wPlayer + OBJ_Y + 1]
	sbc a, 0
	ld [hl], a
	pop bc
	ret

ObjInit_LostLife:
	obj_byte OBJ_FLAGS, $11
	obj_handler W6_LostLife
	obj_word OBJ_TOUCH_HANDLER, ExtraLifeBalloon_Touch
	obj_word OBJ_ANIM, OBJGFX_BALLOONRED_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_BALLOONRED_PAL
	obj_byte OBJ_HITBOX, $01
	obj_byte OBJ_LAYER, $01
	obj_byte BALLOON_LIVES, $01
	obj_word OBJ_YVEL, -$00c8
	obj_word OBJ_YACCEL, $0020
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_byte D2_TIMER, LOST_LIFE_TIME
	obj_end

W6_LostLife::
	rst_farcall Dkc2_MoveOnTerrain
	call W6_Timer
	jr z, .gone
	cp LOST_LIFE_CATCH
	jr nz, .check_blink
	set_byte OBJ_COLLISION, $02
.check_blink:
	cp LOST_LIFE_BLINKS
	jr nz, .draw
	field OBJ_FLAGS
	set 5, [hl]
.draw:
	call AnimateObject
	jp NextObject

.gone:
	call DeleteObject
	jp NextObject


; ---------------------------------------------------------------------------
; Flies round and round along lines, for the Shuris of class 138 (GBA: MapNav_Step).
; D2_A = the path, made by objects_world6.py:
;   dw x, y               where it begins and ends
;   db frames, dw speed along X, dw speed along Y    for each line; frames = 0: the end
; Under water it is not seen above the surface, but the way goes on there.
DEF PATH_NEXT EQU D2_B
DEF PATH_Y    EQU OBJ_TARGET_YVEL ; (word) where it would be without the water
W6_FollowPath::
	field PATH_Y
	ld e, l
	ld d, h
	field OBJ_Y
	call .copy_word
	field D2_TIMER
	ld a, [hl]
	or a
	jr nz, .fly
	field PATH_NEXT
	ld a, [hli]
	ld h, [hl]
	ld l, a
	or h
	jr z, .start
	ld a, [hl]
	or a
	jr nz, .line
.start:
	field D2_A
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld d, h
	ld e, l
	field OBJ_X
	call .copy_word
	field OBJ_Y
	call .copy_word
	ld h, d
	ld l, e
.line:
	ld d, h
	ld e, l
	field D2_TIMER
	ld a, [de]
	inc de
	ld [hl], a
	field OBJ_XVEL
	call .copy_word
	field OBJ_YVEL
	call .copy_word
	field PATH_NEXT
	ld a, e
	ld [hli], a
	ld [hl], d
	field D2_TIMER
.fly:
	dec [hl]
	call ApplyVelocity
	field OBJ_Y
	ld e, l
	ld d, h
	field PATH_Y
	call .copy_word
	rst_farcall Water_KeepFishBelow
	jp W6_Draw

.copy_word:
	ld a, [de]
	inc de
	ld [hli], a
	ld a, [de]
	inc de
	ld [hl], a
	ret

; ---------------------------------------------------------------------------
; Snapjaw in Clapper's Cavern, where some of the places that change the water
; call him and others send him away (wWaterSnapjaw). He swims as in Slime Climb.
; GBA: WaterArea_SpawnLockjaw, WaterArea_CheckLockjawGone, Lockjaw124_StateLeave.
DEF SNAPJAW_STATE EQU D2_B
	RSRESET
DEF SNAPJAW_AWAY   RB 1
DEF SNAPJAW_SWIMS  RB 1
DEF SNAPJAW_LEAVES RB 1

; At the start of a level.
W6_SpawnSnapjaw::
	ld a, [wLevel]
	cp $1f
	ret nz
	ld a, [wBonusRoom]
	or a
	ret nz
	push bc
	call AllocObject
	jr c, .none
	ld hl, .init
	call InitObject
	; he is there at each start but the one after the second bonus room
	ld a, [wPlayer + OBJ_X + 1]
	cp HIGH(1536)
	ld a, 0
	jr nc, .got_state
	inc a
.got_state:
	ld [wWaterSnapjaw], a
.none:
	pop bc
	ret

.init:
	obj_byte OBJ_FLAGS, $01
	obj_byte OBJ_LAYER, $01
	obj_handler W6_Snapjaw
	obj_touch Dkc2_TouchRedZinger
	obj_byte OBJ_HITBOX, OBJGFX_LOCKJAW_BOX
	obj_byte OBJ_PALETTE, OBJGFX_LOCKJAW_PAL
	obj_byte D2_CLASS, D2CLASS_LOCKJAW
	obj_word OBJ_ANIM, OBJGFX_LOCKJAW_WALK
	obj_end

W6_Snapjaw::
	field SNAPJAW_STATE
	ld a, [hl]
	or a ; SNAPJAW_AWAY
	jr z, .away
	dec a
	jr nz, .leaves
	ld a, [wWaterSnapjaw]
	or a
	jp nz, .swims
	inc [hl]
.leaves:
	; down, until nothing of him is to be seen
	ld de, 2
	field OBJ_Y
	ld a, [hl]
	add a, e
	ld [hli], a
	ld e, a
	ld a, [hl]
	adc a, d
	ld [hl], a
	ld d, a
	ldh a, [hCameraY]
	add a, 144 + 24
	ld l, a
	ldh a, [hCameraY + 1]
	adc a, 0
	ld h, a
	ld a, l
	sub e
	ld a, h
	sbc a, d
	rlca
	jr nc, .draw
	set_byte SNAPJAW_STATE, SNAPJAW_AWAY
	set_byte OBJ_COLLISION, 0
	field OBJ_FLAGS
	res 4, [hl]
	; his colours are free for others: Enguarde found no place for his by the crate
	xor a
	call .set_palette
.draw:
	call ApplyVelocity
	call AnimateObject
	jp NextObject

.away:
	ld a, [wWaterSnapjaw]
	or a
	jp z, NextObject
	inc [hl]
	ld a, [wPlayer + OBJ_X]
	field OBJ_X
	ld [hli], a
	ld a, [wPlayer + OBJ_X + 1]
	ld [hl], a
	set_word OBJ_Y, 32000 ; the first frame moves him up
	set_word OBJ_XVEL, $0200
	set_word OBJ_TARGET_XVEL, $0200
	set_word OBJ_XACCEL, $0010
	set_word OBJ_YVEL, 0
	set_byte OBJ_COLLISION, $04
	field OBJ_FLAGS
	set 4, [hl]
	ld a, OBJGFX_LOCKJAW_PAL
	call .set_palette
.swims:
	rst_farcall W3_SnapjawSwims
	jp NextObject

; as SetObjectPalette in bank $08
.set_palette:
	ld e, a
	field OBJ_PALETTE
	ld a, [hl]
	cp e
	ret z
	ld [hl], e
	push de
	call FreeObjPalette
	pop de
	ld a, e
	call AllocObjPalette
	ld e, a
	field OBJ_OAM_ATTR
	ld a, [hl]
	and $f8
	or e
	ld [hl], a
	ret

INCLUDE "build/gen/objects/shuri_paths.inc"
