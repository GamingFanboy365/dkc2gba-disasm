@ Funky only lent the Gyrocopter to those who had finished Aerial Loop, or who had met him in a later world. Now it can
@ be used as soon as Krow is beaten: that is when there is a second world to fly to. Aerial Loop stays a mission like
@ the others, with its Hero Coin, and still comes before the missions of the later worlds.
@ PauseMenu_Draw offers it if the second world is open instead of asking for the flags of Aerial Loop (0xA2) and of the
@ talk in a later world (0xA9). FREEDOM opens all worlds, so the Gyrocopter comes with it.
@ Cranky tells of it after Krow, and Funky no longer makes it a reward. What he says about his missions stays. The texts
@ are in packed groups, so the new pages are plain text in the ROM, and the text box goes on with them after a page of
@ the old text:
@   68 (Cranky after Krow)        after its 3 pages: 3 new ones
@   648 (Funky's first greeting)  after page 3: 2 new ones instead of the last 2 (lending a copter to a proven pilot)
@   662 (Aerial Loop finished)    after page 1: without pages 2 and 3 (the copter may be used now)
@   657 (greeting in a later      all new: the training mission still comes before the special ones. The old one lends
@       world, no Aerial Loop)    the copter there and then, or in Italian and Japanese only after the training
@ For this a text box remembers its text id (+0x34) and the number of pages shown (+0x36), so it is 4 bytes larger. The
@ Japanese ids are 1 or 2 higher. The new code and texts replace functions nothing refers to.
@ In a text, / is a new line and | a new page.

@ site: PauseMenu_Draw+0x536 (us eu)
@ was: a220 .... .... 0028 06d1 a920 .... .... 07ac 08ad 0028
	movs r0, #1		@ the second world
	bl WorldTable_IsAreaUnlocked
	cmp r0, #0
	bne base+0x54E
	nop
	nop
	nop
	add r4, sp, #0x1C
	add r5, sp, #0x20
	cmp r0, #0

@ site: PauseMenu_Draw+0x516 (jp)
@ was: a220 .... .... 0028 06d1 a920 .... .... 07ac 08ad 0028
	movs r0, #1		@ the second world
	bl WorldTable_IsAreaUnlocked
	cmp r0, #0
	bne base+0x52E
	nop
	nop
	nop
	add r4, sp, #0x1C
	add r5, sp, #0x20
	cmp r0, #0

@ site: TextBox_CreateFromId+0x0E
@ was: 3420
	movs r0, #0x38

@ site: TextBox_CreateFromId+0x1C
@ was: .... ....
	bl Credits_DrawLine

@ site: TextBox_CreateFromId+0x40
@ was: 0020 e062
	str r5, [r4, #0x34]	@ text id, no page shown yet (the sprite is 0 already)
	nop

@ site: TextBox_Create+0x10 (us eu)
@ was: 3420
	movs r0, #0x38

@ site: TextBox_Create+0x0E (jp)
@ was: 3420
	movs r0, #0x38

@ site: TextBox_Update+0xDA (us)
@ was: a86a 296a .... ....
	adds r0, r5, #0
	nop
	bl Effect_SpawnSplinters

@ site: TextBox_NextPage+0x10 (eu jp)
@ was: a06a 216a .... ....
	adds r0, r4, #0
	nop
	bl Effect_SpawnSplinters

@ site: WindowFx_BuildLines+0x00 (us)
@ was: unused
gFixCranky0:
	.text8 "Oh, and another thing! That/layabout Funky has parked a/yellow whirlybird out there."
	.text8 "|On the map, press START,/then R, and pick Gyrocopter."
	.text8 "|Bah! In my day we walked/everywhere, and in only/four shades of grey!$"
gFixFunky0:
	.text8 "I know! You fly a few jobs/for me, and I'll make it/worth your while."
	.text8 "|So hop in the barrel, man!/The skies are waitin'!$"
gFixLater0:
	.text8 "Hey, guys! My copter's fine for/gettin' around, but my special/missions are for real pilots."
	.text8 "|Finish the training mission on/Gangplank Galleon first,/then come back and see me!$"

@ site: WindowFx_BuildLines+0x00 (eu)
@ was: unused
gFixCranky0:
	.text8 "Oh, and another thing! That/layabout Funky has parked a/yellow whirlybird out there."
	.text8 "|On the map, press START,/then R, and pick Gyrocopter."
	.text8 "|Bah! In my day we walked/everywhere, and in only/four shades of grey!$"
gFixFunky0:
	.text8 "I know! You fly a few jobs/for me, and I'll make it/worth your while."
	.text8 "|So hop in the barrel, man!/The skies are waitin'!$"
gFixCranky1:
	.text8 "Ah, autre chose ! Ce fainéant/de Funky a garé dehors/un engin jaune à hélice."
	.text8 "|Sur la carte, appuie sur/START, puis sur R, et/choisis Gyrocoptère."
	.text8 "|Pfff ! De mon temps, on allait/partout à pied, et en quatre/nuances de gris !$"
gFixFunky1:
	.text8 "non ? J'ai trouvé ! Vous volez/en mission pour moi, et vous/serez bien récompensés."
	.text8 "|Allez, dans le baril, les/gars ! Le ciel est à vous !$"

@ site: DialogBox_CreateNoFrame+0x00 (eu)
@ was: unused
gFixCranky2:
	.text8 "Ach, noch was! Funky, dieser/Faulpelz, hat da draußen einen/gelben Hubschrauber geparkt."
	.text8 "|Drücke auf der Karte START,/dann R, und wähle Helikopter."
	.text8 "|Pah! Zu meiner Zeit ging man/überall zu Fuß hin, und das/in nur vier Graustufen!$"
gFixFunky2:
	.text8 "Ich hab's! Du fliegst ein/paar Einsätze für mich, und/es soll dein Schaden/nicht sein."
	.text8 "|Also rein ins Fass!/Der Himmel wartet!$"
gFixLater2:
	.text8 "Heh! Mit dem Helikopter kommst/du überallhin, aber meine/Spezialaufträge sind für Profis."
	.text8 "|Meistere erst die/Trainingsmission für/Galionsplanken!$"

@ site: FlightsScoreFly_Init+0x00 (eu)
@ was: unused
gFixCranky3:
	.text8 "Ah, un’altra cosa! Quel/pigrone di Funky ha lasciato/fuori un coso giallo a elica."
	.text8 "|Sulla mappa, premi START,/poi R, e scegli Girocottero."
	.text8 "|Bah! Ai miei tempi si andava/dappertutto a piedi, e in/soli quattro toni di grigio!$"
gFixFunky3:
	.text8 "Ci sono! Chi vola in missione/per Funky riceverà una/bella ricompensa."
	.text8 "|Forza, tutti nel barile!/Il cielo aspetta!$"
gFixLater3:
	.text8 "Ehi! L’elicottero va bene per/girare l’isola, ma le missioni/speciali sono per veri piloti."
	.text8 "|Prima bisogna completare/l’addestramento a/Plancia del Galeone!$"

@ site: Terrain_FindSegmentRight+0x00 (eu)
@ was: unused
gFixCranky4:
	.text8 "¡Ah, otra cosa! Ese vago de/Funky ha aparcado ahí fuera/un trasto amarillo con hélice."
	.text8 "|En el mapa, pulsa START,/luego R, y elige Girocóptero."
	.text8 "|¡Bah! En mis tiempos íbamos/a pie a todas partes, ¡y en/sólo cuatro tonos de gris!$"

@ site: BgLayer_Copy+0x00 (eu)
@ was: unused
gFixFunky4:
	.text8 "¡Ya sé! Tú vuelas en unas/misiones para mí, y yo te/recompensaré bien."
	.text8 "|¡Venga, tío, al barril!/¡El cielo te espera!$"
gFixLater4:
	.text8 "¡Eh, colega! El Girocóptero es/para moverse por la isla, pero/mis misiones son para pilotos."
	.text8 "|Termina antes la misión/de entrenamiento de/Galeón Plancha.$"

@ site: AllocLargest+0x00 (eu)
@ was: unused
gFixLater0:
	.text8 "Hey, guys! My copter's fine for/gettin' around, but my special/missions are for real pilots."
	.text8 "|Finish the training mission on/Gangplank Galleon first,/then come back and see me!$"

@ site: PathFollower_StepToNext+0x00 (eu)
@ was: unused
gFixLater1:
	.text8 "Hé, les mecs ! L'hélico, c'est/pour se balader. Mes missions/spéciales, c'est autre chose !"
	.text8 "|Finissez d'abord la mission/d'entraînement sur le Galion/de la galère, et revenez !$"

@ site: WindowFx_BuildLines+0x00 (jp)
@ was: unused
gFixCranky0:
	.text16 "おっと、もうひとつ！ あのナマケモノの/ファンキ～が、そとに きいろいヘリを/とめておったぞ。"
	.text16 "|マップがめんで「スタ～ト」、/つぎに Rボタンをおして/ヘリをえらぶのじゃ。"
	.text16 "|ふん！ ワシのわかいころは どこへでも/あるいていったもんじゃ。/それも しろくろの がめんでな！$"
gFixFunky0:
	.text16 "オレのミッション、ユ～がとんでくれたら/グッドなごほうび あげちゃうゼ！"
	.text16 "|OK！ タルにとびこんで/おおぞらへ レッツゴ～！$"
gFixLater0:
	.text16 "ハロ～、ハゥワユ～？ ヘリで しまを/まわるのは OK。でも オレのミッションは/プロのパイロットようだゼ！"
	.text16 "|まずは かいぞくせん「バッドクル～ル」で/ミッションを クリアしてくれよなっ！$"

@ GetText for a text box: r0 = text id, r1 = where its flags go.
@ site: Credits_DrawLine+0x00 (us eu)
@ was: unused
	push {r4, lr}
	adds r4, r0, #0
	bl GetText
	ldr r1, 2f
	cmp r4, r1
	bne 1f
	ldr r1, 2f+4
	ldrb r1, [r1]
	lsls r1, r1, #2
	ldr r0, 2f+8
	ldr r0, [r0, r1]	@ Funky's greeting in a later world
1:	pop {r4, pc}
	.balign 4
2:	.word 657, 0x03000288, 3f	@ gLanguage
3:	.word gFixLater0
	.texts gFixLater1, gFixLater2, gFixLater3, gFixLater4

@ site: Credits_DrawLine+0x00 (jp)
@ was: unused
	push {r4, lr}
	adds r4, r0, #0
	bl GetText
	ldr r1, 2f
	cmp r4, r1
	bne 1f
	ldr r1, 2f+4
	ldrb r1, [r1]
	lsls r1, r1, #2
	ldr r0, 2f+8
	ldr r0, [r0, r1]	@ Funky's greeting in a later world
1:	pop {r4, pc}
	.balign 4
2:	.word 659, 0x03000288, 3f	@ gLanguage
3:	.word gFixLater0
	.texts gFixLater1, gFixLater2, gFixLater3, gFixLater4

@ The text box in r0 has shown a page: returns 1 if that was the last one. TextBox.text is at the end of the page.
@ site: Effect_SpawnSplinters+0x00 (us eu)
@ was: unused
	push {r4, r5, lr}
	adds r4, r0, #0
	ldrh r1, [r4, #0x34]	@ text id
	ldrh r5, [r4, #0x36]	@ pages shown
	adds r5, #1
	strh r5, [r4, #0x36]
	ldr r2, 6f
	cmp r1, r2
	bne 2f
	cmp r5, #1
	bne 5f
	movs r3, #2		@ Aerial Loop finished: pass over two pages
	ldr r0, [r4, #0x28]
1:	adds r0, #1
	ldrb r1, [r0]
	cmp r1, #0xC
	bne 1b
	subs r3, #1
	bne 1b
	str r0, [r4, #0x28]
	b 5f
2:	cmp r5, #3
	bne 5f
	ldr r3, 7f
	cmp r1, #68		@ Cranky after Krow
	beq 3f
	ldr r2, 6f+4
	cmp r1, r2
	bne 5f
	adds r3, #4		@ Funky's first greeting
3:	ldr r0, 6f+8
	ldrb r0, [r0]
	lsls r0, r0, #3
	ldr r0, [r3, r0]
	subs r0, #1		@ the caller goes on behind the end of the page
	str r0, [r4, #0x28]
	movs r0, #0
	b 4f
5:	ldr r0, [r4, #0x28]
	ldr r1, [r4, #0x20]
	bl Text_AtEnd
4:	pop {r4, r5, pc}
	.balign 4
6:	.word 662, 648, 0x03000288	@ gLanguage
7:	.word 8f
8:	.word gFixCranky0, gFixFunky0
	.texts gFixCranky1, gFixFunky1, gFixCranky2, gFixFunky2, gFixCranky3, gFixFunky3, gFixCranky4, gFixFunky4

@ site: Effect_SpawnSplinters+0x00 (jp)
@ was: unused
	push {r4, r5, lr}
	adds r4, r0, #0
	ldrh r1, [r4, #0x34]	@ text id
	ldrh r5, [r4, #0x36]	@ pages shown
	adds r5, #1
	strh r5, [r4, #0x36]
	ldr r2, 6f
	cmp r1, r2
	bne 2f
	cmp r5, #1
	bne 5f
	movs r3, #2		@ Aerial Loop finished: pass over two pages
	ldr r0, [r4, #0x28]
	ldr r2, 6f+4		@ 0xFFFE, the end of a page
1:	adds r0, #2
	ldrh r1, [r0]
	cmp r1, r2
	bne 1b
	subs r3, #1
	bne 1b
	str r0, [r4, #0x28]
	b 5f
2:	cmp r5, #3
	bne 5f
	ldr r3, 6f+0x0C
	cmp r1, #69		@ Cranky after Krow
	beq 3f
	ldr r2, 6f+8
	cmp r1, r2
	bne 5f
	ldr r3, 6f+0x10		@ Funky's first greeting
3:	subs r3, #2		@ the caller goes on behind the end of the page
	str r3, [r4, #0x28]
	movs r0, #0
	b 4f
5:	ldr r0, [r4, #0x28]
	ldr r1, [r4, #0x20]
	bl Text_AtEnd
4:	pop {r4, r5, pc}
	.balign 4
6:	.word 664, 0xFFFE, 650
	.word gFixCranky0, gFixFunky0
