// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

/* arch/gfx1151/tests/muse_glimmer/gpu_test_mg_attn.c - GPU test and bench of the Muse Glimmer decode attention on
 * gfx1151: k_gqa_gate_q8 and k_gqa_dsk_s1 (gen_gqa_dsk.py) + k_gqa_splitkv_s2, same qkvg / KV cache / row_meta.
 * Checks per (case, kernel): dequantized output within 1.5 Q8 steps of a float64 softmax(q.k/sqrt(128)) . V *
 * sigmoid(gate); every block written; for dsk every (split, row, head) partial against a float64 per-chunk
 * reference in the kernels' own scale constant (see gen_gqa_dsk.py S_LOG2E). Cases: SWA and global, B = 1, 4
 * (four slots), 24 (one slot), positions 0..16383 with ring wrap. --plant changes one K value after the
 * references: passes only if every case with more than one visible position catches it. --time N: B = 1 at
 * several positions, best of 5 x N calls.
 * Usage: gpu_test_mg_attn [--gate blob] [--s1 blob --s2 blob] [--lc log2_chunk (8)] [--time N] [--plant]
 *        [--only N] [--verbose]
 * Exit 0 iff everything passes; 2 usage/setup, 3/4 as gpu_run.sh. Run it under the GPU lock (run_mg_attn.sh). */
#define _POSIX_C_SOURCE 199309L
#include "qsa_gpu.h"
#include <math.h>
#include <pthread.h>
#include <time.h>
#include <unistd.h>

void c_kfd_enqueue(uint64_t desc, uint64_t ka, uint32_t grid_x, uint32_t block_x, uint32_t lds, uint32_t bar);
int64_t c_kfd_sync(void);

#define NQ 32
#define HD 128
#define QKVG_F 8704
#define QKVG_STRIDE (QKVG_F * 4)
#define G_OFF 4608
#define POS_B 512 /* bytes per cache position (2 kv heads x 128 fp16) */
#define SWA_CAP 4096
#define GLB_CAP 32768
#define NSLOT 4
#define MAXB 32
#define MAXSPLIT (GLB_CAP / 32 + 2) /* lc >= 5 */
#define Q8_ROW 5120
#define GUARD_ROWS 2
#define TOLQ 1.5
#define S1_TOL_M 1e-3
#define S1_TOL_L 1e-4
#define S1_TOL_O 1e-4
#define S_K_BITS 0x3E0295B5u /* k_gqa_dsk_s1 / k_gqa_splitkv_s2 log2(e)/sqrt(128) */

static int g_time = 0, g_plant = 0, g_lc = 8, g_verbose = 0;

typedef struct {
    int swa, B;
    int pos[MAXB], slot[MAXB];
    const char *name;
} acase;

typedef struct {
    uint64_t gate, s1, s2;
    uint8_t *kapage, *out, *opart;
    float *qkvg, *mlpart;
    uint16_t *kc, *vc; /* NSLOT * GLB_CAP * 256 halfs each; the SWA layout reuses the first slots at 2 MB each */
    size_t out_bytes, opart_bytes, ml_bytes;
} ctx_t;

static double now_us(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1e6 + t.tv_nsec / 1e3;
}
static void put32(uint8_t *p, int off, uint32_t v) { memcpy(p + off, &v, 4); }
static void put64(uint8_t *p, int off, uint64_t v) { memcpy(p + off, &v, 8); }

static inline int t_start_of(int swa, int pos) { return swa && pos > 2047 ? pos - 2047 : 0; }
static inline size_t cache_index(int swa, int slot, int t) { /* half index of position t, kv head 0, dim 0 */
    size_t cap = swa ? SWA_CAP : GLB_CAP;
    size_t idx = swa ? (size_t)(t & (SWA_CAP - 1)) : (size_t)t;
    return ((size_t)slot * cap + idx) * (POS_B / 2);
}
static int n_splits_of(const acase *c) {
    int n = 1;
    for (int r = 0; r < c->B; r++) {
        int ts = t_start_of(c->swa, c->pos[r]);
        int k = (c->pos[r] >> g_lc) - (ts >> g_lc) + 1;
        if (k > n) n = k;
    }
    return n;
}

/* ---- float64 references (threads over (row, head)) ------------------------------------------------------- */
typedef struct {
    const ctx_t *cx;
    const acase *c;
    int nsplit;
    double *ref;   /* [B][32][128] gated output */
    double *cm, *cl, *co; /* per chunk: [nsplit][B][32], [nsplit][B][32], [nsplit][B][32][128] (O/l) */
    int i0, i1;    /* (row*32 + h) range */
} ref_job;

static void *ref_rows(void *arg) {
    ref_job *j = arg;
    const ctx_t *cx = j->cx;
    const acase *c = j->c;
    const double isq = 1.0 / sqrt(128.0);
    float skf;
    uint32_t skb = S_K_BITS;
    memcpy(&skf, &skb, 4);
    const double sk = skf;
    int maxlen = 0;
    for (int r = 0; r < c->B; r++)
        if (c->pos[r] + 1 > maxlen) maxlen = c->pos[r] + 1;
    double *dot = malloc(sizeof(double) * (size_t)maxlen), acc[HD];
    if (!dot) die("malloc");
    for (int i = j->i0; i < j->i1; i++) {
        int r = i / NQ, h = i % NQ, kvh = h >> 4, pos = c->pos[r], slot = c->slot[r];
        int ts = t_start_of(c->swa, pos);
        const float *q = cx->qkvg + (size_t)r * QKVG_F + h * HD;
        const float *g = cx->qkvg + (size_t)r * QKVG_F + G_OFF + h * HD;
        double M = -INFINITY;
        for (int t = ts; t <= pos; t++) {
            const uint16_t *k = cx->kc + cache_index(c->swa, slot, t) + kvh * HD;
            double s = 0;
            for (int d = 0; d < HD; d++) s += (double)q[d] * f16_to_f32(k[d]);
            dot[t - ts] = s;
            if (s > M) M = s;
        }
        /* full softmax */
        double L = 0;
        memset(acc, 0, sizeof acc);
        for (int t = ts; t <= pos; t++) {
            double p = exp((dot[t - ts] - M) * isq);
            const uint16_t *v = cx->vc + cache_index(c->swa, slot, t) + kvh * HD;
            L += p;
            for (int d = 0; d < HD; d++) acc[d] += p * f16_to_f32(v[d]);
        }
        for (int d = 0; d < HD; d++) j->ref[(size_t)i * HD + d] = acc[d] / L / (1.0 + exp(-(double)g[d]));
        /* per chunk (stage 1 partition) */
        for (int sp = 0; sp < j->nsplit; sp++) {
            size_t ci = (size_t)sp * c->B * NQ + i;
            int chunk = (ts >> g_lc) + sp, lo = chunk << g_lc, hi = ((chunk + 1) << g_lc) - 1;
            if (lo < ts) lo = ts;
            if (hi > pos) hi = pos;
            if (lo > hi) { j->cl[ci] = 0; j->cm[ci] = NAN; continue; }
            double m = -INFINITY, l = 0;
            for (int t = lo; t <= hi; t++)
                if (dot[t - ts] > m) m = dot[t - ts];
            memset(acc, 0, sizeof acc);
            for (int t = lo; t <= hi; t++) {
                double p = exp2((dot[t - ts] - m) * sk);
                const uint16_t *v = cx->vc + cache_index(c->swa, slot, t) + kvh * HD;
                l += p;
                for (int d = 0; d < HD; d++) acc[d] += p * f16_to_f32(v[d]);
            }
            j->cm[ci] = m, j->cl[ci] = l;
            for (int d = 0; d < HD; d++) j->co[ci * HD + d] = acc[d] / l;
        }
    }
    free(dot);
    return NULL;
}

static void reference(const ctx_t *cx, const acase *c, int nsplit, double *ref, double *cm, double *cl, double *co) {
    long nth = sysconf(_SC_NPROCESSORS_ONLN);
    if (nth < 1) nth = 1;
    if (nth > 64) nth = 64;
    int n = c->B * NQ;
    if (nth > n) nth = n;
    pthread_t th[64];
    ref_job jobs[64];
    for (long i = 0; i < nth; i++) {
        jobs[i] = (ref_job){cx, c, nsplit, ref, cm, cl, co, (int)(n * i / nth), (int)(n * (i + 1) / nth)};
        if (pthread_create(&th[i], NULL, ref_rows, &jobs[i])) die("pthread_create");
    }
    for (long i = 0; i < nth; i++) pthread_join(th[i], NULL);
}

/* ---- out_q8 check ----------------------------------------------------------------------------------------- */
typedef struct {
    long unwritten, stray, bad;
    double max_steps, max_abs;
    int first_row, first_blk;
} qres;

static qres check_q8(const ctx_t *cx, const acase *c, const double *ref) {
    qres R = {0, 0, 0, 0, 0, -1, -1};
    for (int r = 0; r < c->B; r++)
        for (int b = 0; b < NQ * HD / 32; b++) {
            const uint8_t *blk = cx->out + (size_t)r * Q8_ROW + (size_t)b * 40;
            float d, s;
            memcpy(&d, blk, 4);
            memcpy(&s, blk + 4, 4);
            int unw = !(d >= 0) || !memcmp(blk + 4, "\x80\x80\x80\x80", 4);
            for (int i = 0; i < 32; i++) unw |= blk[8 + i] == 0x80;
            if (unw) { R.unwritten++; continue; }
            (void)s;
            double worst = 0;
            for (int i = 0; i < 32; i++) {
                double x = (double)d * (int8_t)blk[8 + i], e = fabs(x - ref[(size_t)r * NQ * HD + b * 32 + i]);
                if (e > R.max_abs) R.max_abs = e;
                double st = d > 0 ? e / d : (e > 1e-30 ? INFINITY : 0);
                if (st > worst) worst = st;
            }
            if (worst > R.max_steps) R.max_steps = worst;
            if (!(worst <= TOLQ)) {
                if (R.bad == 0) R.first_row = r, R.first_blk = b;
                R.bad++;
            }
        }
    for (size_t i = (size_t)c->B * Q8_ROW; i < cx->out_bytes; i++) R.stray += cx->out[i] != 0x80;
    return R;
}

/* ---- stage-1 partial check -------------------------------------------------------------------------------- */
typedef struct {
    long bad, unwritten_ml;
    double max_m, max_l, max_o;
} s1res;

static s1res check_s1(const ctx_t *cx, const acase *c, int nsplit, const double *cm, const double *cl,
                      const double *co) {
    s1res R = {0, 0, 0, 0, 0};
    int shown = 0;
    for (int sp = 0; sp < nsplit; sp++)
        for (int r = 0; r < c->B; r++)
            for (int h = 0; h < NQ; h++) {
                size_t ci = ((size_t)sp * c->B + r) * NQ + h;
                uint32_t mw, lw;
                memcpy(&mw, &cx->mlpart[2 * ci], 4);
                memcpy(&lw, &cx->mlpart[2 * ci + 1], 4);
                if (mw == 0xFFFFFFFFu || lw == 0xFFFFFFFFu) { R.unwritten_ml++; continue; }
                float m = cx->mlpart[2 * ci], l = cx->mlpart[2 * ci + 1];
                int bad = 0;
                double em = 0, el = 0, eo = 0;
                if (cl[ci] == 0) bad = l != 0.0f;
                else {
                    em = fabs(m - cm[ci]);
                    el = fabs(l - cl[ci]) / cl[ci];
                    const float *o = (const float *)(cx->opart) + ci * HD;
                    for (int d = 0; d < HD; d++) {
                        double e = fabs((double)o[d] / l - co[ci * HD + d]);
                        if (!(e <= eo)) eo = isnan(e) ? INFINITY : e;
                    }
                    bad = !(em <= S1_TOL_M) || !(el <= S1_TOL_L) || !(eo <= S1_TOL_O);
                    if (em > R.max_m) R.max_m = em;
                    if (el > R.max_l) R.max_l = el;
                    if (eo > R.max_o) R.max_o = eo;
                }
                if (bad) {
                    if (shown < (g_verbose ? 40 : 6) && !g_plant) {
                        int ts = t_start_of(c->swa, c->pos[r]), chunk = (ts >> g_lc) + sp;
                        fprintf(stderr, "    s1 bad split %d (chunk %d [%d..]) row %d pos %d head %d: m %.6g/%.6g "
                                "l %.6g/%.6g o/l err %.3g\n", sp, chunk, chunk << g_lc, r, c->pos[r], h, m, cm[ci], l,
                                cl[ci], eo);
                        shown++;
                    }
                    R.bad++;
                }
            }
    return R;
}

/* ---- kernargs --------------------------------------------------------------------------------------------- */
static void set_kernargs(ctx_t *cx, const acase *c, int nsplit, uint32_t *meta) {
    uint32_t slot_bytes = (uint32_t)(c->swa ? SWA_CAP : GLB_CAP) * POS_B;
    uint8_t *ka = cx->kapage;
    memset(ka, 0, 192);
    put64(ka, 0x00, (uint64_t)cx->out);
    put64(ka, 0x08, (uint64_t)cx->qkvg);
    put64(ka, 0x10, (uint64_t)cx->kc);
    put64(ka, 0x18, (uint64_t)cx->vc);
    put64(ka, 0x20, (uint64_t)meta);
    put32(ka, 0x28, (uint32_t)c->swa);
    put32(ka, 0x2C, slot_bytes);
    ka += 64; /* s1 */
    put64(ka, 0x00, (uint64_t)cx->opart);
    put64(ka, 0x08, (uint64_t)cx->qkvg);
    put64(ka, 0x10, (uint64_t)cx->kc);
    put64(ka, 0x18, (uint64_t)cx->vc);
    put64(ka, 0x20, (uint64_t)meta);
    put32(ka, 0x28, (uint32_t)c->swa);
    put32(ka, 0x2C, slot_bytes);
    put32(ka, 0x30, (uint32_t)c->B);
    put32(ka, 0x34, (uint32_t)g_lc);
    put64(ka, 0x38, (uint64_t)cx->mlpart);
    ka += 64; /* s2 */
    put64(ka, 0x00, (uint64_t)cx->out);
    put64(ka, 0x08, (uint64_t)cx->qkvg);
    put64(ka, 0x10, (uint64_t)cx->opart);
    put64(ka, 0x18, (uint64_t)cx->mlpart);
    put32(ka, 0x20, (uint32_t)c->B);
    put32(ka, 0x24, (uint32_t)nsplit);
}

static void launch_gate(ctx_t *cx, const acase *c) {
    c_kfd_enqueue(cx->gate, (uint64_t)cx->kapage, (uint32_t)c->B * 32 * 32, 32, 0, 1);
}
static void launch_dsk(ctx_t *cx, const acase *c, int nsplit) {
    c_kfd_enqueue(cx->s1, (uint64_t)(cx->kapage + 64), (uint32_t)nsplit * c->B * 2 * 128, 128, 0, 1);
    c_kfd_enqueue(cx->s2, (uint64_t)(cx->kapage + 128), (uint32_t)c->B * 32 * 128, 128, 0, 1);
}
static void sync_or_die(void) {
    if (c_kfd_sync() < 0) gpu_hang("sync timeout");
}

static double time_it(ctx_t *cx, const acase *c, int nsplit, int dsk) {
    double best = 1e30;
    dsk ? launch_dsk(cx, c, nsplit) : launch_gate(cx, c);
    sync_or_die();
    for (int round = 0; round < 5; round++) {
        double t0 = now_us();
        for (int i = 0; i < g_time; i++) dsk ? launch_dsk(cx, c, nsplit) : launch_gate(cx, c);
        sync_or_die();
        double t = (now_us() - t0) / g_time;
        if (t < best) best = t;
    }
    return best;
}

static void fmt_pos(const acase *c, char *buf, size_t n) {
    if (c->B == 1) snprintf(buf, n, "%d", c->pos[0]);
    else if (c->B > 4) snprintf(buf, n, "%d..%d", c->pos[0], c->pos[c->B - 1]);
    else {
        size_t o = 0;
        for (int r = 0; r < c->B && o < n; r++) o += (size_t)snprintf(buf + o, n - o, "%s%d", r ? "," : "", c->pos[r]);
    }
}

/* one case: returns 1 on failure (with --plant: 1 if the plant is missed) */
static int run_case(ctx_t *cx, const acase *c, uint32_t *meta) {
    int nsplit = n_splits_of(c);
    if (nsplit > MAXSPLIT) die("n_splits too large");
    for (int r = 0; r < c->B; r++) meta[2 * r] = (uint32_t)c->pos[r], meta[2 * r + 1] = (uint32_t)c->slot[r];
    size_t nout = (size_t)c->B * NQ * HD, nch = (size_t)nsplit * c->B * NQ;
    double *ref = malloc(sizeof(double) * nout), *cm = malloc(sizeof(double) * nch), *cl = malloc(sizeof(double) * nch);
    double *co = malloc(sizeof(double) * nch * HD);
    if (!ref || !cm || !cl || !co) die("malloc");
    reference(cx, c, nsplit, ref, cm, cl, co);
    set_kernargs(cx, c, nsplit, meta);
    size_t pk = cache_index(c->swa, c->slot[0], c->pos[0]);
    uint16_t saved = cx->kc[pk];
    if (g_plant) cx->kc[pk] = f32_to_f16(64.0f);
    int plant_na = c->pos[0] == t_start_of(c->swa, c->pos[0]);

    char pbuf[96];
    fmt_pos(c, pbuf, sizeof pbuf);
    int fail_case = 0;
    for (int k = 0; k < 2; k++) {
        if (k == 0 && !cx->gate) continue;
        if (k == 1 && !(cx->s1 && cx->s2)) continue;
        memset(cx->out, 0x80, cx->out_bytes);
        s1res S = {0, 0, 0, 0, 0};
        if (k == 1) {
            memset(cx->mlpart, 0xFF, nch * 8);
            memset(cx->opart, 0xFF, nch * HD * 4);
            launch_dsk(cx, c, nsplit);
        } else launch_gate(cx, c);
        sync_or_die();
        qres Q = check_q8(cx, c, ref);
        if (k == 1) S = check_s1(cx, c, nsplit, cm, cl, co);
        int wr_ok = !Q.unwritten && !Q.stray && !S.unwritten_ml;
        int f64_ok = !Q.bad && !Q.unwritten;
        int s1_ok = !S.bad && !S.unwritten_ml;
        printf("%-6s %-3s %2d %-16s %3d %-4s f64=%s writes=%s", c->name, c->swa ? "swa" : "glb", c->B, pbuf,
               k ? nsplit : 0, k ? "dsk" : "gate", f64_ok ? "PASS" : "FAIL", wr_ok ? "PASS" : "FAIL");
        if (k) printf(" s1=%s", s1_ok ? "PASS" : "FAIL");
        else printf("        ");
        printf(" max_abs=%.3e max_steps=%.3f", Q.max_abs, Q.max_steps);
        if (!wr_ok) printf(" (unwritten %ld stray %ld ml_unwritten %ld)", Q.unwritten, Q.stray, S.unwritten_ml);
        if (Q.bad && !g_plant) printf(" (bad blocks %ld, first row %d head %d blk %d)", Q.bad, Q.first_row,
                                      Q.first_blk / 4, Q.first_blk % 4);
        if (k && (g_verbose || S.bad))
            printf(" [s1 bad %ld max m %.1e l %.1e o %.1e]", S.bad, S.max_m, S.max_l, S.max_o);
        if (g_time) printf(" us=%.1f", time_it(cx, c, nsplit, k));
        int fail;
        if (g_plant && plant_na) {
            fail = 0;
            printf(" plant=N/A");
        } else if (g_plant) {
            fail = f64_ok;
            printf(" plant=%s", fail ? "MISSED" : "CAUGHT");
        } else fail = !f64_ok || !wr_ok || (k && !s1_ok);
        printf("\n");
        fflush(stdout);
        fail_case |= fail;
    }
    cx->kc[pk] = saved;
    free(ref); free(cm); free(cl); free(co);
    return fail_case;
}

static int build_cases(acase *cs) {
    static const int p1[] = {0, 1, 31, 32, 255, 256, 300, 2047, 2048, 4100, 9000, 16383};
    int n = 0;
    for (int swa = 1; swa >= 0; swa--) {
        for (size_t i = 0; i < sizeof p1 / sizeof p1[0]; i++) {
            acase *c = &cs[n++];
            memset(c, 0, sizeof *c);
            c->swa = swa, c->B = 1, c->pos[0] = p1[i], c->slot[0] = 1, c->name = "b1";
        }
        acase *c = &cs[n++];
        memset(c, 0, sizeof *c);
        static const int p4[] = {5, 700, 3000, 16000}, s4[] = {2, 0, 3, 1};
        c->swa = swa, c->B = 4, c->name = "b4mix";
        for (int r = 0; r < 4; r++) c->pos[r] = p4[r], c->slot[r] = s4[r];
        c = &cs[n++];
        memset(c, 0, sizeof *c);
        c->swa = swa, c->B = 24, c->name = "dflash";
        for (int r = 0; r < 24; r++) c->pos[r] = 7000 + r, c->slot[r] = 3;
    }
    return n;
}

static int build_time_cases(acase *cs) {
    static const int p[] = {300, 2047, 4095, 16383, 32000}, sw[] = {1, 1, 0, 0, 0};
    for (int i = 0; i < 5; i++) {
        memset(&cs[i], 0, sizeof cs[i]);
        cs[i].swa = sw[i], cs[i].B = 1, cs[i].pos[0] = p[i], cs[i].slot[0] = 0, cs[i].name = "time";
    }
    return 5;
}

int main(int argc, char **argv) {
    const char *bg = NULL, *b1 = NULL, *b2 = NULL;
    int only = -1;
    for (int a = 1; a < argc; a++) {
        const char *o = argv[a], *v = a + 1 < argc ? argv[a + 1] : NULL;
        if (!strcmp(o, "--plant")) { g_plant = 1; continue; }
        if (!strcmp(o, "--verbose")) { g_verbose = 1; continue; }
        if (!v) { fprintf(stderr, "bad or incomplete option %s\n", o); return 2; }
        a++;
        if (!strcmp(o, "--gate")) bg = v;
        else if (!strcmp(o, "--s1")) b1 = v;
        else if (!strcmp(o, "--s2")) b2 = v;
        else if (!strcmp(o, "--lc")) g_lc = atoi(v);
        else if (!strcmp(o, "--time")) g_time = atoi(v);
        else if (!strcmp(o, "--only")) only = atoi(v);
        else { fprintf(stderr, "unknown option %s\n", o); return 2; }
    }
    if ((!bg && !(b1 && b2)) || (!!b1 != !!b2) || g_lc < 5 || g_lc > 15 || g_time < 0) {
        fprintf(stderr, "usage: gpu_test_mg_attn [--gate blob] [--s1 blob --s2 blob] [--lc 5..15] [--time N] [--plant]"
                        " [--only N] [--verbose]\n");
        return 2;
    }
    acase cs[64];
    int nc = g_time ? build_time_cases(cs) : build_cases(cs);
    gpu_init();
    ctx_t cx = {0};
    if (bg) cx.gate = gpu_blob(bg);
    if (b1) cx.s1 = gpu_blob(b1), cx.s2 = gpu_blob(b2);
    size_t kvb = (size_t)NSLOT * GLB_CAP * POS_B;
    cx.kc = gpu_buf(kvb);
    cx.vc = gpu_buf(kvb);
    cx.qkvg = gpu_buf((size_t)MAXB * QKVG_STRIDE);
    cx.out_bytes = (size_t)(MAXB + GUARD_ROWS) * Q8_ROW;
    cx.out = gpu_buf(cx.out_bytes);
    size_t nchmax = (size_t)MAXSPLIT * MAXB * NQ;
    cx.ml_bytes = nchmax * 8;
    cx.opart_bytes = nchmax * HD * 4;
    cx.mlpart = gpu_buf(cx.ml_bytes);
    cx.opart = gpu_buf(cx.opart_bytes);
    uint32_t *meta = gpu_buf(4096);
    cx.kapage = gpu_kernarg();
    /* inputs: the whole cache (every slot, every position, both layouts) finite; Q, K ~ U(-1,1), V ~ U(-1,1),
       Gate ~ U(-3,3); the qkvg K/V fields (unused by these kernels) too */
    rng_s = 0x4D4741545431ull;
    for (size_t i = 0; i < kvb / 2; i++) cx.kc[i] = f32_to_f16(rng_f(-1.0f, 1.0f));
    for (size_t i = 0; i < kvb / 2; i++) cx.vc[i] = f32_to_f16(rng_f(-1.0f, 1.0f));
    for (int r = 0; r < MAXB; r++)
        for (int i = 0; i < QKVG_F; i++) cx.qkvg[(size_t)r * QKVG_F + i] = i >= G_OFF ? rng_f(-3.0f, 3.0f) : rng_f(-1.0f, 1.0f);

    printf("# lc=%d tolerance %.1f Q8 steps; %s\n", g_lc, TOLQ, g_plant ? "PLANT: K[slot0][pos0][kvh0][0] = 64" : "");
    printf("%-6s %-3s %2s %-16s %3s %-4s checks\n", "case", "lay", "B", "pos", "spl", "kern");
    int fails = 0;
    for (int i = 0; i < nc; i++)
        if (only < 0 || only == i) fails += run_case(&cx, &cs[i], meta);
    c_kfd_fini();
    printf("%s\n", fails ? (g_plant ? "MG_ATTN PLANT MISSED" : "MG_ATTN TEST FAILED")
                         : (g_plant ? "MG_ATTN PLANTS CAUGHT" : "MG_ATTN TEST PASSED"));
    return fails ? 1 : 0;
}
