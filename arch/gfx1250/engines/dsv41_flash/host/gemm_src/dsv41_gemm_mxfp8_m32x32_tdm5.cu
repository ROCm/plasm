// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// DSv4.1 medium-M (M = 1..96, optimized for M = 17..96) pipelined TDM MXFP8 GEMM for gfx1250.
//
//   y[g][m][n] = sum_k x[g][m][k] * w[g][n][k]    (f32 accumulate, f32/bf16 or fused epi out)
//
// Exact 216-byte dsv41_gemm_kargs ABI:
//   - Native PR #121 planar weight layout wp [G][N/16][Kp/128][4][32][16] (ZERO repack)
//   - Native PR #121 compact weight scales ws [G][N/32][Kp/32] (16 B load pipelined 1 K-tile
//     ahead via sequential pointer -> zero loadcnt stalls, zero negative scale_offset,
//     zero drain xcnt waits; ZERO ws_n32k4 expansion, ZERO loader change)
//   - Native PR #121 row-major activation scales xs [G][M][ldx/32] (1x ds_load_b128 per K=512)
//   - 4 waves (128 threads/WG), 2M x 2N decomposition (each wave computes one 16x16 WMMA tile),
//     M_TILE = 32, N_TILE = 32 (N % 32 == 0), K_TILE = 512 (Kp >= (NUM_BUFS-1)*512 && Kp % 512 == 0),
//     NUM_BUFS in {4, 5} (5 -> 168,960 B LDS, 1 WG/CU; 4 -> 135,168 B LDS, up to 2 WG/CU),
//     3 parallel TDM producer waves (wave 0=A, 1=B, 2=xs) -> per-wave tensorcnt <= NUM_BUFS-1.
//   - Supports EPI_NONE (direct coalesced f32 or branchless RNE bf16 store) AND
//     EPI_MXFP8 (batched 8-row LDS load + register quantize + single q32 store block + single
//     8-lane qs byte store) / EPI_QROPE / EPI_PUSH via 4 KiB XOR-swizzled LDS transpose aliased
//     inside the TDM buffer union (never touches a.y on fused epilogues).

#include <stdint.h>
#include "dsv41_gemm_epi.h"

#ifndef TDM_NUM_BUFS
#define TDM_NUM_BUFS 5
#endif

typedef int      i32x16 __attribute__((ext_vector_type(16)));
typedef int      i32x8  __attribute__((ext_vector_type(8)));
typedef int      i32x4  __attribute__((ext_vector_type(4)));
typedef float    f32x8  __attribute__((ext_vector_type(8)));
typedef float    f32x4  __attribute__((ext_vector_type(4)));
typedef uint32_t u32x4  __attribute__((ext_vector_type(4)));

struct dsv41_gemm_kargs {
    const uint8_t* x;     // [G][M][Kp] (token-major with ldx)
    const uint8_t* xs;    // [G][M][ldx/32] (row-major e8m0)
    const uint8_t* wp;    // [G][N/16][Kp/128][4][32][16] (planar fp8)
    const uint8_t* ws;    // [G][N/32][Kp/32] (compact e8m0)
    void*          y;     // [G][M][N] (f32 or bf16; unused when epi.mode != EPI_NONE)
    int32_t M, N, Kp, ldy;
    int32_t groups, out_bf16;
    int64_t x_g, xs_g, wp_g, ws_g, y_g;
    int32_t kslices, ldx;
    Dsv41GemmEpi epi;
};
static_assert(sizeof(dsv41_gemm_kargs) == 216, "kernarg layout");

static constexpr int NUM_BUFS      = TDM_NUM_BUFS;
static constexpr int PREFETCH      = NUM_BUFS - 1;          // 4 for NUM_BUFS=5, 3 for NUM_BUFS=4
static constexpr int A_ROW_STRIDE  = 528;                   // 512 B + 16 B hardware TDM pad -> 0 bank conflicts
static constexpr int A_SLOT_BYTES  = 32 * A_ROW_STRIDE;     // 16,896 B
static constexpr int B_SLOT_BYTES  = 2 * 8192;              // 16,384 B
static constexpr int XS_SLOT_BYTES = 32 * 16;               //    512 B
static_assert(NUM_BUFS == 4 || NUM_BUFS == 5, "NUM_BUFS must be 4 or 5");

struct TdmSmem {
    union {
        struct {
            uint8_t a[NUM_BUFS][32][A_ROW_STRIDE];
            uint8_t b[NUM_BUFS][2][8192];
            uint8_t xs[NUM_BUFS][32][16];
        } pipe;
        float ep[32][32];  // 4,096 B aliased after K-loop for fused epilogues
    };
};
static_assert(sizeof(TdmSmem) == NUM_BUFS * (A_SLOT_BYTES + B_SLOT_BYTES + XS_SLOT_BYTES), "unexpected LDS size");

__device__ void llvm_s_wait_tensorcnt(short cnt) __asm("llvm.amdgcn.s.wait.tensorcnt");

static __device__ __attribute__((always_inline)) uint32_t u32_uniform(uint32_t v) {
    return __builtin_amdgcn_readfirstlane(v);
}

static __device__ __attribute__((always_inline)) uint64_t u64_uniform(uint64_t v) {
    uint32_t lo = __builtin_amdgcn_readfirstlane((uint32_t)v);
    uint32_t hi = __builtin_amdgcn_readfirstlane((uint32_t)(v >> 32));
    return ((uint64_t)hi << 32) | (uint64_t)lo;
}

static __device__ __attribute__((always_inline)) uint32_t sat_sub_u32(uint32_t a, uint32_t b) {
    return (a > b) ? (a - b) : 0u;
}

// Issue a 2D gfx1250 TDM async load of uint8 elements (data_size = 0) into LDS.
// PadEn=1 encodes interval=512 B (enc=6) and amount=16 B (enc=3).
template<bool Pad512x16>
static __device__ __attribute__((always_inline)) void tdm_load_2d_u8(
    uint32_t lds_addr, uint64_t global_addr,
    uint32_t dim0, uint32_t dim1,
    uint32_t tile0, uint32_t tile1,
    uint64_t stride0) {
    const uint32_t lds_u = u32_uniform(lds_addr);
    const uint64_t glb_u = u64_uniform(global_addr);
    const uint32_t d0    = u32_uniform(dim0);
    const uint32_t d1    = u32_uniform(dim1);
    const uint64_t st0   = u64_uniform(stride0);

    constexpr uint32_t g1_0 = Pad512x16
        ? ((1u << 20) | (6u << 22) | (3u << 25))
        : 0u;

    i32x4 g0 = {
        (int)1u,
        (int)lds_u,
        (int)(uint32_t)glb_u,
        (int)((2u << 30) | (uint32_t)((glb_u >> 32) & 0x01FFFFFFu))
    };
    i32x8 g1 = {
        (int)g1_0,
        (int)(d0 << 16),
        (int)((d0 >> 16) | (d1 << 16)),
        (int)((d1 >> 16) | ((tile0 & 0xFFFFu) << 16)),
        (int)(tile1 & 0xFFFFu),
        (int)(uint32_t)st0,
        (int)(uint32_t)((st0 >> 32) & 0xFFFFu),
        0
    };
    i32x4 z4 = {0, 0, 0, 0};
    i32x8 z8 = {0, 0, 0, 0, 0, 0, 0, 0};
    __builtin_amdgcn_tensor_load_to_lds(g0, g1, z4, z4, z8, 0);
}

static __device__ __attribute__((always_inline)) uint16_t f2bf_rne(float f) {
    uint32_t u = __builtin_bit_cast(uint32_t, f);
    u += 0x7FFFu + ((u >> 16) & 1u);
    return (uint16_t)(u >> 16);
}

static __device__ __attribute__((always_inline)) void wg_barrier() {
    __builtin_amdgcn_s_barrier_signal(-1);
    __builtin_amdgcn_s_barrier_wait(-1);
}

template<int Mask>
static __device__ __attribute__((always_inline)) uint32_t wave_xor_u32(uint32_t v) {
    if constexpr (Mask == 1)  return __builtin_amdgcn_update_dpp(v, v, 0x161, 0xf, 0xf, false);
    if constexpr (Mask == 2)  return __builtin_amdgcn_update_dpp(v, v, 0x162, 0xf, 0xf, false);
    if constexpr (Mask == 4)  return __builtin_amdgcn_update_dpp(v, v, 0x164, 0xf, 0xf, false);
    if constexpr (Mask == 8)  return __builtin_amdgcn_update_dpp(v, v, 0x168, 0xf, 0xf, false);
    if constexpr (Mask == 16) return __builtin_amdgcn_permlane_xor(v, 16u, 32u);
}

template<int Mask>
static __device__ __attribute__((always_inline)) float wave_xor_f32(float v) {
    return epi_float(wave_xor_u32<Mask>(epi_bits(v)));
}

// Compute MXFP8 (q32 for lanes (lane&3)==0, uniform scale byte e) for one 32-col row in registers.
static __device__ __attribute__((always_inline)) void quant_mxfp8_row_32lanes(
    float val, uint32_t& q32_out, uint32_t& e_out) {
    EPI_NO_CONTRACT
    const float v = epi_bfr(val);
    float amax = fabsf(v);
    amax = fmaxf(amax, wave_xor_f32<1>(amax));
    amax = fmaxf(amax, wave_xor_f32<2>(amax));
    amax = fmaxf(amax, wave_xor_f32<4>(amax));
    amax = fmaxf(amax, wave_xor_f32<8>(amax));
    amax = fmaxf(amax, wave_xor_f32<16>(amax));

    const float    s    = fmaxf(amax, 1e-4f) * (1.f / 448.f);
    const uint32_t bits = epi_bits(s);
    const uint32_t e    = ((bits >> 23) & 0xffu) + ((bits & 0x7fffffu) != 0u ? 1u : 0u);
    const float    inv  = epi_float((254u - e) << 23);

    const float    f0   = fminf(fmaxf(v * inv, -448.0f), 448.0f);
    const float    f1   = wave_xor_f32<1>(f0);
    const uint32_t q16  = (uint32_t)__builtin_amdgcn_cvt_pk_fp8_f32(f0, f1, 0u, false) & 0xffffu;
    const uint32_t q16p = wave_xor_u32<2>(q16);
    q32_out = q16 | (q16p << 16);
    e_out   = e;
}

static __device__ __attribute__((always_inline)) void epi_row_32lanes_general(
    const dsv41_gemm_kargs& a, float val, int g, int n0, int m, int lane) {
    EPI_NO_CONTRACT
    const long long gc_blk = (long long)g * a.N + n0;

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

    float v = epi_bfr(val);
    const int b = ((int)gc_blk & 511) >> 5;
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

    uint32_t q32, e;
    quant_mxfp8_row_32lanes(v, q32, e);
    if ((lane & 3) == 0) {
        *reinterpret_cast<uint32_t*>(a.epi.q + (long long)m * a.epi.q_ld + gc_blk + lane) = q32;
    }
    if (lane == 0) {
        a.epi.qs[(long long)m * a.epi.qs_ld + (gc_blk >> 5)] = (uint8_t)e;
    }
}

static __device__ __attribute__((always_inline)) void load_ab_ks(
    const uint8_t* a_row_base, const uint8_t* b_sub_base, int ks,
    i32x16& ax, i32x16& bx) {
    const uint8_t* ap = a_row_base + (ks << 7);
    const i32x4 a0 = *reinterpret_cast<const i32x4*>(ap + 0);
    const i32x4 a1 = *reinterpret_cast<const i32x4*>(ap + 32);
    const i32x4 a2 = *reinterpret_cast<const i32x4*>(ap + 64);
    const i32x4 a3 = *reinterpret_cast<const i32x4*>(ap + 96);
    ax = {a0[0], a0[1], a0[2], a0[3], a1[0], a1[1], a1[2], a1[3],
          a2[0], a2[1], a2[2], a2[3], a3[0], a3[1], a3[2], a3[3]};

    const i32x4* bp = reinterpret_cast<const i32x4*>(b_sub_base + (ks << 11));
    const i32x4 b0 = bp[0], b1 = bp[32], b2 = bp[64], b3 = bp[96];
    bx = {b0[0], b0[1], b0[2], b0[3], b1[0], b1[1], b1[2], b1[3],
          b2[0], b2[1], b2[2], b2[3], b3[0], b3[1], b3[2], b3[3]};
}

static __device__ __attribute__((always_inline)) void compute_k512_tile(
    const TdmSmem& sm, int slot, int wave_m, int wave_n, int lane,
    const i32x4& sw4, f32x8& acc) {
    const int r = lane & 15;
    const int h = lane >> 4;
    const int row_a = (wave_m << 4) + r;

    const uint8_t* a_row_base  = &sm.pipe.a[slot][row_a][h << 4];
    const uint8_t* xs_row_base = &sm.pipe.xs[slot][row_a][0];
    const uint8_t* b_sub_base  = &sm.pipe.b[slot][wave_n][0] + (lane << 4);

    // Pin all 4 weight scales in VGPRs ONCE upfront (zero scheduling barrier between ks=0..3,
    // zero "memory" clobber so ws global_load_b128 stays pipelined 1 K-tile ahead).
    int sw0 = sw4[0], sw1 = sw4[1], sw2 = sw4[2], sw3 = sw4[3];
    asm volatile("" : "+v"(sw0), "+v"(sw1), "+v"(sw2), "+v"(sw3));

    // Single 16 B DS load fetches all 4 activation scales for ks=0..3 upfront.
    const i32x4 sx4 = *reinterpret_cast<const i32x4*>(xs_row_base);

    // 2-slot VGPR ping-pong: issue ks+1 DS loads BEFORE ks WMMA so LDS latency overlaps WMMA.
    i32x16 ax0, bx0, ax1, bx1;
    load_ab_ks(a_row_base, b_sub_base, 0, ax0, bx0);
    load_ab_ks(a_row_base, b_sub_base, 1, ax1, bx1);
    acc = __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(
        0, bx0, 0, ax0, (short)0, acc, 0, 0, sw0, 0, 0, sx4[0], false, false);

    load_ab_ks(a_row_base, b_sub_base, 2, ax0, bx0);
    acc = __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(
        0, bx1, 0, ax1, (short)0, acc, 0, 0, sw1, 0, 0, sx4[1], false, false);

    load_ab_ks(a_row_base, b_sub_base, 3, ax1, bx1);
    acc = __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(
        0, bx0, 0, ax0, (short)0, acc, 0, 0, sw2, 0, 0, sx4[2], false, false);

    acc = __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(
        0, bx1, 0, ax1, (short)0, acc, 0, 0, sw3, 0, 0, sx4[3], false, false);
}

#if TDM_NUM_BUFS == 5
#define TDM_KERNEL_NAME dsv41_gemm_mxfp8_m32x32_tdm5
#define TDM_WAVES_MAX   1
#else
#define TDM_KERNEL_NAME dsv41_gemm_mxfp8_m32x32_tdm4
#define TDM_WAVES_MAX   2
#endif

extern "C" __global__ __attribute__((amdgpu_flat_work_group_size(128, 128), amdgpu_waves_per_eu(1, TDM_WAVES_MAX)))
void TDM_KERNEL_NAME(dsv41_gemm_kargs a) {
    __shared__ TdmSmem sm;

    const int tid    = __builtin_amdgcn_workitem_id_x();
    const int lane   = tid & 31;
    const int wave   = (int)u32_uniform((uint32_t)(tid >> 5));
    const int wave_m = wave >> 1;
    const int wave_n = wave & 1;

    const int m_blocks = (a.M + 31) >> 5;
    const int wg_per_g = a.N >> 5;
    const int wgid     = __builtin_amdgcn_workgroup_id_x();
    const int nb       = wgid / m_blocks;
    const int m0       = (wgid - nb * m_blocks) << 5;
    const int g        = nb / wg_per_g;
    const int n0       = (nb - g * wg_per_g) << 5;

    const int n_tiles   = a.Kp >> 9;                                // Kp / 512 (>= PREFETCH)
    const uint32_t ldx  = (uint32_t)(a.ldx ? a.ldx : a.Kp);
    const uint32_t ldxs = ldx >> 5;
    const uint32_t kb   = (uint32_t)(a.Kp >> 5);
    const uint32_t rows_left = sat_sub_u32((uint32_t)a.M, (uint32_t)m0);

    // Base pointers for this (g, m0, n0) output tile
    const uint64_t a_base_g  = (uint64_t)(uintptr_t)(a.x  + (long long)g * a.x_g  + (long long)m0 * ldx);
    const uint64_t xs_base_g = (uint64_t)(uintptr_t)(a.xs + (long long)g * a.xs_g + (long long)m0 * ldxs);
    const uint64_t b_stride  = (uint64_t)(uint32_t)a.Kp * 16ull;
    const uint64_t b_base_g  = (uint64_t)(uintptr_t)(a.wp + (long long)g * a.wp_g)
                             + (uint64_t)(uint32_t)(n0 >> 4) * b_stride;
    const i32x4* __restrict__ ws_p = reinterpret_cast<const i32x4*>(
                                   a.ws + (long long)g * a.ws_g + (long long)(n0 >> 5) * kb);

    const uint32_t lds_a0  = (uint32_t)(uintptr_t)&sm.pipe.a[0][0][0];
    const uint32_t lds_b0  = (uint32_t)(uintptr_t)&sm.pipe.b[0][0][0];
    const uint32_t lds_xs0 = (uint32_t)(uintptr_t)&sm.pipe.xs[0][0][0];

    auto issue_stage = [&](int tile_k, int slot) __attribute__((always_inline)) {
        if (wave == 0) {
            const uint32_t k_off = (uint32_t)tile_k << 9;
            tdm_load_2d_u8<true>(
                lds_a0 + (uint32_t)slot * A_SLOT_BYTES,
                a_base_g + k_off,
                sat_sub_u32((uint32_t)a.Kp, k_off), rows_left,
                512u, 32u,
                (uint64_t)ldx);
        } else if (wave == 1) {
            const uint32_t b_off = (uint32_t)tile_k << 13;
            tdm_load_2d_u8<false>(
                lds_b0 + (uint32_t)slot * B_SLOT_BYTES,
                b_base_g + b_off,
                sat_sub_u32((uint32_t)b_stride, b_off), 2u,
                8192u, 2u,
                b_stride);
        } else if (wave == 2) {
            const uint32_t xs_off = (uint32_t)tile_k << 4;
            tdm_load_2d_u8<false>(
                lds_xs0 + (uint32_t)slot * XS_SLOT_BYTES,
                xs_base_g + xs_off,
                sat_sub_u32(kb, xs_off), rows_left,
                16u, 32u,
                (uint64_t)ldxs);
        }
    };

    f32x8 acc = {0.f, 0.f, 0.f, 0.f, 0.f, 0.f, 0.f, 0.f};

    // ---- Prologue: issue first PREFETCH K=512 tiles into slots 0..(PREFETCH-1) ----
    issue_stage(0, 0);
    issue_stage(1, 1);
    issue_stage(2, 2);
#if TDM_NUM_BUFS == 5
    issue_stage(3, 3);
#endif
    // Prefetch ws[0] via global_load_b128 BEFORE cold TDM prologue wait -> 0-cycle wait!
    i32x4 sw_cur = *ws_p++;

    if (wave < 3) llvm_s_wait_tensorcnt(PREFETCH - 1);
    wg_barrier();

    // ---- Main pipelined loop: issue TDM(k + PREFETCH) + ws[k + 1] while computing tile k ----
    int s_comp = 0;
    int s_load = PREFETCH;
    const int main_end = n_tiles - PREFETCH;
#pragma nounroll
    for (int k = 0; k < main_end; ++k) {
        issue_stage(k + PREFETCH, s_load);
        const i32x4 sw_next = *ws_p++;
        compute_k512_tile(sm, s_comp, wave_m, wave_n, lane, sw_cur, acc);
        sw_cur = sw_next;
        if (wave < 3) llvm_s_wait_tensorcnt(PREFETCH - 1);
        wg_barrier();
        s_comp = (s_comp == PREFETCH) ? 0 : (s_comp + 1);
        s_load = (s_load == PREFETCH) ? 0 : (s_load + 1);
    }

    // ---- Drain the remaining (PREFETCH - 1) in-flight tiles + compute final tile ----
#if TDM_NUM_BUFS == 5
    {
        const i32x4 sw_next = *ws_p++;
        compute_k512_tile(sm, s_comp, wave_m, wave_n, lane, sw_cur, acc);
        sw_cur = sw_next;
        if (wave < 3) llvm_s_wait_tensorcnt(2);
        wg_barrier();
        s_comp = (s_comp == PREFETCH) ? 0 : (s_comp + 1);
    }
#endif
    {
        const i32x4 sw_next = *ws_p++;
        compute_k512_tile(sm, s_comp, wave_m, wave_n, lane, sw_cur, acc);
        sw_cur = sw_next;
        if (wave < 3) llvm_s_wait_tensorcnt(1);
        wg_barrier();
        s_comp = (s_comp == PREFETCH) ? 0 : (s_comp + 1);
    }
    {
        const i32x4 sw_next = *ws_p++;
        compute_k512_tile(sm, s_comp, wave_m, wave_n, lane, sw_cur, acc);
        sw_cur = sw_next;
        if (wave < 3) llvm_s_wait_tensorcnt(0);
        wg_barrier();
        s_comp = (s_comp == PREFETCH) ? 0 : (s_comp + 1);
    }
    compute_k512_tile(sm, s_comp, wave_m, wave_n, lane, sw_cur, acc);

    // ---- Epilogue ----
    const int r = lane & 15;
    const int h = lane >> 4;
    if (a.epi.mode == EPI_NONE) {
        const int row = m0 + (wave_m << 4) + r;
        const int col = n0 + (wave_n << 4) + (h << 3);
        if (row < a.M) {
            const long long off = (long long)g * a.y_g + (long long)row * a.ldy + col;
            if (a.out_bf16) {
                const uint32_t p0 = (uint32_t)f2bf_rne(acc[0]) | ((uint32_t)f2bf_rne(acc[1]) << 16);
                const uint32_t p1 = (uint32_t)f2bf_rne(acc[2]) | ((uint32_t)f2bf_rne(acc[3]) << 16);
                const uint32_t p2 = (uint32_t)f2bf_rne(acc[4]) | ((uint32_t)f2bf_rne(acc[5]) << 16);
                const uint32_t p3 = (uint32_t)f2bf_rne(acc[6]) | ((uint32_t)f2bf_rne(acc[7]) << 16);
                *reinterpret_cast<u32x4*>(static_cast<uint16_t*>(a.y) + off) = u32x4{p0, p1, p2, p3};
            } else {
                float* yp = static_cast<float*>(a.y) + off;
                *reinterpret_cast<f32x4*>(yp + 0) = f32x4{acc[0], acc[1], acc[2], acc[3]};
                *reinterpret_cast<f32x4*>(yp + 4) = f32x4{acc[4], acc[5], acc[6], acc[7]};
            }
        }
        return;
    }

    // Fused epilogue (EPI_MXFP8 / EPI_QROPE / EPI_PUSH): transpose 32x32 tile via aliased sm.ep.
    wg_barrier();
    const int lr  = (wave_m << 4) + r;
    const int lc0 = (wave_n << 4) + (h << 3);
    const int swz = (lr & 7) << 2;
    *reinterpret_cast<f32x4*>(&sm.ep[lr][(lc0 + 0) ^ swz]) = f32x4{acc[0], acc[1], acc[2], acc[3]};
    *reinterpret_cast<f32x4*>(&sm.ep[lr][(lc0 + 4) ^ swz]) = f32x4{acc[4], acc[5], acc[6], acc[7]};
    wg_barrier();

    const int r_base = wave << 3;
    if (m0 + r_base >= a.M) return;

    // Batch all 8 ds_load_b32 upfront -> single s_wait_dscnt 0x0 instead of 8!
    float vals[8];
#pragma unroll
    for (int i = 0; i < 8; ++i) {
        vals[i] = sm.ep[r_base + i][lane ^ ((i & 7) << 2)];
    }

    if (a.epi.mode == EPI_MXFP8) {
        // Compute all 8 rows' MXFP8 quant in registers (full 32-lane EXEC, zero store waits)
        uint32_t q32[8];
        uint32_t e[8];
#pragma unroll
        for (int i = 0; i < 8; ++i) {
            quant_mxfp8_row_32lanes(vals[i], q32[i], e[i]);
        }

        const long long gc_blk = (long long)g * a.N + n0;
        const long long m_base = (long long)(m0 + r_base);

        // Single diverged EXEC block for all q32 stores (1 s_wait_xcnt instead of 8!)
        if ((lane & 3) == 0) {
            uint8_t* qp = a.epi.q + m_base * a.epi.q_ld + gc_blk + lane;
            const long long q_ld = (long long)a.epi.q_ld;
            if (m0 + r_base + 8 <= a.M) {
#pragma unroll
                for (int i = 0; i < 8; ++i) {
                    *reinterpret_cast<uint32_t*>(qp + (long long)i * q_ld) = q32[i];
                }
            } else {
#pragma unroll
                for (int i = 0; i < 8; ++i) {
                    if (m0 + r_base + i < a.M) {
                        *reinterpret_cast<uint32_t*>(qp + (long long)i * q_ld) = q32[i];
                    }
                }
            }
        }

        // Pack all 8 uniform scale bytes and emit ONE global_store_b8 across lanes 0..7!
        const uint32_t e03 = (e[0] & 0xFFu) | ((e[1] & 0xFFu) << 8)
                           | ((e[2] & 0xFFu) << 16) | ((e[3] & 0xFFu) << 24);
        const uint32_t e47 = (e[4] & 0xFFu) | ((e[5] & 0xFFu) << 8)
                           | ((e[6] & 0xFFu) << 16) | ((e[7] & 0xFFu) << 24);
        if (lane < 8 && (m0 + r_base + lane) < a.M) {
            const uint32_t word = (lane < 4) ? e03 : e47;
            const uint8_t  my_e = (uint8_t)((word >> ((lane & 3) << 3)) & 0xFFu);
            a.epi.qs[(m_base + lane) * a.epi.qs_ld + (gc_blk >> 5)] = my_e;
        }
        return;
    }

    // EPI_QROPE / EPI_PUSH fallback path
#pragma nounroll
    for (int i = 0; i < 8; ++i) {
        const int m = m0 + r_base + i;
        if (m < a.M) {
            epi_row_32lanes_general(a, vals[i], g, n0, m, lane);
        }
    }
}
