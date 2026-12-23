'''Background animals''' are small creatures that bring the levels of ''[[Donkey Kong Country 2 (Game Boy Advance)|Donkey Kong Country 2]]'' to life. They are harmless: the Kongs cannot touch, beat or collect them. The game gives them no names.

== On land ==
{| class="wikitable"
! Animal !! Where !! What it does
|-
| Bat || [[Castle Crush]] (7), [[Chain Link Chamber]] (6), [[Toxic Tower]] (1) || Flies straight across and never turns round.
|-
| Parrot || [[Ghostly Grove]] (8), [[Web Woods]] (3), [[Klobber Karnage]] (1) || Flies straight across and never turns round.
|-
| Frog || [[Mudhole Marsh]] (7), [[Barrel Bayou]] (5), [[Krockhead Klamber]] (3), [[Kudgel's Kontest]] (1) || Hops along with a sound at each hop, and sits down at random.
|-
| Rat || [[Pirate Panic]] (3) || Runs back and forth. Now and then it stops, sits up on its hind legs and squeaks once or twice.
|-
| Butterfly || [[Web Woods]] (1) || Flutters along a path and rests for one to three seconds at certain points. At the end of the path it drifts off to the upper left.
|-
| Spider || [[Web Woods]] (1) || Walks back and forth.
|}

There is one more frog in the first bonus room of [[Barrel Bayou]] and one in a room called <code>Crankys Barrel</code>. The rat is not a [[Neek]], and the spider is neither [[Squitter]] nor the [[Spider]] of [[Funky's Flights]].

== In the water ==
{| class="wikitable"
! Fish !! Where
|-
| Orange fish || [[Glimmer's Galleon]] (8), [[Lockjaw's Locker]] (1)
|-
| Blue fish || [[Glimmer's Galleon]] (14), [[Lockjaw's Locker]] (4)
|-
| Tiny fish || [[Glimmer's Galleon]] (36), [[Lockjaw's Locker]] (17), the first bonus room of [[Lava Lagoon]] (6)
|}

The fish swim straight across, bobbing up and down, and never turn round. They are only drawn while they are at least 12 pixels below the surface.

== Unused ==
A green lizard and a long, low animal like a snake have finished art and code, but no room places them and nothing was found that creates them. Both appear in the GBA version of ''Donkey Kong Country''.

== In the other games ==
All eight land animals and the fish come from the GBA version of ''Donkey Kong Country'', except that two frames of the frog are new here. The GBA version of ''Donkey Kong Country 3'' still uses the fish. Its code for the land animals is still there too, but it never shows them.

== Technical details ==
{| class="wikitable"
! Animal !! Actor class !! Sprite bank !! Code
|-
| Fish: orange, blue, tiny || 261, 262, 263 || 142, 143, 144 || <code>AmbientFish_Init</code> <code>0x0804DE54</code>
|-
| Lizard (unused) || 264 || 150 || <code>AmbientCritter_Init264</code> <code>0x0804D5E0</code>
|-
| Spider || 265 || 152 || <code>AmbientCritter_Init265</code> <code>0x0804D610</code>
|-
| Snake-like animal (unused) || 266 || 151 || <code>AmbientCritter_Init266</code> <code>0x0804D628</code>
|-
| Frog || 267 || 149 || <code>AmbientCritter_Init267</code> <code>0x0804D5F8</code>
|-
| Rat || 268 || 147 || <code>AmbientCritter_Init268</code> <code>0x0804D59C</code>
|-
| Parrot || 269 || 148 || <code>AmbientFlyer_Init269</code> <code>0x0804DBC0</code>
|-
| Bat || 270 || 145 || <code>AmbientFlyer_Init270</code> <code>0x0804DBD8</code>
|-
| Butterfly || 271 || 146 || <code>PathCritter_Init</code> <code>0x0804DC70</code>
|}
* The frog plays sound effect <code>0xB0</code>, the rat <code>0xB1</code>. Both are quieter the farther away they are.
* The numbers of animals are placements in the room data, the same in the USA, European and Japanese versions. Class and bank numbers and addresses are the USA ones. How the animals move is read from the code. See [[Actor system]].

[[Category:Objects]]
