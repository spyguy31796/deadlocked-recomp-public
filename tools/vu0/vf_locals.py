#!/usr/bin/env python3
# deadlocked-recomp 0062: VU0 float registers (and ACC) in locals. In each compiled VU0 program every r.vf[N] / r.acc
# becomes a local Reg128 (lvN / lacc) loaded at entry; the ones the program writes are stored back to r before every
# return (VU0_EXIT and the other returns), like local_vi does for VI. No callee reads r.vf/r.acc through r (flags,
# flags_sticky, div/sqrt/rsqrt, begin/end/flush_q only touch mac/status/q), so the result is the same.
import re, sys
VF = re.compile(r'r\.vf\[(\d+)\]')
def written(body, name):
    e = re.escape(name)
    return bool(re.search(r'vstore\(' + e + r'[,)]', body) or re.search(r'memcpy\(&' + e + r'[\[.,)]', body)
                or re.search(e + r'(\.w\[\d\])? = (?!=)', body) or re.search(e + r'(\.w\[\d\])? (\+|-|\*|\||&)= ', body))
def process(fn):
    lines = fn.split('\n')
    head, body = lines[0], '\n'.join(lines[1:])
    regs = sorted(set(int(n) for n in VF.findall(body)))
    use_acc = 'r.acc' in body
    decl, names = [], []
    for n in regs:
        decl.append(f'    Reg128 lv{n} = r.vf[{n}];'); names.append((f'r.vf[{n}]', f'lv{n}'))
    if use_acc:
        decl.append('    Reg128 lacc = r.acc;'); names.append(('r.acc', 'lacc'))
    for a, b in names: body = body.replace(a, b)
    sync = ''.join(f'{a} = {b}; ' for a, b in names if written(body, b))
    if sync:
        body = re.sub(r'VU0_EXIT\(', lambda m: sync + 'VU0_EXIT(', body)
        body = re.sub(r'(?<![A-Za-z_])return ', lambda m: sync + 'return ', body)
    return head + '\n' + '\n'.join(decl) + ('\n' if decl else '') + body, len(regs), sync.count(';')
total = 0
for f in sys.argv[1:]:
    s = open(f).read()
    parts = re.split(r'(?m)^(?=std::uint64_t vu0_[0-9A-F]{16}\()', s)
    out = [parts[0]]
    for p in parts[1:]:
        end = re.search(r'(?m)^}\n', p).end()
        fn, rest = p[:end], p[end:]
        new, nregs, nsync = process(fn[:-1])
        out.append(new + '\n' + rest); total += 1
        print(f'{f}: {fn[14:34]} regs {nregs} synced {nsync}')
    open(f, 'w').write(''.join(out))
print('functions', total)
