/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
/* 1-GPU loopback A/B stamp runner for TP8 gate+p2z target (+ STOP draft).
 * Compares unstamped control vs stamped build on the same GPU (interleaved rounds),
 * checks exact output equality (outh + tokens + verdict + anc + isel + draft mids),
 * reports whether stamp overhead <= 3.0%, and dumps raw per-CTA clock records (C1StampRec)
 * to <out>/stamps_1gpu.bin for stamp/analyze_stamps.py.
 *
 * Requires explicit --run-1gpu (refuses without it with rc=64); supports CPU-only
 * --check-only and --dry (synthetic round-trip test writing a valid C1StampRec file).
 */
#define _DEFAULT_SOURCE
#include "c1_tab.h"
#include "c1_stamp_fmt.h"
#include <math.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

enum {
    META_CNT = 416 / 4,
    MARKOV_CNT = 192 / 4,
    EXIT_OFF = 32 * 8,
    NOWN_EX1 = 160,
    CODE_END_OFF = 131024, /* step.py CODE_END_OFF: end PCs that a launch leaves for the next launch's code prefetch */
    CODE_END_BYTES = 48,
    MAX_ROUNDS = 256
};

static volatile sig_atomic_t g_stop = 0;

static void on_sig(int sig) { g_stop = sig; }

static double now_s(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (double)t.tv_sec + 1e-9 * (double)t.tv_nsec;
}

static uint64_t mix_bytes(uint64_t h, const void *p, size_t n) {
    const uint8_t *b = (const uint8_t *)p;
    for (size_t i = 0; i < n; i++) {
        h ^= (uint64_t)b[i];
        h *= 1099511628211ull;
    }
    return h;
}

static int cmp_dbl(const void *a, const void *b) {
    double da = *(const double *)a, db = *(const double *)b;
    return (da > db) - (da < db);
}

static int cmp_i32(const void *a, const void *b) {
    int32_t x = *(const int32_t *)a, y = *(const int32_t *)b;
    return (x > y) - (x < y);
}

static double median_of(const double *vals, int n) {
    double tmp[MAX_ROUNDS];
    if (n <= 0) return 0.0;
    if (n > MAX_ROUNDS) n = MAX_ROUNDS;
    memcpy(tmp, vals, (size_t)n * sizeof(double));
    qsort(tmp, (size_t)n, sizeof(double), cmp_dbl);
    return (n & 1) ? tmp[n / 2] : 0.5 * (tmp[n / 2 - 1] + tmp[n / 2]);
}

static int wait_done(int gpu, double limit_s, char *err, size_t err_sz) {
    double t0 = now_s();
    for (;;) {
        if (g_stop) {
            snprintf(err, err_sz, "signal %d", (int)g_stop);
            return -2;
        }
        int rc = step1_poll(gpu, err, err_sz);
        if (rc != 0) return rc;
        if (now_s() - t0 > limit_s) {
            snprintf(err, err_sz, "poll timeout %.2fs", limit_s);
            return -3;
        }
        struct timespec ts = {.tv_sec = 0, .tv_nsec = 50000};
        nanosleep(&ts, NULL);
    }
}

static int run_dry(const char *out_dir, int rounds, int rot, int has_draft) {
    if (mkdir(out_dir, 0755) != 0 && access(out_dir, W_OK) != 0)
        c1_die("cannot create %s", out_dir);
    char path[1024];
    snprintf(path, sizeof path, "%s/stamps_1gpu.bin", out_dir);
    FILE *fp = fopen(path, "wb");
    if (!fp) c1_die("open %s", path);

    for (int rd = 0; rd < rounds; rd++) {
        for (int arm = 0; arm < 2; arm++) {
            C1StampRec rec;
            memset(&rec, 0, sizeof rec);
            rec.magic = C1_STAMP_MAGIC;
            rec.version = C1_STAMP_VERSION;
            rec.rank = 0;
            rec.round = (uint32_t)rd;
            rec.arm = (uint32_t)arm;
            rec.rot = (uint32_t)rot;
            rec.has_draft = (uint32_t)has_draft;
            rec.n_sites = C1_STAMP_SITES;
            rec.gpu_us = (arm == 0) ? 1830.0 : 1831.2;
            rec.draft_us = has_draft ? ((arm == 0) ? 164.0 : 164.2) : 0.0;
            rec.wall_us = rec.gpu_us + rec.draft_us + 20.0;
            snprintf(rec.label, sizeof rec.label, "%s", arm == 0 ? "ctl_p2z" : "stamp_p2z");

            const uint32_t t0 = 1000000u + (uint32_t)rd * 300000u;
            for (int b = 0; b < 256; b++) {
                rec.lite[b] = t0 + (uint32_t)(b % 16);
                rec.exit64[b] = (uint64_t)(t0 + 183000u + (uint32_t)(b % 24));
            }
            if (arm == 1) {
                /* Generate synthetic ticks for the 30 sites. */
                for (int b = 0; b < 96; b++) rec.stamps[0][b] = t0 + 1300u + (uint32_t)(b / 2);
                for (int b = 96; b < 146; b++) rec.stamps[1][b] = t0 + 2400u + (uint32_t)(b - 96);
                for (int b = 146; b < 196; b++) rec.stamps[2][b] = t0 + 2550u + (uint32_t)(b - 146);
                for (int b = 0; b < 224; b += 4) rec.stamps[3][b] = t0 + 50000u + (uint32_t)(b / 2);
                for (int b = 0; b < 256; b++) {
                    rec.stamps[4][b] = t0 + 49950u + (uint32_t)(b % 32);
                    rec.stamps[5][b] = t0 + 50300u + (uint32_t)(b / 2);
                    rec.stamps[6][b] = t0 + 50500u + (uint32_t)(b / 2);
                }
                for (int b = 0; b < 96; b++) rec.stamps[7][b] = t0 + 50800u + (uint32_t)b;
                rec.stamps[8][191] = t0 + 51100u;
                for (int b = 0; b < 160; b++) {
                    rec.stamps[9][b] = t0 + 51200u + (uint32_t)(b / 2);
                    rec.stamps[10][b] = t0 + 51500u + (uint32_t)(b / 2);
                    rec.stamps[11][b] = t0 + 51700u + (uint32_t)(b / 2);
                }
                for (int b = 160; b < 256; b++) {
                    rec.stamps[12][b] = t0 + 51400u + (uint32_t)(b - 160);
                    rec.stamps[13][b] = t0 + 51850u + (uint32_t)(b - 160);
                    rec.stamps[14][b] = t0 + 52200u + (uint32_t)(b - 160);
                    rec.stamps[15][b] = t0 + 52280u + (uint32_t)(b - 160);
                }
                const int x8_ctas[6] = {0, 1, 2, 3, 4, 5};
                for (int i = 0; i < 6; i++) rec.stamps[16][x8_ctas[i]] = t0 + 52100u + (uint32_t)(i * 15);
                for (int b = 122; b < 128; b++) rec.stamps[17][b] = t0 + 52450u + (uint32_t)((b - 122) * 10);
                for (int b = 0; b < 240; b++) {
                    rec.stamps[18][b] = t0 + 52550u + (uint32_t)(b / 4);
                    rec.stamps[19][b] = t0 + 52620u + (uint32_t)(b / 4);
                }
                for (int b = 0; b < 256; b++) rec.stamps[20][b] = t0 + 120000u + (uint32_t)(b % 64);
                for (int b = 0; b < 192; b++) {
                    rec.stamps[21][b] = t0 + 120200u + (uint32_t)(b % 64);
                    rec.stamps[22][b] = t0 + 120900u + (uint32_t)(b % 64);
                    rec.stamps[23][b] = t0 + 121200u + (uint32_t)(b % 64);
                    rec.stamps[24][b] = t0 + 121600u + (uint32_t)(b % 64);
                }
                for (int b = 0; b < 96; b++) rec.stamps[26][b] = t0 + 121750u + (uint32_t)b;
                if (has_draft) {
                    for (int b = 0; b < 256; b++) {
                        rec.stamps[27][b] = t0 + 183500u + (uint32_t)(b / 2);
                        rec.stamps[28][b] = t0 + 183800u + (uint32_t)(b / 2);
                        rec.stamps[29][b] = t0 + 184400u + (uint32_t)(b / 2);
                    }
                }
            }
            if (fwrite(&rec, sizeof rec, 1, fp) != 1) c1_die("write %s", path);
        }
    }
    fclose(fp);
    printf("STAMP_1GPU_DRY_OK rounds=%d out=%s\n", rounds, path);
    return 0;
}

static uint64_t hash_state(C1State *s, int has_draft) {
    uint64_t h = 0xCBF29CE484222325ull;
    h = mix_bytes(h, s->outh, sizeof(C1Outputs));
    int32_t ot[C1_ACTIVE] = {0}, vd[3] = {0}, anc = 0;
    c1_get(ot, c1_find(s, "outtok"), 0, sizeof ot);
    c1_get(&vd[0], c1_find(s, "verdict"), 0, 4);
    c1_get(&vd[1], c1_find(s, "verdict"), 32, 4);
    c1_get(&vd[2], c1_find(s, "verdict"), 64, 4);
    c1_get(&anc, c1_find(s, "anc"), 0, 4);
    h = mix_bytes(h, ot, sizeof ot);
    h = mix_bytes(h, vd, sizeof vd);
    h = mix_bytes(h, &anc, sizeof anc);
    if (has_draft) {
        int32_t mids[C1_TRD] = {0};
        c1_get(mids, c1_find(s, "mids"), 0, sizeof mids);
        h = mix_bytes(h, mids, sizeof mids);
    }
    static const int sel_layers[8] = {2, 8, 14, 20, 24, 28, 32, 36};
    for (int j = 0; j < 8; j++) {
        char nm[24];
        snprintf(nm, sizeof nm, "isel%d", sel_layers[j]);
        C1Buf *b = c1_find(s, nm);
        static int32_t buf[C1_ACTIVE * 512];
        if (b->bytes < sizeof buf) c1_die("%s size", nm);
        c1_get(buf, b, 0, sizeof buf);
        for (int r = 0; r < C1_ACTIVE; r++) qsort(buf + r * 512, 512, sizeof buf[0], cmp_i32);
        h = mix_bytes(h, buf, sizeof buf);
    }
    return h;
}

int main(int argc, char **argv) {
    const char *cs = NULL, *md = NULL, *out_dir = NULL;
    const char *tgt_ctl = NULL, *drf_ctl = NULL, *tgt_st = NULL, *drf_st = NULL;
    int run_ok = 0, check_only = 0, dry_mode = 0;
    int warm = 2, rounds = 10, rot = 0, init_step = 100, timeout_s = 150;
    double limit = 15.0;

    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--run-1gpu")) run_ok = 1;
        else if (!strcmp(argv[i], "--check-only")) check_only = 1;
        else if (!strcmp(argv[i], "--dry")) dry_mode = 1;
        else if (!strcmp(argv[i], "--case") && i + 1 < argc) cs = argv[++i];
        else if (!strcmp(argv[i], "--model") && i + 1 < argc) md = argv[++i];
        else if (!strcmp(argv[i], "--out") && i + 1 < argc) out_dir = argv[++i];
        else if (!strcmp(argv[i], "--target-ctl") && i + 1 < argc) tgt_ctl = argv[++i];
        else if (!strcmp(argv[i], "--draft-ctl") && i + 1 < argc) drf_ctl = argv[++i];
        else if (!strcmp(argv[i], "--target-stamp") && i + 1 < argc) tgt_st = argv[++i];
        else if (!strcmp(argv[i], "--draft-stamp") && i + 1 < argc) drf_st = argv[++i];
        else if (!strcmp(argv[i], "--warm") && i + 1 < argc) warm = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--rounds") && i + 1 < argc) rounds = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--rot") && i + 1 < argc) rot = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--init-step") && i + 1 < argc) init_step = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--limit") && i + 1 < argc) limit = atof(argv[++i]);
        else if (!strcmp(argv[i], "--timeout") && i + 1 < argc) timeout_s = atoi(argv[++i]);
        else c1_die("arg %s", argv[i]);
    }
    if (run_ok + check_only + dry_mode != 1 || !tgt_ctl || !tgt_st ||
        rounds < 1 || rounds > MAX_ROUNDS || warm < 0 ||
        ((drf_ctl != NULL) != (drf_st != NULL)) ||
        (run_ok && (!cs || !md || !out_dir)) ||
        (dry_mode && !out_dir)) {
        fprintf(stderr, "usage: c1_stamp_1gpu (--run-1gpu | --dry | --check-only) "
                        "--target-ctl FILE --target-stamp FILE [--draft-ctl FILE --draft-stamp FILE] "
                        "[--case DIR --model DIR --out DIR --warm N --rounds N --rot R]\n");
        return 64;
    }

    struct stat st;
    const char *files[4] = {tgt_ctl, tgt_st, drf_ctl, drf_st};
    for (int i = 0; i < 4; i++) {
        if (files[i] && (stat(files[i], &st) != 0 || st.st_size <= 0))
            c1_die("missing %s", files[i]);
    }
    int has_draft = (drf_ctl != NULL);

    if (check_only) {
        printf("STAMP_1GPU_CHECK_OK draft=%d stamp_off=%d stamp_bytes=%d rec_bytes=%zu\n",
               has_draft, C1_STAMP_OFF, C1_STAMP_BYTES, sizeof(C1StampRec));
        return 0;
    }
    if (dry_mode)
        return run_dry(out_dir, rounds, rot, has_draft);

    struct sigaction sa;
    memset(&sa, 0, sizeof sa);
    sa.sa_handler = on_sig;
    sigaction(SIGALRM, &sa, NULL);
    sigaction(SIGINT, &sa, NULL);
    sigaction(SIGTERM, &sa, NULL);
    alarm((unsigned)timeout_s);
    if (getenv("PLASM_KPROF")) c1_die("unset PLASM_KPROF");
    step1_mem_set_bounds(limit, &g_stop);

    if (mkdir(out_dir, 0755) != 0 && access(out_dir, W_OK) != 0)
        c1_die("cannot create %s", out_dir);

    char e[256] = "";
    if (step1_runtime_init_scratch(0, 256, NULL, e, sizeof e)) c1_die("init gpu 0: %s", e);

    static C1State s;
    memset(&s, 0, sizeof s);
    s.gpu = 0; s.rank = 0; s.kv4 = 1;
    c1_alloc_step(&s);
    c1_load_case(&s, cs);
    s.step = init_step;
    c1_weights(&s, md, C1_NL, has_draft);
    s.preshuf_attn = 2;
    s.preshuf_draft = 1;
    c1_fill(&s, C1_NL, has_draft ? C1_NDR : 0);
    s.args.rot = rot;
    if (c1_walk(&s, NULL)) c1_die("bad pointers");

    Step1Kernel kt[2], kd[2];
    memset(kt, 0, sizeof kt);
    memset(kd, 0, sizeof kd);
    if (step1_load_ref_c1_a_target(0, tgt_ctl, &kt[0], e, sizeof e)) c1_die("load tgt_ctl: %s", e);
    if (step1_load_ref_c1_a_target(0, tgt_st, &kt[1], e, sizeof e)) c1_die("load tgt_st: %s", e);
    if (has_draft) {
        if (step1_load_ref_c1_a_draft(0, drf_ctl, &kd[0], e, sizeof e)) c1_die("load drf_ctl: %s", e);
        if (step1_load_ref_c1_a_draft(0, drf_st, &kd[1], e, sizeof e)) c1_die("load drf_st: %s", e);
    }

    char bin_path[1024];
    snprintf(bin_path, sizeof bin_path, "%s/stamps_1gpu.bin", out_dir);
    FILE *fp = fopen(bin_path, "wb");
    if (!fp) c1_die("open %s", bin_path);

    C1Buf *rb = c1_find(&s, "recv");
    double tgt_us[2][MAX_ROUNDS], drf_us[2][MAX_ROUNDS];
    uint64_t ref_hash = 0;
    /* Each object keeps its own end PCs. With the end PC of the other object the code prefetch runs past its own code
     * into unmapped pages. Zero = no prefetch in the first run of an object. */
    C1Buf *cyc = c1_find(&s, "cyc");
    uint8_t code_end[2][CODE_END_BYTES] = {{0}};
    if (cyc->bytes != CODE_END_OFF + CODE_END_BYTES) c1_die("cyc size");

    for (int rd = 0; rd < warm + rounds; rd++) {
        int timed = (rd >= warm);
        int tidx = rd - warm;
        int ord[2] = {(rd & 1) ? 1 : 0, (rd & 1) ? 0 : 1};
        for (int oi = 0; oi < 2; oi++) {
            int arm = ord[oi];
            c1_reset(&s, cs);
            c1_put(cyc, CODE_END_OFF, code_end[arm], CODE_END_BYTES);
            c1_host_stop_set(s.outh, 0u);
            int step = (int)s.step - 1;
            double wt0 = now_s();
            if (step1_start_pair(0, &kt[arm], &s.args, has_draft ? &kd[arm] : NULL, has_draft ? &s.args : NULL, e, sizeof e))
                c1_die("start arm=%d rd=%d: %s", arm, rd, e);
            c1_host_gate_arm(s.outh, (uint32_t)step);
            if (wait_done(0, limit, e, sizeof e) != 1) {
                c1_host_stop_set(s.outh, 0x80000000u | (uint32_t)step);
                c1_die("poll arm=%d rd=%d: %s", arm, rd, e);
            }
            double wall_us = (now_s() - wt0) * 1e6;
            if (has_draft) s.step++;
            c1_get(code_end[arm], cyc, CODE_END_OFF, CODE_END_BYTES);

            int32_t stop = 0, ep[4] = {0};
            c1_get(&stop, rb, C1_STOP_OFF, 4);
            c1_get(ep, c1_find(&s, "tpep"), 0, 16);
            int want_ep = step + (has_draft ? 2 : 1);

            C1StampRec rec;
            memset(&rec, 0, sizeof rec);
            rec.magic = C1_STAMP_MAGIC;
            rec.version = C1_STAMP_VERSION;
            rec.rank = 0;
            rec.round = (uint32_t)(timed ? tidx : rd);
            rec.arm = (uint32_t)arm;
            rec.rot = (uint32_t)rot;
            rec.has_draft = (uint32_t)has_draft;
            rec.n_sites = C1_STAMP_SITES;
            snprintf(rec.label, sizeof rec.label, "%s", arm == 0 ? "ctl_p2z" : "stamp_p2z");

            c1_get(rec.lite, rb, C1_LITE_OFF, sizeof rec.lite);
            c1_get(rec.exit64, c1_find(&s, "tcom"), EXIT_OFF, sizeof rec.exit64);
            uint32_t ex1[256];
            c1_get(ex1, rb, C1_EX1_STAMP_OFF, sizeof ex1);
            if (arm == 1)
                c1_get(rec.stamps, rb, C1_STAMP_OFF, C1_STAMP_BYTES);

            int in = 0, done = 0, ex1c = 0;
            uint32_t lo = rec.lite[0];
            uint64_t hi = rec.exit64[0];
            for (int b = 0; b < 256; b++) {
                in += (rec.lite[b] != 0);
                done += (rec.exit64[b] != 0);
                ex1c += (ex1[b] != 0);
                if ((int32_t)(rec.lite[b] - lo) < 0) lo = rec.lite[b];
                if (rec.exit64[b] > hi) hi = rec.exit64[b];
            }
            if (stop != 0 || ep[0] != want_ep || in != 256 || done != 256 || ex1c != NOWN_EX1)
                c1_die("arm=%d rd=%d FAIL: stop=%08x ep=%d/%d in=%d done=%d ex1=%d",
                       arm, rd, (unsigned)stop, ep[0], want_ep, in, done, ex1c);
            if (rd == 0 || rd == warm + rounds - 1) {
                if (c1_guards(&s)) c1_die("guard corruption arm=%d rd=%d", arm, rd);
            }

            uint64_t h = hash_state(&s, has_draft);
            if (rd == 0 && oi == 0) ref_hash = h;
            else if (h != ref_hash)
                c1_die("OUTPUT MISMATCH arm=%d rd=%d hash=%016llx != ref=%016llx",
                       arm, rd, (unsigned long long)h, (unsigned long long)ref_hash);

            rec.gpu_us = (double)((uint32_t)hi - lo) / 100.0;
            rec.draft_us = 0.0;
            if (has_draft) (void)step1_draft_elapsed_us(0, &rec.draft_us);
            rec.wall_us = wall_us;

            if (timed) {
                tgt_us[arm][tidx] = rec.gpu_us;
                drf_us[arm][tidx] = rec.draft_us;
                if (fwrite(&rec, sizeof rec, 1, fp) != 1) c1_die("write %s", bin_path);
            }
        }
    }
    fclose(fp);

    double ctl_t = median_of(tgt_us[0], rounds), st_t = median_of(tgt_us[1], rounds);
    double pct_t = (ctl_t > 0.0) ? 100.0 * (st_t - ctl_t) / ctl_t : 0.0;
    double ctl_d = median_of(drf_us[0], rounds), st_d = median_of(drf_us[1], rounds);
    double pct_d = (ctl_d > 0.0) ? 100.0 * (st_d - ctl_d) / ctl_d : 0.0;
    printf("STAMP_1GPU_SUMMARY rounds=%d hash=%016llx "
           "target_ctl=%.2f target_stamp=%.2f delta=%+.2f us (%+.2f%%) "
           "draft_ctl=%.2f draft_stamp=%.2f delta=%+.2f us (%+.2f%%) "
           "overhead_ok=%s out=%s\n",
           rounds, (unsigned long long)ref_hash,
           ctl_t, st_t, st_t - ctl_t, pct_t,
           ctl_d, st_d, st_d - ctl_d, pct_d,
           (fabs(pct_t) <= 3.0 && (!has_draft || fabs(pct_d) <= 3.0)) ? "YES" : "NO_OVER_3PCT",
           bin_path);
    printf("STAMP_1GPU_OK\n");
    step1_runtime_fini();
    return 0;
}
