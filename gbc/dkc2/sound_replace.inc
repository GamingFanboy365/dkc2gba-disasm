; Which DKC2 song plays where the engine asks for one of the first game's songs
; ($00-$22; what those were for stands beside each).
DKC2SongReplacements::
	db SONG_DKC2_NONE ; $00: silence
	db SONG_DKC2_SnowboundLand ; $01: not used by the first game
	db SONG_DKC2_KlompsRomp ; $02: jungle, the first levels
	db SONG_DKC2_LockjawsSaga ; $03: water
	db SONG_DKC2_KrooksMarch ; $04: temple
	db SONG_DKC2_FunkyMissionComplete ; $05: logos (must end)
	db SONG_DKC2_CrocodileCacophony ; $06: Gang-Plank Galleon
	db SONG_DKC2_KannonsKlaim ; $07: caves
	db SONG_DKC2_ForestInterlude ; $08: forest
	db SONG_DKC2_BonusWin ; $09: bonus room won
	db SONG_DKC2_DiddyDefeated ; $0a: last Kong lost (Dixie's is chosen in PlaySong)
	db SONG_DKC2_TokenTango ; $0b: bonus rooms
	db SONG_DKC2_IntroStory ; $0c: not used
	db SONG_DKC2_SnowboundLand ; $0d: Slipslide Ride
	db SONG_DKC2_KRoolReturns ; $0e: title and menus
	db SONG_DKC2_CrocodileIsle ; $0f: world map
	db SONG_DKC2_KannonsKlaim ; $10: mines
	db SONG_DKC2_CrankysConga ; $11: Cranky
	db SONG_DKC2_HotHeadBop ; $12: factory
	db SONG_DKC2_DKRescued ; $13: ending
	db SONG_DKC2_FunkyMainMonkey ; $14: Funky, the map while flying
	db SONG_DKC2_JibJig ; $15: girders
	db SONG_DKC2_BossBossaNova ; $16: bosses
	db SONG_DKC2_BayouBoogie ; $17: forest
	db SONG_DKC2_SnowboundLand ; $18: ice
	db SONG_DKC2_GameOver ; $19: game over
	db SONG_DKC2_LostWorldAnthem ; $1a: not known
	db SONG_DKC2_KlubbasReveille ; $1b: not known
	db SONG_DKC2_LevelComplete ; $1c: (ends)
	db SONG_DKC2_BonusLose ; $1d: bonus room lost
	db SONG_DKC2_LevelComplete ; $1e: (ends)
	db SONG_DKC2_BonusWin ; $1f: (ends)
	db SONG_DKC2_SwankySwing ; $20: Candy's Challenge
	db SONG_DKC2_LevelComplete ; $21: (ends)
	db SONG_DKC2_NONE ; $22: silent
