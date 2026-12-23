# Kerozene

| | |
|---|---|
| **Role** | boss |
| **Location** | [Stronghold Showdown](Stronghold_Showdown.md) |
| **Hits** | 11 |
| **Actor class** | 197 |
| **Sprite bank** | 365 |

**Kerozene** is the boss of [K. Rool's Keep](K._Rool%27s_Keep.md) in *[Donkey Kong Country 2](Donkey_Kong_Country_2_%28Game_Boy_Advance%29.md)*. He is an enormous orange Kremling made for this version of the game; the Super NES original had no boss at this point.

## The fight

Only Kerozene's head and hands reach over the castle roof. He breathes fire high or low, stuns the Kongs, and throws in small living swords like [Kleever](Kleever.md). The Kongs hurt him by throwing a [Kannonball](Kannonball.md) in his face. After each hit he sinks out of sight and comes back up. The eleventh hit beats him.

## Technical details

* Actor class 197, sprite bank 365.
* Functions: `KerozeneHead_Init` `0x080860C8`, `KerozeneHead_RunAttackPattern` `0x08088408`, `KerozeneHead_StateRiseAgain` `0x0808651C`, `KerozeneHand_Init` `0x08086D94`, `KerozeneKleever_Init` `0x08087724`.
* His hands (class 198) and swords (class 200) are actors of their own.

## See also

* [List of bosses](List_of_bosses.md)

---
[Index](../README.md) · Categories: Bosses
