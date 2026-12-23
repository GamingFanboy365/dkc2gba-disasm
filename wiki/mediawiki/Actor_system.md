{{Infobox format
| name = Actor system
| kind = subsystem
| location = <code>0x08543E2C</code>
| reader = <code>Actor_Spawn</code> <code>0x08005B30</code>
| extractor = <code>tools/actors.py</code>
}}
The '''actor system''' runs everything that moves in ''[[Donkey Kong Country 2 (Game Boy Advance)|Donkey Kong Country 2]]''.

== Classes ==
There are 338 classes of 28 bytes: number, sprite bank, functions to set up, update and remove the actor, and the size of its placement.

== Placements ==
Each room has a list with the class, flags, position and extra fields of its actors. Fields after the position depend on the class: the target room for a [[Bonus Barrel]], the animal for an [[Animal Crate]], the colour for a [[Zinger]].

== An actor in memory ==
* +0x00, +0x04: position
* +0x10: placement
* +0x18: sprite
* +0x20: current state function
* +0x7C: data of its own

Most actors are state machines: the state function runs once per frame and sets the next one.

[[Category:Technical]]
