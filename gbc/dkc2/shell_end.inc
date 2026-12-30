; The end's talking scenes: values of wLevel after Klubba's (shell_shop.asm), in the order in which they come
RSSET 11
DEF END_CABIN     RB 1                         ; after K. Rool Duel: Donkey Kong is free,
DEF END_LAIR      RB 1                         ; K. Rool calls from the Lost World,
DEF END_CRANKY    RB 1                         ; and Cranky has his say
DEF END_SHORE     RB 1                         ; after Krocodile Kore

DEF SONG_END_TALK EQU $23 + 39                 ; the GBA's songs there (Ending_Init, Parade_Init)
DEF SONG_END_CAST EQU $23 + 38
DEF END_PAGES     EQU 17                       ; pictures of the cast
