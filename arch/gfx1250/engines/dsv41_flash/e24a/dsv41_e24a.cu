// SPDX-License-Identifier: MIT
// ============================================================================
// arch/gfx1250/engines/dsv41_flash/e24a/dsv41_e24a.cu
// DeepSeek-V4.1-Flash E2-4a TP4 Main Attention Prep/Post, CSA2 Compressor,
// Shared SwiGLU/K640-Pad, and BF16->MXFP8 Glue Kernels for gfx1250 (wave32).
//
// Compiled with ROCm Clang 24:
//   clang++ -x hip --offload-arch=gfx1250 --offload-device-only
//           --no-gpu-bundle-output -O3 -ffp-contract=off
//
// Silicon safety invariants:
//   - Every workgroup barrier uses explicit release/acquire workgroup fences
//     so s_wait_dscnt 0 precedes every s_barrier_signal.
//   - Zero scratch memory (private_segment_fixed_size == 0).
//   - Zero function calls (no s_call / s_swappc).
//   - Zero 0xFF UE8M0 scales (active blocks use unified 1e-4f amax floor ->
//     code in [105, 254], 105 + 0x00 bytes for all-zero active blocks; K-tail
//     padded columns emit neutral 127 + 0x00 bytes).
//   - GPT-J interleaved RoPE pairs (2i, 2i+1) on trailing 64 dims [448:512]
//     with -ffp-contract=off and [max_pos, 32, 2] FP32 (cos, sin) rot table.
// ============================================================================

#include <hip/hip_runtime.h>
#include "dsv41_e24a_abi.h"

#define E24A_DEV static __device__ inline __attribute__((always_inline))

E24A_DEV void wg_barrier() {
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup");
}

E24A_DEV float bf2f(uint16_t h) {
    uint32_t u = ((uint32_t)h) << 16;
    return __builtin_bit_cast(float, u);
}

E24A_DEV uint16_t f2bf(float f) {
    uint32_t u = __builtin_bit_cast(uint32_t, f);
    u += 0x7fffu + ((u >> 16) & 1u);
    return (uint16_t)(u >> 16);
}

E24A_DEV float bfr(float f) {
    return bf2f(f2bf(f));
}

E24A_DEV float load_elem(const void* base, size_t idx, uint32_t is_bf16) {
    if (is_bf16) {
        return bf2f(reinterpret_cast<const uint16_t*>(base)[idx]);
    }
    return reinterpret_cast<const float*>(base)[idx];
}

E24A_DEV float wave_shfl_xor_f32(float v, int lane, int mask) {
    uint32_t u = __builtin_bit_cast(uint32_t, v);
    uint32_t r = __builtin_amdgcn_ds_bpermute((lane ^ mask) << 2, u);
    return __builtin_bit_cast(float, r);
}

E24A_DEV float wave_sum_f32(float v, int lane) {
    v += wave_shfl_xor_f32(v, lane, 16);
    v += wave_shfl_xor_f32(v, lane, 8);
    v += wave_shfl_xor_f32(v, lane, 4);
    v += wave_shfl_xor_f32(v, lane, 2);
    v += wave_shfl_xor_f32(v, lane, 1);
    return v;
}

E24A_DEV float wave_max_f32(float v, int lane) {
    v = fmaxf(v, wave_shfl_xor_f32(v, lane, 16));
    v = fmaxf(v, wave_shfl_xor_f32(v, lane, 8));
    v = fmaxf(v, wave_shfl_xor_f32(v, lane, 4));
    v = fmaxf(v, wave_shfl_xor_f32(v, lane, 2));
    v = fmaxf(v, wave_shfl_xor_f32(v, lane, 1));
    return v;
}

// GPT-J interleaved RoPE on a 32-element block inside trailing [448:512]:
//   blk_idx == 14 -> pairs p = 0..15  (dims 448..479)
//   blk_idx == 15 -> pairs p = 16..31 (dims 480..511)
// All 32 lanes of the wave participate; partner is lane ^ 1.
E24A_DEV float apply_gptj_rope_block(float y, int blk_idx, int lane, const float* rot_row, bool inverse) {
    const int p = ((blk_idx - 14) << 4) + (lane >> 1);
    const float c = rot_row[(p << 1) + 0];
    const float s = rot_row[(p << 1) + 1];
    const float partner = wave_shfl_xor_f32(y, lane, 1);
    float out;
    if ((lane & 1) == 0) {
        // Even dim 2i: fwd = x[2i]*c - x[2i+1]*s, inv = x[2i]*c + x[2i+1]*s
        out = inverse ? (y * c + partner * s) : (y * c - partner * s);
    } else {
        // Odd dim 2i+1: fwd = x[2i]*s + x[2i+1]*c, inv = -x[2i]*s + x[2i+1]*c
        out = inverse ? (-partner * s + y * c) : (partner * s + y * c);
    }
    return bfr(out);
}

// 1x32 MXFP8 quantizer (E4M3FN + UE8M0, NEVER 0xFF):
//   - Unified active-block floor (matches ref/inference/kernel.py act_quant,
//     @cde hc_seam, @cdx E1 golden_math.py, DSpark):
//       v = max(amax, 1e-4f) / 448.0f  (all-zero active block -> code 105 + 0x00)
//       e = ((bits(v) >> 23) & 0xFF) + ((bits(v) & 0x7FFFFF) != 0)
//       code = clamp(e, 1, 254)
//       inv = (code == 254) ? 2^-127 : bitcast_f32((254 - code) << 23)
//       q_j = cvt_e4m3fn(clamp(x_j * inv, -448.0f, 448.0f)) (hardware RNE)
E24A_DEV void quant_wave32_store(float val, uint8_t* dst_fp8, uint8_t* dst_sc, int lane) {
    const float amax = wave_max_f32(fabsf(val), lane);
    const float v = fmaxf(amax, DSV41_E24A_MXFP8_AMAX_FLOOR_F32) / 448.0f;
    const uint32_t bits = __builtin_bit_cast(uint32_t, v);
    int e = (int)((bits >> 23) & 0xFFu) + (((bits & 0x7FFFFFu) != 0u) ? 1 : 0);
    e = (e < 1) ? 1 : ((e > 254) ? 254 : e);
    const uint32_t code = (uint32_t)e;
    const uint32_t inv_bits = (code == 254u) ? 0x00400000u : ((254u - code) << 23);
    const float inv = __builtin_bit_cast(float, inv_bits);
    const float scaled = fminf(fmaxf(val * inv, -448.0f), 448.0f);
    const uint32_t pk = __builtin_amdgcn_cvt_pk_fp8_f32(scaled, 0.0f, 0u, false);
    dst_fp8[lane] = (uint8_t)(pk & 0xFFu);
    if (lane == 0) {
        *dst_sc = (uint8_t)code;
    }
}

// ============================================================================
// 1. k_dsv41_dual_qkv_prep
//    grid_x = 2 * M, block_x = 128 (4 waves x 32 lanes)
//    wg < M  : q_norm(wqkv_a[m, 0:1280]) -> BF16 -> 1x32 MXFP8 -> qr_x, qr_xs
//    wg >= M : kv_norm(wqkv_a[m, 1280:1792]) -> BF16 -> fwd RoPE[448:512]
//              -> BF16 -> 1x32 MXFP8 -> SWA pool scatter at phys_row
// ============================================================================
extern "C" __global__ __launch_bounds__(128)
void k_dsv41_dual_qkv_prep(Dsv41DualQkvPrepArgs a) {
    __shared__ float sm[4];
    const uint32_t wg = blockIdx.x;
    if (wg >= (a.M << 1)) return;

    const int tid = threadIdx.x;
    const int lane = tid & 31;
    const int wave = __builtin_amdgcn_readfirstlane(tid >> 5);
    const uint32_t ld_in = a.ld_in ? a.ld_in : DSV41_E24A_QKV_A_DIM;
    const bool zero_src = ((a.flags & DSV41_E24A_FLAG_ZERO_SRC) != 0u) && (a.in_bf16 == 0u);
    float* wqkv_f32 = const_cast<float*>(reinterpret_cast<const float*>(a.wqkv_a_out));

    if (wg < a.M) {
        // Branch A: q_lora [0:1280] (40 blocks = 10 blocks/wave)
        const uint32_t m = wg;
        const size_t row_off = (size_t)m * ld_in;

        float local_sq = 0.0f;
#pragma unroll 2
        for (int k = 0; k < 10; ++k) {
            const uint32_t b = (uint32_t)(wave + (k << 2));
            const uint32_t d = (b << 5) + (uint32_t)lane;
            const float x = load_elem(a.wqkv_a_out, row_off + d, a.in_bf16);
            local_sq += x * x;
        }
        const float w_sq = wave_sum_f32(local_sq, lane);
        if (lane == 0) sm[wave] = w_sq;
        wg_barrier();

        const float tot_sq = (sm[0] + sm[1]) + (sm[2] + sm[3]);
        const float inv_rms = 1.0f / sqrtf(tot_sq * (1.0f / 1280.0f) + DSV41_E24A_RMS_EPS_F32);

        uint8_t* dst_x  = a.qr_x  + (size_t)m * 1280u;
        uint8_t* dst_xs = a.qr_xs + (size_t)m * 40u;

#pragma unroll 2
        for (int k = 0; k < 10; ++k) {
            const uint32_t b = (uint32_t)(wave + (k << 2));
            const uint32_t d = (b << 5) + (uint32_t)lane;
            const float x = load_elem(a.wqkv_a_out, row_off + d, a.in_bf16);
            const float w = bf2f(a.q_norm_w[d]);
            const float y = bfr((x * inv_rms) * w);
            quant_wave32_store(y, dst_x + (b << 5), dst_xs + b, lane);
            if (zero_src) {
                wqkv_f32[row_off + d] = 0.0f;
            }
        }
    } else {
        // Branch B: kv_pre [1280:1792] (16 blocks = 4 blocks/wave)
        const uint32_t m = wg - a.M;
        const size_t row_off = (size_t)m * ld_in + 1280u;

        float xv[4];
        float local_sq = 0.0f;
#pragma unroll
        for (int k = 0; k < 4; ++k) {
            const uint32_t b = (uint32_t)(wave + (k << 2));
            const uint32_t d = (b << 5) + (uint32_t)lane;
            const float x = load_elem(a.wqkv_a_out, row_off + d, a.in_bf16);
            xv[k] = x;
            local_sq += x * x;
        }
        const float w_sq = wave_sum_f32(local_sq, lane);
        if (lane == 0) sm[wave] = w_sq;
        wg_barrier();

        const float tot_sq = (sm[0] + sm[1]) + (sm[2] + sm[3]);
        const float inv_rms = 1.0f / sqrtf(tot_sq * (1.0f / 512.0f) + DSV41_E24A_RMS_EPS_F32);

        const uint32_t pos_m = a.pos[m];
        const float* rot_row = a.rot + (size_t)pos_m * 64u;
        const uint32_t phys_row = (a.flags & DSV41_E24A_FLAG_DIRECT_PHYS_ROW)
                                      ? a.swa_pids[m]
                                      : (a.swa_pids[pos_m >> 4] * 16u + (pos_m & 15u));

        uint8_t* dst_kv = a.swa_kv_ptr    + (size_t)phys_row * 512u;
        uint8_t* dst_sc = a.swa_kv_sc_ptr + (size_t)phys_row * 16u;

#pragma unroll
        for (int k = 0; k < 4; ++k) {
            const int b = wave + (k << 2);
            const uint32_t d = (uint32_t)(b << 5) + (uint32_t)lane;
            const float w = bf2f(a.kv_norm_w[d]);
            float y = bfr((xv[k] * inv_rms) * w);
            if (b >= 14) {
                y = apply_gptj_rope_block(y, b, lane, rot_row, false);
            }
            quant_wave32_store(y, dst_kv + (b << 5), dst_sc + b, lane);
            if (zero_src) {
                wqkv_f32[row_off + d] = 0.0f;
            }
        }
    }
}

// ============================================================================
// 2. k_dsv41_q_rope_pack
//    grid_x = M * H (H=16 for TP4), block_x = 128 (4 waves x 32 lanes)
//    Reads wq_b [M, H, 512] -> fwd RoPE [448:512] -> BF16 -> 1x32 MXFP8
//    Zero LDS, zero barriers.
// ============================================================================
extern "C" __global__ __launch_bounds__(128)
void k_dsv41_q_rope_pack(Dsv41QRopePackArgs a) {
    const uint32_t H = a.H ? a.H : DSV41_E24A_TP4_HEADS;
    const uint32_t wg = blockIdx.x;
    if (wg >= a.M * H) return;

    const uint32_t m = wg / H;
    const uint32_t h = wg - m * H;
    const int tid = threadIdx.x;
    const int lane = tid & 31;
    const int wave = __builtin_amdgcn_readfirstlane(tid >> 5);

    const uint32_t ld_in_m = a.ld_in_m ? a.ld_in_m : (H * 512u);
    const size_t in_base = (size_t)m * ld_in_m + (size_t)h * 512u;
    const uint32_t pos_m = a.pos[m];
    const float* rot_row = a.rot + (size_t)pos_m * 64u;

    const size_t out_row = (size_t)m * H + h;
    uint8_t* dst_q  = a.q_ptr    + out_row * 512u;
    uint8_t* dst_sc = a.q_sc_ptr + out_row * 16u;
    const bool zero_src = ((a.flags & DSV41_E24A_FLAG_ZERO_SRC) != 0u) && (a.in_bf16 == 0u);
    float* q_in_f32 = const_cast<float*>(reinterpret_cast<const float*>(a.q_in));

#pragma unroll
    for (int k = 0; k < 4; ++k) {
        const int b = wave + (k << 2);
        const uint32_t d = (uint32_t)(b << 5) + (uint32_t)lane;
        float y = load_elem(a.q_in, in_base + d, a.in_bf16);
        if (!a.in_bf16) y = bfr(y);
        if (b >= 14) {
            y = apply_gptj_rope_block(y, b, lane, rot_row, false);
        }
        quant_wave32_store(y, dst_q + (b << 5), dst_sc + b, lane);
        if (zero_src) {
            q_in_f32[in_base + d] = 0.0f;
        }
    }
}

// ============================================================================
// 3. k_dsv41_csa2_compress
//    grid_x = n_emit + n_tails, block_x = 128 (4 waves x 32 lanes)
//    wg < n_emit  : Ratio-2 softmax pool or Ratio-1 -> RMSNorm ->
//                   writes BOTH pre-RoPE latent_bf16[wg, 512] AND
//                   post-YaRN-RoPE MXFP8 comp_kv_ptr[phys_row, 512] + sc
//    wg >= n_emit : odd-tail save (v_in[src], g_in[src]) -> prev_v_out/g_out
// ============================================================================
extern "C" __global__ __launch_bounds__(128)
void k_dsv41_csa2_compress(Dsv41Csa2CompressArgs a) {
    __shared__ float sm[4];
    const uint32_t wg = blockIdx.x;
    if (wg >= a.n_emit + a.n_tails) return;

    const int tid = threadIdx.x;
    const int lane = tid & 31;
    const int wave = __builtin_amdgcn_readfirstlane(tid >> 5);

    if (wg >= a.n_emit) {
        // Optional odd-tail save (never zero-pad flush!)
        const Dsv41Csa2Tail tl = a.tail_table[wg - a.n_emit];
        const size_t src_base = (size_t)tl.src_idx * 512u;
        const size_t dst_base = (size_t)tl.dst_slot * 512u;
#pragma unroll
        for (int k = 0; k < 4; ++k) {
            const uint32_t d = (uint32_t)((wave + (k << 2)) << 5) + (uint32_t)lane;
            a.prev_v_out[dst_base + d] = load_elem(a.v_in, src_base + d, a.v_in_bf16);
            a.prev_g_out[dst_base + d] = load_elem(a.g_in, src_base + d, a.g_in_bf16);
        }
        return;
    }

    const Dsv41Csa2Emit em = a.emit_table[wg];
    float pv[4];
    float local_sq = 0.0f;

    if (a.ratio == 2u) {
        const bool from_prev = (em.idx0 < 0);
        const size_t base0 = from_prev ? ((size_t)(-em.idx0 - 1) * 512u) : ((size_t)em.idx0 * 512u);
        const size_t base1 = (size_t)em.idx1 * 512u;
#pragma unroll
        for (int k = 0; k < 4; ++k) {
            const uint32_t d = (uint32_t)((wave + (k << 2)) << 5) + (uint32_t)lane;
            float v0, g0;
            if (from_prev) {
                v0 = a.prev_v_in[base0 + d];
                g0 = a.prev_g_in[base0 + d];
            } else {
                v0 = load_elem(a.v_in, base0 + d, a.v_in_bf16);
                g0 = load_elem(a.g_in, base0 + d, a.g_in_bf16);
            }
            const float v1 = load_elem(a.v_in, base1 + d, a.v_in_bf16);
            const float g1 = load_elem(a.g_in, base1 + d, a.g_in_bf16);
            const float mx = fmaxf(g0, g1);
            const float e0 = expf(g0 - mx);
            const float e1 = expf(g1 - mx);
            const float pooled = bfr((v0 * e0 + v1 * e1) / (e0 + e1));
            pv[k] = pooled;
            local_sq += pooled * pooled;
        }
    } else {
        const size_t base0 = (size_t)em.idx0 * 512u;
#pragma unroll
        for (int k = 0; k < 4; ++k) {
            const uint32_t d = (uint32_t)((wave + (k << 2)) << 5) + (uint32_t)lane;
            float v0 = load_elem(a.v_in, base0 + d, a.v_in_bf16);
            if (!a.v_in_bf16) v0 = bfr(v0);
            pv[k] = v0;
            local_sq += v0 * v0;
        }
    }

    const float w_sq = wave_sum_f32(local_sq, lane);
    if (lane == 0) sm[wave] = w_sq;
    wg_barrier();

    const float tot_sq = (sm[0] + sm[1]) + (sm[2] + sm[3]);
    const float inv_rms = 1.0f / sqrtf(tot_sq * (1.0f / 512.0f) + DSV41_E24A_RMS_EPS_F32);

    uint16_t* lat_dst = a.latent_bf16 + (size_t)wg * 512u;
    const float* rot_row = a.rot + (size_t)em.cpos * 64u;
    uint8_t* kv_dst = a.comp_kv_ptr    + (size_t)em.phys_row * 512u;
    uint8_t* sc_dst = a.comp_kv_sc_ptr + (size_t)em.phys_row * 16u;

#pragma unroll
    for (int k = 0; k < 4; ++k) {
        const int b = wave + (k << 2);
        const uint32_t d = (uint32_t)(b << 5) + (uint32_t)lane;
        const float w = bf2f(a.comp_norm_w[d]);
        const uint16_t h = f2bf((pv[k] * inv_rms) * w);
        lat_dst[d] = h;  // Pre-RoPE normalized BF16 latent (for Index K projection)
        float y = bf2f(h);
        if (b >= 14) {
            y = apply_gptj_rope_block(y, b, lane, rot_row, false);
        }
        quant_wave32_store(y, kv_dst + (b << 5), sc_dst + b, lane);
    }
}

// ============================================================================
// 4. k_dsv41_inv_rope_pack
//    grid_x = M * H (H=16 for TP4), block_x = 128 (4 waves x 32 lanes)
//    Reads attn_out [M, 16, 512] BF16 -> inverse GPT-J RoPE [448:512] -> BF16
//    -> 1x32 MXFP8 token-major wo_a_x [M, 2, 4096] + wo_a_xs [M, 2, 128].
//    Zero LDS, zero barriers.
// ============================================================================
extern "C" __global__ __launch_bounds__(128)
void k_dsv41_inv_rope_pack(Dsv41InvRopePackArgs a) {
    const uint32_t H = a.H ? a.H : DSV41_E24A_TP4_HEADS;
    const uint32_t wg = blockIdx.x;
    if (wg >= a.M * H) return;

    const uint32_t m = wg / H;
    const uint32_t h = wg - m * H;
    const int tid = threadIdx.x;
    const int lane = tid & 31;
    const int wave = __builtin_amdgcn_readfirstlane(tid >> 5);

    const uint32_t ld_in_m = a.ld_in_m ? a.ld_in_m : (H * 512u);
    const size_t in_base = (size_t)m * ld_in_m + (size_t)h * 512u;
    const uint32_t pos_m = a.pos[m];
    const float* rot_row = a.rot + (size_t)pos_m * 64u;

    // h = 0..7 -> g = 0, h = 8..15 -> g = 1; token-major [M, 2, 4096]
    const uint32_t g = h >> 3;
    const uint32_t hg = h & 7u;
    uint8_t* dst_x  = a.wo_a_x  + ((size_t)m * 2u + g) * 4096u + (size_t)hg * 512u;
    uint8_t* dst_xs = a.wo_a_xs + ((size_t)m * 2u + g) * 128u  + (size_t)hg * 16u;

#pragma unroll
    for (int k = 0; k < 4; ++k) {
        const int b = wave + (k << 2);
        const uint32_t d = (uint32_t)(b << 5) + (uint32_t)lane;
        float y = load_elem(a.attn_out, in_base + d, a.in_f32 ? 0u : 1u);
        if (a.in_f32) y = bfr(y);
        if (b >= 14) {
            y = apply_gptj_rope_block(y, b, lane, rot_row, true);
        }
        quant_wave32_store(y, dst_x + (b << 5), dst_xs + b, lane);
    }
}

// ============================================================================
// 5. k_dsv41_shared_swiglu_pad
//    grid_x = M, block_x = 128 (4 waves x 32 lanes)
//    Reads shared_gate_up [M, 1152] ([gate(576), up(576)]) ->
//    clamped SwiGLU (gc = min(g, lim), uc = clamp(u, -lim, lim)) -> BF16 ->
//    1x32 MXFP8 on [0:576] (18 blocks) + neutral pad [576:640]=0x00, sc[18..19]=127.
//    Zero LDS, zero barriers.
// ============================================================================
extern "C" __global__ __launch_bounds__(128)
void k_dsv41_shared_swiglu_pad(Dsv41SharedSwigluPadArgs a) {
    const uint32_t m = blockIdx.x;
    if (m >= a.M) return;

    const int tid = threadIdx.x;
    const int lane = tid & 31;
    const int wave = __builtin_amdgcn_readfirstlane(tid >> 5);
    const uint32_t ld_in = a.ld_in ? a.ld_in : 1152u;
    const uint32_t up_off = a.up_offset ? a.up_offset : 576u;
    const float lim = (a.swiglu_limit > 0.0f) ? a.swiglu_limit : DSV41_E24A_SWIGLU_LIMIT_F32;

    const size_t row_in = (size_t)m * ld_in;
    uint8_t* dst_fp8 = a.out_fp8 + (size_t)m * 640u;
    uint8_t* dst_sc  = a.out_sc  + (size_t)m * 20u;
    const bool zero_src = ((a.flags & DSV41_E24A_FLAG_ZERO_SRC) != 0u) && (a.in_bf16 == 0u);
    float* in_f32 = const_cast<float*>(reinterpret_cast<const float*>(a.in_ptr));
    float* up_f32 = const_cast<float*>(reinterpret_cast<const float*>(a.up_ptr));

    // 20 blocks across 4 waves = 5 blocks per wave (blocks 0..17 active, 18..19 neutral pad)
#pragma unroll
    for (int k = 0; k < 5; ++k) {
        const int b = wave + (k << 2);
        const uint32_t c = (uint32_t)(b << 5) + (uint32_t)lane;
        if (b < 18) {
            const float g = load_elem(a.in_ptr, row_in + c, a.in_bf16);
            const float u = a.up_ptr
                                ? load_elem(a.up_ptr, row_in + c, a.in_bf16)
                                : load_elem(a.in_ptr, row_in + up_off + c, a.in_bf16);
            const float gc = fminf(g, lim);
            const float uc = fminf(fmaxf(u, -lim), lim);
            float sig;
            if (gc >= 0.0f) {
                sig = 1.0f / (1.0f + expf(-gc));
            } else {
                const float eg = expf(gc);
                sig = eg / (1.0f + eg);
            }
            const float y = bfr((gc * sig) * uc);
            quant_wave32_store(y, dst_fp8 + (b << 5), dst_sc + b, lane);
            if (zero_src) {
                in_f32[row_in + c] = 0.0f;
                if (up_f32) {
                    up_f32[row_in + c] = 0.0f;
                } else {
                    in_f32[row_in + up_off + c] = 0.0f;
                }
            }
        } else {
            dst_fp8[c] = 0u;
            if (lane == 0) dst_sc[b] = 127u;
        }
    }
}

// ============================================================================
// 6. k_dsv41_bf16_to_mxfp8
//    grid_x = M * ((Kp + 127) / 128), block_x = 128 (4 waves x 32 lanes)
//    Generic 1x32 MXFP8 quantizer for any K % 32 == 0 row-major BF16/F32 tensor
//    (e.g. wo_a [M, 2048] -> wo_b [M, 2048] E4M3 + [M, 64] E8M0) with optional
//    K -> Kp neutral-127 padding (0x00 data, 127 scale).
//    Zero LDS, zero barriers.
// ============================================================================
extern "C" __global__ __launch_bounds__(128)
void k_dsv41_bf16_to_mxfp8(Dsv41Bf16ToMxfp8Args a) {
    const uint32_t Kp = a.Kp ? a.Kp : a.K;
    const uint32_t n_tiles = (Kp + 127u) >> 7;
    const uint32_t wg = blockIdx.x;
    if (wg >= a.M * n_tiles) return;

    const uint32_t m = wg / n_tiles;
    const uint32_t tile = wg - m * n_tiles;
    const int tid = threadIdx.x;
    const int lane = tid & 31;
    const int wave = __builtin_amdgcn_readfirstlane(tid >> 5);

    const uint32_t b = (tile << 2) + (uint32_t)wave;
    const uint32_t nb_pad = Kp >> 5;
    if (b >= nb_pad) return;

    const uint32_t ld_in  = a.ld_in  ? a.ld_in  : a.K;
    const uint32_t ld_out = a.ld_out ? a.ld_out : Kp;
    const uint32_t ld_sc  = a.ld_sc  ? a.ld_sc  : nb_pad;

    uint8_t* dst_fp8 = a.out_fp8 + (size_t)m * ld_out + ((size_t)b << 5);
    uint8_t* dst_sc  = a.out_sc  + (size_t)m * ld_sc  + b;

    const uint32_t nb_act = a.K >> 5;
    if (b < nb_act) {
        const bool zero_src = ((a.flags & DSV41_E24A_FLAG_ZERO_SRC) != 0u) && (a.in_bf16 == 0u);
        const size_t idx = (size_t)m * ld_in + ((size_t)b << 5) + (uint32_t)lane;
        float v = load_elem(a.in_ptr, idx, a.in_bf16);
        if (!a.in_bf16 && (a.flags & DSV41_E24A_FLAG_ROUND_BF16)) {
            v = bfr(v);
        }
        quant_wave32_store(v, dst_fp8, dst_sc, lane);
        if (zero_src) {
            const_cast<float*>(reinterpret_cast<const float*>(a.in_ptr))[idx] = 0.0f;
        }
    } else {
        dst_fp8[lane] = 0u;
        if (lane == 0) *dst_sc = 127u;
    }
}
