"""What is placed differently from the GBA game, because the Game Boy Color shows 160 x 144 pixels of what the GBA shows
as 240 x 160, and because the Kongs jump as in the first Game Boy Color game: 71 pixels high and 88 long (GBA: 67 and
123), but from a rope or hook only 27 pixels high; 60 pixels sideways at 20 up, 75 on the same height, 82 at 15 down.
All numbers are GBA pixels. docs/objects.md has the rules behind it."""

HOOK = 41

# (room, class number, x, y on the GBA, what changes, why)
# what changes: None: left out; x, y; "range": (length, start in it) of a patrol; "speed": 1/256 pixels a frame
CHANGES = [
    (2, 96, 93, 1035, None, "one of eight Neeks on a deck: with all of them the game runs at 45 frames per second there"),
    (2, 96, 222, 1036, None, "the same; the six left run at 60"),
    # to the right from the way out of the bonus room: 97 pixels from hook to hook, 82 can be jumped
    (3, HOOK, 245, 12, {"x": 212, "y": 10}, "with an added hook 64 pixels from one to the next"),
    # up to the DK barrel
    (3, HOOK, 1748, 181, {"x": 1766, "y": 187}, "50 pixels up from the deck, and a jump of 71 comes down there"),
    (3, HOOK, 1806, 139, {"x": 1820, "y": 172}, "42 pixels higher than the one before, 25 can be jumped"),
    (3, HOOK, 1865, 104, {"x": 1874, "y": 157}, "35 pixels higher than the one before"),
    (3, HOOK, 2303, 35, {"y": 43}, "52 pixels up and 63 away from the deck: out of reach"),
    (3, HOOK, 2438, 35, {"y": 43}, "the same from the next deck"),
    (3, 35, 3634, 356, {"x": 3684}, "shoots to the right, and the first game's flight ends where the head touches the deck"),
    (3, HOOK, 3735, 188, {"y": 196}, "at the end of the jump from the deck"),
    (3, 35, 4341, 347, {"x": 4330}, "shoots at the hook above it"),
    (3, HOOK, 4342, 188, {"x": 4330, "y": 196}, "at the end of the jump from the deck"),
    (3, HOOK, 4419, 160, {"x": 4393, "y": 186}, "77 pixels from the one before and 28 higher"),
    # the last pit has five hooks, 68 pixels apart, instead of four
    (3, HOOK, 5657, 216, {"x": 5654, "y": 234}, "57 pixels up from the deck"),
    (3, HOOK, 5748, 241, {"x": 5730, "y": 236}, "91 pixels from the one before"),
    (3, HOOK, 5828, 207, {"x": 5798, "y": 222}, "80 pixels from the one before and 34 higher"),

    (3, 103, 3302, 307, {"range": (125, 80)}, "walked to where the Kongs land, 104 pixels below a deck"),
    # up to the ledge at 1878 and on to the deck at 1786: 49 and 69 pixels in one jump on the GBA
    (5, HOOK, 35, 1900, {"x": 104, "y": 1893}, "first of two up to the ledge"),
    (5, HOOK, 37, 1782, {"y": 1790}, "first of two up to the deck"),
    (5, HOOK, 350, 1640, {"y": 1634}, "29 pixels below the deck it leads to"),
    # up to the ledge at 106, where the shell for the bonus barrel is: 55 and 41 pixels on the GBA
    (5, HOOK, 10, 120, {"y": 137}, "third of five, which go to and fro 19 pixels apart"),
    (5, 90, 163, 1148, {"speed": 384}, "came over the screen's edge less than half a second before it hit"),

    # Gangplank Galley's first bonus room: the chests break on this Zinger
    (73, 89, 212, 50, {"y": 80}, "over the screen's edge, and hit on the GBA by throwing upwards, which these Kongs cannot"),

    # Gangplank Galley's second bonus room: to the left and back up to the Kremkoin, 60-80 pixels and up to 60 higher each
    (74, HOOK, 236, 275, {"x": 244}, "68 pixels from the edge and 48 up: only the last step of the deck reached it"),
    (74, HOOK, 170, 265, {"x": 184, "y": 263}, "at most 56 pixels to the side and 19 up now"),
    (74, HOOK, 101, 249, {"x": 124, "y": 247}, "the same"),
    (74, HOOK, 23, 229, {"x": 68}, "the same"),
    (74, HOOK, 23, 169, {"x": 30, "y": 209}, "the same"),
    (74, HOOK, 104, 125, {"x": 106, "y": 172}, "the same, with one before it"),
    (74, HOOK, 175, 96, {"x": 182, "y": 135}, "the same, with one before it"),
    (74, HOOK, 238, 71, {"x": 256, "y": 99}, "the same, with one before it"),
]

# (room, class number, flags, x, y, parameters, why)
ADDED = [
    (3, HOOK, 0, 276, 25, (0, -1, -1), "between two hooks that were 95 pixels apart"),
    (3, HOOK, 0, 5864, 206, (0, -1, -1), "between two hooks that were 103 pixels apart"),
    (5, HOOK, 0, 60, 1872, (0, -1, -1), "second of two up to the ledge at 1878"),
    (5, HOOK, 0, 75, 1770, (0, -1, -1), "second of two up to the deck at 1786"),
    (5, HOOK, 0, 46, 156, (0, -1, -1), "second of five up to the ledge at 106"),
    (5, HOOK, 0, 46, 118, (0, -1, -1), "fourth of five"),
    (5, HOOK, 0, 10, 99, (0, -1, -1), "last of five"),
    (74, HOOK, 0, 68, 191, (0, -1, -1), "on the way back up"),
    (74, HOOK, 0, 144, 154, (0, -1, -1), "on the way back up"),
    (74, HOOK, 0, 220, 117, (0, -1, -1), "on the way back up"),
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
        out.append((cls, flags, what.get("x", x), what.get("y", y), tuple(p)))
    if changes:
        raise SystemExit("room %d: nothing placed at %s" % (room, sorted(changes)))
    return out + [a[1:6] for a in ADDED if a[0] == room]
