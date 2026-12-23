@ Throwing the partner up and joining them can leave the lead inside a wall, free to walk on through it.
@ The lead flies to the partner in a straight line with collision off, so the way can lead through scenery. On arrival
@ the position changes to the partner's, but the mover keeps the last place on the way as the one the lead came from.
@ The next step is then checked from inside the wall, and nothing stops a move that never crosses the wall's edge.
@ Seen at the steel keg in Lockjaw's Locker.
@ Fix: the mover's last position becomes the partner's as well.
@ site: Dixie_StateFlyToPartner+0x142
@ was: 0093 .... .... 1b48 0168 0868 3860 4868 7860 1948 0068 8224 a400 0019 0068 009b
	bl Player_ClearFlyTimer
	ldr r0, base + 0x1B8	@ gPartnerActor
	ldr r1, [r0]
	ldm r1!, {r0, r2}
	str r0, [r7]
	str r2, [r7, #4]
	ldr r1, [r7, #0x74]
	stm r1!, {r0, r2}
	ldr r0, base + 0x1BC	@ gPartnerData
	ldr r0, [r0]
	movs r4, #0x82
	lsls r4, r4, #2
	ldr r0, [r0, r4]
	movs r3, #0
	nop

@ site: Diddy_StateFlyToPartner+0x142
@ was: 0093 .... .... 1b48 0168 0868 3860 4868 7860 1948 0068 8224 a400 0019 0068 009b
	bl Player_ClearFlyTimer
	ldr r0, base + 0x1B8	@ gPartnerActor
	ldr r1, [r0]
	ldm r1!, {r0, r2}
	str r0, [r7]
	str r2, [r7, #4]
	ldr r1, [r7, #0x74]
	stm r1!, {r0, r2}
	ldr r0, base + 0x1BC	@ gPartnerData
	ldr r0, [r0]
	movs r4, #0x82
	lsls r4, r4, #2
	ldr r0, [r0, r4]
	movs r3, #0
	nop
