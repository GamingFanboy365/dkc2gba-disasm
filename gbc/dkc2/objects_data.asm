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
	obj_word OBJ_XACCEL, $0030 SCALED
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
	obj_touch Dkc2_TouchKlobberBarrel
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_KIND, $0c
	obj_byte OBJ_HITBOX, HITBOX_DKC2_KLOBBER_HIDDEN
	obj_byte OBJ_PALETTE, OBJGFX_KLOBBER_PAL
	obj_word OBJ_ANIM, OBJGFX_KLOBBER_BARREL
	obj_byte BARREL_TYPE, $01
	obj_byte BARREL_FRAGILE, $01
	obj_byte D2_TIMER, 50
	obj_end

Init_KlobberYellow::
	obj_include Init_Klobber
	obj_byte OBJ_PALETTE, PAL_DKC2_YELLOW
	obj_byte KLOBBER_STEALS, 1
	obj_end

; D2_A = top, D2_B = bottom of its way
Init_Klinger::
	init_enemy KLINGER, Dkc2_KlingerSlide, Dkc2_TouchSoftEnemy
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_word OBJ_TARGET_YVEL, $0200 SCALED
	obj_word OBJ_YACCEL, $0018 SCALED
	obj_end

; What flying and swimming enemies have.
Init_Flyer:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_word OBJ_XACCEL, $0010 SCALED
	obj_word OBJ_YACCEL, $0010 SCALED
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
	obj_include Init_Flyer
	init_enemy ZINGERRED, Dkc2_FlyerFacingPlayer, Dkc2_TouchRedZinger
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

; ---- World 2 (dkc2/objects_world2.asm)

Init_Klampon::
	obj_include Init_Walker
	init_enemy KLAMPON, Dkc2_Walker, Dkc2_TouchKlampon
	obj_end

; KROOK_RANGE (D2_A), KROOK_WALKS (+ 1), KROOK_AIM (D2_B)
Init_Krook::
	obj_include Init_Walker
	init_enemy KROOK, Dkc2_Krook, Dkc2_TouchSoftEnemy
	obj_end

Init_KrookStanding::
	obj_include Init_Krook
	obj_word OBJ_ANIM, OBJGFX_KROOK_STAND
	obj_end

; D2_B = Dkc2_Kannon_*, KANNON_SHOTS (D2_A), D2_TIMER = first wait
Init_Kannon::
	obj_include Init_Walker
	init_enemy KANNON, Dkc2_Kannon, Dkc2_TouchSoftEnemy
	obj_end

; D2_A = frames it hovers
Init_MiniNecky::
	obj_include Init_Flyer
	init_enemy MININECKY, Dkc2_MiniNecky, Dkc2_TouchSoftEnemy
	obj_end

Init_Puftup::
	obj_include Init_Flyer
	init_enemy PUFTUP, Dkc2_Puftup, Dkc2_TouchPuftup
	obj_end

Init_PuftupPatrol::
	obj_include Init_Puftup
	obj_handler Dkc2_PuftupPatrol
	obj_end

Init_PuftupRise::
	obj_include Init_Puftup
	obj_handler Dkc2_PuftupRise
	obj_word OBJ_ANIM, OBJGFX_PUFTUP_INFLATE
	obj_byte D2_TIMER, 200
	obj_end

; D2_A = angle, D2_B = speed
Init_ZingerCircle::
	obj_include Init_Zinger
	obj_handler Dkc2_ZingerCircle
	obj_end

; D2_A = frames the water stays cool, D2_B = side he throws to
Init_Clapper::
	obj_include Init_Walker
	obj_handler Dkc2_Clapper
	obj_touch Dkc2_TouchClapper
	obj_byte OBJ_HITBOX, HITBOX_DKC2_CLAPPER
	obj_byte OBJ_PALETTE, PAL_DKC2_GREY
	obj_word OBJ_ANIM, OBJGFX_CLAPPER_WAIT
	obj_end

Init_Platform:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_LAYER, $02
	obj_end

; D2_A = speed it throws with, 0: none; D2_B = 1: sinks now and then
Init_Krockhead::
	obj_include Init_Platform
	obj_handler Dkc2_Krockhead
	obj_byte OBJ_PALETTE, PAL_DKC2_GREEN
	obj_word OBJ_ANIM, OBJGFX_KROCKHEAD_WAIT
	obj_end

Init_KrockheadSnapper::
	obj_include Init_Krockhead
	obj_byte OBJ_PALETTE, PAL_DKC2_ORANGE
	obj_end

Init_Balloon::
	obj_include Init_Platform
	obj_handler Dkc2_Balloon
	obj_byte OBJ_LAYER, $00 ; before the steam, and what stars there are too many of are left out first
	obj_byte OBJ_PALETTE, PAL_DKC2_BLUE
	obj_word OBJ_ANIM, OBJGFX_BALLOON_ANIM
	obj_byte OBJ_XACCEL, 7
	obj_byte OBJ_YACCEL, 6
	obj_end

Init_Steam::
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_KIND, KIND_STEAM
	obj_handler Dkc2_Steam
	obj_byte OBJ_PALETTE, PAL_DKC2_GREY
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
	obj_word OBJ_ANIM, OBJGFX_\1_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_\1_PAL
	obj_byte OBJ_HITBOX, OBJGFX_\1_BOX
ENDM

Init_BananaCoin::
	init_item BANANACOIN, ITEM_BANANA_COIN
	obj_end

Init_GoldenFeather::
	init_item FEATHER, ITEM_GOLDEN_FEATHER
	obj_handler Dkc2_FlaggedItem
	obj_byte ENTRANCE_FLAG, 13 ; as objects_convert.py's FLAG_FEATHER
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

; Animals in crates, and those that wait without one. D2_B = PLAYER_ANIMAL;
; Rambi's and Enguarde's crates are the first game's.
MACRO init_animal ; animal, script, palette, hitbox, 1 = in a crate
	obj_byte OBJ_FLAGS, $13
	obj_handler Dkc2_AnimalWaits
	obj_touch Dkc2_TouchAnimal
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, \4
	obj_byte OBJ_PALETTE, \3
	obj_word OBJ_ANIM, \2
	obj_byte D2_B, \1
	obj_byte ANIMAL_OPEN, \5
	obj_end
ENDM

Init_CrateSquitter::
	init_animal ANIMAL_SQUITTER, OBJGFX_CRATE_SQUITTER, OBJGFX_ANIMALCRATE_PAL, OBJGFX_ANIMALCRATE_BOX, 1
Init_CrateRattly::
	init_animal ANIMAL_RATTLY, OBJGFX_CRATE_RATTLY, OBJGFX_ANIMALCRATE_PAL, OBJGFX_ANIMALCRATE_BOX, 1
Init_CrateSquawks::
	init_animal ANIMAL_SQUAWKS, OBJGFX_CRATE_SQUAWKS, OBJGFX_ANIMALCRATE_PAL, OBJGFX_ANIMALCRATE_BOX, 1
Init_Squitter::
	init_animal ANIMAL_SQUITTER, OBJGFX_SQUITTER_STAND, OBJGFX_SQUITTER_PAL, HITBOX_DKC2_SQUITTER, 0
Init_Rattly::
	init_animal ANIMAL_RATTLY, OBJGFX_RATTLY_IDLE, OBJGFX_RATTLY_PAL, HITBOX_DKC2_RATTLY, 0
Init_Enguarde::
	init_animal $28, Anim_PlayerEnguarde_1, $12, $30, 0

; no-animal signs. D2_B = the prize, CHEST_*
MACRO init_sign ; animal, script
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_NoAnimalSign
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, OBJGFX_SIGN_PAL
	obj_word OBJ_ANIM, Anim_Dkc2_NoAnimalSign_\2
	obj_byte D2_A, \1
	obj_word SIGN_REACH, $7fff
	obj_end
ENDM

Init_SignRambi::
	init_sign $08, Rambi
Init_SignRattly::
	init_sign ANIMAL_RATTLY, Rattly
Init_SignEnguarde::
	init_sign $28, Enguarde
Init_SignSquawks::
	init_sign ANIMAL_SQUAWKS, Squawks
Init_SignSquitter::
	init_sign ANIMAL_SQUITTER, Squitter

; Krow, from the start of the level on (dkc2/objects_krow.asm)
Init_Krow::
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_Krow
	obj_touch Dkc2_TouchKrow
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, OBJGFX_KROW_BOX
	obj_byte OBJ_PALETTE, OBJGFX_KROW_PAL
	obj_word OBJ_ANIM, OBJGFX_KROW_FLY
	obj_end

; Kleever, from the start of the level on (dkc2/objects_kleever.asm)
Init_Kleever::
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_Kleever
	obj_touch Dkc2_TouchKleever
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, OBJGFX_KLEEVER_BOXES + 5
	obj_byte OBJ_PALETTE, OBJGFX_KLEEVER_PAL
	obj_word OBJ_FRAME, OBJGFX_KLEEVER_FRAME
	obj_byte $3a, $ff ; KL_LAYOUT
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
	obj_word OBJ_ANIM, OBJGFX_TARGET_ANIM
	obj_end

; ---- things to carry

Init_Throwable:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_HITBOX, HITBOX_DKC2_CRATE
	obj_handler Dkc2_ThrowableIdle
	obj_touch Dkc2_TouchPickUp
	obj_word OBJ_YACCEL, $0028 SCALED
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_end

Init_Crate::
	obj_include Init_Throwable
	obj_byte D2_THROW, THROW_CRATE
	obj_word OBJ_ANIM, OBJGFX_CRATE_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_CRATE_PAL
	obj_end

; D2_A = hits until it breaks, D2_B = CHEST_* inside
Init_Chest::
	obj_include Init_Throwable
	obj_byte D2_THROW, THROW_CHEST
	obj_word OBJ_ANIM, OBJGFX_CHEST_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_CHEST_PAL
	obj_end

Init_Cannonball::
	obj_include Init_Throwable
	obj_byte D2_THROW, THROW_CANNONBALL
	obj_word OBJ_ANIM, OBJGFX_CANNONBALL_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_CANNONBALL_PAL
	obj_end

; ---- barrels in the air

; D2_B = room, + 1 = its entry; ENTRANCE_FLAG = the level flag of the bonus
Init_RoomBarrel:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_HITBOX, HITBOX_DKC2_CANNON
	obj_handler Obj_AnimateAndDespawn
	obj_touch Dkc2_TouchBonusBarrel
	obj_end

Init_BonusBarrel::
	obj_include Init_RoomBarrel
	obj_word OBJ_ANIM, OBJGFX_BONUSBARREL_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_BONUSBARREL_PAL
	obj_end

Init_WarpBarrel::
	obj_include Init_RoomBarrel
	obj_word OBJ_ANIM, OBJGFX_WARPBARREL_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_WARPBARREL_PAL
	obj_end

Init_InvincibilityBarrel::
	obj_include Init_RoomBarrel
	obj_word OBJ_ANIM, OBJGFX_INVINCIBLE_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_INVINCIBLE_PAL
	obj_touch Dkc2_TouchInvincibility
	obj_end

Init_KongCannon::
	obj_include Init_RoomBarrel
	obj_word OBJ_ANIM, OBJGFX_KONGCANNON_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_KONGCANNON_PAL
	obj_byte OBJ_COLLISION, $28
	obj_touch Dkc2_TouchKongCannon
	obj_end

; No picture: the map shows them. The box, 16 x 32, ends at the object's place.
Init_OpenWay::
	obj_include Init_Wall
	obj_touch Dkc2_TouchOpenWay
	obj_end

Init_Wall::
	obj_byte OBJ_FLAGS, $01
	obj_byte OBJ_COLLISION, $28
	obj_byte OBJ_HITBOX, $10
	obj_byte OBJ_BANK, BANK(Obj_Idle)
	obj_word OBJ_HANDLER, Obj_Idle
	obj_touch Dkc2_TouchWall
	obj_end

; ---- ropes

; Hangs in the air to hold on to. DKC1's Rope, too short to climb.
Init_Hook::
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_BANK, BANK(Rope)
	obj_word OBJ_HANDLER, Rope
	obj_byte OBJ_LAYER, $02
	obj_word OBJ_FRAME, OBJGFX_HOOK_FRAME
	obj_byte OBJ_PALETTE, OBJGFX_HOOK_PAL
	obj_word ROPE_TOP, 27 SCALED - 3 ; the feet are 27 pixels lower
	obj_word ROPE_BOTTOM, 27 SCALED + 3
	obj_end

; ---- DKC1's barrel cannon

; the CANNON_* fields
Init_BarrelCannon::
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_BANK, BANK(BarrelCannon)
	obj_word OBJ_HANDLER, BarrelCannon
	obj_word OBJ_TOUCH_HANDLER, BarrelCannon_Touch
	obj_byte OBJ_PALETTE, OBJGFX_CANNON_PAL
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_HITBOX, OBJGFX_CANNON_BOX
	obj_word OBJ_XACCEL, $0073
	obj_word OBJ_YACCEL, $0073
	obj_end

; its picture stays: CANNON_OPTIONS bit 4
Init_ArrowBarrel::
	obj_include Init_BarrelCannon
	obj_byte OBJ_HITBOX, HITBOX_DKC2_ARROW
	obj_end

; for one Kong: KONGBARREL_DIXIE
Init_DiddyBarrel::
	obj_include Init_ArrowBarrel
	obj_touch Dkc2_TouchKongBarrel
	obj_end

Init_DixieBarrel::
	obj_include Init_DiddyBarrel
	obj_byte KONGBARREL_DIXIE, 1
	obj_end

; ---- bananas: the word at $34 = the group (objects_bananas.asm)

Init_Bananas::
	obj_byte OBJ_FLAGS, $03
	obj_handler Dkc2_Bananas
	obj_byte OBJ_COLLISION, $00
	obj_end

; What the lists of the rooms point to. The lists themselves: dkc2/levels_data.asm
INCLUDE "build/gen/objects/levels.inc"

IF DEF(DKC2_OBJECTS_TEST)
INCLUDE "dkc2/objects_test.inc"
ENDC
