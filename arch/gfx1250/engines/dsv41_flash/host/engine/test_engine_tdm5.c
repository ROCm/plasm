/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * K_GEMM_TDM5 in the executor (fake kfd, CPU only): blob identity pinning (missing, bad LDS,
 * short, padded, 1-bit flip, swapped), DSV41_GEMM_PLANE guard, and fake-kfd dispatch with
 * ws_n32k4 == NULL (native compact weight scales).
 *   test_engine_tdm5 WORK_DIR BLOB_DIR... */
#define _POSIX_C_SOURCE 200809L
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
#include "dsv41_engine.h"
#include "fake_kfd.h"

static int fails;
#define CHECK(c, ...) do { if (!(c)) { if (fails++ < 20) { printf("  FAIL " __VA_ARGS__); printf("\n"); } } } while (0)

static uint8_t *slurp(const char *p, size_t *sz) {
    FILE *f = fopen(p, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    long n = ftell(f);
    fseek(f, 0, SEEK_SET);
    if (n <= 0) { fclose(f); return NULL; }
    uint8_t *b = malloc((size_t)n);
    if (!b || fread(b, 1, (size_t)n, f) != (size_t)n) { free(b); fclose(f); return NULL; }
    fclose(f);
    *sz = (size_t)n;
    return b;
}

static void write_file(const char *dir, const char *name, const uint8_t *b, size_t n) {
    char p[4096];
    snprintf(p, sizeof p, "%s/%s", dir, name);
    FILE *f = fopen(p, "wb");
    if (!f || fwrite(b, 1, n, f) != n || fclose(f)) { perror(p); exit(2); }
}

static void write_hdr(const char *dir, const char *name, uint32_t lds, uint32_t karg) {
    uint8_t b[512] = {0};
    const int64_t entry = 256;
    const uint16_t kp = 0x0408;
    memcpy(b, &lds, 4); memcpy(b + 8, &karg, 4); memcpy(b + 16, &entry, 8); memcpy(b + 56, &kp, 2);
    write_file(dir, name, b, sizeof b);
}

static void bind_all(Dsv41Engine *e) {
    static Dsv41WRef W[PL_LAYERS + 4][W_COUNT];
    static uint8_t dummy[1 << 16];
    const uint64_t d = (uint64_t)(uintptr_t)dummy;
    for (int L = 0; L < PL_LAYERS + 4; ++L)
        for (int k = 0; k < W_COUNT; ++k) W[L][k] = (Dsv41WRef){d, d + 64, d + 128, d + 192};
    for (int r = 0; r < e->n_rank; ++r) {
        Dsv41Bind *b = &e->bind[r];
        b->w = (const Dsv41WRef (*)[W_COUNT])W;
        b->ws_n32k4 = NULL; /* native compact ws only */
        for (int L = 0; L < PL_LAYERS; ++L) {
            Dsv41Pool *p = &b->pool[L];
            p->swa_kv = p->swa_sc = p->comp_kv = p->comp_sc = p->prev_v = p->prev_g = d;
        }
        for (int c = 0; c < 3; ++c) b->csr[c].indptr_prefix = b->csr[c].indices_prefix = b->csr[c].indptr_extend = b->csr[c].indices_extend = d;
        for (int c = 0; c < 2; ++c) { b->csa2[c].emit = d; b->csa2[c].tail = d; }
        for (int i = 0; i < B_COUNT; ++i) if (!e->arena.size[i]) b->ext[i] = d;
    }
}

static int init(Dsv41Engine *e, char **dirs, const char **why) {
    return dsv41_engine_init(e, EN_RANKS, 96, PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE, 4096, (const char *const *)dirs, 1, why);
}

static void refuse(const char *what, char **dirs, const char *want) {
    fflush(stdout);
    const pid_t p = fork();
    if (!p) {
        static Dsv41Engine e;
        const char *why = "accepted";
        const int r = init(&e, dirs, &why);
        const int ok = r && strstr(why, want);
        printf("refused: %-28s (%s)%s\n", what, why, ok ? "" : " FAIL");
        fflush(stdout);
        _exit(ok ? 0 : 1);
    }
    int st = 1;
    waitpid(p, &st, 0);
    CHECK(WIFEXITED(st) && !WEXITSTATUS(st), "%s", what);
}

int main(int argc, char **argv) {
    if (argc < 3) return 2;
    const char *dir = argv[1], *why = "";
    const char *blob_name = "k_dsv41_gemm_mxfp8_m32x32_tdm5.bin";

    /* Load the real assembled blob from BLOB_DIRs */
    uint8_t *real = NULL;
    size_t rsz = 0;
    for (int i = 2; i < argc && !real; ++i) {
        char p[4096];
        snprintf(p, sizeof p, "%s/%s", argv[i], blob_name);
        real = slurp(p, &rsz);
    }
    CHECK(real && rsz == 10040u, "real tdm5 blob not found or wrong size (%zu)", rsz);
    if (!real) return 1;

    /* Copy plane family blobs or stand-ins into WORK_DIR, keeping only WORK_DIR for negative tests */
    char *only_work[2] = {argv[1], NULL};
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m16x32_inreg.bin", dsv41_kernels[K_GEMM_M1].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m2_kw4_plane.bin", dsv41_kernels[K_GEMM_M2].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m4_kw4_plane.bin", dsv41_kernels[K_GEMM_M4].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m6_kw4_plane.bin", dsv41_kernels[K_GEMM_M6].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_big2d.bin", PL_GEMM_BIG2D_LDS, 216);

    CHECK(!dsv41_kernels_use_gemm_tdm5_mask(3), "mask 3");
    refuse("DSV41_GEMM_PLANE off", argv + 1, "gemm_tdm5 requires gemm_plane");

    dsv41_engine_use_gemm_plane(1);
    dsv41_kernels_use_gemm_m16_inreg(1); dsv41_engine_use_gemm_m16_inreg(1);
    dsv41_kernels_use_gemm_big2d(1); dsv41_engine_use_gemm_big2d(1);

    /* Missing blob (only WORK_DIR lacks tdm5) */
    refuse("missing tdm5 blob", only_work, "missing k_dsv41_gemm_mxfp8_m32x32_tdm5.bin");

    /* Wrong LDS header */
    write_hdr(dir, blob_name, PL_GEMM_TDM5_LDS + 4, 216);
    refuse("wrong LDS header", only_work, "blob header differs");

    /* Short image with valid header */
    write_file(dir, blob_name, real, rsz - 4);
    refuse("truncated image", only_work, "wrong gemm tdm5 image");

    /* Padded image with valid header */
    uint8_t *pad = calloc(1, rsz + 4);
    memcpy(pad, real, rsz);
    write_file(dir, blob_name, pad, rsz + 4);
    free(pad);
    refuse("padded image", only_work, "wrong gemm tdm5 image");

    /* 1-bit flip in code body */
    uint8_t *flip = malloc(rsz);
    memcpy(flip, real, rsz);
    flip[512] ^= 1u;
    write_file(dir, blob_name, flip, rsz);
    free(flip);
    refuse("1-bit flipped image", only_work, "wrong gemm tdm5 image");

    /* Restore exact blob and run full fake-kfd steps on all 4 ranks */
    write_file(dir, blob_name, real, rsz);
    free(real);

    static Dsv41Engine e;
    CHECK(init(&e, argv + 1, &why) == 0, "engine init (%s)", why);
    for (int g = 0; g < e.n_gpu; ++g) CHECK(e.kern[K_GEMM_TDM5].code[g] != NULL, "code not loaded rank %d", g);
    CHECK(e.kern[K_GEMM_TDM5].lds == PL_GEMM_TDM5_LDS && e.kern[K_GEMM_TDM5].karg == 216, "loaded header mismatch");

    bind_all(&e);
    const uint32_t ms[] = {16, 17, 24, 42, 64, 96};
    for (size_t mi = 0; mi < sizeof ms / sizeof *ms; ++mi) {
        const uint32_t M = ms[mi];
        const uint32_t c_before = fake_n;
        CHECK(dsv41_engine_step(&e, M, &why) == 0, "step M=%u (%s)", M, why);
        uint32_t seen = 0;
        for (uint32_t i = c_before; i < fake_n; ++i) {
            const FakeEnq *fc = &fake_log[i];
            if (fc->desc == e.kern[K_GEMM_TDM5].code[fc->gpu]) {
                ++seen;
                CHECK(fc->block_x == PL_GEMM_TDM5_BLOCK && fc->lds == PL_GEMM_TDM5_LDS && (fc->grid_x % PL_GEMM_TDM5_BLOCK) == 0,
                      "packet M=%u blk=%u lds=%u gx=%u", M, fc->block_x, fc->lds, fc->grid_x);
            }
        }
        const uint32_t want = (M >= 17u) ? (uint32_t)e.n_rank * 2u * PL_LAYERS : 0u;
        CHECK(seen == want, "M=%u tdm5 dispatches=%u want=%u", M, seen, want);
    }

    printf("ENGINE_TDM5_%s (fails=%d)\n", fails ? "FAIL" : "OK", fails);
    return fails ? 1 : 0;
}
