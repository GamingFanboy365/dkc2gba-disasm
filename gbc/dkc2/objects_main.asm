; Donkey Kong Country 2: enemies.
;
; Speeds, accelerations and distances are the GBA game's, SCALED to the levels.
; Handlers are entered from RunObjects with bc = slot offset and end in
; NextObject; touch routines are entered from Dkc2_Touch in bank $09.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/kongs_consts.inc"
INCLUDE "dkc2/levels.inc"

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
	enemy_anims KRUNCHA
	enemy_anims KABOING
	enemy_anims CLICKCLACK
	enemy_anims KLOBBER
	enemy_anims KABOOM
	enemy_anims KLINGER
	enemy_anims ZINGER
	enemy_anims ZINGERRED
	enemy_anims FLITTER
	enemy_anims FLOTSAM
	enemy_anims LOCKJAW
	enemy_anims SHURI
	enemy_anims KLAMPON
	enemy_anims KROOK
	enemy_anims PUFTUP
	enemy_anims KANNON
	enemy_anims MININECKY
	enemy_anims KUTLASS
	enemy_anims SPINY
	enemy_anims KLOAK
	enemy_anims FROG
	enemy_anims CAT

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
	jp Dkc2_SetAnim


DEF OBJ_LIB EQUS "Dkc2"
INCLUDE "dkc2/objects_helpers.inc"


; An enemy that walks to and fro between RANGE_MINUS and RANGE_PLUS.
; GBA: Neek_StateWalk, Klomp_StateWalk and their StateTurn (they keep moving
; while the turning animation plays).
Dkc2_Walker::
	call Dkc2_Patrol
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; Klomp: the same, and its peg leg is heard once in every 32 frames of the
; walk while it is on the screen. GBA: Klomp_StateWalk, frame 7 of 8.
Dkc2_Klomp::
	ld a, [wFrameCounter]
	and $1f
	jr nz, Dkc2_Walker
	field OBJ_X
	ldh a, [hCameraX]
	ld e, a
	ld a, [hli]
	sub e
	ld e, a
	ldh a, [hCameraX + 1]
	ld d, a
	ld a, [hl]
	sbc a, d
	jr nz, Dkc2_Walker
	ld a, e
	cp 160
	jr nc, Dkc2_Walker
	dkc2_sfx PEG_LEG
	jr Dkc2_Walker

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
	call Dkc2_IsHitForSure
	jr nz, Dkc2_HitByObject
	call Dkc2_CheckAttack
	ret nc
	call Dkc2_BounceAnimal
	jp Dkc2_Defeat

; A boss a jump does nothing to but throw the player up again. bc = the boss,
; the player touches it.
Dkc2_BounceOrHurt::
	call Dkc2_GetPlayerHit
	cp HIT_STOMP
	jr nz, .hurt
	rst_farcall BouncePlayer
	; he can be bounced on without end: no extra lives for it
	xor a
	ld [wPlayer + PLAYER_BOUNCES], a
	ret

.hurt:
	rst_farcall HurtPlayer
	ret

; Carry = the player defeats the enemy; if not, he may have been hurt.
; Enguarde defeats what he faces, as in DKC1 (Fish_HandleContact).
Dkc2_CheckAttack::
	ld a, [wPlayer + PLAYER_ANIMAL]
	cp $28
	jr z, .enguarde
	cp ANIMAL_SQUITTER
	jr z, .hurt ; only their webs and eggs defeat something
	cp ANIMAL_SQUAWKS
	jr z, .hurt
	far_call CheckPlayerAttack
	ret

.enguarde:
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	inc l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	rrca
	rrca
	ld hl, wPlayer + OBJ_OAM_ATTR
	xor [hl]
	and $20
	scf
	ret nz
.hurt:
	rst_farcall HurtPlayer
	or a
	ret

; zero flag clear = an object touches the enemy, or an invincible player
Dkc2_IsHitForSure::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	ld hl, wInvincible
	ld a, [hli]
	or [hl]
	ret z
	ld a, [wPlayer + PLAYER_BLINK_TIMER]
	dec a
	cp $02 ; kept at 2 by Dkc2_CountInvincible; not in a new room
	sbc a, a
	ret

; An object hits the enemy (hContactObject): a barrel breaks, a crate too, a
; chest counts it.
Dkc2_HitByObject::
	call Dkc2_UseUpObject
	jr Dkc2_Defeat

Dkc2_UseUpObject::
	ld hl, hContactObject
	ld a, [hli]
	ld e, a
	or [hl]
	ret z ; the player
	push bc
	ld b, [hl]
	ld c, e
	field OBJ_KIND
	ld a, [hl]
	cp KIND_THROWABLE
	jr nz, .barrel
	call Dkc2_ThrowableHit
	pop bc
	ret

.barrel:
	rst_farcall BreakBarrel
	pop bc
	ret

; One enemy less where all are to be beaten. Among stars only these count.
Dkc2_CountEnemy::
	ld a, [wBonusGoal]
	cp BONUS_DEFEAT
	ret nz
	ld hl, wBonusLeft
	ld a, [hl]
	or a
	ret z
	dec [hl]
	ret

; The enemy is beaten: it hops and falls off the screen.
; GBA: velY -$300, gravity $28, velX 0 in every *_StateDefeated.
Dkc2_Defeat::
	call Dkc2_CountEnemy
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
	obj_word OBJ_YVEL, -$0300 SCALED
	obj_word OBJ_YACCEL, $0028 SCALED
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_byte OBJ_COLLISION, $00
	obj_byte OBJ_FLAGS, $13
	obj_end


; ---------------------------------------------------------------------------
; What the player does to an object it touches


; a = HIT_*. The tests are those of DKC1's CheckPlayerAttack, which hurts the
; player when it says no; this one only answers.
Dkc2_GetPlayerHit::
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	jr z, .kong
	cp ANIMAL_RATTLY
	jr z, .jumper
	bit 4, a ; Squitter
	jr nz, .none
	cp ANIMAL_SQUAWKS
	jr z, .none
	ld a, HIT_ANIMAL
	ret

.jumper: ; only from above. GBA: PlayerKong_ReadContacts, classes $16-$1b
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr c, .none
	jr .above

.kong:
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	and $7f
	ld e, a
	cp $03
	jr z, .roll
	cp $04
	jr z, .roll
	cp $1a
	jr z, .roll
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr c, .none ; on the ground
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp $02
	jr z, .none ; on a rope
	cp $03
	jr z, .none
	ld a, e
	cp $0a
	jr z, .stomp ; bouncing already
.above: ; the object's position, by more than 4 pixels?
	ld a, [wPlayer + OBJ_Y]
	add a, $04
	ld e, a
	ld a, [wPlayer + OBJ_Y + 1]
	adc a, $00
	ld d, a
	field OBJ_Y
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	rlca
	jr c, .none
.stomp:
	ld a, HIT_STOMP
	ret

.roll:
	ld a, HIT_ROLL
	ret

.none:
	xor a ; HIT_NONE
	ret


; For far_call: zero flag = he jumps on it
Dkc2_IsStomp::
	call Dkc2_GetPlayerHit
	cp HIT_STOMP
	ret

; Throws the player back, away from the object. de = X speed (positive),
; hTempY = Y speed. Nothing happens while the player is already thrown back.
; GBA: PlayerKong_ReadContacts, message 3.
Dkc2_KnockPlayerBack::
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	and $7f
	cp $19
	ret z
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	ret nz
	push de
	rst_farcall Player_Recoil
	pop de
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	inc l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	rlca
	jr nc, .to_the_right
	xor a
	sub e
	ld e, a
	ld a, $00
	sbc a, d
	ld d, a
.to_the_right:
	ld hl, wPlayer + OBJ_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	ld hl, wPlayer + OBJ_YVEL
	ldh a, [hTempY]
	ld [hli], a
	ldh a, [hTempY + 1]
	ld [hl], a
	ret


; ---------------------------------------------------------------------------
; Kruncha. Walks calmly; a Kong that touches it is thrown back and Kruncha gets
; angry: 300 frames at double speed, when it hurts. Only a thrown object, two
; Kongs at once or an animal friend can defeat it.
; GBA: Kruncha_StateWalk, Kruncha_StateGetAngry, contact groups $58 and $52.

Dkc2_Kruncha::
	field D2_TIMER
	ld a, [hl]
	or a
	jp z, Dkc2_Walker
	ld a, [wFrameCounter]
	rrca
	jp c, Dkc2_Walker
	dec [hl] ; every second frame
	jp nz, Dkc2_Walker
	ld hl, wObjects + OBJ_TARGET_XVEL + 1
	call .halve
	ld hl, wObjects + OBJ_XVEL + 1
	call .halve
	xor a
	call Dkc2_SetClassAnim
	jp Dkc2_Walker

.halve:
	add hl, bc
	sra [hl]
	dec l
	rr [hl]
	ret

Dkc2_KrunchaGetAngry::
	call Dkc2_Timer
	jr nz, .wait
	set_byte D2_TIMER, 300 / 2
	ld hl, wObjects + OBJ_TARGET_XVEL
	call .double
	ld hl, wObjects + OBJ_XVEL
	call .double
	ld de, OBJGFX_KRUNCHA_ANGRY
	call Dkc2_SetAnim
	set_state Dkc2_Kruncha
.wait:
	call AnimateObject
	jp NextObject

.double:
	add hl, bc
	sla [hl]
	inc l
	rl [hl]
	ret

Dkc2_TouchKruncha::
	call Dkc2_IsHitForSure
	jp nz, Dkc2_HitByObject
	call Dkc2_GetPlayerHit
	cp HIT_ANIMAL
	jp z, Dkc2_TouchSoftEnemy
	field D2_TIMER
	ld a, [hl]
	or a
	jr z, .calm
	rst_farcall HurtPlayer
	ret

.calm:
	knock_player $0200 SCALED, -$0300 SCALED
	set_byte D2_TIMER, 83 ; 31 animation frames at $60/256 per frame
	ld de, OBJGFX_KRUNCHA_GETANGRY
	call Dkc2_SetAnim
	set_state Dkc2_KrunchaGetAngry
	ret


; ---------------------------------------------------------------------------
; Kaboing: waits, jumps, lands, and so on. D2_A = X speed of the jumps (0: on
; the spot), D2_B = script of jumps (Dkc2_KaboingScripts).
; GBA: Kaboing_StateWait, _StateLaunch, _StateAirborne, _StateLand;
; gKaboingScriptsA-J.

Dkc2_KaboingWait::
	call Dkc2_Timer
	jr nz, .draw
	; next jump of the script
	field D2_B
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, [hli]
	or a
	jr nz, .got_jump
	ld a, [hli] ; $00: back to the start of the script
	ld h, [hl]
	ld l, a
	ld a, [hli]
.got_jump:
	ld d, a ; YVEL, high byte first: never $00
	ld a, [hli]
	ld e, a
	push de
	ld a, [hli]
	ldh [hTempX], a ; gravity
	ld d, h
	ld a, l
	field D2_B
	ld [hli], a
	ld [hl], d
	pop de
	field OBJ_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	field OBJ_YACCEL
	ldh a, [hTempX]
	ld [hli], a
	ld [hl], $00
	field D2_A
	ld a, [hli]
	ld e, a
	ld d, [hl]
	call Dkc2_SetXVel
	ld de, OBJGFX_KABOING_JUMP
	call Dkc2_SetAnim
	field OBJ_CONTACT
	ld [hl], $00
	set_state Dkc2_KaboingAirborne
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

Dkc2_KaboingAirborne::
	call Dkc2_Patrol
	field OBJ_CONTACT
	bit 0, [hl]
	jr z, .draw
	field OBJ_YVEL + 1
	bit 7, [hl]
	jr nz, .draw ; just leaving the ground
	; keep the direction for the next jump
	field OBJ_TARGET_XVEL
	ld a, [hli]
	ld e, a
	ld d, [hl]
	field D2_A
	ld a, e
	ld [hli], a
	ld [hl], d
	ld de, $0000
	call Dkc2_SetXVel
	ld de, OBJGFX_KABOING_LAND
	call Dkc2_SetAnim
	set_byte D2_TIMER, 10 + 1 ; 5 animation frames at $80/256, 1 frame wait
	set_state Dkc2_KaboingWait
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; The GBA tables (velY, gravity), SCALED. db velY high, low, gravity; $00
; and a pointer: go on there.
MACRO kaboing_jump
	db HIGH(-(\1) SCALED), LOW(-(\1) SCALED), (\2) SCALED
ENDM
MACRO kaboing_loop
	db $00
	dw \1
ENDM
Dkc2_KaboingScriptA::
	kaboing_jump 640, 48
	kaboing_loop Dkc2_KaboingScriptA
Dkc2_KaboingScriptB:: ; also F
	kaboing_jump 1152, 56
	kaboing_loop Dkc2_KaboingScriptB
Dkc2_KaboingScriptC:: ; also G
	kaboing_jump 1344, 56
	kaboing_loop Dkc2_KaboingScriptC
Dkc2_KaboingScriptD:: ; also H
	kaboing_jump 1536, 56
	kaboing_loop Dkc2_KaboingScriptD
Dkc2_KaboingScriptE::
	kaboing_jump 896, 48
	kaboing_loop Dkc2_KaboingScriptE
Dkc2_KaboingScriptI::
	kaboing_jump 640, 48
	kaboing_jump 1344, 56
	kaboing_loop Dkc2_KaboingScriptI
Dkc2_KaboingScriptJ::
	kaboing_jump 896, 48
	kaboing_jump 1344, 56
	kaboing_loop Dkc2_KaboingScriptJ
Dkc2_KaboingScriptK:: ; class 134: 140 pixels far, 80 high
	kaboing_jump 1170, 33
	kaboing_loop Dkc2_KaboingScriptK


; ---------------------------------------------------------------------------
; Click-Clack: walks; a jump on it turns it on its back for 240 frames. There
; it can be carried and thrown, and another jump on it defeats it.
; GBA: ClickClack_StateFlipOver, _StateOnBack, _StateRighting; groups $5a, $57.

Dkc2_TouchClickClack::
	call Dkc2_IsHitForSure
	jp nz, Dkc2_HitByObject
	call Dkc2_GetPlayerHit
	cp HIT_STOMP
	jp nz, Dkc2_TouchSoftEnemy
	rst_farcall BouncePlayer
	; the hop onto its back
	ld de, $0000
	call Dkc2_SetXVel
	set_word OBJ_YVEL, -$0300 SCALED
; Lies on its back from here on (also after it was thrown).
Dkc2_ClickClackLieDown:
	set_word OBJ_YACCEL, $0028 SCALED
	set_byte D2_TIMER, 240
	ld de, OBJGFX_CLICKCLACK_BACK
	call Dkc2_SetAnim
	ld hl, ObjInit_ClickClack_Back
	call ApplyObjInit
	ret

ObjInit_ClickClack_Back:
	obj_handler Dkc2_ClickClackBack
	obj_touch Dkc2_TouchClickClackBack
	obj_byte OBJ_COLLISION, $04
	obj_byte D2_THROW, THROW_CLICKCLACK
	obj_byte D2_B, 0
	obj_byte OBJ_KIND, $00
	obj_end

Dkc2_ClickClackBack::
	call Dkc2_MoveOnTerrain
	field D2_B ; frames since a Kong stood against it
	ld a, [hl]
	or a
	jr z, .nobody_near
	dec [hl]
.nobody_near:
	call Dkc2_Timer
	jr nz, .draw
	; it hops back on its feet
	set_word OBJ_YVEL, -$0300 SCALED
	field OBJ_CONTACT
	ld [hl], $00
	xor a
	call Dkc2_SetClassAnim
	set_state Dkc2_ClickClackRighting
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

Dkc2_ClickClackRighting::
	call Dkc2_MoveOnTerrain
	field OBJ_CONTACT
	bit 0, [hl]
	jr z, .draw
	field D2_A ; walking speed
	ld a, [hli]
	ld e, a
	ld d, [hl]
	call Dkc2_SpeedForward
	field OBJ_TARGET_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	ld hl, ObjInit_ClickClack_Walk
	call ApplyObjInit
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

ObjInit_ClickClack_Walk:
	obj_handler Dkc2_Walker
	obj_touch Dkc2_TouchClickClack
	obj_word OBJ_YACCEL, $0080
	obj_end

Dkc2_TouchClickClackBack::
	call Dkc2_IsHitForSure
	jp nz, Dkc2_HitByObject
	call Dkc2_GetPlayerHit
	or a ; HIT_NONE
	jr nz, .hit
	set_byte D2_B, 6
	jp Dkc2_TouchPickUp

.hit:
	; He stood or walked against it just now: then the roll that B has started
	; is not meant as one, and he picks it up.
	cp HIT_STOMP
	jr z, .defeat
	field D2_B
	ld a, [hl]
	or a
	jp nz, Dkc2_TouchPickUp
.defeat:
	; the hop it was turned over with still lifts it: not twice in one jump
	field D2_TIMER
	ld a, [hl]
	cp 240 - 30
	ret nc
	jp Dkc2_TouchSoftEnemy


; ---------------------------------------------------------------------------
; Things to carry and throw that are not DKC1 barrels: crates, treasure
; chests, cannonballs, Click-Clack. OBJ_KIND = KIND_THROWABLE while carried or
; thrown; D2_THROW says what happens then. The player's side (lifting,
; carrying, throwing, putting down) is that of the barrels: Barrel_Touch in
; bank 9 and dkc2/kongs_barrels.asm.

; Klobber's barrel. In the Kong's hands it is one of DKC1's wooden barrels, and
; has their colours.
Dkc2_TouchKlobberBarrel::
	call Dkc2_PickUp
	ret nc
	call Dkc2_IsKaboom
	jr z, .kaboom
	rst_farcall Dkc2_SetBarrelPalette
	ld hl, ObjInit_Klobber_Carried
	jp ApplyObjInit

.kaboom: ; a TNT barrel
	rst_farcall Dkc2_SetTNTPalette
	ld hl, ObjInit_Kaboom_Carried
	jp ApplyObjInit

ObjInit_Klobber_Carried:
	obj_handler Barrel_Carried
	obj_word OBJ_TOUCH_HANDLER, Barrel_Touch
	obj_byte OBJ_COLLISION, $00
	obj_byte OBJ_HITBOX, $07
	obj_word OBJ_ANIM, OBJGFX_BARREL_CARRIED
	obj_byte OBJ_ANIM_TIMER, 0
	obj_byte BARREL_TYPE, $01
	obj_byte BARREL_FRAGILE, $01
	obj_end

ObjInit_Kaboom_Carried:
	obj_include ObjInit_Klobber_Carried
	obj_word OBJ_ANIM, Anim_TNTBarrel_PickUp
	obj_byte BARREL_TYPE, $03
	obj_end

; Touch routine of one lying around: picked up as DKC1's barrels are.
Dkc2_TouchPickUp::
	call Dkc2_PickUp
	ret nc
	ld hl, ObjInit_Throwable_Carried
	call ApplyObjInit
	ld a, $02
	call Dkc2_SetThrowAnim
	jp MarkObjectSpawnDone

; Carry = the player has taken the object that he touches.
Dkc2_PickUp:
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	ldh a, [hJoyHeld]
	bit 1, a
	ret z
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	or a
	ret nz
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	ret nz
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ret nc
	rst_farcall Player_PickUp
	ld hl, wPlayer + PLAYER_HELD_OBJECT
	ld a, c
	ld [hli], a
	ld [hl], b
	scf
	ret

; Animation scripts by D2_THROW: lying there, in the hands or thrown
Dkc2_ThrowAnims:
	dw OBJGFX_CRATE_ANIM, OBJGFX_CRATE_HELD
	dw OBJGFX_CHEST_ANIM, OBJGFX_CHEST_ANIM
	dw OBJGFX_CANNONBALL_ANIM, OBJGFX_CANNONBALL_ANIM
	dw OBJGFX_CLICKCLACK_BACK, OBJGFX_CLICKCLACK_HELD
	dw OBJGFX_EGG_STILL, OBJGFX_EGG_STILL

; OBJ_ANIM = script a / 2 of Dkc2_ThrowAnims
Dkc2_SetThrowAnim:
	ld e, a
	field D2_THROW
	ld a, [hl]
	add a, a
	add a, a
	add a, e
	add a, LOW(Dkc2_ThrowAnims)
	ld l, a
	adc a, HIGH(Dkc2_ThrowAnims)
	sub l
	ld h, a
	ld a, [hli]
	ld d, [hl]
	ld e, a
	jp Dkc2_SetAnim

ObjInit_Throwable_Carried: ; the player's code moves it with his hands
	obj_handler Barrel_Carried
	obj_byte OBJ_KIND, KIND_THROWABLE
	obj_byte OBJ_COLLISION, $00
	obj_end

; For the player's code, after it has thrown or dropped object bc as if it
; were a barrel: a crate, a chest... goes on with its own routine.
Dkc2_AfterThrow::
	field OBJ_KIND
	ld a, [hl]
	cp KIND_THROWABLE
	ret nz
	set_state Dkc2_Thrown
	field D2_THROW
	ld a, [hl]
	cp THROW_CHEST
	jr z, .fast
	cp THROW_CANNONBALL
	ret nz
	field D2_B
	ld a, [hl]
	or a
	ret z ; a boss's
.fast:
	ld a, [wKongThrowUp]
	or a
	ret nz
	; Cannonballs and chests fly faster and flatter than the first game's
	; barrels: one goes through several enemies. GBA: Cannonball_StateThrown,
	; TreasureChest_StateThrown.
	set_byte D2_TIMER, 10
	set_word OBJ_YVEL, 0
	set_word OBJ_YACCEL, 0
	set_word OBJ_TARGET_YVEL, $0400
	set_word OBJ_TARGET_XVEL, 0
	set_word OBJ_XACCEL, BALL_BRAKE
	ld de, BALL_SPEED_DIDDY
	ld a, [wKongs]
	rrca
	jr nc, .got_speed
	ld de, BALL_SPEED_DIXIE
.got_speed:
	field OBJ_XVEL + 1
	bit 7, [hl]
	jr z, .right
	xor a
	sub e
	ld e, a
	ld a, 0
	sbc a, d
	ld d, a
.right:
	ld a, d
	ld [hld], a
	ld [hl], e
	ret

DEF BALL_SPEED_DIDDY EQU $0880
DEF BALL_SPEED_DIXIE EQU $0600
DEF BALL_BRAKE       EQU $32

; Thrown, with the speeds of a thrown barrel (dkc2/kongs_barrels.asm). D2_TIMER
; = BARREL_BOUNCES, frames of level flight.
Dkc2_Thrown::
	field D2_TIMER
	ld a, [hl]
	or a
	jr z, .fly
	dec [hl]
	jr nz, .fly
	set_word OBJ_YACCEL, $005a
.fly:
	rst_farcall Barrel_Fly
	field D2_THROW
	ld a, [hl]
	cp THROW_CHEST
	jr nz, .contact
	field CHEST_PAUSE
	ld a, [hl]
	or a
	jr z, .contact
	dec [hl]
	jr .no_contact

.contact:
	call Dkc2_CheckThrownContact
.no_contact:
	field OBJ_FLAGS
	ld a, [hl]
	or a
	jp z, NextObject ; it broke on an enemy
	field OBJ_CONTACT
	ld e, [hl]
	field D2_THROW
	ld a, [hl]
	or a
	jr z, .crate
	cp THROW_EGG
	jr nz, .no_crate
	; an egg put down stays whole
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	jr nz, .crate
	bit 0, e
	jr z, .draw
	call Dkc2_EggRests
	jr .draw

.crate:
	ld a, e
	and $03
	jr z, .draw
	call Dkc2_BreakThrowable
	jp NextObject

.no_crate:
	bit 1, e
	jr z, .no_wall
	; back from a wall at half the speed
	ld hl, wObjects + OBJ_XVEL
	push de
	call NegateObjectWord
	field OBJ_XVEL + 1
	sra [hl]
	dec l
	rr [hl]
	ld hl, wObjects + OBJ_TARGET_XVEL
	call NegateObjectWord
	pop de
.no_wall:
	bit 0, e
	jr z, .draw
	set_word OBJ_TARGET_XVEL, 0
	field OBJ_XACCEL
	ld a, [hl]
	cp BALL_BRAKE
	jr z, .brakes
	ld a, $14 SCALED
	ld [hli], a
	ld [hl], 0
.brakes:
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	jr nz, .draw
	; at rest
	field D2_THROW
	ld a, [hl]
	cp THROW_CLICKCLACK
	jr nz, .rest
	call Dkc2_ClickClackLieDown
	jr .draw

.rest:
	call Dkc2_ThrowableRest
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; Lies on the ground again, to be picked up.
Dkc2_ThrowableRest::
	ld hl, ObjInit_Throwable_Rest
	call ApplyObjInit
	xor a
	jp Dkc2_SetThrowAnim

ObjInit_Throwable_Rest:
	obj_handler Dkc2_ThrowableIdle
	obj_touch Dkc2_TouchPickUp
	obj_byte OBJ_COLLISION, $08
	obj_word OBJ_YACCEL, $0028 SCALED
	obj_end

Dkc2_ThrowableIdle::
	call Dkc2_MoveOnTerrain
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; Thrown object bc has hit an enemy.
Dkc2_ThrowableHit:
	field D2_THROW
	ld a, [hl]
	or a
	jr z, Dkc2_BreakThrowable
	cp THROW_EGG
	jp z, Dkc2_BreakEgg
	cp THROW_WEB
	jp z, DeleteObject
	cp THROW_CHEST
	ret nz
	field D2_A
	dec [hl]
	jr z, Dkc2_BreakThrowable
	; not yet: it stops, hops and falls, also out of the hands, and hits nothing
	; for half a second. GBA: TreasureChest_StateBreak.
	call Dkc2_LeaveHands
	set_byte OBJ_COLLISION, 0
	set_word OBJ_XVEL, 0
	set_word OBJ_TARGET_XVEL, 0
	set_word OBJ_YVEL, -$0400
	set_word OBJ_YACCEL, $005a
	set_word OBJ_TARGET_YVEL, $0400
	set_byte D2_TIMER, 0
	set_byte CHEST_PAUSE, 30
	set_state Dkc2_Thrown
	ret

DEF CHEST_PAUSE EQU D2_B + 1

; Breaks bc: debris, noise, and out of the player's hands.
Dkc2_BreakThrowable::
	field D2_THROW
	ld a, [hl]
	cp THROW_EGG
	jp z, Dkc2_BreakEgg
	call Dkc2_LeaveHands
	rst_farcall SpawnBarrelDebris
	ld a, $12
	ld [wSFXQueue + 3], a
	field D2_THROW
	ld a, [hl]
	cp THROW_CHEST
	jr nz, .delete
	rst_farcall Dkc2_ReleaseChestItem
.delete:
	jp DeleteObjectForGood

; Object bc disappears, also out of the player's hands.
Dkc2_TakeAway::
	call Dkc2_LeaveHands
	jp DeleteObjectForGood

Dkc2_LeaveHands::
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp $01
	ret nz
	ld hl, wPlayer + PLAYER_HELD_OBJECT
	ld a, [hli]
	cp c
	ret nz
	ld a, [hl]
	cp b
	ret nz
	xor a
	ld [wPlayer + PLAYER_HOLD_KIND], a
	push bc
	ld bc, $0000
	rst_farcall Player_SetKongOnLand
	pop bc
	ret


; ---------------------------------------------------------------------------
; Klobber: a barrel until the player comes near, then it runs at the player and
; pushes. A jump on it sends it back into its barrel, which can be carried.
; GBA: Klobber_StateInBarrel, _StatePopOut, _StateRun, _StateStomped,
; _StateWithdraw; contact group $59.

; $80 on the GBA. Here the screen ends about 100 pixels in front of a running
; Kong, and it wakes only when it can be seen.
DEF KLOBBER_NEAR EQU 96

Dkc2_KlobberBarrel::
	call Dkc2_MoveOnTerrain
	call Dkc2_Timer
	jr nz, .draw
	call Dkc2_IsPlayerNear
	jr nc, .draw
	cp KLOBBER_NEAR SCALED
	jr nc, .draw
	call Dkc2_FacePlayer
	ld hl, ObjInit_Klobber_PopOut
	call ApplyObjInit
	call Dkc2_IsKaboom
	ld hl, ObjInit_Kaboom_PopOut
	call z, ApplyObjInit
	jr Dkc2_KlobberPopOut

.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

Dkc2_KlobberPopOut::
	call Dkc2_MoveOnTerrain
	call Dkc2_Timer
	jr nz, .draw
	set_state Dkc2_KlobberRun
	xor a
	call Dkc2_SetClassAnim
.draw:
	call AnimateObject
	jp NextObject

ObjInit_Kaboom_PopOut:
	obj_word OBJ_ANIM, OBJGFX_KABOOM_POPOUT
	obj_byte D2_CLASS, D2CLASS_KABOOM
	obj_end

ObjInit_Klobber_PopOut:
	obj_handler Dkc2_KlobberPopOut
	obj_touch Dkc2_TouchKlobber
	obj_word OBJ_ANIM, OBJGFX_KLOBBER_POPOUT
	obj_byte OBJ_ANIM_TIMER, 0
	obj_byte D2_TIMER, 48 ; 12 animation frames at $40/256
	obj_byte D2_CLASS, D2CLASS_KLOBBER
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_KIND, $00
	obj_byte OBJ_HITBOX, OBJGFX_KLOBBER_BOX
	obj_word OBJ_XACCEL, $0020 SCALED
	obj_word OBJ_XVEL, $0000
	obj_end

Dkc2_KlobberRun::
	call Dkc2_FacePlayer
	ld de, $0400 SCALED
	call Dkc2_SpeedForward
	field OBJ_TARGET_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	call Dkc2_MoveOnTerrain
	call Dkc2_OnThorns
	jr nz, .thorns
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

.thorns: ; he runs into them. GBA: Klobber_HandleContacts
	call Dkc2_Defeat
	jp NextObject

; nz: the object touches ground or a wall that has thorns
Dkc2_OnThorns::
	field OBJ_CONTACT
	ld a, [hl]
	and $03
	ret z
	field OBJ_TERRAIN_B
	ld a, [hl]
	and THORNS
	ret

Dkc2_TouchKlobber::
	call Dkc2_IsHitForSure
	jr z, .not_hit
	call Dkc2_IsKaboom
	jp nz, Dkc2_HitByObject
	call Dkc2_UseUpObject
	jr Dkc2_KaboomExplodes

.not_hit:
	call Dkc2_GetPlayerHit
	cp HIT_STOMP
	jr z, .stomp
	ld e, a
	call Dkc2_IsKaboom
	jr z, .kaboom
	ld a, e
	cp HIT_ANIMAL
	jp z, Dkc2_TouchSoftEnemy
	jr .push

.kaboom: ; a roll makes it explode as well, but without harm
	ld a, e
	or a ; HIT_NONE
	jr nz, Dkc2_KaboomExplodes
	rst_farcall HurtPlayer
	jr Dkc2_KaboomExplodes

.stomp:
	rst_farcall BouncePlayer
	ld de, $0000
	call Dkc2_SetXVel
	call Dkc2_IsKaboom
	ld de, OBJGFX_KLOBBER_WITHDRAW
	jr nz, .got_anim
	ld de, OBJGFX_KABOOM_WITHDRAW
.got_anim:
	call Dkc2_SetAnim
	set_byte D2_TIMER, 48
	field OBJ_COLLISION
	ld [hl], $00
	set_state Dkc2_KlobberWithdraw
	ret

.push:
	call Dkc2_KlobberSteals
	ld hl, wObjects + OBJ_XVEL
	call NegateObjectWord
	lead_is_dixie
	jr nc, .diddy
	knock_player $0200 SCALED, -$0300 SCALED
	ret

.diddy:
	knock_player $0080 SCALED, -$0450 SCALED
	ret

; Kaboom is a Klobber in a TNT barrel. GBA: Kaboom_*, contact group $53
Dkc2_KaboomExplodes:
	call Dkc2_CountEnemy
	set_byte OBJ_COLLISION, $00
	set_byte OBJ_KIND, $0c
	set_byte BARREL_TYPE, $03
	rst_farcall BreakBarrel
	jp AnimateObject ; not his picture in the explosion's colours for a frame

; Zero flag set if it is one. e is kept
Dkc2_IsKaboom:
	field KLOBBER_STEALS
	ld a, [hl]
	cp KLOBBER_IS_KABOOM
	ret

; The yellow one knocks 10 bananas out of the Kong, which are lost, the black
; one a life. GBA: Klobber_KnockOutBananas, Klobber_KnockOutLife.
Dkc2_KlobberSteals:
	field KLOBBER_STEALS
	ld a, [hl]
	or a
	ret z
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	and $7f
	cp $19
	ret z ; still thrown back
	field KLOBBER_STEALS
	dec [hl]
	jr z, .bananas
	inc [hl]
	rst_farcall W6_KlobberTakesLife
	ret

.bananas:
	inc [hl]
	ld hl, wBananas
	ld a, [hl]
	or a
	ret z
	sub $10
	daa
	jr nc, .got_count
	xor a
.got_count:
	ld [hl], a
	ld hl, wHUDFlags
	set 0, [hl]
	ld a, [wObjectFreeCount]
	or a
	ret z
	push bc
	ld bc, 0
	rst_farcall SaveObjectPosition
	call AllocObject
	ld hl, ObjInit_LostBananas
	call InitObject
	rst_farcall MoveObjectToSavedPosition
	pop bc
	ret

ObjInit_LostBananas:
	obj_byte OBJ_FLAGS, $11
	obj_handler Obj_MoveAndAnimate
	obj_byte OBJ_LAYER, $01
	obj_word OBJ_ANIM, OBJGFX_BUNCH_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_BUNCH_PAL
	obj_word OBJ_YVEL, -$0200
	obj_word OBJ_YACCEL, $0020
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_end

Dkc2_KlobberWithdraw::
	call Dkc2_MoveOnTerrain
	call Dkc2_Timer
	jr nz, .draw
	ld hl, ObjInit_Klobber_InBarrel
	call ApplyObjInit
	field BARREL_TYPE
	ld [hl], $01
	inc l
	ld [hl], $01 ; BARREL_FRAGILE
	call Dkc2_IsKaboom
	jr nz, .draw
	ld de, OBJGFX_KABOOM_BARREL
	call Dkc2_SetAnim
	set_byte BARREL_TYPE, $03
.draw:
	call AnimateObject
	jp NextObject

ObjInit_Klobber_InBarrel:
	obj_handler Dkc2_KlobberBarrel
	obj_touch Dkc2_TouchKlobberBarrel
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_KIND, $0c
	obj_byte OBJ_HITBOX, $07
	obj_word OBJ_ANIM, OBJGFX_KLOBBER_BARREL
	obj_byte OBJ_ANIM_TIMER, 0
	obj_byte D2_TIMER, 50
	obj_end

; carry = the player is within $80 GBA pixels, distances measured
; as there: the longer axis plus half the shorter one
Dkc2_IsPlayerNear::
	ld de, wPlayer + OBJ_X
	field OBJ_X
	call Dkc2_Distance
	ret nc
	ldh [hTempX], a
	ld de, wPlayer + OBJ_Y
	field OBJ_Y
	call Dkc2_Distance
	ret nc
	ld e, a
	ldh a, [hTempX]
	cp e
	jr nc, .x_longer
	ld d, a
	ld a, e
	ld e, d
.x_longer:
	srl e
	add a, e
	ret c ; cannot happen: both are below 128
	cp 128 SCALED
	ret

; ---------------------------------------------------------------------------
; Klinger: climbs its rope in pulls, lets go at the top and slides down.
; D2_A = top, D2_B = bottom of its way (Y in the level).
; GBA: Klinger_StateClimb, _StatePause, _StateLetGo, _StateSlideDown, _StateGrab.

Dkc2_KlingerSlide::
	call UpdateVelocity
	call ApplyVelocity
	field D2_B
	call Dkc2_CompareY
	jr c, .draw
	; caught hold again
	ld de, OBJGFX_KLINGER_GRAB
	call Dkc2_SetAnim
	set_byte D2_TIMER, 24
	set_word OBJ_YVEL, 0
	set_word OBJ_TARGET_YVEL, 0
	set_word OBJ_YACCEL, 6 SCALED
	set_state Dkc2_KlingerGrab
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

Dkc2_KlingerGrab::
	call Dkc2_Timer
	jr nz, .draw
	xor a
	call Dkc2_SetClassAnim
	set_state Dkc2_KlingerClimb
.draw:
	call AnimateObject
	jp NextObject

Dkc2_KlingerClimb::
	field D2_TIMER
	ld a, [hl]
	or a
	jr nz, .no_pull
	; a pull every half of the 16-frame animation at $40/256
	ld [hl], 32
	set_word OBJ_YVEL, -$0100 SCALED
.no_pull:
	field D2_TIMER
	dec [hl]
	call UpdateVelocity
	call ApplyVelocity
	field D2_A
	call Dkc2_CompareY
	jr nc, .draw
	set_byte D2_TIMER, 32
	set_state Dkc2_KlingerPause
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; It lets go only when it can be seen: the GBA shows more above a Kong on the rope.
Dkc2_KlingerPause::
	call Dkc2_Timer
	jr nz, .draw
	call Dkc2_IsOnScreen
	jr nc, .draw
	set_word OBJ_YVEL, 0
	set_word OBJ_TARGET_YVEL, $0200 SCALED
	set_word OBJ_YACCEL, $0018 SCALED
	ld de, OBJGFX_KLINGER_SLIDE
	call Dkc2_SetAnim
	set_state Dkc2_KlingerSlide
.draw:
	call AnimateObject
	jp NextObject

; carry = the object's position is on the screen, 16 pixels or more from the top.
; Keeps hl.
Dkc2_IsOnScreen::
	push hl
	call GetObjectScreenPos
	pop hl
	ldh a, [hSpriteX + 1]
	ld d, a
	ldh a, [hSpriteY + 1]
	or d
	ret nz ; no carry
	ldh a, [hSpriteX]
	cp 160 + 8
	ret nc
	ldh a, [hSpriteY]
	sub 16 + 16
	cp 144 - 16
	ret

; carry = OBJ_Y is less than the word at hl
Dkc2_CompareY::
	ld a, [hli]
	ld e, a
	ld d, [hl]
	field OBJ_Y
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	ret


; ---------------------------------------------------------------------------
; Zinger and Flitter: hover, or fly to and fro between RANGE_MINUS and
; RANGE_PLUS, on the axis of their target speed, and bob a pixel.
; GBA: Zinger_StateFly, Flitter_StateFly, Motion_UpdatePatrol, SineOffset_Apply.

; faces the way it flies
Dkc2_Flyer::
	call Dkc2_Fly
.face:
	call Dkc2_FaceMovement
	jr Dkc2_FlyerFacingPlayer.draw

; Flotsam: also stays below the surface
Dkc2_FlyerInWater::
	call Dkc2_Fly
	rst_farcall Water_ReturnFish ; levels_water.asm
	jr Dkc2_Flyer.face

; faces the player (Zingers that hover or fly up and down)
Dkc2_FlyerFacingPlayer::
	call Dkc2_Fly
	call Dkc2_FacePlayer
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

Dkc2_Fly::
	field OBJ_TARGET_XVEL
	ld a, [hli]
	or [hl]
	ld hl, wObjects + OBJ_TARGET_YVEL
	add hl, bc
	or [hl]
	inc l
	or [hl]
	jr z, .bob ; hovers
	call TurnAtRangeLimit
	call UpdateVelocity
	call ApplyVelocity
.bob:
	; the sprite only: up for 32 frames, down for 32
	ld a, [wFrameCounter]
	and $1f
	ret nz
	ld a, [wFrameCounter]
	bit 5, a
	field OBJ_Y
	jr z, .down
	inc [hl]
	ret nz
	inc l
	inc [hl]
	ret

.down:
	ld a, [hl]
	sub 1
	ld [hli], a
	ret nc
	dec [hl]
	ret

; Zinger, Flotsam, Lockjaw, Shuri (GBA groups $51, $54): any touch hurts a
; Kong on foot; thrown objects and animal friends defeat them.
Dkc2_TouchSpikyEnemy::
	call Dkc2_IsHitForSure
	jp nz, Dkc2_HitByObject
	ld a, [wPlayer + PLAYER_ANIMAL]
	or a
	jp nz, Dkc2_TouchSoftEnemy
	rst_farcall HurtPlayer
	ret

; Red Zinger: nothing here defeats it, but barrels still break on it.
Dkc2_TouchRedZinger::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	jp nz, Dkc2_UseUpObject
	; Rambi and Rattly bounce on it as on the yellow one, but it stays (GBA: messages $16 and $17)
	ld a, [wPlayer + PLAYER_ANIMAL]
	cp ANIMAL_RATTLY
	jr z, .jumper
	cp $08 ; Rambi
	jr nz, .hurt
.jumper:
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr c, .hurt ; on the ground
	; more than 4 pixels above it?
	field OBJ_Y
	ld a, [wPlayer + OBJ_Y]
	add a, $04
	ld e, a
	ld a, [wPlayer + OBJ_Y + 1]
	adc a, $00
	ld d, a
	ld a, e
	sub [hl]
	inc l
	ld a, d
	sbc a, [hl]
	jr nc, .hurt
	call Dkc2_BounceAnimal
	xor a
	ld [wPlayer + PLAYER_BOUNCES], a ; no extra lives for it
	ret

.hurt:
	rst_farcall HurtPlayer
	ret


; BouncePlayer, but Rambi jumps anew from what he comes down on, as high as from the
; ground (GBA: PlayerKong_HandleContacts, Dixie_StateRambiJump). In the first game the
; second of two enemies one after the other did not throw him up again.
Dkc2_BounceAnimal:
	ld a, [wPlayer + PLAYER_ANIMAL]
	cp $08
	jr nz, .bounce
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	jr c, .bounce ; on the ground
	ld a, [wPlayer + OBJ_YVEL + 1]
	rlca
	jr c, .bounce ; on his way up
	push bc
	ld bc, 0
	rst_farcall PlayerRambi_Jump
	pop bc
	ret
.bounce:
	rst_farcall BouncePlayer
	ret


; ---------------------------------------------------------------------------
; Lockjaw: swims to and fro. When the player comes within 60 GBA pixels (40 up
; or down) it turns to him, glides on for 48 frames and then shoots at the place
; where he was. D2_THROW = its swimming speed.
; GBA: Lockjaw_StateSwim, _StateAttackTurn, _StateBackUp, _StateLunge.
DEF LOCKJAW_SPEED EQU D2_THROW

Dkc2_Lockjaw::
	call TurnAtRangeLimitX
	call UpdateVelocity
	call ApplyVelocity
	call Dkc2_FaceMovement
	call Dkc2_ReturnToSpawnY
	rst_farcall Water_KeepFishBelow ; levels_water.asm
	ld de, wPlayer + OBJ_X
	field OBJ_X
	call Dkc2_Distance
	jr nc, .draw
	cp 60 SCALED + 1
	jr nc, .draw
	ld de, wPlayer + OBJ_Y
	field OBJ_Y
	call Dkc2_Distance
	jr nc, .draw
	cp 40 SCALED + 1
	jr nc, .draw
	; seen: remember where he is
	ld de, wPlayer + OBJ_X
	field D2_A
	call .copy_word
	ld de, wPlayer + OBJ_Y
	field D2_B
	call .copy_word
	field OBJ_ANIM_FLAGS
	res 7, [hl]
	call Dkc2_FacePlayer
	jr c, .turned
	ld de, $0180 SCALED
	ld a, 48
	jr .glide

.turned:
	ld de, $0200 SCALED
	ld a, 28 + 48
.glide:
	field D2_TIMER
	ld [hl], a
	call Dkc2_SpeedForward
	call Dkc2_SetXVel
	set_word OBJ_TARGET_XVEL, 0
	set_word OBJ_XACCEL, 8 SCALED
	ld de, OBJGFX_LOCKJAW_BACKUP
	call Dkc2_SetAnim
	set_state Dkc2_LockjawGlide
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

.copy_word:
	ld a, [de]
	ld [hli], a
	inc de
	ld a, [de]
	ld [hl], a
	ret

Dkc2_LockjawGlide::
	call UpdateVelocity
	call ApplyVelocity
	rst_farcall Water_KeepFishBelow ; levels_water.asm
	call Dkc2_Timer
	jr nz, .draw
	call Dkc2_AimAtTarget
	set_byte D2_TIMER, 60
	ld de, OBJGFX_LOCKJAW_LUNGE
	call Dkc2_SetAnim
	set_state Dkc2_LockjawLunge
.draw:
	call AnimateObject
	jp NextObject

Dkc2_LockjawLunge::
	call Dkc2_MoveOnTerrain
	rst_farcall Water_KeepFishBelow ; levels_water.asm
	call Dkc2_Timer
	jr nz, .draw
	; slows down
	xor a
	field OBJ_TARGET_XVEL
	ld [hli], a
	ld [hl], a
	field OBJ_TARGET_YVEL
	ld [hli], a
	ld [hl], a
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	ld e, a
	field OBJ_YVEL
	ld a, [hli]
	or [hl]
	or e
	jr nz, .draw
	; swims on, to the side it faces
	set_word OBJ_XACCEL, $0010 SCALED
	field LOCKJAW_SPEED
	ld e, [hl]
	ld d, $00
	call Dkc2_SpeedForward
	field OBJ_TARGET_XVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	xor a
	call Dkc2_SetClassAnim
	set_state Dkc2_Lockjaw
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

; Moves OBJ_Y back to where the object was placed, a pixel every 4 frames
; (GBA: $40/256 a frame); at a smaller scale every 8.
Dkc2_ReturnToSpawnY:
	ld a, [wFrameCounter]
IF SCALE_NUM == SCALE_DEN
	and $03
ELSE
	and $07
ENDC
	ret nz
	call GetOffsetFromSpawnY ; de = OBJ_Y less that
	ld a, d
	or e
	ret z
	field OBJ_Y
	bit 7, d
	jr z, .up
	inc [hl]
	ret nz
	inc l
	inc [hl]
	ret

.up:
	ld a, [hl]
	sub 1
	ld [hli], a
	ret nc
	dec [hl]
	ret

; Target speeds and accelerations towards the point in D2_A, D2_B: $200 on the
; straight line, reached in 16 frames.
Dkc2_AimAtTarget::
	field D2_A
	ld d, h
	ld e, l
	field OBJ_X
	call .difference
	ldh [hTempX], a       ; length
	ld a, d
	ldh [hTempX + 1], a   ; sign
	field D2_B
	ld d, h
	ld e, l
	field OBJ_Y
	call .difference
	ldh [hTempY], a
	ld a, d
	ldh [hTempY + 1], a
	; longer axis: speed from the table; shorter one: in proportion
	ldh a, [hTempX]
	ld d, a
	ldh a, [hTempY]
	cp d
	jr nc, .y_longer
	ld e, a
	call .speeds
	ldh a, [hTempX + 1]
	push hl
	field OBJ_TARGET_XVEL
	call .set_axis
	pop de
	ldh a, [hTempY + 1]
	field OBJ_TARGET_YVEL
	jr .set_axis

.y_longer:
	ld e, d
	ld d, a
	call .speeds
	ldh a, [hTempY + 1]
	push hl
	field OBJ_TARGET_YVEL
	call .set_axis
	pop de
	ldh a, [hTempX + 1]
	field OBJ_TARGET_XVEL
; hl = target speed field, de = speed, a = sign: speed and 1/16 of it as the
; acceleration (the word after the target speed)
.set_axis:
	push de
	rlca
	jr nc, .positive
	xor a
	sub e
	ld e, a
	ld a, $00
	sbc a, d
	ld d, a
.positive:
	ld a, e
	ld [hli], a
	ld a, d
	ld [hli], a
	pop de
	ld a, d
	swap a
	ld d, a
	ld a, e
	swap a
	and $0f
	or d
	inc a ; never 0
	ld [hli], a
	ld [hl], $00
	ret

; [de] - [hl]: a = its length (at most 255), d = high byte with the sign
.difference:
	ld a, [de]
	sub [hl]
	ld c, a
	inc de
	inc hl
	ld a, [de]
	sbc a, [hl]
	ld d, a
	ld a, c
	jr nc, .length
	cpl
	inc a
.length:
	push af
	; bc is the object: its low byte was used
	ld a, l
	sub LOW(wObjects)
	and $c0
	ld c, a
	pop af
	ret

; d = longer, e = shorter distance: de = speed along the longer, hl = along the
; shorter one
.speeds:
	push bc
	call Dkc2_GetRatio
	ld a, c
	swap a
	and $0e
	ld hl, .table
	add a, l
	ld l, a
	adc a, h
	sub l
	ld h, a
	ld a, [hli]
	ld d, [hl]
	ld e, a
	push de
	call Dkc2_Multiply
	pop de
	pop bc
	ret

; $200 / sqrt(1 + ratio ^ 2)
.table:
	dw 511 SCALED, 503 SCALED, 489 SCALED, 469 SCALED
	dw 446 SCALED, 422 SCALED, 397 SCALED, 373 SCALED

; c = 256 * e / d, at most $ff, for e <= d. a and b are lost too.
Dkc2_GetRatio::
	ld a, d
	cp e
	ld c, $ff
	ret z
	ld a, e
	ld b, 8
.next_bit:
	add a, a
	jr c, .fits
	cp d
	jr c, .no_fit
.fits:
	sub d
	scf
	jr .shift_in
.no_fit:
	or a
.shift_in:
	rl c
	dec b
	jr nz, .next_bit
	ret

; hl = de * c / 256. a is kept, b, c and de are lost.
Dkc2_Multiply::
	ld hl, $0000
	ld b, 8
.next_bit:
	srl d
	rr e
	sla c
	jr nc, .skip_add
	add hl, de
.skip_add:
	dec b
	jr nz, .next_bit
	ret


; ---------------------------------------------------------------------------
; Shuri: spins through the water and bounces off everything solid.
; OBJ_TARGET_XVEL, OBJ_TARGET_YVEL = its speed. GBA: Shuri_StateFly.
Dkc2_Shuri::
	field OBJ_TARGET_XVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	call Dkc2_SetXVel
	field OBJ_TARGET_YVEL
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	call ApplyVelocity
	call Shuri_KeepBelow
	jr c, .collide
	; The water is far below. The surface may be inside of the ground here, and
	; getting out of that takes frames of time: it waits unseen for the water.
	field OBJ_FLAGS
	res 4, [hl]
	set_byte OBJ_COLLISION, $00
	set_state Dkc2_ShuriWaits
	jp NextObject

.collide:
	rst_farcall CollideWithTerrain
	; the axis on which something stopped it
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	jr nz, .check_y
	ld hl, wObjects + OBJ_TARGET_XVEL
	call NegateObjectWord
.check_y:
	field OBJ_YVEL
	ld a, [hli]
	or [hl]
	jr nz, .draw
	ld hl, wObjects + OBJ_TARGET_YVEL
	call NegateObjectWord
.draw:
	call AnimateObject
	call DespawnIfOutOfRange
	jp NextObject

Dkc2_ShuriWaits::
	call Shuri_KeepBelow
	jr nc, .wait
	field OBJ_FLAGS
	set 4, [hl]
	set_byte OBJ_COLLISION, $04 ; as Init_Flyer
	set_state Dkc2_Shuri
.wait:
	call DespawnIfOutOfRange
	jp NextObject

; Not above the surface. No carry = it would have to go more than 8 pixels down;
; then it stays where it is.
Shuri_KeepBelow:
	field OBJ_Y
	ld a, [hli]
	ld h, [hl]
	ld l, a
	push hl
	rst_farcall Water_KeepFishBelow ; levels_water.asm
	pop de
	field OBJ_Y
	ld a, [hli]
	sub e
	ld h, [hl]
	ld l, a
	ld a, h
	jr nc, .no_borrow
	dec a
.no_borrow:
	cp d
	jr nz, .far
	ld a, l
	cp 8
	ret c
.far:
	field OBJ_Y
	ld [hl], e
	inc l
	ld [hl], d
	or a
	ret


; The main loop waits here for the next picture. The first game waits for a VBlank even
; when one has come while the game was still busy, so a step that takes a line too long
; takes two pictures. In a level the next step begins at once here, unless the next
; VBlank is near: then a room that takes 1.2 pictures for a step has 5 steps in 6.
DEF STEP_LAST_LINE EQU 112
Dkc2_WaitForStep::
	ldh a, [hGameState]
	cp $40 ; State_Level
	jr nz, .wait
	di
	ldh a, [hVBlankDone]
	or a
	jr z, .wait
	ldh a, [rLY]
	cp $90
	jr nc, .begin
	cp STEP_LAST_LINE
	jr nc, .too_late
	; The next step writes over the tiles of the pictures that are on the screen now,
	; so those that are ready must be shown first.
	ld a, HIGH(wShadowOAM)
	call hOAMDMA
	jr .begin

.too_late:
	xor a
	ldh [hVBlankDone], a
.wait:
	; with di: a VBlank that comes after the look at hVBlankDone still ends the halt
	di
	ldh a, [hVBlankDone]
	or a
	jr nz, .begin
	halt
	nop
	ei
	nop
	jr .wait

.begin:
	xor a
	ldh [hVBlankDone], a
	ei
	ret

; ---------------------------------------------------------------------------
; More than 40 sprites in a frame: the layer copied last loses some. That can
; be the start of layer 1, and there the Kong is. So layer 1 is cut at its end
; instead, but not into the Kong's own (at most 8) sprites. Every other frame
; the layers are copied the other way round and other objects lose, so nothing
; stays invisible.
Dkc2_TrimSprites::
	ld a, [wFrameCounter]
	ld [wSentLevel], a
	; One entry of SENT_TILES each time, all of a bank's in 64 frames: it goes when it is old, or it would look like a new
	; one after 256 frames
	ld e, a
	add a, a
	and $7c
	add a, LOW(SENT_TILES)
	jr c, .entry_done
	ld l, a
	ldh a, [hSpriteBufferPhase]
	and $01
	add a, HIGH(SENT_TILES)
	ld h, a
	ld a, [hl]
	cp e
	jr z, .entry_done
	inc l
	inc l
	ld [hl], 0 ; no frame has this address
.entry_done:
	; Kackle comes after all the others, and gives way to them himself
	ld a, [wKackle]
	or a
	jr z, .no_kackle
	rst_farcall Kackle_Draw
.no_kackle:
	; the first sprites are kept for Dkc2_DrawBonusCounters
	ld a, [wBonusRoom]
	or a
	jr z, .got_reserve
	ld a, [wBonusGoal]
	add a, LOW(.reserves)
	ld l, a
	adc a, HIGH(.reserves)
	sub l
	ld h, a
	ld a, [hl]
.got_reserve:
	ld [wOAMReserve], a
	ld a, [wBonusGoal]
	or a
	call nz, .lower_bananas
	ldh a, [hSpriteBufferPhase]
	rrca
	ld a, 0
	jr c, .forward ; layer 0 is copied last
	ldh a, [hSpriteLayerFill]
.forward:
	ld e, a
	ldh a, [hSpriteLayerFill + 2]
	add a, e
	ret c
	ld e, a
	ld a, [wOAMReserve]
	cpl
	add a, 40 * 4 + 1
	sub e
	jr nc, .got_room
	xor a
.got_room:
	cp 8 * 4
	jr nc, .limit
	ld a, 8 * 4
.limit:
	ld e, a
	ldh a, [hSpriteLayerFill + 1]
	cp e
	jr c, .kong_first
	ld a, e
	ldh [hSpriteLayerFill + 1], a
.kong_first:
; Of more than ten sprites on a line the first ten are seen. So the first game turns the
; order in each layer round every other frame, and those that are too many flicker. The
; Kong is the first in his layer, and would be the last then: he is put at its end before
; it is turned round, and so always is the first. The others have what is left in turn.
	ld hl, wKongSprites
	ld b, [hl]
	ld [hl], 0
	ld a, b
	or a
	ret z
	cp $100 - LOW(wKongSpritesCopy) + 1
	ret nc
	ldh a, [hSpriteBufferPhase]
	rrca
	ret c ; not turned round in this frame
	ld a, [wPlayer + OBJ_LAYER]
	dec a
	ret nz
	ldh a, [hSpriteLayerFill + 1]
	sub b
	ret c
	ret z
	ld c, a ; bytes of the others
	push bc
	ld hl, wSpriteLayer1
	ld de, wKongSpritesCopy
	ld c, b
	call .copy
	ld de, wSpriteLayer1
	pop bc
	push bc
	call .copy
	pop bc
	ld c, b
	ld hl, wKongSpritesCopy
.copy: ; c bytes, a multiple of 4
	REPT 4
	ld a, [hli]
	ld [de], a
	inc e
	ENDR
	ld a, c
	sub 4
	ld c, a
	jr nz, .copy
	ret

.reserves: ; two digits, and what BONUS_FIND, _DEFEAT and _STARS need
	db 2 * 4, (2 + 5) * 4, (2 + 4) * 4

; The banana counter (HUD_DrawBananas) goes below the goal of the bonus room.
.lower_bananas:
	ld hl, wSpriteLayer0
	ldh a, [hSpriteLayerFill]
	ld e, a
.next_sprite:
	ld a, l
	cp e
	ret nc
	inc l
	ld a, [hli] ; x
	cp $0c
	jr nz, .not_it
	ld a, [hl]
	cp $78 ; its banana
	jr z, .found
.not_it:
	inc l
	inc l
	jr .next_sprite

.found:
	dec l
	dec l
	ld d, 3 ; and at most two digits
.lower:
	ld a, [hl]
	add a, 18
	ld [hli], a
	inc l
	inc l
	inc l
	ld a, l
	cp e
	ret nc
	dec d
	ret z
	inc l
	ld a, [hl]
	dec l
	cp $1f ; x of the last digit is $1e
	jr c, .lower
	ret
