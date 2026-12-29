; DKC2's songs. The streams and the table rows are written by
; dkc2/tools/sound_convert.py from the GBA ROM.
INCLUDE "include/common.inc"

; bank, tempo, label of the song
MACRO dkc2_song
	db BANK(\3_Ch1), \2
	dw \3_Ch1, \3_Ch2, \3_Ch3, \3_Ch4
ENDM

SECTION "DKC2 song table", ROMX, BANK[$f9]

; ten bytes a song: bank, tempo, the four streams (PlaySong)
DKC2SongTable::
	db BANK("DKC2 song table"), 1 ; $00: silence
	dw .silence, .silence, .silence, .silence
	ds 10 * (SONG_DKC2_FIRST - 1), $00 ; $01-$22: never reached, see sound_replace.inc
	INCLUDE "build/gen/sound/song_table.inc"
.end:
	ASSERT .end - DKC2SongTable == 10 * (SONG_DKC2_FIRST + SONG_DKC2_COUNT)

.silence:
	mus_end

INCLUDE "build/gen/sound/songs.asm"
