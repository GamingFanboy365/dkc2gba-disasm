@ The camera can end up below its own floor and stay at the very bottom of the level, with the Kongs off the top of the
@ screen. Seen at the end of Gangplank Galley.
@ When a hit ends the lead's turn, the partner takes over where it stands, so the point the camera follows can jump more
@ than a hundred pixels in one frame. Camera_ApplyZones moves the point away from the camera lines crossed on the way.
@ On a jump that long the slanted lines beside a gap can push it down past the lines of the floor and below the level.
@ Lines only stop what crosses them from inside, so nothing ever brings it back up.
@ Fix: when the result is below the lowest place the camera may have, the height of the frame before is kept.
@ site: Camera_Update+0x2A8
@ was: .... ....
	bl Grid_CellAt

@ site: Grid_CellAt+0x00
@ was: 10b5 0368 c91a 4368 d21a 1024 035f 1941 1224 035f 1a41 1424 035f 5a43 8918 8900 8069 4018 10bc 02bc 0847 0000
	push {r1, r3, lr}	@ the height of the frame before, where the new one goes
	bl Camera_ApplyZones
	pop {r1, r3}
	ldr r0, 2f
	ldr r0, [r0]
	ldr r0, [r0, #0x10]	@ the level's height
	subs r0, #160
	lsls r0, r0, #8
	ldr r2, [r3]
	cmp r2, r0
	ble 1f
	str r1, [r3]
1:	pop {pc}
	nop
	nop
	nop
	nop
	nop
	nop
2:	.word 0x030000D4	@ gBackground
