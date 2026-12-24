// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// Late inbox data on the CPU: the device poll loop of the HC_C1 flow (c1_phase1, HC_TEST_POLL) against a producer whose
// words arrive late, in halves and in any order. Time is the number of inbox loads the thread has made since its first.
//   T1 every order of the 8 halves (40,320 orders x 3 spacings), one thread    T2 whole kernel, random delays, M 1..96
//   T3 one half never arrives: bounded, lamport_err = 1             T4 the empty test on all halves
// Every load and re-arm is checked: no re-arm before all 4 words are complete and were read complete, one re-arm per
// word, no load after it. Outputs must be byte-identical to a run with all words ready and to the shipped flow (argv[1]).
#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <dlfcn.h>
#include <random>
#include <vector>
#define HC_CPU
#define HC_TEST_POLL
#include "dsv41_hc_seam.h"
static uint32_t rd(uint32_t* p); static void wr(uint32_t* p, uint32_t v);
#define __hip_atomic_load(p, o, s) rd((uint32_t*)(p))
#define __hip_atomic_store(p, v, o, s) wr((uint32_t*)(p), v)
#include SEAM_SRC
#undef __hip_atomic_load
#undef __hip_atomic_store
constexpr uint32_t NEVER = 0xffffffffu, E = 0x80008000u;
constexpr int HD = HC_DIM / 2;
static int maxM = 96; static uint32_t* inbox[4]; static uint32_t err; static const char* fail; static int fails;
struct W { uint32_t v, lo, hi, last, arms; };                 // value, arrival of each half, last read, re-arms
struct G { uint64_t n; };                                     // loads of this group (one thread's 4 words)
static std::vector<W> w; static std::vector<G> g; static uint64_t loads, late_reads, half_reads;
static void bad(const char* m) { if (!fail) fail = m; }
static bool loc(uint32_t* p, int& s, size_t& i) {
    for (s = 0; s < 4; ++s) if (p >= inbox[s] && p < inbox[s] + (size_t)maxM * HD) { i = p - inbox[s]; return true; }
    return false;
}
static uint32_t view(const W& x, uint64_t t) {
    return (t >= x.lo && x.lo != NEVER ? x.v & 0xffffu : 0x8000u) | (t >= x.hi && x.hi != NEVER ? x.v & 0xffff0000u : 0x80000000u);
}
static uint32_t rd(uint32_t* p) {
    int s; size_t i; if (!loc(p, s, i)) { bad("load outside the inbox"); return 0; }
    W& x = w[i * 4 + s]; if (x.arms) bad("load after the re-arm");
    x.last = view(x, g[i].n++); ++loads; late_reads += x.last != x.v; half_reads += x.last != x.v && x.last != E;
    return x.last;
}
static void wr(uint32_t* p, uint32_t v) {
    if (p == &err) { if (v != 1) bad("error value"); err = v; return; }
    int s; size_t i; if (!loc(p, s, i)) { bad("store outside the inbox"); return; }
    if (v != E) bad("re-arm value");
    if (!err) for (int q = 0; q < 4; ++q) if (w[i * 4 + q].last != w[i * 4 + q].v) bad("re-arm before every word was read complete");
    if (w[i * 4 + s].arms++) bad("second re-arm");
}
static uint16_t bf(float f) { uint16_t h = f2bf(f); return h == 0x8000 ? 0 : h; }
struct Data { std::vector<uint16_t> R, nw; std::vector<float> ci, fn; float base[24], scale[3]; } D_;
struct Out { std::vector<uint16_t> S, xb, xn, xq; std::vector<uint8_t> xs; std::vector<float> co; std::vector<uint32_t> part; std::vector<int> ctr;
    Out(int M) : S(M * 4 * HC_DIM), xb(M * HC_DIM), xn(M * HC_DIM), xq(M * HC_DIM / 2), xs(M * HC_DIM / 32), co(M * 24), part(M * 260, 0xffffffffu), ctr(M) {}
    bool same(const Out& o) const { auto e = [](const auto& a, const auto& b) { return !memcmp(a.data(), b.data(), a.size() * sizeof a[0]); };
        return e(S, o.S) && e(xb, o.xb) && e(xn, o.xn) && e(xq, o.xq) && e(xs, o.xs) && e(co, o.co) && e(part, o.part); } };
static Dsv41HcSeamArgs args(int M, Out& o) {
    Dsv41HcSeamArgs a; memset(&a, 0, sizeof a);
    for (int s = 0; s < 4; ++s) memcpy((char*)&a.src[s], &inbox[s], 8);
    auto put = [](auto& f, const void* p) { static_assert(sizeof f == 8, "pointer field"); memcpy((void*)&f, &p, 8); };
    put(a.R, D_.R.data()); put(a.S, o.S.data()); put(a.coef_in, D_.ci.data()); put(a.coef_out, o.co.data()); put(a.fn, D_.fn.data());
    put(a.base, D_.base); put(a.scale, D_.scale); put(a.norm_w, D_.nw.data()); put(a.xb, o.xb.data()); put(a.part, o.part.data());
    put(a.counters, o.ctr.data()); put(a.xq, o.xq.data()); put(a.xs, o.xs.data()); put(a.xn, o.xn.data()); put(a.lamport_err, &err);
    a.src_ld = HC_DIM; a.n_src = 4; a.M = M; a.norm_eps = 1e-20f; a.hc_eps = 1e-6f; a.sinkhorn_iters = 20; a.src_kind = HC_SRC_LAMPORT;
    return a;
}
static void reset(size_t n) { for (size_t i = 0; i < n * 4; ++i) { w[i].last = E; w[i].arms = 0; } for (size_t i = 0; i < n; ++i) g[i].n = 0; err = 0; }
static void check(bool ok, const char* what) { if (fail || !ok) { if (fails++ < 5) printf("  FAIL %s: %s\n", what, fail ? fail : "output differs"); fail = nullptr; } }
int main(int argc, char** argv) {
    std::mt19937 rng(7); std::normal_distribution<float> nd(0.f, 1.f);
    const size_t N = (size_t)maxM * HD; for (auto& p : inbox) p = (uint32_t*)malloc(N * 4);
    w.resize(N * 4); g.resize(N);
    D_.R.resize(maxM * 4 * HC_DIM); D_.nw.resize(HC_DIM); D_.ci.resize(maxM * 24); D_.fn.resize(24 * 4 * HC_DIM);
    for (auto& x : D_.R) x = bf(nd(rng)); for (auto& x : D_.nw) x = bf(1.f + .1f * nd(rng)); for (auto& x : D_.ci) x = .25f + .05f * nd(rng);
    for (auto& x : D_.fn) x = .01f * nd(rng); for (auto& x : D_.base) x = .1f * nd(rng); for (auto& x : D_.scale) x = .5f;
    for (auto& x : w) x = {(uint32_t)bf(nd(rng)) | (uint32_t)bf(nd(rng)) << 16, 0, 0, E, 0};
    // T4: c1_empty is the definition "a half is 0x8000"
    for (uint32_t h = 0; h < 65536; ++h) for (uint32_t o : {0u, 1u, 0x7fffu, 0x8000u, 0x8001u, 0xffffu, 0x3f80u})
        if (c1_empty(h | o << 16) != (h == 0x8000 || o == 0x8000) || c1_empty(o | h << 16) != (h == 0x8000 || o == 0x8000)) { fail = "empty test"; h = 65535; break; }
    check(true, "T4"); printf("T4 empty test: done\n");
    // T1: every arrival order, one thread (token 1, chunk 3, thread 37)
    { Out o(2), r(2); static Shared sa, sb; const Dsv41HcSeamArgs a = args(2, o), b = args(2, r); C1Regs qa, qb; const int tid = 37, ch = 3;
      const size_t i = (size_t)HD + (ch * HC_CHUNK + 2 * tid) / 2; W* x = &w[i * 4];
      for (int s = 0; s < 4; ++s) x[s].lo = x[s].hi = 0; reset(2 * HD); c1_phase1(b, 1, ch, tid, qb, sb); check(true, "T1 ready");
      int ord[8] = {0, 1, 2, 3, 4, 5, 6, 7}; uint64_t n = 0; const uint64_t l0 = loads, h0 = half_reads;
      do for (int sp : {1, 3, 5}) {
          for (int k = 0; k < 8; ++k) (ord[k] & 1 ? x[ord[k] >> 1].hi : x[ord[k] >> 1].lo) = 1 + k * sp;
          for (int s = 0; s < 4; ++s) { x[s].last = E; x[s].arms = 0; } g[i].n = 0; err = 0; memset(sa.red[tid], 0, sizeof sa.red[tid]);
          c1_phase1(a, 1, ch, tid, qa, sa); ++n;
          for (int s = 0; s < 4; ++s) if (x[s].arms != 1) bad("word not re-armed once");
          check(!err && qa.xw == qb.xw && qa.nw == qb.nw && !memcmp(sa.red[tid], sb.red[tid], 26 * 4) && o.S == r.S && o.xb == r.xb, "T1");
      } while (fails < 20 && std::next_permutation(ord, ord + 8));   // a broken loop polls to the limit every time
      printf("T1 arrival orders: %llu runs, %.1f loads per run, %llu half-word reads\n", (unsigned long long)n, double(loads - l0) / n, (unsigned long long)(half_reads - h0));
      // T3: one half never arrives
      for (int k = 0; k < 8; ++k) {
          for (int s = 0; s < 4; ++s) { x[s].lo = x[s].hi = 0; x[s].last = E; x[s].arms = 0; } (k & 1 ? x[k >> 1].hi : x[k >> 1].lo) = NEVER;
          g[i].n = 0; err = 0; c1_phase1(a, 1, ch, tid, qa, sa); check(err == 1 && g[i].n == 4ull * ((1u << 20) + 1), "T3 timeout");
      }
      printf("T3 a half that never arrives: 8 runs, bounded at 2^20 rounds, error set\n"); }
    // T2: the whole kernel
    void* h = argc > 1 ? dlopen(argv[1], RTLD_NOW | RTLD_LOCAL) : nullptr; using Fn = void (*)(const Dsv41HcSeamArgs*, int);
    Fn old = h ? (Fn)dlsym(h, "dsv41_hc_seam_cpu") : nullptr; if (!old) { printf("no reference library\nSEAM_LATE_FAIL\n"); return 1; }
    for (int M : {1, 6, 13, 16, 17, 33, 48, 64, 96}) {
        if (fails >= 20) break;
        const size_t n = (size_t)M * HD; Out ref(M), rdy(M);
        for (int s = 0; s < 4; ++s) for (size_t i = 0; i < n; ++i) inbox[s][i] = w[i * 4 + s].v;
        const Dsv41HcSeamArgs ar = args(M, ref); err = 0; old(&ar, 1); if (err) bad("reference run");
        for (size_t i = 0; i < n * 4; ++i) w[i].lo = w[i].hi = 0;
        reset(n); const Dsv41HcSeamArgs ay = args(M, rdy); dsv41_hc_seam_cpu(&ay, 1); check(rdy.same(ref) && !err, "T2 ready words against the shipped flow");
        const uint64_t l0 = late_reads, h0 = half_reads; const int runs = M > 16 ? 3 : 6;
        for (int k = 0; k < runs; ++k) {                      // 0 low half first, 1 high half first, 2 any order, 3.. sparse and long delays
            for (size_t i = 0; i < n * 4; ++i) { uint32_t a = rng() % 40, b = rng() % 40; if (k > 2) { a = rng() % 8 ? 0 : rng() % 400; b = rng() % 8 ? 0 : rng() % 400; }
                w[i].lo = k == 0 ? std::min(a, b) : k == 1 ? std::max(a, b) : a; w[i].hi = k == 0 ? std::max(a, b) : k == 1 ? std::min(a, b) : b; }
            reset(n); Out o(M); const Dsv41HcSeamArgs a = args(M, o); dsv41_hc_seam_cpu(&a, k + 1);
            for (size_t i = 0; i < n * 4; ++i) if (w[i].arms != 1) { bad("word not re-armed once"); break; }
            check(o.same(ref) && !err, "T2");
        }
        printf("T2 M=%d: %d late runs, %llu late reads, %llu of them half words\n", M, runs, (unsigned long long)(late_reads - l0), (unsigned long long)(half_reads - h0));
    }
    printf(fails ? "SEAM_LATE_FAIL (%d)\n" : "SEAM_LATE_OK\n", fails); return fails != 0;
}
