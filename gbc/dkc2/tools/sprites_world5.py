"""Sprites of World 5, Gloomy Gulch: what sprites_table.py takes in besides its own (the language is explained there)."""
from sprites_table import GROUND, Group, turn

COLOURS = {
    "P": (1, 1, 17), "Q": (8, 11, 30), "U": (27, 25, 31),        # the blues of the ghosts
    "E": (9, 0, 13), "I": (19, 8, 26),                           # the violet Squawks
}

# name: (colours, first colour as shown, palette number in bank $80)
PALETTES = {
    "KABOOM": ("mRW", (13, 0, 0), 0x35),                         # Kaboom, and the white letters on his barrel
    "BIRD": ("Bkl", (1, 1, 12), 0x36),                           # the small birds of the woods
    "GHOST": ("PQU", (1, 1, 17), 0x38),                          # Kreepy Krow, his Mini-Neckies and eggs
    "PURPLE": ("EIY", (9, 0, 13), 0x3A),                         # Squawks of Parrot Chute Panic, in the pictures of the green one
}

HITBOXES = {}

ART = {
    # leaves in the wind, from three sides
    "LEAF_FLAT": ["....yy.",
                  "..yygg.",
                  ".gygg..",
                  "ggDg...",
                  "Dgg....",
                  "D......"],
    "LEAF_EDGE": [".......",
                  "...ggy.",
                  ".gggDD.",
                  "DD.....",
                  "......."],
    "LEAF_DOWN": [".gyy...",
                  "ggDyy..",
                  "ggggDy.",
                  ".gggg..",
                  "....DD."],
}

KREEPY = Group("KreepyKrow", 362, ["PINK"], {
    "Fly": "h:KROW s:2 | 1:0-11&b363/1:0@0,0", "Laugh": "h:KROW s:2 | 1:0-11&b363/2:0,0,1,1,2,2,1,1,2,2,1,1@0,0",
    "Turn": "h:KROW s:4 2:0-2&b363/3:0-2@0,0",
}, own="GHOST", letters=("PPQQQQQUPPQUUUU", {}), cost=11, line=8, cls="KreepyKrow")
KREEPY.letters[363] = ("pppPQQUPPQQQUUU", {})

GROUPS = [
    # placed by the top, 82 above the GBA's place
    Group("GhostRope", 331, ["RED"], {"Appear": "s:4 0:0-7@0,82", "Solid": "s:6 0:8@0,82 0:9@0,82"}, own="STEEL",
          letters=("RRaaaaatttWWWWW", {}), cost=10, cls="GhostRope"),
    Group("Leaf", 148, ["YELLOW"], {"Turn": "s:7 | art:LEAF_FLAT@-3,-3 art:LEAF_EDGE@-3,-3 art:LEAF_DOWN@-3,-3"},
          letters=("y" * 15, {}), cls="WindZone", note="drawn by hand"),
    Group("Kaboom", 316, ["YELLOW", "BROWN"], {
        "Hidden": "h:KLOBBER_HIDDEN | 0:0", "PopOut": "h:KLOBBER s:3 0:0-11 ! >Run", "Run": "h:KLOBBER s:1 | 1:0-10",
        "Withdraw": "h:KLOBBER s:3 0:11-0 ! >Hidden", "Turn": turn(3, 3, 2, "Run"), "Defeated": "s:3 | 2:0",
    }, own="KABOOM", letters=("TbbbDDbWWDRRRWm", {8: 1.5, 6: 0.8}), cost=9, outline=True, strong="W", cls="Kaboom", dy=GROUND,
          note="with `baserom_dkl2.gb` Donkey Kong Land 2's Klobber in his colours",
          land2=(((0x07, 0x4680), (0x07, 0x4F60)), ("ttttDD^ttDrrrrr", {"^": "WWm", "t": "gbD", "r": "RRm", "w": ((0x0C, 0x4900), 0, (-8, -17, 9, -1), "t")}), {
        "Hidden": "h:KLOBBER_HIDDEN | land1:0=0:0",
        "PopOut": "h:KLOBBER s:6 land1:0-3=0:0,3,5,7 s:3 land1:4,5=0:9,11 ! >Run",
        "Run": "h:KLOBBER s:1 | land:0-8=1:0,1,2,3,5,6,7,9,10",
        "Withdraw": "h:KLOBBER s:3 land1:5,4=0:11,9 s:6 land1:3-0=0:7,5,3,0 ! >Hidden",
        "Turn": "h:KLOBBER s:4 land:0=3:0 flip land:0=3:0 ! >Run", "Defeated": "s:3 | land1:1=0:3",
    }, 0, True)),
    # what only lives there
    Group("Bird", 148, [], {"Fly": "s:2 | 0:0-5 0:4-1"}, own="BIRD", letters=("kkkkkklBkBBllll", {}), cls="AmbientFlyer"),
    Group("Spider", 152, ["BROWN"], {"Walk": "s:2 | 0:0-11"}, letters=("DDDDDDDDbbbbbbb", {}), cls="AmbientCritter", dy=GROUND),
    Group("Butterfly", 146, ["YELLOW"], {"Fly": "s:2 | 0:0-5 0:4-1"}, own="VIOLET", letters=("yyygggDvvvvvVVV", {}), cls="PathCritter"),
    # ---- Kreepy Krow (dkc2/objects_kreepy.asm): wings and body, then the head in front of them
    KREEPY,
    # ---- Haunted Hall (dkc2/objects_haunted.asm): body, arm, head; his cap is an object of its own because of the palette
    Group("Kackle", 310, [], {"Float": "s:5 | 0:0,0,0,0,0,0&1:0-3,2,1&2:0", "Laugh": "s:4 0:0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0&1:0-3,2,1,0-3,2,1,0-3,2,1&2:0-3,2,1,0-3,2,1,0-3,2,1 ! >Float"},
          own="BONE", letters=("ZZZzzDD.....ZZz", {5: 1.2, 4: 1.2}), cost=9, line=8, cls="Kackle"),
    Group("KackleCap", 310, [], {"Stay": "2:0"}, own="BLUE", letters=(".......LLllB...", {}), cost=6, cls="Kackle"),
    # the half in front of the cart and the one behind it; one picture of that is empty on the GBA
    Group("Gate", 370, ["BROWN", "RED"], {
        "FrontStay": "0:2", "FrontSwing": "s:5 0:3-5,4-0,1,2 !",
        "BackStay": "1:2", "BackSwing": "s:5 1:2,4,5,4,2-0,1,2 !",
    }, letters=("TbbbbbrDDDDDbDr", {}), cost=9, cls="HauntedHallGate"),
    Group("PlusBarrel", 301, ["BROWN"], {"Stand": "h:CANNON | 0:0"}, own="GREEN", letters=("DbbbbbTDDDDnN..", {}), cost=9, strong="nN", cls="PlusBarrel"),
    Group("MinusBarrel", 302, ["BROWN"], {"Stand": "h:CANNON | 0:0"}, own="BRIGHT", letters=("DbbbbbTDDDD..mR", {}), cost=9, strong="mR", cls="MinusBarrel"),
    Group("Sparkle", 377, [], {"Turn": "s:3 | 0:0-7"}, own="GHOST", letters=("QQQQQQUUUUUUUUU", {}), cls="KreepyKrowPiece"),
]
