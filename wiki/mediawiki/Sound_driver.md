{{Infobox format
| name = Sound driver
| kind = subsystem
| location = sound effects <code>0x0854F278</code>, songs <code>0x0854F778</code>
| reader = <code>PlaySong</code>, <code>PlaySfx</code>
| extractor = <code>tools/extract_audio.py</code>
}}
The '''sound driver''' plays the music and effects of ''[[Donkey Kong Country 2 (Game Boy Advance)|Donkey Kong Country 2]]''. It is the same as in ''Donkey Kong Country 3'' for the GBA.

It mixes at 13379 Hz. The ROM holds 47 songs, 320 sound effects and 399 samples in every version. The extractor writes the songs as MIDI with a matching SoundFont, and can mix them to WAV.

Error messages of the developers are still in the driver (see [[Unused content]]). Song names are in the [[Music Player]].

[[Category:Technical]]
