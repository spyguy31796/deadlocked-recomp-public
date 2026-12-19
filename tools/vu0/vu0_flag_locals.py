#!/usr/bin/env python3
# deadlocked-recomp 0075 (from the untested 0072 draft): keep the VU0 pipe clock (fl.t), the MAC ring head (fl.mh), MAC and status in locals inside each compiled VU0 program.
# Run on generated vu0_*.cpp after vf_locals.py. Why: every VU data-memory store is a byte memcpy, which may alias
# anything, so the compiler reloaded/stored r.mac, r.status and fl.t around each one (about 3 loads + 3 stores per pair).
# What it does, mechanically and exactly:
#   - lt/lmac/lstatus are loaded once at entry (next to t0) and are the truth inside the function;
#   - ++fl.t / fl.t -> lt;  flags(r, ...) -> flags_l(lmac, lstatus, ...);  flags_sticky(r, ...) -> flags_sticky_l(lstatus, ...);
#     fl.set_mac(r.mac, r.status) -> vu0_set_mac_at(fl, lmac, lstatus, lt)  (set_mac reads fl.t; same slot write);
#   - every other statement that can read or write them through r/fl (fl.begin_q/end_q/flush_q/mac/status,
#     vu::div/rsqrt/sqrt, VU0_EXIT, return) gets "fl.t = lt; r.mac = lmac; r.status = lstatus;" before it and the
#     reverse after it, so callees and exits see exactly what the original code had in memory.
# Usage: vu0_flag_locals.py FILE...   (rewrites in place; refuses a file it already rewrote)
import re, sys

HELPERS = r'''
// deadlocked-recomp 0075 (tools/vu0/vu0_flag_locals.py): flags()/flags_sticky()/FlagPipe::set_mac on locals.
namespace {
PS2_VU_INLINE void flags_l(std::uint32_t &rmac, std::uint32_t &rstatus, const ps2::Reg128 &v, unsigned dest) {
    const ps2::vuops::v4u x = ps2::vuops::vload(v);
    const ps2::vuops::v4u lane = ps2::vuops::v4u{8u, 4u, 2u, 1u} & ps2::vuops::vsplat(dest);
    const ps2::vuops::v4u c = ((ps2::vuops::v4u)((x & 0x7F800000u) == 0u) & lane) | (((ps2::vuops::v4u)((x & 0x80000000u) != 0u) & lane) << 4) |
                  (((ps2::vuops::v4u)((x & 0x7FFFFFFFu) == 0x7FFFFFFFu) & lane) << 12);
    const std::uint32_t mac = c[0] | c[1] | c[2] | c[3];
    rmac = mac;
    std::uint32_t status = rstatus & 0xFF0u;
    if (mac & 0x000Fu) status |= 0x1u;
    if (mac & 0x00F0u) status |= 0x2u;
    if (mac & 0x0F00u) status |= 0x4u;
    if (mac & 0xF000u) status |= 0x8u;
    status |= (status & 0xFu) << 6;
    rstatus = (status & ~0x30u) | (rstatus & 0x30u);
}
PS2_VU_INLINE void flags_sticky_l(std::uint32_t &rstatus, const ps2::Reg128 &v, unsigned dest) {
    const ps2::vuops::v4u x = ps2::vuops::vload(v);
    const ps2::vuops::v4u lane = ps2::vuops::vsplat(dest) & ps2::vuops::v4u{8u, 4u, 2u, 1u};
    const ps2::vuops::v4u z = (ps2::vuops::v4u)((x & 0x7F800000u) == 0u) & lane, sgn = (ps2::vuops::v4u)((x & 0x80000000u) != 0u) & lane,
                          o = (ps2::vuops::v4u)((x & 0x7FFFFFFFu) == 0x7FFFFFFFu) & lane;
    std::uint32_t st = 0;
    if (__builtin_reduce_or(z)) st |= 0x1u;
    if (__builtin_reduce_or(sgn)) st |= 0x2u;
    if (__builtin_reduce_or(o)) st |= 0x8u;
    rstatus |= st << 6;
}
PS2_VU_INLINE void vu0_set_mac_at(ps2::vuops::FlagPipe &f, unsigned &mh, std::uint32_t mac, std::uint32_t status, std::uint32_t t) {
    const unsigned i = mh++ & 7u;
    f.mac_ts[i] = t;
    f.mac_v[i] = mac;
    f.status_v[i] = status;
}
}
'''
SPILL = 'fl.t = lt; fl.mh = lmh; r.mac = lmac; r.status = lstatus; '
RELOAD = ' lt = fl.t; lmh = fl.mh; lmac = r.mac; lstatus = r.status;'
FOREIGN = re.compile(r'fl\.(begin_q|end_q|flush_q|mac|status)\(|vu::(div|rsqrt|sqrt)\(r,|\bVU0_EXIT\(|\breturn\b')
SIG = re.compile(r'^std::uint64_t vu0_[0-9A-F]{16}\(Vu0Regs &r, std::uint8_t \*mem, FlagPipe &fl,')

def stmt_bounds(t, k):
    # statement containing position k: start after the previous ';', '{' or '}' at paren depth 0 (scanning back),
    # end at the next ';' at paren depth 0 (scanning forward from k, leaving the parens k is in).
    d = 0; i = k - 1
    while i >= 0:
        ch = t[i]
        if ch == ')': d += 1
        elif ch == '(':
            if d == 0: pass
            else: d -= 1
        elif ch in ';{}' and d == 0: break
        elif ch == ':' and d == 0 and re.match(r'L_[0-9A-F]+$', t[max(0, i - 8):i].split()[-1] if t[max(0, i - 8):i].split() else ''): break
        i -= 1
    start = i + 1
    # step out of the parens containing k
    d = 0; j = k
    depth_at_k = t[start:k].count('(') - t[start:k].count(')')
    d = depth_at_k
    while j < len(t):
        ch = t[j]
        if ch == '(': d += 1
        elif ch == ')': d -= 1
        elif ch == ';' and d <= 0: break
        elif ch == '{' and d <= 0: break  # if (...) { : the statement head ends at its body
        j += 1
    return start, j

def rewrite_body(b):
    b = b.replace('++fl.t;', '++lt;')
    b = b.replace('fl.set_mac(r.mac, r.status)', 'vu0_set_mac_at(fl, lmh, lmac, lstatus, lt)')
    b = b.replace('flags(r, ', 'flags_l(lmac, lstatus, ')
    b = b.replace('flags_sticky(r, ', 'flags_sticky_l(lstatus, ')
    b = re.sub(r'\bfl\.t\b', 'lt', b)
    assert 'fl.mh' not in b
    assert 'r.mac' not in b and 'r.status' not in b, 'unexpected mac/status use'
    out = []; pos = 0
    for m in FOREIGN.finditer(b):
        if m.start() < pos: continue
        s, e = stmt_bounds(b, m.start())
        if s < pos: s = pos
        head = b[s:m.start()]
        out.append(b[pos:s])
        lead = len(head) - len(head.lstrip())
        out.append(head[:lead] + SPILL + b[s + lead:e])
        if e < len(b) and b[e] == ';':
            out.append(';' + RELOAD); pos = e + 1
        else:
            out.append(RELOAD + ' '); pos = e
    out.append(b[pos:])
    return ''.join(out)

for path in sys.argv[1:]:
    src = open(path).read()
    if 'deadlocked-recomp 0075' in src: sys.exit(path + ': already rewritten')
    lines = src.split('\n'); n = 0; i = 0; res = []
    while i < len(lines):
        l = lines[i]
        if SIG.match(l):
            j = i + 1
            while lines[j] != '}': j += 1
            body = '\n'.join(lines[i + 1:j])
            t0 = '    const std::uint32_t t0 = fl.t;'
            assert t0 in body, path + ': no t0 in ' + l[:60]
            body = body.replace(t0, '    std::uint32_t lt = fl.t, lmac = r.mac, lstatus = r.status;\n    unsigned lmh = fl.mh;\n    const std::uint32_t t0 = lt;', 1)
            head, tail = body.split('    const std::uint32_t t0 = lt;', 1)
            body = head + '    const std::uint32_t t0 = lt;' + rewrite_body(tail)
            res.append(l); res.extend(body.split('\n')); res.append('}')
            n += 1; i = j + 1; continue
        res.append(l); i += 1
    out = '\n'.join(res)
    inc = out.index('\n', out.index('#include "ps2/vu_ops.hpp"')) + 1
    # helpers after the last top-level using/define block: put them right before the first program
    first = out.index('std::uint64_t vu0_')
    out = out[:first] + HELPERS.lstrip('\n') + '\n' + out[first:]
    open(path, 'w').write(out)
    print(path, n, 'programs')
