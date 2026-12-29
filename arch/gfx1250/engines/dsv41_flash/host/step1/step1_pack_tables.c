// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* The pointer tables of one rank for the build with FP4 main KV and FP8 window rings. */
#include "step1_pack.h"
#include "step1_pool.h"
#include <stdarg.h>
#include <stdio.h>
#include <string.h>
static const char *const fp_names[] = {"R","y","pre","post","comb","fnh","fnl","hsc","hbs","nw","gate","gbias","Rout","xn","fx8","fxs",
    "part","plog","cand","cands","npre","npost","ncomb","ids","wts","mout","mid8","midc","afnh","afnl","ahsc","ahbs","anw","aRout",
    "axn","anpre","anpost","ancomb","tp2out","cyc","y1","y2","shplane","kmeta","knsel","ksel","kvw","rpos","iq","iwp","iq_out",
    "iqs_out","iw_out","xh","cpart","ilvl","aux8","auxs","tpep","kmeta_d","kvw_d","rpos_d","dR","dy","dpre","dpost","dcomb","emb",
    "noise","x8","xs","ctxtab","dgeom","tids","eng8","engs","engkv","engpart","mroute","mchist","englook"};
static const char *const at_names[] = {"x8","xs","wqkv","wqkv_s","qnw","kvnw","wqb","wqb_s","kv","sel","sink","rcos","rsin","woa","woa_s",
    "wob","wob_s","qkv_part","qkv","ss","qr8","qrs","kvn","q","apart","aml","o8","os_","y8","ys","ypart","out","opart","tpout",
    "recv0","recv1","recv2","recv3",
#if STEP1_TP == 8
    "recv4","recv5","recv6","recv7",
#endif
    };
extern const char *const step1_pack_l_names[C1_L_COUNT];
const char *const step1_pack_l_names[C1_L_COUNT] = {"wqkv","wqkv_s","wqb","wqb_s","woa","woa_s","wob","wob_s","qnw","kvnw","sink","fnh","fnl","hsc","hbs",
    "nw","gate","gbias","afnh","afnl","ahsc","ahbs","anw","mw13","ms13","mw2","ms2","rcos","rsin","shplane","ksel","knsel","kring",
    "lflags","iqw","iqws","iww","cwkv","cnw","cape","cwk","cknw","cplan","wplan","ccap","wcap","cmain","crpp","cprow","cplane","ckv",
    "cscore","cstate","btab","bstride","slots","ibat","ibound","iplane","irpp","ilog","ilw","isel","irow","imain","ibmax","icand",
    "engw","engws","enggw","engemb","iscale","kwd","kws","kmd","kms","gatef"};
static const char *const tp_names[] = {"xh","hw","logits","s0","s1","s2","s3","sids","dids","outtok","verdict","anc","dh","dlog","mw1","mw2",
    "mids","memb","mbest","sparam","qlog","prow","qids","mids64","tcom","outsl","outh"};
static const char *const cx_names[] = {"aux8","auxs","mpw","mps","mnw","hpre","h8","hs","wkv0","wkv1","wkv2","wks0","wks1","wks2","knw0",
    "knw1","knw2","kvp","rcos","rsin","kvw","ring","roff","hpref","wd0","wd1","wd2","ws0","ws1","ws2"};
#define N(a) (sizeof(a)/sizeof *(a))
_Static_assert(N(fp_names) == C1_FP_COUNT && N(at_names) == C1_AT_COUNT && N(tp_names) == C1_TP_COUNT && N(cx_names) == C1_CTX_COUNT, "table lengths");
enum { NL = 40, NLT = 43, RING = 133, STATE = 14336, ILW = 1048576, C1_NLT = NLT, C1_ILW = ILW, C1_TAIL = NLT*512 };
#define T C1_T
#define H 5120
/* Bytes that the step may use behind each pointer. */
static const struct { const char *n; size_t b; } need[] = {
    {"sel", T*640*4}, {"qkv_part", 2*T*1792*4}, {"qkv", T*1792*2}, {"ss", C1_NLT*96*4}, {"qr8", T*1280}, {"qrs", T*40},
    {"kvn", T*512*2}, {"q", T*8192*2}, {"apart", 256*32*512*2}, {"aml", 256*32*2*4}, {"o8", T*8192}, {"os_", T*256}, {"y8", T*2048},
    {"ys", T*64}, {"ypart", 256*T*32*4}, {"out", T*H*4}, {"opart", 256*T*80*4}, {"tpout", 256*480*4}, {"x8", T*H}, {"xs", T*160*4},
    {"R", T*4*H*2}, {"y", T*H*2}, {"pre", T*16}, {"post", T*16}, {"comb", T*64}, {"Rout", T*4*H*2}, {"xn", T*H*2}, {"fx8", T*H*3/2},
    {"fxs", T*160*2}, {"part", 768*32*4}, {"plog", 768*384*4}, {"cand", 768*6*8}, {"cands", 768*6*4}, {"npre", T*16}, {"npost", T*16},
    {"ncomb", T*64}, {"ids", T*6*4}, {"wts", T*6*4}, {"mout", (48*6 + 48 + 1)*H*4}, {"mid8", 384*16*C1_FFN_PAD}, {"midc", 384*16*32},
    {"aRout", T*4*H*2}, {"axn", T*H*2}, {"anpre", T*16}, {"anpost", T*16}, {"ancomb", T*64}, {"tp2out", 256*480*4}, {"cyc", 256*32*8*2},
    {"y1", T*H*2}, {"y2", T*H*2}, {"iq", T*4096*2}, {"iwp", 32*T*32*4}, {"iq_out", T*4096}, {"iqs_out", T*32*4}, {"iw_out", T*32*4},
    {"cpart", 8*T*1024*4}, {"ilvl", (size_t)2*3*(T + 1)*65536*8 + 64}, {"aux8", T*15360}, {"auxs", T*480}, {"dR", T*4*H*2},
    {"dy", T*H*2}, {"dpre", T*16}, {"dpost", T*16}, {"dcomb", T*64}, {"eng8", T*6144}, {"engs", T*192}, {"engkv", 2*T*25600*2},
    {"engpart", 768*16*4}, {"mroute", T*6*4}, {"mchist", 1602432}, {"englook", 2*64*8}, {"xh", T*H*2}, {"logits", T*C1_HEAD_ROWS*4},
    {"s0", T*5*24}, {"s1", T*5*256*4}, {"s2", T*5*256*4}, {"s3", T*5*20}, {"prow", T*8*4}, {"sids", T*4}, {"outtok", T*4},
    {"verdict", 96}, {"anc", 32}, {"dh", T*H*2}, {"dlog", T*C1_HEAD_ROWS*4}, {"mids", 160}, {"mids64", 320}, {"tcom", (32 + 256)*8},
    {"outsl", 576}, {"memb", 40*256*2}, {"mbest", 320}, {"hpre", T*H*2}, {"hpref", T*H*4}, {"h8", T*H}, {"hs", T*160},
    {"kvp", 3*T*512*2}, {"cnt", C1_CNT_BYTES},
    /* index scratch and the kept state of the sampler */
    {"ilog", (size_t)(T + 1)*C1_ILW*4}, {"ibmax", (size_t)(T + 1)*(C1_ILW/8)*4}, {"icand", (T + 1)*2048*4}, {"qlog", 8*5*C1_HEAD_ROWS*4},
    {"qids", 160}, {"tpep", 16}, {"ctxtab", sizeof(C1Ctx)}, {"fptab", sizeof(C1Fp)}, {"tptab", sizeof(C1Tp)}, {"dummy", 2 << 20},
    /* step inputs that stay zero in the target launch, or are read only by the draft one */
    {"knsel", T*4}, {"ksel", T*512*16}, {"knsel_d", T*4}, {"ksel_d", 3*T*512*16}, {"kmeta_d", T*16}, {"kvw_d", T*4}, {"rpos_d", T*8},
    {"ctx_roff", 12},
    {"tids", T*4}, {"dids", 160}, {"rpos", T*8}, {"kvw", T*4}, {"ctx_kvw", T*4}, {"kmeta", T*16}, {"ibat", T*4}, {"ibound1", T*4},
    {"ibound2", T*4}, {"cplan1", T*16}, {"cplan2", T*16}, {"wplan1", T*16}, {"wplan2", T*16}, {"slots", 32}, {"dgeom", 256},
    {"btab", 8*65536*4}, {"sparam", T*32}, {"ctx_rcos", T*128}, {"ctx_rsin", T*128}, {"snapshot", T*32},
};
#undef H
typedef struct { const Step1PackRank *w; const Step1PackKv *kv; Step1PackFind find; void *ctx; int bad; char *err; size_t cap; } S;
static void fail(S *s, const char *fmt, ...) __attribute__((format(printf, 2, 3)));
static void fail(S *s, const char *fmt, ...) { if (s->bad++) return; va_list a; va_start(a, fmt); if (s->err && s->cap) vsnprintf(s->err, s->cap, fmt, a); va_end(a); }
static int isin(const char *n, const char *list) { size_t k = strlen(n); for (const char *p = list; (p = strstr(p, n)); p += k) if ((p == list || p[-1] == ' ') && (p[k] == ' ' || !p[k])) return 1; return 0; }
static int is_size(const char *n, const char *pre) { size_t k = strlen(pre); return !strncmp(n, pre, k) && n[k] >= '0' && n[k] <= '9'; }
static size_t bytes_of(S *s, const char *n) {
    for (size_t i = 0; i < N(need); i++) if (!strcmp(need[i].n, n)) return need[i].b;
    if (is_size(n, "isel")) return (T + 1)*512*4;
    if (is_size(n, "irow")) return (T + 1)*512*16;
    if (is_size(n, "kwd")) return (size_t)s->kv->slots*RING*512;
    if (is_size(n, "kws")) return (size_t)s->kv->slots*RING*16;
    if (is_size(n, "ckv") || is_size(n, "cscore")) return (size_t)s->kv->slots*STATE;
    return 0;
}
static uint64_t buf(S *s, const char *n) {
    size_t b = bytes_of(s, n); if (!b) { fail(s, "no size known for the step buffer %s", n); return 0; }
    uint64_t v = s->find(s->ctx, n, b); if (!v) fail(s, "step buffer %s of %zu bytes is not there", n, b); return v;
}
static uint64_t numbered(S *s, const char *n, int i) { char t[24]; snprintf(t, sizeof t, "%s%d", n, i); return buf(s, t); }
static uint64_t weight(S *s, int l, const char *k) { int i = step1_pack_key(k); uint64_t v = i < 0 ? 0 : s->w->va.layer_w[l][i]; if (!v || !s->w->bytes.layer_w[l][i]) fail(s, "weight %s of layer %d is not loaded", k, l); return v; }
static uint64_t given(S *s, uint64_t v, uint64_t have, uint64_t want, const char *n) { if (!v || have < want) fail(s, "%s: %llu bytes given, %llu needed", n, (unsigned long long)(v ? have : 0), (unsigned long long)want); return v; }
#define FRONT "afnh afnl ahsc ahbs anw"
#define ZERO " kring lflags ccap wcap cmain crpp cprow cstate bstride irpp ilw imain engw engws enggw engemb ibat kwd kws kmd kms "
#define SET(k, v) (L[step1_pack_key(k)] = (uint64_t)(v))
static int ratio(int l) { return l < 2 || l >= NL ? 0 : l < 20 ? 2 : 1; }
static int owner(int l) { return l < 8 ? 2 : l < 14 ? 8 : l < 20 ? 14 : 20; }
static int chooser(int l) { return l < 24 ? owner(l) : l < 28 ? 24 : l < 32 ? 28 : l < 36 ? 32 : 36; }
static void row(S *s, uint64_t *L, int r) {
    static const char *const own[] = {"wqkv","wqkv_s","wqb","wqb_s","woa","woa_s","wob","wob_s","qnw","kvnw","sink","fnh","fnl","hsc","hbs","nw","gate","gatef","gbias","mw13","ms13","mw2","ms2","shplane"},
        *const fr[] = {"afnh","afnl","ahsc","ahbs","anw"}, *const ix[] = {"iqw","iqws","iww"}, *const cm[] = {"cwkv","cnw","cape","cwk","cknw"}, *const en[] = {"engw","engws","enggw"};
    const Step1PackSet *v = &s->w->va; const Step1PackKv *kv = s->kv; const uint64_t dummy = buf(s, "dummy");
    const int l = r == 44 ? 0 : r == 43 ? 40 : r, f = r == 44 ? 0 : r == 43 ? 40 : r + 1;    /* own weights; attention front: the next layer's */
    for (int i = 0; i < C1_L_COUNT; i++) L[i] = isin(step1_pack_l_names[i], ZERO) ? 0 : dummy;   /* the page only for keys that this row does not have */
    for (size_t i = 0; i < N(own); i++) SET(own[i], weight(s, l, own[i]));
    if (r != 39 && r != 42) for (size_t i = 0; i < N(fr); i++) SET(fr[i], weight(s, f, fr[i]));
    else SET("anw", given(s, r == 39 ? v->norm : v->dnorm, r == 39 ? s->w->bytes.norm : s->w->bytes.dnorm, 10240, "final norm"));
    const int g = l < NL && ratio(l); SET("rcos", g ? v->rope_global_cos : v->rope_window_cos); SET("rsin", g ? v->rope_global_sin : v->rope_window_sin);
    if (r >= NL && r != 44) { int j = r - NL > 2 ? 2 : r - NL; SET("ksel", buf(s, "ksel_d") + (uint64_t)j*T*512*16); SET("knsel", buf(s, "knsel_d")); }
    else { SET("ksel", buf(s, "ksel")); SET("knsel", buf(s, "knsel")); }
    if (r < NLT) { SET("kwd", numbered(s, "kwd", r)); SET("kws", numbered(s, "kws", r)); }   /* a plane for each ring, kring stays 0 */
    if (r >= NL) return;
    uint64_t fl = r >= 36 && r <= 38 ? 16 : 0;
    if (r == 0 || r == 13) { fl |= 128 | 512; for (size_t i = 0; i < N(en); i++) SET(en[i], weight(s, r + 1, en[i])); }
    const int q = ratio(r);
    if (q) {
        const int o = owner(r), k = o == 2 ? 0 : o == 8 ? 1 : o == 14 ? 2 : 3; const uint64_t rows = (uint64_t)kv->pages*(16/(unsigned)q);
        SET("ksel", numbered(s, "irow", chooser(r))); SET("knsel", numbered(s, "ibound", q));
        SET("kmd", given(s, kv->kmd[k], kv->kmd_bytes[k], rows*256, "kmd")); SET("kms", given(s, kv->kms[k], kv->kms_bytes[k], rows*32, "kms"));
        if (chooser(r) == r) {
            fl |= 1 | 8 | (r == 20 ? 32 : r > 20 ? 64 : 0); for (size_t i = 0; i < N(ix); i++) SET(ix[i], weight(s, r, ix[i]));
            SET("ibat", buf(s, "ibat")); SET("ibound", numbered(s, "ibound", q)); SET("ilog", buf(s, "ilog")); SET("ilw", ILW); SET("isel", numbered(s, "isel", r)); SET("irow", numbered(s, "irow", r));
            SET("ibmax", buf(s, "ibmax")); SET("icand", buf(s, "icand")); SET("btab", buf(s, "btab")); SET("bstride", C1_BCOLS);
            SET("iplane", given(s, kv->iplane[k], kv->iplane_bytes[k], rows*64, "iplane")); SET("iscale", given(s, kv->iscale[k], kv->iscale_bytes[k], rows*4, "iscale"));
            SET("irpp", 16/q); SET("cprow", 16/q);                                           /* main rows: each owner has its own plane, first row 0 */
            if (o == r) {
                fl |= 2 | (q == 1 ? 4 : 0); for (size_t i = 0; i < N(cm); i++) SET(cm[i], weight(s, r, cm[i]));
                SET("cplan", numbered(s, "cplan", q)); SET("wplan", numbered(s, "wplan", q)); SET("ccap", T); SET("wcap", T); SET("slots", buf(s, "slots")); SET("crpp", 16/q); SET("cplane", kv->iplane[k]);
                SET("ckv", numbered(s, "ckv", o)); SET("cscore", numbered(s, "cscore", o)); SET("cstate", STATE);
            }
        }
    }
    SET("lflags", fl);
}
static uint64_t common(S *s, const char *n) {                                                /* a name of the first two tables */
    static const char *const al[][2] = {{"R","aRout"},{"pre","anpre"},{"post","anpost"},{"comb","ancomb"},{"kv","dummy"}}; const Step1PackSet *v = &s->w->va;
    for (size_t i = 0; i < N(al); i++) if (!strcmp(n, al[i][0])) return buf(s, al[i][1]);
    if (!strncmp(n, "recv", 4)) { uint64_t r = s->kv->recv[n[4] - '0']; if (!r) fail(s, "receive buffer of rank %c is not given", n[4]); return r; }
    if (!strcmp(n, "rcos")) return v->rope_window_cos;
    if (!strcmp(n, "rsin")) return v->rope_window_sin;
    if (!strcmp(n, "emb")) return given(s, v->emb, s->w->bytes.emb, (uint64_t)129280*10240, n);
    if (!strcmp(n, "noise")) return given(s, v->noise, s->w->bytes.noise, 10240, n);
    if (bytes_of(s, n)) return buf(s, n);
    return weight(s, isin(n, FRONT) ? 1 : 0, n);
}
int step1_pack_tables(const Step1PackRank *w, const Step1PackKv *kv, Step1PackFind find, void *ctx, C1Fp *fp, C1Tp *tp, C1Ctx *cx, char *err, size_t cap) {
    S s = {w, kv, find, ctx, 0, err, cap}; if (err && cap) *err = 0;
    if (!w || !kv || !find || !fp || !tp || !cx || !kv->slots || !kv->pages || kv->pages > STEP1_POOL_PAGES_MAX || !kv->outh) { fail(&s, "an argument is missing"); return -1; }
    const Step1PackSet *v = &w->va, *z = &w->bytes; if (!v->rope_window_cos || !v->rope_window_sin || !v->rope_global_cos || !v->rope_global_sin) fail(&s, "the RoPE tables are not loaded");
    for (int i = 0; i < C1_FP_COUNT; i++) fp->front[i] = common(&s, fp_names[i]);
    for (int i = 0; i < C1_AT_COUNT; i++) fp->attn[i] = common(&s, at_names[i]);
    for (int r = 0; r < C1_ROWS; r++) row(&s, fp->layer[r], r);
    for (int i = 0; i < C1_TP_COUNT; i++) {
        const char *n = tp_names[i];
        tp->slot[i] = !strcmp(n, "outh") ? kv->outh : !strcmp(n, "hw") ? given(&s, v->hw, z->hw, (uint64_t)C1_HEAD_TILES*40*2112, n) : !strcmp(n, "mw1") ? given(&s, v->mw1, z->mw1, 129280*512, n) : !strcmp(n, "mw2") ? given(&s, v->mw2, z->mw2, C1_HEAD_ROWS*512, n) : buf(&s, n);
    }
    for (int i = 0; i < C1_CTX_COUNT; i++) {
        const char *n = cx_names[i]; char t[24]; int j = n[strlen(n) - 1] - '0'; memcpy(t, "ctx_", 4); strncpy(t + 4, n, 19)[19] = 0;
        cx->slot[i] = !strcmp(n, "ring") ? buf(&s, "dummy") : isin(n, "rcos rsin kvw roff") ? buf(&s, t) : !strcmp(n, "mpw") ? given(&s, v->mpw, z->mpw, 5120*15360, n) : !strcmp(n, "mps") ? given(&s, v->mps, z->mps, 160*480, n) : !strcmp(n, "mnw") ? given(&s, v->mnw, z->mnw, 10240, n) :
            is_size(n, "wkv") ? given(&s, v->wkv[j], z->wkv[j], 512*5120, n) : is_size(n, "wks") ? given(&s, v->wks[j], z->wks[j], 16*160, n) : is_size(n, "knw") ? given(&s, v->knw[j], z->knw[j], 1024, n) : is_size(n, "wd") ? numbered(&s, "kwd", NL + j) : is_size(n, "ws") ? numbered(&s, "kws", NL + j) : buf(&s, n);
    }
    return s.bad ? -1 : 0;
}
static int differ(const uint64_t *a, const uint64_t *b, int n, const char *const *names, const char *tab, int r, char *err, size_t cap) {
    int bad = 0; for (int i = 0; i < n; i++) if (a[i] != b[i]) { bad++; size_t k = err ? strlen(err) : 0; if (err && k + 100 < cap) snprintf(err + k, cap - k, "%s %d %s: %llx, %llx; ", tab, r, names[i], (unsigned long long)a[i], (unsigned long long)b[i]); } return bad;
}
int step1_pack_compare(const C1Fp *a, const C1Tp *at, const C1Ctx *ac, const C1Fp *b, const C1Tp *bt, const C1Ctx *bc, char *err, size_t cap) {
    if (err && cap) *err = 0;
    int n = differ(a->front, b->front, C1_FP_COUNT, fp_names, "front", 0, err, cap) + differ(a->attn, b->attn, C1_AT_COUNT, at_names, "attention", 0, err, cap) + differ(at->slot, bt->slot, C1_TP_COUNT, tp_names, "tail", 0, err, cap) + differ(ac->slot, bc->slot, C1_CTX_COUNT, cx_names, "draft context", 0, err, cap);
    for (int r = 0; r < C1_ROWS; r++) n += differ(a->layer[r], b->layer[r], C1_L_COUNT, step1_pack_l_names, "row", r, err, cap);
    return n;
}
