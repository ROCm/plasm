// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// DSv4.1 hyper-connection seam kernel (see dsv41_hc_seam.h). Written as
// phases between workgroup barriers so the same code runs on the GPU and in
// the CPU workgroup simulator (HC_CPU: each phase runs for tid 0..255 in turn,
// workgroups run one after another, so the last-workgroup path is exercised).
#include "dsv41_hc_seam.h"
#ifndef HC_SW_FP8
#define HC_SW_FP8 0
#endif

// No FMA contraction: S and xb then match the reference rounding bit for bit
// on the GPU too (the kernel is memory bound, the cost is nil).
#ifdef __clang__
#pragma clang fp contract(off)
#endif

#include <stddef.h>
#ifdef HC_CPU
#include <math.h>
#include <stdlib.h>
#include <string.h>
#define DEV static inline
#define LDS_DECL
extern "C" int lamport_unfilled;
int lamport_unfilled;
#else
#include <hip/hip_runtime.h>
#define DEV static __device__ inline __attribute__((always_inline))
#endif

// HC_BIG: 16 tokens per workgroup; the 24 mixes of a chunk are a
// [16 x 2048] x [2048 x 24] product done with v_wmma_f32_16x16x4_f32 from an S tile in LDS, so each
// workgroup reads its fn slice once for 16 tokens (v9 TG 4: once per 4) and keeps only 2 partials per
// thread and token in LDS (v9: 26). Push tail as v10. S and xb are bit-identical to v9; the mixes are
// f32 sums in another order.
#ifndef HC_BIG
#define HC_BIG 0
#endif
#ifndef HC_MXALIAS
#define HC_MXALIAS 0
#endif
#ifndef HC_P2PASS
#define HC_P2PASS 0
#endif
// HC_P2PASS: phases 1..2 run in 2 passes of 8 tokens (S tile, red, mixes and rq per pass),
// LDS 100932 -> ~51 KB, so LDS no longer caps the workgroups per WGP (VGPRs do). Every sum is per token in the
// same order: bit-identical to v2c.
#if HC_P2PASS
#define HC_PT 8
#else
#define HC_PT HC_TG
#endif
#define HC_NPASS (HC_TG / HC_PT)
#if HC_BIG
#define HC_REDW  (2 * HC_PT)                  // ssq(S), ssq(xB) per token of a pass
#define HC_KCH   (HC_CHUNK * HC_MULT)         // 2048 K values per chunk: [stream][column]
#define HC_STW   (HC_KCH + 16)                // S tile row (bf16): +32 B against bank conflicts
#define HC_WAVES (HC_THREADS / 32)
#else
#define HC_REDW  HC_RED
#endif

DEV float bf2f(uint16_t h) { uint32_t u = (uint32_t)h << 16; float f; __builtin_memcpy(&f, &u, 4); return f; }
DEV uint16_t f2bf(float f) {
    uint32_t u; __builtin_memcpy(&u, &f, 4);
    u += 0x7fffu + ((u >> 16) & 1u);
    return (uint16_t)(u >> 16);
}
DEV float bfr(float f) { return bf2f(f2bf(f)); }
// Positive denominators only (Sinkhorn sums + eps, 1 + exp): hardware reciprocal
//.
DEV float inv_pos(float x) {
#ifdef HC_CPU
    return 1.f / x;
#else
    return __builtin_amdgcn_rcpf(x);
#endif
}
DEV float sigm(float x) { return inv_pos(1.f + expf(-x)); }

// float -> e4m3fn, round to nearest even, saturating at 448 (input is already clamped)
DEV uint8_t f2e4m3(float x) {
    uint32_t u; __builtin_memcpy(&u, &x, 4);
    uint8_t sign = (uint8_t)((u >> 24) & 0x80);
    float a = fabsf(x);
    if (!(a < 464.f)) return sign | 0x7e;                 // >= 448 after rounding (NaN never reaches here)
    if (a < 0.015625f) {                                  // subnormal: step 2^-9
        float q = a * 512.f;
        float r = rintf(q);                               // RNE
        return sign | (uint8_t)r;                         // r <= 8 -> 0x08 = min normal
    }
    int e; float m = frexpf(a, &e);                       // a = m * 2^e, m in [0.5, 1)
    float q = m * 16.f;                                   // 4 bits incl. implicit -> [8, 16)
    float r = rintf(q);
    if (r >= 16.f) { r = 8.f; e += 1; }
    int be = e - 1 + 7;                                   // biased exponent
    uint8_t code = (uint8_t)((be << 3) | ((int)r - 8));
    if (code > 0x7e) code = 0x7e;
    return sign | code;
}

// ue8m0 scale: 2^ceil(log2(amax / 448)), amax floored at 1e-4 (act_quant round_scale)
DEV int ue8m0_exp(float amax) {
    float s = fmaxf(amax, 1e-4f) * (1.f / 448.f);
    uint32_t u; __builtin_memcpy(&u, &s, 4);
    int e = (int)((u >> 23) & 0xff) - 127;
    if (u & 0x7fffff) e += 1;
    return e;
}

// Lamport receive: wait until both bf16 halves are written, then re-arm.
#ifdef HC_CPU
DEV uint32_t lamport_take(uint32_t* p, uint32_t* err) {
    const uint32_t w = *p;
    if (((w & 0xffffu) == 0x8000u || (w >> 16) == 0x8000u) && err) *err = 1;
    if ((w & 0xffffu) == 0x8000u || (w >> 16) == 0x8000u) lamport_unfilled = 1;   // would spin on the GPU
    *p = HC_LAMPORT_EMPTY;
    return w;
}
#else
DEV uint32_t lamport_take(uint32_t* p, uint32_t* err) {
    uint32_t w;
    for (uint32_t n = 0;; ++n) {
        w = __hip_atomic_load(p, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
        if ((w & 0xffffu) != 0x8000u && (w >> 16) != 0x8000u) break;
        if (n == (1u << 20)) {
            if (err) __hip_atomic_store(err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
            break;
        }
    }
    __hip_atomic_store(p, HC_LAMPORT_EMPTY, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
    return w;
}
#endif

// Lamport receive of all sources of all the workgroup's tokens for this thread's dword:
// batch the first four-source reads per thread, then poll only the words that are still empty.
// Re-arm after the poll loop. Values and sum order unchanged.
#if !defined(HC_CPU) || defined(HC_TEST_POLL)
// Template keeps load counts constant for each tail. No padded reads.
// SYS-scope inbox load through a global (address space 1) pointer: the HC_TG 2 build lost the
// address space of the pointer array and emitted flat_load; the TG 1 / 4 code is unchanged by this.
#ifdef HC_CPU
DEV uint32_t lam_ld(uint32_t* p) { return __hip_atomic_load(p, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM); }
#else
DEV uint32_t lam_ld(uint32_t* p) {
    return __hip_atomic_load((__attribute__((address_space(1))) uint32_t*)p, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
}
#endif
template<int Rows> DEV void first_four(uint32_t* p[HC_TG][HC_MAX_SRC], uint32_t w[HC_TG][HC_MAX_SRC]) {
    static_assert(Rows > 0 && Rows <= HC_TG, "peer load must fit this workgroup");
#pragma unroll
    for (int tt = 0; tt < Rows; ++tt)
#pragma unroll
        for (int s = 0; s < 4; ++s)
            w[tt][s] = lam_ld(p[tt][s]);
}
DEV void lamport_take_all(const Dsv41HcSeamArgs& a, int g, int d, uint32_t w[HC_TG][HC_MAX_SRC]) {
    uint32_t* p[HC_TG][HC_MAX_SRC];
    for (int tt = 0; tt < HC_TG; ++tt)
        for (int s = 0; s < HC_MAX_SRC; ++s) {
            const int t = g * HC_TG + tt;
            p[tt][s] = s < a.n_src && t < a.M ? (uint32_t*)a.src[s] + (((long long)t * a.src_ld + d) >> 1) : nullptr;
            w[tt][s] = HC_LAMPORT_EMPTY;
        }
    // Four-peer receive. Issue the first round without testing the empty
    // marker. Test each result before retrying only the missing words.
    if (a.n_src == 4) {
#if HC_TG == 1
        if (g < a.M) first_four<1>(p, w);
#elif HC_TG == 2
        const int live = a.M - g * HC_TG;
        if (live >= 2) first_four<2>(p, w);
        else if (live == 1) first_four<1>(p, w);
#else
        const int live = a.M - g * HC_TG;
        if (live >= 4) first_four<4>(p, w);
        else if (live == 3) first_four<3>(p, w);
        else if (live == 2) first_four<2>(p, w);
        else if (live == 1) first_four<1>(p, w);
#endif
    } else {
#pragma unroll
        for (int tt = 0; tt < HC_TG; ++tt)
#pragma unroll
            for (int s = 0; s < HC_MAX_SRC; ++s)
                if (p[tt][s])
                    w[tt][s] = lam_ld(p[tt][s]);
    }
    for (uint32_t n = 0;; ++n) {
        bool pending = false;
#pragma unroll
        for (int tt = 0; tt < HC_TG; ++tt)
#pragma unroll
            for (int s = 0; s < HC_MAX_SRC; ++s)
                pending |= p[tt][s] && ((w[tt][s] & 0xffffu) == 0x8000u || (w[tt][s] >> 16) == 0x8000u);
        if (!pending) break;
        if (n == (1u << 20)) {
            if (a.lamport_err) __hip_atomic_store(a.lamport_err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
            break;
        }
#pragma unroll
        for (int tt = 0; tt < HC_TG; ++tt)
#pragma unroll
            for (int s = 0; s < HC_MAX_SRC; ++s)
                if (p[tt][s] && ((w[tt][s] & 0xffffu) == 0x8000u || (w[tt][s] >> 16) == 0x8000u))
                    w[tt][s] = lam_ld(p[tt][s]);
    }
#pragma unroll
    for (int tt = 0; tt < HC_TG; ++tt)
#pragma unroll
        for (int s = 0; s < HC_MAX_SRC; ++s)
            if (p[tt][s]) __hip_atomic_store(p[tt][s], HC_LAMPORT_EMPTY, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
}
#else
DEV void lamport_take_all(const Dsv41HcSeamArgs& a, int g, int d, uint32_t w[HC_TG][HC_MAX_SRC]) {
    for (int tt = 0; tt < HC_TG; ++tt)
        for (int s = 0; s < HC_MAX_SRC; ++s) {
            const int t = g * HC_TG + tt;
            w[tt][s] = HC_LAMPORT_EMPTY;
            if (s < a.n_src && t < a.M)
                w[tt][s] = lamport_take((uint32_t*)a.src[s] + (((long long)t * a.src_ld + d) >> 1), a.lamport_err);
        }
}
#endif

#if defined(HC_C1) && HC_C1
#if defined(HC_CPU) && defined(HC_TEST_POLL)               // CPU test of the device poll loop (test_late.cpp)
DEV uint32_t lam_ld1(uint32_t* b, uint32_t off) { return __hip_atomic_load((uint32_t*)((char*)b + off), 0, 0); }
DEV void lam_arm1(uint32_t* b, uint32_t off) { __hip_atomic_store((uint32_t*)((char*)b + off), HC_LAMPORT_EMPTY, 0, 0); }
#elif defined(HC_CPU)
DEV uint32_t lam_ld1(uint32_t* b, uint32_t off) { return *(uint32_t*)((char*)b + off); }
DEV void lam_arm1(uint32_t* b, uint32_t off) { *(uint32_t*)((char*)b + off) = HC_LAMPORT_EMPTY; }
#else
typedef __attribute__((address_space(1))) uint32_t lam_gu32;
DEV lam_gu32* lam_at(uint32_t* b, uint32_t off) { return (lam_gu32*)((__attribute__((address_space(1))) char*)b + off); }
DEV uint32_t lam_ld1(uint32_t* b, uint32_t off) { return __hip_atomic_load(lam_at(b, off), __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM); }
DEV void lam_arm1(uint32_t* b, uint32_t off) { __hip_atomic_store(lam_at(b, off), HC_LAMPORT_EMPTY, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM); }
#endif
#endif

struct ThreadState {
    float s[HC_TG][HC_MULT][2];   // bf16-rounded S of the thread's 2 columns
};   // the partials go straight to sh.red

#if HC_BIG
// Index one array of floats for ssq, per-wave mixes and the final chunk table.
#define HC_ROW(sh, row) ((sh).red + (row) * (HC_REDW + 1))
#else
#define HC_ROW(sh, row) ((sh).red[(row)])
#endif
struct Shared {
#if HC_BIG
    float red[HC_THREADS * (HC_REDW + 1)];
#else
    float red[HC_THREADS][HC_REDW + 1];
#endif
#if HC_BIG
    // st right after red (offset 256 * 33 * 4 = 33792, a multiple of 16): mixes_wave reads it with 16-byte
    // LDS loads
    uint16_t st[HC_PT][HC_STW];                  // S of the chunk, bf16 [token of the pass][stream * 512 + column]
#if !HC_MXALIAS
    float mx[HC_WAVES][HC_MIX][HC_TG];           // per wave partial mixes
#endif
    float rq[HC_WAVES][2 * HC_PT];               // ssq / xsq over each wave's 32 threads (tokens of the pass)
#endif
    float rms[HC_TG];
    uint32_t last;
};
#if HC_BIG && HC_MXALIAS
// HC_MXALIAS: the per-wave mixes live in red, free once ssq_level1 has read it (one more
// barrier between them). LDS 113220 -> 100932: 3 workgroups fit in 320 KB instead of 2. Same sums, same order.
typedef float HcMx[HC_WAVES][HC_MIX][HC_PT];
static_assert(sizeof(HcMx) <= sizeof(((Shared*)0)->red), "mixes fit in red");
#define HC_MX(sh, w, i, t) (((sh).red + (w) * HC_MIX * HC_PT + (i) * HC_PT)[(t)])
#elif HC_BIG
#define HC_MX(sh, w, i, t) ((sh).mx[(w)][(i)][(t)])
#endif
#if HC_P2PASS
#if defined(HC_P1PRE) && HC_P1PRE
#error "HC_P2PASS: not with HC_P1PRE"
#endif
static_assert(HC_BIG && HC_MXALIAS && HC_SPLIT4 && HC_TG == 16, "v2d: on top of v2c only");
#endif
#if HC_BIG
static_assert(offsetof(Shared, st) % 16 == 0 && (HC_STW * 2) % 16 == 0 && (HC_CHUNK * 2) % 16 == 0,
              "S tile rows and the 16-byte loads of mixes_wave stay 16-byte aligned");
#endif

// Phase 1: S, xB, partial mixes and sums of squares for the thread's columns.
// One batch of 4 fn rows (mixes m0..m0+3) for the thread's 2 columns of each stream: 32 loads.
DEV void fn_load(const Dsv41HcSeamArgs& a, int m0, int d, float (&f)[4][HC_MULT][2]) {
#pragma unroll
    for (int mm = 0; mm < 4; ++mm)
#pragma unroll
        for (int k = 0; k < HC_MULT; ++k) {
            const float* q = a.fn + (long long)(m0 + mm) * HC_FLAT + k * HC_DIM + d;
            f[mm][k][0] = q[0];
            f[mm][k][1] = q[1];
        }
}

DEV void phase1(const Dsv41HcSeamArgs& a, int g, int ch, int tid, ThreadState& T, Shared& sh) {
    const int d = ch * HC_CHUNK + 2 * tid;
    // fn batch 0 first: fn depends on nothing, and the compiler cannot move these loads
    // above the S / xb stores below (no alias information), so they are issued here in program order
#ifndef HC_FN_DEPTH
#define HC_FN_DEPTH 2   // fn batches in flight
#endif
    static_assert(HC_FN_DEPTH >= 2 && HC_FN_DEPTH <= HC_MIX / 4, "fn ring depth");
    float fb[HC_FN_DEPTH][4][HC_MULT][2];
    if (a.fn) {
        fn_load(a, 0, d, fb[0]);
#pragma unroll
        for (int b = 1; b < HC_FN_DEPTH - 1; ++b) fn_load(a, 4 * b, d, fb[b]);   // depth 2: none (as v6)
    }
    uint32_t lw[HC_TG][HC_MAX_SRC];
    if ((a.src_kind & HC_SRC_LAMPORT) && !(a.src_kind & HC_SRC_IDENTITY)) lamport_take_all(a, g, d, lw);
    for (int tt = 0; tt < HC_TG; ++tt) {
        const int t = g * HC_TG + tt;
        if (t >= a.M) {
            for (int k = 0; k < HC_MULT; ++k) T.s[tt][k][0] = T.s[tt][k][1] = 0.f;
            HC_ROW(sh, tid)[tt * 26 + 24] = 0.f;
            HC_ROW(sh, tid)[tt * 26 + 25] = 0.f;
            continue;
        }
        const float* c = a.coef_in + (long long)t * HC_MIX;
        const bool ident = (a.src_kind & HC_SRC_IDENTITY) != 0;
        float o[2] = {0.f, 0.f};
        if (ident) {
            // S = R: no sources, no hc_post (Engram HC_MIX)
        } else if (a.src_kind & HC_SRC_LAMPORT) {
            float v0 = 0.f, v1 = 0.f;
            for (int s = 0; s < a.n_src; ++s) {
                const uint32_t w = lw[tt][s];
                v0 += bf2f((uint16_t)(w & 0xffffu));
                v1 += bf2f((uint16_t)(w >> 16));
            }
            o[0] = bfr(v0);
            o[1] = bfr(v1);
        } else {
            for (int dd = 0; dd < 2; ++dd) {
                float v = 0.f;
                for (int s = 0; s < a.n_src; ++s) v += a.src[s][(long long)t * a.src_ld + d + dd];
                o[dd] = bfr(v);
            }
        }
        float r[HC_MULT][2];
        for (int j = 0; j < HC_MULT; ++j)
            for (int dd = 0; dd < 2; ++dd) r[j][dd] = bf2f(a.R[((long long)t * HC_MULT + j) * HC_DIM + d + dd]);
        float ssq = 0.f;
        for (int k = 0; k < HC_MULT; ++k)
            for (int dd = 0; dd < 2; ++dd) {
                float sv;
                if (ident) {
                    sv = r[k][dd];
                } else {
                    float mix = c[8 + 0 * 4 + k] * r[0][dd];
                    mix += c[8 + 1 * 4 + k] * r[1][dd];
                    mix += c[8 + 2 * 4 + k] * r[2][dd];
                    mix += c[8 + 3 * 4 + k] * r[3][dd];
                    sv = bfr(c[4 + k] * o[dd] + mix);
                }
                T.s[tt][k][dd] = sv;
                if (a.S) a.S[((long long)t * HC_MULT + k) * HC_DIM + d + dd] = f2bf(sv);
                ssq += sv * sv;
            }
        float xsq = 0.f;
        if (a.norm_w) for (int dd = 0; dd < 2; ++dd) {
            float x = c[0] * T.s[tt][0][dd];
            x += c[1] * T.s[tt][1][dd];
            x += c[2] * T.s[tt][2][dd];
            x += c[3] * T.s[tt][3][dd];
            const uint16_t xb = f2bf(x);
            a.xb[(long long)t * HC_DIM + d + dd] = xb;
            xsq += bf2f(xb) * bf2f(xb);
        }
        HC_ROW(sh, tid)[tt * 26 + 24] = ssq;
        HC_ROW(sh, tid)[tt * 26 + 25] = xsq;
    }
    if (a.fn) {
        // 4 mixes per batch, software pipelined: batch b + 1 is in flight while batch b is
        // used (v4: 6 batches, each one memory round trip after the previous one's use)
#pragma unroll
        for (int m0 = 0; m0 < HC_MIX; m0 += 4) {
            float (&f)[4][HC_MULT][2] = fb[(m0 / 4) % HC_FN_DEPTH];
            const int nx = m0 + 4 * (HC_FN_DEPTH - 1);      // the batch that refills the ring
            if (nx < HC_MIX) fn_load(a, nx, d, fb[(nx / 4) % HC_FN_DEPTH]);
#pragma unroll
            for (int mm = 0; mm < 4; ++mm)
                for (int tt = 0; tt < HC_TG; ++tt) {
                    float p = 0.f;
                    for (int k = 0; k < HC_MULT; ++k)
                        for (int dd = 0; dd < 2; ++dd) p += T.s[tt][k][dd] * f[mm][k][dd];
                    HC_ROW(sh, tid)[tt * 26 + m0 + mm] = p;
                }
        }
    }
    if (!a.fn)
        for (int tt = 0; tt < HC_TG; ++tt)
            for (int m = 0; m < HC_MIX; ++m) HC_ROW(sh, tid)[tt * 26 + m] = 0.f;
}

// Phase 2: column sums over the 256 threads (fixed order) -> part[t][ch][26].
// the same sum for push builds (a separate copy keeps the v9 builds byte-identical)
DEV float phase2_sum(int tid, const Shared& sh) {
    float s0 = 0.f, s1 = 0.f, s2 = 0.f, s3 = 0.f;
    for (int r = 0; r < HC_THREADS; r += 4) {
        s0 += HC_ROW(sh, r + 0)[tid]; s1 += HC_ROW(sh, r + 1)[tid];
        s2 += HC_ROW(sh, r + 2)[tid]; s3 += HC_ROW(sh, r + 3)[tid];
    }
    return (s0 + s1) + (s2 + s3);
}
DEV void phase2(const Dsv41HcSeamArgs& a, int g, int ch, int tid, Shared& sh) {   // v9 code, unchanged
    if (tid >= HC_RED) return;
    const int tt = tid / 26, i = tid % 26, t = g * HC_TG + tt;
    float s0 = 0.f, s1 = 0.f, s2 = 0.f, s3 = 0.f;
    for (int r = 0; r < HC_THREADS; r += 4) {
        s0 += HC_ROW(sh, r + 0)[tid]; s1 += HC_ROW(sh, r + 1)[tid];
        s2 += HC_ROW(sh, r + 2)[tid]; s3 += HC_ROW(sh, r + 3)[tid];
    }
    if (t < a.M) a.part[((long long)t * HC_NCH + ch) * 26 + i] = (s0 + s1) + (s2 + s3);
}

#ifndef HC_PUSH
#define HC_PUSH 0
#endif
#if HC_PUSH
// v10: the group's last chunk (ch = HC_NCH - 1, the highest workgroup ids of the group, so
// every chunk it waits for was dispatched before it) takes the other chunks' partials from the part
// slots instead of an atomic counter and a reload: one poll round trip in place of the store-ack wait,
// the counter round trip and the part load. Its own sums stay in LDS. pc[tt][c][26] reuses sh.red (dead
// after phase 2) and is summed in the v9 order, so every output is bit-identical to v9.
#if HC_BIG
#define HC_PC(sh, tt, c, i) ((sh).red[((tt) * HC_NCH + (c)) * 26 + (i)])
#else
#define HC_PC(sh, tt, c, i) ((&(sh).red[0][0])[((tt) * HC_NCH + (c)) * 26 + (i)])
#endif
static_assert(HC_TG * HC_NCH * 26 <= HC_THREADS * (HC_REDW + 1), "pc fits in red");
#define HC_TAKE_W  (HC_TG * (HC_NCH - 1) * 26)                       // words a tail takes
#define HC_TAKE_K  ((HC_TAKE_W + HC_THREADS - 1) / HC_THREADS)       // per thread: 1 (TG 1), 2, 4 (TG 4)
// a pushed word never equals the empty marker (a NaN pattern no sum produces; mapped to the canonical NaN)
DEV uint32_t part_word(float v) {
    uint32_t u; __builtin_memcpy(&u, &v, 4);
    return u == HC_PART_EMPTY ? 0x7fc00000u : u;
}
DEV uint32_t* part_slot(const Dsv41HcSeamArgs& a, int t, int c, int i) {
    return (uint32_t*)a.part + ((long long)t * HC_NCH + c) * 26 + i;
}
#ifdef HC_CPU
extern "C" int part_unfilled, part_overwrite;
int part_unfilled, part_overwrite;
DEV void part_push(uint32_t* p, uint32_t w) { if (*p != HC_PART_EMPTY) part_overwrite = 1; *p = w; }
DEV uint32_t part_ld(uint32_t* p) { return *p; }
DEV void part_arm(uint32_t* p) { *p = HC_PART_EMPTY; }
#else
typedef __attribute__((address_space(1))) uint32_t gu32;
DEV void part_push(uint32_t* p, uint32_t w) { __hip_atomic_store((gu32*)p, w, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT); }
DEV uint32_t part_ld(uint32_t* p) { return __hip_atomic_load((gu32*)p, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT); }
DEV void part_arm(uint32_t* p) { __hip_atomic_store((gu32*)p, HC_PART_EMPTY, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT); }
#endif
// Take this thread's words: issue all loads, then poll only the empty ones (bounded: 2^20 rounds, then
// lamport_err and go on), write them to pc and re-arm.
DEV void take_parts(const Dsv41HcSeamArgs& a, int g, int tid, Shared& sh) {
    uint32_t* p[HC_TAKE_K];
    uint32_t w[HC_TAKE_K];
#pragma unroll
    for (int q = 0; q < HC_TAKE_K; ++q) {
        const int k = tid + q * HC_THREADS;
        const int tt = k / ((HC_NCH - 1) * 26), r = k % ((HC_NCH - 1) * 26), t = g * HC_TG + tt;
        p[q] = k < HC_TAKE_W && t < a.M ? part_slot(a, t, r / 26, r % 26) : nullptr;
        w[q] = p[q] ? part_ld(p[q]) : 0u;
    }
    for (uint32_t n = 0;; ++n) {
        bool pending = false;
#pragma unroll
        for (int q = 0; q < HC_TAKE_K; ++q) pending |= p[q] && w[q] == HC_PART_EMPTY;
        if (!pending) break;
#ifdef HC_CPU
        part_unfilled = 1;                                // the GPU would keep polling
        if (a.lamport_err) *a.lamport_err = 1;
        break;
#else
        if (n == (1u << 20)) {
            if (a.lamport_err) __hip_atomic_store(a.lamport_err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
            break;
        }
#pragma unroll
        for (int q = 0; q < HC_TAKE_K; ++q)
            if (p[q] && w[q] == HC_PART_EMPTY) w[q] = part_ld(p[q]);
#endif
    }
#pragma unroll
    for (int q = 0; q < HC_TAKE_K; ++q) {
        if (!p[q]) continue;
        const int k = tid + q * HC_THREADS;
        const int tt = k / ((HC_NCH - 1) * 26), r = k % ((HC_NCH - 1) * 26);
        float f; __builtin_memcpy(&f, &w[q], 4);
        HC_PC(sh, tt, r / 26, r % 26) = f;
        part_arm(p[q]);
    }
}
#endif

// Phase 3 (last workgroup of the group): mixes, Sinkhorn, coef_out; rms of xB.
DEV void phase3(const Dsv41HcSeamArgs& a, int g, int tid, Shared& sh) {
    if (tid >= HC_TG) return;
    const int t = g * HC_TG + tid;
    if (t >= a.M) { sh.rms[tid] = 0.f; return; }
#if HC_PUSH
    const float* p = &HC_PC(sh, tid, 0, 0);
#else
    const float* p = a.part + (long long)t * HC_NCH * 26;
#endif
    float mixes[HC_MIX], ssq = 0.f, xsq = 0.f;
    for (int m = 0; m < HC_MIX; ++m) mixes[m] = 0.f;
#if HC_PUSH
    // one chunk of LDS loads at a time: fully unrolled, the 260 loads all issue at once and the TG 2 / 4
    // builds pass 256 VGPRs. Same order of additions.
#pragma clang loop unroll(disable)
#endif
    for (int c = 0; c < HC_NCH; ++c) {
        for (int m = 0; m < HC_MIX; ++m) mixes[m] += p[c * 26 + m];
        ssq += p[c * 26 + 24];
        xsq += p[c * 26 + 25];
    }
    sh.rms[tid] = 1.f / sqrtf(xsq * (1.f / HC_DIM) + a.norm_eps);
    if (!a.fn) return;
    const float rs = 1.f / sqrtf(ssq * (1.f / HC_FLAT) + a.norm_eps);
    for (int m = 0; m < HC_MIX; ++m) mixes[m] *= rs;
    float* out = a.coef_out + (long long)t * HC_MIX;
    const float eps = a.hc_eps;
    for (int j = 0; j < 4; ++j) out[j] = sigm(mixes[j] * a.scale[0] + a.base[j]) + eps;
    for (int j = 0; j < 4; ++j) out[4 + j] = 2.f * sigm(mixes[4 + j] * a.scale[1] + a.base[4 + j]);
    float cm[4][4];
    for (int j = 0; j < 4; ++j)
        for (int k = 0; k < 4; ++k) cm[j][k] = mixes[8 + 4 * j + k] * a.scale[2] + a.base[8 + 4 * j + k];
    for (int j = 0; j < 4; ++j) {                         // row softmax + eps
        float mx = fmaxf(fmaxf(cm[j][0], cm[j][1]), fmaxf(cm[j][2], cm[j][3])), sum = 0.f;
        for (int k = 0; k < 4; ++k) { cm[j][k] = expf(cm[j][k] - mx); sum += cm[j][k]; }
        for (int k = 0; k < 4; ++k) cm[j][k] = cm[j][k] * inv_pos(sum) + eps;
    }
#ifndef HC_TIME_VARIANT
#define HC_TIME_VARIANT 0
#endif
    for (int it = 0; it < (HC_TIME_VARIANT == 7 ? 0 : a.sinkhorn_iters); ++it) {   // 7: timing only, no Sinkhorn
        if (it > 0)
            for (int j = 0; j < 4; ++j) {                 // row normalize
                const float rsum = cm[j][0] + cm[j][1] + cm[j][2] + cm[j][3];
                for (int k = 0; k < 4; ++k) cm[j][k] = cm[j][k] * inv_pos(rsum + eps);
            }
        for (int k = 0; k < 4; ++k) {                     // column normalize
            const float csum = cm[0][k] + cm[1][k] + cm[2][k] + cm[3][k];
            for (int j = 0; j < 4; ++j) cm[j][k] = cm[j][k] * inv_pos(csum + eps);
        }
    }
    for (int j = 0; j < 4; ++j)
        for (int k = 0; k < 4; ++k) out[8 + 4 * j + k] = cm[j][k];
}

#ifndef HC_P3PAR
#define HC_P3PAR 0
#endif
#if HC_P3PAR
// v2i: phase 3 with one half wave (16 lanes) per token instead of one thread. Lane j sums the
// chunk values of mix 8 + j (its Sinkhorn entry, row j >> 2, column j & 3), lanes 0..7 also mix j, every lane
// ssq and xsq (each sum from 0 in chunk order, as phase3). Row values come from DPP quad broadcasts, column
// values from permlane16, each added in the order phase3 uses, so coef_out and rms are bit-identical.
// Needs HC_TG * 16 <= HC_THREADS and all 16 lanes of a live token's half wave active (t < M is uniform per
// half wave). The CPU model runs the same arithmetic lane by lane from arrays.
static_assert(HC_TG * 16 <= HC_THREADS, "one half wave per token");
DEV float p3_csum(const Shared& sh, int tt, int m) {
    float s = 0.f;
    for (int c = 0; c < HC_NCH; ++c) s += HC_PC(sh, tt, c, m);
    return s;
}
#ifdef HC_CPU
// x[16] in lane order -> the lane values of each DPP / permlane source, added in phase3's order
static float p3_row(const float* x, int j, bool sum) {
    const float* q = x + (j & ~3);
    return sum ? ((q[0] + q[1]) + q[2]) + q[3] : fmaxf(fmaxf(q[0], q[1]), fmaxf(q[2], q[3]));
}
static float p3_col(const float* x, int j) {
    const int k = j & 3;
    return ((x[k] + x[4 + k]) + x[8 + k]) + x[12 + k];
}
DEV void phase3_par(const Dsv41HcSeamArgs& a, int g, int tid, Shared& sh) {
    if (tid) return;                                      // the whole group at tid 0
    for (int tt = 0; tt < HC_TG; ++tt) {
        const int t = g * HC_TG + tt;
        if (t >= a.M) { sh.rms[tt] = 0.f; continue; }
        const float ssq = p3_csum(sh, tt, 24), xsq = p3_csum(sh, tt, 25);
        sh.rms[tt] = 1.f / sqrtf(xsq * (1.f / HC_DIM) + a.norm_eps);
        if (!a.fn) continue;
        const float rs = 1.f / sqrtf(ssq * (1.f / HC_FLAT) + a.norm_eps);
        float* out = a.coef_out + (long long)t * HC_MIX;
        const float eps = a.hc_eps;
        float x[16], e[16], cm[16];
        for (int j = 0; j < 16; ++j) {
            if (j < 8) {
                const float mj = p3_csum(sh, tt, j) * rs;
                out[j] = j < 4 ? sigm(mj * a.scale[0] + a.base[j]) + eps : 2.f * sigm(mj * a.scale[1] + a.base[j]);
            }
            const float mm = p3_csum(sh, tt, 8 + j) * rs;
            x[j] = mm * a.scale[2] + a.base[8 + j];
        }
        for (int j = 0; j < 16; ++j) e[j] = expf(x[j] - p3_row(x, j, false));
        for (int j = 0; j < 16; ++j) cm[j] = e[j] * inv_pos(p3_row(e, j, true)) + eps;
        for (int it = 0; it < a.sinkhorn_iters; ++it) {
            float y[16];
            if (it > 0) {
                for (int j = 0; j < 16; ++j) y[j] = cm[j] * inv_pos(p3_row(cm, j, true) + eps);
                for (int j = 0; j < 16; ++j) cm[j] = y[j];
            }
            for (int j = 0; j < 16; ++j) y[j] = cm[j] * inv_pos(p3_col(cm, j) + eps);
            for (int j = 0; j < 16; ++j) cm[j] = y[j];
        }
        for (int j = 0; j < 16; ++j) out[8 + j] = cm[j];
    }
}
#else
template <int C> DEV float p3_quad(float x) {        // lane C of this lane's quad (quad_perm C,C,C,C)
    return __builtin_bit_cast(float, __builtin_amdgcn_mov_dpp(__builtin_bit_cast(int, x), C * 0x55, 15, 15, false));
}
DEV float p3_lane16(float x, uint32_t sel) {          // lane sel[j] of this lane's row of 16 (permlane16)
    const uint32_t w = __builtin_bit_cast(uint32_t, x);
    return __builtin_bit_cast(float, __builtin_amdgcn_permlane16(w, w, sel, sel, false, false));
}
DEV float p3_rowsum(float x) { return ((p3_quad<0>(x) + p3_quad<1>(x)) + p3_quad<2>(x)) + p3_quad<3>(x); }
DEV float p3_colsum(float x) {                        // rows 0..3 of this lane's column, in row order
    return ((p3_lane16(x, 0x32103210u) + p3_lane16(x, 0x76547654u)) + p3_lane16(x, 0xba98ba98u)) + p3_lane16(x, 0xfedcfedcu);
}
DEV void phase3_par(const Dsv41HcSeamArgs& a, int g, int tid, Shared& sh) {
    if (tid >= HC_TG * 16) return;
    const int tt = tid >> 4, j = tid & 15, t = g * HC_TG + tt;
    if (t >= a.M) { if (j == 0) sh.rms[tt] = 0.f; return; }
    float sA = 0.f, sB = 0.f, ssq = 0.f, xsq = 0.f;
#pragma unroll
    for (int c = 0; c < HC_NCH; ++c) {
        sA += HC_PC(sh, tt, c, 8 + j);
        if (j < 8) sB += HC_PC(sh, tt, c, j);
        ssq += HC_PC(sh, tt, c, 24);
        xsq += HC_PC(sh, tt, c, 25);
    }
    const float rms = 1.f / sqrtf(xsq * (1.f / HC_DIM) + a.norm_eps);
    if (j == 0) sh.rms[tt] = rms;
#if defined(HC_TIME_VARIANT) && HC_TIME_VARIANT == 5
    asm volatile("" : : "v"(rms));
#endif
    if (!a.fn) return;
    const float rs = 1.f / sqrtf(ssq * (1.f / HC_FLAT) + a.norm_eps);
    float* out = a.coef_out + (long long)t * HC_MIX;
    const float eps = a.hc_eps;
    if (j < 8) {
        const float mj = sB * rs;
        out[j] = j < 4 ? sigm(mj * a.scale[0] + a.base[j]) + eps : 2.f * sigm(mj * a.scale[1] + a.base[j]);
    }
    const float mm = sA * rs;
    const float x = mm * a.scale[2] + a.base[8 + j];
    const float mx = fmaxf(fmaxf(p3_quad<0>(x), p3_quad<1>(x)), fmaxf(p3_quad<2>(x), p3_quad<3>(x)));
    const float e = expf(x - mx);
    float cm = e * inv_pos(p3_rowsum(e)) + eps;
#ifndef HC_TIME_VARIANT
#define HC_TIME_VARIANT 0
#endif
    for (int it = 0; it < (HC_TIME_VARIANT == 7 ? 0 : a.sinkhorn_iters); ++it) {
        if (it > 0) cm = cm * inv_pos(p3_rowsum(cm) + eps);
        cm = cm * inv_pos(p3_colsum(cm) + eps);
    }
    out[8 + j] = cm;
}
#endif
#endif

// small-group builds (TG 1 / 2 / 4): HC_P3PAR selects the half-wave phase 3 there too (bit-identical)
#if HC_P3PAR
#define HC_PHASE3 phase3_par
#else
#define HC_PHASE3 phase3
#endif

// Max over the 16 lanes of a half wave (DPP row_xmask 1, 2, 4, 8; the CPU runs 32 lanes cooperatively).
#ifdef HC_CPU
#include "dsv41_router_wave_cpu.h"
DEV float max16(float v, int lane) {
    for (int m = 1; m < 16; m <<= 1) {
        uint32_t u; __builtin_memcpy(&u, &v, 4);
        u = wave::exchange(1, u, (uint32_t)(lane ^ m));
        float o; __builtin_memcpy(&o, &u, 4);
        v = fmaxf(v, o);
    }
    return v;
}
#else
template <int M> DEV float xmask(float v) {
    return __builtin_bit_cast(float, __builtin_amdgcn_mov_dpp(__builtin_bit_cast(int, v), 0x160 + M, 15, 15, false));
}
DEV float max16(float v, int) {
    v = fmaxf(v, xmask<1>(v)); v = fmaxf(v, xmask<2>(v));
    v = fmaxf(v, xmask<4>(v)); v = fmaxf(v, xmask<8>(v));
    return v;
}
#endif

// Phase 4 (last workgroup): RMSNorm + MXFP8 quant. A 32-column group is one half wave: lane j of
// the half owns columns 2j, 2j+1 (4-byte loads and stores, coalesced), the group amax is a 16-lane
// max. Each thread first issues all its 40 xb / norm_w loads (one memory round trip; GPU 10:44: the
// pass-by-pass version spent 26 us waiting on 40 dependent L2 loads), then computes. The GPU encodes
// e4m3 with v_cvt_pk_fp8_f32 (RNE; the input is clamped to +-448, so no saturation case), the CPU
// model with f2e4m3 (HC_SW_FP8=1 selects it on the GPU too).
#define HC_P4_PASSES (HC_TG * (HC_DIM / 32) / (HC_THREADS / 16))   // 40 groups per half wave
static_assert(HC_TG * (HC_DIM / 32) % (HC_THREADS / 16) == 0, "phase 4 passes");
#define HC_P4_NW ((HC_DIM / 32) / (HC_THREADS / 16))                // 10 passes per token
static_assert((HC_DIM / 32) % (HC_THREADS / 16) == 0, "a token's groups split evenly over the half waves");
DEV void phase4(const Dsv41HcSeamArgs& a, int g, int tid, Shared& sh) {
    if (!a.norm_w) return;                                // post only (Engram HC_POST)
    const int lane = tid & 31, j = lane & 15, h = tid >> 4;
    // pass p and p + HC_P4_NW cover the same columns of the next token: HC_P4_NW norm_w words per thread
    //
    uint32_t xw[HC_P4_PASSES], nw[HC_P4_NW];
#pragma unroll
    for (int p = 0; p < HC_P4_PASSES; ++p) {
        const int it0 = h + p * (HC_THREADS / 16);
        const int tt = it0 / (HC_DIM / 32), grp = it0 % (HC_DIM / 32), t = g * HC_TG + tt;
        const int d = grp * 32 + 2 * j;
        xw[p] = t < a.M ? *(const uint32_t*)(a.xb + (long long)t * HC_DIM + d) : 0u;
        if (p < HC_P4_NW) nw[p] = *(const uint32_t*)(a.norm_w + d);
    }
#pragma unroll
    for (int p = 0; p < HC_P4_PASSES; ++p) {
        const int it0 = h + p * (HC_THREADS / 16);
        const int tt = it0 / (HC_DIM / 32), grp = it0 % (HC_DIM / 32), t = g * HC_TG + tt;
        const bool live = t < a.M;                        // the half wave's max still runs (all lanes active)
        const int d = grp * 32 + 2 * j;
        const float rms = sh.rms[tt];
        float y[2], amax = 0.f;
        for (int i = 0; i < 2; ++i) {
            const float x = bf2f((uint16_t)(xw[p] >> (16 * i)));
            y[i] = bfr(bf2f((uint16_t)(nw[p % HC_P4_NW] >> (16 * i))) * (x * rms));
            amax = fmaxf(amax, fabsf(y[i]));
        }
        if (live && a.xn) *(uint32_t*)(a.xn + (long long)t * HC_DIM + d) = (uint32_t)f2bf(y[0]) | ((uint32_t)f2bf(y[1]) << 16);
        amax = max16(live ? amax : 0.f, lane);
        if (!live) continue;
        const int e = ue8m0_exp(amax);          // amax >= 1e-4 floor: e in [-22, 128]
        // 2^-e from its exponent bits, equal to ldexpf(1, -e) for -e in [-126, 127]
        const float inv = __builtin_bit_cast(float, (uint32_t)(127 - e) << 23);
        const float q0 = fminf(fmaxf(y[0] * inv, -448.f), 448.f), q1 = fminf(fmaxf(y[1] * inv, -448.f), 448.f);
#if defined(HC_CPU) || HC_SW_FP8
        const uint16_t qq = (uint16_t)(f2e4m3(q0) | ((uint16_t)f2e4m3(q1) << 8));
#else
        const uint16_t qq = (uint16_t)__builtin_amdgcn_cvt_pk_fp8_f32(q0, q1, 0, false);
#endif
        *(uint16_t*)(a.xq + (long long)t * HC_DIM + d) = qq;
        if (j == 0) a.xs[(long long)t * (HC_DIM / 32) + grp] = (uint8_t)(e + 127);
    }
}


#if HC_BIG
#if !defined(HC_C4) || !HC_C4
static_assert((HC_TG == 16 || HC_TG == 8) && HC_PUSH, "big build: 16 (or 8) tokens per group, v10 push tail");
#endif
static_assert(HC_TG * 26 <= 2 * HC_THREADS, "two chunk values per thread");
// Lamport receive of 4 tokens t0..t0+3 (the v9 receive with a token base): every load first, then
// poll only the empty words (bounded: 2^20 rounds, then lamport_err), then re-arm.
DEV void lamport_take4(const Dsv41HcSeamArgs& a, int t0, int d, uint32_t w[4][HC_MAX_SRC]) {
#if !defined(HC_CPU) || defined(HC_TEST_POLL)
    uint32_t* p[4][HC_MAX_SRC];
#pragma unroll
    for (int tt = 0; tt < 4; ++tt)
#pragma unroll
        for (int s = 0; s < HC_MAX_SRC; ++s) {
            const int t = t0 + tt;
            p[tt][s] = s < a.n_src && t < a.M ? (uint32_t*)a.src[s] + (((long long)t * a.src_ld + d) >> 1) : nullptr;
            w[tt][s] = p[tt][s] ? lam_ld(p[tt][s]) : HC_LAMPORT_EMPTY;
        }
    for (uint32_t n = 0;; ++n) {
        bool pending = false;
#pragma unroll
        for (int tt = 0; tt < 4; ++tt)
#pragma unroll
            for (int s = 0; s < HC_MAX_SRC; ++s)
                pending |= p[tt][s] && ((w[tt][s] & 0xffffu) == 0x8000u || (w[tt][s] >> 16) == 0x8000u);
        if (!pending) break;
        if (n == (1u << 20)) {
            if (a.lamport_err) __hip_atomic_store(a.lamport_err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
            break;
        }
#pragma unroll
        for (int tt = 0; tt < 4; ++tt)
#pragma unroll
            for (int s = 0; s < HC_MAX_SRC; ++s)
                if (p[tt][s] && ((w[tt][s] & 0xffffu) == 0x8000u || (w[tt][s] >> 16) == 0x8000u))
                    w[tt][s] = lam_ld(p[tt][s]);
    }
#pragma unroll
    for (int tt = 0; tt < 4; ++tt)
#pragma unroll
        for (int s = 0; s < HC_MAX_SRC; ++s)
            if (p[tt][s]) __hip_atomic_store(p[tt][s], HC_LAMPORT_EMPTY, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
#else
    for (int tt = 0; tt < 4; ++tt)
        for (int s = 0; s < HC_MAX_SRC; ++s) {
            const int t = t0 + tt;
            w[tt][s] = HC_LAMPORT_EMPTY;
            if (s < a.n_src && t < a.M)
                w[tt][s] = lamport_take((uint32_t*)a.src[s] + (((long long)t * a.src_ld + d) >> 1), a.lamport_err);
        }
#endif
}

#ifndef HC_P1PRE
#define HC_P1PRE 0
#endif
#if HC_P1PRE
DEV void lam_ptrs4(const Dsv41HcSeamArgs& a, int t0, int d, uint32_t* p[4][HC_MAX_SRC]) {
#pragma unroll
    for (int tt = 0; tt < 4; ++tt)
#pragma unroll
        for (int s = 0; s < HC_MAX_SRC; ++s) {
            const int t = t0 + tt;
            p[tt][s] = s < a.n_src && t < a.M ? (uint32_t*)a.src[s] + (((long long)t * a.src_ld + d) >> 1) : nullptr;
        }
}
// first load of the 4 tokens' words (no wait): HC_P1PRE issues it one sub ahead
DEV void lamport_issue4(const Dsv41HcSeamArgs& a, int t0, int d, uint32_t w[4][HC_MAX_SRC]) {
#if !defined(HC_CPU) || defined(HC_TEST_POLL)
    uint32_t* p[4][HC_MAX_SRC];
    lam_ptrs4(a, t0, d, p);
#pragma unroll
    for (int tt = 0; tt < 4; ++tt)
#pragma unroll
        for (int s = 0; s < HC_MAX_SRC; ++s) w[tt][s] = p[tt][s] ? lam_ld(p[tt][s]) : HC_LAMPORT_EMPTY;
#else
    (void)a; (void)t0; (void)d; (void)w;
#endif
}
// poll the still-empty words (bounded), then re-arm
DEV void lamport_finish4(const Dsv41HcSeamArgs& a, int t0, int d, uint32_t w[4][HC_MAX_SRC]) {
#if !defined(HC_CPU) || defined(HC_TEST_POLL)
    uint32_t* p[4][HC_MAX_SRC];
    lam_ptrs4(a, t0, d, p);
    for (uint32_t n = 0;; ++n) {
        bool pending = false;
#pragma unroll
        for (int tt = 0; tt < 4; ++tt)
#pragma unroll
            for (int s = 0; s < HC_MAX_SRC; ++s)
                pending |= p[tt][s] && ((w[tt][s] & 0xffffu) == 0x8000u || (w[tt][s] >> 16) == 0x8000u);
        if (!pending) break;
        if (n == (1u << 20)) {
            if (a.lamport_err) __hip_atomic_store(a.lamport_err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
            break;
        }
#pragma unroll
        for (int tt = 0; tt < 4; ++tt)
#pragma unroll
            for (int s = 0; s < HC_MAX_SRC; ++s)
                if (p[tt][s] && ((w[tt][s] & 0xffffu) == 0x8000u || (w[tt][s] >> 16) == 0x8000u))
                    w[tt][s] = lam_ld(p[tt][s]);
    }
#pragma unroll
    for (int tt = 0; tt < 4; ++tt)
#pragma unroll
        for (int s = 0; s < HC_MAX_SRC; ++s)
            if (p[tt][s]) __hip_atomic_store(p[tt][s], HC_LAMPORT_EMPTY, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
#else
    for (int tt = 0; tt < 4; ++tt)
        for (int s = 0; s < HC_MAX_SRC; ++s) {
            const int t = t0 + tt;
            w[tt][s] = HC_LAMPORT_EMPTY;
            if (s < a.n_src && t < a.M)
                w[tt][s] = lamport_take((uint32_t*)a.src[s] + (((long long)t * a.src_ld + d) >> 1), a.lamport_err);
        }
#endif
}
#endif

// HC_P1PRE: phase 1 issues the next 4 tokens' Lamport words and R words before the
// current 4 tokens' poll and arithmetic (GPU 15:2x: phase 1 of the big build 92 us, 4 dependent rounds of
// 2 round trips each). R is taken as 32-bit pairs; the arithmetic and every output are unchanged.
#if HC_P1PRE
struct P1Pre { uint32_t lw[4][HC_MAX_SRC]; uint32_t rw[4][HC_MULT]; };
DEV void p1_issue(const Dsv41HcSeamArgs& a, int t0, int d, bool lam, P1Pre& q) {
    if (lam) lamport_issue4(a, t0, d, q.lw);
#pragma unroll
    for (int t4 = 0; t4 < 4; ++t4)
#pragma unroll
        for (int j = 0; j < HC_MULT; ++j)
            q.rw[t4][j] = t0 + t4 < a.M ? *(const uint32_t*)(a.R + ((long long)(t0 + t4) * HC_MULT + j) * HC_DIM + d) : 0u;
}
#endif

// Phase 1: S, xB (the v9 arithmetic, 4 tokens at a time), S into the LDS tile, ssq / xsq into red.
DEV void phase1_big(const Dsv41HcSeamArgs& a, int g, int ch, int tid, Shared& sh, int pass = 0) {
    const int lc = 2 * tid, d = ch * HC_CHUNK + lc;
    const bool ident = (a.src_kind & HC_SRC_IDENTITY) != 0;
    const bool lam = (a.src_kind & HC_SRC_LAMPORT) && !ident;
#if HC_P1PRE
    P1Pre cur;
    p1_issue(a, g * HC_TG, d, lam, cur);
#endif
#pragma unroll 1
    for (int sub = pass * (HC_PT / 4); sub < (pass + 1) * (HC_PT / 4); ++sub) {
        const int t0 = g * HC_TG + sub * 4;
#if HC_P1PRE
        P1Pre nxt;
        if (sub + 1 < HC_TG / 4) p1_issue(a, t0 + 4, d, lam, nxt);   // uniform
        if (lam) lamport_finish4(a, t0, d, cur.lw);
        uint32_t (&lw)[4][HC_MAX_SRC] = cur.lw;
#else
        uint32_t lw[4][HC_MAX_SRC];
        if (lam) lamport_take4(a, t0, d, lw);
#endif
#if HC_P1PRE
#pragma unroll
#endif
        for (int t4 = 0; t4 < 4; ++t4) {
            const int tt = sub * 4 + t4 - pass * HC_PT, t = t0 + t4;   // tt: token of the pass
            if (t >= a.M) {
                for (int k = 0; k < HC_MULT; ++k) sh.st[tt][k * HC_CHUNK + lc] = sh.st[tt][k * HC_CHUNK + lc + 1] = 0;
                HC_ROW(sh, tid)[2 * tt] = 0.f;
                HC_ROW(sh, tid)[2 * tt + 1] = 0.f;
                continue;
            }
            const float* c = a.coef_in + (long long)t * HC_MIX;
            float o[2] = {0.f, 0.f};
            if (ident) {
            } else if (lam) {
                float v0 = 0.f, v1 = 0.f;
#if HC_P1PRE
#pragma unroll
                for (int s = 0; s < HC_MAX_SRC; ++s) {           // static indices: cur stays in registers
                    if (s >= a.n_src) break;
#else
                for (int s = 0; s < a.n_src; ++s) {
#endif
                    const uint32_t w = lw[t4][s];
                    v0 += bf2f((uint16_t)(w & 0xffffu));
                    v1 += bf2f((uint16_t)(w >> 16));
                }
                o[0] = bfr(v0);
                o[1] = bfr(v1);
            } else {
                for (int dd = 0; dd < 2; ++dd) {
                    float v = 0.f;
                    for (int s = 0; s < a.n_src; ++s) v += a.src[s][(long long)t * a.src_ld + d + dd];
                    o[dd] = bfr(v);
                }
            }
            float r[HC_MULT][2], sv2[HC_MULT][2];
#if HC_P1PRE
            for (int j = 0; j < HC_MULT; ++j)
                for (int dd = 0; dd < 2; ++dd) r[j][dd] = bf2f((uint16_t)(cur.rw[t4][j] >> (16 * dd)));
#else
            for (int j = 0; j < HC_MULT; ++j)
                for (int dd = 0; dd < 2; ++dd) r[j][dd] = bf2f(a.R[((long long)t * HC_MULT + j) * HC_DIM + d + dd]);
#endif
            float ssq = 0.f;
            for (int k = 0; k < HC_MULT; ++k) {
                uint16_t sb[2];
                for (int dd = 0; dd < 2; ++dd) {
                    float sv;
                    if (ident) {
                        sv = r[k][dd];
                    } else {
                        float mix = c[8 + 0 * 4 + k] * r[0][dd];
                        mix += c[8 + 1 * 4 + k] * r[1][dd];
                        mix += c[8 + 2 * 4 + k] * r[2][dd];
                        mix += c[8 + 3 * 4 + k] * r[3][dd];
                        sv = bfr(c[4 + k] * o[dd] + mix);
                    }
                    sv2[k][dd] = sv;
                    sb[dd] = f2bf(sv);
                    ssq += sv * sv;
                }
                const uint32_t pair = (uint32_t)sb[0] | ((uint32_t)sb[1] << 16);
                if (a.S) *(uint32_t*)(a.S + ((long long)t * HC_MULT + k) * HC_DIM + d) = pair;
                sh.st[tt][k * HC_CHUNK + lc] = sb[0];
                sh.st[tt][k * HC_CHUNK + lc + 1] = sb[1];
            }
            float xsq = 0.f;
            if (a.norm_w) {
                uint16_t xb2[2];
                for (int dd = 0; dd < 2; ++dd) {
                    float x = c[0] * sv2[0][dd];
                    x += c[1] * sv2[1][dd];
                    x += c[2] * sv2[2][dd];
                    x += c[3] * sv2[3][dd];
                    xb2[dd] = f2bf(x);
                    xsq += bf2f(xb2[dd]) * bf2f(xb2[dd]);
                }
                *(uint32_t*)(a.xb + (long long)t * HC_DIM + d) = (uint32_t)xb2[0] | ((uint32_t)xb2[1] << 16);
            }
            HC_ROW(sh, tid)[2 * tt] = ssq;
            HC_ROW(sh, tid)[2 * tt + 1] = xsq;
        }
#if HC_P1PRE
        if (sub + 1 < HC_TG / 4) cur = nxt;
#endif
    }
}

// HC_P1WIDE: phase 1 with 16-byte accesses. GPU 17:11: big5 phase 1 = 58 of 102 us at
// M1024 (~170 MB, ~2.9 TB/s) with 4-byte accesses per lane. Here lane = 8 columns (one 16-byte access per source /
// stream), a wave pair = one token, the workgroup = 4 tokens per step, 4 steps. Lamport words use buffer loads /
// stores with scope SYS. Per 2-column pair the arithmetic is the v9 code, and each pair's ssq / xsq goes to the
// red row of the thread that owned the pair before (col / 2): red, st and every later sum are unchanged, so the
// outputs are bit-identical to v2c.
#ifndef HC_P1WIDE
#define HC_P1WIDE 0
#endif
#if HC_P1WIDE
#if HC_P2PASS || HC_P1PRE || !HC_BIG || (HC_TG != 16 && HC_TG != 8 && !(defined(HC_C4) && HC_C4))
#error "HC_P1WIDE: on top of v2c / v2e (TG 16 or 8, no P1PRE / P2PASS)"
#endif
struct W4 { uint32_t x[4]; };
#ifdef HC_CPU
DEV W4 w4_ld(const void* p) { W4 v; __builtin_memcpy(&v, p, 16); return v; }
DEV void w4_st(void* p, const W4& v) { __builtin_memcpy(p, &v, 16); }
#else
typedef uint32_t hc_w4v __attribute__((ext_vector_type(4)));
DEV W4 w4_ld(const void* p) { const hc_w4v v = *(const hc_w4v*)p; W4 r = {{v[0], v[1], v[2], v[3]}}; return r; }
DEV void w4_st(void* p, const W4& v) { *(hc_w4v*)p = hc_w4v{v.x[0], v.x[1], v.x[2], v.x[3]}; }
#define HC_BUF_CFG 0x31004000u                 // gfx12 raw buffer word 3 (as opus buffer_default_config)
#define HC_SCOPE_SYS 24                        // cpol scope field [4:3] = SYS
DEV W4 w4_ld_sys(const void* base, uint32_t off) {
    const __amdgpu_buffer_rsrc_t r = __builtin_amdgcn_make_buffer_rsrc(const_cast<void*>(base), 0, 0x7fffffff, HC_BUF_CFG);
    const hc_w4v v = __builtin_amdgcn_raw_buffer_load_b128(r, off, 0, HC_SCOPE_SYS);
    W4 o = {{v[0], v[1], v[2], v[3]}}; return o;
}
DEV void w4_st_sys(void* base, uint32_t off, const W4& v) {
    const __amdgpu_buffer_rsrc_t r = __builtin_amdgcn_make_buffer_rsrc(base, 0, 0x7fffffff, HC_BUF_CFG);
    __builtin_amdgcn_raw_buffer_store_b128(hc_w4v{v.x[0], v.x[1], v.x[2], v.x[3]}, r, off, 0, HC_SCOPE_SYS);
}
#endif
DEV bool w4_empty(const W4& v) {
    bool e = false;
#pragma unroll
    for (int i = 0; i < 4; ++i) e |= (v.x[i] & 0xffffu) == 0x8000u || (v.x[i] >> 16) == 0x8000u;
    return e;
}
// HC_WIDEPRE (HC_WIDE builds): all phase 1 loads of the workgroup's tokens go out before the first wait
#ifndef HC_WIDEPRE
#define HC_WIDEPRE 0
#endif
// the lane's 8 Lamport columns of token t from every source: load all, poll the empty ones (bounded), re-arm
// (have: the caller issued the first load of every source already; the poll below reloads the empty ones as before)
DEV void lamport_take_w(const Dsv41HcSeamArgs& a, int t, int d0, W4 (&lw)[HC_MAX_SRC], bool have = false) {
#ifdef HC_CPU
    (void)have;
    for (int s = 0; s < HC_MAX_SRC; ++s) {
        if (s >= a.n_src) break;
        uint32_t* p = (uint32_t*)a.src[s] + (((long long)t * a.src_ld + d0) >> 1);
        for (int i = 0; i < 4; ++i) lw[s].x[i] = lamport_take(p + i, a.lamport_err);
    }
#else
    const uint32_t off = (uint32_t)(((long long)t * a.src_ld + d0) * 2);   // bytes; a slot buffer is < 2 GB
#pragma unroll
    for (int s = 0; s < HC_MAX_SRC; ++s) {
        if (have || s >= a.n_src) break;
        lw[s] = w4_ld_sys(a.src[s], off);
    }
    for (uint32_t n = 0;; ++n) {
        bool pending = false;
#if HC_WIDEPRE && !defined(HC_CPU)
        asm volatile("" : : : "memory");                  // the reload below must not be taken for the first load again
#endif
#pragma unroll
        for (int s = 0; s < HC_MAX_SRC; ++s) {
            if (s >= a.n_src) break;
            pending |= w4_empty(lw[s]);
        }
        if (!pending) break;
        if (n == (1u << 20)) {
            if (a.lamport_err) __hip_atomic_store(a.lamport_err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
            break;
        }
#pragma unroll
        for (int s = 0; s < HC_MAX_SRC; ++s) {
            if (s >= a.n_src) break;
            if (w4_empty(lw[s])) lw[s] = w4_ld_sys(a.src[s], off);
        }
    }
    const W4 e = {{HC_LAMPORT_EMPTY, HC_LAMPORT_EMPTY, HC_LAMPORT_EMPTY, HC_LAMPORT_EMPTY}};
#pragma unroll
    for (int s = 0; s < HC_MAX_SRC; ++s) {
        if (s >= a.n_src) break;
        w4_st_sys((void*)a.src[s], off, e);
    }
#endif
}
DEV void phase1_wide(const Dsv41HcSeamArgs& a, int g, int ch, int tid, Shared& sh) {
    const int w = tid >> 5, lane = tid & 31, ts = w >> 1;
    const int col0 = (w & 1) * 256 + lane * 8, d0 = ch * HC_CHUNK + col0;   // 8 columns: pairs of threads col0/2..+3
    const int tid0 = col0 >> 1;
    const bool ident = (a.src_kind & HC_SRC_IDENTITY) != 0;
    const bool lam = (a.src_kind & HC_SRC_LAMPORT) && !ident;
#if HC_WIDEPRE
    // a dead token (t >= M) reads the last live token's words instead: a harmless read, no branch, values unused
    W4 lwp[HC_TG / 4][HC_MAX_SRC], rwp[HC_TG / 4][HC_MULT];
#pragma unroll
    for (int it = 0; it < HC_TG / 4; ++it) {
        const int t0 = g * HC_TG + it * 4 + ts, t = t0 < a.M ? t0 : a.M - 1;
#pragma unroll
        for (int j = 0; j < HC_MULT; ++j) rwp[it][j] = w4_ld(a.R + ((long long)t * HC_MULT + j) * HC_DIM + d0);
#ifndef HC_CPU
#pragma unroll
        for (int s = 0; s < HC_MAX_SRC; ++s) lwp[it][s] = w4_ld_sys(a.src[s], (uint32_t)(((long long)t * a.src_ld + d0) * 2));
#endif
    }
#pragma unroll
#else
#pragma unroll 1
#endif
    for (int it = 0; it < HC_TG / 4; ++it) {
        const int tt = it * 4 + ts, t = g * HC_TG + tt;
        if (t >= a.M) {
            const W4 z = {{0u, 0u, 0u, 0u}};
            for (int k = 0; k < HC_MULT; ++k) w4_st(&sh.st[tt][k * HC_CHUNK + col0], z);
            for (int p = 0; p < 4; ++p) { HC_ROW(sh, tid0 + p)[2 * tt] = 0.f; HC_ROW(sh, tid0 + p)[2 * tt + 1] = 0.f; }
            continue;
        }
        const float* c = a.coef_in + (long long)t * HC_MIX;
#if HC_WIDEPRE
        W4 (&lw)[HC_MAX_SRC] = lwp[it], (&rw)[HC_MULT] = rwp[it];
        lamport_take_w(a, t, d0, lw, true);
#else
        W4 lw[HC_MAX_SRC], rw[HC_MULT];
        for (int j = 0; j < HC_MULT; ++j) rw[j] = w4_ld(a.R + ((long long)t * HC_MULT + j) * HC_DIM + d0);
        if (lam) lamport_take_w(a, t, d0, lw);
#endif
        float fs[8] = {0.f, 0.f, 0.f, 0.f, 0.f, 0.f, 0.f, 0.f};   // f32 partials: column sums in source order
        if (!lam && !ident) {                             // 2 x 16 bytes per source
            for (int s = 0; s < a.n_src; ++s) {
                const float* q = a.src[s] + (long long)t * a.src_ld + d0;
                const W4 u0 = w4_ld(q), u1 = w4_ld(q + 4);
#pragma unroll
                for (int e = 0; e < 4; ++e) {
                    float f0, f1;
                    __builtin_memcpy(&f0, &u0.x[e], 4); __builtin_memcpy(&f1, &u1.x[e], 4);
                    fs[e] += f0; fs[4 + e] += f1;
                }
            }
        }
        W4 sw[HC_MULT], xbw = {{0u, 0u, 0u, 0u}};
#pragma unroll
        for (int p = 0; p < 4; ++p) {
            float o[2] = {0.f, 0.f};
            if (ident) {
            } else if (lam) {
                float v0 = 0.f, v1 = 0.f;
#pragma unroll
                for (int s = 0; s < HC_MAX_SRC; ++s) {
                    if (s >= a.n_src) break;
                    const uint32_t wd = lw[s].x[p];
                    v0 += bf2f((uint16_t)(wd & 0xffffu));
                    v1 += bf2f((uint16_t)(wd >> 16));
                }
                o[0] = bfr(v0);
                o[1] = bfr(v1);
            } else {
                for (int dd = 0; dd < 2; ++dd) o[dd] = bfr(fs[2 * p + dd]);   // v = 0, += src[s] in order: the v9 sum
            }
            float r[HC_MULT][2], sv2[HC_MULT][2];
            for (int j = 0; j < HC_MULT; ++j)
                for (int dd = 0; dd < 2; ++dd) r[j][dd] = bf2f((uint16_t)(rw[j].x[p] >> (16 * dd)));
            float ssq = 0.f;
            for (int k = 0; k < HC_MULT; ++k) {
                uint16_t sb[2];
                for (int dd = 0; dd < 2; ++dd) {
                    float sv;
                    if (ident) {
                        sv = r[k][dd];
                    } else {
                        float mix = c[8 + 0 * 4 + k] * r[0][dd];
                        mix += c[8 + 1 * 4 + k] * r[1][dd];
                        mix += c[8 + 2 * 4 + k] * r[2][dd];
                        mix += c[8 + 3 * 4 + k] * r[3][dd];
                        sv = bfr(c[4 + k] * o[dd] + mix);
                    }
                    sv2[k][dd] = sv;
                    sb[dd] = f2bf(sv);
                    ssq += sv * sv;
                }
                sw[k].x[p] = (uint32_t)sb[0] | ((uint32_t)sb[1] << 16);
            }
            float xsq = 0.f;
            if (a.norm_w) {
                uint16_t xb2[2];
                for (int dd = 0; dd < 2; ++dd) {
                    float x = c[0] * sv2[0][dd];
                    x += c[1] * sv2[1][dd];
                    x += c[2] * sv2[2][dd];
                    x += c[3] * sv2[3][dd];
                    xb2[dd] = f2bf(x);
                    xsq += bf2f(xb2[dd]) * bf2f(xb2[dd]);
                }
                xbw.x[p] = (uint32_t)xb2[0] | ((uint32_t)xb2[1] << 16);
            }
            HC_ROW(sh, tid0 + p)[2 * tt] = ssq;
            HC_ROW(sh, tid0 + p)[2 * tt + 1] = xsq;
        }
        for (int k = 0; k < HC_MULT; ++k) {
            if (a.S) w4_st(a.S + ((long long)t * HC_MULT + k) * HC_DIM + d0, sw[k]);
            w4_st(&sh.st[tt][k * HC_CHUNK + col0], sw[k]);
        }
        if (a.norm_w) w4_st(a.xb + (long long)t * HC_DIM + d0, xbw);
    }
}
#endif

// Mixes of the chunk: wave w takes stream w / 2, columns (w % 2) * 256 .. +256 of the chunk, i.e. 256 K
// values in 64 steps of v_wmma_f32_16x16x4_f32 for each of two mix tiles (0..15, 16..23 + 8 unused).
// A[token r][K] = S tile, B[K][mix n] = fn. In K step j of group q, lane half h, element e both operands
// hold K = q * 16 + 8 h + 2 j + e (A and B take K from the lane half and register in the same way, so
// any common K order gives the same product). D: lane (n = lane % 16, half h) register v is token 8 h + v.
#ifdef HC_CPU
DEV void mixes_wave(const Dsv41HcSeamArgs& a, int ch, int w, Shared& sh) {
    const int k = w >> 1, lc0 = (w & 1) * 256;
    for (int m = 0; m < HC_MIX; ++m)
        for (int r = 0; r < HC_PT; ++r) {
            const float* f = a.fn + (long long)m * HC_FLAT + k * HC_DIM + ch * HC_CHUNK + lc0;
            const uint16_t* sa = &sh.st[r][k * HC_CHUNK + lc0];
            float acc = 0.f;
            for (int q = 0; q < 16; ++q)
                for (int j = 0; j < 4; ++j) {
                    float st4 = 0.f;
                    for (int h = 0; h < 2; ++h)
                        for (int e = 0; e < 2; ++e) {
                            const int kk = q * 16 + 8 * h + 2 * j + e;
                            st4 += bf2f(sa[kk]) * f[kk];
                        }
                    acc += st4;
                }
            HC_MX(sh, w, m, r) = acc;
        }
}
#else
typedef float hc_v2f __attribute__((ext_vector_type(2)));
typedef float hc_v4f __attribute__((ext_vector_type(4)));
typedef float hc_v8f __attribute__((ext_vector_type(8)));
typedef uint32_t hc_v4u __attribute__((ext_vector_type(4)));
DEV void mixes_wave(const Dsv41HcSeamArgs& a, int ch, int w, int lane, Shared& sh) {
    const int r = lane & 15, h = lane >> 4, k = w >> 1, lc0 = (w & 1) * 256;
    const long long col = (long long)k * HC_DIM + ch * HC_CHUNK + lc0 + 8 * h;
    const float* f0 = a.fn + (long long)r * HC_FLAT + col;                // mix r
    const float* f1 = a.fn + (long long)(16 + (r & 7)) * HC_FLAT + col;   // mix 16 + r (lanes r >= 8: zero)
    const bool b1 = r < 8;
    const uint16_t* sa = &sh.st[r % HC_PT][k * HC_CHUNK + lc0 + 8 * h];   // HC_P2PASS: rows 8..15 repeat 0..7 (unused)
    hc_v8f c0 = {}, c1 = {};
#pragma unroll 4
    for (int q = 0; q < 16; ++q) {
        const hc_v4u av = *(const hc_v4u*)(sa + q * 16);
        const hc_v4f x0 = *(const hc_v4f*)(f0 + q * 16), x1 = *(const hc_v4f*)(f0 + q * 16 + 4);
        hc_v4f y0 = *(const hc_v4f*)(f1 + q * 16), y1 = *(const hc_v4f*)(f1 + q * 16 + 4);
        if (!b1) { y0 = hc_v4f{}; y1 = hc_v4f{}; }
#pragma unroll
        for (int j = 0; j < 4; ++j) {
            const hc_v2f A = {bf2f((uint16_t)(av[j] & 0xffffu)), bf2f((uint16_t)(av[j] >> 16))};
            const hc_v2f B0 = j < 2 ? hc_v2f{x0[2 * j], x0[2 * j + 1]} : hc_v2f{x1[2 * j - 4], x1[2 * j - 3]};
            const hc_v2f B1 = j < 2 ? hc_v2f{y0[2 * j], y0[2 * j + 1]} : hc_v2f{y1[2 * j - 4], y1[2 * j - 3]};
            c0 = __builtin_amdgcn_wmma_f32_16x16x4_f32(false, A, false, B0, (short)0, c0, false, false);
            c1 = __builtin_amdgcn_wmma_f32_16x16x4_f32(false, A, false, B1, (short)0, c1, false, false);
        }
    }
    if (8 * h < HC_PT) {
#pragma unroll
        for (int v = 0; v < 8; ++v) {
            HC_MX(sh, w, r, 8 * h + v) = c0[v];
            if (b1) HC_MX(sh, w, 16 + r, 8 * h + v) = c1[v];
        }
    }
}
#endif

// ssq / xsq: thread tid sums value tid % 32 over the 32 threads of wave tid / 32 (fixed order)
DEV void ssq_level1(int tid, Shared& sh) {
    const int v = tid & 31, q = tid >> 5;
    if (v >= HC_REDW) return;                     // HC_P2PASS: 16 values per wave
    float s0 = 0.f, s1 = 0.f;
    for (int i = 0; i < 32; i += 2) { s0 += HC_ROW(sh, q * 32 + i)[v]; s1 += HC_ROW(sh, q * 32 + i + 1)[v]; }
    sh.rq[q][v] = s0 + s1;
}
// Thread tid's chunk values: f0 = tid, f1 = tid + 256, each valid below HC_TG * 26 (416 at TG 16, 208 at TG 8:
// 16:58, threads 208..255 of a TG 8 group must not push into the next group). The CPU model uses it too.
DEV void chunk_fs(int tid, int (&f)[2], bool (&hv)[2]) {
    f[0] = tid; f[1] = tid + HC_THREADS;
    hv[0] = HC_TG * 26 >= HC_THREADS || f[0] < HC_TG * 26;   // constant true at TG 16: same TG 16 code
    hv[1] = f[1] < HC_TG * 26;
}
// Value f = tt * 26 + i of the chunk (i < 24 mix, 24 ssq, 25 xsq): sum over the 8 waves in order
DEV float chunk_value(const Dsv41HcSeamArgs& a, int f, const Shared& sh) {
    const int tt = f / 26, i = f % 26;
    float s = 0.f;
    if (i < HC_MIX) { if (a.fn) for (int w = 0; w < HC_WAVES; ++w) s += HC_MX(sh, w, i, tt); }
    else for (int w = 0; w < HC_WAVES; ++w) s += sh.rq[w][2 * tt + (i - HC_MIX)];
    return s;
}

// phase 4 on NT tokens from t0 (a copy of phase4 with a token base: the v9 / v10 code stays byte-identical)
template<int NT> DEV void phase4_t(const Dsv41HcSeamArgs& a, int t0, int tid, const float* rms_t) {
    constexpr int PASSES = NT * (HC_DIM / 32) / (HC_THREADS / 16);
    if (!a.norm_w) return;
    const int lane = tid & 31, j = lane & 15, h = tid >> 4;
    uint32_t xw[PASSES], nw[HC_P4_NW];
#pragma unroll
    for (int p = 0; p < PASSES; ++p) {
        const int it0 = h + p * (HC_THREADS / 16);
        const int tt = it0 / (HC_DIM / 32), grp = it0 % (HC_DIM / 32), t = t0 + tt;
        const int d = grp * 32 + 2 * j;
        xw[p] = t < a.M ? *(const uint32_t*)(a.xb + (long long)t * HC_DIM + d) : 0u;
        if (p < HC_P4_NW) nw[p] = *(const uint32_t*)(a.norm_w + d);
    }
#pragma unroll
    for (int p = 0; p < PASSES; ++p) {
        const int it0 = h + p * (HC_THREADS / 16);
        const int tt = it0 / (HC_DIM / 32), grp = it0 % (HC_DIM / 32), t = t0 + tt;
        const bool live = t < a.M;
        const int d = grp * 32 + 2 * j;
        const float rms = rms_t[tt];
        float y[2], amax = 0.f;
        for (int i = 0; i < 2; ++i) {
            const float x = bf2f((uint16_t)(xw[p] >> (16 * i)));
            y[i] = bfr(bf2f((uint16_t)(nw[p % HC_P4_NW] >> (16 * i))) * (x * rms));
            amax = fmaxf(amax, fabsf(y[i]));
        }
        if (live && a.xn) *(uint32_t*)(a.xn + (long long)t * HC_DIM + d) = (uint32_t)f2bf(y[0]) | ((uint32_t)f2bf(y[1]) << 16);
        amax = max16(live ? amax : 0.f, lane);
        if (!live) continue;
        const int e = ue8m0_exp(amax);
        const float inv = __builtin_bit_cast(float, (uint32_t)(127 - e) << 23);
        const float q0 = fminf(fmaxf(y[0] * inv, -448.f), 448.f), q1 = fminf(fmaxf(y[1] * inv, -448.f), 448.f);
#if defined(HC_CPU) || HC_SW_FP8
        const uint16_t qq = (uint16_t)(f2e4m3(q0) | ((uint16_t)f2e4m3(q1) << 8));
#else
        const uint16_t qq = (uint16_t)__builtin_amdgcn_cvt_pk_fp8_f32(q0, q1, 0, false);
#endif
        *(uint16_t*)(a.xq + (long long)t * HC_DIM + d) = qq;
        if (j == 0) a.xs[(long long)t * (HC_DIM / 32) + grp] = (uint8_t)(e + 127);
    }
}

// HC_SPLIT4: every chunk normalizes and quantizes its own 512 columns instead of the tail
// doing all 16 tokens x 5120 (GPU 15:2x: the tail's phase 4 was 52 us, 8 dependent 2-token rounds). The tail
// publishes rms per token into its own part column, which push mode leaves unused: slot (t, HC_NCH - 1, c) for
// chunk c < HC_NCH - 1. Chunk c loads its own xb words (it wrote them; the loads go out before the poll), polls
// its 16 slots (bounded), re-arms them, then runs phase 4 on its columns. Outputs are bit-identical (same
// formula, same inputs). Waits: the tail waits for the chunks' parts (as v10), a chunk waits for the tail's rms
// only after pushing its parts; both within one group, the tail is the group's highest workgroup id.
#ifndef HC_SPLIT4
#define HC_SPLIT4 0
#endif
#if HC_SPLIT4
static_assert(HC_NCH - 1 <= 26 && HC_TG * (HC_NCH - 1) <= HC_THREADS, "rms slots: tail column, one per tail thread");
struct Split4Regs { uint32_t xw[HC_TG]; uint32_t nw; };
DEV uint32_t* rms_slot(const Dsv41HcSeamArgs& a, int t, int c) { return part_slot(a, t, HC_NCH - 1, c); }
DEV void split4_load(const Dsv41HcSeamArgs& a, int g, int ch, int tid, Split4Regs& r) {
    const int d = ch * HC_CHUNK + 2 * tid;
    r.nw = *(const uint32_t*)(a.norm_w + d);
#pragma unroll
    for (int tt = 0; tt < HC_TG; ++tt) {
        const int t = g * HC_TG + tt;
        r.xw[tt] = t < a.M ? *(const uint32_t*)(a.xb + (long long)t * HC_DIM + d) : 0u;
    }
}
// tail, after phase 3: rms of each live token to the other chunks
DEV void split4_publish(const Dsv41HcSeamArgs& a, int g, int tid, const Shared& sh) {
    if (tid >= HC_TG * (HC_NCH - 1)) return;
    const int tt = tid / (HC_NCH - 1), c = tid % (HC_NCH - 1), t = g * HC_TG + tt;
    if (t < a.M) part_push(rms_slot(a, t, c), part_word(sh.rms[tt]));
}
// chunk: its rms words into sh.rms (bounded poll: 2^20 rounds, then lamport_err and go on), re-armed
DEV void split4_take(const Dsv41HcSeamArgs& a, int g, int ch, int tid, Shared& sh) {
    if (tid >= HC_TG) return;
    const int t = g * HC_TG + tid;
    if (t >= a.M) { sh.rms[tid] = 0.f; return; }
    uint32_t* p = rms_slot(a, t, ch);
    uint32_t w = part_ld(p);
    for (uint32_t n = 0; w == HC_PART_EMPTY; ++n) {
#ifdef HC_CPU
        part_unfilled = 1;                                // the GPU would keep polling
        if (a.lamport_err) *a.lamport_err = 1;
        break;
#else
        if (n == (1u << 20)) {
            if (a.lamport_err) __hip_atomic_store(a.lamport_err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
            break;
        }
        w = part_ld(p);
#endif
    }
    float f; __builtin_memcpy(&f, &w, 4);
    sh.rms[tid] = f;
    part_arm(p);
}
// phase 4 on the chunk's columns: thread tid owns d = ch * 512 + 2 tid, a 32-column group is a half wave
DEV void split4_phase4(const Dsv41HcSeamArgs& a, int g, int ch, int tid, const Split4Regs& r, const float* rms) {
    const int lane = tid & 31, j = lane & 15;
    const int d = ch * HC_CHUNK + 2 * tid, grp = d / 32;
#pragma unroll
    for (int tt = 0; tt < HC_TG; ++tt) {
        const int t = g * HC_TG + tt;
        const bool live = t < a.M;                        // uniform; the half wave's max still runs
        float y[2], amax = 0.f;
        for (int i = 0; i < 2; ++i) {
            const float x = bf2f((uint16_t)(r.xw[tt] >> (16 * i)));
            y[i] = bfr(bf2f((uint16_t)(r.nw >> (16 * i))) * (x * rms[tt]));
            amax = fmaxf(amax, fabsf(y[i]));
        }
        if (live && a.xn) *(uint32_t*)(a.xn + (long long)t * HC_DIM + d) = (uint32_t)f2bf(y[0]) | ((uint32_t)f2bf(y[1]) << 16);
        amax = max16(live ? amax : 0.f, lane);
        if (!live) continue;
        const int e = ue8m0_exp(amax);
        const float inv = __builtin_bit_cast(float, (uint32_t)(127 - e) << 23);
        const float q0 = fminf(fmaxf(y[0] * inv, -448.f), 448.f), q1 = fminf(fmaxf(y[1] * inv, -448.f), 448.f);
#if defined(HC_CPU) || HC_SW_FP8
        const uint16_t qq = (uint16_t)(f2e4m3(q0) | ((uint16_t)f2e4m3(q1) << 8));
#else
        const uint16_t qq = (uint16_t)__builtin_amdgcn_cvt_pk_fp8_f32(q0, q1, 0, false);
#endif
        *(uint16_t*)(a.xq + (long long)t * HC_DIM + d) = qq;
        if (j == 0) a.xs[(long long)t * (HC_DIM / 32) + grp] = (uint8_t)(e + 127);
    }
}
#endif   // HC_SPLIT4
// HC_C4: 4 tokens per 10-workgroup hardware cluster (grid ceil(M / 4) x 10 workgroups, cluster size HC_NCH), for
// M 65..96. Every output is bit-identical to the TG 8 / TG 16 builds: same chunk, wave and WMMA K order, and a WMMA
// row (= token) does not depend on the other rows.
//   - A wave pair owns one token of the group from the first load to the last store: waves 2 i, 2 i + 1 = token i, a
//     lane = 8 columns (the phase1_wide layout). Only the mixes product crosses tokens (S tile in LDS).
//   - All loads of phase 1 are issued before the first wait; HC_C4_PRE of the 16 fn steps are in flight from then on.
//   - Every chunk publishes its partials in its part slots, cluster barrier, every wave reads its token's words and
//     computes the rms itself, cluster barrier (all reads done), re-arm, phase 4 on the wave's own columns. No wave
//     waits for the Sinkhorn: it runs last, on one half wave per token of the tail chunk.
//   - Receive (words, sentinel, scopes, poll bound, error flag, re-arm) as lamport_take_w.
#ifndef HC_C4
#define HC_C4 0
#endif
#if HC_C4
static_assert(HC_TG == 4 && HC_BIG && HC_PUSH && HC_P1WIDE && HC_P3PAR && !HC_MXALIAS && !HC_SPLIT4 && !HC_P2PASS,
              "HC_C4: TG 4 big push build of its own");
#ifndef HC_C4_PRE
#define HC_C4_PRE 8                                         // fn steps (of 16) in flight, 16 VGPRs each
#endif
#ifndef HC_C4_PRE_GEN
#define HC_C4_PRE_GEN 2                                     // the same for the general flow
#endif
static_assert(HC_C4_PRE >= HC_C4_PRE_GEN && HC_C4_PRE_GEN >= 1 && HC_C4_PRE <= 16, "fn ring");
struct C4F4 { float x[4]; };
struct C4Fn { C4F4 x0, x1, y0, y1; };                       // one K step of 16: mix r (x), mix 16 + r % 8 (y)
struct C4Regs { W4 nw, xbw; };
struct C4Take { float ssq, xsq, sA, sB, base0, base1, scale[3]; };
#ifdef HC_CPU
#define C4_ORDER() ((void)0)
#define C4_SCHED() ((void)0)
DEV float c4_first(float v) { return v; }                   // the value is the same in all lanes of the wave
#ifdef HC_TEST_POLL
DEV void c4_err(const Dsv41HcSeamArgs& a) { if (a.lamport_err) __hip_atomic_store(a.lamport_err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM); }
#endif
DEV W4 c4_ld4(const void* p) { return w4_ld(p); }
DEV C4F4 c4_ldf4(const float* p) { C4F4 v; __builtin_memcpy(&v, p, 16); return v; }
DEV float c4_ldf(const float* p) { return *p; }
DEV void c4_st4(void* p, const W4& v) { w4_st(p, v); }
DEV void c4_st2(void* p, uint32_t v0, uint32_t v1) { const uint32_t v[2] = {v0, v1}; __builtin_memcpy(p, v, 8); }
DEV void c4_st1b(uint8_t* p, uint8_t v) { *p = v; }
DEV void c4_stf(float* p, float v) { *p = v; }
#ifdef HC_TEST_POLL
DEV W4 c4_lam_ld(const void* b, uint32_t off) { W4 v; for (int i = 0; i < 4; ++i) v.x[i] = lam_ld((uint32_t*)((char*)const_cast<void*>(b) + off) + i); return v; }
DEV void c4_lam_arm(void* b, uint32_t off) { for (int i = 0; i < 4; ++i) __hip_atomic_store((uint32_t*)((char*)b + off) + i, HC_LAMPORT_EMPTY, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM); }
#else
DEV W4 c4_lam_ld(const void* b, uint32_t off) { return w4_ld((const char*)b + off); }
DEV void c4_lam_arm(void* b, uint32_t off) { const W4 e = {{HC_LAMPORT_EMPTY, HC_LAMPORT_EMPTY, HC_LAMPORT_EMPTY, HC_LAMPORT_EMPTY}}; w4_st((char*)b + off, e); }
#endif
#else
#define C4_G __attribute__((address_space(1)))
// C4_ORDER: no load or store moves across it, in the compiler and in the scheduler. Required inside the poll loop: the
// buffer load intrinsic is not volatile, so without it the compiler may take the reload for the first load again and
// drop the loop. C4_SCHED: scheduling fence only (register pressure).
#define C4_ORDER() asm volatile("" : : : "memory")
#define C4_SCHED() __builtin_amdgcn_sched_barrier(0)
DEV float c4_first(float v) { return __builtin_bit_cast(float, __builtin_amdgcn_readfirstlane(__builtin_bit_cast(uint32_t, v))); }
DEV void c4_err(const Dsv41HcSeamArgs& a) { if (a.lamport_err) __hip_atomic_store((C4_G uint32_t*)a.lamport_err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM); }
typedef float c4_v4f __attribute__((ext_vector_type(4)));
typedef uint32_t c4_v2u __attribute__((ext_vector_type(2)));
DEV W4 c4_ld4(const void* p) { const hc_w4v v = *(const C4_G hc_w4v*)p; W4 r = {{v[0], v[1], v[2], v[3]}}; return r; }
DEV C4F4 c4_ldf4(const float* p) { const c4_v4f v = *(const C4_G c4_v4f*)p; C4F4 r = {{v[0], v[1], v[2], v[3]}}; return r; }
DEV float c4_ldf(const float* p) { return *(const C4_G float*)p; }
DEV void c4_st4(void* p, const W4& v) { *(C4_G hc_w4v*)p = hc_w4v{v.x[0], v.x[1], v.x[2], v.x[3]}; }
DEV void c4_st2(void* p, uint32_t v0, uint32_t v1) { *(C4_G c4_v2u*)p = c4_v2u{v0, v1}; }
DEV void c4_st1b(uint8_t* p, uint8_t v) { *(C4_G uint8_t*)p = v; }
DEV void c4_stf(float* p, float v) { *(C4_G float*)p = v; }
DEV W4 c4_lam_ld(const void* b, uint32_t off) { return w4_ld_sys(b, off); }
DEV void c4_lam_arm(void* b, uint32_t off) { const W4 e = {{HC_LAMPORT_EMPTY, HC_LAMPORT_EMPTY, HC_LAMPORT_EMPTY, HC_LAMPORT_EMPTY}}; w4_st_sys(b, off, e); }
#endif
DEV bool c4_parts(const Dsv41HcSeamArgs& a) { return a.fn || a.norm_w; }     // dispatch-uniform; false: Engram post
// The decode seam (4 Lamport sources, S, mixes, norm): its flow is compiled with these facts as constants (C = true),
// so no branch splits the first burst of loads. Every other call (first / final seam, Engram post / mix, f32 sources)
// takes the same code with run-time tests (C = false). Dispatch-uniform.
DEV bool c4_common(const Dsv41HcSeamArgs& a) {
    return a.n_src == 4 && (a.src_kind & HC_SRC_LAMPORT) && !(a.src_kind & HC_SRC_IDENTITY) && a.S && a.fn && a.norm_w;
}

// fn step q of the wave: stream w / 2, columns (w % 2) * 256 + q * 16 .. + 16 of the chunk (as mixes_wave)
DEV void c4_fn_ld(const Dsv41HcSeamArgs& a, int ch, int w, int lane, int q, C4Fn& f) {
    const int r = lane & 15, h = lane >> 4;
    const long long col = (long long)(w >> 1) * HC_DIM + ch * HC_CHUNK + (w & 1) * 256 + 8 * h;
    const float* p0 = a.fn + (long long)r * HC_FLAT + col;
    const float* p1 = a.fn + (long long)(16 + (r & 7)) * HC_FLAT + col;
    f.x0 = c4_ldf4(p0 + q * 16); f.x1 = c4_ldf4(p0 + q * 16 + 4);
    f.y0 = c4_ldf4(p1 + q * 16); f.y1 = c4_ldf4(p1 + q * 16 + 4);   // lanes r >= 8 repeat mixes 16..23 (not stored)
}

// the four Lamport words of every source (n_src == 4): first round before, poll and re-arm after the other loads
DEV void c4_lam_issue(const Dsv41HcSeamArgs& a, uint32_t off, W4 (&lw)[4]) {
#pragma unroll
    for (int s = 0; s < 4; ++s) lw[s] = c4_lam_ld(a.src[s], off);
}
DEV void c4_lam_finish(const Dsv41HcSeamArgs& a, uint32_t off, W4 (&lw)[4]) {
    for (uint32_t n = 0;; ++n) {
        bool pending = false;
#pragma unroll
        for (int s = 0; s < 4; ++s) pending |= w4_empty(lw[s]);
        if (!pending) break;
#if defined(HC_CPU) && !defined(HC_TEST_POLL)
        lamport_unfilled = 1;                               // the GPU would keep polling
        if (a.lamport_err) *a.lamport_err = 1;
        break;
#else
        if (n == (1u << 20)) {
            c4_err(a);
            break;
        }
        C4_ORDER();                                         // a new read, never the value of the round before
#pragma unroll
        for (int s = 0; s < 4; ++s)
            if (w4_empty(lw[s])) lw[s] = c4_lam_ld(a.src[s], off);
#endif
    }
#pragma unroll
    for (int s = 0; s < 4; ++s) c4_lam_arm((void*)a.src[s], off);
}

// one source: load, poll (bound 2^20 per source), re-arm
DEV W4 c4_lam_take1(const Dsv41HcSeamArgs& a, int s, uint32_t off) {
    W4 v = c4_lam_ld(a.src[s], off);
    for (uint32_t n = 0; w4_empty(v); ++n) {
#if defined(HC_CPU) && !defined(HC_TEST_POLL)
        lamport_unfilled = 1;
        if (a.lamport_err) *a.lamport_err = 1;
        break;
#else
        if (n == (1u << 20)) {
            c4_err(a);
            break;
        }
        C4_ORDER();
        v = c4_lam_ld(a.src[s], off);
#endif
    }
    c4_lam_arm((void*)a.src[s], off);
    return v;
}

// Phase 1 of the wave's token: S and xB (the phase1_wide arithmetic), S tile and ssq / xsq rows in LDS.
// A wave without a token (the last group of M % 4 != 0) loads row M - 1 instead, so that no branch splits the loads;
// it never polls, re-arms or stores (the inbox load has no side effect).
template <bool C, int P> DEV void c4_phase1(const Dsv41HcSeamArgs& a, int g, int ch, int tid, C4Regs& q, C4Fn (&ring)[P], Shared& sh) {
    const int w = tid >> 5, lane = tid & 31, tt = w >> 1, tw = g * HC_TG + tt;
    const bool live = tw < a.M;                             // uniform per wave
    const int t = live ? tw : a.M - 1;
    const int col0 = (w & 1) * 256 + lane * 8, d0 = ch * HC_CHUNK + col0, tid0 = col0 >> 1;
    const bool ident = !C && (a.src_kind & HC_SRC_IDENTITY) != 0, lam = C || ((a.src_kind & HC_SRC_LAMPORT) && !ident);
    const bool lam4 = C || (lam && a.n_src == 4), norm = C || a.norm_w, fn = C || a.fn;
    const uint32_t off = (uint32_t)(((long long)t * a.src_ld + d0) * 2);
    W4 rw[HC_MULT], lw[4]; C4F4 c[HC_MIX / 4];
    const uint16_t* R = a.R + (long long)t * HC_MULT * HC_DIM + d0;
#pragma unroll
    for (int j = 0; j < HC_MULT; ++j) rw[j] = c4_ld4(R + j * HC_DIM);
    const float* ci = a.coef_in + (long long)t * HC_MIX;
#pragma unroll
    for (int i = 0; i < HC_MIX / 4; ++i) c[i] = c4_ldf4(ci + 4 * i);
    if (norm) q.nw = c4_ld4(a.norm_w + d0);
    if (lam4) c4_lam_issue(a, off, lw);
    C4_ORDER();                                             // the words S needs go first
    if (fn) {                                               // all 8 waves: a wave's product covers all 4 tokens
#pragma unroll
        for (int i = 0; i < P; ++i) c4_fn_ld(a, ch, w, lane, i, ring[i]);
    }
    C4_ORDER();                                             // all of them before the first wait
    if (!live) {
        const W4 z = {{0u, 0u, 0u, 0u}};
#pragma unroll
        for (int k = 0; k < HC_MULT; ++k) w4_st(&sh.st[tt][k * HC_CHUNK + col0], z);
#pragma unroll
        for (int p = 0; p < 4; ++p) { HC_ROW(sh, tid0 + p)[2 * tt] = 0.f; HC_ROW(sh, tid0 + p)[2 * tt + 1] = 0.f; }
        return;
    }
    float fs[8] = {0.f, 0.f, 0.f, 0.f, 0.f, 0.f, 0.f, 0.f};       // column sums in source order
    if (lam4) {
        c4_lam_finish(a, off, lw);
#pragma unroll
        for (int s = 0; s < 4; ++s)
#pragma unroll
            for (int p = 0; p < 4; ++p) {
                fs[2 * p] += bf2f((uint16_t)(lw[s].x[p] & 0xffffu));
                fs[2 * p + 1] += bf2f((uint16_t)(lw[s].x[p] >> 16));
            }
    } else if (lam) {                                       // other source counts (not used by the planner): one source at a time
        for (int s = 0; s < a.n_src; ++s) {
            const W4 v = c4_lam_take1(a, s, off);
#pragma unroll
            for (int p = 0; p < 4; ++p) {
                fs[2 * p] += bf2f((uint16_t)(v.x[p] & 0xffffu));
                fs[2 * p + 1] += bf2f((uint16_t)(v.x[p] >> 16));
            }
        }
    } else if (!ident) {
        for (int s = 0; s < a.n_src; ++s) {
            const float* v = a.src[s] + (long long)t * a.src_ld + d0;
            const C4F4 u0 = c4_ldf4(v), u1 = c4_ldf4(v + 4);
#pragma unroll
            for (int e = 0; e < 4; ++e) { fs[e] += u0.x[e]; fs[4 + e] += u1.x[e]; }
        }
    }
    float cs[HC_MIX];                                       // uniform per wave: scalar registers
#pragma unroll
    for (int i = 0; i < HC_MIX; ++i) cs[i] = c4_first(c[i >> 2].x[i & 3]);
    W4 sw[HC_MULT];
#pragma unroll
    for (int p = 0; p < 4; ++p) {
        C4_SCHED();
        const float o[2] = {bfr(fs[2 * p]), bfr(fs[2 * p + 1])};
        float r[HC_MULT][2], sv2[HC_MULT][2], ssq = 0.f;
#pragma unroll
        for (int j = 0; j < HC_MULT; ++j)
#pragma unroll
            for (int dd = 0; dd < 2; ++dd) r[j][dd] = bf2f((uint16_t)(rw[j].x[p] >> (16 * dd)));
#pragma unroll
        for (int k = 0; k < HC_MULT; ++k) {
            uint16_t sb[2];
#pragma unroll
            for (int dd = 0; dd < 2; ++dd) {
                float sv = r[k][dd];
                if (!ident) {
                    float mix = cs[8 + 0 * 4 + k] * r[0][dd];
                    mix += cs[8 + 1 * 4 + k] * r[1][dd];
                    mix += cs[8 + 2 * 4 + k] * r[2][dd];
                    mix += cs[8 + 3 * 4 + k] * r[3][dd];
                    sv = bfr(cs[4 + k] * o[dd] + mix);
                }
                sv2[k][dd] = sv;
                sb[dd] = f2bf(sv);
                ssq += sv * sv;
            }
            sw[k].x[p] = (uint32_t)sb[0] | ((uint32_t)sb[1] << 16);
        }
        float xsq = 0.f;
        if (norm) {
            uint16_t xb2[2];
#pragma unroll
            for (int dd = 0; dd < 2; ++dd) {
                float x = cs[0] * sv2[0][dd];
                x += cs[1] * sv2[1][dd];
                x += cs[2] * sv2[2][dd];
                x += cs[3] * sv2[3][dd];
                xb2[dd] = f2bf(x);
                xsq += bf2f(xb2[dd]) * bf2f(xb2[dd]);
            }
            q.xbw.x[p] = (uint32_t)xb2[0] | ((uint32_t)xb2[1] << 16);
        }
        HC_ROW(sh, tid0 + p)[2 * tt] = ssq;
        HC_ROW(sh, tid0 + p)[2 * tt + 1] = xsq;
    }
#pragma unroll
    for (int k = 0; k < HC_MULT; ++k) w4_st(&sh.st[tt][k * HC_CHUNK + col0], sw[k]);
    if (C || a.S) {
        uint16_t* S = a.S + (long long)t * HC_MULT * HC_DIM + d0;
#pragma unroll
        for (int k = 0; k < HC_MULT; ++k) c4_st4(S + k * HC_DIM, sw[k]);
    }
    if (norm) c4_st4(a.xb + (long long)t * HC_DIM + d0, q.xbw);
}

// The mixes_wave product (same operands, same step order) with the fn steps of the ring; lanes of half 0 store the
// sums of tokens 0..3. Rows 4..15 of the A operand repeat rows 0..3 and are dropped.
#ifdef HC_CPU
// one wmma_f32_16x16x4 on lane arrays: D[lane n + 16 h][v] is row 8 h + v, column n; K = (half, element)
static void c4_wmma(const float (*A)[2], const float (*B)[2], float (*D)[8]) {
    for (int m = 0; m < 16; ++m)
        for (int n = 0; n < 16; ++n) {
            float s = 0.f;
            for (int h = 0; h < 2; ++h) for (int e = 0; e < 2; ++e) s += A[m + 16 * h][e] * B[n + 16 * h][e];
            D[n + 16 * (m >> 3)][m & 7] += s;
        }
}
template <int P> static void c4_mixes_cpu(const Dsv41HcSeamArgs& a, int ch, int w, C4Fn (*ring)[P], Shared& sh) {
    float c0[32][8] = {}, c1[32][8] = {};
    for (int q = 0; q < 16; ++q) {
        for (int j = 0; j < 4; ++j) {
            float A[32][2], B0[32][2], B1[32][2];
            for (int lane = 0; lane < 32; ++lane) {
                const uint16_t* sa = &sh.st[(lane & 15) % HC_TG][(w >> 1) * HC_CHUNK + (w & 1) * 256 + 8 * (lane >> 4)];
                const W4 av = w4_ld(sa + q * 16);
                const C4Fn& f = ring[lane][q % P];
                for (int e = 0; e < 2; ++e) {
                    A[lane][e] = bf2f((uint16_t)(av.x[j] >> (16 * e)));
                    B0[lane][e] = j < 2 ? f.x0.x[2 * j + e] : f.x1.x[2 * j - 4 + e];
                    B1[lane][e] = j < 2 ? f.y0.x[2 * j + e] : f.y1.x[2 * j - 4 + e];
                }
            }
            c4_wmma(A, B0, c0); c4_wmma(A, B1, c1);
        }
        if (q + P < 16) for (int lane = 0; lane < 32; ++lane) c4_fn_ld(a, ch, w, lane, q + P, ring[lane][q % P]);
    }
    for (int r = 0; r < 16; ++r)
        for (int v = 0; v < HC_TG; ++v) {
            HC_MX(sh, w, r, v) = c0[r][v];
            if (r < 8) HC_MX(sh, w, 16 + r, v) = c1[r][v];
        }
}
#else
template <bool C, int P> DEV void c4_mixes(const Dsv41HcSeamArgs& a, int ch, int w, int lane, C4Fn (&ring)[P], Shared& sh) {
    const int r = lane & 15, h = lane >> 4;
    const uint16_t* sa = &sh.st[r % HC_TG][(w >> 1) * HC_CHUNK + (w & 1) * 256 + 8 * h];
    hc_v8f c0 = {}, c1 = {};
    static_assert(C || 4 % P == 0, "the rolled loop needs a ring index that repeats every 4 steps");
    const auto steps = [&](int b) __attribute__((always_inline)) {
        hc_v4u av[4];
#pragma unroll
        for (int i = 0; i < 4; ++i) av[i] = *(const hc_v4u*)(sa + (b + i) * 16);
#pragma unroll
        for (int i = 0; i < 4; ++i) {
            const int q = b + i;
            C4Fn& f = ring[C ? q % P : i % P];
#pragma unroll
            for (int j = 0; j < 4; ++j) {
                const hc_v2f A = {bf2f((uint16_t)(av[i][j] & 0xffffu)), bf2f((uint16_t)(av[i][j] >> 16))};
                const hc_v2f B0 = j < 2 ? hc_v2f{f.x0.x[2 * j], f.x0.x[2 * j + 1]} : hc_v2f{f.x1.x[2 * j - 4], f.x1.x[2 * j - 3]};
                const hc_v2f B1 = j < 2 ? hc_v2f{f.y0.x[2 * j], f.y0.x[2 * j + 1]} : hc_v2f{f.y1.x[2 * j - 4], f.y1.x[2 * j - 3]};
                c0 = __builtin_amdgcn_wmma_f32_16x16x4_f32(false, A, false, B0, (short)0, c0, false, false);
                c1 = __builtin_amdgcn_wmma_f32_16x16x4_f32(false, A, false, B1, (short)0, c1, false, false);
            }
            if (q + P < 16) c4_fn_ld(a, ch, w, lane, q + P, f);
        }
    };
    if (C) { steps(0); steps(4); steps(8); steps(12); }
    else {                                                  // the general flow is rolled: the whole blob fits the launch prefetch
#pragma nounroll
        for (int b = 0; b < 16; b += 4) steps(b);
    }
    if (h == 0) {
#pragma unroll
        for (int v = 0; v < HC_TG; ++v) {
            HC_MX(sh, w, r, v) = c0[v];
            if (r < 8) HC_MX(sh, w, 16 + r, v) = c1[v];
        }
    }
}
#endif

// ssq_level1 with all loads before the additions (same order)
DEV void c4_ssq(int tid, Shared& sh) {
    const int v = tid & 31, q = tid >> 5;
    if (v >= HC_REDW) return;
    float x[32], s0 = 0.f, s1 = 0.f;
#pragma unroll
    for (int i = 0; i < 32; ++i) x[i] = HC_ROW(sh, q * 32 + i)[v];
    C4_SCHED();
#pragma unroll
    for (int i = 0; i < 32; i += 2) { s0 += x[i]; s1 += x[i + 1]; }
    sh.rq[q][v] = s0 + s1;
}
// chunk values -> the chunk's part slots; thread tid = token * 26 + value
DEV void c4_push(const Dsv41HcSeamArgs& a, int g, int ch, int tid, const Shared& sh) {
    if (tid >= HC_TG * 26) return;
    const float v = chunk_value(a, tid, sh);
    const int t = g * HC_TG + tid / 26;
    if (t < a.M) part_push(part_slot(a, t, ch, tid % 26), part_word(v));
}
DEV void c4_arm(const Dsv41HcSeamArgs& a, int g, int ch, int tid) {
    if (tid < HC_TG * 26 && g * HC_TG + tid / 26 < a.M) part_arm(part_slot(a, g * HC_TG + tid / 26, ch, tid % 26));
}
DEV bool c4_is_coef(const Dsv41HcSeamArgs& a, int g, int ch, int tid) {       // 16 lanes of the token's first wave
    return a.fn && ch == HC_NCH - 1 && !((tid >> 5) & 1) && (tid & 31) < 16 && g * HC_TG + (tid >> 6) < a.M;
}
// the wave's token words of every chunk, summed in chunk order (as phase3_par)
DEV C4Take c4_take(const Dsv41HcSeamArgs& a, int g, int ch, int tid) {
    C4Take r = {};
    const int t = g * HC_TG + (tid >> 6), j = tid & 15;
    if (t >= a.M) return r;                                 // uniform per wave
    uint32_t* p = part_slot(a, t, 0, 0);
    uint32_t wx[HC_NCH], ws[HC_NCH], wa[HC_NCH], wb[HC_NCH];
#pragma unroll
    for (int c = 0; c < HC_NCH; ++c) wx[c] = part_ld(p + c * 26 + 25);
    if (c4_is_coef(a, g, ch, tid)) {
#pragma unroll
        for (int c = 0; c < HC_NCH; ++c) ws[c] = part_ld(p + c * 26 + 24);
#pragma unroll
        for (int c = 0; c < HC_NCH; ++c) wa[c] = part_ld(p + c * 26 + 8 + j);
#pragma unroll
        for (int c = 0; c < HC_NCH; ++c) wb[c] = part_ld(p + c * 26 + (j & 7));
        r.base1 = c4_ldf(a.base + 8 + j); r.base0 = c4_ldf(a.base + (j & 7));     // with the words: no later round trip
#pragma unroll
        for (int i = 0; i < 3; ++i) r.scale[i] = c4_ldf(a.scale + i);
#pragma unroll
        for (int c = 0; c < HC_NCH; ++c) {
            float f;
            __builtin_memcpy(&f, &ws[c], 4); r.ssq += f;
            __builtin_memcpy(&f, &wa[c], 4); r.sA += f;
            __builtin_memcpy(&f, &wb[c], 4); r.sB += f;
        }
    }
#pragma unroll
    for (int c = 0; c < HC_NCH; ++c) { float f; __builtin_memcpy(&f, &wx[c], 4); r.xsq += f; }
    return r;
}
// max over the 4 lanes of a quad = one 32-column group
#ifdef HC_CPU
DEV float c4_max4(float v, int lane) {
    for (int m = 1; m < 4; m <<= 1) {
        uint32_t u; __builtin_memcpy(&u, &v, 4);
        u = wave::exchange(1, u, (uint32_t)(lane ^ m));
        float o; __builtin_memcpy(&o, &u, 4);
        v = fmaxf(v, o);
    }
    return v;
}
#else
DEV float c4_max4(float v, int) { return fmaxf(fmaxf(p3_quad<0>(v), p3_quad<1>(v)), fmaxf(p3_quad<2>(v), p3_quad<3>(v))); }
#endif
// phase 4 (split4_phase4 per column) on the wave's 256 columns of its token, xB and norm weights in registers
DEV void c4_phase4(const Dsv41HcSeamArgs& a, int g, int ch, int tid, const C4Regs& q, float xsq) {
    const int w = tid >> 5, lane = tid & 31, t = g * HC_TG + (w >> 1);
    const int d0 = ch * HC_CHUNK + (w & 1) * 256 + lane * 8;
    if (!a.norm_w || t >= a.M) return;                      // uniform per wave
    const float rms = 1.f / sqrtf(xsq * (1.f / HC_DIM) + a.norm_eps);
    float y[8], amax = 0.f;
#pragma unroll
    for (int i = 0; i < 8; ++i) {
        const float x = bf2f((uint16_t)(q.xbw.x[i >> 1] >> (16 * (i & 1))));
        y[i] = bfr(bf2f((uint16_t)(q.nw.x[i >> 1] >> (16 * (i & 1)))) * (x * rms));
        amax = fmaxf(amax, fabsf(y[i]));
    }
    if (a.xn) {
        W4 n;
#pragma unroll
        for (int p = 0; p < 4; ++p) n.x[p] = (uint32_t)f2bf(y[2 * p]) | ((uint32_t)f2bf(y[2 * p + 1]) << 16);
        c4_st4(a.xn + (long long)t * HC_DIM + d0, n);
    }
    const int e = ue8m0_exp(c4_max4(amax, lane));
    const float inv = __builtin_bit_cast(float, (uint32_t)(127 - e) << 23);
    uint32_t qw[2] = {0u, 0u};
#pragma unroll
    for (int p = 0; p < 4; ++p) {
        const float q0 = fminf(fmaxf(y[2 * p] * inv, -448.f), 448.f), q1 = fminf(fmaxf(y[2 * p + 1] * inv, -448.f), 448.f);
#if defined(HC_CPU) || HC_SW_FP8
        const uint32_t qq = (uint32_t)f2e4m3(q0) | ((uint32_t)f2e4m3(q1) << 8);
#else
        const uint32_t qq = (uint32_t)__builtin_amdgcn_cvt_pk_fp8_f32(q0, q1, 0, false) & 0xffffu;
#endif
        qw[p >> 1] |= qq << (16 * (p & 1));
    }
    c4_st2(a.xq + (long long)t * HC_DIM + d0, qw[0], qw[1]);
    if (!(lane & 3)) c4_st1b(a.xs + (long long)t * (HC_DIM / 32) + d0 / 32, (uint8_t)(e + 127));
}
// coefficients of the token: the phase3_par arithmetic on the sums of c4_take
#ifdef HC_CPU
static void c4_coef16(const Dsv41HcSeamArgs& a, int t, const C4Take* k) {
    float* out = a.coef_out + (long long)t * HC_MIX;
    const float eps = a.hc_eps, rs = 1.f / sqrtf(k[0].ssq * (1.f / HC_FLAT) + a.norm_eps);
    float x[16], e[16], cm[16], y[16];
    for (int j = 0; j < 16; ++j) {
        if (j < 8) out[j] = j < 4 ? sigm((k[j].sB * rs) * k[j].scale[0] + k[j].base0) + eps : 2.f * sigm((k[j].sB * rs) * k[j].scale[1] + k[j].base0);
        x[j] = (k[j].sA * rs) * k[j].scale[2] + k[j].base1;
    }
    for (int j = 0; j < 16; ++j) e[j] = expf(x[j] - p3_row(x, j, false));
    for (int j = 0; j < 16; ++j) cm[j] = e[j] * inv_pos(p3_row(e, j, true)) + eps;
    for (int it = 0; it < a.sinkhorn_iters; ++it) {
        if (it > 0) {
            for (int j = 0; j < 16; ++j) y[j] = cm[j] * inv_pos(p3_row(cm, j, true) + eps);
            for (int j = 0; j < 16; ++j) cm[j] = y[j];
        }
        for (int j = 0; j < 16; ++j) y[j] = cm[j] * inv_pos(p3_col(cm, j) + eps);
        for (int j = 0; j < 16; ++j) cm[j] = y[j];
    }
    for (int j = 0; j < 16; ++j) out[8 + j] = cm[j];
}
#else
DEV void c4_coef(const Dsv41HcSeamArgs& a, int t, int j, const C4Take& k) {
    const float rs = 1.f / sqrtf(k.ssq * (1.f / HC_FLAT) + a.norm_eps), eps = a.hc_eps;
    float* out = a.coef_out + (long long)t * HC_MIX;
    if (j < 8) {
        const float mj = k.sB * rs;
        c4_stf(out + j, j < 4 ? sigm(mj * k.scale[0] + k.base0) + eps : 2.f * sigm(mj * k.scale[1] + k.base0));
    }
    const float x = (k.sA * rs) * k.scale[2] + k.base1;
    const float mx = fmaxf(fmaxf(p3_quad<0>(x), p3_quad<1>(x)), fmaxf(p3_quad<2>(x), p3_quad<3>(x)));
    const float e = expf(x - mx);
    float cm = e * inv_pos(p3_rowsum(e)) + eps;
    for (int it = 0; it < a.sinkhorn_iters; ++it) {
        if (it > 0) cm = cm * inv_pos(p3_rowsum(cm) + eps);
        cm = cm * inv_pos(p3_colsum(cm) + eps);
    }
    c4_stf(out + 8 + j, cm);
}
#endif
#endif   // HC_C4
#endif   // HC_BIG

// HC_CLUSTER: TG 1 push build launched as one 10-workgroup hardware
// cluster per token (grid M x 10, cluster size HC_NCH). Every chunk publishes its 26 partials in its part slots,
// cluster barrier, every chunk reads all 10 x 26 into its LDS and runs phase 3 itself (identical sums and order,
// so identical coef / rms in every chunk), cluster barrier (all reads done), each chunk re-arms its own slots and
// runs phase 4 on its own 512 columns. No part-slot poll, no tail-only phase 4. Bit-identical outputs.
#ifndef HC_CLUSTER
#define HC_CLUSTER 0
#endif
#if HC_CLUSTER
static_assert(HC_TG == 1 && HC_PUSH && !HC_BIG && HC_P3PAR, "cluster seam: TG 1 push build with P3PAR");
DEV void cl_take(const Dsv41HcSeamArgs& a, int g, int tid, Shared& sh) {
    if (g >= a.M) return;
    for (int k = tid; k < HC_NCH * 26; k += HC_THREADS) {
        const uint32_t w = part_ld(part_slot(a, g, k / 26, k % 26));
        float f; __builtin_memcpy(&f, &w, 4);
        HC_PC(sh, 0, k / 26, k % 26) = f;
    }
}
DEV void cl_arm(const Dsv41HcSeamArgs& a, int g, int ch, int tid) {
    if (tid < 26 && g < a.M) part_arm(part_slot(a, g, ch, tid));
}
// phase 4 on the chunk's columns d = ch * 512 + 2 tid (a 32-column group is a half wave), as split4_phase4
DEV void cl_phase4(const Dsv41HcSeamArgs& a, int g, int ch, int tid, const float* rms) {
    if (!a.norm_w) return;
    const int lane = tid & 31, j = lane & 15;
    const int d = ch * HC_CHUNK + 2 * tid, grp = d / 32, t = g;
    const bool live = t < a.M;                            // uniform; the half wave's max still runs
    const uint32_t xw = live ? *(const uint32_t*)(a.xb + (long long)t * HC_DIM + d) : 0u;
    const uint32_t nw = *(const uint32_t*)(a.norm_w + d);
    float y[2], amax = 0.f;
    for (int i = 0; i < 2; ++i) {
        const float x = bf2f((uint16_t)(xw >> (16 * i)));
        y[i] = bfr(bf2f((uint16_t)(nw >> (16 * i))) * (x * rms[0]));
        amax = fmaxf(amax, fabsf(y[i]));
    }
    if (live && a.xn) *(uint32_t*)(a.xn + (long long)t * HC_DIM + d) = (uint32_t)f2bf(y[0]) | ((uint32_t)f2bf(y[1]) << 16);
    amax = max16(live ? amax : 0.f, lane);
    if (!live) return;
    const int e = ue8m0_exp(amax);
    const float inv = __builtin_bit_cast(float, (uint32_t)(127 - e) << 23);
    const float q0 = fminf(fmaxf(y[0] * inv, -448.f), 448.f), q1 = fminf(fmaxf(y[1] * inv, -448.f), 448.f);
#if defined(HC_CPU) || HC_SW_FP8
    const uint16_t qq = (uint16_t)(f2e4m3(q0) | ((uint16_t)f2e4m3(q1) << 8));
#else
    const uint16_t qq = (uint16_t)__builtin_amdgcn_cvt_pk_fp8_f32(q0, q1, 0, false);
#endif
    *(uint16_t*)(a.xq + (long long)t * HC_DIM + d) = qq;
    if (j == 0) a.xs[(long long)t * (HC_DIM / 32) + grp] = (uint8_t)(e + 127);
}

// HC_C1 (bit mask, cluster build only; 0 = the code above): a second flow for the common seam (4 sources, S, fn,
// norm; Lamport or f32 sources). Every other call (first / final seam, Engram post / mix) keeps the flow above.
// Outputs are bit-identical: every sum keeps its order.
//   1 LOAD : issue every load of phase 1 before any store or wait: stream, coefficients, norm weights, (tail) base
//            and scale, sources, then all 24 fn rows. The flow above reloads coef_in before each S value, because
//            the S stores may alias it, and issues the last 4 fn rows only after the S stores.
//   2 FENCE: the workgroup barriers order LDS only. No thread reads another thread's global stores inside this
//            workgroup, so they do not wait for the S / xb / inbox store acks (the first cluster barrier does).
//   4 SUM  : chunk sums on 4 waves, one per accumulator, then 26 threads add the 4 (s0 + s1) + (s2 + s3).
//   8 TAKE : every thread loads the words it sums straight from the part slots: no LDS copy, no second workgroup
//            barrier, and rms in every thread.
//  16 TAIL : (needs 8) phase 4 before the coefficients, and the re-arm barrier split in signal (after the slot
//            reads) and wait (last), so Sinkhorn on one wave of the tail chunk delays no other wave.
//  32 KARG : all 216 bytes of kernel arguments in one burst at entry. The compiler loads each field where it is
//            first used: a chain of scalar loads over 4 cache lines before the first vector load.
#ifndef HC_C1
#define HC_C1 0
#endif
#define HC_C1_LOAD  (HC_C1 & 1)
#define HC_C1_FENCE (HC_C1 & 2)
#define HC_C1_SUM   (HC_C1 & 4)
#define HC_C1_TAKE  (HC_C1 & 8)
#define HC_C1_TAIL  (HC_C1 & 16)
#define HC_C1_KARG  (HC_C1 & 32)
#if HC_C1
static_assert(!HC_C1_TAIL || HC_C1_TAKE, "TAIL needs the rms of TAKE");
struct C1Regs { uint32_t xw, nw; float base0, base1, scale[3]; };
struct C1F2 { float x[2]; };
struct C1F4 { float x[4]; };
// 32-bit byte offsets from a uniform base (saddr + voffset addressing)
template <class T, class P> DEV T c1_ld(const P* base, uint32_t off) { T v; __builtin_memcpy(&v, (const char*)base + off, sizeof v); return v; }
#ifndef HC_CPU
template <class T, class P> DEV T c1_gld(const P* base, uint32_t off) {
    return *(const __attribute__((address_space(1))) T*)((const __attribute__((address_space(1))) char*)base + off);
}
template <class T, class P> DEV void c1_gst(P* base, uint32_t off, T v) {
    *(__attribute__((address_space(1))) T*)((__attribute__((address_space(1))) char*)base + off) = v;
}
#define C1_SCHED() __builtin_amdgcn_sched_barrier(0)        // the scheduler keeps the loads before it before it
#else
#define c1_gld c1_ld
template <class T, class P> DEV void c1_gst(P* base, uint32_t off, T v) { __builtin_memcpy((char*)base + off, &v, sizeof v); }
#define C1_SCHED() ((void)0)
#endif
DEV bool c1_common(const Dsv41HcSeamArgs& a) {              // dispatch-uniform
    return a.n_src == 4 && a.S && a.fn && a.norm_w && a.coef_out && !(a.src_kind & HC_SRC_IDENTITY);
}
DEV bool c1_empty(uint32_t w) { return ((w & 0xffffu) == 0x8000u) | ((w >> 16) == 0x8000u); }

#if HC_C1_LOAD
DEV void c1_phase1(const Dsv41HcSeamArgs& a, int g, int ch, int tid, C1Regs& q, Shared& sh) {
    if (g >= a.M) {                                         // uniform (the grid is M x 10: never taken)
#pragma unroll
        for (int m = 0; m < 26; ++m) sh.red[tid][m] = 0.f;
        q.xw = q.nw = 0u;
        return;
    }
    const uint32_t d = (uint32_t)(ch * HC_CHUNK + 2 * tid), t = (uint32_t)g;
    const bool lam = (a.src_kind & HC_SRC_LAMPORT) != 0;
    // small loads first: S needs only these, and loads of one kind complete in order
    uint32_t rw[HC_MULT];
#pragma unroll
    for (int j = 0; j < HC_MULT; ++j) rw[j] = c1_gld<uint32_t>(a.R, (t * HC_MULT + j) * (HC_DIM * 2) + d * 2);
    C1F4 cv[HC_MIX / 4];
#pragma unroll
    for (int i = 0; i < HC_MIX / 4; ++i) cv[i] = c1_gld<C1F4>(a.coef_in, t * (HC_MIX * 4) + 16 * i);
    q.nw = c1_gld<uint32_t>(a.norm_w, d * 2);
    if (ch == HC_NCH - 1 && tid < 16) {                     // the tail's coefficient lanes
        q.base1 = c1_gld<float>(a.base, 32 + 4 * tid);
        q.base0 = c1_gld<float>(a.base, 4 * (tid & 7));
        const C1F2 s01 = c1_gld<C1F2>(a.scale, 0);
        q.scale[0] = s01.x[0]; q.scale[1] = s01.x[1]; q.scale[2] = c1_gld<float>(a.scale, 8);
    }
    const uint32_t so = (t * (uint32_t)a.src_ld + d) * 2;   // bytes, bf16 rows (f32 rows: twice this)
    uint32_t lw[4] = {0u, 0u, 0u, 0u};
    C1F2 fw[4] = {};
    if (lam) {
#pragma unroll
        for (int s = 0; s < 4; ++s) lw[s] = lam_ld1((uint32_t*)a.src[s], so);
    } else {
#pragma unroll
        for (int s = 0; s < 4; ++s) fw[s] = c1_gld<C1F2>(a.src[s], so * 2);
    }
    C1F2 f[HC_MIX][HC_MULT];
#pragma unroll
    for (int m = 0; m < HC_MIX; ++m)
#pragma unroll
        for (int k = 0; k < HC_MULT; ++k) f[m][k] = c1_gld<C1F2>(a.fn, d * 4 + (uint32_t)(m * HC_FLAT + k * HC_DIM) * 4);

    float v0 = 0.f, v1 = 0.f;
    if (lam) {
        // Lamport receive: all four words again until none is empty (a complete word never changes before the
        // re-arm below; one round trip per round instead of one per empty source)
        for (uint32_t n = 0; c1_empty(lw[0]) | c1_empty(lw[1]) | c1_empty(lw[2]) | c1_empty(lw[3]); ++n) {
#if defined(HC_CPU) && !defined(HC_TEST_POLL)
            lamport_unfilled = 1;                           // the GPU would keep polling
            if (a.lamport_err) *a.lamport_err = 1;
            break;
#else
            if (n == (1u << 20)) {
                if (a.lamport_err) __hip_atomic_store(a.lamport_err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
                break;
            }
#pragma unroll
            for (int s = 0; s < 4; ++s) lw[s] = lam_ld1((uint32_t*)a.src[s], so);
#endif
        }
#pragma unroll
        for (int s = 0; s < 4; ++s) {
            lam_arm1((uint32_t*)a.src[s], so);
            v0 += bf2f((uint16_t)(lw[s] & 0xffffu));
            v1 += bf2f((uint16_t)(lw[s] >> 16));
        }
    } else {
#pragma unroll
        for (int s = 0; s < 4; ++s) { v0 += fw[s].x[0]; v1 += fw[s].x[1]; }
    }
    const float o[2] = {bfr(v0), bfr(v1)};
    float r[HC_MULT][2], S[HC_MULT][2], ssq = 0.f;
#pragma unroll
    for (int j = 0; j < HC_MULT; ++j) { r[j][0] = bf2f((uint16_t)(rw[j] & 0xffffu)); r[j][1] = bf2f((uint16_t)(rw[j] >> 16)); }
#pragma unroll
    for (int k = 0; k < HC_MULT; ++k) {
#pragma unroll
        for (int dd = 0; dd < 2; ++dd) {
            float mix = cv[2].x[k] * r[0][dd];
            mix += cv[3].x[k] * r[1][dd];
            mix += cv[4].x[k] * r[2][dd];
            mix += cv[5].x[k] * r[3][dd];
            const float sv = bfr(cv[1].x[k] * o[dd] + mix);
            S[k][dd] = sv;
            ssq += sv * sv;
        }
    }
    float xsq = 0.f;
    uint32_t xw = 0u;
#pragma unroll
    for (int dd = 0; dd < 2; ++dd) {
        float x = cv[0].x[0] * S[0][dd];
        x += cv[0].x[1] * S[1][dd];
        x += cv[0].x[2] * S[2][dd];
        x += cv[0].x[3] * S[3][dd];
        const uint16_t xb = f2bf(x);
        xw |= (uint32_t)xb << (16 * dd);
        xsq += bf2f(xb) * bf2f(xb);
    }
    q.xw = xw;
#pragma unroll
    for (int k = 0; k < HC_MULT; ++k)
        c1_gst<uint32_t>(a.S, (t * HC_MULT + k) * (HC_DIM * 2) + d * 2, (uint32_t)f2bf(S[k][0]) | ((uint32_t)f2bf(S[k][1]) << 16));
    c1_gst<uint32_t>(a.xb, t * (HC_DIM * 2) + d * 2, xw);
    sh.red[tid][24] = ssq;
    sh.red[tid][25] = xsq;
#pragma unroll
    for (int m = 0; m < HC_MIX; ++m) {
        float p = 0.f;
#pragma unroll
        for (int k = 0; k < HC_MULT; ++k)
#pragma unroll
            for (int dd = 0; dd < 2; ++dd) p += S[k][dd] * f[m][k].x[dd];
        sh.red[tid][m] = p;
    }
}
#endif

#if HC_C1_SUM
// level 1: accumulator q = wave (threads 0..127) of column i, into the row's spare word (column 26 of red)
DEV void c1_sum1(int tid, Shared& sh) {
    const int q = tid >> 5, i = tid & 31;
    if (q >= 4 || i >= 26) return;
    float v[HC_THREADS / 4], s = 0.f;                       // all loads first, then the additions in row order
#pragma unroll
    for (int r = 0; r < HC_THREADS / 4; ++r) v[r] = sh.red[4 * r + q][i];
    C1_SCHED();
#pragma unroll
    for (int r = 0; r < HC_THREADS / 4; ++r) s += v[r];
    sh.red[tid][26] = s;
}
DEV float c1_sum2(int tid, const Shared& sh) {              // tid < 26
    return (sh.red[tid][26] + sh.red[32 + tid][26]) + (sh.red[64 + tid][26] + sh.red[96 + tid][26]);
}
#endif

// phase 4 from registers (LOAD) or memory, rms in a register
DEV void c1_phase4(const Dsv41HcSeamArgs& a, int g, int ch, int tid, const C1Regs& q, float rms) {
    const int lane = tid & 31, j = lane & 15;
    const uint32_t d = (uint32_t)(ch * HC_CHUNK + 2 * tid), grp = d / 32, t = (uint32_t)g;
    const bool live = g < a.M;                              // uniform; the half wave's max still runs
    float y[2], amax = 0.f;
#pragma unroll
    for (int i = 0; i < 2; ++i) {
        const float x = bf2f((uint16_t)(q.xw >> (16 * i)));
        y[i] = bfr(bf2f((uint16_t)(q.nw >> (16 * i))) * (x * rms));
        amax = fmaxf(amax, fabsf(y[i]));
    }
    amax = max16(live ? amax : 0.f, lane);
    if (!live) return;
    if (a.xn) c1_gst<uint32_t>(a.xn, t * (HC_DIM * 2) + d * 2, (uint32_t)f2bf(y[0]) | ((uint32_t)f2bf(y[1]) << 16));
    const int e = ue8m0_exp(amax);
    const float inv = __builtin_bit_cast(float, (uint32_t)(127 - e) << 23);
    const float q0 = fminf(fmaxf(y[0] * inv, -448.f), 448.f), q1 = fminf(fmaxf(y[1] * inv, -448.f), 448.f);
#if defined(HC_CPU) || HC_SW_FP8
    const uint16_t qq = (uint16_t)(f2e4m3(q0) | ((uint16_t)f2e4m3(q1) << 8));
#else
    const uint16_t qq = (uint16_t)__builtin_amdgcn_cvt_pk_fp8_f32(q0, q1, 0, false);
#endif
    c1_gst<uint16_t>(a.xq, t * HC_DIM + d, qq);
    if (j == 0) c1_gst<uint8_t>(a.xs, t * (HC_DIM / 32) + grp, (uint8_t)(e + 127));
}

#if HC_C1_TAKE
struct C1Take { float ssq, xsq, sA, sB; };
// this thread's words of every chunk, straight from the part slots, summed in chunk order (as phase3_par):
// ssq(xB) in every thread; the tail's first 16 lanes also ssq(S) and mixes 8 + j and j (j < 8)
DEV C1Take c1_take(const Dsv41HcSeamArgs& a, int g, bool coef, int tid) {
    C1Take r = {0.f, 0.f, 0.f, 0.f};
    if (g >= a.M) return r;
    uint32_t wx[HC_NCH], ws[HC_NCH], wa[HC_NCH], wb[HC_NCH];
#pragma unroll
    for (int c = 0; c < HC_NCH; ++c) wx[c] = part_ld(part_slot(a, g, c, 25));
    const int j = tid & 15;
    if (coef) {
#pragma unroll
        for (int c = 0; c < HC_NCH; ++c) {
            ws[c] = part_ld(part_slot(a, g, c, 24));
            wa[c] = part_ld(part_slot(a, g, c, 8 + j));
            wb[c] = part_ld(part_slot(a, g, c, j & 7));
        }
#pragma unroll
        for (int c = 0; c < HC_NCH; ++c) {
            float f;
            __builtin_memcpy(&f, &ws[c], 4); r.ssq += f;
            __builtin_memcpy(&f, &wa[c], 4); r.sA += f;
            __builtin_memcpy(&f, &wb[c], 4); r.sB += f;
        }
    }
#pragma unroll
    for (int c = 0; c < HC_NCH; ++c) { float f; __builtin_memcpy(&f, &wx[c], 4); r.xsq += f; }
    return r;
}
DEV float c1_rms(const Dsv41HcSeamArgs& a, float xsq) { return 1.f / sqrtf(xsq * (1.f / HC_DIM) + a.norm_eps); }
#ifdef HC_CPU
// the 16 lanes together (the arithmetic of the CPU phase3_par)
DEV void c1_coef16(const Dsv41HcSeamArgs& a, int g, const C1Take* k, const C1Regs* q) {
    float* out = a.coef_out + (long long)g * HC_MIX;
    const float eps = a.hc_eps, rs = 1.f / sqrtf(k[0].ssq * (1.f / HC_FLAT) + a.norm_eps);
    float x[16], e[16], cm[16], y[16];
    for (int j = 0; j < 16; ++j) {
        if (j < 8) out[j] = j < 4 ? sigm((k[j].sB * rs) * q[j].scale[0] + q[j].base0) + eps : 2.f * sigm((k[j].sB * rs) * q[j].scale[1] + q[j].base0);
        x[j] = (k[j].sA * rs) * q[j].scale[2] + q[j].base1;
    }
    for (int j = 0; j < 16; ++j) e[j] = expf(x[j] - p3_row(x, j, false));
    for (int j = 0; j < 16; ++j) cm[j] = e[j] * inv_pos(p3_row(e, j, true)) + eps;
    for (int it = 0; it < a.sinkhorn_iters; ++it) {
        if (it > 0) {
            for (int j = 0; j < 16; ++j) y[j] = cm[j] * inv_pos(p3_row(cm, j, true) + eps);
            for (int j = 0; j < 16; ++j) cm[j] = y[j];
        }
        for (int j = 0; j < 16; ++j) y[j] = cm[j] * inv_pos(p3_col(cm, j) + eps);
        for (int j = 0; j < 16; ++j) cm[j] = y[j];
    }
    for (int j = 0; j < 16; ++j) out[8 + j] = cm[j];
}
#else
// lanes 0..15 of the tail's wave 0, all active
DEV void c1_coef(const Dsv41HcSeamArgs& a, int g, int j, const C1Take& k, const C1Regs& q) {
    const float rs = 1.f / sqrtf(k.ssq * (1.f / HC_FLAT) + a.norm_eps), eps = a.hc_eps;
    const uint32_t out = (uint32_t)g * (HC_MIX * 4);
    if (j < 8) {
        const float mj = k.sB * rs;
        c1_gst<float>(a.coef_out, out + 4 * j, j < 4 ? sigm(mj * q.scale[0] + q.base0) + eps : 2.f * sigm(mj * q.scale[1] + q.base0));
    }
    const float x = (k.sA * rs) * q.scale[2] + q.base1;
    const float mx = fmaxf(fmaxf(p3_quad<0>(x), p3_quad<1>(x)), fmaxf(p3_quad<2>(x), p3_quad<3>(x)));
    const float e = expf(x - mx);
    float cm = e * inv_pos(p3_rowsum(e)) + eps;
    for (int it = 0; it < a.sinkhorn_iters; ++it) {
        if (it > 0) cm = cm * inv_pos(p3_rowsum(cm) + eps);
        cm = cm * inv_pos(p3_colsum(cm) + eps);
    }
    c1_gst<float>(a.coef_out, out + 32 + 4 * j, cm);
}
#endif
#endif
DEV void c1_late_regs(const Dsv41HcSeamArgs& a, int g, int ch, int tid, C1Regs& q) {   // builds without LOAD
    const uint32_t d = (uint32_t)(ch * HC_CHUNK + 2 * tid);
    q.nw = c1_gld<uint32_t>(a.norm_w, d * 2);
    q.xw = g < a.M ? c1_gld<uint32_t>(a.xb, (uint32_t)g * (HC_DIM * 2) + d * 2) : 0u;
}
DEV void c1_late_base(const Dsv41HcSeamArgs& a, int tid, C1Regs& q) {
    q.base0 = c1_gld<float>(a.base, 4 * (tid & 7)); q.base1 = c1_gld<float>(a.base, 32 + 4 * (tid & 15));
    for (int i = 0; i < 3; ++i) q.scale[i] = c1_gld<float>(a.scale, 4 * i);
}

#ifndef HC_CPU
#if HC_C1_FENCE
#define C1_WG_SYNC() do { __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup", "local"); __builtin_amdgcn_s_barrier(); \
                          __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup", "local"); } while (0)
#else
#define C1_WG_SYNC() do { __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup"); __builtin_amdgcn_s_barrier(); \
                          __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup"); } while (0)
#endif
#define C1_CLUSTER (-3)                                     // barrier id of the cluster barrier
#if HC_C1_KARG
typedef uint32_t c1_u16 __attribute__((ext_vector_type(16)));
typedef uint32_t c1_u4 __attribute__((ext_vector_type(4)));
DEV Dsv41HcSeamArgs c1_kargs() {
    c1_u16 x, y, z; c1_u4 u; uint64_t e;
    asm volatile("s_load_b512 %0, %5, 0x0\n\ts_load_b512 %1, %5, 0x40\n\ts_load_b512 %2, %5, 0x80\n\t"
                 "s_load_b128 %3, %5, 0xc0\n\ts_load_b64 %4, %5, 0xd0\n\ts_wait_kmcnt 0x0"
                 : "=&s"(x), "=&s"(y), "=&s"(z), "=&s"(u), "=&s"(e) : "s"(__builtin_amdgcn_kernarg_segment_ptr()));
    Dsv41HcSeamArgs a;
    static_assert(sizeof a == 216, "kernarg layout");
    __builtin_memcpy((char*)&a, &x, 64); __builtin_memcpy((char*)&a + 64, &y, 64); __builtin_memcpy((char*)&a + 128, &z, 64);
    __builtin_memcpy((char*)&a + 192, &u, 16); __builtin_memcpy((char*)&a + 208, &e, 8);
    return a;
}
#endif
DEV void c1_flow(const Dsv41HcSeamArgs& a, int g, int ch, int tid, Shared& sh) {
    C1Regs q;
#if HC_C1_LOAD
    c1_phase1(a, g, ch, tid, q, sh);
#else
    { ThreadState T; phase1(a, g, ch, tid, T, sh); }
#endif
    C1_WG_SYNC();
#if HC_C1_SUM
    c1_sum1(tid, sh);
    C1_WG_SYNC();
    if (tid < 26 && g < a.M) part_push(part_slot(a, g, ch, tid), part_word(c1_sum2(tid, sh)));
#else
    if (tid < 26) { const float v = phase2_sum(tid, sh); if (g < a.M) part_push(part_slot(a, g, ch, tid), part_word(v)); }
#endif
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "cluster");    // parts before the cluster barrier; LDS reads done
    __builtin_amdgcn_s_cluster_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "cluster");
#if HC_C1_TAKE
    const bool coef = ch == HC_NCH - 1 && tid < 16;
    const C1Take k = c1_take(a, g, coef, tid);
#if HC_C1_TAIL
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "cluster");    // this wave's slot loads have returned
    __builtin_amdgcn_s_barrier_signal(-1);
#endif
#if !HC_C1_LOAD
    c1_late_regs(a, g, ch, tid, q);
#endif
#if HC_C1_TAIL
    c1_phase4(a, g, ch, tid, q, c1_rms(a, k.xsq));
#endif
    if (coef && g < a.M) {
#if !HC_C1_LOAD
        c1_late_base(a, tid, q);
#endif
        c1_coef(a, g, tid, k, q);
    }
#if HC_C1_TAIL
    // The cluster barrier counts one signal per workgroup, not per wave (s_cluster_barrier is: all waves meet at the
    // workgroup barrier, one wave signals the cluster barrier, all wait for it). The same steps, split: every wave
    // signalled the workgroup barrier when its slot loads had returned; here wave 1 waits for that, signals the
    // cluster barrier, waits for it and re-arms. Wave 1, not the first to arrive: that can be the tail's coefficient
    // wave, still in Sinkhorn. Every wave waits for both before it ends.
    const int wave = (int)__builtin_amdgcn_readfirstlane((uint32_t)tid) >> 5;   // scalar: a real branch
    __builtin_amdgcn_s_barrier_wait(-1);
    if (wave == 1) __builtin_amdgcn_s_barrier_signal(C1_CLUSTER);
    __builtin_amdgcn_s_barrier_wait(C1_CLUSTER);
    if (tid >= 32 && tid < 58) cl_arm(a, g, ch, tid - 32);
#else
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "cluster");
    __builtin_amdgcn_s_cluster_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "cluster");
    cl_arm(a, g, ch, tid);
    c1_phase4(a, g, ch, tid, q, c1_rms(a, k.xsq));
#endif
#else   // the LDS take and phase 3 of the flow above
    cl_take(a, g, tid, sh);
    C1_WG_SYNC();
    {
        Dsv41HcSeamArgs b = a;
        if (ch != HC_NCH - 1) b.fn = nullptr;
        HC_PHASE3(b, g, tid, sh);
    }
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "cluster");
    __builtin_amdgcn_s_cluster_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "cluster");
    cl_arm(a, g, ch, tid);
#if !HC_C1_LOAD
    c1_late_regs(a, g, ch, tid, q);
#endif
    c1_phase4(a, g, ch, tid, q, sh.rms[0]);
#endif
}
#endif
#endif   // HC_C1
#endif

#ifdef HC_CPU
// CPU workgroup simulator: workgroups in grid order, phases for tid 0..255.
static Shared g_sh;
static ThreadState g_ts[HC_THREADS];
static const Dsv41HcSeamArgs* g_wa;
static int g_wg, g_wbase;
static void run_phase4(int lane) { phase4(*g_wa, g_wg, g_wbase + lane, g_sh); }
#if HC_CLUSTER
static int g_cch;
static void run_cl4(int lane) { cl_phase4(*g_wa, g_wg, g_cch, g_wbase + lane, g_sh.rms); }
#if HC_C1
static C1Regs g_q[HC_NCH][HC_THREADS];
static float g_rms[HC_THREADS];
static void run_c14(int lane) { c1_phase4(*g_wa, g_wg, g_cch, g_wbase + lane, g_q[g_cch][g_wbase + lane], g_rms[g_wbase + lane]); }
// the HC_C1 flow, one token: phases of all 10 chunks between the cluster barriers, in the GPU's order
static void c1_cpu(const Dsv41HcSeamArgs& a, int g) {
    static ThreadState ts;
    for (int ch = 0; ch < HC_NCH; ++ch) {
        for (int tid = 0; tid < HC_THREADS; ++tid)
#if HC_C1_LOAD
            c1_phase1(a, g, ch, tid, g_q[ch][tid], g_sh);
#else
            phase1(a, g, ch, tid, ts, g_sh);
#endif
#if HC_C1_SUM
        for (int tid = 0; tid < HC_THREADS; ++tid) c1_sum1(tid, g_sh);
        for (int tid = 0; tid < 26; ++tid) part_push(part_slot(a, g, ch, tid), part_word(c1_sum2(tid, g_sh)));
#else
        for (int tid = 0; tid < 26; ++tid) part_push(part_slot(a, g, ch, tid), part_word(phase2_sum(tid, g_sh)));
#endif
    }
    (void)ts;
    g_wa = &a; g_wg = g;
    for (int ch = 0; ch < HC_NCH; ++ch) {
        g_cch = ch;
#if !HC_C1_LOAD
        for (int tid = 0; tid < HC_THREADS; ++tid) { c1_late_regs(a, g, ch, tid, g_q[ch][tid]); if (tid < 16) c1_late_base(a, tid, g_q[ch][tid]); }
#endif
#if HC_C1_TAKE
        static C1Take k[HC_THREADS];
        for (int tid = 0; tid < HC_THREADS; ++tid) {
            k[tid] = c1_take(a, g, ch == HC_NCH - 1 && tid < 16, tid);
            g_rms[tid] = c1_rms(a, k[tid].xsq);
        }
        if (ch == HC_NCH - 1) c1_coef16(a, g, k, g_q[ch]);
#else
        for (int tid = 0; tid < HC_THREADS; ++tid) cl_take(a, g, tid, g_sh);
        Dsv41HcSeamArgs b = a;
        if (ch != HC_NCH - 1) b.fn = nullptr;
        for (int tid = 0; tid < HC_THREADS; ++tid) HC_PHASE3(b, g, tid, g_sh);
        for (int tid = 0; tid < HC_THREADS; ++tid) g_rms[tid] = g_sh.rms[0];
#endif
        for (g_wbase = 0; g_wbase < HC_THREADS; g_wbase += 32) wave::execute(run_c14);
    }
    for (int ch = 0; ch < HC_NCH; ++ch) for (int tid = 0; tid < 26; ++tid) cl_arm(a, g, ch, tid);
}
extern "C" int c1_flow_calls;
int c1_flow_calls;
#endif
#endif
#if HC_BIG && !HC_C4
#if !HC_SPLIT4
static int g_sub;
static void run_phase4_big(int lane) { phase4_t<2>(*g_wa, g_wg * HC_TG + g_sub * 2, g_wbase + lane, g_sh.rms + g_sub * 2); }
#else
static int g_ch;
static void run_split4(int lane) {
    Split4Regs r;
    split4_load(*g_wa, g_wg, g_ch, g_wbase + lane, r);
    split4_phase4(*g_wa, g_wg, g_ch, g_wbase + lane, r, g_sh.rms);
}
#endif
#endif
// reductions run by the last call (exactly one per token group is correct)
extern "C" int dsv41_hc_seam_cpu_reductions;
int dsv41_hc_seam_cpu_reductions;
#if HC_C4
// HC_C4 model: per cluster, every chunk up to its published parts (cluster barrier), every chunk's reads (cluster
// barrier), then re-arm, phase 4 and the tail's coefficients. The chunk order inside each stage follows the seed.
static Shared g_c4sh[HC_NCH];
static C4Regs g_c4q[HC_NCH][HC_THREADS];
static C4Take g_c4k[HC_NCH][HC_THREADS];
static int g_c4ch;
static void run_c4p4(int lane) {
    const int tid = g_wbase + lane;
    c4_phase4(*g_wa, g_wg, g_c4ch, tid, g_c4q[g_c4ch][tid], g_c4k[g_c4ch][tid].xsq);
}
extern "C" int c4_common_calls;
int c4_common_calls;                                       // groups that took the C = true flow
template <bool C, int P> static void c4_cpu(const Dsv41HcSeamArgs& a, int groups, int seed) {
    static C4Fn ring[HC_THREADS][P];
    part_unfilled = part_overwrite = 0;
    g_wa = &a;
    for (int gi = 0; gi < groups; ++gi) {
        const int g = (int)(((long long)gi * (groups - 1) + seed) % groups);
        g_wg = g;
        memset(g_c4q, 0xff, sizeof g_c4q); memset(g_c4sh, 0xff, sizeof g_c4sh);     // NaN: a value used before it is set shows
        for (int i = 0; i < HC_NCH; ++i) {
            const int ch = (i * 3 + seed) % HC_NCH;
            Shared& sh = g_c4sh[ch];
            memset(ring, 0xff, sizeof ring);
            for (int n = 0; n < HC_THREADS; ++n) { const int tid = (n * 5 + seed) % HC_THREADS; c4_phase1<C, P>(a, g, ch, tid, g_c4q[ch][tid], ring[tid], sh); }
            if (!c4_parts(a)) continue;
            for (int tid = 0; tid < HC_THREADS; ++tid) c4_ssq(tid, sh);
            if (a.fn) for (int w = 0; w < HC_WAVES; ++w) c4_mixes_cpu<P>(a, ch, w, ring + 32 * w, sh);
            for (int tid = 0; tid < HC_THREADS; ++tid) c4_push(a, g, ch, tid, sh);
        }
        ++dsv41_hc_seam_cpu_reductions; c4_common_calls += C;
        if (!c4_parts(a)) continue;
        for (int ch = 0; ch < HC_NCH; ++ch) for (int tid = 0; tid < HC_THREADS; ++tid) g_c4k[ch][tid] = c4_take(a, g, ch, tid);
        for (int i = 0; i < HC_NCH; ++i) {
            const int ch = (i * 7 + seed) % HC_NCH;
            for (int tid = 0; tid < HC_THREADS; ++tid) c4_arm(a, g, ch, tid);
            g_c4ch = ch;
            for (g_wbase = 0; g_wbase < HC_THREADS; g_wbase += 32) wave::execute(run_c4p4);
            for (int tid = 0; tid < HC_THREADS; tid += 64)
                if (c4_is_coef(a, g, ch, tid)) c4_coef16(a, g * HC_TG + tid / 64, g_c4k[ch] + tid);
        }
    }
}
#endif
extern "C" void dsv41_hc_seam_cpu(const Dsv41HcSeamArgs* ap, int wg_order_seed) {
    dsv41_hc_seam_cpu_reductions = 0;
    const Dsv41HcSeamArgs& a = *ap;
    const int groups = (a.M + HC_TG - 1) / HC_TG, n = groups * HC_NCH;
#if HC_C4
    if (c4_common(a)) c4_cpu<true, HC_C4_PRE>(a, groups, wg_order_seed); else c4_cpu<false, HC_C4_PRE_GEN>(a, groups, wg_order_seed);
    (void)n;
    return;
#endif
#if HC_BIG && !HC_C4
    {
        // pass 1: every workgroup in the permuted order up to its 416 chunk values (a tail keeps them);
        // pass 2: each group's tail takes the pushed words, reduces, phase 4 in 2-token slices
        part_unfilled = part_overwrite = 0;
        float* own = (float*)malloc(sizeof(float) * (size_t)groups * HC_TG * 26);
        for (int i = 0; i < n; ++i) {
            const int b = (int)(((long long)i * (n - 1) + wg_order_seed) % n);
            const int g = b / HC_NCH, ch = b % HC_NCH;
          for (int p = 0; p < HC_NPASS; ++p) {             // HC_P2PASS: 2 passes of 8 tokens, else 1 of 16
#if HC_P1WIDE
            for (int tid = 0; tid < HC_THREADS; ++tid) phase1_wide(a, g, ch, tid, g_sh);
#else
            for (int tid = 0; tid < HC_THREADS; ++tid) phase1_big(a, g, ch, tid, g_sh, p);
#endif
#if HC_MXALIAS
            for (int tid = 0; tid < HC_THREADS; ++tid) ssq_level1(tid, g_sh);
            if (a.fn) for (int w = 0; w < HC_WAVES; ++w) mixes_wave(a, ch, w, g_sh);
#else
            if (a.fn) for (int w = 0; w < HC_WAVES; ++w) mixes_wave(a, ch, w, g_sh);
            for (int tid = 0; tid < HC_THREADS; ++tid) ssq_level1(tid, g_sh);
#endif
#if HC_P2PASS
            for (int f = 0; f < HC_PT * 26; ++f) {
                const float v = chunk_value(a, f, g_sh);
                const int t = g * HC_TG + p * HC_PT + f / 26;
                if (ch == HC_NCH - 1) own[(size_t)g * HC_TG * 26 + p * HC_PT * 26 + f] = v;
                else if (t < a.M) part_push(part_slot(a, t, ch, f % 26), part_word(v));
            }
#else
            for (int tid = 0; tid < HC_THREADS; ++tid) {  // the GPU thread mapping (chunk_fs)
                int ff[2]; bool hv[2];
                chunk_fs(tid, ff, hv);
                for (int q = 0; q < 2; ++q) {
                    if (!hv[q]) continue;
                    const int f = ff[q], t = g * HC_TG + f / 26;
                    const float v = chunk_value(a, f, g_sh);
                    if (ch == HC_NCH - 1) own[(size_t)g * HC_TG * 26 + f] = v;
                    else if (t < a.M) part_push(part_slot(a, t, ch, f % 26), part_word(v));
                }
            }
#endif
          }
        }
        for (int g = 0; g < groups; ++g) {
            for (int f = 0; f < HC_TG * 26; ++f) HC_PC(g_sh, f / 26, HC_NCH - 1, f % 26) = own[(size_t)g * HC_TG * 26 + f];
            for (int tid = 0; tid < HC_THREADS; ++tid) take_parts(a, g, tid, g_sh);
            ++dsv41_hc_seam_cpu_reductions;
#if HC_P3PAR
            for (int tid = 0; tid < HC_THREADS; ++tid) phase3_par(a, g, tid, g_sh);
#else
            for (int tid = 0; tid < HC_THREADS; ++tid) phase3(a, g, tid, g_sh);
#endif
            g_wa = &a; g_wg = g;
#if HC_SPLIT4
            if (a.norm_w) {
                for (int tid = 0; tid < HC_THREADS; ++tid) split4_publish(a, g, tid, g_sh);
                g_ch = HC_NCH - 1;
                for (g_wbase = 0; g_wbase < HC_THREADS; g_wbase += 32) wave::execute(run_split4);
            }
#else
            for (g_sub = 0; g_sub < HC_TG / 2; ++g_sub)
                for (g_wbase = 0; g_wbase < HC_THREADS; g_wbase += 32) wave::execute(run_phase4_big);
#endif
        }
#if HC_SPLIT4
        // pass 3: the other chunks, in the permuted order, take their rms and run phase 4 on their columns
        if (a.norm_w)
            for (int i = 0; i < n; ++i) {
                const int b = (int)(((long long)i * (n - 1) + wg_order_seed) % n);
                const int g = b / HC_NCH, ch = b % HC_NCH;
                if (ch == HC_NCH - 1) continue;
                for (int tid = 0; tid < HC_THREADS; ++tid) split4_take(a, g, ch, tid, g_sh);
                g_wa = &a; g_wg = g; g_ch = ch;
                for (g_wbase = 0; g_wbase < HC_THREADS; g_wbase += 32) wave::execute(run_split4);
            }
#endif
        free(own);
        return;
    }
#endif
#if HC_CLUSTER
    // cluster model: per token, phases 1-2 of its 10 chunks publish their parts (cluster barrier), then every
    // chunk takes all 10 x 26 and runs phase 3 (cluster barrier), then re-arms its slots and runs phase 4
    part_unfilled = part_overwrite = 0;
    for (int g = 0; g < groups; ++g) {
#if HC_C1
        if (c1_common(a)) { c1_cpu(a, g); ++c1_flow_calls; ++dsv41_hc_seam_cpu_reductions; continue; }
#endif
        for (int ch = 0; ch < HC_NCH; ++ch) {
            for (int tid = 0; tid < HC_THREADS; ++tid) phase1(a, g, ch, tid, g_ts[tid], g_sh);
            for (int tid = 0; tid < HC_RED; ++tid)
                if (g < a.M) part_push(part_slot(a, g, ch, tid), part_word(phase2_sum(tid, g_sh)));
        }
        float rms0 = 0.f;
        for (int ch = 0; ch < HC_NCH; ++ch) {
            for (int tid = 0; tid < HC_THREADS; ++tid) cl_take(a, g, tid, g_sh);
            Dsv41HcSeamArgs b = a;
            if (ch != HC_NCH - 1) b.fn = nullptr;            // only the tail writes coef_out
            for (int tid = 0; tid < HC_THREADS; ++tid) HC_PHASE3(b, g, tid, g_sh);
            if (ch == 0) rms0 = g_sh.rms[0];
            else if (g_sh.rms[0] != rms0 && a.lamport_err) *a.lamport_err = 1;   // every chunk must agree
        }
        ++dsv41_hc_seam_cpu_reductions;
        for (int ch = 0; ch < HC_NCH; ++ch) for (int tid = 0; tid < HC_THREADS; ++tid) cl_arm(a, g, ch, tid);
        g_wa = &a; g_wg = g;
        for (int ch = 0; ch < HC_NCH; ++ch) {
            g_cch = ch;
            for (g_wbase = 0; g_wbase < HC_THREADS; g_wbase += 32) wave::execute(run_cl4);
        }
    }
    (void)wg_order_seed;
    return;
#endif
#if HC_PUSH
    // pass 1: phases 1-2 of every workgroup in the permuted order; a tail chunk keeps its sums (its LDS);
    // pass 2: each group's tail takes the pushed words (all present: an empty one is flagged) and reduces
    part_unfilled = part_overwrite = 0;
    float* own = (float*)malloc(sizeof(float) * (size_t)groups * HC_RED);
    for (int i = 0; i < n; ++i) {
        const int b = (int)(((long long)i * (n - 1) + wg_order_seed) % n);
        const int g = b / HC_NCH, ch = b % HC_NCH;
        for (int tid = 0; tid < HC_THREADS; ++tid) phase1(a, g, ch, tid, g_ts[tid], g_sh);
        for (int tid = 0; tid < HC_RED; ++tid) {
            const float v = phase2_sum(tid, g_sh);
            const int t = g * HC_TG + tid / 26;
            if (ch == HC_NCH - 1) own[(size_t)g * HC_RED + tid] = v;
            else if (t < a.M) part_push(part_slot(a, t, ch, tid % 26), part_word(v));
        }
    }
    for (int g = 0; g < groups; ++g) {
        for (int tid = 0; tid < HC_RED; ++tid) HC_PC(g_sh, tid / 26, HC_NCH - 1, tid % 26) = own[(size_t)g * HC_RED + tid];
        for (int tid = 0; tid < HC_THREADS; ++tid) take_parts(a, g, tid, g_sh);
        ++dsv41_hc_seam_cpu_reductions;
        for (int tid = 0; tid < HC_THREADS; ++tid) HC_PHASE3(a, g, tid, g_sh);
        g_wa = &a; g_wg = g;
        for (g_wbase = 0; g_wbase < HC_THREADS; g_wbase += 32) wave::execute(run_phase4);
    }
    free(own);
    return;
#endif
    for (int i = 0; i < n; ++i) {
        // a fixed permutation of workgroup order: the last arriver differs per seed
        // stride n-1 is coprime with n: a true permutation for every grid
        const int b = (int)(((long long)i * (n - 1) + wg_order_seed) % n);
        const int g = b / HC_NCH, ch = b % HC_NCH;
        for (int tid = 0; tid < HC_THREADS; ++tid) phase1(a, g, ch, tid, g_ts[tid], g_sh);
        for (int tid = 0; tid < HC_THREADS; ++tid) phase2(a, g, ch, tid, g_sh);
        const uint32_t old = a.counters[g]++;
        if (old != HC_NCH - 1) continue;
        ++dsv41_hc_seam_cpu_reductions;
        for (int tid = 0; tid < HC_THREADS; ++tid) HC_PHASE3(a, g, tid, g_sh);
        g_wa = &a; g_wg = g;
        for (g_wbase = 0; g_wbase < HC_THREADS; g_wbase += 32) wave::execute(run_phase4);
        a.counters[g] = 0;
    }
}
#elif HC_C4
// LDS-only workgroup sync: no thread reads another thread's global stores before the first cluster barrier
#define C4_WG_SYNC() do { __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup", "local"); __builtin_amdgcn_s_barrier(); \
                          __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup", "local"); } while (0)
#define C4_CLUSTER_SYNC() do { __builtin_amdgcn_fence(__ATOMIC_RELEASE, "cluster"); __builtin_amdgcn_s_cluster_barrier(); \
                               __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "cluster"); } while (0)
// all 216 bytes of kernel arguments in one burst (else: a chain of scalar loads, each before the test that needs it)
typedef uint32_t c4_u16 __attribute__((ext_vector_type(16)));
typedef uint32_t c4_u4 __attribute__((ext_vector_type(4)));
DEV Dsv41HcSeamArgs c4_kargs() {
    c4_u16 x, y, z; c4_u4 u; uint64_t e;
    asm volatile("s_load_b512 %0, %5, 0x0\n\ts_load_b512 %1, %5, 0x40\n\ts_load_b512 %2, %5, 0x80\n\t"
                 "s_load_b128 %3, %5, 0xc0\n\ts_load_b64 %4, %5, 0xd0\n\ts_wait_kmcnt 0x0"
                 : "=&s"(x), "=&s"(y), "=&s"(z), "=&s"(u), "=&s"(e) : "s"(__builtin_amdgcn_kernarg_segment_ptr()));
    Dsv41HcSeamArgs a;
    static_assert(sizeof a == 216, "kernarg layout");
    __builtin_memcpy((char*)&a, &x, 64); __builtin_memcpy((char*)&a + 64, &y, 64); __builtin_memcpy((char*)&a + 128, &z, 64);
    __builtin_memcpy((char*)&a + 192, &u, 16); __builtin_memcpy((char*)&a + 208, &e, 8);
    return a;
}
template <bool C, int P> DEV void c4_flow(const Dsv41HcSeamArgs& a, int g, int ch, int tid, Shared& sh) {
    C4Regs q; C4Fn ring[P];
    c4_phase1<C, P>(a, g, ch, tid, q, ring, sh);
    if (!C && !c4_parts(a)) return;                       // Engram post: S only, no partials
    C4_WG_SYNC();                                         // red and st complete
    c4_ssq(tid, sh);
    if (C || a.fn) c4_mixes<C, P>(a, ch, tid >> 5, tid & 31, ring, sh);   // uniform: every lane runs the WMMA
    C4_WG_SYNC();                                         // rq and mx complete
    c4_push(a, g, ch, tid, sh);
    C4_CLUSTER_SYNC();                                    // all parts of the cluster visible
    const C4Take k = c4_take(a, g, ch, tid);
    C4_CLUSTER_SYNC();                                    // all reads done before any re-arm
    c4_arm(a, g, ch, tid);
    c4_phase4(a, g, ch, tid, q, k.xsq);
    if (c4_is_coef(a, g, ch, tid)) c4_coef(a, g * HC_TG + (tid >> 6), tid & 15, k);
}
// not a 10-workgroup cluster (dispatch-uniform): flag it and leave before any side effect
DEV bool c4_no_cluster(const Dsv41HcSeamArgs& a, int tid) {
    if (__builtin_amdgcn_s_getreg(0x199c) != 0 && __builtin_amdgcn_cluster_workgroup_max_id_x() == HC_NCH - 1) return false;
    if (tid == 0) c4_err(a);
    return true;
}
extern "C" __global__ __launch_bounds__(HC_THREADS) void dsv41_hc_seam(Dsv41HcSeamArgs ka) {
    __shared__ Shared sh;
    const Dsv41HcSeamArgs a = c4_kargs();
    const int tid = threadIdx.x, g = blockIdx.x / HC_NCH, ch = blockIdx.x % HC_NCH;
    // the common flow comes first in the code: the launch prefetch covers only the first 32,640 bytes
    uint32_t common = c4_common(a);
    asm volatile("" : "+s"(common));                        // one scalar test: the compiler then keeps this flow first
    if (__builtin_expect(common != 0, 1)) {
        if (c4_no_cluster(a, tid)) return;
        c4_flow<true, HC_C4_PRE>(a, g, ch, tid, sh);
        return;
    }
    if (c4_no_cluster(ka, tid)) return;
    c4_flow<false, HC_C4_PRE_GEN>(ka, g, ch, tid, sh);      // from memory: this flow indexes src[] at run time
}
#elif HC_BIG
#ifndef HC_RELAXF
#define HC_RELAXF 0
#endif
#if HC_RELAXF && (!HC_SPLIT4 || HC_P2PASS)
#error "HC_RELAXF: only with HC_SPLIT4 (each chunk runs phase 4 on its own xb), not with P2PASS"
#endif
#define HC_WG_SYNC() do { __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup"); __builtin_amdgcn_s_barrier(); \
                          __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup"); } while (0)
// HC_WIDE: only the ordinary seam (4 Lamport sources, S, mixes, norm), compiled with these facts as constants. The code of
// the other call shapes is left out, so the whole blob fits the launch prefetch (32,640 bytes). The host sends the other
// calls to the general blob (dsv41_launch_seam_wide). Outputs are bit-identical to the same HC_TG without HC_WIDE.
#ifndef HC_WIDE
#define HC_WIDE 0
#endif
#if HC_WIDE
DEV void big_body(const Dsv41HcSeamArgs& a, Shared& sh) {
#else
extern "C" __global__ __launch_bounds__(HC_THREADS) void dsv41_hc_seam(Dsv41HcSeamArgs a) {
    __shared__ Shared sh;
#endif
    const int tid = threadIdx.x, w = tid >> 5, lane = tid & 31;
    const int g = blockIdx.x / HC_NCH, ch = blockIdx.x % HC_NCH;   // ch = HC_NCH - 1: the tail (highest ids)
#ifndef HC_TIME_VARIANT
#define HC_TIME_VARIANT 0
#endif
    // HC_TIME_VARIANT (timing-only builds, wrong results): 1 entry, 2 after phase 1, 3 after the chunk values
    // (no push, no tail), 5 before phase 4
    if (HC_TIME_VARIANT == 1) return;
#if HC_P2PASS
    // 2 passes of 8 tokens; a chunk pushes each pass's 208 values, the tail keeps them in own[]
    static_assert(HC_NPASS == 2, "own0 / own1");
    float own0 = 0.f, own1 = 0.f;
#pragma unroll 1
    for (int p = 0; p < HC_NPASS; ++p) {                  // rolled: unrolled it took 157 VGPRs
        phase1_big(a, g, ch, tid, sh, p);
        if (HC_TIME_VARIANT == 2 && p == HC_NPASS - 1) return;
        HC_WG_SYNC();
        ssq_level1(tid, sh);                              // reads red before the mixes overwrite it
        HC_WG_SYNC();
        if (a.fn) mixes_wave(a, ch, w, lane, sh);
        HC_WG_SYNC();
        const bool hv = tid < HC_PT * 26;
        const float v = hv ? chunk_value(a, tid, sh) : 0.f;
        if (p == 0) own0 = v; else own1 = v;
        if (HC_TIME_VARIANT == 3) { if (v == 12345.f) a.part[0] = v; }
        else if (ch != HC_NCH - 1) {                      // uniform per workgroup
            __builtin_amdgcn_fence(__ATOMIC_RELEASE, "agent");    // S and xb of the pass before its part words
            __builtin_amdgcn_s_barrier();
            const int t = g * HC_TG + p * HC_PT + tid / 26;
            if (hv && t < a.M) part_push(part_slot(a, t, ch, tid % 26), part_word(v));
        }
        HC_WG_SYNC();                                     // mx / rq reads done before the next pass writes red, st
    }
    if (HC_TIME_VARIANT == 3) return;
    if (ch != HC_NCH - 1) {
#if HC_SPLIT4
        if (a.norm_w) {                                   // uniform; parts pushed before this wait
            Split4Regs r;
            split4_load(a, g, ch, tid, r);
            split4_take(a, g, ch, tid, sh);
            HC_WG_SYNC();
            if (HC_TIME_VARIANT == 5) return;
            split4_phase4(a, g, ch, tid, r, sh.rms);
        }
#endif
        return;
    }
    if (tid < HC_PT * 26) {
        HC_PC(sh, tid / 26, HC_NCH - 1, tid % 26) = own0;
        HC_PC(sh, HC_PT + tid / 26, HC_NCH - 1, tid % 26) = own1;
    }
#else
#if HC_WIDEPRE
    {   // the lane's fn words of the mixes, into the cache while phase 1 runs (32 bytes per K step of 16)
        const int r = lane & 15, hh = lane >> 4;
        const float* f = a.fn + (long long)(w >> 1) * HC_DIM + ch * HC_CHUNK + (w & 1) * 256 + 8 * hh;
#pragma unroll
        for (int q = 0; q < 16; ++q) {
            __builtin_prefetch(f + (long long)r * HC_FLAT + q * 16, 0, 3);
            __builtin_prefetch(f + (long long)(16 + (r & 7)) * HC_FLAT + q * 16, 0, 3);
        }
    }
#endif
#if HC_P1WIDE
    phase1_wide(a, g, ch, tid, sh);
#else
    phase1_big(a, g, ch, tid, sh);
#endif
    if (HC_TIME_VARIANT == 2) return;
    HC_WG_SYNC();
#if HC_MXALIAS
    ssq_level1(tid, sh);                                  // reads red before the mixes overwrite it
    HC_WG_SYNC();
    if (a.fn) mixes_wave(a, ch, w, lane, sh);
#else
    if (a.fn) mixes_wave(a, ch, w, lane, sh);             // uniform: every lane of every wave runs the WMMA
    ssq_level1(tid, sh);
#endif
    HC_WG_SYNC();
    int ff[2]; bool hv[2];
    chunk_fs(tid, ff, hv);                                // this thread's chunk values
    const int f0 = ff[0], f1 = ff[1];
    const bool h0 = hv[0], h1 = hv[1];
    const float v0 = h0 ? chunk_value(a, f0, sh) : 0.f, v1 = h1 ? chunk_value(a, f1, sh) : 0.f;
    if (HC_TIME_VARIANT == 3) { if (v0 == 12345.f && v1 == 12345.f) a.part[0] = v0; return; }   // keep the values live
#if HC_WIDE
    // same steps as below, with one copy of phase 4 for the tail and the chunks (code size: launch prefetch)
    static_assert(HC_SPLIT4 && HC_RELAXF && HC_P3PAR, "HC_WIDE: the shipped TG 8 / TG 16 options");
    Split4Regs rh;
    HC_WG_SYNC();                                         // own xb visible to split4_load; tail: mx / rq reads done
    if (ch != HC_NCH - 1) {
        if (h0 && g * HC_TG + f0 / 26 < a.M) part_push(part_slot(a, g * HC_TG + f0 / 26, ch, f0 % 26), part_word(v0));
        if (h1 && g * HC_TG + f1 / 26 < a.M) part_push(part_slot(a, g * HC_TG + f1 / 26, ch, f1 % 26), part_word(v1));
        split4_load(a, g, ch, tid, rh);
        split4_take(a, g, ch, tid, sh);
        HC_WG_SYNC();
    } else {
        if (h0) HC_PC(sh, f0 / 26, HC_NCH - 1, f0 % 26) = v0;
        if (h1) HC_PC(sh, f1 / 26, HC_NCH - 1, f1 % 26) = v1;
        split4_load(a, g, ch, tid, rh);
        take_parts(a, g, tid, sh);
        HC_WG_SYNC();
        phase3_par(a, g, tid, sh);
        HC_WG_SYNC();
        split4_publish(a, g, tid, sh);
    }
    split4_phase4(a, g, ch, tid, rh, sh.rms);
    return;
#endif
    if (ch != HC_NCH - 1) {                               // uniform per workgroup
#if HC_RELAXF
        // v2h: with SPLIT4 no workgroup reads another chunk's S or xb (the tail reads only the
        // parts, each chunk only its own xb), so the parts need no device-scope release; the workgroup sync
        // keeps this chunk's own xb visible to split4_load
        HC_WG_SYNC();
#else
        __builtin_amdgcn_fence(__ATOMIC_RELEASE, "agent");    // S and xb before the part words
        __builtin_amdgcn_s_barrier();
#endif
        if (h0 && g * HC_TG + f0 / 26 < a.M) part_push(part_slot(a, g * HC_TG + f0 / 26, ch, f0 % 26), part_word(v0));
        if (h1 && g * HC_TG + f1 / 26 < a.M) part_push(part_slot(a, g * HC_TG + f1 / 26, ch, f1 % 26), part_word(v1));
#if HC_SPLIT4
        if (a.norm_w) {                                   // uniform; parts pushed before this wait
            Split4Regs r;
            split4_load(a, g, ch, tid, r);                // own xb (stores done: the release fence above)
            split4_take(a, g, ch, tid, sh);
            HC_WG_SYNC();
            if (HC_TIME_VARIANT == 5) return;
            split4_phase4(a, g, ch, tid, r, sh.rms);
        }
#endif
        return;
    }
    HC_WG_SYNC();                                         // mx / rq reads done (pc overwrites red only)
    if (h0) HC_PC(sh, f0 / 26, HC_NCH - 1, f0 % 26) = v0;
    if (h1) HC_PC(sh, f1 / 26, HC_NCH - 1, f1 % 26) = v1;
#endif   // HC_P2PASS
#if HC_SPLIT4
    Split4Regs r4;
    if (a.norm_w) split4_load(a, g, ch, tid, r4);         // in flight during the parts poll
#endif
    take_parts(a, g, tid, sh);
    HC_WG_SYNC();
#if !HC_RELAXF
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "agent");    // the other chunks' xb
#endif
#if HC_P3PAR
    phase3_par(a, g, tid, sh);
#else
    phase3(a, g, tid, sh);
#endif
    HC_WG_SYNC();
#if HC_SPLIT4
    if (a.norm_w) split4_publish(a, g, tid, sh);
    if (HC_TIME_VARIANT == 5) return;
    if (a.norm_w) split4_phase4(a, g, ch, tid, r4, sh.rms);
#else
    if (HC_TIME_VARIANT == 5) return;
#pragma unroll 1
    for (int sub = 0; sub < HC_TG / 2; ++sub) phase4_t<2>(a, g * HC_TG + sub * 2, tid, sh.rms + sub * 2);   // 2-token slices: 4 took it past 256 VGPRs
#endif
}
#if HC_WIDE
extern "C" __global__ __launch_bounds__(HC_THREADS) void dsv41_hc_seam(Dsv41HcSeamArgs a) {
    __shared__ Shared sh;
    if (a.n_src != 4 || !(a.src_kind & HC_SRC_LAMPORT) || (a.src_kind & HC_SRC_IDENTITY) || !a.S || !a.fn || !a.norm_w) {
        // not an ordinary seam (dispatch-uniform; the host never sends one): flag it and leave before any side effect
        if (threadIdx.x == 0 && a.lamport_err) __hip_atomic_store(a.lamport_err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
        return;
    }
    a.n_src = 4; a.src_kind = HC_SRC_LAMPORT;             // constants from here on
    big_body(a, sh);
}
#endif
#else
extern "C" __global__ __launch_bounds__(HC_THREADS) void dsv41_hc_seam(Dsv41HcSeamArgs a) {
    __shared__ Shared sh;
    ThreadState T;
    const int tid = threadIdx.x;
    const int g = blockIdx.x / HC_NCH, ch = blockIdx.x % HC_NCH;
    // HC_TIME_VARIANT (timing-only builds for the GPU breakdown, wrong results): 1 return at entry,
    // 2 after phase 1, 3 after phase 2, 4 workgroup-scope instead of agent-scope fences, 5 after phase 3
#ifndef HC_TIME_VARIANT
#define HC_TIME_VARIANT 0
#endif
#if HC_TIME_VARIANT == 4
#define HC_DEV_SCOPE "workgroup"
#else
#define HC_DEV_SCOPE "agent"
#endif
    if (HC_TIME_VARIANT == 1) return;
#if HC_CLUSTER && defined(HC_C1) && HC_C1
#if HC_C1_KARG
    const Dsv41HcSeamArgs ka = c1_kargs();
#else
    const Dsv41HcSeamArgs& ka = a;
#endif
    if (__builtin_expect(c1_common(ka), 1)) {               // dispatch-uniform: one flow for the whole launch
        // not a 10-workgroup cluster: flag it and leave before any side effect (never touch the cluster barrier)
        if (__builtin_amdgcn_s_getreg(0x199c) == 0 || __builtin_amdgcn_cluster_workgroup_max_id_x() != HC_NCH - 1) {
            if (tid == 0 && ka.lamport_err) __hip_atomic_store(ka.lamport_err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
            return;
        }
        c1_flow(ka, g, ch, tid, sh);
        return;
    }
#endif
    phase1(a, g, ch, tid, T, sh);
    if (HC_TIME_VARIANT == 2) { asm volatile("" : : "v"(sh.red[tid][tid % 26])); return; }
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup");
#if HC_CLUSTER
    // a plain dispatch has no cluster: flag it and leave (never touch the cluster barrier)
    // and a cluster of any other size (dispatch-uniform too)
    if (__builtin_amdgcn_s_getreg(0x199c) == 0 || __builtin_amdgcn_cluster_workgroup_max_id_x() != HC_NCH - 1) {
        if (tid == 0 && a.lamport_err) __hip_atomic_store(a.lamport_err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
        return;
    }
    {
        const float v = tid < HC_RED ? phase2_sum(tid, sh) : 0.f;
        if (tid < HC_RED && g < a.M) part_push(part_slot(a, g, ch, tid), part_word(v));
    }
    if (HC_TIME_VARIANT == 3) return;
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "cluster");  // parts before the cluster barrier (only the cluster reads them)
    __builtin_amdgcn_s_cluster_barrier();                 // also a workgroup barrier: phase 2 reads of red done
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "cluster");
    cl_take(a, g, tid, sh);
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup");
    if (HC_TIME_VARIANT == 8) { asm volatile("" : : "v"(HC_PC(sh, 0, tid % 10, tid % 26))); return; }
    {   // every chunk needs rms; only the tail writes coef_out (one writer per word)
        Dsv41HcSeamArgs b = a;
        if (ch != HC_NCH - 1) b.fn = nullptr;
        HC_PHASE3(b, g, tid, sh);
    }
    if (HC_TIME_VARIANT == 5) return;   // rms kept by the sink in phase3_par
#if HC_TIME_VARIANT == 11   // no re-arm: workgroup barrier only (rms), phase 4 at once
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup");
#else
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "cluster");  // every chunk's slot reads done before the re-arm
    __builtin_amdgcn_s_cluster_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "cluster");
    if (HC_TIME_VARIANT == 10) { asm volatile("" : : "v"(sh.rms[0])); return; }
    cl_arm(a, g, ch, tid);
#endif
    cl_phase4(a, g, ch, tid, sh.rms);
    return;
#endif
#if HC_PUSH
    static_assert(HC_TIME_VARIANT != 4, "no counter in push builds");
    {
        const int tt = tid / 26, i = tid % 26, t = g * HC_TG + tt;
        const float v = tid < HC_RED ? phase2_sum(tid, sh) : 0.f;
        if (HC_TIME_VARIANT == 3) { if (tid < HC_RED && t < a.M && v == 12345.f) a.part[0] = v; return; }   // keep phase 2
        if (ch != HC_NCH - 1) {                           // uniform per workgroup
            __builtin_amdgcn_fence(__ATOMIC_RELEASE, "agent");    // S and xb before the part words
            __builtin_amdgcn_s_barrier();
            if (tid < HC_RED && t < a.M) part_push(part_slot(a, t, ch, i), part_word(v));
            return;
        }
        __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup");   // phase 2 reads of red done before pc
        __builtin_amdgcn_s_barrier();
        __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup");
        if (tid < HC_RED) HC_PC(sh, tt, HC_NCH - 1, i) = v;
    }
    take_parts(a, g, tid, sh);
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup");
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "agent");    // the other chunks' xb
    if (HC_TIME_VARIANT == 6) return;                     // timing only: parts taken, no phase 3
    HC_PHASE3(a, g, tid, sh);
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup");
    if (HC_TIME_VARIANT == 5 || HC_TIME_VARIANT == 7) return;
    phase4(a, g, tid, sh);
#else
    phase2(a, g, ch, tid, sh);
    if (HC_TIME_VARIANT == 3) return;
    // publish S, xb, part device-wide, then count this workgroup in
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, HC_DEV_SCOPE);
    __builtin_amdgcn_s_barrier();
    if (tid == 0)
        sh.last = __hip_atomic_fetch_add(a.counters + g, 1u, HC_TIME_VARIANT == 4 ? __ATOMIC_RELAXED : __ATOMIC_ACQ_REL,
                                         __HIP_MEMORY_SCOPE_AGENT) == HC_NCH - 1;
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup");
    if (!sh.last) return;
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, HC_DEV_SCOPE);    // see the other workgroups' xb and part
    HC_PHASE3(a, g, tid, sh);
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup");
    if (HC_TIME_VARIANT == 5) { if (tid == 0) __hip_atomic_store(a.counters + g, 0u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT); return; }
    phase4(a, g, tid, sh);
    if (tid == 0) __hip_atomic_store(a.counters + g, 0u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT);
#endif
}
#endif
