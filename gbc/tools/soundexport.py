#!/usr/bin/env python3
"""Export the music and sound effects as WAV and MIDI files.

Nothing here is guessed from the song scripts: the game's own sound driver
(InitSound, PlaySong, UpdateSound in bank 0) runs once a frame in a small
SM83 interpreter (tools/gbcpu.py, tools/sounddriver.py), and what it writes
to the sound registers is played through a model of the Game Boy Color's
four sound channels. So vibrato, tempo, transposes, envelopes and the wave
patterns all come out as the driver produces them.

    python3 tools/soundexport.py [--songs] [--sfx] [--rate 48000] [--flac]

(--flac stores FLAC instead of WAV, lossless and about a quarter of the
size; it needs ffmpeg.)

writes, from your own ROM (nothing is committed):

  audio/music/song_NN[_what].wav   the song: its intro, the looping part
                                   twice, then an 8-second fade (songs that
                                   end are played to the end)
  audio/music/song_NN[_what].mid   the same notes as MIDI: one track per
                                   channel, 16 driver ticks to a quarter
                                   note, the song's tempo, pitch bends for
                                   vibrato and slides, loop markers; channel
                                   4 (noise) on the drum channel
  audio/sfx/sfx_NN.wav             every sound effect, on the channel the
                                   game plays it on
  audio/index.csv                  what each file is, its loop points, and
                                   which effect channels are guesses

How the sound chip is modelled: the two square channels (with duty,
envelope, length and, on channel 1, sweep), the wave channel (its 32
samples from the wave pattern the driver loads), the noise channel (7- and
15-bit LFSR), stereo panning (NR51) and master volume (NR50), each channel
through the DAC and a high-pass filter like the console's output capacitor.
Not modelled: the obscure "zombie mode" volume changes on an envelope write
without a restart, and analogue colouring of real hardware. MIDI can only
approximate the sound: the instruments are General MIDI choices, and the
noise channel's pitches become drums by rough frequency.

Needs numpy.
"""
import csv
import os
import re
import struct
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hints  # noqa: E402
from sounddriver import Machine  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CPU_HZ = 4194304
FRAME_S = 70224 / CPU_HZ            # one frame (also in double speed)
FPS = 1 / FRAME_S
OVERSAMPLE = 4
MAX_FRAMES = int(8 * 60 * FPS)      # songs that never repeat are cut off here
FADE_S = 8.0

# What each song is used for, from the code (README.md, "Where songs are
# played"); $05 and $0E from booting the game (logos, then language select)
SONG_USE = {
    0x05: "logos", 0x0E: "language_select",
    0x00: "silence", 0x02: "jungle", 0x03: "water", 0x04: "temple", 0x06: "gang_plank_galleon",
    0x07: "caves", 0x08: "forest", 0x09: "banana_hoard", 0x0B: "bonus_room", 0x0D: "slipslide_ride",
    0x0F: "world_map", 0x10: "mines", 0x11: "crankys_cabin", 0x12: "factory", 0x13: "ending",
    0x14: "funkys_flights", 0x15: "girders", 0x16: "boss", 0x17: "forest_2", 0x18: "ice",
    0x20: "candys_challenge",
}

DUTY = np.array([[0, 0, 0, 0, 0, 0, 0, 1], [1, 0, 0, 0, 0, 0, 0, 1],
                 [1, 0, 0, 0, 0, 1, 1, 1], [0, 1, 1, 1, 1, 1, 1, 0]], dtype=np.float32)


def lfsr_sequence(width7):
    lfsr, out = 0x7FFF, []
    for _ in range(127 if width7 else 32767):
        out.append(0 if lfsr & 1 else 1)
        x = (lfsr ^ (lfsr >> 1)) & 1
        lfsr = (lfsr >> 1) | (x << 14)
        if width7:
            lfsr = (lfsr & ~0x40) | (x << 6)
    return np.array(out, dtype=np.float32)


NOISE15, NOISE7 = lfsr_sequence(False), lfsr_sequence(True)


class Channel:
    def __init__(self, n):
        self.n = n
        self.on = False
        self.vol = 0
        self.env_timer = 0
        self.length = 0
        self.phase = 0.0
        # sweep (channel 1)
        self.shadow = 0
        self.sweep_timer = 0
        self.sweep_on = False


class APU:
    """The four channels, driven by register writes and the 512 Hz frame
    sequencer, rendered in blocks."""

    def __init__(self, rate):
        self.rate = rate
        self.reg = bytearray(0x40)    # $FF00 + index
        self.wave = np.zeros(32, dtype=np.float32)
        self.ch = [Channel(k) for k in range(4)]
        self.seq_step = 0
        self.power = False

    # ------------------------------------------------------------ helpers
    def freq(self, k):
        base = (0x13, 0x18, 0x1D)[k]
        return self.reg[base] | (self.reg[base + 1] & 7) << 8

    def set_freq(self, k, f):
        base = (0x13, 0x18, 0x1D)[k]
        self.reg[base] = f & 0xFF
        self.reg[base + 1] = (self.reg[base + 1] & 0xF8) | (f >> 8 & 7)

    def dac(self, k):
        if k == 2:
            return bool(self.reg[0x1A] & 0x80)
        return bool(self.reg[(0x12, 0x17, 0, 0x21)[k]] & 0xF8)

    def env_reg(self, k):
        return self.reg[(0x12, 0x17, 0, 0x21)[k]]

    def sweep_calc(self):
        c = self.ch[0]
        nr10 = self.reg[0x10]
        d = c.shadow >> (nr10 & 7)
        f = c.shadow - d if nr10 & 8 else c.shadow + d
        if f > 2047:
            c.on = False
        return f

    # ------------------------------------------------------------ writes
    def write(self, r, v):
        if r == 0x26:
            self.power = bool(v & 0x80)
            if not self.power:
                for i in range(0x10, 0x26):
                    self.reg[i] = 0
                for c in self.ch:
                    c.on = False
            return
        if 0x30 <= r < 0x40:
            i = (r - 0x30) * 2
            self.wave[i], self.wave[i + 1] = v >> 4, v & 15
            self.reg[r] = v
            return
        self.reg[r] = v
        if r in (0x11, 0x16, 0x20):
            self.ch[(0x11, 0x16, 0, 0x20).index(r) if r != 0x20 else 3].length = 64 - (v & 63)
        elif r == 0x1B:
            self.ch[2].length = 256 - v
        elif r in (0x12, 0x17, 0x21, 0x1A):
            k = {0x12: 0, 0x17: 1, 0x1A: 2, 0x21: 3}[r]
            if not self.dac(k):
                self.ch[k].on = False
        if r in (0x14, 0x19, 0x1E, 0x23) and v & 0x80:
            self.trigger({0x14: 0, 0x19: 1, 0x1E: 2, 0x23: 3}[r])

    def trigger(self, k):
        c = self.ch[k]
        c.on = self.dac(k)
        if c.length == 0:
            c.length = 256 if k == 2 else 64
        if k == 2:
            c.phase = 0.0
        else:
            e = self.env_reg(k)
            c.vol, c.env_timer = e >> 4, e & 7
        if k == 3:
            c.phase = 0.0
        if k == 0:
            nr10 = self.reg[0x10]
            c.shadow = self.freq(0)
            c.sweep_timer = (nr10 >> 4 & 7) or 8
            c.sweep_on = bool(nr10 & 0x70 or nr10 & 7)
            if nr10 & 7:
                self.sweep_calc()

    # ------------------------------------------------------------ sequencer
    def clock(self):
        s = self.seq_step
        self.seq_step = (s + 1) & 7
        if s % 2 == 0:   # length
            for k, c in enumerate(self.ch):
                le = self.reg[(0x14, 0x19, 0x1E, 0x23)[k]] & 0x40
                if le and c.length > 0:
                    c.length -= 1
                    if c.length == 0:
                        c.on = False
        if s in (2, 6):  # sweep
            c = self.ch[0]
            c.sweep_timer -= 1
            if c.sweep_timer <= 0:
                nr10 = self.reg[0x10]
                c.sweep_timer = (nr10 >> 4 & 7) or 8
                if c.sweep_on and nr10 & 0x70:
                    f = self.sweep_calc()
                    if f <= 2047 and nr10 & 7:
                        c.shadow = f
                        self.set_freq(0, f)
                        self.sweep_calc()
        if s == 7:       # envelope
            for k in (0, 1, 3):
                c = self.ch[k]
                e = self.env_reg(k)
                if e & 7:
                    c.env_timer -= 1
                    if c.env_timer <= 0:
                        c.env_timer = e & 7
                        if e & 8 and c.vol < 15:
                            c.vol += 1
                        elif not e & 8 and c.vol > 0:
                            c.vol -= 1

    # ------------------------------------------------------------ rendering
    def render(self, n):
        """n samples of (left, right) at self.rate."""
        L = np.zeros(n, dtype=np.float32)
        R = np.zeros(n, dtype=np.float32)
        if not self.power or n <= 0:
            return L, R
        nr51 = self.reg[0x25]
        idx = np.arange(n, dtype=np.float64)
        for k, c in enumerate(self.ch):
            if not self.dac(k):
                continue
            if not c.on:
                out = np.zeros(n, dtype=np.float32)
            elif k < 2:
                f = 131072 / (2048 - self.freq(k))
                step = 8 * f / self.rate
                pos = c.phase + idx * step
                out = DUTY[self.reg[(0x11, 0x16)[k]] >> 6][(pos.astype(np.int64)) & 7] * c.vol
                c.phase = (c.phase + n * step) % 8
            elif k == 2:
                f = 65536 / (2048 - self.freq(2))
                step = 32 * f / self.rate
                pos = c.phase + idx * step
                shift = (4, 0, 1, 2)[self.reg[0x1C] >> 5 & 3]
                out = np.floor(self.wave[(pos.astype(np.int64)) & 31] / (1 << shift))
                c.phase = (c.phase + n * step) % 32
            else:
                nr43 = self.reg[0x22]
                s, r = nr43 >> 4, nr43 & 7
                if s >= 14:
                    out = np.zeros(n, dtype=np.float32)
                else:
                    f = 524288 / (r or 0.5) / (2 << s)
                    seq = NOISE7 if nr43 & 8 else NOISE15
                    step = f / self.rate
                    pos = c.phase + idx * step
                    out = seq[pos.astype(np.int64) % len(seq)] * c.vol
                    c.phase = (c.phase + n * step) % len(seq)
            # DAC: digital 0-15 to analogue
            a = 1 - out.astype(np.float32) / 7.5
            if nr51 & (0x10 << k):
                L += a
            if nr51 & (1 << k):
                R += a
        nr50 = self.reg[0x24]
        return L * ((nr50 >> 4 & 7) + 1) / 8, R * ((nr50 & 7) + 1) / 8


def highpass(x, rate):
    """The console's output capacitor: a first-order high-pass filter,
    y[n] = a (y[n-1] + x[n] - x[n-1]), applied by FFT convolution."""
    a = 0.999958 ** (CPU_HZ / rate)
    K = 1 << 15
    h = a ** np.arange(K, dtype=np.float64) * a
    dx = np.diff(np.concatenate([[0.0], x.astype(np.float64)]))
    out = np.zeros(len(x) + K, dtype=np.float64)
    B = 1 << 16
    N = 1 << int(np.ceil(np.log2(B + K)))
    H = np.fft.rfft(h, N)
    for s in range(0, len(dx), B):
        blk = dx[s:s + B]
        y = np.fft.irfft(np.fft.rfft(blk, N) * H, N)[:len(blk) + K - 1]
        out[s:s + len(y)] += y
    return out[:len(x)]


# ------------------------------------------------------------------ MIDI
GM_PROGRAMS = (80, 81, 33)   # square lead, sawtooth-ish lead, fingered bass


def note_of(k, f11):
    """MIDI note (float) for channel k's frequency register value."""
    if f11 >= 2048:
        return None
    hz = (131072 if k < 2 else 65536) / (2048 - f11)
    return 69 + 12 * np.log2(hz / 440.0)


def drum_of(nr43):
    s = nr43 >> 4
    return 42 if s <= 2 else 38 if s <= 5 else 36


def vlq(n):
    out = [n & 0x7F]
    n >>= 7
    while n:
        out.append(0x80 | (n & 0x7F))
        n >>= 7
    return bytes(reversed(out))


class MidiTrack:
    def __init__(self):
        self.events = []   # (time, order, bytes)

    def add(self, t, data, order=1):
        self.events.append((t, order, bytes(data)))

    def encode(self):
        out, last = b"", 0
        for t, _, d in sorted(self.events, key=lambda e: (e[0], e[1])):
            out += vlq(t - last) + d
            last = t
        out += vlq(0) + b"\xff\x2f\x00"
        return b"MTrk" + struct.pack(">I", len(out)) + out


class MidiRecorder:
    """Turns the per-frame channel state into MIDI events."""
    PPQ = 128     # 16 driver ticks to a quarter note, 8 steps each

    def __init__(self):
        self.tracks = [MidiTrack() for _ in range(5)]   # 0 = tempo/markers
        self.cur = [None] * 4      # (midi note, base note float) sounding
        self.bend = [0] * 4
        names = ["Square 1", "Square 2", "Wave", "Noise"]
        for k in range(4):
            ch = 9 if k == 3 else k
            tr = self.tracks[k + 1]
            nm = names[k].encode()
            tr.add(0, b"\xff\x03" + vlq(len(nm)) + nm, 0)
            if k < 3:
                tr.add(0, [0xC0 | ch, GM_PROGRAMS[k]], 0)
                # pitch bend range: 12 semitones (RPN 0)
                for d in ([0xB0 | ch, 101, 0], [0xB0 | ch, 100, 0], [0xB0 | ch, 6, 12], [0xB0 | ch, 38, 0]):
                    tr.add(0, d, 0)
        self.tempo = None

    def set_tempo(self, t, tempo):
        if tempo and tempo != self.tempo:
            self.tempo = tempo
            us = int(round(16 * 256 * 1e6 / (FPS * tempo)))
            self.tracks[0].add(t, b"\xff\x51\x03" + us.to_bytes(3, "big"), 0)

    def marker(self, t, text):
        b = text.encode()
        self.tracks[0].add(t, b"\xff\x06" + vlq(len(b)) + b, 0)

    def off(self, t, k):
        if self.cur[k] is not None:
            ch = 9 if k == 3 else k
            self.tracks[k + 1].add(t, [0x80 | ch, self.cur[k][0], 0], 0)
            self.cur[k] = None

    def frame(self, t, apu, triggered):
        for k in range(4):
            c = apu.ch[k]
            vol = (c.vol if k != 2 else (0, 15, 8, 4)[apu.reg[0x1C] >> 5 & 3])
            audible = c.on and apu.dac(k) and vol > 0
            ch = 9 if k == 3 else k
            if not audible:
                self.off(t, k)
                continue
            if k == 3:
                if triggered[k] or self.cur[k] is None:
                    self.off(t, k)
                    d = drum_of(apu.reg[0x22])
                    self.tracks[4].add(t, [0x99, d, min(127, 8 * vol + 7)])
                    self.cur[k] = (d, d)
                continue
            n = note_of(k, apu.freq(k))
            if n is None:
                continue
            if triggered[k] or self.cur[k] is None or abs(n - self.cur[k][1]) > 11.5:
                self.off(t, k)
                base = int(round(n))
                if not 0 <= base < 128:
                    continue
                if self.bend[k]:
                    self.tracks[k + 1].add(t, [0xE0 | ch, 0, 0x40])
                    self.bend[k] = 0
                self.tracks[k + 1].add(t, [0x90 | ch, base, min(127, 8 * vol + 7)])
                self.cur[k] = (base, float(base))
            b = int(round((n - self.cur[k][1]) / 12 * 8192))
            b = max(-8192, min(8191, b))
            if abs(b - self.bend[k]) > 40:
                v = b + 8192
                self.tracks[k + 1].add(t, [0xE0 | ch, v & 0x7F, v >> 7], 2)
                self.bend[k] = b

    def save(self, path, t_end):
        for k in range(4):
            self.off(t_end, k)
        data = b"MThd" + struct.pack(">IHHH", 6, 1, len(self.tracks), self.PPQ)
        data += b"".join(tr.encode() for tr in self.tracks)
        open(path, "wb").write(data)


# ------------------------------------------------------------------ running
CH_REGS = ((0x10, 0x11, 0x12, 0x13, 0x14), (0x16, 0x17, 0x18, 0x19),
           (0x1A, 0x1B, 0x1C, 0x1D, 0x1E), (0x20, 0x21, 0x22, 0x23))
TRIGGER_REGS = (0x14, 0x19, 0x1E, 0x23)
ENV_REGS = (0x12, 0x17, None, 0x21)


def note_signature(writes):
    """What a frame starts: each restarted channel's register writes, and
    writes to the mixer and wave pattern. Vibrato and slides (frequency
    writes without a restart) are left out, since their phase depends on
    the frame and not only on the music."""
    out = []
    for k, regs in enumerate(CH_REGS):
        if any(r == TRIGGER_REGS[k] and v & 0x80 for r, v in writes):
            ws = dict((r, v) for r, v in writes if r in regs)
            # a rest restarts the channel with its volume at 0 (the DAC
            # off); whatever else it writes is not heard
            if (k == 2 and ws.get(0x1C, 0x20) & 0x60 == 0) or (k != 2 and ws.get(ENV_REGS[k], 0xF0) & 0xF8 == 0):
                out.append((k, "silent"))
                continue
            if k < 3:
                # the pitch to the nearest semitone: a note can start with
                # some vibrato already applied
                lo, hi = regs[-2], regs[-1]
                f11 = ws.pop(lo, 0) | (ws.pop(hi, 0) & 7) << 8
                ws["note"] = round(12 * np.log2(1 / (2048 - f11))) if f11 < 2048 else None
            out.append((k, tuple(sorted(ws.items(), key=str))))
    out.append(tuple((r, v) for r, v in writes if r >= 0x24))
    return tuple(out)


def same_notes(a, b):
    """Two note signatures alike, allowing a semitone either way (a note
    started at the top of its vibrato can round to the next one)."""
    if len(a) != len(b):
        return False
    for x, y in zip(a, b):
        if not (x and y and isinstance(x[0], int)):
            if x != y:
                return False
            continue
        if x[0] != y[0]:
            return False
        if x[1] == "silent" or y[1] == "silent":
            if x[1] != y[1]:
                return False
            continue
        dx, dy = dict(x[1]), dict(y[1])
        nx, ny = dx.pop("note", None), dy.pop("note", None)
        if dx != dy or (nx is None) != (ny is None) or (nx is not None and abs(nx - ny) > 1):
            return False
    return True


def trace_song(rom, song, extra_loops=1.0, extra_s=0.0):
    """Run the driver for a song until it ends or loops, then on for
    extra_loops more passes of the loop plus extra_s seconds.
    Returns (frames, loop_start, loop_length, ended): frames is
    [(register writes, tempo, tick, tempo counter)], loop_start the frame
    where the looping part starts and loop_length its length in frames.

    Finding the loop takes two steps. First its length: the driver's state
    on a music tick equals its state on an earlier tick. That leaves out the
    tempo counter, which carries the fraction of a tick and for most tempos
    takes many passes to come back to the same value though the music has
    looped, and the channels' transposes. Then its start: the
    state can match late, because bytes nothing reads any more (return
    addresses of finished calls, settings of effects that are off) only line
    up on a later pass, so the start moves back to the earliest tick from
    which the notes played (note_signature) repeat one loop later.

    The ending's song never repeats the driver's state exactly: its
    vibrato runs on from pass to pass, and channel 4 keeps the +12 transpose
    of the mus_octave_up before its first note, so the rests that open each
    later pass write other (silent) register values than the first time. For
    such a song the loop length is channel 1's pass, from the start of its
    stream until it jumps back there, and the start is found from the notes
    as above."""
    m = Machine(rom)
    m.init()
    init_writes = m.writes
    m.play_song(song)
    sym = m.sym
    ram = m.wram0
    tc = sym["wMusicTempoCounter"] - 0xC000
    wr = m.wram[4]
    start_pc = wr[0x21] | wr[0x22] << 8
    frames, seen = [], {}
    ls = ll = None
    ended = False
    pass_end = None
    left_start = False
    f = 0
    while f < MAX_FRAMES:
        w = m.frame()
        if f == 0:
            w = init_writes + w
        tick = ram[sym["wMusicTick"] - 0xC000] >> 7
        frames.append((w, ram[sym["wMusicTempo"] - 0xC000], tick, ram[tc]))
        f += 1
        if not m.music_playing():
            ended = True
            break
        pc = wr[0x21] | wr[0x22] << 8
        if not start_pc <= pc < start_pc + 16:
            left_start = True
        elif left_start and pass_end is None:
            pass_end = f - 1
        if tick and ls is None:
            st = bytearray(wr[:0x400])
            for k in range(4):
                st[0x28 + 0x100 * k] = 0
            st = bytes(st) + bytes([ram[sym["wMusicTempo"] - 0xC000]])
            if st in seen:
                ls, ll = seen[st], f - seen[st]
                target = f + int(extra_loops * ll + extra_s * FPS)
            else:
                seen[st] = f
        if ls is not None and f >= target:
            break
    if ls is None and pass_end is not None and not ended:
        # no exact repeat of the state (the ending's song): take channel 1's
        # pass as the loop length and find where the notes start repeating
        ls, ll = pass_end, pass_end
    if ls is not None:
        # move the start back while the notes repeat one loop later
        ticks = [i for i, fr in enumerate(frames) if fr[2]]
        sig = {i: note_signature(frames[i][0]) for i in ticks}
        tpos = {fi: n for n, fi in enumerate(ticks)}
        first = min((i for i in ticks if i >= ls - 1), default=None)
        if first is not None:
            n0 = tpos[first]
            p0 = sum(1 for i in ticks if first <= i < first + ll)
            best = None
            # a loop measured in frames can be a tick off: try the neighbours
            for period in (p0, p0 - 1, p0 + 1):
                n = n0
                while n > 0 and n - 1 + period < len(ticks) and same_notes(sig[ticks[n - 1]], sig[ticks[n - 1 + period]]):
                    n -= 1
                if best is None or n < best[0]:
                    best = (n, period)
            n, period = best
            ls = min(ls, 0 if n == 0 else ticks[n])
            if 0 < n and n + period < len(ticks):
                ll = ticks[n + period] - ticks[n]
        if ls + 2 * ll > len(frames) - int(extra_s * FPS) and pass_end is not None and ll == pass_end:
            frames = frames[:ls + int((1 + extra_loops) * ll + extra_s * FPS)]
    return frames, ls, ll, ended


def play(frames, order, rate, midi=None, fade_from=None, tail_s=0.0):
    """Render a list of frame indices (into frames) to stereo float arrays."""
    apu = APU(rate * OVERSAMPLE)
    r = rate * OVERSAMPLE
    chunks_l, chunks_r = [], []
    t = 0.0
    sample = 0
    seq_t = 0.0
    ticks = 0
    n_frames = len(order)
    total = n_frames + int(tail_s * FPS)
    for i in range(total):
        if i < n_frames:
            w, tempo, tick, counter = frames[order[i]]
            trig = [False] * 4
            for reg, v in w:
                apu.write(reg, v)
                if reg in (0x14, 0x19, 0x1E, 0x23) and v & 0x80:
                    trig[(0x14, 0x19, 0x1E, 0x23).index(reg)] = True
            if midi is not None:
                ticks += tick
                mt = 8 * ticks if tick else 8 * ticks + 8 * counter // 256
                midi.set_tempo(mt, tempo)
                midi.frame(mt, apu, trig)
                midi.last_t = mt
        t_next = (i + 1) * FRAME_S
        while seq_t + 1 / 512 <= t_next:
            seq_t += 1 / 512
            s_end = int(round(seq_t * r))
            L, R = apu.render(s_end - sample)
            chunks_l.append(L)
            chunks_r.append(R)
            sample = s_end
            apu.clock()
        s_end = int(round(t_next * r))
        L, R = apu.render(s_end - sample)
        chunks_l.append(L)
        chunks_r.append(R)
        sample = s_end
    L = np.concatenate(chunks_l)
    R = np.concatenate(chunks_r)
    # 4x oversampled -> rate: average groups (a box filter against aliasing)
    n = len(L) // OVERSAMPLE * OVERSAMPLE
    L = L[:n].reshape(-1, OVERSAMPLE).mean(axis=1)
    R = R[:n].reshape(-1, OVERSAMPLE).mean(axis=1)
    L, R = highpass(L, rate), highpass(R, rate)
    if fade_from is not None:
        s0 = int(fade_from * rate)
        g = np.ones(len(L))
        g[s0:] = np.clip(1 - (np.arange(len(L) - s0) / (FADE_S * rate)), 0, 1)
        L, R = L * g, R * g
    return L, R


FLAC = False   # --flac: store FLAC (lossless, about a quarter of the size) through ffmpeg


def write_wav(path, L, R, rate):
    # four channels at full volume through the DAC reach about +-4
    pcm = np.empty(2 * len(L), dtype=np.int16)
    pcm[0::2] = np.clip(L / 4 * 32000, -32768, 32767)
    pcm[1::2] = np.clip(R / 4 * 32000, -32768, 32767)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(pcm.tobytes())
    if FLAC:
        import subprocess
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", path, "-compression_level", "8",
                        path[:-4] + ".flac"], check=True)
        os.remove(path)


def song_name(n):
    return "song_%02x%s" % (n, "_" + SONG_USE[n] if n in SONG_USE else "")


def export_song(rom, n, outdir, rate):
    frames, ls, ll, ended = trace_song(rom, n, extra_loops=1.0, extra_s=FADE_S)
    name = song_name(n)
    order = list(range(len(frames)))
    if ls is not None:
        fade_from = (ls + 2 * ll) * FRAME_S       # intro, the loop twice, then fade
    elif ended:
        fade_from = None
    else:
        fade_from = len(frames) * FRAME_S - FADE_S
    L, R = play(frames, order, rate, fade_from=fade_from, tail_s=1.0 if ended else 0.0)
    if fade_from is not None:
        end = int((fade_from + FADE_S) * rate)
        L, R = L[:end], R[:end]
    write_wav(os.path.join(outdir, name + ".wav"), L, R, rate)
    # MIDI: the intro and one pass of the loop, with loop markers
    midi = MidiRecorder()
    play(frames, order[:(ls + ll) if ls is not None else len(frames)], 2000, midi=midi)
    t_end = getattr(midi, "last_t", 0) + 8
    if ls is not None:
        ticks = sum(fr[2] for fr in frames[:ls])
        midi.marker(8 * ticks, "loopStart")
        midi.marker(t_end, "loopEnd")
    midi.save(os.path.join(outdir, name + ".mid"), t_end)
    secs = lambda f: "%.2f" % (f * FRAME_S) if f is not None else ""  # noqa: E731
    return [name, "song", "$%02x" % n, "ends" if ended else "loops" if ls is not None else "cut off at 8 min",
            secs(ls), secs(ll), "%.1f" % (len(L) / rate), ""]


# ------------------------------------------------------------------ SFX
def sfx_channels():
    """{effect id (even): set of channels 1-4} from the code: stores to
    wSFXQueue + n after `ld a, $id`, and anim_sfx in animation scripts."""
    out = {}
    for fn in sorted(os.listdir(os.path.join(ROOT, "src"))):
        if not fn.endswith(".asm"):
            continue
        lines = open(os.path.join(ROOT, "src", fn)).read().split("\n")
        for i, ln in enumerate(lines):
            m = re.search(r"anim_sfx (\d), \$([0-9a-f]{2})", ln)
            if m:
                out.setdefault(int(m.group(2), 16) & 0xFE, set()).add(int(m.group(1)))
                continue
            m = re.search(r"ld \[wSFXQueue(?: \+ (\d))?\], a", ln)
            if not m:
                continue
            for j in range(i - 1, max(0, i - 6), -1):
                code = lines[j].split(";")[0].strip()
                mm = re.fullmatch(r"ld a, \$([0-9a-f]{2})", code)
                if mm:
                    out.setdefault(int(mm.group(1), 16) & 0xFE, set()).add(int(m.group(1) or 0) + 1)
                    break
                if re.match(r"(call|jp|jr|ret|ld a,|\.)", code):
                    break
    return out


def sfx_count(rom):
    sb, st = hints.SOUND["sfx_table"]
    a, n = st, 0
    while True:
        o = sb * 0x4000 + a - 0x4000
        p = rom[o] | rom[o + 1] << 8
        if not st <= p < 0x8000:
            return n
        n += 1
        a += 2


def export_sfx(rom, outdir, rate):
    chans = sfx_channels()
    rows = []
    for i in range(sfx_count(rom)):
        sid = 2 * i
        used = sorted(chans.get(sid, ()))
        ch = used[0] if used else 2
        m = Machine(rom)
        m.init()
        init = m.writes
        m.play_song(0)
        m.queue_sfx(ch - 1, sid | 1)
        frames = []
        slot_active = m.wram[4]
        for f in range(int(10 * FPS)):
            w = m.frame()
            if f == 0:
                w = init + w
            frames.append((w, 0, 0, 0))
            if f > 1 and not slot_active[0x39 + 0x100 * (ch - 1)]:
                break
        L, R = play(frames, list(range(len(frames))), rate, tail_s=0.3)
        name = "sfx_%02x" % sid
        write_wav(os.path.join(outdir, name + ".wav"), L, R, rate)
        rows.append([name, "sfx", "$%02x" % sid, "", "", "", "%.2f" % (len(L) / rate),
                     "channel %d%s" % (ch, "" if used else " (guess: no use found)")])
    return rows


def main():
    global FLAC
    a = sys.argv[1:]
    FLAC = "--flac" in a
    rate = int(a[a.index("--rate") + 1]) if "--rate" in a else 48000
    do_songs = "--sfx" not in a or "--songs" in a
    do_sfx = "--songs" not in a or "--sfx" in a
    rom = open(os.path.join(ROOT, "baserom.gbc"), "rb").read()
    out = os.path.join(ROOT, "audio")
    rows = [["file", "kind", "id", "how it ends", "loop_start_s", "loop_length_s", "length_s", "note"]]
    if do_songs:
        os.makedirs(os.path.join(out, "music"), exist_ok=True)
        for n in range(hints.SOUND["songs"]):
            r = export_song(rom, n, os.path.join(out, "music"), rate)
            rows.append(r)
            print(" ".join(str(x) for x in r))
    if do_sfx:
        os.makedirs(os.path.join(out, "sfx"), exist_ok=True)
        rs = export_sfx(rom, os.path.join(out, "sfx"), rate)
        rows += rs
        print("%d sound effects (%d on a guessed channel)" % (len(rs), sum("guess" in r[-1] for r in rs)))
    with open(os.path.join(out, "index.csv"), "w", newline="") as fh:
        csv.writer(fh).writerows(rows)


if __name__ == "__main__":
    main()
