// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// DSv4.1 large-M Engram MXFP8 GEMM for gfx1250 (v4: zero-extra-LDS coalesced bf16 epilogue).
//
//   y[m][n] = sum_k x[m][k] * w[n][k],   bf16 out, EPI_NONE, groups 1, kslices 1
//
// Improvements over v3 (diagnosed from ATT trace of m256n416f):
//   1. Uniform `rows >= MT && cols16 >= NT/16` fast path: eliminates all 7 serialized
//      `s_wait_xcnt 0` stalls (16.5k cycles) caused by per-row exec_lo masking.
//   2. Zero-extra-LDS coalesced bf16 staging (`union BigmSmem`, single-pass full-tile staging) after
//      `s_wait_tensorcnt(0)` + `s_cluster_barrier()` + `__syncthreads()`: eliminates 16x
//      row-strided global_store_b128 scatter.
//   3. Single-instruction packed `v_cvt_pk_bf16_f32` (replaces 832 single-lane converts
//      + 734 v_mov_b16 pack instructions).

#include <hip/hip_runtime.h>
#include <stdint.h>
#include "dsv41_gemm_epi.h"

#ifndef BM_MT
#define BM_MT 256
#endif
#ifndef BM_NT
#define BM_NT 416
#endif
#ifndef BM_NBUF
#define BM_NBUF 3
#endif
#ifndef BM_KMAX
#define BM_KMAX 6144
#endif
#ifndef BM_SYNC_COL
#define BM_SYNC_COL 0
#endif
#ifndef BM_SYM
#define BM_SYM dsv41_gemm_mxfp8_bigm_v4
#endif

typedef int      i32x16 __attribute__((ext_vector_type(16)));
typedef int      i32x8  __attribute__((ext_vector_type(8)));
typedef int      i32x4  __attribute__((ext_vector_type(4)));
typedef uint32_t u32x4  __attribute__((ext_vector_type(4)));
typedef float    f32x8  __attribute__((ext_vector_type(8)));

struct dsv41_gemm_kargs {
    const uint8_t* x;
    const uint8_t* xs;
    const uint8_t* wp;
    const uint8_t* ws;
    void*          y;
    int M, N, Kp, ldy;
    int groups, out_bf16;
    long long x_g, xs_g, wp_g, ws_g, y_g;
    int kslices, ldx;
    Dsv41GemmEpi epi;
};
static_assert(sizeof(dsv41_gemm_kargs) == 216, "kernarg layout");

static constexpr int MT = BM_MT, NT = BM_NT, NBUF = BM_NBUF, KSC = BM_KMAX / 32;
static constexpr int AT = MT / 32, BT = NT / 32;
static constexpr int XROW = 128 + 16;
static constexpr int EPI_STRIDE  = NT / 2 + 4;            // u32 (2x bf16) per row, +16 B bank-conflict pad
static constexpr int VEC_PER_ROW = NT / 8;                // 52 for NT=416
static constexpr int EPI_ITERS   = (MT * VEC_PER_ROW) / 128; // 104 (MT=256) or 52 (MT=128) exact!

static_assert(MT == 128 || MT == 256, "MT must be 128 or 256");
static_assert(NT % 32 == 0 && NBUF >= 2 && NBUF <= 6, "shape");
static_assert(BM_SYNC_COL >= 0 && BM_SYNC_COL < BT - 1, "SYNC_COL");

struct Lds {
    uint8_t w[NBUF][NT / 16][2048];
    uint8_t x[NBUF][MT][XROW];
    uint8_t xs[MT][KSC];
    uint8_t ws[NT / 32][KSC];
};

union BigmSmem {
    Lds k;
    alignas(16) uint32_t bf2[MT][EPI_STRIDE];
};
static_assert(sizeof(BigmSmem) == sizeof(Lds), "zero extra LDS");
static_assert(sizeof(BigmSmem) <= 327680, "LDS limit");

#define DEV static __device__ inline __attribute__((always_inline))
#define PIN() asm volatile("" ::: "memory")

DEV void wg_barrier() {
    asm volatile("s_wait_dscnt 0" ::: "memory");
    __builtin_amdgcn_s_barrier_signal(-1);
    __builtin_amdgcn_s_barrier_wait(-1);
}

DEV uint32_t left(uint32_t have, uint32_t skip) { return have > skip ? have - skip : 0u; }

template<bool Pad128>
DEV void tile_load(uint32_t lds, uint64_t src, uint32_t have_b, uint32_t bytes,
                   uint32_t have, uint32_t rows, uint32_t stride, uint32_t mask) {
    const i32x4 z4 = {0, 0, 0, 0};
    const i32x8 z8 = {0, 0, 0, 0, 0, 0, 0, 0};
    const uint32_t cfg = (1u << 21) | (Pad128 ? (1u << 20) | (4u << 22) | (3u << 25) : 0u);
    const i32x4 d0 = {1, (int)lds, (int)(uint32_t)src, (int)(0x80000000u | ((uint32_t)(src >> 32) & 0x01ffffffu))};
    const i32x8 d1 = {(int)(cfg | mask), (int)(have_b << 16), (int)(have << 16), (int)(bytes << 16),
                      (int)rows, (int)stride, 1 << 16, 0};
    __builtin_amdgcn_tensor_load_to_lds(d0, d1, z4, z4, z8, 0);
}

DEV i32x16 op128(const uint8_t* p, int step) {
    const i32x4 a = *reinterpret_cast<const i32x4*>(p),            b = *reinterpret_cast<const i32x4*>(p + step);
    const i32x4 c = *reinterpret_cast<const i32x4*>(p + 2 * step), d = *reinterpret_cast<const i32x4*>(p + 3 * step);
    return i32x16{a[0], a[1], a[2], a[3], b[0], b[1], b[2], b[3], c[0], c[1], c[2], c[3], d[0], d[1], d[2], d[3]};
}

DEV uint32_t bf2_pk(float a, float b) {
    using F = float __attribute__((ext_vector_type(2)));
    using B = __bf16 __attribute__((ext_vector_type(2)));
    F in{a,b};
    return __builtin_bit_cast(uint32_t, __builtin_convertvector(in, B));
}

DEV void wait_open(uint32_t n) {
    if (n >= NBUF - 2)   __builtin_amdgcn_s_wait_tensorcnt(NBUF - 2);
#if BM_NBUF > 5
    else if (n == 3)     __builtin_amdgcn_s_wait_tensorcnt(3);
#endif
#if BM_NBUF > 4
    else if (n == 2)     __builtin_amdgcn_s_wait_tensorcnt(2);
#endif
#if BM_NBUF > 3
    else if (n == 1)     __builtin_amdgcn_s_wait_tensorcnt(1);
#endif
    else                 __builtin_amdgcn_s_wait_tensorcnt(0);
}

typedef __attribute__((address_space(4))) const i32x16 karg64;
typedef __attribute__((address_space(1))) u32x4        gu32x4;

extern "C" __global__ __attribute__((amdgpu_flat_work_group_size(128, 128), amdgpu_waves_per_eu(1, 1)))
void BM_SYM(dsv41_gemm_kargs) {
    __shared__ BigmSmem sm;
    dsv41_gemm_kargs a;
    {
        karg64* k = (karg64*)__builtin_amdgcn_kernarg_segment_ptr();
        i32x16 v[3] = {k[0], k[1], k[2]};
        asm volatile("" : "+s"(v[0]), "+s"(v[1]), "+s"(v[2]));
        __builtin_memcpy(&a, v, 192);
    }
    const uint32_t S = ((uint32_t)a.M + MT - 1) / MT, C = 2 * S;
    const int bad = (int)(a.M < 1) | (int)(S > 4) | (int)(a.groups != 1) | (int)(a.kslices > 1) | (int)(a.out_bf16 != 1) |
                    (int)(a.epi.mode != EPI_NONE) | (int)(a.Kp > BM_KMAX) | (int)(a.Kp < 128 * NBUF) | (int)((a.Kp & 127) != 0) |
                    (int)((a.N & 31) != 0) | (int)(__builtin_amdgcn_s_getreg(0x199c) == 0) |
                    (int)((uint32_t)__builtin_amdgcn_cluster_workgroup_max_id_x() != C - 1);
    if (bad) return;

    const int tid  = __builtin_amdgcn_workitem_id_x(), lane = tid & 31;
    const int wave = __builtin_amdgcn_readfirstlane(tid >> 5), wm = wave & 1, wn = wave >> 1;
    const uint32_t cid = __builtin_amdgcn_cluster_workgroup_id_x(), cl = __builtin_amdgcn_cluster_id_x();
    const uint32_t cn = cid >= S, cm = cid - cn * S;
    const uint32_t m0 = cm * MT, n0 = (cl * 2 + cn) * NT;
    const uint32_t xmask = (1u | (1u << S)) << cm, wmask = ((1u << S) - 1) << (cn * S);

    const uint32_t ldx = (uint32_t)(a.ldx ? a.ldx : a.Kp), KS = (uint32_t)a.Kp >> 7, kb = (uint32_t)a.Kp >> 5;
    const uint32_t rows = left((uint32_t)a.M, m0), cols16 = left((uint32_t)a.N, n0) >> 4;
    const uint32_t lds_w = (uint32_t)(uintptr_t)sm.k.w, lds_x = (uint32_t)(uintptr_t)sm.k.x;

    const uint32_t part = wave & 1, xoff = part * (MT / 2), woff = part * (NT / 32);
    const uint64_t xg = (uint64_t)(uintptr_t)a.x + (uint64_t)(m0 + xoff) * ldx;
    const uint64_t wg = (uint64_t)(uintptr_t)a.wp + (uint64_t)((n0 >> 4) + woff) * ((uint32_t)a.Kp * 16u);
    const auto load_step = [&](uint32_t k, uint32_t buf) __attribute__((always_inline)) {
        if (wave < 2) {
            if (rows > xoff) tile_load<true>(lds_x + buf * (MT * XROW) + xoff * XROW, xg + k * 128, 128, 128, left(rows, xoff), MT / 2, ldx, xmask);
        } else if (cols16 > woff) {
            tile_load<false>(lds_w + buf * (NT / 16 * 2048) + woff * 2048, wg + k * 2048, 2048, 2048, left(cols16, woff), NT / 32, (uint32_t)a.Kp * 16u, wmask);
        }
    };

    __builtin_amdgcn_s_cluster_barrier();
    if (wave == 0 && rows > 0) tile_load<false>((uint32_t)(uintptr_t)sm.k.xs, (uint64_t)(uintptr_t)a.xs + (uint64_t)m0 * (ldx >> 5), kb, KSC, rows, MT, ldx >> 5, xmask);
    else if (wave == 2 && cols16 > 0) tile_load<false>((uint32_t)(uintptr_t)sm.k.ws, (uint64_t)(uintptr_t)a.ws + (uint64_t)(n0 >> 5) * kb, kb, KSC, cols16 >> 1, NT / 32, kb, wmask);
#pragma unroll
    for (int b = 0; b < NBUF - 1; ++b) load_step(b, b);

    f32x8 acc[AT][BT];
#pragma unroll
    for (int i = 0; i < AT; ++i)
#pragma unroll
        for (int j = 0; j < BT; ++j) acc[i][j] = f32x8{0, 0, 0, 0, 0, 0, 0, 0};
    const int r16 = lane & 15, half = lane >> 4;

    wait_open(NBUF - 2);
    PIN();
    __builtin_amdgcn_s_barrier_signal(-1);
    uint32_t buf = 0, prev = NBUF - 1;
#pragma nounroll
    for (uint32_t k = 0; k < KS; ++k) {
        __builtin_amdgcn_s_barrier_wait(-1);
        PIN();
        const uint32_t nk = k + NBUF - 1;
#if BM_SYNC_COL == 0
        if (k > 0) __builtin_amdgcn_s_cluster_barrier();
        if (nk < KS) load_step(nk, prev);
#else
        if (k == 0) { if (nk < KS) load_step(nk, prev); }
        else if (wave == 0) __builtin_amdgcn_s_barrier_signal(-3);
#endif
        const uint8_t* xb  = &sm.k.x[buf][wm * (MT / 2) + r16][half * 16];
        const uint8_t* wb  = &sm.k.w[buf][wn * BT][lane * 16];
        const uint8_t* xsb = &sm.k.xs[wm * (MT / 2) + r16][k * 4];
        const uint8_t* wsb = &sm.k.ws[0][k * 4];
        i32x16 ax[AT];
        int sx[AT];
#pragma unroll
        for (int i = 0; i < AT; ++i) {
            ax[i] = op128(xb + i * 16 * XROW, 32);
            sx[i] = *reinterpret_cast<const int*>(xsb + i * 16 * KSC);
        }
#pragma unroll
        for (int j = 0; j < BT; ++j) {
            const i32x16 b = op128(wb + j * 2048, 512);
            const int sw = *reinterpret_cast<const int*>(wsb + ((wn * BT + j) >> 1) * KSC);
#if BM_SYNC_COL > 0
            if (j == BM_SYNC_COL && k > 0) {
                PIN();
                __builtin_amdgcn_s_barrier_wait(-3);
                PIN();
                if (nk < KS) load_step(nk, prev);
                PIN();
            }
#endif
            if (j == BT - 1) {
                PIN();
                asm volatile("s_wait_dscnt 0" ::: "memory");
                const uint32_t issued = nk < KS ? nk : KS - 1;
                if (k + 1 < KS) { wait_open(issued - (k + 1)); PIN(); __builtin_amdgcn_s_barrier_signal(-1); }
            }
#pragma unroll
            for (int i = 0; i < AT; ++i)
                acc[i][j] = __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(0, b, 0, ax[i], (short)0, acc[i][j], 0, 0, sw, 0, 0, sx[i], false, false);
        }
        prev = buf;
        buf = buf + 1 == NBUF ? 0 : buf + 1;
    }

    __builtin_amdgcn_s_wait_tensorcnt(0);
    PIN();
    __builtin_amdgcn_s_cluster_barrier();
    wg_barrier();

    if (rows == 0 || cols16 == 0) return;

    const bool full_tile = (rows >= (uint32_t)MT) && (cols16 >= (uint32_t)(NT / 16));
    uint16_t* y_base = (uint16_t*)a.y;

    // Single-pass staging: all acc[AT][BT] -> sm.bf2[MT][EPI_STRIDE], then acc is 100% dead!
#pragma unroll
    for (int i = 0; i < AT; ++i) {
        const int lr = wm * (MT / 2) + i * 16 + r16;
        uint32_t* dst_lds = &sm.bf2[lr][wn * (NT / 4) + half * 4];
#pragma unroll
        for (int j = 0; j < BT; ++j) {
            const f32x8 v = acc[i][j];
            *reinterpret_cast<u32x4*>(dst_lds + j * 8) = u32x4{
                bf2_pk(v[0], v[1]), bf2_pk(v[2], v[3]),
                bf2_pk(v[4], v[5]), bf2_pk(v[6], v[7])
            };
        }
    }
    wg_barrier();

    if (full_tile) {
        // Fast path: MT * 52 u32x4 chunks = EPI_ITERS exact iters x 128 threads.
        // Zero divergent lanes, zero exec_lo changes, zero s_wait_xcnt!
        for (int it = 0; it < EPI_ITERS; ++it) {
            const uint32_t idx = (uint32_t)(it * 128 + tid);
            const uint32_t lr  = idx / (uint32_t)VEC_PER_ROW;
            const uint32_t vi  = idx - lr * (uint32_t)VEC_PER_ROW;
            const u32x4 pack = *reinterpret_cast<const u32x4*>(&sm.bf2[lr][vi * 4]);
            *(gu32x4*)(y_base + (uint64_t)(m0 + lr) * (uint32_t)a.ldy + n0 + vi * 8u) = pack;
        }
    } else {
        const uint32_t valid_vecs = cols16 * 2u;
        for (int it = 0; it < EPI_ITERS; ++it) {
            const uint32_t idx = (uint32_t)(it * 128 + tid);
            const uint32_t lr  = idx / (uint32_t)VEC_PER_ROW;
            const uint32_t vi  = idx - lr * (uint32_t)VEC_PER_ROW;
            if (lr < rows && vi < valid_vecs) {
                const u32x4 pack = *reinterpret_cast<const u32x4*>(&sm.bf2[lr][vi * 4]);
                *(gu32x4*)(y_base + (uint64_t)(m0 + lr) * (uint32_t)a.ldy + n0 + vi * 8u) = pack;
            }
        }
    }
}
