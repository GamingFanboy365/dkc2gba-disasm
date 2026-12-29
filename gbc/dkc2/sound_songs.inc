; Song and sound effect numbers of the DKC2 build.
IF !DEF(SOUND_SONGS_INC)
DEF SOUND_SONGS_INC EQU 1

; Songs, for PlaySong (a), flow_play_song and the song byte of a level
; descriptor. The number is $23 plus the GBA game's own. "ends": plays once, so
; IsMusicPlaying tells when it is over. 0 stops the music.
DEF SONG_DKC2_NONE EQU $00
DEF SONG_DKC2_FIRST EQU $23
DEF SONG_DKC2_KRoolReturns           EQU $23 ; K. Rool Returns: title screen
DEF SONG_DKC2_CrocodileIsle          EQU $24 ; Welcome to Crocodile Isle: world map
DEF SONG_DKC2_KlompsRomp             EQU $25 ; Klomp's Romp: Pirate Panic, Gangplank Galley
DEF SONG_DKC2_JibJig                 EQU $26 ; Jib Jig: Mainbrace Mayhem, Topsail Trouble, Slime Climb
DEF SONG_DKC2_LockjawsSaga           EQU $27 ; Lockjaw's Saga: Lockjaw's Locker, Lava Lagoon, Glimmer's Galleon
DEF SONG_DKC2_SwankySwing            EQU $28 ; Swanky Swing: Swanky
DEF SONG_DKC2_SnakeyShanty           EQU $29 ; Snakey Shanty: Rattle Battle
DEF SONG_DKC2_BayouBoogie            EQU $2a ; Bayou Boogie: swamps
DEF SONG_DKC2_SchoolhouseHarmony     EQU $2b ; Schoolhouse Harmony: Wrinkly
DEF SONG_DKC2_CrankysConga           EQU $2c ; Cranky's Conga: Cranky
DEF SONG_DKC2_FunkyMainMonkey        EQU $2d ; Funky the Main Monkey: Funky, the map while flying
DEF SONG_DKC2_ForestInterlude        EQU $2e ; Forest Interlude: haunted forests
DEF SONG_DKC2_FlightOfTheZinger      EQU $2f ; Flight of the Zinger: hives
DEF SONG_DKC2_DixieGuitar            EQU $30 ; Dixie Guitar
DEF SONG_DKC2_DiddyBoomBox           EQU $31 ; Diddy Boom Box
DEF SONG_DKC2_ExpressoRacing         EQU $32 ; Expresso Racing
DEF SONG_DKC2_TokenTango             EQU $33 ; Token Tango: bonus rooms
DEF SONG_DKC2_SteelDrumRhumba        EQU $34 ; Steel Drum Rhumba: menus and minigames
DEF SONG_DKC2_BonusLose              EQU $35 ; Bonus Lose (ends)
DEF SONG_DKC2_BonusWin               EQU $36 ; Bonus Win (ends)
DEF SONG_DKC2_DixieDefeated          EQU $37 ; Dixie Defeated (ends)
DEF SONG_DKC2_DiddyDefeated          EQU $38 ; Diddy Defeated (ends)
DEF SONG_DKC2_IntroStory             EQU $39 ; Intro Story
DEF SONG_DKC2_Krockship              EQU $3a ; Krockship
DEF SONG_DKC2_BossBossaNova          EQU $3b ; Boss Bossa Nova: bosses
DEF SONG_DKC2_KannonsKlaim           EQU $3c ; Kannon's Klaim: mines
DEF SONG_DKC2_HotHeadBop             EQU $3d ; Hot-Head Bop: lava
DEF SONG_DKC2_StickerbrushSymphony   EQU $3e ; Stickerbrush Symphony: brambles
DEF SONG_DKC2_RunRambiRun            EQU $3f ; Run, Rambi! Run!
DEF SONG_DKC2_LostWorldAnthem        EQU $40 ; Lost World Anthem: map of the Lost World
DEF SONG_DKC2_BadBirdRag             EQU $41 ; Bad Bird Rag: races
DEF SONG_DKC2_DiscoTrain             EQU $42 ; Disco Train: roller coasters
DEF SONG_DKC2_KrooksMarch            EQU $43 ; Krook's March: castles
DEF SONG_DKC2_KlubbasReveille        EQU $44 ; Klubba's Reveille: Klubba
DEF SONG_DKC2_HauntedChase           EQU $45 ; Haunted Chase
DEF SONG_DKC2_SnowboundLand          EQU $46 ; In a Snowbound Land: ice
DEF SONG_DKC2_PrimalRave             EQU $47 ; Primal Rave: jungle
DEF SONG_DKC2_CrocodileCacophony     EQU $48 ; Crocodile Cacophony: K. Rool
DEF SONG_DKC2_DKRescued              EQU $49 ; Donkey Kong Rescued
DEF SONG_DKC2_KRool2                 EQU $4a ; K. Rool 2
DEF SONG_DKC2_GameOver               EQU $4b ; Game Over (ends)
DEF SONG_DKC2_LevelComplete          EQU $4c ; Level Complete (ends)
DEF SONG_DKC2_ExpressoVictory        EQU $4d ; Expresso Victory
DEF SONG_DKC2_ExpressoFail           EQU $4e ; Expresso Fail (ends)
DEF SONG_DKC2_FunkyMissionComplete   EQU $4f ; Funky Mission Complete (ends)
DEF SONG_DKC2_FunkyMissionFail       EQU $50 ; Funky Mission Fail (ends)
DEF SONG_DKC2_FunkysFlights          EQU $51 ; Funky's Flights
DEF SONG_DKC2_COUNT EQU 47

ENDC

; Sound effects of this port (streams: sound_sfx.inc). SFX_DKC2_X is the number,
; SFX_DKC2_X_CH the channel it is meant for (1-4). In code:
;	dkc2_sfx JUMP        ; changes a
; in an animation script:
;	anim_sfx SFX_DKC2_JUMP_CH, SFX_DKC2_JUMP
; Add 1 to the number to start it over an effect that is still playing.
; The first five replace effects of the first game that the engine plays for the
; same event.
DEF SFX_DKC2_COIN            EQU $06
DEF SFX_DKC2_COIN_CH         EQU 2
DEF SFX_DKC2_BARREL_BREAK    EQU $12 ; and $14
DEF SFX_DKC2_BARREL_BREAK_CH EQU 4
DEF SFX_DKC2_THROW           EQU $32
DEF SFX_DKC2_THROW_CH        EQU 2
DEF SFX_DKC2_HIT             EQU $3c ; and $36
DEF SFX_DKC2_HIT_CH          EQU 2
DEF SFX_DKC2_STOMP           EQU $5c
DEF SFX_DKC2_STOMP_CH        EQU 2
DEF SFX_DKC2_JUMP            EQU $9e
DEF SFX_DKC2_JUMP_CH         EQU 2
DEF SFX_DKC2_SPIN            EQU $a0
DEF SFX_DKC2_SPIN_CH         EQU 4
DEF SFX_DKC2_CARTWHEEL       EQU $a2
DEF SFX_DKC2_CARTWHEEL_CH    EQU 4
DEF SFX_DKC2_TEAM_UP         EQU $a4
DEF SFX_DKC2_TEAM_UP_CH      EQU 2
DEF SFX_DKC2_KREMKOIN        EQU $a6
DEF SFX_DKC2_KREMKOIN_CH     EQU 2
DEF SFX_DKC2_DK_BARREL       EQU $a8
DEF SFX_DKC2_DK_BARREL_CH    EQU 2
DEF SFX_DKC2_PEG_LEG         EQU $aa
DEF SFX_DKC2_PEG_LEG_CH      EQU 4
DEF SFX_DKC2_SPLASH          EQU $ac
DEF SFX_DKC2_SPLASH_CH       EQU 4
DEF SFX_DKC2_WATER           EQU $ae
DEF SFX_DKC2_WATER_CH        EQU 4
DEF SFX_DKC2_TICK            EQU $b0
DEF SFX_DKC2_TICK_CH         EQU 4
DEF SFX_DKC2_END             EQU $b2

MACRO dkc2_sfx
	ld a, SFX_DKC2_\1
	ld [wSFXQueue + SFX_DKC2_\1_CH - 1], a
ENDM

	INCLUDE "dkc2/sound_rooms.inc"
