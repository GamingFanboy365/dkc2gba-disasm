#!/usr/bin/env python3
"""Provisional labels for functions that belong to one module but have not been described yet.

  auto_names.py <ver>        rewrite the "auto." symbols of symbols/<ver>.sym

A function is owned by module M when everything that calls it or takes its address belongs to M. Owned functions are
labelled M_State_<addr> (address taken, so a state or callback) or M_sub_<addr>. The address suffix and the "auto."
comment mark them as provisional: tools/symbols.py progress counts them separately and never as named. Replace one
by editing the .sym line (new name, real comment).
"""
import collections
import re
import sys

from common import REPO_ROOT
from symbols import read_syms, write_syms
from xmatch import load

# prefixes that are engine services rather than modules: they never own a callee
SHARED = {"Actor", "ActorList", "Actors", "Sprite", "Motion", "Terrain", "Sensor", "Mover", "main", "GameMain"}


def main(ver):
    syms = [(a, n, c) for a, n, c in read_syms(ver) if not c.startswith("auto")]
    code = {a: n for a, n, c in syms if not c.startswith(("data", "local"))}
    funcs = {f["addr"]: f for f in load(REPO_ROOT, ver) if f["addr"]}
    bylabel = {f["name"]: a for a, f in funcs.items()}
    bylabel.update({n: a for a, n in code.items()})
    calls, taken = collections.defaultdict(set), collections.defaultdict(set)
    for a, f in funcs.items():
        for c in f["calls"]:
            if c in bylabel:
                calls[bylabel[c]].add(a)
        for lit in f["lits"]:
            if lit.startswith("0x") and int(lit, 16) & 1 and int(lit, 16) - 1 in funcs:
                taken[int(lit, 16) - 1].add(a)
    owner = {a: re.split(r"_", n)[0] for a, n in code.items()}
    owner = {a: re.sub(r"(?<=[a-z])\d+$", "", m) for a, m in owner.items()}
    changed = True
    while changed:
        changed = False
        for a in funcs:
            if a in owner:
                continue
            refs = (calls[a] | taken[a]) - {a}
            own = {owner.get(r) for r in refs}
            if len(own) == 1 and None not in own and not own & SHARED:
                owner[a] = own.pop()
                changed = True
    auto = [(a, "%s_%s_%08X" % (owner[a], "State" if taken[a] else "sub", a), "auto.")
            for a in funcs if a in owner and a not in code]
    write_syms(ver, syms + auto, "# %s symbols. Format: <address> <name> [; comment]\n" % ver)
    print("%s: %d named, %d provisional, %d functions" % (ver, len(set(code) & set(funcs)), len(auto), len(funcs)))


if __name__ == "__main__":
    main(sys.argv[1])
