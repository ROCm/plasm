/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * DSv4.1 Flash step planner (E3). See dsv41_step_plan.h. Freestanding C.
 */
#include "dsv41_step_plan.h"
#include "dsv41_ws_n32k4.h"
#include "dsv41_rows.h"   /* DSV41_DRAFT_MAX, DSV41_DRAFT_VERIFY_M (phase 2 limits) */
#include "dsv41_consts.h" /* DSV41_SLIDING_WINDOW, DSV41_DSPARK_TARGET_L0 */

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
    [K_SELECT1]   = {PL_SEL1_BLOCK, PL_SEL1_LDS, 24, 4096, "k_dsv41_select1.bin"},   /* Dsv41Select1Args */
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
    [K_GEMM_DPROJ_WK]    = {PL_WIDEK_DPROJ_BLOCK, PL_WIDEK_DPROJ_LDS, 216, PL_WIDEK_DPROJ_MAX_M, "k_dsv41_gemm_mxfp8_wk_m64n128_c4x2.bin"},
    [K_GEMM_ENG_N224]    = {PL_WIDEK_ENG_BLOCK,   PL_WIDEK_ENG_LDS,   216, PL_WIDEK_ENG_MAX_M,   "k_dsv41_gemm_mxfp8_bigm_m128n224_b6.bin"},
    [K_GEMM_V3_K1_C1X1]  = {PL_V3_GEMM_BLOCK, PL_V3_K1_C1X1_LDS, 216, PL_V3_GEMM_MAX_M, "k_dsv41_gemm_mxfp8_v3_k1_m32n64_c1x1.bin"},
    [K_GEMM_V3_K1_WOA]   = {PL_V3_GEMM_BLOCK, PL_V3_K1_WOA_LDS,  216, PL_V3_GEMM_MAX_M, "k_dsv41_gemm_mxfp8_v3_k1_m32n64_c3x2_nb5.bin"},
    [K_GEMM_V3_K1_WOB]   = {PL_V3_GEMM_BLOCK, PL_V3_K1_WOB_LDS,  216, PL_V3_GEMM_MAX_M, "k_dsv41_gemm_mxfp8_v3_k1_m32n64_c3x2_nb3.bin"},
    [K_GEMM_V3_K1_WQB]   = {PL_V3_GEMM_BLOCK, PL_V3_K1_WQB_LDS,  216, PL_V3_WQB_MAX_M,  "k_dsv41_gemm_mxfp8_v3_k1_m64n128_c3x2.bin"},
    [K_GEMM_V3_SH_DN]    = {PL_V3_GEMM_BLOCK, PL_V3_SH_DN_LDS,   216, PL_V3_SH_MAX_M,   "k_dsv41_gemm_mxfp8_v3_m64n64_k128.bin"},
    [K_GEMM_V3_DPROJ]    = {PL_V3_GEMM_BLOCK, PL_V3_DPROJ_LDS,   216, PL_V3_K16_MAX_M,  "k_dsv41_gemm_mxfp8_v3_k16_m32n128.bin"},
    [K_GEMM_V3_ENG]      = {PL_V3_GEMM_BLOCK, PL_V3_ENG_LDS,     216, PL_V3_K16_MAX_M,  "k_dsv41_gemm_mxfp8_v3_k16_m64n128.bin"},
    [K_GEMM_V3_SH_GU]    = {PL_V3_GEMM_BLOCK, PL_V3_SH_GU_LDS,   216, PL_V3_SH_MAX_M,   "k_dsv41_gemm_mxfp8_v3_sh_gu_swiglu.bin"},
    [K_GEMM_V5_M64N64]   = {PL_V3_GEMM_BLOCK, PL_V5_GEMM_M64N64_LDS,  216, PL_V5_GEMM_MAX_M, "k_dsv41_gemm_mxfp8_v5_m64n64_c1x1_nb3_nt.bin"},
    [K_GEMM_V5_M64N128]  = {PL_V3_GEMM_BLOCK, PL_V5_GEMM_M64N128_LDS, 216, PL_V5_GEMM_MAX_M, "k_dsv41_gemm_mxfp8_v5_m64n128_c1x1_nb3_nt.bin"},
    [K_GEMM_V5_M32N64]   = {PL_V3_GEMM_BLOCK, PL_V5_GEMM_M32N64_LDS,  216, PL_V5_GEMM_MAX_M, "k_dsv41_gemm_mxfp8_v5_m32n64_k512_c1x1_nb3_nt.bin"},
    [K_GEMM_M1024_64]    = {PL_GEMM_M1024_BLOCK, PL_GEMM_M1024_LDS_64,  216, PL_GEMM_M1024_MAX_M, "k_dsv41_gemm_mxfp8_c512_m64n128_k128_nb4.bin"},
    [K_GEMM_M1024_128]   = {PL_GEMM_M1024_BLOCK, PL_GEMM_M1024_LDS_128, 216, PL_GEMM_M1024_MAX_M, "k_dsv41_gemm_mxfp8_c512_m128n128_k128_nb4.bin"},
    [K_ZERO]      = {256, 0, 0, 1u << 30, 0},
};

void dsv41_kernels_use_gu_sh_k4(void) {
    dsv41_kernels[K_MOE_GU_SH].block = 128;
    dsv41_kernels[K_MOE_GU_SH].lds = 12288;
    dsv41_kernels[K_MOE_GU_SH].blob = "k_dsv41_moe_gu_w4a8_sh_k4.bin";
}

static int g_c64_v3, g_c64_v4, g_c64_v5, g_router_v6_r2, g_router_v6f_r7, g_router_r6m17, g_seam_v6_pack, g_moe_gu_v6c_real, g_moe_gu_r32, g_moe_dn_v6c_lowm, g_moe_dn_v4r1;
static int g_router_s8, g_router_sort4;
void dsv41_kernels_use_c64_v3(int on) { g_c64_v3 = on != 0; }
int  dsv41_c64_v3_enabled(void) { return g_c64_v3; }
void dsv41_kernels_use_c64_v4(int on) { g_c64_v4 = on != 0; }
int  dsv41_c64_v4_enabled(void) { return g_c64_v4; }
void dsv41_kernels_use_c64_v5(int on) { g_c64_v5 = on != 0; }
int  dsv41_c64_v5_enabled(void) { return g_c64_v5; }
void dsv41_kernels_use_router_v6_r2(int on) { g_router_v6_r2 = on != 0; }
int  dsv41_router_v6_r2_enabled(void) { return g_router_v6_r2; }
void dsv41_kernels_use_router_v6f_r7(int on) { g_router_v6f_r7 = on != 0; }
int  dsv41_router_v6f_r7_enabled(void) { return g_router_v6f_r7; }
void dsv41_kernels_use_router_r6m17(int on) { g_router_r6m17 = on != 0; }
int  dsv41_router_r6m17_enabled(void) { return g_router_r6m17; }
void dsv41_kernels_use_router_s8(int on) { g_router_s8 = on != 0; }
int  dsv41_router_s8_enabled(void) { return g_router_s8; }
void dsv41_kernels_use_router_sort4(int on) { g_router_sort4 = on != 0; }
int  dsv41_router_sort4_enabled(void) { return g_router_sort4; }
void dsv41_kernels_use_seam_v6_pack(int on) { g_seam_v6_pack = on != 0; }
int  dsv41_seam_v6_pack_enabled(void) { return g_seam_v6_pack; }
void dsv41_kernels_use_moe_gu_v6c_real(int on) { g_moe_gu_v6c_real = on != 0; }
int  dsv41_moe_gu_v6c_real_enabled(void) { return g_moe_gu_v6c_real; }
void dsv41_kernels_use_moe_gu_r32(int on) { g_moe_gu_r32 = on != 0; }
int  dsv41_moe_gu_r32_enabled(void) { return g_moe_gu_r32; }
void dsv41_kernels_use_moe_dn_v6c_lowm(int on) { g_moe_dn_v6c_lowm = on != 0; }
int  dsv41_moe_dn_v6c_lowm_enabled(void) { return g_moe_dn_v6c_lowm; }
void dsv41_kernels_use_moe_dn_v4r1(int on) { g_moe_dn_v4r1 = on != 0; }
int  dsv41_moe_dn_v4r1_enabled(void) { return g_moe_dn_v4r1; }
_Static_assert(SH_N == 576u && (SH_N % 192u) == 0u && (SH_KP / 32u) == 20u, "v4 MoE GU n32 / DN b128 shape guards");
static int g_gu_big, g_dn_big, g_gu_bn96, g_gu_mid, g_gu_sh2;
void dsv41_kernels_use_gu_big(int on) { g_gu_big = on != 0; }
static int g_gu_run;
int dsv41_kernels_use_gu_run(int mode) { if (mode < 0 || mode > 2) return -1; g_gu_run = mode; return 0; }
int dsv41_gu_run_mode(void) { return g_gu_run; }
uint32_t dsv41_gu_big_lds(void) { return g_c64_v3 ? PL_V3_GU_LDS : g_gu_run == 2 ? PL_GU_RUN2_LDS : g_gu_run == 1 ? PL_GU_RUN1_LDS : PL_GU_BIG_LDS; }
uint32_t dsv41_gu_big_wgs(void) { return (g_c64_v3 || g_gu_run) ? 6u : 3u; }
void dsv41_kernels_use_dn_big(int on) { g_dn_big = on != 0; }
static int g_dn_run;
int dsv41_kernels_use_dn_run(int mode) { if (mode < 0 || mode > 2) return -1; g_dn_run = mode; return 0; }
int dsv41_dn_run_mode(void) { return g_dn_run; }
int dsv41_dn_run_enabled(void) { return g_dn_run != 0; }
uint32_t dsv41_dn_big_lds(void) { return (g_moe_dn_v4r1 && g_c64_v4) ? PL_V4R1_DN_LDS : g_c64_v4 ? PL_V4_DN_LDS : g_c64_v3 ? PL_V3_DN_LDS : PL_DN_BIG_LDS; }
void dsv41_kernels_use_gu_bn96(int on) { g_gu_bn96 = on != 0; }
int  dsv41_gu_bn96_enabled(void) { return g_gu_bn96; }
int  dsv41_launch_gu_bn96(const Dsv41Launch *l) {
    return g_gu_bn96 && l->kernel == K_MOE_GU_SH && l->M <= PL_GU_BN96_MAX_M;
}
void dsv41_kernels_use_gu_mid(int on) { g_gu_mid = on != 0; }
int  dsv41_gu_mid_enabled(void) { return g_gu_mid; }
int  dsv41_launch_gu_mid(const Dsv41Launch *l) {
    return !g_gu_sh2 && g_gu_mid && l->kernel == K_MOE_GU_SH && l->M >= PL_GU_MID_MIN_M && l->M <= PL_MAX_M;
}
void dsv41_kernels_use_gu_sh2(int on) { g_gu_sh2 = on != 0; }
int  dsv41_gu_sh2_enabled(void) { return g_gu_sh2; }
int  dsv41_launch_gu_sh2_v5(const Dsv41Launch *l) {
    return g_gu_sh2 && l->kernel == K_MOE_GU_SH && l->M >= PL_GU_SH2_MIN_M && l->M <= PL_GU_SH2_SPLIT_M;
}
int  dsv41_launch_gu_sh2_w15(const Dsv41Launch *l) {
    return g_gu_sh2 && l->kernel == K_MOE_GU_SH && l->M > PL_GU_SH2_SPLIT_M && l->M <= PL_GU_SH2_MAX_M;
}
static int g_select1;
static uint32_t g_select1_max = PL_SEL1_DEF_MAX_M;
void dsv41_kernels_use_select1(int on) { g_select1 = on != 0; }
void dsv41_kernels_set_select1_max(uint32_t max_m) {
    g_select1_max = max_m < 7u ? 7u : max_m > PL_SEL1_CAP_MAX_M ? PL_SEL1_CAP_MAX_M : max_m;
}
int      dsv41_select1_enabled(void) { return g_select1; }
static int g_select_w3_1024;
void dsv41_kernels_use_select_w3_1024(int on) { g_select_w3_1024 = on != 0; }
int  dsv41_select_w3_1024_enabled(void) { return g_select_w3_1024; }
static int g_select_mixed;
void dsv41_kernels_use_select_mixed(int on) { g_select_mixed = on != 0; }
int  dsv41_select_mixed(void) { return g_select1 && dsv41_c64_v4_enabled() && dsv41_select_w3_enabled() ? g_select_mixed : 0; }
static int g_select_w3_full;
void dsv41_kernels_use_select_w3_full(int on) { g_select_w3_full = on != 0; }
int  dsv41_select_w3_full_enabled(void) { return g_select_w3_full; }
static int g_draft_fuse_sh;
void dsv41_kernels_use_draft_fuse_sh(int on) { g_draft_fuse_sh = on != 0; }
int  dsv41_draft_fuse_sh_enabled(void) { return g_draft_fuse_sh; }
static int g_moe_dn_sh_m384;
void dsv41_kernels_use_moe_dn_sh_m384(int on) { g_moe_dn_sh_m384 = on != 0; }
int  dsv41_moe_dn_sh_m384_enabled(void) { return g_moe_dn_sh_m384; }
static int g_moe_gu_exit;
void dsv41_kernels_use_moe_gu_exit(int on) { g_moe_gu_exit = on != 0; }
int  dsv41_moe_gu_exit_enabled(void) { return g_moe_gu_exit; }
static int g_moe_gu_exit_all;
void dsv41_kernels_use_moe_gu_exit_all(int on) { g_moe_gu_exit_all = on != 0; }
int  dsv41_moe_gu_exit_all_enabled(void) { return g_moe_gu_exit_all; }
static int g_router_v6_store;
void dsv41_kernels_use_router_v6_store(int mode) { g_router_v6_store = (mode == 1 || mode == 2) ? mode : 0; }
int  dsv41_router_v6_store_mode(void) { return g_router_v6_store; }
int  dsv41_launch_moe_dn_sh_m384(const Dsv41Launch *l) {
    return g_moe_dn_sh_m384 && l && l->kernel == K_MOE_DN_SH && l->layer < PL_LAYERS &&
           l->M > PL_MAX_M && l->M <= PL_MOE_DN_SH_M384_MAX_M;
}
uint32_t dsv41_select1_max(void) {   /* above 384 rows only the W3 pair */
    return g_select_w3_1024 && g_select1 && dsv41_c64_v4_enabled() && dsv41_select_w3_enabled() ? PL_SEL1_W3_MAX_M : g_select1_max;
}
static uint32_t sel1_eff_rows(uint32_t m) {
    const uint32_t cap = dsv41_select1_max();
    return m && m < cap ? m : cap;
}
uint64_t dsv41_select1_sync_bytes(uint32_t arena_max_m) {
    return 2ull * sel1_eff_rows(arena_max_m) * PL_SEL1_SYNC_TASK;
}
uint64_t dsv41_select1_pairs_bytes(uint32_t arena_max_m) {
    return 2ull * sel1_eff_rows(arena_max_m) * PL_SEL1_PAIR_TASK;
}
uint32_t dsv41_select1_max_wgs(uint32_t arena_max_m) {
    return 2u * sel1_eff_rows(arena_max_m) * 64u;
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
static int g_gemm_c512, g_widek_draft, g_gemm_m1024;
void dsv41_kernels_use_widek_draft(int on) { g_widek_draft = on != 0; }
int  dsv41_widek_draft_enabled(void) { return g_widek_draft; }
void dsv41_kernels_use_gemm_m1024(int on) { g_gemm_m1024 = on != 0; }
int  dsv41_gemm_m1024_enabled(void) { return g_gemm_m1024; }
typedef struct { uint32_t mt, nt, cm, cn, lds; } C512Cfg;
static const C512Cfg C512_CFG[4] = {
    { 32u,  64u, 4u, 2u, PL_GEMM_C512_LDS_32},   /* K_GEMM_C512_0: m32n64_k256_c4x2   (cl=8) */
    { 64u, 128u, 4u, 2u, PL_GEMM_C512_LDS_64},   /* K_GEMM_C512_1: m64n128_k256_c4x2  (cl=8) */
    { 64u, 128u, 4u, 1u, PL_GEMM_C512_LDS_64},   /* K_GEMM_C512_2: m64n128_k256_c4x1  (cl=4) */
    {128u, 128u, 4u, 2u, PL_GEMM_C512_LDS_128},  /* K_GEMM_C512_3: m128n128_k256_c4x2 (cl=8) */
};
static int gemm_m1024_k128_pick(int wt, uint32_t M, uint32_t flags) {
    if (!g_gemm_m1024 || M < PL_GEMM_M1024_MIN_M || M > PL_GEMM_M1024_MAX_M) return -1;
    if (wt == W_WQ_B && (flags & PL_FUSE_EPI)) return M <= 512u ? K_GEMM_M1024_64 : K_GEMM_M1024_128;
    if (wt == W_SH_DN) return M <= 768u ? K_GEMM_M1024_64 : K_GEMM_M1024_128;
    return -1;
}
static uint32_t gemm_m1024_grid(int k, uint32_t G, uint32_t N, uint32_t M) {
    const uint32_t mt = k == K_GEMM_M1024_64 ? 64u : 128u;
    const uint32_t n_cl_m = (M + mt * 4u - 1u) / (mt * 4u);
    const uint32_t n_cl_n = N / 256u;
    return G * n_cl_m * n_cl_n * PL_GEMM_M1024_CLUSTER;
}
int dsv41_gemm_c512_mask(void) { return g_gemm_c512; }
int dsv41_kernels_use_gemm_c512_mask(int mask) {
    g_gemm_c512 = 0;
    if (mask < 0 || mask > (int)PL_GEMM_C512_MASK) return -1;
    g_gemm_c512 = mask;
    return 0;
}
static int c512_pick(int wt, uint32_t M, uint32_t flags, uint16_t layer) {
    if (g_gemm_m1024 && M >= PL_GEMM_M1024_MIN_M && M <= PL_GEMM_M1024_MAX_M) {
        if (wt == W_COMP) return 0;
        if (wt == W_DKV)  return M <= 512u ? 0 : 1;
        if (wt == W_WQ_B && (flags & PL_FUSE_EPI)) return -1; /* served by K_GEMM_M1024_{64,128} */
    }
    const int mask = g_gemm_c512 | ((g_widek_draft && layer >= PL_LAYERS) ? 31 : 0);
    if (!mask || M > PL_GEMM_C512_MAX_M) return -1;
    /* Independent mid-M gap bits (32 = SH_GU M 33..128, 64 = WO_B M 65..128) */
    if (wt == W_SH_GU && (mask & 32) && M >= PL_GEMM_C512_SH_MID_MIN_M && M <= PL_GEMM_C512_MID_MAX_M) return 0;
    if (wt == W_WO_B  && (mask & 64) && (flags & PL_FUSE_EPI) && M >= PL_GEMM_C512_WOB_MID_MIN_M && M <= PL_GEMM_C512_MID_MAX_M) return 0;
    if (M < PL_GEMM_C512_MIN_M) return -1;
    if (wt == W_WO_A)   return ((mask & 1)  && (flags & PL_FUSE_EPI)) ? (M <= 512u ? 0 : 1) : -1;
    if (wt == W_WQKV_A) return  (mask & 2)                             ? (M <= 512u ? 0 : 2) : -1;
    if (wt == W_SH_GU)  return  (mask & 4)                             ? (M <= 512u ? 0 : 2) : -1;
    if (wt == W_WQ_B)   return ((mask & 8)  && (flags & PL_FUSE_EPI) && M <= PL_GEMM_C512_WQB_MAX_M) ? (M <= 128u ? 0 : M <= 256u ? 1 : 3) : -1;
    if (wt == W_WO_B)   return ((mask & 16) && (flags & PL_FUSE_EPI)) ? (M <= 128u ? 0 : M <= 256u ? 1 : 3) : -1;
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
static int dproj_wk_runs(uint32_t M) {
    return g_widek_draft && M >= PL_WIDEK_DPROJ_MIN_M && M <= PL_WIDEK_DPROJ_MAX_M;
}
static uint32_t dproj_wk_grid(uint32_t M) {
    return ((M + 255u) / 256u) * PL_WIDEK_DPROJ_N_CLUST * PL_WIDEK_DPROJ_CLUSTER;
}
static int engram_n224_runs(uint32_t M) {
    return g_widek_draft && M >= PL_WIDEK_ENG_MIN_M && M <= PL_WIDEK_ENG_MAX_M;
}
static uint32_t engram_n224_cluster(uint32_t M) { return 2u * ((M + 127u) / 128u); }
static uint32_t engram_n224_grid(uint32_t M)    { return PL_WIDEK_ENG_N_CLUST * engram_n224_cluster(M); }
static int v3_k1_c1x1_runs(uint32_t M) { return g_c64_v3 && M >= PL_V3_MIN_M && M <= PL_V3_GEMM_MAX_M; }
static int v3_k1_woa_runs(uint32_t M, uint32_t flags) { return g_c64_v3 && (flags & PL_FUSE_EPI) && M >= PL_V3_MIN_M && M <= PL_V3_GEMM_MAX_M; }
static int v3_k1_wob_runs(uint32_t M, uint32_t flags) { return g_c64_v3 && (flags & PL_FUSE_EPI) && M >= PL_V3_MIN_M && M <= PL_V3_GEMM_MAX_M; }
static int v3_k1_wqb_runs(uint32_t M, uint32_t flags) { return g_c64_v3 && !g_c64_v5 && (flags & PL_FUSE_EPI) && M >= PL_V3_WQB_MIN_M && M <= PL_V3_WQB_MAX_M; }
static int v5_k1_wqb_64_runs(uint32_t M, uint32_t flags)  { return g_c64_v5 && (flags & PL_FUSE_EPI) && M >= PL_V3_MIN_M && M <= PL_V3_GEMM_MAX_M; }
static int v5_k1_wqb_128_runs(uint32_t M, uint32_t flags) { return g_c64_v5 && (flags & PL_FUSE_EPI) && M > PL_V3_GEMM_MAX_M && M <= PL_V5_GEMM_MAX_M; }
static int v5_k1_wob_64_runs(uint32_t M, uint32_t flags)  { return g_c64_v5 && (flags & PL_FUSE_EPI) && M > PL_V3_GEMM_MAX_M && M <= PL_V5_GEMM_MAX_M; }
static int v5_k1_m32n64_runs(uint32_t M)                  { return g_c64_v5 && M > PL_V3_GEMM_MAX_M && M <= PL_V5_GEMM_MAX_M; }
static int v5_k1_woa_c3x2_runs(uint32_t M, uint32_t flags){ return g_c64_v5 && (flags & PL_FUSE_EPI) && M > PL_V3_GEMM_MAX_M && M <= PL_V5_GEMM_MAX_M; }
static int v5_k1_comp_c3x2_runs(uint32_t M)               { return g_c64_v5 && M > PL_V3_GEMM_MAX_M && M <= PL_V5_GEMM_MAX_M; }
static uint32_t v5_gemm_grid(int k, uint32_t G, uint32_t N, uint32_t M) {
    switch (k) {
    case K_GEMM_V5_M64N64:  return G * ((M + 63u) / 64u) * (N / 64u);
    case K_GEMM_V5_M64N128: return G * ((M + 63u) / 64u) * (N / 128u);
    case K_GEMM_V5_M32N64:  return G * ((M + 31u) / 32u) * (N / 64u);
    default: return 0u;
    }
}
static int v3_sh_dn_runs(uint32_t M)   { return g_c64_v3 && M >= PL_V3_MIN_M && M <= PL_V3_SH_MAX_M; }
static int v3_sh_gu_runs(uint32_t M)   { return g_c64_v3 && M >= PL_V3_MIN_M && M <= PL_V3_SH_MAX_M; }
static int v3_dproj_runs(uint32_t M)   { return g_c64_v3 && M >= PL_V3_MIN_M && M <= PL_V3_K16_MAX_M; }
static int v3_eng_runs(uint32_t M)     { (void)M; return 0; }  /* disabled unconditionally: WSM2 out_bf16 RAW hazard */
static uint32_t v3_gemm_grid(int k, uint32_t G, uint32_t N, uint32_t M) {
    switch (k) {
    case K_GEMM_V3_K1_C1X1: return G * ((M + 31u) / 32u) * (N / 64u);
    case K_GEMM_V3_K1_WOA:  return G * ((M + 95u) / 96u) * (N / 128u) * 6u;
    case K_GEMM_V3_K1_WOB:  return G * ((M + 95u) / 96u) * (N / 128u) * 6u;
    case K_GEMM_V3_K1_WQB:  return G * ((M + 191u) / 192u) * (N / 256u) * 6u;
    case K_GEMM_V3_SH_DN:   return G * ((M + 63u) / 64u) * (N / 64u);
    case K_GEMM_V3_DPROJ:   return G * ((M + 31u) / 32u) * (N / 128u);
    case K_GEMM_V3_ENG:     return G * ((M + 63u) / 64u) * (N / 128u);
    case K_GEMM_V3_SH_GU:   return G * ((M + 31u) / 32u) * (N / 64u);
    default: return 0u;
    }
}
int dsv41_gemm_tdm_mask(void) { return g_gemm_tdm; }
static int g_wob_push;
int dsv41_kernels_use_wob_push(int mode) { g_wob_push = 0; if (mode < 0 || mode > (int)PL_WOB_PUSH_MAX) return -1; g_wob_push = mode; return 0; }
int dsv41_wob_push_mode(void) { return g_wob_push; }
static int wob_tdm(const Dsv41Launch *l) { return dsv41_kernel_is_tdm(l->kernel) && l->wt == W_WO_B; }
int dsv41_launch_wob_line(const Dsv41Launch *l) { return g_wob_push == 2 && wob_tdm(l); }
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
static int g_router_bf16_tdm, g_router_16x16;
static uint32_t g_router_16x16_max = PL_ROUTER_16X16_MAX_M;
void dsv41_kernels_use_router_bf16_tdm(int on) { g_router_bf16_tdm = on != 0; }
int dsv41_router_bf16_tdm_enabled(void) { return g_router_bf16_tdm; }
int dsv41_router_v3_enabled(void) { return g_router_v3; }
void dsv41_kernels_use_router_16x16(int on, uint32_t max_m) {
    g_router_16x16 = on != 0;
    g_router_16x16_max = max_m ? (max_m > PL_MAX_M_BIG ? PL_MAX_M_BIG : max_m) : PL_ROUTER_16X16_MAX_M;
}
int dsv41_router_16x16_enabled(void) { return g_router_16x16; }
uint32_t dsv41_router_16x16_max(void) { return g_router_16x16_max; }
int dsv41_launch_router_16x16(const Dsv41Launch *l) {
    return !dsv41_launch_router_v6f_r7(l) && !dsv41_launch_router_v6_r2(l) && !dsv41_launch_router_v5_c47(l) && !dsv41_launch_router_v3_c38(l) && g_router_16x16 && g_router_v3 && l->kernel == K_ROUTER &&
           l->layer < 40 && l->M > PL_MAX_M && l->M <= g_router_16x16_max;
}
static int g_router_m1024;
void dsv41_kernels_use_router_m1024(int on) { g_router_m1024 = on != 0; }
int  dsv41_router_m1024_enabled(void) { return g_router_m1024; }
int  dsv41_launch_router_m1024(const Dsv41Launch *l) {
    if (!g_router_m1024 || l->kernel != K_ROUTER || l->layer >= 40 || l->M < PL_RT_M1024_MIN_M || l->M > PL_MAX_M_BIG) return 0;
    return l->M <= PL_RT_M1024_R4_MAX_M ? 4 : 32;
}
/* r4: 16 rows x 48 experts. p_d3: 32 rows x 48 experts, four tiles share a cluster, so the tiles go up to a multiple of 4 */
static uint32_t rt_m1024_wgs(int k, uint32_t M) { return (k == 4 ? (M + 15u) / 16u : (M + 127u) / 128u * PL_RT_P_CLUSTER) * (E_ROUTED / 48u); }
_Static_assert(PL_RT_M1024_MIN_M > PL_V5_RT_MAIN_MAX_M && PL_RT_M1024_MIN_M > PL_V6F_RT_R7_MAX_M && PL_RT_M1024_MIN_M > PL_V3_ROUTER_MAX_M, "r7, r6, c47 and c38 end below");
int dsv41_launch_router_v6f_r7(const Dsv41Launch *l) {
    return g_router_v6f_r7 && l->kernel == K_ROUTER && l->layer < 40 && l->M >= PL_V6F_RT_R7_MIN_M && l->M <= PL_V6F_RT_R7_MAX_M;
}
int dsv41_launch_router_s8(const Dsv41Launch *l) {
    return g_router_s8 && l->kernel == K_ROUTER && l->layer < 40 && l->M >= PL_RT_S8_MIN_M && l->M <= PL_RT_S8_MAX_M;
}
int dsv41_launch_router_sort4(const Dsv41Launch *l) {
    return g_router_sort4 && dsv41_moe_gu_r32_enabled() ? dsv41_launch_router_m1024(l) : 0;
}
int dsv41_launch_router_r6m17(const Dsv41Launch *l) {
    return g_router_r6m17 && !g_router_s8 && l->kernel == K_ROUTER && l->layer < 40 && l->M >= PL_R6M17_MIN_M && l->M <= PL_R6M17_MAX_M;
}
int dsv41_launch_router_v6_r2(const Dsv41Launch *l) {
    return g_router_v6_r2 && !dsv41_launch_router_v6f_r7(l) && l->kernel == K_ROUTER && l->layer < 40 && l->M >= PL_V3_MIN_M && l->M <= PL_V5_RT_MAIN_MAX_M;
}
int dsv41_launch_router_v5_c47(const Dsv41Launch *l) {
    return g_c64_v5 && !g_router_v6_r2 && !dsv41_launch_router_v6f_r7(l) && l->kernel == K_ROUTER && l->layer < 40 && l->M >= PL_V3_MIN_M && l->M <= PL_V5_RT_MAIN_MAX_M;
}
int dsv41_launch_router_v5_c51(const Dsv41Launch *l) {
    return g_c64_v5 && l->kernel == K_ROUTER && l->layer >= 40 && l->M >= PL_V5_RT_DRAFT_MIN_M && l->M <= PL_V5_RT_DRAFT_MAX_M;
}
int dsv41_launch_router_v3_c38(const Dsv41Launch *l) {
    return g_c64_v3 && !dsv41_launch_router_v6f_r7(l) && !dsv41_launch_router_v6_r2(l) && !dsv41_launch_router_v5_c47(l) && l->kernel == K_ROUTER && l->layer < 40 && l->M >= PL_V3_MIN_M && l->M <= PL_V3_ROUTER_MAX_M;
}
int dsv41_launch_router_v3_c15(const Dsv41Launch *l) {
    return g_c64_v3 && !dsv41_launch_router_v5_c51(l) && l->kernel == K_ROUTER && l->layer >= 40 && l->M >= PL_V3_MIN_M && l->M <= PL_V3_ROUTER_MAX_M;
}
unsigned dsv41_launch_router_kt(const Dsv41Launch *l) {
    if (!g_router_bf16_tdm || !g_router_v3 || l->kernel != K_ROUTER || l->layer >= 40) return 0;
    if (dsv41_launch_router_v6f_r7(l) || dsv41_launch_router_v6_r2(l) || dsv41_launch_router_v5_c47(l) || dsv41_launch_router_v3_c38(l) || dsv41_launch_router_16x16(l)) return 0;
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
    return g_router_fast && g_router_fast_private && !dsv41_launch_router_s8(l) && !dsv41_launch_router_r6m17(l) && l->kernel == K_ROUTER &&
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
static int k4_runs(int wt, uint32_t M, uint16_t layer) {
    if (g_widek_draft && layer >= PL_LAYERS && wt == W_SH_DN && M > PL_MAX_M && M <= PL_GEMM_K4_WIDE_LIMIT) return 1;
    const int bit = wt == W_WO_A ? 1 : wt == W_WQKV_A ? 2 : wt == W_COMP ? 4 : wt == W_WO_B ? 8 : wt == W_WQ_B ? 16 : wt == W_SH_DN ? 32 : 0;
    if (M <= PL_MAX_M) return (g_gemm_k4 & bit) && M > mid_min(wt);
    if (!g_gemm_k4 || M > g_gemm_k4_wide || (wt == W_WO_B && M > PL_GEMM_K4_WIDE_WO_B) ||
        (wt == W_WQ_B && M > PL_GEMM_K4_WIDE_WQ_B)) return 0;
    return wt == W_SH_GU || (g_gemm_k4 & bit) != 0;
}
static int g_seam_tg1, g_seam_tg2, g_seam_tg16, g_seam_tg8, g_seam_cluster, g_seam_tg4c, g_seam_wide, g_seam16, g_seam16_bf16, g_scorer_mqa;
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
static uint32_t g_tg4c_max = PL_SEAM_TG4C_MAX_M;
void dsv41_kernels_use_seam_tg4c(int on) { g_seam_tg4c = on != 0; }
void dsv41_kernels_set_seam_tg4c_max(uint32_t max_m) {
    g_tg4c_max = max_m < PL_SEAM_TG4C_MAX_M ? PL_SEAM_TG4C_MAX_M :
                 max_m > PL_SEAM_TG4C_WIDE_MAX_M ? PL_SEAM_TG4C_WIDE_MAX_M : max_m;
}
uint32_t dsv41_seam_tg4c_max(void) { return g_tg4c_max; }
static int g_seam_small_nt;
void dsv41_kernels_use_seam_small_nt(int on) { g_seam_small_nt = on != 0; }
int  dsv41_seam_small_nt_enabled(void) { return g_seam_small_nt; }
static int small_nt_rows(uint32_t M) { return g_seam_small_nt && M >= PL_SEAM_SMALL_MIN_M && M <= PL_MAX_M; }
int  dsv41_launch_wob_small_nt(const Dsv41Launch *l) {
    if (!small_nt_rows(l->M) || l->wt != W_WO_B || l->lamport_slot >= PL_LAMPORT_SLOTS) return 0;
    return dsv41_launch_wob_line(l) ? 1 : l->kernel == K_GEMM_K4 ? 2 : l->kernel == K_GEMM_C512_0 ? 3 : 0;
}
static int g_seam_s4;
void dsv41_kernels_use_seam_s4(int mode) { g_seam_s4 = mode == 1 || mode == 2 ? mode : 0; }
int  dsv41_seam_s4_mode(void) { return g_seam_small_nt ? g_seam_s4 : 0; }
static uint32_t tg4c_first(void) { return !g_seam_small_nt ? PL_SEAM_TG4C_MIN_M + 1u : g_seam_s4 || dsv41_seam_v7_bf16_enabled() ? PL_SEAM_SMALL_MIN_M : PL_SEAM_SMALL_PACK2_MIN_M; }
static int seam_tg4c(uint32_t M) {
    const uint32_t hi = (g_c64_v5 && g_tg4c_max >= PL_SEAM_TG4C_WIDE_MAX_M) ? PL_V5_SEAM_MAX_M : g_tg4c_max;
    return g_seam_tg4c && M >= tg4c_first() && M <= hi;
}
static uint32_t seam_tg(uint32_t M) {
    if (seam_tg4c(M)) return 4;  /* explicit 65..96 cluster range wins over other groups */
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
int dsv41_launch_seam_s4(const Dsv41Launch *l) {
    return l->kernel == K_HC_SEAM && (l->wt == W_HC_ATTN || l->wt == W_HC_FFN) && l->n_wr == 7 && small_nt_rows(l->M) && l->M <= PL_SEAM_S4_MAX_M &&
           dsv41_launch_tg4c(l) ? g_seam_s4 : 0;
}
int dsv41_seam_tg4c_enabled(void) { return g_seam_tg4c; }
void dsv41_kernels_use_seam16(int on) { g_seam16 = on != 0; }
int  dsv41_seam16_enabled(void) { return g_seam16; }
void dsv41_kernels_use_seam16_bf16(int on) { g_seam16_bf16 = on != 0; }
int  dsv41_seam16_bf16_enabled(void) { return g_seam16_bf16; }
int  dsv41_launch_seam16_bf16(const Dsv41Launch *l) {
    if (!g_seam16_bf16 || l->kernel != K_HC_SEAM || l->wt == W_FINAL || l->n_rd != 4 || l->n_wr != 7) return 0;
    if (l->M < PL_SEAM16_MIN_M || l->M > PL_SEAM16_MAX_M) return 0;
    return l->M >= PL_SEAM16_N5_MIN_M ? 5 : 2;
}
int  dsv41_launch_seam16(const Dsv41Launch *l) {
    if (g_seam16_bf16) return 0;
    if (!g_seam16 || l->kernel != K_HC_SEAM || l->wt == W_FINAL || l->n_rd != 4 || l->n_wr != 7) return 0;
    if (l->M < PL_SEAM16_MIN_M || l->M > PL_SEAM16_MAX_M) return 0;
    return l->M >= PL_SEAM16_N5_MIN_M ? 5 : 2;
}
void dsv41_kernels_use_scorer_mqa(int on) { g_scorer_mqa = on != 0; }
int  dsv41_scorer_mqa_enabled(void) { return g_scorer_mqa; }
int  dsv41_launch_scorer_mqa(const Dsv41Launch *l) {
    return g_scorer_mqa && l->kernel == K_INDEX_H32 && l->layer <= 20 &&
           l->block == PL_SCORER_MQA_BLOCK && l->lds == PL_SCORER_MQA_LDS && l->epi == 2u;
}
uint32_t dsv41_launch_karg_size(const Dsv41Launch *l) {
    return dsv41_launch_scorer_mqa(l) ? PL_SCORER_MQA_KARG
         : dsv41_launch_moe_dn_sh_m384(l) ? PL_MOE_DN_SH_M384_KARG
         : dsv41_kernels[l->kernel].karg_size;
}
void dsv41_kernels_use_seam_wide(int on) { g_seam_wide = on != 0; }
int dsv41_seam_wide_enabled(void) { return g_seam_wide; }
int dsv41_launch_seam_wide(const Dsv41Launch *l) {
    if (!g_seam_wide || l->kernel != K_HC_SEAM || l->wt == W_FINAL || dsv41_launch_seam16(l) || dsv41_launch_seam16_bf16(l)) return 0;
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
static int g_push_nt, g_seam_v7_bf16, g_select_w3;
void dsv41_kernels_use_select_w3(int on) { g_select_w3 = on != 0; }
int  dsv41_select_w3_enabled(void) { return g_select_w3; }
void dsv41_kernels_use_push_nt(int on) { g_push_nt = on != 0; }
int  dsv41_push_nt_enabled(void) { return g_push_nt; }
static int g_push_st16;
void dsv41_kernels_use_push_st16(int on) { g_push_st16 = on != 0; }
int  dsv41_push_st16_enabled(void) { return g_push_st16; }
int  dsv41_launch_push_st16(const Dsv41Launch *l) { return g_push_st16 && l->kernel == K_AR_PUSH && l->M > PL_MAX_M && l->lamport_slot < PL_LAMPORT_SLOTS; }
uint32_t dsv41_ar_push_wgs(const Dsv41Launch *l) { const uint32_t dw = dsv41_launch_push_st16(l) ? 1024u : 256u; return (l->M * (DIM / 2) + dw - 1) / dw; }
int  dsv41_launch_push_nt(const Dsv41Launch *l) {
    static const int k[PL_PUSH_NT_KERNELS] = {K_AR_PUSH, K_GEMM_V3_K1_WOB, K_GEMM_V5_M64N64, K_GEMM_C512_3, K_GEMM_WOB_128X160};
    if (!g_push_nt || (l->M <= PL_MAX_M && !small_nt_rows(l->M)) || l->lamport_slot >= PL_LAMPORT_SLOTS) return 0;
    for (int i = 0; i < PL_PUSH_NT_KERNELS; ++i) if (l->kernel == k[i]) return 1 + i;
    return 0;
}
void dsv41_kernels_use_seam_v7_bf16(int on) { g_seam_v7_bf16 = on != 0; }
int  dsv41_seam_v7_bf16_enabled(void) { return g_seam_v7_bf16; }
int dsv41_launch_seam_v7(const Dsv41Launch *l)   { return g_seam_v7_bf16 && dsv41_launch_tg4c(l); }
int dsv41_launch_seam_v6(const Dsv41Launch *l)   { return g_seam_v6_pack && !g_seam_v7_bf16 && dsv41_launch_tg4c(l); }
int dsv41_launch_seam_v3(const Dsv41Launch *l)   { return g_c64_v3 && !g_seam_v6_pack && !g_seam_v7_bf16 && dsv41_launch_tg4c(l); }
int dsv41_launch_head_v3(const Dsv41Launch *l)   { return g_c64_v3 && l->kernel == K_HEAD && l->M >= PL_V3_MIN_M && l->M <= (g_c64_v5 ? PL_V5_HEAD_MAX_M : PL_V3_HEAD_MAX_M); }
int dsv41_launch_base_v3(const Dsv41Launch *l)   { return g_c64_v3 && l->kernel == K_BASE && l->M >= PL_V3_MIN_M && l->M <= (g_c64_v5 ? PL_V5_BASE_MAX_M : PL_V3_BASE_MAX_M); }
int dsv41_launch_moe_gu_v6c_s2nb2(const Dsv41Launch *l) { return g_moe_gu_v6c_real && g_gu_big && l->kernel == K_MOE_GU && l->M > PL_V6C_GU_NB3_MAX_M && l->M <= PL_V6C_GU_S2NB2_MAX_M; }
/* Keep v4 for 385..1023; select w15_s10_s1nb3_nt above 384 only at M=1024 (>=530 tasks). */
static int g_moe_gu_m1024;
void dsv41_kernels_use_moe_gu_m1024(int on) { g_moe_gu_m1024 = on != 0; }
int  dsv41_moe_gu_m1024_enabled(void) { return g_moe_gu_m1024; }
static int gu_s1nb3_rows(uint32_t M) {
    if (g_moe_gu_m1024 && M > PL_V6C_GU_S2NB3_MAX_M) return M <= PL_GU_M1024_S1NB3_MAX_M;
    return (M > PL_V6C_GU_S2NB2_MAX_M && M <= PL_V6C_GU_S1NB3_MAX_M) || M == 1024u;
}
static int gu_s2nb3_rows(uint32_t M) {
    return (M > PL_V6C_GU_S1NB3_MAX_M && M <= PL_V6C_GU_S2NB3_MAX_M) || (g_moe_gu_m1024 && M >= PL_GU_M1024_S2NB3_MIN_M && M <= PL_MAX_M_BIG);
}
int dsv41_launch_moe_gu_r32(const Dsv41Launch *l) {
    return g_moe_gu_r32 && g_gu_big && l->kernel == K_MOE_GU && l->M >= PL_GU_R32_MIN_M && l->M <= PL_GU_R32_MAX_M;
}
int dsv41_launch_moe_gu_v6c_s1nb3(const Dsv41Launch *l) { return g_moe_gu_v6c_real && g_gu_big && l->kernel == K_MOE_GU && gu_s1nb3_rows(l->M) && !dsv41_launch_moe_gu_r32(l); }
int dsv41_launch_moe_gu_v6c_s2nb3(const Dsv41Launch *l) { return g_moe_gu_v6c_real && g_gu_big && l->kernel == K_MOE_GU && gu_s2nb3_rows(l->M) && !dsv41_launch_moe_gu_r32(l); }
int dsv41_launch_moe_gu_v5_nb3(const Dsv41Launch *l) {
    if (!g_c64_v5 || !g_gu_big || l->kernel != K_MOE_GU) return 0;
    if (g_moe_gu_v6c_real) return l->M >= PL_V6C_GU_MIN_M && l->M <= PL_V6C_GU_NB3_MAX_M;
    return l->M > PL_MAX_M && l->M <= PL_V5_GU_NB3_MAX_M;
}
int dsv41_launch_moe_gu_v5_nb2(const Dsv41Launch *l) { return g_c64_v5 && !g_moe_gu_v6c_real && g_gu_big && l->kernel == K_MOE_GU && l->M > PL_V5_GU_NB3_MAX_M && l->M <= PL_V5_GU_NB2_MAX_M; }
int dsv41_launch_moe_gu_v4(const Dsv41Launch *l)     { return g_c64_v4 && g_gu_big && l->kernel == K_MOE_GU && l->M > PL_V4_GU_V3_MAX_M && !dsv41_launch_moe_gu_r32(l) && !dsv41_launch_moe_gu_v6c_s1nb3(l) && !dsv41_launch_moe_gu_v6c_s2nb3(l) && !dsv41_launch_moe_gu_v5_nb2(l); }
int dsv41_launch_moe_dn_v4(const Dsv41Launch *l)     { return g_c64_v4 && g_dn_big && l->kernel == K_MOE_DN && l->epi == 0 && (l->M > PL_MAX_M || (g_moe_dn_v6c_lowm && l->M >= PL_V6C_DN_MIN_M)); }
int dsv41_launch_sel2_filter_w3(const Dsv41Launch *l){ return g_select_w3 && g_c64_v4 && g_select1 && l->kernel == K_SELECT1 && l->round == 0u; }
int dsv41_launch_sel2_filter_w3_q22(const Dsv41Launch *l){ return g_select_w3_full && g_select_mixed && g_select_w3 && g_c64_v4 && g_select1 && l->kernel == K_SELECT1 && l->round == 2u; }
int dsv41_launch_sel2_root_w3(const Dsv41Launch *l)  { return g_select_w3 && g_c64_v4 && g_select1 && l->kernel == K_SELECT1 && l->round == 1u; }
int dsv41_launch_sel2_filter_v4(const Dsv41Launch *l){ return !g_select_w3 && g_c64_v4 && g_select1 && l->kernel == K_SELECT1 && l->round == 0u; }
int dsv41_launch_sel2_root_v4(const Dsv41Launch *l)  { return !g_select_w3 && g_c64_v4 && g_select1 && l->kernel == K_SELECT1 && l->round == 1u; }
int dsv41_launch_h32_v4(const Dsv41Launch *l)        { return g_c64_v4 && l->kernel == K_INDEX_H32 && l->layer >= 24 && l->block == PL_V4_H32_P2_BLOCK && l->epi == 1u; }
int dsv41_launch_attn_inv_v5(const Dsv41Launch *l)   { return g_c64_v5 && l->kernel == K_ATTN_INV && !dsv41_launch_kv4(l); }
int dsv41_launch_moe_gu_v3(const Dsv41Launch *l)     { return g_c64_v3 && g_gu_big && l->kernel == K_MOE_GU && l->M > PL_MAX_M && !dsv41_launch_moe_gu_v4(l) && !dsv41_launch_moe_gu_v6c_s2nb2(l) && !dsv41_launch_moe_gu_v6c_s1nb3(l) && !dsv41_launch_moe_gu_v6c_s2nb3(l) && !dsv41_launch_moe_gu_v5_nb3(l) && !dsv41_launch_moe_gu_v5_nb2(l); }
int dsv41_launch_moe_dn_v3(const Dsv41Launch *l)     { return g_c64_v3 && !g_c64_v4 && g_dn_big && l->kernel == K_MOE_DN && l->M > PL_MAX_M; }
int dsv41_launch_dqkv_v3(const Dsv41Launch *l)       { return g_c64_v3 && l->kernel == K_DUAL_QKV; }
int dsv41_launch_iqw_v3(const Dsv41Launch *l)        { return g_c64_v3 && l->kernel == K_INDEX_IQW && l->lds == PL_V3_IQW_LDS; }
int dsv41_launch_h32_v3(const Dsv41Launch *l)        { return g_c64_v3 && l->kernel == K_INDEX_H32 && l->block == PL_V3_H32_BLOCK && !dsv41_launch_h32_v4(l) && !dsv41_launch_scorer_mqa(l); }
int dsv41_launch_csa2_v3(const Dsv41Launch *l)   { return g_c64_v3 && l->kernel == K_CSA2 && !dsv41_launch_kv4(l); }
int dsv41_launch_ikey_v3(const Dsv41Launch *l)   { return g_c64_v3 && l->kernel == K_INDEX_KEY; }

int dsv41_launch_big(const Dsv41Launch *l) {
    switch (l->kernel) {
    case K_ADVANCE:      return l->M > PL_MAX_M || l->grid_wgs > 16;   /* M = verify rows N, grid = runs B */
    case K_MARKOV:
    case K_CONFIDENCE:   return l->M > 16;                             /* M = B */
    case K_BASE:         return l->M > 80;                             /* M = 5B */
    case K_EMBED:        /* the draft embed reads B_DNEXT (5B rows); the target embed reads tokens (its layer is 40 too) */
                         return l->M > (l->n_rd && l->rd[0] == B_DNEXT ? 80u : (unsigned)PL_MAX_M);
    case K_TOP_EXCHANGE: return l->M > PL_MAX_M || (l->round && l->M > 16);           /* draft columns: B rows */
    case K_MOE_GU:       return g_gu_big && (l->M > PL_MAX_M || (g_moe_gu_v6c_real && l->M >= PL_V6C_GU_MIN_M));
    case K_MOE_DN:       return g_dn_big && l->epi == 0 && (l->M > PL_MAX_M || (g_moe_dn_v6c_lowm && l->M >= PL_V6C_DN_MIN_M));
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
    if (g_select1) {
        sz[B_SEL_SYNC]  = dsv41_select1_sync_bytes(m);
        sz[B_SEL_PAIRS] = dsv41_select1_pairs_bytes(m);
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
    uint32_t M_lo;    /* Stage B: row count after dsv41_early_end_layer() K_DUAL_QKV / K_WQB_IN (0 or == M when off) */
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
    return l;
}
#define RD(...) (const uint8_t[]){__VA_ARGS__}, (int)sizeof((const uint8_t[]){__VA_ARGS__})
#define WR(...) (const uint8_t[]){__VA_ARGS__}, (int)sizeof((const uint8_t[]){__VA_ARGS__})

static uint32_t cdiv(uint32_t a, uint32_t b) { return (a + b - 1) / b; }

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
    /* cluster split-K. WO_A only with its fused epilogue (gemm_epi sets it: EPI_MXFP8), else the builds below */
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

static Dsv41Launch *gemm_m1024(Ctx *c, int k, int wt, uint32_t G, uint32_t N, uint32_t Kp, int x, int y) {
    if ((N % 256u) != 0u || (Kp % 128u) != 0u || Kp < 640u || Kp > 1280u) { c->err = -4; return 0; }
    Dsv41Launch *l = emit(c, k, gemm_m1024_grid(k, G, N, c->M), RD((uint8_t)x), WR((uint8_t)y));
    if (!l) return 0;
    l->cluster = PL_GEMM_M1024_CLUSTER;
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

static Dsv41Launch *gemm_v3(Ctx *c, int k, int wt, uint32_t G, uint32_t N, uint32_t Kp, int x, int y) {
    Dsv41Launch *l = emit(c, k, v3_gemm_grid(k, G, N, c->M), RD((uint8_t)x), WR((uint8_t)y));
    if (!l) return 0;
    l->cluster = dsv41_kernel_is_v3_cl6(k) ? 6u : 0u;
    l->wt = (uint8_t)wt;
    l->g_g = (uint16_t)G; l->g_n = N; l->g_kp = Kp; l->g_ks = 1u;
    return l;
}

static Dsv41Launch *gemm_v5(Ctx *c, int k, int wt, uint32_t G, uint32_t N, uint32_t Kp, int x, int y) {
    Dsv41Launch *l = emit(c, k, v5_gemm_grid(k, G, N, c->M), RD((uint8_t)x), WR((uint8_t)y));
    if (!l) return 0;
    l->wt = (uint8_t)wt;
    l->g_g = (uint16_t)G; l->g_n = N; l->g_kp = Kp; l->g_ks = 1u;
    return l;
}

/* GEMM + fused epilogue (PL_FUSE_EPI): the epilogue reads the f32 block it accumulated, writes `out`
 * and zeroes the block again (zero_after), so y ends ZEROED for the next use. */
static Dsv41Launch *gemm_epi(Ctx *c, int wt, int mode, uint32_t G, uint32_t N, uint32_t Kp, int x, int y, int out) {
    const int m32_bit = wt == W_WQ_B ? 1 : wt == W_WO_A ? 2 : 0;
    const int tdm = tdm_row(c, wt);
    const int m1024_k = gemm_m1024_k128_pick(wt, c->M, c->p->flags);
    const int c512 = c512_pick(wt, c->M, c->p->flags, c->layer);
    Dsv41Launch *l = (wt == W_WQ_B && v5_k1_wqb_64_runs(c->M, c->p->flags))
        ? gemm_v5(c, K_GEMM_V5_M64N64, wt, G, N, Kp, x, y)
        : (wt == W_WQ_B && v5_k1_wqb_128_runs(c->M, c->p->flags))
        ? gemm_v5(c, K_GEMM_V5_M64N128, wt, G, N, Kp, x, y)
        : (wt == W_WO_A && v5_k1_woa_c3x2_runs(c->M, c->p->flags))
        ? gemm_v3(c, K_GEMM_V3_K1_WOB, wt, G, N, Kp, x, y)
        : (wt == W_WO_A && v3_k1_woa_runs(c->M, c->p->flags))
        ? gemm_v3(c, K_GEMM_V3_K1_WOA, wt, G, N, Kp, x, y)
        : (wt == W_WQ_B && v3_k1_wqb_runs(c->M, c->p->flags))
        ? gemm_v3(c, K_GEMM_V3_K1_WQB, wt, G, N, Kp, x, y)
        : tdm >= 0
        ? gemm_tdm(c, tdm, G, N, Kp, x, y)
        : (wt == W_WO_A && tdm5_runs(W_WO_A, c->M))
        ? gemm_tdm5(c, wt, G, N, Kp, x, y)
        : m1024_k >= 0
        ? gemm_m1024(c, m1024_k, wt, G, N, Kp, x, y)
        : c512 >= 0
        ? gemm_c512(c, c512, wt, G, N, Kp, x, y)
        : ((wt == W_WO_A || wt == W_WQ_B) && k4_runs(wt, c->M, c->layer) && (N % 32u) == 0u)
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
    if (l) { l->lamport_slot = (uint16_t)slot; l->grid_wgs = dsv41_ar_push_wgs(l); }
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
/* PL_FUSE_EPI, the all-reduce behind WO_B: in the GEMM, or with DSV41_WOB_PUSH=1 in a launch of its own */
static int push_wob(Ctx *c) {
    if (g_wob_push == 1 && !c->err && c->p->n && wob_tdm(&c->p->l[c->p->n - 1])) return push(c, B_PARTIAL, 0);
    return push_epi(c);
}

typedef struct { int S, coef; } Stream;

/* Seam: reads the all-reduced sublayer output (inbox), the stream and its coefficients; writes the
 * next stream, coefficients and the normalized + quantized sublayer input. first: no stream yet. */
static void seam(Ctx *c, Stream *st, int slot, int first, int final_) {
    const uint8_t ib = (uint8_t)(B_INBOX0 + slot);
    const uint8_t Sn = (uint8_t)(st->S == B_S0 ? B_S1 : B_S0), Cn = (uint8_t)(st->coef == B_COEF0 ? B_COEF1 : B_COEF0);
    const int s16 = ((g_seam16_bf16 || g_seam16) && !first && !final_ && c->M >= PL_SEAM16_MIN_M && c->M <= PL_SEAM16_MAX_M)
                    ? (c->M >= PL_SEAM16_N5_MIN_M ? 5 : 2) : 0;
    const uint32_t wgs = s16 ? cdiv(c->M, 16u) * (s16 == 5 ? PL_SEAM16_N5_CLUSTER : PL_SEAM16_N2_CLUSTER)
                             : dsv41_seam_groups(c->M) * 10;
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
        if (dsv41_launch_seam_s4(l)) l->block = PL_SEAM_S4_BLOCK;
        if (s16) {
            l->block   = s16 == 5 ? PL_SEAM16_N5_BLOCK   : PL_SEAM16_N2_BLOCK;
            l->lds     = s16 == 5 ? PL_SEAM16_N5_LDS     : PL_SEAM16_N2_LDS;
            l->cluster = s16 == 5 ? PL_SEAM16_N5_CLUSTER : PL_SEAM16_N2_CLUSTER;
        }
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
    if (v3_eng_runs(c->M)) {
        gemm_v3(c, K_GEMM_V3_ENG, W_ENG_WKV, 1u, PL_ENG_BIGM_N, PL_ENG_BIGM_KP, B_ENG_X, B_ENG_KV);
    } else if (engram_n224_runs(c->M)) {
        Dsv41Launch *el = emit(c, K_GEMM_ENG_N224, engram_n224_grid(c->M), RD(B_ENG_X), WR(B_ENG_KV));
        if (el) {
            el->cluster = (uint16_t)engram_n224_cluster(c->M);
            el->wt = W_ENG_WKV;
            el->g_g = 1u; el->g_n = PL_ENG_BIGM_N; el->g_kp = PL_ENG_BIGM_KP; el->g_ks = 1u;
        }
    } else if (engram_bigm_pick(c->M) >= 0) {
        const int eng_k = engram_bigm_pick(c->M);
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
    uint32_t M = c->M;
    int draft=L>=40;
    uint8_t pos=draft?B_DPOS:B_POS, swa=draft?B_DNOISE:B_SWA_KV, ids=draft?B_DDIRECT:B_SWA_PIDS;
    const int tdm_a = tdm_row(c, W_WQKV_A);
    int tdm_o = tdm_row(c, W_WO_B);
    const int c512_a = c512_pick(W_WQKV_A, M, c->p->flags, c->layer);
    int c512_o = c512_pick(W_WO_B, M, c->p->flags, c->layer);
    /* both GEMMs of the pair in their one-slice builds (mask bits 4 and 8), else the separate launches */
    const int wqb_in = g_wqb_in && M <= PL_WQB_IN_MAX_M && (g_gemm_k8 & 12) == 12 && (c->p->flags & PL_FUSE_EPI);
    if (wqb_in)
        gemm(c, W_WQKV_A, 1, QKV_A, DIM, B_XQ, B_QKV_F);
    else if (v5_k1_m32n64_runs(M))
        gemm_v5(c, K_GEMM_V5_M32N64, W_WQKV_A, 1, QKV_A, DIM, B_XQ, B_QKV_A);
    else if (v3_k1_c1x1_runs(M))
        gemm_v3(c, K_GEMM_V3_K1_C1X1, W_WQKV_A, 1, QKV_A, DIM, B_XQ, B_QKV_A);
    else if (tdm_a >= 0)
        gemm_tdm(c, tdm_a, 1, QKV_A, DIM, B_XQ, B_QKV_A);
    else if (tdm5_runs(W_WQKV_A, M))
        gemm_tdm5(c, W_WQKV_A, 1, QKV_A, DIM, B_XQ, B_QKV_A);
    else if (c512_a >= 0)
        gemm_c512(c, c512_a, W_WQKV_A, 1, QKV_A, DIM, B_XQ, B_QKV_A);
    else if (k4_runs(W_WQKV_A, M, c->layer))
        gemm_k4(c, W_WQKV_A, 1, QKV_A, DIM, B_XQ, B_QKV_A);
    else
        gemm(c, W_WQKV_A, 1, QKV_A, DIM, B_XQ, B_QKV_A);
    if (dsv41_layer_owner(L)) {
        /* compressor wkv (+ wgate on ratio-2 owners) on the MXFP8 GEMM, planar [G][max_m][512] f32 for
         * CSA2 (v_in, g_in). One K slice: CSA2 cannot zero its input. */
        const int c512_cp = c512_pick(W_COMP, M, c->p->flags, c->layer);
        Dsv41Launch *cp = v5_k1_comp_c3x2_runs(M)
            ? gemm_v3(c, K_GEMM_V3_K1_WOB, W_COMP, dsv41_layer_ratio(L) == 2 ? 2 : 1, HDIM, DIM, B_XQ, B_COMP_VG)
            : v3_k1_c1x1_runs(M)
            ? gemm_v3(c, K_GEMM_V3_K1_C1X1, W_COMP, dsv41_layer_ratio(L) == 2 ? 2 : 1, HDIM, DIM, B_XQ, B_COMP_VG)
            : c512_cp >= 0
            ? gemm_c512(c, c512_cp, W_COMP, dsv41_layer_ratio(L) == 2 ? 2 : 1, HDIM, DIM, B_XQ, B_COMP_VG)
            : k4_runs(W_COMP, M, c->layer)
            ? gemm_k4(c, W_COMP, dsv41_layer_ratio(L) == 2 ? 2 : 1, HDIM, DIM, B_XQ, B_COMP_VG)
            : gemm_ks(c, W_COMP, dsv41_layer_ratio(L) == 2 ? 2 : 1, HDIM, DIM, B_XQ, B_COMP_VG, 1);
        if (cp) cp->g_flags = PL_G_PLANAR | PL_G_SHARED_X;
        Dsv41Launch *cs = emit(c, K_CSA2, M, RD(B_COMP_VG, B_CSA2_PREV, B_ROT, B_COMP_ROWS), WR(B_LATENT, B_COMP_KV, B_CSA2_PREV));
        if (cs) cs->wt = W_COMP;                 /* grid n_emit + n_tails: set by the builder per step */
        Dsv41Launch *ik = emit(c, K_INDEX_KEY, 0, RD(B_LATENT, B_ROT, pos), WR(B_INDEX_K));   /* ceil(n_emit/8) records */
        if (ik && g_c64_v3) ik->lds = PL_V3_IKEY_LDS;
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
    /* Stage B (PL_EARLY_END_MIXED): cut trailing prompt rows right after the last long-context layer's
     * K_DUAL_QKV / K_WQB_IN (B_QKV_A already zeroed for all M_hi rows, L20 keys already written for M_hi,
     * and L20 WO_B -> L20 FFN seam both run at M_lo with zero Lamport inbox mismatch). */
    if (!draft && L == (int)dsv41_early_end_layer() && c->M_lo && c->M_lo < M) {
        M = c->M = c->M_lo;
        tdm_o = tdm_row(c, W_WO_B);
        c512_o = c512_pick(W_WO_B, M, c->p->flags, c->layer);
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
    if (v5_k1_wob_64_runs(M, c->p->flags)) {
        gemm_v5(c, K_GEMM_V5_M64N64, W_WO_B, 1, DIM, WOB_K, B_WO_B_X, B_PARTIAL);   /* push: in dsv41_plan_step */
    } else if (v3_k1_wob_runs(M, c->p->flags)) {
        gemm_v3(c, K_GEMM_V3_K1_WOB, W_WO_B, 1, DIM, WOB_K, B_WO_B_X, B_PARTIAL);   /* push: in dsv41_plan_step */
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
    } else if ((c->p->flags & PL_FUSE_EPI) && k4_runs(W_WO_B, M, c->layer)) {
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
    const int v6f_rt_r7 = g_router_v6f_r7 && c->layer < 40 && M >= PL_V6F_RT_R7_MIN_M && M <= PL_V6F_RT_R7_MAX_M;
    const int v6_rt_r2  = !v6f_rt_r7 && g_router_v6_r2 && c->layer < 40 && M >= PL_V3_MIN_M && M <= PL_V5_RT_MAIN_MAX_M;
    const int v5_rt_c47 = !v6f_rt_r7 && g_c64_v5 && !g_router_v6_r2 && c->layer < 40 && M >= PL_V3_MIN_M && M <= PL_V5_RT_MAIN_MAX_M;
    const int v5_rt_c51 = g_c64_v5 && c->layer >= 40 && M >= PL_V5_RT_DRAFT_MIN_M && M <= PL_V5_RT_DRAFT_MAX_M;
    const int rt_s8     = g_router_s8 && c->layer < 40 && M >= PL_RT_S8_MIN_M && M <= PL_RT_S8_MAX_M;
    const int r6m17_rt  = !rt_s8 && g_router_r6m17 && c->layer < 40 && M >= PL_R6M17_MIN_M && M <= PL_R6M17_MAX_M;
    const int fast_rt   = !v5_rt_c51 && !rt_s8 && !r6m17_rt && g_router_fast && M <= PL_MAX_M;
    const int v3_rt_c38 = !v6f_rt_r7 && !v6_rt_r2 && !v5_rt_c47 && g_c64_v3 && c->layer < 40 && M >= PL_V3_MIN_M && M <= PL_V3_ROUTER_MAX_M;
    const int v3_rt_c15 = !v5_rt_c51 && g_c64_v3 && c->layer >= 40 && M >= PL_V3_MIN_M && M <= PL_V3_ROUTER_MAX_M;
    const int big_rt_v3 = g_router_v3 && M > PL_MAX_M;
    const int big_rt_16 = !v6f_rt_r7 && !v6_rt_r2 && !v5_rt_c47 && !v3_rt_c38 && g_router_16x16 && big_rt_v3 && c->layer < 40 && M <= g_router_16x16_max;
    const int big_rt_v2 = !big_rt_v3 && g_router_big_v2 && M > PL_MAX_M;
    const Dsv41Launch rt_key = {.kernel = K_ROUTER, .layer = c->layer, .M = M};
    const int rt_m1024 = dsv41_launch_router_m1024(&rt_key);
    const uint32_t rt_wgs = rt_m1024 ? rt_m1024_wgs(rt_m1024, M) :
                            v6f_rt_r7 ? cdiv(M, 64u) * 32u :
                            rt_s8 ? cdiv(M, 64u) * 96u :
                            (r6m17_rt || v6_rt_r2 || v5_rt_c47) ? cdiv(M, 16u) * (E / 48u) :
                            v5_rt_c51 ? cdiv(M, 16u) * (E / 16u) :
                            v3_rt_c38 ? cdiv(M, 16u) * (E / 32u) :
                            (fast_rt || v3_rt_c15 || big_rt_16) ? cdiv(M, 16u) * (E / 16u) :
                            (big_rt_v3 || big_rt_v2) ? cdiv(M, 32u) * (E / 32u) :
                            (E / 32u) * 8u * dsv41_slabs(M);
    Dsv41Launch *rt = emit(c, M <= 16 ? K_ROUTER_M16 : K_ROUTER, rt_wgs, RD(B_XN, B_COUNTERS),
                           WR(B_ROUTER_PART, B_TOPK_IDS, B_TOPK_W, B_TASKS));
    if (rt) {
        rt->wt = W_ROUTER;
        if (rt_m1024) { rt->lds = rt_m1024 == 4 ? PL_RT_R4_LDS : PL_RT_P_LDS; if (rt_m1024 != 4) rt->cluster = PL_RT_P_CLUSTER; }
        else if (v6f_rt_r7) { rt->lds = PL_V6F_RT_R7_LDS; rt->cluster = PL_V6F_RT_R7_CLUSTER; }
        else if (rt_s8) { rt->lds = PL_RT_S8_LDS; rt->cluster = PL_RT_S8_CLUSTER; }
        else if (r6m17_rt) rt->lds = PL_R6M17_LDS;
        else if (v6_rt_r2) rt->lds = PL_V6_RT_R2_LDS;
        else if (v5_rt_c47) rt->lds = PL_V5_RT_C47_LDS;
        else if (v5_rt_c51) rt->lds = PL_V5_RT_C51_LDS;
        else if (fast_rt) rt->lds = router_fast_lds(rt);
        else if (v3_rt_c38) rt->lds = PL_V3_RT_C38_LDS;
        else if (v3_rt_c15) rt->lds = PL_V3_RT_C15_LDS;
        else if (big_rt_16) rt->lds = PL_ROUTER_16X16_LDS;
        else if (big_rt_v3) rt->lds = router_v3_lds(rt);
        else if (big_rt_v2) rt->lds = PL_ROUTER_BIG_V2_LDS;
    }
    const int target_over = c->p->n > 0 && c->p->l[0].M > PL_MAX_M;
    const int split_mix   = (c->p->flags & PL_EARLY_END_MIXED) != 0;
    const int fuse_small = (c->p->flags & PL_FUSE_SHARED) &&
        (!(g_draft_fuse_sh || g_moe_dn_sh_m384 || split_mix) ? 1 : (M <= PL_MAX_M && (c->layer < PL_LAYERS || g_draft_fuse_sh || !target_over)));
    if (fuse_small) {
        /* shared expert = tasks n_tasks..n_tasks+ceil(M/16)-1 of the routed GU/DN */
        const uint32_t sh_t = dsv41_shared_tasks(M);
        const uint32_t t = max_tasks + sh_t;
        const int bn96    = g_gu_bn96 && M <= PL_GU_BN96_MAX_M;
        const int sh2_v5  = g_gu_sh2 && M >= PL_GU_SH2_MIN_M && M <= PL_GU_SH2_SPLIT_M;
        const int sh2_w15 = g_gu_sh2 && M > PL_GU_SH2_SPLIT_M && M <= PL_GU_SH2_MAX_M;
        const int mid     = !g_gu_sh2 && g_gu_mid && M >= PL_GU_MID_MIN_M && M <= PL_MAX_M;
        const uint32_t gu_wgs = (sh2_v5 || sh2_w15) ? (sh_t * 18u + max_tasks * 3u)
                              : (bn96 || mid)       ? (sh_t * 18u + max_tasks * 6u)
                              : (t * 18u);
        Dsv41Launch *g = emit(c, K_MOE_GU_SH, gu_wgs, RD(B_XQ, B_TASKS), WR(B_MOE_ACT));
        if (g) {
            g->wt = W_MOE_GU; g->wt2 = W_SH8_GU;
            if (bn96)         { g->block = PL_GU_BN96_BLOCK; g->lds = PL_GU_BN96_LDS; }
            else if (sh2_v5)  { g->block = PL_GU_SH2_BLOCK;  g->lds = PL_GU_SH2_V5_LDS; }
            else if (sh2_w15) { g->block = PL_GU_SH2_BLOCK;  g->lds = PL_GU_SH2_W15_LDS; }
            else if (mid)     { g->block = PL_GU_MID_BLOCK;  g->lds = PL_GU_MID_LDS; }
        }
        if (!(c->p->flags & PL_FUSE_ZERO)) zero(c, B_MOE_OUT, 4u * M * DIM);
        if (M > 16) {
            /* M > 16: Mode 2 atomic f32 + K_AR_PUSH instead of the Mode 3 serial 1-row push */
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
    if (v3_sh_gu_runs(M)) {
        gemm_v3(c, K_GEMM_V3_SH_GU, W_SH_GU, 1, 2 * SH_N, DIM, B_XQ, B_SH_ACT);
    } else {
        const int c512_sh = c512_pick(W_SH_GU, M, c->p->flags, c->layer);
        if (c512_sh >= 0) gemm_c512(c, c512_sh, W_SH_GU, 1, 2 * SH_N, DIM, B_XQ, B_SH_GU);
        else if (k4_runs(W_SH_GU, M, c->layer)) gemm_k4(c, W_SH_GU, 1, 2 * SH_N, DIM, B_XQ, B_SH_GU);
        else gemm(c, W_SH_GU, 1, 2 * SH_N, DIM, B_XQ, B_SH_GU);
        consume_zero(c, emit(c, K_SWIGLU, M, RD(B_SH_GU), WR(B_SH_ACT)));
    }
    const int dn_sh_m384 = g_moe_dn_sh_m384 && (c->p->flags & PL_FUSE_SHARED) && c->layer < PL_LAYERS &&
                           M > PL_MAX_M && M <= PL_MOE_DN_SH_M384_MAX_M && g_dn_big && g_moe_dn_v4r1 && g_c64_v4;
    if (!dn_sh_m384) {
        const int m1024_shdn = gemm_m1024_k128_pick(W_SH_DN, M, c->p->flags);
        if (v3_sh_dn_runs(M)) gemm_v3(c, K_GEMM_V3_SH_DN, W_SH_DN, 1, DIM, SH_KP, B_SH_ACT, B_SH_OUT);
        else if (m1024_shdn >= 0) gemm_m1024(c, m1024_shdn, W_SH_DN, 1, DIM, SH_KP, B_SH_ACT, B_SH_OUT);
        else if (k4_runs(W_SH_DN, M, c->layer)) gemm_k4(c, W_SH_DN, 1, DIM, SH_KP, B_SH_ACT, B_SH_OUT);
        else gemm(c, W_SH_DN, 1, DIM, SH_KP, B_SH_ACT, B_SH_OUT);
    }
    const int big_gu = g_gu_big && (M > PL_MAX_M || (g_moe_gu_v6c_real && M >= PL_V6C_GU_MIN_M));
    const int r32_gu = g_moe_gu_r32 && big_gu && M >= PL_GU_R32_MIN_M && M <= PL_GU_R32_MAX_M;
    const int v6c_s2nb2 = g_moe_gu_v6c_real && big_gu && M > PL_V6C_GU_NB3_MAX_M && M <= PL_V6C_GU_S2NB2_MAX_M;
    const int v6c_s1nb3 = !r32_gu && g_moe_gu_v6c_real && big_gu && gu_s1nb3_rows(M);
    const int v6c_s2nb3 = !r32_gu && g_moe_gu_v6c_real && big_gu && gu_s2nb3_rows(M);
    const int v5_gu_nb3 = g_c64_v5 && big_gu && (g_moe_gu_v6c_real ? (M >= PL_V6C_GU_MIN_M && M <= PL_V6C_GU_NB3_MAX_M)
                                                                   : (M > PL_MAX_M && M <= PL_V5_GU_NB3_MAX_M));
    const int v5_gu_nb2 = !g_moe_gu_v6c_real && g_c64_v5 && big_gu && M > PL_V5_GU_NB3_MAX_M && M <= PL_V5_GU_NB2_MAX_M;
    const int v4_gu  = !r32_gu && !v6c_s1nb3 && !v6c_s2nb3 && !v5_gu_nb2 && g_c64_v4 && big_gu && M > PL_V4_GU_V3_MAX_M;
    const int n32_gu = r32_gu || v6c_s2nb2 || v6c_s1nb3 || v6c_s2nb3 || v5_gu_nb3 || v5_gu_nb2 || v4_gu;
    Dsv41Launch *gu = emit(c, K_MOE_GU, max_tasks * (n32_gu ? PL_V4_GU_WGS : big_gu ? dsv41_gu_big_wgs() : 18u), RD(B_XQ, B_TASKS), WR(B_MOE_ACT));   /* max grid, early exit */
    if (gu) {
        gu->wt = W_MOE_GU;
        if (big_gu) {
            gu->block = PL_GU_BIG_BLOCK;
            gu->lds = r32_gu ? PL_GU_R32_LDS : v6c_s2nb2 ? PL_V6C_GU_S2NB2_LDS : v6c_s1nb3 ? PL_V6C_GU_S1NB3_LDS : v6c_s2nb3 ? PL_V6C_GU_S2NB3_LDS
                    : v5_gu_nb3 ? PL_V5_GU_NB3_LDS : v5_gu_nb2 ? PL_V5_GU_NB2_LDS
                    : v4_gu ? PL_V4_GU_LDS : dsv41_gu_big_lds();
        }
    }
    if (!(c->p->flags & PL_FUSE_ZERO)) zero(c, B_MOE_OUT, 4u * M * DIM);
    const int fuse_moe_small = (c->p->flags & PL_FUSE_MOE) && M <= 16 &&
        (!(g_draft_fuse_sh || g_moe_dn_sh_m384 || split_mix) ? 1 : (c->layer < PL_LAYERS || g_draft_fuse_sh || !target_over));
    if (fuse_moe_small) {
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
    if (dn_sh_m384) {
        const uint32_t tt = max_tasks + dsv41_shared_tasks(M);
        Dsv41Launch *l = emit(c, K_MOE_DN_SH, tt * 10u, RD(B_MOE_ACT, B_TASKS, B_SH_ACT), WR(B_MOE_OUT));
        if (!l) return -1;
        l->acc = 1; l->wt = W_MOE_DN; l->wt2 = W_SH8_DN;
        l->block = PL_MOE_DN_SH_M384_BLOCK; l->lds = PL_MOE_DN_SH_M384_LDS;
        return push(c, B_MOE_OUT, 0);
    }
    const int big_dn = g_dn_big && (M > PL_MAX_M || (g_moe_dn_v6c_lowm && M >= PL_V6C_DN_MIN_M));
    Dsv41Launch *l = emit(c, K_MOE_DN, max_tasks * (big_dn ? 10u : 80u), RD(B_MOE_ACT, B_TASKS), WR(B_MOE_OUT));
    if (l) {
        l->acc = 1; l->wt = W_MOE_DN;                                        /* DN mode 2: f32 atomics */
        if (big_dn) { l->block = PL_DN_BIG_BLOCK; l->lds = dsv41_dn_big_lds(); }
    }
    return -1;
}

int dsv41_plan_step_split(Dsv41Plan *p, uint32_t M_hi, uint32_t M_lo, uint32_t flags) {
    /* big steps: no logits (mid-prefill), or logits on every row (plain decode: K_HEAD + exchange _big);
     * the seed head indexes rows in 8 bits and serves <= 16 run ends (at M_lo when split) */
    if (!M_hi || !M_lo || M_lo > M_hi || M_hi > PL_MAX_M_BIG) return -1;
    if ((flags & PL_EARLY_END) && (M_lo < M_hi || (flags & PL_EARLY_END_MIXED))) return -1;
    if (M_lo < M_hi) flags |= PL_EARLY_END_MIXED;
    else if (flags & PL_EARLY_END_MIXED) return -1;
    if (M_lo > PL_MAX_M && (flags & PL_SEED_HEAD) && !(flags & PL_MID_PREFILL)) return -1;
    if ((flags & PL_FUSE_SHARED) && !(flags & PL_FUSE_MOE)) return -1;   /* the shared tasks ride the mode-3 push */
    Ctx c = {p, M_hi, 0, PL_LAYERS, 0, M_lo};
    p->n = 0;
    p->n_allreduce = 0;
    p->flags = flags;
    for (int i = 0; i < B_COUNT; ++i) p->zero_at_init[i] = 0;
    p->zero_at_init[B_LOGIT_TOP] = 1;    /* the greedy head accumulates; the exchange clears it */
    p->zero_at_init[B_MOE_SYNC] = (uint8_t)g_moe_mono;
    p->zero_at_init[B_SEL_SYNC] = (uint8_t)g_select1;
    if (flags & PL_FUSE_ZERO) {          /* decided up front: a consumer must know before the producer runs */
        static const uint8_t acc_bufs[] = {B_QKV_A, B_Q_B, B_WO_A_OUT, B_PARTIAL, B_SH_GU, B_SH_OUT, B_MOE_OUT};
        for (unsigned i = 0; i < sizeof acc_bufs; ++i) p->zero_at_init[acc_bufs[i]] = 1;
    }
    Stream st = {B_S0, B_COEF0};
    /* prologue: embedding (vocab shard) -> all-reduce -> first seam (identity pre, stream = 4 copies) */
    emit(&c, K_EMBED, M_hi, RD(B_TOKENS), WR(B_PARTIAL));
    int slot = push(&c, B_PARTIAL, 0);
    for (int L = 0; L < PL_LAYERS && !c.err; ++L) {
        c.layer = (uint16_t)L;
        c.sub = 0;
        if (L == 0) seam(&c, &st, slot, 1, 0);
        else if (dsv41_layer_engram(L)) seam_engram(&c, &st, slot);
        else seam(&c, &st, slot, 0, 0);
        if (L >= 37) emit(&c, K_TAP, 10 * c.M, RD((uint8_t)st.S), WR(B_TAP_X));   /* DSpark tap on layer entry */
        attention(&c, L);
        if (flags & PL_FUSE_EPI) slot = push_wob(&c);    /* EPI_PUSH on the wo_b GEMM just emitted */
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
    const uint32_t mh = c.M;
    const int sh = (flags & PL_SEED_HEAD) && mh > 16;   /* <= 16 run ends instead of mh rows */
    const int head_v3 = !sh && g_c64_v3 && mh >= PL_V3_MIN_M && mh <= (g_c64_v5 ? PL_V5_HEAD_MAX_M : PL_V3_HEAD_MAX_M);
    Dsv41Launch *h = emit(&c, sh ? K_SEED_HEAD : mh <= 16 ? K_HEAD16 : K_HEAD,
                          sh ? 2020u : head_v3 ? 505u * cdiv(mh, 192u) : 2020u * cdiv(mh, mh <= 16 ? 16 : 48),
                          RD(B_XN), WR(B_LOGIT_TOP));
    if (h) {
        h->acc = 1;
        if (head_v3) { h->block = PL_V3_HEAD_BLOCK; h->lds = PL_V3_HEAD_LDS; }
    }
    h = emit(&c, K_TOP_EXCHANGE, 1, RD(B_LOGIT_TOP), WR(B_TOP_IDS,B_DTBOX,B_DERR));       /* clears LOGIT_TOP */
    if (h) { h->zrd = 1; h->epi = (uint8_t)sh; }      /* epi 1: rows = the T run ends (compact) */
    return c.err;
}

int dsv41_plan_step(Dsv41Plan *p, uint32_t M, uint32_t flags) {
    return dsv41_plan_step_split(p, M, M, flags);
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
                                         dsv41_kernel_is_c512(l->kernel) || l->kernel == K_GEMM_WOB_128X160 || l->kernel == K_GEMM_V3_K1_WOB ||
                                         l->kernel == K_GEMM_V5_M64N64));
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
        if (g_wob_push == 1)      /* f32 into B_PARTIAL, nothing else */
            return l->n_rd == 1 && l->n_wr == 1 && l->rd[0] == B_WO_B_X && l->wr[0] == B_PARTIAL && l->wl == l->layer && l->wt2 == W_NONE &&
                   !l->zrd && !l->epi_zero && l->lamport_slot == 0xFFFF;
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
    uint32_t acc_m[B_COUNT] = {0};
    uint32_t slot_m[PL_LAMPORT_SLOTS] = {0};
    for (int i = 0; i < B_COUNT; ++i)
        st[i] = is_external(i) ? DATA : p->zero_at_init[i] ? ZEROED : UNSET;
    if (p->n && p->n<=PL_MAX_LAUNCH && p->l[p->n-1].kernel==K_DKV) st[B_DDEST]=DATA;
    int last_push_slot = -1;
    if (p->n > PL_MAX_LAUNCH) { *why = "launch count above PL_MAX_LAUNCH"; return 1; }
    if ((p->flags & PL_EARLY_END) && (p->flags & PL_EARLY_END_MIXED)) {
        *why = "PL_EARLY_END and PL_EARLY_END_MIXED are mutually exclusive"; return 1;
    }
    const int is_split = (p->flags & PL_EARLY_END_MIXED) != 0;
    const uint32_t stop_l = dsv41_early_end_layer();
    const uint32_t m_hi = p->n ? p->l[0].M : 0u;
    uint32_t m_lo = 0u;
    int after_cut = 0;
    int in_draft = 0;
    for (uint32_t i = 0; i < p->n; ++i) {
        const Dsv41Launch *l = &p->l[i];
        if (i && (l->kernel == K_ADVANCE || l->kernel == K_DNORM || l->kernel == K_DKV || l->kernel == K_GEMM_V3_DPROJ || l->kernel == K_GEMM_DPROJ_WK || l->wt == W_DPROJ))
            in_draft = 1;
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
        const uint32_t kmax = (l->kernel == K_GEMM_V3_K1_WOB && g_c64_v5) ? PL_V5_GEMM_MAX_M
                            : dsv41_launch_moe_dn_sh_m384(l) ? PL_MOE_DN_SH_M384_MAX_M
                            : dsv41_launch_big(l) ? big_max_m(l) : k->max_m;
        if (l->M > kmax || (l->kernel == K_ADVANCE && l->grid_wgs > 192)) {
            *why = "M above the kernel limit"; return (int)i + 1;
        }
        if (l->kernel == K_MOE_DN && l->epi == 3 && l->M > PL_MAX_M) {   /* push_M is 1..96 */
            *why = "MoE DN push above its rows"; return (int)i + 1;
        }
        if (l->M > PL_MAX_M && (p->flags & PL_SEED_HEAD) && !(p->flags & PL_MID_PREFILL) &&
            (!is_split || after_cut || l->kernel == K_SEED_HEAD)) {
            *why = "big step with the seed head"; return (int)i + 1;
        }
        if (a && l->M > a->max_m) { *why = "M above the arena capacity"; return (int)i + 1; }
        if (l->n_rd > PL_MAX_RW || l->n_wr > PL_MAX_RW) { *why = "bad buffer count"; return (int)i + 1; }
        if (l->lamport_slot != 0xFFFF && l->lamport_slot >= PL_LAMPORT_SLOTS) { *why = "bad Lamport slot"; return (int)i + 1; }
        if (l->kernel == K_AR_PUSH && l->lamport_slot >= PL_LAMPORT_SLOTS) { *why = "push without a slot"; return (int)i + 1; }
        if (l->kernel == K_AR_PUSH && l->grid_wgs != dsv41_ar_push_wgs(l)) { *why = "ar_push grid differs from its kernel"; return (int)i + 1; }
        if (l->kernel == K_INDEX_H32 && l->epi) {
            if (l->epi == 1u) {
                if (!dsv41_launch_h32_v4(l) || l->lds != 0u || l->cluster > 1u || l->round != 0u) {
                    *why = "index_h32 v4 p2 block, LDS, cluster or round differs from blob"; return (int)i + 1;
                }
            } else if (l->epi == 2u) {
                if (!dsv41_launch_scorer_mqa(l) || !dsv41_layer_owner(l->layer) || l->cluster > 1u || l->round != 0u || !l->grid_wgs) {
                    *why = "index_h32 scorer_mqa layer, block, LDS, cluster, grid or round differs from blob"; return (int)i + 1;
                }
            } else {
                *why = "index_h32 unexpected epi tag"; return (int)i + 1;
            }
        }
        if (l->kernel == K_SELECT1) {
            const int src20 = l->layer == 20;
            const uint32_t cap_m = a ? a->max_m : 0u;   /* 0: the row limit */
            if (!g_select1) { *why = "select1 launch with the switch off"; return (int)i + 1; }
            if (g_c64_v4) {
                const uint32_t fl_lds = g_select_w3 ? PL_W3_SEL2_FILTER_LDS : PL_V4_SEL2_FILTER_LDS;
                const uint32_t rt_lds = g_select_w3 ? PL_W3_SEL2_ROOT_LDS : PL_V4_SEL2_ROOT_LDS;
                const int w3_full = g_select_w3_full && g_select_mixed && g_select_w3;
                if (l->round == 0u || (w3_full && l->round == 2u)) {
                    if (l->M > dsv41_select1_max() || l->block != PL_SEL1_BLOCK || l->lds != fl_lds ||
                        !l->grid_wgs || l->grid_wgs > dsv41_select1_max_wgs(cap_m) || l->cluster > 1) {
                        *why = "select2_v4 filter block, LDS, grid or cluster differs from blob"; return (int)i + 1;
                    }
                    if (!dsv41_layer_indexes(l->layer) || !l->acc || l->epi_zero || l->zrd || l->lamport_slot != 0xFFFF) {
                        *why = "select2_v4 filter layer or zero flags"; return (int)i + 1;
                    }
                    if (l->n_rd != 1 || l->rd[0] != B_IDX_SCORE || l->n_wr != 2 || l->wr[0] != B_SEL_SYNC || l->wr[1] != B_SEL_PAIRS) {
                        *why = "select2_v4 filter buffers"; return (int)i + 1;
                    }
                    if (i + 1 >= p->n || p->l[i + 1].kernel != K_SELECT1 || p->l[i + 1].round != 1u ||
                        p->l[i + 1].layer != l->layer || p->l[i + 1].M != l->M) {
                        *why = "select2_v4 filter without paired root launch"; return (int)i + 1;
                    }
                } else if (l->round == 1u) {
                    const uint32_t max_roots = 2u * l->M;   /* M above the limit is refused in the next line */
                    if (l->M > dsv41_select1_max() || l->block != PL_SEL1_BLOCK || l->lds != rt_lds ||
                        !l->grid_wgs || l->grid_wgs > max_roots || l->cluster > 1) {
                        *why = "select2_v4 root block, LDS, grid or cluster differs from blob"; return (int)i + 1;
                    }
                    if (!dsv41_layer_indexes(l->layer) || l->acc || l->epi_zero || l->zrd != 1u || l->lamport_slot != 0xFFFF) {
                        *why = "select2_v4 root layer or zero flags"; return (int)i + 1;
                    }
                    if (l->n_rd != (l->layer > 20 ? 4 : 3) || l->rd[0] != B_SEL_SYNC || l->rd[1] != B_SEL_PAIRS ||
                        l->rd[2] != B_IDX_SCORE || (l->layer > 20 && l->rd[3] != B_IDX_CAND) ||
                        l->n_wr != 1 + src20 || l->wr[0] != B_TOPK || (src20 && l->wr[1] != B_IDX_CAND)) {
                        *why = "select2_v4 root buffers"; return (int)i + 1;
                    }
                    if (!i || p->l[i - 1].kernel != K_SELECT1 ||
                        !(p->l[i - 1].round == 0u || (w3_full && p->l[i - 1].round == 2u)) ||
                        p->l[i - 1].layer != l->layer || p->l[i - 1].M != l->M) {
                        *why = "select2_v4 root without preceding filter launch"; return (int)i + 1;
                    }
                } else {
                    *why = "select2_v4 unexpected round"; return (int)i + 1;
                }
            } else {
                if (l->M > dsv41_select1_max() || l->block != PL_SEL1_BLOCK || l->lds != PL_SEL1_LDS ||
                    !l->grid_wgs || l->grid_wgs > dsv41_select1_max_wgs(cap_m) || l->cluster > 1) {
                    *why = "select1 block, LDS, grid or cluster differs from blob"; return (int)i + 1;
                }
                if (!dsv41_layer_indexes(l->layer) || !l->acc || !l->epi_zero || l->zrd || l->round || l->lamport_slot != 0xFFFF) {
                    *why = "select1 layer or zero flags"; return (int)i + 1;
                }
                if (l->n_rd != (l->layer > 20 ? 2 : 1) || l->rd[0] != B_IDX_SCORE || (l->layer > 20 && l->rd[1] != B_IDX_CAND) ||
                    l->n_wr != 3 + src20 || l->wr[0] != B_SEL_SYNC || l->wr[1] != B_SEL_PAIRS || l->wr[2] != B_TOPK ||
                    (src20 && l->wr[3] != B_IDX_CAND)) {
                    *why = "select1 buffers"; return (int)i + 1;
                }
            }
            if (a && (a->size[B_SEL_SYNC] < dsv41_select1_sync_bytes(a->max_m) ||
                      a->size[B_SEL_PAIRS] < dsv41_select1_pairs_bytes(a->max_m))) {
                *why = "select1 buffers not in the arena"; return (int)i + 1;
            }
        } else for (int j = 0; j < l->n_rd + l->n_wr; ++j) {
            const int buf = j < l->n_rd ? l->rd[j] : l->wr[j - l->n_rd];
            if (buf == B_SEL_SYNC || buf == B_SEL_PAIRS) { *why = "select1 buffer used by another kernel"; return (int)i + 1; }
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
            if (sh && !(p->flags & PL_FUSE_SHARED)) { *why = "fused shared MoE launch without PL_FUSE_SHARED"; return (int)i + 1; }
            const uint32_t t=l->layer>=40?draft_tasks(l->M):dsv41_moe_tasks_bound(l->M);
            const uint32_t sh_t = sh ? dsv41_shared_tasks(l->M) : 0u;
            const uint32_t tt = t + sh_t;
            const int big_gu = l->kernel == K_MOE_GU && dsv41_launch_big(l);
            const int r32_gu = dsv41_launch_moe_gu_r32(l);
            const int v6c_s2nb2 = dsv41_launch_moe_gu_v6c_s2nb2(l);
            const int v6c_s1nb3 = dsv41_launch_moe_gu_v6c_s1nb3(l);
            const int v6c_s2nb3 = dsv41_launch_moe_gu_v6c_s2nb3(l);
            const int v5_gu_nb3 = dsv41_launch_moe_gu_v5_nb3(l);
            const int v5_gu_nb2 = dsv41_launch_moe_gu_v5_nb2(l);
            const int v4_gu  = dsv41_launch_moe_gu_v4(l);
            const int n32_gu = r32_gu || v6c_s2nb2 || v6c_s1nb3 || v6c_s2nb3 || v5_gu_nb3 || v5_gu_nb2 || v4_gu;
            const int big_dn = l->kernel == K_MOE_DN && dsv41_launch_big(l);
            const int bn96_gu = dsv41_launch_gu_bn96(l), mid_gu = dsv41_launch_gu_mid(l);
            const int sh2_v5_gu = dsv41_launch_gu_sh2_v5(l), sh2_w15_gu = dsv41_launch_gu_sh2_w15(l);
            const int sh2_gu = sh2_v5_gu || sh2_w15_gu;
            if (l->kernel == K_MOE_GU &&
                (l->block != (big_gu ? PL_GU_BIG_BLOCK : dsv41_kernels[K_MOE_GU].block) ||
                 l->lds != (r32_gu ? PL_GU_R32_LDS : v6c_s2nb2 ? PL_V6C_GU_S2NB2_LDS : v6c_s1nb3 ? PL_V6C_GU_S1NB3_LDS : v6c_s2nb3 ? PL_V6C_GU_S2NB3_LDS
                          : v5_gu_nb3 ? PL_V5_GU_NB3_LDS : v5_gu_nb2 ? PL_V5_GU_NB2_LDS
                          : v4_gu ? PL_V4_GU_LDS : big_gu ? dsv41_gu_big_lds() : dsv41_kernels[K_MOE_GU].lds))) {
                *why = "MoE GU block or LDS differs from blob"; return (int)i + 1;
            }
            if (r32_gu && l->cluster > 1u) {
                *why = "MoE GU r32 cluster differs from blob"; return (int)i + 1;
            }
            if (l->kernel == K_MOE_GU_SH &&
                (l->block != (bn96_gu ? PL_GU_BN96_BLOCK : sh2_gu ? PL_GU_SH2_BLOCK : mid_gu ? PL_GU_MID_BLOCK : dsv41_kernels[K_MOE_GU_SH].block) ||
                 l->lds != (bn96_gu ? PL_GU_BN96_LDS : sh2_v5_gu ? PL_GU_SH2_V5_LDS : sh2_w15_gu ? PL_GU_SH2_W15_LDS : mid_gu ? PL_GU_MID_LDS : dsv41_kernels[K_MOE_GU_SH].lds))) {
                *why = "MoE GU SH block or LDS differs from blob"; return (int)i + 1;
            }
            if (sh2_gu && l->cluster > 1u) {
                *why = "MoE GU SH2 cluster differs from blob"; return (int)i + 1;
            }
            if (l->kernel == K_MOE_DN &&
                (l->block != (big_dn ? PL_DN_BIG_BLOCK : dsv41_kernels[K_MOE_DN].block) ||
                 l->lds != (big_dn ? dsv41_dn_big_lds() : dsv41_kernels[K_MOE_DN].lds) ||
                 (big_dn && l->epi != 0))) {
                *why = "MoE DN block, LDS or epi differs from blob"; return (int)i + 1;
            }
            const int dn_sh_m384 = dsv41_launch_moe_dn_sh_m384(l);
            if (l->kernel == K_MOE_DN_SH) {
                if (dn_sh_m384) {
                    if (!(g_dn_big && g_moe_dn_v4r1 && g_c64_v4) ||
                        l->block != PL_MOE_DN_SH_M384_BLOCK || l->lds != PL_MOE_DN_SH_M384_LDS ||
                        l->cluster > 1u || l->epi != 0u || l->lamport_slot != 0xFFFF ||
                        l->wt != W_MOE_DN || l->wt2 != W_SH8_DN || !l->acc ||
                        l->n_rd != 3 || l->rd[0] != B_MOE_ACT || l->rd[1] != B_TASKS || l->rd[2] != B_SH_ACT ||
                        l->n_wr != 1 || l->wr[0] != B_MOE_OUT) {
                        *why = "MoE DN SH m384 block, LDS, cluster, epi or buffers differ from blob"; return (int)i + 1;
                    }
                } else if (l->block != dsv41_kernels[K_MOE_DN_SH].block ||
                           l->lds != dsv41_kernels[K_MOE_DN_SH].lds) {
                    *why = "MoE DN SH block or LDS differs from blob"; return (int)i + 1;
                }
            }
            const uint32_t want_wgs = sh2_gu ? (sh_t * 18u + t * 3u) :
                bn96_gu || mid_gu ? (sh_t * 18u + t * 6u) :
                tt * (n32_gu ? PL_V4_GU_WGS : big_gu ? dsv41_gu_big_wgs() : (big_dn || dn_sh_m384) ? 10u : (l->kernel == K_MOE_GU || l->kernel == K_MOE_GU_SH ? 18u : 80u));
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
            {
                const int k16 = l->kernel == K_GEMM_K16, bit = k8_bit(l->wt);
                if (!(g_gemm_k8 & bit) || l->M > 16u || k16 != ((bit & (8 | 16)) != 0)) { *why = "gemm_k8 unexpected M, weight or disabled"; return (int)i + 1; }
                if ((l->g_n % 32u) != 0u || l->g_ks != 1u) { *why = "gemm_k8 requires N % 32 == 0 and ks=1"; return (int)i + 1; }
                if (k16 && l->epi != 0u && l->epi != 1u) { *why = "gemm_k16 allows only EPI_NONE / EPI_PUSH"; return (int)i + 1; }
                if (!k16 && l->epi == 0u) { *why = "gemm_k8 (16x32) is selected only for fused-epilogue weights"; return (int)i + 1; }
                if (l->block != PL_GEMM_K8_BLOCK || l->lds != (k16 ? PL_GEMM_K16_LDS : PL_GEMM_K8_LDS)) { *why = "gemm_k8 block or LDS differs from blob"; return (int)i + 1; }
                if (l->grid_wgs != l->g_g * l->g_n / (k16 ? 16u : 32u)) { *why = "gemm_k8 grid mismatch"; return (int)i + 1; }
            }
        }
        if (dsv41_kernel_is_tdm(l->kernel)) {
            const Dsv41GemmTdm *t = &dsv41_gemm_tdm[l->kernel - K_GEMM_TDM0];
            const int slot = ws_n32k4_slot(t->wt);
            if (slot < 0 || !((g_gemm_tdm >> slot) & 1) || l->wt != t->wt || l->M < t->min_m || l->M > t->max_m) { *why = "gemm_tdm unexpected M, weight or disabled"; return (int)i + 1; }
            if (l->g_n != tdm_n(t->wt) || l->g_g != (t->wt == W_WO_A ? WOA_G : 1u) || l->g_ks != 1u || l->g_flags || l->acc) { *why = "gemm_tdm shape, ks or layout flags"; return (int)i + 1; }
            if (l->g_kp != (t->wt == W_WQKV_A ? DIM : t->wt == W_WQ_B ? QLORA : t->wt == W_WO_A ? WOA_K : WOB_K)) { *why = "gemm_tdm shape, ks or layout flags"; return (int)i + 1; }
            if (l->epi != (t->wt == W_WO_B && g_wob_push == 1 ? 0 : tdm_epi(t->wt))) { *why = "gemm_tdm epilogue differs from its weight"; return (int)i + 1; }
            if (l->block != t->block || l->lds != t->lds || l->cluster != (t->cluster > 1 ? t->cluster : 0)) { *why = "gemm_tdm block, LDS or cluster differs from the table"; return (int)i + 1; }
            if (!tdm_io_ok(l)) { *why = "gemm_tdm buffers, weight layer, slot or zero flags"; return (int)i + 1; }
            if (t->wt == W_WO_B && g_wob_push == 1 && (i + 1 >= p->n || p->l[i + 1].kernel != K_AR_PUSH || p->l[i + 1].M != l->M || p->l[i + 1].n_rd != 1 || p->l[i + 1].rd[0] != B_PARTIAL)) {
                *why = "gemm_tdm WO_B without its push launch"; return (int)i + 1;
            }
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
            if (dsv41_launch_tg4c(l) && (l->cluster != 10 || l->block != (dsv41_launch_seam_s4(l) ? PL_SEAM_S4_BLOCK : 256u) || l->grid_wgs != 10u*((l->M+3)/4))) {
                *why = "seam tg4c requires ten workgroups of 256 (s4: 288) threads per four tokens"; return (int)i + 1;
            }
            const int s16 = dsv41_launch_seam16_bf16(l) ? dsv41_launch_seam16_bf16(l) : dsv41_launch_seam16(l);
            if (s16) {
                const uint32_t want_blk = s16 == 5 ? PL_SEAM16_N5_BLOCK   : PL_SEAM16_N2_BLOCK;
                const uint32_t want_cl  = s16 == 5 ? PL_SEAM16_N5_CLUSTER : PL_SEAM16_N2_CLUSTER;
                const uint32_t want_lds = s16 == 5 ? PL_SEAM16_N5_LDS     : PL_SEAM16_N2_LDS;
                if (l->block != want_blk || l->cluster != want_cl || l->lds != want_lds ||
                    l->grid_wgs != cdiv(l->M, 16u) * want_cl ||
                    l->n_rd != 4 || l->n_wr != 7 || (l->wt != W_HC_ATTN && l->wt != W_HC_FFN)) {
                    *why = "seam16 block, cluster, LDS, grid or ordinary seam shape differs from blob"; return (int)i + 1;
                }
            } else if (l->kernel == K_HC_SEAM && (l->block == PL_SEAM16_N5_BLOCK || l->lds == PL_SEAM16_N5_LDS || l->lds == PL_SEAM16_N2_LDS)) {
                *why = "seam16 launch geometry without seam16 ordinary seam match"; return (int)i + 1;
            }
            if (dsv41_launch_seam_wide(l) && (l->cluster || l->block != 256 || l->grid_wgs != 10u*dsv41_seam_groups(l->M) ||
                l->n_wr != 7 || (l->wt != W_HC_ATTN && l->wt != W_HC_FFN))) {
                *why = "seam wide needs the tg8 or tg16 grid and full mixes"; return (int)i + 1;
            }
            if (l->cluster > 1 && !dsv41_kernel_has_tg1(l->kernel) && !dsv41_kernel_is_tdm(l->kernel) && !dsv41_kernel_is_c512(l->kernel) && !dsv41_kernel_is_gemm_m1024(l->kernel) && !dsv41_kernel_is_engram_bigm(l->kernel) && l->kernel != K_GEMM_WOB_128X160 && l->kernel != K_GEMM_DPROJ_WK && l->kernel != K_GEMM_ENG_N224 && !dsv41_kernel_is_v3_cl6(l->kernel) && !dsv41_launch_router_v6f_r7(l) && !dsv41_launch_router_m1024(l) && !dsv41_launch_router_s8(l)) { *why = "cluster packet for a kernel without a cluster build"; return (int)i + 1; }
            for (int j = 0; j < l->n_rd + l->n_wr; ++j)
                if ((j < l->n_rd ? l->rd[j] : l->wr[j - l->n_rd]) == B_GEMM_PART) { *why = "gemm_c8 partial buffer used by another kernel"; return (int)i + 1; }
        }
        if (dsv41_kernel_is_c512(l->kernel)) {
            const int slot = l->kernel - K_GEMM_C512_0;
            const C512Cfg *g = &C512_CFG[slot];
            if (c512_pick(l->wt, l->M, p->flags, l->layer) != slot) { *why = "gemm_c512 unexpected M, weight, variant or disabled"; return (int)i + 1; }
            const uint32_t want_g  = l->wt == W_WO_A ? WOA_G : l->wt == W_COMP ? (uint32_t)(dsv41_layer_ratio(l->layer) == 2 ? 2u : 1u) : 1u;
            const uint32_t want_n  = l->wt == W_WO_A ? WOA_N : l->wt == W_WQKV_A ? QKV_A : l->wt == W_SH_GU ? (2u * SH_N)
                                   : l->wt == W_WQ_B ? QB_N : l->wt == W_COMP ? HDIM : l->wt == W_DKV ? (3u * HDIM) : DIM;
            const uint32_t want_kp = l->wt == W_WO_A ? WOA_K : l->wt == W_WQ_B ? QLORA : l->wt == W_WO_B ? WOB_K : DIM;
            const uint8_t  want_ep = l->wt == W_WO_A ? 2u : l->wt == W_WQ_B ? 3u : l->wt == W_WO_B ? 1u : 0u;
            const uint8_t  want_gf = l->wt == W_COMP ? (uint8_t)(PL_G_PLANAR | PL_G_SHARED_X) : 0u;
            if (l->g_g != want_g || l->g_n != want_n || l->g_kp != want_kp || l->g_ks != 1u || l->g_flags != want_gf || l->acc || l->zrd) {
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
        if (dsv41_kernel_is_gemm_m1024(l->kernel)) {
            if (gemm_m1024_k128_pick(l->wt, l->M, p->flags) != l->kernel) { *why = "gemm_m1024 unexpected M, weight, variant or disabled"; return (int)i + 1; }
            const uint32_t want_n   = l->wt == W_WQ_B ? QB_N  : DIM;
            const uint32_t want_kp  = l->wt == W_WQ_B ? QLORA : SH_KP;
            const uint8_t  want_ep  = l->wt == W_WQ_B ? 3u    : 0u;
            const uint32_t want_lds = l->kernel == K_GEMM_M1024_64 ? PL_GEMM_M1024_LDS_64 : PL_GEMM_M1024_LDS_128;
            if (l->g_g != 1u || l->g_n != want_n || l->g_kp != want_kp || l->g_ks != 1u || l->g_flags || l->acc || l->zrd ||
                l->epi != want_ep || l->lamport_slot != 0xFFFF) {
                *why = "gemm_m1024 shape, ks, epilogue or flags"; return (int)i + 1;
            }
            if (l->block != PL_GEMM_M1024_BLOCK || l->lds != want_lds || l->cluster != PL_GEMM_M1024_CLUSTER ||
                l->grid_wgs != gemm_m1024_grid(l->kernel, l->g_g, l->g_n, l->M)) {
                *why = "gemm_m1024 block, LDS, cluster or grid differs from blob"; return (int)i + 1;
            }
        }
        if (dsv41_kernel_is_engram_bigm(l->kernel)) {
            if (engram_bigm_pick(l->M) != l->kernel || engram_n224_runs(l->M)) { *why = "engram_bigm unexpected M, variant or disabled"; return (int)i + 1; }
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
        if (l->kernel == K_GEMM_DPROJ_WK) {
            if (!dproj_wk_runs(l->M)) { *why = "dproj_wk unexpected M or disabled"; return (int)i + 1; }
            if (l->wt != W_DPROJ || l->g_g != 1u || l->g_n != PL_WIDEK_DPROJ_N || l->g_kp != PL_WIDEK_DPROJ_KP ||
                l->g_ks != 1u || l->g_flags || l->acc || l->zrd || l->epi != 0u || l->lamport_slot != 0xFFFF) {
                *why = "dproj_wk shape, ks, epilogue or flags"; return (int)i + 1;
            }
            if (l->block != PL_WIDEK_DPROJ_BLOCK || l->lds != PL_WIDEK_DPROJ_LDS ||
                l->cluster != PL_WIDEK_DPROJ_CLUSTER || l->grid_wgs != dproj_wk_grid(l->M)) {
                *why = "dproj_wk block, LDS, cluster or grid differs from blob"; return (int)i + 1;
            }
        }
        if (l->kernel == K_GEMM_ENG_N224) {
            if (!engram_n224_runs(l->M)) { *why = "engram_n224 unexpected M or disabled"; return (int)i + 1; }
            if (l->wt != W_ENG_WKV || l->g_g != 1u || l->g_n != PL_ENG_BIGM_N || l->g_kp != PL_ENG_BIGM_KP ||
                l->g_ks != 1u || l->g_flags || l->acc || l->zrd || l->epi != 0u || l->lamport_slot != 0xFFFF) {
                *why = "engram_n224 shape, ks, epilogue or flags"; return (int)i + 1;
            }
            const uint32_t want_cl = engram_n224_cluster(l->M);
            if (l->block != PL_WIDEK_ENG_BLOCK || l->lds != PL_WIDEK_ENG_LDS ||
                l->cluster != want_cl || l->grid_wgs != PL_WIDEK_ENG_N_CLUST * want_cl) {
                *why = "engram_n224 block, LDS, cluster or grid differs from blob"; return (int)i + 1;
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
            if (!k4_runs(l->wt, l->M, l->layer)) { *why = "gemm_k4 unexpected M, weight or disabled"; return (int)i + 1; }
            if ((l->g_n % 32u) != 0u || l->g_ks != 1u) { *why = "gemm_k4 requires N % 32 == 0 and ks=1"; return (int)i + 1; }
            if ((l->wt == W_WO_A || l->wt == W_WO_B || l->wt == W_WQ_B) && l->epi == 0u) { *why = "gemm_k4 WO_A/WO_B/WQ_B requires fused epi"; return (int)i + 1; }
            if ((l->wt == W_WQKV_A || l->wt == W_COMP || l->wt == W_SH_GU || l->wt == W_SH_DN) && l->epi != 0u) { *why = "gemm_k4 WQKV_A/W_COMP/W_SH_GU/W_SH_DN requires epi=0"; return (int)i + 1; }
            if (l->block != PL_GEMM_K4_BLOCK || l->lds != PL_GEMM_K4_LDS) { *why = "gemm_k4 block or LDS differs from blob"; return (int)i + 1; }
            if (l->grid_wgs != (l->g_g * (l->g_n / 32u)) * cdiv(l->M, 32u)) { *why = "gemm_k4 grid mismatch"; return (int)i + 1; }
        }
        if (dsv41_kernel_is_v3_gemm(l->kernel)) {
            if (!g_c64_v3) { *why = "gemm_v3 launch with DSV41_C64_V3 off"; return (int)i + 1; }
            if (l->kernel == K_GEMM_V3_K1_WQB && g_c64_v5) { *why = "gemm_v3 wqb blocked when DSV41_C64_V5=1"; return (int)i + 1; }
            if (l->kernel == K_GEMM_V3_ENG)                { *why = "gemm_v3 eng disabled (WSM2 out_bf16 RAW hazard)"; return (int)i + 1; }
            const int v5_c3x2_lift = g_c64_v5 && l->kernel == K_GEMM_V3_K1_WOB && (l->wt == W_WO_A || l->wt == W_COMP);
            const uint32_t want_cl = dsv41_kernel_is_v3_cl6(l->kernel) ? 6u : 0u;
            const uint32_t want_g  = (l->kernel == K_GEMM_V3_K1_WOA || (v5_c3x2_lift && l->wt == W_WO_A)) ? WOA_G
                                   : l->wt == W_COMP ? (uint32_t)(dsv41_layer_ratio(l->layer) == 2 ? 2u : 1u) : 1u;
            const uint8_t  want_ep = (l->kernel == K_GEMM_V3_K1_WOA || (v5_c3x2_lift && l->wt == W_WO_A)) ? 2u
                                   : l->kernel == K_GEMM_V3_K1_WQB ? 3u
                                   : (l->kernel == K_GEMM_V3_K1_WOB && !v5_c3x2_lift) ? 1u : 0u;
            const uint32_t min_m   = v5_c3x2_lift ? (PL_V3_GEMM_MAX_M + 1u)
                                   : l->kernel == K_GEMM_V3_K1_WQB ? PL_V3_WQB_MIN_M : PL_V3_MIN_M;
            const uint32_t max_m   = v5_c3x2_lift ? PL_V5_GEMM_MAX_M
                                   : l->kernel == K_GEMM_V3_K1_WQB ? PL_V3_WQB_MAX_M
                                   : (l->kernel == K_GEMM_V3_SH_DN || l->kernel == K_GEMM_V3_SH_GU) ? PL_V3_SH_MAX_M
                                   : (l->kernel == K_GEMM_V3_DPROJ || l->kernel == K_GEMM_V3_ENG)   ? PL_V3_K16_MAX_M
                                   : PL_V3_GEMM_MAX_M;
            if (l->M < min_m || l->M > max_m || l->g_g != want_g || l->g_ks != 1u || l->acc || l->zrd ||
                l->epi != want_ep || ((l->kernel == K_GEMM_V3_K1_WOB && !v5_c3x2_lift) ? l->lamport_slot >= PL_LAMPORT_SLOTS : l->lamport_slot != 0xFFFF) ||
                l->block != PL_V3_GEMM_BLOCK || l->lds != dsv41_kernels[l->kernel].lds || l->cluster != want_cl ||
                l->grid_wgs != v3_gemm_grid(l->kernel, l->g_g, l->g_n, l->M)) {
                *why = "gemm_v3 shape, block, LDS, cluster or grid differs from blob"; return (int)i + 1;
            }
            if (l->kernel == K_GEMM_V3_SH_GU && (l->wt != W_SH_GU || l->n_rd != 1 || l->rd[0] != B_XQ || l->n_wr != 1 || l->wr[0] != B_SH_ACT)) {
                *why = "gemm_v3 sh_gu_swiglu buffers or weight mismatch"; return (int)i + 1;
            }
        }
        if (dsv41_kernel_is_v5_gemm(l->kernel)) {
            if (!g_c64_v5) { *why = "gemm_v5 launch with DSV41_C64_V5 off"; return (int)i + 1; }
            const int ok_shape =
                (l->kernel == K_GEMM_V5_M64N64  && ((l->wt == W_WQ_B && l->M >= PL_V3_MIN_M && l->M <= PL_V3_GEMM_MAX_M && l->epi == 3u && l->lamport_slot == 0xFFFF) ||
                                                    (l->wt == W_WO_B && l->M > PL_V3_GEMM_MAX_M && l->M <= PL_V5_GEMM_MAX_M && l->epi == 1u && l->lamport_slot < PL_LAMPORT_SLOTS))) ||
                (l->kernel == K_GEMM_V5_M64N128 && l->wt == W_WQ_B && l->M > PL_V3_GEMM_MAX_M && l->M <= PL_V5_GEMM_MAX_M && l->epi == 3u && l->lamport_slot == 0xFFFF) ||
                (l->kernel == K_GEMM_V5_M32N64  && (l->wt == W_WQKV_A || l->wt == W_DKV) && l->M > PL_V3_GEMM_MAX_M && l->M <= PL_V5_GEMM_MAX_M && l->epi == 0u && l->lamport_slot == 0xFFFF);
            if (!ok_shape || l->g_g != 1u || l->g_ks != 1u || l->acc || l->zrd || l->cluster ||
                l->block != PL_V3_GEMM_BLOCK || l->lds != dsv41_kernels[l->kernel].lds ||
                l->grid_wgs != v5_gemm_grid(l->kernel, l->g_g, l->g_n, l->M)) {
                *why = "gemm_v5 shape, M, epilogue, block, LDS or grid mismatch"; return (int)i + 1;
            }
        }
        if (l->kernel == K_HEAD && dsv41_launch_head_v3(l)) {
            if (l->block != PL_V3_HEAD_BLOCK || l->lds != PL_V3_HEAD_LDS || l->grid_wgs != 505u * cdiv(l->M, 192u)) {
                *why = "head_v3 block, LDS or grid differs from blob"; return (int)i + 1;
            }
        }
        if (l->kernel == K_BASE && dsv41_launch_base_v3(l)) {
            if (l->block != PL_V3_BASE_BLOCK || l->lds != PL_V3_BASE_LDS || l->grid_wgs != 505u * cdiv(l->M, 160u)) {
                *why = "base_v3 block, LDS or grid differs from blob"; return (int)i + 1;
            }
        }
        if (dsv41_launch_router_m1024(l)) {
            const int r4 = dsv41_launch_router_m1024(l) == 4;
            if (l->block != 256u || l->lds != (r4 ? PL_RT_R4_LDS : PL_RT_P_LDS) || (r4 ? l->cluster > 1 : l->cluster != PL_RT_P_CLUSTER) || l->grid_wgs != rt_m1024_wgs(r4 ? 4 : 32, l->M)) {
                *why = "router_m1024 r4/p_d3 block, LDS, cluster or grid differs from blob"; return (int)i + 1;
            }
        } else if (l->kernel == K_ROUTER && dsv41_launch_router_v6f_r7(l)) {
            const uint32_t want_wgs = 32u * cdiv(l->M, 64u);
            if (l->block != 256u || l->lds != PL_V6F_RT_R7_LDS || l->cluster != PL_V6F_RT_R7_CLUSTER || l->grid_wgs != want_wgs) {
                *why = "router_v6f r7_mc4 block, LDS, cluster or grid differs from blob"; return (int)i + 1;
            }
        } else if (l->kernel == K_ROUTER && (dsv41_launch_router_v6_r2(l) || dsv41_launch_router_v5_c47(l) || dsv41_launch_router_v5_c51(l))) {
            const int is_r2  = dsv41_launch_router_v6_r2(l);
            const int is_c47 = dsv41_launch_router_v5_c47(l);
            const uint32_t want_wgs = (is_r2 || is_c47) ? cdiv(l->M, 16u) * (E_ROUTED / 48u) : cdiv(l->M, 16u) * (128u / 16u);
            const uint32_t want_lds = is_r2 ? PL_V6_RT_R2_LDS : is_c47 ? PL_V5_RT_C47_LDS : PL_V5_RT_C51_LDS;
            if (l->block != 256u || l->lds != want_lds || l->grid_wgs != want_wgs) {
                *why = "router_v6/v5 r2/c47/c51 block, LDS or grid differs from blob"; return (int)i + 1;
            }
        } else if (l->kernel == K_ROUTER && (dsv41_launch_router_v3_c38(l) || dsv41_launch_router_v3_c15(l))) {
            const int is_c38 = dsv41_launch_router_v3_c38(l);
            const uint32_t E = is_c38 ? E_ROUTED : 128u;
            const uint32_t want_wgs = is_c38 ? cdiv(l->M, 16u) * (E / 32u) : cdiv(l->M, 16u) * (E / 16u);
            const uint32_t want_lds = is_c38 ? PL_V3_RT_C38_LDS : PL_V3_RT_C15_LDS;
            if (l->block != 256u || l->lds != want_lds || l->grid_wgs != want_wgs) {
                *why = "router_v3 c38/c15 block, LDS or grid differs from blob"; return (int)i + 1;
            }
        } else if (l->kernel == K_ROUTER && (g_router_v3 || g_router_big_v2) && dsv41_launch_big(l)) {
            const uint32_t E = l->layer >= 40 ? 128u : E_ROUTED;
            if (dsv41_launch_router_16x16(l)) {
                if (l->block != 256u || l->lds != PL_ROUTER_16X16_LDS || l->grid_wgs != cdiv(l->M, 16u) * (E / 16u)) {
                    *why = "router_16x16 block, LDS or grid differs from blob"; return (int)i + 1;
                }
            } else {
                const uint32_t want_lds = g_router_v3 ? router_v3_lds(l) : PL_ROUTER_BIG_V2_LDS;
                if (l->block != 256u || l->lds != want_lds || l->grid_wgs != cdiv(l->M, 32u) * (E / 32u)) {
                    *why = "router_big v2/v3 block, LDS or grid differs from blob"; return (int)i + 1;
                }
            }
        }
        if ((l->kernel == K_ROUTER || l->kernel == K_ROUTER_M16) && g_router_fast && !dsv41_launch_big(l) && !dsv41_launch_router_v5_c51(l) && !dsv41_launch_router_s8(l) && !dsv41_launch_router_r6m17(l)) {
            const uint32_t E = l->layer >= 40 ? 128u : E_ROUTED;
            const uint32_t want_lds = router_fast_lds(l);
            if (l->block != 256u || l->lds != want_lds || l->grid_wgs != cdiv(l->M, 16u) * (E / 16u)) {
                *why = "router_fast block, LDS or grid differs from blob"; return (int)i + 1;
            }
        }
        if (dsv41_launch_router_s8(l) && (l->block != 256u || l->lds != PL_RT_S8_LDS || l->cluster != PL_RT_S8_CLUSTER ||
                                          l->grid_wgs != cdiv(l->M, 64u) * 96u)) {
            *why = "router_s8 block, LDS, cluster or grid differs from blob"; return (int)i + 1;
        }
        if (dsv41_launch_router_r6m17(l) && (l->block != 256u || l->lds != PL_R6M17_LDS || l->cluster > 1 ||
                                             l->grid_wgs != cdiv(l->M, 16u) * (E_ROUTED / 48u))) {
            *why = "router_r6m17 block, LDS, cluster or grid differs from blob"; return (int)i + 1;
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
            slot_m[l->lamport_slot] = l->M;
            last_push_slot = l->lamport_slot;
        }
        if ((l->kernel == K_HC_SEAM || l->kernel == K_HC_POST || l->kernel == K_ENGRAM_PREP) && !is_consumer(l)) {
            *why = "all-reduce consumer without a slot"; return (int)i + 1;
        }
        if (is_consumer(l) && (l->lamport_slot >= PL_LAMPORT_SLOTS || l->rd[0] != B_INBOX0 + l->lamport_slot)) {
            *why = "seam does not read its inbox slot"; return (int)i + 1;
        }
        if (is_consumer(l) && l->M != slot_m[l->lamport_slot]) {
            *why = "Lamport inbox M mismatch"; return (int)i + 1;
        }
        for (int r = 0; r < l->n_rd; ++r)
            if (l->zrd & (1u << r)) {
                const int b = l->rd[r];
                if (p->zero_at_init[b] && l->M < acc_m[b]) {
                    *why = "accumulator zeroed with fewer rows than written"; return (int)i + 1;
                }
                st[b] = ZEROED; acc_m[b] = 0;
            }
        for (int w = 0; w < l->n_wr; ++w) {
            const int b = l->wr[w];
            st[b] = l->kernel == K_ZERO ? ZEROED : DATA;
            if (l->kernel == K_ZERO) acc_m[b] = 0;
            else if (p->zero_at_init[b] && l->M > acc_m[b]) acc_m[b] = l->M;
        }
        if (l->epi_zero) {
            const int b = l->wr[0];
            if (p->zero_at_init[b] && l->M < acc_m[b]) {
                *why = "accumulator zeroed with fewer rows than written"; return (int)i + 1;
            }
            if (p->zero_at_init[b] || l->acc) { st[b] = ZEROED; acc_m[b] = 0; }
        }
        /* the seam re-arms the inbox slot it read: empty again */
        if (is_consumer(l)) { st[B_INBOX0 + l->lamport_slot] = UNSET; slot_m[l->lamport_slot] = 0; }
        if (!in_draft && i > 0) {
            if (!is_split) {
                if (l->M != m_hi) { *why = "target launch M changed without PL_EARLY_END_MIXED"; return (int)i + 1; }
            } else if (!after_cut) {
                if (l->M != m_hi) { *why = "early-end mixed M dropped before L20 K_DUAL_QKV / K_WQB_IN"; return (int)i + 1; }
            } else {
                if (!m_lo) {
                    if (!l->M || l->M >= m_hi) { *why = "early-end mixed M_lo must be in (0, M_hi)"; return (int)i + 1; }
                    m_lo = l->M;
                } else if (l->M != m_lo) {
                    *why = "early-end mixed target M changed after L20 drop"; return (int)i + 1;
                }
            }
        }
        if (is_split && !after_cut && !in_draft && l->layer == stop_l && (l->kernel == K_DUAL_QKV || l->kernel == K_WQB_IN))
            after_cut = 1;
    }
    if (is_split && (!after_cut || !m_lo)) { *why = "PL_EARLY_END_MIXED without an active L20 drop"; return (int)p->n + 1; }
    for (int b = 0; b < B_COUNT; ++b)
            if (p->zero_at_init[b] && st[b] != ZEROED) { *why = "accumulator not zero at step end"; return (int)p->n + 1; }
    for (int s = 0; s < PL_LAMPORT_SLOTS; ++s)
        if (st[B_INBOX0 + s] == DATA) { *why = "inbox slot pushed but never consumed"; return (int)p->n + 1; }
    return 0;
}

/* ---------------------------------------------------------------- early end of a prefill step */
uint32_t dsv41_early_end_layer(void) {
    uint32_t s = 0;
    for (int L = 0; L < PL_LAYERS; ++L) if (dsv41_layer_owner(L)) s = (uint32_t)L;
    return s;
}

/* Rows from C on run all layers; the rows before C have no KV for layers above the stop layer. `right` = how far
 * after C the input of layer L is right. That input makes the layer's window KV (and, on DSpark's target layers,
 * the draft KV). A row reads its own KV and that of the DSV41_SLIDING_WINDOW - 1 rows before it, so the output of layer L
 * is right DSV41_SLIDING_WINDOW - 1 rows later. */
uint32_t dsv41_early_end_warm(void) {
    uint32_t right = 0, kv = 0, draft = 0;
    for (int L = (int)dsv41_early_end_layer() + 1; L < PL_LAYERS; ++L) {
        kv = right;
        if (L >= DSV41_DSPARK_TARGET_L0) draft = right;       /* tap = input of layers 37, 38, 39 (K_TAP) */
        right += DSV41_SLIDING_WINDOW - 1u;
    }
    return kv > draft ? kv : draft;
}

/* The resume position r is the first page boundary >= E - keep; it reads whole window pages [r - DSV41_SLIDING_WINDOW, r).
 * All of them must be at or after the frontier: C + warm <= r - DSV41_SLIDING_WINDOW. This also covers the request's own
 * rows: row E - 1 and the draft rows from E on read window KV from E - DSV41_SLIDING_WINDOW on. */
uint32_t dsv41_early_end_dist(uint32_t keep) { return keep + DSV41_SLIDING_WINDOW + dsv41_early_end_warm(); }

int dsv41_plan_end_early(Dsv41Plan *p) {
    const uint32_t stop = dsv41_early_end_layer();
    if (!p || !p->n || !(p->flags & PL_MID_PREFILL)) return -1;
    uint32_t keep = p->n, pushes = 0;
    while (keep && !(p->l[keep-1].layer == stop && (p->l[keep-1].kernel == K_DUAL_QKV || p->l[keep-1].kernel == K_WQB_IN))) {
        --keep;
        pushes += is_pusher(&p->l[keep]);
    }
    /* two all-reduces in the stop layer and in each later one; none of them has a reader left */
    if (!keep || pushes != 2u * (PL_LAYERS - stop)) return -1;
    p->n = keep;
    p->n_allreduce -= pushes;
    p->flags |= PL_EARLY_END;
    return 0;
}

#include "append.inc"
