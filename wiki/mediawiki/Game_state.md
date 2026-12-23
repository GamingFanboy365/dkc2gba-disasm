{{Infobox format
| name = Game state
| kind = structure
| location = <code>0x030005D0</code>
| reader = <code>gGameState</code>
| extractor = none
}}
The '''game state''' is the structure in memory that is saved in ''[[Donkey Kong Country 2 (Game Boy Advance)|Donkey Kong Country 2]]''.

{| class="wikitable"
! Offset !! Content
|-
| 0x00 || mode; 2 is [[Diddy's Dash]]
|-
| 0x0C || player's name
|-
| 0x14 || lives
|-
| 0x68 || world
|-
| 0x80 || lead Kong: 1 [[Dixie Kong]], 2 [[Diddy Kong]]
|-
| 0x95 || [[Hero Coin]]s
|-
| 0x9F || [[Golden Feather]]s
|-
| 0xA4 || [[Photograph]]s
|-
| 0x12C, 0x160 || best laps
|-
| 0x1C8, 0x1FC || best times of [[Funky's Flights]]
|-
| 0x260 || best times of [[Diddy's Dash]]
|}

[[Category:Technical]]
