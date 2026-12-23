#!/usr/bin/env python3
"""One-paragraph summaries of functions, for naming them: size, callers, calls with constant arguments, globals, fields.

  brief.py <ver> <addr|name|lo-hi> ...      lo-hi selects every function in an address range
  brief.py <ver> --unnamed lo-hi            only functions without a real name
  --short                                  one cut-down line per function
"""
import collections
import glob
import re
import sys

from common import REPO_ROOT
from symbols import read_syms


def parse(ver):
    funcs, cur = collections.OrderedDict(), None
    for path in sorted(glob.glob("%s/asm/%s/code_*.s" % (REPO_ROOT, ver))):
        for line in open(path):
            m = re.match(r"\t(?:thumb|arm)_func_start (\S+)", line)
            if m:
                cur = funcs[m[1]] = []
            elif cur is not None and line.strip():
                cur.append(re.sub(r" @ [^=].*$", "", line.rstrip("\n")))      # field names are not needed here
    return funcs


def summary(lines):
    regs, out, last = {}, [], None
    n = 0
    for l in lines:
        if not l.startswith("\t"):
            continue
        t = l.strip()
        if t.startswith("."):
            m = re.match(r"\.word (\w+)$", t)
            continue
        n += 1
        m = re.match(r"movs (r\d+), #(\w+)$", t)
        if m:
            regs[m[1]] = str(int(m[2], 0))
            continue
        m = re.match(r"ldr (r\d+|sb|sl|r8), \S+ @ =(\S+)$", t)
        if m:
            regs[m[1]] = m[2]
            if not re.match("0x0*[0-9A-F]{1,8}$", m[2]) or m[2][:4] in ("0x02", "0x03", "0x08"):
                out.append("@" + m[2].replace("0x0", "")) if out[-1:] != ["@" + m[2].replace("0x0", "")] else None
            continue
        m = re.match(r"(adds|subs) (r\d+), #(\w+)$", t)
        if m and regs.get(m[2], "").lstrip("-").isdigit():
            regs[m[2]] = str(int(regs[m[2]]) + (1 if m[1] == "adds" else -1) * int(m[3], 0))
            continue
        if m and m[2] in regs:
            regs[m[2]] += "+" + m[3]
            out.append(regs[m[2]].replace("0x0", "@", 1) if 0 else "+" + m[3])
            continue
        m = re.match(r"lsls (r\d+), (r\d+), #(\w+)$", t)
        if m and regs.get(m[2], "").isdigit():
            regs[m[1]] = str(int(regs[m[2]]) << int(m[3], 0) & 0xFFFFFFFF)
            continue
        m = re.match(r"rsbs (r\d+), (r\d+), #0$", t)
        if m and regs.get(m[2], "").isdigit():
            regs[m[1]] = "-" + regs[m[2]]
            continue
        m = re.match(r"bl (\S+)$", t)
        if m:
            args = [regs.get("r%d" % k, "_") for k in range(4)]
            while args and args[-1] == "_":
                args.pop()
            out.append("%s(%s)" % (m[1], ",".join(a.replace("0x0", "") for a in args)))
            for k in range(4):
                regs.pop("r%d" % k, None)
            continue
        m = re.match(r"(str\w*) (r\d+), \[(\w+), #(\w+)\]$", t)
        if m and m[3] != "sp":
            out.append("[%s]=%s" % (m[4], regs.get(m[2], "").replace("0x0", "")))
            continue
        m = re.match(r"(str\w*) (r\d+), \[(\w+)\]$", t)
        if m and m[3] in regs:
            out.append("*%s=%s" % (regs[m[3]].replace("0x0", ""), regs.get(m[2], "?")))
            continue
        m = re.match(r"cmp (r\d+), #(\w+)$", t)
        if m:
            out.append("?%d" % int(m[2], 0))
            continue
        m = re.match(r"(?!str|b|tst|cmp)\w+ (r\d+)", t)
        if m:
            regs.pop(m[1], None)
            k = re.match(r"ldr\w* r\d+, \[(?!sp)\w+, #(\w+)\]$", t)
            if k:
                out.append("." + k[1].replace("0x", ""))
    s, prev, c = [], None, 0
    for x in out + [None]:
        if x == prev:
            c += 1
            continue
        if prev:
            s.append(prev + ("x%d" % c if c > 1 else ""))
        prev, c = x, 1
    return n, " ".join(s)


def shorten(s):
    """Drop plain field reads and unnamed globals, keep calls, named globals, stores of constants and compares."""
    out = []
    for x in s.split():
        x = re.sub(r"\(_,_,[^)]*\)|\(_\)", "()", x)
        if x[0] in ".+" or re.match(r"@[0-9A-F]+(x\d+)?$", x) and not re.match(r"@8[45]", x) or re.match(r"\[.*\]=(x\d+)?$", x) or x in out[-3:] or x.startswith("?0"):
            continue
        out.append(x)
    return " ".join(out)


def main():
    ver, args = sys.argv[1], sys.argv[2:]
    only = "--unnamed" in args
    short = "--short" in args
    limit = 330 if short else 100000
    args = [a for a in args if a not in ("--unnamed", "--short")]
    funcs = parse(ver)
    addr = {}
    for l in open("%s/asm/%s/functions.txt" % (REPO_ROOT, ver)):
        if l[0] != "#":
            a, _, nm = l.split()[:3]
            addr[nm] = int(a, 16)
    named = {a for a, _, c in read_syms(ver) if not c.startswith("auto")}
    callers = collections.defaultdict(list)
    for nm, lines in funcs.items():
        for l in lines:
            m = re.match(r"\t(?:bl|b) (\S+)$", l) or re.search(r"@ =(\S+)$", l)
            if m:
                k = m[1]
                if re.match("0x08", k):
                    k = "sub_%08X" % (int(k, 16) & ~1)
                if nm not in callers[k] and k != nm:
                    callers[k].append(nm)
    want = []
    for a in args:
        m = re.match(r"([0-9a-fA-F]+)-([0-9a-fA-F]+)$", a)
        if m:
            lo, hi = int(m[1], 16) | 0x8000000, int(m[2], 16) | 0x8000000
            want += [n for n in funcs if lo <= addr.get(n, 0) < hi]
        elif a in funcs:
            want.append(a)
        else:
            want += [n for n in funcs if addr.get(n) == int(a, 16) | 0x8000000]
    for nm in want:
        if only and addr[nm] in named:
            continue
        n, s = summary(funcs[nm])
        if short:
            print("%x %s n%d <- %s : %s" % (addr[nm] & 0xFFFFFF, re.sub(r"_?sub_0[0-9A-F]+$|_0[0-9A-F]{7}$", "", nm), n, " ".join(
                re.sub("^(.*_)?sub_0", "", c) for c in callers[nm][:2]) + ("+%d" % (len(callers[nm]) - 2) if len(callers[nm]) > 2 else ""),
                shorten(s)[:limit]))
            continue
        print("%s n=%d <- %s\n   %s" % (nm if "%08X" % addr[nm] in nm else "%08X %s" % (addr[nm], nm), n,
                                        ", ".join(callers[nm][:5]) + (" +%d" % (len(callers[nm]) - 5) if len(callers[nm]) > 5 else ""), s))


if __name__ == "__main__":
    main()
