/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
/* TP8 rank-sharded weights (rank = s->rank in 0..7; s->gpu is local GPU 0..3). */
#include "c1_tab.h"
#include "c1_pack.h"
#include <dirent.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdlib.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
typedef struct { char *name; const uint8_t *p; size_t n; } Ten;
static Ten *ten; static size_t nten, cten;
static int cmp(const void *a, const void *b) { return strcmp(((const Ten *)a)->name, ((const Ten *)b)->name); }
static void open_model(const char *dir) {
    DIR *d = opendir(dir); struct dirent *e; if (!d) c1_die("no folder %s", dir);
    while ((e = readdir(d))) {
        size_t L = strlen(e->d_name); if (L < 12 || strcmp(e->d_name + L - 12, ".safetensors")) continue;
        char p[4096]; snprintf(p, sizeof p, "%s/%s", dir, e->d_name); int fd = open(p, O_RDONLY); struct stat st;
        if (fd < 0 || fstat(fd, &st) || st.st_size < 8) c1_die("open %s", p);
        uint8_t *m = mmap(NULL, (size_t)st.st_size, PROT_READ, MAP_SHARED, fd, 0); close(fd); if (m == MAP_FAILED) c1_die("map %s", p);
        uint64_t h; memcpy(&h, m, 8); if (h > (uint64_t)st.st_size - 8) c1_die("header of %s", p);
        char *j = malloc(h + 1); memcpy(j, m + 8, h); j[h] = 0;
        for (char *q = j; (q = strstr(q, "\"data_offsets\"")); ) {
            unsigned long long a, b; char *o = strchr(q, '['); if (!o || sscanf(o, "[%llu,%llu", &a, &b) != 2) { if (!o || sscanf(o, "[%llu, %llu", &a, &b) != 2) c1_die("offsets in %s", p); }
            if (a > b || b > (uint64_t)st.st_size - 8 - h) c1_die("range in %s", p);
            char *s = q; while (s > j && *s != '{') s--;
            char *z = s; while (z > j && *z != '"') z--;
            char *y = z - 1; while (y > j && *y != '"') y--;
            if (nten == cten) { cten = cten ? 2*cten : 1 << 17; ten = realloc(ten, cten*sizeof *ten); if (!ten) c1_die("host memory"); }
            ten[nten++] = (Ten){strndup(y + 1, (size_t)(z - y - 1)), m + 8 + h + a, b - a}; q = o;
        }
        free(j);
    }
    closedir(d); qsort(ten, nten, sizeof *ten, cmp); if (!nten) c1_die("no tensors in %s", dir);
}
static const uint8_t *get(size_t bytes, const char *fmt, ...) __attribute__((format(printf, 2, 3)));
static const uint8_t *get(size_t bytes, const char *fmt, ...) {
    char n[128]; va_list a; va_start(a, fmt); vsnprintf(n, sizeof n, fmt, a); va_end(a);
    Ten k = {n, NULL, 0}, *t = bsearch(&k, ten, nten, sizeof *ten, cmp);
    if (!t) c1_die("tensor %s missing", n);
    if (t->n < bytes || (t->n != bytes && !strstr(n, "engram.embed"))) c1_die("tensor %s has %zu bytes, expected %zu", n, t->n, bytes);
    return t->p;
}
static void *mem(size_t n) { void *p = calloc(1, n); if (!p) c1_die("host memory"); return p; }
static void add(C1State *s, const char *pre, const char *key, const void *d, size_t n) { char w[24]; snprintf(w, sizeof w, "%s%s", pre, key); c1_put(c1_new(s, w, n, 0), 0, d, n); }
static void add_bf(C1State *s, const char *pre, const char *key, const uint8_t *d, size_t n, size_t pad) {
    float *f = mem(pad*4); uint16_t v; for (size_t i = 0; i < n; i++) { memcpy(&v, d + 2*i, 2); f[i] = c1_bf(v); } add(s, pre, key, f, pad*4); free(f);
}
static void hyper(C1State *s, const char *pre, const char *a, const char *base, const char *kind) {
    const uint8_t *f = get(24*20480*4, "%s.hc_%s_fn", base, kind); uint16_t *hi = mem(128*5120*2), *lo = mem(128*5120*2); char k[8];
    for (size_t i = 0; i < 24*20480; i++) { float x; memcpy(&x, f + 4*i, 4); hi[i] = c1_tobf(x); lo[i] = c1_tobf(x - c1_bf(hi[i])); }
    snprintf(k, 8, "%sfnh", a); add(s, pre, k, hi, 128*5120*2); snprintf(k, 8, "%sfnl", a); add(s, pre, k, lo, 128*5120*2); free(hi); free(lo);
    snprintf(k, 8, "%shsc", a); add(s, pre, k, get(12, "%s.hc_%s_scale", base, kind), 12);
    snprintf(k, 8, "%shbs", a); add(s, pre, k, get(96, "%s.hc_%s_base", base, kind), 96);
}
static void base(char b[32], int l) { if (l < C1_NL) snprintf(b, 32, "layers.%d", l); else snprintf(b, 32, "mtp.%d", l - C1_NL); }
static void front(C1State *s, int l) { char p[16], b[32]; snprintf(p, 16, "L%d.", l); base(b, l); hyper(s, p, "a", b, "attn"); add(s, p, "anw", get(10240, "%s.attn_norm.weight", b), 10240); }
static void two(C1State *s, const char *pre, const char *key, const uint8_t *a, size_t na, const uint8_t *b, size_t nb) { uint8_t *t = mem(na + nb); memcpy(t, a, na); memcpy(t + na, b, nb); add(s, pre, key, t, na + nb); free(t); }
static void add_ps(C1State *s, const char *pre, const char *key, const uint8_t *src, size_t N, size_t K) {
    /* Exact aiter shuffle_weight(16, 16) layout: [N/16, K/128, 4, 2, 16, 16 B] = 2048 B per (16-row, 128-K) tile */
    uint8_t *dst = mem(N * K);
    size_t NT = N / 16, NK = K / 128;
    #pragma omp parallel for schedule(static)
    for (size_t nt = 0; nt < NT; nt++) {
        for (size_t ks = 0; ks < NK; ks++) {
            uint8_t *d = dst + (nt * NK + ks) * 2048;
            for (size_t j = 0; j < 4; j++)
                for (size_t h = 0; h < 2; h++)
                    for (size_t r = 0; r < 16; r++)
                        memcpy(d + j * 512 + h * 256 + r * 16,
                               src + (nt * 16 + r) * K + ks * 128 + j * 32 + h * 16, 16);
        }
    }
    add(s, pre, key, dst, N * K);
    free(dst);
}
static void layer(C1State *s, int l) {
    const int rank = s->rank;
    if (rank < 0 || rank >= C1_TP) c1_die("invalid TP8 rank %d", rank);
    char p[16], b[32]; const size_t E = l < C1_NL ? 384 : C1_DEXP; snprintf(p, 16, "L%d.", l); base(b, l);
    /* attention: q_lora rows then kv rows (replicated); heads/cols sharded across TP8 ranks 0..7 */
    {
        uint8_t *tq = mem(1792*5120);
        memcpy(tq, get(1280*5120, "%s.attn.wq_a.weight", b), 1280*5120);
        memcpy(tq + 1280*5120, get(512*5120, "%s.attn.wkv.weight", b), 512*5120);
        add(s, p, "wqkv", tq, 1792*5120);
        add_ps(s, p, "wqkv_ps", tq, 1792, 5120);
        free(tq);
    }
    two(s, p, "wqkv_s", get(40*160, "%s.attn.wq_a.scale", b), 40*160, get(16*160, "%s.attn.wkv.scale", b), 16*160);
    {
        const uint8_t *wb_ = get(32768*1280, "%s.attn.wq_b.weight", b) + (size_t)rank * 4096 * 1280;
        add(s, p, "wqb", wb_, 4096*1280);
        add_ps(s, p, "wqb_ps", wb_, 4096, 1280);
    }
    add(s, p, "wqb_s", get(1024*40, "%s.attn.wq_b.scale", b) + (size_t)rank * 128 * 40, 128*40);
    {
        const uint8_t *wa_ = get(8192*4096, "%s.attn.wo_a.weight", b) + (size_t)rank * 1024 * 4096;
        add(s, p, "woa", wa_, 1024*4096);
        add_ps(s, p, "woa_ps", wa_, 1024, 4096);
    }
    add(s, p, "woa_s", get(256*128, "%s.attn.wo_a.scale", b) + (size_t)rank * 32 * 128, 32*128);
    const uint8_t *w = get(5120*8192, "%s.attn.wo_b.weight", b), *q = get(160*256, "%s.attn.wo_b.scale", b); uint8_t *t = mem(5120*1024);
    for (size_t r = 0; r < 5120; r++) memcpy(t + r*1024, w + r*8192 + (size_t)rank*1024, 1024);
    add(s, p, "wob", t, 5120*1024);
    add_ps(s, p, "wob_ps", t, 5120, 1024);
    for (size_t r = 0; r < 160; r++) memcpy(t + r*32, q + r*256 + (size_t)rank*32, 32);
    add(s, p, "wob_s", t, 160*32); free(t);
    add_bf(s, p, "qnw", get(2560, "%s.attn.q_norm.weight", b), 1280, 1792); add_bf(s, p, "kvnw", get(1024, "%s.attn.kv_norm.weight", b), 512, 512);
    add(s, p, "sink", get(256, "%s.attn.attn_sink", b) + (size_t)rank*32, 32);
    /* FFN front and router; gatef = router rows with the FFN norm folded in */
    hyper(s, p, "", b, "ffn"); const uint8_t *nw = get(10240, "%s.ffn_norm.weight", b), *g = get(E*10240, "%s.ffn.gate.weight", b);
    add(s, p, "nw", nw, 10240); add(s, p, "gate", g, E*10240); add(s, p, "gbias", get(E*4, "%s.ffn.gate.bias", b), E*4);
    uint16_t *f = mem(E*10240), x, y; for (size_t i = 0; i < E*5120; i++) { memcpy(&x, g + 2*i, 2); memcpy(&y, nw + 2*(i%5120), 2); f[i] = c1_tobf(c1_bf(x)*c1_bf(y)); }
    add(s, p, "gatef", f, E*10240); free(f);
    /* experts: TP8 slice lo = rank * 288 (2304 / 8 = 288) */
    const size_t lo = (size_t)rank * 288;
    uint8_t *sh = mem(2400*2176);
    c1_pack_shared(sh, get(2304*5120, "%s.ffn.shared_experts.w1.weight", b), get(72*160, "%s.ffn.shared_experts.w1.scale", b), get(2304*5120, "%s.ffn.shared_experts.w3.weight", b),
                   get(72*160, "%s.ffn.shared_experts.w3.scale", b), get(5120*2304, "%s.ffn.shared_experts.w2.weight", b), get(160*72, "%s.ffn.shared_experts.w2.scale", b), lo);
    add(s, p, "shplane", sh, 2400*2176); free(sh);
    static const struct { const char *k; size_t n; } e_[4] = {{"mw13", 768*2560}, {"ms13", 24*5120}, {"mw2", 5120*192}, {"ms2", 160*384}}; C1Buf *eb[4];
    for (int i = 0; i < 4; i++) { char n[24]; snprintf(n, 24, "%s%s", p, e_[i].k); eb[i] = c1_new(s, n, E*e_[i].n, 0); }
    static uint8_t *st[4]; for (int i = 0; i < 4; i++) if (!st[i]) st[i] = mem(384*e_[i].n);
    #pragma omp parallel for schedule(dynamic, 2)
    for (int e = 0; e < (int)E; e++) {
        const uint8_t *v[6]; const char *k[3] = {"w1", "w3", "w2"}; size_t ix = (size_t)e;
        for (int i = 0; i < 3; i++) { v[2*i] = get(i < 2 ? 2304*2560 : 5120*1152, "%s.ffn.experts.%d.%s.weight", b, e, k[i]); v[2*i + 1] = get(i < 2 ? 2304*160 : 5120*72, "%s.ffn.experts.%d.%s.scale", b, e, k[i]); }
        c1_pack_gu(st[0] + ix*e_[0].n, st[1] + ix*e_[1].n, v[0], v[1], v[2], v[3], lo);
        c1_pack_dn(st[2] + ix*e_[2].n, st[3] + ix*e_[3].n, v[4], v[5], lo);
    }
    for (int i = 0; i < 4; i++) c1_put(eb[i], 0, st[i], E*e_[i].n);
    if (l >= 2 && c1_sel(l) == l) {
        { const uint8_t *iqw_ = get(4096*1280, "%s.attn.indexer.wq_b.weight", b);
          add(s, p, "iqw", iqw_, 4096*1280);
          add_ps(s, p, "iqw_ps", iqw_, 4096, 1280); } add(s, p, "iqws", get(128*40, "%s.attn.indexer.wq_b.scale", b), 128*40);
        add(s, p, "iww", get(32*10240, "%s.attn.indexer.weights_proj.weight", b), 32*10240);
        if (c1_owner(l) == l) {
            const uint8_t *k = get(512*10240, "%s.attn.compressor.wkv.weight", b);
            if (c1_ratio(l) == 2) two(s, p, "cwkv", k, 512*10240, get(512*10240, "%s.attn.compressor.wgate.weight", b), 512*10240); else add(s, p, "cwkv", k, 512*10240);
            float z[1024] = {0}; add(s, p, "cape", z, 4096);
            add(s, p, "cnw", get(1024, "%s.attn.compressor.norm.weight", b), 1024);
            add(s, p, "cwk", get(128*1024, "%s.attn.indexer.wk.weight", b), 128*1024); add(s, p, "cknw", get(256, "%s.attn.indexer.k_norm.weight", b), 256);
        }
    }
}
void c1_weights(C1State *s, const char *dir, int nl, int draft) {
    const int rank = s->rank;
    if (rank < 0 || rank >= C1_TP) c1_die("invalid TP8 rank %d", rank);
    if (!nten) open_model(dir);
    if (s->loaded || nl < 1 || nl > C1_NL) c1_die("weights of %d layers", nl);
    for (int l = 0; l < nl; l++) { layer(s, l); }
    for (int l = 0; l <= nl && l < C1_NL; l++) front(s, l);
    if (draft) for (int l = C1_NL; l < C1_NLT; l++) { layer(s, l); front(s, l); }
    s->loaded = nl; s->draft = draft;
    /* Engram layers 1 & 14: TP8 owns HPR = 24 / 8 = 3 columns per rank (rank*3 .. rank*3 + 2). */
    const int hpr = 24 / C1_TP;
    for (int i = 0; i < 2; i++) {
        int l = i ? 14 : 1; char p[16]; snprintf(p, 16, "L%d.", l);
        add(s, p, "engw", get((size_t)25600*6144, "layers.%d.engram.wkv.weight", l), (size_t)25600*6144); add(s, p, "engws", get(800*192, "layers.%d.engram.wkv.scale", l), 800*192);
        const uint8_t *a = get(4*10240, "layers.%d.engram.q_weight", l), *b = get(4*10240, "layers.%d.engram.k_weight", l); float *g = mem(4*5120*4);
        for (size_t k = 0; k < 4*5120; k++) { uint16_t x, y; memcpy(&x, a + 2*k, 2); memcpy(&y, b + 2*k, 2); g[k] = c1_bf(x)*c1_bf(y); }
        add(s, p, "enggw", g, 4*5120*4); free(g);
        int64_t w[64]; c1_get(w, c1_find(s, "englook"), (size_t)i*512, 512);
        int64_t row0 = w[28 + rank * hpr];
        size_t rows = 0; for (int c = 0; c < hpr; c++) rows += (size_t)w[4 + rank * hpr + c];
        if (rows < 10000000 || rows > 120000000) c1_die("table columns of layer %d r%d: %zu rows", l, rank, rows);
        const uint8_t *tw = get((size_t)(row0 + (int64_t)rows)*256, "layers.%d.engram.embed.weight", l);
        const uint8_t *ts = get((size_t)(row0 + (int64_t)rows)*8, "layers.%d.engram.embed.scale", l);
        char hn[24]; snprintf(hn, sizeof hn, "L%d.engemb", l); uint8_t *hw = c1_host(s, hn, rows*256);
        snprintf(hn, sizeof hn, "L%d.engemb_s", l); uint8_t *hs = c1_host(s, hn, rows*8);
        memset(hs, 0xFF, rows*8); int64_t snap[C1_ACTIVE][4]; c1_get(snap, c1_find(s, "snapshot"), 0, sizeof snap);
        for (int r = 0; r < C1_ACTIVE; r++) for (int c = 0; c < hpr; c++) {
            int col = rank * hpr + c;
            uint64_t h = 0; int stop = 0; for (int k = 0; k <= col/8 + 1; k++) { stop |= snap[r][k] == -1; h ^= (uint64_t)(stop ? w[52] : snap[r][k])*(uint64_t)w[k]; }
            int64_t grow = (int64_t)h % w[4 + col]; if (grow < 0) grow += w[4 + col];
            grow += w[28 + col];
            int64_t lrow = grow - row0;
            if (lrow < 0 || (size_t)lrow >= rows) c1_die("negative/oob engram row %lld (r%d col%d)", (long long)lrow, rank, col);
            memcpy(hw + (size_t)lrow*256, tw + (size_t)grow*256, 256);
            memcpy(hs + (size_t)lrow*8, ts + (size_t)grow*8, 8);
        }
        w[53] = row0; w[54] = (int64_t)(uintptr_t)hw; w[55] = (int64_t)(uintptr_t)hs; c1_put(c1_find(s, "englook"), (size_t)i*512, w, 512);
    }
    const uint8_t *em = get((size_t)129280*10240, "embed.weight"); add(s, "", "emb", em, (size_t)129280*10240); add(s, "", "noise", em + (size_t)128799*10240, 10240);
    /* Vocab sharded across TP8: 129280 / 8 = 16160 rows = 1010 tiles per rank */
    const uint16_t *hd = (const uint16_t *)(const void *)(get((size_t)129280*10240, "head.weight") + (size_t)rank * 16160 * 10240); uint16_t *ha = NULL;
    if ((uintptr_t)hd & 1) { ha = mem((size_t)16160*10240); memcpy(ha, hd, (size_t)16160*10240); hd = ha; }
    uint8_t *ht = mem((size_t)1010*40*2112);
    #pragma omp parallel for schedule(static)
    for (size_t t = 0; t < 1010; t++) c1_pack_head(ht, hd, t);
    add(s, "", "hw", ht, (size_t)1010*40*2112); free(ht); free(ha);
    add(s, "", "mw1", get(129280*512, "mtp.2.markov_head.embed.weight"), 129280*512);
    add(s, "", "mw2", get(129280*512, "mtp.2.markov_head.head.weight") + (size_t)rank * 16160 * 512, 16160*512);
    add(s, "", "norm", get(10240, "norm.weight"), 10240); add(s, "", "dnorm", get(10240, "mtp.2.norm.weight"), 10240);
    add(s, "", "mpw", get(5120*15360, "mtp.0.main_proj.weight"), 5120*15360); add(s, "", "mps", get(160*480, "mtp.0.main_proj.scale"), 160*480); add(s, "", "mnw", get(10240, "mtp.0.main_norm.weight"), 10240);
    for (int j = 0; j < 3; j++) { char p[8]; snprintf(p, 8, "%d", j);
        add(s, "wkv", p, get(512*5120, "mtp.%d.attn.wkv.weight", j), 512*5120); add(s, "wks", p, get(16*160, "mtp.%d.attn.wkv.scale", j), 16*160); add(s, "knw", p, get(1024, "mtp.%d.attn.kv_norm.weight", j), 1024); }
}
