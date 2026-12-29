; Donkey Kong Country 2: bananas and other items.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"

SECTION "DKC2 items bank number", ROMX[$4000], BANK[$8d]
	db $8d ; rst_farcall restores the bank from here

SECTION "DKC2 items", ROMX, BANK[$8d]

