"""Run the game's own sound driver (bank 0, InitSound/PlaySong/UpdateSound)
in tools/gbcpu.py and log what it writes to the sound registers, frame by
frame. Used by tools/soundexport.py. Not part of the build."""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gbcpu import CPU  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def symbols():
    out = {}
    for ln in open(os.path.join(ROOT, "dkc.sym")):
        m = re.match(r"([0-9a-f]{2}):([0-9a-f]{4}) (\S+)", ln)
        if m:
            out[m.group(3)] = int(m.group(2), 16)
    for ln in open(os.path.join(ROOT, "include", "ram.inc")):
        m = re.match(r"DEF (\w+)\s+EQU \$([0-9a-f]+)", ln)
        if m:
            out.setdefault(m.group(1), int(m.group(2), 16))
    return out


class Machine:
    """Bank-switched ROM, WRAM (8 banks), SRAM and I/O; logs writes to
    $FF10-$FF3F into self.writes as (register, value)."""

    def __init__(self, rom):
        self.rom = rom
        self.bank = 1
        self.wram = [bytearray(0x1000) for _ in range(8)]
        self.wram0 = bytearray(0x1000)
        self.sram = bytearray(0x2000)
        self.io = bytearray(0x100)
        self.svbk = 1
        self.writes = []
        self.cpu = CPU(self.read, self.write)
        self.sym = symbols()

    def read(self, a):
        if a < 0x4000:
            return self.rom[a]
        if a < 0x8000:
            return self.rom[self.bank * 0x4000 + a - 0x4000]
        if 0xA000 <= a < 0xC000:
            return self.sram[a - 0xA000]
        if 0xC000 <= a < 0xD000:
            return self.wram0[a - 0xC000]
        if 0xD000 <= a < 0xE000:
            return self.wram[self.svbk][a - 0xD000]
        if a >= 0xFF00:
            if a == 0xFF70:
                return self.svbk
            return self.io[a - 0xFF00]
        return 0xFF

    def write(self, a, v):
        if 0x2000 <= a < 0x3000:
            self.bank = (self.bank & 0x100) | v
        elif 0x3000 <= a < 0x4000:
            self.bank = (self.bank & 0xFF) | (v & 1) << 8
        elif 0xA000 <= a < 0xC000:
            self.sram[a - 0xA000] = v
        elif 0xC000 <= a < 0xD000:
            self.wram0[a - 0xC000] = v
        elif 0xD000 <= a < 0xE000:
            self.wram[self.svbk][a - 0xD000] = v
        elif a >= 0xFF00:
            if a == 0xFF70:
                self.svbk = (v & 7) or 1
            if 0xFF10 <= a < 0xFF40:
                self.writes.append((a & 0xFF, v))
            self.io[a - 0xFF00] = v

    # ---------------------------------------------------------- the driver
    def init(self):
        self.cpu.call(self.sym["InitSound"])

    def play_song(self, n):
        self.wram0[self.sym["wSong"] - 0xC000] = 0xFF
        self.cpu.a = n
        self.cpu.call(self.sym["PlaySong"])

    def queue_sfx(self, slot, sfx):
        self.wram0[self.sym["wSFXQueue"] - 0xC000 + slot] = sfx

    def frame(self):
        """One frame: UpdateSound. Returns the register writes it made."""
        self.writes = []
        self.cpu.call(self.sym["UpdateSound"])
        return self.writes

    def music_playing(self):
        return any(self.wram[4][0x1F + 0x100 * k] for k in range(4))

    def state(self):
        """Everything the driver keeps, to spot when a song repeats."""
        w = self.sym
        return bytes(self.wram[4][:0x400]) + bytes(self.wram0[w["wMusicTempoCounter"] - 0xC000:w["wSong"] - 0xC000 + 1])
