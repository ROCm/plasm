// Copyright (c) 2026 Advanced Micro Devices, Inc. All rights reserved.
// SPDX-License-Identifier: MIT
/* mHC mix weights fn [24][20480]: F32 of the checkpoint -> BF16, nearest even, same layout (row stride 40,960 B). For the BF16 seam build. */
#ifndef DSV41_HC_FN_BF16_H
#define DSV41_HC_FN_BF16_H
#include <stddef.h>
#include <stdint.h>
#include <string.h>
#define DSV41_HC_FN_ELEMS ((size_t)24 * 20480)
#define DSV41_HC_FN_BF16_BYTES (DSV41_HC_FN_ELEMS * 2)
/* 0 = ok; -1 = a value is not finite, or rounds to infinity */
static inline int dsv41_hc_fn_to_bf16(const void *f32, uint16_t *out) {
    for (size_t i = 0; i < DSV41_HC_FN_ELEMS; ++i) {
        uint32_t u; memcpy(&u, (const char *)f32 + 4 * i, 4);
        const uint32_t h = (u + 0x7fffu + ((u >> 16) & 1u)) >> 16;
        if ((u & 0x7f800000u) == 0x7f800000u || (h & 0x7f80u) == 0x7f80u) return -1;
        out[i] = (uint16_t)h;
    }
    return 0;
}
#endif
