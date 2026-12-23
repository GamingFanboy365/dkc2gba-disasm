# Animation banks

| | |
|---|---|
| **Kind** | format |
| **Location** | type 1 of the [Resource archive](Resource_archive.md) |
| **Read by** | `AnimBank_Load` |
| **Extractor** | `tools/extract_sprites.py` |

**Animation banks** hold the sprites of *[Donkey Kong Country 2](Donkey_Kong_Country_2_%28Game_Boy_Advance%29.md)*: 391 banks in the USA version, 28 of which only reserve video memory.

## Layout

* +0: u16 default palette
* +2: u8 number of animations
* +8: u32 offset per animation

An animation is a frame count followed at +4 by one record per frame, graphics offset and piece list offset, and an end record. A piece is s8 dx, s8 dy, u8 tiles and u8 shape and size, and its position is relative to the piece before.

The time each frame stays on screen is not in the bank. It is set by the code of the actor.

About a fifth of the frames can also be found in *Donkey Kong Country 3* for the GBA.

---
[Index](../README.md) · Categories: Technical
