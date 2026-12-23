@ An Animal Barrel can stop working: it is still there, but the Kongs swim or walk over it and nothing happens.
@ Seen in Arctic Abyss. A Kong that touches the barrel and an enemy in the same frame gets into the barrel first and is hit
@ right after, so it never turns into the animal. The barrel has been told that somebody is inside, though. It switches
@ off its contacts and waits for a transformation that will not come.
@ Fix: the barrel takes the message only if the lead is in a barrel at that moment. Otherwise it stays as it was, and the
@ Kong who is left can use it.
@ site: AnimalBarrel_HandleMessage+0x04
@ was: e168 c020 0001 0840 0028 14d0 a06a 0028 11d0 0428 0fd1 0a48 0140 e160
	ldr r0, [r4, #0x28]	@ the message
	cmp r0, #4
	bne base+0x3A
	bl Player_IsInBarrel
	cmp r0, #0
	beq base+0x3A
	ldr r1, [r4, #0xC]
	movs r0, #0xC0
	lsls r0, r0, #4
	tst r1, r0		@ contacts on?
	beq base+0x3A
	bics r1, r0		@ off
	str r1, [r4, #0xC]
