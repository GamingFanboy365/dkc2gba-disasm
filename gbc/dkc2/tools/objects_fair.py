"""What is placed differently from the GBA game, because the Game Boy Color shows 160 x 144 pixels of what the GBA shows
as 240 x 160, and because the Kongs jump as in the first Game Boy Color game: 71 pixels high and 88 long (GBA: 67 and
123), from a hanging rope or hook as high and about 110 long, but from a rope they climb only 27 high.
All numbers are GBA pixels. docs/objects.md has the rules behind it."""

# (room, class number, x, y on the GBA, what changes, why)
# what changes: None: left out; x, y; "range": (length, start in it) of a patrol; "speed": 1/256 pixels a frame;
# "lock": frames after a shot from an arrow barrel in which the player cannot steer
CHANGES = [
    (2, 96, 93, 1035, None, "one of eight Neeks on a deck: with all of them the game runs at 45 frames per second there"),
    (2, 96, 222, 1036, None, "the same; the six left run at 60"),
    (3, 35, 3634, 356, {"x": 3684}, "shoots to the right, and the first game's flight ends where the head touches the deck"),
    (3, 103, 3302, 307, {"range": (125, 80)}, "walked to where the Kongs land, 104 pixels below a deck"),
    (5, 90, 163, 1148, {"speed": 384}, "came over the screen's edge less than half a second before it hit"),
    # Gangplank Galley's first bonus room: the chests break on this Zinger
    (73, 89, 212, 50, {"y": 80}, "over the screen's edge, and hit on the GBA by throwing upwards, which these Kongs cannot"),
    # Barrel Bayou. In the first game a Kong who is not steered stops in the air, on the GBA he flies on
    (13, 38, 5727, 173, {"lock": 30}, "without the pad held he fell into the water beyond it"),
    (13, 38, 6697, 79, {"y": 134}, "shot backwards, and the first game's Kongs cannot turn round in the air to reach the next one as on the "
                                   "GBA: the flight from 6556 now goes over it"),
    (13, 38, 6748, 79, {"y": 100, "lock": 30}, "where that flight ends; the lock takes it over the barrel at 6895 to the ground"),
]

# (room, class number, flags, x, y, parameters, why)
ADDED = [
]

# bonus room: (seconds, why)
SECONDS = {
    71: (45, "35 on the GBA. The first game's Kongs climb sideways at 0.7 pixels a frame (GBA: 1): a sweep without a wrong move took 36"),
}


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
        if "lock" in what:
            assert cls == 38
            p[3] = what["lock"]
        out.append((cls, flags, what.get("x", x), what.get("y", y), tuple(p)))
    if changes:
        raise SystemExit("room %d: nothing placed at %s" % (room, sorted(changes)))
    return out + [a[1:6] for a in ADDED if a[0] == room]
