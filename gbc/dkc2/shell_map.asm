; World maps: pictures and sprites (dkc2/tools/shell_maps.py). Their records are in bank 5 (build/gen/shell/maps.inc).
INCLUDE "include/common.inc"
INCLUDE "dkc2/objects.inc"

SECTION "Shell map tiles 0", ROMX, BANK[$ca], ALIGN[4]
ShellMap0Tiles::
	INCBIN "build/gen/shell/map0.tiles"

SECTION "Shell map tiles 1", ROMX, BANK[$af], ALIGN[4]
ShellMap1Tiles::
	INCBIN "build/gen/shell/map1.tiles"

SECTION "Shell map tiles 2", ROMX, BANK[$ec], ALIGN[4]
ShellMap2Tiles::
	INCBIN "build/gen/shell/map2.tiles"

SECTION "Shell map tiles 3", ROMX, BANK[$ec], ALIGN[4]
ShellMap3Tiles::
	INCBIN "build/gen/shell/map3.tiles"

SECTION "Shell map tiles 4", ROMX, BANK[$ca], ALIGN[4]
ShellMap4Tiles::
	INCBIN "build/gen/shell/map4.tiles"

SECTION "Shell map tiles 5", ROMX, BANK[$cb], ALIGN[4]
ShellMap5Tiles::
	INCBIN "build/gen/shell/map5.tiles"

SECTION "Shell map tiles 6", ROMX, BANK[$cb], ALIGN[4]
ShellMap6Tiles::
	INCBIN "build/gen/shell/map6.tiles"

SECTION "Shell map tiles 7", ROMX, BANK[$4e], ALIGN[4]
ShellMap7Tiles::
	INCBIN "build/gen/shell/map7.tiles"

SECTION "Shell map tiles 8", ROMX, BANK[$4d], ALIGN[4]
ShellMap8Tiles::
	INCBIN "build/gen/shell/map8.tiles"

SECTION "Shell map sprites", ROMX, BANK[$8e], ALIGN[4]
ShellMapObjTiles::
	INCBIN "build/gen/shell/map_obj.tiles"
ShellMapObjPalettes::
	INCBIN "build/gen/shell/map_obj.pal"

; The map in the 32 x 32 tiles of the background: it fits there whole, so that scrolling loads nothing. Bank 5 calls these.
SECTION "Shell map scrolling", ROMX, BANK[$05]

WorldMap_ShowMap::
	call WorldMap_ScrollTarget
	ld a, d
	ld [wMapScrollX], a
	ldh [hMapSCX], a
	ld a, e
	ld [wMapScrollY], a
	ld [wMapSCY], a
	ld a, 1
	ldh [rSVBK], a
	dec a
	ldh [rVBK], a
	ld de, wWRAMX
	call .half
	ld a, 1
	ldh [rVBK], a
	ld de, wWRAMX + 32 * 32
.half:
	ld hl, $1800
	ld c, 32 * 32 / 16 - 1
	jp HDMACopy

; d, e = how far the map is moved when the Kong stands in the middle, as far as its edges let it
WorldMap_ScrollTarget:
	ld a, [wMapKongX + 2]
	ld h, a
	ld a, [wMapKongX + 1]
	ld l, a
	ld bc, -(80 + 8)                           ; 8: a sprite's
	ld a, [wMapScrollMax]
	call .axis
	ld d, a
	ld a, [wMapKongY + 1]
	ld l, a
	ld h, 0
	ld bc, -76
	ld a, [wMapScrollMaxY]
	call .axis
	ld e, a
	ret

; a = hl + bc, at least 0 and at most a
.axis:
	add hl, bc
	ld b, a
	bit 7, h
	ld a, 0
	ret nz
	ld a, h
	or a
	ld a, b
	ret nz
	cp l
	ret c
	ld a, l
	ret

; In a frame: an eighth of the way that is left, 1 to 7 points
WorldMap_Scroll::
	call WorldMap_ScrollTarget
	ld hl, wMapScrollX
	ld a, d
	call .axis
	ld hl, wMapScrollY
	ld a, e
.axis:
	sub [hl]
	ret z
	jr c, .back
	call .step
	add a, [hl]
	ld [hl], a
	ret

.back:
	cpl
	inc a
	call .step
	cpl
	inc a
	add a, [hl]
	ld [hl], a
	ret

.step:
	srl a
	srl a
	srl a
	inc a
	cp 8
	ret c
	ld a, 7
	ret

; A on a place of type 6. e = its argument
WorldMap_ShutPlace::
	inc e
	jr z, .leave
	ld a, $27                                  ; no: it is not open yet
	ld [wSFXQueue + 1], a
	ret

.leave:                                            ; out of the Lost World, to the kiosk that he came through
	ld a, [wSaveFile]
	rrca
	rrca
	add a, COINS_KIOSK
	ld l, a
	ld h, HIGH(sCoins)
	ld a, [hl]
	dec a
	ld b, a
	add a, a
	add a, a
	add a, b
	add a, KLUBBA_PLACE
	ld [wMapLocation], a
	ld de, Flow_FadeToWorldMap
	jp SetFlowPointer

; Before each step on a way: past the PASS signs in it, but for those behind a place that is there: he stays on it
WorldMap_NextStep::
	ld hl, wMapPath
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, [hli]
	cp $fe
	ret nz
	ld a, [wMapNode]
	ld e, a
	ld d, HIGH(wMapNodeState)
	ld a, [de]
	or a
	jr z, .got_step
	ld hl, .end
.got_step:
	ld a, l
	ld [wMapPath], a
	ld a, h
	ld [wMapPath + 1], a
	ret

.end:
	db $ff

; From WorldMap_SetUpMarkers: bc = the first place's location, e = its number. The Lost World's levels are there when they
; were paid for, and stand open in any order; Krocodile Kore when those five are done and K. Rool was beaten.
WorldMap_LostWorld::
	ld a, [bc]
	cp $ff
	jp z, WorldMap_SetUpMarkers.end_list
	or a
	jr z, .away
	cp KLUBBA_PLACE + 5 * (LOST_WORLD - 1)
	jr z, .bridge
	cp LEVELS
	ld d, $04                                  ; Cranky
	jr nc, .there
	cp KORE_LEVEL
	jr nz, .paid
	call .kore
	jr .got_level

.paid:
	sub LOST_LEVELS
	ld d, a
	ld a, [wSaveFile]
	rrca
	rrca
	add a, COINS_PAID
	ld l, a
	ld h, HIGH(sCoins)
	ld a, [hl]
	inc d
.next_bit:
	rrca
	dec d
	jr nz, .next_bit
.got_level:
	jr nc, .away
	ld a, [bc]
	ld l, a
	call WorldMap_GetLevelState
	ld a, [de]
	ld d, a
	jr .there

.away:
	xor a
	ld d, HIGH(wMapNodeState)
	ld [de], a
	ld d, HIGH(wMapNodeExits)
	ld [de], a
	ld d, HIGH(wMapNodePaths)
	ld [de], a
	jr .advance

.bridge:
	ld d, $0e
	call .kore
	ccf
	jr .got_ways

.there:
	or a
.got_ways:                                         ; d = the icon, carry: the second set of ways
	push af
	ld h, d
	ld d, HIGH(wMapNodeState)
	ld a, h
	ld [de], a
	ld a, [bc]
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	pop af
	push af
	jr nc, .got_set
	inc hl
.got_set:
	call WorldMap_GetPathBits
	pop af
	jr nc, .advance
	ld d, HIGH(wMapNodeExits)
	ld a, [de]
	res 6, a                                   ; up leads to Krocodile Kore
	ld [de], a
.advance:
	inc bc
	inc bc
	inc bc
	inc bc
	inc e
	jr WorldMap_LostWorld

; Carry: Krocodile Kore is there. Keeps bc, de
.kore:
	push bc
	ld a, [wSaveFile]
	rrca
	rrca
	ld c, a
	ld a, [wGameModeBit]
	ld b, a
	ld h, HIGH(sSaveFile0)
	ld a, c
	add a, KROOL_LEVEL
	ld l, a
	ld a, [hl]
	ld l, c
	set 5, l
	set 3, l                                   ; LOST_LEVELS
	inc l
	inc l
	inc l
REPT 5
	and [hl]
	inc l
ENDR
	and b
	pop bc
	ret z                                      ; carry is clear
	scf
	ret

; SELECT and the D-pad: look around. a = the keys
WorldMap_LookAround::
	ld b, a
	ld hl, wMapScrollX
	ld a, [wMapScrollMax]
	ld c, a
	bit 5, b                                   ; left, right
	call nz, .back
	bit 4, b
	call nz, .on
	ld hl, wMapScrollY
	ld a, [wMapScrollMaxY]
	ld c, a
	bit 6, b                                   ; up, down
	call nz, .back
	bit 7, b
	ret z
.on:
	ld a, [hl]
	add a, 3
	cp c
	jr c, .got_scroll
	ld a, c
.got_scroll:
	ld [hl], a
	ret

.back:
	ld a, [hl]
	sub 3
	jr nc, .got_scroll
	xor a
	jr .got_scroll

; One bank for these: State_WorldMapInit switches to it once for each
SECTION "Shell map columns", ROMX, BANK[$c9]

; CopyWorldTileMap: de = columns, rows, their tile numbers, their attributes. Row by row to WRAM bank 1, as in VRAM
ShellMap_Unpack::
	ld a, 1
	ldh [rSVBK], a
	ld a, [de]
	inc de
	ld b, a
	ld a, [de]
	inc de
	ld c, a
	ld hl, wWRAMX
	push bc
	call .half
	pop bc
	ld hl, wWRAMX + 32 * 32
.half:
	push bc
	push hl
.next_tile:
	ld a, [de]
	inc de
	ld [hli], a
	dec b
	jr nz, .next_tile
	pop hl
	ld bc, 32
	add hl, bc
	pop bc
	dec c
	jr nz, .half
	ret

ShellMap0Columns::
	INCBIN "build/gen/shell/map0.map"
ShellMap1Columns::
	INCBIN "build/gen/shell/map1.map"
ShellMap2Columns::
	INCBIN "build/gen/shell/map2.map"
ShellMap3Columns::
	INCBIN "build/gen/shell/map3.map"
ShellMap4Columns::
	INCBIN "build/gen/shell/map4.map"
ShellMap5Columns::
	INCBIN "build/gen/shell/map5.map"
ShellMap6Columns::
	INCBIN "build/gen/shell/map6.map"
ShellMap7Columns::
	INCBIN "build/gen/shell/map7.map"
ShellMap8Columns::
	INCBIN "build/gen/shell/map8.map"
ShellMap0Palettes::
	INCBIN "build/gen/shell/map0.pal"
	ds $40
ShellMap1Palettes::
	INCBIN "build/gen/shell/map1.pal"
	ds $40
ShellMap2Palettes::
	INCBIN "build/gen/shell/map2.pal"
	ds $40
ShellMap3Palettes::
	INCBIN "build/gen/shell/map3.pal"
	ds $40
ShellMap4Palettes::
	INCBIN "build/gen/shell/map4.pal"
	ds $40
ShellMap5Palettes::
	INCBIN "build/gen/shell/map5.pal"
	ds $40
ShellMap6Palettes::
	INCBIN "build/gen/shell/map6.pal"
	ds $40
ShellMap7Palettes::
	INCBIN "build/gen/shell/map7.pal"
	ds $40
ShellMap8Palettes::
	INCBIN "build/gen/shell/map8.pal"
	ds $40
