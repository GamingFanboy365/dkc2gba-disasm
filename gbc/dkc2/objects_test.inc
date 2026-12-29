; Test arrangement for make dkc2 OBJECTS_TEST=1: at the start of the first
; level, on DKC1's map.
Dkc2_TestObjects::
	level_object $01, $00b0, $0110, Test_Bananas
	level_object $02, $0180, $0110, Test_Neek
	level_object $03, $01f0, $0110, Test_Klomp
	db 0

Test_Bananas:
	obj_include Init_Bananas
	obj_word $34, .list
	obj_end
.list:
	db 40, 20
	db 0, 0, 12, 0, 24, 8, 36, 16, 48, 16
	db $ff, $1f

Test_Neek:
	obj_include Init_Neek
	obj_word OBJ_TARGET_XVEL, -$0088
	obj_word RANGE_PLUS, 40
	obj_word RANGE_MINUS, 60
	obj_end

Test_Klomp:
	obj_include Init_Klomp
	obj_word OBJ_TARGET_XVEL, $0055
	obj_word RANGE_PLUS, 50
	obj_word RANGE_MINUS, 20
	obj_end
