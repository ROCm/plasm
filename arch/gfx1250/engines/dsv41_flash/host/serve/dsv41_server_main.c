/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * DSv4.1 Flash token-id server (Plasm, own source): E0 loader -> engine (4 ranks) -> KV memory
 * (kvmem) -> serving core (scheduler, radix, text) -> HTTP SSE front (openai_proxy.py backend protocol).
 *
 *   dsv41_server --model DIR [--port N] [--max-reqs N] [--ctx N] [--pages N] [--flags N]
 *                [--blobs DIR[:DIR...]] [--lut FILE] [--synthetic-al N.NN] [--seed N] [--steps N]
 *
 * Real build (kfd_mgpu): GPU window only. Dry build (-DSV_DRY, fake kfd): the loader verifies the shard
 * headers and assigns every weight a lazily mapped (MAP_NORESERVE) address; nothing runs on a device.
 * The dry build proves the wiring: every weight reference the builders need exists and has the size
 * the builders expect, and the first steps pass plan, index and kernarg checks.
 *
 * Hang safety: one step in flight; kfd_mgpu_sync_all times out (-1) and the server then stops
 * (no further enqueue), reports, and exits non-zero. SIGINT / SIGTERM stop after the current step.
 */
#define _GNU_SOURCE
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>

#include "dsv41_http.h"
#include "dsv41_kvmem.h"
#include "dsv41_kv_xfer.h"
#include "dsv41_offload.h"
#include "dsv41_restore_fit.h"
#include "dsv41_model_loader.h"
#include "dsv41_ws_n32k4.h"
#include "dsv41_index_plan.h"
#include "dsv41_serve.h"
#ifdef SV_DRY
#include "fake_kfd.h"
#endif
#ifdef DSV41_WITH_STEP1
#include "step1_early.h"
#include "step1_main.h"
#include "step1_mem.h"
#if STEP1_TP == 8
#include "step1_tp8.h"
#endif
#endif

#define KFD_ALLOC_VRAM_PUBLIC 0xB0000001u
extern void   *kfd_mgpu_alloc_vram(int, uint64_t, uint32_t);
extern void   *kfd_mgpu_alloc_shared(uint64_t);
extern int64_t kfd_mgpu_sync_all(void);

static volatile sig_atomic_t stop_flag;
static void on_signal(int s) { (void)s; stop_flag = 1; }

static Dsv41Engine e;
static Dsv41EngineText x;
static Dsv41KvMem km;
static Dsv41Model model;
static Dsv41Serve sv;
static Dsv41Http hs;
static Dsv41EngramSpec spec[2];
static uint32_t lut[SV_VOCAB];
static Dsv41KvXfer xf;
static Dsv41ServeOffload ofl;

/* ---- loader memory: VRAM on the rank's GPU (host-visible BAR), Engram tables in coherent host memory */
#ifdef SV_DRY
/* every dry allocation, so the dry copy engine can check each segment lies inside one */
static struct { uintptr_t a; size_t n; } dry_reg[1 << 18];
static uint32_t dry_nreg;
static void dry_note(void *p, uint64_t n) {
    if (dry_nreg < (1u << 18)) { dry_reg[dry_nreg].a = (uintptr_t)p; dry_reg[dry_nreg++].n = n; }
}
static void *lazy(size_t n) {
    void *p = mmap(NULL, (n + 4095) & ~(size_t)4095, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
    if (p == MAP_FAILED) return NULL;
    dry_note(p, n);
    return p;
}
static int dry_inside(uint64_t a, uint64_t n) {
    for (uint32_t i = 0; i < dry_nreg; ++i)
        if (a >= dry_reg[i].a && a + n <= dry_reg[i].a + dry_reg[i].n) return 1;
    return 0;
}
static void *m_vram(void *c, int r, size_t n, uint64_t *va) { (void)c; (void)r; void *p = lazy(n); *va = (uint64_t)(uintptr_t)p; return p; }
static void *m_host(void *c, size_t n, uint64_t *va) { (void)c; void *p = lazy(n); *va = (uint64_t)(uintptr_t)p; return p; }
static void m_free_vram(void *c, int r, void *p, size_t n) { (void)c; (void)r; if (p) munmap(p, (n + 4095) & ~(size_t)4095); }
static void m_free_host(void *c, void *p, size_t n) { (void)c; if (p) munmap(p, (n + 4095) & ~(size_t)4095); }
#else
static void *m_vram(void *c, int r, size_t n, uint64_t *va) {
    (void)c;
    void *p = kfd_mgpu_alloc_vram(dsv41_engine_gpu(&e, r), (n + 4095) & ~(size_t)4095, KFD_ALLOC_VRAM_PUBLIC);
    *va = (uint64_t)(uintptr_t)p;
    return p;
}
static void *m_host(void *c, size_t n, uint64_t *va) {
    (void)c;
    void *p = kfd_mgpu_alloc_shared((n + 4095) & ~(size_t)4095);
    *va = (uint64_t)(uintptr_t)p;
    return p;
}
/* kfd_mgpu frees everything at fini */
static void m_free_vram(void *c, int r, void *p, size_t n) { (void)c; (void)r; (void)p; (void)n; }
static void m_free_host(void *c, void *p, size_t n) { (void)c; (void)p; (void)n; }
#endif

/* GPU-visible, CPU-writable per-rank buffer (same VA on the rank), zeroed */
static void *gpu_buf(int r, size_t n) {
    uint64_t va;
    void *p = m_vram(NULL, r, (n + 63) & ~(size_t)63, &va);
    if (p) memset(p, 0, n);
    return p;
}

#ifdef SV_DRY
/* no device: run the queued KV copies with the CPU reference of the copy kernel (byte exact on the
 * kvmem planes in host memory); entries [ran, fake_n) of the fake queue log */
extern void dsv41_seg_copy_cpu(const Dsv41SegCopyArgs *a);
static uint32_t ran, dry_rb_seen;
static void dry_copies(void) {
    for (; ran < fake_n; ++ran) {
        const FakeEnq *q = &fake_log[ran];
        if (e.rb_stage[0] && q->desc == e.rb_code[q->gpu]) { ++dry_rb_seen; continue; }   /* run after the mock */
        if (!xf.n_rank || q->desc != xf.code[q->gpu]) continue;
        const Dsv41SegCopyArgs *a = q->karg;
        for (uint32_t k = 0; k < a->n_segs; ++k)
            if (!dry_inside(a->segs[k].src, a->segs[k].bytes) || !dry_inside(a->segs[k].dst, a->segs[k].bytes)) {
                fprintf(stderr, "server: dry copy gpu %d ticket %llu segment %u/%u: src %#llx dst %#llx bytes %u outside every allocation\n",
                        q->gpu, (unsigned long long)a->ticket, k, a->n_segs, (unsigned long long)a->segs[k].src,
                        (unsigned long long)a->segs[k].dst, a->segs[k].bytes);
                abort();
            }
        dsv41_seg_copy_cpu(a);
    }
}
#endif
/* KV copies: queued at the next step (engine pre_step) or, when no step runs, by the idle kick */
static uint32_t xf_flush(void *c) { return dsv41_kv_xfer_flush(c); }
static int xf_fit(void *c, uint32_t full, uint32_t swa) { return dsv41_restore_fit(c, full, swa); }
static uint32_t xf_kick(void *c) {
    const uint32_t n = dsv41_kv_xfer_kick(c);
#ifdef SV_DRY
    dry_copies();
#endif
    return n;
}

/* First drain already enqueued copies (including a flush without a kick).
 * A sticky device error forbids submitting another batch. */
static int xf_drain(void *c) {
    if (kfd_mgpu_sync_all() < 0) return -1;
    xf_kick(c);
    return kfd_mgpu_sync_all() < 0 ? -1 : 0;
}

/* one step in flight: drain every queue (bounded wait in kfd_mgpu_sync_all) */
#ifdef SV_DRY
static uint64_t dry_skipped_max, dry_unbuilt_max;
#endif
static int wait_device(void *ctx, Dsv41Engine *en, Dsv41EngineText *xt) {
    (void)ctx;
#ifdef SV_DRY
    /* no device: a deterministic model (token at position P = 7 P + 3 + 1009 f mod vocab, f = the request's
     * first prompt token), drafts always right after the anchor; every rank the same, no exchange errors */
    const Dsv41TextBatch *t = &xt->t;
    if (((getenv("DSV41_KICK_PREFIX") && !strcmp(getenv("DSV41_KICK_PREFIX"),"1")) ||
         (getenv("DSV41_PIPE_LAYERS") && !strcmp(getenv("DSV41_PIPE_LAYERS"),"1"))) && !en->pre_step) {
        static uint32_t old_kicks;
        static uint64_t early;
        uint32_t np = 0;
        const int pipeline = fake_kicks - old_kicks == 4;
        if (pipeline) {
            if (!getenv("DSV41_PIPE_LAYERS") || strcmp(getenv("DSV41_PIPE_LAYERS"), "1")) return -1;
        } else if (en->early_kicks != early) {
            if (fake_kicks - old_kicks != 2 || en->early_kicks != early + 1) return -1;
            np = fake_kick_n[old_kicks % 64];
            if (!np || np >= fake_n || np % 4) return -1;
        } else if (fake_kicks - old_kicks != 1) return -1;
        if (fake_kick_n[(fake_kicks-1)%64] != fake_n) return -1;
        uint32_t count[4] = {0}, part = 0;
        if (pipeline && !fake_kick_n[old_kicks % 64]) return -1;
        for (uint32_t i = 0; i < fake_n; i++) {
            if (pipeline && i == fake_kick_n[(old_kicks + part) % 64]) {
                for (int j = 0; j < 4; j++) if (!count[j] || count[j] != count[0]) return -1;
                memset(count, 0, sizeof count);
                if (++part >= 4) return -1;
            }
            if (np && i == np) for (int j = 0; j < 4; j++) if (count[j] != np/4) return -1;
            const FakeEnq *p = &fake_log[i];
            if ((unsigned)p->gpu >= 4 || !p->desc || !p->karg || !p->grid_x ||
                ((p->sys == 1) != (count[p->gpu] == 0))) return -1;
            count[p->gpu]++;
        }
        for (int j = 0; j < 4; j++) if (count[j] != count[0]) return -1;
        if (pipeline && part != 3) return -1;
        old_kicks = fake_kicks;
        early = en->early_kicks;
    }
    dry_copies();
    fake_n = 0; ran = 0;   /* the fake queue log is per step here (it aborts when full) */
    if (en->last_skipped > dry_skipped_max) dry_skipped_max = en->last_skipped;
    if (en->last_unbuilt > dry_unbuilt_max) dry_unbuilt_max = en->last_unbuilt;
    for (int r = 0; r < en->n_rank; ++r) {
        uint32_t *top = dsv41_engine_buf(en, r, B_TOP_IDS), *dk = dsv41_engine_buf(en, r, B_DKEEP), *dn = dsv41_engine_buf(en, r, B_DNEXT);
        const uint32_t keep_runs = t->keep_runs ? t->keep_runs : t->batch;
        if (t->keep_rows && !t->no_logits) {
            const uint32_t p0_i = xt->seed_head ? keep_runs : t->keep_rows;
            const uint32_t p1_i = xt->seed_head ? t->batch : t->rows;
            for (uint32_t k = p0_i; k < p1_i; ++k) top[k] = 0xDEADBEEFu;   /* cut runs produce no logits */
        }
        for (uint32_t j = 0; j < keep_runs; ++j) {
            const Dsv41DraftRun *run = &t->wire.runs[j];
            const uint32_t p0 = t->before[j].position, sl = (uint32_t)(t->live[j] - sv.st);
            const uint64_t fo = 1009ull * (sl < SV_MAX_REQS && sv.tok[sl] ? sv.tok[sl][0] : 0) + 3;
#define TOK(P) ((uint32_t)((7ull * (P) + fo) % SV_VOCAB))
            if (xt->seed_head) top[j] = TOK(p0 + run->width);
            else for (uint32_t h = 0; h < run->width; ++h) top[run->first + h] = TOK(p0 + h + 1);
            if (j < t->verifies) {
                uint32_t keep = 1;
                while (keep < run->width && t->tokens[run->first + keep] == top[run->first + keep - 1]) keep++;
                if (run->forced) keep = run->forced;   /* benchmark cut (advance kernel: forced = 1..width) */
                dk[j] = keep;
                for (uint32_t k = 0; k < 6; ++k) dn[6 * j + k] = TOK(p0 + keep + k);
                float *cf = dsv41_engine_buf(en, r, B_DCONF);   /* confidence logits in [-3, 5): mixed widths */
                if (cf) for (uint32_t k = 0; k < 5; ++k) {
                    uint64_t h = (p0 + keep) * 0x9E3779B97F4A7C15ull ^ (fo << 8) ^ k;
                    h ^= h >> 29; h *= 0xBF58476D1CE4E5B9ull; h ^= h >> 32;
                    cf[5 * j + k] = -3.0f + 8.0f * (float)(h & 0xffff) / 65536.0f;
                }
            }
        }
#undef TOK
        *(uint32_t *)dsv41_engine_buf(en, r, B_LAMPORT_ERR) = 0;
        *(uint32_t *)dsv41_engine_buf(en, r, B_DERR) = 0;
    }
    if (en->rb_stage[0]) {   /* the queued readback copies run after the step's results exist */
        if (dry_rb_seen != (uint32_t)en->n_rank) { fprintf(stderr, "server: dry: %u readback copies queued\n", dry_rb_seen); return -1; }
        for (int r = 0; r < en->n_rank; ++r) dsv41_seg_copy_cpu(en->rb_args[r]);
        dry_rb_seen = 0;
    }
    return 0;
#else
    (void)en; (void)xt;
    const int64_t rc = kfd_mgpu_sync_all();
    if (rc < 0) { fprintf(stderr, "server: device sync timed out (%lld): stopping, no further enqueue\n", (long long)rc); return -1; }
    return 0;
#endif
}

static uint32_t pages_for(uint64_t tokens) { return (uint32_t)((tokens + SV_PAGE - 1) / SV_PAGE); }

/* Keep all submitted requests in the scheduler, with a separate FIFO
 * limit on active prefill and decode sequences. Zero leaves it uncapped. */
extern uint32_t sched_max_run, sched_batch_prefill, sched_pd_interval, sched_pd_burst, sched_short_first, sched_short_age;

static void stop_offload(Dsv41Serve *sv) {
    if (sv->ofl && dsv41_serve_offload_fini(sv->ofl) < 0) {
        /* No user-space teardown or reuse while the device may still hold a
         * reference. The OS owns process and queue cleanup after this point. */
        fprintf(stderr, "server: offload shutdown incomplete, terminating\n");
        _Exit(5);
    }
    sv->ofl = NULL;
}

int main(int argc, char **argv) {
    const char *model_dir = NULL, *lut_path = NULL;
    char blob_arg[8192] = "";
    uint32_t port = 8000, max_reqs = 16, ctx = 65536, pages = 0, swa_pages = 0, flags = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_SEED_HEAD;
    uint64_t seed = 0, max_steps = 0;
    uint32_t host_pages = 0, host_swa_pages = 0, host_threads = 1, par_enqueue = 0, readback = 0, big = 0, big_mixed = 0, plain = 0, early_end = 0;
    uint32_t conf_sched = 0, conf_has_t = 0, pd_burst_set = 0, evict_batch = 0, evict_batch_swa = 0, early_cf = 0, early_mixed = 0, early_mixed_set = 0;
    float conf_t[5] = {1, 1, 1, 1, 1};
    const char *conf_log_path = NULL;
    double conf_fixed = 380.0, conf_expert = 10.83;   /* c16 weight-read model */
    const char *seg_blob = "../offload/k_dsv41_seg_copy.bin";
#ifdef DSV41_WITH_STEP1
    const char *step_rot = NULL;
    uint32_t step_fast_host = 0;
    int step_fast_host_set = 0;
#endif
    uint32_t synth = 0;                       /* synthetic acceptance length in hundredths */
    for (int i = 1; i < argc; ++i) {
        const char *a = argv[i], *v = i + 1 < argc ? argv[i + 1] : NULL;
#define ARG(name) (!strcmp(a, name) && v && ++i)
        if (ARG("--model")) model_dir = v;
        else if (ARG("--port")) port = (uint32_t)strtoul(v, NULL, 0);
        else if (ARG("--max-reqs")) max_reqs = (uint32_t)strtoul(v, NULL, 0);
        else if (ARG("--max-running")) {
            char *end;
            unsigned long count = strtoul(v, &end, 10);
            if (*v < '0' || *v > '9' || *end || count > SV_MAX_REQS) {
                fprintf(stderr, "server: --max-running needs 0..%u\n", (unsigned)SV_MAX_REQS);
                return 2;
            }
            sched_max_run = (uint32_t)count;
        }
        else if (!strcmp(a, "--batch-prefill") || !strcmp(a, "--burst-prefill")) {
            const uint32_t policy = !strcmp(a, "--burst-prefill") ? 2u : 1u;
            if (sched_batch_prefill && sched_batch_prefill != policy) {
                fprintf(stderr, "server: select only one prefill policy\n");
                return 2;
            }
            sched_batch_prefill = policy;
        }
        else if (ARG("--pd-interval")) {
            char *end;
            unsigned long count = strtoul(v, &end, 10);
            if (*v < '0' || *v > '9' || *end || count > 1024) {
                fprintf(stderr, "server: --pd-interval needs 0..1024\n");
                return 2;
            }
            sched_pd_interval = (uint32_t)count;
        }
        else if (ARG("--pd-burst")) {
            char *end;
            unsigned long count = strtoul(v, &end, 10);
            if (*v < '0' || *v > '9' || *end || count < 1 || count > 64) {
                fprintf(stderr, "server: --pd-burst needs 1..64\n");
                return 2;
            }
            sched_pd_burst = (uint32_t)count;
            pd_burst_set = 1;
        }
        else if (ARG("--ctx")) ctx = (uint32_t)strtoul(v, NULL, 0);
        else if (ARG("--pages")) pages = (uint32_t)strtoul(v, NULL, 0);
        else if (ARG("--swa-pages")) swa_pages = (uint32_t)strtoul(v, NULL, 0);
        else if (ARG("--host-pages")) host_pages = (uint32_t)strtoul(v, NULL, 0);
        else if (ARG("--host-threads")) host_threads = (uint32_t)strtoul(v, NULL, 0);
        else if (ARG("--par-enqueue")) par_enqueue = (uint32_t)strtoul(v, NULL, 0);
        else if (ARG("--readback")) readback = (uint32_t)strtoul(v, NULL, 0);
        else if (ARG("--big-prefill")) big = (uint32_t)strtoul(v, NULL, 0);   /* rows of a big mid-prefill step, 0 = off */
        else if (ARG("--big-prefill-mixed")) big_mixed = (uint32_t)strtoul(v, NULL, 0);   /* iteration rows while decoding */
        else if (ARG("--early-end")) early_end = (uint32_t)strtoul(v, NULL, 0);   /* tokens kept resumable at a prompt end; 0 = off */
        else if (ARG("--early-end-mixed")) {   /* Stage B: cut qualifying prompt chunks in mixed steps (0 = off, 1 = on) */
            if (strcmp(v, "0") && strcmp(v, "1")) { fprintf(stderr, "server: --early-end-mixed must be 0 or 1\n"); return 2; }
            early_mixed = v[0] == '1'; early_mixed_set = 1;
        }
        else if (ARG("--early-commit-first")) {   /* with --early-end: offer all complete window pages, not only chunk ends */
            if (strcmp(v, "0") && strcmp(v, "1")) { fprintf(stderr, "server: --early-commit-first must be 0 or 1\n"); return 2; }
            early_cf = v[0] == '1';
        }
        else if (ARG("--evict-batch")) evict_batch = (uint32_t)strtoul(v, NULL, 0);           /* free pages to reach once the full pool must evict, 0 = off */
        else if (ARG("--evict-batch-swa")) evict_batch_swa = (uint32_t)strtoul(v, NULL, 0);   /* the same for the window pool */
        else if (ARG("--plain-decode")) plain = (uint32_t)strtoul(v, NULL, 0);   /* 1: no DSpark, one logits step per iteration */
        else if (ARG("--conf-sched")) conf_sched = (uint32_t)strtoul(v, NULL, 0);   /* 1: DSpark confidence-scheduled widths */
        else if (ARG("--conf-lone")) dsv41_serve_conf_lone((uint32_t)strtoul(v, NULL, 0));   /* 0: schedule lone requests too (the plain schedule) */
        else if (ARG("--conf-temps")) {
            if (sscanf(v, "%f,%f,%f,%f,%f", &conf_t[0], &conf_t[1], &conf_t[2], &conf_t[3], &conf_t[4]) != 5) { fprintf(stderr, "bad --conf-temps\n"); return 2; }
            for (int q = 0; q < 5; ++q) if (!(conf_t[q] > 0.01f && conf_t[q] < 100.0f)) { fprintf(stderr, "bad --conf-temps\n"); return 2; }
            conf_has_t = 1;
        }
        else if (ARG("--conf-log")) conf_log_path = v;
        else if (ARG("--conf-model")) { if (sscanf(v, "%lf,%lf", &conf_fixed, &conf_expert) != 2) { fprintf(stderr, "bad --conf-model\n"); return 2; } }
        else if (ARG("--host-swa-pages")) host_swa_pages = (uint32_t)strtoul(v, NULL, 0);
        else if (ARG("--seg-blob")) seg_blob = v;
        else if (ARG("--flags")) flags = (uint32_t)strtoul(v, NULL, 0);
        else if (ARG("--blobs")) {   /* refuse instead of truncating (a dropped late dir lost seed_head) */
            if (strlen(v) >= sizeof blob_arg) { fprintf(stderr, "server: --blobs longer than %zu bytes\n", sizeof blob_arg - 1); return 2; }
            snprintf(blob_arg, sizeof blob_arg, "%s", v);
        }
        else if (ARG("--lut")) lut_path = v;
#if STEP1_TP == 8
        else if (!strcmp(a, "--run-tp8-tray") || !strcmp(a, "--tp8-link") || !strcmp(a, "--tp8-stage") || !strcmp(a, "--check-only")) {
            if (i + 1 >= argc || step1_tp8_arg(a, argv[i + 1])) { fprintf(stderr, "server: bad %s (step1/step1_tp8.h)\n", a); return 2; }
            ++i;
        }
#endif
#ifdef DSV41_WITH_STEP1
        else if (ARG("--step1-rot")) {
            const char *on = getenv("DSV41_STEP1");
            int ok_tuple = (strlen(v) == 7 && v[1] == ',' && v[3] == ',' && v[5] == ',' &&
                            strspn(v, "0123,") == 7 &&
                            v[0] != ',' && v[2] != ',' && v[4] != ',' && v[6] != ',');
            int ok_mode = (!strcmp(v, "vote") || !strcmp(v, "probe"));
            if (step_rot || !on || strcmp(on, "1") || (!ok_tuple && !ok_mode)) {
                fprintf(stderr, "server: --step1-rot requires DSV41_STEP1=1 and four comma-separated digits 0..3 in rank order, 'vote', or 'probe', once\n");
                return 2;
            }
            step_rot = v;
        }
        else if (ARG("--step1-fast-host")) {
            const char *on = getenv("DSV41_STEP1");
            if (step_fast_host_set || !on || strcmp(on, "1") || (strcmp(v, "0") && strcmp(v, "1"))) {
                fprintf(stderr, "server: --step1-fast-host requires DSV41_STEP1=1 and 0 or 1, once\n");
                return 2;
            }
            step_fast_host = (uint32_t)(v[0] - '0');
            step_fast_host_set = 1;
        }
#endif
        else if (ARG("--seed")) seed = strtoull(v, NULL, 0);
        else if (ARG("--steps")) max_steps = strtoull(v, NULL, 0);
        else if (!strcmp(a, "--synthetic-405")) synth = 405;   /* same as --synthetic-al 4.05 */
        else if (ARG("--synthetic-al")) {                      /* exactly N.NN, 1.00 to 6.00 */
            if (strlen(v) != 4 || v[0] < '1' || v[0] > '6' || v[1] != '.' || v[2] < '0' || v[2] > '9' || v[3] < '0' || v[3] > '9' ||
                (synth = (uint32_t)(v[0] - '0') * 100 + (uint32_t)(v[2] - '0') * 10 + (uint32_t)(v[3] - '0')) > 600) {
                fprintf(stderr, "server: --synthetic-al must be N.NN from 1.00 to 6.00\n");
                return 2;
            }
        }
        else { fprintf(stderr, "usage: %s --model DIR [--port N] [--max-reqs N] [--max-running N] [--batch-prefill|--burst-prefill] [--pd-interval N] [--pd-burst K] [--ctx N] [--pages N] [--swa-pages N] [--early-commit-first 0|1] [--evict-batch N] [--evict-batch-swa N] [--host-pages N] [--host-swa-pages N] [--host-threads 0|1] [--par-enqueue 0|1] [--readback 0|1] [--big-prefill ROWS] [--big-prefill-mixed ROWS] [--early-end KEEP] [--plain-decode 0|1] [--conf-sched 0|1] [--conf-lone 0|1] [--conf-model FIXED_US,EXPERT_US] [--conf-temps T1,..,T5] [--conf-log FILE] [--seg-blob F] [--flags N] "
                               "[--blobs D:D] [--lut FILE] [--synthetic-al N.NN] "
#ifdef DSV41_WITH_STEP1
                               "[--step1-rot R0,R1,R2,R3|vote|probe] [--step1-fast-host 0|1] "
#endif
                               "[--seed N] [--steps N]\n", argv[0]); return 2; }
#undef ARG
    }
#ifndef SV_DRY
    if (par_enqueue) {
        fprintf(stderr, "server: --par-enqueue requires the dry server with fake KFD\n");
        return 2;
    }
#endif
    /* ctx + 64 RoPE / index positions (verify width, noise) stay within the 2^20 index limit */
    if (!model_dir || !lut_path || !blob_arg[0] || !max_reqs || max_reqs > SV_MAX_REQS || ctx < 256 || ctx > (1u << 20) - 64 || port > 65535) {
        fprintf(stderr, "server: --model, --lut, --blobs required; 1 <= max-reqs <= %u; 256 <= ctx <= 2^20 - 64\n", SV_MAX_REQS);
        return 2;
    }
    if (sched_max_run > max_reqs) {
        fprintf(stderr, "server: --max-running exceeds --max-reqs\n");
        return 2;
    }
    /* DSV41_WIDE_DECODE=runs: verify steps of up to that many requests (17..DSV41_DRAFT_MAX, phase-2 build).
     * Unset, 0 or 16: steps of <= 16 requests and <= 96 rows. */
    uint32_t wide = 16;
    const char *wide_env = getenv("DSV41_WIDE_DECODE");
    if (wide_env && *wide_env && strcmp(wide_env, "0")) {
        char *end;
        const unsigned long v = strtoul(wide_env, &end, 10);
        if (*end || v < 16 || v > DSV41_DRAFT_MAX || dsv41_serve_wide_decode((uint32_t)v)) {
            fprintf(stderr, "server: DSV41_WIDE_DECODE must be 0 or 16..%u in this build\n", (unsigned)DSV41_DRAFT_MAX);
            return 2;
        }
        wide = (uint32_t)v;
        if (wide > 16 && (!big || plain)) {
            fprintf(stderr, "server: DSV41_WIDE_DECODE above 16 needs --big-prefill and DSpark decode\n");
            return 2;
        }
        const uint32_t full = SV_DRAFT_B * wide < DSV41_DRAFT_VERIFY_M ? SV_DRAFT_B * wide : DSV41_DRAFT_VERIFY_M;
        if (wide > 16 && big < full) {
            fprintf(stderr, "server: DSV41_WIDE_DECODE=%u needs --big-prefill >= %u (%u rows per request); %u rows hold %u requests\n",
                    wide, full, SV_DRAFT_B, big, big / SV_DRAFT_B);
            return 2;
        }
        if (wide > 16) fprintf(stderr, "server: verify steps of up to %u requests\n", wide);
        if (wide > 16 && !sched_batch_prefill) {   /* decode goes first: what full-width decoders leave for prefill */
            const uint32_t act = sched_max_run && sched_max_run < max_reqs ? sched_max_run : max_reqs, d = SV_DRAFT_B * (act < wide ? act : wide),
                           dec = d < full ? d : full, tot = big_mixed && big_mixed < big ? big_mixed : big, left = tot > dec ? tot - dec : 0;
            if (left < big / 4)
                fprintf(stderr, "server: warning: without --batch-prefill, %u decoding requests leave %u of %u rows per iteration for prefill\n",
                        act < wide ? act : wide, left, tot);
        }
    }
    if (sched_batch_prefill && (!sched_max_run || sched_max_run > wide)) {
        fprintf(stderr, "server: batch or burst prefill needs --max-running 1..%u for one verify group\n", wide);
        return 2;
    }
    if (sched_batch_prefill == 2)
        fprintf(stderr, "server: burst prefill, share short tails, %s\n",
                sched_pd_interval ? "admit on prefill interval" : "refill after decode");
    else if (sched_batch_prefill)
        fprintf(stderr, "server: shared prefill budget, %s\n",
                sched_pd_interval ? "admit on prefill interval" : "refill after decode");
    if (sched_pd_interval)
        fprintf(stderr, "server: prefill-decode interval %u, burst %u\n", sched_pd_interval, sched_pd_burst);
    else if (pd_burst_set)
        fprintf(stderr, "server: --pd-burst has no effect without --pd-interval > 0\n");
    if (sched_max_run)
        fprintf(stderr, "server: FIFO allows %u active sequences across %u request slots\n", sched_max_run, max_reqs);
    /* pages per request: submit refuses len + max_new + 16 above 16 * pages and above rot_rows = ctx + 64, so
     * every planned position is below max_pos; the full pool keeps 2x for the radix cache by default */
    const uint32_t max_pages_req = pages_for((uint64_t)ctx + 16);
    if (!pages) pages = 2 * max_reqs * max_pages_req;
    /* SWA: the window of every running request + chunk, twice (radix-cached windows) */
    if (!swa_pages) swa_pages = 32 * max_reqs + 64;
    if (swa_pages > pages) swa_pages = pages;
    enum { MAX_BLOB_DIRS = 32 };
    const char *dirs[MAX_BLOB_DIRS + 1];
    int nd = 0;
    for (char *s = strtok(blob_arg, ":"); s; s = strtok(NULL, ":")) {
        if (nd == MAX_BLOB_DIRS) { fprintf(stderr, "server: --blobs has more than %d directories\n", MAX_BLOB_DIRS); return 2; }
        dirs[nd++] = s;
    }
    dirs[nd] = NULL;

    FILE *f = fopen(lut_path, "rb");
    if (!f || fread(lut, sizeof lut, 1, f) != 1) { fprintf(stderr, "server: Engram LUT %s\n", lut_path); return 1; }
    fclose(f);

    const char *why = "";
#ifdef SV_DRY
    const int allow_missing = 1;
#else
    const int allow_missing = 0;
#endif
    /* RoPE positions: context + the verify width + the DSpark noise positions */
    const uint32_t max_pos = ctx + 64;
#ifdef SV_DRY
    fake_on_alloc = dry_note;
#endif
    if (big && (big <= PL_MAX_M || big > PL_MAX_M_BIG || (!plain && !(flags & PL_MID_PREFILL)))) {
        fprintf(stderr, "server: --big-prefill needs %u < ROWS <= %u and PL_MID_PREFILL (32) in --flags (unless --plain-decode)\n",
                PL_MAX_M, PL_MAX_M_BIG);
        return 2;
    }
    if (plain && (flags & PL_SEED_HEAD)) { fprintf(stderr, "server: --plain-decode needs PL_SEED_HEAD (16) off\n"); return 2; }
    if ((flags & PL_FUSE_SHARED) && !(flags & PL_FUSE_MOE)) {
        fprintf(stderr, "server: PL_FUSE_SHARED needs PL_FUSE_MOE in --flags\n"); return 2;
    }
    /* on / off switches: unset, empty or 0 is off, 1 is on; anything else would be off without a word */
    static const char *const sw01[] = {
        "DSV41_PIPE_LAYERS", "DSV41_TILE_REUSE", "DSV41_LOCAL_CURSOR", "DSV41_KICK_PREFIX",
        "DSV41_MOE_GU_SH_K4", "DSV41_MOE_GU_BIG", "DSV41_MOE_GU_TILE", "DSV41_MOE_DN_TILE", "DSV41_MOE_DN_BIG",
        "DSV41_GEMM_PLANE", "DSV41_GEMM_BIG2D", "DSV41_GEMM_M32X64", "DSV41_GEMM_K4", "DSV41_GEMM_M16_INREG", "DSV41_GEMM_WOA_KS1",
        "DSV41_ROUTER_BF16_TDM", "DSV41_ROUTER_16X16", "DSV41_ROUTER_FAST_PRIVATE",
        "DSV41_ROUTER_BIG_V2", "DSV41_ROUTER_V3", "DSV41_SEAM_TG1", "DSV41_SEAM_TG2", "DSV41_SEAM_TG8", "DSV41_SEAM_TG16",
        "DSV41_SEAM_TG4C", "DSV41_SEAM_WIDE", "DSV41_SEAM16", "DSV41_SEAM16_BF16", "DSV41_GEMM_M1024", "DSV41_SCORER_MQA", "DSV41_MOE_GU_R32",
        "DSV41_SEAM_PUSH", "DSV41_SEAM_CLUSTER", "DSV41_KV4", "DSV41_INDEX_STAGE", "DSV41_TILE_CACHE", "DSV41_LOCAL_PIDS",
        "DSV41_PAR_WIRE", "DSV41_ROUTER_FAST", "DSV41_MOE_GU_MID", "DSV41_MOE_GU_SH2", "DSV41_WQB_IN",
#ifdef DSV41_WITH_STEP1
        "DSV41_STEP1", "DSV41_STEP1_WIDEN_ACTIVE",
#endif
    };
    for (size_t i = 0; i < sizeof sw01 / sizeof *sw01; ++i) {
        const char *v = getenv(sw01[i]);
        if (v && *v && strcmp(v, "0") && strcmp(v, "1")) { fprintf(stderr, "server: %s=%s: want 0 or 1\n", sw01[i], v); return 2; }
    }
    extern uint32_t sched_local_cursor;
    const char *local_cursor = getenv("DSV41_LOCAL_CURSOR");
    sched_local_cursor = local_cursor && !strcmp(local_cursor, "1");
    const char *layers = getenv("DSV41_PIPE_LAYERS");
    const int pipe_layers = layers && !strcmp(layers, "1");
    fprintf(stderr, "server: PIPE_LAYERS=%d\n", pipe_layers);
    const char *prefix_switch = getenv("DSV41_KICK_PREFIX");
    fprintf(stderr, "server: LOCAL_CURSOR=%u KICK_PREFIX=%d\n", sched_local_cursor,
            prefix_switch && !strcmp(prefix_switch,"1"));
    if (sched_local_cursor) fprintf(stderr, "server: per-node radix generations on\n");
    const char *rr_env = getenv("DSV41_DECODE_RR");
    if (rr_env && *rr_env && strcmp(rr_env, "0") && strcmp(rr_env, "1") && strcmp(rr_env, "2")) { fprintf(stderr, "server: DSV41_DECODE_RR=%s: want 0, 1 or 2\n", rr_env); return 2; }
    const char *sw = getenv("DSV41_SEAM_WIDE");
    const int seam_wide = sw && !strcmp(sw, "1");
    /* limits and masks of a switch that is off: legal (an A/B run turns the switch alone), but say so */
    static const char *const sub_of[][2] = {
        {"DSV41_GEMM_M32X64_MASK", "DSV41_GEMM_M32X64"}, {"DSV41_GEMM_K4_MASK", "DSV41_GEMM_K4"},
        {"DSV41_SEAM_TG8_MIN", "DSV41_SEAM_TG8"}, {"DSV41_SEAM_TG8_MAX", "DSV41_SEAM_TG8"},
        {"DSV41_MOE_DN_DEEP_MAX", "DSV41_MOE_DN_DEEP"},
    };
    for (size_t i = 0; i < sizeof sub_of / sizeof *sub_of; ++i) {
        const char *v = getenv(sub_of[i][0]), *on = getenv(sub_of[i][1]);
        if (seam_wide && !strcmp(sub_of[i][1], "DSV41_SEAM_TG8")) continue;
        if (v && *v && !(on && *on && strcmp(on, "0"))) fprintf(stderr, "server: %s has no effect without %s\n", sub_of[i][0], sub_of[i][1]);
    }
    const char *gu_k4 = getenv("DSV41_MOE_GU_SH_K4");   /* opt-in: 4-wave shared GU blob (A/B) */
    const int gu_k4_on = gu_k4 && !strcmp(gu_k4, "1");
    if (gu_k4_on) { dsv41_kernels_use_gu_sh_k4(); fprintf(stderr, "server: K_MOE_GU_SH = %s (block 128)\n", dsv41_kernels[K_MOE_GU_SH].blob); }
    const char *gu_big = getenv("DSV41_MOE_GU_BIG");
    if (gu_big && !strcmp(gu_big, "1")) {
        dsv41_kernels_use_gu_big(1);
        fprintf(stderr, "server: routed GU M > %u runs k_dsv41_moe_gu_w4a8_big_tile.bin (block %u)\n",
                (unsigned)PL_MAX_M, PL_GU_BIG_BLOCK);
    }
    const char *gu_run = getenv("DSV41_MOE_GU_RUN");   /* opt-in: long weight runs; 1 = one task (d10_nt), 2 = task pairs */
    if (gu_run && *gu_run && strcmp(gu_run, "0")) {
        if (strlen(gu_run) != 1 || dsv41_kernels_use_gu_run(gu_run[0] - '0')) { fprintf(stderr, "server: DSV41_MOE_GU_RUN=%s: want 0, 1 or 2\n", gu_run); return 2; }
        if (!gu_big || strcmp(gu_big, "1")) { fprintf(stderr, "server: DSV41_MOE_GU_RUN needs DSV41_MOE_GU_BIG=1\n"); return 2; }
        fprintf(stderr, "server: routed GU M > %u runs k_dsv41_moe_gu_w4a8_run%s_tile.bin instead (6 WGs/task, LDS %u)\n",
                (unsigned)PL_MAX_M, gu_run, dsv41_gu_big_lds());
    }
    const char *gu_tile_env = getenv("DSV41_MOE_GU_TILE");
    const int gu_tile_on = gu_tile_env && !strcmp(gu_tile_env, "1");
    if (gu_tile_on) {
        /* the shared-expert GU (PL_FUSE_SHARED) has a tiled build only with 4 waves */
        if ((flags & PL_FUSE_SHARED) && !gu_k4_on) { fprintf(stderr, "server: DSV41_MOE_GU_TILE=1 with --flags %u requires DSV41_MOE_GU_SH_K4=1\n", flags); return 2; }
        dsv41_engine_use_gu_tile(1);
        fprintf(stderr, "server: routed MoE GU uses 16xK128 tiled layout (*_tile.bin + loader gu_pack_tp4)\n");
    }
    const char *plane_env = getenv("DSV41_GEMM_PLANE");
    const int plane_on = plane_env && !strcmp(plane_env, "1");
    dsv41_engine_use_gemm_plane(plane_on);
    const char *big2d_env = getenv("DSV41_GEMM_BIG2D");
    const int big2d_on = big2d_env && !strcmp(big2d_env, "1");
    if (big2d_on) {
        if (!plane_on) { fprintf(stderr, "server: DSV41_GEMM_BIG2D=1 requires DSV41_GEMM_PLANE=1\n"); return 2; }
        dsv41_kernels_use_gemm_big2d(1);
        dsv41_engine_use_gemm_big2d(1);
        fprintf(stderr, "server: dense GEMM M > %u runs k_dsv41_gemm_mxfp8_big2d.bin (64x128, block %u, LDS %u)\n",
                (unsigned)PL_MAX_M, PL_GEMM_BIG2D_BLOCK, PL_GEMM_BIG2D_LDS);
    }
    const char *m32_env = getenv("DSV41_GEMM_M32X64");
    if (m32_env && !strcmp(m32_env, "1")) {
        if (!plane_on) { fprintf(stderr, "server: DSV41_GEMM_M32X64=1 requires DSV41_GEMM_PLANE=1\n"); return 2; }
        int mask = 7;
        const char *m32_mask_env = getenv("DSV41_GEMM_M32X64_MASK");
        if (m32_mask_env && *m32_mask_env) {
            char *end;
            unsigned long v = strtoul(m32_mask_env, &end, 0);
            if (*end || v == 0 || v > 7) { fprintf(stderr, "server: invalid DSV41_GEMM_M32X64_MASK (want 1..7)\n"); return 2; }
            mask = (int)v;
        }
        dsv41_kernels_use_gemm_m32_mask(mask);
        fprintf(stderr, "server: fused-epi GEMM M in 65..%u by default (mask=%d) runs k_dsv41_gemm_mxfp8_m32x64.bin (32x64, block %u, LDS %u, ks=1)\n",
                (unsigned)PL_MAX_M, mask, PL_GEMM_M32_BLOCK, PL_GEMM_M32_LDS);
    }
    const char *k4_env = getenv("DSV41_GEMM_K4");
    if (k4_env && !strcmp(k4_env, "1")) {
        if (!plane_on) { fprintf(stderr, "server: DSV41_GEMM_K4=1 requires DSV41_GEMM_PLANE=1\n"); return 2; }
        int mask = 15;
        const char *k4_mask_env = getenv("DSV41_GEMM_K4_MASK");
        if (k4_mask_env && *k4_mask_env) {
            char *end;
            unsigned long v = strtoul(k4_mask_env, &end, 0);
            if (*end || v == 0 || v > 63) { fprintf(stderr, "server: invalid DSV41_GEMM_K4_MASK (want 1..63)\n"); return 2; }
            mask = (int)v;
        }
        dsv41_kernels_use_gemm_k4_mask(mask);
        fprintf(stderr, "server: GEMM M in 65..%u by default (mask=%d) runs k_dsv41_gemm_mxfp8_m32x32_k4.bin (32x32, block %u, LDS %u, ks=1)\n",
                (unsigned)PL_MAX_M, mask, PL_GEMM_K4_BLOCK, PL_GEMM_K4_LDS);
    }
    const char *k4_wide_env = getenv("DSV41_GEMM_K4_WIDE");
    if (k4_wide_env && *k4_wide_env && strcmp(k4_wide_env, "0")) {
        char *end;
        const unsigned long v = strtoul(k4_wide_env, &end, 10);
        if (*end || v <= PL_MAX_M || v > PL_GEMM_K4_WIDE_LIMIT) { fprintf(stderr, "server: invalid DSV41_GEMM_K4_WIDE, need %u < rows <= %u\n", (unsigned)PL_MAX_M, PL_GEMM_K4_WIDE_LIMIT); return 2; }
        if (!(k4_env && !strcmp(k4_env, "1"))) { fprintf(stderr, "server: DSV41_GEMM_K4_WIDE requires DSV41_GEMM_K4=1\n"); return 2; }
        dsv41_kernels_set_gemm_k4_wide((uint32_t)v);
        fprintf(stderr, "server: the K4 GEMM build also runs big steps of %u < M <= %lu (wo_b up to %u)\n", (unsigned)PL_MAX_M, v, PL_GEMM_K4_WIDE_WO_B);
    }
    const char *ks1_env = getenv("DSV41_GEMM_WOA_KS1");
    if (ks1_env && !strcmp(ks1_env, "1")) {
        if (!big2d_on) { fprintf(stderr, "server: DSV41_GEMM_WOA_KS1=1 requires DSV41_GEMM_BIG2D=1\n"); return 2; }
        dsv41_kernels_use_woa_ks1(1);
        fprintf(stderr, "server: big2d WO_A runs without a K split for M > %u\n", PL_WOA_KS1_MIN_M);
    }
    const char *mid_env = getenv("DSV41_GEMM_MID_MIN");
    if (mid_env && *mid_env) {
        char *end;
        const unsigned long v = strtoul(mid_env, &end, 10);
        if (strspn(mid_env, "0123456789") != strlen(mid_env) || *end || v < 32 || v >= PL_MAX_M) { fprintf(stderr, "server: invalid DSV41_GEMM_MID_MIN, need 32 <= min < %u\n", (unsigned)PL_MAX_M); return 2; }
        if (!(m32_env && !strcmp(m32_env, "1")) && !(k4_env && !strcmp(k4_env, "1"))) {
            fprintf(stderr, "server: DSV41_GEMM_MID_MIN requires DSV41_GEMM_M32X64=1 or DSV41_GEMM_K4=1\n"); return 2;
        }
        dsv41_kernels_set_gemm_mid_min((uint32_t)v);
        fprintf(stderr, "server: the M32X64 / K4 GEMM builds run for %lu < M <= %u (wqkv_a: never below its own limit)\n", v, (unsigned)PL_MAX_M);
    }
    const char *mid_a_env = getenv("DSV41_GEMM_MID_MIN_WQKV_A");
    if (mid_a_env && *mid_a_env) {
        char *end;
        const unsigned long v = strtoul(mid_a_env, &end, 10);
        if (strspn(mid_a_env, "0123456789") != strlen(mid_a_env) || *end || v < 32 || v >= PL_MAX_M) { fprintf(stderr, "server: invalid DSV41_GEMM_MID_MIN_WQKV_A, need 32 <= min < %u\n", (unsigned)PL_MAX_M); return 2; }
        if (!(k4_env && !strcmp(k4_env, "1"))) { fprintf(stderr, "server: DSV41_GEMM_MID_MIN_WQKV_A requires DSV41_GEMM_K4=1\n"); return 2; }
        dsv41_kernels_set_gemm_mid_min_wqkv_a((uint32_t)v);
        fprintf(stderr, "server: additional WQKV_A K4 minimum %lu (requires mask bit 2 and M above both limits)\n", v);
    }
    const char *m16_env = getenv("DSV41_GEMM_M16_INREG");
    if (m16_env && !strcmp(m16_env, "1")) {
        if (!plane_on) { fprintf(stderr, "server: DSV41_GEMM_M16_INREG=1 requires DSV41_GEMM_PLANE=1\n"); return 2; }
        dsv41_kernels_use_gemm_m16_inreg(1);
        dsv41_engine_use_gemm_m16_inreg(1);
        fprintf(stderr, "server: GEMM M <= 16 runs k_dsv41_gemm_mxfp8_m16x32_inreg.bin (ks=1 fused epi)\n");
    }
    const char *k8_env = getenv("DSV41_GEMM_K8");
    if (k8_env && *k8_env) {
        char *end = NULL;
        const unsigned long v = strtoul(k8_env, &end, 0);
        if (*end || v == 0 || v > 31) { fprintf(stderr, "server: invalid DSV41_GEMM_K8 (want mask 1..31)\n"); return 2; }
        if (!plane_on) { fprintf(stderr, "server: DSV41_GEMM_K8 requires DSV41_GEMM_PLANE=1\n"); return 2; }
        dsv41_kernels_use_gemm_k8_mask((int)v);
        fprintf(stderr, "server: GEMM M <= 16 mask %lu runs the 8-wave in-LDS split-K blobs (m16x32_k8 / m16x16_k8)\n", v);
    }
    const char *tdm_env = getenv("DSV41_GEMM_TDM");   /* one mask: loads the n32k4 weight scales and selects the kernels */
    if (tdm_env && *tdm_env && strcmp(tdm_env, "0")) {
        char *end = NULL;
        const unsigned long v = strtoul(tdm_env, &end, 10);
        if (strspn(tdm_env, "0123456789") != strlen(tdm_env) || *end || v == 0 || v > WS_N32K4_MASK) {
            fprintf(stderr, "server: invalid DSV41_GEMM_TDM (want 2 = WQ_B, 8 = WO_B or 10 = both)\n"); return 2;
        }
        if (v & ~(unsigned long)PL_TDM_BUILT) {
            fprintf(stderr, "server: DSV41_GEMM_TDM=%lu: no kernel for mask bits %lu in this build (want 2 = WQ_B, 8 = WO_B or 10 = both)\n", v, v & ~(unsigned long)PL_TDM_BUILT);
            return 2;
        }
        if (!plane_on) { fprintf(stderr, "server: DSV41_GEMM_TDM requires DSV41_GEMM_PLANE=1\n"); return 2; }
        if (!(flags & PL_FUSE_EPI)) { fprintf(stderr, "server: DSV41_GEMM_TDM=%lu needs PL_FUSE_EPI (%u) in --flags\n", v, (unsigned)PL_FUSE_EPI); return 2; }
        if (dsv41_kernels_use_gemm_tdm_mask((int)v)) {
            const char *tw = "a selected weight has no table row";
            (void)dsv41_gemm_tdm_check(dsv41_gemm_tdm, &tw);
            fprintf(stderr, "server: DSV41_GEMM_TDM=%lu: %s\n", v, tw); return 2;
        }
        for (int i = 0; i < PL_TDM_ROWS; ++i) {
            const Dsv41GemmTdm *t = &dsv41_gemm_tdm[i];
            if (dsv41_kernels[K_GEMM_TDM0 + i].blob)
                fprintf(stderr, "server: GEMM weight %d, %u <= M <= %u runs %s (%ux%u, block %u, cluster %u, LDS %u, n32k4 scales)\n",
                        t->wt, t->min_m, t->max_m, t->blob, t->m_tile, t->n_tile, t->block, t->cluster > 1 ? t->cluster : 1u, t->lds);
        }
    }
    const char *wp_env = getenv("DSV41_WOB_PUSH");    /* how WO_B of 17..64 rows (DSV41_GEMM_TDM bit 8) sends its result */
    if (wp_env && *wp_env && strcmp(wp_env, "0")) {
        if (strlen(wp_env) != 1 || dsv41_kernels_use_wob_push(wp_env[0] - '0')) { fprintf(stderr, "server: DSV41_WOB_PUSH=%s: want 0 to %u\n", wp_env, PL_WOB_PUSH_MAX); return 2; }
        if (!(dsv41_gemm_tdm_mask() & 8)) { fprintf(stderr, "server: DSV41_WOB_PUSH=%s needs WO_B in DSV41_GEMM_TDM (8 or 10)\n", wp_env); return 2; }
        fprintf(stderr, "server: DSV41_WOB_PUSH=%s: WO_B, 17 to 64 rows, %s\n", wp_env, wp_env[0] == '1' ? "sends with ar_push" : "sends whole lines (k_dsv41_gemm_tdm_wo_b_line.bin)");
    }
    const char *tdm5_env = getenv("DSV41_GEMM_TDM5"); /* mask: 1 WO_A, 2 WQKV_A, 3 both; M 17..96, native compact ws */
    if (tdm5_env && *tdm5_env && strcmp(tdm5_env, "0")) {
        char *end = NULL;
        const unsigned long v = strtoul(tdm5_env, &end, 10);
        if (strspn(tdm5_env, "0123456789") != strlen(tdm5_env) || *end || v == 0 || v > PL_GEMM_TDM5_MASK) {
            fprintf(stderr, "server: invalid DSV41_GEMM_TDM5 (want 0 or mask 1..%u: 1=WO_A, 2=WQKV_A, 3=both)\n",
                    (unsigned)PL_GEMM_TDM5_MASK);
            return 2;
        }
        if (!plane_on) { fprintf(stderr, "server: DSV41_GEMM_TDM5 requires DSV41_GEMM_PLANE=1\n"); return 2; }
        if ((v & 1u) && !(flags & PL_FUSE_EPI)) {
            fprintf(stderr, "server: DSV41_GEMM_TDM5 bit 0 (WO_A) requires PL_FUSE_EPI (%u) in --flags\n",
                    (unsigned)PL_FUSE_EPI);
            return 2;
        }
        const int tdm_mask = dsv41_gemm_tdm_mask();
        if ((v & 1u) && (tdm_mask & 4)) {
            fprintf(stderr, "server: DSV41_GEMM_TDM5=%lu conflicts with DSV41_GEMM_TDM=%d on WO_A (DSV41_GEMM_TDM bit 2)\n",
                    v, tdm_mask);
            return 2;
        }
        if ((v & 2u) && (tdm_mask & 1)) {
            fprintf(stderr, "server: DSV41_GEMM_TDM5=%lu conflicts with DSV41_GEMM_TDM=%d on WQKV_A (DSV41_GEMM_TDM bit 0)\n",
                    v, tdm_mask);
            return 2;
        }
        if (dsv41_kernels_use_gemm_tdm5_mask((int)v)) {
            fprintf(stderr, "server: DSV41_GEMM_TDM5=%lu rejected by planner\n", v);
            return 2;
        }
        fprintf(stderr, "server: GEMM %s%s%s, %u <= M <= %u runs k_dsv41_gemm_mxfp8_m32x32_tdm5.bin "
                        "(32x32, block %u, LDS %u, ks=1, native compact ws)\n",
                (v & 1u) ? "WO_A" : "", (v == 3u) ? "+" : "", (v & 2u) ? "WQKV_A" : "",
                (unsigned)PL_GEMM_TDM5_MIN_M, (unsigned)PL_GEMM_TDM5_MAX_M,
                PL_GEMM_TDM5_BLOCK, PL_GEMM_TDM5_LDS);
    }
    const char *c8_env = getenv("DSV41_GEMM_C8");
    if (c8_env && *c8_env && strcmp(c8_env, "0")) {
        char *end = NULL;
        const unsigned long v = strtoul(c8_env, &end, 10);
        if (strspn(c8_env, "0123456789") != strlen(c8_env) || *end || v == 0 || v > 3) { fprintf(stderr, "server: invalid DSV41_GEMM_C8 (want 0 or mask 1..3)\n"); return 2; }
        if (!plane_on) { fprintf(stderr, "server: DSV41_GEMM_C8 requires DSV41_GEMM_PLANE=1\n"); return 2; }
        if ((v & 1) && !(flags & PL_FUSE_EPI)) { fprintf(stderr, "server: DSV41_GEMM_C8 bit 0 (WO_A) requires fused epilogues (--flags with %u)\n", PL_FUSE_EPI); return 2; }
        const char *pair = getenv("DSV41_PAIR_OVERLAP");
        if (pair && *pair && strcmp(pair, "0")) {
            fprintf(stderr, "server: DSV41_GEMM_C8 conflicts with DSV41_PAIR_OVERLAP\n"); return 2;
        }
        dsv41_kernels_use_gemm_c8_mask((int)v);
        fprintf(stderr, "server: GEMM M 2..16 mask %lu (1 WO_A, 2 WQKV_A) runs k_dsv41_gemm_mxfp8_c8.bin (8-workgroup clusters)\n", v);
    }
    const char *c512_env = getenv("DSV41_GEMM_C512");
    if (c512_env && *c512_env && strcmp(c512_env, "0")) {
        char *end = NULL;
        const unsigned long v = strtoul(c512_env, &end, 10);
        if (strspn(c512_env, "0123456789") != strlen(c512_env) || *end || v == 0 || v > PL_GEMM_C512_MASK) {
            fprintf(stderr, "server: invalid DSV41_GEMM_C512 (want 0 or mask 1..%u: 1=WO_A, 2=WQKV_A, 4=SH_GU, 8=WQ_B<=512, 16=WO_B, 32=SH_GU_MID, 64=WO_B_MID)\n",
                    (unsigned)PL_GEMM_C512_MASK);
            return 2;
        }
        if (!plane_on) { fprintf(stderr, "server: DSV41_GEMM_C512 requires DSV41_GEMM_PLANE=1\n"); return 2; }
        if ((v & PL_GEMM_C512_EPI_BITS) && !(flags & PL_FUSE_EPI)) {
            fprintf(stderr, "server: DSV41_GEMM_C512 bits 1/8/16/64 (WO_A/WQ_B/WO_B) require PL_FUSE_EPI (%u) in --flags\n",
                    (unsigned)PL_FUSE_EPI);
            return 2;
        }
        const char *pair = getenv("DSV41_PAIR_OVERLAP");
        if (pair && *pair && strcmp(pair, "0")) {
            fprintf(stderr, "server: DSV41_GEMM_C512 conflicts with DSV41_PAIR_OVERLAP\n");
            return 2;
        }
        if (dsv41_kernels_use_gemm_c512_mask((int)v) != 0) {
            fprintf(stderr, "server: DSV41_GEMM_C512=%lu rejected by planner\n", v);
            return 2;
        }
        fprintf(stderr, "server: GEMM c512 mask %lu runs k_dsv41_gemm_mxfp8_c512_*.bin (cluster TDM, ks=1, native compact ws)\n", v);
    }
    const char *gm1024_env = getenv("DSV41_GEMM_M1024");
    if (gm1024_env && !strcmp(gm1024_env, "1")) {
        if (!plane_on) { fprintf(stderr, "server: DSV41_GEMM_M1024 requires DSV41_GEMM_PLANE=1\n"); return 2; }
        if (!(flags & PL_FUSE_EPI)) {
            fprintf(stderr, "server: DSV41_GEMM_M1024 requires PL_FUSE_EPI (%u) in --flags\n", (unsigned)PL_FUSE_EPI);
            return 2;
        }
        const char *pair = getenv("DSV41_PAIR_OVERLAP");
        if (pair && *pair && strcmp(pair, "0")) {
            fprintf(stderr, "server: DSV41_GEMM_M1024 conflicts with DSV41_PAIR_OVERLAP\n");
            return 2;
        }
        dsv41_kernels_use_gemm_m1024(1);
        fprintf(stderr, "server: DSV41_GEMM_M1024=1: M %u..%u WQ_B/SH_DN run c512_m{64,128}n128_k128_nb4 (cl=8, LDS %u/%u), COMP/DKV run c512_{0,1}\n",
                PL_GEMM_M1024_MIN_M, (unsigned)PL_GEMM_M1024_MAX_M, PL_GEMM_M1024_LDS_64, PL_GEMM_M1024_LDS_128);
    }
    const char *eng_bm_env = getenv("DSV41_ENGRAM_BIGM");
    if (eng_bm_env && *eng_bm_env && strcmp(eng_bm_env, "0")) {
        if (strcmp(eng_bm_env, "1")) {
            fprintf(stderr, "server: invalid DSV41_ENGRAM_BIGM (want 0 or 1)\n");
            return 2;
        }
        if (!plane_on) { fprintf(stderr, "server: DSV41_ENGRAM_BIGM requires DSV41_GEMM_PLANE=1\n"); return 2; }
        const char *pair = getenv("DSV41_PAIR_OVERLAP");
        if (pair && *pair && strcmp(pair, "0")) {
            fprintf(stderr, "server: DSV41_ENGRAM_BIGM conflicts with DSV41_PAIR_OVERLAP\n");
            return 2;
        }
        dsv41_kernels_use_engram_bigm(1);
        fprintf(stderr, "server: Engram W_ENG_WKV M %u..%u runs k_dsv41_gemm_mxfp8_bigm_m{128,256}n416f.bin (cluster TDM LDS)\n",
                (unsigned)PL_ENG_BIGM_MIN_M, (unsigned)PL_ENG_BIGM_MAX_M);
    }
    const char *wob160_env = getenv("DSV41_GEMM_WOB_128X160");
    if (wob160_env && strcmp(wob160_env, "0")) {
        if (strcmp(wob160_env, "1")) {
            fprintf(stderr, "server: invalid DSV41_GEMM_WOB_128X160 (want 0 or 1)\n");
            return 2;
        }
        if (!plane_on) { fprintf(stderr, "server: DSV41_GEMM_WOB_128X160 requires DSV41_GEMM_PLANE=1\n"); return 2; }
        if (!(flags & PL_FUSE_EPI)) { fprintf(stderr, "server: DSV41_GEMM_WOB_128X160 requires PL_FUSE_EPI\n"); return 2; }
        const char *pair = getenv("DSV41_PAIR_OVERLAP");
        if (pair && *pair && strcmp(pair, "0")) {
            fprintf(stderr, "server: DSV41_GEMM_WOB_128X160 conflicts with DSV41_PAIR_OVERLAP\n");
            return 2;
        }
        dsv41_kernels_use_wob_128x160(1);
        fprintf(stderr, "server: W_WO_B M %u..%u runs k_dsv41_gemm_mxfp8_wob_m128n160_k256_c4x2.bin (256 WGs, cl=8, PUSH)\n",
                (unsigned)PL_WOB_128X160_MIN_M, (unsigned)PL_WOB_128X160_MAX_M);
    }
    const char *widek_env = getenv("DSV41_WIDEK_DRAFT");
    if (widek_env && strcmp(widek_env, "0")) {
        if (strcmp(widek_env, "1")) {
            fprintf(stderr, "server: invalid DSV41_WIDEK_DRAFT (want 0 or 1)\n");
            return 2;
        }
        if (!plane_on) { fprintf(stderr, "server: DSV41_WIDEK_DRAFT requires DSV41_GEMM_PLANE=1\n"); return 2; }
        const char *pair = getenv("DSV41_PAIR_OVERLAP");
        if (pair && *pair && strcmp(pair, "0")) {
            fprintf(stderr, "server: DSV41_WIDEK_DRAFT conflicts with DSV41_PAIR_OVERLAP\n");
            return 2;
        }
        dsv41_kernels_use_widek_draft(1);
        fprintf(stderr, "server: DSV41_WIDEK_DRAFT=1: W_DPROJ M %u..%u -> wk_m64n128_c4x2 (cl=8, LDS %u), "
                        "W_ENG_WKV M %u..%u -> bigm_m128n224_b6 (58*cl, LDS %u), draft layers -> c512/k4\n",
                (unsigned)PL_WIDEK_DPROJ_MIN_M, (unsigned)PL_WIDEK_DPROJ_MAX_M, PL_WIDEK_DPROJ_LDS,
                (unsigned)PL_WIDEK_ENG_MIN_M, (unsigned)PL_WIDEK_ENG_MAX_M, PL_WIDEK_ENG_LDS);
    }
    const char *c64_v3_env = getenv("DSV41_C64_V3");
    const char *c64_v4_env = getenv("DSV41_C64_V4");
    const char *c64_v5_env = getenv("DSV41_C64_V5");
    const char *rt_v6_env  = getenv("DSV41_ROUTER_V6_R2");
    const char *sm_v6_env  = getenv("DSV41_SEAM_V6_PACK");
    const char *gu_v6c_env = getenv("DSV41_MOE_GU_V6C_REAL");
    const char *dn_v6c_env = getenv("DSV41_MOE_DN_V6C_LOWM");
    const int c64_v4_req = c64_v4_env && strcmp(c64_v4_env, "0");
    const int c64_v5_req = c64_v5_env && strcmp(c64_v5_env, "0");
    const int rt_v6_set  = rt_v6_env && *rt_v6_env;
    const int sm_v6_set  = sm_v6_env && *sm_v6_env;
    const int gu_v6c_set = gu_v6c_env && *gu_v6c_env;
    const int dn_v6c_set = dn_v6c_env && *dn_v6c_env;
    const int v6_any_req = (rt_v6_set && strcmp(rt_v6_env, "0")) || (sm_v6_set && strcmp(sm_v6_env, "0"))
                         || (gu_v6c_set && strcmp(gu_v6c_env, "0"))
                         || (dn_v6c_set && strcmp(dn_v6c_env, "0"));
    if (c64_v3_env && strcmp(c64_v3_env, "0")) {
        if (strcmp(c64_v3_env, "1")) {
            fprintf(stderr, "server: invalid DSV41_C64_V3 (want 0 or 1)\n");
            return 2;
        }
        if (!plane_on) { fprintf(stderr, "server: DSV41_C64_V3 requires DSV41_GEMM_PLANE=1\n"); return 2; }
        const char *pair = getenv("DSV41_PAIR_OVERLAP");
        if (!c64_v4_req && !c64_v5_req && !v6_any_req && pair && *pair && strcmp(pair, "0")) {
            fprintf(stderr, "server: DSV41_C64_V3 conflicts with DSV41_PAIR_OVERLAP\n");
            return 2;
        }
        dsv41_kernels_use_c64_v3(1);
        fprintf(stderr, "server: DSV41_C64_V3=1: 20 verified 0-ULP zero-split-K c64 v3 winners active "
                        "(8 dense/fused GEMMs, c38/c15 routers, seam4c TDM_FN, tx4 heads, MoE GU W6 + DN W4, "
                        "dqkv_v5_dpp, iqw_ms3, h32_w3_wg128, csa2_dpp, idx_key_v2)\n");
    }
    if (c64_v4_req) {
        if (strcmp(c64_v4_env, "1")) {
            fprintf(stderr, "server: invalid DSV41_C64_V4 (want 0 or 1)\n");
            return 2;
        }
        if (!dsv41_c64_v3_enabled()) { fprintf(stderr, "server: DSV41_C64_V4 requires DSV41_C64_V3=1\n"); return 2; }
        if (!plane_on) { fprintf(stderr, "server: DSV41_C64_V4 requires DSV41_GEMM_PLANE=1\n"); return 2; }
        const char *pair = getenv("DSV41_PAIR_OVERLAP");
        if (!c64_v5_req && !v6_any_req && pair && *pair && strcmp(pair, "0")) {
            fprintf(stderr, "server: DSV41_C64_V4 conflicts with DSV41_PAIR_OVERLAP\n");
            return 2;
        }
        dsv41_kernels_use_c64_v4(1);
        fprintf(stderr, "server: DSV41_C64_V4=1: 4 verified 0-ULP c64 v4 winners active "
                        "(lock-free 2-launch select2 s2_c32_q12_bw, MoE GU N=32 b128 M>256 T*3, "
                        "MoE DN b128 STH=4 M>96 T*10, Index H32 p2 w3_c4_vopd)\n");
    }
    if (c64_v5_req) {
        if (strcmp(c64_v5_env, "1")) {
            fprintf(stderr, "server: invalid DSV41_C64_V5 (want 0 or 1)\n");
            return 2;
        }
        if (!dsv41_c64_v4_enabled()) { fprintf(stderr, "server: DSV41_C64_V5 requires DSV41_C64_V4=1\n"); return 2; }
        if (!dsv41_c64_v3_enabled()) { fprintf(stderr, "server: DSV41_C64_V5 requires DSV41_C64_V3=1\n"); return 2; }
        if (!plane_on) { fprintf(stderr, "server: DSV41_C64_V5 requires DSV41_GEMM_PLANE=1\n"); return 2; }
        const char *pair = getenv("DSV41_PAIR_OVERLAP");
        if (!v6_any_req && pair && *pair && strcmp(pair, "0")) {
            fprintf(stderr, "server: DSV41_C64_V5 conflicts with DSV41_PAIR_OVERLAP\n");
            return 2;
        }
        dsv41_kernels_use_c64_v5(1);
        fprintf(stderr, "server: DSV41_C64_V5=1: the v5 kernels active "
                        "(cl=1 dense GEMMs replacing v3 WQB + M 257..384, c47/c51 routers, "
                        "lifted tx4 heads & tg4c seam M<=384, MoE GU N=32 nb3/nb2, attn_inv_v5_nt)\n");
    }
    if (rt_v6_set && strcmp(rt_v6_env, "0") && strcmp(rt_v6_env, "1")) {
        fprintf(stderr, "server: invalid DSV41_ROUTER_V6_R2 (want 0 or 1)\n");
        return 2;
    }
    if (sm_v6_set && strcmp(sm_v6_env, "0") && strcmp(sm_v6_env, "1")) {
        fprintf(stderr, "server: invalid DSV41_SEAM_V6_PACK (want 0 or 1)\n");
        return 2;
    }
    if (gu_v6c_set && strcmp(gu_v6c_env, "0") && strcmp(gu_v6c_env, "1")) {
        fprintf(stderr, "server: invalid DSV41_MOE_GU_V6C_REAL (want 0 or 1)\n");
        return 2;
    }
    if (dn_v6c_set && strcmp(dn_v6c_env, "0") && strcmp(dn_v6c_env, "1")) {
        fprintf(stderr, "server: invalid DSV41_MOE_DN_V6C_LOWM (want 0 or 1)\n");
        return 2;
    }
    {
        const int rt_on    = rt_v6_set  ? !strcmp(rt_v6_env, "1")  : 0;
        const int sm_on    = sm_v6_set  ? !strcmp(sm_v6_env, "1")  : 0;
        const int guc_on   = gu_v6c_set ? !strcmp(gu_v6c_env, "1") : 0;
        const int dnc_on   = dn_v6c_set ? !strcmp(dn_v6c_env, "1") : 0;
        if (rt_on || sm_on || guc_on || dnc_on) {
            if (!dsv41_c64_v5_enabled()) { fprintf(stderr, "server: the optional c64 kernels require DSV41_C64_V5=1\n"); return 2; }
            if (!dsv41_c64_v4_enabled()) { fprintf(stderr, "server: the optional c64 kernels require DSV41_C64_V4=1\n"); return 2; }
            if (!dsv41_c64_v3_enabled()) { fprintf(stderr, "server: the optional c64 kernels require DSV41_C64_V3=1\n"); return 2; }
            if (!plane_on) { fprintf(stderr, "server: the optional c64 kernels require DSV41_GEMM_PLANE=1\n"); return 2; }
            const char *pair = getenv("DSV41_PAIR_OVERLAP");
            if (pair && *pair && strcmp(pair, "0")) {
                fprintf(stderr, "server: the optional c64 kernels conflict with DSV41_PAIR_OVERLAP\n");
                return 2;
            }
            if (rt_on) {
                dsv41_kernels_use_router_v6_r2(1);
                fprintf(stderr, "server: DSV41_ROUTER_V6_R2=1: router r6_16x48 102d16635e25 M 97..384 LDS 308240\n");
            }
            if (sm_on) {
                dsv41_kernels_use_seam_v6_pack(1);
                fprintf(stderr, "server: DSV41_SEAM_V6_PACK=1: seam tg4c_v6_pack2 592d435cd8d4 M 65..384 LDS 81312\n");
            }
            if (guc_on) {
                dsv41_kernels_use_moe_gu_v6c_real(1);
                fprintf(stderr, "server: DSV41_MOE_GU_V6C_REAL=1: moe_gu real-routing schedule (4..63 v5_s2nb3, 64..160 w15_s2nb2 d6256e81b1a2, 161..320 w15_s1nb3 75887cf084d6, 321..384 w15_s2nb3_ntrt a7d7f1494527)\n");
            }
            if (dnc_on) {
                dsv41_kernels_use_moe_dn_v6c_lowm(1);
                fprintf(stderr, "server: DSV41_MOE_DN_V6C_LOWM=1: moe_dn v4_b128 extended to M 17..96 (M<=16 keeps Mode 3 / k640_w32)\n");
            }
        }
    }
    for (int i = 0; i < 5; ++i) {
        static const char *const name[5] = {"DSV41_PUSH_NT", "DSV41_SEAM_V7_BF16", "DSV41_ROUTER_V6F_R7", "DSV41_PUSH_ST16", "DSV41_ROUTER_R6M17"};
        const char *v = getenv(name[i]);
        if (!v || !*v || !strcmp(v, "0")) continue;
        if (strcmp(v, "1")) { fprintf(stderr, "server: invalid %s (want 0 or 1)\n", name[i]); return 2; }
        if (!dsv41_c64_v5_enabled()) { fprintf(stderr, "server: %s requires DSV41_C64_V5=1\n", name[i]); return 2; }
        if (i == 0) {
            dsv41_kernels_use_push_nt(1);
            fprintf(stderr, "server: DSV41_PUSH_NT=1: non-temporal push stores (ar_push and WO_B) M 97..1024\n");
        } else if (i == 1) {
            dsv41_kernels_use_seam_v7_bf16(1);
            fprintf(stderr, "server: DSV41_SEAM_V7_BF16=1: seam tg4c_v7_bf16 d14b13aeed14 M 65..384 LDS 81312, mix weights as BF16\n");
        } else if (i == 3) {
            dsv41_kernels_use_push_st16(1);
            fprintf(stderr, "server: DSV41_PUSH_ST16=1: ar_push_st16 9af7f24d6c54, 16 bytes a lane, M 97..1024\n");
        } else if (i == 4) {
            dsv41_kernels_use_router_r6m17(1);
            fprintf(stderr, "server: DSV41_ROUTER_R6M17=1: router r6m17 e357ad4543b4 target layers M %u..%u grid 8*ceil(M/16) LDS %u\n",
                    PL_R6M17_MIN_M, PL_R6M17_MAX_M, PL_R6M17_LDS);
        } else {
            dsv41_kernels_use_router_v6f_r7(1);
            fprintf(stderr, "server: DSV41_ROUTER_V6F_R7=1: router r7_mc4 02af2ba56e19 M 257..384 cluster 4 grid 32*ceil(M/64) LDS 308240\n");
        }
    }
    {
        const char *sw3 = getenv("DSV41_SELECT_W3");
        if (sw3 && *sw3 && strcmp(sw3, "0")) {
            if (strcmp(sw3, "1")) { fprintf(stderr, "server: invalid DSV41_SELECT_W3 (want 0 or 1)\n"); return 2; }
            if (!dsv41_c64_v4_enabled()) { fprintf(stderr, "server: DSV41_SELECT_W3 requires DSV41_C64_V4=1\n"); return 2; }
            dsv41_kernels_use_select_w3(1);
            fprintf(stderr, "server: DSV41_SELECT_W3=1: select2 w3_top3_q12 (d0019a03d716, LDS 20592) + w3_root (78e5bb114f48, LDS 20864)\n");
        }
        const char *fm = getenv("DSV41_FUSE_MIXED");
        if (fm && *fm && strcmp(fm, "0")) {
            if (strcmp(fm, "1")) { fprintf(stderr, "server: invalid DSV41_FUSE_MIXED (want 0 or 1)\n"); return 2; }
            dsv41_serve_fuse_mixed(1);
            fprintf(stderr, "server: DSV41_FUSE_MIXED=1: fuse mixed verify+prefill steps up to vrows/vruns (pure-seed 16-run cap preserved)\n");
        }
        const char *sf = getenv("DSV41_SCHED_SHORT_FIRST");
        if (sf && *sf && strcmp(sf, "0")) {
            char *end = NULL;
            unsigned long thr = strtoul(sf, &end, 10);
            if (*sf < '0' || *sf > '9' || *end || thr == 0 || thr > 65536) {
                fprintf(stderr, "server: invalid DSV41_SCHED_SHORT_FIRST (want 0 or 1..65536; 1 selects 1000)\n"); return 2;
            }
            sched_short_first = (thr == 1) ? 1000u : (uint32_t)thr;
            const char *sa = getenv("DSV41_SCHED_SHORT_AGE");
            if (sa && *sa) {
                unsigned long age = strtoul(sa, &end, 10);
                if (*sa < '0' || *sa > '9' || *end || age < 1 || age > 1024) {
                    fprintf(stderr, "server: invalid DSV41_SCHED_SHORT_AGE (want 1..1024)\n"); return 2;
                }
                sched_short_age = (uint32_t)age;
            }
            fprintf(stderr, "server: DSV41_SCHED_SHORT_FIRST=%u (age=%u): aged short-prompt priority preserving pure burst and equal shares\n",
                    sched_short_first, sched_short_age);
        }
    }
    const char *wqb_env = getenv("DSV41_WQB_IN");
    if (wqb_env && !strcmp(wqb_env, "1")) {
        if ((dsv41_gemm_k8_mask() & 12) != 12) { fprintf(stderr, "server: DSV41_WQB_IN=1 requires DSV41_GEMM_K8 with bits 4 (WQ_B) and 8 (WQKV_A)\n"); return 2; }
        if (!(flags & PL_FUSE_EPI)) { fprintf(stderr, "server: DSV41_WQB_IN=1 needs PL_FUSE_EPI\n"); return 2; }
        dsv41_kernels_use_wqb_in(1);
        fprintf(stderr, "server: attention M <= %u runs k_dsv41_wqb_in.bin (dual_qkv prep + WQ_B in one launch)\n", PL_WQB_IN_MAX_M);
    }
    const char *dn_tile_env = getenv("DSV41_MOE_DN_TILE");
    const int dn_tile_on = dn_tile_env && !strcmp(dn_tile_env, "1");
    if (dn_tile_on) {
        dsv41_engine_use_dn_tile(1);
        fprintf(stderr, "server: routed MoE DN uses 16xK128 tiled layout (*_tile.bin + loader dn_pack_tp4)\n");
    }
    const char *gu_bn96_env = getenv("DSV41_MOE_GU_BN96");
    if (gu_bn96_env && *gu_bn96_env && strcmp(gu_bn96_env, "0")) {
        if (strcmp(gu_bn96_env, "1")) {
            fprintf(stderr, "server: invalid DSV41_MOE_GU_BN96 (want 0 or 1)\n"); return 2;
        }
        if (!gu_tile_on || !gu_k4_on) {
            fprintf(stderr, "server: DSV41_MOE_GU_BN96=1 requires DSV41_MOE_GU_TILE=1 and DSV41_MOE_GU_SH_K4=1\n");
            return 2;
        }
        if (!(flags & PL_FUSE_SHARED)) { fprintf(stderr, "server: DSV41_MOE_GU_BN96=1 needs PL_FUSE_SHARED (%u) in --flags\n", (unsigned)PL_FUSE_SHARED); return 2; }
        dsv41_kernels_use_gu_bn96(1);
        dsv41_engine_use_gu_bn96(1);
        fprintf(stderr, "server: MoE GU SH M <= %u runs k_dsv41_moe_gu_m16_bn96_k8.bin (block %u, LDS %u; M > %u keeps K4)\n",
                PL_GU_BN96_MAX_M, PL_GU_BN96_BLOCK, PL_GU_BN96_LDS, PL_GU_BN96_MAX_M);
    }
    const char *gu_mid_env = getenv("DSV41_MOE_GU_MID");
    if (gu_mid_env && !strcmp(gu_mid_env, "1")) {
        if (!gu_tile_on || !gu_k4_on) { fprintf(stderr, "server: DSV41_MOE_GU_MID=1 requires DSV41_MOE_GU_TILE=1 and DSV41_MOE_GU_SH_K4=1\n"); return 2; }
        if (!(flags & PL_FUSE_SHARED)) { fprintf(stderr, "server: DSV41_MOE_GU_MID=1 needs PL_FUSE_SHARED (%u) in --flags\n", (unsigned)PL_FUSE_SHARED); return 2; }
        dsv41_kernels_use_gu_mid(1);
        dsv41_engine_use_gu_mid(1);
        fprintf(stderr, "server: MoE GU SH M %u..%u runs k_dsv41_moe_gu_w4a8_mid_tile.bin (block %u, LDS %u)\n",
                PL_GU_MID_MIN_M, (unsigned)PL_MAX_M, PL_GU_MID_BLOCK, PL_GU_MID_LDS);
    }
    const char *gu_sh2_env = getenv("DSV41_MOE_GU_SH2");
    if (gu_sh2_env && !strcmp(gu_sh2_env, "1")) {
        if (!gu_tile_on || !gu_k4_on) { fprintf(stderr, "server: DSV41_MOE_GU_SH2=1 requires DSV41_MOE_GU_TILE=1 and DSV41_MOE_GU_SH_K4=1\n"); return 2; }
        if (!(flags & PL_FUSE_SHARED)) { fprintf(stderr, "server: DSV41_MOE_GU_SH2=1 needs PL_FUSE_SHARED (%u) in --flags\n", (unsigned)PL_FUSE_SHARED); return 2; }
        dsv41_kernels_use_gu_sh2(1);
        dsv41_engine_use_gu_sh2(1);
        fprintf(stderr, "server: DSV41_MOE_GU_SH2=1: MoE GU SH M %u..%u runs sh2_v5_n32_s2nb3 (LDS %u), M %u..%u runs sh2_w15_s10_s2nb2_nt (LDS %u), block %u\n",
                PL_GU_SH2_MIN_M, PL_GU_SH2_SPLIT_M, PL_GU_SH2_V5_LDS,
                PL_GU_SH2_SPLIT_M + 1u, (unsigned)PL_GU_SH2_MAX_M, PL_GU_SH2_W15_LDS, PL_GU_SH2_BLOCK);
    }
    const char *dn_deep_env = getenv("DSV41_MOE_DN_DEEP");
    if (dn_deep_env && *dn_deep_env && strcmp(dn_deep_env, "0")) {
        int dn_deep_mode = 0;
        if (!strcmp(dn_deep_env, "1")) dn_deep_mode = 1;
        else if (!strcmp(dn_deep_env, "2")) dn_deep_mode = 2;
        else { fprintf(stderr, "server: invalid DSV41_MOE_DN_DEEP (want 0, 1=deep, or 2=deep+noinv)\n"); return 2; }
        if (!dn_tile_on) { fprintf(stderr, "server: DSV41_MOE_DN_DEEP=%d requires DSV41_MOE_DN_TILE=1\n", dn_deep_mode); return 2; }
        if (!(flags & PL_FUSE_SHARED)) { fprintf(stderr, "server: DSV41_MOE_DN_DEEP=%d needs PL_FUSE_SHARED (%u) in --flags\n", dn_deep_mode, (unsigned)PL_FUSE_SHARED); return 2; }
        const char *dn_max_env = getenv("DSV41_MOE_DN_DEEP_MAX");
        unsigned long dn_max = EN_DN_DEEP_MAX_M;
        if (dn_max_env && *dn_max_env) {
            char *end;
            dn_max = strtoul(dn_max_env, &end, 10);
            if (strspn(dn_max_env, "0123456789") != strlen(dn_max_env) || *end || !dn_max || dn_max > PL_MAX_M) { fprintf(stderr, "server: invalid DSV41_MOE_DN_DEEP_MAX, need 1..%u\n", (unsigned)PL_MAX_M); return 2; }
        }
        dsv41_engine_use_dn_deep(dn_deep_mode);
        dsv41_engine_set_dn_deep_max((uint32_t)dn_max);
        fprintf(stderr, "server: MoE DN SH M <= %lu runs %s\n", dn_max,
                dn_deep_mode == 2 ? "k_dsv41_moe_dn_w4a8_k640_sh_deep_noinv_tile.bin (5-bank deep + SCOPE_DEV noinv)"
                                  : "k_dsv41_moe_dn_w4a8_k640_sh_deep_tile.bin (5-bank deep)");
    }
    const char *mono_env = getenv("DSV41_MONO_MOE");
    if (mono_env && strcmp(mono_env, "0")) {
        if (strcmp(mono_env, "1")) { fprintf(stderr, "server: DSV41_MONO_MOE=%s: want 0 or 1\n", mono_env); return 2; }
        const uint32_t need = PL_FUSE_MOE | PL_FUSE_SHARED;
        if ((flags & need) != need) { fprintf(stderr, "server: DSV41_MONO_MOE=1 needs PL_FUSE_MOE and PL_FUSE_SHARED (%u) in --flags\n", need); return 2; }
        if (!gu_tile_on || !dn_tile_on) { fprintf(stderr, "server: DSV41_MONO_MOE=1 requires DSV41_MOE_GU_TILE=1 and DSV41_MOE_DN_TILE=1\n"); return 2; }
        const char *rf = getenv("DSV41_ROUTER_FAST"), *sp = getenv("DSV41_SEAM_PUSH"), *pair = getenv("DSV41_PAIR_OVERLAP");
        if (!rf || strcmp(rf, "1")) { fprintf(stderr, "server: DSV41_MONO_MOE=1 requires DSV41_ROUTER_FAST=1 (the other row counts)\n"); return 2; }
        if (!sp || strcmp(sp, "1")) { fprintf(stderr, "server: DSV41_MONO_MOE=1 requires DSV41_SEAM_PUSH=1\n"); return 2; }
        if (pair && *pair && strcmp(pair, "0")) { fprintf(stderr, "server: DSV41_MONO_MOE=1 conflicts with DSV41_PAIR_OVERLAP\n"); return 2; }
        dsv41_kernels_use_moe_mono(1);
        fprintf(stderr, "server: target MoE at M =");
        for (uint32_t m = 1; m <= PL_MOE_MONO_MAX_M; ++m) if (dsv41_moe_mono_runs(m, 0, flags)) fprintf(stderr, " %u", m);
        fprintf(stderr, " runs k_dsv41_moe_mono_m16_e384.bin (router BF16, one launch)\n");
    }
    const char *dn_big_env = getenv("DSV41_MOE_DN_BIG");
    const int dn_big_on = dn_big_env && !strcmp(dn_big_env, "1");
    if (dn_big_on) {
        if (!dn_tile_on) { fprintf(stderr, "server: DSV41_MOE_DN_BIG=1 requires DSV41_MOE_DN_TILE=1\n"); return 2; }
        dsv41_kernels_use_dn_big(1);
        fprintf(stderr, "server: routed DN M > %u runs k_dsv41_moe_dn_w4a8_k640_big_tile.bin (block %u, LDS %u)\n",
                (unsigned)PL_MAX_M, PL_DN_BIG_BLOCK, PL_DN_BIG_LDS);
    }
    {
        const char *dnr1 = getenv("DSV41_MOE_DN_V4R1");
        if (dnr1 && *dnr1 && strcmp(dnr1, "0")) {
            if (strcmp(dnr1, "1")) { fprintf(stderr, "server: invalid DSV41_MOE_DN_V4R1 (want 0 or 1)\n"); return 2; }
            if (!dsv41_c64_v4_enabled() || !dn_big_on) {
                fprintf(stderr, "server: DSV41_MOE_DN_V4R1 requires DSV41_C64_V4=1 and DSV41_MOE_DN_BIG=1\n"); return 2;
            }
            dsv41_kernels_use_moe_dn_v4r1(1);
            fprintf(stderr, "server: DSV41_MOE_DN_V4R1=1: moe_dn v4r1_s2nb3 fa72bb78cb9f (4-WG/CU, LDS 71680) on big_dn steps\n");
        }
    }
    const char *dn_run = getenv("DSV41_MOE_DN_RUN");   /* opt-in: 1 = d8_ntrt_opt, 2 = d6_nt_opt */
    if (dn_run && *dn_run && strcmp(dn_run, "0")) {
        if (strlen(dn_run) != 1 || dsv41_kernels_use_dn_run(dn_run[0] - '0')) { fprintf(stderr, "server: DSV41_MOE_DN_RUN=%s: want 0, 1 or 2\n", dn_run); return 2; }
        if (!dn_big_on) { fprintf(stderr, "server: DSV41_MOE_DN_RUN requires DSV41_MOE_DN_BIG=1\n"); return 2; }
        fprintf(stderr, "server: routed DN M > %u runs %s instead\n", (unsigned)PL_MAX_M,
                dsv41_dn_run_mode() == 2 ? "k_dsv41_moe_dn_w4a8_run_d6_tile.bin (d6_nt_opt)"
                                         : "k_dsv41_moe_dn_w4a8_run_tile.bin (d8_ntrt_opt)");
    }
    if (dsv41_engine_use_code_copies(getenv("DSV41_CODE_COPIES"))) {
        fprintf(stderr, "server: DSV41_CODE_COPIES needs 1..%u\n", (unsigned)PL_LAYERS); return 2;
    }
    const char *sel1 = getenv("DSV41_SELECT1");
    if (sel1 && strcmp(sel1, "0")) {
        const char *pair = getenv("DSV41_PAIR_OVERLAP");
        if (strcmp(sel1, "1")) { fprintf(stderr, "server: DSV41_SELECT1=%s: want 0 or 1\n", sel1); return 2; }
        if (pair && *pair && strcmp(pair, "0")) { fprintf(stderr, "server: DSV41_SELECT1=1 conflicts with DSV41_PAIR_OVERLAP\n"); return 2; }
        dsv41_kernels_use_select1(1);
    }
    const char *sel1_max = getenv("DSV41_SELECT1_MAX");
    if (sel1_max && *sel1_max) {
        if (!dsv41_select1_enabled()) { fprintf(stderr, "server: DSV41_SELECT1_MAX requires DSV41_SELECT1=1\n"); return 2; }
        char *end;
        const unsigned long v = strtoul(sel1_max, &end, 10);
        if (strspn(sel1_max, "0123456789") != strlen(sel1_max) || *end || v < 7u || v > PL_SEL1_CAP_MAX_M) {
            fprintf(stderr, "server: invalid DSV41_SELECT1_MAX, need 7..%u\n", (unsigned)PL_SEL1_CAP_MAX_M);
            return 2;
        }
        dsv41_kernels_set_select1_max((uint32_t)v);
    }
    for (int i = 0; i < 2; ++i) {
        const char *const name = i ? "DSV41_ROUTER_M1024" : "DSV41_SELECT_W3_1024", *v = getenv(name);
        if (!v || !*v || !strcmp(v, "0")) continue;
        if (strcmp(v, "1")) { fprintf(stderr, "server: invalid %s (want 0 or 1)\n", name); return 2; }
        if (i) {
            if (!dsv41_c64_v5_enabled()) { fprintf(stderr, "server: DSV41_ROUTER_M1024 requires DSV41_C64_V5=1\n"); return 2; }
            dsv41_kernels_use_router_m1024(1);
            fprintf(stderr, "server: DSV41_ROUTER_M1024=1: target routers r4 31eebf520248 M %u..%u, p_d3 fa4f3b6e9b9f M %u..%u in clusters of 4\n",
                    PL_RT_M1024_MIN_M, PL_RT_M1024_R4_MAX_M, PL_RT_M1024_R4_MAX_M + 1u, (unsigned)PL_MAX_M_BIG);
        } else {
            if (!dsv41_select1_enabled() || !dsv41_select_w3_enabled()) { fprintf(stderr, "server: DSV41_SELECT_W3_1024 requires DSV41_SELECT_W3=1 and DSV41_SELECT1=1\n"); return 2; }
            dsv41_kernels_use_select_w3_1024(1);
            fprintf(stderr, "server: DSV41_SELECT_W3_1024=1: the W3 select also runs in steps of 385..%u rows\n", PL_SEL1_W3_MAX_M);
        }
    }
    for (int i = 0; i < 2; ++i) {
        const char *const name = i ? "DSV41_MOE_GU_M1024" : "DSV41_SELECT_MIXED", *v = getenv(name);
        if (!v || !*v || !strcmp(v, "0")) continue;
        if (strcmp(v, "1")) { fprintf(stderr, "server: invalid %s (want 0 or 1)\n", name); return 2; }
        if (i) {
            if (!dsv41_moe_gu_v6c_real_enabled()) { fprintf(stderr, "server: DSV41_MOE_GU_M1024 requires DSV41_MOE_GU_V6C_REAL=1\n"); return 2; }
            dsv41_kernels_use_moe_gu_m1024(1);
            fprintf(stderr, "server: DSV41_MOE_GU_M1024=1: gate/up w15_s10_s1nb3_nt M %u..%u, w15_s10_s2nb3_ntrt M %u..%u\n",
                    PL_V6C_GU_S2NB3_MAX_M + 1u, PL_GU_M1024_S1NB3_MAX_M, PL_GU_M1024_S2NB3_MIN_M, (unsigned)PL_MAX_M_BIG);
        } else {
            if (!dsv41_select1_enabled() || !dsv41_select_w3_enabled()) { fprintf(stderr, "server: DSV41_SELECT_MIXED requires DSV41_SELECT_W3=1 and DSV41_SELECT1=1\n"); return 2; }
            dsv41_kernels_use_select_mixed(1);
            fprintf(stderr, "server: DSV41_SELECT_MIXED=1: the W3 select takes rows of different lengths, up to %u keys\n", (unsigned)DSV41_SELECT1_LIMIT_W3);
        }
    }
    {
        const char *swf = getenv("DSV41_SELECT_W3_FULL");
        if (swf && *swf && strcmp(swf, "0")) {
            if (strcmp(swf, "1")) { fprintf(stderr, "server: invalid DSV41_SELECT_W3_FULL (want 0 or 1)\n"); return 2; }
            if (!dsv41_select_mixed() || !dsv41_select_w3_enabled() || !dsv41_select1_enabled()) {
                fprintf(stderr, "server: DSV41_SELECT_W3_FULL requires DSV41_SELECT_MIXED=1, DSV41_SELECT_W3=1 and DSV41_SELECT1=1\n"); return 2;
            }
            dsv41_kernels_use_select_w3_full(1);
            fprintf(stderr, "server: DSV41_SELECT_W3_FULL=1: select2 w3_full short(1..k)+long(<=%u) q12_s(6a7bf289d102)+q22_s(f157feb57fc7)+s_root(b956ac92f02c)\n",
                    (unsigned)DSV41_SELECT1_LIMIT_W3_LONG);
        }
    }
    {
        const char *dfs = getenv("DSV41_DRAFT_FUSE_SH");
        if (dfs && *dfs && strcmp(dfs, "0")) {
            if (strcmp(dfs, "1")) { fprintf(stderr, "server: invalid DSV41_DRAFT_FUSE_SH (want 0 or 1)\n"); return 2; }
            if (!(flags & PL_FUSE_SHARED)) {
                fprintf(stderr, "server: DSV41_DRAFT_FUSE_SH=1 needs PL_FUSE_SHARED (%u) in --flags\n", (unsigned)PL_FUSE_SHARED); return 2;
            }
            dsv41_kernels_use_draft_fuse_sh(1);
            fprintf(stderr, "server: DSV41_DRAFT_FUSE_SH=1: per-layer-group PL_FUSE_SHARED (target M<=%u, draft 5*batch<=%u)\n",
                    (unsigned)PL_MAX_M, (unsigned)PL_MAX_M);
        }
    }
    {
        const char *dms = getenv("DSV41_MOE_DN_SH_M384");
        if (dms && *dms && strcmp(dms, "0")) {
            if (strcmp(dms, "1")) { fprintf(stderr, "server: invalid DSV41_MOE_DN_SH_M384 (want 0 or 1)\n"); return 2; }
            if (!(flags & PL_FUSE_SHARED)) {
                fprintf(stderr, "server: DSV41_MOE_DN_SH_M384=1 needs PL_FUSE_SHARED (%u) in --flags\n", (unsigned)PL_FUSE_SHARED); return 2;
            }
            if (!dsv41_c64_v4_enabled() || !dn_big_on || !dn_tile_on || !dsv41_moe_dn_v4r1_enabled()) {
                fprintf(stderr, "server: DSV41_MOE_DN_SH_M384=1 requires DSV41_C64_V4=1, DSV41_MOE_DN_BIG=1, DSV41_MOE_DN_TILE=1 and DSV41_MOE_DN_V4R1=1\n"); return 2;
            }
            dsv41_kernels_use_moe_dn_sh_m384(1);
            fprintf(stderr, "server: DSV41_MOE_DN_SH_M384=1: moe_dn_sh v4r1_s2nb3_sh1_dr_w2 a9381ad0efb3 target M %u..%u LDS %u karg %u (drops SH_DN, 1-buf AR_PUSH)\n",
                    (unsigned)(PL_MAX_M + 1u), (unsigned)PL_MOE_DN_SH_M384_MAX_M, (unsigned)PL_MOE_DN_SH_M384_LDS, (unsigned)PL_MOE_DN_SH_M384_KARG);
        }
    }
    {
        const char *mge = getenv("DSV41_MOE_GU_EXIT");
        if (mge && *mge && strcmp(mge, "0")) {
            if (strcmp(mge, "1")) { fprintf(stderr, "server: invalid DSV41_MOE_GU_EXIT (want 0 or 1)\n"); return 2; }
            if (!dsv41_moe_gu_v6c_real_enabled() || !dsv41_kernel_needs_big(K_MOE_GU)) {
                fprintf(stderr, "server: DSV41_MOE_GU_EXIT=1 requires DSV41_MOE_GU_V6C_REAL=1 and DSV41_MOE_GU_BIG=1\n"); return 2;
            }
            dsv41_kernels_use_moe_gu_exit(1);
            fprintf(stderr, "server: DSV41_MOE_GU_EXIT=1: moe_gu w15_s10_s1nb3_nt_exit1 b4e10b99daf5 (W15 s1nb3 rows, LDS %u karg 112)\n",
                    (unsigned)PL_V6C_GU_S1NB3_LDS);
        }
    }
    if (dsv41_select1_enabled())
        fprintf(stderr, "server: index selection of steps up to %u rows runs %s\n",
                dsv41_select1_max(),
                dsv41_select_w3_full_enabled() ? "k_dsv41_select2_w3_{top3_q12_s_filter,top3_q22_s_filter,s_root}.bin (1 to 1M keys)"
                : dsv41_select_w3_enabled() ? "k_dsv41_select2_w3_{top3_q12_filter,root}.bin (two launches)"
                : dsv41_c64_v4_enabled() ? "k_dsv41_select2_v4_{filter,root}.bin (lock-free 2-launch s2_c32_q12_bw)"
                                       : "k_dsv41_select1.bin (one launch per layer)");
    const char *select_pack = getenv("DSV41_SELECT_PACK");
    if (dsv41_engine_use_select_pack(select_pack)) {
        fprintf(stderr, "server: DSV41_SELECT_PACK must be 0 or 1\n"); return 2;
    }
    if (select_pack && !strcmp(select_pack, "1"))
        fprintf(stderr, "server: index selection uses k_dsv41_select_pack.bin\n");
    const char *amin = getenv("DSV41_ATTN_INV_MIN_M");
    if (amin && *amin) {
        char *end;
        unsigned long m = strtoul(amin, &end, 10);
        if (*end || m > 4096) { fprintf(stderr, "invalid DSV41_ATTN_INV_MIN_M\n"); return 2; }
        dsv41_kernels_use_attn_inv((uint32_t)m);
    }
    const char *rt_v2_env = getenv("DSV41_ROUTER_BIG_V2");
    const char *rt_v3_env = getenv("DSV41_ROUTER_V3");
    const int rt_v2_on = rt_v2_env && !strcmp(rt_v2_env, "1");
    const int rt_v3_on = rt_v3_env && !strcmp(rt_v3_env, "1");
    if (rt_v2_on && rt_v3_on) {
        fprintf(stderr, "server: DSV41_ROUTER_V3=1 and DSV41_ROUTER_BIG_V2=1 are mutually exclusive\n"); return 2;
    }
    const char *rt_tdm = getenv("DSV41_ROUTER_BF16_TDM");
    if (rt_tdm && !strcmp(rt_tdm, "1")) {
        if (!rt_v3_on) { fprintf(stderr, "server: DSV41_ROUTER_BF16_TDM=1 needs DSV41_ROUTER_V3=1\n"); return 2; }
        dsv41_kernels_use_router_bf16_tdm(1);
        fprintf(stderr, "server: router target at M=384 uses KT128 and M=1024 uses KT64, other big steps use V3\n");
    }
    const char *rt_16 = getenv("DSV41_ROUTER_16X16");
    if (rt_16 && !strcmp(rt_16, "1")) {
        if (!rt_v3_on) { fprintf(stderr, "server: DSV41_ROUTER_16X16=1 needs DSV41_ROUTER_V3=1\n"); return 2; }
        unsigned long rmax = PL_ROUTER_16X16_MAX_M;
        const char *rt_16_max = getenv("DSV41_ROUTER_16X16_MAX");
        if (rt_16_max && *rt_16_max) {
            char *end;
            rmax = strtoul(rt_16_max, &end, 10);
            if (strspn(rt_16_max, "0123456789") != strlen(rt_16_max) || *end || rmax <= PL_MAX_M || rmax > PL_MAX_M_BIG) {
                fprintf(stderr, "server: invalid DSV41_ROUTER_16X16_MAX, need %u < max <= %u\n", (unsigned)PL_MAX_M, (unsigned)PL_MAX_M_BIG);
                return 2;
            }
        }
        dsv41_kernels_use_router_16x16(1, (uint32_t)rmax);
        fprintf(stderr, "server: router target %u < M <= %lu runs k_dsv41_router_16x16_tdm128_lf.bin (c7 lock-free, LDS %u)\n",
                (unsigned)PL_MAX_M, rmax, PL_ROUTER_16X16_LDS);
    }
    if (rt_v3_on) {
        dsv41_kernels_use_router_v3(1);
        dsv41_engine_use_router_v3(1);
        fprintf(stderr, "server: router M > %u runs k_dsv41_router_v3.bin (LDS %u)\n",
                (unsigned)PL_MAX_M, PL_ROUTER_V3_LDS);
    } else if (rt_v2_on) {
        dsv41_kernels_use_router_big_v2(1);
        dsv41_engine_use_router_big_v2(1);
        fprintf(stderr, "server: router M > %u runs k_dsv41_router_big_v2.bin (LDS %u)\n",
                (unsigned)PL_MAX_M, PL_ROUTER_BIG_V2_LDS);
    }
    const char *rt_fast_env = getenv("DSV41_ROUTER_FAST");
    if (rt_fast_env && !strcmp(rt_fast_env, "1")) {
        dsv41_kernels_use_router_fast(1);
        dsv41_engine_use_router_fast(1);
        fprintf(stderr, "server: router M <= %u runs k_dsv41_router_fast[_m16].bin (LDS %u / %u)\n",
                (unsigned)PL_MAX_M, PL_ROUTER_FAST_LDS, PL_ROUTER_FAST_M16_LDS);
    }
    const char *private_rt = getenv("DSV41_ROUTER_FAST_PRIVATE");
    if (private_rt && !strcmp(private_rt, "1")) {
        if (!dsv41_router_fast_enabled()) {
            fprintf(stderr, "server: DSV41_ROUTER_FAST_PRIVATE=1 needs DSV41_ROUTER_FAST=1\n");
            return 2;
        }
        dsv41_kernels_use_router_fast_private(1);
        fprintf(stderr, "server: private TDM router at target M42 and M96, LDS %u\n", PL_ROUTER_FAST_PRIVATE_LDS);
    }
    const char *tg1 = getenv("DSV41_SEAM_TG1");
    if (tg1 && !strcmp(tg1, "1")) { dsv41_kernels_use_seam_tg1(1); fprintf(stderr, "server: seam M <= %u runs k_dsv41_hc_seam_tg1.bin (1-token groups)\n", PL_SEAM_TG1_MAX_M); }
    const char *scl = getenv("DSV41_SEAM_CLUSTER");
    if (scl && !strcmp(scl, "1")) {
        const char *sp = getenv("DSV41_SEAM_PUSH");
        if (!(tg1 && !strcmp(tg1, "1")) || !(sp && !strcmp(sp, "1"))) {
            fprintf(stderr, "server: DSV41_SEAM_CLUSTER=1 needs DSV41_SEAM_TG1=1 and DSV41_SEAM_PUSH=1\n");
            return 2;
        }
        dsv41_kernels_use_seam_cluster(1);
        fprintf(stderr, "server: seam tg1 launches as 10-workgroup clusters (seam v12 blob, cluster-packet runtime)\n");
    }
    const char *tg1v2 = getenv("DSV41_SEAM_TG1_V2");
    if (tg1v2 && *tg1v2 && strcmp(tg1v2, "0")) {
        if (strcmp(tg1v2, "1") || !(scl && !strcmp(scl, "1"))) {
            fprintf(stderr, "server: DSV41_SEAM_TG1_V2 is 0 or 1 and needs DSV41_SEAM_CLUSTER=1\n"); return 2;
        }
        dsv41_kernels_use_seam_tg1_v2(1);
        fprintf(stderr, "server: seam tg1 clusters run k_dsv41_hc_seam_tg1_v2_push.bin\n");
    }
    const char *tg1m = getenv("DSV41_SEAM_TG1_MAX");
    if (tg1m && *tg1m) {
        char *end; const unsigned long v = strtoul(tg1m, &end, 10);
        if (*end || v < PL_SEAM_TG1_MAX_M || v > dsv41_seam_tg1_cap() || !(scl && !strcmp(scl, "1"))) {
            fprintf(stderr, "server: DSV41_SEAM_TG1_MAX needs %u..%u (%u with DSV41_SEAM_TG1_V2=1) and DSV41_SEAM_CLUSTER=1\n", PL_SEAM_TG1_MAX_M, PL_SEAM_TG1_CLUSTER_MAX_M, PL_SEAM_TG1_V2_MAX_M); return 2;
        }
        dsv41_kernels_set_seam_tg1_max((uint32_t)v);
        fprintf(stderr, "server: seam tg1 clusters run up to M = %lu\n", v);
    }
    const char *spush = getenv("DSV41_SEAM_PUSH");
    if (spush && !strcmp(spush, "1")) { dsv41_engine_use_seam_push(1); fprintf(stderr, "server: seam runs the push builds (k_dsv41_hc_seam*_push.bin)\n"); }
    const char *tg16 = getenv("DSV41_SEAM_TG16");
    const char *tg8 = getenv("DSV41_SEAM_TG8"), *tg4c = getenv("DSV41_SEAM_TG4C");
    if (seam_wide) {
        if (!spush || strcmp(spush, "1")) { fprintf(stderr, "server: DSV41_SEAM_WIDE=1 needs DSV41_SEAM_PUSH=1\n"); return 2; }
        if ((tg4c && !strcmp(tg4c, "0")) || (tg8 && !strcmp(tg8, "0")) || (tg16 && !strcmp(tg16, "0"))) {
            fprintf(stderr, "server: DSV41_SEAM_WIDE=1 conflicts with disabled TG4C, TG8 or TG16\n"); return 2;
        }
        dsv41_kernels_use_seam_wide(1);
        fprintf(stderr, "server: seam wide groups for mixes: TG4C 65..96, TG8W 97..%u, TG16W above\n", PL_SEAM_WIDE_TG8_MAX_M);
    }
    if (seam_wide || (tg16 && !strcmp(tg16, "1"))) {
        const char *ps = getenv("DSV41_SEAM_PUSH");
        if (!ps || strcmp(ps, "1")) { fprintf(stderr, "server: DSV41_SEAM_TG16=1 needs DSV41_SEAM_PUSH=1 (push-only build)\n"); return 2; }
        dsv41_kernels_use_seam_tg16(1);
        if (!seam_wide) fprintf(stderr, "server: seam M > %u runs k_dsv41_hc_seam_tg16_push.bin (16-token groups, WMMA mixes)\n", PL_SEAM_TG16_MIN_M);
    }
    if (seam_wide || (tg8 && !strcmp(tg8, "1"))) {
        const char *ps = getenv("DSV41_SEAM_PUSH");
        if (!ps || strcmp(ps, "1")) { fprintf(stderr, "server: DSV41_SEAM_TG8=1 needs DSV41_SEAM_PUSH=1 (push-only build)\n"); return 2; }
        unsigned long lo = PL_SEAM_TG8_MIN_M, hi = seam_wide ? PL_SEAM_WIDE_TG8_MAX_M : PL_SEAM_TG8_MAX_M;
        const char *s_lo = getenv("DSV41_SEAM_TG8_MIN"), *s_hi = getenv("DSV41_SEAM_TG8_MAX");
        char *end;
        if (s_lo && *s_lo) { lo = strtoul(s_lo, &end, 10); if (*end) lo = 0; else if (!lo) lo = 1; }
        if (s_hi && *s_hi) { hi = strtoul(s_hi, &end, 10); if (*end) hi = 0; }
        if (seam_wide && ((lo != PL_SEAM_TG8_MIN_M && lo != PL_SEAM_TG4C_MAX_M) || hi != PL_SEAM_WIDE_TG8_MAX_M)) {
            fprintf(stderr, "server: DSV41_SEAM_WIDE=1 sets the TG8 limits, omit TG8_MIN and TG8_MAX\n"); return 2;
        }
        if (lo < PL_SEAM_TG1_MAX_M || hi <= lo || hi > PL_MAX_M_BIG) {
            fprintf(stderr, "server: DSV41_SEAM_TG8_MIN/_MAX need %u <= min < max <= %u\n", PL_SEAM_TG1_MAX_M, (unsigned)PL_MAX_M_BIG); return 2;
        }
        dsv41_kernels_use_seam_tg8(1, (uint32_t)lo, (uint32_t)hi);
        if (!seam_wide) fprintf(stderr, "server: seam %lu < M <= %lu runs k_dsv41_hc_seam_tg8_push.bin (8-token groups, wide phase 1)\n", lo, hi);
    }
    if (seam_wide || (tg4c && !strcmp(tg4c, "1"))) {
        const char *ps = getenv("DSV41_SEAM_PUSH");
        if (!ps || strcmp(ps, "1")) { fprintf(stderr, "server: DSV41_SEAM_TG4C=1 needs DSV41_SEAM_PUSH=1 (push-only build)\n"); return 2; }
        if (dsv41_seam_tg1_max() > PL_SEAM_TG4C_MIN_M) {
            fprintf(stderr, "server: DSV41_SEAM_TG4C=1 needs DSV41_SEAM_TG1_MAX <= 64\n"); return 2;
        }
        const char *tg4m = getenv("DSV41_SEAM_TG4C_MAX");
        if (tg4m && *tg4m) {
            char *end;
            const unsigned long v = strtoul(tg4m, &end, 10);
            if (strspn(tg4m, "0123456789") != strlen(tg4m) || *end || v < PL_SEAM_TG4C_MAX_M || v > PL_SEAM_TG4C_WIDE_MAX_M) {
                fprintf(stderr, "server: invalid DSV41_SEAM_TG4C_MAX, need %u..%u\n", PL_SEAM_TG4C_MAX_M, PL_SEAM_TG4C_WIDE_MAX_M);
                return 2;
            }
            dsv41_kernels_set_seam_tg4c_max((uint32_t)v);
        }
        dsv41_kernels_use_seam_tg4c(1);
        fprintf(stderr, "server: seam %u < M <= %u runs k_dsv41_hc_seam_tg4c_push.bin (4-token clusters, cluster-packet runtime)\n", PL_SEAM_TG4C_MIN_M, dsv41_seam_tg4c_max());
    }
    const char *small_nt = getenv("DSV41_SEAM_SMALL_NT");
    if (small_nt && *small_nt && strcmp(small_nt, "0")) {
        if (strcmp(small_nt, "1")) { fprintf(stderr, "server: invalid DSV41_SEAM_SMALL_NT (want 0 or 1)\n"); return 2; }
        if (!dsv41_push_nt_enabled() || !dsv41_seam_v6_pack_enabled() || !dsv41_seam_tg4c_enabled()) { fprintf(stderr, "server: DSV41_SEAM_SMALL_NT requires DSV41_PUSH_NT=1, DSV41_SEAM_V6_PACK=1 and DSV41_SEAM_TG4C=1\n"); return 2; }
        dsv41_kernels_use_seam_small_nt(1);
        fprintf(stderr, "server: DSV41_SEAM_SMALL_NT=1: NT pushes M %u..%u, 4-row seam %s from M %u\n", PL_SEAM_SMALL_MIN_M, (unsigned)PL_MAX_M,
                dsv41_seam_v7_bf16_enabled() ? "v7_bf16" : "pack2", dsv41_seam_v7_bf16_enabled() ? PL_SEAM_SMALL_MIN_M : PL_SEAM_SMALL_PACK2_MIN_M);
    }
    const char *seam16_env = getenv("DSV41_SEAM16");
    if (seam16_env && !strcmp(seam16_env, "1")) {
        if (!spush || strcmp(spush, "1")) {
            fprintf(stderr, "server: DSV41_SEAM16=1 needs DSV41_SEAM_PUSH=1\n");
            return 2;
        }
        dsv41_kernels_use_seam16(1);
        fprintf(stderr, "server: DSV41_SEAM16=1: 77 ordinary seams M %u..%u run s16_n2 (block %u, cluster %u, LDS %u), M %u..%u run s16_n5 (block %u, cluster %u, LDS %u)\n",
                PL_SEAM16_MIN_M, PL_SEAM16_N2_MAX_M, PL_SEAM16_N2_BLOCK, PL_SEAM16_N2_CLUSTER, PL_SEAM16_N2_LDS,
                PL_SEAM16_N5_MIN_M, PL_SEAM16_MAX_M, PL_SEAM16_N5_BLOCK, PL_SEAM16_N5_CLUSTER, PL_SEAM16_N5_LDS);
    }
    const char *seam16_bf_env = getenv("DSV41_SEAM16_BF16");
    if (seam16_bf_env && !strcmp(seam16_bf_env, "1")) {
        if (!spush || strcmp(spush, "1")) {
            fprintf(stderr, "server: DSV41_SEAM16_BF16=1 needs DSV41_SEAM_PUSH=1\n");
            return 2;
        }
        dsv41_kernels_use_seam16_bf16(1);
        fprintf(stderr, "server: DSV41_SEAM16_BF16=1: 77 ordinary seams M %u..%u run b1n2k64 (block %u, cluster %u, LDS %u), M %u..%u run b1n5 (block %u, cluster %u, LDS %u), BF16 fn\n",
                PL_SEAM16_MIN_M, PL_SEAM16_N2_MAX_M, PL_SEAM16_N2_BLOCK, PL_SEAM16_N2_CLUSTER, PL_SEAM16_N2_LDS,
                PL_SEAM16_N5_MIN_M, PL_SEAM16_MAX_M, PL_SEAM16_N5_BLOCK, PL_SEAM16_N5_CLUSTER, PL_SEAM16_N5_LDS);
    }
    const char *mqa_env = getenv("DSV41_SCORER_MQA");
    if (mqa_env && !strcmp(mqa_env, "1")) {
        if (pages > PL_SCORER_MQA_MAX_PAGES) {
            fprintf(stderr, "server: DSV41_SCORER_MQA=1 requires full pages <= %u (got %u; 2^23 gid limit on owner20)\n",
                    PL_SCORER_MQA_MAX_PAGES, pages);
            return 2;
        }
        dsv41_kernels_use_scorer_mqa(1);
        fprintf(stderr, "server: DSV41_SCORER_MQA=1: p0/p1 index scorer runs k_dsv41_mqa_indexer.bin (block %u, LDS %u, pages <= %u), p2 keeps ours\n",
                PL_SCORER_MQA_BLOCK, PL_SCORER_MQA_LDS, PL_SCORER_MQA_MAX_PAGES);
    }
    const char *gu_r32_env = getenv("DSV41_MOE_GU_R32");
    if (gu_r32_env && !strcmp(gu_r32_env, "1")) {
        if (!gu_big || strcmp(gu_big, "1")) {
            fprintf(stderr, "server: DSV41_MOE_GU_R32=1 needs DSV41_MOE_GU_BIG=1\n");
            return 2;
        }
        if (!gu_tile_on) {
            fprintf(stderr, "server: DSV41_MOE_GU_R32=1 needs DSV41_MOE_GU_TILE=1\n");
            return 2;
        }
        dsv41_kernels_use_moe_gu_r32(1);
        fprintf(stderr, "server: DSV41_MOE_GU_R32=1: routed MoE GU M %u..%u runs k_dsv41_moe_gu_w4a8_r32.bin (09c0a620cd3b, block %u, LDS %u, 3 WGs/task)\n",
                PL_GU_R32_MIN_M, (unsigned)PL_GU_R32_MAX_M, PL_GU_BIG_BLOCK, PL_GU_R32_LDS);
    }
    {
        const char *mgea = getenv("DSV41_MOE_GU_EXIT_ALL");
        if (mgea && *mgea && strcmp(mgea, "0")) {
            if (strcmp(mgea, "1")) {
                fprintf(stderr, "server: invalid DSV41_MOE_GU_EXIT_ALL (want 0 or 1)\n");
                return 2;
            }
            if (!dsv41_gu_sh2_enabled() && !(dsv41_moe_gu_v6c_real_enabled() && dsv41_kernel_needs_big(K_MOE_GU)) && !dsv41_moe_gu_r32_enabled()) {
                fprintf(stderr, "server: DSV41_MOE_GU_EXIT_ALL=1 requires DSV41_MOE_GU_SH2=1, DSV41_MOE_GU_V6C_REAL=1 with DSV41_MOE_GU_BIG=1, or DSV41_MOE_GU_R32=1\n");
                return 2;
            }
            dsv41_kernels_use_moe_gu_exit_all(1);
            fprintf(stderr, "server: DSV41_MOE_GU_EXIT_ALL=1: MoE GU epilogue row early-exit variants\n");
        }
    }
    {
        const char *rns = getenv("DSV41_ROUTER_V6_NOSCORE");
        if (rns && *rns && strcmp(rns, "0")) {
            if (strcmp(rns, "1")) {
                fprintf(stderr, "server: invalid DSV41_ROUTER_V6_NOSCORE (want 0 or 1)\n");
                return 2;
            }
            if (!dsv41_router_v6_r2_enabled()) {
                fprintf(stderr, "server: DSV41_ROUTER_V6_NOSCORE=1 requires DSV41_ROUTER_V6_R2=1\n");
                return 2;
            }
            dsv41_kernels_use_router_v6_noscore(1);
            fprintf(stderr, "server: DSV41_ROUTER_V6_NOSCORE=1: router r6_16x48 noscore 6c5b72f6c362\n");
        }
    }
    const char *s4 = getenv("DSV41_SEAM_S4");
    if (s4 && *s4 && strcmp(s4, "0")) {
        if (strcmp(s4, "1") && strcmp(s4, "2")) { fprintf(stderr, "server: invalid DSV41_SEAM_S4 (want 0, 1 or 2)\n"); return 2; }
        if (!dsv41_seam_small_nt_enabled()) { fprintf(stderr, "server: DSV41_SEAM_S4 requires DSV41_SEAM_SMALL_NT=1\n"); return 2; }
        if (*s4 == '1' && dsv41_seam_v7_bf16_enabled()) { fprintf(stderr, "server: DSV41_SEAM_S4=1 has F32 mix weights: use 2 with DSV41_SEAM_V7_BF16=1\n"); return 2; }
        if (*s4 == '2') dsv41_kernels_use_seam_v7_bf16(1);
        dsv41_kernels_use_seam_s4(*s4 - '0');
        fprintf(stderr, "server: DSV41_SEAM_S4=%s: seam %s M %u..%u, %s for the other seams\n", s4, *s4 == '2' ? "s4_bf16" : "s4", PL_SEAM_SMALL_MIN_M, PL_SEAM_S4_MAX_M, *s4 == '2' ? "v7_bf16" : "pack2");
    }
    const char *rt_s8 = getenv("DSV41_ROUTER_S8");
    if (rt_s8 && *rt_s8 && strcmp(rt_s8, "0")) {
        if (strcmp(rt_s8, "1")) { fprintf(stderr, "server: invalid DSV41_ROUTER_S8 (want 0 or 1)\n"); return 2; }
        if (!dsv41_c64_v5_enabled()) { fprintf(stderr, "server: DSV41_ROUTER_S8 requires DSV41_C64_V5=1\n"); return 2; }
        dsv41_kernels_use_router_s8(1);
        fprintf(stderr, "server: DSV41_ROUTER_S8=1: router r9_s8v2 0bee33655985 target layers M %u..%u grid 96*ceil(M/64) cluster %u LDS %u\n",
                PL_RT_S8_MIN_M, PL_RT_S8_MAX_M, PL_RT_S8_CLUSTER, PL_RT_S8_LDS);
    }
    const char *rt_sort4 = getenv("DSV41_ROUTER_SORT4");
    if (rt_sort4 && *rt_sort4 && strcmp(rt_sort4, "0")) {
        if (strcmp(rt_sort4, "1")) { fprintf(stderr, "server: invalid DSV41_ROUTER_SORT4 (want 0 or 1)\n"); return 2; }
        if (!dsv41_router_m1024_enabled() || !dsv41_moe_gu_r32_enabled()) {
            fprintf(stderr, "server: DSV41_ROUTER_SORT4 requires DSV41_ROUTER_M1024=1 and DSV41_MOE_GU_R32=1\n");
            return 2;
        }
        dsv41_kernels_use_router_sort4(1);
        fprintf(stderr, "server: DSV41_ROUTER_SORT4=1: target routers r4_sort4 26276ecae8c2 M %u..%u, p_d3_sort4 5bdaade17e97 M %u..%u in clusters of %u\n",
                PL_RT_M1024_MIN_M, PL_RT_M1024_R4_MAX_M, PL_RT_M1024_R4_MAX_M + 1u, (unsigned)PL_MAX_M_BIG, PL_RT_P_CLUSTER);
    }
    const char *kv4 = getenv("DSV41_KV4");
    if (kv4 && !strcmp(kv4, "1")) {   /* before engine init (blob variants) and kvmem init (row sizes) */
        dsv41_kernels_use_kv4(1);
        fprintf(stderr, "server: KV4: compressed pools FP4 (%u + %u B/row), attention + CSA2 of layers 2..39 run the _kv4 blobs\n",
                PL_KV4_ROW, PL_KV4_SC);
    }
    const char *tg2 = getenv("DSV41_SEAM_TG2");
    if (tg2 && !strcmp(tg2, "1")) { dsv41_kernels_use_seam_tg2(1); fprintf(stderr, "server: seam M <= %u (above the tg1 range) runs k_dsv41_hc_seam_tg2.bin (2-token groups)\n", PL_SEAM_TG2_MAX_M); }
#ifdef DSV41_WITH_STEP1
    const char *s1_env = getenv("DSV41_STEP1");   /* a lone request decodes in one launch per rank (step1/step1_main.h) */
    const int s1_on = s1_env && !strcmp(s1_env, "1");
    const char *s1_wa_env = getenv("DSV41_STEP1_WIDEN_ACTIVE");   /* waiting requests do not count as a second one */
    const uint32_t s1_widen_active = s1_wa_env && !strcmp(s1_wa_env, "1");
    if (s1_widen_active && (!s1_on || sched_max_run != 1u)) {
        fprintf(stderr, "server: DSV41_STEP1_WIDEN_ACTIVE=1 requires DSV41_STEP1=1 and --max-running 1\n");
        return 2;
    }
    char s1_err[512] = "";
    Step1MainArgs s1 = {.pages = pages, .plain = plain, .synth = synth, .conf_sched = conf_sched, .host_pages = host_pages, .kv4 = (uint32_t)dsv41_kv4(), .fast_host = step_fast_host, .widen_active = s1_widen_active};
    snprintf(s1.rot_spec, sizeof s1.rot_spec, "%s", step_rot ? step_rot : "0,0,0,0");
    if (step_rot && strlen(step_rot) == 7) for (int r = 0; r < 4; r++) s1.fixed_rot[r] = step_rot[2*r] - '0';
#if STEP1_TP == 8
    if (step1_tp8_args_ok(s1_err, sizeof s1_err)) { fprintf(stderr, "server: %s\n", s1_err); return 2; }
#endif
    if (s1_on && step1_main_check(&s1, s1_err, sizeof s1_err)) { fprintf(stderr, "server: DSV41_STEP1=1: %s\n", s1_err); return 2; }
#endif
#if STEP1_TP == 8
    if (step1_tp8_settings(argc, argv, model_dir, dirs, (const char *const[]){lut_path, seg_blob, NULL}, step1_main_set_sha(), s1_err, sizeof s1_err)) { fprintf(stderr, "server: %s\n", s1_err); return 2; }
    if (step1_tp8_check_only()) return step1_main_plan(model_dir, pages, swa_pages, max_pos + 16) ? 2 : 0;
    if (!readback) { fprintf(stderr, "server: 8 ranks need --readback 1\n"); return 2; }
    if (step1_tp8_open(s1_err, sizeof s1_err)) { fprintf(stderr, "server: %s\n", s1_err); return 1; }
#endif
    if (dsv41_engine_init(&e, EN_RANKS, big ? big : PL_MAX_M, flags, max_pos, dirs, allow_missing, &why)) {
        fprintf(stderr, "server: engine init: %s\n", why); return 1;
    }
    if (e.code_copies > 1)
        fprintf(stderr, "server: %u code copies by layer, %zu bytes per GPU (+%zu)\n",
                e.code_copies, e.code_bytes, e.code_bytes - e.code_bytes / e.code_copies);
    if (dsv41_attn_inv_enabled() && (!e.kern[K_ATTN_INV].code[0] ||
        (dsv41_kv4() && !e.kern_kv4[K_ATTN_INV].code[0]))) {
        fprintf(stderr, "missing selected H16 fused attention blob\n"); return 2;
    }
    if (dsv41_kv4() && (!e.kern_kv4[K_ATTN].code[0] || !e.kern_kv4[K_CSA2].code[0])) {   /* even with missing blobs allowed:
        an FP8 attention or CSA2 on FP4 pools reads and writes past the rows */
        fprintf(stderr, "server: DSV41_KV4=1 needs k_dsv41_attn_a8w8_h16_kv4.bin and k_dsv41_csa2_compress_kv4.bin in --blobs\n");
        return 2;
    }
    if (host_threads && dsv41_engine_threads(&e, 1)) { fprintf(stderr, "server: host worker threads\n"); return 1; }
    /* Only the dry server accepts parallel submission. */
    e.par_enqueue = host_threads && par_enqueue;
    {   /* off by default. Independent of DSV41_PAIR_OVERLAP: every other packet keeps its barrier, so select1 and the cluster kernels are not touched */
        const char *pr = getenv("DSV41_PAIR_RT_SHGU");
        if (pr && *pr && strcmp(pr, "0")) {
            if (strcmp(pr, "1")) { fprintf(stderr, "server: DSV41_PAIR_RT_SHGU=%s: want 0 or 1\n", pr); return 2; }
            if (!dsv41_c64_v3_enabled() || e.n_gpu != EN_RANKS) { fprintf(stderr, "server: DSV41_PAIR_RT_SHGU=1 needs DSV41_C64_V3=1 and 4 GPUs\n"); return 2; }
            e.pair_rt_shgu = 1;
            fprintf(stderr, "server: DSV41_PAIR_RT_SHGU=1: shared gate/up (97..384 rows) runs next to the router\n");
        }
        const char *ig = getenv("DSV41_INDEX_GROUP");
        if (ig && *ig && strcmp(ig, "0")) {
            if (strcmp(ig, "1") && strcmp(ig, "2")) { fprintf(stderr, "server: DSV41_INDEX_GROUP=%s: want 0, 1 or 2\n", ig); return 2; }
            if (!dsv41_c64_v5_enabled() || e.n_gpu != EN_RANKS) { fprintf(stderr, "server: DSV41_INDEX_GROUP=%s needs DSV41_C64_V5=1 and 4 GPUs\n", ig); return 2; }
            e.index_group = ig[0] - '0';
            if (e.index_group == 2) fprintf(stderr, "server: DSV41_INDEX_GROUP=2: index layers (97..384 rows) run WQKV_A + COMP / dual_qkv + CSA2 / idx_iqw + idx_key / score / filter / root + WQ_B\n");
            else fprintf(stderr, "server: DSV41_INDEX_GROUP=1: index layers (97..384 rows) run WQKV_A + COMP / dual_qkv + CSA2 / idx_key + WQ_B + idx_iqw\n");
        }
    }
    if (readback) {   /* stage step results into coherent host memory with one seg-copy launch per rank */
        FILE *bf = fopen(seg_blob, "rb");
        static uint8_t rblob[1 << 16];
        const size_t rbn = bf ? fread(rblob, 1, sizeof rblob, bf) : 0;
        if (bf) fclose(bf);
        if (dsv41_engine_readback(&e, rblob, rbn, &why)) { fprintf(stderr, "server: readback: %s (%s)\n", why, seg_blob); return 1; }
        fprintf(stderr, "server: readback staging on (%u buffers per rank)\n", e.rb_nseg);
    }
#ifdef SV_DRY
    fake_mt = e.par_enqueue;
#endif
    /* ---- weights */
    const Dsv41MemOps ops = {NULL, m_vram, m_free_vram, m_host, m_free_host, NULL, NULL};
    Dsv41LoadConfig lc;
    memset(&lc, 0, sizeof lc);
    lc.model_dir = model_dir; lc.max_m = big ? big : PL_MAX_M; lc.max_ctx = max_pos;   /* <= 2^20 (ctx limit above) */
    lc.skip_fused_shared_fp8 = !(flags & PL_FUSE_SHARED);
    lc.tile_moe_gu = gu_tile_on;
    lc.tile_moe_dn = dn_tile_on;
    lc.plane_gemm = plane_on;
    lc.ws_n32k4 = dsv41_gemm_tdm_mask();
    lc.hc_fn_bf16 = dsv41_seam_v7_bf16_enabled() || dsv41_seam16_bf16_enabled();
#ifdef SV_DRY
    lc.dry_plan_only = 1;
#endif
    char err[512] = "";
    if (dsv41_model_load(&lc, &ops, &model, err, sizeof err) < 0) { fprintf(stderr, "server: model load: %s\n", err); return 1; }
    if (model.ep_experts) { fprintf(stderr, "server: expert-parallel weights (ep_experts) need expert-parallel MoE kernels; this build has the TP4 ones\n"); return 2; }
    fprintf(stderr, "server: weights %.2f GB + scratch %.2f GB per rank, Engram host %.2f GB, %u tensors\n",
            model.weight_vram_per_rank[0] / 1e9, model.scratch_vram_per_rank[0] / 1e9, model.total_host_engram_bytes / 1e9,
            model.tensors_loaded ? model.tensors_loaded : model.tensors_verified);
    if (lc.ws_n32k4) {   /* every GEMM weight of a selected kind must have both scale layouts */
        static const int kind[WS_N32K4_WEIGHTS] = {W_WQKV_A, W_WQ_B, W_WO_A, W_WO_B};
        for (int r = 0; r < EN_RANKS; ++r) for (int L = 0; L < (int)DSV41_MODEL_LAYERS; ++L) for (int s = 0; s < WS_N32K4_WEIGHTS; ++s)
            if (((lc.ws_n32k4 >> s) & 1) && model.w[r][L][kind[s]].b && !model.ws_n32k4[r][L][s]) {
                fprintf(stderr, "server: n32k4 weight scales missing: rank %d layer %d weight %d\n", r, L, kind[s]); return 1;
            }
        fprintf(stderr, "server: n32k4 weight scales (mask %d): %llu bytes per rank\n", lc.ws_n32k4,
                (unsigned long long)model.ws_n32k4_vram_per_rank);
    }
    /* ---- KV memory: full pool `pages`, SWA pool the same page ids (the serving core shares them) */
#ifdef DSV41_WITH_STEP1
    if (s1_on) step1_mem_scope(STEP1_MEM_EACH, "pool");   /* the step reads these pools, its copy kernel writes them */
#endif
    if (dsv41_kvmem_init(&km, &e, &x, pages, swa_pages, 4 * max_reqs, &why)) { fprintf(stderr, "server: kvmem: %s\n", why); return 1; }
#ifdef DSV41_WITH_STEP1
    step1_mem_scope(0, NULL);
#endif
    fprintf(stderr, "server: KV %u full + %u SWA pages (%u per request, %u requests) = %.2f GB per rank\n", pages, swa_pages,
            max_pages_req, max_reqs, km.bytes_per_rank / 1e9);
    /* ---- bindings */
    float *rot_plain = malloc((size_t)max_pos * 64 * sizeof(float)), *rot_yarn = malloc((size_t)max_pos * 64 * sizeof(float));
    if (!rot_plain || !rot_yarn) { fprintf(stderr, "server: RoPE tables\n"); return 1; }
    dsv41_rope_table(rot_plain, max_pos, 0);
    dsv41_rope_table(rot_yarn, max_pos, 1);
    /* index tiles: closed-form bound over all run widths: B live runs x (ratio-2 dense C/128 + source dense C/64 + reindex min(C, 16384)/64), >= 1 */
    /* index tiles of one step: per run, so per step runs (16, or DSV41_MAX_RUNS for plain decode) */
    const uint64_t C = max_pos, R = plain ? DSV41_MAX_RUNS : DSV41_DRAFT_MAX, B = max_reqs < R ? max_reqs : R;   /* DSpark: <= DSV41_DRAFT_MAX runs (16) */
    const uint64_t tiles64 = B * ((C + 127) / 128 + (C + 63) / 64 + ((C < 16384 ? C : 16384) + 63) / 64);
    const uint32_t tiles = tiles64 ? (uint32_t)tiles64 : 1;
    const char *use_stage = getenv("DSV41_INDEX_STAGE"), *use_tc = getenv("DSV41_TILE_CACHE");
    /* index tile cache (opt-in, DSV41_TILE_CACHE=1, needs DSV41_INDEX_STAGE=1): per-slot dense tiles after the
     * packed ones on every rank and in the stage (dsv41_engine.h Dsv41TileCache); one allocation each */
    const int tc_on = use_tc && !strcmp(use_tc, "1");
    const uint32_t tc_t1 = (max_pages_req + 3) / 4, tc_t2 = (max_pages_req + 7) / 8;
    const uint64_t ct = tc_on ? (uint64_t)max_reqs * (tc_t1 + tc_t2) : 0;
    if (ct + tiles > UINT32_MAX / 2) { fprintf(stderr, "server: tile cache too large\n"); return 1; }
    if (tc_on && !(use_stage && !strcmp(use_stage, "1"))) { fprintf(stderr, "server: DSV41_TILE_CACHE=1 needs DSV41_INDEX_STAGE=1\n"); return 2; }
    if (use_stage && !strcmp(use_stage, "1")) {
        static Dsv41IndexStage stage;
        stage.tiles = aligned_alloc(64, ((size_t)(tiles + ct) * sizeof *stage.tiles + 63) & ~(size_t)63);
        if (!stage.tiles) { fprintf(stderr, "server: index staging allocation failed\n"); return 1; }
        stage.capacity = (uint32_t)(tiles + ct);
        e.index_stage = &stage;
    }
    for (int r = 0; r < EN_RANKS; ++r) {
        Dsv41Bind *b = &e.bind[r];
        b->w = (const Dsv41WRef (*)[W_COUNT])model.w[r];
        b->ep_experts = model.ep_experts;
        b->hc_fn_bf16 = (dsv41_seam_v7_bf16_enabled() || dsv41_seam16_bf16_enabled()) ? (const uint64_t (*)[2])model.hc_fn_bf16[r] : NULL;
        b->ws_n32k4 = dsv41_gemm_tdm_mask() ? (const uint64_t (*)[4])model.ws_n32k4[r] : NULL;
        b->ext[B_IDX_SCORE] = model.idx_score_va[r];
        x.d[r].weights = model.draft_weights[r];
        x.g[r] = model.engram_base[r];
        Dsv41IndexSetup *in = &x.in[r];
        in->tiles = gpu_buf(r, (size_t)(tiles + ct) * sizeof(Dsv41IndexTile));
        in->tile_count = tiles; in->cache_tiles = (uint32_t)ct;   /* tile_count: the packed part */
        in->words = model.idx_score_words;
        in->candidates = (Dsv41IndexCandidates *)(uintptr_t)model.idx_cand_va[r];
        in->candidate_count = model.idx_cand_count;
        in->rot = rot_yarn; in->rot_rows = max_pos;
        x.wire[r] = gpu_buf(r, sizeof(Dsv41TextWire));
        x.out[r] = gpu_buf(r, sizeof(Dsv41IndexBound));
        if (!in->tiles || !x.wire[r] || !x.out[r] || !b->ext[B_IDX_SCORE] || (model.idx_cand_count && !in->candidates)) {
            fprintf(stderr, "server: rank %d buffers: tiles %d wire %d out %d (loader index scratch %d, candidates %d, %u words, %u cands)\n",
                    r, !!in->tiles, !!x.wire[r], !!x.out[r], !!b->ext[B_IDX_SCORE], !!in->candidates, model.idx_score_words,
                    model.idx_cand_count);
            return 1;
        }
    }
    if (dsv41_engram_init_spec(1, 2, spec) || dsv41_engram_init_spec(14, 2, spec + 1)) { fprintf(stderr, "server: Engram spec\n"); return 1; }
    const Dsv41TextConfig cfg = {lut, spec, rot_plain, max_pos, 0, 0};
    /* block tables: the index select kernel reads the full page table on the device (device_pids = pages,
     * 05:38), so both live in coherent host memory mapped on every GPU */
    uint64_t bt_va;
    uint32_t *bt_full = m_host(NULL, (size_t)max_reqs * max_pages_req * 4, &bt_va);
    uint32_t *bt_swa = m_host(NULL, (size_t)max_reqs * max_pages_req * 4, &bt_va);
    if (bt_full) memset(bt_full, 0, (size_t)max_reqs * max_pages_req * 4);
    if (bt_swa) memset(bt_swa, 0, (size_t)max_reqs * max_pages_req * 4);
    if (!bt_full || !bt_swa) { fprintf(stderr, "server: block tables\n"); return 1; }
    dsv41_serve_big(big);
    if (!early_mixed_set) {
        const char *em = getenv("DSV41_EARLY_END_MIXED");
        if (em && em[0]) {
            if (strcmp(em, "0") && strcmp(em, "1")) { fprintf(stderr, "server: DSV41_EARLY_END_MIXED must be 0 or 1\n"); return 2; }
            early_mixed = em[0] == '1';
        }
    }
    if (early_cf && !early_end) { fprintf(stderr, "server: --early-commit-first 1 needs --early-end\n"); return 2; }
    if (early_mixed && (!early_end || plain || host_pages)) {
        fprintf(stderr, "server: --early-end-mixed 1 needs --early-end > 0, DSpark (not --plain-decode) and no KV offload\n"); return 2;
    }
    dsv41_serve_early_end(early_end); dsv41_serve_early_commit_first(early_cf); dsv41_serve_early_end_mixed(early_mixed);
    if (early_mixed) fprintf(stderr, "server: DSV41_EARLY_END_MIXED=1: Stage B mixed early end active (cut after L20 K_DUAL_QKV, keep=%u, commit_first=%u)\n", early_end, early_cf);
    dsv41_serve_big_mixed(big_mixed);
    dsv41_serve_evict_batch(evict_batch, evict_batch_swa);
    dsv41_serve_plain(plain);
    if (conf_sched > 1 || (conf_sched && (plain || conf_fixed <= 0 || conf_expert < 0))) {
        fprintf(stderr, "--conf-sched 1 needs DSpark (not --plain-decode) and a positive --conf-model\n"); return 2;
    }
    dsv41_serve_conf_sched(conf_sched ? conf_fixed : 0.0, conf_expert);
    dsv41_serve_conf_temps(conf_has_t ? conf_t : NULL);
    FILE *conf_log = NULL;
    if (conf_log_path) {
        if (plain) { fprintf(stderr, "--conf-log needs DSpark\n"); return 2; }
        if (!(conf_log = fopen(conf_log_path, "wb"))) { fprintf(stderr, "cannot open --conf-log %s\n", conf_log_path); return 2; }
        dsv41_serve_conf_log(conf_log);
    }
    if (dsv41_serve_init2(&sv, &e, &x, &cfg, max_reqs, max_pages_req, pages, swa_pages, bt_full, bt_swa, 1 /* config.json eos_token_id */, &why)) {
        fprintf(stderr, "server: serve init: %s\n", why); return 1;
    }
    {
        uint32_t rn_max = 0, rn_free = 0, rn_live = 0;
        uint64_t rn_fail = 0;
        dsv41_serve_radix_stats(&sv, &rn_max, &rn_free, &rn_live, &rn_fail);
        fprintf(stderr, "server: radix tree: %u nodes (%u hash slots, %.1f MB host)\n",
                rn_max, 2u * rn_max, ((double)rn_max * 132.0 + (double)(2u * rn_max) * 16.0) / 1e6);
    }
    sv.wait = wait_device;
    /* ---- index tile cache (opt-in, DSV41_TILE_CACHE=1, needs DSV41_INDEX_STAGE=1): per-slot dense tiles kept on
     * every rank, rebuilt from first_position on only (dsv41_engine.h Dsv41TileCache) */
    const char *reuse = getenv("DSV41_TILE_REUSE");
    const int tile_reuse = reuse && !strcmp(reuse, "1");
    if (tile_reuse && !tc_on) { fprintf(stderr, "server: tile reuse needs the tile cache\n"); return 2; }
    fprintf(stderr, "server: TILE_REUSE=%d\n", tile_reuse);
    static Dsv41TileCache tcache;
    if (tc_on) {   /* buffers sized above (stage and every rank: tiles + ct) */
        tcache.bt = bt_full; tcache.stride = max_pages_req; tcache.slots = max_reqs;
        tcache.t1 = tc_t1; tcache.t2 = tc_t2; tcache.base = tiles;
        tcache.gen = sv.tc_gen;
        tcache.seen = calloc(max_reqs, 4); tcache.valid = calloc(2ull * max_reqs, 4); tcache.used_at = calloc(max_reqs, 8);
        if (!tcache.seen || !tcache.valid || !tcache.used_at) { fprintf(stderr, "server: tile cache allocation\n"); return 1; }
        memset(tcache.seen, 0xff, max_reqs * 4);   /* never equal to a gen at the first step: valid starts at 0 */
        e.tcache = &tcache;
        fprintf(stderr, "server: index tile cache: %u slots x %u tiles, %.1f MB per rank\n", max_reqs, tcache.t1 + tcache.t2,
                ct * sizeof(Dsv41IndexTile) / 1e6);
    }
    /* ---- KV offload (opt-in): radix pages <-> host tiers in shared GTT, copies by the seg-copy kernel */
    if (host_pages) {
        if (!host_swa_pages) host_swa_pages = host_pages / 8 > 64 ? host_pages / 8 : 64;
        FILE *bf = fopen(seg_blob, "rb");
        static uint8_t blob[1 << 20];
        const size_t bn = bf ? fread(blob, 1, sizeof blob, bf) : 0;
        if (bf) fclose(bf);
        if (!bn) { fprintf(stderr, "server: seg-copy blob %s\n", seg_blob); return 1; }
        /* 8192 segments per batch = 512 full pages (16 planes); 16 batches: a 128K-token restore */
        if (dsv41_kv_xfer_init(&xf, EN_RANKS, blob, bn, 8192, 0, &why) ||
            dsv41_kv_xfer_pool(&xf, 0, km.n_full, (const Dsv41Plane (*)[XF_MAX_PLANES])km.full, pages) ||
            dsv41_kv_xfer_pool(&xf, 1, km.n_swa, (const Dsv41Plane (*)[XF_MAX_PLANES])km.swa, swa_pages)) {
            fprintf(stderr, "server: kv xfer: %s\n", why); return 1;
        }
        uint64_t va;
        void *af = m_host(NULL, (size_t)host_pages * xf.page_bytes[0], &va);
        void *as = m_host(NULL, (size_t)host_swa_pages * xf.page_bytes[1], &va);
        if (!af || !as || dsv41_serve_offload_init(&sv, &ofl, host_pages, host_swa_pages, af, as, xf.page_bytes[0], xf.page_bytes[1],
                                                   &xf, dsv41_kv_copy_submit, dsv41_kv_copy_done, xf_kick, &xf, 0, &why)) {
            fprintf(stderr, "server: offload: %s\n", af && as ? why : "host tier memory"); return 1;
        }
        e.pre_step = xf_flush; e.pre_step_ctx = &xf;
        ofl.drain = xf_drain;
        ofl.fit = xf_fit; ofl.fit_ctx = &xf;
        fprintf(stderr, "server: KV offload on: host %u full + %u SWA pages = %.2f GB (shared GTT)\n", host_pages, host_swa_pages,
                ((double)host_pages * xf.page_bytes[0] + (double)host_swa_pages * xf.page_bytes[1]) / 1e9);
    }
    if (synth) {
        sv.synthetic_al = synth; sv.synthetic_seed = seed;
        fprintf(stderr, "server: WARNING synthetic acceptance %u.%02u is ON: output text is not valid for accuracy\n",
                synth / 100, synth % 100);
    }
#ifdef DSV41_WITH_STEP1
    if (s1_on) {
        s1.e = &e; s1.sv = &sv; s1.km = &km; s1.model = &model; s1.mem = &ops; s1.spec = spec; s1.rot_plain = rot_plain; s1.model_dir = model_dir;
        s1.max_pos = max_pos; s1.max_reqs = max_reqs; s1.max_pages_req = max_pages_req; s1.swa_pages = swa_pages;
        if (step1_main_start(&s1, s1_err, sizeof s1_err)) { fprintf(stderr, "server: DSV41_STEP1=1: %s\n", s1_err); return 1; }
    }
#endif
#if STEP1_TP == 8
    if (step1_tp8_load_only()) {
        fprintf(stderr, "server: stage load: everything is loaded, shared and tested, no step was launched\n");
        const int c = step1_tp8_finish(step1_main_report());
        dsv41_engine_fini(&e);
        return c;
    }
    if (step1_tp8_tray() == 0)   /* tray 1 has no port */
#endif
    if (dsv41_http_init(&hs, &sv, (uint16_t)port, &why)) { fprintf(stderr, "server: http: %s\n", why); return 1; }
#ifdef DSV41_WITH_STEP1
#if STEP1_TP == 8
    if (step1_tp8_tray() == 0)
#endif
    dsv41_serve_early_flush(dsv41_http_flush_req, &hs);
#endif
    const char *rbud = getenv("DSV41_HTTP_READ_BUDGET");   /* opt-in: extra request-body bytes read per poll */
    if (rbud && *rbud) {
        hs.read_budget = strtoull(rbud, NULL, 0);
        fprintf(stderr, "server: http extra reads per poll: %llu B shared, up to %d reads per connection\n",
                (unsigned long long)hs.read_budget, HT_READS_PER_POLL);
    }
    signal(SIGINT, on_signal); signal(SIGTERM, on_signal); signal(SIGPIPE, SIG_IGN);
#if STEP1_TP == 8
    if (step1_tp8_tray()) fprintf(stderr, "server: tray 1 follows tray 0\n"); else
#endif
    fprintf(stderr, "server: listening on port %u (max %u requests, context %u, flags %u)\n", hs.port, max_reqs, ctx, flags);
    fflush(stderr);
    int rc = 0;
    struct timespec ts_loop0, ts_loop1;
    clock_gettime(CLOCK_MONOTONIC, &ts_loop0);
#if STEP1_TP == 8
    while (!max_steps || sv.steps < max_steps) {   /* a stop goes through the trays' common iterations */
        if (stop_flag) step1_tp8_want_stop();
#else
    while (!stop_flag && (!max_steps || sv.steps < max_steps)) {
#endif
#if STEP1_TP == 8
        const int went = step1_tp8_tray() ? step1_tp8_follow(&sv, &why) : dsv41_http_poll(&hs, 50, &why);
        if (went > 0) break;
        if (went < 0) {
#else
        if (dsv41_http_poll(&hs, 50, &why) < 0) {
#endif
            fprintf(stderr, "server: step failed: %s\n", why); rc = 1; break; }
#ifdef DSV41_WITH_STEP1
        if (s1_on) step1_main_tick();
#endif
    }
    clock_gettime(CLOCK_MONOTONIC, &ts_loop1);
    const double run_s = (double)(ts_loop1.tv_sec - ts_loop0.tv_sec) + (double)(ts_loop1.tv_nsec - ts_loop0.tv_nsec) * 1e-9;
    const double per_hr = run_s > 1e-6 ? 3600.0 / run_s : 0.0;
    fprintf(stderr, "server: %llu steps (%llu seed, %llu verify, %llu mixed), %llu rows, acceptance %.3f, %llu streams, %llu radix resumes\n",
            (unsigned long long)sv.steps, (unsigned long long)sv.seed_steps, (unsigned long long)sv.verify_steps,
            (unsigned long long)sv.mixed_steps, (unsigned long long)sv.rows,
            sv.verify_runs ? (double)sv.accepted / sv.verify_runs : 0.0, (unsigned long long)hs.served,
            (unsigned long long)sv.radix_resumes);
    {
        uint32_t rn_max = 0, rn_free = 0, rn_live = 0;
        uint64_t rn_fail = 0;
        dsv41_serve_radix_stats(&sv, &rn_max, &rn_free, &rn_live, &rn_fail);
        fprintf(stderr, "server: radix cache: %llu failed inserts, %u free nodes (%u/%u live), %llu / %llu cached prompt tokens (%.3f)\n",
                (unsigned long long)rn_fail, rn_free, rn_live, rn_max,
                (unsigned long long)sv.cached_prompt_tokens, (unsigned long long)sv.prompt_tokens,
                sv.prompt_tokens ? (double)sv.cached_prompt_tokens / (double)sv.prompt_tokens : 0.0);
        uint32_t eb = 0, ebs = 0;
        uint64_t en = 0, ea = 0;
        dsv41_serve_evict_stats(&eb, &ebs, &en, &ea);
        if (eb || ebs)
            fprintf(stderr, "server: evict batch: %u full, %u window pages; %llu batches, %llu pages ahead of need\n", eb, ebs,
                    (unsigned long long)en, (unsigned long long)ea);
    }
    fprintf(stderr, "server: largest step %u rows, %u runs\n", sv.max_step_rows, sv.max_step_runs);
#ifdef DSV41_WITH_STEP1
    if (s1_on && step1_main_report()) rc = 1;
#endif
    if (wide > 16)
        fprintf(stderr, "server: largest verify %u rows, %u runs; steps with <= %u target rows and more draft rows: %llu\n",
                sv.max_verify_rows, sv.max_verify_runs, SV_BUDGET, (unsigned long long)sv.narrow_wide_steps);
    if (conf_log) { dsv41_serve_conf_log(NULL); fclose(conf_log); }
    if (conf_sched)
        fprintf(stderr, "server: confidence schedule: %llu widths, mean %.2f verify rows (6 without), %llu lone at full width\n",
                (unsigned long long)sv.conf_runs, sv.conf_runs ? (double)sv.conf_rows / (double)sv.conf_runs : 0.0,
                (unsigned long long)sv.conf_lone);
    if (sv.early_keep) {
        const uint64_t tot_cut_steps = sv.early_steps + sv.early_b_steps;
        const uint64_t tot_cut_rows  = sv.early_rows + sv.early_b_cut_rows;
        const double b_mean_hi = sv.early_b_steps ? (double)sv.early_b_hi_rows / (double)sv.early_b_steps : 0.0;
        const double b_mean_lo = sv.early_b_steps ? (double)sv.early_b_lo_rows / (double)sv.early_b_steps : 0.0;
        const double a_mean_hi = sv.early_steps ? (double)sv.early_rows / (double)sv.early_steps : 0.0;
        fprintf(stderr, "server: early end: keep %u, distance %u, commit first %u, mixed %u; "
                "stageA %llu steps cut (%llu rows, mean %.1f->0.0), "
                "stageB %llu steps cut (%llu with decode, %llu rows cut, mean M_hi %.1f -> M_lo %.1f), "
                "per hour: %.1f steps/h with a cut (stageA %.1f, stageB %.1f), %.1f rows/h cut (stageA %.1f, stageB %.1f); "
                "%llu full steps held a chunk that could be cut (%llu of their %llu rows; %llu of these steps with decode rows)\n",
                sv.early_keep, sv.early_dist, early_cf, sv.early_mixed_on,
                (unsigned long long)sv.early_steps, (unsigned long long)sv.early_rows, a_mean_hi,
                (unsigned long long)sv.early_b_steps, (unsigned long long)sv.early_b_dec_steps, (unsigned long long)sv.early_b_cut_rows, b_mean_hi, b_mean_lo,
                (double)tot_cut_steps * per_hr, (double)sv.early_steps * per_hr, (double)sv.early_b_steps * per_hr,
                (double)tot_cut_rows * per_hr, (double)sv.early_rows * per_hr, (double)sv.early_b_cut_rows * per_hr,
                (unsigned long long)sv.early_mixed, (unsigned long long)sv.early_far_rows, (unsigned long long)sv.early_mixed_rows,
                (unsigned long long)sv.early_mixed_dec);
    }
    if (sv.big_steps)
        fprintf(stderr, "server: big prefill steps %llu, %.1f rows each\n", (unsigned long long)sv.big_steps,
                (double)sv.big_rows / (double)sv.big_steps);
    if (pipe_layers) {
        extern void dsv41_pipe_stats(void);
        dsv41_pipe_stats();
    }
    if (getenv("DSV41_KICK_PREFIX") && !strcmp(getenv("DSV41_KICK_PREFIX"), "1")) {
        extern uint64_t dsv41_engine_prefix_ns(void);
        fprintf(stderr, "server: prefix kicks %llu, us per kick from order selection %.2f\n",
                (unsigned long long)e.early_kicks, e.early_kicks ? dsv41_engine_prefix_ns() / 1e3 / e.early_kicks : 0.0);
    }
    if (sv.steps)
        fprintf(stderr, "server: host us per step: batch %.1f, prepare %.1f, engine step %.1f, wait %.1f, finish %.1f\n",
                sv.ns_batch / 1e3 / sv.steps, sv.ns_prepare / 1e3 / sv.steps, sv.ns_step / 1e3 / sv.steps,
                sv.ns_wait / 1e3 / sv.steps, sv.ns_finish / 1e3 / sv.steps);
    if (sv.steps)
        fprintf(stderr, "server: engine us per step: plan %.1f, template check %.1f, index %.1f, kargs %.1f, enqueue %.1f\n",
                e.ns_plan / 1e3 / sv.steps, e.ns_tcheck / 1e3 / sv.steps, e.ns_index / 1e3 / sv.steps,
                e.ns_kargs / 1e3 / sv.steps, e.ns_enqueue / 1e3 / sv.steps);
    if (e.tcache && e.tcache->steps)
        fprintf(stderr, "server: index tile cache: %.1f tiles rebuilt per step (%llu steps, %llu same-slot runs packed)\n",
                (double)e.tcache->built / e.tcache->steps, (unsigned long long)e.tcache->steps,
                (unsigned long long)e.tcache->dup_runs);
    if (sv.verify_steps)
        fprintf(stderr, "server: decode (verify) steps only, us per step: prepare %.1f, engine step %.1f (index %.1f, kargs %.1f)\n",
                sv.ns_v_prepare / 1e3 / sv.verify_steps, sv.ns_v_step / 1e3 / sv.verify_steps,
                sv.ns_v_index / 1e3 / sv.verify_steps, sv.ns_v_kargs / 1e3 / sv.verify_steps);
    if (sv.steps)
        fprintf(stderr, "server: kernargs per step (4 ranks): %.1f KB built, %.1f KB written to device memory, diff %.1f us\n",
                e.karg_bytes_built / 1024.0 / sv.steps, e.karg_bytes_copied / 1024.0 / sv.steps, e.ns_kdiff / 1e3 / sv.steps);
    if (sv.steps && getenv("SV_KDIFF")) {
        fprintf(stderr, "server: template rebuilt on %llu steps, same on %llu; changed kernarg lines per same-template step:",
                (unsigned long long)e.kdiff_steps_rebuilt, (unsigned long long)e.kdiff_steps_same);
        for (int k = 0; k < K_COUNT; ++k)
            if (e.kdiff_lines[k]) fprintf(stderr, " %s %.2f", dsv41_kernels[k].blob, (double)e.kdiff_lines[k] / (e.kdiff_steps_same ? e.kdiff_steps_same : 1));
        fprintf(stderr, "\n");
    }
    if (sv.ofl)
        fprintf(stderr, "server: offload: %llu demote calls, %llu pages to host (%llu dropped), %llu restores (%llu pages, %llu fallbacks, %llu cancel waits, %llu fit waits), %llu kicks\n",
                (unsigned long long)ofl.demote_calls, (unsigned long long)ofl.eng.stat_demoted, (unsigned long long)ofl.eng.stat_demote_drop,
                (unsigned long long)ofl.restores_done, (unsigned long long)ofl.restore_pages, (unsigned long long)ofl.restore_fallbacks,
                (unsigned long long)ofl.cancel_waits, (unsigned long long)ofl.fit_waits,
                (unsigned long long)ofl.kicks);
    stop_offload(&sv);
    if (dsv41_select1_enabled()) fprintf(stderr, "server: index selection: %llu single launches\n", (unsigned long long)e.select1_launches);
#ifdef SV_DRY
    fprintf(stderr, "server: dry: at most %llu launches skipped (no builder or blob), %llu unbuilt per step\n",
            (unsigned long long)dry_skipped_max, (unsigned long long)dry_unbuilt_max);
#endif
#ifdef DSV41_WITH_STEP1
    fprintf(stderr, "server: verify counters: %llu accepted, %llu runs, %llu steps, %llu mixed\n",
            (unsigned long long)sv.accepted, (unsigned long long)sv.verify_runs,
            (unsigned long long)sv.verify_steps, (unsigned long long)sv.mixed_steps);
#endif
    if (synth && sv.synthetic_full_runs)
        fprintf(stderr, "server: synthetic full-width acceptance %.3f over %llu runs\n",
                (double)sv.synthetic_full_accepted / sv.synthetic_full_runs, (unsigned long long)sv.synthetic_full_runs);
#if STEP1_TP == 8
    rc = step1_tp8_finish(rc);   /* before the queues and the files of the runtime are closed */
    if (step1_tp8_tray() == 0)
#endif
    dsv41_http_fini(&hs);
    dsv41_engine_fini(&e);
    return rc;
}
