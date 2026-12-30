/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
#include "c1_tab.h"
#include "c1_kv4.h"
#include "step1_launch.h"
#include <stdarg.h>
#include <stdlib.h>
#include <string.h>
const char *const c1_fp_names[] = {"R","y","pre","post","comb","fnh","fnl","hsc","hbs","nw","gate","gbias","Rout","xn","fx8","fxs",
    "part","plog","cand","cands","npre","npost","ncomb","ids","wts","mout","mid8","midc","afnh","afnl","ahsc","ahbs","anw","aRout",
    "axn","anpre","anpost","ancomb","tp2out","cyc","y1","y2","shplane","kmeta","knsel","ksel","kvw","rpos","iq","iwp","iq_out",
    "iqs_out","iw_out","xh","cpart","ilvl","aux8","auxs","tpep","kmeta_d","kvw_d","rpos_d","dR","dy","dpre","dpost","dcomb","emb",
    "noise","x8","xs","ctxtab","dgeom","tids","eng8","engs","engkv","engpart","mroute","mchist","englook"};
const char *const c1_at_names[] = {"x8","xs","wqkv","wqkv_s","qnw","kvnw","wqb","wqb_s","kv","sel","sink","rcos","rsin","woa","woa_s",
    "wob","wob_s","qkv_part","qkv","ss","qr8","qrs","kvn","q","apart","aml","o8","os_","y8","ys","ypart","out","opart","tpout",
    "recv0","recv1","recv2","recv3","recv4","recv5","recv6","recv7"};
const char *const c1_l_names[] = {"wqkv","wqkv_s","wqb","wqb_s","woa","woa_s","wob","wob_s","qnw","kvnw","sink","fnh","fnl","hsc","hbs",
    "nw","gate","gbias","afnh","afnl","ahsc","ahbs","anw","mw13","ms13","mw2","ms2","rcos","rsin","shplane","ksel","knsel","kring",
    "lflags","iqw","iqws","iww","cwkv","cnw","cape","cwk","cknw","cplan","wplan","ccap","wcap","cmain","crpp","cprow","cplane","ckv",
    "cscore","cstate","btab","bstride","slots","ibat","ibound","iplane","irpp","ilog","ilw","isel","irow","imain","ibmax","icand",
    "engw","engws","enggw","engemb","iscale","kwd","kws","kmd","kms","gatef"};
const char *const c1_tp_names[] = {"xh","hw","logits","s0","s1","s2","s3","sids","dids","outtok","verdict","anc","dh","dlog","mw1","mw2",
    "mids","memb","mbest","sparam","qlog","prow","qids","mids64","tcom","outsl","outh"};
const char *const c1_cx_names[] = {"aux8","auxs","mpw","mps","mnw","hpre","h8","hs","wkv0","wkv1","wkv2","wks0","wks1","wks2","knw0",
    "knw1","knw2","kvp","rcos","rsin","kvw","ring","roff","hpref","wd0","wd1","wd2","ws0","ws1","ws2"};
#define N(a) (sizeof(a) / sizeof *(a))
_Static_assert(N(c1_fp_names) == C1_FP_COUNT && N(c1_at_names) == C1_AT_COUNT && N(c1_l_names) == C1_L_COUNT &&
               N(c1_tp_names) == C1_TP_COUNT && N(c1_cx_names) == C1_CTX_COUNT, "table lengths");

/* Largest size of every scratch buffer, 48 rows (TP8 per-rank widths). */
#define T C1_T
#define H 5120
static const struct { const char *n; size_t b; } scratch[] = {
    {"sel", T*640*4}, {"qkv_part", 2*T*1792*4}, {"qkv", T*1792*2}, {"ss", C1_NLT*96*4}, {"qr8", T*1280}, {"qrs", T*40},
    {"kvn", T*512*2}, {"q", T*8192*2}, {"apart", 256*32*512*2}, {"aml", 256*32*2*4}, {"o8", T*8192}, {"os_", T*256}, {"y8", T*2048},
    {"ys", T*64}, {"ypart", 256*T*32*4}, {"out", T*H*4}, {"opart", 256*T*80*4}, {"tpout", 256*480*4}, {"x8", T*H}, {"xs", T*160*4},
    {"R", T*4*H*2}, {"y", T*H*2}, {"pre", T*16}, {"post", T*16}, {"comb", T*64}, {"Rout", T*4*H*2}, {"xn", T*H*2}, {"fx8", T*H*3/2},
    {"fxs", T*160*2}, {"part", 768*32*4}, {"plog", 768*384*4}, {"cand", 768*6*8}, {"cands", 768*6*4}, {"npre", T*16}, {"npost", T*16},
    {"ncomb", T*64}, {"ids", T*6*4}, {"wts", T*6*4}, {"mout", (48*6 + 48 + 1)*H*4}, {"mid8", 384*16*384}, {"midc", 384*16*32},
    {"aRout", T*4*H*2}, {"axn", T*H*2}, {"anpre", T*16}, {"anpost", T*16}, {"ancomb", T*64}, {"tp2out", 256*480*4}, {"cyc", 256*32*8*2},
    {"y1", T*H*2}, {"y2", T*H*2}, {"iq", T*4096*2}, {"iwp", 32*T*32*4}, {"iq_out", T*4096}, {"iqs_out", T*32*4}, {"iw_out", T*32*4},
    {"cpart", 8*T*1024*4}, {"ilvl", (size_t)2*3*(T + 1)*65536*8 + 64}, {"aux8", T*15360}, {"auxs", T*480}, {"dR", T*4*H*2},
    {"dy", T*H*2}, {"dpre", T*16}, {"dpost", T*16}, {"dcomb", T*64}, {"eng8", T*6144}, {"engs", T*192}, {"engkv", 2*T*25600*2},
    {"engpart", 768*16*4}, {"mroute", T*6*4}, {"mchist", 1602432}, {"englook", 2*64*8}, {"xh", T*H*2}, {"logits", T*16160*4},
    {"s0", T*5*24}, {"s1", T*5*256*4}, {"s2", T*5*256*4}, {"s3", T*5*20}, {"prow", T*8*4}, {"sids", T*4}, {"outtok", T*4},
    {"verdict", 96}, {"anc", 32}, {"dh", T*H*2}, {"dlog", T*16160*4}, {"mids", 160}, {"mids64", 320}, {"tcom", (32 + 256)*8},
    {"outsl", 576}, {"memb", 40*256*2}, {"mbest", 320}, {"hpre", T*H*2}, {"hpref", T*H*4}, {"h8", T*H}, {"hs", T*160},
    {"kvp", 3*T*512*2}, {"cnt", C1_CNT_BYTES},
    /* index scratch and the kept state of the sampler */
    {"ilog", (size_t)(T + 1)*C1_ILW*4}, {"ibmax", (size_t)(T + 1)*(C1_ILW/8)*4}, {"icand", (T + 1)*2048*4}, {"qlog", 8*5*16160*4},
    {"qids", 160}, {"tpep", 16}, {"ctxtab", sizeof(C1Ctx)}, {"fptab", sizeof(C1Fp)}, {"tptab", sizeof(C1Tp)}, {"dummy", 2 << 20},
    /* step inputs that stay zero in the target launch, or are read only by the draft one */
    {"knsel", T*4}, {"ksel", T*512*16}, {"knsel_d", T*4}, {"ksel_d", 3*T*512*16}, {"kmeta_d", T*16}, {"kvw_d", T*4}, {"rpos_d", T*8},
    {"ctx_roff", 12},
};
/* Step inputs that come from the case folder, exact sizes. */
static const struct { const char *n; size_t b; } input[] = {
    {"tids", T*4}, {"dids", 160}, {"rpos", T*8}, {"kvw", T*4}, {"ctx_kvw", T*4}, {"kmeta", T*16}, {"ibat", T*4}, {"ibound1", T*4},
    {"ibound2", T*4}, {"cplan1", T*16}, {"cplan2", T*16}, {"wplan1", T*16}, {"wplan2", T*16}, {"slots", 32}, {"dgeom", 256},
    {"btab", 8*65536*4}, {"sparam", T*32}, {"ctx_rcos", T*128}, {"ctx_rsin", T*128}, {"snapshot", T*32},
};
static const int owners[] = {2, 8, 14, 20}, selecting[] = {2, 8, 14, 20, 24, 28, 32, 36};

static c1_die_hook_t g_c1_die_hook = NULL;
void c1_set_die_hook(c1_die_hook_t fn) { g_c1_die_hook = fn; }

void c1_die(const char *fmt, ...) {
    va_list a; va_start(a, fmt); fputs("C1_FAIL ", stderr); vfprintf(stderr, fmt, a); fputc('\n', stderr); fflush(stderr); va_end(a);
    if (g_c1_die_hook) g_c1_die_hook();
    exit(2);
}
static char *nm(const char *f, int i) { static __thread char b[4][24]; static __thread int k; char *p = b[k++ & 3]; snprintf(p, 24, f, i); return p; }

static void fillb(uint8_t *dev, int v, size_t n) {
    if (!v) { if (step1_mem_zero(dev, n)) c1_die("zero"); return; }
    uint8_t *t = malloc(n); if (!t) c1_die("host memory"); memset(t, v, n); if (step1_mem_put(dev, t, n)) c1_die("put"); free(t);
}
static C1Buf *look(C1State *s, const char *name) { for (int i = 0; i < s->n; i++) if (!strcmp(s->b[i].name, name)) return &s->b[i]; return NULL; }
C1Buf *c1_find(C1State *s, const char *name) { C1Buf *b = look(s, name); if (!b) c1_die("no buffer %s", name); return b; }
static int have(C1State *s, const char *name) { return look(s, name) != NULL; }
C1Buf *c1_new(C1State *s, const char *name, size_t bytes, int write) {
    if (have(s, name)) c1_die("buffer %s twice", name);
    if (s->n == C1_MAXBUF || strlen(name) > 23 || !bytes) c1_die("buffer %s %zu", name, bytes);
    C1Buf *b = &s->b[s->n++]; size_t body = (bytes + 4095) & ~(size_t)4095, all = body + 2*C1_GUARD;
    uint8_t *d = step1_mem_dev_typed(s->gpu, all, s->allfine || !strcmp(name, "recv") ? STEP1_MEM_FINEGRAINED : STEP1_MEM_DEFAULT, NULL);
    if (!d || ((uintptr_t)d & 4095)) c1_die("no memory for %s, %zu bytes", name, bytes);
    snprintf(b->name, sizeof b->name, "%s", name); b->bytes = bytes; b->write = write; b->dev = d + C1_GUARD;
    s->total += all;
    if (write) fillb(b->dev, 0, bytes);
    fillb(d, 0xA5, C1_GUARD);
    fillb(b->dev + bytes, 0xA5, body - bytes + C1_GUARD);
    return b;
}
static C1Buf *c1_register_ext(C1State *s, const char *name, uint8_t *raw, size_t alloc_sz, size_t bytes, int write) {
    if (have(s, name)) c1_die("buffer %s twice", name);
    if (s->n == C1_MAXBUF || strlen(name) > 23 || !bytes) c1_die("buffer %s %zu", name, bytes);
    size_t body = (bytes + 4095) & ~(size_t)4095, need = body + 2*C1_GUARD;
    if (!raw || ((uintptr_t)raw & 4095) || alloc_sz < need)
        c1_die("external %s bad base/size (%p, %zu < %zu)", name, (void *)raw, alloc_sz, need);
    C1Buf *b = &s->b[s->n++];
    snprintf(b->name, sizeof b->name, "%s", name); b->bytes = bytes; b->write = write; b->dev = raw + C1_GUARD;
    s->total += alloc_sz;
    if (write) fillb(b->dev, 0, bytes);
    fillb(raw, 0xA5, C1_GUARD);
    fillb(b->dev + bytes, 0xA5, body - bytes + C1_GUARD);
    return b;
}
uint64_t c1_va(C1State *s, const char *name) {
#ifdef DRY
    /* Check data and page geometry, substituting a small sentinel for omitted checkpoint tensors. */
    if (!have(s,name) && s->loaded) name="stub";
#endif
    return (uint64_t)(uintptr_t)c1_find(s, name)->dev; }
void c1_put(C1Buf *b, size_t off, const void *src, size_t n) {
    if (off > b->bytes || n > b->bytes - off) c1_die("put past %s", b->name);
    if (step1_mem_put(b->dev + off, src, n)) c1_die("put %s", b->name);
}
void c1_get(void *dst, const C1Buf *b, size_t off, size_t n) {
    if (off > b->bytes || n > b->bytes - off) c1_die("get past %s", b->name);
    if (step1_mem_get(dst, b->dev + off, n)) c1_die("get %s", b->name);
}
void *c1_host(C1State *s, const char *name, size_t bytes) {
    if (s->nhost == N(s->host) || strlen(name) > 23) c1_die("host buffer %s", name);
    void *p = step1_mem_host(s->gpu, bytes); if (!p) c1_die("no host memory for %s, %zu bytes", name, bytes);
    snprintf(s->host[s->nhost].name, sizeof s->host->name, "%s", name); s->host[s->nhost].bytes = bytes; s->host[s->nhost++].p = p; return p;
}
void c1_list(const C1State *s, FILE *out) {
    fprintf(out, "# buffer NAME FIRST END BYTES KIND ALLOCATION_START ALLOCATION_BYTES      END: the first byte behind it\n");
    for (int i = 0; i < s->n; i++) {
        const C1Buf *b = &s->b[i]; const uint64_t p = (uint64_t)(uintptr_t)b->dev;
        fprintf(out, "buffer %s 0x%llx 0x%llx %zu %s 0x%llx %zu\n", b->name, (unsigned long long)p, (unsigned long long)(p + b->bytes), b->bytes, b->write ? "step" : "weights", (unsigned long long)(p - C1_GUARD), ((b->bytes + 4095) & ~(size_t)4095) + 2*C1_GUARD);
    }
    for (int i = 0; i < s->nhost; i++) { const uint64_t p = (uint64_t)(uintptr_t)s->host[i].p; fprintf(out, "buffer %s 0x%llx 0x%llx %zu host 0x%llx %zu\n", s->host[i].name, (unsigned long long)p, (unsigned long long)(p + s->host[i].bytes), s->host[i].bytes, (unsigned long long)p, s->host[i].bytes); }
    fprintf(out, "buffers %d\n", s->n + s->nhost); fflush(out);
}
void c1_zero(C1State *s, const char *name) { C1Buf *b = c1_find(s, name); fillb(b->dev, 0, b->bytes); }
static void put32(C1Buf *b, int32_t v) { size_t n = b->bytes; int32_t *t = malloc(n); if (!t) c1_die("host memory"); for (size_t i = 0; i < n/4; i++) t[i] = v; c1_put(b, 0, t, n); free(t); }

static void *slurp(const char *dir, const char *name, size_t want) {
    char p[4096]; snprintf(p, sizeof p, "%s/%s.bin", dir, name); FILE *f = fopen(p, "rb"); if (!f) return NULL;
    fseek(f, 0, SEEK_END); size_t n = (size_t)ftell(f); rewind(f);
    if (n != want) c1_die("%s: %zu bytes, expected %zu", p, n, want);
#ifdef DRY
    if (n > 2097152) { fclose(f); return calloc(1,n); }
#endif
    void *d = malloc(n); if (!d || fread(d, 1, n, f) != n) c1_die("read %s", p); fclose(f); return d;
}
static void from_file(C1State *s, const char *dir, const char *name, int must) {
    C1Buf *b = c1_find(s, name); void *d = slurp(dir, name, b->bytes);
    if (!d && must) c1_die("case file %s/%s.bin missing", dir, name);
    if (d) { c1_put(b, 0, d, b->bytes); free(d); }
}
static void alloc_common(C1State *s) {
    for (size_t i = 0; i < N(scratch); i++) c1_new(s, scratch[i].n, scratch[i].b, 1);
    for (size_t i = 0; i < N(input); i++) c1_new(s, input[i].n, input[i].b, 1);
    for (size_t i = 0; i < N(selecting); i++) { c1_new(s, nm("isel%d", selecting[i]), (T + 1)*512*4, 1); c1_new(s, nm("irow%d", selecting[i]), (T + 1)*512*16, 1); }
    s->outh = c1_host(s, "outh", 4096); memset(s->outh, 0, 4096);
}
void c1_alloc_step(C1State *s) {
    alloc_common(s);
    c1_new(s, "recv", C1_RECV_BYTES, 1);
}
void c1_alloc_step_ext_recv(C1State *s, uint8_t *recv_raw, size_t recv_alloc_sz) {
    alloc_common(s);
    c1_register_ext(s, "recv", recv_raw, recv_alloc_sz, C1_RECV_BYTES, 1);
}

static void ring_rows(C1State *s, C1Keep *q, int l, int64_t first, int n, void (*f)(C1Keep *, size_t, size_t, void *), void *x) {
    for (int64_t a = 0, b; a < n; a = b) {
        for (b = a + 1; b < n && (s->ctx + b)%s->ring; b++) ;
        f(q, (size_t)(first + (l*s->slots + s->slot)*s->ring + (s->ctx + a)%s->ring)*q->w, (size_t)(b - a)*q->w, x);
    }
}
static void stretch(C1State *s, int k, void (*f)(C1Keep *, size_t, size_t, void *), void *x) {
    C1Keep *q = &s->keep[k]; const size_t rpp = q->kind == 'M' || q->kind == 'I' ? (size_t)(16/c1_ratio(q->id)) : 40;
    if (q->kind == 'C') { f(q, 0, q->b->bytes, x); return; }
    if (q->kind != 'W') for (int i = 0; i < s->npage; i++) f(q, (size_t)s->page[i]*rpp*q->w, rpp*q->w, x);
    if (q->kind == 'P') for (int l = 0; l < C1_NLT; l++) ring_rows(s, q, l, s->npages*40, (int)s->rows + (l < C1_NL ? 0 : C1_TRD), f, x);
    if (q->kind == 'W') ring_rows(s, q, 0, 0, (int)s->rows + (q->id < C1_NL ? 0 : C1_TRD), f, x);
}
static void put_back(C1Keep *q, size_t off, size_t n, void *x) { (void)x; c1_put(q->b, off, q->host + off, n); }
static void mask(C1Keep *q, size_t off, size_t n, void *x) { memcpy((uint8_t *)x + off, q->host + off, n); }
static void mask_live(C1State *s, int nl, int more, int k, uint8_t *t) {
    C1Keep *q = &s->keep[k];
    for (int l = 0; l < C1_NLT; l++) {
        if ((l >= nl && l < C1_NL) || (q->kind != 'P' && !(q->kind == 'W' && q->id == l))) continue;
        ring_rows(s, q, q->kind == 'P' ? l : 0, q->kind == 'P' ? s->npages*40 : 0, (int)s->rows + (l < C1_NL ? 0 : more), mask, t);
    }
    for (int j = 0; j < 4; j++) {
        const int o = owners[j], ratio = c1_ratio(o);
        if (o >= nl || q->kind == 'W' || (q->kind != 'P' && q->id != o)) continue;
        for (int r = 0; r < s->rows; r++) {
            const int64_t p = s->ctx + r;
            if (q->kind == 'C') { if (p + ratio + 5 >= s->ctx + s->rows) mask(q, (size_t)(s->slot*7 + p%7)*2048, 2048, t); }
            else if ((p + 1)%ratio == 0) mask(q, (size_t)c1_prow(q->kind != 'P', o, s->bt0[p/16], (int)(p/ratio))*q->w, q->w, t);
        }
    }
}
int c1_kept(C1State *s, int nl, int more) {
    int bad = 0;
    for (int k = 0; k < s->nkeep; k++) {
        C1Keep *q = &s->keep[k]; uint8_t *t = malloc(q->b->bytes); if (!t) c1_die("host memory"); c1_get(t, q->b, 0, q->b->bytes); mask_live(s, nl, more, k, t);
        if (memcmp(t, q->host, q->b->bytes)) { size_t i = 0; while (t[i] == q->host[i]) i++; fprintf(stderr, "%s changed at +%zu, where a step must not write\n", q->b->name, i); bad++; }
        free(t);
    }
    return bad;
}
static C1Keep *keep(C1State *s, const char *n, char kind, int id, size_t w, uint8_t *host) {
    C1Keep *q = &s->keep[s->nkeep++]; *q = (C1Keep){c1_find(s, n), host, kind, id, w}; if (host) c1_put(q->b, 0, host, q->b->bytes); else c1_zero(s, n); return q;
}
static void planes(C1State *s, const uint16_t *pool) {
    char a[24], b[24];
    for (int i = 0; i < C1_NLT + 4; i++) {
        const int main_ = i >= C1_NLT, id = main_ ? owners[i - C1_NLT] : i; const int64_t rpp = main_ ? 16/c1_ratio(id) : 0, n = main_ ? s->npages*rpp : s->slots*s->ring; const size_t w = main_ ? 256 : 512, z = main_ ? 32 : 16;
        uint8_t *d = NULL, *c = NULL;
        if (pool) {
            d = malloc((size_t)n*w); c = malloc((size_t)n*z); if (!d || !c) c1_die("host memory");
#ifdef DRY
            (void)rpp;
#else
            #pragma omp parallel for schedule(static)
            for (int64_t r = 0; r < n; r++)
                if (main_) c1_main_row(pool + (r/rpp*40 + c1_first(id) + r%rpp)*512, d + (size_t)r*w, c + (size_t)r*z);
                else c1_window_row(pool + (s->npages*40 + id*n + r)*512, d + (size_t)r*w, c + (size_t)r*z);
#endif
        }
        snprintf(a, sizeof a, main_ ? "kmd%d" : "kwd%d", id); snprintf(b, sizeof b, main_ ? "kms%d" : "kws%d", id);
        keep(s, a, main_ ? 'M' : 'W', id, w, d); keep(s, b, main_ ? 'M' : 'W', id, z, c);
    }
}
static void kept_state(C1State *s, const char *dir) {
    if (s->nkeep) {
        for (int k = 0; k < s->nkeep; k++) if (s->ctx > 0) stretch(s, k, put_back, NULL); else if (s->keep[k].host) c1_put(s->keep[k].b, 0, s->keep[k].host, s->keep[k].b->bytes); else c1_zero(s, s->keep[k].b->name);
        return;
    }
    if (s->ctx > 0) {
        int32_t *bt = slurp(dir, "btab", 8*65536*4); if (!bt) c1_die("btab"); int64_t a = s->ctx/16, b = (s->ctx + s->rows - 1)/16;
        if (b >= 65536) c1_die("context exceeds page table");
        memcpy(s->bt0, bt, sizeof s->bt0);
        s->npage = 0; for (int64_t i = a; i <= b; i++) { if (bt[i] < 0 || bt[i] >= s->npages) c1_die("page table"); s->page[s->npage++] = bt[i]; } free(bt);
    }
    uint8_t *pool = slurp(dir, "pool", (size_t)(s->npages*40 + C1_NLT*s->slots*s->ring)*1024); if (!pool && s->ctx > 0) c1_die("case file %s/pool.bin missing", dir);
    if (s->kv4) { planes(s, (const uint16_t *)(const void *)pool); free(pool); } else keep(s, "pool", 'P', 0, 1024, pool);
    for (int i = 0; i < 16; i++) {
        const int o = owners[i/4]; const char *n = nm((const char *[]){"iplane%d", "iscale%d", "ckv%d", "cscore%d"}[i%4], o);
        uint8_t *h = slurp(dir, n, c1_find(s, n)->bytes); if (!h && s->ctx > 0) c1_die("case file %s/%s.bin missing", dir, n);
        keep(s, n, i%4 < 2 ? 'I' : 'C', o, i%4 == 0 ? 64 : i%4 == 1 ? 4 : 2048, h);
    }
}
void c1_window(C1State *s, int l, uint16_t out[133*512]) {
    char n[24]; const size_t at = (size_t)(s->slot*s->ring);
    if (!s->kv4) { c1_get(out, c1_find(s, "pool"), ((size_t)(s->npages*40 + l*s->slots*s->ring) + at)*1024, 133*1024); return; }
    static uint8_t d[133*512], c[133*16]; snprintf(n, sizeof n, "kwd%d", l); c1_get(d, c1_find(s, n), at*512, sizeof d); snprintf(n, sizeof n, "kws%d", l); c1_get(c, c1_find(s, n), at*16, sizeof c);
    for (int r = 0; r < 133; r++) c1_window_back(d + r*512, c + r*16, out + r*512);
}
void c1_main_rows(C1State *s, uint16_t *out) {
    if (!s->kv4) { c1_get(out, c1_find(s, "pool"), 0, (size_t)s->npages*40*1024); return; }
    memset(out, 0, (size_t)s->npages*40*1024);
    for (int i = 0; i < 4; i++) {
        const int o = owners[i]; const int64_t rpp = 16/c1_ratio(o), n = s->npages*rpp; uint8_t *d = malloc((size_t)n*256), *c = malloc((size_t)n*32); char k[24]; if (!d || !c) c1_die("host memory");
        snprintf(k, sizeof k, "kmd%d", o); c1_get(d, c1_find(s, k), 0, (size_t)n*256); snprintf(k, sizeof k, "kms%d", o); c1_get(c, c1_find(s, k), 0, (size_t)n*32);
        for (int64_t r = 0; r < n; r++) c1_main_back(d + r*256, c + r*32, out + (r/rpp*40 + c1_first(o) + r%rpp)*512);
        free(d); free(c);
    }
}
void c1_load_case(C1State *s, const char *dir) {
    char p[4096], k[64]; long long v; int seen = 0; snprintf(p, sizeof p, "%s/geom.txt", dir); FILE *f = fopen(p, "r"); if (!f) c1_die("no %s", p);
    struct { const char *k; int64_t *v; } g[] = {{"ctx",&s->ctx},{"rows",&s->rows},{"npages",&s->npages},{"page_rows",&s->page_rows},{"slots",&s->slots},
        {"slot",&s->slot},{"ring",&s->ring},{"window",&s->window},{"rope_rows",&s->rope_rows},{"epoch",&s->epoch}};
    while (fscanf(f, "%63s %lld", k, &v) == 2) for (size_t i = 0; i < N(g); i++) if (!strcmp(k, g[i].k)) { *g[i].v = v; seen |= 1 << i; }
    fclose(f);
    if (seen != (1 << N(g)) - 1 || s->ctx < 0 || s->rows != C1_ACTIVE || s->page_rows != 40 || s->ring != 133 || s->window != 128 || s->slot < 0 ||
        s->slot >= s->slots || s->slots > 8 || s->npages < 1 || s->npages > C1_BCOLS || s->epoch < 2 || s->epoch >= 1 << 19 || s->rope_rows < s->ctx + s->rows)
        c1_die("geometry of %s", dir);
    s->step = s->epoch;
    for (size_t i = 0; i < N(input); i++) from_file(s, dir, input[i].n, 1);
    const char *rope[] = {"rope_window_cos", "rope_window_sin", "rope_global_cos", "rope_global_sin"};
    for (int i = 0; i < 4; i++) { c1_new(s, rope[i], (size_t)s->rope_rows*64, 0); from_file(s, dir, rope[i], 1); }
    if (!s->kv4) c1_new(s, "pool", (size_t)(s->npages*40 + C1_NLT*s->slots*s->ring)*1024, 1);
    else {
        for (int l = 0; l < C1_NLT; l++) { const size_t n = (size_t)(s->slots*s->ring); char kn[24]; snprintf(kn, sizeof kn, "kwd%d", l); c1_new(s, kn, n*512, 1); snprintf(kn, sizeof kn, "kws%d", l); c1_new(s, kn, n*16, 1); }
        for (int i = 0; i < 4; i++) { const size_t n = (size_t)s->npages*(size_t)(16/c1_ratio(owners[i])); char kn[24]; snprintf(kn, sizeof kn, "kmd%d", owners[i]); c1_new(s, kn, n*256, 1); snprintf(kn, sizeof kn, "kms%d", owners[i]); c1_new(s, kn, n*32, 1); }
    }
    for (int i = 0; i < 4; i++) {
        int o = owners[i]; size_t rows = (size_t)s->npages*(16/c1_ratio(o));
        c1_new(s, nm("iplane%d", o), rows*64, 1); c1_new(s, nm("iscale%d", o), rows*4, 1);
        c1_new(s, nm("ckv%d", o), (size_t)s->slots*14336, 1); c1_new(s, nm("cscore%d", o), (size_t)s->slots*14336, 1);
    }
    kept_state(s, dir);
    int32_t roff[3]; for (int j = 0; j < 3; j++) roff[j] = s->kv4 ? 0 : (int32_t)(s->npages*40 + (C1_NL + j)*s->slots*s->ring);
    c1_put(c1_find(s, "ctx_roff"), 0, roff, 12);
    for (int i = 0; i < 2; i++) {
        int64_t *d = slurp(dir, nm("look%d", i), 512); if (!d) c1_die("look%d", i);
        d[56] = (int64_t)c1_va(s, "snapshot"); c1_put(c1_find(s, "englook"), (size_t)i*512, d, 512); free(d);
    }
}
void c1_reset(C1State *s, const char *dir) {
    const char *z[] = {"cnt", "ss", "tcom", "sids", "outtok", "verdict", "anc", "outsl", "aRout", "Rout", "ids", "wts", "logits", "hpref"};
    for (size_t i = 0; i < N(z); i++) c1_zero(s, z[i]);
    if (step1_mem_zero(c1_find(s, "recv")->dev + C1_LITE_OFF, 1024)) c1_die("zero lite");
    if (step1_mem_zero(c1_find(s, "recv")->dev + C1_EX1_STAMP_OFF, 1024)) c1_die("zero ex1");
    if (step1_mem_zero(c1_find(s, "recv")->dev + C1_STAMP_OFF, C1_STAMP_BYTES)) c1_die("zero stamps");
    memset(s->outh, 0xFF, sizeof(C1Outputs));
    int64_t m[40]; for (int i = 0; i < 40; i++) m[i] = INT64_MIN;
    c1_put(c1_find(s, "mbest"), 0, m, sizeof m); put32(c1_find(s, "qids"), -1);
    for (size_t i = 0; i < N(selecting); i++) { put32(c1_find(s, nm("isel%d", selecting[i])), -1); c1_zero(s, nm("irow%d", selecting[i])); }
    kept_state(s, dir);
    if (s->step >= 1 << 20) c1_die("step number");
    int32_t ep[4] = {(int32_t)s->step++, 0, 0, 0}; c1_put(c1_find(s, "tpep"), 0, ep, 16);
}

/* ---- tables ---- */
static int lk(const char *n) { for (int i = 0; i < C1_L_COUNT; i++) if (!strcmp(c1_l_names[i], n)) return i; c1_die("key %s", n); }
static int isin(const char *n, const char *list) { size_t k = strlen(n); for (const char *p = list; (p = strstr(p, n)); p += k) if ((p == list || p[-1] == ' ') && (p[k] == ' ' || !p[k])) return 1; return 0; }
#define FRONT "afnh afnl ahsc ahbs anw"
#define VALUES " kring lflags ccap wcap cmain crpp cprow cstate bstride irpp ilw imain "
#define ZERO VALUES "engw engws enggw engemb ibat kwd kws kmd kms "
#define SET(k, v) (L[lk(k)] = (uint64_t)(v))
#define VA(k) c1_va(s, k)
static void weight(C1State *s, uint64_t *L, int l, const char *names) {
    char t[96], w[24], *save; snprintf(t, sizeof t, "%s", names);
    const int ps = (l < C1_NL) ? s->preshuf_attn : s->preshuf_draft;
    for (char *n = strtok_r(t, " ", &save); n; n = strtok_r(NULL, " ", &save)) {
        int is_attn = (!strcmp(n, "wqkv") || !strcmp(n, "wqb") || !strcmp(n, "woa") || !strcmp(n, "wob"));
        int use_ps = (ps >= 1 && is_attn) || (l < C1_NL && ps >= 2 && !strcmp(n, "iqw"));
        if (use_ps) {
            snprintf(w, sizeof w, "L%d.%s_ps", l, n);
            if (have(s, w)) { SET(n, VA(w)); continue; }
            snprintf(w, sizeof w, "L%d.%s", l, n);
            if (have(s, w)) c1_die("missing preshuffled weight L%d.%s_ps", l, n);
        }
        snprintf(w, sizeof w, "L%d.%s", l, n);
        if (have(s, w)) SET(n, VA(w));
    }
}
static void row(C1State *s, int r, int nl) {
    uint64_t *L = s->fp.layer[r], dummy = VA("dummy");
    int l = r == 44 ? 0 : r == 43 ? 40 : r;
    int f = r == 44 ? 0 : r == 43 ? 40 : r + 1;
    for (int i = 0; i < C1_L_COUNT; i++) L[i] = isin(c1_l_names[i], ZERO) ? 0 : dummy;
    weight(s, L, l, "wqkv wqkv_s wqb wqb_s woa woa_s wob wob_s qnw kvnw sink fnh fnl hsc hbs nw gate gatef gbias");
    weight(s, L, l, "mw13 ms13 mw2 ms2 shplane");
    if (r != 39 && r != 42) weight(s, L, f, FRONT); else SET("anw", VA(r == 39 ? "norm" : "dnorm"));
    if (r == nl - 1) SET("anw", VA("norm"));
    int g = l < C1_NL && c1_ratio(l);
    SET("rcos", VA(g ? "rope_global_cos" : "rope_window_cos")); SET("rsin", VA(g ? "rope_global_sin" : "rope_window_sin"));
    if (r >= C1_NL && r != 44) { int j = r - C1_NL > 2 ? 2 : r - C1_NL; SET("ksel", VA("ksel_d") + (uint64_t)j*T*512*16); SET("knsel", VA("knsel_d")); }
    else { SET("ksel", VA("ksel")); SET("knsel", VA("knsel")); }
    if (r < C1_NLT && !s->kv4) SET("kring", s->npages*40 + r*s->slots*s->ring);
    if (r < C1_NLT && s->kv4) { SET("kwd", VA(nm("kwd%d", r))); SET("kws", VA(nm("kws%d", r))); }
    if (r >= C1_NL) return;
    uint64_t fl = r >= 36 && r <= 38 ? 16 : 0;
    if (r == 0 || r == 13) { fl |= 128 | 512; weight(s, L, r + 1, "engw engws enggw"); }
    int q = c1_ratio(r);
    if (q && s->kv4) { SET("kmd", VA(nm("kmd%d", c1_owner(r)))); SET("kms", VA(nm("kms%d", c1_owner(r)))); }
    if (q) { SET("ksel", VA(nm("irow%d", c1_sel(r)))); SET("knsel", VA(nm("ibound%d", q))); }
    if (q && c1_sel(r) == r) {
        int o = c1_owner(r); fl |= 1 | 8 | (r == 20 ? 32 : r > 20 ? 64 : 0);
        weight(s, L, r, "iqw iqws iww");
        SET("ibat", VA("ibat")); SET("ibound", VA(nm("ibound%d", q))); SET("ilog", VA("ilog")); SET("ilw", C1_ILW);
        SET("isel", VA(nm("isel%d", r))); SET("irow", VA(nm("irow%d", r))); SET("ibmax", VA("ibmax")); SET("icand", VA("icand"));
        SET("btab", VA("btab")); SET("bstride", C1_BCOLS); SET("iplane", VA(nm("iplane%d", o))); SET("iscale", VA(nm("iscale%d", o)));
        SET("irpp", 16/q); SET("imain", s->kv4 ? 0 : c1_first(o)); SET("cprow", s->kv4 ? 16/q : 40);
        if (o == r) {
            fl |= 2 | (q == 1 ? 4 : 0); weight(s, L, r, "cwkv cnw cape cwk cknw");
            SET("cplan", VA(nm("cplan%d", q))); SET("wplan", VA(nm("wplan%d", q))); SET("ccap", T); SET("wcap", T); SET("slots", VA("slots"));
            SET("cmain", s->kv4 ? 0 : c1_first(o)); SET("crpp", 16/q); SET("cplane", VA(nm("iplane%d", o))); SET("ckv", VA(nm("ckv%d", o)));
            SET("cscore", VA(nm("cscore%d", o))); SET("cstate", 14336);
        }
    }
    SET("lflags", fl);
}
static uint64_t named(C1State *s, const char *n) {
    if (!strncmp(n, "recv", 4) && n[4] >= '0' && n[4] <= '7' && !n[5] && s->peer_recv[n[4] - '0'])
        return s->peer_recv[n[4] - '0'];
    static const char *const al[][2] = {{"R","aRout"},{"pre","anpre"},{"post","anpost"},{"comb","ancomb"},{"kv","pool"},{"rcos","rope_window_cos"},
        {"rsin","rope_window_sin"},{"recv0","recv"},{"recv1","recv"},{"recv2","recv"},{"recv3","recv"},
        {"recv4","recv"},{"recv5","recv"},{"recv6","recv"},{"recv7","recv"}};
    for (size_t i = 0; i < N(al); i++) if (!strcmp(n, al[i][0])) return VA(s->kv4 && !strcmp(n, "kv") ? "dummy" : al[i][1]);
    if (have(s, n)) return VA(n);
    char w[24];
    if (s->preshuf_attn >= 1 && (!strcmp(n, "wqkv") || !strcmp(n, "wqb") || !strcmp(n, "woa") || !strcmp(n, "wob"))) {
        snprintf(w, sizeof w, "L0.%s_ps", n);
        if (have(s, w)) return VA(w);
    }
    snprintf(w, sizeof w, isin(n, FRONT) ? "L1.%s" : "L0.%s", n); return VA(w);
}
void c1_fill(C1State *s, int nl, int nd) {
    if (nd < 1 || nd > C1_NDR) c1_die("%d draft layers", nd);
    if (nl < 1 || nl > C1_NL || nl > s->loaded) c1_die("%d layers asked, weights of %d loaded", nl, s->loaded);
    for (int i = 0; i < C1_FP_COUNT; i++) s->fp.front[i] = named(s, c1_fp_names[i]);
    for (int i = 0; i < C1_AT_COUNT; i++) s->fp.attn[i] = named(s, c1_at_names[i]);
    for (int r = 0; r < C1_ROWS; r++) row(s, r, nl);
    if (nd < C1_NDR) {
        s->fp.layer[C1_NL + nd - 1][lk("anw")] = VA("dnorm"); memcpy(s->fp.layer[C1_NL + nd], s->fp.layer[43], sizeof s->fp.layer[43]);
    }
    for (int i = 0; i < C1_TP_COUNT; i++) s->tp.slot[i] = strcmp(c1_tp_names[i], "outh") ? VA(c1_tp_names[i]) : (uint64_t)(uintptr_t)s->outh;
    for (int i = 0; i < C1_CTX_COUNT; i++) {
        const char *n = c1_cx_names[i]; char b[24]; snprintf(b, sizeof b, isin(n, "rcos rsin kvw roff") ? "ctx_%s" : "%s", strcmp(n, "ring") ? n : s->kv4 ? "dummy" : "pool"); if (s->kv4 && isin(n, "wd0 wd1 wd2 ws0 ws1 ws2")) snprintf(b, sizeof b, "kw%c%d", n[1], C1_NL + n[2] - '0');
        s->cx.slot[i] = !s->kv4 && isin(n, "wd0 wd1 wd2 ws0 ws1 ws2") ? 0 : VA(b);
    }
    s->args = (C1Args){.cnt = VA("cnt"), .scale = 0.044194173824159223f, .fp = VA("fptab"), .tp = VA("tptab"), .lo = 0, .hi = nl, .rot = (getenv("C1_ROT") ? atoi(getenv("C1_ROT")) : 0)};
    /* Kernel args hold recv0..recv3; ATAB holds recv0..recv7 (all 8). */
    for (int i = 0; i < 4; i++) s->args.recv[i] = s->peer_recv[i] ? s->peer_recv[i] : VA("recv");
    c1_put(c1_find(s, "fptab"), 0, &s->fp, sizeof s->fp); c1_put(c1_find(s, "tptab"), 0, &s->tp, sizeof s->tp); c1_put(c1_find(s, "ctxtab"), 0, &s->cx, sizeof s->cx);
}
static const C1Buf *owner_of(const C1State *s, uint64_t v) { for (int i = 0; i < s->n; i++) { uint64_t d = (uint64_t)(uintptr_t)s->b[i].dev; if (v >= d && v < d + s->b[i].bytes) return &s->b[i]; } return NULL; }
static int one(const C1State *s, FILE *out, const char *tab, int r, const char *name, uint64_t v) {
    const C1Buf *o = owner_of(s, v); int h = v == (uint64_t)(uintptr_t)s->outh;
    for (int p = 0; p < C1_TP; p++) if (s->peer_recv[p] && v == s->peer_recv[p]) h = 1;
    if (out) fprintf(out, "%s %d %s %s %llu\n", tab, r, name, o ? o->name : h ? "outh_or_peer" : "BAD", o ? (unsigned long long)(v - (uint64_t)(uintptr_t)o->dev) : 0ull);
    if (!o && !h) fprintf(stderr, "bad pointer %s %d %s %llx\n", tab, r, name, (unsigned long long)v);
    return !o && !h;
}
int c1_walk(const C1State *s, FILE *out) {
    int bad = 0;
    for (int i = 0; i < C1_FP_COUNT; i++) bad += one(s, out, "fp", 0, c1_fp_names[i], s->fp.front[i]);
    for (int i = 0; i < C1_AT_COUNT; i++) bad += one(s, out, "at", 0, c1_at_names[i], s->fp.attn[i]);
    for (int i = 0; i < C1_TP_COUNT; i++) bad += one(s, out, "tp", 0, c1_tp_names[i], s->tp.slot[i]);
    for (int i = 0; i < C1_CTX_COUNT; i++) if (s->cx.slot[i]) bad += one(s, out, "cx", 0, c1_cx_names[i], s->cx.slot[i]);
    for (int r = 0; r < C1_ROWS; r++) for (int i = 0; i < C1_L_COUNT; i++) {
        uint64_t v = s->fp.layer[r][i]; const char *n = c1_l_names[i];
        if (isin(n, VALUES) || (!v && isin(n, ZERO))) { if (out) fprintf(out, "row %d %s value %llu\n", r, n, (unsigned long long)v); }
        else bad += one(s, out, "row", r, n, v);
    }
    return bad;
}
int c1_guards(C1State *s) {
    int bad = 0; uint8_t *t = malloc(3*C1_GUARD); if (!t) c1_die("host memory");
    for (int i = 0; i < s->n; i++) {
        C1Buf *b = &s->b[i]; size_t tail = ((b->bytes + 4095) & ~(size_t)4095) - b->bytes + C1_GUARD; long lo = 0, hi = -1;
        if (step1_mem_get(t, b->dev - C1_GUARD, C1_GUARD)) c1_die("guard");
        for (int k = C1_GUARD; k--;) if (t[k] != 0xA5) { lo = k - C1_GUARD; break; }
        if (step1_mem_get(t, b->dev + b->bytes, tail)) c1_die("guard");
        for (size_t k = 0; k < tail; k++) if (t[k] != 0xA5) { hi = (long)k; break; }
        if (lo || hi != -1) { bad++; fprintf(stderr, "write outside %s (rank %d): before %ld, after +%ld\n", b->name, s->rank, lo, hi); }
    }
    free(t); return bad;
}
