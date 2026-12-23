# Room table

| | |
|---|---|
| **Kind** | table |
| **Location** | `0x08546328` |
| **Read by** | `gRoomTable` |
| **Extractor** | `tools/levels.py` |

The **room table** lists every place of *[Donkey Kong Country 2](Donkey_Kong_Country_2_%28Game_Boy_Advance%29.md)*: levels, bonus rooms, maps, shops and menus. It has 231 records of 100 bytes, 232 in Europe and Japan.

| Offset | Content |
|---|---|
| 0x00 | number |
| 0x04 | name given by the developers |
| 0x08 | palette |
| 0x0A, 0x0C, 0x0E | object list, actor placements, map data |
| 0x10 | how the map is streamed |
| 0x14 | four layers of 20 bytes: metatiles, tiles, map, flags, priority, scroll speed, offset |

What belongs to a level but not to its room, such as its [Hero Coin](Hero_Coin.md), is in the level table at `0x0854D708`: 47 records of 0x14 bytes.

---
[Index](../README.md) · Categories: Technical
