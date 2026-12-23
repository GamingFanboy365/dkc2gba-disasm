"""Shared helpers for the DKC2 GBA tools."""
import hashlib
import os
import struct

ROM_BASE = 0x08000000

# sha1 -> (short id, description)
KNOWN_ROMS = {
    "b0a4d59447c8d7c321bea4dc7253b0f581129ede": ("us", "Donkey Kong Country 2 (USA)            B2DE"),
    "2243e9b8c299744e351bdd9e28bc2212f0840782": ("eu", "Donkey Kong Country 2 (Europe, 5 lang) B2DP"),
    "cd2a45c2af945d5861684060f087db44024dfe59": ("jp", "Super Donkey Kong 2 (Japan)            B2DJ"),
}

VERSIONS = ("us", "eu", "jp")

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def baserom_path(ver):
    return os.path.join(REPO_ROOT, "baserom_%s.gba" % ver)


def load(ver_or_path):
    """Load a ROM by version id ('us'/'eu'/'jp') or by file path."""
    path = ver_or_path
    if ver_or_path in VERSIONS:
        path = baserom_path(ver_or_path)
    with open(path, "rb") as f:
        return f.read()


def identify(data):
    return KNOWN_ROMS.get(hashlib.sha1(data).hexdigest())


def u16(d, off):
    return struct.unpack_from("<H", d, off)[0]


def u32(d, off):
    return struct.unpack_from("<I", d, off)[0]


def cstr(d, off):
    end = d.find(b"\0", off)
    return d[off:end].decode("latin1")


def is_rom_ptr(v):
    return ROM_BASE <= v < ROM_BASE + 0x1000000
