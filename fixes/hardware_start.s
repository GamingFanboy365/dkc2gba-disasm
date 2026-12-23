@ Starting on real hardware. The original relies on the state that the console's own start-up leaves behind, and turns on
@ the fast cartridge timing (3/1 wait states and prefetch, WAITCNT = 0x4014) in its first instructions. A flash cart's
@ menu can leave interrupts, DMA, timers and sound running, and a slow cart returns wrong data at that speed: the game
@ then hangs on a white screen.
@ Fix: interrupts stay off until everything is stopped and reset. Then the cartridge is tested from code in RAM: the first
@ 256 KB are summed at the slow timing and three times at the fast one. Any difference, or holding only Select at
@ power-on, keeps the slow timing (0x0003: 4/2 wait states, no prefetch). The new code replaces an unused function.
@ site: crt0_Start+0x00
@ was: 1200
	.byte 0x92, 0		@ mov r0, #0x92: IRQ mode, interrupts off

@ site: crt0_Start+0x0C
@ was: 1f00
	.byte 0x9F, 0		@ mov r0, #0x9F: system mode, interrupts off

@ site: GameMain+0x02
@ was: 0f49 0f4a 101c 0880
	bl Vec3_RotateEuler
	nop
	nop

@ site: Vec3_RotateEuler+0x00
@ was: f0b5 5746 4e46 4546 e0b4 8bb0 5d4e 4024 e418 2406 e40d a446 b444 6546 0027 ed5f a946 139c 4034 2406 e40d a046 b044 4546 0027 ec5f 4d46 6543 2c1c 2412 0094 1706 3c1c e40d a146 b144 4d46 0027 ed5f aa46 1b06 db0d 9b19 0025 5c5f 0994 4746 0025 7c5f 099f 7c43 2412 5546 6543 2d12 0995 4032 1206 d20d 9219 0025 545f a246 139f 3c06 e40d a719 0025 7c5f 5646 6643 341c 2412 099e 351b 0195 0025 545f a246 0024 1e5f 0996 4546 0026 ac5f 099d 6c43 2412 5546 6543 2d12 4e46 0024 365f b246 0026 bc5f 5646 6643 341c 2412 2d19
	push {r4-r7, lr}
	movs r5, #0
	movs r4, #4
	lsls r4, r4, #24	@ 0x04000000, I/O registers
	movs r6, #2
	lsls r6, r6, #8
	adds r6, r6, r4
	strh r5, [r6, #8]	@ IME, IE
	strh r5, [r6]
	mvns r0, r5
	strh r0, [r6, #2]	@ IF: acknowledge everything
	movs r3, #0xB0
	adds r3, r3, r4
	strh r5, [r3, #0x0A]	@ DMA0-3 control
	strh r5, [r3, #0x16]
	strh r5, [r3, #0x22]
	strh r5, [r3, #0x2E]
	adds r3, #0x50		@ 0x100: timers 0-3
	str r5, [r3]
	str r5, [r3, #4]
	str r5, [r3, #8]
	str r5, [r3, #12]
	movs r0, #0x80
	strh r0, [r4]		@ blank the display
	strh r5, [r4, #4]
	adds r0, #4
	strh r5, [r4, r0]	@ SOUNDCNT_X: sound off, which clears its registers
	movs r0, #8
1:	strh r5, [r4, r0]	@ 0x08-0x55: backgrounds, windows, mosaic, blending
	adds r0, #2
	cmp r0, #0x56
	bne 1b
	movs r0, #1
	lsls r0, r0, #8
	strh r0, [r4, #0x20]	@ rotation/scaling: the BIOS leaves 1.0
	strh r0, [r4, #0x26]
	strh r0, [r4, #0x30]
	strh r0, [r4, #0x36]

	adds r4, r6, #4		@ WAITCNT
	movs r0, #3
	strh r0, [r4]
	ldr r1, 8f
	ldrh r1, [r1]		@ KEYINPUT, 0 = held
	ldr r0, 9f
	cmp r1, r0
	beq 3f
	sub sp, #CODE_SIZE	@ copy the test to the stack and run it there
	movs r2, #CODE_SIZE
	adr r1, 4f
2:	subs r2, #4
	ldr r0, [r1, r2]
	mov r3, sp
	str r0, [r3, r2]
	bne 2b
	ldr r1, 10f
	mov r3, sp
	adds r3, #1
	bl 7f
	add sp, #CODE_SIZE
3:	ldr r3, 11f
	bl 7f
	pop {r4-r7, pc}
7:	bx r3
	.balign 4, 0

4:	push {r4-r7, lr}	@ in RAM: r4 = WAITCNT, r1 = the fast setting
	movs r7, #0
5:	movs r2, #8
	lsls r2, r2, #24
	movs r3, #1
	lsls r3, r3, #18
	adds r3, r3, r2
	mov lr, r3
	movs r0, #0
6:	ldmia r2!, {r3, r5, r6}	@ one non-sequential and five sequential reads
	adds r0, r0, r3
	adcs r0, r5
	adcs r0, r6
	cmp r2, lr
	blo 6b
	cmp r7, #0
	bne 12f
	mov r12, r0		@ the sum at the slow timing
	strh r1, [r4]
12:	cmp r0, r12
	bne 13f
	adds r7, #1
	cmp r7, #4
	bne 5b
	pop {r4-r7, pc}
13:	movs r0, #3
	strh r0, [r4]
	pop {r4-r7, pc}
	.balign 4, 0
14:	.equ CODE_SIZE, 14b - 4b
8:	.word 0x04000130
9:	.word 0x03FB		@ only Select held
10:	.word 0x4014
11:	.word 0x080000FC	@ EnableIrqs
