// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// DeepSeek-V4.1-Flash M<=16 8-Wave Split-K8 Wide-N (bn=96 routed / bn=32 shared) MoE GU Kernel (gfx1250)
//
// Exact 160-byte Dsv41MoeGuSharedArgs ABI:
//   - 16xK128 tiled routed W1/W3 (gu_pack_tp4, W13_TILE layout), bn=96 (3 x 32-col MXFP8 blocks / WG)
//   - Row-major FP8 + 32x32 UE8M0 shared expert W1/W3 (sh_M > 0, scheduled first), bn=32 (18 WGs / chunk)
//   - block = 256 (8 Wave32s, k = wave + 8*step -> 5 K-steps for H=5120)
//   - Grid = n_sh * (I_local / 32) + max_tasks * ceil((I_local / 32) / 3)
//     For M=6 (E=384, k=6, I_local=576): 18 shared + 36*6 routed = 234 WGs <= 256 CUs (1 WG/CU, 0 2nd wave!)
//     For M=5 (E=128, k=3, I_local=576): 18 shared + 15*6 routed = 108 WGs <= 256 CUs!
//   - Single LDS barrier (98,304 B XOR-swizzled s_red[3][2][8][16][32], 0 bank conflicts) + wave-parallel epilogue.

#include <hip/hip_runtime.h>
#include <stdint.h>

#pragma STDC FP_CONTRACT OFF

typedef int   i32x16 __attribute__((ext_vector_type(16)));
typedef int   i32x4  __attribute__((ext_vector_type(4)));
typedef float f32x8  __attribute__((ext_vector_type(8)));
typedef float f32x4  __attribute__((ext_vector_type(4)));

struct MoeTask {
    uint32_t expert_id;
    uint32_t n_toks;
    uint32_t slot_id;
    uint32_t flags;
    uint32_t tok_indices[16];
    float    tok_weights[16];
    uint32_t pick_indices[16];
};
static_assert(sizeof(MoeTask) == 208, "MoeTask size");

struct MoeGuArgs {
    const uint8_t*  x_fp8;
    const uint8_t*  x_scale;
    const uint8_t*  w1_fp4;
    const uint8_t*  w1_scale;
    const uint8_t*  w3_fp4;
    const uint8_t*  w3_scale;
    const MoeTask*  task_list;
    uint8_t*        out_mid_fp8;
    uint8_t*        out_mid_scale;
    uint32_t        n_tasks;
    uint32_t        H;
    uint32_t        I_local;
    uint32_t        mid_k_stride;
    uint32_t        mid_s_stride;
    uint32_t        exp_w_stride;
    uint32_t        exp_s_stride;
    uint32_t        flags;
    const uint32_t* n_tasks_ptr;
};
static_assert(sizeof(MoeGuArgs) == 112, "MoeGuArgs size");

struct MoeGuSharedArgs {
    MoeGuArgs      base;
    const uint8_t* sh_w1_ptr;
    const uint8_t* sh_w1s_ptr;
    const uint8_t* sh_w3_ptr;
    const uint8_t* sh_w3s_ptr;
    uint32_t       sh_M;
    uint32_t       _sh_pad[3];
};
static_assert(sizeof(MoeGuSharedArgs) == 160, "MoeGuSharedArgs size");

static constexpr uint32_t TASKS_OVERFLOW  = 0xFFFFFFFFu;
static constexpr uint32_t FLAG_PAD_K640   = 1u;
static constexpr uint32_t WMMA_SCALE_PERM = 0x03010200u;

static __device__ inline __attribute__((always_inline)) uint32_t f32_bits(float v) {
    return __builtin_bit_cast(uint32_t, v);
}

static __device__ inline __attribute__((always_inline)) float bits_f32(uint32_t u) {
    return __builtin_bit_cast(float, u);
}

static __device__ inline __attribute__((always_inline)) void lds_barrier() {
    asm volatile("s_wait_dscnt 0\n\ts_barrier_signal -1\n\ts_barrier_wait -1" ::: "memory");
}

template<int Mask>
static __device__ inline __attribute__((always_inline)) uint32_t wave_xor_u32(uint32_t u) {
    if constexpr (Mask < 16) {
        return (uint32_t)__builtin_amdgcn_mov_dpp((int)u, 0x160 + Mask, 15, 15, false);
    } else {
        return (uint32_t)__builtin_amdgcn_permlane_xor((int)u, 16, 32);
    }
}

template<int Mask>
static __device__ inline __attribute__((always_inline)) float wave_xor_f32(float v) {
    return bits_f32(wave_xor_u32<Mask>(f32_bits(v)));
}

static __device__ inline __attribute__((always_inline)) int perm_scale_vgpr(uint32_t s) {
    int v = (int)__builtin_amdgcn_perm(s, s, WMMA_SCALE_PERM);
    asm volatile("" : "+v"(v));
    return v;
}

static __device__ inline __attribute__((always_inline)) i32x16 load_x_g0213(const uint8_t* p) {
    const i32x4 a0 = *reinterpret_cast<const i32x4*>(p + 0);
    const i32x4 a1 = *reinterpret_cast<const i32x4*>(p + 64);
    const i32x4 a2 = *reinterpret_cast<const i32x4*>(p + 32);
    const i32x4 a3 = *reinterpret_cast<const i32x4*>(p + 96);
    return i32x16{a0[0], a0[1], a0[2], a0[3], a1[0], a1[1], a1[2], a1[3],
                  a2[0], a2[1], a2[2], a2[3], a3[0], a3[1], a3[2], a3[3]};
}

static __device__ inline __attribute__((always_inline)) i32x16 load_fp8_nt_g0213(const uint8_t* p) {
    const i32x4 a0 = __builtin_nontemporal_load(reinterpret_cast<const i32x4*>(p + 0));
    const i32x4 a1 = __builtin_nontemporal_load(reinterpret_cast<const i32x4*>(p + 64));
    const i32x4 a2 = __builtin_nontemporal_load(reinterpret_cast<const i32x4*>(p + 32));
    const i32x4 a3 = __builtin_nontemporal_load(reinterpret_cast<const i32x4*>(p + 96));
    return i32x16{a0[0], a0[1], a0[2], a0[3], a1[0], a1[1], a1[2], a1[3],
                  a2[0], a2[1], a2[2], a2[3], a3[0], a3[1], a3[2], a3[3]};
}

static __device__ inline __attribute__((always_inline)) i32x16 load_fp4_tile_nt(const uint8_t* p) {
    const i32x4 w0 = __builtin_nontemporal_load(reinterpret_cast<const i32x4*>(p + 0));
    const i32x4 w1 = __builtin_nontemporal_load(reinterpret_cast<const i32x4*>(p + 512));
    return i32x16{w0[0], w0[1], w0[2], w0[3], w1[0], w1[1], w1[2], w1[3],
                  0, 0, 0, 0, 0, 0, 0, 0};
}

static __device__ inline __attribute__((always_inline)) f32x8 wmma_fp4_fp8(
    i32x16 w_fp4, i32x16 x_fp8, f32x8 acc, int sw, int sx) {
    return __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(
        4, w_fp4, 0, x_fp8, (short)0, acc, 0, 0, sw, 0, 0, sx, false, false);
}

static __device__ inline __attribute__((always_inline)) f32x8 wmma_fp8_fp8(
    i32x16 w_fp8, i32x16 x_fp8, f32x8 acc, int sw, int sx) {
    return __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(
        0, w_fp8, 0, x_fp8, (short)0, acc, 0, 0, sw, 0, 0, sx, false, false);
}

static __device__ inline __attribute__((always_inline)) void epilogue_row_32lanes(
    float gate, float up, float w_route,
    uint8_t* out_fp8_row, uint8_t* out_scale_row,
    uint32_t ng, uint32_t I_local, bool do_pad_k640, uint32_t lane) {
    const float gc = fminf(gate, 10.0f);
    const float uc = fmaxf(fminf(up, 10.0f), -10.0f);
    const float neg_log2e = bits_f32(0xBFB8AA3Bu);
    const float exp_ng    = __builtin_amdgcn_exp2f(gc * neg_log2e);
    const float sig       = __builtin_amdgcn_rcpf(1.0f + exp_ng);
    const float y         = (gc * sig) * uc * w_route;

    uint32_t yb = f32_bits(y);
    yb = (yb + 0x7FFFu + ((yb >> 16) & 1u)) & 0xFFFF0000u;
    const float v = bits_f32(yb);

    float amax = fabsf(v);
    amax = fmaxf(amax, wave_xor_f32<1>(amax));
    amax = fmaxf(amax, wave_xor_f32<2>(amax));
    amax = fmaxf(amax, wave_xor_f32<4>(amax));
    amax = fmaxf(amax, wave_xor_f32<8>(amax));
    amax = fmaxf(amax, wave_xor_f32<16>(amax));

    const float    s_val = fmaxf(amax, bits_f32(0x38D1B717u)) * bits_f32(0x3B124925u);
    const uint32_t sbits = f32_bits(s_val);
    uint32_t       code  = ((sbits >> 23) & 0xFFu) + ((sbits & 0x7FFFFFu) != 0u ? 1u : 0u);
    if (code < 1u)   code = 1u;
    if (code > 254u) code = 254u;
    const float inv_scale = bits_f32((254u - code) << 23);

    const float    f0   = fminf(fmaxf(v * inv_scale, -448.0f), 448.0f);
    const float    f1   = wave_xor_f32<1>(f0);
    const uint32_t q16  = (uint32_t)__builtin_amdgcn_cvt_pk_fp8_f32(f0, f1, 0u, false) & 0xFFFFu;
    const uint32_t q16p = wave_xor_u32<2>(q16);
    const uint32_t q32  = q16 | (q16p << 16);

    if ((lane & 3u) == 0u) {
        *reinterpret_cast<uint32_t*>(out_fp8_row + (ng << 5) + lane) = q32;
    }
    if (lane == 0u) {
        out_scale_row[ng] = (uint8_t)code;
    }
    if (do_pad_k640) {
        if (lane < 16u) {
            *reinterpret_cast<uint32_t*>(out_fp8_row + I_local + (lane << 2)) = 0u;
        }
        if (lane == 0u) {
            *reinterpret_cast<uint16_t*>(out_scale_row + ng + 1u) = 0x7F7Fu;
        }
    }
}

static __device__ inline __attribute__((always_inline)) void dump_ng_to_lds(
    float (*s_b)[8][16][32], uint32_t wave, uint32_t lane_row, uint32_t h_col, uint32_t wr_swz,
    f32x8 g0, f32x8 g1, f32x8 u0, f32x8 u1) {
    *reinterpret_cast<f32x4*>(&s_b[0][wave][lane_row][(h_col + 0u)  ^ wr_swz]) = f32x4{g0[0], g0[1], g0[2], g0[3]};
    *reinterpret_cast<f32x4*>(&s_b[0][wave][lane_row][(h_col + 4u)  ^ wr_swz]) = f32x4{g0[4], g0[5], g0[6], g0[7]};
    *reinterpret_cast<f32x4*>(&s_b[0][wave][lane_row][(h_col + 16u) ^ wr_swz]) = f32x4{g1[0], g1[1], g1[2], g1[3]};
    *reinterpret_cast<f32x4*>(&s_b[0][wave][lane_row][(h_col + 20u) ^ wr_swz]) = f32x4{g1[4], g1[5], g1[6], g1[7]};

    *reinterpret_cast<f32x4*>(&s_b[1][wave][lane_row][(h_col + 0u)  ^ wr_swz]) = f32x4{u0[0], u0[1], u0[2], u0[3]};
    *reinterpret_cast<f32x4*>(&s_b[1][wave][lane_row][(h_col + 4u)  ^ wr_swz]) = f32x4{u0[4], u0[5], u0[6], u0[7]};
    *reinterpret_cast<f32x4*>(&s_b[1][wave][lane_row][(h_col + 16u) ^ wr_swz]) = f32x4{u1[0], u1[1], u1[2], u1[3]};
    *reinterpret_cast<f32x4*>(&s_b[1][wave][lane_row][(h_col + 20u) ^ wr_swz]) = f32x4{u1[4], u1[5], u1[6], u1[7]};
}

extern "C" __global__ __launch_bounds__(256, 1)
void dsv41_moe_gu_m16_bn96_k8(MoeGuSharedArgs a) {
    // 3 N-blocks x 2 (Gate,Up) x 8 K-waves x 16 rows x 32 cols f32 = 98,304 B (96 KiB)
    __shared__ float s_red[3][2][8][16][32];

    // Resolve active routed task count (uniform across CTA)
    uint32_t eff_n_tasks = a.base.n_tasks;
    if (a.base.n_tasks_ptr != nullptr) {
        eff_n_tasks = __builtin_amdgcn_readfirstlane(
            __hip_atomic_load(a.base.n_tasks_ptr, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT));
    }
    if (eff_n_tasks == 0u || eff_n_tasks == TASKS_OVERFLOW) return;

    const uint32_t n_ngroups = a.base.I_local >> 5;
    if (n_ngroups == 0u) return;

    const uint32_t n_sh   = (a.sh_M + 15u) >> 4;
    const uint32_t sh_wgs = n_sh * n_ngroups;
    const uint32_t n_rblk = (n_ngroups + 2u) / 3u;   // 6 for I_local=576
    const uint32_t cta    = blockIdx.x;

    const uint32_t tid       = threadIdx.x;
    const uint32_t lane      = tid & 31u;
    const uint32_t wave      = __builtin_amdgcn_readfirstlane(tid >> 5);   // 0..7
    const uint32_t lane_row  = lane & 15u;                                 // 0..15
    const uint32_t lane_half = lane >> 4;                                  // 0..1

    const uint32_t H          = a.base.H;
    const uint32_t H_half     = H >> 1;
    const uint32_t H_sc       = H >> 5;
    const uint32_t n_ktiles   = H >> 7;
    const uint32_t mid_k_str  = a.base.mid_k_stride;
    const uint32_t mid_s_str  = a.base.mid_s_stride;
    const bool     pad_flag   = (a.base.flags & FLAG_PAD_K640) != 0u;

    const uint32_t wr_swz     = (lane_row & 7u) << 2;
    const uint32_t h_col      = lane_half << 3;
    const uint32_t x_half_off = lane_half << 4;

    if (cta < sh_wgs) {
        // =====================================================================
        // SHARED FP8 EXPERT PATH: bn=32 (18 dedicated CUs for M<=16), 8-wave K8
        // 2-stage software-pipelined K-loop (5 steps for H=5120)
        // =====================================================================
        uint32_t sh_c, ng;
        if (n_ngroups == 18u) {
            sh_c = (uint32_t)(((uint64_t)cta * 0xE38E38E4ull) >> 36);
            ng   = cta - sh_c * 18u;
        } else {
            sh_c = cta / n_ngroups;
            ng   = cta - sh_c * n_ngroups;
        }

        const uint32_t tok_base = sh_c << 4;
        const uint32_t rem      = a.sh_M - tok_base;
        const uint32_t n_toks   = (rem < 16u) ? rem : 16u;
        const uint32_t slot_id  = eff_n_tasks + sh_c;

        const uint32_t tok_idx = (lane_row < n_toks) ? (tok_base + lane_row) : tok_base;
        const uint32_t x_off   = tok_idx * H + x_half_off;
        const uint32_t xs_off  = tok_idx * H_sc;
        const uint32_t sh_off  = lane_row * H + x_half_off;

        const uint8_t* xp   = a.base.x_fp8   + (uint64_t)wave * 128u;
        const uint8_t* xsp  = a.base.x_scale + (uint64_t)wave * 4u;

        const uint64_t row_off = (uint64_t)(ng << 5) * H;
        const uint64_t sub1_sh = (uint64_t)H << 4;
        const uint8_t* w1_0 = a.sh_w1_ptr + row_off + (uint64_t)wave * 128u;
        const uint8_t* w3_0 = a.sh_w3_ptr + row_off + (uint64_t)wave * 128u;
        const uint8_t* w1_1 = w1_0 + sub1_sh;
        const uint8_t* w3_1 = w3_0 + sub1_sh;

        const uint8_t* w1sp = a.sh_w1s_ptr + (uint64_t)ng * H_sc + (uint64_t)wave * 4u;
        const uint8_t* w3sp = a.sh_w3s_ptr + (uint64_t)ng * H_sc + (uint64_t)wave * 4u;

        f32x8 acc_g0 = f32x8{0,0,0,0,0,0,0,0};
        f32x8 acc_g1 = f32x8{0,0,0,0,0,0,0,0};
        f32x8 acc_u0 = f32x8{0,0,0,0,0,0,0,0};
        f32x8 acc_u1 = f32x8{0,0,0,0,0,0,0,0};

        if (wave < n_ktiles) {
            // Prologue: issue first K-step loads
            i32x16   ax   = load_x_g0213(xp + x_off);
            uint32_t sxr  = *reinterpret_cast<const uint32_t*>(xsp + xs_off);
            uint32_t sw1r = *reinterpret_cast<const uint32_t*>(w1sp);
            uint32_t sw3r = *reinterpret_cast<const uint32_t*>(w3sp);
            i32x16   bw10 = load_fp8_nt_g0213(w1_0 + sh_off);
            i32x16   bw30 = load_fp8_nt_g0213(w3_0 + sh_off);
            asm volatile("" ::: "memory");
            i32x16   bw11 = load_fp8_nt_g0213(w1_1 + sh_off);
            i32x16   bw31 = load_fp8_nt_g0213(w3_1 + sh_off);

#pragma nounroll
            for (uint32_t k = wave; k + 8u < n_ktiles; k += 8u) {
                const int sx  = perm_scale_vgpr(sxr);
                const int sw1 = perm_scale_vgpr(sw1r);
                const int sw3 = perm_scale_vgpr(sw3r);

                acc_g0 = wmma_fp8_fp8(bw10, ax, acc_g0, sw1, sx);
                acc_u0 = wmma_fp8_fp8(bw30, ax, acc_u0, sw3, sx);

                w1_0 += 1024u; w3_0 += 1024u;
                w1sp += 32u;   w3sp += 32u;
                i32x16   bw10_n = load_fp8_nt_g0213(w1_0 + sh_off);
                i32x16   bw30_n = load_fp8_nt_g0213(w3_0 + sh_off);
                uint32_t sw1r_n = *reinterpret_cast<const uint32_t*>(w1sp);
                uint32_t sw3r_n = *reinterpret_cast<const uint32_t*>(w3sp);
                asm volatile("" ::: "memory");

                acc_g1 = wmma_fp8_fp8(bw11, ax, acc_g1, sw1, sx);
                acc_u1 = wmma_fp8_fp8(bw31, ax, acc_u1, sw3, sx);

                xp   += 1024u; xsp  += 32u;
                w1_1 += 1024u; w3_1 += 1024u;
                ax   = load_x_g0213(xp + x_off);
                sxr  = *reinterpret_cast<const uint32_t*>(xsp + xs_off);
                asm volatile("" ::: "memory");
                bw11 = load_fp8_nt_g0213(w1_1 + sh_off);
                bw31 = load_fp8_nt_g0213(w3_1 + sh_off);

                bw10 = bw10_n; bw30 = bw30_n;
                sw1r = sw1r_n; sw3r = sw3r_n;
            }

            const int sx  = perm_scale_vgpr(sxr);
            const int sw1 = perm_scale_vgpr(sw1r);
            const int sw3 = perm_scale_vgpr(sw3r);
            acc_g0 = wmma_fp8_fp8(bw10, ax, acc_g0, sw1, sx);
            acc_u0 = wmma_fp8_fp8(bw30, ax, acc_u0, sw3, sx);
            acc_g1 = wmma_fp8_fp8(bw11, ax, acc_g1, sw1, sx);
            acc_u1 = wmma_fp8_fp8(bw31, ax, acc_u1, sw3, sx);
        }

        dump_ng_to_lds(s_red[0], wave, lane_row, h_col, wr_swz, acc_g0, acc_g1, acc_u0, acc_u1);
        lds_barrier();

        // Wave-parallel epilogue: wave owns rows r = wave, wave+8 (for M<=8, single pass!)
        const bool do_pad = pad_flag && (ng == n_ngroups - 1u);
        const uint64_t slot_row0 = (uint64_t)slot_id << 4;
        for (uint32_t r = wave; r < n_toks; r += 8u) {
            const uint32_t swz_col = lane ^ ((r & 7u) << 2);
            const float gate = ((s_red[0][0][0][r][swz_col] + s_red[0][0][1][r][swz_col]) +
                                (s_red[0][0][2][r][swz_col] + s_red[0][0][3][r][swz_col])) +
                               ((s_red[0][0][4][r][swz_col] + s_red[0][0][5][r][swz_col]) +
                                (s_red[0][0][6][r][swz_col] + s_red[0][0][7][r][swz_col]));
            const float up   = ((s_red[0][1][0][r][swz_col] + s_red[0][1][1][r][swz_col]) +
                                (s_red[0][1][2][r][swz_col] + s_red[0][1][3][r][swz_col])) +
                               ((s_red[0][1][4][r][swz_col] + s_red[0][1][5][r][swz_col]) +
                                (s_red[0][1][6][r][swz_col] + s_red[0][1][7][r][swz_col]));
            const uint64_t out_row = slot_row0 + r;
            epilogue_row_32lanes(gate, up, 1.0f,
                                 a.base.out_mid_fp8   + out_row * mid_k_str,
                                 a.base.out_mid_scale + out_row * mid_s_str,
                                 ng, a.base.I_local, do_pad, lane);
        }
        return;
    }

    // =========================================================================
    // ROUTED FP4 EXPERT PATH: bn=96 (3 N-groups / WG -> 6 WGs/task), 8-wave K8
    // Loads x_fp8 ONCE per K-step and reuses across all 6 N-tiles (12 WMMAs)!
    // =========================================================================
    const uint32_t r_cta = cta - sh_wgs;
    if (r_cta >= eff_n_tasks * n_rblk) return;

    uint32_t r_idx, blk;
    if (n_rblk == 6u) {
        r_idx = (uint32_t)(((uint64_t)r_cta * 0xAAAAAAABull) >> 34);
        blk   = r_cta - r_idx * 6u;
    } else {
        r_idx = r_cta / n_rblk;
        blk   = r_cta - r_idx * n_rblk;
    }

    const MoeTask* t_ptr     = a.base.task_list + r_idx;
    const uint32_t expert_id = __builtin_amdgcn_readfirstlane(t_ptr->expert_id);
    const uint32_t n_toks    = __builtin_amdgcn_readfirstlane(t_ptr->n_toks);
    const uint32_t slot_id   = __builtin_amdgcn_readfirstlane(t_ptr->slot_id);
    if (n_toks == 0u) return;

    const uint32_t ng_base = blk * 3u;
    const uint32_t rem_ng  = n_ngroups - ng_base;
    const uint32_t nb      = (rem_ng < 3u) ? rem_ng : 3u;   // always 3 for I_local=576

    const uint32_t tok_idx    = t_ptr->tok_indices[lane_row];
    const uint32_t x_off      = tok_idx * H + x_half_off;
    const uint32_t xs_off     = tok_idx * H_sc;
    const uint32_t w_lane_off = lane << 4;
    const uint32_t ws_row_off = lane_row << 2;

    const uint64_t sub_w = (uint64_t)H_half << 4;   // 16 rows of W1/W3
    const uint64_t sub_s = (uint64_t)H_sc   << 4;

    const uint64_t w_base_off = (uint64_t)expert_id * a.base.exp_w_stride
                              + (uint64_t)(ng_base << 5) * H_half
                              + (uint64_t)wave * 1024u;
    const uint64_t s_base_off = (uint64_t)expert_id * a.base.exp_s_stride
                              + (uint64_t)(ng_base << 5) * H_sc
                              + (uint64_t)wave * 64u;

    const uint8_t* xp   = a.base.x_fp8    + (uint64_t)wave * 128u;
    const uint8_t* xsp  = a.base.x_scale  + (uint64_t)wave * 4u;
    const uint8_t* w1p  = a.base.w1_fp4   + w_base_off;
    const uint8_t* w1sp = a.base.w1_scale + s_base_off;
    const uint8_t* w3p  = a.base.w3_fp4   + w_base_off;
    const uint8_t* w3sp = a.base.w3_scale + s_base_off;

    f32x8 ag0 = f32x8{0,0,0,0,0,0,0,0}, au0 = f32x8{0,0,0,0,0,0,0,0};
    f32x8 ag1 = f32x8{0,0,0,0,0,0,0,0}, au1 = f32x8{0,0,0,0,0,0,0,0};
    f32x8 ag2 = f32x8{0,0,0,0,0,0,0,0}, au2 = f32x8{0,0,0,0,0,0,0,0};
    f32x8 ag3 = f32x8{0,0,0,0,0,0,0,0}, au3 = f32x8{0,0,0,0,0,0,0,0};
    f32x8 ag4 = f32x8{0,0,0,0,0,0,0,0}, au4 = f32x8{0,0,0,0,0,0,0,0};
    f32x8 ag5 = f32x8{0,0,0,0,0,0,0,0}, au5 = f32x8{0,0,0,0,0,0,0,0};

    if (wave < n_ktiles) {
        if (nb == 3u) {
            // Fast path (I_local=576): 6 subtiles/K-step, 3-bank B ring + 2-bank X double-buffer!
            // Keeps 3 full subtiles (18 NT FP4 loads) + next-K X continuously in flight.
            i32x16   ax  = load_x_g0213(xp + x_off);
            uint32_t sxr = *reinterpret_cast<const uint32_t*>(xsp + xs_off);

            i32x16   bw1_a = load_fp4_tile_nt(w1p + w_lane_off);
            uint32_t sw1_a = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + ws_row_off));
            i32x16   bw3_a = load_fp4_tile_nt(w3p + w_lane_off);
            uint32_t sw3_a = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + ws_row_off));
            asm volatile("" ::: "memory");
            i32x16   bw1_b = load_fp4_tile_nt(w1p + sub_w + w_lane_off);
            uint32_t sw1_b = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + sub_s + ws_row_off));
            i32x16   bw3_b = load_fp4_tile_nt(w3p + sub_w + w_lane_off);
            uint32_t sw3_b = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + sub_s + ws_row_off));
            asm volatile("" ::: "memory");
            i32x16   bw1_c = load_fp4_tile_nt(w1p + 2u * sub_w + w_lane_off);
            uint32_t sw1_c = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + 2u * sub_s + ws_row_off));
            i32x16   bw3_c = load_fp4_tile_nt(w3p + 2u * sub_w + w_lane_off);
            uint32_t sw3_c = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + 2u * sub_s + ws_row_off));

#pragma nounroll
            for (uint32_t k = wave; k + 8u < n_ktiles; k += 8u) {
                const int sx = perm_scale_vgpr(sxr);

                // Subtile 0 compute (a) + Subtile 3 load (a)
                ag0 = wmma_fp4_fp8(bw1_a, ax, ag0, perm_scale_vgpr(sw1_a), sx);
                au0 = wmma_fp4_fp8(bw3_a, ax, au0, perm_scale_vgpr(sw3_a), sx);
                bw1_a = load_fp4_tile_nt(w1p + 3u * sub_w + w_lane_off);
                sw1_a = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + 3u * sub_s + ws_row_off));
                bw3_a = load_fp4_tile_nt(w3p + 3u * sub_w + w_lane_off);
                sw3_a = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + 3u * sub_s + ws_row_off));
                asm volatile("" : "+v"(sw1_b), "+v"(sw3_b) :: "memory");

                // Subtile 1 compute (b) + Subtile 4 load (b)
                ag1 = wmma_fp4_fp8(bw1_b, ax, ag1, perm_scale_vgpr(sw1_b), sx);
                au1 = wmma_fp4_fp8(bw3_b, ax, au1, perm_scale_vgpr(sw3_b), sx);
                bw1_b = load_fp4_tile_nt(w1p + 4u * sub_w + w_lane_off);
                sw1_b = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + 4u * sub_s + ws_row_off));
                bw3_b = load_fp4_tile_nt(w3p + 4u * sub_w + w_lane_off);
                sw3_b = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + 4u * sub_s + ws_row_off));
                asm volatile("" : "+v"(sw1_c), "+v"(sw3_c) :: "memory");

                // Subtile 2 compute (c) + Subtile 5 load (c) + next-K X prefetch (3 subtiles early!)
                ag2 = wmma_fp4_fp8(bw1_c, ax, ag2, perm_scale_vgpr(sw1_c), sx);
                au2 = wmma_fp4_fp8(bw3_c, ax, au2, perm_scale_vgpr(sw3_c), sx);
                bw1_c = load_fp4_tile_nt(w1p + 5u * sub_w + w_lane_off);
                sw1_c = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + 5u * sub_s + ws_row_off));
                bw3_c = load_fp4_tile_nt(w3p + 5u * sub_w + w_lane_off);
                sw3_c = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + 5u * sub_s + ws_row_off));
                xp += 1024u; xsp += 32u;
                i32x16   ax_n  = load_x_g0213(xp + x_off);
                uint32_t sxr_n = *reinterpret_cast<const uint32_t*>(xsp + xs_off);
                asm volatile("" : "+v"(sw1_a), "+v"(sw3_a) :: "memory");

                // Subtile 3 compute (a) + next-K Subtile 0 load (a)
                ag3 = wmma_fp4_fp8(bw1_a, ax, ag3, perm_scale_vgpr(sw1_a), sx);
                au3 = wmma_fp4_fp8(bw3_a, ax, au3, perm_scale_vgpr(sw3_a), sx);
                w1p += 8192u; w1sp += 512u;
                w3p += 8192u; w3sp += 512u;
                bw1_a = load_fp4_tile_nt(w1p + w_lane_off);
                sw1_a = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + ws_row_off));
                bw3_a = load_fp4_tile_nt(w3p + w_lane_off);
                sw3_a = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + ws_row_off));
                asm volatile("" : "+v"(sw1_b), "+v"(sw3_b) :: "memory");

                // Subtile 4 compute (b) + next-K Subtile 1 load (b)
                ag4 = wmma_fp4_fp8(bw1_b, ax, ag4, perm_scale_vgpr(sw1_b), sx);
                au4 = wmma_fp4_fp8(bw3_b, ax, au4, perm_scale_vgpr(sw3_b), sx);
                bw1_b = load_fp4_tile_nt(w1p + sub_w + w_lane_off);
                sw1_b = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + sub_s + ws_row_off));
                bw3_b = load_fp4_tile_nt(w3p + sub_w + w_lane_off);
                sw3_b = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + sub_s + ws_row_off));
                asm volatile("" : "+v"(sw1_c), "+v"(sw3_c) :: "memory");

                // Subtile 5 compute (c) + next-K Subtile 2 load (c)
                ag5 = wmma_fp4_fp8(bw1_c, ax, ag5, perm_scale_vgpr(sw1_c), sx);
                au5 = wmma_fp4_fp8(bw3_c, ax, au5, perm_scale_vgpr(sw3_c), sx);
                bw1_c = load_fp4_tile_nt(w1p + 2u * sub_w + w_lane_off);
                sw1_c = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + 2u * sub_s + ws_row_off));
                bw3_c = load_fp4_tile_nt(w3p + 2u * sub_w + w_lane_off);
                sw3_c = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + 2u * sub_s + ws_row_off));

                ax = ax_n; sxr = sxr_n;
            }

            // Final K-step drain (subtiles 0..5, 3-bank ring)
            {
                const int sx = perm_scale_vgpr(sxr);
                ag0 = wmma_fp4_fp8(bw1_a, ax, ag0, perm_scale_vgpr(sw1_a), sx);
                au0 = wmma_fp4_fp8(bw3_a, ax, au0, perm_scale_vgpr(sw3_a), sx);
                bw1_a = load_fp4_tile_nt(w1p + 3u * sub_w + w_lane_off);
                sw1_a = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + 3u * sub_s + ws_row_off));
                bw3_a = load_fp4_tile_nt(w3p + 3u * sub_w + w_lane_off);
                sw3_a = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + 3u * sub_s + ws_row_off));
                asm volatile("" : "+v"(sw1_b), "+v"(sw3_b) :: "memory");

                ag1 = wmma_fp4_fp8(bw1_b, ax, ag1, perm_scale_vgpr(sw1_b), sx);
                au1 = wmma_fp4_fp8(bw3_b, ax, au1, perm_scale_vgpr(sw3_b), sx);
                bw1_b = load_fp4_tile_nt(w1p + 4u * sub_w + w_lane_off);
                sw1_b = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + 4u * sub_s + ws_row_off));
                bw3_b = load_fp4_tile_nt(w3p + 4u * sub_w + w_lane_off);
                sw3_b = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + 4u * sub_s + ws_row_off));
                asm volatile("" : "+v"(sw1_c), "+v"(sw3_c) :: "memory");

                ag2 = wmma_fp4_fp8(bw1_c, ax, ag2, perm_scale_vgpr(sw1_c), sx);
                au2 = wmma_fp4_fp8(bw3_c, ax, au2, perm_scale_vgpr(sw3_c), sx);
                bw1_c = load_fp4_tile_nt(w1p + 5u * sub_w + w_lane_off);
                sw1_c = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + 5u * sub_s + ws_row_off));
                bw3_c = load_fp4_tile_nt(w3p + 5u * sub_w + w_lane_off);
                sw3_c = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + 5u * sub_s + ws_row_off));
                asm volatile("" : "+v"(sw1_a), "+v"(sw3_a) :: "memory");

                ag3 = wmma_fp4_fp8(bw1_a, ax, ag3, perm_scale_vgpr(sw1_a), sx);
                au3 = wmma_fp4_fp8(bw3_a, ax, au3, perm_scale_vgpr(sw3_a), sx);
                ag4 = wmma_fp4_fp8(bw1_b, ax, ag4, perm_scale_vgpr(sw1_b), sx);
                au4 = wmma_fp4_fp8(bw3_b, ax, au4, perm_scale_vgpr(sw3_b), sx);
                ag5 = wmma_fp4_fp8(bw1_c, ax, ag5, perm_scale_vgpr(sw1_c), sx);
                au5 = wmma_fp4_fp8(bw3_c, ax, au5, perm_scale_vgpr(sw3_c), sx);
            }
        } else {
            // Generic fallback when I_local/32 is not a multiple of 3 (nb == 1 or 2)
#pragma nounroll
            for (uint32_t k = wave; k < n_ktiles; k += 8u) {
                const i32x16 ax = load_x_g0213(xp + x_off);
                const int    sx = perm_scale_vgpr(*reinterpret_cast<const uint32_t*>(xsp + xs_off));
                {
                    const i32x16   bw1 = load_fp4_tile_nt(w1p + w_lane_off);
                    const uint32_t sw1 = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + ws_row_off));
                    const i32x16   bw3 = load_fp4_tile_nt(w3p + w_lane_off);
                    const uint32_t sw3 = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + ws_row_off));
                    ag0 = wmma_fp4_fp8(bw1, ax, ag0, perm_scale_vgpr(sw1), sx);
                    au0 = wmma_fp4_fp8(bw3, ax, au0, perm_scale_vgpr(sw3), sx);
                }
                {
                    const i32x16   bw1 = load_fp4_tile_nt(w1p + sub_w + w_lane_off);
                    const uint32_t sw1 = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + sub_s + ws_row_off));
                    const i32x16   bw3 = load_fp4_tile_nt(w3p + sub_w + w_lane_off);
                    const uint32_t sw3 = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + sub_s + ws_row_off));
                    ag1 = wmma_fp4_fp8(bw1, ax, ag1, perm_scale_vgpr(sw1), sx);
                    au1 = wmma_fp4_fp8(bw3, ax, au1, perm_scale_vgpr(sw3), sx);
                }
                if (nb == 2u) {
                    const i32x16   bw1 = load_fp4_tile_nt(w1p + 2u * sub_w + w_lane_off);
                    const uint32_t sw1 = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + 2u * sub_s + ws_row_off));
                    const i32x16   bw3 = load_fp4_tile_nt(w3p + 2u * sub_w + w_lane_off);
                    const uint32_t sw3 = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + 2u * sub_s + ws_row_off));
                    ag2 = wmma_fp4_fp8(bw1, ax, ag2, perm_scale_vgpr(sw1), sx);
                    au2 = wmma_fp4_fp8(bw3, ax, au2, perm_scale_vgpr(sw3), sx);
                    const i32x16   bw1b = load_fp4_tile_nt(w1p + 3u * sub_w + w_lane_off);
                    const uint32_t sw1b = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w1sp + 3u * sub_s + ws_row_off));
                    const i32x16   bw3b = load_fp4_tile_nt(w3p + 3u * sub_w + w_lane_off);
                    const uint32_t sw3b = __builtin_nontemporal_load(reinterpret_cast<const uint32_t*>(w3sp + 3u * sub_s + ws_row_off));
                    ag3 = wmma_fp4_fp8(bw1b, ax, ag3, perm_scale_vgpr(sw1b), sx);
                    au3 = wmma_fp4_fp8(bw3b, ax, au3, perm_scale_vgpr(sw3b), sx);
                }
                xp  += 1024u; xsp  += 32u;
                w1p += 8192u; w1sp += 512u;
                w3p += 8192u; w3sp += 512u;
            }
        }
    }

    // Dump all active N-blocks to XOR-swizzled LDS -> SINGLE lds_barrier()!
    dump_ng_to_lds(s_red[0], wave, lane_row, h_col, wr_swz, ag0, ag1, au0, au1);
    if (nb > 1u) dump_ng_to_lds(s_red[1], wave, lane_row, h_col, wr_swz, ag2, ag3, au2, au3);
    if (nb > 2u) dump_ng_to_lds(s_red[2], wave, lane_row, h_col, wr_swz, ag4, ag5, au4, au5);
    lds_barrier();

    // Wave-parallel epilogue across all (bi, r) in [0..nb-1] x [0..n_toks-1]:
    // For n_toks<=2 (100% of M=6 routed tasks!), total_q <= 6 <= 8 waves -> 1 SINGLE PASS!
    const uint32_t total_q   = nb * n_toks;
    const uint64_t slot_row0 = (uint64_t)slot_id << 4;
    for (uint32_t q = wave; q < total_q; q += 8u) {
        uint32_t r, bi;
        if (nb == 3u) {
            r  = (uint32_t)(((uint64_t)q * 0xAAAAAAABull) >> 33);
            bi = q - r * 3u;
        } else {
            r  = q / nb;
            bi = q - r * nb;
        }
        const uint32_t ng      = ng_base + bi;
        const bool     do_pad  = pad_flag && (ng == n_ngroups - 1u);
        const uint32_t swz_col = lane ^ ((r & 7u) << 2);

        const float gate = ((s_red[bi][0][0][r][swz_col] + s_red[bi][0][1][r][swz_col]) +
                            (s_red[bi][0][2][r][swz_col] + s_red[bi][0][3][r][swz_col])) +
                           ((s_red[bi][0][4][r][swz_col] + s_red[bi][0][5][r][swz_col]) +
                            (s_red[bi][0][6][r][swz_col] + s_red[bi][0][7][r][swz_col]));
        const float up   = ((s_red[bi][1][0][r][swz_col] + s_red[bi][1][1][r][swz_col]) +
                            (s_red[bi][1][2][r][swz_col] + s_red[bi][1][3][r][swz_col])) +
                           ((s_red[bi][1][4][r][swz_col] + s_red[bi][1][5][r][swz_col]) +
                            (s_red[bi][1][6][r][swz_col] + s_red[bi][1][7][r][swz_col]));

        const float w_route    = t_ptr->tok_weights[r];
        const uint64_t out_row = slot_row0 + r;
        epilogue_row_32lanes(gate, up, w_route,
                             a.base.out_mid_fp8   + out_row * mid_k_str,
                             a.base.out_mid_scale + out_row * mid_s_str,
                             ng, a.base.I_local, do_pad, lane);
    }
}
