"""What is placed differently from the GBA game, because the Game Boy Color shows 160 x 144 pixels of what the GBA shows
as 240 x 160, and because the Kongs jump as in the first Game Boy Color game: 71 pixels high and 88 long (GBA: 67 and
123), from a hanging rope or hook as high and about 110 long, but from a rope they climb only 27 high.
All numbers are GBA pixels. docs/objects.md has the rules behind it."""

from levels_plants import PLANT, PLANTS

# (room, class number, x, y on the GBA, what changes, why)
# what changes: None: left out; x, y; "range": (length, start in it) of a patrol; "speed": 1/256 pixels a frame; "radius" of a circle;
# "lock": frames after a shot from an arrow barrel in which the player cannot steer; "coast": frames that he flies straight on after it
CHANGES = [
    (2, 96, 93, 1035, None, "one of eight Neeks on a deck: with all of them the game runs at 45 frames per second there"),
    (2, 96, 222, 1036, None, "the same; the six left run at 60"),
    (3, 35, 3634, 356, {"x": 3684}, "shoots to the right, and the first game's flight ends where the head touches the deck"),
    (3, 103, 3302, 307, {"range": (125, 80)}, "walked to where the Kongs land, 104 pixels below a deck"),
    (5, 90, 163, 1148, {"speed": 384}, "came over the screen's edge less than half a second before it hit"),
    # Gangplank Galley's first bonus room: the chests break on this Zinger
    (73, 89, 212, 50, {"y": 80}, "over the screen's edge, and hit on the GBA by throwing upwards, which these Kongs cannot"),
    (120, 90, 75, 56, {"y": 86}, "the same in Ghostly Grove's first bonus room"),
    # Barrel Bayou. In the first game a Kong who is not steered stops in the air, on the GBA he flies on
    (13, 38, 5727, 173, {"lock": 30}, "without the pad held he fell into the water beyond it"),
    (13, 38, 6697, 79, {"y": 134}, "shot backwards, and the first game's Kongs cannot turn round in the air to reach the next one as on the "
                                   "GBA: the flight from 6556 now goes over it"),
    (13, 38, 6748, 79, {"y": 100, "lock": 30}, "where that flight ends; the lock takes it over the barrel at 6895 to the ground"),
    (15, 117, 1710, 182, {"radius": 12}, "the only way over 128 pixels between two plants for these Kongs is to bounce on it; its circle was 32"),
    # Krockhead Klamber's last row of heads: 107 to 124 pixels from one to the next, and the first two steps are upwards
    (15, 120, 7242, 229, {"x": 7232, "y": 238}, "out of a running jump's reach"),
    (15, 120, 7344, 228, {"x": 7332, "y": 236}, "the same"),
    (15, 120, 7468, 259, {"x": 7436}, "the same"),
    # Bramble Blast
    (18, 38, 483, 1779, {"coast": 5}, "the flight went over the barrel at 649,1837 that catches the Kong on the GBA (its barrels catch from "
                                      "farther away, a guess)"),
    (15, 92, 3216, 196, None, "circled over the Flitter at 3217. A GBA Kong jumps the 144 pixels between the plants over both, these must "
                              "bounce on the Flitter and were hit"),
    # Mudhole Marsh: 97 to 136 pixels to the next thing to hold on to or to bounce on
    (24, 114, 7672, 232, {"x": 7640}, "116 pixels from the ground, and out of sight"),
    (24, 114, 7884, 235, {"x": 7816}, "one of two over 184 pixels, it was 136 from the ground"),
    (24, 114, 8062, 182, {"x": 8016, "y": 205}, "one of two over 152 pixels, it was 98 from the ground"),
    (24, 89, 6123, 185, {"x": 6076}, "a Zinger on the very edge of the bank, and 74 pixels of mud behind it: over both it was 122"),
    # Rickety Race, its end
    (170, 41, 18, 86, {"x": 54, "y": 100}, "a jump does not reach 120 pixels up, and the jump from it ended 36 pixels before the plate"),
    # Windy Well. Who floats rises with 0.44 pixels a frame at least and falls 29 into the wind again, as on the GBA. Two pairs of Zingers
    # 97 apart leave gaps of 25 for his feet: too low in the second one if he is above the sting in the first
    (34, 89, 269, 5041, {"y": 5025}, "no way between the two without being hit"),
    (34, 89, 250, 1268, {"y": 1252}, "one floats through below the three; the first game's box is 25 high there, the GBA's 16"),
    (34, 89, 332, 1270, {"y": 1254}, "the same"),
    (34, 89, 409, 1270, {"y": 1254}, "the same"),
    # Screech's Sprint
    (40, 152, 917, 1705, {"y": 1738}, "came only when the Kong jumped: its place is above the screen for who stands below it"),
    # Rambi Rumble, the room where the Kongs become Rambi
    (166, 67, 121, 59, {"y": 92}, "the barrel hung above what a jump from the ground reaches"),
]

# (room, class number, flags, x, y, parameters, why)
ADDED = [
    # Krockhead Klamber: 100 and 104 pixels of water with only a Kaboing in it to bounce on, and he may be gone. A Krockhead as at 3555
    (15, 118, 0x1000, 1392, 258, (-1, 1, 1), "wider than these Kongs jump"),
    (15, 118, 0x1000, 2690, 258, (-1, 1, 1), "the same"),
    (17, 41, 0x1000, 275, 2300, (0, -1, -1), "Slime Climb's nets there are 74 pixels apart, which took a jump from the very last pixel"),
    (24, 114, 0x10a0, 7890, 235, (-1, -1, 5), "the second one"),
    (24, 114, 0x10a0, 8068, 205, (-1, -1, 5), "the second one"),
    # Hornet Hole: 75 pixels from the honey on the ground, where nobody can run up, to the honey on the wall, with a Zinger under it
    (20, 41, 0x1000, 1246, 1722, (0, -1, -1), "the jump had to begin on the last 7 pixels"),
    # Mudhole Marsh: hooks as at its beginning, where the GBA's Kongs jump all the way
    (24, 41, 0x1000, 3156, 178, (0, -1, -1), "128 pixels"),
    (24, 41, 0x1000, 3316, 196, (0, -1, -1), "112 pixels"),
    (24, 41, 0x1000, 8972, 178, (0, -1, -1), "112 pixels"),
    (24, 41, 0x1000, 9122, 188, (0, -1, -1), "348 pixels without ground: on the GBA one bounces on the barrels that the Kannon at 9430 shoots, but "
                                             "nothing so far beyond the screen is awake here"),
    (24, 41, 0x1000, 9219, 188, (0, -1, -1), "the same"),
    (24, 41, 0x1000, 9316, 188, (0, -1, -1), "the same"),
    # Screech's Sprint: 130 pixels from one piece of deck to the next, over a post of thorns that is 30 higher
    (40, 41, 0x1000, 1572, 1336, (0, -1, -1), "farther than these Kongs jump"),
]

# bonus room: (seconds, why)
SECONDS = {
    71: (45, "35 on the GBA. The first game's Kongs climb sideways at 0.7 pixels a frame (GBA: 1): a sweep without a wrong move took 36"),
    121: (12, "10 on the GBA, whose Kongs run and jump at 2.56 pixels a frame, these at 2: seven went by without a wrong move"),
    140: (26, "20 on the GBA. Three chains to climb along sideways, slower as in room 71: a script without a wrong move had 1 to 2 left"),
    159: (20, "15 on the GBA. The Flitters take four throws of the partner; without a wrong move that took a script 13"),
    162: (50, "40 on the GBA. The barrel is as fast as there, but one sees half as far, and has to wait for five Zingers; a script took 36"),
}

# The heads a Krockhead barrel calls stay longer by this: a Kong runs and jumps at 2 pixels a frame here, on the GBA at 2.56, and the
# last row of Krockhead Klamber leaves him 40 frames for each 100 pixels
KROCKHEADS_STAY = 2.56 / 2


def changed(room, actors):
    """The placements (class, flags, x, y, parameters) of a room with the changes"""
    changes = {(c, x, y): what for r, c, x, y, what, _ in CHANGES if r == room}
    out = []
    for cls, flags, x, y, p in actors:
        what = changes.pop((cls, x, y), {})
        if what is None:
            continue
        p = list(p)
        if "range" in what:
            p[2:4] = what["range"]
        if "speed" in what:
            p[4] = what["speed"]
        if "radius" in what:
            assert cls in (92, 117)
            p[2] = what["radius"]
        if "coast" in what:
            assert cls == 38
            p[2] = what["coast"]
        if "lock" in what:
            assert cls == 38
            p[3] = what["lock"]
        out.append((cls, flags, what.get("x", x), what.get("y", y), tuple(p)))
    if room in PLANTS:
        out = [a for a in out if a[0] != PLANT] + [(PLANT, 0x1000, x, y, (-1, -1)) for x, y in PLANTS[room]]
    if changes:
        raise SystemExit("room %d: nothing placed at %s" % (room, sorted(changes)))
    return out + [a[1:6] for a in ADDED if a[0] == room]
