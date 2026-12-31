/*
 * Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 *
 * test_hy41_kernels.c - Live GPU driver for verifying all 11 Hy4.1-Flash
 * custom kernels against test_hy41_kernels.py on gfx1201 and gfx1151.
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern int64_t kfd_init(void);
extern void    kfd_fini(void);
extern int64_t kfd_alloc(uint64_t size, uint64_t flags);
extern int64_t kfd_free_buf(uint64_t va);
extern int64_t kfd_dispatch(uint64_t desc_va, uint64_t kernarg_va,
                            uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);

#define KFD_ALLOC_GTT_EXEC  0xE6000002ULL
#define KFD_ALLOC_GTT_NC    0xA6000002ULL

static uint64_t alloc_gtt(size_t n) {
    size_t sz = (n + 4095u) & ~4095u;
    if (sz == 0) sz = 4096u;
    int64_t va = kfd_alloc(sz, KFD_ALLOC_GTT_NC);
    if (va <= 0) { fprintf(stderr, "kfd_alloc(%zu) failed: %ld\n", sz, (long)va); exit(2); }
    memset((void *)(uintptr_t)va, 0, sz);
    return (uint64_t)va;
}

static uint64_t load_kernel(const char *kdir, const char *name) {
    char path[512];
    snprintf(path, sizeof(path), "%s/%s.bin", kdir, name);
    FILE *f = fopen(path, "rb");
    if (!f) { perror(path); exit(2); }
    fseek(f, 0, SEEK_END);
    long sz = ftell(f);
    fseek(f, 0, SEEK_SET);
    size_t alloc_sz = ((size_t)sz + 4095u) & ~4095u;
    alloc_sz += 4096u; /* guard page for GPU instruction prefetch */
    int64_t va = kfd_alloc(alloc_sz, KFD_ALLOC_GTT_EXEC);
    if (va <= 0) { fprintf(stderr, "kfd_alloc EXEC(%s) failed: %ld\n", name, (long)va); exit(2); }
    memset((void *)(uintptr_t)va, 0, alloc_sz);
    if (fread((void *)(uintptr_t)va, 1, (size_t)sz, f) != (size_t)sz) { perror("fread"); exit(2); }
    fclose(f);
    return (uint64_t)va;
}

static uint64_t read_file_gtt(const char *dir, const char *fname, size_t *out_sz) {
    char path[512];
    snprintf(path, sizeof(path), "%s/%s", dir, fname);
    FILE *f = fopen(path, "rb");
    if (!f) { perror(path); exit(2); }
    fseek(f, 0, SEEK_END);
    long sz = ftell(f);
    fseek(f, 0, SEEK_SET);
    uint64_t va = alloc_gtt((size_t)sz);
    if (sz > 0 && fread((void *)(uintptr_t)va, 1, (size_t)sz, f) != (size_t)sz) { perror("fread"); exit(2); }
    fclose(f);
    if (out_sz) *out_sz = (size_t)sz;
    return va;
}

static void write_file(const char *dir, const char *fname, uint64_t va, size_t sz) {
    char path[512];
    snprintf(path, sizeof(path), "%s/%s", dir, fname);
    FILE *f = fopen(path, "wb");
    if (!f) { perror(path); exit(2); }
    if (sz > 0 && fwrite((void *)(uintptr_t)va, 1, sz, f) != sz) { perror("fwrite"); exit(2); }
    fclose(f);
}

static void run_disp(uint64_t kva, uint32_t gx, uint32_t bx, uint32_t lds, uint64_t ka, const char *tag) {
    int64_t rc = kfd_dispatch(kva, ka, gx, bx, lds);
    if (rc != 0) { fprintf(stderr, "dispatch(%s) failed: %ld\n", tag, (long)rc); exit(3); }
}

int main(int argc, char **argv) {
    if (argc < 3) {
        fprintf(stderr, "usage: %s <kdir> <workdir>\n", argv[0]);
        return 1;
    }
    const char *kdir = argv[1];
    const char *wdir = argv[2];
    if (kfd_init() != 0) { fprintf(stderr, "kfd_init failed\n"); return 2; }

    uint64_t k_gemm   = load_kernel(kdir, "k_hy41_bf16_gemm");
    uint64_t k_ihcpre = load_kernel(kdir, "k_hy41_ihc_pre");
    uint64_t k_ihcpst = load_kernel(kdir, "k_hy41_ihc_post");
    uint64_t k_mlaprp = load_kernel(kdir, "k_hy41_mla_prep");
    uint64_t k_mlaabs = load_kernel(kdir, "k_hy41_mla_absorb");
    uint64_t k_mlaatt = load_kernel(kdir, "k_hy41_mla_attn");
    uint64_t k_idxpl  = load_kernel(kdir, "k_hy41_indexer_pool");
    uint64_t k_idxsc  = load_kernel(kdir, "k_hy41_indexer_score_topk");
    uint64_t k_router = load_kernel(kdir, "k_hy41_router_top16");
    uint64_t k_engram = load_kernel(kdir, "k_hy41_engram");
    uint64_t k_aux    = load_kernel(kdir, "k_hy41_aux");
    uint64_t ka = alloc_gtt(256);

    /* 1. bf16_gemm (B=3, N=64, K=256, BF16 W + BF16 bias) */
    {
        uint64_t x = read_file_gtt(wdir, "gemm_x.bin", NULL);
        uint64_t w = read_file_gtt(wdir, "gemm_w.bin", NULL);
        uint64_t b = read_file_gtt(wdir, "gemm_b.bin", NULL);
        uint64_t y = alloc_gtt(3 * 64 * 4);
        uint64_t *p = (uint64_t *)(uintptr_t)ka;
        uint32_t *u = (uint32_t *)(uintptr_t)ka;
        p[0] = y; p[1] = x; p[2] = w; p[3] = b;
        u[8] = 3; u[9] = 64; u[10] = 256; u[11] = 0;
        run_disp(k_gemm, 3 * 64 * 128, 128, 32, ka, "bf16_gemm");
        write_file(wdir, "gemm_y.bin", y, 3 * 64 * 4);
    }

    /* 2. ihc_pre (B=2, sublayer is_head=0 AND head is_head=1) + ihc_post */
    {
        uint64_t h   = read_file_gtt(wdir, "ihc_h.bin", NULL);
        uint64_t fn  = read_file_gtt(wdir, "ihc_fn.bin", NULL);
        uint64_t bs  = read_file_gtt(wdir, "ihc_base.bin", NULL);
        uint64_t sc  = read_file_gtt(wdir, "ihc_scale.bin", NULL);
        uint64_t nw  = read_file_gtt(wdir, "ihc_nw.bin", NULL);
        uint64_t y1  = read_file_gtt(wdir, "ihc_y1.bin", NULL);
        uint64_t y2  = read_file_gtt(wdir, "ihc_y2.bin", NULL);
        uint64_t nw2 = read_file_gtt(wdir, "ihc_nw2.bin", NULL);
        uint64_t xo  = alloc_gtt(2 * 3072 * 4);
        uint64_t po  = alloc_gtt(2 * 4 * 4);
        uint64_t *p = (uint64_t *)(uintptr_t)ka;
        uint32_t *u = (uint32_t *)(uintptr_t)ka;
        p[0] = xo; p[1] = po; p[2] = h; p[3] = fn; p[4] = bs; p[5] = sc; p[6] = nw;
        u[14] = 2; u[15] = 0;
        run_disp(k_ihcpre, 2 * 256, 256, 512, ka, "ihc_pre");
        write_file(wdir, "ihc_xnorm.bin", xo, 2 * 3072 * 4);
        write_file(wdir, "ihc_post_out.bin", po, 2 * 4 * 4);

        /* head mode (is_head=1) */
        uint64_t xh = alloc_gtt(2 * 3072 * 4);
        p[0] = xh; u[15] = 1;
        run_disp(k_ihcpre, 2 * 256, 256, 512, ka, "ihc_head");
        write_file(wdir, "ihc_head_xnorm.bin", xh, 2 * 3072 * 4);

        /* ihc_post (fused y1 + y2 + RMSNorm + writeback) */
        p[0] = h; p[1] = y1; p[2] = y2; p[3] = nw2; p[4] = po;
        u[10] = 2; u[11] = 0;
        run_disp(k_ihcpst, 2 * 256, 256, 64, ka, "ihc_post");
        write_file(wdir, "ihc_h_after.bin", h, 2 * 4 * 3072 * 4);
    }

    /* 3. mla_prep (m0 q_a_norm, m1 kv_norm_rope_store, m2 q_rope) + mla_absorb + mla_attn */
    {
        uint64_t qa   = read_file_gtt(wdir, "mla_qa.bin", NULL);
        uint64_t qan  = read_file_gtt(wdir, "mla_qan.bin", NULL);
        uint64_t kva  = read_file_gtt(wdir, "mla_kva.bin", NULL);
        uint64_t kvan = read_file_gtt(wdir, "mla_kvan.bin", NULL);
        uint64_t frq  = read_file_gtt(wdir, "mla_freqs.bin", NULL);
        uint64_t q    = read_file_gtt(wdir, "mla_q.bin", NULL);
        uint64_t kvb  = read_file_gtt(wdir, "mla_kvb.bin", NULL);
        uint64_t gate = read_file_gtt(wdir, "mla_gate.bin", NULL);
        uint64_t sink = read_file_gtt(wdir, "mla_sink.bin", NULL);
        uint64_t qres = alloc_gtt(4 * 1024 * 4);
        uint64_t ckv  = alloc_gtt(512 * 512 * 2);
        uint64_t kpe  = alloc_gtt(512 * 64 * 2);
        uint64_t qlat = alloc_gtt(4 * 32 * 512 * 4);
        uint64_t ulat = alloc_gtt(4 * 32 * 512 * 4);
        uint64_t vout = alloc_gtt(4 * 32 * 256 * 4);
        uint64_t *p = (uint64_t *)(uintptr_t)ka;
        uint32_t *u = (uint32_t *)(uintptr_t)ka;

        /* m0: q_a_norm (B=4) */
        p[0] = qres; p[1] = qa; p[2] = qan; p[3] = 0; p[4] = 0;
        u[10] = 4; u[11] = 0; u[12] = 0; u[13] = 0;
        run_disp(k_mlaprp, 4 * 256, 256, 64, ka, "mla_qnorm");
        write_file(wdir, "mla_qres.bin", qres, 4 * 1024 * 4);

        /* m1: kv_norm_rope_store (B=4, p0=510, win=512 -> tests wraparound.) */
        p[0] = ckv; p[1] = kpe; p[2] = kva; p[3] = kvan; p[4] = frq;
        u[10] = 4; u[11] = 510; u[12] = 512; u[13] = 1;
        run_disp(k_mlaprp, 4 * 256, 256, 64, ka, "mla_kvstore");
        write_file(wdir, "mla_ckv.bin", ckv, 512 * 512 * 2);
        write_file(wdir, "mla_kpe.bin", kpe, 512 * 64 * 2);

        /* Also store at p0=0, win=0 for attention test with 4 causal keys */
        uint64_t ckv0 = alloc_gtt(16 * 512 * 2);
        uint64_t kpe0 = alloc_gtt(16 * 64 * 2);
        p[0] = ckv0; p[1] = kpe0; p[2] = kva; p[3] = kvan; p[4] = frq;
        u[10] = 4; u[11] = 0; u[12] = 0; u[13] = 1;
        run_disp(k_mlaprp, 4 * 256, 256, 64, ka, "mla_kvstore0");

        /* m2: q_rope (B=4, H=32, log2_H=5, p0=0) */
        p[0] = q; p[1] = frq;
        u[10] = 4; u[11] = 0; u[12] = 5; u[13] = 2;
        run_disp(k_mlaprp, 4 * 32 * 32, 32, 0, ka, "mla_qrope");
        write_file(wdir, "mla_q_roped.bin", q, 4 * 32 * 256 * 4);

        /* absorb m0: q_absorb (B=4, H=32) */
        p[0] = qlat; p[1] = q; p[2] = kvb; p[3] = 0;
        u[8] = 4; u[9] = 32; u[10] = 5; u[11] = 0;
        run_disp(k_mlaabs, 4 * 32 * 8 * 64, 64, 768, ka, "mla_qabsorb");
        write_file(wdir, "mla_qlat.bin", qlat, 4 * 32 * 512 * 4);

        /* mla_attn (B=4, H=32, p0=0, win=0, n_sel=0) */
        p[0] = ulat; p[1] = qlat; p[2] = q; p[3] = ckv0; p[4] = kpe0; p[5] = sink; p[6] = 0;
        u[14] = 4; u[15] = 32; u[16] = 5; u[17] = 0; u[18] = 0; u[19] = 0;
        run_disp(k_mlaatt, 4 * 32 * 256, 256, 64, ka, "mla_attn");
        write_file(wdir, "mla_ulat.bin", ulat, 4 * 32 * 512 * 4);

        /* absorb m1: v_absorb_gate (B=4, H=32) */
        p[0] = vout; p[1] = ulat; p[2] = kvb; p[3] = gate;
        u[8] = 4; u[9] = 32; u[10] = 5; u[11] = 1;
        run_disp(k_mlaabs, 4 * 32 * 256 * 32, 32, 0, ka, "mla_vgate");
        write_file(wdir, "mla_vout.bin", vout, 4 * 32 * 256 * 4);
    }

    /* 4. indexer_pool (m0 tok_key_norm, m1 pool_groups) + indexer_score_topk (m0 score, m1 topk511) */
    {
        uint64_t raw  = read_file_gtt(wdir, "idx_raw.bin", NULL);   /* [2400, 128] f32 -> 600 groups. */
        uint64_t tkn  = read_file_gtt(wdir, "idx_tkn.bin", NULL);   /* [128] bf16 */
        uint64_t kv   = read_file_gtt(wdir, "idx_kv.bin", NULL);    /* [128, 128] f32 */
        uint64_t kg   = read_file_gtt(wdir, "idx_kg.bin", NULL);    /* [128, 128] f32 */
        uint64_t ape  = read_file_gtt(wdir, "idx_ape.bin", NULL);   /* [4, 128] f32 */
        uint64_t kn   = read_file_gtt(wdir, "idx_kn.bin", NULL);    /* [128] f32 */
        uint64_t qidx = read_file_gtt(wdir, "idx_q.bin", NULL);     /* [2, 2048] f32 */
        uint64_t hw   = read_file_gtt(wdir, "idx_hw.bin", NULL);    /* [2, 16] f32 */
        uint64_t frq  = read_file_gtt(wdir, "idx_freqs.bin", NULL); /* [32] f32 */
        uint64_t tks  = alloc_gtt(2400 * 128 * 4);
        uint64_t pls  = alloc_gtt(600 * 128 * 4);
        uint64_t scs  = alloc_gtt(2 * 600 * 4);
        uint64_t sel  = alloc_gtt(2 * 512 * 4);
        uint64_t *p = (uint64_t *)(uintptr_t)ka;
        uint32_t *u = (uint32_t *)(uintptr_t)ka;

        p[0] = tks; p[1] = raw; p[2] = tkn;
        u[12] = 2400; u[13] = 0; u[14] = 0;
        run_disp(k_idxpl, 2400 * 32, 32, 0, ka, "idx_tknorm");

        p[0] = pls; p[1] = tks; p[2] = kn; p[3] = kv; p[4] = kg; p[5] = ape;
        u[12] = 600; u[13] = 0; u[14] = 1;
        run_disp(k_idxpl, 600 * 128, 128, 2080, ka, "idx_pool");
        write_file(wdir, "idx_pooled.bin", pls, 600 * 128 * 4);

        p[0] = scs; p[1] = qidx; p[2] = pls; p[3] = hw; p[4] = frq;
        u[10] = 2; u[11] = 600; u[12] = 2398; u[13] = 0;
        run_disp(k_idxsc, 2 * 600 * 128, 128, 2048, ka, "idx_score");
        write_file(wdir, "idx_scores.bin", scs, 2 * 600 * 4);

        p[0] = sel; p[1] = scs;
        u[10] = 2; u[11] = 600; u[12] = 2398; u[13] = 1;
        run_disp(k_idxsc, 2 * 256, 256, 2048, ka, "idx_topk");
        write_file(wdir, "idx_sel.bin", sel, 2 * 512 * 4);
    }

    /* 5. router_top16 (B=3, E=512) */
    {
        uint64_t lg  = read_file_gtt(wdir, "rt_logits.bin", NULL);
        uint64_t bs  = read_file_gtt(wdir, "rt_bias.bin", NULL);
        uint64_t ids = alloc_gtt(3 * 16 * 4);
        uint64_t ws  = alloc_gtt(3 * 16 * 4);
        uint64_t *p = (uint64_t *)(uintptr_t)ka;
        uint32_t *u = (uint32_t *)(uintptr_t)ka;
        p[0] = ids; p[1] = ws; p[2] = lg; p[3] = bs;
        u[8] = 3; u[9] = 0x407FDF3Bu; /* 3.998f */
        run_disp(k_router, 3 * 32, 32, 0, ka, "router_top16");
        write_file(wdir, "rt_ids.bin", ids, 3 * 16 * 4);
        write_file(wdir, "rt_w.bin", ws, 3 * 16 * 4);
    }

    /* 6. engram (m0 dequant_head_norm, m1 gate_apply with B=2 where t=1 is dead.) */
    {
        uint64_t raw = read_file_gtt(wdir, "eng_raw.bin", NULL);
        uint64_t hns = read_file_gtt(wdir, "eng_hns.bin", NULL);
        uint64_t h   = read_file_gtt(wdir, "eng_h.bin", NULL);
        uint64_t v   = read_file_gtt(wdir, "eng_v.bin", NULL);
        uint64_t ks  = read_file_gtt(wdir, "eng_ks.bin", NULL);
        uint64_t gm  = read_file_gtt(wdir, "eng_gm.bin", NULL);
        uint64_t nk  = read_file_gtt(wdir, "eng_nk.bin", NULL);
        uint64_t nq  = read_file_gtt(wdir, "eng_nq.bin", NULL);
        uint64_t sc  = read_file_gtt(wdir, "eng_sc.bin", NULL);
        uint64_t lv  = read_file_gtt(wdir, "eng_lv.bin", NULL);
        uint64_t uo  = alloc_gtt(2 * 1536 * 4);
        uint64_t *p = (uint64_t *)(uintptr_t)ka;
        uint32_t *u = (uint32_t *)(uintptr_t)ka;

        p[0] = uo; p[1] = raw; p[2] = hns;
        u[16] = 2; u[17] = 0;
        run_disp(k_engram, 2 * 16 * 32, 32, 0, ka, "engram_deq");
        write_file(wdir, "eng_u.bin", uo, 2 * 1536 * 4);

        p[0] = h; p[1] = v; p[2] = ks; p[3] = gm; p[4] = nk; p[5] = nq; p[6] = sc; p[7] = lv;
        u[16] = 2; u[17] = 1;
        run_disp(k_engram, 2 * 256, 256, 64, ka, "engram_gate");
        write_file(wdir, "eng_h_after.bin", h, 2 * 4 * 3072 * 4);
    }

    /* 7. aux (m0 swiglu, m1 argmax, m2 transpose_f32_to_bf16, m3 eye) */
    {
        uint64_t g   = read_file_gtt(wdir, "aux_g.bin", NULL);
        uint64_t up  = read_file_gtt(wdir, "aux_u.bin", NULL);
        uint64_t lg  = read_file_gtt(wdir, "aux_lg.bin", NULL);
        uint64_t tr  = read_file_gtt(wdir, "aux_tr_in.bin", NULL);
        uint64_t so  = alloc_gtt(1536 * 4);
        uint64_t aid = alloc_gtt(16);
        uint64_t avl = alloc_gtt(16);
        uint64_t bo  = alloc_gtt(64 * 512 * 2);
        uint64_t eye = alloc_gtt(128 * 512 * 4);
        uint64_t *p = (uint64_t *)(uintptr_t)ka;
        uint32_t *u = (uint32_t *)(uintptr_t)ka;

        p[0] = so; p[1] = g; p[2] = up; u[6] = 1536; u[10] = 0;
        run_disp(k_aux, ((1536 / 4 + 255) / 256) * 256, 256, 0, ka, "aux_swiglu");
        write_file(wdir, "aux_sw_out.bin", so, 1536 * 4);

        p[0] = aid; p[1] = avl; p[2] = lg; u[6] = 120832; u[10] = 1;
        run_disp(k_aux, 256, 256, 64, ka, "aux_argmax");
        write_file(wdir, "aux_aid.bin", aid, 4);
        write_file(wdir, "aux_avl.bin", avl, 4);

        p[0] = bo; p[1] = tr; p[2] = 0; u[6] = 64; u[7] = 128; u[8] = 512; u[9] = 128; u[10] = 2;
        run_disp(k_aux, 64 * 64, 64, 0, ka, "aux_trans");
        write_file(wdir, "aux_bo.bin", bo, 64 * 512 * 2);

        p[0] = eye; u[6] = 128; u[7] = 512; u[8] = 128; u[10] = 3;
        run_disp(k_aux, ((128 * 512 + 255) / 256) * 256, 256, 0, ka, "aux_eye");
        write_file(wdir, "aux_eye.bin", eye, 128 * 512 * 4);
    }

    kfd_fini();
    printf("HY41_KERNELS_EXEC_OK\n");
    return 0;
}
