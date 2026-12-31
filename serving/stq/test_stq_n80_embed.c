// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// ============================================================================
// serving/stq/test_stq_n80_embed.c - Live Hardware Golden Runner for
// k_stq_spec1_n80_fast, k_stq_spec1_n80_wmma_pf, k_stq_head_verify_n80, and
// k_stq_embed_spec1 on gfx1201 and gfx1151 (invoked by test_stq_n80_embed.py).
// ============================================================================

#define _POSIX_C_SOURCE 200809L

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern int64_t kfd_init(void);
extern void *kfd_alloc(uint64_t size, uint64_t flags);
extern int64_t kfd_dispatch(void *kernel_desc_va, void *kernarg_va,
                            uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern void kfd_fini(void);

#define KFD_ALLOC_GTT_COHERENT 0xA6000002ULL
#define KFD_ALLOC_GTT_EXEC     0xE6000002ULL

static void *load_file_gpu(const char *path, uint64_t flags, size_t *out_sz) {
    FILE *fp = fopen(path, "rb");
    if (!fp) {
        fprintf(stderr, "open failed: %s\n", path);
        exit(1);
    }
    fseek(fp, 0, SEEK_END);
    long sz = ftell(fp);
    fseek(fp, 0, SEEK_SET);
    size_t alloc_sz = ((size_t)sz + 4095u) & ~4095u;
    if (alloc_sz < 4096u) alloc_sz = 4096u;
    if (flags == KFD_ALLOC_GTT_EXEC) alloc_sz += 4096u;
    void *buf = kfd_alloc(alloc_sz, flags);
    if (!buf) {
        fprintf(stderr, "kfd_alloc failed for %s (%zu B)\n", path, alloc_sz);
        exit(1);
    }
    memset(buf, 0, alloc_sz);
    if (sz > 0 && fread(buf, 1, (size_t)sz, fp) != (size_t)sz) {
        fprintf(stderr, "fread failed: %s\n", path);
        exit(1);
    }
    fclose(fp);
    if (out_sz) *out_sz = (size_t)sz;
    return buf;
}

static void save_file(const char *path, const void *buf, size_t sz) {
    FILE *fp = fopen(path, "wb");
    if (!fp) {
        fprintf(stderr, "open write failed: %s\n", path);
        exit(1);
    }
    if (fwrite(buf, 1, sz, fp) != sz) {
        fprintf(stderr, "fwrite failed: %s\n", path);
        exit(1);
    }
    fclose(fp);
}

static void *load_kernel(const char *kdir, const char *name) {
    char p[512];
    snprintf(p, sizeof(p), "%s/%s.bin", kdir, name);
    return load_file_gpu(p, KFD_ALLOC_GTT_EXEC, NULL);
}

static void check_rc(int64_t rc, const char *tag) {
    if (rc != 0) {
        fprintf(stderr, "dispatch failed [%s]: rc=%ld\n", tag, (long)rc);
        exit(1);
    }
}

static void run_n80_gemv(void *k_fast, void *k_red, void *ka, const char *dir,
                         const char *tag, uint32_t B, uint32_t K, uint32_t N,
                         uint32_t order, uint32_t split_k) {
    char p[512];
    snprintf(p, sizeof(p), "%s/%s_x.bin", dir, tag);
    void *x = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);
    snprintf(p, sizeof(p), "%s/%s_tr.bin", dir, tag);
    void *tr = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);
    snprintf(p, sizeof(p), "%s/%s_suh.bin", dir, tag);
    void *suh = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);
    snprintf(p, sizeof(p), "%s/%s_svh.bin", dir, tag);
    void *svh = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);

    uint32_t sp_stride = B * N * 4u;
    size_t y_sz = (size_t)split_k * sp_stride;
    void *y = kfd_alloc((y_sz + 4095u) & ~4095u, KFD_ALLOC_GTT_COHERENT);
    memset(y, 0, y_sz);

    uint8_t *a = (uint8_t *)ka;
    memset(a, 0, 128);
    *(uint64_t *)(a + 0x00) = (uint64_t)y;
    *(uint64_t *)(a + 0x08) = (uint64_t)tr;
    *(uint64_t *)(a + 0x10) = (uint64_t)x;
    *(uint64_t *)(a + 0x18) = (uint64_t)suh;
    *(uint64_t *)(a + 0x20) = (uint64_t)svh;
    *(uint32_t *)(a + 0x28) = N;
    *(uint32_t *)(a + 0x2C) = K;
    *(uint32_t *)(a + 0x30) = N * 4u;
    *(uint32_t *)(a + 0x34) = B;
    *(uint32_t *)(a + 0x38) = 80u;
    *(uint32_t *)(a + 0x3C) = 0x8000387Bu;
    *(uint32_t *)(a + 0x40) = 0x8FE08FF7u;
    *(uint32_t *)(a + 0x44) = 0x7FFFu;
    *(uint32_t *)(a + 0x48) = order;
    *(uint32_t *)(a + 0x4C) = split_k;
    *(uint32_t *)(a + 0x50) = sp_stride;
    *(uint32_t *)(a + 0x54) = 1u;

    check_rc(kfd_dispatch(k_fast, ka, split_k * (N / 128u) * 256u, 256u, 4096u), tag);

    void *out = y;
    if (split_k > 1u) {
        out = kfd_alloc((sp_stride + 4095u) & ~4095u, KFD_ALLOC_GTT_COHERENT);
        memset(a, 0, 64);
        *(uint64_t *)(a + 0x00) = (uint64_t)out;
        *(uint64_t *)(a + 0x08) = (uint64_t)y;
        *(uint32_t *)(a + 0x10) = B * N;
        *(uint32_t *)(a + 0x14) = split_k;
        *(uint32_t *)(a + 0x18) = sp_stride;
        uint32_t g = ((B * N + 255u) / 256u) * 256u;
        check_rc(kfd_dispatch(k_red, ka, g, 256u, 0u), "split_reduce");
    }
    snprintf(p, sizeof(p), "%s/%s_y.bin", dir, tag);
    save_file(p, out, sp_stride);
}

static void run_n80_wmma(void *k_wmma, void *ka, const char *dir, const char *tag,
                         uint32_t B, uint32_t K, uint32_t N, uint32_t order) {
    char p[512];
    snprintf(p, sizeof(p), "%s/%s_xh.bin", dir, tag);
    void *xh = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);
    snprintf(p, sizeof(p), "%s/%s_tr.bin", dir, tag);
    void *tr = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);
    snprintf(p, sizeof(p), "%s/%s_svh.bin", dir, tag);
    void *svh = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);

    size_t y_sz = (size_t)B * N * 4u;
    void *y = kfd_alloc((y_sz + 4095u) & ~4095u, KFD_ALLOC_GTT_COHERENT);
    memset(y, 0, y_sz);

    uint8_t *a = (uint8_t *)ka;
    memset(a, 0, 96);
    *(uint64_t *)(a + 0x00) = (uint64_t)y;
    *(uint64_t *)(a + 0x08) = (uint64_t)tr;
    *(uint64_t *)(a + 0x10) = (uint64_t)xh;
    *(uint64_t *)(a + 0x18) = (uint64_t)svh;
    *(uint32_t *)(a + 0x20) = N;
    *(uint32_t *)(a + 0x24) = K;
    *(uint32_t *)(a + 0x28) = B;
    *(uint32_t *)(a + 0x2C) = N * 4u;
    *(uint32_t *)(a + 0x30) = 0u;
    *(uint32_t *)(a + 0x34) = 1u;
    *(uint32_t *)(a + 0x38) = 1u;
    *(uint32_t *)(a + 0x3C) = 0u;
    *(uint32_t *)(a + 0x40) = 0x8000387Bu;
    *(uint32_t *)(a + 0x44) = 0x8FE08FF7u;
    *(uint32_t *)(a + 0x48) = 0x7FFFu;
    *(uint32_t *)(a + 0x4C) = order;

    uint32_t bt = (B + 63u) / 64u;
    check_rc(kfd_dispatch(k_wmma, ka, bt * (N / 128u) * 256u, 256u, 8192u), tag);
    snprintf(p, sizeof(p), "%s/%s_y.bin", dir, tag);
    save_file(p, y, y_sz);
}

static void run_head_vfy_n80(void *k_vfy, void *ka, const char *dir, const char *tag,
                             uint32_t B, uint32_t H, uint32_t K, uint32_t N, uint32_t order) {
    char p[512];
    snprintf(p, sizeof(p), "%s/%s_x.bin", dir, tag);
    void *x = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);
    snprintf(p, sizeof(p), "%s/%s_tr.bin", dir, tag);
    void *tr = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);
    snprintf(p, sizeof(p), "%s/%s_suh.bin", dir, tag);
    void *suh = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);
    snprintf(p, sizeof(p), "%s/%s_svh.bin", dir, tag);
    void *svh = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);
    snprintf(p, sizeof(p), "%s/%s_hot.bin", dir, tag);
    void *hot = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);

    void *oval = kfd_alloc(4096u, KFD_ALLOC_GTT_COHERENT);
    void *oidx = kfd_alloc(4096u, KFD_ALLOC_GTT_COHERENT);

    uint8_t *a = (uint8_t *)ka;
    memset(a, 0, 96);
    *(uint64_t *)(a + 0x00) = (uint64_t)oval;
    *(uint64_t *)(a + 0x08) = (uint64_t)oidx;
    *(uint64_t *)(a + 0x10) = (uint64_t)hot;
    *(uint64_t *)(a + 0x18) = (uint64_t)tr;
    *(uint64_t *)(a + 0x20) = (uint64_t)x;
    *(uint64_t *)(a + 0x28) = (uint64_t)suh;
    *(uint64_t *)(a + 0x30) = (uint64_t)svh;
    *(uint32_t *)(a + 0x38) = N;
    *(uint32_t *)(a + 0x3C) = K;
    *(uint32_t *)(a + 0x40) = H;
    *(uint32_t *)(a + 0x44) = B;
    *(uint32_t *)(a + 0x48) = 0x8000387Bu;
    *(uint32_t *)(a + 0x4C) = 0x8FE08FF7u;
    *(uint32_t *)(a + 0x50) = 0x7FFFu;
    *(uint32_t *)(a + 0x54) = order;

    check_rc(kfd_dispatch(k_vfy, ka, B * H * 256u, 256u, 4096u), tag);
    snprintf(p, sizeof(p), "%s/%s_val.bin", dir, tag);
    save_file(p, oval, (size_t)B * H * 4u);
    snprintf(p, sizeof(p), "%s/%s_idx.bin", dir, tag);
    save_file(p, oidx, (size_t)B * H * 4u);
}

static void run_embed(void *k_emb, void *ka, const char *dir, const char *tag,
                      uint32_t B, uint32_t D, uint32_t V, uint32_t hc,
                      uint32_t n, uint32_t mult, uint32_t mask, uint32_t order) {
    char p[512];
    snprintf(p, sizeof(p), "%s/%s_ids.bin", dir, tag);
    void *ids = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);
    snprintf(p, sizeof(p), "%s/%s_tr.bin", dir, tag);
    void *tr = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);
    snprintf(p, sizeof(p), "%s/%s_suh.bin", dir, tag);
    void *suh = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);
    snprintf(p, sizeof(p), "%s/%s_svh.bin", dir, tag);
    void *svh = load_file_gpu(p, KFD_ALLOC_GTT_COHERENT, NULL);

    size_t out_sz = (size_t)B * hc * D * 4u;
    void *out = kfd_alloc((out_sz + 4095u) & ~4095u, KFD_ALLOC_GTT_COHERENT);
    memset(out, 0, out_sz);

    uint8_t *a = (uint8_t *)ka;
    memset(a, 0, 96);
    *(uint64_t *)(a + 0x00) = (uint64_t)out;
    *(uint64_t *)(a + 0x08) = (uint64_t)ids;
    *(uint64_t *)(a + 0x10) = (uint64_t)tr;
    *(uint64_t *)(a + 0x18) = (uint64_t)suh;
    *(uint64_t *)(a + 0x20) = (uint64_t)svh;
    *(uint32_t *)(a + 0x28) = D;
    *(uint32_t *)(a + 0x2C) = V;
    *(uint32_t *)(a + 0x30) = B;
    *(uint32_t *)(a + 0x34) = hc;
    *(uint32_t *)(a + 0x38) = n;
    *(uint32_t *)(a + 0x3C) = mult;
    *(uint32_t *)(a + 0x40) = mask;
    *(uint32_t *)(a + 0x44) = 0x7FFFu;
    *(uint32_t *)(a + 0x48) = order;
    *(uint32_t *)(a + 0x4C) = 0u;

    check_rc(kfd_dispatch(k_emb, ka, B * (D / 128u) * 256u, 256u, 512u), tag);
    snprintf(p, sizeof(p), "%s/%s_out.bin", dir, tag);
    save_file(p, out, out_sz);
}

int main(int argc, char **argv) {
    if (argc != 3) {
        fprintf(stderr, "usage: %s <kdir> <workdir>\n", argv[0]);
        return 1;
    }
    const char *kdir = argv[1];
    const char *wdir = argv[2];
    int64_t rc = kfd_init();
    if (rc != 0) {
        fprintf(stderr, "kfd_init failed: rc=%ld\n", (long)rc);
        return 1;
    }
    void *k_fast = load_kernel(kdir, "k_stq_spec1_n80_fast");
    void *k_red  = load_kernel(kdir, "k_stq_split_reduce");
    void *k_wmma = load_kernel(kdir, "k_stq_spec1_n80_wmma_pf");
    void *k_vfy  = load_kernel(kdir, "k_stq_head_verify_n80");
    void *k_emb  = load_kernel(kdir, "k_stq_embed_spec1");
    void *ka     = kfd_alloc(4096u, KFD_ALLOC_GTT_COHERENT);

    run_n80_gemv(k_fast, k_red, ka, wdir, "g1_pack", 1u, 1024u, 256u, 0u, 1u);
    run_n80_gemv(k_fast, k_red, ka, wdir, "g4_pm_sk2", 4u, 512u, 256u, 1u, 2u);
    run_n80_wmma(k_wmma, ka, wdir, "w17_pack", 17u, 512u, 256u, 0u);
    run_n80_wmma(k_wmma, ka, wdir, "w64_pm", 64u, 256u, 256u, 1u);
    run_head_vfy_n80(k_vfy, ka, wdir, "vfy_b2", 2u, 3u, 512u, 512u, 0u);
    run_embed(k_emb, ka, wdir, "emb_n80_hc4", 3u, 256u, 512u, 4u, 80u, 0x8000387Bu, 0x8FE08FF7u, 0u);
    run_embed(k_emb, ka, wdir, "emb_n96_pm", 2u, 256u, 512u, 1u, 96u, 0xD0003751u, 0x8FF98FFFu, 1u);

    kfd_fini();
    return 0;
}
