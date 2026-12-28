// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Loads step1_hi_copy_kernel on the four GPUs and queues it (enqueue_hi_copy).
 */
#ifndef DSV41_STEP1_HI_KFD_H
#define DSV41_STEP1_HI_KFD_H

#include "step1_serve_bridge.h"
#include "step1_wt_kfd.h"

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    STEP1_HI_KFD_EXEC_GUARD = 32768u, /* 32 KiB prefetcher tail guard */
    STEP1_HI_KFD_KARG_BYTES = 8u      /* single const Step1HiDesc* pointer */
};

typedef struct {
    int       gpu;
    void     *code_base_va;
    void     *desc_va;         /* 64 B aligned step1_hi_copy_kernel.kd */
    void     *hi_desc_va;      /* COARSE VRAM Step1HiDesc slot (4 KiB aligned) */
    void     *karg_va;         /* COARSE VRAM 8-byte kernarg slot (64 B aligned) */
    uint64_t  image_bytes;
    uint32_t  group_seg_fixed; /* must be 0 */
    uint32_t  priv_seg_fixed;  /* must be 0 */
    uint32_t  kernarg_size;    /* must be 8 */
    uint32_t  max_flat_wg;     /* must be >= 64 */
} Step1HiKfdRank;

typedef struct {
    int             initialized;
    Step1WtKfdOps   kfd;
    void           *kfd_ctx;
    Step1HiKfdRank  rk[STEP1_BR_RANKS];
    uint64_t        dispatches;
    char            sha256_hex[65];
} Step1HiKfdCtx;

/* Load & validate hi_copy.co on all 4 GPUs (0 relocs, 0 LDS, 0 scratch,
 * optional exact 64-hex SHA-256 check) and allocate hi_desc/karg buffers. */
int step1_hi_kfd_init(Step1HiKfdCtx *ctx,
                      const Step1WtKfdOps *kfd, void *kfd_ctx,
                      const int gpu_map[STEP1_BR_RANKS],
                      const char *obj_path,
                      const char *expected_sha256_hex,
                      char *err, size_t err_cap);

/* Step1BridgeOps.enqueue_hi_copy callback: writes 8-byte kernarg and dispatches 175 WGs x 64 threads
 * via enqueue_sys (barrier=1, acq=SYSTEM, rel=SYSTEM, 0 LDS). */
int step1_hi_kfd_enqueue(void *vctx, int rank, uint64_t hi_desc_va);

#ifdef __cplusplus
}
#endif
#endif /* DSV41_STEP1_HI_KFD_H */
