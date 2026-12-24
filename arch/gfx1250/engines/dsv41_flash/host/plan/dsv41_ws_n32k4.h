/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * n32k4 weight scales: a second, expanded copy of the packed E8M0 weight scales of a dense FP8 GEMM.
 *
 * compact  ws [G][N/32][Kp/32]        one byte per 32x32 weight block
 * n32k4    ws [G][N/32][Kp/128][32][4]
 *          ws_n32k4[g*(N/32)*Kp + (n/32)*Kp + (k/128)*128 + (n%32)*4 + (k%128)/32]
 *              = ws[g*(N/32)*(Kp/32) + (n/32)*(Kp/32) + k/32]
 *
 * One 128-byte load gives the scales of a 32-row x 128-column weight block, 4 bytes per row lane.
 * Size: G * N * Kp / 32 bytes, 32 x the compact copy. Groups are contiguous, stride (N/32) * Kp.
 * Freestanding: used by the planner, the kernarg builders and the loader. */
#ifndef DSV41_WS_N32K4_H
#define DSV41_WS_N32K4_H
#include <stdint.h>
#include "dsv41_step_plan.h"

#define WS_N32K4_WEIGHTS 4                     /* slots of a [layer][WS_N32K4_WEIGHTS] address table */
#define WS_N32K4_MASK    ((1 << WS_N32K4_WEIGHTS) - 1)

/* slot of a weight = its mask bit number: 0 WQKV_A, 1 WQ_B, 2 WO_A, 3 WO_B; -1: no n32k4 copy */
static inline int ws_n32k4_slot(int wt) {
    return wt == W_WQKV_A ? 0 : wt == W_WQ_B ? 1 : wt == W_WO_A ? 2 : wt == W_WO_B ? 3 : -1;
}
static inline uint64_t ws_n32k4_group_stride(uint32_t N, uint32_t Kp) { return (uint64_t)(N / 32u) * Kp; }

/* rows32 = 32-row blocks, Kp a multiple of 128. A run of blocks at compact offset o goes to offset 32 * o,
 * so partial tensors (wq_a + wkv) and contiguous groups expand with the same call. */
static inline void ws_n32k4_expand(const uint8_t *ws, uint8_t *out, uint32_t rows32, uint32_t Kp) {
    for (uint32_t b = 0; b < rows32; ++b)
        for (uint32_t q = 0; q < Kp / 128u; ++q) {
            const uint8_t *s = ws + (uint64_t)b * (Kp / 32u) + q * 4u;
            uint8_t *d = out + (uint64_t)b * Kp + q * 128u;
            for (uint32_t r = 0; r < 32u; ++r)
                for (uint32_t c = 0; c < 4u; ++c) d[r * 4u + c] = s[c];
        }
}
#endif
