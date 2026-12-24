// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// DSv4.1 MoE BF16 router kernel (dsv41_router_fast): 16x16 per-WG 8-wave in-WG split-K WMMA
// (zero cross-WG K-split, zero GEMM barriers, branchless pipelined b128 loads),
// parallel per-16-row-tile wave-collective top-K (6 parallel tiles at M=96,
// single-pass U=2), and 16-lane coalesced task emitter (zero scalar padding
// loops). Preserves exact 96-byte Dsv41RouterArgs and 208-byte Dsv41RouterTask
// ABI on a 1D launch grid and matches dsv41_router.cpp bit-for-bit.
//
// Builds:
//   -DRT_MAX_M=16 : M <= 16  (MT=16, NT=16, SK=1, 256 thr; 24 WGs E=384, 8 WGs E=128)
//   -DRT_MAX_M=96 : M <= 96  (MT=16, NT=16, SK=1, 256 thr; 144 WGs M=96 E=384, 40 WGs M=80 E=128)
//   -DRT_CPU      : CPU workgroup simulator with permuted WG scheduling
//
// Counter layout inside a.counter (fits within [128, 512) = 96 u32s in B_COUNTERS):
//   M <= 16 : counter[0] = E/16 E-tiles -> 1 u32 (4 B)
//   M <= 96 : counter[0] = nt <= 6 M-tiles, counter[1 + tile] = E/16 E-tiles -> 7 u32s (28 B)
#include "dsv41_router.h"

#ifdef __clang__
#pragma clang fp contract(off)
#endif

#ifndef RTSK_THREADS
#define RTSK_THREADS 256
#endif
#define RT_WAVES (RTSK_THREADS / 32)
#define RT_MT 16
#define RT_NT 16
#define RT_SK 1
#define RT_KW (RT_DIM / 8)        // 640 columns per wave
#define RT_KSTEPS (RT_KW / 32)    // 20 sequential WMMA k-steps per wave

#if RT_MAX_M == 16
#ifndef RT_CHOOSE_U
#define RT_CHOOSE_U 1
#endif
#else
#ifndef RT_CHOOSE_U
#define RT_CHOOSE_U 2
#endif
#endif

// The optional M96 image uses a private TDM ring and one extra overlay barrier.
#ifndef RT_PRIVATE_TDM
#define RT_PRIVATE_TDM 0
#endif
static_assert(!RT_PRIVATE_TDM || RT_MAX_M == 96, "private TDM uses the 96-row build");
#ifndef RT_LOAD_BATCH
#define RT_LOAD_BATCH 10
#endif

static_assert(RTSK_THREADS == 256, "dsv41_router_fast uses 256 threads (8 waves)");
static_assert(RT_KSTEPS % RT_LOAD_BATCH == 0, "20 k-steps must divide by RT_LOAD_BATCH");

#define RT_MASKW ((RT_MAX_PICKS + 31) / 32)
#define RT_GATHER ((RT_MAX_PICKS + RTSK_THREADS - 1) / RTSK_THREADS)
#define RT_MAX_TASKS_U (RT_MAX_E < RT_MAX_PICKS ? RT_MAX_E : RT_MAX_PICKS)
#define RT_MAX_TASKS_CAP (RT_MAX_TASKS_U + (RT_MAX_PICKS - RT_MAX_TASKS_U) / 16)

#ifdef RT_CPU
#include <math.h>
#include <string.h>
#define DEV static inline
static inline uint32_t popc(uint32_t x) { return (uint32_t)__builtin_popcount(x); }
static inline void lds_or(uint32_t* p, uint32_t v) { *p |= v; }
#else
#include <hip/hip_runtime.h>
#define DEV static __device__ inline __attribute__((always_inline))
static __device__ inline uint32_t popc(uint32_t x) { return (uint32_t)__builtin_popcount(x); }
static __device__ inline void lds_or(uint32_t* p, uint32_t v) {
    __hip_atomic_fetch_or(p, v, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_WORKGROUP);
}
#endif

DEV float bf2f(uint16_t h) {
    uint32_t u = (uint32_t)h << 16;
    float f;
    __builtin_memcpy(&f, &u, 4);
    return f;
}

struct RtRows { int m0, n; };

struct RtSplitShared {
    union {
#if RT_PRIVATE_TDM
        alignas(16) uint16_t inputs[8][2][32][72];
#endif
        float red[8][256]; // 8,192 B: bank-conflict-free XOR-swizzled [wave][idx]
        struct {
            union {
                uint32_t mask[RT_MAX_E][RT_MASKW];
                uint32_t row_bits[RT_MAX_E];
            };
            int32_t  ids[RT_MAX_PICKS];
            float    wt[RT_MAX_PICKS];
            uint32_t ntask[RT_MAX_E];
            uint32_t toff[RT_MAX_E];
            uint16_t stage_pick[RT_MAX_TASKS_CAP][16];
            uint32_t stage_meta[RT_MAX_TASKS_CAP];
            uint32_t total_tasks;
        } epi;
    } u;
    uint32_t last;
};

// softplus with threshold 20, matching dsv41_router.cpp bit-for-bit
DEV float sqrt_softplus(float x) {
    if (x > 20.f) return sqrtf(x);
    const float y = expf(-fabsf(x));
    const float l = y < 1e-2f ? y * (1.f - y * (0.5f - y * (1.f / 3.f))) : logf(1.f + y);
    return sqrtf(fmaxf(x, 0.f) + l);
}

DEV bool rt_bad_shape(const Dsv41RouterArgs& a) {
    return a.M < 1 || a.M > RT_MAX_M || a.E < RT_EPW || a.E > RT_MAX_E || (a.E % RT_EPW) ||
           a.top_k < 1 || a.top_k > RT_MAX_TOPK || a.top_k > a.E || a.max_tasks < 1;
}

DEV bool rt_fast_pair(const Dsv41RouterArgs& a) {
    return (a.E == 384 && a.top_k == 6) || (a.E == 128 && a.top_k == 3);
}

DEV int rt_tiles(const Dsv41RouterArgs& a) {
    return (a.M + RT_MT - 1) / RT_MT;
}

// =========================================================================
// Phase A: 16x16 8-Wave In-WG Split-K BF16 WMMA + LDS Reduce + sqrt_softplus
// Zero cross-WG K-split, zero GEMM barriers, 100% PR #121 bit-identical!
// =========================================================================
#ifndef RT_CPU

typedef __bf16 rt_bf16x16 __attribute__((ext_vector_type(16)));
typedef unsigned short rt_u16x16 __attribute__((ext_vector_type(16)));
typedef float rt_f32x8 __attribute__((ext_vector_type(8)));
typedef float rt_f32x4 __attribute__((ext_vector_type(4)));
typedef uint32_t rt_u32x4 __attribute__((ext_vector_type(4)));

#define WG_SYNC() do { \
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup"); \
    __builtin_amdgcn_s_barrier(); \
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup"); \
} while (0)

#define LDS_BAR() do { \
    asm volatile("s_wait_dscnt 0x0\n\ts_barrier_signal -1\n\ts_barrier_wait -1" ::: "memory"); \
} while (0)

DEV uint32_t rt_u32_uniform(uint32_t v) { return __builtin_amdgcn_readfirstlane(v); }

DEV void rt_store_dev_f32(float* p, float v) {
    asm volatile("global_store_b32 %0, %1, off scope:SCOPE_DEV" :: "v"(p), "v"(v) : "memory");
}
DEV void rt_store_dev_u32(uint32_t* p, uint32_t v) {
    asm volatile("global_store_b32 %0, %1, off scope:SCOPE_DEV" :: "v"(p), "v"(v) : "memory");
}
DEV void rt_store_dev_i32(int32_t* p, int32_t v) {
    asm volatile("global_store_b32 %0, %1, off scope:SCOPE_DEV" :: "v"(p), "v"(v) : "memory");
}
DEV void rt_wait_dev_stores() {
    asm volatile("s_wait_storecnt 0x0\n\ts_wait_xcnt 0x0" ::: "memory");
}

#if RT_PRIVATE_TDM
// Wave-private unicast TDM. Two 16-row copies per step, 128 bytes per row.
// LDS has a 16-byte gap after each row. A tail X tile clips only its rows.
using v4i = int __attribute__((ext_vector_type(4)));
using v8i = int __attribute__((ext_vector_type(8)));
__device__ void rt_wait_tensor(short) __asm("llvm.amdgcn.s.wait.tensorcnt");

DEV void copy16(uint16_t* dst, const uint16_t* src, unsigned valid) {
    const uint64_t address = (uintptr_t)src;
    constexpr int ctrl = (1 << 20) | (4 << 22) | (3 << 25);
    const v4i base = {1, (int)rt_u32_uniform((uintptr_t)dst), (int)rt_u32_uniform(address),
                      (int)(0x80000000u | (rt_u32_uniform(address >> 32) & 0x01ffffffu))};
    const v8i layout = {ctrl, 128 << 16, int(rt_u32_uniform(valid) << 16), 128 << 16,
                        16, 2 * RT_DIM, 1 << 16, 0};
    __builtin_amdgcn_tensor_load_to_lds(base, layout, v4i{}, v4i{}, v8i{}, 0);
}

DEV rt_bf16x16 from_tile(const uint16_t* p) {
    rt_bf16x16 x;
    __builtin_memcpy(&x, __builtin_assume_aligned(p, 16), sizeof x);
    return x;
}

DEV void rt_gemm_tile_gpu(const Dsv41RouterArgs& a, int tile, int et, int tid, RtSplitShared& sh) {
    static_assert(RT_KW == 640 && RT_MT == 16 && RT_NT == 16);
    const int wave = rt_u32_uniform(tid >> 5), l = tid & 31;
    const int m0 = tile * RT_MT, e0 = et * RT_NT;
    const int valid = a.M - m0 < 16 ? a.M - m0 : 16;
    const uint16_t *xp = a.xn + m0 * RT_DIM + wave * RT_KW;
    const uint16_t *wp = a.w + e0 * RT_DIM + wave * RT_KW;
    auto& ring = sh.u.inputs[wave];
    auto issue = [&](int block) {
        copy16(&ring[block % 2][0][0], xp + block * 64, valid);
        copy16(&ring[block % 2][16][0], wp + block * 64, 16);
    };
    issue(0);
    issue(1);
    rt_f32x8 c = {};
#pragma unroll
    for (int i = 0; i < 10; ++i) {
        rt_wait_tensor(i == 9 ? 0 : 2);
        __asm__ volatile("" ::: "memory");
#pragma unroll
        for (int t = 0; t < 64; t += 32) {
            const int col = t + (l >> 4) * 16, r = l & 15;
            const auto x = from_tile(&ring[i % 2][r][col]);
            const auto w = from_tile(&ring[i % 2][r+16][col]);
            c = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, x, false, w, (short)0, c, false, false);
        }
        __builtin_amdgcn_sched_barrier(0);
        if (i < 8) {
            __asm__ volatile("s_wait_dscnt 0" ::: "memory");
            issue(i + 2);
        }
    }
    // All eight waves must finish reading the ring before reduction overlays it.
    WG_SYNC();

#else
DEV rt_bf16x16 rt_frag(const uint16_t* p) {
    const rt_u16x16 v = *reinterpret_cast<const rt_u16x16*>(p);
    return __builtin_bit_cast(rt_bf16x16, v);
}

// A = X (tokens), B = W (experts) -> D[i][j] = X[i] . W[j].
// Wave w owns contiguous 640-column slice [w*640 .. w*640+639] (20 seq WMMAs).
// Unused rows >= M clamp to row 0 (always valid since M >= 1) and are never stored.
DEV void rt_gemm_tile_gpu(const Dsv41RouterArgs& a, int tile, int et, int tid, RtSplitShared& sh) {
    const int wave = tid >> 5;
    const int l = tid & 31;
    const int m0 = tile * RT_MT;
    const int e0 = et * RT_NT;
    const int rx = m0 + (l & 15);
    const int rx_safe = (rx < a.M) ? rx : 0;
    const long long col0 = (long long)wave * RT_KW + (l >> 4) * 16;

    const uint16_t* xp = a.xn + (long long)rx_safe * RT_DIM + col0;
    const uint16_t* wp = a.w + (long long)(e0 + (l & 15)) * RT_DIM + col0;

    rt_f32x8 c = {};
#if RT_LOAD_BATCH == 10
    // Double-buffered 5+5 pipeline: 10 load pairs in flight immediately, then
    // batches 2 & 3 overlap behind WMMA batches 0 & 1 (0 spills, <=192 VGPRs).
    rt_bf16x16 xf0[5], wf0[5], xf1[5], wf1[5];
    #pragma unroll
    for (int j = 0; j < 5; ++j) { wf0[j] = rt_frag(wp + 32 * j); xf0[j] = rt_frag(xp + 32 * j); }
    #pragma unroll
    for (int j = 0; j < 5; ++j) { wf1[j] = rt_frag(wp + 32 * (5 + j)); xf1[j] = rt_frag(xp + 32 * (5 + j)); }
    __builtin_amdgcn_sched_barrier(0);
    #pragma unroll
    for (int j = 0; j < 5; ++j)
        c = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, xf0[j], false, wf0[j], (short)0, c, false, false);
    #pragma unroll
    for (int j = 0; j < 5; ++j) { wf0[j] = rt_frag(wp + 32 * (10 + j)); xf0[j] = rt_frag(xp + 32 * (10 + j)); }
    __builtin_amdgcn_sched_barrier(0);
    #pragma unroll
    for (int j = 0; j < 5; ++j)
        c = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, xf1[j], false, wf1[j], (short)0, c, false, false);
    #pragma unroll
    for (int j = 0; j < 5; ++j) { wf1[j] = rt_frag(wp + 32 * (15 + j)); xf1[j] = rt_frag(xp + 32 * (15 + j)); }
    __builtin_amdgcn_sched_barrier(0);
    #pragma unroll
    for (int j = 0; j < 5; ++j)
        c = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, xf0[j], false, wf0[j], (short)0, c, false, false);
    __builtin_amdgcn_sched_barrier(0);
    #pragma unroll
    for (int j = 0; j < 5; ++j)
        c = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, xf1[j], false, wf1[j], (short)0, c, false, false);
#else
    #pragma clang loop unroll(disable)
    for (int k = 0; k < RT_KSTEPS; k += RT_LOAD_BATCH) {
        rt_bf16x16 xf[RT_LOAD_BATCH], wf[RT_LOAD_BATCH];
        #pragma unroll
        for (int j = 0; j < RT_LOAD_BATCH; ++j) {
            wf[j] = rt_frag(wp + 32 * (k + j));
            xf[j] = rt_frag(xp + 32 * (k + j));
        }
        __builtin_amdgcn_sched_barrier(0);
        #pragma unroll
        for (int j = 0; j < RT_LOAD_BATCH; ++j) {
            c = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, xf[j], false, wf[j], (short)0, c, false, false);
        }
    }
#endif

#endif
    // Bank-conflict-free XOR-swizzled LDS write: all 32 lanes hit 32 distinct banks.
    const int lhi = l >> 4;
    const int llo = l & 15;
    #pragma unroll
    for (int v = 0; v < 8; ++v) {
        const int idx = 64 * (v >> 1) + 32 * lhi + 16 * (lhi ^ (v & 1)) + llo;
        sh.u.red[wave][idx] = c[v];
    }
    LDS_BAR();

    // 256 threads reduce 256 elements (16x16) = 1 element/thread, conflict-free reads!
    const int dm = tid >> 4;
    const int de = tid & 15;
    const int row = m0 + dm;
    if (row < a.M) {
        const int rhi = dm >> 3;
        const int rv = dm & 7;
        const int idx = 64 * (rv >> 1) + 32 * rhi + 16 * (rhi ^ (rv & 1)) + de;
        float s = 0.f;
        #pragma unroll
        for (int w = 0; w < 8; ++w) s += sh.u.red[w][idx];
        const float scaled = (a.gate_temp == 1.0f) ? s : (s / a.gate_temp);
        rt_store_dev_f32(a.part + (long long)row * a.E + e0 + de, sqrt_softplus(scaled));
    }
    rt_wait_dev_stores();
}

#else // RT_CPU exact functional model

DEV void rt_store_dev_f32(float* p, float v) { *p = v; }
DEV void rt_store_dev_u32(uint32_t* p, uint32_t v) { *p = v; }
DEV void rt_store_dev_i32(int32_t* p, int32_t v) { *p = v; }
DEV void rt_wait_dev_stores() {}

static void rt_gemm_tile_cpu(const Dsv41RouterArgs& a, int tile, int et, RtSplitShared& sh) {
    (void)sh;
    const int m0 = tile * RT_MT;
    const int e0 = et * RT_NT;
    for (int dm = 0; dm < RT_MT; ++dm) {
        const int row = m0 + dm;
        if (row >= a.M) continue;
        for (int de = 0; de < RT_NT; ++de) {
            const int col = e0 + de;
            if (col >= a.E) continue;
            float ws[8];
            for (int w = 0; w < 8; ++w) {
                const int k_base = w * RT_KW;
                float acc = 0.f;
                for (int step = 0; step < RT_KSTEPS; ++step) {
                    const int k0 = k_base + step * 32;
                    float d = 0.f;
                    for (int k = 0; k < 32; ++k) {
                        d += bf2f(a.xn[(long long)row * RT_DIM + k0 + k]) *
                             bf2f(a.w[(long long)col * RT_DIM + k0 + k]);
                    }
                    acc += d;
                }
                ws[w] = acc;
            }
            float s = 0.f;
            for (int w = 0; w < 8; ++w) s += ws[w];
            const float scaled = (a.gate_temp == 1.0f) ? s : (s / a.gate_temp);
            a.part[(long long)row * a.E + col] = sqrt_softplus(scaled);
        }
    }
}

#endif // RT_CPU

// =========================================================================
// Phase B: 8-Wave Collective Top-K (1-slice part[0]) + 16-Lane Coalesced Emit
// =========================================================================
#ifdef RT_CPU
#include "dsv41_router_wave_cpu.h"
DEV uint32_t gather32(uint32_t v, uint32_t lane) { return wave::exchange(1, v, lane); }
DEV uint32_t ballot32(bool b) { return wave::exchange(2, b); }
#else
DEV uint32_t gather32(uint32_t v, uint32_t lane) { return __builtin_amdgcn_ds_bpermute(lane * 4, v); }
DEV uint32_t ballot32(bool b) { return __builtin_amdgcn_ballot_w32(b); }
#endif

DEV uint32_t read_winner(uint32_t v, uint32_t src) {
#if defined(RT_CPU) || RT_MAX_M != 16
    return gather32(v, src);
#else
    return __builtin_amdgcn_readlane(v, src);
#endif
}

template<int Mask>
DEV float across(float v, int lane) {
    uint32_t u = __builtin_bit_cast(uint32_t, v);
#ifndef RT_CPU
    if constexpr (Mask < 16) u = __builtin_amdgcn_mov_dpp(u, 0x160 + Mask, 15, 15, false);
    else if constexpr (Mask == 16) u = __builtin_amdgcn_permlane_xor(u, 16, 32);
    else u = gather32(u, lane ^ Mask);
#else
    u = gather32(u, lane ^ Mask);
#endif
    return __builtin_bit_cast(float, u);
}

DEV void rt_ld4(const float* p, float* o) {
#ifdef RT_CPU
    __builtin_memcpy(o, p, 16);
#else
    const rt_f32x4 v = *reinterpret_cast<const rt_f32x4*>(p);
    o[0] = v.x; o[1] = v.y; o[2] = v.z; o[3] = v.w;
#endif
}

DEV void rt_clear_masks(int tid, RtSplitShared& sh) {
    constexpr int total_u32 = RT_MAX_E * RT_MASKW;
    static_assert(total_u32 % 4 == 0, "mask size must be 16-byte aligned");
    uint32_t* base = &sh.u.epi.mask[0][0];
#ifndef RT_CPU
    rt_u32x4* base4 = reinterpret_cast<rt_u32x4*>(base);
    const rt_u32x4 z = {0, 0, 0, 0};
    for (int i = tid; i < total_u32 / 4; i += RTSK_THREADS) base4[i] = z;
#else
    for (int i = tid; i < total_u32; i += RTSK_THREADS) base[i] = 0;
#endif
}

DEV void rt_clear_m16_live_flags(int tid, RtSplitShared& sh) {
    // Contiguous 384-u32 row bitmap (1536 B = 96 u32x4 -> 1 store/thr!)
    // plus ntask[0..11] (12 u32s) and toff[12] (duplicate flag).
    static_assert(RT_MAX_E % 4 == 0 && RT_MAX_E <= RT_MAX_E * RT_MASKW, "row bitmap fits in mask");
#ifndef RT_CPU
    if (tid < RT_MAX_E / 4) {
        reinterpret_cast<rt_u32x4*>(sh.u.epi.row_bits)[tid] = rt_u32x4{0u, 0u, 0u, 0u};
    }
#else
    for (int e = tid; e < RT_MAX_E; e += RTSK_THREADS) sh.u.epi.row_bits[e] = 0u;
#endif
    if (tid < 12) sh.u.epi.ntask[tid] = 0u;
    if (tid == 0) sh.u.epi.toff[12] = 0u;
}

// 1-slice wave top-K reading final scores directly from part[0]:
// - M<=16: 8 waves x U=1 (M<=8 in 1 pass, M<=16 in 2 passes).
// - M<=96: 6 parallel 16-row tiles, each 8 waves x U=2 = ALL 16 rows in 1 SINGLE PASS!
template<int N, int K>
DEV void choose_final(const Dsv41RouterArgs& a, RtRows R, int tid, RtSplitShared& sh, bool write_lds) {
    static_assert(N % 4 == 0, "16-byte score loads");
    const int lane = tid & 31;
    const int first = lane * N;

    auto run_pass = [&](int t0) {
        float raw[RT_CHOOSE_U][N], scores[RT_CHOOSE_U][N];
#if RT_MAX_M == 16
        bool duplicate = false;
#endif
        int own_id[RT_CHOOSE_U];
        float own_weight[RT_CHOOSE_U], sum[RT_CHOOSE_U];

        #pragma unroll
        for (int u = 0; u < RT_CHOOSE_U; ++u) {
            const int t = t0 + RT_WAVES * u;
            const int tc = t < R.n ? t : t0;
            const float* row = a.part + (long long)(R.m0 + tc) * a.E + first;
            #pragma unroll
            for (int i = 0; i < N; i += 4) rt_ld4(row + i, &raw[u][i]);
        }

        #pragma unroll
        for (int i = 0; i < N; i += 4) {
            float b4[4];
            rt_ld4(a.bias + first + i, b4);
            #pragma unroll
            for (int u = 0; u < RT_CHOOSE_U; ++u) {
                #pragma unroll
                for (int c = 0; c < 4; ++c) scores[u][i + c] = raw[u][i + c] + b4[c];
            }
        }
        #pragma unroll
        for (int u = 0; u < RT_CHOOSE_U; ++u) {
            own_id[u] = 0; own_weight[u] = 0.f; sum[u] = 0.f;
        }

        #pragma clang loop unroll(disable)
        for (int k = 0; k < K; ++k) {
#if RT_MAX_M == 16
            float v[RT_CHOOSE_U], best[RT_CHOOSE_U], rsel[RT_CHOOSE_U];
            uint32_t loc_pack = 0u;
            #pragma unroll
            for (int u = 0; u < RT_CHOOSE_U; ++u) {
                uint32_t loc = 0u;
                if constexpr (N == 12) {
                    // Two ordered 6-way local scans seeded at score 0 (cuts dep chain 11->7, exact NaN/tie).
                    float mx0 = scores[u][0], raw0 = raw[u][0]; uint32_t at0 = 0u;
                    float mx1 = scores[u][0], raw1 = raw[u][0]; uint32_t at1 = 0u;
                    #pragma unroll
                    for (int j = 1; j < 6; ++j) {
                        if (scores[u][j] > mx0) { at0 = (uint32_t)j; raw0 = raw[u][j]; }
                        mx0 = fmaxf(mx0, scores[u][j]);
                    }
                    #pragma unroll
                    for (int j = 6; j < 12; ++j) {
                        if (scores[u][j] > mx1) { at1 = (uint32_t)j; raw1 = raw[u][j]; }
                        mx1 = fmaxf(mx1, scores[u][j]);
                    }
                    loc = at0; v[u] = mx0; rsel[u] = raw0;
                    if (mx1 > v[u]) { loc = at1; rsel[u] = raw1; }
                    v[u] = fmaxf(v[u], mx1);
                    if (scores[u][0] != scores[u][0]) { loc = 0u; v[u] = scores[u][0]; rsel[u] = raw[u][0]; }
                } else {
                    v[u] = scores[u][0]; rsel[u] = raw[u][0];
                    #pragma unroll
                    for (int i = 1; i < N; ++i) {
                        if (scores[u][i] > v[u]) { loc = (uint32_t)i; v[u] = scores[u][i]; rsel[u] = raw[u][i]; }
                    }
                }
                loc_pack |= (loc << (u * 8));
                best[u] = fmaxf(v[u], across<1>(v[u], lane));
            }
            #pragma unroll
            for (int u = 0; u < RT_CHOOSE_U; ++u) best[u] = fmaxf(best[u], across<2>(best[u], lane));
            #pragma unroll
            for (int u = 0; u < RT_CHOOSE_U; ++u) best[u] = fmaxf(best[u], across<4>(best[u], lane));
            #pragma unroll
            for (int u = 0; u < RT_CHOOSE_U; ++u) best[u] = fmaxf(best[u], across<8>(best[u], lane));
            #pragma unroll
            for (int u = 0; u < RT_CHOOSE_U; ++u) best[u] = fmaxf(best[u], across<16>(best[u], lane));
            #pragma unroll
            for (int u = 0; u < RT_CHOOSE_U; ++u) {
                const uint32_t mask = ballot32(v[u] == best[u]);
                const uint32_t src = mask ? (uint32_t)__builtin_ctz(mask) : 0u;
                const uint32_t loc = (loc_pack >> (u * 8)) & 0xFFu;
                const int e = (int)read_winner((uint32_t)first + loc, src);
                const float w = __builtin_bit_cast(float, read_winner(__builtin_bit_cast(uint32_t, rsel[u]), src));
                const int rel_e = e - first;
                #pragma unroll
                for (int i = 0; i < N; ++i) if (rel_e == i) scores[u][i] = -__builtin_inff();
                sum[u] += w;
                duplicate |= (k > lane) && (own_id[u] == e);
                if (k == lane) { own_id[u] = e; own_weight[u] = w; }
            }
#else
            float v[RT_CHOOSE_U], best[RT_CHOOSE_U];
            #pragma unroll
            for (int u = 0; u < RT_CHOOSE_U; ++u) {
                float mv = scores[u][0];
                #pragma unroll
                for (int i = 1; i < N; ++i) {
                    if (scores[u][i] > mv) mv = scores[u][i];
                }
                v[u] = mv;
                best[u] = fmaxf(v[u], across<1>(v[u], lane));
            }
            #pragma unroll
            for (int u = 0; u < RT_CHOOSE_U; ++u) best[u] = fmaxf(best[u], across<2>(best[u], lane));
            #pragma unroll
            for (int u = 0; u < RT_CHOOSE_U; ++u) best[u] = fmaxf(best[u], across<4>(best[u], lane));
            #pragma unroll
            for (int u = 0; u < RT_CHOOSE_U; ++u) best[u] = fmaxf(best[u], across<8>(best[u], lane));
            #pragma unroll
            for (int u = 0; u < RT_CHOOSE_U; ++u) best[u] = fmaxf(best[u], across<16>(best[u], lane));
            #pragma unroll
            for (int u = 0; u < RT_CHOOSE_U; ++u) {
                const uint32_t mask = ballot32(v[u] == best[u]);
                const uint32_t src = mask ? (uint32_t)__builtin_ctz(mask) : 0u;
                uint32_t loc = 0u;
                float rsel = raw[u][0];
                #pragma unroll
                for (int i = N - 1; i >= 1; --i) {
                    if (scores[u][i] == best[u]) { loc = (uint32_t)i; rsel = raw[u][i]; }
                }
                if (scores[u][0] == best[u]) { loc = 0u; rsel = raw[u][0]; }
                const int e = (int)gather32((uint32_t)first + loc, src);
                const float w = __builtin_bit_cast(float, gather32(__builtin_bit_cast(uint32_t, rsel), src));
                if (lane == (int)src) {
                    #pragma unroll
                    for (int i = 0; i < N; ++i) if (loc == (uint32_t)i) scores[u][i] = -__builtin_inff();
                }
                sum[u] += w;
                if (k == lane) { own_id[u] = e; own_weight[u] = w; }
            }
#endif
        }

        #pragma unroll
        for (int u = 0; u < RT_CHOOSE_U; ++u) {
            const int t = t0 + RT_WAVES * u;
            if (t < R.n && lane < K) {
                const int p = t * K + lane;
                const float w = (own_weight[u] / (sum[u] + 1.e-20f)) * a.route_scale;
#if RT_MAX_M == 16
                // Single winner WG: no other WG reads topk_ids/topk_w within this kernel.
                a.topk_ids[R.m0 * K + p] = own_id[u];
                a.topk_w[R.m0 * K + p] = w;
                if (write_lds) {
                    sh.u.epi.ids[p] = own_id[u];
                    sh.u.epi.wt[p] = w;
                    // Compact 1-u32-per-expert row bitmap (1u << t) at base of mask[]!
                    lds_or(&sh.u.epi.row_bits[own_id[u]], 1u << t);
                    lds_or(&sh.u.epi.ntask[own_id[u] >> 5], 1u << (own_id[u] & 31));
                    if (duplicate) lds_or(&sh.u.epi.toff[12], 1u);
                }
#else
                rt_store_dev_i32(a.topk_ids + R.m0 * K + p, own_id[u]);
                rt_store_dev_f32(a.topk_w + R.m0 * K + p, w);
                if (write_lds) {
                    sh.u.epi.ids[p] = own_id[u];
                    sh.u.epi.wt[p] = w;
                    lds_or(&sh.u.epi.mask[own_id[u]][p >> 5], 1u << (p & 31));
                }
#endif
            }
        }
    };

#if RT_WAVES * RT_CHOOSE_U >= RT_MT
#ifndef RT_CPU
    const int t0 = (int)rt_u32_uniform((uint32_t)(tid >> 5));
#else
    const int t0 = (tid >> 5);
#endif
    if (t0 < R.n) run_pass(t0);
#else
    for (int t0 = (tid >> 5); t0 < R.n; t0 += RT_WAVES * RT_CHOOSE_U) run_pass(t0);
#endif
}

DEV void rt_phase5_fast(const Dsv41RouterArgs& a, RtRows R, int tid, RtSplitShared& sh, bool write_lds) {
    if (a.E == 384) choose_final<12, 6>(a, R, tid, sh, write_lds);
    else choose_final<4, 3>(a, R, tid, sh, write_lds);
}

DEV void rt_phase5_generic(const Dsv41RouterArgs& a, RtRows R, int tid, RtSplitShared& sh, bool write_lds) {
    for (int t = tid; t < R.n; t += RTSK_THREADS) {
        float bv[RT_MAX_TOPK], bs[RT_MAX_TOPK];
        int bi[RT_MAX_TOPK];
        int n = 0;
        const float* row = a.part + (long long)(R.m0 + t) * a.E;
        for (int e = 0; e < a.E; ++e) {
            const float sc = row[e];
            const float v = sc + a.bias[e];
            if (n == a.top_k && !(v > bv[n - 1])) continue;
            int j = n < a.top_k ? n++ : n - 1;
            while (j > 0 && v > bv[j - 1]) { bv[j] = bv[j - 1]; bs[j] = bs[j - 1]; bi[j] = bi[j - 1]; --j; }
            bv[j] = v; bs[j] = sc; bi[j] = e;
        }
        float sum = 0.f;
        for (int k = 0; k < a.top_k; ++k) sum += bs[k];
        for (int k = 0; k < a.top_k; ++k) {
            const int p = t * a.top_k + k;
            float w = bs[k];
            if (a.top_k > 1) w = w / (sum + 1e-20f);
            w = w * a.route_scale;
            rt_store_dev_i32(a.topk_ids + R.m0 * a.top_k + p, bi[k]);
            rt_store_dev_f32(a.topk_w + R.m0 * a.top_k + p, w);
            if (write_lds) {
                sh.u.epi.ids[p] = bi[k];
                sh.u.epi.wt[p] = w;
                lds_or(&sh.u.epi.mask[bi[k]][p >> 5], 1u << (p & 31));
            }
        }
    }
}

DEV void rt_gather_picks_load(const Dsv41RouterArgs& a, int tid, int* id, float* w) {
    const int n = a.M * a.top_k;
    #pragma unroll
    for (int j = 0; j < RT_GATHER; ++j) {
        const int p = tid + j * RTSK_THREADS;
        id[j] = p < n ? a.topk_ids[p] : 0;
        w[j] = p < n ? a.topk_w[p] : 0.f;
    }
}

DEV void rt_gather_picks_store(const Dsv41RouterArgs& a, int tid, const int* id, const float* w, RtSplitShared& sh) {
    const int n = a.M * a.top_k;
    #pragma unroll
    for (int j = 0; j < RT_GATHER; ++j) {
        const int p = tid + j * RTSK_THREADS;
        if (p >= n) continue;
        sh.u.epi.ids[p] = id[j];
        sh.u.epi.wt[p] = w[j];
        lds_or(&sh.u.epi.mask[id[j]][p >> 5], 1u << (p & 31));
    }
}

DEV void rt_phase6(const Dsv41RouterArgs& a, int tid, RtSplitShared& sh) {
    for (int e = tid; e < a.E; e += RTSK_THREADS) {
        uint32_t c = 0;
        #pragma unroll
        for (int w = 0; w < RT_MASKW; ++w) c += popc(sh.u.epi.mask[e][w]);
        sh.u.epi.ntask[e] = (c + 15) / 16;
    }
}

template<int N>
DEV void offsets(const Dsv41RouterArgs& a, int tid, RtSplitShared& sh) {
    if (tid >= 32) return;
    uint32_t total = 0, base[N];
    #pragma unroll
    for (int i = 0; i < N; ++i) {
        base[i] = total;
        total += sh.u.epi.ntask[tid * N + i];
    }
    uint32_t sum = total;
    #pragma unroll
    for (int d = 1; d <= 16; d *= 2) {
        uint32_t prev = gather32(sum, (uint32_t)((tid - d) & 31));
        if (tid >= d) sum += prev;
    }
    #pragma unroll
    for (int i = 0; i < N; ++i) sh.u.epi.toff[tid * N + i] = base[i] + (sum - total);
    if (tid == 31) {
        sh.u.epi.total_tasks = sum;
        *a.n_tasks = sum <= (uint32_t)a.max_tasks ? sum : 0xFFFFFFFFu;
    }
}

DEV void rt_phase6b_fast(const Dsv41RouterArgs& a, int tid, RtSplitShared& sh) {
    if (a.E == 384) offsets<12>(a, tid, sh);
    else offsets<4>(a, tid, sh);
}

DEV void rt_phase6b_generic(const Dsv41RouterArgs& a, int tid, RtSplitShared& sh) {
    if (tid != 0) return;
    uint32_t run = 0;
    for (int e = 0; e < a.E; ++e) { sh.u.epi.toff[e] = run; run += sh.u.epi.ntask[e]; }
    sh.u.epi.total_tasks = run;
    *a.n_tasks = run <= (uint32_t)a.max_tasks ? run : 0xFFFFFFFFu;
}

DEV void rt_phase7_stage(const Dsv41RouterArgs& a, int tid, RtSplitShared& sh) {
    const uint32_t total = sh.u.epi.total_tasks;
    if (total > (uint32_t)a.max_tasks) return;
    const int n_picks = a.M * a.top_k;
    for (int p = tid; p < n_picks; p += RTSK_THREADS) {
        const int e = sh.u.epi.ids[p];
        uint32_t rank = 0, c = 0;
        #pragma unroll
        for (int w = 0; w < RT_MASKW; ++w) {
            const uint32_t mask = sh.u.epi.mask[e][w];
            const uint32_t count = popc(mask);
            c += count;
            if (w < (p >> 5)) rank += count;
        }
        rank += popc(sh.u.epi.mask[e][p >> 5] & ((1u << (p & 31)) - 1u));
        const uint32_t at = sh.u.epi.toff[e] + (rank >> 4);
        const uint32_t slot = rank & 15u;
        sh.u.epi.stage_pick[at][slot] = (uint16_t)p;
        if (slot == 0) {
            const uint32_t live = (c - rank < 16u) ? (c - rank) : 16u;
            sh.u.epi.stage_meta[at] = ((uint32_t)e << 16) | live;
        }
    }
}

#if RT_MAX_M == 16
DEV void rt_populate_masks_from_ids(const Dsv41RouterArgs& a, int tid, RtSplitShared& sh) {
    const int n_picks = a.M * a.top_k;
    for (int p = tid; p < n_picks; p += RTSK_THREADS) {
        const int e = sh.u.epi.ids[p];
        lds_or(&sh.u.epi.mask[e][p >> 5], 1u << (p & 31));
    }
}

template<int Words, int K>
DEV void rt_live_stage_impl(const Dsv41RouterArgs& a, int tid, RtSplitShared& sh) {
    const int n_picks = a.M * K;
    if (tid >= n_picks) return;
    const int expert = sh.u.epi.ids[tid];
    uint32_t total = 0, offset = 0;
    #pragma unroll
    for (int w = 0; w < Words; ++w) {
        const uint32_t live = sh.u.epi.ntask[w];
        const uint32_t before = w < (expert >> 5) ? ~0u : (w == (expert >> 5) ? (1u << (expert & 31)) - 1u : 0u);
        total += popc(live);
        offset += popc(live & before);
    }
    if (!tid) {
        sh.u.epi.total_tasks = total;
        *a.n_tasks = total <= (uint32_t)a.max_tasks ? total : 0xFFFFFFFFu;
    }
    if (total > (uint32_t)a.max_tasks) return;
    // O(1) row-bitmap rank & count (1 ds_load_b32 + 2 popc, exact ascending row == pick order when !duplicate).
    const uint32_t row = (uint32_t)tid / (uint32_t)K;
    const uint32_t row_bits = sh.u.epi.row_bits[expert];
    const uint32_t c = popc(row_bits);
    const uint32_t rank = popc(row_bits & ((1u << row) - 1u));
    sh.u.epi.stage_pick[offset][rank] = (uint16_t)tid;
    if (rank == 0) {
        const uint32_t live = (c < 16u) ? c : 16u;
        sh.u.epi.stage_meta[offset] = ((uint32_t)expert << 16) | live;
    }
}

DEV void rt_live_stage(const Dsv41RouterArgs& a, int tid, RtSplitShared& sh) {
    if (a.E == 384) rt_live_stage_impl<12, 6>(a, tid, sh);
    else rt_live_stage_impl<4, 3>(a, tid, sh);
}
#endif

template<int FixedTopK>
DEV void rt_emit_tasks_coalesced_impl(const Dsv41RouterArgs& a, int tid, const RtSplitShared& sh) {
    const uint32_t total = sh.u.epi.total_tasks;
    if (total > (uint32_t)a.max_tasks) return;
    const uint32_t hw = (uint32_t)(tid >> 4);
    const uint32_t lane16 = (uint32_t)(tid & 15);
    const uint32_t top_k = FixedTopK ? (uint32_t)FixedTopK : (uint32_t)a.top_k;
    Dsv41RouterTask* __restrict__ tasks = a.tasks;

    for (uint32_t at = hw; at < total; at += (RTSK_THREADS / 16)) {
        const uint32_t meta = sh.u.epi.stage_meta[at];
        const uint32_t e = meta >> 16;
        const uint32_t live = meta & 31u;
        const bool active = (lane16 < live);
        const uint32_t p = (uint32_t)sh.u.epi.stage_pick[at][active ? lane16 : 0u];
        const uint32_t tok = FixedTopK ? (p / (uint32_t)FixedTopK) : (p / top_k);
        const float wt = active ? sh.u.epi.wt[p] : 0.f;
        const uint32_t pk = active ? p : 0u;
        Dsv41RouterTask* __restrict__ tk = tasks + at;

        if (lane16 == 0u) {
#ifdef RT_CPU
            tk->expert_id = e;
            tk->n_toks = live;
            tk->slot_id = at;
            tk->flags = 0u;
#else
            const rt_u32x4 hdr4 = {e, live, at, 0u};
            *reinterpret_cast<rt_u32x4*>(tk) = hdr4;
#endif
        }
        tk->tok_indices[lane16] = tok;
        tk->tok_weights[lane16] = wt;
        tk->pick_indices[lane16] = pk;
    }
}

DEV void rt_emit_tasks_coalesced(const Dsv41RouterArgs& a, int tid, const RtSplitShared& sh) {
    if (a.top_k == 6) rt_emit_tasks_coalesced_impl<6>(a, tid, sh);
    else if (a.top_k == 3) rt_emit_tasks_coalesced_impl<3>(a, tid, sh);
    else rt_emit_tasks_coalesced_impl<0>(a, tid, sh);
}

// =========================================================================
// Entry Points: CPU Simulator (RT_CPU) and GPU Kernel (1D grid)
// =========================================================================
#ifdef RT_CPU

static RtSplitShared g_rsh;
extern "C" int dsv41_router_cpu_reductions;
int dsv41_router_cpu_reductions;

#define RT_RUN(stmt) for (int tid = 0; tid < RTSK_THREADS; ++tid) { stmt; }

static const Dsv41RouterArgs* wave_args;
static RtRows wave_rows;
static int wave_base;
static bool wave_write_lds;
static void run_choose(int i) { rt_phase5_fast(*wave_args, wave_rows, wave_base + i, g_rsh, wave_write_lds); }
static void run_offsets(int i) { rt_phase6b_fast(*wave_args, i, g_rsh); }

extern "C" int dsv41_router_splitk_grid(int M, int E) {
    return ((M + RT_MT - 1) / RT_MT) * (E / RT_NT);
}

extern "C" void dsv41_router_cpu(const Dsv41RouterArgs* ap, int seed) {
    const Dsv41RouterArgs& a = *ap;
    dsv41_router_cpu_reductions = 0;
    if (rt_bad_shape(a)) { *a.n_tasks = 0xFFFFFFFFu; return; }
    const int nt = rt_tiles(a);
    const int n_et = a.E / RT_NT;
    const int nwg = nt * n_et;

    int step = 1;
    for (int cand = (nwg > 2 ? nwg - 1 : 1); cand >= 1; --cand) {
        int x = cand, y = nwg;
        while (y) { int t = x % y; x = y; y = t; }
        if (x == 1) { step = cand; break; }
    }
    for (int i = 0; i < nwg; ++i) {
        const int u = (int)(((long long)i * step + seed) % nwg);
#if RT_MAX_M == 16
        const int et = u;
        rt_gemm_tile_cpu(a, 0, et, g_rsh);
        if (a.counter[0]++ != (uint32_t)n_et - 1u) continue;
        ++dsv41_router_cpu_reductions;
        const RtRows R = {0, a.M};
        RT_RUN(rt_clear_m16_live_flags(tid, g_rsh));
        wave_args = &a; wave_rows = R; wave_write_lds = true;
        if (rt_fast_pair(a)) {
            for (wave_base = 0; wave_base < RTSK_THREADS; wave_base += 32) wave::execute(run_choose);
        } else {
            RT_RUN(rt_clear_masks(tid, g_rsh));
            RT_RUN(rt_phase5_generic(a, R, tid, g_rsh, true));
        }
        if (rt_fast_pair(a) && !g_rsh.u.epi.toff[12]) {
            RT_RUN(rt_live_stage(a, tid, g_rsh));
        } else {
            if (rt_fast_pair(a)) {
                RT_RUN(rt_clear_masks(tid, g_rsh));
                RT_RUN(rt_populate_masks_from_ids(a, tid, g_rsh));
            }
            RT_RUN(rt_phase6(a, tid, g_rsh));
            if (rt_fast_pair(a)) wave::execute(run_offsets);
            else RT_RUN(rt_phase6b_generic(a, tid, g_rsh));
            RT_RUN(rt_phase7_stage(a, tid, g_rsh));
        }
        RT_RUN(rt_emit_tasks_coalesced(a, tid, g_rsh));
        a.counter[0] = 0;
#else
        const int tile = u / n_et;
        const int et = u % n_et;
        rt_gemm_tile_cpu(a, tile, et, g_rsh);
        if (a.counter[1 + tile]++ != (uint32_t)n_et - 1u) continue;
        a.counter[1 + tile] = 0;
        const RtRows R = {tile * RT_MT, a.M - tile * RT_MT < RT_MT ? a.M - tile * RT_MT : RT_MT};
        const bool one_tile = (nt == 1);
        if (one_tile) RT_RUN(rt_clear_masks(tid, g_rsh));
        wave_args = &a; wave_rows = R; wave_write_lds = one_tile;
        if (rt_fast_pair(a)) {
            for (wave_base = 0; wave_base < RTSK_THREADS; wave_base += 32) wave::execute(run_choose);
        } else {
            RT_RUN(rt_phase5_generic(a, R, tid, g_rsh, one_tile));
        }
        if (!one_tile) {
            if (a.counter[0]++ != (uint32_t)nt - 1u) continue;
            int id[RTSK_THREADS][RT_GATHER];
            float w[RTSK_THREADS][RT_GATHER];
            RT_RUN(rt_gather_picks_load(a, tid, id[tid], w[tid]));
            RT_RUN(rt_clear_masks(tid, g_rsh));
            RT_RUN(rt_gather_picks_store(a, tid, id[tid], w[tid], g_rsh));
            a.counter[0] = 0;
        }
        ++dsv41_router_cpu_reductions;
        RT_RUN(rt_phase6(a, tid, g_rsh));
        if (rt_fast_pair(a)) wave::execute(run_offsets);
        else RT_RUN(rt_phase6b_generic(a, tid, g_rsh));
        RT_RUN(rt_phase7_stage(a, tid, g_rsh));
        RT_RUN(rt_emit_tasks_coalesced(a, tid, g_rsh));
#endif
    }
}

#else // GPU Kernel

extern "C" __global__ __launch_bounds__(RTSK_THREADS, 2) void dsv41_router_fast(Dsv41RouterArgs a) {
    __shared__ RtSplitShared sh;
    const int tid = threadIdx.x;
    const int u = blockIdx.x;
    if (rt_bad_shape(a)) {
        if (u == 0 && tid == 0) *a.n_tasks = 0xFFFFFFFFu;
        return;
    }

    const int n_et = a.E / RT_NT;

#if RT_MAX_M == 16
    if ((uint32_t)u >= (uint32_t)n_et) return;
    const int et = u;

    // Phase A: all 8 waves run 20 seq WMMAs, LDS reduce + sqrt_softplus -> part[0].
    rt_gemm_tile_gpu(a, 0, et, tid, sh);
    WG_SYNC();

    // Single election across E/16 = 24 (or 8) WGs!
    if (tid == 0) {
        sh.last = __hip_atomic_fetch_add(a.counter, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT) ==
                  (uint32_t)n_et - 1u;
    }
    WG_SYNC();
    if (!sh.last) return;

    // Phase B: 8-wave 1-slice top-K + zero-mask live_stage + 16-lane coalesced emitter.
    // All inter-phase tail data stays in LDS -> LDS_BAR() (no s_wait_storecnt stalls!).
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "agent");
    rt_clear_m16_live_flags(tid, sh);
    if (!rt_fast_pair(a)) rt_clear_masks(tid, sh);
    LDS_BAR();

    const RtRows R = {0, a.M};
    if (rt_fast_pair(a)) rt_phase5_fast(a, R, tid, sh, true);
    else rt_phase5_generic(a, R, tid, sh, true);
    LDS_BAR();

    if (rt_fast_pair(a) && !sh.u.epi.toff[12]) {
        rt_live_stage(a, tid, sh);
    } else {
        if (rt_fast_pair(a)) {
            rt_clear_masks(tid, sh);
            LDS_BAR();
            rt_populate_masks_from_ids(a, tid, sh);
            LDS_BAR();
        }
        rt_phase6(a, tid, sh);
        LDS_BAR();
        if (rt_fast_pair(a)) rt_phase6b_fast(a, tid, sh);
        else rt_phase6b_generic(a, tid, sh);
        LDS_BAR();
        rt_phase7_stage(a, tid, sh);
    }
    LDS_BAR();
    rt_emit_tasks_coalesced(a, tid, sh);
    if (tid == 0) rt_store_dev_u32(a.counter, 0u);
#else
    const int nt = rt_tiles(a);
    const int nwg = nt * n_et;
    if ((uint32_t)u >= (uint32_t)nwg) return;

    const int tile = u / n_et;
    const int et = u % n_et;

    // Phase A: 144 WGs (M=96, E=384) all 8 waves run 20 seq WMMAs + LDS reduce -> part[0].
    rt_gemm_tile_gpu(a, tile, et, tid, sh);
    WG_SYNC();

    // Level-1 election per 16-row tile across E/16 = 24 WGs -> up to 6 parallel choosers!
    if (tid == 0) {
        sh.last = __hip_atomic_fetch_add(a.counter + 1 + tile, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT) ==
                  (uint32_t)n_et - 1u;
    }
    WG_SYNC();
    if (!sh.last) return;

    // Phase B1: 6 parallel CUs, each 8 waves x U=2 = ALL 16 rows in 1 SINGLE PASS!
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "agent");
    const RtRows R = {tile * RT_MT, a.M - tile * RT_MT < RT_MT ? a.M - tile * RT_MT : RT_MT};
    const bool one_tile = (nt == 1);
    if (one_tile) {
        rt_clear_masks(tid, sh);
        LDS_BAR();
    }

    if (rt_fast_pair(a)) rt_phase5_fast(a, R, tid, sh, one_tile);
    else rt_phase5_generic(a, R, tid, sh, one_tile);
    if (tid == 0) rt_store_dev_u32(a.counter + 1 + tile, 0u);

    // Level-2 election across nt <= 6 M-tiles!
    if (!one_tile) {
        rt_wait_dev_stores();
        WG_SYNC();
        if (tid == 0) {
            sh.last = __hip_atomic_fetch_add(a.counter, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT) ==
                      (uint32_t)nt - 1u;
        }
        WG_SYNC();
        if (!sh.last) return;
        __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "agent");
        int id[RT_GATHER];
        float w[RT_GATHER];
        rt_gather_picks_load(a, tid, id, w);
        rt_clear_masks(tid, sh);
        LDS_BAR();
        rt_gather_picks_store(a, tid, id, w, sh);
        if (tid == 0) rt_store_dev_u32(a.counter, 0u);
    }
    LDS_BAR();

    rt_phase6(a, tid, sh);
    LDS_BAR();
    if (rt_fast_pair(a)) rt_phase6b_fast(a, tid, sh);
    else rt_phase6b_generic(a, tid, sh);
    LDS_BAR();
    rt_phase7_stage(a, tid, sh);
    LDS_BAR();
    rt_emit_tasks_coalesced(a, tid, sh);
#endif
}

#endif // RT_CPU
