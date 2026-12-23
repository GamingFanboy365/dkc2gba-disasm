# Kaptain K. Rool

| | |
|---|---|
| **Role** | boss |
| **Location** | [K. Rool Duel](K._Rool_Duel.md), [Krocodile Kore](Krocodile_Kore.md) |
| **Hits** | 9, then 1 |
| **Actor class** | 211 |
| **Sprite bank** | 353 |

**Kaptain K. Rool** is the villain and last boss of *[Donkey Kong Country 2](Donkey_Kong_Country_2_%28Game_Boy_Advance%29.md)*. He is the pirate captain of the Kremlings, and has taken [Donkey Kong](Donkey_Kong.md) to [Crocodile Isle](Crocodile_Isle.md) in his airship, [The Flying Krock](The_Flying_Krock.md).

## K. Rool Duel

K. Rool fights with a blunderbuss that both shoots and sucks. He fires iron balls, some with spikes, dashes across the room, and tries to pull the Kongs in with the gun. When a [Kannonball](Kannonball.md) without spikes comes out, a Kong can throw it into the barrel of the gun, which then goes off in his face. Nine hits end the fight.

Later he also shoots clouds of gas:
* **Blue** freezes the Kongs.
* **Red** slows them down.
* **Purple** swaps left and right.

In the end Donkey Kong breaks free and punches the Kaptain out of the ship.

## Krocodile Kore

K. Rool waits in the [Lost World](Lost_World.md). He fires a long series of shots that have to be dodged, and at the end a barrel with a kannonball in it. One hit is enough: the gun explodes, throws him into the geyser that powers the island, and Crocodile Isle sinks.

## Technical details

* Actor class 211, sprite bank 353.
* Functions: `KRool_Init` `0x080916BC`, `KRool_StateFirstIntro` `0x080946F8`, `KRool_StateRunAcross` `0x0809288C`, `KRool_StateVacuum` `0x08092BA4`, `KRool_StateShoot` `0x08092E88`, `KRool_StateDonkeyKongFinale` `0x08093628`.
* Actor classes 314 to 325 hold his shots, and 326 to 328 the gas clouds.

## See also

* [List of bosses](List_of_bosses.md)

---
[Index](../README.md) · Categories: Bosses
