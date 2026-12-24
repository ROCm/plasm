// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Loader and enqueue_wt_copy callback of the copy kernel on the KFD runtime.
 *
 * Loads the code object into executable VRAM on all 4 ranks,
 * allocates per-rank coarse-VRAM Step1WtDesc and 8-byte kernarg buffers, and dispatches
 * step1_wt_copy_kernel via kfd_mgpu_enqueue_sys (AQL header 0x1502: barrier=1 behind target,
 * acquire_fence=SYSTEM, release_fence=SYSTEM) on the same AQL queue so kick_and_sync() waits
 * for completion before returning.
 */
#ifndef DSV41_STEP1_WT_KFD_H
#define DSV41_STEP1_WT_KFD_H

#include "step1_serve_bridge.h"

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    STEP1_WT_KFD_EXEC_GUARD = 32768u, /* 32 KiB prefetcher tail guard */
    STEP1_WT_KFD_KARG_BYTES = 8u      /* single const Step1WtDesc* pointer */
};

/* Minimal KFD runtime callbacks needed to load and enqueue step1_wt_copy_kernel. */
typedef struct {
    void *(*alloc_vram_coarse)(void *ctx, int gpu, size_t bytes);
    void *(*alloc_vram_exec)(void *ctx, int gpu, size_t bytes);
    /* Must emit a plain AQL dispatch packet with barrier=1, acq=SYSTEM, rel=SYSTEM (0x1502)
     * on the same queue as the target launch (or equivalent cross-queue barrier+sync). */
    int   (*enqueue_sys)(void *ctx, int gpu, void *desc_va, void *karg_va,
                         uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
} Step1WtKfdOps;

typedef struct {
    int       gpu;
    void     *code_base_va;
    void     *desc_va;         /* 64 B aligned step1_wt_copy_kernel.kd */
    void     *wt_desc_va;      /* COARSE VRAM Step1WtDesc slot (4 KiB aligned) */
    void     *karg_va;         /* COARSE VRAM 8-byte kernarg slot (64 B aligned) */
    uint64_t  image_bytes;
    uint32_t  group_seg_fixed; /* must be 0 */
    uint32_t  priv_seg_fixed;  /* must be 0 */
    uint32_t  kernarg_size;    /* must be 8 */
    uint32_t  max_flat_wg;     /* must be >= 64 */
} Step1WtKfdRank;

typedef struct {
    int             initialized;
    Step1WtKfdOps   kfd;
    void           *kfd_ctx;
    Step1WtKfdRank  rk[STEP1_BR_RANKS];
    uint64_t        dispatches;
} Step1WtKfdCtx;

/* Load & validate the code object on all 4 GPUs and allocate wt_desc/karg buffers. */
int step1_wt_kfd_init(Step1WtKfdCtx *ctx,
                      const Step1WtKfdOps *kfd, void *kfd_ctx,
                      const int gpu_map[STEP1_BR_RANKS],
                      const char *obj_path,
                      char *err, size_t err_cap);

/* Wire wt_desc_va into ranks[0..3] (verifying device outsl_va != 0 and != outh) and attach
 * step1_wt_kfd_enqueue as ops->enqueue_wt_copy with ops->wt_ctx = ctx. */
int step1_wt_kfd_bind_bridge(Step1WtKfdCtx *ctx,
                             Step1BridgeRank ranks[STEP1_BR_RANKS],
                             Step1BridgeOps *ops,
                             char *err, size_t err_cap);

/* Step1BridgeOps.enqueue_wt_copy callback: writes 8-byte kernarg and dispatches 46 WGs x 64 threads
 * via enqueue_sys (barrier=1, acq=SYSTEM, rel=SYSTEM, 0 LDS). */
int step1_wt_kfd_enqueue(void *vctx, int rank, uint64_t wt_desc_va);

/* Weak-linked real server KFD ops adapter (binds kfd_mgpu_alloc_vram + kfd_mgpu_enqueue_sys). */
Step1WtKfdOps step1_wt_kfd_real_ops(void);

#ifdef __cplusplus
}
#endif
#endif /* DSV41_STEP1_WT_KFD_H */
