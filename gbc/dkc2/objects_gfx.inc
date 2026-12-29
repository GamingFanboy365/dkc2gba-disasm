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

ENDC
