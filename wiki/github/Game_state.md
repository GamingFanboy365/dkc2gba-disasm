# Game state

| | |
|---|---|
| **Kind** | structure |
| **Location** | `0x030005D0` |
| **Read by** | `gGameState` |
| **Extractor** | none |

The **game state** is the structure in memory that is saved in *[Donkey Kong Country 2](Donkey_Kong_Country_2_%28Game_Boy_Advance%29.md)*.

| Offset | Content |
|---|---|
| 0x00 | mode; 2 is [Diddy's Dash](Diddy%27s_Dash.md) |
| 0x0C | player's name |
| 0x14 | lives |
| 0x68 | world |
| 0x80 | lead Kong: 1 [Dixie Kong](Dixie_Kong.md), 2 [Diddy Kong](Diddy_Kong.md) |
| 0x95 | [Hero Coin](Hero_Coin.md)s |
| 0x9F | [Golden Feather](Golden_Feather.md)s |
| 0xA4 | [Photograph](Photograph.md)s |
| 0x12C, 0x160 | best laps |
| 0x1C8, 0x1FC | best times of [Funky's Flights](Funky%27s_Flights.md) |
| 0x260 | best times of [Diddy's Dash](Diddy%27s_Dash.md) |

---
[Index](../README.md) · Categories: Technical
