@ Bonus Barrels are still in the levels in Diddy's Dash, where bonus rooms are not part of the game. A Kong who gets into one
@ comes straight back out (Player_EnterBonusRoom does that on purpose) and has only lost time.
@ Fix: the barrel removes itself in game mode 2 (Diddy's Dash), as KongCannon_Init and RoomWarp28_Init do. The function sets
@ up the same things as before, in fewer instructions.
@ site: BonusBarrel_Init+0x00
@ was: 70b5 041c 0420 0821 .... .... e067 a169 0025 0026 114b 0b86 a169 2822 4a86 a169 8b85 a169 ca85 a169 0d75 a169 ce82 e168 8022 1201 1143 e160 1e21 6162 a269 4d21 1174 0749 0180 201c 0121 .... .... 201c 0221 .... .... 70bc 01bc 0047 d8ff 0000 ffff 0000
	push {r4, lr}
	adds r4, r0, #0
	movs r0, #4
	movs r1, #8
	bl AllocA
	str r0, [r4, #0x7C]
	movs r1, #1
	rsbs r1, r1, #0
	strh r1, [r0]		@ its second sprite is not made yet
	ldr r1, [r4, #0x18]
	movs r2, #0x28
	strh r2, [r1, #0x32]	@ size of the hit box
	strh r2, [r1, #0x2E]
	rsbs r2, r2, #0
	strh r2, [r1, #0x30]
	strh r2, [r1, #0x2C]
	movs r2, #0
	strb r2, [r1, #0x14]
	strh r2, [r1, #0x16]
	movs r2, #0x4D
	strb r2, [r1, #0x10]
	ldr r1, [r4, #0xC]
	movs r2, #0x80
	lsls r2, r2, #4
	orrs r1, r2
	str r1, [r4, #0xC]
	movs r1, #0x1E
	str r1, [r4, #0x24]
	adds r0, r4, #0
	movs r1, #1
	bl Actor_ClearFlagBit
	adds r0, r4, #0
	movs r1, #2
	bl Actor_ClearFlagBit
	ldr r0, 2f
	ldrh r0, [r0]
	cmp r0, #2
	bne 1f
	adds r0, r4, #0
	bl Actor_Destroy
1:	pop {r4}
	pop {r0}
	bx r0
	.balign 4, 0
2:	.word 0x030005D0	@ gGameState
