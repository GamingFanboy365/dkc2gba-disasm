@ After landing on a waiting animal from a barrel, the partner can run behind it for over two seconds before getting on.
@ Seen in Pirate Panic: launched from the hidden barrel at the start, down onto Rambi.
@ The animal keeps the speed of the launch, about 7 pixels per frame, and only loses it slowly. The partner comes after it
@ at no more than 5 pixels per frame (..Partner_StateCatchUp), so it falls behind until the animal has slowed down.
@ Fix: 8 pixels per frame. The way is split over x and y in proportion, so the factor in both divisions changes as well.

@ site: DixiePartner_StateCatchUp+0x88
@ was: 00fb ffff
	.word 0xFFFFF800		@ the same to the left or up

@ site: DixiePartner_StateCatchUp+0x8C
@ was: a020 c000
	movs r0, #0x80
	lsls r0, r0, #4		@ 8 pixels per frame to the right or down

@ site: DixiePartner_StateCatchUp+0x9A
@ was: 8100 0918
	lsls r1, r0, #3		@ times 8, not 5
	nop

@ site: DixiePartner_StateCatchUp+0xBA
@ was: 8100 0918
	lsls r1, r0, #3		@ times 8, not 5
	nop

@ site: DixiePartner_StateCatchUp+0xD8
@ was: 00fb ffff
	.word 0xFFFFF800		@ the same to the left or up

@ site: DixiePartner_StateCatchUp+0xDC
@ was: a020 c000
	movs r0, #0x80
	lsls r0, r0, #4		@ 8 pixels per frame to the right or down

@ site: DixiePartner_StateCatchUp+0xEC
@ was: 00fb ffff
	.word 0xFFFFF800		@ the same to the left or up

@ site: DixiePartner_StateCatchUp+0xF0
@ was: a020 c000
	movs r0, #0x80
	lsls r0, r0, #4		@ 8 pixels per frame to the right or down

@ site: DixiePartner_StateCatchUp+0x106
@ was: a020 c000
	movs r0, #0x80
	lsls r0, r0, #4		@ 8 pixels per frame to the right or down

@ site: DiddyPartner_StateCatchUp+0x88
@ was: 00fb ffff
	.word 0xFFFFF800		@ the same to the left or up

@ site: DiddyPartner_StateCatchUp+0x8C
@ was: a020 c000
	movs r0, #0x80
	lsls r0, r0, #4		@ 8 pixels per frame to the right or down

@ site: DiddyPartner_StateCatchUp+0x9A
@ was: 8100 0918
	lsls r1, r0, #3		@ times 8, not 5
	nop

@ site: DiddyPartner_StateCatchUp+0xBA
@ was: 8100 0918
	lsls r1, r0, #3		@ times 8, not 5
	nop

@ site: DiddyPartner_StateCatchUp+0xD8
@ was: 00fb ffff
	.word 0xFFFFF800		@ the same to the left or up

@ site: DiddyPartner_StateCatchUp+0xDC
@ was: a020 c000
	movs r0, #0x80
	lsls r0, r0, #4		@ 8 pixels per frame to the right or down

@ site: DiddyPartner_StateCatchUp+0xEC
@ was: 00fb ffff
	.word 0xFFFFF800		@ the same to the left or up

@ site: DiddyPartner_StateCatchUp+0xF0
@ was: a020 c000
	movs r0, #0x80
	lsls r0, r0, #4		@ 8 pixels per frame to the right or down

@ site: DiddyPartner_StateCatchUp+0x106
@ was: a020 c000
	movs r0, #0x80
	lsls r0, r0, #4		@ 8 pixels per frame to the right or down
