// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

/* DSV41_SEAM_TG4C on the CPU (fake kfd): blob loading and its error paths, the code each seam launch runs, and the Lamport
 * overlap pair rule: the same pairs as tg8 with the same mask, none without the wide bit or with a wrong cluster.
 * usage: test_engine_tg4c ok|missing|nopush BLOB_FILE BLOB_DIR... */
#include "dsv41_engine.c"
static Dsv41Engine e; static Dsv41Plan P8, P4;
static void base(void) { dsv41_kernels_use_seam_tg1(1); dsv41_kernels_use_seam_cluster(1); dsv41_kernels_use_seam_tg2(1); dsv41_kernels_use_seam_tg8(1, PL_SEAM_TG8_MIN_M, PL_SEAM_TG8_MAX_M); }
int main(int argc, char **argv) {
    if (argc < 4) return 2;
    const char *why = ""; int bad = 0;
    base(); dsv41_kernels_use_seam_tg4c(1); dsv41_engine_use_seam_push(strcmp(argv[1], "nopush") != 0);
    const int rc = dsv41_engine_init(&e, EN_RANKS, 96, PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE, 1u << 17, (const char *const *)argv + 3, 1, &why);
    if (strcmp(argv[1], "ok")) { printf("%s: rc %d (%s)\n", argv[1], rc, why); return !(rc && strstr(why, "tg4c")); }
    if (rc) { printf("init: %s\n", why); return 1; }
    size_t n = 0; uint8_t *b = slurp(argv[2], &n); const int ks[3] = {K_HC_SEAM, K_HC_POST, K_HC_MIX};
    for (int i = 0; i < 3; ++i) for (int g = 0; g < e.n_gpu; ++g) bad += !b || !e.kern_tg4c[ks[i]].code[g] || memcmp(e.kern_tg4c[ks[i]].code[g], b, n) || e.kern_tg4c[ks[i]].lds != PL_SEAM_TG4C_LDS || e.kern_tg4c[ks[i]].karg != 216;
    printf("blob on %d gpus, 3 kernels: %s\n", e.n_gpu, bad ? "FAIL" : "PASS");
    unsigned pairs = 0, seams = 0, rej = 0;
    for (uint32_t fl = 0; fl < 16; ++fl) for (uint32_t M = 1; M <= 96; ++M) {
        if (fl >= 8 && fl < 12) continue;
        dsv41_kernels_use_seam_tg4c(0); if (dsv41_plan_step(&P8, M, fl)) continue;
        static uint8_t old[16][PL_MAX_LAUNCH]; const uint32_t N = P8.n;
        for (unsigned m = 0; m < 16; ++m) for (uint32_t i = 1; i < N; ++i) old[m][i] = (uint8_t)en_lp_pair(&P8.l[i - 1], &P8.l[i], m);
        dsv41_kernels_use_seam_tg4c(1); if (dsv41_plan_step(&P4, M, fl) || P4.n != N) { ++bad; continue; }
        for (uint32_t i = 1; i < N; ++i) {
            Dsv41Launch q[2] = {P4.l[i - 1], P4.l[i]}; const int c4 = dsv41_launch_tg4c(&q[1]); seams += c4;
            if (c4 && ekern(&e, &q[1]) != &e.kern_tg4c[q[1].kernel]) ++bad;
            if (!c4 && ekern(&e, &q[1]) == &e.kern_tg4c[q[1].kernel]) ++bad;
            for (unsigned m = 0; m < 16; ++m) {
                const int now = en_lp_pair(&q[0], &q[1], m); if (now != old[m][i]) ++bad;
                if (!c4) continue;
                if (now && !(m & 8)) ++bad;
                if (!now) continue;
                ++pairs; Dsv41Launch t[2] = {q[0], q[1]};
                t[1].cluster = 0; rej += !en_lp_pair(&t[0], &t[1], m); t[1].cluster = 5; rej += !en_lp_pair(&t[0], &t[1], m);
                t[1] = q[1]; t[1].grid_wgs += 10; rej += !en_lp_pair(&t[0], &t[1], m); t[1] = q[1]; t[0].cluster = 10; rej += !en_lp_pair(&t[0], &t[1], m);
            }
        }
    }
    printf("seam launches %u, overlap pairs %u (= tg8), broken variants rejected %u of %u, errors %d\n", seams, pairs, rej, 4 * pairs, bad);
    const int ok = !bad && pairs > 100 && rej == 4 * pairs; printf(ok ? "ENGINE_TG4C_OK\n" : "ENGINE_TG4C_FAIL\n"); return !ok;
}
