#!/usr/bin/env python3
"""Check the arrangements: run them in the game's own driver and compare what
sounds with the notes of the GBA songs.

    python3 dkc2/tools/sound_check.py ../baserom_us.gba [--song 2,3] [--wav] [--sfx] [--bars] [--md]

Runs PlaySong and UpdateSound of dkc2.gbc in a small SM83 interpreter
(tools/sounddriver.py), one frame at a time, and reports for each song

  pitch   of the notes the pitched channels start, how many have a GBA note of
          the same pitch class starting within 60 ms (echo notes that
          sound_convert.py added itself are not counted)
  octave  the same, in the same octave
  melody  of the notes of the GBA track that has most of pulse 1 (the highest
          of each chord), how many are heard on any channel
  chroma  mean over the bars of the cosine between the twelve pitch class
          weights (loudness times duration) of the GBA song and of the
          arrangement
  drums   onsets of the noise channel that have a GBA drum hit, and the other
          way round
  loop    whether the driver's state after the loop is the state at its start,
          and whether the loop is as long as the GBA song's
  stuck   channels that sound for longer than any GBA note, or go on after the
          end of a song that ends

--wav writes build/sound/song_NN.wav (nothing from build/ is committed),
--sfx renders the new sound effects, --bars prints the weakest bars.
Needs numpy.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GBC = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(GBC, "tools"))
import numpy as np  # noqa: E402
import sound_arrange as arr  # noqa: E402
import sound_convert as conv  # noqa: E402
import soundexport as se  # noqa: E402
from sounddriver import Machine  # noqa: E402

RATE = 32000
TOL = 0.060


def symbols(path):
    out = {}
    for ln in open(path):
        p = ln.split()
        if len(p) == 2 and ":" in p[0] and p[0][0] != ";":
            b, a = p[0].split(":")
            out[p[1]] = int(a, 16)
            out["BANK:" + p[1]] = int(b, 16)
    return out


def machine(rom):
    m = Machine(rom)
    m.sym.update(symbols(os.path.join(GBC, "dkc2.sym")))
    m.init()
    m.frame()
    return m


class Played:
    """What the driver did: per channel the notes (start frame, end frame,
    MIDI key or drum entry, volume)."""

    def __init__(self, rom, song, frames, wav=None):
        m = machine(rom)
        apu = se.APU(RATE)
        apu.write(0x26, 0x8F)
        apu.write(0x24, 0x77)
        apu.write(0x25, 0xFF)
        apu.write(0x1A, 0x80)
        m.play_song(song)
        self.notes = [[] for _ in range(4)]
        cur = [None] * 4
        self.states, blocks = [], []
        self.ended = None
        for f in range(frames):
            trig = [False] * 4
            for r, v in m.frame():
                apu.write(r, v)
                if r in (0x14, 0x19, 0x1E, 0x23) and v & 0x80:
                    trig[(0x14, 0x19, 0x1E, 0x23).index(r)] = True
            self.states.append(hash(bytes(m.state())))
            if self.ended is None and not m.music_playing():
                self.ended = f
            a = []
            first, last = int(f * 512 / conv.FPS), int((f + 1) * 512 / conv.FPS)
            for q in range(first, last):        # the 512 Hz sequencer
                apu.clock()
                if wav:
                    a.append(apu.render((q + 1) * RATE // 512 - q * RATE // 512))
            if wav:
                blocks += a
            for k in range(4):
                c = apu.ch[k]
                vol = c.vol if k != 2 else (0, 15, 8, 4)[apu.reg[0x1C] >> 5 & 3]
                on = c.on and apu.dac(k) and vol > 0
                if cur[k] and (trig[k] or not on):
                    self.notes[k].append((cur[k][0], f, cur[k][1], cur[k][2]))
                    cur[k] = None
                if on and trig[k]:
                    key = apu.reg[0x22] if k == 3 else se.note_of(k, apu.freq(k))
                    cur[k] = (f, key, vol)
        for k in range(4):
            if cur[k]:
                self.notes[k].append((cur[k][0], frames, cur[k][1], cur[k][2]))
        if wav:
            L = np.concatenate([x[0] for x in blocks])
            R = np.concatenate([x[1] for x in blocks])
            write_wav(wav, L, R)
            self.rms = float(np.std(se.highpass(L, RATE)))


def write_wav(path, L, R):
    import wave
    x = np.stack([se.highpass(L, RATE), se.highpass(R, RATE)], 1)
    x = x / max(1e-6, np.abs(x).max()) * 0.8
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def reference(rom, i):
    """GBA notes in seconds: (start, end, key, loudness, track), drum starts."""
    song = rom.song(i)
    pts, t = [], 0.0
    for k, (tick, bpm) in enumerate(song.tempo):
        if k:
            t += (tick - song.tempo[k - 1][0]) * 60 / song.tempo[k - 1][1] / 480
        pts.append((tick, t, bpm))

    def sec(x):
        a = [p for p in pts if p[0] <= x][-1]
        return a[1] + (x - a[0]) * 60 / a[2] / 480

    notes, drums = [], []
    for ti, tr in enumerate(song.tracks):
        for n in tr:
            role, shift, _ = conv.role_of(n.prog, n.key)
            if role == "drum":
                drums.append(sec(n.start))
            elif role != "fx":
                notes.append((sec(n.start), sec(n.end), n.key + shift, n.loud, ti))
    return song, notes, sorted(drums), sec(song.end), sec(song.loop[0]) if song.loop else None


def near(times, t, tol=TOL):
    k = np.searchsorted(times, t)
    return any(0 <= j < len(times) and abs(times[j] - t) <= tol for j in (k - 1, k))


def check(gbrom, rom, i, info, wav, bars):
    song, notes, drums, end, loop = reference(rom, i)
    ticks = info["end"]
    # the driver's clock: a tick whenever the 8-bit tempo counter overflows
    end_f = ticks * 256 / info["tempo"] if len(song.tempo) == 1 else end * conv.FPS
    extra = (ticks - (info["loop"] or 0)) * 256 / info["tempo"] if song.loop else 60
    frames = int(end_f + (min(extra, 600) if wav is None else extra) + 40)
    p = Played(gbrom, 0x23 + i, frames, wav)
    fps = end_f / end                     # frames to a second of the GBA song
    ref = {}
    for s, e, k, loud, _ in notes:
        ref.setdefault(k, []).append(s)
    pc = {}
    for k, v in ref.items():
        pc.setdefault(k % 12, []).extend(v)
    ref = {k: np.array(sorted(v)) for k, v in ref.items()}
    pc = {k: np.array(sorted(v)) for k, v in pc.items()}
    added = set(info["added_echo"])
    hit = octv = total = 0
    heard = {}
    for ch in range(3):
        for s, e, k, v in p.notes[ch]:
            if s / fps >= end:
                continue
            key = int(round(k))
            heard.setdefault(key % 12, []).append(s / fps)
            if ch == 1 and any(abs(s - x * 256 / info["tempo"]) < 3 for x in added_near(added, s, info)):
                continue
            total += 1
            hit += near(pc.get(key % 12, np.array([])), s / fps)
            octv += near(ref.get(key, np.array([])), s / fps)
    heard = {k: np.array(sorted(v)) for k, v in heard.items()}
    # the track that has most of pulse 1
    use = info["tracks"]["1"]
    lead = int(max(use, key=use.get)) if use else None
    ln = [n for n in notes if n[4] == lead]
    ln = [n for n in ln if not any(abs(m[0] - n[0]) < 0.04 and m[2] > n[2] for m in ln)]
    mel = sum(near(heard.get(n[2] % 12, np.array([])), n[0]) for n in ln) / max(1, len(ln))
    # chroma per bar
    bar = 4 * 60 / song.tempo[0][1]
    nb = max(1, int(np.ceil(end / bar)))
    A, B = np.zeros((nb, 12)), np.zeros((nb, 12))
    for s, e, k, loud, _ in notes:
        spread(A, s, min(e, s + 2.0, end), k % 12, loud, bar, nb)
    for ch in range(3):
        for s, e, k, v in p.notes[ch]:
            spread(B, s / fps, min(e / fps, s / fps + 2.0, end), int(round(k)) % 12, v / 15, bar, nb)
    cos = []
    for b in range(nb):
        na, nb_ = np.linalg.norm(A[b]), np.linalg.norm(B[b])
        if na > 0.02:
            cos.append(float(A[b] @ B[b] / (na * nb_)) if nb_ > 0 else 0.0)
    # drums
    dn = np.array([s / fps for s, *_ in p.notes[3] if s / fps < end])
    d1 = np.mean([near(np.array(drums), t) for t in dn]) if len(dn) and drums else None
    d2 = np.mean([near(dn, t) for t in drums]) if drums and len(dn) else None
    # loops
    if song.loop:
        a = int(round((info["loop"] or 0) * 256 / info["tempo"]))
        length = (ticks - (info["loop"] or 0)) * 256 / info["tempo"]
        gba_len = (end - loop) * conv.FPS
        # The driver's notes just after the loop point must be those of the loop's start
        ok = same_after(p.notes, a, length)
        lp = "%s %+.2f%%" % ("ok" if ok else "DIFFERS", 100 * (length / gba_len - 1))
    else:
        lp = "ends" if p.ended is not None and abs(p.ended - end_f) < 60 else "NO END (%s, %d)" % (p.ended, end_f)
    longest = max([(e - s) / fps for ch in range(3) for s, e, _, _ in p.notes[ch]] or [0])
    longref = max([e - s for s, e, *_ in notes] or [0])
    stuck = [] if longest <= longref + 0.5 else ["%.1fs > %.1fs" % (longest, longref)]
    r = {"song": i, "name": song.name, "pitch": hit / max(1, total), "octave": octv / max(1, total),
         "melody": mel, "chroma": float(np.mean(cos)) if cos else 0, "worst": min(cos) if cos else 0,
         "drum_hit": d1, "drum_heard": d2, "loop": lp, "stuck": stuck, "size": info["size"],
         "n": total}
    if bars:
        print("   bars:", " ".join("%.2f" % c for c in cos))
    return r


def added_near(added, s, info):
    x = int(round(s * info["tempo"] / 256))
    return [t for t in range(x - 2, x + 3) if t in added]


def spread(M, s, e, k, w, bar, nb):
    b = int(s / bar)
    while b < nb and s < e:
        x = min(e, (b + 1) * bar)
        M[b, k] += w * (x - s)
        s = x
        b += 1


def same_after(notes, a, length):
    """The first notes after the loop jump against those after the loop point:
    same pitches, times within a frame or two."""
    for ch in notes:
        n1 = [n for n in ch if a - 1 <= n[0] < a + 500]
        n2 = [n for n in ch if a - 1 + length <= n[0] < a + 500 + length]
        m = min(len(n1), len(n2))
        if m == 0 and max(len(n1), len(n2)) > 1:
            return False
        for x, y in zip(n1[:m], n2[:m]):
            if abs(x[2] - y[2]) > 0.6 or abs((y[0] - x[0]) - length) > 2.5:
                return False
    return True


def sfx(gb):
    """Play every new effect in the driver on its channel; its length, and
    whether the channel is silent afterwards. WAVs in build/sound/."""
    sym = {}
    for ln in open(os.path.join(GBC, "dkc2", "sound_songs.inc")):
        p = ln.split()
        if len(p) > 3 and p[0] == "DEF" and p[1].startswith("SFX_DKC2_"):
            sym[p[1][9:]] = int(p[3].replace("$", ""), 16)
    print("effect        no  ch   length  registers written  after it")
    for name, num in sym.items():
        if name == "END" or name.endswith("_CH"):
            continue
        ch = sym[name + "_CH"] - 1
        m = machine(gb)
        apu = se.APU(RATE)
        for r, v in ((0x26, 0x8F), (0x24, 0x77), (0x25, 0xFF)):
            apu.write(r, v)
        m.queue_sfx(ch, num | 1)
        blocks, last, writes = [], 0, 0
        for f in range(120):
            for r, v in m.frame():
                apu.write(r, v)
                writes += 1
            for q in range(int(f * 512 / conv.FPS), int((f + 1) * 512 / conv.FPS)):
                apu.clock()
                blocks.append(apu.render((q + 1) * RATE // 512 - q * RATE // 512))
            c = apu.ch[ch]
            if c.on and c.vol and apu.dac(ch):
                last = f
        busy = m.wram[4][ch * 256 + 0x39]
        write_wav(os.path.join(GBC, "build", "sound", "sfx_%s.wav" % name.lower()),
                  np.concatenate([b[0] for b in blocks]), np.concatenate([b[1] for b in blocks]))
        print("%-12s $%02x   %d   %.2f s  %4d               %s" % (
            name, num, ch + 1, (last + 1) / conv.FPS, writes, "silent" if last < 118 and not busy else "STILL ON"))


def main():
    args = sys.argv[1:]
    rom = conv.Rom(args[0])
    gb = open(os.path.join(GBC, "dkc2.gbc"), "rb").read()
    if "--sfx" in args:
        return sfx(gb)
    only = None
    if "--song" in args:
        only = [int(x) for x in args[args.index("--song") + 1].split(",")]
    infos = json.load(open(os.path.join(GBC, "build", "gen", "sound", "songs.json")))
    pc = lambda x: "  - " if x is None else "%3d%%" % round(100 * x)  # noqa: E731
    if "--md" in args:
        print("| Song | bytes | pitch | octave | melody | chroma | worst bar | drums | loop |")
        print("|---|---|---|---|---|---|---|---|---|")
    else:
        print("song                      bytes pitch oct  mel  chroma worst  drums      loop")
    tot = []
    for info in infos:
        i = info["number"]
        if only and i not in only:
            continue
        wav = os.path.join(GBC, "build", "sound", "song_%02d.wav" % i) if "--wav" in args else None
        r = check(gb, rom, i, info, wav, "--bars" in args)
        tot.append(r)
        row = (i, r["name"], r["size"], pc(r["pitch"]), pc(r["octave"]), pc(r["melody"]), r["chroma"], r["worst"],
               pc(r["drum_hit"]), pc(r["drum_heard"]), r["loop"], " ".join(r["stuck"]))
        if "--md" in args:
            print("| %d %s | %d | %s | %s | %s | %.2f | %.2f | %s / %s | %s %s |" % row)
        else:
            print("%2d %-21s %5d  %s %s %s  %.2f  %.2f  %s %s  %s %s" % row, flush=True)
    if len(tot) > 1:
        print("mean: pitch %s melody %s chroma %.3f" % (pc(np.mean([r["pitch"] for r in tot])),
              pc(np.mean([r["melody"] for r in tot])), np.mean([r["chroma"] for r in tot])))


if __name__ == "__main__":
    main()
