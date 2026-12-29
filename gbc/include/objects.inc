; Object slots (generated from OBJ_FIELD_TABLE in tools/hints.py).
;
; Objects are $40-byte slots starting at wObjects. Slot 0 is the player.
; Every frame RunObjects maps OBJ_BANK and jumps to OBJ_HANDLER for each
; active object, with bc = slot offset. Fields are reached with
;     ld hl, wObjects + OBJ_FIELD
;     add hl, bc
; Offsets $2e-$37 and $3a-$3f belong to the object type: each type has its
; own names for them, further down. OBJ_VAR_xx is one that no type explains.

IF !DEF(OBJECTS_INC)
DEF OBJECTS_INC EQU 1

DEF wObjects EQU $c800
DEF wPlayer  EQU wObjects
DEF OBJ_SIZE EQU $40

DEF OBJ_FLAGS         EQU $00 ; bit 2: counted in a spawn group (see OBJ_SPAWN_GROUP); bit 5: flicker
DEF OBJ_BANK          EQU $01 ; ROM bank of OBJ_HANDLER
DEF OBJ_HANDLER       EQU $02 ; (word) code run every frame by RunObjects
DEF OBJ_TOUCH_HANDLER EQU $04 ; (word) routine in bank 9 jumped to when the player touches the object
DEF OBJ_GROUND_Y      EQU $06 ; (word) height of the terrain under the object (GetTerrainUnderObject)
DEF OBJ_TERRAIN_A     EQU $08 ; attribute of the tile under the object (GetTerrainUnderObject)
DEF OBJ_TERRAIN_B     EQU $09 ; second attribute of that tile (GetTerrainUnderObject)
DEF OBJ_CONTACT       EQU $0a ; what CollideWithTerrain found: bit 0 on the ground, bit 1 blocked by a wall or ceiling, bit 2 the ground is a platform object; bit 3 (player): bounced off a tire
DEF OBJ_GROUND_DIST   EQU $0b ; (word) Y position minus OBJ_GROUND_Y, set by CollideWithTerrain; negative in the air
DEF OBJ_TARGET_XVEL   EQU $0d ; (word) X velocity that OBJ_XVEL accelerates towards
DEF OBJ_XACCEL        EQU $0f ; (word) per-frame step from OBJ_XVEL towards OBJ_TARGET_XVEL
DEF OBJ_XVEL          EQU $11 ; (word) X velocity, 1/256 pixel per frame
DEF OBJ_XSUB          EQU $13 ; X position, fraction
DEF OBJ_X             EQU $14 ; (word) X position in pixels
DEF OBJ_TARGET_YVEL   EQU $16 ; (word) Y velocity that OBJ_YVEL accelerates towards (max fall speed)
DEF OBJ_YACCEL        EQU $18 ; (word) per-frame step from OBJ_YVEL towards OBJ_TARGET_YVEL (gravity)
DEF OBJ_YVEL          EQU $1a ; (word) Y velocity, 1/256 pixel per frame
DEF OBJ_YSUB          EQU $1c ; Y position, fraction
DEF OBJ_Y             EQU $1d ; (word) Y position in pixels
DEF OBJ_OAM_ATTR      EQU $1f ; OAM attributes for every sprite of the object (palette, flip)
DEF OBJ_FRAME         EQU $20 ; (word) current sprite frame pointer, set by the animation
DEF OBJ_ANIM          EQU $22 ; (word) animation script pointer (bank $04), run by AnimateObject
DEF OBJ_ANIM_SPEED    EQU $24 ; frames per animation step
DEF OBJ_ANIM_TIMER    EQU $25 ; frames left in the current animation step
DEF OBJ_ANIM_FLAGS    EQU $26 ; bit 7: set by the handler when it starts an animation, cleared by the script's anim_clear_flag when it gets there; bits 0-6 belong to the object type (the player's animation state)
DEF OBJ_SPAWN_INDEX   EQU $27 ; index into the level object tables at $a8xx-$afxx; 0 = none
DEF OBJ_HITBOX        EQU $28 ; hitbox number, an index into Hitboxes; animation scripts set it with anim_hitbox
DEF OBJ_COLLISION     EQU $29 ; contact classes: CheckPlayerContact only considers objects that share a bit with its mask (hContactMask; the player checks $5e, the hand slap $84); 0 = never touched
DEF OBJ_PALETTE       EQU $2a ; object palette slot, allocated by InitObject
DEF OBJ_LAYER         EQU $2b ; sprite layer used when drawing (DrawObject)
DEF OBJ_KIND          EQU $2c ; kind of object, for others that touch it: 1-$0a enemies (picks their turning and defeated animations), $0c barrel, $0d DK barrel being opened, $0e explosion; 0 none
DEF OBJ_SPAWN_GROUP   EQU $2d ; group the object counts in (OBJ_FLAGS bit 2): DeleteObject decrements its counter at $af00 + group
DEF OBJ_VAR_2E        EQU $2e
DEF OBJ_VAR_2F        EQU $2f
DEF OBJ_VAR_30        EQU $30
DEF OBJ_VAR_31        EQU $31
DEF OBJ_VAR_32        EQU $32
DEF OBJ_VAR_33        EQU $33
DEF OBJ_VAR_34        EQU $34
DEF OBJ_VAR_35        EQU $35
DEF OBJ_VAR_36        EQU $36
DEF OBJ_VAR_37        EQU $37
DEF OBJ_ANIM_WORD     EQU $38 ; (word) word the animation command anim_var38 sets; what it holds depends on the handler (a direction, an offset pair...)
DEF OBJ_VAR_3A        EQU $3a
DEF OBJ_VAR_3B        EQU $3b
DEF OBJ_VAR_3C        EQU $3c
DEF OBJ_VAR_3D        EQU $3d
DEF OBJ_VAR_3E        EQU $3e
DEF OBJ_VAR_3F        EQU $3f

; Fields of each object type (generated from tools/objfields.py)

; PLAYER: the player (slot 0)
DEF PLAYER_STATE         EQU $2e ; bit 0: the camera follows the Kong, not the ground (swimming, rope, barrel, Enguarde); bit 1: reset the camera's look-ahead (moving platforms, mine cart); bit 2: inside a barrel cannon; bit 3: Squawks is along; bit 6: this roll was extended by a hit; bit 7: hurt, until the contact ends
DEF PLAYER_LOOK_AHEAD    EQU $2f ; camera look-ahead: current (high nibble) and wanted (low nibble)
DEF PLAYER_BLINK_TIMER   EQU $30 ; frames left of blinking, when nothing hurts ($3c after a hit); also the wait in Player_EnterInBarrel
DEF PLAYER_LOCK_TIMER    EQU $31 ; frames until the joypad steers again (after a hit, or a cannon's CANNON_LOCK_TIME)
DEF PLAYER_COAST_TIMER   EQU $32 ; frames before the velocity changes again (the length of a roll, or a cannon's CANNON_COAST_TIME)
DEF PLAYER_HELD_OBJECT   EQU $33 ; (word) slot of the barrel, rope, cart or cannon the Kong is using; while riding an animal, the low byte is its crate's OBJ_SPAWN_INDEX
DEF PLAYER_ANIMAL        EQU $35 ; animal friend ridden: 0 none, $08 Rambi, $18 Expresso, $28 Enguarde, $38 Winky
DEF PLAYER_ROLL_PAUSE    EQU $36 ; frames until the Kong can roll again ($0a)
DEF PLAYER_HOLD_KIND     EQU $37 ; 0 nothing, 1 barrel, 2 rope, 3 swinging rope, 4 mine cart, 5 barrel cannon, 6 crawling
DEF PLAYER_ENTRY         EQU $3a ; how the level area is entered, from its entrance data: 1 and 2 (launched) in Player_EnterLevel_Begin, 3 in a barrel
DEF PLAYER_BOUNCES       EQU $3b ; enemies bounced on in a row; the eighth gives a life

; SHOP_KONG: the player's slot in a shop
DEF SHOP_BUSY            EQU $2f ; 1 while something is being shown, so that the joypad does nothing

; RANGE: objects that turn round at a distance from their spawn point (CheckRangeLimit)
DEF RANGE_PLUS           EQU $2e ; (word) pixels allowed right of (or below) the spawn point
DEF RANGE_MINUS          EQU $30 ; (word) pixels allowed left of (or above) the spawn point

; EFFECT: short-lived objects: the hand slap, a banana flying to the counter, a Kong running off or swapping places
DEF EFFECT_TIMER         EQU $2e ; frames until it is deleted

; SPELL: Kong's Spelling Bonus-style game: the ring
DEF BONUS_PRIZE          EQU $2e ; prize shown when won, an index into CarrierObjectTable
DEF SPELL_RADIUS         EQU $30 ; radius the ring grows to
DEF SPELL_SPEED          EQU $31 ; (word) how fast the ring turns, 1/256 of an angle step per frame
DEF SPELL_ITEMS_LEFT     EQU $33 ; items in the ring; counts down as they gather after the game
DEF SPELL_ANGLE          EQU $34 ; (word) angle of the ring (in the object list, the low byte is the angle between items)
DEF SPELL_NEXT_LETTER    EQU $37 ; number of the letter to touch next
DEF SPELL_LETTERS_LEFT   EQU $3a ; letters still to touch
DEF BONUS_NEXT_INIT      EQU $3b ; (word) object list applied when the prize has been taken, for another round; 0 = none

; SPELL_LIST: the same ring in its object list and while it is set up; also the fields of SPELL
DEF SPELL_STEP           EQU $34 ; angle between two items
DEF SPELL_WORD           EQU $35 ; (word) the word: SpellWord_* list of letters and bananas

; SPELL_ITEM: a letter or banana of the ring
DEF BONUS_GAME           EQU $2e ; (word) slot of the object that runs the game
DEF SPELL_ITEM_LETTER    EQU $33 ; place of the letter in the word; $ff = a banana
DEF SPELL_ITEM_ANGLE     EQU $34 ; its place in the ring, an angle
DEF SPELL_ITEM_FRACTION  EQU $35 ; fraction of the radius (OBJ_XACCEL) while spreading out or gathering
DEF SPELL_ITEM_PAUSE     EQU $37 ; frames until it gathers, longer for later letters

; MATCH: the matching game
DEF MATCH_ORDERED        EQU $2f ; 1: each item has its own right picture, its MATCH_ITEM_NUMBER; 0: all must match the first one stopped, which becomes BONUS_PRIZE
DEF MATCH_COUNT          EQU $30 ; number of items
DEF MATCH_SPACING        EQU $31 ; pixels between items
DEF MATCH_LENGTH         EQU $32 ; steps in the pattern
DEF MATCH_PATTERN        EQU $33 ; (word) MatchPattern_* list: how long each picture shows, and which
DEF MATCH_TOUCHED        EQU $35 ; an item was already stopped in this jump; cleared on the ground
DEF MATCH_RESULT         EQU $36 ; 0 playing, 1 won, 2 lost, 3 the items have flown together
DEF MATCH_MATCHED        EQU $37 ; items stopped on the right picture

; MATCH_ITEM: an item of the matching game
DEF MATCH_ITEM_STEP      EQU $30 ; place in the pattern
DEF MATCH_ITEM_TIMER     EQU $31 ; frames until the next picture, or until the items meet
DEF MATCH_ITEM_PICTURE   EQU $32 ; picture showing, an index into CarrierObjectTable; $10 loses
DEF MATCH_ITEM_NUMBER    EQU $33 ; 1 for the leftmost item, and so on

; SHUFFLE: the shuffling game
DEF BONUS_RESULT         EQU $30 ; 0 playing, 1 won, 2 lost
DEF SHUFFLE_SPOT         EQU $33 ; number of the spot with the prize
DEF SHUFFLE_MOVES_LEFT   EQU $34 ; moves left before the player may choose
DEF SHUFFLE_DELAY        EQU $35 ; frames until the next move

; SHUFFLE_ITEM: a spot of the shuffling game
DEF SHUFFLE_ITEM_NUMBER  EQU $30 ; number of the spot

; STOMP: the Klap Trap stomping game
DEF STOMP_COUNT          EQU $33 ; number of Klap Traps
DEF STOMP_COLOUR         EQU $34 ; 1: use palette $0c instead of $0b
DEF STOMP_BUNCHES        EQU $35 ; banana bunches collected; each is worth one more, and the tenth wins

; STOMP_ITEM: a Klap Trap of the stomping game, or its bananas
DEF STOMP_TIMER          EQU $30 ; frames until the Klap Trap turns round or gets up, or the bananas go
DEF STOMP_PAUSE          EQU $31 ; frames before it walks again

; ANIMAL_BONUS: the animal token rooms: mask, countdown and count
DEF ANIMAL_BONUS_KIND    EQU $2e ; animal, 0-3 as in TOKEN_ANIMAL
DEF ANIMAL_BONUS_TIMER   EQU $2f ; frames until the countdown drops by one
DEF ANIMAL_BONUS_TIME    EQU $30 ; countdown, BCD
DEF ANIMAL_BONUS_HUNDRED EQU $32 ; tokens counted towards the next extra life, 0-99

; MINI_TOKEN: a mini animal token flying to the counter
DEF MINI_TOKEN_TIMER     EQU $2e ; frames until it arrives

; BIG_TOKEN: the big animal token
DEF BIG_TOKEN_LEFT       EQU $2e ; (word) tokens still to add, BCD: it doubles the count

; FLYING: coins and stickers on their way to the counters
DEF FLY_TIMER            EQU $2f ; frames until it arrives (or until the next thing happens)

; STICKER: a sticker; also the fields of FLYING
DEF STICKER_NUMBER       EQU $2e ; sticker 1-3 of the world

; STICKER_BUNCH: bananas in place of a sticker
DEF STICKER_BUNCH_NUMBER EQU $2f ; sticker 1-3 of the world it hides

; KONG_LETTER: a KONG letter; also the fields of FLYING
DEF LETTER_BIT           EQU $2e ; bit of the letter: $10 K, $20 O, $40 N, $80 G; $01, $02, $04, $08 in the letters of the other two sets

; TOKEN: an animal token
DEF TOKEN_UNREAD         EQU $2e ; always 8; nothing reads it
DEF TOKEN_ANIMAL         EQU $2f ; 0 Rambi, 1 Expresso, 2 Enguarde, 3 Winky
DEF TOKEN_BIT            EQU $30 ; 4 shifted left by TOKEN_ANIMAL; nothing reads it
DEF TOKEN_FLY_TIMER      EQU $31 ; frames until it reaches the counter

; BUNCH: a banana bunch
DEF BUNCH_COUNT          EQU $2e ; bananas in the bunch
DEF BUNCH_TIMER          EQU $2f ; frames until the next banana flies off

; BALLOON: an extra life balloon; also the fields of FLYING
DEF BALLOON_LIVES        EQU $2e ; lives it gives
DEF BALLOON_FLAG         EQU $35 ; level flag: once it is set the balloon has been taken and is deleted; 0 = none

; FUEL_BARREL: a fuel barrel
DEF FUEL_AMOUNT          EQU $2e ; (word) fuel it adds to wLevelTimer

; HUD: the counters at the top of the screen
DEF HUD_SHOW             EQU $2e ; wHUDFlags when it came up; the high nibble says which item
DEF HUD_COUNT            EQU $2f ; count to draw
DEF HUD_TIMER            EQU $32 ; frames until it goes away, or the reward's next step
DEF HUD_REWARD           EQU $33 ; (word) slot of the reward being shown

; BARREL: barrels that can be carried
DEF BARREL_TYPE          EQU $2e ; 0 DK barrel, 1 wooden, 2 steel, 3 TNT, 4 star barrel (DKBarrel_Touch then reuses the byte as SPARKLE_TIMER)
DEF BARREL_FRAGILE       EQU $2f ; bit 0: breaks where it lands instead of rolling
DEF BARREL_FUSE          EQU $31 ; frames until it breaks by itself
DEF BARREL_BOUNCES       EQU $32 ; walls a steel barrel has bounced off; the fourth ends it

; DK_BARREL: a DK barrel, waiting; also the fields of BARREL
DEF DK_BARREL_CALL       EQU $32 ; frames until it calls again when only one Kong is left

; BARREL_TIMED: a barrel being opened or handed out
DEF BARREL_TIMER         EQU $2e ; frames until the partner appears, or the next barrel

; SPARKLE: the star barrel's sparkle
DEF SPARKLE_TIMER        EQU $2e ; frames left

; CANNON: a barrel cannon; also the fields of RANGE
DEF CANNON_AIM           EQU $32 ; direction it fires (low nibble) and rests (high nibble), in 1/16 turns
DEF CANNON_TURN_SPEED    EQU $33 ; how fast it turns
DEF CANNON_LAUNCH_SPEED  EQU $34 ; (word) speed the Kong leaves with
DEF CANNON_COAST_TIME    EQU $36 ; copied to PLAYER_COAST_TIMER
DEF CANNON_LOCK_TIME     EQU $37 ; copied to PLAYER_LOCK_TIMER
DEF CANNON_CAMERA        EQU $3a ; (word) wCameraPlayerX (low byte) and wCameraPlayerY while the Kong is inside
DEF CANNON_OPTIONS       EQU $3c ; bit 0: moves while empty; bit 1: moves while loaded; bit 3: blast barrel, fires by itself; bit 5: turns by itself; bit 6: swings until A is pressed; bit 7: gone after one shot

; ENTRANCE: entrances to other areas, and the walls in front of them
DEF ENTRANCE_TO          EQU $2e ; (word) LevelEntrance_* it leads to
DEF ENTRANCE_BACK        EQU $30 ; (word) LevelEntrance_* the player comes back to
DEF ENTRANCE_PATCH       EQU $32 ; (word) MapPatch_* applied once it is open; 0 = none
DEF ENTRANCE_BUTTONS     EQU $34 ; hJoyHeld bits, one of which must be held; 0 = none
DEF ENTRANCE_FLAG        EQU $35 ; number of its level flag, which remembers that it is open; 0 = none
DEF ENTRANCE_OPTIONS     EQU $36 ; bit 0: does not look at its flag; bit 1: only for animation state $0a
DEF ENTRANCE_SOUND       EQU $37 ; 0 on the first frame of waiting for the opening sound, then 1

; RETURN_EXIT: the way back out of a hidden area
DEF RETURN_BUTTONS       EQU $2e ; hJoyHeld bits, one of which must be held; 0 = none

; BURIED: a spot in the ground with something in it
DEF BURIED_ITEM          EQU $2e ; what is in it, an index for InitBuriedItem; bit 7: it comes out to the left
DEF BURIED_SLAP          EQU $2f ; 1: a hand slap opens it as well
DEF BURIED_PATCH         EQU $30 ; (word) MapPatch_* applied when it is opened by landing on it; 0 = none

; BLACK_DRUM: a drum that sends out enemies
DEF DRUM_OPTIONS         EQU $2e ; bit 0: blocks the way from the side; bits 1-2: can be blown up (bit 2: and changes the map); bit 7: its flames hurt
DEF DRUM_PATCH           EQU $2f ; (word) MapPatch_* applied when it is blown up
DEF DRUM_SCRIPT          EQU $31 ; (word) place in its ObjScript_*
DEF DRUM_LIMIT           EQU $33 ; enemies it may have out at once
DEF DRUM_TIMER           EQU $34 ; frames until the next script step

; OIL_DRUM: a burning oil drum
DEF OIL_DRUM_TIMER       EQU $33 ; frames until the next script step

; ROPE: a rope; also the fields of RANGE
DEF ROPE_SPEED           EQU $32 ; (word) added to the Kong's climbing speed
DEF ROPE_BOTTOM          EQU $34 ; (word) lowest place to hold, in pixels below the rope's own position
DEF ROPE_TOP             EQU $36 ; (word) highest place to hold, likewise

; SWING: a swinging rope
DEF SWING_POSITION       EQU $2e ; (word) place in the swing; the high byte picks the frame
DEF SWING_RELEASE_TIMER  EQU $30 ; frames until it can be held again
DEF SWING_MOVING         EQU $31 ; bit 0: it swings by itself or has been held

; TIRE: a tire that rolls
DEF TIRE_ROLL            EQU $2e ; (word) distance rolled, which picks the frame

; LOOP_ELEVATOR: one of the platforms that follow each other
DEF ELEVATOR_SPACING     EQU $2e ; (word) pixels between two platforms
DEF ELEVATOR_NEXT        EQU $30 ; (word) slot of the next one; 0 = last

; PLATFORM: platforms that follow a track
DEF PLATFORM_SCRIPT      EQU $2e ; (word) place in its ObjScript_*
DEF PLATFORM_FLAGS       EQU $32 ; bit 0: the player has stood on it; bit 1: hold the camera back afterwards (PLATFORM_CAMERA)
DEF PLATFORM_CAMERA      EQU $33 ; frames for which PLAYER_STATE bit 1 stays set

; FUEL_PLATFORM: the platform that runs on fuel; also the fields of PLATFORM
DEF FUEL_LEFT            EQU $30 ; (word) fuel in the tank
DEF FUEL_TO_ADD          EQU $34 ; (word) fuel from barrels, still to be added
DEF FUEL_GAUGE           EQU $36 ; gauge step last drawn

; ARROW_PLATFORM: the platform with an arrow; also the fields of PLATFORM
DEF ARROW_TIMER          EQU $2e ; (word) frames until it falls (only the low byte counts down)
DEF ARROW_XVEL           EQU $36 ; (word) its X velocity once it moves (Y: OBJ_ANIM_WORD)

; MINE_CART: mine carts
DEF CART_SPEED           EQU $2e ; which column of SlopeVelocities it uses
DEF CART_SLOPE           EQU $2f ; slope whose animation is showing
DEF CART_RIDER           EQU $33 ; (word) slot of the Krash riding in it

; SWITCH_BARREL: the barrels that switch the lights
DEF SWITCH_TIME          EQU $2e ; (word) wLevelTimer after a touch
DEF SWITCH_PAUSE         EQU $30 ; frames until it can be touched again

; LEVEL_TIMER: the objects that follow wLevelTimer
DEF TIMER_LAST           EQU $2e ; (word) wLevelTimer one frame ago

; BRIGHTNESS: the objects that set the brightness
DEF FADE_BRIGHTNESS      EQU $2e ; copied to wPaletteBrightness
DEF FADE_UPDATE          EQU $2f ; copied to wPaletteUpdate

; CRATE: an animal crate
DEF CRATE_ANIMAL         EQU $2e ; 0 Rambi, 1 Expresso, 2 Enguarde, 3 Winky

; SHOP: the objects of the shops
DEF SHOP_TIMER           EQU $2e ; frames until something happens

; PLANE: Funky's plane in his shop
DEF PLANE_BASE_Y         EQU $2e ; middle of its bobbing
DEF PLANE_ANGLE          EQU $2f ; place in its bobbing

; KRITTER: Kritters; also the fields of RANGE
DEF KRITTER_SCRIPT       EQU $32 ; (word) place in its ObjScript_*
DEF KRITTER_TIMER        EQU $34 ; (word) frames until the next script step (the low byte), or the Y velocity of the next jump
DEF KRITTER_SAVED_X      EQU $36 ; (word) X position the script stored

; KRITTER_JUMP: Kritters that only jump
DEF KRITTER_JUMP_SPEED   EQU $2e ; (word) Y velocity of a jump

; KLAPTRAP: Klap Traps; also the fields of RANGE
DEF KLAPTRAP_JUMPS       EQU $32 ; bit 0: jumps when A is pressed

; KRUSHA: Krushas; also the fields of RANGE
DEF KRUSHA_LAUGH_TIMER   EQU $32 ; frames until it walks on
DEF KRUSHA_GRAY          EQU $33 ; bit 0: the gray kind, which Donkey Kong's jump cannot beat

; KLUMP: Klump; also the fields of RANGE
DEF KLUMP_RECOIL_TIMER   EQU $32 ; frames until it walks on

; ZINGER_ORBIT: Zingers that swing on part of a circle
DEF ZINGER_ANGLE_A       EQU $2e ; angle where it turns back
DEF ZINGER_ANGLE_B       EQU $2f ; the other one

; NECKY: Neckies that throw nuts
DEF NECKY_SCRIPT         EQU $2e ; (word) place in its ObjScript_*
DEF NECKY_TIMER          EQU $30 ; (word) frames until the next script step (the low byte), or the X velocity of the next nut

; COCONUT: a bouncing coconut
DEF COCONUT_TIMER        EQU $2e ; frames until it looks for the ground

; MINI_NECKY: Mini-Neckies
DEF MINI_NECKY_SCRIPT    EQU $2e ; (word) place in its ObjScript_*
DEF MINI_NECKY_TIMER     EQU $30 ; frames until the next script step, or how far above its base it flies
DEF MINI_NECKY_BASE_Y    EQU $32 ; (word) Y position it started from

; MANKY: Manky Kongs
DEF MANKY_SCRIPT         EQU $2e ; (word) place in its ObjScript_*
DEF MANKY_TIMER          EQU $30 ; (word) frames until the next script step (the low byte), or the X velocity of the next barrel
DEF MANKY_BARREL         EQU $33 ; (word) slot of the barrel in its hands; 0 = none
DEF MANKY_OPTIONS        EQU $36 ; bit 0: does not turn towards the player

; ARMY: Army
DEF ARMY_IDLE_TIME       EQU $2e ; frames it stays uncurled
DEF ARMY_ROLL_TIME       EQU $2f ; frames it rolls
DEF ARMY_TIMER           EQU $30 ; frames until it changes
DEF ARMY_UNCURLED        EQU $31 ; 1 while a roll can beat it
DEF ARMY_RECOIL_TIMER    EQU $32 ; frames until it recovers from a hit

; BITESIZE: Bitesizes; also the fields of RANGE
DEF BITESIZE_BASE_Y      EQU $32 ; (word) middle of its wave
DEF BITESIZE_ANGLE       EQU $34 ; place in the wave

; SQUIDGE: Squidges
DEF SQUIDGE_SPEED        EQU $2e ; (word) X velocity of a stroke

; CLAMBO: Clambos
DEF CLAMBO_SCRIPT        EQU $2e ; (word) place in its ObjScript_*
DEF CLAMBO_TIMER         EQU $30 ; frames until the next script step

; CROCTOPUS: Croctopuses
DEF CROCTOPUS_SCRIPT     EQU $2e ; (word) place in its ObjScript_*
DEF CROCTOPUS_LEFT       EQU $30 ; it wakes when the player is between these four edges, in 32-pixel units
DEF CROCTOPUS_RIGHT      EQU $31 ; right edge
DEF CROCTOPUS_ABOVE      EQU $32 ; upper edge
DEF CROCTOPUS_BELOW      EQU $33 ; lower edge

; MILLSTONE: millstones; also the fields of RANGE
DEF MILLSTONE_RIDER      EQU $33 ; (word) slot of the Gnawty in it

; MILLSTONE_SCRIPTED: millstones that follow a script; also the fields of MILLSTONE
DEF MILLSTONE_SCRIPT     EQU $2e ; (word) place in its ObjScript_*

; BOSS: fields that several bosses share
DEF BOSS_HITS            EQU $2e ; hits taken; the second fight of a kind starts at 5
DEF BOSS_GUARD           EQU $2f ; 1 while a hit does not count (King K. Rool: while touching him hurts)
DEF BOSS_NUMBER          EQU $37 ; 0-6 in world order; nothing reads it

; GNAWTY_BOSS: Very Gnawty and Really Gnawty; also the fields of BOSS
DEF GNAWTY_TIMER         EQU $30 ; frames until the next hop
DEF GNAWTY_ANGRY_HOPS    EQU $31 ; high hops left after a hit (Really Gnawty)
DEF BOSS_KIND            EQU $35 ; bit 0: 0 a Gnawty, 1 a Necky

; NECKY_BOSS: Master Necky and Master Necky Snr.; also the fields of BOSS
DEF NECKY_BOSS_ANGLE     EQU $30 ; place in its bobbing
DEF NECKY_BOSS_BASE_Y    EQU $31 ; middle of its bobbing, on the screen
DEF NECKY_BOSS_REACH     EQU $32 ; frames it has come in for, up to $70
DEF NECKY_BOSS_NUTS      EQU $33 ; nuts left to spit before it withdraws
DEF NECKY_BOSS_PAUSE     EQU $34 ; frames until it withdraws
DEF NECKY_BOSS_STATE     EQU $36 ; what to go back to after a recoil: 0 entering, 1 spitting, 2 pausing, 3 withdrawing

; NECKY_NUT: Master Necky's nut
DEF BOUNCED              EQU $2e ; 1 once it has bounced and falls out of the level

; QUEEN_B: Queen B.; also the fields of BOSS
DEF QUEEN_B_TIMER        EQU $30 ; frames left, or the place in her wave
DEF QUEEN_B_CORNER       EQU $31 ; corner she flies to, 0-3
DEF QUEEN_B_DIRECTION    EQU $32 ; 1 or -1, added to QUEEN_B_CORNER
DEF QUEEN_B_CHARGES      EQU $33 ; charges left before she calms down

; DUMB_DRUM: Dumb Drum; also the fields of BOSS
DEF DUMB_DRUM_ROUND      EQU $2e ; round, 0-4: which enemies come out
DEF DUMB_DRUM_TIMER      EQU $2f ; frames until the next step
DEF DUMB_DRUM_COUNT      EQU $30 ; drops or enemies left in this round, or frames of rising and sinking

; K_ROOL: King K. Rool; also the fields of BOSS
DEF K_ROOL_TIMER         EQU $30 ; frames until the next step; for a hop, its number
DEF K_ROOL_MOVES         EQU $31 ; runs, hops or throws left
DEF K_ROOL_STEP          EQU $32 ; how many of them he has done
DEF K_ROOL_CROWN         EQU $33 ; (word) slot of the crown he threw

; CROWN: the thrown crown
DEF CROWN_TIMER          EQU $2e ; frames until it turns back, then until it is caught

; CANNONBALL: a cannonball

; KREDITS: the fake Kredits
DEF KREDITS_Y            EQU $2e ; (word) screen position of the first caption drawn
DEF KREDITS_TIMER        EQU $30 ; (word) frames left
DEF KREDITS_FIRST        EQU $32 ; number of the first caption drawn
DEF KREDITS_CAPTION      EQU $33 ; number of the caption being drawn
DEF KREDITS_SCROLL_TIMER EQU $34 ; frames until they move up a pixel
DEF KREDITS_K_ROOL       EQU $36 ; (word) slot of King K. Rool while he lies there, then the camera position to go back to

; Front-end routines copied to RAM (FE_RAM_NAMES in tools/hints.py)
DEF FE_FarCopy        EQU $c886
DEF FE_FarReadWord    EQU $c8a3
DEF FE_FarReadByte    EQU $c8b9
DEF FE_HDMA           EQU $c8cd
DEF FE_FarCopySprites EQU $c8e7
DEF FE_UpdateSound    EQU $c930
DEF FE_PlaySong       EQU $c94b
DEF FE_VBlankMenuColours EQU $ccf5
DEF FE_OAMDMA         EQU $ff87

; Funky's Fishing's runtime in RAM (FISHING_RAM_NAMES in tools/hints.py)
DEF Fishing_SerialHandler      EQU $cb00
DEF Fishing_FarJump            EQU $cb99
DEF Fishing_FarReturn          EQU $cba7
DEF Fishing_FarReturnKeepFlags EQU $cbb2
DEF Fishing_CopyBytes          EQU $cbcb
DEF Fishing_CopyBytesShort     EQU $cbd4
DEF Fishing_FillBytes          EQU $cbdb
DEF Fishing_FillBytesShort     EQU $cbe3
DEF Fishing_LinkStoreReceived  EQU $cbe9
DEF Fishing_LinkSendNext       EQU $cbff
DEF Fishing_RestartMainLoop    EQU $cc21
DEF Fishing_ReadWordTable51    EQU $cc32
DEF Fishing_PlaySample         EQU $cc4e
DEF Fishing_PlaySong           EQU $cc91
DEF Fishing_VBlank             EQU $cca5
DEF Fishing_STATScroll         EQU $ccc0
DEF Fishing_STATPatch          EQU $ccde
DEF Fishing_STATSample         EQU $cce2
DEF Fishing_SampleBank         EQU $cce3
DEF Fishing_SamplePos          EQU $cce8
DEF Fishing_OAMDMA             EQU $ff80

ENDC
