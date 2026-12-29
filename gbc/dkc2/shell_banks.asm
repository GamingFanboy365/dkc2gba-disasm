; The first byte of a code bank is its number: rst $00 and FarHDMACopy read it to come back.
SECTION "Shell bank 8e", ROMX[$4000], BANK[$8e]
	db $8e

SECTION "Shell bank 8f", ROMX[$4000], BANK[$8f]
	db $8f

SECTION "Shell bank a0", ROMX[$4000], BANK[$a0]
	db $a0

SECTION "Shell bank a3", ROMX[$4000], BANK[$a3]
	db $a3

SECTION "Shell bank af", ROMX[$4000], BANK[$af]
	db $af
