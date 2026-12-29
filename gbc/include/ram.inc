; RAM variables (generated from tools/ramnames.py).
; The main game, the front end (banks $F0-$FE) and Funky's Fishing
; (banks $50+) each have their own memory map: w/h names are the main
; game's, wFE_/hFE_ the front end's, wCranky_/hCranky_ Crosshair
; Cranky's and wFishing_/hFishing_ Funky's Fishing's. Save RAM (s)
; means the same to all of them.

IF !DEF(RAM_INC)
DEF RAM_INC EQU 1

; WRAM
DEF wShadowOAM             EQU $c000 ; (160 bytes) sprite attributes, copied to OAM by DMA
DEF wShadowOAMEnd          EQU $c0a0 ; end of wShadowOAM
DEF wBGPalettes            EQU $c100 ; (128 bytes) 8 BG palettes as the level or screen defines them
DEF wOBJPalettes           EQU $c180 ; (128 bytes) 8 OBJ palettes (slots handed out by AllocObjPalette)
DEF wBGPalettesOut         EQU $c200 ; (128 bytes) wBGPalettes after brightness, uploaded to the LCD
DEF wOBJPalettesOut        EQU $c280 ; (128 bytes) wOBJPalettes after brightness
DEF wRandomState           EQU $c300 ; (3 bytes) Random's seed, $ff $ff $f8 at power-on
DEF wFlowPointer           EQU $c303 ; (2 bytes) next command of the flow script (bank $0d), RunFlowScript
DEF wFlowArg1              EQU $c305 ; first argument of the current state: fade flags, song, wait timer (low)
DEF wFlowArg2              EQU $c306 ; second argument: fade brightness, wait timer (high)
DEF wFlowArg3              EQU $c307 ; third argument
DEF wSaveFile              EQU $c309 ; save file in use (0-2; 3 = the system record); its record is at sSaveFile0 + $40 * n
DEF wWorld                 EQU $c30a ; current world map (0-7), from the location table at $05:491e
DEF wMapLocation           EQU $c30b ; current location on the world map
DEF wLevel                 EQU $c30c ; current level number; also the location type at a shop
DEF wLanguage              EQU $c30d ; language; the text bank is $10 + wLanguage
DEF wGameModeBit           EQU $c30e ; which bit of a level's save byte a clear sets: 1 normally, 2 with the DK Barrels option, 4 with the Star Barrels option (sOptions bits 0 and 1)
DEF wKongs                 EQU $c30f ; bit 0: Diddy leads (else DK), bit 1: the partner Kong is along, bit 3: riding an animal, bits 4-5: which (Rambi, Expresso, Enguarde, Winky)
DEF wMapFlags              EQU $c310 ; bits 0-2: set by the first visit to each shop: 0 Cranky (cleared again at a level clear), 1 Candy, 2 Funky, bit 3: King K. Rool's fake defeat has happened, bit 4: King K. Rool beaten (leaving the level plays Flow_Ending), bit 5: the file is at 101% (Cranky's Cabin then gives a special message), bit 6: a level was newly cleared, bit 7: flying with Funky's Flights (double speed, the barrel plane's sprite)
DEF wPaletteUpdate         EQU $c311 ; bit 0: upload BG, bit 1: upload OBJ, bit 2: fade mode
DEF wPaletteBrightness     EQU $c312
DEF wAnimalTokens          EQU $c313 ; (4 bytes) animal tokens held, one byte per animal; three start an animal bonus
DEF wAnimalTokensPending   EQU $c317 ; (4 bytes) animal tokens collected in this level, added to wAnimalTokens when it ends
DEF wBananas               EQU $c31b ; banana count (BCD); 100 give an extra life
DEF wBananasPending        EQU $c31c ; bananas collected but still flying to the counter
DEF wLives                 EQU $c31d ; lives (BCD); LoseLife takes it from 0 to $ff when the last one is lost: game over
DEF wLivesOver99           EQU $c31e ; extra lives beyond 99
DEF wLivesPending          EQU $c31f ; extra lives collected but not yet added
DEF wStickers              EQU $c320 ; stickers found (BCD)
DEF wMusicTempoCounter     EQU $c321 ; music tempo accumulator; a carry is a music tick
DEF wMusicTempo            EQU $c322 ; added to wMusicTempoCounter every frame (from the song's tempo)
DEF wMusicTick             EQU $c323 ; bit 7 set on frames the music advances
DEF wMusicSweep            EQU $c324 ; NR10 value for the music (MusCmd_Sweep)
DEF wMusicBank             EQU $c327 ; ROM bank of the song playing
DEF wSong                  EQU $c328 ; song playing; PlaySong ignores a request for it
DEF wSFXQueue              EQU $c329 ; (4 bytes) sound effect to start on each of the four SFX slots, 0 = none (StartQueuedSFX)
DEF wVBlankTrampoline      EQU $c32d ; (3 bytes) jp to the VBlank handler of the current state
DEF wLCDTrampoline         EQU $c330 ; (3 bytes) jp to the LCD (STAT) handler
DEF wOldFarCallTrampoline  EQU $c333 ; (3 bytes) jp used by OldFarCall
DEF wFrameCounter          EQU $c336 ; (2 bytes) counts frames; wraps at $0e00 (one minute) into wPlayTimeMinutes
DEF wPlayTimeMinutes       EQU $c338 ; play time minutes (BCD)
DEF wPlayTimeHours         EQU $c339 ; play time hours (BCD)
DEF wFileSummaries         EQU $c340 ; (12 bytes) files 0-2 for the front end: completion (word), hours, minutes (Save_ComputeSummaries)
DEF wMapColumnBuffer       EQU $c380 ; (64 bytes) tile and attribute pairs of the BG column to write (WriteScrollEdges)
DEF wMapRowBuffer          EQU $c3c0 ; (64 bytes) tile and attribute pairs of the BG row to write
DEF wObjectFreeList        EQU $c400 ; (64 bytes) stack of free object slot offsets (words)
DEF wObjectFreeCount       EQU $c440 ; number of entries in wObjectFreeList
DEF wHUDFlags              EQU $c441 ; panels to show: bit 0 lives, bit 1 bananas, bit 2 the item panel, bits 4-7 which item ($4x KONG letter, $5x bonus coin, $6x sticker, else the animal token); a collected item waits while bit 2 is still set
DEF wHUDState              EQU $c442 ; bit 0 lives, bit 1 bananas, bit 2 item panel: set while that panel is on screen
DEF wLevelFlags            EQU $c443 ; bit 0: paused, bit 1: leave the level, bit 2: game over, bit 3: on to another area (State_LoadLevel), bit 6: restart (State_EnterLevel), bit 4: pausing allowed, bit 5: leaving from the pause screen allowed, bit 7: three animal tokens collected
DEF wEntranceKind          EQU $c444 ; last byte of the entrance record; low nibble 2 = arrived by mine cart
DEF wLevelKind             EQU $c445 ; first byte of the level descriptor; bits 0-2 the level type (4 Stop & Go, 5 Loopy Lights, 6 flickering lights, 7 snowflakes), bits 4-6 the animal bonus
DEF wLevelTimer            EQU $c446 ; (2 bytes) per-level counter: Stop & Go and lights timers, mine cart fuel, animal bonus tokens, the text timer in shops
DEF wItemsInFlight         EQU $c448 ; collected items still flying to the HUD
DEF wLevelEntrance         EQU $c449 ; (2 bytes) pointer to the current LevelEntrance record (bank $04)
DEF wReturnEntrance        EQU $c44b ; (2 bytes) entrance to go back to when leaving a bonus level
DEF wShopExit              EQU $c44d ; shop result: $ff leave, $fe fly away (Funky's Flights); until then the step the talk has reached (Shop_Update)
DEF wShopState             EQU $c44e ; per shop: Candy's, 1 if this world's bonus coin is taken; Cranky's, hints given (5-8 pick the closing ones); Funky's, 0 = take the flight (Shop_Leave)
DEF wLastRandom            EQU $c44f ; last text number LoadRandomText picked, so that the next differs
DEF wCameraPlayerX         EQU $c450 ; where the camera keeps the player across the screen
DEF wCameraPlayerY         EQU $c451 ; where the camera keeps the player down the screen
DEF wCameraShiftX          EQU $c452 ; (2 bytes) extra camera X offset, eased back to 0
DEF wCameraShiftY          EQU $c454 ; (2 bytes) extra camera Y offset, eased back to 0
DEF wCameraGroundY         EQU $c456 ; (2 bytes) height of the ground the player last stood on, followed by the camera
DEF wMapRowDest            EQU $c458 ; (2 bytes) BG map address of the row in wMapRowBuffer
DEF wMapColumnDest         EQU $c45a ; low byte of the BG map address of the column in wMapColumnBuffer; $ff = none
DEF wCameraRegion          EQU $c45c ; (16 bytes) camera region record (bank $06): left, right, top, bottom edges; while a map loads, its first word points to the map's regions
DEF wSpawnRangeX           EQU $c46c ; (4 bytes) left and right edge of the area objects spawn in
DEF wSpawnRangeY           EQU $c470 ; (4 bytes) top and bottom edge of the spawn area
DEF wDespawnRangeX         EQU $c474 ; (4 bytes) left and right edge of the area objects stay alive in
DEF wDespawnRangeY         EQU $c478 ; (4 bytes) top and bottom edge of that area
DEF wSnowflakes            EQU $c480 ; (128 bytes) snowflake positions (Snowflakes)
DEF wRasterTable           EQU $c500 ; (256 bytes) LYC and scroll values per screen split (world map)
DEF wMapKongFlags          EQU $c600 ; bit 1: the Kong faces left
DEF wMapScrollX            EQU $c601 ; world map scroll, in columns
DEF wMapScrollMax          EQU $c602 ; rightmost scroll of this world map
DEF wMapUnused_c603        EQU $c603 ; copied from the world map record, never read
DEF wMapNodes              EQU $c604 ; (2 bytes) pointer to the world map's node table (4 bytes a node: x, y, ...)
DEF wMapColumnToDraw       EQU $c606 ; next BG column DrawWorldMapColumn draws
DEF wMapBossesBeaten       EQU $c607 ; worlds whose boss is beaten (0-6), counted by WorldMap_SetUpMarkers on DK Isle; picks the size of King K. Rool's galleon (metasprite $0d + n). On Crosshair Cranky's island (map 7) it is 6 once Gang-Plank Galleon is beaten on any file, which shows the galleon there: the Galleon Gunner node
DEF wMapNode               EQU $c608 ; node the Kong stands at or walks to
DEF wMapKongXVel           EQU $c609 ; (2 bytes) X step per frame while walking (AddSignedWordTo24 onto wMapKongX)
DEF wMapKongX              EQU $c60b ; (3 bytes) Kong's X: fraction, then pixels (word)
DEF wMapKongYVel           EQU $c60e ; (2 bytes) Y step per frame while walking
DEF wMapKongY              EQU $c610 ; (3 bytes) Kong's Y: fraction, then pixels
DEF wMapPath               EQU $c613 ; (2 bytes) next byte of the path being walked ($ff ends it)
DEF wMapStepFrames         EQU $c615 ; frames left in the current step
DEF wMapNodeSong           EQU $c616 ; song of the node last entered; $ff after loading the map
IF DEF(DKC2)
DEF wMapScrollMaxY         EQU $c603 ; lowest scroll of this world map
DEF wMapSCY                EQU $c606 ; rSCY that goes with the sprites of this frame (hMapSCX: rSCX)
DEF wMapScrollY            EQU $c617 ; world map scroll downwards; wMapScrollX is that to the right
ENDC
DEF wTitlePalettes         EQU $ce00 ; (64 bytes) title BG palettes with the swaps for the current scroll applied
DEF wTitlePaletteSwaps     EQU $cf00 ; (96 bytes) palette swap list (scroll line, source*8, $80 | slot*8), $ff-terminated
DEF wTitleScrollY          EQU $cf60 ; title picture scroll, copied to rSCY
DEF wTitleTimer            EQU $cf61 ; frames left in the current step
DEF wTitleStep             EQU $cf62 ; step of the title sequence: fade in, wait, scroll, fade out...
DEF wTitleSwapPos          EQU $cf63 ; next swap RasterLCDHandler applies this frame
DEF wTitleSwapStart        EQU $cf64 ; first swap below the top of the screen
DEF wTitleBrightness       EQU $cf65 ; fade level of the title
DEF wTimerTrampoline       EQU $cff7 ; (3 bytes) jp to the timer interrupt handler
DEF wSerialTrampoline      EQU $cffa ; (3 bytes) jp to the serial interrupt handler
DEF wJoypadTrampoline      EQU $cffd ; (3 bytes) jp to the joypad interrupt handler
DEF wWRAMX                 EQU $d000 ; start of the switchable WRAM bank: map data (banks 1-3, 5-7), sound channels (bank 4), screen maps being loaded
DEF wMusicChannelActive    EQU $d01f ; WRAM bank 4: nonzero while music channel 1 plays; channels 2-4 are $100 apart
DEF wTextBuffer            EQU $d020 ; LoadTextString's output
DEF wMusicSweepActive      EQU $d039 ; WRAM bank 4: nonzero while channel 1 uses its own sweep
DEF wBonusesFound          EQU $d400 ; (256 bytes) WRAM bank 4: per level two words, bonuses found and their union (compared with LevelBonusMasks)
DEF wPlatforms             EQU $d500 ; (126 bytes) WRAM bank 4: platforms objects can stand on this frame
DEF wPlatformsNext         EQU $d57e ; (126 bytes) WRAM bank 4: platforms registered during this frame
DEF wPlatformsNextSize     EQU $d5fc ; bytes in wPlatformsNext
DEF wPlatformsCount        EQU $d5fd ; entries in wPlatforms
DEF wPlatformsNextCount    EQU $d5fe ; entries in wPlatformsNext
DEF wObjPaletteSlots       EQU $d600 ; (128 bytes) WRAM bank 4: OBJ palette slot of each preloaded palette
DEF wFreeObjPaletteSlots   EQU $d680 ; (8 bytes) WRAM bank 4: OBJ palette slots not taken by the preload list
DEF wTileAnimBuffer        EQU $d800 ; (1024 bytes) WRAM bank 4: the animal bonus mask, tiles of animated objects

; Other uses of the same WRAM (ld h, $c5 and the like)
DEF wSpriteLayer0          EQU $c500 ; (256 bytes) in levels: sprites of layer 0 (front), merged into wShadowOAM
DEF wSpriteLayer1          EQU $c600 ; (256 bytes) in levels: layer 1
DEF wSpriteLayer2          EQU $c700 ; (256 bytes) in levels: layer 2 (back)
DEF wMapNodeState          EQU $c800 ; (256 bytes) on the world map: a byte per node, the marker drawn on it (0 = none); $ff ends the list
DEF wRareLogoBuffer        EQU $c800 ; (2048 bytes) while the Rare logo shows: tiles and map being built (bank $0d)
DEF wMapNodeExits          EQU $c900 ; (256 bytes) on the world map: a byte per node. Bits 4-7: buttons that lead out of it (as in hJoyHeld); bit 0: every bonus of the level found or the bonus coin taken; it changes the colour of the node's name
DEF wMapNodePaths          EQU $ca00 ; (256 bytes) on the world map: a byte per node, the paths drawn from it (WorldMap_GetPathBits)
DEF wSoundChannel1         EQU $d000 ; (256 bytes) WRAM bank 4: state of sound channel 1, music and its sound effect; 2-4 follow, $100 bytes apart
DEF wSoundChannel2         EQU $d100 ; (256 bytes) 
DEF wSoundChannel3         EQU $d200 ; (256 bytes) 
DEF wSoundChannel4         EQU $d300 ; (256 bytes) 
DEF wLevelObjStrings       EQU $d800 ; (2048 bytes) WRAM bank 4, in levels: 16 bytes per level object, copied by LoadLevelObjects (a banana string's rows)

; Front end (banks $F0-$FE): shared by the menus and Crosshair Cranky
DEF wFE_ShadowOAM          EQU $c000 ; (160 bytes) front end's sprite attributes, copied to OAM by FE_OAMDMA
DEF wFE_FarBank            EQU $c800 ; ROM bank FE_FarCopy, FE_FarReadWord/Byte and the HDMA helpers read from
DEF wFE_SavedSP            EQU $c801 ; (2 bytes) stack pointer kept while FE_UploadPalettes pops colours off the palette buffers
DEF wFE_GameSP             EQU $c803 ; (2 bytes) the main game's stack pointer, saved by FE_Enter
DEF wFE_Language           EQU $c805 ; 0 English, 1 German, 2 French, 3 Italian, 4 Spanish
DEF wFE_BGPalettes         EQU $c806 ; (64 bytes) front end's BG palettes as uploaded
DEF wFE_OBJPalettes        EQU $c846 ; (64 bytes) front end's OBJ palettes as uploaded
DEF wFE_StackTop           EQU $cff6 ; the front end's stack (FE_Enter)
DEF wFE_FadePalettes       EQU $da00 ; (128 bytes) palette colours being faded, as R, G, B bytes (FE_FadePaletteStep)
DEF wFE_SavedHRAM          EQU $df00 ; (128 bytes) the main game's HRAM, kept while the front end runs (FE_SaveHRAM)
DEF hFE_VBlankFlag         EQU $ff80 ; set to 1 by the front end's VBlank handlers; loops wait for it
DEF hFE_ROMBank            EQU $ff81 ; current ROM bank (far calls push and restore it)
DEF hFE_Scratch            EQU $ff82 ; (5 bytes) scratch shared by most routines: counts, fade steps, sprite numbers
DEF hFE_JoyInput           EQU $ff91 ; buttons newly pressed (FE_ReadJoypadPressed) or held (FE_ReadJoypadHeld)
DEF hFE_JoyHeld            EQU $ff92 ; buttons held
DEF hFE_JoyPrevious        EQU $ff93 ; buttons held the frame before
DEF hFE_RandomState        EQU $ff94 ; (4 bytes) FE_Random's state (FE_SeedRandom)
DEF hFE_Scratch2           EQU $ff98 ; (2 bytes) scratch: sprite position and attributes while placing sprites, box sizes
DEF hFE_FrameCounter       EQU $ff9a ; counts menu frames; seeds FE_Random when a game starts
DEF hFE_FarCallBank        EQU $ff9b ; bank FarCall_A_HL was asked for

; Front end: the menus (banks $F0-$F4)
DEF wFE_RingSize           EQU $c960 ; items on the current ring (2-5)
DEF wFE_RingAngle          EQU $c961 ; the ring's rotation, in steps from 0 to wFE_RingSteps - 1
DEF wFE_RingIcons          EQU $c962 ; (5 bytes) picture of each item
DEF wFE_RingLabels         EQU $c967 ; (5 bytes) label of each item
DEF wFE_RingItem           EQU $c96c ; item in front
DEF wFE_RingSteps          EQU $c96d ; steps in a full turn of the ring (the last byte of its RingTable record: 90 or 72)
DEF wFE_Ring               EQU $c96e ; current ring (RingTable index)
DEF wFE_ChosenFile         EQU $c96f ; save file picked to erase or copy to
DEF wFE_RingActions        EQU $c970 ; (5 bytes) action byte of each item (see the README)
DEF wFE_ParentRing         EQU $c975 ; ring B goes back to
DEF wFE_OptionSFX          EQU $c976 ; SFX option, toggled by ring action $10: 1 = sound effects off (sOptions bit 2)
DEF wFE_OptionDKBarrels    EQU $c977 ; DK Barrels option, ring action $12 (sOptions bit 0)
DEF wFE_OptionStarBarrels  EQU $c978 ; Star Barrels option, ring action $11 (sOptions bit 1)
DEF wFE_OptionTitle        EQU $c979 ; option 3, 0-4, shown as a digit 1-5 beside the fifth Options item; retail's ring has no fifth item (the kiosk demo's has one, TITLE) and nothing else reads it
DEF wFE_FileInfoDigits     EQU $c97a ; (7 bytes) digits shown for a save file: completion and play time (FE_ReadSaveFileStatus)
DEF wFE_EntryMode          EQU $c981 ; how the front end was entered (d): 0 main menu, 1 language select, 2 Crosshair Cranky, 3 Cranky unlocked message
DEF wFE_EntryArg           EQU $c982 ; second entry argument (e)
DEF wFE_CopySource         EQU $c983 ; save file copied from
DEF wFE_CopyDest           EQU $c984 ; save file copied to
DEF wFE_SoundTestEffect    EQU $c986 ; sound effect picked in the sound test (0-71, SoundTestEffects index)
DEF wFE_StickerPage        EQU $c988 ; Sticker Book page (0-4, wrapping around)
DEF wFE_MenuChoice         EQU $c989 ; option chosen in a menu (3 = Are you sure?)
DEF wFE_GridMoves          EQU $c98a ; (4 bytes) item reached by up, down, left and right ($ff = none): Sticker Book and Make Flag keyboard
DEF wFE_GridCursor         EQU $c98e ; (2 bytes) cursor sprite position (x, y)
DEF wFE_GridCursorSize     EQU $c990 ; (2 bytes) cursor's width and height
DEF wFE_Sticker            EQU $c992 ; sticker selected
DEF wFE_StickerSlot        EQU $c993 ; slot of the selected sticker on the page
DEF wFE_MenuCursor         EQU $c994 ; highlighted option of a menu or yes/no box
DEF wFE_MenuSize           EQU $c995 ; options in that menu
DEF wFE_MapCell            EQU $c996 ; (2 bytes) tile and attribute read by FE_GetMapCell
DEF wFE_StickerScroll      EQU $c998 ; Sticker Book scroll
DEF wFE_StickerText        EQU $c999 ; text shown for the sticker
DEF wFE_FilesUsed          EQU $c99a ; (3 bytes) nonzero for each save file in use
DEF wFE_ViewItem           EQU $c99d ; item shown in View Items
DEF wFE_ViewItemDrawn      EQU $c99e ; item last drawn
DEF wFE_ViewScroll         EQU $c99f ; View Items scroll position
DEF wFE_FlagKey            EQU $c9a0 ; Make Flag keyboard key selected
DEF wFE_FlagLine           EQU $c9a1 ; banner line being typed (0 or 1)
DEF wFE_FlagLengths        EQU $c9a2 ; (2 bytes) characters typed on each line
DEF wFE_FlagLine1Pointer   EQU $c9a4 ; (2 bytes) printing position in line 1
DEF wFE_FlagLine2Pointer   EQU $c9a6 ; (2 bytes) printing position in line 2
DEF wFE_BannerLine1        EQU $c9a8 ; (2 bytes) banner buffer position of line 1
DEF wFE_BannerLine2        EQU $c9aa ; (2 bytes) banner buffer position of line 2
DEF wFE_FlagLine1Char      EQU $c9ac ; character being printed on line 1 ($87 = end, $88 = start)
DEF wFE_FlagLine2Char      EQU $c9ad
DEF wFE_Choice             EQU $c9ae ; choice on a sideways menu: language, print darkness...
DEF wFE_BannerBorder       EQU $c9b0 ; border picked for the banner
DEF wFE_FlagText1          EQU $c9b1 ; (19 bytes) Make Flag line 1, ending in $87
DEF wFE_FlagText2          EQU $c9c4 ; (19 bytes) Make Flag line 2
DEF wFE_Unused_c9d7        EQU $c9d7 ; (2 bytes) cleared by FE_Main, never read
DEF wFE_VBlankTimerActive  EQU $c9d9 ; nonzero while wFE_VBlankTimer counts down
DEF wFE_AttrPass           EQU $c9da ; VRAM bank FE_WriteScreen is writing
DEF wFE_AttrSource         EQU $c9db ; (2 bytes) 
DEF wFE_Product            EQU $c9dc ; (3 bytes) FE_Multiply16's result
DEF wFE_Multiplier         EQU $c9e0 ; (2 bytes) FE_Multiply16's operand
DEF wFE_ProductSign        EQU $c9e2 ; bit 7: negative result
DEF wFE_VBlankTimer        EQU $c9e3 ; (2 bytes) frames counted down by the VBlank handler
DEF wFE_Letter             EQU $c9e5 ; letter shown in Alphabet (0-$33)
DEF wFE_PrinterInitPacket  EQU $c9e6 ; (10 bytes) Game Boy Printer packets, built by FE_Printer_InitPackets
DEF wFE_PrinterPrintPacket EQU $c9f0 ; (14 bytes) 
DEF wFE_PrinterEmptyDataPacket EQU $c9fe ; (10 bytes) data packet of length 0: end of the picture
DEF wFE_PrinterDataHeader  EQU $ca08 ; (10 bytes) header of a data packet; starts out as the status request
DEF wFE_PrinterData        EQU $ca12 ; (640 bytes) 640 bytes of tile data for one data packet
DEF wFE_PrinterStatus      EQU $cc9c ; (2 bytes) the two status bytes the printer answered
DEF wFE_PrinterBusy        EQU $cc9e ; set while a packet is being sent
DEF wFE_PrintPalette       EQU $cc9f ; palette byte of the print command
DEF wFE_PrintDarkness      EQU $cca0 ; exposure byte of the print command (Make Flag darkness menu)
DEF wFE_PrintRows          EQU $cca1 ; tile rows left to send ($12 to start with, two a packet)
DEF wFE_PrintSheets        EQU $cca2 ; (2 bytes) print command: number of sheets, then the margins
DEF wFE_PrintTiles         EQU $cca5 ; (3 bytes) bank and address of the tiles being printed
DEF wFE_StickerPageRecord  EQU $cca8 ; (3 bytes) sticker page being printed: three bytes of its record
DEF wFE_PrinterRetries     EQU $ccab
DEF wFE_PrinterSending     EQU $ccac ; nonzero while the serial handler sends a packet
DEF wFE_PrinterPacketPos   EQU $ccad ; (2 bytes) next byte of the packet being sent
DEF wFE_PrinterPacketLeft  EQU $ccaf ; (2 bytes) bytes left in it
DEF wFE_PrinterError       EQU $ccb1 ; error found in the status (FE_Printer_DecodeStatus)
DEF wFE_PrinterErrorText   EQU $ccb2 ; (2 bytes) message shown for it
DEF wFE_PrinterErrorText2  EQU $ccb4 ; (2 bytes) 
DEF wFE_PrinterTickOn      EQU $ccb7 ; while set, FE_VBlank_Link sets wFE_PrinterTick every frame
DEF wFE_PrinterTick        EQU $ccb8 ; set by the VBlank handler while wFE_PrinterTickOn is set; the print loops wait on it
DEF wFE_PrintDelay         EQU $ccb9 ; frames to wait between bands
DEF wFE_LinkResults        EQU $cf80 ; results the two Game Boys exchange after link Funky's Fishing
DEF wFE_ScreenBuffer       EQU $d000 ; (2048 bytes) WRAMX: the screen being built (attributes, tile numbers at +$400), banner pieces, score digits
DEF wFE_SavedState         EQU $d700 ; (1920 bytes) copy of $c800-$cf7f kept while a game is played (FE_SaveState)
DEF wFE_SavedBGMap         EQU $d800 ; (2048 bytes) copy of wFE_ScreenBuffer (FE_SaveBGMap)
DEF wFE_GradientColours    EQU $db00 ; (80 bytes) WRAMX bank 1: a colour per screen line 0-$4f; FE_STAT_Gradient writes it into BG palettes 0 and 2
DEF wFE_TargetPalettes     EQU $db50 ; (192 bytes) palette colours a fade steps towards, as R, G, B bytes
DEF wFE_GradientRGB        EQU $dc10 ; (120 bytes) the gradient's colours as R, G, B bytes (FE_UnpackPalettes), which fades scale and step
DEF wFE_GradientRGBTarget  EQU $dc88 ; (128 bytes) gradient colours a colour fade steps towards, as R, G, B bytes
DEF wFE_IRRole             EQU $dd1e ; 2 when this Game Boy starts the infrared exchange
DEF wFE_IRStatus           EQU $dd1f ; $aa: packet received; other values are errors (FE_IR_SetError)
DEF wFE_IRTimings          EQU $dd20 ; (4 bytes) pulse lengths measured at start-up for this CPU speed (FE_IR_Init)
DEF wFE_IRThreshold        EQU $dd24 ; length that tells a 1 from a 0
DEF wFE_IRPacket           EQU $dd25 ; (4 bytes) packet sent or received: sticker number, $37, then the sticker number twice more as a check
DEF wFE_IRHeader           EQU $de29 ; (5 bytes) header of the packet sent: $5a, length, checksum
DEF wFE_SavedHRAMState     EQU $de80 ; (128 bytes) copy of the front end's own HRAM (FE_SaveState)
DEF hFE_LinkBuffer         EQU $ff9d ; (12 bytes) bytes exchanged by link cable (menu choices, scores)
DEF hFE_LinkPos            EQU $ffa9 ; low byte of the next byte to send
DEF hFE_LinkCount          EQU $ffaa ; bytes exchanged so far
DEF hFE_LinkRetries        EQU $ffab
DEF hFE_LinkRole           EQU $ffac ; $66 or $bb: which side of the link this Game Boy is
DEF hFE_LinkPartnerRole    EQU $ffad
DEF hFE_LinkGotByte        EQU $ffaf ; set by the serial handler when a byte arrives
DEF hFE_SerialDone         EQU $ffb0 ; set by the serial handlers when a transfer ends
DEF hFE_LinkPartnerFound   EQU $ffb1

; Crosshair Cranky (banks $F5, $FE)
DEF wCranky_LinkBuffer     EQU $ca00 ; (256 bytes) bytes received from the other Game Boy (hCranky_LinkReceivePos)
DEF wCranky_OAMBuffer      EQU $cb00 ; (160 bytes) sprites built during the frame (Cranky_CopyOAMBuffer)
DEF wCranky_LinkIn         EQU $cba0 ; (16 bytes) state received from the other Game Boy
DEF wCranky_TargetHit      EQU $cbb0 ; number of the target under the crosshair, when A fires or when the other player's shot arrives
DEF wCranky_Spawned        EQU $cbb1 ; actors spawned in this wave
DEF wCranky_RemoteShot     EQU $cbb2 ; nonzero when the other player has fired
DEF wCranky_State          EQU $cbb3 ; game state: 0 playing, 3 game over, 6 paused...
DEF wCranky_Shots          EQU $cbb4 ; shots fired
DEF wCranky_EventActor     EQU $cbb5 ; actor of the last event for the link
DEF wCranky_EventKind      EQU $cbb6 ; kind of that event
DEF wCranky_Events         EQU $cbb7 ; events queued for the link
DEF wCranky_RemoteEvents   EQU $cbb8 ; events handled from the other Game Boy
DEF wCranky_NextActorID    EQU $cbb9 ; id given to the next actor (wCranky_ActorID)
DEF wCranky_LinkState      EQU $cbba ; (5 bytes) random state and targets sent to the other Game Boy; also the final score digits
DEF wCranky_Game           EQU $cbbf ; 0 Buddies Beware, 1 Barrel O'Kremlings, 2 Wanted, 3 Kremling Krackdown, 4 Kremlings and Kongs, 5 Galleon Gunner
DEF wCranky_CrosshairTarget EQU $cbc0 ; number of the target the crosshair is on (index into the game's 6-byte target records)
DEF wCranky_CrosshairTarget2 EQU $cbc1 ; link play: the same for the player whose role is $bb
DEF wCranky_TileBuffer     EQU $cbc2 ; sprite tile buffer in use (double-buffered)
DEF wCranky_AmmoIcon       EQU $cbc3 ; ammunition icon of this game
DEF wCranky_Mode           EQU $cbc4 ; 1 one player, 2 link play
DEF wCranky_SavedSP        EQU $cbc5 ; (2 bytes) stack pointer to return to when the game ends
DEF wCranky_PointsToGive   EQU $cbc7 ; points waiting to be added to the score, one at a time (Cranky_GivePendingPoint)
DEF wCranky_PointsToTake   EQU $cbc8 ; points waiting to be taken off it (Cranky_TakePendingPoint); alone, a hit takes points off and 0 wins
DEF wCranky_Barrels        EQU $cbc9 ; barrels or waves left (Barrel O'Kremlings, Kremling games)
DEF wCranky_DimLevel       EQU $cbca ; background dimming while paused
DEF wCranky_Song           EQU $cbcb ; song of the game (Cranky_LoadBackground)
DEF wCranky_LinkHole       EQU $cbcc ; link play, Buddies Beware: the hole last plugged + 1, 0 = none
DEF wCranky_SpawnDelay     EQU $cbcd
DEF wCranky_PauseItem      EQU $cbce ; pause menu option highlighted
DEF wCranky_PauseFirstSprite EQU $cbcf ; (4 bytes) per pause item: OAM offset of its first sprite
DEF wCranky_PauseSpriteCount EQU $cbd3 ; (4 bytes) per pause item: how many sprites it has
DEF wCranky_PauseItems     EQU $cbd7 ; options on the pause menu
DEF wCranky_KongShown      EQU $cbd8 ; a Kong is on screen (Kremlings and Kongs)
DEF wCranky_RepeatTimer    EQU $cbd9 ; auto-repeat of left and right
DEF wCranky_ShotMask       EQU $cbda ; bit per target already hit
DEF wCranky_TargetCount    EQU $cbdb ; targets drawn by Cranky_DrawTargets
DEF wCranky_TargetHits     EQU $cbdc ; (8 bytes) hits on each target; at 4 it is gone (a banana bunch in the Kremling games)
DEF wCranky_TargetTimers   EQU $cbe4 ; (8 bytes) 
DEF wCranky_SpawnRate      EQU $cbec ; per-game speed of spawning; raised as the game goes on
DEF wCranky_SpawnRate2     EQU $cbed ; second spawn parameter
DEF wCranky_Ammo           EQU $cbee ; shots left; A fires, B reloads
DEF wCranky_AmmoPicture    EQU $cbef ; ammunition picture shown: 0 full, one more with every shot
DEF wCranky_ActorsUp       EQU $cbf0 ; actors on screen
DEF wCranky_Score          EQU $cbf1 ; (3 bytes) score, one decimal digit a byte, highest first
DEF wCranky_ScoreFlash     EQU $cbf4 ; (3 bytes) frames each score digit flashes after a change
DEF wCranky_TargetsUp      EQU $cbf7 ; bit per target standing
DEF wCranky_AmmoTile       EQU $cbf8 ; first tile of the ammunition icon
DEF wCranky_LivesLeft      EQU $cbf9 ; how many misses are left; the game is lost at 0. Also given back to the menus
DEF wCranky_BuddyCounts    EQU $cbfa ; (2 bytes) Buddies Beware: buddies spawned
DEF wCranky_Wanted         EQU $cbfc ; (11 bytes) Wanted: the suspect, poster and spawn state
DEF wCranky_Ending         EQU $cc07 ; the end effect has started
DEF wCranky_WantedRange    EQU $cc08 ; Wanted: how many kinds the random suspects are picked from
DEF wCranky_CrosshairBlink EQU $cc09 ; frames the crosshair blinks after a hit
DEF wCranky_ScreenFlash    EQU $cc0a ; frames the screen flashes
DEF wCranky_PortsPlugged   EQU $cc0b ; Galleon Gunner: gun ports plugged; 6 wins
DEF wCranky_KremlingSpeed  EQU $cc0c ; (2 bytes) Kremling games: speed and its fraction
DEF wCranky_ScreenBuffer   EQU $d000 ; (2048 bytes) WRAMX: background being built
DEF wCranky_SavedBGMap     EQU $d800 ; (2048 bytes) copy of the menus' screen, put back by Cranky_RestoreBGMap
DEF wCranky_ActorType      EQU $db00 ; (32 bytes) routine in Cranky_RunActors' table; 0 = free
DEF wCranky_ActorX         EQU $db20 ; (32 bytes) 
DEF wCranky_ActorY         EQU $db40 ; (32 bytes) 
DEF wCranky_ActorAnimFlags EQU $db60 ; (32 bytes) bit 1: animation runs backwards
DEF wCranky_ActorAnimSpeed EQU $db80 ; (32 bytes) added to wCranky_ActorAnimTimer every frame
DEF wCranky_ActorFrames    EQU $dba0 ; (32 bytes) frames in the animation
DEF wCranky_ActorAnimTimer EQU $dbc0 ; (32 bytes) a carry moves to the next frame
DEF wCranky_ActorFrame     EQU $dbe0 ; (32 bytes) current frame
DEF wCranky_ActorSprite    EQU $dc00 ; (32 bytes) first sprite picture of the animation
DEF wCranky_ActorAttr      EQU $dc20 ; (32 bytes) OAM attributes the actor is drawn with (FE_DrawSpriteAnim); bit 5 flips it to face the other way
DEF wCranky_ActorSpeed     EQU $dc40 ; (32 bytes) added to wCranky_ActorMoveTimer; a carry is one more step
DEF wCranky_ActorMoveTimer EQU $dc60 ; (32 bytes) 
DEF wCranky_ActorSteps     EQU $dc80 ; (32 bytes) whole steps a frame
DEF wCranky_ActorDir       EQU $dca0 ; (32 bytes) direction of movement (Cranky_MoveActorStep)
DEF wCranky_ActorTimer     EQU $dcc0 ; (32 bytes) frames to wait
DEF wCranky_ActorTarget    EQU $dce0 ; (32 bytes) target slot the actor stands at
DEF wCranky_ActorLink      EQU $dd00 ; (32 bytes) index of another actor this one spawned (Cranky_FindFreeActor), whose fields it changes later
DEF wCranky_ActorVar       EQU $dd20 ; (32 bytes) per-game use (Galleon Gunner)
DEF wCranky_ActorID        EQU $dd40 ; (32 bytes) id shared with the other Game Boy (wCranky_NextActorID)
DEF hCranky_Actor          EQU $ff9c ; actor being run; index into the wCranky_Actor arrays
DEF hCranky_LinkOut        EQU $ff9d ; (16 bytes) state sent to the other Game Boy
DEF hCranky_LinkIn         EQU $ffad ; (16 bytes) state received
DEF hCranky_LinkIn2        EQU $ffbd ; (16 bytes) second receive buffer
DEF hCranky_LinkPos        EQU $ffcd ; low byte of the next byte to send
DEF hCranky_LinkCount      EQU $ffce ; bytes left to send
DEF hCranky_LinkTimer      EQU $ffcf
DEF hCranky_LinkSending    EQU $ffd0
DEF hCranky_LinkGotByte    EQU $ffd1 ; set by the serial handler
DEF hCranky_LinkRole       EQU $ffd3 ; $66 or $bb
DEF hCranky_LinkMode       EQU $ffd4 ; link role: $66 or $bb; $66 in a one-player game
DEF hCranky_LinkReceivePos EQU $ffd6 ; (2 bytes) where the next packet goes
DEF hCranky_LinkDelay      EQU $ffd8

; Funky's Fishing (banks $50-$52)
DEF wFishing_OAMBuffer     EQU $c800 ; (160 bytes) sprites built during the frame (Fishing_CopyOAM)
DEF wFishing_LinkReadPos   EQU $c8a0 ; offset in wFishing_LinkBuffer of the next packet to read
DEF wFishing_LinkWritePos  EQU $c8a1 ; offset in wFishing_LinkBuffer where the next packet is stored
DEF wFishing_LinkTimeout   EQU $c8a2 ; frames left to wait for the other Game Boy ($1e)
DEF wFishing_PacketApplied EQU $c8a3 ; set to 1 when a packet from the other Game Boy has been applied; nothing reads it
DEF wFishing_TileBufferHalf EQU $c8a4 ; which half of the sprite tile buffer is streamed to VRAM by HDMA
DEF wFishing_PausePage     EQU $c8a5 ; pause menu page: 0 CONTINUE / QUIT, 1 QUIT? YES / NO
DEF wFishing_PauseLine     EQU $c8a6 ; line selected on that page (0 or 1)
DEF wFishing_PartnerPaused EQU $c8a9 ; the other player has paused
DEF wFishing_SamplePlaying EQU $c8aa ; set after Fishing_PlaySample starts a speech sample, cleared when it ends
DEF wFishing_BGRGB         EQU $c9a0 ; (96 bytes) BG palettes as R, G, B bytes, for fades (Fishing_UnpackPalettes)
DEF wFishing_LinkBuffer    EQU $ca00 ; (256 bytes) ring of the last 16 packets received (wFishing_LinkReadPos, wFishing_LinkWritePos)
DEF wSerialHandlerAddr     EQU $cffb ; address part of wSerialTrampoline: Funky's Fishing writes $CB00 (Fishing_SerialHandler) here; the jp opcode before it is written by FE_WriteJumpSlot while the link is set up
DEF wFishing_BGPalettes    EQU $d800 ; (128 bytes) palettes a fade goes to: BG, then OBJ at $d880
DEF wFishing_OBJPalettes   EQU $d880 ; (128 bytes) 
DEF wFishing_OBJRGB        EQU $d900 ; (96 bytes) OBJ palettes as R, G, B bytes, for fades
DEF wFishing_InitArg       EQU $d960 ; (2 bytes) bc given to Fishing_Init
DEF wFishing_SeedPointer   EQU $d962 ; (2 bytes) de given to Fishing_Start: the address of bytes Fishing_InitRandom mixes into the random state
DEF wFishing_Product       EQU $d964 ; (4 bytes) Fishing_MultiplySigned and Fishing_Multiply16's result
DEF wFishing_Multiplier    EQU $d968 ; (2 bytes) 
DEF wFishing_ProductSign   EQU $d96a ; bit 7: negative
DEF wFishing_FrameCounter  EQU $d96c
DEF wFishing_RandomState   EQU $d96d ; (3 bytes) Fishing_RandomRange's state
DEF wFishing_JoyHeld       EQU $dd6f ; buttons held (Fishing_ReadJoypad)
DEF wFishing_JoyPressed    EQU $dd70 ; buttons newly pressed
DEF wFishing_Unused_dd73   EQU $dd73 ; (2 bytes) cleared by Fishing_Init, never read
DEF wFishing_RodX          EQU $dd75 ; tip of the rod
DEF wFishing_RodY          EQU $dd76
DEF wFishing_HookX         EQU $dd77
DEF wFishing_HookY         EQU $dd78
DEF wFishing_HookTargetX   EQU $dd79 ; where the line is reeled in to
DEF wFishing_HookXSpeed    EQU $dd7a ; (2 bytes) 
DEF wFishing_HookYSpeed    EQU $dd7c ; (2 bytes) 
DEF wFishing_HookGoingLeft EQU $dd7e ; 1 while the hook moves left towards wFishing_HookTargetX, 0 right
DEF wFishing_HookGoingUp   EQU $dd7f ; 1 while the hook goes up, 0 down
DEF wFishing_HookState     EQU $dd80 ; 0 while the hook rides on the rod, 1 once the line is cast and the hook moves on its own
DEF wFishing_KongAnim      EQU $dd81 ; (12 bytes) Donkey Kong's animation (Fishing_SetAnim): +8 x, +$a y
DEF wFishing_EnguardeAnim  EQU $dd8d ; (12 bytes) the animation of Enguarde, whom he rides
DEF wFishing_HookAnim      EQU $dd99 ; (12 bytes) the hook's animation
DEF wFishing_RodMove       EQU $dda5 ; (2 bytes) a word Fishing_MoveRod moves the rod by while it is nonzero
DEF wFishing_FacingLeft    EQU $dda7 ; 1 while they face left (animations $0c and 8), 0 right ($0d and 9)
DEF wFishing_Fish          EQU $dda8 ; (128 bytes) eight fish slots of 16 bytes (Fishing_SpawnFish, Fishing_MoveFish)
DEF wFishing_FishCount     EQU $de28 ; fish swimming
DEF wFishing_LineOut       EQU $de29 ; set when A casts the line
DEF wFishing_CastEnabled   EQU $de2a ; set by Fishing_InitCharacters and never cleared; casting needs it
DEF wFishing_HookArmed     EQU $de2b ; set when the line is cast, cleared once the hook takes a fish; Fishing_CheckHookOnFish needs it
DEF wFishing_Hooked        EQU $de2c ; (96 bytes) fish on the hook, rising with the line; $ff = empty
DEF wFishing_HookedCount   EQU $de8c
DEF wFishing_Catch         EQU $de8d ; (8 bytes) kinds of the fish in this catch; $ff = none
DEF wFishing_CatchCount    EQU $de95
DEF wFishing_CatchByKind   EQU $de96 ; (5 bytes) fish of each kind in this catch, for combos
DEF wFishing_Score         EQU $de9b ; (4 bytes) score, two digits a byte, lowest byte first (Fishing_CheckScore5Million compares all four bytes with 5,000,000)
DEF wFishing_ScoreDigits   EQU $de9f ; (4 bytes) score digits being drawn
DEF wFishing_PointsToAdd   EQU $dea3
DEF wFishing_PartnerScore  EQU $dea4 ; (5 bytes) link play: the other player's score (and a flag before it)
DEF wFishing_ScoreRow      EQU $dea9 ; (8 bytes) tiles of the score row, uploaded by Fishing_UploadScoreRow
DEF wFishing_Meter         EQU $deb1 ; line meter; it rises with catches and falls over time
DEF wFishing_PartnerMeter  EQU $deb2 ; link play: the other player's meter
DEF wFishing_MeterStart    EQU $deb3 ; frames until the meter next falls a step
DEF wFishing_MeterRow      EQU $deb4 ; (10 bytes) tiles of the meter
DEF wFishing_PartnerMeterRow EQU $debe ; (10 bytes) 
DEF wFishing_CatchArea     EQU $dec8 ; (6 bytes) rectangle that moves with the scrolling water (Fishing_ScrollWater), tested with Fishing_IsInRect: left and right edge (words), the top it starts from, the top now
DEF wFishing_LinkPauseIn   EQU $dece ; set by a packet that starts with $bd: the other player has paused
DEF wFishing_PauseFade     EQU $ded0
DEF wFishing_PauseTextPalettes EQU $ded1 ; (2 bytes) object palettes of the pause text: 5, and 1 for the line selected
DEF wFishing_Unused_ded3   EQU $ded3 ; (2 bytes) set by Fishing_InitPause, never read
DEF wFishing_MeterTimer    EQU $ded5
DEF wFishing_LevelMeter    EQU $ded6 ; frames the meter takes to fall a step at this level
DEF wFishing_PointsByKind  EQU $ded7 ; (5 bytes) points for each fish kind
DEF wFishing_CatchSample   EQU $dedc ; speech sample (Fishing_PlaySample number, 4-7) to play when the catch is scored
DEF wFishing_HookTimer     EQU $dedd
DEF wFishing_SampleMeter   EQU $dede ; meter level the last speech sample was played for
DEF wFishing_Combo         EQU $dedf ; combo picked by Fishing_ComboByCount
DEF wFishing_ComboKind     EQU $dee0
DEF wFishing_ComboTextTimer EQU $dee1 ; frames the combo text stays
DEF wFishing_ComboText     EQU $dee2 ; (5 bytes) combo text tiles
DEF wFishing_LinkCombo     EQU $dee7 ; (5 bytes) link play: the combo shown to the other player
DEF wFishing_MessagePointer EQU $deec ; (2 bytes) message that blinks between levels
DEF wFishing_MessageTimers EQU $deee ; (4 bytes) 
DEF wFishing_MessageTiles  EQU $def2 ; (8 bytes) 
DEF wFishing_Level         EQU $defa
DEF wFishing_LevelMeters   EQU $defb ; (9 bytes) wFishing_LevelMeter of each level ($46, $41, ..., $1e)
DEF wFishing_LinkComboSprite EQU $df04 ; (12 bytes) link play: the combo sprite
DEF wFishing_EndState      EQU $df10 ; (5 bytes) end of the game: who finished, and the meter drain in link play
DEF wFishing_WaterAnim     EQU $df15 ; (9 bytes) water tile animation (Fishing_AnimateWater)
DEF wFishing_PauseWindow   EQU $df1e ; (12 bytes) pause window size and position
DEF wFishing_PauseText     EQU $df2a ; (66 bytes) the pause menu's lines, $0b bytes each
DEF wFishing_PauseLineOAM  EQU $df6c ; (2 bytes) OAM offset of the first sprite of each line
DEF wFishing_PauseTextInfo EQU $df6e ; (6 bytes) 
DEF wFishing_Unused_df74   EQU $df74 ; (2 bytes) set by Fishing_Init (1 and 4, or 1 and 6 in the one-player game), never read
DEF wFishing_Fanfare       EQU $df76 ; a fanfare is playing (Fishing_StartFanfare)
DEF wFishing_Reached5Million EQU $df77 ; the score has passed 5,000,000
DEF wFishing_SpawnTimer    EQU $df78 ; (3 bytes) frames to the next fish, and how many may swim
DEF wFishing_PartnerState  EQU $df7b ; link play: the other player's state
DEF hFishing_LinkIn        EQU $ff8a ; (16 bytes) bytes arriving from the other Game Boy; Fishing_LinkStoreReceived copies them to wFishing_LinkBuffer
DEF hFishing_LinkOutA      EQU $ff9a ; (16 bytes) packet to send (Fishing_LinkSendState); checksum in its last word
DEF hFishing_LinkOutB      EQU $ffaa ; (16 bytes) second packet to send: one is built while the other is sent
DEF hFishing_LinkLength    EQU $ffba ; bytes in a packet ($10)
DEF hFishing_LinkPos       EQU $ffbb ; low byte of the address of the next byte to send or store
DEF hFishing_LinkLeft      EQU $ffbc ; bytes left
DEF hFishing_LinkRetries   EQU $ffbd
DEF hFishing_LinkFlags     EQU $ffbe
DEF hFishing_LinkBuffer    EQU $ffbf ; send buffer in use: 0 hFishing_LinkOutA, 1 hFishing_LinkOutB
DEF hFishing_SerialDone    EQU $ffc0 ; set by Fishing_SerialHandler
DEF hFishing_LinkRole      EQU $ffc2 ; b given to Fishing_Start: $ff one player, else the link side
DEF hFishing_LinkRole2     EQU $ffc3 ; $bb on one side of the link
DEF hFishing_PacketOK      EQU $ffc4 ; Fishing_LinkCheckPacket's result
DEF hFishing_ROMBank       EQU $ffc5 ; current ROM bank (Fishing_FarJump keeps it)
DEF hFishing_VRAMBank      EQU $ffc6 ; rVBK as last set
DEF hFishing_VBlankDone    EQU $ffc7
DEF hFishing_Scratch       EQU $ffc8 ; (6 bytes) scratch: numbers being compared, fish records, text
DEF hFishing_FarA          EQU $ffcf ; a kept across a far jump: Fishing_FarJump reloads it, the far returns keep a in it
DEF hFishing_FarHL         EQU $ffd0 ; (2 bytes) hl kept across a far jump (Fishing_FarJump reloads it)
DEF hFishing_RuntimeTemp   EQU $ffd2
DEF hFishing_OAMPos        EQU $ffd3 ; (2 bytes) next free entry in wFishing_OAMBuffer
DEF hFishing_TileCount     EQU $ffd5 ; sprite tiles to stream this frame
DEF hFishing_TileBufferPos EQU $ffd6 ; (2 bytes) next free byte in the sprite tile buffer ($d000)
DEF hFishing_SavedSP       EQU $ffd8 ; (2 bytes) stack pointer at Fishing_Start, restored by Fishing_RestartMainLoop
DEF hFishing_SerialHold    EQU $ffda ; cleared by Fishing_Init and never set; while nonzero the serial handler would skip its handshake
DEF hFishing_Language      EQU $ffdb ; c given to Fishing_Start
DEF hFishing_SampleFrames  EQU $ffdc ; frames the sample still plays; at 0 the VBlank work stops it
DEF hFishing_SampleBank    EQU $ffdd ; bank of SampleTable
DEF hFishing_SampleTable   EQU $ffde ; (2 bytes) 
DEF hFishing_Scroll        EQU $ffe0 ; (9 bytes) scroll positions and speeds of the water layers (Fishing_InitScroll)
DEF hFishing_FinalScore    EQU $ffe9 ; (4 bytes) link play: this player's score at the end
DEF hFishing_FinalPartnerScore EQU $ffed ; (4 bytes) and the other player's

; The Hi-Score screen (bank $55; it also uses Funky's Fishing's HRAM, joypad and palettes)
DEF wHiScore_Loader        EQU $c800 ; (34 bytes) HiScore_InstallRuntime_Code is copied here and run: it installs the runtime
DEF wHiScoreRecord         EQU $dd75 ; (39 bytes) the table as saved: signature $48 $08, five entries of three letters and a 4-byte score, then the checksum (sum of the first $25 bytes)
DEF wHiScoreNames          EQU $dd9c ; (15 bytes) the five names, three letters each
DEF wHiScoreScores         EQU $ddab ; (20 bytes) the five scores, four bytes each, best first
DEF wHiScoreMoveBuffer     EQU $ddbf ; (15 bytes) entries moved down by HiScore_InsertScore
DEF wHiScoreDigits         EQU $ddce ; (40 bytes) the scores as digit tiles (HiScore_ScoresToTiles)
DEF wHiScoreNewName        EQU $ddf6 ; (3 bytes) name being entered ($fd = blank)
DEF wHiScoreNewRank        EQU $ddf9 ; place of the new score
DEF wHiScoreLetter         EQU $ddfa ; letter of the name being entered (0-2)

; Front-end code copied to RAM (FE_RAM_CODE)
DEF Cranky_SerialHandler   EQU $cc0e
DEF Cranky_LinkPacket      EQU $cc94
DEF FE_VBlank_Menu         EQU $ccba
DEF FE_VBlank_MenuBody     EQU $ccbc
DEF Cranky_FarCopySprites  EQU $ccdc
DEF FE_VBlank_Plain        EQU $ccfb
DEF FE_VBlank_Link         EQU $cd03
DEF FE_STAT_Gradient       EQU $cd47
DEF FE_STAT_Sound          EQU $cdda
DEF FE_Serial_Printer      EQU $cddf
DEF FE_Serial_Handshake    EQU $cdef
DEF FE_Serial_WaitForPartner EQU $ce2e
DEF FE_Serial_Flag         EQU $ce80
DEF FE_PrinterSerial       EQU $ce87
DEF FE_PrinterSendByte     EQU $ceb3
DEF FE_FarCopyBankSwitchingRAM EQU $cef7

; Save RAM (SRAM bank 0)
DEF sWorkRAM               EQU $a000 ; (2048 bytes) cleared at power-on
DEF sLevelObjState         EQU $a800 ; (256 bytes) a byte per object of the level: bit 0 it is out, bit 1 don't bring it back, bit 2 opened or used, bits 4-7 set by the level's list
DEF sLevelObjX             EQU $a900 ; (512 bytes) x: 256 low bytes, then 256 high bytes
DEF sLevelObjY             EQU $ab00 ; (512 bytes) y, likewise
DEF sLevelObjInit          EQU $ad00 ; (512 bytes) pointer to its ObjInit list, or to its slot in wLevelObjStrings
DEF sSpawnGroupCount       EQU $af00 ; (256 bytes) a count per object: objects still out that belong to it (OBJ_SPAWN_GROUP)
DEF sSaveFile0             EQU $b000 ; (64 bytes) save file 1 (layout: SAVE_* in include/ram.inc)
DEF sSaveFile1             EQU $b040 ; (64 bytes) save file 2
DEF sSaveFile2             EQU $b080 ; (64 bytes) save file 3
DEF sSystemFile            EQU $b0c0 ; fourth record: settings shared by the files
DEF sTitlePicture          EQU $b0c1 ; title screen picture (0-2), advanced when the main menu opens
DEF sStickersFound         EQU $b0c2 ; (3 bytes) one bit per sticker found in any file
DEF sMostBonusCoins        EQU $b0c5 ; most bonus coins in any file; unlocks link modes in the front end
DEF sOptions               EQU $b0c6 ; the front end's options: bit 0 DK Barrels, bit 1 Star Barrels (see wGameModeBit), bit 2 sound effects off
DEF sCrankyUnlock          EQU $b0c7 ; Crosshair Cranky unlock level (0-6)
DEF sSaveBackup1           EQU $b100 ; (256 bytes) copies of the four records
DEF sSaveBackup2           EQU $b200 ; (256 bytes) 
DEF sSaveBackup3           EQU $b300 ; (256 bytes) 
DEF sHiScoreTable1         EQU $b400 ; (39 bytes) the Hi-Score table (layout of wHiScoreRecord), kept in three copies
DEF sHiScoreTable2         EQU $b427 ; (39 bytes) 
DEF sHiScoreTable3         EQU $b44e ; (39 bytes) 

; Save file record fields (sSaveFile0-2, $40 bytes each)
DEF SAVE_LEVELS            EQU $00 ; a byte per level: bits 0-2 cleared (per wGameModeBit), bit 3 first cleared with Diddy leading, bit 4 every bonus found, bit 5 sticker taken; bit 6 of the byte numbered by a world: its bonus coin taken
DEF SAVE_HOURS             EQU $30 ; play time
DEF SAVE_MINUTES           EQU $31
DEF SAVE_WORLD             EQU $32 ; world reached, one byte per game mode
DEF SAVE_BONUS_COINS       EQU $35 ; bonus coins collected
DEF SAVE_CHECKSUM          EQU $3e ; word over bytes $00-$3d, seeded with $aa55 (Save_Checksum)

; HRAM
DEF hJoyHeld               EQU $ff80 ; buttons held (bit 0 A, 1 B, 2 Select, 3 Start, 4-7 Right Left Up Down)
DEF hJoyPressed            EQU $ff81 ; buttons pressed this frame
DEF hJoyUsed               EQU $ff82 ; buttons the player code has acted on; a bit clears when the button is let go
DEF hVBlankDone            EQU $ff83 ; set by DoOAMDMA; the main loop waits for it
DEF hGameState             EQU $ff84 ; low byte of the current state's entry in the jump table at $0301
DEF hMapBlockBank          EQU $ff85 ; ROM bank of the map's blocks (the next bank holds the rest)
DEF hMapTerrainBank        EQU $ff86 ; ROM bank of the map's terrain shapes (GetTerrainUnderObject)
DEF hMapBlockRow           EQU $ff87 ; offset of the tile row or column inside a block while drawing
DEF hMapFlags              EQU $ff88 ; bit 0: vertical level, bit 1: map has the extra layers in WRAM 5-7, bit 7: camera held still
DEF hCameraX               EQU $ff89 ; (2 bytes) camera position, copied to rSCX
DEF hCameraY               EQU $ff8b ; (2 bytes) copied to rSCY
DEF hCameraMinX            EQU $ff8d ; (2 bytes) camera region edges (SetCameraRegion)
DEF hCameraMinY            EQU $ff8f ; (2 bytes) 
DEF hCameraMaxX            EQU $ff91 ; (2 bytes) 
DEF hCameraMaxY            EQU $ff93 ; (2 bytes) 
DEF hScratch2              EQU $ff95 ; (2 bytes) scratch: HUD item bits, banana bunch positions
DEF hSpriteY               EQU $ff97 ; (2 bytes) screen position of the sprite frame being drawn
DEF hSpriteX               EQU $ff99 ; (2 bytes) 
DEF hSpriteAttr            EQU $ff9b ; OAM attributes of the frame being drawn; also scratch
DEF hScratch3              EQU $ff9c ; scratch
DEF hSpriteFrame           EQU $ff9d ; (2 bytes) frame being drawn
DEF hSpriteLayerPos        EQU $ff9f ; fill position in the sprite layer buffer
DEF hSpriteLayerHigh       EQU $ffa0 ; high byte of that buffer ($c5-$c7)
DEF hSpriteBufferPhase     EQU $ffa1 ; flips every frame: bit 0 picks the VRAM bank of sprite tiles
DEF hSpriteLayerFill       EQU $ffa2 ; (3 bytes) bytes used in each sprite layer buffer ($c500, $c600, $c700)
DEF hSpriteTileSpace       EQU $ffa5 ; sprite tile slots still free this frame, from $60 down; a frame's tiles go by HDMA to $8000 + 16 x the new value
DEF hObjectRunMask         EQU $ffa6 ; RunObjects runs the objects whose OBJ_FLAGS share a bit with this
DEF hContactMask           EQU $ffa7 ; mask of the contact check in progress (CheckPlayerContact's a); a touch handler that sets OBJ_COLLISION sets it too, and Enemy_HandleContact clears bit 2
DEF hScratch               EQU $ffa8 ; (8 bytes) scratch: contact and terrain checks, bonus games
DEF hContactObject         EQU $ffb0 ; (2 bytes) slot of the object touching the player
DEF hTempX                 EQU $ffb2 ; (2 bytes) scratch position, e.g. where SpawnObjectDigits puts digits
DEF hTempY                 EQU $ffb4 ; (2 bytes) 
DEF hTempX2                EQU $ffb6 ; (2 bytes) 
DEF hSavedSlot             EQU $ffb8 ; (2 bytes) object slot kept across a call
DEF hTerrainTemp           EQU $ffbb ; (3 bytes) GetTerrainUnderObject's scratch
DEF hFreeObjPalettes       EQU $ffbf ; OBJ palette slots left (AllocObjPalette)
DEF hSplitTop              EQU $ffc0 ; screen line where the shop's text box starts ($ff = none)
DEF hSplitBottom           EQU $ffc1 ; line where it ends
DEF hSplitTarget           EQU $ffc2 ; line the box slides to
DEF hTextLines             EQU $ffc3 ; lines LoadTextString wrote
DEF hSplitSCY              EQU $ffc4 ; rSCY inside the text box
DEF hShopTextScroll        EQU $ffc5 ; pixels left to scroll the dialogue text up (8 a line); hSplitSCY follows
DEF hRasterPos             EQU $ffc6 ; next entry of wRasterTable (world map)
DEF hMapSCX                EQU $ffc7 ; world map rSCX, set at VBlank
DEF hOAMDMA                EQU $ffc8 ; (8 bytes) OAMDMARoutine, copied here at power-on; call with a = $c0

ENDC
