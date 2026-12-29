; Tiles and sprite offset lists of the DKC2 frames; their headers are in bank $20
INCLUDE "dkc2/sprites.inc"
INCLUDE "build/gen/sprites/data.asm"

; frame headers that found no place in bank $20 (Dkc2_MapHeaderBank)
SECTION "DKC2 more frame headers", ROMX[$4000], BANK[HEADER_BANK_2]
INCLUDE "build/gen/sprites/frames_3.inc"
