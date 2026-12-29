; DKC2 objects: what has to be in bank 0 (included by src/bank_00.asm)

; Applies the initialiser list hl of a level object that is neither bananas
; nor a group: from bank $FA for DKC2's (state $a0, a = $20 here), else $0E.
Dkc2_InitLevelObject::
	cp DKC2_OBJ_STATE & $30
	ld a, DKC2_OBJ_DATA_BANK
	jr z, .got_bank
	ld a, $0e
.got_bank:
	ld [rROMB0], a
	jp InitObject

; In SpawnLevelObjects: a slot for a level object, carry = none to give away.
Dkc2_AllocLevelObject::
	ld a, [wObjectFreeCount]
	cp DKC2_SPARE_SLOTS + 1
	ret c
	jp AllocObject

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

Dkc2_BuildOAM::
	rst_farcall Dkc2_TrimSprites
	call BuildOAM
	rst_farcall Dkc2_DrawBonusCounters
	ret

; The end of DoOAMDMA
Dkc2_CountVBlank::
	ldh [hVBlankDone], a
	push hl
	ld hl, wVBlanks
	inc [hl]
	pop hl
	ret

; hl = where the sprite layers may start in the OAM
Dkc2_GetFirstOAM:
	ld hl, wOAMReserve
	ld l, [hl]
	ld h, HIGH(wShadowOAM)
	ret

; At the start of a level.
Dkc2_SpawnHUD::
	call SpawnHUD
	rst_farcall Dkc2_SpawnRoomThings
	ret

; call Dkc2_FarCall / dw routine / db bank: as rst $00, but the flags the
; routine returns are kept (macro far_call). bc is not touched.
Dkc2_FarCall::
	pop hl
	ld a, [$4000]
	push af
	ld a, [hli]
	ld [wOldFarCallTrampoline + 1], a
	ld a, [hli]
	ld [wOldFarCallTrampoline + 2], a
	ld a, [hli]
	ld [rROMB0], a
	push hl
	call wOldFarCallTrampoline
	pop hl
	pop de
	ld a, d
	ld [rROMB0], a
	jp hl

; Contact with an object of dkc2/ (Dkc2_Touch in bank 9): calls the routine
; in its D2_TOUCH. bc = the object, hContactObject = what touches it (0 = the
; player).
Dkc2_TouchObject::
	field D2_TOUCH
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	ld a, [hl]
	ld [rROMB0], a
	ld h, d
	ld l, e
	call CallHL
	ld a, $09
	ld [rROMB0], a
	ret


; InitObject with a list hl in bank a.
Dkc2_InitFromBank::
	ld d, a
	ld a, [$4000]
	push af
	ld a, d
	ld [rROMB0], a
	call InitObject
	pop af
	ld [rROMB0], a
	ret


; A carried or thrown object looks for enemies to hit (as Barrel_Thrown does).
Dkc2_CheckThrownContact::
	ld a, [$4000]
	push af
	ld a, $09
	ld [rROMB0], a
	ld a, $24
	call CheckPlayerContact
	pop af
	ld [rROMB0], a
	ret


; In place of the start of Barrel_PutDown (bank 9): things of dkc2/ get their
; own handlers.
Dkc2_DropObject::
	ld hl, ObjInit_Barrel_Dropped
	call ApplyObjInit
	field OBJ_KIND
	ld a, [hl]
	cp KIND_THROWABLE
	ret nz
	pop hl ; skips the rest of Barrel_PutDown
	field OBJ_XVEL
	xor a
	ld [hli], a
	ld [hl], a
	set_state Dkc2_Thrown
	ret


; Copies the four bytes of the player's hitbox to hScratch.
Dkc2_GetPlayerHitbox::
	ld a, [$4000]
	push af
	ld a, BANK(Hitboxes)
	ld [rROMB0], a
	ld a, [wPlayer + OBJ_HITBOX]
	ld l, a
	ld h, $00
	add hl, hl
	add hl, hl
	ld de, Hitboxes
	add hl, de
	ld a, [hli]
	ldh [hScratch], a
	ld a, [hli]
	ldh [hScratch + 1], a
	ld a, [hli]
	ldh [hScratch + 2], a
	ld a, [hli]
	ldh [hScratch + 3], a
	pop af
	ld [rROMB0], a
	ret

IF DEF(DKC2_OBJECTS_TEST)
Dkc2_LoadTestObjects::
	ld de, Dkc2_TestObjects
	ld a, BANK(Dkc2_TestObjects)
	ld [rROMB0], a
	jp LoadLevelObjects
ENDC
