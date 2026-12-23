# Cheats

**Cheats** are entered as words on the Cheats page of the options menu in *[Donkey Kong Country 2](Donkey_Kong_Country_2_%28Game_Boy_Advance%29.md)*.

| Word | Effect | Told by Cranky after |
|---|---|---|
| KREDITS | shows the staff credits | all first times beaten |
| HELPME | 10 more lives (15 at the start) | all first times beaten |
| FREEDOM | opens all levels | all first times beaten |
| ONETIME | opens the [Music Player](Music_Player.md) | all first times beaten |
| RICHMAN | start with 10 [Banana Coin](Banana_Coin.md)s | all first times beaten |
| WEAKLING | 50 more lives (55 at the start) | all of Cranky's records beaten |
| WELLRICH | start with 50 [Banana Coin](Banana_Coin.md)s | all of Cranky's records beaten |
| WELLARD | no [DK Barrel](DK_Barrel.md)s | all of Cranky's records beaten |
| ROCKARD | no DK Barrels and no [Star Barrel](Star_Barrel.md)s | all of Cranky's records beaten |

Cranky reveals the words in [Diddy's Dash](Diddy%27s_Dash.md), but they work without having been revealed. Lives and coins stop at 99.

FREEDOM marks every level as beaten from the start. Boss levels then only offer Swanky's rematch, which does not lead out of a world, so a player who enters a later world before [Funky's Flights](Funky%27s_Flights.md) can be used there has no way back to the map of the island.

## Technical details

* Table at `0x087FF5B8`: nine records of 12 bytes, each with a flag at +0xA. ROCKARD's flags contain WELLARD's. Applied by `SaveGame_ResetSlotState` `0x080208A0`.

---
[Index](../README.md) · Categories: Gameplay
