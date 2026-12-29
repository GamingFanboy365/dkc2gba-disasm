"""Optional fixes for eight bugs of the original game (docs: docs/bugs.md).

The normal build reproduces the original ROM, bugs included. "make bugfix"
assembles the same sources with BUGFIX defined and writes dkc_bugfix.gbc.
tools/emit.py puts each fix next to the original code:

    IF DEF(BUGFIX)
        (fixed)
    ELSE
        (original)
    ENDC

Every fix takes exactly as many bytes as the code it replaces, so nothing else
in the ROM moves. The original lines are compared with what the generator
writes, so a fix can't end up at the wrong place unnoticed.
"""


def _fishing_levels(steps):
    """Funky's Fishing's table of frames per step, one entry a level."""
    lines = ["ld a, $%02x" % steps[0], "ld [wFishing_LevelMeter], a", "ld [wFishing_MeterStart], a", "ld [hli], a"]
    for n in steps[1:]:
        lines += ["ld a, $%02x" % n, "ld [hli], a"]
    return lines


# (bank, address): (what it fixes, original lines, fixed lines)
FIXES = {
    (0x08, 0x52AE): ("halve the launch speed properly",
                     ["rl e"], ["rr e"]),
    (0x08, 0x52D9): ("halve the launch speed properly",
                     ["rl e"], ["rr e"]),
    (0x08, 0x4AD0): ("speed up as much to the left as to the right",
                     ["sub $40"], ["sub $20"]),
    (0x08, 0x55CA): ("use the object's own number",
                     ["ld l, a"], ["ld l, [hl]"]),
    (0x08, 0x562D): ("use the object's own number",
                     ["ld l, a"], ["ld l, [hl]"]),
    (0x09, 0x7492): ("use the object's own number",
                     ["ld l, a"], ["ld l, [hl]"]),
    (0x09, 0x7501): ("use the object's own number",
                     ["ld l, a"], ["ld l, [hl]"]),
    (0xF2, 0x50DF): ("end like a banner with a border, which checks for a printer error",
                     ["ld a, BANK(FE_EnableInterrupts_Printer)", "ld hl, FE_EnableInterrupts_Printer"], ["jp .last_strip", "nop", "nop"]),
    (0xF0, 0x6BAE): ("put the start of the line back on the stack",
                     ["jr .next_char"], ["jr .next_line"]),
    # goes on in the blue banana's code, which turns the ring back
    (0x09, 0x4550): ("turn the ring back, not the letter",
                     ["ld hl, wObjects + OBJ_VAR_31", "call NegateObjectWord", "ld a, $28", "ld [wSFXQueue + 1], a"],
                     ["ld a, $28", "ld [wSFXQueue + 1], a", "jr SpellBonus_BlueBanana_Touch.turn_back",
                      "nop", "nop", "nop", "nop"]),
    (0xFE, 0x458B): ("read the points still to give instead of overwriting them",
                     ["ld [wCranky_PointsToGive], a"], ["ld a, [wCranky_PointsToGive]"]),
    # both halves of the fishing timer fix are what the Japanese version does
    (0x50, 0x470F): ("the Japanese version's table, for the corrected index in Fishing_CheckNextLevel",
                     _fishing_levels([70, 65, 60, 55, 50, 45, 40, 35, 30]),
                     _fishing_levels([65, 60, 55, 50, 45, 40, 35, 30, 25])),
    (0x50, 0x595F): ("level 1 is the first entry of the table",
                     ["ld hl, wFishing_LevelMeters"], ["ld hl, wFishing_LevelMeters - 1"]),
}

# extra labels the fixes jump to: (bank, address): label
LABELS = {
    (0x09, 0x4563): ".turn_back",
    (0xF2, 0x5174): ".last_strip",
    (0xF0, 0x6B69): ".next_line",
}
