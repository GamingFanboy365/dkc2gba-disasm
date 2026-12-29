; Rings of coins of the file menu: number of coins; for each its picture + 1, what it does and its words;
; then where B leads (coin and ring, $ff: nowhere) and the steps of a full turn.
; What a coin does: up to $0f another ring, $1x an option, $4x play that file, $8x an action (FE_Action_StickerBook...)
RingTable::
	dw 0, .files, .bonus, 0, 0, .options, 0, 0, 0, 0, .erase, .copy_from, .copy_to

.files:
	db 6
	db $31, $40, MODE_LABEL_SAVE               ; FE_SetSaveFileIcons puts the number on it if there is a file
	db $31, $41, MODE_LABEL_SAVE
	db $31, $42, MODE_LABEL_SAVE
	db $0a, MODE_RING_COPY_FROM, MODE_LABEL_COPY
	db $17, MODE_RING_ERASE, MODE_LABEL_ERASE
	db $22, MODE_RING_OPTIONS, MODE_LABEL_OPTIONS
	db $ff, 90

.options:
	db 3
	db $03, $10, MODE_LABEL_SFX
	db $12, $80, MODE_LABEL_MUSIC_TEST
	db $1d, MODE_RING_BONUS, MODE_LABEL_BONUS
	db $50 | MODE_RING_FILES, 90

.bonus:
	db 2
	db $45, $89, MODE_LABEL_FISHING
	db $0c, $8c, MODE_LABEL_HI_SCORE
	db $20 | MODE_RING_OPTIONS, 90

.erase:
	db 3
	db $28, $85, MODE_LABEL_ERASE
	db $29, $85, MODE_LABEL_ERASE
	db $39, $85, MODE_LABEL_ERASE
	db $40 | MODE_RING_FILES, 90

.copy_from:
	db 3
	db $28, $87, MODE_LABEL_COPY_FROM
	db $29, $87, MODE_LABEL_COPY_FROM
	db $39, $87, MODE_LABEL_COPY_FROM
	db $30 | MODE_RING_FILES, 90

.copy_to:
	db 3
	db $28, $88, MODE_LABEL_COPY_TO
	db $29, $88, MODE_LABEL_COPY_TO
	db $39, $88, MODE_LABEL_COPY_TO
	db $30 | MODE_RING_FILES, 90
