@ Funky's Flights: cargo jumps to the top of the room when a Flitter that has just stolen it is hit (Europe and Japan).
@ FlightsCargo_StartRespawn should remember where the cargo was taken, but stores x and then y in the same field
@ (respawnX), so respawnY stays 0. FlightsCargo_Drop then puts the cargo at (y, 0). The USA version has no such fields
@ and lets the cargo fall from where the Flitter is.
@ Fix: store y in respawnY.
@ site: FlightsCargo_StartRespawn+0x8 (eu jp)
@ was: 4468 2c61
	ldr r4, [r0, #4]
	str r4, [r5, #0x14]
