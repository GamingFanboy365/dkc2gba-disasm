# Bonus Bonanza

The **Bonus Bonanza**, in full Swanky's Bonus Bonanza, is the quiz show of [Swanky Kong](Swanky_Kong.md) in *[Donkey Kong Country 2](Donkey_Kong_Country_2_%28Game_Boy_Advance%29.md)*.

## The quiz

Each of the first six worlds has three quizzes for 1, 2 and 3 [Banana Coin](Banana_Coin.md)s. A quiz is three questions with three answers each, about the game itself. All three must be right to win [Extra Life Balloon](Extra_Life_Balloon.md)s. A quiz that has been won cannot be played again, and winning all eighteen earns a [Photograph](Photograph.md).

## Right answers

| World | Quiz | Price | Answers in order |
|---|---|---|---|
| [Gangplank Galleon](Gangplank_Galleon.md) | Swanky's Swag | 1 | Swanky; A furry rat; Gangplank Galleon |
| [Gangplank Galleon](Gangplank_Galleon.md) | Pirate Puzzler | 2 | the run button; Pirate Panic; Kaptain K. Rool |
| [Gangplank Galleon](Gangplank_Galleon.md) | Chimp Challenge | 3 | Four; Mainbrace Mayhem; A Gun |
| [Crocodile Cauldron](Crocodile_Cauldron.md) | Cranky's Challenge | 1 | Hot-Head Hop; Crocodile Cauldron; Four |
| [Crocodile Cauldron](Crocodile_Cauldron.md) | Lucky Lava | 2 | Green and red; One life; Five |
| [Crocodile Cauldron](Crocodile_Cauldron.md) | Gorilla Game | 3 | Ten; Level Two; Dixie |
| [Krem Quay](Krem_Quay.md) | Funky's Fun | 1 | Jumps very high; Glimmer's Galleon; Klubba |
| [Krem Quay](Krem_Quay.md) | Swampy Swag | 2 | Five; the team-up button; Rambi |
| [Krem Quay](Krem_Quay.md) | Primate Prize | 3 | Krem Quay; Squawks; Two |
| [Krazy Kremland](Krazy_Kremland.md) | Wrinkly's Winner | 1 | Krazy Kremland; Red, green, and yellow; Rare/Nintendo |
| [Krazy Kremland](Krazy_Kremland.md) | Krazy Kwiz | 2 | Hornet Hole; Wrinkly; Picture of K. Rool |
| [Krazy Kremland](Krazy_Kremland.md) | Baboon Booty | 3 | Rattly; Green; Cat O' 9 Tails |
| [Gloomy Gulch](Gloomy_Gulch.md) | Lockjaw's Loot | 1 | Gloomy Gulch; Five; Funky |
| [Gloomy Gulch](Gloomy_Gulch.md) | Haunted Haul | 2 | Gusty Glade; Three; Crocodile Isle |
| [Gloomy Gulch](Gloomy_Gulch.md) | Gibbon Game | 3 | Crocodile Canyon; Enguarde; Two |
| [K. Rool's Keep](K._Rool%27s_Keep.md) | K. Rool's Kwiz | 1 | K. Rool's Keep; Cranky; Zinger the wasp |
| [K. Rool's Keep](K._Rool%27s_Keep.md) | Castle Challenge | 2 | Castle Crush; Five; Kloak |
| [K. Rool's Keep](K._Rool%27s_Keep.md) | Big Ape Bounty | 3 | Squitter; Five; Thirty |

## Boss rematches

After a boss has been beaten, Swanky offers the fight again for 10 [Banana Coin](Banana_Coin.md)s. The aim is to beat the best time, and the prize is blue balloons. Winning a rematch leads back to the offer, not to the map of the island. This is new in the GBA version, as are [Candy Kong](Candy_Kong.md) as assistant and some of the questions.

## Technical details

* Pointer list at `0x08542F94`: 18 quizzes. Each question is five u16: question text, three answer texts, index of the right answer.
* `SwankyQuiz_Init` `0x08016EE0`, `SwankyWelcome_Init` `0x08017D28`.

---
[Index](../README.md) · Categories: Places
