; The skull carts (dkc2/objects_cart.asm), for whoever makes lists for them.

DEF DKC2_CART_BANK EQU $c0

; Fields of a cart, from what the GBA has as SkullCartData + 8
DEF CART2_MAX        EQU $2e ; (word) highest speed
DEF CART2_CRUISE     EQU $30 ; (word) lowest
DEF CART2_SPEED      EQU $32 ; (word) now
DEF CART2_HOW        EQU $34 ; what the buttons do, CART2_*_BIT
DEF CART2_AIR        EQU $35 ; not 0: it jumped, CART2_JUMPED_BIT or CART2_HIT_BIT
DEF CART2_SHOWN      EQU $36 ; picture, 0 to 8, on its way to the slope's
DEF CART2_LAST       EQU $37 ; (word) from this X on there is no more jumping
DEF CART2_STUCK_FROM EQU $39 ; (word) nor from here ...
DEF CART2_STUCK_TO   EQU $3b ; (word) ... to here
; of a Klank's cart, in place of the last three
DEF CART2_RIDER      EQU $37 ; (word) the slot with him
DEF RIVAL_NUMBER     EQU $39 ; how many rivals of the race stand before this one
DEF RIVAL_COUNTED    EQU $3a ; not 0: his place is taken

DEF RIVAL_END        EQU $3b ; (word) where the level ends
DEF RIVAL_LANDING    EQU 6  ; a cart this high above his beats him
; of the Klank who throws barrels
DEF THROW_BARREL     EQU $30 ; (word) slot of the barrel in his hands
DEF THROW_AT         EQU $39 ; (2 words) X of the places where he throws one, 0 = none

; of CART2_HOW
DEF CART2_JUMPS_BIT EQU 0 ; A: the cart jumps; else the Kong jumps out of it
DEF CART2_STEER_BIT EQU 1 ; LEFT and RIGHT brake and speed up
DEF CART2_PUSHED_BIT EQU 2 ; it gets faster by itself, and neither jumps nor lets go of the Kong
DEF CART2_START_BIT EQU 3 ; ... but not before the race has begun
; of CART2_AIR
DEF CART2_JUMPED_BIT EQU 0
DEF CART2_HIT_BIT    EQU 1 ; it came down on another: A does nothing
DEF CART2_BACK_BIT   EQU 2 ; thrown back by a gate, on the rail

DEF CART2_JUMP         EQU $0600 ; SkullCart_StateJump
DEF CART2_JUMP_GRAVITY EQU $46 ; on the way up with A held
DEF CART2_DOWN_GRAVITY EQU $a0
DEF CART2_GRAVITY      EQU $3c ; SkullCart_StateFall
DEF CART2_BACK_SPEED   EQU $0260 ; what it has again after that ...
DEF CART2_BACK_ACCEL   EQU $40   ; ... and how fast. SkullCart_StateLaunch
DEF CART2_RIDER_SPEED EQU $0180 ; of the Kong in the air above it
DEF CART2_FALL         EQU $0580

; hl = field \1 of the cart the Kong sits in
MACRO cart_field
	ld a, [wPlayer + PLAYER_HELD_OBJECT]
	add a, LOW(wObjects + (\1))
	ld l, a
	ld a, [wPlayer + PLAYER_HELD_OBJECT + 1]
	adc a, HIGH(wObjects + (\1))
	ld h, a
ENDM
