@ Klubba never introduces himself in the USA version.
@ KlubbaRoom_Update asks game flag 8, "has met Klubba", which greeting to give. The USA code has the test the wrong way
@ round: it only gives the introduction (string 783), and only sets the flag, when the flag is already set. Nothing
@ else sets it, so the player always gets one of the short random greetings. Europe and Japan have the right test.
@ Fix: bne instead of beq, as in the other versions.
@ site: KlubbaRoom_Update+0x10A (us)
@ was: 0028 08d0
	cmp r0, #0
	bne base+0x120
