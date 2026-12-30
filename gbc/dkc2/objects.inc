; Donkey Kong Country 2: objects. Constants shared by the hooks in src/ and
; dkc2/objects_*.asm.

IF !DEF(DKC2_OBJ_STATE)

; GBA value SCALED: distances, speeds and accelerations in the size of the
; levels (SCALE_NUM / SCALE_DEN, from the levels part through the converter)
INCLUDE "build/gen/objects/scale.inc"
DEF SCALED EQUS "* SCALE_NUM / SCALE_DEN"

; Banks of this part
DEF DKC2_OBJ_CODE_BANK  EQU $8c ; enemies
DEF DKC2_OBJ_ITEM_BANK  EQU $8d ; items, barrels, targets
DEF DKC2_OBJ_WORLD3_BANK EQU $e0 ; enemies of World 3
DEF DKC2_OBJ_DATA_BANK  EQU $fa ; object lists and initialiser lists

; State byte of a level object whose initialiser list is in bank $FA.
; DKC1's lists use $80 (bananas), $90 (group) and $b0 (list in bank $0E).
DEF DKC2_OBJ_STATE EQU $a0
; Added to the list's address in such a record: the list is in bank $E5 and
; starts with the address of another one in bank $FA that is applied before it.
DEF DKC2_OBJ_MORE EQU $8000
DEF DKC2_OBJ_MORE_BANK EQU $e5 ; of worlds 1 to 3; the others' is in record 253, below
; State byte of the ropes of a room, level object 255 (objects_ropes.asm), and
; of the record of a bonus room, 254 (objects_bonus.asm)
DEF DKC2_ROPES_STATE EQU $e0
; Record 253, with the same state byte, has a bank in the place of the list:
; the one with the room's lists that are marked DKC2_OBJ_MORE.
; Slots that level objects leave free, for what appears while playing: the fade,
; coins out of chests, collected bananas, splinters
DEF DKC2_SPARE_SLOTS EQU 4

; Fields of the objects in dkc2/. $2e-$31 are RANGE_PLUS and RANGE_MINUS.
DEF D2_TIMER   EQU $32 ; frames, meaning set by the state
DEF D2_CLASS   EQU $33 ; row of Dkc2_EnemyAnims
DEF D2_A       EQU $34 ; (word) belong to the object type
DEF D2_B       EQU $36 ; (word)
DEF D2_THROW   EQU $3c ; what a thrown object does, THROW_*
DEF D2_TOUCH   EQU $3d ; (word) routine Dkc2_Touch calls
DEF D2_TOUCH_BANK EQU $3f ; its bank

; Dkc2_GetPlayerHit: what the player does to an object he touches
DEF HIT_NONE   EQU 0 ; only touches it
DEF HIT_STOMP  EQU 1 ; jumps on it
DEF HIT_ROLL   EQU 2 ; rolls or cartwheels into it
DEF HIT_ANIMAL EQU 3 ; rides an animal friend

; of the objects of World 2 (dkc2/objects_world2.asm)
DEF KLOBBER_STEALS EQU D2_B ; what a Klobber does besides pushing: 1 = knocks bananas out of the Kong, 2 = a life
DEF KLOBBER_IS_KABOOM EQU 3 ; he explodes
DEF KROOK_RANGE EQU D2_A
DEF KROOK_WALKS EQU D2_A + 1
DEF KROOK_AIM   EQU D2_B
DEF KROOK_PAUSE EQU D2_B + 1
DEF KUTLASS_SKIN EQU D2_B ; 0: green, else teal (dkc2/objects_world3.asm)
DEF KANNON_SHOTS EQU D2_A
DEF KONGBARREL_DIXIE EQU $2e
; of World 5's (dkc2/objects_world5.asm)
DEF GHOST_TIMER     EQU $2f ; frames left of what it does
DEF GHOST_HIDES     EQU $3a ; for how many frames it is gone
DEF GHOST_HOLDS_FOR EQU $3b ; and holds before it blinks
DEF KREEPY_HOOK_Y     EQU $2e ; (word) where a hook of Kreepy Krow's room hangs
DEF KREEPY_HOOK_GROUP EQU $31 ; its bit in wKreepyHooks
; barrels that turn (dkc2/objects_world3.asm), in the place of the animation
DEF CANNON_SECONDS EQU $23 ; left, shown above it
DEF CANNON_LIMIT   EQU $25 ; that it starts with

; Counters. DKC2 has none of DKC1's animal tokens, whose counters are kept from
; level to level and cleared by a new game: these take their place.
; wKongs: the Kong is an animal himself and does not ride one (dkc2/objects_animals.asm)
DEF KONGS_FORM_BIT EQU 2

DEF wBananaCoins    EQU wAnimalTokens     ; to spend in the shops
DEF wKremkoins      EQU wAnimalTokens + 1
; save RAM (dkc2/coins.asm): per file $40 bytes, a byte per level, the banana coins at $30, a checksum at $3e
DEF sCoins          EQU $b500
DEF COINS_PAID      EQU $31 ; Klubba's toll: bit n is paid in world n + 2, 15 Kremkoins each
DEF COINS_KIOSK     EQU $32 ; the world of the kiosk from where he last went to the Lost World
DEF sCoinsCopy      EQU $b600
DEF COIN_FLAGS      EQU $3700 ; their bits in wBonusesFound: 8-10 Kremkoins, 12 the DK coin, 13 the feather
DEF MAP_TILE_DKCOIN EQU $60 ; world map: tile in VRAM (dkc2/tools/shell_maps.py)
DEF wDkCoins        EQU wAnimalTokens + 2
DEF wGoldenFeathers EQU wAnimalTokens + 3
DEF wInvincible     EQU $c33a ; (word) frames of invincibility left
DEF wBonusRoom      EQU $c33c ; in a bonus room: BONUS_*, else 0
DEF wBonusLeft      EQU $c33d ; enemies or stars to get before the Kremkoin shows
DEF wKrowEggs       EQU $c33e ; Krow's eggs that fall or roll
DEF wKrowBeaten     EQU $c33f ; not 0: the fight is over
DEF wKackle          EQU $c0e0 ; high | low byte of his slot, in a frame in which he is seen ($c0d0-$c0ff is free in the first game)
DEF wKackleAdded      EQU wKrowEggs ; Haunted Hall: seconds from barrels that the clock has not got yet, signed
DEF wKreepyHooks    EQU wKrowEggs ; Kreepy Krow: groups of hooks that have come down
DEF wBonusStars     EQU wKrowEggs ; attributes of a star's sprite in a room full of them, else 0
DEF wKrockTime      EQU wKrowBeaten ; frames / 2 since then
DEF wSecondPalette  EQU $c47c ; slot of the palette for the skin of a Kutlass or Krook (GREEN), 0 = not loaded yet. $c47c-$c47f are free in the first game
DEF wObjMoreBank    EQU $c47d ; bank of the lists marked DKC2_OBJ_MORE in this room
DEF wWindSlot       EQU $c47e ; where the object is that makes wind (dkc2/wind.asm): high | low byte of its slot, 0 = there is none
DEF wRace           EQU $c47f ; Rickety Race: rivals + 1 left in this run | the Kongs' place, 0 = it has not begun
DEF WIND_SIDEWAYS   EQU 0 ; kinds of wind (Wind_Inits)
DEF WIND_UP         EQU 1 ; updraughts: boxes in which a falling Kong floats
DEF WIND_FLOOR      EQU 2 ; not a wind: the rising floor of Castle Crush (dkc2/castle_floor.asm)
DEF WIND_LIST       EQU $2e ; (word) field of that object: its list, after the kind
DEF wVBlanks        EQU $c34c ; counts the pictures shown, also while the game is too slow for one each
DEF wBonusSeconds   EQU $c34d ; left in the bonus room (BCD)
; Or, on the way to a bonus room, the picture that is shown before it (no BCD number); its first digit is $a.
DEF SPLASH_FIRST  EQU $a0
DEF SPLASH_FIND   EQU $a0
DEF SPLASH_DEFEAT EQU $a1
DEF SPLASH_STARS  EQU $a2
DEF wBonusGoal      EQU $c34e ; icon beside the number that is left: 0 = none, 1 = Kremling, 2 = star
DEF wBonusGoalAttr  EQU $c34f ; attributes of the Kremling's sprites
DEF wKrockGroup     EQU wBonusGoalAttr ; Krockhead Klamber, no bonus room: the group of heads that was called last, 0: none
DEF wOAMReserve     EQU $c37c ; bytes at the start of the OAM kept for the counters of a bonus room
DEF BONUS_RUNNING EQU 1
DEF BONUS_WON     EQU 2 ; the Kremkoin was taken
DEF BONUS_KACKLE  EQU 3 ; no bonus room, but the clock runs: Haunted Hall
; what a bonus room asks for (GBA: kinds 4, 3, 2)
DEF BONUS_FIND    EQU 0 ; the Kremkoin
DEF BONUS_DEFEAT  EQU 1 ; all enemies
DEF BONUS_STARS   EQU 2 ; stars

; Tyres and steered barrels of the Lost World (dkc2/objects_world7.asm)
DEF TIRE_SPEED  EQU D2_A     ; (word) that it has or gets
DEF TIRE_TURNED EQU D2_B     ; (word) 0-767
DEF TIRE_STAYS  EQU $38      ; not 0: it turns round at walls; else it hops up them
DEF TIRE_WAIT   EQU $39      ; frames in which it does not throw him up again
DEF TIRE_YVEL   EQU $3a      ; (word) before it met the ground
DEF TIRE_X      EQU $38      ; (word) of W7_TireSpawner: where they fall
DEF STEER_TICKS   EQU $22 ; frames left of this second
DEF STEER_PART    EQU $24 ; frames of the first second
DEF STEER_HOME_X  EQU $2e ; (word)
DEF STEER_HOME_Y  EQU $30 ; (word)

; Items to collect (D2_A of Dkc2_TouchItem): number of the counter
DEF ITEM_BANANA_COIN    EQU 0
DEF ITEM_KREMKOIN       EQU 1
DEF ITEM_DK_COIN        EQU 2
DEF ITEM_GOLDEN_FEATHER EQU 3
DEF FLAG_DK_COIN        EQU 12 ; as objects_convert.py

; What is in a treasure chest (D2_B)
DEF CHEST_KREMKOIN    EQU 1
DEF CHEST_BANANA_COIN EQU 2
DEF CHEST_BUNCH       EQU 3
DEF CHEST_RED_BALLOON EQU 4
DEF CHEST_GREEN_BALLOON EQU 5
DEF CHEST_CANNONBALL  EQU 7
DEF CHEST_K           EQU 8 ; then O, N, G
DEF CHEST_DK_COIN     EQU 12
DEF CHEST_FEATHER     EQU 13
DEF CHEST_DK_BARREL   EQU 14
DEF CHEST_TNT_BARREL  EQU 15

; OBJ_KIND of the things to carry that are not DKC1 barrels
DEF KIND_THROWABLE EQU $0f
; of the ropes with a handler of their own (Dkc2_RopeReady)
DEF KIND_ROPES EQU $10
; of the ropes of ghosts (Dkc2_RopeReady, Kong_OnRope)
DEF KIND_GHOSTROPE EQU $13
; of Kleever's hooks (Dkc2_RopeReady)
DEF KIND_BOSSHOOK EQU $12
; of the hooks of the levels (Dkc2_RopeReady)
DEF KIND_HOOK EQU $14
; of the honey on the walls (Dkc2_RopeReady, Kong_OnRope)
DEF KIND_HONEY EQU $15
DEF HONEY_LIST EQU $2e ; (word) fields of that object: the room's list,
DEF HONEY_X    EQU $30 ; (word) where the Kong stands in it,
DEF HONEY_AWAY EQU $32 ; the direction to press for a jump off the wall,
DEF HONEY_FEET EQU $33 ; 1: he stands in honey
; of the steam that carries balloons (Dkc2_IsOverSteam)
DEF KIND_STEAM EQU $11
DEF THROW_CRATE      EQU 0 ; breaks on the ground, on a wall, on an enemy
DEF THROW_CHEST      EQU 1 ; stops on the ground; breaks after D2_A hits on enemies
DEF THROW_CANNONBALL EQU 2 ; rolls until it stops
DEF THROW_CLICKCLACK EQU 3 ; slides until it stops, then lies on its back
DEF THROW_EGG        EQU 4 ; Krow's: breaks on the ground, on a wall, on Krow
DEF THROW_WEB        EQU 5 ; Squitter's web, Squawks's egg: gone after a hit

DEF WALL_CONTACT EQU $20 ; the bit of OBJ_COLLISION that only breakable walls have

; Animal friends (dkc2/objects_animals.asm). PLAYER_ANIMAL has the first game's
; $08 Rambi and $28 Enguarde; its bird and frog are Squitter and Rattly here.
DEF ANIMAL_SQUITTER EQU $18
DEF ANIMAL_RATTLY   EQU $38
DEF ANIMAL_SQUAWKS  EQU $48
DEF ANIMAL_OPEN EQU D2_A     ; bit 0: it is in a crate; bit 1: in a barrel
DEF ANIMAL_PURPLE EQU 4      ; ... and it is the violet Squawks
DEF SIGN_LEFT   EQU D2_A + 1 ; no-animal sign: not 0 = the way leads to the left
DEF SIGN_TOP    EQU D2_B + 1 ; from this Y on (one byte)
DEF SIGN_REACH  EQU $2e      ; (word) and so far to the right of it
DEF RATTLY_CHARGED EQU 36    ; frames SELECT is held for the high jump
; his jumps in Donkey Kong Land 2 ($af, $8c, $82 and $23, $28 there, in 1/16)
DEF RATTLY_JUMP_YVEL     EQU -$0510
DEF RATTLY_HIGH_YVEL     EQU -$0740 ; also thrown up by an enemy
DEF RATTLY_BOUNCE_A_YVEL EQU -$07e0
DEF RATTLY_FALL_YVEL     EQU $0460  ; no faster
DEF RATTLY_JUMP_XVEL     EQU $0230
DEF RATTLY_JUMP_B_XVEL   EQU $0280
DEF RATTLY_HOLD_STARTS   EQU 4      ; frames of a jump in which he keeps his speed
DEF RATTLY_HOLD_ENDS     EQU 17
DEF RATTLY_HIGH_BIT      EQU 7      ; of wRattlyJump: A need not be held
; $c34c-$c37f is not used by the first game; dkc2/levels.inc has $c350-$c36d,
; the bonus rooms (above) $c34c-$c34f and $c37c
; Pictures whose tiles are in VRAM (objects_draw.inc)
DEF wSentCount        EQU $c36e ; tiles of the picture that is drawn now
DEF wSentStamp        EQU $c36f ; wFrameCounter of the frame
DEF wSentNext         EQU $c370 ; low byte of the entry of SENT_TILES that is written next, 0 = it is full
DEF wSentLevel        EQU $c371 ; wFrameCounter of the last frame of a level
DEF wSentOld          EQU $c372 ; what stands in entries that are still good: wFrameCounter two frames ago
DEF wSentSending      EQU $c373 ; tiles to send when the picture's sprites are done
; bytes of wSpriteLayer1 with the Kong's sprites, which are the first in it
DEF wKongSprites      EQU $c374
; $c375-$c379 are free
DEF wKongSpritesCopy  EQU $c5a0 ; to the end of the page: the end of wSpriteLayer0, which needs only $a0 bytes
DEF SENT_TILES        EQU $c6a0 ; to the end of the page; for the second VRAM bank $c7a0. A sprite layer needs only $a0 bytes
DEF wWebDelay         EQU $c37a ; frames until the next web or egg
DEF wWebPlatformDelay EQU $c37d
DEF wRattlyCharge     EQU $c37e ; frames SELECT has been held
DEF wRattlyJump       EQU $c37f ; frames of the jump, up to RATTLY_HOLD_ENDS; 0 = hops, walks or falls
DEF wSquawksPurple    EQU wRattlyJump ; Squawks: 0 = the green one, 1 = the violet one, more = frames he has left, + 1
DEF SQUAWKS_TIRED     EQU 80

; far_call: call a routine in another bank and keep its answer in carry and
; zero. bc is kept, a, de and hl are not. (rst_farcall loses the flags.)
MACRO far_call
	call Dkc2_FarCall
	dw \1
	db BANK(\1)
ENDM

; field: hl = field \1 of the object in bc
MACRO field
	ld hl, wObjects + (\1)
	add hl, bc
ENDM

; set_byte field, value
MACRO set_byte
	field \1
	ld [hl], \2
ENDM

; set_word field, value
MACRO set_word
	field \1
	ld [hl], LOW(\2)
	inc l
	ld [hl], HIGH(\2)
ENDM

; set_state handler: the object runs this from the next frame on
MACRO set_state
	field OBJ_BANK
	ld [hl], BANK(\1)
	inc l
	ld [hl], LOW(\1)
	inc l
	ld [hl], HIGH(\1)
ENDM

; new_anim script: the object plays this script from its start
MACRO new_anim
	field OBJ_ANIM
	ld [hl], LOW(\1)
	inc l
	ld [hl], HIGH(\1)
	field OBJ_ANIM_TIMER
	ld [hl], $00
ENDM

; obj_handler / obj_touch: entries of an initialiser list
MACRO obj_handler
	obj_byte OBJ_BANK, BANK(\1)
	obj_word OBJ_HANDLER, \1
ENDM

MACRO obj_touch
	obj_word OBJ_TOUCH_HANDLER, Dkc2_Touch
	obj_word D2_TOUCH, \1
	obj_byte D2_TOUCH_BANK, BANK(\1)
ENDM

; Dkc2_KnockPlayerBack with these speeds
MACRO knock_player ; X speed, Y speed
	ld de, \1
	ld a, LOW(\2)
	ldh [hTempY], a
	ld a, HIGH(\2)
	ldh [hTempY + 1], a
	call Dkc2_KnockPlayerBack
ENDM

; A box in front of an object for W3_StrikeBox: left, right, top, bottom, with
; the player's size (half of 14 pixels, 24 high) and $80 added
MACRO strike_box ; left, right, top, bottom
	ASSERT (\1) >= -121 && (\2) <= 120 && (\4) <= 103
	db (\1) - 7 + $80, (\2) + 7 + $80, (\3) + $80, (\4) + 24 + $80
ENDM

; carry = Dixie leads (the engine's Diddy)
MACRO lead_is_dixie
	ld a, [wKongs]
	rrca
ENDM

ENDC
