// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* The step on four GPUs: code objects, buffers, pointer tables and the callbacks of the bridge on the KFD runtime
 * (arch/gfx1250/runtime/kfd_mgpu.asm).
 *
 *   1. step1_gpu4_init() fails if a weight, KV pool, index, rotation table or Engram pointer is 0 or too small.
 *   2. The nine code objects (target and draft of four ranks, copy kernel) are listed in one manifest and checked by SHA-256.
 *      One object set per process.
 *   3. Every page number is checked against main_pages before it is uploaded.
 *   4. No rank is started when an earlier enqueue lost a packet (g_mgpu_fatal).
 *   5. The receive buffers are fine-grained coherent peer memory. Without kfd_mgpu_alloc_vram_p2p_fine or cluster packets
 *      init fails, there is no fallback.
 *   6. 4 KiB guard pages (0xA5) lie before and after every buffer; step1_gpu4_check_guards() compares them.
 *   7. Code objects with relocations are refused.
 *   8. The copy kernel reads the verdict from device memory (C1Tp.outsl), never from the host copy.
 */
#ifndef DSV41_STEP1_GPU4_H
#define DSV41_STEP1_GPU4_H

#include "step1_c1.h"
#include "step1_serve_bridge.h"
#include "step1_wt_kfd.h"
#include "step1_hi_kfd.h"

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    STEP1_GPU4_RANKS       = 4u,
    STEP1_GPU4_PARTS       = 2u,        /* 0 = target, 1 = draft */
    STEP1_GPU4_EXEC_GUARD  = 32768u,    /* 32 KiB tail guard for gfx1250 instruction prefetcher */
    STEP1_GPU4_BUF_GUARD   = 4096u,     /* 4 KiB mapped guard before & after every device buffer */
    STEP1_GPU4_GUARD_BYTE  = 0xA5u,     /* guard fill byte */
    STEP1_GPU4_KARG_STRIDE = 128u,      /* 64 B aligned kernarg slot per part */
#if STEP1_TP == 8
    STEP1_GPU4_MAX_BUFS    = 320u,      /* per-rank buffer ledger capacity (incl. bank 1 overlap buffers) */
#else
    STEP1_GPU4_MAX_BUFS    = 256u,
#endif
    STEP1_GPU4_OWNERS      = 4u,        /* compressed KV owners: layers 2, 8, 14, 20 */
    STEP1_GPU4_SELECTORS   = 8u         /* index selectors: layers 2, 8, 14, 20, 24, 28, 32, 36 */
};

/* Memory class policy (enforced: recv alone uses STEP1_GPU4_MEM_FINE_P2P). */
typedef enum {
    STEP1_GPU4_MEM_COARSE_VRAM   = 0, /* KFD_ALLOC_VRAM_PUBLIC (0xB0000001), local GPU */
    STEP1_GPU4_MEM_FINE_P2P      = 1, /* KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_COHERENT (0xB4000001), NOT uncached */
    STEP1_GPU4_MEM_EXEC_VRAM     = 2, /* KFD_ALLOC_VRAM_EXEC (0xF0000001), local GPU */
    STEP1_GPU4_MEM_HOST_COHERENT = 3  /* kfd_mgpu_alloc_shared (KFD_ALLOC_GTT_COHERENT) */
} Step1Gpu4MemClass;

/* Callbacks into the KFD multi-GPU runtime (arch/gfx1250/runtime/kfd_mgpu.asm). */
typedef struct {
    void *(*alloc_vram_coarse)(void *ctx, int gpu, size_t bytes);
    void *(*alloc_vram_fine_p2p)(void *ctx, int gpu, size_t bytes);
    void *(*alloc_vram_exec)(void *ctx, int gpu, size_t bytes);
    void *(*alloc_host_coherent)(void *ctx, size_t bytes);
    int   (*enqueue_cluster)(void *ctx, int gpu, void *desc_va, void *karg_va,
                             uint32_t grid_x, uint32_t block_x_packed, uint32_t lds_bytes);
    int   (*enqueue_sys)(void *ctx, int gpu, void *desc_va, void *karg_va,
                         uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
    void  (*kick_all)(void *ctx);
    int   (*sync_all)(void *ctx);
    int   (*has_cluster_packets)(void *ctx); /* checked at init: must return 1 */
    int   (*has_p2p_fine)(void *ctx);        /* checked at init: must return 1 (no fallback) */
    int   (*is_fatal)(void *ctx);            /* checked before kick_all(): non-zero aborts kick */
    int   is_live_gpu;                       /* 1 on real hardware; 0 on CPU stand-in */
#if STEP1_TP == 8
    /* Gives the four zeroed receive buffers to the other process and gets its four: peer[g][p] = the address of its rank p
     * in the address space of GPU g. All of it before any table is filled. */
    int (*share_recv)(void *ctx, const int gpu_map[4], const uint64_t recv[4], uint64_t peer[4][4], char *err, size_t cap);
    /* Between the doorbells and the wait: opens the start gate (or tells the other process that this one is launched). */
    int (*ring)(void *ctx);
    int rank0;                               /* step rank of this process's first GPU: 0 or 4 */
#endif
} Step1Gpu4KfdOps;

/* Parsed & validated ELF64 code object loaded into executable VRAM on one GPU. */
typedef struct {
    uint8_t  sha256[32];
    void    *base_va;             /* executable VRAM base */
    void    *desc_va;             /* body_0.kd (64 B amdhsa_kernel_descriptor_t) */
    uint64_t image_bytes;         /* total mapped PT_LOAD span */
    uint64_t alloc_bytes;         /* image_bytes aligned + STEP1_GPU4_EXEC_GUARD */
    uint32_t group_seg_fixed;     /* desc[0..3] */
    uint32_t private_seg_fixed;   /* desc[4..7], must be 0 */
    uint32_t kernarg_size;        /* desc[8..11], must be C1_ARG_BYTES (76) */
    uint32_t reqd_wg_x;           /* from .note (512) */
    uint32_t max_flat_wg;         /* from .note (>= 512) */
    uint32_t lds_bytes;           /* C1_LDS (315,920) */
    uint32_t grid_wgs;            /* C1_GROUPS (256) */
    uint32_t block_x;             /* C1_THREADS (512) */
    uint32_t cluster_x;           /* C1_CLUSTER (16) */
    int      rank;
    int      is_draft;
} Step1Gpu4Obj;

/* Single allocation ledger entry with leading + trailing 4 KiB mapped guards. */
typedef struct {
    char              name[24];
    uint8_t          *raw_ptr;          /* base of leading 4 KiB guard (NULL if unguarded) */
    uint8_t          *ptr;              /* usable payload VA (4 KiB aligned) */
    size_t            bytes;            /* requested payload size */
    size_t            tail_guard_bytes; /* (align4k(bytes) - bytes) + STEP1_GPU4_BUF_GUARD */
    Step1Gpu4MemClass mem_class;
    int               has_guards;       /* 1 if leading & trailing 0xA5 guards are mapped */
} Step1Gpu4Buf;

/* External zero-copy shared KV/index/RoPE/weight VAs and exact byte sizes for one rank.
 * Every required pointer must be non-zero with sufficient *_bytes (no dummy fallback). */
typedef struct {
    /* Shared main FP4 KV & FP4 index planes (4 owners: layers 2, 8, 14, 20; rpp={8,8,8,16}) */
    uint32_t main_pages;                           /* physical main KV page pool capacity (1..C1_BCOLS) */
    uint64_t kmd[STEP1_GPU4_OWNERS];               /* [main_pages * rpp][256] E2M1 */
    uint64_t kmd_bytes[STEP1_GPU4_OWNERS];
    uint64_t kms[STEP1_GPU4_OWNERS];               /* [main_pages * rpp][32]  E4M3 */
    uint64_t kms_bytes[STEP1_GPU4_OWNERS];
    uint64_t iplane[STEP1_GPU4_OWNERS];            /* [main_pages * rpp][64]  FP4 index */
    uint64_t iplane_bytes[STEP1_GPU4_OWNERS];
    uint64_t iscale[STEP1_GPU4_OWNERS];            /* [main_pages * rpp][4]   E8M0 index scale */
    uint64_t iscale_bytes[STEP1_GPU4_OWNERS];

    /* Separate BF16 RoPE tables: [rope_rows][32] uint16_t = 64 B/pos each */
    uint32_t rope_rows;
    uint64_t rope_window_cos, rope_window_cos_bytes;
    uint64_t rope_window_sin, rope_window_sin_bytes;
    uint64_t rope_global_cos, rope_global_cos_bytes;
    uint64_t rope_global_sin, rope_global_sin_bytes;

    /* Per-layer weights & exact byte sizes (rows 0..39 target n_exp=384, 40..42 draft n_exp=128) */
    uint64_t layer_w[43][C1_L_COUNT];
    uint64_t layer_w_bytes[43][C1_L_COUNT];

    /* Global & draft tail weights & exact byte sizes */
    uint64_t emb, emb_bytes;
    uint64_t noise, noise_bytes;
    uint64_t hw, hw_bytes;
    uint64_t mw1, mw1_bytes;
    uint64_t mw2, mw2_bytes;
    uint64_t norm, norm_bytes;
    uint64_t dnorm, dnorm_bytes;
    uint64_t mpw, mpw_bytes;
    uint64_t mps, mps_bytes;
    uint64_t mnw, mnw_bytes;
    uint64_t wkv[3], wkv_bytes[3];
    uint64_t wks[3], wks_bytes[3];
    uint64_t knw[3], knw_bytes[3];

    /* Engram host-pinned tables (shared across all 4 ranks, L1 and L14) */
    uint64_t eng_table_w[2], eng_table_w_bytes[2];
    uint64_t eng_table_s[2], eng_table_s_bytes[2];
    int64_t  eng_mult[2][4];
    int64_t  eng_primes[2][24];
    int64_t  eng_offsets[2][24];
    int64_t  eng_pad_id[2];
    int64_t  eng_row0[2];
} Step1Gpu4ExtRank;

/* Per-rank 4-GPU context. */
typedef struct {
    int            rank;
    int            gpu;
    Step1Gpu4Obj   obj[STEP1_GPU4_PARTS]; /* 0 = target, 1 = draft */
    Step1Gpu4Buf   bufs[STEP1_GPU4_MAX_BUFS];
    uint32_t       n_bufs;
    C1Fp           fp_host;
    C1Tp           tp_host;
    C1Ctx          cx_host;
#if STEP1_TP == 8
    C1Fp           fp_host_b1;
    C1Tp           tp_host_b1;
    C1Ctx          cx_host_b1;
#endif
    uint8_t       *karg_va[STEP1_GPU4_PARTS]; /* device kernarg slots (COARSE_VRAM) */
    C1Outputs     *outh;                      /* coherent host GTT (4096 B) */
    uint64_t       bytes_by_class[4];         /* accounting per Step1Gpu4MemClass */
    uint32_t       fine_p2p_count;            /* must be strictly 1 (recv only) */
} Step1Gpu4Rank;

/* Top-level 4-GPU single-launch runtime context. */
typedef struct {
    int              initialized;
    int              allow_peer_gpu_writes; /* must be 0 unless explicitly cleared on 4-GPU machine */
    int              check_guards_on_sync;  /* 1 (default): verify all 4 KiB buffer guards after each sync */
    int              fast_host;             /* 1: AVX2 streaming zero/put + deferred sfence before enqueue */
    int              stream_dirty;          /* 1 while non-temporal stores await _mm_sfence() */
    uint32_t         num_slots;             /* SWA/comp ring slots (1..8) */
    uint32_t         main_pages;            /* validated main KV page capacity (bounds every btab entry) */
    uint32_t         rope_rows;             /* validated RoPE row count (>= max_pos) */
    float            attn_scale;
    int              gpu_map[STEP1_GPU4_RANKS];
#if STEP1_TP == 8
    uint64_t         peer_recv[4][4];       /* [local GPU of rank r][rank p of the other process] */
    int              wait_failed;           /* a wait behind the doorbells failed: a launch may still run */
#endif
    Step1Gpu4KfdOps  kfd;
    void            *kfd_ctx;
    Step1Gpu4Rank    rk[STEP1_GPU4_RANKS];
    Step1WtKfdCtx    wt_kfd;                /* loaded step1_wt_copy_kernel on all 4 ranks */
    Step1HiKfdCtx    hi_kfd;                /* optional loaded step1_hi_copy_kernel on all 4 ranks */
    Step1BridgeRank  bridge_ranks[STEP1_GPU4_RANKS];
    Step1BridgeOps   bridge_ops;
    void           (*after_kick)(void *ctx);  /* optional: runs between the doorbells and the wait (early tokens) */
    void            *after_kick_ctx;
    uint64_t         dispatches_target;
    uint64_t         dispatches_wt;
    uint64_t         dispatches_hi;
    uint64_t         dispatches_draft;
    uint64_t         guard_checks_passed;
#if STEP1_TP == 8
    uint8_t          enqueue_state[STEP1_GPU4_RANKS];   /* 0=idle, 1=target queued, 2=target+draft queued */
    int              stop_latched;                      /* STOP_DANGER guard: terminal no-kick on host STOP or enqueue/sync fault */
#endif
} Step1Gpu4Ctx;

/* Manifest entry for one of the 8 rank objects (expected_sha256_hex is MANDATORY). */
typedef struct {
    const char *path;
    const char *expected_sha256_hex; /* REQUIRED 64-hex or 12-hex SHA-256 string (NULL/empty fails) */
    int         rank;                /* 0..3 */
    int         is_draft;            /* 0 = target, 1 = draft */
} Step1Gpu4ObjSpec;

/* Parsed 9-object release manifest (8 rank target/draft code objects + 1 wt_copy code object).
 * Loaded from a single required file, so another object set
 * needs no change of the code, only a new process. */
typedef struct {
    char             obj_paths[STEP1_GPU4_RANKS * STEP1_GPU4_PARTS][512];
    char             obj_shas[STEP1_GPU4_RANKS * STEP1_GPU4_PARTS][65];
    Step1Gpu4ObjSpec objs[STEP1_GPU4_RANKS * STEP1_GPU4_PARTS];
    char             wt_path[512];
    char             wt_sha[65];
    char             set_sha256[65]; /* SHA-256 fingerprint over all 9 required hashes */
} Step1Gpu4Manifest;

/* Load and strictly validate a 9-entry object manifest file (<role> <64-hex-sha256> <path>).
 * Required roles: r0_target, r0_draft, r1_target, r1_draft, r2_target, r2_draft, r3_target,
 * r3_draft, wt_copy. Relative rank paths resolve under obj_dir (if non-empty) else manifest dir;
 * relative wt_copy path resolves under wt_dir (if non-empty) else manifest dir. */
int step1_gpu4_load_manifest(const char *manifest_path, const char *obj_dir, const char *wt_dir,
                             Step1Gpu4Manifest *out, char *err, size_t err_cap);

/* Convert server interleaved RoPE table (dsv41_rope_table: float[max_pos][64], 256 B/pos,
 * pairs (cos, sin)) into separate BF16 [max_pos][32] (64 B/pos each) for rope_{window,global}_{cos,sin}
 * and optional f32 [max_pos][32] (128 B/pos each) for draft ctx_rcos/ctx_rsin. */
int step1_gpu4_split_rope_table(const float *interleaved_256b, uint32_t max_pos,
                                uint16_t *cos_bf16_out, uint16_t *sin_bf16_out,
                                float *cos_f32_out, float *sin_f32_out);

/* Query minimum required byte size for layer weight (layer 0..42, key index 0..C1_L_COUNT-1).
 * Returns 0 if key is not a required external layer weight on that layer. */
uint64_t step1_gpu4_min_layer_weight_bytes(int layer, int key_idx);
#if STEP1_TP == 8
void step1_gpu4_sha256(const void *p, size_t n, char hex[65]);
#endif

/* Memory budget summary for weights (shared vs derived) and step buffers, per GPU rank. */
typedef struct {
    uint64_t shared_host_engram_bytes;   /* 202.76 GB host RAM shared zero-copy */
    uint64_t shared_vram_weights_bytes;  /* ~1.82 GB/rank VRAM shared zero-copy from Dsv41Model */
    uint64_t derived_routed_moe_bytes;   /* 82.22 GB/rank repacked 16-row FP4 routed experts */
    uint64_t derived_other_weights_bytes;/* 2.73 GB/rank emb + shplane + wqkv + hc_hilo + hw + gatef + comp */
    uint64_t step_fine_p2p_bytes;        /* 29.36 MB/rank (recv, +8 KiB guards) */
    uint64_t step_coarse_vram_bytes;     /* scratch + inputs + 43 SWA rings + 4 comp rings + tables + guards */
    uint64_t step_exec_vram_bytes;       /* target + draft + wt_copy code objects + guards */
    uint64_t step_host_coherent_bytes;   /* outh (4096 B) */
} Step1Gpu4MemSummary;

/* ---- ELF64 code object parsers & validators (mandatory SHA-256, 0-reloc, 0-scratch, gfx1250) ---- */
int step1_gpu4_load_object(const Step1Gpu4KfdOps *kfd, void *kfd_ctx, int gpu,
                          const Step1Gpu4ObjSpec *spec, Step1Gpu4Obj *out,
                          char *err, size_t err_cap);

/* Verify a target or draft object and read its weight layout from the same bytes. */
int step1_gpu4_verify_kernel(const char *path, const char *expected_sha256_hex, int draft,
                             int *tile16, char *err, size_t err_cap);

/* Verify raw ELF64 code object file SHA-256 (mandatory) and zero relocations (used for wt_copy code object).
 * If digest_out is non-NULL, writes the computed 32-byte SHA-256 digest. */
int step1_gpu4_verify_object(const char *path, const char *expected_sha256_hex,
                                 uint8_t digest_out[32], char *err, size_t err_cap);

/* ---- 4-GPU initialization, strict external validation, wt_copy load, guarded alloc, walk ---- */
/* Enforces one object set per process: once an object set has been initialized in this process,
 * attempting to initialize a different 9-object SHA-256 set returns -1 (start a new process). */
int step1_gpu4_init(Step1Gpu4Ctx *ctx,
                    const Step1Gpu4KfdOps *kfd, void *kfd_ctx,
                    const int gpu_map[STEP1_GPU4_RANKS],
                    const Step1Gpu4ObjSpec objs[STEP1_GPU4_RANKS * STEP1_GPU4_PARTS],
                    const char *wt_obj_path, const char *wt_expected_sha256_hex,
                    const Step1Gpu4ExtRank ext[STEP1_GPU4_RANKS],
                    uint32_t num_slots, float attn_scale,
                    int allow_peer_gpu_writes,
                    char *err, size_t err_cap);

/* Optional 1-launch GPU handoff-in copy kernel loader (call after step1_gpu4_init, before bind_bridge). */
int step1_gpu4_init_hi_copy(Step1Gpu4Ctx *ctx,
                            const char *hi_obj_path, const char *hi_expected_sha256_hex,
                            char *err, size_t err_cap);

/* Preferred entry point: loads the required 9-object manifest file and calls step1_gpu4_init(). */
int step1_gpu4_init_manifest(Step1Gpu4Ctx *ctx,
                             const Step1Gpu4KfdOps *kfd, void *kfd_ctx,
                             const int gpu_map[STEP1_GPU4_RANKS],
                             const char *manifest_path, const char *obj_dir, const char *wt_dir,
                             const Step1Gpu4ExtRank ext[STEP1_GPU4_RANKS],
                             uint32_t num_slots, float attn_scale,
                             int allow_peer_gpu_writes,
                             char *err, size_t err_cap);

/* Verify leading + trailing 4 KiB 0xA5 guards on every guarded buffer across all 4 ranks.
 * Returns 0 if intact, >0 corrupted guard count (and populates err with first offender). */
int step1_gpu4_check_guards(Step1Gpu4Ctx *ctx, char *err, size_t err_cap);

/* Clear format-sensitive tagged buffers (ypart, qr8, cyc, recv) across all 4 ranks on
 * code-object format switch and mark bridge cyc_dirty. Returns 0 on success. */

int step1_gpu4_clear_format_bufs(Step1Gpu4Ctx *ctx, Step1ServeBridge *bridge);

/* Walk every non-value pointer in all 4 ranks' C1Fp/C1Tp/C1Ctx tables + wt_copy/outsl wiring.
 * Returns 0 if all valid, >0 bad count. */
int step1_gpu4_walk_tables(const Step1Gpu4Ctx *ctx, const Step1Gpu4ExtRank ext[STEP1_GPU4_RANKS],
                           char *err, size_t err_cap);

/* Populate Step1ServeBridge using ctx's 4-rank KFD ops (including enqueue_wt_copy) & ring views.
 * Also validates max_pos <= ctx->rope_rows. */
int step1_gpu4_bind_bridge(Step1Gpu4Ctx *ctx, Step1ServeBridge *bridge,
                           int enabled, int kv4_active, uint32_t max_reqs, uint32_t max_pos);

/* Compute exact per-rank memory summary (shared vs derived weights + step buffers). */
void step1_gpu4_mem_summary(const Step1Gpu4Ctx *ctx, Step1Gpu4MemSummary *out);

/* Return real KFD multi-GPU ops (weak-linked to kfd_mgpu_*; missing p2p_fine/cluster_packets fail at init). */
Step1Gpu4KfdOps step1_gpu4_real_kfd_ops(void);

#ifdef __cplusplus
}
#endif
#endif /* DSV41_STEP1_GPU4_H */
