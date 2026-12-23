#!/usr/bin/env python3
"""Object fields: follow which object each register points to and name the field that each load or store touches.

symbols/structs.txt declares the objects (see its header). This module walks the Thumb code of a Disasm (gen_asm.py)
function by function, passes object types through arguments, return values, globals and fields until nothing changes,
and gives a note such as "Actor.state" for each access. gen_asm.py prints the notes as comments.

  fields.py <ver>                 how many accesses are typed and named, by object
  fields.py check                 look for mistakes in structs.txt
  fields.py <ver> use <Object>    every field used in an object, with the functions that use it
"""
import collections
import os
import re
import sys

from common import REPO_ROOT, ROM_BASE, u16, u32

STRUCTS = os.path.join(REPO_ROOT, "symbols", "structs.txt")
REGN = {"r%d" % i: i for i in range(16)}
REGN.update(sb=9, sl=10, fp=11, ip=12, sp=13, lr=14, pc=15)
SIZES = {"u8": 1, "s8": 1, "u16": 2, "s16": 2, "u32": 4, "s32": 4, "ptr": 4, "fn": 4}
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
        self.tags = {}         # actor tag -> data struct
        self.owner = {}        # actor tag alias: function prefix -> tag
        cur = None
        pend = []
        moves = []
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
                m = re.match(r"func (\w+)\((.*?)\)(?:\s*(\S+))?\s*$", " ".join(w))
                args = [a.strip() or None for a in m[2].split(",")] if m[2] else []
                self.funcs[m[1]] = (args, m[3])
            elif w[0] == "actor":
                self.tags[w[1]] = w[2]
                for p in w[3:]:
                    self.owner[p] = w[1]
            elif w[0] == "shift":
                if ver in w[1].split(","):
                    moves.append((w[2], int(w[3], 16), int(w[4], 16)))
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
        for n, (args, ret) in S.funcs.items():
            o = self.byname.get(n)
            if o is None:
                continue
            for r, t in enumerate(args):
                if t and t.endswith("*"):
                    self.param[(o, r)] = ("p", t[:-1], 0)
                    self.fixed.add((o, r))
            if ret and ret.endswith("*"):
                self.ret[o] = ("p", ret[:-1], 0)
                self.fixed.add(("ret", o))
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
                continue
            j = self.join(a, b) if a[0] in "pxFc" and b[0] in "pxFc" else "top"
            if j == "top" and a[0] == "p" and b == ("c", 0):
                j = a
            elif j == "top" and b[0] == "p" and a == ("c", 0):
                j = b
            out[r] = phi if j == "top" else j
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
        if ("ret", fn) in self.fixed:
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
        if b[0] == "s":
            return fresh if w != 4 else self.cur.get(("s", b[1]), fresh) if False else self.stack_get(b, fresh, w)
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
        if b[0] == "s":
            if w == 4 and v is not None:
                st[b] = v
            return
        key = None
        if b[0] == "c":
            o = self.obj_at(b[1])
            if o:
                b = self.norm(o[0], o[1])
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
                    if v and v[0] == "a" and v[1] not in self.alloc and d[0] == "p" and d[2] == 0 and base_of(d[1]) != "Actor":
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
            if n in ("AllocA", "HeapAlloc", "AllocB"):
                if at in self.alloc:
                    ret = ("p", self.alloc[at], 0)
                    if self.alloc[at] in self.auto and args[0] and args[0][0] == "c":
                        self.auto[self.alloc[at]] = max(self.auto[self.alloc[at]], args[0][1])
                else:
                    ret = ("a", at, args[0][1] if args[0] and args[0][0] == "c" else 0)
            else:
                ret = self.get(t, self.ret, fn)
        if t in self.noframe:                              # code that shares the caller's registers
            for r in range(4, 12):
                v = st.get(r)
                if v and v[0] == "p":
                    self.put((t, r), self.param, v)
        for r in (0, 1, 2, 3, 12):
            st[r] = M((at, r))
        if ret:
            st[0] = ret

    # ------------------------------------------------------------ whole program
    def run(self):
        g = self.g
        self.where = {}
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

    def comments(self):
        """Address -> comment for every access whose object is known; "Object+0xNN" where the field has no name."""
        out = {}
        for at, (T, off, w, k) in self.notes.items():
            c = self.comment(at) or "%s+0x%X" % (base_of(T), off)
            if off >= 0:
                out[at] = c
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
