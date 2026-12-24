// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// DSv4.1 small-M (M <= 16) split-K=8 MXFP8 GEMM for gfx1250, one 8-workgroup hardware cluster per output tile.
//
//   y[g][m][n] = sum_k x[g][m][k] * w[g][n][k]    (f32 accumulate, f32 / bf16 or fused epilogue out)
//
// Grid: tiles * 8 workgroups of 64 threads, cluster size 8, tiles = groups * N / 32. Workgroup ks of a cluster is K slice
// ks of one 16x32 tile, wave h computes columns h * 16 .. + 15. Same weight layout, kernargs, K-step assignment and
// summing tree as dsv41_gemm_mxfp8_m16x32_k8, so the outputs are bit-identical.
//   1. Every slice requests all its K-steps at once: x (wave 0) and w (wave 1) by async tensor loads into LDS. A cold
//      launch then waits for memory once and not once per step.
//   2. Every slice stores its partials to epi.cnt (f32, 16 KiB per tile), then one cluster barrier.
//   3. Slice ks finishes rows ks and ks + 8. The buffer needs no clearing, no counter and no atomic.
// A packet that is not an 8-workgroup cluster, a null buffer or an unsupported shape writes NOTHING and gives no error:
// the planner and the kernarg builder refuse such a launch. zero_after acts on add2 only (EPI_PUSH); y is not written
// when an epilogue is on.
#include <hip/hip_runtime.h>
#include <stdint.h>
#include "dsv41_gemm_epi.h"

#define KS8_FN     static __device__ inline __attribute__((always_inline))
#define KS8        8        // K slices of one output tile
#define KS8_MAXJ   5        // K=128 steps of one slice held in LDS: Kp <= 5120
#define KS8_XROW   144      // LDS bytes of one x row in a step: 128 + 16 pad (no bank conflicts)

struct dsv41_gemm_kargs {
    const uint8_t* x;     // [G][M][Kp] (token-major with ldx)
    const uint8_t* xs;    // [G][M][Kp/32]
    const uint8_t* wp;    // [G][N/16][Kp/128][plane 0..3][lane 0..31][16 B]
    const uint8_t* ws;    // [G][N/32][Kp/32]
    void*          y;     // [G][M][ldy] f32 or bf16
    int M, N, Kp, ldy;
    int groups, out_bf16;
    long long x_g, xs_g, wp_g, ws_g, y_g;   // per-group strides (bytes; y_g in elements)
    int kslices, ldx;                       // kslices = 1; ldx: x row stride in bytes, 0 = Kp
    Dsv41GemmEpi epi;                       // epi.cnt = f32 partial buffer, 16 KiB per tile
};
static_assert(sizeof(dsv41_gemm_kargs) == 216, "kernarg layout");

struct Ks8Tile { int tile, g, n0, m0, active; };   // output tile: 16 rows from m0, 32 columns from n0

KS8_FN Ks8Tile ks8_tile(const dsv41_gemm_kargs& a, int tile) {        // M <= 16, groups <= 2: no division
    Ks8Tile t;
    const int per_g = a.N >> 5;
    t.tile = tile;
    t.g  = tile >= per_g ? 1 : 0;
    t.n0 = (tile - (t.g ? per_g : 0)) << 5;
    t.m0 = 0;
    t.active = a.M;
    return t;
}
// Supported shapes (dispatch-uniform): M 1..16, one or two groups, Kp 5120, 4096 or 2048. Bitwise on purpose: one
// kernarg fetch, one branch.
KS8_FN bool ks8_shape_ok(const dsv41_gemm_kargs& a) {
    const int bad = (int)(a.M < 1) | (int)(a.M > 16) | (int)(a.groups < 1) | (int)(a.groups > 2) | (int)(a.N < 32) |
                    (a.N & 31) | (int)(a.kslices != 1) |
                    ((int)(a.Kp != 5120) & (int)(a.Kp != 4096) & (int)(a.Kp != 2048));
    return bad == 0;
}
// step j of slice ks: K-step ks + 8 j (the assignment of the shipped 8-wave kernels, so sums match bit for bit)
KS8_FN int ks8_step(int ks, int j) { return ks + KS8 * j; }

KS8_FN long long ks8_ldx(const dsv41_gemm_kargs& a)  { return a.ldx ? a.ldx : a.Kp; }
KS8_FN const uint8_t* ks8_x(const dsv41_gemm_kargs& a, const Ks8Tile& t, int step) {      // row m0, 128 B per row
    return a.x + t.g * a.x_g + t.m0 * ks8_ldx(a) + (long long)step * 128;
}
KS8_FN const uint8_t* ks8_xs(const dsv41_gemm_kargs& a, const Ks8Tile& t, int step) {     // row m0, 4 B per row
    return a.xs + t.g * a.xs_g + t.m0 * (ks8_ldx(a) >> 5) + (long long)step * 4;
}
KS8_FN const uint8_t* ks8_w(const dsv41_gemm_kargs& a, const Ks8Tile& t, int half, int step) {   // 2048 B
    return a.wp + t.g * a.wp_g + ((long long)((t.n0 >> 4) + half) * (a.Kp >> 7) + step) * 2048;
}
KS8_FN const uint8_t* ks8_ws(const dsv41_gemm_kargs& a, const Ks8Tile& t, int step) {     // 4 B
    return a.ws + t.g * a.ws_g + (long long)(t.n0 >> 5) * (a.Kp >> 5) + (long long)step * 4;
}
// partial buffer [tile][row 0..15][slice 0..7][column 0..31] f32: one row's 8 partials are 1 KB together
KS8_FN long long ks8_part(int tile, int row, int ks, int col) {
    return (((long long)tile * 16 + row) * KS8 + ks) * 32 + col;
}
// reduce: slice ks, wave w (0, 1) owns row ks + 8 w of the tile
KS8_FN int ks8_owner_row(int ks, int wave) { return ks + KS8 * wave; }

typedef int   i32x16 __attribute__((ext_vector_type(16)));
typedef int   i32x8  __attribute__((ext_vector_type(8)));
typedef int   i32x4  __attribute__((ext_vector_type(4)));
typedef float f32x8  __attribute__((ext_vector_type(8)));
typedef float f32x4  __attribute__((ext_vector_type(4)));

static __device__ inline uint16_t f2bf(float f) {
    uint32_t u = __builtin_bit_cast(uint32_t, f);
    u += 0x7fffu + ((u >> 16) & 1u);
    return (uint16_t)(u >> 16);
}

static __device__ inline void wg_barrier() {
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup");
}

// Wave32 XOR butterfly exchange: row_xmask for mask in {1,2,4,8}, permlane_xor for 16.
template<int Mask>
KS8_FN uint32_t wave_xor_u32(uint32_t u) {
    if constexpr (Mask < 16) {
        return (uint32_t)__builtin_amdgcn_mov_dpp((int)u, 0x160 + Mask, 15, 15, false);
    } else {
        return (uint32_t)__builtin_amdgcn_permlane_xor((int)u, 16, 32);
    }
}

template<int Mask>
KS8_FN float wave_xor_f32(float v) {
    return epi_float(wave_xor_u32<Mask>(epi_bits(v)));
}

// 32-lane-per-row fused epilogue (ALL 32 lanes active, wave-uniform m, 1 full 32-col block).
// Bit-exact with dsv41_gemm_epilogue() for EPI_PUSH, EPI_MXFP8, and EPI_QROPE; NEVER touches a.y!
KS8_FN void epi_row_32lanes(
    const dsv41_gemm_kargs& a, float val, int g, int n0, int m, int lane) {
    EPI_NO_CONTRACT
    const long long gc_blk = (long long)g * a.N + n0;   // wave-uniform, multiple of 32

    if (a.epi.mode == EPI_PUSH) {
        if (a.epi.add2) {
            float* a2p = (float*)a.epi.add2 + (long long)g * a.y_g + (long long)m * a.ldy + n0 + lane;
            val += *a2p;
            if (a.epi.zero_after) *a2p = 0.f;
        }
        const uint32_t h0 = epi_bf16_canon(val);
        const uint32_t h1 = wave_xor_u32<1>(h0);
        if ((lane & 1) == 0) {
            const uint32_t packed = h0 | (h1 << 16);
            const long long dst_o = ((long long)m * a.epi.dst_ld + gc_blk + lane) >> 1;
            for (int d = 0; d < a.epi.n_dst; ++d) {
                epi_store_sys(a.epi.dst[d] + dst_o, packed);
            }
        }
        return;
    }

    // EPI_MXFP8 or EPI_QROPE
    float v = epi_bfr(val);

    const int b = ((int)gc_blk & 511) >> 5;   // wave-uniform 32-col block index within 512-col head
    if (a.epi.mode == EPI_QROPE && b >= 14) {
        const float* rr     = a.epi.rot + (long long)a.epi.pos[m] * 64;
        const int    pi     = ((b - 14) << 4) + (lane >> 1);
        const float  c      = rr[2 * pi];
        const float  s      = rr[2 * pi + 1];
        const float  v_peer = wave_xor_f32<1>(v);
        const bool   odd    = (lane & 1) != 0;
        const float  x0     = odd ? v_peer : v;
        const float  x1     = odd ? v : v_peer;
        const float  rot_v  = odd ? (x0 * s + x1 * c) : (x0 * c - x1 * s);
        v = epi_bfr(rot_v);
    }

    // 5-step Wave32 butterfly max reduction across all 32 lanes (0 LDS, 0 barriers)
    float amax = fabsf(v);
    amax = fmaxf(amax, wave_xor_f32<1>(amax));
    amax = fmaxf(amax, wave_xor_f32<2>(amax));
    amax = fmaxf(amax, wave_xor_f32<4>(amax));
    amax = fmaxf(amax, wave_xor_f32<8>(amax));
    amax = fmaxf(amax, wave_xor_f32<16>(amax));

    const float    s    = fmaxf(amax, 1e-4f) * (1.f / 448.f);
    const uint32_t bits = epi_bits(s);
    const int      e    = (int)((bits >> 23) & 0xffu) + ((bits & 0x7fffffu) != 0u ? 1 : 0);
    const float    inv  = epi_float((uint32_t)(254 - e) << 23);

    const float    f0   = fminf(fmaxf(v * inv, -448.0f), 448.0f);
    const float    f1   = wave_xor_f32<1>(f0);
    const uint32_t q16  = (uint32_t)__builtin_amdgcn_cvt_pk_fp8_f32(f0, f1, 0u, false) & 0xffffu;
    const uint32_t q16p = wave_xor_u32<2>(q16);
    const uint32_t q32  = q16 | (q16p << 16);

    if ((lane & 3) == 0) {
        *reinterpret_cast<uint32_t*>(a.epi.q + (long long)m * a.epi.q_ld + gc_blk + lane) = q32;
    }
    if (lane == 0) {
        a.epi.qs[(long long)m * a.epi.qs_ld + (gc_blk >> 5)] = (uint8_t)e;
    }
}

KS8_FN f32x8 wmma(i32x16 w, i32x16 x, f32x8 acc, int sw, int sx) {
    asm volatile("" : "+v"(sw), "+v"(sx));      // scales must come from VGPRs: an SGPR scale gives wrong results, no fault
    return __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(0, w, 0, x, (short)0, acc, 0, 0, sw, 0, 0, sx, false, false);
}

// Final row of one tile: value of column n0 + lane in every lane of the wave
KS8_FN void finish_row(const dsv41_gemm_kargs& a, const Ks8Tile& t,
                                                                        int row, int lane, float val) {
    if (a.epi.mode != EPI_NONE) { epi_row_32lanes(a, val, t.g, t.n0, t.m0 + row, lane); return; }
    const long long o = t.g * a.y_g + (long long)(t.m0 + row) * a.ldy + t.n0 + lane;
    if (a.out_bf16) reinterpret_cast<uint16_t*>(a.y)[o] = f2bf(val);
    else            reinterpret_cast<float*>(a.y)[o] = val;
}

// One async 2D byte load into LDS: rows x bytes from src (row stride in bytes) to lds. pad128: 16 bytes are skipped in
// LDS after every 128. All arguments wave-uniform.
template <bool pad128>
KS8_FN void tensor_2d(uint32_t lds, const uint8_t* src, uint32_t bytes,
                                                                       uint32_t rows, uint64_t stride) {
    const uint64_t p = (uint64_t)(uintptr_t)src;
    const i32x4 d0 = {1, (int)lds, (int)(uint32_t)p, (int)(0x80000000u | ((uint32_t)(p >> 32) & 0x01ffffffu))};
    const i32x8 d1 = {(int)(pad128 ? (1u << 20 | 4u << 22 | 3u << 25) : 0u),     // pad on, interval 32 dw, amount 4 dw
                      (int)(bytes << 16), (int)(bytes >> 16 | rows << 16),       // tensor dims
                      (int)(rows >> 16 | bytes << 16), (int)rows,                // tile dims
                      (int)(uint32_t)stride, (int)((uint32_t)(stride >> 32) & 0xffffu), 0};
    const i32x4 z4 = {0, 0, 0, 0};
    const i32x8 z8 = {0, 0, 0, 0, 0, 0, 0, 0};
    __builtin_amdgcn_tensor_load_to_lds(d0, d1, z4, z4, z8, 0);
}
struct Ks8Lds {
    uint8_t w[KS8_MAXJ][2][2048];            // 20,480 B
    uint8_t x[KS8_MAXJ][16][KS8_XROW];       // 11,520 B
};

// one slice of one tile; NJ = K-steps per slice (constant: straight-line loads, waits and barriers)
template <int NJ>
KS8_FN f32x8 ks8_slice(const dsv41_gemm_kargs& a, const Ks8Tile& t,
                                                                         Ks8Lds& sm, int ks, int half, int lane) {
    // 1. Request the whole slice: wave 0 the x tiles, wave 1 the w tiles; scales by ordinary loads.
    const uint32_t lds_x = (uint32_t)(uintptr_t)&sm.x[0][0][0], lds_w = (uint32_t)(uintptr_t)&sm.w[0][0][0];
    if (half == 0) {
#pragma unroll
        for (int j = 0; j < NJ; ++j)
            tensor_2d<true>(lds_x + j * 16 * KS8_XROW, ks8_x(a, t, ks8_step(ks, j)), 128, t.active, ks8_ldx(a));
    } else {
#pragma unroll
        for (int j = 0; j < NJ; ++j)
            tensor_2d<false>(lds_w + j * 4096, ks8_w(a, t, 0, ks8_step(ks, j)), 2048, 2, (uint64_t)a.Kp * 16);
    }
    const int r = lane & 15, h = lane >> 4, rc = r < t.active ? r : t.active - 1;
    int sx[NJ], sw[NJ];
#pragma unroll
    for (int j = 0; j < NJ; ++j) {
        const int s = ks8_step(ks, j);
        sx[j] = *reinterpret_cast<const int*>(ks8_xs(a, t, s) + rc * (ks8_ldx(a) >> 5));
        sw[j] = *reinterpret_cast<const int*>(ks8_ws(a, t, s));
    }

    // 2. Multiply each step as soon as both waves' loads for it have landed.
    f32x8 acc = {0, 0, 0, 0, 0, 0, 0, 0};
#define KS8_STEP(j)                                                                                             \
    if constexpr (j < NJ) {                                                                                     \
        __builtin_amdgcn_s_wait_tensorcnt(j < NJ ? NJ - 1 - j : 0);                                             \
        wg_barrier();                                                                                           \
        const i32x4* xp = reinterpret_cast<const i32x4*>(&sm.x[j][r][h << 4]);                                  \
        const i32x4* wq = reinterpret_cast<const i32x4*>(&sm.w[j][half][lane << 4]);                            \
        const i32x4 x0 = xp[0], x1 = xp[2], x2 = xp[4], x3 = xp[6];                                             \
        const i32x4 w0 = wq[0], w1 = wq[32], w2 = wq[64], w3 = wq[96];                                          \
        acc = wmma(i32x16{w0[0], w0[1], w0[2], w0[3], w1[0], w1[1], w1[2], w1[3],                               \
                          w2[0], w2[1], w2[2], w2[3], w3[0], w3[1], w3[2], w3[3]},                              \
                   i32x16{x0[0], x0[1], x0[2], x0[3], x1[0], x1[1], x1[2], x1[3],                               \
                          x2[0], x2[1], x2[2], x2[3], x3[0], x3[1], x3[2], x3[3]}, acc, sw[j], sx[j]);          \
    }
    KS8_STEP(0) KS8_STEP(1) KS8_STEP(2) KS8_STEP(3) KS8_STEP(4)
#undef KS8_STEP

    return acc;
}

extern "C" __global__ __attribute__((amdgpu_flat_work_group_size(64, 64)))
void dsv41_gemm_mxfp8_c8(dsv41_gemm_kargs a) {
    __shared__ Ks8Lds sm;
    // Dispatch-uniform exits, before any barrier: every workgroup of the dispatch takes the same one.
    const int bad = (int)(__builtin_amdgcn_s_getreg(0x199c) == 0) |
                    (int)(__builtin_amdgcn_cluster_workgroup_max_id_x() != KS8 - 1) |
                    (int)(a.epi.cnt == nullptr) | (int)!ks8_shape_ok(a);
    if (bad) return;
    const int tid = __builtin_amdgcn_workitem_id_x(), lane = tid & 31;
    const int half = __builtin_amdgcn_readfirstlane(tid >> 5);          // 0, 1: 16-column half of the tile
    const int wg = __builtin_amdgcn_workgroup_id_x(), ks = wg & (KS8 - 1);
    const Ks8Tile t = ks8_tile(a, wg >> 3);
    float* part = reinterpret_cast<float*>(a.epi.cnt);
    f32x8 acc;
    if (a.Kp == 5120)      acc = ks8_slice<5>(a, t, sm, ks, half, lane);
    else if (a.Kp == 4096) acc = ks8_slice<4>(a, t, sm, ks, half, lane);
    else                   acc = ks8_slice<2>(a, t, sm, ks, half, lane);

    // 3. Partials out, one cluster barrier (also a workgroup barrier), then each slice finishes its own rows.
    const int r = lane & 15, h = lane >> 4;
    if (r < t.active) {
        f32x4* p = reinterpret_cast<f32x4*>(part + ks8_part(t.tile, r, ks, half * 16 + h * 8));
        p[0] = f32x4{acc[0], acc[1], acc[2], acc[3]};
        p[1] = f32x4{acc[4], acc[5], acc[6], acc[7]};
    }
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "cluster");
    __builtin_amdgcn_s_cluster_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "cluster");
    const int row = ks8_owner_row(ks, half);
    if (row >= t.active) return;
    const float* q = part + ks8_part(t.tile, row, 0, lane);
    const float v0 = q[0], v1 = q[32], v2 = q[64], v3 = q[96], v4 = q[128], v5 = q[160], v6 = q[192], v7 = q[224];
    finish_row(a, t, row, lane, ((v0 + v1) + (v2 + v3)) + ((v4 + v5) + (v6 + v7)));
}
