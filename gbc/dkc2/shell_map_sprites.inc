; The sprites of the world maps. A place is a record of WorldMapMarkers_*: x + 8 (word), y in the picture, location.

; dy, dx, tile, attributes; $80 ends. The tiles come from shell_maps.py.
WorldMapMetasprites::
	dw 0
	dw .diddy_head, .dixie_head, .kremling_head                     ; level done by Diddy, by Dixie, not done
	dw .cranky_head, .funky_head, .wrinkly_head, .swanky_head       ; $04 + shop type
	dw .diddy_right, .diddy_left, .dixie_right, .dixie_left, .plane_right, .plane_left
	dw .klubba_head, 0, 0, 0, 0, 0                                  ; (the first game's ship)
	dw .flight

.diddy_head:    db -8, -8, $00, $04, 0, 8, $02, $04, $80
.dixie_head:    db -8, -4, $52, $02, 0, -6, $04, $07, 0, 8, $06, $04, $80         ; the beret lies on top
.diddy_right:   db -8, -8, $08, $04, 0, 8, $0a, $04, $80
.diddy_left:    db -8, -8, $0a, $24, 0, 8, $08, $24, $80
.dixie_right:   db -8, -1, $54, $02, 0, -7, $0c, $07, 0, 8, $0e, $04, $80
.dixie_left:    db -8, -7, $54, $22, 0, -1, $0e, $24, 0, 8, $0c, $27, $80
.cranky_head:   db -8, -8, $10, $01, 0, 8, $12, $00, $80
.funky_head:    db -8, -8, $4c, $02, 0, 8, $4e, $02
                db 0, -8, $14, $00, 0, 8, $16, $00, $80
.wrinkly_head:  db -8, 0, $56, $01, 0, -8, $18, $01, 0, 8, $1a, $04, $80          ; so does the hair
.kremling_head: db -8, -8, $1c, $05, 0, 8, $1e, $01, 0, 0, $50, $05, $80
.swanky_head:   db -8, -8, $58, $01, 0, 8, $5a, $01, $80
.klubba_head:   db -8, -8, $5c, $05, 0, 8, $5e, $05, $80
.plane_right:   db -8, -12, $46, $03, 0, 8, $48, $03, 0, 8, $4a, $03, $80
.plane_left:    db -8, -12, $4a, $23, 0, 8, $48, $23, 0, 8, $46, $23, $80
.flight:        db -4, -4, $40, $23, $80

; From UpdateWorldMapSprites: hl = the first sprite's entry. The arrows go first, over the heads.
WorldMap_DrawSprites::
	ld a, [wMapScrollX]                        ; the picture moves together with them
	ldh [hMapSCX], a
	ld a, [wMapScrollY]
	ld [wMapSCY], a
	call WorldMap_DrawArrows
	call WorldMap_DrawKong

; The icons of the places, but for the one that he stands on
	ld c, 0
.next_node:
	ld b, HIGH(wMapNodeState)
	ld a, [bc]
	cp $ff                                     ; the end, even if he should stand there
	ret z
	ld a, [wMapNode]
	cp c
	jr z, .advance
	ld a, [bc]
	or a
	jr z, .advance
	push bc
	ld e, a
	push de
	push hl
	call WorldMap_FindNode
	pop hl
	pop de
	call c, WorldMap_DrawMetasprite
	pop bc
.advance:
	inc c
	jr .next_node

WorldMap_DrawKong:
	ld a, [wMapFlags]
	rlca
	ld e, $0c                                  ; he flies
	jr c, .got_kong
	ld a, [wKongs]
	rrca
	ld e, $08
	jr nc, .got_kong
	ld e, $0a
.got_kong:
	ld a, [wMapKongFlags]
	bit 1, a
	jr z, .got_metasprite
	inc e
.got_metasprite:
	push hl
	ld a, [wMapKongX + 1]
	ld c, a
	ld a, [wMapKongX + 2]
	ld b, a
	ld a, [wMapKongY + 1]
	call WorldMap_FindPoint
	pop hl
	ret nc
	dec b
	; fall through

; Sprite e of WorldMapMetasprites at column c, line b. hl = the entries; there are forty
WorldMap_DrawMetasprite:
	push hl
	ld d, 0
	ld hl, WorldMapMetasprites
	add hl, de
	add hl, de
	ld a, [hli]
	ld d, [hl]
	ld e, a
	pop hl
.next_sprite:
	ld a, [de]
	cp $80
	ret z
	add a, b
	ld b, a
	ld a, l
	cp $a0
	ret nc
	ld a, b
	ld [hli], a
	inc de
	ld a, [de]
	add a, c
	ld [hli], a
	ld c, a
	inc de
	ld a, [de]
	ld [hli], a
	inc de
	ld a, [de]
	ld [hli], a
	inc de
	jr .next_sprite

; The arrows of the ways that lead from the place where the Kong stands
WorldMap_DrawArrows:
	ld a, [wMapNode]
	ld c, a
	ld b, HIGH(wMapNodePaths)
	ld a, [bc]
	or a
	ret z
	ld e, a
	push hl
	push de
	call WorldMap_FindNode
	pop de
	pop hl
	ret nc
	ld a, e
	ld de, WorldMapArrowSprites
.next_way:
	srl a
	push af
	jr nc, .no_way
	ld a, [de]
	add a, b
	ld [hli], a
	inc e
	ld a, [de]
	add a, c
	ld [hli], a
	inc e
	ld a, [de]
	ld [hli], a
	inc e
	ld a, [de]
	ld [hli], a
	inc e
	jr .next

.no_way:
	ld a, e
	add a, 4
	ld e, a
.next:
	pop af
	jr nz, .next_way
	ret

; c = a node. Carry: it is on the screen, as a sprite at column c, line b
WorldMap_FindNode:
	ld b, 0
	ld a, [wMapNodes]
	ld l, a
	ld a, [wMapNodes + 1]
	ld h, a
	add hl, bc
	add hl, bc
	add hl, bc
	add hl, bc
	ld a, [hli]
	ld c, a
	ld a, [hli]
	ld b, a
	ld a, [hl]

; bc, a = x + 8 and y in the picture. The same
WorldMap_FindPoint:
	ld l, a
	ld a, [wMapScrollX]
	ld h, a
	ld a, c
	sub h
	ld c, a
	ld a, b
	sbc a, 0
	jr nz, .away
	ld a, c
	cp 160 + 16
	ret nc
	ld a, [wMapScrollY]
	ld h, a
	ld a, l
	sub h
	jr c, .above
	cp 144 + 8
	ret nc
	add a, 16
	ld b, a
	scf
	ret

.above:                                            ; less than 16 lines: carry again
	add a, 16
	ld b, a
	ret

.away:
	or a
	ret

PUSHS "World map arrows", ROMX, BANK[$05], ALIGN[5]
WorldMapArrowSprites:                              ; up, then clockwise: dy, dx, tile, attributes
	db -16,  -4, $40, $03
	db -12,   4, $42, $03
	db  -4,   8, $44, $03
	db  -4,   8, $42, $43
	db   0,  -4, $40, $43
	db  -4, -12, $42, $63
	db  -4, -16, $44, $23
	db -12, -12, $42, $23
POPS
