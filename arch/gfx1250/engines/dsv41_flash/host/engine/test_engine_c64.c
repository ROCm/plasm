// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

/* Fake-KFD checks for DSV41_C64: start is refused without gemm_plane, without cluster packets and with a missing,
 * changed or swapped image; steps dispatch the pinned images with their block, cluster and LDS. */
#define _POSIX_C_SOURCE 200809L
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
#include "dsv41_engine.h"
#include "fake_kfd.h"

enum { N_GEMM = K_GEMM_C64_END - K_GEMM_C64_0, N_ALL = N_GEMM + PL_C64_BLOBS };
static const uint32_t FLAGS = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_MID_PREFILL;
static int fails;
#define CHECK(c, ...) do { if (!(c)) { if (fails++ < 30) { printf("  FAIL " __VA_ARGS__); printf("\n"); } } } while (0)

static int start(Dsv41Engine *e, char **dirs, const char **why) {
    return dsv41_engine_init(e, EN_RANKS, PL_MAX_M_BIG, FLAGS, 4096, (const char *const *)dirs, 1, why);
}
static void refuse(const char *what, char **dirs, const char *want) {
    fflush(stdout);
    const pid_t p = fork();
    if (!p) {
        static Dsv41Engine e;
        const char *why = "accepted";
        const int bad = !start(&e, dirs, &why) || !strstr(why, want);
        if (bad) printf("  FAIL %s: want \"%s\", got \"%s\"\n", what, want, why);
        fflush(stdout);
        _exit(bad);
    }
    int st = 1;
    waitpid(p, &st, 0);
    CHECK(WIFEXITED(st) && !WEXITSTATUS(st), "%s", what);
}

#ifndef FAKE_NO_CLUSTER
static const char *name_of(int i) { return i < N_GEMM ? dsv41_kernels[K_GEMM_C64_0 + i].blob : dsv41_c64_blobs[i - N_GEMM].blob; }

static size_t slurp(char **dirs, const char *name, uint8_t *b, size_t cap) {
    size_t n = 0;
    for (int d = 0; dirs[d] && !n; ++d) {
        char p[4096];
        snprintf(p, sizeof p, "%s/%s", dirs[d], name);
        FILE *f = fopen(p, "rb");
        if (f) { n = fread(b, 1, cap, f); fclose(f); }
    }
    return n;
}
static void store(const char *dir, const char *name, const uint8_t *b, size_t n) {
    char p[4096];
    snprintf(p, sizeof p, "%s/%s", dir, name);
    FILE *f = fopen(p, "wb");
    CHECK(f && fwrite(b, 1, n, f) == n, "write %s", p);
    if (f) fclose(f);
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
        for (int L = 0; L < PL_LAYERS; ++L) b->pool[L] = (Dsv41Pool){d, d, d, d, d, d};
        for (int c = 0; c < 3; ++c) b->csr[c].indptr_prefix = b->csr[c].indices_prefix = b->csr[c].indptr_extend = b->csr[c].indices_extend = d;
        for (int c = 0; c < 2; ++c) b->csa2[c].emit = b->csa2[c].tail = d;
        for (int i = 0; i < B_COUNT; ++i) if (!e->arena.size[i]) b->ext[i] = d;
    }
}
#endif

int main(int argc, char **argv) {
    if (argc < 3) return 2;
    dsv41_kernels_use_c64(1);
    refuse("no gemm_plane", argv + 1, "DSV41_C64 requires gemm_plane");
    dsv41_engine_use_gemm_plane(1);
    dsv41_kernels_use_gemm_m16_inreg(1); dsv41_engine_use_gemm_m16_inreg(1);
    dsv41_kernels_use_gemm_big2d(1); dsv41_engine_use_gemm_big2d(1);
#ifdef FAKE_NO_CLUSTER
    refuse("runtime without cluster packets", argv + 1, "DSV41_C64 requires a runtime with cluster packets");
#else
    static uint8_t img[N_ALL][1 << 16];
    static size_t size[N_ALL];
    for (int i = 0; i < N_ALL; ++i) CHECK((size[i] = slurp(argv + 2, name_of(i), img[i], sizeof img[i])) > 260, "read %s", name_of(i));
    if (fails) return 1;
    /* argv[1] comes first in the search path: an image there hides the real one */
    for (int i = 0; i < N_ALL; ++i) {
        char p[4096];
        snprintf(p, sizeof p, "%s/%s", argv[1], name_of(i));
        img[i][size[i] - 8] ^= 1; store(argv[1], name_of(i), img[i], size[i]); img[i][size[i] - 8] ^= 1;
        refuse(name_of(i), argv + 1, name_of(i));
        store(argv[1], name_of(i), img[i], size[i] - 4);
        refuse(name_of(i), argv + 1, name_of(i));
        const int o = (i + 1) % N_ALL;
        store(argv[1], name_of(i), img[o], size[o]);
        refuse(name_of(i), argv + 1, "wrong image");
        unlink(p);
    }
    char *none[] = {argv[1], NULL};
    static const int plane[] = {K_GEMM_M1, K_GEMM_M2, K_GEMM_M4, K_GEMM_M6};
    static const char *const plane_name[] = {"k_dsv41_gemm_mxfp8_m16x32_inreg.bin", "k_dsv41_gemm_mxfp8_m2_kw4_plane.bin",
        "k_dsv41_gemm_mxfp8_m4_kw4_plane.bin", "k_dsv41_gemm_mxfp8_m6_kw4_plane.bin", "k_dsv41_gemm_mxfp8_big2d.bin"};
    for (int i = 0; i < 5; ++i) {   /* the images a start needs apart from the switch */
        static uint8_t b[1 << 16];
        const size_t n = slurp(argv + 2, plane_name[i], b, sizeof b);
        CHECK(n && (i == 4 || !memcmp(b, &dsv41_kernels[plane[i]].lds, 4)), "read %s", plane_name[i]);
        store(argv[1], plane_name[i], b, n);
    }
    for (int i = 0; i < N_ALL; ++i) {
        char want[300];
        snprintf(want, sizeof want, "missing %s (DSV41_C64)", name_of(i));
        refuse(name_of(i), none, want);
        store(argv[1], name_of(i), img[i], size[i]);
    }

    dsv41_engine_use_gu_tile(1); dsv41_engine_use_dn_tile(1);
    dsv41_kernels_use_gu_big(1); dsv41_kernels_use_dn_big(1);
    static Dsv41Engine e;
    const char *why = "";
    CHECK(!start(&e, argv + 1, &why), "engine init: %s", why);
    if (fails) return 1;
    bind_all(&e);
    static const uint32_t ms[] = {96, 97, 192, 256, 257, 384, 385, 512, 1024};
    for (size_t mi = 0; mi < sizeof ms / sizeof *ms; ++mi) {
        const uint32_t M = ms[mi], from = fake_n;
        CHECK(!dsv41_engine_step(&e, M, &why), "step M=%u: %s", M, why);
        uint32_t want[N_ALL] = {0}, got[N_ALL] = {0};
        for (uint32_t i = 0; i < e.plan[0].n; ++i) {
            const Dsv41Launch *l = &e.plan[0].l[i];
            const int v = dsv41_kernel_is_c64_gemm(l->kernel) ? l->kernel - K_GEMM_C64_0 : dsv41_launch_c64(l) >= 0 ? N_GEMM + dsv41_launch_c64(l) : -1;
            if (v >= 0 && e.grid[0][i]) want[v] += (uint32_t)e.n_rank;
        }
        for (uint32_t i = from; i < fake_n; ++i) {
            const FakeEnq *q = &fake_log[i];
            for (int v = 0; v < N_ALL; ++v) {
                if (q->desc != (v < N_GEMM ? e.kern[K_GEMM_C64_0 + v].code : e.c64[v - N_GEMM].code)[q->gpu]) continue;
                const uint32_t block = v < N_GEMM ? 128u : dsv41_c64_blobs[v - N_GEMM].block, cl = q->block_x >> 16;
                CHECK((q->block_x & 0xFFFFu) == block && q->grid_x % (block * (cl ? cl : 1)) == 0, "M=%u %s block %x grid %u", M, name_of(v), q->block_x, q->grid_x);
                CHECK(q->lds == (v < N_GEMM ? dsv41_kernels[K_GEMM_C64_0 + v].lds : dsv41_c64_blobs[v - N_GEMM].lds), "M=%u %s LDS %u", M, name_of(v), q->lds);
                got[v]++;
            }
        }
        uint32_t n = 0;
        for (int v = 0; v < N_ALL; ++v) { CHECK(got[v] == want[v], "M=%u %s: %u packets, planned %u", M, name_of(v), got[v], want[v]); n += got[v]; }
        CHECK(n >= (M > PL_MAX_M && M <= PL_C64_MAX_M ? 10u : 1u) * 4u * PL_LAYERS / 2u, "M=%u: only %u packets", M, n);
        printf("M=%u: %u packets of the switch\n", M, n);
    }
    e.overlap = 1;
    CHECK(dsv41_engine_step(&e, 192, &why) && strstr(why, "overlap mode must be off"), "overlap mode: %s", why);
#endif
    printf("ENGINE_C64_%s (fails=%d)\n", fails ? "FAIL" : "OK", fails);
    return fails ? 1 : 0;
}
