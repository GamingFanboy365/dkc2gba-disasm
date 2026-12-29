; The sound effects that DKC2 needs and the first game lacks, or has a
; different sound for. All of them were written for this port in the driver's own
; format; none is taken from a ROM. Included in bank $02, in place of the
; original SFXTable: some effects of the first game are replaced, because the
; engine already plays them for the same event, and the rest get new numbers.
; The constants SFX_DKC2_* are in sound_songs.inc.

SFXTable::
	dw SFX_00, SFX_02, SFX_04, SFX_DKC2_Coin ; effects $00- ($06: bonus coin)
	dw SFX_08, SFX_0A, SFX_0C, SFX_0E ; effects $08-
	dw SFX_10, SFX_DKC2_BarrelBreak, SFX_DKC2_BarrelBreak, SFX_16 ; effects $10-
	dw SFX_18, SFX_1A, SFX_1C, SFX_1E ; effects $18-
	dw SFX_20, SFX_22, SFX_24, SFX_26 ; effects $20-
	dw SFX_28, SFX_2A, SFX_2C, SFX_2E ; effects $28-
	dw SFX_30, SFX_DKC2_Throw, SFX_34, SFX_DKC2_Hit ; effects $30-
	dw SFX_38, SFX_3A, SFX_DKC2_Hit, SFX_3E ; effects $38-
	dw SFX_40, SFX_42, SFX_44, SFX_46 ; effects $40-
	dw SFX_48, SFX_4A, SFX_4C, SFX_4E ; effects $48-
	dw SFX_50, SFX_52, SFX_54, SFX_56 ; effects $50-
	dw SFX_58, SFX_5A, SFX_DKC2_Stomp, SFX_5E ; effects $58-
	dw SFX_60, SFX_62, SFX_64, SFX_66 ; effects $60-
	dw SFX_68, SFX_6A, SFX_6C, SFX_6E ; effects $68-
	dw SFX_70, SFX_72, SFX_74, SFX_76 ; effects $70-
	dw SFX_78, SFX_7A, SFX_7C, SFX_7E ; effects $78-
	dw SFX_80, SFX_82, SFX_84, SFX_86 ; effects $80-
	dw SFX_88, SFX_8A, SFX_8C, SFX_8E ; effects $88-
	dw SFX_90, SFX_92, SFX_94, SFX_96 ; effects $90-
	dw SFX_98, SFX_9A, SFX_9C, SFX_DKC2_Jump ; effects $98-
	dw SFX_DKC2_Spin, SFX_DKC2_Cartwheel, SFX_DKC2_TeamUp, SFX_DKC2_Kremkoin ; effects $a0-
	dw SFX_DKC2_DKBarrel, SFX_DKC2_PegLeg, SFX_DKC2_Splash, SFX_DKC2_Water ; effects $a8-
	dw SFX_DKC2_Tick ; effect $b0
	ASSERT @ - SFXTable == SFX_DKC2_END

; a soft rising hop
SFX_DKC2_Jump::
	sfx_header 240, $80, $61, $80 ; speed, NRx1, NRx2, flags
	sfx_note F_3, 1
	sfx_note A_3, 1
	sfx_regs $80, $72, $80
	sfx_note C_4, 1
	sfx_note E_4, 1
	sfx_regs $80, $51, $80
	sfx_note G_4, 1
	sfx_note B_4, 3
	sfx_end

; landing on an enemy: a thud, then the bounce back up
SFX_DKC2_Stomp::
	sfx_header 240, $80, $f1, $80 ; speed, NRx1, NRx2, flags
	sfx_note G_3, 1
	sfx_note Ds3, 1
	sfx_note B_2, 1
	sfx_note G_2, 2
	sfx_regs $40, $a2, $80
	sfx_note C_3, 1
	sfx_note F_3, 1
	sfx_note B_3, 1
	sfx_regs $40, $72, $80
	sfx_note E_4, 1
	sfx_note A_4, 1
	sfx_note D_5, 4
	sfx_end

; Dixie's hair, two beats of the blades; start it again while she spins
; (noise channel)
SFX_DKC2_Spin::
	sfx_header 240, $00, $29, $80 ; speed, NRx1, NRx2, flags
	sfx_note 69, 3
	sfx_regs $00, $61, $80
	sfx_note 67, 4
	sfx_regs $00, $29, $80
	sfx_note 69, 3
	sfx_regs $00, $61, $80
	sfx_note 67, 4
	sfx_end

; the cartwheel or roll: one swish, up and away (noise channel)
SFX_DKC2_Cartwheel::
	sfx_header 240, $00, $39, $80 ; speed, NRx1, NRx2, flags
	sfx_note 71, 2
	sfx_note 70, 2
	sfx_regs $00, $81, $80
	sfx_note 69, 2
	sfx_note 68, 2
	sfx_regs $00, $61, $80
	sfx_note 67, 6
	sfx_end

; one Kong climbs on the other's shoulders
SFX_DKC2_TeamUp::
	sfx_header 208, $80, $a2, $80 ; speed, NRx1, NRx2, flags
	sfx_note E_4, 2
	sfx_note A_4, 2
	sfx_regs $80, $92, $80
	sfx_note E_5, 2
	sfx_regs $80, $41, $80
	sfx_note E_5, 4
	sfx_end

; throwing the Kong or a barrel: a whistle that rises and falls
SFX_DKC2_Throw::
	sfx_header 240, $80, $81, $80 ; speed, NRx1, NRx2, flags
	sfx_note A_4, 1
	sfx_note Cs5, 1
	sfx_note F_5, 1
	sfx_note A_5, 1
	sfx_regs $80, $82, $80
	sfx_note B_5, 2
	sfx_regs $80, $61, $80
	sfx_note A_5, 1
	sfx_note F_5, 1
	sfx_note Cs5, 1
	sfx_regs $80, $41, $80
	sfx_note A_4, 3
	sfx_end

; staves flying apart: a crack, then lighter knocks (noise channel)
SFX_DKC2_BarrelBreak::
	sfx_header 240, $00, $f1, $80 ; speed, NRx1, NRx2, flags
	sfx_note 81, 2
	sfx_regs $00, $e2, $80
	sfx_note 74, 6
	sfx_regs $00, $a1, $80
	sfx_note 73, 5
	sfx_note 70, 4
	sfx_regs $00, $71, $80
	sfx_note 73, 5
	sfx_regs $00, $41, $80
	sfx_note 70, 8
	sfx_end

; banana coin
SFX_DKC2_Coin::
	sfx_header 224, $40, $a1, $80 ; speed, NRx1, NRx2, flags
	sfx_note D_6, 2
	sfx_note Fs6, 2
	sfx_regs $40, $b2, $80
	sfx_note A_6, 5
	sfx_regs $40, $52, $80
	sfx_note A_6, 8
	sfx_end

; Kremkoin: heavier than the banana coin, with a chord run up
SFX_DKC2_Kremkoin::
	sfx_header 208, $80, $c1, $80 ; speed, NRx1, NRx2, flags
	sfx_note G_4, 2
	sfx_note As4, 2
	sfx_note D_5, 2
	sfx_note G_5, 2
	sfx_note As5, 2
	sfx_regs $80, $c3, $80
	sfx_note D_6, 12
	sfx_regs $80, $52, $80
	sfx_note D_6, 10
	sfx_end

; the other Kong comes out of the DK barrel
SFX_DKC2_DKBarrel::
	sfx_header 208, $40, $c2, $80 ; speed, NRx1, NRx2, flags
	sfx_note C_4, 2
	sfx_note F_4, 2
	sfx_note A_4, 2
	sfx_note C_5, 4
	sfx_note A_4, 2
	sfx_regs $40, $c2, $80
	sfx_note C_5, 10
	sfx_regs $40, $42, $80
	sfx_note C_5, 8
	sfx_end

; Klomp's wooden leg on the deck (noise channel)
SFX_DKC2_PegLeg::
	sfx_header 240, $00, $91, $80 ; speed, NRx1, NRx2, flags
	sfx_note 84, 2
	sfx_regs $00, $51, $80
	sfx_note 73, 4
	sfx_end

; into the water or out of it (noise channel)
SFX_DKC2_Splash::
	sfx_header 240, $00, $c1, $80 ; speed, NRx1, NRx2, flags
	sfx_note 87, 2
	sfx_regs $00, $a2, $80
	sfx_note 86, 4
	sfx_regs $00, $72, $80
	sfx_note 81, 5
	sfx_regs $00, $42, $80
	sfx_note 80, 6
	sfx_end

; a second of the clock in a bonus room (noise channel)
SFX_DKC2_Tick::
	sfx_header 240, $00, $61, $80 ; speed, NRx1, NRx2, flags
	sfx_note 68, 1
	sfx_regs $00, $31, $80
	sfx_note 65, 2
	sfx_end

; the water rises or falls: a low rush that swells and goes, played over and
; over (noise channel)
SFX_DKC2_Water::
	sfx_header 240, $00, $1b, $80 ; speed, NRx1, NRx2, flags
	sfx_note 73, 20
	sfx_regs $00, $64, $80
	sfx_note 73, 24
	sfx_end

; a Kong is hit
SFX_DKC2_Hit::
	sfx_header 240, $80, $f2, $80 ; speed, NRx1, NRx2, flags
	sfx_note C_5, 1
	sfx_note E_5, 2
	sfx_note C_5, 1
	sfx_note Gs4, 1
	sfx_regs $80, $c3, $80
	sfx_note F_4, 1
	sfx_note D_4, 2
	sfx_note B_3, 2
	sfx_regs $80, $82, $80
	sfx_note Gs3, 3
	sfx_note F_3, 5
	sfx_end

