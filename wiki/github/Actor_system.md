# Actor system

| | |
|---|---|
| **Kind** | subsystem |
| **Location** | `0x08543E2C` |
| **Read by** | `Actor_Spawn` `0x08005B30` |
| **Extractor** | `tools/actors.py` |

The **actor system** runs everything that moves in *[Donkey Kong Country 2](Donkey_Kong_Country_2_%28Game_Boy_Advance%29.md)*.

## Classes

There are 338 classes of 28 bytes: number, sprite bank, functions to set up, update and remove the actor, and the size of its placement.

## Placements

Each room has a list with the class, flags, position and extra fields of its actors. Fields after the position depend on the class: the target room for a [Bonus Barrel](Bonus_Barrel.md), the animal for an [Animal Crate](Animal_Crate.md), the colour for a [Zinger](Zinger.md).

## An actor in memory

* +0x00, +0x04: position
* +0x10: placement
* +0x18: sprite
* +0x20: current state function
* +0x7C: data of its own

Most actors are state machines: the state function runs once per frame and sets the next one.

---
[Index](../README.md) · Categories: Technical
