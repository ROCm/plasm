/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * DSv4.1 Flash step planner (E3). See dsv41_step_plan.h. Freestanding C.
 */
#include "dsv41_step_plan.h"
#include "dsv41_ws_n32k4.h"
#include "dsv41_rows.h"   /* DSV41_DRAFT_MAX, DSV41_DRAFT_VERIFY_M (phase 2 limits) */

#define DIM      5120u
#define HC       4u
#define NHEAD    16u              /* local heads at TP4 */
#define HDIM     512u
#define QLORA    1280u
#define QKV_A    1792u            /* Q A 1280 + window KV 512 (replicated) */
#define QB_N     (NHEAD * HDIM)   /* 8192 */
#define WOA_G    2u
#define WOA_K    4096u
#define WOA_N    1024u
#define WOB_K    (WOA_G * WOA_N)  /* 2048 */
#define SH_N     576u             /* shared expert inter / TP4 */
#define SH_KP    640u
#define E_ROUTED 384u
#define TOPK     6u
#define IDX_HEADS 32u
#define IDX_TOPK 512u

const char *const dsv41_buf_names[B_COUNT] = {
    "none", "tokens", "pos", "swa_pids", "comp_rows", "rot", "counters",
    "swa_kv", "comp_kv", "index_k", "csa2_prev",
    "S0", "S1", "coef0", "coef1", "xb", "xn", "xq", "hc_part", "lamport_err",
    "qkv_a", "qr_x", "q_b", "q8", "comp_vg", "latent", "idx_q", "idx_w", "idx_score", "topk", "attn_idx",
    "attn_out", "wo_a_x", "wo_a_out", "wo_b_x", "partial",
    "router_part", "topk_ids", "topk_w", "tasks", "sh_gu", "sh_act", "sh_out", "moe_act", "moe_out",
    "inbox0", "inbox1", "inbox2", "logit_top", "top_ids", "eng_part", "eng_x", "eng_kv", "tap_x",
    "drun","dkeep","dnext","ddest","dpos","dmap","dproj","dx","dkv",
    "drope","dmain","ddirect","dnoise","dlogits","dconf","dtbox","derr","eng_ids","idx_merge0","idx_merge1","idx_cand",
    "gemm_part","qkv_f","moe_sync","sel_sync","sel_pairs",
};

/* block, LDS, kernarg bytes, max M rows; LDS and kernarg as in the blob headers */
Dsv41KernelInfo dsv41_kernels[K_COUNT] = {
    [K_EMBED]     = {256, 0, 32, PL_MAX_M, "k_dsv41_embed.bin"},
    [K_AR_PUSH]   = {256, 0, 72, 4096, "k_dsv41_ar_push.bin"},
    [K_HC_SEAM]   = {256, 107540, 216, 4096, "k_dsv41_hc_seam.bin"},
    [K_HC_POST]   = {256, 107540, 216, 4096, "k_dsv41_hc_seam.bin"},   /* seam: fn = norm_w = null */
    [K_HC_MIX]    = {256, 107540, 216, 4096, "k_dsv41_hc_seam.bin"},   /* seam: HC_SRC_IDENTITY, S = null */
    [K_ENGRAM_GATHER] = {64,0,64,4096,"k_dsv41_engram_gather.bin"},
    [K_ENGRAM_PREP]   = {256, 0, 0, PL_MAX_M, 0},
    [K_ENGRAM_GATE]   = {256,96,64,4096,"k_dsv41_engram_gate.bin"},
    [K_GEMM_M1]   = {128, 8196, 216, 16, "k_dsv41_gemm_mxfp8_m1_kw4.bin"},     /* + fused epilogues */
    [K_GEMM_M2]   = {128, 16388, 216, 32, "k_dsv41_gemm_mxfp8_m2_kw4.bin"},
    [K_GEMM_M4]   = {128, 32772, 216, 64, "k_dsv41_gemm_mxfp8_m4_kw4.bin"},
    [K_GEMM_M6]   = {128, 49156, 216, 96, "k_dsv41_gemm_mxfp8_m6_kw4.bin"},
    [K_COMP_PROJ] = {256, 0, 0, PL_MAX_M, 0},
    [K_DUAL_QKV]  = {128, 16, 96, 4096, "k_dsv41_dual_qkv_prep.bin"},
    [K_Q_ROPE]    = {128, 0, 64, 4096, "k_dsv41_q_rope_pack.bin"},
    [K_CSA2]      = {128, 16, 128, 4096, "k_dsv41_csa2_compress.bin"},
    [K_INDEX_KEY] = {256, 4096, 8, 4096, "k_dsv41_index_key.bin"},
    [K_INDEX_IQW] = {256, 16384, 8, 4096, "k_dsv41_index_iqw.bin"},
    [K_INDEX_H32] = {32, 0, 16, 4096, "k_dsv41_index_h32.bin"},   /* <= 6 rows per record, records per step free */
    [K_SELECT]    = {256, 8232, 16, 4096, "k_dsv41_select.bin"},
    [K_SELECT2]   = {256, 12336, 24, PL_C64_MAX_M, 0},   /* round 0 filter, 1 root: dsv41_c64_blobs */
    [K_ATTN]      = {128, 152576, 160, 4096, "k_dsv41_attn_a8w8_h16.bin"},
    [K_ATTN_INV]  = {128, 152576, 184, 4096, "k_dsv41_attn_a8w8_h16_inv.bin"},
    [K_INV_ROPE]  = {128, 0, 64, 4096, "k_dsv41_inv_rope_pack.bin"},
    [K_TO_MXFP8]  = {128, 0, 64, 4096, "k_dsv41_bf16_to_mxfp8.bin"},
    [K_ROUTER]    = {256, 222212, 96, 96, "k_dsv41_router.bin"},
    [K_ROUTER_M16]= {256, 37892, 96, 16, "k_dsv41_router_m16.bin"},
    [K_SWIGLU]    = {128, 0, 64, 4096, "k_dsv41_shared_swiglu_pad.bin"},
    [K_MOE_GU]    = {32, 2048, 112, 4096, "k_dsv41_moe_gu_w4a8.bin"},
    [K_MOE_DN]    = {32, 0, 176, 4096, "k_dsv41_moe_dn_w4a8_k640.bin"},   /* E2-1 v3 layout (Mode 3 push fields) */
    [K_HEAD]      = {256, 24576, 32, PL_MAX_M, "k_dsv41_top_head48.bin"},   /* M <= 16: top_head, LDS 8192 */
    [K_HEAD16]    = {256, 8192, 32, 16, "k_dsv41_top_head.bin"},
    [K_TOP_EXCHANGE] = {256, 0, 72, PL_MAX_M, "k_dsv41_top_exchange.bin"},
    [K_TAP]       = {256,0,32,96,"k_dsv41_draft_tap.bin"},
    [K_ADVANCE]   = {256,64,112,DSV41_DRAFT_VERIFY_M,"k_dsv41_advance.bin"},   /* M = verify rows */
    [K_DNORM]     = {256,32,40,96,"k_dsv41_draft_norm.bin"},
    [K_DKV]       = {256,32,96,96,"k_dsv41_draft_kv.bin"},
    [K_BASE16]    = {256,8192,32,16,"k_dsv41_head.bin"},
    [K_BASE]      = {256,24576,32,5*DSV41_DRAFT_MAX,"k_dsv41_head48.bin"},   /* M = 5 x verify runs */
    [K_MARKOV]    = {256,2048,56,DSV41_DRAFT_MAX,"k_dsv41_markov.bin"},
    [K_CONFIDENCE]= {256,32,48,DSV41_DRAFT_MAX,"k_dsv41_confidence.bin"},
    [K_MOE_GU_SH] = {32, 2048, 160, PL_MAX_M, "k_dsv41_moe_gu_w4a8_sh.bin"},    /* E2-1 v4 Dsv41MoeGuSharedArgs */
    [K_MOE_DN_SH] = {32, 0, 208, PL_MAX_M, "k_dsv41_moe_dn_w4a8_k640_sh.bin"},  /* Dsv41MoeDnSharedArgs */
    [K_MOE_MONO]  = {PL_MOE_MONO_BLOCK, PL_MOE_MONO_LDS, 272, PL_MOE_MONO_MAX_M, "k_dsv41_moe_mono_m16_e384.bin"},  /* Dsv41MoeMonoArgs */
    [K_SEED_HEAD] = {256, 8192, 48, PL_MAX_M, "k_dsv41_seed_head.bin"},     /* Dsv41SeedHead, grid 2020 */
    [K_GEMM_M32]  = {128, 9476, 216, 96, "k_dsv41_gemm_mxfp8_m32x64.bin"},
    [K_GEMM_K4]   = {256, 16384, 216, PL_GEMM_K4_WIDE_LIMIT, "k_dsv41_gemm_mxfp8_m32x32_k4.bin"},
    [K_GEMM_K8]   = {256, 16384, 216, 16, "k_dsv41_gemm_mxfp8_m16x32_k8.bin"},
    [K_GEMM_C8]   = {PL_GEMM_C8_BLOCK, PL_GEMM_C8_LDS, 216, 16, "k_dsv41_gemm_mxfp8_c8.bin"},
    [K_WQB_IN]    = {PL_WQB_IN_BLOCK, PL_WQB_IN_LDS, 128, PL_WQB_IN_MAX_M, "k_dsv41_wqb_in.bin"},
    [K_GEMM_K16]  = {256, 8192, 216, 16, "k_dsv41_gemm_mxfp8_m16x16_k8.bin"},
    [K_GEMM_TDM5] = {PL_GEMM_TDM5_BLOCK, PL_GEMM_TDM5_LDS, 216, PL_GEMM_TDM5_MAX_M, "k_dsv41_gemm_mxfp8_m32x32_tdm5.bin"},
    [K_GEMM_C512_0] = {PL_GEMM_C512_BLOCK, PL_GEMM_C512_LDS_32,  216, PL_GEMM_C512_MAX_M, "k_dsv41_gemm_mxfp8_c512_m32n64_k256_c4x2.bin"},
    [K_GEMM_C512_1] = {PL_GEMM_C512_BLOCK, PL_GEMM_C512_LDS_64,  216, PL_GEMM_C512_MAX_M, "k_dsv41_gemm_mxfp8_c512_m64n128_k256_c4x2.bin"},
    [K_GEMM_C512_2] = {PL_GEMM_C512_BLOCK, PL_GEMM_C512_LDS_64,  216, PL_GEMM_C512_MAX_M, "k_dsv41_gemm_mxfp8_c512_m64n128_k256_c4x1.bin"},
    [K_GEMM_C512_3] = {PL_GEMM_C512_BLOCK, PL_GEMM_C512_LDS_128, 216, PL_GEMM_C512_MAX_M, "k_dsv41_gemm_mxfp8_c512_m128n128_k256_c4x2.bin"},
    [K_GEMM_ENG_128]= {PL_ENG_BIGM_BLOCK,  PL_ENG_BIGM_LDS_128,  216, PL_ENG_BIGM_SPLIT_M, "k_dsv41_gemm_mxfp8_bigm_m128n416f.bin"},
    [K_GEMM_ENG_256]= {PL_ENG_BIGM_BLOCK,  PL_ENG_BIGM_LDS_256,  216, PL_ENG_BIGM_MAX_M,   "k_dsv41_gemm_mxfp8_bigm_m256n416f.bin"},
    [K_GEMM_WOB_128X160] = {PL_WOB_128X160_BLOCK, PL_WOB_128X160_LDS, 216, PL_WOB_128X160_MAX_M, "k_dsv41_gemm_mxfp8_wob_m128n160_k256_c4x2.bin"},
    /* same order as C64_TILE */
    [K_GEMM_C64_0]      = {128, 253760, 216, 256,          "k_dsv41_gemm_mxfp8_v3_k1_m32n64_c1x1.bin"},
    [K_GEMM_C64_0 + 1]  = {128, 253760, 216, 256,          "k_dsv41_gemm_mxfp8_v3_k1_m32n64_c3x2_nb5.bin"},
    [K_GEMM_C64_0 + 2]  = {128, 154432, 216, PL_C64_MAX_M, "k_dsv41_gemm_mxfp8_v3_k1_m32n64_c3x2_nb3.bin"},
    [K_GEMM_C64_0 + 3]  = {128,  97600, 216, PL_C64_MAX_M, "k_dsv41_gemm_mxfp8_v3_m64n64_k128.bin"},
    [K_GEMM_C64_0 + 4]  = {128, 265728, 216, 512,          "k_dsv41_gemm_mxfp8_v3_k16_m32n128.bin"},
    [K_GEMM_C64_0 + 5]  = {128, 253760, 216, PL_C64_MAX_M, "k_dsv41_gemm_mxfp8_v3_sh_gu_swiglu.bin"},
    [K_GEMM_C64_0 + 6]  = {128, 233344, 216, PL_MAX_M_BIG, "k_dsv41_gemm_mxfp8_wk_m64n128_c4x2.bin"},
    [K_GEMM_C64_0 + 7]  = {128, 308544, 216, 512,          "k_dsv41_gemm_mxfp8_bigm_m128n224_b6.bin"},
    [K_GEMM_C64_0 + 8]  = {128, 111936, 216, PL_C64_MAX_M, "k_dsv41_gemm_mxfp8_v5_m64n64_c1x1_nb3_nt.bin"},
    [K_GEMM_C64_0 + 9]  = {128, 154880, 216, PL_C64_MAX_M, "k_dsv41_gemm_mxfp8_v5_m64n128_c1x1_nb3_nt.bin"},
    [K_GEMM_C64_0 + 10] = {128, 154432, 216, PL_C64_MAX_M, "k_dsv41_gemm_mxfp8_v5_m32n64_k512_c1x1_nb3_nt.bin"},
    [K_ZERO]      = {256, 0, 0, 1u << 30, 0},
};

void dsv41_kernels_use_gu_sh_k4(void) {
    dsv41_kernels[K_MOE_GU_SH].block = 128;
    dsv41_kernels[K_MOE_GU_SH].lds = 12288;
    dsv41_kernels[K_MOE_GU_SH].blob = "k_dsv41_moe_gu_w4a8_sh_k4.bin";
}

static uint32_t cdiv(uint32_t a, uint32_t b) { return (a + b - 1) / b; }
/* DSV41_C64: images behind existing kernel ids. Refresh bytes and FNV-1a on a reviewed change of the asm. */
const Dsv41C64Blob dsv41_c64_blobs[PL_C64_BLOBS] = {
    [C64_ROUTER_TARGET] = {"k_dsv41_router_v5_c47_16x48_nt.bin",       256, 278544,  96, 37064, UINT64_C(0xd99bb0c0e98592c3)},
    [C64_ROUTER_DRAFT]  = {"k_dsv41_router_v5_c51_16x16_nt.bin",       256, 139280,  96, 32980, UINT64_C(0xb73b13e4db62ba20)},
    [C64_SEAM]          = {"k_dsv41_hc_seam_tg4c_v3_push.bin",         256,  81312, 216, 37524, UINT64_C(0xaaebf256c7d16e83)},
    [C64_HEAD]          = {"k_dsv41_top_head_v3_192.bin",             1024, 270336,  32,  6632, UINT64_C(0xde8fdcf3f51e8966)},
    [C64_BASE]          = {"k_dsv41_base_head_v3_160.bin",             512, 270336,  32, 15748, UINT64_C(0xbdab8e2cba65254c)},
    [C64_DUAL_QKV]      = {"k_dsv41_dual_qkv_prep_v3.bin",             128,     16,  96, 10368, UINT64_C(0x3d785efd8212c879)},
    [C64_IQW]           = {"k_dsv41_index_iqw_v3.bin",                 256,  40960,   8, 10512, UINT64_C(0x063c3931ae7aa335)},
    [C64_H32]           = {"k_dsv41_index_h32_w3_wg128.bin",           128,      0,  16,  3240, UINT64_C(0xddb479347a7972a9)},
    [C64_H32_TILE4]     = {"k_dsv41_index_h32_w3_c4.bin",               32,      0,  16,  2304, UINT64_C(0x4c16a315e782609b)},
    [C64_CSA2]          = {"k_dsv41_csa2_compress_v3.bin",             128,     16, 128,  6368, UINT64_C(0xef31dd34e349c964)},
    [C64_INDEX_KEY]     = {"k_dsv41_index_key_v3.bin",                 256,   4224,   8,  3888, UINT64_C(0xf2e30eb9261d01bc)},
    [C64_GU_256]        = {"k_dsv41_moe_gu_w4a8_v5_n32_s2nb3.bin",     192, 116224, 112, 14624, UINT64_C(0x6681bc60ece84f7c)},
    [C64_GU_384]        = {"k_dsv41_moe_gu_w4a8_v5_n32_s2nb2.bin",     192,  91648, 112, 14600, UINT64_C(0x138c743064c68ebf)},
    [C64_GU_BIG]        = {"k_dsv41_moe_gu_w4a8_v4_n32_tile.bin",      192,  99328, 112, 15380, UINT64_C(0x4203801aa63da2db)},
    [C64_DN]            = {"k_dsv41_moe_dn_w4a8_v4_b128_tile.bin",     256, 104448, 176,  5212, UINT64_C(0x017025183d96a6b9)},
    [C64_ATTN_INV]      = {"k_dsv41_attn_a8w8_h16_inv_v5_nt.bin",      128, 152576, 184, 14212, UINT64_C(0xbf4eb4d54a9b1412)},
    [C64_SEL_FILTER]    = {"k_dsv41_select2_v4_filter.bin",            256,  12336,  24, 16232, UINT64_C(0x6b9ecf1b7008cb6b)},
    [C64_SEL_ROOT]      = {"k_dsv41_select2_v4_root.bin",              256,  12616,  24, 25044, UINT64_C(0x84ec87cd7a9763d6)},
};
static int g_c64;
void dsv41_kernels_use_c64(int on) { g_c64 = on != 0; }
int  dsv41_c64_enabled(void) { return g_c64; }
uint32_t dsv41_head_wgs(uint32_t M) { return g_c64 && M > PL_MAX_M && M <= PL_C64_MAX_M ? 505u * cdiv(M, 192u) : 2020u * cdiv(M, M <= 16 ? 16u : 48u); }
uint32_t dsv41_base_wgs(uint32_t M) { return g_c64 && M > PL_MAX_M && M <= PL_C64_DRAFT_MAX_M ? 505u * cdiv(M, 160u) : 2020u * cdiv(M, M <= 16 ? 16u : 48u); }
uint64_t dsv41_select2_tasks(uint32_t m) { return 2ull * (m < PL_C64_MAX_M ? m : PL_C64_MAX_M); }

static int g_gu_big, g_dn_big, g_gu_bn96, g_gu_mid;
void dsv41_kernels_use_gu_big(int on) { g_gu_big = on != 0; }
void dsv41_kernels_use_dn_big(int on) { g_dn_big = on != 0; }
void dsv41_kernels_use_gu_bn96(int on) { g_gu_bn96 = on != 0; }
int  dsv41_gu_bn96_enabled(void) { return g_gu_bn96; }
int  dsv41_launch_gu_bn96(const Dsv41Launch *l) {
    return g_gu_bn96 && l->kernel == K_MOE_GU_SH && l->M <= PL_GU_BN96_MAX_M;
}
void dsv41_kernels_use_gu_mid(int on) { g_gu_mid = on != 0; }
int  dsv41_gu_mid_enabled(void) { return g_gu_mid; }
int  dsv41_launch_gu_mid(const Dsv41Launch *l) {
    return g_gu_mid && l->kernel == K_MOE_GU_SH && l->M >= PL_GU_MID_MIN_M && l->M <= PL_MAX_M;
}
static int g_moe_mono;
void dsv41_kernels_use_moe_mono(int on) { g_moe_mono = on != 0; }
int  dsv41_moe_mono_enabled(void) { return g_moe_mono; }
int  dsv41_moe_mono_runs(uint32_t M, int layer, uint32_t flags) {
    const uint32_t need = PL_FUSE_MOE | PL_FUSE_SHARED;
    return g_moe_mono && layer >= 0 && layer < PL_LAYERS && (flags & need) == need && M <= PL_MOE_MONO_MAX_M && ((PL_MOE_MONO_ROWS >> M) & 1u);
}
static int g_gemm_big2d, g_gemm_m32, g_gemm_k4, g_gemm_m16_inreg, g_router_big_v2, g_router_v3, g_router_fast;
void dsv41_kernels_use_gemm_big2d(int on) { g_gemm_big2d = on != 0; }
void dsv41_kernels_use_gemm_m32(int on) { g_gemm_m32 = on ? 7 : 0; }
void dsv41_kernels_use_gemm_m32_mask(int mask) { g_gemm_m32 = mask & 7; }
int dsv41_gemm_m32_enabled(void) { return g_gemm_m32; }
void dsv41_kernels_use_gemm_k4(int on) { g_gemm_k4 = on ? 15 : 0; }
void dsv41_kernels_use_gemm_k4_mask(int mask) { g_gemm_k4 = mask & 63; }
int dsv41_gemm_k4_enabled(void) { return g_gemm_k4; }
void dsv41_kernels_use_gemm_m16_inreg(int on) { g_gemm_m16_inreg = on != 0; }
static int g_gemm_k8;
void dsv41_kernels_use_gemm_k8_mask(int mask) { g_gemm_k8 = mask & 31; }
int dsv41_gemm_k8_mask(void) { return g_gemm_k8; }
static int g_gemm_c8;
void dsv41_kernels_use_gemm_c8_mask(int mask) { g_gemm_c8 = mask & 3; }
int dsv41_gemm_c8_mask(void) { return g_gemm_c8; }
/* the two launches the cluster kernel is checked for, exact shapes; epi = the epilogue the launch gets */
static int c8_shape(int wt, uint32_t M, uint32_t G, uint32_t N, uint32_t Kp, int epi) {
    if (M < 2 || M > 16) return 0;
    if (wt == W_WQKV_A) return (g_gemm_c8 & 2) && G == 1 && N == QKV_A && Kp == DIM && epi == 0;
    if (wt == W_WO_A)   return (g_gemm_c8 & 1) && G == WOA_G && N == WOA_N && Kp == WOA_K && epi == 2;
    return 0;
}
static int g_wqb_in;
void dsv41_kernels_use_wqb_in(int on) { g_wqb_in = on != 0; }
int dsv41_wqb_in_enabled(void) { return g_wqb_in; }
static int k8_bit(int wt) {
    return wt == W_WO_A ? 1 : wt == W_WO_B ? 2 : wt == W_WQ_B ? 4 : wt == W_WQKV_A ? 8 : wt == W_COMP ? 16 : 0;
}

/* n32k4-scale GEMMs: the only place that names their blobs and packet shapes (dsv41_step_plan.h) */
const Dsv41GemmTdm dsv41_gemm_tdm[PL_TDM_ROWS] = {
    {.wt = W_WQKV_A, .block = 128, .m_tile = 32, .n_tile = 32, .min_m = 17, .max_m = 96, .lds = 171504,
     .blob = "k_dsv41_gemm_tdm_wqkv_a.bin"},
    {.wt = W_WQ_B, .cluster = 4, .block = 64, .m_tile = 64, .n_tile = 256, .min_m = 17, .max_m = 96, .lds = 274416,
     .blob = "k_dsv41_gemm_tdm_wq_b.bin"},
    {.wt = W_WO_A, .block = 128, .m_tile = 32, .n_tile = 32, .min_m = 17, .max_m = 96, .lds = 171504,
     .blob = "k_dsv41_gemm_tdm_wo_a.bin"},
    {.wt = W_WO_B, .block = 128, .m_tile = 32, .n_tile = 64, .min_m = 17, .max_m = 64, .lds = 204800,
     .blob = "k_dsv41_gemm_tdm_wo_b.bin"},
};
_Static_assert(PL_TDM_ROWS == K_GEMM_TDM_END - K_GEMM_TDM0, "one kernel id per table row");

static uint32_t tdm_n(int wt) { return wt == W_WQKV_A ? QKV_A : wt == W_WQ_B ? QB_N : wt == W_WO_A ? WOA_N : DIM; }
static uint8_t tdm_epi(int wt) { return wt == W_WQ_B ? 3 : wt == W_WO_A ? 2 : wt == W_WO_B ? 1 : 0; }   /* EPI_* */

int dsv41_gemm_tdm_check(const Dsv41GemmTdm *t, const char **why) {
    for (int i = 0; i < PL_TDM_ROWS; ++i) {
        const Dsv41GemmTdm *r = &t[i];
        if (r->wt == W_NONE) continue;
        if (ws_n32k4_slot(r->wt) < 0) { *why = "gemm_tdm row: weight has no n32k4 scales"; return -1; }
        if (!r->blob) { *why = "gemm_tdm row without a blob name"; return -1; }
        if (!r->block || r->block > 256u || r->block % 32u) { *why = "gemm_tdm row: block"; return -1; }
        if (r->cluster > PL_TDM_MAX_CLUSTER) { *why = "gemm_tdm row: cluster above 16 workgroups"; return -1; }
        if (r->lds > 320u * 1024u) { *why = "gemm_tdm row: LDS above 320 KB"; return -1; }
        if (!r->m_tile || !r->n_tile || tdm_n(r->wt) % r->n_tile) { *why = "gemm_tdm row: tile does not divide N"; return -1; }
        if (r->min_m < PL_TDM_MIN_M || r->max_m > PL_MAX_M || r->min_m > r->max_m) { *why = "gemm_tdm row: M range outside 17..96"; return -1; }
        if (r->lamport_overlap && (r->wt != W_WO_B || r->cluster > 1)) { *why = "gemm_tdm row: Lamport overlap needs a plain WO_B packet"; return -1; }
        for (int j = 0; j < i; ++j)
            if (t[j].wt == r->wt && t[j].min_m <= r->max_m && r->min_m <= t[j].max_m) { *why = "gemm_tdm rows of one weight overlap in M"; return -1; }
    }
    return 0;
}

static int g_gemm_tdm, g_gemm_tdm5;
static int tdm5_conflicts_tdm(int tdm5_mask, int tdm_mask) {
    /* tdm5: bit0=W_WO_A, bit1=W_WQKV_A. tdm (ws_n32k4): bit0=W_WQKV_A, bit2=W_WO_A. */
    return ((tdm5_mask & 1) && (tdm_mask & 4)) || ((tdm5_mask & 2) && (tdm_mask & 1));
}
int dsv41_gemm_tdm5_mask(void) { return g_gemm_tdm5; }
int dsv41_kernels_use_gemm_tdm5_mask(int mask) {
    g_gemm_tdm5 = 0;
    if (mask < 0 || mask > (int)PL_GEMM_TDM5_MASK) return -1;
    if (tdm5_conflicts_tdm(mask, g_gemm_tdm)) return -2;
    g_gemm_tdm5 = mask;
    return 0;
}
static int tdm5_runs(int wt, uint32_t M) {
    if (M < PL_GEMM_TDM5_MIN_M || M > PL_GEMM_TDM5_MAX_M) return 0;
    if (wt == W_WO_A)   return (g_gemm_tdm5 & 1) != 0;
    if (wt == W_WQKV_A) return (g_gemm_tdm5 & 2) != 0;
    return 0;
}
static int g_gemm_c512;
typedef struct { uint32_t mt, nt, cm, cn, lds; } C512Cfg;
static const C512Cfg C512_CFG[4] = {
    { 32u,  64u, 4u, 2u, PL_GEMM_C512_LDS_32},   /* K_GEMM_C512_0: m32n64_k256_c4x2   (cl=8) */
    { 64u, 128u, 4u, 2u, PL_GEMM_C512_LDS_64},   /* K_GEMM_C512_1: m64n128_k256_c4x2  (cl=8) */
    { 64u, 128u, 4u, 1u, PL_GEMM_C512_LDS_64},   /* K_GEMM_C512_2: m64n128_k256_c4x1  (cl=4) */
    {128u, 128u, 4u, 2u, PL_GEMM_C512_LDS_128},  /* K_GEMM_C512_3: m128n128_k256_c4x2 (cl=8) */
};
int dsv41_gemm_c512_mask(void) { return g_gemm_c512; }
int dsv41_kernels_use_gemm_c512_mask(int mask) {
    g_gemm_c512 = 0;
    if (mask < 0 || mask > (int)PL_GEMM_C512_MASK) return -1;
    g_gemm_c512 = mask;
    return 0;
}
static int c512_pick(int wt, uint32_t M, uint32_t flags) {
    if (!g_gemm_c512 || M > PL_GEMM_C512_MAX_M) return -1;
    /* Independent mid-M gap bits (32 = SH_GU M 33..128, 64 = WO_B M 65..128) */
    if (wt == W_SH_GU && (g_gemm_c512 & 32) && M >= PL_GEMM_C512_SH_MID_MIN_M && M <= PL_GEMM_C512_MID_MAX_M) return 0;
    if (wt == W_WO_B  && (g_gemm_c512 & 64) && (flags & PL_FUSE_EPI) && M >= PL_GEMM_C512_WOB_MID_MIN_M && M <= PL_GEMM_C512_MID_MAX_M) return 0;
    if (M < PL_GEMM_C512_MIN_M) return -1;
    if (wt == W_WO_A)   return ((g_gemm_c512 & 1)  && (flags & PL_FUSE_EPI)) ? (M <= 512u ? 0 : 1) : -1;
    if (wt == W_WQKV_A) return  (g_gemm_c512 & 2)                             ? (M <= 512u ? 0 : 2) : -1;
    if (wt == W_SH_GU)  return  (g_gemm_c512 & 4)                             ? (M <= 512u ? 0 : 2) : -1;
    if (wt == W_WQ_B)   return ((g_gemm_c512 & 8)  && (flags & PL_FUSE_EPI) && M <= PL_GEMM_C512_WQB_MAX_M) ? (M <= 128u ? 0 : M <= 256u ? 1 : 3) : -1;
    if (wt == W_WO_B)   return ((g_gemm_c512 & 16) && (flags & PL_FUSE_EPI)) ? (M <= 128u ? 0 : M <= 256u ? 1 : 3) : -1;
    return -1;
}
static uint32_t c512_grid(int slot, uint32_t G, uint32_t N, uint32_t M) {
    const C512Cfg *g = &C512_CFG[slot];
    const uint32_t n_cl_m = (M + g->mt * g->cm - 1u) / (g->mt * g->cm);
    const uint32_t n_cl_n = N / (g->nt * g->cn);
    return G * n_cl_m * n_cl_n * (g->cm * g->cn);
}
static int g_engram_bigm;
void dsv41_kernels_use_engram_bigm(int on) { g_engram_bigm = on != 0; }
int  dsv41_engram_bigm_enabled(void) { return g_engram_bigm; }
static int engram_bigm_pick(uint32_t M) {
    if (!g_engram_bigm || M < PL_ENG_BIGM_MIN_M || M > PL_ENG_BIGM_MAX_M) return -1;
    return M <= PL_ENG_BIGM_SPLIT_M ? K_GEMM_ENG_128 : K_GEMM_ENG_256;
}
static uint32_t engram_bigm_cluster(int k, uint32_t M) {
    const uint32_t mt = k == K_GEMM_ENG_128 ? 128u : 256u;
    return 2u * ((M + mt - 1u) / mt);
}
static uint32_t engram_bigm_grid(int k, uint32_t M) {
    return PL_ENG_BIGM_N_CLUST * engram_bigm_cluster(k, M);
}
static int g_wob_128x160;
void dsv41_kernels_use_wob_128x160(int on) { g_wob_128x160 = on != 0; }
int  dsv41_wob_128x160_enabled(void) { return g_wob_128x160; }
static int wob_128x160_runs(uint32_t M, uint32_t flags) {
    return g_wob_128x160 && (flags & PL_FUSE_EPI) && M >= PL_WOB_128X160_MIN_M && M <= PL_WOB_128X160_MAX_M;
}
/* DSV41_C64 GEMMs. A cluster covers cm x cn tiles of mt x nt; cm 0: as many as M needs. */
static const struct { uint16_t mt, nt; uint8_t cm, cn; } C64_TILE[K_GEMM_C64_END - K_GEMM_C64_0] = {
    {32, 64, 1, 1}, {32, 64, 3, 2}, {32, 64, 3, 2}, {64, 64, 1, 1}, {32, 128, 1, 1}, {32, 64, 1, 1},
    {64, 128, 4, 2}, {128, 224, 0, 2}, {64, 64, 1, 1}, {64, 128, 1, 1}, {32, 64, 1, 1},
};
/* Which image runs a weight at min_m..max_m rows. An image is used only with the epilogue listed here: the others
 * were not checked (tile 0 has unguarded register reads in its BF16 and push paths). */
static const struct { uint8_t tile, wt, epi; uint16_t min_m, max_m; } C64_GEMM[] = {
    {0, W_WQKV_A, 0,  97, 256}, {10, W_WQKV_A, 0, 257, 384},
    {0, W_COMP,   0,  97, 256}, { 2, W_COMP,   0, 257, 384},
    {0, W_DKV,    0,  97, 256}, {10, W_DKV,    0, 257, 384},
    {8, W_WQ_B,   3,  97, 256}, { 9, W_WQ_B,   3, 257, 384},
    {1, W_WO_A,   2,  97, 256}, { 2, W_WO_A,   2, 257, 384},
    {2, W_WO_B,   1,  97, 256}, { 8, W_WO_B,   1, 257, 384},
    {5, W_SH_GU,  0,  97, 384}, { 3, W_SH_DN,  0,  97, 384},
    {4, W_DPROJ,  0,  97, 512}, { 6, W_DPROJ,  0, 513, PL_MAX_M_BIG},
    {7, W_ENG_WKV, 0, 97, 512},
};
static int c64_gemm_row(int wt, uint32_t M, uint32_t flags) {
    if (!g_c64) return -1;
    for (unsigned i = 0; i < sizeof C64_GEMM / sizeof C64_GEMM[0]; ++i)
        if (C64_GEMM[i].wt == wt && M >= C64_GEMM[i].min_m && M <= C64_GEMM[i].max_m)
            return C64_GEMM[i].epi && !(flags & PL_FUSE_EPI) ? -1 : (int)i;
    return -1;
}
static void c64_gemm_shape(int wt, int layer, uint32_t *G, uint32_t *N, uint32_t *Kp) {
    *G = wt == W_WO_A ? WOA_G : wt == W_COMP && dsv41_layer_ratio(layer) == 2 ? 2u : 1u;
    *N = wt == W_WQKV_A ? QKV_A : wt == W_COMP ? HDIM : wt == W_DKV ? 3u * HDIM : wt == W_WQ_B ? QB_N :
         wt == W_WO_A ? WOA_N : wt == W_SH_GU ? 2u * SH_N : wt == W_ENG_WKV ? PL_ENG_BIGM_N : DIM;   /* WO_B, SH_DN, DPROJ */
    *Kp = wt == W_WQ_B ? QLORA : wt == W_WO_A ? WOA_K : wt == W_WO_B ? WOB_K : wt == W_SH_DN ? SH_KP :
          wt == W_DPROJ ? 3u * DIM : wt == W_ENG_WKV ? PL_ENG_BIGM_KP : DIM;
}
static uint32_t c64_gemm_cluster(int tile, uint32_t M) {
    const uint32_t cm = C64_TILE[tile].cm;
    return (cm ? cm : cdiv(M, C64_TILE[tile].mt)) * C64_TILE[tile].cn;
}
static uint32_t c64_gemm_grid(int tile, uint32_t G, uint32_t N, uint32_t M) {
    const uint32_t cl = c64_gemm_cluster(tile, M), cn = C64_TILE[tile].cn;
    return G * cdiv(M, C64_TILE[tile].mt * (cl / cn)) * cdiv(N, C64_TILE[tile].nt * cn) * cl;
}
int dsv41_c64_gemm_ok(const Dsv41Launch *l) {
    const int row = dsv41_kernel_is_c64_gemm(l->kernel) ? c64_gemm_row(l->wt, l->M, PL_FUSE_EPI) : -1;
    if (row < 0 || C64_GEMM[row].tile != l->kernel - K_GEMM_C64_0) return 0;
    const int tile = C64_GEMM[row].tile;
    const Dsv41KernelInfo *k = &dsv41_kernels[l->kernel];
    uint32_t G, N, Kp;
    c64_gemm_shape(l->wt, l->layer, &G, &N, &Kp);
    const uint32_t cl = c64_gemm_cluster(tile, l->M);
    if (l->wt == W_SH_GU && (l->n_rd != 1 || l->rd[0] != B_XQ || l->n_wr != 1 || l->wr[0] != B_SH_ACT)) return 0;
    return l->g_g == G && l->g_n == N && l->g_kp == Kp && l->g_ks == 1 && !l->acc && !l->zrd &&
           l->g_flags == (l->wt == W_COMP ? PL_G_PLANAR | PL_G_SHARED_X : 0) && l->epi == C64_GEMM[row].epi &&
           (l->epi == 1 ? l->lamport_slot < PL_LAMPORT_SLOTS : l->lamport_slot == 0xFFFF) &&
           l->block == k->block && l->lds == k->lds && l->cluster == (cl > 1 ? cl : 0) && l->grid_wgs == c64_gemm_grid(tile, G, N, l->M);
}
int dsv41_gemm_tdm_mask(void) { return g_gemm_tdm; }
int dsv41_gemm_tdm_apply(const Dsv41GemmTdm *t, int mask) {
    const char *why;
    int have = 0;
    /* off first: kernel table entries exist only for enabled rows, the engine loads (and requires) exactly these */
    g_gemm_tdm = 0;
    for (int i = 0; i < PL_TDM_ROWS; ++i) dsv41_kernels[K_GEMM_TDM0 + i] = (Dsv41KernelInfo){0, 0, 0, 0, 0};
    if (dsv41_gemm_tdm_check(t, &why)) return -1;   /* past this point every used row has a slot >= 0 */
    for (int i = 0; i < PL_TDM_ROWS; ++i)
        if (t[i].wt != W_NONE) have |= 1 << ws_n32k4_slot(t[i].wt);
    if (mask & ~have) return -1;
    if (tdm5_conflicts_tdm(g_gemm_tdm5, mask)) return -1;
    for (int i = 0; i < PL_TDM_ROWS; ++i)
        if (t[i].wt != W_NONE && ((mask >> ws_n32k4_slot(t[i].wt)) & 1))
            dsv41_kernels[K_GEMM_TDM0 + i] = (Dsv41KernelInfo){t[i].block, t[i].lds, 216, t[i].max_m, t[i].blob};
    g_gemm_tdm = mask;
    return 0;
}
int dsv41_kernels_use_gemm_tdm_mask(int mask) { return dsv41_gemm_tdm_apply(dsv41_gemm_tdm, mask); }
int dsv41_gemm_m16_inreg_enabled(void) { return g_gemm_m16_inreg; }
void dsv41_kernels_use_router_big_v2(int on) { g_router_big_v2 = on != 0; }
void dsv41_kernels_use_router_v3(int on) { g_router_v3 = on != 0; }
static int g_router_bf16_tdm;
void dsv41_kernels_use_router_bf16_tdm(int on) { g_router_bf16_tdm = on != 0; }
int dsv41_router_bf16_tdm_enabled(void) { return g_router_bf16_tdm; }
int dsv41_router_v3_enabled(void) { return g_router_v3; }
unsigned dsv41_launch_router_kt(const Dsv41Launch *l) {
    if (!g_router_bf16_tdm || !g_router_v3 || l->kernel != K_ROUTER || l->layer >= 40 || dsv41_launch_c64(l) >= 0) return 0;
    return l->M == 384 ? 128 : l->M == 1024 ? 64 : 0;
}
static uint32_t router_v3_lds(const Dsv41Launch *l) {
    const unsigned kt = dsv41_launch_router_kt(l);
    return kt == 128 ? PL_ROUTER_K128_LDS : kt == 64 ? PL_ROUTER_K64_LDS : PL_ROUTER_V3_LDS;
}
static int g_router_fast_private;
void dsv41_kernels_use_router_fast_private(int on) { g_router_fast_private = on != 0; }
int dsv41_router_fast_private_enabled(void) { return g_router_fast_private; }
int dsv41_launch_router_fast_private(const Dsv41Launch *l) {
    return g_router_fast && g_router_fast_private && l->kernel == K_ROUTER &&
           l->layer < 40 && (l->M == 42 || l->M == 96);
}
static uint32_t router_fast_lds(const Dsv41Launch *l) {
    if (dsv41_launch_router_fast_private(l)) return PL_ROUTER_FAST_PRIVATE_LDS;
    return l->kernel == K_ROUTER_M16 ? PL_ROUTER_FAST_M16_LDS : PL_ROUTER_FAST_LDS;
}
void dsv41_kernels_use_router_fast(int on) { g_router_fast = on != 0; }
int dsv41_router_fast_enabled(void) { return g_router_fast; }

int dsv41_kernel_needs_big(int k) {
    if (k == K_MOE_GU) return g_gu_big;
    if (k == K_MOE_DN) return g_dn_big;
    return k == K_GEMM_M6 || k == K_ROUTER || k == K_EMBED || k == K_TAP || k == K_DNORM || k == K_DKV ||
           k == K_HEAD || k == K_TOP_EXCHANGE ||   /* big decode steps (C512_PLAN.md): head48 guard, exchange region */
           k == K_ADVANCE || k == K_MARKOV || k == K_CONFIDENCE || k == K_BASE;   /* phase 2 DSpark B > 16 */
}

/* GEMM M32X64 / K4 builds run for g_gemm_mid_min < M <= PL_MAX_M (blobs: M 33..96) */
static uint32_t g_gemm_mid_min = PL_GEMM_MID_MIN_M;
void dsv41_kernels_set_gemm_mid_min(uint32_t m) { g_gemm_mid_min = m; }
static uint32_t g_gemm_mid_min_wqkv_a = PL_GEMM_MID_MIN_WQKV_A_M;
void dsv41_kernels_set_gemm_mid_min_wqkv_a(uint32_t m) { g_gemm_mid_min_wqkv_a = m; }
static uint32_t mid_min(int wt) {
    return wt == W_WQKV_A && g_gemm_mid_min_wqkv_a > g_gemm_mid_min ? g_gemm_mid_min_wqkv_a : g_gemm_mid_min;
}
static uint32_t g_gemm_k4_wide;   /* 0 = K4 stops at PL_MAX_M */
void dsv41_kernels_set_gemm_k4_wide(uint32_t max_m) { g_gemm_k4_wide = max_m > PL_GEMM_K4_WIDE_LIMIT ? PL_GEMM_K4_WIDE_LIMIT : max_m; }
static int g_woa_ks1;
void dsv41_kernels_use_woa_ks1(int on) { g_woa_ks1 = on != 0; }
/* does the K4 build run weight wt at M rows? */
static int k4_runs(int wt, uint32_t M) {
    const int bit = wt == W_WO_A ? 1 : wt == W_WQKV_A ? 2 : wt == W_COMP ? 4 : wt == W_WO_B ? 8 : wt == W_WQ_B ? 16 : wt == W_SH_DN ? 32 : 0;
    if (M <= PL_MAX_M) return (g_gemm_k4 & bit) && M > mid_min(wt);
    if (!g_gemm_k4 || M > g_gemm_k4_wide || (wt == W_WO_B && M > PL_GEMM_K4_WIDE_WO_B) ||
        (wt == W_WQ_B && M > PL_GEMM_K4_WIDE_WQ_B)) return 0;
    return wt == W_SH_GU || (g_gemm_k4 & bit) != 0;
}
static int g_seam_tg1, g_seam_tg2, g_seam_tg16, g_seam_tg8, g_seam_cluster, g_seam_tg4c, g_seam_wide;
static uint32_t g_tg1_max = PL_SEAM_TG1_MAX_M;
static int g_seam_tg1_v2;
void dsv41_kernels_set_seam_tg1_max(uint32_t m) { g_tg1_max = m; }
void dsv41_kernels_use_seam_tg1_v2(int on) { g_seam_tg1_v2 = on != 0; }
int dsv41_seam_tg1_v2(void) { return g_seam_tg1 && g_seam_cluster && g_seam_tg1_v2; }
uint32_t dsv41_seam_tg1_cap(void) { return !g_seam_cluster ? PL_SEAM_TG1_MAX_M : dsv41_seam_tg1_v2() ? PL_SEAM_TG1_V2_MAX_M : PL_SEAM_TG1_CLUSTER_MAX_M; }
uint32_t dsv41_seam_tg1_max(void) { const uint32_t c = dsv41_seam_tg1_cap(); return !g_seam_cluster ? c : g_tg1_max < c ? g_tg1_max : c; }
static uint32_t g_tg8_min = PL_SEAM_TG8_MIN_M, g_tg8_max = PL_SEAM_TG8_MAX_M;
void dsv41_kernels_use_seam_tg16(int on) { g_seam_tg16 = on != 0; }
void dsv41_kernels_use_seam_tg8(int on, uint32_t min_m, uint32_t max_m) { g_seam_tg8 = on != 0; g_tg8_min = min_m; g_tg8_max = max_m; }
void dsv41_kernels_use_seam_tg1(int on) { g_seam_tg1 = on != 0; }
void dsv41_kernels_use_seam_tg2(int on) { g_seam_tg2 = on != 0; }
void dsv41_kernels_use_seam_cluster(int on) { g_seam_cluster = on != 0; }
int dsv41_kernel_has_tg1(int k) { return k == K_HC_SEAM || k == K_HC_POST || k == K_HC_MIX; }
void dsv41_kernels_use_seam_tg4c(int on) { g_seam_tg4c = on != 0; }
static int seam_tg4c(uint32_t M) { return g_seam_tg4c && M > PL_SEAM_TG4C_MIN_M && M <= (g_c64 ? PL_C64_MAX_M : PL_SEAM_TG4C_MAX_M); }
static uint32_t seam_tg(uint32_t M) {
    if (seam_tg4c(M)) return 4;  /* explicit cluster range (65..96, with DSV41_C64 65..384) wins over other groups */
    if (g_seam_tg1 && M <= dsv41_seam_tg1_max()) return 1;  /* first: tg1 wins where a tg8 range overlaps it */
    if (g_seam_tg8 && M > g_tg8_min && M <= g_tg8_max) return 8;
    if (g_seam_tg16 && M > PL_SEAM_TG16_MIN_M) return 16;
    if (g_seam_tg2 && M <= PL_SEAM_TG2_MAX_M) return 2;
    return 4;
}
uint32_t dsv41_seam_groups(uint32_t M) { const uint32_t t = seam_tg(M); return (M + t - 1) / t; }
uint32_t dsv41_launch_seam_tg(const Dsv41Launch *l) { return dsv41_kernel_has_tg1(l->kernel) ? seam_tg(l->M) : 4; }
int dsv41_launch_tg1(const Dsv41Launch *l) { return dsv41_launch_seam_tg(l) == 1; }
int dsv41_launch_tg2(const Dsv41Launch *l) { return dsv41_launch_seam_tg(l) == 2; }
int dsv41_launch_tg16(const Dsv41Launch *l) { return dsv41_launch_seam_tg(l) == 16; }
int dsv41_launch_tg8(const Dsv41Launch *l) { return dsv41_launch_seam_tg(l) == 8; }
int dsv41_seam_tg8_enabled(void) { return g_seam_tg8; }
int dsv41_launch_tg4c(const Dsv41Launch *l) { return dsv41_kernel_has_tg1(l->kernel) && seam_tg4c(l->M); }
int dsv41_seam_tg4c_enabled(void) { return g_seam_tg4c; }
void dsv41_kernels_use_seam_wide(int on) { g_seam_wide = on != 0; }
int dsv41_seam_wide_enabled(void) { return g_seam_wide; }
int dsv41_launch_seam_wide(const Dsv41Launch *l) {
    if (!g_seam_wide || l->kernel != K_HC_SEAM || l->wt == W_FINAL) return 0;
    const uint32_t t = seam_tg(l->M);
    return t == 8 || t == 16 ? (int)t : 0;
}

static int g_kv4;
void dsv41_kernels_use_kv4(int on) { g_kv4 = on != 0; }
int dsv41_kv4(void) { return g_kv4; }
static uint32_t g_attn_inv_min_m;
void dsv41_kernels_use_attn_inv(uint32_t m) { g_attn_inv_min_m = m; }
int dsv41_attn_inv_enabled(void) { return g_attn_inv_min_m != 0; }
int dsv41_kernel_has_kv4(int k) { return k == K_ATTN || k == K_ATTN_INV || k == K_CSA2; }
int dsv41_launch_kv4(const Dsv41Launch *l) {
    return g_kv4 && dsv41_kernel_has_kv4(l->kernel) && l->layer < 40 && dsv41_layer_ratio(l->layer) != 0;
}

int dsv41_launch_c64(const Dsv41Launch *l) {
    const uint32_t M = l->M;
    const int wide = M > PL_MAX_M, draft = l->layer >= 40;
    if (!g_c64) return -1;
    switch (l->kernel) {
    case K_ROUTER:
        if (draft) return M >= PL_C64_DRAFT_MIN_M && M <= PL_C64_DRAFT_MAX_M ? C64_ROUTER_DRAFT : -1;
        return wide && M <= PL_C64_MAX_M ? C64_ROUTER_TARGET : -1;
    case K_HC_SEAM: case K_HC_POST: case K_HC_MIX: return seam_tg4c(M) ? C64_SEAM : -1;
    case K_HEAD:      return wide && M <= PL_C64_MAX_M ? C64_HEAD : -1;
    case K_BASE:      return wide && M <= PL_C64_DRAFT_MAX_M ? C64_BASE : -1;
    case K_DUAL_QKV:  return C64_DUAL_QKV;
    case K_INDEX_IQW: return wide ? C64_IQW : -1;
    case K_INDEX_H32: return l->epi == 1 ? C64_H32 : l->epi == 2 ? C64_H32_TILE4 : -1;   /* set by index_expand */
    case K_INDEX_KEY: return C64_INDEX_KEY;
    case K_CSA2:      return dsv41_launch_kv4(l) ? -1 : C64_CSA2;
    case K_ATTN_INV:  return dsv41_launch_kv4(l) ? -1 : C64_ATTN_INV;
    case K_MOE_GU:    return !wide || !g_gu_big ? -1 : M <= PL_C64_MID_M ? C64_GU_256 : M <= PL_C64_MAX_M ? C64_GU_384 : C64_GU_BIG;
    case K_MOE_DN:    return wide && g_dn_big ? C64_DN : -1;
    case K_SELECT2:   return l->round ? C64_SEL_ROOT : C64_SEL_FILTER;
    default:          return -1;
    }
}

int dsv41_launch_big(const Dsv41Launch *l) {
    switch (l->kernel) {
    case K_ADVANCE:      return l->M > PL_MAX_M || l->grid_wgs > 16;   /* M = verify rows N, grid = runs B */
    case K_MARKOV:
    case K_CONFIDENCE:   return l->M > 16;                             /* M = B */
    case K_BASE:         return l->M > 80;                             /* M = 5B */
    case K_EMBED:        /* the draft embed reads B_DNEXT (5B rows); the target embed reads tokens (its layer is 40 too) */
                         return l->M > (l->n_rd && l->rd[0] == B_DNEXT ? 80u : (unsigned)PL_MAX_M);
    case K_TOP_EXCHANGE: return l->M > PL_MAX_M || (l->round && l->M > 16);           /* draft columns: B rows */
    default:             return l->M > PL_MAX_M && dsv41_kernel_needs_big(l->kernel);
    }
}

/* most rows of launch l's _big blob (the guards of big_build/build.sh); M is runs for markov / confidence / draft exchange */
static uint32_t big_max_m(const Dsv41Launch *l) {
    switch (l->kernel) {
    case K_MARKOV:
    case K_CONFIDENCE:   return 192;
    case K_BASE:         return 5 * 192;
    case K_EMBED:        return l->n_rd && l->rd[0] == B_DNEXT ? 5 * 192 : PL_MAX_M_BIG;
    case K_TOP_EXCHANGE: return l->round ? 192 : PL_MAX_M_BIG;
    default:             return PL_MAX_M_BIG;
    }
}

int dsv41_layer_ratio(int L) { return (L < 2 || L >= 40) ? 0 : L < 20 ? 2 : 1; }
int dsv41_layer_owner(int L) { return L == 2 || L == 8 || L == 14 || L == 20; }
int dsv41_layer_indexes(int L) { return dsv41_layer_owner(L) || L == 24 || L == 28 || L == 32 || L == 36; }
int dsv41_layer_engram(int L) { return L == 1 || L == 14; }

/* ---------------------------------------------------------------- arena */
static uint64_t al(uint64_t x) { return (x + 255u) & ~(uint64_t)255u; }

static uint32_t draft_tasks(uint32_t M) {
    const uint32_t P=3*M,U=P<128?P:128;
    return U+(P-U)/16;
}

uint32_t dsv41_moe_tasks_bound(uint32_t M) {
    const uint32_t P = M * TOPK, U = P < E_ROUTED ? P : E_ROUTED;
    return U + (P - U) / 16;
}

int dsv41_arena_init(Dsv41Arena *a, uint32_t m, uint32_t max_tasks) {
    if (!m || m > PL_MAX_M_BIG || max_tasks < dsv41_moe_tasks_bound(m)) return -1;
    a->max_m = m;
    a->max_tasks = max_tasks;
    uint64_t sz[B_COUNT];
    for (int i = 0; i < B_COUNT; ++i) sz[i] = 0;
    sz[B_TOKENS] = 4ull * m;           sz[B_POS] = 4ull * m;
    sz[B_SWA_PIDS] = 4ull * m;         sz[B_COMP_ROWS] = 16ull * m;
    sz[B_COUNTERS] = 4096;   /* [0,128) seam (ceil(M/4) u32), [128,132) router, [512,832) MoE DN push
                                (80 n tiles), [1024,4096) GEMM epilogue blocks (<= 768) */
    if (m > PL_MAX_M)        /* big steps: router 1 + slabs u32 at 128; seam at KC_SEAM_BIG; GEMM x slabs */
        sz[B_COUNTERS] = KC_GEMM_BIG + 3072ull * dsv41_slabs(m);
    sz[B_S0] = sz[B_S1] = 2ull * m * HC * DIM;
    sz[B_COEF0] = sz[B_COEF1] = 4ull * m * 24;
    sz[B_XB] = sz[B_XN] = 2ull * m * DIM;
    sz[B_XQ] = 1ull * m * DIM + m * (DIM / 32);
    sz[B_QKV_A] = 4ull * m * QKV_A;
    sz[B_QR_X] = 1ull * m * QLORA + m * (QLORA / 32);
    sz[B_Q_B] = 4ull * m * QB_N;
    sz[B_Q8] = 1ull * m * QB_N + m * NHEAD * 16;
    sz[B_COMP_VG] = 4ull * m * 2 * HDIM;
    sz[B_LATENT] = 2ull * m * HDIM;
    sz[B_IDX_Q] = 1ull * m * IDX_HEADS * 64 + m * IDX_HEADS * 4;
    sz[B_HC_PART] = 4ull * m * 10 * 26;            /* seam partial mixes [M][10 chunks][26] */
    sz[B_LAMPORT_ERR] = 4;                         /* sticky: kept apart from the self-resetting counters */
    sz[B_IDX_W] = 4ull * m * IDX_HEADS;
    sz[B_TOPK] = 4ull * m * IDX_TOPK;
    sz[B_ATTN_OUT] = 2ull * m * QB_N;
    sz[B_WO_A_X] = 1ull * m * WOA_G * WOA_K + m * WOA_G * (WOA_K / 32);
    sz[B_WO_A_OUT] = 4ull * m * WOB_K;
    sz[B_WO_B_X] = 1ull * m * WOB_K + m * (WOB_K / 32);
    sz[B_PARTIAL] = 4ull * m * DIM;
    sz[B_ROUTER_PART] = 4ull * 8 * m * E_ROUTED;
    if (m > PL_MAX_M)        /* router_big: + cnt [slabs][E] + rank [M * top_k] u32 */
        sz[B_ROUTER_PART] += 4ull * (dsv41_slabs(m) * E_ROUTED + m * TOPK);
    sz[B_TOPK_IDS] = sz[B_TOPK_W] = 4ull * m * TOPK;
    sz[B_TASKS] = 208ull * max_tasks + 256;   /* + n_tasks word */
    sz[B_SH_GU] = 4ull * m * 2 * SH_N;
    sz[B_SH_ACT] = 1ull * m * SH_KP + m * (SH_KP / 32);
    sz[B_SH_OUT] = sz[B_MOE_OUT] = 4ull * m * DIM;
    sz[B_MOE_ACT] = 16ull * (max_tasks + dsv41_shared_tasks(m)) * (SH_KP + SH_KP / 32);   /* per task slot, + shared (PL_FUSE_SHARED) */
    sz[B_INBOX0] = sz[B_INBOX1] = sz[B_INBOX2] = 4ull * 2 * m * DIM;   /* 4 source slots, bf16 rows */
    sz[B_LOGIT_TOP] = 8ull * m;
    sz[B_TOP_IDS] = 4ull * m;
    sz[B_ENG_PART] = 0;
    sz[B_ENG_X] = 1ull * m * 6144 + m * (6144 / 32);
    sz[B_ENG_KV] = 2ull * m * 25600;  /* require bf16 output, kslices=1 */
    sz[B_TAP_X] = 1ull * m * 15360 + m * (15360 / 32);
    unsigned b=m/5<DSV41_DRAFT_MAX?m/5:DSV41_DRAFT_MAX;
    sz[B_DKEEP]=4ull*b;
    sz[B_DNEXT]=24ull*b;
    sz[B_DDEST]=4ull*m;
    sz[B_DPOS]=20ull*b;
    sz[B_DMAP]=4ull*(2*(5*b+1)+5*b*(128+5));
    sz[B_DPROJ]=4ull*m*DIM;
    sz[B_DX]=1ull*m*(DIM+DIM/32);
    sz[B_DKV]=4ull*m*3*HDIM;
    sz[B_DNOISE]=1ull*m*(HDIM+HDIM/32);
    sz[B_DLOGITS]=4ull*5*b*32320;
    sz[B_DTBOX]=2ull*4*96*8; /* initialize once at rank setup, not per step */
    if (m > PL_MAX_M)        /* top_exchange_big: own [2][4][PL_MAX_M_BIG] u64 region after the [2][4][96] one */
        sz[B_DTBOX]+=2ull*4*PL_MAX_M_BIG*8;
    if (DSV41_DRAFT_MAX > 16)   /* phase 2 exchange: 768 small + 8192 big target + 5 draft columns x [2][4][192] */
        sz[B_DTBOX]=8ull*16640;
    sz[B_DERR]=4;
    if (g_gemm_c8) sz[B_GEMM_PART] = (uint64_t)PL_GEMM_C8_TILES * PL_GEMM_C8_PART;
    sz[B_DCONF]=4ull*5*b;
    if (g_wqb_in) sz[B_QKV_F] = 4ull * (m < PL_WQB_IN_MAX_M ? m : PL_WQB_IN_MAX_M) * QKV_A;   /* last: other offsets do not move */
    if (g_moe_mono) sz[B_MOE_SYNC] = PL_MOE_MONO_SYNC;
    if (g_c64) {
        sz[B_SEL_SYNC] = dsv41_select2_tasks(m) * PL_SEL2_SYNC_TASK;
        sz[B_SEL_PAIRS] = dsv41_select2_tasks(m) * PL_SEL2_PAIR_TASK;
    }
    /* index scores are sized by the index planner per step (context dependent); KV pools and the
     * RoPE table live outside the step arena */
    uint64_t off = 0;
    for (int i = 0; i < B_COUNT; ++i) {
        a->off[i] = sz[i] ? off : 0;
        a->size[i] = sz[i];
        off += al(sz[i]);
    }
    if (g_moe_mono) a->off[B_LAMPORT_ERR] = a->off[B_MOE_SYNC] + 4ull * PL_MOE_MONO_ERR;   /* one error word for the step */
    a->total = off;
    return 0;
}

/* ---------------------------------------------------------------- plan */
typedef struct {
    Dsv41Plan *p;
    uint32_t M;
    int err;
    uint16_t layer;
    uint16_t sub;     /* sublayer the next seam feeds: 0 attention, 1 FFN */
} Ctx;

static Dsv41Launch *emit(Ctx *c, int k, uint32_t wgs, const uint8_t *rd, int nr, const uint8_t *wr, int nw) {
    if (c->err) return 0;
    if (c->p->n >= PL_MAX_LAUNCH || nr > PL_MAX_RW || nw > PL_MAX_RW) { c->err = -2; return 0; }
    Dsv41Launch *l = &c->p->l[c->p->n++];
    l->round = 0;
    l->kernel = (uint16_t)k;
    l->layer = c->layer;
    l->lamport_slot = 0xFFFF;
    l->acc = 0;
    l->zrd = 0;
    l->epi_zero = 0;
    l->n_rd = (uint16_t)nr;
    l->n_wr = (uint16_t)nw;
    for (int i = 0; i < PL_MAX_RW; ++i) {
        l->rd[i] = i < nr ? rd[i] : 0;
        l->wr[i] = i < nw ? wr[i] : 0;
    }
    l->wt = W_NONE;
    l->epi = 0;
    l->g_flags = 0; l->wt2 = 0;
    /* every TG 1 seam-family launch (seam, Engram post / mix) runs the cluster blob: 10 chunks per cluster; tg4c always */
    l->cluster = (uint16_t)(dsv41_kernel_has_tg1(k) && ((g_seam_cluster && seam_tg(c->M) == 1) || seam_tg4c(c->M)) ? 10 : 0);
    l->wl = c->layer;
    l->g_n = l->g_kp = 0;
    l->g_g = l->g_ks = 0;
    l->grid_wgs = wgs;
    l->block = dsv41_kernels[k].block;
    l->lds = dsv41_kernels[k].lds;
    l->M = c->M;
    const int v = dsv41_launch_c64(l);
    if (v >= 0) { l->block = dsv41_c64_blobs[v].block; l->lds = dsv41_c64_blobs[v].lds; }
    return l;
}
#define RD(...) (const uint8_t[]){__VA_ARGS__}, (int)sizeof((const uint8_t[]){__VA_ARGS__})
#define WR(...) (const uint8_t[]){__VA_ARGS__}, (int)sizeof((const uint8_t[]){__VA_ARGS__})


/* PL_FUSE_ZERO: the consumer zeroes accumulator inputs after reading them */
static void consume_zero(Ctx *c, Dsv41Launch *l) {
    if (!l || !(c->p->flags & PL_FUSE_ZERO)) return;
    for (int r = 0; r < l->n_rd; ++r)
        if (c->p->zero_at_init[l->rd[r]]) l->zrd |= (uint16_t)(1u << r);
}

static void zero(Ctx *c, int buf, uint32_t bytes) { emit(c, K_ZERO, cdiv(bytes, 4096), 0, 0, WR((uint8_t)buf)); }

/* MXFP8 GEMM: picks the M tile and K slices (>= 4 K steps per slice, <= 512 workgroups). With
 * kslices > 1 the f32 output accumulates and must be zero first (a zero launch is emitted). */
static Dsv41Launch *gemm_ks(Ctx *c, int wt, uint32_t G, uint32_t N, uint32_t Kp, int x, int y, uint32_t max_ks) {
    const uint32_t M = c->M;
    /* cluster split-K. WO_A only with its fused epilogue (gemm_epi sets it: EPI_MXFP8); without it, the old kernel */
    const int fused = wt == W_WO_A && (c->p->flags & PL_FUSE_EPI);
    if (c8_shape(wt, M, G, N, Kp, fused ? 2 : 0)) {
        Dsv41Launch *l = emit(c, K_GEMM_C8, G * (N / 32u) * PL_GEMM_C8_CLUSTER, RD((uint8_t)x), WR((uint8_t)y, B_GEMM_PART));
        if (!l) return 0;
        l->cluster = PL_GEMM_C8_CLUSTER;
        l->wt = (uint8_t)wt;
        l->g_g = (uint16_t)G; l->g_n = N; l->g_kp = Kp; l->g_ks = 1;
        return l;
    }
    /* 8-wave in-LDS split-K. The 16x32 weights (WO_A, WO_B, WQ_B) only on the fused-epilogue path
     * (PL_FUSE_EPI: gemm_epi / push_epi give them their epilogue); the 16x16 ones (WQKV_A, W_COMP) are plain. */
    const int k8b = k8_bit(wt) & g_gemm_k8 & ((c->p->flags & PL_FUSE_EPI) ? 31 : (8 | 16));
    if (M <= 16 && k8b && (N % 32u) == 0u) {
        const int k16 = (k8_bit(wt) & (8 | 16)) != 0;
        Dsv41Launch *l = emit(c, k16 ? K_GEMM_K16 : K_GEMM_K8, G * N / (k16 ? 16u : 32u), RD((uint8_t)x), WR((uint8_t)y));
        if (!l) return 0;
        l->wt = (uint8_t)wt;
        l->g_g = (uint16_t)G; l->g_n = N; l->g_kp = Kp; l->g_ks = 1;
        return l;
    }
    const int k = M <= 16 ? K_GEMM_M1 : M <= 32 ? K_GEMM_M2 : M <= 64 ? K_GEMM_M4 : K_GEMM_M6;
    const uint32_t nb = G * N / 32, steps = Kp / 128, sl = dsv41_slabs(M);   /* big steps: row slabs */
    uint32_t ks = 1;
    if (g_woa_ks1 && g_gemm_big2d && wt == W_WO_A && M > PL_WOA_KS1_MIN_M) max_ks = 1;
    while (ks * 2 <= max_ks && steps / (ks * 2) >= 4 && nb * sl * ks * 2 <= 512) ks *= 2;
    if (ks > 1 && !(c->p->flags & PL_FUSE_ZERO)) zero(c, y, 4u * M * N * G);
    const int big2d = g_gemm_big2d && M > PL_MAX_M;
    if (big2d && (N % 128u) != 0u) { c->err = -4; return 0; }
    const uint32_t wgs = big2d ? (G * (N / 128u)) * ks * cdiv(M, 64u) : nb * ks * sl;
    Dsv41Launch *l = emit(c, k, wgs, RD((uint8_t)x), WR((uint8_t)y));
    if (!l) return 0;
    if (big2d) { l->block = PL_GEMM_BIG2D_BLOCK; l->lds = PL_GEMM_BIG2D_LDS; }
    if (ks > 1) l->acc = 1;
    l->wt = (uint8_t)wt;
    l->g_g = (uint16_t)G; l->g_n = N; l->g_kp = Kp; l->g_ks = (uint16_t)ks;
    return l;
}
static Dsv41Launch *gemm(Ctx *c, int wt, uint32_t G, uint32_t N, uint32_t Kp, int x, int y) {
    return gemm_ks(c, wt, G, N, Kp, x, y, 1u << 30);
}

static Dsv41Launch *gemm_m32(Ctx *c, int wt, uint32_t G, uint32_t N, uint32_t Kp, int x, int y) {
    const uint32_t M = c->M;
    if ((N % 64u) != 0u) { c->err = -4; return 0; }
    const uint32_t wgs = (G * (N / 64u)) * cdiv(M, 32u);
    Dsv41Launch *l = emit(c, K_GEMM_M32, wgs, RD((uint8_t)x), WR((uint8_t)y));
    if (!l) return 0;
    l->wt = (uint8_t)wt;
    l->g_g = (uint16_t)G; l->g_n = N; l->g_kp = Kp; l->g_ks = 1;
    return l;
}

static Dsv41Launch *gemm_k4(Ctx *c, int wt, uint32_t G, uint32_t N, uint32_t Kp, int x, int y) {
    const uint32_t M = c->M;
    if ((N % 32u) != 0u) { c->err = -4; return 0; }
    const uint32_t wgs = (G * (N / 32u)) * cdiv(M, 32u);
    Dsv41Launch *l = emit(c, K_GEMM_K4, wgs, RD((uint8_t)x), WR((uint8_t)y));
    if (!l) return 0;
    l->wt = (uint8_t)wt;
    l->g_g = (uint16_t)G; l->g_n = N; l->g_kp = Kp; l->g_ks = 1;
    return l;
}

static Dsv41Launch *gemm_tdm5(Ctx *c, int wt, uint32_t G, uint32_t N, uint32_t Kp, int x, int y) {
    const uint32_t M = c->M;
    if ((N % 32u) != 0u || (Kp % 512u) != 0u || Kp < 2048u) { c->err = -4; return 0; }
    const uint32_t wgs = (G * (N / 32u)) * cdiv(M, 32u);
    Dsv41Launch *l = emit(c, K_GEMM_TDM5, wgs, RD((uint8_t)x), WR((uint8_t)y));
    if (!l) return 0;
    l->wt = (uint8_t)wt;
    l->g_g = (uint16_t)G; l->g_n = N; l->g_kp = Kp; l->g_ks = 1;
    return l;
}

static Dsv41Launch *gemm_c512(Ctx *c, int slot, int wt, uint32_t G, uint32_t N, uint32_t Kp, int x, int y) {
    const C512Cfg *g = &C512_CFG[slot];
    if ((N % (g->nt * g->cn)) != 0u || (Kp % 256u) != 0u || Kp < 1024u || Kp > 5120u) { c->err = -4; return 0; }
    Dsv41Launch *l = emit(c, K_GEMM_C512_0 + slot, c512_grid(slot, G, N, c->M), RD((uint8_t)x), WR((uint8_t)y));
    if (!l) return 0;
    l->cluster = (uint8_t)(g->cm * g->cn);
    l->wt = (uint8_t)wt;
    l->g_g = (uint16_t)G; l->g_n = N; l->g_kp = Kp; l->g_ks = 1;
    return l;
}

static uint32_t tdm_grid(const Dsv41GemmTdm *t, uint32_t G, uint32_t N, uint32_t M) {
    return G * (N / t->n_tile) * cdiv(M, t->m_tile) * (t->cluster > 1 ? t->cluster : 1u);
}
/* table row of the enabled n32k4-scale build for this weight and step, or -1 */
static int tdm_row(const Ctx *c, int wt) {
    if (!g_gemm_tdm || (tdm_epi(wt) && !(c->p->flags & PL_FUSE_EPI))) return -1;
    for (int i = 0; i < PL_TDM_ROWS; ++i) {
        const Dsv41GemmTdm *t = &dsv41_gemm_tdm[i];
        if (t->wt == wt && ((g_gemm_tdm >> ws_n32k4_slot(wt)) & 1) && c->M >= t->min_m && c->M <= t->max_m) return i;
    }
    return -1;
}
static Dsv41Launch *gemm_tdm(Ctx *c, int row, uint32_t G, uint32_t N, uint32_t Kp, int x, int y) {
    const Dsv41GemmTdm *t = &dsv41_gemm_tdm[row];
    Dsv41Launch *l = emit(c, K_GEMM_TDM0 + row, tdm_grid(t, G, N, c->M), RD((uint8_t)x), WR((uint8_t)y));
    if (!l) return 0;
    l->cluster = t->cluster > 1 ? t->cluster : 0;
    l->wt = t->wt;
    l->g_g = (uint16_t)G; l->g_n = N; l->g_kp = Kp; l->g_ks = 1;
    return l;
}

/* DSV41_C64 GEMM for this weight and M, or 0 if the usual choice applies */
static Dsv41Launch *gemm_c64(Ctx *c, int wt, int x, int y) {
    const int row = c64_gemm_row(wt, c->M, c->p->flags);
    if (row < 0) return 0;
    const int tile = C64_GEMM[row].tile;
    uint32_t G, N, Kp;
    c64_gemm_shape(wt, c->layer, &G, &N, &Kp);
    Dsv41Launch *l = emit(c, K_GEMM_C64_0 + tile, c64_gemm_grid(tile, G, N, c->M), RD((uint8_t)x), WR((uint8_t)y));
    if (!l) return 0;
    const uint32_t cl = c64_gemm_cluster(tile, c->M);
    l->cluster = (uint16_t)(cl > 1 ? cl : 0);
    l->wt = (uint8_t)wt;
    l->g_g = (uint16_t)G; l->g_n = N; l->g_kp = Kp; l->g_ks = 1;
    return l;
}

/* GEMM + fused epilogue (PL_FUSE_EPI): the epilogue reads the f32 block it accumulated, writes `out`
 * and zeroes the block again (zero_after), so y ends ZEROED for the next use. */
static Dsv41Launch *gemm_epi(Ctx *c, int wt, int mode, uint32_t G, uint32_t N, uint32_t Kp, int x, int y, int out) {
    const int m32_bit = wt == W_WQ_B ? 1 : wt == W_WO_A ? 2 : 0;
    const int tdm = tdm_row(c, wt);
    const int c512 = c512_pick(wt, c->M, c->p->flags);
    Dsv41Launch *l = gemm_c64(c, wt, x, y);
    if (!l) l = tdm >= 0
        ? gemm_tdm(c, tdm, G, N, Kp, x, y)
        : (wt == W_WO_A && tdm5_runs(W_WO_A, c->M))
        ? gemm_tdm5(c, wt, G, N, Kp, x, y)
        : c512 >= 0
        ? gemm_c512(c, c512, wt, G, N, Kp, x, y)
        : ((wt == W_WO_A || wt == W_WQ_B) && k4_runs(wt, c->M) && (N % 32u) == 0u)
        ? gemm_k4(c, wt, G, N, Kp, x, y)
        : ((g_gemm_m32 & m32_bit) && c->M > g_gemm_mid_min && c->M <= PL_MAX_M && (N % 64u) == 0u)
        ? gemm_m32(c, wt, G, N, Kp, x, y)
        : (g_gemm_m16_inreg && c->M <= 16)
        ? gemm_ks(c, wt, G, N, Kp, x, y, 1)
        : gemm(c, wt, G, N, Kp, x, y);
    if (!l || l->n_wr >= PL_MAX_RW || l->n_rd + 1 > PL_MAX_RW) { c->err = -3; return 0; }
    if (l->kernel == K_GEMM_C8) {      /* wr = {y, out, partials}; no counters */
        l->wr[l->n_wr++] = l->wr[1];
        l->wr[1] = (uint8_t)out;
    } else {
        l->wr[l->n_wr++] = (uint8_t)out;
        l->rd[l->n_rd++] = B_COUNTERS;
    }
    l->epi_zero = 1;
    l->epi = (uint8_t)mode;
    return l;
}

/* TP all-reduce: push this rank's partial(s) into slot `slot` of every inbox. */
static int push(Ctx *c, int a, int b) {
    const int slot = (int)(c->p->n_allreduce++ % PL_LAMPORT_SLOTS);
    const uint8_t ib = (uint8_t)(B_INBOX0 + slot);
    Dsv41Launch *l = b ? emit(c, K_AR_PUSH, cdiv(c->M * (DIM / 2), 256), RD((uint8_t)a, (uint8_t)b), WR(ib))
                       : emit(c, K_AR_PUSH, cdiv(c->M * (DIM / 2), 256), RD((uint8_t)a), WR(ib));
    if (l) l->lamport_slot = (uint16_t)slot;
    consume_zero(c, l);
    return slot;
}

/* PL_FUSE_EPI: the wo_b GEMM pushes its block itself (EPI_PUSH, zero_after). */
static int push_epi(Ctx *c) {
    if (c->err || !c->p->n) return 0;
    Dsv41Launch *l = &c->p->l[c->p->n - 1];
    const int slot = (int)(c->p->n_allreduce++ % PL_LAMPORT_SLOTS);
    if (l->n_wr >= PL_MAX_RW || l->n_rd >= PL_MAX_RW) { c->err = -3; return 0; }
    l->wr[l->n_wr++] = (uint8_t)(B_INBOX0 + slot);
    l->rd[l->n_rd++] = B_COUNTERS;
    l->lamport_slot = (uint16_t)slot;
    l->epi_zero = 1;
    l->epi = 1;   /* EPI_PUSH */
    return slot;
}

typedef struct { int S, coef; } Stream;

/* Seam: reads the all-reduced sublayer output (inbox), the stream and its coefficients; writes the
 * next stream, coefficients and the normalized + quantized sublayer input. first: no stream yet. */
static void seam(Ctx *c, Stream *st, int slot, int first, int final_) {
    const uint8_t ib = (uint8_t)(B_INBOX0 + slot);
    const uint8_t Sn = (uint8_t)(st->S == B_S0 ? B_S1 : B_S0), Cn = (uint8_t)(st->coef == B_COEF0 ? B_COEF1 : B_COEF0);
    const uint32_t wgs = dsv41_seam_groups(c->M) * 10;
    Dsv41Launch *l;
    if (first)
        l = emit(c, K_HC_SEAM, wgs, RD(ib, B_COUNTERS), WR(Sn, Cn, B_XB, B_XN, B_XQ, B_HC_PART, B_LAMPORT_ERR));
    else if (final_)
        l = emit(c, K_HC_SEAM, wgs, RD(ib, (uint8_t)st->S, (uint8_t)st->coef, B_COUNTERS), WR(Sn, B_XB, B_XN, B_XQ, B_HC_PART, B_LAMPORT_ERR));
    else
        l = emit(c, K_HC_SEAM, wgs, RD(ib, (uint8_t)st->S, (uint8_t)st->coef, B_COUNTERS), WR(Sn, Cn, B_XB, B_XN, B_XQ, B_HC_PART, B_LAMPORT_ERR));
    if (l) {
        l->lamport_slot = (uint16_t)slot;
        l->wt = (uint8_t)(final_ ? W_FINAL : c->sub == 0 ? W_HC_ATTN : W_HC_FFN);
    }
    st->S = Sn;
    if (!final_) st->coef = Cn;
}

/* Engram layers 1, 14: hc_post, then Engram on the stream, then mixes + pre + norm (seam split).
 * Engram: shared host table -> MXFP8 -> wkv GEMM -> gate. */
static int push(Ctx *c, int a, int b);
static Dsv41Launch *gemm(Ctx *c, int wt, uint32_t G, uint32_t N, uint32_t Kp, int x, int y);
static void seam_engram(Ctx *c, Stream *st, int slot) {
    const uint8_t ib = (uint8_t)(B_INBOX0 + slot);
    const uint8_t Sa = (uint8_t)(st->S == B_S0 ? B_S1 : B_S0), Sb = (uint8_t)st->S;
    const uint8_t Cn = (uint8_t)(st->coef == B_COEF0 ? B_COEF1 : B_COEF0);
    Dsv41Launch *l = emit(c, K_HC_POST, dsv41_seam_groups(c->M) * 10, RD(ib, Sb, (uint8_t)st->coef, B_COUNTERS),
                          WR(Sa, B_HC_PART, B_LAMPORT_ERR));
    if (l) l->lamport_slot = (uint16_t)slot;
    emit(c, K_ENGRAM_GATHER, c->M*24, RD(B_ENG_IDS), WR(B_ENG_X));
    const int eng_k = engram_bigm_pick(c->M);
    if (gemm_c64(c, W_ENG_WKV, B_ENG_X, B_ENG_KV)) {
    } else if (eng_k >= 0) {
        Dsv41Launch *el = emit(c, eng_k, engram_bigm_grid(eng_k, c->M), RD(B_ENG_X), WR(B_ENG_KV));
        if (el) {
            el->cluster = (uint8_t)engram_bigm_cluster(eng_k, c->M);
            el->wt = W_ENG_WKV;
            el->g_g = 1u; el->g_n = PL_ENG_BIGM_N; el->g_kp = PL_ENG_BIGM_KP; el->g_ks = 1u;
        }
    } else {
        gemm(c, W_ENG_WKV, 1, 25600, 6144, B_ENG_X, B_ENG_KV);
    }
    emit(c, K_ENGRAM_GATE, c->M*4, RD(B_ENG_KV, Sa), WR(Sb));
    l = emit(c, K_HC_MIX, dsv41_seam_groups(c->M) * 10, RD(Sb, (uint8_t)st->coef, B_COUNTERS), WR(Cn, B_XB, B_XN, B_XQ, B_HC_PART, B_LAMPORT_ERR));
    if (l) l->wt = W_HC_ATTN;
    st->S = Sb;
    st->coef = Cn;
}

static void attention(Ctx *c, int L) {
    const uint32_t M = c->M;
    int draft=L>=40;
    uint8_t pos=draft?B_DPOS:B_POS, swa=draft?B_DNOISE:B_SWA_KV, ids=draft?B_DDIRECT:B_SWA_PIDS;
    const int tdm_a = tdm_row(c, W_WQKV_A), tdm_o = tdm_row(c, W_WO_B);
    const int c512_a = c512_pick(W_WQKV_A, M, c->p->flags), c512_o = c512_pick(W_WO_B, M, c->p->flags);
    /* both GEMMs of the pair in their one-slice builds (mask bits 4 and 8), else the separate launches */
    const int wqb_in = g_wqb_in && M <= PL_WQB_IN_MAX_M && (g_gemm_k8 & 12) == 12 && (c->p->flags & PL_FUSE_EPI);
    if (wqb_in)
        gemm(c, W_WQKV_A, 1, QKV_A, DIM, B_XQ, B_QKV_F);
    else if (gemm_c64(c, W_WQKV_A, B_XQ, B_QKV_A)) {
    } else if (tdm_a >= 0)
        gemm_tdm(c, tdm_a, 1, QKV_A, DIM, B_XQ, B_QKV_A);
    else if (tdm5_runs(W_WQKV_A, M))
        gemm_tdm5(c, W_WQKV_A, 1, QKV_A, DIM, B_XQ, B_QKV_A);
    else if (c512_a >= 0)
        gemm_c512(c, c512_a, W_WQKV_A, 1, QKV_A, DIM, B_XQ, B_QKV_A);
    else if (k4_runs(W_WQKV_A, M))
        gemm_k4(c, W_WQKV_A, 1, QKV_A, DIM, B_XQ, B_QKV_A);
    else
        gemm(c, W_WQKV_A, 1, QKV_A, DIM, B_XQ, B_QKV_A);
    if (dsv41_layer_owner(L)) {
        /* compressor wkv (+ wgate on ratio-2 owners) on the MXFP8 GEMM, planar [G][max_m][512] f32 for
         * CSA2 (v_in, g_in). One K slice: CSA2 cannot zero its input. */
        Dsv41Launch *cp = gemm_c64(c, W_COMP, B_XQ, B_COMP_VG);
        if (!cp) cp = k4_runs(W_COMP, M)
            ? gemm_k4(c, W_COMP, dsv41_layer_ratio(L) == 2 ? 2 : 1, HDIM, DIM, B_XQ, B_COMP_VG)
            : gemm_ks(c, W_COMP, dsv41_layer_ratio(L) == 2 ? 2 : 1, HDIM, DIM, B_XQ, B_COMP_VG, 1);
        if (cp) cp->g_flags = PL_G_PLANAR | PL_G_SHARED_X;
        Dsv41Launch *cs = emit(c, K_CSA2, M, RD(B_COMP_VG, B_CSA2_PREV, B_ROT, B_COMP_ROWS), WR(B_LATENT, B_COMP_KV, B_CSA2_PREV));
        if (cs) cs->wt = W_COMP;                 /* grid n_emit + n_tails: set by the builder per step */
        emit(c, K_INDEX_KEY, 0, RD(B_LATENT, B_ROT, pos), WR(B_INDEX_K));   /* ceil(n_emit/8) records */
    }
    if (wqb_in) {       /* K_INDEX_IQW below reads qr_x: it follows this launch */
        Dsv41Launch *l = dsv41_layer_indexes(L)
            ? emit(c, K_WQB_IN, QB_N / 32, RD(B_QKV_F, pos, B_ROT, ids), WR(B_Q8, swa, B_LAMPORT_ERR, B_QR_X))
            : emit(c, K_WQB_IN, QB_N / 32, RD(B_QKV_F, pos, B_ROT, ids), WR(B_Q8, swa, B_LAMPORT_ERR));
        if (l) { l->wt = W_WQ_B; l->wt2 = W_QKV_NORMS; }
    } else {
        Dsv41Launch *dq = emit(c, K_DUAL_QKV, 2 * M, RD(B_QKV_A, pos, B_ROT, ids), WR(B_QR_X, swa));
        if (dq) dq->wt = W_QKV_NORMS;
        consume_zero(c, dq);
    }
    if (wqb_in) {
    } else if (c->p->flags & PL_FUSE_EPI) {
        Dsv41Launch *l = gemm_epi(c, W_WQ_B, 3, 1, QB_N, QLORA, B_QR_X, B_Q_B, B_Q8);   /* EPI_QROPE */
        if (l && l->n_rd + 2 <= PL_MAX_RW) { l->rd[l->n_rd++] = pos; l->rd[l->n_rd++] = B_ROT; }
    } else {
        gemm(c, W_WQ_B, 1, QB_N, QLORA, B_QR_X, B_Q_B);
        consume_zero(c, emit(c, K_Q_ROPE, M * NHEAD, RD(B_Q_B, pos, B_ROT), WR(B_Q8)));
    }
    if (dsv41_layer_indexes(L)) {
        /* grids depend on context length: filled from the index planner at step time (0 here) */
        emit(c, K_INDEX_IQW, 0, RD(B_QR_X, B_XN, pos, B_ROT), WR(B_IDX_Q, B_IDX_W));
        emit(c, K_INDEX_H32, 0, RD(B_IDX_Q, B_IDX_W, B_INDEX_K, pos), WR(B_IDX_SCORE));
        emit(c, K_SELECT, 0, RD(B_IDX_SCORE), WR(B_TOPK));   /* 0..3 levels by length: index planner */
    }
    const int fused = g_attn_inv_min_m && M >= g_attn_inv_min_m;
    Dsv41Launch *at = fused
        ? (draft
           ? emit(c, K_ATTN_INV, M, RD(B_Q8,B_DMAIN,B_DNOISE,B_DMAP,pos,B_ROT), WR(B_WO_A_X))
           : dsv41_layer_ratio(L)
           ? emit(c, K_ATTN_INV, M, RD(B_Q8,swa,B_COMP_KV,B_TOPK,B_ATTN_IDX,pos,B_ROT), WR(B_WO_A_X))
           : emit(c, K_ATTN_INV, M, RD(B_Q8,swa,B_ATTN_IDX,pos,B_ROT), WR(B_WO_A_X)))
        : draft
        ? emit(c,K_ATTN,M,RD(B_Q8,B_DMAIN,B_DNOISE,B_DMAP),WR(B_ATTN_OUT))
        : dsv41_layer_ratio(L)
        ? emit(c, K_ATTN, M, RD(B_Q8, swa, B_COMP_KV, B_TOPK, B_ATTN_IDX, pos), WR(B_ATTN_OUT))
        : emit(c, K_ATTN, M, RD(B_Q8, swa, B_ATTN_IDX, pos), WR(B_ATTN_OUT));
    if (at) at->wt = W_SINK;
    if (!fused) emit(c, K_INV_ROPE, M * NHEAD, RD(B_ATTN_OUT, pos, B_ROT), WR(B_WO_A_X));
    if (c->p->flags & PL_FUSE_EPI) {
        gemm_epi(c, W_WO_A, 2, WOA_G, WOA_N, WOA_K, B_WO_A_X, B_WO_A_OUT, B_WO_B_X);   /* EPI_MXFP8 */
    } else {
        gemm(c, W_WO_A, WOA_G, WOA_N, WOA_K, B_WO_A_X, B_WO_A_OUT);
        consume_zero(c, emit(c, K_TO_MXFP8, M * 16, RD(B_WO_A_OUT), WR(B_WO_B_X)));
    }
    if (gemm_c64(c, W_WO_B, B_WO_B_X, B_PARTIAL)) {                               /* push: in dsv41_plan_step */
    } else if (wob_128x160_runs(M, c->p->flags)) {
        Dsv41Launch *wl = emit(c, K_GEMM_WOB_128X160, PL_WOB_128X160_WGS, RD(B_WO_B_X), WR(B_PARTIAL));
        if (wl) {
            wl->cluster = PL_WOB_128X160_CLUSTER;
            wl->wt = W_WO_B; wl->g_g = 1; wl->g_n = DIM; wl->g_kp = WOB_K; wl->g_ks = 1;
        }
    } else if (tdm_o >= 0) {
        gemm_tdm(c, tdm_o, 1, DIM, WOB_K, B_WO_B_X, B_PARTIAL);                   /* push: in dsv41_plan_step */
    } else if (c512_o >= 0) {
        gemm_c512(c, c512_o, W_WO_B, 1, DIM, WOB_K, B_WO_B_X, B_PARTIAL);          /* push: in dsv41_plan_step */
    } else if ((c->p->flags & PL_FUSE_EPI) && k4_runs(W_WO_B, M)) {
        gemm_k4(c, W_WO_B, 1, DIM, WOB_K, B_WO_B_X, B_PARTIAL);                    /* push: in dsv41_plan_step */
    } else if ((c->p->flags & PL_FUSE_EPI) && (g_gemm_m32 & 4) && M > g_gemm_mid_min && M <= PL_MAX_M) {
        gemm_m32(c, W_WO_B, 1, DIM, WOB_K, B_WO_B_X, B_PARTIAL);                  /* push: in dsv41_plan_step */
    } else if ((c->p->flags & PL_FUSE_EPI) && g_gemm_m16_inreg && M <= 16) {
        gemm_ks(c, W_WO_B, 1, DIM, WOB_K, B_WO_B_X, B_PARTIAL, 1);                /* ks=1 in-reg push */
    } else {
        gemm(c, W_WO_B, 1, DIM, WOB_K, B_WO_B_X, B_PARTIAL);                      /* push: in dsv41_plan_step */
    }
}

/* returns the Lamport slot when the DN pushes itself (PL_FUSE_MOE), else -1 */
static int moe(Ctx *c) {
    const uint32_t M = c->M, E = c->layer>=40?128:E_ROUTED;
    const uint32_t max_tasks=c->layer>=40?draft_tasks(M):dsv41_moe_tasks_bound(M);
    if (dsv41_moe_mono_runs(M, c->layer, c->p->flags)) {
        /* B_MOE_SYNC: accumulated from zero, zero again when the launch ends. B_MOE_OUT stays untouched (zero). */
        const int slot = (int)(c->p->n_allreduce++ % PL_LAMPORT_SLOTS);
        Dsv41Launch *l = emit(c, K_MOE_MONO, PL_MOE_MONO_WGS, RD(B_XN, B_XQ),
                              WR(B_MOE_SYNC, B_ROUTER_PART, B_TOPK_IDS, B_TOPK_W, B_MOE_ACT, (uint8_t)(B_INBOX0 + slot), B_LAMPORT_ERR));
        if (!l) return -1;
        l->wt = W_ROUTER; l->wt2 = W_MOE_GU;     /* + W_MOE_DN, W_SH8_GU, W_SH8_DN of the layer (kernarg builder) */
        l->acc = 1; l->epi_zero = 1;
        l->lamport_slot = (uint16_t)slot;
        return slot;
    }
    const int fast_rt   = g_router_fast && M <= PL_MAX_M;
    const int big_rt_v3 = g_router_v3 && M > PL_MAX_M;
    const int big_rt_v2 = !big_rt_v3 && g_router_big_v2 && M > PL_MAX_M;
    const Dsv41Launch rt_id = {.kernel = K_ROUTER, .layer = c->layer, .M = M};
    const int c64_rt = M > 16 && dsv41_launch_c64(&rt_id) >= 0;
    const uint32_t rt_wgs = c64_rt ? cdiv(M, 16u) * (E / (c->layer >= 40 ? 16u : 48u)) :
                            fast_rt ? cdiv(M, 16u) * (E / 16u) :
                            (big_rt_v3 || big_rt_v2) ? cdiv(M, 32u) * (E / 32u) :
                            (E / 32u) * 8u * dsv41_slabs(M);
    Dsv41Launch *rt = emit(c, M <= 16 ? K_ROUTER_M16 : K_ROUTER, rt_wgs, RD(B_XN, B_COUNTERS),
                           WR(B_ROUTER_PART, B_TOPK_IDS, B_TOPK_W, B_TASKS));
    if (rt) {
        rt->wt = W_ROUTER;
        if (c64_rt) {}   /* set by emit */
        else if (fast_rt) rt->lds = router_fast_lds(rt);
        else if (big_rt_v3) rt->lds = router_v3_lds(rt);
        else if (big_rt_v2) rt->lds = PL_ROUTER_BIG_V2_LDS;
    }
    if (c->p->flags & PL_FUSE_SHARED) {
        /* shared expert = tasks n_tasks..n_tasks+ceil(M/16)-1 of the routed GU/DN */
        const uint32_t sh_t = dsv41_shared_tasks(M);
        const uint32_t t = max_tasks + sh_t;
        const int bn96 = g_gu_bn96 && M <= PL_GU_BN96_MAX_M;
        const int mid = g_gu_mid && M >= PL_GU_MID_MIN_M && M <= PL_MAX_M;
        const uint32_t gu_wgs = bn96 || mid ? (sh_t * 18u + max_tasks * 6u) : (t * 18u);
        Dsv41Launch *g = emit(c, K_MOE_GU_SH, gu_wgs, RD(B_XQ, B_TASKS), WR(B_MOE_ACT));
        if (g) {
            g->wt = W_MOE_GU; g->wt2 = W_SH8_GU;
            if (bn96) { g->block = PL_GU_BN96_BLOCK; g->lds = PL_GU_BN96_LDS; }
            if (mid)  { g->block = PL_GU_MID_BLOCK;  g->lds = PL_GU_MID_LDS; }
        }
        if (!(c->p->flags & PL_FUSE_ZERO)) zero(c, B_MOE_OUT, 4u * M * DIM);
        if (M > 16) {
            /* M > 16: Mode 2 atomic f32 + K_AR_PUSH avoids Mode 3 serial 1-row push (~30 us vs 289 us at M=96) */
            Dsv41Launch *l = emit(c, K_MOE_DN_SH, t * 80, RD(B_MOE_ACT, B_TASKS), WR(B_MOE_OUT));
            if (!l) return -1;
            l->acc = 1; l->wt = W_MOE_DN; l->wt2 = W_SH8_DN;
            return push(c, B_MOE_OUT, 0);
        }
        const int slot = (int)(c->p->n_allreduce++ % PL_LAMPORT_SLOTS);
        Dsv41Launch *l = emit(c, K_MOE_DN_SH, t * 80, RD(B_MOE_ACT, B_TASKS, B_COUNTERS),
                              WR(B_MOE_OUT, (uint8_t)(B_INBOX0 + slot), B_LAMPORT_ERR));
        if (!l) return -1;
        l->acc = 1; l->wt = W_MOE_DN; l->wt2 = W_SH8_DN;
        l->lamport_slot = (uint16_t)slot;
        l->epi = 3; l->epi_zero = 1;
        return slot;
    }
    if (!gemm_c64(c, W_SH_GU, B_XQ, B_SH_ACT)) {     /* that image includes the SwiGLU */
        const int c512_sh = c512_pick(W_SH_GU, M, c->p->flags);
        if (c512_sh >= 0) gemm_c512(c, c512_sh, W_SH_GU, 1, 2 * SH_N, DIM, B_XQ, B_SH_GU);
        else if (k4_runs(W_SH_GU, M)) gemm_k4(c, W_SH_GU, 1, 2 * SH_N, DIM, B_XQ, B_SH_GU);
        else gemm(c, W_SH_GU, 1, 2 * SH_N, DIM, B_XQ, B_SH_GU);
        consume_zero(c, emit(c, K_SWIGLU, M, RD(B_SH_GU), WR(B_SH_ACT)));
    }
    if (gemm_c64(c, W_SH_DN, B_SH_ACT, B_SH_OUT)) {
    } else if (k4_runs(W_SH_DN, M)) gemm_k4(c, W_SH_DN, 1, DIM, SH_KP, B_SH_ACT, B_SH_OUT);
    else gemm(c, W_SH_DN, 1, DIM, SH_KP, B_SH_ACT, B_SH_OUT);
    const int big_gu = g_gu_big && M > PL_MAX_M;
    Dsv41Launch *gu = emit(c, K_MOE_GU, max_tasks * (big_gu ? 3u : 18u), RD(B_XQ, B_TASKS), WR(B_MOE_ACT));   /* max grid, early exit */
    if (gu) {
        gu->wt = W_MOE_GU;
        if (big_gu && !g_c64) { gu->block = PL_GU_BIG_BLOCK; gu->lds = PL_GU_BIG_LDS; }
    }
    if (!(c->p->flags & PL_FUSE_ZERO)) zero(c, B_MOE_OUT, 4u * M * DIM);
    if ((c->p->flags & PL_FUSE_MOE) && M <= 16) {
        /* mode 3: the last arriving task of each 64-column tile pushes moe_out + shared_out, then zeroes both */
        const int slot = (int)(c->p->n_allreduce++ % PL_LAMPORT_SLOTS);
        Dsv41Launch *l = emit(c, K_MOE_DN, max_tasks * 80, RD(B_MOE_ACT, B_TASKS, B_SH_OUT, B_COUNTERS),
                              WR(B_MOE_OUT, (uint8_t)(B_INBOX0 + slot), B_LAMPORT_ERR));
        if (!l) return -1;
        l->acc = 1; l->wt = W_MOE_DN;
        l->lamport_slot = (uint16_t)slot;
        l->epi = 3;                 /* DSV41_MOE_DN_OUT_ATOMIC_F32_PUSH */
        l->epi_zero = 1;            /* moe_out zero again after the push */
        l->zrd = 1u << 2;           /* shared_out (add2) zeroed after the read */
        return slot;
    }
    const int big_dn = g_dn_big && M > PL_MAX_M;
    Dsv41Launch *l = emit(c, K_MOE_DN, max_tasks * (big_dn ? 10u : 80u), RD(B_MOE_ACT, B_TASKS), WR(B_MOE_OUT));
    if (l) {
        l->acc = 1; l->wt = W_MOE_DN;                                        /* DN mode 2: f32 atomics */
        if (big_dn && !g_c64) { l->block = PL_DN_BIG_BLOCK; l->lds = PL_DN_BIG_LDS; }
    }
    return -1;
}

int dsv41_plan_step(Dsv41Plan *p, uint32_t M, uint32_t flags) {
    /* big steps: no logits (mid-prefill), or logits on every row (plain decode: K_HEAD + exchange _big);
     * the seed head indexes rows in 8 bits and serves <= 16 run ends */
    if (!M || M > PL_MAX_M_BIG || (M > PL_MAX_M && (flags & PL_SEED_HEAD) && !(flags & PL_MID_PREFILL))) return -1;
    if ((flags & PL_FUSE_SHARED) && !(flags & PL_FUSE_MOE)) return -1;   /* the shared tasks ride the mode-3 push */
    Ctx c = {p, M, 0, PL_LAYERS, 0};
    p->n = 0;
    p->n_allreduce = 0;
    p->flags = flags;
    for (int i = 0; i < B_COUNT; ++i) p->zero_at_init[i] = 0;
    p->zero_at_init[B_LOGIT_TOP] = 1;    /* the greedy head accumulates; the exchange clears it */
    p->zero_at_init[B_MOE_SYNC] = (uint8_t)g_moe_mono;
    p->zero_at_init[B_SEL_SYNC] = (uint8_t)g_c64;
    if (flags & PL_FUSE_ZERO) {          /* decided up front: a consumer must know before the producer runs */
        static const uint8_t acc_bufs[] = {B_QKV_A, B_Q_B, B_WO_A_OUT, B_PARTIAL, B_SH_GU, B_SH_OUT, B_MOE_OUT};
        for (unsigned i = 0; i < sizeof acc_bufs; ++i) p->zero_at_init[acc_bufs[i]] = 1;
    }
    Stream st = {B_S0, B_COEF0};
    /* prologue: embedding (vocab shard) -> all-reduce -> first seam (identity pre, stream = 4 copies) */
    emit(&c, K_EMBED, M, RD(B_TOKENS), WR(B_PARTIAL));
    int slot = push(&c, B_PARTIAL, 0);
    for (int L = 0; L < PL_LAYERS && !c.err; ++L) {
        c.layer = (uint16_t)L;
        c.sub = 0;
        if (L == 0) seam(&c, &st, slot, 1, 0);
        else if (dsv41_layer_engram(L)) seam_engram(&c, &st, slot);
        else seam(&c, &st, slot, 0, 0);
        if (L >= 37) emit(&c, K_TAP, 10 * M, RD((uint8_t)st.S), WR(B_TAP_X));   /* DSpark tap on layer entry */
        attention(&c, L);
        if (flags & PL_FUSE_EPI) slot = push_epi(&c);    /* EPI_PUSH on the wo_b GEMM just emitted */
        else slot = push(&c, B_PARTIAL, 0);
        c.sub = 1;
        seam(&c, &st, slot, 0, 0);
        const int ms = moe(&c);
        slot = ms >= 0 ? ms : push(&c, B_MOE_OUT, B_SH_OUT);
    }
    c.layer = PL_LAYERS;
    seam(&c, &st, slot, 0, 1);                 /* final: hc_post, hc_pre, norm */
    /* greedy head: normalized bf16 XN in, atomic max of a u64
     * (score, id) key per row into LOGIT_TOP, which must start at zero */
    const int sh = (flags & PL_SEED_HEAD) && M > 16;   /* <= 16 run ends instead of M rows */
    Dsv41Launch *h = emit(&c, sh ? K_SEED_HEAD : M <= 16 ? K_HEAD16 : K_HEAD, sh ? 2020u : dsv41_head_wgs(M),
                          RD(B_XN), WR(B_LOGIT_TOP));
    if (h) h->acc = 1;
    h = emit(&c, K_TOP_EXCHANGE, 1, RD(B_LOGIT_TOP), WR(B_TOP_IDS,B_DTBOX,B_DERR));       /* clears LOGIT_TOP */
    if (h) { h->zrd = 1; h->epi = (uint8_t)sh; }      /* epi 1: rows = the T run ends (compact) */
    return c.err;
}

/* ---------------------------------------------------------------- checks */
static int is_input(int b) { return b >= B_TOKENS && b <= B_COUNTERS; }
static int is_pool(int b) { return b >= B_SWA_KV && b <= B_CSA2_PREV; }
static int is_inbox(int b) { return b >= B_INBOX0 && b <= B_INBOX2; }
static int is_external(int b) { return b==B_IDX_MERGE0 || b==B_IDX_MERGE1 || b==B_IDX_CAND || b==B_ENG_IDS || b==B_DRUN || b==B_DROPE || b==B_DMAIN || b==B_DDIRECT || is_pool(b) || is_input(b) || b == B_ROT || b == B_IDX_SCORE || b == B_ATTN_IDX; }
static int is_pusher(const Dsv41Launch *l) {
    return l->kernel == K_AR_PUSH || ((l->kernel == K_MOE_DN || l->kernel == K_MOE_DN_SH || l->kernel == K_MOE_MONO) && l->lamport_slot != 0xFFFF) ||
           (l->lamport_slot != 0xFFFF && ((l->kernel >= K_GEMM_M1 && l->kernel <= K_GEMM_M6) || l->kernel == K_GEMM_M32 || l->kernel == K_GEMM_K4 ||
                                         l->kernel == K_GEMM_K8 || l->kernel == K_GEMM_K16 || dsv41_kernel_is_tdm(l->kernel) ||
                                         dsv41_kernel_is_c512(l->kernel) || l->kernel == K_GEMM_WOB_128X160 ||
                                         dsv41_kernel_is_c64_gemm(l->kernel)));
}
static int is_consumer(const Dsv41Launch *l) { return l->lamport_slot != 0xFFFF && !is_pusher(l); }   /* sized elsewhere */

/* K_GEMM_TDM: exactly the buffers attention() binds for this weight, the weights of the launch's own layer, and
 * the f32 block left zero by every fused epilogue */
static int tdm_io_ok(const Dsv41Launch *l) {
    const uint8_t pos = l->layer >= 40 ? B_DPOS : B_POS;
    uint8_t rd[4] = {0}, wr[2] = {0};
    uint32_t nr = 2, nw = 2;
    rd[1] = B_COUNTERS;
    switch (l->wt) {
    case W_WQKV_A: rd[0] = B_XQ; nr = 1; wr[0] = B_QKV_A; nw = 1; break;
    case W_WQ_B:   rd[0] = B_QR_X; rd[2] = pos; rd[3] = B_ROT; nr = 4; wr[0] = B_Q_B; wr[1] = B_Q8; break;
    case W_WO_A:   rd[0] = B_WO_A_X; wr[0] = B_WO_A_OUT; wr[1] = B_WO_B_X; break;
    case W_WO_B:
        if (l->lamport_slot >= PL_LAMPORT_SLOTS) return 0;
        rd[0] = B_WO_B_X; wr[0] = B_PARTIAL; wr[1] = (uint8_t)(B_INBOX0 + l->lamport_slot); break;
    default: return 0;
    }
    if (l->n_rd != nr || l->n_wr != nw) return 0;
    for (uint32_t j = 0; j < nr; ++j) if (l->rd[j] != rd[j]) return 0;
    for (uint32_t j = 0; j < nw; ++j) if (l->wr[j] != wr[j]) return 0;
    return l->wl == l->layer && l->wt2 == W_NONE && l->zrd == 0 && l->epi_zero == (l->wt != W_WQKV_A) &&
           (l->wt == W_WO_B || l->lamport_slot == 0xFFFF);
}

int dsv41_plan_check(const Dsv41Plan *p, const Dsv41Arena *a, const char **why) {
    enum { UNSET, ZEROED, DATA };
    uint8_t st[B_COUNT];
    for (int i = 0; i < B_COUNT; ++i)
        st[i] = is_external(i) ? DATA : p->zero_at_init[i] ? ZEROED : UNSET;
    if (p->n && p->n<=PL_MAX_LAUNCH && p->l[p->n-1].kernel==K_DKV) st[B_DDEST]=DATA;
    int last_push_slot = -1;
    if (p->n > PL_MAX_LAUNCH) { *why = "launch count above PL_MAX_LAUNCH"; return 1; }
    for (uint32_t i = 0; i < p->n; ++i) {
        const Dsv41Launch *l = &p->l[i];
        if (l->kernel == K_SEED_HEAD &&
            (!(p->flags & PL_SEED_HEAD) || l->M <= 16 || l->grid_wgs != 2020 ||
             i+1 >= p->n || p->l[i+1].kernel != K_TOP_EXCHANGE || p->l[i+1].epi != 1 ||
             p->l[i+1].M != l->M || p->l[p->n-1].kernel == K_CONFIDENCE)) {
            *why = "compact head requires a seed exchange"; return (int)i + 1;
        }
        if (l->kernel == K_TOP_EXCHANGE && l->epi &&
            (l->epi != 1 || l->round || !i || p->l[i-1].kernel != K_SEED_HEAD)) {
            *why = "compact exchange requires a seed head"; return (int)i + 1;
        }
        if (l->kernel >= K_COUNT) { *why = "bad kernel id"; return (int)i + 1; }
        const Dsv41KernelInfo *k = &dsv41_kernels[l->kernel];
        if (l->M > (dsv41_launch_big(l) ? big_max_m(l) : k->max_m) || (l->kernel == K_ADVANCE && l->grid_wgs > 192)) {
            *why = "M above the kernel limit"; return (int)i + 1;
        }
        if (l->kernel == K_MOE_DN && l->epi == 3 && l->M > PL_MAX_M) {   /* push_M is 1..96 */
            *why = "MoE DN push above its rows"; return (int)i + 1;
        }
        if (l->M > PL_MAX_M && (p->flags & PL_SEED_HEAD) && !(p->flags & PL_MID_PREFILL)) {
            *why = "big step with the seed head"; return (int)i + 1;
        }
        if (a && l->M > a->max_m) { *why = "M above the arena capacity"; return (int)i + 1; }
        if (l->n_rd > PL_MAX_RW || l->n_wr > PL_MAX_RW) { *why = "bad buffer count"; return (int)i + 1; }
        if (l->lamport_slot != 0xFFFF && l->lamport_slot >= PL_LAMPORT_SLOTS) { *why = "bad Lamport slot"; return (int)i + 1; }
        if (l->kernel == K_AR_PUSH && l->lamport_slot >= PL_LAMPORT_SLOTS) { *why = "push without a slot"; return (int)i + 1; }
        const int c64 = dsv41_launch_c64(l);
        if (c64 >= 0 && (l->block != dsv41_c64_blobs[c64].block || l->lds != dsv41_c64_blobs[c64].lds)) {
            *why = "c64 block or LDS differs from blob"; return (int)i + 1;
        }
        if (l->kernel == K_INDEX_H32 && l->epi && (c64 < 0 || l->cluster > 1 || l->round)) {
            *why = "index_h32 c64 launch disabled, or its variant, cluster or round"; return (int)i + 1;
        }
        if (c64 == C64_HEAD || c64 == C64_BASE) {
            if (l->grid_wgs != (c64 == C64_HEAD ? dsv41_head_wgs(l->M) : dsv41_base_wgs(l->M))) { *why = "c64 head grid"; return (int)i + 1; }
        }
        if (l->kernel == K_SELECT2) {
            const int root = l->round == 1, reuse = l->layer > 20, keep = l->layer == 20;
            const Dsv41Launch *o = root ? (i ? l - 1 : 0) : (i + 1 < p->n ? l + 1 : 0);   /* the other half */
            if (!g_c64) { *why = "select2 launch with the switch off"; return (int)i + 1; }
            if (l->round > 1 || !dsv41_layer_indexes(l->layer) || l->cluster > 1 || !l->grid_wgs || l->epi_zero || l->lamport_slot != 0xFFFF ||
                l->acc != !root || l->zrd != root || l->grid_wgs > dsv41_select2_tasks(l->M) * (root ? 1u : 64u)) {
                *why = "select2 layer, grid, cluster or zero flags"; return (int)i + 1;
            }
            if (!o || o->kernel != K_SELECT2 || o->round != !root || o->layer != l->layer || o->M != l->M) {
                *why = "select2 filter and root must be a pair"; return (int)i + 1;
            }
            if (root ? (l->n_rd != 3 + reuse || l->rd[0] != B_SEL_SYNC || l->rd[1] != B_SEL_PAIRS || l->rd[2] != B_IDX_SCORE || (reuse && l->rd[3] != B_IDX_CAND) ||
                        l->n_wr != 1 + keep || l->wr[0] != B_TOPK || (keep && l->wr[1] != B_IDX_CAND))
                     : (l->n_rd != 1 || l->rd[0] != B_IDX_SCORE || l->n_wr != 2 || l->wr[0] != B_SEL_SYNC || l->wr[1] != B_SEL_PAIRS)) {
                *why = "select2 buffers"; return (int)i + 1;
            }
            if (a && (a->size[B_SEL_SYNC] < dsv41_select2_tasks(a->max_m) * PL_SEL2_SYNC_TASK || a->size[B_SEL_PAIRS] < dsv41_select2_tasks(a->max_m) * PL_SEL2_PAIR_TASK)) {
                *why = "select2 buffers not in the arena"; return (int)i + 1;
            }
        } else for (int j = 0; j < l->n_rd + l->n_wr; ++j) {
            const int b = j < l->n_rd ? l->rd[j] : l->wr[j - l->n_rd];
            if (b == B_SEL_SYNC || b == B_SEL_PAIRS) { *why = "select2 buffer used by another kernel"; return (int)i + 1; }
        }
        if (l->kernel == K_MOE_MONO) {
            if (!dsv41_moe_mono_runs(l->M, l->layer, p->flags)) { *why = "moe_mono disabled, or a row count, layer or flags it was not checked for"; return (int)i + 1; }
            if (l->block != PL_MOE_MONO_BLOCK || l->lds != PL_MOE_MONO_LDS || l->grid_wgs != PL_MOE_MONO_WGS || l->cluster > 1) { *why = "moe_mono block, LDS, grid or cluster differs from blob"; return (int)i + 1; }
            if (l->lamport_slot >= PL_LAMPORT_SLOTS || !l->acc || !l->epi_zero || l->zrd || l->epi || l->g_flags) { *why = "moe_mono slot or zero flags"; return (int)i + 1; }
            if (l->wl != l->layer || l->wt != W_ROUTER || l->wt2 != W_MOE_GU || l->n_rd != 2 || l->rd[0] != B_XN || l->rd[1] != B_XQ || l->n_wr != 7 ||
                l->wr[0] != B_MOE_SYNC || l->wr[1] != B_ROUTER_PART || l->wr[2] != B_TOPK_IDS || l->wr[3] != B_TOPK_W || l->wr[4] != B_MOE_ACT ||
                l->wr[5] != B_INBOX0 + l->lamport_slot || l->wr[6] != B_LAMPORT_ERR) { *why = "moe_mono weights or buffers"; return (int)i + 1; }
            if (a && (a->size[B_MOE_SYNC] < PL_MOE_MONO_SYNC || a->off[B_LAMPORT_ERR] != a->off[B_MOE_SYNC] + 4ull * PL_MOE_MONO_ERR)) { *why = "moe_mono sync block or error word not in the arena"; return (int)i + 1; }
        } else for (int j = 0; j < l->n_rd + l->n_wr; ++j)
            if ((j < l->n_rd ? l->rd[j] : l->wr[j - l->n_rd]) == B_MOE_SYNC) { *why = "moe_mono sync block used by another kernel"; return (int)i + 1; }
        if (l->kernel == K_MOE_GU || l->kernel == K_MOE_DN || l->kernel == K_MOE_GU_SH || l->kernel == K_MOE_DN_SH) {
            /* early-exit grids must cover every task the router can emit (+ the shared tasks), and the arena must hold them */
            const int sh = l->kernel == K_MOE_GU_SH || l->kernel == K_MOE_DN_SH;
            const uint32_t t=l->layer>=40?draft_tasks(l->M):dsv41_moe_tasks_bound(l->M);
            const uint32_t sh_t = sh ? dsv41_shared_tasks(l->M) : 0u;
            const uint32_t tt = t + sh_t;
            const int big_gu = l->kernel == K_MOE_GU && dsv41_launch_big(l);
            const int big_dn = l->kernel == K_MOE_DN && dsv41_launch_big(l);
            const int bn96_gu = dsv41_launch_gu_bn96(l), mid_gu = dsv41_launch_gu_mid(l);
            if (l->kernel == K_MOE_GU && c64 < 0 &&
                (l->block != (big_gu ? PL_GU_BIG_BLOCK : dsv41_kernels[K_MOE_GU].block) ||
                 l->lds != (big_gu ? PL_GU_BIG_LDS : dsv41_kernels[K_MOE_GU].lds))) {
                *why = "MoE GU block or LDS differs from blob"; return (int)i + 1;
            }
            if (l->kernel == K_MOE_GU_SH &&
                (l->block != (bn96_gu ? PL_GU_BN96_BLOCK : mid_gu ? PL_GU_MID_BLOCK : dsv41_kernels[K_MOE_GU_SH].block) ||
                 l->lds != (bn96_gu ? PL_GU_BN96_LDS : mid_gu ? PL_GU_MID_LDS : dsv41_kernels[K_MOE_GU_SH].lds))) {
                *why = "MoE GU SH block or LDS differs from blob"; return (int)i + 1;
            }
            if (l->kernel == K_MOE_DN &&
                ((c64 < 0 && (l->block != (big_dn ? PL_DN_BIG_BLOCK : dsv41_kernels[K_MOE_DN].block) ||
                              l->lds != (big_dn ? PL_DN_BIG_LDS : dsv41_kernels[K_MOE_DN].lds))) ||
                 (big_dn && l->epi != 0))) {
                *why = "MoE DN block, LDS or epi differs from blob"; return (int)i + 1;
            }
            if (l->kernel == K_MOE_DN_SH &&
                (l->block != dsv41_kernels[K_MOE_DN_SH].block ||
                 l->lds != dsv41_kernels[K_MOE_DN_SH].lds)) {
                *why = "MoE DN SH block or LDS differs from blob"; return (int)i + 1;
            }
            const uint32_t want_wgs = bn96_gu || mid_gu ? (sh_t * 18u + t * 6u) :
                tt * (big_gu ? 3u : big_dn ? 10u : (l->kernel == K_MOE_GU || l->kernel == K_MOE_GU_SH ? 18u : 80u));
            if (l->grid_wgs != want_wgs) { *why = "MoE grid does not match the task bound"; return (int)i + 1; }
            if (a && t > a->max_tasks) { *why = "MoE tasks above the arena capacity"; return (int)i + 1; }
        }
        if (l->kernel == K_GEMM_M6 && g_gemm_big2d && dsv41_launch_big(l)) {
            if ((l->g_n % 128u) != 0u) { *why = "gemm_big2d requires N % 128 == 0"; return (int)i + 1; }
            if (l->wt == W_ENG_WKV && (l->g_ks != 1 || l->epi != 0)) { *why = "gemm_big2d bf16 requires ks=1 and no epi"; return (int)i + 1; }
            if (l->block != PL_GEMM_BIG2D_BLOCK || l->lds != PL_GEMM_BIG2D_LDS) { *why = "gemm_big2d block or LDS differs from blob"; return (int)i + 1; }
            if (l->grid_wgs != (l->g_g * (l->g_n / 128u)) * l->g_ks * cdiv(l->M, 64u)) { *why = "gemm_big2d grid mismatch"; return (int)i + 1; }
        }
        if (l->kernel == K_GEMM_M1 && g_gemm_m16_inreg) {
            if (l->wt == W_ENG_WKV && (l->g_ks != 1u || l->epi != 0u)) { *why = "gemm_m16_inreg bf16 requires ks=1 and no epi"; return (int)i + 1; }
            if (l->epi != 0u && l->g_ks != 1u) { *why = "gemm_m16_inreg fused epi requires ks=1"; return (int)i + 1; }
        }
        if (l->kernel == K_GEMM_M32) {
            const int bit = l->wt == W_WQ_B ? 1 : l->wt == W_WO_A ? 2 : l->wt == W_WO_B ? 4 : 0;
            if (!(g_gemm_m32 & bit) || l->M <= g_gemm_mid_min || l->M > PL_MAX_M) { *why = "gemm_m32 unexpected M, weight or disabled"; return (int)i + 1; }
            if ((l->g_n % 64u) != 0u || l->g_ks != 1u || l->epi == 0u) { *why = "gemm_m32 requires N % 64 == 0, ks=1, fused epi"; return (int)i + 1; }
            if (l->block != PL_GEMM_M32_BLOCK || l->lds != PL_GEMM_M32_LDS) { *why = "gemm_m32 block or LDS differs from blob"; return (int)i + 1; }
            if (l->grid_wgs != (l->g_g * (l->g_n / 64u)) * cdiv(l->M, 32u)) { *why = "gemm_m32 grid mismatch"; return (int)i + 1; }
        }
        if (l->kernel == K_GEMM_K8 || l->kernel == K_GEMM_K16) {
            const int k16 = l->kernel == K_GEMM_K16, bit = k8_bit(l->wt);
            if (!(g_gemm_k8 & bit) || l->M > 16u || k16 != ((bit & (8 | 16)) != 0)) { *why = "gemm_k8 unexpected M, weight or disabled"; return (int)i + 1; }
            if ((l->g_n % 32u) != 0u || l->g_ks != 1u) { *why = "gemm_k8 requires N % 32 == 0 and ks=1"; return (int)i + 1; }
            if (k16 && l->epi != 0u && l->epi != 1u) { *why = "gemm_k16 allows only EPI_NONE / EPI_PUSH"; return (int)i + 1; }
            if (!k16 && l->epi == 0u) { *why = "gemm_k8 (16x32) is selected only for fused-epilogue weights"; return (int)i + 1; }
            if (l->block != PL_GEMM_K8_BLOCK || l->lds != (k16 ? PL_GEMM_K16_LDS : PL_GEMM_K8_LDS)) { *why = "gemm_k8 block or LDS differs from blob"; return (int)i + 1; }
            if (l->grid_wgs != l->g_g * l->g_n / (k16 ? 16u : 32u)) { *why = "gemm_k8 grid mismatch"; return (int)i + 1; }
        }
        if (dsv41_kernel_is_tdm(l->kernel)) {
            const Dsv41GemmTdm *t = &dsv41_gemm_tdm[l->kernel - K_GEMM_TDM0];
            const int slot = ws_n32k4_slot(t->wt);
            if (slot < 0 || !((g_gemm_tdm >> slot) & 1) || l->wt != t->wt || l->M < t->min_m || l->M > t->max_m) { *why = "gemm_tdm unexpected M, weight or disabled"; return (int)i + 1; }
            if (l->g_n != tdm_n(t->wt) || l->g_g != (t->wt == W_WO_A ? WOA_G : 1u) || l->g_ks != 1u || l->g_flags || l->acc) { *why = "gemm_tdm shape, ks or layout flags"; return (int)i + 1; }
            if (l->g_kp != (t->wt == W_WQKV_A ? DIM : t->wt == W_WQ_B ? QLORA : t->wt == W_WO_A ? WOA_K : WOB_K)) { *why = "gemm_tdm shape, ks or layout flags"; return (int)i + 1; }
            if (l->epi != tdm_epi(t->wt)) { *why = "gemm_tdm epilogue differs from its weight"; return (int)i + 1; }
            if (l->block != t->block || l->lds != t->lds || l->cluster != (t->cluster > 1 ? t->cluster : 0)) { *why = "gemm_tdm block, LDS or cluster differs from the table"; return (int)i + 1; }
            if (!tdm_io_ok(l)) { *why = "gemm_tdm buffers, weight layer, slot or zero flags"; return (int)i + 1; }
            if (l->grid_wgs != tdm_grid(t, l->g_g, l->g_n, l->M)) { *why = "gemm_tdm grid mismatch"; return (int)i + 1; }
        }
        if (l->kernel == K_GEMM_TDM5) {
            if (!tdm5_runs(l->wt, l->M)) { *why = "gemm_tdm5 unexpected M, weight or disabled"; return (int)i + 1; }
            if (l->g_n != tdm_n(l->wt) || l->g_g != (l->wt == W_WO_A ? WOA_G : 1u) ||
                l->g_kp != (l->wt == W_WQKV_A ? DIM : WOA_K) || l->g_ks != 1u || l->g_flags || l->acc || l->cluster) {
                *why = "gemm_tdm5 shape, ks, cluster or layout flags"; return (int)i + 1;
            }
            if (l->epi != (l->wt == W_WO_A ? 2u : 0u)) { *why = "gemm_tdm5 epilogue differs from its weight"; return (int)i + 1; }
            if (l->block != PL_GEMM_TDM5_BLOCK || l->lds != PL_GEMM_TDM5_LDS) { *why = "gemm_tdm5 block or LDS differs from blob"; return (int)i + 1; }
            if (!tdm_io_ok(l)) { *why = "gemm_tdm5 buffers, weight layer, slot or zero flags"; return (int)i + 1; }
            if (l->grid_wgs != (l->g_g * (l->g_n / 32u)) * cdiv(l->M, 32u)) { *why = "gemm_tdm5 grid mismatch"; return (int)i + 1; }
        }
        if (l->kernel == K_GEMM_C8) {
            const int woa = l->wt == W_WO_A;
            const uint32_t tiles = l->g_g * (l->g_n / 32u);
            if (!c8_shape(l->wt, l->M, l->g_g, l->g_n, l->g_kp, l->epi)) { *why = "gemm_c8 unexpected M, weight, shape, epilogue or disabled"; return (int)i + 1; }
            if (l->g_ks != 1u || l->g_flags || l->acc || l->zrd || l->lamport_slot != 0xFFFF) { *why = "gemm_c8 allows no K slices, layout flags, accumulation or push"; return (int)i + 1; }
            if (l->cluster != PL_GEMM_C8_CLUSTER) { *why = "gemm_c8 needs 8-workgroup clusters"; return (int)i + 1; }
            if (l->block != PL_GEMM_C8_BLOCK || l->lds != PL_GEMM_C8_LDS) { *why = "gemm_c8 block or LDS differs from blob"; return (int)i + 1; }
            if (l->grid_wgs != tiles * PL_GEMM_C8_CLUSTER) { *why = "gemm_c8 grid mismatch"; return (int)i + 1; }
            if (l->n_rd != 1 || l->n_wr != (woa ? 3 : 2) || l->wr[l->n_wr - 1] != B_GEMM_PART) { *why = "gemm_c8 must declare its partial buffer"; return (int)i + 1; }
            if (a && a->size[B_GEMM_PART] < (uint64_t)tiles * PL_GEMM_C8_PART) { *why = "gemm_c8 partial buffer too small"; return (int)i + 1; }
        } else {
            if (dsv41_launch_tg4c(l) && (l->cluster != 10 || l->block != 256 || l->grid_wgs != 10u*((l->M+3)/4))) {
                *why = "seam tg4c requires ten 256-thread workgroups per four tokens"; return (int)i + 1;
            }
            if (dsv41_launch_seam_wide(l) && (l->cluster || l->block != 256 || l->grid_wgs != 10u*dsv41_seam_groups(l->M) ||
                l->n_wr != 7 || (l->wt != W_HC_ATTN && l->wt != W_HC_FFN))) {
                *why = "seam wide needs the tg8 or tg16 grid and full mixes"; return (int)i + 1;
            }
            if (l->cluster > 1 && !dsv41_kernel_has_tg1(l->kernel) && !dsv41_kernel_is_tdm(l->kernel) && !dsv41_kernel_is_c512(l->kernel) && !dsv41_kernel_is_engram_bigm(l->kernel) && l->kernel != K_GEMM_WOB_128X160 && !dsv41_kernel_is_c64_gemm(l->kernel)) { *why = "cluster packet for a kernel without a cluster build"; return (int)i + 1; }
            for (int j = 0; j < l->n_rd + l->n_wr; ++j)
                if ((j < l->n_rd ? l->rd[j] : l->wr[j - l->n_rd]) == B_GEMM_PART) { *why = "gemm_c8 partial buffer used by another kernel"; return (int)i + 1; }
        }
        if (dsv41_kernel_is_c512(l->kernel)) {
            const int slot = l->kernel - K_GEMM_C512_0;
            const C512Cfg *g = &C512_CFG[slot];
            if (c512_pick(l->wt, l->M, p->flags) != slot) { *why = "gemm_c512 unexpected M, weight, variant or disabled"; return (int)i + 1; }
            const uint32_t want_g  = l->wt == W_WO_A ? WOA_G : 1u;
            const uint32_t want_n  = l->wt == W_WO_A ? WOA_N : l->wt == W_WQKV_A ? QKV_A : l->wt == W_SH_GU ? (2u * SH_N) : l->wt == W_WQ_B ? QB_N : DIM;
            const uint32_t want_kp = l->wt == W_WO_A ? WOA_K : l->wt == W_WQ_B ? QLORA : l->wt == W_WO_B ? WOB_K : DIM;
            const uint8_t  want_ep = l->wt == W_WO_A ? 2u : l->wt == W_WQ_B ? 3u : l->wt == W_WO_B ? 1u : 0u;
            if (l->g_g != want_g || l->g_n != want_n || l->g_kp != want_kp || l->g_ks != 1u || l->g_flags || l->acc || l->zrd) {
                *why = "gemm_c512 shape, ks, accumulation or layout flags"; return (int)i + 1;
            }
            if (l->epi != want_ep || (l->wt == W_WO_B ? l->lamport_slot >= PL_LAMPORT_SLOTS : l->lamport_slot != 0xFFFF)) {
                *why = "gemm_c512 epilogue or lamport slot"; return (int)i + 1;
            }
            if (l->block != PL_GEMM_C512_BLOCK || l->lds != g->lds || l->cluster != g->cm * g->cn) {
                *why = "gemm_c512 block, LDS or cluster differs from blob"; return (int)i + 1;
            }
            if (l->grid_wgs != c512_grid(slot, l->g_g, l->g_n, l->M)) {
                *why = "gemm_c512 grid mismatch"; return (int)i + 1;
            }
        }
        if (dsv41_kernel_is_c64_gemm(l->kernel) && (!dsv41_c64_gemm_ok(l) || (l->epi && !(p->flags & PL_FUSE_EPI)))) {
            *why = "gemm_c64 disabled, or weight, M, shape, epilogue, block, LDS, cluster or grid differs from blob"; return (int)i + 1;
        }
        if (dsv41_kernel_is_engram_bigm(l->kernel)) {
            if (engram_bigm_pick(l->M) != l->kernel) { *why = "engram_bigm unexpected M, variant or disabled"; return (int)i + 1; }
            if (l->wt != W_ENG_WKV || l->g_g != 1u || l->g_n != PL_ENG_BIGM_N || l->g_kp != PL_ENG_BIGM_KP ||
                l->g_ks != 1u || l->g_flags || l->acc || l->zrd || l->epi != 0u || l->lamport_slot != 0xFFFF) {
                *why = "engram_bigm shape, ks, epilogue or flags"; return (int)i + 1;
            }
            const uint32_t want_lds = l->kernel == K_GEMM_ENG_128 ? PL_ENG_BIGM_LDS_128 : PL_ENG_BIGM_LDS_256;
            const uint32_t want_cl  = engram_bigm_cluster(l->kernel, l->M);
            if (l->block != PL_ENG_BIGM_BLOCK || l->lds != want_lds || l->cluster != want_cl ||
                l->grid_wgs != PL_ENG_BIGM_N_CLUST * want_cl) {
                *why = "engram_bigm block, LDS, cluster or grid differs from blob"; return (int)i + 1;
            }
        }
        if (l->kernel == K_GEMM_WOB_128X160) {
            if (!wob_128x160_runs(l->M, p->flags)) { *why = "wob_128x160 unexpected M, flags or disabled"; return (int)i + 1; }
            if (l->wt != W_WO_B || l->g_g != 1u || l->g_n != DIM || l->g_kp != WOB_K ||
                l->g_ks != 1u || l->g_flags || l->acc || l->zrd || l->epi != 1u || l->lamport_slot >= PL_LAMPORT_SLOTS) {
                *why = "wob_128x160 shape, ks, epilogue or slot"; return (int)i + 1;
            }
            if (l->block != PL_WOB_128X160_BLOCK || l->lds != PL_WOB_128X160_LDS ||
                l->cluster != PL_WOB_128X160_CLUSTER || l->grid_wgs != PL_WOB_128X160_WGS) {
                *why = "wob_128x160 block, LDS, cluster or grid differs from blob"; return (int)i + 1;
            }
        }
        if (l->kernel == K_WQB_IN) {
            if (!g_wqb_in || l->M > PL_WQB_IN_MAX_M) { *why = "wqb_in disabled or M above 16"; return (int)i + 1; }
            if (l->block != PL_WQB_IN_BLOCK || l->lds != PL_WQB_IN_LDS || l->grid_wgs != QB_N / 32u) { *why = "wqb_in block, LDS or grid differs from blob"; return (int)i + 1; }
            if (l->wt != W_WQ_B || l->wt2 != W_QKV_NORMS || l->n_rd != 4 || l->rd[0] != B_QKV_F || l->wr[0] != B_Q8 ||
                l->n_wr != (dsv41_layer_indexes(l->layer) ? 4 : 3) || (l->n_wr == 4 && l->wr[3] != B_QR_X)) { *why = "wqb_in weights or buffers"; return (int)i + 1; }
            uint32_t j = i;
            while (j && p->l[j-1].wr[0] != B_QKV_F) --j;
            if (p->zero_at_init[B_QKV_F] || !j || (p->l[j-1].kernel != K_GEMM_K16 && p->l[j-1].kernel != K_GEMM_C8) || p->l[j-1].wt != W_WQKV_A ||
                p->l[j-1].layer != l->layer || p->l[j-1].M != l->M) { *why = "wqb_in input is not this layer's one-slice W_WQKV_A output"; return (int)i + 1; }
        }
        if (l->kernel == K_GEMM_K4) {
            if (!k4_runs(l->wt, l->M)) { *why = "gemm_k4 unexpected M, weight or disabled"; return (int)i + 1; }
            if ((l->g_n % 32u) != 0u || l->g_ks != 1u) { *why = "gemm_k4 requires N % 32 == 0 and ks=1"; return (int)i + 1; }
            if ((l->wt == W_WO_A || l->wt == W_WO_B || l->wt == W_WQ_B) && l->epi == 0u) { *why = "gemm_k4 WO_A/WO_B/WQ_B requires fused epi"; return (int)i + 1; }
            if ((l->wt == W_WQKV_A || l->wt == W_COMP || l->wt == W_SH_GU || l->wt == W_SH_DN) && l->epi != 0u) { *why = "gemm_k4 WQKV_A/W_COMP/W_SH_GU/W_SH_DN requires epi=0"; return (int)i + 1; }
            if (l->block != PL_GEMM_K4_BLOCK || l->lds != PL_GEMM_K4_LDS) { *why = "gemm_k4 block or LDS differs from blob"; return (int)i + 1; }
            if (l->grid_wgs != (l->g_g * (l->g_n / 32u)) * cdiv(l->M, 32u)) { *why = "gemm_k4 grid mismatch"; return (int)i + 1; }
        }
        if (l->kernel == K_ROUTER && c64 >= 0) {
            if (l->grid_wgs != cdiv(l->M, 16u) * (l->layer >= 40 ? 128u / 16u : E_ROUTED / 48u)) { *why = "c64 router grid"; return (int)i + 1; }
        } else if (l->kernel == K_ROUTER && (g_router_v3 || g_router_big_v2) && dsv41_launch_big(l)) {
            const uint32_t E = l->layer >= 40 ? 128u : E_ROUTED;
            const uint32_t want_lds = g_router_v3 ? router_v3_lds(l) : PL_ROUTER_BIG_V2_LDS;
            if (l->block != 256u || l->lds != want_lds || l->grid_wgs != cdiv(l->M, 32u) * (E / 32u)) {
                *why = "router_big v2/v3 block, LDS or grid differs from blob"; return (int)i + 1;
            }
        }
        if ((l->kernel == K_ROUTER || l->kernel == K_ROUTER_M16) && g_router_fast && !dsv41_launch_big(l) && c64 < 0) {
            const uint32_t E = l->layer >= 40 ? 128u : E_ROUTED;
            const uint32_t want_lds = router_fast_lds(l);
            if (l->block != 256u || l->lds != want_lds || l->grid_wgs != cdiv(l->M, 16u) * (E / 16u)) {
                *why = "router_fast block, LDS or grid differs from blob"; return (int)i + 1;
            }
        }
        if (l->lds > 320u * 1024u) { *why = "LDS above 320 KB"; return (int)i + 1; }
        for (int r = 0; r < l->n_rd; ++r) {
            const int b = l->rd[r];
            if (b <= B_NONE || b >= B_COUNT) { *why = "bad buffer id"; return (int)i + 1; }
            if (st[b] != DATA) { *why = "read before write"; return (int)i + 1; }
            if (!is_external(b) && a && !a->size[b]) { *why = "buffer not in arena"; return (int)i + 1; }
            for (int w = 0; w < l->n_wr; ++w)
                if (l->wr[w] == b && !is_pool(b) && !is_inbox(b)) { *why = "read and write of one buffer"; return (int)i + 1; }
        }
        for (int w = 0; w < l->n_wr; ++w) {
            const int b = l->wr[w];
            if (b <= B_NONE || b >= B_COUNT || is_input(b)) { *why = "bad write target"; return (int)i + 1; }
            if (!is_external(b) && a && !a->size[b]) { *why = "buffer not in arena"; return (int)i + 1; }
            if (w == 0 && l->acc && st[b] != ZEROED) { *why = "accumulate into a buffer that is not zero"; return (int)i + 1; }
        }
        if (is_pusher(l)) {
            if (l->lamport_slot == last_push_slot) { *why = "Lamport slot reused by consecutive all-reduces"; return (int)i + 1; }
            if (st[B_INBOX0 + l->lamport_slot] == DATA) { *why = "push into a slot not yet consumed"; return (int)i + 1; }
            last_push_slot = l->lamport_slot;
        }
        if ((l->kernel == K_HC_SEAM || l->kernel == K_HC_POST || l->kernel == K_ENGRAM_PREP) && !is_consumer(l)) {
            *why = "all-reduce consumer without a slot"; return (int)i + 1;
        }
        if (is_consumer(l) && (l->lamport_slot >= PL_LAMPORT_SLOTS || l->rd[0] != B_INBOX0 + l->lamport_slot)) {
            *why = "seam does not read its inbox slot"; return (int)i + 1;
        }
        for (int r = 0; r < l->n_rd; ++r)
            if (l->zrd & (1u << r)) st[l->rd[r]] = ZEROED;
        for (int w = 0; w < l->n_wr; ++w) {
            const int b = l->wr[w];
            st[b] = l->kernel == K_ZERO ? ZEROED : DATA;
        }
        if (l->epi_zero) st[l->wr[0]] = p->zero_at_init[l->wr[0]] || l->acc ? ZEROED : st[l->wr[0]];
        /* the seam re-arms the inbox slot it read: empty again */
        if (is_consumer(l)) st[B_INBOX0 + l->lamport_slot] = UNSET;
    }
    for (int b = 0; b < B_COUNT; ++b)
            if (p->zero_at_init[b] && st[b] != ZEROED) { *why = "accumulator not zero at step end"; return (int)p->n + 1; }
    for (int s = 0; s < PL_LAMPORT_SLOTS; ++s)
        if (st[B_INBOX0 + s] == DATA) { *why = "inbox slot pushed but never consumed"; return (int)p->n + 1; }
    return 0;
}

#include "append.inc"
