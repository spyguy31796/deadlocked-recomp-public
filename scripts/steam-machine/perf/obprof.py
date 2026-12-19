#!/usr/bin/env python3
# obprof.py FRAMES_LOG SAMPLES [lo hi]: emu-thread samples (perf -k mono) split into over/under-budget frames, by group
import sys, re, bisect, collections
fl, sf = sys.argv[1], sys.argv[2]
lo, hi = (int(sys.argv[3]), int(sys.argv[4])) if len(sys.argv) > 4 else (4000, 7000)
fr = []
for l in open(fl):
    if l[0] == '#': continue
    x = l.split()
    if len(x) < 9 or not (lo <= int(x[0]) < hi) or int(x[7]) == 0: continue
    fr.append((int(x[7]), int(x[8]), int(x[0]), float(x[1]), float(x[2])))
fr.sort(); starts = [f[0] for f in fr]
def group(s):
    if 'vu0_664FEB8F' in s: return 'VU0 prog 664FEB8F body'
    if s.startswith('gen::vu0_'): return 'VU0 other programs'
    if re.search(r'vu0_slice|step_pcspin|pure_poll|step_checked|step_exact|vu0_sync|start_exact|vu0_finish', s): return 'VU0 slicing/sync'
    if s.startswith('gen::unit_0003') or 'slow_ld32' in s or 'hw::read32' in s: return 'vsync poll (unit_0003/ld32/read32)'
    if s.startswith('gen::'): return 'EE game code (gen units)'
    if re.search(r'ps2::vu::(madd|msub|mul|add|sub|arith|apply|macro_flags|itof|ftoi|div|sqrt|clip|opmula|opmsub|max|min|abs)', s) or 'cop' in s.lower(): return 'EE COP2 macro ops'
    if re.search(r'queue::|gif::|vif::|dmac::|gs::|kick', s): return 'GS/GIF/VIF/DMA handoff'
    if 'ipu' in s: return 'IPU'
    if 'iop' in s or 'spu2' in s or 'sif' in s: return 'IOP/SPU2/SIF'
    if 'interp' in s or 'dispatch' in s or 'instance' in s or 'near_in_place' in s: return 'dispatch/interp'
    if 'kernel' in s: return 'kernel (interruptible etc)'
    if 'pace' in s or 'SDL' in s or 'clock_gettime' in s: return 'pacer/SDL'
    return 'other'
agg = {k: collections.Counter() for k in ('over', 'under')}; sym = collections.Counter()
nf = {'over': 0, 'under': 0}
for f in fr: nf['over' if f[3] > 16.7 else 'under'] += 1
for l in open(sf):
    x = l.split(None, 3)
    if len(x) < 4: continue
    t = int(round(float(x[1].rstrip(':')) * 1e9)); i = bisect.bisect_right(starts, t) - 1
    if i < 0 or t > fr[i][1]: continue
    k = 'over' if fr[i][3] > 16.7 else 'under'
    s = x[3].strip(); g = group(s); agg[k][g] += 1
    if k == 'over': sym[re.sub(r'\(.*', '', s)] += 1
rate = float(sys.argv[5]) if len(sys.argv) > 5 else 3000.0
print('frames over %d under %d; work_ms avg over %.2f under %.2f' % (nf['over'], nf['under'], sum(f[4] for f in fr if f[3] > 16.7) / max(nf['over'], 1), sum(f[4] for f in fr if f[3] <= 16.7) / max(nf['under'], 1)))
print('%-38s %9s %9s' % ('ms/frame (samples/rate)', 'over', 'under'))
tot = {k: 0 for k in agg}
for g, _ in (agg['over'] + agg['under']).most_common():
    o = agg['over'][g] / rate * 1000 / max(nf['over'], 1); u = agg['under'][g] / rate * 1000 / max(nf['under'], 1)
    tot['over'] += o; tot['under'] += u
    print('%-38s %9.2f %9.2f' % (g, o, u))
print('%-38s %9.2f %9.2f' % ('TOTAL', tot['over'], tot['under']))
print('--- top symbols in over-budget frames (ms/frame)')
for s, n in sym.most_common(25): print('%7.3f %s' % (n / rate * 1000 / nf['over'], s[:90]))
