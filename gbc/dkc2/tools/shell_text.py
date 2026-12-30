"""DKC2's names and shop lines, by string number from the GBA ROM, as text bank $10 (English) of the engine.

DKC2 (USA) has English only and the DKC2 build never leaves language 0, so the other language banks are not reached.

A shop's text box shows three lines of 18 letters. LoadTextString writes at most 31 lines, and the box goes on by four
lines at a time, so a page is three lines and an empty one.
"""
import re

import text

NAMES_COLUMNS = 10                  # sprites on one line
BOX_COLUMNS, BOX_LINES, MAX_PAGES = 18, 3, 7

WORLDS, LEVELS, SHOPS = 0, 1, 2     # string numbers: lists of names, one a line

FLY = "A: Fly!\nB: Go back"
NO_QUIZ = "(There is no quiz\nin this version.)"

SAVED = "(The game saves\nby itself after\nevery level.)"        # so she sells no saves, and her lesson on them is left out
NO_LOST_WORLD = "(The Lost World is\nnot open yet.)"      # while the level that he sells is not made
PAY = "A: Pay up\n(15 Kremkoins)\nB: Run away"
ENTER = "A: Enter the\nLost World\nB: Go back"
# The GBA has six hints for every world, from string 340 on; string 405 and on name the levels they are for, a world each.
HINT = "hint"
# Wrinkly's lessons that are true here: the string with their names, the line of it, the lesson
LESSONS = [(777, 2, 739), (777, 4, 742), (778, 0, 743), (778, 2, 745), (778, 4, 748), (779, 0, 749), (779, 1, 751),
           (780, 0, 757), (780, 1, 759), 734, 740]
BUTTONS = {"\x01": "A", "\x02": "B"}

# groups 0 to 14 and 16 on: d for LoadTextString and LoadRandomText is twice the number (dkc2/shell_shop.asm uses them).
# An entry is a list of string numbers, (number, sentences to take), (who says it, number) or text of our own.
GROUPS = {
    0: [[296], [297], [298]],                                       # Cranky: welcome
    1: [[(HINT, i)] for i in range(6)],                             # Cranky: World 1's hints
    2: [[(698, 4), SAVED]],                                         # Wrinkly: first visit
    3: [[699], [700], [701], [702], [703], [704], [706]]            # Wrinkly: later
       + [[lesson] for lesson in LESSONS],
    4: [[(783, 2), NO_LOST_WORLD]],                                 # Klubba: first visit
    5: [[94, NO_QUIZ]],                                             # Swanky: later
    6: [[(648, 2), FLY]],                                           # Funky: first visit
    7: [[649, FLY], [655, FLY], [656, FLY]],                        # Funky: later
    8: [[(HINT, i)] for i in range(6, 12)],                         # Cranky: World 2's hints, and so on
    9: [[(HINT, i)] for i in range(12, 18)],
    10: [[(HINT, i)] for i in range(18, 24)],
    11: [[(HINT, i)] for i in range(24, 30)],
    12: [[(HINT, i)] for i in range(30, 36)],
    13: [[(HINT, i)] for i in range(36, 41)],                       # the Lost World's; Cranky is not in World 7
    14: [[785, NO_LOST_WORLD], [789], [790]],                       # Klubba: later
    16: [[(783, 4), PAY]],                                          # Klubba with something to sell: first visit
    17: [[n, PAY] for n in range(784, 792)],                        # later
    18: [[n, ENTER] for n in range(808, 816)],                      # when it is paid for
    19: [[n] for n in range(792, 800)],                             # not enough
    20: [[n] for n in range(808, 816)],                             # paid now
    21: [[(381, 3), 382], [382], [383]],                              # Cranky's welcome in the Lost World
    22: [[385]],                                                    # the end: Donkey Kong
    23: [[386]],                                                    # K. Rool calls
    24: [[(387, slice(0, 3))]],                                     # Cranky; what follows it on the GBA, his awards, is left out
    25: [[(387, slice(3, 6))]],
    26: [[("K. Rool: ", 388), ("Funky: ", 389), ("K. Rool: ", 390)]],
}
# group 15: names. A level's is its number, then the worlds, the shops, and the worlds that are not open yet
WORLD_NAMES, SHOP_NAMES, SHUT_WORLDS, SHUT_LEVEL, LEAVE_NAME = 0x30, 0x38, 0x3D, 0x45, 0x46


def level_name(level, is_open):
    return level if is_open else SHUT_LEVEL


def world_name(world, is_open):
    return (WORLD_NAMES if is_open else SHUT_WORLDS) + world - 1


# the levels' numbers in the order of the GBA's lists (docs/worlds.md)
LEVEL_ORDER = [0x21, 0x01, 0x04, 0x13, 0x03, 0x23, 0x0C, 0x10, 0x05, 0x0E, 0x15, 0x24, 0x06, 0x07, 0x08, 0x09, 0x0A, 0x0D,
               0x25, 0x02, 0x0F, 0x11, 0x12, 0x14, 0x16, 0x26, 0x17, 0x18, 0x19, 0x1A, 0x1B, 0x27, 0x1C, 0x1D, 0x1E, 0x1F,
               0x20, 0x22, 0x28, 0x2A, 0x29, 0x2B, 0x2C, 0x2E, 0x2F, 0x2D, 0x0B]
NAMES = {level: (LEVELS, i) for i, level in enumerate(LEVEL_ORDER)}         # (list, line) or text of our own
NAMES.update({WORLD_NAMES + i: (WORLDS, i) for i in range(8)})
NAMES.update({SHUT_WORLDS + i: "World %d:\nnot open yet" % (i + 1) for i in range(8)})
NAMES.update({SHOP_NAMES + i: (SHOPS, line) for i, line in enumerate((0, 4, 1, 2, 3))})
NAMES[SHUT_LEVEL] = "This level:\nnot open yet"
NAMES[LEAVE_NAME] = (2, 5)          # Leave Lost World
LAST_NAME = LEAVE_NAME


def wrap(s, columns):
    lines = [""]
    for word in s.split():
        if len(word) > columns:
            raise SystemExit("too long for a line: %r" % word)
        if lines[-1] and len(lines[-1]) + 1 + len(word) > columns:
            lines.append("")
        lines[-1] += (" " if lines[-1] else "") + word
    return lines


def box_text(strings, parts):
    pages = []
    for part in parts:
        if isinstance(part, str):
            lines = part.split("\n")
            pages.append(lines + [""] * (BOX_LINES - len(lines)))
            continue
        if isinstance(part, tuple) and len(part) == 3:
            names, line, number = part
            lines = wrap("%s: %s" % (strings[names].split("\n")[line], strings[number]), BOX_COLUMNS)
            for i in range(0, len(lines), BOX_LINES):
                pages.append((lines[i:i + BOX_LINES] + [""] * BOX_LINES)[:BOX_LINES])
            continue
        number, take = part if isinstance(part, tuple) else (part, None)
        if number == HINT:
            level = strings[405 + take // 6].split("\n")[take % 6]
            lines = wrap("%s: %s" % (level, strings[340 + take]), BOX_COLUMNS)
            for i in range(0, len(lines), BOX_LINES):
                pages.append((lines[i:i + BOX_LINES] + [""] * BOX_LINES)[:BOX_LINES])
            continue
        speaker = ""
        if isinstance(number, str):
            speaker, number, take = number, take, None
        sentences = re.split(r"(?<=[.!?])(?<!\bK\.)\s+", strings[number].strip())
        lines = wrap(speaker + " ".join(sentences[take if isinstance(take, slice) else slice(take)]), BOX_COLUMNS)
        for i in range(0, len(lines), BOX_LINES):
            pages.append((lines[i:i + BOX_LINES] + [""] * BOX_LINES)[:BOX_LINES])
    if len(pages) > MAX_PAGES:
        raise SystemExit("string %s: %d pages, at most %d fit" % (parts, len(pages), MAX_PAGES))
    if len(pages) == 1:
        while not pages[0][-1]:
            pages[0].pop()
    return "\n\n".join("\n".join(" " + line if line else "" for line in p) for p in pages)


def encoded(s):
    raw = s.replace("\u2019", "'").replace("\u201c", '"').replace("\u201d", '"').encode("cp850").replace(b"\n", b"\r")
    raw = raw.replace(b'"', b"\x9c")                                # the font's quotation mark is at the pound sign
    if any(c < 32 and c != 13 for c in raw):
        raise SystemExit("a button sign in %r" % s)
    return raw + b"\0"


def strings_of(rom):
    return {n: s.translate(str.maketrans(BUTTONS)) for n, (_, s) in text.bank_strings(rom.d, rom.ar.types[8][0]).items()}


def build(rom, out, open_levels):
    strings = strings_of(rom)
    rows = ["; Made by dkc2/tools/shell_text.py from the GBA ROM: do not commit", "ShellTextGroups:"]
    rows.append("\tdw " + ", ".join(".group%d" % i if i in GROUPS or i == 15 else ".empty" for i in range(max(GROUPS) + 1)))
    body = []
    count = {}
    for g, entries in GROUPS.items():
        rows.append(".group%d: dw " % g + ", ".join(".t%d_%d" % (g, i) for i in range(len(entries))))
        count[g] = len(entries)
        for i, parts in enumerate(entries):
            body.append((".t%d_%d" % (g, i), box_text(strings, parts)))
    rows.append(".group15:")
    for n in range(LAST_NAME + 1):
        rows.append("\tdw " + (".n%d" % n if n in NAMES else ".blank"))
        if n in NAMES:
            v = NAMES[n]
            name = v if isinstance(v, str) else "\n".join(wrap(strings[v[0]].split("\n")[v[1]], NAMES_COLUMNS))
            body.append((".n%d" % n, name + "\n"))                   # the map centres a line when it ends
    rows += [".empty:", "\tREPT 32", "\tdw .blank", "\tENDR", ".blank: db 0"]
    for label, s in body:
        rows.append("%s: db %s" % (label, ", ".join(map(str, encoded(s)))))
    out("texts.asm", "\n".join(rows) + "\n")
    out("texts.inc", "".join("DEF SHELL_TEXTS_%d EQU %d\n" % kv for kv in count.items())
        + "DEF LOST_OPEN EQU %%%s ; the Lost World's levels that are made, from the first on\n"
        % "".join("01"[level in open_levels] for level in range(0x2F, 0x2A, -1)))
    return {}
