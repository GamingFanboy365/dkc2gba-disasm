; Pictures of the file menu (dkc2/tools/shell_mode.py). Its code is the first game's, in bank $f1: docs/shell.md
INCLUDE "include/common.inc"

SECTION "Shell mode select", ROMX, BANK[$8f], ALIGN[4]
ShellModeTiles::
	INCBIN "build/gen/shell/mode.tiles"
ShellModeLabelTiles::
	INCBIN "build/gen/shell/mode_labels.tiles"
ShellModeKongTiles::
	INCBIN "build/gen/shell/mode_dk.tiles"
ShellModePalettes::
	INCBIN "build/gen/shell/mode.pal"
ShellModeMap::
	INCBIN "build/gen/shell/mode.map"
ShellModeLabelMap::
	INCBIN "build/gen/shell/mode_labels.map"
