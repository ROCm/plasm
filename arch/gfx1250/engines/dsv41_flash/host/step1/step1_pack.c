// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Loads the weights of ranks 0 .. 3: first every tensor is looked up and every buffer is asked for, then threads pack and write.
 * Layers are done in file order and an expert for all ranks at once, so that a tensor is read from disk one time only. */
#define _GNU_SOURCE
#include "step1_pack.h"
#include "c1_pack.h"
#include <dirent.h>
#include <fcntl.h>
#include <immintrin.h>
#include <omp.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
extern const char *const step1_pack_l_names[C1_L_COUNT];
enum { NL = 40, ACT = 768, HID = 5120, STAGE = HID*2048, CHUNK = 16 << 20, HEAD_T = 101, ROPE_R = 65536 };
/* The share of a rank goes by its step rank, SRANK. */
#if STEP1_TP == 8
#define SRANK(p, r) ((size_t)(p)->o->rank0 + (size_t)(r))
#else
#define SRANK(p, r) ((size_t)(r))
#endif
enum { FCOL = C1_FFN_COLS, FPAD = C1_FFN_PAD, SHU = FCOL*5 + 320*((FCOL + 127)/128), HT = C1_HEAD_TILES, HR = C1_HEAD_ROWS };
enum { RAW, HOST, COLS, F32, HILO, GATEF, SHARED, EXPERT, HEAD, EGATE, ZERO, ROPE, TILE };
typedef struct { char *name; const uint8_t *p; size_t n; } Ten;
typedef struct { void *m; size_t n; } Map;
typedef struct { int kind, rank, draft; uint64_t d[4]; const uint8_t *s[6]; size_t n, a, b; } Job;
typedef struct {
    const Step1PackOpt *o; int dry, bad, nl; unsigned ranks; char *err; size_t cap;
    Ten *ten; size_t nten, cten; Map *map; size_t nmap; Job *job; size_t njob, cjob; uint64_t dev[4]; size_t tiled[2], ntiled[2];
} P;
static void fail(P *p, const char *fmt, ...) __attribute__((format(printf, 2, 3)));
static void fail(P *p, const char *fmt, ...) {                                               /* the first error is kept; safe in threads */
    if (__atomic_fetch_add(&p->bad, 1, __ATOMIC_SEQ_CST)) return;
    va_list a; va_start(a, fmt); if (p->err && p->cap) vsnprintf(p->err, p->cap, fmt, a); va_end(a);
}
static void say(P *p, const char *fmt, ...) __attribute__((format(printf, 2, 3)));
static void say(P *p, const char *fmt, ...) { char t[256]; va_list a; if (!p->o->log) return; va_start(a, fmt); vsnprintf(t, sizeof t, fmt, a); va_end(a); p->o->log(t); }
int step1_pack_key(const char *n) { for (int i = 0; i < C1_L_COUNT; i++) if (!strcmp(step1_pack_l_names[i], n)) return i; return -1; }

/* ---- checkpoint ---- */
static int cmp(const void *a, const void *b) { return strcmp(((const Ten *)a)->name, ((const Ten *)b)->name); }
static void one_file(P *p, const char *path) {
    int fd = open(path, O_RDONLY); struct stat st; uint64_t h; if (fd < 0) { fail(p, "cannot open %s", path); return; }
    if (fstat(fd, &st) || st.st_size < 8) { fail(p, "%s is too short", path); close(fd); return; }
    uint8_t *m = mmap(NULL, (size_t)st.st_size, PROT_READ, MAP_SHARED, fd, 0); close(fd); if (m == MAP_FAILED) { fail(p, "cannot map %s", path); return; }
    Map *nm = realloc(p->map, (p->nmap + 1)*sizeof *nm); if (!nm) { munmap(m, (size_t)st.st_size); fail(p, "host memory"); return; }
    p->map = nm; p->map[p->nmap++] = (Map){m, (size_t)st.st_size};
    memcpy(&h, m, 8); if (h > (uint64_t)st.st_size - 8) { fail(p, "header of %s", path); return; }
    char *j = malloc(h + 1); if (!j) { fail(p, "host memory"); return; } memcpy(j, m + 8, h); j[h] = 0;
    for (char *q = j; (q = strstr(q, "\"data_offsets\"")); ) {                              /* the name is the key of the object around it */
        unsigned long long a, b; char *o = strchr(q, '['); if (!o || sscanf(o, "[ %llu , %llu", &a, &b) != 2 || a > b || b > (uint64_t)st.st_size - 8 - h) { fail(p, "%s is cut off or its header is damaged", path); break; }
        char *s = q; while (s > j && *s != '{') s--;
        char *z = s; while (z > j && *z != '"') z--;
        char *y = z > j ? z - 1 : j; while (y > j && *y != '"') y--;
        if (p->nten == p->cten) { size_t c = p->cten ? 2*p->cten : 1 << 17; Ten *t = realloc(p->ten, c*sizeof *t); if (!t) { fail(p, "host memory"); break; } p->ten = t; p->cten = c; }
        char *n = strndup(y + 1, (size_t)(z - y - 1)); if (!n) { fail(p, "host memory"); break; }
        p->ten[p->nten++] = (Ten){n, m + 8 + h + a, b - a}; q = o;
    }
    free(j);
}
static void open_model(P *p) {
    DIR *d = p->o->model_dir ? opendir(p->o->model_dir) : NULL; struct dirent *e; if (!d) { fail(p, "no folder %s", p->o->model_dir ? p->o->model_dir : "(null)"); return; }
    while (!p->bad && (e = readdir(d))) { size_t L = strlen(e->d_name); char t[4096]; if (L < 12 || strcmp(e->d_name + L - 12, ".safetensors")) continue; snprintf(t, sizeof t, "%s/%s", p->o->model_dir, e->d_name); one_file(p, t); }
    closedir(d); if (!p->nten) fail(p, "no tensors in %s", p->o->model_dir); else qsort(p->ten, p->nten, sizeof *p->ten, cmp);
    for (size_t i = 1; i < p->nten; i++) if (!strcmp(p->ten[i - 1].name, p->ten[i].name)) { fail(p, "tensor %s is in two files", p->ten[i].name); return; }
}
static const uint8_t *get(P *p, size_t bytes, const char *fmt, ...) __attribute__((format(printf, 3, 4)));
static const uint8_t *get(P *p, size_t bytes, const char *fmt, ...) {
    char n[128]; va_list a; va_start(a, fmt); vsnprintf(n, sizeof n, fmt, a); va_end(a);
    Ten k = {n, NULL, 0}, *t = p->nten ? bsearch(&k, p->ten, p->nten, sizeof *p->ten, cmp) : NULL;
    if (!t) { fail(p, "tensor %s is not in the checkpoint", n); return NULL; }
    if (t->n != bytes) { fail(p, "tensor %s has %zu bytes, expected %zu", n, t->n, bytes); return NULL; }
    return t->p;
}

/* ---- plan ---- */
static uint64_t room(P *p, int r, uint64_t *va, uint64_t *sz, size_t bytes, const char *name) {   /* device memory for one output */
    if (p->bad) return 0;
    p->dev[r] += bytes; if (p->dry) return 0;
    void *d = p->o->mem.alloc(p->o->mem.ctx, r, bytes, name); if (!d) { fail(p, "rank %d: no device memory for %s, %zu bytes", r, name, bytes); return 0; }
    if ((uintptr_t)d & 255) { fail(p, "rank %d: address of %s is not on 256 bytes", r, name); return 0; }
    *va = (uint64_t)(uintptr_t)d; *sz = bytes; return *va;
}
static Job *job(P *p, int kind, int rank) {
    static Job none; if (p->njob == p->cjob) { size_t c = p->cjob ? 2*p->cjob : 1 << 16; Job *j = realloc(p->job, c*sizeof *j); if (!j) { fail(p, "host memory"); none = (Job){0}; return &none; } p->job = j; p->cjob = c; }
    Job *j = &p->job[p->njob++]; *j = (Job){.kind = kind, .rank = rank}; return j;
}
static void raw(P *p, int kind, int r, uint64_t d, const uint8_t *s, size_t n) {
    if (!p->bad) for (size_t o = 0; o < n; o += CHUNK) { Job *j = job(p, kind, r); j->d[0] = d + o; j->s[0] = s + o; j->n = n - o < CHUNK ? n - o : CHUNK; }
}
typedef struct { P *p; Step1PackRank *w; int r, l; char b[32]; } At;                         /* one layer of one rank */
static uint64_t key(At *a, const char *k, size_t bytes) { char n[40]; int i = step1_pack_key(k); snprintf(n, sizeof n, "L%d.%s", a->l, k); return room(a->p, a->r, &a->w->va.layer_w[a->l][i], &a->w->bytes.layer_w[a->l][i], bytes, n); }
#define G(bytes, name) get(p, bytes, "%s." name, a->b)
static void copy(At *a, const char *k, const uint8_t *s, size_t n) { raw(a->p, RAW, a->r, key(a, k, n), s, n); }
static void two(At *a, const char *k, const uint8_t *x, size_t nx, const uint8_t *y, size_t ny) { uint64_t d = key(a, k, nx + ny); raw(a->p, RAW, a->r, d, x, nx); raw(a->p, RAW, a->r, d + nx, y, ny); }
static void cols(At *a, const char *k, const uint8_t *s, size_t rows, size_t row, size_t from, size_t n) { Job *j; uint64_t d = key(a, k, rows*n); if (a->p->bad) return; j = job(a->p, COLS, a->r); j->d[0] = d; j->s[0] = s + from; j->n = rows; j->a = row; j->b = n; }
/* one weight [N][K], the rows from x (stride row) and, for wqkv, y: preshuffled or as before. Whole 16-row bands, so two parts are two jobs. */
static int shuf(const At *a) { return a->l < NL ? a->p->o->tile16 : a->p->o->draft_tile16; }
static void tile(At *a, uint64_t d, const uint8_t *s, size_t rows, size_t row, size_t n) { if (a->p->bad) return; Job *j = job(a->p, TILE, a->r); j->draft = a->l >= NL; j->d[0] = d; j->s[0] = s; j->n = rows; j->a = row; j->b = n; }
static void weight(At *a, const char *k, const uint8_t *s, size_t rows, size_t row, size_t n) { uint64_t d = key(a, k, rows*n); a->p->ntiled[a->l >= NL]++; tile(a, d, s, rows, row, n); }
static void f32(At *a, const char *k, const uint8_t *s, size_t n, size_t pad) { uint64_t d = key(a, k, pad*4); if (a->p->bad) return; Job *j = job(a->p, F32, a->r); j->d[0] = d; j->s[0] = s; j->a = n; j->n = pad; }
static void hyper(At *a, const char *pre, const char *kind) {                                /* residual mix: f32 = hi + lo, both bf16 */
    P *p = a->p; char h[8], l[8], s[8], b[8]; snprintf(h, 8, "%sfnh", pre); snprintf(l, 8, "%sfnl", pre); snprintf(s, 8, "%shsc", pre); snprintf(b, 8, "%shbs", pre);
    const uint8_t *f = get(p, 24*20480*4, "%s.hc_%s_fn", a->b, kind); uint64_t dh = key(a, h, 128*HID*2), dl = key(a, l, 128*HID*2);
    if (!p->bad) { Job *j = job(p, HILO, a->r); j->d[0] = dh; j->d[1] = dl; j->s[0] = f; }
    copy(a, s, get(p, 12, "%s.hc_%s_scale", a->b, kind), 12); copy(a, b, get(p, 96, "%s.hc_%s_base", a->b, kind), 96);
}
static void front(At *a) { P *p = a->p; hyper(a, "a", "attn"); copy(a, "anw", G(2*HID, "attn_norm.weight"), 2*HID); }
static int ratio(int l) { return l < 2 || l >= NL ? 0 : l < 20 ? 2 : 1; }
static int owner(int l) { return l < 8 ? 2 : l < 14 ? 8 : l < 20 ? 14 : 20; }
static int chooser(int l) { return l < 24 ? owner(l) : l < 28 ? 24 : l < 32 ? 28 : l < 36 ? 32 : 36; }
static void layer(At *a) {
    P *p = a->p; const size_t sr = SRANK(p, a->r), r = sr, E = a->l < NL ? 384 : 128, dv = STEP1_TP/4;
    /* attention: q_lora rows then kv rows, whole; the heads, output groups and columns of the last projection */
    const uint8_t *qa = G(1280*HID, "attn.wq_a.weight"), *kv = G(512*HID, "attn.wkv.weight");
    if (!shuf(a)) two(a, "wqkv", qa, 1280*HID, kv, 512*HID);
    else { uint64_t dk = key(a, "wqkv", 1792*HID); p->ntiled[a->l >= NL]++; tile(a, dk, qa, 1280, HID, HID); tile(a, dk + 1280*HID, kv, 512, HID, HID); }
    two(a, "wqkv_s", G(40*160, "attn.wq_a.scale"), 40*160, G(16*160, "attn.wkv.scale"), 16*160);
    const uint8_t *q = G(32768*1280, "attn.wq_b.weight"), *qs = G(1024*40, "attn.wq_b.scale"), *g = G(8192*4096, "attn.wo_a.weight"), *gs = G(256*128, "attn.wo_a.scale"), *k = G(256, "attn.attn_sink");
    if (p->bad) return;
    if (shuf(a)) weight(a, "wqb", q + r*(8192/dv)*1280, 8192/dv, 1280, 1280); else copy(a, "wqb", q + r*(8192/dv)*1280, 8192/dv*1280);
    copy(a, "wqb_s", qs + r*(256/dv)*40, 256/dv*40); if (shuf(a)) weight(a, "woa", g + r*(2048/dv)*4096, 2048/dv, 4096, 4096); else copy(a, "woa", g + r*(2048/dv)*4096, 2048/dv*4096);
    copy(a, "woa_s", gs + r*(64/dv)*128, 64/dv*128); copy(a, "sink", k + r*(64/dv), 64/dv);
    const uint8_t *ob = G(HID*8192, "attn.wo_b.weight"); if (shuf(a) && !p->bad) weight(a, "wob", ob + r*(2048/dv), HID, 8192, 2048/dv); else cols(a, "wob", ob, HID, 8192, r*(2048/dv), 2048/dv);
    cols(a, "wob_s", G(160*256, "attn.wo_b.scale"), 160, 256, r*(64/dv), 64/dv);
    f32(a, "qnw", G(2560, "attn.q_norm.weight"), 1280, 1792); f32(a, "kvnw", G(1024, "attn.kv_norm.weight"), 512, 512);
    /* FFN front and router; gatef = router rows with the FFN norm folded in */
    hyper(a, "", "ffn"); const uint8_t *nw = G(2*HID, "ffn_norm.weight"), *gt = G(E*2*HID, "ffn.gate.weight");
    copy(a, "nw", nw, 2*HID); copy(a, "gate", gt, E*2*HID); copy(a, "gbias", G(E*4, "ffn.gate.bias"), E*4);
    uint64_t d = key(a, "gatef", E*2*HID); if (!p->bad) { Job *j = job(p, GATEF, a->r); j->d[0] = d; j->s[0] = gt; j->s[1] = nw; j->n = E*HID; }
    /* experts: FCOL intermediate columns */
    d = key(a, "shplane", (size_t)SHU*2176); const uint8_t *s[6] = {G(2304*HID, "ffn.shared_experts.w1.weight"), G(72*160, "ffn.shared_experts.w1.scale"), G(2304*HID, "ffn.shared_experts.w3.weight"),
        G(72*160, "ffn.shared_experts.w3.scale"), G(HID*2304, "ffn.shared_experts.w2.weight"), G(160*72, "ffn.shared_experts.w2.scale")};
    if (!p->bad) { Job *j = job(p, SHARED, a->r); j->d[0] = d; memcpy(j->s, s, sizeof s); j->a = sr*FCOL; }
    key(a, "mw13", E*(2*FPAD)*2560); key(a, "ms13", E*(FPAD/16)*5120); key(a, "mw2", E*5120*(FPAD/2)); key(a, "ms2", E*160*FPAD);
    if (a->l >= 2 && a->l < NL && chooser(a->l) == a->l) {
        const uint8_t *iq = G(4096*1280, "attn.indexer.wq_b.weight"); if (shuf(a)) weight(a, "iqw", iq, 4096, 1280, 1280); else copy(a, "iqw", iq, 4096*1280);
        copy(a, "iqws", G(128*40, "attn.indexer.wq_b.scale"), 128*40); copy(a, "iww", G(32*2*HID, "attn.indexer.weights_proj.weight"), 32*2*HID);
        if (owner(a->l) == a->l) {
            const uint8_t *c = G(512*2*HID, "attn.compressor.wkv.weight");
            if (ratio(a->l) == 2) two(a, "cwkv", c, 512*2*HID, G(512*2*HID, "attn.compressor.wgate.weight"), 512*2*HID); else copy(a, "cwkv", c, 512*2*HID);
            d = key(a, "cape", 4096); if (!p->bad) { Job *j = job(p, ZERO, a->r); j->d[0] = d; j->n = 4096; }   /* no position term in the checkpoint */
            copy(a, "cnw", G(1024, "attn.compressor.norm.weight"), 1024); copy(a, "cwk", G(128*1024, "attn.indexer.wk.weight"), 128*1024); copy(a, "cknw", G(256, "attn.indexer.k_norm.weight"), 256);
        }
    }
    if (a->l == 1 || a->l == 14) {                                                           /* whole on every rank: the kernel takes its own columns */
        copy(a, "engw", G((size_t)25600*6144, "engram.wkv.weight"), (size_t)25600*6144); copy(a, "engws", G(800*192, "engram.wkv.scale"), 800*192);
        const uint8_t *x = G(8*HID, "engram.q_weight"), *y = G(8*HID, "engram.k_weight"); d = key(a, "enggw", 16*HID); if (!p->bad) { Job *j = job(p, EGATE, a->r); j->d[0] = d; j->s[0] = x; j->s[1] = y; }
    }
}
static void experts(P *p, Step1PackRank *out, int l, const char *b) {
    const int E = l < NL ? 384 : 128; int k[4] = {step1_pack_key("mw13"), step1_pack_key("ms13"), step1_pack_key("mw2"), step1_pack_key("ms2")}; const size_t n[4] = {2*FPAD*2560, FPAD/16*5120, 5120*(FPAD/2), 160*FPAD};
    for (int e = 0; e < E && !p->bad; e++) {
        const uint8_t *v[6]; static const char *const w[3] = {"w1", "w3", "w2"};
        for (int i = 0; i < 3; i++) { v[2*i] = get(p, i < 2 ? 2304*2560 : 5120*1152, "%s.ffn.experts.%d.%s.weight", b, e, w[i]); v[2*i + 1] = get(p, i < 2 ? 2304*160 : 5120*72, "%s.ffn.experts.%d.%s.scale", b, e, w[i]); }
        for (int r = 0; r < 4 && !p->bad; r++) if (p->ranks >> r & 1) { Job *j = job(p, EXPERT, r); memcpy(j->s, v, sizeof v); j->a = SRANK(p, r)*FCOL; for (int i = 0; i < 4; i++) j->d[i] = out[r].va.layer_w[l][k[i]] + (uint64_t)e*n[i]; }
    }
}
static const struct { int64_t mult[4]; int size[24]; } hash[2] = {                           /* n-gram hash of layers 1 and 14; column sizes minus 16,000,000 */
    {{76632096046245, 4839876093313, 35959672319349, 73987337458391}, {57, 79, 81, 97, 121, 129, 133, 183, 189, 207, 211, 253, 277, 289, 307, 321, 339, 381, 393, 399, 403, 409, 447, 463}},
    {{67716810739261, 51510806800915, 30921347202721, 82619226485591}, {477, 487, 499, 507, 511, 573, 609, 627, 667, 669, 693, 697, 711, 729, 759, 769, 781, 799, 813, 819, 841, 877, 879, 889}}};
static void shared_tables(P *p, Step1PackRank *out) {
    uint64_t va[2][2] = {{0}}, sz[2][2] = {{0}}; const int own = p->o->eng_table_w[0] || p->o->eng_table_w[1] || p->o->eng_table_s[0] || p->o->eng_table_s[1];
    for (int i = 0; i < 2 && !p->bad; i++) {
        int l = i ? 14 : 1; int64_t rows = 0, off[24]; for (int c = 0; c < 24; c++) { off[c] = rows; rows += 16000000 + hash[i].size[c]; }
        for (int k = 0; k < 2 && !p->bad; k++) {
            const size_t n = (size_t)rows*(k ? 8 : 256); const void *t = k ? p->o->eng_table_s[i] : p->o->eng_table_w[i]; sz[i][k] = n;
            if (own) { size_t h = k ? p->o->eng_table_s_bytes[i] : p->o->eng_table_w_bytes[i]; if (!t || h != n) fail(p, "Engram table of layer %d: %s of %zu bytes given, %zu needed", l, k ? "scales" : "weights", t ? h : 0, n); va[i][k] = (uint64_t)(uintptr_t)t; continue; }
            const uint8_t *s = get(p, n, k ? "layers.%d.engram.embed.scale" : "layers.%d.engram.embed.weight", l); if (p->bad || p->dry) continue;
            void *h = p->o->mem.alloc_host ? p->o->mem.alloc_host(p->o->mem.ctx, n, k ? "eng_table_s" : "eng_table_w") : NULL; if (!h) { fail(p, "Engram table of layer %d: not given and no host memory for %zu bytes", l, n); break; }
            va[i][k] = (uint64_t)(uintptr_t)h; raw(p, HOST, -1, va[i][k], s, n);
        }
        for (int r = 0; r < 4; r++) if (p->ranks >> r & 1) {
            Step1PackRank *w = &out[r]; w->va.eng_table_w[i] = va[i][0]; w->va.eng_table_s[i] = va[i][1]; w->bytes.eng_table_w[i] = sz[i][0]; w->bytes.eng_table_s[i] = sz[i][1]; w->eng_pad_id[i] = 2;
            memcpy(w->eng_mult[i], hash[i].mult, sizeof hash[i].mult); memcpy(w->eng_offsets[i], off, sizeof off); for (int c = 0; c < 24; c++) w->eng_primes[i][c] = 16000000 + hash[i].size[c];
        }
    }
}
static void singles(P *p, Step1PackRank *w, int r) {
    const size_t V = 129280, H2 = 2*HID; const uint8_t *em = get(p, V*H2, "embed.weight"), *hd = get(p, V*H2, "head.weight"), *m2 = get(p, V*512, "mtp.2.markov_head.head.weight"); if (p->bad) return;
#define ONE(f, s, n) NAMED(f, #f, s, n)
#define NAMED(f, name, s, n) do { const uint8_t *s_ = (s); size_t n_ = (n); raw(p, RAW, r, room(p, r, &w->va.f, &w->bytes.f, n_, name), s_, n_); } while (0)
    ONE(emb, em, V*H2); ONE(noise, em + (size_t)128799*H2, H2); ONE(mw1, get(p, V*512, "mtp.2.markov_head.embed.weight"), V*512); ONE(mw2, m2 + SRANK(p, r)*HR*512, (size_t)HR*512);
    uint64_t d = room(p, r, &w->va.hw, &w->bytes.hw, (size_t)HT*40*2112, "hw"); if (!p->bad) for (size_t t = 0; t < HT; t += HEAD_T) { Job *j = job(p, HEAD, r); j->d[0] = d + t*40*2112; j->s[0] = hd + (SRANK(p, r)*HR + t*16)*H2; j->n = HEAD_T; }
    ONE(norm, get(p, H2, "norm.weight"), H2); ONE(dnorm, get(p, H2, "mtp.2.norm.weight"), H2);
    ONE(mpw, get(p, HID*15360, "mtp.0.main_proj.weight"), HID*15360); ONE(mps, get(p, 160*480, "mtp.0.main_proj.scale"), 160*480); ONE(mnw, get(p, H2, "mtp.0.main_norm.weight"), H2);
    for (int i = 0; i < 3; i++) {
        static const char *const nm[3][3] = {{"wkv0", "wks0", "knw0"}, {"wkv1", "wks1", "knw1"}, {"wkv2", "wks2", "knw2"}};
        NAMED(wkv[i], nm[i][0], get(p, 512*HID, "mtp.%d.attn.wkv.weight", i), 512*HID); NAMED(wks[i], nm[i][1], get(p, 16*160, "mtp.%d.attn.wkv.scale", i), 16*160); NAMED(knw[i], nm[i][2], get(p, 1024, "mtp.%d.attn.kv_norm.weight", i), 1024);
    }
    w->rope_rows = p->o->rope_rows;
    for (int g = 0; g < 2; g++) {
        const size_t n = p->o->rope_rows*64; uint64_t c = room(p, r, g ? &w->va.rope_global_cos : &w->va.rope_window_cos, g ? &w->bytes.rope_global_cos : &w->bytes.rope_window_cos, n, g ? "rope_global_cos" : "rope_window_cos"),
                       s = room(p, r, g ? &w->va.rope_global_sin : &w->va.rope_window_sin, g ? &w->bytes.rope_global_sin : &w->bytes.rope_window_sin, n, g ? "rope_global_sin" : "rope_window_sin");
        if (!p->bad) for (size_t t = 0; t < p->o->rope_rows; t += ROPE_R) { Job *j = job(p, ROPE, r); j->d[0] = c + t*64; j->d[1] = s + t*64; j->a = t; j->n = p->o->rope_rows - t < ROPE_R ? p->o->rope_rows - t : ROPE_R; j->b = (size_t)g; }
    }
}
static void plan(P *p, Step1PackRank *out) {
    for (int l = 0; l < STEP1_PACK_LAYERS && !p->bad; l++) {
        if (l >= NL ? p->o->no_draft : l > p->nl) continue;
        char b[32]; if (l < NL) snprintf(b, sizeof b, "layers.%d", l); else snprintf(b, sizeof b, "mtp.%d", l - NL);
        const int full = l >= NL || l < p->nl;                                               /* the layer after a short stack: only its front */
        for (int r = 0; r < 4; r++) if (p->ranks >> r & 1) { At a = {p, &out[r], r, l, ""}; memcpy(a.b, b, sizeof b); if (full) layer(&a); if (!p->bad) front(&a); }
        if (full) experts(p, out, l, b);
    }
    for (int r = 0; r < 4 && !p->bad; r++) if (p->ranks >> r & 1) singles(p, &out[r], r);
    if (!p->bad) shared_tables(p, out);
}

/* ---- pack ---- */
static void angles(float f[32], int global) {                                                /* theta 10,000; or 160,000 with 16 x stretching of the slow ones */
    const float base = global ? 160000.f : 10000.f; float lo = 0, hi = 0;
    if (global) { const double k = 64/(2*log(160000.)), a = floor(k*log(65536/(32*2*M_PI))), b = ceil(k*log(65536/(1*2*M_PI))); lo = (float)(a < 0 ? 0 : a); hi = (float)(b > 63 ? 63 : b); }
    for (int i = 0; i < 32; i++) { float v = 1.f/powf(base, (float)(2*i)/64.f); if (global) { float d = hi - lo, s = ((float)i - lo)/(d > 1e-3f ? d : 1e-3f); s = 1.f - (s < 0 ? 0 : s > 1 ? 1 : s); v = v/16.f*(1.f - s) + v*s; } f[i] = v; }
}
typedef struct { uint64_t d; const void *s; size_t n; } Out;
static int pack(const Job *j, uint8_t *t, Out o[4]) {                                        /* what to write, from t or straight from the file */
    uint16_t x, y;
    switch (j->kind) {
    case RAW: case HOST: o[0] = (Out){j->d[0], j->s[0], j->n}; return 1;
    case ZERO: memset(t, 0, j->n); o[0] = (Out){j->d[0], t, j->n}; return 1;
    case TILE: for (size_t i = 0; i < j->n/16; i++) for (size_t k = 0; k < j->b/16; k++) for (size_t y_ = 0; y_ < 16; y_++) memcpy(t + ((i*(j->b/16) + k)*16 + y_)*16, j->s[0] + (i*16 + y_)*j->a + k*16, 16);
        o[0] = (Out){j->d[0], t, j->n*j->b}; return 1;
    case COLS: for (size_t i = 0; i < j->n; i++) memcpy(t + i*j->b, j->s[0] + i*j->a, j->b); o[0] = (Out){j->d[0], t, j->n*j->b}; return 1;
    case F32: for (size_t i = 0; i < j->n; i++) { float f = 0; if (i < j->a) { memcpy(&x, j->s[0] + 2*i, 2); f = c1_bf(x); } memcpy(t + 4*i, &f, 4); } o[0] = (Out){j->d[0], t, 4*j->n}; return 1;
    case HILO: { uint16_t *h = (uint16_t *)(void *)t, *l = h + 128*HID; memset(t, 0, 4*128*HID);
        for (size_t i = 0; i < 24*20480; i++) { float f; memcpy(&f, j->s[0] + 4*i, 4); h[i] = c1_tobf(f); l[i] = c1_tobf(f - c1_bf(h[i])); }
        o[0] = (Out){j->d[0], h, 128*HID*2}; o[1] = (Out){j->d[1], l, 128*HID*2}; return 2; }
    case GATEF: for (size_t i = 0; i < j->n; i++) { memcpy(&x, j->s[0] + 2*i, 2); memcpy(&y, j->s[1] + 2*(i%HID), 2); ((uint16_t *)(void *)t)[i] = c1_tobf(c1_bf(x)*c1_bf(y)); } o[0] = (Out){j->d[0], t, 2*j->n}; return 1;
    case EGATE: for (size_t i = 0; i < 4*HID; i++) { memcpy(&x, j->s[0] + 2*i, 2); memcpy(&y, j->s[1] + 2*i, 2); ((float *)(void *)t)[i] = c1_bf(x)*c1_bf(y); } o[0] = (Out){j->d[0], t, 16*HID}; return 1;
    case SHARED: c1_pack_shared(t, j->s[0], j->s[1], j->s[2], j->s[3], j->s[4], j->s[5], j->a); o[0] = (Out){j->d[0], t, (size_t)SHU*2176}; return 1;
    case EXPERT: { uint8_t *b = t + 2*FPAD*2560, *c = b + FPAD/16*5120, *d = c + 5120*(FPAD/2); c1_pack_gu(t, b, j->s[0], j->s[1], j->s[2], j->s[3], j->a); c1_pack_dn(c, d, j->s[4], j->s[5], j->a);
        o[0] = (Out){j->d[0], t, 2*FPAD*2560}; o[1] = (Out){j->d[1], b, FPAD/16*5120}; o[2] = (Out){j->d[2], c, 5120*(FPAD/2)}; o[3] = (Out){j->d[3], d, 160*FPAD}; return 4; }
    case HEAD: { static __thread uint16_t *w; if (!w && !(w = malloc((size_t)16*2*HID))) return -1;     /* the file may not be on two bytes */
        for (size_t i = 0; i < j->n; i++) { memcpy(w, j->s[0] + i*16*2*HID, (size_t)16*2*HID); c1_pack_head(t + i*40*2112, w, 0); } o[0] = (Out){j->d[0], t, j->n*40*2112}; return 1; }
    case ROPE: { float f[32]; uint16_t *c = (uint16_t *)(void *)t, *s = c + 32*ROPE_R; angles(f, (int)j->b);
        for (size_t i = 0; i < j->n; i++) for (int k = 0; k < 32; k++) { float v = (float)(j->a + i)*f[k]; c[i*32 + (size_t)k] = c1_tobf(cosf(v)); s[i*32 + (size_t)k] = c1_tobf(sinf(v)); }
        o[0] = (Out){j->d[0], c, j->n*64}; o[1] = (Out){j->d[1], s, j->n*64}; return 2; }
    }
    return -1;
}
/* a TILE job's bytes as the device holds them against the file, by the address rule of the kernels (attention.py ld_ps_base / ld_ps_at: row band n0, K step ks of 128 bytes,
 * lane, 32-byte part c). t: host room for them; the memory may be write combined, so it is read in whole lines. */
__attribute__((target("avx512f"))) static size_t tile_bad(const Job *j, uint8_t *t) {
    const size_t n = j->n*j->b; const uint8_t *d = (const uint8_t *)(uintptr_t)j->d[0]; size_t bad = 0; if (((uintptr_t)d | (uintptr_t)t | n) & 63) return n;
    _mm_mfence(); for (size_t i = 0; i < n; i += 64) _mm512_store_si512((void *)(t + i), _mm512_stream_load_si512((void *)(uintptr_t)(d + i)));
    for (size_t n0 = 0; n0 < j->n; n0 += 16) for (size_t ks = 0; ks < j->b/128; ks++) for (size_t lane = 0; lane < 32; lane++) for (size_t c = 0; c < 4; c++)
        bad += memcmp(t + ((n0/16)*(j->b/128) + ks)*2048 + (lane/16)*256 + (lane%16)*16 + 512*c, j->s[0] + (n0 + lane%16)*j->a + ks*128 + (lane/16)*16 + c*32, 16) != 0;
    return bad;
}
static void put(P *p, const Job *j, const Out *o, int n, uint8_t *t) {
    if (n < 0) { fail(p, "host memory"); return; }
    for (int i = 0; i < n && !__atomic_load_n(&p->bad, __ATOMIC_RELAXED); i++) {      /* another writer may have failed */
        if (j->kind == HOST) { memcpy((void *)(uintptr_t)o[i].d, o[i].s, o[i].n); continue; }
        if (p->o->mem.write(p->o->mem.ctx, j->rank, (void *)(uintptr_t)o[i].d, o[i].s, o[i].n)) fail(p, "rank %d: write of %zu bytes to %p failed", j->rank, o[i].n, (void *)(uintptr_t)o[i].d);
    }
    if (j->kind == TILE && !__atomic_load_n(&p->bad, __ATOMIC_RELAXED)) {
        const size_t b = tile_bad(j, t); if (b) fail(p, "rank %d: preshuffled weight at %p: %zu parts read back differ from the checkpoint", j->rank, (void *)(uintptr_t)j->d[0], b);
        __atomic_fetch_add(&p->tiled[j->draft], j->n*j->b, __ATOMIC_RELAXED);
    }
}
static void work(P *p) {
    const int nt = p->o->threads > 0 ? p->o->threads : omp_get_max_threads(); size_t done = 0, sum = 0, all = 0; struct timespec a, b; clock_gettime(CLOCK_MONOTONIC, &a);
    const size_t room_ = (p->o->tile16 || p->o->draft_tile16) ? 2*(size_t)STAGE : STAGE; uint8_t *t = NULL; if (posix_memalign((void **)&t, 4096, (size_t)nt*room_)) { fail(p, "host memory"); return; }
    if (p->o->mem.write_threads) {
        #pragma omp parallel for num_threads(nt) schedule(dynamic, 1) reduction(+: sum)
        for (size_t i = 0; i < p->njob; i++) {
            Out o[4]; if (__atomic_load_n(&p->bad, __ATOMIC_RELAXED)) continue; uint8_t *mine = t + (size_t)omp_get_thread_num()*room_; int n = pack(&p->job[i], mine, o); put(p, &p->job[i], o, n, mine + STAGE); for (int k = 0; k < n; k++) sum += o[k].n;
        }
        all = sum;
    } else {
        Out (*o)[4] = malloc((size_t)nt*sizeof *o); int *n = malloc((size_t)nt*sizeof *n); if (!o || !n) fail(p, "host memory");
        for (done = 0; done < p->njob && !p->bad; done += (size_t)nt) {
            int m = p->njob - done < (size_t)nt ? (int)(p->njob - done) : nt;
            #pragma omp parallel for num_threads(nt) schedule(dynamic, 1)
            for (int i = 0; i < m; i++) n[i] = pack(&p->job[done + (size_t)i], t + (size_t)i*room_, o[i]);
            for (int i = 0; i < m; i++) { put(p, &p->job[done + (size_t)i], o[i], n[i], t + (size_t)i*room_ + STAGE); for (int k = 0; k < n[i]; k++) all += o[i][k].n; }
        }
        free(o); free(n);
    }
    free(t); clock_gettime(CLOCK_MONOTONIC, &b); double s = (double)(b.tv_sec - a.tv_sec) + 1e-9*(double)(b.tv_nsec - a.tv_nsec); if (!p->bad) say(p, "weights written: %.2f GB in %.1f s, %d threads", (double)all/1e9, s, nt);
    for (int d = 0; !p->bad && d < 2; ++d)
        if (p->ntiled[d]) say(p, "preshuffled (16, 16): %zu weights of the %s layers, %.2f GB, read back and equal to the checkpoint",
                              p->ntiled[d], d ? "draft" : "target", (double)p->tiled[d]/1e9);
}
static int run(const Step1PackOpt *o, Step1PackRank *out, int dry, uint64_t dev[4], char *err, size_t cap) {
    P p = {.o = o, .dry = dry, .err = err, .cap = cap}; if (err && cap) *err = 0;
    if (!o) { if (err && cap) snprintf(err, cap, "no options"); return -1; }
    if ((unsigned)o->tile16 > 1 || (unsigned)o->draft_tile16 > 1) {
        fail(&p, "invalid target or draft weight layout");
        return -1;
    }
#if STEP1_TP == 8
    if (o->rank0 != 0 && o->rank0 != 4) { fail(&p, "first rank %d", o->rank0); return -1; }
#endif
    p.ranks = o->ranks ? o->ranks : 15; p.nl = o->layers ? o->layers : NL;
    if (p.ranks > 15 || p.nl < 1 || p.nl > NL) fail(&p, "ranks %x, layers %d", p.ranks, p.nl);
    else if (o->rope_rows < 16 || o->rope_rows > 1 << 24) fail(&p, "%llu RoPE rows", (unsigned long long)o->rope_rows);
    else if (!dry && (!o->mem.alloc || !o->mem.write)) fail(&p, "no alloc or write function");
    if (!p.bad) open_model(&p);
    if (!p.bad) { memset(out, 0, 4*sizeof *out); plan(&p, out); }
    if (!p.bad && !dry) { say(&p, "ranks %x: %zu jobs, %.2f GB a rank", p.ranks, p.njob, (double)p.dev[__builtin_ctz(p.ranks)]/1e9); work(&p); }
    if (dev) memcpy(dev, p.dev, sizeof p.dev);
    if (p.bad && out) memset(out, 0, 4*sizeof *out);                                         /* nothing half filled is handed out */
    for (size_t i = 0; i < p.nten; i++) free(p.ten[i].name);
    for (size_t i = 0; i < p.nmap; i++) munmap(p.map[i].m, p.map[i].n);
    free(p.ten); free(p.map); free(p.job); return p.bad ? -1 : 0;
}
int step1_pack_load(const Step1PackOpt *o, Step1PackRank out[STEP1_PACK_RANKS], char *err, size_t cap) { if (!out) { if (err && cap) snprintf(err, cap, "no place for the result"); return -1; } return run(o, out, 0, NULL, err, cap); }
uint64_t step1_pack_device_bytes(const Step1PackOpt *o, char *err, size_t cap) {
    uint64_t d[4] = {0}, m = 0; Step1PackRank *t = calloc(4, sizeof *t); if (!t) { if (err && cap) snprintf(err, cap, "host memory"); return 0; }
    int rc = run(o, t, 1, d, err, cap); free(t); if (rc) return 0; for (int r = 0; r < 4; r++) if (d[r] > m) m = d[r]; return m;
}
