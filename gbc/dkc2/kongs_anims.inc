; Animation scripts of the Kongs' new moves, one label per move and Kong
; (dkc2/tools/sprites_table.py makes them, docs/sprites.md lists them).
; Every move has a length of its own (kongs_consts.inc) and does not wait for
; its script: a script loops or stays on its last frame. The scripts for
; carrying say with anim_var38 where the barrel is, as in the first game.

DEF KongAnim_Dkc2_Roll_Dixie      EQUS "Anim_Dkc2_Dixie_Roll"
DEF KongAnim_Dkc2_Cartwheel_Diddy EQUS "Anim_Dkc2_Diddy_Cartwheel"
DEF KongAnim_Dkc2_HeliSpin_Dixie  EQUS "Anim_Dkc2_Dixie_HeliSpin"
DEF KongAnim_Dkc2_Hang_Diddy      EQUS "Anim_Dkc2_Diddy_HangRope"
DEF KongAnim_Dkc2_Hang_Dixie      EQUS "Anim_Dkc2_Dixie_HangRope"
DEF KongAnim_Dkc2_HangMove_Diddy  EQUS "Anim_Dkc2_Diddy_HangRopeMove"
DEF KongAnim_Dkc2_HangMove_Dixie  EQUS "Anim_Dkc2_Dixie_HangRopeMove"
DEF KongAnim_Dkc2_Float_Diddy     EQUS "Anim_Dkc2_Diddy_Float"
DEF KongAnim_Dkc2_Float_Dixie     EQUS "Anim_Dkc2_Dixie_Float"
DEF KongAnim_Dkc2_FloatEnd_Diddy  EQUS "Anim_Dkc2_Diddy_FloatEnd"
DEF KongAnim_Dkc2_FloatEnd_Dixie  EQUS "Anim_Dkc2_Dixie_FloatEnd"
DEF KongAnim_Dkc2_TeamIdle_Diddy  EQUS "Anim_Dkc2_Diddy_TeamIdle"
DEF KongAnim_Dkc2_TeamIdle_Dixie  EQUS "Anim_Dkc2_Dixie_TeamIdle"
DEF KongAnim_Dkc2_TeamWalk_Diddy  EQUS "Anim_Dkc2_Diddy_TeamWalk"
DEF KongAnim_Dkc2_TeamWalk_Dixie  EQUS "Anim_Dkc2_Dixie_TeamWalk"
DEF KongAnim_Dkc2_TeamJump_Diddy  EQUS "Anim_Dkc2_Diddy_TeamJump"
DEF KongAnim_Dkc2_TeamJump_Dixie  EQUS "Anim_Dkc2_Dixie_TeamJump"
DEF KongAnim_Dkc2_TeamThrow_Diddy EQUS "Anim_Dkc2_Diddy_TeamThrow"
DEF KongAnim_Dkc2_TeamThrow_Dixie EQUS "Anim_Dkc2_Dixie_TeamThrow"
DEF KongAnim_Dkc2_TeamFly_Diddy   EQUS "Anim_Dkc2_Diddy_Thrown" ; the leader on the way to the partner
DEF KongAnim_Dkc2_TeamFly_Dixie   EQUS "Anim_Dkc2_Dixie_Thrown"

; The partner's own object
DEF KongAnim_Dkc2_OnShoulders_Diddy EQUS "Anim_Dkc2_Diddy_OnShoulders"
DEF KongAnim_Dkc2_OnShoulders_Dixie EQUS "Anim_Dkc2_Dixie_OnShoulders"
DEF KongAnim_Dkc2_Thrown_Diddy      EQUS "Anim_Dkc2_Diddy_Thrown"
DEF KongAnim_Dkc2_Thrown_Dixie      EQUS "Anim_Dkc2_Dixie_Thrown"
DEF KongAnim_Dkc2_Dazed_Diddy       EQUS "Anim_Dkc2_Diddy_Dizzy"
DEF KongAnim_Dkc2_Dazed_Dixie       EQUS "Anim_Dkc2_Dixie_Dizzy"

; The table SetPlayerAnimation reads for the indexes from KANIM_NEW on
; (the roll is entry $03 of PlayerAnimations in bank_09.asm):
; Diddy (form 1), Dixie (form 2)
MACRO kong_animation_table
	dw Anim_DK_ArmsOut, KongAnim_Dkc2_HeliSpin_Dixie               ; KANIM_HELISPIN: only Dixie spins
	dw KongAnim_Dkc2_TeamIdle_Diddy, KongAnim_Dkc2_TeamIdle_Dixie   ; KANIM_TEAM_IDLE
	dw KongAnim_Dkc2_TeamWalk_Diddy, KongAnim_Dkc2_TeamWalk_Dixie   ; KANIM_TEAM_WALK
	dw KongAnim_Dkc2_TeamJump_Diddy, KongAnim_Dkc2_TeamJump_Dixie   ; KANIM_TEAM_JUMP
	dw KongAnim_Dkc2_TeamThrow_Diddy, KongAnim_Dkc2_TeamThrow_Dixie ; KANIM_TEAM_THROW
	dw KongAnim_Dkc2_TeamFly_Diddy, KongAnim_Dkc2_TeamFly_Dixie     ; KANIM_TEAM_FLY
	dw KongAnim_Dkc2_Hang_Diddy, KongAnim_Dkc2_Hang_Dixie           ; KANIM_HANG
	dw KongAnim_Dkc2_HangMove_Diddy, KongAnim_Dkc2_HangMove_Dixie   ; KANIM_HANG_MOVE
	dw KongAnim_Dkc2_Float_Diddy, KongAnim_Dkc2_Float_Dixie         ; KANIM_FLOAT
	dw KongAnim_Dkc2_FloatEnd_Diddy, KongAnim_Dkc2_FloatEnd_Dixie   ; KANIM_FLOAT_END
ENDM
