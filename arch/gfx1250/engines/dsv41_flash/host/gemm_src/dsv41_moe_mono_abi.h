// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// Argument block of dsv41_moe_mono_m16: router -> gate/up experts -> down experts in one launch (M <= 16).
#pragma once
#include <stdint.h>
#define MM_H 5120u
#define MM_I 576u
#define MM_K 640u
#define MM_WGS 256u
#define MM_THREADS 256u
// sync: all MM_SYNC_BYTES must be zero before the first launch. A good launch leaves them zero. After an error the counters
// are stale: wait until the launch has ended, then clear ALL of sync, not only the error word. Until then every launch fails.
#define MM_SYNC_BYTES 8192u
#define MM_ERR_WORD 1600u          // u32 index in sync: sticky error (bit 0 timeout, bit 1 bad shape, bit 2 bad expert id)
#define MM_OUT_F32 0u              // out[M][H] f32, one writer per element
#define MM_OUT_PUSH 1u             // canonical bf16 pairs into dst[0..n_dst-1], one writer per word. On any error zero words are pushed
#define MM_FLAG_ZERO_ADD2 1u       // push mode: clear add2 after reading it
typedef struct {
    const uint16_t *xn, *rw;                       // router input bf16 [M][H], weights bf16 [E][H]
    const float* bias;                             // [E]
    float* part;                                   // scratch f32 [M][E]
    const uint8_t *x, *xs;                         // expert input fp8 [M][H], scales [M][H/32]
    const uint8_t *w1, *w1s, *w3, *w3s;            // routed gate / up, fp4 in 16 x K128 tiles
    const uint8_t *sw1, *sw1s, *sw3, *sw3s;        // shared gate / up, fp8 row-major
    const uint8_t *w2, *w2s;                       // routed down, fp4 in 16 x K128 tiles, K = 640
    const uint8_t *sw2, *sw2s;                     // shared down, fp8 row-major, K = 640
    uint8_t *mid, *mids;                           // scratch [112][640], [112][20]
    uint32_t* sync;                                // MM_SYNC_BYTES
    float* out;
    int32_t* topk_ids;                             // [M][top_k], may be null
    float* topk_w;                                 // [M][top_k], may be null
    uint64_t dst[4];
    uint32_t M, E, top_k, out_mode;
    float gate_temp, route_scale;
    uint32_t n_dst, dst_ld;                        // dst_ld 0 = H
    uint32_t timeout_ticks;                        // 100 MHz ticks, 0 = 200,000
    uint32_t flags;
    float* add2;                                   // push mode: f32 [M][H] added before rounding, may be null
} Dsv41MoeMonoArgs;
#ifdef __cplusplus
static_assert(sizeof(Dsv41MoeMonoArgs) == 272, "MoeMonoArgs size");
#else
_Static_assert(sizeof(Dsv41MoeMonoArgs) == 272, "MoeMonoArgs size");
#endif
