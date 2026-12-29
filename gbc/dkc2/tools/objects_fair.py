"""What is placed differently from the GBA game, because the Game Boy Color shows 160 x 144 pixels of what the GBA shows
as 240 x 160, and because the Kongs jump as in the first Game Boy Color game (71 pixels high, 88 long; GBA 67 and 123).
All numbers are GBA pixels. docs/objects.md has the rules behind it."""

HOOK = 41

# (room, class number, x, y on the GBA, what changes, why)
# what changes: x, y; "range": (length, start in it) of a patrol; "speed": 1/256 pixels a frame
CHANGES = [
    (3, HOOK, 245, 12, {"x": 270, "y": 26}, "95 pixels from the last hook, 81 can be jumped"),
    (3, HOOK, 148, -2, {"x": 132, "y": 0}, "with the added hook at 201"),
    (3, HOOK, 1748, 181, {"y": 187}, "50 pixels above the ledge's jump"),
    (3, HOOK, 2303, 35, {"y": 43}, "52 pixels up and 63 away from the ledge: out of reach"),
    (3, HOOK, 2438, 35, {"y": 43}, "the same from the next ledge"),
    (3, HOOK, 3735, 188, {"y": 196}, "at the end of the jump from the deck"),
    (3, 35, 3634, 356, {"x": 3684}, "under the deck; the first game's cannons end their flight at a ceiling"),
    (3, HOOK, 4342, 188, {"x": 4330, "y": 196}, "at the end of the jump from the deck"),
    (3, 35, 4341, 347, {"x": 4330}, "shoots at the hook above it"),
    (3, HOOK, 4419, 160, {"x": 4404, "y": 176}, "28 up and 77 away from the hook before"),
    (3, HOOK, 5657, 216, {"x": 5660, "y": 228}, "57 pixels up from the deck"),
    (3, HOOK, 5748, 241, {"x": 5730, "y": 236}, "the last pit has five hooks here, 70 pixels apart, instead of four"),
    (3, HOOK, 5828, 207, {"x": 5798, "y": 222}, "the same"),
    (3, 103, 3302, 307, {"range": (125, 80)}, "walked to where the Kongs land, 104 pixels below a deck"),
    (5, 90, 163, 1148, {"speed": 384}, "came over the screen's edge half a second before it hit"),
]

# (room, class number, flags, x, y, parameters, why)
ADDED = [
    (3, HOOK, 0, 201, 12, (0, -1, -1), "between two hooks that were 97 apart"),
    (3, HOOK, 0, 5864, 206, (0, -1, -1), "between two hooks that were 103 apart"),
]


def changed(room, actors):
    """The placements (class, flags, x, y, parameters) of a room with the changes"""
    changes = {(c, x, y): what for r, c, x, y, what, _ in CHANGES if r == room}
    out = []
    for cls, flags, x, y, p in actors:
        what = changes.pop((cls, x, y), {})
        p = list(p)
        if "range" in what:
            p[2:4] = what["range"]
        if "speed" in what:
            p[4] = what["speed"]
        out.append((cls, flags, what.get("x", x), what.get("y", y), tuple(p)))
    if changes:
        raise SystemExit("room %d: nothing placed at %s" % (room, sorted(changes)))
    return out + [a[1:6] for a in ADDED if a[0] == room]
