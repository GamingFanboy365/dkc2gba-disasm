@ After landing on a waiting animal from a barrel, the partner can run behind it for over two seconds before getting on.
@ Seen in Pirate Panic: launched from the hidden barrel at the start, down onto Rambi.
@ The animal keeps the speed of the launch, about 7 pixels per frame, and only loses it slowly. The partner comes after it
@ at no more than 5 pixels per frame (..Partner_StateCatchUp), so it falls behind until the animal has slowed down.
@ Fix: 13/8 of the speed, about 8 pixels per frame, but only while the lead rides an animal. The new code replaces an
@ unused function, which ends in the call it was put in place of.
@ site: Room_IsBeforeFurthestLevel+0x00
@ was: 10b5 8420 .... .... 0028 13d1 0748 0021 405e 00f0 4ff8 041c 0548 4830 0021 405e 00f0 48f8 8442 05da 0120 04e0 .... .... .... .... 0020 10bc 02bc 0847
	push {r4, r5, lr}
	adds r4, r0, #0
	adds r5, r1, #0
	bl Player_IsRidingAnimal
	cmp r0, #0
	beq 1f
	ldr r0, [r5, #0x24]	@ speed to the side
	asrs r1, r0, #1
	adds r1, r1, r0
	asrs r0, r0, #3
	adds r0, r0, r1
	str r0, [r5, #0x24]
	ldr r0, [r5, #0x28]	@ and up or down
	asrs r1, r0, #1
	adds r1, r1, r0
	asrs r0, r0, #3
	adds r0, r0, r1
	str r0, [r5, #0x28]
1:	adds r0, r4, #0
	adds r1, r5, #0
	bl Player_FaceMoveDirection
	pop {r4, r5}
	pop {r0}
	bx r0
	nop
	nop
	nop
	nop

@ site: DixiePartner_StateCatchUp+0x110
@ was: .... ....
	bl Room_IsBeforeFurthestLevel

@ site: DiddyPartner_StateCatchUp+0x110
@ was: .... ....
	bl Room_IsBeforeFurthestLevel
