"""Which levels the maps let the player into, by level number (docs/worlds.md). A level that is not in this list is shown on
its map but shut, and the map ends there; a world whose first level is not here is shut on the overview.

`make dkc2 SHELL_OPEN=all` opens every level, for tests."""

OPEN = {
    0x21, 0x01, 0x04, 0x13, 0x03, 0x23,                 # World 1, Gangplank Galleon
    0x0C, 0x10, 0x05, 0x0E, 0x15, 0x24,                 # World 2, Crocodile Cauldron
    0x06, 0x07, 0x08, 0x09, 0x0A, 0x0D, 0x25,           # World 3, Krem Quay
    0x02, 0x0F, 0x11, 0x12, 0x14, 0x16, 0x26,           # World 4, Krazy Kremland
    0x17, 0x18, 0x19, 0x1A, 0x1B, 0x27,                 # World 5, Gloomy Gulch
    0x1C, 0x1D, 0x1E, 0x1F, 0x20, 0x22, 0x28,           # World 6, K. Rool's Keep
    0x2A, 0x29,                                         # World 7, The Flying Krock
    0x2B, 0x2C, 0x2D, 0x2E, 0x2F, 0x0B,                 # The Lost World
}
EVERY = set(range(1, 0x30))
