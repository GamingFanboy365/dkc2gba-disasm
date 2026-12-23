#!/usr/bin/env python3
"""Room table and actor placements as JSON: rooms/NNN.json with every field of the 100-byte record and every actor."""
import json
import os

from actor_names import CLASSES
from actors import actor_lists
from common import load, u16
from levels import BG_BLOCKS, REC_SIZE, find_table, room_name

KIND = "levels"


def extract(ver, outdir, log):
    d, _, _, lists = actor_lists(ver)
    s, e = find_table(d)
    placed = {i: ents for i, _, ents in lists}
    os.makedirs(os.path.join(outdir, "rooms"), exist_ok=True)
    idx, total = {}, 0
    for i in range((e - s) // REC_SIZE):
        r = s + i * REC_SIZE
        f = lambda o: None if u16(d, r + o) == 0xFFFF else u16(d, r + o)
        ents = placed.get(i) or []
        total += len(ents)
        room = {"room": i, "name": room_name(d, i), "palette": f(8), "object_list": f(0xA), "actor_list": f(0xC),
                "map_data": f(0xE), "streaming_mode": u16(d, r + 0x10),
                "layers": [dict(zip(("metatiles", "tiles", "map", "flags"), (f(BG_BLOCKS + 20 * k + 2 * j) for j in range(4))))
                           for k in range(4)],
                "actors": [{"class": c, "name": CLASSES.get(c), "flags": fl,
                            "fields": [u16(x, k) for k in range(4, len(x) - 1, 2)]} for c, fl, x in ents]}
        json.dump(room, open(os.path.join(outdir, "rooms", "%03d.json" % i), "w"), indent=1, ensure_ascii=False)
        idx[i] = room["name"]
    json.dump(idx, open(os.path.join(outdir, "index.json"), "w"), indent=1, ensure_ascii=False)
    return {"rooms": len(idx), "actors": total}
