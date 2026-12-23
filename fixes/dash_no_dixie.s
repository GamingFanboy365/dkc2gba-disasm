@ Dixie appears in Diddy's Dash when the cheat WELLARD or ROCKARD is on.
@ With DK Barrels switched off, EnterLevel brings the partner along at the start of a level, whatever the game mode.
@ Fix: skip that in game mode 2 (Diddy's Dash).
@ site: EnterLevel+0x1D6
@ was: a988 4020 0840 0028 11d0 4246 002a 0ed0 194c 0023 e05e .... .... 0028 03d0 0021 605e 2e28 03d1 291c 2231 0120 0870
	ldrh r0, [r5]
	cmp r0, #2
	beq 2f
	ldrh r1, [r5, #4]
	movs r0, #0x40
	ands r0, r1
	beq 2f
	mov r2, r8
	cmp r2, #0
	beq 2f
	ldr r4, base+0x24C		@ gCurrentRoom
	ldrh r0, [r4]
	bl Room_Is46To50
	cmp r0, #0
	beq 1f
	ldrh r0, [r4]
	cmp r0, #0x2e
	bne 2f
1:
	adds r1, r5, #0
	adds r1, #0x22
	movs r0, #1
	strb r0, [r1]
2:
