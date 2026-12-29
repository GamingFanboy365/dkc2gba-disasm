"""What becomes of which DKC2 sprite: colours, frames, animation scripts and hitboxes. Written by hand; the pictures
themselves are read from the GBA ROM when the game is built (sprites_convert.py).

Colours. Slots 0-3 of the object palettes hold the same four palettes in every level: the yellow one of the bananas,
Diddy's red, Dixie's pink and the Kongs' fur. Any sprite may use them, whatever palette its object has. An object can
have one more palette of its own (Group.own), which AllocObjPalette loads when the first such object appears.

Scripts are strings of
    3:0-15       frames of GBA animation 3 of the group's bank; 0-15/2 every second one, 5-0 backwards, 1,2,7 a list
    b32/0:3      a frame of another bank
    art:DK@x,y   a drawing from ART, at (x, y) in GBC pixels, only after a &
    A&B@x,y      frame A with frame B in front of it, moved by (x, y) GBA pixels; B may be a list as long as A
    s:3          frames per step, less one (OBJ_ANIM_SPEED): 3 shows each picture for 4 frames
    h:NAME       hitbox            |        the loop starts here
    !            anim_clear_flag   >Name    go on with that script of the group (>=Label: any label)
    3:0v         the frame upside down
    flip         turn round        held     from here on, the held object follows the Kong's hands
    pos:x,y      anim_var38        sfx:c,n  sound effect n on channel c
A script without `|` or `>` keeps its last picture.
"""

# Letters of the colours. A palette is a string of three letters: colours 1-3.
COLOURS = {
    "D": (5, 1, 1),                                              # the dark of every palette stands in for this one
    "g": (20, 12, 0), "y": (31, 30, 2),                          # gold, yellow
    "r": (30, 1, 1), "T": (31, 20, 14),                          # red, skin
    "p": (31, 7, 28), "b": (18, 6, 2),                           # pink, brown fur
    "s": (14, 13, 13), "w": (26, 26, 24), "W": (31, 31, 29),                        # grey, white
    "n": (9, 19, 2), "N": (24, 31, 12),                          # greens
    "l": (8, 11, 31), "L": (25, 22, 31),                         # blue, lilac
    "c": (7, 20, 21), "C": (19, 31, 31),                         # teal, ice
    "v": (10, 8, 20), "V": (23, 22, 30),                         # violets
    "e": (0, 14, 29), "B": (1, 1, 12), "G": (3, 3, 4),           # sea blue, dark blue, dark grey
    "o": (31, 15, 1),                                            # orange (only looked for, in no palette)
}
# name: (colours, first colour as shown, palette number in bank $80)
PALETTES = {
    "YELLOW": ("Dgy", (6, 2, 0), 0x00),
    "RED": ("DrT", (6, 1, 1), 0x01),
    "PINK": ("DpT", (6, 1, 2), 0x02),
    "FUR": ("DbT", (5, 1, 0), 0x3B),
    "GREY": ("Gsw", (3, 3, 4), 0x3C),
    "GREEN": ("DnN", (2, 5, 0), 0x3D),
    "BLUE": ("BlL", (2, 1, 11), 0x3E),
    "TEAL": ("DcC", (1, 6, 7), 0x18),
    "VIOLET": ("DvV", (3, 1, 8), 0x1C),
    "SEA": ("BeW", (0, 1, 13), 0x1D),
}
FIXED = ["YELLOW", "RED", "PINK", "FUR"]        # object palette slots 0-3 of every level

# GBA bank -> what its palette's colours 1-15 become ("." is left out), and weights of colours in the vote.
LETTERS = {
    0: ("DbbbTTTTTTrrrDT", {1: 0.6, 14: 2.0}),                    # Diddy (14 is the grey of the eyes)
    1: ("DbbbTTTDgypppDT", {8: 0.8, 11: 0.8, 14: 2.5}),           # Dixie
    32: ("DDggyyyyyrrrrry", {}),                                 # the letters DK on a barrel
    35: ("DDgyyrrygDrrrrr", {}), 36: ("DDgyyrrygDrrrrr", {}),    # the letters B and W
    261: ("DDDDDDDDDDDDDDD", {}), 262: ("DDDDDDDDDDDDDDD", {}), 263: ("DDDDDDDDDDDDDDD", {}),    # animals on a crate
    264: ("DDDDDDDDDDDDDDD", {}), 265: ("DDDDDDDDDDDDDDD", {}),
    267: ("DDbbbbbrrbTTTTT", {}),
}


# Labels that become unreadable when they shrink are drawn anew
ART = {
    "DK": ["DDDDDDDDDDDDD",
           "DrrrrDDrrDDrr",
           "DrrDrrDrrDrrD",
           "DrrDrrDrrrrDD",
           "DrrDrrDrrrDD.",
           "DrrDrrDrrrrDD",
           "DrrDrrDrrDrrD",
           "DrrrrDDrrDDrr",
           "DDDDDDDDDDDDD"],
    "TNT": ["DDDDDDDDDDDDDD",
            "DTTTDTDDTDTTTD",
            "DDTDDTTDTDDTDD",
            "DDTDDTDTTDDTDD",
            "DDTDDTDDTDDTDD",
            "DDTDDTDDTDDTDD",
            "DDDDDDDDDDDDDD"],
    "B": ["TTTT.",
          "TT.TT",
          "TT.TT",
          "TTTT.",
          "TT.TT",
          "TT.TT",
          "TTTT."],
    "W": ["TT...TT",
          "TT...TT",
          "TT.T.TT",
          "TT.T.TT",
          "TTTTTTT",
          "TTT.TTT",
          "TT...TT"],
    "COIN": ["DDDD.DD.DD",
             "DD.DDDD.DD",
             "DD.DDDDDD.",
             "DD.DDDDD..",
             "DD.DDDDDD.",
             "DD.DDDD.DD",
             "DDDD.DD.DD"],
    "DKSMALL": ["DDDDDDDDDD",
                "DTTDDTDTDD",
                "DTDTDTDTDD",
                "DTDTDTTDDD",
                "DTDTDTDTDD",
                "DTTDDTDTDD",
                "DDDDDDDDDD"],
    "CHECK": [".........DD",
              "........DD.",
              "DD.....DD..",
              "DDD...DD...",
              ".DDD.DD....",
              "..DDDD.....",
              "...DD......"],
    "UP": ["....D....",
           "...DTD...",
           "..DTTTD..",
           ".DTTTTTD.",
           "DTTTTTTTD",
           "DDDTTTDDD",
           "..DTTTD..",
           "..DTTTD..",
           "..DDDDD.."],
    "RIGHT": ["...DD....",
              "...DTD...",
              "DDDDTTD..",
              "DTTTTTTD.",
              "DTTTTTTTD",
              "DTTTTTTD.",
              "DDDDTTD..",
              "...DTD...",
              "...DD...."],
    "UPRIGHT": ["..DDDDDDD",
                "..DTTTTTD",
                "..DDTTTTD",
                "...DTTTTD",
                "..DTTTTTD",
                ".DTTTDDTD",
                "DTTTD.DDD",
                ".DTD.....",
                "..D......"],
}


class Group:
    """Animations that share a bank, palettes and a name: scripts become Anim_Dkc2_<name>_<script>."""

    def __init__(self, name, bank, palettes, scripts, own=None, letters=None, cost=None, threshold=4, scale=1.0,
                 cls="", note=""):
        self.name, self.bank, self.palettes, self.scripts, self.own = name, bank, palettes, scripts, own
        self.letters = {bank: letters} if letters else {}
        self.cost, self.threshold, self.scale = cost, threshold, scale
        self.cls, self.note = cls, note                          # actor class on the GBA; a remark for the list

    def letters_of(self, bank):
        return self.letters.get(bank) or LETTERS[bank]


# ---------------------------------------------------------------------------------------------------------------------
# Hitboxes: gHitboxDefs number of the GBA game, made 2/3 as big when built; or (half width, half height, x, y) as the
# engine has them. An actor's own number comes from its class record (tools/actors.py).
HITBOXES = {
    "KONG": 21,
    "KONG_ROLL": (6, 5, 0, -5),
    "KONG_CROUCH": (6, 5, 0, -5),
    "KONG_SWIM": (7, 6, 0, -2),
    "KONG_ROPE": (5, 9, 0, -1),
    "KONG_TEAM": (5, 12, 0, -12),
    "KONG_CARRY": 21,
    "NEEK": 92, "KLOMP": 93, "KLOBBER": 131, "KLOBBER_HIDDEN": 45, "KABOING": 112, "KRUNCHA": 107, "CLICKCLACK": 99,
    "KLINGER": 104, "ZINGER": 91, "FLITTER": 105, "FLOTSAM": 108, "LOCKJAW": 109, "SHURI": 113,
    "PUFTUP": (7, 5, 0, 0), "PUFTUP_BIG": (10, 10, 0, 0), "PUFTUP_SPINE": 111,
    "KANNON": 121, "CANNONBALL": 46, "KROW": 120, "EGG": 48, "MININECKY": 114,
    "BARREL": 45, "CRATE": 45, "CHEST": 47, "ANIMALCRATE": 83, "CANNON": 52, "ARROW": 54, "STARBARREL": 49,
    "KONGCANNON": 71,
    "BANANA": 100, "BUNCH": 101, "LETTER": 44, "BANANACOIN": 97, "KREMKOIN": 96, "DKCOIN": 95, "FEATHER": 98,
    "BALLOON": 43, "TARGET": 94, "HOOK": 70,
    "RAMBI": 84, "ENGUARDE": 86, "SQUAWKS": 87, "SQUAWKSEGG": 60, "RATTLY": 85,
}


def kong(**own):
    """The scripts of a Kong: those that are the same for both, and its own."""
    s = {
        "Jump": "h:KONG s:1 3:3-9 s:3 | 3:10",
        "Recoil": "h:KONG s:3 | 3:5",
        "Bounce": "h:KONG_ROLL s:3 | 7:0-14/2",
        "Turn": "s:3 6:0,1 flip 6:1,0 ! >Idle",
        "RopeHang": "h:KONG_ROPE s:5 | 14:0",
        "RopeTurn": "s:2 14:1-3 flip 14:3-1 ! >RopeHang",
        "RopeClimbUp": "h:KONG_ROPE s:2 | 13:0-11",
        "RopeSlideDown": "h:KONG_ROPE s:2 | 13:11-0",
        "RopesTurn": "h:KONG_ROPE s:2 15:0-5 ! >RopesHang",      # between two ropes, facing the player
        "RopesHang": "h:KONG_ROPE s:4 | 16:0",
        "RopesClimb": "h:KONG_ROPE s:3 | 16:0-7",
        "HookHang": "h:KONG_ROPE s:3 22:0-3 s:4 | 23:0-5,4-1",
        "Hang": "h:KONG s:4 | 16:0",
        "InBarrel": "h:KONG s:3 | 7:0-14/2",
        "HardFall": "h:KONG s:3 7:0,2 s:4 | 3:10-12",
    }
    s.update(own)
    return s


DIDDY = kong(**{
    "Idle": "h:KONG s:99 0:0 s:9 0:1-15/2 s:60 0:0 s:9 1:0-22/2 1:0-22/2 0:1-15/2 s:119 | 0:0",
    "Walk": "h:KONG s:2 | 2:0-7 ! 2:8-15",
    "Run": "h:KONG s:2 | 5:0-6 ! 5:7-12",
    "Roll": "h:KONG_ROLL s:1 4:5-17 ! | 4:6-17",                 # the cartwheel; lengths fit kongs_consts.inc
    "RollOn": "h:KONG_ROLL s:2 | 4:6-17 !",
    "ArmsOut": "s:2 | 9:14",
    "Fall": "h:KONG s:3 3:10 | 3:11,12",
    "Land": "h:KONG s:1 3:0-2 ! >Idle",
    "Teeter": "h:KONG s:6 9:0-4/2 | 9:6-16/2 9:14-8/2",
    "Hurt": "s:4 10:0-6 s:7 10:7-12 sfx:2,0x56 | 10:13-15,14",
    "PickUp": "h:KONG_CARRY s:1 held 18:0-4 ! | 19:0",
    "PutDown": "h:KONG_CARRY s:1 held 18:4-0 ! | 18:0",
    "Throw": "h:KONG_CARRY s:2 held 20:0-4 ! 20:6-18/3 ! >Idle",
    "CarryWalk": "h:KONG_CARRY s:5 held | 19:3-9/2 ! 19:11-17/2",
    "Carry": "h:KONG_CARRY s:5 held | 19:0,1,2,1",
    "CarryJump": "h:KONG_CARRY s:3 held | 19:8",
    "Crouch": "h:KONG_CROUCH s:2 8:0-4 ! | s:50 8:4 s:9 8:6 s:30 8:8 s:9 8:10 s:30 8:12 s:9 8:10-6/2",
    "StandUp": "h:KONG_CROUCH s:2 8:3-0 ! >Idle",
    "Swim": "h:KONG_SWIM s:7 | 11:0-14/2",
    "SwimStroke": "h:KONG_SWIM s:3 11:0-14/2 ! >Swim",
    "SwimDash": "h:KONG_SWIM s:3 | 12:0,1",
    "Crawl": "h:KONG_CROUCH s:3 | 8:4-8 ! 8:7-5",
    "CrawlStop": "h:KONG_CROUCH s:6 | 8:4",
    "BarrelRide": "h:KONG s:1 | 2:0-15",
    "HandSlap": "h:KONG_CROUCH s:3 8:4 8:4 ! 8:4 8:4 ! >Crouch",
    "Win": "s:9 24:0-8/2 | 24:10-20/2,18-12/2",
    "Lose": "s:7 10:7-12 | 10:13-15,14",
    "Dizzy": "h:KONG s:3 | 34:0-5,4-1",
    "SkullCart": "h:KONG s:5 34:0-5 | 34:4,3",
    "HeldUp": "h:KONG s:3 | 36:0-7",
    # with Dixie on the shoulders; she is an object of her own, in front of him
    "TeamUp": "h:KONG_TEAM s:5 37:0-2 ! | 38:3",
    "TeamIdle": "h:KONG_TEAM s:9 | 38:3-5,4",
    "TeamWalk": "h:KONG_TEAM s:3 | 38:0-5 ! 38:6-10",
    "TeamJump": "h:KONG_TEAM s:3 38:5 | 38:3",
    "TeamThrow": "h:KONG_TEAM s:3 20:0-18/2 ! >Idle",
    # as the partner. That object is TEAM_HEIGHT above the leader, the GBA's is where he is: 20 and 2 pixels down
    "Thrown": "h:KONG_ROLL s:3 | 7:0-14/2",
    "OnShoulders": "s:7 | 39:0,4,5,6,5,4,7,8,9,8,7@0,22",
})

DIXIE = kong(**{
    "Idle": "h:KONG s:12 0:0-3,2,1 0:0-3,2,1 0:0-3,2,1 s:11 1:0-10/2 s:15 1:11 s:11 1:10-0/2 s:12 | 0:0-3,2,1",
    "Walk": "h:KONG s:2 | 2:0-7 ! 2:8-15",
    "Run": "h:KONG s:1 | 5:0-7 ! 5:8-15",
    "Roll": "h:KONG_ROLL s:2 4:5-17 ! | 4:6-17",                 # the ponytail twirl along the ground
    "RollOn": "h:KONG_ROLL s:2 | 4:6-17 !",
    "ArmsOut": "s:2 | 9:8",
    "Fall": "h:KONG s:3 3:9-11 | 3:11,12",
    "Land": "h:KONG s:1 3:0-2 ! >Idle",
    "Teeter": "h:KONG s:6 9:0-4/2 | 9:5-13/2 9:11-7/2",
    "Hurt": "s:9 10:0-8/2 s:10 10:10-18/2 sfx:2,0x56 s:7 | 10:20-22,21",
    "HeliSpin": "h:KONG s:1 24:0-2 | 24:3-11",
    "PickUp": "h:KONG_CARRY s:1 held 18:0-18/2 ! | 18:19",
    "PutDown": "h:KONG_CARRY s:1 held 18:18-0/2 ! | 18:0",
    "Throw": "h:KONG_CARRY s:3 held 21:0-14/2,17 ! 21:18-22/2 ! >Idle",
    "CarryWalk": "h:KONG_CARRY s:5 held | 20:0-6/2 ! 20:8-14/2",
    "Carry": "h:KONG_CARRY s:20 held | 19:0,1",
    "CarryJump": "h:KONG_CARRY s:3 held | 20:4",
    "Crouch": "h:KONG_CROUCH s:2 8:0-6 ! | 8:6",
    "StandUp": "h:KONG_CROUCH s:2 8:5-0 ! >Idle",
    "Swim": "h:KONG_SWIM s:7 | 11:0-14/2",
    "SwimStroke": "h:KONG_SWIM s:3 11:0-14/2 ! >Swim",
    "SwimDash": "h:KONG_SWIM s:3 | 12:0,1",
    "Crawl": "h:KONG_CROUCH s:3 | 8:3-6 ! 8:5,4",
    "CrawlStop": "h:KONG_CROUCH s:6 | 8:6",
    "BarrelRide": "h:KONG s:1 | 2:0-15",
    "HandSlap": "h:KONG_CROUCH s:3 8:6 8:6 ! 8:6 8:6 ! >Crouch",
    "Win": "s:9 25:0-6/2 | 25:8-26/2",
    "Lose": "s:7 10:14-19 | 10:20-22,21",
    "Dizzy": "h:KONG s:5 | 33:0-2,1",
    "SkullCart": "h:KONG s:5 | 33:0-2,1",
    "HeldUp": "h:KONG s:3 | 35:0-7",
    "TeamUp": "h:KONG_TEAM s:5 36:0-2 ! | 37:4",
    "TeamIdle": "h:KONG_TEAM s:9 | 37:4-6,5",
    "TeamWalk": "h:KONG_TEAM s:3 | 37:0-5 ! 37:6-10",
    "TeamJump": "h:KONG_TEAM s:3 37:6 | 37:4",
    "TeamThrow": "h:KONG_TEAM s:3 21:0-14/2,17 ! 21:18-22/2 ! >Idle",
    "Thrown": "h:KONG_ROLL s:3 | 7:0-14/2",
    "OnShoulders": "s:15 | 38:4-14/2@0,22",
})

# Letters of the wooden things (barrels, crates, the chest)
WOOD = ("DDbbbbbbTDDDTTT", {12: 2.0, 13: 1.3, 14: 1.3, 15: 1.3})     # the hoops (12) dark, only white things light
CRATE = ("DDbbbbTTTDDbTTT", {})
GOLD = "DDggggggyyyyyyy"

TURN = "s:%d %d:0-%d flip %d:%d-0 ! >%s"                         # half way to the player, then the same back


# (bank, animation, frame) -> x from, x to in GBC pixels: here Dixie's hair, above HAIR_Y, is made blond. While it
# whirls the GBA draws it in the colours of her skin, which would look like a big hand on the GBC.
HAIR_Y = -10
HAIR = {(1, 24, 2): (-17, -6), (1, 24, 3): (-20, -3), (1, 24, 4): (-20, -5), (1, 24, 5): (-22, -5), (1, 24, 6): (-22, -8),
        (1, 24, 7): (6, 20), (1, 24, 8): (0, 20), (1, 24, 9): (3, 22), (1, 24, 10): (4, 24), (1, 24, 11): (7, 24)}

PARTNER_ICON = (31, "3:0&art:DKSMALL@-5,-11", 0.84)             # DK barrel in the corner when both Kongs are along


def turn(speed, anim, last, then):
    return TURN % (speed, anim, last, anim, last, then)


def balloon(name, letters, own=None):
    return Group(name, 18, [] if own else ["RED"], {"Float": "h:BALLOON s:5 | 0:0-7,6-1"}, own=own, letters=letters,
                 cls="ExtraLifeBalloon")


RAMBI = ("DDssssWWWWWrrTW", {})
ENGUARDE = ("BBBeeeWWWeeWWeW", {3: 0.7})


def ridden(name, bank, kong, box, sit, up, down, walk, own, letters):
    """Rambi with a Kong on the back; the game draws both at the same position."""
    b = "b%d/" % bank
    g = Group(name, kong, ["RED", "PINK", "FUR"] + (["YELLOW"] if kong else []), {
        "Idle": "%s s:9 | %s2:0-4,3-1&%s" % (box, b, sit),
        "Walk": "%s s:5 | %s4:0-6/2&%s ! %s4:8-14/2&%s" % (box, b, walk, b, walk),
        "Charge": "%s s:3 | %s4:0-6/2&%s ! %s4:8-14/2&%s" % (box, b, walk, b, walk),
        "Turn": "s:3 %s5:0,1&%s flip %s5:1,0&%s ! >Walk" % (b, sit, b, sit),
        "Jump": "%s s:3 %s1:0-3&%s" % (box, b, up),
        "Fall": "%s s:3 %s1:4-6&%s" % (box, b, down),
        "InAir": "%s s:3 %s1:0-3&%s %s1:4-6&%s" % (box, b, up, b, down),
        "Land": "%s s:2 %s1:4,5,0&%s ! >Walk" % (box, b, sit),
        "Attack": "%s s:3 %s3:0,2,4,6,7&%s ! >Walk" % (box, b, sit),
    }, own=own, cls="Rambi", cost=6)
    g.letters[bank] = letters
    return g


def swimming(name, kong, rider):
    g = Group(name, kong, ["RED", "PINK", "FUR"] + (["YELLOW"] if kong else []), {
        "Swim": "h:ENGUARDE s:5 | b9/2:0-14/2&%s" % rider,
        "Attack": "h:ENGUARDE s:3 b9/0:0-15/3&%s ! >Swim" % rider,
        "Turn": "s:2 b9/3:0-3&%s flip ! >Swim" % rider,
    }, own="SEA", cls="Enguarde", cost=6)
    g.letters[9] = ENGUARDE
    return g


GROUPS = [
    Group("Diddy", 0, FIXED, DIDDY, cost=3.0, cls="PlayerKong"),
    Group("Dixie", 1, FIXED, DIXIE, cost=3.5, cls="PlayerKong"),

    # ---- enemies. Frames per step are the GBA game's (docs/sprites.md)
    Group("Neek", 325, ["FUR"], {
        "Walk": "h:NEEK s:3 | 2:0-7", "Turn": turn(1, 1, 2, "Walk"), "Defeated": "s:7 0:0-5",
    }, own="GREY", letters=("DDsssWWWbbTTTWW", {1: 0.8}), cls="Neek"),
    Group("Klomp", 317, ["YELLOW"], {
        "Walk": "h:KLOMP s:3 | 2:0-8", "Turn": turn(3, 1, 2, "Walk"), "Defeated": "s:3 0:0-5",
    }, own="GREEN", letters=("DDnnnNNNNggyyNN", {2: 0.6}), cls="Klomp"),
    Group("Klobber", 315, ["FUR"], {
        "Hidden": "h:KLOBBER_HIDDEN | 0:0", "PopOut": "h:KLOBBER s:3 0:0-11 ! >Run", "Run": "h:KLOBBER s:1 | 1:0-10",
        "Withdraw": "h:KLOBBER s:3 0:11-0 ! >Hidden", "Turn": turn(3, 3, 2, "Run"), "Defeated": "s:3 | 2:0",
    }, own="GREEN", letters=("TbbbDDbbTDNnnNn", {6: 1.4, 10: 0.7}), cls="Klobber"),
    Group("Kaboing", 309, ["FUR", "YELLOW"], {
        "Wait": "h:KABOING s:5 | 2:0-2,1", "Launch": "h:KABOING s:1 1:5-12", "Airborne": "h:KABOING s:1 1:12-8",
        "Land": "h:KABOING s:1 1:0-4 ! >Wait", "Turn": turn(4, 3, 1, "Wait"), "Defeated": "s:4 0:0-4",
    }, letters=("DbbTTTbbgTTbyyT", {1: 0.7}), cls="Kaboing"),
    Group("Kruncha", 320, ["YELLOW"], {
        "Walk": "h:KRUNCHA s:3 | 3:0-10", "Turn": turn(2, 2, 1, "Walk"),
        "GetAngry": "h:KRUNCHA s:2 0:0-9 0:8,7-9 0:8,7-0 ! >Walk", "Defeated": "s:4 0:0 1:0-5",
    }, own="TEAL", letters=("DccccCCgggyyrCC", {13: 2.0}), cls="Kruncha", cost=6),
    Group("ClickClack", 307, [], {
        "Walk": "h:CLICKCLACK s:3 | 3:0-7", "Turn": turn(3, 2, 1, "Walk"), "FlipOver": "h:CLICKCLACK s:3 1:0-7",
        "Dropped": "h:CLICKCLACK s:3 | 0:0-7", "Held": "h:CLICKCLACK s:3 | 1:7-4,5,6", "Defeated": "s:3 1:0-7",
    }, own="VIOLET", letters=("DDvvvvvvVVVVVVV", {}), cls="ClickClack"),
    Group("Klinger", 313, ["YELLOW"], {
        "Climb": "h:KLINGER s:7 | 0:0-14/2", "SlideDown": "h:KLINGER s:3 2:0-2 | 2:3-7", "Defeated": "s:7 1:0-3",
    }, own="GREEN", letters=("DDgggggyrgyDnnN", {2: 0.8}), cls="Klinger"),
    Group("Zinger", 330, ["YELLOW"], {
        "Fly": "h:ZINGER s:2 | 1:0-7", "Turn": turn(3, 2, 1, "Fly"), "Defeated": "s:4 0:0-4",
    }, own="BLUE", letters=("DDDLlDLBLDgyyyL", {10: 0.8}), cls="Zinger"),
    # the one that a jump on its back does not defeat: only the colours differ
    Group("ZingerRed", 330, ["RED"], {
        "Fly": "h:ZINGER s:2 | 1:0-7", "Turn": turn(3, 2, 1, "Fly"), "Defeated": "s:4 0:0-4",
    }, own="BLUE", letters=("DDDLlDLBLDrrrTL", {10: 0.8}), cls="Zinger"),
    Group("Flitter", 306, [], {
        "Fly": "h:FLITTER s:1 | 0:0-7", "Turn": "h:FLITTER s:2 2:0-7 flip ! >Fly", "Defeated": "s:2 1:0-2 s:5 | 1:3-11/2",
    }, own="BLUE", letters=("BBllLLLBBlllLLL", {}), cls="Flitter"),
    Group("Flotsam", 308, [], {
        "Swim": "h:FLOTSAM s:7 | 1:0-10/2", "Turn": "h:FLOTSAM s:3 2:0-7 flip ! >Swim", "Defeated": "s:3 0:0-3",
    }, own="BLUE", letters=("BBBBBllllLlLlLL", {}), cls="Flotsam"),
    Group("Lockjaw", 323, ["RED", "YELLOW"], {
        "Swim": "h:LOCKJAW s:7 | 2:0-10/2", "Turn": "h:LOCKJAW s:3 3:0-6 flip ! >Swim",
        "BackUp": "h:LOCKJAW s:3 | 1:1,2,1,0", "Lunge": "h:LOCKJAW s:4 1:0-4 | 1:5-7", "Defeated": "s:3 0:0",
    }, letters=("DDDrrrrrgyyyyTT", {}), cls="Lockjaw"),
    Group("Shuri", 328, ["RED"], {
        "Wait": "h:SHURI s:4 | 0:0-7", "Fly": "h:SHURI s:4 | 2:0-12/2", "Defeated": "s:3 1:0",
    }, letters=("DDrrDTTrrTrTTTT", {}), cls="Shuri"),
    Group("Puftup", 326, ["FUR"], {
        "Swim": "h:PUFTUP s:9 | 2:0-12/2", "Turn": "h:PUFTUP s:4 3:0-5 flip ! >Swim",
        "Inflate": "h:PUFTUP_BIG s:5 1:0-10/2 1:11 !", "Deflate": "h:PUFTUP s:5 1:11,10-0/2 ! >Swim",
        "Burst": "h:PUFTUP_BIG s:3 1:10,8,10,11 !", "Defeated": "s:4 0:0-3",
        "Spine": "h:PUFTUP_SPINE s:3 4:0-7",
    }, own="GREY", letters=("DbbTTDsWsssWWbW", {}), cls="Puftup"),
    Group("Kannon", 311, ["FUR", "YELLOW"], {
        "Idle": "h:KANNON s:10 | 0:0-2,1", "FireBall": "h:KANNON s:3 2:0-10/2 ! 2:8,6 >Idle",
        "IdleBarrel": "h:KANNON s:10 | 3:0", "FireBarrel": "h:KANNON s:3 3:0-8/2 ! 3:6 >IdleBarrel",
        "Recoil": "h:KANNON s:4 4:0,1 ! >Idle", "Defeated": "s:4 1:0-5",
    }, own="GREY", letters=("DssWbbTTTyyybTW", {1: 0.9}), cls="Kannon", cost=6),
    Group("Cannonball", 227, [], {
        "Fly": "h:CANNONBALL s:2 | 0:0-7", "Spikes": "s:3 1:0-6",
    }, own="GREY", letters=("WWWWWWssssGGGGG", {}), cls="KannonBall"),
    Group("Krow", 362, ["YELLOW"], {
        "Fly": "h:KROW s:2 | 1:0-11", "Hold": "h:KROW s:4 2:0-2", "Dive": "h:KROW s:4 0:0-5", "Lie": "s:5 | 3:0,1",
        "Defeated": "s:4 2:0-2 0:0-5 s:5 | 3:0,1",
    }, own="GREY", letters=("GGGGsssWDgggyyy", {4: 0.7}), cls="Krow", cost=6),
    Group("KrowEgg", 228, [], {
        "Turn": "h:EGG s:3 | 0:0-15/2", "Still": "h:EGG | 0:0", "Crack": "h:EGG s:5 1:0-4 !", "Shell": "s:3 | 2:0-7",
        "Twigs": "s:3 | 3:0-5",
    }, own="GREY", letters=("DDsssssWWWWWWWW", {}), cls="KrowEgg"),
    Group("MiniNecky", 324, ["RED"], {
        "FlyIn": "h:MININECKY s:3 | 1:0-10/2", "BackUp": "h:MININECKY s:3 | 2:0-3", "Swoop": "h:MININECKY s:7 2:4-11",
        "Defeated": "s:15 0:0-2 | 0:3,4",
    }, own="GREY", letters=("rDTTTTTGGsssWWW", {8: 0.8}), cls="MiniNecky"),

    # ---- barrels and what is made of wood
    Group("Barrel", 31, ["FUR"], {
        "Stand": "h:BARREL s:3 | 3:0", "PickUp": "h:BARREL s:3 1:0-3 >Held", "Held": "h:BARREL s:3 | 1:3",
        "PutDown": "h:BARREL s:3 1:3-0 ! >Stand", "Roll": "h:BARREL s:3 | 2:0-7", "Tumble": "h:BARREL s:3 | 3:0-7",
    }, letters=WOOD, cls="Barrel"),
    Group("DkBarrel", 31, ["RED", "FUR", "YELLOW"], {
        "Stand": "h:BARREL s:3 | 3:0&art:DK@-6,-14", "Blink": "h:BARREL s:7 | 3:0&art:DK@-6,-14 3:0",
        "PickUp": "h:BARREL s:3 1:0-3 >Held", "Held": "h:BARREL s:3 | 1:3",
        "PutDown": "h:BARREL s:3 1:3-0 ! >Stand", "Roll": "h:BARREL s:3 | 2:0-7", "Burst": "s:3 b32/0:0-7 !",
    }, letters=WOOD, cls="DkBarrel17"),
    Group("TntBarrel", 37, ["FUR"], {
        "Stand": "h:BARREL s:3 | 0:0&art:TNT@-7,-14", "PickUp": "h:BARREL s:3 1:0-3&art:TNT@-7,-13 >Held",
        "Held": "h:BARREL s:3 | 1:3&art:TNT@-7,-13", "PutDown": "h:BARREL s:3 1:3-0&art:TNT@-7,-13 ! >Stand",
    }, letters=("DDbbbbbbbDDDbbb", {12: 2.0}), cls="TntBarrel"),
    Group("Crate", 33, ["FUR"], {
        "Stand": "h:CRATE s:3 | 0:0", "PickUp": "h:CRATE s:3 0:0-3 >Held", "Held": "h:CRATE s:3 | 0:3",
        "PutDown": "h:CRATE s:3 0:3-0 ! >Stand",
    }, letters=CRATE, cls="Crate"),
    Group("Chest", 34, ["FUR"], {"Stand": "h:CHEST s:3 | 0:0"}, letters=WOOD, cls="TreasureChest"),
    Group("AnimalCrate", 260, ["FUR"], {
        "Rambi": "h:ANIMALCRATE | 0:0&b263/0:0", "Enguarde": "h:ANIMALCRATE | 0:0&b261/0:0",
        "Squawks": "h:ANIMALCRATE | 0:0&b262/0:0", "Rattly": "h:ANIMALCRATE | 0:0&b264/0:0",
        "Squitter": "h:ANIMALCRATE | 0:0&b265/0:0", "Break": "s:9 1:0 !",
    }, letters=WOOD, cls="AnimalCrate"),
    Group("BonusBarrel", 44, ["RED", "FUR", "YELLOW"], {
        "Stand": "h:CANNON s:3 | 0:0&b35/0:0@0,-14&art:B@-2,-12", "LetterBurst": "s:5 b35/1:0-8/2 !",
    }, letters=WOOD, cls="BonusBarrel"),
    Group("WarpBarrel", 44, ["RED", "FUR", "YELLOW"], {"Stand": "h:CANNON s:3 | 0:0&b36/0:0@0,-14&art:W@-3,-12"},
          letters=WOOD, cls="WarpBarrel"),
    Group("BarrelCannon", 44, ["FUR"], {"Turn": "h:CANNON s:3 | 0:0-15"}, letters=WOOD, cls="BarrelCannon",
          note="frame n + 1 points n * 22.5 degrees clockwise from up"),
    Group("AutoBarrel", 43, ["FUR"], {"Turn": "h:CANNON s:3 | 0:0-15"}, letters=WOOD, cls="AutoFireBarrel",
          note="fires at once; frames as BarrelCannon"),
    Group("ArrowBarrel", 259, ["FUR"], {
        "Up": "h:ARROW | 0:0&art:UP@-5,-2", "UpRight": "h:ARROW | 0:1&art:UPRIGHT@-5,-5",
        "Right": "h:ARROW | 0:2&art:RIGHT@-4,-5",
        "DownRight": "h:ARROW | 0:1v&art:UPRIGHT_v@-5,-5", "Down": "h:ARROW | 0:0v&art:UP_v@-5,-8",
    }, letters=WOOD, cls="ArrowBarrel", note="flip the object for the directions to the left"),
    Group("StarBarrel", 30, ["FUR"], {"Turn": "h:STARBARREL s:3 | 0:0-7"}, letters=WOOD, cls="StarBarrel"),
    Group("InvincibilityBarrel", 269, ["FUR"], {"Stand": "h:CANNON | 0:0"}, letters=WOOD,
          cls="InvincibilityBarrel"),
    Group("Debris", 29, ["FUR"], {"A": "s:3 | 0:0-7", "B": "s:3 | 1:0-7", "C": "s:3 | 2:0-7"}, letters=WOOD,
          note="splinters of a barrel or crate"),
    Group("KongCannon", 297, ["FUR"], {"Stand": "h:KONGCANNON | 0:0"}, own="GREY",
          letters=("DDDsbbbTssDWWTW", {}), cls="KongCannon"),
    Group("NoAnimalSign", 266, ["FUR", "RED"], {
        "Rambi": "| 0:0&b267/0:0", "Enguarde": "| 0:0&b267/1:0", "Squawks": "| 0:0&b267/2:0",
        "Rattly": "| 0:0&b267/3:0", "Squitter": "| 0:0&b267/4:0",
    }, letters=("DDbbbbbrrbTTTTT", {}), cls="NoAnimalSign"),

    # ---- things to collect
    Group("Banana", 22, ["YELLOW"], {"Spin": "h:BANANA s:3 | 0:0-7"}, letters=("DggyyyyyDDDDDyy", {}), cls="Banana"),
    Group("BananaBunch", 23, ["YELLOW"], {"Spin": "h:BUNCH s:4 | 0:0-5,4-1"}, letters=("DggyyyyyDDDDDyy", {}),
          cls="BananaBunchPickup"),
    Group("KongLetter", 20, ["YELLOW"], {
        "K": "h:LETTER s:3 | 0:0-7", "O": "h:LETTER s:3 | 1:0-7", "N": "h:LETTER s:3 | 2:0-7", "G": "h:LETTER s:3 | 3:0-7",
    }, letters=("DDggyyyyyDDDDDy", {}), cls="KongLetter"),
    Group("BananaCoin", 294, ["YELLOW"], {"Spin": "h:BANANACOIN s:3 | 0:0-7"}, letters=(GOLD, {}), cls="BananaCoin"),
    Group("Kremkoin", 294, ["YELLOW"], {"Spin": "h:KREMKOIN s:3 | 3:0-7", "Taken": "h:KREMKOIN | 4:0&art:CHECK@-5,-11"},
          letters=(GOLD, {}), cls="Kremkoin"),
    Group("DkCoin", 294, ["YELLOW"], {"Spin": "h:DKCOIN s:3 | 1:0-2 1:3-5&art:COIN@-5,-12 1:6,7", "Taken": "h:DKCOIN | 1:4&art:CHECK@-5,-12"}, letters=(GOLD, {}),
          cls="DkCoin"),
    Group("GoldenFeather", 232, ["YELLOW"], {"Float": "h:FEATHER s:3 | 0:0-7,6-1"}, letters=(GOLD, {}),
          cls="GoldenFeather"),
    balloon("BalloonRed", ("DDDrrrrrrrTTTTT", {3: 0.7})),
    balloon("BalloonGreen", ("DDDnnnnnnnNNNNN", {3: 0.7}), "GREEN"),
    balloon("BalloonBlue", ("DDDlllllllLLLLL", {3: 0.7}), "BLUE"),
    Group("BonusStar", 296, ["YELLOW"], {"Spin": "h:BANANA s:3 | 0:0-7"}, letters=("DggyyyyyDDDgyyy", {}), cls="BonusStar"),
    Group("LevelTarget", 245, ["RED", "FUR"], {"Plate": "h:TARGET | 0:0", "Hit": "h:TARGET s:3 | 0:1,0", "Pole": "| 1:0"},
          own="BLUE", letters=("DDrLTDbbTbbDLll", {}), cls="LevelTarget"),
    Group("Hook", 45, [], {"Hang": "h:HOOK | 0:0"}, own="GREY", letters=("WWWWWWWWWWWsDDD", {}), cls="Hook"),

    # ---- animal friends
    Group("Rambi", 7, ["RED"], {
        "Idle": "h:RAMBI s:7 | 2:0-5,4-1", "Walk": "h:RAMBI s:5 | 4:0-14/2",
    }, own="GREY", letters=RAMBI, cls="Rambi", cost=6, note="without a rider"),
    ridden("RambiDiddy", 7, 0, "h:RAMBI", "28:0", "28:0,1,2,3", "28:4,5,5", "30:0", "GREY", RAMBI),
    ridden("RambiDixie", 7, 1, "h:RAMBI", "b1/29:0", "b1/29:0,1,2,3", "b1/29:4,5,6", "b1/29:0", "GREY", RAMBI),
    Group("Enguarde", 9, [], {"Swim": "h:ENGUARDE s:5 | 2:0-14/2"}, own="SEA", letters=ENGUARDE, cls="Enguarde", cost=6,
          note="without a rider"),
    swimming("EnguardeDiddy", 0, "29:0@0,13"),
    swimming("EnguardeDixie", 1, "b1/29:0@0,4"),
    Group("Squawks", 10, ["RED", "YELLOW"], {
        "Fly": "h:SQUAWKS s:3 | 0:0-12/2", "Stand": "h:SQUAWKS s:5 | 1:0-4,3-1", "Turn": turn(2, 3, 1, "Fly"),
    }, own="GREEN", letters=("DDnnnNDrgyyyrrT", {}), cls="Squawks"),
    Group("SquawksEgg", 11, ["YELLOW"], {"Fly": "h:SQUAWKSEGG s:1 | 0:0-7"}, letters=("DDgggyDgggyyDgy", {}),
          cls="SquawksEgg"),
    Group("Rattly", 8, ["RED", "YELLOW"], {
        "Idle": "h:RATTLY s:5 | 0:0-4,3-1", "Hop": "h:RATTLY s:1 0:3-6 0:5-0 ! >Idle", "Jump": "h:RATTLY s:1 0:1-9/2",
        "Land": "h:RATTLY s:1 0:8-0 ! >Idle", "Charge": "h:RATTLY s:3 0:0-6",
    }, own="GREEN", letters=("DDnnNNrrTTggyyN", {}), cls="Rattly"),

    # ---- effects
    Group("Smoke", 28, [], {"Puff": "s:2 0:0-14/2 !"}, own="GREY", letters=("sssssssssWWWWWW", {}), scale=0.75, cost=8),
    Group("Dust", 28, ["FUR"], {"Puff": "s:3 0:0-14/2 !"}, letters=("DDDbbbbbbTTTTTT", {}), scale=0.75, cost=8,
          note="smoke for any object: where a barrel breaks"),
    Group("Explosion", 38, ["RED", "YELLOW"], {"Burst": "s:2 0:0-14/2 !"}, letters=("rDDrrDrDrgggyyy", {}), scale=0.5,
          cost=8, cls="TntBarrel"),
    Group("Hit", 40, ["RED", "YELLOW"], {"Burst": "s:3 0:2-12/2 !"}, letters=("DggyyyyggDrrgyy", {}), note="where a hit lands"),
    Group("Splash", 375, [], {"Up": "s:2 0:0-14/2 !"}, own="GREY", letters=("ssssssssWWWWWWW", {}), threshold=3, cost=7,
          note="water"),
]
