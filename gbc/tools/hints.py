"""Manually-identified code entry points and tables (bank, address)."""

CODE = [
    # Code banks begin with their own bank number followed by code.
    (5, 0x4001), (7, 0x4001), (8, 0x4001), (9, 0x4001), (10, 0x4001), (15, 0x4001),
    (0, 0x0000), (0, 0x004B), (0, 0x0286), (0, 0x3FD5), (0, 0x00BC),
    (0, 0x0616), (0, 0x1CC2), (0, 0x2400),  # interrupt handlers installed at runtime
    (0, 0x3995),
    (0x50, 0x4000),  # extra program, far-jumped to from bank $f2 ($736a, $7571)
    (0, 0x36A7),  # sound hardware reset falling into LoadWavePattern; no caller found
    (0x55, 0x4000),  # Hi-Score screen, far-jumped to from bank $f1 ($4ec8, $4f31)
    # code the tracer missed: a stub after a list (0a:48b8, no caller), a
    # function nothing calls (09:487a), handlers set by lists in bank $09
    (9, 0x487A), (0xA, 0x5090), (0xA, 0x50F8), (0xA, 0x48B8), (9, 0x71E4),
    (0, 0x2F09),  # rst_farcall Save_ComputeSummaries / ret after a ret, no caller
    (0xF, 0x456F),  # tail jumped to from Func_0f_44xx, after ByteTable_0f_4568
    (0, 0x1CEC), (0, 0x241D),  # interrupt handlers (push af/hl, read LY), installed at runtime
    (0xF2, 0x6760),  # infrared port routine (writes rRP), far-called from $f1:70f7
    (0xF2, 0x43CB),  # follows the PictureByItem table; not reached by the trace
    (0xF0, 0x4707),  # line-stepping routines; no caller found (see docs/unused.md)
    (0x50, 0x5149), (0x50, 0x51F7), (0x50, 0x60F2),  # return points pushed before far calls through $cb99
    # object handlers set by init lists the tracer doesn't parse yet, or by byte stores
    (9, 0x6A7E), (9, 0x6CCC), (9, 0x6EF8), (9, 0x72F4), (9, 0x7532), (9, 0x7A3E), (0xA, 0x5141),
    (0, 0x001B), (0, 0x0023), (0, 0x002C), (0, 0x0040), (0, 0x0048),
    (0, 0x0050), (0, 0x0058), (0, 0x0060), (0, 0x0063), (0, 0x00A1), (0, 0x0100),
]

# (bank, first entry, count, stride) of tables made of "jp nnnn" instructions
JP_TABLES = [
    (0, 0x0301, 33, 3),  # game state handlers, dispatched by the main loop
    # front end and Crosshair Cranky: "ld b,a / add a,a / add a,b / ld hl,X / ... / jp hl",
    # mostly indexed by the Crosshair Cranky game type [$cbbf]
    (0xF1, 0x4943, 8, 3), (0xF5, 0x46D8, 5, 3), (0xF5, 0x47C6, 6, 3),
    (0xFE, 0x44B9, 6, 3), (0xFE, 0x4570, 6, 3), (0xFE, 0x47FB, 6, 3), (0xFE, 0x4BA7, 5, 3),
    (0xFE, 0x4E38, 5, 3), (0xFE, 0x4FE4, 6, 3), (0xFE, 0x50AC, 6, 3), (0xFE, 0x5A39, 2, 3),
    (0xFE, 0x5CD8, 19, 3), (0xFE, 0x640E, 57, 3), (0xFE, 0x6946, 6, 3),
    # "add a,a / ld hl,X / ... / jp hl" into tables of "jr" instructions
    (0xFE, 0x5112, 8, 2), (0xFE, 0x514D, 8, 2), (0xFE, 0x5188, 8, 2), (0xFE, 0x55C1, 6, 2), (0xFE, 0x682F, 8, 2),
    (0xF1, 0x4CFA, 14, 3), (0xF1, 0x56C9, 9, 3), (0xF1, 0x715E, 5, 3), (0xF1, 0x7870, 8, 2), (0xF1, 0x78AA, 8, 2),
    (0xF2, 0x6CAA, 4, 3),
]

# (bank, start, count) of tables of 16-bit code pointers
PTR_TABLES = [
    (0, 0x3F00, 87),  # music sequence command handlers (UpdateMusicChannel indexes from $3F0A)
]

# Bank-0 routines that call a = bank, hl = address in another bank
FARCALL_HL_A = [0x3FC0]

# Human-chosen names for code labels: (bank, address) -> name
NAMES = {
    (0, 0x0000): "OldFarCall",       # rst $00 far call with inline args (appears unused)
    (0, 0x001A): "CallHL",           # "call CallHL" = call [hl]
    (0, 0x001B): "OAMDMARoutine",    # copied to HRAM at $ffc8
    (0, 0x0023): "CopyBytes",        # copy bc bytes from de to hl
    (0, 0x002C): "FillMemory",       # fill bc bytes at hl with a
    (0, 0x0038): "Rst38",
    (0, 0x0040): "VBlankInterrupt",  # jumps to a RAM trampoline at $c32d
    (0, 0x0048): "LCDInterrupt",     # jumps to a RAM trampoline at $c330
    (0, 0x0050): "TimerInterrupt",
    (0, 0x0058): "SerialInterrupt",
    (0, 0x0060): "JoypadInterrupt",
    (0, 0x0063): "ReadJoypad",
    (0, 0x0100): "Start",
    (0, 0x0150): "Init",
    (0, 0x028C): "NotGBC",           # shows the "GBC only" screen on DMG
    (0, 0x3FC0): "FarCall_A_HL",     # call a:hl, used by the banks $f0+ program
    (0, 0x0D74): "ApplyMapPatch",    # write a MapPatch (bank $04, at hl) into the level map
    (0, 0x0420): "CharToTile",
    (0xF1, 0x54D2): "LoadLanguageWordTiles",  # LanguageWordTiles by [$c805]       # a = tile for character a (CharTileTable)
    (0, 0x167D): "InitObjectSlots",  # puts slots 1-31 on the free list
    (0, 0x182F): "InitObject",       # ApplyObjInit, then sets flags from field $2a
    (0, 0x188B): "ApplyObjInit",     # apply the initialiser list at hl to object bc
    (0, 0x18C0): "AllocObject",      # bc = free $40-byte slot offset; carry if full
    (0, 0x3980): "RunObjects",       # call OBJ_HANDLER (in OBJ_BANK) of each object
    (0, 0x3995): "NextObject",       # handlers jump here when done; runs the next slot
    (0, 0x30F1): "PlaySong",         # a = song id
    (0, 0x3167): "UpdateSound",
    (0, 0x31B7): "UpdateMusic",      # steps the four channels at $d000-$d3ff
    (0, 0x3220): "UpdateMusicChannel",
    (0, 0x2CA6): "PreloadObjPalettes",   # hl = preload list (bank $80)
    (0, 0x2CFB): "AllocObjPalette",      # a = palette ID -> a = hardware slot
    (0, 0x2D5A): "FreeObjPalette",       # a = palette ID
    (0, 0x2D78): "UpdatePalettes",       # apply brightness, upload what changed
    (0, 0x2DAB): "LoadBGPalettesHL",
    (0, 0x2DBA): "UploadBGPalettes",
    (0, 0x2DDF): "LoadOBJPalettesHL",
    (0, 0x2DED): "UploadOBJPalettes",
    (0, 0x2E12): "FadePalettesToBlack",  # a = brightness; wBG/OBJPalettes -> ...Out
    (0, 0x2E44): "FadePalettesToWhite",  # same, towards white
    # Front end (banks $F0-$FF)
    (0xF0, 0x6ADA): "FE_DrawText",           # b = text table, c = entry (table at $F0:6F21), de = position
    (0xF0, 0x6C80): "FE_GetTextPointer",     # [$c805] = language; -> [$c800] = bank, hl = text
    (0xF1, 0x4019): "FE_Main",               # d -> [$c981] (what to run), e -> [$c982] (its argument)
    (0xF1, 0x41BF): "FE_RaiseCrankyUnlock",  # [$b0c7] = max([$b0c7], l)
    (0xF1, 0x4B19): "FE_LoadRing",           # ring [$c96e] from the table at $F1:67BF
    (0xF1, 0x5162): "FE_DrawRingLabel",      # label id [$c967 + cursor], (sheet, row) from text table 0
    # Crosshair Cranky (bank $FE)
    (0xFE, 0x4000): "CrosshairCranky",       # h = island node 1-6 (single player)
    (0xFE, 0x4003): "CrosshairCrankyLink",   # h = mode 0-4 (link play)
    (0xFE, 0x40AE): "CrankyModeToGame_Unused",  # older remap table {3,4,1,2,0,5}; nothing calls it
    (0xFE, 0x41B5): "CrankyModeToGame",      # [$cbbf] = {4,1,3,0,2,5}[[$cbbf]]
    (0xFE, 0x440D): "CrankyShowInstructions",  # text table 5 entry [$cbbf]; none for 5 (Galleon Gunner)
}

# Generated source files that have been edited by hand and must not be
# regenerated by tools/emit.py (paths relative to the repo root).
KEEP = set()

# Banks where unreached gaps may be traced speculatively (see tracer.Speculator).
SPECULATE_BANKS = [0, 4, 5, 7, 8, 9, 10, 15] + list(range(0x50, 0x57)) + list(range(0xF0, 0xFF))

# Bank-0 routines that apply an object initialiser list at hl to the object
# in bc (see ApplyObjInit).
OBJ_INIT_FUNCS = [0x188B, 0x182F]

# Runs of consecutive object initialiser lists: (bank, start, end).
# Bank $0e holds the lists that level data refers to (spawned by Func_00_17xx
# via InitObject with bank $0e mapped).
OBJ_LIST_RUNS = [
    (0x0E, 0x4000, 0x79F4),
]

# Tables of pointers to object initialiser lists: (bank, start, count)
OBJ_LIST_TABLES = [
    (0x0A, 0x443C, 4),
    (0x08, 0x583A, 13),  # picked by InitBuriedItem at $5814 and InitObject
    (0x0A, 0x4A47, 10),  # spawned objects, indexed by a counter (DumbDrum_SpawnEnemies at $4a2c area)
]

# Single object initialiser lists the tracer misses (applied after a branch)
OBJ_LISTS = [(0x09, 0x4934), (0x0A, 0x50E4), (0x09, 0x485E), (0x0A, 0x460F), (0x0A, 0x461B), (0x09, 0x47A4), (0x09, 0x47BF), (0x0F, 0x4217), (0x0F, 0x4357)]

# Object slot layout. Objects are $40-byte slots at wObjects ($c800) + bc;
# slot 0 is the player (wPlayer). offset -> (name, size, description).
# Offsets not listed here depend on the object type: see tools/objfields.py.
OBJ_FIELD_TABLE = {
    0x00: ("OBJ_FLAGS", 1, "bit 2: counted in a spawn group (see OBJ_SPAWN_GROUP); bit 5: flicker"),
    0x01: ("OBJ_BANK", 1, "ROM bank of OBJ_HANDLER"),
    0x02: ("OBJ_HANDLER", 2, "code run every frame by RunObjects"),
    0x04: ("OBJ_TOUCH_HANDLER", 2, "routine in bank 9 jumped to when the player touches the object"),
    0x06: ("OBJ_GROUND_Y", 2, "height of the terrain under the object (GetTerrainUnderObject)"),
    0x08: ("OBJ_TERRAIN_A", 1, "attribute of the tile under the object (GetTerrainUnderObject)"),
    0x09: ("OBJ_TERRAIN_B", 1, "second attribute of that tile (GetTerrainUnderObject)"),
    0x0A: ("OBJ_CONTACT", 1, "what CollideWithTerrain found: bit 0 on the ground, bit 1 blocked by a wall or ceiling, bit 2 the ground is a platform object; bit 3 (player): bounced off a tire"),
    0x0B: ("OBJ_GROUND_DIST", 2, "Y position minus OBJ_GROUND_Y, set by CollideWithTerrain; negative in the air"),
    0x0D: ("OBJ_TARGET_XVEL", 2, "X velocity that OBJ_XVEL accelerates towards"),
    0x0F: ("OBJ_XACCEL", 2, "per-frame step from OBJ_XVEL towards OBJ_TARGET_XVEL"),
    0x11: ("OBJ_XVEL", 2, "X velocity, 1/256 pixel per frame"),
    0x13: ("OBJ_XSUB", 1, "X position, fraction"),
    0x14: ("OBJ_X", 2, "X position in pixels"),
    0x16: ("OBJ_TARGET_YVEL", 2, "Y velocity that OBJ_YVEL accelerates towards (max fall speed)"),
    0x18: ("OBJ_YACCEL", 2, "per-frame step from OBJ_YVEL towards OBJ_TARGET_YVEL (gravity)"),
    0x1A: ("OBJ_YVEL", 2, "Y velocity, 1/256 pixel per frame"),
    0x1C: ("OBJ_YSUB", 1, "Y position, fraction"),
    0x1D: ("OBJ_Y", 2, "Y position in pixels"),
    0x1F: ("OBJ_OAM_ATTR", 1, "OAM attributes for every sprite of the object (palette, flip)"),
    0x20: ("OBJ_FRAME", 2, "current sprite frame pointer, set by the animation"),
    0x22: ("OBJ_ANIM", 2, "animation script pointer (bank $04), run by AnimateObject"),
    0x24: ("OBJ_ANIM_SPEED", 1, "frames per animation step"),
    0x25: ("OBJ_ANIM_TIMER", 1, "frames left in the current animation step"),
    0x26: ("OBJ_ANIM_FLAGS", 1, "bit 7: set by the handler when it starts an animation, cleared by the script's anim_clear_flag when it gets there; bits 0-6 belong to the object type (the player's animation state)"),
    0x27: ("OBJ_SPAWN_INDEX", 1, "index into the level object tables at $a8xx-$afxx; 0 = none"),
    0x28: ("OBJ_HITBOX", 1, "hitbox number, an index into Hitboxes; animation scripts set it with anim_hitbox"),
    0x29: ("OBJ_COLLISION", 1, "contact classes: CheckPlayerContact only considers objects that share a bit with its mask (hContactMask; the player checks $5e, the hand slap $84); 0 = never touched"),
    0x2A: ("OBJ_PALETTE", 1, "object palette slot, allocated by InitObject"),
    0x2B: ("OBJ_LAYER", 1, "sprite layer used when drawing (DrawObject)"),
    0x2C: ("OBJ_KIND", 1, "kind of object, for others that touch it: 1-$0a enemies (picks their turning and defeated animations), $0c barrel, $0d DK barrel being opened, $0e explosion; 0 none"),
    0x2D: ("OBJ_SPAWN_GROUP", 1, "group the object counts in (OBJ_FLAGS bit 2): DeleteObject decrements its counter at $af00 + group"),
    0x38: ("OBJ_ANIM_WORD", 2, "word the animation command anim_var38 sets; what it holds depends on the handler (a direction, an offset pair...)"),
}

# Bytes of the object slot whose meaning depends on the object type: the
# engine never reads them, and each handler uses them for its own purposes.
# tools/objfields.py names them type by type.
TYPE_SPECIFIC_FIELDS = [0x2E, 0x2F, 0x30, 0x31, 0x32, 0x33, 0x34, 0x35, 0x36, 0x37,
                        0x3A, 0x3B, 0x3C, 0x3D, 0x3E, 0x3F]

# Banks of the separate program that has its own memory map (stack at
# $cff6, different HRAM and WRAM use), so main-game RAM names don't apply.
SECOND_PROGRAM_BANKS = set(range(0xF0, 0xFF)) | set(range(0x50, 0x70))

# Main-game RAM variables are in tools/ramnames.py.

# Bank-0 code that only the front-end program runs (its far call), which
# uses the front end's HRAM: (start, end) addresses
FE_HOME_CODE = [(0x3FC0, 0x3FE2)]

# Animation scripts (see AnimateObject): runs of consecutive entries
# (bank, start, end).
ANIM_RUNS = [
    (0x04, 0x4001, 0x5747),
]

# Frame header tables (see DrawSpriteFrame): (bank, start, count)
FRAME_TABLES = [
    (0x20, 0x4000, 1415),
]

# Palettes (bank $80). Object palette p (OBJ_PALETTE) is 4 colors at
# $4000 + 8p; InitObject copies colors 1-3 into a free hardware slot.
# BG palette sets are 8 palettes each, picked by the level descriptor.
# Preload lists (count, then palette IDs) fill the OBJ slots in order
# (PreloadObjPalettes).
PALETTES = {
    "bank": 0x80,
    "obj_palettes": (0x4000, 64),
    "preload_lists": (0x4200, 0x4257),
    "bg_palette_sets": (0x4257, 55),
}
PRELOAD_FUNCS = [0x2CA6]

# Levels (bank $04): LevelTable has two entrance-record pointers per level
# number ([$c30c]); records point to 12-byte level descriptors.
LEVELS = {
    "table": (0x04, 0x57B4, 42),
    "entrances": (0x585C, 0x5FC4),    # 237 records; the table reaches 75 (others via warps)
    "descriptors": (0x5FC4, 0x65C4),  # 128 descriptors, all reached by some record
}


# The player's animations: SetPlayerAnimation takes a number (bit 7 is a flag
# kept in OBJ_ANIM_FLAGS) and reads PlayerAnimations ($09:690B), two scripts
# per number: Donkey Kong's, then Diddy's. Named from the routines that set
# each one and from the frames; tools/autodatanames.py names the scripts and
# their frames after them (Anim_DK_Walk, Frame_Diddy_Swim_2).
PLAYER_ANIM_TABLES = [(0x09, 0x690B), (0x09, 0x6979), (0x09, 0x697B)]   # the table, cut in three by its one empty entry
PLAYER_ANIMATIONS = [
    "Idle",           # $00 Player_OnGround, Player_SetKongOnLand
    "Walk",           # $01
    "Run",            # $02
    "Roll",           # $03 a roll that ends on its feet (Player_OnGround, the bounce off an enemy)
    "RollOn",         # $04 Player_Roll: the roll continuing
    "ArmsOut",        # $05 one frame, arms spread; no code sets it by number
    "Jump",           # $06 Player_Jump
    "Fall",           # $07 Player_InAir
    "Turn",           # $08 Player_OnGround, when the facing changes
    "Hurt",           # $09 HurtPlayer
    "Bounce",         # $0a BouncePlayer, Player_ResetAnim
    "PickUp",         # $0b Player_PickUp
    "PutDown",        # $0c Player_HoldBarrel
    "Throw",          # $0d Player_BeginThrow
    "CarryWalk",      # $0e Player_HoldBarrel
    "Carry",          # $0f Player_LiftBarrel
    "CarryJump",      # $10 Player_Jump, with a barrel
    "RopeHang",       # $11 Player_GrabRope
    "RopeTurn",       # $12 Player_OnRope, when the facing changes
    "RopeClimbUp",    # $13 Player_OnRope, moving up
    "RopeSlideDown",  # $14 Player_OnRope, moving down
    "Swim",           # $15 Player_SetKongSwimming
    "SwimStroke",     # $16 Player_Swim
    "Crouch",         # $17 Player_OnGround, entering Player_Crouch
    "StandUp",        # $18 Player_Crouch, when down is released
    "Recoil",         # $19 Player_Recoil
    "BarrelRide",     # $1a Player_StartBarrelRide
    "HandSlap",       # $1b Player_HandSlap (Donkey Kong only: Diddy's entry is empty)
    "Crawl",          # $1c Player_OnGround, under a low ceiling
    "CrawlStop",      # $1d Player_Crawl
]

# Banks searched for tables of frame header pointers (tracer.scan_frame_tables)
FRAME_TABLE_SCAN_BANKS = list(range(0x00, 0x10))

# Records that mix frame pointers with other words:
# (bank, start, count, words per record, columns that are frames)
FRAME_STRUCTS = [
    (0x0A, 0x60E7, 32, 4, (0, 2, 3)),  # rotating object: frame by angle; column 1 is a curve
]

# Flow script (bank $0d, RunFlowScript): entry points set by code
# (ld de, X / call SetFlowPointer) and the ending messages by language at $3976.
FLOW_ENTRIES = [0x5F58, 0x5F90, 0x5F92, 0x5F96, 0x5F9C, 0x5FA5, 0x5FB7, 0x5FBE, 0x5FC1,
                0x618F, 0x619A, 0x61A5, 0x61B0, 0x61BB, 0x6184]

# Constants that point into another bank, loaded where the tracer can't tell:
# (bank, address of the instruction, bank of the target)
FAR_CONSTANTS = [
    (0x00, 0x3960, 0x0D),   # State_ChooseEndingMessage: ld de, Flow_EndingHoard (101%)
    (0x08, 0x532E, 0x04),   # BarrelCannon_Fire: ld de, Anim_PlayerRambi_1
    (0x08, 0x5335, 0x04),   # BarrelCannon_Fire: ld de, Anim_PlayerExpresso_1
    (0x08, 0x533C, 0x04),   # BarrelCannon_Fire: ld de, Anim_PlayerEnguarde_1
    (0x08, 0x5341, 0x04),   # BarrelCannon_Fire: ld de, Anim_PlayerWinky_1
    (0x08, 0x5C81, 0x80),   # SquawksCrate_Open: ld de, BGPaletteSet_1A
    (0x09, 0x4A6B, 0x04),   # Player_EnterLevel_Begin: ld de, Anim_PlayerRambi_1
    (0x09, 0x4A72, 0x04),   # Player_EnterLevel_Begin: ld de, Anim_PlayerExpresso_1
    (0x09, 0x4A79, 0x04),   # Player_EnterLevel_Begin: ld de, Anim_PlayerEnguarde_1
    (0x09, 0x4A7E, 0x04),   # Player_EnterLevel_Begin: ld de, Anim_PlayerWinky_1
    (0x09, 0x5E59, 0x04),   # HurtPlayer: ld de, Anim_DK_Fall
    (0x09, 0x5E5E, 0x04),   # HurtPlayer: ld de, Anim_Diddy_Fall
    (0x09, 0x5ED7, 0x04),   # HurtPlayer: ld de, Anim_DK_Hurt
    (0x09, 0x5EDC, 0x04),   # HurtPlayer: ld de, Anim_Diddy_Hurt
    (0x09, 0x6244, 0x04),   # Player_SwapKongs: ld de, Anim_DK_Fall
    (0x09, 0x6249, 0x04),   # Player_SwapKongs: ld de, Anim_Diddy_Fall
    (0x09, 0x62C2, 0x04),   # Player_SwapKongs: ld de, Anim_DK_Fall
    (0x09, 0x62C7, 0x04),   # Player_SwapKongs: ld de, Anim_Diddy_Fall
    (0x0A, 0x42EC, 0x0A),   # VeryGnawty_Hit: ld de, VeryGnawty
    (0x0A, 0x42F6, 0x0A),   # VeryGnawty_Hit: ld de, VeryGnawty_AngryHop
    (0x0A, 0x43A9, 0x0A),   # VeryGnawty_AngryLand: ld de, VeryGnawty_AngryHop
    (0x0A, 0x43AE, 0x0A),   # VeryGnawty_AngryLand: ld de, VeryGnawty
    (0x0A, 0x4967, 0x0A),   # DumbDrum_Rise: ld de, DumbDrum_AimAtPlayer
    (0x0A, 0x496C, 0x0A),   # DumbDrum_Rise: ld de, DumbDrum_BeginSpawn
    (0x0A, 0x5113, 0x04),   # KingKRool_Defeated: ld de, Anim_Player_ExitAfterJingle_1
    (0x0A, 0x5118, 0x04),   # KingKRool_Defeated: ld de, Anim_Player_ExitAfterJingle_7
    (0x0A, 0x6E69, 0x80),   # StopGoTimer: ld de, BGPaletteSet_10
    (0x0A, 0x6E6E, 0x80),   # StopGoTimer: ld de, BGPaletteSet_0F
]

# Routines that start the flow script at de (bank $0d)
FLOW_FUNCS = [0x38C7]

# World map records: (bank, pointer table, count). The table is indexed by
# [$c30a], which comes from the per-location table at $05:491e.
WORLD_MAPS = (0x05, 0x4AA9, 8)

# Far jump used by the extra programs: push the return address ($3fd5) and
# the target address a byte at a time ("ld a, n / push af / inc sp"), put
# the bank in a and jump here; it switches banks and returns into the target.
FARJUMP_STACK = [0x3FDC]

# Far jump of the program in banks $50+: its runtime (copied from $51:42f4
# to $cb00) jumps through $cb99 with the bank in a and the target pushed
# last (return address, bank and the cleanup routine $cba7 pushed before).
FARJUMP_HL_STACK = [0xCB99]

# Funky's Fishing (bank $51), loaded by Fishing_LoadTiles (tiles, HDMA) and
# Fishing_LoadScreen (palettes, screens, box). Tile pieces: (start, tiles,
# VRAM bank, destination).
FISHING = {
    "bank": 0x51,
    "tiles": [(0x4D00, 0x7E, 0, 0x8000), (0x54E0, 0x80, 0, 0x9000), (0x5CE0, 0x78, 0, 0x8800),
              (0x6460, 0x02, 1, 0x9000), (0x6480, 0x36, 1, 0x8CA0), (0x67E0, 0x2B, 1, 0x8800)],
    "screens": [0x6A90, 0x6D60],   # one player; link play
    "box": 0x7030,                 # 12x4: 48 attributes, then 48 tiles, drawn at $98b4
    "bg_palettes": 0x7090,
    "obj_palettes": 0x70D0,
}

# Title screen pictures (bank $07, Title_Init). [$b0c1] & 3 picks one of
# four slots; slot 3 repeats slot 2, so there are three pictures. Tables:
# map pointers, palette pointers (256 bytes = 32 palettes), tilesets (bank,
# address) and palette-swap lists ((scroll line, source palette*8, $80 |
# slot*8), ending with $ff; Title_UpdatePalettes applies them as the title scrolls).
TITLES = {"bank": 0x07, "maps": 0x4117, "palettes": 0x411F, "tilesets": 0x4127, "lists": 0x4133, "count": 4}

# The front end's picture table (bank $f0): 149 records of (map, palettes,
# tiles), each a (bank, address) pair, indexed by number. Maps of the
# first records are 720 bytes (360 attributes, then 360 tile numbers);
# the rest are 360 tile numbers with attribute 0. Tiles are laid out in
# VRAM like a level tileset (see backgrounds.Tileset); tile data runs on
# across bank boundaries.
PICTURES = {"bank": 0xF0, "table": 0x54E7, "count": 149, "full_maps": 6, "heights": 0x53BD, "widths": 0x5452}

# Sound driver tables (bank 0) and data (see tools/banks.py)
SOUND = {
    "songs": 35,
    "song_banks": 0x30CE,    # db bank per song (PlaySong)
    "tempos": 0x3789,        # db per song -> $c322
    "song_table": 0x37AC,    # 4 channel stream pointers per song
    "note_periods": (0x3607, 63),   # dw frequency register values
    "table_3685": (0x3685, 17),     # dw NoiseNotes: NotePeriods entries 63-79, the noise channel's notes (NR43 values)
    "wave_patterns": (0x36F8, 9),   # 16-byte wave RAM patterns (LoadWavePattern)
    "sfx_table": (0x02, 0x70E4),    # dw per effect, indexed by id & $fe (StartSFX)
}

CAMERA_BANK = 0x06   # camera regions, pointed to by map headers ($c45c)

# Funky's Fishing digitized samples, played through NR50 by its LCD (HBlank) interrupt
SAMPLES = {"bank": 0x52, "table": 0x41C2, "count": 11}

# Full screens loaded by code rather than the flow script (LoadScreen with
# the bank in b): the world map's shops, picked by location type [$c30c]
EXTRA_SCREENS = [
    ((0x43, 0x6720), "Candy's Challenge"),   # Shop_CandysChallenge, type 2
    ((0x43, 0x6726), "Cranky's Cabin"),      # Shop_CrankysCabin, types 0 and 3
    ((0x42, 0x75E0), "Funky's Flights"),     # Shop_FunkysFlights, type 1
    ((0x74, 0x5490), "DK's banana hoard"),  # Shop_BananaHoard, type 4, song $09
]

# Tile data found by what loads it, outside the level/screen/picture tables:
# (bank, address, tile count, what it is)
EXTRA_TILES = [
    (0x40, 0x4000, 128, "dialogue font for the shops and maps (Shop_CandysChallenge etc., VRAM bank 1)"),
    (0x40, 0x4800, 9, "world map arrows and icons"),
    (0x40, 0x4A28, 256, "the DMG 'needs a Game Boy Color' screen (NotGBC copies $1000 bytes)"),
    (0x41, 0x4000, 312, "world map sprites (8x16 objects)"),
    (0x0D, 0x4010, 16, "Rare logo: rounded corner sprites"),
    (0x0D, 0x5980, 88, "Rare logo tiles (RareLogo_LoadAttributes copies $580 bytes)"),
    (0xFF, 0x6B30, 250, "front-end fonts"),
    # Crosshair Cranky animated background tiles (frames listed by $fe:79cf)
    (0xF5, 0x4AF0, 48, "Crosshair Cranky: Buddies Beware tile animation frames"),
    (0xF5, 0x4FF0, 320, "Crosshair Cranky: Kremlings and Kongs tile animation frames"),
    (0xF5, 0x63F0, 320, "Crosshair Cranky: Kremling Krackdown tile animation frames"),
    (0xF5, 0x77F0, 44, "Crosshair Cranky: Galleon Gunner tile animation frames"),
    (0xF5, 0x4DF0, 32, "Crosshair Cranky: tiles copied by Cranky_DrawAmmo"),
    (0x07, 0x6000, 12, "title screen sprite tiles (copied to VRAM $81c0)"),
    (0x08, 0x7800, 128, "animal buddy icons (Rambi, Expresso, Enguarde, Winky), 8x16 sprites"),
    (0xF2, 0x5760, 256, "Make Flag: 8 character portraits (on their side), 4 side borders, 4 end borders, 16 tiles each (FE_DrawBannerEndPiece, FE_DrawBannerBorder)"),
    (0xF1, 0x6F40, 10, "digits 1-5 (8x16) of the dropped TITLE option, copied to VRAM $8e60 (LoadLanguageWordTiles)"),
    (0xF1, 0x6A40, 80, "ON and OFF in five languages, 16 tiles each (8x16; LoadLanguageWordTiles)"),
    # the strip runs on from BGTiles_1b_4000 ($5fd0); WorldMap_LoadGalleonTiles copies a
    # 20-tile window of it to VRAM $8200, picked by [$c607] (WorldMapTileSources)
    (0x1B, 0x6000, 79, "world map animated tiles (rest of the $5fd0 strip)"),
    (0x31, 0x5CA0, 62, "sparkle sprite tiles (8x16) after the last frame tiles; no frame points here"),
    (0xF7, 0x7F60, 4, "cursor corner and arrow (FE_LoadStickerFrameTile, FE_LoadMenuFrameTiles)"),
    (0x55, 0x4870, 55, "Hi-Score tiles, copied to VRAM bank 1 at $8c90"),
    (0x55, 0x4BE0, 128, "Hi-Score tiles, copied to $9000"),
    (0x55, 0x53E0, 128, "Hi-Score tiles, copied to $8800"),
    (0x55, 0x5BE0, 32, "Hi-Score tiles, copied to VRAM bank 1 at $9000"),
]

# Front-end text in bank $ff that the text tables don't reach: per language
# the Winner/Loser lines, menu words read by address and length ("PAUSED",
# "CONTINUE", ...), $87-separated label lists and the closing message.
FE_TEXT_RUNS = [(0x4669, 631), (0x4C06, 14), (0x4EF3, 737), (0x586E, 699), (0x5E77, 22),
                (0x615B, 705), (0x677C, 22), (0x6A99, 128)]

# Framed thumbnails in bank $f3, listed by an 18-record table in bank $f1
# (slot, x, y, bank, tiles little-endian, width, height in tiles); read while
# browsing stickers
THUMBNAILS = {"table": (0xF1, 0x693A), "count": 18}


# Code the game copies to RAM and runs there (tools/ramcode.py): ROM bank and
# address, length, RAM address, the banks of the program that uses it (whose
# traced jumps and calls give entry points) and extra entry points (interrupt
# handlers installed by storing their address, and the like).
FE_BANKS = tuple(range(0xF0, 0x100))
FISHING_BANKS = tuple(range(0x50, 0x57))
# Routines the front-end program (banks $F0-$FE) copies from bank $F0 into
# RAM at start-up and then calls there: RAM address -> name. The ROM copies
# are named ..._Code in tools/names.py.
FE_RAM_NAMES = {
    0xC886: "FE_FarCopy",        # $F0:40EB, by FE_InstallFarCopy: copy de bytes hl -> bc from bank [$c800]
    0xC8A3: "FE_FarReadWord",    # $F0:4108: bc = word at hl in bank [$c800], hl += 2
    0xC8B9: "FE_FarReadByte",    # $F0:411E: c = byte at hl in bank [$c800], hl += 1
    0xC8CD: "FE_HDMA",           # $F0:4020, by FE_InstallRAMRoutines: bank a, hl -> bc, d blocks
    0xC8E7: "FE_FarCopySprites", # $F0:528B, by FE_InstallSpriteCopy
    0xC930: "FE_UpdateSound",    # $F0:52F8, by FE_InstallSoundRoutines
    0xC94B: "FE_PlaySong",       # $F0:5313
    0xCCF5: "FE_VBlankMenuColours",  # 3 colours after FE_VBlank_MenuBody's code
    0xFF87: "FE_OAMDMA",         # $F0:4016 (HRAM)
}

# Funky's Fishing's runtime (FishingRuntime, $51:42F4 copied to $CB00): entry
# points it calls in RAM, used in banks $50-$56
FISHING_RAM_NAMES = {
    0xCB00: "Fishing_SerialHandler",     # link play: exchanges the two Game Boys' state ($44/$66/$bb)
    0xCB99: "Fishing_FarJump",           # bank a; ret jumps to the target pushed last
    0xCBA7: "Fishing_FarReturn",         # pushed before a far jump: restores the caller's bank
    0xCBB2: "Fishing_FarReturnKeepFlags",
    0xCBCB: "Fishing_CopyBytes",         # bc bytes de -> hl
    0xCBD4: "Fishing_CopyBytesShort",    # b bytes
    0xCBDB: "Fishing_FillBytes",         # de bytes of b
    0xCBE3: "Fishing_FillBytesShort",    # d bytes of b
    0xCBE9: "Fishing_LinkStoreReceived",
    0xCBFF: "Fishing_LinkSendNext",
    0xCC21: "Fishing_RestartMainLoop",   # resets the stack, back to $50:41B6
    0xCC32: "Fishing_ReadWordTable51",   # bc = word c of the table at $51:44F1
    0xCC4E: "Fishing_PlaySample",        # sample c of the table in bank [$ffdd]
    0xCC91: "Fishing_PlaySong",
    0xCCA5: "Fishing_VBlank",            # updates the sound
    0xCCC0: "Fishing_STATScroll",        # scroll split at lines $2a and $3f
    0xCCE2: "Fishing_STATSample",       # one sample byte to NR50; Fishing_STATPatch jumps here on every other scanline
    0xFF80: "Fishing_OAMDMA",            # OAM DMA (HRAM); Fishing_VBlankWork sets the page it copies
    # operands the game rewrites inside that code
    0xCCDE: "Fishing_STATPatch",         # 2 bytes of Fishing_STATScroll, set to nop nop when samples stop
    0xCCE3: "Fishing_SampleBank",        # operand of Fishing_STATSample's ld a, n (the sample's bank)
    0xCCE8: "Fishing_SamplePos",         # operand of its ld a, [nn] (next sample byte)
}

RAM_CODE = [
    (0x51, 0x42F4, 0x1FD, 0xCB00, FISHING_BANKS, (0xCBB2, 0xCCA5, 0xCCC0, 0xCCE2), "=FishingRuntime"),
    (0xF1, 0x57F0, 65, 0xCCBA, FE_BANKS, (), None),
    (0xF1, 0x5831, 8, 0xCCFB, FE_BANKS, (), None),
    (0xF1, 0x5839, 68, 0xCD03, FE_BANKS, (), None),
    (0xF1, 0x587D, 147, 0xCD47, FE_BANKS, (), None),
    (0xF1, 0x5910, 5, 0xCDDA, FE_BANKS, (), None),
    (0xF1, 0x5915, 16, 0xCDDF, FE_BANKS, (), None),
    (0xF1, 0x5925, 63, 0xCDEF, FE_BANKS, (), None),
    (0xF1, 0x5964, 7, 0xCE80, FE_BANKS, (), None),
    (0xF1, 0x596B, 82, 0xCE2E, FE_BANKS, (), None),
    (0xFE, 0x761B, 134, 0xCC0E, FE_BANKS, (), None),
]
