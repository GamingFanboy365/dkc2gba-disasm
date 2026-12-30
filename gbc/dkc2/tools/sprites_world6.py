"""Sprites of World 6, K. Rool's Keep: what sprites_table.py takes in besides its own (the language is explained there)."""
from sprites_table import Group

COLOURS = {}
PALETTES = {}
HITBOXES = {}
ART = {}

GROUPS = [
    # the torches on the walls: in the first game's yellow, which is there in every level
    Group("Torch", 138, ["YELLOW"], {"Burn": "s:4 | 0:0-5"}, letters=("DDggDDgDgggyDgg", {}), cost=9, cls="DecorFlame"),
    Group("Moth", 145, ["BROWN"], {"Fly": "s:1 | 0:0-11"}, letters=("DDDDDDDbbbbbbbb", {}), cost=9, cls="AmbientFlyer",
          note="flies far away and does nothing"),
]
