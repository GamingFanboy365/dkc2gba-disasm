@ In Diddy's Dash, a chest carried into the place in Web Woods where Diddy turns into Squitter floats along with him.
@ PlayerKong_EnterAnimalBarrel turns the held object to the new facing direction but leaves it in his hands. The animal
@ barrels and all other changes of this kind call PlayerKong_DropHeldObject.
@ Fix: drop it here too. The code replaced only set its facing direction.
@ site: PlayerKong_EnterAnimalBarrel+0x10A
@ was: 3068 9030 0268 002a 04d0 d068 0221 4942 0840 d060
	ldr r1, [r6]
	adds r0, r1, #0
	adds r0, #0x90
	ldr r0, [r0]
	cmp r0, #0
	beq base+0x11E
	ldr r0, base+0x214	@ =gPlayerActor
	ldr r0, [r0]
	bl PlayerKong_DropHeldObject
