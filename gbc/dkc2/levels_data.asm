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

; level_desc room, kind of level, song: kinds are the first game's (docs/base/README.md), 3 = ice, 7 = under water
MACRO level_desc ; a fourth argument: the room that it stands for
IF _NARG > 3
DKC2_LevelDesc\4::
ELSE
DKC2_LevelDesc\1::
ENDC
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
	no_objects_yet 020, 021, 022, 023, 024, 025, 026, 110, 109, 111, 113, 112, 114, 115, 117, 116, 118, 119, 169, 170, 166 ; world 4
	no_objects_yet 027, 028, 029, 030, 031, 032, 120, 121, 123, 124, 122, 125, 126, 127, 128, 130, 131, 172, 129, 173 ; world 5
	no_objects_yet 033, 034, 035, 036, 037, 038, 039, 133, 132, 134, 135, 137, 136, 138, 139, 140, 141, 157 ; world 6
	no_objects_yet 040, 041, 042, 043, 044, 045, 046, 146, 158, 159, 160, 161, 162, 163, 047, 048, 049, 050 ; world 7 and the Lost World

SECTION "DKC2 level data", ROMX[$4000], BANK[LEVEL_DATA_BANK]

; By level number: where it starts, and where it starts once the star barrel was reached. Levels that are not made yet lead
; to the first one.
DKC2_LevelTable::
DEF NEXT_LEVEL = 0
; level number, room[, "BOSS" = no star barrel, or the room where that is]
MACRO level_number
	REPT \1 - NEXT_LEVEL ; not made yet
		dw DKC2_Entrance_Room001_Start, DKC2_Entrance_Room001_Star
	ENDR
	IF _NARG > 2
		IF !STRCMP("\3", "\"BOSS\"")
			dw DKC2_Entrance_\2_Start, 0
		ELSE
			dw DKC2_Entrance_\2_Start, DKC2_Entrance_\3_Star
		ENDC
	ELSE
		dw DKC2_Entrance_\2_Start, DKC2_Entrance_\2_Star
	ENDC
	DEF NEXT_LEVEL = \1 + 1
ENDM

	level_number $01, Room002 ; Mainbrace Mayhem
	level_number $02, Room020 ; Hornet Hole
	level_number $03, Room005 ; Topsail Trouble
	level_number $04, Room003 ; Gangplank Galley
	level_number $05, Room009 ; Lava Lagoon
	level_number $06, Room013 ; Barrel Bayou
	level_number $07, Room014 ; Glimmer's Galleon
	level_number $08, Room015 ; Krockhead Klamber
	level_number $09, Room016 ; Rattle Battle
	level_number $0a, Room017 ; Slime Climb
	level_number $0b, Room146, "BOSS" ; Krocodile Kore
	level_number $0c, Room007 ; Hot-Head Hop
	level_number $0d, Room018 ; Bramble Blast
	level_number $0e, Room010 ; Red-Hot Ride
	level_number $0f, Room021 ; Target Terror
	level_number $10, Room008 ; Kannon's Klaim
	level_number $11, Room022 ; Bramble Scramble
	level_number $12, Room023 ; Rickety Race
	level_number $13, Room004 ; Lockjaw's Locker
	level_number $14, Room024 ; Mudhole Marsh
	level_number $15, Room011 ; Squawks's Shaft
	level_number $16, Room025 ; Rambi Rumble
	level_number $17, Room027 ; Ghostly Grove
	level_number $18, Room028 ; Haunted Hall
	level_number $19, Room029 ; Gusty Glade
	level_number $1a, Room030 ; Parrot Chute Panic
	level_number $1b, Room031 ; Web Woods
	level_number $1c, Room033 ; Arctic Abyss
	level_number $1d, Room034 ; Windy Well
	level_number $1e, Room035 ; Castle Crush
	level_number $1f, Room036 ; Clapper's Cavern
	level_number $20, Room037 ; Chain Link Chamber
	level_number $21, Room001 ; Pirate Panic
	level_number $22, Room038 ; Toxic Tower
	level_number $23, Room006, "BOSS" ; Krow's Nest
	level_number $24, Room012, "BOSS" ; Kleever's Kiln
	level_number $25, Room019, "BOSS" ; Kudgel's Kontest
	level_number $26, Room026, "BOSS" ; King Zing Sting
	level_number $27, Room032, "BOSS" ; Kreepy Krow
	level_number $28, Room039, "BOSS" ; Stronghold Showdown
	level_number $29, Room041, "BOSS" ; K. Rool Duel
	level_number $2a, Room040 ; Screech's Sprint
	level_number $2b, Room042 ; Jungle Jinx
	level_number $2c, Room043 ; Black Ice Battle
	level_number $2d, Room044 ; Klobber Karnage
	level_number $2e, Room045 ; Fiery Furnace
	level_number $2f, Room046, Room049 ; Animal Antics; the star barrel is in its fourth part

INCLUDE "build/gen/levels/levels_rooms.inc"

; start of the level, and the place of its star barrel. A fourth argument: more bits for the way in, $20 = a boss's level,
; which is left for the map when its song has ended
MACRO level
IF DEF(\1_ENTRY_0_X)
	made_level \#
ELSE
; not in LEVELS_ROOMS, to try something fast: Pirate Panic instead
DKC2_Entrance_\1_Start::
DKC2_Entrance_\1_Star::
	entrance Room001, $01, Room001_ENTRY_0_X, Room001_ENTRY_0_Y, 0
	level_desc Room001, $00, SONG_DKC2_ROOM_1, \1
ENDC
ENDM

MACRO made_level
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

	; World 4, Krazy Kremland: levels, bonus rooms in the order of gBonusRooms, others
	level Room020, $00, SONG_DKC2_ROOM_20      ; Hornet Hole
	level Room021, $00, SONG_DKC2_ROOM_21      ; Target Terror
	level Room022, $00, SONG_DKC2_ROOM_22      ; Bramble Scramble
	level Room023, $00, SONG_DKC2_ROOM_23      ; Rickety Race
	level Room024, $00, SONG_DKC2_ROOM_24      ; Mudhole Marsh
	level Room025, $00, SONG_DKC2_ROOM_25      ; Rambi Rumble
	level Room026, $00, SONG_DKC2_ROOM_26, $20 ; King Zing Sting
	level Room110, $80, SONG_DKC2_ROOM_110     ; Hornet Hole BR 1
	level Room109, $80, SONG_DKC2_ROOM_109     ; Hornet Hole BR 2
	level Room111, $80, SONG_DKC2_ROOM_111     ; Hornet Hole BR 3
	level Room113, $80, SONG_DKC2_ROOM_113     ; Target Terror BR 1
	level Room112, $80, SONG_DKC2_ROOM_112     ; Target Terror BR 2
	level Room114, $80, SONG_DKC2_ROOM_114     ; Bramble Scramble BR 1
	level Room115, $80, SONG_DKC2_ROOM_115     ; Rickety Race BR 1
	level Room117, $80, SONG_DKC2_ROOM_117     ; Mudhole Marsh BR 1
	level Room116, $80, SONG_DKC2_ROOM_116     ; Mudhole Marsh BR 2
	level Room118, $80, SONG_DKC2_ROOM_118     ; Rambi Rumble BR 1
	level Room119, $80, SONG_DKC2_ROOM_119     ; Rambi Rumble BR 2
	level Room169, $00, SONG_DKC2_ROOM_169     ; the end of Target Terror
	level Room170, $00, SONG_DKC2_ROOM_170     ; the end of Rickety Race
	level Room166, $00, SONG_DKC2_ROOM_166     ; Rambi Rumble, where the Kongs become Rambi
	; World 5, Gloomy Gulch: levels, bonus rooms in the order of gBonusRooms, others
	level Room027, $00, SONG_DKC2_ROOM_27      ; Ghostly Grove
	level Room028, $00, SONG_DKC2_ROOM_28      ; Haunted Hall
	level Room029, $00, SONG_DKC2_ROOM_29      ; Gusty Glade
	level Room030, $00, SONG_DKC2_ROOM_30      ; Parrot Chute Panic
	level Room031, $00, SONG_DKC2_ROOM_31      ; Web Woods
	level Room032, $00, SONG_DKC2_ROOM_32, $20 ; Kreepy Krow
	level Room120, $80, SONG_DKC2_ROOM_120     ; Ghostly Grove BR 1
	level Room121, $80, SONG_DKC2_ROOM_121     ; Ghostly Grove BR 2
	level Room123, $80, SONG_DKC2_ROOM_123     ; Haunted Hall BR 1
	level Room124, $80, SONG_DKC2_ROOM_124     ; Haunted Hall BR 2
	level Room122, $80, SONG_DKC2_ROOM_122     ; Haunted Hall BR 3
	level Room125, $80, SONG_DKC2_ROOM_125     ; Gusty Glade BR 1
	level Room126, $80, SONG_DKC2_ROOM_126     ; Gusty Glade BR 2
	level Room127, $80, SONG_DKC2_ROOM_127     ; Parrot Chute Panic BR 1
	level Room128, $80, SONG_DKC2_ROOM_128     ; Parrot Chute Panic BR 2
	level Room130, $80, SONG_DKC2_ROOM_130     ; Web Woods BR 1
	level Room131, $80, SONG_DKC2_ROOM_131     ; Web Woods BR 2
	level Room172, $00, SONG_DKC2_ROOM_172     ; the way out of Haunted Hall
	level Room129, $00, SONG_DKC2_ROOM_129     ; Parrot Chute Panic, a short cut
	level Room173, $00, SONG_DKC2_ROOM_173     ; Web Woods, where the Kongs become Squitter
	; World 6, K. Rool's Keep: levels, bonus rooms in the order of gBonusRooms, others
	level Room033, $07, SONG_DKC2_ROOM_33      ; Arctic Abyss
	level Room034, $00, SONG_DKC2_ROOM_34      ; Windy Well
	level Room035, $00, SONG_DKC2_ROOM_35      ; Castle Crush
	level Room036, $07, SONG_DKC2_ROOM_36      ; Clapper's Cavern
	level Room037, $00, SONG_DKC2_ROOM_37      ; Chain Link Chamber
	level Room038, $00, SONG_DKC2_ROOM_38      ; Toxic Tower
	level Room039, $00, SONG_DKC2_ROOM_39, $20 ; Stronghold Showdown
	level Room133, $83, SONG_DKC2_ROOM_133     ; Arctic Abyss BR 1
	level Room132, $87, SONG_DKC2_ROOM_132     ; Arctic Abyss BR 2
	level Room134, $80, SONG_DKC2_ROOM_134     ; Windy Well BR 1
	level Room135, $80, SONG_DKC2_ROOM_135     ; Windy Well BR 2
	level Room137, $80, SONG_DKC2_ROOM_137     ; Castle Crush BR 1
	level Room136, $80, SONG_DKC2_ROOM_136     ; Castle Crush BR 2
	level Room138, $83, SONG_DKC2_ROOM_138     ; Clapper's Cavern BR 1
	level Room139, $87, SONG_DKC2_ROOM_139     ; Clapper's Cavern BR 2
	level Room140, $80, SONG_DKC2_ROOM_140     ; Chain Link Chamber BR 1
	level Room141, $80, SONG_DKC2_ROOM_141     ; Chain Link Chamber BR 2
	level Room157, $80, SONG_DKC2_ROOM_157     ; Toxic Tower BR 1
	; World 7, the Flying Krock, and the Lost World: levels, bonus rooms in the order of gBonusRooms, others
	level Room040, $00, SONG_DKC2_ROOM_40      ; Screech's Sprint
	level Room041, $00, SONG_DKC2_ROOM_41, $20 ; K. Rool Duel
	level Room042, $00, SONG_DKC2_ROOM_42      ; Jungle Jinx
	level Room043, $03, SONG_DKC2_ROOM_43      ; Black Ice Battle
	level Room044, $00, SONG_DKC2_ROOM_44      ; Klobber Karnage
	level Room045, $00, SONG_DKC2_ROOM_45      ; Fiery Furnace
	level Room046, $00, SONG_DKC2_ROOM_46      ; Animal Antics
	level Room146, $00, SONG_DKC2_ROOM_146, $20 ; Krocodile Kore
	level Room158, $80, SONG_DKC2_ROOM_158     ; Screech's Sprint BR 1
	level Room159, $80, SONG_DKC2_ROOM_159     ; Jungle Jinx BR 1
	level Room160, $83, SONG_DKC2_ROOM_160     ; Black Ice Battle BR 1
	level Room161, $80, SONG_DKC2_ROOM_161     ; Klobber Karnage BR 1
	level Room162, $80, SONG_DKC2_ROOM_162     ; Fiery Furnace BR 1
	level Room163, $80, SONG_DKC2_ROOM_163     ; Animal Antics BR 1
	level Room047, $07, SONG_DKC2_ROOM_47      ; Animal Antics, the second part
	level Room048, $00, SONG_DKC2_ROOM_48      ; the third
	level Room049, $00, SONG_DKC2_ROOM_49      ; the fourth
	level Room050, $00, SONG_DKC2_ROOM_50      ; the fifth

IF DEF(DKC2_OBJECTS)
; Where the Kongs come back to from bonus and warp rooms
INCLUDE "build/gen/objects/ways_back.inc"
ENDC

INCLUDE "dkc2/levels_load.inc"

SECTION "DKC2 level palettes", ROMX, BANK[LEVEL_PALETTE_BANK]
INCLUDE "build/gen/levels/levels_palettes.inc"

INCLUDE "build/gen/levels/levels_banks.inc"
