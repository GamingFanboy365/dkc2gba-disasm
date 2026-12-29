; The small sprites on the world map: dy, dx, tile, attributes; $80 ends. The tiles come from shell_maps.py.
WorldMapMetasprites::
	dw 0
	dw .diddy_head, .dixie_head, .kremling_head                     ; level done by Diddy, by Dixie, not done
	dw .cranky_head, .funky_head, .wrinkly_head, .swanky_head       ; $04 + shop type
	dw .diddy_right, .diddy_left, .dixie_right, .dixie_left, .plane_right, .plane_left
	dw .klubba_head, 0, 0, 0, 0, 0                                  ; (the first game's ship)
	dw .flight

.diddy_head:    db -8, -8, $00, $04, 0, 8, $02, $04, $80
.dixie_head:    db -8, -8, $52, $02, 0, 8, $54, $02             ; the beret lies on top
                db 0, -8, $04, $07, 0, 8, $06, $07, $80
.diddy_right:   db -8, -8, $08, $04, 0, 8, $0a, $04, $80
.diddy_left:    db -8, -8, $0a, $24, 0, 8, $08, $24, $80
.dixie_right:   db -8, 0, $56, $02, 0, -8, $0c, $07, 0, 8, $0e, $07, $80
.dixie_left:    db -8, -8, $56, $22, 0, 0, $0e, $27, 0, 8, $0c, $27, $80
.cranky_head:   db -8, -8, $10, $01, 0, 8, $12, $00, $80
.funky_head:    db -8, -8, $4c, $02, 0, 8, $4e, $02
                db 0, -8, $14, $00, 0, 8, $16, $00, $80
.wrinkly_head:  db -8, -8, $18, $01, 0, 8, $1a, $01, $80
.kremling_head: db -8, -8, $1c, $05, 0, 8, $1e, $01, 0, 0, $50, $05, $80
.swanky_head:   db -8, -8, $58, $01, 0, 8, $5a, $01, $80
.klubba_head:   db -8, -8, $5c, $05, 0, 8, $5e, $05, $80
.plane_right:   db -8, -12, $46, $03, 0, 8, $48, $03, 0, 8, $4a, $03, $80
.plane_left:    db -8, -12, $4a, $23, 0, 8, $48, $23, 0, 8, $46, $23, $80
.flight:        db -4, -4, $40, $23, $80
	ds $416e - @                                                    ; code with fixed addresses follows
