"""Sprites of World 5, Gloomy Gulch: what sprites_table.py takes in besides its own (the language is explained there)."""
from sprites_table import GROUND, Group, turn

COLOURS = {}

# name: (colours, first colour as shown, palette number in bank $80)
PALETTES = {
    "KABOOM": ("mRW", (13, 0, 0), 0x35),                         # Kaboom, and the white letters on his barrel
    "BIRD": ("Bkl", (1, 1, 12), 0x36),                           # the small birds of the woods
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
]
