#!/usr/bin/env python3
"""Arrange DKC2's songs (GBA ROM) for the first game's sound driver.

    python3 dkc2/tools/sound_convert.py ../baserom_us.gba build/gen/sound [-v] [--song N]

Reads the song streams with tools/extract_audio.py of the disassembly and
writes songs.asm: the streams, SongChannels-like tables and the bank number and
tempo of each song. songs.json beside it says how each song was arranged (used
by sound_check.py). Which instrument is what, and what single songs do
differently, is in sound_arrange.py.

How a song gets onto four channels:
 1. Each GBA track is cut into phrases (gaps of a beat or more) and, where it
    plays chords, into voices.
 2. Phrases go to the channels one by one, the most important first (loudness
    times the weight of the instrument's role). A phrase takes the first channel
    it may use that is still mostly free then; where it is not free, single
    notes are left out. Basses prefer the wave channel, everything else pulse 1,
    then pulse 2, then the wave channel.
 3. A track that repeats another a little later is that one's echo and comes
    last. Where pulse 2 would stay silent under a melody, it gets a quiet echo.
 4. Drum tracks go to the noise channel, the most important hit at each moment.
 5. Times are rounded to driver ticks; the loop starts and ends at the ticks the
    GBA song loops at, the same for all channels.
 6. Repeated stretches become subroutines (mus_call).
"""
import json
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GBC = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(os.path.dirname(GBC), "tools"))
import extract_audio as gba  # noqa: E402
import sound_arrange as arr  # noqa: E402

PPQ = 480
FPS = 4194304 / 70224
GRIDS = (12, 16, 18, 20, 24, 28, 32, 36, 40, 48)
BANKS = (0xF9, 0xFB, 0xFC, 0xFD)
BANK_ROOM = 0x3FF0
TABLE_ROOM = 0x400            # bank $f9 also holds the song table (sound_data.asm)
FIRST_SONG = 0x23             # number of GBA song 0 (the first game has $00-$22)
MAX_CALL_DEPTH = 5            # the driver keeps five return addresses a channel
NOTE_NAMES = ["C_", "Cs", "D_", "Ds", "E_", "F_", "Fs", "G_", "Gs", "A_", "As", "B_"]
PULSE_LOW, WAVE_LOW = 36, 24  # MIDI key of NotePeriods entry 1 on pulse and wave channels
ENTRIES = 60                  # the last entry with a pitch, B_6


def u32(d, a):
    return struct.unpack_from("<I", d, a - 0x08000000)[0]


# ------------------------------------------------------------------ reading
class Note:
    __slots__ = ("start", "end", "key", "loud", "prog", "track")

    def __init__(self, start, end, key, loud, prog, track):
        self.start, self.end, self.key, self.loud, self.prog, self.track = start, end, key, loud, prog, track


class Rom:
    def __init__(self, path):
        self.d = open(path, "rb").read()
        self.songs, self.count, _, _ = gba.find_driver_tables(self.d, "us", lambda *a: None)
        hdr = u32(self.d, self.songs)
        self.pmap, self.pool = u32(self.d, hdr + 12), u32(self.d, hdr + 16)
        self.records, self.gains = {}, {}

    def program(self, p):
        if p not in self.records:
            i = self.d[self.pmap - 0x08000000 + p]
            self.records[p] = gba.read_record(self.d, u32(self.d, self.pool + 4 * i))
        return self.records[p]

    def sample_record(self, p, key):
        r = self.program(p)
        if r["type"] in (gba.T_DRUMKIT, gba.T_KEYSPLIT):
            i = self.d[r["keymap"] - 0x08000000 + (key & 127)]
            if i == 0xFF:
                return None
            r = gba.read_record(self.d, u32(self.d, r["sublist"] + 4 * i))
        return r

    def gain(self, p, key):
        """Loudness of a program's sample: the RMS of its loudest third."""
        r = self.sample_record(p, key)
        if r is None:
            return 0.0
        k = (r["start"], r["end"])
        if k not in self.gains:
            raw = self.d[r["start"] - 0x08000000:r["end"] - 0x08000000]
            e = sorted(((b - 256 if b > 127 else b) ** 2 for b in raw), reverse=True)
            e = e[:max(1, len(e) // 3)]
            self.gains[k] = (sum(e) / len(e)) ** 0.5 / 128
        return self.gains[k]

    def song(self, i):
        s = gba.decode_song(self.d, u32(self.d, self.songs + 4 * i))
        tracks = [self.track_notes(e, t, s["length"]) for t, e in enumerate(s["events"])]
        tempo = sorted({e[0]: 60e6 / e[3] for evs in s["events"] for e in evs if e[1] == "tempo"}.items())
        if not tempo or tempo[0][0] > 0:
            tempo.insert(0, (0, 120.0))
        merged = [tempo[0]]
        for t in tempo[1:]:
            if t[1] != merged[-1][1]:
                merged.append(t)
        end = s["loop"][1] if s["loop"] else s["length"]
        if s["loop_kind"] == "per-track":
            raise RuntimeError("song %d: tracks with loops of their own" % i)
        return Song(i, tracks, merged, s["loop"], end)

    def track_notes(self, events, track, length):
        """The notes of one track. A pitch bend counts as the semitone it
        is nearest to for the longest part of the note."""
        out, held, state = [], {}, {}
        for tick, kind, ch, a, b in events:
            st = state.setdefault(ch, {"prog": 0, "vol": 127, "bend": 0x2000})
            if kind == "program":
                st["prog"] = a
            elif kind == "cc" and a == 7:
                st["vol"] = b
                for h in held.values():
                    if h[2] == ch:
                        h[4] = max(h[4], b)
            elif kind == "bend":
                st["bend"] = a
                for h in held.values():
                    if h[2] == ch:
                        h[5].append((tick, a))
            elif kind == "on":
                if (ch, a) in held:
                    out.append((held.pop((ch, a)), tick))
                held[(ch, a)] = [tick, a, ch, b, st["vol"], [(tick, st["bend"])], st["prog"]]
            elif kind == "off" and (ch, a) in held:
                out.append((held.pop((ch, a)), tick))
        out += [(h, length) for h in held.values()]
        notes = []
        for (tick, key, ch, vel, vol, bends, prog), end in out:
            if end <= tick:
                end = tick + 1
            if prog != 127:
                rng = self.program(prog)["bend_range"]
                share = {}
                for (t0, v), t1 in zip(bends, [b[0] for b in bends[1:]] + [end]):
                    semis = round((v - 0x2000) / 0x2000 * rng)
                    share[semis] = share.get(semis, 0) + min(t1, end) - t0
                key += max(share, key=share.get)
            loud = (vel + 1) / 128 * (vol + 1) / 128 * self.gain(prog, key)
            notes.append(Note(tick, end, key, loud, prog, track))
        notes.sort(key=lambda n: (n.start, -n.key))
        return notes


class Song:
    def __init__(self, number, tracks, tempo, loop, end):
        self.number, self.tracks, self.tempo, self.loop, self.end = number, tracks, tempo, loop, end
        self.name, self.opt = arr.SONGS[number]


# ------------------------------------------------------------- the time grid
def choose_grid(song):
    """Driver ticks to a quarter note: the coarsest grid that moves the notes
    by (nearly) the least, and that the driver can play: at most one tick a
    frame."""
    if "grid" in song.opt:
        return song.opt["grid"]
    starts = [n.start for t in song.tracks for n in t]
    best = None
    fastest = max(b for _, b in song.tempo)
    marks = [song.end] + ([song.loop[0]] if song.loop else [])
    for g in GRIDS:
        speed = fastest * g / 60 / FPS * 256
        if speed > 252:
            break
        if any(m * g % PPQ for m in marks) and g < 24:
            continue
        ms = 60000 / fastest / PPQ
        err = sum(abs(s - round(s * g / PPQ) * PPQ / g) for s in starts) / len(starts) * ms
        cost = max(err, 2.0) + g * 0.06 + (1.5 if g < 16 else 0)
        if best is None or cost < best[0]:
            best = (cost, g, err)
    if best is None:
        raise RuntimeError("song %d: no grid fits" % song.number)
    song.grid_error = best[2]
    return best[1]


# ----------------------------------------------------------- phrases, voices
class Phrase:
    def __init__(self, notes, role, voice, weight, chans, echo=False):
        self.notes, self.role, self.voice = notes, role, voice
        self.weight, self.chans, self.echo = weight, chans, echo
        self.sound = None
        span = notes[-1].end - notes[0].start
        filled = sum(n.end - n.start for n in notes)
        loud = sum(n.loud * (n.end - n.start) for n in notes) / filled
        # a phrase counts by its loudness; short stabs with long rests less
        self.rate = weight * loud * (0.4 + 0.6 * min(1.0, 2.0 * filled / span + len(notes) * PPQ / span / 4))
        self.rate *= 0.6 ** voice


def role_of(prog, key):
    if prog == 127:
        return "drum", 0, arr.DRUMKIT.get(key, "clap")
    return arr.PROGRAMS[prog]


def is_echo(a, b):
    """True when track b plays track a's notes a moment later (or together
    with it), quieter."""
    pa, pb = [n for n in a if n.prog != 127], [n for n in b if n.prog != 127]
    if len(pa) < 4 or len(pb) < 0.6 * len(pa):
        return False
    where = {}
    for n in pa:
        where.setdefault(n.key, []).append(n.start)
    delays = {}
    for n in pb:
        for s in where.get(n.key, ()):
            if 0 <= n.start - s <= 360:
                delays[(n.start - s) // 5] = delays.get((n.start - s) // 5, 0) + 1
    return bool(delays) and max(delays.values()) + 0 >= 0.8 * len(pb)


def mono_voices(notes, count):
    """Split chords: voice 0 has the highest note of each group of notes that
    start together, voice 1 the next. A note ends where the next one of its
    voice starts."""
    groups = []
    for n in notes:
        if groups and n.start - groups[-1][0].start <= 40:
            groups[-1].append(n)
        else:
            groups.append([n])
    voices = [[] for _ in range(count)]
    for g in groups:
        keys, seen = [], set()
        for n in sorted(g, key=lambda n: -n.key):
            if n.key not in seen:
                seen.add(n.key)
                keys.append(n)
        for v in range(count):
            if v < len(keys):
                voices[v].append(keys[v])
    out = []
    for v in voices:
        mono = []
        for i, n in enumerate(v):
            end = min(n.end, v[i + 1].start) if i + 1 < len(v) else n.end
            if end > n.start:
                mono.append(Note(n.start, end, n.key, n.loud, n.prog, n.track))
        out.append(mono)
    return out


DEFAULT_CHANS = {"lead": "123", "pluck": "123", "pad": "231", "bass": "3"}


def make_phrases(song):
    phrases, drums = [], []
    opts = song.opt.get("tracks", {})
    pitched = []
    for t, notes in enumerate(song.tracks):
        o = opts.get(t, {})
        if not notes or o.get("w", 1) == 0:
            continue
        pn = []
        for n in notes:
            role, shift, sound = role_of(n.prog, n.key)
            if role == "drum":
                drums.append((n, sound))
            elif role != "fx":
                pn.append(Note(n.start, n.end, n.key + shift + o.get("shift", 0), n.loud, n.prog, t))
        if pn:
            pitched.append((t, pn, o))
    echo_of = {}
    for t, notes, _ in pitched:
        for t2, n2, _ in pitched:
            if t != t2 and t2 not in echo_of and is_echo(n2, notes) and \
                    (sum(n.loud for n in notes) / len(notes), t2) <= (sum(n.loud for n in n2) / len(n2), t):
                echo_of[t] = t2
                break
    song.echoes = echo_of
    for t, notes, o in pitched:
        prog = max(set(n.prog for n in notes), key=[n.prog for n in notes].count)
        role = o.get("role", role_of(prog, 0)[0])
        med = sorted(n.key for n in notes)[len(notes) // 2]
        chans = o.get("ch") or ("312" if role != "bass" and med < 50 else DEFAULT_CHANS[role])
        weight = arr.ROLE_WEIGHT[role] * o.get("w", 1)
        if t in echo_of:
            weight *= 0.15
            chans = o.get("ch", "2")
        for v, voice in enumerate(mono_voices(notes, o.get("voices", 1 if role == "bass" else 3))):
            if v and role == "lead" and "ch" not in o:
                chans = "23"                    # pulse 1 is for melodies
            run = []
            for n in voice + [None]:
                if run and (n is None or n.start - run[-1].end >= PPQ):
                    p = Phrase(run, role, v, weight, chans, t in echo_of)
                    p.sound = o.get("sound")
                    phrases.append(p)
                    run = []
                if n is not None:
                    run.append(n)
    return phrases, drums


# --------------------------------------------------------------- allocation
class Line:
    """What one channel plays: (start, end) spans that are taken, and notes."""

    def __init__(self):
        self.notes, self.spans = [], []

    def free(self, a, b):
        return all(e <= a or s >= b for s, e in self.spans)


def allocate(song, phrases):
    lines = {c: Line() for c in "123"}
    used = {}                       # track -> channels it has had
    join = max(PPQ // 2, int(0.6 * song.tempo[0][1] / 60 * PPQ))
    for p in sorted(phrases, key=lambda p: -p.rate):
        order = list(p.chans)
        last = used.get((p.notes[0].track, p.voice))
        if last in order and p.role != "lead":
            order.remove(last)
            order.insert(0, last)
        best = None
        for c in order:
            low = PULSE_LOW if c != "3" else WAVE_LOW
            fit = [n for n in p.notes if lines[c].free(n.start, max(n.start + 1, min(n.end, n.start + 120)))]
            share = len(fit) / len(p.notes)
            if sum(n.key < low for n in p.notes) > len(p.notes) // 4 and p.role == "bass" and c != "3":
                continue
            if share >= 0.7:
                best = (c, fit)
                break
            if share >= 0.3 and p.voice == 0 and (best is None or len(fit) > len(best[1])):
                best = (c, fit)
        if best is None:
            continue
        c, fit = best
        used[(p.notes[0].track, p.voice)] = c
        line = lines[c]
        run = []
        for n in fit:
            end = n.end
            for s, _ in line.spans:
                if n.start < s < end:
                    end = s
            run.append((n.start, end))
            line.notes.append((n.start, end, n, p))
        # short rests inside a phrase belong to it, so nothing is squeezed in
        spans = []
        for s, e in run:
            if spans and s - spans[-1][1] <= join:
                spans[-1][1] = max(e, spans[-1][1])
            else:
                spans.append([s, e])
        line.spans += [tuple(x) for x in spans]
    for line in lines.values():
        line.notes.sort(key=lambda x: x[0])
    # the same note at the same time on two channels: the quieter one goes
    first = {(s, n.key % 12, n.key): 1 for s, _, n, _ in lines["1"].notes}
    lines["2"].notes = [x for x in lines["2"].notes if (x[0], x[2].key % 12, x[2].key) not in first]
    return lines


# ------------------------------------------------------------------ playing
class Ev:
    """One note on a channel in driver ticks. idx is the NotePeriods entry,
    sound what the channel is set to: (duty, envelope step), a wave pattern or
    the envelope step of a drum; vib a mus_vibrato_ex argument tuple, None for a
    long note that must not have one, False where it doesn't matter."""
    __slots__ = ("t", "len", "idx", "vol", "sound", "vib")

    def __init__(self, t, ln, idx, vol, sound, vib=None):
        self.t, self.len, self.idx, self.vol, self.sound, self.vib = t, ln, idx, vol, sound, vib


def fold(key, low):
    i = key - low + 1
    while i < 1:
        i += 12
    while i > ENTRIES:
        i -= 12
    return i


def vibrato(tempo, idxs):
    """mus_vibrato_ex arguments for a swing of about 12 cents each way, six
    times a second. The driver steps it on frames without a tick."""
    steps = FPS * (1 - tempo / 256)
    half = max(1, round(steps / 12))
    mid = sorted(idxs)[len(idxs) // 2]
    period = 131072 / (65.4 * 2 ** ((mid - 1) / 12))      # 2048 - frequency register
    depth = max(1, round(period * 0.007 * 2 / half))
    delay = max(1, round(steps * 0.25))
    return (half, 1, min(depth, 12), min(delay, 40))


def to_events(song, lines, drums, grid, tempo):
    q = lambda t: int(t * grid / PPQ + 0.5)  # noqa: E731
    sec = 60 / song.tempo[0][1] / grid
    peak = [n.loud for t in song.tracks for n in t if n.prog != 127 and role_of(n.prog, 0)[0] not in ("fx", "drum")]
    peak = sorted(peak)[int(len(peak) * 0.95)] if peak else 1
    v1, v2 = song.opt.get("vol", (9, 6))
    out = {}
    for c in "12":
        evs = []
        top = v1 if c == "1" else v2
        for s, e, n, p in lines[c].notes:
            t, end = q(s), max(q(s) + 1, q(e))
            duty, short, long_, vib = arr.PULSE_SOUNDS[p.sound or role_of(n.prog, 0)[2]]
            dur = (end - t) * sec
            vol = max(2, min(top, round(top * min(1, n.loud / peak) ** 0.5)))
            if p.echo:
                vol = max(2, min(vol, top - 3))
            env = short if dur < 0.5 else long_
            evs.append(Ev(t, end - t, fold(n.key, PULSE_LOW), vol, (duty, env), (vib or None) if dur > 0.35 else False))
        out[c] = tidy(evs, long_env=True)
    evs = []
    for s, e, n, p in lines["3"].notes:
        sound = p.sound or role_of(n.prog, 0)[2]
        t, end = q(s), max(q(s) + 1, q(e))
        out_wave = arr.WAVE_SOUNDS.get(sound, arr.WAVE_DEFAULT)
        # plucked sounds are cut short: the wave channel has no envelope
        if arr.PROGRAMS.get(n.prog, ("",))[0] == "pluck":
            end = min(end, t + max(1, round(0.25 / sec)))
        vol = 4 if n.loud > peak * 0.12 or p.role == "bass" else 6
        evs.append(Ev(t, end - t, fold(n.key, WAVE_LOW), vol, out_wave))
    out["3"] = tidy(evs)
    hits = {}
    dpeak = max([n.loud for n, _ in drums] or [1])
    for n, kind in drums:
        idx, vol, env, rank = arr.DRUMS[kind]
        t = q(n.start)
        v = max(1, round(0.8 * vol * min(1, n.loud / dpeak) ** 0.4))
        if t not in hits or rank * v > hits[t][0]:
            hits[t] = (rank * v, idx, v, env)
    evs = [Ev(t, 0, h[1], h[2], h[3]) for t, h in sorted(hits.items())]
    for a, b in zip(evs, evs[1:]):
        a.len = b.t - a.t
    if evs:
        evs[-1].len = max(1, q(song.end) - evs[-1].t)
    out["4"] = evs
    song.added_echo = add_echo(out, grid, sec, v2) if song.opt.get("echo", True) else []
    for c in "12":
        vibs = [e.idx for e in out[c] if e.vib]
        if vibs:
            v = vibrato(tempo, vibs)
            for e in out[c]:
                e.vib = v if e.vib else None if e.vib is None else False
        else:
            for e in out[c]:
                e.vib = None
    return out


def tidy(evs, long_env=False):
    """One note at a time, in order, with gaps too short to hear closed."""
    evs.sort(key=lambda e: e.t)
    res = []
    for e in evs:
        if res and res[-1].t == e.t:
            if e.vol > res[-1].vol:
                res[-1] = e
            continue
        res.append(e)
    for a, b in zip(res, res[1:]):
        if a.t + a.len > b.t:
            a.len = b.t - a.t
        gap = b.t - a.t - a.len
        ringing = long_env and a.sound[1] and a.sound[1] <= 3
        if 0 < gap <= 1 or ringing:
            a.len = b.t - a.t
    return res


def add_echo(out, grid, sec, top):
    """Pulse 2 repeats pulse 1 a little later and quieter wherever it has
    nothing of its own to play for a beat."""
    delay = max(2, round(0.14 / sec))
    own = [(e.t, e.t + e.len) for e in out["2"]]
    new = []
    for i, e in enumerate(out["1"]):
        t, end = e.t + delay, e.t + delay + e.len
        if i + 1 < len(out["1"]):
            end = min(end, out["1"][i + 1].t + delay)
        if any(s < e.t + grid and x > e.t - grid // 2 for s, x in own):
            continue
        new.append(Ev(t, end - t, e.idx, max(2, round(e.vol * 0.4)), e.sound, False))
    if new:
        out["2"] = tidy(out["2"] + new, long_env=True)
    return [e.t for e in new]


# ------------------------------------------------------------- the streams
def note_name(i):
    return "%s%d" % (NOTE_NAMES[(i - 1) % 12], 2 + (i - 1) // 12) if i <= 62 else str(i)


class Stream:
    """Turns events into (text, size) tokens, keeping track of the channel's
    settings so that only changes are written."""

    def __init__(self, ch):
        self.ch, self.tokens = ch, []
        self.reset()

    def reset(self):
        self.sound = self.vol = self.vib = None

    def add(self, text, size):
        self.tokens.append((text, size))

    def rest(self, n):
        while n > 0:
            k = min(n, 255)
            self.add(("rest", k), 2)
            n -= k

    def note(self, e, n):
        if self.ch == "3":
            if e.sound != self.sound:
                self.add("mus_wave $%x0" % e.sound, 2)
            if e.vol != self.vol:
                self.add("mus_volume %d" % e.vol, 1)
        elif self.ch == "4":
            if e.sound != self.sound:
                self.add("mus_envelope $%x%x" % (e.vol, e.sound), 2)
            elif e.vol != self.vol:
                self.add("mus_volume %d" % e.vol, 1)
        else:
            if e.sound != self.sound:
                duty, env = e.sound
                if duty == 3:
                    self.add("mus_duty $c0", 2)
                    self.add("mus_envelope $%x%x" % (e.vol, env), 2)
                else:
                    self.add("mus_duty_envelope %d, $%x%x" % (duty, e.vol, env), 2)
            elif e.vol != self.vol:
                self.add("mus_volume %d" % e.vol, 1)
            if e.vib and e.vib != self.vib:
                self.add("mus_vibrato_ex %d, %d, %d, %d" % e.vib, 5)
                self.vib = e.vib
            elif self.vib and e.vib is None:
                self.add("mus_vibrato_off", 1)
                self.vib = None
        self.sound, self.vol = e.sound, e.vol
        while n > 0:
            k = min(n, 255)
            self.add(("note", e.idx, k), 2)
            n -= k


def stream(ch, evs, a, b):
    """The tokens for ticks a to b."""
    s = Stream(ch)
    t = a
    for e in evs:
        start, end = max(e.t, a), min(e.t + e.len, b)
        if end <= start:
            continue
        if start > t:
            s.rest(start - t)
        s.note(e, end - start)
        t = end
    if t < b:
        s.rest(b - t)
    return s.tokens


def fixed_lengths(tokens):
    """Use the driver's fixed note length for runs of equal notes. Dynamic
    programming over (position, current fixed length)."""
    LEN1 = {1, 2, 4, 6, 8}
    INF = 1 << 30
    lens = sorted({t[0][-1] for t in tokens if isinstance(t[0], tuple)})
    states = [0] + lens
    cost = {s: 0 if s == 0 else INF for s in states}
    back = []
    for text, size in tokens:
        if not isinstance(text, tuple):
            cost = {s: c + size for s, c in cost.items()}
            back.append(None)
            continue
        ln = text[-1]
        m = min(cost, key=cost.get)
        new, frm = {s: INF for s in states}, {}
        # with a length byte
        opts = [(cost[0], 0)] + [(cost[m] + 1, m)]
        c, s = min(opts)
        new[0], frm[0] = c + 2, s
        sw = 1 if ln in LEN1 else 2
        c, s = min([(cost[ln], ln), (cost[m] + sw, m)])
        new[ln], frm[ln] = c + 1, s
        cost = new
        back.append(frm)
    # every stretch must end without a fixed length, so stretches can be joined
    end = min(cost, key=lambda s: cost[s] + (1 if s else 0))
    path, s = [], end
    for frm in reversed(back):
        path.append(s)
        if frm is not None:
            s = frm[s]
    path.reverse()
    out, cur = [], 0
    for (text, size), s in zip(tokens, path):
        if isinstance(text, tuple):
            if s != cur:
                if s == 0:
                    out.append(("mus_length_off", 1))
                elif s in LEN1:
                    out.append(("mus_length_x %d" % s, 1))
                else:
                    out.append(("mus_length %d" % s, 2))
                cur = s
            args = [note_name(text[1])] if text[0] == "note" else []
            if s == 0:
                args.append(str(text[-1]))
            out.append((("mus_%s %s" % (text[0], ", ".join(args))).rstrip(), 1 if s else 2))
        else:
            out.append((text, size))
    if cur:
        out.append(("mus_length_off", 1))
    return out


# ------------------------------------------------- repeats as subroutines
def longest_repeat(seq, size, down, level):
    """The stretch of seq whose replacement by calls saves the most bytes.
    seq holds ints (token numbers); unique negative numbers separate parts.
    down[token] is how deep a call token goes, level[i] how many calls deep
    the part around position i is. Returns (saving, positions, length)."""
    n = len(seq)
    order = sorted(range(n), key=lambda i: seq[i:i + 400])
    lcp = [0] * n
    for k in range(1, n):
        a, b, m = order[k - 1], order[k], 0
        while a + m < n and b + m < n and seq[a + m] == seq[b + m] and seq[a + m] >= 0 and m < 400:
            m += 1
        lcp[k] = m
    pre = [0]
    for x in seq:
        pre.append(pre[-1] + (size[x] if x >= 0 else 0))
    best = (0, None, 0)
    stack = []                       # (lcp, first index in order)
    for k in range(1, n + 1):
        cur = lcp[k] if k < n else 0
        start = k - 1
        while stack and stack[-1][0] > cur:
            m, start = stack.pop()
            occ = order[start:k]
            b = pre[occ[0] + m] - pre[occ[0]]
            if len(occ) * b - (b + 1 + 3 * len(occ)) > best[0]:
                deep = 1 + max(down[x] for x in seq[occ[0]:occ[0] + m])
                pos, last = [], -1
                for p in sorted(occ):
                    if p >= last and level[p] + deep <= MAX_CALL_DEPTH:
                        pos.append(p)
                        last = p + m
                # calls that follow each other become one call with a count
                calls, prev = 0, None
                for p in pos:
                    calls += 1 if prev == p else 3
                    prev = p + m
                gain = len(pos) * b - (b + 1 + calls)
                if len(pos) > 1 and gain > best[0]:
                    best = (gain, pos, m)
        if cur and (not stack or stack[-1][0] < cur):
            stack.append((cur, start))
    return best


def compress(parts):
    """parts: {name: tokens}. Returns ({name: [text or ["call", sub, times]]},
    bytes); the subroutines are parts named ("sub", number)."""
    ids, size, text = {}, [], []

    def number(tok, sz):
        if tok not in ids:
            ids[tok] = len(size)
            size.append(sz)
            text.append(tok)
        return ids[tok]

    seqs = {name: [number(t, s) for t, s in toks] for name, toks in parts.items()}
    nsub = 0
    while True:
        # how deep each subroutine goes, and how deep each part is called
        called = {name: [text[x][1] for x in body if isinstance(text[x], tuple)] for name, body in seqs.items()}
        below, above = {}, {name: 0 for name in seqs}
        def depth(k):
            if k not in below:
                below[k] = 1 + max([depth(c) for c in called[("sub", k)]] or [0])
            return below[k]
        for k in range(nsub):
            depth(k)
        for k in sorted(range(nsub), key=lambda k: -below[k]):
            above[("sub", k)] = 1 + max(above[name] for name, c in called.items() if k in c)
        down = [below[t[1]] if isinstance(t, tuple) else 0 for t in text]
        seq, level, sep = [], [], -1
        for name, body in seqs.items():
            seq += body + [sep]
            level += [above[name]] * (len(body) + 1)
            sep -= 1
        gain, pos, m = longest_repeat(seq, size, down, level)
        if gain < 2:
            break
        body = seq[pos[0]:pos[0] + m]
        call = number(("call", nsub), 3)
        out, i, k = [], 0, 0
        while i < len(seq):
            if k < len(pos) and i == pos[k]:
                out.append(call)
                i += m
                k += 1
            else:
                out.append(seq[i])
                i += 1
        names, cur = iter(list(seqs)), []
        for x in out:
            if x < 0:
                seqs[next(names)] = cur
                cur = []
            else:
                cur.append(x)
        seqs[("sub", nsub)] = body
        nsub += 1
    res, total = {}, 0
    for name, body in seqs.items():
        cur = []
        for x in body:
            if isinstance(text[x], tuple):
                if cur and isinstance(cur[-1], list) and cur[-1][1] == text[x][1] and cur[-1][2] < 255:
                    cur[-1][2] += 1
                else:
                    cur.append(["call", text[x][1], 1])
            else:
                cur.append(text[x])
                total += size[x]
        total += sum((3 if b[2] == 1 else 4) for b in cur if isinstance(b, list)) + (name[0] == "sub")
        res[name] = cur
    return res, total


# -------------------------------------------------------------------- output
def convert(rom, i):
    song = rom.song(i)
    grid = choose_grid(song)
    speeds = [(t, max(1, min(255, round(b * grid / 60 / FPS * 256)))) for t, b in song.tempo]
    phrases, drums = make_phrases(song)
    lines = allocate(song, phrases)
    evs = to_events(song, lines, drums, grid, speeds[0][1])
    q = lambda t: int(t * grid / PPQ + 0.5)  # noqa: E731
    end = q(song.end)
    loop = q(song.loop[0]) if song.loop else None
    parts = {}
    for c in "1234":
        if loop is None:
            pieces = [("", 0, end)]
        elif loop == 0:
            pieces = [("Loop", 0, end)]
        else:
            pieces = [("", 0, loop), ("Loop", loop, end)]
        for name, a, b in pieces:
            toks = stream(c, evs[c], a, b)
            if c == "1":
                toks = with_tempo(toks, a, b, [(q(t), v) for t, v in speeds], bool(song.loop))
            parts[(c, name)] = fixed_lengths(toks)
    body, size = compress(parts)
    size += 4 * (1 if loop is None else 3)
    info = {"number": i, "name": song.name, "grid": grid, "tempo": speeds[0][1], "bpm": song.tempo[0][1],
            "loop": loop, "end": end, "size": size, "grid_error_ms": round(getattr(song, "grid_error", 0), 1),
            "echoes": song.echoes, "added_echo": song.added_echo,
            "tracks": {c: usage(song, lines[c].notes) for c in "123"}}
    return song, body, size, info, evs


def usage(song, notes):
    use = {}
    for s, e, n, _ in notes:
        use[n.track] = use.get(n.track, 0) + 1
    return use


def with_tempo(toks, a, b, speeds, loops):
    """Tempo changes on channel 1. A loop starts with the tempo that holds
    there, when the song has more than one."""
    if len(speeds) == 1:
        return toks
    now = [v for t, v in speeds if t <= a][-1:] or [speeds[0][1]]
    out = [("mus_tempo %d" % now[0], 2)]
    todo = [x for x in speeds if a < x[0] < b]
    t = a
    for text, size in toks:
        if isinstance(text, tuple):
            ln = text[-1]
            while todo and todo[0][0] < t + ln:
                at, v = todo.pop(0)
                if at > t:
                    # the note is split only when it is a rest; a note keeps
                    # its length and the change comes at its nearer end
                    if text[0] == "rest":
                        out.append((("rest", at - t), 2))
                        ln -= at - t
                        t = at
                        text = ("rest", ln)
                    elif at - t > ln // 2:
                        todo.insert(0, (t + ln, v))
                        break
                out.append(("mus_tempo %d" % v, 2))
            t += ln
        out.append((text, size))
    return out


def write_song(L, song, body):
    label = "DKC2Song%02d" % song.number
    L.append("; %d ticks to a quarter note" % song.grid if hasattr(song, "grid") else "")
    order = [(c, p) for c in "1234" for p in ("", "Loop") if (c, p) in body]

    def emit(items):
        for x in items:
            if isinstance(x, list):
                sub = "%s_Sub%d" % (label, x[1])
                L.append("\tmus_call %s" % sub if x[2] == 1 else "\tmus_call_times %d, %s" % (x[2], sub))
            else:
                L.append("\t" + x)

    seen = set()
    for c, p in order:
        if c not in seen:
            L.append("%s_Ch%s::" % (label, c))
            seen.add(c)
        if p:
            L.append("%s_Ch%s_Loop:" % (label, c))
        emit(body[(c, p)])
        if p:
            L.append("\tmus_jump %s_Ch%s_Loop" % (label, c))
        elif (c, "Loop") not in body:
            L.append("\tmus_end")
    for name, items in body.items():
        if name[0] == "sub":
            L.append("%s_Sub%d:" % (label, name[1]))
            emit(items)
            L.append("\tmus_ret")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    verbose = "-v" in sys.argv
    only = None
    if "--song" in sys.argv:
        only = [int(x) for x in sys.argv[sys.argv.index("--song") + 1].split(",")]
        args.remove(sys.argv[sys.argv.index("--song") + 1])
    rom = Rom(args[0])
    outdir = args[1]
    os.makedirs(outdir, exist_ok=True)
    done = []
    for i in range(rom.count):
        if only and i not in only:
            continue
        song, body, size, info, _ = convert(rom, i)
        L = ["", "; %s: GBA song %d, %d bytes" % (song.name, i, size)]
        write_song(L, song, body)
        done.append((size, i, song, L, info))
        if verbose:
            print("%2d %-20s bpm %5.1f grid %2d tempo %3d err %4.1fms loop %s-%s %5d bytes  p1 %s p2 %s wave %s echo %s" % (
                i, song.name, info["bpm"], info["grid"], info["tempo"], info["grid_error_ms"], info["loop"],
                info["end"], size, *[" ".join("%d:%d" % kv for kv in info["tracks"][c].items()) for c in "123"],
                info["echoes"]))
    # the largest songs first, each into the first bank that has room
    room = {b: BANK_ROOM for b in BANKS}
    room[BANKS[0]] -= TABLE_ROOM
    place = {}
    for size, i, _, _, _ in sorted(done, key=lambda x: (-x[0], x[1])):
        for b in BANKS:
            if room[b] >= size:
                place[i] = b
                room[b] -= size
                break
        else:
            raise SystemExit("sound_convert: no bank has room for song %d (%d bytes)" % (i, size))
    L = ["; Written by dkc2/tools/sound_convert.py from the GBA ROM. Not committed."]
    for b in BANKS:
        L += ["", 'SECTION "DKC2 songs $%02x", ROMX, BANK[$%02x]' % (b, b)]
        for size, i, song, text, info in done:
            if place[i] == b:
                info["bank"] = b
                L += text
    with open(os.path.join(outdir, "songs.asm"), "w") as f:
        f.write("\n".join(L) + "\n")
    T = ["; Written by dkc2/tools/sound_convert.py: one row per GBA song: bank, tempo, streams"]
    for size, i, song, text, info in done:
        T.append("\tdkc2_song %d, %d, DKC2Song%02d ; %s" % (info["bank"], info["tempo"], i, song.name))
    with open(os.path.join(outdir, "song_table.inc"), "w") as f:
        f.write("\n".join(T) + "\n")
    with open(os.path.join(outdir, "songs.json"), "w") as f:
        json.dump([info for _, _, _, _, info in done], f, indent=1)
    if verbose:
        print("total %d bytes; room left: %s" % (sum(x[0] for x in done), room))


if __name__ == "__main__":
    main()
