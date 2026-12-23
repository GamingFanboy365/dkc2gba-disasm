#!/usr/bin/env python3
"""Object fields: follow which object each register points to and name the field that each load or store touches.

symbols/structs.txt declares the objects (see its header). This module walks the Thumb code of a Disasm (gen_asm.py)
function by function, passes object types through arguments, return values, globals and fields until nothing changes,
and gives a note such as "Actor.state" for each access. gen_asm.py prints the notes as comments.

  fields.py <ver>                 how many accesses are typed and named, by object
  fields.py check                 look for mistakes in structs.txt
  fields.py <ver> use <Object>    every field used in an object, with the functions that use it
"""
import bisect
import collections
import fnmatch
import os
import re
import sys

from common import REPO_ROOT, ROM_BASE, u16, u32

STRUCTS = os.path.join(REPO_ROOT, "symbols", "structs.txt")
REGN = {"r%d" % i: i for i in range(16)}
REGN.update(sb=9, sl=10, fp=11, ip=12, sp=13, lr=14, pc=15)
SIZES = {"u8": 1, "s8": 1, "u16": 2, "s16": 2, "u32": 4, "s32": 4, "ptr": 4, "fn": 4}
MEMORY = ((0x02000000, 0x02040000, "EWRAM"), (0x05000000, 0x05000200, "BG_PALETTE"), (0x05000200, 0x05000400, "OBJ_PALETTE"),
          (0x06000000, 0x06010000, "VRAM"), (0x06010000, 0x06018000, "OBJ_VRAM"), (0x07000000, 0x07000400, "OAM"))
# Hardware registers that are only reached by counting from another one, so symbols/ has no entry for them
REGISTERS = {0x04000000: "REG_DISPCNT", 0x04000004: "REG_DISPSTAT", 0x04000012: "REG_BG0VOFS", 0x04000016: "REG_BG1VOFS",
             0x0400001A: "REG_BG2VOFS", 0x0400001E: "REG_BG3VOFS", 0x04000044: "REG_WIN0V", 0x04000046: "REG_WIN1V",
             0x040000A4: "REG_FIFO_B", 0x0400010C: "REG_TM3CNT_L"}
LOADS = {"ldr": 4, "ldrh": 2, "ldrb": 1, "ldrsh": 2, "ldrsb": 1}
STORES = {"str": 4, "strh": 2, "strb": 1}


def M(key, scale=1, plus=0):
    """An unknown number, times scale, plus a constant."""
    return ("m", key, scale, plus)


class Field:
    __slots__ = ("off", "name", "type", "count", "size", "note")

    def __init__(self, off, name, typ, count, size, note):
        self.off, self.name, self.type, self.count, self.size, self.note = off, name, typ, count, size, note


class Structs:
    def __init__(self, path=STRUCTS, ver=None):
        self.structs = {}      # name -> {"size": n, "fields": {off: Field}, "note": s}
        self.vars = {}         # symbol -> type ("Actor*", "GameState", "ActorClass[]")
        self.funcs = {}        # function -> (list of argument types or None, return type or None)
        self.allocs = {}       # function -> what each of its allocations holds, in code order ("-" = not said)
        self.inside = []       # (function pattern, (object, field), type): what the field holds in those functions
        self.locals = {}       # (function, stack offset) -> object kept on its stack
        self.args = []         # (function pattern, number, name) of arguments, also those on the stack
        self.tags = {}         # actor tag -> data struct
        self.owner = {}        # actor tag alias: function prefix -> tag
        cur = None
        pend = []
        moves = []
        extra = []                                     # fields only some versions have
        for ln, line in enumerate(open(path), 1):
            line, _, note = line.rstrip("\n").partition(";")
            note = note.strip()
            w = line.split()
            if not w or w[0].startswith("#"):
                continue
            if w[0] == "struct":
                cur = {"size": int(w[2], 16) if len(w) > 2 else 0, "fields": {}, "note": note}
                self.structs[w[1]] = cur
            elif w[0] == "var":
                self.vars[w[1]] = w[2]
            elif w[0] == "func":
                m = re.match(r"func ([\w*?]+)\((.*?)\)(?:\s*(\S+))?\s*$", " ".join(w))
                args = [a.strip() for a in m[2].split(",")] if m[2] else []
                self.funcs[m[1]] = ([a.split(":", 1)[1] if ":" in a and not a.startswith("Actor:") else
                                     None if a and not a.endswith("*") else a or None for a in args], m[3],
                                    [None if a.startswith("Actor:") or ":" not in a and a.endswith("*") else
                                     a.split(":", 1)[0] or None for a in args])
            elif w[0] == "in":
                self.inside.append((w[1], tuple(w[2].split(".")), w[3]))
            elif w[0] == "local":
                self.locals[(w[1], -int(w[2].lstrip("-"), 16))] = w[3]
            elif w[0] == "alloc":
                self.allocs[w[1]] = w[2:]
            elif w[0] == "actor":
                self.tags[w[1]] = w[2]
                for p in w[3:]:
                    self.owner[p] = w[1]
            elif w[0] == "shift":
                if ver in w[1].split(","):
                    moves.append((w[2], int(w[3], 16), int(w[4], 16)))
            elif w[0] == "args":
                for x in w[2:]:
                    n, _, name = x.partition("=")
                    self.args.append((w[1], int(n), name))
            elif w[0] == "extra":
                if ver in w[1].split(","):
                    extra.append((self.structs[w[2]], int(w[3], 16), w[4], w[5], note, ln))
            elif re.match(r"^\+[0-9A-Fa-f]+$", w[0]):
                pend.append((cur, int(w[0], 16), w[1], w[2] if len(w) > 2 else "u32", note, ln))
            else:
                raise SystemExit("%s:%d: cannot read %r" % (path, ln, line))
        for cur, off, name, typ, note, ln in pend:
            m = re.match(r"(.*?)\[(\d+|0x[0-9A-Fa-f]+)\]$", typ)
            count = int(m[2], 0) if m else 1
            base = m[1] if m else typ
            cur["fields"][off] = Field(off, name, base, count, self.size_of(base) * count, note)
        for t in {t for t, _, _ in moves}:             # this version's layout, from the USA one
            st = self.structs[t]
            mv = sorted((a, n) for x, a, n in moves if x == t)
            for f in st["fields"].values():
                f.off += next((n for a, n in reversed(mv) if f.off >= a), 0)
            st["fields"] = {f.off: f for f in st["fields"].values()}
            st["size"] += mv[-1][1]
        for cur, off, name, typ, note, ln in extra:
            cur["fields"][off] = Field(off, name, typ, 1, self.size_of(typ), note)

    def size_of(self, t):
        if t.startswith("each:"):
            return 4
        if t.endswith("*"):
            return 4
        if t in SIZES:
            return SIZES[t]
        return self.structs[t]["size"]

    def field_at(self, T, off):
        """(path, Field, offset inside the field) for the declared field that covers T+off, or None."""
        s = self.structs.get(T)
        if not s:
            return None
        f = s["fields"].get(off)
        if f is None:
            for o in sorted(s["fields"]):
                g = s["fields"][o]
                if o <= off < o + g.size:
                    f = g
        if f is None:
            return None
        return f


def base_of(T):
    return T.split(":")[0]


class Analysis:
    def __init__(self, g, structs=None):
        self.g = g
        self.S = structs or Structs(ver=g.ver)
        self.name = {}
        for o in g.funcs:
            self.name[o] = g.label_name(o)
        self.byname = {n: o for o, n in self.name.items()}
        self.gaddr = {n: a for a, n in g.data_syms.items()}
        self.param = {}                        # (func, reg) -> value or "top"
        self.ret = {}                          # func -> value or "top"
        self.ftype = {}                        # (T, off) -> type name of the pointer kept there, or "top"
        self.slotargs = {}                     # callback slot (T, off) -> {reg: value}
        self.slotfns = collections.defaultdict(set)
        self.gtype = {}                        # global address -> pointer type
        self.auto = {}                         # structs found by allocation: name -> size
        self.alloc = {}                        # allocation site -> struct name
        self.deps = collections.defaultdict(set)
        self.objs = []                         # (start, end, T, stride) objects at fixed addresses
        self.notes = {}
        self.uses = collections.Counter()
        self.locals = {}                       # (function, stack offset) -> object kept on the stack there
        self.org = {}                          # where an unknown value came from, by its key
        self.base = {}                         # access -> the address value it used
        self.pre = {}
        for o, (size, mode, mn, ops) in g.insn.items():
            if mode == "t":
                self.pre[o] = self.parse(o, size, mn, ops)
        # functions that use a callee-saved register without saving it: they continue their caller's work
        self.noframe = set()
        for o in g.funcs:
            at, n = o, 0
            while at in self.pre and n < 12 and self.pre[at][0] not in ("push", "bl", "bx", "pop"):
                p = self.pre[at]
                if p[0] in ("ld", "st") and 4 <= p[3] <= 11 or p[0] == "op" and any(
                        x[0] == "r" and 4 <= x[1] <= 11 for x in p[2][1:]):
                    self.noframe.add(o)
                    break
                at += g.insn[at][0]
                n += 1
        self.setup()

    # ------------------------------------------------------------ declarations
    def setup(self):
        S = self.S
        for n, t in S.vars.items():
            a = self.gaddr.get(n)
            if a is None:
                continue
            if t.endswith("*"):
                self.gtype[a] = t[:-1]
            else:
                b = t.split("[")[0]
                m = re.search(r"\[(\d+|0x[0-9A-Fa-f]+)\]", t)
                size = S.size_of(b)
                n = int(m[1], 0) if m else (1 if not t.endswith("[]") else 4096)
                self.objs.append((a, a + size * n, b, size))
        self.objs.sort()
        self.obj_at_cache = {}
        self.fixed = set()
        self.argname = {}                      # (function, reg) -> name of the argument
        decl = {}
        for n in sorted(S.funcs, key=lambda n: ("*" not in n and "?" not in n, len(n))):    # exact names win
            if "*" in n or "?" in n:
                for f in fnmatch.filter(self.byname, n):
                    decl[f] = S.funcs[n]
            else:
                decl[n] = S.funcs[n]
        for n, (args, ret, names) in decl.items():
            o = self.byname.get(n)
            if o is None:
                continue
            for r, (t, x) in enumerate(zip(args, names)):
                if x and r < 4:
                    self.argname[(o, r)] = x
                if t and t.endswith("*") and t[:-1] not in SIZES and r < 4:
                    b, _, k = t[:-1].partition("+")        # "X+8*": a pointer to the memory after an 8 byte header
                    self.param[(o, r)] = ("p", b, int(k or "0", 16))
                    self.fixed.add((o, r))
            if ret and ret.endswith("*") and ret[:-1] not in SIZES:
                self.ret[o] = ("p", ret[:-1], 0)
                self.fixed.add(("ret", o))
        for pat, r, x in S.args:
            for f in fnmatch.filter(self.byname, pat):
                self.argname[(self.byname[f], r)] = x
        self.inside = collections.defaultdict(list)
        for pat, key, t in S.inside:
            self.inside[key].append((pat, t))
        for (n, off), t in S.locals.items():
            if n in self.byname:
                self.locals.setdefault(self.byname[n], {})[off] = t
        callee = {self.byname.get(n) for n in ("AllocA", "HeapAlloc", "AllocB", "AllocLargest")}
        for n, ts in S.allocs.items():
            o = self.byname.get(n)
            if o is None:
                continue
            end = min((x for x in self.g.funcs if x > o), default=1 << 30)
            sites = [a for a in sorted(self.pre) if o <= a < end and self.pre[a][0] == "bl" and self.pre[a][1] in callee]
            for a, t in zip(sites, ts):
                if t != "-":
                    self.alloc[a] = t
        self.actor_tags()

    def actor_tags(self):
        """Give each actor class a tag (classes that share a callback share a tag) and type its callbacks."""
        ct = self.gaddr.get("gActorClasses")
        if ct is None:
            return
        d = self.g.d
        up = {}

        def find(x):
            while up.setdefault(x, x) != x:
                x = up[x]
            return x
        rows = []
        for i in range(338):
            r = ct - ROM_BASE + 0x1C * i
            fns = [(u32(d, r + k) & ~1) - ROM_BASE for k in (0xC, 0x10, 0x14) if u32(d, r + k)]
            fns = [f for f in fns if f in self.name]
            rows.append((i, fns))
        # callbacks used by many families (shared destroy stubs) do not join families
        fam = collections.defaultdict(set)
        for i, fns in rows:
            for f in fns:
                fam[f].add(tuple(sorted({self.prefix(self.name[x]) for x in fns})))
        for i, fns in rows:
            own = [f for f in fns if len(fam[f]) < 4]
            for f in own[1:]:
                up[find(own[0])] = find(f)
        groups = collections.defaultdict(set)
        cls = collections.defaultdict(list)
        for i, fns in rows:
            own = [f for f in fns if len(fam[f]) < 4]
            if own:
                groups[find(own[0])] |= set(own)
                cls[find(own[0])].append(i)
        self.tagfns = {}
        self.classtag = {}
        for r, fns in groups.items():
            pf = collections.Counter(self.prefix(self.name[f]) for f in fns)
            tag = next((self.S.owner[p] for p in pf if p in self.S.owner), None) or \
                sorted(pf.items(), key=lambda z: (-z[1], len(z[0]), z[0]))[0][0]
            self.tagfns[tag] = fns
            for c in cls[r]:
                self.classtag[c] = tag
            for f in fns:
                if (f, 0) not in self.fixed:
                    self.param[(f, 0)] = ("p", "Actor:" + tag, 0)
                    self.fixed.add((f, 0))
        for i, fns in rows:
            for f in fns:
                if (f, 0) not in self.fixed:
                    self.param[(f, 0)] = ("p", "Actor", 0)
                    self.fixed.add((f, 0))
        self.tagprefix = {}
        for tag, fns in self.tagfns.items():
            self.tagprefix.setdefault(tag, tag)
            for f in fns:
                self.tagprefix.setdefault(self.prefix(self.name[f]), tag)
        self.tagprefix.update(self.S.owner)
        for tag, st in self.S.tags.items():
            self.ftype[("Actor:" + tag, 0x7C)] = st
        for o, nm in self.name.items():                    # a state belongs to the kind it is named after
            tag = self.tagprefix.get(self.prefix(nm))
            if "_State" in nm and tag and (o, 0) not in self.fixed:
                self.param[(o, 0)] = ("p", "Actor:" + tag, 0)
                self.fixed.add((o, 0))
                self.slotfns[("Actor:" + tag, 0x20)].add(o)

    @staticmethod
    def prefix(n):
        return n.split("_")[0]

    # ------------------------------------------------------------ instructions
    @staticmethod
    def parse(o, size, mn, ops):
        R = REGN
        if mn in LOADS or mn in STORES:
            m = re.match(r"(\w+), \[(\w+)(?:, (?:#(\w+)|(\w+)))?\]$", ops)
            k = "ld" if mn in LOADS else "st"
            w = (LOADS if k == "ld" else STORES)[mn]
            return (k, w, R[m[1]], R[m[2]], int(m[3], 0) if m[3] else 0, R[m[4]] if m[4] else None)
        a = [x.strip() for x in ops.split(",")] if ops else []
        if mn in ("push", "pop"):
            regs = []
            for x in re.findall(r"\w+", ops):
                regs.append(R[x])
            return (mn, sorted(regs))
        if mn in ("ldm", "stm", "ldmia", "stmia"):
            m = re.match(r"(\w+)!?, \{(.*)\}", ops)
            return ("ldm" if mn[0] == "l" else "stm", R[m[1]], [R[x.strip()] for x in m[2].split(",")])
        if mn == "bl":
            return ("bl", (int(ops.strip("#"), 0) & ~1) - ROM_BASE)
        if mn == "bx":
            return ("bx", R[ops])
        if mn == "b" or (mn[0] == "b" and mn not in ("bics", "bl", "bx")):
            return ("b" if mn == "b" else "bc", (int(ops.strip("#"), 0) & ~1) - ROM_BASE)
        if mn in ("cmp", "cmn", "tst", "nop", "swi", "svc", "bkpt", "udf"):
            return ("swi",) if mn in ("swi", "svc") else ("nop",)
        if mn in ("mov", "movs", "lsls", "lsrs", "asrs", "adds", "subs", "add", "sub", "muls", "rsbs", "ands", "orrs",
                  "eors", "bics", "mvns", "adcs", "sbcs", "rors", "adr", "negs"):
            v = []
            for x in a:
                v.append(("#", int(x[1:], 0)) if x.startswith("#") else ("r", R[x]))
            if len(v) == 2 and mn not in ("mov", "movs", "mvns", "adr"):
                v = [v[0], v[0], v[1]]
            return ("op", mn.rstrip("s") if mn not in ("lsls", "lsrs", "asrs") else mn[:3], v)
        return ("nop",)

    # ------------------------------------------------------------ values
    def obj_at(self, v):
        """(T, offset, stride) of the fixed object at address v."""
        if v in self.obj_at_cache:
            return self.obj_at_cache[v]
        r = None
        for a, e, t, n in self.objs:
            if a <= v < e:
                r = (t, (v - a) % n if n else 0, n)
        self.obj_at_cache[v] = r
        return r

    def norm(self, T, off):
        """Step into embedded arrays of objects, and wrap an offset that walked past an element."""
        b = base_of(T)
        s = self.S.structs.get(b)
        if s:
            n = s["size"]
            if n and off >= n and T in self.S.structs:
                off %= n
            f = self.S.field_at(b, off)
            if f and f.count > 1 and f.type in self.S.structs:
                return self.norm(f.type, (off - f.off) % self.S.size_of(f.type))
        return ("p", T, off)

    def arg(self, v):
        """A pointer to an embedded object becomes a pointer to that object when it is passed on."""
        if v and v[0] == "p" and v[2]:
            f = self.S.field_at(base_of(v[1]), v[2])
            if f and f.type in self.S.structs and f.off == v[2]:
                return ("p", f.type, 0)
        if v and v[0] == "c":
            o = self.obj_at(v[1])
            if o and o[1] == 0:
                return ("p", o[0], 0)
        return v

    def fnset(self, v):
        """The callbacks a value can be, or None."""
        if v and v[0] == "F":
            return v[1]
        f = self.callback(v) if v and v != "top" else None
        return None if f is None else frozenset([f])

    def join(self, a, b):
        """Least common value of two known values; "top" when they do not agree."""
        if a is None:
            return b
        if a == b:
            return a
        fa, fb = self.fnset(a), self.fnset(b)
        if fa and fb:
            return ("F", fa | fb)
        if a == "top" or b == "top":
            return "top"
        if a[0] == "p" and b[0] == "p" and a[2] == b[2] and base_of(a[1]) == base_of(b[1]) and base_of(a[1]) == "Actor":
            return ("p", "Actor", a[2])
        if a[0] in "px" and b[0] in "px" and base_of(a[1]) == base_of(b[1]):
            f = self.S.field_at(base_of(a[1]), min(a[2], b[2]))
            if f and f.count > 1 and f.type not in self.S.structs and max(a[2], b[2]) <= f.off + f.size:
                return ("x", a[1], f.off, 1)
        return "top"

    def index(self, T, off, scale):
        """An address inside T that depends on an unknown index."""
        b = base_of(T)
        n = self.S.size_of(b) if b in self.S.structs else self.auto.get(b, 0)
        if n and scale and scale % n == 0:
            return self.norm(T, off % n)
        f = self.S.field_at(b, off) if off >= 0 else None
        if f and f.type in self.S.structs and (scale == 1 or scale % self.S.size_of(f.type) == 0):
            return self.norm(T, off)
        return ("x", T, off, scale)

    def add(self, a, b, at, rd):
        if a[0] == "c" and b[0] == "c":
            return ("c", (a[1] + b[1]) & 0xFFFFFFFF)
        if b == ("c", 0):
            return a
        for x, y in ((a, b), (b, a)):
            k = None
            if y[0] == "c":
                k = y[1] if y[1] < 0x80000000 else y[1] - 0x100000000
            if x[0] == "p" and k is not None:
                if 0 <= x[2] + k < 0x20000:
                    return self.norm(x[1], x[2] + k)
                return M((at, rd))
            if x[0] == "s" and k is not None:
                return ("s", x[1] + k)
            if x[0] == "s" and y[0] == "m":
                o = self.local(self.cur_fn, x[1] + y[3])
                if o:
                    return self.index(o[0], o[1], y[2])
            if x[0] == "p" and y[0] == "m" and y[1] and y[1][0] == "spawn" and x[1] == "Actor" and y[2] == 0x9C:
                return ("p", y[1][2], x[2] + y[3])         # gActors + index of an actor of a known class
            if x[0] == "p" and y[0] == "m":
                return self.index(x[1], x[2] + y[3], y[2])
            if x[0] == "c" and y[0] == "m" and 0x02000000 <= x[1] <= 0xF0000000:
                o = self.obj_at(x[1])
                if o:
                    if o[2] and y[2] % o[2] == 0:
                        return self.norm(o[0], (o[1] + y[3]) % o[2])
                    return self.index(o[0], o[1] + y[3], y[2])
                return ("t", x[1])
            if x[0] == "x" and k is not None and abs(k) < 0x2000:
                return self.index(x[1], x[2] + k, x[3])
            if x[0] == "m" and k is not None and abs(k) < 0x02000000:
                return ("m", x[1], x[2], x[3] + k)
        if a[0] == "m" and b[0] == "m" and a[1] == b[1]:
            return ("m", a[1], a[2] + b[2], a[3] + b[3])
        self.org[(at, rd)] = ("sum", a, b)
        return M((at, rd))

    # ------------------------------------------------------------ one function
    def merge(self, old, new, blk):
        out = {}
        changed = False
        for r in old:
            a, b = old[r], new.get(r)
            if b is None:
                changed = True
                continue
            if a == b:
                out[r] = a
                continue
            phi = M(("phi", blk, r))
            if a == phi:
                out[r] = a
                self.org.setdefault(phi[1], ("phi", set()))[1].add(b)
                continue
            j = self.join(a, b) if a[0] in "pxFc" and b[0] in "pxFc" else "top"
            if j == "top" and a[0] == "p" and b == ("c", 0):
                j = a
            elif j == "top" and b[0] == "p" and a == ("c", 0):
                j = b
            out[r] = phi if j == "top" else j
            if j == "top":
                self.org.setdefault(phi[1], ("phi", set()))[1].update((a, b))
            if out[r] != a:
                changed = True
        return out, changed

    def get(self, key, table, fn):
        self.deps[(id(table), key)].add(fn)
        v = table.get(key)
        return None if v == "top" else v

    def put(self, key, table, v, lim=None):
        if v is None or v == "top":
            v = "top"
        old = table.get(key)
        new = self.join(old, v) if old is not None else v
        if new != old:
            table[key] = new
            self.dirty |= self.deps.get((id(table), key), set())

    def field_ptr(self, T, off, fn):
        """Pointer type kept in T+off."""
        b = base_of(T)
        f = self.S.field_at(b, off)
        if f and (b, f.name) in self.inside:
            for pat, t in self.inside[(b, f.name)]:
                if fnmatch.fnmatchcase(self.name[fn], pat):
                    return t[:-1]
        if f and f.type.startswith("each:"):               # what it points at depends on the code that uses it
            t = f.type[5:] + ":" + self.prefix(self.name[fn])
            return self.S.tags.get(t, t.replace(":", "_"))
        if f and f.type.endswith("*"):
            t = f.type[:-1]
            return t if t in self.S.structs or t.split(":")[0] in self.S.structs else None
        if f and f.type in self.S.structs and f.count == 1:
            return self.field_ptr(f.type, off - f.off, fn)
        v = self.get((T, off), self.ftype, fn)
        if v is None and T != b:
            v = self.get((b, off), self.ftype, fn)
        return v

    def run_func(self, fn, record=False):
        g, pre = self.g, self.pre
        self.cur_fn = fn
        st0 = {}
        for r in range(15):
            st0[r] = M(("in", r))
        for r in range(4) if fn not in self.noframe else range(12):
            v = self.get((fn, r), self.param, fn)
            if v:
                st0[r] = v
        st0[13] = ("s", 0)
        states = {fn: st0}
        work = [fn]
        rounds = collections.Counter()
        while work:
            blk = work.pop()
            rounds[blk] += 1
            if rounds[blk] > 60:
                continue
            st = dict(states[blk])
            at = blk
            while True:
                ins = pre.get(at)
                if ins is None:
                    break
                size = g.insn[at][0]
                nxt = at + size
                succ, fall = self.step(fn, at, ins, st, record)
                for t in succ:
                    if t in states:
                        m, ch = self.merge(states[t], st, t)
                        if ch:
                            states[t] = m
                            if t not in work:
                                work.append(t)
                    else:
                        states[t] = dict(st)
                        work.append(t)
                if not fall:
                    break
                at = nxt
                if at in g.labels or at in states:
                    if at in g.funcs and at != fn:
                        break
                    if at in states:
                        m, ch = self.merge(states[at], st, at)
                        if ch:
                            states[at] = m
                            if at not in work:
                                work.append(at)
                    else:
                        states[at] = dict(st)
                        work.append(at)
                    break
        return states

    def local(self, fn, off):
        """(object, offset in it) for a place on the stack of `fn`, or None."""
        for b, t in self.locals.get(fn, {}).items():
            if t and b <= off < b + (self.S.structs[t]["size"] or 4):
                return t, off - b
        return None

    def add_local(self, fn, off, t):
        d = self.locals.setdefault(fn, {})
        if off < 0 and t in self.S.structs and off not in d:
            d[off] = t
            self.dirty.add(fn)
        elif d.get(off, t) != t and d[off]:
            d[off] = None                                  # two kinds of object take turns there
            self.dirty.add(fn)

    def note(self, at, fn, T, off, w, k):
        self.notes[at] = (T, off, w, k)
        self.where[at] = fn

    def step(self, fn, at, ins, st, record):
        k = ins[0]
        g = self.g
        if k == "ld":
            _, w, rd, rn, imm, rm = ins
            if rn == 15:
                lit = ((at + 4) & ~3) + imm
                st[rd] = ("c", u32(g.d, lit))
                return (), True
            b = st.get(rn, M((at, rn)))
            b = self.add(b, st[rm], at, 99) if rm is not None else (self.add(b, ("c", imm), at, 99) if imm else b)
            st[rd] = self.load(fn, at, b, w, rd, record)
            return (), True
        if k == "st":
            _, w, rd, rn, imm, rm = ins
            b = st.get(rn, M((at, rn)))
            b = self.add(b, st[rm], at, 99) if rm is not None else (self.add(b, ("c", imm), at, 99) if imm else b)
            self.store(fn, at, b, w, st.get(rd), st, record)
            return (), True
        if k == "op":
            self.alu(fn, at, ins[1], ins[2], st)
            if ins[2][0] == ("r", 15):
                v = st.pop(15, None)
                if ins[1] == "mov" and v and v[0] == "j":
                    return self.table(v[1]), False
                return (), False
            return (), True
        if k == "push":
            sp = st[13]
            n = sp[1] - 4 * len(ins[1])
            for i, r in enumerate(ins[1]):
                if r != 14:
                    st[("s", n + 4 * i)] = st[r]
            st[13] = ("s", n)
            return (), True
        if k == "pop":
            n = st[13][1]
            for i, r in enumerate(ins[1]):
                v = st.get(("s", n + 4 * i), M((at, r)))
                if r == 15:
                    self.leave(fn, st)
                    return (), False
                st[r] = v if r >= 4 else M((at, r))
            st[13] = ("s", n + 4 * len(ins[1]))
            return (), True
        if k == "ldm":
            b = st[ins[1]]
            for r in ins[2]:
                st[r] = self.load(fn, at, b, 4, r, record and r == ins[2][0])
                b = self.add(b, ("c", 4), at, 98)
            if ins[1] not in ins[2]:
                st[ins[1]] = b
            return (), True
        if k == "stm":
            b = st[ins[1]]
            for r in ins[2]:
                self.store(fn, at, b, 4, st.get(r), st, record and r == ins[2][0])
                b = self.add(b, ("c", 4), at, 98)
            st[ins[1]] = b
            return (), True
        if k == "b":
            if ins[1] in g.funcs and ins[1] != fn:
                self.call(fn, at, ins[1], st)
                self.leave(fn, st)
                return (), False
            return (ins[1],), False
        if k == "bc":
            return (ins[1],), True
        if k == "bl":
            if ins[1] in g.local_syms or (ins[1] not in g.funcs):
                return ((ins[1],) if ins[1] in self.pre else ()), False
            self.call(fn, at, ins[1], st)
            return (), True
        if k == "bx":
            self.leave(fn, st)
            return (), False
        if k == "swi":
            for r in (0, 1, 3):
                st[r] = M((at, r))
        return (), True

    def leave(self, fn, st):
        v = st.get(0)
        if ("ret", fn) in self.fixed:
            if v and v[0] == "a" and v[1] not in self.alloc:
                self.alloc[v[1]] = self.ret[fn][1]
                self.dirty.add(fn)
            return
        v = self.arg(st.get(0))
        if v == ("c", 0) or (v and v[0] == "c" and v[1] == 0xFFFFFFFF):
            return
        self.put(fn, self.ret, v if v and v[0] == "p" else "top")

    def table(self, a):
        o = a - ROM_BASE
        out = []
        while self.g.words.get(o, ("",))[0] == "table":
            t = (self.g.words[o][1] & ~1) - ROM_BASE
            out.append(t)
            o += 4
            if o in self.g.insn or o in out:
                break
        return tuple(dict.fromkeys(t for t in out if t in self.pre))

    def alu(self, fn, at, op, v, st):
        rd = v[0][1]
        fresh = M((at, rd))

        def val(x):
            return ("c", x[1] & 0xFFFFFFFF) if x[0] == "#" else st.get(x[1], M((at, x[1])))
        if op == "mov":
            r = val(v[1])
        elif op == "add":
            r = self.add(val(v[1]), val(v[2]), at, rd)
        elif op == "sub":
            a, b = val(v[1]), val(v[2])
            if b[0] == "c":
                r = self.add(a, ("c", -b[1] & 0xFFFFFFFF), at, rd)
            elif a[0] == "m" and b[0] == "m" and a[1] == b[1]:
                r = ("m", a[1], a[2] - b[2], a[3] - b[3])
            else:
                self.org[(at, rd)] = ("sum", a, M(("neg", at)))
                r = fresh
        elif op == "lsl":
            a, b = val(v[1]), val(v[2])
            if b[0] == "c" and b[1] < 32:
                if a[0] == "c":
                    r = ("c", (a[1] << b[1]) & 0xFFFFFFFF)
                elif a[0] == "m" and b[1] < 16:
                    r = ("m", a[1], a[2] << b[1], a[3] << b[1])
                else:
                    r = fresh
            else:
                r = fresh
        elif op == "mul":
            a, b = val(v[1]), val(v[2])
            if a[0] == "c" and b[0] == "c":
                r = ("c", a[1] * b[1] & 0xFFFFFFFF)
            elif a[0] == "m" and b[0] == "c" and b[1] < 0x10000:
                r = ("m", a[1], a[2] * b[1], a[3] * b[1])
            elif b[0] == "m" and a[0] == "c" and a[1] < 0x10000:
                r = ("m", b[1], b[2] * a[1], b[3] * a[1])
            else:
                r = fresh
        elif op in ("rsb", "neg"):
            a = val(v[1])
            r = ("c", -a[1] & 0xFFFFFFFF) if a[0] == "c" else fresh
        else:
            a, b = val(v[1]), val(v[2]) if len(v) > 2 else None
            r = fresh
            if op in ("lsr", "asr") and a[0] == "m" and b and b[0] == "c" and a[2] == 1 << (b[1] & 31):
                r = M(a[1], 1, a[3] >> b[1])               # sign or zero extension
            if a[0] == "c" and b and b[0] == "c":
                x, y = a[1], b[1]
                z = {"lsr": x >> (y & 31), "and": x & y, "orr": x | y, "eor": x ^ y, "bic": x & ~y}.get(op)
                if z is not None:
                    r = ("c", z & 0xFFFFFFFF)
        st[rd] = r

    def callback(self, v):
        if v and v[0] == "c" and v[1] & 1:
            t = (v[1] & ~1) - ROM_BASE
            if t in self.g.funcs:
                return t
        return None

    def load(self, fn, at, b, w, rd, record):
        fresh = M((at, rd))
        self.org[(at, rd)] = ("ld", w, b)
        if record:
            self.base[at] = b
            self.fn_at[at] = fn
        if b[0] == "s":
            o = self.local(fn, b[1])
            if o:
                _, T, off = self.norm(*o)
                if record:
                    self.note(at, fn, T, off, w, "ld")
                t = self.field_ptr(T, off, fn) if w == 4 else None
                if t:
                    return ("p", t, 0)
            return self.stack_get(b, fresh, w)
        if b[0] == "c":
            a = b[1]
            if w == 4 and a in self.gtype:
                return ("p", self.gtype[a], 0)
            o = self.obj_at(a)
            if o:
                b = self.norm(o[0], o[1])
            elif a >> 24 == 3 and w == 4:
                t = self.get(("g", a), self.ftype, fn)
                return ("p", t, 0) if t else fresh
            else:
                return fresh
        if b[0] == "t":
            return ("j", b[1]) if w == 4 else fresh
        if b[0] in ("p", "x"):
            if record:
                self.note(at, fn, b[1], b[2], w, "ld" if b[0] == "p" else "ldx")
            if w == 4:
                t = self.field_ptr(b[1], b[2], fn)
                if t:
                    return ("p", t, 0)
                return M(("fld", b[1], b[2], at))
        return fresh

    def stack_get(self, b, fresh, w):
        v = self.state.get(b)
        return v if v is not None and w == 4 else fresh

    def alloc_name(self, site):
        return self.alloc.get(site)

    def store(self, fn, at, b, w, v, st, record):
        if record:
            self.base[at] = b
            self.fn_at[at] = fn
        if b[0] == "s":
            if w == 4 and v is not None:
                st[b] = v
            o = self.local(fn, b[1])
            if o and record:
                _, T, off = self.norm(*o)
                self.note(at, fn, T, off, w, "st")
            return
        key = None
        if b[0] == "c":
            o = self.obj_at(b[1])
            if o:
                b = self.norm(o[0], o[1])
            elif b[1] in self.gtype and v and v[0] == "a" and v[1] not in self.alloc:
                self.alloc[v[1]] = self.gtype[b[1]]
                self.dirty.add(fn)
            elif b[1] >> 24 == 3 and w == 4 and b[1] not in self.gtype:
                key = ("g", b[1])
        if b[0] in ("p", "x"):
            if record:
                self.note(at, fn, b[1], b[2], w, "st" if b[0] == "p" else "stx")
            key = (b[1], b[2])
        if key is None or w != 4 or v is None:
            return
        fs = self.fnset(v)
        if fs and key[0] != "g":
            if not fs <= self.slotfns[key]:
                self.slotfns[key] |= fs
                self.slot_types(key)
            return
        if v[0] == "a":                                    # fresh allocation: name the object after where it is kept
            site = v[1]
            if site not in self.alloc:
                if key[0] == "g" or b[0] == "p":
                    nm = self.pointer_name(key, fn)
                    if nm:
                        self.alloc[site] = nm
                        if nm not in self.S.structs:
                            self.auto[nm] = max(self.auto.get(nm, 0), v[2] or 0)
                        self.dirty.add(fn)
                        self.put_ftype(key, nm)
            return
        v = self.arg(v)
        if v[0] == "p" and v[2] == 0:
            self.put_ftype(key, v[1])
        elif v == ("c", 0) or v[0] == "c" and v[1] == 0xFFFFFFFF:
            pass
        elif key in self.ftype and v[0] == "p":
            self.put_ftype(key, "top")

    def put_ftype(self, key, t):
        if key[0] != "g":
            f = self.S.field_at(base_of(key[0]), key[1])
            if f and (f.type.endswith("*") or f.type.startswith("each:")):
                return
        old = self.ftype.get(key)
        if old == t or old == "top":
            return
        new = t
        if old is not None:
            new = "Actor" if base_of(old) == base_of(t) == "Actor" else "top"
            if new == old:
                return
        self.ftype[key] = new
        self.dirty |= self.deps.get((id(self.ftype), key), set())

    def pointer_name(self, key, fn):
        """Object name for memory whose pointer is first kept at `key`."""
        if key[0] == "g":
            n = self.g.data_syms.get(key[1])
            return n[1:] if n and n.startswith("g") else None
        T, off = key
        if T.startswith("Actor:") and off == 0x7C:
            return self.S.tags.get(T[6:]) or T[6:] + "Data"
        f = self.S.field_at(base_of(T), off)
        if f and f.type.startswith("each:"):
            return self.field_ptr(T, off, fn)
        if f and f.type.endswith("*"):
            return f.type[:-1]
        if T == "Actor":
            return None
        return "%s_%X" % (T.replace("Actor:", ""), off)

    def slot_types(self, key):
        args = self.slotargs.get(key, {})
        for f in self.slotfns[key]:
            if base_of(key[0]) == "Actor" and (f, 0) not in self.fixed:
                self.put((f, 0), self.param, ("p", key[0], 0))
            for r, v in args.items():
                if (f, r) not in self.fixed and not (r == 0 and base_of(key[0]) == "Actor"):
                    self.put((f, r), self.param, v)

    def call(self, fn, at, t, st):
        n = self.name.get(t, "")
        m = re.match(r"CallViaR(\d+)$", n)
        args = [self.arg(st.get(r)) for r in range(4)]
        ret = None
        if m:
            s = st.get(int(m[1]))
            if s and s[0] == "m" and s[1] and s[1][0] == "fld":
                key = s[1][1:3]
                cur = self.slotargs.setdefault(key, {})
                for r in range(3):
                    if r == int(m[1]):
                        continue
                    v = args[r] if args[r] and args[r][0] == "p" else None
                    if v and cur.get(r) != "top":
                        new = self.join(cur.get(r), v)
                        if new != cur.get(r):
                            cur[r] = new
                            self.slot_types(key)
            f = self.callback(s)
            if f is not None:
                t = f
        if not m or t != self.byname.get(n):
            for r in range(4):
                if (t, r) in self.fixed:
                    v = args[r]
                    d = self.param[(t, r)]
                    if v and v[0] == "s" and d[0] == "p" and d[2] == 0:
                        self.add_local(fn, v[1], base_of(d[1]))
                    if v and v[0] == "a" and v[1] not in self.alloc and d[0] == "p" and d[2] == 0 and base_of(d[1]) != "Actor" \
                            and v[2] in (0, self.S.structs.get(d[1], {"size": 0})["size"]):
                        self.alloc[v[1]] = d[1]
                        self.dirty.add(fn)
                    continue
                v = args[r]
                if v and (v[0] == "p" or self.fnset(v)):
                    self.put((t, r), self.param, v)
                elif v and v[0] == "a":
                    pass
                elif v and v[0] == "m" and v[1] and v[1][0] == "in":
                    pass                                   # not known here: may just not be an argument
                elif (t, r) in self.param and v and v != ("c", 0):
                    pass
            if n in ("AllocA", "HeapAlloc", "AllocB", "AllocLargest"):
                if at in self.alloc:
                    ret = ("p", self.alloc[at], 0)
                    if self.alloc[at] in self.auto and args[0] and args[0][0] == "c":
                        self.auto[self.alloc[at]] = max(self.auto[self.alloc[at]], args[0][1])
                else:
                    ret = ("a", at, args[0][1] if args[0] and args[0][0] == "c" else 0)
            elif n in ("Actor_Spawn", "Actor_FindByClass") and args[0] and args[0][0] == "c" and args[0][1] in self.classtag:
                tag = "Actor:" + self.classtag[args[0][1]]
                ret = ("p", tag, 0) if n == "Actor_FindByClass" else M(("spawn", at, tag))
            else:
                ret = self.get(t, self.ret, fn)
        if t in self.noframe:                              # code that shares the caller's registers
            for r in range(4, 12):
                v = st.get(r)
                if v and v[0] == "p":
                    self.put((t, r), self.param, v)
        for r in (0, 1, 2, 3, 12):
            st[r] = M((at, r))
        self.org[(at, 0)] = ("call", t)
        if ret:
            st[0] = ret

    # ------------------------------------------------------------ whole program
    def run(self):
        g = self.g
        self.where = {}
        self.fn_at = {}
        self.roots = {}
        self.guessed = False
        order = sorted(o for o in g.funcs if o in self.pre)
        todo = set(order)
        n = 0
        while todo and n < 40:
            n += 1
            self.dirty = set()
            for fn in order:
                if fn in todo:
                    self.exec(fn, False)
            todo = self.dirty & set(order)
            if not todo and not self.guessed:              # fill in what no visible code gives
                self.guessed = True
                for tag in self.tagfns:                    # data that nothing visible allocates
                    if ("Actor:" + tag, 0x7C) not in self.ftype:
                        self.put_ftype(("Actor:" + tag, 0x7C), self.S.tags.get(tag, tag + "Data"))
                        self.auto.setdefault(tag + "Data", 0)
                for fn in order:                           # states get the actor and its data
                    v = self.param.get((fn, 0))
                    if "_State" in self.name[fn] and (fn, 1) not in self.param and v and v[0] == "p":
                        t = self.ftype.get((v[1], 0x7C))
                        if v[1].startswith("Actor:") and t and t != "top":
                            self.param[(fn, 1)] = ("p", t, 0)
                            todo.add(fn)
                todo |= self.dirty & set(order)
        self.rounds = n
        self.dirty = set()
        for fn in order:
            self.exec(fn, True)
        return self

    def exec(self, fn, record):
        self.state = None
        self.run_func_wrapped(fn, record)

    def run_func_wrapped(self, fn, record):
        step = self.step

        def s(fn, at, ins, st, record):
            self.state = st
            return step(fn, at, ins, st, record)
        self.step = s
        try:
            self.run_func(fn, record)
        finally:
            del self.step

    # ------------------------------------------------------------ where a pointer came from
    def root(self, v):
        """Trace an address back to what it was made from: (root, offset, indexed), or None.

        Roots: ("arg", n), ("ret", function), ("global", address), ("field", object, offset), ("table", address),
        ("stack", offset), ("load", root, offset): the pointer found there. "indexed": an unknown index is added too.
        """
        if v is None:
            return None
        if v[0] == "s":
            return ("stack", v[1]), 0, False
        if v[0] in "px":
            return ("obj", v[1]), v[2], v[0] == "x"
        if v[0] == "t":
            return ("table", v[1]), 0, True
        if v[0] == "j":
            return ("global", v[1]), 0, False
        if v[0] == "a":
            return ("ret", "alloc", v[1]), 0, False
        if v[0] == "c":
            return (("table", v[1]), 0, False) if 0x02000000 <= v[1] < 0x0A000000 else None
        if v[0] != "m" or v[2] != 1 or v[1] is None:
            return None
        k = v[1]
        if k not in self.roots:
            self.roots[k] = None                           # met again inside itself: a loop adds nothing new
            self.roots[k] = self.key_root(k)
        r = self.roots[k]
        return r and (r[0], r[1] + v[3], r[2])

    LIKELY = {"obj": 0, "table": 0, "stack": 0, "global": 1, "ret": 1, "field": 1, "arg": 2, "load": 3, "either": 4}

    def key_root(self, k):
        if k[0] == "in":
            return ("arg", k[1]), 0, False
        if k[0] == "fld":
            return ("field", k[1], k[2]), 0, False
        if k[0] == "spawn":
            return ("ret", "Actor_Spawn"), 0, False
        o = self.org.get(k)
        if o is None:
            return None
        if o[0] == "ld":
            if o[1] != 4:
                return None
            if o[2][0] == "c":
                return ("global", o[2][1]), 0, False
            b = self.root(o[2])
            if b and b[0][0] == "table":
                return ("global", b[0][1]), 0, False
            return (("load", b[0], b[1]), 0, False) if b else None
        if o[0] == "call":
            return ("ret", self.name.get(o[1], "?")), 0, False
        if o[0] == "sum":                                  # of two unknowns, the pointer is the likelier one
            c = sorted(((x, y) for x, y in zip(map(self.root, o[1:]), (o[2], o[1])) if x),
                       key=lambda z: self.LIKELY[z[0][0][0]])
            if not c:
                return None
            (r, off, _), y = c[0]
            return r, off + (y[1] if y[0] == "c" else y[3] if y[0] == "m" and -0x8000 < y[3] < 0x8000 else 0), y[0] != "c"
        seen, todo, vals, loop = {k}, [k], [], False       # the values that meet here, through other meeting points
        while todo:
            for z in self.org.get(todo.pop(), ("", ()))[1]:
                if z[0] == "m" and z[1] and z[1][0] == "phi":
                    loop |= z[3] != 0
                    if z[1] not in seen:
                        seen.add(z[1])
                        todo.append(z[1])
                else:
                    vals.append(z)
        got = [x for x in map(self.root, vals) if x]
        names = {x[0] for x in got}
        if len(names) > 1:
            return ("either",) + tuple(sorted(names, key=str)), 0, True
        offs = {x[1] for x in got}
        return (got[0][0], min(offs), loop or len(offs) > 1 or any(x[2] for x in got)) if got else None

    # ------------------------------------------------------------ names
    def describe(self, T, off, w):
        """'Object.field' for a declared field (nested objects are followed), or None."""
        b = base_of(T)
        f = self.S.field_at(b, off)
        if f is None:
            return None
        inner = off - f.off
        es = self.S.size_of(f.type)
        if f.type in self.S.structs:
            sub = self.describe(f.type, inner % es, w)
            return "%s.%s%s" % (b, f.name, "." + sub.split(".", 1)[1] if sub else ("" if not inner else "+0x%X" % inner))
        if f.count > 1:
            i = inner // es
            return "%s.%s%s" % (b, f.name, "[%d]" % i if inner else "[]" if False else "[0]")
        return "%s.%s%s" % (b, f.name, "" if not inner else "+%d" % inner)

    def comment(self, at):
        n = self.notes.get(at)
        if not n:
            return None
        T, off, w, k = n
        d = self.describe(T, off, w)
        if d and k.endswith("x"):
            d = re.sub(r"\[0\]$", "[i]", d)
        return d

    def variable(self, a):
        """Name of the variable, table or register at address `a`: "gName", "gName+0x4"; None if there is none near."""
        n = self.g.data_syms.get(a)
        if n or a in REGISTERS:
            return n or REGISTERS[a]
        if 0x05000000 <= a < 0x08000000 or a >> 24 == 2:   # the hardware's own memory
            for lo, hi, t in MEMORY:
                if lo <= a < hi:
                    return t + ("+0x%X" % (a - lo) if a > lo else "")
        if ROM_BASE <= a and self.g.words.get(a - ROM_BASE, ("",))[0] == "table":
            return "_%08X" % a                             # a jump table
        if not hasattr(self, "gsorted"):
            self.gsorted = sorted(self.g.data_syms)
        i = bisect.bisect_right(self.gsorted, a) - 1
        b = self.gsorted[i] if i >= 0 else 0
        if a >> 24 == b >> 24 and a - b < (0x400 if a >> 24 >= 8 else 0x800 if a >> 24 == 3 else 4):
            return "%s+0x%X" % (self.g.data_syms[b], a - b)
        if ROM_BASE <= a:
            return "_%08X" % a
        return None

    def origin(self, r, fn):
        """(text, is it a pointer) for a root: what the address was made from."""
        k = r[0]
        if k == "arg":
            return self.argname.get((fn, r[1])) or ("arg%d" % r[1] if r[1] < 4 else "r%d" % r[1]), True
        if k == "ret":
            return ("AllocA()" if r[1] == "alloc" else r[1] + "()"), True
        if k == "global":
            n = self.variable(r[1])
            return (n, True) if n else None
        if k == "table":
            n = self.variable(r[1])
            return (n, False) if n else None
        if k == "field":
            return self.describe(r[1], r[2], 4) or "%s+0x%X" % (base_of(r[1]), r[2]), True
        if k == "obj":
            return base_of(r[1]), False
        if k == "stack":
            n = 4 + r[1] // 4
            return "local_%X" % -r[1] if r[1] < 0 else self.argname.get((fn, n)) or "arg%d" % n, False
        if k == "load":
            if r[1][0] == "stack":
                off = r[1][1] + r[2]
                if off >= 0:
                    return self.argname.get((fn, 4 + off // 4)) or "arg%d" % (4 + off // 4), True
            t = self.origin(r[1], fn)
            return (self.at_offset(t, r[2], False), True) if t else None
        if k == "either":
            o = {}
            for x in r[1:]:
                t = self.origin(x, fn)
                if t:
                    o.setdefault(re.sub(r"(\+0x[0-9A-F]+|\[i\])$", "", t[0]) if x[0] in ("table", "load") else t[0], []).append(t)
            if not o:
                return None
            t = sorted((v[0][0] if len(v) == 1 else k + "[i]" if v[0][0][0] != "*" else v[0][0] for k, v in o.items()), key=len)
            return " or ".join(t[:2]) + (" or ..." if len(t) > 2 else ""), any(v[0][1] for v in o.values())
        return None

    @staticmethod
    def at_offset(t, off, indexed):
        """C-like text for what is `off` bytes into the memory t names or points at."""
        text, pointer = t
        sign = "+" if off >= 0 else "-"
        if " or " in text and not (text[0] == "(" and text[-1] == ")"):
            text = "(%s)" % text
        if indexed:
            text = text[:-3] if text.endswith("[i]") else text
            return text + "[i]" + ("%s0x%X" % (sign, abs(off)) if off else "")
        if not pointer:
            return text + ("%s0x%X" % (sign, abs(off)) if off else "")
        return "*(%s%s0x%X)" % (text, sign, abs(off)) if off else "*" + text

    def source(self, at):
        """(kind, text) for an access whose object is not known: "variable" or "pointer"."""
        b = self.base[at]
        if b[0] == "c":
            n = self.variable(b[1])
            return ("variable", n) if n else None
        r = self.root(b)
        t = r and self.origin(r[0], self.fn_at[at])
        return ("pointer", self.at_offset(t, r[1], r[2])) if t else None

    def comments(self):
        """Address -> comment for every access that can be told: "Object.field", "Object+0xNN" where the field has no
        name, "gVariable", or what the pointer was made from ("*(gPointer+0x4)", "arg0[i]"). Fills self.kinds too."""
        out = {}
        self.kinds = collections.Counter()
        for at, p in sorted(self.pre.items()):
            if p[0] not in ("ld", "st", "ldm", "stm") or p[0] in ("ld", "st") and p[3] == 15:
                continue
            n = self.notes.get(at)
            if n and n[1] >= 0:
                c = self.comment(at)
                out[at] = c or "%s+0x%X" % (base_of(n[0]), n[1])
                self.kinds["field" if c else "unnamed field"] += 1
                continue
            if p[0] in ("ld", "st") and p[3] == 13:
                self.kinds["stack"] += 1                    # saved registers and spilled values
                continue
            x = self.source(at) if at in self.base else None
            if x:
                out[at] = x[1]
            self.kinds[x[0] if x else "none"] += 1
        return out


def load_disasm(ver):
    from gen_asm import Disasm
    g = Disasm(ver)
    g.run()
    g.label_code_refs()
    return g


def check():
    """Overlapping fields, repeated names, and fields past the end of an object."""
    bad = 0
    for ver in ("us", "eu", "jp"):
        S = Structs(ver=ver)
        for t, s in S.structs.items():
            end, names = 0, set()
            for off, f in sorted(s["fields"].items()):
                if off < end or f.name in names or (s["size"] and off + f.size > s["size"]):
                    print("%s: %s+0x%X %s overlaps, repeats a name or does not fit" % (ver, t, off, f.name))
                    bad += 1
                end = off + f.size
                names.add(f.name)
    print("structs.txt: %d objects, %d fields, %d problems" % (
        len(S.structs), sum(len(s["fields"]) for s in S.structs.values()), bad))
    return 1 if bad else 0


def main():
    if sys.argv[1] == "check":
        sys.exit(check())
    ver = sys.argv[1]
    a = Analysis(load_disasm(ver)).run()
    if len(sys.argv) > 3 and sys.argv[2] == "use":
        want = sys.argv[3]
        by = collections.defaultdict(lambda: [0, 0, collections.Counter(), set()])
        for at, (T, off, w, k) in a.notes.items():
            if base_of(T) == want or T == want:
                r = by[off]
                r[0 if k.startswith("ld") else 1] += 1
                r[2][a.name[a.where[at]]] += 1
                r[3].add(w)
        for off in sorted(by):
            r = by[off]
            print("+%03X w%s ld%-4d st%-3d %-34s %s" % (off, "/".join(map(str, sorted(r[3]))), r[0], r[1],
                  a.describe(want, off, 0) or "-", " ".join(n for n, _ in r[2].most_common(5))))
        return
    if len(sys.argv) > 2 and sys.argv[2] == "kinds":
        a.comments()
        print(ver, dict(a.kinds), "total", sum(a.kinds.values()))
        return
    tot = sum(1 for o, p in a.pre.items() if p[0] in ("ld", "st") and p[3] not in (13, 15))
    typed = len(a.notes)
    named = sum(1 for at in a.notes if a.comment(at))
    print("%s: %d accesses, %d typed (%.1f%%), %d named (%.1f%%), %d rounds" % (
        ver, tot, typed, 100.0 * typed / tot, named, 100.0 * named / tot, a.rounds))
    c = collections.defaultdict(lambda: [0, 0])
    for at, (T, off, w, k) in a.notes.items():
        c[base_of(T)][0] += 1
        c[base_of(T)][1] += bool(a.comment(at))
    for T, (n, m) in sorted(c.items(), key=lambda z: z[1][1] - z[1][0]):
        print("%6d unnamed of %6d  %s (0x%X)" % (n - m, n, T, a.S.size_of(T) if T in a.S.structs else a.auto.get(T, 0)))


if __name__ == "__main__":
    main()
