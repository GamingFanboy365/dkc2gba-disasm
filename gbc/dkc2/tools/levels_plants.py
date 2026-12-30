"""Where the plants stand that the Kongs climb, in the rooms where it is not the GBA game's place. They are part of the
picture (levels_picture.py) and can be climbed there (objects_convert.py), so both read this."""

PLANT = 72                      # the class
PLANTS = {
    # Mudhole Marsh. On the GBA: 4985,241; 5330,260; 5445,260; 5567,260; 7249,240. The first two were 97 and 110 pixels from the
    # ground, where these Kongs jump 88; from plant to plant they get 110 pixels far, so there are four in place of three
    24: [(4960, 241), (5290, 260), (5392, 260), (5494, 260), (5596, 260), (7249, 240)],
}
