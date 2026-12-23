@ Kudgel's Kontest never ends if the sixth hit lands while Kudgel is in the air.
@ Hopping and dropping turn on his collision with the floor (+0x6C). Landing or the knock-back turns it off again, but
@ the last hit goes straight to Kudgel_StateLeapOffscreen. His final fall then stops on the floor instead of leaving
@ the arena, so BossLevel_SetDefeated is never called and the falling sound loops.
@ Fix: clear +0x6C on the first frame of the leap. The cmp it replaces was redundant after ands.
@ site: Kudgel_StateLeapOffscreen+0x0E
@ was: 0028 17d0 2c1c 8034 2068 0021
	beq base+0x42
	adds r4, r5, #0
	adds r4, #0x80
	ldr r0, [r4]
	movs r1, #0
	str r1, [r5, #0x6c]
