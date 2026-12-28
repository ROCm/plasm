/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * DSv4.1 Flash step executor (E3-X). See dsv41_engine.h.
 */
#define _GNU_SOURCE   /* pthread_setaffinity_np, sched_getcpu (worker pinning) */
#define _POSIX_C_SOURCE 200809L
#include "dsv41_engine.h"

#include <math.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <pthread.h>
#include <sched.h>
#include <sys/prctl.h>
#include <unistd.h>
#include <stdatomic.h>
#include <string.h>
#include "../offload/dsv41_seg_copy.h"

#define KFD_ALLOC_VRAM_PUBLIC 0xB0000001u
#define KFD_ALLOC_VRAM_EXEC   0xF0000001u
extern int64_t kfd_mgpu_init(int);
extern void   *kfd_mgpu_alloc_vram(int, uint64_t, uint32_t);
extern void   *kfd_mgpu_alloc_vram_p2p(int, uint64_t);
extern void    kfd_mgpu_enqueue(int, void *, void *, uint32_t, uint32_t, uint32_t);
extern void    kfd_mgpu_enqueue_sys(int, void *, void *, uint32_t, uint32_t, uint32_t);
extern void    kfd_mgpu_enqueue_nobar(int, void *, void *, uint32_t, uint32_t, uint32_t);
extern void    kfd_mgpu_kick_all(void);
extern int64_t kfd_mgpu_sync_all(void);
extern void   *kfd_mgpu_alloc_shared(uint64_t);
extern void    kfd_mgpu_fini(void);
#ifndef EN_SPLIT_MUT
#define EN_SPLIT_MUT 0   /* test mutants of the split step, see test_split.c */
#endif
#define EN_RING_PKTS 4096u   /* MGPU_AQL_RING_PKTS, before runtime headroom */

#define D 5120u

void dsv41_rope_table(float *out, uint32_t max_pos, int yarn) {
    const int dim = 64;
    const float base = yarn ? 160000.0f : 10000.0f;
    float freqs[32];
    for (int j = 0; j < 32; ++j) freqs[j] = 1.0f / powf(base, (float)(2 * j) / (float)dim);
    if (yarn) {
        const double orig = 65536.0, factor = 16.0;
#define CORR(rot) ((double)dim * log(orig / ((rot) * 2.0 * 3.14159265358979323846)) / (2.0 * log((double)base)))
        const int low = (int)fmax(floor(CORR(32.0)), 0.0), high = (int)fmin(ceil(CORR(1.0)), dim - 1);
#undef CORR
        for (int j = 0; j < 32; ++j) {
            float ramp = ((float)j - (float)low) / fmaxf((float)(high - low), 1e-3f);
            ramp = ramp < 0.f ? 0.f : ramp > 1.f ? 1.f : ramp;
            const float smooth = 1.f - ramp;
            freqs[j] = freqs[j] / (float)factor * (1.f - smooth) + freqs[j] * smooth;
        }
    }
    for (uint32_t p = 0; p < max_pos; ++p)
        for (int j = 0; j < 32; ++j) {
            const float a = (float)p * freqs[j];
            out[((size_t)p * 32 + j) * 2] = cosf(a);
            out[((size_t)p * 32 + j) * 2 + 1] = sinf(a);
        }
}

static uint8_t *slurp(const char *path, size_t *n) {
    FILE *f = fopen(path, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    long len = ftell(f);
    fseek(f, 0, SEEK_SET);
    uint8_t *b = len > 0 ? malloc((size_t)len) : NULL;
    if (b && fread(b, 1, (size_t)len, f) != (size_t)len) { free(b); b = NULL; }
    fclose(f);
    *n = (size_t)len;
    return b;
}

/* load every blob that exists (unused registry gaps are fine); a blob that exists must match the kernel
 * table and the Plasm descriptor rules. Whether an active launch has code is checked per step. */
/* the code a launch runs: the big variant for M > PL_MAX_M where the kernel needs one */
static const Dsv41EngineKernel *ekern(const Dsv41Engine *e, const Dsv41Launch *l) {
    if (dsv41_launch_gu_bn96(l)) return &e->kern_gu_bn96;
    if (dsv41_launch_router_fast_private(l)) return &e->router_fast_private;
    const unsigned kt = dsv41_launch_router_kt(l);
    if (kt) return kt == 128 ? &e->router_kt128 : &e->router_kt64;
    if (dsv41_launch_gu_mid(l)) return &e->kern_gu_mid;
    if (l->kernel == K_MOE_DN_SH && l->M <= e->dn_deep_max) return &e->kern_dn_deep;
    if (dsv41_launch_seam_wide(l)) return dsv41_launch_seam_wide(l) == 8 ? &e->kern_tg8w : &e->kern_tg16w;
    if (dsv41_launch_tg4c(l)) return &e->kern_tg4c[l->kernel];
    if (dsv41_launch_tg1(l)) return &e->kern_tg1[l->kernel];
    if (dsv41_launch_tg2(l)) return &e->kern_tg2[l->kernel];
    if (dsv41_launch_kv4(l)) return &e->kern_kv4[l->kernel];
    if (dsv41_launch_tg16(l)) return &e->kern_tg16[l->kernel];
    if (dsv41_launch_tg8(l)) return &e->kern_tg8[l->kernel];
    return dsv41_launch_big(l) ? &e->kern_big[l->kernel] : &e->kern[l->kernel];
}

/* Optional runtime entry point. An old runtime is valid only with the feature off. */
extern void kfd_mgpu_enqueue_lamport(int, void *, void *, uint32_t, uint32_t, uint32_t) __attribute__((weak));
/* Exported by a runtime that emits cluster packets. An older one drops the cluster size, and the c8 GEMM then writes nothing. */
extern void kfd_mgpu_cluster_packets(void) __attribute__((weak));
/* seam push builds (HC_PUSH, v10): the seam family (HC_SEAM / POST / MIX, every group size) loads the
 * *_push.bin blobs, never the counter builds: the two protocols leave part in different states, so a
 * server must not mix them. Off by default. */
static int g_seam_push, g_gu_tile, g_dn_tile, g_gu_bn96, g_gu_mid, g_dn_deep;
void dsv41_engine_use_seam_push(int on) { g_seam_push = on != 0; }
void dsv41_engine_use_gu_tile(int on) { g_gu_tile = on != 0; }
void dsv41_engine_use_gu_bn96(int on) { g_gu_bn96 = on != 0; }
void dsv41_engine_use_gu_mid(int on) { g_gu_mid = on != 0; }
static int g_select_pack;
int dsv41_engine_use_select_pack(const char *value) {
    g_select_pack = value && !strcmp(value, "1");
    return !value || !*value || g_select_pack || !strcmp(value, "0") ? 0 : -1;
}

/* Image pins: builds of one source can share ABI, size and descriptor. The engine therefore checks the reviewed image by
 * byte count and FNV-1a before any rank gets it. Refresh both when the .asm of a pinned kernel changes. */
static int select_pack_image(const uint8_t *p, size_t n) {
    if (n != 14696u) return 0;
    uint64_t tag = UINT64_C(14695981039346656037);
    for (size_t i = 0; i < n; ++i) tag = (tag ^ p[i]) * UINT64_C(1099511628211);
    return tag == UINT64_C(0x81bdb19c0cba3115);
}

static int g_gemm_plane, g_gemm_big2d, g_gemm_m16_inreg, g_router_big_v2, g_router_v3, g_router_fast;
void dsv41_engine_use_gemm_plane(int on) { g_gemm_plane = on != 0; }
void dsv41_engine_use_gemm_big2d(int on) { g_gemm_big2d = on != 0; }
void dsv41_engine_use_gemm_m16_inreg(int on) { g_gemm_m16_inreg = on != 0; }
void dsv41_engine_use_router_big_v2(int on) { g_router_big_v2 = on != 0; }
void dsv41_engine_use_router_v3(int on) { g_router_v3 = on != 0; }
void dsv41_engine_use_router_fast(int on) { g_router_fast = on != 0; }
void dsv41_engine_use_dn_tile(int on) { g_dn_tile = on != 0; }
void dsv41_engine_use_dn_deep(int mode) { g_dn_deep = mode; }
static uint32_t g_dn_deep_max = EN_DN_DEEP_MAX_M;
void dsv41_engine_set_dn_deep_max(uint32_t max_m) { g_dn_deep_max = max_m; }

static uint32_t g_code_copies = 1;
int dsv41_engine_use_code_copies(const char *value) {
    if (!value || !*value) { g_code_copies = 1; return 0; }
    const unsigned long n = strtoul(value, NULL, 10);
    if (value[strspn(value, "0123456789")] || !n || n > PL_LAYERS) return -1;
    g_code_copies = (uint32_t)n;
    return 0;
}

/* Upload the checked blob once per slot, descriptor included. Keep a zeroed
 * 4 KiB guard after each image and the original allocation when copies = 1. */
static int upload_code(Dsv41Engine *e, Dsv41EngineKernel *ek, const uint8_t *b, size_t n, const char **why) {
    const size_t stride = (n + 8191) & ~(size_t)4095;
    if (stride < n || stride > (SIZE_MAX - e->code_bytes) / e->code_copies) {
        *why = "code allocation size overflow"; return -3;
    }
    const size_t bytes = stride * e->code_copies;
    for (int g = 0; g < e->n_gpu; ++g) {
        uint8_t *c = kfd_mgpu_alloc_vram(g, bytes, KFD_ALLOC_VRAM_EXEC);
        if (!c) { *why = "code allocation failed"; return -3; }
        memset(c, 0, bytes);
        for (uint32_t i = 0; i < e->code_copies; ++i) memcpy(c + i * stride, b, n);
        ek->code[g] = c;
    }
    ek->code_stride = stride;
    e->code_bytes += bytes;
    return 0;
}

/* one extra K_MOE_GU_SH build (BN96 or mid): its own LDS, the same kernargs */
static int load_gu(Dsv41Engine *e, const char *const *dirs, const char *name, const char *missing, uint32_t want_lds,
                   Dsv41EngineKernel *ek, const char **why) {
    uint8_t *b = NULL;
    size_t n = 0;
    char p[4096];
    for (int d = 0; dirs[d] && !b; ++d) {
        snprintf(p, sizeof p, "%s/%s", dirs[d], name);
        b = slurp(p, &n);
    }
    if (!b) { *why = missing; return -2; }
    if (n < 260) { free(b); *why = "blob shorter than descriptor + code"; return -2; }
    uint32_t lds, priv, karg;
    int64_t entry;
    uint16_t kprops;
    memcpy(&lds, b, 4); memcpy(&priv, b + 4, 4); memcpy(&karg, b + 8, 4);
    memcpy(&entry, b + 16, 8); memcpy(&kprops, b + 56, 2);
    if (lds != want_lds || karg != dsv41_kernels[K_MOE_GU_SH].karg_size) {
        free(b); *why = "blob header differs from the kernel table"; return -2;
    }
    if (priv || entry != 256 || kprops != 0x0408) {
        free(b); *why = "blob descriptor: scratch, entry or properties unexpected"; return -2;
    }
    /* Pinned, see select_pack_image: other 8-wave builds of this source can have the same size and descriptor. */
    if (ek == &e->kern_gu_mid) {
        uint64_t tag = UINT64_C(14695981039346656037);
        for (size_t i = 0; i < n; ++i) tag = (tag ^ b[i]) * UINT64_C(1099511628211);
        if (n != 9616u || tag != UINT64_C(0xb0a58349284d7904)) {
            free(b); *why = "wrong gu_mid image"; return -2;
        }
    }
    ek->lds = lds;
    ek->karg = karg;
    const int rc = upload_code(e, ek, b, n, why);
    free(b);
    return rc;
}

static int load_kernels(Dsv41Engine *e, const char *const *dirs, const char **why) {
    if (g_gemm_big2d && !g_gemm_plane) { *why = "gemm_big2d requires gemm_plane"; return -2; }
    if (dsv41_gemm_m32_enabled() && !g_gemm_plane) { *why = "gemm_m32x64 requires gemm_plane"; return -2; }
    if (dsv41_gemm_k4_enabled() && !g_gemm_plane) { *why = "gemm_k4 requires gemm_plane"; return -2; }
    if (dsv41_gemm_tdm_mask() && !g_gemm_plane) { *why = "gemm_tdm requires gemm_plane"; return -2; }
    if (dsv41_gemm_tdm5_mask() && !g_gemm_plane) { *why = "gemm_tdm5 requires gemm_plane"; return -2; }
    if (dsv41_gemm_c8_mask() && !g_gemm_plane) { *why = "gemm_c8 requires gemm_plane"; return -2; }
    if (dsv41_gemm_c8_mask() && !kfd_mgpu_cluster_packets) { *why = "gemm_c8 requires a runtime with cluster packets"; return -2; }
    if (dsv41_gemm_c512_mask() && !g_gemm_plane) { *why = "gemm_c512 requires gemm_plane"; return -2; }
    if (dsv41_gemm_c512_mask() && !kfd_mgpu_cluster_packets) { *why = "gemm_c512 requires a runtime with cluster packets"; return -2; }
    if ((dsv41_gemm_c512_mask() & (int)PL_GEMM_C512_EPI_BITS) && !(e->flags & PL_FUSE_EPI)) { *why = "gemm_c512 fused-epilogue bits require PL_FUSE_EPI"; return -2; }
    if (dsv41_engram_bigm_enabled() && !g_gemm_plane) { *why = "engram_bigm requires gemm_plane"; return -2; }
    if (dsv41_engram_bigm_enabled() && !kfd_mgpu_cluster_packets) { *why = "engram_bigm requires a runtime with cluster packets"; return -2; }
    if (dsv41_wob_128x160_enabled() && !g_gemm_plane) { *why = "wob_128x160 requires gemm_plane"; return -2; }
    if (dsv41_wob_128x160_enabled() && !kfd_mgpu_cluster_packets) { *why = "wob_128x160 requires a runtime with cluster packets"; return -2; }
    if (dsv41_wob_128x160_enabled() && !(e->flags & PL_FUSE_EPI)) { *why = "wob_128x160 requires PL_FUSE_EPI"; return -2; }
    if (dsv41_wqb_in_enabled() && (dsv41_gemm_k8_mask() & 12) != 12) { *why = "wqb_in requires gemm_k8 mask bits 4 and 8"; return -2; }
    if (dsv41_wqb_in_enabled() && !g_gemm_plane) { *why = "wqb_in requires gemm_plane"; return -2; }
    if (dsv41_wqb_in_enabled() && !(e->flags & PL_FUSE_EPI)) { *why = "wqb_in requires PL_FUSE_EPI"; return -2; }
    if (g_gemm_m16_inreg && !g_gemm_plane) { *why = "gemm_m16_inreg requires gemm_plane"; return -2; }
    if (dsv41_router_bf16_tdm_enabled() && (!g_router_v3 || !dsv41_router_v3_enabled())) {
        *why = "router BF16 TDM needs router_v3 in planner and engine"; return -2;
    }
    if (g_router_v3 && g_router_big_v2) { *why = "router_v3 and router_big_v2 are mutually exclusive"; return -2; }
    if (dsv41_router_fast_private_enabled() && !g_router_fast) {
        *why = "router_fast_private needs router_fast"; return -2;
    }
    if (g_router_fast != dsv41_router_fast_enabled()) { *why = "router_fast mismatch between planner and engine"; return -2; }
    if (g_gu_bn96 != dsv41_gu_bn96_enabled()) { *why = "gu_bn96 mismatch between planner and engine"; return -2; }
    if (g_gu_bn96 && !g_gu_tile) { *why = "DSV41_MOE_GU_BN96=1 requires DSV41_MOE_GU_TILE=1"; return -2; }
    if (g_gu_bn96 && (dsv41_kernels[K_MOE_GU_SH].block != 128u || dsv41_kernels[K_MOE_GU_SH].lds != 12288u)) {
        *why = "DSV41_MOE_GU_BN96=1 requires DSV41_MOE_GU_SH_K4=1 for M > 16 fallback"; return -2;
    }
    if (g_gu_mid != dsv41_gu_mid_enabled()) { *why = "gu_mid mismatch between planner and engine"; return -2; }
    if (g_gu_mid && (!g_gu_tile || dsv41_kernels[K_MOE_GU_SH].block != 128u)) {
        *why = "DSV41_MOE_GU_MID=1 requires DSV41_MOE_GU_TILE=1 and DSV41_MOE_GU_SH_K4=1"; return -2;
    }
    if (dsv41_moe_mono_enabled()) {
        if ((e->flags & (PL_FUSE_MOE | PL_FUSE_SHARED)) != (PL_FUSE_MOE | PL_FUSE_SHARED)) { *why = "moe_mono requires PL_FUSE_MOE and PL_FUSE_SHARED"; return -2; }
        if (!g_gu_tile || !g_dn_tile) { *why = "moe_mono requires the tiled routed weights (gu_tile and dn_tile)"; return -2; }
        if (!g_router_fast) { *why = "moe_mono requires router_fast for the other row counts"; return -2; }
        if (!g_seam_push) { *why = "moe_mono requires the push seams"; return -2; }
    }
    if (g_dn_deep < 0 || g_dn_deep > 2) { *why = "invalid DSV41_MOE_DN_DEEP mode (want 0, 1, or 2)"; return -2; }
    if (g_dn_deep && !g_dn_tile) { *why = "DSV41_MOE_DN_DEEP requires DSV41_MOE_DN_TILE=1"; return -2; }
    if (g_dn_deep && (!g_dn_deep_max || g_dn_deep_max > PL_MAX_M)) { *why = "invalid deep DN row limit"; return -2; }
    e->dn_deep_max = g_dn_deep ? g_dn_deep_max : 0;
    for (int kv = 0; kv < 14 * K_COUNT; ++kv) {          /* variant kv / K_COUNT: 0 base, 1 big, 2 tg1, 3 tg2, 4 kv4, 5 tg16, 6 tg8, 7 deep DN, 8 tg4c, 9 tg8w, 10 tg16w, 11 router KT64, 12 router KT128, 13 private TDM */
        const int k = kv % K_COUNT, var = kv / K_COUNT, big = var == 1, tg1 = var == 2, tg2 = var == 3, kv4 = var == 4, tg16 = var == 5,
                  tg8 = var == 6, tg4c = var == 8, tg8w = var == 9, tg16w = var == 10, wide = tg8w || tg16w;
        const int private_rt = var == 13;
        if (private_rt && (k != K_ROUTER || !dsv41_router_fast_private_enabled())) continue;
        const int rt_kt = var == 11 ? 64 : var == 12 ? 128 : 0;
        if (rt_kt && (k != K_ROUTER || !dsv41_router_bf16_tdm_enabled())) continue;
        const Dsv41KernelInfo *ki = &dsv41_kernels[k];
        if (!ki->blob || (big && !dsv41_kernel_needs_big(k)) || ((tg1 || tg2 || tg16 || tg8 || tg4c) && !dsv41_kernel_has_tg1(k)) || (wide && k != K_HC_SEAM)) continue;
        if (k == K_ATTN_INV && !dsv41_attn_inv_enabled()) continue;
        if (k == K_GEMM_M32 && !dsv41_gemm_m32_enabled()) continue;
        if (k == K_GEMM_K4 && !dsv41_gemm_k4_enabled()) continue;
        if (k == K_GEMM_K8 && !(dsv41_gemm_k8_mask() & 7)) continue;
        if (k == K_GEMM_C8 && !dsv41_gemm_c8_mask()) continue;
        if (k == K_WQB_IN && !dsv41_wqb_in_enabled()) continue;
        if (k == K_MOE_MONO && !dsv41_moe_mono_enabled()) continue;
        if (k == K_SELECT1 && !dsv41_select1_enabled()) continue;
        if (k == K_SELECT96 && !dsv41_select96_enabled()) continue;
        if ((k == K_HEAD64 || k == K_BASE64) && !dsv41_head64_mode()) continue;
        if (dsv41_kernel_is_head96(k) && !dsv41_head96_mode()) continue;
        if (k == K_DRAFT_LOOP && !dsv41_draft_loop_mode()) continue;
        if (k == K_GEMM_K16 && !(dsv41_gemm_k8_mask() & 24)) continue;
        if (dsv41_kernel_is_c512(k)) {
            const int cm = dsv41_gemm_c512_mask();
            const int need = (k == K_GEMM_C512_0) ? cm
                           : (k == K_GEMM_C512_1) ? (cm & (1 | 8 | 16))
                           : (k == K_GEMM_C512_2) ? (cm & (2 | 4))
                           : (cm & (8 | 16));
            if (!need) continue;
        }
        if (dsv41_kernel_is_engram_bigm(k) && !dsv41_engram_bigm_enabled()) continue;
        if (k == K_GEMM_WOB_128X160 && !dsv41_wob_128x160_enabled()) continue;
        if ((k == K_HEAD_WIDE || k == K_BASE_WIDE) && !dsv41_head_wide_mode()) continue;
        if (k == K_GEMM_TDM5 && !dsv41_gemm_tdm5_mask()) continue;
        if ((tg16 || tg8) && !g_seam_push) continue;    /* the tg16 / tg8 builds exist only with the push protocol */
        if (tg4c && !dsv41_seam_tg4c_enabled()) continue;
        if (wide && !dsv41_seam_wide_enabled()) continue;
        if (wide && !g_seam_push) { *why = "seam wide requires the push seams"; return -2; }
        if (tg4c && !g_seam_push) { *why = "seam tg4c requires the push seams"; return -2; }
        if (tg4c && !kfd_mgpu_cluster_packets) { *why = "seam tg4c requires a runtime with cluster packets"; return -2; }
        if (tg8 && !dsv41_seam_tg8_enabled()) continue; /* tg8 blobs only with DSV41_SEAM_TG8 */
        if (kv4 && (!dsv41_kv4() || !dsv41_kernel_has_kv4(k))) continue;   /* KV4 blobs only with DSV41_KV4 */
        char name[256];
        const size_t L = strlen(ki->blob);
        const int push = g_seam_push && dsv41_kernel_has_tg1(k);
        const int tg1_v2 = tg1 && dsv41_seam_tg1_v2();  /* its blob exists only with push */
        if (tg1_v2 && !push) { *why = "seam tg1 v2 needs the push builds (DSV41_SEAM_PUSH=1)"; return -2; }
        const int tile = (g_gu_tile && (k == K_MOE_GU || k == K_MOE_GU_SH)) ||
                         (g_dn_tile && (k == K_MOE_DN || k == K_MOE_DN_SH));
        const int big2d = g_gemm_big2d && big && k == K_GEMM_M6;
        const int m16_inreg = g_gemm_m16_inreg && !var && k == K_GEMM_M1;
        const int rt_fast = g_router_fast && !var && (k == K_ROUTER || k == K_ROUTER_M16);
        const int rt_v3 = g_router_v3 && big && k == K_ROUTER;
        const int rt_v2 = !rt_v3 && g_router_big_v2 && big && k == K_ROUTER;
        const int dn_deep = var == 7;
        if (dn_deep && (!g_dn_deep || k != K_MOE_DN_SH)) continue;
        const int plane = g_gemm_plane && k >= K_GEMM_M1 && k <= K_GEMM_M6;
        const int select_pack = g_select_pack && !var && k == K_SELECT;
        if (select_pack) {
            snprintf(name, sizeof name, "k_dsv41_select_pack.bin");
        } else if (big2d) {
            snprintf(name, sizeof name, "k_dsv41_gemm_mxfp8_big2d.bin");
        } else if (m16_inreg) {
            snprintf(name, sizeof name, "k_dsv41_gemm_mxfp8_m16x32_inreg.bin");
        } else if (private_rt) {
            snprintf(name, sizeof name, "k_dsv41_router_fast_private.bin");
        } else if (rt_fast) {
            snprintf(name, sizeof name, "%s", k == K_ROUTER_M16 ? "k_dsv41_router_fast_m16.bin" : "k_dsv41_router_fast.bin");
        } else if (rt_kt) {
            snprintf(name, sizeof name, "k_dsv41_router_v3_kt%d.bin", rt_kt);
        } else if (rt_v3) {
            snprintf(name, sizeof name, "k_dsv41_router_v3.bin");
        } else if (rt_v2) {
            snprintf(name, sizeof name, "k_dsv41_router_big_v2.bin");
        } else if (dn_deep) {
            snprintf(name, sizeof name, "%s", g_dn_deep == 2 ? "k_dsv41_moe_dn_w4a8_k640_sh_deep_noinv_tile.bin"
                                                             : "k_dsv41_moe_dn_w4a8_k640_sh_deep_tile.bin");
        } else if (var || push || tile || plane) {
            if (L < 4 || L + 18 >= sizeof name || strcmp(ki->blob + L - 4, ".bin")) { *why = "blob name"; return -2; }
            snprintf(name, sizeof name, "%.*s%s%s%s.bin", (int)(L - 4), ki->blob,
                     !var ? "" : big ? "_big" : tg1_v2 ? "_tg1_v2" : tg1 ? "_tg1" : tg2 ? "_tg2" : kv4 ? "_kv4" : tg16 ? "_tg16" : tg8 ? "_tg8" : tg4c ? "_tg4c" : tg8w ? "_tg8w" : "_tg16w",
                     push ? "_push" : "",
                     tile ? "_tile" : plane ? "_plane" : "");
        } else snprintf(name, sizeof name, "%s", ki->blob);
        if (PL_MAX_M_BIG > 1024 && k == K_TOP_EXCHANGE && big) snprintf(name, sizeof name, "k_dsv41_top_exchange_2k.bin");   /* 2,048-row mailbox */
        if (k == K_GEMM_WOB_128X160) snprintf(name, sizeof name, "%s", PL_WOB_128X160_BLOB);
        Dsv41EngineKernel *ek = private_rt ? &e->router_fast_private : rt_kt == 64 ? &e->router_kt64 : rt_kt == 128 ? &e->router_kt128 : big ? &e->kern_big[k] : tg1 ? &e->kern_tg1[k] : tg2 ? &e->kern_tg2[k] : kv4 ? &e->kern_kv4[k] : tg16 ? &e->kern_tg16[k] : tg8 ? &e->kern_tg8[k] : tg4c ? &e->kern_tg4c[k] : tg8w ? &e->kern_tg8w : tg16w ? &e->kern_tg16w : dn_deep ? &e->kern_dn_deep : &e->kern[k];
        uint8_t *b = NULL;
        size_t n = 0;
        char p[4096];
        for (int d = 0; dirs[d] && !b; ++d) {
            snprintf(p, sizeof p, "%s/%s", dirs[d], name);
            b = slurp(p, &n);
        }
        if (select_pack && !b) { *why = "missing k_dsv41_select_pack.bin"; return -2; }
        if (select_pack && !select_pack_image(b, n)) { free(b); *why = "wrong select_pack image"; return -2; }
        if (!b && big2d) { *why = "missing k_dsv41_gemm_mxfp8_big2d.bin"; return -2; }
        if (!b && m16_inreg) { *why = "missing k_dsv41_gemm_mxfp8_m16x32_inreg.bin"; return -2; }
        if (!b && k == K_GEMM_M32) { *why = "missing k_dsv41_gemm_mxfp8_m32x64.bin"; return -2; }
        if (!b && k == K_GEMM_K4) { *why = "missing k_dsv41_gemm_mxfp8_m32x32_k4.bin"; return -2; }
        if (!b && k == K_GEMM_K8) { *why = "missing k_dsv41_gemm_mxfp8_m16x32_k8.bin"; return -2; }
        if (!b && k == K_GEMM_C8) { *why = "missing k_dsv41_gemm_mxfp8_c8.bin"; return -2; }
        if (!b && k == K_WQB_IN) { *why = "missing k_dsv41_wqb_in.bin"; return -2; }
        if (!b && (k == K_HEAD64 || k == K_BASE64)) { *why = "missing head64 blob"; return -2; }
        if (!b && dsv41_kernel_is_head96(k)) { *why = "missing head96 blob"; return -2; }
        if (!b && k == K_DRAFT_LOOP) { *why = "missing draft_loop blob"; return -2; }
        if (!b && k == K_SELECT96) { *why = "missing k_dsv41_select96.bin"; return -2; }
        if (!b && k == K_SELECT1) { *why = "missing k_dsv41_select1.bin"; return -2; }
        if (!b && k == K_MOE_MONO) { *why = "missing k_dsv41_moe_mono_m16_e384.bin"; return -2; }
        if (!b && k == K_GEMM_K16) { *why = "missing k_dsv41_gemm_mxfp8_m16x16_k8.bin"; return -2; }
        if (!b && k == K_GEMM_TDM5) { *why = "missing k_dsv41_gemm_mxfp8_m32x32_tdm5.bin"; return -2; }
        if (!b && dsv41_kernel_is_c512(k)) {
            static char msg[300];
            snprintf(msg, sizeof msg, "missing %s (DSV41_GEMM_C512)", name);
            *why = msg; return -2;
        }
        if (!b && dsv41_kernel_is_engram_bigm(k)) {
            static char msg[300];
            snprintf(msg, sizeof msg, "missing %s (DSV41_ENGRAM_BIGM)", name);
            *why = msg; return -2;
        }
        if (!b && (k == K_HEAD_WIDE || k == K_BASE_WIDE)) {
            *why = k == K_HEAD_WIDE ? "missing k_dsv41_top_head_wide.bin (DSV41_HEAD_WIDE)" : "missing k_dsv41_base_head_wide.bin (DSV41_HEAD_WIDE)";
            return -2;
        }
        if (!b && k == K_GEMM_WOB_128X160) {
            *why = "missing " PL_WOB_128X160_BLOB " (DSV41_GEMM_WOB_128X160)";
            return -2;
        }
        if (!b && dsv41_kernel_is_tdm(k)) {   /* even with missing blobs allowed: the table names only enabled rows */
            static char msg[300];
            snprintf(msg, sizeof msg, "missing %s (DSV41_GEMM_TDM)", name);
            *why = msg; return -2;
        }
        if (!b && private_rt) { *why = "missing router_fast_private image"; return -2; }
        if (!b && rt_fast) { *why = k == K_ROUTER_M16 ? "missing k_dsv41_router_fast_m16.bin" : "missing k_dsv41_router_fast.bin"; return -2; }
        if (!b && g_gu_bn96 && !var && k == K_MOE_GU_SH) { *why = "missing k_dsv41_moe_gu_w4a8_sh_k4_tile.bin (M > 16 fallback for BN96)"; return -2; }
        /* Shared tasks are disabled above PL_MAX_M. */
        if (!b && g_dn_deep && !var && k == K_MOE_DN_SH && e->dn_deep_max < PL_MAX_M && e->dn_deep_max < e->max_m) {
            *why = "missing k_dsv41_moe_dn_w4a8_k640_sh_tile.bin (rows above the deep DN limit)"; return -2;
        }
        if (!b && dn_deep) { *why = g_dn_deep == 2 ? "missing k_dsv41_moe_dn_w4a8_k640_sh_deep_noinv_tile.bin"
                                                   : "missing k_dsv41_moe_dn_w4a8_k640_sh_deep_tile.bin"; return -2; }
        if (!b && rt_kt) { *why = "missing router BF16 TDM image"; return -2; }
        if (!b && rt_v3) { *why = "missing k_dsv41_router_v3.bin"; return -2; }
        if (!b && rt_v2) { *why = "missing k_dsv41_router_big_v2.bin"; return -2; }
        if (!b && big && k == K_MOE_GU) { *why = "missing k_dsv41_moe_gu_w4a8_big_tile.bin"; return -2; }
        if (!b && big && k == K_MOE_DN) { *why = "missing k_dsv41_moe_dn_w4a8_k640_big_tile.bin"; return -2; }
        if (!b && plane) { *why = "missing dense GEMM plane blob"; return -2; }
        if (!b && tg1_v2) { *why = "missing seam tg1 v2 blob (k_dsv41_hc_seam_tg1_v2_push.bin)"; return -2; }
        if (!b && tg4c) { *why = "missing seam tg4c blob (k_dsv41_hc_seam*_tg4c_push.bin)"; return -2; }
        if (!b && wide) { *why = "missing seam wide blob (k_dsv41_hc_seam_tg8w_push.bin / _tg16w_push.bin)"; return -2; }
        if (!b && tg8) { *why = "missing seam tg8 blob (k_dsv41_hc_seam*_tg8_push.bin)"; return -2; }
        if (!b) continue;
        if (n < 260) { free(b); *why = "blob shorter than descriptor + code"; return -2; }
        uint32_t lds, priv, karg;
        int64_t entry;
        uint16_t kprops;
        memcpy(&lds, b, 4); memcpy(&priv, b + 4, 4); memcpy(&karg, b + 8, 4);
        memcpy(&entry, b + 16, 8); memcpy(&kprops, b + 56, 2);
        if (lds != (tg1 ? PL_SEAM_TG1_LDS : tg2 ? PL_SEAM_TG2_LDS : tg16 || tg16w ? PL_SEAM_TG16_LDS : tg8 || tg8w ? PL_SEAM_TG8_LDS : tg4c ? PL_SEAM_TG4C_LDS :
                    big2d ? PL_GEMM_BIG2D_LDS :
                    private_rt ? PL_ROUTER_FAST_PRIVATE_LDS :
                    rt_fast ? (k == K_ROUTER_M16 ? PL_ROUTER_FAST_M16_LDS : PL_ROUTER_FAST_LDS) :
                    rt_kt == 64 ? PL_ROUTER_K64_LDS : rt_kt == 128 ? PL_ROUTER_K128_LDS :
                    rt_v3 ? PL_ROUTER_V3_LDS :
                    rt_v2 ? PL_ROUTER_BIG_V2_LDS :
                    big && k == K_MOE_GU ? PL_GU_BIG_LDS :
                    big && k == K_MOE_DN ? PL_DN_BIG_LDS : ki->lds) || karg != ki->karg_size) { free(b); *why = "blob header differs from the kernel table"; return -2; }
        if (priv || entry != 256 || kprops != 0x0408) { free(b); *why = "blob descriptor: scratch, entry or properties unexpected"; return -2; }
        if (rt_kt || private_rt) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (private_rt && (n != 14808u || tag != UINT64_C(0xa64ba0912463bee7))) {
                free(b); *why = "wrong router_fast_private image"; return -2;
            }
            if ((rt_kt == 64 && (n != 26092u || tag != UINT64_C(0x6db82edb4c34c5a2))) ||
                (rt_kt == 128 && (n != 25660u || tag != UINT64_C(0x36949030a4b4b038)))) {
                free(b); *why = "wrong router BF16 TDM image"; return -2;
            }
        }
        /* Refresh the byte count and FNV-1a after a reviewed rebuild of kernels/k_dsv41_head_wide.cpp. */
        if (k == K_HEAD_WIDE || k == K_BASE_WIDE) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != (k == K_HEAD_WIDE ? 28832u : 24928u) || tag != (k == K_HEAD_WIDE ? UINT64_C(0x9471665d004ea201) : UINT64_C(0x7c8dc6d49e87b0de))) {
                free(b); *why = "wrong wide head image"; return -2;
            }
        }
        /* Catch stale wide builds even when their descriptors match the generic images. */
        if (tg4c || wide) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if ((tg4c && (n != 34572u || tag != UINT64_C(0x3448ed58069978c3))) ||
                (tg8w && (n != 28976u || tag != UINT64_C(0xf97d05cea703c26c))) ||
                (tg16w && (n != 32172u || tag != UINT64_C(0x75fef23c745005e4)))) {
                free(b); *why = tg4c ? "wrong seam tg4c image" : "wrong seam wide image"; return -2;
            }
        }
        /* Pinned, see select_pack_image: other push builds and plain tg1 also pass the descriptor checks. */
        if (tg1_v2) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != 29796u || tag != UINT64_C(0x33e490c0f15112e9)) {
                free(b); *why = "wrong seam tg1 v2 image"; return -2;
            }
        }
        if (k == K_HEAD64 || k == K_BASE64) {   /* reviewed builds of kernels/k_dsv41_head64.cpp: rows, tiled, tiled_nt */
            static const struct { size_t n; uint64_t tag; } pin[6] = {
                {4820u, UINT64_C(0x90c4b202d02a479a)},   /* top rows */
                {4792u, UINT64_C(0x81ea2f9a72e49761)},   /* top tiled */
                {4792u, UINT64_C(0xa8ae6e0b4fa8afc1)},   /* top tiled_nt */
                {4472u, UINT64_C(0xe12181aa55c9a56a)},   /* base rows */
                {4484u, UINT64_C(0x7fa9162fe2597f8e)},   /* base tiled */
                {4484u, UINT64_C(0x7bc3c8d5b0db3c8e)},   /* base tiled_nt */
            };
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            const int v = dsv41_head64_mode() - 1 + (k == K_BASE64 ? 3 : 0);
            if (n != pin[v].n || tag != pin[v].tag) { free(b); *why = "wrong head64 image"; return -2; }
        }
        if (dsv41_kernel_is_head96(k)) {   /* reviewed builds of kernels/k_dsv41_head96.cpp */
            static const struct { size_t n; uint64_t tag; } pin[12] = {
                {9484u, UINT64_C(0x1ead3948d73e7687)},   /* top 48 rows */
                {9484u, UINT64_C(0x4fd23fed5cde3491)},   /* top 48 tiled */
                {9484u, UINT64_C(0xad126cc2bde933b1)},   /* top 48 tiled_nt */
                {18088u, UINT64_C(0xc22866e66c283df1)},   /* top 96 rows */
                {18128u, UINT64_C(0xb004a111d86bc318)},   /* top 96 tiled */
                {18128u, UINT64_C(0x6bc914887af35258)},   /* top 96 tiled_nt */
                {8520u, UINT64_C(0x8d9760100d4da69a)},   /* base 48 rows */
                {8488u, UINT64_C(0x995bc2ad3b0c53ce)},   /* base 48 tiled */
                {8488u, UINT64_C(0xd8b52fdac3b1242e)},   /* base 48 tiled_nt */
                {16080u, UINT64_C(0x0c6a25e0498eb57d)},   /* base 96 rows */
                {16148u, UINT64_C(0x5a3a95ad4c30447f)},   /* base 96 tiled */
                {16148u, UINT64_C(0x31edbe0ab1c8d1ff)},   /* base 96 tiled_nt */
            };
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            const int v = dsv41_head96_mode() - 1 + (k == K_HEAD96 ? 3 : k == K_BASE96M ? 6 : k == K_BASE96 ? 9 : 0);
            if (n != pin[v].n || tag != pin[v].tag) { free(b); *why = "wrong head96 image"; return -2; }
        }
        if (k == K_DRAFT_LOOP) {   /* reviewed builds of kernels/k_dsv41_draft_loop.cpp: mode 1, mode 2 */
            const int direct = dsv41_draft_loop_mode() == 2;
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != (direct ? 18756u : 18528u) || tag != (direct ? UINT64_C(0x4d6d0d20b4206034) : UINT64_C(0x774f122e612e13be))) {
                free(b); *why = "wrong draft_loop image"; return -2;
            }
        }
        /* Refresh the byte count and FNV-1a after a reviewed rebuild of kernels/k_dsv41_select1.cpp. */
        if (k == K_SELECT96) {   /* the DSV41_SELECT96 build of the same source */
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != 46272u || tag != UINT64_C(0xc22f224774355138)) { free(b); *why = "wrong select96 image"; return -2; }
        }
        if (k == K_SELECT1) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != 41416u || tag != UINT64_C(0xfa8a02f62da5e99a)) {
                free(b); *why = "wrong select1 image"; return -2;
            }
        }
        /* Pin the opt-in single-launch MoE to the reviewed image. Refresh byte count and FNV-1a
         * with gemm_build/k_dsv41_moe_mono_m16_e384.asm. */
        if (k == K_MOE_MONO) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != 30532u || tag != UINT64_C(0x44f5ec8a895ca614)) {
                free(b); *why = "wrong moe_mono image"; return -2;
            }
        }
        if (dsv41_kernel_is_tdm(k)) {
            const Dsv41GemmTdm *t = &dsv41_gemm_tdm[k - K_GEMM_TDM0];
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t i = 0; i < n; ++i) tag = (tag ^ b[i]) * UINT64_C(1099511628211);
            if (t->wt == W_WO_B) {
                /* Four waves push BF16 directly. Keep the consumer barrier. */
                if (t->block != 128 || t->cluster || t->lamport_overlap || t->m_tile != 32 || t->n_tile != 64 ||
                    t->min_m < 17 || t->max_m > 64 || lds != 204800) {
                    free(b); *why = "wrong WO_B TDM packet shape"; return -2;
                }
                if (n != 5188u || tag != UINT64_C(0x8755f7f07dd13b23)) {
                    free(b); *why = "wrong WO_B TDM image"; return -2;
                }
            } else if (t->wt == W_WQ_B) {
                /* Only this packet shape is valid for the reviewed fused WQ_B image.
                 * The raw test kernel has the same ABI. Pin the length and FNV-1a. */
                if (t->block != 64 || t->cluster != 4 || t->m_tile != 64 || t->n_tile != 256 ||
                    t->min_m < 17 || t->max_m > 96 || lds != 274416) {
                    free(b); *why = "wrong WQ_B TDM packet shape"; return -2;
                }
                if (n != 9624u || tag != UINT64_C(0x60c344bc70b1f4a0)) {
                    free(b); *why = "wrong WQ_B TDM image"; return -2;
                }
            }
        }
        /* Pinned, see select_pack_image. */
        if (k == K_GEMM_TDM5) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != 9976u || tag != UINT64_C(0xf2755e2a2675151d)) {
                free(b); *why = "wrong gemm tdm5 image"; return -2;
            }
        }
        /* All four pinned, see select_pack_image. */
        if (dsv41_kernel_is_c512(k)) {
            static const size_t   c512_sz[4]  = {9392u, 24472u, 24568u, 45404u};
            static const uint64_t c512_fnv[4] = {
                UINT64_C(0x89ed6c5d4aa85cd7), UINT64_C(0x0e29801a56d97351),
                UINT64_C(0x91e636737fbef041), UINT64_C(0x8f14ec317b617039),
            };
            const int s = k - K_GEMM_C512_0;
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != c512_sz[s] || tag != c512_fnv[s]) {
                free(b); *why = "wrong gemm c512 image"; return -2;
            }
        }
        /* Both pinned, see select_pack_image. */
        if (dsv41_kernel_is_engram_bigm(k)) {
            static const size_t   eng_sz[2]  = {9256u, 14388u};
            static const uint64_t eng_fnv[2] = {
                UINT64_C(0x8a6e4045dab77da2), UINT64_C(0xa3924b5785894f88),
            };
            const int s = k - K_GEMM_ENG_128;
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != eng_sz[s] || tag != eng_fnv[s]) {
                free(b); *why = "wrong engram bigm image"; return -2;
            }
        }
        /* Pinned, see select_pack_image. */
        if (k == K_GEMM_WOB_128X160) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != 19852u || tag != PL_WOB_128X160_FNV) {
                free(b); *why = "wrong wob_128x160 image"; return -2;
            }
        }
        ek->lds = lds;
        ek->karg = karg;
        const int rc = upload_code(e, ek, b, n, why);
        free(b);
        if (rc) return rc;
    }
    if (g_gu_bn96) {
        const int rc = load_gu(e, dirs, "k_dsv41_moe_gu_m16_bn96_k8.bin", "missing k_dsv41_moe_gu_m16_bn96_k8.bin", PL_GU_BN96_LDS, &e->kern_gu_bn96, why);
        if (rc) return rc;
    }
    if (g_gu_mid) {
        const int rc = load_gu(e, dirs, "k_dsv41_moe_gu_w4a8_mid_tile.bin", "missing k_dsv41_moe_gu_w4a8_mid_tile.bin", PL_GU_MID_LDS, &e->kern_gu_mid, why);
        if (rc) return rc;
    }
    return 0;
}

static void free_shadows(Dsv41Engine *e) {
    for (int r = 0; r < EN_RANKS; ++r) for (int t = 0; t < 2; ++t) { free(e->kshadow[r][t]); e->kshadow[r][t] = NULL; }
}

/* Decimal bits: WO_B 1, AR_PUSH 2, shared MoE DN 4, single-launch MoE 64. Add 8 to admit TG8 and TG4C consumers, 16 (with 1 and 8)
 * for the cluster WO_B. */
static int en_lp_config(Dsv41Engine *e, const char *lm, int n_gpu, int allow_missing, const char **why) {
    e->lamport_mask = 0;
    if (!lm || !*lm || !strcmp(lm, "0")) return 0;
    unsigned long mask = strtoul(lm, NULL, 10);
    if (lm[strspn(lm, "0123456789")] || !(mask & 71) || (mask & ~95ul) || ((mask & 16) && (mask & 9) != 9) || !kfd_mgpu_enqueue_lamport ||
        n_gpu != EN_RANKS || allow_missing || !g_seam_push || ((mask & 4) && !g_dn_tile) || ((mask & 64) && !dsv41_moe_mono_enabled())) {
        *why = "DSV41_LAMPORT_OVERLAP: bits 1, 2, 4, 64, with them 8, with 1 and 8 also 16. Needs TP4, all blobs, push seams, Lamport runtime, "
               "for 4 DSV41_MOE_DN_TILE=1, for 64 DSV41_MONO_MOE=1";
        return -1;
    }
    e->lamport_mask = (unsigned)mask;
    return 0;
}

int dsv41_engine_init(Dsv41Engine *e, int n_gpu, uint32_t max_m, uint32_t flags, uint32_t max_pos,
                      const char *const *blob_dirs, int allow_missing, const char **why) {
    static const char *sink;
    if (!why) why = &sink;
    if (!e || !blob_dirs) { *why = "null argument"; return -1; }
    memset(e, 0, sizeof *e);
    if (n_gpu != EN_RANKS && n_gpu != 1) { *why = "n_gpu must be 4 (TP4) or 1 (4 virtual ranks)"; return -1; }
    e->code_copies = g_code_copies;
    for (unsigned i = 0; i < PL_LAYERS + 4; ++i) e->code_slot[i] = (uint8_t)(i % e->code_copies);
    if (en_lp_config(e, getenv("DSV41_LAMPORT_OVERLAP"), n_gpu, allow_missing, why)) return -1;
    if (e->lamport_mask)
        fprintf(stderr, "engine: Lamport overlap mask %u (1 WO_B, 2 AR, 4 shared DN, 64 single-launch MoE, +8 allow tg8 / tg4c, +16 allow the cluster WO_B)\n", e->lamport_mask);
    /* Only the in-register M1 and big2d M6 variants have the corresponding plane layout. */
    if (g_gemm_plane && (!g_gemm_m16_inreg || !g_gemm_big2d)) {
        *why = "DSV41_GEMM_PLANE=1 requires DSV41_GEMM_M16_INREG=1 and DSV41_GEMM_BIG2D=1";
        return -2;
    }
    if (dsv41_kernel_needs_big(K_MOE_GU) && !g_gu_tile) {
        *why = "DSV41_MOE_GU_BIG=1 requires DSV41_MOE_GU_TILE=1";
        return -2;
    }
    e->last_split_at = UINT32_MAX;
    const char *sl = getenv("DSV41_SPLIT_LAYER");
    if (sl && *sl && strcmp(sl, "0")) {
        if (strcmp(sl, "1") && strcmp(sl, "2")) { *why = "DSV41_SPLIT_LAYER is 0, 1 or 2"; return -2; }
        e->split_layer = (uint32_t)(*sl - '0');
    }
    const int n_rank = EN_RANKS;   /* plan and builders are written for TP4 */
    e->n_rank = n_rank; e->n_gpu = n_gpu; e->max_m = max_m; e->flags = flags; e->max_pos = max_pos; e->allow_missing = allow_missing;
    if (dsv41_arena_init(&e->arena, max_m, dsv41_moe_tasks_bound(max_m))) { *why = "arena"; return -2; }
    if (kfd_mgpu_init(n_gpu) < 0) { *why = "kfd_mgpu_init"; return -3; }   /* no fini: nothing is open */
    e->kargs_cap = (uint64_t)PL_MAX_LAUNCH * 256;
    for (int r = 0; r < n_rank; ++r) {
        const int g = dsv41_engine_gpu(e, r);
        e->arena_va[r] = n_gpu > 1 ? kfd_mgpu_alloc_vram_p2p(g, e->arena.total)
                                   : kfd_mgpu_alloc_vram(g, e->arena.total, KFD_ALLOC_VRAM_PUBLIC);
        e->kargs[r] = kfd_mgpu_alloc_vram(g, e->kargs_cap, KFD_ALLOC_VRAM_PUBLIC);
        for (int t = 0; t < 2; ++t) {
            e->kshadow[r][t] = aligned_alloc(64, e->kargs_cap);
            if (!e->kshadow[r][t]) { *why = "kernarg shadow"; free_shadows(e); kfd_mgpu_fini(); return -4; }
            memset(e->kshadow[r][t], 0, e->kargs_cap);
        }
        for (int t = 0; t < 2; ++t) e->rot[r][t] = kfd_mgpu_alloc_vram(g, (uint64_t)max_pos * 256, KFD_ALLOC_VRAM_PUBLIC);
        e->first_coef[r] = kfd_mgpu_alloc_vram(g, (uint64_t)max_m * 96, KFD_ALLOC_VRAM_PUBLIC);
        e->zero_stream[r] = kfd_mgpu_alloc_vram(g, (uint64_t)max_m * 4 * D * 2, KFD_ALLOC_VRAM_PUBLIC);
        if (!e->arena_va[r] || !e->kargs[r] || !e->rot[r][0] || !e->rot[r][1] || !e->first_coef[r] || !e->zero_stream[r]) {
            *why = "allocation failed"; free_shadows(e); kfd_mgpu_fini(); return -4;
        }
        /* arena: zero (counters, accumulators, LOGIT_TOP, lamport_err), then arm every inbox slot */
        memset(e->arena_va[r], 0, e->arena.total);
        for (int s = 0; s < PL_LAMPORT_SLOTS; ++s) {
            uint32_t *ib = (uint32_t *)(e->arena_va[r] + e->arena.off[B_INBOX0 + s]);
            for (uint64_t i = 0; i < e->arena.size[B_INBOX0 + s] / 4; ++i) ib[i] = 0x80008000u;   /* HC_LAMPORT_EMPTY: both bf16 halves = sentinel */
        }
        /* seam part slots: HC_PART_EMPTY for the push builds (they re-arm what they take); the counter
         * builds write every word they read first, so the fill is harmless for them */
        memset(e->arena_va[r] + e->arena.off[B_HC_PART], 0xff, e->arena.size[B_HC_PART]);
        dsv41_rope_table(e->rot[r][0], max_pos, 0);
        dsv41_rope_table(e->rot[r][1], max_pos, 1);
        memset(e->first_coef[r], 0, (size_t)max_m * 96);
        for (uint32_t t = 0; t < max_m; ++t) {
            e->first_coef[r][t * 24 + 0] = 1.f;
            for (int k = 0; k < 4; ++k) e->first_coef[r][t * 24 + 4 + k] = 1.f;
        }
        memset(e->zero_stream[r], 0, (size_t)max_m * 4 * D * 2);
    }
    for (int r = 0; r < n_rank; ++r) {
        Dsv41Bind *b = &e->bind[r];
        b->rank = r;
        for (int q = 0; q < n_rank; ++q) b->arena_va[q] = (uint64_t)(uintptr_t)e->arena_va[q];
        b->rot[0] = (uint64_t)(uintptr_t)e->rot[r][0];
        b->rot[1] = (uint64_t)(uintptr_t)e->rot[r][1];
        b->first_coef = (uint64_t)(uintptr_t)e->first_coef[r];
        b->zero_stream = (uint64_t)(uintptr_t)e->zero_stream[r];
    }
    const int rc = load_kernels(e, blob_dirs, why);
    if (rc) { free_shadows(e); kfd_mgpu_fini(); }
    return rc;
}

static const int rb_bufs[] = {B_TOP_IDS, B_DKEEP, B_DNEXT, B_LAMPORT_ERR, B_DERR, B_DCONF};

int dsv41_engine_readback(Dsv41Engine *e, const uint8_t *b, size_t n, const char **why) {
    uint32_t lds, priv, karg; int64_t entry; uint16_t kprops;
    if (!b || n < 260) { *why = "seg-copy blob missing or short"; return -1; }
    memcpy(&lds, b, 4); memcpy(&priv, b + 4, 4); memcpy(&karg, b + 8, 4); memcpy(&entry, b + 16, 8); memcpy(&kprops, b + 56, 2);
    if (lds || priv || karg != sizeof(Dsv41SegCopyArgs) || entry != 256 || kprops != 0x0408) { *why = "seg-copy blob descriptor"; return -1; }
    uint64_t at = 0;
    uint32_t ns = 0;
    for (int k = 0; k < B_COUNT; ++k) e->rb_soff[k] = UINT64_MAX;
    for (size_t i = 0; i < sizeof rb_bufs / sizeof rb_bufs[0]; ++i) {
        const int k = rb_bufs[i];
        if (!e->arena.size[k]) continue;
        e->rb_soff[k] = at; at += (e->arena.size[k] + 63) & ~63ull; ++ns;
    }
    const size_t csz = (n + 8191) & ~(size_t)4095;
    for (int g = 0; g < e->n_gpu; ++g) {
        uint8_t *c = kfd_mgpu_alloc_vram(g, csz, KFD_ALLOC_VRAM_EXEC);
        if (!c) { *why = "seg-copy code allocation"; return -2; }
        memset(c, 0, csz); memcpy(c, b, n);
        e->rb_code[g] = c;
    }
    for (int r = 0; r < e->n_rank; ++r) {
        const int g = dsv41_engine_gpu(e, r);
        uint8_t *dev = kfd_mgpu_alloc_vram(g, 4096, KFD_ALLOC_VRAM_PUBLIC);   /* args | segs | counter */
        uint8_t *st = kfd_mgpu_alloc_shared(((at + 4095) & ~4095ull) + 4096); /* staging | done */
        if (!dev || !st) { *why = "readback allocation"; return -2; }
        memset(dev, 0, 4096); memset(st, 0, ((at + 4095) & ~4095ull) + 4096);
        Dsv41Seg *seg = (Dsv41Seg *)(dev + 64);
        uint32_t j = 0;
        for (size_t i = 0; i < sizeof rb_bufs / sizeof rb_bufs[0]; ++i) {
            const int k = rb_bufs[i];
            if (e->rb_soff[k] == UINT64_MAX) continue;
            seg[j++] = (Dsv41Seg){(uint64_t)(uintptr_t)(e->arena_va[r] + e->arena.off[k]),
                                  (uint64_t)(uintptr_t)(st + e->rb_soff[k]), (uint32_t)e->arena.size[k], 0};
        }
        Dsv41SegCopyArgs a = {seg, (uint32_t *)(dev + 2048), (uint64_t *)(st + ((at + 4095) & ~4095ull)), 1, ns, 0};
        memcpy(dev, &a, sizeof a);
        e->rb_args[r] = dev;
        e->rb_stage[r] = st;
    }
    e->rb_nseg = ns;
    return 0;
}

const void *dsv41_engine_result(Dsv41Engine *e, int r, int buf) {
    if (e->rb_stage[0] && buf > B_NONE && buf < B_COUNT && e->rb_soff[buf] != UINT64_MAX && r >= 0 && r < e->n_rank)
        return e->rb_stage[r] + e->rb_soff[buf];
    return dsv41_engine_buf(e, r, buf);
}

uint32_t dsv41_engine_select1_slow(Dsv41Engine *e, uint64_t *full_scans) {
    uint32_t stuck = 0;
    *full_scans = 0;
    for (int r = 0; r < e->n_rank; ++r) {
        const volatile uint64_t *s = dsv41_engine_buf(e, r, B_SEL_SYNC);
        for (uint32_t t = 0; s && t < e->arena.size[B_SEL_SYNC] / (8u * DSV41_SELECT1_SYNC); ++t) {
            const uint64_t v = s[t * DSV41_SELECT1_SYNC];   /* bit 0: a workgroup was lost; high word: full scans */
            stuck += (uint32_t)(v & 1); *full_scans += v >> 32;
        }
    }
    return stuck;
}

void *dsv41_engine_buf(Dsv41Engine *e, int rank, int buf) {
    if (rank < 0 || rank >= e->n_rank || buf <= B_NONE || buf >= B_COUNT || !e->arena.size[buf]) return NULL;
    return e->arena_va[rank] + e->arena.off[buf];
}

static int step_split(Dsv41Engine *e, uint32_t M, const char **why);
int dsv41_engine_step(Dsv41Engine *e, uint32_t M, const char **why) {
    static const char *sink;
    if (!why) why = &sink;
    if (!e) { *why = "null engine"; return -1; }
    e->last_split_at = UINT32_MAX;
    if (e->split_layer) return step_split(e, M, why);
    return dsv41_engine_step_range(e, M, 0, PL_MAX_LAUNCH, why);
}

int dsv41_engine_needs_barrier(const Dsv41Launch *l, uint8_t rd[B_COUNT], uint8_t wr[B_COUNT]) {
    uint8_t R[B_COUNT] = {0}, W[B_COUNT] = {0};
    for (int j = 0; j < l->n_wr; ++j) W[l->wr[j]] = 1;
    for (int j = 0; j < l->n_rd; ++j) {
        const int b = l->rd[j];
        if (b == B_COUNTERS || b == B_INBOX0 || b == B_INBOX1 || b == B_INBOX2 || ((l->zrd >> j) & 1)) W[b] = 1;
        else R[b] = 1;
    }
    int need = 0;
    for (int b = 0; b < B_COUNT; ++b) need |= (R[b] && wr[b]) || (W[b] && (wr[b] || rd[b]));
    if (need) for (int b = 0; b < B_COUNT; ++b) rd[b] = wr[b] = 0;
    for (int b = 0; b < B_COUNT; ++b) { rd[b] |= R[b]; wr[b] |= W[b]; }
    return need;
}

/* DSV41_LAMPORT_OVERLAP is independent of broad overlap. With it enabled,
 * the producer always has a barrier. Only its adjacent consumer can lose
 * one. All later packets wait again, including the next producer. */
enum { LP_WO = 1, LP_AR = 2, LP_DN = 4, LP_WIDE = 8, LP_CLUSTER = 16, LP_MONO = 64 };
_Static_assert(PL_LAMPORT_SLOTS == 3 && B_INBOX2 == B_INBOX0 + 2, "slot layout");
_Static_assert(KC_SEAM + 32u*4u <= KC_ROUTER && KC_ROUTER + 4u <= KC_MOE &&
               KC_MOE + 80u*4u <= KC_GEMM && KC_GEMM + 160u*4u <= 4096u, "decode counter regions");

/* A cluster producer: only the WO_B build of 65..96 rows (k_dsv41_gemm_mxfp8_c512_m32n64_k256_c4x2). Its 320 workgroups
 * (352 VGPRs, LDS 105,792 B: at least 2 per CU) all fit at once on the GPU that its own barrier has emptied, so waiting
 * seam workgroups cannot keep one of them out. It writes every inbox word once, after its last barrier, in 16-byte SYS
 * stores of canonical BF16 (never the empty mark). With wrong arguments or a wrong packet it writes nothing. */
static int en_lp_cluster(const Dsv41Launch *p, unsigned mask) {
    return (mask & LP_CLUSTER) && (mask & LP_WIDE) && p->kernel == K_GEMM_C512_0 && p->cluster == 8 && p->block == PL_GEMM_C512_BLOCK &&
           p->lds == PL_GEMM_C512_LDS_32 && p->grid_wgs == 320 && p->M >= PL_GEMM_C512_WOB_MID_MIN_M && p->M <= PL_MAX_M && p->g_ks == 1;
}

/* The single-launch MoE (k_dsv41_moe_mono_m16_e384) in front of a one-token seam. Both use B_XN and B_XQ: the producer reads
 * them, the seam writes the next sublayer's values. The inbox words order this. The producer pushes a word of row t only
 * after all router groups have read xn (router counter of the row), after the shared gate/up groups have read xq of every row
 * (shared counter 18 M) and after all gate/up groups of row t have read xq of row t (row counter). The seam stores row t only
 * after it has that word from this GPU too. After a time-out the zero words break this order, but then the error word is set
 * and the step is void. The 256 workgroups wait for each other: they are all placed before a seam workgroup, on the GPU
 * that the producer's own barrier has emptied. */
static int en_lp_mono(const Dsv41Launch *p, const Dsv41Launch *s) {
    return p->kernel == K_MOE_MONO && p->layer < PL_LAYERS && p->M <= PL_MOE_MONO_MAX_M && p->cluster <= 1 &&
           p->grid_wgs == PL_MOE_MONO_WGS && p->block == PL_MOE_MONO_BLOCK && p->lds == PL_MOE_MONO_LDS && p->wt == W_ROUTER && p->wt2 == W_MOE_GU &&
           !p->epi && !p->zrd && p->n_rd == 2 && p->rd[0] == B_XN && p->rd[1] == B_XQ && p->n_wr == 7 && p->wr[0] == B_MOE_SYNC &&
           p->wr[1] == B_ROUTER_PART && p->wr[2] == B_TOPK_IDS && p->wr[3] == B_TOPK_W && p->wr[4] == B_MOE_ACT &&
           p->wr[5] == B_INBOX0 + p->lamport_slot && p->wr[6] == B_LAMPORT_ERR && dsv41_launch_seam_tg(s) == 1;
}

/* The slot is polled and rearmed at SYS scope, including the local rank.
 * Reject even read/read aliases beyond the expected mailbox, counter
 * regions and sticky flag. This also covers fused zero-after-read (zrd). */
static int en_lp_pair(const Dsv41Launch *p, const Dsv41Launch *s, unsigned mask) {
    if (!mask || (s->kernel != K_HC_SEAM && s->kernel != K_HC_POST)) return 0;
    if (!p || p + 1 != s || !s->M || s->M > PL_MAX_M || s->M != p->M ||
        p->lamport_slot >= PL_LAMPORT_SLOTS || s->lamport_slot != p->lamport_slot ||
        !p->grid_wgs || (p->cluster && !en_lp_cluster(p, mask)) || !s->grid_wgs || s->grid_wgs != 10u*dsv41_seam_groups(s->M) ||
        p->n_rd > PL_MAX_RW || p->n_wr > PL_MAX_RW || s->n_wr > PL_MAX_RW ||
        (s->n_rd != 4 && (s->kernel != K_HC_SEAM || s->n_rd != 2)) || s->zrd) return 0;
    const unsigned tg = dsv41_launch_seam_tg(s);
    /* Keep the producer barrier dependency for newly admitted TG1 clusters. */
    if (tg == 1 && s->cluster && s->M > PL_SEAM_TG1_MAX_M) return 0;
    const int tg4c = dsv41_launch_tg4c(s);                  /* 4-token clusters: admitted with the wide bit, as tg8 */
    if ((tg != 1 && tg != 2 && !((tg == 8 || tg4c) && (mask & LP_WIDE))) ||
        (s->cluster && ((tg != 1 && !tg4c) || s->cluster != 10)) || (tg4c && s->cluster != 10)) return 0;
    const int ib = B_INBOX0 + p->lamport_slot;
    if (s->rd[0] != ib || s->rd[s->n_rd-1] != B_COUNTERS || !s->n_wr ||
        s->wr[s->n_wr-1] != B_LAMPORT_ERR) return 0;
    unsigned kind;
    if (p->kernel == K_AR_PUSH) {
        if (!p->n_rd || p->n_rd > 2 || p->n_wr != 1 || p->wr[0] != ib ||
            (p->rd[0] != B_PARTIAL && p->rd[0] != B_MOE_OUT) ||
            (p->n_rd == 2 && p->rd[1] != B_SH_OUT) || p->grid_wgs != 10u*p->M) return 0;
        kind = LP_AR;
    } else if (p->kernel == K_MOE_DN_SH) {
        /* Its workgroups do not wait for each other. It has read B_XQ in the launch before it, not here. The error word is only
         * set to nonzero, by both, and read after the step. */
        if (p->epi != 3 || p->wt != W_MOE_DN || p->wt2 != W_SH8_DN || p->M > 16 ||
            p->n_rd != 3 || p->rd[0] != B_MOE_ACT || p->rd[1] != B_TASKS || p->rd[2] != B_COUNTERS ||
            p->n_wr != 3 || p->wr[0] != B_MOE_OUT || p->wr[1] != ib || p->wr[2] != B_LAMPORT_ERR) return 0;
        kind = LP_DN;
    } else if (p->kernel == K_MOE_MONO) {
        if (!en_lp_mono(p, s)) return 0;
        kind = LP_MONO;
    } else {
        if (!((p->kernel >= K_GEMM_M1 && p->kernel <= K_GEMM_M6) ||
              p->kernel == K_GEMM_K4 || p->kernel == K_GEMM_M32 || p->kernel == K_GEMM_K8 || en_lp_cluster(p, mask) ||
              (dsv41_kernel_is_tdm(p->kernel) && dsv41_gemm_tdm[p->kernel - K_GEMM_TDM0].lamport_overlap)) ||
            p->wt != W_WO_B || p->epi != 1 || p->g_n != 5120 || p->g_g != 1 || p->g_kp != 2048 ||
            !p->g_ks || p->n_rd != 2 || p->rd[0] != B_WO_B_X || p->rd[1] != B_COUNTERS ||
            p->n_wr != 2 || p->wr[0] != B_PARTIAL || p->wr[1] != ib) return 0;
        kind = LP_WO;
    }
    if (!(kind & mask)) return 0;
    for (int j = 0; j < s->n_rd + s->n_wr; ++j) {
        if (j == 0 || j == s->n_rd-1 || j == s->n_rd+s->n_wr-1) continue;
        const int b = j < s->n_rd ? s->rd[j] : s->wr[j-s->n_rd];
        if (b <= B_NONE || b >= B_COUNT || b == B_COUNTERS || b == B_LAMPORT_ERR ||
            (b >= B_INBOX0 && b <= B_INBOX2)) return 0;
        const int row_ordered = kind == LP_MONO && j >= s->n_rd && (b == B_XN || b == B_XQ);   /* see en_lp_mono */
        for (int k = 0; k < p->n_rd; ++k) if (p->rd[k] == b && !row_ordered) return 0;
        for (int k = 0; k < p->n_wr; ++k) if (p->wr[k] == b) return 0;
    }
    return (int)kind;
}

/* A skipped plan row, a range boundary or a dynamic grid change breaks a pair. */
static int en_lp_at(const Dsv41Plan *plan, const uint32_t *grid, uint32_t i,
                    uint32_t first, unsigned mask) {
    if (!mask || i <= first || grid[i] != plan->l[i].grid_wgs ||
        grid[i-1] != plan->l[i-1].grid_wgs) return 0;
    return en_lp_pair(&plan->l[i-1], &plan->l[i], mask);
}

/* the schedule every rank must share: collectives (pushes, seams, top exchange) pair up by position */
static int same_schedule(const Dsv41Launch *x, const Dsv41Launch *y) {
    return x->kernel == y->kernel && x->layer == y->layer && x->M == y->M && x->grid_wgs == y->grid_wgs &&
           x->lamport_slot == y->lamport_slot && x->round == y->round && x->block == y->block &&
           x->cluster == y->cluster;
}

static uint64_t en_ns(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (uint64_t)t.tv_sec * 1000000000ull + (uint64_t)t.tv_nsec;
}

#include "index_share.inc"

/* the step's template (no index input is read): cached per M and draft shape */
static int prepare_template(Dsv41Engine *e, uint32_t M, const char **why) {
    if (!e || !e->n_rank) { *why = "engine not initialized"; return -1; }
    if (e->split_dead) { *why = "engine stopped after an error in a running split step"; return -14; }
    if (!M || M > e->max_m) { *why = "M above the engine capacity"; return -1; }
    e->ix_publish_pending = 0;   /* a failed earlier step must not leave a stale publish */
    const uint64_t t0 = en_ns();
    const int seed = e->draft_batch && e->draft_seed_only;
    if (e->no_logits && (!seed || !(e->flags & PL_MID_PREFILL))) { *why = "invalid prefill shortcut"; return -2; }
    /* big steps (M > PL_MAX_M): routed DN mode 2 + ar_push. Mode 3 pushes all M rows serially from its 80
     * last-arriver workgroups, slow at 1024 rows. The fused shared expert takes <= PL_MAX_M rows, and the
     * draft layers run 5 rows per verify run: also off when those exceed it (> 19 runs) at a small M. */
    const int over = M > PL_MAX_M || (e->draft_batch && !seed && 5 * e->draft_batch > PL_MAX_M);
    const uint32_t f = (e->flags & ~(PL_SEED_HEAD | PL_MID_PREFILL | (over ? PL_FUSE_MOE | PL_FUSE_SHARED : 0u))) |
        (e->no_logits ? PL_MID_PREFILL : seed ? (e->flags & PL_SEED_HEAD) : 0u);
    if (e->tmpl.flags != f || e->tmpl_rows != e->draft_rows || e->tmpl_m != M ||
        e->tmpl_batch != e->draft_batch || e->tmpl_seed != e->draft_seed_only) {
        e->tmpl_m = 0;
        if (dsv41_plan_step(&e->tmpl, M, f)) { *why = "plan"; return -2; }
        if (e->draft_rows && (e->draft_seed_only || !e->draft_batch || e->draft_rows>=M)) { *why = "mixed draft shape"; return -2; }
        if (e->draft_batch && dsv41_append_draft_rows(&e->tmpl, M, e->draft_batch,
                e->draft_seed_only ? 0 : e->draft_rows ? e->draft_rows : M)) { *why = "DSpark append"; return -2; }
        if (dsv41_plan_check(&e->tmpl, &e->arena, why)) return -3;
        e->tmpl_builds++;
        e->tmpl_rows = e->draft_rows; e->tmpl_m = M; e->tmpl_batch = e->draft_batch; e->tmpl_seed = e->draft_seed_only;
    }
    e->ns_plan += en_ns() - t0;
    return 0;
}

/* expand the template with this step's index inputs into plan[rank] */
static int prepare_index(Dsv41Engine *e, const char **why) {
    const uint64_t t0 = en_ns();
    int n_idx = 0;
    for (int r = 0; r < e->n_rank; ++r) n_idx += e->index_in[r] != NULL;
    /* the template was validated when it was built (a failed check leaves tmpl_m 0: rebuilt next step)
     * and nothing writes it after that, so the index expansion's "validated src" holds without a re-check */
    if (n_idx && (n_idx != e->n_rank)) { *why = "index inputs bound on some ranks only"; return -10; }
    if (n_idx && ix_common(e)) {
        int rc = ix_fanout(e, why);
        e->ns_index += en_ns() - t0;
        return rc;
    }
    for (int r = 0; r < e->n_rank; ++r) {
        if (n_idx) {
            if (!e->index_out[r]) { *why = "index output missing"; return -10; }
            if (dsv41_index_expand_checked_template(&e->tmpl, &e->plan[r], &e->arena, &e->bind[r], e->index_in[r], e->index_out[r])) {
                if (getenv("EN_IXDBG")) {
                    const Dsv41IndexSetup *in = e->index_in[r];
                    for (unsigned f = 0; f < 3; ++f) {
                        Dsv41IndexSize z;
                        int rc = dsv41_index_size(in->runs, in->count, f, &z);
                        fprintf(stderr, "ixdbg f%u rc %d rows %u/%u M %u words %u/%u cand %u/%u tiles %u/%u prefix*4 %llu/%llu\n", f, rc,
                                z.rows, e->arena.max_m, e->tmpl.l[0].M, z.words, in->words, z.candidates, in->candidate_count,
                                z.tiles, in->tile_count, 4ull * z.prefix, (unsigned long long)e->arena.size[B_TOPK]);
                    }
                }
                *why = "index step"; return -11;
            }
            /* Same arena and input template on all ranks. Validate every
             * distinct materialized plan. A padding difference just falls
             * back to validation and the existing schedule check. */
            const Dsv41Plan *p = &e->plan[r];
            if (r && p->n == e->plan[0].n &&
                !memcmp(p, &e->plan[0], offsetof(Dsv41Plan, l) + p->n * sizeof p->l[0]))
                continue;
            if (dsv41_plan_check(p, &e->arena, why)) return -3;
        } else {
            e->bind[r].index = NULL;
            e->plan[r].n = e->tmpl.n; e->plan[r].n_allreduce = e->tmpl.n_allreduce; e->plan[r].flags = e->tmpl.flags;
            memcpy(e->plan[r].zero_at_init, e->tmpl.zero_at_init, sizeof e->tmpl.zero_at_init);
            memcpy(e->plan[r].l, e->tmpl.l, e->tmpl.n * sizeof e->tmpl.l[0]);
        }
    }
    e->ns_index += en_ns() - t0;
    for (int r = 1; r < e->n_rank; ++r) {
        if (e->plan[r].n != e->plan[0].n) { *why = "ranks disagree on the launch count"; return -8; }
        for (uint32_t i = 0; i < e->plan[0].n; ++i)
            if (!same_schedule(&e->plan[r].l[i], &e->plan[0].l[i])) { *why = "ranks disagree on the schedule"; return -8; }
    }
    return 0;
}

int dsv41_engine_prepare(Dsv41Engine *e, uint32_t M, const char **why) {
    static const char *sink;
    if (!why) why = &sink;
    const int rc = prepare_template(e, M, why);
    return rc ? rc : prepare_index(e, why);
}

/* host worker pool: ranks 1..3 build their kernargs in parallel with rank 0 (opt-in, dsv41_engine_threads) */
typedef struct {
    int rc; const char *why; uint32_t unbuilt;
    uint64_t built, copied, ns_diff, kdiff[K_COUNT];
    uint32_t enq, skip;                            /* enqueue job */
} EnRankJob;
struct EnPool;
typedef struct { struct EnPool *pool; int rank; } EnWorker;
typedef struct EnPool {
    Dsv41Engine *e;
    pthread_t th[EN_RANKS - 1];
    EnWorker w[EN_RANKS - 1];
    _Atomic uint32_t gen, done, stop;
    int same_tmpl, job;                            /* job 0: kernargs, 1: enqueue [first, last) */
    uint64_t spin_ns;                              /* DSV41_WORKER_SPIN_US: stay awake this long after a job */
    uint32_t first, last;
    int cont;                                      /* enqueue job: a later part of the same range */
    int early;                                     /* kargs job: part A of a split step, built from the template */
    EnRankJob rk[EN_RANKS];
    Dsv41RankCopy copy;
    const void *copy_src;
} EnPool;

/* One coordinator and one step in flight. Each worker acquires gen before
 * reading these fields. All kargs jobs finish before step returns, even on error. */
int dsv41_engine_step_copy(Dsv41Engine *e, uint32_t M, const char **why, Dsv41RankCopy copy, const void *src) {
    EnPool *p = e->pool;
    if (!p || p->copy || !copy || !src) { if (why) *why = "worker copy setup"; return -1; }
    p->copy = copy; p->copy_src = src;
    const int rc = dsv41_engine_step(e, M, why);
    p->copy = NULL; p->copy_src = NULL;
    return rc;
}


/* 64-byte lines differ (both 64-byte aligned): inline, the compiler vectorizes it */
static inline int line_differs(const uint8_t *a, const uint8_t *b) {
    const uint64_t *x = (const uint64_t *)__builtin_assume_aligned(a, 64), *y = (const uint64_t *)__builtin_assume_aligned(b, 64);
    uint64_t d = 0;
    for (int i = 0; i < 8; ++i) d |= x[i] ^ y[i];
    return d != 0;
}

/* rank r: build its kernargs in the host shadow and copy the changed lines to its device copy. Touches
 * only rank r state (plan, off, grid, shadows, kargs) and writes its stats to j: safe on a worker. */
/* [r0, r1): the launches to build. A whole step is [0, PL_MAX_LAUNCH). A split step first builds [0, s) from the
 * template (early: no index publish, it is not planned yet), then [s, PL_MAX_LAUNCH) from the rank's plan. */
static int kargs_rank(Dsv41Engine *e, int r, int same_tmpl, uint32_t r0, uint32_t r1, int early, EnRankJob *j) {
    memset(j, 0, sizeof *j);
    j->why = "";
    if (!early && e->ix_publish_pending && ix_publish_rank(e, r, &j->why)) return j->rc = -11;
    /* Publish the tile deltas on all ranks even if a later export fails. */
    const EnPool *pworker = e->pool;
    if (r0 == 0 && pworker && pworker->copy && pworker->copy(pworker->copy_src, r) < 0) {
        j->why = "worker text export"; return j->rc = -1;
    }
    uint8_t *cur = e->kshadow[r][e->kcur[r]], *prev = e->kshadow[r][e->kcur[r] ^ 1];
    /* rank r's plan exists only after the publish above */
    const Dsv41Plan *p = early ? &e->tmpl : &e->plan[r];
    if (dsv41_kargs_build_range(p, &e->arena, &e->bind[r], cur, e->kargs_cap, e->off[r], e->grid[r], r0, r1, &j->unbuilt, &j->why))
        return j->rc = -4;
    const uint64_t td = en_ns();
    /* copy the changed lines (runs merged) to the device copy, which holds prev over kshadow_used */
    const uint32_t ks = dsv41_kernels[p->l[p->n - 1].kernel].karg_size;
    const uint64_t used = (e->off[r][p->n - 1] + (uint64_t)(ks ? ks : 1) + 63) & ~63ull, same = e->kshadow_used[r];
    /* blocks are whole 64-byte lines, so the two parts of a split step never share one */
    const uint64_t from = r0 ? e->off[r][r0] + 64u * (EN_SPLIT_MUT == 1) : 0, to = early ? e->off[r][r1] : used;
    if ((from | to) & 63) { j->why = "kernarg part not on a line"; return j->rc = -4; }
    uint64_t run = UINT64_MAX;
    for (uint64_t o = from; o <= to; o += 64) {
        const int diff = o < to && (o >= same || line_differs(cur + o, prev + o));
        if (diff && run == UINT64_MAX) run = o;
        if (diff && o < same && same_tmpl) {   /* same template: attribute the line to its launch (stats) */
            uint32_t lo = 0, hi = p->n - 1;
            while (lo < hi) { const uint32_t mid = (lo + hi + 1) / 2; if (e->off[r][mid] <= o) lo = mid; else hi = mid - 1; }
            if (p->l[lo].kernel < K_COUNT) j->kdiff[p->l[lo].kernel]++;
        }
        if (!diff && run != UINT64_MAX) {
            memcpy(e->kargs[r] + run, cur + run, o - run);
            j->copied += o - run;
            run = UINT64_MAX;
        }
    }
    if (!early) {                              /* the step is complete on the device */
        e->kshadow_used[r] = (uint32_t)used;
        e->kcur[r] ^= 1;                       /* per rank: an error on a later rank keeps this one right */
    }
    j->built = to - from;
    j->ns_diff = en_ns() - td;
    return j->rc = 0;
}

/* Target prologue and epilogue use layer 40. Draft uses 40..43.
 * Keep the modulo rule for any extended caller-supplied plan as well. */
static inline size_t code_offset(const Dsv41Engine *e, const Dsv41EngineKernel *k, const Dsv41Launch *l) {
    if (e->code_copies <= 1) return 0;
    return k->code_stride * (l->layer < PL_LAYERS + 4 ? e->code_slot[l->layer] : l->layer % e->code_copies);
}

#if defined(SV_DRY) || defined(FAKE_KFD)
/* rank r's packets in plan order on its own GPU's queue (TP4: one rank per GPU), with the per-launch
 * barrier decisions of e->enq_bar (0 skip, 1 barrier, 2 no barrier, 3 Lamport with both fences). Only the fake
 * queues support this worker mode. A real reservation can publish all queues. */
static void enqueue_rank(Dsv41Engine *e, int r, uint32_t first, uint32_t last, int cont, EnRankJob *j) {
    const Dsv41Plan *P0 = e->step_plan;
    const int gpu = dsv41_engine_gpu(e, r);
    int first_pkt = !cont;                         /* cont: the range's SYSTEM acquire is already in the queue */
    j->enq = j->skip = 0;
    for (uint32_t i = first; i < last; ++i) {
        if (!e->enq_bar[i]) { j->skip++; continue; }
        const Dsv41Launch *l = &P0->l[i];
        const Dsv41EngineKernel *k = e->step_kern[i];
        const uint32_t g = e->grid[r][i];
        void *ka = e->kargs[r] + e->off[r][i];
        if (!k->code[gpu]) { j->skip++; continue; }
        const uint32_t blk = l->block | (l->cluster > 1 ? (uint32_t)l->cluster << 16 : 0u);   /* runtime: bits 16..23 */
        void *code = (uint8_t *)k->code[gpu] + code_offset(e, k, l);
        if (first_pkt) kfd_mgpu_enqueue_sys(gpu, code, ka, g * l->block, blk, k->lds);
        else if (e->enq_bar[i] == 1) kfd_mgpu_enqueue(gpu, code, ka, g * l->block, blk, k->lds);
        else if (e->enq_bar[i] == 3) kfd_mgpu_enqueue_lamport(gpu, code, ka, g * l->block, blk, k->lds);
        else kfd_mgpu_enqueue_nobar(gpu, code, ka, g * l->block, blk, k->lds);
        first_pkt = 0;
        j->enq++;
    }
}
#endif

/* the profiler's dispatch hook shares state across GPUs: enqueue serially while it is attached */
extern uint32_t g_prof_on __attribute__((weak));
static int prof_attached(void) { return &g_prof_on != NULL && g_prof_on; }

static void rank_stats(Dsv41Engine *e, const EnRankJob *j) {
    e->karg_bytes_built += j->built; e->karg_bytes_copied += j->copied; e->ns_kdiff += j->ns_diff;
    for (int k = 0; k < K_COUNT; ++k) e->kdiff_lines[k] += j->kdiff[k];
}

static void *en_worker(void *arg) {
    EnWorker *w = arg;
    EnPool *p = w->pool;
    uint32_t seen = 0;
    if (p->spin_ns) prctl(PR_SET_TIMERSLACK, 1000ul);   /* naps of an idle server end on time */
    for (;;) {
        uint32_t g;
        unsigned spins = 0;
        const uint64_t until = p->spin_ns ? en_ns() + p->spin_ns : 0;
        while ((g = atomic_load_explicit(&p->gen, memory_order_acquire)) == seen) {
            if (atomic_load_explicit(&p->stop, memory_order_relaxed)) return NULL;
            if (++spins < 100000) __builtin_ia32_pause();          /* a few ms: the gap between steps */
            /* spin until the deadline: a nap here can end after the next job has started */
            else if (until && ((spins & 255) || en_ns() < until)) __builtin_ia32_pause();
            else { const struct timespec ts = {0, 50000}; nanosleep(&ts, NULL); }   /* idle server */
        }
        seen = g;
#if defined(SV_DRY) || defined(FAKE_KFD)
        if (p->job) enqueue_rank(p->e, w->rank, p->first, p->last, p->cont, &p->rk[w->rank]);
        else
#endif
            kargs_rank(p->e, w->rank, p->same_tmpl, p->first, p->last, p->early, &p->rk[w->rank]);
        __builtin_ia32_sfence();   /* drain this core's write-combining buffers (BAR kernargs, AQL ring) first */
        atomic_fetch_add_explicit(&p->done, 1, memory_order_release);
    }
}

int dsv41_engine_threads(Dsv41Engine *e, int on) {
    EnPool *p = e->pool;
    if (p && !on) {
        atomic_store(&p->stop, 1);
        for (int i = 0; i < EN_RANKS - 1; ++i) pthread_join(p->th[i], NULL);
        free(p); e->pool = NULL;
    }
    if (!e->pool && on) {
        p = calloc(1, sizeof *p);
        if (!p) return -1;
        p->e = e;
        const char *su = getenv("DSV41_WORKER_SPIN_US");   /* opt-in: 0 (default) naps after ~100000 pauses */
        const long us = su ? atol(su) : 0;
        p->spin_ns = us > 0 ? (uint64_t)(us < 1000000 ? us : 1000000) * 1000u : 0;
        /* pin: the caller stays on its core, workers on the next physical cores (never an SMT sibling of the
         * caller, whose spinning would slow it); off with DSV41_NO_PIN */
        const int pin = !getenv("DSV41_NO_PIN"), ncpu = (int)sysconf(_SC_NPROCESSORS_ONLN), c0 = sched_getcpu();
        int cores[EN_RANKS], nc = 0;
        cpu_set_t allowed;   /* only CPUs this process may use (taskset / cpuset) */
        if (pin && c0 >= 0 && ncpu > 2 * EN_RANKS && !sched_getaffinity(0, sizeof allowed, &allowed)) {
            for (int c = c0; nc < EN_RANKS && c < c0 + ncpu; ++c) {
                const int cpu = c % ncpu;
                if (!CPU_ISSET(cpu, &allowed)) continue;
                char path[96]; int first = -1;
                snprintf(path, sizeof path, "/sys/devices/system/cpu/cpu%d/topology/core_id", cpu);
                FILE *f = fopen(path, "r");
                if (!f || fscanf(f, "%d", &first) != 1) { if (f) fclose(f); break; }
                fclose(f);
                int dup = 0;   /* one cpu per physical core */
                for (int k = 0; k < nc; ++k) {
                    snprintf(path, sizeof path, "/sys/devices/system/cpu/cpu%d/topology/core_id", cores[k]);
                    int id = -2; FILE *g = fopen(path, "r");
                    if (g) { if (fscanf(g, "%d", &id) != 1) id = -2; fclose(g); }
                    dup |= id == first;
                }
                if (!dup) cores[nc++] = cpu;
            }
        }
        if (nc == EN_RANKS) {
            cpu_set_t cs; CPU_ZERO(&cs); CPU_SET(cores[0], &cs);
            pthread_setaffinity_np(pthread_self(), sizeof cs, &cs);
        }
        for (int i = 0; i < EN_RANKS - 1; ++i) {
            p->w[i] = (EnWorker){p, i + 1};
            if (pthread_create(&p->th[i], NULL, en_worker, &p->w[i])) {
                atomic_store(&p->stop, 1);
                for (int k = 0; k < i; ++k) pthread_join(p->th[k], NULL);
                free(p); return -1;
            }
            if (nc == EN_RANKS) {
                cpu_set_t cs; CPU_ZERO(&cs); CPU_SET(cores[i + 1], &cs);
                pthread_setaffinity_np(p->th[i], sizeof cs, &cs);
            }
        }
        e->pool = p;
    }
    return 0;
}

#if defined(SV_DRY) || defined(FAKE_KFD)
/* fill the 4 queues with launches [first, last), one rank per thread; returns after every rank is done. No
 * doorbell here: kfd_mgpu_kick_all reads the write pointers of all queues, so only this thread may ring, and only
 * while no worker writes packets. */
static void pool_enqueue(Dsv41Engine *e, uint32_t first, uint32_t last, int cont, uint32_t *enq, uint32_t *skip) {
    EnPool *ep = e->pool;
    ep->job = 1; ep->first = first; ep->last = last; ep->cont = cont;
    atomic_store_explicit(&ep->done, 0, memory_order_relaxed);
    atomic_fetch_add_explicit(&ep->gen, 1, memory_order_release);
    enqueue_rank(e, 0, first, last, cont, &ep->rk[0]);
    while (atomic_load_explicit(&ep->done, memory_order_acquire) != (uint32_t)e->n_rank - 1) __builtin_ia32_pause();
    ep->job = 0;
    for (int r = 0; r < e->n_rank; ++r) { *enq += ep->rk[r].enq; *skip += ep->rk[r].skip; }
}
#endif

#if !defined(SV_DRY) && !defined(FAKE_KFD)
/* Reserve may kick every GPU while another worker is filling a packet.
 * Keep the host workers for argument preparation only. */
static int par_refused(const Dsv41Engine *e, const char **why) {
    if (e && e->par_enqueue) { *why = "parallel enqueue requires fake KFD"; return 1; }
    return 0;
}
#else
static int par_refused(const Dsv41Engine *e, const char **why) { (void)e; (void)why; return 0; }
#endif

/* kernels whose workgroups wait for each other need their queue barriers */
static int step_guard(const Dsv41Engine *e, const char **why) {
    if (e && dsv41_draft_loop_mode() && e->n_gpu != EN_RANKS && !e->allow_missing) { *why = "the draft loop needs four GPUs"; return -1; }
    if (e && (dsv41_par_mask() & PL_PAR_ENGRAM) && e->split_layer == 1) { *why = "DSV41_PAR bit 4 moves Engram into layer 0: use DSV41_SPLIT_LAYER=2"; return -1; }
    if (!e || !e->overlap) return 0;
    if (dsv41_draft_loop_mode()) { *why = "the draft loop needs its queue barrier: the overlap mode must be off"; return -1; }
    if (dsv41_select96_enabled()) { *why = "select96 needs its queue barriers: the overlap mode must be off"; return -1; }
    if (dsv41_select1_enabled()) { *why = "select1 needs its queue barriers: the overlap mode must be off"; return -1; }
    if (dsv41_moe_mono_enabled()) { *why = "moe_mono needs its queue barriers: the overlap mode must be off"; return -1; }
    return 0;
}

/* build (and publish) the kernargs of launches [r0, r1) on every rank: ranks 1..3 on the workers, rank 0 here */
static int step_kargs(Dsv41Engine *e, int same_tmpl, uint32_t r0, uint32_t r1, int early, uint32_t *unb_max, const char **why) {
    EnPool *pool = e->pool;
    if (pool) {
        pool->same_tmpl = same_tmpl; pool->job = 0; pool->first = r0; pool->last = r1; pool->early = early;
        atomic_store_explicit(&pool->done, 0, memory_order_relaxed);
        atomic_fetch_add_explicit(&pool->gen, 1, memory_order_release);
        pool->rk[0].rc = kargs_rank(e, 0, same_tmpl, r0, r1, early, &pool->rk[0]);
        while (atomic_load_explicit(&pool->done, memory_order_acquire) != (uint32_t)e->n_rank - 1) __builtin_ia32_pause();
        for (int r = 0; r < e->n_rank; ++r) rank_stats(e, &pool->rk[r]);
        for (int r = 0; r < e->n_rank; ++r) if (pool->rk[r].rc) { *why = pool->rk[r].why; return -4; }
        for (int r = 0; r < e->n_rank; ++r) if (pool->rk[r].unbuilt > *unb_max) *unb_max = pool->rk[r].unbuilt;
    } else {
        for (int r = 0; r < e->n_rank; ++r) {
            EnRankJob j;
            const int rr = kargs_rank(e, r, same_tmpl, r0, r1, early, &j);
            rank_stats(e, &j);
            if (rr) { *why = j.why; return -4; }
            if (j.unbuilt > *unb_max) *unb_max = j.unbuilt;
        }
    }
    return 0;
}

static unsigned step_lp_mask(const Dsv41Engine *e, uint32_t M) {
    return e->lamport_mask && !(e->overlap && e->n_gpu == EN_RANKS) && e->n_gpu == EN_RANKS && !e->allow_missing &&
        !prof_attached() && !(e->tmpl.flags & (PL_SEED_HEAD | PL_MID_PREFILL)) && M <= PL_MAX_M ? e->lamport_mask : 0;
}
/* a full step: stage the results after every launch of the queue */
static uint32_t enqueue_readback(Dsv41Engine *e) {
    if (!e->rb_stage[0]) return 0;
    for (int r = 0; r < e->n_rank; ++r) {
        const int gpu = dsv41_engine_gpu(e, r);
        kfd_mgpu_enqueue(gpu, e->rb_code[gpu], e->rb_args[r], e->rb_nseg * 256, 256, 0);
    }
    return (uint32_t)e->n_rank;
}

#if defined(SV_DRY) || defined(FAKE_KFD)
/* DSV41_PAR: launches that may start while earlier ones still run. All of these finish on their own (no workgroup
 * waits for another launch, another workgroup or another GPU), so they cannot starve the launch they join, whose
 * workgroups are all placed before them. */
#ifndef EN_PAR_MUT
#define EN_PAR_MUT 0      /* test mutants, see test_split.c */
#endif
static int en_par_kind(const Dsv41Launch *l) {
    if (l->cluster > 1 || l->lamport_slot != 0xFFFF || !l->M || l->M > 48) return 0;   /* dkv: 3 x 16 rows */
    switch (l->kernel) {
    case K_CSA2: case K_INDEX_KEY: case K_INDEX_IQW: return PL_PAR_INDEX;
    case K_DNORM: case K_DKV: return PL_PAR_DRAFT;
    case K_EMBED: return l->layer >= PL_LAYERS ? PL_PAR_DRAFT : 0;
    case K_ENGRAM_GATHER: return PL_PAR_ENGRAM;
    case K_GEMM_M1: case K_GEMM_K16:
        return l->epi ? 0 : l->wt == W_COMP ? PL_PAR_INDEX : l->wt == W_DPROJ || l->wt == W_DKV ? PL_PAR_DRAFT : l->wt == W_ENG_WKV ? PL_PAR_ENGRAM : 0;
    default: return 0;
    }
}
/* may others join this launch? Not cluster launches, inbox producers and consumers, or the single launches whose
 * workgroups wait for each other */
static int en_par_lead(const Dsv41Launch *l) {
    return l->cluster <= 1 && l->lamport_slot == 0xFFFF && l->kernel != K_SELECT1 && l->kernel != K_SELECT96 && l->kernel != K_MOE_MONO && l->kernel != K_DRAFT_LOOP;
}

/* e->enq_bar of [first, last) for enqueue_rank; the first packet of the range always has a barrier */
static uint32_t step_bars(Dsv41Engine *e, uint32_t first, uint32_t last, int overlap, unsigned lp_mask,
                          uint8_t hz_rd[B_COUNT], uint8_t hz_wr[B_COUNT]) {
    const Dsv41Plan *P0 = e->step_plan;
    uint32_t bars = 0;
    int any = 0, open = 0;                       /* open: the launches since the last barrier accept another one */
    const Dsv41Launch *tail = P0->n ? &P0->l[P0->n - 1] : NULL;
    const int par = !overlap && tail && dsv41_kernel_ends_decode(tail->kernel) && P0->l[0].M <= 16 ? dsv41_par_mask() : 0;
    for (uint32_t i = first; i < last; ++i) {
        const Dsv41Launch *l = &P0->l[i];
        if (!e->grid[0][i] || !e->step_kern[i]->code[0]) { e->enq_bar[i] = 0; continue; }
        const int lp = lp_mask && any && en_lp_at(P0, e->grid[0], i, first, lp_mask);
        int ov = 0;
        if (par) {   /* hz: buffers of every launch since the last barrier */
            const int hit = dsv41_engine_needs_barrier(l, hz_rd, hz_wr);
            ov = !lp && any && open && (!hit || EN_PAR_MUT == 1) && ((en_par_kind(l) & par) || EN_PAR_MUT == 2);
            if (!ov) {
                memset(hz_rd, 0, B_COUNT); memset(hz_wr, 0, B_COUNT);
                (void)dsv41_engine_needs_barrier(l, hz_rd, hz_wr);
                open = !lp && en_par_lead(l);
            }
            e->par_launches += ov;
        }
        e->lp_launches += lp != 0;
        e->lp_cluster += lp && P0->l[i - 1].cluster > 1;
        const int bar = !lp && !ov && (!overlap || dsv41_engine_needs_barrier(l, hz_rd, hz_wr) || !any);
        e->enq_bar[i] = bar ? 1 : lp || ov ? 3 : 2;
        bars += bar; any = 1;
    }
    return bars;
}
#endif

static int step_check(Dsv41Engine *e, uint32_t first, uint32_t last, uint32_t per_gpu[EN_RANKS], const char **why) {
    const Dsv41Plan *P0 = e->step_plan;
    /* every launch of the range, every rank: explicit built status, same grid on all ranks (the
     * collectives need the same schedule everywhere), code present when it will run */
    uint32_t unb_range = 0;
    uint8_t kbuilt[K_COUNT];                     /* the answer depends on the kernel id and the binds only */
    for (int k = 0; k < K_COUNT; ++k) {
        kbuilt[k] = 1;
        for (int r = 0; r < e->n_rank; ++r) kbuilt[k] &= dsv41_kargs_built(&e->bind[r], k) != 0;
    }
    for (uint32_t i = first; i < last; ++i) {
        const Dsv41Launch *l = &P0->l[i];
        const Dsv41EngineKernel *ek = e->step_kern[i] = ekern(e, l);
        const int built = kbuilt[l->kernel];
        unb_range += !built;
        e->select1_launches += l->kernel == K_SELECT1;
        e->select96_launches += l->kernel == K_SELECT96;
        for (int r = 0; r < e->n_rank; ++r) {
            const int g = dsv41_engine_gpu(e, r);
            if (e->grid[r][i] != e->grid[0][i]) { *why = "ranks disagree on a launch grid"; return -8; }
            /* only CSA2 may skip for a step; index_step drops zero-work groups, so any other built
             * launch with grid 0 means a binder was left unset */
            if (built && !e->grid[r][i] && l->kernel != K_CSA2) { *why = "built launch with grid 0"; return -12; }
            if (built && e->grid[r][i] && !ek->code[g] && !e->allow_missing) {
                *why = dsv41_launch_gu_bn96(l) ? "MoE GU BN96 launch without k_dsv41_moe_gu_m16_bn96_k8.bin"
                     : dsv41_launch_gu_mid(l) ? "MoE GU mid launch without k_dsv41_moe_gu_w4a8_mid_tile.bin"
                     : dsv41_launch_seam_wide(l) ? "seam launch without its _tg8w_push / _tg16w_push blob"
                     : dsv41_launch_tg4c(l) ? "seam tg4c launch without the _tg4c_push blob"
                     : dsv41_launch_tg1(l) ? "seam tg1 launch without the _tg1 blob"
                     : dsv41_launch_tg2(l) ? "seam tg2 launch without the _tg2 blob"
                     : dsv41_launch_kv4(l) ? "KV4 launch without the _kv4 blob"
                     : dsv41_launch_tg16(l) ? "seam tg16 launch without the _tg16_push blob"
                     : dsv41_launch_tg8(l) ? "seam tg8 launch without the _tg8_push blob"
                     : dsv41_launch_big(l) ? "big step without the _big blob" : "active launch without a loaded blob";
                return -9;
            }
            per_gpu[g] += e->grid[r][i] && ek->code[g];
        }
    }
    if (unb_range && !e->allow_missing) { *why = "launches without a kernarg builder"; return -6; }
    return 0;
}

int dsv41_engine_step_range(Dsv41Engine *e, uint32_t M, uint32_t first, uint32_t last, const char **why) {
    static const char *sink;
    if (!why) why = &sink;
    if (step_guard(e, why)) return -2;
    if (par_refused(e, why)) return -14;
    const int rc = dsv41_engine_prepare(e, M, why);
    if (rc) return rc;
    const Dsv41Plan *P0 = &e->plan[0];
    if (last > P0->n) last = P0->n;
    if (first >= last) { *why = "empty launch range"; return -7; }
    uint32_t unb_max = 0;
    uint64_t t0 = en_ns();
    const int same_tmpl = e->tmpl_builds == e->tmpl_builds_seen;
    if (same_tmpl) e->kdiff_steps_same++; else e->kdiff_steps_rebuilt++;
    if (step_kargs(e, same_tmpl, 0, PL_MAX_LAUNCH, 0, &unb_max, why)) return -4;
    e->ix_publish_pending = 0;
    e->tmpl_builds_seen = e->tmpl_builds;
    const uint64_t t1 = en_ns();
    e->ns_kargs += t1 - t0;
    uint32_t per_gpu[EN_RANKS] = {0};
    e->step_plan = P0;
    const int crc = step_check(e, first, last, per_gpu, why);
    if (crc) return crc;
    for (int g = 0; g < e->n_gpu; ++g)
        if (per_gpu[g] + (e->pre_step ? EN_PRE_PKTS : 0) + (e->rb_stage[0] ? EN_RANKS : 0) > EN_RING_PKTS / 2) { *why = "step does not fit half the AQL ring"; return -5; }
    /* plan order on every queue; one queue per GPU, so a seam spinning on its inbox never blocks a
     * peer's push (that push only waits for earlier launches of its own queue). The first packet of
     * every GPU gets a SYSTEM acquire, so host writes (inputs, kargs, CSR) are seen. */
    uint32_t enq = 0, skip = 0, bars = 0;
    int first_pkt[EN_RANKS] = {1, 1, 1, 1};
    if (e->pre_step) e->pre_step(e->pre_step_ctx);
    const int overlap = e->overlap && e->n_gpu == EN_RANKS;   /* virtual ranks share a queue: always barrier */
    uint8_t hz_rd[B_COUNT] = {0}, hz_wr[B_COUNT] = {0};
    static int ktime_on = -1; if (ktime_on < 0) { const char *c = getenv("DSV41_KTIME"); ktime_on = c && atoi(c) > 0; }
    const unsigned lp_mask = ktime_on ? 0 : step_lp_mask(e, M);
    static int early_kick = -1;
    if (early_kick < 0) { const char *c = getenv("DSV41_EARLY_KICK"); early_kick = c ? atoi(c) : 0; if (early_kick < 0) early_kick = 0; }
#if defined(SV_DRY) || defined(FAKE_KFD)
    EnPool *ep = e->pool;
    if (ep && e->par_enqueue && e->n_gpu == EN_RANKS && !prof_attached() && !ktime_on) {
        /* decide barriers once (same schedule on every rank, checked above), then fill the 4 queues */
        bars = step_bars(e, first, last, overlap, lp_mask, hz_rd, hz_wr);
        uint32_t at = first;
        if (early_kick && (uint32_t)early_kick < last - first) {   /* same rule as the serial loop below */
            pool_enqueue(e, first, first + (uint32_t)early_kick, 0, &enq, &skip);
            if (enq) { kfd_mgpu_kick_all(); e->early_kicks++; }
            at = first + (uint32_t)early_kick;
        }
        pool_enqueue(e, at, last, enq != 0, &enq, &skip);
        first = last;   /* done: skip the serial loop */
    }
#endif
    /* DSV41_EARLY_KICK=N (off by default, GPU A/B first): ring the doorbells once after the first N launches
     * of the range, so the GPUs start while this thread writes the remaining packets. Safe: every kernarg of
     * the step is in device memory before the first packet, headers are release-stored last, and
     * kfd_mgpu_kick_all only publishes packets written since the last kick. */
    const uint32_t kick_at = (early_kick && !ktime_on) ? first + (uint32_t)early_kick : UINT32_MAX;
    /* DSV41_KTIME_M / DSV41_KTIME_NTH: profile the NTH step (default 5) whose first launch has M rows
     * (default 96); every range of that step is timed, as before */
    static uint32_t kt_seen_m96 = 0, kt_m = 0, kt_nth = 0;
    if (!kt_m) {
        const char *c = getenv("DSV41_KTIME_M"), *d = getenv("DSV41_KTIME_NTH");
        kt_m = c && atoi(c) > 0 ? (uint32_t)atoi(c) : 96u;
        kt_nth = d && atoi(d) > 0 ? (uint32_t)atoi(d) : 5u;
    }
    const uint32_t step_M = (last > first) ? P0->l[first].M : 0u;
    int do_kt = 0;
    if (ktime_on && step_M == kt_m && kt_seen_m96 < kt_nth) {
        ++kt_seen_m96;
        if (kt_seen_m96 == kt_nth) do_kt = 1;
    }
    uint64_t kt_ns[K_COUNT] = {0}, kt_cnt[K_COUNT] = {0};
    if (do_kt) { if (kfd_mgpu_sync_all() < 0) { *why = "ktime pre-sync failed"; return -13; } }
    for (uint32_t i = first; i < last; ++i) {
        uint64_t kt_t0 = do_kt ? en_ns() : 0;
        if (i == kick_at) { kfd_mgpu_kick_all(); e->early_kicks++; }
        const Dsv41Launch *l = &P0->l[i];
        const Dsv41EngineKernel *k = e->step_kern[i];
        if (!e->grid[0][i] || !k->code[0]) { skip += e->n_rank; continue; }   /* same on all ranks (checked) */
        const int lp = lp_mask && !first_pkt[0] && en_lp_at(P0, e->grid[0], i, first, lp_mask);
        const int bar = !lp && (!overlap || dsv41_engine_needs_barrier(l, hz_rd, hz_wr) || first_pkt[0]);
        e->lp_launches += lp != 0;
        e->lp_cluster += lp && P0->l[i - 1].cluster > 1;
        bars += bar;
        const size_t off = code_offset(e, k, l);
        for (int r = 0; r < e->n_rank; ++r) {
            const uint32_t g = e->grid[r][i];
            const int gpu = dsv41_engine_gpu(e, r);
            void *ka = e->kargs[r] + e->off[r][i];
            if (!k->code[gpu]) { ++skip; continue; }   /* fake-kfd tests only (GPU mode refused it above) */
            const uint32_t blk = l->block | (l->cluster > 1 ? (uint32_t)l->cluster << 16 : 0u);
            void *code = (uint8_t *)k->code[gpu] + off;
            if (first_pkt[gpu]) kfd_mgpu_enqueue_sys(gpu, code, ka, g * l->block, blk, k->lds);
            else if (bar) kfd_mgpu_enqueue(gpu, code, ka, g * l->block, blk, k->lds);
            else if (lp) kfd_mgpu_enqueue_lamport(gpu, code, ka, g * l->block, blk, k->lds);
            else kfd_mgpu_enqueue_nobar(gpu, code, ka, g * l->block, blk, k->lds);
            first_pkt[gpu] = 0;
            ++enq;
        }
        if (do_kt) {
            if (kfd_mgpu_sync_all() < 0) { *why = "ktime launch sync failed"; return -13; }
            const uint64_t dt = en_ns() - kt_t0;
            kt_ns[l->kernel] += dt;
            kt_cnt[l->kernel] += 1;
            /* DSV41_KTIME_LIST=k1,k2,...: also one line per launch of these kernel ids */
            static int kl_init = 0; static uint64_t kl_mask = 0;
            if (!kl_init) {
                kl_init = 1;
                const char *c = getenv("DSV41_KTIME_LIST");
                while (c && *c) {
                    char *end;
                    const long v = strtol(c, &end, 10);
                    if (end == c) break;
                    if (v >= 0 && v < 64) kl_mask |= 1ull << v;
                    c = *end == ',' ? end + 1 : end;
                }
            }
            if (l->kernel < 64 && (kl_mask >> l->kernel & 1))
                fprintf(stderr, "  KTIME_LAUNCH M=%-4u i=%-4u k=%-2u layer=%-2u round=%-2u wl=%-2u grid=%-6u M_l=%-4u %8.2f us\n",
                        step_M, i, l->kernel, l->layer, l->round, l->wl, e->grid[0][i], l->M, dt / 1e3);
        }
    }
    if (do_kt) {
        uint64_t tot = 0;
        for (int kk = 0; kk < K_COUNT; ++kk) tot += kt_ns[kk];
        fprintf(stderr, "\n=== DSV41_KTIME STEP M=%u (total synced %.3f ms, n_launches=%u) ===\n", step_M, tot / 1e6, last - first);
        for (int kk = 0; kk < K_COUNT; ++kk) {
            if (!kt_cnt[kk]) continue;
            const char *nm = dsv41_kernels[kk].blob ? dsv41_kernels[kk].blob : "hook";
            fprintf(stderr, "  KTIME M=%-4u k=%-2d %-36s cnt=%-4llu total=%7.3f ms (%5.1f%%) avg=%7.2f us\n",
                    step_M, kk, nm, (unsigned long long)kt_cnt[kk],
                    kt_ns[kk] / 1e6, tot ? 100.0 * kt_ns[kk] / tot : 0.0, kt_ns[kk] / 1e3 / kt_cnt[kk]);
        }
        fflush(stderr);
    }
    e->last_barriers = bars;
    if (last == P0->n) enq += enqueue_readback(e);
    kfd_mgpu_kick_all();   /* doorbells; the caller syncs before the next step (one step in flight) */
    e->ns_enqueue += en_ns() - t1;
    e->last_enqueued = enq;
    e->last_skipped = skip;
    e->last_unbuilt = unb_max;
    return 0;
}

/* DSV41_SPLIT_LAYER=1|2 (opt-in): start the GPUs before the step is fully built.
 *   part A: launches before layer N. Built from the template, enqueued on all queues, doorbell.
 *   part B: the rest. Index plan, index publish, kernargs, enqueue, doorbell, while the GPUs run part A.
 * Why this is safe:
 * - No launch before layer 2 reads an index plan, tile, CSA2 table or index binding, so N <= 2 and part A needs none
 *   of what part B writes. Part B checks that the final plan starts with the template's part A launches.
 * - Part A ends at a layer boundary and is on all 4 queues before the first doorbell, so every push a part A seam
 *   polls for is already queued on its peer. Part B starts with a barrier, never with an overlapped launch.
 * - Part B writes only kernarg lines from its own first block on, and index buffers that part A does not read. Its
 *   first packet on every queue has a SYSTEM acquire, so the GPU sees them.
 * - An error after the first doorbell leaves pushes that nothing consumes. The queues are drained once and every
 *   later step is refused; the server stops on any step error already. */
static int step_split(Dsv41Engine *e, uint32_t M, const char **why) {
    static int ktime_on = -1; if (ktime_on < 0) { const char *c = getenv("DSV41_KTIME"); ktime_on = c && atoi(c) > 0; }
    if (step_guard(e, why)) return -2;
    if (par_refused(e, why)) return -14;
#if defined(SV_DRY) || defined(FAKE_KFD)
    const uint64_t t_in = en_ns();
#endif
    int rc = prepare_template(e, M, why);
    if (rc) return rc;
    uint32_t s = 0;
    while (s < e->tmpl.n && !(e->tmpl.l[s].layer >= e->split_layer && e->tmpl.l[s].layer < PL_LAYERS)) ++s;
    if (!e->pool || !e->par_enqueue || e->n_gpu != EN_RANKS || prof_attached() || ktime_on || !s || s >= e->tmpl.n) {
        e->split_fallback++;
        return dsv41_engine_step_range(e, M, 0, PL_MAX_LAUNCH, why);
    }
#if defined(SV_DRY) || defined(FAKE_KFD)
    _Static_assert(PL_MAX_LAUNCH + EN_PRE_PKTS + 1 <= EN_RING_PKTS / 2, "a whole step fits half the ring");
    const int same_tmpl = e->tmpl_builds == e->tmpl_builds_seen, overlap = e->overlap;
    const unsigned lp_mask = step_lp_mask(e, M);
    if (same_tmpl) e->kdiff_steps_same++; else e->kdiff_steps_rebuilt++;
    uint32_t unb_max = 0, enq = 0, skip = 0, per_gpu[EN_RANKS] = {0};
    uint8_t hz_rd[B_COUNT] = {0}, hz_wr[B_COUNT] = {0};
    /* part A */
    uint64_t t0 = en_ns(), t1;
    e->step_plan = &e->tmpl;
    rc = step_kargs(e, same_tmpl, 0, s, 1, &unb_max, why);
    if (!rc) rc = step_check(e, 0, s, per_gpu, why);
    if (rc) {   /* nothing is queued: a retry is fine, but some device lines are newer than the shadows */
        if (EN_SPLIT_MUT != 3) for (int r = 0; r < e->n_rank; ++r) e->kshadow_used[r] = 0;
        return rc;
    }
    t1 = en_ns(); e->ns_kargs += t1 - t0; t0 = t1;
    if (e->pre_step) e->pre_step(e->pre_step_ctx);
    uint32_t bars = step_bars(e, 0, s, overlap, lp_mask, hz_rd, hz_wr);
    pool_enqueue(e, 0, s, 0, &enq, &skip);
    kfd_mgpu_kick_all();
    e->split_steps++;
    e->last_split_at = s;
    t1 = en_ns(); e->ns_enqueue += t1 - t0; e->ns_split_a += t1 - t_in;
    /* part B */
    rc = prepare_index(e, why);
    const Dsv41Plan *P0 = &e->plan[0];
    if (!rc && (P0->n <= s || memcmp(P0->l, e->tmpl.l, s * sizeof P0->l[0]))) { *why = "the index plan changed part A"; rc = -8; }
    t0 = en_ns();
    if (!rc) rc = step_kargs(e, same_tmpl, s, PL_MAX_LAUNCH, 0, &unb_max, why);
    e->step_plan = P0;
    if (!rc) rc = step_check(e, s, P0->n, per_gpu, why);
    if (rc) {
        for (int r = 0; r < e->n_rank; ++r) e->kshadow_used[r] = 0;
        if (EN_SPLIT_MUT != 5) e->split_dead = 1;
        if (kfd_mgpu_sync_all() < 0) *why = "split step error, then the drain timed out";
        return rc;
    }
    e->ix_publish_pending = 0;
    e->tmpl_builds_seen = e->tmpl_builds;
    t1 = en_ns(); e->ns_kargs += t1 - t0; t0 = t1;
    memset(hz_rd, 0, sizeof hz_rd); memset(hz_wr, 0, sizeof hz_wr);   /* part B starts with a barrier */
    bars += step_bars(e, s, P0->n, overlap, lp_mask, hz_rd, hz_wr);
    pool_enqueue(e, s, P0->n, EN_SPLIT_MUT == 2, &enq, &skip);
    enq += enqueue_readback(e);
    kfd_mgpu_kick_all();
    e->ns_enqueue += en_ns() - t0;
    e->last_barriers = bars; e->last_enqueued = enq; e->last_skipped = skip; e->last_unbuilt = unb_max;
#endif
    return 0;
}

void dsv41_engine_fini(Dsv41Engine *e) {
    dsv41_engine_threads(e, 0);
    free_shadows(e);
    kfd_mgpu_fini();
}
