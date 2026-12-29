; Sprites, the part that must be in bank 0 (included by src/bank_00.asm). The first game's code calls these from the places
; where DKC2 differs; everything else in bank 0 stays at its address, because parts of the first game use addresses there
; as plain numbers.

; DrawSpriteFrame: read the header's tile count at hl -> a, b, zero flag. DKC2 frames say themselves how long the entries
; of their sprite list are: bit 7 of the count = three bytes (what bit 4 of the attributes means), bit 6 = two bytes, both
; bits = two bytes and always Diddy's palette, slot 2.
Dkc2_ReadTileCount:
	ld a, [hli]
	bit 6, a
	jr z, .not_two
	ld b, a
	ldh a, [hSpriteAttr]
	res 4, a
	bit 7, b
	jr z, .set_attr
	and $f8
	or $02
	jr .set_attr

.not_two:
	bit 7, a
	jr z, .got_count
	ld b, a
	ldh a, [hSpriteAttr]
	set 4, a
.set_attr:
	ldh [hSpriteAttr], a
	ld a, b
.got_count:
	and $3f
	ld b, a
	ld [wSentCount], a ; dkc2/objects_draw.inc
	ret


; DrawSpriteFrame: a = attributes of a sprite whose list entry has its third byte at hl: that is added to the object's
; attributes, or, if it is $80 + n, the sprite uses palette slot n; $40: the slot in wSecondPalette.
Dkc2_GetSpriteAttr:
	ldh a, [hSpriteAttr]
	bit 7, [hl]
	jp z, DrawSpriteFrame.get_attr
	and $f8
	xor $80 ; the $80 of the byte turns this back
	add a, [hl]
	ret


; AnimateObject: hl = the object's animation script, its bank mapped. Bit 15 of the address stands for the DKC2 script
; bank, otherwise the script is in bank $04.
Dkc2_GetAnimScript:
	ld hl, wObjects + OBJ_ANIM
	add hl, bc
	ld a, [hli]
	ld h, [hl]
	ld l, a
Dkc2_MapAnimBank:
	ld a, $04
	bit 7, h
	jr z, .got_bank
	res 7, h
	ld a, BANK_DKC2_ANIMS
.got_bank:
	ld [rROMB0], a
	ret


; AnimateObject: the way back, hl = position in the script -> d, a = high and low byte for OBJ_ANIM, hl = where they go
Dkc2_GetAnimPosition:
	ld d, h
	ld a, [$4000]
	cp BANK_DKC2_ANIMS
	jr nz, .got_high
	set 7, d
.got_high:
	ld a, l
	ld hl, wObjects + OBJ_ANIM
	ret


; AnimateObject: anim_jump (e = 0) and anim_if_dixie (e = 1), hl = where the new address is
Dkc2_JumpAnim:
	ld a, e
	or a
	jr z, .jump
	ld a, [wKongs]
	rrca
	jr c, .jump
	inc hl
	inc hl
	jp AnimateObject.next_command

.jump:
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call Dkc2_MapAnimBank
	jp AnimateObject.next_command
