// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* One-launch decode step in the server's main program. See step1_main.h.
 */
#include "step1_main.h"

#include <errno.h>
#include <immintrin.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#include "step1_pack.h"
#include "step1_pool.h"
#include "step1_mem.h"
#include "step1_early.h"
#if STEP1_TP == 8
#include "step1_tp8.h"
#include "step1_tp8_set.h"
#endif

#define ATTN_SCALE 0.044194173824159223f   /* 1 / sqrt(512) */
#define EARLY_NS   50000000ull              /* limit of the look for early tokens; then wait as usual */
#define HIST_US    20000u                  /* microsecond bins, the last one holds everything above */

typedef struct { uint32_t bin[HIST_US + 1]; uint64_t n; double sum; } Hist;
enum { P_UP, P_TABLE, P_PACKETS, P_WAIT, P_READ, P_REST, N_PART };          /* host time of one step, in order */
static const char *const part_name[N_PART] = {"inputs", "page table", "packets", "wait", "readback", "between steps"};
enum { WHY_RUN, WHY_SEVERAL, WHY_LIMIT, WHY_NODRAFT, WHY_NONE, N_WHY };                /* what the last tick expected of the next step */
static const char *const why_name[N_WHY] = {"another request came in the same round", "several requests", "above the length limit", "no first token yet", "no request before"};

static struct {
    int on;
    Step1MainArgs a;
    Step1Gpu4Ctx gpu;
    Step1ServeBridge br;
    Step1Gpu4ExtRank ext[4];
    float *cos, *sin;                                   /* [max_pos][32]: the draft context's rotation */
    int (*sync)(void *ctx);
#if STEP1_TP == 8
    uint64_t guard_steps, log_every, next_log, limit, gpu_handoff_in, early_on, overlap_prep, preshuffled, draft_preshuffled, t_early;
#else
    uint64_t guard_steps, log_every, next_log, limit, gpu_handoff_in, early_on, preshuffled, draft_preshuffled, t_early;
#endif
    char hi_obj_path[512], hi_sha_hex[65];
    uint64_t t_bind, t_kick, t_end;                     /* ns: bind of this step, doorbell, results there */
    uint64_t ns_pre, ns_dev, ns_hand, hand_bytes;       /* sums: bind to doorbell, doorbell to end, hand-off copies */
    /* tick */
    uint64_t steps, all_steps, ns_step, last_end;
    uint64_t log_steps, log_acc;
    uint64_t early_guard_missed;
    Hist early;                                         /* tokens sent to the end of the step */
    Hist step, gap;                                     /* host time of one step; end of one step to the end of the next */
    uint64_t widened;
    /* host time of a step, from the bridge's own callbacks: a few clock reads a step */
    Step1BridgeOps own;                                 /* the callbacks as step1_gpu4 made them */
    uint64_t stamps, t_enq, t_read, last_read, ns_table, step_hand0, table_bytes;
    Hist part[N_PART];
    uint64_t eng_seen, why_n[N_WHY];
    int why_next;
} S;

static uint64_t now_ns(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (uint64_t)t.tv_sec * 1000000000ull + (uint64_t)t.tv_nsec;
}
__attribute__((format(printf, 3, 4))) static int fail(char *err, size_t cap, const char *f, ...) {
    va_list v;
    va_start(v, f);
    if (err && cap) vsnprintf(err, cap, f, v);
    va_end(v);
    return -1;
}
static void hist_add(Hist *h, uint64_t ns) {
    const uint64_t us = (ns + 500) / 1000;
    h->bin[us < HIST_US ? us : HIST_US]++; h->n++; h->sum += ns / 1e3;
}
static uint32_t hist_at(const Hist *h, double q) {
    uint64_t c = 0, want = (uint64_t)(q * (double)h->n);
    for (uint32_t i = 0; i <= HIST_US; ++i) if ((c += h->bin[i]) > want) return i;
    return HIST_US;
}
static int env_num(const char *name, uint64_t def, uint64_t *out, char *err, size_t cap) {
    const char *v = getenv(name);
    char *end;
    *out = def;
    if (!v || !*v) return 0;
    errno = 0;
    *out = strtoull(v, &end, 10);
    if (*v < '0' || *v > '9' || *end || errno) return fail(err, cap, "%s=%s: want a number", name, v);
    return 0;
}

/* ---- before anything is loaded */
static Step1Gpu4Manifest set;
#if STEP1_TP == 8
static Step1Tp8Set set8;
#endif

int step1_main_check(const Step1MainArgs *a, char *err, size_t cap) {
    if (!a->kv4) return fail(err, cap, "needs DSV41_KV4=1 (the step reads and writes FP4 KV)");
    if (a->plain) return fail(err, cap, "does nothing with --plain-decode 1");
    if (a->synth && (a->synth < 100 || a->synth > 600)) return fail(err, cap, "synthetic acceptance out of range");
    if (a->conf_sched) return fail(err, cap, "is not supported with --conf-sched 1");
    if (a->host_pages) return fail(err, cap, "is not supported with --host-pages (KV copies are queued by the engine's step only)");
    if (a->pages > STEP1_POOL_PAGES_MAX) return fail(err, cap, "%u KV pages, the step takes at most %u: set --pages", a->pages, STEP1_POOL_PAGES_MAX);
    if (env_num("DSV41_STEP1_GUARD_STEPS", 64, &S.guard_steps, err, cap) || env_num("DSV41_STEP1_LOG", 1000, &S.log_every, err, cap) ||
        env_num("DSV41_STEP1_MAX_POS", UINT32_MAX, &S.limit, err, cap) || env_num("DSV41_STEP1_STAMPS", 1, &S.stamps, err, cap) ||
        env_num("DSV41_STEP1_GPU_HANDOFF_IN", 0, &S.gpu_handoff_in, err, cap) || env_num("DSV41_STEP1_EARLY_TOKENS", 0, &S.early_on, err, cap) ||
#if STEP1_TP == 8
        env_num("DSV41_STEP1_OVERLAP_PREP", 0, &S.overlap_prep, err, cap) ||
#endif
        env_num("DSV41_STEP1_DRAFT_PRESHUFFLED", 1, &S.draft_preshuffled, err, cap) ||
        env_num("DSV41_STEP1_PRESHUFFLED", 1, &S.preshuffled, err, cap)) return -1;
    if (S.draft_preshuffled > 1) return fail(err, cap, "DSV41_STEP1_DRAFT_PRESHUFFLED is 0 or 1");
    if (S.preshuffled > 1) return fail(err, cap, "DSV41_STEP1_PRESHUFFLED is 0 or 1");
    if (S.stamps > 1) return fail(err, cap, "DSV41_STEP1_STAMPS is 0 or 1");
    if (S.early_on > 1) return fail(err, cap, "DSV41_STEP1_EARLY_TOKENS is 0 or 1");
#if STEP1_TP == 8
    if (S.overlap_prep > 1) return fail(err, cap, "DSV41_STEP1_OVERLAP_PREP is 0 or 1");
#endif
    if (S.gpu_handoff_in > 1) return fail(err, cap, "DSV41_STEP1_GPU_HANDOFF_IN is 0 or 1");
    if (S.limit < 16) return fail(err, cap, "DSV41_STEP1_MAX_POS is below 16");
    const char *f = getenv("DSV41_STEP1_SET");
    char why[384] = "";
    if (!f || !*f) return fail(err, cap, "needs DSV41_STEP1_SET=FILE, the list of the nine code objects");
#if STEP1_TP == 8
    if (a->rot_spec[0] == 'v' || a->rot_spec[0] == 'p') return fail(err, cap, "--step1-rot %s is not supported with 8 ranks: the trays would choose by their own clocks", a->rot_spec);
    if (step1_tp8_set_load(f, 4 * step1_tp8_tray(), &set8, why, sizeof why)) return fail(err, cap, "object set: %s", why);
    step1_tp8_set_local(&set8, 4 * step1_tp8_tray(), &set);
    S.preshuffled = (uint64_t)set8.target_tile16; S.draft_preshuffled = (uint64_t)set8.draft_tile16; S.gpu_handoff_in = 1;
    snprintf(S.hi_obj_path, sizeof S.hi_obj_path, "%s", set8.hi_path); snprintf(S.hi_sha_hex, sizeof S.hi_sha_hex, "%s", set8.hi_sha);
    return 0;
#endif
    if (step1_gpu4_load_manifest(f, NULL, NULL, &set, why, sizeof why)) return fail(err, cap, "object set: %s", why);
    for (int i = 0; i < 8; ++i) {
        const int draft = i & 1;
        const char *part = draft ? "draft" : "target";
        const int packed = (int)(draft ? S.draft_preshuffled : S.preshuffled);
        int tile16;
        if (step1_gpu4_verify_kernel(set.obj_paths[i], set.obj_shas[i], draft, &tile16, why, sizeof why))
            return fail(err, cap, "rank %d %s object: %s", i / 2, part, why);
        if (tile16 != packed)
            return fail(err, cap, "rank %d's %s object reads %s weights, DSV41_STEP1_%sPRESHUFFLED=%d loads %s ones",
                        i / 2, part, tile16 ? "preshuffled" : "row-major", draft ? "DRAFT_" : "",
                        packed, packed ? "preshuffled" : "row-major");
    }
    if (step1_gpu4_verify_object(set.wt_path, set.wt_sha, NULL, why, sizeof why))
        return fail(err, cap, "wt_copy object: %s", why);
    S.hi_obj_path[0] = '\0';
    S.hi_sha_hex[0]  = '\0';
    if (S.gpu_handoff_in) {
        const char *ho = getenv("DSV41_STEP1_HI_OBJ");
        const char *hs = getenv("DSV41_STEP1_HI_SHA");
        if (ho && *ho) {
            if (strlen(ho) >= sizeof S.hi_obj_path) return fail(err, cap, "DSV41_STEP1_HI_OBJ path too long");
            snprintf(S.hi_obj_path, sizeof S.hi_obj_path, "%s", ho);
        } else {
            const char *sl = strrchr(set.wt_path, '/');
            const size_t dlen = sl ? (size_t)(sl - set.wt_path) : 0u;
            if (dlen + 16u >= sizeof S.hi_obj_path) return fail(err, cap, "derived hi_copy.co path too long");
            if (sl) snprintf(S.hi_obj_path, sizeof S.hi_obj_path, "%.*s/hi_copy.co", (int)dlen, set.wt_path);
            else    snprintf(S.hi_obj_path, sizeof S.hi_obj_path, "hi_copy.co");
        }
        if (!hs || strlen(hs) != 64u) return fail(err, cap, "DSV41_STEP1_GPU_HANDOFF_IN=1 needs DSV41_STEP1_HI_SHA, the SHA-256 of %s", S.hi_obj_path);
        snprintf(S.hi_sha_hex, sizeof S.hi_sha_hex, "%s", hs);
        if (step1_gpu4_verify_object(S.hi_obj_path, S.hi_sha_hex, NULL, why, sizeof why)) return fail(err, cap, "hi_copy object: %s", why);
    }
    return 0;
}

/* ---- weights */
static void *pk_alloc(void *c, int rank, size_t n, const char *name) {
    const Dsv41MemOps *m = c;
    uint64_t va = 0;
    return step1_mem_add(m->alloc_vram(m->ctx, rank, step1_mem_room(n), &va), rank, n, STEP1_MEM_ONCE, "%s", name);
}
static uint64_t put_ns[4], put_bytes[4];
__attribute__((unused)) static int pk_write(void *c, int rank, void *dst, const void *src, size_t n) {   /* in several threads; src may be the file: then its reads are in this time */
    (void)c;
    const uint64_t t = now_ns();
    step1_mem_put(dst, src, n);
    __atomic_fetch_add(&put_ns[rank], now_ns() - t, __ATOMIC_RELAXED); __atomic_fetch_add(&put_bytes[rank], n, __ATOMIC_RELAXED);
    return 0;
}
static void pk_log(const char *l) { fprintf(stderr, "server: one-launch step: %s\n", l); }

static int load_weights(const Step1MainArgs *a, char *err, size_t cap) {
    static Step1PackRank w[4];
    Step1PackOpt o;
    char why[384] = "";
    memset(&o, 0, sizeof o);
    o.model_dir = a->model_dir;
    o.rope_rows = S.ext[0].rope_rows;
    for (int i = 0; i < 2; ++i) {   /* the server's own host tables, one copy for everything */
        o.eng_table_w[i] = (const void *)(uintptr_t)a->model->engram_base[0].table_w[i];
        o.eng_table_s[i] = (const void *)(uintptr_t)a->model->engram_base[0].table_s[i];
        o.eng_table_w_bytes[i] = (size_t)a->spec[i].total_rows * 256; o.eng_table_s_bytes[i] = (size_t)a->spec[i].total_rows * 8;
        if (!o.eng_table_w[i] || !o.eng_table_s[i]) return fail(err, cap, "the loader has no Engram table %d", i);
    }
    o.mem = (Step1PackMem){(void *)(uintptr_t)a->mem, pk_alloc, pk_write, 1, NULL};
    o.log = pk_log;
    o.tile16 = (int)S.preshuffled;
    o.draft_tile16 = (int)S.draft_preshuffled;
#if STEP1_TP == 8
    o.rank0 = 4 * step1_tp8_tray();
#endif
    const uint64_t need = step1_pack_device_bytes(&o, why, sizeof why);
    if (!need) return fail(err, cap, "weights: %s", why);
    fprintf(stderr, "server: one-launch step: loading %.2f GB of weights per rank\n", need / 1e9);
#ifdef SV_DRY
    (void)w;   /* the plan only: every tensor's name, type and shape, no data */
#else
    const uint64_t t0 = now_ns();
    if (step1_pack_load(&o, w, why, sizeof why)) return fail(err, cap, "weights: %s", why);
    const double wall = (now_ns() - t0) / 1e9;
    fprintf(stderr, "server: one-launch step: weights: %.1f s; thread seconds inside the device writes, per rank: %.0f %.0f %.0f %.0f, bytes %.1f %.1f %.1f %.1f GB\n", wall,
            put_ns[0] / 1e9, put_ns[1] / 1e9, put_ns[2] / 1e9, put_ns[3] / 1e9, put_bytes[0] / 1e9, put_bytes[1] / 1e9, put_bytes[2] / 1e9, put_bytes[3] / 1e9);
    for (int r = 0; r < 4; ++r) STEP1_PACK_COPY(&S.ext[r], &w[r]);
#endif
    return 0;
}

#if STEP1_TP == 8
const char *step1_main_set_sha(void) { return set8.set_sha; }
int step1_main_plan(const char *model_dir, uint32_t pages, uint32_t swa_pages, uint32_t rope_rows) {
    Step1PackOpt o;
    char why[384] = "";
    memset(&o, 0, sizeof o);
    o.model_dir = model_dir; o.rope_rows = rope_rows;
    o.tile16 = (int)S.preshuffled; o.draft_tile16 = (int)S.draft_preshuffled; o.rank0 = 4 * step1_tp8_tray();
    const uint64_t w = step1_pack_device_bytes(&o, why, sizeof why);
    if (!w) { fprintf(stderr, "server: weights: %s\n", why); return -1; }
    const double kv = pages * 40.0 * (double)(dsv41_comp_row_bytes() + dsv41_comp_sc_bytes() + 68), swa = 43.0 * 16 * 528 * swa_pages, rc = 5.0 * C1_RECV_BYTES;
    fprintf(stderr, "server: check only: object set %.12s is good, no device was opened. Per GPU: one-launch weights of ranks %d..%d %.2f GB, KV and index %.2f GB, window KV %.2f GB, "
            "receive memory %.2f GB of its own (4 imports of %.1f MB use address space only)\n", set8.set_sha, o.rank0, o.rank0 + 3, (double)w / 1e9, kv / 1e9, swa / 1e9, rc / 5e9, C1_RECV_BYTES / 1e6);
    return 0;
}
#endif

/* the KV and index pools of the server, shared without a copy */
static int ext_pools(const Step1MainArgs *a, Step1Gpu4ExtRank *x, int r) {
    int bad = 0;
    static const uint64_t rpp[4] = {8, 8, 8, 16};
    x->main_pages = a->pages;
    for (int o = 0; o < 4; ++o) {
        const uint64_t n = rpp[o] * a->pages;
        x->kmd[o] = (uint64_t)(uintptr_t)a->km->comp_kv[r][o];   x->kmd_bytes[o] = n * dsv41_comp_row_bytes();
        x->kms[o] = (uint64_t)(uintptr_t)a->km->comp_sc[r][o];   x->kms_bytes[o] = n * dsv41_comp_sc_bytes();
        x->iplane[o] = (uint64_t)(uintptr_t)a->km->idx_k[r][o];  x->iplane_bytes[o] = n * 64;
        x->iscale[o] = (uint64_t)(uintptr_t)a->km->idx_ks[r][o]; x->iscale_bytes[o] = n * 4;
        bad |= step1_mem_exact(a->km->comp_kv[r][o], x->kmd_bytes[o], "pool.kmd%d", o) | step1_mem_exact(a->km->comp_sc[r][o], x->kms_bytes[o], "pool.kms%d", o) |
               step1_mem_exact(a->km->idx_k[r][o], x->iplane_bytes[o], "pool.iplane%d", o) | step1_mem_exact(a->km->idx_ks[r][o], x->iscale_bytes[o], "pool.iscale%d", o);
        step1_mem_name(a->km->prev_v[r][o], "pool.prev_v%d", o); step1_mem_name(a->km->prev_g[r][o], "pool.prev_g%d", o);
    }
    for (int L = 0; L < KM_SWA_LAYERS; ++L) { step1_mem_name(a->km->swa_kv[r][L], "pool.swa_kv%d", L); step1_mem_name(a->km->swa_sc[r][L], "pool.swa_sc%d", L); }
    return bad;
}

/* the step's own buffers: the guards of step1_gpu4 stay where they are, the tail follows behind them */
static Step1Gpu4KfdOps raw_ops;
static void *tail_coarse(void *c, int g, size_t n) { return step1_mem_add(raw_ops.alloc_vram_coarse(c, g, step1_mem_room(n)), g, n, STEP1_MEM_EACH, "step"); }
static void *tail_fine(void *c, int g, size_t n) { return step1_mem_add(raw_ops.alloc_vram_fine_p2p(c, g, step1_mem_room(n)), g, n, STEP1_MEM_EACH, "step"); }
static void *tail_exec(void *c, int g, size_t n) { return step1_mem_add(raw_ops.alloc_vram_exec(c, g, step1_mem_room(n)), g, n, STEP1_MEM_EACH, "step code"); }
static void *tail_host(void *c, size_t n) { return step1_mem_add(raw_ops.alloc_host_coherent(c, step1_mem_room(n)), -1, n, STEP1_MEM_EACH, "step host"); }
static void name_step(void) {
    for (int r = 0; r < 4; ++r) {
        const Step1Gpu4Rank *k = &S.gpu.rk[r];
        for (uint32_t i = 0; i < k->n_bufs; ++i) step1_mem_name(k->bufs[i].raw_ptr, "step.%s %zu at +%zu", k->bufs[i].name, k->bufs[i].bytes, (size_t)(k->bufs[i].ptr - k->bufs[i].raw_ptr));
        step1_mem_name(k->obj[0].base_va, "code.target"); step1_mem_name(k->obj[1].base_va, "code.draft");
        step1_mem_name(S.gpu.wt_kfd.rk[r].code_base_va, "code.wt_copy"); step1_mem_name(S.gpu.wt_kfd.rk[r].wt_desc_va, "step.wt_desc"); step1_mem_name(S.gpu.wt_kfd.rk[r].karg_va, "step.wt_kargs");
        if (S.gpu.hi_kfd.initialized) {
            step1_mem_name(S.gpu.hi_kfd.rk[r].code_base_va, "code.hi_copy");
            step1_mem_name(S.gpu.hi_kfd.rk[r].hi_desc_va, "step.hi_desc");
            step1_mem_name(S.gpu.hi_kfd.rk[r].karg_va, "step.hi_kargs");
        }
    }
}

/* ---- callbacks of the bridge */

/* device to device through the CPU: rows leave the engine's pages once per hand-off. Device memory is write combined
 * here: plain loads read it 1 to 8 bytes at a time, streaming loads a whole line. Finished and visible on return. */
__attribute__((target("avx2"))) static int hand_copy(void *ctx, void *dst, const void *src, size_t n) {
    (void)ctx;
    const uint64_t t0 = now_ns();
    uint8_t *d = dst;
    const uint8_t *s = src;
    size_t k = n;
    if (!(((uintptr_t)d | (uintptr_t)s) & 15)) {
        _mm_mfence();
        if (!(((uintptr_t)s ^ (uintptr_t)d) & 31)) {
            if (k >= 16 && ((uintptr_t)s & 31)) { _mm_stream_si128((__m128i *)d, _mm_stream_load_si128((__m128i *)(uintptr_t)s)); k -= 16; s += 16; d += 16; }
            for (; k >= 32; k -= 32, s += 32, d += 32) _mm256_stream_si256((__m256i *)d, _mm256_stream_load_si256((const __m256i *)s));
        }
        for (; k >= 16; k -= 16, s += 16, d += 16) _mm_stream_si128((__m128i *)d, _mm_stream_load_si128((__m128i *)(uintptr_t)s));
    }
    if (k) memcpy(d, s, k);
    _mm_sfence();
    S.ns_hand += now_ns() - t0; S.hand_bytes += n;
    return 0;
}

static void early_look(void *ctx) {
    const uint64_t n = S.br.early_steps;
#if STEP1_TP == 8
    step1_tp8_early_wait(EARLY_NS);
#else
    step1_bridge_early_wait(ctx, EARLY_NS);
#endif
    S.t_early = S.br.early_steps != n ? now_ns() : 0;
#if STEP1_TP == 8
    if (S.overlap_prep && S.br.early_n > 0u) step1_bridge_prep_early(ctx);
#endif
}

static int timed_sync(void *ctx) {
#if STEP1_TP == 8
    if (step1_tp8_before(S.stamps || S.br.steps_run < S.guard_steps)) return -1;
#endif
    S.t_kick = now_ns(); S.t_early = 0;
    if (S.br.steps_run + 1 > S.guard_steps) S.gpu.check_guards_on_sync = 0;
    int rc = S.sync(ctx);
#if STEP1_TP == 8
    if (!(rc = step1_tp8_synced(rc))) {
        const uint32_t os = S.br.out_slot & 1u;
        struct { int32_t out[6], verdict[3], mids[5]; } o;
        memcpy(o.out, S.br.rank[0].outh->out[os][0], sizeof o.out);
        for (int i = 0; i < 3; ++i) o.verdict[i] = S.br.rank[0].outh->verdict[os][i][0];
        if (step1_tp8_get(0, o.mids, S.br.rank[0].mids_va, sizeof o.mids)) return -1;
        step1_tp8_hash_out(&o, sizeof o);
    }
#endif
    const uint64_t nth = S.br.steps_run + 1;
    char why[256];
    if (!rc && nth <= S.guard_steps && step1_mem_check(nth & (nth - 1) ? STEP1_MEM_EACH : STEP1_MEM_ONCE, why, sizeof why)) {   /* the weights' tails at steps 1, 2, 4, 8 .. */
        fprintf(stderr, "server: one-launch step: GUARD OVERWRITTEN: %s\n", why); rc = -1;
    }
    S.t_end = now_ns();
    if (nth <= S.guard_steps) S.early_guard_missed = S.br.early_missed;
    if (!rc && S.t_early && nth > S.guard_steps) hist_add(&S.early, S.t_end - S.t_early);
    if (rc) fprintf(stderr, "server: one-launch step: step %llu failed or timed out after %.1f ms: stopping, no further launch\n",
                    (unsigned long long)S.br.steps_run + 1, (S.t_end - S.t_kick) / 1e6);
    S.ns_pre += S.t_kick - S.t_bind; S.ns_dev += S.t_end - S.t_kick;
    return rc;
}

static int timed_enqueue(void *ctx, int rank, const C1Args *args, int is_draft) {
    if (!rank && !is_draft) S.t_enq = now_ns();
    /* Bridge sets args->rot per rank (off/fixed/vote/probe); validate range 0..3. */
    if ((unsigned)rank >= 4 || args->rot < 0 || args->rot > 3) return -1;
#if STEP1_TP == 8
    if (is_draft && S.early_on && step1_tp8_target_copy(rank)) return -1;
#endif
    return S.own.enqueue_step(ctx, rank, args, is_draft);
}
static int timed_put(void *ctx, int rank, uint64_t va, const void *src, size_t n) {
#if STEP1_TP == 8
    /* all inputs of a step except the lists of the copy kernels, which hold addresses */
    if (!rank && va != S.br.rank[0].wt_desc_va && va != S.br.rank[0].bank[1].wt_desc_va && va != S.br.rank[0].hi_desc_va) step1_tp8_hash_in(src, n);
#endif
    const uint64_t bt0 = S.br.rank[rank].btab_va;
    const uint64_t bt_end = bt0 + (uint64_t)C1_BCOLS * 4u;
    if (!(va >= bt0 && va < bt_end)) return S.own.put_dev(ctx, rank, va, src, n);
    const uint64_t t0 = now_ns();
    const int rc = S.own.put_dev(ctx, rank, va, src, n);
    S.ns_table += now_ns() - t0; S.table_bytes += n;
    return rc;
}
static int timed_get(void *ctx, int rank, void *dst, uint64_t va, size_t n) {
    const Step1BridgeRank *k = &S.br.rank[rank];
    const int need = S.stamps || step1_serve_bridge_needs_stamps(&S.br);
    if (!need && va == k->recv_va + C1_STOP_OFF + STEP1_BR_LITE_PAD) { for (size_t i = 0; i < n / 4; ++i) ((uint32_t *)dst)[i] = 1; return 0; }
#if STEP1_TP == 8
    if (!need && (va == k->bank[0].tcom_va + STEP1_BR_TCOM_EXIT_OFF ||
                  (k->has_bank1 && va == k->bank[1].tcom_va + STEP1_BR_TCOM_EXIT_OFF))) {
        for (size_t i = 0; i < n / 8; ++i) ((int64_t *)dst)[i] = 1;
        return 0;
    }
    int rc = step1_tp8_get(rank, dst, va, n);
    if (rc > 0) rc = S.own.get_dev(ctx, rank, dst, va, n);
#else
    if (!need && va == k->tcom_va + STEP1_BR_TCOM_EXIT_OFF) { for (size_t i = 0; i < n / 8; ++i) ((int64_t *)dst)[i] = 1; return 0; }
    const int rc = S.own.get_dev(ctx, rank, dst, va, n);
#endif
    if (va == k->mids_va) S.t_read = now_ns();          /* the last read of a step */
    return rc;
}

/* the paged side of request `slot`: called before every one-launch step and before the engine takes the request back */
static int bind_req(void *ctx, uint32_t slot, Step1PagedSwa swa[4], Step1PagedComp comp[4]) {
    const Step1MainArgs *a = ctx;
    S.t_bind = now_ns(); S.ns_table = 0; S.step_hand0 = S.ns_hand;
    if (slot >= a->max_reqs || !a->sv->tok[slot]) return -1;
    const Dsv41TextState *st = &a->sv->st[slot];
    /* a pending compressor input exists exactly at odd positions, in one of the request's own four slots */
    if (st->position & 1 ? st->prior >= 4 * a->max_reqs || st->prior / 4 != slot : st->prior != DSV41_NO_TAIL) {
        fprintf(stderr, "server: one-launch step: request in slot %u at position %u has compressor slot %u\n", slot, st->position, st->prior);
        return -1;
    }
    for (int i = 0; i < SV_DRAFT_B && (uint32_t)i < a->sv->n_draft[slot]; ++i) if (a->sv->draft[slot][i] >= SV_VOCAB) return -1;
#if STEP1_TP == 8
    {   /* the pages of the window are no input of the kernels, but the trays must agree on them too */
        const uint32_t p = st->position / 16, first = p > 8 ? p - 8 : 0, h[4] = {slot, st->position, st->prior, a->sv->n_draft[slot]};
        step1_tp8_hash_in(h, sizeof h);
        step1_tp8_hash_in(a->sv->bt_swa + (uint64_t)slot * a->max_pages_req + first, (p - first + 1) * 4ull);
    }
#endif
    for (int r = 0; r < 4; ++r) {
        for (int L = 0; L < KM_SWA_LAYERS; ++L) { swa[r].swa_kv[L] = a->km->swa_kv[r][L]; swa[r].swa_sc[L] = a->km->swa_sc[r][L]; }
        swa[r].swa_pages = a->swa_pages;
        swa[r].bt_swa = a->sv->bt_swa + (uint64_t)slot * a->max_pages_req;
        swa[r].n_bt_swa = a->max_pages_req;
        for (int o = 0; o < 3; ++o) { comp[r].prev_v[o] = (float *)(void *)a->km->prev_v[r][o]; comp[r].prev_g[o] = (float *)(void *)a->km->prev_g[r][o]; }
        comp[r].n_prev_slots = 4 * a->max_reqs;
        comp[r].prior_slot = st->prior;
    }
    return 0;
}

/* ---- start */
int step1_main_start(const Step1MainArgs *a, char *err, size_t cap) {
    char why[384] = "";
    if (S.on) return fail(err, cap, "started twice");
    S.a = *a;
    a = &S.a;
    if (a->e->n_rank != 4) return fail(err, cap, "needs four GPUs");
    for (int r = 0; r < 4; ++r) if (dsv41_engine_gpu(a->e, r) != r) return fail(err, cap, "rank %d is not on GPU %d", r, r);
    if (a->km->full_pages != a->pages || a->km->swa_pages != a->swa_pages || a->km->slots != 4 * a->max_reqs)
        return fail(err, cap, "the KV pools differ from the server's settings");
    const uint32_t rope_rows = a->max_pos + 16;   /* the draft reads up to 10 positions behind a step's first row */
    for (int r = 0; r < 4; ++r) { S.ext[r].rope_rows = rope_rows; if (ext_pools(a, &S.ext[r], r)) return fail(err, cap, "a KV pool of rank %d is not in the table of allocations", r); }
#ifdef SV_DRY
    if (getenv("DSV41_DRY_STEP1_PLAN") && load_weights(a, err, cap)) return -1;
    if (step1_standin_weights(a, S.ext, err, cap)) return -1;
#else
    if (load_weights(a, err, cap)) return -1;
#endif
    for (int r = 0; r < 4; ++r) for (int i = 0; i < 2; ++i) {   /* both decode paths must hash alike */
        const Dsv41EngramSpec *s = &a->spec[i];
        if (memcmp(S.ext[r].eng_primes[i], s->primes, sizeof s->primes) || memcmp(S.ext[r].eng_offsets[i], s->offsets, sizeof s->offsets) ||
            memcmp(S.ext[r].eng_mult[i], s->mult, sizeof s->mult) || S.ext[r].eng_pad_id[i] != s->pad_id || S.ext[r].eng_row0[i])
            return fail(err, cap, "Engram constants of rank %d, table %d differ from the engine's", r, i);
    }
    S.cos = malloc((size_t)a->max_pos * 128); S.sin = malloc((size_t)a->max_pos * 128);
    if (!S.cos || !S.sin) return fail(err, cap, "host memory for the draft's rotation tables");
    for (size_t i = 0; i < (size_t)a->max_pos * 32; ++i) { S.cos[i] = a->rot_plain[2 * i]; S.sin[i] = a->rot_plain[2 * i + 1]; }

    int map[4];
    for (int r = 0; r < 4; ++r) map[r] = dsv41_engine_gpu(a->e, r);
    Step1Gpu4KfdOps ops = step1_main_kfd_ops();
    raw_ops = ops;
    ops.alloc_vram_coarse = tail_coarse; ops.alloc_vram_fine_p2p = tail_fine; ops.alloc_vram_exec = tail_exec; ops.alloc_host_coherent = tail_host;
#if STEP1_TP == 8
    ops.alloc_vram_fine_p2p = step1_tp8_alloc; ops.share_recv = step1_tp8_share; ops.ring = step1_tp8_ring; ops.rank0 = 4 * step1_tp8_tray();
#endif
    if (step1_gpu4_init(&S.gpu, &ops, NULL, map, set.objs, set.wt_path, set.wt_sha, S.ext, 1, ATTN_SCALE, 1, why, sizeof why))
        return fail(err, cap, "%s", why[0] ? why : "step1_gpu4_init");
    if (S.gpu_handoff_in) {
        if (step1_gpu4_init_hi_copy(&S.gpu, S.hi_obj_path, S.hi_sha_hex[0] ? S.hi_sha_hex : NULL, why, sizeof why))
            return fail(err, cap, "hi_copy: %s", why[0] ? why : "step1_gpu4_init_hi_copy");
        fprintf(stderr, "server: one-launch step: GPU handoff-in enabled (%s)\n", S.hi_obj_path);
    }
    S.sync = S.gpu.bridge_ops.kick_and_sync;
    S.gpu.bridge_ops.kick_and_sync = timed_sync;
    S.gpu.bridge_ops.handoff_copy = hand_copy;
    S.own = S.gpu.bridge_ops;
    S.gpu.bridge_ops.enqueue_step = timed_enqueue; S.gpu.bridge_ops.put_dev = timed_put; S.gpu.bridge_ops.get_dev = timed_get;
    if (S.limit > a->max_pos) S.limit = a->max_pos;
    /* the bridge keeps 5 more positions free for the draft's rotation; those rows exist (rope_rows), the pages need only the step's six */
    if (step1_gpu4_bind_bridge(&S.gpu, &S.br, 1, dsv41_kv4() ? 1 : 0, a->max_reqs, (uint32_t)S.limit + 5)) return fail(err, cap, "bridge init");
    const char *rspec = a->rot_spec[0] ? a->rot_spec : "0,0,0,0";
    if (step1_serve_bridge_set_rot(&S.br, rspec, why, sizeof why)) return fail(err, cap, "%s", why);
    step1_serve_bridge_set_fast_host(&S.br, a->fast_host ? 1 : 0);
#if STEP1_TP == 8
    step1_serve_bridge_set_overlap_prep(&S.br, S.overlap_prep ? 1 : 0);
#endif
    S.gpu.fast_host = a->fast_host ? 1 : 0;
    if (step1_gpu4_clear_format_bufs(&S.gpu, &S.br)) return fail(err, cap, "the format buffers were not cleared");
#ifdef SV_DRY
    step1_standin_attach(a, &S.gpu, &S.br);
#endif
    if (S.early_on) {
        S.br.early_tokens = dsv41_serve_early_tokens; S.br.early_ctx = a->sv;
    }
#if STEP1_TP == 8
    if (S.early_on || S.overlap_prep) {
#else
    if (S.early_on) {
#endif
        S.gpu.after_kick = early_look; S.gpu.after_kick_ctx = &S.br;
    }
    dsv41_serve_attach_step1(a->sv, &S.br, bind_req, &S.a, S.cos, S.sin);
    name_step();
    step1_mem_print();
    if (step1_mem_check(STEP1_MEM_ONCE, why, sizeof why)) return fail(err, cap, "before the first step: %s", why);
#if STEP1_TP == 8
    if (step1_tp8_attach(&S.gpu, &S.br, a->sv, why, sizeof why)) return fail(err, cap, "8 ranks: %s", why);
#endif
    S.next_log = S.log_every; S.why_next = WHY_NONE;
    if (S.br.rot_mode == STEP1_ROT_OFF || S.br.rot_mode == STEP1_ROT_FIXED)
        fprintf(stderr, "server: one-launch step: fixed rotation %d,%d,%d,%d\n",
                S.br.rot[0], S.br.rot[1], S.br.rot[2], S.br.rot[3]);
    else
        fprintf(stderr, "server: one-launch step: rotation mode %s (initial %d,%d,%d,%d)\n",
                rspec, S.br.rot[0], S.br.rot[1], S.br.rot[2], S.br.rot[3]);
    fprintf(stderr, "server: one-launch step: draft weights %s\n", S.draft_preshuffled ? "preshuffled" : "row-major");
    fprintf(stderr, "server: one-launch step: target weights %s\n", S.preshuffled ? "preshuffled" : "row-major");
    fprintf(stderr, "server: one-launch step: fast host prep %s\n", S.br.fast_host ? "on" : "off");
    fprintf(stderr, "server: one-launch step: widen mode %s\n", a->widen_active ? "active-only" : "all-slots");
    if (S.early_on) fprintf(stderr, "server: one-launch step: early tokens on\n");
#if STEP1_TP == 8
    fprintf(stderr, "server: one-launch step: overlap prep %s\n", S.br.overlap_prep ? "on" : "off");
    if (step1_tp8_ready(why, sizeof why)) return fail(err, cap, "8 ranks: %s", why);
#endif
    S.on = 1;
    Step1Gpu4MemSummary m;
    step1_gpu4_mem_summary(&S.gpu, &m);
    fprintf(stderr, "server: one-launch step on: object set %.12s, a lone request up to position %u, step buffers %.1f MB per rank, guards compared for %llu steps, stamps read: %s\n",
            set.set_sha256, (uint32_t)S.limit, (m.step_coarse_vram_bytes + m.step_fine_p2p_bytes + m.step_exec_vram_bytes) / 1e6, (unsigned long long)S.guard_steps, S.stamps ? "yes" : "no");
    return 0;
}

/* ---- after every poll */

/* The step always has six rows. A lone request has fewer in two places: after its prefill (the first token, no drafts yet)
 * and near its token limit. Give it six: missing drafts are filled with the anchor. That changes no output, a draft
 * counts only when it equals the model's own token, and the request ends at its limit inside a step as it does at an
 * end token. The scheduler's budget and page table have room for 16 tokens past the limit. */
static int widen(Dsv41Serve *s) {
    uint32_t at = s->max_reqs;
    for (uint32_t i = 0; i < s->max_reqs; ++i) {
        const uint32_t st = s->reqs[i].state;
        if (S.a.widen_active ? (st == SV_PREFILLING || st == SV_DECODING) : (st != SV_FREE)) {
            if (at != s->max_reqs) return WHY_SEVERAL;
            at = i;
        }
    }
    if (at == s->max_reqs) return WHY_NONE;
    if (s->reqs[at].state != SV_DECODING || !s->tok[at] || !s->n_draft[at]) return WHY_NODRAFT;
    const uint32_t p = s->st[at].position;
    if (!step1_serve_bridge_can_handle(&S.br, 1, 1, SV_DRAFT_B, (int)s->plain, s->synthetic_al, at, p, (p + SV_DRAFT_B + SV_PAGE - 1) / SV_PAGE)) return WHY_LIMIT;
    if (s->n_draft[at] == SV_DRAFT_B && s->reqs[at].draft_b == SV_DRAFT_B) return WHY_RUN;
    for (uint32_t q = s->n_draft[at]; q < SV_DRAFT_B; ++q) s->draft[at][q] = s->draft[at][0];
    s->n_draft[at] = SV_DRAFT_B;
    s->reqs[at].draft_b = SV_DRAFT_B;
    S.widened++;
    return WHY_RUN;
}

static void line(const char *what, uint64_t steps, uint64_t acc) {
    fprintf(stderr, "server: one-launch step: %s%llu steps, %llu tokens, %.3f per step; ms per step: median %.3f, p90 %.3f, mean %.3f (device %.3f)\n", what,
            (unsigned long long)steps, (unsigned long long)acc, steps ? (double)acc / steps : 0.0, hist_at(&S.step, .5) / 1e3, hist_at(&S.step, .9) / 1e3,
            S.step.n ? S.step.sum / S.step.n / 1e3 : 0.0, S.br.steps_run ? S.ns_dev / 1e6 / S.br.steps_run : 0.0);
}

void step1_main_tick(void) {
    if (!S.on) return;
    Dsv41Serve *s = S.a.sv;
    const uint64_t d = s->step1_steps - S.steps, all = s->steps - S.all_steps, eng = s->verify_steps - s->step1_steps;
    S.why_n[S.why_next] += eng - S.eng_seen; S.eng_seen = eng;
    if (d == 1 && all == 1) {
        hist_add(&S.part[P_UP], S.t_enq - S.t_bind - S.ns_table - (S.ns_hand - S.step_hand0)); hist_add(&S.part[P_TABLE], S.ns_table);
        hist_add(&S.part[P_PACKETS], S.t_kick - S.t_enq); hist_add(&S.part[P_WAIT], S.t_end - S.t_kick); hist_add(&S.part[P_READ], S.t_read - S.t_end);
        if (S.last_read) hist_add(&S.part[P_REST], S.t_bind - S.last_read);
        S.last_read = S.t_read;
    } else S.last_read = 0;
    if (d == 1 && all == 1) {
        hist_add(&S.step, s->ns_step - S.ns_step);
        if (S.last_end) hist_add(&S.gap, S.t_end - S.last_end);
        S.last_end = S.t_end;
    } else S.last_end = 0;
    S.steps = s->step1_steps; S.all_steps = s->steps; S.ns_step = s->ns_step;
    if (S.log_every && S.steps >= S.next_log) {
        line("", S.steps - S.log_steps, s->step1_accepted - S.log_acc);
        S.log_steps = S.steps; S.log_acc = s->step1_accepted;
        S.next_log = S.steps + S.log_every;
    }
    S.why_next = widen(s);
}

int step1_main_report(void) {
    int bad = 0;
    if (!S.on) return 0;
    const Dsv41Serve *s = S.a.sv;
    const uint64_t n = S.br.steps_run ? S.br.steps_run : 1;
    line(S.br.faulted ? "ENDED BY A FAULT: " : "total: ", s->step1_steps, s->step1_accepted);
    fprintf(stderr, "server: one-launch step: from step end to step end ms: median %.3f, p90 %.3f (%llu); host us per step: before the doorbell %.1f, device %.1f\n",
            hist_at(&S.gap, .5) / 1e3, hist_at(&S.gap, .9) / 1e3, (unsigned long long)S.gap.n, S.ns_pre / 1e3 / n, S.ns_dev / 1e3 / n);
    fprintf(stderr, "server: one-launch step: %llu hand-offs in (%.3f ms, %.2f MB each), %llu out, %llu verify steps by the engine, %llu steps filled to six rows\n",
            (unsigned long long)S.br.handoffs_in, S.br.handoffs_in ? S.ns_hand / 1e6 / S.br.handoffs_in : 0.0, S.br.handoffs_in ? S.hand_bytes / 1e6 / S.br.handoffs_in : 0.0,
            (unsigned long long)S.br.handoffs_out, (unsigned long long)(s->verify_steps - s->step1_steps), (unsigned long long)S.widened);
    if (S.early_on) {
        fprintf(stderr, "server: one-launch step: early tokens: %llu steps, %llu missed; sent before the step's end, us: median %u, p10 %u, p90 %u (%llu)\n", (unsigned long long)S.br.early_steps,
                (unsigned long long)S.br.early_missed, hist_at(&S.early, .5), hist_at(&S.early, .1), hist_at(&S.early, .9), (unsigned long long)S.early.n);
        fprintf(stderr, "server: one-launch step: early misses during guard steps: %llu, after guard steps: %llu\n",
                (unsigned long long)S.early_guard_missed, (unsigned long long)(S.br.early_missed - S.early_guard_missed));
    }
    if (S.gpu_handoff_in)
        fprintf(stderr, "server: one-launch step: GPU handoff-in launches: %llu\n", (unsigned long long)S.br.hi_kernel_launches);
    fprintf(stderr, "server: one-launch step: host us per step, median (mean):");
    for (int i = 0; i < N_PART; ++i) fprintf(stderr, "%s %s %u (%.1f)", i ? "," : "", part_name[i], hist_at(&S.part[i], .5), S.part[i].n ? S.part[i].sum / S.part[i].n : 0.0);
    fprintf(stderr, "; page table %.1f KB a step, guards compared in %llu steps (part of wait), stamps read: %s\n", S.table_bytes / 1e3 / n,
            (unsigned long long)(S.br.steps_run < S.guard_steps ? S.br.steps_run : S.guard_steps), S.stamps ? "yes" : "no");
#if STEP1_TP == 8
    fprintf(stderr, "server: one-launch step: final rotation %d,%d,%d,%d (changes %llu); fast_host %s (btab full %llu, delta %llu, avg delta %.1f B); overlap_prep %s (preps %llu, hits %llu, aborts %llu, wt_hits %llu)\n",
            S.br.rot[0], S.br.rot[1], S.br.rot[2], S.br.rot[3], (unsigned long long)S.br.rot_changes,
            S.br.fast_host ? "on" : "off", (unsigned long long)S.br.btab_full_writes,
            (unsigned long long)S.br.btab_delta_writes,
            S.br.btab_delta_writes ? (double)S.br.btab_delta_bytes / S.br.btab_delta_writes : 0.0,
            S.br.overlap_prep ? "on" : "off", (unsigned long long)S.br.overlap_preps,
            (unsigned long long)S.br.overlap_hits, (unsigned long long)S.br.overlap_aborts,
            (unsigned long long)S.br.overlap_wt_hits);
#else
    fprintf(stderr, "server: one-launch step: final rotation %d,%d,%d,%d (changes %llu); fast_host %s (btab full %llu, delta %llu, avg delta %.1f B)\n",
            S.br.rot[0], S.br.rot[1], S.br.rot[2], S.br.rot[3], (unsigned long long)S.br.rot_changes,
            S.br.fast_host ? "on" : "off", (unsigned long long)S.br.btab_full_writes,
            (unsigned long long)S.br.btab_delta_writes,
            S.br.btab_delta_writes ? (double)S.br.btab_delta_bytes / S.br.btab_delta_writes : 0.0);
#endif
    fprintf(stderr, "server: one-launch step: fallback: %llu verify steps by the engine", (unsigned long long)S.eng_seen);
    for (int i = 0; i < N_WHY; ++i) if (S.why_n[i]) fprintf(stderr, ", %s: %llu", why_name[i], (unsigned long long)S.why_n[i]);
    fputc('\n', stderr);
    char why[256] = "";
    if (!S.br.faulted && (bad = step1_gpu4_check_guards(&S.gpu, why, sizeof why) != 0)) fprintf(stderr, "server: one-launch step: GUARD OVERWRITTEN: %s\n", why);
    if (!S.br.faulted && step1_mem_check(STEP1_MEM_ONCE, why, sizeof why)) { bad = 1; fprintf(stderr, "server: one-launch step: GUARD OVERWRITTEN: %s\n", why); }
#ifdef SV_DRY
    step1_standin_report();
#endif
    return bad;
}

#ifndef SV_DRY
Step1Gpu4KfdOps step1_main_kfd_ops(void) { return step1_gpu4_real_kfd_ops(); }
#endif
