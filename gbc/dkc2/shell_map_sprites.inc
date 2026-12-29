; The small sprites on the world map: dy, dx, tile, attributes; $80 ends. The tiles come from shell_maps.py.
WorldMapMetasprites::
	dw 0
	dw .diddy_head, .dixie_head, .kremling_head                     ; level done by Diddy, by Dixie, not done
	dw .cranky_head, .funky_head, .wrinkly_head, .swanky_head       ; $04 + shop type
	dw .diddy_right, .diddy_left, .dixie_right, .dixie_left, .plane_right, .plane_left
	dw .klubba_head, 0, 0, 0, 0, 0                                  ; (the first game's ship)
	dw .flight

.diddy_head:    db -8, -8, $00, $00, 0, 8, $02, $00, $80
.dixie_head:    db -8, -8, $04, $01, 0, 8, $06, $01, $80
.diddy_right:   db -8, -8, $08, $00, 0, 8, $0a, $00, $80
.diddy_left:    db -8, -8, $0a, $20, 0, 8, $08, $20, $80
.dixie_right:   db -8, -8, $0c, $01, 0, 8, $0e, $01, $80
.dixie_left:    db -8, -8, $0e, $21, 0, 8, $0c, $21, $80
.cranky_head:   db -8, -8, $10, $02, 0, 8, $12, $02, $80
.funky_head:    db -8, -8, $14, $04, 0, 8, $16, $04, $80
.wrinkly_head:  db -8, -8, $18, $06, 0, 8, $1a, $06, $80
.kremling_head: db -8, -8, $1c, $05, 0, 8, $1e, $05, $80
.swanky_head:   db -8, -8, $4c, $07, 0, 8, $4e, $07, $80
.klubba_head:   db -8, -8, $50, $05, 0, 8, $52, $05, $80
.plane_right:   db -8, -12, $46, $03, 0, 8, $48, $03, 0, 8, $4a, $03, $80
.plane_left:    db -8, -12, $4a, $23, 0, 8, $48, $23, 0, 8, $46, $23, $80
.flight:        db -4, -4, $40, $23, $80
	ds $416e - @                                                    ; code with fixed addresses follows
