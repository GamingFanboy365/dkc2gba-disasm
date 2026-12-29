; The Kongs' moves: numbers of the GBA game, scaled to 2/3 here.
; Speeds are 1/256 pixel per frame, accelerations 1/256 pixel per frame per
; frame, times are frames. docs/kongs.md lists where each one comes from.

IF !DEF(KONGS_CONSTS_INC)
DEF KONGS_CONSTS_INC EQU 1

; kong_scaled NAME, gba value (positive): NAME = value * 2/3, rounded
MACRO kong_scaled
	DEF \1 EQU ((\2) * 2 + 1) / 3
ENDM

; Buttons (hJoyHeld bits)
DEF KONG_JUMP_BIT EQU 0 ; A
DEF KONG_RUN_BIT  EQU 1 ; B: run, roll, pick up, throw
DEF KONG_SPIN_BIT EQU 1 ; B: Dixie's helicopter spin, as on the GBA (0 would put it on the jump button)
DEF KONG_SWAP_BIT EQU 2 ; SELECT; with UP held it picks the partner up or sets him down

; On the ground and in the air
	kong_scaled KONG_WALK_SPEED, $190
	kong_scaled KONG_WALK_ACCEL, $21
	kong_scaled KONG_WALK_TURN, $3C
	kong_scaled KONG_RUN_SPEED, $290
	kong_scaled KONG_RUN_ACCEL, $2D
	kong_scaled KONG_RUN_TURN, $104
	kong_scaled KONG_OVER_BRAKE, $14 ; faster than the maximum
	kong_scaled KONG_BRAKE, $32      ; no direction held
DEF KONG_ICE_ACCEL EQU $10               ; of the first game, on ice

	kong_scaled KONG_GROUND_YVEL, $160 ; held while standing; a fall from a ledge starts with it
	kong_scaled KONG_JUMP_SPEED, $550
	kong_scaled KONG_GRAVITY, $46
	kong_scaled KONG_GRAVITY_HELD, $34 ; going up with the jump button held
	kong_scaled KONG_MAX_FALL, $580
	kong_scaled KONG_WALK_COYOTE, $278 ; a walk becomes a fall, and can't jump, above this speed
	kong_scaled KONG_RUN_COYOTE, $390
DEF KONG_BUFFER_TIME EQU 11                ; a button pressed this long before landing still counts
	kong_scaled KONG_BOUNCE_SPEED, $560
	kong_scaled KONG_CARRIED_JUMP_SPEED, $500 ; with the partner on the shoulders

; Dixie's helicopter spin
	kong_scaled KONG_SPIN_SPEED, $230
	kong_scaled KONG_SPIN_ACCEL, $1E
	kong_scaled KONG_SPIN_TURN, $3C
	kong_scaled KONG_SPIN_FALL, $99
	kong_scaled KONG_SPIN_BUFFER_YVEL, $240 ; pressed while rising slower than this: starts at the top

; Roll (Dixie) and cartwheel (Diddy)
	kong_scaled KONG_ROLL_SLOW, $80     ; no direction held
	kong_scaled DIXIE_ROLL_SPEED, $280
	kong_scaled DIXIE_ROLL_ACCEL, $32
DEF DIXIE_ROLL_TIME EQU 39
	kong_scaled DIDDY_ROLL_SPEED, $380
	kong_scaled DIDDY_ROLL_ACCEL, $3C
DEF DIDDY_ROLL_TIME EQU 24
DEF ROLL_LEDGE_EARLY EQU $1D ; a roll no older than this hangs in the air for
DEF ROLL_LEDGE_HANG  EQU 2   ; this long after a ledge
DEF ROLL_HIT_HANG    EQU 4   ; and this long after a hit

; Swimming
	kong_scaled KONG_SWIM_SPEED, $130
	kong_scaled KONG_SWIM_FAST, $160
	kong_scaled KONG_SWIM_ACCEL, $0F
	kong_scaled KONG_SWIM_TURN, $3C
	kong_scaled KONG_SWIM_BRAKE, $05
	kong_scaled KONG_SWIM_GRAVITY, $0B
	kong_scaled KONG_SINK_SPEED, $120
	kong_scaled KONG_SINK_UP, $C0
	kong_scaled KONG_SINK_DOWN, $180
	kong_scaled KONG_STROKE, $200
	kong_scaled KONG_STROKE_UP, $260
	kong_scaled KONG_STROKE_DOWN, $1A0

; Ropes
	kong_scaled KONG_CLIMB_SPEED, $1A0
	kong_scaled KONG_CLIMB_ACCEL, $0E
	kong_scaled KONG_CLIMB_FAST, $250
	kong_scaled KONG_CLIMB_FAST_ACCEL, $14
	kong_scaled KONG_SLIDE_SPEED, $210
	kong_scaled KONG_SLIDE_ACCEL, $0F
	kong_scaled KONG_SLIDE_FAST, $240
	kong_scaled KONG_CLIMB_BRAKE, $50
DEF KONG_ROPE_DELAY EQU 16 ; frames until the same rope can be caught again: 10 on the GBA,
                           ; but only after 16 a walking Kong is 8 pixels away from it

; Thrown back by something he can't hurt; no steering until he lands
	kong_scaled KONG_RECOIL_X, $200
	kong_scaled KONG_RECOIL_Y, $300
	kong_scaled KONG_RECOIL_GRAVITY, $32

DEF KONG_SAFE_TIME EQU 130 ; frames without harm after a Kong was lost

; Team-up: the partner on the leader's shoulders
	kong_scaled TEAM_HEIGHT, $14 ; pixels above the leader
DEF TEAM_JOIN_TIME  EQU 32     ; the partner's way to the shoulders or away (40 on the GBA)
DEF TEAM_JOIN_GRAVITY EQU $33 * 2 / 3
DEF TEAM_RELEASE_DIDDY EQU 27  ; frames from the button to the release, by leader
DEF TEAM_RELEASE_DIXIE EQU 32
DEF TEAM_THROW_DIDDY EQU 40    ; length of a throw to the side
DEF TEAM_THROW_DIXIE EQU 46
	kong_scaled TEAM_THROW_SPEED, $450
	kong_scaled TEAM_THROW_UP, $650
	kong_scaled TEAM_STEER_SPEED, $200 ; steering the partner on the way up and down
	kong_scaled TEAM_STEER_ACCEL, $1E
	kong_scaled TEAM_STEER_TURN, $3C
DEF TEAM_NO_FALL EQU 10        ; Dixie thrown to the side flies level this long
	kong_scaled TEAM_THROW_DY, $19 ; the release: this high above the leader's feet
	kong_scaled TEAM_FLY_SPEED, $200    ; the leader to the partner
	kong_scaled TEAM_RETURN_SPEED, $500 ; the partner back to the leader

; Barrels and crates. He carries them with the speeds of running.
	kong_scaled BARREL_LIFT_SPEED, $100 ; no faster than this while he lifts or puts down
DEF BARREL_LIFT_DIDDY EQU 9
DEF BARREL_LIFT_DIXIE EQU 19
DEF BARREL_DOWN_DIDDY EQU 9        ; until it is on the ground, and for Diddy the end
DEF BARREL_DOWN_DIXIE EQU 11
DEF BARREL_DOWN_END_DIXIE EQU 19
	kong_scaled BARREL_DOWN_DX_DIDDY, $0C ; pixels ahead of him
	kong_scaled BARREL_DOWN_DX_DIXIE, $10
	kong_scaled BARREL_DOWN_HEIGHT, $04 ; it falls the last bit
DEF BARREL_RELEASE_DIDDY EQU 15    ; frames from letting go of the button to the release
DEF BARREL_RELEASE_DIXIE EQU 32
DEF BARREL_RELEASE_UP_DIXIE EQU 24
DEF BARREL_THROW_DIDDY EQU 30      ; length of the whole throw
DEF BARREL_THROW_DIXIE EQU 46
; the release, in pixels here: ahead of the Kong, below his feet (GBA -17,-7; 17,-29; -19,-19)
DEF BARREL_RELEASE_DX_DIDDY EQU -11
DEF BARREL_RELEASE_DY_DIDDY EQU -5
DEF BARREL_RELEASE_DX_DIXIE EQU 11
DEF BARREL_RELEASE_DY_DIXIE EQU -19
DEF BARREL_RELEASE_UP_DX_DIXIE EQU -13
DEF BARREL_RELEASE_UP_DY_DIXIE EQU -13
	kong_scaled BARREL_SPEED_DIDDY, $880
	kong_scaled BARREL_SPEED_DIXIE, $600
	kong_scaled BARREL_ROLL_SPEED, $260 ; slowed down to this
	kong_scaled BARREL_BRAKE, $32
	kong_scaled BARREL_GRAVITY, $14
DEF BARREL_NO_FALL EQU 10          ; frames of level flight
	kong_scaled BARREL_SPEED_UP_X, $300
	kong_scaled BARREL_SPEED_UP_Y, $600
	kong_scaled BARREL_UP_BRAKE, $0A
	kong_scaled BARREL_FULL_GRAVITY, $5A
	kong_scaled BARREL_MAX_FALL, $400
	kong_scaled BARREL_DROP_SPEED, $180 ; dropped by a Kong who was hit
	kong_scaled BARREL_DROP_ROLL, $80
	kong_scaled BARREL_DROP_BRAKE, $05

DEF PARTNER_TIMER EQU OBJ_VAR_2E ; field of the partner object: frames of level flight left
DEF KONG_HOLD_PARTNER EQU 7    ; PLAYER_HOLD_KIND: the partner is on the shoulders

; wKongTeam
	RSRESET
DEF TEAM_NONE     RB 1
DEF TEAM_JOINING  RB 1 ; the partner comes; the game stands still
DEF TEAM_ON       RB 1 ; on the shoulders
DEF TEAM_LEAVING  RB 1 ; set down; the game stands still
DEF TEAM_THROWN   RB 1 ; the partner flies
DEF TEAM_LANDED   RB 1 ; thrown to the side, the partner lies there until the leader touches him
DEF TEAM_FETCH    RB 1 ; the leader flies to the partner
DEF TEAM_RETURN   RB 1 ; the partner flies back to the leader

; Animation indexes. The roll keeps the first game's, which enemies ask for;
; the new ones follow after its last (table in kongs_anims.inc).
DEF KANIM_ROLL       EQU $03 ; Dixie's roll, Diddy's cartwheel
	RSSET $1e
DEF KANIM_NEW        RB 0
DEF KANIM_HELISPIN   RB 1
DEF KANIM_TEAM_IDLE  RB 1
DEF KANIM_TEAM_WALK  RB 1
DEF KANIM_TEAM_JUMP  RB 1
DEF KANIM_TEAM_THROW RB 1
DEF KANIM_TEAM_FLY   RB 1 ; the leader flies to the partner, rolled up
DEF KANIM_END        RB 0

; Variables, in a stretch of WRAM bank 0 that the first game leaves unused
	RSSET $c0c0
DEF wKongFlags       RB 1 ; KONGF_ bits
DEF wKongJumpBuffer  RB 1 ; frames for which an early press of the jump button still counts
DEF wKongRollBuffer  RB 1 ; the same for the roll button
DEF wKongRollTime    RB 1 ; frames since the roll started
DEF wKongRollCap     RW 1 ; its highest speed
DEF wKongRollChain   RB 1 ; enemies hit by this roll
DEF wKongRollHang    RB 1 ; frames without gravity left
DEF wKongTeam        RB 1 ; TEAM_ state
DEF wKongTeamTimer   RB 1
DEF wKongPartner     RW 1 ; slot of the partner object while there is one
DEF wKongThrowUp     RB 1 ; the partner is thrown upwards
DEF wKongBarrelTimer RB 1 ; frames since lifting, throwing or putting down began
DEF wKongSpinSound   RB 1 ; frames until the spin's sound starts again
DEF wKongVarsEnd     RB 0
DEF KONG_VARS_SIZE EQU wKongVarsEnd - wKongFlags

DEF KONG_SPIN_SOUND EQU 19 ; frames the spin's sound lasts (0.32 s)

DEF KONGF_JUMP_CUT   EQU 0 ; the jump button was released, or the Kong falls: full gravity
DEF KONGF_SPIN       EQU 1 ; spinning
DEF KONGF_SPIN_USED  EQU 2 ; one spin per jump
DEF KONGF_SPIN_WAIT  EQU 3 ; the button is held for a spin that starts at the top
DEF KONGF_ROLL_LEDGE EQU 4 ; this roll has left a ledge
DEF KONGF_JUMPED     EQU 5 ; with a barrel or the partner: in the air by a jump or a bounce

; kong_anim index: start an animation of the player
MACRO kong_anim
	ld e, \1
	rst_farcall Kong_SetAnimation_E
ENDM

; kong_state label: the player's state (all of them stay in bank $09)
MACRO kong_state
	ld hl, wPlayer + OBJ_HANDLER
	ld [hl], LOW(\1)
	inc l
	ld [hl], HIGH(\1)
ENDM

; kong_set_word field, value
MACRO kong_set_word
	ld hl, wPlayer + \1
	ld [hl], LOW(\2)
	inc l
	ld [hl], HIGH(\2)
ENDM

ENDC
