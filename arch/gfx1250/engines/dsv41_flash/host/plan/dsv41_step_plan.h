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

#define PL_MAX_M        96          /* rows per step (16 requests x 6 verify rows) */
#define PL_MAX_M_BIG    1024        /* rows of a big step: mid-prefill chunks only (PL_MID_PREFILL, no logits) */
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
    K_GEMM_DPROJ_WK,  /* W_DPROJ (5120 x 15360, f32, EPI_NONE) cluster TDM c4x2 wide-K (DSV41_WIDEK_DRAFT) */
    K_GEMM_ENG_N224,  /* W_ENG_WKV (25600 x 6144, bf16, EPI_NONE) 6-buf cluster TDM m128n224 (DSV41_WIDEK_DRAFT) */
    K_GEMM_V3_K1_C1X1,/* c64 v3 K1 m32n64_k512_c1x1_nb5_coex: W_WQKV_A / W_COMP / W_DKV (M 97..256) */
    K_GEMM_V3_K1_WOA, /* c64 v3 K1 m32n64_k512_c3x2_nb5 (cl=6): W_WO_A EPI_MXFP8 (M 97..256) */
    K_GEMM_V3_K1_WOB, /* c64 v3 K1 m32n64_k512_c3x2_nb3 (cl=6): W_WO_B EPI_PUSH (M 97..256) */
    K_GEMM_V3_K1_WQB, /* c64 v3 K1 m64n128_k256_c3x2_nb4_coex (cl=6): W_WQ_B EPI_QROPE (M 129..192, zero empty WGs) */
    K_GEMM_V3_SH_DN,  /* c64 v3 m64n64_k128_c1x1_nb5_ntrt: W_SH_DN K=640 (M 97..384) */
    K_GEMM_V3_DPROJ,  /* c64 v3 K16 m32n128_k512_c1x1_nb3_b: W_DPROJ K=15360 f32 (M 97..512) */
    K_GEMM_V3_ENG,    /* c64 v3 K16 m64n128_k512_c1x1_nb2_c: W_ENG_WKV K=6144 bf16 (M 97..512) */
    K_GEMM_V3_SH_GU,  /* c64 v3 fused W_SH_GU + clamped SwiGLU + pad -> B_SH_ACT (M 97..384, skips K_SWIGLU) */
    K_GEMM_V3_END = K_GEMM_V3_SH_GU + 1,
    K_GEMM_V5_M64N64 = K_GEMM_V3_END, /* c64 v5 cl=1 m64n64_k256_c1x1_nb3_nt: W_WQ_B (M 97..256), W_WO_B (M 257..384) */
    K_GEMM_V5_M64N128, /* c64 v5 cl=1 m64n128_k256_c1x1_nb3_nt: W_WQ_B (M 257..384) */
    K_GEMM_V5_M32N64,  /* c64 v5 cl=1 m32n64_k512_c1x1_nb3_nt: W_WQKV_A / W_DKV (M 257..384) */
    K_GEMM_V5_END = K_GEMM_V5_M32N64 + 1,
    K_GEMM_M1024_64 = K_GEMM_V5_END, /* opt-in DSV41_GEMM_M1024=1: m64n128_k128_nb4 (cl=8, LDS 105120, WQ_B 385..512, SH_DN 385..768) */
    K_GEMM_M1024_128, /* opt-in DSV41_GEMM_M1024=1: m128n128_k128_nb4 (cl=8, LDS 144544, WQ_B 513..1024, SH_DN 769..1024) */
    K_COUNT = K_GEMM_M1024_128 + 1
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
    B_SEL_SYNC,       /* K_SELECT1 handshake: zero at init, self-resetting; size 0 while the opt-in is off */
    B_SEL_PAIRS,      /* K_SELECT1 candidate pair scratch; size 0 while the opt-in is off */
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
#define PL_EARLY_END 64u  /* with PL_MID_PREFILL: the step ends after the window KV of the last layer that writes
                           * long-context KV (dsv41_early_end_layer). No draft launches. Set per step by the engine */
#define PL_EARLY_END_MIXED 128u /* Stage B mixed early end: layers 0..20 (through K_DUAL_QKV / K_WQB_IN) run M_hi rows,
                                 * then trailing cuttable prompt rows drop and the rest of L20..L39 + head + draft run M_lo rows */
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
/* opt-in (DSV41_MOE_GU_SH2=1, needs DSV41_MOE_GU_TILE=1 and DSV41_MOE_GU_SH_K4=1):
 * K_MOE_GU_SH launches with 17 <= l->M <= 96 run TDM-ring routed (3 WGs/task, N=32/wave) + 6-wave Split-K
 * shared (18 WGs/shared-chunk, block 192, grid = sh * 18 + T * 3 WGs, same 160B Dsv41MoeGuSharedArgs):
 *   - M 17..48: k_dsv41_moe_gu_w4a8_sh2_v5_n32_s2nb3.bin     (LDS 116224, sha 6dbbf1019b84)
 *   - M 49..96: k_dsv41_moe_gu_w4a8_sh2_w15_s10_s2nb2_nt.bin (LDS  57344, sha d45c98eae1bc)
 * Wins over DSV41_MOE_GU_MID at M 17..96. M <= 16 keeps BN96 or K4. H 5120 and I_local 576 only. */
#define PL_GU_SH2_MIN_M   17u
#define PL_GU_SH2_SPLIT_M 48u
#define PL_GU_SH2_MAX_M   PL_MAX_M
#define PL_GU_SH2_BLOCK   192u
#define PL_GU_SH2_V5_LDS  116224u
#define PL_GU_SH2_W15_LDS 57344u
void dsv41_kernels_use_gu_sh2(int on);
int  dsv41_gu_sh2_enabled(void);
int  dsv41_launch_gu_sh2_v5(const Dsv41Launch *l);
int  dsv41_launch_gu_sh2_w15(const Dsv41Launch *l);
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
/* opt-in (DSV41_SELECT1=1, optional DSV41_SELECT1_MAX=7..384 default 256): the index planner replaces
 * the K_SELECT rounds of each index layer by one K_SELECT1 launch (select1_min for wide c64 M=8..max,
 * filling up to 252 WGs for M<=7). Steps above max_m or exceeding select1 score limits fall back cleanly
 * to K_SELECT. Workgroups synchronize per task, so queue barriers must stay on (no overlap mode).
 * Set before dsv41_arena_init. */
#define PL_SEL1_BLOCK     256u
#define PL_SEL1_LDS       87360u
#define PL_SEL1_DEF_MAX_M 256u
#define PL_SEL1_CAP_MAX_M 384u
#define PL_SEL1_W3_MAX_M  1024u               /* the limit with DSV41_SELECT_W3_1024=1 */
#define PL_SEL1_SYNC_TASK (72u * 8u)          /* 576 B/task */
#define PL_SEL1_PAIR_TASK (256u * 24u * 8u)   /* 49,152 B/task */
void     dsv41_kernels_use_select1(int on);
void     dsv41_kernels_set_select1_max(uint32_t max_m);
int      dsv41_select1_enabled(void);
uint32_t dsv41_select1_max(void);
uint64_t dsv41_select1_sync_bytes(uint32_t arena_max_m);
uint64_t dsv41_select1_pairs_bytes(uint32_t arena_max_m);
uint32_t dsv41_select1_max_wgs(uint32_t arena_max_m);
/* Set before loading kernels and constructing plans. Only the routed 112-byte ABI. */
#define PL_GU_BIG_BLOCK 192u
#define PL_GU_BIG_LDS   12288u
void dsv41_kernels_use_gu_big(int on);
/* opt-in (DSV41_MOE_GU_RUN=1 or 2, requires DSV41_MOE_GU_BIG=1): the M > PL_MAX_M routed GU runs
 * k_dsv41_moe_gu_w4a8_run{1,2}_tile.bin: one 16-column tile per wave, 6 WGs/task (I_local/96).
 * Same 112B arguments, 16xK128 tiled weights, and output bytes as the big_tile blob. */
#define PL_GU_RUN1_LDS  43008u
#define PL_GU_RUN2_LDS  85504u
int  dsv41_kernels_use_gu_run(int mode);   /* 0 off, 1 or 2; -1: other value */
int  dsv41_gu_run_mode(void);
uint32_t dsv41_gu_big_lds(void);           /* LDS and workgroups per task of the blob that runs M > PL_MAX_M */
uint32_t dsv41_gu_big_wgs(void);
/* opt-in (DSV41_MOE_DN_BIG=1, requires DSV41_MOE_DN_TILE=1): routed K_MOE_DN M > PL_MAX_M (Mode 2)
 * runs k_dsv41_moe_dn_w4a8_k640_big_tile.bin (block 256, LDS 12288, 10 WGs/task). */
#define PL_DN_BIG_BLOCK 256u
#define PL_DN_BIG_LDS   12288u
void dsv41_kernels_use_dn_big(int on);
/* opt-in (DSV41_MOE_DN_RUN=1 or 2, requires DSV41_MOE_DN_BIG=1):
 * 1 = k_dsv41_moe_dn_w4a8_run_tile.bin (d8 NT_RT opt, 160 VGPR),
 * 2 = k_dsv41_moe_dn_w4a8_run_d6_tile.bin (d6 NT opt, 128 VGPR).
 * Same 176B arguments, 16xK128 tiled weights, grid (10 WGs/task), block (256), and LDS (12288). */
int  dsv41_kernels_use_dn_run(int mode);   /* 0 off, 1 (d8_ntrt_opt) or 2 (d6_nt_opt); -1: other value */
int  dsv41_dn_run_mode(void);
int  dsv41_dn_run_enabled(void);
uint32_t dsv41_dn_big_lds(void);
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
 * (off by default; replaces the M32X64 build for it; with DSV41_GEMM_K4_WIDE up to PL_GEMM_K4_WIDE_WQ_B rows),
 * bit5=W_SH_DN (32, off by default; with DSV41_GEMM_K4_WIDE up to PL_GEMM_K4_WIDE_LIMIT rows). */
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
 * exchange f32 partials through B_GEMM_PART (PL_GEMM_C8_PART bytes per tile, never cleared). The blob writes nothing on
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
 * (32x32 tile, 4 waves = 128 thr, LDS 168960, ks=1, compact ws).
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
 * 2x2-wave 4-buffer cluster TDM MXFP8 GEMMs (ks=1, compact ws), M ranges per bit:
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
/* opt-in (DSV41_GEMM_M1024=1, needs DSV41_GEMM_PLANE=1, PL_FUSE_EPI and cluster packets):
 * replaces the 83 remaining M=385..1024 big2d GEMMs (WQ_B 39x, SH_DN 39x, COMP 4x, DKV 1x) with cluster-TDM c512:
 *   - WQ_B (EPI_QROPE): M 385..512 -> K_GEMM_M1024_64, M 513..1024 -> K_GEMM_M1024_128
 *   - SH_DN (f32):      M 385..768 -> K_GEMM_M1024_64, M 769..1024 -> K_GEMM_M1024_128
 *   - COMP (G=1/2):     M 385..1024 -> K_GEMM_C512_0 (m32n64_k256_c4x2, PL_G_PLANAR|PL_G_SHARED_X)
 *   - DKV  (f32):       M 385..512 -> K_GEMM_C512_0, M 513..1024 -> K_GEMM_C512_1 */
#define PL_GEMM_M1024_MIN_M       385u
#define PL_GEMM_M1024_MAX_M       PL_MAX_M_BIG
#define PL_GEMM_M1024_BLOCK       128u
#define PL_GEMM_M1024_CLUSTER     8u
#define PL_GEMM_M1024_LDS_64      105120u
#define PL_GEMM_M1024_LDS_128     144544u
void dsv41_kernels_use_gemm_m1024(int on);
int  dsv41_gemm_m1024_enabled(void);
static inline int dsv41_kernel_is_gemm_m1024(int k) { return k == K_GEMM_M1024_64 || k == K_GEMM_M1024_128; }
/* opt-in (DSV41_ENGRAM_BIGM=1, on top of DSV41_GEMM_PLANE): Engram W_ENG_WKV
 * (25600 x 6144, BF16 output, ws not expanded) on the cluster TDM GEMMs
 * M 384..512 -> k_dsv41_gemm_mxfp8_bigm_m128n416f.bin; M 513..1024 -> k_dsv41_gemm_mxfp8_bigm_m256n416f.bin. */
#define PL_ENG_BIGM_BLOCK     128u
#define PL_ENG_BIGM_MIN_M     384u
#define PL_ENG_BIGM_SPLIT_M   512u
#define PL_ENG_BIGM_MAX_M     PL_MAX_M_BIG
#define PL_ENG_BIGM_N         25600u
#define PL_ENG_BIGM_KP        6144u
#define PL_ENG_BIGM_N_CLUST   31u
#define PL_ENG_BIGM_LDS_128   313792u
#define PL_ENG_BIGM_LDS_256   321984u
void dsv41_kernels_use_engram_bigm(int on);
int  dsv41_engram_bigm_enabled(void);
static inline int dsv41_kernel_is_engram_bigm(int k) { return k >= K_GEMM_ENG_128 && k < K_GEMM_ENG_END; }
/* opt-in (DSV41_GEMM_WOB_128X160=1, needs DSV41_GEMM_PLANE=1, PL_FUSE_EPI and cluster packets):
 * W_WO_B (5120 x 2048, EPI_PUSH) 128x160 K=256 c4x2 cluster TDM GEMM for M 513..1024 (256 WGs, cl=8). */
#define PL_WOB_128X160_MIN_M   513u
#define PL_WOB_128X160_MAX_M   PL_MAX_M_BIG
#define PL_WOB_128X160_BLOCK   128u
#define PL_WOB_128X160_CLUSTER 8u
#define PL_WOB_128X160_WGS     256u
#define PL_WOB_128X160_LDS     311616u
void dsv41_kernels_use_wob_128x160(int on);
int  dsv41_wob_128x160_enabled(void);
/* opt-in (DSV41_WIDEK_DRAFT=1, on top of DSV41_GEMM_PLANE):
 *   1. W_DPROJ (N=5120, K=15360, f32, EPI_NONE) for M in 97..1024 runs k_dsv41_gemm_mxfp8_wk_m64n128_c4x2.bin
 *      (64x128 c4x2, block 128, cluster 8, LDS 233344, grid ceil(M/256) * 160 WGs; M <= 96 falls back).
 *   2. W_ENG_WKV (N=25600, K=6144, bf16, EPI_NONE, 2 launches) for M in 97..512 runs
 *      k_dsv41_gemm_mxfp8_bigm_m128n224_b6.bin (128x224 6-buf, block 128, cluster 2*ceil(M/128), LDS 308544,
 *      grid 58 * cluster WGs; M <= 96 and M > 512 fall back cleanly).
 *   3. Dense draft GEMMs (layers 40..42, 3 x 6 = 18 launches) run verified c512 / k4 winners where eligible
 *      (W_WQ_B & W_WO_B -> c512_m64n128_ntrt @ M 129..256 / c512_m32n64 @ 128 / c512_m128n128 @ 257..512;
 *       W_WO_A, W_WQKV_A, W_SH_GU -> c512_m32n64_base @ M 128..512; W_SH_DN -> m32x32_k4 @ M 97..384),
 *      independent of DSV41_GEMM_C512 / DSV41_GEMM_K4_WIDE. Zero new weight layouts or arena buffers. */
#define PL_WIDEK_DPROJ_MIN_M   (PL_MAX_M + 1u)
#define PL_WIDEK_DPROJ_MAX_M   PL_MAX_M_BIG
#define PL_WIDEK_DPROJ_BLOCK   128u
#define PL_WIDEK_DPROJ_CLUSTER 8u
#define PL_WIDEK_DPROJ_LDS     233344u
#define PL_WIDEK_DPROJ_N       5120u
#define PL_WIDEK_DPROJ_KP      15360u
#define PL_WIDEK_DPROJ_N_CLUST 20u    /* 5120 / (128 * 2) = 20; 20 * 8 = 160 WGs per 256 rows */
#define PL_WIDEK_ENG_MIN_M     (PL_MAX_M + 1u)
#define PL_WIDEK_ENG_MAX_M     PL_ENG_BIGM_SPLIT_M   /* 512: kernel enforces S = ceil(M/128) <= 4 */
#define PL_WIDEK_ENG_BLOCK     128u
#define PL_WIDEK_ENG_LDS       308544u
#define PL_WIDEK_ENG_N_CLUST   58u    /* ceil(25600 / (2 * 224)) = 58 */
void dsv41_kernels_use_widek_draft(int on);
int  dsv41_widek_draft_enabled(void);
/* opt-in (DSV41_C64_V3=1, on top of DSV41_GEMM_PLANE):
 * Wires all verified 0-ULP zero-split-K c64 v3 winners (8 dense/fused GEMMs, c38/c15 routers,
 * seam4c TDM_FN, top/base tx4 LM heads, MoE GU W6 + DN W4 TDM-ring, dqkv_v5_dpp, iqw_ms3_b256,
 * index_h32_w3_wg128, csa2_dpp_coex, idx_key_v2_coex). Zero new weight layouts or arena buffers. */
#define PL_V3_MIN_M           (PL_MAX_M + 1u)
#define PL_V3_GEMM_MAX_M      256u
#define PL_V3_WQB_MIN_M       129u
#define PL_V3_WQB_MAX_M       192u
#define PL_V3_SH_MAX_M        384u
#define PL_V3_K16_MAX_M       512u
#define PL_V3_ROUTER_MAX_M    256u
#define PL_V3_HEAD_MAX_M      256u
#define PL_V3_BASE_MAX_M      160u
#define PL_V3_GEMM_BLOCK      128u
#define PL_V3_K1_C1X1_LDS     253760u
#define PL_V3_K1_WOA_LDS      253760u
#define PL_V3_K1_WOB_LDS      154432u
#define PL_V3_K1_WQB_LDS      211584u
#define PL_V3_SH_DN_LDS       97600u
#define PL_V3_DPROJ_LDS       265728u
#define PL_V3_ENG_LDS         233472u
#define PL_V3_SH_GU_LDS       253760u
#define PL_V3_RT_C38_LDS      314896u
#define PL_V3_RT_C15_LDS      140816u
#define PL_V3_SEAM_TG4C_LDS   81312u
#define PL_V3_HEAD_BLOCK      1024u
#define PL_V3_HEAD_LDS        270336u
#define PL_V3_BASE_BLOCK      512u
#define PL_V3_BASE_LDS        270336u
#define PL_V3_GU_LDS          79872u
#define PL_V3_DN_LDS          94208u
#define PL_V3_DQKV_LDS        16u
#define PL_V3_IQW_BLOCK       256u
#define PL_V3_IQW_LDS         40960u
#define PL_V3_H32_BLOCK       128u
#define PL_V3_CSA2_LDS        16u
#define PL_V3_IKEY_LDS        4224u
void dsv41_kernels_use_c64_v3(int on);
int  dsv41_c64_v3_enabled(void);
static inline int dsv41_kernel_is_v3_gemm(int k) { return k >= K_GEMM_V3_K1_C1X1 && k < K_GEMM_V3_END; }
static inline int dsv41_kernel_is_v3_cl6(int k)  { return k == K_GEMM_V3_K1_WOA || k == K_GEMM_V3_K1_WOB || k == K_GEMM_V3_K1_WQB; }
int  dsv41_launch_router_v3_c38(const Dsv41Launch *l);
int  dsv41_launch_router_v3_c15(const Dsv41Launch *l);
int  dsv41_launch_seam_v3(const Dsv41Launch *l);
int  dsv41_launch_head_v3(const Dsv41Launch *l);
int  dsv41_launch_base_v3(const Dsv41Launch *l);
int  dsv41_launch_moe_gu_v3(const Dsv41Launch *l);
int  dsv41_launch_moe_dn_v3(const Dsv41Launch *l);
int  dsv41_launch_dqkv_v3(const Dsv41Launch *l);
int  dsv41_launch_iqw_v3(const Dsv41Launch *l);
int  dsv41_launch_h32_v3(const Dsv41Launch *l);
int  dsv41_launch_csa2_v3(const Dsv41Launch *l);
int  dsv41_launch_ikey_v3(const Dsv41Launch *l);
/* opt-in (DSV41_C64_V4=1, needs DSV41_C64_V3=1, DSV41_GEMM_PLANE=1 and cluster packets):
 * Wires all 4 verified 0-ULP c64 v4 winners on top of v3:
 *   1. Lock-free 2-launch select2 s2_c32_q12_bw (M <= select1_max, cap 384; Pass 1 filter LDS 12336 + Pass 2 root LDS 12616)
 *   2. MoE GU N=32 b128 TDM-ring (M > 256, T*3 WGs, blk 192, LDS 99328; keeps v3 GU W6 at M <= 256)
 *   3. MoE DN b128 STH=4 TDM-ring (M > 96, T*10 WGs drop-in, blk 256, LDS 104448)
 *   4. Index Score H32 p2 hybrid w3_c4_vopd (phase 2 layers 24,28,32,36, blk 32, LDS 0, grid >> 2, tile_shift - 2;
 *      keeps v3 w3_wg128_xrow on p0/p1)
 * Zero new weight layouts or arena buffers (memcmp(arena_off, arena_on) == 0). */
#define PL_V4_SEL2_FILTER_LDS 12336u
#define PL_V4_SEL2_ROOT_LDS   12616u
#define PL_V4_GU_V3_MAX_M     256u
#define PL_V4_GU_LDS          99328u
#define PL_V4_GU_WGS          3u
#define PL_V4_DN_LDS          104448u
#define PL_V4R1_DN_LDS        71680u
#define PL_V4_H32_P2_BLOCK    32u
void dsv41_kernels_use_c64_v4(int on);
int  dsv41_c64_v4_enabled(void);
int  dsv41_launch_sel2_filter_v4(const Dsv41Launch *l);
int  dsv41_launch_sel2_root_v4(const Dsv41Launch *l);
int  dsv41_launch_moe_gu_v4(const Dsv41Launch *l);
int  dsv41_launch_moe_dn_v4(const Dsv41Launch *l);
int  dsv41_launch_h32_v4(const Dsv41Launch *l);
/* opt-in (DSV41_C64_V5=1, needs DSV41_C64_V4=1, DSV41_C64_V3=1, DSV41_GEMM_PLANE=1 and cluster packets):
 * Wires the v5 kernels on top of v4:
 *   - Dense GEMMs (cl=1, zero K_GEMM_V3_K1_WQB dispatches): m64n64_nb3_nt (WQ_B 97..256, WO_B 257..384),
 *     m64n128_nb3_nt (WQ_B 257..384), m32n64_k512_nb3_nt (WQKV_A & W_DKV 257..384), lifted c3x2_nb3 (WO_A & W_COMP 257..384)
 *   - Routers: c47_16x48_nt (main E=384 M 97..384), c51_16x16_nt (draft E=128 M 80..320)
 *   - Head Wide W2 lifted: top_head_v3_192 M<=384, base_head_v3_160 M<=320
 *   - HC Seam tg4c_v3 lifted: M<=384
 *   - MoE GU N=32 T*3: gu_w12_n32_s2nb3 (M 97..256, LDS 116224) + gu_w10_n32_s2nb2 (M 257..384, LDS 91648)
 *   - Attention: attn_inv_v5_nt (0-ULP bit-exact drop-in for all K_ATTN_INV) */
#define PL_V5_GEMM_MAX_M          384u
#define PL_V5_GEMM_M64N64_LDS     111936u
#define PL_V5_GEMM_M64N128_LDS    154880u
#define PL_V5_GEMM_M32N64_LDS     154432u
#define PL_V5_RT_C47_LDS          278544u
#define PL_V5_RT_C51_LDS          139280u
#define PL_V5_RT_MAIN_MAX_M       384u
#define PL_V5_RT_DRAFT_MIN_M      80u
#define PL_V5_RT_DRAFT_MAX_M      320u
#define PL_V5_HEAD_MAX_M          384u
#define PL_V5_BASE_MAX_M          320u
#define PL_V5_SEAM_MAX_M          384u
#define PL_V5_GU_NB3_LDS          116224u
#define PL_V5_GU_NB2_LDS          91648u
#define PL_V5_GU_NB3_MAX_M        256u
#define PL_V5_GU_NB2_MAX_M        384u
#define PL_V5_ATTN_INV_LDS        152576u
void dsv41_kernels_use_c64_v5(int on);
int  dsv41_c64_v5_enabled(void);
static inline int dsv41_kernel_is_v5_gemm(int k) { return k >= K_GEMM_V5_M64N64 && k < K_GEMM_V5_END; }
int  dsv41_launch_router_v5_c47(const Dsv41Launch *l);
int  dsv41_launch_router_v5_c51(const Dsv41Launch *l);
int  dsv41_launch_moe_gu_v5_nb3(const Dsv41Launch *l);
int  dsv41_launch_moe_gu_v5_nb2(const Dsv41Launch *l);
int  dsv41_launch_attn_inv_v5(const Dsv41Launch *l);
/* opt-in independent switches (DEFAULT OFF = 0, each requires DSV41_C64_V5=1):
 *   - DSV41_ROUTER_V6_R2=1:     Router r6_16x48 (102d16635e25, LDS 308240, main E=384 M 97..384)
 *   - DSV41_SEAM_V6_PACK=1:     HC Seam tg4c_v6_pack2 (592d435cd8d4, LDS 81312, all tg4c launches M 65..384)
 *   - DSV41_MOE_GU_V6C_REAL=1:  Real-routing MoE GU schedule M 1..384 + 1024 (1-3 tile_w32, 4-63 v5_s2nb3,
 *                               64-160 w15_s10_s2nb2_nt, 161-320 and 1024 w15_s10_s1nb3_nt, 321-384 w15_s10_s2nb3_ntrt,
 *                               385-1023 v4)
 *   - DSV41_MOE_DN_V6C_LOWM=1:  MoE DN v4_b128 extended down to M 17..96 (M<=16 keeps Mode 3 / k640_w32) */
#define PL_V6_RT_R2_LDS           308240u
#define PL_V6_SEAM_PACK_LDS       81312u
#define PL_V6C_GU_MIN_M           4u
#define PL_V6C_GU_NB3_MAX_M       63u
#define PL_V6C_GU_S2NB2_MAX_M     160u
#define PL_V6C_GU_S1NB3_MAX_M     320u
#define PL_V6C_GU_S2NB3_MAX_M     384u
#define PL_V6C_GU_S2NB2_LDS       57344u
#define PL_V6C_GU_S1NB3_LDS       45056u
#define PL_V6C_GU_S2NB3_LDS       81920u
#define PL_V6C_DN_MIN_M           17u
/* opt-in select2 (needs DSV41_C64_V4=1):
 *   - DSV41_SELECT_W3=1: w3_top3_c32_q12 filter (d0019a03d716, LDS 20592) + w3_root (78e5bb114f48, LDS 20864). */
#define PL_W3_SEL2_FILTER_LDS     20592u
#define PL_W3_SEL2_ROOT_LDS       20864u
void dsv41_kernels_use_select_w3(int on);
int  dsv41_select_w3_enabled(void);
/* DSV41_SELECT_W3_1024=1 (needs DSV41_SELECT_W3=1 and DSV41_SELECT1=1): the two W3 kernels also select in steps of 385 to
 * 1,024 rows, in place of the K_SELECT rounds. The kernels have no row limit. The row limit is then PL_SEL1_W3_MAX_M whatever
 * DSV41_SELECT1_MAX says; that setting still ends at 384. The arena of each GPU grows by 64 MB (640 rows, 49,728 B, twice). Set before dsv41_arena_init. */
void dsv41_kernels_use_select_w3_1024(int on);
int  dsv41_select_w3_1024_enabled(void);
/* DSV41_SELECT_MIXED=1 (needs DSV41_SELECT_W3=1 and DSV41_SELECT1=1): which layers of a step use the W3 pair in place of the K_SELECT rounds.
 * Without it one row the pair cannot take sends all rows of the layer back to the rounds: more than 262,144 keys, or no block task in layers 20..36.
 *   - a task may have up to 589,824 keys (12 loads a thread, 48 groups; the kernels keep no bit a key);
 *   - layer 20: rows of at most 16,384 tokens go without a block task;
 *   - all rows at or below 16,384 tokens: W3 in layers 20..36, and the rounds (one launch) in layers 2, 8, 14.
 * A row above 589,824 keys, or one with no more keys than winners, still keeps the rounds. */
void dsv41_kernels_use_select_mixed(int on);
int  dsv41_select_mixed(void);
/* DSV41_SELECT_W3_FULL=1 (needs DSV41_SELECT_MIXED=1, DSV41_SELECT_W3=1, DSV41_SELECT1=1):
 * Eliminates W3 select2 fallbacks for BOTH short rows (1 <= n <= k, NULL scores, exact identity emit)
 * and long rows (589,824 < n <= 1,048,576 via second filter blob q22_s_filter routed on round=2).
 * Blobs: q12_s_filter (6a7bf289d102, LDS 20592), q22_s_filter (f157feb57fc7, LDS 20592), s_root (b956ac92f02c, LDS 20864). */
void dsv41_kernels_use_select_w3_full(int on);
int  dsv41_select_w3_full_enabled(void);
int  dsv41_launch_sel2_filter_w3(const Dsv41Launch *l);
int  dsv41_launch_sel2_filter_w3_q22(const Dsv41Launch *l);
int  dsv41_launch_sel2_root_w3(const Dsv41Launch *l);
/* DSV41_MOE_DN_V4R1=1 (needs DSV41_C64_V4=1, DSV41_MOE_DN_BIG=1, DSV41_MOE_DN_TILE=1):
 * Drop-in 4-WG/CU (32 waves/CU, LDS 71680) MoE DN v4r1_s2nb3 (fa72bb78cb9f, 5832 B) replacing v4_b128 on all big_dn steps. */
void dsv41_kernels_use_moe_dn_v4r1(int on);
int  dsv41_moe_dn_v4r1_enabled(void);
/* DSV41_DRAFT_FUSE_SH=1 (needs PL_FUSE_SHARED): decide PL_FUSE_SHARED per layer group
 * (target M <= PL_MAX_M vs draft 5*batch <= PL_MAX_M) instead of step-wide, so draft L40..42 keep the
 * fused shared expert (K_MOE_GU_SH + K_MOE_DN_SH) whenever draft rows <= 96 even when target M > 96,
 * and target L0..39 keep it whenever target M <= 96 even when draft rows > 96. */
void dsv41_kernels_use_draft_fuse_sh(int on);
int  dsv41_draft_fuse_sh_enabled(void);
/* DSV41_MOE_DN_SH_M384=1 (needs PL_FUSE_SHARED, DSV41_C64_V4=1, DSV41_MOE_DN_BIG=1,
 * DSV41_MOE_DN_TILE=1, DSV41_MOE_DN_V4R1=1): target layers L0..39 with 97 <= M <= 384 keep SH_GU
 * writing B_SH_ACT (preserving PAIR_RT_SHGU), drop standalone SH_DN, run fused K_MOE_DN_SH
 * (k_dsv41_moe_dn_w4a8_v4r1_s2nb3_sh1.bin, ca3962a1feb2, 10308 B, block 256, LDS 71680, karg 224 B
 * Dsv41MoeDnSharedBArgs reading B_SH_ACT), and switch AR_PUSH from 2-buf to 1-buf (B_MOE_OUT only).
 * Orthogonal to DSV41_DRAFT_FUSE_SH (draft L40..42 untouched unless DSV41_DRAFT_FUSE_SH=1). */
#define PL_MOE_DN_SH_M384_MAX_M 384u
#define PL_MOE_DN_SH_M384_BLOCK 256u
#define PL_MOE_DN_SH_M384_LDS   71680u
#define PL_MOE_DN_SH_M384_KARG  224u
void dsv41_kernels_use_moe_dn_sh_m384(int on);
int  dsv41_moe_dn_sh_m384_enabled(void);
int  dsv41_launch_moe_dn_sh_m384(const Dsv41Launch *l);
void dsv41_kernels_use_moe_gu_exit(int on);
int  dsv41_moe_gu_exit_enabled(void);
/* Opt-in, default off (CPU tests only, no GPU run yet):
 *   - DSV41_MOE_GU_EXIT_ALL=1: swap the five remaining MoE GU slots (sh2_v5, sh2_w15,
 *     v6c s2nb2, v6c s2nb3, r32) to their EXIT_ROWS=1 builds (same ABI, grid, and LDS).
 *   - DSV41_ROUTER_V6_STORE={1,2}: swap router_v6_r2 (DSV41_ROUTER_V6_R2=1) to winners (1:
 *     omits 672 private LDS candidate writes/WG, keeps global scores) or noscore (2: omits
 *     global raw score stores on fast path); same 96 B kernarg ABI and 308240 B LDS. */
void dsv41_kernels_use_moe_gu_exit_all(int on);
int  dsv41_moe_gu_exit_all_enabled(void);
void dsv41_kernels_use_router_v6_store(int mode);
int  dsv41_router_v6_store_mode(void);
void dsv41_kernels_use_router_v6_r2(int on);
int  dsv41_router_v6_r2_enabled(void);
void dsv41_kernels_use_seam_v6_pack(int on);
int  dsv41_seam_v6_pack_enabled(void);
void dsv41_kernels_use_moe_gu_v6c_real(int on);
int  dsv41_moe_gu_v6c_real_enabled(void);
void dsv41_kernels_use_moe_dn_v6c_lowm(int on);
int  dsv41_moe_dn_v6c_lowm_enabled(void);
int  dsv41_c64_v6_enabled(void);
int  dsv41_launch_router_v6_r2(const Dsv41Launch *l);
int  dsv41_launch_seam_v6(const Dsv41Launch *l);
/* opt-in, DEFAULT OFF, each requires DSV41_C64_V5=1:
 *   - DSV41_PUSH_NT=1:       M > 96: the kernels that push into the inboxes use th:TH_STORE_NT stores (same scope, same values).
 *   - DSV41_SEAM_V7_BF16=1:  every tg4c launch (M 65..384) uses the seam build that reads the mix weights fn as BF16. Wins over
 *                            DSV41_SEAM_V6_PACK. Blob and fn pointer both follow dsv41_launch_seam_v7. */
#define PL_V7_SEAM_BF16_LDS       81312u
#define PL_PUSH_NT_KERNELS        5
void dsv41_kernels_use_push_nt(int on);
int  dsv41_push_nt_enabled(void);
int  dsv41_launch_push_nt(const Dsv41Launch *l);     /* 0: no; else 1 + index of the build */
/* DSV41_SEAM_SMALL_NT=1 (needs DSV41_PUSH_NT=1, DSV41_SEAM_V6_PACK=1 and DSV41_SEAM_TG4C=1), steps and draft steps of 17..96 rows:
 *   - every push runs a build with NT stores: ar_push that of DSV41_PUSH_NT, WO_B one of three (whole lines, K_GEMM_K4, K_GEMM_C512_0), each equal to
 *     its kernel but for the hint of the far stores;
 *   - the seams of 49..64 rows run tg4c pack2 in place of tg1_v2; with DSV41_SEAM_V7_BF16=1 those of 17..64 rows run tg4c_v7_bf16.
 * The two belong together: pack2 only pays behind a push with the hint. */
#define PL_SEAM_SMALL_MIN_M       17u
#define PL_SEAM_SMALL_PACK2_MIN_M 49u
void dsv41_kernels_use_seam_small_nt(int on);
int  dsv41_seam_small_nt_enabled(void);
/* DSV41_SEAM_S4 (DEFAULT 0, requires DSV41_SEAM_SMALL_NT=1): 1 = the seams of 17..PL_SEAM_S4_MAX_M rows with four pushes and mix weights run
 * hc_seam_s4 (ten groups of 288 threads per four rows, one group a CU), same bits as pack2; the Engram halves, the final seam and more rows run pack2.
 * 2 = the same with BF16 mix weights: hc_seam_s4_bf16, else tg4c_v7_bf16; it turns DSV41_SEAM_V7_BF16 on. */
#define PL_SEAM_S4_MAX_M          72u
#define PL_SEAM_S4_BLOCK          288u
#define PL_SEAM_S4_LDS            241024u
#define PL_SEAM_S4_BF16_LDS       195968u
void dsv41_kernels_use_seam_s4(int mode);
int  dsv41_seam_s4_mode(void);
int  dsv41_launch_seam_s4(const Dsv41Launch *l);         /* 0: no; 1 F32, 2 BF16 */
#define PL_WOB_SMALL_NT_KERNELS   3
int  dsv41_launch_wob_small_nt(const Dsv41Launch *l);    /* 0: no; else 1 + index of the build */
/* DSV41_PUSH_ST16=1, on top of DSV41_C64_V5: every ar_push of 97 rows or more (target, embedding, draft) runs
 * k_dsv41_ar_push_st16: 16 bytes a lane in place of 4, a quarter of the workgroups. Its stores have the NT hint, with and without DSV41_PUSH_NT.
 * Code and grid must change together: the 4-byte kernel on the small grid would leave 3 of 4 rows out. dsv41_plan_check compares them. */
void dsv41_kernels_use_push_st16(int on);
int  dsv41_push_st16_enabled(void);
int  dsv41_launch_push_st16(const Dsv41Launch *l);
uint32_t dsv41_ar_push_wgs(const Dsv41Launch *l);
void dsv41_kernels_use_seam_v7_bf16(int on);
int  dsv41_seam_v7_bf16_enabled(void);
int  dsv41_launch_seam_v7(const Dsv41Launch *l);
/* opt-in router r7_mc4 (on top of DSV41_C64_V5):
 *   - DSV41_ROUTER_V6F_R7=1: Router r7_mc4 (02af2ba56e19, M 257..384, cluster=4,
 *     block=256|(4<<16), grid_wgs=32*ceil(M/64), LDS 308240; r6 below). */
#define PL_V6F_RT_R7_MIN_M        257u
#define PL_V6F_RT_R7_MAX_M        384u
#define PL_V6F_RT_R7_LDS          308240u
#define PL_V6F_RT_R7_CLUSTER      4u
void dsv41_kernels_use_router_v6f_r7(int on);
int  dsv41_router_v6f_r7_enabled(void);
int  dsv41_launch_router_v6f_r7(const Dsv41Launch *l);
/* DSV41_ROUTER_M1024=1 (on top of DSV41_C64_V5): target layers (0..39) in steps above PL_V5_RT_MAIN_MAX_M = 384 rows, in place of
 * router_v3 (385..1023) and router_v3_kt64 (1024):
 *   385..512   r4 (31eebf520248), 16 rows x 48 experts a group, LDS 308240. Its fast path needs at most 256 groups = 512 rows.
 *   513..1024  p_d3 (fa4f3b6e9b9f), 32 rows x 48 experts, 8 groups a tile, tiles rounded up to 4, clusters of 4, LDS 327184. 256 groups at 1,024 rows:
 *              one on every CU, so nothing may run beside it. Scratch behind the scores in B_ROUTER_PART: 3072 + 6144 x tiles of the 7 x 384 x M words.
 * Counters 1 + ceil(M/16) at most, 33 of the 96 u32 at KC_ROUTER. The engine gives the launch and the one behind it (which reads the task list and
 * n_tasks) a normal barrier in every mode. Returns 0, 4 or 32 (rows a tile of p_d3). */
#define PL_RT_M1024_MIN_M         385u
#define PL_RT_M1024_R4_MAX_M      512u
#define PL_RT_R4_LDS              308240u
#define PL_RT_P_LDS               327184u
#define PL_RT_P_CLUSTER           4u
void dsv41_kernels_use_router_m1024(int on);
int  dsv41_router_m1024_enabled(void);
int  dsv41_launch_router_m1024(const Dsv41Launch *l);
/* opt-in (on top of DSV41_C64_V5):
 *   - DSV41_ROUTER_R6M17=1: target layers (0..39), M 17..96: router r6 with its fast path from 17 rows on (e357ad4543b4),
 *     block 256, grid_wgs = 8*ceil(M/16), LDS 308240, counters as router_fast (1 + ceil(M/16) u32). Wins over DSV41_ROUTER_FAST and
 *     DSV41_ROUTER_FAST_PRIVATE there. Draft layers and M <= 16 stay with DSV41_ROUTER_FAST or the default. */
#define PL_R6M17_MIN_M            17u
#define PL_R6M17_MAX_M            96u
#define PL_R6M17_LDS              308240u
void dsv41_kernels_use_router_r6m17(int on);
int  dsv41_router_r6m17_enabled(void);
int  dsv41_launch_router_r6m17(const Dsv41Launch *l);
/* opt-in (on top of DSV41_C64_V5):
 *   - DSV41_ROUTER_S8=1: target layers (0..39), M 17..96: split-K8 cluster-8 router r9_s8v2_64x32
 *     (0bee33655985), block 256, grid_wgs = 96*ceil(M/64), cluster 8, LDS 130560, counters [0..1]
 *     in KC_ROUTER (zeroed at init, self-reset to 0). Normal barriers on both sides (nothing runs
 *     beside it because cluster 0 polls counter[0]). Wins over ROUTER_R6M17 / ROUTER_FAST at M 17..96. */
#define PL_RT_S8_MIN_M            17u
#define PL_RT_S8_MAX_M            96u
#define PL_RT_S8_LDS              130560u
#define PL_RT_S8_CLUSTER          8u
void dsv41_kernels_use_router_s8(int on);
int  dsv41_router_s8_enabled(void);
int  dsv41_launch_router_s8(const Dsv41Launch *l);
/* opt-in (needs DSV41_ROUTER_M1024=1 and DSV41_MOE_GU_R32=1):
 *   - DSV41_ROUTER_SORT4=1: zero-LDS 4-bucket descending DPP task sort (8+/4..7/2..3/1) for target
 *     layers M 385..512 (r4_sort4 26276ecae8c2, LDS 308240) and M 513..1024 (p_d3_sort4 5bdaade17e97,
 *     LDS 327184, cluster 4). Same packet shape and barriers as ROUTER_M1024; returns 0, 4 or 32. */
void dsv41_kernels_use_router_sort4(int on);
int  dsv41_router_sort4_enabled(void);
int  dsv41_launch_router_sort4(const Dsv41Launch *l);
int  dsv41_launch_moe_gu_v6c_s2nb2(const Dsv41Launch *l);
/* DSV41_MOE_GU_M1024=1 (needs DSV41_MOE_GU_V6C_REAL=1): s1nb3 at 385..480 rows, s2nb3 (_ntrt) at 960..1024 rows; v4 stays between.
 * Without it: v4 at 385..1023, s1nb3 at 1024. The ranges are the timed ones; the rows from 481 to 511 were not timed. */
#define PL_GU_M1024_S1NB3_MAX_M   480u
#define PL_GU_M1024_S2NB3_MIN_M   960u
void dsv41_kernels_use_moe_gu_m1024(int on);
int  dsv41_moe_gu_m1024_enabled(void);
int  dsv41_launch_moe_gu_v6c_s1nb3(const Dsv41Launch *l);
int  dsv41_launch_moe_gu_v6c_s2nb3(const Dsv41Launch *l);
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
/* DSV41_WOB_PUSH, DEFAULT 0. Only where K_GEMM_TDM runs WO_B (17..64 rows). The kernel cuts every 128 B line of the inbox in four far stores of 32 B. 1: the kernel writes f32 into B_PARTIAL and K_AR_PUSH sends it.
 * 2: another build of the kernel puts its rows together in LDS and sends whole lines (dsv41_launch_wob_line). */
#define PL_WOB_PUSH_MAX 2u
int  dsv41_kernels_use_wob_push(int mode);           /* 0, or -1: not a mode of this build */
int  dsv41_wob_push_mode(void);
int  dsv41_launch_wob_line(const Dsv41Launch *l);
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
/* DSV41_ROUTER_BF16_TDM=1 requires V3. Target only, at the row counts of dsv41_launch_router_kt.
 * The same 32 x 32 grid and 96-byte ABI apply. Draft (128 experts) keeps V3. */
#define PL_ROUTER_K64_LDS 149008u
#define PL_ROUTER_K128_LDS 280080u
void dsv41_kernels_use_router_bf16_tdm(int on);
int dsv41_router_bf16_tdm_enabled(void);
int dsv41_router_v3_enabled(void);
unsigned dsv41_launch_router_kt(const Dsv41Launch *l);
/* opt-in (DSV41_ROUTER_16X16=1, requires DSV41_ROUTER_V3=1): target K_ROUTER for PL_MAX_M < M <= max_m
 * (default PL_ROUTER_16X16_MAX_M = 256, override DSV41_ROUTER_16X16_MAX in 97..1024) runs
 * k_dsv41_router_16x16_tdm128_lf.bin (c7 16x16 BF16 TDM128, 100% lock-free, grid ceil(M/16)*(E/16),
 * block 256, LDS 140816, exact 96B Dsv41RouterArgs, counters [0..ceil(M/16)] inside KC_ROUTER's 96 u32).
 * Draft layers (E=128) keep V3; M > max_m keeps kt128/kt64/V3. */
#define PL_ROUTER_16X16_LDS   140816u
#define PL_ROUTER_16X16_MAX_M 256u
void dsv41_kernels_use_router_16x16(int on, uint32_t max_m);
int  dsv41_router_16x16_enabled(void);
uint32_t dsv41_router_16x16_max(void);
int  dsv41_launch_router_16x16(const Dsv41Launch *l);
/* opt-in (DSV41_ROUTER_FAST=1): K_ROUTER (17 <= M <= 96) runs k_dsv41_router_fast.bin
 * (ceil(M/16) * (E/16) WGs, block 256, LDS 49592, 7 u32 counters) and K_ROUTER_M16 (M <= 16)
 * runs k_dsv41_router_fast_m16.bin ((E/16) WGs, block 256, LDS 11912, 1 u32 counter). */
#define PL_ROUTER_FAST_LDS     49592u
#define PL_ROUTER_FAST_M16_LDS 11912u
void dsv41_kernels_use_router_fast(int on);
int  dsv41_router_fast_enabled(void);
/* DSV41_ROUTER_FAST_PRIVATE=1 selects the private ring only at the shapes of dsv41_launch_router_fast_private. */
#define PL_ROUTER_FAST_PRIVATE_LDS 73744u
void dsv41_kernels_use_router_fast_private(int on);
int dsv41_router_fast_private_enabled(void);
int dsv41_launch_router_fast_private(const Dsv41Launch *l);
/* row slabs of a step: 1 up to PL_MAX_M, else ceil(M / PL_SLAB) */
static inline uint32_t dsv41_slabs(uint32_t M) { return M > PL_MAX_M ? (M + PL_SLAB - 1) / PL_SLAB : 1; }
/* kernels whose code differs for M > PL_MAX_M: the engine runs "<blob stem>_big.bin" for them
 * (GEMM m6 row slabs, router_big, and the 96-row guards of embed / tap / draft norm / draft kv) */
int dsv41_kernel_needs_big(int k);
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
/* W_WQKV_A has its own start. The larger of this and the common limit below counts;
 * DSV41_GEMM_MID_MIN_WQKV_A overrides (32..95) */
#define PL_GEMM_MID_MIN_WQKV_A_M 64u
void dsv41_kernels_set_gemm_mid_min_wqkv_a(uint32_t m);
/* the M32X64 and K4 GEMM builds (when on) start above this M; DSV41_GEMM_MID_MIN overrides (32..95) */
#define PL_GEMM_MID_MIN_M 64u
void dsv41_kernels_set_gemm_mid_min(uint32_t m);
/* opt-in (DSV41_GEMM_K4_WIDE=n, requires DSV41_GEMM_K4=1): the K4 build also runs big steps of PL_MAX_M < M <= n
 * rows for the weights of its mask, plus the shared expert's W_SH_GU. W_WO_B stops at PL_GEMM_K4_WIDE_WO_B. 0 = off. */
#define PL_GEMM_K4_WIDE_LIMIT 384u
#define PL_GEMM_K4_WIDE_WO_B  256u
#define PL_GEMM_K4_WIDE_WQ_B  128u
void dsv41_kernels_set_gemm_k4_wide(uint32_t max_m);
/* opt-in (DSV41_GEMM_WOA_KS1=1, requires DSV41_GEMM_BIG2D=1): the big2d WO_A is not split along K above this many
 * rows. Above 384 rows the planner never splits it. */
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
#define PL_SEAM_TG8_MAX_M  768u   /* above it: tg16; 769..895 rows are not measured */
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
#define PL_SEAM_TG4C_WIDE_MAX_M 256u
#define PL_SEAM_TG4C_LDS   29076u
/* Server WIDE preset. The normal TG8 ceiling remains independent. */
#define PL_SEAM_WIDE_TG8_MAX_M 224u
void dsv41_kernels_use_seam_tg4c(int on);
void dsv41_kernels_set_seam_tg4c_max(uint32_t max_m);
uint32_t dsv41_seam_tg4c_max(void);
int dsv41_launch_tg4c(const Dsv41Launch *l);
int dsv41_seam_tg4c_enabled(void);
/* opt-in (DSV41_SEAM_WIDE=1, needs DSV41_SEAM_PUSH=1): the ordinary seam launches (four Lamport sources, stream, mixes and
 * norm: every K_HC_SEAM but the final one) of the tg8 / tg16 ranges run "<stem>_tg8w_push.bin" / "<stem>_tg16w_push.bin",
 * builds of the same source without the other call shapes (code below 32,640 bytes, the launch prefetch). Same grid, LDS,
 * kernargs and outputs. The final seam and the Engram launches keep the tg8 / tg16 blobs. Returns 8, 16 or 0. */
void dsv41_kernels_use_seam_wide(int on);
int dsv41_launch_seam_wide(const Dsv41Launch *l);
int dsv41_seam_wide_enabled(void);

/* opt-in (DSV41_SEAM16=1, needs DSV41_SEAM_PUSH=1 and cluster-packet runtime):
 * the 77 ordinary K_HC_SEAM launches (!first, !final, excludes Engram POST/MIX) at M 385..1024 run:
 *   - M 385..768:  k_dsv41_hc_seam_s16_n2_push.bin (block 256, cluster 10, LDS 122368, grid ceil(M/16)*10)
 *   - M 769..1024: k_dsv41_hc_seam_s16_n5_push.bin (block 640, cluster  4, LDS 305152, grid ceil(M/16)*4)
 * Barrier behind the preceding push stays (en_lp_pair rejects M > PL_MAX_M and seam16). */
#define PL_SEAM16_MIN_M       385u
#define PL_SEAM16_N2_MAX_M    768u
#define PL_SEAM16_N5_MIN_M    769u
#define PL_SEAM16_MAX_M       1024u
#define PL_SEAM16_N2_BLOCK    256u
#define PL_SEAM16_N2_CLUSTER  10u
#define PL_SEAM16_N2_LDS      122368u
#define PL_SEAM16_N5_BLOCK    640u
#define PL_SEAM16_N5_CLUSTER  4u
#define PL_SEAM16_N5_LDS      305152u
void dsv41_kernels_use_seam16(int on);
int  dsv41_seam16_enabled(void);
int  dsv41_launch_seam16(const Dsv41Launch *l);   /* 0=no, 2=n2 (385..768), 5=n5 (769..1024) */
/* opt-in (DSV41_SEAM16_BF16=1, needs DSV41_SEAM_PUSH=1, cluster-packet runtime, and BF16 fn):
 * the 77 ordinary K_HC_SEAM launches at M 385..1024 run BF16 b1d2 WMMA mix builds (same block/cluster/LDS as seam16):
 *   - M 385..768:  k_dsv41_hc_seam16_bf16_n2k64.bin (block 256, cluster 10, LDS 122368, grid ceil(M/16)*10)
 *   - M 769..1024: k_dsv41_hc_seam16_bf16_n5.bin    (block 640, cluster  4, LDS 305152, grid ceil(M/16)*4)
 * Wins over DSV41_SEAM16 when both are set; requires accuracy gate before default-on. */
void dsv41_kernels_use_seam16_bf16(int on);
int  dsv41_seam16_bf16_enabled(void);
int  dsv41_launch_seam16_bf16(const Dsv41Launch *l); /* 0=no, 2=b1n2k64 (385..768), 5=b1n5 (769..1024) */

/* opt-in (DSV41_SCORER_MQA=1, default off): p0/p1 index scorer (layers 2, 8, 14, 20) runs
 * k_dsv41_mqa_indexer.bin (block 128, LDS 13824, 24-B Dsv41MqaIndexerArgs, 0-ULP bit-exact),
 * while p2 (layers 24, 28, 32, 36) keeps our scorer (w3_c4 / w3_wg128 / index_h32).
 * Enforces full_pages <= PL_SCORER_MQA_MAX_PAGES (2^22, so owner20 gid < 2^23). */
#define PL_SCORER_MQA_BLOCK     128u
#define PL_SCORER_MQA_LDS       13824u
#define PL_SCORER_MQA_KARG      24u
#define PL_SCORER_MQA_MAX_PAGES (1u << 22)
void dsv41_kernels_use_scorer_mqa(int on);
int  dsv41_scorer_mqa_enabled(void);
int  dsv41_launch_scorer_mqa(const Dsv41Launch *l);
uint32_t dsv41_launch_karg_size(const Dsv41Launch *l);

/* opt-in (DSV41_MOE_GU_R32=1, needs DSV41_MOE_GU_BIG=1 and DSV41_MOE_GU_TILE=1):
 * K_MOE_GU launches at M 512..1024 run k_dsv41_moe_gu_w4a8_r32.bin (09c0a620cd3b, block 192,
 * LDS 87040, grid 3*max_tasks, 112-B Dsv41MoeGuArgs, 0-ULP bit-exact; 1 weight tile per up to 32
 * rows of an expert). Wins over v4 and v6c w15_s1nb3 at M 512..1024; M <= 511 keeps v4 / w15 as today. */
#define PL_GU_R32_MIN_M  512u
#define PL_GU_R32_MAX_M  PL_MAX_M_BIG
#define PL_GU_R32_LDS    87040u
void dsv41_kernels_use_moe_gu_r32(int on);
int  dsv41_moe_gu_r32_enabled(void);
int  dsv41_launch_moe_gu_r32(const Dsv41Launch *l);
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
/* Early end of a prefill step, from the layer list and the window.
 * dsv41_early_end_layer: the last layer that writes KV outside the window (20). Later layers and the draft
 *   write only window KV.
 * dsv41_early_end_warm: if the last cut chunk ends at token C (exclusive) and every row from C on runs in full,
 *   the window KV of all layers and of the draft is right from token C + warm on, not before.
 * dsv41_early_end_dist: a chunk may be cut if its end C <= E - dist, E = prompt + replayed tokens. Then the rows
 *   from E - 1 on, the draft, and a later request that resumes at any page boundary >= E - keep are right. */
uint32_t dsv41_early_end_layer(void);
uint32_t dsv41_early_end_warm(void);
uint32_t dsv41_early_end_dist(uint32_t keep);
/* end a PL_MID_PREFILL plan after that layer's K_DUAL_QKV / K_WQB_IN; 0 on success */
int dsv41_plan_end_early(Dsv41Plan *p);
int dsv41_append_draft(Dsv41Plan *p,uint32_t M,uint32_t batch,int seed_only);
int  dsv41_plan_step(Dsv41Plan *p, uint32_t M, uint32_t flags);
/* Stage B split step: M_hi rows through dsv41_early_end_layer() K_DUAL_QKV / K_WQB_IN, then M_lo rows (0 < M_lo <= M_hi).
 * When M_lo == M_hi, identical to dsv41_plan_step(p, M_hi, flags). */
int  dsv41_plan_step_split(Dsv41Plan *p, uint32_t M_hi, uint32_t M_lo, uint32_t flags);
/* replay checks; 0 on success, else the index of the first bad launch + 1 (and *why) */
int  dsv41_plan_check(const Dsv41Plan *p, const Dsv41Arena *a, const char **why);

#endif
