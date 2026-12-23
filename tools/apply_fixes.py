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
"""
import glob
import os
import re
import subprocess
import sys
import tempfile

from common import REPO_ROOT


def assemble(body, base, off, syms):
    with tempfile.TemporaryDirectory() as t:
        src, obj, elf, out = (os.path.join(t, x) for x in ("f.s", "f.o", "f.elf", "f.bin"))
        calls = "".join("\t.thumb_set %s, base + (0x%08X - 0x%08X)\n" % (n, syms[n], base)
                        for n in sorted(set(re.findall(r"(?:\bbl|\.word)\s+([A-Za-z_]\w+)", body))))
        with open(src, "w") as f:
            f.write("\t.syntax unified\n\t.thumb\n\t.balign 4\nbase:\n%s%s%s\t.ascii \"<END>\"\n"
                    % (calls, "\t.space 0x%X\n" % off if off else "", body))
        subprocess.run(["arm-none-eabi-as", "-mcpu=arm7tdmi", "-o", obj, src], check=True)
        subprocess.run(["arm-none-eabi-ld", "-Ttext=0x%08X" % base, "-e", "0", "-o", elf, obj], check=True)
        subprocess.run(["arm-none-eabi-objcopy", "-O", "binary", "-j", ".text", elf, out], check=True)
        with open(out, "rb") as f:
            return f.read()[off:].split(b"<END>")[0]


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
            at = syms[fn] - 0x08000000 + off
            old = rom[at:at + 2 * len(was)]
            if any(w != "...." and w != old[2 * i:2 * i + 2].hex() for i, w in enumerate(was)):
                sys.exit("%s: %s does not hold the expected code in %s" % (name, fn, ver))
            new = assemble(part, syms[fn], off, syms)
            if len(new) != len(old):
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
