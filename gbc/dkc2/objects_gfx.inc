; Donkey Kong Country 2: every animation, frame, palette and hitbox the
; objects use, in one place. Entries marked "stand-in" show DKC1 sprites until
; the DKC2 ones are there; point them at Anim_Dkc2_*, Frame_Dkc2_* to change.
;
;   OBJGFX_x_WALK      animation script, loops
;   OBJGFX_x_TURN      flips the object with anim_xor_attr $20, ends in
;                      anim_clear_flag and a jump to the walk script;
;                      0 = the object is flipped at once
;   OBJGFX_x_DEFEATED  animation script, loops while the enemy falls
;   OBJGFX_x_PAL       palette number (OBJ_PALETTE)
;   OBJGFX_x_BOX       hitbox number (Hitboxes in bank 9)

IF !DEF(OBJECTS_GFX_INC)
DEF OBJECTS_GFX_INC EQU 1

; Neek (stand-in: Gnawty)
DEF OBJGFX_NEEK_WALK     EQUS "Anim_Gnawty_1"
DEF OBJGFX_NEEK_TURN     EQUS "Anim_Obj_TurnAround_2"
DEF OBJGFX_NEEK_DEFEATED EQUS "Anim_Enemy_HandleContact_3"
DEF OBJGFX_NEEK_PAL      EQU $08
DEF OBJGFX_NEEK_BOX      EQU $42

; Klomp (stand-in: Klump)
DEF OBJGFX_KLOMP_WALK     EQUS "Anim_Klump_1"
DEF OBJGFX_KLOMP_TURN     EQUS "Anim_Obj_TurnAround_3"
DEF OBJGFX_KLOMP_DEFEATED EQUS "Anim_Klump_Touch_1"
DEF OBJGFX_KLOMP_PAL      EQU $08
DEF OBJGFX_KLOMP_BOX      EQU $40

; Kruncha (stand-in: Krusha)
DEF OBJGFX_KRUNCHA_WALK     EQUS "Anim_Krusha2_1"
DEF OBJGFX_KRUNCHA_TURN     EQUS "Anim_Obj_TurnAround_6"
DEF OBJGFX_KRUNCHA_DEFEATED EQUS "Anim_Enemy_HandleContact_11"
DEF OBJGFX_KRUNCHA_PAL      EQU $09
DEF OBJGFX_KRUNCHA_BOX      EQU $47
DEF OBJGFX_KRUNCHA_GETANGRY EQUS "Anim_Krusha2_1" ; 83 frames, on the spot
DEF OBJGFX_KRUNCHA_ANGRY    EQUS "Anim_Krusha2_1" ; walk

; Kaboing (stand-in: Klump). WALK = waiting
DEF OBJGFX_KABOING_WALK     EQUS "Anim_Klump_1"
DEF OBJGFX_KABOING_TURN     EQUS "0"
DEF OBJGFX_KABOING_DEFEATED EQUS "Anim_Klump_Touch_1"
DEF OBJGFX_KABOING_PAL      EQU $09
DEF OBJGFX_KABOING_BOX      EQU $43
DEF OBJGFX_KABOING_JUMP EQUS "Anim_Klump_1" ; in the air
DEF OBJGFX_KABOING_LAND EQUS "Anim_Klump_1" ; 10 frames

; Click-Clack (stand-in: Army). DEFEATED also shows it on its back
DEF OBJGFX_CLICKCLACK_WALK     EQUS "Anim_Army_1"
DEF OBJGFX_CLICKCLACK_TURN     EQUS "Anim_Obj_TurnAround_4"
DEF OBJGFX_CLICKCLACK_DEFEATED EQUS "Anim_Army_Touch_1"
DEF OBJGFX_CLICKCLACK_PAL      EQU $07
DEF OBJGFX_CLICKCLACK_BOX      EQU $46
DEF OBJGFX_CLICKCLACK_BACK  EQUS "Anim_Army_Touch_1" ; on its back, also carried and sliding

; Klobber (stand-in: Klaptrap)
DEF OBJGFX_KLOBBER_WALK     EQUS "Anim_StompBonus_Klaptrap_Walk_1"
DEF OBJGFX_KLOBBER_TURN     EQUS "0"
DEF OBJGFX_KLOBBER_DEFEATED EQUS "Anim_Klaptrap_Touch_1"
DEF OBJGFX_KLOBBER_PAL      EQU $09
DEF OBJGFX_KLOBBER_BOX      EQU $39
DEF OBJGFX_KLOBBER_POPOUT   EQUS "Anim_StompBonus_Klaptrap_Walk_1" ; 48 frames
DEF OBJGFX_KLOBBER_WITHDRAW EQUS "Anim_StompBonus_Klaptrap_Walk_1" ; 48 frames
DEF OBJGFX_KLOBBER_BARREL   EQUS "Anim_Barrel_Stand"
DEF OBJGFX_KLOBBER_BARREL_PAL EQU $01

; Klinger (stand-in: Kritter's jump). WALK = climbing
DEF OBJGFX_KLINGER_WALK     EQUS "Anim_Kritter_JumpStart_1"
DEF OBJGFX_KLINGER_TURN     EQUS "0"
DEF OBJGFX_KLINGER_DEFEATED EQUS "Anim_Enemy_HandleContact_1"
DEF OBJGFX_KLINGER_PAL      EQU $08
DEF OBJGFX_KLINGER_BOX      EQU $28
DEF OBJGFX_KLINGER_SLIDE EQUS "Anim_Kritter_JumpStart_1"
DEF OBJGFX_KLINGER_GRAB  EQUS "Anim_Kritter_JumpStart_1" ; 24 frames

; Zinger (DKC1's)
DEF OBJGFX_ZINGER_WALK     EQUS "Anim_Zinger_1"
DEF OBJGFX_ZINGER_TURN     EQUS "0"
DEF OBJGFX_ZINGER_DEFEATED EQUS "Anim_Zinger_Touch_1"
DEF OBJGFX_ZINGER_PAL      EQU $0a
DEF OBJGFX_ZINGER_BOX      EQU $35
DEF OBJGFX_ZINGER_RED_PAL EQU $0b

; Flitter (stand-in: Mini-Necky)
DEF OBJGFX_FLITTER_WALK     EQUS "Anim_MiniNecky_1"
DEF OBJGFX_FLITTER_TURN     EQUS "0"
DEF OBJGFX_FLITTER_DEFEATED EQUS "Anim_Enemy_HandleContact_9"
DEF OBJGFX_FLITTER_PAL      EQU $07
DEF OBJGFX_FLITTER_BOX      EQU $34

; Flotsam (stand-in: Bitesize), Lockjaw (Chomps Jr), Shuri (Squidge)
DEF OBJGFX_FLOTSAM_WALK     EQUS "Anim_Bitesize_1"
DEF OBJGFX_FLOTSAM_TURN     EQUS "0"
DEF OBJGFX_FLOTSAM_DEFEATED EQUS "Anim_Bitesize_1"
DEF OBJGFX_FLOTSAM_PAL      EQU $13
DEF OBJGFX_FLOTSAM_BOX      EQU $36
DEF OBJGFX_LOCKJAW_WALK     EQUS "Anim_ChompsJr_1"
DEF OBJGFX_LOCKJAW_TURN     EQUS "0"
DEF OBJGFX_LOCKJAW_DEFEATED EQUS "Anim_ChompsJr_1"
DEF OBJGFX_LOCKJAW_PAL      EQU $14
DEF OBJGFX_LOCKJAW_BOX      EQU $44
DEF OBJGFX_LOCKJAW_BACKUP   EQUS "Anim_ChompsJr_1"
DEF OBJGFX_LOCKJAW_LUNGE    EQUS "Anim_ChompsJr_1"
DEF OBJGFX_SHURI_WALK     EQUS "Anim_Squidge_1"
DEF OBJGFX_SHURI_TURN     EQUS "0"
DEF OBJGFX_SHURI_DEFEATED EQUS "Anim_Squidge_1"
DEF OBJGFX_SHURI_PAL      EQU $17
DEF OBJGFX_SHURI_BOX      EQU $3a

; Items (stand-ins: DKC1's bonus coin and animal tokens)
DEF OBJGFX_BANANACOIN_SPIN EQUS "Anim_AnimalToken_5"
DEF OBJGFX_BANANACOIN_PAL  EQU $00
DEF OBJGFX_BANANACOIN_BOX  EQU $01
DEF OBJGFX_KREMKOIN_SPIN   EQUS "Anim_HUD_Items_Hidden_3"
DEF OBJGFX_KREMKOIN_PAL    EQU $00
DEF OBJGFX_KREMKOIN_BOX    EQU $01
DEF OBJGFX_DKCOIN_SPIN     EQUS "Anim_AnimalToken_7"
DEF OBJGFX_DKCOIN_PAL      EQU $00
DEF OBJGFX_DKCOIN_BOX      EQU $01
DEF OBJGFX_FEATHER_SPIN    EQUS "Anim_AnimalToken_3"
DEF OBJGFX_FEATHER_PAL     EQU $00
DEF OBJGFX_FEATHER_BOX     EQU $01
; the prizes over the level target also use these
DEF OBJGFX_BUNCH_SPIN      EQUS "Anim_StompBonus_Bananas_1"
DEF OBJGFX_BUNCH_PAL       EQU $00
DEF OBJGFX_BALLOON_FLOAT   EQUS "Anim_ExtraLifeBalloon_1"
DEF OBJGFX_BALLOON_RED_PAL EQU $04
DEF OBJGFX_LETTER_G_FRAME  EQUS "Frame_Letter_G"
DEF OBJGFX_LETTER_PAL      EQU $00

; Level target (stand-in: tire)
DEF OBJGFX_TARGET_PLATE EQUS "Anim_Tire_1"
DEF OBJGFX_TARGET_FRAME EQU 0
DEF OBJGFX_TARGET_PAL   EQU $03
DEF OBJGFX_TARGET_BOX   EQU $32

; Things to carry: lying there, and in the hands or thrown (stand-ins: TNT and steel barrel)
DEF OBJGFX_CRATE_STAND      EQUS "Anim_TNTBarrel_Stand"
DEF OBJGFX_CRATE_HELD       EQUS "Anim_TNTBarrel_Held"
DEF OBJGFX_CRATE_PAL        EQU $01
DEF OBJGFX_CHEST_STAND      EQUS "Anim_SteelKeg_Stand"
DEF OBJGFX_CHEST_HELD       EQUS "Anim_SteelKeg_Held"
DEF OBJGFX_CHEST_PAL        EQU $01
DEF OBJGFX_CANNONBALL_STAND EQUS "Anim_SteelKeg_Stand"
DEF OBJGFX_CANNONBALL_HELD  EQUS "Anim_SteelKeg_Held"
DEF OBJGFX_CANNONBALL_PAL   EQU $03

; Barrels in the air (stand-ins: DK and star barrel) and Kong's cannon
DEF OBJGFX_BONUSBARREL_STAND EQUS "Anim_DKBarrel_Stand"
DEF OBJGFX_BONUSBARREL_PAL   EQU $01
DEF OBJGFX_WARPBARREL_STAND  EQUS "Anim_DKBarrel_Stand"
DEF OBJGFX_WARPBARREL_PAL    EQU $03
DEF OBJGFX_INVINCIBLE_STAND  EQUS "Anim_Player_EnterInBarrel_1"
DEF OBJGFX_INVINCIBLE_PAL    EQU $01
DEF OBJGFX_KONGCANNON_STAND  EQUS "Anim_DKBarrel_Stand"
DEF OBJGFX_KONGCANNON_PAL    EQU $03

; DKC1's barrel cannon and animal crate
DEF OBJGFX_BARRELCANNON_PAL EQU $01
DEF OBJGFX_ANIMALCRATE_PAL  EQU $00
DEF OBJGFX_ANIMALCRATE_BOX  EQU $0a

; Hook (stand-in: banana letter G)
DEF OBJGFX_HOOK_FRAME EQUS "Frame_Letter_G"
DEF OBJGFX_HOOK_PAL   EQU $00

; Sounds for wSFXQueue + 1. BUNCH and TARGET are DKC1's.
DEF OBJGFX_SFX_COIN     EQU SFX_DKC2_COIN + 1
DEF OBJGFX_SFX_KREMKOIN EQU SFX_DKC2_KREMKOIN
DEF OBJGFX_SFX_BUNCH    EQU $0a
DEF OBJGFX_SFX_TARGET   EQU $1d

ENDC
