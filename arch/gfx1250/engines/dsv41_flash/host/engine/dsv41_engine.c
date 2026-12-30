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
    if (dsv41_launch_push_st16(l)) return &e->kern_push_st16;   /* before push_nt: it has the hint too */
    const int small_nt = dsv41_launch_wob_small_nt(l);
    if (small_nt) return &e->kern_wob_small_nt[small_nt - 1];
    if (dsv41_launch_wob_line(l)) return &e->kern_wob_line;
    const int nt = dsv41_launch_push_nt(l);
    if (nt) return &e->kern_push_nt[nt - 1];
    if (dsv41_launch_sel2_filter_w3_q22(l)) return &e->kern_sel2_filter_w3_q22;
    if (dsv41_launch_sel2_filter_w3(l)) return &e->kern_sel2_filter_w3;
    if (dsv41_launch_sel2_root_w3(l)) return &e->kern_sel2_root_w3;
    if (dsv41_launch_sel2_filter_v4(l)) return &e->kern_sel2_filter_v4;
    if (dsv41_launch_sel2_root_v4(l)) return &e->kern_sel2_root_v4;
    if (dsv41_launch_moe_gu_r32(l)) return &e->kern_moe_gu_r32;
    if (dsv41_launch_moe_gu_v6c_s2nb2(l)) return &e->kern_moe_gu_v6c_s2nb2;
    if (dsv41_launch_moe_gu_v6c_s1nb3(l)) return &e->kern_moe_gu_v6c_s1nb3;
    if (dsv41_launch_moe_gu_v6c_s2nb3(l)) return &e->kern_moe_gu_v6c_s2nb3;
    if (dsv41_launch_moe_gu_v5_nb3(l)) return &e->kern_moe_gu_v5_nb3;
    if (dsv41_launch_moe_gu_v5_nb2(l)) return &e->kern_moe_gu_v5_nb2;
    if (dsv41_launch_moe_gu_v4(l)) return &e->kern_moe_gu_v4;
    if (dsv41_launch_scorer_mqa(l)) return &e->kern_scorer_mqa;
    if (dsv41_launch_h32_v4(l)) return &e->kern_h32_v4;
    const int rt_sort4 = dsv41_launch_router_sort4(l);
    if (rt_sort4) return rt_sort4 == 4 ? &e->router_r4_sort4 : &e->router_p_sort4;
    const int rt_m1024 = dsv41_launch_router_m1024(l);
    if (rt_m1024) return rt_m1024 == 4 ? &e->router_r4 : &e->router_p;
    if (dsv41_launch_router_v6f_r7(l)) return &e->router_v6f_r7;
    if (dsv41_launch_router_s8(l)) return &e->router_s8;
    if (dsv41_launch_router_r6m17(l)) return &e->router_r6m17;
    if (dsv41_launch_router_v6_r2(l)) return &e->router_v6_r2;
    if (dsv41_launch_router_v5_c47(l)) return &e->router_v5_c47;
    if (dsv41_launch_router_v5_c51(l)) return &e->router_v5_c51;
    if (dsv41_launch_attn_inv_v5(l)) return &e->kern_attn_inv_v5;
    if (dsv41_launch_router_v3_c38(l)) return &e->router_v3_c38;
    if (dsv41_launch_router_v3_c15(l)) return &e->router_v3_c15;
    if (dsv41_launch_seam_s4(l)) return &e->kern_seam_s4;      /* before v7: BF16 launches of s4 are v7 launches too (same fn pointer) */
    if (dsv41_launch_seam_v7(l)) return &e->kern_seam_v7;
    if (dsv41_launch_seam_v6(l)) return &e->kern_seam_v6;
    if (dsv41_launch_seam_v3(l)) return &e->kern_seam_v3;
    if (dsv41_launch_head_v3(l)) return &e->kern_head_v3;
    if (dsv41_launch_base_v3(l)) return &e->kern_base_v3;
    if (dsv41_launch_dqkv_v3(l)) return &e->kern_dqkv_v3;
    if (dsv41_launch_iqw_v3(l)) return &e->kern_iqw_v3;
    if (dsv41_launch_h32_v3(l)) return &e->kern_h32_v3;
    if (dsv41_launch_csa2_v3(l)) return &e->kern_csa2_v3;
    if (dsv41_launch_ikey_v3(l)) return &e->kern_ikey_v3;
    if (dsv41_launch_gu_bn96(l)) return &e->kern_gu_bn96;
    if (dsv41_launch_router_fast_private(l)) return &e->router_fast_private;
    if (dsv41_launch_router_16x16(l)) return &e->router_16x16;
    const unsigned kt = dsv41_launch_router_kt(l);
    if (kt) return kt == 128 ? &e->router_kt128 : &e->router_kt64;
    if (dsv41_launch_gu_sh2_v5(l)) return &e->kern_gu_sh2_v5;
    if (dsv41_launch_gu_sh2_w15(l)) return &e->kern_gu_sh2_w15;
    if (dsv41_launch_gu_mid(l)) return &e->kern_gu_mid;
    if (dsv41_launch_moe_dn_sh_m384(l)) return &e->kern_dn_sh_m384;
    if (l->kernel == K_MOE_DN_SH && l->M <= e->dn_deep_max) return &e->kern_dn_deep;
    const int s16_bf = dsv41_launch_seam16_bf16(l);
    if (s16_bf) return s16_bf == 5 ? &e->kern_seam16_bf16_n5 : &e->kern_seam16_bf16_n2;
    const int s16 = dsv41_launch_seam16(l);
    if (s16) return s16 == 5 ? &e->kern_seam16_n5 : &e->kern_seam16_n2;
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
static int g_seam_push, g_gu_tile, g_dn_tile, g_gu_bn96, g_gu_mid, g_gu_sh2, g_dn_deep;
void dsv41_engine_use_seam_push(int on) { g_seam_push = on != 0; }
void dsv41_engine_use_gu_tile(int on) { g_gu_tile = on != 0; }
void dsv41_engine_use_gu_bn96(int on) { g_gu_bn96 = on != 0; }
void dsv41_engine_use_gu_mid(int on) { g_gu_mid = on != 0; }
void dsv41_engine_use_gu_sh2(int on) { g_gu_sh2 = on != 0; }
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

/* pinned v3 opt-in blob loader: verifies descriptor, exact byte size, and FNV-1a */
static int load_v3_blob(Dsv41Engine *e, const char *const *dirs, const char *name, const char *missing,
                        uint32_t want_lds, uint32_t want_karg, size_t want_sz, uint64_t want_fnv,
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
    if (lds != want_lds || karg != want_karg) {
        free(b); *why = "v3 blob header differs from the kernel table"; return -2;
    }
    if (priv || entry != 256 || kprops != 0x0408) {
        free(b); *why = "v3 blob descriptor: scratch, entry or properties unexpected"; return -2;
    }
    uint64_t tag = UINT64_C(14695981039346656037);
    for (size_t i = 0; i < n; ++i) tag = (tag ^ b[i]) * UINT64_C(1099511628211);
    if (n != want_sz || tag != want_fnv) {
        free(b); *why = "wrong c64 v3 blob image"; return -2;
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
    if (dsv41_widek_draft_enabled() && !g_gemm_plane) { *why = "widek_draft requires gemm_plane"; return -2; }
    if (dsv41_widek_draft_enabled() && !kfd_mgpu_cluster_packets) { *why = "widek_draft requires a runtime with cluster packets"; return -2; }
    if (dsv41_c64_v3_enabled() && !g_gemm_plane) { *why = "c64_v3 requires gemm_plane"; return -2; }
    if (dsv41_c64_v3_enabled() && !kfd_mgpu_cluster_packets) { *why = "c64_v3 requires a runtime with cluster packets"; return -2; }
    if (dsv41_c64_v4_enabled() && !dsv41_c64_v3_enabled()) { *why = "c64_v4 requires DSV41_C64_V3=1"; return -2; }
    if (dsv41_c64_v4_enabled() && !g_gemm_plane) { *why = "c64_v4 requires gemm_plane"; return -2; }
    if (dsv41_c64_v4_enabled() && !kfd_mgpu_cluster_packets) { *why = "c64_v4 requires a runtime with cluster packets"; return -2; }
    if (dsv41_c64_v5_enabled() && !dsv41_c64_v4_enabled()) { *why = "c64_v5 requires DSV41_C64_V4=1"; return -2; }
    if (dsv41_c64_v5_enabled() && !dsv41_c64_v3_enabled()) { *why = "c64_v5 requires DSV41_C64_V3=1"; return -2; }
    if (dsv41_c64_v5_enabled() && !g_gemm_plane) { *why = "c64_v5 requires gemm_plane"; return -2; }
    if (dsv41_c64_v5_enabled() && !kfd_mgpu_cluster_packets) { *why = "c64_v5 requires a runtime with cluster packets"; return -2; }
    if ((dsv41_router_v6_r2_enabled() || dsv41_router_v6f_r7_enabled() || dsv41_seam_v6_pack_enabled() || dsv41_moe_gu_v6c_real_enabled() || dsv41_moe_dn_v6c_lowm_enabled()) && !dsv41_c64_v5_enabled()) { *why = "c64_v6 requires DSV41_C64_V5=1"; return -2; }
    if ((dsv41_router_v6_r2_enabled() || dsv41_router_v6f_r7_enabled() || dsv41_seam_v6_pack_enabled() || dsv41_moe_gu_v6c_real_enabled() || dsv41_moe_dn_v6c_lowm_enabled()) && !dsv41_c64_v4_enabled()) { *why = "c64_v6 requires DSV41_C64_V4=1"; return -2; }
    if ((dsv41_router_v6_r2_enabled() || dsv41_router_v6f_r7_enabled() || dsv41_seam_v6_pack_enabled() || dsv41_moe_gu_v6c_real_enabled() || dsv41_moe_dn_v6c_lowm_enabled()) && !dsv41_c64_v3_enabled()) { *why = "c64_v6 requires DSV41_C64_V3=1"; return -2; }
    if ((dsv41_router_v6_r2_enabled() || dsv41_router_v6f_r7_enabled() || dsv41_seam_v6_pack_enabled() || dsv41_moe_gu_v6c_real_enabled() || dsv41_moe_dn_v6c_lowm_enabled()) && !g_gemm_plane) { *why = "c64_v6 requires gemm_plane"; return -2; }
    if ((dsv41_router_v6_r2_enabled() || dsv41_router_v6f_r7_enabled() || dsv41_seam_v6_pack_enabled() || dsv41_moe_gu_v6c_real_enabled() || dsv41_moe_dn_v6c_lowm_enabled()) && !kfd_mgpu_cluster_packets) { *why = "c64_v6 requires a runtime with cluster packets"; return -2; }
    if (dsv41_router_v6_store_mode() && !dsv41_router_v6_r2_enabled()) { *why = "DSV41_ROUTER_V6_STORE requires DSV41_ROUTER_V6_R2=1"; return -2; }
    if (dsv41_moe_gu_exit_all_enabled() && !g_gu_sh2 && !(dsv41_moe_gu_v6c_real_enabled() && dsv41_kernel_needs_big(K_MOE_GU)) && !dsv41_moe_gu_r32_enabled()) {
        *why = "DSV41_MOE_GU_EXIT_ALL requires DSV41_MOE_GU_SH2=1, DSV41_MOE_GU_V6C_REAL=1 with DSV41_MOE_GU_BIG=1, or DSV41_MOE_GU_R32=1";
        return -2;
    }
    if (dsv41_router_r6m17_enabled() && !dsv41_c64_v5_enabled()) { *why = "router_r6m17 requires DSV41_C64_V5=1"; return -2; }
    if (dsv41_router_s8_enabled() && !dsv41_c64_v5_enabled()) { *why = "router_s8 requires DSV41_C64_V5=1"; return -2; }
    if (dsv41_router_s8_enabled() && !kfd_mgpu_cluster_packets) { *why = "router_s8 requires a runtime with cluster packets"; return -2; }
    if (dsv41_router_sort4_enabled() && !(dsv41_router_m1024_enabled() && dsv41_moe_gu_r32_enabled())) { *why = "router_sort4 requires DSV41_ROUTER_M1024=1 and DSV41_MOE_GU_R32=1"; return -2; }
    if (dsv41_select_w3_enabled() && !dsv41_c64_v4_enabled()) { *why = "select_w3 requires DSV41_C64_V4=1"; return -2; }
    if (dsv41_select_w3_1024_enabled() && !(dsv41_select_w3_enabled() && dsv41_select1_enabled())) { *why = "select_w3_1024 requires DSV41_SELECT_W3=1 and DSV41_SELECT1=1"; return -2; }
    if (dsv41_select_w3_full_enabled() && !(dsv41_select_mixed() && dsv41_select_w3_enabled() && dsv41_select1_enabled())) { *why = "select_w3_full requires DSV41_SELECT_MIXED=1, DSV41_SELECT_W3=1 and DSV41_SELECT1=1"; return -2; }
    if (dsv41_moe_dn_v4r1_enabled() && !(dsv41_c64_v4_enabled() && dsv41_kernel_needs_big(K_MOE_DN) && g_dn_tile)) { *why = "moe_dn_v4r1 requires DSV41_C64_V4=1, DSV41_MOE_DN_BIG=1 and DSV41_MOE_DN_TILE=1"; return -2; }
    if (dsv41_router_m1024_enabled() && !(dsv41_c64_v5_enabled() && dsv41_c64_v3_enabled())) { *why = "router_m1024 requires DSV41_C64_V5=1"; return -2; }
    if (dsv41_push_nt_enabled() && !dsv41_c64_v5_enabled()) { *why = "push_nt requires DSV41_C64_V5=1"; return -2; }
    if (dsv41_seam_small_nt_enabled() && !(dsv41_push_nt_enabled() && dsv41_seam_v6_pack_enabled() && dsv41_seam_tg4c_enabled())) { *why = "seam_small_nt requires DSV41_PUSH_NT=1, DSV41_SEAM_V6_PACK=1 and DSV41_SEAM_TG4C=1"; return -2; }
    if (dsv41_seam_s4_mode() && (dsv41_seam_s4_mode() == 2) != dsv41_seam_v7_bf16_enabled()) { *why = "seam_s4: mode 2 needs the BF16 mix weights (DSV41_SEAM_V7_BF16), mode 1 the F32 ones"; return -2; }
    if (dsv41_moe_gu_m1024_enabled() && !dsv41_moe_gu_v6c_real_enabled()) { *why = "moe_gu_m1024 requires DSV41_MOE_GU_V6C_REAL=1"; return -2; }
    if (dsv41_push_st16_enabled() && !dsv41_c64_v5_enabled()) { *why = "push_st16 requires DSV41_C64_V5=1"; return -2; }
    if (dsv41_seam16_enabled() && !g_seam_push) { *why = "seam16 requires DSV41_SEAM_PUSH=1"; return -2; }
    if (dsv41_seam16_enabled() && !kfd_mgpu_cluster_packets) { *why = "seam16 requires a runtime with cluster packets"; return -2; }
    if (dsv41_seam16_bf16_enabled() && !g_seam_push) { *why = "seam16_bf16 requires DSV41_SEAM_PUSH=1"; return -2; }
    if (dsv41_seam16_bf16_enabled() && !kfd_mgpu_cluster_packets) { *why = "seam16_bf16 requires a runtime with cluster packets"; return -2; }
    if (dsv41_gemm_m1024_enabled() && !g_gemm_plane) { *why = "gemm_m1024 requires DSV41_GEMM_PLANE=1"; return -2; }
    if (dsv41_gemm_m1024_enabled() && !kfd_mgpu_cluster_packets) { *why = "gemm_m1024 requires a runtime with cluster packets"; return -2; }
    if (dsv41_moe_gu_r32_enabled() && !dsv41_kernel_needs_big(K_MOE_GU)) { *why = "moe_gu_r32 requires DSV41_MOE_GU_BIG=1"; return -2; }
    if (dsv41_moe_gu_r32_enabled() && !g_gu_tile) { *why = "moe_gu_r32 requires DSV41_MOE_GU_TILE=1"; return -2; }
    if (dsv41_seam_v7_bf16_enabled() && (!dsv41_c64_v5_enabled() || !dsv41_seam_tg4c_enabled())) { *why = "seam_v7_bf16 requires DSV41_C64_V5=1 and the tg4c seam"; return -2; }
    if (dsv41_wqb_in_enabled() && (dsv41_gemm_k8_mask() & 12) != 12) { *why = "wqb_in requires gemm_k8 mask bits 4 and 8"; return -2; }
    if (dsv41_wqb_in_enabled() && !g_gemm_plane) { *why = "wqb_in requires gemm_plane"; return -2; }
    if (dsv41_wqb_in_enabled() && !(e->flags & PL_FUSE_EPI)) { *why = "wqb_in requires PL_FUSE_EPI"; return -2; }
    if (g_gemm_m16_inreg && !g_gemm_plane) { *why = "gemm_m16_inreg requires gemm_plane"; return -2; }
    if (dsv41_router_bf16_tdm_enabled() && (!g_router_v3 || !dsv41_router_v3_enabled())) {
        *why = "router BF16 TDM needs router_v3 in planner and engine"; return -2;
    }
    if (dsv41_router_16x16_enabled() && (!g_router_v3 || !dsv41_router_v3_enabled())) {
        *why = "router_16x16 needs router_v3 in planner and engine"; return -2;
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
    if (g_gu_sh2 != dsv41_gu_sh2_enabled()) { *why = "gu_sh2 mismatch between planner and engine"; return -2; }
    if (g_gu_sh2 && (!g_gu_tile || dsv41_kernels[K_MOE_GU_SH].block != 128u)) {
        *why = "DSV41_MOE_GU_SH2=1 requires DSV41_MOE_GU_TILE=1 and DSV41_MOE_GU_SH_K4=1"; return -2;
    }
    if (dsv41_moe_mono_enabled()) {
        if ((e->flags & (PL_FUSE_MOE | PL_FUSE_SHARED)) != (PL_FUSE_MOE | PL_FUSE_SHARED)) { *why = "moe_mono requires PL_FUSE_MOE and PL_FUSE_SHARED"; return -2; }
        if (!g_gu_tile || !g_dn_tile) { *why = "moe_mono requires the tiled routed weights (gu_tile and dn_tile)"; return -2; }
        if (!g_router_fast) { *why = "moe_mono requires router_fast for the other row counts"; return -2; }
        if (!g_seam_push) { *why = "moe_mono requires the push seams"; return -2; }
    }
    if (dsv41_draft_fuse_sh_enabled() && !(e->flags & PL_FUSE_SHARED)) {
        *why = "draft_fuse_sh requires PL_FUSE_SHARED"; return -2;
    }
    if (dsv41_moe_dn_sh_m384_enabled() &&
        !((e->flags & PL_FUSE_SHARED) && dsv41_c64_v4_enabled() && dsv41_kernel_needs_big(K_MOE_DN) && dsv41_moe_dn_v4r1_enabled() && g_dn_tile)) {
        *why = "moe_dn_sh_m384 requires PL_FUSE_SHARED, DSV41_C64_V4=1, DSV41_MOE_DN_BIG=1, DSV41_MOE_DN_TILE=1 and DSV41_MOE_DN_V4R1=1"; return -2;
    }
    if (dsv41_moe_gu_exit_enabled() && !(dsv41_moe_gu_v6c_real_enabled() && dsv41_kernel_needs_big(K_MOE_GU))) {
        *why = "moe_gu_exit requires DSV41_MOE_GU_V6C_REAL=1 and DSV41_MOE_GU_BIG=1"; return -2;
    }
    if (g_dn_deep < 0 || g_dn_deep > 2) { *why = "invalid DSV41_MOE_DN_DEEP mode (want 0, 1, or 2)"; return -2; }
    if (g_dn_deep && !g_dn_tile) { *why = "DSV41_MOE_DN_DEEP requires DSV41_MOE_DN_TILE=1"; return -2; }
    if (g_dn_deep && (!g_dn_deep_max || g_dn_deep_max > PL_MAX_M)) { *why = "invalid deep DN row limit"; return -2; }
    e->dn_deep_max = g_dn_deep ? g_dn_deep_max : 0;
    for (int kv = 0; kv < 15 * K_COUNT; ++kv) {          /* variant kv / K_COUNT: 0 base, 1 big, 2 tg1, 3 tg2, 4 kv4, 5 tg16, 6 tg8, 7 deep DN, 8 tg4c, 9 tg8w, 10 tg16w, 11 router KT64, 12 router KT128, 13 private TDM, 14 router 16x16 lockfree */
        const int k = kv % K_COUNT, var = kv / K_COUNT, big = var == 1, tg1 = var == 2, tg2 = var == 3, kv4 = var == 4, tg16 = var == 5,
                  tg8 = var == 6, tg4c = var == 8, tg8w = var == 9, tg16w = var == 10, wide = tg8w || tg16w;
        const int private_rt = var == 13;
        if (private_rt && (k != K_ROUTER || !dsv41_router_fast_private_enabled())) continue;
        const int rt_16x16 = var == 14;
        if (rt_16x16 && (k != K_ROUTER || !dsv41_router_16x16_enabled())) continue;
        const int rt_kt = var == 11 ? 64 : var == 12 ? 128 : 0;
        if (rt_kt && (k != K_ROUTER || !dsv41_router_bf16_tdm_enabled())) continue;
        const Dsv41KernelInfo *ki = &dsv41_kernels[k];
        if (!ki->blob || (big && !dsv41_kernel_needs_big(k)) || ((tg1 || tg2 || tg16 || tg8 || tg4c) && !dsv41_kernel_has_tg1(k)) || (wide && k != K_HC_SEAM)) continue;
        if (k == K_ATTN_INV && !dsv41_attn_inv_enabled()) continue;
        if (k == K_GEMM_M32 && !dsv41_gemm_m32_enabled()) continue;
        if (k == K_GEMM_K4 && !dsv41_gemm_k4_enabled() && !dsv41_widek_draft_enabled()) continue;
        if (k == K_GEMM_K8 && !(dsv41_gemm_k8_mask() & 7)) continue;
        if (k == K_GEMM_C8 && !dsv41_gemm_c8_mask()) continue;
        if (k == K_WQB_IN && !dsv41_wqb_in_enabled()) continue;
        if (k == K_MOE_MONO && !dsv41_moe_mono_enabled()) continue;
        if (k == K_SELECT1 && !dsv41_select1_enabled()) continue;
        if (k == K_GEMM_K16 && !(dsv41_gemm_k8_mask() & 24)) continue;
        if (dsv41_kernel_is_c512(k)) {
            const int m1024 = dsv41_gemm_m1024_enabled();
            const int cm = dsv41_gemm_c512_mask() | (dsv41_widek_draft_enabled() ? ((e->flags & PL_FUSE_EPI) ? 31 : (2 | 4)) : 0);
            const int need = (k == K_GEMM_C512_0) ? (cm || m1024)
                           : (k == K_GEMM_C512_1) ? ((cm & (1 | 8 | 16)) || m1024)
                           : (k == K_GEMM_C512_2) ? (cm & (2 | 4))
                           : (cm & (8 | 16));
            if (!need) continue;
        }
        if (dsv41_kernel_is_gemm_m1024(k) && !dsv41_gemm_m1024_enabled()) continue;
        if (dsv41_kernel_is_engram_bigm(k) && !dsv41_engram_bigm_enabled()) continue;
        if (k == K_GEMM_WOB_128X160 && !dsv41_wob_128x160_enabled()) continue;
        if ((k == K_GEMM_DPROJ_WK || k == K_GEMM_ENG_N224) && !dsv41_widek_draft_enabled()) continue;
        if (k == K_GEMM_V3_ENG) continue; /* disabled unconditionally: WSM2 out_bf16 RAW hazard */
        if (dsv41_kernel_is_v3_gemm(k) && !dsv41_c64_v3_enabled()) continue;
        if (dsv41_kernel_is_v5_gemm(k) && !dsv41_c64_v5_enabled()) continue;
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
        } else if (rt_16x16) {
            snprintf(name, sizeof name, "k_dsv41_router_16x16_tdm128_lf.bin");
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
        } else if (big && k == K_MOE_GU && dsv41_c64_v3_enabled()) {
            snprintf(name, sizeof name, "k_dsv41_moe_gu_w4a8_v3_tile.bin");
        } else if (big && k == K_MOE_DN && dsv41_moe_dn_v4r1_enabled()) {
            snprintf(name, sizeof name, "k_dsv41_moe_dn_w4a8_v4r1_s2nb3_tile.bin");
        } else if (big && k == K_MOE_DN && dsv41_c64_v4_enabled()) {
            snprintf(name, sizeof name, "k_dsv41_moe_dn_w4a8_v4_b128_tile.bin");
        } else if (big && k == K_MOE_DN && dsv41_c64_v3_enabled()) {
            snprintf(name, sizeof name, "k_dsv41_moe_dn_w4a8_v3_tile.bin");
        } else if (big && k == K_MOE_GU && dsv41_gu_run_mode()) {
            snprintf(name, sizeof name, "k_dsv41_moe_gu_w4a8_run%d_tile.bin", dsv41_gu_run_mode());
        } else if (big && k == K_MOE_DN && dsv41_dn_run_mode()) {
            snprintf(name, sizeof name, "%s", dsv41_dn_run_mode() == 2 ? "k_dsv41_moe_dn_w4a8_run_d6_tile.bin"
                                                                       : "k_dsv41_moe_dn_w4a8_run_tile.bin");
        } else if (var || push || tile || plane) {
            if (L < 4 || L + 18 >= sizeof name || strcmp(ki->blob + L - 4, ".bin")) { *why = "blob name"; return -2; }
            snprintf(name, sizeof name, "%.*s%s%s%s.bin", (int)(L - 4), ki->blob,
                     !var ? "" : big ? "_big" : tg1_v2 ? "_tg1_v2" : tg1 ? "_tg1" : tg2 ? "_tg2" : kv4 ? "_kv4" : tg16 ? "_tg16" : tg8 ? "_tg8" : tg4c ? "_tg4c" : tg8w ? "_tg8w" : "_tg16w",
                     push ? "_push" : "",
                     tile ? "_tile" : plane ? "_plane" : "");
        } else snprintf(name, sizeof name, "%s", ki->blob);
        Dsv41EngineKernel *ek = private_rt ? &e->router_fast_private : rt_16x16 ? &e->router_16x16 : rt_kt == 64 ? &e->router_kt64 : rt_kt == 128 ? &e->router_kt128 : big ? &e->kern_big[k] : tg1 ? &e->kern_tg1[k] : tg2 ? &e->kern_tg2[k] : kv4 ? &e->kern_kv4[k] : tg16 ? &e->kern_tg16[k] : tg8 ? &e->kern_tg8[k] : tg4c ? &e->kern_tg4c[k] : tg8w ? &e->kern_tg8w : tg16w ? &e->kern_tg16w : dn_deep ? &e->kern_dn_deep : &e->kern[k];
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
        if (!b && k == K_ATTN_INV && !var) { *why = "missing k_dsv41_attn_a8w8_h16_inv.bin"; return -2; }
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
        if (!b && k == K_GEMM_WOB_128X160) {
            *why = "missing k_dsv41_gemm_mxfp8_wob_m128n160_k256_c4x2.bin (DSV41_GEMM_WOB_128X160)";
            return -2;
        }
        if (!b && k == K_GEMM_DPROJ_WK) {
            *why = "missing k_dsv41_gemm_mxfp8_wk_m64n128_c4x2.bin (DSV41_WIDEK_DRAFT)";
            return -2;
        }
        if (!b && k == K_GEMM_ENG_N224) {
            *why = "missing k_dsv41_gemm_mxfp8_bigm_m128n224_b6.bin (DSV41_WIDEK_DRAFT)";
            return -2;
        }
        if (!b && dsv41_kernel_is_v3_gemm(k)) {
            static char msg[300];
            snprintf(msg, sizeof msg, "missing %s (DSV41_C64_V3)", name);
            *why = msg; return -2;
        }
        if (!b && dsv41_kernel_is_v5_gemm(k)) {
            static char msg[300];
            snprintf(msg, sizeof msg, "missing %s (DSV41_C64_V5)", name);
            *why = msg; return -2;
        }
        if (!b && dsv41_kernel_is_tdm(k)) {   /* even with missing blobs allowed: the table names only enabled rows */
            static char msg[300];
            snprintf(msg, sizeof msg, "missing %s (DSV41_GEMM_TDM)", name);
            *why = msg; return -2;
        }
        if (!b && private_rt) { *why = "missing router_fast_private image"; return -2; }
        if (!b && rt_16x16) { *why = "missing k_dsv41_router_16x16_tdm128_lf.bin (DSV41_ROUTER_16X16)"; return -2; }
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
        if (!b && big && k == K_MOE_GU) { *why = dsv41_gu_run_mode() ? "missing k_dsv41_moe_gu_w4a8_run1_tile.bin or _run2_tile.bin (DSV41_MOE_GU_RUN)" : "missing k_dsv41_moe_gu_w4a8_big_tile.bin"; return -2; }
        if (!b && big && k == K_MOE_DN) { *why = dsv41_moe_dn_v4r1_enabled() ? "missing k_dsv41_moe_dn_w4a8_v4r1_s2nb3_tile.bin (DSV41_MOE_DN_V4R1)" : dsv41_c64_v4_enabled() ? "missing k_dsv41_moe_dn_w4a8_v4_b128_tile.bin (DSV41_C64_V4)" : dsv41_dn_run_mode() == 2 ? "missing k_dsv41_moe_dn_w4a8_run_d6_tile.bin (DSV41_MOE_DN_RUN=2)" : dsv41_dn_run_mode() ? "missing k_dsv41_moe_dn_w4a8_run_tile.bin (DSV41_MOE_DN_RUN)" : "missing k_dsv41_moe_dn_w4a8_k640_big_tile.bin"; return -2; }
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
                    rt_16x16 ? PL_ROUTER_16X16_LDS :
                    rt_fast ? (k == K_ROUTER_M16 ? PL_ROUTER_FAST_M16_LDS : PL_ROUTER_FAST_LDS) :
                    rt_kt == 64 ? PL_ROUTER_K64_LDS : rt_kt == 128 ? PL_ROUTER_K128_LDS :
                    rt_v3 ? PL_ROUTER_V3_LDS :
                    rt_v2 ? PL_ROUTER_BIG_V2_LDS :
                    big && k == K_MOE_GU ? dsv41_gu_big_lds() :
                    big && k == K_MOE_DN ? dsv41_dn_big_lds() : ki->lds) || karg != ki->karg_size) { free(b); *why = "blob header differs from the kernel table"; return -2; }
        if (priv || entry != 256 || kprops != 0x0408) { free(b); *why = "blob descriptor: scratch, entry or properties unexpected"; return -2; }
        if (rt_kt || private_rt || rt_16x16) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (private_rt && (n != 14888u || tag != UINT64_C(0x8f266ac1b59fa5cb))) {
                free(b); *why = "wrong router_fast_private image"; return -2;
            }
            if (rt_16x16 && (n != 16516u || tag != UINT64_C(0x2e8cb0d471e93f84))) {
                free(b); *why = "wrong router_16x16 image"; return -2;
            }
            if ((rt_kt == 64 && (n != 26172u || tag != UINT64_C(0xf6ae2427d851633d))) ||
                (rt_kt == 128 && (n != 25700u || tag != UINT64_C(0xf1ee3b055994abdc)))) {
                free(b); *why = "wrong router BF16 TDM image"; return -2;
            }
        }
        /* Pin verified MoE v4r1/v4/v3 TDM-ring or gu_run / dn_run winner images. */
        if (big && k == K_MOE_DN && dsv41_moe_dn_v4r1_enabled()) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != 5832u || tag != UINT64_C(0xc5366a80a06a4d3a)) {
                free(b); *why = "wrong moe dn_v4r1 image"; return -2;
            }
        } else if (big && k == K_MOE_DN && dsv41_c64_v4_enabled()) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != 5212u || tag != UINT64_C(0x017025183d96a6b9)) {
                free(b); *why = "wrong moe dn_v4 image"; return -2;
            }
        } else if (big && (k == K_MOE_GU || k == K_MOE_DN) && dsv41_c64_v3_enabled()) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (k == K_MOE_GU && (n != 11472u || tag != UINT64_C(0x68e2d5bb071466ee))) {
                free(b); *why = "wrong moe gu_v3 image"; return -2;
            }
            if (k == K_MOE_DN && (n != 5448u || tag != UINT64_C(0x2a9a9f1fd81cf64a))) {
                free(b); *why = "wrong moe dn_v3 image"; return -2;
            }
        } else if ((big && k == K_MOE_GU && dsv41_gu_run_mode() == 1) || (big && k == K_MOE_DN && dsv41_dn_run_mode())) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (k == K_MOE_GU && (n != 11220u || tag != UINT64_C(0xdadbba5cd06d6662))) {
                free(b); *why = "wrong moe gu_run image"; return -2;
            }
            if (k == K_MOE_DN && dsv41_dn_run_mode() == 1 && (n != 5324u || tag != UINT64_C(0xb8ba510d1149f40c))) {
                free(b); *why = "wrong moe dn_run image"; return -2;
            }
            if (k == K_MOE_DN && dsv41_dn_run_mode() == 2 && (n != 5320u || tag != UINT64_C(0x8db68ca87f26bbb8))) {
                free(b); *why = "wrong moe dn_run d6 image"; return -2;
            }
        }
        /* Catch stale wide builds even when their descriptors match the generic images. */
        if (tg4c || wide) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if ((tg4c && (n != 36312u || tag != UINT64_C(0xfd27762b9c9bd94c))) ||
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
        /* Pin direct-store inverse attention (A1 fix, zero tensor_store_from_lds). */
        if (k == K_ATTN_INV && !var) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != 14792u || tag != UINT64_C(0x12caca3e5378b9e2)) {
                free(b); *why = "wrong attn_inv image"; return -2;
            }
        }
        /* Refresh the byte count and FNV-1a after a reviewed rebuild of kernels/k_dsv41_select1.cpp. */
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
                if (n != 5228u || tag != UINT64_C(0x6b52bc04b0f879d5)) {
                    free(b); *why = "wrong WO_B TDM image"; return -2;
                }
            } else if (t->wt == W_WQ_B) {
                /* Only this packet shape is valid for the reviewed fused WQ_B image.
                 * The raw test kernel has the same ABI. Pin the length and FNV-1a. */
                if (t->block != 64 || t->cluster != 4 || t->m_tile != 64 || t->n_tile != 256 ||
                    t->min_m < 17 || t->max_m > 96 || lds != 274416) {
                    free(b); *why = "wrong WQ_B TDM packet shape"; return -2;
                }
                if (n != 9672u || tag != UINT64_C(0x457e5c1613bf1e30)) {
                    free(b); *why = "wrong WQ_B TDM image"; return -2;
                }
            }
        }
        /* Pinned, see select_pack_image. */
        if (k == K_GEMM_TDM5) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != 10040u || tag != UINT64_C(0xd1a9cc6bfc1af5bb)) {
                free(b); *why = "wrong gemm tdm5 image"; return -2;
            }
        }
        /* All four pinned, see select_pack_image. */
        if (dsv41_kernel_is_c512(k)) {
            static const size_t   c512_sz[4]  = {9440u, 24520u, 24616u, 45452u};
            static const uint64_t c512_fnv[4] = {
                UINT64_C(0x3001e5d60d504763), UINT64_C(0x24dc6a36116cd5b9),
                UINT64_C(0xe5eb265ccdfad455), UINT64_C(0x462a66a2bf4935b1),
            };
            const int s = k - K_GEMM_C512_0;
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != c512_sz[s] || tag != c512_fnv[s]) {
                free(b); *why = "wrong gemm c512 image"; return -2;
            }
        }
        /* Both pinned, see select_pack_image. */
        if (dsv41_kernel_is_gemm_m1024(k)) {
            const size_t   want_sz  = k == K_GEMM_M1024_64 ? 22556u : 41868u;
            const uint64_t want_fnv = k == K_GEMM_M1024_64 ? UINT64_C(0xa88776d6e8fb1f6c) : UINT64_C(0x795b79e814e85ca2);
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != want_sz || tag != want_fnv) {
                free(b); *why = "wrong gemm m1024 image"; return -2;
            }
        }
        /* Both pinned, see select_pack_image. */
        if (dsv41_kernel_is_engram_bigm(k)) {
            static const size_t   eng_sz[2]  = {9296u, 14420u};
            static const uint64_t eng_fnv[2] = {
                UINT64_C(0xd3f54b2df4b61363), UINT64_C(0xae7d123b0f2475f7),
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
            if (n != 19900u || tag != UINT64_C(0xee304338a2c606a4)) {
                free(b); *why = "wrong wob_128x160 image"; return -2;
            }
        }
        /* Pin both opt-in wide-K GEMM blobs (DSV41_WIDEK_DRAFT=1) to their v_nop-fixed images.
         * Refresh byte counts and FNV-1a with gemm_build/k_dsv41_gemm_mxfp8_{wk_m64n128_c4x2,bigm_m128n224_b6}.asm. */
        if (k == K_GEMM_DPROJ_WK) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != 24520u || tag != UINT64_C(0xb0c0bcadb4f32677)) {
                free(b); *why = "wrong gemm dproj_wk image"; return -2;
            }
        }
        if (k == K_GEMM_ENG_N224) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != 12884u || tag != UINT64_C(0xf3bb018c6fc60818)) {
                free(b); *why = "wrong engram n224 image"; return -2;
            }
        }
        if (dsv41_kernel_is_v3_gemm(k)) {
            static const size_t   v3_sz[8] = {
                8624u, 8428u, 8512u, 23128u, 13228u, 12928u, 23432u, 8048u,
            };
            static const uint64_t v3_fnv[8] = {
                UINT64_C(0x1d6860a3073fe0b7), UINT64_C(0x52df30c0eab3fa5d),
                UINT64_C(0x91e971fe4fd9554a), UINT64_C(0xa7c39222f4e9c2d0),
                UINT64_C(0xc8a2d0ac17f250d5), UINT64_C(0x0eac3982eb2dbfc2),
                UINT64_C(0xf6f2ebe531e01b4f), UINT64_C(0xc27cbda4a84d2d01),
            };
            const int s = k - K_GEMM_V3_K1_C1X1;
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != v3_sz[s] || tag != v3_fnv[s]) {
                free(b); *why = "wrong gemm v3 image"; return -2;
            }
        }
        if (dsv41_kernel_is_v5_gemm(k)) {
            static const size_t   v5_sz[3] = { 14272u, 24432u, 8780u };
            static const uint64_t v5_fnv[3] = {
                UINT64_C(0x1dd364710d48a2db),
                UINT64_C(0x5803f08d2af6d05a),
                UINT64_C(0x4551a4b4c42e07fb),
            };
            const int s = k - K_GEMM_V5_M64N64;
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != v5_sz[s] || tag != v5_fnv[s]) {
                free(b); *why = "wrong gemm v5 image"; return -2;
            }
        }
        if (k == K_GEMM_K4 && dsv41_widek_draft_enabled()) {
            uint64_t tag = UINT64_C(14695981039346656037);
            for (size_t j = 0; j < n; ++j) tag = (tag ^ b[j]) * UINT64_C(1099511628211);
            if (n != 3660u || tag != UINT64_C(0xe8806ff8a8bc5d89)) {
                free(b); *why = "wrong gemm k4 image"; return -2;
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
    if (g_gu_sh2) {
        int rc;
        if (dsv41_moe_gu_exit_all_enabled()) {
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_sh2_v5_n32_s2nb3_exit1.bin",
                              "missing k_dsv41_moe_gu_w4a8_sh2_v5_n32_s2nb3_exit1.bin (DSV41_MOE_GU_EXIT_ALL)",
                              PL_GU_SH2_V5_LDS, 160u, 19144u, UINT64_C(0x28f7722cb040ecd9), &e->kern_gu_sh2_v5, why);
            if (rc) return rc;
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_sh2_w15_s10_s2nb2_nt_exit1.bin",
                              "missing k_dsv41_moe_gu_w4a8_sh2_w15_s10_s2nb2_nt_exit1.bin (DSV41_MOE_GU_EXIT_ALL)",
                              PL_GU_SH2_W15_LDS, 160u, 12504u, UINT64_C(0x709ac1a25e2c218b), &e->kern_gu_sh2_w15, why);
        } else {
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_sh2_v5_n32_s2nb3.bin",
                              "missing k_dsv41_moe_gu_w4a8_sh2_v5_n32_s2nb3.bin (DSV41_MOE_GU_SH2)",
                              PL_GU_SH2_V5_LDS, 160u, 19088u, UINT64_C(0x3dc287c097e73b04), &e->kern_gu_sh2_v5, why);
            if (rc) return rc;
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_sh2_w15_s10_s2nb2_nt.bin",
                              "missing k_dsv41_moe_gu_w4a8_sh2_w15_s10_s2nb2_nt.bin (DSV41_MOE_GU_SH2)",
                              PL_GU_SH2_W15_LDS, 160u, 12448u, UINT64_C(0xd640598b79605b66), &e->kern_gu_sh2_w15, why);
        }
        if (rc) return rc;
    }
    if (dsv41_c64_v3_enabled()) {
        int rc;
        rc = load_v3_blob(e, dirs, "k_dsv41_router_v3_c38_16x32.bin", "missing k_dsv41_router_v3_c38_16x32.bin (DSV41_C64_V3)",
                          PL_V3_RT_C38_LDS, 96u, 34892u, UINT64_C(0x49bd6a7dac0f62c4), &e->router_v3_c38, why);
        if (rc) return rc;
        rc = load_v3_blob(e, dirs, "k_dsv41_router_v3_c15_16x16.bin", "missing k_dsv41_router_v3_c15_16x16.bin (DSV41_C64_V3)",
                          PL_V3_RT_C15_LDS, 96u, 30992u, UINT64_C(0x89e35d1645b8e071), &e->router_v3_c15, why);
        if (rc) return rc;
        if (dsv41_seam_tg4c_enabled()) {
            rc = load_v3_blob(e, dirs, "k_dsv41_hc_seam_tg4c_v3_push.bin", "missing k_dsv41_hc_seam_tg4c_v3_push.bin (DSV41_C64_V3)",
                              PL_V3_SEAM_TG4C_LDS, 216u, 37524u, UINT64_C(0xaaebf256c7d16e83), &e->kern_seam_v3, why);
            if (rc) return rc;
        }
        rc = load_v3_blob(e, dirs, "k_dsv41_top_head_v3_192.bin", "missing k_dsv41_top_head_v3_192.bin (DSV41_C64_V3)",
                          PL_V3_HEAD_LDS, 32u, 6632u, UINT64_C(0xde8fdcf3f51e8966), &e->kern_head_v3, why);
        if (rc) return rc;
        rc = load_v3_blob(e, dirs, "k_dsv41_base_head_v3_160.bin", "missing k_dsv41_base_head_v3_160.bin (DSV41_C64_V3)",
                          PL_V3_BASE_LDS, 32u, 15748u, UINT64_C(0xbdab8e2cba65254c), &e->kern_base_v3, why);
        if (rc) return rc;
        rc = load_v3_blob(e, dirs, "k_dsv41_dual_qkv_prep_v3.bin", "missing k_dsv41_dual_qkv_prep_v3.bin (DSV41_C64_V3)",
                          PL_V3_DQKV_LDS, 96u, 10368u, UINT64_C(0x3d785efd8212c879), &e->kern_dqkv_v3, why);
        if (rc) return rc;
        rc = load_v3_blob(e, dirs, "k_dsv41_index_iqw_v3.bin", "missing k_dsv41_index_iqw_v3.bin (DSV41_C64_V3)",
                          PL_V3_IQW_LDS, 8u, 10512u, UINT64_C(0x063c3931ae7aa335), &e->kern_iqw_v3, why);
        if (rc) return rc;
        rc = load_v3_blob(e, dirs, "k_dsv41_index_h32_w3_wg128.bin", "missing k_dsv41_index_h32_w3_wg128.bin (DSV41_C64_V3)",
                          0u, 16u, 3340u, UINT64_C(0xbf9e89a1cd926efa), &e->kern_h32_v3, why);
        if (rc) return rc;
        rc = load_v3_blob(e, dirs, "k_dsv41_csa2_compress_v3.bin", "missing k_dsv41_csa2_compress_v3.bin (DSV41_C64_V3)",
                          PL_V3_CSA2_LDS, 128u, 6368u, UINT64_C(0xef31dd34e349c964), &e->kern_csa2_v3, why);
        if (rc) return rc;
        rc = load_v3_blob(e, dirs, "k_dsv41_index_key_v3.bin", "missing k_dsv41_index_key_v3.bin (DSV41_C64_V3)",
                          PL_V3_IKEY_LDS, 8u, 3888u, UINT64_C(0xf2e30eb9261d01bc), &e->kern_ikey_v3, why);
        if (rc) return rc;
    }
    if (dsv41_c64_v4_enabled()) {
        int rc;
        if (dsv41_select1_enabled()) {
            if (dsv41_select_w3_full_enabled() && dsv41_select_mixed()) {
                rc = load_v3_blob(e, dirs, "k_dsv41_select2_w3_top3_q12_s_filter.bin", "missing k_dsv41_select2_w3_top3_q12_s_filter.bin (DSV41_SELECT_W3_FULL)",
                                  PL_W3_SEL2_FILTER_LDS, 24u, 23348u, UINT64_C(0x9a1e24f93017fcde), &e->kern_sel2_filter_w3, why);
                if (rc) return rc;
                rc = load_v3_blob(e, dirs, "k_dsv41_select2_w3_top3_q22_s_filter.bin", "missing k_dsv41_select2_w3_top3_q22_s_filter.bin (DSV41_SELECT_W3_FULL)",
                                  PL_W3_SEL2_FILTER_LDS, 24u, 38836u, UINT64_C(0xc3e56dbe6c9454da), &e->kern_sel2_filter_w3_q22, why);
                if (rc) return rc;
                rc = load_v3_blob(e, dirs, "k_dsv41_select2_w3_s_root.bin", "missing k_dsv41_select2_w3_s_root.bin (DSV41_SELECT_W3_FULL)",
                                  PL_W3_SEL2_ROOT_LDS, 24u, 39888u, UINT64_C(0x6c1e0ea5738761b3), &e->kern_sel2_root_w3, why);
                if (rc) return rc;
            } else if (dsv41_select_w3_enabled()) {
                rc = load_v3_blob(e, dirs, "k_dsv41_select2_w3_top3_q12_filter.bin", "missing k_dsv41_select2_w3_top3_q12_filter.bin (DSV41_SELECT_W3)",
                                  PL_W3_SEL2_FILTER_LDS, 24u, 23356u, UINT64_C(0x9030a223adaea9b2), &e->kern_sel2_filter_w3, why);
                if (rc) return rc;
                rc = load_v3_blob(e, dirs, "k_dsv41_select2_w3_root.bin", "missing k_dsv41_select2_w3_root.bin (DSV41_SELECT_W3)",
                                  PL_W3_SEL2_ROOT_LDS, 24u, 39288u, UINT64_C(0xfe35d4e45c31aa36), &e->kern_sel2_root_w3, why);
                if (rc) return rc;
            } else {
                rc = load_v3_blob(e, dirs, "k_dsv41_select2_v4_filter.bin", "missing k_dsv41_select2_v4_filter.bin (DSV41_C64_V4)",
                                  PL_V4_SEL2_FILTER_LDS, 24u, 16232u, UINT64_C(0x6b9ecf1b7008cb6b), &e->kern_sel2_filter_v4, why);
                if (rc) return rc;
                rc = load_v3_blob(e, dirs, "k_dsv41_select2_v4_root.bin", "missing k_dsv41_select2_v4_root.bin (DSV41_C64_V4)",
                                  PL_V4_SEL2_ROOT_LDS, 24u, 25044u, UINT64_C(0x84ec87cd7a9763d6), &e->kern_sel2_root_v4, why);
                if (rc) return rc;
            }
        }
        if (dsv41_kernel_needs_big(K_MOE_GU)) {
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_v4_n32_tile.bin", "missing k_dsv41_moe_gu_w4a8_v4_n32_tile.bin (DSV41_C64_V4)",
                              PL_V4_GU_LDS, 112u, 15380u, UINT64_C(0x4203801aa63da2db), &e->kern_moe_gu_v4, why);
            if (rc) return rc;
        }
        rc = load_v3_blob(e, dirs, "k_dsv41_index_h32_w3_c4.bin", "missing k_dsv41_index_h32_w3_c4.bin (DSV41_C64_V4)",
                          0u, 16u, 2304u, UINT64_C(0x4c16a315e782609b), &e->kern_h32_v4, why);
        if (rc) return rc;
    }
    if (dsv41_c64_v5_enabled()) {
        int rc;
        rc = load_v3_blob(e, dirs, "k_dsv41_router_v5_c47_16x48_nt.bin", "missing k_dsv41_router_v5_c47_16x48_nt.bin (DSV41_C64_V5)",
                          PL_V5_RT_C47_LDS, 96u, 37064u, UINT64_C(0xd99bb0c0e98592c3), &e->router_v5_c47, why);
        if (rc) return rc;
        rc = load_v3_blob(e, dirs, "k_dsv41_router_v5_c51_16x16_nt.bin", "missing k_dsv41_router_v5_c51_16x16_nt.bin (DSV41_C64_V5)",
                          PL_V5_RT_C51_LDS, 96u, 32980u, UINT64_C(0xb73b13e4db62ba20), &e->router_v5_c51, why);
        if (rc) return rc;
        if (dsv41_kernel_needs_big(K_MOE_GU)) {
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_v5_n32_s2nb3.bin", "missing k_dsv41_moe_gu_w4a8_v5_n32_s2nb3.bin (DSV41_C64_V5)",
                              PL_V5_GU_NB3_LDS, 112u, 14624u, UINT64_C(0x6681bc60ece84f7c), &e->kern_moe_gu_v5_nb3, why);
            if (rc) return rc;
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_v5_n32_s2nb2.bin", "missing k_dsv41_moe_gu_w4a8_v5_n32_s2nb2.bin (DSV41_C64_V5)",
                              PL_V5_GU_NB2_LDS, 112u, 14600u, UINT64_C(0x138c743064c68ebf), &e->kern_moe_gu_v5_nb2, why);
            if (rc) return rc;
        }
        if (dsv41_attn_inv_enabled()) {
            rc = load_v3_blob(e, dirs, "k_dsv41_attn_a8w8_h16_inv_v5_nt.bin", "missing k_dsv41_attn_a8w8_h16_inv_v5_nt.bin (DSV41_C64_V5)",
                              PL_V5_ATTN_INV_LDS, 184u, 14132u, UINT64_C(0xe034ecac17bb7f49), &e->kern_attn_inv_v5, why);
            if (rc) return rc;
        }
    }
    if (dsv41_router_v6_r2_enabled()) {
        const int rvs = dsv41_router_v6_store_mode();
        int rc;
        if (rvs == 1)
            rc = load_v3_blob(e, dirs, "k_dsv41_router_v6_r6_16x48_winners.bin",
                              "missing k_dsv41_router_v6_r6_16x48_winners.bin (DSV41_ROUTER_V6_STORE)",
                              PL_V6_RT_R2_LDS, 96u, 54484u, UINT64_C(0x1b74edbe88430aa4), &e->router_v6_r2, why);
        else if (rvs == 2)
            rc = load_v3_blob(e, dirs, "k_dsv41_router_v6_r6_16x48_noscore.bin",
                              "missing k_dsv41_router_v6_r6_16x48_noscore.bin (DSV41_ROUTER_V6_STORE)",
                              PL_V6_RT_R2_LDS, 96u, 54336u, UINT64_C(0x3b5dd942d60e1dc2), &e->router_v6_r2, why);
        else
            rc = load_v3_blob(e, dirs, "k_dsv41_router_v6_r6_16x48.bin", "missing k_dsv41_router_v6_r6_16x48.bin (DSV41_ROUTER_V6_R2)",
                              PL_V6_RT_R2_LDS, 96u, 54448u, UINT64_C(0x2a327b1421364108), &e->router_v6_r2, why);
        if (rc) return rc;
    }
    if (dsv41_router_m1024_enabled()) {
        int rc = load_v3_blob(e, dirs, "k_dsv41_router_r4_16x48.bin", "missing k_dsv41_router_r4_16x48.bin (DSV41_ROUTER_M1024)",
                              PL_RT_R4_LDS, 96u, 57372u, UINT64_C(0x1daba66c46271843), &e->router_r4, why);
        if (!rc) rc = load_v3_blob(e, dirs, "k_dsv41_router_p_d3_32x48.bin", "missing k_dsv41_router_p_d3_32x48.bin (DSV41_ROUTER_M1024)",
                                   PL_RT_P_LDS, 96u, 29492u, UINT64_C(0x2555dbd5a1ef9a9b), &e->router_p, why);
        if (rc) return rc;
    }
    if (dsv41_router_v6f_r7_enabled()) {
        int rc = load_v3_blob(e, dirs, "k_dsv41_router_v6f_r7_mc4_16x48.bin",
                              "missing k_dsv41_router_v6f_r7_mc4_16x48.bin (DSV41_ROUTER_V6F_R7)",
                              PL_V6F_RT_R7_LDS, 96u, 55228u, UINT64_C(0xbdabbbe65358b1a3), &e->router_v6f_r7, why);
        if (rc) return rc;
    }
    if (dsv41_router_r6m17_enabled()) {
        int rc = load_v3_blob(e, dirs, "k_dsv41_router_r6m17_16x48.bin", "missing k_dsv41_router_r6m17_16x48.bin (DSV41_ROUTER_R6M17)",
                              PL_R6M17_LDS, 96u, 54444u, UINT64_C(0x3516eafb0f34ffd1), &e->router_r6m17, why);
        if (rc) return rc;
    }
    if (dsv41_router_s8_enabled()) {
        int rc = load_v3_blob(e, dirs, "k_dsv41_router_r9_s8v2_64x32.bin", "missing k_dsv41_router_r9_s8v2_64x32.bin (DSV41_ROUTER_S8)",
                              PL_RT_S8_LDS, 96u, 15280u, UINT64_C(0x843acffee8cd9099), &e->router_s8, why);
        if (rc) return rc;
    }
    if (dsv41_router_sort4_enabled()) {
        int rc = load_v3_blob(e, dirs, "k_dsv41_router_r4_sort4_16x48.bin", "missing k_dsv41_router_r4_sort4_16x48.bin (DSV41_ROUTER_SORT4)",
                              PL_RT_R4_LDS, 96u, 57828u, UINT64_C(0xacb57e481df81796), &e->router_r4_sort4, why);
        if (!rc) rc = load_v3_blob(e, dirs, "k_dsv41_router_p_d3_sort4_32x48.bin", "missing k_dsv41_router_p_d3_sort4_32x48.bin (DSV41_ROUTER_SORT4)",
                                   PL_RT_P_LDS, 96u, 30832u, UINT64_C(0xedf6235a48abd989), &e->router_p_sort4, why);
        if (rc) return rc;
    }
    if (dsv41_push_st16_enabled()) {
        const int rc = load_v3_blob(e, dirs, "k_dsv41_ar_push_st16.bin", "missing k_dsv41_ar_push_st16.bin (DSV41_PUSH_ST16)", 0u, 72u, 1268u, UINT64_C(0x616c9e592d9c5aa9), &e->kern_push_st16, why);
        if (rc) return rc;
    }
    if (dsv41_wob_push_mode() == 2) {
        const int rc = load_v3_blob(e, dirs, "k_dsv41_gemm_tdm_wo_b_line.bin", "missing k_dsv41_gemm_tdm_wo_b_line.bin (DSV41_WOB_PUSH=2)", 204800u, 216u, 4124u, UINT64_C(0x81776b4c57bc4290), &e->kern_wob_line, why);
        if (rc) return rc;
    }
    if (dsv41_seam_s4_mode()) {
        const int rc = dsv41_seam_s4_mode() == 1 ?
            load_v3_blob(e, dirs, "k_dsv41_hc_seam_s4.bin", "missing k_dsv41_hc_seam_s4.bin (DSV41_SEAM_S4)", PL_SEAM_S4_LDS, 216u, 21912u, UINT64_C(0x01c167da8fa9d702), &e->kern_seam_s4, why) :
            load_v3_blob(e, dirs, "k_dsv41_hc_seam_s4_bf16.bin", "missing k_dsv41_hc_seam_s4_bf16.bin (DSV41_SEAM_S4)", PL_SEAM_S4_BF16_LDS, 216u, 15084u, UINT64_C(0x1c8f00f10ab59e2e), &e->kern_seam_s4, why);
        if (rc) return rc;
    }
    if (dsv41_seam_small_nt_enabled()) {      /* order of dsv41_launch_wob_small_nt */
        static const struct { const char *name, *missing; uint32_t lds; size_t size; uint64_t fnv; } nt[PL_WOB_SMALL_NT_KERNELS] = {
            {"k_dsv41_gemm_tdm_wo_b_line_nt.bin", "missing k_dsv41_gemm_tdm_wo_b_line_nt.bin (DSV41_SEAM_SMALL_NT)", 204800u, 4124u, UINT64_C(0x3880625517afde70)},
            {"k_dsv41_gemm_mxfp8_m32x32_k4_sysnt.bin", "missing k_dsv41_gemm_mxfp8_m32x32_k4_sysnt.bin (DSV41_SEAM_SMALL_NT)", 16384u, 3660u, UINT64_C(0x8e02897bfe5b8099)},
            {"k_dsv41_gemm_mxfp8_c512_m32n64_k256_c4x2_sysnt.bin", "missing k_dsv41_gemm_mxfp8_c512_m32n64_k256_c4x2_sysnt.bin (DSV41_SEAM_SMALL_NT)", 105792u, 9440u, UINT64_C(0x64c1ec3e9c0921e3)},
        };
        for (int i = 0; i < PL_WOB_SMALL_NT_KERNELS; ++i) {
            const int rc = load_v3_blob(e, dirs, nt[i].name, nt[i].missing, nt[i].lds, 216u, nt[i].size, nt[i].fnv, &e->kern_wob_small_nt[i], why);
            if (rc) return rc;
        }
    }
    if (dsv41_push_nt_enabled()) {      /* order of dsv41_launch_push_nt */
        static const struct { const char *name, *missing; uint32_t lds, karg; size_t size; uint64_t fnv; } nt[PL_PUSH_NT_KERNELS] = {
            {"k_dsv41_ar_push_sysnt.bin", "missing k_dsv41_ar_push_sysnt.bin (DSV41_PUSH_NT)", 0u, 72u, 960u, UINT64_C(0xed1f4affb092902c)},
            {"k_dsv41_gemm_mxfp8_v3_k1_m32n64_c3x2_nb3_sysnt.bin", "missing k_dsv41_gemm_mxfp8_v3_k1_m32n64_c3x2_nb3_sysnt.bin (DSV41_PUSH_NT)", 154432u, 216u, 8512u, UINT64_C(0x76fe33b06494a5ea)},
            {"k_dsv41_gemm_mxfp8_v5_m64n64_c1x1_nb3_nt_sysnt.bin", "missing k_dsv41_gemm_mxfp8_v5_m64n64_c1x1_nb3_nt_sysnt.bin (DSV41_PUSH_NT)", 111936u, 216u, 14272u, UINT64_C(0x1575d0296576cbfb)},
            {"k_dsv41_gemm_mxfp8_c512_m128n128_k256_c4x2_sysnt.bin", "missing k_dsv41_gemm_mxfp8_c512_m128n128_k256_c4x2_sysnt.bin (DSV41_PUSH_NT)", 291456u, 216u, 45452u, UINT64_C(0xf0ceb608a3f0c0b1)},
            {"k_dsv41_gemm_mxfp8_wob_m128n160_k256_c4x2_sysnt.bin", "missing k_dsv41_gemm_mxfp8_wob_m128n160_k256_c4x2_sysnt.bin (DSV41_PUSH_NT)", 311616u, 216u, 19900u, UINT64_C(0x8590b78e54ece384)},
        };
        for (int i = 0; i < PL_PUSH_NT_KERNELS; ++i) {
            const int rc = load_v3_blob(e, dirs, nt[i].name, nt[i].missing, nt[i].lds, nt[i].karg, nt[i].size, nt[i].fnv, &e->kern_push_nt[i], why);
            if (rc) return rc;
        }
    }
    if (dsv41_seam_v7_bf16_enabled()) {
        const int rc = load_v3_blob(e, dirs, "k_dsv41_hc_seam_tg4c_v7_bf16.bin", "missing k_dsv41_hc_seam_tg4c_v7_bf16.bin (DSV41_SEAM_V7_BF16)",
                                    PL_V7_SEAM_BF16_LDS, 216u, 39832u, UINT64_C(0x2b50832b5a21478a), &e->kern_seam_v7, why);
        if (rc) return rc;
    }
    if (dsv41_seam_v6_pack_enabled() && !dsv41_seam_v7_bf16_enabled() && dsv41_seam_tg4c_enabled()) {
        int rc = load_v3_blob(e, dirs, "k_dsv41_hc_seam_tg4c_v6_pack2.bin", "missing k_dsv41_hc_seam_tg4c_v6_pack2.bin (DSV41_SEAM_V6_PACK)",
                              PL_V6_SEAM_PACK_LDS, 216u, 55984u, UINT64_C(0xc709c4b86c7f923d), &e->kern_seam_v6, why);
        if (rc) return rc;
    }
    if (dsv41_moe_gu_v6c_real_enabled() && dsv41_kernel_needs_big(K_MOE_GU)) {
        int rc;
        if (dsv41_moe_gu_exit_all_enabled())
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb2_nt_exit1.bin",
                              "missing k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb2_nt_exit1.bin (DSV41_MOE_GU_EXIT_ALL)",
                              PL_V6C_GU_S2NB2_LDS, 112u, 8036u, UINT64_C(0xa6c9a7c2f8a363c8), &e->kern_moe_gu_v6c_s2nb2, why);
        else
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb2_nt.bin", "missing k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb2_nt.bin (DSV41_MOE_GU_V6C_REAL)",
                              PL_V6C_GU_S2NB2_LDS, 112u, 7980u, UINT64_C(0x202c2b06ec60e065), &e->kern_moe_gu_v6c_s2nb2, why);
        if (rc) return rc;
        if (dsv41_moe_gu_exit_enabled())
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_v6c_w15_s10_s1nb3_nt_exit1.bin", "missing k_dsv41_moe_gu_w4a8_v6c_w15_s10_s1nb3_nt_exit1.bin (DSV41_MOE_GU_EXIT)",
                              PL_V6C_GU_S1NB3_LDS, 112u, 8604u, UINT64_C(0x24c392084eaa934e), &e->kern_moe_gu_v6c_s1nb3, why);
        else
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_v6c_w15_s10_s1nb3_nt.bin", "missing k_dsv41_moe_gu_w4a8_v6c_w15_s10_s1nb3_nt.bin (DSV41_MOE_GU_V6C_REAL)",
                              PL_V6C_GU_S1NB3_LDS, 112u, 8548u, UINT64_C(0xdca7b7fd3e15d5fb), &e->kern_moe_gu_v6c_s1nb3, why);
        if (rc) return rc;
        if (dsv41_moe_gu_exit_all_enabled())
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb3_ntrt_exit1.bin",
                              "missing k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb3_ntrt_exit1.bin (DSV41_MOE_GU_EXIT_ALL)",
                              PL_V6C_GU_S2NB3_LDS, 112u, 8140u, UINT64_C(0x3c7e828769763ed6), &e->kern_moe_gu_v6c_s2nb3, why);
        else
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb3_ntrt.bin", "missing k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb3_ntrt.bin (DSV41_MOE_GU_V6C_REAL)",
                              PL_V6C_GU_S2NB3_LDS, 112u, 8084u, UINT64_C(0xa86e05f6e539fb8f), &e->kern_moe_gu_v6c_s2nb3, why);
        if (rc) return rc;
    }
    if (dsv41_seam16_enabled()) {
        int rc = load_v3_blob(e, dirs, "k_dsv41_hc_seam_s16_n2_push.bin",
                              "missing k_dsv41_hc_seam_s16_n2_push.bin (DSV41_SEAM16)",
                              PL_SEAM16_N2_LDS, 216u, 33604u, UINT64_C(0xb927dc80a3dd41e7), &e->kern_seam16_n2, why);
        if (rc) return rc;
        rc = load_v3_blob(e, dirs, "k_dsv41_hc_seam_s16_n5_push.bin",
                          "missing k_dsv41_hc_seam_s16_n5_push.bin (DSV41_SEAM16)",
                          PL_SEAM16_N5_LDS, 216u, 35732u, UINT64_C(0xda8d62ad98faae7f), &e->kern_seam16_n5, why);
        if (rc) return rc;
    }
    if (dsv41_gemm_m1024_enabled()) {
        if (!e->kern[K_GEMM_M1024_64].code[0])  { *why = "missing k_dsv41_gemm_mxfp8_c512_m64n128_k128_nb4.bin (DSV41_GEMM_M1024)"; return -2; }
        if (!e->kern[K_GEMM_M1024_128].code[0]) { *why = "missing k_dsv41_gemm_mxfp8_c512_m128n128_k128_nb4.bin (DSV41_GEMM_M1024)"; return -2; }
        if (!e->kern[K_GEMM_C512_0].code[0] || !e->kern[K_GEMM_C512_1].code[0]) {
            *why = "missing c512_0 / c512_1 blob (DSV41_GEMM_M1024)"; return -2;
        }
    }
    if (dsv41_seam16_bf16_enabled()) {
        int rc = load_v3_blob(e, dirs, "k_dsv41_hc_seam16_bf16_n2k64.bin",
                              "missing k_dsv41_hc_seam16_bf16_n2k64.bin (DSV41_SEAM16_BF16)",
                              PL_SEAM16_N2_LDS, 216u, 30324u, UINT64_C(0x67d635c03e4e204f), &e->kern_seam16_bf16_n2, why);
        if (rc) return rc;
        rc = load_v3_blob(e, dirs, "k_dsv41_hc_seam16_bf16_n5.bin",
                          "missing k_dsv41_hc_seam16_bf16_n5.bin (DSV41_SEAM16_BF16)",
                          PL_SEAM16_N5_LDS, 216u, 31240u, UINT64_C(0x2ea1c44e0f791921), &e->kern_seam16_bf16_n5, why);
        if (rc) return rc;
    }
    if (dsv41_scorer_mqa_enabled()) {
        int rc = load_v3_blob(e, dirs, "k_dsv41_mqa_indexer.bin",
                              "missing k_dsv41_mqa_indexer.bin (DSV41_SCORER_MQA)",
                              PL_SCORER_MQA_LDS, PL_SCORER_MQA_KARG, 10828u, UINT64_C(0x91fbf9f2bc33c8df), &e->kern_scorer_mqa, why);
        if (rc) return rc;
    }
    if (dsv41_moe_gu_r32_enabled()) {
        int rc;
        if (dsv41_moe_gu_exit_all_enabled())
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_r32_exit1.bin",
                              "missing k_dsv41_moe_gu_w4a8_r32_exit1.bin (DSV41_MOE_GU_EXIT_ALL)",
                              PL_GU_R32_LDS, 112u, 14412u, UINT64_C(0x922d1bf0ac051239), &e->kern_moe_gu_r32, why);
        else
            rc = load_v3_blob(e, dirs, "k_dsv41_moe_gu_w4a8_r32.bin",
                              "missing k_dsv41_moe_gu_w4a8_r32.bin (DSV41_MOE_GU_R32)",
                              PL_GU_R32_LDS, 112u, 14356u, UINT64_C(0x142683f23f07fb5a), &e->kern_moe_gu_r32, why);
        if (rc) return rc;
    }
    if (dsv41_moe_dn_sh_m384_enabled()) {
        int rc = load_v3_blob(e, dirs, "k_dsv41_moe_dn_w4a8_v4r1_s2nb3_sh1_dr_w2.bin",
                              "missing k_dsv41_moe_dn_w4a8_v4r1_s2nb3_sh1_dr_w2.bin (DSV41_MOE_DN_SH_M384)",
                              PL_MOE_DN_SH_M384_LDS, PL_MOE_DN_SH_M384_KARG, 9764u,
                              UINT64_C(0xfee73fbd5af0cf7c), &e->kern_dn_sh_m384, why);
        if (rc) return rc;
    }
    return 0;
}

static void free_shadows(Dsv41Engine *e) {
    for (int r = 0; r < EN_RANKS; ++r) for (int t = 0; t < 2; ++t) { free(e->kshadow[r][t]); e->kshadow[r][t] = NULL; }
}

/* Decimal bits: WO_B 1, AR_PUSH 2. Add 8 to admit TG8 and TG4C consumers. */
static int en_lp_config(Dsv41Engine *e, const char *lm, int n_gpu, int allow_missing, const char **why) {
    e->lamport_mask = 0;
    if (!lm || !*lm || !strcmp(lm, "0")) return 0;
    unsigned long mask = strtoul(lm, NULL, 10);
    if (lm[strspn(lm, "0123456789")] || !(mask & 3) || (mask & ~11ul) || !kfd_mgpu_enqueue_lamport ||
        n_gpu != EN_RANKS || allow_missing || !g_seam_push) {
        *why = "DSV41_LAMPORT_OVERLAP needs 1..3 or 9..11, TP4, all blobs, push seams, Lamport runtime";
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
        fprintf(stderr, "engine: Lamport overlap mask %u (1 WO_B, 2 AR, +8 allow tg8 / tg4c)\n", e->lamport_mask);
    /* Only the in-register M1 and big2d M6 variants have the corresponding plane layout. */
    if (g_gemm_plane && (!g_gemm_m16_inreg || !g_gemm_big2d)) {
        *why = "DSV41_GEMM_PLANE=1 requires DSV41_GEMM_M16_INREG=1 and DSV41_GEMM_BIG2D=1";
        return -2;
    }
    if (dsv41_kernel_needs_big(K_MOE_GU) && !g_gu_tile) {
        *why = "DSV41_MOE_GU_BIG=1 requires DSV41_MOE_GU_TILE=1";
        return -2;
    }
    if (dsv41_dn_run_enabled() && !dsv41_kernel_needs_big(K_MOE_DN)) {
        *why = "DSV41_MOE_DN_RUN requires DSV41_MOE_DN_BIG=1";
        return -2;
    }
    if (dsv41_gu_run_mode() && !dsv41_kernel_needs_big(K_MOE_GU)) {
        *why = "DSV41_MOE_GU_RUN requires DSV41_MOE_GU_BIG=1";
        return -2;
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

void *dsv41_engine_buf(Dsv41Engine *e, int rank, int buf) {
    if (rank < 0 || rank >= e->n_rank || buf <= B_NONE || buf >= B_COUNT || !e->arena.size[buf]) return NULL;
    return e->arena_va[rank] + e->arena.off[buf];
}

int dsv41_engine_step(Dsv41Engine *e, uint32_t M, const char **why) {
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
enum { LP_WO = 1, LP_AR = 2, LP_WIDE = 8 };
_Static_assert(PL_LAMPORT_SLOTS == 3 && B_INBOX2 == B_INBOX0 + 2, "slot layout");
_Static_assert(KC_SEAM + 32u*4u <= KC_ROUTER && KC_ROUTER + 96u*4u <= KC_MOE &&
               KC_MOE + 80u*4u <= KC_GEMM && KC_GEMM + 160u*4u <= 4096u, "decode counter regions");

/* The slot is polled and rearmed at SYS scope, including the local rank.
 * Reject even read/read aliases beyond the expected mailbox, counter
 * regions and sticky flag. This also covers fused zero-after-read (zrd). */
static int en_lp_pair(const Dsv41Launch *p, const Dsv41Launch *s, unsigned mask) {
    /* s4 was never tested with the overlap */
    if (!mask || (s->kernel != K_HC_SEAM && s->kernel != K_HC_POST) || dsv41_launch_seam_s4(s) || dsv41_launch_seam16(s) || dsv41_launch_seam16_bf16(s)) return 0;
    if (!p || p + 1 != s || !s->M || s->M > PL_MAX_M || s->M != p->M ||
        p->lamport_slot >= PL_LAMPORT_SLOTS || s->lamport_slot != p->lamport_slot ||
        !p->grid_wgs || p->cluster || !s->grid_wgs || s->grid_wgs != 10u*dsv41_seam_groups(s->M) ||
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
    } else {
        if (!((p->kernel >= K_GEMM_M1 && p->kernel <= K_GEMM_M6) ||
              p->kernel == K_GEMM_K4 || p->kernel == K_GEMM_M32 || p->kernel == K_GEMM_K8 ||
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
        for (int k = 0; k < p->n_rd; ++k) if (p->rd[k] == b) return 0;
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

/* DSV41_ROUTER_M1024: r4 and p_d3 need up to 256 empty CUs, and the kernel behind them reads the task list and n_tasks, which are plain stores.
 * Hence a full wait on both sides (AGENT acquire and release), also with the
 * broad overlap. 1: launch i is such a router, or the launch with work before it is one. */
static int en_rt_alone(const Dsv41Plan *plan, const uint32_t *grid, uint32_t i, uint32_t first) {
    if (dsv41_launch_router_m1024(&plan->l[i]) || dsv41_launch_router_s8(&plan->l[i])) return 1;
    while (i > first && !grid[i-1]) --i;
    return i > first && (dsv41_launch_router_m1024(&plan->l[i-1]) || dsv41_launch_router_s8(&plan->l[i-1]));
}

/* DSV41_PAIR_RT_SHGU, TP4 only: SH_GU directly behind the router drops its barrier. The two reach no common buffer (router: xn, its
 * parts, ids, weights, tasks, counters + KC_ROUTER; SH_GU: xq -> sh_act). The router keeps its own barrier, so its groups, which wait
 * for each other, are queued first; SH_GU waits for no other group, so it always ends and frees its CUs. The next packet has a barrier
 * and waits for both. Everything is checked here again: a changed plan falls back to the barrier. */
static int en_pair_rt_shgu(const Dsv41Plan *plan, const uint32_t *grid, uint32_t i, uint32_t first) {
    if (i <= first) return 0;
    const Dsv41Launch *p = &plan->l[i-1], *s = &plan->l[i];
    if (p->kernel != K_ROUTER || dsv41_launch_router_m1024(p) || dsv41_launch_router_s8(p) || s->kernel != K_GEMM_V3_SH_GU || p->M != s->M || p->layer != s->layer || s->cluster > 1 ||
        !p->grid_wgs || !s->grid_wgs || grid[i-1] != p->grid_wgs || grid[i] != s->grid_wgs) return 0;
    uint8_t rd[B_COUNT] = {0}, wr[B_COUNT] = {0};
    (void)dsv41_engine_needs_barrier(p, rd, wr);
    return !dsv41_engine_needs_barrier(s, rd, wr);
}

/* DSV41_INDEX_GROUP, TP4 only, 97..384 rows. Plan order of an index layer, and the queue order here ("/" = barrier):
 *     WQKV_A, COMP, CSA2, idx_key, dual_qkv, WQ_B, idx_iqw   ->   WQKV_A + COMP / dual_qkv + CSA2 / idx_key + WQ_B + idx_iqw
 *     WQ_B, idx_iqw (layers that reuse the keys)             ->   WQ_B + idx_iqw
 * DSV41_INDEX_GROUP=2 takes the score and the select along, WQ_B moves next to the select root:
 *     ..., WQ_B, idx_iqw, score, filter, root   ->   WQKV_A + COMP / dual_qkv + CSA2 / idx_iqw + idx_key / score / filter / root + WQ_B
 *     WQ_B, idx_iqw, score, filter, root        ->   idx_iqw / score / filter / root + WQ_B
 * A place where that does not fit (one-launch select, a launch without work ...) gets the groups of value 1.
 * Dependences: WQKV_A > dual_qkv > WQ_B, idx_iqw; COMP > CSA2 > idx_key; idx_iqw, idx_key > score > filter > root. The first packet of a group and the one behind it have a
 * barrier. No kernel of a group waits for another launch or for other groups of its own (clusters are placed as a unit).
 * Only the plan order and the kernels that ran side by side on a GPU are taken (exception: the DSV41_SELECT_W3 root next to
 * WQ_B, checked on the CPU only); everything else stays in plan order with all barriers. */
enum { IX_WQKV_A = 1, IX_COMP, IX_CSA2, IX_KEY, IX_DUAL, IX_WQ_B, IX_IQW, IX_SCORE, IX_FILT, IX_ROOT, IX_MAX = 10 };
static const struct { uint8_t n, plan[IX_MAX], ord[IX_MAX], nb[IX_MAX]; } EN_IX[4] = {
    {7, {IX_WQKV_A, IX_COMP, IX_CSA2, IX_KEY, IX_DUAL, IX_WQ_B, IX_IQW}, {0, 1, 4, 2, 3, 5, 6}, {0, 1, 0, 1, 0, 1, 1}},
    {2, {IX_WQ_B, IX_IQW}, {0, 1}, {0, 1}},
    {10, {IX_WQKV_A, IX_COMP, IX_CSA2, IX_KEY, IX_DUAL, IX_WQ_B, IX_IQW, IX_SCORE, IX_FILT, IX_ROOT}, {0, 1, 4, 2, 6, 3, 7, 8, 9, 5}, {0, 1, 0, 1, 0, 1, 0, 0, 0, 1}},
    {5, {IX_WQ_B, IX_IQW, IX_SCORE, IX_FILT, IX_ROOT}, {1, 2, 3, 4, 0}, {0, 0, 0, 0, 1}},
};
static int en_ix_kind(const Dsv41Launch *l) {
    if (l->M < PL_V3_MIN_M || l->M > PL_V3_SH_MAX_M || l->layer >= PL_LAYERS) return 0;
    switch (l->kernel) {
    case K_CSA2:      return IX_CSA2;
    case K_INDEX_KEY: return IX_KEY;
    case K_DUAL_QKV:  return IX_DUAL;
    case K_INDEX_IQW: return dsv41_launch_iqw_v3(l) ? IX_IQW : 0;
    case K_INDEX_H32: return dsv41_launch_h32_v3(l) || dsv41_launch_h32_v4(l) || dsv41_launch_scorer_mqa(l) ? IX_SCORE : 0;
    case K_SELECT1:   return dsv41_launch_sel2_filter_v4(l) || dsv41_launch_sel2_filter_w3(l) || dsv41_launch_sel2_filter_w3_q22(l) ? IX_FILT :
                             dsv41_launch_sel2_root_v4(l) || dsv41_launch_sel2_root_w3(l) ? IX_ROOT : 0;
    case K_GEMM_V3_K1_C1X1: return l->wt == W_WQKV_A ? IX_WQKV_A : l->wt == W_COMP ? IX_COMP : 0;
    case K_GEMM_V3_K1_WOB:  return l->wt == W_COMP ? IX_COMP : 0;
    case K_GEMM_V5_M32N64:  return l->wt == W_WQKV_A ? IX_WQKV_A : 0;
    case K_GEMM_V5_M64N64: case K_GEMM_V5_M64N128: return l->wt == W_WQ_B ? IX_WQ_B : 0;
    default: return 0;
    }
}
/* declared sets as bits, same rule as dsv41_engine_needs_barrier (counters, inboxes and zeroed inputs count as writes) */
typedef struct { unsigned __int128 rd, wr; } EnSets;
_Static_assert(B_COUNT <= 128, "one bit per buffer");
static inline EnSets en_ix_sets(const Dsv41Launch *l) {
    EnSets s = {0, 0};
    for (int j = 0; j < l->n_wr; ++j) s.wr |= (unsigned __int128)1 << l->wr[j];
    for (int j = 0; j < l->n_rd; ++j) {
        const int b = l->rd[j];
        if (b == B_COUNTERS || b == B_INBOX0 || b == B_INBOX1 || b == B_INBOX2 || ((l->zrd >> j) & 1)) s.wr |= (unsigned __int128)1 << b;
        else s.rd |= (unsigned __int128)1 << b;
    }
    return s;
}
static inline int en_ix_conflict(const EnSets *a, const EnSets *b) { return ((a->rd & b->wr) | (a->wr & (b->rd | b->wr))) != 0; }
/* does EN_IX row g start at launch i? Checks the declared sets of every two launches that lose their order. */
static int en_ix_fits(const Dsv41Engine *e, const Dsv41Plan *P, uint32_t i, uint32_t last, int g) {
    if (last - i < EN_IX[g].n) return 0;
    const Dsv41Launch *l = &P->l[i];
    const int n = EN_IX[g].n;
    for (int k = 0; k < n; ++k)
        if (en_ix_kind(l + k) != EN_IX[g].plan[k] || l[k].M != l->M || l[k].layer != l->layer || !e->grid[0][i + k]) return 0;
    EnSets s[IX_MAX];
    for (int k = 0; k < n; ++k) s[k] = en_ix_sets(l + k);
    for (int a = 0; a < n; ++a) {
        int sep = 0;
        for (int b = a + 1; b < n; ++b) {
            sep |= !EN_IX[g].nb[b];
            const int x = EN_IX[g].ord[a], y = EN_IX[g].ord[b];
            if (sep && x < y) continue;
            if (en_ix_conflict(&s[x], &s[y])) return 0;
        }
    }
    return 1;
}
/* EN_IX row for launch i, else -1. Value 2 tries its own rows first */
static int en_ix_at(const Dsv41Engine *e, const Dsv41Plan *P, uint32_t i, uint32_t last) {
    const int k0 = en_ix_kind(&P->l[i]);
    if (k0 != IX_WQKV_A && k0 != IX_WQ_B) return -1;
    for (int g = e->index_group == 2 ? 3 : 1; g >= 0; --g)
        if (EN_IX[g].plan[0] == k0 && en_ix_fits(e, P, i, last, g)) return g;
    return -1;
}
/* queue order of [first, last); returns the number of packets that lose their barrier */
static uint32_t en_ix_order(Dsv41Engine *e, const Dsv41Plan *P, uint32_t first, uint32_t last) {
    uint32_t lost = 0;
    for (uint32_t i = first; i < last; ) {
        const int g = en_ix_at(e, P, i, last);
        if (g < 0) { e->enq_ord[i] = i; e->enq_nb[i] = 0; ++i; continue; }
        for (uint32_t k = 0; k < EN_IX[g].n; ++k) {
            e->enq_ord[i + k] = i + EN_IX[g].ord[k];
            lost += e->enq_nb[i + k] = EN_IX[g].nb[k];
        }
        i += EN_IX[g].n;
    }
    return lost;
}
static inline uint32_t en_ix_launch(const Dsv41Engine *e, uint32_t q) { return e->ix_on ? e->enq_ord[q] : q; }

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

/* A full ratio-2 tile stores eight consecutive page ids unmodified.
 * Use that existing CPU copy as an exact shadow for both ratios. Only
 * full committed tiles checked for the same pool size can be retained.
 * The normal tc_fill handles the suffix, duplicate runs and every miss. */
static void reuse_prefix(Dsv41Engine *e, const Dsv41IndexSetup *in) {
    Dsv41TileCache *c = e->tcache;
    if (!c || !c->stride || c->broken || c->pages != in->pages) return;
    const uintptr_t base = (uintptr_t)c->bt, stride = (uintptr_t)c->stride * sizeof(uint32_t);
    for (uint32_t i = 0; i < in->count; ++i) {
        const Dsv41IndexRun *r = in->runs + i;
        const uintptr_t p = (uintptr_t)r->pids;
        if (p < base || (p - base) % stride || (p - base) / stride >= c->slots) continue;
        const uint32_t s = (p - base) / stride;
        if (c->seen[s] == c->gen[s]) continue;
        uint32_t *v = c->valid + 2 * s;
        uint32_t n = r->first_position / 128;
        if (n > v[0]) n = v[0];
        if (n > v[1] / 2) n = v[1] / 2;
        if (!n || n > c->t2 || n > c->t1 / 2 || r->n_pages > c->stride ||
            n > r->n_pages / 8) continue;
        const uint64_t off = c->base + (uint64_t)s * ((uint64_t)c->t1 + c->t2);
        if (off + n > e->index_stage->capacity) continue;
        if (memcmp(e->index_stage->tiles + off, r->pids, (size_t)n * sizeof(Dsv41IndexTile))) continue;
        v[0] = n;
        v[1] = 2 * n;
        c->seen[s] = c->gen[s];
    }
}

static int prepare_impl(Dsv41Engine *e, uint32_t M, const char **why, int pipe) {
    static const char *sink;
    if (!why) why = &sink;
    if (!e || !e->n_rank) { *why = "engine not initialized"; return -1; }
    if (!M || M > e->max_m) { *why = "M above the engine capacity"; return -1; }
    static int reuse = -1;
    if (reuse < 0) {
        const char *opt = getenv("DSV41_TILE_REUSE");
        reuse = opt && !strcmp(opt, "1");
    }
    if (reuse && e->ix_publish_pending && e->tcache) e->tcache->broken = 1;
    e->ix_publish_pending = 0;   /* a failed earlier step must not leave a stale publish */
    int checked = 0;
    uint64_t t0 = en_ns(), t1;
    const int seed = e->draft_batch && e->draft_seed_only;
    if (e->no_logits && (!seed || !(e->flags & PL_MID_PREFILL))) { *why = "invalid prefill shortcut"; return -2; }
    if (e->early_end && !e->no_logits) { *why = "early end needs a step without logits"; return -2; }
    if (e->early_end_m && (e->early_end || e->early_end_m >= M)) { *why = "early end mixed needs 0 < M_lo < M and not Stage A"; return -2; }
    const uint32_t m_lo = e->early_end_m ? e->early_end_m : M;
    /* big steps (M > PL_MAX_M): routed DN mode 2 + ar_push. Mode 3 pushes all M rows serially from its 80
     * last-arriver workgroups, slow at 1024 rows. The fused shared expert takes <= PL_MAX_M rows, and the
     * draft layers run 5 rows per verify run. With DSV41_DRAFT_FUSE_SH=1, moe() checks M <= PL_MAX_M per
     * layer group so draft layers keep fused shared whenever 5*batch <= PL_MAX_M even when target M > PL_MAX_M.
     * In Stage B (early_end_m > 0), keep PL_FUSE_MOE|PL_FUSE_SHARED whenever M_lo <= PL_MAX_M too. */
    const int over_base = dsv41_draft_fuse_sh_enabled() ? (M > PL_MAX_M && (!e->draft_batch || seed || 5 * e->draft_batch > PL_MAX_M) && (!dsv41_moe_dn_sh_m384_enabled() || M > PL_MOE_DN_SH_M384_MAX_M)) : dsv41_moe_dn_sh_m384_enabled() ? (M > PL_MOE_DN_SH_M384_MAX_M || (M <= PL_MAX_M && e->draft_batch && !seed && 5 * e->draft_batch > PL_MAX_M)) : (M > PL_MAX_M || (e->draft_batch && !seed && 5 * e->draft_batch > PL_MAX_M));
    const int over = e->early_end_m ? (over_base && m_lo > PL_MAX_M) : over_base;
    const uint32_t f = (e->flags & ~(PL_SEED_HEAD | PL_MID_PREFILL | PL_EARLY_END | PL_EARLY_END_MIXED | (over ? PL_FUSE_MOE | PL_FUSE_SHARED : 0u))) |
        (e->no_logits ? PL_MID_PREFILL | (e->early_end ? PL_EARLY_END : 0u) : seed ? (e->flags & PL_SEED_HEAD) : 0u) |
        (e->early_end_m ? PL_EARLY_END_MIXED : 0u);
    if (e->tmpl.flags != f || e->tmpl_rows != e->draft_rows || e->tmpl_m != M || e->tmpl_m_lo != e->early_end_m ||
        e->tmpl_batch != e->draft_batch || e->tmpl_seed != e->draft_seed_only) {
        e->tmpl_m = 0;
        if (dsv41_plan_step_split(&e->tmpl, M, m_lo, f)) { *why = "plan"; return -2; }
        if (e->draft_rows && (e->draft_seed_only || !e->draft_batch || (e->early_end_m ? e->draft_rows > m_lo : e->draft_rows >= M))) { *why = "mixed draft shape"; return -2; }
        if (e->early_end) {
            if (dsv41_plan_end_early(&e->tmpl)) { *why = "early end"; return -2; }
        } else if (e->draft_batch && dsv41_append_draft_rows(&e->tmpl, m_lo, e->draft_batch,
                e->draft_seed_only ? 0 : e->draft_rows ? e->draft_rows : m_lo)) { *why = "DSpark append"; return -2; }
        if (dsv41_plan_check(&e->tmpl, &e->arena, why)) return -3;
        checked = 1;
        e->tmpl_builds++;
        e->tmpl_rows = e->draft_rows; e->tmpl_m = M; e->tmpl_m_lo = e->early_end_m; e->tmpl_batch = e->draft_batch; e->tmpl_seed = e->draft_seed_only;
    }
    t1 = en_ns(); e->ns_plan += t1 - t0; t0 = t1;
    int n_idx = 0;
    for (int r = 0; r < e->n_rank; ++r) n_idx += e->index_in[r] != NULL;
    /* the template was validated when it was built (a failed check leaves tmpl_m 0: rebuilt next step)
     * and nothing writes it after that, so the index expansion's "validated src" holds without a re-check */
    (void)checked;
    t1 = en_ns(); e->ns_tcheck += t1 - t0; t0 = t1;
    if (n_idx && (n_idx != e->n_rank)) { *why = "index inputs bound on some ranks only"; return -10; }
    if (n_idx && ix_common(e)) {
        /* The first two window-only layers precede every index expansion. */
        if (pipe && e->tmpl.n > 2 && e->tmpl.l[0].kernel == K_EMBED &&
            e->tmpl.l[1].kernel == K_AR_PUSH) return 1 + reuse;
        if (reuse) reuse_prefix(e, e->index_in[0]);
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
    return prepare_impl(e, M, why, 0);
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
    int same_tmpl, job;                            /* 0 kargs, 1 first enqueue, 2 continuation */
    uint32_t first, last;
    uint64_t cursor[EN_RANKS];                 /* job 3, next untouched aligned karg byte */
    EnRankJob rk[EN_RANKS];
    Dsv41RankCopy copy;
    const void *copy_src;
    int poll_mode;
    unsigned slept[EN_RANKS];
    uint64_t arrival[EN_RANKS];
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
static int kargs_rank(Dsv41Engine *e, int r, int same_tmpl, EnRankJob *j) {
    memset(j, 0, sizeof *j);
    j->why = "";
    if (e->ix_publish_pending && ix_publish_rank(e, r, &j->why)) return j->rc = -11;
    /* Publish the tile deltas on all ranks even if a later export fails. */
    const EnPool *pworker = e->pool;
    if (pworker && pworker->copy && pworker->copy(pworker->copy_src, r) < 0) {
        j->why = "worker text export"; return j->rc = -1;
    }
    uint8_t *cur = e->kshadow[r][e->kcur[r]], *prev = e->kshadow[r][e->kcur[r] ^ 1];
    if (dsv41_kargs_build(&e->plan[r], &e->arena, &e->bind[r], cur, e->kargs_cap, e->off[r], e->grid[r], &j->unbuilt, &j->why))
        return j->rc = -4;
    const uint64_t td = en_ns();
    /* copy the changed lines (runs merged) to the device copy, which holds prev over kshadow_used */
    const Dsv41Plan *p = &e->plan[r];
    const uint32_t ks = dsv41_launch_karg_size(&p->l[p->n - 1]);
    const uint64_t used = (e->off[r][p->n - 1] + (uint64_t)(ks ? ks : 1) + 63) & ~63ull, same = e->kshadow_used[r];
    uint64_t run = UINT64_MAX;
    for (uint64_t o = 0; o <= used; o += 64) {
        const int diff = o < used && (o >= same || line_differs(cur + o, prev + o));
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
    e->kshadow_used[r] = (uint32_t)used;
    e->kcur[r] ^= 1;                           /* per rank: an error on a later rank keeps this one right */
    j->built = used;
    j->ns_diff = en_ns() - td;
    return j->rc = 0;
}

/* Target prologue and epilogue use layer 40. Draft uses 40..43.
 * Keep the modulo rule for any extended caller-supplied plan as well. */
static inline size_t code_offset(const Dsv41Engine *e, const Dsv41EngineKernel *k, const Dsv41Launch *l) {
    if (e->code_copies <= 1) return 0;
    return k->code_stride * (l->layer < PL_LAYERS + 4 ? e->code_slot[l->layer] : l->layer % e->code_copies);
}

/* rank r's packets in plan order on its own GPU's queue (TP4: one rank per GPU), with the per-launch
 * barrier decisions of e->enq_bar (0 skip, 1 barrier, 2 no barrier, 3 Lamport with both fences). Only the fake
 * queues take it from several threads. A real reservation can publish all queues. */
static void enqueue_rank(Dsv41Engine *e, int r, uint32_t first, uint32_t last, EnRankJob *j) {
    const Dsv41Plan *P0 = &e->plan[0];
    const int gpu = dsv41_engine_gpu(e, r);
    /* A suffix continues the same queue and must preserve barrier bits.
     * All four prefixes contained the same nonzero number of packets. */
    const EnPool *pool = e->pool;
    int first_pkt = pool->job != 2;
    j->enq = j->skip = 0;
    for (uint32_t q = first; q < last; ++q) {
        const uint32_t i = en_ix_launch(e, q);
        if (!e->enq_bar[i]) { j->skip++; continue; }
        const Dsv41Launch *l = &P0->l[i];
        const Dsv41EngineKernel *k = ekern(e, l);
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

/* the profiler's dispatch hook shares state across GPUs: enqueue serially while it is attached */
extern uint32_t g_prof_on __attribute__((weak));
static int prof_attached(void) { return &g_prof_on != NULL && g_prof_on; }

static void rank_stats(Dsv41Engine *e, const EnRankJob *j) {
    e->karg_bytes_built += j->built; e->karg_bytes_copied += j->copied; e->ns_kdiff += j->ns_diff;
    for (int k = 0; k < K_COUNT; ++k) e->kdiff_lines[k] += j->kdiff[k];
}

int dsv41_kargs_slice(const Dsv41Plan *p, const Dsv41Arena *a, const Dsv41Bind *b, uint8_t *out, uint64_t cap,
                      uint32_t *off, uint32_t *grid, uint32_t *unbuilt, const char **why,
                      uint32_t first, uint32_t end, uint64_t *cursor);

/* Copyright (C) 2026 Advanced Micro Devices, Inc. All rights reserved.
 * SPDX-License-Identifier: MIT */
/* Each worker owns one rank. The template supplies the full draft shape even
 * during the first slice. Its first two layers use neither compression nor
 * index pointers. The second slice installs the shared index exactly once. */
static void slice_rank(EnPool *p, int r) {
    Dsv41Engine *e = p->e;
    EnRankJob *j = &p->rk[r];
    memset(j, 0, sizeof *j);
    j->why = "";
    j->rc = -1;
    if (!p->first && p->copy(p->copy_src, r) < 0) { j->why = "pipeline wire copy"; return; }
    if (e->ix_publish_pending && ix_publish_rank(e, r, &j->why)) return;
    const Dsv41Plan *plan = p->first ? &e->plan[r] : &e->tmpl;
    const uint64_t begin = p->cursor[r], same = e->kshadow_used[r];
    uint8_t *cur = e->kshadow[r][e->kcur[r]], *prev = e->kshadow[r][e->kcur[r] ^ 1];
    if (dsv41_kargs_slice(plan, &e->arena, &e->bind[r], cur, e->kargs_cap, e->off[r], e->grid[r],
                          &j->unbuilt, &j->why, p->first, p->last, &p->cursor[r])) return;
    if (j->unbuilt) { j->why = "pipeline missing kernargs"; return; }
    const uint64_t td = en_ns(), used = p->cursor[r];
    uint64_t run = UINT64_MAX;
    for (uint64_t o = begin; o <= used; o += 64) {
        const int diff = o < used && (o >= same || line_differs(cur + o, prev + o));
        if (diff && run == UINT64_MAX) run = o;
        if (!diff && run != UINT64_MAX) {
            memcpy(e->kargs[r] + run, cur + run, o - run);
            j->copied += o - run;
            run = UINT64_MAX;
        }
    }
    j->built = used - begin;
    j->ns_diff = en_ns() - td;
    j->rc = 0;
}

/* Only the coordinator accumulates statistics, after acquiring all worker completions. */
static uint64_t poll_count, poll_asleep, poll_max_sum, poll_late;
static int poll_selected;

static void *en_worker(void *arg) {
    EnWorker *w = arg;
    EnPool *p = w->pool;
    uint32_t seen = 0;
    for (;;) {
        uint32_t g;
        unsigned spins = 0, slept = 0;
        /* Stay responsive across a short device step. Bound the extra busy interval
         * and check time only once per 8192 pauses after the normal spin window. */
        const uint64_t deadline = p->poll_mode == 2 ? en_ns() + 32000000ull : 0;
        while ((g = atomic_load_explicit(&p->gen, memory_order_acquire)) == seen) {
            if (atomic_load_explicit(&p->stop, memory_order_relaxed)) return NULL;
            if (++spins < 100000) __builtin_ia32_pause();          /* a few ms: the gap between steps */
            else if (deadline && !slept && ((spins & 8191u) || en_ns() < deadline)) {
                __builtin_ia32_pause();
            } else {
                const struct timespec ts = {0, 50000};
                slept = 1;
                nanosleep(&ts, NULL);
            }
        }
        seen = g;
        if (p->poll_mode && p->job == 3 && !p->first) {
            p->arrival[w->rank] = en_ns();
            p->slept[w->rank] = slept;
        }
        if (p->job == 3) slice_rank(p, w->rank);
        else if (p->job) enqueue_rank(p->e, w->rank, p->first, p->last, &p->rk[w->rank]);
        else kargs_rank(p->e, w->rank, p->same_tmpl, &p->rk[w->rank]);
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
        const char *mode = getenv("DSV41_WORKER_POLL");
        if (mode && strcmp(mode, "0") && strcmp(mode, "1") && strcmp(mode, "2")) {
            free(p);
            return -1;
        }
        p->poll_mode = poll_selected = mode ? *mode - '0' : 0;
        if (mode) fprintf(stderr, "server: DSV41_WORKER_POLL=%d\n", poll_selected);
        p->e = e;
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

/* Copyright (C) 2026 Advanced Micro Devices, Inc. All rights reserved.
 * SPDX-License-Identifier: MIT */
static int pipe_failed;
static uint64_t pipe_steps, pipe_first_ns, pipe_second_ns;
void dsv41_pipe_stats(void) {
    if (poll_selected)
        fprintf(stderr, "server: worker poll %d, first jobs %llu, any slept %llu, last arrival us %.2f, over 25 us %llu\n",
                poll_selected, (unsigned long long)poll_count, (unsigned long long)poll_asleep,
                poll_count ? poll_max_sum * .001 / poll_count : 0., (unsigned long long)poll_late);
    fprintf(stderr, "server: pipeline steps %llu, us step_range to first/second kick %.2f %.2f\n",
            (unsigned long long)pipe_steps, pipe_steps ? pipe_first_ns * .001 / pipe_steps : 0.,
            pipe_steps ? pipe_second_ns * .001 / pipe_steps : 0.);
}

static int pipe_enabled(Dsv41Engine *e, uint32_t first, uint32_t last) {
    static int on = -1;
    if (on < 0) {
        const char *v = getenv("DSV41_PIPE_LAYERS"), *kt = getenv("DSV41_KTIME");
        on = v && !strcmp(v, "1") && !(kt && atoi(kt) > 0);
    }
    if (!on || !e || first || last != PL_MAX_LAUNCH || e->n_gpu != EN_RANKS ||
        e->n_rank != EN_RANKS || e->pre_step || e->overlap || e->index_group ||
        e->lamport_mask || !e->pool || prof_attached()) return 0;
#ifndef SV_DRY
    if (e->allow_missing) return 0;
#endif
    const EnPool *p = e->pool;
    return p->copy && e->index_stage;
}

/* Job 3 prepares a slice. Job 1 always starts it with a SYSTEM acquire and
 * a queue barrier. No worker can append an AQL packet during a doorbell. */
static void pipe_job(EnPool *p, int job) {
    const int sample = p->poll_mode && job == 3 && !p->first;
    const uint64_t submit = sample ? en_ns() : 0;
    p->job = job;
    atomic_store_explicit(&p->done, 0, memory_order_relaxed);
    atomic_fetch_add_explicit(&p->gen, 1, memory_order_release);
    if (job == 3) slice_rank(p, 0);
    else enqueue_rank(p->e, 0, p->first, p->last, &p->rk[0]);
    __builtin_ia32_sfence();
    while (atomic_load_explicit(&p->done, memory_order_acquire) != EN_RANKS - 1) __builtin_ia32_pause();
    if (sample) {
        uint64_t latest = submit;
        unsigned slept = 0;
        for (int r = 1; r < EN_RANKS; ++r) {
            if (p->arrival[r] > latest) latest = p->arrival[r];
            slept |= p->slept[r];
        }
        poll_count++;
        poll_asleep += slept;
        poll_max_sum += latest - submit;
        poll_late += latest - submit > 25000;
    }
    p->job = 0;
}

/* The packets of a part. One thread writes all four queues unless parallel enqueue is on: a reservation on a
 * full ring kicks every GPU, so no other thread may be writing a packet then. */
static void pipe_fill(EnPool *p) {
    if (p->e->par_enqueue) { pipe_job(p, 1); return; }
    for (int r = 0; r < EN_RANKS; ++r) enqueue_rank(p->e, r, p->first, p->last, &p->rk[r]);
}

#ifdef SV_DRY
/* Independent whole-plan build with final bindings. Compare the published
 * bytes, offsets and launch grids, including the already running prefix. */
static int pipe_reference(Dsv41Engine *e, const char **why) {
    const EnPool *p = e->pool;
    uint32_t grid[PL_MAX_LAUNCH], off[PL_MAX_LAUNCH], nb;
    uint8_t *out = aligned_alloc(64, (e->kargs_cap + 63) & ~63ull);
    if (!out) { *why = "pipeline reference allocation"; return -1; }
    for (int r = 0; r < EN_RANKS; ++r) {
        const Dsv41Plan *a = &e->plan[r];
        if (dsv41_kargs_build(a, &e->arena, &e->bind[r], out, e->kargs_cap, off, grid, &nb, why) || nb ||
            memcmp(grid, e->grid[r], a->n * sizeof *grid) || memcmp(off, e->off[r], a->n * sizeof *off) ||
            memcmp(out, e->kargs[r], p->cursor[r])) {
            free(out); *why = "pipeline differs from complete build"; return -1;
        }
    }
    free(out);
    return 0;
}
#endif

static int pipe_step(Dsv41Engine *e, int reuse, uint64_t start, const char **why) {
    _Static_assert(PL_MAX_LAUNCH + EN_RANKS + 1 <= EN_RING_PKTS / 2, "full pipeline ring bound");
    _Static_assert(KARGS_ALIGN == 64, "disjoint argument lines");
    EnPool *p = e->pool;
    Dsv41Plan *a = &e->plan[0];
    const Dsv41Plan *t = &e->tmpl;
    const uint32_t edges[] = {2, 8, 20, UINT32_MAX};
    uint32_t enq = 0, skip = 0, bars = 0, pairs = 0, end = 2;
    int kicked = 0;
    memset(p->cursor, 0, sizeof p->cursor);
    e->ix_on = e->last_ix = 0;
    /* The prologue is EMBED + AR_PUSH. Until layer 2 all attention
     * reads csr[0]. Index expansion can change only later launches. */
    while (end < t->n && t->l[end].layer < edges[0]) {
        const int k = t->l[end].kernel;
        if (k == K_CSA2 || k == K_INDEX_KEY || k == K_INDEX_IQW || k == K_INDEX_H32 ||
            k == K_SELECT || k == K_SELECT1 || dsv41_layer_ratio(t->l[end].layer)) {
            *why = "pipeline prefix depends on index"; goto fail;
        }
        ++end;
    }
    if (end <= 2 || end >= t->n || t->l[end].layer != 2) { *why = "pipeline layer 2 missing"; goto fail; }
    memcpy(a, t, offsetof(Dsv41Plan, l) + end * sizeof t->l[0]);
    a->n = end;
    for (int part = 0; part < 4; ++part) {
        uint64_t now = en_ns();
        if (part == 1) {
            if (reuse) reuse_prefix(e, e->index_in[0]);
            if (ix_fanout(e, why)) goto fail;
            if (a->n <= end || a->n > PL_MAX_LAUNCH || memcmp(t->l, a->l, end * sizeof t->l[0])) {
                *why = "pipeline expansion changed prefix"; goto fail;
            }
            e->ns_index += en_ns() - now;
            now = en_ns();
        }
        p->first = part ? end : 0;
        if (part) while (end < a->n && a->l[end].layer < edges[part]) ++end;
        p->last = end;
        if (end == p->first) { *why = "pipeline layer range empty"; goto fail; }
        pipe_job(p, 3);
        for (int r = 0; r < EN_RANKS; ++r) {
            if (p->rk[r].rc) { *why = p->rk[r].why; goto fail; }
            rank_stats(e, &p->rk[r]);
        }
        e->ix_publish_pending = 0;
#ifdef SV_DRY
        if (part == 3 && pipe_reference(e, why)) goto fail;
#endif
        e->ns_kargs += en_ns() - now;
        now = en_ns();
        uint32_t live = 0;
        for (uint32_t i = p->first; i < end; ++i) {
            const Dsv41Launch *l = a->l + i;
            const uint32_t grid = e->grid[0][i];
            for (int r = 0; r < EN_RANKS; ++r) {
                if (grid != e->grid[r][i] || !dsv41_kargs_built(&e->bind[r], l->kernel) ||
                    (!grid && l->kernel != K_CSA2) || (grid && !ekern(e, l)->code[dsv41_engine_gpu(e, r)])) {
                    *why = "pipeline grid, arguments or kernel unavailable"; goto fail;
                }
            }
            e->select1_launches += l->kernel == K_SELECT1;
            if (!grid) { e->enq_bar[i] = 0; continue; }
            const int pr = e->pair_rt_shgu && i > p->first && e->enq_bar[i-1] == 1 &&
                           en_pair_rt_shgu(a, e->grid[0], i, p->first);
            e->enq_bar[i] = pr ? 2 : 1;
            pairs += pr; bars += !pr; ++live;
        }
        if (!live) { *why = "pipeline no live packets"; goto fail; }
        pipe_fill(p);
        for (int r = 0; r < EN_RANKS; ++r) {
            enq += p->rk[r].enq; skip += p->rk[r].skip;
        }
        if (part == 3 && e->rb_stage[0]) {
            for (int r = 0; r < EN_RANKS; ++r) {
                const int g = dsv41_engine_gpu(e, r);
                kfd_mgpu_enqueue(g, e->rb_code[g], e->rb_args[r], e->rb_nseg * 256, 256, 0);
                ++enq;
            }
        }
        __builtin_ia32_sfence();
        kfd_mgpu_kick_all();
        kicked = 1;
        const uint64_t done = en_ns();
        e->ns_enqueue += done - now;
        if (!part) pipe_first_ns += done - start;
        if (part == 1) pipe_second_ns += done - start;
    }
    for (int r = 0; r < EN_RANKS; ++r) {
        e->kshadow_used[r] = p->cursor[r];
        e->kcur[r] ^= 1;
    }
    ++pipe_steps;
    e->tmpl_builds_seen = e->tmpl_builds;
    e->last_barriers = bars; e->last_pairs = pairs;
    e->last_enqueued = enq; e->last_skipped = skip; e->last_unbuilt = 0;
    return 0;
fail:
    if (e->tcache) e->tcache->broken = 1;
    for (int r = 0; r < EN_RANKS; ++r) e->kshadow_used[r] = 0;
    if (kicked) {
        /* A complete group can drain independently. It may already have
         * written KV, inboxes or stream buffers. Never retry this process. */
        pipe_failed = 1;
        fprintf(stderr, "engine: partial pipeline failure (%s), draining and disabling dispatch\n", *why);
        if (kfd_mgpu_sync_all() < 0) *why = "partial pipeline drain failed";
    }
    return -14;
}

static uint64_t prefix_ns;
uint64_t dsv41_engine_prefix_ns(void) { return prefix_ns; }

int dsv41_engine_step_range(Dsv41Engine *e, uint32_t M, uint32_t first, uint32_t last, const char **why) {
    static const char *sink;
    if (!why) why = &sink;
    if (e && e->overlap && dsv41_select1_enabled()) { *why = "select1 needs its queue barriers: the overlap mode must be off"; return -2; }
    if (e && e->overlap && dsv41_moe_mono_enabled()) { *why = "moe_mono needs its queue barriers: the overlap mode must be off"; return -2; }
#if !defined(SV_DRY) && !defined(FAKE_KFD)
    /* Reserve may kick every GPU while another worker is filling a packet.
     * Keep the host workers for argument preparation only. */
    if (e && e->par_enqueue) {
        *why = "parallel enqueue requires fake KFD";
        return -14;
    }
#endif
    if (pipe_failed) { *why = "previous partial step failed, restart required"; return -14; }
    const int pipe = pipe_enabled(e, first, last);
    const uint64_t start = pipe ? en_ns() : 0;
    const int rc = prepare_impl(e, M, why, pipe);
    if (rc > 0) return pipe_step(e, rc == 2, start, why);
    if (rc) return rc;
    const Dsv41Plan *P0 = &e->plan[0];
    if (last > P0->n) last = P0->n;
    if (first >= last) { *why = "empty launch range"; return -7; }
    uint32_t unbuilt = 0, unb_max = 0;
    uint64_t t0 = en_ns();
    const int same_tmpl = e->tmpl_builds == e->tmpl_builds_seen;
    if (same_tmpl) e->kdiff_steps_same++; else e->kdiff_steps_rebuilt++;
    EnPool *pool = e->pool;
    if (pool) {   /* ranks 1..3 on the workers, rank 0 here */
        pool->same_tmpl = same_tmpl; pool->job = 0;
        atomic_store_explicit(&pool->done, 0, memory_order_relaxed);
        atomic_fetch_add_explicit(&pool->gen, 1, memory_order_release);
        pool->rk[0].rc = kargs_rank(e, 0, same_tmpl, &pool->rk[0]);
        while (atomic_load_explicit(&pool->done, memory_order_acquire) != (uint32_t)e->n_rank - 1) __builtin_ia32_pause();
        for (int r = 0; r < e->n_rank; ++r) rank_stats(e, &pool->rk[r]);
        for (int r = 0; r < e->n_rank; ++r) if (pool->rk[r].rc) { *why = pool->rk[r].why; return -4; }
        for (int r = 0; r < e->n_rank; ++r) if (pool->rk[r].unbuilt > unb_max) unb_max = pool->rk[r].unbuilt;
    } else {
        for (int r = 0; r < e->n_rank; ++r) {
            EnRankJob j;
            const int rr = kargs_rank(e, r, same_tmpl, &j);
            rank_stats(e, &j);
            if (rr) { *why = j.why; return -4; }
            if (j.unbuilt > unb_max) unb_max = j.unbuilt;
        }
    }
    (void)unbuilt;
    e->ix_publish_pending = 0;
    e->tmpl_builds_seen = e->tmpl_builds;
    const uint64_t t1 = en_ns();
    e->ns_kargs += t1 - t0;
    /* every launch of the range, every rank: explicit built status, same grid on all ranks (the
     * collectives need the same schedule everywhere), code present when it will run */
    uint32_t per_gpu[EN_RANKS] = {0}, unb_range = 0;
    for (uint32_t i = first; i < last; ++i) {
        const Dsv41Launch *l = &P0->l[i];
        int built = 1;
        for (int r = 0; r < e->n_rank; ++r) built &= dsv41_kargs_built(&e->bind[r], l->kernel);
        unb_range += !built;
        e->select1_launches += l->kernel == K_SELECT1;
        for (int r = 0; r < e->n_rank; ++r) {
            const int g = dsv41_engine_gpu(e, r);
            if (e->grid[r][i] != e->grid[0][i]) { *why = "ranks disagree on a launch grid"; return -8; }
            /* only CSA2 may skip for a step; index_step drops zero-work groups, so any other built
             * launch with grid 0 means a binder was left unset */
            if (built && !e->grid[r][i] && l->kernel != K_CSA2) { *why = "built launch with grid 0"; return -12; }
            if (built && e->grid[r][i] && !ekern(e, l)->code[g] && !e->allow_missing) {
                *why = dsv41_launch_sel2_filter_w3_q22(l) ? "select2_w3_full q22 filter launch without k_dsv41_select2_w3_top3_q22_s_filter.bin"
                     : dsv41_launch_sel2_filter_w3(l) ? "select2_w3 filter launch without k_dsv41_select2_w3_top3_q12_filter.bin"
                     : dsv41_launch_sel2_root_w3(l) ? "select2_w3 root launch without k_dsv41_select2_w3_root.bin"
                     : dsv41_launch_sel2_filter_v4(l) ? "select2_v4 filter launch without k_dsv41_select2_v4_filter.bin"
                     : dsv41_launch_sel2_root_v4(l) ? "select2_v4 root launch without k_dsv41_select2_v4_root.bin"
                     : dsv41_launch_moe_gu_r32(l) ? "MoE GU r32 launch without k_dsv41_moe_gu_w4a8_r32.bin"
                     : dsv41_launch_moe_gu_v6c_s2nb2(l) ? "MoE GU v6c s2nb2 launch without k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb2_nt.bin"
                     : dsv41_launch_moe_gu_v6c_s1nb3(l) ? (dsv41_moe_gu_exit_enabled() ? "MoE GU v6c s1nb3 exit1 launch without k_dsv41_moe_gu_w4a8_v6c_w15_s10_s1nb3_nt_exit1.bin" : "MoE GU v6c s1nb3 launch without k_dsv41_moe_gu_w4a8_v6c_w15_s10_s1nb3_nt.bin")
                     : dsv41_launch_moe_gu_v6c_s2nb3(l) ? "MoE GU v6c s2nb3 launch without k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb3_ntrt.bin"
                     : dsv41_launch_moe_gu_v5_nb3(l) ? "MoE GU v5 nb3 launch without k_dsv41_moe_gu_w4a8_v5_n32_s2nb3.bin"
                     : dsv41_launch_moe_gu_v5_nb2(l) ? "MoE GU v5 nb2 launch without k_dsv41_moe_gu_w4a8_v5_n32_s2nb2.bin"
                     : dsv41_launch_moe_gu_v4(l) ? "MoE GU v4 launch without k_dsv41_moe_gu_w4a8_v4_n32_tile.bin"
                     : dsv41_launch_router_sort4(l) ? "router_sort4 launch without k_dsv41_router_r4_sort4_16x48.bin or k_dsv41_router_p_d3_sort4_32x48.bin (DSV41_ROUTER_SORT4)"
                     : dsv41_launch_router_s8(l) ? "router_s8 launch without k_dsv41_router_r9_s8v2_64x32.bin (DSV41_ROUTER_S8)"
                     : dsv41_launch_router_m1024(l) ? "router launch without k_dsv41_router_r4_16x48.bin or k_dsv41_router_p_d3_32x48.bin (DSV41_ROUTER_M1024)"
                     : dsv41_launch_router_v6f_r7(l) ? "router v6f r7_mc4 launch without k_dsv41_router_v6f_r7_mc4_16x48.bin"
                     : dsv41_launch_router_r6m17(l) ? "router r6m17 launch without k_dsv41_router_r6m17_16x48.bin"
                     : dsv41_launch_router_v6_r2(l) ? "router v6 r6 launch without k_dsv41_router_v6_r6_16x48.bin"
                     : dsv41_launch_push_st16(l) ? "ar_push launch without k_dsv41_ar_push_st16.bin"
                     : dsv41_launch_wob_line(l) ? "WO_B launch without k_dsv41_gemm_tdm_wo_b_line.bin"
                     : dsv41_launch_push_nt(l) ? "push launch without its _sysnt blob"
                     : dsv41_launch_seam_s4(l) ? "seam s4 launch without its blob"
                     : dsv41_launch_seam_v7(l) ? "seam v7 launch without k_dsv41_hc_seam_tg4c_v7_bf16.bin"
                     : dsv41_launch_seam_v6(l) ? "seam v6 pack2 launch without k_dsv41_hc_seam_tg4c_v6_pack2.bin"
                     : dsv41_launch_router_v5_c47(l) ? "router v5 c47 launch without k_dsv41_router_v5_c47_16x48_nt.bin"
                     : dsv41_launch_router_v5_c51(l) ? "router v5 c51 launch without k_dsv41_router_v5_c51_16x16_nt.bin"
                     : dsv41_launch_attn_inv_v5(l) ? "attn_inv v5 launch without k_dsv41_attn_a8w8_h16_inv_v5_nt.bin"
                     : dsv41_launch_scorer_mqa(l) ? "index_h32 scorer_mqa launch without k_dsv41_mqa_indexer.bin"
                     : dsv41_launch_h32_v4(l) ? "index_h32 v4 p2 launch without k_dsv41_index_h32_w3_c4.bin"
                     : dsv41_launch_gu_bn96(l) ? "MoE GU BN96 launch without k_dsv41_moe_gu_m16_bn96_k8.bin"
                     : dsv41_launch_gu_sh2_v5(l) ? "MoE GU sh2 v5 launch without k_dsv41_moe_gu_w4a8_sh2_v5_n32_s2nb3.bin"
                     : dsv41_launch_gu_sh2_w15(l) ? "MoE GU sh2 w15 launch without k_dsv41_moe_gu_w4a8_sh2_w15_s10_s2nb2_nt.bin"
                     : dsv41_launch_moe_dn_sh_m384(l) ? "MoE DN SH m384 launch without k_dsv41_moe_dn_w4a8_v4r1_s2nb3_sh1_dr_w2.bin"
                     : dsv41_launch_gu_mid(l) ? "MoE GU mid launch without k_dsv41_moe_gu_w4a8_mid_tile.bin"
                     : dsv41_launch_seam16_bf16(l) ? "seam16_bf16 launch without k_dsv41_hc_seam16_bf16_n2k64.bin / _n5.bin"
                     : dsv41_launch_seam16(l) ? "seam16 launch without k_dsv41_hc_seam_s16_n2_push.bin / _s16_n5_push.bin"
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
            per_gpu[g] += e->grid[r][i] && ekern(e, l)->code[g];
        }
    }
    if (unb_range && !e->allow_missing) { *why = "launches without a kernarg builder"; return -6; }
    for (int g = 0; g < e->n_gpu; ++g)
        if (per_gpu[g] + (e->pre_step ? EN_PRE_PKTS : 0) + (e->rb_stage[0] ? EN_RANKS : 0) > EN_RING_PKTS / 2) { *why = "step does not fit half the AQL ring"; return -5; }
    /* plan order on every queue; one queue per GPU, so a seam spinning on its inbox never blocks a
     * peer's push (that push only waits for earlier launches of its own queue). The first packet of
     * every GPU gets a SYSTEM acquire, so host writes (inputs, kargs, CSR) are seen. */
    uint32_t enq = 0, skip = 0, bars = 0, pairs = 0;
    int first_pkt[EN_RANKS] = {1, 1, 1, 1};
    if (e->pre_step) e->pre_step(e->pre_step_ctx);
    const int overlap = e->overlap && e->n_gpu == EN_RANKS;   /* virtual ranks share a queue: always barrier */
    uint8_t hz_rd[B_COUNT] = {0}, hz_wr[B_COUNT] = {0};
    static int ktime_on = -1; if (ktime_on < 0) { const char *c = getenv("DSV41_KTIME"); ktime_on = c && atoi(c) > 0; }
    const unsigned lp_mask = e->lamport_mask && !overlap && e->n_gpu == EN_RANKS &&
        !e->allow_missing && !ktime_on && !prof_attached() &&
        !(P0->flags & (PL_SEED_HEAD | PL_MID_PREFILL)) && M <= PL_MAX_M ? e->lamport_mask : 0;
    const int pair_on = e->pair_rt_shgu && !overlap && e->n_gpu == EN_RANKS && !ktime_on;   /* virtual ranks share a queue: always barrier */
    e->ix_on = e->index_group && !overlap && !e->allow_missing && e->n_gpu == EN_RANKS && !ktime_on;   /* every blob is there: checked above */
    e->last_ix = e->ix_on ? en_ix_order(e, P0, first, last) : 0;
    /* The full launch range, every grid, code pointer, ring bound and
     * all rank kernargs are validated before any part becomes runnable.
     * Count real packets, not empty CSA2 entries. The same order and the
     * same cut on all ranks preserve the cross-rank producer order. */
    static int kick_prefix = -1;
    static unsigned prefix_packets = 32;
    if (kick_prefix < 0) {
        const char *v = getenv("DSV41_KICK_PREFIX"), *n = getenv("DSV41_EARLY_KICK");
        kick_prefix = v && !strcmp(v, "1");
        if (n && *n) {
            char *end = NULL;
            unsigned long count = strtoul(n, &end, 10);
            prefix_packets = end && !*end && count < EN_RING_PKTS ? (unsigned)count : 0;
        }
    }
    uint32_t cut = last;
    int complete = !e->allow_missing;
#ifdef SV_DRY
    /* Dry builds allow absent optional objects at startup. Check every
     * active launch in the actual range before allowing a split. */
    complete = !unb_range;
    for (uint32_t i = first; complete && kick_prefix && i < last; ++i)
        if (e->grid[0][i]) for (int r = 0; r < e->n_rank; ++r)
            if (!ekern(e, &P0->l[i])->code[dsv41_engine_gpu(e, r)]) complete = 0;
#endif
    if (kick_prefix && prefix_packets && !ktime_on && !prof_attached() &&
        complete && e->n_gpu == EN_RANKS && e->n_rank == EN_RANKS &&
        !overlap && !e->pre_step && prefix_packets < per_gpu[0]) {
        unsigned live = 0;
        for (uint32_t q = first; q < last; ++q) {
            if (e->grid[0][en_ix_launch(e, q)] && ++live == prefix_packets) {
                cut = q + 1;
                break;
            }
        }
        __builtin_ia32_sfence();  /* worker kargs fenced at their release */
    }
    const uint64_t prefix_start = cut < last ? en_ns() : 0;
#if defined(SV_DRY) || defined(FAKE_KFD)
    EnPool *ep = e->pool;
    if (ep && e->par_enqueue && e->n_gpu == EN_RANKS && !prof_attached() && !ktime_on) {
        /* decide barriers once (same schedule on every rank, checked above), then fill the 4 queues */
        int any = 0;
        for (uint32_t q = first; q < last; ++q) {
            const uint32_t i = en_ix_launch(e, q);
            const Dsv41Launch *l = &P0->l[i];
            if (!e->grid[0][i] || !ekern(e, l)->code[0]) { e->enq_bar[i] = 0; continue; }
            const int lp = lp_mask && any && en_lp_at(P0, e->grid[0], i, first, lp_mask);
            const int pr = pair_on && i > first && e->enq_bar[i-1] == 1 && en_pair_rt_shgu(P0, e->grid[0], i, first);
            const int bar = !lp && !pr && !(e->ix_on && e->enq_nb[q]) && (!overlap || dsv41_engine_needs_barrier(l, hz_rd, hz_wr) || !any || en_rt_alone(P0, e->grid[0], i, first));
            pairs += pr;
            e->enq_bar[i] = bar ? 1 : lp ? 3 : 2;
            bars += bar; any = 1;
        }
        /* Workers finish and fence their own writes before the coordinator
         * publishes ANY wptr. No producer runs during kick_all. No device
         * wait or fallible preparation between prefix and suffix. */
        for (int phase = 0; phase < (cut < last ? 2 : 1); ++phase) {
            ep->job = phase + 1;
            ep->first = phase ? cut : first;
            ep->last = phase ? last : cut;
            atomic_store_explicit(&ep->done, 0, memory_order_relaxed);
            atomic_fetch_add_explicit(&ep->gen, 1, memory_order_release);
            enqueue_rank(e, 0, ep->first, ep->last, &ep->rk[0]);
            while (atomic_load_explicit(&ep->done, memory_order_acquire) != (uint32_t)e->n_rank - 1) __builtin_ia32_pause();
            ep->job = 0;
            for (int r = 0; r < e->n_rank; ++r) { enq += ep->rk[r].enq; skip += ep->rk[r].skip; }
            if (!phase && cut < last) {
                __builtin_ia32_sfence();
                kfd_mgpu_kick_all();
                e->early_kicks++;
                prefix_ns += en_ns() - prefix_start;
            }
        }
        first = last;   /* done: skip the serial loop */
    }
#endif
    /* DSV41_EARLY_KICK=N (off by default, GPU A/B first): ring the doorbells once after the first N launches
     * of the range, so the GPUs start while this thread writes the remaining packets. Safe: every kernarg of
     * the step is in device memory before the first packet, headers are release-stored last, and
     * kfd_mgpu_kick_all only publishes packets written since the last kick. */
    static int early_kick = -1;
    if (early_kick < 0) { const char *c = getenv("DSV41_EARLY_KICK"); early_kick = c ? atoi(c) : 0; if (early_kick < 0) early_kick = 0; }
    const uint32_t kick_at = cut < last ? cut :
        (early_kick && !ktime_on) ? first + (uint32_t)early_kick : UINT32_MAX;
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
    int prev_bar = 0;
    if (do_kt) { if (kfd_mgpu_sync_all() < 0) { *why = "ktime pre-sync failed"; return -13; } }
    for (uint32_t q = first; q < last; ++q) {
        const uint32_t i = en_ix_launch(e, q);
        uint64_t kt_t0 = do_kt ? en_ns() : 0;
        if (q == kick_at) {
            __builtin_ia32_sfence();
            kfd_mgpu_kick_all(); e->early_kicks++;
            if (cut < last) prefix_ns += en_ns() - prefix_start;
        }
        const Dsv41Launch *l = &P0->l[i];
        const Dsv41EngineKernel *k = ekern(e, l);
        if (!e->grid[0][i] || !k->code[0]) { skip += e->n_rank; continue; }   /* same on all ranks (checked) */
        const int lp = lp_mask && !first_pkt[0] && en_lp_at(P0, e->grid[0], i, first, lp_mask);
        const int pr = pair_on && !first_pkt[0] && prev_bar && en_pair_rt_shgu(P0, e->grid[0], i, first);
        const int bar = !lp && !pr && !(e->ix_on && e->enq_nb[q]) && (!overlap || dsv41_engine_needs_barrier(l, hz_rd, hz_wr) || first_pkt[0] || en_rt_alone(P0, e->grid[0], i, first));
        pairs += pr; prev_bar = bar;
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
    e->last_pairs = pairs;
    if (e->rb_stage[0] && last == P0->n)   /* full step: stage the results after every launch of the queue */
        for (int r = 0; r < e->n_rank; ++r) {
            const int gpu = dsv41_engine_gpu(e, r);
            kfd_mgpu_enqueue(gpu, e->rb_code[gpu], e->rb_args[r], e->rb_nseg * 256, 256, 0);
            ++enq;
        }
    kfd_mgpu_kick_all();   /* doorbells; the caller syncs before the next step (one step in flight) */
    e->ns_enqueue += en_ns() - t1;
    e->last_enqueued = enq;
    e->last_skipped = skip;
    e->last_unbuilt = unb_max;
    return 0;
}

void dsv41_engine_fini(Dsv41Engine *e) {
    dsv41_engine_threads(e, 0);
    free_shadows(e);
    kfd_mgpu_fini();
}
