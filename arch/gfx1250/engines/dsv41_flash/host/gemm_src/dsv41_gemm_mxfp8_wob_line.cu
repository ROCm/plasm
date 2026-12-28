// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// DSv4.1 WO_B MXFP8 GEMM for M = 17..96, sends its rows to the four GPUs in whole 128 B lines (Plasm, own source).
// The products and loads are those of dsv41_gemm_mxfp8_wob_tdm.cu; only the output is new.
//
//   y[g][m][n] = sum_k x[g][m][k] * w[g][n][k],   Kp == 2048, N % 64 == 0, kslices == 1
//
// The 216-byte dsv41_gemm_kargs ABI. Layout, with few serial waits:
//
//   workgroup    32 rows x 64 columns, grid = groups * (N / 64) * ceil(M / 32), m-slab index fastest
//   wave         16 * RT rows x 32 columns: RT * 2 WMMA accumulators, no K split, no partial sums
//   arguments    one clause of three 64 B scalar loads at entry, one wait
//   tensor loads x (32 rows, 512 B + 16 B pad) and planes w (4 slabs x 8 KiB) per K = 512 tile, xs and ws once
//                for all of K. NBUF 4: the whole K range is in flight at once, no buffer is reused. NBUF 2: half the
//                LDS, tile t + 1 is asked for once tile t - 1 is consumed. No wave has more than 6 loads open.
//   sync         one workgroup barrier per K tile, none in the epilogue
//   push         a far store of 32 B occupies a CU as long as one of 128 B. So the bf16 rows go through 4 KiB of LDS first (the first x tile,
//                read for the last time before the second barrier), then every wave stores 2 x 4 whole lines to each destination:
//                96 far lines a workgroup in 24 stores, before 384 pieces of 32 B. One more barrier.
//
// LDS per workgroup: NBUF 4: 204,800 B, NBUF 2: 105,472 B (n32k4 ws; compact ws: 4,096 B less).
//
// WS_COMPACT 0: ws is n32k4, [G][N/32][Kp/128][32 n][4 k] bytes. WS_COMPACT 1: ws is [G][N/32][Kp/32].
// Only EPI_PUSH with four destinations and without add2. The planner must not send another mode, another Kp or
// kslices > 1. y is not touched. Push slots: 16 B aligned bases, dst_ld a multiple of 8.
#include <hip/hip_runtime.h>
#include <stdint.h>
#include "dsv41_gemm_epi.h"

#ifndef WOB_RT
#define WOB_RT 1           // 16-row tiles per wave: 1 (4 waves) or 2 (2 waves)
#endif
#ifndef WOB_NBUF
#define WOB_NBUF 4         // K-tile buffers: 4 (all of K up front) or 2
#endif
#ifndef WS_COMPACT
#define WS_COMPACT 0
#endif
#ifndef WOB_SYM
#define WOB_SYM dsv41_gemm_mxfp8_wob_tdm
#endif

typedef int   i32x16 __attribute__((ext_vector_type(16)));
typedef int   i32x8  __attribute__((ext_vector_type(8)));
typedef int   i32x4  __attribute__((ext_vector_type(4)));
typedef uint32_t u32x4 __attribute__((ext_vector_type(4)));
typedef float f32x8  __attribute__((ext_vector_type(8)));
typedef float f32x4  __attribute__((ext_vector_type(4)));

struct dsv41_gemm_kargs {
    const uint8_t* x;     // [G][M][Kp] (token-major with ldx)
    const uint8_t* xs;    // [G][M][Kp/32]
    const uint8_t* wp;    // [G][N/16][Kp/128][plane 0..3][lane 0..31][16 B]
    const uint8_t* ws;    // see WS_COMPACT
    void*          y;     // [G][M][ldy] f32 or bf16, EPI_NONE only
    int M, N, Kp, ldy;
    int groups, out_bf16;
    long long x_g, xs_g, wp_g, ws_g, y_g;   // per-group strides (bytes; y_g in elements)
    int kslices, ldx;                       // ldx: x row stride in bytes, 0 = Kp
    Dsv41GemmEpi epi;
};
static_assert(sizeof(dsv41_gemm_kargs) == 216, "kernarg layout");

static constexpr int KP = 2048, KT = 512, NTILE = KP / KT, MT = 32, NT = 64, RT = WOB_RT, NBUF = WOB_NBUF;
static constexpr int WN = NT / 32, WM = MT / (16 * RT), NW = WN * WM;   // waves over columns, rows, all
static constexpr int XROW = KT + 16;                                    // padded row: no LDS bank conflicts
static_assert(NTILE == 4 && (NBUF == 4 || NBUF == 2) && (RT == 1 || RT == 2), "shape");

struct Lds {
    uint8_t x[NBUF][MT][XROW];
    uint8_t w[NBUF][NT / 16][8192];
    uint8_t xs[MT][KP / 32];
#if !WS_COMPACT
    uint8_t ws[WN][KP / 128][32][4];
#endif
};
static_assert(sizeof(Lds) <= 327680, "LDS limit");

__device__ void wait_tensorcnt(short n) __asm("llvm.amdgcn.s.wait.tensorcnt");

static __device__ inline __attribute__((always_inline)) uint32_t uni(uint32_t v) { return __builtin_amdgcn_readfirstlane(v); }

// One 2-D byte tile, global -> LDS. have0 / have1: bytes / rows that exist from src on (the engine clips).
template<bool Pad>
static __device__ inline __attribute__((always_inline)) void tile_load(
    const void* lds, const uint8_t* src, uint32_t have0, uint32_t have1, uint32_t row_b, uint32_t rows, uint32_t stride) {
    const uint64_t p = (uint64_t)(uintptr_t)src;
    const uint32_t lo = uni((uint32_t)p), hi = uni((uint32_t)(p >> 32));
    const uint32_t h0 = uni(have0), h1 = uni(have1), st = uni(stride);
    constexpr uint32_t pad = Pad ? (1u << 20) | (6u << 22) | (3u << 25) : 0u;    // +16 B after every 512 B
    const i32x4 z4 = {0, 0, 0, 0};
    const i32x8 z8 = {0, 0, 0, 0, 0, 0, 0, 0};
    const i32x4 d0 = {1, (int)uni((uint32_t)(uintptr_t)lds), (int)lo, (int)(0x80000000u | (hi & 0x01ffffffu))};
    const i32x8 d1 = {(int)pad, (int)(h0 << 16), (int)((h0 >> 16) | (h1 << 16)), (int)((h1 >> 16) | (row_b << 16)),
                      (int)rows, (int)st, 0, 0};
    __builtin_amdgcn_tensor_load_to_lds(d0, d1, z4, z4, z8, 0);
}

static __device__ inline __attribute__((always_inline)) void wg_barrier() {
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup");
}

// four 16 B pieces, step bytes apart: one lane's share of a 16 x 128 FP8 operand
static __device__ inline __attribute__((always_inline)) i32x16 op128(const uint8_t* p, int step) {
    const i32x4 a = *reinterpret_cast<const i32x4*>(p),            b = *reinterpret_cast<const i32x4*>(p + step);
    const i32x4 c = *reinterpret_cast<const i32x4*>(p + 2 * step), d = *reinterpret_cast<const i32x4*>(p + 3 * step);
    return i32x16{a[0], a[1], a[2], a[3], b[0], b[1], b[2], b[3], c[0], c[1], c[2], c[3], d[0], d[1], d[2], d[3]};
}

static __device__ inline __attribute__((always_inline)) uint32_t f2bf(float f) {
    uint32_t u = epi_bits(f);
    u += 0x7fffu + ((u >> 16) & 1u);
    return u >> 16;
}

// 8 columns of one row -> 4 dwords of bf16 pairs
template<bool Canon>
static __device__ inline __attribute__((always_inline)) u32x4 pack8(const f32x8& v) {
    u32x4 w;
#pragma unroll
    for (int i = 0; i < 4; ++i)
        w[i] = Canon ? epi_bf16_canon(v[2 * i]) | (epi_bf16_canon(v[2 * i + 1]) << 16) : f2bf(v[2 * i]) | (f2bf(v[2 * i + 1]) << 16);
    return w;
}

typedef __attribute__((address_space(4))) const i32x16 karg64;
// Global memory by type: the argument values are opaque to the compiler, plain pointers would become flat accesses.
typedef __attribute__((address_space(1))) float    gfloat;
typedef __attribute__((address_space(1))) uint16_t ghalf;
typedef __attribute__((address_space(1))) f32x4    gf32x4;
typedef __attribute__((address_space(1))) u32x4    gu32x4;
typedef __attribute__((address_space(1))) const i32x16 gi32x16;

// All arguments the kernel uses (bytes 0..191), in one clause: every later kernarg access would be one more round trip.
static __device__ inline __attribute__((always_inline)) void read_args(dsv41_gemm_kargs& a) {
    karg64* k = (karg64*)__builtin_amdgcn_kernarg_segment_ptr();
    i32x16 v[3] = {k[0], k[1], k[2]};
    asm volatile("" : "+s"(v[0]), "+s"(v[1]), "+s"(v[2]));
    __builtin_memcpy(&a, v, 192);
}

// 16 B piece `chunk` of tile row `row` in the output tile. The turn by row / 2 gives the 16 lanes of a half wave 16 different
// places modulo 256 B, for the writers (16 rows, one piece) and for the readers (2 rows, 8 pieces).
static __device__ inline __attribute__((always_inline)) int slot16(int row, int chunk) { return row * 8 + (chunk ^ ((row >> 1) & 7)); }

static __device__ inline __attribute__((always_inline)) __amdgpu_buffer_rsrc_t to_all(void* p) { return __builtin_amdgcn_make_buffer_rsrc(p, 0, 0x7fffffff, 0x31004000u); }

extern "C" __global__ __attribute__((amdgpu_flat_work_group_size(NW * 32, NW * 32), amdgpu_waves_per_eu(1)))
void WOB_SYM(dsv41_gemm_kargs) {
    __shared__ Lds sm;
    dsv41_gemm_kargs a;
    read_args(a);
    const int tid  = threadIdx.x, lane = tid & 31;
    const int wave = __builtin_amdgcn_readfirstlane(tid >> 5);
    const int wn   = wave % WN, wm = wave / WN;             // this wave's 32-column block, row block

    const uint32_t slabs = (uint32_t)(a.M + MT - 1) / MT, b = blockIdx.x;
    // b / slabs without the divide sequence for 1..3 slabs (b < 65536)
    const uint32_t nb = slabs == 1 ? b : slabs == 2 ? b >> 1 : slabs == 3 ? (b * 43691u) >> 17 : b / slabs;
    const uint32_t per_g = (uint32_t)a.N / NT;
    const int g  = nb < per_g ? 0 : (int)(nb / per_g);
    const int m0 = (int)(b - nb * slabs) * MT, n0 = (int)(nb - g * per_g) * NT;
    const int rows = a.M - m0;                              // >= 1; may exceed 32

    const uint32_t ldx = (uint32_t)(a.ldx ? a.ldx : KP), ldxs = ldx >> 5;
    const uint8_t* xg  = a.x  + (long long)g * a.x_g  + (long long)m0 * ldx;
    const uint8_t* xsg = a.xs + (long long)g * a.xs_g + (long long)m0 * ldxs;
    const uint8_t* wg  = a.wp + (long long)g * a.wp_g + (long long)(n0 >> 4) * (KP * 16);

    // ---- loads. NW 4: wave 0 x tiles, waves 1 and 3 half of each w tile, wave 2 the scales. NW 2: wave 0 scales and
    //      x tiles, wave 1 w tiles. Scales first, so the tiles are the last loads of their waves. ----
    constexpr int xs_wave = NW == 4 ? 2 : 0;
    const bool tile_wave = NW != 4 || wave != xs_wave;
    const auto load_tile = [&](int t) {
        const int s = t % NBUF;
        if (wave == 0) tile_load<true>(sm.x[s], xg + t * KT, (uint32_t)(KP - t * KT), (uint32_t)rows, KT, MT, ldx);
        if (wave & 1) {
            constexpr int part = NW / 2, per = NT / 16 / part;
            const int first = (wave >> 1) * per;
            tile_load<false>(sm.w[s][first], wg + (long long)first * (KP * 16) + t * 8192, (uint32_t)(KP * 16 - t * 8192), per, 8192, per, KP * 16);
        }
    };
    if (wave == xs_wave) {
        tile_load<false>(sm.xs, xsg, KP / 32, (uint32_t)rows, KP / 32, MT, ldxs);
#if !WS_COMPACT
        const uint8_t* wsg = a.ws + (long long)g * a.ws_g + (long long)(n0 >> 5) * KP;
        // 2 rows, not one of 4 KiB: a tensor and tile of one row with dim 1 stride 0 can hang the load
        tile_load<false>(sm.ws, wsg, KP, WN, KP, WN, KP);
#endif
    }
#pragma unroll
    for (int t = 0; t < NBUF; ++t) load_tile(t);
#if WS_COMPACT
    const uint8_t* wsg = a.ws + (long long)g * a.ws_g + (long long)((n0 >> 5) + wn) * (KP / 32);
    const i32x16 sw_all = *(gi32x16*)wsg;
#endif

    // ---- compute, in arrival order ----
    f32x8 acc[RT][2];
#pragma unroll
    for (int r = 0; r < RT; ++r) acc[r][0] = acc[r][1] = f32x8{0, 0, 0, 0, 0, 0, 0, 0};
    const int r16 = lane & 15, half = lane >> 4;

#pragma nounroll   // one copy of the code: later tiles hit in the instruction cache
    for (int t = 0; t < NTILE; ++t) {
        if (tile_wave) {                                    // tile t is in; later tiles of this wave may still be open
            if (NBUF == 4) {
                if (t == 0)      wait_tensorcnt(3);
                else if (t == 1) wait_tensorcnt(2);
                else if (t == 2) wait_tensorcnt(1);
                else             wait_tensorcnt(0);
            } else {
                if (t == 0)      wait_tensorcnt(1);         // tiles 0 and 1 were asked for
                else             wait_tensorcnt(0);         // tile t is the newest request
            }
        } else if (t == 0) {
            wait_tensorcnt(0);
        }
        wg_barrier();                                       // tile t is in for all waves, tile t - 1 consumed by all
        if (NBUF == 2 && t >= 1 && t + 1 < NTILE) load_tile(t + 1);     // into the buffer of tile t - 1
        const int buf = t % NBUF;
#pragma unroll
        for (int s = 0; s < KT / 128; ++s) {
            const int ks = t * (KT / 128) + s;
#if WS_COMPACT
            int sw = sw_all[ks];
            asm volatile("" : "+v"(sw));                    // the scale operand must be a VGPR
#else
            const int sw = *reinterpret_cast<const int*>(sm.ws[wn][ks][lane]);
#endif
            const i32x16 b0 = op128(&sm.w[buf][2 * wn][s * 2048 + lane * 16], 512);
            const i32x16 b1 = op128(&sm.w[buf][2 * wn + 1][s * 2048 + lane * 16], 512);
#pragma unroll
            for (int r = 0; r < RT; ++r) {
                const int row = wm * 16 * RT + r * 16 + r16;
                const i32x16 ax = op128(&sm.x[buf][row][s * 128 + half * 16], 32);
                const int    sx = *reinterpret_cast<const int*>(&sm.xs[row][ks * 4]);
                acc[r][0] = __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(0, b0, 0, ax, (short)0, acc[r][0], 0, 0, sw, 0, 0, sx, false, false);
                acc[r][1] = __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(0, b1, 0, ax, (short)0, acc[r][1], WS_COMPACT ? 0 : 1, 0, sw, 0, 0, sx, false, false);
            }
        }
    }

    // ---- output: a lane holds row r16 of each 16-row tile, columns half * 8 .. + 7 of each 16-column tile ----
    u32x4* const out = reinterpret_cast<u32x4*>(sm.x[0]);
#pragma unroll
    for (int r = 0; r < RT; ++r) {
        const int row = (wm * RT + r) * 16 + r16;
        if (row >= rows) continue;
#pragma unroll
        for (int c = 0; c < 2; ++c) out[slot16(row, wn * 4 + c * 2 + half)] = pack8<true>(acc[r][c]);
    }
    wg_barrier();
    // NW * 32 lanes, 32 rows of 8 pieces: PASS rounds, a wave takes 4 whole rows of this tile a round
    constexpr int PASS = MT * 8 / (NW * 32);
    // the four descriptors in registers of their own: a shared one makes every store wait for the address translation of the one before
    __amdgpu_buffer_rsrc_t to0 = to_all(a.epi.dst[0]), to1 = to_all(a.epi.dst[1]), to2 = to_all(a.epi.dst[2]), to3 = to_all(a.epi.dst[3]);
    asm volatile("" : "+s"(to0), "+s"(to1), "+s"(to2), "+s"(to3));
    u32x4 v[PASS];
#pragma unroll
    for (int p = 0; p < PASS; ++p) { const int e = (p * NW + wave) * 32 + lane; v[p] = out[slot16(e >> 3, e & 7)]; }
#pragma unroll
    for (int p = 0; p < PASS; ++p) {
        const int e = (p * NW + wave) * 32 + lane, row = e >> 3;
        if (row >= rows) continue;
        const uint32_t off = (uint32_t)((m0 + row) * a.epi.dst_ld + g * a.N + n0) * 2 + (e & 7) * 16;
        __builtin_amdgcn_raw_buffer_store_b128(v[p], to0, off, 0, 24);      // cache policy: scope SYS
        __builtin_amdgcn_raw_buffer_store_b128(v[p], to1, off, 0, 24);
        __builtin_amdgcn_raw_buffer_store_b128(v[p], to2, off, 0, 24);
        __builtin_amdgcn_raw_buffer_store_b128(v[p], to3, off, 0, 24);
    }
}
