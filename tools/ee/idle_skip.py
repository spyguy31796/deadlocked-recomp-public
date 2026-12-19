#!/usr/bin/env python3
# deadlocked-recomp (exp): poll-loop idle skip on generated EE code. A loop whose body only loads into registers it
# overwrites first, masks them, and leaves forward, repeats identically until the budget runs out (no store, call or
# event inside a budget slice), so the iterations left in the slice are skipped by charging their cost at once.
import re, sys
LOAD = re.compile(r'^\s*set32\(c\.r\[(\d+)\], ld32\(\(c\.r\[(\d+)\]\.w\[0\]\)\)\);$')
AND = re.compile(r'^\s*c\.r\[(\d+)\]\.d\[0\] = c\.r\[(\d+)\]\.d\[0\] & (\d+)ull;$')
BUD = re.compile(r'^\s*c\.budget -= (\d+);$')
EXIT = re.compile(r'^\s*\{ const bool t = c\.r\[(\d+)\]\.d\[0\] (?:!=|==) 0ull;  if \(t\) \{ goto L_[0-9A-F]{8}; \} \}$')
BACK = re.compile(r'^(\s*)\{ const bool t = c\.r\[(\d+)\]\.d\[0\] (==|!=) 0ull;  if \(t\) \{ if \(c\.budget < 0 && preempt\(c\)\) \{ c\.pc = 0x([0-9A-F]{8})u \| kUnwind; return; \} goto L_([0-9A-F]{8}); \} \}$')
total = 0
for path in sys.argv[1:]:
    lines = open(path).read().split('\n')
    out = list(lines); n = 0
    for i, l in enumerate(lines):
        m = BACK.match(l)
        if not m or m.group(4) != m.group(5): continue
        lab = 'L_' + m.group(5) + ':'
        j = i - 1
        while j >= 0 and i - j < 16 and lines[j].strip() != lab: j -= 1
        if j < 0 or lines[j].strip() != lab: continue
        body = lines[j + 1:i]
        written, cost, ok = set(), 0, True
        for b in body:
            if (x := LOAD.match(b)):
                if int(x.group(2)) in written or int(x.group(2)) == int(x.group(1)): ok = False
                written.add(int(x.group(1)))
            elif (x := AND.match(b)):
                if x.group(1) != x.group(2) or int(x.group(1)) not in written: ok = False
            elif (x := BUD.match(b)): cost += int(x.group(1))
            elif (x := EXIT.match(b)):
                if int(x.group(1)) not in written: ok = False
            else: ok = False
        if not ok or cost == 0 or int(m.group(2)) not in written: continue
        ind = m.group(1)
        out[i] = f'{ind}if (c.budget >= 0) c.budget -= {cost} * (c.budget / {cost});  // deadlocked-recomp: idle skip\n' + l
        n += 1
        print(f'{path}: loop L_{m.group(5)} cost {cost}', file=sys.stderr)
    if n:
        open(path, 'w').write('\n'.join(out)); total += n
print(f'{total} poll loops', file=sys.stderr)
