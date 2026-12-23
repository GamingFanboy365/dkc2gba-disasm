#!/usr/bin/env python3
"""Symbol files (symbols/<ver>.sym: "<hexaddr> <name> [; comment]") and the progress tracker.

  symbols.py check                  fail on duplicate symbols and on names of things that only exist in DKC3
  symbols.py progress [--write]     print the progress table; --write also updates README.md

Comment prefixes: "data" = data symbol, "local" = label inside a function, "arm" = ARM code,
"auto" = provisional label (tools/auto_names.py), not counted as named.
Porting between versions (and from DKC3): tools/xmatch.py.
"""
import os
import re
import sys

from common import REPO_ROOT, ROM_BASE, VERSIONS, load, u32

SYMDIR = os.path.join(REPO_ROOT, "symbols")
LABELS = {"us": "USA (B2DE)", "eu": "Europe (B2DP)", "jp": "Japan (B2DJ)"}


def read_syms(ver):
    path = os.path.join(SYMDIR, ver + ".sym")
    out = []
    if not os.path.exists(path):
        return out
    for line in open(path):
        line = line.split("#", 1)[0] if line.startswith("#") else line
        m = re.match(r"\s*([0-9A-Fa-f]{8})\s+(\S+)\s*(;.*)?$", line.rstrip("\n"))
        if m:
            out.append((int(m.group(1), 16), m.group(2), (m.group(3) or "").lstrip("; ")))
    return out


def write_syms(ver, syms, header):
    with open(os.path.join(SYMDIR, ver + ".sym"), "w") as f:
        f.write(header)
        f.write('# A comment starting with "data" makes a data symbol; one starting with "local" a label inside a function.\n')
        for a, n, c in sorted(syms):
            f.write("%08X %-32s%s\n" % (a, n, ("; " + c) if c else ""))


def classified_bytes(v, syms):
    """Raw (.incbin) bytes of the code area that lie inside a ROM data symbol's range (from the data symbol up to the
    next symbol of any kind)."""
    import bisect
    import glob
    rom_data = {a for a, _, c in syms if c.startswith("data") and ROM_BASE <= a < ROM_BASE + 0x100000}
    marks = sorted({a for a, _, _ in syms if ROM_BASE <= a < ROM_BASE + 0x100000})
    total = 0
    for f in glob.glob(os.path.join(REPO_ROOT, "asm", v, "code_*.s")):
        for line in open(f):
            m = re.match(r'\s*\.incbin "baserom_\w+\.gba", (0x[0-9A-Fa-f]+), (0x[0-9A-Fa-f]+)', line)
            if not m:
                continue
            start, n = ROM_BASE + int(m.group(1), 16), int(m.group(2), 16)
            k = bisect.bisect_right(marks, start) - 1
            pos = start
            while pos < start + n:
                nxt = marks[k + 1] if k + 1 < len(marks) else 1 << 32
                seg_end = min(nxt, start + n)
                if k >= 0 and marks[k] in rom_data:
                    total += seg_end - pos
                pos = seg_end
                k += 1
    return total


# things that exist in DKC3 but not in DKC2: a symbol with one of these words was ported by mistake
DKC3_ONLY = re.compile(r"Toboggan|Kiddy|Ellie|Parry|Squirt|Bear|Bleak|Barbos|Kaos|Cog(?![a-z])|Knautilus|Bazza|Bristles|Klasp"
                       r"|Sneek|KnikKnak|Koco|Nid(?![a-z])|BananaBird|BananaQueen|Krematoa|Hovercraft|TurboSki|Arich|Belcha"
                       r"|Skidda|Swoopy|TrackerBarrel|Rocket|Lemguin|Minkey|Bazuka|Kuchuka|Krumple|Kobble|Buzz(?!ard)|Knocka"
                       r"|Kopter|Koindozer|Krimp|BountyBass|ReKoil|Lurchin|Nibbla|Karbine|KuffNKlout|Ripsaw|Koin(?![a-z])")


def check():
    """Exit status 1 if a symbol carries a DKC3-only word, or a name or address is used twice."""
    bad = 0
    for v in VERSIONS:
        seen = {}
        for a, n, _ in read_syms(v):
            if DKC3_ONLY.search(n):
                print("%s: %08X %s: DKC3-only name" % (v, a, n))
                bad += 1
            for key in (a, n):
                if key in seen:
                    print("%s: duplicate %s" % (v, key if isinstance(key, str) else "%08X" % key))
                    bad += 1
                seen[key] = 1
    print("symbols: %s" % ("%d problems" % bad if bad else "ok"))
    return bool(bad)


def progress_rows():
    """Per version: byte-identical?, share of the code area decoded, share decoded or covered by a data symbol,
    named / provisional ("auto." symbols, see auto_names.py) / all functions."""
    import json
    rows = []
    for v in VERSIONS:
        syms = read_syms(v)
        st = json.load(open(os.path.join(REPO_ROOT, "asm", v, "stats.json")))
        funcs = {int(l.split()[0], 16) for l in open(os.path.join(REPO_ROOT, "asm", v, "functions.txt")) if l[0] != "#"}
        code = {a: c for a, _, c in syms if not c.startswith(("data", "local"))}
        auto = {a for a, c in code.items() if c.startswith("auto")}
        rows.append((v, st["match"], st["decoded_bytes"] / st["code_area"],
                     (st["decoded_bytes"] + classified_bytes(v, syms)) / st["code_area"],
                     len(set(code) - auto), len(auto), len(funcs | set(code))))
    return rows


def progress(write=False):
    out = ["| Version | Builds byte-identical | Code area as instructions | Code area identified | Functions named "
           "| Provisional labels | **Progress (named)** |", "|" + "---|" * 7]
    rows = progress_rows()
    for v, ok, dec, ident, named, auto, total in rows:
        out.append("| %s | %s | %.1f%% | %.1f%% | %d / %d | %d | **%.2f%%** |" % (
            LABELS[v], "yes" if ok else "NO", 100 * dec, 100 * ident, named, total, auto, 100 * named / total))
    p = rows[0][4] / rows[0][6]
    bar = "`%s%s` **%.1f%%** of functions named (USA)" % ("█" * round(40 * p), "░" * (40 - round(40 * p)), 100 * p)
    text = bar + "\n\n" + "\n".join(out)
    print(text)
    if write:
        path = os.path.join(REPO_ROOT, "README.md")
        s = open(path).read()
        s = re.sub(r"(<!-- progress:start -->\n).*?(<!-- progress:end -->)", lambda m: m[1] + text + "\n" + m[2], s, flags=re.S)
        open(path, "w").write(s)


if __name__ == "__main__":
    if sys.argv[1:2] == ["progress"]:
        progress("--write" in sys.argv)
    elif sys.argv[1:2] == ["check"]:
        sys.exit(check())
    else:
        print(__doc__)
