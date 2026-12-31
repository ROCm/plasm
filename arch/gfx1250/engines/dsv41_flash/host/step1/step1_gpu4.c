// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* The one-launch step on four GPUs. See step1_gpu4.h. */
#include "step1_gpu4.h"
#include "step1_pool.h"
#include "step1_mem.h"

#include <immintrin.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

__attribute__((target("avx2"))) static void gpu4_stream_zero(void *dst, size_t n) {
    uint8_t *d = (uint8_t *)dst;
    while (n && ((uintptr_t)d & 31u)) { *d++ = 0; --n; }
    const __m256i z = _mm256_setzero_si256();
    for (; n >= 32u; n -= 32u, d += 32u) _mm256_stream_si256((__m256i *)(void *)d, z);
    while (n--) *d++ = 0;
}

__attribute__((target("avx2"))) static void gpu4_stream_put(void *dst, const void *src, size_t n) {
    uint8_t *d = (uint8_t *)dst;
    const uint8_t *s = (const uint8_t *)src;
    while (n && ((uintptr_t)d & 31u)) { *d++ = *s++; --n; }
    for (; n >= 32u; n -= 32u, d += 32u, s += 32u) {
        __m256i v = _mm256_loadu_si256((const __m256i *)(const void *)s);
        _mm256_stream_si256((__m256i *)(void *)d, v);
    }
    while (n--) *d++ = *s++;
}

static void set_err(char *err, size_t cap, const char *fmt, ...) {
    if (!err || cap == 0) return;
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(err, cap, fmt, ap);
    va_end(ap);
}

/* ---- Exact table slot names in the order of step1_c1.h ---- */
static const char *const k_fp_names[C1_FP_COUNT] = {
    "R","y","pre","post","comb","fnh","fnl","hsc","hbs","nw","gate","gbias","Rout","xn","fx8","fxs",
    "part","plog","cand","cands","npre","npost","ncomb","ids","wts","mout","mid8","midc","afnh","afnl","ahsc","ahbs","anw","aRout",
    "axn","anpre","anpost","ancomb","tp2out","cyc","y1","y2","shplane","kmeta","knsel","ksel","kvw","rpos","iq","iwp","iq_out",
    "iqs_out","iw_out","xh","cpart","ilvl","aux8","auxs","tpep","kmeta_d","kvw_d","rpos_d","dR","dy","dpre","dpost","dcomb","emb",
    "noise","x8","xs","ctxtab","dgeom","tids","eng8","engs","engkv","engpart","mroute","mchist","englook"
};
static const char *const k_at_names[C1_AT_COUNT] = {
    "x8","xs","wqkv","wqkv_s","qnw","kvnw","wqb","wqb_s","kv","sel","sink","rcos","rsin","woa","woa_s",
    "wob","wob_s","qkv_part","qkv","ss","qr8","qrs","kvn","q","apart","aml","o8","os_","y8","ys","ypart","out","opart","tpout",
    "recv0","recv1","recv2","recv3"
#if STEP1_TP == 8
    ,"recv4","recv5","recv6","recv7"
#endif
};
static const char *const k_l_names[C1_L_COUNT] = {
    "wqkv","wqkv_s","wqb","wqb_s","woa","woa_s","wob","wob_s","qnw","kvnw","sink","fnh","fnl","hsc","hbs",
    "nw","gate","gbias","afnh","afnl","ahsc","ahbs","anw","mw13","ms13","mw2","ms2","rcos","rsin","shplane","ksel","knsel","kring",
    "lflags","iqw","iqws","iww","cwkv","cnw","cape","cwk","cknw","cplan","wplan","ccap","wcap","cmain","crpp","cprow","cplane","ckv",
    "cscore","cstate","btab","bstride","slots","ibat","ibound","iplane","irpp","ilog","ilw","isel","irow","imain","ibmax","icand",
    "engw","engws","enggw","engemb","iscale","kwd","kws","kmd","kms","gatef"
};
static const char *const k_tp_names[C1_TP_COUNT] = {
    "xh","hw","logits","s0","s1","s2","s3","sids","dids","outtok","verdict","anc","dh","dlog","mw1","mw2",
    "mids","memb","mbest","sparam","qlog","prow","qids","mids64","tcom","outsl","outh"
};
static const char *const k_cx_names[C1_CTX_COUNT] = {
    "aux8","auxs","mpw","mps","mnw","hpre","h8","hs","wkv0","wkv1","wkv2","wks0","wks1","wks2","knw0",
    "knw1","knw2","kvp","rcos","rsin","kvw","ring","roff","hpref","wd0","wd1","wd2","ws0","ws1","ws2"
};

#define T_SZ  ((size_t)C1_T)
#define H_SZ  ((size_t)5120)
#define ILW_N ((size_t)C1_MAX_KEYS)

static const struct { const char *name; size_t bytes; } k_scratch_defs[] = {
    {"sel", T_SZ*640*4}, {"qkv_part", 2*T_SZ*1792*4}, {"qkv", T_SZ*1792*2}, {"ss", STEP1_BR_SS_BYTES},
    {"qr8", T_SZ*1280}, {"qrs", T_SZ*40}, {"kvn", T_SZ*512*2}, {"q", T_SZ*8192*2},
    {"apart", 256*32*512*2}, {"aml", 256*32*2*4}, {"o8", T_SZ*8192}, {"os_", T_SZ*256},
    {"y8", T_SZ*2048}, {"ys", T_SZ*64}, {"ypart", 256*T_SZ*32*4}, {"out", T_SZ*H_SZ*4},
    {"opart", 256*T_SZ*80*4}, {"tpout", 256*480*4}, {"x8", T_SZ*H_SZ}, {"xs", T_SZ*160*4},
    {"R", T_SZ*4*H_SZ*2}, {"y", T_SZ*H_SZ*2}, {"pre", T_SZ*16}, {"post", T_SZ*16}, {"comb", T_SZ*64},
    {"Rout", T_SZ*4*H_SZ*2}, {"xn", T_SZ*H_SZ*2}, {"fx8", T_SZ*H_SZ*3/2}, {"fxs", T_SZ*160*2},
    {"part", 768*32*4}, {"plog", 768*384*4}, {"cand", 768*6*8}, {"cands", 768*6*4},
    {"npre", T_SZ*16}, {"npost", T_SZ*16}, {"ncomb", T_SZ*64}, {"ids", T_SZ*6*4}, {"wts", T_SZ*6*4},
    {"mout", (48*6 + 48 + 1)*H_SZ*4}, {"mid8", 384*16*C1_FFN_PAD}, {"midc", 384*16*32},
    {"aRout", T_SZ*4*H_SZ*2}, {"axn", T_SZ*H_SZ*2}, {"anpre", T_SZ*16}, {"anpost", T_SZ*16},
    {"ancomb", T_SZ*64}, {"tp2out", 256*480*4}, {"cyc", STEP1_BR_CYC_BYTES},
    {"y1", T_SZ*H_SZ*2}, {"y2", T_SZ*H_SZ*2}, {"iq", T_SZ*4096*2}, {"iwp", 32*T_SZ*32*4},
    {"iq_out", T_SZ*4096}, {"iqs_out", T_SZ*32*4}, {"iw_out", T_SZ*32*4},
    {"cpart", 8*T_SZ*1024*4}, {"ilvl", (size_t)2*3*(T_SZ + 1)*65536*8 + 64},
    {"aux8", T_SZ*15360}, {"auxs", T_SZ*480}, {"dR", T_SZ*4*H_SZ*2}, {"dy", T_SZ*H_SZ*2},
    {"dpre", T_SZ*16}, {"dpost", T_SZ*16}, {"dcomb", T_SZ*64},
    {"eng8", T_SZ*6144}, {"engs", T_SZ*192}, {"engkv", 2*T_SZ*25600*2}, {"engpart", 768*16*4},
    {"mroute", T_SZ*6*4}, {"mchist", 1602432}, {"englook", 2*64*8}, {"xh", T_SZ*H_SZ*2},
    {"logits", T_SZ*C1_HEAD_ROWS*4}, {"s0", T_SZ*5*24}, {"s1", T_SZ*5*256*4}, {"s2", T_SZ*5*256*4},
    {"s3", T_SZ*5*20}, {"prow", T_SZ*8*4}, {"sids", T_SZ*4}, {"outtok", T_SZ*4},
    {"verdict", 96}, {"anc", 32}, {"dh", T_SZ*H_SZ*2}, {"dlog", T_SZ*C1_HEAD_ROWS*4},
    {"mids", 160}, {"mids64", 320}, {"tcom", (32 + 256)*8}, {"outsl", sizeof(C1Outputs)},
    {"memb", 40*256*2}, {"mbest", STEP1_BR_MBEST_N * 8}, {"hpre", T_SZ*H_SZ*2}, {"hpref", T_SZ*H_SZ*4},
    {"h8", T_SZ*H_SZ}, {"hs", T_SZ*160}, {"kvp", 3*T_SZ*512*2}, {"cnt", C1_CNT_BYTES},
    {"ilog", (T_SZ + 1)*ILW_N*4}, {"ibmax", (T_SZ + 1)*(ILW_N/8)*4}, {"icand", (T_SZ + 1)*2048*4},
    {"qlog", 8*5*C1_HEAD_ROWS*4}, {"qids", 160}, {"tpep", 16},
    {"ctxtab", sizeof(C1Ctx)}, {"fptab", sizeof(C1Fp)}, {"tptab", sizeof(C1Tp)}, {"dummy", 2u << 20},
    {"knsel", T_SZ*4}, {"ksel", T_SZ*512*16}, {"knsel_d", T_SZ*4}, {"ksel_d", 3*T_SZ*512*16},
    {"kmeta_d", T_SZ*16}, {"kvw_d", T_SZ*4}, {"rpos_d", T_SZ*8}, {"ctx_roff", 12},
    {"tids", T_SZ*4}, {"dids", 160}, {"rpos", T_SZ*8}, {"kvw", T_SZ*4}, {"ctx_kvw", T_SZ*4},
    {"kmeta", T_SZ*16}, {"ibat", T_SZ*4}, {"ibound1", T_SZ*4}, {"ibound2", T_SZ*4},
    {"cplan1", T_SZ*16}, {"cplan2", T_SZ*16}, {"wplan1", T_SZ*16}, {"wplan2", T_SZ*16},
    {"slots", 32}, {"dgeom", 256}, {"btab", 8u * C1_BCOLS * 4u}, {"sparam", T_SZ*32},
    {"ctx_rcos", T_SZ*128}, {"ctx_rsin", T_SZ*128}, {"snapshot", T_SZ*32},
};

static const struct { const char *name; size_t bytes; } k_bank1_defs[] = {
    {"cnt_b1", C1_CNT_BYTES}, {"ss_b1", STEP1_BR_SS_BYTES}, {"tcom_b1", (32 + 256)*8},
    {"mbest_b1", STEP1_BR_MBEST_N * 8}, {"englook_b1", 2*64*8},
    {"ctxtab_b1", sizeof(C1Ctx)}, {"fptab_b1", sizeof(C1Fp)}, {"tptab_b1", sizeof(C1Tp)},
    {"tids_b1", T_SZ*4}, {"dids_b1", 160}, {"rpos_b1", T_SZ*8},
    {"kvw_b1", T_SZ*4}, {"ctx_kvw_b1", T_SZ*4}, {"kmeta_b1", T_SZ*16},
    {"ibound1_b1", T_SZ*4}, {"ibound2_b1", T_SZ*4},
    {"cplan1_b1", T_SZ*16}, {"cplan2_b1", T_SZ*16}, {"wplan1_b1", T_SZ*16}, {"wplan2_b1", T_SZ*16},
    {"sparam_b1", T_SZ*32}, {"ctx_rcos_b1", T_SZ*128}, {"ctx_rsin_b1", T_SZ*128},
    {"snapshot_b1", T_SZ*32}, {"wt_desc_b1", sizeof(Step1WtDesc)}
};

static const int k_owners[STEP1_GPU4_OWNERS]       = {2, 8, 14, 20};
static const int k_selectors[STEP1_GPU4_SELECTORS] = {2, 8, 14, 20, 24, 28, 32, 36};

static inline int layer_ratio(int l) { return (l < 2 || l >= (int)STEP1_BR_NL) ? 0 : (l < 20 ? 2 : 1); }
static inline int layer_owner(int l) { return l < 8 ? 2 : l < 14 ? 8 : l < 20 ? 14 : 20; }
static inline int owner_idx(int o)   { return o == 2 ? 0 : o == 8 ? 1 : o == 14 ? 2 : 3; }
static inline int layer_sel(int l)   { return l < 24 ? layer_owner(l) : l < 28 ? 24 : l < 32 ? 28 : l < 36 ? 32 : 36; }

static int find_fp_idx(const char *name) {
    for (int i = 0; i < C1_FP_COUNT; ++i)
        if (strcmp(k_fp_names[i], name) == 0) return i;
    return -1;
}

static int find_l_idx(const char *name) {
    for (int i = 0; i < C1_L_COUNT; ++i)
        if (strcmp(k_l_names[i], name) == 0) return i;
    return -1;
}

static int word_in_list(const char *name, const char *list) {
    const size_t k = strlen(name);
    for (const char *p = list; (p = strstr(p, name)) != NULL; p += k) {
        if ((p == list || p[-1] == ' ') && (p[k] == ' ' || p[k] == '\0')) return 1;
    }
    return 0;
}

/* Exact minimum byte size for every required external weight on layer 0..42. */
uint64_t step1_gpu4_min_layer_weight_bytes(int l, int key_idx) {
    if (l < 0 || l >= 43 || key_idx < 0 || key_idx >= C1_L_COUNT) return 0ull;
    const char *n = k_l_names[key_idx];
    const uint64_t n_exp = (l < (int)STEP1_BR_NL) ? 384ull : 128ull;

    if (strcmp(n, "wqkv") == 0)    return (1280ull + 512ull) * 5120ull;
    if (strcmp(n, "wqkv_s") == 0)  return (40ull + 16ull) * 160ull;
    if (strcmp(n, "wqb") == 0)     return 8192ull / (STEP1_TP / 4) * 1280ull;
    if (strcmp(n, "wqb_s") == 0)   return 256ull / (STEP1_TP / 4) * 40ull;
    if (strcmp(n, "woa") == 0)     return 2048ull / (STEP1_TP / 4) * 4096ull;
    if (strcmp(n, "woa_s") == 0)   return 64ull / (STEP1_TP / 4) * 128ull;
    if (strcmp(n, "wob") == 0)     return 5120ull * (2048ull / (STEP1_TP / 4));
    if (strcmp(n, "wob_s") == 0)   return 160ull * (64ull / (STEP1_TP / 4));
    if (strcmp(n, "qnw") == 0)     return 1792ull * 4ull;
    if (strcmp(n, "kvnw") == 0)    return 512ull * 4ull;
    if (strcmp(n, "sink") == 0)    return 64ull / (STEP1_TP / 4);
    if (strcmp(n, "fnh") == 0 || strcmp(n, "fnl") == 0) return 128ull * 5120ull * 2ull;
    if (strcmp(n, "hsc") == 0)     return 12ull;
    if (strcmp(n, "hbs") == 0)     return 96ull;
    if (strcmp(n, "nw") == 0)      return 10240ull;
    if (strcmp(n, "gate") == 0 || strcmp(n, "gatef") == 0) return n_exp * 10240ull;
    if (strcmp(n, "gbias") == 0)   return n_exp * 4ull;
    if (strcmp(n, "afnh") == 0 || strcmp(n, "afnl") == 0) return 128ull * 5120ull * 2ull;
    if (strcmp(n, "ahsc") == 0)    return 12ull;
    if (strcmp(n, "ahbs") == 0)    return 96ull;
    if (strcmp(n, "anw") == 0)     return 10240ull;
    if (strcmp(n, "mw13") == 0)    return n_exp * (2ull * C1_FFN_PAD) * 2560ull;
    if (strcmp(n, "ms13") == 0)    return n_exp * (C1_FFN_PAD / 16ull) * 5120ull;
    if (strcmp(n, "mw2") == 0)     return n_exp * 5120ull * (C1_FFN_PAD / 2ull);
    if (strcmp(n, "ms2") == 0)     return n_exp * 160ull * C1_FFN_PAD;
    if (strcmp(n, "shplane") == 0) return (C1_FFN_COLS * 5ull + 320ull * ((C1_FFN_COLS + 127ull) / 128ull)) * 2176ull;

    if (l >= 2 && l < (int)STEP1_BR_NL && layer_sel(l) == l) {
        if (strcmp(n, "iqw") == 0)  return 4096ull * 1280ull;
        if (strcmp(n, "iqws") == 0) return 128ull * 40ull;
        if (strcmp(n, "iww") == 0)  return 32ull * 10240ull;
        if (layer_owner(l) == l) {
            if (strcmp(n, "cwkv") == 0) return (layer_ratio(l) == 2 ? 1024ull : 512ull) * 10240ull;
            if (strcmp(n, "cnw") == 0)  return 1024ull;
            if (strcmp(n, "cape") == 0) return 4096ull;
            if (strcmp(n, "cwk") == 0)  return 128ull * 1024ull;
            if (strcmp(n, "cknw") == 0) return 256ull;
        }
    }
    if (l == 1 || l == 14) {
        if (strcmp(n, "engw") == 0)  return 25600ull * 6144ull;
        if (strcmp(n, "engws") == 0) return 800ull * 192ull;
        if (strcmp(n, "enggw") == 0) return 4ull * 5120ull * 4ull;
    }
    return 0ull;
}

/* Convert f32 -> BF16 with round-to-nearest-even (matches c1_tobf in c1_pack.h). */
static inline uint16_t f32_to_bf16_rne(float x) {
    uint32_t u = 0;
    memcpy(&u, &x, sizeof(u));
    if ((u & 0x7F800000u) == 0x7F800000u && (u & 0x007FFFFFu) != 0u)
        return (uint16_t)((u >> 16) | 0x0040u);
    u += 0x7FFFu + ((u >> 16) & 1u);
    return (uint16_t)(u >> 16);
}

int step1_gpu4_split_rope_table(const float *interleaved_256b, uint32_t max_pos,
                                uint16_t *cos_bf16_out, uint16_t *sin_bf16_out,
                                float *cos_f32_out, float *sin_f32_out) {
    if (!interleaved_256b || max_pos == 0 || !cos_bf16_out || !sin_bf16_out) return -1;
    for (uint32_t p = 0; p < max_pos; ++p) {
        const float *src = interleaved_256b + (size_t)p * 64u;
        uint16_t *cb = cos_bf16_out + (size_t)p * 32u;
        uint16_t *sb = sin_bf16_out + (size_t)p * 32u;
        float    *cf = cos_f32_out ? (cos_f32_out + (size_t)p * 32u) : NULL;
        float    *sf = sin_f32_out ? (sin_f32_out + (size_t)p * 32u) : NULL;
        for (uint32_t j = 0; j < 32u; ++j) {
            const float c = src[j * 2u + 0u];
            const float s = src[j * 2u + 1u];
            cb[j] = f32_to_bf16_rne(c);
            sb[j] = f32_to_bf16_rne(s);
            if (cf) cf[j] = c;
            if (sf) sf[j] = s;
        }
    }
    return 0;
}

static int req_ptr(uint64_t va, uint64_t got_bytes, uint64_t need_bytes,
                   int rank, const char *what, char *err, size_t err_cap) {
    if (!va) {
        set_err(err, err_cap, "rank %d missing required external pointer: %s (must be non-zero)", rank, what);
        return -1;
    }
    if (got_bytes < need_bytes) {
        set_err(err, err_cap, "rank %d undersized %s: %llu B < required %llu B",
                rank, what, (unsigned long long)got_bytes, (unsigned long long)need_bytes);
        return -1;
    }
    return 0;
}

/* Strictly validate EVERY required external pointer and byte size on rank r (zero dummy fallbacks). */
static int validate_ext_rank(int r, const Step1Gpu4ExtRank *ext, char *err, size_t err_cap) {
    if (ext->main_pages == 0 || ext->main_pages > STEP1_POOL_PAGES_MAX) {
        set_err(err, err_cap, "rank %d invalid main_pages=%u (must be 1..%u)", r, ext->main_pages, STEP1_POOL_PAGES_MAX);
        return -1;
    }
    if (ext->rope_rows < 16u) {
        set_err(err, err_cap, "rank %d invalid rope_rows=%u (must be >= 16)", r, ext->rope_rows);
        return -1;
    }

    static const uint64_t k_rpp[STEP1_GPU4_OWNERS] = {8ull, 8ull, 8ull, 16ull};
    for (int oi = 0; oi < (int)STEP1_GPU4_OWNERS; ++oi) {
        const uint64_t rows = (uint64_t)ext->main_pages * k_rpp[oi];
        char nm[32];
        snprintf(nm, sizeof(nm), "kmd[%d]", oi);
        if (req_ptr(ext->kmd[oi], ext->kmd_bytes[oi], rows * 256ull, r, nm, err, err_cap) != 0) return -1;
        snprintf(nm, sizeof(nm), "kms[%d]", oi);
        if (req_ptr(ext->kms[oi], ext->kms_bytes[oi], rows * 32ull, r, nm, err, err_cap) != 0) return -1;
        snprintf(nm, sizeof(nm), "iplane[%d]", oi);
        if (req_ptr(ext->iplane[oi], ext->iplane_bytes[oi], rows * 64ull, r, nm, err, err_cap) != 0) return -1;
        snprintf(nm, sizeof(nm), "iscale[%d]", oi);
        if (req_ptr(ext->iscale[oi], ext->iscale_bytes[oi], rows * 4ull, r, nm, err, err_cap) != 0) return -1;
    }

    const uint64_t rope_need = (uint64_t)ext->rope_rows * 64ull;
    if (req_ptr(ext->rope_window_cos, ext->rope_window_cos_bytes, rope_need, r, "rope_window_cos", err, err_cap) != 0 ||
        req_ptr(ext->rope_window_sin, ext->rope_window_sin_bytes, rope_need, r, "rope_window_sin", err, err_cap) != 0 ||
        req_ptr(ext->rope_global_cos, ext->rope_global_cos_bytes, rope_need, r, "rope_global_cos", err, err_cap) != 0 ||
        req_ptr(ext->rope_global_sin, ext->rope_global_sin_bytes, rope_need, r, "rope_global_sin", err, err_cap) != 0)
        return -1;

    if (req_ptr(ext->emb,   ext->emb_bytes,   129280ull * 10240ull, r, "emb",   err, err_cap) != 0 ||
        req_ptr(ext->noise, ext->noise_bytes, 10240ull,             r, "noise", err, err_cap) != 0 ||
        req_ptr(ext->hw,    ext->hw_bytes,    (uint64_t)C1_HEAD_TILES * 40ull * 2112ull, r, "hw", err, err_cap) != 0 ||
        req_ptr(ext->mw1,   ext->mw1_bytes,   129280ull * 512ull,   r, "mw1",   err, err_cap) != 0 ||
        req_ptr(ext->mw2,   ext->mw2_bytes,   (uint64_t)C1_HEAD_ROWS * 512ull, r, "mw2",   err, err_cap) != 0 ||
        req_ptr(ext->norm,  ext->norm_bytes,  10240ull,             r, "norm",  err, err_cap) != 0 ||
        req_ptr(ext->dnorm, ext->dnorm_bytes, 10240ull,             r, "dnorm", err, err_cap) != 0 ||
        req_ptr(ext->mpw,   ext->mpw_bytes,   5120ull * 15360ull,   r, "mpw",   err, err_cap) != 0 ||
        req_ptr(ext->mps,   ext->mps_bytes,   160ull * 480ull,      r, "mps",   err, err_cap) != 0 ||
        req_ptr(ext->mnw,   ext->mnw_bytes,   10240ull,             r, "mnw",   err, err_cap) != 0)
        return -1;

    for (int j = 0; j < 3; ++j) {
        char nm[24];
        snprintf(nm, sizeof(nm), "wkv[%d]", j);
        if (req_ptr(ext->wkv[j], ext->wkv_bytes[j], 512ull * 5120ull, r, nm, err, err_cap) != 0) return -1;
        snprintf(nm, sizeof(nm), "wks[%d]", j);
        if (req_ptr(ext->wks[j], ext->wks_bytes[j], 16ull * 160ull,   r, nm, err, err_cap) != 0) return -1;
        snprintf(nm, sizeof(nm), "knw[%d]", j);
        if (req_ptr(ext->knw[j], ext->knw_bytes[j], 1024ull,          r, nm, err, err_cap) != 0) return -1;
    }

    for (int e = 0; e < 2; ++e) {
        if (ext->eng_row0[e] != 0) {
            set_err(err, err_cap, "rank %d eng_row0[%d]=%lld must be 0", r, e, (long long)ext->eng_row0[e]);
            return -1;
        }
        uint64_t rows = 0;
        for (int c = 0; c < 24; ++c) {
            if (ext->eng_primes[e][c] <= 0 || (uint64_t)ext->eng_primes[e][c] > (1ull << 30)) {
                set_err(err, err_cap, "rank %d invalid eng_primes[%d][%d]=%lld", r, e, c, (long long)ext->eng_primes[e][c]);
                return -1;
            }
            if (ext->eng_offsets[e][c] != (int64_t)rows) {
                set_err(err, err_cap, "rank %d eng_offsets[%d][%d]=%lld != cumulative %llu",
                        r, e, c, (long long)ext->eng_offsets[e][c], (unsigned long long)rows);
                return -1;
            }
            rows += (uint64_t)ext->eng_primes[e][c];
        }
        char nm[32];
        snprintf(nm, sizeof(nm), "eng_table_w[%d]", e);
        if (req_ptr(ext->eng_table_w[e], ext->eng_table_w_bytes[e], rows * 256ull, r, nm, err, err_cap) != 0) return -1;
        snprintf(nm, sizeof(nm), "eng_table_s[%d]", e);
        if (req_ptr(ext->eng_table_s[e], ext->eng_table_s_bytes[e], rows * 8ull,   r, nm, err, err_cap) != 0) return -1;
    }

    for (int ly = 0; ly < 43; ++ly) {
        for (int k = 0; k < C1_L_COUNT; ++k) {
            const uint64_t need = step1_gpu4_min_layer_weight_bytes(ly, k);
            if (need == 0ull) continue;
            char nm[48];
            snprintf(nm, sizeof(nm), "layer_w[%d][%s]", ly, k_l_names[k]);
            if (req_ptr(ext->layer_w[ly][k], ext->layer_w_bytes[ly][k], need, r, nm, err, err_cap) != 0)
                return -1;
        }
    }
    return 0;
}

static const Step1Gpu4Buf *buf_find_c(const Step1Gpu4Rank *rk, const char *name) {
    for (uint32_t i = 0; i < rk->n_bufs; ++i)
        if (strcmp(rk->bufs[i].name, name) == 0) return &rk->bufs[i];
    return NULL;
}

static Step1Gpu4Buf *buf_find(Step1Gpu4Rank *rk, const char *name) {
    for (uint32_t i = 0; i < rk->n_bufs; ++i)
        if (strcmp(rk->bufs[i].name, name) == 0) return &rk->bufs[i];
    return NULL;
}

static uint64_t buf_va(const Step1Gpu4Rank *rk, const char *name) {
    const Step1Gpu4Buf *b = buf_find_c(rk, name);
    return b ? (uint64_t)(uintptr_t)b->ptr : 0ull;
}

/* Allocate buffer with 4 KiB mapped 0xA5 guards before AND after the payload. */
static Step1Gpu4Buf *buf_alloc(Step1Gpu4Ctx *ctx, Step1Gpu4Rank *rk, const char *name,
                               size_t bytes, Step1Gpu4MemClass mc, char *err, size_t err_cap) {
    if (rk->n_bufs >= STEP1_GPU4_MAX_BUFS) {
        set_err(err, err_cap, "rank %d buffer table overflow at %s", rk->rank, name);
        return NULL;
    }
    if (mc == STEP1_GPU4_MEM_FINE_P2P && strcmp(name, "recv") != 0) {
        set_err(err, err_cap, "policy violation: only recv may use FINE_P2P (attempted %s)", name);
        return NULL;
    }
    const size_t body = (bytes + 4095u) & ~(size_t)4095u;
    const int use_guards = (mc == STEP1_GPU4_MEM_COARSE_VRAM || mc == STEP1_GPU4_MEM_FINE_P2P) ? 1 : 0;
    const size_t total = use_guards ? (body + 2u * STEP1_GPU4_BUF_GUARD) : body;
    void *raw = NULL;
    switch (mc) {
        case STEP1_GPU4_MEM_COARSE_VRAM:
            raw = ctx->kfd.alloc_vram_coarse(ctx->kfd_ctx, rk->gpu, total);
            break;
        case STEP1_GPU4_MEM_FINE_P2P:
            raw = ctx->kfd.alloc_vram_fine_p2p(ctx->kfd_ctx, rk->gpu, total);
            break;
        case STEP1_GPU4_MEM_EXEC_VRAM:
            raw = ctx->kfd.alloc_vram_exec(ctx->kfd_ctx, rk->gpu, total);
            break;
        case STEP1_GPU4_MEM_HOST_COHERENT:
            raw = ctx->kfd.alloc_host_coherent(ctx->kfd_ctx, total);
            break;
    }
    if (!raw || (((uintptr_t)raw) & 4095u) != 0u) {
        set_err(err, err_cap, "rank %d alloc %s (%zu B, class %d) failed or unaligned", rk->rank, name, total, (int)mc);
        return NULL;
    }

    uint8_t *raw_u8 = (uint8_t *)raw;
    uint8_t *payload = use_guards ? (raw_u8 + STEP1_GPU4_BUF_GUARD) : raw_u8;
    const size_t tail_guard = use_guards ? ((body - bytes) + STEP1_GPU4_BUF_GUARD) : 0u;
    if (use_guards) {
        memset(raw_u8, STEP1_GPU4_GUARD_BYTE, STEP1_GPU4_BUF_GUARD);
        memset(payload + bytes, STEP1_GPU4_GUARD_BYTE, tail_guard);
    }
    memset(payload, 0, bytes);

    Step1Gpu4Buf *b = &rk->bufs[rk->n_bufs++];
    snprintf(b->name, sizeof(b->name), "%s", name);
    b->raw_ptr          = raw_u8;
    b->ptr              = payload;
    b->bytes            = bytes;
    b->tail_guard_bytes = tail_guard;
    b->mem_class        = mc;
    b->has_guards       = use_guards;
    rk->bytes_by_class[(int)mc] += total;
    if (mc == STEP1_GPU4_MEM_FINE_P2P) rk->fine_p2p_count++;
    return b;
}

int step1_gpu4_check_guards(Step1Gpu4Ctx *ctx, char *err, size_t err_cap) {
    if (!ctx || !ctx->initialized) return 1;
    int bad = 0;
    for (int r = 0; r < (int)STEP1_GPU4_RANKS; ++r) {
        const Step1Gpu4Rank *rk = &ctx->rk[r];
        for (uint32_t i = 0; i < rk->n_bufs; ++i) {
            const Step1Gpu4Buf *b = &rk->bufs[i];
            if (!b->has_guards) continue;
#if STEP1_TP == 8
            if (b->ptr == (uint8_t *)(uintptr_t)buf_va(rk, "recv")) continue;   /* the CPU does not read shared memory after the start */
#endif
            size_t k = step1_mem_first_bad(b->raw_ptr, STEP1_GPU4_BUF_GUARD);
            if (k < STEP1_GPU4_BUF_GUARD) {
                if (!bad) set_err(err, err_cap, "rank %d leading guard corrupt on %s at -%zu", r, b->name, (size_t)STEP1_GPU4_BUF_GUARD - k);
                bad++;
            }
            k = step1_mem_first_bad(b->ptr + b->bytes, b->tail_guard_bytes);
            if (k < b->tail_guard_bytes) {
                if (!bad) set_err(err, err_cap, "rank %d trailing guard corrupt on %s at +%zu", r, b->name, k);
                bad++;
            }
        }
    }
    if (bad == 0) ctx->guard_checks_passed++;
    return bad;
}

static int alloc_rank_buffers(Step1Gpu4Ctx *ctx, Step1Gpu4Rank *rk, char *err, size_t err_cap) {
    char nm[24];
    /* 1. The one fine-grained coherent P2P buffer: recv (29,360,128 B + 8 KiB guards) */
    if (!buf_alloc(ctx, rk, "recv", C1_RECV_BYTES, STEP1_GPU4_MEM_FINE_P2P, err, err_cap))
        return -1;

    /* 2. Coherent host GTT output pair (zero D2H) */
    Step1Gpu4Buf *ob = buf_alloc(ctx, rk, "outh", 4096u, STEP1_GPU4_MEM_HOST_COHERENT, err, err_cap);
    if (!ob) return -1;
    rk->outh = (C1Outputs *)(void *)ob->ptr;

    /* 3. All scratch + step inputs (incl. device VRAM outsl, ypart, qr8, hpref -- zeroed + guarded) */
    const size_t n_scr = sizeof(k_scratch_defs) / sizeof(k_scratch_defs[0]);
    for (size_t i = 0; i < n_scr; ++i) {
        if (!buf_alloc(ctx, rk, k_scratch_defs[i].name, k_scratch_defs[i].bytes,
                       STEP1_GPU4_MEM_COARSE_VRAM, err, err_cap))
            return -1;
    }
    if (ctx->kfd.second_bank) {
        for (size_t i = 0; i < sizeof(k_bank1_defs) / sizeof(k_bank1_defs[0]); ++i) {
            if (!buf_alloc(ctx, rk, k_bank1_defs[i].name, k_bank1_defs[i].bytes,
                           STEP1_GPU4_MEM_COARSE_VRAM, err, err_cap))
                return -1;
        }
    }

    /* 4. Per-selector isel / irow scratch: COARSE local VRAM + guards */
    for (uint32_t i = 0; i < STEP1_GPU4_SELECTORS; ++i) {
        snprintf(nm, sizeof(nm), "isel%d", k_selectors[i]);
        if (!buf_alloc(ctx, rk, nm, (T_SZ + 1u) * 512u * 4u, STEP1_GPU4_MEM_COARSE_VRAM, err, err_cap))
            return -1;
        snprintf(nm, sizeof(nm), "irow%d", k_selectors[i]);
        if (!buf_alloc(ctx, rk, nm, (T_SZ + 1u) * 512u * 16u, STEP1_GPU4_MEM_COARSE_VRAM, err, err_cap))
            return -1;
    }

    /* 5. 43 SWA MXFP8 flat rings (kwd/kws per layer, COARSE local VRAM + guards) */
    const size_t swa_d_bytes = (size_t)ctx->num_slots * STEP1_HO_RING_SLOTS * STEP1_HO_SWA_DATA_ROW;
    const size_t swa_s_bytes = (size_t)ctx->num_slots * STEP1_HO_RING_SLOTS * STEP1_HO_SWA_SCALE_ROW;
    for (uint32_t ly = 0; ly < STEP1_HO_SWA_LAYERS; ++ly) {
        snprintf(nm, sizeof(nm), "kwd%u", ly);
        if (!buf_alloc(ctx, rk, nm, swa_d_bytes, STEP1_GPU4_MEM_COARSE_VRAM, err, err_cap)) return -1;
        snprintf(nm, sizeof(nm), "kws%u", ly);
        if (!buf_alloc(ctx, rk, nm, swa_s_bytes, STEP1_GPU4_MEM_COARSE_VRAM, err, err_cap)) return -1;
    }

    /* 6. 4 compressor owner tail rings (ckv/cscore [num_slots][7][512] f32, COARSE local VRAM + guards) */
    const size_t cstate_bytes = STEP1_HO_COMP_RING * STEP1_HO_COMP_ROW_B; /* 14,336 B */
    const size_t comp_bytes   = (size_t)ctx->num_slots * cstate_bytes;
    for (uint32_t o = 0; o < STEP1_GPU4_OWNERS; ++o) {
        snprintf(nm, sizeof(nm), "ckv%d", k_owners[o]);
        if (!buf_alloc(ctx, rk, nm, comp_bytes, STEP1_GPU4_MEM_COARSE_VRAM, err, err_cap)) return -1;
        snprintf(nm, sizeof(nm), "cscore%d", k_owners[o]);
        if (!buf_alloc(ctx, rk, nm, comp_bytes, STEP1_GPU4_MEM_COARSE_VRAM, err, err_cap)) return -1;
    }

    /* 7. Device kernarg slots (target + draft, 64 B aligned, COARSE local VRAM + guards) */
    Step1Gpu4Buf *ka = buf_alloc(ctx, rk, "kernargs", STEP1_GPU4_PARTS * STEP1_GPU4_KARG_STRIDE,
                                 STEP1_GPU4_MEM_COARSE_VRAM, err, err_cap);
    if (!ka) return -1;
    rk->karg_va[0] = ka->ptr;
    rk->karg_va[1] = ka->ptr + STEP1_GPU4_KARG_STRIDE;

    if (rk->fine_p2p_count != 1u) {
        set_err(err, err_cap, "rank %d fine_p2p_count=%u (expected strictly 1)", rk->rank, rk->fine_p2p_count);
        return -1;
    }
    return 0;
}

static int fill_rank_tables(Step1Gpu4Ctx *ctx, int r, const Step1Gpu4ExtRank *ext,
                            char *err, size_t err_cap) {
    Step1Gpu4Rank *rk = &ctx->rk[r];
    const uint64_t dummy = buf_va(rk, "dummy");
    if (!dummy) { set_err(err, err_cap, "rank %d missing dummy buffer", r); return -1; }

    /* Populate Engram lookup config (englook[2][64] int64) for bank 0 and bank 1 */
    Step1Gpu4Buf *el_buf = buf_find(rk, "englook");
    Step1Gpu4Buf *el_buf_b1 = buf_find(rk, "englook_b1");
    const uint64_t snap_va = buf_va(rk, "snapshot");
    const uint64_t snap_va_b1 = buf_va(rk, "snapshot_b1");
    for (int i = 0; i < 2; ++i) {
        int64_t words[STEP1_HO_ENGRAM_LW];
        if (step1_handoff_fill_englook(words, ext->eng_mult[i], ext->eng_primes[i],
                                       ext->eng_offsets[i], ext->eng_pad_id[i], ext->eng_row0[i],
                                       ext->eng_table_w[i], ext->eng_table_s[i], snap_va) != 0) {
            set_err(err, err_cap, "rank %d fill_englook[%d] failed", r, i);
            return -1;
        }
        memcpy(el_buf->ptr + (size_t)i * sizeof(words), words, sizeof(words));
        if (!ctx->kfd.second_bank) continue;
        if (step1_handoff_fill_englook(words, ext->eng_mult[i], ext->eng_primes[i],
                                       ext->eng_offsets[i], ext->eng_pad_id[i], ext->eng_row0[i],
                                       ext->eng_table_w[i], ext->eng_table_s[i], snap_va_b1) != 0) {
            set_err(err, err_cap, "rank %d fill_englook_b1[%d] failed", r, i);
            return -1;
        }
        memcpy(el_buf_b1->ptr + (size_t)i * sizeof(words), words, sizeof(words));
    }

    /* Fill C1Fp.front (81 pointers), no pick_or_dummy on external pointers */
    for (int i = 0; i < C1_FP_COUNT; ++i) {
        const char *n = k_fp_names[i];
        uint64_t v = 0;
        if (strcmp(n, "R") == 0) v = buf_va(rk, "aRout");
        else if (strcmp(n, "pre") == 0) v = buf_va(rk, "anpre");
        else if (strcmp(n, "post") == 0) v = buf_va(rk, "anpost");
        else if (strcmp(n, "comb") == 0) v = buf_va(rk, "ancomb");
        else if (strcmp(n, "emb") == 0) v = ext->emb;
        else if (strcmp(n, "noise") == 0) v = ext->noise;
        else if (buf_find(rk, n)) v = buf_va(rk, n);
        else {
            int li = find_l_idx(n);
            int lsrc = word_in_list(n, "afnh afnl ahsc ahbs anw") ? 1 : 0;
            v = (li >= 0) ? ext->layer_w[lsrc][li] : 0ull;
        }
        if (!v) { set_err(err, err_cap, "rank %d null fp.front[%s]", r, n); return -1; }
        rk->fp_host.front[i] = v;
    }

    /* Fill C1Fp.attn (38 pointers) including UNROTATED 4-rank peer recv0..recv3 VAs */
    for (int i = 0; i < C1_AT_COUNT; ++i) {
        const char *n = k_at_names[i];
        uint64_t v = 0;
        if (strcmp(n, "kv") == 0) v = dummy; /* unused legacy pool pointer */
        else if (strcmp(n, "rcos") == 0) v = ext->rope_window_cos;
        else if (strcmp(n, "rsin") == 0) v = ext->rope_window_sin;
#if STEP1_TP == 8
        else if (strncmp(n, "recv", 4) == 0) {   /* by step rank, in the address space of this rank's GPU */
            const int p = n[4] - '0', own = p / 4 * 4 == ctx->kfd.rank0;
            v = own ? buf_va(&ctx->rk[p % 4], "recv") : ctx->peer_recv[r][p % 4];
        }
#else
        else if (strcmp(n, "recv0") == 0) v = buf_va(&ctx->rk[0], "recv");
        else if (strcmp(n, "recv1") == 0) v = buf_va(&ctx->rk[1], "recv");
        else if (strcmp(n, "recv2") == 0) v = buf_va(&ctx->rk[2], "recv");
        else if (strcmp(n, "recv3") == 0) v = buf_va(&ctx->rk[3], "recv");
#endif
        else if (buf_find(rk, n)) v = buf_va(rk, n);
        else {
            int li = find_l_idx(n);
            v = (li >= 0) ? ext->layer_w[0][li] : 0ull;
        }
        if (!v) { set_err(err, err_cap, "rank %d null fp.attn[%s]", r, n); return -1; }
        rk->fp_host.attn[i] = v;
    }

    /* Fill C1Fp.layer[0..44]: no stand-in page for a weight that a layer has */
    static const char *k_zero  = " kring lflags ccap wcap cmain crpp cprow cstate bstride irpp ilw imain engw engws enggw engemb ibat kwd kws kmd kms ";
    static const char *k_front = "afnh afnl ahsc ahbs anw";

    for (int row = 0; row < C1_ROWS; ++row) {
        uint64_t *L = rk->fp_host.layer[row];
        const int l = (row == 44) ? 0 : (row == 43 ? 40 : row);
        const int f = (row == 44) ? 0 : (row == 43 ? 40 : row + 1);
        for (int i = 0; i < C1_L_COUNT; ++i)
            L[i] = word_in_list(k_l_names[i], k_zero) ? 0ull : dummy;

        for (int i = 0; i < C1_L_COUNT; ++i) {
            const char *n = k_l_names[i];
            if (word_in_list(n, k_front)) {
                if (row == 39) {
                    if (strcmp(n, "anw") == 0) L[i] = ext->norm;
                } else if (row == 42) {
                    if (strcmp(n, "anw") == 0) L[i] = ext->dnorm;
                } else if (f < 43) {
                    if (!ext->layer_w[f][i]) {
                        set_err(err, err_cap, "rank %d missing front weight layer %d [%s]", r, f, n);
                        return -1;
                    }
                    L[i] = ext->layer_w[f][i];
                }
            } else if (!word_in_list(n, "engw engws enggw") &&
                       step1_gpu4_min_layer_weight_bytes(l, i) > 0ull) {
                if (!ext->layer_w[l][i]) {
                    set_err(err, err_cap, "rank %d missing layer %d weight [%s]", r, l, n);
                    return -1;
                }
                L[i] = ext->layer_w[l][i];
            }
        }

        const int is_global = (l < (int)STEP1_BR_NL && layer_ratio(l) != 0);
        L[find_l_idx("rcos")] = is_global ? ext->rope_global_cos : ext->rope_window_cos;
        L[find_l_idx("rsin")] = is_global ? ext->rope_global_sin : ext->rope_window_sin;

        if (row >= (int)STEP1_BR_NL && row != 44) {
            int j = (row - (int)STEP1_BR_NL > 2) ? 2 : (row - (int)STEP1_BR_NL);
            L[find_l_idx("ksel")]  = buf_va(rk, "ksel_d") + (uint64_t)j * T_SZ * 512u * 16u;
            L[find_l_idx("knsel")] = buf_va(rk, "knsel_d");
        } else {
            L[find_l_idx("ksel")]  = buf_va(rk, "ksel");
            L[find_l_idx("knsel")] = buf_va(rk, "knsel");
        }

        if (row < (int)STEP1_BR_NLT) {
            char kn[24];
            L[find_l_idx("kring")] = 0ull;
            snprintf(kn, sizeof(kn), "kwd%d", row);
            L[find_l_idx("kwd")] = buf_va(rk, kn);
            snprintf(kn, sizeof(kn), "kws%d", row);
            L[find_l_idx("kws")] = buf_va(rk, kn);
        }
        if (row >= (int)STEP1_BR_NL) continue;

        uint64_t fl = (row >= 36 && row <= 38) ? 16ull : 0ull;
        if (row == 0 || row == 13) {
            fl |= 128ull | 512ull;
            const int eng_l = row + 1;
            L[find_l_idx("engw")]  = ext->layer_w[eng_l][find_l_idx("engw")];
            L[find_l_idx("engws")] = ext->layer_w[eng_l][find_l_idx("engws")];
            L[find_l_idx("enggw")] = ext->layer_w[eng_l][find_l_idx("enggw")];
        }

        const int q = layer_ratio(row);
        if (q != 0) {
            const int o = layer_owner(row);
            const int oi = owner_idx(o);
            const int sel = layer_sel(row);
            char nm[24];
            snprintf(nm, sizeof(nm), "irow%d", sel);
            L[find_l_idx("ksel")]  = buf_va(rk, nm);
            snprintf(nm, sizeof(nm), "ibound%d", q);
            L[find_l_idx("knsel")] = buf_va(rk, nm);
            L[find_l_idx("kmd")]   = ext->kmd[oi];
            L[find_l_idx("kms")]   = ext->kms[oi];

            if (sel == row) {
                fl |= 1ull | 8ull | (row == 20 ? 32ull : (row > 20 ? 64ull : 0ull));
                L[find_l_idx("ibat")]    = buf_va(rk, "ibat");
                snprintf(nm, sizeof(nm), "ibound%d", q);
                L[find_l_idx("ibound")]  = buf_va(rk, nm);
                L[find_l_idx("ilog")]    = buf_va(rk, "ilog");
                L[find_l_idx("ilw")]     = ILW_N;
                snprintf(nm, sizeof(nm), "isel%d", row);
                L[find_l_idx("isel")]    = buf_va(rk, nm);
                snprintf(nm, sizeof(nm), "irow%d", row);
                L[find_l_idx("irow")]    = buf_va(rk, nm);
                L[find_l_idx("ibmax")]   = buf_va(rk, "ibmax");
                L[find_l_idx("icand")]   = buf_va(rk, "icand");
                L[find_l_idx("btab")]    = buf_va(rk, "btab");
                L[find_l_idx("bstride")] = C1_BCOLS;
                L[find_l_idx("iplane")]  = ext->iplane[oi];
                L[find_l_idx("iscale")]  = ext->iscale[oi];
                L[find_l_idx("irpp")]    = (uint64_t)(16 / q);
                L[find_l_idx("imain")]   = 0ull;
                L[find_l_idx("cprow")]   = (uint64_t)(16 / q);
                if (o == row) {
                    fl |= 2ull | (q == 1 ? 4ull : 0ull);
                    snprintf(nm, sizeof(nm), "cplan%d", q);
                    L[find_l_idx("cplan")]  = buf_va(rk, nm);
                    snprintf(nm, sizeof(nm), "wplan%d", q);
                    L[find_l_idx("wplan")]  = buf_va(rk, nm);
                    L[find_l_idx("ccap")]   = C1_T;
                    L[find_l_idx("wcap")]   = C1_T;
                    L[find_l_idx("slots")]  = buf_va(rk, "slots");
                    L[find_l_idx("cmain")]  = 0ull;
                    L[find_l_idx("crpp")]   = (uint64_t)(16 / q);
                    L[find_l_idx("cplane")] = ext->iplane[oi];
                    snprintf(nm, sizeof(nm), "ckv%d", o);
                    L[find_l_idx("ckv")]    = buf_va(rk, nm);
                    snprintf(nm, sizeof(nm), "cscore%d", o);
                    L[find_l_idx("cscore")] = buf_va(rk, nm);
                    L[find_l_idx("cstate")] = STEP1_HO_COMP_RING * STEP1_HO_COMP_ROW_B;
                }
            }
        }
        L[find_l_idx("lflags")] = fl;
    }

    /* Fill C1Tp (27 pointers, incl. device VRAM outsl and host coherent outh) */
    for (int i = 0; i < C1_TP_COUNT; ++i) {
        const char *n = k_tp_names[i];
        uint64_t v = 0;
        if (strcmp(n, "outh") == 0) v = (uint64_t)(uintptr_t)rk->outh;
        else if (strcmp(n, "hw") == 0) v = ext->hw;
        else if (strcmp(n, "mw1") == 0) v = ext->mw1;
        else if (strcmp(n, "mw2") == 0) v = ext->mw2;
        else v = buf_va(rk, n);
        if (!v) { set_err(err, err_cap, "rank %d null tp[%s]", r, n); return -1; }
        rk->tp_host.slot[i] = v;
    }

    /* Fill C1Ctx (30 pointers, incl. wd0..2 and ws0..2, roff = valid 0s) */
    for (int i = 0; i < C1_CTX_COUNT; ++i) {
        const char *n = k_cx_names[i];
        uint64_t v = 0;
        if (strcmp(n, "ring") == 0) v = dummy; /* unused legacy pool pointer */
        else if (strcmp(n, "roff") == 0) v = buf_va(rk, "ctx_roff");
        else if (strcmp(n, "rcos") == 0) v = buf_va(rk, "ctx_rcos");
        else if (strcmp(n, "rsin") == 0) v = buf_va(rk, "ctx_rsin");
        else if (strcmp(n, "kvw") == 0)  v = buf_va(rk, "ctx_kvw");
        else if (strcmp(n, "mpw") == 0)  v = ext->mpw;
        else if (strcmp(n, "mps") == 0)  v = ext->mps;
        else if (strcmp(n, "mnw") == 0)  v = ext->mnw;
        else if (strncmp(n, "wkv", 3) == 0) v = ext->wkv[n[3] - '0'];
        else if (strncmp(n, "wks", 3) == 0) v = ext->wks[n[3] - '0'];
        else if (strncmp(n, "knw", 3) == 0) v = ext->knw[n[3] - '0'];
        else if (strncmp(n, "wd", 2) == 0) {
            char kn[24]; snprintf(kn, sizeof(kn), "kwd%d", 40 + (n[2] - '0'));
            v = buf_va(rk, kn);
        } else if (strncmp(n, "ws", 2) == 0) {
            char kn[24]; snprintf(kn, sizeof(kn), "kws%d", 40 + (n[2] - '0'));
            v = buf_va(rk, kn);
        } else {
            v = buf_va(rk, n);
        }
        if (!v) { set_err(err, err_cap, "rank %d null cx[%s]", r, n); return -1; }
        rk->cx_host.slot[i] = v;
    }

    memcpy(buf_find(rk, "fptab")->ptr,  &rk->fp_host, sizeof(rk->fp_host));
    memcpy(buf_find(rk, "tptab")->ptr,  &rk->tp_host, sizeof(rk->tp_host));
    memcpy(buf_find(rk, "ctxtab")->ptr, &rk->cx_host, sizeof(rk->cx_host));

    if (!ctx->kfd.second_bank) return 0;
    /* Build bank 1 pointer tables (identical static/shared pointers, remapped banked per-step inputs) */
    rk->fp_host_b1 = rk->fp_host;
    rk->tp_host_b1 = rk->tp_host;
    rk->cx_host_b1 = rk->cx_host;
    for (int i = 0; i < C1_FP_COUNT; ++i) {
        const char *n = k_fp_names[i];
        if      (strcmp(n, "ctxtab")  == 0) rk->fp_host_b1.front[i] = buf_va(rk, "ctxtab_b1");
        else if (strcmp(n, "tids")    == 0) rk->fp_host_b1.front[i] = buf_va(rk, "tids_b1");
        else if (strcmp(n, "englook") == 0) rk->fp_host_b1.front[i] = buf_va(rk, "englook_b1");
        else if (strcmp(n, "kmeta")   == 0) rk->fp_host_b1.front[i] = buf_va(rk, "kmeta_b1");
        else if (strcmp(n, "kvw")     == 0) rk->fp_host_b1.front[i] = buf_va(rk, "kvw_b1");
        else if (strcmp(n, "rpos")    == 0) rk->fp_host_b1.front[i] = buf_va(rk, "rpos_b1");
    }
    for (int i = 0; i < C1_AT_COUNT; ++i) {
        if (strcmp(k_at_names[i], "ss") == 0) rk->fp_host_b1.attn[i] = buf_va(rk, "ss_b1");
    }
    for (int row = 0; row < (int)STEP1_BR_NL; ++row) {
        const int q = layer_ratio(row);
        if (q == 0) continue;
        uint64_t *L = rk->fp_host_b1.layer[row];
        char nm[24];
        snprintf(nm, sizeof(nm), "ibound%d_b1", q);
        L[find_l_idx("knsel")] = buf_va(rk, nm);
        if (layer_sel(row) == row) {
            L[find_l_idx("ibound")] = buf_va(rk, nm);
            if (layer_owner(row) == row) {
                snprintf(nm, sizeof(nm), "cplan%d_b1", q);
                L[find_l_idx("cplan")] = buf_va(rk, nm);
                snprintf(nm, sizeof(nm), "wplan%d_b1", q);
                L[find_l_idx("wplan")] = buf_va(rk, nm);
            }
        }
    }
    for (int i = 0; i < C1_TP_COUNT; ++i) {
        const char *n = k_tp_names[i];
        if      (strcmp(n, "tcom")   == 0) rk->tp_host_b1.slot[i] = buf_va(rk, "tcom_b1");
        else if (strcmp(n, "mbest")  == 0) rk->tp_host_b1.slot[i] = buf_va(rk, "mbest_b1");
        else if (strcmp(n, "dids")   == 0) rk->tp_host_b1.slot[i] = buf_va(rk, "dids_b1");
        else if (strcmp(n, "sparam") == 0) rk->tp_host_b1.slot[i] = buf_va(rk, "sparam_b1");
    }
    for (int i = 0; i < C1_CTX_COUNT; ++i) {
        const char *n = k_cx_names[i];
        if      (strcmp(n, "rcos") == 0) rk->cx_host_b1.slot[i] = buf_va(rk, "ctx_rcos_b1");
        else if (strcmp(n, "rsin") == 0) rk->cx_host_b1.slot[i] = buf_va(rk, "ctx_rsin_b1");
        else if (strcmp(n, "kvw")  == 0) rk->cx_host_b1.slot[i] = buf_va(rk, "ctx_kvw_b1");
    }
    memcpy(buf_find(rk, "fptab_b1")->ptr,  &rk->fp_host_b1, sizeof(rk->fp_host_b1));
    memcpy(buf_find(rk, "tptab_b1")->ptr,  &rk->tp_host_b1, sizeof(rk->tp_host_b1));
    memcpy(buf_find(rk, "ctxtab_b1")->ptr, &rk->cx_host_b1, sizeof(rk->cx_host_b1));
    return 0;
}

static int ptr_is_known(const Step1Gpu4Ctx *ctx, int r, const Step1Gpu4ExtRank *ext, uint64_t v) {
    if (v == 0) return 0;
    const Step1Gpu4Rank *rk = &ctx->rk[r];
    for (uint32_t i = 0; i < rk->n_bufs; ++i) {
        uint64_t base = (uint64_t)(uintptr_t)rk->bufs[i].ptr;
        if (v >= base && v < base + rk->bufs[i].bytes) return 1;
    }
    for (int p = 0; p < (int)STEP1_GPU4_RANKS; ++p) {
        const Step1Gpu4Buf *rb = buf_find_c(&ctx->rk[p], "recv");
        if (rb) {
            uint64_t base = (uint64_t)(uintptr_t)rb->ptr;
            if (v >= base && v < base + rb->bytes) return 1;
        }
#if STEP1_TP == 8
        if (v == ctx->peer_recv[r][p]) return 1;
#endif
    }
    if (!ext) return 0;
    for (int o = 0; o < (int)STEP1_GPU4_OWNERS; ++o)
        if (v == ext->kmd[o] || v == ext->kms[o] || v == ext->iplane[o] || v == ext->iscale[o]) return 1;
    if (v == ext->rope_window_cos || v == ext->rope_window_sin ||
        v == ext->rope_global_cos || v == ext->rope_global_sin ||
        v == ext->emb || v == ext->noise || v == ext->hw || v == ext->mw1 || v == ext->mw2 ||
        v == ext->norm || v == ext->dnorm || v == ext->mpw || v == ext->mps || v == ext->mnw)
        return 1;
    for (int j = 0; j < 3; ++j)
        if (v == ext->wkv[j] || v == ext->wks[j] || v == ext->knw[j]) return 1;
    for (int ly = 0; ly < 43; ++ly)
        for (int k = 0; k < C1_L_COUNT; ++k)
            if (ext->layer_w[ly][k] && v == ext->layer_w[ly][k]) return 1;
    return 0;
}

int step1_gpu4_walk_tables(const Step1Gpu4Ctx *ctx, const Step1Gpu4ExtRank ext[STEP1_GPU4_RANKS],
                           char *err, size_t err_cap) {
    if (!ctx || !ctx->initialized || !ctx->wt_kfd.initialized) return 1;
    static const char *k_values  = " kring lflags ccap wcap cmain crpp cprow cstate bstride irpp ilw imain ";
    static const char *k_optzero = " engw engws enggw engemb ibat kwd kws kmd kms ";
    int bad = 0;
    for (int r = 0; r < (int)STEP1_GPU4_RANKS; ++r) {
        const Step1Gpu4Rank *rk = &ctx->rk[r];
        const Step1BridgeRank *br = &ctx->bridge_ranks[r];
        const Step1Gpu4ExtRank *ex = ext ? &ext[r] : NULL;
        const uint64_t dummy = buf_va(rk, "dummy");
        if (!br->outsl_va || br->outsl_va != rk->tp_host.slot[25] ||
            br->outsl_va == (uint64_t)(uintptr_t)br->outh) {
            if (!bad) set_err(err, err_cap, "rank %d invalid outsl_va wiring", r);
            bad++;
        }
        if (!br->wt_desc_va || br->wt_desc_va != (uint64_t)(uintptr_t)ctx->wt_kfd.rk[r].wt_desc_va) {
            if (!bad) set_err(err, err_cap, "rank %d invalid wt_desc_va wiring", r);
            bad++;
        }
        if (ctx->kfd.second_bank) {
            if (!br->has_bank1 || !br->bank[1].fp_va || !br->bank[1].tp_va ||
                br->bank[1].fp_va == br->bank[0].fp_va || br->bank[1].tp_va == br->bank[0].tp_va ||
                br->bank[1].cnt_va == br->bank[0].cnt_va || br->bank[1].ss_va == br->bank[0].ss_va ||
                br->bank[1].tcom_va == br->bank[0].tcom_va || br->bank[1].sparam_va == br->bank[0].sparam_va ||
                br->bank[1].tids_va == br->bank[0].tids_va || br->bank[1].dids_va == br->bank[0].dids_va ||
                br->bank[1].snap_va == br->bank[0].snap_va || br->bank[1].wt_desc_va != buf_va(rk, "wt_desc_b1") ||
                br->bank[1].wt_desc_va == br->bank[0].wt_desc_va ||
                rk->fp_host_b1.front[find_fp_idx("englook")] != buf_va(rk, "englook_b1") ||
                rk->fp_host_b1.front[find_fp_idx("ctxtab")] != buf_va(rk, "ctxtab_b1")) {
                if (!bad) set_err(err, err_cap, "rank %d invalid bank1 wiring", r);
                bad++;
            }
        }
        for (int i = 0; i < C1_FP_COUNT; ++i) {
            uint64_t v = rk->fp_host.front[i];
            if (v == dummy || !ptr_is_known(ctx, r, ex, v)) {
                if (!bad) set_err(err, err_cap, "rank %d bad fp.front[%s]=0x%llx", r, k_fp_names[i], (unsigned long long)v);
                bad++;
            }
            if (!br->has_bank1) continue;
            uint64_t v1 = rk->fp_host_b1.front[i];
            if (v1 == dummy || !ptr_is_known(ctx, r, ex, v1)) {
                if (!bad) set_err(err, err_cap, "rank %d bad fp_b1.front[%s]=0x%llx", r, k_fp_names[i], (unsigned long long)v1);
                bad++;
            }
        }
        for (int i = 0; i < C1_AT_COUNT; ++i) {
            uint64_t v = rk->fp_host.attn[i];
            if ((strcmp(k_at_names[i], "kv") != 0 && v == dummy) || !ptr_is_known(ctx, r, ex, v)) {
                if (!bad) set_err(err, err_cap, "rank %d bad fp.attn[%s]=0x%llx", r, k_at_names[i], (unsigned long long)v);
                bad++;
            }
            if (!br->has_bank1) continue;
            uint64_t v1 = rk->fp_host_b1.attn[i];
            if ((strcmp(k_at_names[i], "kv") != 0 && v1 == dummy) || !ptr_is_known(ctx, r, ex, v1)) {
                if (!bad) set_err(err, err_cap, "rank %d bad fp_b1.attn[%s]=0x%llx", r, k_at_names[i], (unsigned long long)v1);
                bad++;
            }
        }
        for (int i = 0; i < C1_TP_COUNT; ++i) {
            uint64_t v = rk->tp_host.slot[i];
            if (v == dummy || !ptr_is_known(ctx, r, ex, v)) {
                if (!bad) set_err(err, err_cap, "rank %d bad tp[%s]=0x%llx", r, k_tp_names[i], (unsigned long long)v);
                bad++;
            }
            if (!br->has_bank1) continue;
            uint64_t v1 = rk->tp_host_b1.slot[i];
            if (v1 == dummy || !ptr_is_known(ctx, r, ex, v1)) {
                if (!bad) set_err(err, err_cap, "rank %d bad tp_b1[%s]=0x%llx", r, k_tp_names[i], (unsigned long long)v1);
                bad++;
            }
        }
        for (int i = 0; i < C1_CTX_COUNT; ++i) {
            uint64_t v = rk->cx_host.slot[i];
            if ((strcmp(k_cx_names[i], "ring") != 0 && v == dummy) || !ptr_is_known(ctx, r, ex, v)) {
                if (!bad) set_err(err, err_cap, "rank %d bad cx[%s]=0x%llx", r, k_cx_names[i], (unsigned long long)v);
                bad++;
            }
            if (!br->has_bank1) continue;
            uint64_t v1 = rk->cx_host_b1.slot[i];
            if ((strcmp(k_cx_names[i], "ring") != 0 && v1 == dummy) || !ptr_is_known(ctx, r, ex, v1)) {
                if (!bad) set_err(err, err_cap, "rank %d bad cx_b1[%s]=0x%llx", r, k_cx_names[i], (unsigned long long)v1);
                bad++;
            }
        }
        for (int row = 0; row < C1_ROWS; ++row) {
            const int l = (row == 44) ? 0 : (row == 43 ? 40 : row);
            const int is_global = (l < (int)STEP1_BR_NL && layer_ratio(l) != 0);
            if (ex) {
                const uint64_t want_cos = is_global ? ex->rope_global_cos : ex->rope_window_cos;
                const uint64_t want_sin = is_global ? ex->rope_global_sin : ex->rope_window_sin;
                if (rk->fp_host.layer[row][find_l_idx("rcos")] != want_cos ||
                    rk->fp_host.layer[row][find_l_idx("rsin")] != want_sin) {
                    if (!bad) set_err(err, err_cap, "rank %d row %d RoPE global/window mismatch", r, row);
                    bad++;
                }
            }
            for (int i = 0; i < C1_L_COUNT; ++i) {
                const char *n = k_l_names[i];
                uint64_t v = rk->fp_host.layer[row][i];
                if (word_in_list(n, "engw engws enggw")) {
                    if (row == 0 || row == 13) {
                        if (v == 0 || v == dummy || (ex && v != ex->layer_w[row + 1][i])) {
                            if (!bad) set_err(err, err_cap, "rank %d row %d bad engram weight [%s]", r, row, n);
                            bad++;
                        }
                    } else if (v != 0) {
                        if (!bad) set_err(err, err_cap, "rank %d row %d unexpected non-zero [%s]", r, row, n);
                        bad++;
                    }
                    continue;
                }
                if (word_in_list(n, k_values)) continue;
                if (v == 0 && word_in_list(n, k_optzero)) continue;
                /* Never allow a required weight on an active layer to alias the 2 MiB dummy */
                if (step1_gpu4_min_layer_weight_bytes(l, i) > 0ull && v == dummy &&
                    !word_in_list(n, "afnh afnl ahsc ahbs anw engw engws enggw")) {
                    if (!bad) set_err(err, err_cap, "rank %d layer[%d][%s] aliases dummy!", r, row, n);
                    bad++;
                } else if (!ptr_is_known(ctx, r, ex, v)) {
                    if (!bad) set_err(err, err_cap, "rank %d bad layer[%d][%s]=0x%llx", r, row, n, (unsigned long long)v);
                    bad++;
                }
                if (!br->has_bank1) continue;
                uint64_t v1 = rk->fp_host_b1.layer[row][i];
                if (v1 == 0 && word_in_list(n, k_optzero)) continue;
                if (step1_gpu4_min_layer_weight_bytes(l, i) > 0ull && v1 == dummy &&
                    !word_in_list(n, "afnh afnl ahsc ahbs anw engw engws enggw")) {
                    if (!bad) set_err(err, err_cap, "rank %d layer_b1[%d][%s] aliases dummy!", r, row, n);
                    bad++;
                } else if (!ptr_is_known(ctx, r, ex, v1)) {
                    if (!bad) set_err(err, err_cap, "rank %d bad layer_b1[%d][%s]=0x%llx", r, row, n, (unsigned long long)v1);
                    bad++;
                }
                if (word_in_list(n, "knsel ibound cplan wplan") && v != 0 && v != dummy && v1 == v) {
                    /* Bank 1 must point to distinct per-step knsel/ibound/cplan/wplan whenever banked */
                    if (strcmp(n, "knsel") != 0 || (l < (int)STEP1_BR_NL && layer_ratio(l) != 0)) {
                        if (!bad) set_err(err, err_cap, "rank %d layer_b1[%d][%s] aliases bank0!", r, row, n);
                        bad++;
                    }
                }
            }
        }
    }
    return bad;
}

/* ---- Step1BridgeOps callbacks wired to KFD multi-GPU runtime ---- */
static int gpu4_zero_dev(void *vctx, int rank, uint64_t dev_va, size_t bytes) {
    Step1Gpu4Ctx *ctx = (Step1Gpu4Ctx *)vctx;
    if (!ctx || rank < 0 || rank >= (int)STEP1_GPU4_RANKS || !dev_va) return -1;
    if (ctx->kfd.is_live_gpu && !ctx->allow_peer_gpu_writes && rank > 0) return -1;
#if STEP1_TP == 8
    /* the ranks of the other process write into recv: this process clears it once, before it is shared */
    const uint64_t rv = ctx->bridge_ranks[rank].recv_va;
    if (dev_va < rv + C1_RECV_BYTES && dev_va + bytes > rv) return -1;
#endif
    if (ctx->fast_host && bytes >= 64u) { gpu4_stream_zero((void *)(uintptr_t)dev_va, bytes); ctx->stream_dirty = 1; }
    else memset((void *)(uintptr_t)dev_va, 0, bytes);
    return 0;
}

static int gpu4_put_dev(void *vctx, int rank, uint64_t dev_va, const void *src, size_t bytes) {
    Step1Gpu4Ctx *ctx = (Step1Gpu4Ctx *)vctx;
    if (!ctx || rank < 0 || rank >= (int)STEP1_GPU4_RANKS || !dev_va || !src) return -1;
    if (ctx->kfd.is_live_gpu && !ctx->allow_peer_gpu_writes && rank > 0) return -1;
    /* Bound every full-KV page ID written to btab (full or delta offset) against ctx->main_pages before launch */
    const uint64_t bt0 = ctx->bridge_ranks[rank].btab_va;
    const uint64_t bt_span = (uint64_t)C1_BCOLS * 4u;
    if (bt0 && dev_va >= bt0 && dev_va < bt0 + bt_span) {
        const uint64_t off = dev_va - bt0;
        if ((off & 3u) != 0u || (bytes & 3u) != 0u || (uint64_t)bytes > bt_span - off) return -1;
        const uint32_t *pids = (const uint32_t *)src;
        const size_t n_pages = bytes / 4u;
        for (size_t i = 0; i < n_pages; ++i) {
            if (pids[i] >= ctx->main_pages) return -1;
        }
    }
    if (ctx->fast_host && bytes >= 64u) { gpu4_stream_put((void *)(uintptr_t)dev_va, src, bytes); ctx->stream_dirty = 1; }
    else memcpy((void *)(uintptr_t)dev_va, src, bytes);
    return 0;
}

static int gpu4_get_dev(void *vctx, int rank, void *dst, uint64_t dev_va, size_t bytes) {
    Step1Gpu4Ctx *ctx = (Step1Gpu4Ctx *)vctx;
    if (!ctx || rank < 0 || rank >= (int)STEP1_GPU4_RANKS || !dev_va || !dst) return -1;
    if (ctx->stream_dirty) { _mm_sfence(); ctx->stream_dirty = 0; }
    memcpy(dst, (const void *)(uintptr_t)dev_va, bytes);
    return 0;
}

#if STEP1_TP == 8
/* Offset of coherent host STOP word inside 4 KiB pinned outh page (OUTH_HOST_STOP_OFF). */
#define STEP1_OUTH_HOST_STOP_OFF 2056u

static uint32_t gpu4_read_host_stop(const Step1Gpu4Rank *rk) {
    if (!rk || !rk->outh) return 0u;
    return *(const volatile uint32_t *)((const uint8_t *)rk->outh + STEP1_OUTH_HOST_STOP_OFF);
}

#endif
static int gpu4_enqueue_step(void *vctx, int rank, const C1Args *args, int is_draft) {
    Step1Gpu4Ctx *ctx = (Step1Gpu4Ctx *)vctx;
    if (!ctx || !ctx->initialized || !args || rank < 0 || rank >= (int)STEP1_GPU4_RANKS) return -1;
#if STEP1_TP == 8
    if (!ctx->allow_peer_gpu_writes || ctx->stop_latched) return -1;
    if (ctx->kfd.is_fatal && ctx->kfd.is_fatal(ctx->kfd_ctx) != 0) { ctx->stop_latched = 1; return -1; }
    if (!ctx->kfd.has_cluster_packets || !ctx->kfd.has_cluster_packets(ctx->kfd_ctx)) { ctx->stop_latched = 1; return -1; }
    if (gpu4_read_host_stop(&ctx->rk[rank]) != 0u) { ctx->stop_latched = 1; return -1; }

    const int part = is_draft ? 1 : 0;
    /* STOP_DANGER Point 1 state machine:
     *   0 (idle) -> target (1) -> draft (2).
     * Blocks standalone draft (0->draft), duplicate target (1/2->target), and duplicate draft (2->draft). */
    if (part == 0 && ctx->enqueue_state[rank] != 0u) { ctx->stop_latched = 1; return -1; }
    if (part == 1 && ctx->enqueue_state[rank] != 1u) { ctx->stop_latched = 1; return -1; }
#else
    if (!ctx->allow_peer_gpu_writes) return -1;
    if (ctx->kfd.is_fatal && ctx->kfd.is_fatal(ctx->kfd_ctx) != 0) return -1;
    if (!ctx->kfd.has_cluster_packets || !ctx->kfd.has_cluster_packets(ctx->kfd_ctx)) return -1;

    const int part = is_draft ? 1 : 0;
#endif
    const Step1Gpu4Rank *rk = &ctx->rk[rank];
    const Step1Gpu4Obj *obj = &rk->obj[part];

    if (!obj->desc_va || obj->private_seg_fixed != 0u || obj->kernarg_size != C1_ARG_BYTES) return -1;
    if (obj->lds_bytes != C1_LDS || obj->group_seg_fixed > obj->lds_bytes) return -1;
    if (obj->grid_wgs != C1_GROUPS || obj->block_x != C1_THREADS || obj->cluster_x != C1_CLUSTER) return -1;
    if (obj->block_x > obj->max_flat_wg || (obj->reqd_wg_x && obj->reqd_wg_x != obj->block_x)) return -1;

    const uint32_t grid_x = obj->grid_wgs * obj->block_x;
    if ((grid_x % (obj->block_x * obj->cluster_x)) != 0u) return -1;
    const uint32_t block_x_packed = obj->block_x | (obj->cluster_x << 16);

    if (ctx->stream_dirty) { _mm_sfence(); ctx->stream_dirty = 0; }
    memcpy(rk->karg_va[part], args, sizeof(C1Args));

    if (ctx->kfd.enqueue_cluster(ctx->kfd_ctx, rk->gpu, obj->desc_va, rk->karg_va[part],
                                 grid_x, block_x_packed, obj->lds_bytes) != 0) {
#if STEP1_TP == 8
        ctx->stop_latched = 1;
#endif
        return -1;
    }

#if STEP1_TP == 8
    if (ctx->kfd.is_fatal && ctx->kfd.is_fatal(ctx->kfd_ctx) != 0) { ctx->stop_latched = 1; return -1; }
    if (part) {
        ctx->enqueue_state[rank] = 2u;
        ctx->dispatches_draft++;
    } else {
        ctx->enqueue_state[rank] = 1u;
        ctx->dispatches_target++;
    }
#else
    if (ctx->kfd.is_fatal && ctx->kfd.is_fatal(ctx->kfd_ctx) != 0) return -1;
    if (part) ctx->dispatches_draft++;
    else      ctx->dispatches_target++;
#endif
    return 0;
}

static int gpu4_enqueue_wt_copy(void *vctx, int rank, uint64_t wt_desc_va) {
    Step1Gpu4Ctx *ctx = (Step1Gpu4Ctx *)vctx;
    if (!ctx || !ctx->initialized || !ctx->wt_kfd.initialized) return -1;
    if (!ctx->allow_peer_gpu_writes) return -1;
    if (ctx->kfd.is_fatal && ctx->kfd.is_fatal(ctx->kfd_ctx) != 0) return -1;
    if (rank < 0 || rank >= (int)STEP1_GPU4_RANKS) return -1;
    if (wt_desc_va != (uint64_t)(uintptr_t)ctx->wt_kfd.rk[rank].wt_desc_va &&
        (!ctx->bridge_ranks[rank].has_bank1 || wt_desc_va != ctx->bridge_ranks[rank].bank[1].wt_desc_va)) return -1;
    if (ctx->stream_dirty) { _mm_sfence(); ctx->stream_dirty = 0; }
    if (step1_wt_kfd_enqueue(&ctx->wt_kfd, rank, wt_desc_va) != 0) return -1;
    if (ctx->kfd.is_fatal && ctx->kfd.is_fatal(ctx->kfd_ctx) != 0) return -1;
    ctx->dispatches_wt++;
    return 0;
}

static int gpu4_enqueue_hi_copy(void *vctx, int rank, uint64_t hi_desc_va) {
    Step1Gpu4Ctx *ctx = (Step1Gpu4Ctx *)vctx;
    if (!ctx || !ctx->initialized || !ctx->hi_kfd.initialized) return -1;
    if (!ctx->allow_peer_gpu_writes) return -1;
    if (ctx->kfd.is_fatal && ctx->kfd.is_fatal(ctx->kfd_ctx) != 0) return -1;
    if (rank < 0 || rank >= (int)STEP1_GPU4_RANKS) return -1;
    if (hi_desc_va != (uint64_t)(uintptr_t)ctx->hi_kfd.rk[rank].hi_desc_va) return -1;
    if (ctx->stream_dirty) { _mm_sfence(); ctx->stream_dirty = 0; }
    if (step1_hi_kfd_enqueue(&ctx->hi_kfd, rank, hi_desc_va) != 0) return -1;
    if (ctx->kfd.is_fatal && ctx->kfd.is_fatal(ctx->kfd_ctx) != 0) return -1;
    ctx->dispatches_hi++;
    return 0;
}

static int gpu4_kick_and_sync(void *vctx) {
    Step1Gpu4Ctx *ctx = (Step1Gpu4Ctx *)vctx;
#if STEP1_TP == 8
    if (!ctx || !ctx->initialized || !ctx->allow_peer_gpu_writes || ctx->stop_latched) return -1;
    /* Require identical non-zero batch state across all ranks: either all target-only (1) or all target+draft (2). */
    const uint8_t want_state = ctx->enqueue_state[0];
    if (want_state != 1u && want_state != 2u) { ctx->stop_latched = 1; return -1; }
    for (int r = 0; r < (int)STEP1_GPU4_RANKS; ++r) {
        if (ctx->enqueue_state[r] != want_state || gpu4_read_host_stop(&ctx->rk[r]) != 0u) {
            ctx->stop_latched = 1;
            return -1;
        }
    }
    if (ctx->stream_dirty) { _mm_sfence(); ctx->stream_dirty = 0; }
    /* Check g_mgpu_fatal before kick_all() so a dropped packet never kicks peer ranks */
    if (ctx->kfd.is_fatal && ctx->kfd.is_fatal(ctx->kfd_ctx) != 0) { ctx->stop_latched = 1; return -1; }
    if (want_state != 2u) { ctx->stop_latched = 1; return -1; }   /* both processes always launch target and draft */
#else
    if (!ctx || !ctx->initialized || !ctx->allow_peer_gpu_writes) return -1;
    if (ctx->stream_dirty) { _mm_sfence(); ctx->stream_dirty = 0; }
    /* Check g_mgpu_fatal before kick_all() so a dropped packet never kicks peer ranks */
    if (ctx->kfd.is_fatal && ctx->kfd.is_fatal(ctx->kfd_ctx) != 0) return -1;
#endif
    ctx->kfd.kick_all(ctx->kfd_ctx);
#if STEP1_TP == 8
    if (ctx->kfd.ring(ctx->kfd_ctx) != 0) {   /* the STOP words are set by now: the wait ends soon, nothing is launched again */
        ctx->stop_latched = 1;
        if (ctx->kfd.sync_all(ctx->kfd_ctx) != 0) ctx->wait_failed = 1;
        memset(ctx->enqueue_state, 0, sizeof(ctx->enqueue_state));
        return -1;
    }
#endif
    if (ctx->after_kick) ctx->after_kick(ctx->after_kick_ctx);
#if STEP1_TP == 8
    const int s_rc = ctx->kfd.sync_all(ctx->kfd_ctx);
    if (s_rc != 0) ctx->wait_failed = 1;
    memset(ctx->enqueue_state, 0, sizeof(ctx->enqueue_state));
    if (s_rc != 0) { ctx->stop_latched = 1; return -1; }
    if (ctx->kfd.is_fatal && ctx->kfd.is_fatal(ctx->kfd_ctx) != 0) { ctx->stop_latched = 1; return -1; }
#else
    if (ctx->kfd.sync_all(ctx->kfd_ctx) != 0) return -1;
    if (ctx->kfd.is_fatal && ctx->kfd.is_fatal(ctx->kfd_ctx) != 0) return -1;
#endif
    if (ctx->check_guards_on_sync) {
        char why[256] = "";
        if (step1_gpu4_check_guards(ctx, why, sizeof why) != 0) { fprintf(stderr, "server: one-launch step: GUARD OVERWRITTEN: %s\n", why); return -1; }
    }
    return 0;
}

static void populate_bridge_rank(Step1Gpu4Ctx *ctx, int r) {
    Step1Gpu4Rank *rk = &ctx->rk[r];
    Step1BridgeRank *br = &ctx->bridge_ranks[r];
    memset(br, 0, sizeof(*br));
    br->recv_va     = buf_va(rk, "recv");
#if STEP1_TP == 8
    for (int p = 0; p < 4; ++p) br->recv_low[p] = ctx->kfd.rank0 == 0 ? buf_va(&ctx->rk[p], "recv") : ctx->peer_recv[r][p];
#endif
    br->cnt_va      = buf_va(rk, "cnt");
    br->ss_va       = buf_va(rk, "ss");
    br->tcom_va     = buf_va(rk, "tcom");
    br->mbest_va    = buf_va(rk, "mbest");
    br->cyc_va      = buf_va(rk, "cyc");
    br->fp_va       = buf_va(rk, "fptab");
    br->tp_va       = buf_va(rk, "tptab");
    br->mid8_va     = buf_va(rk, "mid8");
    br->qr8_va      = buf_va(rk, "qr8");
    br->ypart_va    = buf_va(rk, "ypart");
    br->y8_va       = buf_va(rk, "y8");
    br->tpep_va     = buf_va(rk, "tpep");
    br->tids_va     = buf_va(rk, "tids");
    br->dids_va     = buf_va(rk, "dids");
    br->sparam_va   = buf_va(rk, "sparam");
    br->snap_va     = buf_va(rk, "snapshot");
    br->kmeta_va    = buf_va(rk, "kmeta");
    br->kvw_va      = buf_va(rk, "kvw");
    br->ctx_kvw_va  = buf_va(rk, "ctx_kvw");
    br->rpos_va     = buf_va(rk, "rpos");
    br->ibat_va     = buf_va(rk, "ibat");
    br->ibound1_va  = buf_va(rk, "ibound1");
    br->ibound2_va  = buf_va(rk, "ibound2");
    br->cplan1_va   = buf_va(rk, "cplan1");
    br->cplan2_va   = buf_va(rk, "cplan2");
    br->wplan1_va   = buf_va(rk, "wplan1");
    br->wplan2_va   = buf_va(rk, "wplan2");
    br->slots_va    = buf_va(rk, "slots");
    br->dgeom_va    = buf_va(rk, "dgeom");
    br->btab_va     = buf_va(rk, "btab");
    br->ctx_rcos_va = buf_va(rk, "ctx_rcos");
    br->ctx_rsin_va = buf_va(rk, "ctx_rsin");
    br->mids_va     = buf_va(rk, "mids");
    br->wt_desc_va  = (uint64_t)(uintptr_t)ctx->wt_kfd.rk[r].wt_desc_va;
    br->outsl_va    = buf_va(rk, "outsl");
    br->outh        = rk->outh;

    /* Populate bank[0] (matching top-level VAs) and bank[1] (overlap prep double-buffer VAs) */
    br->bank[0].cnt_va      = br->cnt_va;
    br->bank[0].ss_va       = br->ss_va;
    br->bank[0].tcom_va     = br->tcom_va;
    br->bank[0].mbest_va    = br->mbest_va;
    br->bank[0].fp_va       = br->fp_va;
    br->bank[0].tp_va       = br->tp_va;
    br->bank[0].tids_va     = br->tids_va;
    br->bank[0].dids_va     = br->dids_va;
    br->bank[0].sparam_va   = br->sparam_va;
    br->bank[0].snap_va     = br->snap_va;
    br->bank[0].kmeta_va    = br->kmeta_va;
    br->bank[0].kvw_va      = br->kvw_va;
    br->bank[0].ctx_kvw_va  = br->ctx_kvw_va;
    br->bank[0].rpos_va     = br->rpos_va;
    br->bank[0].ibound1_va  = br->ibound1_va;
    br->bank[0].ibound2_va  = br->ibound2_va;
    br->bank[0].cplan1_va   = br->cplan1_va;
    br->bank[0].cplan2_va   = br->cplan2_va;
    br->bank[0].wplan1_va   = br->wplan1_va;
    br->bank[0].wplan2_va   = br->wplan2_va;
    br->bank[0].ctx_rcos_va = br->ctx_rcos_va;
    br->bank[0].ctx_rsin_va = br->ctx_rsin_va;
    br->bank[0].wt_desc_va  = br->wt_desc_va;
    if (ctx->kfd.second_bank) {
        br->bank[1].cnt_va      = buf_va(rk, "cnt_b1");
        br->bank[1].ss_va       = buf_va(rk, "ss_b1");
        br->bank[1].tcom_va     = buf_va(rk, "tcom_b1");
        br->bank[1].mbest_va    = buf_va(rk, "mbest_b1");
        br->bank[1].fp_va       = buf_va(rk, "fptab_b1");
        br->bank[1].tp_va       = buf_va(rk, "tptab_b1");
        br->bank[1].tids_va     = buf_va(rk, "tids_b1");
        br->bank[1].dids_va     = buf_va(rk, "dids_b1");
        br->bank[1].sparam_va   = buf_va(rk, "sparam_b1");
        br->bank[1].snap_va     = buf_va(rk, "snapshot_b1");
        br->bank[1].kmeta_va    = buf_va(rk, "kmeta_b1");
        br->bank[1].kvw_va      = buf_va(rk, "kvw_b1");
        br->bank[1].ctx_kvw_va  = buf_va(rk, "ctx_kvw_b1");
        br->bank[1].rpos_va     = buf_va(rk, "rpos_b1");
        br->bank[1].ibound1_va  = buf_va(rk, "ibound1_b1");
        br->bank[1].ibound2_va  = buf_va(rk, "ibound2_b1");
        br->bank[1].cplan1_va   = buf_va(rk, "cplan1_b1");
        br->bank[1].cplan2_va   = buf_va(rk, "cplan2_b1");
        br->bank[1].wplan1_va   = buf_va(rk, "wplan1_b1");
        br->bank[1].wplan2_va   = buf_va(rk, "wplan2_b1");
        br->bank[1].ctx_rcos_va = buf_va(rk, "ctx_rcos_b1");
        br->bank[1].ctx_rsin_va = buf_va(rk, "ctx_rsin_b1");
        br->bank[1].wt_desc_va  = buf_va(rk, "wt_desc_b1");
        br->has_bank1           = 1;
    }

    br->ring_swa.ring_num_slots = ctx->num_slots;
    br->ring_swa.step_slot      = 0u;
    for (uint32_t ly = 0; ly < STEP1_HO_SWA_LAYERS; ++ly) {
        char kn[24];
        snprintf(kn, sizeof(kn), "kwd%u", ly);
        br->ring_swa.kwd[ly] = buf_find(rk, kn)->ptr;
        snprintf(kn, sizeof(kn), "kws%u", ly);
        br->ring_swa.kws[ly] = buf_find(rk, kn)->ptr;
    }
    br->ring_comp.cstate_bytes = STEP1_HO_COMP_RING * STEP1_HO_COMP_ROW_B;
    br->ring_comp.num_slots    = ctx->num_slots;
    br->ring_comp.step_slot    = 0u;
    for (uint32_t o = 0; o < STEP1_HO_COMP_OWNERS; ++o) {
        char kn[24];
        snprintf(kn, sizeof(kn), "ckv%d", k_owners[o]);
        br->ring_comp.ckv[o] = buf_find(rk, kn)->ptr;
        snprintf(kn, sizeof(kn), "cscore%d", k_owners[o]);
        br->ring_comp.cscore[o] = buf_find(rk, kn)->ptr;
    }
}

/* Process-wide object-set lock: one object set per process (start a new process to switch sets). */
static int     g_bound_set_valid = 0;
static uint8_t g_bound_set_digests[9][32];

int step1_gpu4_init(Step1Gpu4Ctx *ctx,
                    const Step1Gpu4KfdOps *kfd, void *kfd_ctx,
                    const int gpu_map[STEP1_GPU4_RANKS],
                    const Step1Gpu4ObjSpec objs[STEP1_GPU4_RANKS * STEP1_GPU4_PARTS],
                    const char *wt_obj_path, const char *wt_expected_sha256_hex,
                    const Step1Gpu4ExtRank ext[STEP1_GPU4_RANKS],
                    uint32_t num_slots, float attn_scale,
                    int allow_peer_gpu_writes,
                    char *err, size_t err_cap) {
    if (!ctx || !kfd || !gpu_map || !objs || !wt_obj_path || !wt_expected_sha256_hex || !ext) {
        set_err(err, err_cap, "null argument to step1_gpu4_init");
        return -1;
    }
    if (!kfd->alloc_vram_coarse || !kfd->alloc_vram_fine_p2p ||
        !kfd->alloc_vram_exec || !kfd->alloc_host_coherent ||
        !kfd->enqueue_cluster || !kfd->enqueue_sys || !kfd->kick_all || !kfd->sync_all ||
        !kfd->has_cluster_packets || !kfd->has_p2p_fine || !kfd->is_fatal) {
        set_err(err, err_cap, "incomplete Step1Gpu4KfdOps");
        return -1;
    }
    /* Check required runtime symbols AT INIT (arch/gfx1250/runtime/kfd_mgpu.asm). */
    if (!kfd->has_cluster_packets(kfd_ctx)) {
        set_err(err, err_cap, "KFD runtime missing kfd_mgpu_cluster_packets (requires arch/gfx1250/runtime/kfd_mgpu.asm)");
        return -1;
    }
    if (!kfd->has_p2p_fine(kfd_ctx)) {
        set_err(err, err_cap, "KFD runtime missing kfd_mgpu_alloc_vram_p2p_fine (apply kfd_mgpu_p2p_fine.diff; no silent fallback)");
        return -1;
    }
    if (kfd->is_fatal(kfd_ctx) != 0) {
        set_err(err, err_cap, "KFD runtime g_mgpu_fatal already set at init");
        return -1;
    }
    if (num_slots == 0 || num_slots > 8u) {
        set_err(err, err_cap, "invalid num_slots %u (must be 1..8)", num_slots);
        return -1;
    }
    if (kfd->is_live_gpu && !allow_peer_gpu_writes) {
        set_err(err, err_cap, "live 4-GPU mode requires explicit allow_peer_gpu_writes=1");
        return -1;
    }

    /* Validate gpu_map[0..3] bounds (0..3) and live distinctness before any GPU allocation */
    for (int r = 0; r < (int)STEP1_GPU4_RANKS; ++r) {
        if (gpu_map[r] < 0 || gpu_map[r] >= (int)STEP1_GPU4_RANKS) {
            set_err(err, err_cap, "invalid gpu_map[%d]=%d (must be 0..%u)",
                    r, gpu_map[r], (unsigned)(STEP1_GPU4_RANKS - 1u));
            return -1;
        }
        if (kfd->is_live_gpu) {
            for (int q = 0; q < r; ++q) {
                if (gpu_map[r] == gpu_map[q]) {
                    set_err(err, err_cap, "live 4-GPU mode requires 4 distinct GPUs (rank %d and %d share gpu %d)",
                            q, r, gpu_map[r]);
                    return -1;
                }
            }
        }
    }

    /* In live mode, require full 64-hex SHA-256 hashes on all 9 objects (12-hex refused). */
    if (kfd->is_live_gpu) {
        for (uint32_t i = 0; i < STEP1_GPU4_RANKS * STEP1_GPU4_PARTS; ++i) {
            if (!objs[i].expected_sha256_hex || strlen(objs[i].expected_sha256_hex) != 64u) {
                set_err(err, err_cap, "live mode requires full 64-hex SHA-256 for object[%u] (12-hex refused)", i);
                return -1;
            }
        }
        if (strlen(wt_expected_sha256_hex) != 64u) {
            set_err(err, err_cap, "live mode requires full 64-hex SHA-256 for wt_copy (12-hex refused)");
            return -1;
        }
    }

    /* Validate every external pointer and byte size across all 4 ranks before any GPU allocation */
    for (int r = 0; r < (int)STEP1_GPU4_RANKS; ++r) {
        if (validate_ext_rank(r, &ext[r], err, err_cap) != 0) return -1;
        if (r > 0 && ext[r].main_pages != ext[0].main_pages) {
            set_err(err, err_cap, "rank %d main_pages=%u != rank 0 %u", r, ext[r].main_pages, ext[0].main_pages);
            return -1;
        }
        if (r > 0 && ext[r].rope_rows != ext[0].rope_rows) {
            set_err(err, err_cap, "rank %d rope_rows=%u != rank 0 %u", r, ext[r].rope_rows, ext[0].rope_rows);
            return -1;
        }
    }

    /* Verify all 9 files (mandatory SHA-256 + 0 relocations) and enforce one-object-set-per-process
     * before allocating any GPU memory */
    uint8_t cur_digests[9][32];
    int pre_seen[STEP1_GPU4_RANKS][STEP1_GPU4_PARTS];
    memset(pre_seen, 0, sizeof(pre_seen));
    for (uint32_t i = 0; i < STEP1_GPU4_RANKS * STEP1_GPU4_PARTS; ++i) {
        const Step1Gpu4ObjSpec *sp = &objs[i];
        if (sp->rank < 0 || sp->rank >= (int)STEP1_GPU4_RANKS) {
            set_err(err, err_cap, "object[%u] invalid rank %d", i, sp->rank);
            return -1;
        }
        const int part = sp->is_draft ? 1 : 0;
        if (pre_seen[sp->rank][part]) {
            set_err(err, err_cap, "duplicate object for rank %d part %d", sp->rank, part);
            return -1;
        }
        if (step1_gpu4_verify_object(sp->path, sp->expected_sha256_hex,
                                         cur_digests[sp->rank * 2 + part], err, err_cap) != 0)
            return -1;
        pre_seen[sp->rank][part] = 1;
    }
    if (step1_gpu4_verify_object(wt_obj_path, wt_expected_sha256_hex,
                                     cur_digests[8], err, err_cap) != 0)
        return -1;
    if (g_bound_set_valid && memcmp(g_bound_set_digests, cur_digests, sizeof(cur_digests)) != 0) {
        set_err(err, err_cap, "one object set per process: start a new process to switch code objects");
        return -1;
    }

    memset(ctx, 0, sizeof(*ctx));
    ctx->kfd = *kfd;
    if (STEP1_TP == 8) ctx->kfd.second_bank = 1;
    ctx->kfd_ctx = kfd_ctx;
    ctx->num_slots = num_slots;
    ctx->main_pages = ext[0].main_pages;
    ctx->rope_rows  = ext[0].rope_rows;
    ctx->attn_scale = attn_scale;
    ctx->allow_peer_gpu_writes = allow_peer_gpu_writes ? 1 : 0;
    ctx->check_guards_on_sync  = 1; /* bring-up default: verify 4 KiB guards after every launch */

    /* 1. Verify all 4 ranks map to distinct GPUs when running on live hardware */
    for (int r = 0; r < (int)STEP1_GPU4_RANKS; ++r) {
        ctx->gpu_map[r] = gpu_map[r];
        ctx->rk[r].rank = r;
        ctx->rk[r].gpu  = gpu_map[r];
        if (kfd->is_live_gpu) {
            for (int q = 0; q < r; ++q) {
                if (gpu_map[r] == gpu_map[q]) {
                    set_err(err, err_cap, "live 4-GPU mode requires 4 distinct GPUs (rank %d and %d share gpu %d)",
                            q, r, gpu_map[r]);
                    return -1;
                }
            }
        }
    }

    /* 2. Load & validate all 8 code objects (mandatory SHA-256, 0-reloc, 0-scratch, 76 B kernarg) */
    for (uint32_t i = 0; i < STEP1_GPU4_RANKS * STEP1_GPU4_PARTS; ++i) {
        const Step1Gpu4ObjSpec *sp = &objs[i];
        const int part = sp->is_draft ? 1 : 0;
        Step1Gpu4Rank *rk = &ctx->rk[sp->rank];
        if (step1_gpu4_load_object(kfd, kfd_ctx, rk->gpu, sp, &rk->obj[part], err, err_cap) != 0)
            return -1;
        rk->bytes_by_class[STEP1_GPU4_MEM_EXEC_VRAM] += rk->obj[part].alloc_bytes;
    }

    /* 3. Load verified wt_copy code object on all 4 ranks */
    Step1WtKfdOps wt_ops;
    wt_ops.alloc_vram_coarse = kfd->alloc_vram_coarse;
    wt_ops.alloc_vram_exec   = kfd->alloc_vram_exec;
    wt_ops.enqueue_sys       = kfd->enqueue_sys;
    if (step1_wt_kfd_init(&ctx->wt_kfd, &wt_ops, kfd_ctx, gpu_map, wt_obj_path, err, err_cap) != 0)
        return -1;
    for (int r = 0; r < (int)STEP1_GPU4_RANKS; ++r) {
        const uint64_t wt_exec = ((ctx->wt_kfd.rk[r].image_bytes + 4095ull) & ~4095ull) + STEP1_WT_KFD_EXEC_GUARD;
        const uint64_t wt_desc_sz = (sizeof(Step1WtDesc) + 4095u) & ~(size_t)4095u;
        ctx->rk[r].bytes_by_class[STEP1_GPU4_MEM_EXEC_VRAM]   += wt_exec;
        ctx->rk[r].bytes_by_class[STEP1_GPU4_MEM_COARSE_VRAM] += wt_desc_sz + 4096u;
    }

    /* 4. Allocate all per-rank step buffers with leading + trailing 4 KiB 0xA5 guards */
    for (int r = 0; r < (int)STEP1_GPU4_RANKS; ++r) {
        if (alloc_rank_buffers(ctx, &ctx->rk[r], err, err_cap) != 0) return -1;
    }

#if STEP1_TP == 8
    {
        uint64_t recv[4];
        for (int r = 0; r < 4; ++r) recv[r] = buf_va(&ctx->rk[r], "recv");
        if (!kfd->share_recv || !kfd->ring || (kfd->rank0 != 0 && kfd->rank0 != 4)) {
            set_err(err, err_cap, "no link to the other process");
            return -1;
        }
        if (kfd->share_recv(kfd_ctx, gpu_map, recv, ctx->peer_recv, err, err_cap) != 0) return -1;
    }
#endif
    /* 5. Populate C1Fp/C1Tp/C1Ctx tables (no silent dummy fallbacks) */
    for (int r = 0; r < (int)STEP1_GPU4_RANKS; ++r) {
        if (fill_rank_tables(ctx, r, &ext[r], err, err_cap) != 0) return -1;
        populate_bridge_rank(ctx, r);
    }

    ctx->bridge_ops.enqueue_step    = gpu4_enqueue_step;
    ctx->bridge_ops.kick_and_sync   = gpu4_kick_and_sync;
    ctx->bridge_ops.zero_dev        = gpu4_zero_dev;
    ctx->bridge_ops.put_dev         = gpu4_put_dev;
    ctx->bridge_ops.get_dev         = gpu4_get_dev;
    ctx->bridge_ops.handoff_copy    = NULL;
    ctx->bridge_ops.handoff_ctx     = NULL;
    ctx->bridge_ops.enqueue_wt_copy = gpu4_enqueue_wt_copy;
    ctx->bridge_ops.wt_ctx          = ctx;
    ctx->initialized = 1;

    /* 6. Mandatory full pointer walk + initial guard integrity check across all 4 ranks */
    if (step1_gpu4_walk_tables(ctx, ext, err, err_cap) != 0 ||
        step1_gpu4_check_guards(ctx, err, err_cap) != 0) {
        ctx->initialized = 0;
        return -1;
    }
    if (!g_bound_set_valid) {
        memcpy(g_bound_set_digests, cur_digests, sizeof(cur_digests));
        g_bound_set_valid = 1;
    }
    return 0;
}

int step1_gpu4_init_hi_copy(Step1Gpu4Ctx *ctx,
                            const char *hi_obj_path, const char *hi_expected_sha256_hex,
                            char *err, size_t err_cap) {
    if (!ctx || !ctx->initialized || !hi_obj_path || !*hi_obj_path) {
        set_err(err, err_cap, "null/uninitialized argument to step1_gpu4_init_hi_copy");
        return -1;
    }
    Step1WtKfdOps hi_ops;
    hi_ops.alloc_vram_coarse = ctx->kfd.alloc_vram_coarse;
    hi_ops.alloc_vram_exec   = ctx->kfd.alloc_vram_exec;
    hi_ops.enqueue_sys       = ctx->kfd.enqueue_sys;
    if (step1_hi_kfd_init(&ctx->hi_kfd, &hi_ops, ctx->kfd_ctx, ctx->gpu_map,
                          hi_obj_path, hi_expected_sha256_hex, err, err_cap) != 0)
        return -1;
    for (int r = 0; r < (int)STEP1_GPU4_RANKS; ++r) {
        const uint64_t hi_exec = ((ctx->hi_kfd.rk[r].image_bytes + 4095ull) & ~4095ull) + STEP1_HI_KFD_EXEC_GUARD;
        const uint64_t hi_desc_sz = (sizeof(Step1HiDesc) + 4095u) & ~(size_t)4095u;
        ctx->rk[r].bytes_by_class[STEP1_GPU4_MEM_EXEC_VRAM]   += hi_exec;
        ctx->rk[r].bytes_by_class[STEP1_GPU4_MEM_COARSE_VRAM] += hi_desc_sz + 4096u;
        ctx->bridge_ranks[r].hi_desc_va = (uint64_t)(uintptr_t)ctx->hi_kfd.rk[r].hi_desc_va;
    }
    ctx->bridge_ops.enqueue_hi_copy = gpu4_enqueue_hi_copy;
    ctx->bridge_ops.hi_ctx          = ctx;
    return 0;
}

int step1_gpu4_init_manifest(Step1Gpu4Ctx *ctx,
                             const Step1Gpu4KfdOps *kfd, void *kfd_ctx,
                             const int gpu_map[STEP1_GPU4_RANKS],
                             const char *manifest_path, const char *obj_dir, const char *wt_dir,
                             const Step1Gpu4ExtRank ext[STEP1_GPU4_RANKS],
                             uint32_t num_slots, float attn_scale,
                             int allow_peer_gpu_writes,
                             char *err, size_t err_cap) {
    Step1Gpu4Manifest mf;
    if (step1_gpu4_load_manifest(manifest_path, obj_dir, wt_dir, &mf, err, err_cap) != 0)
        return -1;
    return step1_gpu4_init(ctx, kfd, kfd_ctx, gpu_map, mf.objs, mf.wt_path, mf.wt_sha,
                           ext, num_slots, attn_scale, allow_peer_gpu_writes, err, err_cap);
}

int step1_gpu4_clear_format_bufs(Step1Gpu4Ctx *ctx, Step1ServeBridge *bridge) {
    if (!ctx || !ctx->initialized) return -1;
#if STEP1_TP == 8
    static const char *const k_fmt_bufs[] = {"ypart", "qr8", "cyc"};   /* recv is shared by now, and was cleared before that */
#else
    static const char *const k_fmt_bufs[] = {"ypart", "qr8", "cyc", "recv"};
#endif
    for (int r = 0; r < (int)STEP1_GPU4_RANKS; ++r) {
        if (ctx->kfd.is_live_gpu && !ctx->allow_peer_gpu_writes && r > 0) return -1;
        for (size_t i = 0; i < sizeof(k_fmt_bufs) / sizeof(k_fmt_bufs[0]); ++i) {
            Step1Gpu4Buf *b = buf_find(&ctx->rk[r], k_fmt_bufs[i]);
            if (!b) return -1;
            memset(b->ptr, 0, b->bytes);
        }
    }
    if (bridge) step1_serve_bridge_mark_obj_changed(bridge);
    return 0;
}

int step1_gpu4_bind_bridge(Step1Gpu4Ctx *ctx, Step1ServeBridge *bridge,
                           int enabled, int kv4_active, uint32_t max_reqs, uint32_t max_pos) {
    if (!ctx || !ctx->initialized || !bridge) return -1;
    if (max_pos > ctx->rope_rows) return -1;
    return step1_serve_bridge_init(bridge, enabled, kv4_active, max_reqs, max_pos,
                                   ctx->num_slots, ctx->attn_scale,
                                   ctx->bridge_ranks, &ctx->bridge_ops, ctx);
}

void step1_gpu4_mem_summary(const Step1Gpu4Ctx *ctx, Step1Gpu4MemSummary *out) {
    if (!out) return;
    memset(out, 0, sizeof(*out));
    out->shared_host_engram_bytes    = 202760000000ull;
    out->shared_vram_weights_bytes   = 1820000000ull;
    out->derived_routed_moe_bytes    = (40ull * 384ull + 3ull * 128ull) * 5222400ull;
    out->derived_other_weights_bytes = 2732000000ull;
    if (ctx && ctx->initialized) {
        out->step_fine_p2p_bytes      = ctx->rk[0].bytes_by_class[STEP1_GPU4_MEM_FINE_P2P];
        out->step_coarse_vram_bytes   = ctx->rk[0].bytes_by_class[STEP1_GPU4_MEM_COARSE_VRAM];
        out->step_exec_vram_bytes     = ctx->rk[0].bytes_by_class[STEP1_GPU4_MEM_EXEC_VRAM];
        out->step_host_coherent_bytes = ctx->rk[0].bytes_by_class[STEP1_GPU4_MEM_HOST_COHERENT];
    }
}

/* ---- Weak-linked adapter to arch/gfx1250/runtime/kfd_mgpu.asm ---- */
#define KFD_ALLOC_VRAM_PUBLIC_FLAG 0xB0000001u
#define KFD_ALLOC_VRAM_EXEC_FLAG   0xF0000001u

extern void   *kfd_mgpu_alloc_vram(int, uint64_t, uint32_t) __attribute__((weak));
extern void   *kfd_mgpu_alloc_vram_p2p_fine(int, uint64_t) __attribute__((weak));
extern void   *kfd_mgpu_alloc_shared(uint64_t) __attribute__((weak));
extern void    kfd_mgpu_enqueue_sys(int, void *, void *, uint32_t, uint32_t, uint32_t) __attribute__((weak));
extern void    kfd_mgpu_set_grid_yz(uint32_t, uint32_t) __attribute__((weak));
extern void    kfd_mgpu_kick_all(void) __attribute__((weak));
extern int64_t kfd_mgpu_sync_all(void) __attribute__((weak));
extern void    kfd_mgpu_cluster_packets(void) __attribute__((weak));
extern volatile int32_t g_mgpu_fatal __attribute__((weak));

static void *real_alloc_coarse(void *c, int gpu, size_t bytes) {
    (void)c;
    return kfd_mgpu_alloc_vram ? kfd_mgpu_alloc_vram(gpu, bytes, KFD_ALLOC_VRAM_PUBLIC_FLAG) : NULL;
}
static void *real_alloc_fine_p2p(void *c, int gpu, size_t bytes) {
    (void)c;
    /* No fallback to coarse kfd_mgpu_alloc_vram_p2p */
    return kfd_mgpu_alloc_vram_p2p_fine ? kfd_mgpu_alloc_vram_p2p_fine(gpu, bytes) : NULL;
}
static void *real_alloc_exec(void *c, int gpu, size_t bytes) {
    (void)c;
    return kfd_mgpu_alloc_vram ? kfd_mgpu_alloc_vram(gpu, bytes, KFD_ALLOC_VRAM_EXEC_FLAG) : NULL;
}
static void *real_alloc_host(void *c, size_t bytes) {
    (void)c;
    return kfd_mgpu_alloc_shared ? kfd_mgpu_alloc_shared(bytes) : NULL;
}
static int real_enqueue_cluster(void *c, int gpu, void *desc_va, void *karg_va,
                                uint32_t grid_x, uint32_t block_x_packed, uint32_t lds_bytes) {
    (void)c;
    if (!kfd_mgpu_enqueue_sys || !kfd_mgpu_cluster_packets) return -1;
    if (kfd_mgpu_set_grid_yz) kfd_mgpu_set_grid_yz(1u, 1u);
    kfd_mgpu_enqueue_sys(gpu, desc_va, karg_va, grid_x, block_x_packed, lds_bytes);
    return 0;
}
static int real_enqueue_sys(void *c, int gpu, void *desc_va, void *karg_va,
                            uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes) {
    (void)c;
    if (!kfd_mgpu_enqueue_sys) return -1;
    if (kfd_mgpu_set_grid_yz) kfd_mgpu_set_grid_yz(1u, 1u);
    kfd_mgpu_enqueue_sys(gpu, desc_va, karg_va, grid_x, block_x & 0xFFFFu, lds_bytes);
    return 0;
}
static void real_kick_all(void *c) {
    (void)c;
    if (kfd_mgpu_kick_all) kfd_mgpu_kick_all();
}
static int real_sync_all(void *c) {
    (void)c;
    if (!kfd_mgpu_sync_all) return -1;
    return (kfd_mgpu_sync_all() == 0) ? 0 : -1;
}
static int real_has_cluster(void *c) {
    (void)c;
    return kfd_mgpu_cluster_packets != NULL ? 1 : 0;
}
static int real_has_p2p_fine(void *c) {
    (void)c;
    return kfd_mgpu_alloc_vram_p2p_fine != NULL ? 1 : 0;
}
static int real_is_fatal(void *c) {
    (void)c;
    return (&g_mgpu_fatal != NULL && g_mgpu_fatal != 0) ? 1 : 0;
}

Step1Gpu4KfdOps step1_gpu4_real_kfd_ops(void) {
    Step1Gpu4KfdOps ops;
    memset(&ops, 0, sizeof(ops));
    ops.alloc_vram_coarse   = real_alloc_coarse;
    ops.alloc_vram_fine_p2p = real_alloc_fine_p2p;
    ops.alloc_vram_exec     = real_alloc_exec;
    ops.alloc_host_coherent = real_alloc_host;
    ops.enqueue_cluster     = real_enqueue_cluster;
    ops.enqueue_sys         = real_enqueue_sys;
    ops.kick_all            = real_kick_all;
    ops.sync_all            = real_sync_all;
    ops.has_cluster_packets = real_has_cluster;
    ops.has_p2p_fine        = real_has_p2p_fine;
    ops.is_fatal            = real_is_fatal;
    ops.is_live_gpu         = 1;
    return ops;
}
