; Donkey Kong Country 2: the coins that are found once. Kremkoins (the prizes
; of the bonus rooms, and of the bosses), DK coins and golden feathers are kept
; in the save RAM as soon as they are taken, one byte per level; what the first
; game's save file has, it keeps: a clear, every bonus found, the time.
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"

DEF COIN_LEVELS EQU LEVELS ; levels a file has room for
DEF COIN_SEED   EQU $c017

SECTION "DKC2 coins", ROMX, BANK[$8d]

; State_NewGame, in place of NewGame_InitState: a file is begun or gone on with.
; Without a cleared level it is a new one (the menu shows it as empty too).
Dkc2_InitGame::
	rst_farcall NewGame_InitState
	call .file
	ld h, HIGH(sSaveFile0)
	ld c, COIN_LEVELS
	xor a
.any_cleared:
	or [hl]
	inc l
	dec c
	jr nz, .any_cleared
	and $07
	jr z, .clear
	call .file
	ld h, HIGH(sCoins)
	call .is_valid
	jr z, .read
	inc h ; the copy
	call .is_valid
	jr nz, .clear
	ld d, h ; put back: the maps read the record itself
	ld e, l
	dec h
	push hl
	ld bc, $0040
	call CopyBytes
	pop hl
	jr .read

.clear:
	call .file
	ld h, HIGH(sCoins)
	ld c, SAVE_CHECKSUM
	xor a
.fill:
	ld [hli], a
	dec c
	jr nz, .fill
	call .file
	ld h, HIGH(sCoins)
.read:
	; hl = the record: back into the levels' flags, and counted
	ld a, $04
	ldh [rSVBK], a
	ld de, wBonusesFound + 3 ; high byte of the word that a restart leaves alone
	ld c, COIN_LEVELS
.next_level:
	ld a, [hli]
	ld [de], a
	push hl
	ld hl, wKremkoins
	REPT 3
	rrca
	jr nc, :+
	inc [hl]
:
	ENDR
	rrca
	inc l ; wDkCoins
	rrca
	jr nc, :+
	inc [hl]
:
	inc l ; wGoldenFeathers
	rrca
	jr nc, :+
	inc [hl]
:
	pop hl
	ld a, e
	add a, 4
	ld e, a
	dec c
	jr nz, .next_level
	ld a, [hli]
	ld [wBananaCoins], a
	ld a, [wWorld]
	cp LOST_WORLD ; not on the overview: he begins where he went there from
	ret nz
	inc l ; COINS_KIOSK
	ld a, [hl]
	ld [wWorld], a
	add a, MAP_WORLDS - 1
	ld [wMapLocation], a
	ret

; l = the file's place in a page of save RAM
.file:
	ld a, [wSaveFile]
	and $03
	rrca
	rrca
	ld l, a
	ret

; zero flag = the record at hl is whole. Keeps hl
.is_valid:
	push hl
	call Dkc2_CoinChecksum
	ld a, [hli]
	cp e
	jr nz, .checked
	ld a, [hl]
	cp d
.checked:
	pop hl
	ret


; de = checksum of the record at hl, hl = where it is kept
Dkc2_CoinChecksum:
	ld de, COIN_SEED
	ld c, SAVE_CHECKSUM
.next_byte:
	ld a, [hli]
	add a, e
	ld e, a
	adc a, d
	sub e
	ld d, a
	rlca
	ld a, e
	rla ; turned by a bit, so that the order counts
	ld e, a
	rl d
	dec c
	jr nz, .next_byte
	ret


; In place of Save_MarkLevelCleared
Dkc2_MarkLevelCleared::
	push bc
	rst_farcall Save_MarkLevelCleared
	pop bc

; Writes the coins of the level that is played, twice. Keeps bc.
Dkc2_SaveCoins::
	ld a, [wLevel]
	cp COIN_LEVELS
	ret nc
	ld a, [wSaveFile]
	cp 3
	ret nc
	push bc
	rrca
	rrca
	ld c, a ; the file
	ld a, $04
	ldh [rSVBK], a
	ld a, [wLevel]
	add a, a
	add a, a
	add a, 3
	ld l, a
	ld h, HIGH(wBonusesFound)
	ld b, [hl]
	ld a, [wLevel]
	add a, c
	ld l, a
	ld h, HIGH(sCoins)
	ld a, b
	and HIGH(COIN_FLAGS)
	or [hl]
	ld [hl], a
	ld a, c
	add a, COIN_LEVELS
	ld l, a
	ld a, [wBananaCoins]
	ld [hl], a
	call Dkc2_SealCoins.file
	pop bc
	ret

; After a change in the record of the file that is played: its checksum and its copy
Dkc2_SealCoins::
	ld a, [wSaveFile]
	rrca
	rrca
	ld c, a
.file:                                             ; c = the file's place in a page
	ld l, c
	ld h, HIGH(sCoins)
	push bc
	call Dkc2_CoinChecksum
	pop bc
	ld a, e
	ld [hli], a
	ld [hl], d
	ld l, c
	ld b, $40
.copy:
	ld a, [hl]
	inc h
	ld [hli], a
	dec h
	dec b
	jr nz, .copy
	ret


; The file menu's copy: file c to file b, with its coins
Dkc2_CopyFile::
	ld a, c
	rrca
	rrca
	ld e, a
	ld a, b
	rrca
	rrca
	ld l, a
	ld d, HIGH(sSaveFile0)
	call .page
	ld d, HIGH(sCoins)
	call .page
	ld d, HIGH(sCoinsCopy)
.page:
	ld h, d
	push hl
	push de
	ld bc, $0040
	call CopyBytes
	pop de
	pop hl
	ret


; bc = a coin or feather that was taken: its counter comes down from the top of
; the screen (HUD_Items_*, the first game's for its animal tokens). a = ITEM_*
Dkc2_ShowCoins::
	swap a
	or $04
	ld e, a
	ld a, [wHUDFlags]
	and $0b
	or e
	ld [wHUDFlags], a
	ret


SECTION "DKC2 marks on the map", ROMX, BANK[$05]

; WorldMap_UpdateNodeSong, after the name of the place. e = the sprite after its
; last letter (wShadowOAM). A level whose bonuses are all won has an exclamation
; mark behind its name (and the name in red, as in the first game); one whose DK
; coin was found has a coin. The last line stays in the middle.
Dkc2_MarkLevelName::
	call .marks
	ld h, HIGH(wShadowOAM)
	ld l, e
.hide_rest:
	ld a, l
	cp $a0
	ret nc
	ld [hl], $00
	add a, 4
	ld l, a
	jr .hide_rest

.marks:
	ld a, [wMapNodes]
	ld l, a
	ld a, [wMapNodes + 1]
	ld h, a
	ld a, [wMapNode]
	add a, a
	add a, a
	add a, 3
	ld c, a
	ld b, $00
	add hl, bc
	ld a, [hl]
	and $7f
	ld l, a
	ld h, $00
	add hl, hl
	add hl, hl
	ld bc, WorldMapLocations + 2
	add hl, bc
	ld a, [hli]
	and $7f
	cp $01 ; a level
	ret nz
	ld c, [hl]
	ld a, [wSaveFile]
	rrca
	rrca
	add a, c
	ld l, a
	ld h, HIGH(sSaveFile0)
	ld a, [hl]
	and $07
	ret z ; before the first clear nothing is said
	ld b, [hl]
	ld h, HIGH(sCoins)
	ld c, [hl]
	ld h, HIGH(wShadowOAM)
	bit 4, b
	jr z, .no_mark
	ldh a, [hSpriteAttr]
	ld d, a
	ld b, $2e ; "!" (CharTileTable)
	call .append
.no_mark:
	bit 4, c
	ret z
	ld d, $03 ; the map's own sprites, yellow and white
	ld b, MAP_TILE_DKCOIN

; e = the first free sprite; b = tile, d = attributes. Half a letter to the left
; with the line before it.
.append:
	ld l, e
	push bc
	ld a, l
	sub 4
	ld l, a
	ld b, [hl] ; its line
	inc l
	ld c, [hl]
	ld l, e
	ld [hl], b
	inc l
	ld a, c
	add a, 8
	ld [hli], a
	ld a, b
	pop bc
	push bc
	ld [hl], b
	inc l
	ld [hl], d
	ld b, a
	inc l
	ld e, l
	; hl = after the new one: back through the sprites of the line
.back:
	ld a, l
	or a
	jr z, .done
	sub 4
	ld l, a
	ld a, [hl]
	cp b
	jr nz, .done
	inc l
	ld a, [hl]
	sub 4
	ld [hld], a
	jr .back

.done:
	pop bc
	ret
