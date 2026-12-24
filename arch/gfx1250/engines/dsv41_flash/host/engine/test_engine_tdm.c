/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * K_GEMM_TDM in the executor (fake kfd, nothing runs on a GPU): real WQ_B and WO_B and stand-ins for the other blobs in WORK_DIR,
 * then load rules, packets (cluster field included) and refusals.
 *   test_engine_tdm WORK_DIR BLOB_DIR... */
#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
#include "dsv41_engine.h"
#include "dsv41_ws_n32k4.h"
#include "fake_kfd.h"
#include "dsv41_kargs_abi.h"

static int fails;
#define CHECK(c, ...) do { if (!(c)) { if (fails++ < 20) { printf("  FAIL " __VA_ARGS__); printf("\n"); } } } while (0)

static void blob_path(char *p, size_t n, const char *dir, int row) { snprintf(p, n, "%s/%s", dir, dsv41_gemm_tdm[row].blob); }
static void write_named(const char *dir, const char *name, uint32_t lds, uint32_t karg) {
    uint8_t b[512] = {0};
    const int64_t entry = 256;
    const uint16_t kp = 0x0408;
    memcpy(b, &lds, 4); memcpy(b + 8, &karg, 4); memcpy(b + 16, &entry, 8); memcpy(b + 56, &kp, 2);
    char p[4096];
    snprintf(p, sizeof p, "%s/%s", dir, name);
    FILE *f = fopen(p, "wb");
    if (!f || fwrite(b, 1, sizeof b, f) != sizeof b || fclose(f)) { perror(p); exit(2); }
}
static void write_blob(const char *dir, int row, uint32_t lds, uint32_t karg) { write_named(dir, dsv41_gemm_tdm[row].blob, lds, karg); }

/* Copy a real build to the private test directory. A one-bit change keeps the entire header. */
static void install_image(const char *dst, const char *name, int flip) {
    uint8_t image[16384];
    char src[4096];
    snprintf(src, sizeof src, "../gemm_build/%s", name);
    FILE *f = fopen(src, "rb");
    if (!f) { perror(src); exit(2); }
    size_t n = fread(image, 1, sizeof image, f);
    if (n <= 256 || !feof(f) || ferror(f) || fclose(f)) exit(2);
    if (flip) image[256] ^= 1;
    f = fopen(dst, "wb");
    if (!f || fwrite(image, 1, n, f) != n || fclose(f)) { perror(dst); exit(2); }
}

static uint64_t ES[EN_RANKS][PL_LAYERS + 4][4];
static void bind_all(Dsv41Engine *e, int with_scales) {
    static Dsv41WRef W[PL_LAYERS + 4][W_COUNT];
    static uint8_t dummy[1 << 16];
    const uint64_t d = (uint64_t)(uintptr_t)dummy;
    for (int L = 0; L < PL_LAYERS + 4; ++L) {
        for (int k = 0; k < W_COUNT; ++k) W[L][k] = (Dsv41WRef){d, d + 64, d + 128, d + 192};
        for (int r = 0; r < EN_RANKS; ++r)
            for (int s = 0; s < 4; ++s) ES[r][L][s] = d + 1024 + 64 * ((r * (PL_LAYERS + 4) + L) * 4 + s);
    }
    for (int r = 0; r < e->n_rank; ++r) {
        Dsv41Bind *b = &e->bind[r];
        b->w = (const Dsv41WRef (*)[W_COUNT])W;
        b->ws_n32k4 = with_scales ? (const uint64_t (*)[4])ES[r] : NULL;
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
/* engine init must fail and name the reason (each in its own process: init is once per process) */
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
    char p[4096];
    int rows = 0;
    for (int i = 0; i < PL_TDM_ROWS; ++i) if (dsv41_gemm_tdm[i].wt) { write_blob(dir, i, dsv41_gemm_tdm[i].lds, 216); ++rows; }
    CHECK(!dsv41_kernels_use_gemm_tdm_mask(WS_N32K4_MASK), "mask");
    refuse("DSV41_GEMM_PLANE off", argv + 1, "gemm_tdm requires gemm_plane");
    /* the plane family needs its own builds: stand-ins too, so the test does not depend on them */
    dsv41_engine_use_gemm_plane(1);
    dsv41_kernels_use_gemm_m16_inreg(1); dsv41_engine_use_gemm_m16_inreg(1);
    dsv41_kernels_use_gemm_big2d(1); dsv41_engine_use_gemm_big2d(1);
    write_named(dir, "k_dsv41_gemm_mxfp8_m16x32_inreg.bin", dsv41_kernels[K_GEMM_M1].lds, 216);
    write_named(dir, "k_dsv41_gemm_mxfp8_m2_kw4_plane.bin", dsv41_kernels[K_GEMM_M2].lds, 216);
    write_named(dir, "k_dsv41_gemm_mxfp8_m4_kw4_plane.bin", dsv41_kernels[K_GEMM_M4].lds, 216);
    write_named(dir, "k_dsv41_gemm_mxfp8_m6_kw4_plane.bin", dsv41_kernels[K_GEMM_M6].lds, 216);
    write_named(dir, "k_dsv41_gemm_mxfp8_big2d.bin", PL_GEMM_BIG2D_LDS, 216);
    for (int i = 0; i < PL_TDM_ROWS; ++i) {
        if (!dsv41_gemm_tdm[i].wt) continue;
        blob_path(p, sizeof p, dir, i);
        remove(p);
        /* Restrict the search so an installed image cannot mask the absent test file. */
        char *only[] = {argv[1], NULL};
        refuse("missing blob", only, dsv41_gemm_tdm[i].blob);
        write_blob(dir, i, dsv41_gemm_tdm[i].lds + 4, 216);
        refuse("LDS differs from the table", argv + 1, "blob header differs");
        write_blob(dir, i, dsv41_gemm_tdm[i].lds, 224);
        refuse("kernarg size differs", argv + 1, "blob header differs");
        write_blob(dir, i, dsv41_gemm_tdm[i].lds, 216);
        if (dsv41_gemm_tdm[i].wt == W_WQ_B) {
            refuse("WQ_B header only", only, "wrong WQ_B TDM image");
            install_image(p, dsv41_gemm_tdm[i].blob, 1);
            refuse("WQ_B one-bit mutation", only, "wrong WQ_B TDM image");
            install_image(p, dsv41_gemm_tdm[i].blob, 0);
        } else if (dsv41_gemm_tdm[i].wt == W_WO_B) {
            refuse("WO_B header only", only, "wrong WO_B TDM image");
            install_image(p, dsv41_gemm_tdm[i].blob, 1);
            refuse("WO_B one-bit mutation", only, "wrong WO_B TDM image");
            install_image(p, dsv41_gemm_tdm[i].blob, 0);
        }
    }
    static Dsv41Engine e;
    if (init(&e, argv + 1, &why)) { printf("init failed: %s\nENGINE_TDM_FAIL\n", why); return 1; }
    int have = 0;
    for (int i = 0; i < PL_TDM_ROWS; ++i) have += e.kern[K_GEMM_TDM0 + i].code[0] != NULL;
    CHECK(have == rows, "%d of %d table blobs loaded", have, rows);
    bind_all(&e, 0);
    why = "";
    CHECK(dsv41_engine_step(&e, 96, &why) && strstr(why, "without n32k4 weight scales"), "step without scales: %s", why);
    printf("refused: %-28s (%s)\n", "step without n32k4 scales", why);
    bind_all(&e, 1);
    static const uint32_t Ms[] = {6, 16, 17, 24, 32, 33, 42, 64, 65, 95, 96};
    for (unsigned m = 0; m < sizeof Ms / sizeof Ms[0]; ++m) {
        fake_n = 0;
        const uint32_t before = fake_n;
        why = "";
        if (dsv41_engine_step(&e, Ms[m], &why)) { CHECK(0, "step M=%u: %s", Ms[m], why); continue; }
        uint32_t sel = 0, pk = 0;
        for (uint32_t i = 0; i < e.plan[0].n; ++i) {
            const Dsv41Launch *l = &e.plan[0].l[i];
            if (!dsv41_kernel_is_tdm(l->kernel)) continue;
            ++sel;
            const Dsv41GemmTdm *t = &dsv41_gemm_tdm[l->kernel - K_GEMM_TDM0];
            const uint32_t blk = t->block | (t->cluster > 1 ? (uint32_t)t->cluster << 16 : 0);
            for (int r = 0; r < e.n_rank; ++r)
                for (uint32_t q = before; q < fake_n; ++q)
                    if (fake_log[q].karg == e.kargs[r] + e.off[r][i]) {
                        ++pk;
                        if (l->wt == W_WO_B) {
                            GemmKargs a;
                            memcpy(&a, fake_log[q].karg, sizeof a);
                            CHECK(Ms[m] >= 17 && Ms[m] <= 64 && blk == 128 && t->lds == 204800 && !t->lamport_overlap &&
                                  fake_log[q].grid_x == (Ms[m] <= 32 ? 10240u : 20480u), "WO_B plain packet");
                            CHECK(a.M == (int)Ms[m] && a.N == 5120 && a.Kp == 2048 && a.groups == 1 &&
                                  a.ldx == 2048 && a.kslices == 1 && a.xs_g == 64 && a.ws_g == 327680 &&
                                  (uintptr_t)a.ws == ES[r][l->wl][3], "WO_B TDM scales");
                            CHECK(a.epi.mode == EPI_PUSH && a.epi.zero_after && !a.epi.add2 &&
                                  a.epi.n_dst == 4 && a.epi.dst_ld == 5120, "WO_B push");
                            for (int d = 0; d < 4; ++d) {
                                uint64_t dst = e.bind[r].arena_va[d] + e.arena.off[B_INBOX0 + l->lamport_slot] +
                                               (uint64_t)r * dsv41_inbox_sub(&e.arena);
                                CHECK(!(dst & 15) && (uintptr_t)a.epi.dst[d] == dst, "WO_B inbox rank %d to %d", r, d);
                            }
                        }
                        if (l->wt == W_WQ_B) {
                            GemmKargs a;
                            memcpy(&a, fake_log[q].karg, sizeof a);
                            CHECK(blk == (64u | (4u << 16)) && t->lds == 274416 &&
                                  fake_log[q].grid_x == (Ms[m] <= 64 ? 8192u : 16384u), "WQ_B cluster packet");
                            CHECK(a.M == (int)Ms[m] && a.N == 8192 && a.Kp == 1280 && a.groups == 1 &&
                                  a.ldx == 1280 && a.kslices == 1 && a.xs_g == 40 && a.ws_g == 327680 &&
                                  (uintptr_t)a.ws == ES[r][l->wl][1], "WQ_B TDM scales");
                            CHECK(a.epi.mode == EPI_QROPE && a.epi.zero_after && a.epi.q_ld == 8192 && a.epi.qs_ld == 256 &&
                                  a.epi.q && a.epi.qs && a.epi.rot && a.epi.pos, "WQ_B QRoPE");
                        }
                        CHECK(fake_log[q].desc == e.kern[l->kernel].code[dsv41_engine_gpu(&e, r)] && fake_log[q].block_x == blk && fake_log[q].lds == t->lds &&
                              fake_log[q].grid_x == l->grid_wgs * t->block, "M=%u launch %u rank %d packet", Ms[m], i, r);
                    }
        }
        CHECK(sel == (Ms[m] < 17 ? 0u : Ms[m] <= 64 ? 160u : 120u) && pk == sel * EN_RANKS, "M=%u: %u selected launches, %u packets", Ms[m], sel, pk);
        printf("step M=%-3u %u table launches per rank, %u packets checked\n", Ms[m], sel, pk);
    }
    printf(fails ? "ENGINE_TDM_FAIL (%d)\n" : "ENGINE_TDM_OK\n", fails);
    return fails != 0;
}
