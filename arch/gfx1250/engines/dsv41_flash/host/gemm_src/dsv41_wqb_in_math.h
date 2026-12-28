// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// Kernargs, address map and per-lane math of dsv41_wqb_in. Shared by the GPU kernel, the host and the CPU model.
#ifndef DSV41_WQB_IN_MATH_H
#define DSV41_WQB_IN_MATH_H
#include <math.h>
#include <stdint.h>
#include "dsv41_gemm_epi.h"

// 128 bytes: two 64-byte scalar loads. Layouts are those of dual_qkv_prep and of the m16x32_k8 WQ_B packet.
struct dsv41_wqb_in_kargs {
    const float*    in;          // [M][1792] f32, WQKV_A output, never written
    const uint16_t* q_norm;      // [1280] bf16
    const uint16_t* kv_norm;     // [512] bf16
    const float*    rot;         // [max_pos][32][2] f32
    const uint32_t* pos;         // [M]
    const uint32_t* row;         // [M] physical SWA rows
    const uint8_t*  wp;          // [N/16][10][plane 0..3][lane 0..31][16 B]
    const uint8_t*  ws;          // [N/32][40]
    uint8_t*        q;           // [M][N] e4m3
    uint8_t*        qs;          // [M][N/32]
    uint8_t*        kv;          // [rows][512] e4m3
    uint8_t*        kvs;         // [rows][16]
    uint8_t*        qr_x;        // [M][1280] e4m3 prepared input for other readers (index layers); NULL: not written
    uint8_t*        qr_xs;       // [M][40]
    uint32_t*       status;      // one dword, written only on rejected arguments
    uint32_t        M, N;        // 1..16; multiple of 32, 2 M <= N / 32
};
static_assert(sizeof(dsv41_wqb_in_kargs) == 128, "kernarg layout");

enum { WI_LD = 1792, WI_K = 1280, WI_KV = 512, WI_STEPS = 10, WI_MAXM = 16, WI_BAD_ARGS = 0x57500002 };

#ifdef GEMM_EPI_CPU
#define WI_DEV static inline
WI_DEV float wi_bfr(float f) { return epi_bfr(f); }
#else
#define WI_DEV static __device__ inline __attribute__((always_inline))
WI_DEV float wi_bfr(float f) { return epi_float((uint32_t)__builtin_bit_cast(uint16_t, (__bf16)f) << 16); }
#endif

WI_DEV bool wi_args_ok(uint32_t M, uint32_t N, const void* qr_x, const void* qr_xs) {      // dispatch-uniform, one branch
    const int bad = (int)(M - 1u > WI_MAXM - 1u) | (int)((N & 31u) != 0u) | (int)(N > 65536u) | (int)(2u * M > (N >> 5)) |
                    ((int)(qr_x == nullptr) ^ (int)(qr_xs == nullptr));
    return bad == 0;
}
// Lane operand of a K = 128 step: lane half h holds columns 16 h .. + 15 of each 32-column block j.
WI_DEV int wi_col(int step, int j, int h) { return step * 128 + j * 32 + h * 16; }
WI_DEV float wi_sq4(float x, float y, float z, float w) { EPI_NO_CONTRACT return (x * x + y * y) + (z * z + w * w); }
WI_DEV float wi_inv_rms(float tot, float inv_n) { EPI_NO_CONTRACT return 1.0f / sqrtf(tot * inv_n + 1e-20f); }
WI_DEV float wi_norm(float x, float inv_rms, uint32_t w_hi) { EPI_NO_CONTRACT return wi_bfr((x * inv_rms) * epi_float(w_hi)); }
// ceil(log2(a / 448)) + 127 for finite a above 2^-117. floor: smallest a.
WI_DEV uint32_t wi_code(float amax, float floor) {
    const uint32_t bits = epi_bits(fmaxf(amax, floor));
    return bits >= 0x7F800000u ? 254u : (bits - 0x03E00001u) >> 23;
}
WI_DEV float wi_inv_scale(uint32_t code) { return epi_float(code == 254u ? 0x00400000u : (254u - code) << 23); }
#define WI_FLOOR_OUT 1e-4f       // stored tensors: the floor of the other MXFP8 writers
#define WI_FLOOR_RAW 1e-30f      // operand before the RMS factor: any row size
#endif
