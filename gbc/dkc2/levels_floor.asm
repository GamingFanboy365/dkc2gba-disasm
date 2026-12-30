; The rising floor of Castle Crush, and other ground that is only a line: the frozen water of Clapper's Cavern.
;
; dkc2/castle_floor.asm moves the floor and writes its line to wFloorY. Here that line is made the ground, the view is held
; so that most of the screen is above it, and the floor is drawn: it is a picture of its own in the second BG map, and the
; LCD interrupt shows that instead of the room from the floor's line of the screen on. It repeats every 64 pixels, so it
; moves to the sides with the room. Its tiles have the priority, which hides what is behind the floor.
INCLUDE "include/common.inc"
INCLUDE "dkc2/levels.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "build/gen/levels/levels_floor.inc"

DEF FLOOR_MAP_ROWS EQU 8          ; more than are ever seen
DEF FLOOR_SEEN     EQU 29         ; lines of it that are on the screen at least, as on the GBA
DEF FLOOR_FIRST_LINE EQU 4        ; nearer to the top there is no time for the interrupt
DEF ICE_DEPTH      EQU 12         ; who is deeper than that in the water stays below the ice
ASSERT FLOOR_TILES == FLOOR_PLACES

SECTION "DKC2 rising floor", ROMX, BANK[WATER_BANK]

; What an own level has here (snowflakes) is free, and bank 0 is full
Floor_RamCode:
LOAD UNION "DKC2 room RAM code", WRAM0[$c480]
wFloorLCD:
	push af
	ldh a, [rLYC]
	cp WATER_RESET_LINE
	jr nz, .floor
	ldh a, [rLCDC]
	res 3, a
	ldh [rLCDC], a
	; WriteScrollEdges has written the room's position for the next picture, unless the frame before took too long
	ldh a, [hVBlankDone]
	or a
	jr z, .got_scroll
	push hl
	ld hl, wFloorScroll
	ldh a, [rSCY]
	cp [hl]
	jr nz, .is_written
	ld a, [wFloorRoomSCY]
	ldh [rSCY], a
.is_written:
	pop hl
.got_scroll:
	pop af
	jp Water_LCDInterrupt           ; the room's palettes, and the next line for the interrupt

.floor:
	push bc
	push hl
	cpl                             ; the line below is the first of the map
	ld [wFloorScroll], a
	ld b, a
	ldh a, [rSCY]
	ld [wFloorRoomSCY], a
	ld a, $80
	ldh [rBCPS], a
	ld hl, wBGPalettesOut + $40     ; the first palette is that of the top row, the others can wait
	ld c, LOW(rBCPD)
.wait_first:
	ldh a, [rSTAT]
	and $03
	jr nz, .wait_first
	ld a, b
	ldh [rSCY], a
	ldh a, [rLCDC]
	set 3, a
	ldh [rLCDC], a
	ld b, 3
	jr .copy

.next_palette:
	ldh a, [rSTAT]
	and $03
	cp $03
	jr nz, .next_palette
.wait_hblank:
	ldh a, [rSTAT]
	and $03
	jr nz, .wait_hblank
.copy:
	REPT 8
	ld a, [hli]
	ldh [c], a
	ENDR
	dec b
	jr nz, .next_palette
	ld a, WATER_RESET_LINE
	ldh [rLYC], a
	; as Water_LCDInterrupt: on at the start of a line
.wait_line:
	ldh a, [rSTAT]
	and $03
	jr z, .wait_line
	pop hl
	pop bc
	pop af
	reti
wFloorCodeEnd:
ENDL
DEF FLOOR_RAM_CODE_SIZE EQU wFloorCodeEnd - wFloorLCD

DEF wFloorRoomSCY  EQU $c0de ; and what it was above it
DEF wFloorMaxY     EQU $c4fc ; (2 bytes) hCameraMaxY as the room has it
DEF wFloorShownY   EQU $c4fe ; (2 bytes) wFloorY of the frame before. The view and the Kong follow the floor a frame later,
                             ; so it is drawn there; otherwise it would tremble
ASSERT wFloorCodeEnd <= wFloorMaxY


; Water_Tick, when a room with such a floor was loaded. The room's number for the state is set.
Floor_Start::
	ld de, Floor_RamCode
	ld hl, wFloorLCD
	ld bc, FLOOR_RAM_CODE_SIZE
	call CopyBytes
	ldh a, [hCameraY]
	ld [wFloorRoomSCY], a
	ld hl, wFloorMaxY
	ldh a, [hCameraMaxY]
	ld [hli], a
	ldh a, [hCameraMaxY + 1]
	ld [hl], a
	ld a, $7f
	ld [wFloorShownY + 1], a
	ld hl, wWaterY                  ; far below, for all who ask for water
	ld a, $ff
	ld [wWaterNextLine], a
	ld [wWaterLine], a
	ld [hli], a
	ld [hl], $7f
	ret


; Once a frame, after the objects have moved
Floor_Tick::
	ld a, [wWaterOn]
	or a
	jr nz, .is_on
	call Floor_LoadPicture
	ld bc, wFloorLCD
	call Water_StartOwnInterrupt
.is_on:
	ld b, $ff
	ld hl, wFloorY + 1
	ld a, [hld]
	cp $7f
	jr z, .got_line                 ; nobody moves it yet
	ld d, a
	ld e, [hl]
	ld a, 1
	ld [wLineIsGround], a
	; the lowest line for the view: min(the room's, floor + FLOOR_SEEN)
	ld hl, FLOOR_SEEN
	add hl, de
	ld a, [wFloorMaxY]
	sub l
	ld a, [wFloorMaxY + 1]
	sbc a, h
	jr nc, .got_view
	ld hl, wFloorMaxY
	ld a, [hli]
	ld h, [hl]
	ld l, a
.got_view:
	ld a, l
	ldh [hCameraMaxY], a
	ld a, h
	ldh [hCameraMaxY + 1], a
	; its line on the screen
	ldh a, [hCameraY]
	ld l, a
	ldh a, [hCameraY + 1]
	ld h, a
	push de
	ld a, [wFloorShownY]
	sub l
	ld e, a
	ld a, [wFloorShownY + 1]
	sbc a, h
	ld h, a
	ld l, e
	pop de
	ld a, e
	ld [wFloorShownY], a
	ld a, d
	ld [wFloorShownY + 1], a
	ld a, h
	ld e, l
	rlca
	jr c, .at_top
	ld a, h
	or a
	jr nz, .got_line
	ld a, e
	cp 144
	jr nc, .got_line
	ld b, e
	cp FLOOR_FIRST_LINE
	jr nc, .got_line
.at_top:
	ld b, FLOOR_FIRST_LINE
.got_line:
	ld a, b
	ld [wWaterNextLine], a
	inc a
	ret nz
	; not on the screen: the room's position must not look like the floor's by chance
	ldh a, [hCameraY]
	xor $80
	ld [wFloorScroll], a
	ret


; GetTerrainUnderObject for object bc, when wLineIsGround is not 0: if that line is above the ground that was found, it is the
; ground. Keeps bc.
Floor_UnderObject::
	ld a, [wLineIsGround]
	dec a
	jr nz, .ice
	ld hl, wFloorY
	jr .get_line

.ice:
	ld hl, wWaterY
.get_line:
	ld a, [hli]
	ld d, [hl]
	ld e, a
	; An enemy left on a ledge far below the rising floor stays there: in its search for a way out of the floor CollideWithTerrain
	; would look at the ground 250 times a frame, and the game ran at a fifth of its speed
	ld hl, wObjects + OBJ_Y
	add hl, bc
	ld a, [hli]
	sub ICE_DEPTH
	ld l, [hl]
	ld h, a
	jr nc, .no_borrow
	dec l
.no_borrow:
	ld a, h
	sub e
	ld a, l
	sbc a, d
	rlca
	ret nc                          ; deeper
	ld hl, wObjects + OBJ_GROUND_Y
	add hl, bc
	ld a, [hli]
	sub e
	ld a, [hl]
	sbc a, d
	rlca
	ret c                           ; the ground is higher, or solid up to the top
	ld a, d
	ld [hld], a
	ld a, e
	ld [hli], a
	inc hl                          ; OBJ_TERRAIN_A
	and $1f
	ld [hli], a
	xor a
	ld [hl], a                      ; flat
	ret


; The picture, when the room has been drawn and the screen is still black. Its tiles have the last places of VRAM bank 0, which InitWindow keeps free.
Floor_LoadPicture::
	xor a
	ldh [rVBK], a
	ld de, Floor_Tiles
	ld hl, $8800 + (FLOOR_PLACE - $80) * 16
	ld bc, FLOOR_TILES * 16
.next_byte:
	ld a, [de]
	inc de
	call Floor_WriteByte
	dec bc
	ld a, b
	or c
	jr nz, .next_byte
	; the map: 8 cells side by side, four times. Below the last row the planks begin again
	ld hl, $9c00
	ld b, FLOOR_MAP_ROWS
	ld de, Floor_Palettes
.next_row:
	ld c, $20
.next_cell:
	push de
	ld a, c
	dec a
	cpl
	and $07
	add a, e
	ld e, a
	adc a, d
	sub e
	ld d, a
	ld a, $01
	ldh [rVBK], a
	ld a, [de]
	or $80                          ; in front of the sprites
	call Floor_WriteByte
	dec hl
	xor a
	ldh [rVBK], a
	ld a, e
	sub LOW(Floor_Palettes)
	add a, FLOOR_PLACE
	call Floor_WriteByte
	pop de
	dec c
	jr nz, .next_cell
	ld a, e
	add a, 8
	ld e, a
	adc a, d
	sub e
	ld d, a
	ld a, e
	cp LOW(Floor_Palettes.end)
	jr nz, .got_row
	ld de, Floor_Palettes + 8
.got_row:
	dec b
	jr nz, .next_row
	ret                             ; with VRAM bank 0

; a to [hl+] while the picture is on. Keeps bc and de
Floor_WriteByte:
	push af
.wait:
	ldh a, [rSTAT]
	and $02
	jr nz, .wait
	pop af
	ld [hli], a
	ret

Floor_Palettes:
	floor_palettes
.end:
Floor_Tiles:
	INCBIN "build/gen/levels/levels_floor.bin"
