#!/usr/bin/env python3
"""The light of rooms in which the Kongs' colours would be lost in the picture.

    room_light.py levels_palettes.inc room_palettes.inc

Rattle Battle has a glaring yellow-green sky and sea, and Rattly is yellow and green: on the GBA his outline and shading
keep him apart from them, here he has three colours. So sky and sea are a deep green there and in its bonus rooms, and the ship is a little paler.
This works on the palettes that levels_convert.py has written, so a change here needs no new conversion of the rooms."""
import colorsys
import re
import sys

# room: brightness of its glaring colours, how far they go towards pure green (0-1), brightness and strength of the others
SHIP = 0.43, 0.55, 0.87, 0.72
LIGHT = {16: SHIP, 101: SHIP, 102: SHIP, 104: SHIP, 168: SHIP}      # 168, the deck of Glimmer's Galleon, has the palettes of 101
GLARING = 0.85, 21, 0.12 # stronger, brighter and less red than this
GREEN = 0.41            # as a hue, a little cooler than his


def lit(colour, glare, turn, brightness, strength):
    h, s, v = colorsys.rgb_to_hsv(*(c / 31 for c in colour))
    if s > GLARING[0] and max(colour) >= GLARING[1] and h > GLARING[2]:
        h, v = h + (GREEN - h) * turn, v * glare
    else:
        s, v = s * strength, v * brightness
    return [round(c * 31) for c in colorsys.hsv_to_rgb(h, s, v)]


def main(source, dest):
    light, found, labels = None, set(), False
    out = []
    for line in open(source):
        label = re.match(r"DKC2_PalettesRoom(\d+)::", line)
        if label:                                   # several rooms can have the same palettes
            if not labels:
                light = None
            if int(label[1]) in LIGHT:
                light = LIGHT[int(label[1])]
                found.add(int(label[1]))
        elif light and line.startswith("\trgb "):
            n = [int(c) for c in line[5:].split(",")]
            line = "\trgb " + ", ".join(str(c) for i in range(0, len(n), 3) for c in lit(n[i:i + 3], *light)) + "\n"
        labels = bool(label)
        out.append(line)
    if found != set(LIGHT):
        raise SystemExit("no palettes of room %s" % sorted(set(LIGHT) - found))
    open(dest, "w").write("".join(out))


if __name__ == "__main__":
    main(*sys.argv[1:])
