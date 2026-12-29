"""Names for the object-slot bytes whose meaning depends on the object type.

Offsets $2E-$37 and $3A-$3F of an object slot belong to whatever the object
is: $33 is the barrel a Kong carries, the gray flag of a Krusha or the pause
timer of an oil drum. TYPES gives each type's own names for them; ROUTINES,
OTHER_OBJECT and field_name() say which type a routine is dealing with.

The names come from reading the code that uses each byte. A byte that no
type explains is still written OBJ_VAR_xx.

tools/emit.py writes the constants to include/objects.inc and uses them in
operands (wObjects + CANNON_AIM) and object lists (obj_byte CANNON_AIM, $02).
"""

# type -> (what it is, types whose fields it also has,
#          {offset: (name, size, description)})
TYPES = {
    "PLAYER": ("the player (slot 0)", (), {
        0x2E: ("PLAYER_STATE", 1, "bit 0: the camera follows the Kong, not the ground (swimming, rope, barrel, Enguarde); bit 1: reset the camera's look-ahead (moving platforms, mine cart); bit 2: inside a barrel cannon; bit 3: Squawks is along; bit 6: this roll was extended by a hit; bit 7: hurt, until the contact ends"),
        0x2F: ("PLAYER_LOOK_AHEAD", 1, "camera look-ahead: current (high nibble) and wanted (low nibble)"),
        0x30: ("PLAYER_BLINK_TIMER", 1, "frames left of blinking, when nothing hurts ($3c after a hit); also the wait in Player_EnterInBarrel"),
        0x31: ("PLAYER_LOCK_TIMER", 1, "frames until the joypad steers again (after a hit, or a cannon's CANNON_LOCK_TIME)"),
        0x32: ("PLAYER_COAST_TIMER", 1, "frames before the velocity changes again (the length of a roll, or a cannon's CANNON_COAST_TIME)"),
        0x33: ("PLAYER_HELD_OBJECT", 2, "slot of the barrel, rope, cart or cannon the Kong is using; while riding an animal, the low byte is its crate's OBJ_SPAWN_INDEX"),
        0x35: ("PLAYER_ANIMAL", 1, "animal friend ridden: 0 none, $08 Rambi, $18 Expresso, $28 Enguarde, $38 Winky"),
        0x36: ("PLAYER_ROLL_PAUSE", 1, "frames until the Kong can roll again ($0a)"),
        0x37: ("PLAYER_HOLD_KIND", 1, "0 nothing, 1 barrel, 2 rope, 3 swinging rope, 4 mine cart, 5 barrel cannon, 6 crawling"),
        0x3A: ("PLAYER_ENTRY", 1, "how the level area is entered, from its entrance data: 1 and 2 (launched) in Player_EnterLevel_Begin, 3 in a barrel"),
        0x3B: ("PLAYER_BOUNCES", 1, "enemies bounced on in a row; the eighth gives a life"),
    }),
    "SHOP_KONG": ("the player's slot in a shop", (), {
        0x2F: ("SHOP_BUSY", 1, "1 while something is being shown, so that the joypad does nothing"),
    }),
    "RANGE": ("objects that turn round at a distance from their spawn point (CheckRangeLimit)", (), {
        0x2E: ("RANGE_PLUS", 2, "pixels allowed right of (or below) the spawn point"),
        0x30: ("RANGE_MINUS", 2, "pixels allowed left of (or above) the spawn point"),
    }),
    "EFFECT": ("short-lived objects: the hand slap, a banana flying to the counter, a Kong running off or swapping places", (), {
        0x2E: ("EFFECT_TIMER", 1, "frames until it is deleted"),
    }),

    # ------------------------------------------------------------- bonus games
    "SPELL": ("Kong's Spelling Bonus-style game: the ring", (), {
        0x2E: ("BONUS_PRIZE", 1, "prize shown when won, an index into CarrierObjectTable"),
        0x30: ("SPELL_RADIUS", 1, "radius the ring grows to"),
        0x31: ("SPELL_SPEED", 2, "how fast the ring turns, 1/256 of an angle step per frame"),
        0x33: ("SPELL_ITEMS_LEFT", 1, "items in the ring; counts down as they gather after the game"),
        0x34: ("SPELL_ANGLE", 2, "angle of the ring (in the object list, the low byte is the angle between items)"),
        0x37: ("SPELL_NEXT_LETTER", 1, "number of the letter to touch next"),
        0x3A: ("SPELL_LETTERS_LEFT", 1, "letters still to touch"),
        0x3B: ("BONUS_NEXT_INIT", 2, "object list applied when the prize has been taken, for another round; 0 = none"),
    }),
    "SPELL_LIST": ("the same ring in its object list and while it is set up", ("SPELL",), {
        0x34: ("SPELL_STEP", 1, "angle between two items"),
        0x35: ("SPELL_WORD", 2, "the word: SpellWord_* list of letters and bananas"),
    }),
    "SPELL_ITEM": ("a letter or banana of the ring", (), {
        0x2E: ("BONUS_GAME", 2, "slot of the object that runs the game"),
        0x33: ("SPELL_ITEM_LETTER", 1, "place of the letter in the word; $ff = a banana"),
        0x34: ("SPELL_ITEM_ANGLE", 1, "its place in the ring, an angle"),
        0x35: ("SPELL_ITEM_FRACTION", 1, "fraction of the radius (OBJ_XACCEL) while spreading out or gathering"),
        0x37: ("SPELL_ITEM_PAUSE", 1, "frames until it gathers, longer for later letters"),
    }),
    "MATCH": ("the matching game", (), {
        0x2E: ("BONUS_PRIZE", 1, "prize shown when won, an index into CarrierObjectTable"),
        0x2F: ("MATCH_ORDERED", 1, "1: each item has its own right picture, its MATCH_ITEM_NUMBER; 0: all must match the first one stopped, which becomes BONUS_PRIZE"),
        0x30: ("MATCH_COUNT", 1, "number of items"),
        0x31: ("MATCH_SPACING", 1, "pixels between items"),
        0x32: ("MATCH_LENGTH", 1, "steps in the pattern"),
        0x33: ("MATCH_PATTERN", 2, "MatchPattern_* list: how long each picture shows, and which"),
        0x35: ("MATCH_TOUCHED", 1, "an item was already stopped in this jump; cleared on the ground"),
        0x36: ("MATCH_RESULT", 1, "0 playing, 1 won, 2 lost, 3 the items have flown together"),
        0x37: ("MATCH_MATCHED", 1, "items stopped on the right picture"),
        0x3B: ("BONUS_NEXT_INIT", 2, "object list applied when the prize has been taken, for another round; 0 = none"),
    }),
    "MATCH_ITEM": ("an item of the matching game", (), {
        0x2E: ("BONUS_GAME", 2, "slot of the object that runs the game"),
        0x30: ("MATCH_ITEM_STEP", 1, "place in the pattern"),
        0x31: ("MATCH_ITEM_TIMER", 1, "frames until the next picture, or until the items meet"),
        0x32: ("MATCH_ITEM_PICTURE", 1, "picture showing, an index into CarrierObjectTable; $10 loses"),
        0x33: ("MATCH_ITEM_NUMBER", 1, "1 for the leftmost item, and so on"),
    }),
    "SHUFFLE": ("the shuffling game", (), {
        0x2E: ("BONUS_PRIZE", 1, "prize shown when won, an index into CarrierObjectTable"),
        0x30: ("BONUS_RESULT", 1, "0 playing, 1 won, 2 lost"),
        0x33: ("SHUFFLE_SPOT", 1, "number of the spot with the prize"),
        0x34: ("SHUFFLE_MOVES_LEFT", 1, "moves left before the player may choose"),
        0x35: ("SHUFFLE_DELAY", 1, "frames until the next move"),
        0x3B: ("BONUS_NEXT_INIT", 2, "object list applied when the prize has been taken, for another round; 0 = none"),
    }),
    "SHUFFLE_ITEM": ("a spot of the shuffling game", (), {
        0x2E: ("BONUS_GAME", 2, "slot of the object that runs the game"),
        0x30: ("SHUFFLE_ITEM_NUMBER", 1, "number of the spot"),
    }),
    "STOMP": ("the Klap Trap stomping game", (), {
        0x2E: ("BONUS_PRIZE", 1, "prize shown when won, an index into CarrierObjectTable"),
        0x30: ("BONUS_RESULT", 1, "0 playing, 1 won, 2 lost"),
        0x33: ("STOMP_COUNT", 1, "number of Klap Traps"),
        0x34: ("STOMP_COLOUR", 1, "1: use palette $0c instead of $0b"),
        0x35: ("STOMP_BUNCHES", 1, "banana bunches collected; each is worth one more, and the tenth wins"),
        0x3B: ("BONUS_NEXT_INIT", 2, "object list applied when the prize has been taken, for another round; 0 = none"),
    }),
    "STOMP_ITEM": ("a Klap Trap of the stomping game, or its bananas", (), {
        0x2E: ("BONUS_GAME", 2, "slot of the object that runs the game"),
        0x30: ("STOMP_TIMER", 1, "frames until the Klap Trap turns round or gets up, or the bananas go"),
        0x31: ("STOMP_PAUSE", 1, "frames before it walks again"),
    }),
    "ANIMAL_BONUS": ("the animal token rooms: mask, countdown and count", (), {
        0x2E: ("ANIMAL_BONUS_KIND", 1, "animal, 0-3 as in TOKEN_ANIMAL"),
        0x2F: ("ANIMAL_BONUS_TIMER", 1, "frames until the countdown drops by one"),
        0x30: ("ANIMAL_BONUS_TIME", 1, "countdown, BCD"),
        0x32: ("ANIMAL_BONUS_HUNDRED", 1, "tokens counted towards the next extra life, 0-99"),
    }),
    "MINI_TOKEN": ("a mini animal token flying to the counter", (), {
        0x2E: ("MINI_TOKEN_TIMER", 1, "frames until it arrives"),
    }),
    "BIG_TOKEN": ("the big animal token", (), {
        0x2E: ("BIG_TOKEN_LEFT", 2, "tokens still to add, BCD: it doubles the count"),
    }),

    # ---------------------------------------------------- things to pick up
    "FLYING": ("coins and stickers on their way to the counters", (), {
        0x2F: ("FLY_TIMER", 1, "frames until it arrives (or until the next thing happens)"),
    }),
    "STICKER": ("a sticker", ("FLYING",), {
        0x2E: ("STICKER_NUMBER", 1, "sticker 1-3 of the world"),
    }),
    "STICKER_BUNCH": ("bananas in place of a sticker", (), {
        0x2F: ("STICKER_BUNCH_NUMBER", 1, "sticker 1-3 of the world it hides"),
    }),
    "KONG_LETTER": ("a KONG letter", ("FLYING",), {
        0x2E: ("LETTER_BIT", 1, "bit of the letter: $10 K, $20 O, $40 N, $80 G; $01, $02, $04, $08 in the letters of the other two sets"),
    }),
    "TOKEN": ("an animal token", (), {
        0x2E: ("TOKEN_UNREAD", 1, "always 8; nothing reads it"),
        0x2F: ("TOKEN_ANIMAL", 1, "0 Rambi, 1 Expresso, 2 Enguarde, 3 Winky"),
        0x30: ("TOKEN_BIT", 1, "4 shifted left by TOKEN_ANIMAL; nothing reads it"),
        0x31: ("TOKEN_FLY_TIMER", 1, "frames until it reaches the counter"),
    }),
    "BUNCH": ("a banana bunch", (), {
        0x2E: ("BUNCH_COUNT", 1, "bananas in the bunch"),
        0x2F: ("BUNCH_TIMER", 1, "frames until the next banana flies off"),
    }),
    "BALLOON": ("an extra life balloon", ("FLYING",), {
        0x2E: ("BALLOON_LIVES", 1, "lives it gives"),
        0x35: ("BALLOON_FLAG", 1, "level flag: once it is set the balloon has been taken and is deleted; 0 = none"),
    }),
    "FUEL_BARREL": ("a fuel barrel", (), {
        0x2E: ("FUEL_AMOUNT", 2, "fuel it adds to wLevelTimer"),
    }),
    "HUD": ("the counters at the top of the screen", (), {
        0x2E: ("HUD_SHOW", 1, "wHUDFlags when it came up; the high nibble says which item"),
        0x2F: ("HUD_COUNT", 1, "count to draw"),
        0x32: ("HUD_TIMER", 1, "frames until it goes away, or the reward's next step"),
        0x33: ("HUD_REWARD", 2, "slot of the reward being shown"),
    }),

    # ------------------------------------------------- barrels and scenery
    "BARREL": ("barrels that can be carried", (), {
        0x2E: ("BARREL_TYPE", 1, "0 DK barrel, 1 wooden, 2 steel, 3 TNT, 4 star barrel (DKBarrel_Touch then reuses the byte as SPARKLE_TIMER)"),
        0x2F: ("BARREL_FRAGILE", 1, "bit 0: breaks where it lands instead of rolling"),
        0x31: ("BARREL_FUSE", 1, "frames until it breaks by itself"),
        0x32: ("BARREL_BOUNCES", 1, "walls a steel barrel has bounced off; the fourth ends it"),
    }),
    "DK_BARREL": ("a DK barrel, waiting", ("BARREL",), {
        0x32: ("DK_BARREL_CALL", 1, "frames until it calls again when only one Kong is left"),
    }),
    "BARREL_TIMED": ("a barrel being opened or handed out", (), {
        0x2E: ("BARREL_TIMER", 1, "frames until the partner appears, or the next barrel"),
    }),
    "SPARKLE": ("the star barrel's sparkle", (), {
        0x2E: ("SPARKLE_TIMER", 1, "frames left"),
    }),
    "CANNON": ("a barrel cannon", ("RANGE",), {
        0x32: ("CANNON_AIM", 1, "direction it fires (low nibble) and rests (high nibble), in 1/16 turns"),
        0x33: ("CANNON_TURN_SPEED", 1, "how fast it turns"),
        0x34: ("CANNON_LAUNCH_SPEED", 2, "speed the Kong leaves with"),
        0x36: ("CANNON_COAST_TIME", 1, "copied to PLAYER_COAST_TIMER"),
        0x37: ("CANNON_LOCK_TIME", 1, "copied to PLAYER_LOCK_TIMER"),
        0x3A: ("CANNON_CAMERA", 2, "wCameraPlayerX (low byte) and wCameraPlayerY while the Kong is inside"),
        0x3C: ("CANNON_OPTIONS", 1, "bit 0: moves while empty; bit 1: moves while loaded; bit 3: blast barrel, fires by itself; bit 5: turns by itself; bit 6: swings until A is pressed; bit 7: gone after one shot"),
    }),
    "ENTRANCE": ("entrances to other areas, and the walls in front of them", (), {
        0x2E: ("ENTRANCE_TO", 2, "LevelEntrance_* it leads to"),
        0x30: ("ENTRANCE_BACK", 2, "LevelEntrance_* the player comes back to"),
        0x32: ("ENTRANCE_PATCH", 2, "MapPatch_* applied once it is open; 0 = none"),
        0x34: ("ENTRANCE_BUTTONS", 1, "hJoyHeld bits, one of which must be held; 0 = none"),
        0x35: ("ENTRANCE_FLAG", 1, "number of its level flag, which remembers that it is open; 0 = none"),
        0x36: ("ENTRANCE_OPTIONS", 1, "bit 0: does not look at its flag; bit 1: only for animation state $0a"),
        0x37: ("ENTRANCE_SOUND", 1, "0 on the first frame of waiting for the opening sound, then 1"),
    }),
    "RETURN_EXIT": ("the way back out of a hidden area", (), {
        0x2E: ("RETURN_BUTTONS", 1, "hJoyHeld bits, one of which must be held; 0 = none"),
    }),
    "BURIED": ("a spot in the ground with something in it", (), {
        0x2E: ("BURIED_ITEM", 1, "what is in it, an index for InitBuriedItem; bit 7: it comes out to the left"),
        0x2F: ("BURIED_SLAP", 1, "1: a hand slap opens it as well"),
        0x30: ("BURIED_PATCH", 2, "MapPatch_* applied when it is opened by landing on it; 0 = none"),
    }),
    "BLACK_DRUM": ("a drum that sends out enemies", (), {
        0x2E: ("DRUM_OPTIONS", 1, "bit 0: blocks the way from the side; bits 1-2: can be blown up (bit 2: and changes the map); bit 7: its flames hurt"),
        0x2F: ("DRUM_PATCH", 2, "MapPatch_* applied when it is blown up"),
        0x31: ("DRUM_SCRIPT", 2, "place in its ObjScript_*"),
        0x33: ("DRUM_LIMIT", 1, "enemies it may have out at once"),
        0x34: ("DRUM_TIMER", 1, "frames until the next script step"),
    }),
    "OIL_DRUM": ("a burning oil drum", (), {
        0x2E: ("DRUM_OPTIONS", 1, "bit 0: blocks the way from the side; bits 1-2: can be blown up (bit 2: and changes the map); bit 7: its flames hurt"),
        0x31: ("DRUM_SCRIPT", 2, "place in its ObjScript_*"),
        0x33: ("OIL_DRUM_TIMER", 1, "frames until the next script step"),
    }),
    "ROPE": ("a rope", ("RANGE",), {
        0x32: ("ROPE_SPEED", 2, "added to the Kong's climbing speed"),
        0x34: ("ROPE_BOTTOM", 2, "lowest place to hold, in pixels below the rope's own position"),
        0x36: ("ROPE_TOP", 2, "highest place to hold, likewise"),
    }),
    "SWING": ("a swinging rope", (), {
        0x2E: ("SWING_POSITION", 2, "place in the swing; the high byte picks the frame"),
        0x30: ("SWING_RELEASE_TIMER", 1, "frames until it can be held again"),
        0x31: ("SWING_MOVING", 1, "bit 0: it swings by itself or has been held"),
    }),
    "TIRE": ("a tire that rolls", (), {
        0x2E: ("TIRE_ROLL", 2, "distance rolled, which picks the frame"),
    }),
    "LOOP_ELEVATOR": ("one of the platforms that follow each other", (), {
        0x2E: ("ELEVATOR_SPACING", 2, "pixels between two platforms"),
        0x30: ("ELEVATOR_NEXT", 2, "slot of the next one; 0 = last"),
    }),
    "PLATFORM": ("platforms that follow a track", (), {
        0x2E: ("PLATFORM_SCRIPT", 2, "place in its ObjScript_*"),
        0x32: ("PLATFORM_FLAGS", 1, "bit 0: the player has stood on it; bit 1: hold the camera back afterwards (PLATFORM_CAMERA)"),
        0x33: ("PLATFORM_CAMERA", 1, "frames for which PLAYER_STATE bit 1 stays set"),
    }),
    "FUEL_PLATFORM": ("the platform that runs on fuel", ("PLATFORM",), {
        0x30: ("FUEL_LEFT", 2, "fuel in the tank"),
        0x34: ("FUEL_TO_ADD", 2, "fuel from barrels, still to be added"),
        0x36: ("FUEL_GAUGE", 1, "gauge step last drawn"),
    }),
    "ARROW_PLATFORM": ("the platform with an arrow", ("PLATFORM",), {
        0x2E: ("ARROW_TIMER", 2, "frames until it falls (only the low byte counts down)"),
        0x36: ("ARROW_XVEL", 2, "its X velocity once it moves (Y: OBJ_ANIM_WORD)"),
    }),
    "MINE_CART": ("mine carts", (), {
        0x2E: ("CART_SPEED", 1, "which column of SlopeVelocities it uses"),
        0x2F: ("CART_SLOPE", 1, "slope whose animation is showing"),
        0x33: ("CART_RIDER", 2, "slot of the Krash riding in it"),
    }),
    "SWITCH_BARREL": ("the barrels that switch the lights", (), {
        0x2E: ("SWITCH_TIME", 2, "wLevelTimer after a touch"),
        0x30: ("SWITCH_PAUSE", 1, "frames until it can be touched again"),
    }),
    "LEVEL_TIMER": ("the objects that follow wLevelTimer", (), {
        0x2E: ("TIMER_LAST", 2, "wLevelTimer one frame ago"),
    }),
    "BRIGHTNESS": ("the objects that set the brightness", (), {
        0x2E: ("FADE_BRIGHTNESS", 1, "copied to wPaletteBrightness"),
        0x2F: ("FADE_UPDATE", 1, "copied to wPaletteUpdate"),
    }),
    "CRATE": ("an animal crate", (), {
        0x2E: ("CRATE_ANIMAL", 1, "0 Rambi, 1 Expresso, 2 Enguarde, 3 Winky"),
    }),
    "SHOP": ("the objects of the shops", (), {
        0x2E: ("SHOP_TIMER", 1, "frames until something happens"),
    }),
    "PLANE": ("Funky's plane in his shop", (), {
        0x2E: ("PLANE_BASE_Y", 1, "middle of its bobbing"),
        0x2F: ("PLANE_ANGLE", 1, "place in its bobbing"),
    }),

    # -------------------------------------------------------------- enemies
    "KRITTER": ("Kritters", ("RANGE",), {
        0x32: ("KRITTER_SCRIPT", 2, "place in its ObjScript_*"),
        0x34: ("KRITTER_TIMER", 2, "frames until the next script step (the low byte), or the Y velocity of the next jump"),
        0x36: ("KRITTER_SAVED_X", 2, "X position the script stored"),
    }),
    "KRITTER_JUMP": ("Kritters that only jump", (), {
        0x2E: ("KRITTER_JUMP_SPEED", 2, "Y velocity of a jump"),
    }),
    "KLAPTRAP": ("Klap Traps", ("RANGE",), {
        0x32: ("KLAPTRAP_JUMPS", 1, "bit 0: jumps when A is pressed"),
    }),
    "KRUSHA": ("Krushas", ("RANGE",), {
        0x32: ("KRUSHA_LAUGH_TIMER", 1, "frames until it walks on"),
        0x33: ("KRUSHA_GRAY", 1, "bit 0: the gray kind, which Donkey Kong's jump cannot beat"),
    }),
    "KLUMP": ("Klump", ("RANGE",), {
        0x32: ("KLUMP_RECOIL_TIMER", 1, "frames until it walks on"),
    }),
    "ZINGER_ORBIT": ("Zingers that swing on part of a circle", (), {
        0x2E: ("ZINGER_ANGLE_A", 1, "angle where it turns back"),
        0x2F: ("ZINGER_ANGLE_B", 1, "the other one"),
    }),
    "NECKY": ("Neckies that throw nuts", (), {
        0x2E: ("NECKY_SCRIPT", 2, "place in its ObjScript_*"),
        0x30: ("NECKY_TIMER", 2, "frames until the next script step (the low byte), or the X velocity of the next nut"),
    }),
    "COCONUT": ("a bouncing coconut", (), {
        0x2E: ("COCONUT_TIMER", 1, "frames until it looks for the ground"),
    }),
    "MINI_NECKY": ("Mini-Neckies", (), {
        0x2E: ("MINI_NECKY_SCRIPT", 2, "place in its ObjScript_*"),
        0x30: ("MINI_NECKY_TIMER", 1, "frames until the next script step, or how far above its base it flies"),
        0x32: ("MINI_NECKY_BASE_Y", 2, "Y position it started from"),
    }),
    "MANKY": ("Manky Kongs", (), {
        0x2E: ("MANKY_SCRIPT", 2, "place in its ObjScript_*"),
        0x30: ("MANKY_TIMER", 2, "frames until the next script step (the low byte), or the X velocity of the next barrel"),
        0x33: ("MANKY_BARREL", 2, "slot of the barrel in its hands; 0 = none"),
        0x36: ("MANKY_OPTIONS", 1, "bit 0: does not turn towards the player"),
    }),
    "ARMY": ("Army", (), {
        0x2E: ("ARMY_IDLE_TIME", 1, "frames it stays uncurled"),
        0x2F: ("ARMY_ROLL_TIME", 1, "frames it rolls"),
        0x30: ("ARMY_TIMER", 1, "frames until it changes"),
        0x31: ("ARMY_UNCURLED", 1, "1 while a roll can beat it"),
        0x32: ("ARMY_RECOIL_TIMER", 1, "frames until it recovers from a hit"),
    }),
    "BITESIZE": ("Bitesizes", ("RANGE",), {
        0x32: ("BITESIZE_BASE_Y", 2, "middle of its wave"),
        0x34: ("BITESIZE_ANGLE", 1, "place in the wave"),
    }),
    "SQUIDGE": ("Squidges", (), {
        0x2E: ("SQUIDGE_SPEED", 2, "X velocity of a stroke"),
    }),
    "CLAMBO": ("Clambos", (), {
        0x2E: ("CLAMBO_SCRIPT", 2, "place in its ObjScript_*"),
        0x30: ("CLAMBO_TIMER", 1, "frames until the next script step"),
    }),
    "CROCTOPUS": ("Croctopuses", (), {
        0x2E: ("CROCTOPUS_SCRIPT", 2, "place in its ObjScript_*"),
        0x30: ("CROCTOPUS_LEFT", 1, "it wakes when the player is between these four edges, in 32-pixel units"),
        0x31: ("CROCTOPUS_RIGHT", 1, "right edge"),
        0x32: ("CROCTOPUS_ABOVE", 1, "upper edge"),
        0x33: ("CROCTOPUS_BELOW", 1, "lower edge"),
    }),
    "MILLSTONE": ("millstones", ("RANGE",), {
        0x33: ("MILLSTONE_RIDER", 2, "slot of the Gnawty in it"),
    }),
    "MILLSTONE_SCRIPTED": ("millstones that follow a script", ("MILLSTONE",), {
        0x2E: ("MILLSTONE_SCRIPT", 2, "place in its ObjScript_*"),
    }),

    # --------------------------------------------------------------- bosses
    "BOSS": ("fields that several bosses share", (), {
        0x2E: ("BOSS_HITS", 1, "hits taken; the second fight of a kind starts at 5"),
        0x2F: ("BOSS_GUARD", 1, "1 while a hit does not count (King K. Rool: while touching him hurts)"),
        0x37: ("BOSS_NUMBER", 1, "0-6 in world order; nothing reads it"),
    }),
    "GNAWTY_BOSS": ("Very Gnawty and Really Gnawty", ("BOSS",), {
        0x30: ("GNAWTY_TIMER", 1, "frames until the next hop"),
        0x31: ("GNAWTY_ANGRY_HOPS", 1, "high hops left after a hit (Really Gnawty)"),
        0x35: ("BOSS_KIND", 1, "bit 0: 0 a Gnawty, 1 a Necky"),
    }),
    "NECKY_BOSS": ("Master Necky and Master Necky Snr.", ("BOSS",), {
        0x30: ("NECKY_BOSS_ANGLE", 1, "place in its bobbing"),
        0x31: ("NECKY_BOSS_BASE_Y", 1, "middle of its bobbing, on the screen"),
        0x32: ("NECKY_BOSS_REACH", 1, "frames it has come in for, up to $70"),
        0x33: ("NECKY_BOSS_NUTS", 1, "nuts left to spit before it withdraws"),
        0x34: ("NECKY_BOSS_PAUSE", 1, "frames until it withdraws"),
        0x35: ("BOSS_KIND", 1, "bit 0: 0 a Gnawty, 1 a Necky"),
        0x36: ("NECKY_BOSS_STATE", 1, "what to go back to after a recoil: 0 entering, 1 spitting, 2 pausing, 3 withdrawing"),
    }),
    "NECKY_NUT": ("Master Necky's nut", (), {
        0x2E: ("BOUNCED", 1, "1 once it has bounced and falls out of the level"),
    }),
    "QUEEN_B": ("Queen B.", ("BOSS",), {
        0x30: ("QUEEN_B_TIMER", 1, "frames left, or the place in her wave"),
        0x31: ("QUEEN_B_CORNER", 1, "corner she flies to, 0-3"),
        0x32: ("QUEEN_B_DIRECTION", 1, "1 or -1, added to QUEEN_B_CORNER"),
        0x33: ("QUEEN_B_CHARGES", 1, "charges left before she calms down"),
    }),
    "DUMB_DRUM": ("Dumb Drum", ("BOSS",), {
        0x2E: ("DUMB_DRUM_ROUND", 1, "round, 0-4: which enemies come out"),
        0x2F: ("DUMB_DRUM_TIMER", 1, "frames until the next step"),
        0x30: ("DUMB_DRUM_COUNT", 1, "drops or enemies left in this round, or frames of rising and sinking"),
    }),
    "K_ROOL": ("King K. Rool", ("BOSS",), {
        0x30: ("K_ROOL_TIMER", 1, "frames until the next step; for a hop, its number"),
        0x31: ("K_ROOL_MOVES", 1, "runs, hops or throws left"),
        0x32: ("K_ROOL_STEP", 1, "how many of them he has done"),
        0x33: ("K_ROOL_CROWN", 2, "slot of the crown he threw"),
    }),
    "CROWN": ("the thrown crown", (), {
        0x2E: ("CROWN_TIMER", 1, "frames until it turns back, then until it is caught"),
    }),
    "CANNONBALL": ("a cannonball", (), {
        0x2E: ("BOUNCED", 1, "1 once it has bounced and falls out of the level"),
    }),
    "KREDITS": ("the fake Kredits", (), {
        0x2E: ("KREDITS_Y", 2, "screen position of the first caption drawn"),
        0x30: ("KREDITS_TIMER", 2, "frames left"),
        0x32: ("KREDITS_FIRST", 1, "number of the first caption drawn"),
        0x33: ("KREDITS_CAPTION", 1, "number of the caption being drawn"),
        0x34: ("KREDITS_SCROLL_TIMER", 1, "frames until they move up a pixel"),
        0x36: ("KREDITS_K_ROOL", 2, "slot of King K. Rool while he lies there, then the camera position to go back to"),
    }),
}

# Start of a routine's name (or of an object list's, without ObjInit_) ->
# type of the object bc points to. The longest match wins.
ROUTINES = {
    "Player": "PLAYER", "Diddy_": "PLAYER", "Obj_GetFacingOffset": "PLAYER",
    "Player_ExitFade": "BRIGHTNESS", "Player_SwapKongs": "EFFECT",
    "HurtPlayer": "EFFECT", "HurtKong_RunAway": "EFFECT", "SwapKongs_Partner": "EFFECT",
    "Obj_MoveForTime": "EFFECT", "HandSlap_Hitbox": "EFFECT",
    "CheckRangeLimit": "RANGE", "GroundEnemy": "RANGE", "Rockkroc": "RANGE", "Chomps": "RANGE",
    "Zinger_Patrol": "RANGE", "Necky_FlyPatrol": "RANGE", "Elevator": "RANGE", "Tire_Top": "RANGE",
    "DrawRope": "ROPE",
    "SpellBonus": "SPELL", "SpellBonus_Item": "SPELL_ITEM", "SpellBonus_Letter": "SPELL_ITEM",
    "SpellBonus_BlueBanana": "SPELL_ITEM", "SpellBonus_GreenBanana": "SPELL_ITEM",
    "SpellBonus_CheckTouch": "SPELL_ITEM",
    "MatchBonus": "MATCH", "MatchBonus_Item": "MATCH_ITEM",
    "ShuffleBonus": "SHUFFLE", "ShuffleBonus_Spot": "SHUFFLE_ITEM",
    "StompBonus": "STOMP", "StompBonus_Klaptrap": "STOMP_ITEM", "StompBonus_Bananas": "STOMP_ITEM",
    "BonusPrize": "SHUFFLE", "Bonus_ShowPrize": "SHUFFLE",
    "TileAnimator": "ANIMAL_BONUS", "AnimalBonus": "ANIMAL_BONUS", "SpawnAnimalMask": "ANIMAL_BONUS",
    "MiniAnimalToken": "MINI_TOKEN", "BigAnimalToken": "BIG_TOKEN",
    "BonusCoin": "FLYING", "Sticker_": "STICKER", "StickerPad": "STICKER",
    "StickerBananaBunch": "STICKER_BUNCH", "KongLetter": "KONG_LETTER", "AnimalToken": "TOKEN",
    "BananaBunch": "BUNCH", "CollectedBanana": "EFFECT", "SpawnCollectedBanana": "EFFECT",
    "ExtraLifeBalloon": "BALLOON", "FuelBarrel": "FUEL_BARREL", "HUD_": "HUD",
    "Barrel": "BARREL", "BreakBarrel": "BARREL", "MankyBarrel": "BARREL", "DKBarrel": "BARREL",
    "DKBarrel_Wait": "DK_BARREL", "DKBarrel_Open": "BARREL_TIMED", "BarrelSupply": "BARREL_TIMED",
    "StarBarrel": "BARREL", "StarBarrel_Sparkle": "SPARKLE", "BarrelCannon": "CANNON",
    "Entrance": "ENTRANCE", "OpenedWall": "ENTRANCE", "BreakableWall": "ENTRANCE", "SetLevelFlag": "ENTRANCE",
    "ReturnExit": "RETURN_EXIT", "BuriedItem": "BURIED",
    "BlackDrum": "BLACK_DRUM", "RunBlackDrumScript": "BLACK_DRUM", "OilDrum": "OIL_DRUM",
    "Rope": "ROPE", "SwingingRope": "SWING", "Tire": "TIRE",
    "LoopElevator": "LOOP_ELEVATOR", "Platform_": "PLATFORM", "TrackPlatform": "PLATFORM",
    "FuelPlatform": "FUEL_PLATFORM", "ArrowPlatform": "ARROW_PLATFORM",
    "MineCart": "MINE_CART", "SpawnMineCart": "MINE_CART",
    "StopGoBarrel": "SWITCH_BARREL", "OnOffBarrel": "SWITCH_BARREL", "SwitchBarrel": "SWITCH_BARREL",
    "StopGoTimer": "LEVEL_TIMER", "LightsTimer": "LEVEL_TIMER",
    "SetBrightness": "BRIGHTNESS", "LevelFadeIn": "BRIGHTNESS",
    "AnimalCrate": "CRATE", "Shop_": "SHOP", "FunkysPlane": "PLANE",
    "Kritter": "KRITTER", "RunKritterScript": "KRITTER", "Kritter_Jump": "KRITTER_JUMP",
    "Kritter_JumpStart": "KRITTER",
    "Klaptrap": "KLAPTRAP", "Krusha": "KRUSHA", "Klump": "KLUMP", "Zinger_Move2": "ZINGER_ORBIT",
    "Necky_Throw": "NECKY", "RunNeckyScript": "NECKY", "BouncingCoconut": "COCONUT",
    "MiniNecky": "MINI_NECKY", "MankyKong": "MANKY", "RunMankyKongScript": "MANKY",
    "Army": "ARMY", "Bitesize": "BITESIZE", "Squidge": "SQUIDGE",
    "Clambo": "CLAMBO", "RunClamboScript": "CLAMBO", "Croctopus": "CROCTOPUS", "RunCroctopusScript": "CROCTOPUS",
    "Millstone": "MILLSTONE", "Millstone_Scripted": "MILLSTONE_SCRIPTED", "RunMillstoneScript": "MILLSTONE_SCRIPTED",
    "VeryGnawty": "GNAWTY_BOSS", "ReallyGnawty": "GNAWTY_BOSS", "StompBoss": "GNAWTY_BOSS",
    "MasterNecky": "NECKY_BOSS", "MasterNecky_Nut": "NECKY_NUT", "QueenB": "QUEEN_B",
    "MasterNecky_Init": "BOSS", "MasterNeckySnr_Init": "BOSS",
    "DumbDrum": "DUMB_DRUM", "KingKRool": "K_ROOL", "Crownerang": "CROWN", "Cannonball": "CANNONBALL",
    "KingKRool_FakeDefeat": "KREDITS", "KingKRool_AfterKredits": "KREDITS", "KingKRool_Kredits": "KREDITS",
}

# The same for the object de points to, in routines that deal with two
OTHER_OBJECT = {
    "SpellBonus": "SPELL", "MatchBonus": "MATCH", "ShuffleBonus": "SHUFFLE", "StompBonus": "STOMP",
    "MineCartKrash": "MINE_CART", "Player_InMineCart": "MINE_CART",
    "Player_OnRope": "ROPE", "Player_OnSwingingRope": "SWING", "Player_LetGoOfRope": "SWING",
    "BlackDrum_Touch": "BARREL", "Millstone": "MILLSTONE",
}

# (routine, offset) -> type, where one routine mixes two
EXCEPTIONS = {
    ("SpellBonus", 0x35): "SPELL_LIST",
    ("CheckPlayerAttack", 0x33): "KRUSHA",  # after a test for OBJ_KIND 7
}

# (routine, local label) -> type that bc points to from that label on: the
# games' setup loops, which fill in new items
PARTS = {
    ("SpellBonus", ".next_item"): "SPELL_ITEM", ("SpellBonus_Main", ".run"): "SPELL_ITEM",
    ("MatchBonus", ".next_item"): "MATCH_ITEM", ("ShuffleBonus", ".next_spot"): "SHUFFLE_ITEM",
    ("StompBonus", ".next_klaptrap"): "STOMP_ITEM",
}


def lookup(table, name):
    best = None
    for prefix in table:
        if name.startswith(prefix) and (best is None or len(prefix) > len(best)):
            best = prefix
    return table[best] if best else None


def fields(typ):
    """All fields of a type: those of its base types, then its own."""
    _, bases, own = TYPES[typ]
    out = {}
    for b in bases:
        out.update(fields(b))
    out.update(own)
    return out


def field_name(typ, f):
    """Name of offset f in objects of this type, or None."""
    if typ is None:
        return None
    t = fields(typ)
    if f in t:
        return t[f][0]
    if f - 1 in t and t[f - 1][1] == 2:
        return t[f - 1][0] + " + 1"
    return None


def constants():
    """[(type, description, [(name, offset, size, description), ...])], each
    constant once, checking that a name always means the same offset."""
    seen, out = {}, []
    for typ, (what, _, own) in TYPES.items():
        rows = []
        for f, (n, sz, d) in sorted(own.items()):
            if n in seen:
                assert seen[n] == f, "%s is both $%02x and $%02x" % (n, seen[n], f)
                continue
            seen[n] = f
            rows.append((n, f, sz, d))
        out.append((typ, what, rows))
    return out
