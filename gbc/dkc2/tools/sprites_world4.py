"""Sprites of World 4, Krazy Kremland: what sprites_table.py takes in besides its own (the language is explained there)."""
from sprites_table import GROUND, Group

COLOURS = {
    "z": (19, 15, 8), "Z": (31, 30, 19),                         # bone
}

# name: (colours, first colour as shown, palette number in bank $80)
PALETTES = {
    "BONE": ("DzZ", (6, 4, 2), 0x24),                            # the skull carts
}

LETTERS = {
    24: ("Dgyyyyyyyyyyyyy", {}),                                 # numbers
}

HITBOXES = {
    "CAT": 115, "SKULLCART": 123, "KLANKCART": 124,
    "KINGZING": 119, "KINGZING_STING": 175, "KINGZING_SHOT": 111,
    "CARTGATE": 126,
    "CART_RIDER": (13, 25, 0, -25),                              # the Kong's 16 x 34, from 16 above the rail on, and the cart's
}


def cart(rider, at=""):
    """In a skull cart: the nine ways the rail can lie, in 256ths of a turn; what the skull covers is cut out of the rider"""
    return "h:SKULLCART | " + " ".join("%sr%d%s" % (rider, a, at) + ("&cut:b2/0:0r%d" % a if at else "") for a in CART_TURNS)


CART_TURNS = (-43, -32, -24, -13, 0, 13, 24, 32, 43)

GROUPS = [
    Group("CatO9Tails", 305, ["BROWN"], {
        "Sit": "h:CAT | 1:13", "Look": "h:CAT s:8 1:14-19,18-16,17-19,18-16,17-19,18,17,20-24,20-24,15,14 ! >Sit",
        "SpinUp": "h:CAT s:2 1:12-0/2 !", "SpinUpSlowly": "h:CAT s:4 1:12-0/2 !", "Spin": "h:CAT | 2:0-7",
        "Slow": "h:CAT s:4 1:0-12/2 ! >Sit", "Turn": "h:CAT 1:13 flip ! >Sit", "Defeated": "s:4 0:0-3",
    }, own="BLUE", letters=("111111111bbTTTW", {}), scales={"1": ("BlL", 0.30, 0.72)}, cost=9, cls="CatO9Tails", dy=GROUND),
    # dkc2/objects_cart.asm shows these picture by picture: how the rail lies, from the steepest rise to the steepest fall
    Group("SkullCart", 2, [], {"Ride": cart("0:0"), "Stand": "h:SKULLCART | 0:0"}, own="BONE", second="GREEN", letters=("DDDzzzZZZZznNNN", {}), line=7,
          cls="SkullCart", note="and `GREEN`"),
    # who sits in it; on the GBA the skull hides the legs
    Group("CartDiddy", 0, ["RED"], {"Ride": cart("34:0", "@2,-21")}, cls="SkullCart"),
    Group("CartDixie", 1, ["BROWN", "PINK", "YELLOW"], {"Ride": cart("33:0", "@2,-21")}, cls="SkullCart"),
    Group("CartKlank", 322, [], {"Ride": cart("3:0", "@0,0"), "Throw": "s:3 " + " ".join(p + "@0,0&cut:b2/0:0r0" for p in "1:0 1:1 1:2 1:3 1:4 2:0 2:1 2:2 2:3 2:4 2:5 2:6 2:7".split()), "Flies": "s:4 | 0:0-3"},
          own="GREY", second="GREEN", letters=("DGsswWWDnnNnDDW", {}), cost=14, cls="SkullCartB", note="and `GREEN`"),
    # what stands on the rails
    Group("PlusCrate", 301, ["BROWN"], {"Stand": "h:CRATE | 0:0"}, own="GREEN", letters=("DDbbbbTDDDTNNNN", {n: 3.0 for n in range(3, 8)}), cost=1, cls="CartObstacle", dy=GROUND),
    Group("CrossBarrel", 303, ["BROWN", "RED"], {"Stand": "h:CRATE | 0:0"}, letters=("DDbbbbTDDDTTTTT", {}), cost=3, cls="TickBarrel", dy=GROUND),
    Group("TickBarrel", 304, ["BROWN"], {"Stand": "h:CRATE | 0:0"}, own="GREEN", letters=("DDbbbbTDDDTNNNN", {n: 3.0 for n in range(3, 8)}), cost=1, cls="TickBarrel", dy=GROUND),
    Group("CartGate", 371, ["YELLOW"], {"Stand": "h:CARTGATE | 0:0"}, letters=("gggggDDDDDDDDDD", {}), cost=6, cls="TargetTerrorGate"),
    Group("TargetLight", 372, ["RED"], {"On": "0:0"}, letters=("TTTTTTrrrrrrrrr", {}), cls="TargetLight"),
    Group("StartLight", 188, ["RED"], {"Off": "0:0", "One": "0:1", "Two": "0:2", "Go": "0:3"}, own="GREY", second="GREEN",
          letters=("GGGGswrTTssWnNN", {}), cost=12, scale=0.84, cls="StartLight", note="and `GREEN`"),
    # a flag and the place, 1 to 9
    Group("RacePlace", 153, ["YELLOW", "BROWN"], {"Place": " ".join("0:0&b24/0:%d@30,6" % n for n in range(1, 10))}, own="GREY",
          letters=("GbbbGGswwwwwwww", {}), cost=8, scale=0.85, cls="StartLight", note="and 24, the numbers"),
    # in the honeycombs: a hornet's face that looks out of a cell, and a larva
    Group("HoneyFace", 134, ["YELLOW"], {
        "Hidden": "0:0", "Peek": "s:5 0:4,5,6,5,4,0 ! >Hidden", "Out": "0:3", "Emerge": "s:5 0:0-3 ! >Out", "Retreat": "s:5 0:3-0 ! >Hidden",
    }, letters=("DgyDyggDDgyyggy", {}), cost=9, cls="DecorHoneyGrub"),
    Group("HoneyLarva", 135, ["BROWN"], {"Wriggle": "s:5 | 0:0-3"}, letters=("TTbTTTbbbbTTTTT", {}), cost=9, cls="DecorHoneyDrip"),
    # Donkey Kong Land 2 has three pictures of him flying and one of him hit
    Group("KingZing", 345, [], {
        "Fly": "h:KINGZING s:2 | 0:0-7&1:0-7@0,0", "Turn": "h:KINGZING s:3 4:0,1&5:0,1@0,0 flip 4:0&5:0@0,0 ! >Fly",
        "Hit": "s:5 2:0-3&3:0-3@0,0", "Recover": "s:4 2:2,1,0&3:2,1,0@0,0",
    }, own="ZINGER", letters=("KjjyjKyKyjyyyyy", {10: 0.8}), cost=12, line=8, cls="KingZing", note="with `baserom_dkl2.gb` Donkey Kong Land 2's four pictures",
          land2=((0x08, 0x4D60), "yjK", {
              "Fly": "h:KINGZING s:2 | land:0-2,1", "Turn": "h:KINGZING s:5 land:0 flip land:0 ! >Fly",
              "Hit": "s:3 land:0 | land:3", "Recover": "s:7 land:3 | land:0",
          }, -8)),
    Group("KingZingShot", 326, [], {"Fly": "h:KINGZING_SHOT | 4:0-7"}, own="GREY", letters=("GGsswwGswsswwsw", {}), outline=True,
          cls="KingZingStinger"),
]