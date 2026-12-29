// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

/* arch/gfx1151/tests/muse_glimmer/gpu_test_mg_q4k.c - GPU test and bandwidth bench of the Muse Glimmer Q4_K x Q8_1
 * GEMMs on gfx1151: k_q4k_wmma_b16, k_q4k_wmma_pf and k_q4k_dot (engine: B <= MG_DOT_MAX_B), one ABI
 * (arch/gfx1201/engines/muse_glimmer/main.asm, dispatch_q4k_mm).
 * Checks per (shape, B, kernel): every output bit-identical to a CPU emulation of the engine's float32 order
 * (per sub-block: acc = fma(d*sc, dx*float(idot), acc); acc = fma(-dmin*m, sx, acc)), within 2e-6 * sum|terms| of
 * float64, every output written and nothing past it. --plant corrupts one superblock scale after the references:
 * passes only if every check catches it. --time N: best of 5 x N dispatches, W cycled through a 640 MB pool so it
 * streams from DRAM; prints us/call and W GB/s.
 * Usage: gpu_test_mg_q4k [--b16 blob] [--pf blob] [--dot blob] [--shapes M:K,...] [--bs 1,2,...] [--time N]
 *        [--plant] [--dot-lds BYTES]
 * Exit 0 iff everything passes; 2 usage/setup, 3/4 as gpu_run.sh. Run it under the GPU lock (run_mg_q4k.sh). */
#define _POSIX_C_SOURCE 199309L
#include "qsa_gpu.h"
#include <math.h>
#include <pthread.h>
#include <time.h>
#include <unistd.h>

void c_kfd_enqueue(uint64_t desc, uint64_t ka, uint32_t grid_x, uint32_t block_x, uint32_t lds, uint32_t bar);
int64_t c_kfd_sync(void);

#define SENT 0x7FC0DEADu
#define GUARD 4096
#define POOL_BYTES (640ull << 20)
#define KA_SLOTS 1024 /* 64 KiB kernarg page / 64 B */
#define MAX_B 256
#define TOL64 2e-6

static int g_time = 0, g_plant = 0;
static int g_dot_lds = 65536; /* the engine's MG_DOT_LDS */

enum { KB16, KPF, KDOT, NKERN };
static const char *kname[NKERN] = {"b16", "pf", "dot"};

/* launch geometry; 0 if the kernel does not support (M, B) */
static int launch(int k, int M, int B, int K, uint32_t *grid, uint32_t *block, uint32_t *lds) {
    switch (k) {
    case KB16:
        if (B > 16 || M % 64) return 0;
        *block = 128, *grid = (uint32_t)M * 2, *lds = 5120;
        return 1;
    case KPF:
        if (M % 32) return 0;
        *block = 256, *grid = (uint32_t)((M + 127) / 128) * (uint32_t)((B + 63) / 64) * 256, *lds = 21504;
        return 1;
    default: /* k_q4k_dot as main.asm dispatch_q4k_mm launches it; the kernel takes any B <= 32 */
        (void)K;
        if (B > 32) return 0;
        *block = 128, *grid = (uint32_t)((M + 127) / 128) * 128, *lds = (uint32_t)g_dot_lds;
        return 1;
    }
}

static inline float h2f(const uint8_t *p) { return f16_to_f32((uint16_t)(p[0] | (p[1] << 8))); }
static inline float rdf(const uint8_t *p) { float f; memcpy(&f, p, 4); return f; }

/* ggml get_scale_min_k4 */
static void scale_min(int j, const uint8_t *q, int *sc, int *m) {
    if (j < 4) *sc = q[j] & 63, *m = q[j + 4] & 63;
    else *sc = (q[j + 4] & 0xF) | ((q[j - 4] >> 6) << 4), *m = (q[j + 4] >> 4) | ((q[j] >> 6) << 4);
}

/* CPU references for all rows x tokens t < nt (threads split rows) */
typedef struct {
    const uint8_t *w, *x;
    int M, K, nt, r0, r1;
    float *emu;
    double *y64, *sab;
} emu_job;

static void *emu_rows(void *arg) {
    emu_job *j = arg;
    int K = j->K, nblk = K / 32;
    size_t wrow = (size_t)K / 256 * 144, xs = (size_t)nblk * 40;
    uint8_t *nib = malloc(K);
    float *a = malloc(sizeof(float) * nblk), *c = malloc(sizeof(float) * nblk);
    for (int r = j->r0; r < j->r1; r++) {
        const uint8_t *w = j->w + r * wrow;
        for (int sb = 0; sb < K / 256; sb++) {
            const uint8_t *h = w + (size_t)sb * 144;
            float d = h2f(h), dm = -1.0f * h2f(h + 2);
            for (int s = 0; s < 8; s++) {
                int sc, m;
                scale_min(s, h + 4, &sc, &m);
                a[sb * 8 + s] = d * (float)sc;
                c[sb * 8 + s] = dm * (float)m;
                const uint8_t *qs = h + 16 + 32 * (s / 2);
                for (int i = 0; i < 32; i++) nib[(sb * 8 + s) * 32 + i] = (s & 1) ? qs[i] >> 4 : qs[i] & 15;
            }
        }
        for (int t = 0; t < j->nt; t++) {
            const uint8_t *xt = j->x + t * xs;
            float acc = 0.0f;
            double acc64 = 0, sa = 0;
            for (int b = 0; b < nblk; b++) {
                const uint8_t *xb = xt + (size_t)b * 40;
                const int8_t *q = (const int8_t *)(xb + 8);
                const uint8_t *n = nib + b * 32;
                int32_t idot = 0;
                for (int i = 0; i < 32; i++) idot += n[i] * q[i];
                float dx = rdf(xb), sx = rdf(xb + 4);
                float v = dx * (float)idot;
                acc = fmaf(a[b], v, acc);
                acc = fmaf(c[b], sx, acc);
                double t0 = (double)a[b] * dx * idot, t1 = (double)c[b] * sx;
                acc64 += t0 + t1;
                sa += fabs(t0) + fabs(t1);
            }
            size_t o = (size_t)t * j->M + r;
            j->emu[o] = acc, j->y64[o] = acc64, j->sab[o] = sa;
        }
    }
    free(nib); free(a); free(c);
    return NULL;
}

static void emulate(const uint8_t *w, const uint8_t *x, int M, int K, int nt, float *emu, double *y64, double *sab) {
    long nth = sysconf(_SC_NPROCESSORS_ONLN);
    if (nth < 1) nth = 1;
    if (nth > 64) nth = 64;
    pthread_t th[64];
    emu_job jobs[64];
    for (long i = 0; i < nth; i++) {
        jobs[i] = (emu_job){w, x, M, K, nt, (int)(M * i / nth), (int)(M * (i + 1) / nth), emu, y64, sab};
        if (pthread_create(&th[i], NULL, emu_rows, &jobs[i])) die("pthread_create");
    }
    for (long i = 0; i < nth; i++) pthread_join(th[i], NULL);
}

static double now_us(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1e6 + t.tv_nsec / 1e3;
}

static void put32(uint8_t *p, int off, uint32_t v) { memcpy(p + off, &v, 4); }
static void put64(uint8_t *p, int off, uint64_t v) { memcpy(p + off, &v, 8); }

typedef struct {
    uint64_t desc[NKERN];
    uint8_t *pool, *xg, *kapage;
    uint32_t *yg;
    size_t ywords;
    int bs[64], nbs, bmax;
} ctx_t;

/* one (shape, B, kernel): run, check, optionally time; returns 1 on failure */
static int run_one(ctx_t *cx, int k, int M, int K, int B, size_t wbytes, size_t ncopy, const float *emu,
                   const double *y64, const double *sab) {
    uint32_t grid, block, lds;
    if (!launch(k, M, B, K, &grid, &block, &lds)) return 0;
    for (size_t i = 0; i < cx->ywords; i++) cx->yg[i] = SENT;
    gpu_run(cx->desc[k], cx->kapage, grid, block, lds);
    long bad_exact = 0, bad64 = 0, unwritten = 0, stray = 0;
    double worst = 0;
    size_t n = (size_t)B * M;
    for (size_t i = 0; i < n; i++) {
        float g;
        memcpy(&g, &cx->yg[i], 4);
        if (cx->yg[i] == SENT) { unwritten++; continue; }
        if (memcmp(&g, &emu[i], 4)) {
            if (bad_exact < 3 && !g_plant)
                fprintf(stderr, "  %s exact mismatch t%zu r%zu: gpu %.9g (%08x) emu %.9g\n", kname[k], i / M, i % M, g,
                        cx->yg[i], emu[i]);
            bad_exact++;
        }
        double e = fabs((double)g - y64[i]) / (sab[i] + 1e-30);
        if (e > worst) worst = e;
        if (!(e <= TOL64)) bad64++;
    }
    for (size_t i = n; i < cx->ywords; i++) stray += cx->yg[i] != SENT;
    int wr_ok = !unwritten && !stray;
    printf("%6d %6d %3d %-4s exact=%s f64=%s writes=%s", M, K, B, kname[k], bad_exact || unwritten ? "FAIL" : "PASS",
           bad64 || unwritten ? "FAIL" : "PASS", wr_ok ? "PASS" : "FAIL");
    if (!wr_ok) printf("(unwritten %ld stray %ld)", unwritten, stray);
    printf(" worst=%.1e", worst);
    if (g_time) {
        c_kfd_enqueue(cx->desc[k], (uint64_t)cx->kapage, grid, block, lds, 1);
        if (c_kfd_sync() < 0) gpu_hang("sync timeout");
        double us = 1e30;
        for (int round = 0; round < 5; round++) {
            double t0 = now_us();
            for (int i = 0; i < g_time; i++)
                c_kfd_enqueue(cx->desc[k], (uint64_t)(cx->kapage + (i % ncopy) * 64), grid, block, lds, 1);
            if (c_kfd_sync() < 0) gpu_hang("sync timeout");
            double t = (now_us() - t0) / g_time;
            if (t < us) us = t;
        }
        printf(" us=%.2f GBs=%.1f", us, wbytes / us / 1e3);
    } else printf(" us=- GBs=-");
    int fail;
    if (g_plant) {
        fail = !(bad_exact && bad64);
        printf(" plant=%s", fail ? "MISSED" : "CAUGHT");
    } else fail = bad_exact || bad64 || !wr_ok;
    printf("\n");
    fflush(stdout);
    return fail;
}

static int run_shape(ctx_t *cx, int M, int K) {
    size_t wbytes = (size_t)M * (K / 256) * 144, xs = (size_t)K / 32 * 40;
    size_t ncopy = POOL_BYTES / wbytes;
    if (ncopy > KA_SLOTS) ncopy = KA_SLOTS;
    int xrows = cx->bmax < 16 ? 16 : (cx->bmax + 63) / 64 * 64; /* b16 stages 16 rows, pf 64-row tiles */
    rng_s = 0x4D47513448ull ^ ((uint64_t)M << 24) ^ (uint64_t)K;
    uint8_t *w = cx->pool;
    for (size_t r = 0; r < (size_t)M; r++)
        for (int sb = 0; sb < K / 256; sb++) {
            uint8_t *h = w + (r * (K / 256) + sb) * 144;
            uint16_t d = f32_to_f16(rng_f(1e-4f, 3e-3f)), dmin = f32_to_f16(rng_f(1e-4f, 3e-3f));
            h[0] = (uint8_t)d, h[1] = (uint8_t)(d >> 8), h[2] = (uint8_t)dmin, h[3] = (uint8_t)(dmin >> 8);
            for (int i = 4; i < 144; i += 4) {
                uint32_t v = (uint32_t)rng_u64();
                memcpy(h + i, &v, 4);
            }
        }
    for (int t = 0; t < xrows; t++)
        for (int b = 0; b < K / 32; b++) {
            uint8_t *o = cx->xg + t * xs + (size_t)b * 40;
            float dx = rng_f(1e-3f, 3e-2f);
            int sum = 0;
            for (int i = 0; i < 32; i++) {
                int q = (int)(rng_u64() % 255) - 127;
                o[8 + i] = (uint8_t)(int8_t)q;
                sum += q;
            }
            float sx = dx * (float)sum;
            memcpy(o, &dx, 4);
            memcpy(o + 4, &sx, 4);
        }
    size_t ne = (size_t)cx->bmax * M;
    float *emu = malloc(sizeof(float) * ne);
    double *y64 = malloc(sizeof(double) * ne), *sab = malloc(sizeof(double) * ne);
    if (!emu || !y64 || !sab) die("malloc");
    emulate(w, cx->xg, M, K, cx->bmax, emu, y64, sab);
    for (size_t c = 1; c < ncopy; c++) memcpy(cx->pool + c * wbytes, cx->pool, wbytes);
    if (g_plant) { /* double d of row 7 (row 0 if M <= 7), superblock 1 (0 if K == 256) */
        int pr = M > 7 ? 7 : 0, ps = K / 256 > 1 ? 1 : 0;
        uint8_t *h = w + ((size_t)pr * (K / 256) + ps) * 144;
        uint16_t d = (uint16_t)((h[0] | (h[1] << 8)) + 0x400);
        h[0] = (uint8_t)d, h[1] = (uint8_t)(d >> 8);
    }
    int fails = 0;
    for (int bi = 0; bi < cx->nbs; bi++) {
        int B = cx->bs[bi];
        for (size_t c = 0; c < ncopy; c++) {
            uint8_t *ka = cx->kapage + c * 64;
            memset(ka, 0, 64);
            put64(ka, 0x00, (uint64_t)cx->yg);
            put64(ka, 0x08, (uint64_t)(cx->pool + c * wbytes));
            put64(ka, 0x10, (uint64_t)cx->xg);
            put32(ka, 0x18, (uint32_t)M);
            put32(ka, 0x1C, (uint32_t)K);
            put32(ka, 0x20, (uint32_t)B);
            put32(ka, 0x24, (uint32_t)M * 4);
            put32(ka, 0x28, (uint32_t)xs);
            put32(ka, 0x2C, 0);
            put32(ka, 0x30, (uint32_t)B * M * 4);
        }
        for (int k = 0; k < NKERN; k++)
            if (cx->desc[k]) fails += run_one(cx, k, M, K, B, wbytes, ncopy, emu, y64, sab);
    }
    if (g_time) printf("# %d:%d W %.1f MB x %zu copies\n", M, K, wbytes / 1048576.0, ncopy);
    free(emu); free(y64); free(sab);
    return fails;
}

static int parse_list(const char *s, int *out, int max) {
    int n = 0;
    char buf[512];
    snprintf(buf, sizeof buf, "%s", s);
    for (char *tok = strtok(buf, ","); tok && n < max; tok = strtok(NULL, ",")) out[n++] = atoi(tok);
    return n;
}

int main(int argc, char **argv) {
    const char *blob[NKERN] = {0}, *shapes = "8704:6656,6656:4096,39936:6656,6656:19968,256:512";
    const char *bs = "1,2,4,8,16,17,24,32";
    for (int a = 1; a < argc; a++) {
        const char *o = argv[a], *v = a + 1 < argc ? argv[a + 1] : NULL;
        if (!strcmp(o, "--plant")) { g_plant = 1; continue; }
        if (!v) { fprintf(stderr, "bad or incomplete option %s\n", o); return 2; }
        a++;
        if (!strcmp(o, "--b16")) blob[KB16] = v;
        else if (!strcmp(o, "--pf")) blob[KPF] = v;
        else if (!strcmp(o, "--dot")) blob[KDOT] = v;
        else if (!strcmp(o, "--shapes")) shapes = v;
        else if (!strcmp(o, "--bs")) bs = v;
        else if (!strcmp(o, "--time")) g_time = atoi(v);
        else if (!strcmp(o, "--dot-lds")) g_dot_lds = atoi(v);
        else { fprintf(stderr, "unknown option %s\n", o); return 2; }
    }
    if (!blob[KB16] && !blob[KPF] && !blob[KDOT]) {
        fprintf(stderr, "usage: gpu_test_mg_q4k [--b16 blob] [--pf blob] [--dot blob] [--shapes M:K,...] [--bs 1,2,..]"
                        " [--time N] [--plant] [--dot-lds BYTES]\n");
        return 2;
    }
    if (g_dot_lds < 0 || g_dot_lds > 65536) die("bad --dot-lds");
    ctx_t cx = {0};
    cx.nbs = parse_list(bs, cx.bs, 64);
    for (int i = 0; i < cx.nbs; i++) {
        if (cx.bs[i] < 1 || cx.bs[i] > MAX_B) die("bad --bs");
        if (cx.bs[i] > cx.bmax) cx.bmax = cx.bs[i];
    }
    if (!cx.nbs) die("empty --bs");
    int sm[32], sk[32], ns = 0, mmax = 0, kmax = 0;
    char buf[512];
    snprintf(buf, sizeof buf, "%s", shapes);
    for (char *tok = strtok(buf, ","); tok; tok = strtok(NULL, ",")) {
        if (ns == 32 || sscanf(tok, "%d:%d", &sm[ns], &sk[ns]) != 2 || sm[ns] <= 0 || sk[ns] <= 0 || sk[ns] % 256 ||
            (size_t)sm[ns] * (sk[ns] / 256) * 144 > POOL_BYTES) {
            fprintf(stderr, "bad shape %s\n", tok);
            return 2;
        }
        if (sm[ns] > mmax) mmax = sm[ns];
        if (sk[ns] > kmax) kmax = sk[ns];
        ns++;
    }
    gpu_init();
    for (int k = 0; k < NKERN; k++)
        if (blob[k]) cx.desc[k] = gpu_blob(blob[k]);
    int xrows = cx.bmax < 16 ? 16 : (cx.bmax + 63) / 64 * 64;
    cx.pool = gpu_buf(POOL_BYTES);
    cx.xg = gpu_buf((uint64_t)xrows * (kmax / 32) * 40 + 4096);
    cx.ywords = (size_t)cx.bmax * mmax + GUARD;
    cx.yg = gpu_buf(cx.ywords * 4);
    cx.kapage = gpu_kernarg();
    printf("     M      K   B kern checks / timing (best of 5 x %d dispatches)\n", g_time);
    int fails = 0;
    for (int i = 0; i < ns; i++) fails += run_shape(&cx, sm[i], sk[i]);
    c_kfd_fini();
    printf("%s\n", fails ? (g_plant ? "MG_Q4K PLANT MISSED" : "MG_Q4K TEST FAILED")
                         : (g_plant ? "MG_Q4K PLANTS CAUGHT" : "MG_Q4K TEST PASSED"));
    return fails ? 1 : 0;
}
