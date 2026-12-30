; The Kongs' moves. What the first game has too (walking, running, jumping, rolling, swimming, climbing, barrels) keeps
; the first game's numbers, Diddy's for both Kongs. What only DKC2 has uses the GBA game's.
; Speeds are 1/256 pixel per frame, accelerations 1/256 pixel per frame per
; frame, times are frames. docs/kongs.md lists where each one comes from.

IF !DEF(KONGS_CONSTS_INC)
DEF KONGS_CONSTS_INC EQU 1

; Buttons (hJoyHeld bits)
DEF KONG_JUMP_BIT EQU 0 ; A
DEF KONG_RUN_BIT  EQU 1 ; B: run, roll, pick up, throw
DEF KONG_SPIN_BIT EQU 1 ; B: Dixie's helicopter spin, as on the GBA (0 would put it on the jump button)
DEF KONG_SWAP_BIT EQU 2 ; SELECT; with UP held it picks the partner up or sets him down

; On the ground and in the air
DEF KONG_WALK_SPEED EQU $133
DEF KONG_WALK_ACCEL EQU $80
DEF KONG_WALK_TURN EQU $80
DEF KONG_RUN_SPEED EQU $200
DEF KONG_RUN_ACCEL EQU $80
DEF KONG_RUN_TURN EQU $80
DEF KONG_OVER_BRAKE EQU $80 ; faster than the maximum
DEF KONG_BRAKE EQU $80      ; no direction held
DEF KONG_ICE_ACCEL EQU $10               ; on ice
DEF KONG_AIR_ACCEL EQU $40 ; to KONG_RUN_SPEED, run button or not
DEF KONG_GROUND_YVEL EQU $100 ; held while standing; a fall from a ledge starts with it
DEF KONG_GRAVITY EQU $80
DEF KONG_GRAVITY_HELD EQU $50 ; as long as the jump button is held, on the way down too
DEF KONG_JUMP_SPEED EQU $6A4 - (KONG_GRAVITY - KONG_GRAVITY_HELD) ; full gravity in the first frame there
DEF KONG_ROLL_JUMP_SPEED EQU $6A4 + KONG_GRAVITY_HELD ; out of a roll: no gravity in the first frame there
DEF KONG_MAX_FALL EQU $7FF
DEF KONG_WALK_COYOTE EQU $27F ; a walk becomes a fall, and can't jump, above this speed
DEF KONG_RUN_COYOTE EQU $2FF
DEF KONG_BUFFER_TIME EQU 11                ; a button pressed this long before landing still counts
DEF KONG_BOUNCE_SPEED EQU $700 ; with KONG_GRAVITY_HELD, button or not
DEF KONG_CARRIED_JUMP_SPEED EQU $630 ; with the partner on the shoulders

; Dixie's helicopter spin: Donkey Kong Land 2's (docs/kongs.md)
DEF KONG_SPIN_SPEED EQU $200     ; sideways, as in a jump; an eighth of what is missing is added each frame
DEF KONG_SPIN_FALL EQU $A0
DEF KONG_SPIN_SLOW_DOWN EQU $30  ; a faster fall is slowed by this each frame,
DEF KONG_SPIN_MAX_FALL EQU $460  ; from this speed on: there nobody falls faster

; Floating in an updraught (Diddy_StateUpdraft): sideways, then upwards with UP, with nothing, with DOWN
DEF KONG_FLOAT_SPEED EQU $100
DEF KONG_FLOAT_ACCEL EQU $21
DEF KONG_FLOAT_TURN EQU $3C
DEF KONG_FLOAT_BRAKE EQU $14
DEF KONG_FLOAT_UP EQU $100
DEF KONG_FLOAT_RISE EQU $80
DEF KONG_FLOAT_DOWN EQU $70
DEF KONG_FLOAT_DIP EQU $300      ; he falls into it at least so fast, and is slowed by a tenth of that per frame
DEF KONG_FLOAT_SLOW_DOWN EQU $1A ; / 256 of the speed,
DEF KONG_FLOAT_YACCEL EQU $0A    ; or this

; Roll (Dixie) and cartwheel (Diddy)
DEF KONG_ROLL_SLOW EQU $161     ; no direction held
DEF DIXIE_ROLL_SPEED EQU $2C2
DEF DIXIE_ROLL_ACCEL EQU $FF
DEF DIXIE_ROLL_TIME EQU 44
DEF DIDDY_ROLL_SPEED EQU $2C2
DEF DIDDY_ROLL_ACCEL EQU $FF
DEF DIDDY_ROLL_TIME EQU 44
DEF ROLL_FLOAT       EQU 20  ; frames without gravity at the start, over dips and ledges
DEF ROLL_HIT_HANG    EQU 4   ; the same after a hit
DEF ROLL_HIT_BOOST   EQU $90 ; faster by this after each hit
DEF ROLL_PAUSE       EQU $0A ; frames until the next roll

; Swimming
DEF KONG_SWIM_SPEED EQU $133
DEF KONG_SWIM_FAST EQU $133
DEF KONG_SWIM_ACCEL EQU $10
DEF KONG_SWIM_TURN EQU $10
DEF KONG_SWIM_BRAKE EQU $10
DEF KONG_SWIM_GRAVITY EQU $20
DEF KONG_SINK_SPEED EQU $80
DEF KONG_SINK_UP EQU $80
DEF KONG_SINK_DOWN EQU $186
DEF KONG_STROKE EQU $227
DEF KONG_STROKE_UP EQU $227
DEF KONG_STROKE_DOWN EQU $117

; Ropes
DEF KONG_CLIMB_SPEED EQU $15B
DEF KONG_CLIMB_ACCEL EQU $40
DEF KONG_CLIMB_FAST EQU $1C2
DEF KONG_CLIMB_FAST_ACCEL EQU $40
DEF KONG_SLIDE_SPEED EQU $15B
DEF KONG_SLIDE_ACCEL EQU $40
DEF KONG_SLIDE_FAST EQU $1C2
DEF KONG_CLIMB_BRAKE EQU $40
DEF KONG_ROPE_DELAY EQU $0A ; frames until the same rope can be caught again
DEF KONG_ROPE_JUMP_X EQU $540 ; sideways off any rope
DEF KONG_HONEY_JUMP_X EQU $180 ; off a wall with honey
DEF KONG_HONEY_JUMP EQU $7D0 ; higher than on the GBA, for there he then goes $290 sideways. Without it Diddy misses Hornet Hole's last wall and Rambi Rumble's second

; Thrown back by something he can't hurt; no steering until he lands
DEF KONG_RECOIL_X EQU $200
DEF KONG_RECOIL_Y EQU $400
DEF KONG_RECOIL_GRAVITY EQU $80

DEF KONG_SAFE_TIME EQU 130 ; frames without harm after a Kong was lost

; Team-up: the partner on the leader's shoulders
DEF TEAM_HEIGHT EQU $14 ; pixels above the leader
DEF TEAM_JOIN_TIME  EQU 32     ; the partner's way to the shoulders or away (40 on the GBA)
DEF TEAM_GRAVITY EQU $46         ; the thrown partner
DEF TEAM_MAX_FALL EQU $580
DEF TEAM_JOIN_GRAVITY EQU $33
DEF TEAM_RELEASE_DIDDY EQU 27  ; frames from the button to the release, by leader
DEF TEAM_RELEASE_DIXIE EQU 32
DEF TEAM_THROW_DIDDY EQU 40    ; length of a throw to the side
DEF TEAM_THROW_DIXIE EQU 46
DEF TEAM_THROW_SPEED EQU $450
DEF TEAM_THROW_UP EQU $650
DEF TEAM_STEER_SPEED EQU $200 ; steering the partner on the way up and down
DEF TEAM_STEER_ACCEL EQU $1E
DEF TEAM_STEER_TURN EQU $3C
DEF TEAM_NO_FALL EQU 10        ; Dixie thrown to the side flies level this long
DEF TEAM_THROW_DY EQU $19 ; the release: this high above the leader's feet
DEF TEAM_FLY_SPEED EQU $200    ; the leader to the partner
DEF TEAM_RETURN_SPEED EQU $500 ; the partner back to the leader

; Barrels and crates. He carries them with the speeds of running.
DEF BARREL_LIFT_SPEED EQU $100 ; no faster than this while he lifts or puts down
DEF BARREL_LIFT_DIDDY EQU 9
DEF BARREL_LIFT_DIXIE EQU 19
DEF BARREL_DOWN_DIDDY EQU 9        ; until it is on the ground, and for Diddy the end
DEF BARREL_DOWN_DIXIE EQU 11
DEF BARREL_DOWN_END_DIXIE EQU 19
DEF BARREL_DOWN_DX_DIDDY EQU $0C ; pixels ahead of him
DEF BARREL_DOWN_DX_DIXIE EQU $10
DEF BARREL_DOWN_HEIGHT EQU $04 ; it falls the last bit
DEF BARREL_RELEASE_DIDDY EQU 15    ; frames from letting go of the button to the release
DEF BARREL_RELEASE_DIXIE EQU 32
DEF BARREL_RELEASE_UP_DIXIE EQU 24
DEF BARREL_THROW_DIDDY EQU 30      ; length of the whole throw
DEF BARREL_THROW_DIXIE EQU 46
; the release, ahead of the Kong and below his feet: thrown by Dixie. Diddy's barrel flies from where he holds it.
DEF BARREL_RELEASE_DX_DIXIE EQU 17
DEF BARREL_RELEASE_DY_DIXIE EQU -29
DEF BARREL_RELEASE_UP_DX_DIXIE EQU -19
DEF BARREL_RELEASE_UP_DY_DIXIE EQU -19
; to the side, and when a Kong who was hit lets go: an arc, then rolling on as fast
DEF BARREL_SPEED EQU $400
DEF BARREL_THROW_LIFT EQU $300
DEF BARREL_GRAVITY EQU $80
DEF BARREL_MAX_FALL EQU $7FF
; upwards, which only DKC2 has
DEF BARREL_SPEED_UP_X EQU $300
DEF BARREL_SPEED_UP_Y EQU $600
DEF BARREL_UP_BRAKE EQU $0A
DEF BARREL_FULL_GRAVITY EQU $5A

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
DEF KANIM_HANG       RB 1 ; on a hanging rope
DEF KANIM_HANG_MOVE  RB 1 ; along it hand over hand
DEF KANIM_FLOAT      RB 1 ; in an updraught
DEF KANIM_FLOAT_END  RB 1 ; upright again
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
DEF wKongUpdraft     RB 1 ; not 0: he is in an updraught in this frame (Wind_Updrafts writes it)
DEF wKongVarsEnd     RB 0
DEF KONG_VARS_SIZE EQU wKongVarsEnd - wKongFlags
; Rambi and Enguarde have two of them
DEF wRambiCharge EQU wKongSpinSound ; frames SELECT has been held; RAMBI_RUNS and more = the supercharge or dash
DEF wRambiFrame  EQU wKongRollTime  ; low byte of wFrameCounter when wRambiCharge last counted

DEF KONG_SPIN_SOUND EQU 19 ; frames the spin's sound lasts (0.32 s)

DEF KONGF_JUMP_CUT   EQU 0 ; the jump button was released, or the Kong falls: full gravity
DEF KONGF_SPIN       EQU 1 ; spinning
DEF KONGF_SPIN_USED  EQU 2 ; one spin per jump
DEF KONGF_FLOAT      EQU 3 ; floating in an updraught
DEF KONGF_BOUNCED    EQU 6 ; off an enemy: light gravity without the button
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
