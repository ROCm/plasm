// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

/* DSV41_SEAM_WIDE on the CPU (fake kfd): blob loading, its error paths, and the code each seam launch runs.
 * usage: test_engine_wide ok|missing|nopush BLOB_DIR... */
#include "dsv41_engine.c"
static Dsv41Engine e; static Dsv41Plan P;
int main(int argc, char **argv) {
    if (argc < 3) return 2;
    const char *why = ""; unsigned bad = 0, n8 = 0, n16 = 0, other = 0;
    dsv41_kernels_use_seam_tg1(1); dsv41_kernels_use_seam_cluster(1); dsv41_kernels_use_seam_tg2(1); dsv41_kernels_use_seam_tg16(1);
    dsv41_kernels_use_seam_tg8(1, PL_SEAM_TG8_MIN_M, PL_SEAM_TG8_MAX_M); dsv41_kernels_use_seam_wide(1);
    dsv41_engine_use_seam_push(strcmp(argv[1], "nopush") != 0);
    const int rc = dsv41_engine_init(&e, EN_RANKS, 96, PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE, 1u << 17, (const char *const *)argv + 2, 1, &why);
    if (strcmp(argv[1], "ok")) { const int good = rc && strstr(why, "seam wide"); printf("%s: rc %d (%s) %s\n", argv[1], rc, why, good ? "PASS" : "FAIL"); return !good; }
    if (rc) { printf("init: %s\n", why); return 1; }
    for (int g = 0; g < e.n_gpu; ++g) bad += !e.kern_tg8w.code[g] || !e.kern_tg16w.code[g];
    bad += e.kern_tg8w.lds != PL_SEAM_TG8_LDS || e.kern_tg16w.lds != PL_SEAM_TG16_LDS || e.kern_tg8w.karg != 216 || e.kern_tg16w.karg != 216;
    for (uint32_t M = 1; M <= PL_MAX_M_BIG; M += M < 260 ? 1 : 37) {
        if (dsv41_plan_step(&P, M, PL_FUSE_ZERO | PL_FUSE_EPI | (M > PL_MAX_M ? PL_MID_PREFILL : PL_FUSE_MOE))) continue;
        for (uint32_t i = 0; i < P.n; ++i) {
            const Dsv41Launch *l = &P.l[i]; const Dsv41EngineKernel *k = ekern(&e, l);
            const int w = l->kernel == K_HC_SEAM && l->wt != W_FINAL && M > 64;
            const Dsv41EngineKernel *want = !w ? 0 : M <= PL_SEAM_TG8_MAX_M ? &e.kern_tg8w : &e.kern_tg16w;
            if (w ? k != want : (k == &e.kern_tg8w || k == &e.kern_tg16w)) ++bad;
            n8 += k == &e.kern_tg8w; n16 += k == &e.kern_tg16w; other += !w;
        }
    }
    const int ok = !bad && n8 > 1000 && n16 > 100;
    printf("tg8w %u, tg16w %u, other launches %u, errors %u\n%s\n", n8, n16, other, bad, ok ? "ENGINE_WIDE_OK" : "ENGINE_WIDE_FAIL"); return !ok;
}
