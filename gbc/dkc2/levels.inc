; Levels made from DKC2's rooms: RAM and constants (docs/levels.md).
IF !DEF(DKC2_LEVELS_INC)
DEF DKC2_LEVELS_INC EQU 1

; Level table, entrances, descriptors, map headers and camera regions are all in this bank (levels_data.asm).
; In the first game they are in banks $04, $80 and $06.
DEF LEVEL_DATA_BANK    EQU $cc
DEF LEVEL_PALETTE_BANK EQU $eb
DEF CAMERA_REGION_BANK EQU LEVEL_DATA_BANK
DEF LEVEL_TABLE        EQUS "DKC2_LevelTable"

; LEVELS_8MIB: a room's tiles, blocks, terrain and packed map may lie in banks $100-$1ff (docs/levels.md, ROM). Bit 8 of the
; bank is set only by the routines in bank 0 that read these, and is 0 again when they end. No other code has to know of it,
; and no interrupt of a level maps a bank.
INCLUDE "build/gen/levels_config.inc"

; Maps the room's half of the ROM; changes a
MACRO level_half
IF DEF(LEVELS_8MIB)
	ld a, [wLevelHalf]
	ld [rROMB1], a
ENDC
ENDM

; Back to banks $00-$ff; a = 0
MACRO low_half
IF DEF(LEVELS_8MIB)
	xor a
	ld [rROMB1], a
ENDC
ENDM

DEF wLevelHalf     EQU $c37b ; 1 = the room is in banks $100-$1ff

; The part of the map that is loaded: a window of 24x21 tiles around the screen. Every tile in it has its own place in
; VRAM, so a room may use up to 4095 tiles.
DEF WINDOW_W EQU 24
DEF WINDOW_H EQU 21

; What the engine kept in wMapColumnBuffer and wMapRowBuffer ($c380-$c3ff) is replaced by:
DEF wEdgeColumn    EQU $c380 ; (42 bytes) tile and attribute of each cell of the column to write in VBlank
DEF wMapWidth      EQU $c3aa ; (2 bytes) blocks across the map
DEF wEdgeRow       EQU $c3ac ; (48 bytes) the same for the row
DEF wEdgeColumnX   EQU $c3dc ; BG map column to write, $ff = none
DEF wEdgeColumnY   EQU $c3dd ; BG map row it starts at
DEF wEdgeRowX      EQU $c3de ; BG map column the row starts at
DEF wEdgeRowY      EQU $c3df ; BG map row to write, $ff = none
DEF wWindowX       EQU $c3e0 ; (2 bytes) first tile column of the window
DEF wWindowY       EQU $c3e2 ; (2 bytes) first tile row
DEF wWalkX         EQU $c3e4 ; (2 bytes) WalkCells: next cell
DEF wWalkY         EQU $c3e6 ; (2 bytes)
DEF wWalkStep      EQU $c3e8 ; 2 = to the right, 4 = down
DEF wQuarterCell   EQU $c3e9 ; WalkCells: the cell in the quarter, 2 * bit 0 of x + 4 * bit 0 of y
DEF wWalkCount     EQU $c3ea ; cells left
DEF wWalkRelease   EQU $c3eb ; 0 = take tiles into VRAM, 1 = let them go
DEF wEdgePointer   EQU $c3ec ; low byte of where the next cell goes (page $c3)
DEF wRoomTileBank  EQU $c3ed ; first ROM bank of the room's tiles
DEF wRoomTileBase  EQU $c3ee ; (2 bytes) the room's tile 0, counted from the start of that bank (0-1023)
DEF wFreeHead      EQU $c3f0 ; (2 bytes) per VRAM bank: next entry to take from wFreeTiles
DEF wFreeTail      EQU $c3f2 ; (2 bytes) next entry to fill
DEF wUploadHead    EQU $c3f4 ; (2 bytes) the same for wUploads
DEF wUploadTail    EQU $c3f6 ; (2 bytes)
DEF wWalkCell      EQU $c3f8 ; (4 bytes) SetMapCell: tile position of the block, x and y
DEF wPatchBlock    EQU $c3fc ; (2 bytes) SetMapCell: new block
DEF wRoomWater     EQU $c3fe ; (2 bytes) the room's table of water heights (WATER_BANK), 0 = no water with a surface

; Water with a surface (levels_water.asm). $c34c-$c37f is not used by the first game; $c34c-$c34f are in objects.inc.
DEF WATER_BANK       EQU $57 ; its code and tables: a bank that starts with its own number
; 1: Lava Lagoon's water starts cool and stays so. For as long as there is no Clapper (class 167): without one the level
; cannot be crossed. 0: hot, as on the GBA.
DEF WATER_WITHOUT_CLAPPER EQU 0
DEF WATER_RESET_LINE EQU 152 ; here the colours for the top of the next picture are loaded
DEF wWaterState    EQU $c350 ; 0 = the room was only just loaded, 1 = water with a surface, 2 = light (wRoomLight)
DEF wWaterOn       EQU $c351 ; the LCD interrupt loads the BG palettes, UploadBGPalettes doesn't
DEF wWaterLine     EQU $c352 ; line of the screen where the water starts; 0 = above the screen, $ff = below it
DEF wWaterNextLine EQU $c353 ; the same for the next picture
DEF wWaterYSub     EQU $c354 ; height of the surface: fraction
DEF wWaterY        EQU $c355 ; (2 bytes) in pixels, may be negative
DEF wWaterTarget   EQU $c357 ; (2 bytes) where it moves
DEF wWaterSpeed    EQU $c359 ; (2 bytes) how fast, 1/256 pixel per frame
DEF wWaterTriggers EQU $c35b ; (2 bytes) the room's triggers
DEF wWaterTrigger  EQU $c35d ; the one to look at next
DEF wWaterGone     EQU $c35e ; (4 bytes) a bit for each trigger that has done its work
DEF WATER_TRIGGERS EQU 32 ; as many as a room can have
DEF wWaterFromStar EQU $c362 ; not 0: the room was started at the star barrel
DEF wBubbleLine    EQU $c363 ; OAM Y above which the bubbles are not drawn

DEF wWaterHeat     EQU $c365 ; (2 bytes) palettes for hot to cool water (Lava Lagoon), 0 = the water does not hurt here, WATER_HURTS = it does, and nothing cools it
DEF WATER_HURTS    EQU 1
DEF WATER_IS_ICY   EQU 2     ; it does not hurt, and the ground is slippery
DEF WATER_FREEZES  EQU $8000 ; with the address of palettes for water to ice: the same, and a Clapper makes the water ice
DEF wWaterCool     EQU $c367 ; (2 bytes) so many frames more the water stays cool: the Clapper sets it (GBA: param0 * 15 / 64)
; Glimmer's Galleon (its table has WATER_IS_LIGHT where others have the first entry point):
DEF wRoomLight     EQU wWaterCool ; it is light for so many frames more: Glimmer sets it to 2 or more every frame
DEF WATER_IS_LIGHT EQU $feff
; wWaterState, if the room is drawn by code of its own (Kerozene_UpdateScreen):
DEF WATER_IS_OTHER EQU $ff
; For the rooms where a floor rises (levels_floor.asm): wRoomWater, and with its high byte wWaterState
DEF WATER_IS_FLOOR EQU $fe00
DEF FLOOR_PLACES   EQU 40  ; tiles of its picture
DEF FLOOR_PLACE    EQU 256 - FLOOR_PLACES ; the first one's place in VRAM bank 0
DEF wWaterBlend    EQU $c369 ; (2 bytes) 0 = hot, it hurts; 256 = cool
DEF wWaterShade    EQU $c36b ; which of the palettes is loaded, $ff = none yet
DEF wWaterInside   EQU $c36c ; not 0: the player is in the water. For the splash
DEF wWaterSoundTimer EQU $c36d ; frames until the sound of moving water starts again

; $c0d0-$c0ff is not used by the first game either
DEF wFloorY        EQU $c0d0 ; (2 bytes) Castle Crush: line of the room on which one stands on the rising floor, $7fff = none. The
                             ; object writes it every frame; levels_floor.asm draws the floor and holds the view above it
DEF wWaterFrozen   EQU $c0d2 ; 1 = the water's surface is solid ground (Clapper's Cavern while wWaterCool lasts and until the ice has melted)
DEF wWaterSnapjaw  EQU $c0d3 ; the last trigger of the water that was used calls the Snapjaw (its bit 6): 1 = he is to come
; For the map (levels_rom0.inc):
DEF wQuarterBank   EQU $c0d4 ; first bank of the room's quarters
DEF wQuarterNow    EQU $c0d5 ; bank of the quarter that WalkCells is at
DEF wBlockBankNow  EQU $c0d6 ; bank of the block
DEF wBlockPointer  EQU $c0d7 ; (2 bytes) the quarter's word in the block
DEF wMapRomBank    EQU $c0d9 ; 0 = the map layers are in WRAM banks 1-3; else in this ROM bank and the next two
DEF wTerrainBankNow EQU $c0da ; bank of the terrain types of the column that an object is in
DEF wThorns        EQU $c0db ; what the player has touched since the last frame: bit 0 thorns he is on, bit 1 thorns at a wall or ceiling
DEF THORNS         EQU $40 ; bit of a slope in the terrain types: brambles, thorns or spikes
DEF wLineIsGround  EQU $c0dc ; Floor_UnderObject: 1 = wFloorY is ground, 2 = the water's surface is
DEF wFloorScroll   EQU $c0dd ; rSCY for the picture of a rising floor
; $c0de belongs to levels_floor.asm
DEF wWaterLandKind EQU $c0df ; low digit of wLevelKind in a room with water while the Kong is not in it: 0, or 3 = slippery
; $c458-$c45b were wMapRowDest and wMapColumnDest
DEF wShownPointer  EQU $c458 ; (2 bytes) WalkCells: where in wShownTiles it began
DEF wWalkTotal     EQU $c45a ; how many cells it was to do

DEF wTerrainSplit  EQU $c364 ; the terrain types of so many columns of blocks are in the bank after hMapTerrainBank, 0 = of none

; WRAM bank 5
DEF wTilePlace     EQU $d000 ; (4096 bytes) per tile of the room: its number in VRAM, 0 = not there. Odd tiles are in VRAM
                             ; bank 1, even ones in bank 0
; WRAM bank 6: two pages each, for VRAM bank 0 and 1, one byte per VRAM tile
DEF wTileUses      EQU $d000 ; cells of the window that show it; stays at $ff once it gets there
DEF wTileOwnerLow  EQU $d200 ; which tile of the room it holds
DEF wTileOwnerHigh EQU $d400 ; bits 0-3: high bits of that; bit 7: is in wFreeTiles
DEF wFreeTiles     EQU $d600 ; ring of VRAM tiles that nothing shows, longest unused first
DEF wShownTiles    EQU $d800 ; (1024 bytes) what the BG map shows: the VRAM tiles; 1024 bytes on the attributes, whose bit 3
                             ; is the VRAM bank. As in VRAM, 32 rows of 32

; WRAM bank 7
DEF wUploads       EQU $d400 ; (2 pages, for VRAM bank 0 and 1) ring of tiles to copy: ROM bank, source high, source low | target low >> 4, target high
DEF wMapRows       EQU $d000 ; (2 x 512 bytes) low, then high byte of the address where each row of blocks starts in the
                             ; map layers (WRAM banks 1-3, or in ROM: wMapRomBank); high byte 0 = below the map

; A map layer holds the rows one after another, as wide as the room is. Behind the last one bank 3 has this, and in ROM the
; row before the first one, too:
DEF BELOW_MAP        EQU $ff

DEF WRAM_TILE_PLACES EQU 5
DEF WRAM_TILE_LISTS  EQU 6
DEF WRAM_MAP_ROWS    EQU 7
DEF WRAM_UPLOADS     EQU 7
ENDC
