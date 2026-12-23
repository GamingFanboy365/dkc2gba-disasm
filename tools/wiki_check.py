#!/usr/bin/env python3
"""Check the wiki: links to missing pages in both markups, unknown templates, pages missing from the index and
GitHub pages that are out of date. Usage: tools/wiki_check.py"""
import glob
import os
import re
import subprocess
import sys
from urllib.parse import unquote

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W = os.path.join(ROOT, "wiki")


def read(p):
    with open(p, encoding="utf-8") as f:
        return f.read()


def main():
    bad = []
    mw = {os.path.basename(p)[:-3]: read(p) for p in glob.glob(os.path.join(W, "mediawiki", "*.md"))}
    tpl = {os.path.basename(p)[:-5].replace("_", " ") for p in glob.glob(os.path.join(W, "templates", "*.wiki"))}
    for t, s in mw.items():
        for m in re.finditer(r"\[\[([^\]|#]+)", s):
            if not m[1].startswith("Category:") and m[1].strip().replace(" ", "_") not in mw:
                bad.append("%s: no page '%s'" % (t, m[1]))
        for m in re.finditer(r"\{\{([^|}\n]+)", s):
            if m[1].strip() not in tpl:
                bad.append("%s: no template '%s'" % (t, m[1]))
    for p in glob.glob(os.path.join(W, "github", "*.md")) + [os.path.join(W, "README.md")]:
        s = read(p)
        for m in re.finditer(r"\]\(([^)#]+\.md)\)", s):
            if not os.path.exists(os.path.join(os.path.dirname(p), unquote(m[1]))):
                bad.append("%s: broken link %s" % (os.path.basename(p), m[1]))
        if re.search(r"\[\[|\{\||'''", s) and not p.endswith("README.md"):
            bad.append("%s: MediaWiki markup left over" % os.path.basename(p))
    index = unquote(read(os.path.join(W, "README.md")))
    bad += ["index: %s is missing" % t for t in mw if "github/%s.md" % t not in index]
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "wiki_convert.py"), "--check"],
                       capture_output=True, text=True)
    if r.returncode:
        bad.append(r.stdout.strip())
    print("\n".join(bad))
    print("wiki: %d articles, %d templates, %d problems" % (len(mw), len(tpl), len(bad)))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
