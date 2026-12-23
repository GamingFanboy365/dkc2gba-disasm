#!/usr/bin/env python3
"""Match functions between two generated asm trees by structure, and port symbol names.

  xmatch.py port <src ver> <dst ver> [--src-root DIR]

Works across games as well as versions: --src-root points at another *-disasm checkout with the same asm/ layout.
That is how the shared Rare engine code was first named here, from dkc3gba-disasm.

Method: functions are compared as instruction sequences with addresses, registers and larger immediates masked.
  exact   identical sequence, unique in both trees
  global  best partial match in the whole ROM, clearly better than the runner-up
  call    paired by position in the call lists of two functions already matched
  neigh   next to a matched function in link order
Data symbols follow from the literal pools of matched functions (majority vote).
Existing symbols in the target file always win. The match kind and similarity are kept in each symbol's comment.
"""
import argparse
import bisect
import collections
import difflib
import glob
import os
import re

from common import REPO_ROOT


def load(root, ver):
    F=[];cur=None;labels={}
    for f in sorted(glob.glob(f"{root}/asm/{ver}/code_*.s")):
        for l in open(f):
            m=re.match(r"\t(?:thumb|arm)_func_start (\S+)",l)
            if m: cur=dict(name=m[1],toks=[],calls=[],lits=[],addr=None);F.append(cur);continue
            m=re.match(r"_([0-9A-F]{8}):",l)
            if m: labels[m[1]]=1;continue
            if cur is None or not l.startswith("\t") or l.startswith("\t."):continue
            t=re.sub(r" @ [^=].*$","",l.strip())      # drop field names
            m=re.match(r"(ldr\w*) (\w+), _\w+ @ =(\S+)",t)
            if m:
                v=m[3]; cur["lits"].append(v)
                k="P" if not v.startswith("0x") or int(v,16)>>24 in(2,3,8) else v
                cur["toks"].append(f"ldr {m[2]} {k}");continue
            m=re.match(r"(b\w*) (\S+)$",t)
            if m and m[1]=="bl": cur["calls"].append(m[2]);cur["toks"].append("bl");continue
            if m and m[1]!="bx": cur["toks"].append(m[1]);continue
            cur["toks"].append(t)
    ad={}
    for l in open(f"{root}/asm/{ver}/functions.txt"):
        if l[0]!="#": a,_,n=l.split()[:3];ad[n]=int(a,16)
    for x in F:x["addr"]=ad.get(x["name"])
    return F


def match(A, B):
    """[(A function, B function, how, similarity)]"""
    A=[a for a in A if a["addr"]];B=[b for b in B if b["addr"]]
    A.sort(key=lambda x:x["addr"]);B.sort(key=lambda x:x["addr"])
    na={x["name"]:i for i,x in enumerate(A)};nb={x["name"]:i for i,x in enumerate(B)}
    def shape(x):
        o=[]
        for t in x["toks"]:
            t=re.sub(r"#(0x[0-9a-f]+|\d+)",lambda m:"#N" if int(m[1],0)>=0x10 else m[0],t)
            o.append(re.sub(r"\br\d+\b","r",t))
        return o
    for x in A+B:x["sh"]=shape(x);x["bag"]=collections.Counter(x["sh"])
    def quick(a,b):
        s=sum((a["bag"]&b["bag"]).values());return 2*s/max(1,len(a["sh"])+len(b["sh"]))
    memo={}
    def sim(i,j):
        if (i,j) in memo:return memo[i,j]
        a,b=A[i],B[j];q=quick(a,b)
        if q>=0.55: q=difflib.SequenceMatcher(None,a["sh"],b["sh"],autojunk=False).ratio()
        memo[i,j]=q;return q
    M={};inv={};why={}
    def add(i,j,w):
        if i in M or j in inv:return False
        M[i]=j;inv[j]=i;why[i]=(w,round(sim(i,j),3));return True
    ha=collections.defaultdict(list);hb=collections.defaultdict(list)
    for i,x in enumerate(A):ha[tuple(x["toks"])].append(i)
    for i,x in enumerate(B):hb[tuple(x["toks"])].append(i)
    for k in ha:
        if len(k)>=8 and len(ha[k])==1==len(hb.get(k,[])):add(ha[k][0],hb[k][0],"exact")
    # global unique fuzzy: candidate best with margin
    def globalpass(th,margin,minlen):
        n=0
        ub=[j for j in range(len(B)) if j not in inv and len(B[j]["sh"])>=minlen]
        ub.sort(key=lambda j:len(B[j]["sh"]));ls=[len(B[j]["sh"]) for j in ub]
        prop={}
        for i in range(len(A)):
            if i in M or len(A[i]["sh"])<minlen:continue
            L=len(A[i]["sh"]);c=[]
            for j in ub[bisect.bisect_left(ls,int(L*.75)):bisect.bisect_right(ls,int(L*1.33))]:
                q=quick(A[i],B[j])
                if q>=th:c.append((q,j))
            c.sort(reverse=True)
            r=sorted(((sim(i,j),j) for q,j in c[:6]),reverse=True)
            if r and r[0][0]>=th and (len(r)<2 or r[0][0]-r[1][0]>=margin):prop.setdefault(r[0][1],[]).append((r[0][0],i))
        for j,l in prop.items():
            l.sort(reverse=True)
            if len(l)==1 or l[0][0]-l[1][0]>=margin:n+=add(l[0][1],j,"global")
        return n
    def callpass(th, votes):
        n=0
        for i,j in list(M.items()):
            a,b=A[i],B[j]
            ia=[k for k,t in enumerate(a["sh"]) if t=="bl"];ib=[k for k,t in enumerate(b["sh"]) if t=="bl"]
            if not ia or not ib:continue
            pa={k:c for k,c in zip(ia,a["calls"])};pb={k:c for k,c in zip(ib,b["calls"])}
            if why[i][1]<0.6:continue
            for blk in difflib.SequenceMatcher(None,a["sh"],b["sh"],autojunk=False).get_matching_blocks():
                if blk.size<4 and why[i][1]<.95:continue
                for k in range(blk.size):
                    x,y=pa.get(blk.a+k),pb.get(blk.b+k)
                    if x in na and y in nb and na[x] not in M and nb[y] not in inv:
                        votes[(na[x],nb[y])].add(i)
        byi=collections.defaultdict(list)
        for (i,j),v in votes.items():
            if i not in M and j not in inv:byi[i].append((len(v),sim(i,j),j))
        for i,l in byi.items():
            l.sort(key=lambda t:(t[0]*t[1]),reverse=True)
            v,s,j=l[0]
            if (s>=th or (v>=2 and s>=th-.15)) and (len(l)<2 or v*s>1.5*l[1][0]*l[1][1]):n+=add(i,j,"call")
        return n
    def neighpass(th,w=4):
        n=0
        for i,j in list(M.items()):
            for d in(1,-1):
                c=[]
                for x in range(1,w):
                  for y in range(1,w):
                    p,q=i+d*x,j+d*y
                    if 0<=p<len(A) and 0<=q<len(B) and p not in M and q not in inv:
                        s=sim(p,q);c.append((s-.06*(x+y-2),s,p,q))
                if c:
                    c.sort(reverse=True);sc,s,p,q=c[0]
                    small=len(A[p]["sh"])<8
                    if s>=(max(th,.95) if small else th):n+=add(p,q,"neigh")
        return n
    for th in(.92,.85,.78,.72):
        g=globalpass(th,.08,14)
        while True:
            votes=collections.defaultdict(set)
            c=callpass(th-.1, votes);m=neighpass(th)
            if not c+m:break
    return [(A[i], B[j], why[i][0], why[i][1]) for i, j in sorted(M.items())]


def read(root, ver):
    out = {}
    for line in open(os.path.join(root, "symbols", ver + ".sym")):
        m = re.match(r"([0-9A-Fa-f]{8})\s+(\S+)\s*(?:;\s*(.*))?$", line)
        if m:
            out[int(m[1], 16)] = (m[2], m[3] or "")
    return out


def port(src, dst, src_root, floor):
    from symbols import write_syms
    A, B = load(src_root, src), load(REPO_ROOT, dst)
    S, D = read(src_root, src), read(REPO_ROOT, dst)
    names = {n for n, _ in D.values()}
    sdata = {n: c for n, c in S.values() if c.startswith("data")}
    foreign = os.path.realpath(src_root) != os.path.realpath(REPO_ROOT)
    votes, added = collections.defaultdict(collections.Counter), 0
    for a, b, how, sim in match(A, B):
        if len(a["lits"]) == len(b["lits"]) and sim >= 0.8:
            for x, y in zip(a["lits"], b["lits"]):
                if x in sdata and y.startswith("0x"):
                    votes[x][int(y, 16)] += 1
        s = S.get(a["addr"])
        if s and sim >= floor and b["addr"] not in D and s[0] not in names:
            arm = "arm. " if s[1].startswith("arm") else ""
            c = ("%s[dkc3 %s %.2f]" % (arm, how, sim)) if foreign else s[1]
            D[b["addr"]] = (s[0], c)
            names.add(s[0])
            added += 1
    nd = 0
    for n, v in votes.items():
        (addr, k), rest = v.most_common(1)[0], v.most_common(2)[1:]
        if n in names or addr in D or (rest and rest[0][1] * 2 > k) or (foreign and k < 2):
            continue
        D[addr] = (n, "data. [dkc3 literals x%d]" % k if foreign else sdata[n])
        names.add(n)
        nd += 1
    write_syms(dst, [(a, n, c) for a, (n, c) in D.items()], "# %s symbols. Format: <address> <name> [; comment]\n" % dst)
    print("%s -> %s: %d functions, %d data symbols added" % (src, dst, added, nd))


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("cmd", choices=["port"])
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--src-root", default=REPO_ROOT)
    ap.add_argument("--floor", type=float, default=0.7, help="lowest similarity that gets a name")
    a = ap.parse_args()
    port(a.src, a.dst, a.src_root, a.floor)
