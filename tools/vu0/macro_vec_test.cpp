// deadlocked-recomp 0076 check: vectorized COP2 macro ops (vu.hpp) vs the scalar fp:: lane loops on random and edge operands.
// Build: clang++ -std=c++20 -O2 [-march=...] -I<runtime/include> macro_vec_test.cpp && ./a.out  (expects "bad 0")
#include "ps2/vu.hpp"
#include <cstdio>
#include <random>
using namespace ps2;
// reference: the pre-0076 lane loops
static std::uint32_t pick(std::mt19937 &g) {
    static const std::uint32_t edge[] = {0, 0x80000000u, 0x7FFFFFFFu, 0xFFFFFFFFu, 0x7F800000u, 0x00800000u, 0x00000001u, 0x3F800000u, 0xBF800000u, 0x7F7FFFFFu, 0x0C800000u, 0x0C7FFFFFu, 0x7E800000u};
    unsigned k = g() % 8;
    if (k == 0) return edge[g() % 13];
    if (k == 1) return (g() & 0x807FFFFFu) | ((0x7Fu + (g() % 7) - 3) << 23);
    if (k == 2) return (g() & 0x807FFFFFu) | (((g() % 2) ? 0x01u + g() % 30 : 0xFEu - g() % 30) << 23);
    return g();
}
int main() {
    std::mt19937 g(1);
    unsigned long bad = 0, n = 0;
    for (long it = 0; it < 30000000; ++it) {
        Vu0Regs a{}, b{};
        for (int r = 1; r < 4; ++r) for (int i = 0; i < 4; ++i) a.vf[r].w[i] = pick(g);
        for (int i = 0; i < 4; ++i) a.acc.w[i] = pick(g);
        a.status = g() & 0xFFF; a.mac = g() & 0xFFFF;
        b = a;
        unsigned dest = g() % 16, op = g() % 12; std::uint32_t t = pick(g);
        unsigned fd = g() % 4;
        // reference (scalar fp::) on b
        auto ref = [&](Vu0Regs &v) {
            switch (op) {
            case 0: vu::arith(v, dest, fd, [&](int i) { return fp::add(v.vf[1].w[i], v.vf[2].w[i]); }); break;
            case 1: vu::arith(v, dest, fd, [&](int i) { return fp::sub(v.vf[1].w[i], t); }); break;
            case 2: vu::arith(v, dest, fd, [&](int i) { return fp::mul(v.vf[1].w[i], v.vf[2].w[i]); }); break;
            case 3: vu::arith(v, dest, fd, [&](int i) { return fp::add(v.acc.w[i], fp::mul(v.vf[1].w[i], t)); }); break;
            case 4: vu::arith(v, dest, fd, [&](int i) { return fp::sub(v.acc.w[i], fp::mul(v.vf[fd].w[i], v.vf[2].w[i])); }); break;
            case 5: vu::arith_acc(v, dest, [&](int i) { return fp::add(v.vf[1].w[i], t); }); break;
            case 6: vu::arith_acc(v, dest, [&](int i) { return fp::mul(v.vf[1].w[i], v.vf[3].w[i]); }); break;
            case 7: vu::arith_acc(v, dest, [&](int i) { return fp::add(v.acc.w[i], fp::mul(v.vf[1].w[i], t)); }); break;
            case 8: vu::arith_acc(v, dest, [&](int i) { return fp::sub(v.acc.w[i], fp::mul(v.vf[2].w[i], v.vf[3].w[i])); }); break;
            case 9: { const Reg128 s = v.vf[1], u = v.vf[2]; v.acc.w[0] = fp::mul(s.w[1], u.w[2]); v.acc.w[1] = fp::mul(s.w[2], u.w[0]); v.acc.w[2] = fp::mul(s.w[0], u.w[1]); vu::macro_flags(v, v.acc, 14u); } break;
            case 10: { const Reg128 s = v.vf[1], u = v.vf[2]; Reg128 r = v.vf[fd]; r.w[0] = fp::sub(v.acc.w[0], fp::mul(s.w[1], u.w[2])); r.w[1] = fp::sub(v.acc.w[1], fp::mul(s.w[2], u.w[0])); r.w[2] = fp::sub(v.acc.w[2], fp::mul(s.w[0], u.w[1])); vu::macro_flags(v, r, 14u); if (fd) v.vf[fd] = r; } break;
            case 11: vu::arith(v, dest, fd, [&](int i) { return fp::sub(v.vf[2].w[i], v.vf[3].w[i]); }); break;
            }
        };
        ref(b);
        switch (op) {
        case 0: vu::add(a, dest, fd, 1, 2); break;
        case 1: vu::subbc(a, dest, fd, 1, t); break;
        case 2: vu::mul(a, dest, fd, 1, 2); break;
        case 3: vu::maddbc(a, dest, fd, 1, t); break;
        case 4: vu::msub(a, dest, fd, fd, 2); break;
        case 5: vu::addabc(a, dest, 1, t); break;
        case 6: vu::mula(a, dest, 1, 3); break;
        case 7: vu::maddabc(a, dest, 1, t); break;
        case 8: vu::msuba(a, dest, 2, 3); break;
        case 9: vu::opmula(a, 1, 2); break;
        case 10: vu::opmsub(a, fd, 1, 2); break;
        case 11: vu::sub(a, dest, fd, 2, 3); break;
        }
        ++n;
        if (std::memcmp(&a, &b, sizeof a)) { if (++bad < 10) std::printf("diff op %u dest %u fd %u\n", op, dest, fd); }
    }
    std::printf("n %lu bad %lu\n", n, bad);
}
