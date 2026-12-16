/*
 * test_wtrace_cpu.c - Full CPU-only end-to-end verification of per-wave timestamp trace host pipeline.
 *
 * Links REAL serving/wtrace/muse_batch_816b.o + REAL serving/wtrace/muse_wtrace.o!
 * Runs strictly inside device-free bwrap (ZERO GPU use).
 *
 * Modes (via argv[1]):
 *   "main"    : Loads ALL 94 TP4 traced kernels strictly from serving/build/trace/,
 *               runs 3 steps of real muse_cb_dflash2_step (c=1,2,4 ring=2048), verifies
 *               zero df_get_fp8_quant_kern bypasses, verifies 64B kernarg prefix contract,
 *               populates synthetic 100 MHz wave stamps (with launch+tail skew), injects
 *               1 missing_waves + 1 dropped_large (>16384), records host ranges, and writes
 *               real tools/prof v1 .bin + .waves.csv for plasm_prof_report.py + check_trace_json.py!
 *   "off"     : Runs with PLASM_WTRACE=0, verifies g_wtrace_on==0 and p[-16..-1]==0 on all allocs.
 *   "exhaust" : Runs with PLASM_WTRACE_ARENA_MB=1, verifies global exhaustion latch + zeroed prefix.
 */
#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <execinfo.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include "kfd_vram_flags.h"

static void segv_handler(int sig) {
    void *bt[32];
    int n = backtrace(bt, 32);
    fprintf(stderr, "CRASH sig=%d:\n", sig);
    backtrace_symbols_fd(bt, n, 2);
    _exit(128 + sig);
}

#define CB_MAX_GPUS 8u
#define CK_COUNT    94u   /* TP4 + CB_WTRACE adds CK_DF_QUANT_FP8 = 93 */

typedef struct {
    const uint32_t *ctx_src_idx;
    const uint64_t *ctx_tok_meta;
    const uint32_t *cur_toks;
    const void     *req_slots;
    const void     *req_base_pos;
    uint32_t       *out_draft_ids;
    uint32_t        n_ctx;
    uint32_t        c_draft;
} CbDfArgs;

/* Globals expected by muse_batch_816b.o & muse_wtrace.o */
int32_t  g_n_gpus = 4;
uint32_t g_bench_n_layers = 4;
uint32_t g_step_bench_active = 1;
uint32_t g_vocab_per_gpu = 50512;
uint32_t cb_bench_ts_mode = 0;
uint32_t g_prof_step = 0, g_prof_tag = 0, g_prof_on = 0;
uint64_t g_ep_remap_host[256];
uint64_t g_df_fc[8], g_df_hidden_norm[8];
uint64_t g_embed_tokens_vram[8] = {0x100000,0x100000,0x100000,0x100000};
uint64_t g_df_embed_tokens[8]   = {0x200000,0x200000,0x200000,0x200000};
uint64_t g_df_final_norm[8]     = {0x300000,0x300000,0x300000,0x300000};
uint64_t g_df_lm_head[8]        = {0x400000,0x400000,0x400000,0x400000};
uint64_t g_lm_head[8]           = {0x400000,0x400000,0x400000,0x400000};
uint64_t g_final_norm[8]        = {0x300000,0x300000,0x300000,0x300000};
uint64_t g_layer_vram[8 * 62];
uint64_t g_p2p_buf[8];
void    *g_kern_dir = NULL;
void    *g_dflash2_dir = (void *)0x1;

/* Real symbols from serving/wtrace/muse_batch_816b.o */
extern uint8_t  cb_ws[];
extern uint32_t cb_inited, cb_4wg_enabled;
extern uint64_t cb_kern_va[CB_MAX_GPUS * CK_COUNT];
extern void    *cb_shared_meta;
extern uint64_t cb_df_kv_base[CB_MAX_GPUS];
extern uint64_t cb_p2p_a[CB_MAX_GPUS];
extern uint64_t cb_lamp_rs[CB_MAX_GPUS];
extern void    *cb_argmax_vals;
extern void    *cb_argmax_ids;
extern int32_t  cb_load_kern_one(int32_t kid);
extern int32_t  muse_cb_dflash2_step(const CbDfArgs *args);

/* Real symbols from serving/wtrace/muse_wtrace.o */
extern volatile uint32_t g_wtrace_on;
extern volatile uint32_t g_wtrace_paused;
extern int  wtrace_init(uint32_t n_gpus);
extern void wtrace_register_ka_range(uint32_t gpu, uint64_t lo, uint64_t hi);
extern void wtrace_register_kernel(uint64_t code_va, const char *name);
extern void wtrace_on_enqueue(uint32_t gpu, uint64_t code_va, uint64_t ka_va,
                              uint32_t grid_x, uint32_t block_x, uint32_t flags,
                              uint32_t tag, uint32_t step);
extern void wtrace_host_begin(const char *name);
extern void wtrace_host_end(const char *name);
extern void wtrace_host_mark(const char *name);
extern void wtrace_step_boundary(void);
extern void wtrace_begin_case(uint32_t expected_steps);
extern int  wtrace_end_case(uint32_t expected_steps);
extern void wtrace_fini(void);

#define ASM_CB __attribute__((force_align_arg_pointer))

/* Trampoline aliases expected by muse_batch_816b.o when built with CB_WTRACE=1 */
ASM_CB void wtrace_asm_register_ka_range(uint32_t g, uint64_t lo, uint64_t hi) {
    wtrace_register_ka_range(g, lo, hi);
}
ASM_CB void wtrace_asm_prof_host_begin(const char *s) { wtrace_host_begin(s); }
ASM_CB void wtrace_asm_prof_host_end(const char *s)   { wtrace_host_end(s); }
ASM_CB void wtrace_asm_prof_host_mark(const char *s)  { wtrace_host_mark(s); }
ASM_CB void prof_host_begin(const char *s) { (void)s; }
ASM_CB void prof_host_end(const char *s)   { (void)s; }
ASM_CB void prof_host_mark(const char *s)  { (void)s; }

/* Mock KFD runtime + synthetic 100 MHz GPU clock */
static uint64_t g_mono0_ns = 0;
static uint64_t g_gpu_tick[4] = {10000000ULL, 10000010ULL, 10000020ULL, 10000030ULL};
static uint64_t g_gpu_tick0[4] = {10000000ULL, 10000010ULL, 10000020ULL, 10000030ULL};
static uint32_t g_enq_cnt[4];
static uint64_t g_waves_sum[4];
static uint32_t g_max_w[4];
static uint32_t g_df_quant_bypass_cnt = 0;
static int      g_inject_missing_once = 0;
static int      g_check_zero_prefix_only = 0;
static uint64_t g_ka_lo_chk[4], g_ka_hi_chk[4];

static uint64_t now_mono_ns(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint64_t)ts.tv_sec * 1000000000ULL + (uint64_t)ts.tv_nsec;
}

int kp_clock(uint32_t gpu, uint64_t out4[4]) {
    uint64_t m = now_mono_ns();
    if (!g_mono0_ns) g_mono0_ns = m;
    uint64_t dt_ns = m - g_mono0_ns;
    /* Exact 100 MHz (10 ns/tick) anchored to CLOCK_MONOTONIC */
    out4[0] = g_gpu_tick0[gpu] + (dt_ns / 10ULL);
    out4[1] = m;
    out4[2] = m + 1000000000ULL;
    out4[3] = 100000000ULL;
    return 0;
}

ASM_CB void prof_register_kernel(uint64_t code_va, const char *name) {
    wtrace_register_kernel(code_va, name);
}

ASM_CB uint64_t kfd_mgpu_now_ns(void) { return now_mono_ns(); }
ASM_CB void kfd_mgpu_kick_all(void) { wtrace_host_mark("doorbell"); }
ASM_CB int64_t kfd_mgpu_sync_all(void) {
    wtrace_host_begin("gpu_sync");
    struct timespec req = {0, 50000};
    nanosleep(&req, NULL);
    wtrace_host_end("gpu_sync");
    return 0;
}
ASM_CB int64_t kfd_mgpu_sync_all_ts(uint64_t *out_ns) {
    wtrace_host_begin("gpu_sync");
    struct timespec req = {0, 50000};
    nanosleep(&req, NULL);
    uint64_t t = now_mono_ns();
    for (int g = 0; g < g_n_gpus; g++) out_ns[g] = t + (uint64_t)g * 100ULL;
    wtrace_host_end("gpu_sync");
    return 0;
}

static void handle_enq(int g, void *k, void *ka, uint32_t gx, uint32_t bx, uint32_t flags) {
    assert(g >= 0 && g < 4 && gx > 0 && bx > 0);
    uintptr_t p = (uintptr_t)ka;
    assert((p & 63u) == 0);
    assert(p >= g_ka_lo_chk[g] + 64u && p < g_ka_hi_chk[g]);

    if (g_check_zero_prefix_only) {
        /* When PLASM_WTRACE=0, cb_alloc_ka MUST have zeroed p[-16..-1]! */
        assert(*(uint64_t *)(p - 16) == 0ULL);
        assert(*(uint32_t *)(p - 8) == 0u);
        assert(*(uint32_t *)(p - 4) == 0u);
        g_enq_cnt[g]++;
        return;
    }

    wtrace_on_enqueue((uint32_t)g, (uint64_t)(uintptr_t)k, (uint64_t)p,
                      gx, bx, flags, g_prof_tag, g_prof_step);

    uint64_t base = *(uint64_t *)(p - 16);
    uint32_t wpg  = *(uint32_t *)(p - 8);
    uint32_t nw   = *(uint32_t *)(p - 4);

    uint32_t exp_wpg = (bx + 31u) >> 5;
    uint32_t exp_nw  = ((gx + bx - 1u) / bx) * exp_wpg;
    g_enq_cnt[g]++;
    g_waves_sum[g] += exp_nw;
    if (exp_nw > g_max_w[g]) g_max_w[g] = exp_nw;

    if (base != 0ULL) {
        assert(wpg == exp_wpg);
        assert(nw == exp_nw);
        /* Populate synthetic 100 MHz wave stamps with realistic launch skew + tail skew! */
        uint64_t *slots = (uint64_t *)(uintptr_t)base;
        uint64_t now_t = g_gpu_tick0[g] + (now_mono_ns() - g_mono0_ns) / 10ULL + 2000ULL;
        uint64_t cur_t = (g_gpu_tick[g] > now_t) ? g_gpu_tick[g] : now_t;
        uint64_t base_dur = 250ULL + (uint64_t)(exp_nw % 200u); /* 2.5 - 4.5 us */
        uint32_t fill_nw = nw;
        if (g_inject_missing_once && g == 0 && nw >= 4u) {
            fill_nw = nw - 1u; /* leave last wave unstamped -> must be flagged invalid! */
            g_inject_missing_once = 0;
        }
        for (uint32_t w = 0; w < fill_nw; w++) {
            uint64_t lskew = (uint64_t)(w & 15u) * 3ULL;         /* 0..450 ns launch skew */
            uint64_t tskew = (uint64_t)((w * 7u) & 31u) * 2ULL;  /* 0..620 ns tail skew */
            slots[w * 2u + 0u] = cur_t + lskew;
            slots[w * 2u + 1u] = cur_t + lskew + base_dur + tskew;
        }
        g_gpu_tick[g] = cur_t + base_dur + 180ULL; /* +1.8 us gap to next kernel */
    }
}

ASM_CB void kfd_mgpu_enqueue(int g, void *k, void *ka, uint32_t gx, uint32_t bx, uint32_t lds) {
    (void)lds; handle_enq(g, k, ka, gx, bx, 1u);
}
ASM_CB void kfd_mgpu_enqueue_sys(int g, void *k, void *ka, uint32_t gx, uint32_t bx, uint32_t lds) {
    (void)lds; handle_enq(g, k, ka, gx, bx, 1u);
}
ASM_CB void kfd_mgpu_enqueue_nobar(int g, void *k, void *ka, uint32_t gx, uint32_t bx, uint32_t lds) {
    (void)lds; handle_enq(g, k, ka, gx, bx, 0u);
}
ASM_CB void kfd_mgpu_enqueue_agent_norel(int g, void *k, void *ka, uint32_t gx, uint32_t bx, uint32_t lds) {
    (void)lds; handle_enq(g, k, ka, gx, bx, 1u);
}
ASM_CB void kfd_mgpu_enqueue_nobar_norel(int g, void *k, void *ka, uint32_t gx, uint32_t bx, uint32_t lds) {
    (void)lds; handle_enq(g, k, ka, gx, bx, 0u);
}
ASM_CB void kfd_mgpu_enqueue_csbar(int g, void *k, void *ka, uint32_t gx, uint32_t bx, uint32_t lds) {
    (void)lds; handle_enq(g, k, ka, gx, bx, 1u);
}
ASM_CB void kfd_mgpu_enqueue_norel(int g, void *k, void *ka, uint32_t gx, uint32_t bx, uint32_t lds) {
    (void)lds; handle_enq(g, k, ka, gx, bx, 1u);
}

static int g_expect_code_alloc = 0;

static void check_vram_flags(uint32_t fl, int is_code) {
    if ((fl & KFD_MEM_WRITABLE) == 0u) {
        fprintf(stderr, "VRAM_FLAG_ERROR: missing KFD_MEM_WRITABLE (0x80000000) in flags=0x%08x\n", fl);
        exit(77);
    }
    if (is_code) {
        if ((fl & KFD_MEM_EXECUTABLE) == 0u || fl != KFD_ALLOC_VRAM_EXEC) {
            fprintf(stderr, "VRAM_FLAG_ERROR: code alloc requires KFD_ALLOC_VRAM_EXEC (0x%08x), got 0x%08x\n",
                    KFD_ALLOC_VRAM_EXEC, fl);
            exit(78);
        }
    } else {
        if (fl != KFD_ALLOC_VRAM_PUBLIC) {
            fprintf(stderr, "VRAM_FLAG_ERROR: data alloc requires KFD_ALLOC_VRAM_PUBLIC (0x%08x), got 0x%08x\n",
                    KFD_ALLOC_VRAM_PUBLIC, fl);
            exit(79);
        }
    }
}

ASM_CB void *kfd_mgpu_alloc_vram(int g, uint64_t sz, uint32_t fl) {
    (void)g;
    check_vram_flags(fl, g_expect_code_alloc);
    void *p = NULL;
    assert(posix_memalign(&p, 4096, (size_t)sz) == 0);
    memset(p, 0, (size_t)sz);
    return p;
}
void *kfd_mgpu_alloc_vram_p2p(int g, uint64_t sz, uint32_t fl) { return kfd_mgpu_alloc_vram(g, sz, fl); }
void *kfd_mgpu_alloc_shared(uint64_t sz) { return kfd_mgpu_alloc_vram(0, sz, 0); }
void *kfd_mgpu_alloc_p2p(int g, uint64_t sz) { return kfd_mgpu_alloc_vram(g, sz, 0); }
void muse_print_str(const char *s) { fputs(s, stderr); }
void muse_print_dec(uint64_t v) { fprintf(stderr, "%llu", (unsigned long long)v); }
void muse_print_hex64(uint64_t v) { fprintf(stderr, "%llx", (unsigned long long)v); }
void *st_get_layer(int g, int l) { (void)g; (void)l; static uint64_t d[64]; return d; }

static uint64_t dummy_layer[32];
void *df_st_get_layer(int g, int l) { (void)g; (void)l; return dummy_layer; }
void *df_get_l_fp8(int g, int l, int idx) { return (void *)(0x500000ULL + (uint64_t)((g*5+l)*8+idx)*0x1000ULL); }
void *df_get_l_sc(int g, int l, int idx)  { return (void *)(0x600000ULL + (uint64_t)((g*5+l)*8+idx)*0x100ULL); }
void *df_get_fc_fp8(int g) { (void)g; return (void *)0x700000ULL; }
void *df_get_fc_sc(int g)  { (void)g; return (void *)0x710000ULL; }
void *df_get_lm_fp8(int g) { (void)g; return (void *)0x720000ULL; }
void *df_get_lm_sc(int g)  { (void)g; return (void *)0x730000ULL; }
void *df_get_fp8_quant_kern(int g) { (void)g; g_df_quant_bypass_cnt++; return (void *)0x740000ULL; }
void *df_get_fp8_gemm_kern(int g)  { (void)g; return (void *)0x750000ULL; }
void *df_get_taps_ctx(int g) { (void)g; return (void *)0x760000ULL; }
void cb_meta_publish(void) {}
void *cb_meta_ptr(int g, uint32_t off) { (void)g; return (uint8_t *)cb_shared_meta + off; }
void cb_meta_init(void) {}
void cb_m8_init(void) {}

static void setup_cb_ws(uint8_t ka_slab[4][512 * 1024]) {
    static uint8_t sm_buf[512 * 1024];
    static float am_vals[8 * 2048];
    static uint32_t am_ids[8 * 2048];
    cb_inited = 1;
    cb_4wg_enabled = 1;
    cb_shared_meta = sm_buf;
    cb_argmax_vals = am_vals;
    cb_argmax_ids = am_ids;
    for (int g = 0; g < 4; g++) {
        uint64_t *ws = (uint64_t *)(cb_ws + g * 0x150);
        for (int f = 0; f < 42; f++)
            ws[f] = 0x10000000ULL + (uint64_t)g * 0x1000000ULL + (uint64_t)f * 0x10000ULL;
        ws[0x128 / 8] = (uint64_t)(uintptr_t)ka_slab[g];
        ws[0x130 / 8] = 0;
        g_ka_lo_chk[g] = (uint64_t)(uintptr_t)ka_slab[g];
        g_ka_hi_chk[g] = g_ka_lo_chk[g] + 512u * 1024u;
        wtrace_register_ka_range((uint32_t)g, g_ka_lo_chk[g], g_ka_hi_chk[g]);
        cb_df_kv_base[g] = 0x20000000ULL + (uint64_t)g * 0x10000000ULL;
        cb_p2p_a[g] = 0x30000000ULL + (uint64_t)g * 0x1000000ULL;
        cb_lamp_rs[g] = 0x40000000ULL + (uint64_t)g * 0x1000000ULL;
    }
}

int main(int argc, char **argv) {
    signal(SIGSEGV, segv_handler);
    setbuf(stderr, NULL);
    const char *mode = (argc > 1) ? argv[1] : "main";
    static uint8_t ka_slab[4][512 * 1024] __attribute__((aligned(64)));

    if (strcmp(mode, "badflags_data") == 0) {
        /* Negative test: old 0x26000001u (missing WRITABLE) MUST fail with exit 77! */
        check_vram_flags(0x26000001u, 0);
        return 0;
    }
    if (strcmp(mode, "badflags_code") == 0) {
        /* Negative test: 0xB0000001u (missing EXECUTABLE) for code MUST fail with exit 78! */
        check_vram_flags(0xB0000001u, 1);
        return 0;
    }
    if (strcmp(mode, "kprof") == 0) {
        /* Negative test: PLASM_KPROF=1 MUST be rejected by wtrace_init with rc=-22! */
        int krc = wtrace_init(4);
        assert(krc == -22 && g_wtrace_on == 0);
        printf("WTRACE_KPROF_REFUSE PASS: rc=%d g_wtrace_on=%u\n", krc, g_wtrace_on);
        return 0;
    }

    /* Must be run with cwd = arch/gfx1250/engines/muse_spark */
    g_expect_code_alloc = 0; /* arena alloc must be KFD_ALLOC_VRAM_PUBLIC = 0xB0000001 */
    int rc = wtrace_init(4);
    if (strcmp(mode, "off") == 0) {
        assert(rc == 0 && g_wtrace_on == 0);
        setup_cb_ws(ka_slab);
        g_expect_code_alloc = 1; /* kernel image alloc must be KFD_ALLOC_VRAM_EXEC = 0xF0000001 */
        for (int k = 0; k < (int)CK_COUNT; k++) assert(cb_load_kern_one(k) == 0);
        g_expect_code_alloc = 0;
        g_check_zero_prefix_only = 1;
        uint32_t cur_toks[4] = {1000, 1097, 1194, 1291};
        uint64_t req_slots[4] = {0x000, 0x101, 0x202, 0x303};
        uint64_t req_bpos[4]  = {2048, 2048, 2048, 2048};
        uint32_t out_ids[32];
        CbDfArgs dargs = { NULL, NULL, cur_toks, req_slots, req_bpos, out_ids, 0, 1 };
        assert(muse_cb_dflash2_step(&dargs) == 0);
        assert(g_df_quant_bypass_cnt == 0);
        assert(g_enq_cnt[0] >= 80);
        printf("WTRACE_OFF PASS: g_wtrace_on=0 dispatches/gpu=%u all p[-16..-1]==0 bypass=0\n",
               g_enq_cnt[0]);
        return 0;
    }

    assert(rc == 1 && g_wtrace_on == 1);
    setup_cb_ws(ka_slab);

    /* 1. Verify ALL 94 TP4 CK kernels load strictly from serving/build/trace/ (plus remap!) */
    g_expect_code_alloc = 1;
    g_ep_remap_host[0] = 0;
    for (int k = 0; k < (int)CK_COUNT; k++) {
        int lrc = cb_load_kern_one(k);
        if (lrc != 0) {
            fprintf(stderr, "FAIL: cb_load_kern_one(%d) failed!\n", k);
            return 1;
        }
        assert(cb_kern_va[k] != 0ULL);
    }
    /* Also verify router remap entry loads from serving/build/trace/ */
    g_ep_remap_host[0] = 1;
    assert(cb_load_kern_one(87) == 0);
    g_ep_remap_host[0] = 0;
    g_expect_code_alloc = 0;
    printf("WTRACE_LOAD PASS: all %u TP4 kernels + router remap loaded strictly from serving/build/trace/ (EXEC=0x%08x)\n",
           CK_COUNT, KFD_ALLOC_VRAM_EXEC);

    if (strcmp(mode, "cases") == 0) {
        /* Test 2 named step-bench cases with warmup=2 + iters=8 -> must capture 8 + 8 = 16 steps! */
        uint32_t cur_toks[4] = {1000, 1097, 1194, 1291};
        uint64_t req_slots[4] = {0x000, 0x101, 0x202, 0x303};
        uint64_t req_bpos[4]  = {2048, 2048, 2048, 2048};
        uint32_t out_ids[32];
        CbDfArgs dargs = { NULL, NULL, cur_toks, req_slots, req_bpos, out_ids, 0, 1 };
        for (int c = 0; c < 2; c++) {
            g_wtrace_paused = 1u;
            for (int w = 0; w < 2; w++) {
                g_prof_step++;
                assert(muse_cb_dflash2_step(&dargs) == 0);
            }
            g_prof_step = 0u;
            wtrace_begin_case(8u);
            for (int it = 0; it < 8; it++) {
                wtrace_step_boundary();
                g_prof_step++;
                assert(muse_cb_dflash2_step(&dargs) == 0);
            }
            assert(wtrace_end_case(8u) == 0);
        }
        struct timespec s5 = {0, 5000000};
        nanosleep(&s5, NULL);
        wtrace_fini();
        printf("WTRACE_CASES PASS: 2 cases x (warmup=2 + iters=8) = 16 complete steps captured\n");
        return 0;
    }

    if (strcmp(mode, "exhaust") == 0) {
        /* Test arena exhaustion latch with 1 MiB arena (65,536 wave slots/GPU) */
        g_prof_step = 1;
        g_prof_tag = (8u << 8) | 0xFFu;
        uint32_t n_stamped = 0, n_zero = 0;
        for (int i = 0; i < 60; i++) {
            uint8_t *p = ka_slab[0] + 64 + (size_t)(i % 64) * 256;
            *(uint64_t *)(p - 16) = 0xDEADBEEFULL; /* poison to verify wtrace zeroes it on skip! */
            wtrace_on_enqueue(0, cb_kern_va[96], (uint64_t)(uintptr_t)p, 2048 * 32, 32, 1, g_prof_tag, g_prof_step);
            if (*(uint64_t *)(p - 16) != 0ULL) n_stamped++;
            else n_zero++;
        }
        /* 65536 / 2048 = 32 stamped, 28 zeroed (1 OOM + 27 exhausted)! */
        assert(n_stamped == 32 && n_zero == 28);
        /* Verify GPU 1 is ALSO latched exhausted after GPU 0 exhausted! */
        uint8_t *p1 = ka_slab[1] + 64;
        *(uint64_t *)(p1 - 16) = 0xCAFEBABEULL;
        wtrace_on_enqueue(1, cb_kern_va[96], (uint64_t)(uintptr_t)p1, 64 * 32, 32, 1, g_prof_tag, g_prof_step);
        assert(*(uint64_t *)(p1 - 16) == 0ULL);
        wtrace_fini();
        printf("WTRACE_EXHAUST PASS: stamped=%u zeroed=%u global_latch_gpu1=OK\n", n_stamped, n_zero);
        return 0;
    }

    /* Main end-to-end test: 3 steps of real draft (c=1,2,4) + oversize + missing_waves + host ranges */
    uint32_t cur_toks[4] = {1000, 1097, 1194, 1291};
    uint64_t req_slots[4] = {0x000, 0x101, 0x202, 0x303};
    uint64_t req_bpos[4]  = {2048, 2048, 2048, 2048};
    uint32_t out_ids[32];
    uint32_t cs[3] = {1u, 2u, 4u};

    for (int si = 0; si < 3; si++) {
        g_prof_step = (uint32_t)(si + 1);
        g_prof_tag = (10u << 8) | 0xFFu;
        memset(g_enq_cnt, 0, sizeof(g_enq_cnt));
        memset(g_waves_sum, 0, sizeof(g_waves_sum));
        memset(g_max_w, 0, sizeof(g_max_w));
        /* Sync synthetic GPU clock ahead of current enqueue time so causality holds */
        uint64_t now_tick = (now_mono_ns() - g_mono0_ns) / 10ULL + 5000ULL;
        for (int g = 0; g < 4; g++) {
            uint64_t t = g_gpu_tick0[g] + now_tick + (uint64_t)g * 10ULL;
            if (t > g_gpu_tick[g]) g_gpu_tick[g] = t;
        }

        if (si == 2) g_inject_missing_once = 1; /* inject 1 missing_waves on step 3 */

        wtrace_host_begin("kps_http");
        struct timespec req = {0, 30000};
        nanosleep(&req, NULL);
        wtrace_host_end("kps_http");

        wtrace_host_begin("kps_sched");
        nanosleep(&req, NULL);
        wtrace_host_end("kps_sched");

        wtrace_host_begin("kps_draft");
        CbDfArgs dargs = { NULL, NULL, cur_toks, req_slots, req_bpos, out_ids, 0, cs[si] };
        assert(muse_cb_dflash2_step(&dargs) == 0);
        wtrace_host_end("kps_draft");

        /* Also inject 1 oversize launch (>16384 waves) on step 2 to verify dropped_large + p-16==0 */
        if (si == 1) {
            uint8_t *p = ka_slab[0] + 64;
            *(uint64_t *)(p - 16) = 0xDEADBEEFULL;
            wtrace_on_enqueue(0, cb_kern_va[96], (uint64_t)(uintptr_t)p, 20000u * 32u, 32u, 1u, g_prof_tag, g_prof_step);
            assert(*(uint64_t *)(p - 16) == 0ULL);
        }

        printf("DF_WTRACE_STEP step=%u c=%u ring=2048 disps/gpu=%u waves/gpu=%llu max_waves=%u bytes/gpu/step=%llu\n",
               g_prof_step, cs[si], g_enq_cnt[0],
               (unsigned long long)g_waves_sum[0], g_max_w[0],
               (unsigned long long)(g_waves_sum[0] * 16ULL));
        assert(g_df_quant_bypass_cnt == 0);
    }

    /* Sleep 5 ms so K_CALIB #1 -> #2 span is crisp for clock linfit */
    struct timespec s5 = {0, 5000000};
    nanosleep(&s5, NULL);
    wtrace_fini();
    printf("WTRACE_MAIN PASS: bypass=%u\n", g_df_quant_bypass_cnt);
    return 0;
}
