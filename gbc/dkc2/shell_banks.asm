; The first byte of a code bank is its number: rst $00 and FarHDMACopy read it to come back.
SECTION "Shell bank 8e", ROMX[$4000], BANK[$8e]
	db $8e
