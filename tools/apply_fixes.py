#!/usr/bin/env python3
"""Apply the bug fixes in fixes/ to a built ROM.

    tools/apply_fixes.py us                  build/us.gba -> build/us_fixed.gba, with every fix
    tools/apply_fixes.py us --only NAME,...  only these (file names without .s)

A fix is Thumb code that replaces instructions in place: "@ site: Function+offset" says where, and "@ was: ..." gives
the original bytes ("...." for a call or address, which differs per version). It must have the same length and use
`base` for the address of the function. Function names from symbols/<ver>.sym can be called, and `.word Name` gives the
address with the Thumb bit, as in a state pointer.

A file can hold several fixes, each starting at its own "@ site:" line. Where a function differs between the versions,
the line can end in the versions it is for, such as "(eu jp)". The ROM has no free space, so code that does not
fit in place goes into a function that nothing refers to (docs/unused.md), which the other sites then call.
"@ was: unused" stands for all bytes of such functions, up to the next one that is in use. Less than that may be used.

New dialogue is written as .text8 "..." (cp1252) or .text16 "..." (Japanese), with / for a new line, | for a new page
and $ for the end. A label that starts with gFix can be used by the later sites of the file; .texts writes the addresses
of a list of them and passes over those the version does not have.
"""
import glob
import os
import re
import subprocess
import sys
import tempfile
import unicodedata

from common import REPO_ROOT
from text import JP_GLYPHS, JP_MARK


def text8(s):
    return bytes(s, "cp1252").translate(bytes.maketrans(b"/|$", b"\n\x0c\0"))


def text16(s):
    """The reverse of text.jp_decode, one u16 per character with its mark. The font draws katakana ri and he with the
    hiragana shapes."""
    out = []
    marks = {m: hi for hi, m in JP_MARK.items()}
    for ch in s:
        if ch in "/|$":
            out.append({"/": 0xFFFF, "|": 0xFFFE, "$": 0xFFFD}[ch])
            continue
        c, mark = (unicodedata.normalize("NFD", ch) + "\0")[:2]
        c = {"リ": "り", "ヘ": "へ", "ー": "-"}.get(c, c)
        if c in JP_GLYPHS:
            code = 0x80 + JP_GLYPHS.index(c)
        else:
            row, col = divmod(ord(c) - 0x20, 13)
            if not 0 <= row < 8:
                sys.exit("no glyph for " + ch)
            code = row << 4 | col
        out.append(code | marks.get(mark, 0) << 8)
    return b"".join(c.to_bytes(2, "little") for c in out)


def expand(body, syms):
    """Turn .text8, .text16 and .texts into .byte and .word."""
    body = re.sub(r'\.text(8|16) "([^"]*)"',
                  lambda m: ".byte " + ",".join(map(str, (text8 if m[1] == "8" else text16)(m[2]))), body)

    def texts(m):
        names = [n for n in re.findall(r"\w+", m[1]) if n in syms]
        return ".word " + ", ".join(names) if names else ""
    return re.sub(r"\.texts (.+)", texts, body)


def unused_size(ver, fn):
    """Bytes from the unreferenced function fn to the next one that is in use."""
    with open(os.path.join(REPO_ROOT, "asm", ver, "functions.txt")) as f:
        fns = [line.split() for line in f if not line.startswith("#")]
    first = i = next(i for i, x in enumerate(fns) if x[2] == fn)
    while "unreferenced" in fns[i]:
        i += 1
    if i == first:
        sys.exit("%s is in use in %s" % (fn, ver))
    return int(fns[i][0], 16) - int(fns[first][0], 16)


def assemble(body, base, off, syms):
    """Return the code and the addresses of its gFix labels."""
    body = expand(body, syms)
    with tempfile.TemporaryDirectory() as t:
        src, obj, elf, out = (os.path.join(t, x) for x in ("f.s", "f.o", "f.elf", "f.bin"))
        names = set(re.findall(r"(?:\bbl|\.word)\s+([A-Za-z_]\w+)", body)) | set(re.findall(r"\bgFix\w+\b(?!:)", body))
        calls = "".join("\t.%s %s, base + (0x%08X - 0x%08X)\n"
                        % ("set" if n.startswith("gFix") else "thumb_set", n, syms[n], base) for n in sorted(names))
        with open(src, "w") as f:
            f.write("\t.syntax unified\n\t.thumb\n\t.balign 4\nbase:\n%s%s%s\t.ascii \"<END>\"\n"
                    % (calls, "\t.space 0x%X\n" % off if off else "", body))
        subprocess.run(["arm-none-eabi-as", "-mcpu=arm7tdmi", "-o", obj, src], check=True)
        subprocess.run(["arm-none-eabi-ld", "-Ttext=0x%08X" % base, "-e", "0", "-o", elf, obj], check=True)
        subprocess.run(["arm-none-eabi-objcopy", "-O", "binary", "-j", ".text", elf, out], check=True)
        with open(out, "rb") as f:
            code = f.read()[off:].split(b"<END>")[0]
        nm = subprocess.run(["arm-none-eabi-nm", elf], check=True, capture_output=True, text=True).stdout
        return code, {m[2]: int(m[1], 16) for m in re.finditer(r"^(\w+) . (gFix\w+)$", nm, re.M)}


def main():
    ver = sys.argv[1]
    only = sys.argv[3].split(",") if "--only" in sys.argv else None
    syms = {}
    with open(os.path.join(REPO_ROOT, "symbols", ver + ".sym")) as f:
        for m in re.finditer(r"^(08[0-9A-F]{6}) (\w+)", f.read(), re.M):
            syms[m[2]] = int(m[1], 16)
    with open(os.path.join(REPO_ROOT, "build", ver + ".gba"), "rb") as f:
        rom = bytearray(f.read())
    done = 0
    for p in sorted(glob.glob(os.path.join(REPO_ROOT, "fixes", "*.s"))):
        name = os.path.basename(p)[:-2]
        if only and name not in only:
            continue
        with open(p) as f:
            s = f.read()
        for part in re.split(r"^(?=@ site: )", s, flags=re.M)[1:]:
            fn, off, only_ver = re.match(r"@ site: (\w+)\+(0x[0-9A-F]+)(?: \(([a-z ]+)\))?", part).groups()
            if only_ver and ver not in only_ver.split():
                continue
            was = re.search(r"^@ was: (.+)", part, re.M)[1].split()
            off = int(off, 16)
            unused = was == ["unused"]
            if unused:
                was = ["...."] * (unused_size(ver, fn) // 2)
            at = syms[fn] - 0x08000000 + off
            old = rom[at:at + 2 * len(was)]
            if any(w != "...." and w != old[2 * i:2 * i + 2].hex() for i, w in enumerate(was)):
                sys.exit("%s: %s does not hold the expected code in %s" % (name, fn, ver))
            new, labels = assemble(part, syms[fn], off, syms)
            syms.update(labels)
            if len(new) > len(old) or (len(new) < len(old) and not unused):
                sys.exit("%s: %s: %d bytes, must be %d" % (name, fn, len(new), len(old)))
            rom[at:at + len(new)] = new
            print("%s: %s at 0x%08X (%s)" % (ver, name, at + 0x08000000, fn))
        done += 1
    if only and done != len(only):
        sys.exit("unknown fix in --only")
    with open(os.path.join(REPO_ROOT, "build", ver + "_fixed.gba"), "wb") as f:
        f.write(rom)


if __name__ == "__main__":
    main()
