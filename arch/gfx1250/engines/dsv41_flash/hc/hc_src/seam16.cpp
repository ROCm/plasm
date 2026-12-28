// Copyright (c) 2026 Advanced Micro Devices, Inc. All rights reserved.
// SPDX-License-Identifier: MIT
// Hyper-connection seam for 385 to 1,024 rows: the ordinary seam only (4 Lamport sources, S, mixes, norm, quant).
// Same arguments and the same outputs, bit for bit, as k_dsv41_hc_seam_tg16w_push. `part` and `counters` are not used.
//
// Grid: ceil(M / 16) x NG groups of TH threads, hardware clusters of NG. A cluster owns 16 tokens, a group NB blocks of 256 columns.
//   NB 5: NG 4, 640 threads, one group a CU (256 groups at 1,024 rows).   NB 2: NG 10, 256 threads, two groups a CU.
// 1. Every load of phase 1 goes out before the first wait, the first two weight blocks before that. A wave owns one block of 4 tokens;
//    each store of a wave is 512 bytes = 4 full lines. xB stays in registers.
// 2. Mixes: wave u = unit (block u / 4, stream u % 4) x 16 tokens x 24 mixes, F32 WMMA in the K order of the reference build.
// 3. The sums go to the cluster through the token's own xn row (written again in phase 4): one record of full lines a token and group.
// 4. Cluster barrier, reads, second cluster barrier (all reads done), then norm and quant; the first waves also run Sinkhorn.
// Sum orders of the reference: ssq / xsq per 64 columns = (even column pairs in order) + (odd ones), then 8 of these a chunk of 512, then 10 chunks.
// Mixes: 256 columns in WMMA order, then stream 0 left half, stream 0 right half, stream 1 left ... a chunk, then 10 chunks. With NB 5 the chunks
// 2 and 7 lie in two groups: these groups send the 4 + 4 unit values, not a sum.
#include "dsv41_hc_seam.h"
#include <stddef.h>
#include <hip/hip_runtime.h>
#pragma clang fp contract(off)
#define DEV static __device__ inline __attribute__((always_inline))
#ifndef NB
#define NB 5
#endif
#ifndef NT_S                             // non-temporal hint on the stores of S and xb
#define NT_S 0
#endif
#ifndef NT_ARM                           // the same on the re-arm stores of the inbox
#define NT_ARM 0
#endif
#ifndef INT_ROUND                        // 1: BF16 rounding with integer steps as in the reference, 0: v_cvt_pk_bf16_f32
#define INT_ROUND 0
#endif
#ifndef STOP                             // timing builds with wrong results: end after 4 the first loads (nothing stored), 1 phase 1, 2 the mixes, 3 the records and the first cluster barrier
#define STOP 0
#endif
constexpr int TG = 16, NG = 20 / NB, WV = 4 * NB, TH = WV * 32, KT = 32, DEPTH = 2, NBLK = 256 / KT;
constexpr int REC = NB == 5 ? 40 : 8;    // lanes of 16 bytes in one record (token, group)
static_assert((NB == 5 || NB == 2) && TG * REC <= TH && NG * REC * 16 <= HC_DIM * 2, "shape");
#define G1 __attribute__((address_space(1)))
#define ORDER() asm volatile("" ::: "memory")
typedef uint32_t v4u __attribute__((ext_vector_type(4)));
typedef uint32_t v2u __attribute__((ext_vector_type(2)));
typedef float v2f __attribute__((ext_vector_type(2)));
typedef float v4f __attribute__((ext_vector_type(4)));
typedef float v8f __attribute__((ext_vector_type(8)));
typedef short v2s __attribute__((ext_vector_type(2)));
typedef __bf16 v2b __attribute__((ext_vector_type(2)));
typedef int v4i __attribute__((ext_vector_type(4)));
typedef int v8i __attribute__((ext_vector_type(8)));
__device__ void wait_tensor(short) __asm("llvm.amdgcn.s.wait.tensorcnt");

union Unit { alignas(16) float fn[DEPTH][HC_MIX][KT + 4]; alignas(16) float mx[TG][HC_MIX]; };   // the ring, then this unit's 16 x 24 sums
struct Shared {
    alignas(16) uint16_t st[TG][WV * 256 + 16];   // S, BF16 [token][unit][column]; 32 bytes more a row against bank conflicts
    Unit un[WV];
    alignas(16) float rq[NB][4][TG][2];           // ssq, xsq of 64 columns
};
static_assert(sizeof(Shared) <= (NB == 5 ? 327680 : 163840), "groups a CU");

DEV float hi2f(uint32_t w) { return __builtin_bit_cast(float, w & 0xffff0000u); }
DEV float lo2f(uint32_t w) { return __builtin_bit_cast(float, w << 16); }
DEV uint32_t pack_bf(float a, float b) {
#if INT_ROUND
    const auto r = [](float f) __attribute__((always_inline)) { uint32_t u = __builtin_bit_cast(uint32_t, f); u += 0x7fffu + ((u >> 16) & 1u); return u; };
    return (r(a) >> 16) | (r(b) & 0xffff0000u);
#else
    return __builtin_bit_cast(uint32_t, __builtin_convertvector((v2f{a, b}), v2b));
#endif
}
DEV float inv_pos(float x) { return __builtin_amdgcn_rcpf(x); }
DEV float sigm(float x) { return inv_pos(1.f + expf(-x)); }
DEV uint32_t uni(uint32_t x) { return __builtin_amdgcn_readfirstlane(x); }
DEV v4u gld(const void* b, long long off) { return *(const G1 v4u*)((const G1 char*)b + off); }
DEV void gst(void* b, long long off, v4u v) { *(G1 v4u*)((G1 char*)b + off) = v; }
DEV void gst_s(void* b, long long off, v4u v) {
#if NT_S
    __builtin_nontemporal_store(v, (G1 v4u*)((G1 char*)b + off));
#else
    gst(b, off, v);
#endif
}
// 16-byte load and store with system scope (inbox): buffer builtins, so that the compiler sees them as loads and places the waits
#define HC_BUF_CFG 0x31004000u
constexpr int CPOL_SYS = 24, CPOL_NT = 1;                 // gfx12 cache policy: scope in bits 4:3, temporal hint in bits 2:0
DEV __amdgpu_buffer_rsrc_t rsrc(const void* b) { return __builtin_amdgcn_make_buffer_rsrc(const_cast<void*>(b), 0, 0x7fffffff, HC_BUF_CFG); }
DEV v4u lam_ld(const void* b, uint32_t off) { return __builtin_amdgcn_raw_buffer_load_b128(rsrc(b), off, 0, CPOL_SYS); }
DEV void lam_arm(const void* b, uint32_t off) {
    const v4u e = {HC_LAMPORT_EMPTY, HC_LAMPORT_EMPTY, HC_LAMPORT_EMPTY, HC_LAMPORT_EMPTY};
    __builtin_amdgcn_raw_buffer_store_b128(e, rsrc(b), off, 0, CPOL_SYS | (NT_ARM ? CPOL_NT : 0));
}
DEV v2s min2(v2s a, v2s b) { return __builtin_elementwise_min(a, b); }
// a half of 0x8000 is the smallest signed 16-bit value: one packed minimum over the 4 slots finds every empty half
DEV bool any_empty(const v4u (&w)[4]) {
    v2s m = __builtin_bit_cast(v2s, w[0][0]);
#pragma unroll
    for (int i = 1; i < 16; ++i) m = min2(m, __builtin_bit_cast(v2s, w[i >> 2][i & 3]));
    return m[0] == (short)0x8000 || m[1] == (short)0x8000;
}
// block blk of unit u: 24 rows of 32 columns, 16 bytes of space after each row
DEV void fn_issue(const float* fn, int gi, int u, int blk, float* dst) {
    const uint64_t addr = (uint64_t)(uintptr_t)(fn + (long long)(u & 3) * HC_DIM + (gi * NB + (u >> 2)) * 256 + blk * KT);
    constexpr int bytes = KT * 4, ctrl = (int)((1u << 20) | (4u << 22) | (3u << 25));
    const v4i base = {1, (int)uni((uint32_t)(uintptr_t)dst), (int)uni((uint32_t)addr), (int)(0x80000000u | (uni((uint32_t)(addr >> 32)) & 0x01ffffffu))};
    const v8i layout = {ctrl, bytes << 16, HC_MIX << 16, bytes << 16, HC_MIX, HC_FLAT * 4, 1 << 16, 0};
    __builtin_amdgcn_tensor_load_to_lds(base, layout, v4i{}, v4i{}, v8i{}, 1);
}
template <int C> DEV float quad(float x) { return __builtin_bit_cast(float, __builtin_amdgcn_mov_dpp(__builtin_bit_cast(int, x), C * 0x55, 15, 15, false)); }
template <int I> DEV float oct(float x) { return __builtin_bit_cast(float, __builtin_amdgcn_mov_dpp8(__builtin_bit_cast(uint32_t, x), I * 0x249249u)); }
DEV uint32_t lane16(uint32_t w, uint32_t sel) { return __builtin_amdgcn_permlane16(w, w, sel, sel, false, false); }
DEV float lane16f(float x, uint32_t sel) { return __builtin_bit_cast(float, lane16(__builtin_bit_cast(uint32_t, x), sel)); }
DEV float rowsum(float x) { return ((quad<0>(x) + quad<1>(x)) + quad<2>(x)) + quad<3>(x); }
DEV float colsum(float x) { return ((lane16f(x, 0x32103210u) + lane16f(x, 0x76547654u)) + lane16f(x, 0xba98ba98u)) + lane16f(x, 0xfedcfedcu); }
// 64 columns = the 4 column pairs of 8 lanes: even pairs in order, odd pairs in order, then the sum of both
DEV float sum64(const float (&p)[4]) {
    float a = 0.f, b = 0.f;
#define ONE(i) a += oct<i>(p[0]); a += oct<i>(p[2]); b += oct<i>(p[1]); b += oct<i>(p[3]);
    ONE(0) ONE(1) ONE(2) ONE(3) ONE(4) ONE(5) ONE(6) ONE(7)
#undef ONE
    return a + b;
}
DEV const char* rec_at(const Dsv41HcSeamArgs& a, int t, int gi) { return (const char*)a.xn + (long long)t * (HC_DIM * 2) + gi * (REC * 16); }

// ssq and xsq of token t from the records of the cluster, in the order of the reference
DEV void take_norms(const Dsv41HcSeamArgs& a, int t, float& ssq, float& xsq) {
    ssq = 0.f; xsq = 0.f;
#if NB == 5
    v4f q[NG][3];
#pragma unroll
    for (int i = 0; i < NG; ++i)
#pragma unroll
        for (int k = 0; k < 2 + (i & 1); ++k) q[i][k] = __builtin_bit_cast(v4f, gld(rec_at(a, t, i), k * 16));
#pragma unroll
    for (int i = 0; i < NG; i += 2) {
        ssq += q[i][0][0]; ssq += q[i][0][1]; xsq += q[i][0][2]; xsq += q[i][0][3];
        float s = q[i][1][0], x = q[i][1][1];             // 4 of the 8 parts of the split chunk are summed already
#pragma unroll
        for (int e = 0; e < 4; ++e) { s += q[i + 1][1][e]; x += q[i + 1][2][e]; }
        ssq += s; xsq += x;
        ssq += q[i + 1][0][0]; ssq += q[i + 1][0][1]; xsq += q[i + 1][0][2]; xsq += q[i + 1][0][3];
    }
#else
    v2f q[NG];
#pragma unroll
    for (int i = 0; i < NG; ++i) q[i] = *(const G1 v2f*)(const G1 char*)rec_at(a, t, i);
#pragma unroll
    for (int i = 0; i < NG; ++i) { ssq += q[i][0]; xsq += q[i][1]; }
#endif
}
constexpr int NV = NB == 5 ? 6 : 1;
DEV void mix_load(const Dsv41HcSeamArgs& a, int t, int m, float (&v)[NG][NV]) {
#pragma unroll
    for (int i = 0; i < NG; ++i)
#pragma unroll
        for (int k = 0; k < NV; ++k) v[i][k] = *(const G1 float*)((const G1 char*)rec_at(a, t, i) + (NB == 5 ? 64 : 16) + k * 96 + m * 4);
}
DEV float mix_sum(const float (&v)[NG][NV]) {
    float r = 0.f;
#if NB == 5
#pragma unroll
    for (int i = 0; i < NG; i += 2) {
        r += v[i][0]; r += v[i][1];
        float s = 0.f;
#pragma unroll
        for (int k = 0; k < 4; ++k) { s += v[i][2 + k]; s += v[i + 1][2 + k]; }
        r += s; r += v[i + 1][0]; r += v[i + 1][1];
    }
#else
#pragma unroll
    for (int i = 0; i < NG; ++i) r += v[i][0];
#endif
    return r;
}
#define WG_SYNC() do { __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup", "local"); __builtin_amdgcn_s_barrier(); \
                       __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup", "local"); } while (0)
#define CLUSTER_SYNC() do { __builtin_amdgcn_fence(__ATOMIC_RELEASE, "cluster"); __builtin_amdgcn_s_cluster_barrier(); \
                            __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "cluster"); } while (0)

extern "C" __global__ __launch_bounds__(TH) void dsv41_hc_seam(Dsv41HcSeamArgs a) {
    __shared__ Shared sh;
    const int tid = threadIdx.x, w = (int)uni(tid >> 5), lane = tid & 31;
    const int g = blockIdx.x / NG, gi = blockIdx.x % NG, b = w >> 2, t00 = g * TG;
    fn_issue(a.fn, gi, w, 0, &sh.un[w].fn[0][0][0]);
    fn_issue(a.fn, gi, w, 1, &sh.un[w].fn[1][0][0]);

    // ---- 1: o, S, xB. The wave has tokens 4 (w % 4) .. + 3 and block b, a lane 8 columns.
    const int col = (gi * NB + b) * 256;                                  // first column of the wave
    const uint32_t loff = lane * 16;
    int tk[4]; bool live[4]; v4u lw[4][4], rw[4][4], xb[4]; float rs[4], rx[4];
#pragma unroll
    for (int i = 0; i < 4; ++i) { const int t = t00 + (w & 3) * 4 + i; live[i] = t < a.M; tk[i] = live[i] ? t : a.M - 1; }   // a dead token reads the last row; not used
#pragma unroll
    for (int i = 0; i < 4; ++i) {
        const long long ro = ((long long)tk[i] * HC_FLAT + col) * 2; const uint32_t io = (uint32_t)(((long long)tk[i] * a.src_ld + col) * 2);
#pragma unroll
        for (int s = 0; s < 4; ++s) lw[i][s] = lam_ld(a.src[s], io + loff);
#pragma unroll
        for (int s = 0; s < 4; ++s) rw[i][s] = gld((const char*)a.R + ro + s * (HC_DIM * 2), loff);
    }
    ORDER();
    if (STOP == 4) {                                      // all 32 loads of the lane and the two weight blocks have arrived
#pragma unroll
        for (int i = 0; i < 4; ++i)
#pragma unroll
            for (int s = 0; s < 4; ++s) asm volatile("" :: "v"(lw[i][s]), "v"(rw[i][s]));
        asm volatile("" :: "v"(threadIdx.x));              // keeps the thread number: else its register is written while the start prefetch may still read it
        wait_tensor(0); return;
    }
#pragma unroll
    for (int i = 0; i < 4; ++i) {
        const float* c = a.coef_in + (long long)tk[i] * HC_MIX;
        const long long ro = ((long long)tk[i] * HC_FLAT + col) * 2; const uint32_t io = (uint32_t)(((long long)tk[i] * a.src_ld + col) * 2);
        if (live[i] && __builtin_expect(__builtin_amdgcn_ballot_w32(any_empty(lw[i])) != 0, 0)) {   // a late sender: the whole wave reads again
#pragma unroll 1
            for (uint32_t n = 0;; ++n) {
                ORDER();                                  // without it the compiler moves the loads out of the loop (found by bench --late)
#pragma unroll
                for (int s = 0; s < 4; ++s) lw[i][s] = lam_ld(a.src[s], io + loff);
                if (__builtin_amdgcn_ballot_w32(any_empty(lw[i])) == 0) break;
                if (n == (1u << 20)) { if (a.lamport_err) __hip_atomic_store(a.lamport_err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM); break; }
            }
        }
        if (live[i])
#pragma unroll
            for (int s = 0; s < 4; ++s) lam_arm(a.src[s], io + loff);
        v4u sw[4]; float ps[4], px[4];
#pragma unroll
        for (int p = 0; p < 4; ++p) {
            float o0 = 0.f, o1 = 0.f, r0[4], r1[4];
#pragma unroll
            for (int s = 0; s < 4; ++s) { o0 += lo2f(lw[i][s][p]); o1 += hi2f(lw[i][s][p]); r0[s] = lo2f(rw[i][s][p]); r1[s] = hi2f(rw[i][s][p]); }
            const uint32_t o = pack_bf(o0, o1); o0 = lo2f(o); o1 = hi2f(o);
            float q = 0.f, x0 = 0.f, x1 = 0.f;
#pragma unroll
            for (int k = 0; k < 4; ++k) {
                float m0 = c[8 + k] * r0[0], m1 = c[8 + k] * r1[0];
#pragma unroll
                for (int j = 1; j < 4; ++j) { m0 += c[8 + 4 * j + k] * r0[j]; m1 += c[8 + 4 * j + k] * r1[j]; }
                const uint32_t v = pack_bf(c[4 + k] * o0 + m0, c[4 + k] * o1 + m1);
                sw[k][p] = v;
                const float v0 = lo2f(v), v1 = hi2f(v);
                q += v0 * v0; q += v1 * v1;
                if (k == 0) { x0 = c[0] * v0; x1 = c[0] * v1; } else { x0 += c[k] * v0; x1 += c[k] * v1; }
            }
            const uint32_t x = pack_bf(x0, x1);
            xb[i][p] = x; ps[p] = q; px[p] = lo2f(x) * lo2f(x) + hi2f(x) * hi2f(x);
        }
        if (live[i]) {
#pragma unroll
            for (int k = 0; k < 4; ++k) gst_s((char*)a.S + ro + k * (HC_DIM * 2), loff, sw[k]);
            gst_s((char*)a.xb + (long long)tk[i] * (HC_DIM * 2) + col * 2, loff, xb[i]);
        }
#pragma unroll
        for (int k = 0; k < 4; ++k) *(v4u*)&sh.st[(w & 3) * 4 + i][(b * 4 + k) * 256 + lane * 8] = sw[k];
        rs[i] = sum64(ps); rx[i] = sum64(px);
        asm volatile("" : "+v"(rs[i]), "+v"(rx[i]));     // no sum is put off to the end (registers)
        __builtin_amdgcn_sched_barrier(0);
    }
    {   // the 8 lanes of 64 columns have the same sums: lane i of them stores token i
        const int i = lane & 7;
        const float s = i == 0 ? rs[0] : i == 1 ? rs[1] : i == 2 ? rs[2] : rs[3], x = i == 0 ? rx[0] : i == 1 ? rx[1] : i == 2 ? rx[2] : rx[3];
        if (i < 4) *(v2f*)sh.rq[b][lane >> 3][(w & 3) * 4 + i] = v2f{s, x};
    }
    WG_SYNC();
    if (STOP == 1) { wait_tensor(0); return; }            // the first two weight blocks have to be in the LDS before the group gives it back

    // ---- 2: mixes of unit w. A: 16 tokens; B: mixes 0..15, then 16..23 (lanes 8..15 repeat them, not used)
    {
        const int r = lane & 15, h = lane >> 4;
        const uint16_t* s0 = &sh.st[r][w * 256 + 8 * h];
        v8f c0 = {}, c1 = {};
#pragma unroll
        for (int blk = 0; blk < NBLK; ++blk) {
            wait_tensor((short)(blk < NBLK - 1 ? 1 : 0));
            ORDER();
            const float *f0 = &sh.un[w].fn[blk & 1][r][8 * h], *f1 = &sh.un[w].fn[blk & 1][16 + (r & 7)][8 * h];
#pragma unroll
            for (int sub = 0; sub < KT / 16; ++sub) {
                const v4u av = *(const v4u*)(s0 + blk * KT + sub * 16);
                const v4f x[2] = {*(const v4f*)(f0 + sub * 16), *(const v4f*)(f0 + sub * 16 + 4)}, y[2] = {*(const v4f*)(f1 + sub * 16), *(const v4f*)(f1 + sub * 16 + 4)};
#pragma unroll
                for (int j = 0; j < 4; ++j) {
                    const v2f A = {lo2f(av[j]), hi2f(av[j])}, X = {x[j >> 1][(j & 1) * 2], x[j >> 1][(j & 1) * 2 + 1]}, Y = {y[j >> 1][(j & 1) * 2], y[j >> 1][(j & 1) * 2 + 1]};
                    c0 = __builtin_amdgcn_wmma_f32_16x16x4_f32(false, A, false, X, (short)0, c0, false, false);
                    c1 = __builtin_amdgcn_wmma_f32_16x16x4_f32(false, A, false, Y, (short)0, c1, false, false);
                }
            }
            __builtin_amdgcn_sched_barrier(0);
            asm volatile("s_wait_dscnt 0" ::: "memory");  // the slot is read before it is filled again (or holds the sums)
            if (blk + DEPTH < NBLK) fn_issue(a.fn, gi, w, blk + DEPTH, &sh.un[w].fn[blk & 1][0][0]);
        }
#pragma unroll
        for (int v = 0; v < 8; ++v) sh.un[w].mx[8 * h + v][r] = c0[v];
        if (r < 8)
#pragma unroll
            for (int v = 0; v < 8; ++v) sh.un[w].mx[8 * h + v][16 + r] = c1[v];
    }
    WG_SYNC();
    if (STOP == 2) return;

    // ---- 3: records. Thread = 16 bytes of the record of token tid / REC.
    if (tid < TG * REC) {
        const int tt = tid / REC, k = tid % REC;
        constexpr int K0 = NB == 5 ? 4 : 1;
        const int first = NB == 5 ? (gi & 1) : 0, split = NB == 5 ? 4 * (1 - (gi & 1)) : 0;   // first whole chunk's block; block of the split chunk
        v4f v = {};
        if (k < K0) {
            const auto half = [&](float s, int bb, int e) __attribute__((always_inline)) {     // s + the 4 values of 64 columns of block bb
#pragma unroll
                for (int q = 0; q < 4; ++q) s += sh.rq[bb][q][tt][e];
                return s;
            };
#if NB == 5
            if (k == 0) v = v4f{half(half(0.f, first, 0), first + 1, 0), half(half(0.f, first + 2, 0), first + 3, 0), half(half(0.f, first, 1), first + 1, 1), half(half(0.f, first + 2, 1), first + 3, 1)};
            else if (gi & 1) { if (k < 3) v = v4f{sh.rq[split][0][tt][k - 1], sh.rq[split][1][tt][k - 1], sh.rq[split][2][tt][k - 1], sh.rq[split][3][tt][k - 1]}; }
            else if (k == 1) v = v4f{half(0.f, split, 0), half(0.f, split, 1), 0.f, 0.f};
#else
            v = v4f{half(half(0.f, 0, 0), 1, 0), half(half(0.f, 0, 1), 1, 1), 0.f, 0.f};
#endif
        } else if (k - K0 < NV * 6) {
            const int val = (k - K0) / 6, m = (k - K0) % 6 * 4, cb = first + (val & 1) * 2;
            v4f p[8];
#pragma unroll
            for (int s = 0; s < 8; ++s) p[s] = *(const v4f*)&sh.un[(cb + (s & 1)) * 4 + (s >> 1)].mx[tt][m];
#pragma unroll
            for (int s = 0; s < 8; ++s) v += p[s];
            if (NB == 5 && val >= 2) v = *(const v4f*)&sh.un[split * 4 + (val - 2)].mx[tt][m];
        }
        if (t00 + tt < a.M) gst((char*)rec_at(a, t00 + tt, gi), k * 16, __builtin_bit_cast(v4u, v));
    }
    CLUSTER_SYNC();
    if (STOP == 3) return;

    // ---- 4: rms of the wave's 4 tokens; waves 0.. also take the mixes of the tokens gi, gi + NG, .. (a half wave each)
    float ssq, xsq, rms[4];
    const v4u nw = gld(a.norm_w, (long long)col * 2 + loff);
    take_norms(a, tk[0] + ((lane & 3) < (live[1] ? live[2] ? live[3] ? 4 : 3 : 2 : 1) ? (lane & 3) : 0), ssq, xsq);
    const int j = lane & 15, slot = w * 2 + (lane >> 4), tc = gi + NG * slot;
    const bool cw = gi + NG * w * 2 < TG && t00 + gi + NG * w * 2 < a.M;       // the wave has a live token
    const bool cl = tc < TG && t00 + tc < a.M;
    float va[NG][NV], vb[NG][NV], cssq = 0.f, cxsq, bs = 0.f, bb = 0.f, sc[3];
    if (cw) {
        if (cl) {
            mix_load(a, t00 + tc, 8 + j, va); if (j < 8) mix_load(a, t00 + tc, j, vb);
            take_norms(a, t00 + tc, cssq, cxsq);
        }
        bs = a.base[8 + j]; bb = a.base[j]; sc[0] = a.scale[0]; sc[1] = a.scale[1]; sc[2] = a.scale[2];
    }
    asm volatile("s_wait_loadcnt 0" ::: "memory");
    __builtin_amdgcn_s_cluster_barrier();                 // every record is read before a row of xn is written
    ORDER();
    {
        const float q = 1.f / sqrtf(xsq * (1.f / HC_DIM) + a.norm_eps);
        rms[0] = quad<0>(q); rms[1] = quad<1>(q); rms[2] = quad<2>(q); rms[3] = quad<3>(q);
    }
    uint32_t eb[4];
#pragma unroll
    for (int i = 0; i < 4; ++i) {
        v4u y; float f[8], am = 0.f;
#pragma unroll
        for (int p = 0; p < 4; ++p) {
            y[p] = pack_bf(lo2f(nw[p]) * (lo2f(xb[i][p]) * rms[i]), hi2f(nw[p]) * (hi2f(xb[i][p]) * rms[i]));
            f[2 * p] = lo2f(y[p]); f[2 * p + 1] = hi2f(y[p]);
            am = fmaxf(am, fmaxf(fabsf(f[2 * p]), fabsf(f[2 * p + 1])));
        }
        am = fmaxf(fmaxf(quad<0>(am), quad<1>(am)), fmaxf(quad<2>(am), quad<3>(am)));          // 32 columns = 4 lanes
        const uint32_t u = __builtin_bit_cast(uint32_t, fmaxf(am, 1e-4f) * (1.f / 448.f));
        const int e = (int)((u >> 23) & 0xff) - 127 + ((u & 0x7fffff) != 0);                   // scale 2^e, rounded up
        const float inv = __builtin_bit_cast(float, (uint32_t)(127 - e) << 23);
        uint32_t qq[4];
#pragma unroll
        for (int p = 0; p < 4; ++p) qq[p] = (uint32_t)__builtin_amdgcn_cvt_pk_fp8_f32(fminf(fmaxf(f[2 * p] * inv, -448.f), 448.f), fminf(fmaxf(f[2 * p + 1] * inv, -448.f), 448.f), 0, false) & 0xffffu;
        eb[i] = (uint32_t)(e + 127) & 0xffu;
        if (live[i]) {
            gst((char*)a.xn + (long long)tk[i] * (HC_DIM * 2) + col * 2, loff, y);
            *(G1 v2u*)((G1 char*)a.xq + (long long)tk[i] * HC_DIM + col + lane * 8) = v2u{qq[0] | (qq[1] << 16), qq[2] | (qq[3] << 16)};
        }
    }
    {   // scales: lanes 0..3 of each half wave store the 4 bytes of its 128 columns for token lane
        const int i = lane & 3;
        const uint32_t e = i == 0 ? eb[0] : i == 1 ? eb[1] : i == 2 ? eb[2] : eb[3];
        const uint32_t d = lane16(e, 0x32103210u) | (lane16(e, 0x76547654u) << 8) | (lane16(e, 0xba98ba98u) << 16) | (lane16(e, 0xfedcfedcu) << 24);
        const int t = t00 + (w & 3) * 4 + i;
        if (j < 4 && t < a.M) *(G1 uint32_t*)((G1 char*)a.xs + (long long)t * (HC_DIM / 32) + col / 32 + (lane >> 4) * 4) = d;
    }
    if (cw && cl) {                                       // coefficients of the next seam: lane j = Sinkhorn entry j, lanes 0..7 also pre / post j
        const float rsq = 1.f / sqrtf(cssq * (1.f / HC_FLAT) + a.norm_eps), eps = a.hc_eps;
        G1 float* out = (G1 float*)a.coef_out + (long long)(t00 + tc) * HC_MIX;
        if (j < 8) {
            const float mj = mix_sum(vb) * rsq;
            out[j] = j < 4 ? sigm(mj * sc[0] + bb) + eps : 2.f * sigm(mj * sc[1] + bb);
        }
        const float x = mix_sum(va) * rsq * sc[2] + bs;
        const float e = expf(x - fmaxf(fmaxf(quad<0>(x), quad<1>(x)), fmaxf(quad<2>(x), quad<3>(x))));
        float cm = e * inv_pos(rowsum(e)) + eps;
#pragma unroll 1
        for (int it = 0; it < a.sinkhorn_iters; ++it) {
            if (it > 0) cm = cm * inv_pos(rowsum(cm) + eps);
            cm = cm * inv_pos(colsum(cm) + eps);
        }
        out[8 + j] = cm;
    }
}
