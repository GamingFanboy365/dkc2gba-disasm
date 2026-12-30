; What comes after K. Rool Duel and after Krocodile Kore: scenes with a text box (shell_shop.asm), then pictures with the
; cast's names, or the sunset. The scripts are Flow_Ending and Flow_EndingKore in src/bank_0d.asm, the pictures
; dkc2/tools/shell_end.py's.
INCLUDE "include/common.inc"
INCLUDE "dkc2/shell_end.inc"

SECTION "Shell end", ROMX, BANK[$a0]

; From the end of a level, when bit 4 of wMapFlags is set (Dkc2_MarkLevelCleared). de = the script
; State $2b goes to the scene after wLevel's
ShellEnd_Start::
	ld hl, wMapFlags
	res 4, [hl]
	ld hl, wLevel
	ld a, [hl]
	ld [hl], END_CABIN - 1
	ld de, Flow_Ending
	cp KORE_LEVEL
	ret nz
	ld [hl], END_SHORE - 1
	ld de, Flow_EndingKore
	ret

INCLUDE "build/gen/shell/end.inc"
	ASSERT SHELL_END_PAGES == END_PAGES
