; Bank 0, called from DrawObject and DrawSpriteFrame (included by
; src/bank_00.asm).

; In DrawObject: leaves it when the object is far off the screen. DKC2's rooms
; have more objects above and below the screen, and each costs time and tiles.
Dkc2_GetScreenPos:
	call GetObjectScreenPos
	ldh a, [hSpriteX]
	add a, 40
	ld l, a
	ldh a, [hSpriteX + 1]
	adc a, 0
	jr nz, .off
	ld a, l
	cp 40 + 168 + 40
	jr nc, .off
	ldh a, [hSpriteY]
	add a, 24
	ld l, a
	ldh a, [hSpriteY + 1]
	adc a, 0
	jr nz, .off
	ld a, l
	cp 24 + 160 + 64 ; the picture is above the position
	ret c
.off:
	pop hl
	jp DrawObject.restore_bank

; Each picture sends its tiles to VRAM, and that takes one line of the screen for
; every 8x8 tile: four steam jets of 14 tiles take a third of a frame. So nothing
; is sent again that is there already: a picture that was drawn before in the same
; frame, or one that this VRAM bank got at the same place two frames ago, when it
; had its turn last. Each bank has a list of what it got (SENT_TILES, four bytes:
; wFrameCounter then, the frame's address, the first tile).

; b = tiles to send, c = tile space, hl = the sprite list, de = the layer.
; Leaves b as it is, c = the first tile; on the stack what .finish takes.
Dkc2_SendTiles:
	push hl
	push de
	ld a, [wFrameCounter]
	ld d, a
	ld hl, wSentStamp
	cp [hl]
	jr z, .same_frame
	ld [hli], a
	ld [hl], LOW(SENT_TILES) ; wSentNext
	; what is older counts only while a level goes on
	inc l
	dec a
	cp [hl] ; wSentLevel
	jr nz, .set_old
	dec a
	ld d, a
.set_old:
	inc l
	ld [hl], d ; wSentOld
.same_frame:
	call Dkc2_GetSentTiles
	ld a, [wSentNext]
	ld e, a
	ldh a, [hSpriteFrame]
	ld d, a
.look:
	ld a, l
	cp e
	jr z, .not_yet
	inc l
	ld a, [hli]
	cp d
	jr nz, .next
	ldh a, [hSpriteFrame + 1]
	cp [hl]
	jr z, .found
.next:
	inc l
	inc l
	jr .look

.found:
	inc l
	ld a, [hl]
	pop de
	pop hl
	push bc ; the tile space stays
	ld c, a
	xor a
	ld [wSentCount], a ; nothing new to keep
	jr .nothing_sent

.not_yet: ; hl = its place in the list
	ld a, c
	sub b
	ld c, a
	ld a, [wSentOld]
	cp [hl]
	jr nz, .send
	inc l
	ld a, [hli]
	cp d
	jr nz, .send
	ldh a, [hSpriteFrame + 1]
	cp [hl]
	jr nz, .send
	inc l
	ld a, [hl]
	cp c
.send:
	pop de
	pop hl
	push bc
	ld a, 0
	jr z, .nothing_sent
	ld a, c
	swap a
	and $e0
	ldh [rHDMA4], a
	ld a, c
	swap a
	and $07
	ldh [rHDMA3], a
	ld a, b
	dec a
	or $80
	ldh [rHDMA5], a
.nothing_sent: ; a = 0
	ld [wSentSending], a
	jp DrawSpriteFrame.tiles_sent

; The picture is drawn. b = tiles sent, c = the first
Dkc2_KeepTiles:
	; rHDMA5 is only looked at when something was sent: after a transfer that was
	; stopped, bit 7 is not to be trusted
	ld a, [wSentSending]
	or a
	jr z, .waited
.wait:
	ldh a, [rHDMA5]
	rlca
	jr nc, .wait
.waited:
	; not kept when there was no room for all of them
	ld a, [wSentCount]
	cp b
	jr nz, .done
	call Dkc2_GetSentTiles
	ld a, [wSentNext]
	or a
	jr z, .done ; full
	ld l, a
	ld a, [wFrameCounter]
	ld [hli], a
	ldh a, [hSpriteFrame]
	ld [hli], a
	ldh a, [hSpriteFrame + 1]
	ld [hli], a
	ld [hl], c
	inc l
	ld a, l
	ld [wSentNext], a
.done:
	pop bc
	ret

; hl = the list of the VRAM bank that has its turn
Dkc2_GetSentTiles:
	ldh a, [hSpriteBufferPhase]
	and $01
	add a, HIGH(SENT_TILES)
	ld h, a
	ld l, LOW(SENT_TILES)
	ret

; Nothing of the picture is on the screen: stop sending. (The first game's code,
; but not when nothing is being sent: it would start a transfer.)
Dkc2_CancelTiles:
	ld a, [wSentSending]
	or a
	jr z, .over
	; it has written over tiles of the pictures after it
	ld a, [wFrameCounter]
	ld [wSentOld], a
.wait:
	ldh a, [rSTAT]
	and $02
	jr nz, .wait
	ldh a, [rHDMA5]
	rlca
	jr c, .over
	xor a
	ldh [rHDMA5], a
.over:
	pop bc
	ret

; For the pause: its picture takes tiles of the others
Dkc2_ClearOAMForPause:
	call ClearOAM
; What is in VRAM is not known any more
Dkc2_ForgetTiles::
	ld hl, SENT_TILES
	xor a
.clear:
	ld [hli], a
	cp l
	jr nz, .clear
	ld l, LOW(SENT_TILES)
	bit 0, h
	jr nz, .clear
	ld hl, wSentStamp
	dec [hl]
	ret
