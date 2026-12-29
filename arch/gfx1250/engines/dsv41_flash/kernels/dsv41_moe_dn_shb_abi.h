/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 *
 * Dsv41MoeDnSharedBArgs (224 B): Item B-DN kernarg ABI extending Dsv41MoeDnArgs (176 B)
 * and Dsv41MoeDnSharedArgs (208 B) to support BOTH:
 *   1. PAIR_RT_SHGU + B-DN (sh_mid_fp8 != 0): reads shared activations directly from
 *      contiguous B_SH_ACT ([sh_M, 640] FP8 + [sh_M, 20] UE8M0) produced by v3_sh_gu_swiglu.
 *   2. Full fused GU_SH + DN_SH (sh_mid_fp8 == 0): reads shared activations from B_MOE_ACT
 *      at slots [n_tasks .. n_tasks + ceil(sh_M/16) - 1], matching M <= 96 PL_FUSE_SHARED.
 */
#ifndef DSV41_MOE_DN_SHB_ABI_H
#define DSV41_MOE_DN_SHB_ABI_H

#include "dsv41_moe_abi.h"

typedef struct Dsv41MoeDnSharedBArgs {
    Dsv41MoeDnArgs base;        /* +0x00..+0xAF (176 B) */
    uint64_t       sh_w2_ptr;   /* +0xB0: [5120, 640] u8 E4M3FN row-major (K576 pad->640) */
    uint64_t       sh_w2s_ptr;  /* +0xB8: [160, 20] u8 UE8M0 (32x32 scales, cols 18..19=127) */
    uint32_t       sh_M;        /* +0xC0: 0 = routed-only; 1..1024 = active shared rows */
    uint32_t       sh_flags;    /* +0xC4: reserved (0) */
    uint64_t       sh_mid_fp8;  /* +0xC8: optional [sh_M, 640] u8 E4M3FN (B_SH_ACT); 0 = use base.mid_fp8 */
    uint64_t       sh_mid_scale;/* +0xD0: optional [sh_M, 20] u8 UE8M0 (B_SH_ACT); 0 = use base.mid_scale */
    uint64_t       _shb_pad;    /* +0xD8: 16-byte alignment pad -> 224 B total */
} Dsv41MoeDnSharedBArgs;

DSV41_MOE_STATIC_ASSERT(sizeof(Dsv41MoeDnSharedBArgs) == 224, dn_shb_size_224);
DSV41_MOE_STATIC_ASSERT(offsetof(Dsv41MoeDnSharedBArgs, sh_w2_ptr) == 0xB0, dn_shb_w2_off);
DSV41_MOE_STATIC_ASSERT(offsetof(Dsv41MoeDnSharedBArgs, sh_w2s_ptr) == 0xB8, dn_shb_w2s_off);
DSV41_MOE_STATIC_ASSERT(offsetof(Dsv41MoeDnSharedBArgs, sh_M) == 0xC0, dn_shb_m_off);
DSV41_MOE_STATIC_ASSERT(offsetof(Dsv41MoeDnSharedBArgs, sh_flags) == 0xC4, dn_shb_fl_off);
DSV41_MOE_STATIC_ASSERT(offsetof(Dsv41MoeDnSharedBArgs, sh_mid_fp8) == 0xC8, dn_shb_mid_off);
DSV41_MOE_STATIC_ASSERT(offsetof(Dsv41MoeDnSharedBArgs, sh_mid_scale) == 0xD0, dn_shb_mids_off);

static inline uint32_t dsv41_moe_dn_shb_groups(uint32_t sh_M, uint32_t sh_nr) {
    if (sh_M == 0U || sh_nr == 0U) return 0U;
    const uint32_t row_grp = 16U * sh_nr;
    return (sh_M + row_grp - 1U) / row_grp;
}

static inline uint32_t dsv41_moe_dn_shb_grid(uint32_t n_tasks_bound, uint32_t sh_M, uint32_t sh_nr, uint32_t H) {
    return (dsv41_moe_dn_shb_groups(sh_M, sh_nr) + n_tasks_bound) * (H >> 9);
}

#endif
