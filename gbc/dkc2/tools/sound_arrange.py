"""How the songs of DKC2 (GBA) are arranged for the Game Boy's four channels.

Only choices are kept here: what kind of sound each GBA instrument is, how it
is played on a Game Boy channel, and, song by song, what to do differently from
the automatic rules of sound_convert.py. The notes come from the ROM.
"""

# ---------------------------------------------------------------- instruments
# program: (role, semitones, sound)
#   role       lead, pad, pluck, bass: pitched parts, in this order of
#              importance for the melody channel (see ROLE_WEIGHT)
#              drum: played on the noise channel with the kit piece `sound`
#              fx: atmosphere (creaking, birds, wind): left out
#   semitones  how far the sample sounds from the key that plays it, measured
#              from the samples (many are stored an octave off)
#   sound      key of PULSE_SOUNDS or, for drums, of DRUMS
PROGRAMS = {
    0: ("lead", 0, "horn"), 1: ("pad", 0, "strings"), 2: ("bass", -12, "low"), 3: ("pluck", 0, "bell"),
    4: ("pluck", 12, "bell"), 5: ("lead", 0, "voice"), 7: ("bass", 0, "low"), 8: ("lead", 0, "brass"),
    9: ("lead", 0, "whistle"), 10: ("bass", 0, "low"), 11: ("lead", 0, "brass"), 12: ("pad", 0, "strings"),
    13: ("bass", 12, "low"), 14: ("lead", 0, "whistle"), 15: ("lead", 0, "reed"), 16: ("pluck", 0, "harp"),
    17: ("lead", 0, "whistle"), 18: ("drum", 0, "kick"), 19: ("drum", 0, "shaker"), 21: ("drum", 0, "bigdrum"),
    22: ("pluck", 0, "mallet"), 23: ("pluck", 12, "stab"), 24: ("pluck", 12, "stab"), 26: ("pad", 0, "strings"),
    27: ("fx", 0, ""), 28: ("fx", 0, ""), 30: ("fx", 0, ""), 31: ("fx", 0, ""), 32: ("fx", 0, ""),
    33: ("fx", 0, ""), 34: ("fx", 0, ""), 35: ("fx", 0, ""), 36: ("fx", 0, ""), 37: ("lead", 0, "reed"),
    38: ("bass", -12, "bass"), 39: ("pluck", 0, "piano"), 40: ("pluck", 0, "banjo"), 41: ("lead", 0, "brass"),
    42: ("lead", 0, "whistle"), 43: ("pad", 12, "voice"), 44: ("drum", 0, "tom"), 45: ("drum", 0, "tom"),
    46: ("fx", 0, ""), 47: ("fx", 0, ""), 48: ("fx", 0, ""), 49: ("pluck", 7, "mallet"), 50: ("lead", 0, "reed"),
    51: ("pluck", 12, "banjo"), 52: ("pluck", 12, "mallet"), 53: ("pad", 0, "strings"), 54: ("pad", 12, "voice"),
    55: ("pluck", 12, "mallet"), 56: ("pluck", 12, "banjo"), 57: ("pluck", 12, "banjo"), 58: ("fx", 0, ""),
    59: ("pluck", 0, "stab"), 60: ("pluck", 12, "stab"), 61: ("drum", 0, "clave"), 62: ("fx", 0, ""),
    63: ("lead", 0, "organ"), 64: ("fx", 0, ""), 65: ("pluck", 0, "guitar"), 66: ("pluck", -12, "synth"),
    67: ("pluck", 0, "synth"), 68: ("pluck", 0, "synth"), 69: ("pluck", 0, "synth"), 70: ("pluck", 0, "synth"),
    71: ("pluck", 0, "synth"), 72: ("bass", -12, "bass"), 73: ("lead", 0, "lead"), 74: ("pad", 0, "strings"),
    75: ("fx", 0, ""), 76: ("lead", 0, "whistle"), 77: ("pad", 0, "strings"), 78: ("drum", 0, "bongo"),
    79: ("drum", 0, "clave"), 80: ("drum", 0, "clave"), 81: ("pluck", 0, "bell"), 82: ("pad", 0, "strings"),
    83: ("lead", 0, "organ"), 99: ("pad", -12, "voice"), 100: ("lead", 0, "strings"), 101: ("pluck", 7, "mallet"),
    102: ("drum", 0, "tom"), 104: ("fx", 0, ""), 105: ("pluck", -12, "synth"),
}
# 84-98 are one synthesizer sound with the filter at fifteen positions
for _p in range(84, 99):
    PROGRAMS[_p] = ("lead", -12, "lead")

ROLE_WEIGHT = {"lead": 1.0, "pluck": 0.75, "pad": 0.55, "bass": 0.8}

# keys of the drum kit (program 127)
DRUMKIT = {
    24: "bigdrum", 25: "roll", 26: "lowtom", 28: "kick", 29: "snare", 30: "snare", 31: "clap", 32: "snare",
    33: "clap", 35: "hat", 36: "openhat", 39: "tamb", 40: "tick", 41: "openhat", 42: "lowtom", 43: "shaker",
    54: "clave", 60: "bongo", 61: "conga", 62: "clap", 63: "conga",
}

# ---------------------------------------------------------------- the channels
# sound: (duty 0-3, envelope step for short notes, for long notes, vibrato)
# Envelope step n: the volume falls by one every n/64 s; 0 holds the note.
PULSE_SOUNDS = {
    "horn": (2, 7, 0, True), "strings": (2, 7, 0, True), "voice": (2, 7, 0, True), "brass": (1, 7, 0, True),
    "whistle": (2, 7, 0, True), "reed": (1, 5, 7, True), "organ": (1, 7, 0, True), "lead": (1, 7, 0, True),
    "bell": (2, 3, 4, False), "harp": (1, 2, 4, False), "mallet": (2, 2, 3, False), "stab": (1, 2, 3, False),
    "piano": (1, 3, 5, False), "banjo": (0, 2, 3, False), "guitar": (1, 3, 5, False), "synth": (0, 3, 5, False),
    "bass": (2, 3, 5, False), "low": (2, 4, 7, False),
}
# the wave channel: number of the wave pattern in WavePatterns
WAVE_SOUNDS = {"bass": 2, "low": 0, "horn": 0, "strings": 0, "voice": 0, "whistle": 0}
WAVE_DEFAULT = 0

# kit piece: (entry of NoiseNotes, volume 1-15, envelope step, importance)
DRUMS = {
    "kick": (74, 11, 1, 9), "bigdrum": (75, 11, 3, 8), "lowtom": (73, 9, 1, 7), "tom": (73, 8, 2, 6),
    "snare": (69, 9, 1, 8), "clap": (81, 7, 1, 6), "roll": (69, 6, 4, 5), "hat": (64, 4, 1, 2),
    "tick": (64, 3, 1, 1), "openhat": (65, 4, 3, 3), "tamb": (66, 4, 1, 3), "shaker": (67, 4, 1, 2),
    "clave": (82, 6, 1, 4), "bongo": (83, 7, 1, 5), "conga": (84, 7, 1, 5),
}
# NoiseNotes entries that the DKC2 build adds after the original 17 (63-79):
# the NR43 values of entries 80-87
NOISE_EXTRA = [0x22, 0x31, 0x2A, 0x3B, 0x4B, 0x5C, 0x41, 0x52]

# ---------------------------------------------------------------- the songs
# number: (name for constants, {options})
#   grid     driver ticks to a quarter note (otherwise the best that fits)
#   tracks   {GBA track: options}:
#            ch      channels it may use, in order: "1", "2", "3"
#            w       multiplies its importance; 0 leaves it out
#            shift   semitones
#            sound   key of PULSE_SOUNDS instead of the program's own
#            voices  how many notes of a chord may get a channel of their own
#   echo     False: no added echo on pulse 2
#   vol      loudest volume of pulse 1, pulse 2
SONGS = {
    0: ("KRoolReturns", {}),
    1: ("CrocodileIsle", {}),
    2: ("KlompsRomp", {}),
    3: ("JibJig", {}),
    4: ("LockjawsSaga", {}),
    5: ("SwankySwing", {}),
    6: ("SnakeyShanty", {}),
    7: ("BayouBoogie", {}),
    8: ("SchoolhouseHarmony", {}),
    9: ("CrankysConga", {}),
    10: ("FunkyMainMonkey", {}),
    11: ("ForestInterlude", {}),
    12: ("FlightOfTheZinger", {}),
    13: ("DixieGuitar", {}),
    14: ("DiddyBoomBox", {}),
    15: ("ExpressoRacing", {}),
    16: ("TokenTango", {}),
    17: ("SteelDrumRhumba", {}),
    18: ("BonusLose", {}),
    19: ("BonusWin", {}),
    20: ("DixieDefeated", {}),
    21: ("DiddyDefeated", {}),
    22: ("IntroStory", {}),
    23: ("Krockship", {}),
    24: ("BossBossaNova", {}),
    25: ("KannonsKlaim", {}),
    26: ("HotHeadBop", {}),
    27: ("StickerbrushSymphony", {}),
    28: ("RunRambiRun", {}),
    29: ("LostWorldAnthem", {}),
    30: ("BadBirdRag", {}),
    31: ("DiscoTrain", {}),
    32: ("KrooksMarch", {}),
    33: ("KlubbasReveille", {}),
    34: ("HauntedChase", {}),
    35: ("SnowboundLand", {}),
    36: ("PrimalRave", {}),
    37: ("CrocodileCacophony", {}),
    38: ("DKRescued", {}),
    39: ("KRool2", {}),
    40: ("GameOver", {}),
    41: ("LevelComplete", {}),
    42: ("ExpressoVictory", {}),
    43: ("ExpressoFail", {}),
    44: ("FunkyMissionComplete", {}),
    45: ("FunkyMissionFail", {}),
    46: ("FunkysFlights", {}),
}
