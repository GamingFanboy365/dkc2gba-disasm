# Sound driver

| | |
|---|---|
| **Kind** | subsystem |
| **Location** | sound effects `0x0854F278`, songs `0x0854F778` |
| **Read by** | `PlaySong`, `PlaySfx` |
| **Extractor** | `tools/extract_audio.py` |

The **sound driver** plays the music and effects of *[Donkey Kong Country 2](Donkey_Kong_Country_2_%28Game_Boy_Advance%29.md)*. It is the same as in *Donkey Kong Country 3* for the GBA.

It mixes at 13379 Hz. The ROM holds 47 songs, 320 sound effects and 399 samples in every version. The extractor writes the songs as MIDI with a matching SoundFont, and can mix them to WAV.

Error messages of the developers are still in the driver (see [Unused content](Unused_content.md)). Song names are in the [Music Player](Music_Player.md).

---
[Index](../README.md) · Categories: Technical
