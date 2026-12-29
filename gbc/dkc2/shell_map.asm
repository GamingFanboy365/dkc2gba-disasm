; World maps: pictures and sprites (dkc2/tools/shell_maps.py). Their records are in bank 5 (build/gen/shell/maps.inc).
INCLUDE "include/common.inc"

SECTION "Shell map tiles 0", ROMX, BANK[$a3], ALIGN[4]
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

SECTION "Shell map sprites", ROMX, BANK[$8e], ALIGN[4]
ShellMapObjTiles::
	INCBIN "build/gen/shell/map_obj.tiles"
ShellMapObjPalettes::
	INCBIN "build/gen/shell/map_obj.pal"

; One bank for these: State_WorldMapInit switches to it once for each
SECTION "Shell map columns", ROMX, BANK[$c9]
ShellMap0Columns::
	INCBIN "build/gen/shell/map0.map"
ShellMap1Columns::
	INCBIN "build/gen/shell/map1.map"
ShellMap2Columns::
	INCBIN "build/gen/shell/map2.map"
ShellMap3Columns::
	INCBIN "build/gen/shell/map3.map"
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
