# Learn a language with the Kongs

Donkey Kong Country 2 on the Game Boy Advance speaks six languages, and most of the translations are rewrites with their
own jokes. That makes the script good reading practice: short speech bubbles, plenty of repetition, and characters who
each talk in their own way.

| Language | Start here | Script | Dictionary | Names, puns, oddities |
|---|---|---|---|---|
| French | [Basics](french/README.md) | [Scene by scene](french/script.md) | [Words](french/dictionary.md) | [Oddities](french/oddities.md) |
| German | [Basics](german/README.md) | [Scene by scene](german/script.md) | [Words](german/dictionary.md) | [Oddities](german/oddities.md) |
| Italian | [Basics](italian/README.md) | [Scene by scene](italian/script.md) | [Words](italian/dictionary.md) | [Oddities](italian/oddities.md) |
| Spanish | [Basics](spanish/README.md) | [Scene by scene](spanish/script.md) | [Words](spanish/dictionary.md) | [Oddities](spanish/oddities.md) |
| Japanese | [Basics](japanese/README.md) | [Scene by scene](japanese/script.md) | [Words](japanese/dictionary.md) | [Oddities](japanese/oddities.md) |

[Every name in six languages](names.md) puts worlds, levels and enemies side by side.

The guides quote words and phrases, not the whole script. For the full text, use your own ROMs:

```bash
python3 tools/parallel_text.py
```

That writes `extracted/script/side_by_side.md` with every string in every language (it is ignored by git). To look up single strings by
number, or to search for a word:

```bash
python3 tools/parallel_text.py 87 95-100 J18
```

```bash
python3 tools/parallel_text.py --find Kohle
```

It needs the Europe and Japan ROMs. `--check` tests every quote in these guides against the ROMs.

## The same joke in every language

**The bully on the bridge** shows best how free the translations are:

- English: a pirate with a rhyme.
- French, Spanish: a pirate with a big vocabulary.
- German: a new insult every time you meet him.
- Italian: a foreigner who writes every *c* as *k* and can't conjugate.
- Japanese: a street thug who turns into a poet once he is paid.

**Money** is a good first slang word: *Kohle* (coal) in German, *la pasta* in Spanish, *grana* in Italian.

## How far to trust this

The quotes are checked by machine. The explanations are not: they were written with dictionaries and general knowledge
of the languages, not by native speakers. Where we only suspect that something is a reference, the text says so.
Corrections are welcome.
