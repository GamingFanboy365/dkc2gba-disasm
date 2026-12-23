#!/usr/bin/env python3
"""Write the whole script side by side, English / French / German / Italian / Spanish / Japanese, from your own ROMs.

The five European languages share one numbering (0-866). The Japanese bank has two extra strings, 18 (Snapjaw on a line
of his own) and 144 (a second "best time" label), so its numbers run ahead; jp_id() converts. The guides in learn/ use
the European numbers and write J18 / J144 for the two extras.

Usage: parallel_text.py                     write extracted/script/<language>.txt and extracted/script/side_by_side.md
       parallel_text.py 87 95-100 J18       print these strings in all six languages
       parallel_text.py --find WORD         print every string that has WORD in any language
       parallel_text.py --check             check the quotes in learn/ against the ROMs
"""
import glob
import os
import re
import sys

from common import load
from decompress import Archive
from text import bank_strings

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LANGS = (("english", "eu", 0), ("french", "eu", 1), ("german", "eu", 2), ("italian", "eu", 3), ("spanish", "eu", 4),
         ("japanese", "jp", 0))
COUNT = 867   # strings per European language
JP_EXTRA = (18, 144)


def jp_id(i):
    """European string number -> Japanese string number."""
    return i if i < 18 else i + 1 if i < 143 else i + 2


def load_all():
    out, cache = {}, {}
    for name, ver, bank in LANGS:
        if ver not in cache:
            d = load(ver)
            cache[ver] = (d, Archive(d).types[8])
        d, banks = cache[ver]
        out[name] = {i: s for i, (h, s) in bank_strings(d, banks[bank]).items()}
    return out


def key_text(texts, lang, key):
    if key.startswith("J"):
        return texts[lang].get(int(key[1:]), "") if lang == "japanese" else ""
    i = int(key)
    return texts[lang].get(jp_id(i) if lang == "japanese" else i, "")


def flat(s, lang):
    """One line: pages become ' | ', words split over two lines are joined again."""
    s = re.sub(r"[\x00-\x09\x0b\x0e-\x1f]", "", s)
    if lang == "japanese":
        return s.replace("\x0c", " | ").replace("\n", " / ")
    s = re.sub(r"(?<=[a-zäöüß])-\n(?=[a-zäöüß])", "", s)
    return re.sub(r" +", " ", s.replace("\x0c", " | ").replace("\n", " ")).strip()


def squash(s):
    """For comparing quotes: no spaces, line marks or line-end hyphens."""
    return re.sub(r"[\s|/\-]", "", s.replace("\u2019", "'"))


def keys(args):
    for a in args:
        if a.startswith("J"):
            yield a
        else:
            x, _, y = a.partition("-")
            for i in range(int(x), int(y or x) + 1):
                yield str(i)


def show(texts, key):
    print("## %s" % key)
    for lang, _, _ in LANGS:
        s = key_text(texts, lang, key)
        if s:
            print("  %-9s %s" % (lang, flat(s, lang)))


def check(texts):
    """Table rows in learn/<language>/ that start with a string number must quote that string; bold words in the
    dictionaries must occur in the script."""
    bad = rows = 0
    for lang, _, _ in LANGS[1:]:
        whole = squash("\n".join(texts[lang].values())).lower()
        for p in sorted(glob.glob(os.path.join(ROOT, "learn", lang, "*.md"))):
            for n, line in enumerate(open(p, encoding="utf-8"), 1):
                m = re.match(r"\| (J?\d+) \| ([^|]+) \|", line)
                w = re.match(r"\| \*\*([^*|]+)\*\*", line)
                if m:
                    text = squash(key_text(texts, lang, m[1]))
                    miss = [q for q in m[2].split("…") if squash(q) not in text]
                elif w:
                    miss = [q for q in w[1].split("…") if squash(q).lower() not in whole]
                else:
                    continue
                rows += 1
                if miss:
                    bad += 1
                    print("%s:%d: not in the script: %s" % (os.path.relpath(p, ROOT), n, miss))
    print("learn/: %d quotes checked, %d wrong" % (rows, bad))
    return bad != 0


def main():
    args = sys.argv[1:]
    if args and args[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    texts = load_all()
    if args == ["--check"]:
        return check(texts)
    if args and args[0] == "--find":
        word = " ".join(args[1:]).lower()
        for k in [str(i) for i in range(COUNT)] + ["J%d" % j for j in JP_EXTRA]:
            if any(word in flat(key_text(texts, l, k), l).lower() for l, _, _ in LANGS):
                show(texts, k)
        return 0
    if args:
        for k in keys(args):
            show(texts, k)
        return 0
    out = os.path.join(ROOT, "extracted", "script")
    os.makedirs(out, exist_ok=True)
    allkeys = [str(i) for i in range(COUNT)] + ["J%d" % j for j in JP_EXTRA]
    for lang, _, _ in LANGS:
        with open(os.path.join(out, lang + ".txt"), "w", encoding="utf-8") as f:
            for k in allkeys:
                s = key_text(texts, lang, k)
                if s:
                    f.write("[%s]\n%s\n\n" % (k, s.replace("\x0c", "\n---\n")))
    with open(os.path.join(out, "side_by_side.md"), "w", encoding="utf-8") as f:
        f.write("| | %s |\n|%s\n" % (" | ".join(l.capitalize() for l, _, _ in LANGS), "---|" * 7))
        for k in allkeys:
            cells = [flat(key_text(texts, l, k), l).replace(" | ", "<br>").replace("|", "\\|") for l, _, _ in LANGS]
            f.write("| %s | %s |\n" % (k, " | ".join(cells)))
    print("wrote %s" % os.path.relpath(out, ROOT))
    return 0


if __name__ == "__main__":
    import signal
    signal.signal(signal.SIGPIPE, signal.SIG_DFL)
    sys.exit(main())
