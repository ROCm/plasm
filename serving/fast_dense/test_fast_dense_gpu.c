// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// ============================================================================
// serving/fast_dense/test_fast_dense_gpu.c - Live GPU Parity Harness for
// FAST6-G1 & FAST8 Kernels on RDNA4 (gfx1201) and RDNA3.5 (gfx1151).
// Zero libc GPU stack (links Plasm's kfd.o directly).
// ============================================================================

#define _POSIX_C_SOURCE 200809L

#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern int64_t kfd_init(void);
extern void *kfd_alloc(uint64_t size, uint64_t flags);
extern int64_t kfd_dispatch(void *kernel_desc_va, void *kernarg_va,
                            uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern void kfd_fini(void);

#ifdef FD_ARCH_GFX1201
extern void kfd_hdp_flush(void);
static inline void fd_hdp_flush(void) { kfd_hdp_flush(); }
#else
static inline void fd_hdp_flush(void) {}
#endif

#define KFD_ALLOC_GTT_COHERENT 0xA6000002ULL
#define KFD_ALLOC_GTT_EXEC     0xE6000002ULL

static void *load_bin_exec(const char *dir, const char *name, size_t *out_sz) {
    char path[512];
    snprintf(path, sizeof(path), "%s/%s.bin", dir, name);
    FILE *f = fopen(path, "rb");
    if (!f) {
        fprintf(stderr, "FATAL: cannot open %s\n", path);
        exit(1);
    }
    fseek(f, 0, SEEK_END);
    long sz = ftell(f);
    fseek(f, 0, SEEK_SET);
    // Pad one extra 4 KiB page past the binary end for trailing instruction fetch.
    void *buf = kfd_alloc((uint64_t)((sz + 4096 + 4095) & ~4095L), KFD_ALLOC_GTT_EXEC);
    if (!buf) {
        fprintf(stderr, "FATAL: kfd_alloc exec failed for %s\n", path);
        exit(1);
    }
    if (fread(buf, 1, (size_t)sz, f) != (size_t)sz) {
        fprintf(stderr, "FATAL: short read %s\n", path);
        exit(1);
    }
    fclose(f);
    if (out_sz) *out_sz = (size_t)sz;
    return buf;
}

static void read_file(const char *dir, const char *name, void *dst, size_t nbytes) {
    char path[512];
    snprintf(path, sizeof(path), "%s/%s", dir, name);
    FILE *f = fopen(path, "rb");
    if (!f) {
        fprintf(stderr, "FATAL: cannot open %s\n", path);
        exit(1);
    }
    if (fread(dst, 1, nbytes, f) != nbytes) {
        fprintf(stderr, "FATAL: short read %s (%zu bytes)\n", path, nbytes);
        exit(1);
    }
    fclose(f);
}

static void write_file(const char *dir, const char *name, const void *src, size_t nbytes) {
    char path[512];
    snprintf(path, sizeof(path), "%s/%s", dir, name);
    FILE *f = fopen(path, "wb");
    if (!f) {
        fprintf(stderr, "FATAL: cannot create %s\n", path);
        exit(1);
    }
    if (fwrite(src, 1, nbytes, f) != nbytes) {
        fprintf(stderr, "FATAL: short write %s\n", path);
        exit(1);
    }
    fclose(f);
}

static void must_dispatch(void *kern, void *ka, uint32_t gx, uint32_t bx, uint32_t lds, const char *tag) {
    fd_hdp_flush();
    int64_t rc = kfd_dispatch(kern, ka, gx, bx, lds);
    if (rc < 0) {
        fprintf(stderr, "FATAL: kfd_dispatch %s failed rc=%lld\n", tag, (long long)rc);
        exit(1);
    }
}

int main(int argc, char **argv) {
    const char *kdir = NULL;
    const char *stq_kdir = NULL;
    const char *odir = NULL;
    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--kdir") && i + 1 < argc) kdir = argv[++i];
        else if (!strcmp(argv[i], "--stq-kdir") && i + 1 < argc) stq_kdir = argv[++i];
        else if (!strcmp(argv[i], "--oracle-dir") && i + 1 < argc) odir = argv[++i];
    }
    if (!kdir || !odir) {
        fprintf(stderr, "usage: %s --kdir <dir> [--stq-kdir <dir>] --oracle-dir <dir>\n", argv[0]);
        return 2;
    }
    if (kfd_init() < 0) {
        fprintf(stderr, "FATAL: kfd_init failed\n");
        return 1;
    }

    void *k_deq   = load_bin_exec(kdir, "k_fast6_g1_dequant_rows", NULL);
    void *k_gemv  = load_bin_exec(kdir, "k_fast6_g1_gemv", NULL);
    void *k_qx    = load_bin_exec(kdir, "k_fast6_g1_quant_x", NULL);
    void *k_wmma  = load_bin_exec(kdir, "k_fast6_g1_pf_wmma", NULL);
    void *k_b2    = load_bin_exec(kdir, "k_fast6_g1_build_head_2bit", NULL);
    void *k_hv    = load_bin_exec(kdir, "k_fast6_g1_head_verify", NULL);
    void *k_f8    = load_bin_exec(kdir, "k_fast8_gemv", NULL);
    void *k_scr   = stq_kdir ? load_bin_exec(stq_kdir, "k_stq_head_screen_2bit", NULL) : NULL;
    void *k_pick  = stq_kdir ? load_bin_exec(stq_kdir, "k_stq_head_pick_toph", NULL) : NULL;

    // Shared GPU buffer pool (32 MiB coherent GTT)
    uint8_t *buf = (uint8_t *)kfd_alloc(32ULL << 20, KFD_ALLOC_GTT_COHERENT);
    if (!buf) { fprintf(stderr, "FATAL: kfd_alloc pool failed\n"); return 1; }
    memset(buf, 0, 32ULL << 20);

    uint8_t *ka_mem = buf + 0x000000;        // 4 KiB kernarg
    uint8_t *tbl    = buf + 0x001000;        // 6656 B tables
    read_file(odir, "tables.bin", tbl, 0x1A00);

    // ------------------------------------------------------------------------
    // Test 1: FAST6-G1 dequant_rows (raw & inv-rotated) + indexed embed gather
    //   N=24, K=384 (G=3, k_words=74), M_emb=4
    // ------------------------------------------------------------------------
    {
        const uint32_t N = 24, K = 384, KW = 74;
        int32_t *w = (int32_t *)(buf + 0x010000);
        float *sc = (float *)(buf + 0x020000);
        float *y_raw = (float *)(buf + 0x030000);
        float *y_rot = (float *)(buf + 0x040000);
        uint32_t *ids = (uint32_t *)(buf + 0x050000);
        float *y_emb = (float *)(buf + 0x060000);
        read_file(odir, "t1_w.bin", w, N * KW * 4);
        read_file(odir, "t1_sc.bin", sc, N * 4);
        read_file(odir, "t1_ids.bin", ids, 4 * 4);

        typedef struct __attribute__((packed)) {
            uint64_t y, w, sc, ids, tables;
            uint32_t M, K, kw, r0, k_off_g, flags;
        } KaDeq;
        KaDeq ka = { (uint64_t)y_raw, (uint64_t)w, (uint64_t)sc, 0, (uint64_t)tbl, N, K, KW, 0, 0, 1 };
        memcpy(ka_mem, &ka, sizeof(ka));
        must_dispatch(k_deq, ka_mem, N * 256, 256, 8704, "deq_raw");
        write_file(odir, "t1_out_raw.bin", y_raw, N * K * 4);

        // 1b: inverse-rotated dense weights (flags=0)
        ka.y = (uint64_t)y_rot; ka.flags = 0;
        memcpy(ka_mem, &ka, sizeof(ka));
        must_dispatch(k_deq, ka_mem, N * 256, 256, 8704, "deq_rot");
        write_file(odir, "t1_out_rot.bin", y_rot, N * K * 4);

        // 1c: indexed embed gather (M=4, ids!=0, r0_or_N=N)
        ka.y = (uint64_t)y_emb; ka.ids = (uint64_t)ids; ka.M = 4; ka.r0 = N; ka.flags = 0;
        memcpy(ka_mem, &ka, sizeof(ka));
        must_dispatch(k_deq, ka_mem, 4 * 256, 256, 8704, "deq_emb");
        write_file(odir, "t1_out_emb.bin", y_emb, 4 * K * 4);
    }

    // ------------------------------------------------------------------------
    // Test 2: FAST6-G1 GEMV (B=4, N=24 non-multiple-of-128, K=384, k_off_g=2,
    //         linear & crelu2 & split_k=4)
    // ------------------------------------------------------------------------
    {
        const uint32_t B = 4, N = 24, K = 384, KW = 74, KOFF = 2;
        int32_t *w = (int32_t *)(buf + 0x010000);
        float *sc = (float *)(buf + 0x020000);
        float *x = (float *)(buf + 0x070000);
        float *y_lin = (float *)(buf + 0x080000);
        float *y_cr  = (float *)(buf + 0x090000);
        float *y_sk  = (float *)(buf + 0x0A0000);
        read_file(odir, "t2_x.bin", x, B * K * 4);

        typedef struct __attribute__((packed)) {
            uint64_t y, w, sc, x, tables;
            uint32_t N, K, kw, B, sk_shift, k_off_g, y_tst, y_sst, x_tst, flags;
        } KaGemv;
        KaGemv ka = { (uint64_t)y_lin, (uint64_t)w, (uint64_t)sc, (uint64_t)x, (uint64_t)tbl,
                      N, K, KW, B, 0, KOFF, N * 4, B * N * 4, K * 4, 0 };
        memcpy(ka_mem, &ka, sizeof(ka));
        must_dispatch(k_gemv, ka_mem, ((N + 7) / 8) * 256, 256, 12800, "gemv_lin");
        write_file(odir, "t2_out_lin.bin", y_lin, B * N * 4);

        // 2b: crelu2 (flags=1)
        ka.y = (uint64_t)y_cr; ka.flags = 1;
        memcpy(ka_mem, &ka, sizeof(ka));
        must_dispatch(k_gemv, ka_mem, ((N + 7) / 8) * 256, 256, 12800, "gemv_crelu2");
        write_file(odir, "t2_out_crelu2.bin", y_cr, B * N * 4);

        // 2c: split_k=2 (sk_shift=1)
        ka.y = (uint64_t)y_sk; ka.sk_shift = 1; ka.flags = 0;
        memcpy(ka_mem, &ka, sizeof(ka));
        must_dispatch(k_gemv, ka_mem, (((N + 7) / 8) << 1) * 256, 256, 12800, "gemv_sk2");
        write_file(odir, "t2_out_sk2.bin", y_sk, 2 * B * N * 4);

        // 2d: ROTATE_ONLY_F32 (quant_x flags=4) + X_ALREADY_ROTATED GEMV (B=4, B=1, ACCUMULATE_Y)
        float *x_rot = (float *)(buf + 0x0B0000);
        float *y_rot4 = (float *)(buf + 0x0C0000);
        float *y_rot1 = (float *)(buf + 0x0D0000);
        struct __attribute__((packed)) {
            uint64_t xq, xsc, xf, tables;
            uint32_t M, K, k_off_g, x_tst, flags, rsv;
            uint64_t rsv2;
        } ka_rot = { (uint64_t)x_rot, 0, (uint64_t)x, (uint64_t)tbl, B, K, KOFF, K * 4, 4, 0, 0 };
        memcpy(ka_mem, &ka_rot, sizeof(ka_rot));
        must_dispatch(k_qx, ka_mem, B * 256, 256, 64, "rot_only_x");

        // B=4 X_ALREADY_ROTATED
        KaGemv ka_r4 = { (uint64_t)y_rot4, (uint64_t)w, (uint64_t)sc, (uint64_t)x_rot, (uint64_t)tbl,
                         N, K, KW, B, 0, KOFF, N * 4, B * N * 4, K * 4, 2 };
        memcpy(ka_mem, &ka_r4, sizeof(ka_r4));
        must_dispatch(k_gemv, ka_mem, ((N + 7) / 8) * 256, 256, 12800, "gemv_rot_b4");
        write_file(odir, "t2_out_rot4.bin", y_rot4, B * N * 4);

        // B=1 X_ALREADY_ROTATED + ACCUMULATE_Y (adds onto y_rot1 initialized with y_rot4[0])
        memcpy(y_rot1, y_rot4, N * 4);
        KaGemv ka_r1 = { (uint64_t)y_rot1, (uint64_t)w, (uint64_t)sc, (uint64_t)x_rot, (uint64_t)tbl,
                         N, K, KW, 1, 0, KOFF, N * 4, N * 4, K * 4, 6 };
        memcpy(ka_mem, &ka_r1, sizeof(ka_r1));
        must_dispatch(k_gemv, ka_mem, ((N + 7) / 8) * 256, 256, 12800, "gemv_rot_b1_acc");
        write_file(odir, "t2_out_rot1_acc.bin", y_rot1, N * 4);

        // 2e: ROWS_PER_WAVE_2 (16 rows/WG, flags |= 8) for B=4 and B=1 + ACC
        float *y_r2_4 = (float *)(buf + 0x0E0000);
        float *y_r2_1 = (float *)(buf + 0x0F0000);
        KaGemv ka_r2_4 = { (uint64_t)y_r2_4, (uint64_t)w, (uint64_t)sc, (uint64_t)x_rot, (uint64_t)tbl,
                           N, K, KW, B, 0, KOFF, N * 4, B * N * 4, K * 4, 10 };
        memcpy(ka_mem, &ka_r2_4, sizeof(ka_r2_4));
        must_dispatch(k_gemv, ka_mem, ((N + 15) / 16) * 256, 256, 12800, "gemv_r2_b4");
        write_file(odir, "t2_out_r2_4.bin", y_r2_4, B * N * 4);

        memcpy(y_r2_1, y_rot4, N * 4);
        KaGemv ka_r2_1 = { (uint64_t)y_r2_1, (uint64_t)w, (uint64_t)sc, (uint64_t)x_rot, (uint64_t)tbl,
                           N, K, KW, 1, 0, KOFF, N * 4, N * 4, K * 4, 14 };
        memcpy(ka_mem, &ka_r2_1, sizeof(ka_r2_1));
        must_dispatch(k_gemv, ka_mem, ((N + 15) / 16) * 256, 256, 12800, "gemv_r2_b1_acc");
        write_file(odir, "t2_out_r2_1.bin", y_r2_1, N * 4);
    }

    // ------------------------------------------------------------------------
    // Test 3: FAST6-G1 quant_x + pf_wmma (M=37, N=152 non-128, K=512, k_off_g=4)
    //   Tests BM=32 (00), BM=64 (01), and BM=128 BN=64 (10)
    // ------------------------------------------------------------------------
    {
        const uint32_t M = 37, N = 152, K = 512, KW = 98, KOFF = 4;
        int32_t *w = (int32_t *)(buf + 0x100000);
        float *sc = (float *)(buf + 0x180000);
        float *x = (float *)(buf + 0x190000);
        int8_t *xq = (int8_t *)(buf + 0x200000);
        float *xsc = (float *)(buf + 0x240000);
        float *y_pf = (float *)(buf + 0x280000);
        float *y_pf_cr = (float *)(buf + 0x2C0000);
        float *y_pf64 = (float *)(buf + 0x300000);
        float *y_pf128 = (float *)(buf + 0x340000);
        read_file(odir, "t3_w.bin", w, N * KW * 4);
        read_file(odir, "t3_sc.bin", sc, N * 4);
        read_file(odir, "t3_x.bin", x, M * K * 4);

        struct __attribute__((packed)) {
            uint64_t xq, xsc, xf, tables;
            uint32_t M, K, k_off_g, x_tst, flags, rsv;
            uint64_t rsv2;
        } ka_qx = { (uint64_t)xq, (uint64_t)xsc, (uint64_t)x, (uint64_t)tbl, M, K, KOFF, K * 4, 0, 0, 0 };
        memcpy(ka_mem, &ka_qx, sizeof(ka_qx));
        must_dispatch(k_qx, ka_mem, M * 256, 256, 64, "quant_x");
        write_file(odir, "t3_out_xq.bin", xq, M * K);
        write_file(odir, "t3_out_xsc.bin", xsc, M * 4);

        struct __attribute__((packed)) {
            uint64_t y, w, wsc, xq, xsc, tables;
            uint32_t M, N, K, packed_cfg;
        } ka_pf = { (uint64_t)y_pf, (uint64_t)w, (uint64_t)sc, (uint64_t)xq, (uint64_t)xsc, (uint64_t)tbl,
                    M, N, K, KW };
        uint32_t gx = ((M + 31) / 32) * ((N + 127) / 128) * 256;
        memcpy(ka_mem, &ka_pf, sizeof(ka_pf));
        must_dispatch(k_wmma, ka_mem, gx, 256, 29184, "pf_wmma");
        write_file(odir, "t3_out_pf.bin", y_pf, M * N * 4);

        ka_pf.y = (uint64_t)y_pf_cr; ka_pf.packed_cfg = KW | (1u << 16);
        memcpy(ka_mem, &ka_pf, sizeof(ka_pf));
        must_dispatch(k_wmma, ka_mem, gx, 256, 29184, "pf_wmma_cr");
        write_file(odir, "t3_out_pf_cr.bin", y_pf_cr, M * N * 4);

        uint32_t gx64 = ((M + 63) / 64) * ((N + 127) / 128) * 256;
        ka_pf.y = (uint64_t)y_pf64; ka_pf.packed_cfg = KW | (1u << 17);
        memcpy(ka_mem, &ka_pf, sizeof(ka_pf));
        must_dispatch(k_wmma, ka_mem, gx64, 256, 29184, "pf_wmma_bm64");
        write_file(odir, "t3_out_pf64.bin", y_pf64, M * N * 4);

        uint32_t gx128 = ((M + 127) / 128) * ((N + 63) / 64) * 256;
        ka_pf.y = (uint64_t)y_pf128; ka_pf.packed_cfg = KW | (1u << 18);
        memcpy(ka_mem, &ka_pf, sizeof(ka_pf));
        must_dispatch(k_wmma, ka_mem, gx128, 256, 29184, "pf_wmma_bm128");
        write_file(odir, "t3_out_pf128.bin", y_pf128, M * N * 4);
    }

    // ------------------------------------------------------------------------
    // Test 4: FAST6-G1 2-bit Head Screen Build + Screen + Pick + Verify
    //   N=2048 (16 chunks), K=512 (G=4, KW=98), B=2, H=4 (H_log2=2)
    // ------------------------------------------------------------------------
    if (k_scr && k_pick) {
        const uint32_t N = 2048, K = 512, KW = 98, B = 2, NC = 16, H = 4, HLOG2 = 2;
        int32_t *w = (int32_t *)(buf + 0x400000);
        float *sc = (float *)(buf + 0x500000);
        float *x = (float *)(buf + 0x520000);
        uint8_t *w2b = buf + 0x600000;
        float *pval = (float *)(buf + 0x700000);
        uint32_t *pidx = (uint32_t *)(buf + 0x710000);
        uint32_t *hchk = (uint32_t *)(buf + 0x720000);
        uint32_t *hrow = (uint32_t *)(buf + 0x724000);
        float *mval = (float *)(buf + 0x730000);
        uint32_t *midx = (uint32_t *)(buf + 0x740000);
        read_file(odir, "t4_w.bin", w, N * KW * 4);
        read_file(odir, "t4_sc.bin", sc, N * 4);
        read_file(odir, "t4_x.bin", x, B * K * 4);

        struct __attribute__((packed)) {
            uint64_t w2b, w, sc, tables;
            uint32_t N, K, kw, nc, k_off_g, rsv;
            uint64_t rsv2;
        } ka_b2 = { (uint64_t)w2b, (uint64_t)w, (uint64_t)sc, (uint64_t)tbl, N, K, KW, NC, 0, 0, 0 };
        memcpy(ka_mem, &ka_b2, sizeof(ka_b2));
        must_dispatch(k_b2, ka_mem, NC * 256, 256, 8704, "build_head_2bit");

        struct __attribute__((packed)) {
            uint64_t pval, pidx, w2b, xf;
            uint32_t N, K, B, rsv;
        } ka_scr = { (uint64_t)pval, (uint64_t)pidx, (uint64_t)w2b, (uint64_t)x, N, K, B, 0 };
        memcpy(ka_mem, &ka_scr, sizeof(ka_scr));
        must_dispatch(k_scr, ka_mem, NC * 128, 128, 2048, "head_screen_2bit");

        struct __attribute__((packed)) {
            uint64_t hchk, hrow, pval, pidx;
            uint32_t nc, H, B, rsv;
        } ka_pk = { (uint64_t)hchk, (uint64_t)hrow, (uint64_t)pval, (uint64_t)pidx, NC, H, B, 0 };
        memcpy(ka_mem, &ka_pk, sizeof(ka_pk));
        must_dispatch(k_pick, ka_mem, B * 256, 256, 8192, "head_pick_toph");

        struct __attribute__((packed)) {
            uint64_t mval, midx, w, sc, xf, hchk, tables;
            uint32_t N, K, kw, H, B, hlog2;
        } ka_hv = { (uint64_t)mval, (uint64_t)midx, (uint64_t)w, (uint64_t)sc, (uint64_t)x,
                    (uint64_t)hchk, (uint64_t)tbl, N, K, KW, H, B, HLOG2 };
        memcpy(ka_mem, &ka_hv, sizeof(ka_hv));
        must_dispatch(k_hv, ka_mem, B * H * 4 * 256, 256, 9280, "head_verify");
        write_file(odir, "t4_out_mval.bin", mval, B * H * 4 * 4);
        write_file(odir, "t4_out_midx.bin", midx, B * H * 4 * 4);
    }

    // ------------------------------------------------------------------------
    // Test 5: FAST8 GEMV (B=3, N=36, K=384, G=128 and G=64, k_off_g=1)
    // ------------------------------------------------------------------------
    {
        const uint32_t B = 3, N = 36, K = 384, KOFF = 1;
        int8_t *w8 = (int8_t *)(buf + 0x800000);
        uint16_t *sc128 = (uint16_t *)(buf + 0x820000);
        uint16_t *sc64  = (uint16_t *)(buf + 0x830000);
        float *x8 = (float *)(buf + 0x840000);
        float *y128 = (float *)(buf + 0x850000);
        float *y64  = (float *)(buf + 0x860000);
        read_file(odir, "t5_w8.bin", w8, N * K);
        read_file(odir, "t5_sc128.bin", sc128, (K / 128) * N * 2);
        read_file(odir, "t5_sc64.bin", sc64, (K / 64) * N * 2);
        read_file(odir, "t5_x8.bin", x8, B * K * 4);

        struct __attribute__((packed)) {
            uint64_t y, w, sc, x, tables;
            uint32_t N, K, g_sc, B, k_off_g, y_st, x_st, flags;
            uint64_t rsv;
        } ka = { (uint64_t)y128, (uint64_t)w8, (uint64_t)sc128, (uint64_t)x8, (uint64_t)tbl,
                 N, K, 128, B, KOFF, N * 4, K * 4, 0, 0 };
        memcpy(ka_mem, &ka, sizeof(ka));
        must_dispatch(k_f8, ka_mem, ((N + 7) / 8) * 256, 256, 4096, "fast8_g128");
        write_file(odir, "t5_out_128.bin", y128, B * N * 4);

        ka.y = (uint64_t)y64; ka.sc = (uint64_t)sc64; ka.g_sc = 64;
        memcpy(ka_mem, &ka, sizeof(ka));
        must_dispatch(k_f8, ka_mem, ((N + 7) / 8) * 256, 256, 4096, "fast8_g64");
        write_file(odir, "t5_out_64.bin", y64, B * N * 4);
    }

    kfd_fini();
    return 0;
}
