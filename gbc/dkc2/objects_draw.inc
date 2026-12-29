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
; every 8x8 tile: four steam jets of 14 tiles take a third of a frame. When the
; same picture is drawn again in the same frame, its sprites use the tiles that
; are there already.

; b = tiles to send, c = tile space, hl = the sprite list, de = the layer.
; Leaves b as it is, c = the first tile; on the stack what .finish takes.
Dkc2_SendTiles:
	push hl
	push de
	ld hl, wSentStamp
	ld a, [wFrameCounter]
	cp [hl]
	jr z, .same_frame
	ld [hli], a
	ld [hl], LOW(wSentFrames) ; wSentNext
	xor a
	ld [wSentFrames], a
	ld [wSentFrames + 3], a
	ld [wSentFrames + 6], a
.same_frame:
	ldh a, [hSpriteFrame]
	ld e, a
	ldh a, [hSpriteFrame + 1]
	ld d, a
	ld hl, wSentFrames
.look:
	ld a, [hli]
	cp d
	jr nz, .next
	ld a, [hl]
	cp e
	jr z, .found
.next:
	inc l
	inc l
	ld a, l
	cp LOW(wSentFramesEnd)
	jr nz, .look
	pop de
	pop hl
	ld a, c
	sub b
	ld c, a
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
	push bc
	jp DrawSpriteFrame.tiles_sent

.found:
	inc l
	ld e, [hl]
	xor a
	ld [wSentCount], a ; nothing new to keep
	ld a, e
	pop de
	pop hl
	push bc ; the tile space stays
	ld c, a
	jp DrawSpriteFrame.tiles_sent

; The picture is drawn. b = tiles sent, c = the first
Dkc2_KeepTiles:
	; rHDMA5 is only looked at when something was sent: after a transfer that was
	; stopped, bit 7 is not to be trusted
	ld a, [wSentCount]
	or a
	jr z, .done
.wait:
	ldh a, [rHDMA5]
	rlca
	jr nc, .wait
	; not kept when there was no room for all of them
	ld a, [wSentCount]
	cp b
	jr nz, .done
	ld a, [wSentNext]
	ld l, a
	ld h, HIGH(wSentFrames)
	ldh a, [hSpriteFrame + 1]
	ld [hli], a
	ldh a, [hSpriteFrame]
	ld [hli], a
	ld a, c
	ld [hli], a
	ld a, l
	cp LOW(wSentFramesEnd)
	jr nz, .got_next
	ld a, LOW(wSentFrames)
.got_next:
	ld [wSentNext], a
.done:
	pop bc
	ret

; Nothing of the picture is on the screen: stop sending. (The first game's code,
; but not when nothing is being sent: it would start a transfer.)
Dkc2_CancelTiles:
	ld a, [wSentCount]
	or a
	jr z, .over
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
