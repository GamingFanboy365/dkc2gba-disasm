; Donkey Kong Country 2: enemies.
;
; Speeds and accelerations are the GBA game's times 2/3 (docs/port.md).
; Handlers are entered from RunObjects with bc = slot offset and end in
; NextObject; touch routines are entered from Dkc2_Touch in bank $09.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"

SECTION "DKC2 objects bank number", ROMX[$4000], BANK[$8c]
	db $8c ; rst_farcall restores the bank from here

SECTION "DKC2 enemies", ROMX, BANK[$8c]

; Animation scripts of the enemies: walk, turn, defeated.
Dkc2_EnemyAnims:
DEF CLASS_COUNT = 0
MACRO enemy_anims ; name
DEF D2CLASS_\1 EQU CLASS_COUNT * 8
EXPORT D2CLASS_\1
DEF CLASS_COUNT = CLASS_COUNT + 1
	dw OBJGFX_\1_WALK, OBJGFX_\1_TURN, OBJGFX_\1_DEFEATED, 0
ENDM
	enemy_anims NEEK
	enemy_anims KLOMP

; OBJ_ANIM = script a / 2 of the object's class (0 walk, 2 turn, 4 defeated).
; Zero flag set if there is none; then nothing changes.
Dkc2_SetClassAnim::
	ld e, a
	field D2_CLASS
	ld a, [hl]
	add a, e
	add a, LOW(Dkc2_EnemyAnims)
	ld l, a
	adc a, HIGH(Dkc2_EnemyAnims)
	sub l
	ld h, a
	ld a, [hli]
	ld d, [hl]
	ld e, a
	or d
	ret z
; OBJ_ANIM = de, from its first command on.
Dkc2_SetAnim::
	field OBJ_ANIM
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_ANIM_TIMER
	xor a
	ld [hl], a
	inc a ; zero flag clear
	ret


; An enemy that walks to and fro between RANGE_MINUS and RANGE_PLUS.
; GBA: Neek_StateWalk, Klomp_StateWalk and their StateTurn (they keep moving
; while the turning animation plays).
Dkc2_Walker::
	call Dkc2_Patrol
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; Turn at a wall or at the end of the range, then move on the terrain.
Dkc2_Patrol::
	field OBJ_CONTACT
	bit 1, [hl]
	jr z, .check_range
	ld hl, wObjects + OBJ_TARGET_XVEL
	call NegateObjectWord
	ld hl, wObjects + OBJ_XVEL
	call NegateObjectWord
.check_range:
	call TurnAtRangeLimitX
	call Dkc2_FaceMovement
; Accelerate, move, and stop at the ground and walls.
Dkc2_MoveOnTerrain::
	call UpdateVelocity
	call ApplyVelocity
	rst_farcall CollideWithTerrain
	ret

; Play the turning animation when the object faces away from the direction it
; is to walk in; without one, flip it.
Dkc2_FaceMovement::
	field OBJ_ANIM_FLAGS
	bit 7, [hl]
	ret nz ; still turning
	field OBJ_TARGET_XVEL
	ld a, [hli]
	or [hl]
	ret z
	ld a, [hl]
	rra
	rra
	ld e, a
	field OBJ_OAM_ATTR
	ld a, [hl]
	xor e
	and $20
	ret z
	ld a, $02
	call Dkc2_SetClassAnim
	jr z, .flip
	field OBJ_ANIM_FLAGS
	set 7, [hl]
	ret

.flip:
	field OBJ_OAM_ATTR
	ld a, [hl]
	xor $20
	ld [hl], a
	ret


; Neek, Klomp, Kaboing, Klinger, Flitter (GBA contact group $53): a jump on it,
; a roll, or anything thrown defeats it; else the player is hurt.
Dkc2_TouchSoftEnemy::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	jr nz, Dkc2_HitByObject
	far_call CheckPlayerAttack
	ret nc
	rst_farcall BouncePlayer
	jr Dkc2_Defeat

; A thrown object hits the enemy: a barrel breaks.
Dkc2_HitByObject::
	ld hl, hContactObject
	push bc
	ld a, [hli]
	ld c, a
	ld b, [hl]
	rst_farcall BreakBarrel
	pop bc
; The enemy is beaten: it hops and falls off the screen.
; GBA: velY -$300, gravity $28, velX 0 in every *_StateDefeated.
Dkc2_Defeat::
	call MarkObjectSpawnDone
	ld hl, ObjInit_Dkc2_Defeated
	call ApplyObjInit
	ld a, $04
	call Dkc2_SetClassAnim
	ret

ObjInit_Dkc2_Defeated:
	obj_handler Obj_MoveAndAnimate
	obj_word OBJ_XVEL, $0000
	obj_word OBJ_TARGET_XVEL, $0000
	obj_word OBJ_YVEL, -$0200
	obj_word OBJ_YACCEL, $001b
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_byte OBJ_COLLISION, $00
	obj_byte OBJ_FLAGS, $13
	obj_end
