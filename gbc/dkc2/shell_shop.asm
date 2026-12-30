; Cranky, Funky, Wrinkly and Swanky: a picture of the room and a text box (dkc2/tools/shell_shops.py, shell_text.py).
; wLevel holds the shop: 0 Cranky, 1 Funky, 2 Wrinkly, 3 Swanky, 10 Klubba (WorldMapLocations, type 4), END_* the talking
; scenes of the end (shell_end.asm).
; A goes on (at Funky's: take the copter), B or Start leaves, and so does the way the Kong came in.
INCLUDE "include/common.inc"
INCLUDE "build/gen/shell/texts.inc"
INCLUDE "dkc2/shell_ram.inc"
INCLUDE "dkc2/objects.inc"
INCLUDE "dkc2/objects_gfx.inc"
INCLUDE "dkc2/shell_end.inc"

DEF OAM_XFLIP EQU $20
DEF OAM_BANK1 EQU $08
DEF PAD_RIGHT EQU $10
DEF PAD_LEFT  EQU $20
DEF B_PAD_A   EQU 0

; bank and record of the picture, song, bit of wMapFlags for the first visit (0: none), then group and number of texts:
; first visit, later, after the welcome (0 texts: nothing more)
MACRO shell_shop
	db BANK(\1)
	dw \1
	db \2, \3
	db 2 * \4, SHELL_TEXTS_\4, 2 * \5, SHELL_TEXTS_\5
	IF \6
	db 2 * \6, SHELL_TEXTS_\6
	ELSE
	db 0, 0
	ENDC
ENDM

SECTION "Shell shops", ROMX, BANK[$a0]

ShellShops:
	shell_shop ShellCrankyScreen,  $11, %001, 0, 0, 1
	shell_shop ShellFunkyScreen,   $14, %100, 6, 7, 0
	shell_shop ShellWrinklyScreen, $20, %010, 2, 3, 0
	shell_shop ShellSwankyScreen,  $11, 0,    5, 5, 0
	shell_shop ShellKlubbaScreen,  $11, %1000, 4, 14, 0
	shell_shop ShellEnd_Cabin,     SONG_END_TALK, 0, 22, 22, 0
	shell_shop ShellEnd_Lair,      SONG_END_TALK, 0, 23, 23, 0
	shell_shop ShellCrankyScreen,  $11, 0, 24, 24, 25
	shell_shop ShellEnd_Shore,     SONG_END_TALK, 0, 26, 26, 0

; From State_ShopInit, after the interrupts and the split are set up
ShellShop_Init::
	ld a, [wLevel]
	cp 10
	jr c, .got_shop
	sub 6                                      ; Klubba and the scenes of the end
.got_shop:
	ld c, a
	add a, a
	ld b, a
	add a, a
	add a, a
	add a, b
	add a, c                                   ; * 11
	ld c, a
	ld b, 0
	ld hl, ShellShops
	add hl, bc
	ld a, [hli]
	ld b, a
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a
	ld a, [hli]
	push hl
	push de
	push bc
	call PlaySong
	pop bc
	pop hl
	call LoadScreen
	ld a, 1
	ldh [rVBK], a
	ld b, $40                                  ; the font
	ld de, $4000
	ld hl, $0800
	ld c, $7f
	call FarHDMACopy
	rst_farcall ShellKeeper_Init
	call ShellKong_Spawn
	call ShellOldKeeper_Spawn
	pop hl
	ld a, [hli]                                ; first visit?
	or a
	jr z, .seen
	ld b, a
	ld a, [wMapFlags]
	ld c, a
	or b
	ld [wMapFlags], a
	ld a, c
	and b
	jr z, .first
.seen:
	inc hl
	inc hl
	ld a, [hli]
	ld d, a
	ld a, [hli]
	ld e, a
	jr .got_text

.first:
	ld a, [hli]
	ld d, a
	ld a, [hli]
	ld e, a
	inc hl
	inc hl
.got_text:
	call ShellKlubba_Offer
	ld a, [wLevel]
	or a
	jr nz, .got_welcome
	ld a, [wWorld]
	cp LOST_WORLD
	jr nz, .got_welcome
	ld de, (21 * 2) << 8 | SHELL_TEXTS_21
.got_welcome:
	ld a, [hli]
	or a
	jr z, .got_more                            ; Cranky's hints: group 1 for World 1, 8 and on for the others
	ld b, a
	ld a, [wLevel]
	or a
	ld a, b
	jr nz, .got_more                           ; what he says at the end
	ld a, [wWorld]
	sub 2
	ld c, a
	ld a, b
	jr c, .got_more
	ld a, c
	cp LOST_WORLD - 2                          ; group 13: World 7 has no Cranky
	jr nz, .got_group
	dec a
.got_group:
	add a, 8
	add a, a
.got_more:
	ld [wShellShopMore], a
	ld a, [hl]
	ld [wShellShopMore + 1], a
	jp LoadRandomText

; Klubba's toll, as on the GBA: in each world he sells one level of the Lost World
; b = its bit in LOST_OPEN and COINS_PAID, hl = the file's COINS_PAID
ShellKlubba_Toll:
	ld a, [wWorld]
	dec a
	ld b, a
	xor a
	scf
.next_bit:
	rla
	dec b
	jr nz, .next_bit
	ld b, a
	ld a, [wSaveFile]
	rrca
	rrca
	add a, COINS_PAID
	ld l, a
	ld h, HIGH(sCoins)
	ret

; d, e = his texts for the first visit or for later, or those for what he has to sell. Keeps hl
ShellKlubba_Offer:
	xor a
	ld [wShellKlubba], a
	ld a, [wLevel]
	cp 10
	ret nz
	push hl
	call ShellKlubba_Toll
	ld a, LOST_OPEN
	and b
	jr z, .done
	ld a, [hl]
	and b
	ld a, 2
	jr nz, .paid
	dec a
	ld [wShellKlubba], a
	ld a, d
	cp 4 * 2
	ld de, (16 * 2) << 8 | SHELL_TEXTS_16
	jr z, .done
	ld de, (17 * 2) << 8 | SHELL_TEXTS_17
	jr .done

.paid:
	ld [wShellKlubba], a
	ld de, (18 * 2) << 8 | SHELL_TEXTS_18
.done:
	pop hl
	ret

; From Shop_Update: A after the last text. With more to say wShellShopMore is set
ShellKlubba_Answer::
	ld a, [wLevel]
	cp 10
	ret nz
	ld a, [wShellKlubba]
	or a
	ret z
	dec a
	jr z, .pay
	call ShellKlubba_Toll
	inc l                                      ; COINS_KIOSK
	ld a, [wWorld]
	ld [hl], a
	add a, LOST_LEVELS - 2
	ld [wMapLocation], a
	rst_farcall Dkc2_SealCoins
	ret

.pay:
	call ShellKlubba_Toll
	ld c, [hl]
	ld a, [wKremkoins]
.next_paid:                                        ; less what the others got
	srl c
	jr nc, .not_paid
	sub 15
.not_paid:
	inc c
	dec c
	jr nz, .next_paid
	sub 15
	jr c, .too_few
	ld a, [hl]
	or b
	ld [hl], a
	rst_farcall Dkc2_SealCoins
	ld a, OBJGFX_SFX_KREMKOIN
	ld [wSFXQueue + 1], a
	ld a, 2
	ld [wShellKlubba], a
	ld de, (20 * 2) << 8 | SHELL_TEXTS_20
	jr .say

.too_few:
	xor a
	ld [wShellKlubba], a
	ld de, (19 * 2) << 8 | SHELL_TEXTS_19
.say:
	ld a, d
	ld [wShellShopMore], a
	ld a, e
	ld [wShellShopMore + 1], a
	ret

; The Kong who leads, as in the first game's shops: at the left, or at the right where the keeper stands at the left
RSSET OBJ_VAR_30                               ; Shop_Update writes to SHOP_BUSY, $2f
DEF SHELLKONG_STEP RB 1                        ; 0 waits, 1 turns to leave, 2 walks, 3 jumps to the copter
DEF SHELLKONG_TIME RB 1                        ; frames left of steps 2 and 3

ShellKongPlaces:                               ; X, OBJ_OAM_ATTR
	db 40, 0                                   ; Cranky
	db 20, 0                                   ; Funky
	db 120, OAM_XFLIP                          ; Wrinkly
	db 120, OAM_XFLIP                          ; Swanky
	db 0, 0
	db 0, 0
	db 0, 0
	db 0, 0
	db 0, 0
	db 0, 0
	db 40, 0                                   ; Klubba
	db 40, 0                                   ; the end: Donkey Kong
	db 0, 0                                    ; no Kong
	db 40, 0                                   ; Cranky
	db 0, 0

ShellKongPalettes:                             ; the fixed ones of the levels, slots 0-3
	INCBIN "build/gen/shell/kongs.pal"

ObjInit_ShellKong:
	obj_byte OBJ_FLAGS, $19
	obj_byte OBJ_BANK, BANK(ShellKong_Update)
	obj_word OBJ_HANDLER, ShellKong_Update
	obj_byte OBJ_ANIM_FLAGS, 0
	obj_byte OBJ_ANIM_TIMER, 0
	obj_byte OBJ_LAYER, 1
	obj_word OBJ_Y, 100
	obj_byte SHELLKONG_STEP, 0
	obj_end

ShellKong_Spawn:
	ld de, ShellKongPalettes
	ld hl, wOBJPalettes
	ld bc, 4 * 8
	call CopyBytes
	ld bc, 0                                   ; object 0
	ld hl, ObjInit_ShellKong
	call ApplyObjInit
	ld a, [wLevel]
	add a, a
	ld e, a
	ld d, 0
	ld hl, ShellKongPlaces
	add hl, de
	ld a, [hli]
	ld [wPlayer + OBJ_X], a
	or a
	jr nz, .is_there
	ld [wPlayer + OBJ_FLAGS], a
.is_there:
	xor a
	ld [wPlayer + OBJ_X + 1], a
	ld a, [hl]
	ld [wPlayer + OBJ_OAM_ATTR], a
	ld hl, ShellKongIdle
	; fall through

; hl: a script for Diddy, one for Dixie
ShellKong_SetAnim:
	ld a, [wKongs]
	rrca
	jr nc, .got_script
	inc hl
	inc hl
.got_script:
	ld a, [hli]
	ld [wPlayer + OBJ_ANIM], a
	ld a, [hl]
	ld [wPlayer + OBJ_ANIM + 1], a
	xor a
	ld [wPlayer + OBJ_ANIM_TIMER], a
	ret

; Cranky and Funky are the first game's own, animated as there, in palettes 4 to 6
ObjInit_ShellCranky:
	obj_byte OBJ_FLAGS, $19
	obj_byte OBJ_BANK, BANK(Obj_Animate)
	obj_word OBJ_HANDLER, Obj_Animate
	obj_byte OBJ_OAM_ATTR, $10 | OAM_XFLIP | 4 ; $10: sprites of several palettes
	obj_word OBJ_ANIM, Anim_Shop_KongCelebrate_1
	obj_word OBJ_X, 112
	obj_word OBJ_Y, 100
	obj_end

ObjInit_ShellFunky:
	obj_byte OBJ_FLAGS, $19
	obj_byte OBJ_BANK, BANK(Obj_Animate)
	obj_word OBJ_HANDLER, Obj_Animate
	obj_byte OBJ_OAM_ATTR, $10 | OAM_XFLIP | 4
	obj_word OBJ_ANIM, Anim_Obj_Animate_1
	obj_word OBJ_X, 112
	obj_word OBJ_Y, 90                         ; on the path to his hut
	obj_end

ShellOldCrankyPalettes: INCBIN "build/gen/shell/cranky_keeper.pal"
ShellOldFunkyPalettes:  INCBIN "build/gen/shell/funky_keeper.pal"

ShellOldKeeper_Spawn:
	ld a, [wLevel]
	cp END_CRANKY
	jr nz, .not_the_end
	xor a
.not_the_end:
	cp 2
	ret nc
	or a
	ld hl, ObjInit_ShellCranky
	ld de, ShellOldCrankyPalettes
	jr z, .got_keeper
	ld hl, ObjInit_ShellFunky
	ld de, ShellOldFunkyPalettes
.got_keeper:
	push de
	ld bc, 2 * OBJ_SIZE                        ; object 1's memory holds the variables of shell_ram.inc
	call ApplyObjInit
	pop de
	ld hl, wOBJPalettes + 4 * 8
	ld bc, 3 * 8
	jp CopyBytes

ShellKongIdle: dw Anim_DK_Idle, Anim_Diddy_Idle
ShellKongTurn: dw Anim_DK_Turn, Anim_Diddy_Turn
ShellKongWalk: dw Anim_DK_Walk, Anim_Diddy_Walk
ShellKongJump: dw Anim_DK_Jump, Anim_Diddy_Jump

ShellKong_Update::
	ld a, [wPlayer + SHELLKONG_STEP]
	or a
	jr z, .waits
	dec a
	jr z, .turns
	ld hl, wPlayer + SHELLKONG_TIME
	dec [hl]
	jr z, .gone
	dec a
	call nz, UpdateVelocity                    ; the jump
	call ApplyVelocity
.animate:
	call AnimateObject
	jp NextObject

.gone:
	ld d, $ff                                  ; Shop_Update: out
	dec a
	jr z, .got_exit
	dec d                                      ; or off with the copter
.got_exit:
	ld a, d
	ld [wShopExit], a
	xor a
	ld [wPlayer + SHELLKONG_STEP], a
	ld [wPlayer + OBJ_FLAGS], a
	jp NextObject

.waits:
	ld a, [wPlayer + OBJ_OAM_ATTR]
	and OAM_XFLIP
	ld d, PAD_LEFT                             ; the way he came in
	jr z, .got_way
	ld d, PAD_RIGHT
.got_way:
	ldh a, [hJoyPressed]
	ld e, a
	and d
	jr nz, .leave
	bit B_PAD_A, e                             ; A at Funky's when all is said
	jr z, .animate
	ld a, [wLevel]
	dec a
	jr nz, .animate
	ld a, [wShopExit]
	cp 3
	jr nz, .animate
	ld a, [wShellShopMore + 1]
	or a
	jr nz, .animate
	ld hl, ObjInit_ShellKongJump
	call ApplyObjInit
	ld hl, ShellKongJump
	jr .new_step

.leave:
	ld a, 1
	ld [wPlayer + SHELLKONG_STEP], a
	ld a, $80                                  ; cleared by the script
	ld [wPlayer + OBJ_ANIM_FLAGS], a
	ld hl, ShellKongTurn
	jr .new_step

.turns:
	ld a, [wPlayer + OBJ_ANIM_FLAGS]
	rlca
	jr c, .animate
	ld hl, ObjInit_ShellKongWalkRight
	ld a, [wPlayer + OBJ_OAM_ATTR]
	and OAM_XFLIP
	jr z, .got_walk
	ld hl, ObjInit_ShellKongWalkLeft
.got_walk:
	call ApplyObjInit
	ld hl, ShellKongWalk
.new_step:
	call ShellKong_SetAnim
	jr .animate

ObjInit_ShellKongWalkLeft:
	obj_byte SHELLKONG_STEP, 2
	obj_byte SHELLKONG_TIME, 56
	obj_word OBJ_XVEL, -$133
	obj_end

ObjInit_ShellKongWalkRight:
	obj_byte SHELLKONG_STEP, 2
	obj_byte SHELLKONG_TIME, 56
	obj_word OBJ_XVEL, $133
	obj_end

ObjInit_ShellKongJump:                         ; the first game's, further to the right
	obj_byte SHELLKONG_STEP, 3
	obj_byte SHELLKONG_TIME, 35
	obj_word OBJ_XVEL, $220
	obj_word OBJ_TARGET_XVEL, $220
	obj_word OBJ_YVEL, -$700
	obj_word OBJ_YACCEL, $50
	obj_word OBJ_TARGET_YVEL, $7ff
	obj_byte OBJ_ANIM_FLAGS, 6
	obj_end

ShellCrankyScreen:
	dw ShellCrankyPalettes, ShellCrankyMap, ShellCrankyTiles
ShellCrankyPalettes:
	INCBIN "build/gen/shell/cranky.pal"
ShellCrankyMap:
	INCBIN "build/gen/shell/cranky.map"
	ds ALIGN[4]
ShellCrankyTiles:
	INCBIN "build/gen/shell/cranky.tiles"
ShellFunkyScreen:
	dw ShellFunkyPalettes, ShellFunkyMap, ShellFunkyTiles
ShellFunkyPalettes:
	INCBIN "build/gen/shell/funky.pal"
ShellFunkyMap:
	INCBIN "build/gen/shell/funky.map"
	ds ALIGN[4]
ShellFunkyTiles:
	INCBIN "build/gen/shell/funky.tiles"

ShellKlubbaScreen:
	dw ShellKlubbaPalettes, ShellKlubbaMap, ShellKlubbaTiles
ShellKlubbaPalettes:
	INCBIN "build/gen/shell/klubba.pal"
ShellKlubbaMap:
	INCBIN "build/gen/shell/klubba.map"
	ds ALIGN[4]
ShellKlubbaTiles:
	INCBIN "build/gen/shell/klubba.tiles"

SECTION "Shell shops 2", ROMX, BANK[$a3]
ShellWrinklyScreen:
	dw ShellWrinklyPalettes, ShellWrinklyMap, ShellWrinklyTiles
ShellWrinklyPalettes:
	INCBIN "build/gen/shell/wrinkly.pal"
ShellWrinklyMap:
	INCBIN "build/gen/shell/wrinkly.map"
	ds ALIGN[4]
ShellWrinklyTiles:
	INCBIN "build/gen/shell/wrinkly.tiles"
ShellSwankyScreen:
	dw ShellSwankyPalettes, ShellSwankyMap, ShellSwankyTiles
ShellSwankyPalettes:
	INCBIN "build/gen/shell/swanky.pal"
ShellSwankyMap:
	INCBIN "build/gen/shell/swanky.map"
	ds ALIGN[4]
ShellSwankyTiles:
	INCBIN "build/gen/shell/swanky.tiles"

; Klubba and Wrinkly as sprites, if their pictures come from Donkey Kong Land 2 (dkc2/tools/shell_keepers.py); else they
; are in the background like the other keepers. Their tiles are the 64 at $8000, by turns in both VRAM banks, so that a
; picture on screen is never written over; object palettes 4-7 are theirs.
SECTION "Shell keepers", ROMX, BANK[$af]
INCLUDE "build/gen/shell/keeper_klubba.inc"
INCLUDE "build/gen/shell/keeper_wrinkly.inc"

; hl: what shell_keepers.py wrote for this shop; carry if its keeper is no sprite
ShellKeeper_Find:
	ld a, [wLevel]
IF SHELL_KEEPER_KLUBBA
	ld hl, ShellKeeper_Klubba
	cp 10
	ret z
	ld hl, ShellKeeper_Wrinkly
	cp 2
	ret z
ENDC
	scf
	ret

ShellKeeper_Init::
	ld a, $ff
	ld [wShellKeeperTime], a
	ld [wShellKeeperPicture], a
	xor a
	ld [wShellKeeperBank], a
	call ShellKeeper_Find
	ret c
	inc hl
	ld a, [hli]
	ld e, a
	ld d, [hl]
	ld hl, wOBJPalettes + 4 * 8
	ld bc, 4 * 8
	call CopyBytes
	; fall through: the keeper is there while the picture fades in

; Every frame, after BuildOAM
ShellKeeper_Draw::
	call ShellKeeper_Find
	ret c
	ld a, [hli]
	ld b, a
	inc hl                                     ; the palettes
	inc hl
	ld a, [hli]
	ld [wShellKeeperMaps], a
	ld a, [hli]
	ld [wShellKeeperMaps + 1], a
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a                                    ; the pictures
	ld a, [wShellKeeperTime]
	inc a
	cp b
	jr c, .got_time
	xor a
.got_time:
	ld [wShellKeeperTime], a
	ld b, a
.next_time:
	ld a, [hli]
	ld c, [hl]
	inc hl
	cp b
	jr z, .next_time
	jr c, .next_time
	ld l, c
	ld h, 0
	add hl, hl
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, [hli]
	ld e, a
	ld a, [hli]
	ld d, a                                    ; its tiles
	ld a, [hli]
	ld b, a                                    ; and how many
	ld a, [wShellKeeperPicture]
	sub c
	ld [wShellKeeperNew], a                    ; 0: the same as before
	jr z, .got_tiles
	ld a, c
	ld [wShellKeeperPicture], a
	ld a, [wShellKeeperBank]
	xor OAM_BANK1
	ld [wShellKeeperBank], a
	swap a
	rlca
	and 1
	ldh [rVBK], a
	ld c, b
	push hl
	ld hl, $0000
	call HDMACopy
	pop hl
.got_tiles:
	ld a, [hli]
	ld b, a
	ld de, wShadowOAM
.next_sprite:
	ld a, [de]                                 ; a free entry: BuildOAM fills them from the end or from the start, by turns
	or a
	jr z, .got_entry
	ld a, e
	add a, 4
	ld e, a
	cp LOW(wShadowOAMEnd)
	jr c, .next_sprite
	jr .show_map

.got_entry:
REPT 3
	ld a, [hli]
	ld [de], a
	inc e
ENDR
	ld a, [wShellKeeperBank]
	or [hl]
	inc hl
	ld [de], a
	inc e
	ld a, e
	cp LOW(wShadowOAMEnd)
	jr nc, .show_map
	dec b
	jr nz, .next_sprite
	; fall through

; The background's share of a new picture, if it has any: in the vertical blank that also shows the new sprites
.show_map:
IF SHELL_KEEPER_KLUBBA
	ld a, [wShellKeeperNew]
	or a
	ret z
	ld hl, wShellKeeperMaps
	ld a, [hli]
	ld h, [hl]
	ld l, a
	or h
	ret z
DEF KEEPER_MAP_SIZE EQU SHELL_KEEPER_ROWS * 32
	ld a, [wShellKeeperPicture]
	add a, a
	ASSERT KEEPER_MAP_SIZE == 256
	add a, h
	ld h, a                                    ; two maps' halves of 256 bytes for each picture
.wait_vblank:
	ldh a, [rLY]
	cp 145                                     ; its interrupt comes first
	jr c, .wait_vblank
	cp 150
	jr nc, .wait_vblank
	xor a
	ldh [rVBK], a
	call .copy                                 ; cells
	inc h
	ld a, 1
	ldh [rVBK], a                              ; attributes
.copy:
	ld a, h
	ldh [rHDMA1], a
	ld a, l
	ldh [rHDMA2], a
	ld a, HIGH($9800 + SHELL_KEEPER_ROW * 32)
	ldh [rHDMA3], a
	ld a, LOW($9800 + SHELL_KEEPER_ROW * 32)
	ldh [rHDMA4], a
	ld a, KEEPER_MAP_SIZE / 16 - 1
	ldh [rHDMA5], a                            ; at once
ENDC
	ret

SECTION "Shell game over", ROMX, BANK[$af]
ShellGameOverScreen::
	dw ShellGameOverPalettes, ShellGameOverMap, ShellGameOverTiles
ShellGameOverPalettes:
	INCBIN "build/gen/shell/gameover.pal"
ShellGameOverMap:
	INCBIN "build/gen/shell/gameover.map"
	ds ALIGN[4]
ShellGameOverTiles:
	INCBIN "build/gen/shell/gameover.tiles"
