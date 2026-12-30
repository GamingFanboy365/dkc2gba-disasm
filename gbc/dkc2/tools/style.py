"""Measures how the first game draws and moves its figures, and the DKC2 version the same way: docs/style.md has the results.

    python3 dkc2/tools/style.py baserom.gbc [build/gen/sprites/frames.json] [--md]

Per figure, over all pictures of its scripts:
  hex     its colours, darkest first, and how much of the figure each covers
  rim     share of the pixels on the edge (nothing beside them on one of four sides) that have the darkest colour of their palette
  steps   brightness (0-100) of the colours
  specks  share of the pixels with no pixel of the same colour on any of four sides
  run     how many pixels of one colour follow each other in a line
  size    the largest picture; sprites: 8 x 16 pieces of a picture
  pace    pictures of the script that walks, frames each stays
"""
import argparse, json, os, statistics, sys
from collections import Counter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "..", "tools")]

# name, scripts; the first of them is the one that walks, flies or swims
FIRST = [("Diddy", ("Diddy_Walk", "Diddy_Run", "Diddy_Idle")), ("Donkey Kong", ("DK_Walk", "DK_Run", "DK_Idle")),
         ("Gnawty", ("Gnawty_1",)), ("Kritter", ("Kritter_JumpStart_1",)), ("Klump", ("Klump_1", "Klump_Touch_1")),
         ("Krusha", ("Krusha2_1", "Krusha_Touch_1")), ("Army", ("Army_1", "Army_Roll")), ("Zinger", ("Zinger_1", "Zinger_Touch_1")),
         ("Klaptrap", ("Klaptrap_Touch_1",)), ("Manky Kong", ("MankyKong_1", "MankyKong_Throw")), ("Mini-Necky", ("MiniNecky_1",)),
         ("Chomps", ("Chomps_1", "Chomps_Swim")), ("Bitesize", ("Bitesize_1", "Bitesize_Swim")), ("Squidge", ("Squidge_1",)),
         ("Croctopus", ("Croctopus_SetSpinAnim_1",))]
WALKS = ("Walk", "Run", "Fly", "Swim", "Climb", "Hop", "Launch", "Wait", "Float", "Clap", "Snap")


def hexed(c):
    return "%02X%02X%02X" % tuple(c)


def bright(c):
    """0 to 100, as the eye sees it."""
    lin = [((v / 255 + 0.055) / 1.055) ** 2.4 if v > 10 else v / 3295 for v in c]
    y = 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]
    return 116 * y ** (1 / 3) - 16 if y > 0.0089 else 903 * y


def measure(pictures):
    """pictures: [({(x, y): (r, g, b)}, number of sprites)]"""
    colours, rim, specks, runs, size, pieces, edges = Counter(), 0, 0, [], (0, 0), [], 0
    everything = {c for px, _ in pictures for c in px.values()}
    dark = {c for c in everything if bright(c) < 22}
    for px, n in pictures:
        if not px:
            continue
        colours.update(px.values())
        xs, ys = [x for x, _ in px], [y for _, y in px]
        w, h = max(xs) - min(xs) + 1, max(ys) - min(ys) + 1
        if w * h > size[0] * size[1]:
            size = w, h
        pieces.append(n)
        for (x, y), c in px.items():
            beside = [px.get(q) for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))]
            if None in beside:
                edges += 1
                rim += c in dark
            specks += c not in beside
            if beside[1] != c:
                k = 1
                while px.get((x + k, y)) == c:
                    k += 1
                runs.append(k)
    total = sum(colours.values())
    return dict(colours=[(hexed(c), round(bright(c)), round(100 * n / total)) for c, n in sorted(colours.items(), key=lambda i: bright(i[0]))],
                rim=round(100 * rim / edges), dark=round(100 * sum(n for c, n in colours.items() if c in dark) / total),
                specks=round(100 * specks / total), run=round(statistics.mean(runs), 1), size=size,
                sprites=round(statistics.mean(pieces), 1), frames=len(pictures))


def first(rom):
    import compose
    frames = compose.MainFrames(rom)
    scripts = {name[5:]: a for a, name in compose.anim_labels()}
    for name, wanted in FIRST:
        steps = [compose.anim_steps(rom, scripts[w]) for w in wanted]
        headers = dict.fromkeys(f for s in steps for f, _, _ in s if f in frames.headers)
        pics = []
        for f in headers:
            p = frames.picture(f)
            pics.append(({q: tuple(c) for q, c in p.px.items()}, frames.headers[f][2] // 2))
        loop = [(f, s) for f, s, _ in steps[0] if f in frames.headers]
        yield name, measure([p for p in pics if p[0]]), (len(loop), statistics.mode([s or 8 for _, s in loop]))


def second(path):
    import sprites_convert, sprites_lib, sprites_preview as preview
    sprites_convert.gba = sprites_lib.Gba()
    made = json.load(open(path))
    preview.table.COLOURS.update(made.get("colours", {}))
    groups = {}
    for f in made["frames"]:
        groups.setdefault(f["group"], []).append(f)
    for name, fs in groups.items():
        scripts = {s: steps for g, s, steps in made["scripts"] if g == name}
        walk = next((scripts[w] for w in WALKS if w in scripts), next(iter(scripts.values()), []))
        speeds, speed, shown = [], 8, 0
        for op, value in walk:
            if op == "s":
                speed = int(value)
            elif op == "frame":
                speeds.append(speed)
        yield name, measure([(preview.gbc_pixels(f), f["sprites"]) for f in fs[:40]]), (len(speeds), statistics.mode(speeds or [0]))


def line(name, m, pace, md):
    colours = " ".join("%s:%d%%" % (h, n) for h, _, n in m["colours"])
    steps = "/".join(str(b) for _, b, _ in m["colours"])
    row = (name, "%d x %d" % m["size"], "%.1f" % m["sprites"], str(m["frames"]), "%d x %d" % pace, "%d%%" % m["rim"], "%d%%" % m["dark"],
           "%d%%" % m["specks"], "%.1f" % m["run"], steps, colours)
    return "| " + " | ".join(row) + " |" if md else "%-13s %8s %5s %3s %7s rim %4s dark %4s specks %4s run %4s  %s  %s" % row


if __name__ == "__main__":
    a = argparse.ArgumentParser()
    a.add_argument("rom")
    a.add_argument("frames", nargs="?")
    a.add_argument("--md", action="store_true")
    a = a.parse_args()
    for one in first(open(a.rom, "rb").read()):
        print(line(*one, a.md))
    if a.frames:
        print()
        for one in second(a.frames):
            print(line(*one, a.md))
