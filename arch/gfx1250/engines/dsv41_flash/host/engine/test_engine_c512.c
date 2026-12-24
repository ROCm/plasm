/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * Host fake-KFD checks for DSV41_GEMM_C512 (4 blobs) and DSV41_ENGRAM_BIGM (2 blobs):
 * refusal without gemm_plane / cluster runtime / PL_FUSE_EPI, missing/corrupted/swapped image
 * rejection for all 6 blobs, independent switch loading, and cluster packet validation. */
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
#define CHECK(c, ...) do { if (!(c)) { if (fails++ < 30) { printf("  FAIL " __VA_ARGS__); printf("\n"); } } } while (0)

static const char *const C512_NAMES[4] = {
    "k_dsv41_gemm_mxfp8_c512_m32n64_k256_c4x2.bin",
    "k_dsv41_gemm_mxfp8_c512_m64n128_k256_c4x2.bin",
    "k_dsv41_gemm_mxfp8_c512_m64n128_k256_c4x1.bin",
    "k_dsv41_gemm_mxfp8_c512_m128n128_k256_c4x2.bin",
};
static const char *const ENG_NAMES[2] = {
    "k_dsv41_gemm_mxfp8_bigm_m128n416f.bin",
    "k_dsv41_gemm_mxfp8_bigm_m256n416f.bin",
};
static const char *const WOB160_NAME = "k_dsv41_gemm_mxfp8_wob_m128n160_k256_c4x2.bin";
#ifndef FAKE_NO_CLUSTER
static const uint32_t C512_LDS[4] = {
    PL_GEMM_C512_LDS_32, PL_GEMM_C512_LDS_64, PL_GEMM_C512_LDS_64, PL_GEMM_C512_LDS_128,
};
static const uint32_t C512_CL[4] = {8u, 8u, 4u, 8u};
static const uint32_t ENG_LDS[2] = {PL_ENG_BIGM_LDS_128, PL_ENG_BIGM_LDS_256};
#endif

static uint8_t *slurp(const char *p, size_t *sz) {
    FILE *f = fopen(p, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    const long n = ftell(f);
    rewind(f);
    if (n <= 0) { fclose(f); return NULL; }
    uint8_t *b = malloc((size_t)n);
    if (!b || fread(b, 1, (size_t)n, f) != (size_t)n) { free(b); fclose(f); return NULL; }
    fclose(f);
    *sz = (size_t)n;
    return b;
}

static void write_file(const char *dir, const char *name, const void *buf, size_t sz) {
    char p[4096];
    snprintf(p, sizeof p, "%s/%s", dir, name);
    FILE *f = fopen(p, "wb");
    CHECK(f != NULL, "fopen %s", p);
    if (!f) return;
    CHECK(fwrite(buf, 1, sz, f) == sz, "fwrite %s", p);
    fclose(f);
}

static void write_hdr(const char *dir, const char *name, uint32_t lds, uint32_t karg) {
    uint8_t b[512] = {0};
    const int64_t entry = 256;
    const uint16_t kp = 0x0408;
    memcpy(b + 0, &lds, 4);
    memcpy(b + 8, &karg, 4);
    memcpy(b + 16, &entry, 8);
    memcpy(b + 56, &kp, 2);
    write_file(dir, name, b, sizeof b);
}

#ifndef FAKE_NO_CLUSTER
static void bind_all(Dsv41Engine *e) {
    static Dsv41WRef W[PL_LAYERS + 4][W_COUNT];
    static uint8_t dummy[1 << 16];
    const uint64_t d = (uint64_t)(uintptr_t)dummy;
    for (int L = 0; L < PL_LAYERS + 4; ++L)
        for (int k = 0; k < W_COUNT; ++k) W[L][k] = (Dsv41WRef){d, d + 64, d + 128, d + 192};
    for (int r = 0; r < e->n_rank; ++r) {
        Dsv41Bind *b = &e->bind[r];
        b->w = (const Dsv41WRef (*)[W_COUNT])W;
        b->ws_n32k4 = NULL;
        for (int L = 0; L < PL_LAYERS; ++L) {
            Dsv41Pool *p = &b->pool[L];
            p->swa_kv = p->swa_sc = p->comp_kv = p->comp_sc = p->prev_v = p->prev_g = d;
        }
        for (int c = 0; c < 3; ++c) b->csr[c].indptr_prefix = b->csr[c].indices_prefix = b->csr[c].indptr_extend = b->csr[c].indices_extend = d;
        for (int c = 0; c < 2; ++c) { b->csa2[c].emit = d; b->csa2[c].tail = d; }
        for (int i = 0; i < B_COUNT; ++i) if (!e->arena.size[i]) b->ext[i] = d;
    }
}
#endif

static int init_with(Dsv41Engine *e, uint32_t flags, char **dirs, const char **why) {
    return dsv41_engine_init(e, EN_RANKS, 1024u, flags, 4096, (const char *const *)dirs, 1, why);
}

static void refuse(const char *what, uint32_t flags, char **dirs, const char *want) {
    fflush(stdout);
    const pid_t p = fork();
    if (!p) {
        static Dsv41Engine e;
        const char *why = "accepted";
        const int r = init_with(&e, flags, dirs, &why);
        const int ok = r && strstr(why, want);
        printf("refused: %-32s (%s)%s\n", what, why, ok ? "" : " FAIL");
        fflush(stdout);
        _exit(ok ? 0 : 1);
    }
    int st = 1;
    waitpid(p, &st, 0);
    CHECK(WIFEXITED(st) && !WEXITSTATUS(st), "%s", what);
}

int main(int argc, char **argv) {
    if (argc < 3) return 2;
    const char *dir = argv[1];
    const uint32_t f_fused = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_MID_PREFILL;
#ifndef FAKE_NO_CLUSTER
    const char *why = "";
    const uint32_t f_noepi = PL_FUSE_ZERO | PL_FUSE_MOE | PL_MID_PREFILL;
    char *only_work[2] = {argv[1], NULL};
#endif

    uint8_t *real_c[4] = {0}, *real_e[2] = {0}, *real_w = NULL;
    size_t rsz_c[4] = {0}, rsz_e[2] = {0}, rsz_w = 0;
    for (int s = 0; s < 4; ++s) {
        for (int i = 2; i < argc && !real_c[s]; ++i) {
            char p[4096]; snprintf(p, sizeof p, "%s/%s", argv[i], C512_NAMES[s]);
            real_c[s] = slurp(p, &rsz_c[s]);
        }
        CHECK(real_c[s] != NULL, "missing real %s in BLOBS", C512_NAMES[s]);
    }
    for (int s = 0; s < 2; ++s) {
        for (int i = 2; i < argc && !real_e[s]; ++i) {
            char p[4096]; snprintf(p, sizeof p, "%s/%s", argv[i], ENG_NAMES[s]);
            real_e[s] = slurp(p, &rsz_e[s]);
        }
        CHECK(real_e[s] != NULL, "missing real %s in BLOBS", ENG_NAMES[s]);
    }
    for (int i = 2; i < argc && !real_w; ++i) {
        char p[4096]; snprintf(p, sizeof p, "%s/%s", argv[i], WOB160_NAME);
        real_w = slurp(p, &rsz_w);
    }
    CHECK(real_w != NULL, "missing real %s in BLOBS", WOB160_NAME);
    if (fails) return 1;

    /* Minimal valid stub headers for non-c512 plane/big2d blobs so only_work isolates our 6 blobs */
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m16x32_inreg.bin", dsv41_kernels[K_GEMM_M1].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m2_kw4_plane.bin", dsv41_kernels[K_GEMM_M2].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m4_kw4_plane.bin", dsv41_kernels[K_GEMM_M4].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m6_kw4_plane.bin", dsv41_kernels[K_GEMM_M6].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_big2d.bin", PL_GEMM_BIG2D_LDS, 216);

    /* Plane-off refusals */
    CHECK(!dsv41_kernels_use_gemm_c512_mask(127), "mask 127");
    refuse("c512 without gemm_plane", f_fused, argv + 1, "gemm_c512 requires gemm_plane");
    CHECK(!dsv41_kernels_use_gemm_c512_mask(0), "mask 0");
    dsv41_kernels_use_engram_bigm(1);
    refuse("engram_bigm without gemm_plane", f_fused, argv + 1, "engram_bigm requires gemm_plane");
    dsv41_kernels_use_engram_bigm(0);
    dsv41_kernels_use_wob_128x160(1);
    refuse("wob_128x160 without gemm_plane", f_fused, argv + 1, "wob_128x160 requires gemm_plane");
    dsv41_kernels_use_wob_128x160(0);
    dsv41_kernels_use_engram_bigm(1);

    dsv41_engine_use_gemm_plane(1);
    dsv41_kernels_use_gemm_m16_inreg(1); dsv41_engine_use_gemm_m16_inreg(1);
    dsv41_kernels_use_gemm_big2d(1); dsv41_engine_use_gemm_big2d(1);

#ifdef FAKE_NO_CLUSTER
    refuse("engram_bigm no cluster rt", f_fused, argv + 1, "engram_bigm requires a runtime with cluster packets");
    dsv41_kernels_use_engram_bigm(0);
    dsv41_kernels_use_wob_128x160(1);
    refuse("wob_128x160 no cluster rt", f_fused, argv + 1, "wob_128x160 requires a runtime with cluster packets");
    dsv41_kernels_use_wob_128x160(0);
    CHECK(!dsv41_kernels_use_gemm_c512_mask(127), "mask 127");
    refuse("c512 no cluster rt", f_fused, argv + 1, "gemm_c512 requires a runtime with cluster packets");
    for (int s = 0; s < 4; ++s) free(real_c[s]);
    for (int s = 0; s < 2; ++s) free(real_e[s]);
    free(real_w);
    printf("ENGINE_C512_OLDRT_%s (fails=%d)\n", fails ? "FAIL" : "OK", fails);
    return fails ? 1 : 0;
#else
    /* Missing Engram blob refusal */
    refuse("missing engram_bigm blob", f_fused, only_work, "missing k_dsv41_gemm_mxfp8_bigm_");
    for (int s = 0; s < 2; ++s) write_file(dir, ENG_NAMES[s], real_e[s], rsz_e[s]);

    /* Corrupt Engram blobs */
    write_hdr(dir, ENG_NAMES[0], ENG_LDS[0] + 4, 216);
    refuse("eng128 wrong LDS", f_fused, only_work, "blob header differs");
    write_file(dir, ENG_NAMES[0], real_e[0], rsz_e[0]);

    uint8_t *eflip = malloc(rsz_e[1]);
    memcpy(eflip, real_e[1], rsz_e[1]);
    eflip[512] ^= 1u;
    write_file(dir, ENG_NAMES[1], eflip, rsz_e[1]);
    free(eflip);
    refuse("eng256 1-bit flip", f_fused, only_work, "wrong engram bigm image");
    write_file(dir, ENG_NAMES[1], real_e[1], rsz_e[1]);

    /* Enable c512 too */
    CHECK(!dsv41_kernels_use_gemm_c512_mask(127), "mask 127");
    refuse("c512 fused bits without PL_FUSE_EPI", f_noepi, argv + 1, "PL_FUSE_EPI");
    CHECK(!dsv41_kernels_use_gemm_c512_mask(64), "mask 64");
    refuse("c512 bit64 without PL_FUSE_EPI", f_noepi, argv + 1, "PL_FUSE_EPI");
    CHECK(!dsv41_kernels_use_gemm_c512_mask(127), "mask 127");

    refuse("missing c512_0 blob", f_fused, only_work, "missing k_dsv41_gemm_mxfp8_c512_");
    for (int s = 0; s < 4; ++s) write_file(dir, C512_NAMES[s], real_c[s], rsz_c[s]);

    write_hdr(dir, C512_NAMES[0], C512_LDS[0] + 4, 216);
    refuse("c512_0 wrong LDS", f_fused, only_work, "blob header differs");
    write_file(dir, C512_NAMES[0], real_c[0], rsz_c[0]);

    write_file(dir, C512_NAMES[1], real_c[1], rsz_c[1] - 4);
    refuse("c512_1 truncated", f_fused, only_work, "wrong gemm c512 image");
    write_file(dir, C512_NAMES[1], real_c[1], rsz_c[1]);

    uint8_t *cflip = malloc(rsz_c[2]);
    memcpy(cflip, real_c[2], rsz_c[2]);
    cflip[512] ^= 1u;
    write_file(dir, C512_NAMES[2], cflip, rsz_c[2]);
    free(cflip);
    refuse("c512_2 1-bit flip", f_fused, only_work, "wrong gemm c512 image");
    write_file(dir, C512_NAMES[2], real_c[2], rsz_c[2]);

    /* Swap c512_1 and c512_2 (both LDS 211584, different blobs!) */
    write_file(dir, C512_NAMES[1], real_c[2], rsz_c[2]);
    refuse("c512_1 swapped with c512_2", f_fused, only_work, "wrong gemm c512 image");
    write_file(dir, C512_NAMES[1], real_c[1], rsz_c[1]);

    /* Enable wob_128x160 too: PL_FUSE_EPI, missing, wrong LDS, 1-bit flip */
    dsv41_kernels_use_wob_128x160(1);
    CHECK(!dsv41_kernels_use_gemm_c512_mask(0), "mask 0 for wob160 epi");
    refuse("wob160 without PL_FUSE_EPI", f_noepi, argv + 1, "wob_128x160 requires PL_FUSE_EPI");
    CHECK(!dsv41_kernels_use_gemm_c512_mask(127), "mask 127");
    refuse("missing wob160 blob", f_fused, only_work, "missing k_dsv41_gemm_mxfp8_wob_m128n160");
    write_hdr(dir, WOB160_NAME, PL_WOB_128X160_LDS + 4, 216);
    refuse("wob160 wrong LDS", f_fused, only_work, "blob header differs");
    uint8_t *wflip = malloc(rsz_w);
    memcpy(wflip, real_w, rsz_w);
    wflip[512] ^= 1u;
    write_file(dir, WOB160_NAME, wflip, rsz_w);
    free(wflip);
    refuse("wob160 1-bit flip", f_fused, only_work, "wrong wob_128x160 image");
    write_file(dir, WOB160_NAME, real_w, rsz_w);

    for (int s = 0; s < 4; ++s) free(real_c[s]);
    for (int s = 0; s < 2; ++s) free(real_e[s]);
    free(real_w);

    /* Full fake-kfd init + steps across M=96, 128, 256, 383, 384, 512, 513, 1024 */
    static Dsv41Engine e;
    CHECK(init_with(&e, f_fused, argv + 1, &why) == 0, "engine init (%s)", why);
    for (int s = 0; s < 4; ++s) {
        const int k = K_GEMM_C512_0 + s;
        for (int g = 0; g < e.n_gpu; ++g) CHECK(e.kern[k].code[g] != NULL, "c512_%d not loaded", s);
        CHECK(e.kern[k].lds == C512_LDS[s] && e.kern[k].karg == 216, "c512_%d hdr", s);
    }
    for (int s = 0; s < 2; ++s) {
        const int k = K_GEMM_ENG_128 + s;
        for (int g = 0; g < e.n_gpu; ++g) CHECK(e.kern[k].code[g] != NULL, "eng_%d not loaded", s);
        CHECK(e.kern[k].lds == ENG_LDS[s] && e.kern[k].karg == 216, "eng_%d hdr", s);
    }
    for (int g = 0; g < e.n_gpu; ++g) CHECK(e.kern[K_GEMM_WOB_128X160].code[g] != NULL, "wob160 not loaded");
    CHECK(e.kern[K_GEMM_WOB_128X160].lds == PL_WOB_128X160_LDS && e.kern[K_GEMM_WOB_128X160].karg == 216, "wob160 hdr");

    bind_all(&e);
    const uint32_t ms[] = {96u, 128u, 256u, 383u, 384u, 512u, 513u, 1024u};
    for (size_t mi = 0; mi < sizeof ms / sizeof *ms; ++mi) {
        const uint32_t M = ms[mi];
        const uint32_t c_before = fake_n;
        CHECK(dsv41_engine_step(&e, M, &why) == 0, "step M=%u (%s)", M, why);
        uint32_t sc[4] = {0, 0, 0, 0}, se[2] = {0, 0}, sw = 0;
        for (uint32_t i = c_before; i < fake_n; ++i) {
            const FakeEnq *fc = &fake_log[i];
            for (int s = 0; s < 4; ++s) {
                const int k = K_GEMM_C512_0 + s;
                if (fc->desc == e.kern[k].code[fc->gpu]) {
                    sc[s]++;
                    const uint32_t want_blk = PL_GEMM_C512_BLOCK | (C512_CL[s] << 16);
                    CHECK(fc->block_x == want_blk && fc->lds == C512_LDS[s] &&
                          (fc->grid_x % (PL_GEMM_C512_BLOCK * C512_CL[s])) == 0, "c512 pkt M=%u s=%d", M, s);
                }
            }
            for (int s = 0; s < 2; ++s) {
                const int k = K_GEMM_ENG_128 + s;
                if (fc->desc == e.kern[k].code[fc->gpu]) {
                    se[s]++;
                    const uint32_t mt = s == 0 ? 128u : 256u;
                    const uint32_t cl = 2u * ((M + mt - 1u) / mt);
                    const uint32_t want_blk = PL_ENG_BIGM_BLOCK | (cl << 16);
                    CHECK(fc->block_x == want_blk && fc->lds == ENG_LDS[s] &&
                          fc->grid_x == 31u * cl * PL_ENG_BIGM_BLOCK, "eng pkt M=%u s=%d", M, s);
                }
            }
            if (fc->desc == e.kern[K_GEMM_WOB_128X160].code[fc->gpu]) {
                sw++;
                const uint32_t want_blk = PL_WOB_128X160_BLOCK | (PL_WOB_128X160_CLUSTER << 16);
                CHECK(fc->block_x == want_blk && fc->lds == PL_WOB_128X160_LDS &&
                      fc->grid_x == PL_WOB_128X160_WGS(M) * PL_WOB_128X160_BLOCK, "wob160 pkt M=%u", M);
            }
        }
        const uint32_t nr = (uint32_t)e.n_rank;
        if (M == 96u) {
            CHECK(sc[0] == nr * 2u * PL_LAYERS && sc[1] == 0 && sc[2] == 0 && sc[3] == 0, "M=96 sc %u,%u,%u,%u", sc[0], sc[1], sc[2], sc[3]);
            CHECK(se[0] == 0 && se[1] == 0 && sw == 0, "M=96 se/sw");
        } else if (M == 128u) {
            CHECK(sc[0] == nr * 5u * PL_LAYERS && sc[1] == 0 && sc[2] == 0 && sc[3] == 0, "M=128 sc %u,%u,%u,%u", sc[0], sc[1], sc[2], sc[3]);
            CHECK(se[0] == 0 && se[1] == 0 && sw == 0, "M=128 se/sw");
        } else if (M == 256u) {
            CHECK(sc[0] == nr * 3u * PL_LAYERS && sc[1] == nr * 2u * PL_LAYERS && sc[2] == 0 && sc[3] == 0, "M=256 sc %u,%u,%u,%u", sc[0], sc[1], sc[2], sc[3]);
            CHECK(se[0] == 0 && se[1] == 0 && sw == 0, "M=256 se/sw");
        } else if (M <= 512u) {
            CHECK(sc[0] == nr * 3u * PL_LAYERS && sc[1] == 0 && sc[2] == 0 && sc[3] == nr * 2u * PL_LAYERS, "M=%u sc %u,%u,%u,%u", M, sc[0], sc[1], sc[2], sc[3]);
            CHECK(se[0] == (M >= 384u ? nr * 2u : 0u) && se[1] == 0 && sw == 0, "M=%u se/sw %u,%u,%u", M, se[0], se[1], sw);
        } else {
            /* M > 512: WQ_B stays on PR_big2d, WO_B uses wob_128x160 -> sc[1]=1 (WO_A), sc[2]=2 (WQKV_A, SH_GU), sc[3]=0, sw=1 (WO_B)! */
            CHECK(sc[0] == 0 && sc[1] == nr * PL_LAYERS && sc[2] == nr * 2u * PL_LAYERS && sc[3] == 0,
                  "M=%u sc %u,%u,%u,%u", M, sc[0], sc[1], sc[2], sc[3]);
            CHECK(se[0] == 0 && se[1] == nr * 2u && sw == nr * PL_LAYERS, "M=%u se/sw %u,%u,%u", M, se[0], se[1], sw);
        }
    }

    printf("ENGINE_C512_%s (fails=%d)\n", fails ? "FAIL" : "OK", fails);
    return fails ? 1 : 0;
#endif
}
