"""Sprites of World 6, K. Rool's Keep: what sprites_table.py takes in besides its own (the language is explained there)."""
from sprites_table import GROUND, Group

COLOURS = {"5": (18, 11, 16), "6": (25, 16, 21), "7": (31, 27, 30)}     # the stronghold's stones, as kerozene_convert.py has them
PALETTES = {"STONE": ("567", (18, 11, 16), 0x29)}
HITBOXES = {
    # Kleever on his head, as he turns over in the air: 1, 3, ... 13 of "Over"
    "KLEEVEROVER_1": (4, 28, 12, 12), "KLEEVEROVER_3": (4, 28, 4, 12), "KLEEVEROVER_5": (4, 28, 0, 12), "KLEEVEROVER_7": (8, 28, -5, 12),
    "KLEEVEROVER_9": (20, 26, -4, 10), "KLEEVEROVER_11": (24, 18, -8, 6), "KLEEVEROVER_13": (28, 12, -12, 0),
    # Kerozene's head, and his fire: at a smaller size than on the GBA, as it is drawn
    "KEROZENE": 133, "KEROZENEFLAME": (14, 10, 0, -7),
}
ART = {}

GROUPS = [
    # the torches on the walls: in the first game's yellow, which is there in every level
    Group("Torch", 138, ["YELLOW"], {"Burn": "s:4 | 0:0-5"}, letters=("DDggDDgDgggyDgg", {}), cost=9, cls="DecorFlame"),
    Group("Moth", 145, ["BROWN"], {"Fly": "s:1 | 0:0-11"}, letters=("DDDDDDDbbbbbbbb", {}), cost=9, cls="AmbientFlyer",
          note="flies far away and does nothing"),
    # Kerozene himself is part of the room's picture (kerozene_convert.py). His fire is smaller than on the GBA, where 24
    # columns of it burn at once: here two flames, his breath and the Kongs are what 40 sprites can show
    Group("KerozeneFlame", 367, ["YELLOW"], {"Burn": "h:KEROZENEFLAME s:2 0:0-22/2 !"}, own="ORANGE",
          letters=("eDDODOODOeOeeey", {}), scale=0.7, cost=12, cls="KerozeneFlame", dy=GROUND),
    Group("KerozeneBreath", 368, ["YELLOW"], {"Side": "s:2 | 0:14-0/2 0:2-14/2 !", "Middle": "s:2 | 1:14-0/2 1:2-14/2 !"}, own="ORANGE",
          letters=("eeOOOeODeyyeeyy", {}), scale=0.75, cost=12, cls="KerozeneHead", note="out of his mouth"),
    Group("KerozeneMerlon", 136, [], {"Fly": "| 0:0"}, own="STONE", letters=("766766667776567", {}), cost=12, cls="StrongholdStatue"),
    Group("KleeverOver", 346, [], {"Over": "| 0:1v 0:3v 0:5v 0:7v 0:9v 0:11v 0:13v"}, own="VIOLET",
          letters=("DDvvvVVVVVVDVVD", {}), cost=12, line=8, cls="KerozeneKleever", note="**Kleever** upside down"),
]
