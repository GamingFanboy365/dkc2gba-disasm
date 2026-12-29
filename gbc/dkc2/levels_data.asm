; DKC2's levels: which room each level number loads, where the Kongs start, and what the rooms are made of. The numbers and
; data of the rooms come from dkc2/tools/levels_convert.py (docs/levels.md).
INCLUDE "include/common.inc"
INCLUDE "dkc2/levels.inc"
INCLUDE "dkc2/objects.inc"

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

; The objects of the rooms, DKC2_LevelObjects_RoomNNN. What they point to is in dkc2/objects_data.asm
SECTION "DKC2 level objects", ROMX, BANK[$a2]
INCLUDE "build/gen/objects/lists.inc"
; Rooms whose objects are not made yet (dkc2/tools/objects_convert.py, ROOMS) get a list without any. This stands before all
; that names the lists, or DEF would take that for the label.
MACRO no_objects_yet
	REPT _NARG
		IF !DEF(DKC2_LevelObjects_Room\1)
DKC2_LevelObjects_Room\1::
			db 0
		ENDC
		SHIFT
	ENDR
ENDM
	no_objects_yet 013, 014, 015, 016, 017, 018, 019, 096, 097, 098, 099, 100, 101, 102, 103, 104, 105, 106, 107, 108, 168

SECTION "DKC2 level data", ROMX[$4000], BANK[LEVEL_DATA_BANK]

; By level number: where it starts, and where it starts once the star barrel was reached. Levels that are not made yet lead
; to the first one.
DKC2_LevelTable::
DEF NEXT_LEVEL = 0
; level number, room[, "BOSS"]
MACRO level_number
	REPT \1 - NEXT_LEVEL ; not made yet
		dw DKC2_Entrance_Room001_Start, DKC2_Entrance_Room001_Star
	ENDR
	IF _NARG > 2 ; no star barrel
		dw DKC2_Entrance_\2_Start, 0
	ELSE
		dw DKC2_Entrance_\2_Start, DKC2_Entrance_\2_Star
	ENDC
	DEF NEXT_LEVEL = \1 + 1
ENDM

	level_number $01, Room002 ; Mainbrace Mayhem
	level_number $03, Room005 ; Topsail Trouble
	level_number $04, Room003 ; Gangplank Galley
	level_number $05, Room009 ; Lava Lagoon
	level_number $06, Room013 ; Barrel Bayou
	level_number $07, Room014 ; Glimmer's Galleon
	level_number $08, Room015 ; Krockhead Klamber
	level_number $09, Room016 ; Rattle Battle
	level_number $0a, Room017 ; Slime Climb
	level_number $0c, Room007 ; Hot-Head Hop
	level_number $0d, Room018 ; Bramble Blast
	level_number $0e, Room010 ; Red-Hot Ride
	level_number $10, Room008 ; Kannon's Klaim
	level_number $13, Room004 ; Lockjaw's Locker
	level_number $15, Room011 ; Squawks's Shaft
	level_number $21, Room001 ; Pirate Panic
	level_number $23, Room006, "BOSS" ; Krow's Nest
	level_number $24, Room012, "BOSS" ; Kleever's Kiln
	level_number $25, Room019, "BOSS" ; Kudgel's Kontest
	level_number $29, Room001 ; the last number the first game has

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

INCLUDE "dkc2/levels_left_out.inc"
	level Room001, $00, SONG_DKC2_ROOM_1
	level Room002, $00, SONG_DKC2_ROOM_2
	level Room003, $00, SONG_DKC2_ROOM_3
	level Room004, $07, SONG_DKC2_ROOM_4
	level Room005, $00, SONG_DKC2_ROOM_5
	level Room006, $00, SONG_DKC2_ROOM_6, $20
	level Room007, $00, SONG_DKC2_ROOM_7
	level Room008, $00, SONG_DKC2_ROOM_8
	level Room009, $07, SONG_DKC2_ROOM_9
	level Room010, $00, SONG_DKC2_ROOM_10
	level Room011, $00, SONG_DKC2_ROOM_11
	level Room012, $00, SONG_DKC2_ROOM_12, $20
	level Room013, $00, SONG_DKC2_ROOM_13
	level Room014, $07, SONG_DKC2_ROOM_14
	level Room015, $00, SONG_DKC2_ROOM_15
	level Room016, $00, SONG_DKC2_ROOM_16
	level Room017, $00, SONG_DKC2_ROOM_17
	level Room018, $00, SONG_DKC2_ROOM_18
	level Room019, $00, SONG_DKC2_ROOM_19, $20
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
	; World 2's
	level Room081, $80, SONG_DKC2_ROOM_81      ; Hot-Head Hop BR 1
	level Room082, $80, SONG_DKC2_ROOM_82      ; BR 2
	level Room083, $00, SONG_DKC2_ROOM_83      ; WR
	level Room084, $80, SONG_DKC2_ROOM_84      ; Kannon's Klaim BR 1
	level Room085, $80, SONG_DKC2_ROOM_85      ; BR 3
	level Room086, $00, SONG_DKC2_ROOM_86      ; WR
	level Room087, $87, SONG_DKC2_ROOM_87      ; Lava Lagoon BR 1
	level Room088, $07, SONG_DKC2_ROOM_88      ; WR
	level Room089, $80, SONG_DKC2_ROOM_89      ; Red-Hot Ride BR 1
	level Room090, $80, SONG_DKC2_ROOM_90      ; BR 2
	level Room091, $00, SONG_DKC2_ROOM_91      ; WR
	level Room092, $80, SONG_DKC2_ROOM_92      ; Squawks's Shaft BR 1
	level Room093, $80, SONG_DKC2_ROOM_93      ; BR 2
	level Room094, $80, SONG_DKC2_ROOM_94      ; BR 3
	level Room095, $00, SONG_DKC2_ROOM_95      ; WR
	; World 3's
	level Room096, $80, SONG_DKC2_ROOM_96      ; Barrel Bayou BR 2
	level Room097, $80, SONG_DKC2_ROOM_97      ; BR 1
	level Room098, $87, SONG_DKC2_ROOM_98      ; Glimmer's Galleon BR 1
	level Room099, $87, SONG_DKC2_ROOM_99      ; BR 2
	level Room100, $80, SONG_DKC2_ROOM_100     ; Krockhead Klamber BR 1
	level Room101, $80, SONG_DKC2_ROOM_101     ; Rattle Battle BR 1
	level Room102, $00, SONG_DKC2_ROOM_102     ; the room where the Kongs become Rattly
	level Room103, $80, SONG_DKC2_ROOM_103     ; BR 2
	level Room104, $80, SONG_DKC2_ROOM_104     ; BR 3
	level Room105, $80, SONG_DKC2_ROOM_105     ; Slime Climb BR 1
	level Room106, $80, SONG_DKC2_ROOM_106     ; BR 2
	level Room107, $80, SONG_DKC2_ROOM_107     ; Bramble Blast BR 1
	level Room108, $80, SONG_DKC2_ROOM_108     ; BR 2
	level Room168, $00, SONG_DKC2_ROOM_168     ; the deck where Glimmer's Galleon ends
	level Room167, $80, SONG_DKC2_ROOM_167     ; Hot-Head Hop BR 3
	level Room211, $80, SONG_DKC2_ROOM_211     ; Kannon's Klaim BR 2

IF DEF(DKC2_OBJECTS)
; Where the Kongs come back to from bonus and warp rooms
INCLUDE "build/gen/objects/ways_back.inc"
ENDC

INCLUDE "build/gen/levels/levels_banks.inc"
