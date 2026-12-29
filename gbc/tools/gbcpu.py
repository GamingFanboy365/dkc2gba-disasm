"""A small SM83 (Game Boy CPU) interpreter, enough to run self-contained
routines such as the sound driver. No timing, interrupts or video: the
caller supplies read/write handlers and calls `call(addr)`, which runs until
the routine returns to the sentinel address.

Used by tools/soundexport.py. Not part of the build.
"""

ZF, NF, HF, CF = 0x80, 0x40, 0x20, 0x10
SENTINEL = 0x0000   # return address pushed by call(); the driver never jumps there


class CPU:
    def __init__(self, read, write):
        self.read, self.write = read, write
        self.a = self.f = self.b = self.c = self.d = self.e = self.h = self.l = 0
        self.sp, self.pc = 0xCFF0, 0
        self.steps = 0

    # ------------------------------------------------------------- helpers
    def r8(self, i):
        if i == 0: return self.b
        if i == 1: return self.c
        if i == 2: return self.d
        if i == 3: return self.e
        if i == 4: return self.h
        if i == 5: return self.l
        if i == 6: return self.read(self.h << 8 | self.l)
        return self.a

    def w8(self, i, v):
        if i == 0: self.b = v
        elif i == 1: self.c = v
        elif i == 2: self.d = v
        elif i == 3: self.e = v
        elif i == 4: self.h = v
        elif i == 5: self.l = v
        elif i == 6: self.write(self.h << 8 | self.l, v)
        else: self.a = v

    def r16(self, i):
        if i == 0: return self.b << 8 | self.c
        if i == 1: return self.d << 8 | self.e
        if i == 2: return self.h << 8 | self.l
        return self.sp

    def w16(self, i, v):
        v &= 0xFFFF
        if i == 0: self.b, self.c = v >> 8, v & 0xFF
        elif i == 1: self.d, self.e = v >> 8, v & 0xFF
        elif i == 2: self.h, self.l = v >> 8, v & 0xFF
        else: self.sp = v

    def imm8(self):
        v = self.read(self.pc)
        self.pc = (self.pc + 1) & 0xFFFF
        return v

    def imm16(self):
        lo = self.read(self.pc)
        hi = self.read((self.pc + 1) & 0xFFFF)
        self.pc = (self.pc + 2) & 0xFFFF
        return hi << 8 | lo

    def push(self, v):
        self.sp = (self.sp - 1) & 0xFFFF
        self.write(self.sp, v >> 8)
        self.sp = (self.sp - 1) & 0xFFFF
        self.write(self.sp, v & 0xFF)

    def pop(self):
        lo = self.read(self.sp)
        hi = self.read((self.sp + 1) & 0xFFFF)
        self.sp = (self.sp + 2) & 0xFFFF
        return hi << 8 | lo

    def cond(self, k):
        f = self.f
        if k == 0: return not f & ZF
        if k == 1: return bool(f & ZF)
        if k == 2: return not f & CF
        return bool(f & CF)

    def alu(self, k, v):
        a, f = self.a, self.f
        if k == 0 or k == 1:      # add, adc
            c = 1 if (k == 1 and f & CF) else 0
            r = a + v + c
            self.f = (0 if r & 0xFF else ZF) | (HF if (a & 0xF) + (v & 0xF) + c > 0xF else 0) | (CF if r > 0xFF else 0)
            self.a = r & 0xFF
        elif k == 2 or k == 3 or k == 7:   # sub, sbc, cp
            c = 1 if (k == 3 and f & CF) else 0
            r = a - v - c
            self.f = (0 if r & 0xFF else ZF) | NF | (HF if (a & 0xF) < (v & 0xF) + c else 0) | (CF if r < 0 else 0)
            if k != 7:
                self.a = r & 0xFF
        elif k == 4:
            self.a = a & v
            self.f = (0 if self.a else ZF) | HF
        elif k == 5:
            self.a = a ^ v
            self.f = 0 if self.a else ZF
        else:
            self.a = a | v
            self.f = 0 if self.a else ZF

    def cb(self):
        op = self.imm8()
        i, k = op & 7, op >> 3
        v = self.r8(i)
        if op < 0x40:
            c = self.f & CF
            if k == 0:   r, co = ((v << 1) | (v >> 7)) & 0xFF, v >> 7          # rlc
            elif k == 1: r, co = ((v >> 1) | (v << 7)) & 0xFF, v & 1           # rrc
            elif k == 2: r, co = ((v << 1) | (1 if c else 0)) & 0xFF, v >> 7   # rl
            elif k == 3: r, co = (v >> 1) | (0x80 if c else 0), v & 1          # rr
            elif k == 4: r, co = (v << 1) & 0xFF, v >> 7                       # sla
            elif k == 5: r, co = (v >> 1) | (v & 0x80), v & 1                  # sra
            elif k == 6: r, co = ((v << 4) | (v >> 4)) & 0xFF, 0               # swap
            else:        r, co = v >> 1, v & 1                                 # srl
            self.f = (0 if r else ZF) | (CF if co else 0)
            self.w8(i, r)
        elif op < 0x80:   # bit
            self.f = (self.f & CF) | HF | (0 if v >> (k - 8) & 1 else ZF)
        elif op < 0xC0:   # res
            self.w8(i, v & ~(1 << (k - 16)) & 0xFF)
        else:             # set
            self.w8(i, v | 1 << (k - 24))

    # ------------------------------------------------------------- running
    def call(self, addr, limit=2_000_000):
        self.push(SENTINEL)
        self.pc = addr
        n = 0
        while self.pc != SENTINEL:
            self.step()
            n += 1
            if n > limit:
                raise RuntimeError("routine at $%04x did not return (pc $%04x)" % (addr, self.pc))
        self.steps += n

    def step(self):
        op = self.imm8()
        if 0x40 <= op < 0x80:
            if op == 0x76:
                return      # halt: nothing to wait for here
            self.w8((op >> 3) & 7, self.r8(op & 7))
            return
        if 0x80 <= op < 0xC0:
            self.alu((op >> 3) & 7, self.r8(op & 7))
            return
        if op == 0xCB:
            self.cb()
            return
        hi, lo = op >> 4, op & 0xF
        if op < 0x40:
            rp = hi
            if lo == 0x1:
                self.w16(rp, self.imm16())
            elif lo == 0x3:
                self.w16(rp, self.r16(rp) + 1)
            elif lo == 0xB:
                self.w16(rp, self.r16(rp) - 1)
            elif lo == 0x9:
                hl, v = self.r16(2), self.r16(rp)
                r = hl + v
                self.f = (self.f & ZF) | (HF if (hl & 0xFFF) + (v & 0xFFF) > 0xFFF else 0) | (CF if r > 0xFFFF else 0)
                self.w16(2, r)
            elif lo == 0x2 or lo == 0xA:
                if rp == 0:
                    ad = self.r16(0)
                elif rp == 1:
                    ad = self.r16(1)
                else:
                    ad = self.r16(2)
                    self.w16(2, ad + (1 if rp == 2 else -1))
                if lo == 0x2:
                    self.write(ad, self.a)
                else:
                    self.a = self.read(ad)
            elif lo == 0x4 or lo == 0xC:
                i = rp * 2 + (1 if lo == 0xC else 0)
                v = self.r8(i)
                r = (v + 1) & 0xFF
                self.f = (self.f & CF) | (0 if r else ZF) | (HF if (v & 0xF) == 0xF else 0)
                self.w8(i, r)
            elif lo == 0x5 or lo == 0xD:
                i = rp * 2 + (1 if lo == 0xD else 0)
                v = self.r8(i)
                r = (v - 1) & 0xFF
                self.f = (self.f & CF) | (0 if r else ZF) | NF | (HF if (v & 0xF) == 0 else 0)
                self.w8(i, r)
            elif lo == 0x6 or lo == 0xE:
                self.w8(rp * 2 + (1 if lo == 0xE else 0), self.imm8())
            elif op == 0x00:
                pass
            elif op == 0x07:   # rlca
                a = self.a
                self.a = ((a << 1) | (a >> 7)) & 0xFF
                self.f = CF if a & 0x80 else 0
            elif op == 0x0F:   # rrca
                a = self.a
                self.a = ((a >> 1) | (a << 7)) & 0xFF
                self.f = CF if a & 1 else 0
            elif op == 0x17:   # rla
                a = self.a
                self.a = ((a << 1) | (1 if self.f & CF else 0)) & 0xFF
                self.f = CF if a & 0x80 else 0
            elif op == 0x1F:   # rra
                a = self.a
                self.a = (a >> 1) | (0x80 if self.f & CF else 0)
                self.f = CF if a & 1 else 0
            elif op == 0x08:
                ad = self.imm16()
                self.write(ad, self.sp & 0xFF)
                self.write((ad + 1) & 0xFFFF, self.sp >> 8)
            elif op == 0x10:
                self.imm8()
            elif op == 0x18:
                e = self.imm8()
                self.pc = (self.pc + (e - 256 if e > 127 else e)) & 0xFFFF
            elif op in (0x20, 0x28, 0x30, 0x38):
                e = self.imm8()
                if self.cond((op - 0x20) >> 3):
                    self.pc = (self.pc + (e - 256 if e > 127 else e)) & 0xFFFF
            elif op == 0x27:   # daa
                a, f = self.a, self.f
                if not f & NF:
                    if f & CF or a > 0x99:
                        a += 0x60
                        f |= CF
                    if f & HF or (a & 0xF) > 9:
                        a += 0x06
                else:
                    if f & CF:
                        a -= 0x60
                    if f & HF:
                        a -= 0x06
                a &= 0xFF
                self.a = a
                self.f = (f & (NF | CF)) | (0 if a else ZF)
            elif op == 0x2F:
                self.a ^= 0xFF
                self.f |= NF | HF
            elif op == 0x37:
                self.f = (self.f & ZF) | CF
            elif op == 0x3F:
                self.f = (self.f & ZF) | (0 if self.f & CF else CF)
            else:
                raise RuntimeError("opcode $%02x at $%04x" % (op, self.pc - 1))
            return
        # $C0-$FF
        if op in (0xC0, 0xC8, 0xD0, 0xD8):
            if self.cond((op - 0xC0) >> 3):
                self.pc = self.pop()
        elif op in (0xC1, 0xD1, 0xE1, 0xF1):
            v = self.pop()
            k = (op - 0xC1) >> 4
            if k == 3:
                self.a, self.f = v >> 8, v & 0xF0
            else:
                self.w16(k, v)
        elif op in (0xC5, 0xD5, 0xE5, 0xF5):
            k = (op - 0xC5) >> 4
            self.push(self.a << 8 | self.f if k == 3 else self.r16(k))
        elif op in (0xC2, 0xCA, 0xD2, 0xDA):
            ad = self.imm16()
            if self.cond((op - 0xC2) >> 3):
                self.pc = ad
        elif op == 0xC3:
            self.pc = self.imm16()
        elif op in (0xC4, 0xCC, 0xD4, 0xDC):
            ad = self.imm16()
            if self.cond((op - 0xC4) >> 3):
                self.push(self.pc)
                self.pc = ad
        elif op == 0xCD:
            ad = self.imm16()
            self.push(self.pc)
            self.pc = ad
        elif op in (0xC9, 0xD9):
            self.pc = self.pop()
        elif lo == 0x6 or lo == 0xE:   # alu a, n
            self.alu(((op - 0xC6) >> 3) & 7, self.imm8())
        elif lo == 0x7 or lo == 0xF:   # rst
            self.push(self.pc)
            self.pc = op - 0xC7
        elif op == 0xE0:
            self.write(0xFF00 | self.imm8(), self.a)
        elif op == 0xF0:
            self.a = self.read(0xFF00 | self.imm8())
        elif op == 0xE2:
            self.write(0xFF00 | self.c, self.a)
        elif op == 0xF2:
            self.a = self.read(0xFF00 | self.c)
        elif op == 0xEA:
            self.write(self.imm16(), self.a)
        elif op == 0xFA:
            self.a = self.read(self.imm16())
        elif op == 0xE9:
            self.pc = self.r16(2)
        elif op == 0xF9:
            self.sp = self.r16(2)
        elif op == 0xE8 or op == 0xF8:
            e = self.imm8()
            sp = self.sp
            self.f = (HF if (sp & 0xF) + (e & 0xF) > 0xF else 0) | (CF if (sp & 0xFF) + e > 0xFF else 0)
            r = (sp + (e - 256 if e > 127 else e)) & 0xFFFF
            if op == 0xE8:
                self.sp = r
            else:
                self.w16(2, r)
        elif op in (0xF3, 0xFB):
            pass
        else:
            raise RuntimeError("opcode $%02x at $%04x" % (op, self.pc - 1))
