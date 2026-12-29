// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// ============================================================================
// serving/stq/test_stq_m5_pair1_gpu.c - Live GPU Parity Harness for Mistral 5
// 2-Matrix Ragged-H PAIR1 MoE Kernels (Decode & Wide-M FP16 WMMA Prefill).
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

#ifdef STQ_ARCH_GFX1201
extern void kfd_hdp_flush(void);
static inline void stq_hdp_flush(void) { kfd_hdp_flush(); }
#else
static inline void stq_hdp_flush(void) {}
#endif

#define KFD_ALLOC_GTT_COHERENT 0xA6000002ULL
#define KFD_ALLOC_GTT_EXEC     0xE6000002ULL

typedef struct __attribute__((packed)) {
    uint64_t w1_suh_va;
    uint64_t w1_svh_va;
    uint64_t w2_suh_va;
    uint64_t w2_svh_va;
    uint32_t padded_H;
    uint32_t rate_n1;
    uint32_t rate_n2;
    uint32_t w2_slot_off;
    uint64_t w1_trellis_va;
    uint64_t w2_trellis_va;
} M5ExpDesc;

typedef struct __attribute__((packed)) {
    uint32_t n_exp;
    uint32_t L;
    uint32_t H_max;
    uint32_t topk;
    uint32_t B_dec;
    uint32_t U_dec;
    uint32_t M_pf;
    uint32_t P_pf;
    uint32_t n_tiles;
    uint32_t flags;
} TestMeta;

static void *load_bin_exec(const char *dir, const char *name) {
    char path[512];
    snprintf(path, sizeof(path), "%s/%s.bin", dir, name);
    FILE *f = fopen(path, "rb");
    if (!f) { fprintf(stderr, "FATAL: cannot open %s\n", path); exit(1); }
    fseek(f, 0, SEEK_END);
    long sz = ftell(f);
    fseek(f, 0, SEEK_SET);
    // Pad one extra 4 KiB page past the binary end for trailing instruction fetch.
    void *buf = kfd_alloc((uint64_t)((sz + 4096 + 4095) & ~4095L), KFD_ALLOC_GTT_EXEC);
    if (!buf || fread(buf, 1, (size_t)sz, f) != (size_t)sz) {
        fprintf(stderr, "FATAL: load_bin_exec %s\n", path);
        exit(1);
    }
    fclose(f);
    return buf;
}

static size_t read_all(const char *dir, const char *name, void *dst, size_t max_sz) {
    char path[512];
    snprintf(path, sizeof(path), "%s/%s", dir, name);
    FILE *f = fopen(path, "rb");
    if (!f) { fprintf(stderr, "FATAL: cannot open %s\n", path); exit(1); }
    fseek(f, 0, SEEK_END);
    long sz = ftell(f);
    fseek(f, 0, SEEK_SET);
    if ((size_t)sz > max_sz || fread(dst, 1, (size_t)sz, f) != (size_t)sz) {
        fprintf(stderr, "FATAL: read_all %s (%ld > %zu)\n", path, sz, max_sz);
        exit(1);
    }
    fclose(f);
    return (size_t)sz;
}

static void write_all(const char *dir, const char *name, const void *src, size_t nbytes) {
    char path[512];
    snprintf(path, sizeof(path), "%s/%s", dir, name);
    FILE *f = fopen(path, "wb");
    if (!f || fwrite(src, 1, nbytes, f) != nbytes) {
        fprintf(stderr, "FATAL: write_all %s\n", path);
        exit(1);
    }
    fclose(f);
}

static void must_dispatch(void *kern, void *ka, uint32_t gx, uint32_t bx, uint32_t lds, const char *tag) {
    stq_hdp_flush();
    int64_t rc = kfd_dispatch(kern, ka, gx, bx, lds);
    if (rc < 0) {
        fprintf(stderr, "FATAL: kfd_dispatch %s failed rc=%lld\n", tag, (long long)rc);
        exit(1);
    }
}

int main(int argc, char **argv) {
    const char *kdir = NULL, *odir = NULL;
    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--kdir") && i + 1 < argc) kdir = argv[++i];
        else if (!strcmp(argv[i], "--oracle-dir") && i + 1 < argc) odir = argv[++i];
    }
    if (!kdir || !odir) {
        fprintf(stderr, "usage: %s --kdir <dir> --oracle-dir <dir>\n", argv[0]);
        return 2;
    }
    if (kfd_init() < 0) { fprintf(stderr, "FATAL: kfd_init failed\n"); return 1; }

    void *k_w1    = load_bin_exec(kdir, "k_stq_pair1_m5_w1_crelu2");
    void *k_w2    = load_bin_exec(kdir, "k_stq_pair1_m5_w2");
    void *k_pf_w1 = load_bin_exec(kdir, "k_stq_pair1_m5_pf_w1_crelu2");
    void *k_pf_w2 = load_bin_exec(kdir, "k_stq_pair1_m5_pf_w2");

    uint8_t *buf = (uint8_t *)kfd_alloc(64ULL << 20, KFD_ALLOC_GTT_COHERENT);
    if (!buf) { fprintf(stderr, "FATAL: kfd_alloc failed\n"); return 1; }
    memset(buf, 0, 64ULL << 20);

    TestMeta tm;
    read_all(odir, "meta.bin", &tm, sizeof(tm));

    uint8_t *ka_mem      = buf + 0x000000;
    uint8_t *pair1_tbl   = buf + 0x001000;
    M5ExpDesc *descs     = (M5ExpDesc *)(buf + 0x002000);
    uint64_t *slot_ptrs  = (uint64_t *)(buf + 0x008000);
    uint8_t *weights_mem = buf + 0x010000;
    uint8_t *scratch_mem = buf + 0x2000000;

    read_all(odir, "pair1_table.bin", pair1_tbl, 4096);
    read_all(odir, "weights_blob.bin", weights_mem, 0x1F00000);

    // Build M5ExpDesc[n_exp] + slot_ptrs[n_exp] from offset table
    typedef struct __attribute__((packed)) {
        uint32_t w1_suh_off, w1_svh_off, w2_suh_off, w2_svh_off;
        uint32_t padded_H, rate_n1, rate_n2, w2_slot_off;
        uint32_t slot_base_off, w1_direct_off, w2_direct_off, rsv;
    } ExpOffs;
    ExpOffs offs[64];
    read_all(odir, "exp_offs.bin", offs, sizeof(offs));
    for (uint32_t e = 0; e < tm.n_exp; e++) {
        descs[e].w1_suh_va     = (uint64_t)(weights_mem + offs[e].w1_suh_off);
        descs[e].w1_svh_va     = (uint64_t)(weights_mem + offs[e].w1_svh_off);
        descs[e].w2_suh_va     = (uint64_t)(weights_mem + offs[e].w2_suh_off);
        descs[e].w2_svh_va     = (uint64_t)(weights_mem + offs[e].w2_svh_off);
        descs[e].padded_H      = offs[e].padded_H;
        descs[e].rate_n1       = offs[e].rate_n1;
        descs[e].rate_n2       = offs[e].rate_n2;
        descs[e].w2_slot_off   = offs[e].w2_slot_off;
        descs[e].w1_trellis_va = (uint64_t)(weights_mem + offs[e].w1_direct_off);
        descs[e].w2_trellis_va = (uint64_t)(weights_mem + offs[e].w2_direct_off);
        slot_ptrs[e]           = (uint64_t)(weights_mem + offs[e].slot_base_off);
    }

    // ------------------------------------------------------------------------
    // Decode Tests (B=1 single-token fast paths AND B=4 multi-token, direct & slot_ptrs)
    // ------------------------------------------------------------------------
    float    *x_dec      = (float *)(scratch_mem + 0x000000);
    float    *topk_w_dec = (float *)(scratch_mem + 0x020000);
    uint32_t *uniq_ids   = (uint32_t *)(scratch_mem + 0x030000);
    uint32_t *uniq_mask  = (uint32_t *)(scratch_mem + 0x031000);
    uint32_t *uniq_slots = (uint32_t *)(scratch_mem + 0x032000);
    float    *mid_dec    = (float *)(scratch_mem + 0x040000);
    float    *out_dec    = (float *)(scratch_mem + 0x100000);

    read_all(odir, "dec_x.bin", x_dec, tm.B_dec * tm.L * 4);
    read_all(odir, "dec_topk_w.bin", topk_w_dec, tm.B_dec * tm.topk * 4);
    read_all(odir, "dec_uniq_ids.bin", uniq_ids, tm.U_dec * 4);
    read_all(odir, "dec_uniq_mask.bin", uniq_mask, tm.U_dec * 4);
    read_all(odir, "dec_uniq_slots.bin", uniq_slots, tm.U_dec * 4);

    // 1a: Decode B=4 w1 + crelu2 (direct VA)
    typedef struct __attribute__((packed)) {
        uint64_t out, x, exp_desc, slot_ptrs, uniq_ids, uniq_mask, uniq_slots, pair1_tbl;
        uint32_t L, H_max, topk, flags;
        uint64_t rsv0, rsv1;
    } KaW1;
    KaW1 ka1 = { (uint64_t)mid_dec, (uint64_t)x_dec, (uint64_t)descs, 0,
                 (uint64_t)uniq_ids, (uint64_t)uniq_mask, (uint64_t)uniq_slots, (uint64_t)pair1_tbl,
                 tm.L, tm.H_max, tm.topk, tm.flags, 0, 0 };
    memcpy(ka_mem, &ka1, sizeof(ka1));
    must_dispatch(k_w1, ka_mem, (tm.U_dec * (tm.H_max / 128)) * 256, 256, 4096, "dec_w1_direct");
    write_all(odir, "out_dec_mid_direct.bin", mid_dec, tm.B_dec * tm.topk * tm.H_max * 4);

    // 1b: Decode B=4 w2 (split_u=2, slot_ptrs mode)
    typedef struct __attribute__((packed)) {
        uint64_t out, exp_in, topk_w, exp_desc, slot_ptrs, uniq_ids, uniq_mask, uniq_slots, pair1_tbl;
        uint32_t H_max, L, n_tok, topk, split_u, flags, num_uniq, rsv0, rsv1, rsv2;
    } KaW2;
    KaW2 ka2 = { (uint64_t)out_dec, (uint64_t)mid_dec, (uint64_t)topk_w_dec,
                 (uint64_t)descs, (uint64_t)slot_ptrs,
                 (uint64_t)uniq_ids, (uint64_t)uniq_mask, (uint64_t)uniq_slots, (uint64_t)pair1_tbl,
                 tm.H_max, tm.L, tm.B_dec, tm.topk, 2, tm.flags, tm.U_dec, 0, 0, 0 };
    memcpy(ka_mem, &ka2, sizeof(ka2));
    must_dispatch(k_w2, ka_mem, (2 * (tm.L / 128)) * 256, 256, 4096, "dec_w2_slot");
    write_all(odir, "out_dec_w2_sp2.bin", out_dec, 2 * tm.B_dec * tm.L * 4);

    // 1c: Single-token B=1 fast path test (exercises both fast_n32 and fast_n64)
    uint32_t *u1_ids   = (uint32_t *)(scratch_mem + 0x180000);
    uint32_t *u1_mask  = (uint32_t *)(scratch_mem + 0x181000);
    uint32_t *u1_slots = (uint32_t *)(scratch_mem + 0x182000);
    float    *mid_b1   = (float *)(scratch_mem + 0x190000);
    float    *out_b1   = (float *)(scratch_mem + 0x1C0000);
    read_all(odir, "b1_uniq_ids.bin", u1_ids, tm.topk * 4);
    read_all(odir, "b1_uniq_mask.bin", u1_mask, tm.topk * 4);
    read_all(odir, "b1_uniq_slots.bin", u1_slots, tm.topk * 4);
    ka1.out = (uint64_t)mid_b1; ka1.slot_ptrs = (uint64_t)slot_ptrs;
    ka1.uniq_ids = (uint64_t)u1_ids; ka1.uniq_mask = (uint64_t)u1_mask; ka1.uniq_slots = (uint64_t)u1_slots;
    memcpy(ka_mem, &ka1, sizeof(ka1));
    must_dispatch(k_w1, ka_mem, (tm.topk * (tm.H_max / 128)) * 256, 256, 4096, "dec_b1_w1");
    ka2.out = (uint64_t)out_b1; ka2.exp_in = (uint64_t)mid_b1; ka2.slot_ptrs = 0;
    ka2.uniq_ids = (uint64_t)u1_ids; ka2.uniq_mask = (uint64_t)u1_mask; ka2.uniq_slots = (uint64_t)u1_slots;
    ka2.n_tok = 1; ka2.split_u = 1; ka2.num_uniq = tm.topk;
    memcpy(ka_mem, &ka2, sizeof(ka2));
    must_dispatch(k_w2, ka_mem, (tm.L / 128) * 256, 256, 4096, "dec_b1_w2");
    write_all(odir, "out_b1_w2.bin", out_b1, tm.L * 4);

    // ------------------------------------------------------------------------
    // Prefill Wide-M FP16 WMMA Tests (M=37 tokens, tiles with cnt <= 16 and cnt > 16)
    // ------------------------------------------------------------------------
    float    *x_pf       = (float *)(scratch_mem + 0x200000);
    uint32_t *s_tok      = (uint32_t *)(scratch_mem + 0x300000);
    float    *s_w        = (float *)(scratch_mem + 0x310000);
    uint32_t *s_slot     = (uint32_t *)(scratch_mem + 0x320000);
    uint32_t *t_exp      = (uint32_t *)(scratch_mem + 0x330000);
    uint32_t *t_off      = (uint32_t *)(scratch_mem + 0x331000);
    uint32_t *t_cnt      = (uint32_t *)(scratch_mem + 0x332000);
    uint32_t *pf_meta    = (uint32_t *)(scratch_mem + 0x333000);
    float    *pf_mid     = (float *)(scratch_mem + 0x400000);
    float    *pf_partial = (float *)(scratch_mem + 0x800000);

    read_all(odir, "pf_x.bin", x_pf, tm.M_pf * tm.L * 4);
    read_all(odir, "pf_sorted_tok.bin", s_tok, tm.P_pf * 4);
    read_all(odir, "pf_sorted_w.bin", s_w, tm.P_pf * 4);
    read_all(odir, "pf_sorted_slot.bin", s_slot, tm.P_pf * 4);
    read_all(odir, "pf_tile_exp.bin", t_exp, tm.n_tiles * 4);
    read_all(odir, "pf_tile_off.bin", t_off, tm.n_tiles * 4);
    read_all(odir, "pf_tile_cnt.bin", t_cnt, tm.n_tiles * 4);
    pf_meta[0] = tm.n_tiles;
    pf_meta[1] = tm.P_pf;

    typedef struct __attribute__((packed)) {
        uint64_t exp_mid, x, exp_desc, slot_ptrs, sorted_tok, tile_exp, tile_off, tile_cnt, meta, pair1_tbl;
        uint32_t L, H_max, flags, rsv0, rsv1, rsv2, rsv3, rsv4;
    } KaPfW1;
    KaPfW1 kap1 = { (uint64_t)pf_mid, (uint64_t)x_pf, (uint64_t)descs, (uint64_t)slot_ptrs,
                    (uint64_t)s_tok, (uint64_t)t_exp, (uint64_t)t_off, (uint64_t)t_cnt,
                    (uint64_t)pf_meta, (uint64_t)pair1_tbl,
                    tm.L, tm.H_max, tm.flags, 0, 0, 0, 0, 0 };
    memcpy(ka_mem, &kap1, sizeof(kap1));
    must_dispatch(k_pf_w1, ka_mem, (tm.n_tiles * (tm.H_max / 128)) * 256, 256, 12288, "pf_w1");
    write_all(odir, "out_pf_mid.bin", pf_mid, tm.P_pf * tm.H_max * 4);

    typedef struct __attribute__((packed)) {
        uint64_t out_partial, exp_mid, exp_desc, slot_ptrs, sorted_tok, sorted_w, sorted_slot;
        uint64_t tile_exp, tile_off, tile_cnt, meta, pair1_tbl;
        uint32_t H_max, L, topk, flags;
        uint64_t rsv0, rsv1;
    } KaPfW2;
    KaPfW2 kap2 = { (uint64_t)pf_partial, (uint64_t)pf_mid, (uint64_t)descs, (uint64_t)slot_ptrs,
                    (uint64_t)s_tok, (uint64_t)s_w, (uint64_t)s_slot,
                    (uint64_t)t_exp, (uint64_t)t_off, (uint64_t)t_cnt,
                    (uint64_t)pf_meta, (uint64_t)pair1_tbl,
                    tm.H_max, tm.L, tm.topk, tm.flags, 0, 0 };
    memcpy(ka_mem, &kap2, sizeof(kap2));
    must_dispatch(k_pf_w2, ka_mem, (tm.n_tiles * (tm.L / 128)) * 256, 256, 12288, "pf_w2");
    write_all(odir, "out_pf_partial.bin", pf_partial, tm.M_pf * tm.topk * tm.L * 4);

    kfd_fini();
    return 0;
}
