@ Swapping Kongs on land while the partner is in the water freezes the level: enemies, items and the water level stop.
@ The swap freezes everything (gActorFreeze) and ends the freeze in its last frame. On the way the lead sinks below the
@ surface, and PlayerKong_UpdateDixie/Diddy then forces the swimming state, so the swap never gets there. That check
@ leaves out the swap that starts under water (Player_IsSwitchingSwim), but not the one that starts on land.
@ Fix: leave out both. The combined check replaces an unused copy of Player_IsInUpdraft.
@ site: Player_IsInUpdraftDup+0x00
@ was: 00b5 0548 0068 016a 0448 8142 02d0 0448 8142
	push {lr}
	bl Player_IsSwitchingSwim
	cmp r0, #0
	bne 1f
	bl Player_IsSwappingKongs
1:	pop {r1}
	bx r1

@ site: PlayerKong_UpdateDixie+0x22
@ was: .... .... 0028
	bl Player_IsInUpdraftDup
	cmp r0, #0

@ site: PlayerKong_UpdateDiddy+0x22
@ was: .... .... 0028
	bl Player_IsInUpdraftDup
	cmp r0, #0
