@ After a boss, Cranky can walk in through the air. He appears just off screen, on the ground found there by
@ Terrain_GetGroundY, and only ever moves sideways. If there is no ground at that place, the function returns the height
@ the search started from: the player's, who may just be jumping into the Kremkoin. In Krow's Nest the ground ends at
@ x = 336, so it happens there if the camera is still to the right when a Kong on the left picks up the Kremkoin.
@ Fix: without ground there, use the ground below the player. The new function replaces an unused one.
@ site: Diddy_StateDieFallBack+0x00
@ was: 30b5 051c 0c1c a96f 0029 1dd1 a869 c182 a869 c161 0448 a065 e868 0121 0840 0028 04d0 8020
	push {r4, r5, lr}	@ (terrain, x, y)
	adds r4, r0, #0
	adds r5, r2, #0
	bl Terrain_FindGroundBelow
	adds r1, r0, #1
	bne 1f
	ldr r1, 2f
	ldr r1, [r1]
	ldr r1, [r1]		@ the player's x
	adds r0, r4, #0
	adds r2, r5, #0
	bl Terrain_GetGroundY
1:	pop {r4, r5, pc}
	nop
2:	.word 0x030003CC	@ gPlayerActor

@ site: BossLevel_UpdateIntro+0x1B0
@ was: .... ....
	bl Diddy_StateDieFallBack
