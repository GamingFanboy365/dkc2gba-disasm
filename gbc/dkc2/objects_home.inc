; DKC2 objects: what has to be in bank 0 (included by src/bank_00.asm)

; Applies the initialiser list hl of a level object that is neither bananas
; nor a group: from bank $FA for DKC2's (state $a0, a = $20 here), else $0E.
; With DKC2_OBJ_MORE: first the one in bank $FA it names, then its own fields,
; which are in the bank wObjMoreBank.
Dkc2_InitLevelObject::
	cp DKC2_OBJ_STATE & $30
	ld a, $0e
	jr nz, .got_bank
	bit 7, h
	ld a, DKC2_OBJ_DATA_BANK
	jr z, .got_bank
	res 7, h
	ld a, [wObjMoreBank]
	ld [rROMB0], a
	ld a, [hli]
	ld e, a
	ld a, [hli]
	push hl
	ld h, a
	ld l, e
	ld a, DKC2_OBJ_DATA_BANK
	ld [rROMB0], a
	call ApplyObjInit
	pop hl
	ld a, [wObjMoreBank]
.got_bank:
	ld [rROMB0], a
	jp InitObject

; In SpawnLevelObjects: a slot for a level object, carry = none to give away.
Dkc2_AllocLevelObject::
	ld a, [wObjectFreeCount]
	cp DKC2_SPARE_SLOTS + 1
	ret c
	jp AllocObject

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
Dkc2_BackToBank:
	pop af
	ld [rROMB0], a
	ret


; A carried or thrown object looks for enemies to hit (as Barrel_Thrown does).
Dkc2_CheckThrownContact::
	ld e, $24
	jr Dkc2_CheckContact

; Kannon's ball looks for walls to break only.
Dkc2_CheckWallContact::
	ld e, WALL_CONTACT
Dkc2_CheckContact:
	ld a, [$4000]
	push af
	ld a, $09
	ld [rROMB0], a
	ld a, e
	call CheckPlayerContact
	jr Dkc2_BackToBank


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
	ld e, a
	ld d, $00
	call GetHitbox ; also knows those of dkc2/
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
