; File menu: the first game's mode select on the treasure map (docs/shell.md). Constants and memory.
; The code is in dkc2/shell_mode_code.inc, the pictures are made by dkc2/tools/shell_mode.py.

; words, in the order of LABELS in shell_mode.py
DEF MODE_LABEL_SAVE       EQU 0
DEF MODE_LABEL_COPY       EQU 1
DEF MODE_LABEL_ERASE      EQU 2
DEF MODE_LABEL_OPTIONS    EQU 3
DEF MODE_LABEL_SFX        EQU 4
DEF MODE_LABEL_MUSIC_TEST EQU 5
DEF MODE_LABEL_SURE       EQU 6
DEF MODE_LABEL_COPY_FROM  EQU 7
DEF MODE_LABEL_COPY_TO    EQU 8
DEF MODE_LABEL_BONUS      EQU 9
DEF MODE_LABEL_FISHING    EQU 10
DEF MODE_LABEL_HI_SCORE   EQU 11

DEF MODE_LABEL_COLUMN     EQU 3                    ; LABEL_COLUMN and LABEL_WIDTH in shell_mode.py
DEF MODE_LABEL_WIDTH      EQU 14

; rings of coins; the numbers are those of the first game, whose code asks for them
DEF MODE_RING_FILES       EQU 1
DEF MODE_RING_BONUS       EQU 2                    ; FE_RestartFrontEnd returns to it after a game
DEF MODE_RING_OPTIONS     EQU 5
DEF MODE_RING_ERASE       EQU 10
DEF MODE_RING_COPY_FROM   EQU 11
DEF MODE_RING_COPY_TO     EQU 12

; The ring of files has six coins, one more than the first game's memory for a ring holds. The typed text of the
; first game's Make Flag is free.
REDEF wFE_RingIcons   EQU wFE_FlagText1            ; (6 bytes)
REDEF wFE_RingLabels  EQU wFE_FlagText1 + 6        ; (6 bytes)
REDEF wFE_RingActions EQU wFE_FlagText1 + 12       ; (6 bytes)
DEF wModeSong         EQU wFE_FlagKey              ; music test: 1 to SONG_DKC2_COUNT
