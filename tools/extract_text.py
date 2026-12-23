#!/usr/bin/env python3
"""All game text as JSON and plain text, one file per text bank (EU has one bank per language plus the staff roll)."""
import json
import os

from common import load
from decompress import Archive
from text import bank_strings

KIND = "text"


def extract(ver, outdir, log):
    d = load(ver)
    ar = Archive(d)
    total = 0
    for b, off in enumerate(ar.types[8]):
        s = dict(sorted(bank_strings(d, off).items()))
        total += len(s)
        json.dump({i: t for i, (_, t) in s.items()}, open(os.path.join(outdir, "bank_%d.json" % b), "w"),
                  indent=1, ensure_ascii=False)
        with open(os.path.join(outdir, "bank_%d.txt" % b), "w") as f:
            for i, (_, t) in s.items():
                f.write("[%d]\n%s\n\n" % (i, t.replace("\x0c", "\n---\n")))
    json.dump({"banks": len(ar.types[8]), "strings": total}, open(os.path.join(outdir, "index.json"), "w"))
    return {"banks": len(ar.types[8]), "strings": total}
