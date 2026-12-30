/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
/* M2 single-launch step loader, HIP memory helpers, XNACK/scratch checks, and cluster launch interface (gfx1250).
 *
 * Pairs directly with step1_c1.h (C1Args 76-byte kernarg block) and c1_mem.h
 * (step1_mem_dev/host/free/put/get/zero, step1_start, step1_poll) for
 * ref_c1_a and loopback NL=1..40 rank-0 target/draft code objects
 * (grid 256 WGs x 512 threads, cluster 16, dynamic LDS 315,920 B,
 * private scratch 8-12 B/lane on target and 0 B/lane on draft).
 *
 * Uses HIP (hipModuleLoadData + hipModuleGetFunction + hipDrvLaunchKernelEx with
 * hipLaunchAttributeClusterDimension=16, sharedMemBytes=315920) so HIP automatically
 * provisions queue scratch backing and works cleanly under rocprofv3 ATT.
 */
#ifndef DSV41_STEP1_LAUNCH_H
#define DSV41_STEP1_LAUNCH_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    STEP1_CODE_OFF            = 256u,
    STEP1_KD_BYTES            = 64u,
    STEP1_TAIL_PAD            = 4096u,
    STEP1_MAX_LDS_GFX1250     = 327680u, /* 320 KiB per WGP on gfx1250 */
    STEP1_MAX_CLUSTER         = 16u,
    STEP1_MAX_BLOCK           = 1024u,
    STEP1_REF_C1_GRID_WGS     = 256u,
    STEP1_REF_C1_BLOCK_X      = 512u,
    STEP1_REF_C1_CLUSTER      = 16u,
    STEP1_REF_C1_LDS          = 315920u,
    STEP1_REF_C1_KA_BYTES     = 76u,
    STEP1_REF_C1_TGT_PRIV     = 8u,
    STEP1_REF_C1_TGT_MAX_PRIV = 256u,    /* accepts 8 B (NL=2..40), 12 B (NL=1), or 0 B (zero-spill) */
    STEP1_REF_C1_DRF_PRIV     = 0u,
    STEP1_SCRATCH_DEFAULT_BPL = 256u
};

/* Validated code object descriptor, launch geometry, and HIP handles. */
typedef struct {
    void    *desc_va;          /* optional KFD exec VRAM descriptor VA (NULL in HIP mode) */
    uint64_t code_va;          /* optional KFD code VA (0 in HIP mode) */
    uint32_t code_bytes;       /* FUNC symbol size */
    uint32_t alloc_bytes;      /* ELF file size */
    uint32_t lds_fixed;        /* KD +0x00 group_segment_fixed_size */
    uint32_t lds_dynamic;      /* launch sharedMemBytes (must be >= lds_fixed, <= 320 KiB) */
    uint32_t scratch_per_lane; /* KD +0x04 private_segment_fixed_size */
    uint32_t kernarg_bytes;    /* KD +0x08 kernarg_size */
    uint32_t rsrc3;            /* KD +0x2C COMPUTE_PGM_RSRC3 */
    uint32_t rsrc1;            /* KD +0x30 COMPUTE_PGM_RSRC1 */
    uint32_t rsrc2;            /* KD +0x34 COMPUTE_PGM_RSRC2 */
    uint16_t kprop;            /* KD +0x38 kernel_code_properties (must be 0x0408) */
    uint32_t e_flags;          /* ELF e_flags (0x449: gfx1250, xnack any, sramecc any) */
    uint32_t grid_wgs;         /* number of workgroups (256) */
    uint32_t block_x;          /* threads per workgroup (512) */
    uint32_t cluster_x;        /* workgroups per cluster (16; 0/1 = plain dispatch) */
    uint8_t  sha256[32];       /* SHA-256 of loaded .hsaco file */
    void    *hip_module;       /* hipModule_t (opaque) */
    void    *hip_func;         /* hipFunction_t (opaque) */
    void    *code_buf;         /* host ELF buffer passed to hipModuleLoadData (retained until process exit) */
    size_t   code_buf_bytes;   /* size of code_buf in bytes */
} Step1Kernel;

/* Scratch backing parameters (ROCr gfx1250 encoding, used for M3 direct KFD queue setup and audit). */
typedef struct {
    uint64_t scratch_va;
    uint64_t scratch_bytes;
    uint32_t bytes_per_lane;
    uint32_t waves_per_se;
    uint32_t wavesize_granules;
    uint32_t compute_tmpring;
    uint32_t srd[4];
    uint32_t num_xccs;
    uint32_t num_ses;
} Step1ScratchInfo;

/* ----------------------------------------------------------------------------
 * Runtime initialization, XNACK safety guard, and cleanup.
 *
 * - Verifies HSA_XNACK is unset or "0" (refuses HSA_XNACK=1 for xnack-off codegen).
 * - Verifies /sys/module/amdgpu/parameters/noretry != 0.
 * - Initializes HIP on single visible gfx1250 (!xnack+) device and creates a
 *   non-blocking stream + completion event (for step1_start / step1_poll).
 * - Pass max_bytes_per_lane=0 for default headroom (256 B/lane, covering both
 *   8 B/lane NL=2..40 and 12 B/lane NL=1).
 * ---------------------------------------------------------------------------- */
int step1_runtime_init_scratch(int gpu, uint32_t max_bytes_per_lane,
                               Step1ScratchInfo *info_out, char *err, size_t err_sz);
int step1_enable_p2p(int ngpu, char *err, size_t err_sz);

/* Clean shutdown: destroys event/stream; caller should unload kernels and free memory before calling. */
void step1_runtime_fini(void);

/* Pure calculation helper (CPU-testable without a GPU) matching ROCr gfx1250 rules. */
int step1_calc_scratch_cfg(uint64_t scratch_va, uint32_t bytes_per_lane,
                           uint32_t num_cus, uint32_t max_waves_per_cu,
                           uint32_t num_ses, uint32_t num_xccs,
                           Step1ScratchInfo *out);

/* Device memory allocation flavor matching reference runtime types on gfx1250:
 *   - STEP1_MEM_DEFAULT:     normal cached VRAM (hipMalloc) -> weights, KV/index/comp pool, tables, scratch, cnt.
 *   - STEP1_MEM_FINEGRAINED: fine-grained coherent VRAM (hipDeviceMallocFinegrained) -> peer recv buffer.
 *   - STEP1_MEM_UNCACHED:    uncached VRAM (hipDeviceMallocUncached) -> diagnostic/legacy only (slow peer visibility).
 */
typedef enum {
    STEP1_MEM_DEFAULT     = 0,
    STEP1_MEM_FINEGRAINED = 1,
    STEP1_MEM_UNCACHED    = 2
} Step1MemType;

/* Typed device allocation (4 KiB aligned; *host = NULL unless BAR-mapped).
 * Free with step1_mem_free(). Existing step1_mem_dev() defaults to fine-grained for compatibility. */
void *step1_mem_dev_typed(int gpu, size_t bytes, Step1MemType mem_type, void **host);

/* Returns opaque hipStream_t used by launches (NULL if not initialized). */
void *step1_get_stream(void);

/* ----------------------------------------------------------------------------
 * Code object loader (.hsaco ELF64 AMDGPU -> ELF validation + hipModuleLoadData/GetFunction).
 *
 * - Rejects relocations, missing symbol / symbol.kd, bad entry offset, bad
 *   kprop (must be 0x0408), bad rsrc2, LDS > 320 KiB, cluster_x > 16, or
 *   grid_wgs % cluster_x != 0.
 * - step1_load_ref_c1_a_target accepts scratch_per_lane in [0, 256] (covers
 *   8 B/lane for ref_c1_a / NL=2..40, 12 B/lane for NL=1, and 0 B/lane zero-spill).
 * ---------------------------------------------------------------------------- */
int step1_load_hsaco(int gpu, const char *hsaco_path, const char *symbol,
                     uint32_t lds_dynamic, uint32_t grid_wgs,
                     uint32_t block_x, uint32_t cluster_x,
                     Step1Kernel *out, char *err, size_t err_sz);

int step1_load_ref_c1_a_target(int gpu, const char *hsaco_path,
                               Step1Kernel *out, char *err, size_t err_sz);
int step1_load_ref_c1_a_draft(int gpu, const char *hsaco_path,
                              Step1Kernel *out, char *err, size_t err_sz);
void step1_unload(Step1Kernel *k);

/* ----------------------------------------------------------------------------
 * AQL ext-dispatch packet builder (pure CPU, matches hsa_amd_ext_kernel_dispatch_packet_t)
 * and guarded HIP launch + sync.
 *
 * Non-blocking launch + poll + memory helpers are declared in c1_mem.h and
 * implemented in step1_launch.c:
 *   step1_mem_dev, step1_mem_host, step1_mem_free,
 *   step1_mem_put, step1_mem_get, step1_mem_zero,
 *   step1_start, step1_poll.
 * ---------------------------------------------------------------------------- */
int step1_build_dispatch_pkt(const Step1Kernel *k, uint64_t kernarg_va,
                             uint16_t aql_hdr_flags, uint8_t pkt64[64],
                             char *err, size_t err_sz);

/* Guarded launch onto `gpu` via hipDrvLaunchKernelEx (cluster > 1) or hipModuleLaunchKernel.
 * - `kernarg_host` points to the host-side 76-byte C1Args struct (8-byte aligned, non-null).
 * - Refuses if step1_runtime_init_scratch() was not called or k->scratch_per_lane exceeds configured.
 * - `sys_fence` is accepted for API compatibility (HIP enforces stream barrier semantics).
 */
int step1_enqueue(int gpu, const Step1Kernel *k, const void *kernarg_host,
                  int sys_fence, char *err, size_t err_sz);

/* Synchronize the launch stream (0 ok, <0 error). */
int step1_kick_and_sync(void);

#ifdef __cplusplus
}
#endif
#endif /* DSV41_STEP1_LAUNCH_H */
