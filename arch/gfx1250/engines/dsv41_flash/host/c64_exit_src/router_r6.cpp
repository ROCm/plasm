// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// DSv4.1 MoE BF16 router, router_1224: c47 (router_v5_c47_16x48_nt) with fewer waits. Start: router_m384_w9/src.
// Preserves exact 96-byte Dsv41RouterArgs and 208-byte Dsv41RouterTask ABI, bit-exact with router_v3.
//
// Configurations:
//   c7_16x16_tdm128_lockfree : MT=16, ET=16, SK=1, COOP=0 (100% lock-free single-WG coalesced Phase 7)
//   c8_16x32_tdm128          : MT=16, ET=32, SK=1, COOP=1 (120/144 WGs <= 256 CUs = 1 WG/CU, 12 finishers)
//   c9_splitk2_32x32_tdm128  : MT=32, ET=32, SK=2, COOP=1 (120/144 WGs <= 256 CUs = 1 WG/CU, 0-ULP fused SK=2)
//   c10_16x16_tdm128_opt     : MT=16, ET=16, SK=1, COOP=1 (overlapped clear/loads, 2x final_load, 1-row coop pre, s_sleep 0, unrolled K)
#ifndef RT_TILE_M
#define RT_TILE_M 16
#endif
#ifndef RT_TILE_E
#define RT_TILE_E 16
#endif
#ifndef RT_SK
#define RT_SK 1
#endif
#ifndef RT_COOP_P7
#define RT_COOP_P7 1
#endif
#ifndef RT_SLEEP_CYCLES
#define RT_SLEEP_CYCLES 0
#endif
#ifndef RT_UNROLL_K
#define RT_UNROLL_K 0
#endif
#ifndef RT_CHUNK_FLAGS
#define RT_CHUNK_FLAGS 0
#endif
#ifndef RT_CHUNK_SHIFT
#define RT_CHUNK_SHIFT 8
#endif
#ifndef RT_KT
#define RT_KT 128
#endif
#ifndef RT_DEPTH
#ifndef RT_DEPTH
#define RT_DEPTH 2
#endif
#endif
#ifndef RT_BARRIER
#define RT_BARRIER 1
#endif
#ifndef RT_CHOOSE_ROWS
#if RT_TILE_M == 8
#define RT_CHOOSE_ROWS 1
#elif RT_TILE_M == 16
#define RT_CHOOSE_ROWS 2
#else
#define RT_CHOOSE_ROWS 4
#endif
#endif
#ifndef RT_CHOOSE_U
#define RT_CHOOSE_U RT_CHOOSE_ROWS
#endif
#ifndef RT_XPAD
#define RT_XPAD 8
#endif
#ifndef RT_WPAD
#define RT_WPAD 8
#endif
#ifndef RT_MIN_WG
#define RT_MIN_WG 1
#endif
#ifndef RT_COOP_MAX_WGS
#define RT_COOP_MAX_WGS 256
#endif

// router_1224 knobs. All 0 = the exact c47 code (checked by build.sh).
//   RT_NOWAIT 1: workgroup barriers order LDS only (no wait for global stores / atomics in flight); the counters
//                wrap to 0 by themselves (atomic inc with a limit), so no reset store and no second counter read-back
//                on the critical path; cold paths last in the code.
//   RT_SEPLDS 1: reduction partials and pick masks get their own LDS, so the barrier before the partial stores and
//                the clear + barrier inside choose() go away.
//   RT_PROBE  1: wave 0 of every group writes REALTIME stamps to part + 4*M*E (diagnostic only, never ship).
#ifndef RT_NOWAIT
#define RT_NOWAIT 0
#endif
#ifndef RT_SEPLDS
#define RT_SEPLDS 0
#endif
#ifndef RT_LOCALK
#define RT_LOCALK 0
#endif
#ifndef RT_PROBE
#define RT_PROBE 0
#endif
#if RT_SEPLDS && !RT_NOWAIT
#error "RT_SEPLDS needs RT_NOWAIT"
#endif
#if RT_NOWAIT
#define RT_HOT(x)  __builtin_expect(!!(x), 1)
#define RT_COLD(x) __builtin_expect(!!(x), 0)
#else
#define RT_HOT(x)  (x)
#define RT_COLD(x) (x)
#endif

#include "dsv41_router.h"

#ifdef __clang__
#pragma clang fp contract(off)
#endif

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

#define RT_V3_TILE_M    RT_TILE_M
#define RT_V3_TILE_E    RT_TILE_E
#if RT_TILE_M == 8
#define RT_V3_MAX_M     512
#define RT_COOP_MAX_T   32
#elif RT_TILE_M == 16
#define RT_V3_MAX_M     1024
#define RT_COOP_MAX_T   32
#else
#define RT_V3_MAX_M     2048
#define RT_COOP_MAX_T   16
#endif
#define RT_V3_MAX_T     ((RT_V3_MAX_M + RT_V3_TILE_M - 1) / RT_V3_TILE_M)  // 64 row tiles
#define RT_V3_MAX_PICKS (RT_V3_TILE_M * RT_MAX_TOPK)                       // 192 / 96 / 48
#define RT_V3_MASKW     ((RT_V3_MAX_PICKS + 31) / 32)                      // 6 / 3 / 2
#define RT_COOP_CTR     65u

static_assert(RT_TILE_M == 8 || RT_TILE_M == 16 || RT_TILE_M == 32, "RT_TILE_M must be 8, 16, or 32");
static_assert(RT_TILE_E == 16 || RT_TILE_E == 24 || RT_TILE_E == 32 || RT_TILE_E == 48 || RT_TILE_E == 64, "RT_TILE_E must be 16/24/32/48/64");
static_assert(RT_SK == 1 || (RT_SK == 2 && RT_TILE_M == 32 && RT_TILE_E == 32), "SK=2 supported on 32x32");
static_assert(RT_V3_MAX_T == 64, "64 tiles max");
static_assert(RT_COOP_CTR < 96u && 1 + RT_V3_MAX_T <= RT_COOP_CTR, "counters fit in 96-u32 KC_ROUTER");
static_assert(RT_V3_MAX_PICKS <= RT_THREADS, "one pick per thread max");
static_assert((RT_MAX_E * RT_V3_MASKW) % 4 == 0, "16B aligned mask clear");
static_assert(8 * RT_CHOOSE_U >= RT_V3_TILE_M, "single-pass choose required for overlapped clear");

// Coalesced Phase 7 LDS-staged emitter bounds (fits inside pre[BASE..63][384])
#if RT_TILE_M == 8
#define RT_STAGE_BASE_ROW   32
#else
#define RT_STAGE_BASE_ROW   16
#endif
#define RT_STAGE_MAX_T      RT_STAGE_BASE_ROW
#define RT_STAGE_MAX_M      (RT_STAGE_MAX_T * RT_V3_TILE_M)
#define RT_STAGE_MAX_PICKS  (RT_STAGE_MAX_M * RT_MAX_TOPK)
#define RT_STAGE_MAX_TASKS  (RT_MAX_E + (RT_STAGE_MAX_PICKS - RT_MAX_E) / 16)
#define RT_COOP_BUF_ROW     56

struct RtTileBuf {
    int32_t  ids[RT_V3_MAX_PICKS];
    float    wt[RT_V3_MAX_PICKS];
    uint32_t rank[RT_V3_MAX_PICKS];
};

struct RtStageBuf {
    uint16_t pick[RT_STAGE_MAX_TASKS][16];
    uint32_t meta[RT_STAGE_MAX_TASKS];
    float    wt[RT_STAGE_MAX_PICKS];
};

static_assert(sizeof(RtTileBuf) <= (RT_V3_MAX_T - RT_COOP_BUF_ROW) * RT_MAX_E * sizeof(uint16_t));
static_assert(sizeof(RtStageBuf) <= (RT_V3_MAX_T - RT_STAGE_BASE_ROW) * RT_MAX_E * sizeof(uint16_t));
static_assert(((RT_COOP_MAX_T + 7) & ~7) <= RT_COOP_BUF_ROW);

// Rows per wave in TDM ring:
//   SK=1, 16x16: 16 X + 16 W = 32 rows -> 139,264 B (total 140,816 B, 2 WGs/CU)
//   SK=1, 16x32: 16 X + 32 W = 48 rows -> 208,896 B (total 210,448 B, 1 WG/CU)
//   SK=2, 32x32: 16 X + 32 W = 48 rows (8 waves = 2 M-tiles x 4 K-chunks) -> 208,896 B (total 210,448 B, 1 WG/CU)
#if RT_SK == 2
#define RT_TDM_X_ROWS 16
#define RT_TDM_W_ROWS 32
#else
#define RT_TDM_X_ROWS RT_TILE_M
#define RT_TDM_W_ROWS RT_TILE_E
#endif

#define RT_SEP_GEMM (RT_SEPLDS && RT_TILE_M == 16 && RT_TILE_E != 16 && RT_TILE_E != 32)
struct RtShared {
#if RT_SEP_GEMM
    alignas(16) float red16e[8][16][RT_TILE_E + 1];   // own LDS: written while other waves still read their rings
    alignas(16) uint32_t mask[RT_MAX_E][RT_V3_MASKW]; // own LDS: cleared before the first counter
#endif
    union {
#ifndef RT_CPU
        struct {
            alignas(16) uint16_t x[8][RT_DEPTH][RT_TDM_X_ROWS][RT_KT + RT_XPAD];
            alignas(16) uint16_t w[8][RT_DEPTH][RT_TDM_W_ROWS][RT_KT + RT_WPAD];
        } inputs_pr;
#endif
#if RT_SK == 2
        float red_sk2[4][2][16][33];                  // 16,896 B: [kw_loc][mt][j_row][col]
#elif RT_TILE_M == 8
        float red8[8][8][RT_TILE_E + 1];              // [kw][j_row][el]
#elif RT_TILE_M == 16 && RT_TILE_E == 16
        float red16[8][16][17];                       //  8,704 B: [kw][j_row][col]
#elif RT_TILE_M == 16 && RT_TILE_E == 32
        float red16x32[8][16][33];                    // 16,896 B: [kw][j_row][col]
#elif RT_TILE_M == 16 && (RT_TILE_E == 24 || RT_TILE_E == 48 || RT_TILE_E == 64)
#if !RT_SEP_GEMM
        float red16e[8][16][RT_TILE_E + 1];           // [kw][j_row][el]
#endif
#elif RT_TILE_M == 32 && RT_TILE_E == 16
        float red32x16[8][32][17];                    // 17,408 B: [kw][rl][col]
#else
        float red[8][2][16][33];                      // 33,792 B: [kw][mt][j_row][col]
#endif
        struct {
#if !RT_SEP_GEMM
            uint32_t mask[RT_MAX_E][RT_V3_MASKW];
#endif
            int32_t  ids[RT_V3_MAX_PICKS];
        } b;
        struct {
            uint16_t pre[RT_V3_MAX_T][RT_MAX_E];
            uint16_t tot[RT_MAX_E];
            uint16_t ntask[RT_MAX_E];
            uint16_t toff[RT_MAX_E];
        } f;
#if RT_LOCALK
        struct {                                      // router_fast6.inc
            alignas(16) float cand[96 + 768][4];      // [row * 6 + rank]: key, raw score, id
            alignas(16) float raw[16][8];
            alignas(16) uint32_t id[16][8];
            alignas(16) uint32_t ent[RT_MAX_E][2];    // [e % 12 * 32 + e / 12]: {picks in earlier tiles | all picks << 16, first task}
            uint32_t total;
        } k;
#endif
    } u;
    uint32_t last;
};

static_assert(sizeof(RtShared) <= 327680, "LDS must fit in 320 KiB");

DEV RtTileBuf* rt_tile_buf(RtShared& sh) {
    return reinterpret_cast<RtTileBuf*>(&sh.u.f.pre[RT_COOP_BUF_ROW][0]);
}
DEV RtStageBuf* rt_stage_buf(RtShared& sh) {
    return reinterpret_cast<RtStageBuf*>(&sh.u.f.pre[RT_STAGE_BASE_ROW][0]);
}

#if RT_SEP_GEMM
#define RT_RED16E sh.red16e
#define RT_MASK   sh.mask
#else
#define RT_RED16E sh.u.red16e
#define RT_MASK   sh.u.b.mask
#endif

struct RtRows { int m0, n; };

DEV float sqrt_softplus(float x) {
    if (x > 20.f) return sqrtf(x);
    const float y = expf(-fabsf(x));
    const float l = y < 1e-2f ? y * (1.f - y * (0.5f - y * (1.f / 3.f))) : logf(1.f + y);
    return sqrtf(fmaxf(x, 0.f) + l);
}

#define RT_KW_V3     (RT_DIM / 8)                     // 640 columns per K-chunk
#define RT_KSTEPS_V3 (RT_KW_V3 / 32)                  // 20 WMMA k-steps per K-chunk

#ifndef RT_CPU
typedef __bf16 rt_bf16x16 __attribute__((ext_vector_type(16)));
typedef float rt_f32x8 __attribute__((ext_vector_type(8)));
typedef uint32_t rt_u32x4 __attribute__((ext_vector_type(4)));
typedef uint32_t rt_u32x4_a16 __attribute__((ext_vector_type(4), aligned(16)));
using v4i = int __attribute__((ext_vector_type(4)));
using v8i = int __attribute__((ext_vector_type(8)));

#define WG_SYNC() do { \
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup"); \
    __builtin_amdgcn_s_barrier(); \
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup"); \
} while (0)

// LDS-only workgroup barrier: other waves may see this wave's LDS writes, nothing is promised for global memory.
#if RT_NOWAIT
#define WG_SYNC_LDS() do { \
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup", "local"); \
    __builtin_amdgcn_s_barrier(); \
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup", "local"); \
} while (0)
#else
#define WG_SYNC_LDS() WG_SYNC()
#endif

#if RT_PROBE
#define RT_STAMPS 16
#define P(i) do { if (rt_w0) { __asm__ volatile("" ::: "memory"); \
    rt_ts[i] = (uint32_t)__builtin_readsteadycounter(); __asm__ volatile("" ::: "memory"); } } while (0)
#define P_ARGS , uint32_t* rt_ts, bool rt_w0
#define P_PASS , rt_ts, rt_w0
#else
#define P(i) do { } while (0)
#define P_ARGS
#define P_PASS
#endif

// old = *p; *p = old >= limit ? 0 : old + 1
DEV uint32_t rt_inc_wrap(uint32_t* p, uint32_t limit) {
    return __builtin_amdgcn_atomic_inc32(p, limit, __ATOMIC_RELAXED, "agent");
}

DEV uint32_t uniform_u32(uint32_t x) { return __builtin_amdgcn_readfirstlane(x); }
__device__ void rt_wait_tensor(short) __asm("llvm.amdgcn.s.wait.tensorcnt");

#ifndef RT_W_TH
#define RT_W_TH 0
#endif
#ifndef RT_X_TH
#define RT_X_TH 0
#endif
template<int Rows, int KT, int Pad, int CachePol = 0>
DEV void copy_rows(uint16_t* dst, const uint16_t* src, unsigned valid) {
    static_assert(Pad == 0 || Pad == 8, "Pad must be 0 or 8 uint16_t");
    const uint64_t address = (uintptr_t)src;
    constexpr unsigned bytes = KT * 2;
    constexpr unsigned interval = KT == 128 ? 5 : 4;
    constexpr int ctrl = Pad ? ((1 << 20) | (interval << 22) | (3 << 25)) : 0;
    const v4i base = {1, (int)uniform_u32((uintptr_t)dst), (int)uniform_u32(address),
                      (int)(0x80000000u | (uniform_u32(address >> 32) & 0x01ffffffu))};
    const v8i layout = {ctrl, int(bytes << 16), int(uniform_u32(valid) << 16), int(bytes << 16),
                        Rows, 2 * RT_DIM, 1 << 16, 0};
    __builtin_amdgcn_tensor_load_to_lds(base, layout, v4i{}, v4i{}, v8i{}, CachePol);
}

DEV rt_bf16x16 from_tile(const uint16_t* p) {
    const rt_u32x4_a16* q = reinterpret_cast<const rt_u32x4_a16*>(__builtin_assume_aligned(p, 16));
    const rt_u32x4_a16 lo = q[0], hi = q[1];
    const uint32_t tmp[8] = {lo.x, lo.y, lo.z, lo.w, hi.x, hi.y, hi.z, hi.w};
    rt_bf16x16 x;
    __builtin_memcpy(&x, tmp, sizeof x);
    return x;
}

// =========================================================================
// GEMM Phase: 8-Wave Private-Ring BF16 TDM (KT=128, DEPTH=2)
// =========================================================================
DEV void rt_mma_unit(const Dsv41RouterArgs& a, int eb, int mb, int sk, int tid, RtShared& sh P_ARGS) {
    constexpr int count = RT_KW_V3 / RT_KT;
    static_assert((RT_KT == 64 || RT_KT == 128) && RT_DEPTH >= 2 && RT_DEPTH <= 4 && RT_KW_V3 % RT_KT == 0);
    const int wave = (int)uniform_u32((uint32_t)(tid >> 5)), l = tid & 31;
    auto& ring_x = sh.u.inputs_pr.x[wave];
    auto& ring_w = sh.u.inputs_pr.w[wave];

#if RT_SK == 2
    // 8 waves = 2 M-tiles (mt = wave >> 2) x 4 K-chunks (kw_loc = wave & 3)
    const int mt = wave >> 2;
    const int kw_loc = wave & 3;
    const int kw_abs = sk * 4 + kw_loc;
    const int rows_mt = a.M - (32 * mb + 16 * mt);
    rt_f32x8 acc0 = {}, acc1 = {};
    if (rows_mt > 0) {
        const unsigned valid = (unsigned)(rows_mt < 16 ? rows_mt : 16);
        const uint16_t* xp = a.xn + (long long)(32 * mb + 16 * mt) * RT_DIM + (long long)kw_abs * RT_KW_V3;
        const uint16_t* wp = a.w  + (long long)(32 * eb) * RT_DIM + (long long)kw_abs * RT_KW_V3;
        auto issue = [&](int pos, int block) {
            copy_rows<16, RT_KT, RT_XPAD, RT_X_TH>(&ring_x[pos][0][0], xp + block * RT_KT, valid);
            copy_rows<32, RT_KT, RT_WPAD, RT_W_TH>(&ring_w[pos][0][0], wp + block * RT_KT, 32u);
        };
#pragma unroll
        for (int i = 0; i < RT_DEPTH; ++i) issue(i, i);
#pragma unroll
        for (int i = 0; i < count; ++i) {
            const int pos = i % RT_DEPTH;
            const int remain = count - 1 - i;
            rt_wait_tensor(2 * (remain < RT_DEPTH ? remain : RT_DEPTH - 1));
            __asm__ volatile("" ::: "memory");
#pragma unroll
            for (int t = 0; t < RT_KT; t += 32) {
                const int col = t + (l >> 4) * 16;
                const int r = l & 15;
                const rt_bf16x16 x = from_tile(&ring_x[pos][r][col]);
                const rt_bf16x16 w0 = from_tile(&ring_w[pos][r][col]);
                const rt_bf16x16 w1 = from_tile(&ring_w[pos][r + 16][col]);
                acc0 = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, w0, false, x, (short)0, acc0, false, false);
                acc1 = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, w1, false, x, (short)0, acc1, false, false);
            }
#if RT_BARRIER == 1
            __builtin_amdgcn_sched_barrier(0);
#endif
            if (i + RT_DEPTH < count) {
                __asm__ volatile("s_wait_dscnt 0" ::: "memory");
                issue(pos, i + RT_DEPTH);
            }
        }
    }
    WG_SYNC();
    if (rows_mt > 0) {
        const int i_hi = l >> 4, j_row = l & 15;
        const int b0 = i_hi << 4;
        const int b1 = b0 | 8;
#pragma unroll
        for (int v = 0; v < 8; ++v) {
            sh.u.red_sk2[kw_loc][mt][j_row][b0 | v] = acc0[v];
            sh.u.red_sk2[kw_loc][mt][j_row][b1 | v] = acc1[v];
        }
    }

#elif RT_TILE_M == 8
    // 8 x RT_TILE_E (ET in {32, 48, 64}) SK=1: 1 row/wave in choose.
    (void)sk;
    constexpr int NE16 = RT_TILE_E / 16;
    const int rows = a.M - 8 * mb;
    const unsigned valid_x = (unsigned)(rows < 8 ? rows : 8);
    const int erem = a.E - RT_TILE_E * eb;
    const unsigned valid_e = (unsigned)(erem < RT_TILE_E ? erem : RT_TILE_E);
    const uint16_t* xp = a.xn + (long long)(8 * mb) * RT_DIM + (long long)wave * RT_KW_V3;
    const uint16_t* wp = a.w  + (long long)(RT_TILE_E * eb) * RT_DIM + (long long)wave * RT_KW_V3;
    auto issue = [&](int pos, int block) {
        copy_rows<8, RT_KT, RT_XPAD, RT_X_TH>(&ring_x[pos][0][0], xp + block * RT_KT, valid_x);
        copy_rows<RT_TILE_E, RT_KT, RT_WPAD, RT_W_TH>(&ring_w[pos][0][0], wp + block * RT_KT, valid_e);
    };
#pragma unroll
    for (int i = 0; i < RT_DEPTH; ++i) issue(i, i);
    rt_f32x8 acc[NE16] = {};
#pragma unroll
    for (int i = 0; i < count; ++i) {
        const int pos = i % RT_DEPTH;
        const int remain = count - 1 - i;
        rt_wait_tensor(2 * (remain < RT_DEPTH ? remain : RT_DEPTH - 1));
        __asm__ volatile("" ::: "memory");
#pragma unroll
        for (int t = 0; t < RT_KT; t += 32) {
            const int col = t + (l >> 4) * 16;
            const int r = l & 15;
            const rt_bf16x16 x = from_tile(&ring_x[pos][r & 7][col]);
#pragma unroll
            for (int e0 = 0; e0 < NE16; ++e0) {
                const rt_bf16x16 w = from_tile(&ring_w[pos][16 * e0 + r][col]);
                acc[e0] = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, w, false, x, (short)0, acc[e0], false, false);
            }
        }
#if RT_BARRIER == 1
        __builtin_amdgcn_sched_barrier(0);
#endif
        if (i + RT_DEPTH < count) {
            __asm__ volatile("s_wait_dscnt 0" ::: "memory");
            issue(pos, i + RT_DEPTH);
        }
    }
    WG_SYNC();
    const int i_hi = l >> 4, j_row = l & 15;
    if (j_row < 8) {
#pragma unroll
        for (int e0 = 0; e0 < NE16; ++e0) {
#pragma unroll
            for (int v = 0; v < 8; ++v)
                sh.u.red8[wave][j_row][16 * e0 + ((i_hi << 3) | v)] = acc[e0][v];
        }
    }

#elif RT_TILE_M == 16 && RT_TILE_E == 32
    (void)sk;
    const int rows = a.M - 16 * mb;
    const unsigned valid = (unsigned)(rows < 16 ? rows : 16);
    const uint16_t* xp = a.xn + (long long)(16 * mb) * RT_DIM + (long long)wave * RT_KW_V3;
    const uint16_t* wp = a.w  + (long long)(32 * eb) * RT_DIM + (long long)wave * RT_KW_V3;
    auto issue = [&](int pos, int block) {
        copy_rows<16, RT_KT, RT_XPAD, RT_X_TH>(&ring_x[pos][0][0], xp + block * RT_KT, valid);
        copy_rows<32, RT_KT, RT_WPAD, RT_W_TH>(&ring_w[pos][0][0], wp + block * RT_KT, 32u);
    };
#pragma unroll
    for (int i = 0; i < RT_DEPTH; ++i) issue(i, i);
    rt_f32x8 acc0 = {}, acc1 = {};
#pragma unroll
    for (int i = 0; i < count; ++i) {
        const int pos = i % RT_DEPTH;
        const int remain = count - 1 - i;
        rt_wait_tensor(2 * (remain < RT_DEPTH ? remain : RT_DEPTH - 1));
        __asm__ volatile("" ::: "memory");
#pragma unroll
        for (int t = 0; t < RT_KT; t += 32) {
            const int col = t + (l >> 4) * 16;
            const int r = l & 15;
            const rt_bf16x16 x = from_tile(&ring_x[pos][r][col]);
            const rt_bf16x16 w0 = from_tile(&ring_w[pos][r][col]);
            const rt_bf16x16 w1 = from_tile(&ring_w[pos][r + 16][col]);
            acc0 = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, w0, false, x, (short)0, acc0, false, false);
            acc1 = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, w1, false, x, (short)0, acc1, false, false);
        }
#if RT_BARRIER == 1
        __builtin_amdgcn_sched_barrier(0);
#endif
        if (i + RT_DEPTH < count) {
            __asm__ volatile("s_wait_dscnt 0" ::: "memory");
            issue(pos, i + RT_DEPTH);
        }
    }
    WG_SYNC();
    const int i_hi = l >> 4, j_row = l & 15;
    const int b0 = i_hi << 4;
    const int b1 = b0 | 8;
#pragma unroll
    for (int v = 0; v < 8; ++v) {
        sh.u.red16x32[wave][j_row][b0 | v] = acc0[v];
        sh.u.red16x32[wave][j_row][b1 | v] = acc1[v];
    }

#elif RT_TILE_M == 16 && (RT_TILE_E == 24 || RT_TILE_E == 48 || RT_TILE_E == 64)
    (void)sk;
    constexpr int NE16 = (RT_TILE_E + 15) / 16;   // 24: the second unit uses 8 of its 16 rows
    const int rows = a.M - 16 * mb;
    const unsigned valid_x = (unsigned)(rows < 16 ? rows : 16);
    const int erem = a.E - RT_TILE_E * eb;
    const unsigned valid_e = (unsigned)(erem < RT_TILE_E ? erem : RT_TILE_E);
    const uint16_t* xp = a.xn + (long long)(16 * mb) * RT_DIM + (long long)wave * RT_KW_V3;
    const uint16_t* wp = a.w  + (long long)(RT_TILE_E * eb) * RT_DIM + (long long)wave * RT_KW_V3;
    auto issue = [&](int pos, int block) {
        copy_rows<16, RT_KT, RT_XPAD, RT_X_TH>(&ring_x[pos][0][0], xp + block * RT_KT, valid_x);
        copy_rows<RT_TILE_E, RT_KT, RT_WPAD, RT_W_TH>(&ring_w[pos][0][0], wp + block * RT_KT, valid_e);
    };
#pragma unroll
    for (int i = 0; i < RT_DEPTH; ++i) issue(i, i);
    rt_f32x8 acc[NE16] = {};
#pragma unroll
    for (int i = 0; i < count; ++i) {
        const int pos = i % RT_DEPTH;
        const int remain = count - 1 - i;
        rt_wait_tensor(2 * (remain < RT_DEPTH ? remain : RT_DEPTH - 1));
        __asm__ volatile("" ::: "memory");
        if (i == 0) P(1);
        if (i == count - 1) P(2);
#pragma unroll
        for (int t = 0; t < RT_KT; t += 32) {
            const int col = t + (l >> 4) * 16;
            const int r = l & 15;
            const rt_bf16x16 x = from_tile(&ring_x[pos][r][col]);
#pragma unroll
            for (int e0 = 0; e0 < NE16; ++e0) {
                // rows past the tile repeat a loaded row; their results are dropped below
                const int wr = 16 * e0 + (16 * e0 + 16 <= RT_TILE_E ? r : (r & 7));
                const rt_bf16x16 w = from_tile(&ring_w[pos][wr][col]);
                acc[e0] = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, w, false, x, (short)0, acc[e0], false, false);
            }
        }
#if RT_BARRIER == 1
        __builtin_amdgcn_sched_barrier(0);
#endif
        if (i + RT_DEPTH < count) {
            __asm__ volatile("s_wait_dscnt 0" ::: "memory");
            issue(pos, i + RT_DEPTH);
        }
    }
#if !RT_SEP_GEMM
    WG_SYNC_LDS();   // the partials reuse the ring's LDS: every wave must have read its ring
#endif
    const int i_hi = l >> 4, j_row = l & 15;
#pragma unroll
    for (int e0 = 0; e0 < NE16; ++e0) {
#pragma unroll
        for (int v = 0; v < 8; ++v) {
            const int el = 16 * e0 + ((i_hi << 3) | v);
            if (16 * e0 + 16 <= RT_TILE_E || el < RT_TILE_E) RT_RED16E[wave][j_row][el] = acc[e0][v];
        }
    }

#elif RT_TILE_M == 32 && RT_TILE_E == 16
    (void)sk;
    const int rows = a.M - 32 * mb;
    const unsigned valid = (unsigned)(rows < 32 ? rows : 32);
    const uint16_t* xp = a.xn + (long long)(32 * mb) * RT_DIM + (long long)wave * RT_KW_V3;
    const uint16_t* wp = a.w  + (long long)(16 * eb) * RT_DIM + (long long)wave * RT_KW_V3;
    auto issue = [&](int pos, int block) {
        copy_rows<32, RT_KT, RT_XPAD, RT_X_TH>(&ring_x[pos][0][0], xp + block * RT_KT, valid);
        copy_rows<16, RT_KT, RT_WPAD, RT_W_TH>(&ring_w[pos][0][0], wp + block * RT_KT, 16u);
    };
#pragma unroll
    for (int i = 0; i < RT_DEPTH; ++i) issue(i, i);
    rt_f32x8 acc0 = {}, acc1 = {};
#pragma unroll
    for (int i = 0; i < count; ++i) {
        const int pos = i % RT_DEPTH;
        const int remain = count - 1 - i;
        rt_wait_tensor(2 * (remain < RT_DEPTH ? remain : RT_DEPTH - 1));
        __asm__ volatile("" ::: "memory");
#pragma unroll
        for (int t = 0; t < RT_KT; t += 32) {
            const int col = t + (l >> 4) * 16;
            const int r = l & 15;
            const rt_bf16x16 x0 = from_tile(&ring_x[pos][r][col]);
            const rt_bf16x16 x1 = from_tile(&ring_x[pos][r + 16][col]);
            const rt_bf16x16 w  = from_tile(&ring_w[pos][r][col]);
            acc0 = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, w, false, x0, (short)0, acc0, false, false);
            acc1 = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, w, false, x1, (short)0, acc1, false, false);
        }
#if RT_BARRIER == 1
        __builtin_amdgcn_sched_barrier(0);
#endif
        if (i + RT_DEPTH < count) {
            __asm__ volatile("s_wait_dscnt 0" ::: "memory");
            issue(pos, i + RT_DEPTH);
        }
    }
    WG_SYNC();
    const int i_hi = l >> 4, j_row = l & 15;
#pragma unroll
    for (int v = 0; v < 8; ++v) {
        sh.u.red32x16[wave][j_row][(i_hi << 3) | v]      = acc0[v];
        sh.u.red32x16[wave][j_row + 16][(i_hi << 3) | v] = acc1[v];
    }

#elif RT_TILE_M == 32 && RT_TILE_E == 32
    (void)sk;
    const int rows = a.M - 32 * mb;
    const unsigned valid = (unsigned)(rows < 32 ? rows : 32);
    const uint16_t* xp = a.xn + (long long)(32 * mb) * RT_DIM + (long long)wave * RT_KW_V3;
    const uint16_t* wp = a.w  + (long long)(32 * eb) * RT_DIM + (long long)wave * RT_KW_V3;
    auto issue = [&](int pos, int block) {
        copy_rows<32, RT_KT, RT_XPAD, RT_X_TH>(&ring_x[pos][0][0], xp + block * RT_KT, valid);
        copy_rows<32, RT_KT, RT_WPAD, RT_W_TH>(&ring_w[pos][0][0], wp + block * RT_KT, 32u);
    };
#pragma unroll
    for (int i = 0; i < RT_DEPTH; ++i) issue(i, i);
    rt_f32x8 acc00 = {}, acc01 = {}, acc10 = {}, acc11 = {};
#pragma unroll
    for (int i = 0; i < count; ++i) {
        const int pos = i % RT_DEPTH;
        const int remain = count - 1 - i;
        rt_wait_tensor(2 * (remain < RT_DEPTH ? remain : RT_DEPTH - 1));
        __asm__ volatile("" ::: "memory");
#pragma unroll
        for (int t = 0; t < RT_KT; t += 32) {
            const int col = t + (l >> 4) * 16;
            const int r = l & 15;
            const rt_bf16x16 x0 = from_tile(&ring_x[pos][r][col]);
            const rt_bf16x16 x1 = from_tile(&ring_x[pos][r + 16][col]);
            const rt_bf16x16 w0 = from_tile(&ring_w[pos][r][col]);
            const rt_bf16x16 w1 = from_tile(&ring_w[pos][r + 16][col]);
            acc00 = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, w0, false, x0, (short)0, acc00, false, false);
            acc01 = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, w1, false, x0, (short)0, acc01, false, false);
            acc10 = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, w0, false, x1, (short)0, acc10, false, false);
            acc11 = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, w1, false, x1, (short)0, acc11, false, false);
        }
#if RT_BARRIER == 1
        __builtin_amdgcn_sched_barrier(0);
#endif
        if (i + RT_DEPTH < count) {
            __asm__ volatile("s_wait_dscnt 0" ::: "memory");
            issue(pos, i + RT_DEPTH);
        }
    }
    WG_SYNC();
    const int i_hi = l >> 4, j_row = l & 15;
    const int b0 = i_hi << 4;
    const int b1 = b0 | 8;
#pragma unroll
    for (int v = 0; v < 8; ++v) {
        sh.u.red[wave][0][j_row][b0 | v] = acc00[v];
        sh.u.red[wave][0][j_row][b1 | v] = acc01[v];
        sh.u.red[wave][1][j_row][b0 | v] = acc10[v];
        sh.u.red[wave][1][j_row][b1 | v] = acc11[v];
    }

#else
    // 16x16 SK=1
    (void)sk;
    const int rows = a.M - 16 * mb;
    const unsigned valid = (unsigned)(rows < 16 ? rows : 16);
    const uint16_t* xp = a.xn + (long long)(16 * mb) * RT_DIM + (long long)wave * RT_KW_V3;
    const uint16_t* wp = a.w  + (long long)(16 * eb) * RT_DIM + (long long)wave * RT_KW_V3;
    auto issue = [&](int pos, int block) {
        copy_rows<16, RT_KT, RT_XPAD, RT_X_TH>(&ring_x[pos][0][0], xp + block * RT_KT, valid);
        copy_rows<16, RT_KT, RT_WPAD, RT_W_TH>(&ring_w[pos][0][0], wp + block * RT_KT, 16u);
    };
#pragma unroll
    for (int i = 0; i < RT_DEPTH; ++i) issue(i, i);
    rt_f32x8 acc = {};
#pragma unroll
    for (int i = 0; i < count; ++i) {
        const int pos = i % RT_DEPTH;
        const int remain = count - 1 - i;
        rt_wait_tensor(2 * (remain < RT_DEPTH ? remain : RT_DEPTH - 1));
        __asm__ volatile("" ::: "memory");
#pragma unroll
        for (int t = 0; t < RT_KT; t += 32) {
            const int col = t + (l >> 4) * 16;
            const int r = l & 15;
            const rt_bf16x16 x = from_tile(&ring_x[pos][r][col]);
            const rt_bf16x16 w = from_tile(&ring_w[pos][r][col]);
            acc = __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, w, false, x, (short)0, acc, false, false);
        }
#if RT_BARRIER == 1
        __builtin_amdgcn_sched_barrier(0);
#endif
        if (i + RT_DEPTH < count) {
            __asm__ volatile("s_wait_dscnt 0" ::: "memory");
            issue(pos, i + RT_DEPTH);
        }
    }
    WG_SYNC();
    const int i_hi = l >> 4, j_row = l & 15;
#pragma unroll
    for (int v = 0; v < 8; ++v)
        sh.u.red16[wave][j_row][(i_hi << 3) | v] = acc[v];
#endif
}

#else
// CPU reference model of exact WMMA layout
static void rt_mma_unit_cpu(const Dsv41RouterArgs& a, int eb, int mb, int sk, RtShared& sh) {
#if RT_SK == 2
    const bool two = mb * 32 + 16 < a.M;
    for (int kw_loc = 0; kw_loc < 4; ++kw_loc) {
        const int kw = sk * 4 + kw_loc;
        float c[2][2][32][8] = {};
        for (int s = 0; s < RT_KSTEPS_V3; ++s) {
            float A[2][16][32], B[2][16][32];
            for (int l = 0; l < 32; ++l) {
                const int r0 = mb * 32 + (l & 15), r1 = r0 + 16;
                const bool v0 = r0 < a.M, v1 = r1 < a.M;
                const long long col = (long long)kw * RT_KW_V3 + (l >> 4) * 16 + 32 * s;
                for (int k = 0; k < 16; ++k) {
                    const int kc = (l >> 4) * 16 + k;
                    A[0][l & 15][kc] = bf2f(a.w[(long long)(eb * 32 + (l & 15)) * RT_DIM + col + k]);
                    A[1][l & 15][kc] = bf2f(a.w[(long long)(eb * 32 + 16 + (l & 15)) * RT_DIM + col + k]);
                    B[0][l & 15][kc] = v0 ? bf2f(a.xn[(long long)r0 * RT_DIM + col + k]) : 0.f;
                    B[1][l & 15][kc] = v1 ? bf2f(a.xn[(long long)r1 * RT_DIM + col + k]) : 0.f;
                }
            }
            for (int mt = 0; mt < (two ? 2 : 1); ++mt)
                for (int et = 0; et < 2; ++et)
                    for (int i = 0; i < 16; ++i)
                        for (int j = 0; j < 16; ++j) {
                            float d = 0.f;
                            for (int k = 0; k < 32; ++k) d += A[et][i][k] * B[mt][j][k];
                            c[et][mt][(i / 8) * 16 + j][i & 7] += d;
                        }
        }
        for (int mt = 0; mt < (two ? 2 : 1); ++mt)
            for (int et = 0; et < 2; ++et)
                for (int l = 0; l < 32; ++l) {
                    const int i_hi = l >> 4, j_row = l & 15;
                    const int base = (i_hi << 4) | (et << 3);
                    for (int v = 0; v < 8; ++v) sh.u.red_sk2[kw_loc][mt][j_row][base | v] = c[et][mt][l][v];
                }
    }
#elif RT_TILE_M == 8
    (void)sk;
    constexpr int NE16 = RT_TILE_E / 16;
    for (int kw = 0; kw < 8; ++kw) {
        float c[NE16][32][8] = {};
        for (int s = 0; s < RT_KSTEPS_V3; ++s) {
            float A[NE16][16][32], B[16][32];
            for (int l = 0; l < 32; ++l) {
                const int r0 = mb * 8 + (l & 7);
                const bool v0 = (l & 15) < 8 && r0 < a.M;
                const long long col = (long long)kw * RT_KW_V3 + (l >> 4) * 16 + 32 * s;
                for (int k = 0; k < 16; ++k) {
                    const int kc = (l >> 4) * 16 + k;
                    for (int e0 = 0; e0 < NE16; ++e0) {
                        const int ee = eb * RT_TILE_E + 16 * e0 + (l & 15);
                        A[e0][l & 15][kc] = ee < a.E ? bf2f(a.w[(long long)ee * RT_DIM + col + k]) : 0.f;
                    }
                    B[l & 15][kc] = v0 ? bf2f(a.xn[(long long)r0 * RT_DIM + col + k]) : 0.f;
                }
            }
            for (int e0 = 0; e0 < NE16; ++e0)
                for (int i = 0; i < 16; ++i)
                    for (int j = 0; j < 8; ++j) {
                        float d = 0.f;
                        for (int k = 0; k < 32; ++k) d += A[e0][i][k] * B[j][k];
                        c[e0][(i / 8) * 16 + j][i & 7] += d;
                    }
        }
        for (int e0 = 0; e0 < NE16; ++e0)
            for (int l = 0; l < 32; ++l) {
                const int i_hi = l >> 4, j_row = l & 15;
                if (j_row < 8)
                    for (int v = 0; v < 8; ++v) sh.u.red8[kw][j_row][16 * e0 + ((i_hi << 3) | v)] = c[e0][l][v];
            }
    }
#elif RT_TILE_M == 16 && RT_TILE_E == 32
    (void)sk;
    for (int kw = 0; kw < 8; ++kw) {
        float c[2][32][8] = {};
        for (int s = 0; s < RT_KSTEPS_V3; ++s) {
            float A[2][16][32], B[16][32];
            for (int l = 0; l < 32; ++l) {
                const int r0 = mb * 16 + (l & 15);
                const bool v0 = r0 < a.M;
                const long long col = (long long)kw * RT_KW_V3 + (l >> 4) * 16 + 32 * s;
                for (int k = 0; k < 16; ++k) {
                    const int kc = (l >> 4) * 16 + k;
                    A[0][l & 15][kc] = bf2f(a.w[(long long)(eb * 32 + (l & 15)) * RT_DIM + col + k]);
                    A[1][l & 15][kc] = bf2f(a.w[(long long)(eb * 32 + 16 + (l & 15)) * RT_DIM + col + k]);
                    B[l & 15][kc] = v0 ? bf2f(a.xn[(long long)r0 * RT_DIM + col + k]) : 0.f;
                }
            }
            for (int et = 0; et < 2; ++et)
                for (int i = 0; i < 16; ++i)
                    for (int j = 0; j < 16; ++j) {
                        float d = 0.f;
                        for (int k = 0; k < 32; ++k) d += A[et][i][k] * B[j][k];
                        c[et][(i / 8) * 16 + j][i & 7] += d;
                    }
        }
        for (int et = 0; et < 2; ++et)
            for (int l = 0; l < 32; ++l) {
                const int i_hi = l >> 4, j_row = l & 15;
                const int base = (i_hi << 4) | (et << 3);
                for (int v = 0; v < 8; ++v) sh.u.red16x32[kw][j_row][base | v] = c[et][l][v];
            }
    }
#elif RT_TILE_M == 16 && (RT_TILE_E == 24 || RT_TILE_E == 48 || RT_TILE_E == 64)
    (void)sk;
    constexpr int NE16 = (RT_TILE_E + 15) / 16;
    for (int kw = 0; kw < 8; ++kw) {
        float c[NE16][32][8] = {};
        for (int s = 0; s < RT_KSTEPS_V3; ++s) {
            float A[NE16][16][32], B[16][32];
            for (int l = 0; l < 32; ++l) {
                const int r0 = mb * 16 + (l & 15);
                const bool v0 = r0 < a.M;
                const long long col = (long long)kw * RT_KW_V3 + (l >> 4) * 16 + 32 * s;
                for (int k = 0; k < 16; ++k) {
                    const int kc = (l >> 4) * 16 + k;
                    for (int e0 = 0; e0 < NE16; ++e0) {
                        const int ee = eb * RT_TILE_E + 16 * e0 + (l & 15);
                        A[e0][l & 15][kc] = ee < a.E ? bf2f(a.w[(long long)ee * RT_DIM + col + k]) : 0.f;
                    }
                    B[l & 15][kc] = v0 ? bf2f(a.xn[(long long)r0 * RT_DIM + col + k]) : 0.f;
                }
            }
            for (int e0 = 0; e0 < NE16; ++e0)
                for (int i = 0; i < 16; ++i)
                    for (int j = 0; j < 16; ++j) {
                        float d = 0.f;
                        for (int k = 0; k < 32; ++k) d += A[e0][i][k] * B[j][k];
                        c[e0][(i / 8) * 16 + j][i & 7] += d;
                    }
        }
        for (int e0 = 0; e0 < NE16; ++e0)
            for (int l = 0; l < 32; ++l) {
                const int i_hi = l >> 4, j_row = l & 15;
                for (int v = 0; v < 8; ++v)
                    if (16 * e0 + ((i_hi << 3) | v) < RT_TILE_E) RT_RED16E[kw][j_row][16 * e0 + ((i_hi << 3) | v)] = c[e0][l][v];
            }
    }
#elif RT_TILE_M == 32 && RT_TILE_E == 16
    (void)sk;
    for (int kw = 0; kw < 8; ++kw) {
        float c[2][32][8] = {};
        for (int s = 0; s < RT_KSTEPS_V3; ++s) {
            float A[16][32], B[2][16][32];
            for (int l = 0; l < 32; ++l) {
                const int r0 = mb * 32 + (l & 15), r1 = r0 + 16;
                const bool v0 = r0 < a.M, v1 = r1 < a.M;
                const long long col = (long long)kw * RT_KW_V3 + (l >> 4) * 16 + 32 * s;
                for (int k = 0; k < 16; ++k) {
                    const int kc = (l >> 4) * 16 + k;
                    A[l & 15][kc] = bf2f(a.w[(long long)(eb * 16 + (l & 15)) * RT_DIM + col + k]);
                    B[0][l & 15][kc] = v0 ? bf2f(a.xn[(long long)r0 * RT_DIM + col + k]) : 0.f;
                    B[1][l & 15][kc] = v1 ? bf2f(a.xn[(long long)r1 * RT_DIM + col + k]) : 0.f;
                }
            }
            for (int mt = 0; mt < 2; ++mt)
                for (int i = 0; i < 16; ++i)
                    for (int j = 0; j < 16; ++j) {
                        float d = 0.f;
                        for (int k = 0; k < 32; ++k) d += A[i][k] * B[mt][j][k];
                        c[mt][(i / 8) * 16 + j][i & 7] += d;
                    }
        }
        for (int mt = 0; mt < 2; ++mt)
            for (int l = 0; l < 32; ++l) {
                const int i_hi = l >> 4, j_row = l & 15;
                for (int v = 0; v < 8; ++v) sh.u.red32x16[kw][mt * 16 + j_row][(i_hi << 3) | v] = c[mt][l][v];
            }
    }
#elif RT_TILE_M == 32 && RT_TILE_E == 32
    (void)sk;
    for (int kw = 0; kw < 8; ++kw) {
        float c[2][2][32][8] = {};
        for (int s = 0; s < RT_KSTEPS_V3; ++s) {
            float A[2][16][32], B[2][16][32];
            for (int l = 0; l < 32; ++l) {
                const int r0 = mb * 32 + (l & 15), r1 = r0 + 16;
                const bool v0 = r0 < a.M, v1 = r1 < a.M;
                const long long col = (long long)kw * RT_KW_V3 + (l >> 4) * 16 + 32 * s;
                for (int k = 0; k < 16; ++k) {
                    const int kc = (l >> 4) * 16 + k;
                    A[0][l & 15][kc] = bf2f(a.w[(long long)(eb * 32 + (l & 15)) * RT_DIM + col + k]);
                    A[1][l & 15][kc] = bf2f(a.w[(long long)(eb * 32 + 16 + (l & 15)) * RT_DIM + col + k]);
                    B[0][l & 15][kc] = v0 ? bf2f(a.xn[(long long)r0 * RT_DIM + col + k]) : 0.f;
                    B[1][l & 15][kc] = v1 ? bf2f(a.xn[(long long)r1 * RT_DIM + col + k]) : 0.f;
                }
            }
            for (int mt = 0; mt < 2; ++mt)
                for (int et = 0; et < 2; ++et)
                    for (int i = 0; i < 16; ++i)
                        for (int j = 0; j < 16; ++j) {
                            float d = 0.f;
                            for (int k = 0; k < 32; ++k) d += A[et][i][k] * B[mt][j][k];
                            c[et][mt][(i / 8) * 16 + j][i & 7] += d;
                        }
        }
        for (int mt = 0; mt < 2; ++mt)
            for (int et = 0; et < 2; ++et)
                for (int l = 0; l < 32; ++l) {
                    const int i_hi = l >> 4, j_row = l & 15;
                    const int base = (i_hi << 4) | (et << 3);
                    for (int v = 0; v < 8; ++v) sh.u.red[kw][mt][j_row][base | v] = c[et][mt][l][v];
                }
    }
#else
    (void)sk;
    for (int kw = 0; kw < 8; ++kw) {
        float c[32][8] = {};
        for (int s = 0; s < RT_KSTEPS_V3; ++s) {
            float A[16][32], B[16][32];
            for (int l = 0; l < 32; ++l) {
                const int r0 = mb * 16 + (l & 15);
                const bool v0 = r0 < a.M;
                const long long col = (long long)kw * RT_KW_V3 + (l >> 4) * 16 + 32 * s;
                for (int k = 0; k < 16; ++k) {
                    const int kc = (l >> 4) * 16 + k;
                    A[l & 15][kc] = bf2f(a.w[(long long)(eb * 16 + (l & 15)) * RT_DIM + col + k]);
                    B[l & 15][kc] = v0 ? bf2f(a.xn[(long long)r0 * RT_DIM + col + k]) : 0.f;
                }
            }
            for (int i = 0; i < 16; ++i)
                for (int j = 0; j < 16; ++j) {
                    float d = 0.f;
                    for (int k = 0; k < 32; ++k) d += A[i][k] * B[j][k];
                    c[(i / 8) * 16 + j][i & 7] += d;
                }
        }
        for (int l = 0; l < 32; ++l) {
            const int i_hi = l >> 4, j_row = l & 15;
            for (int v = 0; v < 8; ++v) sh.u.red16[kw][j_row][(i_hi << 3) | v] = c[l][v];
        }
    }
#endif
}
#endif

#ifndef RT_CPU
#define RT_PUT(lv, v) __hip_atomic_store(&(lv), (v), __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT)
#else
#define RT_PUT(lv, v) (lv) = (v)
#endif

// LDS reduction + device-scope global stores
DEV void rt_mma_reduce(const Dsv41RouterArgs& a, int eb, int mb, int sk, int tid, RtShared& sh) {
#if RT_SK == 2
    // No sqrt_softplus in GEMM WGs; sk==0 writes prefix s0=(((r0+r1)+r2)+r3) at +1*M*E;
    // sk==1 writes r4..r7 at +(2..5)*M*E. Tile finisher fuses 5-way sum + sqrt_softplus + choose.
    const int wave = tid >> 5, lane = tid & 31;
    const int col = ((lane & 8) << 1) | ((lane & 16) >> 1) | (lane & 7);
    const int e = eb * 32 + lane;
    const long long me = (long long)a.M * a.E;
    if (sk == 0) {
#pragma unroll
        for (int j = 0; j < 4; ++j) {
            const int rl = wave + j * 8;
            const int row = mb * 32 + rl;
            if (row < a.M) {
                const int mt = rl >> 4, j_row = rl & 15;
                float s = sh.u.red_sk2[0][mt][j_row][col];
                s += sh.u.red_sk2[1][mt][j_row][col];
                s += sh.u.red_sk2[2][mt][j_row][col];
                s += sh.u.red_sk2[3][mt][j_row][col];
                RT_PUT(a.part[me + (long long)row * a.E + e], s);
            }
        }
    } else {
#pragma unroll
        for (int j = 0; j < 4; ++j) {
            const int rl = wave + j * 8;
            const int row = mb * 32 + rl;
            if (row < a.M) {
                const int mt = rl >> 4, j_row = rl & 15;
                const long long off = (long long)row * a.E + e;
#pragma unroll
                for (int k = 0; k < 4; ++k) {
                    RT_PUT(a.part[(2LL + k) * me + off], sh.u.red_sk2[k][mt][j_row][col]);
                }
            }
        }
    }
#elif RT_TILE_M == 8
    (void)sk;
    const bool unit_gt = (a.gate_temp == 1.0f);
    const int rl = tid >> 5, lane = tid & 31;
    const int row = mb * 8 + rl;
    if (row < a.M) {
#pragma unroll
        for (int el = lane; el < RT_TILE_E; el += 32) {
            const int e = eb * RT_TILE_E + el;
            if (e < a.E) {
                float s = 0.f;
#pragma unroll
                for (int kw = 0; kw < 8; ++kw) s += sh.u.red8[kw][rl][el];
                const float x = unit_gt ? s : (s / a.gate_temp);
                RT_PUT(a.part[(long long)row * a.E + e], sqrt_softplus(x));
            }
        }
    }
#elif RT_TILE_M == 16 && RT_TILE_E == 32
    (void)sk;
    const bool unit_gt = (a.gate_temp == 1.0f);
    const int wave = tid >> 5, lane = tid & 31;
    const int col = ((lane & 8) << 1) | ((lane & 16) >> 1) | (lane & 7);
    const int e = eb * 32 + lane;
#pragma unroll
    for (int j = 0; j < 2; ++j) {
        const int rl = wave + j * 8;
        const int row = mb * 16 + rl;
        if (row < a.M) {
            float s = 0.f;
#pragma unroll
            for (int kw = 0; kw < 8; ++kw) s += sh.u.red16x32[kw][rl][col];
            const float x = unit_gt ? s : (s / a.gate_temp);
            RT_PUT(a.part[(long long)row * a.E + e], sqrt_softplus(x));
        }
    }
#elif RT_TILE_M == 16 && (RT_TILE_E == 24 || RT_TILE_E == 48 || RT_TILE_E == 64)
    (void)sk;
    const bool unit_gt = (a.gate_temp == 1.0f);
    const int wave = tid >> 5, lane = tid & 31;
#pragma unroll
    for (int j = 0; j < 2; ++j) {
        const int rl = wave + j * 8;
        const int row = mb * 16 + rl;
        if (row < a.M) {
#pragma unroll
            for (int el = lane; el < RT_TILE_E; el += 32) {
                const int e = eb * RT_TILE_E + el;
                if (e < a.E) {
                    float s = 0.f;
#pragma unroll
                    for (int kw = 0; kw < 8; ++kw) s += RT_RED16E[kw][rl][el];
                    const float x = unit_gt ? s : (s / a.gate_temp);
                    RT_PUT(a.part[(long long)row * a.E + e], sqrt_softplus(x));
                }
            }
        }
    }
#elif RT_TILE_M == 32 && RT_TILE_E == 16
    (void)sk;
    const bool unit_gt = (a.gate_temp == 1.0f);
    const int rl0 = tid >> 4, el = tid & 15;
#pragma unroll
    for (int j = 0; j < 2; ++j) {
        const int rl = rl0 + j * 16;
        const int row = mb * 32 + rl;
        if (row < a.M) {
            float s = 0.f;
#pragma unroll
            for (int kw = 0; kw < 8; ++kw) s += sh.u.red32x16[kw][rl][el];
            const float x = unit_gt ? s : (s / a.gate_temp);
            RT_PUT(a.part[(long long)row * a.E + eb * 16 + el], sqrt_softplus(x));
        }
    }
#elif RT_TILE_M == 32 && RT_TILE_E == 32
    (void)sk;
    const bool unit_gt = (a.gate_temp == 1.0f);
    const int wave = tid >> 5, lane = tid & 31;
    const int col = ((lane & 8) << 1) | ((lane & 16) >> 1) | (lane & 7);
    const int e = eb * 32 + lane;
#pragma unroll
    for (int j = 0; j < 4; ++j) {
        const int rl = wave + j * 8;
        const int row = mb * 32 + rl;
        if (row < a.M) {
            const int mt = rl >> 4, j_row = rl & 15;
            float s = 0.f;
#pragma unroll
            for (int kw = 0; kw < 8; ++kw) s += sh.u.red[kw][mt][j_row][col];
            const float x = unit_gt ? s : (s / a.gate_temp);
            RT_PUT(a.part[(long long)row * a.E + e], sqrt_softplus(x));
        }
    }
#else
    (void)sk;
    const bool unit_gt = (a.gate_temp == 1.0f);
    const int rl = tid >> 4, el = tid & 15;
    const int row = mb * 16 + rl;
    if (row < a.M) {
        float s = 0.f;
#pragma unroll
        for (int kw = 0; kw < 8; ++kw) s += sh.u.red16[kw][rl][el];
        const float x = unit_gt ? s : (s / a.gate_temp);
        RT_PUT(a.part[(long long)row * a.E + eb * 16 + el], sqrt_softplus(x));
    }
#endif
}

// ------------------------------------------------- Wave-collective primitives
#ifdef RT_CPU
#include "dsv41_router_wave_cpu.h"
DEV uint32_t gather32(uint32_t v, uint32_t lane) { return wave::exchange(1, v, lane); }
DEV uint32_t readlane32(uint32_t v, uint32_t lane) { return wave::exchange(1, v, lane); }
DEV uint32_t ballot32(bool b) { return wave::exchange(2, b); }
#else
DEV uint32_t gather32(uint32_t v, uint32_t lane) { return __builtin_amdgcn_ds_bpermute(lane * 4, v); }
DEV uint32_t readlane32(uint32_t v, uint32_t lane) {
    return __builtin_amdgcn_readlane(v, __builtin_amdgcn_readfirstlane(lane));
}
DEV uint32_t ballot32(bool b) { return __builtin_amdgcn_ballot_w32(b); }
#endif

template<int Mask>
DEV float across(float v, int lane) {
    uint32_t u = __builtin_bit_cast(uint32_t, v);
#ifndef RT_CPU
    if constexpr (Mask < 16) u = __builtin_amdgcn_mov_dpp(u, 0x160 + Mask, 15, 15, false);
    else
#endif
    u = gather32(u, lane ^ Mask);
    return __builtin_bit_cast(float, u);
}

template<int Mask>
DEV int across_i32(int v, int lane) {
    uint32_t u = (uint32_t)v;
#ifndef RT_CPU
    if constexpr (Mask < 16) u = __builtin_amdgcn_mov_dpp(u, 0x160 + Mask, 15, 15, false);
    else
#endif
    u = gather32(u, lane ^ Mask);
    return (int)u;
}

DEV int rt_min_i32(int a, int b) { return a < b ? a : b; }

DEV void rt_ld4(const float* p, float* o) {
#ifdef RT_CPU
    __builtin_memcpy(o, p, 16);
#else
    typedef float f4 __attribute__((ext_vector_type(4)));
    const f4 v = *reinterpret_cast<const f4*>(p);
    o[0] = v.x; o[1] = v.y; o[2] = v.z; o[3] = v.w;
#endif
}

DEV void rt_st4(float* p, const float* in) {
#ifdef RT_CPU
    __builtin_memcpy(p, in, 16);
#else
    typedef float f4 __attribute__((ext_vector_type(4)));
    *reinterpret_cast<f4*>(p) = f4{in[0], in[1], in[2], in[3]};
#endif
}

DEV void rt_clear_masks(int tid, RtShared& sh) {
#ifdef RT_CPU
    for (int i = tid; i < RT_MAX_E * RT_V3_MASKW; i += RT_THREADS) (&RT_MASK[0][0])[i] = 0;
#else
    rt_u32x4* dst = reinterpret_cast<rt_u32x4*>(&RT_MASK[0][0]);
    const rt_u32x4 z = {0u, 0u, 0u, 0u};
    constexpr int N4 = (RT_MAX_E * RT_V3_MASKW) / 4;
#pragma unroll
    for (int i = tid; i < N4; i += RT_THREADS) dst[i] = z;
#endif
}

// ------------------------------------------------- Fast Top-K Selection
// Overlaps bias + score (or SK=2 partial) global loads with rt_clear_masks + WG_SYNC.
template<int N, int K>
DEV void choose(const Dsv41RouterArgs& a, RtRows R, int tid, RtShared& sh, bool save_coop) {
    static_assert(N == 12 || N == 4);
    const int lane = tid & 31;
    const int t0 = tid >> 5;
    float bias[N];
#pragma unroll
    for (int c = 0; c < N / 4; ++c) rt_ld4(a.bias + c * 128 + lane * 4, &bias[c * 4]);

    float raw[RT_CHOOSE_U][N];
#if RT_SK == 2
    // Overlap mask clear with bias loads first; then load+reduce 5 partials row-by-row (15 b128 loads in flight/row)
    // to keep VGPRs <= 140 and code size < 26 KB (1 compact sqrt_softplus loop instead of 48 unrolled copies).
#ifndef RT_CPU
    rt_clear_masks(tid, sh);
    WG_SYNC();
#endif
    if (t0 >= R.n) return;
    const long long me = (long long)a.M * a.E;
    const bool unit_gt = (a.gate_temp == 1.0f);
#pragma clang loop unroll(disable)
    for (int u = 0; u < RT_CHOOSE_U; ++u) {
        const int t = t0 + 8 * u;
        float rrow[N];
        if (t < R.n) {
            const long long roff = (long long)(R.m0 + t) * a.E + lane * 4;
            float* dst = a.part + roff;
#pragma clang loop unroll(disable)
            for (int c = 0; c < N / 4; ++c) {
                float q0[4], q1[4], q2[4], q3[4], q4[4], out4[4];
                const long long off = roff + c * 128;
                rt_ld4(a.part + 1LL * me + off, q0);
                rt_ld4(a.part + 2LL * me + off, q1);
                rt_ld4(a.part + 3LL * me + off, q2);
                rt_ld4(a.part + 4LL * me + off, q3);
                rt_ld4(a.part + 5LL * me + off, q4);
#pragma unroll
                for (int j = 0; j < 4; ++j) {
                    float s = q0[j];
                    s += q1[j];
                    s += q2[j];
                    s += q3[j];
                    s += q4[j];
                    const float x = unit_gt ? s : (s / a.gate_temp);
                    out4[j] = sqrt_softplus(x);
                }
                rt_st4(dst + c * 128, out4);
#pragma unroll
                for (int cc = 0; cc < N / 4; ++cc) {
                    if (c == cc) {
#pragma unroll
                        for (int j = 0; j < 4; ++j) rrow[cc * 4 + j] = out4[j];
                    }
                }
            }
        } else {
#pragma unroll
            for (int i = 0; i < N; ++i) rrow[i] = 0.f;
        }
#pragma unroll
        for (int uu = 0; uu < RT_CHOOSE_U; ++uu) {
            if (u == uu) {
#pragma unroll
                for (int i = 0; i < N; ++i) raw[uu][i] = rrow[i];
            }
        }
    }
#else
#pragma unroll
    for (int u = 0; u < RT_CHOOSE_U; ++u) {
        const int t = t0 + 8 * u, tc = t < R.n ? t : 0;
        const float* row = a.part + (long long)(R.m0 + tc) * a.E + lane * 4;
#pragma unroll
        for (int c = 0; c < N / 4; ++c) rt_ld4(row + c * 128, &raw[u][c * 4]);
    }
    // Overlap LDS mask clear and workgroup barrier with in-flight global loads above.
#if !defined(RT_CPU) && !RT_SEP_GEMM
    rt_clear_masks(tid, sh);
    WG_SYNC_LDS();
#endif
    if (t0 >= R.n) return;
#endif

    float scores[RT_CHOOSE_U][N];
    int own_id[RT_CHOOSE_U];
    float own_weight[RT_CHOOSE_U], sum[RT_CHOOSE_U];
#pragma unroll
    for (int u = 0; u < RT_CHOOSE_U; ++u) {
#pragma unroll
        for (int i = 0; i < N; ++i) scores[u][i] = raw[u][i] + bias[i];
        own_id[u] = 0; own_weight[u] = 0.f; sum[u] = 0.f;
    }

#if RT_UNROLL_K
#pragma unroll
#else
#pragma clang loop unroll(disable)
#endif
    for (int k = 0; k < K; ++k) {
        float v[RT_CHOOSE_U], best[RT_CHOOSE_U];
#pragma unroll
        for (int u = 0; u < RT_CHOOSE_U; ++u) {
            if constexpr (N == 12) {
                const float a0 = fmaxf(scores[u][0], scores[u][1]);
                const float a1 = fmaxf(scores[u][2], scores[u][3]);
                const float a2 = fmaxf(scores[u][4], scores[u][5]);
                const float a3 = fmaxf(scores[u][6], scores[u][7]);
                const float a4 = fmaxf(scores[u][8], scores[u][9]);
                const float a5 = fmaxf(scores[u][10], scores[u][11]);
                const float b0 = fmaxf(a0, a1);
                const float b1 = fmaxf(a2, a3);
                const float b2 = fmaxf(a4, a5);
                v[u] = fmaxf(fmaxf(b0, b1), b2);
            } else {
                v[u] = fmaxf(fmaxf(scores[u][0], scores[u][1]), fmaxf(scores[u][2], scores[u][3]));
            }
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
            uint32_t src = mask ? (uint32_t)__builtin_ctz(mask) : 0u;
            uint32_t loc = 0u;
            float rsel = raw[u][0];
#pragma unroll
            for (int i = N - 1; i >= 1; --i) {
                if (scores[u][i] == best[u]) { loc = (uint32_t)i; rsel = raw[u][i]; }
            }
            if (scores[u][0] == best[u]) { loc = 0u; rsel = raw[u][0]; }
            const int cand_e = ((int)(loc >> 2) << 7) + (lane << 2) + (int)(loc & 3u);
            if (RT_COLD(mask & (mask - 1u))) {
                int te = (v[u] == best[u]) ? cand_e : 0x7fffffff;
                te = rt_min_i32(te, across_i32<1>(te, lane));
                te = rt_min_i32(te, across_i32<2>(te, lane));
                te = rt_min_i32(te, across_i32<4>(te, lane));
                te = rt_min_i32(te, across_i32<8>(te, lane));
                te = rt_min_i32(te, across_i32<16>(te, lane));
                const uint32_t tmask = ballot32((v[u] == best[u]) && (cand_e == te));
                src = tmask ? (uint32_t)__builtin_ctz(tmask) : src;
            }
            const int e = (int)readlane32((uint32_t)cand_e, src);
            const float w = __builtin_bit_cast(float, readlane32(__builtin_bit_cast(uint32_t, rsel), src));
            if (lane == (int)src) {
#pragma unroll
                for (int i = 0; i < N; ++i) if (loc == (uint32_t)i) scores[u][i] = -__builtin_inff();
            }
            sum[u] += w;
            if (k == lane) { own_id[u] = e; own_weight[u] = w; }
        }
    }

    RtTileBuf* tb = rt_tile_buf(sh);
#pragma unroll
    for (int u = 0; u < RT_CHOOSE_U; ++u) {
        const int t = t0 + 8 * u;
        if (t < R.n && lane < K) {
            const int p = t * K + lane;
            const float w = (own_weight[u] / (sum[u] + 1.e-20f)) * a.route_scale;
            sh.u.b.ids[p] = own_id[u];
            if (save_coop) {
                a.topk_ids[(long long)R.m0 * K + p] = own_id[u];
                a.topk_w[(long long)R.m0 * K + p] = w;
                tb->ids[p] = own_id[u];
                tb->wt[p] = w;
            } else {
                RT_PUT(a.topk_ids[(long long)R.m0 * K + p], own_id[u]);
                RT_PUT(a.topk_w[(long long)R.m0 * K + p], w);
            }
            lds_or(&RT_MASK[own_id[u]][p >> 5], 1u << (p & 31));
        }
    }
}

DEV bool rt_fast_pair(const Dsv41RouterArgs& a) {
    return (a.E == 384 && a.top_k == 6) || (a.E == 128 && a.top_k == 3);
}

DEV void rt_phase5_fast(const Dsv41RouterArgs& a, RtRows R, int tid, RtShared& sh, bool save_coop) {
    if (RT_HOT(a.E == 384)) choose<12, 6>(a, R, tid, sh, save_coop);
    else choose<4, 3>(a, R, tid, sh, save_coop);
}

#if RT_SK == 2
DEV void rt_sk2_reduce_generic(const Dsv41RouterArgs& a, RtRows R, int tid) {
    const long long me = (long long)a.M * a.E;
    const bool unit_gt = (a.gate_temp == 1.0f);
    for (int idx = tid; idx < R.n * a.E; idx += RT_THREADS) {
        const int t = idx / a.E, e = idx % a.E;
        const long long off = (long long)(R.m0 + t) * a.E + e;
        float s = a.part[1LL * me + off];
        s += a.part[2LL * me + off];
        s += a.part[3LL * me + off];
        s += a.part[4LL * me + off];
        s += a.part[5LL * me + off];
        a.part[off] = sqrt_softplus(unit_gt ? s : (s / a.gate_temp));
    }
}
#endif

DEV void rt_phase5_generic(const Dsv41RouterArgs& a, RtRows R, int tid, RtShared& sh, bool save_coop) {
    RtTileBuf* tb = rt_tile_buf(sh);
    for (int t = tid; t < R.n; t += RT_THREADS) {
        const float* row = a.part + (long long)(R.m0 + t) * a.E;
        float bv[RT_MAX_TOPK];
        int bi[RT_MAX_TOPK];
        int n = 0;
        for (int e = 0; e < a.E; ++e) {
            const float v = row[e] + a.bias[e];
            if (n == a.top_k && !(v > bv[n - 1])) continue;
            int j = n < a.top_k ? n++ : n - 1;
            while (j > 0 && v > bv[j - 1]) { bv[j] = bv[j - 1]; bi[j] = bi[j - 1]; --j; }
            bv[j] = v; bi[j] = e;
        }
        float sum = 0.f;
        for (int k = 0; k < a.top_k; ++k) sum += row[bi[k]];
        for (int k = 0; k < a.top_k; ++k) {
            const int p = t * a.top_k + k;
            float w = row[bi[k]];
            if (a.top_k > 1) w = w / (sum + 1e-20f);
            w = w * a.route_scale;
            sh.u.b.ids[p] = bi[k];
            if (save_coop) {
                a.topk_ids[(long long)R.m0 * a.top_k + p] = bi[k];
                a.topk_w[(long long)R.m0 * a.top_k + p] = w;
                tb->ids[p] = bi[k];
                tb->wt[p] = w;
            } else {
                RT_PUT(a.topk_ids[(long long)R.m0 * a.top_k + p], bi[k]);
                RT_PUT(a.topk_w[(long long)R.m0 * a.top_k + p], w);
            }
            lds_or(&RT_MASK[bi[k]][p >> 5], 1u << (p & 31));
        }
    }
}

template<int N>
DEV void offsets(const Dsv41RouterArgs& a, int tid, RtShared& sh, bool write_ntasks) {
    if (tid >= 32) return;
    uint32_t total = 0, base[N];
#pragma unroll
    for (int i = 0; i < N; ++i) {
        base[i] = total;
        total += sh.u.f.ntask[tid * N + i];
    }
    uint32_t sum = total;
#pragma unroll
    for (int d = 1; d <= 16; d *= 2) {
        const uint32_t prev = gather32(sum, (tid - d) & 31);
        if (tid >= d) sum += prev;
    }
#pragma unroll
    for (int i = 0; i < N; ++i) sh.u.f.toff[tid * N + i] = (uint16_t)(base[i] + (sum - total));
    if (write_ntasks && tid == 31) *a.n_tasks = sum <= uint32_t(a.max_tasks) ? sum : ~0u;
}

DEV void rt_phase6b_fast(const Dsv41RouterArgs& a, int tid, RtShared& sh, bool write_ntasks) {
    if (RT_HOT(a.E == 384)) offsets<12>(a, tid, sh, write_ntasks);
    else offsets<4>(a, tid, sh, write_ntasks);
}

DEV void rt_phase6b_generic(const Dsv41RouterArgs& a, int tid, RtShared& sh, bool write_ntasks) {
    if (tid != 0) return;
    uint32_t run = 0;
    for (int e = 0; e < a.E; ++e) { sh.u.f.toff[e] = (uint16_t)run; run += sh.u.f.ntask[e]; }
    if (write_ntasks) *a.n_tasks = run <= (uint32_t)a.max_tasks ? run : 0xFFFFFFFFu;
}

// ------------------------------------------------- Scratch layout inside B_ROUTER_PART (8*M*E u32s)
DEV int rt_v3_tiles(const Dsv41RouterArgs& a) { return (a.M + RT_V3_TILE_M - 1) / RT_V3_TILE_M; }
DEV uint32_t* rt_cnt(const Dsv41RouterArgs& a) {
#if RT_SK == 2
    return reinterpret_cast<uint32_t*>(a.part + 6LL * a.M * a.E);
#else
    return reinterpret_cast<uint32_t*>(a.part + (long long)a.M * a.E);
#endif
}
DEV uint32_t* rt_rank(const Dsv41RouterArgs& a) {
    return rt_cnt(a) + (long long)rt_v3_tiles(a) * a.E;
}

DEV void rt_tile_counts(const Dsv41RouterArgs& a, RtRows R, int tile, int tid, RtShared& sh, bool save_coop) {
    if (tid < a.E / 4) {
        uint32_t v = 0;
#pragma unroll
        for (int i = 0; i < 4; ++i) {
            uint32_t c = 0;
#pragma unroll
            for (int w = 0; w < RT_V3_MASKW; ++w) c += popc(RT_MASK[tid * 4 + i][w]);
            v |= c << (8 * i);
        }
        RT_PUT(rt_cnt(a)[(long long)tile * (a.E / 4) + tid], v);
    }
    const int np = R.n * a.top_k;
    if (tid < np) {
        const int e = sh.u.b.ids[tid];
        const int pw = tid >> 5;
        uint32_t r = 0;
        for (int w = 0; w < pw; ++w) r += popc(RT_MASK[e][w]);
        const uint32_t lr = r + popc(RT_MASK[e][pw] & ((1u << (tid & 31)) - 1u));
        if (save_coop) {
            rt_tile_buf(sh)->rank[tid] = lr;
        } else {
            uint32_t* rank = rt_rank(a) + (long long)R.m0 * a.top_k;
            RT_PUT(rank[tid], lr);
        }
    }
}

// Overlapped count loader:
// - 1-load fast path when padded <= 256 (M <= 256 @ MT=32, M <= 128 @ MT=16)
// - 2-load overlapped fast path when padded <= 512 (M=160, M=192, M=256 @ MT=16).
// - Compact loop for larger M; always initializes LDS padding up to ((tiles+7)&~7) to 0.
DEV void rt_final_load(const Dsv41RouterArgs& a, int tid, RtShared& sh) {
    const int tiles = rt_v3_tiles(a);
    const int e16 = a.E / 16;
    const int n = tiles * e16;
    const int padded = ((tiles + 7) & ~7) * e16;
    const uint32_t* cnt = rt_cnt(a);

    auto store_row = [&](int q, const uint32_t vx[4]) {
        uint32_t* d = reinterpret_cast<uint32_t*>(&sh.u.f.pre[0][0]) +
                      (q / e16) * (RT_MAX_E / 2) + (q % e16) * 8;
#pragma unroll
        for (int j = 0; j < 4; ++j) {
            const uint32_t x = q < n ? vx[j] : 0u;
            d[2 * j]     = (x & 0xFFu) | ((x & 0xFF00u) << 8);
            d[2 * j + 1] = ((x >> 16) & 0xFFu) | ((x >> 8) & 0xFF0000u);
        }
    };

    if (padded <= RT_THREADS) {
        const int qc = tid < n ? tid : 0;
        uint32_t v[4];
#ifdef RT_CPU
        __builtin_memcpy(v, cnt + 4 * qc, 16);
#else
        const rt_u32x4 x = *reinterpret_cast<const rt_u32x4*>(cnt + 4 * qc);
        v[0] = x.x; v[1] = x.y; v[2] = x.z; v[3] = x.w;
#endif
        if (tid < padded) store_row(tid, v);
        return;
    }

    if (padded <= 2 * RT_THREADS) {
        uint32_t v0[4], v1[4];
        const int q0 = tid, q1 = tid + RT_THREADS;
        const int qc0 = q0 < n ? q0 : 0;
        const int qc1 = q1 < n ? q1 : 0;
#ifdef RT_CPU
        __builtin_memcpy(v0, cnt + 4 * qc0, 16);
        __builtin_memcpy(v1, cnt + 4 * qc1, 16);
#else
        const rt_u32x4 x0 = *reinterpret_cast<const rt_u32x4*>(cnt + 4 * qc0);
        const rt_u32x4 x1 = *reinterpret_cast<const rt_u32x4*>(cnt + 4 * qc1);
        v0[0] = x0.x; v0[1] = x0.y; v0[2] = x0.z; v0[3] = x0.w;
        v1[0] = x1.x; v1[1] = x1.y; v1[2] = x1.z; v1[3] = x1.w;
#endif
        store_row(q0, v0);
        if (q1 < padded) store_row(q1, v1);
        return;
    }

    if (padded <= 3 * RT_THREADS) {
        uint32_t v0[4], v1[4], v2[4];
        const int q0 = tid, q1 = tid + RT_THREADS, q2 = tid + 2 * RT_THREADS;
        const int qc0 = q0 < n ? q0 : 0, qc1 = q1 < n ? q1 : 0, qc2 = q2 < n ? q2 : 0;
#ifdef RT_CPU
        __builtin_memcpy(v0, cnt + 4 * qc0, 16);
        __builtin_memcpy(v1, cnt + 4 * qc1, 16);
        __builtin_memcpy(v2, cnt + 4 * qc2, 16);
#else
        const rt_u32x4 x0 = *reinterpret_cast<const rt_u32x4*>(cnt + 4 * qc0);
        const rt_u32x4 x1 = *reinterpret_cast<const rt_u32x4*>(cnt + 4 * qc1);
        const rt_u32x4 x2 = *reinterpret_cast<const rt_u32x4*>(cnt + 4 * qc2);
        v0[0] = x0.x; v0[1] = x0.y; v0[2] = x0.z; v0[3] = x0.w;
        v1[0] = x1.x; v1[1] = x1.y; v1[2] = x1.z; v1[3] = x1.w;
        v2[0] = x2.x; v2[1] = x2.y; v2[2] = x2.z; v2[3] = x2.w;
#endif
        store_row(q0, v0);
        if (q1 < padded) store_row(q1, v1);
        if (q2 < padded) store_row(q2, v2);
        return;
    }

#pragma clang loop unroll(disable)
    for (int q = tid; q < padded; q += RT_THREADS) {
        const int qc = q < n ? q : 0;
        uint32_t v[4];
#ifdef RT_CPU
        __builtin_memcpy(v, cnt + 4 * qc, 16);
#else
        const rt_u32x4 x = *reinterpret_cast<const rt_u32x4*>(cnt + 4 * qc);
        v[0] = x.x; v[1] = x.y; v[2] = x.z; v[3] = x.w;
#endif
        store_row(q, v);
    }
}

// Coop fast-path writes row 0 (pre[0][e] = prefix for `tile`).
DEV void rt_final_counts(const Dsv41RouterArgs& a, int tid, RtShared& sh, bool coop_one_row, int my_tile) {
    if (tid >= a.E / 2) return;
    const int T = rt_v3_tiles(a);
    uint32_t* col = reinterpret_cast<uint32_t*>(&sh.u.f.pre[0][0]) + tid;
    uint32_t run = 0;
    if (coop_one_row) {
        uint32_t my_pre = 0;
        for (int t0 = 0; t0 < T; t0 += 8) {
            uint32_t c[8];
#pragma unroll
            for (int i = 0; i < 8; ++i) c[i] = col[(t0 + i) * (RT_MAX_E / 2)];
#pragma unroll
            for (int i = 0; i < 8; ++i) {
                if (t0 + i == my_tile) my_pre = run;
                run += c[i];
            }
        }
        col[0] = my_pre;
    } else {
        for (int t0 = 0; t0 < T; t0 += 8) {
            uint32_t c[8];
#pragma unroll
            for (int i = 0; i < 8; ++i) c[i] = col[(t0 + i) * (RT_MAX_E / 2)];
#pragma unroll
            for (int i = 0; i < 8; ++i) {
                col[(t0 + i) * (RT_MAX_E / 2)] = run;
                run += c[i];
            }
        }
    }
    const uint32_t lo = run & 0xFFFFu, hi = run >> 16;
    sh.u.f.tot[2 * tid] = (uint16_t)lo;
    sh.u.f.tot[2 * tid + 1] = (uint16_t)hi;
    sh.u.f.ntask[2 * tid] = (uint16_t)((lo + 15u) >> 4);
    sh.u.f.ntask[2 * tid + 1] = (uint16_t)((hi + 15u) >> 4);
}

// ------------------------------------------------- Phase 7 Task Emitters
DEV void rt_emit_single_pick(const Dsv41RouterArgs& a, int e, uint32_t pu, uint32_t token,
                             uint32_t rank, uint32_t c, uint32_t at, float wv) {
    const uint32_t slot = rank & 15u;
    Dsv41RouterTask* tk = a.tasks + at;
    if (slot == 0u) {
        const uint32_t live = c - rank < 16u ? c - rank : 16u;
        const uint32_t flags = RT_CHUNK_FLAGS ? ((rank >> 4) << RT_CHUNK_SHIFT) : 0u;
#ifdef RT_CPU
        tk->expert_id = (uint32_t)e;
        tk->n_toks = live;
        tk->slot_id = at;
        tk->flags = flags;
        for (uint32_t i = live; i < 16u; ++i) {
            tk->tok_indices[i] = token;
            tk->tok_weights[i] = 0.f;
            tk->pick_indices[i] = 0u;
        }
#else
        *reinterpret_cast<rt_u32x4*>(&tk->expert_id) = rt_u32x4{(uint32_t)e, live, at, flags};
        if (live < 16u) {
            const uint32_t next4 = (live + 3u) & ~3u;
#pragma clang loop unroll(disable) vectorize(disable)
            for (uint32_t i = live; i < next4; ++i) {
                tk->tok_indices[i] = token;
                tk->tok_weights[i] = 0.f;
                tk->pick_indices[i] = 0u;
            }
            const rt_u32x4 tv4 = {token, token, token, token};
            const rt_u32x4 zv4 = {0u, 0u, 0u, 0u};
#pragma clang loop unroll(disable)
            for (uint32_t q = next4; q < 16u; q += 4u) {
                *reinterpret_cast<rt_u32x4*>(&tk->tok_indices[q])  = tv4;
                *reinterpret_cast<rt_u32x4*>(&tk->tok_weights[q])  = zv4;
                *reinterpret_cast<rt_u32x4*>(&tk->pick_indices[q]) = zv4;
            }
        }
#endif
    }
    tk->tok_indices[slot] = token;
    tk->tok_weights[slot] = wv;
    tk->pick_indices[slot] = pu;
}

DEV void rt_coop_phase7(const Dsv41RouterArgs& a, RtRows R, int tid, RtShared& sh) {
    const uint32_t total = (uint32_t)sh.u.f.toff[a.E - 1] + (uint32_t)sh.u.f.ntask[a.E - 1];
    if (total > uint32_t(a.max_tasks)) return;
    const int np = R.n * a.top_k;
    if (tid >= np) return;
    const RtTileBuf* tb = rt_tile_buf(sh);
    const int e = tb->ids[tid];
    const uint32_t rv = tb->rank[tid];
    const float wv = tb->wt[tid];
    const uint32_t k_val = (uint32_t)a.top_k;
    const uint32_t mul_k = (131072u + k_val - 1u) / k_val;
    const uint32_t pu = (uint32_t)(R.m0 * a.top_k + tid);
    const uint32_t token = (pu * mul_k) >> 17;
    const uint32_t rank = (uint32_t)sh.u.f.pre[0][e] + rv;
    const uint32_t c = (uint32_t)sh.u.f.tot[e];
    const uint32_t at = (uint32_t)sh.u.f.toff[e] + (rank >> 4);
    rt_emit_single_pick(a, e, pu, token, rank, c, at, wv);
}

DEV void rt_phase7_stage_lds(const Dsv41RouterArgs& a, int tid, RtShared& sh) {
    const uint32_t* rank_in = rt_rank(a);
    const uint32_t k_val = (uint32_t)a.top_k;
    const uint32_t mul_k = (131072u + k_val - 1u) / k_val;
    const int P = a.M * a.top_k;
    RtStageBuf* st = rt_stage_buf(sh);
    constexpr int B = 4;
    for (int p0 = 0; p0 < P; p0 += RT_THREADS * B) {
        int      ev[B];
        uint32_t rv[B];
        float    wv[B];
#pragma unroll
        for (int b = 0; b < B; ++b) {
            const int p = p0 + b * RT_THREADS + tid;
            const int pc = p < P ? p : 0;
            ev[b] = a.topk_ids[pc];
            rv[b] = rank_in[pc];
            wv[b] = a.topk_w[pc];
        }
#pragma unroll
        for (int b = 0; b < B; ++b) {
            const int p = p0 + b * RT_THREADS + tid;
            if (p < P) {
                const int e = ev[b];
                const uint32_t pu = (uint32_t)p;
                const uint32_t token = (pu * mul_k) >> 17;
                const uint32_t tile = token >> (RT_V3_TILE_M == 32 ? 5 : RT_V3_TILE_M == 16 ? 4 : 3);
                const uint32_t rank = (uint32_t)sh.u.f.pre[tile][e] + rv[b];
                const uint32_t c = (uint32_t)sh.u.f.tot[e];
                const uint32_t at = (uint32_t)sh.u.f.toff[e] + (rank >> 4);
                const uint32_t slot = rank & 15u;
                st->pick[at][slot] = (uint16_t)pu;
                st->wt[pu] = wv[b];
                if (slot == 0u) {
                    const uint32_t live = c - rank < 16u ? c - rank : 16u;
                    const uint32_t chunk = rank >> 4;
                    st->meta[at] = ((uint32_t)e) | (chunk << 12) | (live << 24);
                }
            }
        }
    }
}

DEV void rt_phase7_emit_coalesced(const Dsv41RouterArgs& a, int tid, const RtShared& sh) {
    const uint32_t total = (uint32_t)sh.u.f.toff[a.E - 1] + (uint32_t)sh.u.f.ntask[a.E - 1];
    const RtStageBuf* st = reinterpret_cast<const RtStageBuf*>(&sh.u.f.pre[RT_STAGE_BASE_ROW][0]);
    const uint32_t k_val = (uint32_t)a.top_k;
    const uint32_t mul_k = (131072u + k_val - 1u) / k_val;
    const uint32_t hw = (uint32_t)(tid >> 4);
    const uint32_t lane16 = (uint32_t)(tid & 15);
    Dsv41RouterTask* __restrict__ tasks = a.tasks;

    for (uint32_t at = hw; at < total; at += (RT_THREADS / 16)) {
        const uint32_t meta = st->meta[at];
        const uint32_t e = meta & 0xFFFu;
        const uint32_t chunk = (meta >> 12) & 0xFFFu;
        const uint32_t live = meta >> 24;
        const bool active = lane16 < live;
        const uint32_t pu = (uint32_t)st->pick[at][active ? lane16 : 0u];
        const uint32_t tok = (pu * mul_k) >> 17;
        const float wt = active ? st->wt[pu] : 0.f;
        const uint32_t pk = active ? pu : 0u;
        Dsv41RouterTask* __restrict__ tk = tasks + at;
        if (lane16 == 0u) {
            const uint32_t flags = RT_CHUNK_FLAGS ? (chunk << RT_CHUNK_SHIFT) : 0u;
#ifdef RT_CPU
            tk->expert_id = e;
            tk->n_toks = live;
            tk->slot_id = at;
            tk->flags = flags;
#else
            *reinterpret_cast<rt_u32x4*>(&tk->expert_id) = rt_u32x4{e, live, at, flags};
#endif
        }
        tk->tok_indices[lane16] = tok;
        tk->tok_weights[lane16] = wt;
        tk->pick_indices[lane16] = pk;
    }
}

DEV void rt_tiled_phase7_scatter(const Dsv41RouterArgs& a, int tid, RtShared& sh) {
    const uint32_t* rank_in = rt_rank(a);
    const uint32_t k_val = (uint32_t)a.top_k;
    const uint32_t mul_k = (131072u + k_val - 1u) / k_val;
    const int P = a.M * a.top_k;
#pragma clang loop unroll(disable)
    for (int p = tid; p < P; p += RT_THREADS) {
        const int e = a.topk_ids[p];
        const uint32_t rv = rank_in[p];
        const float wv = a.topk_w[p];
        const uint32_t pu = (uint32_t)p;
        const uint32_t token = (pu * mul_k) >> 17;
        const uint32_t tile = token >> (RT_V3_TILE_M == 32 ? 5 : RT_V3_TILE_M == 16 ? 4 : 3);
        const uint32_t rank = (uint32_t)sh.u.f.pre[tile][e] + rv;
        const uint32_t c = (uint32_t)sh.u.f.tot[e];
        const uint32_t at = (uint32_t)sh.u.f.toff[e] + (rank >> 4);
        rt_emit_single_pick(a, e, pu, token, rank, c, at, wv);
    }
}

#if RT_LOCALK
#include "router_fast6.inc"
#endif

DEV bool rt_v3_bad_shape(const Dsv41RouterArgs& a) {
    return a.M < 1 || a.M > RT_V3_MAX_M || a.E < RT_EPW || a.E > RT_MAX_E || a.E % RT_EPW ||
           a.top_k < 1 || a.top_k > RT_MAX_TOPK || a.top_k > a.E || a.max_tasks < 1;
}

#ifdef RT_CPU
static RtShared g_rsh;
static RtTileBuf g_cpu_coop_buf[RT_COOP_MAX_T];
static RtRows g_cpu_coop_rows[RT_COOP_MAX_T];
extern "C" int dsv41_router_v3_cpu_reductions;
int dsv41_router_v3_cpu_reductions;
#define RT_RUN(...) for (int tid = 0; tid < RT_THREADS; ++tid) { __VA_ARGS__; }
static const Dsv41RouterArgs* wave_args;
static RtRows wave_rows;
static int wave_base;
static bool wave_save_coop;
static bool wave_write_nt;
#if RT_LOCALK
static RtFast g_fast[RT_THREADS], g_cpu_fast[RT_COOP_MAX_T][RT_THREADS];
static int wave_tile, wave_nt, wave_eb;
static void run_pack(int i) { rf_pack(wave_base + i, g_rsh, g_fast[wave_base + i]); }
static void run_pick(int i) { rf_pick(wave_rows, wave_base + i, g_rsh, g_fast[wave_base + i]); }
static void run_tail(int i) { rf_tail(*wave_args, wave_tile, wave_nt, i, g_rsh); }
#endif
static void run_choose(int i) { rt_phase5_fast(*wave_args, wave_rows, wave_base + i, g_rsh, wave_save_coop); }
static void run_offsets(int i) { rt_phase6b_fast(*wave_args, i, g_rsh, wave_write_nt); }

extern "C" int dsv41_router_v3_grid_wgs(int M, int E) {
    return ((M + RT_V3_TILE_M - 1) / RT_V3_TILE_M) * ((E + RT_V3_TILE_E - 1) / RT_V3_TILE_E) * RT_SK;
}

extern "C" void dsv41_router_v3_cpu(const Dsv41RouterArgs* ap, int seed) {
    const Dsv41RouterArgs& a = *ap;
    dsv41_router_v3_cpu_reductions = 0;
    if (rt_v3_bad_shape(a)) { *a.n_tasks = 0xFFFFFFFFu; return; }
    const int nt = rt_v3_tiles(a);
    const int eb_cnt = (a.E + RT_V3_TILE_E - 1) / RT_V3_TILE_E;
    const int nwg = nt * eb_cnt * RT_SK;
    const bool use_coop = (RT_COOP_P7 != 0) && (nt <= RT_COOP_MAX_T) && (nwg <= RT_COOP_MAX_WGS);

    int stride = nwg > 1 ? nwg - 1 : 1;
    if (seed > 1) {
        int cand = (seed * 7 + 1) % (nwg > 1 ? nwg : 1);
        if (cand < 1) cand = 1;
        auto gcd = [](int x, int y) { while (y) { int t = x % y; x = y; y = t; } return x; };
        while (nwg > 1 && gcd(cand, nwg) != 1) cand = (cand + 1) % nwg + (cand + 1 == nwg ? 1 : 0);
        if (nwg > 1) stride = cand;
    }
    int coop_order[RT_COOP_MAX_T];
    int coop_n = 0;

    for (int i = 0; i < nwg; ++i) {
        const int b = (int)(((long long)i * stride + seed) % nwg);
        const int sk = b % RT_SK;
        const int rem = b / RT_SK;
        const int eb = rem % eb_cnt;
        const int tile = rem / eb_cnt;
        const RtRows R = {tile * RT_V3_TILE_M,
                          a.M - tile * RT_V3_TILE_M < RT_V3_TILE_M ? a.M - tile * RT_V3_TILE_M : RT_V3_TILE_M};
        const uint32_t tile_wgs = (uint32_t)(eb_cnt * RT_SK);
        rt_mma_unit_cpu(a, eb, tile, sk, g_rsh);
#if RT_LOCALK
        if (rt_fast384(a, use_coop)) {
            RT_RUN(float b3[3]; rf_bias(a, true, eb, tid, b3); rf_reduce(a, eb, R, tid, g_rsh, b3, g_fast[tid]));
            wave_args = &a; wave_rows = R; wave_eb = eb; wave_tile = tile; wave_save_coop = true;
            for (wave_base = 0; wave_base < RT_THREADS; wave_base += 32) wave::execute(run_pack);
            RT_RUN(rf_publish(a, eb, tile, tid, g_rsh));
            if (a.counter[1 + tile]++ != tile_wgs - 1) continue;
            a.counter[1 + tile] = 0;
            RT_RUN(rt_clear_masks(tid, g_rsh));
            RT_RUN(rf_cand_load(a, tile, R, tid, g_fast[tid]));
            for (wave_base = 0; wave_base < RT_THREADS; wave_base += 32) wave::execute(run_pick);
            RT_RUN(rf_counts(a, tile, tid, g_rsh));
            RT_RUN(rf_weights(a, R, tid, g_rsh, g_fast[tid]));
            RT_RUN(rf_outputs(a, R, tid, g_fast[tid]));
            __builtin_memcpy(g_cpu_fast[tile], g_fast, sizeof g_fast);
            g_cpu_coop_rows[tile] = R; coop_order[coop_n++] = tile;
            if (coop_n != nt) continue;
            ++dsv41_router_v3_cpu_reductions;
            for (int ci = 0; ci < nt; ++ci) {
                wave_args = &a; wave_tile = coop_order[ci]; wave_nt = nt;
                wave::execute(run_tail);
                RT_RUN(rf_emit(a, g_cpu_coop_rows[wave_tile], tid, g_rsh, g_cpu_fast[wave_tile][tid]));
            }
            continue;
        }
#endif
        RT_RUN(rt_mma_reduce(a, eb, tile, sk, tid, g_rsh));
        if (a.counter[1 + tile]++ != tile_wgs - 1) continue;
        a.counter[1 + tile] = 0;
        // CPU executes waves sequentially, so clear LDS masks once before run_choose waves.
        RT_RUN(rt_clear_masks(tid, g_rsh));
        wave_args = &a; wave_rows = R; wave_save_coop = use_coop;
        if (rt_fast_pair(a))
            for (wave_base = 0; wave_base < RT_THREADS; wave_base += 32) wave::execute(run_choose);
        else {
#if RT_SK == 2
            RT_RUN(rt_sk2_reduce_generic(a, R, tid));
#endif
            RT_RUN(rt_phase5_generic(a, R, tid, g_rsh, use_coop));
        }
        RT_RUN(rt_tile_counts(a, R, tile, tid, g_rsh, use_coop));
        if (use_coop) {
            g_cpu_coop_buf[tile] = *rt_tile_buf(g_rsh);
            g_cpu_coop_rows[tile] = R;
            coop_order[coop_n++] = tile;
            if (a.counter[0]++ != (uint32_t)nt - 1) continue;
            ++dsv41_router_v3_cpu_reductions;
            for (int ci = 0; ci < nt; ++ci) {
                const int t = coop_order[ci];
                if (a.counter[RT_COOP_CTR]++ == (uint32_t)nt - 1) {
                    a.counter[0] = 0;
                    a.counter[RT_COOP_CTR] = 0;
                }
                *rt_tile_buf(g_rsh) = g_cpu_coop_buf[t];
                RT_RUN(rt_final_load(a, tid, g_rsh));
                RT_RUN(rt_final_counts(a, tid, g_rsh, true, t));
                wave_write_nt = (t == 0);
                if (rt_fast_pair(a)) wave::execute(run_offsets);
                else RT_RUN(rt_phase6b_generic(a, tid, g_rsh, t == 0));
                RT_RUN(rt_coop_phase7(a, g_cpu_coop_rows[t], tid, g_rsh));
            }
            continue;
        }
        if (a.counter[0]++ != (uint32_t)nt - 1) continue;
        ++dsv41_router_v3_cpu_reductions;
        RT_RUN(rt_final_load(a, tid, g_rsh));
        RT_RUN(rt_final_counts(a, tid, g_rsh, false, 0));
        wave_write_nt = true;
        if (rt_fast_pair(a)) wave::execute(run_offsets);
        else RT_RUN(rt_phase6b_generic(a, tid, g_rsh, true));
        const uint32_t total = (uint32_t)g_rsh.u.f.toff[a.E - 1] + (uint32_t)g_rsh.u.f.ntask[a.E - 1];
        if (total <= uint32_t(a.max_tasks)) {
            if (nt <= RT_STAGE_MAX_T && total <= RT_STAGE_MAX_TASKS && a.M * a.top_k <= RT_STAGE_MAX_PICKS) {
                RT_RUN(rt_phase7_stage_lds(a, tid, g_rsh));
                RT_RUN(rt_phase7_emit_coalesced(a, tid, g_rsh));
            } else {
                RT_RUN(rt_tiled_phase7_scatter(a, tid, g_rsh));
            }
        }
        a.counter[0] = 0;
    }
}

#else
#define RT_RELEASE() __asm__ volatile("s_wait_storecnt 0" ::: "memory")
#define RT_RMW_ORDER __ATOMIC_RELAXED

extern "C" __global__ __launch_bounds__(RT_THREADS, RT_MIN_WG) void dsv41_router_v3(Dsv41RouterArgs a) {
    __shared__ RtShared sh;
    __asm__ volatile("s_wait_alu depctr_vm_vsrc(0)" ::: "memory");
    const int tid = threadIdx.x;
#if RT_PROBE
    uint32_t rt_ts[RT_STAMPS] = {};
    const bool rt_w0 = uniform_u32((uint32_t)tid >> 5) == 0;
    auto rt_put_stamps = [&]() {
        if (tid == 0) {
            uint32_t* o = reinterpret_cast<uint32_t*>(a.part + 4LL * a.M * a.E) + (long long)blockIdx.x * RT_STAMPS;
            for (int i = 0; i < RT_STAMPS; ++i) o[i] = rt_ts[i];
        }
    };
#endif
    P(0);
    if (RT_COLD(rt_v3_bad_shape(a))) {
        if (blockIdx.x == 0 && tid == 0) *a.n_tasks = 0xFFFFFFFFu;
        return;
    }
    const int eb_cnt = (a.E + RT_V3_TILE_E - 1) / RT_V3_TILE_E;
    const int nt = rt_v3_tiles(a);
    const int total_wgs = nt * eb_cnt * RT_SK;
    if ((int)blockIdx.x >= total_wgs) return;
    const int sk = (int)blockIdx.x % RT_SK;
    const int rem = (int)blockIdx.x / RT_SK;
    const int eb = rem % eb_cnt;
    const int tile = rem / eb_cnt;
    const RtRows R = {tile * RT_V3_TILE_M,
                      a.M - tile * RT_V3_TILE_M < RT_V3_TILE_M ? a.M - tile * RT_V3_TILE_M : RT_V3_TILE_M};
    const uint32_t tile_wgs = (uint32_t)(eb_cnt * RT_SK);

    const bool use_coop = (RT_COOP_P7 != 0) && (nt <= RT_COOP_MAX_T) && (total_wgs <= RT_COOP_MAX_WGS);
#if RT_LOCALK
    const bool fast = rt_fast384(a, use_coop);
    RtFast f;
    float bias3[3];
    rf_bias(a, fast, eb, tid, bias3);                // in flight during the matrix product
#endif
    rt_mma_unit(a, eb, tile, sk, tid, sh P_PASS);
#if RT_SEP_GEMM
    rt_clear_masks(tid, sh);   // visible to all waves after the barriers below; used by the finisher only
#endif
    WG_SYNC_LDS();
    P(3);
#if RT_LOCALK
    if (RT_HOT(fast)) {
        rf_reduce(a, eb, R, tid, sh, bias3, f);      // ends with the score stores
        P(4);                                        // p5c had this stamp after rf_publish
        rf_pack(tid, sh, f);
        WG_SYNC_LDS();                               // packed candidates
        rf_publish(a, eb, tile, tid, sh);
        RT_RELEASE();
        __builtin_amdgcn_s_barrier();
        P(5);
        if (tid == 0) sh.last = rt_inc_wrap(a.counter + 1 + tile, tile_wgs - 1u) == tile_wgs - 1u;
        WG_SYNC_LDS();
        P(6);
#if RT_PROBE
        if (!sh.last) { rt_put_stamps(); return; }
#else
        if (!sh.last) return;
#endif
        __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "agent");
        int mf = a.M;
        __asm__ volatile("" : "+s"(mf));             // tile count again, so that no register holds it from the start
        const int ntf = (mf + 15) / 16;
        rf_cand_load(a, tile, R, tid, f);
        rf_pick(R, tid, sh, f);
        WG_SYNC_LDS();                               // picks and row masks
        P(7);
        rf_counts(a, tile, tid, sh);
        P(8);
        rf_weights(a, R, tid, sh, f);                // while the counts are on their way
        RT_RELEASE();                                // this tile's counts
        __builtin_amdgcn_s_barrier();
        P(9);
        if (uniform_u32((uint32_t)tid >> 5) == 0) {
            if (ntf > 1 && tid == 0) {                // the protocol of r1: ntf arrivals, ntf departures, then 0
                const uint32_t old = rt_inc_wrap(a.counter, 2u * (uint32_t)ntf - 1u);
                if (old != (uint32_t)ntf - 1u) {
                    while (__hip_atomic_load(a.counter, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT) < (uint32_t)ntf) {
                        __builtin_amdgcn_s_sleep(RT_SLEEP_CYCLES);
                    }
                }
            }
            P(10);
            __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "agent");
            if (ntf > 1 && tid == 0) (void)rt_inc_wrap(a.counter, 2u * (uint32_t)ntf - 1u);
            P(11);
            rf_tail(a, tile, ntf, tid, sh);
            P(12);
        }
        rf_outputs(a, R, tid, f);
        WG_SYNC_LDS();                               // ent, total
        P(13);
        rf_emit(a, R, tid, sh, f);
        P(14);
#if RT_PROBE
        RT_RELEASE();
        P(15);
        rt_put_stamps();
#endif
        return;
    }
    int mc = a.M;
    __asm__ volatile("" : "+s"(mc));
    const int ntc = (mc + RT_V3_TILE_M - 1) / RT_V3_TILE_M;
#else
    const int ntc = nt;
#endif
    rt_mma_reduce(a, eb, tile, sk, tid, sh);
    P(4);

    RT_RELEASE();
    __builtin_amdgcn_s_barrier();
    P(5);
#if RT_NOWAIT
    // the tile_wgs-th group gets tile_wgs - 1 and leaves 0 behind for the next launch
    if (tid == 0) sh.last = rt_inc_wrap(a.counter + 1 + tile, tile_wgs - 1u) == tile_wgs - 1u;
#else
    if (tid == 0) {
        sh.last = __hip_atomic_fetch_add(a.counter + 1 + tile, 1u, RT_RMW_ORDER, __HIP_MEMORY_SCOPE_AGENT) ==
                  tile_wgs - 1;
        if (sh.last) __hip_atomic_store(a.counter + 1 + tile, 0u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT);
    }
#endif
    WG_SYNC_LDS();   // RT_NOWAIT: only sh.last crosses
    P(6);
#if RT_PROBE
    if (!sh.last) { rt_put_stamps(); return; }
#else
    if (!sh.last) return;
#endif
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "agent");

    if (RT_HOT(rt_fast_pair(a))) {
        // Masks are cleared inside choose on device (see CPU path above).
        rt_phase5_fast(a, R, tid, sh, use_coop);
    } else {
#if !RT_SEP_GEMM
        rt_clear_masks(tid, sh);
#endif
#if RT_SK == 2
        rt_sk2_reduce_generic(a, R, tid);
#endif
        WG_SYNC();
        rt_phase5_generic(a, R, tid, sh, use_coop);
    }
    P(7);
    WG_SYNC_LDS();   // ids + mask bits cross in LDS; topk_ids / topk_w are published by the RT_RELEASE below
    rt_tile_counts(a, R, tile, tid, sh, use_coop);
    P(8);

    RT_RELEASE();
    __builtin_amdgcn_s_barrier();
    P(9);

#if RT_COOP_P7
    if (RT_HOT(use_coop)) {
        if (ntc > 1 && tid == 0) {
#if RT_NOWAIT
            // counter[0] goes 0 .. ntc (arrivals) .. 2 ntc - 1 -> 0 (departures, below). No tile departs before all ntc
            // have arrived, and it cannot wrap while a tile still polls: that tile's departure is missing.
            const uint32_t old = rt_inc_wrap(a.counter, 2u * (uint32_t)ntc - 1u);
            if (old != (uint32_t)ntc - 1u) {
                while (__hip_atomic_load(a.counter, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT) < (uint32_t)ntc) {
                    __builtin_amdgcn_s_sleep(RT_SLEEP_CYCLES);
                }
            }
            P(10);
#else
            const uint32_t old = __hip_atomic_fetch_add(a.counter, 1u, RT_RMW_ORDER, __HIP_MEMORY_SCOPE_AGENT);
            if (old != (uint32_t)ntc - 1u) {
                while (__hip_atomic_load(a.counter, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT) != (uint32_t)ntc) {
                    __builtin_amdgcn_s_sleep(RT_SLEEP_CYCLES);
                }
            }
            P(10);
            if (__hip_atomic_fetch_add(a.counter + RT_COOP_CTR, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT) ==
                (uint32_t)ntc - 1u) {
                __hip_atomic_store(a.counter, 0u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT);
                __hip_atomic_store(a.counter + RT_COOP_CTR, 0u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT);
            }
#endif
        }
        WG_SYNC_LDS();   // no data: "all tiles have published" (acquire fence below)
        P(11);
    } else
#endif
    {
        if (tid == 0) {
            sh.last = __hip_atomic_fetch_add(a.counter, 1u, RT_RMW_ORDER, __HIP_MEMORY_SCOPE_AGENT) ==
                      (uint32_t)ntc - 1;
        }
        WG_SYNC();
        if (!sh.last) return;
    }
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "agent");

#if RT_NOWAIT && RT_COOP_P7
    // Departure, no return value. After the fence: the fence waits for stores and atomics in flight.
    if (use_coop && ntc > 1 && tid == 0) (void)rt_inc_wrap(a.counter, 2u * (uint32_t)ntc - 1u);
#endif
    rt_final_load(a, tid, sh);
    WG_SYNC_LDS();
    P(12);
    rt_final_counts(a, tid, sh, use_coop, tile);
    WG_SYNC_LDS();
    const bool write_nt = (!use_coop) || (tile == 0);
    if (RT_HOT(rt_fast_pair(a))) rt_phase6b_fast(a, tid, sh, write_nt);
    else rt_phase6b_generic(a, tid, sh, write_nt);
    WG_SYNC_LDS();   // toff crosses in LDS; the n_tasks store may still be in flight
    P(13);
#if RT_COOP_P7
    if (RT_HOT(use_coop)) {
        rt_coop_phase7(a, R, tid, sh);
        P(14);
#if RT_PROBE
        RT_RELEASE();
        P(15);
        rt_put_stamps();
#endif
        return;
    }
#endif
    const uint32_t total = (uint32_t)sh.u.f.toff[a.E - 1] + (uint32_t)sh.u.f.ntask[a.E - 1];
    if (total <= uint32_t(a.max_tasks)) {
        if (ntc <= RT_STAGE_MAX_T && total <= RT_STAGE_MAX_TASKS && a.M * a.top_k <= RT_STAGE_MAX_PICKS) {
            rt_phase7_stage_lds(a, tid, sh);
            WG_SYNC_LDS();
            rt_phase7_emit_coalesced(a, tid, sh);
        } else {
            rt_tiled_phase7_scatter(a, tid, sh);
        }
    }
    if (tid == 0) __hip_atomic_store(a.counter, 0u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT);
}
#endif
