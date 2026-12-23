@ A partner can sit on the lead's shoulders while the lead runs, jumps, swims or twirls as if alone, and can't be thrown.
@ A Kong thrown sideways with nowhere to land comes back to the lead's shoulders (Partner_StateReturnToLead). The lead is
@ expected to stand there in its team-up pose, but if the throw was made over water it has started to swim, and may have
@ jumped out by the time the partner is back. The partner only looks for a swimming lead, not for one that has stopped.
@ Fix: the partner gets off when the lead is in any of its ordinary states on foot or in the water. These lie together in
@ the ROM, from ..._StateSwim to ..._StateCrouch, away from the team-up states. The check replaces an unused function.
@ site: Room_IsPastSavedCheckpoint+0x00
@ was: 10b5 8420 .... .... 0028 13d1 0748 0021 405e 00f0 31f8 041c 0548 4a30 0021 405e 00f0 2af8 8442 05dd 0120 04e0 5000 0003 d005 0003 0020 10bc 02bc 0847
	ldr r0, 3f		@ gPlayerActor
	ldr r0, [r0]
	ldr r0, [r0, #0x20]	@ the lead's state
	ldr r1, 4f
	ldr r2, 5f
	cmp r0, r1
	blo 1f
	cmp r0, r2
	bls 2f
1:	ldr r1, 6f
	ldr r2, 7f
	cmp r0, r1
	blo 8f
	cmp r0, r2
	bhi 8f
2:	movs r0, #1
	bx lr
8:	movs r0, #0
	bx lr
	nop
3:	.word 0x030003CC	@ gPlayerActor
4:	.word Dixie_StateSwim
5:	.word Dixie_StateCrouch
6:	.word Diddy_StateSwim
7:	.word Diddy_StateCrouch

@ site: DixiePartner_StateCarried+0x0A
@ was: .... .... 0028
	bl Room_IsPastSavedCheckpoint
	cmp r0, #0

@ site: DiddyPartner_StateCarried+0x0A
@ was: .... .... 0028
	bl Room_IsPastSavedCheckpoint
	cmp r0, #0
