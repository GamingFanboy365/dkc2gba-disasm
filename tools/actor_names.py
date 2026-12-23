#!/usr/bin/env python3
"""Identified actor classes (US numbering, shared by EU and JP) and the callback names that follow from them.

Every class record names a sprite bank (+4), so most identifications come from rendering that bank
(tools/anims.py) and checking the rooms the class is placed in (tools/actors.py --by-class) against the game's own
cast list (text ids 3-49). Classes that are not in CLASSES are not identified yet.

  actor_names.py <ver>            list classes: id, name, bank, callbacks
  actor_names.py <ver> --apply    add the callback names to symbols/<ver>.sym
"""
import collections
import sys

from common import ROM_BASE, load, u32
from actors import CLASS_REC, class_table

CLASSES = {
    1: "PlayerKong", 2: "PartnerKong", 3: "EntryMarker",
    14: "StarBarrel", 15: "TntBarrel", 16: "BonusBarrel", 17: "DkBarrel17", 18: "DkBarrel18", 19: "Barrel",
    20: "Crate", 21: "ReturnBarrel", 22: "Rambi", 23: "Rattly", 24: "Enguarde", 25: "Squawks", 26: "Squawks",
    27: "Squitter", 28: "RoomWarp28", 29: "RoomWarp29", 30: "WarpBarrel", 31: "BananaBunchPickup",
    32: "BananaBunchCollected", 33: "Banana", 34: "BarrelCannon", 35: "AutoFireBarrel", 38: "ArrowBarrel",
    39: "RotatableBarrel", 40: "SmokePuff", 41: "Hook", 42: "Cannonball", 43: "KrowEggProp", 44: "WaterArea",
    45: "TreasureChest", 61: "AnimalCrate", 62: "SquitterWeb", 63: "SquitterWebPlatform", 64: "SquawksEgg",
    65: "NoAnimalSign", 66: "NoAnimalSignPrize", 67: "AnimalBarrel", 68: "InvincibilityBarrel",
    69: "PlayerExtraHitbox", 70: "DixieBarrel", 71: "DiddyBarrel", 72: "Cattail", 73: "KongCannon", 74: "GhostRope",
    79: "ExitRoomWarp", 80: "SteerableBarrel", 81: "WindZone", 82: "WindUpdraft", 83: "Glimmer", 84: "BananaBunch",
    85: "Kremkoin", 86: "BananaCoin", 87: "DkCoin", 88: "GoldenFeather", 95: "LevelTarget", 96: "Neek", 97: "Neek",
    98: "Klobber", 99: "Klobber", 100: "Klobber", 101: "Kaboom", 102: "Klomp", 103: "Klomp",
    104: "ClickClack", 105: "ClickClack", 106: "Kruncha", 107: "Kruncha", 108: "Klampon", 109: "Klampon",
    110: "Spiny", 111: "Spiny", 112: "Klinger", 118: "Krockhead", 119: "Krockhead", 120: "Krockhead",
    122: "Flotsam", 123: "Flotsam", 124: "Lockjaw124", 125: "Lockjaw", 132: "PuftupSpine", 133: "Kaboing",
    134: "Kaboing", 135: "Shuri", 136: "Shuri", 137: "Shuri", 138: "Shuri", 139: "MiniNecky", 140: "CatO9Tails",
    141: "Kutlass", 142: "Kutlass", 143: "Krook", 144: "Krook", 145: "KrookHook", 146: "KingZingChase",
    147: "Screech", 149: "Kannon", 150: "KannonBall", 151: "KannonBarrel", 152: "Kloak",
    161: "RollingTire", 162: "RollingTireSpawner", 163: "HotAirBalloon", 164: "SteamJet", 167: "Clapper",
    168: "MessageScroll", 169: "PhotoCamera", 172: "BonusStar", 177: "HauntedHallGate", 178: "TargetTerrorGate",
    179: "TickBarrel", 180: "TargetLight", 181: "Kackle", 182: "PlusBarrel", 183: "MinusBarrel", 189: "StartLight",
    192: "Klank", 197: "KerozeneHead", 198: "KerozeneHand", 199: "KerozeneFlame", 200: "KerozeneKleever",
    201: "KerozeneFireball", 202: "StrongholdStatue", 203: "Krow", 204: "KrowEgg", 205: "Kleever",
    206: "KleeverFireball", 207: "BossHook", 210: "Kudgel", 211: "KRool", 212: "KingZing", 213: "KreepyKrow",
    215: "IntroDonkeyKong", 216: "IntroFunky", 217: "IntroKRool", 218: "IntroKannon", 219: "IntroKaboing",
    220: "IntroKrook", 221: "IntroFlyingKrock", 223: "IntroKlinger", 224: "NpcCranky", 225: "CapturedDonkeyKong",
    226: "NpcFunky", 228: "IntroKutlass", 229: "CutsceneEnguarde", 230: "IntroRadio", 231: "EndingFlyingKrock",
    232: "EndingDiddy", 233: "EndingDixie", 234: "EndingDonkeyKong", 235: "EndingBiplane", 236: "EndingCranky",
    237: "EndingKRool", 238: "EndingShip", 239: "EndingCannonball", 240: "EndingKRoolIsland",
    241: "NpcSwanky", 242: "NpcCandy", 243: "NpcWrinkly", 251: "CrankyStand", 252: "NpcKlubba", 253: "KlubbaBarrel",
    254: "DecorPirateFlag", 255: "DecorLavaBubbles", 256: "DecorHoneyGrub", 257: "DecorHoneyDrip",
    258: "DecorTorch", 259: "DecorFlame", 260: "DecorKroctreeSpray",
    272: "MapZinger", 273: "MapBat", 274: "FlightsBiplane", 275: "FlightsFlag", 287: "FlightsItem",
    288: "FlightsArrow", 289: "FlightsBarrel", 290: "FlightsKloak", 291: "FlightsNpc291", 292: "FlightsCarrier",
    293: "FlightsZinger", 294: "FlightsFlitter", 303: "WorldMapKong", 306: "Expresso", 308: "RaceFeather",
}
CLASSES.update({i: "ExtraLifeBalloon" for i in range(4, 10)})
CLASSES.update({i: "KongLetter" for i in range(10, 14)})
CLASSES.update({i: "BreakableWall" for i in (47, 48, 57, 58, 59, 60, 76, 77, 78)})
CLASSES.update({i: "DarkCover" for i in (49, 50, 51, 52, 53, 54, 55, 56)})
CLASSES.update({i: "Zinger" for i in range(89, 95)})
CLASSES.update({i: "Flitter" for i in range(113, 118)})
CLASSES.update({i: "Puftup" for i in range(126, 132)})
CLASSES.update({i: "KloakThrown" for i in range(153, 161)})
CLASSES.update({i: "SkullCart" for i in (174, 175, 176, 193, 194, 195, 196)})
CLASSES.update({i: "SkullCartB" for i in (184, 185, 186)})
CLASSES.update({i: "CrankyTrophy" for i in range(244, 251)})
CLASSES.update({i: "AmbientFish" for i in (261, 262, 263)})
CLASSES.update({i: "AmbientCritter" for i in (264, 265, 266, 267, 268)})
CLASSES.update({i: "AmbientFlyer" for i in (269, 270)})
CLASSES[271] = "PathCritter"
CLASSES.update({i: "KRoolShot%d" % i for i in range(314, 326)})
CLASSES.update({i: "KRoolGas%d" % i for i in (326, 327, 328)})
CB = ((0x0C, "Init"), (0x10, "Update"), (0x14, "Destroy"))


def callbacks(d):
    """{function address: name} for the identified classes. Classes sharing a callback must share the base name;
    different callbacks of the same kind under one base name get the class number appended."""
    ct, n = class_table(d)
    users = collections.defaultdict(set)
    for i in range(n):
        for off, kind in CB:
            f = u32(d, ct + i * CLASS_REC + off) & ~1
            if f:
                users[f].add((i, kind))
    want = {}
    for f, us in users.items():
        bases = {CLASSES.get(i) for i, _ in us}
        kinds = {k for _, k in us}
        if len(bases) == 1 and len(kinds) == 1 and None not in bases:
            want[f] = (bases.pop(), kinds.pop(), min(i for i, _ in us), sorted(i for i, _ in us))
    per = collections.Counter((b, k) for b, k, _, _ in want.values())
    return {f: (b + "_" + k + ("" if per[b, k] == 1 else str(i)), ids) for f, (b, k, i, ids) in want.items()}


def main():
    ver = sys.argv[1]
    d = load(ver)
    cbs = callbacks(d)
    if "--apply" in sys.argv:
        from symbols import read_syms, write_syms
        syms = {a: (n, c) for a, n, c in read_syms(ver)}
        for f, (name, ids) in cbs.items():
            for a in [a for a, (n, _) in syms.items() if n == name]:
                del syms[a]
            syms[ROM_BASE + f - ROM_BASE] = (name, "actor class %s" % ", ".join(map(str, ids)))
        write_syms(ver, [(a, n, c) for a, (n, c) in syms.items()],
                   "# %s symbols. Format: <address> <name> [; comment]\n" % ver)
        print("%s: %d callbacks of %d identified classes named" % (ver, len(cbs), len(CLASSES)))
        return
    ct, n = class_table(d)
    print("# gActorClasses @ 0x%08X, %d classes; id, name, sprite bank, init, update, destroy" % (ROM_BASE + ct, n))
    for i in range(n):
        r = [u32(d, ct + i * CLASS_REC + 4 * k) for k in range(7)]
        print("%3d  %-22s %4s  %08X %08X %08X" % (i, CLASSES.get(i, "?"), "-" if r[1] == 0xFFFF else r[1],
                                                 r[3] & ~1, r[4] & ~1, r[5] & ~1))


if __name__ == "__main__":
    main()

# Named from the init/update/destroy code rather than from sprites or placements.
CLASSES.update({
    0: "PlainActor",
    36: "BreakableWall36",
    37: "BreakableWall37",
    46: "TreasureItem",
    75: "Marker75",
    121: "KrockheadBarrel",
    148: "RoomDebris",
    165: "CastleFloor",
    166: "CastleFloorStop",
    170: "BonusStarSpawner",
    171: "BonusStarSpawner",
    173: "ScreechPhoto",
    187: "SkullCartB187",
    188: "SkullCartBarrel",
    190: "CartObstacle",
    191: "CartObstacle",
    208: "KleeverPart",
    209: "KleeverShard",
    214: "KreepyKrowPiece",
    222: "IntroRope",
    227: "IntroFrame227",
    276: "FlightsHook",
    277: "FlightsBullet",
    278: "FlightsBouncer",
    279: "FlightsHomingShot",
    280: "FlightsBomb",
    281: "FlightsShot281",
    282: "FlightsShot282",
    283: "FlightsGoal",
    284: "FlightsCargo",
    285: "FlightsRing",
    286: "FlightsRing",
    295: "FlightsTarget295",
    297: "FlightsEnemy297",
    298: "FlightsEnemy297",
    299: "FlightsBubbler",
    300: "FlightsFuelBubble",
    301: "FlightsEnemy301",
    302: "FlightsEnemy301",
    304: "MapMarker",
    305: "MapFlyer",
    307: "RaceBoost",
    309: "RaceItem309",
    310: "RaceItem310",
    311: "ChallengeTarget",
    312: "ChallengeWalker",
    313: "ChallengeBug313",
    329: "KRoolPart329",
    330: "KRoolDrop",
    331: "KRoolSparks",
    332: "KingZingPart332",
    333: "KingZingStinger",
    334: "KingZingEscort",
    335: "KreepyKrowEgg",
    336: "ParadeActor",
    337: "KrowGhost",
})
