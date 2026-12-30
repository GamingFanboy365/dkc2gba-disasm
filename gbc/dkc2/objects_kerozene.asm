; Donkey Kong Country 2: Kerozene, the boss of Stronghold Showdown, his Kleevers,
; his fire and the cannonballs.
;
; He comes up behind the battlements, strikes them with his fists and lets go of
; two Kleevers at a time: a cannonball knocks one out. After four of them he
; breathes fire from one side to the other, and the balls are for his head: two
; hits, two more, two more while his fists strike as well, and at last one while
; he drops a ball of fire that spreads along the wall.
; GBA: gKerozenePatterns, KerozeneHead_*, KerozeneHand_*, KerozeneKleever_*,
; KerozeneFlame_*, KerozeneFireball_*. Places, speeds and times are the GBA's but
; for what is marked "view": the GBC shows 160 x 144 pixels, the GBA all of him.
;
; The object is his head, which is part of the room's picture as all of him is:
; objects_kerozene_screen.inc.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/levels.inc"
INCLUDE "dkc2/kongs_consts.inc"

SECTION "DKC2 Kerozene", ROMX, BANK[$c5]

DEF OBJ_LIB EQUS "KZ"
INCLUDE "dkc2/objects_helpers.inc"
INCLUDE "dkc2/objects_helpers_more.inc"
PURGE OBJ_LIB
INCLUDE "dkc2/objects_kerozene_screen.inc"

DEF KZ_X      EQU 120
DEF KZ_BELOW  EQU 264 ; Y of the head when he is gone: the lower end of the room
DEF KZ_FIRST_FRAMES EQU 10 ; enough for all cells of the wall
DEF KZ_FIRE   EQU KZ_REST_Y + $41 ; Y where it burns
DEF KZ_LEFT_X  EQU 40 ; his fists
DEF KZ_RIGHT_X EQU 198
DEF KZ_HANDS_Y EQU 126
DEF KZ_STUN_TIME EQU 90 ; as Kudgel's
DEF KZ_BALL_LEFT  EQU 4 ; farther out nobody reaches a cannonball
DEF KZ_BALL_RIGHT EQU 236
DEF KZ_WALK_TIME EQU 159 ; so long the Kong is led at the beginning,
DEF KZ_WALK_X    EQU 124 ; to here, away from his fists
DEF KZ_DEFEATED EQU 11 ; hits, the four Kleevers among them

; Fields of the head. $06-$0c are for the terrain, which he does not touch.
DEF KZ_WAIT    EQU $06 ; frames before the next step
DEF KZ_LIMIT   EQU $07 ; (word) Y from where on he slows down
DEF KZ_LOOKS   EQU $09 ; not 0: turns to the player
DEF KZ_JAWTIME EQU $0b ; frames of KZ_JAW
DEF KZ_JAW     EQU $0c ; JAW_*
DEF KZ_STEP    EQU $2e ; (word) in Kerozene_Pattern
DEF KZ_NEW     EQU $30 ; not 0: first frame of the step
DEF KZ_MOVES   EQU $31 ; not 0: on the way up or down
DEF KZ_SIDE    EQU $33 ; breathing: JAW_* he turns to
DEF KZ_SWEEP   EQU $34 ; and 1 or -1, to where he goes on
DEF KZ_FIRES   EQU $35 ; and whether he has begun on this side
DEF KZ_LAST    EQU $36 ; not 0: his end

; What his head does. To which side he looks, as seen on the screen:
	RSRESET
DEF JAW_LEFT       RB 1
DEF JAW_FRONT      RB 1
DEF JAW_RIGHT      RB 1
DEF JAW_TURN_LEFT  RB 1 ; from the front
DEF JAW_TURN_RIGHT RB 1
DEF JAW_BACK_LEFT  RB 1 ; from the left to the front
DEF JAW_BACK_RIGHT RB 1
DEF JAW_FIRE_LEFT  RB 1
DEF JAW_FIRE_FRONT RB 1
DEF JAW_FIRE_RIGHT RB 1
DEF JAW_ROARS      RB 1
DEF JAW_HURT       RB 1
DEF JAW_BEATEN     RB 1

; His fists
	RSRESET
DEF FIST_UP      RB 1
DEF FIST_STRIKES RB 1
DEF FIST_LIES    RB 1
DEF FIST_RISES   RB 1
DEF FIST_CALLS   RB 1 ; a Kleever comes down to it
DEF FIST_THROWS  RB 1
DEF FIST_OUT     RB 1 ; the arm stretched out
DEF FIST_BACK    RB 1
DEF FIST_GRIPS   RB 1

; behind the variables of the screen; the first ones for both fists, the left first
	RSSET wKzVarsEnd
DEF wKzFist      RB 2 ; FIST_*
DEF wKzFistTime  RB 2 ; frames
DEF wKzFistPic   RB 2 ; KZH_HAND_*
DEF wKzMerlons   RB 2 ; not 0: the outer one still stands
DEF wKzHits      RB 1
DEF wKzKleevers  RB 1 ; that are not knocked out
DEF wKzShake     RB 1 ; frames
DEF wKzWalk      RB 1 ; frames of the beginning, in which the player does not steer
DEF wKzKong      RB 3 ; the player's routine meanwhile: bank, address
DEF wKzScene     RB 1 ; not 0: K. Rool is there, and nobody else moves
DEF wKzLetter    RB 1 ; the one he says next
DEF wKzPressed   RB 1 ; buttons meanwhile
DEF wKzKRool     RB 2 ; his slot
DEF wKzFightEnd  RB 0
ASSERT wKzFightEnd <= $c500

; Fields of the Kleevers
DEF KK_TX      EQU $2e ; where it flies to
DEF KK_TY      EQU $2f
DEF KK_WAY     EQU $30 ; bit 0 = to the right, bit 1 = down, bit 2 = the way up or down is the longer one
DEF KK_HOME    EQU $31 ; X it flies back to
                       ; $32: D2_TIMER
DEF KK_NEW     EQU $33 ; not 0: first frame of the state
DEF KK_STATE   EQU $34 ; (word) routine
DEF KK_FIST    EQU $36 ; 0 = out of the left one, 1 = out of the right one
DEF KK_TIME    EQU $38 ; (word) pictures * 256
DEF KK_PICTURE EQU $3a ; 0-15 as Kleever's, 16-18 turning round, 19-25 upside down

MACRO kz_sound ; name of an OBJGFX_SFX_* that has a channel
	ld a, OBJGFX_SFX_\1
	ld [wSFXQueue + OBJGFX_SFX_\1_CH], a
ENDM

; hl = variable \1 of the fist e. Keeps a.
MACRO fist
	ld hl, \1
	ld d, 0
	add hl, de
ENDM

; hl = the entry a of a table of bytes
MACRO kz_entry
	add a, LOW(\1)
	ld l, a
	adc a, HIGH(\1)
	sub l
	ld h, a
ENDM

; ---------------------------------------------------------------------------
; What he does: a routine, frames to wait after it, its number. A routine is
; called until it gives back carry; zero flag clear = the first time.
MACRO kz_step ; routine, frames, [number]
	dw \1
	db \2
IF _NARG > 2
	dw \3
ELSE
	dw 0
ENDC
ENDM
DEF KZ_LEFTFIST EQU 1
DEF KZ_RIGHTFIST EQU 2
DEF KZ_FISTS EQU 3

Kerozene_Pattern:
	kz_step Kerozene_Rise, 120
	kz_step Kerozene_Strike, 180, KZ_FISTS
	kz_step Kerozene_Look, 0, 1
.kleevers:
	kz_step Kerozene_CallKleevers, 1
.wait_kleevers:
	kz_step Kerozene_IfNoKleever, 1, .no_kleevers
	kz_step Kerozene_DropBall, 30
	kz_step Kerozene_GoOn, 1, .wait_kleevers
.no_kleevers:
	kz_step Kerozene_FistsBack, 60
	kz_step Kerozene_IfHitsBelow4, 1, .kleevers
	kz_step Kerozene_BreakBalls, 0
	kz_step Kerozene_Look, 0, 0
	kz_step Kerozene_Raise, 5, KZ_FISTS
	kz_step Kerozene_Sink, 80
	; two hits on his head
	kz_step Kerozene_Rise, 230
	kz_step Kerozene_Glow, 240, 1
.head_1:
	kz_step Kerozene_DropBall, 30
.fire_1:
	kz_step Kerozene_Breathe, 100, 1
	kz_step Kerozene_Breathe, 100, 0
	kz_step Kerozene_IfBall, 1, .fire_1
	kz_step Kerozene_IfHitsBelow6, 1, .head_1
	; two more, faster
	kz_step Kerozene_Strike, 120, KZ_FISTS
.head_2:
	kz_step Kerozene_DropBall, 20
.fire_2:
	kz_step Kerozene_Breathe, 60, 1
	kz_step Kerozene_Breathe, 60, 0
	kz_step Kerozene_IfBall, 1, .fire_2
	kz_step Kerozene_IfHitsBelow8, 1, .head_2
	kz_step Kerozene_Glow, 120, 1
	kz_step Kerozene_Raise, 5, KZ_FISTS
	kz_step Kerozene_Sink, 80
	kz_step Kerozene_Rise, 110
	kz_step Kerozene_Strike, 120, KZ_FISTS
	; two more, his fists strike in between
.head_3:
	kz_step Kerozene_Raise, 30, KZ_LEFTFIST
	kz_step Kerozene_Strike, 30, KZ_LEFTFIST
	kz_step Kerozene_DropBall, 30
.fire_3:
	kz_step Kerozene_Breathe, 100, 1
	kz_step Kerozene_Breathe, 100, 0
	kz_step Kerozene_IfBall, 1, .fire_3
	kz_step Kerozene_Raise, 30, KZ_RIGHTFIST
	kz_step Kerozene_Strike, 30, KZ_RIGHTFIST
	kz_step Kerozene_DropBall, 30
.fire_4:
	kz_step Kerozene_Breathe, 100, 1
	kz_step Kerozene_Breathe, 100, 0
	kz_step Kerozene_IfBall, 1, .fire_4
	kz_step Kerozene_IfHitsBelow10, 1, .head_3
	kz_step Kerozene_Glow, 0, 0
	kz_step Kerozene_Raise, 5, KZ_FISTS
	kz_step Kerozene_Sink, 80
	kz_step Kerozene_Rise, 110
	kz_step Kerozene_Strike, 120, KZ_FISTS
	kz_step Kerozene_Look, 0, 0
	; the last one
.last:
	kz_step Kerozene_Raise, 50, KZ_FISTS
	kz_step Kerozene_Strike, 50, KZ_FISTS
	kz_step Kerozene_DropBall, 30
	kz_step Kerozene_Glow, 0, 1
.fire_5:
	kz_step Kerozene_RiseHigh, 25
	kz_step Kerozene_DropFire, 180
	kz_step Kerozene_Lower, 120
	kz_step Kerozene_IfBall, 1, .fire_5
	kz_step Kerozene_GoOn, 1, .last

; ---------------------------------------------------------------------------
; Every frame

Dkc2_Kerozene::
	call Kerozene_SetUpScreen
	ld hl, wKzVarsEnd
	ld e, wKzFightEnd - wKzVarsEnd
	xor a
.next_byte:
	ld [hli], a
	dec e
	jr nz, .next_byte
	ld [wKzGlows], a
	inc a
	ld [wKzMerlons], a
	ld [wKzMerlons + 1], a
	set_word OBJ_X, KZ_X
	set_word OBJ_Y, KZ_BELOW
	set_byte KZ_JAW, JAW_FRONT
	ld de, Kerozene_Pattern
	call Kerozene_EnterStep
	set_state Dkc2_KerozeneFights
	; the picture is there before anything can be seen
	call Kerozene_Show
	push bc
	ld b, KZ_FIRST_FRAMES
.next_frame:
	push bc
	call Kerozene_UpdateScreen
.wait_vblank:
	ldh a, [rLY]
	cp 144
	jr c, .wait_vblank
.wait_picture:
	ldh a, [rLY]
	cp 144
	jr nc, .wait_picture
	pop bc
	dec b
	jr nz, .next_frame
	pop bc
	call Kerozene_StartScene
	call Kerozene_LeadKong
	ld a, [wKzScene]
	or a
	call z, Kerozene_SpawnBarrel
	jp NextObject

; who comes alone walks into a barrel with the other Kong
Kerozene_SpawnBarrel:
	ld a, [wKongs]
	bit 1, a
	ret nz
	push bc
	call AllocObject
	ld hl, ObjInit_DKBarrel_2
	ld a, BANK(ObjInit_DKBarrel_2)
	call Dkc2_InitFromBank
	set_word OBJ_X, 160
	set_word OBJ_Y, 145
	pop bc
	ret

; PlayerKong_UpdateBossRoomSpawns: at the beginning the Kong goes to the middle.
; Kerozene_KongWalks runs in the place of his routine.
Kerozene_LeadKong:
	ld a, [wKzScene]
	or a
	jr nz, .wrap
	ld hl, wKzWalk
	ld a, [hl]
	cp KZ_WALK_TIME
	ret nc
	inc [hl]
.wrap:
	ld hl, wPlayer + OBJ_BANK
	ld de, wKzKong
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hl]
	ld [de], a
	ld a, HIGH(Kerozene_KongWalks)
	ld [hld], a
	ld a, LOW(Kerozene_KongWalks)
	ld [hld], a
	ld [hl], BANK(Kerozene_KongWalks)
	ret

; bc = 0
Kerozene_KongWalks::
	ld hl, wKzKong
	ld de, wPlayer + OBJ_BANK
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hli]
	ld [de], a
	inc e
	ld a, [hl]
	ld [de], a
	ldh a, [hJoyPressed]
	ld [wKzPressed], a
	ld a, [wKzScene]
	or a
	jr nz, .stand
	ld hl, wPlayer + OBJ_X + 1
	ld a, [hld]
	or a
	ld a, $20 ; left
	jr nz, .got_buttons
	ld a, [hl]
	cp KZ_WALK_X + 1
	ld a, $20
	jr nc, .got_buttons
.stand:
	xor a
.got_buttons:
	ldh [hJoyHeld], a
	xor a
	ldh [hJoyPressed], a
	jp RunObjects

Dkc2_KerozeneFights::
	; the view stays as high as it is
	ld hl, hCameraY
	ld a, KZ_CAMERA_Y
	ld [hli], a
	ld [hl], 0
	call Kerozene_LeadKong
	ld a, [wKzScene]
	or a
	jp nz, NextObject
	call Kerozene_RunPattern
	call Kerozene_Move
	call Kerozene_MoveHead
	ld e, 0
	call Kerozene_MoveFist
	ld e, 1
	call Kerozene_MoveFist
	call Kerozene_Show
	jp NextObject

Kerozene_RunPattern:
	field KZ_LAST
	ld a, [hl]
	or a
	ret nz
	field KZ_WAIT
	ld a, [hl]
	or a
	jr z, .run
	dec [hl]
	ret

.run:
	field KZ_STEP
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, [hli]
	ld d, [hl]
	ld e, a
	; roaring he does not breathe fire
	field KZ_JAW
	ld a, [hl]
	cp JAW_ROARS
	jr nz, .call
	ld a, e
	cp LOW(Kerozene_Breathe)
	ret nz
	ld a, d
	cp HIGH(Kerozene_Breathe)
	ret nz
	jr Kerozene_NextStep

.call:
	call .step
	ret nc
Kerozene_NextStep:
	field KZ_STEP
	ld a, [hli]
	ld h, [hl]
	ld l, a
	inc hl
	inc hl
	ld a, [hli]
	inc hl
	inc hl
	ld d, h
	ld e, l
	field KZ_WAIT
	ld [hl], a
Kerozene_EnterStep: ; de
	field KZ_STEP
	ld a, e
	ld [hli], a
	ld [hl], d
	set_byte KZ_NEW, 1
	ret

Kerozene_RunPattern.step:
	push de
	field KZ_NEW
	ld a, [hl]
	ld [hl], 0
	or a
	ret

; de = number of the step
Kerozene_GetArg:
	field KZ_STEP
	ld a, [hli]
	ld h, [hl]
	ld l, a
	inc hl
	inc hl
	inc hl
	ld a, [hli]
	ld d, [hl]
	ld e, a
	ret

; ---- steps

Kerozene_GoOn:
	call Kerozene_GetArg
	call Kerozene_EnterStep
	or a
	ret

Kerozene_IfNoKleever:
	ld a, [wKzKleevers]
	or a
	jr z, Kerozene_GoOn
	scf
	ret

Kerozene_IfBall:
	push bc
	call Kerozene_FindBall
	pop bc
	jr z, Kerozene_GoOn
	scf
	ret

FOR N, 4, 11, 2
Kerozene_IfHitsBelow{d:N}:
	ld a, [wKzHits]
	cp N
	jr c, Kerozene_GoOn
	scf
	ret
ENDR

Kerozene_Look:
	call Kerozene_GetArg
	field KZ_LOOKS
	ld [hl], e
	ld a, e
	or a
	scf
	ret nz
	; to the front again
	field KZ_JAW
	ld a, [hl]
	ld e, JAW_BACK_LEFT
	cp JAW_LEFT
	jr z, .turn
	ld e, JAW_BACK_RIGHT
	cp JAW_RIGHT
.turn:
	call z, Kerozene_SetJaw
	scf
	ret

Kerozene_Glow:
	call Kerozene_GetArg
	ld a, e
	ld [wKzGlows], a
	scf
	ret

MACRO kz_move ; speed, how he slows down, from which Y on
	dw \1, \2, \3
ENDM

Kerozene_Rise:
	ld de, .move
	jr Kerozene_Travel
.move:
	kz_move -$0180, $10, KZ_BELOW / 2 - $26

Kerozene_Sink:
	ld de, .move
	jr Kerozene_Travel
.move:
	kz_move $0280, $20, KZ_BELOW

; for the ball of fire, and down again. View: 10 lines, 24 on the GBA, where his arms stretch.
Kerozene_RiseHigh:
	ld de, .move
	jr Kerozene_Travel
.move:
	kz_move -$0180, $30, KZ_REST_Y - 4

Kerozene_Lower:
	ld de, .move
	jr Kerozene_Travel
.move:
	kz_move $0080, $08, KZ_REST_Y - 4

; the pattern goes on when he is there
Kerozene_Travel:
	call nz, Kerozene_StartMove
	field KZ_MOVES
	ld a, [hl]
	or a
	ret nz
	scf
	ret

; de = kz_move
Kerozene_StartMove:
	push de
	field OBJ_YVEL
	call .copy_word
	pop de
	field OBJ_TARGET_YVEL
	call .copy_word
	field OBJ_YACCEL
	call .copy_word
	field KZ_LIMIT
	call .copy_word
	set_byte KZ_MOVES, 1
	ret

.copy_word:
	ld a, [de]
	inc de
	ld [hli], a
	ld a, [de]
	inc de
	ld [hl], a
	ret

; number: which fists
Kerozene_Strike:
	jr z, .go_on
	call Kerozene_GetArg
	ld d, FIST_STRIKES
	call Kerozene_SetFists
	or a
	ret

.go_on:
	call Kerozene_GetArg
	ld d, FIST_LIES
	call Kerozene_AreFists
	jr z, .down
	or a
	ret

.down:
	; the wall shakes, and everybody on it
	call Kerozene_StunPlayer
	call Kerozene_GetArg
	ld a, e
	cp KZ_FISTS
	ld a, $20
	jr nz, .got_time
	add a, a
.got_time:
	ld [wKzShake], a
	kz_sound KUDGEL_LANDS
	kz_sound BURST
	scf
	ret

Kerozene_Raise:
	jr z, .go_on
	call Kerozene_GetArg
	ld d, FIST_RISES
	call Kerozene_SetFists
	or a
	ret

.go_on:
	call Kerozene_GetArg
	ld d, FIST_UP
	call Kerozene_AreFists
	scf
	ret z
	ccf
	ret

; the fists of e get state d
Kerozene_SetFists:
	ld hl, wKzFist
	bit 0, e
	call nz, .set
	inc hl
	bit 1, e
	ret z
.set:
	ld [hl], d
	inc hl
	inc hl
	ld [hl], 0 ; wKzFistTime
	dec hl
	dec hl
	ret

; zero flag = the fists of e have state d
Kerozene_AreFists:
	ld hl, wKzFist
	bit 0, e
	jr z, .second
	ld a, [hl]
	cp d
	ret nz
.second:
	inc hl
	bit 1, e
	ret z
	ld a, [hl]
	cp d
	ret

Kerozene_CallKleevers:
	ld de, FIST_CALLS << 8 | KZ_FISTS
	jr Kerozene_BothFists

Kerozene_FistsBack:
	ld de, FIST_BACK << 8 | KZ_FISTS
Kerozene_BothFists:
	call Kerozene_SetFists
	scf
	ret

; ---- hits on his head, by a cannonball

Dkc2_TouchKerozene::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	jr nz, .object
	rst_farcall HurtPlayer
	ret

.object:
	call Kerozene_BounceBall
	ret nz
	field KZ_LAST
	ld a, [hl]
	or a
	ret nz
	ld a, OBJGFX_SFX_KROW_HIT
	ld [wSFXQueue + 1], a
	kz_sound CALL
	ld hl, wKzHits
	inc [hl]
	ld a, [hl]
	cp KZ_DEFEATED
	ld e, JAW_ROARS
	jp c, Kerozene_SetJaw
	; his end
	set_byte KZ_LAST, 1
	set_byte OBJ_COLLISION, 0
	xor a
	ld [wKzGlows], a
	ld de, FIST_GRIPS << 8 | KZ_FISTS
	call Kerozene_SetFists
	ld de, .move
	call Kerozene_StartMove
	ld e, JAW_HURT
	jp Kerozene_SetJaw

.move:
	kz_move -$0180, $18, KZ_BELOW

; ---- up and down

Kerozene_Move:
	field KZ_MOVES
	ld a, [hl]
	or a
	ret z
	call ApplyVelocity
	; past the line? Then he slows down
	field KZ_LIMIT
	ld a, [hli]
	ld d, [hl]
	ld e, a
	field OBJ_Y
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	ld d, a
	field OBJ_YVEL + 1
	xor [hl]
	rlca
	jr c, .go_on ; not yet
	set_word OBJ_TARGET_YVEL, 0
.go_on:
	call UpdateVelocity
	field OBJ_YVEL
	ld a, [hli]
	or [hl]
	ret nz
	field KZ_MOVES
	ld [hl], a
	field KZ_LAST
	ld a, [hl]
	or a
	ret z
	inc [hl]
	dec a
	jr nz, .gone
	; up a little, now down for good
	ld de, Kerozene_Sink.move
	jp Kerozene_StartMove

.gone:
	push bc
	rst_farcall Dkc2_SpawnKudgelPrize
	pop bc
	ret

; ---------------------------------------------------------------------------
; His head

; state e from its start
Kerozene_SetJaw:
	field KZ_JAWTIME
	xor a
	ld [hli], a
	ld [hl], e
	ret

; a = the picture
Kerozene_MoveHead:
	field KZ_JAWTIME
	ld e, [hl]
	inc [hl]
	inc l
	ld a, [hl] ; KZ_JAW
	add a, a
	kz_entry .states
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, e ; the frame
	call .jump
	ld [wKzPictures + KZ_HEAD], a
	ret

.jump:
	jp hl

.states:
	dw .left, .front, .right, .turn_left, .turn_right, .back_left, .back_right
	dw Kerozene_Fires, Kerozene_Fires, Kerozene_Fires, .roars, .hurt, .beaten

.left:
	ld a, [wPlayer + OBJ_X]
	cp KZ_X - 37
	ld e, JAW_BACK_LEFT
	call nc, .turn
	ld a, KZF_0_0
	ret

.right:
	ld a, [wPlayer + OBJ_X]
	cp KZ_X + 38
	ld e, JAW_BACK_RIGHT
	call c, .turn
	ld a, KZF_0_6
	ret

.front:
	ld a, [wPlayer + OBJ_X]
	cp KZ_X - 37
	ld e, JAW_TURN_LEFT
	call c, .turn
	ld a, [wPlayer + OBJ_X]
	cp KZ_X + 38
	ld e, JAW_TURN_RIGHT
	call nc, .turn
	ld a, KZF_0_3
	ret

.turn:
	field KZ_LOOKS
	ld a, [hl]
	or a
	jp nz, Kerozene_SetJaw
	ret

; 4 pictures of 5 frames
.turn_left:
	ld de, JAW_LEFT << 8 | KZF_0_3
	jr .turns_down

.back_right:
	ld de, JAW_FRONT << 8 | KZF_0_6
.turns_down:
	call .turn_time
	cpl
	inc a
	add a, e
	ret

.turn_right:
	ld de, JAW_RIGHT << 8 | KZF_0_3
	jr .turns_up

.back_left:
	ld de, JAW_FRONT << 8 | KZF_0_0
.turns_up:
	call .turn_time
	add a, e
	ret

; a = picture 0-3 for frame a; the state d comes after them
.turn_time:
	cp 4 * 5 - 1
	jr c, .fifth
	push af
	push de
	ld e, d
	call Kerozene_SetJaw
	pop de
	pop af
.fifth:
	ld h, -1
.divide:
	inc h
	sub 5
	jr nc, .divide
	ld a, h
	ret

; opens his mouth and shuts it, twice
.roars:
	cp 29 * 5 - 1
	jr c, .roaring
	push af
	ld e, JAW_FRONT
	call Kerozene_SetJaw
	pop af
.roaring:
	cp 14 * 5
	jr c, .first
	sub 14 * 5
.first:
	call .fifth
	cp 8
	jr c, .open
	cpl
	add a, 15 ; 8 is 6 again
.open:
	or a
	jr z, .shut
	add a, KZF_1_1 - 1
	ret

.shut:
	ld a, KZF_0_3
	ret

.hurt:
	cp 8 * 5 - 1
	jr c, .first
	ld e, JAW_BEATEN
	call Kerozene_SetJaw
.beaten:
	ld a, KZF_1_7
	ret

; ---- fire

; From one side to the other: a breath to each side and one to the front. The
; number: 1 begins on the player's side, 0 where the last one ended.
Kerozene_Breathe:
	jr z, .go_on
	call Kerozene_GetArg
	ld a, e
	or a
	jr z, .back
	ld a, [wPlayer + OBJ_X]
	cp KZ_X
	ld a, 1
	jr c, .got_way
	ld a, -1
	jr .got_way

.back:
	field KZ_SWEEP
	xor a
	sub [hl]
.got_way:
	field KZ_SWEEP
	ld [hld], a
	dec a
	ld a, JAW_LEFT
	jr z, .got_side
	ld a, JAW_RIGHT
.got_side:
	ld [hl], a ; KZ_SIDE
	set_byte KZ_FIRES, 0
.go_on:
	field KZ_SIDE
	ld d, [hl]
	field KZ_JAW
	ld a, [hl]
	cp JAW_RIGHT + 1
	jr nc, .not_yet ; is turning or breathing
	cp d
	jr nz, .turn
	field KZ_FIRES
	ld a, [hl]
	or a
	jr nz, .next_side
	inc [hl]
	ld a, d
	add a, JAW_FIRE_LEFT
	ld e, a
	call Kerozene_SetJaw
	; the last side? Then this step is over
	field KZ_SIDE
	ld a, [hli]
	add a, [hl]
	cp JAW_RIGHT + 1
	jr nc, .last
.not_yet:
	or a
	ret

.last:
	scf
	ret

.next_side:
	ld [hl], 0
	field KZ_SWEEP
	ld a, [hld]
	add a, [hl]
	ld [hl], a
	or a
	ret

; from side a towards side d
.turn:
	ld e, JAW_BACK_LEFT
	cp JAW_LEFT
	jr z, .got_turn
	ld e, JAW_BACK_RIGHT
	cp JAW_RIGHT
	jr z, .got_turn
	ld e, JAW_TURN_LEFT
	ld a, d
	cp JAW_LEFT
	jr z, .got_turn
	ld e, JAW_TURN_RIGHT
.got_turn:
	call Kerozene_SetJaw
	or a
	ret

DEF KZ_BREATH_TIME EQU 42 ; 31 pictures at $c0
DEF KZ_FLAMES_AT   EQU 13
ASSERT KZF_0_0 == 0 && KZF_0_3 == 3 && KZF_0_6 == 6

; JAW_FIRE_*, frame a. a = the picture
Kerozene_Fires:
	or a
	jr z, .start
	cp KZ_FLAMES_AT
	jr z, .flames
	cp KZ_BREATH_TIME
	jr c, .show
	field KZ_JAW
	ld a, [hl]
	sub JAW_FIRE_LEFT
	ld e, a
	call Kerozene_SetJaw
	ld a, e
	jr .got_side

.start:
	kz_sound FIRE
	; what comes out of his mouth
	field KZ_JAW
	ld a, [hl]
	push bc
	push af
	field OBJ_Y
	ld a, [hl]
	add a, 12
	ld e, a
	ld d, KZ_X
	ld hl, ObjInit_KerozeneBreath
	call Kerozene_Spawn
	pop de ; d = JAW_FIRE_*
	jr c, .no_breath
	ld a, d
	cp JAW_FIRE_FRONT
	jr z, .no_breath
	push af
	ld de, Anim_Dkc2_KerozeneBreath_Side
	call KZ_SetAnim
	pop af
	jr c, .no_breath ; to the left
	field OBJ_OAM_ATTR
	set 5, [hl]
.no_breath:
	pop bc
	jr .show

.flames:
	kz_sound BURST
	field KZ_JAW
	ld a, [hl]
	ld de, (KZ_X - 30) << 8 | (KZ_X - 50)
	cp JAW_FIRE_FRONT
	jr c, .got_places
	ld de, (KZ_X - 10) << 8 | (KZ_X + 10)
	jr z, .got_places
	ld de, (KZ_X + 30) << 8 | (KZ_X + 50)
.got_places:
	push de
	call Kerozene_SpawnFlame
	pop de
	ld d, e
	call Kerozene_SpawnFlame
.show:
	field KZ_JAW
	ld a, [hl]
	sub JAW_FIRE_LEFT
.got_side:
	ld e, a
	add a, a
	add a, e
	ret

; A new object bc: initialiser list hl at (d, e). carry = there is no slot.
Kerozene_Spawn:
	ld a, [wObjectFreeCount]
	or a
	scf
	ret z
	push de
	push hl
	call AllocObject
	pop hl
	call InitObject
	pop de
	field OBJ_X
	ld a, d
	ld [hli], a
	ld [hl], 0
	field OBJ_Y
	ld a, e
	ld [hli], a
	ld [hl], 0
	or a
	ret

; at X = d. Keeps bc.
Kerozene_SpawnFlame:
	push bc
	ld e, KZ_FIRE
	ld hl, ObjInit_KerozeneFlame
	call Kerozene_Spawn
	pop bc
	ret

ObjInit_KerozeneBreath:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KerozeneFire
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_PALETTE, PAL_DKC2_ORANGE
	obj_word OBJ_ANIM, Anim_Dkc2_KerozeneBreath_Middle
	obj_byte D2_TIMER, 15 * 3 - 1
	obj_end

; Stays where it is, 36 frames (32 on the GBA; view: 96 for those of the ball of
; fire, which burn longer than a jump lasts and reach further than can be seen)
ObjInit_KerozeneFlame:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KerozeneFire
	obj_touch Dkc2_TouchKerozeneFire
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, HITBOX_DKC2_KEROZENEFLAME
	obj_byte OBJ_PALETTE, PAL_DKC2_ORANGE
	obj_word OBJ_ANIM, Anim_Dkc2_KerozeneFlame_Burn
	obj_byte D2_TIMER, 12 * 3 - 1
	obj_end

Dkc2_KerozeneFire::
	call KZ_Timer
	jr nz, .draw
	call DeleteObject
	jp NextObject

.draw:
	; what is left of it on the ground harms nobody
	ld a, [hl]
	cp 8
	jr nc, .show
	set_byte OBJ_COLLISION, 0
.show:
	call AnimateObject
	jp NextObject

Dkc2_TouchKerozeneFire::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	ret nz
	rst_farcall HurtPlayer
	ret

; the ball of fire
Kerozene_DropFire:
	kz_sound FIRE
	push bc
	field OBJ_Y
	ld a, [hl]
	add a, 14
	ld e, a
	ld d, KZ_X
	ld hl, ObjInit_KerozeneFireball
	call Kerozene_Spawn
	pop bc
	scf
	ret

ObjInit_KerozeneFireball:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KerozeneFireball
	obj_touch Dkc2_TouchKerozeneFire
	obj_byte OBJ_COLLISION, $04
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, OBJGFX_KLEEVERFIRE_BOX
	obj_byte OBJ_PALETTE, OBJGFX_KLEEVERFIRE_PAL
	obj_word OBJ_ANIM, OBJGFX_KLEEVERFIRE_FLY
	obj_word OBJ_YACCEL, $0020
	obj_word OBJ_TARGET_YVEL, $0300
	obj_end

Dkc2_KerozeneFireball::
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_Y
	ld a, [hl]
	cp KZ_FIRE
	jr c, .draw
	kz_sound BURST
	set_byte OBJ_COLLISION, 0
	set_byte D2_TIMER, 0
	field OBJ_FLAGS
	res 4, [hl]
	set_state Dkc2_KerozeneFireSpreads
	jp NextObject

.draw:
	call AnimateObject
	jp NextObject

; two flames more every 8 frames, further and further out
Dkc2_KerozeneFireSpreads::
	field D2_TIMER
	ld a, [hl]
	inc [hl]
	cp 30
	jr nc, .over
	ld e, a
	and $07
	jp nz, NextObject
	ld a, e
	add a, a
	add a, a
	ld e, a
	add a, KZ_X
	ld d, a
	push de
	call Kerozene_SpawnFlame
	pop de
	ld a, e
	or a
	jp z, NextObject
	ld a, KZ_X
	sub e
	ld d, a
	call Kerozene_SpawnFlame
	jp NextObject

.over:
	call DeleteObject
	jp NextObject

; ---------------------------------------------------------------------------
; His fists

; e = 0 for the left one, 1 for the right one. bc, the head, is kept.
Kerozene_MoveFist:
	fist wKzFistTime
	ld a, [hl]
	inc [hl]
	push af
	fist wKzFist
	ld a, [hl]
	add a, a
	kz_entry .states
	ld a, [hli]
	ld h, [hl]
	ld l, a
	pop af ; the frame
	jp hl

.states:
	dw .up, .strikes, .lies, .rises, .calls, .throws, .out, .back, .grips

.up:
	ld a, KZH_HAND_0_0
.set_picture:
	fist wKzFistPic
	ld [hl], a
	ret

; It hurts when he comes down after the ball of fire.
.lies:
	ld a, KZH_HAND_0_6
	call .set_picture
	field KZ_MOVES
	ld a, [hl]
	or a
	ret z
	field OBJ_YVEL + 1
	bit 7, [hl]
	ret nz
	jp Kerozene_FistHurts

.out:
	ld a, KZH_HAND_1_6
	jr .set_picture

; 6 pictures of 4 frames
.strikes:
	srl a
	srl a
	inc a
	cp 6
	call z, .lies_now
	call .set_picture ; KZH_HAND_0_n
	cp 4
	ret c
	; the outer merlon breaks
	fist wKzMerlons
	ld a, [hl]
	ld [hl], 0
	or a
	call nz, Kerozene_BreakMerlon
	jp Kerozene_FistHurts

.lies_now:
	ld d, FIST_LIES
; the fist's state is d from now on. Keeps a.
.next_state:
	push af
	ld a, d
	fist wKzFist
	ld [hl], a
	pop af
	ret

.rises:
	srl a
	srl a
	cpl
	add a, 5 + 1
	ld d, FIST_UP
	call z, .next_state
	call .set_picture
	jp Kerozene_FistHurts

.calls:
	or a
	call z, Kerozene_NewKleever
	ld a, KZH_HAND_0_6
	jr .set_picture

; its Kleever says when it is caught; three pictures in 8 frames
.throws:
	ld h, a
	add a, a
	add a, h
	srl a
	srl a
	srl a
	cp .throw_end - .throw - 1
	ld d, FIST_OUT
	call nc, .next_state
	kz_entry .throw
	ld a, [hl]
	add a, KZH_HAND_1_0
	jp .set_picture

.throw:
	db 2, 2, 2, 2, 1, 1, 1, 1, 0, 0, 0, 0, 1, 2, 3, 4, 5, 6
.throw_end:

.back:
	srl a
	srl a
	cp .back_end - .back_pictures - 1
	call nc, .lies_now
	kz_entry .back_pictures
	ld a, [hl]
	jp .set_picture

.back_pictures:
	db KZH_HAND_1_6, KZH_HAND_1_5, KZH_HAND_1_5, KZH_HAND_1_4, KZH_HAND_1_4, KZH_HAND_1_3, KZH_HAND_0_6
.back_end:

; claws at the wall: 4 pictures of 8 frames
.grips:
	srl a
	srl a
	srl a
	cp 3
	jr c, .gripping
	ld a, 3 * 8
	fist wKzFistTime
	ld [hl], a
	ld a, 3
.gripping:
	add a, KZH_HAND_2_1
	jp .set_picture

; Fist e hurts the player where it is just now. Keeps bc.
Kerozene_FistHurts:
	fist wKzFistPic
	ld a, [hl]
	cp KZH_HAND_1_0
	ret nc
	kz_entry .places
	; X, from the middle of the box: the left one is the mirror image
	ld d, [hl]
	bit 0, e
	jr nz, .right
	ld a, KZ_LEFT_X - 7
	sub d
	jr .got_x

.right:
	ld a, KZ_RIGHT_X + 7
	add a, d
.got_x:
	ld d, a
	ld a, [wPlayer + OBJ_X]
	sub d
	jr nc, .positive
	cpl
	inc a
.positive:
	cp 15 + 7
	ret nc
	; who is above its middle is not under it
	ld de, .places_y - .places
	add hl, de
	ld a, [wPlayer + OBJ_Y]
	sub 10 ; middle of the Kong
	sub [hl]
	ret c
	cp 19 + 10
	ret nc
	rst_farcall HurtPlayer
	ret

; by picture, KZH_HAND_0_*
.places:
	db -12, -9, -6, 0, 1, 0, 0
.places_y:
	db KZ_HANDS_Y + 9 - 68, KZ_HANDS_Y + 9 - 68, KZ_HANDS_Y + 9 - 60, KZ_HANDS_Y + 9 - 48
	db KZ_HANDS_Y + 9 - 33, KZ_HANDS_Y + 9 - 14, KZ_HANDS_Y + 9 + 6

; ---- the fists make the wall shake

; Who stands on the ground cannot move for a while, and what he carries breaks.
Kerozene_StunPlayer:
	ld a, [wPlayer + OBJ_CONTACT]
	rrca
	ret nc
	push bc
	ld a, [wPlayer + PLAYER_HOLD_KIND]
	cp $01
	jr nz, .no_ball
	ld hl, wPlayer + PLAYER_HELD_OBJECT
	ld a, [hli]
	ld b, [hl]
	ld c, a
	call Kerozene_ThrowOff
.no_ball:
	ld a, KZ_STUN_TIME
	ld [wKrowEggs], a ; wStunTime
	ld bc, 0
	rst_farcall Player_SetStunned
	pop bc
	ret

; stone flies off to the side of the fist e. Keeps bc and e.
Kerozene_BreakMerlon:
	push bc
	push de
	ld a, e
	or a
	ld de, 29 << 8 | 146
	jr z, .got_place
	ld de, 219 << 8 | 145
.got_place:
	ld hl, ObjInit_KerozeneMerlon
	call Kerozene_Spawn
	jr c, .done
	pop de
	push de
	bit 0, e
	jr z, .done
	ld de, $0200
	call KZ_SetXVel
	field OBJ_OAM_ATTR
	set 5, [hl]
.done:
	pop de
	pop bc
	ret

; GBA: StrongholdStatue_StateBurst
ObjInit_KerozeneMerlon:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KerozeneFliesOff
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_PALETTE, PAL_DKC2_STONE
	obj_word OBJ_ANIM, Anim_Dkc2_KerozeneMerlon_Fly
	obj_word OBJ_XVEL, -$0200
	obj_word OBJ_TARGET_XVEL, -$0200
	obj_word OBJ_YVEL, -$0200
	obj_word OBJ_TARGET_YVEL, $0800
	obj_word OBJ_YACCEL, $0018
	obj_end

; What falls until it is out of sight
Dkc2_KerozeneFliesOff::
	call UpdateVelocity
	call ApplyVelocity
	call AnimateObject
	call Kerozene_IsGone
	call nc, DeleteObject
	jp NextObject

; carry = bc is not below what can be seen
Kerozene_IsGone:
	field OBJ_Y
	ld a, [hli]
	sub LOW(KZ_CAMERA_Y + 144 + 48)
	ld a, [hl]
	sbc a, HIGH(KZ_CAMERA_Y + 144 + 48)
	rlca
	ret

; ---------------------------------------------------------------------------
; Cannonballs

; One falls from the top of the room unless there is one.
Kerozene_DropBall:
	push bc
	call Kerozene_FindBall
	jr z, .done
	call Random
	and $7f
	cp 126
	jr c, .got_x
	sub 64
.got_x:
	add a, 60
	ld d, a
	ld e, 0
	ld hl, ObjInit_KerozeneBall
	call Kerozene_Spawn
.done:
	pop bc
	scf
	ret

ObjInit_KerozeneBall:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KleeverBall
	obj_touch Dkc2_TouchPickUp
	obj_byte OBJ_COLLISION, $08
	obj_byte OBJ_LAYER, $02
	obj_byte OBJ_HITBOX, HITBOX_DKC2_CRATE
	obj_word OBJ_YACCEL, $0028 SCALED
	obj_word OBJ_TARGET_YVEL, $07ff
	obj_byte D2_THROW, THROW_CANNONBALL
	obj_word OBJ_ANIM, OBJGFX_CANNONBALL_ANIM
	obj_byte OBJ_PALETTE, OBJGFX_CANNONBALL_PAL
	obj_end

; zero flag = there is a cannonball, in slot bc
Kerozene_FindBall:
	ld bc, OBJ_SIZE * 2
.next_slot:
	field OBJ_FLAGS
	bit 0, [hl]
	jr z, .no
	field D2_THROW
	ld a, [hli]
	cp THROW_CANNONBALL
	jr nz, .no
	ld a, [hli] ; D2_TOUCH
	cp LOW(Dkc2_TouchPickUp)
	jr nz, .no
	ld a, [hli]
	cp HIGH(Dkc2_TouchPickUp)
	jr nz, .no
	ld a, [hl]
	cp BANK(Dkc2_TouchPickUp)
	jr nz, .no
	; one that has rolled out of the room is lost, and he drops another
	field OBJ_X
	ld a, [hli]
	ld e, a
	ld a, [hl]
	or a
	jr nz, .lost
	ld a, e
	sub KZ_BALL_LEFT
	cp KZ_BALL_RIGHT - KZ_BALL_LEFT
	jr nc, .lost
	xor a
	ret

.lost:
	call Kerozene_ThrowOff
.no:
	ld hl, OBJ_SIZE
	add hl, bc
	ld b, h
	ld c, l
	ld a, b
	cp HIGH(OBJ_SIZE * 32)
	jr nz, .next_slot
	or a
	ret ; not zero

; all there are break
Kerozene_BreakBalls:
	push bc
	call Kerozene_FindBall
	call z, Kerozene_ThrowOff
	pop bc
	scf
	ret

; As Kleever_BounceBall: zero flag = what has hit him is a cannonball. It flies
; off, also out of the player's hands.
Kerozene_BounceBall:
	ld hl, hContactObject
	push bc
	ld a, [hli]
	ld b, [hl]
	ld c, a
	field D2_THROW
	ld a, [hl]
	cp THROW_CANNONBALL
	jr nz, .done
	field OBJ_KIND
	ld a, [hl]
	cp KIND_THROWABLE
	jr nz, .done
	call Kerozene_ThrowOff
	; to the side it came from
	pop de
	push de
	ld hl, wObjects + OBJ_X
	add hl, de
	ld e, [hl]
	field OBJ_X
	ld a, [hl]
	cp e
	ld de, $0100
	jr nc, .got_side
	ld de, -$0100
.got_side:
	call KZ_SetXVel
	xor a
.done:
	pop bc
	ret

; ball bc, also out of the player's hands
Kerozene_ThrowOff:
	rst_farcall Dkc2_LeaveHands
	ld hl, .init
	jp ApplyObjInit

.init:
	obj_handler Dkc2_KerozeneFliesOff
	obj_byte OBJ_COLLISION, $00
	obj_byte OBJ_KIND, $00
	obj_byte D2_THROW, $00
	obj_word OBJ_YVEL, -$0200
	obj_word OBJ_TARGET_YVEL, $0400
	obj_word OBJ_YACCEL, $0028
	obj_end

; ---------------------------------------------------------------------------
; Kleevers

; one from above for the fist e. Keeps bc and e.
Kerozene_NewKleever:
	push bc
	push de
	ld a, e
	or a
	ld de, (KZ_LEFT_X + 8) << 8
	jr z, .got_place
	ld de, (KZ_RIGHT_X - 8) << 8
.got_place:
	ld hl, ObjInit_KerozeneKleever
	call Kerozene_Spawn
	pop de
	jr c, .done
	field KK_FIST
	ld [hl], e
	ld hl, wKzKleevers
	inc [hl]
	bit 0, e
	jr z, .done
	; the right one looks to the other side
	field OBJ_OAM_ATTR
	set 5, [hl]
.done:
	pop bc
	ret

ObjInit_KerozeneKleever:
	obj_byte OBJ_FLAGS, $11
	obj_handler Dkc2_KerozeneKleever
	obj_touch Dkc2_TouchKerozeneKleever
	obj_byte OBJ_LAYER, $01
	obj_byte OBJ_HITBOX, OBJGFX_KLEEVER_BOXES + 5
	obj_byte OBJ_PALETTE, OBJGFX_KLEEVER_PAL
	obj_word OBJ_FRAME, OBJGFX_KLEEVER_FRAME
	obj_word KK_STATE, KzKleever_Falls
	obj_byte KK_NEW, 1
	obj_byte KK_PICTURE, 5
	obj_word OBJ_YVEL, $0100
	obj_word OBJ_TARGET_YVEL, $0300
	obj_word OBJ_YACCEL, $0018
	obj_end

Dkc2_KerozeneKleever::
	field KK_STATE
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call .run
	field OBJ_FLAGS
	bit 0, [hl]
	jp z, NextObject
	; its picture and box
	field KK_PICTURE
	ld a, [hl]
	push af
	add a, a
	kz_entry KzKleever_Pictures
	ld a, [hli]
	ld d, [hl]
	field OBJ_FRAME
	ld [hli], a
	ld [hl], d
	pop af
	kz_entry KzKleever_Boxes
	ld a, [hl]
	field OBJ_HITBOX
	ld [hl], a
	call KzKleever_DrawIfSeen
	jp NextObject

; State hl. Zero flag clear: this is its first frame.
.run:
	push hl
	field KK_NEW
	ld a, [hl]
	ld [hl], 0
	or a
	ret

KzKleever_Enter: ; de
	field KK_STATE
	ld a, e
	ld [hli], a
	ld [hl], d
	set_byte KK_NEW, 1
	xor a
	field KK_TIME
	ld [hli], a
	ld [hl], a
	ret

; KK_TIME += e / 256 pictures: a = the picture it is at
KzKleever_AddTime:
	field KK_TIME
	ld a, [hl]
	add a, e
	ld [hli], a
	ld a, [hl]
	adc a, $00
	ld [hl], a
	ret

KzKleever_Pictures:
	kleever_frames
DEF KK_OVER EQU (@ - KzKleever_Pictures) / 2
FOR I, 1, 8
	dw Frame_Dkc2_KleeverOver_Over_{d:I}
ENDR

KzKleever_Boxes:
FOR I, 14
	db OBJGFX_KLEEVER_BOXES + I
ENDR
	db OBJGFX_KLEEVER_BOXES + 13, OBJGFX_KLEEVER_BOXES + 13
	db OBJGFX_KLEEVER_BOXES + 5, OBJGFX_KLEEVER_BOXES + 5, OBJGFX_KLEEVER_BOXES + 5
FOR I, 1, 14, 2
	db HITBOX_DKC2_KLEEVEROVER_{d:I}
ENDR

; As Kleever_DrawIfSeen: the engine works on every sprite of an object, on the
; screen or not.
KzKleever_DrawIfSeen:
	field OBJ_X
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld de, 47
	add hl, de
	ldh a, [hCameraX]
	ld e, a
	ld a, l
	sub e
	ld l, a
	ld a, h
	sbc a, 0 ; the room is no wider than 256
	jr nz, .hide
	ld a, l
	cp 160 + 2 * 47
	jr nc, .hide
	field OBJ_FLAGS
	set 4, [hl]
	ret

.hide:
	field OBJ_FLAGS
	res 4, [hl]
	ret

; ---- hits

Dkc2_TouchKerozeneKleever::
	ld hl, hContactObject
	ld a, [hli]
	or [hl]
	jr nz, .object
	rst_farcall HurtPlayer
	ret

.object:
	call Kerozene_BounceBall
	ret nz
	ld hl, wKzHits
	inc [hl]
	ld hl, wKzKleevers
	dec [hl]
	ld a, OBJGFX_SFX_KROW_HIT
	ld [wSFXQueue + 1], a
	ld de, KzKleever_FallsOff
	jp KzKleever_Enter

KzKleever_FallsOff:
	jr z, .go_on
	set_byte OBJ_COLLISION, 0
	ld de, 0
	call KZ_SetXVel
	set_word OBJ_YVEL, -$0300
	set_word OBJ_TARGET_YVEL, $0480
	set_word OBJ_YACCEL, $0040
.go_on:
	call UpdateVelocity
	call ApplyVelocity
	call Kerozene_IsGone
	jp nc, DeleteObject
	ret

; ---- out of his fists

KzKleever_Falls:
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_Y + 1
	ld a, [hld]
	or a
	ret nz
	ld a, [hl]
	cp KZ_HANDS_Y - 28
	ret c
	; caught
	field KK_FIST
	ld e, [hl]
	ld a, FIST_THROWS
	fist wKzFist
	ld [hl], a
	xor a
	fist wKzFistTime
	ld [hl], a
	kz_sound SLASH
	ld de, KzKleever_Held
	jp KzKleever_Enter

KzKleever_Held:
	field KK_FIST
	ld e, [hl]
	fist wKzFist
	ld a, [hl]
	cp FIST_THROWS
	jr nz, .thrown
	fist wKzFistPic
	ld a, [hl]
	sub KZH_HAND_1_0
	ret c
	kz_entry .places
	; X, mirrored for the left one
	ld d, 0
	bit 0, e
	ld e, [hl]
	push hl
	jr nz, .right
	xor a
	sub e
	ld e, a
	ld hl, KZ_LEFT_X
	jr .got_fist

.right:
	ld hl, KZ_RIGHT_X
.got_fist:
	bit 7, e
	jr z, .positive
	dec d
.positive:
	add hl, de
	ld d, h
	ld e, l
	field OBJ_X
	ld [hl], e
	inc l
	ld [hl], d
	pop hl
	ld de, .places_y - .places
	add hl, de
	ld a, [hl]
	field OBJ_Y
	ld [hli], a
	ld [hl], 0
	ret

.places: ; GBA: gKerozeneKleeverX and Y
	db -32, -20, -7, 8, 36, 49, 55
.places_y:
	db KZ_HANDS_Y - 31, KZ_HANDS_Y - 28, KZ_HANDS_Y - 24, KZ_HANDS_Y - 24, KZ_HANDS_Y - 25, KZ_HANDS_Y - 31, KZ_HANDS_Y - 31

.thrown:
	ld de, KzKleever_Comes
	jp KzKleever_Enter

; From the side it was thrown to: the left one along the wall, the right one up
; in the air.
KzKleever_Comes:
	jr z, .go_on
	set_byte OBJ_COLLISION, $04
	set_word OBJ_XACCEL, $0018
	ld de, 0
	call KZ_SetXVel
	call KZ_SetYVel
	field OBJ_OAM_ATTR
	res 5, [hl]
	field KK_FIST
	ld a, [hl]
	or a
	jr nz, .right
	set_word OBJ_X, -30
	set_byte OBJ_Y, 142
	ld de, $0400
	jr .got_speed

.right:
	set_word OBJ_X, 270
	set_byte OBJ_Y, 45
	ld de, -$0400
.got_speed:
	call KZ_SetTargetXVel
.go_on:
	call UpdateVelocity
	call ApplyVelocity
	field KK_FIST
	ld a, [hl]
	or a
	field OBJ_X
	ld a, [hli]
	ld e, a
	ld d, [hl]
	jr nz, .from_right
	bit 7, d
	ret nz
	ld a, e
	cp 40
	ret c
	ld de, 0
	call KZ_SetXVel
	ld de, KzKleever_Hovers
	jp KzKleever_Enter

.from_right:
	ld a, d
	or a
	ret nz
	ld a, e
	cp 200
	ret nc
	set_byte KK_HOME, 200
	ld de, KzKleever_Patrols
	jp KzKleever_Enter

; ---- the left one: along the wall, with one stroke after the other

KzKleever_Hovers:
	jr z, .go_on
	set_word OBJ_XACCEL, $0008
	ld de, -$0200
	call KZ_SpeedBackward
	call KZ_SetTargetXVel
.go_on:
	call KzKleever_FacesPlayer
	ld de, KzKleever_Turns
	jp nz, KzKleever_Enter
	call UpdateVelocity
	call ApplyVelocity
	; $180
	field KK_TIME + 1
	inc [hl]
	ld e, $80
	call KzKleever_AddTime
	cp .pictures_end - .pictures
	jr nc, .over
	kz_entry .pictures
	ld a, [hl]
	field KK_PICTURE
	ld [hl], a
	ret

.over:
	; near enough, and room enough?
	field OBJ_OAM_ATTR
	bit 5, [hl]
	field OBJ_X
	ld a, [hl]
	jr nz, .to_right
	cp 80
	jr c, .again
	jr .near

.to_right:
	cp 161
	jr nc, .again
.near:
	ld e, a
	ld a, [wPlayer + OBJ_X]
	sub e
	jr nc, .positive
	cpl
	inc a
.positive:
	cp 120
	ld de, KzKleever_DrawsBack
	jp c, KzKleever_Enter
.again:
	ld de, KzKleever_Hovers
	jp KzKleever_Enter

.pictures: ; GBA: gAnim_Kleever_Thrown
	db 4, 4, 3, 3, 2, 2, 1, 1, 0, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15
	db 14, 14, 13, 13, 12, 12, 11, 11, 10, 10, 9, 9, 8, 8, 7, 7, 6, 6, 5, 5
.pictures_end:

; zero flag = it does. (It looks to the left without OAM bit 5.)
KzKleever_FacesPlayer:
	field OBJ_X
	ld a, [wPlayer + OBJ_X]
	sub [hl]
	inc l
	ld a, [wPlayer + OBJ_X + 1]
	sbc a, [hl]
	cpl
	rra
	rra
	field OBJ_OAM_ATTR
	xor [hl]
	and $20
	ret

; de, for one who looks to the left: made negative if it looks to the right
KZ_SpeedBackward:
	field OBJ_OAM_ATTR
	bit 5, [hl]
	ret z
	jp KZ_Negate

; Stops and turns round.
KzKleever_Turns:
	jr z, .go_on
	kz_sound SLASH
	set_word OBJ_XACCEL, $0020
	ld de, 0
	call KZ_SetTargetXVel
.go_on:
	call UpdateVelocity
	call ApplyVelocity
	field OBJ_XVEL
	ld a, [hli]
	or [hl]
	ret nz
	ld e, $60
	call KzKleever_AddTime
	cp 3
	jr c, .got_picture
	jr nz, .turned
	; from here on to the other side
	field KK_TIME
	ld a, [hl]
	cp $60
	ld a, 3
	jr nc, .turned
	field OBJ_OAM_ATTR
	ld a, [hl]
	xor $20
	ld [hl], a
	ld a, 3
.turned:
	ld e, a
	ld a, 5
	sub e
	jr c, .over
.got_picture:
	add a, 16
	field KK_PICTURE
	ld [hl], a
	ret

.over:
	ld de, KzKleever_Hovers
	jp KzKleever_Enter

KzKleever_DrawsBack:
	call ApplyVelocity
	ld e, $30
	call KzKleever_AddTime
	cp 5
	ld de, KzKleever_Dashes
	jp nc, KzKleever_Enter
	ld e, a
	ld a, 4
	sub e
	field KK_PICTURE
	ld [hl], a
	ret

KzKleever_Dashes:
	jr z, .go_on
	set_word OBJ_XACCEL, $0012
	ld de, -$0300
	call KZ_SpeedBackward
	call KZ_SetTargetXVel
	kz_sound SLASH
.go_on:
	call UpdateVelocity
	call ApplyVelocity
	ld e, $80
	call KzKleever_AddTime
	inc a
	cp 16 + 5
	ld de, KzKleever_SlowsDown
	jp nc, KzKleever_Enter
	cp 16
	jr c, .got_picture
	ld a, 15
.got_picture:
	field KK_PICTURE
	ld [hl], a
	ret

KzKleever_SlowsDown:
	jr z, .go_on
	set_word OBJ_XACCEL, $0020
	ld de, 0
	call KZ_SetTargetXVel
.go_on:
	call UpdateVelocity
	call ApplyVelocity
	ld e, $60
	call KzKleever_AddTime
	cp 10
	ld de, KzKleever_Hovers
	jp nc, KzKleever_Enter
	ld e, a
	ld a, 14
	sub e
	field KK_PICTURE
	ld [hl], a
	ret

; ---- the right one: from side to side above, until it is the last one; then to
; the player and back again

KzKleever_Patrols:
	jr z, .go_on
	field KK_HOME
	ld a, 240
	sub [hl]
	ld [hl], a
	ld d, a
	ld e, 45
	ld hl, $0200
	call KzKleever_FlyTo
.go_on:
	call KzKleever_Spins
	jr nz, .not_there
	ld de, KzKleever_Patrols
	call KzKleever_Enter
.not_there:
	ld a, [wKzKleevers]
	cp 2
	ret nc
	set_byte KK_HOME, KZ_X
	ld de, KzKleever_FliesBack
	jp KzKleever_Enter

KzKleever_FliesBack:
	jr z, .go_on
	field KK_HOME
	ld d, [hl]
	ld e, 45
	ld hl, $0250
	call KzKleever_FlyTo
.go_on:
	call KzKleever_Spins
	ret nz
	ld de, KzKleever_Chases
	jp KzKleever_Enter

KzKleever_Chases:
	jr z, .go_on
	ld a, [wPlayer + OBJ_X]
	ld d, a
	ld a, [wPlayer + OBJ_Y]
	ld e, a
	ld hl, $0250
	call KzKleever_FlyTo
.go_on:
	call KzKleever_Spins
	ret nz
	ld de, KzKleever_FliesBack
	jp KzKleever_Enter

; Flies on and turns over. Zero flag = it has passed the point it flies to.
KzKleever_Spins:
	call UpdateVelocity
	call ApplyVelocity
	; once round in 36 frames, 32 on the GBA
	field D2_TIMER
	ld a, [hl]
	inc a
	cp 2 * (.turn_end - .turn)
	jr c, .got_time
	xor a
.got_time:
	ld [hl], a
	srl a
	kz_entry .turn
	ld a, [hl]
	ld e, a
	and $1f
	field KK_PICTURE
	ld [hl], a
	field OBJ_OAM_ATTR
	ld a, [hl]
	and ~$20
	bit 7, e
	jr z, .got_side
	or $20
.got_side:
	ld [hl], a
	; the longer way counts
	field KK_WAY
	ld e, [hl]
	bit 2, e
	jr nz, .y
	field KK_TX
	ld a, [hl]
	field OBJ_X
	jr .compare

.y:
	srl e
	field KK_TY
	ld a, [hl]
	field OBJ_Y
.compare:
	; a = where to, [hl] = where, e bit 0 = the way is up the numbers
	sub [hl]
	ld d, a
	ld a, 0
	inc l
	sbc a, [hl]
	bit 0, e
	jr nz, .up
	; there when a >= 0
	bit 7, a
	ret

.up:
	; there when a < 0
	cpl
	bit 7, a
	ret

; bit 7 = turned to the other side
.turn:
	db 1, 3, 5, 7, 9, 11, 13, 15, KK_OVER + 6
	db $80 | (KK_OVER + 0), $80 | (KK_OVER + 1), $80 | (KK_OVER + 2), $80 | (KK_OVER + 3), $80 | (KK_OVER + 4), $80 | (KK_OVER + 5), $80 | (KK_OVER + 6)
	db $80 | 15, $80 | 13
.turn_end:

; From a standstill to (d, e), with speed hl along the longer way
KzKleever_FlyTo:
	push hl
	field KK_TX
	ld a, d
	ld [hli], a
	ld [hl], e
	ld de, 0
	call KZ_SetXVel
	call KZ_SetYVel
	set_word OBJ_XACCEL, $0008
	set_word OBJ_YACCEL, $0008
	; lengths of both ways: d and e, their directions: KK_WAY
	field KK_TX
	ld a, [hl]
	field OBJ_X
	call .length
	ld d, a
	ld a, 0
	rla
	xor 1
	push af
	field KK_TY
	ld a, [hl]
	field OBJ_Y
	call .length
	ld e, a
	pop hl ; h = bit 0
	ld a, h
	jr c, .up
	or $02
.up:
	ld h, a
	ld a, e
	cp d
	ld a, h
	jr c, .x_longer
	jr z, .x_longer
	or $04
	ld h, d
	ld d, e
	ld e, h
.x_longer:
	field KK_WAY
	ld [hl], a
	; d is the longer one. hl = speed of the other = speed * e / d
	pop hl
	push hl
	call .shorter
	ld d, h
	ld e, l
	; de = the shorter one's, on the stack the other's
	field KK_WAY
	bit 2, [hl]
	pop hl
	jr nz, .got_speeds
	push de
	ld d, h
	ld e, l
	pop hl
.got_speeds:
	; de along X, hl up or down
	push hl
	field KK_WAY
	bit 0, [hl]
	call z, KZ_Negate
	call KZ_SetTargetXVel
	pop de
	field KK_WAY
	bit 1, [hl]
	call z, KZ_Negate
	field OBJ_TARGET_YVEL
	ld a, e
	ld [hli], a
	ld [hl], d
	ret

; a = length of a - [hl], at most 255; carry = it is negative
.length:
	sub [hl]
	inc l
	push de
	ld e, a
	ld a, 0
	sbc a, [hl]
	ld a, e
	pop de
	ret nc
	cpl
	inc a
	scf
	ret

; hl = hl * e / d, e <= d
.shorter:
	push bc
	ld b, h
	ld c, l
	; e = e * 256 / d
	ld a, d
	cp e
	jr z, .same
	ld h, d
	ld a, e
	ld l, 8
.next_bit:
	add a, a
	jr c, .subtract
	cp h
	jr c, .zero_bit
.subtract:
	sub h
	scf
	jr .got_bit

.zero_bit:
	or a
.got_bit:
	rl e
	dec l
	jr nz, .next_bit
	; hl = bc * e / 256
	ld hl, 0
	ld a, 8
.next_digit:
	srl b
	rr c
	sla e
	jr nc, .no_add
	add hl, bc
.no_add:
	dec a
	jr nz, .next_digit
	pop bc
	ret

.same:
	ld h, b
	ld l, c
	pop bc
	ret

; ---------------------------------------------------------------------------
; What of him is to be seen

Kerozene_Show:
	; his head can only be hit while there is no Kleever
	field KZ_LAST
	ld a, [hl]
	or a
	ld a, 0
	jr nz, .got_collision
	field OBJ_Y + 1
	ld a, [hld]
	or a
	ld a, 0
	jr nz, .got_collision
	ld a, [hl]
	cp KZ_REST_Y + 16
	ld a, 0
	jr nc, .got_collision
	ld a, [wKzKleevers]
	or a
	ld a, $04
	jr z, .got_collision
	xor a
.got_collision:
	field OBJ_COLLISION
	ld [hl], a

	; d = how far he shakes
	ld d, 0
	ld hl, wKzShake
	ld a, [hl]
	or a
	jr z, .got_shake
	dec [hl]
	bit 1, a
	jr z, .got_shake
	cp 16
	ld d, 1
	jr c, .got_shake
	inc d
.got_shake:
	field KZ_LAST
	ld a, [hl]
	cp 2
	jr nz, .no_quake
	; on his way down for good
	ld a, [wFrameCounter]
	and $0f
	jr nz, .no_quake
	kz_sound KUDGEL_LANDS
	ld a, 12
	ld [wKzShake], a
.no_quake:
	ld a, KZ_WALL_SCY
	add a, d
	ld [wKzNextWall], a
	; e = Y of his head, no more than KZ_LOWEST
	field OBJ_Y + 1
	ld a, [hld]
	or a
	ld a, [hl]
	jr nz, .below
	cp KZ_LOWEST
	jr c, .got_y
.below:
	ld a, KZ_LOWEST
.got_y:
	ld e, a
	ld a, KZ_SKY_SCY + KZ_REST_Y
	sub e
	add a, d
	ld [wKzNextSky], a

	; his fists: raised, they go down with him
	field OBJ_Y + 1
	ld a, [hld]
	or a
	ld a, KZH_RISE_12 - KZH_RISE_1 + 2
	jr nz, .got_step
	ld a, [hl]
	sub KZ_REST_Y - 4
	jr c, .at_rest
	srl a
	srl a
	srl a
	jr z, .at_rest
	cp KZH_RISE_12 - KZH_RISE_1 + 2
	jr c, .got_step
	ld a, KZH_RISE_12 - KZH_RISE_1 + 2 ; he is gone
.got_step:
	ld e, a
	field KZ_LAST
	ld a, [hl]
	or a
	ld d, KZH_LOSES_1 - 1
	jr nz, .got_kind
	ld d, KZH_RISE_1 - 1
	ld a, [wKzMerlons]
	or a
	jr z, .got_kind
	ld d, KZH_STATUE_RISE_1 - 1
.got_kind:
	ld a, d
	add a, e
	cp KZH_LOSES_12 + 1
	jr nz, .got_picture
	ld a, KZH_GONE
.got_picture:
	ld hl, wKzPictures + KZ_LEFT
	ld [hli], a
	ld [hli], a
	ld [hl], a ; KZ_GAPS
	ret

.at_rest:
	ld hl, wKzPictures + KZ_LEFT
	ld a, [wKzFistPic]
	ld [wKzPictures + KZ_GAPS], a
	ld e, a
	ld a, [wKzMerlons]
	call .fist
	ld a, [wKzFistPic + 1]
	ld e, a
	ld a, [wKzMerlons + 1]
.fist:
	or a
	ld a, e
	jr z, .no_merlon
	add a, KZH_STATUE_0_0
.no_merlon:
	ld [hli], a
	ret
ASSERT KZH_GONE == KZH_RISE_12 + 1 && KZH_STATUE_GONE == KZH_STATUE_RISE_12 + 1 && KZH_HAND_0_0 == 0

INCLUDE "dkc2/objects_kerozene_scene.inc"

INCLUDE "build/gen/objects/kerozene_banks.inc"
