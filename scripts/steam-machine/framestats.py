#!/usr/bin/env python3
# framestats.py FRAMELOG [split...]: summary of a PS2_FRAME_LOG file (wall, work, present interval) per frame range.
import sys
rows=[l.split() for l in open(sys.argv[1]) if not l.startswith('#')]
rows=[r for r in rows if len(r)==7]
cuts=[0]+[int(x) for x in sys.argv[2:]]+[10**9]
def summ(name, xs):
    if not xs: return
    xs=sorted(xs); n=len(xs); q=lambda p: xs[min(n-1,int(p*n))]
    print(f"  {name:17s} n={n} avg={sum(xs)/n:.2f} p50={q(.5):.2f} p95={q(.95):.2f} p99={q(.99):.2f} worst={xs[-1]:.2f} >16.7ms={100*sum(x>16.7 for x in xs)/n:.1f}%")
for lo,hi in zip(cuts,cuts[1:]):
    r=[x for x in rows if lo<=int(x[0])<hi]
    if not r: continue
    print(f"frames {lo}-{min(hi,int(r[-1][0]))}:")
    summ('wall',[float(x[1]) for x in r]); summ('emu work',[float(x[2]) for x in r]); summ('present wait',[float(x[3]) for x in r]); summ('present interval',[float(x[6]) for x in r])
