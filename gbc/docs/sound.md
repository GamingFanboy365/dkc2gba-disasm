# Music and sound effects of the DKC2 version

All 47 songs of the GBA game are arranged for the four Game Boy channels at build time, from your own ROM, and played by
the first game's driver (its stream format: "Sound" in [`base/README.md`](base/README.md)). No notes are in the
repository. The new sound effects are written by hand and use nothing from a ROM.

| File | Contents |
|---|---|
| `dkc2/tools/sound_convert.py` | arranges the songs, writes `build/gen/sound/` (streams, song table, `songs.json`) |
| `dkc2/tools/sound_arrange.py` | the choices: what each GBA instrument is and sounds like here, the drum kit, options for single songs |
| `dkc2/tools/sound_check.py` | plays the result in the game's driver, compares it with the GBA songs, writes WAVs to `build/sound/` |
| `dkc2/sound_songs.inc` | `SONG_DKC2_*`, `SFX_DKC2_*`, the macro `dkc2_sfx` |
| `dkc2/sound_rooms.inc` | `SONG_DKC2_ROOM_1` to `_228`: the song that the GBA game starts in each room |
| `dkc2/sound_replace.inc` | which DKC2 song plays when the engine asks for one of the first game's |
| `dkc2/sound_sfx.inc` | `SFXTable` and the new effects (bank `$02`) |
| `dkc2/sound_data.asm` | `DKC2SongTable` (bank `$F9`): bank, tempo and four stream addresses for each song |

## Songs

Song numbers from `$23` (`SONG_DKC2_FIRST`) are GBA song numbers plus `$23`. Numbers below that are the first game's and
go through `DKC2SongReplacements`, so old calls of `PlaySong` play something fitting. Three depend on more than the
number: the last Kong lost (`$0A`) has a song for each Kong, and a win (`$09`) plays the level fanfare after a boss and
the bonus fanfare otherwise. The streams take 40 KB in banks `$F9`, `$FB` and `$FC`; `$FD` is empty. The first game's
songs are left out of this build: bank `$01` is empty and `$02` holds only effects (and a picture of `shell_splash.asm`).

The arrangement: melody on pulse 1, a second part, chord notes or a quiet echo on pulse 2, bass on the wave channel
(another part where a song has no bass), one drum at a time on the noise channel. Phrases go to the channels by
importance; what finds no free channel is dropped. Atmosphere tracks (creaking ropes, birds, wind) are left out.

No song has options of its own yet: all 47 use the automatic rules with the instrument table. The option names are
listed above `SONGS` in `sound_arrange.py`.

## How close it is

`sound_check.py` runs `PlaySong` and `UpdateSound` of the built ROM and compares the notes they start with the notes in
the GBA songs. These figures say that the right notes sound at the right time. They don't say how good it sounds:
nobody has listened to it yet.

* **pitch**, **octave**: notes played that the GBA song has within 60 ms, in any octave and in the same one. Echo notes
  added by the converter are not counted.
* **melody**: notes of the GBA track that has most of pulse 1 that are heard on any channel. It is low where that track is
  an accompaniment that makes way for the tune, as on the world map.
* **chroma**: likeness (cosine) of the weights of the twelve pitch classes, mean of all bars, and the worst bar.
* **drums**: noise hits that have a GBA drum hit / GBA drum hits that are heard.
* **loop**: `ok` if the first eight seconds after the jump back repeat those after the loop point on every channel, and how much
  longer or shorter than on the GBA the loop is (the driver's tempo has 256 steps); `ends` if the song stops by itself
  where it should.

No channel held a note longer than the GBA songs do.

| Song | bytes | pitch | octave | melody | chroma | worst bar | drums | loop |
|---|---|---|---|---|---|---|---|---|
| 0 KRoolReturns | 893 | 100% |  89% | 100% | 0.98 | 0.94 |   -  /   - | ok +0.08% |
| 1 CrocodileIsle | 775 | 100% | 100% |  72% | 0.99 | 0.92 |  99% / 100% | ok +0.34% |
| 2 KlompsRomp | 637 | 100% | 100% |  99% | 0.99 | 0.97 | 100% / 100% | ok -0.38% |
| 3 JibJig | 881 | 100% | 100% | 100% | 0.97 | 0.88 | 100% / 100% | ok +0.20% |
| 4 LockjawsSaga | 907 | 100% | 100% | 100% | 0.97 | 0.84 | 100% / 100% | ok +0.08% |
| 5 SwankySwing | 885 | 100% | 100% | 100% | 0.96 | 0.81 | 100% / 100% | ok +0.01% |
| 6 SnakeyShanty | 1440 | 100% | 100% | 100% | 0.96 | 0.88 | 100% / 100% | ok +0.34% |
| 7 BayouBoogie | 1168 | 100% | 100% |  85% | 0.92 | 0.70 | 100% / 100% | ok -0.38% |
| 8 SchoolhouseHarmony | 1113 | 100% | 100% | 100% | 0.97 | 0.87 | 100% / 100% | ok +0.08% |
| 9 CrankysConga | 828 | 100% |  93% |  70% | 0.97 | 0.91 | 100% / 100% | ok -0.22% |
| 10 FunkyMainMonkey | 481 | 100% |  99% | 100% | 0.99 | 0.97 | 100% / 100% | ok +0.01% |
| 11 ForestInterlude | 1100 | 100% | 100% | 100% | 0.90 | 0.69 |   -  /   - | ok +0.26% |
| 12 FlightOfTheZinger | 808 | 100% | 100% |  88% | 0.93 | 0.33 |   -  /   - | ok -0.16% |
| 13 DixieGuitar | 220 | 100% | 100% | 100% | 0.99 | 0.95 | 100% / 100% | ends |
| 14 DiddyBoomBox | 631 | 100% | 100% | 100% | 0.98 | 0.93 | 100% / 100% | ends |
| 15 ExpressoRacing | 1042 | 100% |  99% | 100% | 0.99 | 0.92 | 100% / 100% | ok +0.01% |
| 16 TokenTango | 989 | 100% | 100% |  81% | 0.96 | 0.94 | 100% / 100% | ok -0.07% |
| 17 SteelDrumRhumba | 1011 | 100% | 100% | 100% | 0.97 | 0.90 | 100% / 100% | ok +0.20% |
| 18 BonusLose | 117 | 100% | 100% | 100% | 0.93 | 0.89 | 100% / 100% | ends |
| 19 BonusWin | 138 | 100% | 100% | 100% | 0.97 | 0.93 | 100% / 100% | ends |
| 20 DixieDefeated | 147 | 100% | 100% | 100% | 0.99 | 0.98 | 100% / 100% | ends |
| 21 DiddyDefeated | 180 | 100% | 100% | 100% | 1.00 | 0.99 | 100% / 100% | ends |
| 22 IntroStory | 1419 | 100% | 100% | 100% | 0.97 | 0.27 | 100% / 100% | ok +0.20% |
| 23 Krockship | 114 | 100% |  96% | 100% | 0.89 | 0.79 |   -  /   - | ok +0.26% |
| 24 BossBossaNova | 884 | 100% |  92% |  74% | 0.96 | 0.88 |  99% / 100% | ok -0.05% |
| 25 KannonsKlaim | 1480 | 100% | 100% |  91% | 0.93 | 0.77 | 100% / 100% | ok -0.13% |
| 26 HotHeadBop | 2423 |  99% |  98% | 100% | 0.98 | 0.68 | 100% / 100% | ok +0.01% |
| 27 StickerbrushSymphony | 1458 | 100% |  87% | 100% | 0.90 | 0.67 | 100% / 100% | ok +0.26% |
| 28 RunRambiRun | 375 | 100% |  92% | 100% | 0.97 | 0.88 | 100% / 100% | ok -0.28% |
| 29 LostWorldAnthem | 555 | 100% | 100% | 100% | 0.99 | 0.94 | 100% / 100% | ok -0.22% |
| 30 BadBirdRag | 1004 | 100% |  96% | 100% | 0.94 | 0.82 | 100% / 100% | ok -0.28% |
| 31 DiscoTrain | 1268 | 100% |  98% |  93% | 0.96 | 0.81 | 100% / 100% | ok -0.08% |
| 32 KrooksMarch | 1784 | 100% |  86% | 100% | 0.97 | 0.62 |  99% / 100% | ok +0.01% |
| 33 KlubbasReveille | 734 | 100% |  78% | 100% | 0.99 | 0.97 |  97% / 100% | ok +0.10% |
| 34 HauntedChase | 1353 | 100% |  98% | 100% | 0.99 | 0.91 |  86% / 100% | ok +0.24% |
| 35 SnowboundLand | 1132 | 100% | 100% | 100% | 0.97 | 0.81 | 100% / 100% | ok +0.01% |
| 36 PrimalRave | 1728 | 100% |  86% | 100% | 0.98 | 0.87 |  99% / 100% | ok +0.01% |
| 37 CrocodileCacophony | 765 | 100% |  99% | 100% | 0.95 | 0.85 | 100% / 100% | ok +0.34% |
| 38 DKRescued | 747 | 100% |  93% |  99% | 0.96 | 0.79 |  99% / 100% | ok +0.11% |
| 39 KRool2 | 496 | 100% | 100% |  83% | 0.93 | 0.83 | 100% / 100% | ok +0.34% |
| 40 GameOver | 564 | 100% | 100% | 100% | 0.98 | 0.94 |  97% / 100% | ends |
| 41 LevelComplete | 106 | 100% | 100% | 100% | 0.99 | 0.99 | 100% / 100% | ends |
| 42 ExpressoVictory | 353 | 100% | 100% | 100% | 0.95 | 0.91 | 100% / 100% | ok +0.01% |
| 43 ExpressoFail | 164 | 100% | 100% | 100% | 0.88 | 0.83 | 100% / 100% | ends |
| 44 FunkyMissionComplete | 184 | 100% | 100% | 100% | 0.89 | 0.78 | 100% / 100% | ends |
| 45 FunkyMissionFail | 208 | 100% | 100% | 100% | 0.87 | 0.80 | 100% / 100% | ends |
| 46 FunkysFlights | 2388 | 100% |  99% | 100% | 0.98 | 0.86 | 100% / 100% | ok +0.10% |

Weak spots: single bars of Flight of the Zinger and Intro Story have parts that got no channel. Volume swells inside
a note are not followed, and a pitch bend becomes the nearest semitone.

## Sound effects

Barrels that break, the DK barrel, hits and jumps on enemies, Diddy's silent cartwheel and the menus sound as in the first
game: those are its own effects ($12, $14, $32, $36, $3C, $5C). A crate that breaks plays the barrel's $12 as well. The
new ones:

| Constant | Channel | Event |
|---|---|---|
| `SFX_DKC2_COIN` | 2 | banana coin; in the place of the first game's $06 (bonus coins, KONG letters) |
| `SFX_DKC2_THROW` | 2 | the other Kong is thrown; webs, thrown eggs, blades |
| `SFX_DKC2_JUMP` | 2 | jump |
| `SFX_DKC2_SPIN` | 4 | Dixie's helicopter spin: 0.32 s, start it again while she spins |
| `SFX_DKC2_TWIRL` | 4 | Dixie's roll |
| `SFX_DKC2_TEAM_UP` | 2 | team-up |
| `SFX_DKC2_KREMKOIN` | 2 | Kremkoin |
| `SFX_DKC2_PEG_LEG` | 4 | Klomp's step |
| `SFX_DKC2_SPLASH` | 4 | into the water or out of it (`levels_water.asm`) |
| `SFX_DKC2_WATER` | 4 | the water rises or falls: about a second, started again while it moves |
| `SFX_DKC2_TICK` | 4 | a second of a bonus room's clock (`objects_bonus.asm`) |
| `SFX_DKC2_CALL` | 2 | ghosts laugh, enemies call |

The code for a move or an object plays one with `dkc2_sfx JUMP`, an animation with
`anim_sfx SFX_DKC2_JUMP_CH, SFX_DKC2_JUMP`. All other effects are the first game's.

## Checked in the emulator

Boot logos, title and menus, the world map, the six levels of World 1, a bonus room, each Kong's defeat and game over
start the song they should (`wSong`), and the sound registers change while the game runs. The shops, the end of a bonus
room and the end of a boss fight were not played through; their songs were only checked by calling `PlaySong`.
