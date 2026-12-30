"""What becomes of which DKC2 sprite: colours, frames, animation scripts and hitboxes. Written by hand; the pictures
themselves are read from the GBA ROM when the game is built (sprites_convert.py).

What the first game has a sprite for keeps that sprite (docs/sprites.md); here is only the rest, at the size it has on
the GBA, which is about the size of the first game's own.

Colours. Slots 0-3 of the object palettes hold the same four palettes in every level: the first game's three (yellow,
brown, Diddy's red) and Dixie's pink. Any sprite may use them, whatever palette its object has. An object can have one
more palette of its own (Group.own), which AllocObjPalette loads when the first such object appears.

Scripts are strings of
    3:0-15       frames of GBA animation 3 of the group's bank; 0-15/2 every second one, 5-0 backwards, 1,2,7 a list
    b32/0:3      a frame of another bank
    f:Diddy_Walk:1-6    Frame_Diddy_Walk_1 to _6 of the first game; without the last part Frame_Diddy_Walk
    land:0-7     pictures of Donkey Kong Land 2 (Group.land2)
    art:CHECK@x,y   a drawing from ART, at (x, y), only after a &
    A&B@x,y      frame A with frame B in front of it, moved by (x, y); B may be a list as long as A
    s:3          frames per step, less one (OBJ_ANIM_SPEED): 3 shows each picture for 4 frames
    at:x,y       from here on, pictures are moved by (x, y), and by Group.dy no more
    h:NAME       hitbox            |        the loop starts here
    !            anim_clear_flag   >Name    go on with that script of the group (>=Label: any label)
    3:0v         the frame upside down
    3:0r24@x,y   moved by (x, y), then turned clockwise by 24 / 256 about the object's position
    A&cut:B      frame A without what B covers
    flip         turn round        held     from here on, the held object follows the Kong's hands
    pos:x,y      anim_var38        sfx:c,n  sound effect n on channel c
A script without `|` or `>` keeps its last picture.
"""
import importlib
import os

# Letters of the colours. A palette is a string of three letters: colours 1-3.
COLOURS = {
    "D": (4, 1, 0),                                              # the dark of every palette stands in for this one
    "g": (19, 12, 0), "y": (31, 31, 0),                          # gold, yellow
    "r": (15, 3, 3), "T": (31, 12, 12), "b": (16, 4, 0),         # Diddy's red, skin, brown
    "p": (31, 7, 28), "h": (31, 19, 12),                         # pink; Dixie's skin in the light
    "R": (31, 0, 0), "m": (13, 0, 0),                            # reds
    "G": (5, 5, 5), "s": (11, 11, 11), "w": (26, 26, 26), "W": (31, 31, 29),        # greys, white
    "n": (11, 17, 3), "N": (24, 28, 12),                         # greens
    "l": (8, 11, 31), "L": (25, 22, 31),                         # blue, lilac
    "c": (7, 20, 21), "C": (19, 31, 31),                         # teal, ice
    "v": (10, 8, 20), "V": (23, 22, 30),                         # violets
    "B": (1, 1, 12), "o": (31, 15, 1),                           # dark blue; orange (only looked for, in no palette)
    "O": (25, 11, 1), "e": (31, 23, 11),                         # orange, cream
    "k": (7, 19, 3), "Y": (31, 28, 6), "q": (29, 5, 2), "M": (13, 0, 2),            # DKC2's animals: green, yellow, reds
    "a": (5, 5, 6), "t": (17, 16, 20),                           # steel
    "K": (0, 0, 0), "x": (3, 16, 3),                             # the Kremling of the world map
    "+": (15, 28, 4),                                            # Squawks's light green
    "j": (19, 4, 0),                                             # the first game's Zinger, with K and y
}
# Without Donkey Kong Land 2's ROM the greens and oranges are shown as the first game's artists chose them: a deeper middle, and yellow
# or orange as the light, not a paler shade of the same colour (docs/style.md). Which pixel gets which is the same
TWO_ROMS = {"n": (9, 16, 1), "N": (30, 30, 0), "O": (23, 9, 0), "e": (31, 24, 0), "+": (24, 30, 0)}
# name: (colours, first colour as shown, palette number in bank $80)
PALETTES = {
    "YELLOW": ("Dgy", (7, 2, 0), 0x00),                          # the first game's; so are BROWN, RED, GREY, BRIGHT
    "BROWN": ("DbT", (4, 1, 0), 0x01),
    "RED": ("rDT", (15, 3, 3), 0x02),
    "PINK": ("bph", (12, 4, 1), 0x3B),
    "GREY": ("Gsw", (5, 5, 5), 0x03),
    "BRIGHT": ("mRT", (13, 0, 0), 0x04),
    "ORANGE": ("DOe", (8, 2, 0), 0x3C),
    "GREEN": ("DnN", (2, 5, 0), 0x3D),
    "BLUE": ("BlL", (2, 1, 11), 0x3E),
    "TEAL": ("DcC", (1, 6, 7), 0x18),
    "VIOLET": ("DvV", (3, 1, 8), 0x1C),
    "BURST": ("RyW", (26, 0, 0), 0x16),                          # the letter on a Bonus Barrel
    # one palette for a whole animal, as the first game's have
    "SQUITTER": ("DqW", (4, 1, 0), 0x22),
    "RATTLY": ("MkY", (13, 0, 2), 0x28),
    "SQUAWKS": ("Dk+", (2, 5, 0), 0x2D),
    "STEAM": ("swW", (17, 17, 19), 0x31),                        # white: only its edges are dark
    "KROCKHEAD": ("DqY", (8, 0, 0), 0x32),                       # the red one, a springboard
    "STEEL": ("atW", (5, 5, 6), 0x33),                           # Kutlass and his swords
    "ZINGER": ("Kjy", (0, 0, 0), 0x0A),                          # the first game's
    "ZINGERRED": ("KmR", (0, 0, 0), 0x2C),                       # it has none; Queen B.'s, who is not in this game
    "KROOK": ("DOW", (4, 1, 0), 0x1D),                           # his coat, his hooks
    "KROWHEAD": ("qOe", (29, 5, 2), 0x2F),                       # his face
    "KREMLING": ("KxW", (0, 0, 0), 0x23),                        # icon in the bonus rooms (objects_text.py)
}
OURS = ["PINK", "ORANGE", "GREEN", "BLUE", "TEAL", "VIOLET", "BURST", "SQUITTER", "RATTLY", "SQUAWKS", "KREMLING", "STEAM", "KROCKHEAD", "STEEL", "ZINGERRED", "KROOK", "KROWHEAD"]    # written into bank $80; the others are there
FIXED = ["YELLOW", "BROWN", "RED", "PINK"]      # object palette slots 0-3 of every level

# GBA bank -> what its palette's colours 1-15 become ("." is left out), and weights of colours in the vote.
LETTERS = {
    363: ("qqeOOOeGGsssWWW", {1: 1.5, 2: 1.5}),                  # Krow's head
    262: ("DDDDDggggDDDDDD", {}), 264: ("DDDDDggggDDDDDD", {}), 265: ("DDDDDggggDDDDDD", {}),        # pictures on the crates
    0: ("DDDrTTTTTTrrrDT", {}),                                  # Diddy, as the first game has him: his fur is the dark
    1: ("DbbbThhDgypppDh", {}),                                  # Dixie: brown fur, two shades of skin
    35: ("RRyyyWWyyRRRRRy", {}), 36: ("RRyyyWWyyRRRRRy", {}),    # the letters B and W: white on a red and yellow burst
    267: ("DDbbbbbRmmDTTTT", {}),
    351: ("DDDOOOOOOeeeeee", {}),                                # where Kleever's fire bursts
    243: ("DDbbbTTDbbTDbTT", {}),                                # Kudgel's club
    271: ("GGssswwwwwwRRww", {}), 273: ("DqqqqqqqqqqWWWW", {}), 274: ("BBllLLLLLlLLLlL", {}), 270: ("DnnnNNbTTTTTbTN", {}),
    300: ("DDnnNNNNNNNDDDN", {}), 272: ("DnnnNNDDDNDnNNN", {}),  # Krockhead and Rattly on barrels
    275: ("GGGGGGGGGGswwWW", {}),
    298: ("DrrrTTTTTTrTTDT", {}), 299: ("DbbTTTTgyypppDy", {}),  # the Kongs' heads on their barrels
}


# Drawn by hand
ART = {
    "CHECK": [".........DD",
              "........DD.",
              "DD.....DD..",
              "DDD...DD...",
              ".DDD.DD....",
              "..DDDD.....",
              "...DD......"],
    # in place of the B on Donkey Kong Land 2's Bonus Barrel
    "W": ["RRRRRRRRRR",
          "WWRRRRRRWW",
          "WWRRRRRRWW",
          "WWRRWWRRWW",
          "WWRRWWRRWW",
          "WWRWWWWRWW",
          "WWRWWWWRWW",
          "WWWWRRWWWW",
          "WWWRRRRWWW",
          "RWWRRRRWWR",
          "RRRRRRRRRR"],
}


class Group:
    """Animations that share a bank, palettes and a name: scripts become Anim_Dkc2_<name>_<script>."""

    def __init__(self, name, bank, palettes, scripts, own=None, letters=None, cost=None, threshold=4, scale=1.0,
                 cls="", note="", dy=0, line=6, outline=False, last=None, scales=None, strong="",
                 land2=None, second=None, slots=None, part=None):
        self.name, self.bank, self.palettes, self.scripts, self.own = name, bank, palettes, scripts, own
        self.letters = {bank: letters} if letters else {}
        self.cost, self.threshold, self.scale, self.line = cost, threshold, scale, line
        self.dy = dy                                             # pictures are drawn this much lower
        self.outline = outline                                   # a dark line around it, as the first game draws them
        self.scales = scales                                     # shaded like a Kritter: {digit in letters: (colours, darkest, lightest)}
        self.last = last                                         # palette of the part that may go when a line is full
        self.strong = strong                                     # letters whose colour matters most when sprites are few
        self.cls, self.note = cls, note                          # actor class on the GBA; a remark for the list

        # from Donkey Kong Land 2, if there is that ROM: (bank, address of the set), its three shades, scripts, dy, and
        # True if palettes and outline stay as they are. There may be several addresses: land: is the first, land1: the
        # second. The shades may also be (kinds, {kind: three shades}): then a picture written land:4=5:4 takes the kind
        # of every pixel from the GBA's picture 5:4, whose colours 1-15 are of these kinds ("D" is no kind).
        self.land2 = land2
        self.second = second                                     # one more palette of its own; its slot is in wSecondPalette
        self.part = part                                         # (from, to): only so much of the width, for a large picture in two objects
        self.slots = slots or {}                                 # more palettes, {name: slot}: for a boss, whose code loads them there

    def use_land2(self):
        if self.land2:
            self.scripts, self.dy = self.land2[2:4]
            if not self.land2[4:]:
                self.palettes, self.outline, self.scales = [], False, None

    def letters_of(self, bank):
        return self.letters.get(bank) or LETTERS[bank]


# ---------------------------------------------------------------------------------------------------------------------
# Hitboxes: gHitboxDefs number of the GBA game, made 5/6 as wide (the first game's boxes are the GBA game's, a little
# narrower: Diddy 16x20, Zinger 16x12, Klump 20x46); or (half width, half height, x, y) as the engine has them; or
# "=n", a box of the first game. An actor's own number comes from its class record (tools/actors.py).
HITBOXES = {
    # Diddy's boxes of the first game, for both Kongs
    "KONG": "=29", "KONG_RUN": "=28", "KONG_JUMP": "=27", "KONG_ROLL": "=30", "KONG_BOUNCE": "=20",
    "KONG_CROUCH": "=26", "KONG_CRAWL": "=25", "KONG_SWIM": "=24", "KONG_ROPE": "=23",
    "KONG_CARRY": "=21", "KONG_LIFT": "=22", "KONG_THROW": "=19", "KONG_RIDE": "=31",
    "KONG_TEAM": (8, 18, 0, -18),
    "NEEK": 92, "KLOMP": 93, "KLOBBER": 131, "KLOBBER_HIDDEN": 45, "KABOING": 112, "KRUNCHA": 107, "CLICKCLACK": 99,
    "KLINGER": 104, "ZINGER": 91, "FLITTER": 105, "FLOTSAM": 108, "LOCKJAW": 109, "SHURI": 113,
    "PUFTUP": (10, 7, 0, -7), "PUFTUP_BIG": (15, 15, 0, 0), "PUFTUP_SPINE": 111,
    "KANNON": 121, "CANNONBALL": 46, "KANNONSHOT": (6, 6, 0, 0), "KROW": 120, "EGG": 48,
    "KLAMPON": 102, "KROCKHEAD": 106, "KROOK": 117, "KROOKHOOK": 118, "CLAPPER": 141, "KONGBARREL": 63, "BALLOON": 139,
    "CRATE": 45, "CHEST": 47, "CANNON": 52, "ROOMBARREL": (16, 16, 0, 0), "ARROW": 54, "KONGCANNON": 71,
    # the only one is behind a slit (Toxic Tower) into which the GBA's Squawks gets 5 pixels deeper
    "SQUITTERBARREL": (22, 14, 0, -11),
    "BANANACOIN": 97, "KREMKOIN": 96, "DKCOIN": 95, "FEATHER": 98, "BONUSSTAR": 100, "TARGET": (46, 20, 0, -8), "HOOK": 70,
    "SQUAWKSEGG": 60, "RATTLY": 85, "SQUITTER": (14, 9, 0, -9), "SQUAWKS": (8, 10, 0, -12),
    # Kleever: gKleeverSwingHitboxes by picture, 0-13 (14 and 15 are as 13)
    "KLEEVER_0": (4, 28, 16, -12), "KLEEVER_1": (4, 28, 12, -12), "KLEEVER_2": (4, 28, 8, -12),
    "KLEEVER_3": (4, 28, 4, -12), "KLEEVER_4": (4, 28, 0, -12), "KLEEVER_5": (4, 28, 0, -12),
    "KLEEVER_6": (4, 28, -4, -12), "KLEEVER_7": (8, 28, -5, -12), "KLEEVER_8": (13, 28, -5, -12),
    "KLEEVER_9": (20, 26, -4, -10), "KLEEVER_10": (22, 24, -6, -8), "KLEEVER_11": (24, 18, -8, -6),
    "KLEEVER_12": (28, 14, -12, -2), "KLEEVER_13": (28, 12, -12, 0),
    "KLEEVER_FIRE": 128,
    "SPINY": 103, "KUTLASS": 116, "KLOAK": 122, "KUDGEL": 130,
}


GROUND = 2          # what stands is drawn this many pixels into the ground, as in the first game

DIDDY = {
    "Idle": "h:KONG s:120 f:Diddy_Idle:2 s:5 f:Diddy_Idle:3-12,11,12,11,12,11,12,10-3 s:120 f:Diddy_Idle:1"
            " s:5 f:Diddy_Idle:3-10 s:8 f:Diddy_Idle:11,12,11,12,11,12,11,12 s:5 f:Diddy_Idle:10-3 s:120 | f:Diddy_Idle:1",
    "Walk": "h:KONG s:5 | f:Diddy_Idle:1,2 f:Diddy_Walk:1-3 ! f:Diddy_Walk:4-6",
    "Run": "h:KONG_RUN s:4 | f:Diddy_Run:1-4 ! f:Diddy_Run:5-7",
    "Roll": "h:KONG_ROLL s:4 f:Diddy_Roll:1-9 ! s:6 | f:Diddy_Roll:4-9",     # the cartwheel, as fast as in the first game
    "RollOn": "h:KONG_ROLL s:6 | f:Diddy_Roll:4-9 !",
    "ArmsOut": "s:2 | f:Diddy_ArmsOut",
    "Jump": "h:KONG_JUMP s:2 f:Diddy_Jump:2 | f:Diddy_Jump:1",
    "Fall": "h:KONG_JUMP s:10 f:Diddy_Jump:1 | f:Diddy_Jump:2",
    "Turn": "s:4 f:Diddy_Turn:1,2 flip f:Diddy_Turn:2,1 ! >Idle",
    "Hurt": "s:2 f:Diddy_ArmsOut s:4 f:Diddy_Hurt:1-3 s:8 f:Diddy_Hurt:4-8 sfx:2,0x56 | f:Diddy_Hurt:9,10",
    "Recoil": "s:4 | f:Diddy_Jump:1",
    "Bounce": "h:KONG_BOUNCE s:4 | f:Diddy_Bounce:1-5",
    "PickUp": "h:KONG_LIFT s:1 pos:9,0 f:Diddy_PickUp:1,2 pos:9,-2 f:Diddy_PickUp:3,4 pos:9,-7 f:Diddy_PickUp:5 !"
              " | f:Diddy_PickUp:6",
    "PutDown": "h:KONG_LIFT s:1 pos:9,-7 f:Diddy_PickUp:6,5 pos:9,-2 f:Diddy_PickUp:4,3 pos:9,0 f:Diddy_PickUp:2 !"
               " | f:Diddy_PickUp:1",
    "Throw": "h:KONG_THROW s:3 pos:7,-9 f:Diddy_Throw:1 pos:6,-5 f:Diddy_Throw:2 pos:3,-8 f:Diddy_Throw:3"
             " pos:0,-5 f:Diddy_Throw:4 ! s:6 f:Diddy_Throw:5,6 ! >Idle",
    "CarryWalk": "h:KONG_CARRY s:4 pos:9,-7 | f:Diddy_CarryWalk:1-4 ! f:Diddy_CarryWalk:5-8",
    "Carry": "h:KONG_CARRY s:4 pos:6,-7 | f:Diddy_PickUp:6",
    "CarryJump": "h:KONG_CARRY s:4 | f:Diddy_CarryWalk:1",
    "RopeHang": "h:KONG_ROPE s:4 | f:Diddy_RopeHang",
    "RopeTurn": "s:4 f:Diddy_RopeHang f:Diddy_RopeTurn:1,2 flip f:Diddy_RopeTurn:2,1 f:Diddy_RopeHang ! >RopeHang",
    "RopeClimbUp": "h:KONG_ROPE s:4 | f:Diddy_RopeClimbUp:4-6 f:Diddy_RopeClimbUp:1-3",
    "RopeSlideDown": "h:KONG_ROPE s:4 | f:Diddy_RopeClimbUp:4-1 f:Diddy_RopeClimbUp:6,5",
    "Crouch": "h:KONG_CROUCH s:4 f:Diddy_Crouch:1-4 ! | s:50 f:Diddy_Crouch:5 s:8 f:Diddy_Crouch:6-8,7,6",
    "StandUp": "h:KONG_CROUCH s:4 f:Diddy_Crouch:4-1 ! >Idle",
    "Swim": "h:KONG_SWIM s:4 | f:Diddy_Swim:1-8",
    "SwimStroke": "h:KONG_SWIM s:2 f:Diddy_Swim:1-8 ! >Swim",
    "Crawl": "h:KONG_CRAWL s:6 | f:Diddy_Crawl:1-7 !",
    "CrawlStop": "h:KONG_CRAWL s:6 | f:Diddy_Crawl:1",
    "BarrelRide": "h:KONG_RIDE s:3 | f:Diddy_BarrelRide:1-6",
    "HandSlap": "h:KONG_CROUCH s:3 f:Diddy_Crouch:4,5 ! f:Diddy_Crouch:5,4 ! >Crouch",
    "Thrown": "h:KONG_BOUNCE s:3 | f:Diddy_Bounce:1-5",
    # what the first game's Diddy never does
    "Dizzy": "h:KONG s:3 | 34:0-5,4-1",
    "HookHang": "h:KONG_ROPE s:3 at:0,0 22:0-3 s:4 | 23:0-5,4-1",
    "RopesTurn": "h:KONG_ROPE s:2 at:1,15 15:0-5 ! >RopesHang",  # between two ropes, facing the player
    "RopesHang": "h:KONG_ROPE s:4 at:1,15 | 16:0",
    "RopesClimb": "h:KONG_ROPE s:3 at:1,15 | 16:0-7",
    # on a hanging rope, and along it hand over hand
    "HangRope": "h:KONG_ROPE s:6 at:0,3 | 25:0",
    "HangRopeMove": "h:KONG_ROPE s:3 at:0,3 | 26:0-17",
    # in an updraught
    "Float": "h:KONG_JUMP s:2 35:0-3 s:3 | 36:0-7", "FloatEnd": "h:KONG_JUMP s:2 35:3-0 ! | 35:0",
    # with Dixie on the shoulders; she is an object of her own, in front of him
    "TeamUp": "h:KONG_TEAM s:5 37:0-2 ! | 38:3",
    "TeamIdle": "h:KONG_TEAM s:9 | 38:3-5,4",
    "TeamWalk": "h:KONG_TEAM s:3 | 38:0-5 ! 38:6-10",
    "TeamJump": "h:KONG_TEAM s:3 38:5 | 38:3",
    "TeamThrow": "h:KONG_TEAM s:5 f:Diddy_Throw:1-4 ! f:Diddy_Throw:5,6 ! >Idle",
    # as the partner. That object is TEAM_HEIGHT above the leader, the GBA's is where he is
    "OnShoulders": "s:7 at:0,22 | 39:0,4,5,6,5,4,7,8,9,8,7",
}

DIXIE = {
    "Idle": "h:KONG s:12 0:0-3,2,1 0:0-3,2,1 0:0-3,2,1 s:11 1:0-10/2 s:15 1:11 s:11 1:10-0/2 s:12 | 0:0-3,2,1",
    "Walk": "h:KONG s:4 | 2:0-6/2 ! 2:8-14/2",
    "Run": "h:KONG_RUN s:3 | 5:0-6/2 ! 5:8-14/2",
    "Roll": "h:KONG_ROLL s:2 4:5-17 ! | 4:6-17",                 # the ponytail twirl; lengths fit kongs_consts.inc
    "RollOn": "h:KONG_ROLL s:2 | 4:6-17 !",
    "ArmsOut": "s:2 | 9:8",
    "Jump": "h:KONG_JUMP s:1 3:3-9/2 s:3 | 3:10",
    "Fall": "h:KONG_JUMP s:3 3:9-11 | 3:11,12",
    "Turn": "s:3 6:0,1 flip 6:1,0 ! >Idle",
    "Hurt": "s:9 10:0-8/2 s:10 10:10-18/2 sfx:2,0x56 s:7 | 10:20-22,21",
    "Recoil": "h:KONG_JUMP s:3 | 3:5",
    "Bounce": "h:KONG_BOUNCE s:3 at:-2,10 | 7:0-14/2",
    "HeliSpin": "h:KONG_JUMP s:1 24:0-2 | 24:3-11",
    "PickUp": "h:KONG_LIFT s:1 held 18:0-18/2 ! | 18:19",
    "PutDown": "h:KONG_LIFT s:1 held 18:18-0/2 ! | 18:0",
    "Throw": "h:KONG_THROW s:3 held 21:0-14/2,17 ! 21:18-22/2 ! >Idle",
    "CarryWalk": "h:KONG_CARRY s:5 held | 20:0-6/2 ! 20:8-14/2",
    "Carry": "h:KONG_CARRY s:20 held | 19:0,1",
    "CarryJump": "h:KONG_CARRY s:3 held | 20:4",
    "RopeHang": "h:KONG_ROPE s:5 at:1,15 | 14:0",
    "RopeTurn": "s:2 at:1,15 14:1-3 flip 14:3-1 ! >RopeHang",
    "RopeClimbUp": "h:KONG_ROPE s:5 at:1,15 | 13:0-10/2",
    "RopeSlideDown": "h:KONG_ROPE s:5 at:1,15 | 13:10-0/2",
    "Crouch": "h:KONG_CROUCH s:2 8:0-6 ! | 8:6",
    "StandUp": "h:KONG_CROUCH s:2 8:5-0 ! >Idle",
    "Swim": "h:KONG_SWIM s:7 at:3,-3 | 11:0-14/2",
    "SwimStroke": "h:KONG_SWIM s:3 at:3,-3 11:0-14/2 ! >Swim",
    "Crawl": "h:KONG_CRAWL s:3 | 8:3-6 ! 8:5,4",
    "CrawlStop": "h:KONG_CRAWL s:6 | 8:6",
    "BarrelRide": "h:KONG_RIDE s:3 at:0,-14 | 2:0-14/2",
    "HandSlap": "h:KONG_CROUCH s:3 8:6 8:6 ! 8:6 8:6 ! >Crouch",
    "Win": "s:9 25:0-6/2 | 25:8-26/2",
    "Lose": "s:7 10:14-19 | 10:20-22,21",
    "Dizzy": "h:KONG s:5 | 33:0-2,1",
    "HookHang": "h:KONG_ROPE s:3 at:0,0 22:0-3 s:4 | 23:0-5,4-1",
    "RopesTurn": "h:KONG_ROPE s:2 at:1,15 15:0-5 ! >RopesHang",
    "RopesHang": "h:KONG_ROPE s:4 at:1,15 | 16:0",
    "RopesClimb": "h:KONG_ROPE s:3 at:1,15 | 16:0-7",
    "HangRope": "h:KONG_ROPE s:6 at:0,3 | 26:0-4,3-1",
    "HangRopeMove": "h:KONG_ROPE s:3 at:0,3 | 27:0-15",
    "Float": "h:KONG_JUMP s:2 34:0-3 s:3 | 35:0-7", "FloatEnd": "h:KONG_JUMP s:2 34:3-0 ! | 34:0",
    "TeamUp": "h:KONG_TEAM s:5 36:0-2 ! | 37:4",
    "TeamIdle": "h:KONG_TEAM s:9 | 37:4-6,5",
    "TeamWalk": "h:KONG_TEAM s:3 | 37:0-5 ! 37:6-10",
    "TeamJump": "h:KONG_TEAM s:3 37:6 | 37:4",
    "TeamThrow": "h:KONG_TEAM s:3 21:0-14/2,17 ! 21:18-22/2 ! >Idle",
    "Thrown": "h:KONG_BOUNCE s:3 at:-2,10 | 7:0-14/2",
    "OnShoulders": "s:15 at:0,22 | 38:4-14/2",
}

# Letters of the wooden things (barrels, crates, the chest)
WOOD = ("DDbbbbbbTDDDTTT", {12: 2.0, 13: 1.3, 14: 1.3, 15: 1.3})     # the hoops (12) dark, only white things light
CRATE = ("DDbbbbTTTDDbTTT", {})
GOLD = "DDggggggyyyyyyy"

TURN = "s:%d %d:0-%d flip %d:%d-0 ! >%s"                         # half way to the player, then the same back

# (bank, animation, frame) -> x from, x to: here Dixie's hair, above HAIR_Y, is made blond. While it whirls the GBA draws
# it in the colours of her skin, which would look like a big hand on the GBC.
HAIR_Y = -13
HAIR = {(1, 24, 2): (-26, -9), (1, 24, 3): (-30, -5), (1, 24, 4): (-30, -8), (1, 24, 5): (-33, -8), (1, 24, 6): (-33, -12),
        (1, 24, 7): (9, 30), (1, 24, 8): (0, 30), (1, 24, 9): (4, 33), (1, 24, 10): (6, 36), (1, 24, 11): (10, 36)}


def turn(speed, anim, last, then):
    return TURN % (speed, anim, last, anim, last, then)


# Donkey Kong Land 2's Bonus Barrel: the letter, the burst around it, the wood and the white hoop
LAND2_BONUS = {0: ((-2, -5, 6, 6, "WRR"), (-7, -10, 9, 6, "yRD"), (-7, -10, 12, 9, "ybD"), (-12, -14, 12, -10, "WbD")), None: "TbD"}
# and its TNT Barrel: the writing; the rest is wood
LAND2_TNT = {0: ((-8, -17, 9, -1, "TbD"),), 1: ((-7, -13, 9, 0, "TbD"),), 4: ((-9, -26, 9, -18, "TbD"),), None: "gbD"}


# Donkey Kong Land 2's Krow: beak, face, claws; the rest, hat and feathers, is grey. Its six pictures: four of the wings,
# falling, lying
KROW_FACE = ((15, -19, 22, -15, "eqq"), (18, -15, 21, -11, "qqq"), (12, -26, 17, -20, "eOG"), (1, -25, 17, -15, "eOG"),
             (4, -15, 12, -13, "wOG"))
KROW_CLAWS = ((-9, -1, 13, 14, "ygG"),)
LAND2_KROW = {
    0: KROW_FACE + KROW_CLAWS, 1: ((17, -24, 24, -19, "wsG"),) + KROW_FACE + KROW_CLAWS,
    2: KROW_FACE + ((-6, -1, 13, 6, "ygG"), (-9, 6, 13, 14, "ygG")), 3: KROW_FACE + ((-6, -1, 8, 4, "ygG"), (-9, 4, 10, 14, "ygG")),
    4: ((-23, -14, -17, -7, "eqG"), (-24, -20, -8, -10, "eOG"), (-22, -10, -8, -7, "eOG"), (-15, -7, -8, -5, "eOG"),
        (1, -18, 12, 4, "ygG")),
    5: ((-27, 4, -20, 8, "qqG"), (-25, -6, -12, -4, "eOG"), (-31, -4, -12, 4, "eOG"), (-16, -11, 14, -2, "ygG")),
    None: "wsG"}

# Donkey Kong Land 2's Squawks: face, beak and feet are golden, the rest is green. Its fourteen pictures: seven of the wings,
# six of him spitting an egg, hurt
LAND2_SQUAWKS = {None: "+kD", **{f: tuple(b + ("ygD",) for b in boxes) for f, boxes in enumerate((
    ((6, -20, 11, -14), (5, -17, 16, -7), (-7, -3, 3, 2)), ((5, -21, 16, -9), (-4, -2, 3, 1)),
    ((5, -21, 11, -15), (5, -18, 16, -9), (-2, -1, 2, 1), (5, -2, 8, 0)), ((5, -22, 16, -9), (-5, -3, 2, 1)),
    ((5, -22, 16, -8), (-4, -3, 3, 1)), ((5, -21, 16, -8), (-6, -3, 4, 1)), ((5, -21, 16, -7), (-7, -2, 4, 2)),
    ((5, -21, 16, -8), (-3, -2, 3, 1)), ((3, -22, 14, -13), (-3, -2, 3, 1)), ((0, -26, 10, -16), (-4, -3, 3, 1)),
    ((2, -25, 13, -14), (-6, -3, 3, 1)), ((4, -24, 15, -13), (-3, -2, 3, 1)), ((6, -22, 17, -13), (-7, -2, 3, 1)),
    ((6, -19, 12, -13), (4, -16, 16, -6), (-4, -4, 0, 1))))}}

# Krook: coat, hood, green skin, hooks; the shades of each for Donkey Kong Land 2's light, middle and black
KROOK_KINDS = "DccyyyyDhhhnnnh"
KROOK_SHADES = {"c": "OOD", "y": "ygD", "n": "NnD", "h": "WWD"}
# Klobber and Kaboom: walking, coming out of the barrel; the GBA's pictures of the same poses tell what is wood and what is he
LAND2_KLOBBER = {
    "Hidden": "h:KLOBBER_HIDDEN | land1:0=0:0",
    "PopOut": "h:KLOBBER s:6 land1:0-3=0:0,3,5,7 s:3 land1:4,5=0:9,11 ! >Run",
    "Run": "h:KLOBBER s:1 | land:0-8=1:0,1,2,3,5,6,7,9,10",
    "Withdraw": "h:KLOBBER s:3 land1:5,4=0:11,9 s:6 land1:3-0=0:7,5,3,0 ! >Hidden",
    "Turn": "h:KLOBBER s:4 land:0=3:0 flip land:0=3:0 ! >Run", "Defeated": "s:3 | land1:1=0:3"}
LAND2_NOTE = "with `baserom_dkl2.gb` Donkey Kong Land 2's eleven pictures"
LAND2_ZINGER = {"Fly": "h:ZINGER s:2 | land:0-7", "Turn": "h:ZINGER s:3 land:8 flip land:8 ! >Fly",
                "Defeated": "s:8 land:9 s:3 land:10"}

GROUPS = [
    Group("Diddy", 0, ["RED"], DIDDY, cls="PlayerKong", dy=GROUND),
    Group("Dixie", 1, ["YELLOW", "PINK", "BROWN"], DIXIE, cost=14, line=5, strong="py", cls="PlayerKong", dy=GROUND),

    # ---- enemies. Frames per step are the GBA game's (docs/sprites.md)
    Group("Neek", 325, ["BROWN"], {
        "Walk": "h:NEEK s:3 | 2:0-7", "Turn": turn(1, 1, 2, "Walk"), "Defeated": "s:7 0:0-5",
    }, own="GREY", letters=("11111111bbTTTTT", {}), scales={"1": ("Gsw", 0.46, 1.0)}, cls="Neek", dy=GROUND),
    Group("Klomp", 317, ["YELLOW"], {
        "Walk": "h:KLOMP s:3 | 2:0-8", "Turn": turn(3, 1, 2, "Walk"), "Defeated": "s:3 0:0-5",
    }, own="GREEN", letters=("111111111ggyy11", {}), scales={"1": ("DnN", 0.44, 0.66)}, cls="Klomp", dy=GROUND),
    Group("Klobber", 315, ["BROWN"], {
        "Hidden": "h:KLOBBER_HIDDEN | 0:0", "PopOut": "h:KLOBBER s:3 0:0-11 ! >Run", "Run": "h:KLOBBER s:1 | 1:0-10",
        "Withdraw": "h:KLOBBER s:3 0:11-0 ! >Hidden", "Turn": turn(3, 3, 2, "Run"), "Defeated": "s:3 | 2:0",
    }, own="GREEN", letters=("TbbbDDbbTDNnnNn", {6: 1.4, 10: 0.7}), cost=9, outline=True, cls="Klobber", dy=GROUND,
          note="with `baserom_dkl2.gb` Donkey Kong Land 2's fifteen pictures",
          land2=(((0x07, 0x4680), (0x07, 0x4F60)), ("ttttDDttnDnnnnn", {"t": "TbD", "n": "NnD"}), LAND2_KLOBBER, 0, True)),
    Group("Kaboing", 309, [], {
        "Wait": "h:KABOING s:5 | 2:0-2,1", "Launch": "h:KABOING s:1 1:5-12", "Airborne": "h:KABOING s:1 1:12-8",
        "Land": "h:KABOING s:1 1:0-4 ! >Wait", "Turn": turn(4, 3, 1, "Wait"), "Defeated": "s:4 0:0-4",
    }, own="ORANGE", letters=("1" * 15, {}), scales={"1": ("DOe", 0.52, 0.74)}, cls="Kaboing", dy=GROUND,
          note="with `baserom_dkl2.gb` Donkey Kong Land 2's eight pictures", land2=((0x06, 0x419C), "eOD", {
        "Wait": "h:KABOING s:10 | land:1,2", "Launch": "h:KABOING s:2 land:3-6", "Airborne": "h:KABOING s:2 land:6-4",
        "Land": "h:KABOING s:2 land:0 s:3 land:1 ! >Wait", "Turn": "h:KABOING s:4 land:1 flip land:1 ! >Wait", "Defeated": "s:3 | land:7",
    }, 0)),
    Group("Kruncha", 320, ["YELLOW"], {
        "Walk": "h:KRUNCHA s:3 | 3:0-10", "Turn": turn(2, 2, 1, "Walk"),
        "GetAngry": "h:KRUNCHA s:2 0:0-9 0:8,7-9 0:8,7-0 ! >Walk", "Defeated": "s:4 0:0 1:0-5",
    }, own="TEAL", letters=("DccccCCgggyyrCC", {13: 2.0}), cost=9, line=8, outline=True, cls="Kruncha", dy=GROUND),
    Group("ClickClack", 307, [], {
        "Walk": "h:CLICKCLACK s:3 | 3:0-7", "Turn": turn(3, 2, 1, "Walk"), "FlipOver": "h:CLICKCLACK s:3 1:0-7",
        "Dropped": "h:CLICKCLACK s:3 | 0:0-7", "Held": "h:CLICKCLACK s:3 | 1:7-4,5,6", "Defeated": "s:3 1:0-7",
    }, own="VIOLET", letters=("DDvvvvvvVVVVVVV", {}), outline=True, cls="ClickClack", dy=GROUND),
    Group("Klinger", 313, [], {
        "Climb": "h:KLINGER s:7 | 0:0-14/2", "SlideDown": "h:KLINGER s:3 2:0-2 | 2:3-7", "Defeated": "s:7 1:0-3",
    }, own="ORANGE", letters=("DDOOOOOeOOeDnne", {}), outline=True, cls="Klinger"),
    # the first game's colours on the pictures of Donkey Kong Land 2
    Group("Zinger", 330, [], {
        "Fly": "h:ZINGER s:2 | 1:0-7", "Turn": turn(3, 2, 1, "Fly"), "Defeated": "s:4 0:0-4",
    }, own="ZINGER", letters=("KKjjKKyKyKyyyyy", {}), cls="Zinger", note=LAND2_NOTE,
          land2=((0x0D, 0x7580), "yjK", LAND2_ZINGER, 0)),
    # the one that a jump on its back does not defeat: only the colours differ
    Group("ZingerRed", 330, [], {
        "Fly": "h:ZINGER s:2 | 1:0-7", "Turn": turn(3, 2, 1, "Fly"), "Defeated": "s:4 0:0-4",
    }, own="ZINGERRED", letters=("KKmmKKRKRKRRRRR", {}), cls="Zinger", note=LAND2_NOTE,
          land2=((0x0D, 0x7580), "RmK", LAND2_ZINGER, 0)),
    Group("Flitter", 306, [], {
        "Fly": "h:FLITTER s:1 | 0:0-7", "Turn": "h:FLITTER s:2 2:0-7 flip ! >Fly", "Defeated": "s:2 1:0-2 s:5 | 1:3-11/2",
    }, own="BLUE", letters=("BB2222211111111", {}), scales={"1": ("BlL", 0.20, 0.62), "2": ("lLL", 0.40, 0.70)}, cls="Flitter"),
    Group("Flotsam", 308, [], {
        "Swim": "h:FLOTSAM s:7 | 1:0-10/2", "Turn": "h:FLOTSAM s:3 2:0-7 flip ! >Swim", "Defeated": "s:3 0:0-3",
    }, own="BLUE", letters=("BBBBBllllLlLlLL", {}), outline=True, cls="Flotsam",
          note="with `baserom_dkl2.gb` Donkey Kong Land 2's eleven pictures", land2=((0x09, 0x4EC0), "LlB", {
        "Swim": "h:FLOTSAM s:7 | land:0-5", "Turn": "h:FLOTSAM s:8 land:8-10 flip ! >Swim", "Defeated": "s:6 land:6 s:3 | land:7",
    }, 0)),
    Group("Lockjaw", 323, ["RED"], {
        "Swim": "h:LOCKJAW s:7 | 2:0-10/2", "Turn": "h:LOCKJAW s:3 3:0-6 flip ! >Swim",
        "BackUp": "h:LOCKJAW s:3 | 1:1,2,1,0", "Lunge": "h:LOCKJAW s:4 1:0-4 | 1:5-7", "Defeated": "s:3 0:0",
    }, own="ORANGE", letters=("DDDrrrrOOOOeeee", {}), outline=True, cls="Lockjaw"),
    Group("Shuri", 328, [], {
        "Wait": "h:SHURI s:4 | 0:0-7", "Fly": "h:SHURI s:4 | 2:0-12/2", "Defeated": "s:3 1:0",
    }, own="ORANGE", letters=("DDDDDOOOOeOeeee", {}), outline=True, cls="Shuri"),
    Group("Puftup", 326, ["BROWN"], {
        "Swim": "h:PUFTUP s:9 | 2:0-12/2", "Turn": "h:PUFTUP s:4 3:0-5 flip ! >Swim",
        "Inflate": "h:PUFTUP_BIG s:5 1:0-10/2 1:11 !", "Deflate": "h:PUFTUP s:5 1:11,10-0/2 ! >Swim",
        "Burst": "h:PUFTUP_BIG s:3 | 1:10,8,10,11", "Defeated": "s:4 0:0-3",
        "Spine": "h:PUFTUP_SPINE s:3 | 4:0-7",
    }, own="GREY", letters=("DbbTTDsWsssWWbW", {}), cost=9, line=8, outline=True, cls="Puftup"),
    Group("Kannon", 311, ["BROWN", "YELLOW"], {
        "Idle": "h:KANNON s:10 | 0:0-2,1", "FireBall": "h:KANNON s:3 2:0-10/2 ! 2:8,6 >Idle",
        "IdleBarrel": "h:KANNON s:10 | 3:0", "FireBarrel": "h:KANNON s:3 3:0-8/2 ! 3:6 >IdleBarrel",
        "Recoil": "h:KANNON s:4 4:0,1 ! >Idle", "Defeated": "s:4 1:0-5",
    }, own="GREY", letters=("DssWbbTTTyyybTW", {1: 0.9}), cost=14, line=8, outline=True, cls="Kannon", dy=GROUND),
    Group("Klampon", 312, ["RED"], {
        "Walk": "h:KLAMPON s:3 | 2:7-10,0-6", "Turn": turn(3, 1, 1, "Walk"), "Defeated": "s:7 0:0-4",
    }, own="BLUE", letters=("BBllLLLTTrTTLLL", {}), outline=True, cls="Klampon", dy=GROUND),
    # the one that throws a Kong up has the same pictures, his object the palette ORANGE
    Group("Krockhead", 318, ["RED"], {
        "Wait": "h:KROCKHEAD | 0:0", "Blink": "h:KROCKHEAD s:4 0:0,1 ! >Wait", "Rise": "h:KROCKHEAD s:4 2:0-7 ! >Wait",
        "Sink": "h:KROCKHEAD s:4 2:7-0 !",
        "Snap": "h:KROCKHEAD s:0 1:0-4 s:1 1:5 s:2 1:6 s:3 1:7 s:2 1:6-1 s:0 1:0 ! >Wait",
    }, own="GREEN", letters=("DDnnnTTnNNNTnnN", {}), outline=True, cls="Krockhead", dy=6,
          note="the red one: `KROCKHEAD`; with `baserom_dkl2.gb` Donkey Kong Land 2's eight pictures", land2=((0x06, 0x5DC0), "NnD", {
        "Wait": "h:KROCKHEAD | land:3", "Blink": "h:KROCKHEAD s:4 land:3 ! >Wait",
        "Rise": "h:KROCKHEAD s:13 land:0-2 ! >Wait", "Sink": "h:KROCKHEAD s:10 land:3-0 !",
        "Snap": "h:KROCKHEAD s:3 land:4-6 s:12 land:7 s:3 land:6-4 ! >Wait",
    }, 0)),                                                      # the red ones have the palette KROCKHEAD
    Group("Krook", 319, ["YELLOW"], {
        "Walk": "h:KROOK s:3 | 5:0-10", "Turn": turn(4, 4, 1, "Walk"), "Stand": "h:KROOK s:6 | 6:0,1",
        "Throw": "h:KROOK s:9 3:0 s:2 3:3-12 !", "Empty": "h:KROOK s:4 | 2:0-2,1", "Catch": "h:KROOK s:4 3:14-16 ! >Stand",
        "Defeated": "s:7 0:0-4",
    }, own="KROOK", second="GREEN", letters=("DOOOyyy"+"DDWWDnNW", {}), cost=9, line=8, outline=True, strong="nN", cls="Krook", dy=GROUND,
          note="and `GREEN`; with `baserom_dkl2.gb` Donkey Kong Land 2's pictures in the GBA's colours",
          land2=(((0x06, 0x4920), (0x06, 0x53C0)), (KROOK_KINDS, KROOK_SHADES), {
        "Walk": "h:KROOK s:3 | land:0-10=5:0-10", "Turn": "h:KROOK s:4 land1:2=3:3 flip land1:2=3:3 ! >Walk",
        "Stand": "h:KROOK s:6 | land1:0,1=3:0,0", "Throw": "h:KROOK s:9 land1:0=3:0 s:4 land1:2-7=3:3,4,6,8,10,12 !",
        "Empty": "h:KROOK | land1:8=2:0", "Catch": "h:KROOK s:6 land1:9,10=3:15,0 ! >Stand",
        "Defeated": "s:7 land:11=0:4",
    }, 0, True)),
    Group("KrookHook", 319, [], {"Fly": "h:KROOKHOOK s:2 | 1:0-9"}, own="KROOK",
          letters=("WWWWWWWDDWWDWWW", {}), outline=True, cls="KrookHook", land2=((0x0C, 0x7B00), "WWD", {
        "Fly": "h:KROOKHOOK s:4 | land:0-4"}, 0)),
    Group("Clapper", 336, ["RED"], {
        "Wait": "h:CLAPPER s:3 | 2:0", "Clap": "h:CLAPPER s:3 2:0-8,7-5,6-8,7-5,6-8,7-0 ! >Wait",
        "Hit": "h:CLAPPER s:3 0:0-9 !", "Blow": "h:CLAPPER s:3 0:10-16 !",
        "Recover": "h:CLAPPER s:3 1:0-8,7,6-8,7,6-8,7-0 ! >Wait",
    }, own="GREY", letters=("rTTWGssGswGGwsG", {}), cost=9, line=8, outline=True, cls="Clapper", dy=GROUND),
    Group("Balloon", 332, [], {"Float": "h:BALLOON s:3 | 0:0-7,6-1"}, own="BLUE", letters=("BBBBBlllBBlllLL", {}),
          outline=True, cls="HotAirBalloon", dy=24),
    Group("Steam", 333, [], {"Low": "| 0:0-15/2", "High": "| 1:0-15/2"}, own="STEAM", letters=("swwWWWWWWWWWWWW", {}),
          cls="SteamJet", note="two halves, shown in turn"),
    Group("Cannonball", 227, [], {
        "Fly": "h:CANNONBALL s:2 | 0:0-7", "Spikes": "s:3 1:0-6",
    }, own="GREY", letters=("wwwwwwssssGGGGG", {}), cls="KannonBall"),
    Group("Krow", 362, ["YELLOW"], {
        "Fly": "h:KROW s:2 | 1:0-11&b363/1:0@0,0", "Hold": "h:KROW s:4 2:0-2&b363/3:0-2@0,0",
        "Dive": "h:KROW s:4 0:0-5&b363/0:0-5@0,0", "Lie": "s:5 | 3:0,1&b363/4:0,1@0,0",
        "Defeated": "s:4 2:0-2&b363/3:0-2@0,0 0:0-5&b363/0:0-5@0,0 s:5 | 3:0,1&b363/4:0,1@0,0",
    }, own="GREY", second="KROWHEAD", letters=("GGGGsssWDgggyyy", {4: 0.7}), cost=4, line=9, strong="OeG", cls="Krow",
          note="his head, in `KROWHEAD`, is a layer of its own on the GBA (363); with `baserom_dkl2.gb` Donkey Kong Land 2's six pictures",
          # as many steps as on the GBA: the egg in his claws goes by them (Krow_CarryEgg)
          land2=((0x1E, 0x7520), LAND2_KROW, {
        "Fly": "h:KROW s:2 | land:0,0,1,1,2,2,3,3,2,2,1,1", "Defeated": "s:12 land:4 s:6 | land:4,5", "Lie": "s:5 | land:5",
    }, -6, True)),
    Group("KrowEgg", 228, [], {
        "Turn": "h:EGG s:3 | 0:0-15/2", "Still": "h:EGG | 0:0", "Crack": "h:EGG s:5 1:0-4 !", "Shell": "s:3 | 2:0-7",
        "Twigs": "s:3 | 3:0-5",
    }, own="GREY", letters=("DDsssssWWWWWWWW", {}), cls="KrowEgg", dy=GROUND),

    # ---- World 3
    # yellow, as the one of Krockhead Klamber (class 142) is on the GBA; his swords are the object's own palette
    Group("Kutlass", 321, ["RED"], {
        "Walk": "h:KUTLASS s:7 | 2:0-14/2", "Turn": turn(4, 0, 1, "Walk"), "Charge": "h:KUTLASS s:3 | 2:0-14/2",
        "WindUp": "h:KUTLASS s:4 1:0-14/2 s:2 1:15-20", "Swing": "h:KUTLASS s:3 1:21-25 s:15 1:25 s:3 1:25-21 >Struggle",
        "Struggle": "h:KUTLASS s:3 1:21-25 s:15 1:25 s:3 1:25-21,21-23,22,21,21-25,0-2 ! >Walk",
        "Defeated": "s:7 3:0-2 s:3 | 3:2",
    }, own="STEEL", second="GREEN", note="and `GREEN`", letters=("aattWWWnnNNNnrW", {}), cost=9, line=8, outline=True, cls="Kutlass", dy=GROUND),
    Group("Spiny", 329, [], {
        "Walk": "h:SPINY s:3 | 2:0-7", "Turn": turn(4, 1, 1, "Walk"), "Defeated": "s:4 0:0-4",
    }, own="ORANGE", letters=("DDDDOOOOOOeeeDe", {}), cost=9, line=8, outline=True, cls="Spiny", dy=GROUND,
          note="with `baserom_dkl2.gb` Donkey Kong Land 2's twelve pictures", land2=((0x09, 0x5E20), "eOD", {
        "Walk": "h:SPINY s:3 | land:0-7", "Turn": "h:SPINY s:4 land:8 s:2 land:9 flip land:9 s:4 land:8 ! >Walk",
        "Defeated": "s:8 land:10,11",
    }, 0)),
    Group("Kloak", 314, ["RED"], {
        "Glide": "h:KLOAK s:3 | 1:0-11", "Throw": "h:KLOAK s:3 2:0-16 ! >Glide", "Turn": "h:KLOAK s:5 3:0,1 flip 3:1,0 ! >Glide",
        "Defeated": "s:3 0:0-4",
    }, own="GREEN", letters=("11111DTTDrTNNNN", {}), scales={"1": ("DnN", 0.24, 0.60)}, cost=9, line=8, cls="Kloak"),
    Group("Glimmer", 14, [], {
        "Follow": "s:5 | 0:0-14/2", "Turn": "s:3 1:0-7 flip ! >Follow",
    }, own="ORANGE", letters=("DDOOOOOOOeeeeee", {}), outline=True, cls="Glimmer"),
    # the head on the barrel that calls the Krockheads, and the numbers on the barrels that turn
    Group("KrockheadBarrel", 31, ["BROWN"], {"Stand": "h:CRATE | 0:0&b300/0:0", "Lit": "h:CRATE | 0:0&b300/0:2"},
          own="GREEN", letters=WOOD, cost=6, cls="KrockheadBarrel", dy=GROUND),
    Group("BarrelSign", 268, ["YELLOW"], {"Digit": "0:0-4"}, letters=("DDDDggggggyyyyy", {}), outline=True, cls="RotatableBarrel"),
    Group("RattlyBarrel", 44, ["BROWN"], {"Stand": "h:CANNON | 0:0&b272/0:0@0,-12"}, own="GREEN", letters=WOOD, cost=6, cls="AnimalBarrel"),
    Group("RambiBarrel", 44, ["BROWN"], {"Stand": "h:CANNON | 0:0&b271/0:0@0,-12"}, own="GREY", letters=WOOD, cost=6, cls="AnimalBarrel"),
    Group("EnguardeBarrel", 44, ["BROWN"], {"Stand": "h:CANNON | 0:0&b274/0:0@0,-12"}, own="BLUE", letters=WOOD, cost=6, cls="AnimalBarrel"),
    Group("SquawksBarrel", 44, ["BROWN"], {"Stand": "h:CANNON | 0:0&b270/0:0@0,-12"}, own="GREEN", letters=WOOD, cost=6, cls="AnimalBarrel"),
    Group("SquitterBarrel", 44, ["BROWN"], {"Stand": "h:SQUITTERBARREL | 0:0&b273/0:0@0,-12"}, own="SQUITTER", letters=WOOD, cost=6, cls="AnimalBarrel"),
    Group("Frog", 149, [], {"Hop": "s:7 | 0:0,3-13/2", "Turn": "s:3 1:0,1 flip ! >Hop"}, own="GREEN", letters=("DnnnNNWWWWWWWWW", {}),
          cls="AmbientCritter", note="decoration", dy=GROUND),
    Group("Kudgel", 242, ["BROWN"], {
        "Raise": "s:5 1:0-2&b243/1:0-2@0,0 s:26 1:2&b243/1:2@0,0 s:5 1:1,0&b243/1:1,0@0,0 !",
        "Swing": "s:3 0:0-10&b243/0:0-10@0,0 !", "Landed": "s:2 2:1,2,0&b243/2:1,2,0@0,0 !",
        "Hop": "s:7 2:0,2,1&b243/2:0,2,1@0,0",
        "Drop": "s:15 | 2:1&b243/2:1@0,0", "Knocked": "s:5 | 3:0,1&b243/3:0,1@0,0", "Fall": "s:7 | 4:0,1&b243/4:0,1@0,0",
    }, own="GREY", letters=("1111111111bbTbw", {}), scales={"1": ("Gsw", 0.34, 0.86)}, cost=16, line=8, cls="Kudgel", dy=GROUND),

    # dkc2/objects_kleever.asm shows most of these picture by picture, without the scripts
    Group("Kleever", 346, [], {"Slash": "| 0:0-15", "Turn": "| 1:0-2"}, own="VIOLET",
          letters=("DDvvvVVVVVVDVVD", {}), cost=12, line=8, cls="Kleever"),
    Group("KleeverHand", 348, [], {"Sway": "| 0:0-7/2", "Throw": "| 1:0-14/2"}, own="ORANGE",
          letters=("DDDOOOOOOeeeeee", {}), cls="Kleever", note="the hand of lava, behind him"),
    Group("KleeverShard", 347, [], {
        "A": "s:2 | 3:0-7", "B": "s:2 | 4:0-7", "C": "s:2 | 5:0-7", "D": "s:2 | 6:0-7", "Hilt": "s:3 | 7:0-7",
    }, own="VIOLET", letters=("DDvvvVVVVVVDVVD", {}), cls="KleeverShard"),
    Group("KleeverFire", 350, [], {"Fly": "h:KLEEVER_FIRE s:3 | 0:0-7/2", "Burst": "s:3 b351/0:0-14/2 !"},
          own="ORANGE", letters=("OOOOODODOOOOeee", {}), cls="KleeverFireball"),
    Group("KleeverLava", 352, [], {"Splash": "s:11 | 0:0-15/2"}, own="ORANGE", letters=("DDDOOOOOOOOeeee", {}),
          cls="KleeverPart", note="where the hand comes out of the lava"),
    Group("KleeverEmbers", 375, [], {"Slow": "s:11 0:0-15/2 !", "Fast": "s:5 0:0-15/2 !"}, own="ORANGE",
          letters=("OOOOOOOOOOeeeee", {}), note="something comes out of the lava or falls into it"),

    # ---- barrels and what is made of wood
    Group("Crate", 33, ["BROWN"], {
        "Stand": "h:CRATE s:3 | 0:0", "PickUp": "h:CRATE s:3 0:0-3 >Held", "Held": "h:CRATE s:3 | 0:3",
        "PutDown": "h:CRATE s:3 0:3-0 ! >Stand",
    }, letters=CRATE, cls="Crate", dy=GROUND),
    Group("Chest", 34, ["BROWN"], {"Stand": "h:CHEST s:3 | 0:0"}, letters=WOOD, cls="TreasureChest", dy=GROUND),
    Group("BonusBarrel", 44, ["BROWN"], {
        "Stand": "h:ROOMBARREL s:3 | 0:0&b35/0:0@0,-14", "LetterBurst": "s:5 b35/1:0-8/2 !",
    }, own="BURST", letters=WOOD, cost=12, cls="BonusBarrel", note="with `baserom_dkl2.gb` Donkey Kong Land 2's picture",
          land2=((0x06, 0x7620), LAND2_BONUS, {
        "Stand": "h:ROOMBARREL s:3 | land:0", "LetterBurst": "s:5 b35/1:0-8/2@0,14 !",
    }, -14, True)),
    Group("WarpBarrel", 44, ["BROWN"], {"Stand": "h:ROOMBARREL s:3 | 0:0&b36/0:0@0,-14"},
          own="BURST", letters=WOOD, cost=12, cls="WarpBarrel", note="with `baserom_dkl2.gb` its Bonus Barrel with a W",
          land2=((0x06, 0x7620), LAND2_BONUS, {"Stand": "h:ROOMBARREL s:3 | land:0&art:W@-3,-6"}, -14, True)),
    # the first game's barrel stays if there is no Donkey Kong Land 2
    Group("TntBarrel", 37, ["BROWN", "YELLOW"], {}, cost=9, cls="TntBarrel", note="only with `baserom_dkl2.gb`: its pictures",
          land2=((0x0C, 0x4900), LAND2_TNT, {
        "Stand": "s:3 | land:0", "PickUp": "s:3 land:0-3 !", "Held": "s:3 | land:4",
    }, 0, True)),
    Group("ArrowBarrel", 259, ["BROWN"], {
        "Up": "h:ARROW | 0:0", "UpRight": "h:ARROW | 0:1",
        "Right": "h:ARROW | 0:2",
        "DownRight": "h:ARROW | 0:1v", "Down": "h:ARROW | 0:0v",
    }, letters=WOOD, cls="ArrowBarrel", note="flip the object for the directions to the left"),
    # only the Kong whose head is on it gets in
    Group("DiddyBarrel", 44, ["BROWN", "RED", "YELLOW"], {"Up": "h:KONGBARREL | 0:0&b298/0:0@0,-10", "DownRight": "h:KONGBARREL | 0:6&b298/0:0@0,-10",
        "UpRight": "h:KONGBARREL | 0:2&b298/0:0@0,-10", "Right": "h:KONGBARREL | 0:4&b298/0:0@0,-10"},
          letters=WOOD, cost=12, line=8, cls="DiddyBarrel"),
    Group("DixieBarrel", 44, ["BROWN", "PINK", "YELLOW"], {"Up": "h:KONGBARREL | 0:0&b299/0:0@0,-10", "DownRight": "h:KONGBARREL | 0:6&b299/0:0@0,-10", "Down": "h:KONGBARREL | 0:8&b299/0:0@0,-10",
        "Right": "h:KONGBARREL | 0:4&b299/0:0@0,-10"},
          letters=WOOD, cost=12, line=8, cls="DixieBarrel"),
    Group("InvincibilityBarrel", 269, ["BROWN"], {"Stand": "h:ROOMBARREL | 0:0"}, letters=WOOD,
          cls="InvincibilityBarrel"),
    Group("KongCannon", 297, ["BROWN"], {"Stand": "h:KONGCANNON | 0:0"}, own="GREY",
          letters=("DDDsbbbTssDWWTW", {}), cost=12, cls="KongCannon", dy=GROUND),
    Group("NoAnimalSign", 266, ["BROWN"], {
        "Rambi": "| 0:0&b267/0:0", "Enguarde": "| 0:0&b267/1:0", "Squawks": "| 0:0&b267/2:0",
        "Rattly": "| 0:0&b267/3:0", "Squitter": "| 0:0&b267/4:0",
    }, own="BRIGHT", letters=("DDbbbbbbbbTTTTT", {}), cls="NoAnimalSign"),

    # ---- things to collect
    Group("BananaCoin", 294, ["YELLOW"], {"Spin": "h:BANANACOIN s:3 | 0:0-7"}, letters=(GOLD, {}), cls="BananaCoin"),
    Group("Kremkoin", 294, ["YELLOW"], {"Spin": "h:KREMKOIN s:3 | 3:0-7", "Taken": "h:KREMKOIN | 4:0&art:CHECK@-5,-11"},
          letters=(GOLD, {}), cls="Kremkoin"),
    Group("DkCoin", 294, ["YELLOW"], {"Spin": "h:DKCOIN s:3 | 1:0-7", "Taken": "h:DKCOIN | 1:4&art:CHECK@-5,-12"}, letters=(GOLD, {}),
          cls="DkCoin"),
    Group("GoldenFeather", 232, ["YELLOW"], {"Float": "h:FEATHER s:3 | 0:0-7,6-1"}, letters=(GOLD, {}),
          cls="GoldenFeather"),
    Group("BonusStar", 296, ["YELLOW"], {"Spin": "h:BONUSSTAR s:3 | 0:0-7"}, letters=("DggyyyyyDDDgyyy", {}), cls="BonusStar"),
    Group("LevelTarget", 245, ["RED", "BROWN"], {"Plate": "h:TARGET | 0:0", "Hit": "h:TARGET s:3 | 0:1,0", "Pole": "| 1:0"},
          own="BLUE", letters=("DDrLTDbbTbbDLll", {}), cost=12, line=9, last="BROWN", cls="LevelTarget", dy=GROUND),
    Group("Hook", 45, [], {"Hang": "h:HOOK | 0:0"}, own="GREY", letters=("WWWWWWWWWWWsDDD", {}), cls="Hook"),

    # ---- animal friends
    # as large as the first game's crates
    Group("AnimalCrate", 260, ["YELLOW"], {
        "Rattly": "0:0&b264/0:0@0,-2", "Squitter": "0:0&b265/0:0@0,-2", "Squawks": "0:0&b262/0:0@0,-2", "Open": "1:0",
    }, letters=("DDDgggyyyDggyyy", {}), scale=0.62, cls="AnimalCrate"),
    Group("SquawksEgg", 11, ["YELLOW"], {"Fly": "h:SQUAWKSEGG s:1 | 0:0-7"}, letters=("DDgggyDgggyyDgy", {}),
          cls="SquawksEgg"),
    Group("Rattly", 8, [], {
        "Idle": "h:RATTLY s:5 | 0:0-4,3-1", "Hop": "h:RATTLY s:1 0:3-6 0:5-0 ! >Idle", "Jump": "h:RATTLY s:1 0:1-9/2",
        "Land": "h:RATTLY s:1 0:8-0 ! >Idle", "Charge": "h:RATTLY s:3 0:0-6",
    }, own="RATTLY", letters=("111111MM1Yk2222", {}), scales={"1": ("MkY", 0.22, 0.72), "2": ("kYY", 0.50, 0.90), "eye": (15, "M")},
          cls="Rattly", dy=GROUND),
    Group("Squitter", 12, [], {
        "Walk": "h:SQUITTER s:3 | 0:0-15", "Jump": "h:SQUITTER s:2 1:0-6 | 1:6", "Land": "h:SQUITTER s:2 1:6-0 ! >Stand",
        "Stand": "h:SQUITTER | 1:0", "Shoot": "h:SQUITTER s:2 1:0-12 !", "Hurt": "s:4 | 2:0",
    }, own="SQUITTER", letters=("111111111112222", {}), scales={"1": ("DqW", 0.20, 0.55), "2": ("DWW", 0.70, 0.99)},
          cls="Squitter", dy=GROUND),
    Group("SquitterWeb", 13, [], {
        "Fly": "s:2 2:0-6 1:0-4 | 1:3-0,1-4", "Ball": "s:3 | 0:0-2,1", "Platform": "s:3 3:0-7 | 4:0",
        "Vanish": "s:3 4:1,0-3,2-0 3:7-0 !",
    }, own="SQUITTER", letters=("W" * 15, {}), cls="SquitterWeb"),
    Group("Squawks", 10, ["YELLOW"], {"Fly": "h:SQUAWKS s:2 | 0:0-12/2", "Shoot": "h:SQUAWKS s:2 1:2 s:5 1:3,4 ! >Fly"}, own="SQUAWKS",
          letters=("111111DD2222ggy", {}), scales={"1": ("Dk+", 0.16, 0.99), "2": ("gyy", 0.42, 0.95), "eye": (15, "D")},
          cls="Squawks", dy=-3, note="with `baserom_dkl2.gb` Donkey Kong Land 2's pictures of him",
          land2=((0x0F, 0x4001), LAND2_SQUAWKS, {
        "Fly": "h:SQUAWKS s:2 | land:0-6", "Shoot": "h:SQUAWKS s:2 land:10 s:5 land:11,12 ! >Fly"}, 0, True)),

    # ---- effects
    Group("Explosion", 38, ["YELLOW"], {"Burst": "s:2 0:0-14/2 !"}, own="BRIGHT", letters=("RmmRRmRmRRyyyyy", {}), scale=0.6,
          cost=14, cls="TntBarrel"),
    Group("Hit", 40, ["RED", "YELLOW"], {"Burst": "s:3 0:2-12/2 !"}, letters=("DggyyyyggDrrgyy", {}), note="where a hit lands"),
    Group("Splash", 375, [], {"Up": "s:2 0:0-14/2 !"}, own="GREY", letters=("ssssssssWWWWWWW", {}), threshold=3, cost=7,
          note="water"),
]


# What belongs to one world stands in a file of its own
for world in (4, 5, 6, 7):
    if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), "sprites_world%d.py" % world)):
        more = importlib.import_module("sprites_world%d" % world)
        for name in ("COLOURS", "PALETTES", "HITBOXES", "LETTERS"):
            for key, value in getattr(more, name, {}).items():
                if globals()[name].setdefault(key, value) != value:      # one table for all: a second meaning would change the first
                    raise SystemExit("sprites_world%d.py: %s has %r already, as something else" % (world, name, key))
        OURS += getattr(more, "PALETTES", {})
        ART.update(getattr(more, "ART", {}))
        GROUPS += more.GROUPS
