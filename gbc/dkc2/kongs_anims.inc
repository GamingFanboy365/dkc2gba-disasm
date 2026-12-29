; Animation scripts of the Kongs' new moves, one label per move and Kong.
; They stand for scripts of the first game until DKC2's own are there: only
; the right side changes then (Anim_Dkc2_Diddy_Cartwheel and so on).
; Every move has a length of its own (kongs_consts.inc) and does not wait for
; its script: a script loops or stays on its last frame. The scripts for
; carrying say with anim_var38 where the barrel is, as in the first game.

DEF KongAnim_Dkc2_Roll_Dixie      EQUS "Anim_Diddy_RollOn"
DEF KongAnim_Dkc2_Cartwheel_Diddy EQUS "Anim_DK_RollOn"
DEF KongAnim_Dkc2_HeliSpin_Dixie  EQUS "Anim_Diddy_ArmsOut"
DEF KongAnim_Dkc2_TeamIdle_Diddy  EQUS "Anim_DK_Carry"
DEF KongAnim_Dkc2_TeamIdle_Dixie  EQUS "Anim_Diddy_Carry"
DEF KongAnim_Dkc2_TeamWalk_Diddy  EQUS "Anim_DK_CarryWalk"
DEF KongAnim_Dkc2_TeamWalk_Dixie  EQUS "Anim_Diddy_CarryWalk"
DEF KongAnim_Dkc2_TeamJump_Diddy  EQUS "Anim_DK_CarryJump"
DEF KongAnim_Dkc2_TeamJump_Dixie  EQUS "Anim_Diddy_CarryJump"
DEF KongAnim_Dkc2_TeamThrow_Diddy EQUS "Anim_DK_Throw"
DEF KongAnim_Dkc2_TeamThrow_Dixie EQUS "Anim_Diddy_Throw"
DEF KongAnim_Dkc2_TeamFly_Diddy   EQUS "Anim_DK_RollOn" ; the leader on the way to the partner
DEF KongAnim_Dkc2_TeamFly_Dixie   EQUS "Anim_Diddy_RollOn"

; The partner's own object
DEF KongAnim_Dkc2_OnShoulders_Diddy EQUS "Anim_DK_Idle"
DEF KongAnim_Dkc2_OnShoulders_Dixie EQUS "Anim_Diddy_Idle"
DEF KongAnim_Dkc2_Thrown_Diddy      EQUS "Anim_DK_RollOn"
DEF KongAnim_Dkc2_Thrown_Dixie      EQUS "Anim_Diddy_RollOn"
DEF KongAnim_Dkc2_Dazed_Diddy       EQUS "Anim_DK_Crouch"
DEF KongAnim_Dkc2_Dazed_Dixie       EQUS "Anim_Diddy_Crouch"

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
ENDM
