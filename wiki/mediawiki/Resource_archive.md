{{Infobox format
| name = Resource archive
| kind = container
| location = <code>gResourceArchive</code> <code>0x080E785C</code>
| reader = <code>GetResource</code> <code>0x08001FD0</code>
| extractor = <code>tools/decompress.py</code>
}}
The '''resource archive''' holds most of the game's data in ''[[Donkey Kong Country 2 (Game Boy Advance)|Donkey Kong Country 2]]''. A directory of nine offsets points to one list per type.

{| class="wikitable"
! Type !! Content !! USA !! Europe !! Japan
|-
| 0 || palettes || 473 || 473 || 476
|-
| 1 || animation banks || 391 || 391 || 394
|-
| 2 || metatiles of 3 × 3 tiles || 101 || 101 || 102
|-
| 3 || tile maps || 325 || 325 || 327
|-
| 4 || tiles || 105 || 105 || 108
|-
| 5 || object lists || 198 || 198 || 200
|-
| 6 || actor placements || 179 || 179 || 181
|-
| 7 || map data || 42 || 42 || 42
|-
| 8 || text || 2 || 6 || 2
|}

The entries are compressed in the same way as in ''Donkey Kong Country 3'' for the GBA, which has a tenth type for bitmaps.

[[Category:Technical]]
