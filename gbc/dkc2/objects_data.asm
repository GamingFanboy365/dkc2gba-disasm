; Donkey Kong Country 2: object lists of the levels and the initialiser lists
; they name (LoadLevelObjects, InitObject in bank 0).
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/objects_cart.inc"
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

Init_KlobberBlack::
	obj_include Init_Klobber
	obj_byte OBJ_PALETTE, PAL_DKC2_GREY
	obj_byte KLOBBER_STEALS, 2
	obj_end

Init_Kaboom::
	obj_include Init_Klobber
	obj_byte OBJ_PALETTE, OBJGFX_KABOOM_PAL
	obj_word OBJ_ANIM, OBJGFX_KABOOM_BARREL
	obj_byte BARREL_TYPE, $03
	obj_byte KLOBBER_STEALS, KLOBBER_IS_KABOOM
	obj_end

; small animals of World 5 that nothing happens to
Init_Bird::
	obj_include Init_Flyer
	obj_handler Dkc2_Flyer
	obj_byte OBJ_COLLISION, $00
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, PAL_DKC2_BIRD
	obj_word OBJ_ANIM, OBJGFX_BIRD_ANIM
	obj_end

Init_Spider::
	obj_include Init_Walker
	obj_handler Dkc2_Walker
	obj_byte OBJ_COLLISION, $00
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, PAL_DKC2_BROWN
	obj_word OBJ_ANIM, OBJGFX_SPIDER_ANIM
	obj_end

Init_Butterfly::
	obj_byte OBJ_FLAGS, $11
	obj_handler W5_Butterfly
	obj_byte OBJ_COLLISION, $00
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, PAL_DKC2_VIOLET
	obj_word OBJ_ANIM, OBJGFX_BUTTERFLY_ANIM
	obj_end

; GHOST_TIMER = frames until it comes the first time, GHOST_HIDES, GHOST_HOLDS_FOR
Init_GhostRope::
	obj_byte OBJ_FLAGS, $01
	obj_handler W5_GhostRope
	obj_byte OBJ_COLLISION, $00
	obj_byte OBJ_KIND, KIND_GHOSTROPE
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, PAL_DKC2_STEEL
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
	init_enemy FLOTSAM, Dkc2_FlyerInWater, Dkc2_TouchSpikyEnemy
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

; D2_B = 1: large to the right, 0: to the left
Init_PuftupSwims::
	obj_include Init_Puftup
	obj_handler Dkc2_PuftupSwims
	obj_end

Init_PuftupRise::
	obj_include Init_Puftup
	obj_handler Dkc2_PuftupRise
	obj_word OBJ_ANIM, OBJGFX_PUFTUP_INFLATE
	obj_byte D2_TIMER, 200
	obj_end

; D2_A = angle, OBJ_XVEL and OBJ_TARGET_XVEL = speed, CIRCLE_RADIUS ($3a), and
; for a part of a circle ARC_MIN ($2e) and ARC_MAX ($30) (objects_world3.asm)
Init_ZingerCircle::
	obj_include Init_Zinger
	obj_handler W3_Circle
	obj_end

Init_RedZingerCircle::
	obj_include Init_RedZinger
	obj_handler W3_Circle
	obj_end

Init_ZingerArc::
	obj_include Init_Zinger
	obj_handler W3_Arc
	obj_end

Init_RedZingerArc::
	obj_include Init_RedZinger
	obj_handler W3_Arc
	obj_end

Init_FlitterCircle::
	obj_include Init_Flitter
	obj_handler W3_Circle
	obj_byte $3b, 1 ; CIRCLE_TURNS
	obj_end

; up and down, looks at the player
Init_FlitterUpDown::
	obj_include Init_Flitter
	obj_handler Dkc2_FlyerFacingPlayer
	obj_end

; ---- World 3 (dkc2/objects_world3.asm)

; D2_A = walking speed
Init_Kutlass::
	obj_include Init_Walker
	init_enemy KUTLASS, W3_Kutlass, Dkc2_TouchSpikyEnemy
	obj_end

Init_Spiny::
	obj_include Init_Walker
	init_enemy SPINY, Dkc2_Walker, Dkc2_TouchSpiny
	obj_end

; D2_A = frames until it walks
Init_SpinyWaits::
	obj_include Init_Spiny
	obj_handler W4_SpinyWaits
	obj_end

Init_CatO9Tails::
	obj_include Init_Walker
	init_enemy CAT, W4_Cat, W4_TouchCat
	obj_word OBJ_XACCEL, $0020
	obj_word OBJ_YACCEL, $0020
	obj_end

; D2_A = W3_KloakPath*
Init_Kloak::
	obj_include Init_Flyer
	init_enemy KLOAK, W3_Kloak, W3_TouchKloak
	obj_byte OBJ_FLAGS, $01
	obj_byte OBJ_COLLISION, $00
	obj_word OBJ_XACCEL, $0008
	obj_word OBJ_YACCEL, $0008
	obj_end

; The chests it throws
Init_KloakChestCannonball::
	obj_include Init_Chest
	obj_byte D2_A, 1
	obj_byte D2_B, CHEST_CANNONBALL
	obj_end

Init_KloakChestBalloon::
	obj_include Init_Chest
	obj_byte D2_A, 1
	obj_byte D2_B, CHEST_GREEN_BALLOON
	obj_end

; D2_A = 1: its spines fly diagonally
Init_PuftupBurst::
	obj_include Init_Puftup
	obj_handler W3_PuftupWait
	obj_end

Init_ShuriWait::
	obj_include Init_Shuri
	obj_handler W3_ShuriWait
	obj_word OBJ_ANIM, OBJGFX_SHURI_WAIT
	obj_byte OBJ_PALETTE, OBJGFX_SHURIRED_PAL
	obj_end

Init_Glimmer::
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_LAYER, $02
	obj_handler W3_Glimmer
	obj_word OBJ_XACCEL, $0040
	obj_word OBJ_YACCEL, $0040
	obj_word OBJ_ANIM, OBJGFX_GLIMMER_FOLLOW
	obj_byte OBJ_PALETTE, OBJGFX_GLIMMER_PAL
	obj_end

Init_Frog::
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_LAYER, $02
	obj_word OBJ_XACCEL, $0100
	obj_word OBJ_YACCEL, $0080
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_handler Dkc2_Walker
	obj_byte OBJ_PALETTE, OBJGFX_FROG_PAL
	obj_word OBJ_ANIM, OBJGFX_FROG_WALK
	obj_byte D2_CLASS, D2CLASS_FROG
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
	obj_byte OBJ_PALETTE, PAL_DKC2_KROCKHEAD
	obj_end

; D2_A = its group, D2_B = frames it stays / 2
Init_KrockheadCalled::
	obj_include Init_Krockhead
	obj_byte OBJ_FLAGS, $01
	obj_handler W3_KrockheadHidden
	obj_end

; D2_A = its group, D2_B = frames its lamp is lit / 2
Init_KrockheadBarrel::
	obj_byte OBJ_FLAGS, $11
	obj_handler W3_KrockheadBarrel
	obj_touch W3_TouchKrockheadBarrel
	obj_byte OBJ_COLLISION, $02
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_HITBOX, HITBOX_DKC2_CRATE
	obj_word OBJ_ANIM, OBJGFX_KROCKBARREL_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_KROCKBARREL_PAL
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
	obj_byte OBJ_PALETTE, PAL_DKC2_STEAM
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
Init_Squawks::
	init_animal ANIMAL_SQUAWKS, OBJGFX_SQUAWKS_ANIM, OBJGFX_SQUAWKS_PAL, HITBOX_DKC2_SQUAWKS, 0
; the violet one, who only sinks (class 26)
Init_SquawksPurple::
	init_animal ANIMAL_SQUAWKS, OBJGFX_SQUAWKS_ANIM, OBJGFX_SQUAWKSPURPLE_PAL, HITBOX_DKC2_SQUAWKS, ANIMAL_PURPLE
; where he is tired (class 75)
Init_SquawksTires::
	obj_byte OBJ_FLAGS, $01
	obj_handler W5_SquawksTires
	obj_end
; barrels in which a Kong becomes the animal
Init_RattlyBarrel::
	init_animal ANIMAL_RATTLY, OBJGFX_RATTLYBARREL_ANIM, OBJGFX_RATTLYBARREL_PAL, HITBOX_DKC2_CANNON, 2
Init_RambiBarrel::
	init_animal $08, OBJGFX_RAMBIBARREL_ANIM, OBJGFX_RAMBIBARREL_PAL, HITBOX_DKC2_CANNON, 2
Init_EnguardeBarrel::
	init_animal $28, OBJGFX_ENGUARDEBARREL_ANIM, OBJGFX_ENGUARDEBARREL_PAL, HITBOX_DKC2_CANNON, 2
Init_SquawksBarrel::
	init_animal ANIMAL_SQUAWKS, OBJGFX_SQUAWKSBARREL_ANIM, OBJGFX_SQUAWKSBARREL_PAL, HITBOX_DKC2_CANNON, 2
Init_SquitterBarrel::
	init_animal ANIMAL_SQUITTER, OBJGFX_SQUITTERBARREL_ANIM, OBJGFX_SQUITTERBARREL_PAL, HITBOX_DKC2_SQUITTERBARREL, 2
Init_Enguarde::
	init_animal $28, Anim_PlayerEnguarde_1, $12, $30, 0

; as ObjInit_ReturnExit, for an animal only
Init_AnimalExit::
	obj_word OBJ_TOUCH_HANDLER, ReturnExit_Touch
	obj_handler W5_AnimalExit
	obj_byte OBJ_FLAGS, $01
	obj_byte OBJ_HITBOX, $0e
	obj_byte RETURN_BUTTONS, $10
	obj_end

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

; Kerozene, from the start of the level on (dkc2/objects_kerozene.asm). He is not
; made of sprites.
Init_Kerozene::
	obj_byte OBJ_FLAGS, $01
	obj_handler Dkc2_Kerozene
	obj_touch Dkc2_TouchKerozene
	obj_byte OBJ_HITBOX, HITBOX_DKC2_KEROZENE
	obj_end

; Kudgel, from the start of the level on (dkc2/objects_kudgel.asm)
Init_Kudgel::
	obj_byte OBJ_FLAGS, $11
	obj_handler W3_Kudgel
	obj_touch W3_TouchKudgel
	obj_byte OBJ_COLLISION, OBJGFX_KUDGEL_MASK
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, OBJGFX_KUDGEL_BOX
	obj_byte OBJ_PALETTE, OBJGFX_KUDGEL_PAL
	obj_word OBJ_ANIM, OBJGFX_KUDGEL_FALLS
	obj_end

; K. Rool, from the start of the level on (dkc2/objects_krool.asm)
Init_KRool::
	obj_byte OBJ_FLAGS, $01
	obj_handler KRool_Start
	obj_touch KRool_Touch
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, HITBOX_DKC2_KROOL
	obj_byte OBJ_PALETTE, PAL_DKC2_KROOL
	obj_word OBJ_ANIM, Anim_Dkc2_KRool_Wait
	obj_end

; King Zing, from the start of the level on (dkc2/objects_kingzing.asm)
Init_KingZing::
	obj_byte OBJ_FLAGS, $11
	obj_handler W4_KingZing
	obj_touch W4_TouchKingZing
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, HITBOX_DKC2_KINGZING
	obj_byte OBJ_PALETTE, OBJGFX_ZINGER_PAL
	obj_word OBJ_ANIM, OBJGFX_KINGZING_FLY
	obj_end

; in the walls of the hives (dkc2/objects_world4.asm)
Init_HoneyFace::
	obj_byte OBJ_FLAGS, $11
	obj_handler W4_HoneyFace
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, OBJGFX_HONEYFACE_PAL
	obj_word OBJ_ANIM, OBJGFX_HONEYFACE_HIDDEN
	obj_end

Init_HoneyLarva::
	obj_byte OBJ_FLAGS, $11
	obj_handler W4_HoneyLarva
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, OBJGFX_HONEYLARVA_PAL
	obj_word OBJ_ANIM, OBJGFX_HONEYLARVA
	obj_end

Init_KingZingChase::
	obj_byte OBJ_FLAGS, $11
	obj_handler W4_KingZingWaits
	obj_touch W4_TouchKingZingChase
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, HITBOX_DKC2_KINGZING
	obj_byte OBJ_PALETTE, OBJGFX_ZINGER_PAL
	obj_word OBJ_ANIM, OBJGFX_KINGZING_FLY
	obj_end

; Kreepy Krow and the hooks he makes come (dkc2/objects_kreepy.asm)
Init_KreepyKrow::
	obj_byte OBJ_FLAGS, $31 ; flickers at first
	obj_handler W5_Kreepy
	obj_touch W5_TouchKreepy
	obj_byte OBJ_COLLISION, 0
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, OBJGFX_KROW_BOX
	obj_byte OBJ_PALETTE, OBJGFX_KREEPY_PAL
	obj_word OBJ_ANIM, OBJGFX_KREEPY_FLY
	obj_end

Init_KreepyHook::
	obj_include Init_Hook
	obj_byte OBJ_FLAGS, $01 ; not seen
	obj_handler W5_KreepyHook
	obj_byte OBJ_KIND, KIND_BOSSHOOK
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
	obj_byte D2_B, 1 ; flies as on the GBA: Dkc2_AfterThrow
	obj_word OBJ_ANIM, OBJGFX_CANNONBALL_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_CANNONBALL_PAL
	obj_end

; ---- barrels in the air

; D2_B = room, + 1 = its entry; ENTRANCE_FLAG = the level flag of the bonus
Init_RoomBarrel:
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_HITBOX, HITBOX_DKC2_ROOMBARREL ; from below a jumping Kong gets in at 34 pixels, as on the GBA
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
	obj_byte OBJ_HITBOX, HITBOX_DKC2_CANNON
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

; in the air, above a barrel that shoots there
Init_WayAbove::
	obj_include Init_Wall
	obj_touch Dkc2_TouchWayAbove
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

; Hangs in the air to hold on to. As DKC1's Rope, too short to climb, but reached from further below.
Init_Hook::
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_Hook
	obj_byte OBJ_KIND, KIND_HOOK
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

; turns with LEFT and RIGHT: CANNON_LIMIT, CANNON_SECONDS
Init_TurnBarrel::
	obj_include Init_BarrelCannon
	obj_touch W3_TouchTurnBarrel
	obj_end

; turns to and fro: CANNON_ARC ($23), CANNON_SPIN ($24), CANNON_REST ($25)
Init_SpinBarrel::
	obj_include Init_BarrelCannon
	obj_touch W3_TouchSpinBarrel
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

; ---- World 6 (dkc2/objects_world6.asm)

; What the castle is decorated with
Init_Torch::
	obj_byte OBJ_FLAGS, $11
	obj_handler W6_Draw
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, OBJGFX_TORCH_PAL
	obj_word OBJ_ANIM, OBJGFX_TORCH_BURN
	obj_end

Init_Moth::
	obj_byte OBJ_FLAGS, $11
	obj_handler W6_Moth
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, OBJGFX_MOTH_PAL
	obj_word OBJ_ANIM, OBJGFX_MOTH_FLY
	obj_end

; D2_A = the path
Init_ShuriPath::
	obj_include Init_Shuri
	obj_handler W6_FollowPath
	obj_end

; ---- World 7 and the Lost World (dkc2/objects_world7.asm)

Init_RollingTire::
	obj_byte OBJ_FLAGS, $11
	obj_handler W7_Tire
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_PALETTE, PAL_DKC2_GUN
	obj_word OBJ_ANIM, Anim_Dkc2_RollingTire_Turn0
	obj_word OBJ_YACCEL, 64
	obj_word OBJ_TARGET_YVEL, $0600
	obj_word OBJ_XACCEL, 16
	obj_byte TIRE_STAYS, 1
	obj_end

Init_FallingTire::
	obj_include Init_RollingTire
	obj_handler W7_TireFalls
	obj_byte TIRE_STAYS, 0
	obj_end

; D2_A: first Y; D2_B: frames from one to the next, their speed / 16 to the left
Init_TireSpawner::
	obj_byte OBJ_FLAGS, $01
	obj_handler W7_TireSpawner
	obj_end

Init_SteerBarrel::
	obj_include Init_BarrelCannon
	obj_touch W7_TouchSteerBarrel
	obj_end

Init_Screech::
	obj_byte OBJ_FLAGS, $11
	obj_handler W7_Screech
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_PALETTE, PAL_DKC2_COAT
	obj_byte OBJ_OAM_ATTR, $20
	obj_word OBJ_ANIM, Anim_Dkc2_Screech_Fly
	obj_end

Init_RaceLights::
	obj_byte OBJ_FLAGS, $11
	obj_handler W7_RaceLights
	obj_byte OBJ_LAYER, $00
	obj_byte OBJ_PALETTE, PAL_DKC2_KROOL
	obj_word OBJ_ANIM, Anim_Dkc2_RaceLights_Dark
	obj_byte D2_A, -14 & $ff ; LIGHT_TOP
	obj_end

Init_RaceFlag::
	obj_byte OBJ_FLAGS, $11
	obj_handler W7_RaceFlag
	obj_byte OBJ_LAYER, $00
	obj_byte OBJ_PALETTE, PAL_DKC2_GUN
	obj_word OBJ_ANIM, Anim_Dkc2_RaceFlag_First
	obj_byte D2_TIMER, 128
	obj_end

Init_RaceBalloon::
	obj_byte OBJ_FLAGS, $11
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_COLLISION, $02
	obj_byte OBJ_HITBOX, $01
	obj_word OBJ_TOUCH_HANDLER, ExtraLifeBalloon_Touch
	obj_handler W7_RaceBalloon
	obj_byte BALLOON_LIVES, $01
	obj_word OBJ_ANIM, OBJGFX_BALLOONRED_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_BALLOONRED_PAL
	obj_end

; ---- skull carts (objects_cart.asm). The numbers of each class: SkullCart_Init174 and so on

Init_SkullCart:
	obj_byte OBJ_FLAGS, $11
	obj_handler Cart_Wait
	obj_touch Cart_Touch
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_HITBOX, HITBOX_DKC2_SKULLCART
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, PAL_DKC2_BONE
	obj_word OBJ_ANIM, Anim_Dkc2_SkullCart_Stand ; after a hit: DKC1's Player_LetGoWhenHurt
	obj_byte OBJ_ANIM_TIMER, $ff
	obj_word OBJ_YACCEL, CART2_GRAVITY
	obj_word OBJ_TARGET_YVEL, CART2_FALL
	obj_word CART2_LAST, $7fff
	obj_end

; init_cart max, lowest, first speed, CART2_HOW
MACRO init_cart
	obj_include Init_SkullCart
	obj_word CART2_MAX, \1
	obj_word CART2_CRUISE, \2
	obj_word CART2_SPEED, \3
	obj_byte CART2_HOW, \4
	obj_end
ENDM

Init_SkullCart174:: ; Target Terror: the Kong jumps out
	init_cart $0350, $0260, $0260, 0
Init_SkullCart175:: ; Rickety Race
	init_cart $0480, $0300, $0300, 1 << CART2_JUMPS_BIT | 1 << CART2_STEER_BIT
Init_SkullCart176:: ; bonus rooms
	init_cart $0350, $0260, $0260, 1 << CART2_JUMPS_BIT
; World 5
Init_SkullCart193::
	init_cart $0400, $0300, $0400, 1 << CART2_JUMPS_BIT
Init_SkullCart194::
	init_cart $0300, $0100, $0300, 1 << CART2_JUMPS_BIT
Init_SkullCart195:: ; backwards at first, faster by $0a a frame
	init_cart $0400, -$0400, -$0400, 1 << CART2_PUSHED_BIT
Init_SkullCart196::
	init_cart $0500, $0400, $0500, 1 << CART2_JUMPS_BIT

; ---- Haunted Hall (objects_haunted.asm)

Init_Kackle:: ; KACKLE_TIME, $35
	obj_byte OBJ_FLAGS, $01 ; Kackle_Draw draws him
	obj_handler W5_Kackle
	obj_byte OBJ_COLLISION, $00
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, PAL_DKC2_BONE
	obj_word OBJ_ANIM, OBJGFX_KACKLE_FLOAT
	obj_end

Init_Gate:
	obj_byte OBJ_FLAGS, $11
	obj_handler W5_Gate
	obj_byte OBJ_COLLISION, $00
	obj_end

Init_GateFront::
	obj_include Init_Gate
	obj_byte OBJ_LAYER, $00
	obj_word OBJ_ANIM, Anim_Dkc2_Gate_FrontStay
	obj_end

Init_GateBack::
	obj_include Init_Gate
	obj_byte OBJ_LAYER, $02
	obj_word OBJ_ANIM, Anim_Dkc2_Gate_BackStay
	obj_byte $33, 1 ; GATE_BACK
	obj_end

; D2_A = seconds
Init_ClockBarrel:
	obj_include Init_RoomBarrel
	obj_byte OBJ_HITBOX, HITBOX_DKC2_CANNON
	obj_touch W5_TouchClockBarrel
	obj_end

Init_ClockPlus::
	obj_include Init_ClockBarrel
	obj_word OBJ_ANIM, Anim_Dkc2_PlusCrate_Stand
	obj_byte OBJ_PALETTE, PAL_DKC2_GREEN
	obj_end

Init_ClockMinus::
	obj_include Init_ClockBarrel
	obj_word OBJ_ANIM, Anim_Dkc2_MinusCrate_Stand
	obj_byte OBJ_PALETTE, PAL_DKC2_BRIGHT
	obj_end

; a Klank in his cart; CART2_MAX, _CRUISE and _SPEED = his speed
Init_KlankCart::
	obj_include Init_SkullCart
	obj_handler Cart_Klank
	obj_touch Cart_TouchKlank
	obj_byte OBJ_HITBOX, HITBOX_DKC2_KLANKCART
	obj_word CART2_RIDER, 0
	obj_end

; ---- on the rails (objects_rails.asm)

Init_SkullCartStarts:: ; the first one of the race: rolls to the left until it hits the plus
	init_cart $0480, -$0300, 0, 1 << CART2_JUMPS_BIT | 1 << CART2_STEER_BIT | 1 << CART2_START_BIT
Init_Rival:: ; RIVAL_NUMBER, RIVAL_END
	obj_include Init_KlankCart
	obj_handler Rail_Rival
	obj_touch Rail_TouchRival
	obj_end
Init_Thrower:: ; THROW_AT
	obj_include Init_KlankCart
	obj_handler Rail_Thrower
	obj_end
Init_StartLight::
	obj_byte OBJ_FLAGS, $01
	obj_handler Rail_StartLight
	obj_byte OBJ_LAYER, $00
	obj_byte OBJ_PALETTE, PAL_DKC2_GREY
	obj_word OBJ_FRAME, Frame_Dkc2_StartLight_Off_1
	obj_end

; what stands still: picture, palette, box, collision
MACRO init_rail
	obj_byte OBJ_FLAGS, $11
	obj_handler Obj_AnimateAndDespawn
	obj_byte OBJ_LAYER, $01
	obj_word OBJ_ANIM, Anim_Dkc2_\1
	obj_byte OBJ_PALETTE, \2
	obj_byte OBJ_HITBOX, \3
	obj_byte OBJ_COLLISION, \4
ENDM

Init_PlusBarrel::
	init_rail PlusCrate_Stand, PAL_DKC2_GREEN, HITBOX_DKC2_CRATE, $08
	obj_touch Rail_TouchSign
	obj_word D2_A, $0300
	obj_end
Init_TickBarrel:: ; D2_B = group
	init_rail TickBarrel_Stand, PAL_DKC2_GREEN, HITBOX_DKC2_CRATE, $08
	obj_handler Rail_Tick
	obj_touch Rail_TouchTick
	obj_byte D2_A, 1
	obj_end
Init_CrossBarrel::
	init_rail CrossBarrel_Stand, PAL_DKC2_BROWN, HITBOX_DKC2_CRATE, $08
	obj_handler Rail_Tick
	obj_touch Rail_TouchTick
	obj_end
Init_CartGate:: ; D2_B = group, and in its high byte 1 = it is down
	init_rail CartGate_Stand, PAL_DKC2_YELLOW, HITBOX_DKC2_CARTGATE, $08
	obj_handler Rail_Gate
	obj_touch Rail_TouchGate
	obj_end
Init_TargetLight::
	init_rail TargetLight_On, PAL_DKC2_RED, 0, 0
	obj_handler Rail_TargetLight
	obj_end

; ---- bananas: the word at $34 = the group (objects_bananas.asm)

Init_Bananas::
	obj_byte OBJ_FLAGS, $03
	obj_handler Dkc2_Bananas
	obj_byte OBJ_COLLISION, $00
	obj_end

; What the lists of the rooms point to. The lists themselves: dkc2/levels_data.asm
INCLUDE "build/gen/objects/levels.inc"

; What single objects have besides one of the lists above
SECTION "DKC2 more object data bank number", ROMX[$4000], BANK[DKC2_OBJ_MORE_BANK]
	db DKC2_OBJ_MORE_BANK
SECTION "DKC2 more object data", ROMX, BANK[DKC2_OBJ_MORE_BANK]
INCLUDE "build/gen/objects/more.inc"

; The objects of World 3's rooms; the others: dkc2/levels_data.asm
SECTION "DKC2 level objects of World 3", ROMX, BANK[$e4]
INCLUDE "build/gen/objects/lists_3.inc"

IF DEF(DKC2_OBJECTS_TEST)
SECTION "DKC2 test objects", ROMX, BANK[$fa]
INCLUDE "dkc2/objects_test.inc"
ENDC
