@ Beating Kerozene and dying at the same time: his flames still hurt after the last hit, while he sinks and the victory
@ has not started.
@ Fix: flames stop hurting (contact type +0x24 = 0 instead of 0x63) once he has taken 11 hits. The check runs when a
@ flame appears and every frame after that. It replaces an unused function.
@ site: Room_CountPlacedEnemies+0x00
@ was: f0b5 4746 80b4 0026 1e48 8468 0025 0168 071c 8e42 15da 1c48 8046 0221 605e .... .... 0028 00d0 0136 0220 215e
	push {r0-r5, lr}	@ from KerozeneFlame_Init, flame in r4
	b 1f
	push {r0-r5, lr}	@ from KerozeneFlame_Update, flame in r5
	adds r4, r5, #0
1:	ldr r0, 3f
	ldr r1, [r0]
	movs r0, #197		@ KerozeneHead
	bl Actor_FindByClass
	movs r1, #0x63
	cmp r0, #0
	beq 2f
	ldr r0, [r0, #0x7c]
	ldr r0, [r0, #0x2c]	@ hits taken
	cmp r0, #11
	blt 2f
	movs r1, #0
2:	str r1, [r4, #0x24]
	pop {r0-r5, pc}
	nop
3:	.word 0x0300016C	@ actor array

@ site: KerozeneFlame_Init+0x3A
@ was: 6321 6162
	bl Room_CountPlacedEnemies

@ site: KerozeneFlame_Update+0x0A
@ was: 0006 0016
	bl Room_CountPlacedEnemies+4
