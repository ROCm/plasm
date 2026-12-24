/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * DSv4.1 Flash step planner (E3, Plasm, own source; freestanding C, no libc).
 *
 * Builds the per-rank launch list of one target decode/verify step at TP4 for
 * M rows (requests x verify rows): kernel, grid, block, LDS, and the symbolic
 * buffers each launch reads and writes. A workspace arena gives every buffer
 * an offset for the largest M. dsv41_plan_check() replays the list and rejects:
 * a read of a buffer that no earlier launch (or the step input) wrote, a launch
 * whose reads and writes overlap (ping-pong error), a Lamport slot reused by
 * consecutive all-reduces, kernel shape limits (router M, GEMM M tile, LDS).
 *
 * Kernel arguments are filled by per-kernel builders in a later revision; the
 * launch records already carry what the builders need (buffer ids, layer, M).
 */
#ifndef DSV41_STEP_PLAN_H
#define DSV41_STEP_PLAN_H
#include <stdint.h>
#include "dsv41_rows.h"   /* DSV41_ROWS */

#define PL_MAX_M        96          /* rows per step (16 requests x 6 verify rows) */
#define PL_MAX_M_BIG    DSV41_ROWS  /* 1024, or 2048 in the 2,048-row build: rows of a big step: mid-prefill chunks only (PL_MID_PREFILL, no logits) */
#define PL_SLAB         96          /* row tile of the big GEMM / router variants */
#define KC_SEAM_BIG     4096u       /* B_COUNTERS byte offsets of big steps: seam ceil(M/4) u32 (<= 1 KB) */
#define KC_GEMM_BIG     8192u       /* GEMM epilogue blocks x slabs (<= 768 u32 per slab) */
#define PL_LAYERS       40
#define PL_MAX_LAUNCH   1536
#define PL_MAX_RW       8
#define PL_LAMPORT_SLOTS 3

typedef enum {
    K_EMBED,          /* k_dsv41_embed: vocab-shard token gather -> f32 partial (all-reduced) */
    K_AR_PUSH,        /* dsv41_ar_push: f32 partial(s) -> bf16 Lamport inbox slots */
    K_HC_SEAM,        /* dsv41_hc_seam: hc_post + mixes + Sinkhorn + hc_pre + RMSNorm + MXFP8 */
    K_HC_POST,        /* seam split for Engram layers: hc_post only (hook, not built yet) */
    K_HC_MIX,         /* seam split for Engram layers: mixes + pre + norm (hook, not built yet) */
    K_ENGRAM_GATHER,  /* E2-4b: n-gram ids + host table rows of this rank's shard -> f32 partial (hook) */
    K_ENGRAM_PREP,    /* E2-4b: sum of the 4 inbox slots (all-reduce consumer) -> MXFP8 [M][6144] (hook) */
    K_ENGRAM_GATE,    /* E2-4b: wkv output + stream -> gated stream update (hook) */
    K_GEMM_M1, K_GEMM_M2, K_GEMM_M4, K_GEMM_M6,   /* MXFP8 GEMM, 16/32/64/96 rows */
    K_COMP_PROJ,      /* unused: the compressor projections run on the MXFP8 GEMM (W_COMP) */
    K_DUAL_QKV,       /* k_dsv41_dual_qkv_prep */
    K_Q_ROPE,         /* k_dsv41_q_rope_pack */
    K_CSA2,           /* k_dsv41_csa2_compress */
    K_INDEX_KEY,      /* k_dsv41_index_key */
    K_INDEX_IQW,      /* k_dsv41_index_iqw: index q (from qr_x) and head weights (from xn) */
    K_INDEX_H32,      /* k_dsv41_index_h32 */
    K_SELECT,         /* k_dsv41_select */
    K_ATTN,           /* k_dsv41_attn_a8w8_h16 */
    K_INV_ROPE,       /* k_dsv41_inv_rope_pack */
    K_TO_MXFP8,       /* k_dsv41_bf16_to_mxfp8 */
    K_ROUTER,         /* dsv41_router (M <= 96) */
    K_ROUTER_M16,     /* dsv41_router small build (M <= 16) */
    K_SWIGLU,         /* k_dsv41_shared_swiglu_pad */
    K_MOE_GU,         /* k_dsv41_moe_gu_w4a8 */
    K_MOE_DN,         /* k_dsv41_moe_dn_w4a8_k640 */
    K_HEAD,           /* k_dsv41_top_head(48): vocab shard + local greedy top-1 key (atomic max) */
    K_HEAD16,         /* k_dsv41_top_head (M <= 16) */
    K_TOP_EXCHANGE,   /* k_dsv41_top_exchange: TP4 max of the keys; clears LOGIT_TOP */
    K_TAP,            /* DSpark tap: S -> packed FP8 [M][15360] stage column block (layers 37..39) */
    K_ZERO,           /* fill a buffer with zeros before f32 atomic accumulation (hook) */
    K_ADVANCE,K_DNORM,K_DKV,K_BASE16,K_BASE,K_MARKOV,K_CONFIDENCE,
    K_MOE_GU_SH,      /* routed GU + implicit shared chunks (tasks n_tasks..n_tasks+ceil(M/16)-1, FP8 weights) */
    K_MOE_DN_SH,      /* routed DN mode 3 + implicit shared chunks; one push of moe_out */
    K_MOE_MONO,       /* k_dsv41_moe_mono_m16_e384: router + routed GU / DN + shared expert + push in one launch (target layers) */
    K_SELECT1,        /* k_dsv41_select1: all K_SELECT rounds of an index layer in one launch (index planner) */
    K_SELECT96,       /* k_dsv41_select96: the same for 8..96 rows (DSV41_SELECT96) */
    K_HEAD64,         /* k_dsv41_top_head64_*: K_HEAD16 with 64 columns per workgroup (DSV41_HEAD64) */
    K_BASE64,         /* k_dsv41_base_head64_*: K_BASE16 the same way */
    K_DRAFT_LOOP,     /* k_dsv41_draft_loop*: the five K_MARKOV + K_TOP_EXCHANGE rounds and K_CONFIDENCE in one launch */
    K_HEAD96M,        /* k_dsv41_top_head96_48_*: K_HEAD in one weight pass, 17..48 rows (DSV41_HEAD96) */
    K_HEAD96,         /* k_dsv41_top_head96_96_*: 49..96 rows */
    K_BASE96M,        /* k_dsv41_base_head96_48_*: K_BASE the same way */
    K_BASE96,         /* k_dsv41_base_head96_96_* */
    K_SEED_HEAD,      /* k_dsv41_seed_head: pure seed steps, M > 16: top of each run's last row only */
    K_ATTN_INV,       /* nonsplit H16, packed output and inverse rotation */
    K_GEMM_M32,       /* 4-wave 32x64 2D-tiled MXFP8 GEMM (M in 65..96 by default, fused epilogues, ks=1) */
    K_GEMM_K4,        /* 8-wave 32x32 in-LDS split-K MXFP8 GEMM (M in 65..96 by default, ks=1) */
    K_GEMM_K8,        /* 8-wave 16x32 in-LDS split-K MXFP8 GEMM (M <= 16, ks=1, any epilogue) */
    K_GEMM_K16,       /* 8-wave 16x16 in-LDS split-K MXFP8 GEMM (M <= 16, ks=1, EPI_NONE / EPI_PUSH) */
    K_GEMM_TDM5,      /* 4-wave 32x32 5-stage TDM MXFP8 GEMM (M in 17..96, ks=1, native compact ws) */
    K_GEMM_TDM0,      /* n32k4-scale GEMMs: K_GEMM_TDM0 + row of dsv41_gemm_tdm (M in 17..96, ks=1) */
    K_GEMM_TDM_END = K_GEMM_TDM0 + 8,   /* PL_TDM_ROWS */
    K_GEMM_C8 = K_GEMM_TDM_END, /* 8-workgroup cluster 16x32 split-K MXFP8 GEMM (M 2..16, WQKV_A plain f32, WO_A EPI_MXFP8) */
    K_WQB_IN,         /* k_dsv41_wqb_in: dual_qkv prep + WQ_B + q RoPE/MXFP8 in one launch (M <= 16) */
    K_GEMM_C512_0,    /* c512 cluster TDM MXFP8 GEMM: m32n64_k256_c4x2 (cl=8, mid-M gaps & M 128..512) */
    K_GEMM_C512_1,    /* c512 cluster TDM MXFP8 GEMM: m64n128_k256_c4x2 (cl=8, WO_A >512, WQ_B/WO_B 129..256) */
    K_GEMM_C512_2,    /* c512 cluster TDM MXFP8 GEMM: m64n128_k256_c4x1 (cl=4, WQKV_A/SH_GU >512) */
    K_GEMM_C512_3,    /* c512 cluster TDM MXFP8 GEMM: m128n128_k256_c4x2 (cl=8, WQ_B 257..512, WO_B 257..1024) */
    K_GEMM_C512_END = K_GEMM_C512_0 + 4,
    K_GEMM_ENG_128 = K_GEMM_C512_END, /* Engram LDS cluster TDM MXFP8 GEMM: m128n416f (M 384..512) */
    K_GEMM_ENG_256,   /* Engram LDS cluster TDM MXFP8 GEMM: m256n416f (M 513..1024) */
    K_GEMM_ENG_END = K_GEMM_ENG_128 + 2,
    K_GEMM_WOB_128X160 = K_GEMM_ENG_END, /* WO_B 128x160 K=256 cluster TDM c4x2 PUSH-only (M 513..1024) */
    K_HEAD_WIDE,      /* k_dsv41_top_head_wide: K_HEAD with 128 rows x 64 columns per workgroup (DSV41_HEAD_WIDE) */
    K_BASE_WIDE,      /* k_dsv41_base_head_wide: K_BASE the same way */
    K_COUNT
} Dsv41Kernel;

typedef enum {
    B_NONE = 0,
    /* step inputs (written by the host before the step) */
    B_TOKENS, B_POS, B_SWA_PIDS, B_COMP_ROWS, B_ROT, B_COUNTERS,
    /* persistent state (KV pools, written by earlier steps; read and appended) */
    B_SWA_KV, B_COMP_KV, B_INDEX_K, B_CSA2_PREV,
    /* hidden stream (ping-pong) and seam coefficients (ping-pong) */
    B_S0, B_S1, B_COEF0, B_COEF1,
    B_XB, B_XN, B_XQ,
    /* attention */
    B_HC_PART, B_LAMPORT_ERR,
    B_QKV_A, B_QR_X, B_Q_B, B_Q8, B_COMP_VG, B_LATENT, B_IDX_Q, B_IDX_W, B_IDX_SCORE, B_TOPK, B_ATTN_IDX,
    B_ATTN_OUT, B_WO_A_X, B_WO_A_OUT, B_WO_B_X, B_PARTIAL,
    /* MoE */
    B_ROUTER_PART, B_TOPK_IDS, B_TOPK_W, B_TASKS, B_SH_GU, B_SH_ACT, B_SH_OUT, B_MOE_ACT, B_MOE_OUT,
    /* TP all-reduce inboxes (one per slot) */
    B_INBOX0, B_INBOX1, B_INBOX2,
    /* head */
    B_LOGIT_TOP, B_TOP_IDS,
    /* Engram (layers 1, 14) and DSpark taps (layers 37..39) */
    B_ENG_PART, B_ENG_X, B_ENG_KV, B_TAP_X,
    B_DRUN,B_DKEEP,B_DNEXT,B_DDEST,B_DPOS,B_DMAP,B_DPROJ,B_DX,B_DKV,
    B_DROPE,B_DMAIN,B_DDIRECT,B_DNOISE,B_DLOGITS,B_DCONF,B_DTBOX,B_DERR,B_ENG_IDS,B_IDX_MERGE0,B_IDX_MERGE1,B_IDX_CAND,
    B_GEMM_PART,      /* K_GEMM_C8 partial sums; size 0 (not in the arena) while the opt-in is off */
    B_QKV_F,          /* WQKV_A output [16][1792] f32 for K_WQB_IN: overwritten, never accumulated, never zeroed */
    B_MOE_SYNC,       /* K_MOE_MONO counters + error word: zero between launches; size 0 while the opt-in is off */
    B_SEL_SYNC,       /* K_SELECT1 handshake: zero between launches; size 0 while the opt-in is off */
    B_SEL_PAIRS,      /* K_SELECT1 scratch */
    B_DLOOP,          /* K_DRAFT_LOOP sync block, written by all ranks; size 0 while the opt-in is off */
    B_COUNT
} Dsv41Buf;

typedef struct {
    uint16_t round;
    uint16_t kernel, layer;     /* layer 0..39, 40 = step prologue/epilogue */
    uint16_t lamport_slot;      /* K_AR_PUSH / seam consumer: inbox slot, else 0xFFFF */
    uint16_t n_rd, n_wr;
    uint16_t acc;               /* 1: wr[0] accumulates with f32 atomics (must be zero first) */
    uint16_t zrd;               /* bit r: the launch zeroes rd[r] after reading it (PL_FUSE_ZERO) */
    uint16_t epi_zero;          /* GEMM fused epilogue: wr[0] (the f32 block) is zero again at the end */
    uint8_t  rd[PL_MAX_RW], wr[PL_MAX_RW];
    uint32_t grid_wgs, block, lds, M;
    /* for the kernarg builders (dsv41_kargs.h) */
    uint8_t  wt;                /* Dsv41Weight id of the weights this launch reads (W_NONE = none) */
    uint8_t  epi;               /* GEMM fused epilogue mode (EPI_* of dsv41_gemm_epi.h), 0 = none */
    uint8_t  g_flags;           /* GEMM layout: PL_G_PLANAR, PL_G_SHARED_X */
    uint8_t  wt2;               /* second weight id (PL_FUSE_SHARED: W_SH8_GU / W_SH8_DN), else W_NONE */
    uint16_t wl;                /* layer of the weights (0..39, 40 = final / step level) */
    uint16_t cluster;           /* hardware cluster size in workgroups (0 / 1: plain dispatch); grid_wgs % cluster == 0 */
    uint32_t g_n, g_kp;         /* GEMM: N per group, K (padded) */
    uint16_t g_g, g_ks;         /* GEMM: groups, K slices */
} Dsv41Launch;

/* weights a launch reads, per layer (the E0 loader fills a Dsv41WRef table [PL_LAYERS + 4][W_COUNT]) */
typedef enum {
    W_NONE = 0,
    W_WQKV_A,     /* GEMM: wq_a (1280) + wkv (512) rows, K 5120; a = packed FP8, b = E8M0 [N/32][K/32] */
    W_WQ_B,       /* GEMM: this rank's 8192 rows of wq_b, K 1280 */
    W_WO_A,       /* GEMM: this rank's 2 groups of wo_a, N 1024, K 4096 each; groups contiguous */
    W_WO_B,       /* GEMM: wo_b columns of this rank, N 5120, K 2048 */
    W_SH_GU,      /* GEMM: shared expert gate + up of this rank, N 1152, K 5120 */
    W_SH_DN,      /* GEMM: shared expert down of this rank, N 5120, K 640 (padded) */
    W_ENG_WKV,    /* GEMM: Engram wkv, N 25600, K 6144 */
    W_HC_ATTN,    /* seam into attention: a = fn f32 [24][20480], b = base [24], c = scale [3], d = attn_norm bf16 */
    W_HC_FFN,     /* seam into the FFN: same fields, d = ffn_norm bf16 */
    W_FINAL,      /* final seam (layer 40): d = final norm bf16; no mixes */
    W_QKV_NORMS,  /* dual_qkv: a = q_norm bf16 [1280], b = kv_norm bf16 [512] */
    W_SINK,       /* attention: a = sink f32 [16] (this rank's heads) */
    W_ROUTER,     /* router: a = gate bf16 [384][5120], b = bias f32 [384] */
    W_MOE_GU,     /* routed experts of this rank: a = w1 FP4 [384][576][2560], b = w1 E8M0 [384][576][160],
                     c = w3, d = w3 scales (same shapes; expert stride = one dense expert) */
    W_MOE_DN,     /* a = w2 FP4 [384][5120][320] (K padded to 640), b = w2 E8M0 [384][5120][20] */
    W_COMP,       /* compressor of an owner layer, quantized from BF16 at load: a = packed FP8 [G][512][5120]
                     (G = 2: wkv then wgate, ratio 2; G = 1: wkv, ratio 1), b = E8M0 [G][16][160],
                     c = compressor norm bf16 [512] */
    W_DPROJ,W_DKV,
    W_INDEX_Q, /* a=wq_b packed, b=E8M0, c=weights_proj BF16 [32][5120] */
    W_INDEX_K, /* a=wk BF16 [128][512], b=knorm BF16 [128] */
    W_SH8_GU,  /* PL_FUSE_SHARED, raw checkpoint FP8 row-major: a = w1 [576][5120], b = w1 UE8M0 32x32 [18][160],
                  c = w3, d = w3 scales */
    W_SH8_DN,  /* a = w2 [5120][640] (K 576 zero-padded), b = UE8M0 32x32 [160][20] (cols 18..19 = 127) */
    W_COUNT
} Dsv41Weight;

typedef struct {
    uint64_t off[B_COUNT], size[B_COUNT];
    uint64_t total;
    uint32_t max_m, max_tasks;   /* capacity: plan_check rejects launches above it */
} Dsv41Arena;

#define PL_FUSE_EPI  2u   /* GEMM fused epilogues: wq_b + q RoPE/MXFP8, wo_a + MXFP8, wo_b + Lamport push */
#define PL_G_PLANAR   1u  /* GEMM output [G][max_m][N] (ldy = N, y_g = max_m * N) instead of [M][G * N] */
#define PL_G_SHARED_X 2u  /* all groups read the same input [M][K] (x_g = 0) instead of [M][G][K] */
#define PL_FUSE_MOE  4u   /* routed DN mode 3: atomics + last-arriver Lamport push of
                              moe_out + shared_out (add2), zero_after; no ar_push after the MoE */
#define PL_FUSE_SHARED 8u /* needs PL_FUSE_MOE: the shared expert runs as ceil(M/16) extra tasks inside the
                              routed GU/DN; no shared GEMM / swiglu launches */
/* On a seed append with no needed output, keep through the last KV write
 * in layer 39, then compute all main-context DSpark keys. No exchange. */
#define PL_MID_PREFILL 32u
#define PL_SEED_HEAD 16u  /* pure seed (prefill) step, M > 16: K_SEED_HEAD on the T run ends; the top
                              exchange compacts T rows; the engine sets it per step */
#define PL_FUSE_ZERO 1u   /* no zero launches: accumulators are zeroed once at engine init and every
                              consumer zeroes what it read (ar_push, dual_qkv, q_rope, to_mxfp8, swiglu) */

typedef struct {
    uint32_t    n;
    uint32_t    n_allreduce;
    uint32_t    flags;
    uint8_t     zero_at_init[B_COUNT];   /* PL_FUSE_ZERO: zero at engine init, zero again at step end */
    Dsv41Launch l[PL_MAX_LAUNCH];
} Dsv41Plan;

typedef struct {
    uint32_t block, lds, karg_size, max_m;
    const char *blob;            /* served file name; NULL = hook not built yet */
} Dsv41KernelInfo;

extern Dsv41KernelInfo dsv41_kernels[K_COUNT];   /* change only via the opt-in switches below, before planning */
/* opt-in (DSV41_MOE_GU_SH_K4=1 in the server): K_MOE_GU_SH runs 4-wave split-K blob
 * k_dsv41_moe_gu_w4a8_sh_k4.bin (block 128, LDS 12288, same kernargs and grid). Call before
 * dsv41_engine_init and before any plan is built. */
void dsv41_kernels_use_gu_sh_k4(void);
/* opt-in (DSV41_MOE_GU_BN96=1, requires DSV41_MOE_GU_TILE=1): K_MOE_GU_SH launches with
 * l->M <= PL_GU_BN96_MAX_M (16) run k_dsv41_moe_gu_m16_bn96_k8.bin (block 256, LDS 98304,
 * grid = sh * 18 + T * 6 WGs); launches with l->M > 16 preserve the K_MOE_GU_SH K4 fallback. */
#define PL_GU_BN96_MAX_M 16u
#define PL_GU_BN96_BLOCK 256u
#define PL_GU_BN96_LDS   98304u
void dsv41_kernels_use_gu_bn96(int on);
int  dsv41_gu_bn96_enabled(void);
int  dsv41_launch_gu_bn96(const Dsv41Launch *l);
/* opt-in (DSV41_MOE_GU_MID=1, requires DSV41_MOE_GU_TILE=1 and DSV41_MOE_GU_SH_K4=1): K_MOE_GU_SH launches with
 * PL_GU_MID_MIN_M <= l->M <= PL_MAX_M run k_dsv41_moe_gu_w4a8_mid_tile.bin (block 256, LDS 49152,
 * grid = sh * 18 + T * 6 WGs; same kernargs and output bytes as the K4 build). H 5120 and I_local 576 only. */
#define PL_GU_MID_MIN_M 17u
#define PL_GU_MID_BLOCK 256u
#define PL_GU_MID_LDS   49152u
void dsv41_kernels_use_gu_mid(int on);
int  dsv41_gu_mid_enabled(void);
int  dsv41_launch_gu_mid(const Dsv41Launch *l);
/* opt-in (DSV41_MONO_MOE=1): with PL_FUSE_MOE and PL_FUSE_SHARED, target layers (E 384, top 6) of a step with M in
 * PL_MOE_MONO_ROWS run k_dsv41_moe_mono_m16_e384.bin instead of router + K_MOE_GU_SH + K_MOE_DN_SH: one launch of 256
 * workgroups x 256 threads that also pushes the rows. PL_MOE_MONO_ROWS (bit M) holds the row counts the blob was checked
 * at on the GPU; every other M and the draft layers keep the separate launches. The routed weights must be in the
 * 16 x K128 tile layout. The workgroups wait for each other, so the launch needs its queue barrier.
 * B_LAMPORT_ERR moves onto the error word of B_MOE_SYNC: one sticky word for the step, read back as before.
 * Set before dsv41_arena_init. */
#define PL_MOE_MONO_ROWS   (1u << 1 | 1u << 2 | 1u << 3 | 1u << 4 | 1u << 5 | 1u << 6 | 1u << 7 | 1u << 12 | 1u << 16)
#define PL_MOE_MONO_MAX_M  16u
#define PL_MOE_MONO_WGS    256u
#define PL_MOE_MONO_BLOCK  256u
#define PL_MOE_MONO_LDS    32768u
#define PL_MOE_MONO_SYNC   8192u    /* bytes; the error word is u32 PL_MOE_MONO_ERR */
#define PL_MOE_MONO_ERR    1600u
void dsv41_kernels_use_moe_mono(int on);
int  dsv41_moe_mono_enabled(void);
int  dsv41_moe_mono_runs(uint32_t M, int layer, uint32_t flags);
/* opt-in (DSV41_HEAD64): heads of up to 16 rows run K_HEAD64 / K_BASE64. mode 1: the row-major head weights;
 * 2 and 3: Dsv41DraftWeights.head64 (tiled), 3 with non-temporal loads. Set before loading kernels and planning. */
#define PL_HEAD64_WGS 505u
#define PL_HEAD64_LDS 32768u
int  dsv41_kernels_use_head64(int mode);   /* 0..3, else -1 */
int  dsv41_head64_mode(void);
/* opt-in (DSV41_HEAD96): heads of 17..96 rows run K_HEAD96M / K_HEAD96 and K_BASE96M / K_BASE96. Same modes and weights as head64. */
#define PL_HEAD96_WGS 505u
#define PL_HEAD96_LDS_MID 98304u
#define PL_HEAD96_LDS 196608u
int  dsv41_kernels_use_head96(int mode);   /* 0..3, else -1 */
int  dsv41_head96_mode(void);
static inline int dsv41_kernel_is_head96(int k) { return k == K_HEAD96M || k == K_HEAD96 || k == K_BASE96M || k == K_BASE96; }
/* opt-in (DSV41_DRAFT_LOOP): verify steps of up to 16 runs end with K_DRAFT_LOOP. mode 1: one group reads the peers'
 * keys and wakes the others; 2: every group reads them. The groups wait for each other and for the other ranks: the
 * launch needs its queue barrier and four GPUs. Set before dsv41_arena_init. */
#define PL_DLOOP_WGS  253u
#define PL_DLOOP_LDS  10592u
#define PL_DLOOP_SYNC 12288u     /* bytes; zero once at setup */
int  dsv41_kernels_use_draft_loop(int mode);   /* 0..2, else -1 */
int  dsv41_draft_loop_mode(void);
/* last launch of a step with draft outputs */
static inline int dsv41_kernel_ends_decode(int k) { return k == K_CONFIDENCE || k == K_DRAFT_LOOP; }
/* opt-in (DSV41_PAR=mask): decode steps of up to 16 rows are reordered so that launches that share no written buffer
 * are neighbours; the engine then starts them together (en_par_kind). Bit 1: compressor, CSA2 and index key beside the
 * attention input launches of the owner layers. Bit 2: draft context (dproj, norm, dkv) beside the last target
 * attention, the head and its exchange. Bit 4: Engram gather and GEMM beside the attention of the layer before.
 * Every pair of launches that share a written buffer keeps its order (test_par). Needs PL_FUSE_EPI. */
#define PL_PAR_INDEX  1
#define PL_PAR_DRAFT  2
#define PL_PAR_ENGRAM 4
int  dsv41_kernels_use_par(int mask);      /* 0..7, else -1 */
int  dsv41_par_mask(void);
/* opt-in (DSV41_SELECT1=1): the index planner replaces the K_SELECT rounds of a layer by one K_SELECT1 launch where
 * dsv41_select1_plan() accepts the step. The template keeps K_SELECT. The workgroups wait for each other, so the
 * launch needs its queue barrier. Set before dsv41_arena_init. */
#define PL_SEL1_BLOCK 256u
#define PL_SEL1_LDS   87360u
#define PL_SEL1_WGS   252u
#define PL_SEL1_SYNC  8064u      /* bytes: 14 tasks x 72 u64 */
#define PL_SEL1_PAIRS 688128u    /* bytes: 14 tasks x 6144 u64 */
void dsv41_kernels_use_select1(int on);
/* opt-in (DSV41_SELECT96=1): the same for steps of 8..96 rows where dsv41_select96_plan() accepts the layer. Shares the two buffers. */
#define PL_SEL96_MIN_M 8u
#define PL_SEL96_LDS   87360u
#define PL_SEL96_WGS   4096u
#define PL_SEL96_SYNC  110592u    /* bytes: 192 tasks x 72 u64 */
#define PL_SEL96_PAIRS 7864320u   /* bytes: 192 tasks x 5120 u64 */
void dsv41_kernels_use_select96(int on);
int  dsv41_select96_enabled(void);
int  dsv41_select1_enabled(void);
/* Set before loading kernels and constructing plans. Only the routed 112-byte ABI. */
#define PL_GU_BIG_BLOCK 192u
#define PL_GU_BIG_LDS   12288u
void dsv41_kernels_use_gu_big(int on);
/* opt-in (DSV41_MOE_DN_BIG=1, requires DSV41_MOE_DN_TILE=1): routed K_MOE_DN M > PL_MAX_M (Mode 2)
 * runs k_dsv41_moe_dn_w4a8_k640_big_tile.bin (block 256, LDS 12288, 10 WGs/task). */
#define PL_DN_BIG_BLOCK 256u
#define PL_DN_BIG_LDS   12288u
void dsv41_kernels_use_dn_big(int on);
/* opt-in (DSV41_GEMM_BIG2D=1, requires DSV41_GEMM_PLANE=1): K_GEMM_M6 M > PL_MAX_M runs
 * k_dsv41_gemm_mxfp8_big2d.bin (64x128 tile, 8 waves = 256 threads, LDS 18960, N % 128 == 0). */
#define PL_GEMM_BIG2D_BLOCK 256u
#define PL_GEMM_BIG2D_LDS   18960u
void dsv41_kernels_use_gemm_big2d(int on);
/* opt-in (DSV41_GEMM_M32X64=1, requires DSV41_GEMM_PLANE=1): fused-epilogue GEMMs (epi != 0)
 * with M in 65..96 (see PL_GEMM_MID_MIN_M) run k_dsv41_gemm_mxfp8_m32x64.bin (32x64 tile, 4 waves = 128 thr, LDS 9476, ks=1).
 * Optional mask: bit0=W_WQ_B, bit1=W_WO_A, bit2=W_WO_B (default 7 = all). */
#define PL_GEMM_M32_BLOCK   128u
#define PL_GEMM_M32_LDS     9476u
void dsv41_kernels_use_gemm_m32(int on);
void dsv41_kernels_use_gemm_m32_mask(int mask);
int dsv41_gemm_m32_enabled(void);
/* opt-in (DSV41_GEMM_K4=1, requires DSV41_GEMM_PLANE=1): M in 65..96 (see PL_GEMM_MID_MIN_M) selected GEMMs run
 * k_dsv41_gemm_mxfp8_m32x32_k4.bin (32x32 tile, 8 waves = 256 thr, LDS 16384, ks=1).
 * Optional mask: bit0=W_WO_A, bit1=W_WQKV_A, bit2=W_COMP, bit3=W_WO_B (default 15 = these four), bit4=W_WQ_B
 * (off by default; replaces the M32X64 build for it; with DSV41_GEMM_K4_WIDE up to PL_GEMM_K4_WIDE_WQ_B rows). */
#define PL_GEMM_K4_BLOCK    256u
#define PL_GEMM_K4_LDS      16384u
void dsv41_kernels_use_gemm_k4(int on);
void dsv41_kernels_use_gemm_k4_mask(int mask);
int dsv41_gemm_k4_enabled(void);
/* opt-in (DSV41_GEMM_M16_INREG=1, requires DSV41_GEMM_PLANE=1): K_GEMM_M1 runs
 * k_dsv41_gemm_mxfp8_m16x32_inreg.bin (16x32, 4 waves = 128 thr, LDS 8196) with ks=1 on fused epi. */
void dsv41_kernels_use_gemm_m16_inreg(int on);
/* (DSV41_GEMM_K8=mask, needs DSV41_GEMM_PLANE=1): M <= 16 GEMMs of the masked weights run the
 * 8-wave in-LDS split-K blobs, ks=1, block 256: bit0 W_WO_A, bit1 W_WO_B, bit2 W_WQ_B (fused epilogues) on
 * k_dsv41_gemm_mxfp8_m16x32_k8.bin (grid G*N/32, LDS 16384); bit3 W_WQKV_A, bit4 W_COMP (EPI_NONE) on
 * k_dsv41_gemm_mxfp8_m16x16_k8.bin (grid G*N/16, LDS 8192). */
#define PL_GEMM_K8_BLOCK    256u
#define PL_GEMM_K8_LDS      16384u
#define PL_GEMM_K16_LDS     8192u
void dsv41_kernels_use_gemm_k8_mask(int mask);
int dsv41_gemm_k8_mask(void);
/* opt-in (DSV41_GEMM_C8=mask, needs DSV41_GEMM_PLANE=1 and the cluster-packet runtime): at 2 <= M <= 16 bit0 W_WO_A
 * (EPI_MXFP8, PL_FUSE_EPI only) and bit1 W_WQKV_A (plain f32) run k_dsv41_gemm_mxfp8_c8.bin: one 8-workgroup hardware
 * cluster per 16x32 tile, workgroup ks = K slice ks. Grid G*N/32*8 workgroups, block 64, LDS 32000, ks = 1. The slices
 * exchange f32 partials through B_GEMM_PART (PL_GEMM_C8_PART bytes per tile, never cleared). The blob writes NOTHING on
 * a plain dispatch, a null buffer or another shape, so every other case keeps the kernel it had, and plan_check, the
 * kernarg builder and engine_init refuse a wrong launch. M = 1 is left out: its x loads would have one tensor row and
 * one tile row with a zero dim 1 stride, a load descriptor that can hang. Set before engine_init (it sizes the arena) and planning. */
#define PL_GEMM_C8_BLOCK    64u
#define PL_GEMM_C8_LDS      32000u
#define PL_GEMM_C8_CLUSTER  8u
#define PL_GEMM_C8_PART     16384u     /* [16 rows][8 slices][32 columns] f32 */
#define PL_GEMM_C8_TILES    64u        /* most tiles of one launch: WO_A 2 x 1024 / 32 (WQKV_A: 56) */
void dsv41_kernels_use_gemm_c8_mask(int mask);
int dsv41_gemm_c8_mask(void);
/* opt-in (DSV41_WQB_IN=1, needs DSV41_GEMM_K8 with bits 2 (W_WQ_B) and 3 (W_WQKV_A)): attention with M <= 16 and
 * fused epilogues runs k_dsv41_wqb_in.bin instead of K_DUAL_QKV + the W_WQ_B GEMM. W_WQKV_A (K_GEMM_K16, or
 * K_GEMM_C8 with DSV41_GEMM_C8 bit 1 at M >= 2) then writes B_QKV_F
 * (outside the zero-between-uses accumulators), so nothing has to be cleared. qr_x is written on index layers only.
 * Set before dsv41_arena_init: the buffer has size 0 when off. */
#define PL_WQB_IN_BLOCK     352u
#define PL_WQB_IN_LDS       21120u
#define PL_WQB_IN_MAX_M     16u
void dsv41_kernels_use_wqb_in(int on);
int dsv41_wqb_in_enabled(void);
/* opt-in (DSV41_GEMM_TDM5=mask, needs DSV41_GEMM_PLANE=1): 5-stage TDM MXFP8 GEMM for M in 17..96
 * (32x32 tile, 4 waves = 128 thr, LDS 168960, ks=1, native compact ws; zero loader change).
 * bit0 (1) = W_WO_A (EPI_MXFP8, needs PL_FUSE_EPI), bit1 (2) = W_WQKV_A (EPI_NONE), 3 = both.
 * Mutually exclusive per weight with DSV41_GEMM_TDM (bit0=W_WQKV_A, bit2=W_WO_A).
 * Returns 0 on success, -1 on bad mask, -2 on weight conflict with DSV41_GEMM_TDM. */
#define PL_GEMM_TDM5_BLOCK  128u
#define PL_GEMM_TDM5_LDS    168960u
#define PL_GEMM_TDM5_MIN_M  17u
#define PL_GEMM_TDM5_MAX_M  PL_MAX_M
#define PL_GEMM_TDM5_MASK   3u
int dsv41_kernels_use_gemm_tdm5_mask(int mask);
int dsv41_gemm_tdm5_mask(void);
/* opt-in (DSV41_GEMM_C512=mask, needs DSV41_GEMM_PLANE=1 and cluster-packet runtime):
 * 2x2-wave 4-buffer cluster TDM MXFP8 GEMMs for M in 384..1024 (ks=1, native compact ws,
 * zero-extra-LDS coalesced epilogues including 128-bit SCOPE_SYS EPI_PUSH).
 * bit0 (1)=W_WO_A M 128..1024 (EPI_MXFP8, needs PL_FUSE_EPI),
 * bit1 (2)=W_WQKV_A M 128..1024 (EPI_NONE),
 * bit2 (4)=W_SH_GU M 128..1024 (EPI_NONE, active when PL_FUSE_SHARED is off),
 * bit3 (8)=W_WQ_B M 128..512 (EPI_QROPE, needs PL_FUSE_EPI; M > 512 keeps big2d),
 * bit4 (16)=W_WO_B M 128..1024 (EPI_PUSH, needs PL_FUSE_EPI),
 * bit5 (32)=W_SH_GU mid-M 33..128 (EPI_NONE, m32n64_k256_c4x2, independent of c512 bits),
 * bit6 (64)=W_WO_B mid-M 65..128 (EPI_PUSH, needs PL_FUSE_EPI, m32n64_k256_c4x2, independent of c512 bits).
 * Returns 0 on success, -1 on bad mask. */
#define PL_GEMM_C512_BLOCK        128u
#define PL_GEMM_C512_MIN_M        128u
#define PL_GEMM_C512_SH_MID_MIN_M 33u
#define PL_GEMM_C512_WOB_MID_MIN_M 65u
#define PL_GEMM_C512_MID_MAX_M    128u
#define PL_GEMM_C512_WQB_MAX_M    512u
#define PL_GEMM_C512_MAX_M        PL_MAX_M_BIG
#define PL_GEMM_C512_MASK         127u
#define PL_GEMM_C512_EPI_BITS     (1u | 8u | 16u | 64u)
#define PL_GEMM_C512_LDS_32       105792u
#define PL_GEMM_C512_LDS_64       211584u
#define PL_GEMM_C512_LDS_128      291456u
int dsv41_kernels_use_gemm_c512_mask(int mask);
int dsv41_gemm_c512_mask(void);
static inline int dsv41_kernel_is_c512(int k) { return k >= K_GEMM_C512_0 && k < K_GEMM_C512_END; }
/* opt-in (DSV41_ENGRAM_BIGM=1, needs DSV41_GEMM_PLANE=1 and cluster packets): large-M Engram W_ENG_WKV
 * (25600 x 6144, BF16 output, native compact ws) cluster TDM GEMMs with LDS-staged coalesced epilogue:
 * M 384..512 -> k_dsv41_gemm_mxfp8_bigm_m128n416f.bin; M 513..1024 -> k_dsv41_gemm_mxfp8_bigm_m256n416f.bin. */
#define PL_ENG_BIGM_BLOCK     128u
#define PL_ENG_BIGM_MIN_M     384u
#define PL_ENG_BIGM_SPLIT_M   512u
#define PL_ENG_BIGM_MAX_M     1024u   /* the kernel returns above 4 row tiles of 256; more rows run the general GEMM */
#define PL_ENG_BIGM_N         25600u
#define PL_ENG_BIGM_KP        6144u
#define PL_ENG_BIGM_N_CLUST   31u
#define PL_ENG_BIGM_LDS_128   313792u
#define PL_ENG_BIGM_LDS_256   321984u
void dsv41_kernels_use_engram_bigm(int on);
int  dsv41_engram_bigm_enabled(void);
static inline int dsv41_kernel_is_engram_bigm(int k) { return k >= K_GEMM_ENG_128 && k < K_GEMM_ENG_END; }
/* opt-in (DSV41_GEMM_WOB_128X160=1, needs DSV41_GEMM_PLANE=1, PL_FUSE_EPI and cluster packets):
 * W_WO_B (5120 x 2048, EPI_PUSH) 128x160 K=256 c4x2 cluster TDM GEMM for M 513..PL_MAX_M_BIG (cl=8: 32 column tiles of
 * 160, 512 rows and four K blocks a cluster). The kernel of M <= 1024 writes nothing above that, so the 2,048-row build loads the
 * _4k image: the same code with the row limit 4096. */
#define PL_WOB_128X160_MIN_M   513u
#define PL_WOB_128X160_MAX_M   PL_MAX_M_BIG
#define PL_WOB_128X160_BLOCK   128u
#define PL_WOB_128X160_CLUSTER 8u
#define PL_WOB_128X160_WGS(M)  (128u * (((M) + 511u) / 512u))   /* 256 at 513..1024, 512 at 1537..2048 */
#if PL_MAX_M_BIG > 1024
#define PL_WOB_128X160_BLOB    "k_dsv41_gemm_mxfp8_wob_m128n160_k256_c4x2_4k.bin"
#define PL_WOB_128X160_FNV     UINT64_C(0x2e196aa720081a3e)
#else
#define PL_WOB_128X160_BLOB    "k_dsv41_gemm_mxfp8_wob_m128n160_k256_c4x2.bin"
#define PL_WOB_128X160_FNV     UINT64_C(0xbede0052d1d3b46a)
#endif
#define PL_WOB_128X160_LDS     311616u
void dsv41_kernels_use_wob_128x160(int on);
int  dsv41_wob_128x160_enabled(void);
/* opt-in (DSV41_GEMM_TDM=mask, needs DSV41_GEMM_PLANE=1): GEMMs of the masked weights that read the n32k4
 * weight scales (dsv41_ws_n32k4.h). bit0 W_WQKV_A, bit1 W_WQ_B, bit2 W_WO_A, bit3 W_WO_B.
 * One table row = one blob with its packet shape and M range. To plug a kernel in, edit only its row (or
 * add a second row for another M range of the same weight). The planner derives the grid
 *     g_g * (N / n_tile) * ceil(M / m_tile) * cluster  workgroups
 * and the fused epilogue from the weight: WQKV_A none, WQ_B EPI_QROPE, WO_A EPI_MXFP8, WO_B EPI_PUSH.
 * The weights with an epilogue need PL_FUSE_EPI; without it, and for M outside every row, the weight keeps
 * its other builds. An enabled row wins over the M32X64 / K4 builds. */
#define PL_TDM_ROWS   8
#define PL_TDM_BUILT  10         /* mask bits with a checked image in this tree: WQ_B 2, WO_B 8. The server refuses the others. */
#define PL_TDM_MIN_M  17u
#define PL_TDM_MAX_CLUSTER 16u   /* runtime limit of a cluster packet */
typedef struct {
    uint8_t     wt;              /* Dsv41Weight, W_NONE = unused row */
    uint8_t     cluster;         /* workgroups per hardware cluster, 0 / 1 = plain packet, at most PL_TDM_MAX_CLUSTER */
    uint8_t     lamport_overlap; /* W_WO_B only: 1 = the push may lose the barrier of its consumer
                                    (DSV41_LAMPORT_OVERLAP); set it once that push is proven. Not with a cluster. */
    uint16_t    block;           /* threads per workgroup */
    uint16_t    m_tile, n_tile;  /* rows x outputs of one workgroup, or of one whole cluster */
    uint16_t    min_m, max_m;    /* inclusive, inside [PL_TDM_MIN_M, PL_MAX_M] */
    uint32_t    lds;             /* must equal the blob header */
    const char *blob;
} Dsv41GemmTdm;
extern const Dsv41GemmTdm dsv41_gemm_tdm[PL_TDM_ROWS];
/* 0, or -1 with *why: a row that cannot be planned, or two rows of one weight that overlap in M */
int dsv41_gemm_tdm_check(const Dsv41GemmTdm *t, const char **why);
/* 0 = set (mask 0 = off). -1 = bits outside 0..15, a bit without a row, or a bad table: the mask is then 0. */
int dsv41_kernels_use_gemm_tdm_mask(int mask);
/* the same with an explicit table, for tests of bad tables only (plans always use dsv41_gemm_tdm) */
int dsv41_gemm_tdm_apply(const Dsv41GemmTdm *t, int mask);
int dsv41_gemm_tdm_mask(void);
static inline int dsv41_kernel_is_tdm(int k) { return k >= K_GEMM_TDM0 && k < K_GEMM_TDM_END; }
int dsv41_gemm_m16_inreg_enabled(void);
/* opt-in (DSV41_ROUTER_BIG_V2=1): K_ROUTER M > PL_MAX_M runs k_dsv41_router_big_v2.bin
 * (ceil(M/32) * (E/32) WGs, block 256, LDS 35332). */
#define PL_ROUTER_BIG_V2_LDS 35332u
void dsv41_kernels_use_router_big_v2(int on);
/* opt-in (DSV41_ROUTER_V3=1): K_ROUTER M > PL_MAX_M runs k_dsv41_router_v3.bin
 * (ceil(M/32) * (E/32) WGs, block 256, LDS 51460). */
#define PL_ROUTER_V3_LDS 51460u
void dsv41_kernels_use_router_v3(int on);
/* DSV41_ROUTER_BF16_TDM=1 requires V3. Target only, two measured row counts.
 * The same 32 x 32 grid and 96-byte ABI apply. Draft (128 experts) keeps V3. */
#define PL_ROUTER_K64_LDS 149008u
#define PL_ROUTER_K128_LDS 280080u
void dsv41_kernels_use_router_bf16_tdm(int on);
int dsv41_router_bf16_tdm_enabled(void);
int dsv41_router_v3_enabled(void);
unsigned dsv41_launch_router_kt(const Dsv41Launch *l);
/* opt-in (DSV41_ROUTER_FAST=1): K_ROUTER (17 <= M <= 96) runs k_dsv41_router_fast.bin
 * (ceil(M/16) * (E/16) WGs, block 256, LDS 49592, 7 u32 counters) and K_ROUTER_M16 (M <= 16)
 * runs k_dsv41_router_fast_m16.bin ((E/16) WGs, block 256, LDS 11912, 1 u32 counter). */
#define PL_ROUTER_FAST_LDS     49592u
#define PL_ROUTER_FAST_M16_LDS 11912u
void dsv41_kernels_use_router_fast(int on);
int  dsv41_router_fast_enabled(void);
/* DSV41_ROUTER_FAST_PRIVATE=1 selects the private ring only on measured target shapes. */
#define PL_ROUTER_FAST_PRIVATE_LDS 73744u
void dsv41_kernels_use_router_fast_private(int on);
int dsv41_router_fast_private_enabled(void);
int dsv41_launch_router_fast_private(const Dsv41Launch *l);
/* row slabs of a step: 1 up to PL_MAX_M, else ceil(M / PL_SLAB) */
static inline uint32_t dsv41_slabs(uint32_t M) { return M > PL_MAX_M ? (M + PL_SLAB - 1) / PL_SLAB : 1; }
/* kernels whose code differs for M > PL_MAX_M: the engine runs "<blob stem>_big.bin" for them
 * (GEMM m6 row slabs, router_big, and the 96-row guards of embed / tap / draft norm / draft kv) */
int dsv41_kernel_needs_big(int k);
/* opt-in (DSV41_HEAD_WIDE): K_HEAD_WIDE / K_BASE_WIDE replace K_HEAD / K_BASE. mode 1: above 96 / 80 rows, where
 * the _big builds run today; 2: above 16 rows. Same args and scores. Set before loading kernels and planning. */
#define PL_HEAD_WIDE_ROWS 128u
#define PL_HEAD_WIDE_COLS 505u      /* column tiles of 64 */
#define PL_HEAD_WIDE_LDS  131072u
#define PL_HEAD_WIDE_MAX_M 1024u    /* DSV41_HEADW_MAX: the kernel writes nothing above it; larger steps keep the normal head */
int      dsv41_kernels_use_head_wide(int mode);   /* 0..2, else -1; 2 not together with head96 */
int      dsv41_head_wide_mode(void);
int      dsv41_head_wide_runs(uint32_t rows, int base);
uint32_t dsv41_head_wide_groups(uint32_t rows);
/* does this launch run the kernel's _big blob? Big steps (M > PL_MAX_M) for the kernels above, and the
 * phase-2 DSpark variants: advance B > 16 or N > 96, markov / confidence B > 16, base head
 * 5B > 80, draft embed 5B > 80, draft top exchange B > 16. At B <= 16 this equals the old M > PL_MAX_M rule. */
int dsv41_launch_big(const Dsv41Launch *l);
/* opt-in (DSV41_SEAM_TG1=1 in the server): seam launches (hc_seam / hc_post / hc_mix) with
 * M <= PL_SEAM_TG1_MAX_M run "<blob stem>_tg1.bin", the 1-token-per-group build of dsv41_hc_seam
 * (HC_TG 1: grid M x 10, M counters, LDS PL_SEAM_TG1_LDS; same kernargs, byte-identical outputs).
 * Call before dsv41_engine_init and before any plan is built. Off: the plan is unchanged. */
#define PL_SEAM_TG1_MAX_M 16u
/* the cluster build of tg1 uses no counters, so its range can grow: DSV41_SEAM_TG1_MAX in 16..64, needs
 * DSV41_SEAM_CLUSTER=1. Without the cluster build the limit stays 16 (M counters must fit KC_SEAM's 32 u32). */
#define PL_SEAM_TG1_CLUSTER_MAX_M 64u
void dsv41_kernels_set_seam_tg1_max(uint32_t m);
/* opt-in (DSV41_SEAM_TG1_V2=1, needs the cluster build): the tg1 launches run "<stem>_tg1_v2_push.bin" (HC_C1: same
 * kernargs, LDS and clusters, bit-identical outputs). Its DSV41_SEAM_TG1_MAX goes to 96 instead of 64; unset, the limit
 * stays 16. Where tg1 replaces tg8 (or tg16) the mixes are summed in another order, so
 * coef_out differs in the last bits; where it replaces tg2 or tg4 the outputs are bit-identical. */
#define PL_SEAM_TG1_V2_MAX_M 96u
void dsv41_kernels_use_seam_tg1_v2(int on);
int dsv41_seam_tg1_v2(void);
uint32_t dsv41_seam_tg1_cap(void);   /* largest DSV41_SEAM_TG1_MAX of the selected build: 16, 64 or 96 */
uint32_t dsv41_seam_tg1_max(void);
#define PL_SEAM_TG1_LDS   27656u
/* W_WQKV_A has its own, later start: its K4 build is not faster than the 4-row build at M 42. The larger of this and
 * the common limit below counts; DSV41_GEMM_MID_MIN_WQKV_A overrides (32..95) */
#define PL_GEMM_MID_MIN_WQKV_A_M 64u
void dsv41_kernels_set_gemm_mid_min_wqkv_a(uint32_t m);
/* the M32X64 and K4 GEMM builds (when on) start above this M; DSV41_GEMM_MID_MIN overrides (32..95) */
#define PL_GEMM_MID_MIN_M 64u
void dsv41_kernels_set_gemm_mid_min(uint32_t m);
/* opt-in (DSV41_GEMM_K4_WIDE=n, requires DSV41_GEMM_K4=1): the K4 build also runs big steps of PL_MAX_M < M <= n
 * rows for the weights of its mask, plus the shared expert's W_SH_GU. More 32x32 tiles than the big2d build:
 * faster until the grid is large. W_WO_B stops at PL_GEMM_K4_WIDE_WO_B, where the two builds meet. 0 = off. */
#define PL_GEMM_K4_WIDE_LIMIT 384u
#define PL_GEMM_K4_WIDE_WO_B  256u
#define PL_GEMM_K4_WIDE_WQ_B  128u
void dsv41_kernels_set_gemm_k4_wide(uint32_t max_m);
/* opt-in (DSV41_GEMM_WOA_KS1=1, requires DSV41_GEMM_BIG2D=1): the big2d WO_A is not split along K above this many
 * rows. The split doubles the workgroups but each reads the output block again: slower at 256 and 384 rows,
 * equal at 192, faster at 128. Above 384 rows the planner never splits it. */
#define PL_WOA_KS1_MIN_M 192u
void dsv41_kernels_use_woa_ks1(int on);

/* opt-in (DSV41_SEAM_TG2=1): the remaining seam launches with M <= PL_SEAM_TG2_MAX_M run "<stem>_tg2.bin"
 * (HC_TG 2: grid ceil(M/2) x 10, ceil(M/2) counters <= 32 u32 = KC_SEAM's 128 bytes, LDS PL_SEAM_TG2_LDS).
 * With both on: M <= 16 TG 1, 17..64 TG 2, above TG 4 (GPU sweep: each tier fastest in its range). */
#define PL_SEAM_TG2_MAX_M 64u
#define PL_SEAM_TG2_LDS   54284u
/* opt-in (DSV41_SEAM_TG16=1, needs DSV41_SEAM_PUSH=1): seam launches with M > PL_SEAM_TG16_MIN_M (prefill)
 * run "<stem>_tg16_push.bin", the HC_BIG build (16-token groups, WMMA mixes, push tail: grid ceil(M/16) x 10,
 * no counters, LDS PL_SEAM_TG16_LDS; same kernargs; S and xb bit-identical, mixes in another f32 order). */
#define PL_SEAM_TG16_MIN_M 96u
#define PL_SEAM_TG16_LDS   100932u
void dsv41_kernels_use_seam_tg16(int on);
int dsv41_launch_tg16(const Dsv41Launch *l);
/* opt-in (DSV41_SEAM_TG8=1, needs DSV41_SEAM_PUSH=1): seam launches with min < M <= max run
 * "<stem>_tg8_push.bin", the HC_BIG build with 8-token groups and wide phase 1 (grid ceil(M/8) x 10, no counters,
 * LDS PL_SEAM_TG8_LDS; same kernargs; outputs bit-identical to the tg16 build). The range wins over tg2 / tg16;
 * tg1 keeps M <= PL_SEAM_TG1_MAX_M. Defaults below; DSV41_SEAM_TG8_MIN / _MAX override (validated). */
#define PL_SEAM_TG8_MIN_M  64u
#define PL_SEAM_TG8_MAX_M  768u   /* measured alone on a GPU: tg8 beats tg16 at 448..768 (38.2 / 45.1 us at 448, 49.5 / 50.8 at 768) and loses at 896
                                      * (69.3 / 56.5); 769..895 not measured. At 64 tg2 stays ahead of tg8; at 80..96 tg8 beats tg4 */
#define PL_SEAM_TG8_LDS    50980u
void dsv41_kernels_use_seam_tg8(int on, uint32_t min_m, uint32_t max_m);
int dsv41_launch_tg8(const Dsv41Launch *l);
int dsv41_seam_tg8_enabled(void);
/* opt-in (DSV41_SEAM_TG4C=1, needs DSV41_SEAM_PUSH=1 and the cluster-packet runtime): seam launches with
 * PL_SEAM_TG4C_MIN_M < M <= PL_SEAM_TG4C_MAX_M run "<stem>_tg4c_push.bin" (HC_C4): 4-token groups, each group one
 * hardware cluster of 10 workgroups (grid ceil(M/4) x 10, no counters, LDS PL_SEAM_TG4C_LDS; same kernargs; outputs
 * bit-identical to the tg8 build). The range wins over tg8. */
#define PL_SEAM_TG4C_MIN_M 64u
#define PL_SEAM_TG4C_MAX_M 96u
#define PL_SEAM_TG4C_LDS   29076u
/* Server WIDE preset. The normal TG8 ceiling remains independent. */
#define PL_SEAM_WIDE_TG8_MAX_M 224u
void dsv41_kernels_use_seam_tg4c(int on);
int dsv41_launch_tg4c(const Dsv41Launch *l);
int dsv41_seam_tg4c_enabled(void);
/* opt-in (DSV41_SEAM_WIDE=1, needs DSV41_SEAM_PUSH=1): the ordinary seam launches (four Lamport sources, stream, mixes and
 * norm: every K_HC_SEAM but the final one) of the tg8 / tg16 ranges run "<stem>_tg8w_push.bin" / "<stem>_tg16w_push.bin",
 * builds of the same source without the other call shapes (code below 32,640 bytes, the launch prefetch). Same grid, LDS,
 * kernargs and outputs. The final seam and the Engram launches keep the tg8 / tg16 blobs. Returns 8, 16 or 0. */
void dsv41_kernels_use_seam_wide(int on);
int dsv41_launch_seam_wide(const Dsv41Launch *l);
int dsv41_seam_wide_enabled(void);
/* opt-in (DSV41_KV4=1): the compressed pools of owners 2, 8, 14, 20 hold packed FP4
 * rows (PL_KV4_ROW B E2M1 + PL_KV4_SC B E4M3, one per 16 channels) instead of MXFP8 (512 + 16). Attention of the
 * compressed ratio layers (2..39) and CSA2 (the writer) run "<stem>_kv4.bin" with the same kernargs, strides from
 * the row sizes. SWA pools, DSpark and the index K stay as they are. Call before dsv41_engine_init and kvmem init. */
#define PL_KV4_ROW 256u
#define PL_KV4_SC  32u
#define PL_CSA2_FLAG_FP4 (1u << 2)   /* CsaKargs.flags: the writer's KV4 mode */
void dsv41_kernels_use_kv4(int on);
int dsv41_kv4(void);
void dsv41_kernels_use_attn_inv(uint32_t min_m);  /* 0 disables fusion */
int dsv41_attn_inv_enabled(void);
int dsv41_kernel_has_kv4(int k);           /* K_ATTN, K_CSA2 */
int dsv41_launch_kv4(const Dsv41Launch *l);
static inline uint32_t dsv41_comp_row_bytes(void) { return dsv41_kv4() ? PL_KV4_ROW : 512u; }
static inline uint32_t dsv41_comp_sc_bytes(void) { return dsv41_kv4() ? PL_KV4_SC : 16u; }
void dsv41_kernels_use_seam_tg1(int on);
/* the TG 1 seam launches as one 10-workgroup hardware cluster per token (seam v12 blob,
 * HC_CLUSTER=1; it flags lamport_err and exits on a plain dispatch). Needs the cluster-packet runtime. */
void dsv41_kernels_use_seam_cluster(int on);
void dsv41_kernels_use_seam_tg2(int on);
int dsv41_kernel_has_tg1(int k);           /* the seam kernels (hc_seam / hc_post / hc_mix): TG variants */
int dsv41_launch_tg1(const Dsv41Launch *l);
int dsv41_launch_tg2(const Dsv41Launch *l);
/* tokens per group of a launch: 1, 2 or 4 (4 for every non-seam kernel) */
uint32_t dsv41_launch_seam_tg(const Dsv41Launch *l);
/* token groups (= seam counters, grid / 10) of a seam launch over M rows */
uint32_t dsv41_seam_groups(uint32_t M);
static inline uint32_t dsv41_shared_tasks(uint32_t M) { return (M + 15) / 16; }
extern const char *const dsv41_buf_names[B_COUNT];

/* layer kind helpers (zero-based layer map of DSv4.1 Flash) */
int dsv41_layer_ratio(int L);       /* 0 (window only), 2 or 1 */
int dsv41_layer_owner(int L);       /* produces compressed KV + index K */
int dsv41_layer_indexes(int L);     /* computes its own top positions (owner or reindex) */
int dsv41_layer_engram(int L);

/* routed MoE task bound for M rows (E=384, top-6): U + (P - U)/16, U = min(P, E), P = 6M */
uint32_t dsv41_moe_tasks_bound(uint32_t M);
/* arena for max_m rows; 0 on success; -1 if max_tasks < dsv41_moe_tasks_bound(max_m) */
int  dsv41_arena_init(Dsv41Arena *a, uint32_t max_m, uint32_t max_tasks);
/* plan one step of M rows (1 <= M <= PL_MAX_M, or <= PL_MAX_M_BIG with PL_MID_PREFILL); 0 on success,
 * else a negative code */
/* batch = number of leading verify runs, or all prompts for pure seed. */
int dsv41_append_draft_rows(Dsv41Plan *p,uint32_t M,uint32_t batch,uint32_t verify_rows);
int dsv41_append_draft(Dsv41Plan *p,uint32_t M,uint32_t batch,int seed_only);
int  dsv41_plan_step(Dsv41Plan *p, uint32_t M, uint32_t flags);
/* replay checks; 0 on success, else the index of the first bad launch + 1 (and *why) */
int  dsv41_plan_check(const Dsv41Plan *p, const Dsv41Arena *a, const char **why);

#endif
