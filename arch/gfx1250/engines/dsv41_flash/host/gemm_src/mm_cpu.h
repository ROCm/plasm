// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// CPU model for dsv41_moe_mono_m16: one thread per workgroup, one fiber per lane.
// A collective must be reached by all 32 lanes of a wave with the same operation, a barrier by all 256 lanes.
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <ucontext.h>
#include <atomic>
#define DEV static inline
namespace sim {
using U = uint32_t;
typedef int I4 __attribute__((ext_vector_type(4)));
typedef int I16 __attribute__((ext_vector_type(16)));
typedef float F8 __attribute__((ext_vector_type(8)));
typedef unsigned short H16 __attribute__((ext_vector_type(16)));
enum Op { RUN, DONE, FIRST, READ, BALLOT, XOR, MM48, MM84, MM88, MMBF, YIELD, BARRIER };
struct Lane { ucontext_t c; Op op; U v, arg, ans; I16 A, B; H16 HA, HB; F8 C, R; int sa, sb; };
struct Group { ucontext_t sched; Lane* lane; char* stack; int cur; };
static thread_local Group* G;
static int g_drop_router = -1;          // fault injection: this router row counter increment is lost
#define SIM_CHECK(x) do { if (!(x)) { fprintf(stderr, "SIM CHECK line %d: %s\n", __LINE__, #x); abort(); } } while (0)
static __attribute__((noinline)) Lane& me() { return G->lane[G->cur]; }
static __attribute__((noinline)) void block(Op op) { Lane& l = me(); l.op = op; swapcontext(&l.c, &G->sched); }
static float fp8(uint8_t b) {
    const int e = (b >> 3) & 15, m = b & 7;
    if ((b & 127) == 127) return NAN;
    const float v = e ? ldexpf(1.f + m / 8.f, e - 7) : ldexpf(m / 8.f, -6);
    return b & 128 ? -v : v;
}
static float fp4(U n) { static const float t[8] = {0, .5f, 1, 1.5f, 2, 3, 4, 6}; return n & 8 ? -t[n & 7] : t[n & 7]; }
static float tab8[256];
struct Init { Init() { for (int i = 0; i < 256; i++) tab8[i] = fp8((uint8_t)i); } } init_;
// row r of a 16 x 128 operand in logical K order, scaled
static void row_of(Lane* w, int r, bool isB, bool is4, float* o) {
    static const int seg[4] = {0, 64, 32, 96};
    const Lane &a = w[r], &b = w[r + 16];
    const int sc = isB ? a.sb : a.sa;
    float s[4];
    for (int g = 0; g < 4; g++) s[seg[g] / 32] = ldexpf(1.f, (int)((U)sc >> (8 * g) & 255) - 127);
    for (int h = 0; h < 2; h++) {
        const I16& x = isB ? (h ? b.B : a.B) : (h ? b.A : a.A);
        for (int d = 0; d < (is4 ? 8 : 16); d++) {
            const U v = (U)x[d];
            if (is4) for (int n = 0; n < 8; n++) { const int k = 64 * h + 8 * d + n; o[k] = fp4(v >> (4 * n) & 15) * s[k / 32]; }
            else for (int n = 0; n < 4; n++) { const int k = seg[d / 4] + 16 * h + 4 * (d % 4) + n; o[k] = tab8[v >> (8 * n) & 255] * s[k / 32]; }
        }
    }
}
static void mm(Lane* w, Op op) {
    static thread_local float A[16][128], B[16][128];
    const int n = op == MMBF ? 32 : 128;
    for (int r = 0; r < 16; r++) {
        if (op == MMBF) for (int h = 0; h < 2; h++) for (int k = 0; k < 16; k++) {
            U a = (U)w[r + 16 * h].HA[k] << 16, b = (U)w[r + 16 * h].HB[k] << 16;
            memcpy(&A[r][16 * h + k], &a, 4); memcpy(&B[r][16 * h + k], &b, 4);
        } else { row_of(w, r, false, op == MM48, A[r]); row_of(w, r, true, op == MM84, B[r]); }
    }
    for (int i = 0; i < 16; i++) for (int j = 0; j < 16; j++) {
        double d = 0;
        for (int k = 0; k < n; k++) d += (double)A[i][k] * B[j][k];
        Lane& l = w[(i >> 3) * 16 + j];
        l.R[i & 7] = (float)(d + (double)l.C[i & 7]);
    }
}
static void resolve(Lane* w) {
    const Op op = w[0].op;
    U mask = 0;
    for (int l = 0; l < 32; l++) { SIM_CHECK(w[l].op == op); mask |= (U)(w[l].v != 0) << l; }
    if (op == READ) for (int l = 1; l < 32; l++) SIM_CHECK(w[l].arg == w[0].arg);
    if (op >= MM48 && op <= MMBF) mm(w, op);
    for (int l = 0; l < 32; l++) {
        if (op == FIRST) w[l].ans = w[0].v;
        else if (op == READ) w[l].ans = w[w[0].arg & 31].v;
        else if (op == BALLOT) w[l].ans = mask;
        else if (op == XOR) w[l].ans = w[l ^ w[l].arg].v;
    }
    for (int l = 0; l < 32; l++) w[l].op = RUN;
}
static void run_group(void (*body)(int), U seed) {
    Group g;
    constexpr size_t ST = 96 * 1024;
    g.lane = (Lane*)aligned_alloc(64, sizeof(Lane) * 256);
    g.stack = (char*)malloc(ST * 256);
    G = &g;
    for (int l = 0; l < 256; l++) {
        Lane& x = g.lane[l];
        x.op = RUN;
        getcontext(&x.c);
        x.c.uc_stack.ss_sp = g.stack + ST * l; x.c.uc_stack.ss_size = ST; x.c.uc_link = nullptr;
        makecontext(&x.c, (void (*)())body, 1, l);
    }
    for (;;) {
        int bar = 0, done = 0;
        seed = seed * 1664525u + 1013904223u;
        const int rot = seed >> 29, dir = (seed >> 28 & 1) ? 1 : 7;      // waves run in a changing order
        for (int q = 0; q < 8; q++) {
            Lane* w = g.lane + 32 * ((rot + q * dir) & 7);
            if (w[0].op == RUN) {
                for (int l = 0; l < 32; l++) { g.cur = (int)(w - g.lane) + l; SIM_CHECK(w[l].op == RUN); swapcontext(&g.sched, &w[l].c); }
            }
            const Op op = w[0].op;
            for (int l = 0; l < 32; l++) SIM_CHECK(w[l].op == op);
            if (op == BARRIER) bar++;
            else if (op == DONE) done++;
            else resolve(w);
        }
        if (done == 8) break;
        if (bar && bar + done == 8) { SIM_CHECK(done == 0); for (int l = 0; l < 256; l++) g.lane[l].op = RUN; }
    }
    free(g.stack);
    free(g.lane);
}
static U coll(Op op, U v, U arg = 0) { Lane& l = me(); l.v = v; l.arg = arg; block(op); return me().ans; }
static F8 mmop(Op op, I16 a, I16 b, F8 c, int sa, int sb) { Lane& l = me(); l.A = a; l.B = b; l.C = c; l.sa = sa; l.sb = sb; block(op); return me().R; }
}
#define MM_LDS
DEV uint32_t ld32(const void* p) { return __atomic_load_n((const uint32_t*)p, __ATOMIC_ACQUIRE); }
DEV uint64_t ld64(const void* p) { return __atomic_load_n((const uint64_t*)p, __ATOMIC_ACQUIRE); }
DEV void st32(void* p, uint32_t v) { __atomic_store_n((uint32_t*)p, v, __ATOMIC_RELAXED); }
DEV void st8(void* p, uint8_t v) { __atomic_store_n((uint8_t*)p, v, __ATOMIC_RELAXED); }
DEV uint32_t first(uint32_t v) { return sim::coll(sim::FIRST, v); }
DEV void st32_sys(void* p, uint32_t v) { st32(p, v); }
DEV void add32(uint32_t* p, uint32_t v) { __atomic_fetch_add(p, v, __ATOMIC_ACQ_REL); }
DEV uint32_t add32_rtn(uint32_t* p, uint32_t v) { return __atomic_fetch_add(p, v, __ATOMIC_ACQ_REL); }
DEV void drain_stores() { sim::block(sim::YIELD); std::atomic_thread_fence(std::memory_order_release); }   // waits for the whole wave, as the instruction does
DEV void wg_barrier() { sim::block(sim::BARRIER); }
DEV void fence_sched() {}
DEV uint32_t lane_read(uint32_t v, uint32_t l) { return sim::coll(sim::READ, v, l); }
DEV uint32_t ballot(bool b) { return sim::coll(sim::BALLOT, b); }
template <int X> DEV uint32_t lane_xor(uint32_t v) { return sim::coll(sim::XOR, v, X); }
DEV uint32_t ticks() { timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return sim::coll(sim::FIRST, (uint32_t)((uint64_t)t.tv_sec * 100000000ull + t.tv_nsec / 10)); }   // scalar on the device
DEV sim::I4 ld128(const uint8_t* p) { sim::I4 v; memcpy(&v, p, 16); return v; }
DEV sim::I4 ld128_nt(const uint8_t* p) { return ld128(p); }
DEV uint32_t ld32_nt(const uint8_t* p) { uint32_t v; memcpy(&v, p, 4); return v; }
DEV int scale_reg(uint32_t s) { return (int)((s & 0xFF0000FFu) | (s >> 8 & 0xFF00u) | (s << 8 & 0xFF0000u)); }
DEV sim::F8 mm_f4f8(sim::I16 a, sim::I16 b, sim::F8 c, int sa, int sb) { return sim::mmop(sim::MM48, a, b, c, sa, sb); }
DEV sim::F8 mm_f8f4(sim::I16 a, sim::I16 b, sim::F8 c, int sa, int sb) { return sim::mmop(sim::MM84, a, b, c, sa, sb); }
DEV sim::F8 mm_f8f8(sim::I16 a, sim::I16 b, sim::F8 c, int sa, int sb) { return sim::mmop(sim::MM88, a, b, c, sa, sb); }
DEV sim::F8 mm_bf16(sim::H16 a, sim::H16 b, sim::F8 c) { sim::Lane& l = sim::me(); l.HA = a; l.HB = b; l.C = c; sim::block(sim::MMBF); return sim::me().R; }
DEV uint32_t fp8_enc(float f) {
    const uint32_t s = signbit(f) ? 128 : 0;
    float a = fabsf(f);
    if (a < ldexpf(1.f, -6)) { const int m = (int)nearbyintf(ldexpf(a, 9)); return s | (uint32_t)m; }
    int e; const float fr = frexpf(a, &e);
    int m = (int)nearbyintf(fr * 16.f);
    if (m == 16) { m = 8; e++; }
    return s | (uint32_t)((e - 1 + 7) << 3) | (uint32_t)(m - 8);
}
DEV uint32_t fp8_pair(float a, float b) { return fp8_enc(a) | fp8_enc(b) << 8; }
DEV float exp2_hw(float x) { return exp2f(x); }
DEV float rcp_hw(float x) { return 1.f / x; }
DEV sim::I16 undef16() { return sim::I16{-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1}; }   // NaN bytes: a leak shows up
