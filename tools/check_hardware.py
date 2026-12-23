#!/usr/bin/env python3
"""Check a finished ROM for what a real GBA and a flash cart need: header and save marker (docs/hardware.md).

    python3 tools/check_hardware.py build/us_fixed.gba ...
"""
import hashlib
import re
import sys

LOGO_SHA1 = "17daa0fec02fc33c0f6abb549a8b80b6613b48ee"


def problems(rom):
    out = []
    if rom[3] != 0xEA:
        out.append("0x00 is not an ARM branch")
    if hashlib.sha1(rom[0x04:0xA0]).hexdigest() != LOGO_SHA1:
        out.append("wrong boot logo")
    if not re.fullmatch(rb"[A-Z0-9 ]+\0*", rom[0xA0:0xAC]) or not re.fullmatch(rb"[A-Z0-9]{4}", rom[0xAC:0xB0]):
        out.append("bad title or game code")
    if rom[0xB2] != 0x96 or rom[0xB3] != 0:
        out.append("wrong fixed value or unit code")
    if rom[0xBD] != (-sum(rom[0xA0:0xBD]) - 0x19) & 0xFF:
        out.append("wrong complement check")
    marks = [m for m in re.finditer(rb"(?:SRAM(?:_F)?|EEPROM|FLASH(?:512|1M)?)_V\d+", rom)]
    if len(marks) != 1 or marks[0].start() % 4 or not marks[0][0].startswith(b"EEPROM_V"):
        out.append("needs exactly one aligned EEPROM marker")
    if len(rom) > 1 << 25:
        out.append("larger than 32 MB")
    return out


if __name__ == "__main__":
    bad = 0
    for path in sys.argv[1:]:
        with open(path, "rb") as f:
            p = problems(f.read())
        print("%s: %s" % (path, "; ".join(p) or "header and save marker ok"))
        bad += len(p)
    sys.exit(1 if bad else 0)
