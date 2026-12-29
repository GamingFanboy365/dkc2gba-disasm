"""Names for the high bytes of RAM pointers.

The code often sets only the high byte of a pointer (ld h, $b0) because the
low byte is an index or was computed before. PAGES says what such a byte
points to, so that it is written HIGH(sSaveFile0). The same page can hold
different things in different routines; ROUTINES has those cases.

Only ld b/d/h, n8 with a value of $a0-$df is looked up. A value that is not
a pointer (a counter, a coordinate, a link role) is None. Every routine
listed must be used, or generating the source stops with an error.
"""

_MAIN = {
    0xA8: "sLevelObjState", 0xA9: "sLevelObjX", 0xAB: "sLevelObjY",
    0xAD: "sLevelObjInit", 0xAF: "sSpawnGroupCount",
    0xB0: "sSaveFile0", 0xB1: "sSaveBackup1", 0xB2: "sSaveBackup2", 0xB3: "sSaveBackup3",
    0xC1: "wBGPalettes", 0xC2: "wBGPalettesOut", 0xC4: "wObjectFreeList",
    0xC5: "wSpriteLayer0", 0xC6: "wSpriteLayer1", 0xC7: "wSpriteLayer2",
    0xC8: "wMapNodeState", 0xC9: "wMapNodeExits", 0xCA: "wMapNodePaths",
    0xCE: "wTitlePalettes", 0xCF: "wTitlePaletteSwaps",
    0xD0: "wSoundChannel1", 0xD1: "wSoundChannel2",
    0xD2: "wSoundChannel3", 0xD3: "wSoundChannel4",
    0xD4: "wBonusesFound", 0xD5: "wPlatforms", 0xD6: "wObjPaletteSlots",
}
_MENUS = {
    0xB0: "sSaveFile0", 0xC0: "wFE_ShadowOAM", 0xD0: "wWRAMX",
    0xD4: "wFE_ScreenBuffer + $400", 0xDB: "wFE_GradientColours",
}
_CRANKY = {
    0xC0: "wFE_ShadowOAM", 0xCA: "wCranky_LinkBuffer", 0xCB: "wCranky_OAMBuffer",
}

PAGES = {}
for _b in range(0x00, 0x10):
    PAGES[_b] = _MAIN
for _b in range(0xF0, 0xF5):
    PAGES[_b] = _MENUS
PAGES[0xF5] = PAGES[0xFE] = _CRANKY

# (bank, routine): {page: name, or None for a plain number}
ROUTINES = {
    (0x00, "LoadMapColumn"): {0xC3: "wMapColumnBuffer"},
    (0x00, "LoadMapColumn_Vertical"): {0xC3: "wMapColumnBuffer"},
    (0x00, "LoadMapRow"): {0xC3: "wMapRowBuffer"},
    (0x00, "LoadMapRow_Vertical"): {0xC3: "wMapRowBuffer"},
    (0x00, "DrawMapArea"): {0xC3: "wMapColumnBuffer"},
    (0x00, "DrawMapArea_Vertical"): {0xC3: "wMapColumnBuffer"},
    (0x00, "DrawWorldMapScreen"): {0xC3: "wMapRowBuffer"},
    (0x00, "WorldMapLCDHandler"): {0xC5: "wRasterTable"},
    (0x0F, "Save_ComputeSummaries"): {0xC3: "wFileSummaries"},
}

# Other instructions that hold a byte of a RAM or HRAM address, mostly in
# pointer arithmetic: (bank, routine): {(instruction, value): expression}
OTHER = {
    (0x00, "LoadMapColumn"): {("add a", 0xD0): "HIGH(wWRAMX)"},
    (0x00, "LoadMapRow"): {("add a", 0xD0): "HIGH(wWRAMX)"},
    (0x00, "LoadMapColumn_Vertical"): {("add a", 0xD0): "HIGH(wWRAMX)", ("or", 0xD0): "HIGH(wWRAMX)"},
    (0x00, "LoadMapRow_Vertical"): {("add a", 0xD0): "HIGH(wWRAMX)"},
    (0x00, "DrawMapArea"): {("or", 0xD0): "HIGH(wWRAMX)", ("ld a", 0xC3): "HIGH(wMapColumnBuffer)"},
    (0x00, "DrawMapArea_Vertical"): {("or", 0xD0): "HIGH(wWRAMX)", ("ld a", 0xC3): "HIGH(wMapColumnBuffer)"},
    (0x00, "SetMapCell"): {("or", 0xD0): "HIGH(wWRAMX)"},
    (0x00, "GetTerrainUnderObject"): {("or", 0xD0): "HIGH(wWRAMX)"},
    (0x00, "DrawObject"): {
        ("ld d", 0xFF): "HIGH(hSpriteLayerFill)",
        ("ld a", 0xA2): "LOW(hSpriteLayerFill)", ("add a", 0xA2): "LOW(hSpriteLayerFill)",
        ("ld a", 0xC5): "HIGH(wSpriteLayer0)", ("sub", 0xC5): "HIGH(wSpriteLayer0)"},
    (0x00, "HUD_DrawItems"): {("ld a", 0xC5): "HIGH(wSpriteLayer0)"},
    (0x00, "DrawPauseScreen"): {("ld a", 0xC0): "HIGH(wShadowOAM)"},
    (0x00, "BuildSpawnGrid"): {("or", 0xA0): "HIGH(sWorkRAM)"},
    (0x00, "SpawnObjectsOnScroll"): {("or", 0xA0): "HIGH(sWorkRAM)"},
    (0x00, "GetLevelObjStringSlot"): {("add a", 0xD8): "HIGH(wLevelObjStrings)"},
    (0x00, "ApplyObjInit"): {("ld a", 0xC8): "HIGH(wObjects)"},
    (0x00, "UpdateMusic"): {("cp", 0xD4): "HIGH(wSoundChannel4) + 1"},
    (0x00, "CheckChannelSFX"): {("ld a", 0xCF): "HIGH(wSoundChannel1) - 1"},
    (0x00, "StartSFX"): {("ld a", 0xD0): "HIGH(wSoundChannel1)"},
    (0x0A, "QueenB_PaletteColour"): {("add a", 0x80): "LOW(wOBJPalettes)", ("adc a", 0xC1): "HIGH(wOBJPalettes)"},
    (0x0A, "FuelPlatform_Travel"): {("add a", 0x80): "LOW(wOBJPalettes)", ("adc a", 0xC1): "HIGH(wOBJPalettes)"},
    (0x0D, "RareLogo_StartHDMA"): {("ld a", 0xC8): "HIGH(wRareLogoBuffer)"},
    (0x0F, "Save_ComputeSummaries"): {("add a", 0xC2): "LOW(sStickersFound)", ("adc a", 0xB0): "HIGH(sStickersFound)"},
    (0xF1, "FE_StickerBook_DrawSticker"): {("add a", 0xD0): "HIGH(wFE_ScreenBuffer)"},
    (0xFE, "Cranky_DrawTarget"): {("add a", 0xD4): "HIGH(wCranky_ScreenBuffer + $400)"},
}

# Low bytes for ldh a, [c]
OTHER.update({
    (0xF5, "Cranky_ResetState"): {("ld c", 0xBD): "LOW(hCranky_LinkIn2)"},
    (0xFE, "Cranky_LinkPacket_Code"): {("ld c", 0x9D): "LOW(hCranky_LinkOut)"},
    (0xFE, "Cranky_LinkSendPacket_Code"): {("ld c", 0xAD): "LOW(hCranky_LinkIn)",
                                           ("ld c", 0xBD): "LOW(hCranky_LinkIn2)"},
})

# 16-bit immediates and addresses the general rules leave as numbers:
# (bank, routine): {value: name}
WORDS = {
    (0x08, "BarrelCannon_Loaded"): {0x51C8: "BarrelCannon_TurnToAim", 0x5400: "BarrelCannon_AutoRotate",
                                    0x5458: "BarrelCannon_SwingForward"},
    (0x08, "BarrelCannon_TurnToAim"): {0x5227: "BarrelCannon_Fire", 0x5400: "BarrelCannon_AutoRotate"},
    (0x09, "Tire_BouncePlayer"): {0xFF82: "hJoyUsed"},
    (0x50, "Fishing_LinkGame"): {0xFF8A: "hFishing_LinkIn", 0xFFED: "hFishing_FinalPartnerScore",
                                 0xFFE9: "hFishing_FinalScore"},
    (0x50, "Fishing_CheckScore5Million"): {0xFFC8: "hFishing_Scratch"},
    (0x50, "Fishing_CheckNextLevel"): {0xFFC8: "hFishing_Scratch"},
    (0x50, "Fishing_LinkSendState"): {0xFFAA: "hFishing_LinkOutB", 0xFF9A: "hFishing_LinkOutA"},
    (0x50, "Fishing_VBlankWork"): {0xFF81: "Fishing_OAMDMA + 1"},  # its ld a, n: the source page
    (0x50, "Fishing_ClearHRAM"): {0xFF80: "_HRAM"},
    (0x51, "FishingRuntime"): {0xFF8A: "hFishing_LinkIn", 0xCCE9: "Fishing_SamplePos + 1"},
    (0xF0, "FE_SaveHRAM"): {0xFF80: "_HRAM"},
    (0xF0, "FE_RestoreHRAM"): {0xFF80: "_HRAM"},
    (0xF0, "FE_SaveState"): {0xFF80: "_HRAM"},
    (0xF0, "FE_RestoreState"): {0xFF80: "_HRAM"},
    (0xF2, "FE_Link_AgreeOnChoices"): {
        0xFF9D: "hFE_LinkBuffer", 0xFFA0: "hFE_LinkBuffer + 3",
        0xFFA3: "hFE_LinkBuffer + 6", 0xFFA6: "hFE_LinkBuffer + 9"},
    (0xF5, "Cranky_ResetState"): {0xFFAD: "hCranky_LinkIn"},
    (0xFE, "Cranky_LinkStart_Code"): {0xFF9D: "hCranky_LinkOut"},
}

# 16-bit immediates that only look like RAM addresses: (bank, routine, value)
NUMBERS = {
    (0x0F, "Save_Checksum", 0xAA55),  # the checksum's seed
    (0xF2, "FE_Alphabet_DrawArrows", 0xA048),  # a sprite position: y $a0, x $48
}

_used = set()


def byte_name(bank, routine, op, v):
    """Expression for the operand v of an 8-bit instruction, or None. op is
    the instruction up to its operand: "ld h", "add a", "or"..."""
    key = (bank, routine)
    t = OTHER.get(key, {}).get((op, v))
    if t:
        _used.add((key, op, v))
        return t
    if op in ("ld b", "ld d", "ld h") and 0xA0 <= v <= 0xDF:
        r = ROUTINES.get(key, {})
        if v in r:
            _used.add((key, v))
            return r[v] and "HIGH(%s)" % r[v]
        n = PAGES.get(bank, {}).get(v)
        return n and "HIGH(%s)" % n
    return None


def word_name(bank, routine, v):
    n = WORDS.get((bank, routine), {}).get(v)
    if n:
        _used.add(((bank, routine), "word", v))
    return n


def is_number(bank, routine, v):
    k = (bank, routine, v)
    if k in NUMBERS:
        _used.add(k)
        return True
    return False


def check_used():
    """Stop if an entry never matched an instruction."""
    want = {(k, v) for k, d in ROUTINES.items() for v in d}
    want |= {(k, op, v) for k, d in OTHER.items() for op, v in d}
    want |= {(k, "word", v) for k, d in WORDS.items() for v in d}
    want |= NUMBERS
    if want - _used:
        raise SystemExit("rampages.py: entries that match nothing: %s"
                         % sorted(map(str, want - _used)))
