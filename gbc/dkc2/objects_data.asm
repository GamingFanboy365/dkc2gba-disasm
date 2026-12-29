; Donkey Kong Country 2: object lists of the levels and the initialiser lists
; they name (LoadLevelObjects, InitObject in bank 0).
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "build/gen/objects/config.inc"

SECTION "DKC2 object data bank number", ROMX[$4000], BANK[$fa]
	db $fa ; rst_farcall restores the bank from here

SECTION "DKC2 object data", ROMX, BANK[$fa]

; A record of an object list: index 1-255, x, y, initialiser list in this bank.
MACRO level_object
	db \1, DKC2_OBJ_STATE
	dw \2, \3, \4
ENDM

; The same with a list of DKC1's in bank $0E.
MACRO level_object_base
	db \1, $b0
	dw \2, \3, \4
ENDM

; What every walking enemy has.
Init_Walker:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_word OBJ_XACCEL, $0020
	obj_word OBJ_YACCEL, $0080
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_end

; init_enemy name, handler, touch routine
MACRO init_enemy
	obj_handler \2
	obj_touch \3
	obj_byte OBJ_HITBOX, OBJGFX_\1_BOX
	obj_byte OBJ_PALETTE, OBJGFX_\1_PAL
	obj_word OBJ_ANIM, OBJGFX_\1_WALK
	obj_byte D2_CLASS, D2CLASS_\1
ENDM

Init_Neek::
	obj_include Init_Walker
	init_enemy NEEK, Dkc2_Walker, Dkc2_TouchSoftEnemy
	obj_end

Init_Klomp::
	obj_include Init_Walker
	init_enemy KLOMP, Dkc2_Klomp, Dkc2_TouchSoftEnemy
	obj_end

Init_Kruncha::
	obj_include Init_Walker
	init_enemy KRUNCHA, Dkc2_Kruncha, Dkc2_TouchKruncha
	obj_end

; D2_A = walking speed (positive), which it needs after lying on its back
Init_ClickClack::
	obj_include Init_Walker
	init_enemy CLICKCLACK, Dkc2_Walker, Dkc2_TouchClickClack
	obj_end

; D2_A = X speed of its jumps, D2_B = Dkc2_KaboingScript*, D2_TIMER = first
; wait
Init_Kaboing::
	obj_include Init_Walker
	init_enemy KABOING, Dkc2_KaboingWait, Dkc2_TouchSoftEnemy
	obj_word OBJ_XACCEL, $0100
	obj_end

Init_Klobber::
	obj_include Init_Walker
	obj_handler Dkc2_KlobberBarrel
	obj_word OBJ_TOUCH_HANDLER, Barrel_Touch
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_KIND, $0c
	obj_byte OBJ_HITBOX, $07
	obj_byte OBJ_PALETTE, OBJGFX_KLOBBER_PAL
	obj_word OBJ_ANIM, OBJGFX_KLOBBER_BARREL
	obj_byte BARREL_TYPE, $01
	obj_byte BARREL_FRAGILE, $01
	obj_byte D2_TIMER, 50
	obj_end

; D2_A = top, D2_B = bottom of its way
Init_Klinger::
	init_enemy KLINGER, Dkc2_KlingerSlide, Dkc2_TouchSoftEnemy
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_word OBJ_TARGET_YVEL, $0155
	obj_word OBJ_YACCEL, $0010
	obj_end

; What flying and swimming enemies have.
Init_Flyer:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_word OBJ_XACCEL, $000b ; GBA: $10
	obj_word OBJ_YACCEL, $000b
	obj_end

Init_Zinger::
	obj_include Init_Flyer
	init_enemy ZINGER, Dkc2_FlyerFacingPlayer, Dkc2_TouchSpikyEnemy
	obj_end

Init_ZingerFlying:: ; from left to right
	obj_include Init_Zinger
	obj_handler Dkc2_Flyer
	obj_end

Init_RedZinger::
	obj_include Init_Zinger
	obj_touch Dkc2_TouchRedZinger
	obj_byte OBJ_PALETTE, OBJGFX_ZINGER_RED_PAL
	obj_end

Init_RedZingerFlying::
	obj_include Init_RedZinger
	obj_handler Dkc2_Flyer
	obj_end

Init_Flitter::
	obj_include Init_Flyer
	init_enemy FLITTER, Dkc2_Flyer, Dkc2_TouchSoftEnemy
	obj_end

Init_Flotsam::
	obj_include Init_Flyer
	init_enemy FLOTSAM, Dkc2_Flyer, Dkc2_TouchSpikyEnemy
	obj_end

; D2_THROW = swimming speed
Init_Lockjaw::
	obj_include Init_Flyer
	init_enemy LOCKJAW, Dkc2_Lockjaw, Dkc2_TouchSpikyEnemy
	obj_end

Init_Shuri::
	obj_include Init_Flyer
	init_enemy SHURI, Dkc2_Shuri, Dkc2_TouchSpikyEnemy
	obj_end

; ---- items

Init_Item:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_COLLISION, $02
	obj_byte OBJ_LAYER, $02
	obj_handler Obj_AnimateAndDespawn
	obj_touch Dkc2_TouchItem
	obj_end

; init_item name of its pictures, number of its counter
MACRO init_item
	obj_include Init_Item
	obj_byte D2_A, \2
	obj_word OBJ_ANIM, OBJGFX_\1_SPIN
	obj_byte OBJ_PALETTE, OBJGFX_\1_PAL
	obj_byte OBJ_HITBOX, OBJGFX_\1_BOX
ENDM

Init_BananaCoin::
	init_item BANANACOIN, ITEM_BANANA_COIN
	obj_end

Init_GoldenFeather::
	init_item FEATHER, ITEM_GOLDEN_FEATHER
	obj_end

; ENTRANCE_FLAG = bit of the level's bonuses
Init_Kremkoin::
	init_item KREMKOIN, ITEM_KREMKOIN
	obj_handler Dkc2_FlaggedItem
	obj_end

Init_DkCoin::
	init_item DKCOIN, ITEM_DK_COIN
	obj_handler Dkc2_FlaggedItem
	obj_end

; TARGET_PRIZES (D2_A) = Dkc2_Prizes_*
Init_LevelTarget::
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_LevelTarget
	obj_touch Dkc2_TouchLevelTarget
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_HITBOX, OBJGFX_TARGET_BOX
	obj_byte OBJ_PALETTE, OBJGFX_TARGET_PAL
	obj_word OBJ_ANIM, OBJGFX_TARGET_PLATE
	obj_word OBJ_FRAME, OBJGFX_TARGET_FRAME
	obj_end

; ---- things to carry

Init_Throwable:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_HITBOX, $07
	obj_handler Dkc2_ThrowableIdle
	obj_touch Dkc2_TouchPickUp
	obj_word OBJ_YACCEL, $001b
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_end

Init_Crate::
	obj_include Init_Throwable
	obj_byte D2_THROW, THROW_CRATE
	obj_word OBJ_ANIM, OBJGFX_CRATE_STAND
	obj_byte OBJ_PALETTE, OBJGFX_CRATE_PAL
	obj_end

; D2_A = hits until it breaks, D2_B = CHEST_* inside
Init_Chest::
	obj_include Init_Throwable
	obj_byte D2_THROW, THROW_CHEST
	obj_word OBJ_ANIM, OBJGFX_CHEST_STAND
	obj_byte OBJ_PALETTE, OBJGFX_CHEST_PAL
	obj_end

Init_Cannonball::
	obj_include Init_Throwable
	obj_byte D2_THROW, THROW_CANNONBALL
	obj_word OBJ_ANIM, OBJGFX_CANNONBALL_STAND
	obj_byte OBJ_PALETTE, OBJGFX_CANNONBALL_PAL
	obj_end

; ---- barrels in the air

; D2_B = room, + 1 = its entry; ENTRANCE_FLAG = the level flag of the bonus
Init_RoomBarrel:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_HITBOX, $45
	obj_handler Obj_AnimateAndDespawn
	obj_touch Dkc2_TouchBonusBarrel
	obj_end

Init_BonusBarrel::
	obj_include Init_RoomBarrel
	obj_word OBJ_ANIM, OBJGFX_BONUSBARREL_STAND
	obj_byte OBJ_PALETTE, OBJGFX_BONUSBARREL_PAL
	obj_end

Init_WarpBarrel::
	obj_include Init_RoomBarrel
	obj_word OBJ_ANIM, OBJGFX_WARPBARREL_STAND
	obj_byte OBJ_PALETTE, OBJGFX_WARPBARREL_PAL
	obj_end

Init_InvincibilityBarrel::
	obj_include Init_RoomBarrel
	obj_word OBJ_ANIM, OBJGFX_INVINCIBLE_STAND
	obj_byte OBJ_PALETTE, OBJGFX_INVINCIBLE_PAL
	obj_touch Dkc2_TouchInvincibility
	obj_end

Init_KongCannon::
	obj_include Init_RoomBarrel
	obj_word OBJ_ANIM, OBJGFX_KONGCANNON_STAND
	obj_byte OBJ_PALETTE, OBJGFX_KONGCANNON_PAL
	obj_byte OBJ_COLLISION, $28
	obj_touch Dkc2_TouchKongCannon
	obj_end

; no picture: the map shows it
Init_Wall::
	obj_byte OBJ_FLAGS, $01
	obj_byte OBJ_COLLISION, $28
	obj_byte OBJ_HITBOX, $12
	obj_byte OBJ_BANK, BANK(Obj_Idle)
	obj_word OBJ_HANDLER, Obj_Idle
	obj_touch Dkc2_TouchWall
	obj_end

; ---- ropes

; RANGE_MINUS, RANGE_PLUS = left and right end in the level (words)
Init_ClimbField::
	obj_byte OBJ_FLAGS, $01
	obj_handler Dkc2_ClimbField
	obj_byte OBJ_KIND, KIND_CLIMB_FIELD
	obj_end

Init_HangRope::
	obj_byte OBJ_FLAGS, $01
	obj_handler Dkc2_HangRope
	obj_byte OBJ_KIND, KIND_HANG_ROPE
	obj_word ROPE_TOP, 15
	obj_word ROPE_BOTTOM, 21
	obj_end

; Hangs in the air to hold on to. DKC1's Rope, too short to climb.
Init_Hook::
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_BANK, BANK(Rope)
	obj_word OBJ_HANDLER, Rope
	obj_byte OBJ_LAYER, $02
	obj_word OBJ_FRAME, OBJGFX_HOOK_FRAME
	obj_byte OBJ_PALETTE, OBJGFX_HOOK_PAL
	obj_word ROPE_TOP, 15
	obj_word ROPE_BOTTOM, 21
	obj_end

; ---- DKC1's objects with fields of their own (their lists are in bank $0E)

; CRATE_ANIMAL = 0 Rambi, 2 Enguarde
Init_AnimalCrate::
	obj_byte OBJ_FLAGS, $13
	obj_byte OBJ_BANK, BANK(AnimalCrate)
	obj_word OBJ_HANDLER, AnimalCrate
	obj_word OBJ_TOUCH_HANDLER, AnimalCrate_Touch
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, OBJGFX_ANIMALCRATE_PAL
	obj_byte OBJ_HITBOX, OBJGFX_ANIMALCRATE_BOX
	obj_byte OBJ_COLLISION, $08
	obj_end

; the CANNON_* fields
Init_BarrelCannon::
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_BANK, BANK(BarrelCannon)
	obj_word OBJ_HANDLER, BarrelCannon
	obj_word OBJ_TOUCH_HANDLER, BarrelCannon_Touch
	obj_byte OBJ_PALETTE, OBJGFX_BARRELCANNON_PAL
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_HITBOX, $45
	obj_word OBJ_XACCEL, $0073
	obj_word OBJ_YACCEL, $0073
	obj_end

; ---- bananas: the word at $34 = the group (objects_bananas.asm)

Init_Bananas::
	obj_byte OBJ_FLAGS, $03
	obj_handler Dkc2_Bananas
	obj_byte OBJ_COLLISION, $00
	obj_end

; The lists of the rooms, DKC2_LevelObjects_RoomNNN
INCLUDE "build/gen/objects/levels.inc"

IF DEF(DKC2_OBJECTS_TEST)
INCLUDE "dkc2/objects_test.inc"
ENDC
