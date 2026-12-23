@ A Kong thrown off the screen with a team-up throw plays the sound of entering a barrel there, but comes back to the
@ lead's shoulders without entering it. Seen in Mainbrace Mayhem.
@ Partner_HandleContacts first decides that a thrown Kong who has left the screen returns to the lead, then still goes
@ through everything that Kong touches. A barrel is remembered as the place to join, with its sound, and then not used.
@ Fix: a Kong who is about to return no longer enters a barrel.
@ site: Partner_HandleContacts+0x24C
@ was: 0028 00d1 b7e0 8220 8000 4044 0460 301c 291c .... .... 0848 0168 f423 5b00 c918 281c 1cc8 1cc1 14c8 14c1 8022 5202 1920 7f21 .... .... 9ee0
	cmp r0, #0
	beq base+0x234		@ next contact
	ldr r0, [sp, #4]	@ returning to the lead?
	cmp r0, #0
	bne base+0x234
	movs r0, #0x82
	lsls r0, r0, #2
	add r0, r8
	str r4, [r0]
	adds r0, r6, #0
	adds r1, r5, #0
	bl Effect_SpawnImpactBetween
	ldr r0, base+0x284	@ =gPlayerData
	ldr r1, [r0]
	adds r1, #0xF4
	adds r1, #0xF4
	ldm r5!, {r2, r3, r4}	@ also moves r5 on to the next contact
	stm r1!, {r2, r3, r4}
	ldm r5!, {r2, r4}
	stm r1!, {r2, r4}
	movs r2, #0x80
	lsls r2, r2, #9
	movs r0, #0x19
	movs r1, #0x7f
	bl PlaySfx
	b base+0x3C4
