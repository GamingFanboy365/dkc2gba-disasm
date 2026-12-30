; Up to eight bananas, one 8x16 sprite each. D2_LIST = the group:
;   db left, top                  taken from the object's position
;   db width, height              of the group with its sprites
;   db x, y ...                   one pair per banana, added to that
;   db $ff
; A banana's position is the top left corner of its sprite. The bananas taken
; are bits of the object's sSpawnGroupCount byte (only DKC1's groups use
; those), so they stay taken when the object leaves the screen.
; In a bonus room that asks for stars these are the stars (dkc2/objects_bonus.asm).
DEF D2_LIST EQU $34

; On the GBA a Kong's box is 30 pixels high, in the first game 20, and it takes bananas 16 pixels above it: the top row of
; stars in Mudhole Marsh's second bonus room is as far up as a thrown partner gets that way.
DEF BANANA_ABOVE EQU 23

{BANANAS}::
	call GetObjectScreenPos_Camera
	field D2_LIST
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld d, $00
	ld a, [hli]
	ld e, a
	ldh a, [hSpriteX]
	sub e
	ldh [hSpriteX], a
	ldh a, [hSpriteX + 1]
	sbc a, d
	ldh [hSpriteX + 1], a
	ld a, [hli]
	ld e, a
	ldh a, [hSpriteY]
	sub e
	ldh [hSpriteY], a
	ldh a, [hSpriteY + 1]
	sbc a, d
	ldh [hSpriteY + 1], a
	; nothing to do for a group that is not on the screen
	ldh a, [hSpriteX + 1]
	or a
	ldh a, [hSpriteX]
	jr z, .right_of_edge
	add a, [hl]
	jr nc, .off
	jr .check_y

.right_of_edge:
	cp $a8
	jr nc, .off
.check_y:
	inc hl
	ldh a, [hSpriteY + 1]
	or a
	ldh a, [hSpriteY]
	jr z, .below_edge
	; Up to 64 pixels above the screen, which is lower than the GBA's, they are not
	; seen but can be taken: a partner is thrown that high.
	cp -64
	jr nc, .on_screen
	add a, [hl]
	jr nc, .off
	jr .on_screen

.below_edge:
	cp $a0
	jr c, .on_screen
.off:
	call DespawnIfOutOfRange
	jp NextObject

.on_screen:
	inc hl
	push hl
	push bc
	call Dkc2_GetPlayerHitbox ; hScratch: half width, half height, x, y
	pop bc
	; the partner takes them too, on the shoulders and thrown (GBA: Bananas_Draw
	; has a box for each; here they take turns)
	ld hl, wPlayer + OBJ_X
	ld a, [wFrameCounter]
	rrca
	jr nc, .got_kong
	ld a, [wKongTeam]
	cp TEAM_ON
	jr z, .partner
	cp TEAM_THROWN
	jr nz, .got_kong
.partner:
	ld a, [wKongPartner]
	ld e, a
	ld a, [wKongPartner + 1]
	ld d, a
	ld hl, wObjects + OBJ_X
	add hl, de
.got_kong:
	ld a, [hl]
	ldh [hTempX2], a
	ld de, OBJ_Y - OBJ_X
	add hl, de
	ld a, [hl]
	ldh [hScratch2], a
	; box around the player in OAM coordinates, for the sprites' corners
	ldh a, [hScratch]
	add a, 8 + 4          ; a banana is touched from 8 px outside the box
	ld e, a
	ldh a, [hCameraX]
	add a, e
	ld d, a               ; camera + half width
	ldh a, [hTempX2]
	add a, 8
	sub d
	ldh [hTempX2], a      ; left edge
	ld a, e
	add a, e
	ldh [hTempX2 + 1], a  ; width
	ldh a, [hScratch + 1]
	add a, 6 + 2
	ld e, a
	ldh a, [hCameraY]
	add a, e
	ld d, a
	ldh a, [hScratch + 3]
	ld hl, hScratch2
	add a, [hl]
	add a, 16 - 8 + 2 - BANANA_ABOVE
	sub d
	ldh [hScratch2], a    ; top edge
	ld a, e
	add a, e
	add a, BANANA_ABOVE
	ldh [hScratch2 + 1], a ; height
	pop hl
	push bc
	ld d, h
	ld e, l
	field OBJ_SPAWN_INDEX
	ld l, [hl]
	ld h, HIGH(sSpawnGroupCount)
	ld c, [hl]            ; bananas taken
	ld a, $01
	ldh [hSpriteAttr], a  ; bit of the banana at hand
	; de = pairs, c = taken
.next_banana:
	ld a, [de]
	inc de
	cp $ff
	jr z, .finish
	ld b, a
	ldh a, [hSpriteAttr]
	and c
	jr nz, .skip
	ldh a, [hSpriteX]
	add a, b
	ld b, a
	ldh a, [hSpriteX + 1]
	adc a, $00
	jr nz, .skip
	ld a, b
	cp $a8
	jr nc, .skip
	ld a, [de]
	ld h, a
	ldh a, [hSpriteY]
	add a, h
	ld h, a
	ldh a, [hSpriteY + 1]
	adc a, $00
	ld a, h
	ldh [hTempY], a
	jr nz, .above
	cp $a0
	jr nc, .skip
	ldh a, [hSpriteLayerFill]
	bit 7, a
	jr nz, .drawn         ; no room for more sprites
	ld l, a
	ld a, h
	ld h, HIGH(wSpriteLayer0)
	ld [hli], a
	ld [hl], b
	inc l
	ld a, [wBonusStars]   ; 0 or $08: tile $78, or $74 of the other bank
	srl a
	cpl
	add a, $79
	ld [hli], a
	ld a, [wBonusStars]
	ld [hli], a
	ld a, l
	ldh [hSpriteLayerFill], a
	jr .drawn

.above:
	cp -64
	jr c, .skip
.drawn:
	ldh a, [hTempX2]
	ld l, a
	ld a, b
	sub l
	ld l, a
	ldh a, [hTempX2 + 1]
	cp l
	jr c, .skip
	ldh a, [hScratch2]
	ld l, a
	ldh a, [hTempY]
	sub l
	ld l, a
	ldh a, [hScratch2 + 1]
	cp l
	jr c, .skip
	ldh a, [hObjectRunMask]
	rrca
	jr c, .collect        ; not while the player is hurt or leaving
.skip:
	inc de
	ldh a, [hSpriteAttr]
	add a, a
	ldh [hSpriteAttr], a
	jr nz, .next_banana
.finish:
	ld a, [de]            ; mask of the group with every banana taken, after $ff
	ld d, c
	pop bc
	cp d
	jr z, .all_taken
	field OBJ_SPAWN_INDEX
	ld l, [hl]
	ld h, HIGH(sSpawnGroupCount)
	ld [hl], d
	call DespawnIfOutOfRange
	jp NextObject

.all_taken:
	call DeleteObjectForGood
	jp NextObject

.collect:
	ldh a, [hSpriteAttr]
	or c
	ld c, a
	; where enemies are to be beaten, bananas are just bananas
	ld a, [wBonusStars]
	or a
	jr z, .counted
	ld hl, wBonusLeft
	ld a, [hl]
	or a
	jr z, .counted
	dec [hl]
.counted:
	ld a, $08
	ld [wSFXQueue + 1], a
	ld a, [wBonusStars]
	or a
	jr nz, .skip          ; a star is only counted here
	push bc
	push de
	; world position of the middle of the sprite
	ldh a, [hCameraX]
	sub 4
	ld l, a
	ldh a, [hCameraX + 1]
	sbc a, $00
	ld h, a
	ld a, b
	add a, l
	ldh [hTempX], a
	ld a, h
	adc a, $00
	ldh [hTempX + 1], a
	ldh a, [hTempY]
	ld b, a
	ldh a, [hCameraY]
	sub 8
	ld l, a
	ldh a, [hCameraY + 1]
	sbc a, $00
	ld h, a
	ld a, b
	add a, l
	ldh [hTempY], a
	ld a, h
	adc a, $00
	ldh [hTempY + 1], a
	rst_farcall SpawnCollectedBanana
	pop de
	pop bc
	jr .skip
