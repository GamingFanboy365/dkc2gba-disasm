; DKC2's levels: which room each level number loads, where the Kongs start, and what the rooms are made of. The numbers and
; data of the rooms come from dkc2/tools/levels_convert.py (docs/levels.md).
INCLUDE "include/common.inc"
INCLUDE "dkc2/levels.inc"

; entrance kind ($01 start, $02 star barrel; $40 looking to the left), x, y, how the Kong arrives: 0 standing, 1 walking in, 2 thrown out of a door, 3 in a barrel
MACRO entrance
	dw DKC2_LevelDesc\1
	db \2
	dw \3, \4
	db \5
ENDM

; level_desc room, kind of level, song: kinds are the first game's (docs/base/README.md), 7 = under water
MACRO level_desc
DKC2_LevelDesc\1::
	db \2
	dw DKC2_Palettes\1
	dw ObjPalPreload_Levels
	dw DKC2_MapHeader\1, DKC2_LevelObjects_\1
	db BANK(DKC2_LevelObjects_\1)
	db \3, $00
ENDM

; The star barrel is an object: until there are any, the Kong stands at its place instead of being inside
IF DEF(DKC2_OBJECTS)
DEF STAR_BARREL_ENTRY EQU 3
ELSE
DEF STAR_BARREL_ENTRY EQU 0
ENDC

SECTION "DKC2 level data", ROMX[$4000], BANK[LEVEL_DATA_BANK]

DKC2_LevelLeftOut:: ; levels_left_out.inc

; By level number: where it starts, and where it starts once the star barrel was reached. Levels that are not made yet lead
; to the first one.
DKC2_LevelTable::
	dw 0, 0                                                              ; $00
	dw DKC2_Entrance_Room002_Start, DKC2_Entrance_Room002_Star           ; $01 Mainbrace Mayhem
	dw DKC2_Entrance_Room001_Start, DKC2_Entrance_Room001_Star           ; $02
	dw DKC2_Entrance_Room005_Start, DKC2_Entrance_Room005_Star           ; $03 Topsail Trouble
	dw DKC2_Entrance_Room003_Start, DKC2_Entrance_Room003_Star           ; $04 Gangplank Galley
	REPT $13 - $05
	dw DKC2_Entrance_Room001_Start, DKC2_Entrance_Room001_Star           ; $05-$12
	ENDR
	dw DKC2_Entrance_Room004_Start, DKC2_Entrance_Room004_Star           ; $13 Lockjaw's Locker
	REPT $21 - $14
	dw DKC2_Entrance_Room001_Start, DKC2_Entrance_Room001_Star           ; $14-$20
	ENDR
	dw DKC2_Entrance_Room001_Start, DKC2_Entrance_Room001_Star           ; $21 Pirate Panic
	dw DKC2_Entrance_Room001_Start, DKC2_Entrance_Room001_Star           ; $22
	dw DKC2_Entrance_Room006_Start, 0                                    ; $23 Krow's Nest
	REPT $2a - $24
	dw DKC2_Entrance_Room001_Start, 0                                    ; $24-$29
	ENDR

INCLUDE "build/gen/levels/levels_rooms.inc"

; start of the level, and the place of its star barrel. A fourth argument: more bits for the way in, $20 = a boss's level,
; which is left for the map when its song has ended
MACRO level
DKC2_Entrance_\1_Start::
	DEF ENTRANCE_BITS = 0
	IF _NARG > 3
		DEF ENTRANCE_BITS = \4
	ENDC
	entrance \1, $01 | ENTRANCE_BITS | \1_ENTRY_0_LEFT, \1_ENTRY_0_X, \1_ENTRY_0_Y, 0
IF DEF(\1_ENTRY_STAR_X)
DKC2_Entrance_\1_Star::
	entrance \1, $02 | \1_ENTRY_STAR_LEFT, \1_ENTRY_STAR_X, \1_ENTRY_STAR_Y, STAR_BARREL_ENTRY
ENDC
	level_desc \1, \2, \3
ENDM

	level Room001, $00, SONG_DKC2_ROOM_1
	level Room002, $00, SONG_DKC2_ROOM_2
	level Room003, $00, SONG_DKC2_ROOM_3
	level Room004, $07, SONG_DKC2_ROOM_4
	level Room005, $00, SONG_DKC2_ROOM_5
	level Room006, $00, SONG_DKC2_ROOM_6, $20
	; World 1's bonus rooms (BR) and warp rooms (WR). No level number leads to them: their entrances do.
	; $80 in the kind of a bonus room: who is hurt or falls out goes back to the level
	level Room065, $80, SONG_DKC2_ROOM_65      ; Pirate Panic BR 1
	level Room066, $80, SONG_DKC2_ROOM_66      ; BR 2
	level Room067, $00, SONG_DKC2_ROOM_67      ; WR
	level Room068, $00, SONG_DKC2_ROOM_68      ; the cabin
	level Room069, $80, SONG_DKC2_ROOM_69      ; Mainbrace Mayhem BR 1
	level Room070, $80, SONG_DKC2_ROOM_70      ; BR 2
	level Room071, $80, SONG_DKC2_ROOM_71      ; BR 3
	level Room072, $00, SONG_DKC2_ROOM_72      ; WR
	level Room073, $80, SONG_DKC2_ROOM_73      ; Gangplank Galley BR 1
	level Room074, $80, SONG_DKC2_ROOM_74      ; BR 2
	level Room075, $00, SONG_DKC2_ROOM_75      ; WR
	level Room076, $87, SONG_DKC2_ROOM_76      ; Lockjaw's Locker BR 1
	level Room077, $07, SONG_DKC2_ROOM_77      ; WR
	level Room078, $80, SONG_DKC2_ROOM_78      ; Topsail Trouble BR 1
	level Room079, $80, SONG_DKC2_ROOM_79      ; BR 2
	level Room080, $00, SONG_DKC2_ROOM_80      ; WR

IF DEF(DKC2_OBJECTS)
; Where the Kongs come back to from bonus and warp rooms
INCLUDE "build/gen/objects/ways_back.inc"
ENDC

IF !DEF(DKC2_OBJECTS)
; No objects yet: one empty list for all rooms
DKC2_LevelObjects_Room001::
DKC2_LevelObjects_Room002::
DKC2_LevelObjects_Room003::
DKC2_LevelObjects_Room004::
DKC2_LevelObjects_Room005::
DKC2_LevelObjects_Room006::
DKC2_LevelObjects_Room065::
DKC2_LevelObjects_Room066::
DKC2_LevelObjects_Room067::
DKC2_LevelObjects_Room068::
DKC2_LevelObjects_Room069::
DKC2_LevelObjects_Room070::
DKC2_LevelObjects_Room071::
DKC2_LevelObjects_Room072::
DKC2_LevelObjects_Room073::
DKC2_LevelObjects_Room074::
DKC2_LevelObjects_Room075::
DKC2_LevelObjects_Room076::
DKC2_LevelObjects_Room077::
DKC2_LevelObjects_Room078::
DKC2_LevelObjects_Room079::
DKC2_LevelObjects_Room080::
	db 0
ENDC

INCLUDE "build/gen/levels/levels_banks.inc"
