"""World 7 and the Lost World: their part of sprites_table.py, which explains what stands here."""
from sprites_table import GROUND, Group

COLOURS = {
    "u": (18, 1, 1), "f": (31, 4, 3),                            # K. Rool's coat
    "X": (10, 17, 0), "A": (19, 30, 3),                          # his skin
    "d": (26, 31, 2),                                            # his white teeth, nails and buttons: only looked for
    "S": (3, 3, 5), "J": (14, 15, 19), "i": (29, 30, 31),        # steel of his gun, cannonballs, chains
    "1": (0, 9, 17), "2": (4, 21, 31),                           # the gas that freezes
}
PALETTES = {
    "KROOL": ("DXA", (1, 3, 0), 0x2A),
    "COAT": ("Duf", (4, 0, 0), 0x20),
    "GUN": ("SJi", (3, 3, 5), 0x21),
    "GAS": ("12i", (0, 9, 17), 0x3F),                            # blue; objects_krool.asm has the red and the violet one
}
LETTERS = {
    354: ("SSSSJiiJiJSDDuu", {}),                                # K. Rool's gun
    248: ("SSJJJJiiJiSSJJJ", {}),                                # the rope around Donkey Kong
}
HITBOXES = {
    "KROOL": 171, "KROOL_SPIKES": 173, "KROOL_GAS": 176, "KROOL_FISH": 174,
}

# The palettes of K. Rool's rooms are always in the same slots (objects_krool.asm, KRool_LoadPalettes)
SLOTS = {"KROOL": 7, "COAT": 6, "GUN": 5}


def both(*frames):
    """K. Rool with his gun: the pictures of bank 353 with the same ones of bank 354 in front"""
    return " ".join("%s&b354/%s@0,0" % (f, f) for f in frames)


GROUPS = [
    # dkc2/objects_krool.asm. The body has the green, gold and red palettes, his gun the grey one. Shaded as in Donkey Kong Land 2:
    # hat, belt and the folds of his coat are the dark, the rest are lights on it
    Group("KRool", 353, ["YELLOW"], {
        "Wait": "s:4 | " + both("0:0-2,2-0"),
        "Shoot": "s:1 " + both("4:0-4") + " s:7 4:4&b354/4:4@0,0 s:5 4:3&b354/4:3@0,0 s:3 4:2,1&b354/4:2,1@0,0 ! >Wait",
        "Suck": "s:3 | " + both("8:0-2,1"),
        "Lift": "s:2 " + both("2:0-3") + " s:30 | 2:3&b354/2:3@0,0",             # the gun over his shoulder
        "Lower": "s:6 " + both("2:3-0") + " ! >Wait", "Slam": "s:3 " + both("2:4,0-3") + " s:20 2:3&b354/2:3@0,0 s:3 " + both("2:3-0") + " ! >Wait", "Poke": "s:3 " + both("2:4,0") + " s:15 2:4&b354/2:4@0,0 s:3 " + both("2:0") + " ! >Wait",
        "Aim": "| " + both("2:4"),
        "Turn": "s:4 9:0&b354/9:0@0,0 9:1 flip " + both("1:3-0") + " ! >Wait",
        "Run": "s:5 " + both("1:0-3") + " s:30 " + both("1:3") + " s:40 " + both("6:0") + " | " + both("1:3"),
        "Hit": "s:3 " + both("4:0-4,3-0") + " !", "Shock": "s:1 | " + both("5:0", "4:0", "5:0", "4:0") + " " + both("7:0,2"),
        "Dark": "| 10:0", "Angry": "| " + both("5:0"),
        "Fall": "s:4 " + both("3:0-8") + " s:30 | " + both("3:8"),
        "GetUp": "s:4 " + both("3:7,6-8,8,8-5,6-8,4-0") + " ! >Angry",
        "Tremble": "s:7 | " + both("7:0-2,2-0"),
        "Fly": "s:15 9:1 9:1r64@-28,28 9:1v@0,-54 9:1r-64@28,28 | 9:1r-64@28,28",
    }, letters=("DDufDDXAADgyddd", {}), slots=SLOTS, cost=14, line=8, cls="KRool", dy=GROUND),
    Group("KRoolFar", 353, ["YELLOW"], {"Fall": "| 5:0v"}, letters=("DDufDDXAADgyddd", {}), slots=SLOTS, scale=0.34, cls="KRool",
          note="far away"),
    Group("KRoolBall", 227, [], {"Roll": "s:2 | 0:0-7", "Spiked": "s:3 | 1:3-6", "Retract": "s:3 1:6-0 !"},
          letters=("SSSSSSJJJJiiiii", {}), slots={"GUN": 5}, cls="KRoolShot314"),
    Group("KRoolFlame", 358, ["YELLOW", "RED"], {"Burn": "s:3 | 0:0-7/2"}, letters=("rrrrTTTyyyyyyyy", {}), cost=12, cls="KRool",
          note="out of his gun, that he runs with"),
    Group("KRoolAir", 357, [], {"Blow": "s:3 | 0:0-15/4"}, letters=("iiSJSSSJJJiiiiS", {}), slots={"GUN": 5}, cls="KRool",
          note="that he draws in"),
    Group("KRoolBarrel", 31, ["BROWN"], {"Roll": "s:2 | 2:0-7/2"}, letters=("DDbbbbbbTSSSJii", {}), slots={"GUN": 5}, cls="KRoolShot321"),
    Group("KRoolGas", 360, [], {"Drift": "s:3 | 0:0-3,2,1"}, own="GAS", letters=("111112222222iii", {}), cost=10, cls="KRoolGas326",
          note="blue, red and violet"),
    Group("KoreBeam", 140, ["PINK"], {"Rise": "s:4 | 0:0-7", "RiseLater": "s:4 | 0:4-7,0-3"}, own="GAS", letters=("11111ihpi222211", {}),
          cls="DecorKroctreeSpray", note="half of it, seen in every other frame"),
    Group("KRoolFish", 356, ["RED", "YELLOW"], {"Fly": "s:2 | 0:0-7/2,5-2/2"}, letters=("DrTTTTTTDDJJJii", {}), slots={"GUN": 5}, cls="KRoolDrop330"),
    Group("Shock", 369, ["YELLOW"], {"Burn": "s:2 0:0-15/2 !"}, letters=("ggggggyyyyyyyyy", {}), cost=10, note="where a cannonball burst in his gun"),
    Group("DonkeyKong", 247, ["BROWN", "RED"], {
        "Hang": "s:9 | 2:0-4/2&b248/2:0-4/2@0,0", "Swing": "s:9 1:8,10,0&b248/1:8,10,0@0,0 ! >Hang",
        "Cheer": "s:3 0:0-6/3&b248/0:0-6/3@0,0 s:7 0:8,10&b248/0:8,10@0,0 s:3 0:12,11,12,11,12,11,12,11&b248/0:12,11,12,11,12,11,12,11@0,0"
                 " s:7 0:10,8&b248/0:10,8@0,0 ! >Hang",
        "Drop": "s:5 4:0-4/2 | 4:4", "Stand": "s:7 | 4:5-7,6", "WindUp": "s:3 3:0-5 !", "Punch": "s:3 3:6,7 s:40 3:8 !",
        "Wave": "s:7 5:0-18/3 | 5:15,12,15,18",
    }, letters=("DDbbbTTRrrTTTTT", {}), slots={"GUN": 5}, cost=12, line=7, cls="CapturedDonkeyKong"),
    Group("DkRope", 248, [], {"Long": "| 3:0"}, letters=("SSJJJJiiJiSSJJJ", {}), slots={"GUN": 5}, cls="CapturedDonkeyKong"),
    # dkc2/objects_world7.asm. 48 pixels wide: a hardware sprite less in every line than with 49
    Group("RollingTire", 373, [], {"Turn0": "| 0:0", "Turn1": "| 0:1", "Turn2": "| 0:2"}, own="GUN",
          letters=("SSSSSSJJJJJJiii", {}), scale=0.96, cost=8, cls="RollingTire", dy=GROUND),
    Group("Screech", 327, ["YELLOW"], {"Fly": "h:SQUAWKS s:2 | 0:0-11", "Turn": "h:SQUAWKS s:3 1:0,1 flip 1:1,0 ! >Fly"}, own="COAT",
          letters=("Duufffyggyyggyy", {}), cls="Screech", dy=-3),
    Group("RaceLights", 188, ["RED"], {"Dark": "| 0:0", "One": "| 0:1", "Two": "| 0:2", "Go": "| 0:3"}, own="KROOL",
          letters=("DDDDXXrTTDDXXAA", {}), cls="Screech", note="traffic lights"),
    Group("RaceFlag", 153, ["YELLOW", "BROWN"], {"First": "| 0:0&b24/0:1@14,0", "Second": "| 0:0&b24/0:2@14,0"}, own="GUN",
          letters=("bbbbSSJJJJiiiii", {}), cls="Screech", note="which place"),
]
