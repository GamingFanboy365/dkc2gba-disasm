# Background animals

**Background animals** are small creatures that bring the levels of *[Donkey Kong Country 2](Donkey_Kong_Country_2_%28Game_Boy_Advance%29.md)* to life. They are harmless: the Kongs cannot touch, beat or collect them. The game gives them no names.

## On land

| Animal | Where | What it does |
|---|---|---|
| Bat | [Castle Crush](Castle_Crush.md) (7), [Chain Link Chamber](Chain_Link_Chamber.md) (6), [Toxic Tower](Toxic_Tower.md) (1) | Flies straight across and never turns round. |
| Parrot | [Ghostly Grove](Ghostly_Grove.md) (8), [Web Woods](Web_Woods.md) (3), [Klobber Karnage](Klobber_Karnage.md) (1) | Flies straight across and never turns round. |
| Frog | [Mudhole Marsh](Mudhole_Marsh.md) (7), [Barrel Bayou](Barrel_Bayou.md) (5), [Krockhead Klamber](Krockhead_Klamber.md) (3), [Kudgel's Kontest](Kudgel%27s_Kontest.md) (1) | Hops along with a sound at each hop, and sits down at random. |
| Rat | [Pirate Panic](Pirate_Panic.md) (3) | Runs back and forth. Now and then it stops, sits up on its hind legs and squeaks once or twice. |
| Butterfly | [Web Woods](Web_Woods.md) (1) | Flutters along a path and rests for one to three seconds at certain points. At the end of the path it drifts off to the upper left. |
| Spider | [Web Woods](Web_Woods.md) (1) | Walks back and forth. |

There is one more frog in the first bonus room of [Barrel Bayou](Barrel_Bayou.md) and one in a room called `Crankys Barrel`. The rat is not a [Neek](Neek.md), and the spider is neither [Squitter](Squitter.md) nor the [Spider](Spider.md) of [Funky's Flights](Funky%27s_Flights.md).

## In the water

| Fish | Where |
|---|---|
| Orange fish | [Glimmer's Galleon](Glimmer%27s_Galleon.md) (8), [Lockjaw's Locker](Lockjaw%27s_Locker.md) (1) |
| Blue fish | [Glimmer's Galleon](Glimmer%27s_Galleon.md) (14), [Lockjaw's Locker](Lockjaw%27s_Locker.md) (4) |
| Tiny fish | [Glimmer's Galleon](Glimmer%27s_Galleon.md) (36), [Lockjaw's Locker](Lockjaw%27s_Locker.md) (17), the first bonus room of [Lava Lagoon](Lava_Lagoon.md) (6) |

The fish swim straight across, bobbing up and down, and never turn round. They are only drawn while they are at least 12 pixels below the surface.

## Unused

A green lizard and a long, low animal like a snake have finished art and code, but no room places them and nothing was found that creates them. Both appear in the GBA version of *Donkey Kong Country*.

## In the other games

All eight land animals and the fish come from the GBA version of *Donkey Kong Country*, except that two frames of the frog are new here. The GBA version of *Donkey Kong Country 3* still uses the fish. Its code for the land animals is still there too, but it never shows them.

## Technical details

| Animal | Actor class | Sprite bank | Code |
|---|---|---|---|
| Fish: orange, blue, tiny | 261, 262, 263 | 142, 143, 144 | `AmbientFish_Init` `0x0804DE54` |
| Lizard (unused) | 264 | 150 | `AmbientCritter_Init264` `0x0804D5E0` |
| Spider | 265 | 152 | `AmbientCritter_Init265` `0x0804D610` |
| Snake-like animal (unused) | 266 | 151 | `AmbientCritter_Init266` `0x0804D628` |
| Frog | 267 | 149 | `AmbientCritter_Init267` `0x0804D5F8` |
| Rat | 268 | 147 | `AmbientCritter_Init268` `0x0804D59C` |
| Parrot | 269 | 148 | `AmbientFlyer_Init269` `0x0804DBC0` |
| Bat | 270 | 145 | `AmbientFlyer_Init270` `0x0804DBD8` |
| Butterfly | 271 | 146 | `PathCritter_Init` `0x0804DC70` |
* The frog plays sound effect `0xB0`, the rat `0xB1`. Both are quieter the farther away they are.
* The numbers of animals are placements in the room data, the same in the USA, European and Japanese versions. Class and bank numbers and addresses are the USA ones. How the animals move is read from the code. See [Actor system](Actor_system.md).

---
[Index](../README.md) · Categories: Objects
