; Test arrangements for make dkc2 OBJECTS_TEST=n: at the start of the first
; level, on DKC1's map (ground at Y = $110).
Dkc2_TestObjects::
IF DKC2_OBJECTS_TEST == 1
	level_object $01, $00b0, $0110, Test_Bananas
	level_object $02, $0180, $0110, Test_Neek
	level_object $03, $01f0, $0110, Test_Klomp
ELIF DKC2_OBJECTS_TEST == 2
	level_object $01, $00e0, $0110, Test_Kruncha
	level_object $02, $0190, $0110, Test_ClickClack
ELIF DKC2_OBJECTS_TEST == 3
	level_object $01, $00f0, $0110, Test_Kaboing
	level_object $02, $0190, $0110, Init_Klobber
ELIF DKC2_OBJECTS_TEST == 4
	level_object $01, $00c0, $00e0, Test_Klinger
	level_object $02, $0100, $00f0, Init_Zinger
	level_object $03, $0150, $00f0, Test_Flitter
	level_object $04, $01a0, $00e0, Init_RedZinger
ELIF DKC2_OBJECTS_TEST == 5
	level_object $01, $00a0, $0110, Init_Crate
	level_object $02, $00e0, $0110, Test_Chest
	level_object_base $03, $0140, $0110, ObjInit_Barrel_11
	level_object $04, $0180, $0110, Test_Neek
	level_object $05, $01c0, $0110, Init_Cannonball
ELIF DKC2_OBJECTS_TEST == 6
	level_object $01, $00a0, $0108, Init_BananaCoin
	level_object $02, $00b0, $0108, Init_GoldenFeather
	level_object $03, $00c0, $0108, Test_Kremkoin
	level_object $04, $00f0, $0110, Test_Target
ELIF DKC2_OBJECTS_TEST == 7
	level_object $01, $00c0, $00d0, Init_Hook
	level_object $02, $0110, $00d8, Test_HangRope
	level_object $03, $0180, $00a0, Test_ClimbField
ELIF DKC2_OBJECTS_TEST == 8
	level_object_base $01, $00a0, $00f8, ObjInit_DKBarrel_2
	level_object_base $02, $00c0, $00e8, ObjInit_StarBarrel
	level_object $03, $00e0, $00f8, Init_InvincibilityBarrel
	level_object $04, $0140, $0110, Test_Neek
	level_object $05, $01a0, $00f0, Init_WarpBarrel
	level_object $06, $01e0, $00f0, Init_Zinger
ENDC
	db 0

Test_Bananas:
	obj_include Init_Bananas
	obj_word $34, .list
	obj_end
.list:
	db 40, 20
	db 0, 0, 12, 0, 24, 8, 36, 16, 48, 16
	db $ff, $1f

MACRO test_walker ; name, speed
	obj_include Init_\1
	obj_word OBJ_TARGET_XVEL, \2
	obj_word RANGE_PLUS, 40
	obj_word RANGE_MINUS, 50
ENDM

Test_Neek:
	test_walker Neek, -$0088
	obj_end

Test_Klomp:
	test_walker Klomp, $0055
	obj_end

Test_Kruncha:
	test_walker Kruncha, $0055
	obj_end

Test_ClickClack:
	test_walker ClickClack, -$0055
	obj_word D2_A, $0055
	obj_end

Test_Flitter:
	obj_include Init_Flitter
	obj_word OBJ_TARGET_XVEL, $0080
	obj_word RANGE_PLUS, 40
	obj_word RANGE_MINUS, 40
	obj_end

Test_Kaboing:
	obj_include Init_Kaboing
	obj_word D2_A, $0080
	obj_word D2_B, Dkc2_KaboingScriptB
	obj_byte D2_TIMER, 30
	obj_word RANGE_PLUS, 40
	obj_word RANGE_MINUS, 40
	obj_end

Test_Klinger:
	obj_include Init_Klinger
	obj_word D2_A, $00c0
	obj_word D2_B, $0108
	obj_end

Test_Chest:
	obj_include Init_Chest
	obj_byte D2_A, 1
	obj_byte D2_B, CHEST_BANANA_COIN
	obj_end

Test_Kremkoin:
	obj_include Init_Kremkoin
	obj_byte ENTRANCE_FLAG, 5
	obj_end

Test_Target:
	obj_include Init_LevelTarget
	obj_word D2_A, Dkc2_Prizes_Bananas
	obj_end

Test_HangRope:
	obj_include Init_HangRope
	obj_word RANGE_MINUS, $00f0
	obj_word RANGE_PLUS, $0150
	obj_end

Test_ClimbField:
	obj_include Init_ClimbField
	obj_word RANGE_MINUS, $0170
	obj_word RANGE_PLUS, $01a0
	obj_word ROPE_TOP, 8
	obj_word ROPE_BOTTOM, 100
	obj_end
