#!/usr/bin/env python3
"""Convert the wiki articles from MediaWiki to GitHub markup.

    tools/wiki_convert.py          rewrite wiki/github/ from wiki/mediawiki/
    tools/wiki_convert.py --check  only report pages that are out of date

Edit the pages in wiki/mediawiki/ and run this. It knows the markup the articles use: infobox templates, headings,
bold and italic, links, lists, wikitables and categories.
"""
import glob
import os
import re
import sys
from urllib.parse import quote

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "wiki", "mediawiki")
DST = os.path.join(ROOT, "wiki", "github")
LABELS = {"defeat": "Defeated by", "class": "Actor class", "bank": "Sprite bank", "animal": "Animal buddy",
          "bonus": "Bonus rooms", "internal": "Internal name", "record": "Level number", "location": "Location",
          "reader": "Read by"}


def slug(title):
    return title.replace(" ", "_") + ".md"


def inline(s):
    def link(m):
        target, _, text = m.group(1).partition("|")
        return "[%s](%s)" % (text or target, quote(slug(target.strip())))
    s = re.sub(r"\[\[([^\]]+)\]\]", link, s)
    code = []

    def keep(m):
        code.append(m.group(1))
        return "\0%d\0" % (len(code) - 1)
    s = re.sub(r"<code>(.*?)</code>", keep, s)
    s = s.replace("*", "\\*")
    s = re.sub(r"'''''(.+?)'''''", r"***\1***", s)
    s = re.sub(r"'''(.+?)'''(?!')", r"**\1**", s)
    s = re.sub(r"''(.+?)''(?!')", r"*\1*", s)
    return re.sub("\0(\\d+)\0", lambda m: "`%s`" % code[int(m.group(1))], s)


def row(cells):
    return "| " + " | ".join(inline(c.strip()) for c in cells) + " |"


def convert(title, text):
    cats = re.findall(r"\[\[Category:([^\]]+)\]\]", text)
    text = re.sub(r"\[\[Category:[^\]]+\]\]\n?", "", text)
    out, lines, i = ["# " + title, ""], text.strip().split("\n"), 0
    while i < len(lines):
        s = lines[i]
        i += 1
        if s.startswith("{{Infobox"):
            out += ["| | |", "|---|---|"]
            while lines[i] != "}}":
                k, _, v = lines[i].lstrip("| ").partition(" = ")
                if k.strip() != "name":
                    k = k.strip()
                    out.append("| **%s** | %s |" % (LABELS.get(k, k.capitalize()), inline(v)))
                i += 1
            i += 1
            out.append("")
        elif s.startswith("{|"):
            rows, cur = [], []
            while lines[i] != "|}":
                t = lines[i]
                i += 1
                if t.startswith("|-"):
                    rows.append(cur)
                    cur = []
                elif t[0] == "!":
                    cur += t[1:].split("!!")
                else:
                    cur += t[1:].split("||")
            i += 1
            rows = [r for r in rows + [cur] if r]
            out += [row(rows[0]), "|" + "---|" * len(rows[0])] + [row(r) for r in rows[1:]]
        elif re.match(r"==+ .* ==+$", s):
            n = len(s) - len(s.lstrip("="))
            out += ["#" * n + " " + inline(s.strip("= ")), ""]
        elif s.startswith("# "):
            out.append("1. " + inline(s[2:]))
        elif s.startswith("* "):
            out.append("* " + inline(s[2:]))
        else:
            out.append(inline(s))
    out += ["", "---", "[Index](../README.md) · Categories: " + ", ".join(cats)]
    return re.sub(r"\n{3,}", "\n\n", "\n".join(out)) + "\n"


def main():
    os.makedirs(DST, exist_ok=True)
    want = {}
    for p in glob.glob(os.path.join(SRC, "*.md")):
        n = os.path.basename(p)
        with open(p, encoding="utf-8") as f:
            want[n] = convert(n[:-3].replace("_", " "), f.read())
    stale = 0
    for n in set(want) | {os.path.basename(p) for p in glob.glob(os.path.join(DST, "*.md"))}:
        p = os.path.join(DST, n)
        old = None
        if os.path.exists(p):
            with open(p, encoding="utf-8") as f:
                old = f.read()
        if old == want.get(n):
            continue
        stale += 1
        if "--check" in sys.argv:
            print("out of date: wiki/github/" + n)
        elif n in want:
            with open(p, "w", encoding="utf-8") as f:
                f.write(want[n])
        else:
            os.remove(p)
    print("%d articles, %d %s" % (len(want), stale, "out of date" if "--check" in sys.argv else "updated"))
    return 1 if stale and "--check" in sys.argv else 0


if __name__ == "__main__":
    sys.exit(main())
