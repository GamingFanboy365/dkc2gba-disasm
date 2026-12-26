@ Beating a boss again never led back to the main map, and Swanky charged 10 banana coins for it. With the FREEDOM cheat
@ all levels count as cleared from the start, so even the first win did not count: the only way out of a world was the
@ Gyrocopter, on the second page of the START menu.
@ BossLevel_Init starts Swanky's timed rematch when the level is cleared (status 2 or 3), and WorldMap_CheckNewlyCleared
@ only moves on to the main map when the status was still 1 (not cleared).
@ Fix: a boss is always the normal fight, free and without Swanky's offer, timer and balloons, and every win over a boss
@ leads to the main map. Only the boss code asks Room_IsLevelCleared2.
@ The Kremkoin of a boss stayed hidden once it had been collected, and the level did not wait for it. Now it appears
@ after every win: with its "already collected" look (animation 4, as in bonus rooms) if the player has it. Picking it
@ up starts Cranky's talk, as the first time.
@ site: Room_IsLevelCleared2+0x00
@ was: 00b5 .... .... 0328
	movs r0, #0
	bx lr
	nop
	nop

@ site: WorldMap_CheckNewlyCleared+0x66
@ was: 051c 012d 1ed1 201c .... .... 0028 16d0 0949 0868 094a 8018 0570 0968 3088 0130 8223 9b00 c918 0880
	adds r5, r0, #0
	adds r0, r4, #0
	bl Room_IsBossRoom
	cmp r0, #0
	bne 1f
	cmp r5, #1
	bne base+0xAA		@ keep the old status rules for other levels
	b base+0xA4
1:	ldr r1, base+0x9C	@ =0x03000BC8, map state
	ldr r1, [r1]
	ldr r2, base+0xA0	@ =0x207
	adds r1, r1, r2
	strb r0, [r1]		@ +0x207 = 1: walk on to the next world
	ldrh r0, [r6]
	adds r0, #1
	adds r1, #1
	strh r0, [r1]		@ +0x208 = that world
	nop
	nop

@ site: BossLevel_Update+0xF8 (us)
@ was: .... .... 0028
	movs r0, #0		@ wait for the pick-up, not for the saved flag
	nop
	cmp r0, #0

@ site: BossLevel_Update+0x114 (eu jp)
@ was: .... .... 0028
	movs r0, #0		@ wait for the pick-up, not for the saved flag
	nop
	cmp r0, #0

@ site: Kremkoin_Init+0x4E
@ was: 2868 0621 405e .... .... 0028 01d0 0e48 2062
	ldr r0, [r5]
	ldrh r0, [r0, #6]
	bl Room_IsBossRoom
	cmp r0, #0
	beq base+0x60
	movs r1, #4		@ collected already: other look, but not hidden for good
	ldr r0, [r4, #0x18]
	strb r1, [r0, #0x14]

@ site: Kremkoin_StateHidden+0x5C
@ was: 0548 0068 0621 405e .... .... .... .... 0028 05d0 0148 04e0 d400 0003 .... ....
	ldr r0, [r4, #0x18]
	ldrb r0, [r0, #0x14]
	cmp r0, #4
	beq base+0x7C		@ boss: can be picked up again (Kremkoin_StateIdle)
	ldr r0, 1f
	ldr r0, [r0]
	ldrh r0, [r0, #6]
	bl Room_IsKremkoinCollected
	cmp r0, #0
	beq base+0x7C
	ldr r0, base+0x88	@ =Kremkoin_StateIdle
	adds r0, #0x88		@ =Kremkoin_StateWaitChallenge
	b base+0x7E
1:	.word 0x030000D4	@ gBackground

@ site: KRool_StateKnockedOut+0x1C2 (us eu)
@ was: 09d0
	b base+0x1D8		@ K. Rool: do not remove a collected Kremkoin

@ site: KRool_StateKnockedOut+0x1C4 (jp)
@ was: 08d0
	b base+0x1D8		@ K. Rool: do not remove a collected Kremkoin

@ A Kremkoin the player already has is only picked up: the sound, but no flight to the counter, as in bonus rooms.
@ The counter was also what the level waited for, so Cranky is called here instead. K. Rool drops his Kremkoin on the
@ player before the level waits for it (phase 5); there nothing else may happen.
@ site: Heap_GetFreeTotalIwram+0x00
@ was: unused
	ldr r3, [r4, #0x18]	@ r4 = the Kremkoin
	ldrb r3, [r3, #0x14]
	cmp r3, #4		@ the "already collected" look
	beq 1f
	push {lr}
	bl HudKremkoin_Collect
	pop {pc}
1:	ldr r1, 3f
	ldr r1, [r1]
	ldr r0, [r1, #0x70]
	cmp r0, #5
	bne 2f
	movs r0, #6
	str r0, [r1, #0x70]	@ Cranky's talk
2:	bx lr
	.balign 4
3:	.word 0x0300024C	@ gLevelState

@ site: Kremkoin_StateIdle+0x5C
@ was: .... ....
	bl Heap_GetFreeTotalIwram
