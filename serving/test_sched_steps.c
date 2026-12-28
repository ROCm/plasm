/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * Native CPU unit test for v6g scheduler short-first + aging (DSV41_SCHED_SHORT_FIRST).
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define CHECK(c, ...) do { if (!(c)) { fprintf(stderr, "FAIL %s:%d: ", __FILE__, __LINE__); fprintf(stderr, __VA_ARGS__); fputc('\n', stderr); return 1; } } while (0)

#define MAX_REQS 64
#define MAX_PAGES_REQ 512
#define POOL_PAGES 4096

typedef struct {
    uint64_t req_id;
    uint32_t state, slot_idx, prompt_len, prefill_done, seq_len, max_new_toks, gen_toks, draft_b;
    uint32_t radix_tail_node, radix_hit_pages, n_pages_alloc, pending_toks, last_tok_start, flags;
    uint64_t tok_buf_ptr, admit_step;
    uint32_t draft_toks[8];
    uint32_t committed_pages;
    uint32_t sf_misses, rx_tail, rx_epoch;
#ifdef SCHED_REQ_FRONTIER   /* scheduler.asm built with -DSCHED_REQ_FRONTIER (the DSv4.1 server) */
    uint32_t frontier, growth[31];
#endif
} SchedReq;
#ifdef SCHED_REQ_FRONTIER
_Static_assert(sizeof(SchedReq) == 256, "SchedReq size");
#else
_Static_assert(sizeof(SchedReq) == 128, "SchedReq size");
#endif

typedef struct {
    uint32_t M_total, M_pad16, n_decode_reqs, n_prefill_reqs, n_decode_toks, n_prefill_toks;
    uint32_t n_lmhead_toks, n_attn_tiles, preempted_count, _pad0;
    uint64_t tok_meta_ptr, attn_tiles_ptr, q_offsets_ptr, seq_lens_ptr;
    uint32_t req_slots[512], req_tok_start[512], req_tok_count[512];
} SchedBatch;

extern void     kv_pool_init(void *pool, uint32_t cap, void *arena);
extern int      radix_init(void *tree, uint32_t max_nodes, uint32_t hash_cap, void *arena, void *full_pool, void *swa_pool);
extern int      sched_init(void *s, void *cfg);
extern int      sched_submit_req(void *s, uint64_t req_id, const uint32_t *tok_buf, uint32_t prompt_len, uint32_t max_new_toks, uint32_t draft_b);
extern uint32_t sched_build_batch(void *s, void *batch);
extern int      sched_step_complete(void *s, uint32_t slot_idx, uint32_t accepted_len, uint32_t is_eos);
extern void     sched_reap_finished(void *s, uint32_t slot_idx);
extern uint32_t radix_match_walk(void *tree, const uint32_t *tokens, uint32_t n_pages, uint32_t *out_nodes);

extern uint32_t sched_max_run, sched_batch_prefill, sched_pd_interval, sched_pd_burst, sched_pd_wait, sched_pd_run;
extern uint32_t sched_decode_cap, sched_mixed_budget, sched_short_first, sched_short_age, sched_fast_radix;

static uint8_t g_sched[256], g_full_pool[128], g_swa_pool[128], g_tree[128];
static uint8_t g_full_arena[POOL_PAGES * 16], g_swa_arena[POOL_PAGES * 16], g_tree_arena[8192 * 200];
static SchedReq g_reqs[MAX_REQS];
static uint32_t g_bt_full[MAX_REQS * MAX_PAGES_REQ], g_bt_swa[MAX_REQS * MAX_PAGES_REQ];
static uint64_t g_meta[4096 * 4], g_tiles[4096], g_qoff[1024], g_seqlens[1024];
static SchedBatch g_batch;

static void reset_sched(uint32_t budget) {
    memset(g_sched, 0, sizeof g_sched);
    memset(g_full_pool, 0, sizeof g_full_pool);
    memset(g_swa_pool, 0, sizeof g_swa_pool);
    memset(g_tree, 0, sizeof g_tree);
    memset(g_full_arena, 0, sizeof g_full_arena);
    memset(g_swa_arena, 0, sizeof g_swa_arena);
    memset(g_tree_arena, 0, sizeof g_tree_arena);
    memset(g_reqs, 0xff, sizeof g_reqs);   /* sched_init must clear the whole request, in both layouts */
    memset(&g_batch, 0, sizeof g_batch);
    kv_pool_init(g_full_pool, POOL_PAGES, g_full_arena);
    kv_pool_init(g_swa_pool, POOL_PAGES, g_swa_arena);
    radix_init(g_tree, 4096, 8192, g_tree_arena, g_full_pool, g_swa_pool);
    uint64_t cfg[8] = {
        (uint64_t)(uintptr_t)g_reqs, (uint64_t)(uintptr_t)g_bt_full, (uint64_t)(uintptr_t)g_bt_swa,
        (uint64_t)(uintptr_t)g_full_pool, (uint64_t)(uintptr_t)g_swa_pool, (uint64_t)(uintptr_t)g_tree,
        ((uint64_t)MAX_PAGES_REQ << 32) | MAX_REQS, ((uint64_t)6 << 32) | budget,
    };
    sched_fast_radix = 1;
    sched_max_run = 0; sched_batch_prefill = 0; sched_pd_interval = 0; sched_pd_burst = 1;
    sched_pd_wait = 0; sched_pd_run = 0; sched_decode_cap = 0; sched_mixed_budget = 0;
    sched_short_first = 0; sched_short_age = 8;
    sched_init(g_sched, cfg);
    for (uint32_t i = 0; i < MAX_REQS; ++i) for (uint32_t w = 0; w < sizeof g_reqs[0] / 4; ++w) {
        const uint32_t v = ((const uint32_t *)&g_reqs[i])[w], want = w == 3 ? i : w == 10 ? UINT32_MAX : 0;   /* slot_idx, radix_tail_node */
        if (v != want) { fprintf(stderr, "FAIL sched_init left word %u of request %u at %08x\n", w, i, v); exit(1); }
    }
    g_batch.tok_meta_ptr = (uint64_t)(uintptr_t)g_meta;
    g_batch.attn_tiles_ptr = (uint64_t)(uintptr_t)g_tiles;
    g_batch.q_offsets_ptr = (uint64_t)(uintptr_t)g_qoff;
    g_batch.seq_lens_ptr = (uint64_t)(uintptr_t)g_seqlens;
}

int main(void) {
    static uint32_t tok_long1[4096], tok_long2[4096], tok_short1[4096], tok_short2[4096], tok_short3[4096], tok_cached_short[4096];
    for (uint32_t i = 0; i < 4096; ++i) {
        tok_long1[i] = 100000u + i;
        tok_long2[i] = 200000u + i;
        tok_short1[i] = 300000u + i;
        tok_short2[i] = 400000u + i;
        tok_short3[i] = 500000u + i;
        tok_cached_short[i] = (i < 2048u) ? (600000u + i) : (700000u + i);
    }

    /* 1. Default OFF: strict FIFO admission & native pure-burst longest-first + mixed equal-shares */
    reset_sched(1024);
    sched_max_run = 2; sched_batch_prefill = 2;
    int s0 = sched_submit_req(g_sched, 1, tok_long1, 2000, 10, 6);
    int s1 = sched_submit_req(g_sched, 2, tok_long2, 2500, 10, 6);
    int s2 = sched_submit_req(g_sched, 3, tok_short1, 200, 10, 6);
    CHECK(s0 == 0 && s1 == 1 && s2 == 2, "submit failed");
    uint32_t M = sched_build_batch(g_sched, &g_batch);
    CHECK(M == 1024 && g_batch.n_prefill_reqs == 1 && g_batch.req_slots[0] == 1,
          "default OFF must admit FIFO (0,1) and pure-burst longest (1), got M=%u n=%u slot=%u",
          M, g_batch.n_prefill_reqs, g_batch.req_slots[0]);
    CHECK(g_reqs[2].state == 1, "default OFF slot 2 must remain WAITING");

    /* 2. Pure prefill burst PRESERVED with sched_short_first=1000. */
    reset_sched(1024);
    sched_max_run = 2; sched_batch_prefill = 2; sched_short_first = 1000; sched_short_age = 2;
    sched_submit_req(g_sched, 1, tok_long1, 2000, 10, 6);
    sched_submit_req(g_sched, 2, tok_short1, 200, 10, 6);
    M = sched_build_batch(g_sched, &g_batch);
    CHECK(M == 1024 && g_batch.n_prefill_reqs == 1 && g_batch.req_slots[0] == 0,
          "pure burst must be preserved under short_first, got M=%u n=%u slot=%u",
          M, g_batch.n_prefill_reqs, g_batch.req_slots[0]);

    /* 3. Pass 2 admission: short (<1000) admitted ahead of long, bypassed long ages & wins after sched_short_age. */
    reset_sched(1024);
    sched_max_run = 1; sched_batch_prefill = 0; sched_short_first = 1000; sched_short_age = 2;
    sched_submit_req(g_sched, 10, tok_long1, 2000, 1, 6);    /* slot 0: long */
    sched_submit_req(g_sched, 11, tok_short1, 200, 1, 6);    /* slot 1: short */
    sched_submit_req(g_sched, 12, tok_short2, 200, 1, 6);    /* slot 2: short */
    sched_submit_req(g_sched, 13, tok_short3, 200, 1, 6);    /* slot 3: short */
    /* Step 1: slot 1 (short) admitted ahead of slot 0 (long); slot 0 sf_misses -> 1 */
    M = sched_build_batch(g_sched, &g_batch);
    CHECK(M == 200 && g_batch.req_slots[0] == 1 && g_reqs[0].sf_misses == 1,
          "pass2 step1: M=%u slot=%u misses=%u", M, g_batch.req_slots[0], g_reqs[0].sf_misses);
    CHECK(sched_step_complete(g_sched, 1, 200, 1) == 4, "complete slot 1");
    sched_reap_finished(g_sched, 1);
    /* Step 2: slot 2 (short) admitted ahead of slot 0 (long); slot 0 sf_misses -> 2 (== age.) */
    M = sched_build_batch(g_sched, &g_batch);
    CHECK(M == 200 && g_batch.req_slots[0] == 2 && g_reqs[0].sf_misses == 2,
          "pass2 step2: M=%u slot=%u misses=%u", M, g_batch.req_slots[0], g_reqs[0].sf_misses);
    CHECK(sched_step_complete(g_sched, 2, 200, 1) == 4, "complete slot 2");
    sched_reap_finished(g_sched, 2);
    /* Step 3: slot 0 is OVERDUE (misses 2 >= age 2) -> must beat slot 3 (short). */
    M = sched_build_batch(g_sched, &g_batch);
    CHECK(M == 1024 && g_batch.req_slots[0] == 0 && g_reqs[0].sf_misses == 0,
          "pass2 overdue promotion failed: M=%u slot=%u misses=%u", M, g_batch.req_slots[0], g_reqs[0].sf_misses);

    /* 4. Live radix read-only walk: 2200-tok prompt with 2048 cached prefix -> est_new=152 < 1000 -> classified SHORT. */
    reset_sched(2048);
    sched_max_run = 1; sched_batch_prefill = 0; sched_short_first = 1000; sched_short_age = 4;
    /* Warm radix with 2048 prefix tokens (600000..602047) */
    sched_submit_req(g_sched, 1, tok_cached_short, 2048, 1, 6);
    M = sched_build_batch(g_sched, &g_batch);
    CHECK(M == 2048, "warm radix build");
    CHECK(sched_step_complete(g_sched, 0, 2048, 1) == 4, "warm radix complete");
    sched_reap_finished(g_sched, 0);
    /* Verify read-only radix_match_walk with NULL out_nodes */
    CHECK(radix_match_walk(g_tree, tok_cached_short, 128, NULL) == 128, "radix_match_walk NULL out_nodes failed");
    /* Now submit a 2000-tok cold long (req 2) and a 2200-tok warm prompt (req 3, only 152 new toks.) */
    int sl = sched_submit_req(g_sched, 2, tok_long1, 2000, 1, 6);
    int sw = sched_submit_req(g_sched, 3, tok_cached_short, 2200, 1, 6);
    M = sched_build_batch(g_sched, &g_batch);
    CHECK(g_batch.n_prefill_reqs == 1 && g_batch.req_slots[0] == (uint32_t)sw && M == 152,
          "radix-aware short classification failed: slot=%u want=%d M=%u", g_batch.req_slots[0], sw, M);
    (void)sl;

    /* 5. Pass 3 mixed scan order + aging (with pd_interval suppression NOT aging.) */
    reset_sched(1024);
    sched_max_run = 64; sched_batch_prefill = 2; sched_mixed_budget = 256; sched_pd_interval = 2; sched_pd_burst = 1;
    sched_short_first = 1000; sched_short_age = 2;
    /* Slot 0: decoder (prefill 16 -> decode) */
    sched_submit_req(g_sched, 1, tok_short1, 16, 20, 6);
    M = sched_build_batch(g_sched, &g_batch);
    CHECK(M == 16 && sched_step_complete(g_sched, 0, 16, 0) == 3, "slot 0 -> DECODING");
    /* Slot 1: long (3000), Slot 2: short (200) */
    sched_submit_req(g_sched, 2, tok_long1, 3000, 10, 6);
    sched_submit_req(g_sched, 3, tok_short2, 200, 10, 6);
    /* Step 1 (prefill allowed): short slot 2 must be scanned before long slot 1, equal-shares still divides 250. */
    M = sched_build_batch(g_sched, &g_batch);
    CHECK(g_batch.n_decode_reqs == 1 && g_batch.n_prefill_reqs == 2, "mixed n_dec=%u n_pref=%u", g_batch.n_decode_reqs, g_batch.n_prefill_reqs);
    CHECK(g_batch.req_slots[1] == 2 && g_batch.req_slots[2] == 1, "mixed scan must visit short (2) before long (1), got %u,%u", g_batch.req_slots[1], g_batch.req_slots[2]);
    CHECK(g_batch.req_tok_count[1] == 125 && g_batch.req_tok_count[2] == 125, "equal shares preserved: got %u,%u", g_batch.req_tok_count[1], g_batch.req_tok_count[2]);
    sched_step_complete(g_sched, 0, 3, 0);
    sched_step_complete(g_sched, 2, 125, 0);
    sched_step_complete(g_sched, 1, 125, 0);
    /* Next step is pd_wait suppressed: decode only, must NOT age slot 1/2. */
    M = sched_build_batch(g_sched, &g_batch);
    CHECK(g_batch.n_decode_reqs == 1 && g_batch.n_prefill_reqs == 0 && g_reqs[1].sf_misses == 0 && g_reqs[2].sf_misses == 0,
          "pd_wait suppressed step must not age sf_misses");

    printf("SCHED_STEPS_OK (default-OFF parity, pure-burst preserved, pass2 radix-aware short+aging, pass3 short-first equal-shares+pd_wait no-age PASS)\n");
    return 0;
}
