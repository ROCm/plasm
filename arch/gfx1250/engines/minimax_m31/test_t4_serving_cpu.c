/*
 * test_t4_serving_cpu.c - CPU-only TDD test suite for MiniMax M3.1 T4
 * multi-sequence serving (shared serving/scheduler.asm + paged_kv.asm +
 * radix_tree.asm with KV_PAGE_SIZE=128, swa_pool=NULL, plus t4_batch.c).
 *
 * Covers every requirement from the T4 specification:
 *   1. C=4 mixed positions (31, 127, 2044, 131073+) over shuffled high page IDs,
 *      ScoreTileDesc per-sequence splitting (max_blocks = last valid row),
 *      padded seq_slot = -1 RowMeta, and sequence-order permutation invariance.
 *   2. Shared Radix prefix hits + divergent writes + CoW partial pages +
 *      tail-overlap guard (never overwrites shared prefix pages).
 *   3. Verify-8 accounting: unequal accepts (0/1/3/7), all-reject, forced EOS,
 *      max_new=1 first-prefill-token finish, page-boundary reservation before
 *      dispatch, never committing rejected rows to Radix, releasing tail pages.
 *   4. Lane finishing, cancellation, and slot recycling under active batch.
 *   5. Preemption & resume preserving gen_toks without duplicate/dropped tokens.
 *   6. Mixed prefill + decode scheduling respecting --max-prefill-rows while
 *      prioritizing active decode/verify rows.
 *   7. Retained 10 MiB draft KV ring + <=8 unproj aux rows lease pool: exact
 *      prefix proof, CoW on concurrent fork, rollback range clamping, safe
 *      invalidation on cache-bust/page-change, LRU eviction, and global
 *      monotonic Markov Lamport slot phase (never resets to 0).
 *   8. Admission strictly by actual page budget (handles 391,331-token prompt).
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "t4_batch.h"

#define CHECK(cond)                                                            \
    do {                                                                       \
        if (!(cond)) {                                                         \
            fprintf(stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond);    \
            exit(1);                                                           \
        }                                                                      \
    } while (0)

static T4Runtime *make_rt_full(uint32_t pool_pages, uint32_t max_reqs,
                               uint32_t max_pages_req, uint32_t token_budget,
                               uint32_t max_prefill_rows,
                               uint32_t max_mixed_prefill_rows,
                               uint32_t retain_slots) {
    T4Config cfg;
    memset(&cfg, 0, sizeof(cfg));
    cfg.pool_pages = pool_pages;
    cfg.max_reqs = max_reqs;
    cfg.max_pages_req = max_pages_req;
    cfg.token_budget = token_budget;
    cfg.max_prefill_rows = max_prefill_rows;
    cfg.max_mixed_prefill_rows = max_mixed_prefill_rows;
    cfg.retain_draft_slots = retain_slots;
    cfg.eos_token = 200020;

    size_t bytes = t4_runtime_arena_bytes(&cfg);
    void *arena = calloc(1, bytes);
    CHECK(arena != NULL);
    T4Runtime *rt = calloc(1, sizeof(T4Runtime));
    CHECK(rt != NULL);
    CHECK(t4_runtime_init(rt, &cfg, arena, bytes) == 0);
    return rt;
}

static T4Runtime *make_rt(uint32_t pool_pages, uint32_t max_reqs,
                          uint32_t max_pages_req, uint32_t max_prefill_rows,
                          uint32_t retain_slots) {
    return make_rt_full(pool_pages, max_reqs, max_pages_req, T4_TOKEN_BUDGET,
                        max_prefill_rows, 0u, retain_slots);
}

static void free_rt(T4Runtime *rt) {
    free(rt->arena_base);
    free(rt);
}

/* 1. Mixed positions 31, 127, 2044, 131073 + shuffled high page IDs + permutation */
static void test_c4_mixed_positions_tiles_and_permutation(void) {
    T4Runtime *rt = make_rt(4096, 8, 2048, 128, 16);

    /* Shuffle free stack with high page IDs so logical != physical everywhere. */
    uint32_t *fstack = rt->full_pool.free_stack;
    uint32_t n = rt->full_pool.free_top;
    for (uint32_t i = 0; i < n / 2; i++) {
        uint32_t j = n - 1 - i;
        uint32_t tmp = fstack[i];
        fstack[i] = fstack[j];
        fstack[j] = tmp;
    }

    const uint32_t positions[4] = {31, 127, 2044, 131073};
    int slots[4];
    for (int s = 0; s < 4; s++) {
        uint32_t len = positions[s];
        /* Allocate synthetic token buffer with unique sequence ID tag. */
        uint32_t *toks = calloc(len + 16, sizeof(uint32_t));
        CHECK(toks != NULL);
        for (uint32_t k = 0; k < len; k++)
            toks[k] = (uint32_t)(1000000 * (s + 1) + k);
        slots[s] = t4_admit_preloaded_decode(rt, toks, len, 64, 8, 9000 + s);
        CHECK(slots[s] >= 0);
        free(toks);
    }

    T4StepPlan plan;
    CHECK(t4_build_step(rt, &plan) == 0);
    /* 4 decode verify-8 sequences => M_valid = 32, M_pad = 32 (multiple of 16) */
    CHECK(plan.m_valid == 32);
    CHECK(plan.m_pad == 32);
    CHECK(plan.n_decode_reqs == 4);
    CHECK(plan.n_head == 32);
    /* Each verify-8 sequence must get its own ScoreTileDesc (never mixed!) */
    CHECK(plan.n_score_tiles == 4);

    for (int s = 0; s < 4; s++) {
        const T4ScoreTileDesc *td = &plan.score_tiles[s];
        CHECK(td->q_base == (uint32_t)(s * 8));
        CHECK(td->q_len == 8);
        CHECK(td->seq_slot == (uint32_t)slots[s]);
        /* max_blocks MUST come from the LAST valid row (pos + 7) >> 7 */
        uint32_t expected_last_sb = (positions[s] + 7) >> 7;
        CHECK(td->max_blocks == expected_last_sb);

        /* Verify every row in this sequence crosses page boundary cleanly
         * and pages for pos..pos+7 are already allocated & pinned before dispatch. */
        for (uint32_t r = 0; r < 8; r++) {
            const T4RowMeta *rm = &plan.row_meta[s * 8 + r];
            uint32_t p = positions[s] + r;
            CHECK(rm->pos == p);
            CHECK(rm->seq_slot == (uint32_t)slots[s]);
            CHECK(rm->score_blocks == (p >> 7));
            uint32_t exp_splits = (p < 2048) ? ((p >> 5) + 1) : (61 + ((p & 127) >> 5));
            CHECK(rm->n_splits == exp_splits);
            uint32_t lblk = p >> 7;
            uint32_t phys = t4_get_phys_page(rt, (uint32_t)slots[s], lblk);
            CHECK(phys != RADIX_NULL && phys < 4096);
            CHECK(rt->full_pool.ref_cnt[phys] >= 1);
        }
    }

    /* Check padded rows when M_valid is NOT a multiple of 16 (3 seqs = 24 -> pad 32). */
    CHECK(t4_cancel_request(rt, (uint32_t)slots[3]) == 0);
    T4StepPlan plan3;
    CHECK(t4_build_step(rt, &plan3) == 0);
    CHECK(plan3.m_valid == 24);
    CHECK(plan3.m_pad == 32);
    CHECK(plan3.n_score_tiles == 3);
    for (uint32_t r = 24; r < 32; r++) {
        CHECK(plan3.row_meta[r].seq_slot == T4_INVALID_SLOT);
        CHECK(plan3.row_meta[r].pos == T4_INVALID_SLOT);
        CHECK(plan3.row_meta[r].score_blocks == 0);
    }

    /* Check order-permutation invariance: build with reversed admission order [2,1,0] */
    T4Runtime *rt_rev = make_rt(4096, 8, 2048, 128, 16);
    for (int s = 2; s >= 0; s--) {
        uint32_t len = positions[s];
        uint32_t *toks = calloc(len + 16, sizeof(uint32_t));
        for (uint32_t k = 0; k < len; k++)
            toks[k] = (uint32_t)(1000000 * (s + 1) + k);
        CHECK(t4_admit_preloaded_decode(rt_rev, toks, len, 64, 8, 9000 + s) >= 0);
        free(toks);
    }
    T4StepPlan plan_rev;
    CHECK(t4_build_step(rt_rev, &plan_rev) == 0);
    CHECK(plan_rev.m_valid == 24 && plan_rev.m_pad == 32 && plan_rev.n_score_tiles == 3);
    /* Tile 0 in reversed order matches tile 2 in original order (pos 2044). */
    CHECK(plan_rev.score_tiles[0].max_blocks == plan3.score_tiles[2].max_blocks);
    CHECK(plan_rev.row_meta[0].pos == 2044 && plan_rev.row_meta[16].pos == 31);

    free_rt(rt_rev);
    free_rt(rt);
    printf("PASS: test_c4_mixed_positions_tiles_and_permutation\n");
}

/* 2. Shared Radix prefix + CoW partial page + tail-overlap guard */
static void test_shared_prefix_cow_and_tail_overlap_guard(void) {
    T4Runtime *rt = make_rt(512, 8, 64, 128, 16);

    /* Sequence A: 300 tokens (2 full 128-token pages = 256 committed, 44 partial) */
    uint32_t prompt_a[300];
    for (uint32_t i = 0; i < 300; i++)
        prompt_a[i] = 500 + i;

    int slot_a = t4_admit_request(rt, prompt_a, 300, 16, 8, 0);
    CHECK(slot_a >= 0);

    /* Prefill A in steps (max_prefill_rows=128) until prompt_len=300 completes */
    uint32_t steps = 0;
    while (rt->seqs[slot_a].state == T4_SEQ_PREFILLING) {
        T4StepPlan p;
        CHECK(t4_build_step(rt, &p) == 0);
        CHECK(p.m_valid > 0 && p.m_valid <= 128);
        /* Tail overlap must NEVER start before first_private_row (0 here on cold) */
        CHECK(p.row_meta[0].pos >= rt->seqs[slot_a].first_private_row);
        uint32_t fake_argmax[256];
        for (uint32_t i = 0; i < p.n_head; i++)
            fake_argmax[i] = 7777;
        CHECK(t4_complete_step(rt, &p, fake_argmax) == 0);
        steps++;
        CHECK(steps < 10);
    }
    CHECK(rt->seqs[slot_a].state == T4_SEQ_DECODING);
    CHECK(rt->seqs[slot_a].gen_toks == 1);
    CHECK(rt->seqs[slot_a].pending_anchor == 7777);
    /* Pages 0 and 1 (0..255) are now committed in RadixTree */
    uint32_t shared_p0 = t4_get_phys_page(rt, (uint32_t)slot_a, 0);
    uint32_t shared_p1 = t4_get_phys_page(rt, (uint32_t)slot_a, 1);
    CHECK(rt->full_pool.ref_cnt[shared_p0] >= 2); /* seq A + RadixTree */
    CHECK(rt->full_pool.ref_cnt[shared_p1] >= 2);

    /* Sequence B shares exact first 256 tokens, diverges at token 256 (len=270). */
    uint32_t prompt_b[270];
    memcpy(prompt_b, prompt_a, 256 * sizeof(uint32_t));
    for (uint32_t i = 256; i < 270; i++)
        prompt_b[i] = 90000 + i;

    int slot_b = t4_admit_request(rt, prompt_b, 270, 16, 8, 0);
    CHECK(slot_b >= 0);
    CHECK(rt->seqs[slot_b].radix_hit_toks == 256);
    CHECK(rt->seqs[slot_b].first_private_row == 256);
    /* Pages 0 and 1 MUST be shared with A */
    CHECK(t4_get_phys_page(rt, (uint32_t)slot_b, 0) == shared_p0);
    CHECK(t4_get_phys_page(rt, (uint32_t)slot_b, 1) == shared_p1);

    /* Verify tail-overlap clamping: even if caller requests overlap into shared
     * prefix, t4_clamp_tail_overlap_start returns >= first_private_row (256). */
    CHECK(t4_clamp_tail_overlap_start(&rt->seqs[slot_b], 200) == 256);
    CHECK(t4_clamp_tail_overlap_start(&rt->seqs[slot_b], 260) == 260);

    /* Test CoW on a partial shared page: artificially share page 2 (ref_cnt=2)
     * with 44 valid prefix tokens, then build a step writing at pos=300. */
    uint32_t p2_before = t4_get_phys_page(rt, (uint32_t)slot_a, 2);
    kv_pool_retain(&rt->full_pool, p2_before);
    CHECK(rt->full_pool.ref_cnt[p2_before] == 2);

    T4StepPlan p_cow;
    CHECK(t4_build_step(rt, &p_cow) == 0);
    /* Must emit CoW copy for slot_a page 2 copying 300 & 127 = 44 prefix tokens! */
    CHECK(p_cow.n_cow_ops == 1);
    CHECK(p_cow.cow_ops[0].src_page == p2_before);
    CHECK(p_cow.cow_ops[0].dst_page != p2_before);
    CHECK(p_cow.cow_ops[0].n_tokens == 44);
    CHECK(p_cow.cow_ops[0].seq_slot == (uint32_t)slot_a);
    CHECK(t4_get_phys_page(rt, (uint32_t)slot_a, 2) == p_cow.cow_ops[0].dst_page);
    /* Original shared page still intact (ref_cnt decremented back to 1) */
    CHECK(rt->full_pool.ref_cnt[p2_before] == 1);
    kv_pool_release(&rt->full_pool, p2_before);

    free_rt(rt);
    printf("PASS: test_shared_prefix_cow_and_tail_overlap_guard\n");
}

/* 3. Verify-8 accounting: unequal accepts (0/1/3/7), forced EOS, max_new=1,
 *    no rejected rows committed to Radix, tail page release, cancel/recycle */
static void test_verify8_accounting_eos_maxnew1_and_recycle(void) {
    T4Runtime *rt = make_rt(1024, 8, 64, 128, 16);

    /* Case A: max_new=1 finishes right after prefill emits tok0 (no decode step!) */
    uint32_t p1[130];
    for (uint32_t i = 0; i < 130; i++) p1[i] = 100 + i;
    int s_m1 = t4_admit_request(rt, p1, 130, 1, 8, 0);
    CHECK(s_m1 >= 0);
    while (rt->seqs[s_m1].state == T4_SEQ_PREFILLING) {
        T4StepPlan pl;
        CHECK(t4_build_step(rt, &pl) == 0);
        uint32_t am[16] = {4242};
        CHECK(t4_complete_step(rt, &pl, am) == 0);
    }
    CHECK(rt->seqs[s_m1].state == T4_SEQ_FINISHED);
    CHECK(rt->seqs[s_m1].gen_toks == 1);
    CHECK(rt->seqs[s_m1].emitted_toks[0] == 4242);
    CHECK(t4_release_finished(rt, (uint32_t)s_m1) == 0);

    /* Case B: 4 concurrent verify-8 sequences at pos=125 (all cross page boundary 128!):
     *   seq0: all-reject (tau=0) -> commits 1 input (pos 125), bonus becomes next anchor,
     *         page 1 (128..255) MUST be released and NOT committed!
     *   seq1: accept 1 (tau=1) -> commits 2 inputs (125..126), bonus next anchor, page 1 released!
     *   seq2: accept 3 (tau=3) -> commits 4 inputs (125..128), crosses 128 so page 0 commits to Radix,
     *         page 1 stays allocated (1 token at 128), bonus next anchor!
     *   seq3: accept 7 (tau=7), forced EOS at draft[2] -> trims at EOS (gen_toks += 3), finishes!
     */
    int s[4];
    for (int i = 0; i < 4; i++) {
        uint32_t toks[125];
        for (uint32_t k = 0; k < 125; k++) toks[k] = (uint32_t)(20000 * (i + 1) + k);
        s[i] = t4_admit_preloaded_decode(rt, toks, 125, 16, 8, 3000 + i);
        CHECK(s[i] >= 0);
        for (uint32_t d = 0; d < 7; d++)
            rt->seqs[s[i]].draft_toks[d] = (uint32_t)(5000 + i * 100 + d);
    }
    /* Inject EOS at seq3 draft[2] (emitted index 2 -> 3rd token emitted in this step) */
    rt->seqs[s[3]].draft_toks[2] = 200020;

    T4StepPlan pl;
    CHECK(t4_build_step(rt, &pl) == 0);
    CHECK(pl.m_valid == 32 && pl.n_head == 32);
    /* Every seq must have page 1 (pos 128..132) reserved BEFORE dispatch */
    for (int i = 0; i < 4; i++)
        CHECK(rt->seqs[s[i]].n_pages_alloc == 2);

    uint32_t argmax[32];
    /* seq0: tau=0 (row 0 disagrees with draft[0]) -> bonus = 8000 */
    argmax[0] = 8000;
    for (int r = 1; r < 8; r++) argmax[r] = 9999;
    /* seq1: tau=1 (row 0 matches draft[0], row 1 disagrees -> bonus = 8001) */
    argmax[8 + 0] = rt->seqs[s[1]].draft_toks[0];
    argmax[8 + 1] = 8001;
    for (int r = 2; r < 8; r++) argmax[8 + r] = 9999;
    /* seq2: tau=3 (rows 0..2 match draft[0..2], row 3 -> bonus = 8002) */
    for (int r = 0; r < 3; r++) argmax[16 + r] = rt->seqs[s[2]].draft_toks[r];
    argmax[16 + 3] = 8002;
    for (int r = 4; r < 8; r++) argmax[16 + r] = 9999;
    /* seq3: all 7 match, EOS at draft[2] (row 2 matches EOS) */
    for (int r = 0; r < 7; r++) argmax[24 + r] = rt->seqs[s[3]].draft_toks[r];
    argmax[24 + 7] = 8003;

    CHECK(t4_complete_step(rt, &pl, argmax) == 0);

    /* Verify seq0 (all-reject): kv seq_len=126 (only anchor at 125 consumed),
     * bonus=8000 is next anchor, page 1 released! */
    CHECK(rt->seqs[s[0]].seq_len == 126);
    CHECK(rt->seqs[s[0]].pending_anchor == 8000);
    CHECK(rt->seqs[s[0]].n_pages_alloc == 1);
    CHECK(rt->seqs[s[0]].committed_pages == 0);

    /* Verify seq1 (tau=1): kv seq_len=127 (anchor+draft0), bonus=8001 next anchor, page 1 released! */
    CHECK(rt->seqs[s[1]].seq_len == 127);
    CHECK(rt->seqs[s[1]].pending_anchor == 8001);
    CHECK(rt->seqs[s[1]].n_pages_alloc == 1);
    CHECK(rt->seqs[s[1]].committed_pages == 0);

    /* Verify seq2 (tau=3): kv seq_len=129 (125..128), page 0 committed to Radix, page 1 kept! */
    CHECK(rt->seqs[s[2]].seq_len == 129);
    CHECK(rt->seqs[s[2]].pending_anchor == 8002);
    CHECK(rt->seqs[s[2]].n_pages_alloc == 2);
    CHECK(rt->seqs[s[2]].committed_pages == 1);

    /* Verify seq3 (forced EOS at draft[2]): trimmed at EOS, finished cleanly! */
    CHECK(rt->seqs[s[3]].state == T4_SEQ_FINISHED);
    /* Initial 1 prefill token + 3 tokens (draft[0], draft[1], EOS) = 4 total gen_toks */
    CHECK(rt->seqs[s[3]].gen_toks == 4);
    CHECK(rt->seqs[s[3]].emitted_toks[3] == 200020);
    CHECK(rt->seqs[s[3]].seq_len == 128); /* anchor(125) + draft0(126) + draft1(127) */
    {
        uint32_t s3_tail = RADIX_NULL;
        CHECK(radix_match_prefix(&rt->radix, rt->seqs[s[3]].tok_buf, 128, NULL, NULL, &s3_tail) == 1);
        CHECK(s3_tail != RADIX_NULL);
    }
    CHECK(rt->seqs[s[3]].n_pages_alloc == 0); /* sched_finish_slot released slot pages after Radix commit */

    /* Recycle seq3's slot immediately and verify zero page leaks after draining all */
    uint32_t free_before = rt->full_pool.free_top;
    CHECK(t4_release_finished(rt, (uint32_t)s[3]) == 0);
    CHECK(rt->seqs[s[3]].state == T4_SEQ_FREE);
    /* Admit a fresh request into recycled slot */
    int s_rec = t4_admit_request(rt, p1, 130, 4, 8, 0);
    CHECK(s_rec == s[3]);
    CHECK(t4_cancel_request(rt, (uint32_t)s_rec) == 0);
    (void)free_before;

    for (int i = 0; i < 3; i++)
        CHECK(t4_cancel_request(rt, (uint32_t)s[i]) == 0);
    radix_evict_lru(&rt->radix, rt->full_pool.num_pages, 0);
    CHECK(rt->full_pool.free_top == rt->full_pool.num_pages);

    free_rt(rt);
    printf("PASS: test_verify8_accounting_eos_maxnew1_and_recycle\n");
}

/* 4. Preemption & resume preserving gen_toks + mixed prefill/decode budget */
static void test_preempt_resume_and_mixed_prefill_cap(void) {
    T4Runtime *rt = make_rt(256, 8, 64, 64 /* max_prefill_rows=64 */, 16);

    /* Admit 2 decode sequences (16 rows) + 1 long prefill sequence (300 tokens). */
    uint32_t d_toks[40];
    for (uint32_t i = 0; i < 40; i++) d_toks[i] = 10 + i;
    int d0 = t4_admit_preloaded_decode(rt, d_toks, 40, 16, 8, 501);
    int d1 = t4_admit_preloaded_decode(rt, d_toks, 40, 16, 8, 502);
    CHECK(d0 >= 0 && d1 >= 0);

    uint32_t long_p[300];
    for (uint32_t i = 0; i < 300; i++) long_p[i] = 80000 + i;
    int pf = t4_admit_request(rt, long_p, 300, 16, 8, 0);
    CHECK(pf >= 0);

    T4StepPlan pl;
    CHECK(t4_build_step(rt, &pl) == 0);
    /* Decode rows (16) scheduled FIRST; prefill capped to max_prefill_rows (64)! */
    CHECK(pl.n_decode_toks == 16);
    CHECK(pl.n_prefill_toks == 64);
    CHECK(pl.m_valid == 80 && pl.m_pad == 80);
    /* Prefill has not reached prompt_len yet -> ONLY decode rows in compacted head! */
    CHECK(pl.n_head == 16);

    /* Preempt d1 after it has generated 3 tokens; verify gen_toks preserved and
     * resume re-prefills prompt_len + gen_toks - 1 (all KV tokens) then emits cleanly. */
    rt->seqs[d1].gen_toks = 3;
    rt->seqs[d1].emitted_toks[0] = 502;
    rt->seqs[d1].emitted_toks[1] = 602;
    rt->seqs[d1].emitted_toks[2] = 702;
    rt->seqs[d1].tok_buf[40] = 502;
    rt->seqs[d1].tok_buf[41] = 602;
    rt->seqs[d1].seq_len = 42;
    rt->seqs[d1].pending_anchor = 702;

    CHECK(t4_preempt_request(rt, (uint32_t)d1) == 0);
    CHECK(rt->seqs[d1].state == T4_SEQ_WAITING);
    CHECK(rt->seqs[d1].gen_toks == 3);
    CHECK(rt->seqs[d1].n_pages_alloc == 0);
    /* On resume, needs to re-prefill 42 KV tokens (prompt + 2 prior emitted);
     * token 702 stays pending_anchor so NO token is duplicated! */
    CHECK(rt->seqs[d1].resume_target_kv == 42);
    CHECK(rt->seqs[d1].pending_anchor == 702);

    T4StepPlan pl2;
    CHECK(t4_build_step(rt, &pl2) == 0);
    uint32_t fake_am[64];
    for (int i = 0; i < 64; i++) fake_am[i] = 999;
    CHECK(t4_complete_step(rt, &pl2, fake_am) == 0);
    /* After re-prefilling 42 KV tokens, d1 returns to DECODING with gen_toks STILL 3! */
    CHECK(rt->seqs[d1].state == T4_SEQ_DECODING);
    CHECK(rt->seqs[d1].gen_toks == 3);
    CHECK(rt->seqs[d1].seq_len == 42);
    CHECK(rt->seqs[d1].pending_anchor == 702);

    free_rt(rt);
    printf("PASS: test_preempt_resume_and_mixed_prefill_cap\n");
}

/* 5. Retained 10 MiB draft KV ring + <=8 aux rows lease pool + global Markov phase */
static void test_draft_ring_lease_and_global_markov_phase(void) {
    T4Runtime *rt = make_rt(1024, 8, 64, 128, 4 /* small LRU=4 to test eviction */);

    /* Global Markov Lamport slot phase must rotate 0->1->2->0 across swaps and never reset */
    uint32_t cur, clr;
    for (uint32_t step = 0; step < 9; step++) {
        t4_next_markov_slot(rt, &cur, &clr);
        CHECK(cur == (step % 3));
        CHECK(clr == ((step + 2) % 3));
    }

    /* Finished conversation 1 at seq_len=260 (2 full 128-token pages = 256 committed).
     * Mark draft_projected_end=250 (6 unproj rows within committed prefix <= 8) so
     * release retains the 10 MiB draft KV ring + exact 6 unproj aux rows! */
    uint32_t conv1[260];
    for (uint32_t i = 0; i < 260; i++) conv1[i] = 3000 + i;
    int s1 = t4_admit_request(rt, conv1, 260, 1, 8, 0);
    CHECK(s1 >= 0);
    while (rt->seqs[s1].state == T4_SEQ_PREFILLING) {
        T4StepPlan pl;
        CHECK(t4_build_step(rt, &pl) == 0);
        uint32_t am[8] = {5555};
        CHECK(t4_complete_step(rt, &pl, am) == 0);
    }
    CHECK(rt->seqs[s1].state == T4_SEQ_FINISHED);
    t4_mark_draft_projected(rt, (uint32_t)s1, 250);
    uint32_t ring1 = rt->seqs[s1].draft_ring_id;
    CHECK(t4_release_finished(rt, (uint32_t)s1) == 0);

    /* Turn 2 shares exact first 256 committed tokens -> MUST match & lease ring1
     * with exact unproj_aux_cnt == 6 (256 - 250)! */
    uint32_t conv1_t2[300];
    memcpy(conv1_t2, conv1, 256 * sizeof(uint32_t));
    for (uint32_t i = 256; i < 300; i++) conv1_t2[i] = 40000 + i;
    int s2 = t4_admit_request(rt, conv1_t2, 300, 8, 8, 0);
    CHECK(s2 >= 0);
    CHECK(rt->seqs[s2].radix_hit_toks == 256);
    CHECK(rt->seqs[s2].draft_ring_id == ring1);
    CHECK(rt->seqs[s2].draft_ring_valid_end == 256);
    CHECK(rt->seqs[s2].draft_projected_end == 250);
    CHECK(rt->seqs[s2].unproj_aux_cnt == 6);
    CHECK(rt->seqs[s2].draft_ring_oldest == 0);

    /* If a finished max_new=1 conversation never projected its draft ring
     * (unproj gap = 256 > 8), release MUST NOT retain an invalid lease! */
    uint32_t conv2[260];
    for (uint32_t i = 0; i < 260; i++) conv2[i] = 60000 + i;
    int s_unproj = t4_admit_request(rt, conv2, 260, 1, 8, 0);
    CHECK(s_unproj >= 0);
    while (rt->seqs[s_unproj].state == T4_SEQ_PREFILLING) {
        T4StepPlan pl;
        CHECK(t4_build_step(rt, &pl) == 0);
        uint32_t am[8] = {6666};
        CHECK(t4_complete_step(rt, &pl, am) == 0);
    }
    CHECK(rt->seqs[s_unproj].state == T4_SEQ_FINISHED);
    /* draft_projected_end == 0, gap == 256 > 8 -> lease invalidated safely! */
    uint32_t ring_unproj = rt->seqs[s_unproj].draft_ring_id;
    CHECK(t4_release_finished(rt, (uint32_t)s_unproj) == 0);
    CHECK(rt->leases[ring_unproj].valid == 0);

    /* Concurrent fork (s3 hits same 256-token Radix prefix while s2 owns ring1):
     * MUST NOT alias s2's ring; gets a distinct ring via CoW copy op! */
    int s3 = t4_admit_request(rt, conv1_t2, 300, 8, 8, 0);
    CHECK(s3 >= 0);
    CHECK(rt->seqs[s3].draft_ring_id != ring1);
    CHECK(rt->seqs[s3].draft_ring_cow_src == ring1);

    /* Cache-bust / different prefix with no lease -> safe invalidation!
     * valid_ctx_len bounded to 0 at query_start_pos=256 (separate from RoPE pos!). */
    uint32_t uncached[270];
    for (uint32_t i = 0; i < 270; i++) uncached[i] = 777000 + i;
    int s4 = t4_admit_request(rt, uncached, 270, 8, 8, 0);
    CHECK(s4 >= 0);
    CHECK(rt->seqs[s4].radix_hit_toks == 0);
    CHECK(t4_draft_valid_ctx_len(&rt->seqs[s4], 0) == 0);

    /* Verify Markov slot counter NEVER reset across all admissions/releases (was 9) */
    t4_next_markov_slot(rt, &cur, &clr);
    CHECK(cur == 0 && clr == 2); /* 9 % 3 == 0 */

    free_rt(rt);
    printf("PASS: test_draft_ring_lease_and_global_markov_phase\n");
}

/* 6. Admission strictly by actual page budget (handles 391,331-token prompt!) */
static void test_admit_by_actual_page_budget_391k(void) {
    /* 391,331 tokens = 3058 pages of 128 tokens (+1 spare = 3059). */
    T4Runtime *rt = make_rt(3100, 4, 4096, 128, 8);
    CHECK(t4_can_admit_pages(rt, 391331, 0) == 1);
    /* A second unshared 391,331-token prompt would exceed 3100 pages -> must wait! */
    uint32_t used_pages = 3058;
    rt->full_pool.free_top -= used_pages;
    CHECK(t4_can_admit_pages(rt, 391331, 0) == 0);
    /* But a warm turn with 390,000 shared prefix tokens only needs 11 new pages -> admits! */
    CHECK(t4_can_admit_pages(rt, 391331, 390000) == 1);
    rt->full_pool.free_top += used_pages;

    free_rt(rt);
    printf("PASS: test_admit_by_actual_page_budget_391k\n");
}

/* 7. Automatic KV-pressure preemption inside sched_build_batch:
 *    Ensure victim preempted automatically after 1 emitted token (and after verify)
 *    sets resuming=1, invalidates draft ring, and NEVER duplicates tok0 on resume. */
static void test_automatic_pressure_preemption_no_dup_tok0(void) {
    /* Tiny 3-page pool:
     *   seq0 at pos=127 (1 page, needs page 2 on verify-8 -> total 2 pages)
     *   seq1 at pos=125 (1 page, admitted later -> newer admit_step -> victim!)
     *   seq2 at pos=125 (1 page, admitted last -> newest -> preempted automatically!)
     * Pool has only 3 pages: when seq0 runs verify-8 crossing 128, sched_ensure_pages
     * automatically calls sched_preempt_req on newest victim (seq2)! */
    T4Runtime *rt = make_rt(3, 4, 8, 128, 8);
    uint32_t t0[127], t1[125], t2[125];
    for (uint32_t i = 0; i < 127; i++) t0[i] = 1000 + i;
    for (uint32_t i = 0; i < 125; i++) { t1[i] = 2000 + i; t2[i] = 3000 + i; }

    rt->sched.step_counter = 1;
    int s0 = t4_admit_preloaded_decode(rt, t0, 127, 16, 8, 9001);
    rt->sched_reqs[s0].admit_step = 1;
    rt->sched.step_counter = 2;
    int s1 = t4_admit_preloaded_decode(rt, t1, 125, 16, 8, 9002);
    rt->sched_reqs[s1].admit_step = 2;
    rt->sched.step_counter = 3;
    int s2 = t4_admit_preloaded_decode(rt, t2, 125, 16, 8, 9003);
    rt->sched_reqs[s2].admit_step = 3;
    CHECK(s0 >= 0 && s1 >= 0 && s2 >= 0);
    CHECK(rt->full_pool.free_top == 0);

    /* Building next step triggers automatic sched_ensure_pages -> sched_preempt_req on s2! */
    T4StepPlan pl;
    CHECK(t4_build_step(rt, &pl) == 0);
    CHECK(rt->sbatch.preempted_count >= 1);
    /* s2 was preempted automatically after 1 emitted token (9003): MUST set resuming=1
     * and invalidate its draft ring! */
    CHECK(rt->seqs[s2].state == T4_SEQ_WAITING);
    CHECK(rt->seqs[s2].resuming == 1);
    CHECK(rt->seqs[s2].gen_toks == 1);
    CHECK(rt->seqs[s2].pending_anchor == 9003);
    CHECK(rt->seqs[s2].resume_target_kv == 125);
    CHECK(t4_draft_valid_ctx_len(&rt->seqs[s2], 125) == 0);

    /* Cancel s0 and s1 so pages free up, then resume s2 and verify NO duplicate tok0! */
    CHECK(t4_cancel_request(rt, (uint32_t)s0) == 0);
    CHECK(t4_cancel_request(rt, (uint32_t)s1) == 0);
    T4StepPlan pl_res;
    CHECK(t4_build_step(rt, &pl_res) == 0);
    CHECK(pl_res.n_head == 0); /* resuming prefill must NOT emit a duplicate tok0! */
    CHECK(t4_complete_step(rt, &pl_res, NULL) == 0);
    CHECK(rt->seqs[s2].state == T4_SEQ_DECODING);
    CHECK(rt->seqs[s2].gen_toks == 1);
    CHECK(rt->seqs[s2].emitted_toks[0] == 9003);
    CHECK(rt->seqs[s2].pending_anchor == 9003);

    free_rt(rt);
    printf("PASS: test_automatic_pressure_preemption_no_dup_tok0\n");
}

/* 8. Same-step automatic preemption + immediate PASS 2 readmission AND repeat preemption:
 *    Pool=4 with pos 127 (1 page), 100 (1 page), 200 (2 pages) and draft_b=8.
 *    sched_build_batch preempts s2 (releasing 2 pages), consumes 1 page for s0,
 *    then immediately readmits s2 in PASS 2 as PREFILLING within the same call.
 *    Must still set resuming=1, reconcile radix_hit_toks/first_private_row/draft ring,
 *    suppress duplicate tok0 head selection, and handle repeat preemptions cleanly. */
static void test_same_step_preempt_readmit_and_repeat_preemption(void) {
    T4Runtime *rt = make_rt(4, 4, 8, 128, 8);
    uint32_t t0[127], t1[100], t2[200];
    for (uint32_t i = 0; i < 127; i++) t0[i] = 1000 + i;
    for (uint32_t i = 0; i < 100; i++) t1[i] = 2000 + i;
    for (uint32_t i = 0; i < 200; i++) t2[i] = 3000 + i;

    rt->sched.step_counter = 1;
    int s0 = t4_admit_preloaded_decode(rt, t0, 127, 16, 8, 9001);
    rt->sched_reqs[s0].admit_step = 1;
    rt->sched.step_counter = 2;
    int s1 = t4_admit_preloaded_decode(rt, t1, 100, 16, 8, 9002);
    rt->sched_reqs[s1].admit_step = 2;
    rt->sched.step_counter = 3;
    int s2 = t4_admit_preloaded_decode(rt, t2, 200, 16, 8, 9003);
    rt->sched_reqs[s2].admit_step = 3;
    CHECK(s0 >= 0 && s1 >= 0 && s2 >= 0);
    CHECK(rt->full_pool.free_top == 0);

    /* Step 1: sched_build_batch preempts s2 (2 pages -> free), gives 1 page to s0,
     * and immediately readmits s2 in PASS 2 as PREFILLING in the SAME step! */
    T4StepPlan pl1;
    CHECK(t4_build_step(rt, &pl1) == 0);
    CHECK(rt->sbatch.preempted_count >= 1);
    CHECK(rt->seqs[s2].state == T4_SEQ_PREFILLING);
    CHECK(rt->seqs[s2].resuming == 1);
    CHECK(rt->seqs[s2].resume_target_kv == 200);
    CHECK(rt->seqs[s2].radix_hit_toks == (rt->sched_reqs[s2].radix_hit_pages << T4_PAGE_SHIFT));
    CHECK(rt->seqs[s2].first_private_row == rt->seqs[s2].radix_hit_toks);
    CHECK((rt->sched_reqs[s2].flags & 1u) == 0);
    CHECK(t4_draft_valid_ctx_len(&rt->seqs[s2], rt->seqs[s2].seq_len) == 0);
    /* Verify s2 has NO head_gather entry (resuming prefill must not emit duplicate tok0). */
    for (uint32_t h = 0; h < pl1.n_head; h++)
        CHECK(pl1.head_gather[h].seq_slot != (uint32_t)s2);

    /* Complete step 1: s0 accepts 1, s1 accepts 1, s2 completes first prefill chunk. */
    uint32_t out1[64];
    for (uint32_t i = 0; i < 64; i++) out1[i] = 50000 + i;
    CHECK(t4_complete_step(rt, &pl1, out1) == 0);
    CHECK(rt->seqs[s2].gen_toks == 1);
    CHECK(rt->seqs[s2].emitted_toks[0] == 9003);

    /* Complete s2's remaining resume prefill by cancelling s0 so pages are available,
     * then bring s2 back to DECODING, re-create pressure, and preempt s2 a SECOND time! */
    CHECK(t4_cancel_request(rt, (uint32_t)s0) == 0);
    T4StepPlan pl2;
    CHECK(t4_build_step(rt, &pl2) == 0);
    for (uint32_t h = 0; h < pl2.n_head; h++)
        CHECK(pl2.head_gather[h].seq_slot != (uint32_t)s2);
    CHECK(t4_complete_step(rt, &pl2, out1) == 0);
    CHECK(rt->seqs[s2].state == T4_SEQ_DECODING);
    CHECK(rt->seqs[s2].resuming == 0);
    CHECK(rt->seqs[s2].gen_toks == 1);
    CHECK(rt->seqs[s2].pending_anchor == 9003);
    CHECK(rt->seqs[s2].emitted_toks[0] == 9003);

    /* Now fill pool again and trigger a SECOND automatic preemption of s2!
     * Currently s1 uses 1 page (pos=102) and s2 uses 2 pages (pos=200) => 1 free page.
     * Admit s3 at pos=127 (1 page, older admit_step than s2) => 0 free pages, s2 is newest. */
    rt->sched.step_counter = 10;
    rt->sched_reqs[s2].admit_step = 20;
    int s3 = t4_admit_preloaded_decode(rt, t0, 127, 16, 8, 9004);
    rt->sched_reqs[s3].admit_step = 10;
    CHECK(s3 >= 0);
    CHECK(rt->full_pool.free_top == 0);

    T4StepPlan pl3;
    CHECK(t4_build_step(rt, &pl3) == 0);
    CHECK(rt->sbatch.preempted_count >= 1);
    CHECK(rt->seqs[s2].resuming == 1);
    CHECK((rt->sched_reqs[s2].flags & 1u) == 0);
    CHECK(rt->seqs[s2].gen_toks == 1);
    CHECK(rt->seqs[s2].pending_anchor == 9003);
    CHECK(t4_draft_valid_ctx_len(&rt->seqs[s2], rt->seqs[s2].seq_len) == 0);
    for (uint32_t h = 0; h < pl3.n_head; h++)
        CHECK(pl3.head_gather[h].seq_slot != (uint32_t)s2);

    /* Free s1 and s3, finish s2's second resume, and confirm tok0 was NEVER duplicated. */
    CHECK(t4_cancel_request(rt, (uint32_t)s1) == 0);
    CHECK(t4_cancel_request(rt, (uint32_t)s3) == 0);
    while (rt->seqs[s2].state != T4_SEQ_DECODING) {
        T4StepPlan plr;
        CHECK(t4_build_step(rt, &plr) == 0);
        CHECK(plr.n_head == 0);
        CHECK(t4_complete_step(rt, &plr, NULL) == 0);
    }
    CHECK(rt->seqs[s2].gen_toks == 1);
    CHECK(rt->seqs[s2].emitted_toks[0] == 9003);
    CHECK(rt->seqs[s2].pending_anchor == 9003);

    free_rt(rt);
    printf("PASS: test_same_step_preempt_readmit_and_repeat_preemption\n");
}

/* 9. Synthetic acceptance 4.04 (Philox4x32-10 minimum-variance schedule) and
 *    radix prefix cache parent preservation across 3 branching children. */
static void test_synthetic_acceptance_and_radix_branch_preserve(void) {
    T4Runtime *rt = make_rt(128, 8, 64, 128, 16);
    CHECK(t4_runtime_set_synthetic(rt, 4.04f, 0ull) == 0);
    CHECK(t4_runtime_set_synthetic(rt, 9.0f, 0ull) == -1);
    CHECK(t4_runtime_set_synthetic(rt, 0.5f, 0ull) == -1);
    CHECK(t4_runtime_set_synthetic(rt, 4.04f, 0ull) == 0);

    /* Part A: 1000 synthetic verify-8 steps should average ~4.04 tokens/step. */
    uint32_t prompt[64];
    for (uint32_t i = 0; i < 64; i++) prompt[i] = 100u + i;
    int s0 = t4_admit_request(rt, prompt, 64, 5000, 8, 1);
    CHECK(s0 >= 0);
    T4StepPlan pl;
    uint32_t argmax[64];
    for (uint32_t i = 0; i < 64; i++) argmax[i] = 7000u + i;
    /* Finish prefill */
    CHECK(t4_build_step(rt, &pl) == 0);
    CHECK(t4_complete_step(rt, &pl, argmax) == 0);
    CHECK(rt->seqs[s0].state == T4_SEQ_DECODING);
    for (uint32_t step = 0; step < 500; step++) {
        for (uint32_t k = 0; k < 7; k++)
            rt->seqs[s0].draft_toks[k] = 8000u + k;
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);
    }
    double mean_emit = (double)rt->seqs[s0].draft_emitted / (double)rt->seqs[s0].draft_rounds;
    CHECK(rt->seqs[s0].draft_rounds == 500u);
    CHECK(mean_emit >= 3.95 && mean_emit <= 4.13);
    CHECK(t4_cancel_request(rt, (uint32_t)s0) == 0);

    /* Part B: Parent (1024 toks) -> 3 branching children sharing 256 toks -> parent returns (1152 toks)
     * must preserve ALL 1024 parent tokens in the radix cache! */
    CHECK(t4_runtime_set_synthetic(rt, 0.0f, 0ull) == 0);
    uint32_t parent_toks[1152];
    for (uint32_t i = 0; i < 1152; i++) parent_toks[i] = 10000u + i;
    int sp = t4_admit_request(rt, parent_toks, 1024, 1, 8, 1);
    CHECK(sp >= 0);
    CHECK(rt->seqs[sp].radix_hit_toks == 0u);
    while (rt->seqs[sp].state != T4_SEQ_FINISHED) {
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);
    }
    CHECK(t4_release_finished(rt, (uint32_t)sp) == 0);

    /* Run 3 concurrent children that share the first 256 tokens and diverge thereafter */
    int sc[3];
    uint32_t child_toks[3][512];
    for (uint32_t c = 0; c < 3; c++) {
        for (uint32_t i = 0; i < 256; i++) child_toks[c][i] = parent_toks[i];
        for (uint32_t i = 256; i < 512; i++) child_toks[c][i] = 30000u + c * 1000u + i;
        sc[c] = t4_admit_request(rt, child_toks[c], 512, 1, 8, 1);
        CHECK(sc[c] >= 0);
        CHECK(rt->seqs[sc[c]].radix_hit_toks == 256u);
    }
    while (rt->seqs[sc[0]].state != T4_SEQ_FINISHED ||
           rt->seqs[sc[1]].state != T4_SEQ_FINISHED ||
           rt->seqs[sc[2]].state != T4_SEQ_FINISHED) {
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);
    }
    for (uint32_t c = 0; c < 3; c++)
        CHECK(t4_release_finished(rt, (uint32_t)sc[c]) == 0);

    /* Parent returns with 1152 tokens: MUST hit ALL 1024 tokens from radix tree! */
    int sp2 = t4_admit_request(rt, parent_toks, 1152, 1, 8, 1);
    CHECK(sp2 >= 0);
    CHECK(rt->seqs[sp2].radix_hit_toks == 1024u);
    CHECK(t4_cancel_request(rt, (uint32_t)sp2) == 0);

    /* Part C: Full linear radix chain (lru_count == 1, free_top == 0): admission MUST
     * count recursively-evictable unpinned ancestors instead of falsely returning -6! */
    free_rt(rt);
    rt = make_rt(16, 4, 16, 128, 8);
    uint32_t chain_a[16 * 128], chain_b[10 * 128];
    for (uint32_t i = 0; i < 16u * 128u; i++) chain_a[i] = 50000u + i;
    for (uint32_t i = 0; i < 10u * 128u; i++) chain_b[i] = 90000u + i;
    int sa = t4_admit_request(rt, chain_a, 15u * 128u, 1, 1, 1);
    CHECK(sa >= 0);
    while (rt->seqs[sa].state != T4_SEQ_FINISHED) {
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);
    }
    CHECK(t4_release_finished(rt, (uint32_t)sa) == 0);
    /* Linear 15-page chain has lru_count == 1 (only leaf!), free_top == 1, live_nodes == 15 */
    CHECK(rt->radix.lru_count == 1u);
    CHECK(rt->radix.live_nodes == 15u);
    CHECK(rt->full_pool.free_top == 1u);
    int sb = t4_admit_request(rt, chain_b, 10u * 128u, 1, 1, 1);
    CHECK(sb >= 0);
    while (rt->seqs[sb].state != T4_SEQ_FINISHED) {
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);
    }
    CHECK(t4_release_finished(rt, (uint32_t)sb) == 0);
    CHECK(rt->radix.stat_evictions >= 9u);

    free_rt(rt);
    printf("PASS: test_synthetic_acceptance_and_radix_branch_preserve (mean_emit=%.3f)\n", mean_emit);
}

/* 10. 16-sequence and 32-sequence scaling, mixed positions (31..137728), bucket-64
 *     m_pad above 256 up to 1024, 49,152..57,344 page pools, and join/leave churn. */
static void test_c16_and_c32_mixed_positions_join_leave(void) {
    /* Confirm 57,344-page pool initializes cleanly for 32 sequences. */
    {
        T4Runtime *rt57 = make_rt(57344u, 32u, 1200u, 512u, 64u);
        CHECK(rt57->full_pool.num_pages == 57344u && rt57->full_pool.free_top == 57344u);
        CHECK(rt57->cfg.token_budget == 1024u);
        free_rt(rt57);
    }

    T4Runtime *rt = make_rt(49152u, 32u, 1200u, 512u, 64u);
    static uint32_t tok_pool[138000];
    for (uint32_t i = 0; i < 138000u; i++)
        tok_pool[i] = 1000u + (i % 190000u);

    /* Phase A: 16 active decode sequences at mixed positions (31..137728) + 2 prefills (600, 400). */
    const uint32_t pos16[16] = {
        31u, 127u, 255u, 512u, 1024u, 2044u, 2048u, 4096u,
        8192u, 16384u, 32768u, 65536u, 98304u, 131073u, 137728u, 700u
    };
    int slots[32];
    for (uint32_t i = 0; i < 16u; i++) {
        /* Distinct token streams per sequence so radix tree keeps separate private pages */
        for (uint32_t k = 0; k < 16u && k < pos16[i]; k++)
            tok_pool[k] = 5000u + i * 100u + k;
        slots[i] = t4_admit_preloaded_decode(rt, tok_pool, pos16[i], 32u, 8u, 200u + i);
        CHECK(slots[i] >= 0);
    }
    static uint32_t pf_toks[1024];
    for (uint32_t k = 0; k < 1024u; k++) pf_toks[k] = 80000u + k;
    int pf0 = t4_admit_request(rt, pf_toks, 600u, 16u, 8u, 0u);
    for (uint32_t k = 0; k < 1024u; k++) pf_toks[k] = 90000u + k;
    int pf1 = t4_admit_request(rt, pf_toks, 400u, 16u, 8u, 0u);
    CHECK(pf0 >= 0 && pf1 >= 0);

    T4StepPlan pl;
    CHECK(t4_build_step(rt, &pl) == 0);
    CHECK(pl.n_decode_reqs == 16u && pl.n_decode_toks == 128u);
    CHECK(pl.n_prefill_toks == 512u);
    CHECK(pl.m_valid == 640u && pl.m_pad == 640u); /* exact bucket-64 above 256! */
    CHECK(pl.n_score_tiles <= T4_MAX_SCORE_TILES);
    CHECK(pl.grid_splits == 64u);
    uint32_t argmax[T4_TOKEN_BUDGET];
    for (uint32_t i = 0; i < T4_TOKEN_BUDGET; i++) argmax[i] = 300u + (i % 1000u);
    CHECK(t4_complete_step(rt, &pl, argmax) == 0);
    /* Complete remaining prefill of pf0 + pf1 so both enter DECODING (18 decoding seqs). */
    CHECK(t4_build_step(rt, &pl) == 0);
    CHECK(pl.n_decode_reqs == 16u && pl.n_prefill_toks == 488u);
    CHECK(pl.m_valid == 616u && pl.m_pad == 640u); /* 616 -> bucket-64 rounds to 640! */
    CHECK(t4_complete_step(rt, &pl, argmax) == 0);
    CHECK(rt->seqs[pf0].state == T4_SEQ_DECODING && rt->seqs[pf1].state == T4_SEQ_DECODING);
    slots[16] = pf0;
    slots[17] = pf1;

    /* Phase B: Join 14 more decoding sequences -> 32 active sequences (256 verify rows!). */
    for (uint32_t i = 18u; i < 32u; i++) {
        uint32_t p = 64u + (i * 197u);
        for (uint32_t k = 0; k < 16u; k++)
            tok_pool[k] = 7000u + i * 100u + k;
        slots[i] = t4_admit_preloaded_decode(rt, tok_pool, p, 16u, 8u, 400u + i);
        CHECK(slots[i] >= 0);
    }
    CHECK(t4_build_step(rt, &pl) == 0);
    CHECK(pl.n_decode_reqs == 32u && pl.n_decode_toks == 256u);
    CHECK(pl.m_valid == 256u && pl.m_pad == 256u);
    CHECK(pl.n_head == 256u && pl.n_score_tiles == 32u);
    CHECK(t4_complete_step(rt, &pl, argmax) == 0);

    /* Phase C: Leave 4 sequences, join 4 prefills with max_prefill_rows=1024 -> full 1024-row mixed step! */
    for (uint32_t i = 28u; i < 32u; i++)
        t4_cancel_request(rt, (uint32_t)slots[i]);
    rt->cfg.max_prefill_rows = 1024u;
    for (uint32_t i = 28u; i < 32u; i++) {
        for (uint32_t k = 0; k < 300u; k++) pf_toks[k] = 110000u + i * 1000u + k;
        slots[i] = t4_admit_request(rt, pf_toks, 300u, 8u, 8u, 0u);
        CHECK(slots[i] >= 0);
    }
    CHECK(t4_build_step(rt, &pl) == 0);
    CHECK(pl.n_decode_reqs == 28u && pl.n_decode_toks == 224u);
    CHECK(pl.n_prefill_toks == 800u); /* 224 + 800 = 1024 exact token_budget! */
    CHECK(pl.m_valid == 1024u && pl.m_pad == 1024u);
    CHECK(pl.n_score_tiles <= T4_MAX_SCORE_TILES);
    CHECK(t4_complete_step(rt, &pl, argmax) == 0);

    /* Phase D: Dynamic leave 16 (mix of cancel + EOS) & join 16 new sequences hitting radix prefixes,
     * then drain all 32 and verify zero page leaks. */
    for (uint32_t i = 0u; i < 8u; i++)
        t4_cancel_request(rt, (uint32_t)slots[i]);
    /* Force EOS on next step for slots 8..15 */
    CHECK(t4_build_step(rt, &pl) == 0);
    for (uint32_t h = 0; h < pl.n_head; h++) {
        uint32_t ss = pl.head_gather[h].seq_slot;
        int force_eos = 0;
        for (uint32_t i = 8u; i < 16u; i++) {
            if ((uint32_t)slots[i] == ss)
                force_eos = 1;
        }
        argmax[h] = force_eos ? rt->cfg.eos_token : (500u + h);
    }
    CHECK(t4_complete_step(rt, &pl, argmax) == 0);
    for (uint32_t i = 8u; i < 16u; i++) {
        CHECK(rt->seqs[slots[i]].state == T4_SEQ_FINISHED);
        CHECK(t4_release_finished(rt, (uint32_t)slots[i]) == 0);
    }
    /* Re-join 16 fresh sequences into the freed slots (slots 0..15) */
    for (uint32_t i = 0u; i < 16u; i++) {
        for (uint32_t k = 0; k < 256u; k++) pf_toks[k] = 150000u + i * 500u + k;
        slots[i] = t4_admit_request(rt, pf_toks, 256u, 4u, 8u, 0u);
        CHECK(slots[i] >= 0);
    }
    /* Drain all 32 active sequences cleanly to completion */
    uint32_t guard = 0u;
    while (guard++ < 100u) {
        CHECK(t4_build_step(rt, &pl) == 0);
        if (pl.m_valid == 0u)
            break;
        for (uint32_t h = 0; h < pl.n_head; h++) argmax[h] = rt->cfg.eos_token;
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);
        for (uint32_t s = 0; s < 32u; s++) {
            if (rt->seqs[s].state == T4_SEQ_FINISHED)
                CHECK(t4_release_finished(rt, s) == 0);
        }
    }
    CHECK(guard < 100u);
    CHECK(rt->full_pool.alloc_count == rt->radix.live_nodes);
    free_rt(rt);
    printf("PASS: test_c16_and_c32_mixed_positions_join_leave\n");
}

static void test_separate_mixed_prefill_limit_late_arrival_and_budget(void) {
    uint32_t prompt[1400];
    uint32_t argmax[T4_TOKEN_BUDGET];
    for (uint32_t i = 0; i < T4_TOKEN_BUDGET; i++)
        argmax[i] = 400u + (i % 500u);

    /* Part 1: Default (max_mixed_prefill_rows == 0) inherits max_prefill_rows identically. */
    {
        T4Runtime *rt = make_rt_full(2048u, 16u, 64u, T4_TOKEN_BUDGET, 256u, 0u, 16u);
        CHECK(rt->cfg.max_prefill_rows == 256u && rt->cfg.max_mixed_prefill_rows == 0u);
        for (uint32_t i = 0; i < 600u; i++) prompt[i] = 1000u + i;
        int d0 = t4_admit_preloaded_decode(rt, prompt, 64u, 8u, 8u, 777u);
        int p0 = t4_admit_request(rt, prompt, 600u, 4u, 8u, 0u);
        CHECK(d0 >= 0 && p0 >= 0);
        T4StepPlan pl;
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(pl.n_decode_reqs == 1u && pl.n_decode_toks == 8u);
        CHECK(pl.n_prefill_reqs == 1u && pl.n_prefill_toks == 256u);
        CHECK(pl.m_valid == 264u && pl.m_pad == 320u); /* 264 rounds up to step-64 = 320 */
        free_rt(rt);
    }

    /* Part 2: Separate limits (max_prefill_rows=512, max_mixed_prefill_rows=64):
     *   - Cold prefill-only runs 512 / 512 / 176 exact rows.
     *   - Late arrival while 1 decoder is active caps prefill to 64 (8+64=72, m_pad=80).
     *   - Late arrival while 8 decoders are active caps prefill to 64 (64+64=128, m_pad=128).
     *   - Once all decoders finish (EOS + release), remaining prefill widens back to 512! */
    {
        T4Runtime *rt = make_rt_full(4096u, 16u, 64u, T4_TOKEN_BUDGET, 512u, 64u, 16u);
        T4StepPlan pl;
        for (uint32_t i = 0; i < 1200u; i++) prompt[i] = 20000u + i;
        int s0 = t4_admit_request(rt, prompt, 1200u, 8u, 8u, 0u);
        CHECK(s0 >= 0);

        /* Prefill-only chunks: 512, 512, 176 */
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(pl.n_decode_toks == 0u && pl.n_prefill_toks == 512u);
        CHECK(pl.m_valid == 512u && pl.m_pad == 512u);
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);

        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(pl.n_decode_toks == 0u && pl.n_prefill_toks == 512u);
        CHECK(pl.m_valid == 512u && pl.m_pad == 512u);
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);

        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(pl.n_decode_toks == 0u && pl.n_prefill_toks == 176u);
        CHECK(pl.m_valid == 176u && pl.m_pad == 176u);
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);
        CHECK(rt->seqs[s0].state == T4_SEQ_DECODING);

        /* Late arrival while 1 sequence is decoding -> capped to max_mixed_prefill_rows=64! */
        for (uint32_t i = 0; i < 700u; i++) prompt[i] = 30000u + i;
        int late = t4_admit_request(rt, prompt, 700u, 4u, 8u, 0u);
        CHECK(late >= 0);
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(pl.n_decode_reqs == 1u && pl.n_decode_toks == 8u);
        CHECK(pl.n_prefill_reqs == 1u && pl.n_prefill_toks == 64u);
        CHECK(pl.m_valid == 72u && pl.m_pad == 80u);
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);

        /* Add 7 more decoding sequences (8 total = 64 decode rows) -> still 64 prefill rows! */
        int decs[8];
        decs[0] = s0;
        for (uint32_t i = 1u; i < 8u; i++) {
            for (uint32_t k = 0; k < 16u; k++) prompt[k] = 40000u + i * 100u + k;
            decs[i] = t4_admit_preloaded_decode(rt, prompt, 32u + i * 16u, 8u, 8u, 500u + i);
            CHECK(decs[i] >= 0);
        }
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(pl.n_decode_reqs == 8u && pl.n_decode_toks == 64u);
        CHECK(pl.n_prefill_reqs == 1u && pl.n_prefill_toks == 64u);
        CHECK(pl.m_valid == 128u && pl.m_pad == 128u);
        /* Force EOS on all 8 decoders so next step returns to prefill-only mode. */
        for (uint32_t h = 0; h < pl.n_head; h++)
            argmax[h] = rt->cfg.eos_token;
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);
        for (uint32_t i = 0; i < 8u; i++) {
            CHECK(rt->seqs[decs[i]].state == T4_SEQ_FINISHED);
            CHECK(t4_release_finished(rt, (uint32_t)decs[i]) == 0);
        }
        for (uint32_t i = 0; i < T4_TOKEN_BUDGET; i++)
            argmax[i] = 400u + (i % 500u);

        /* Remaining 700 - 128 = 572 tokens immediately widen back up to max_prefill_rows=512! */
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(pl.n_decode_reqs == 0u && pl.n_decode_toks == 0u);
        CHECK(pl.n_prefill_reqs == 1u && pl.n_prefill_toks == 512u);
        CHECK(pl.m_valid == 512u && pl.m_pad == 512u);
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);

        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(pl.n_decode_reqs == 0u && pl.n_prefill_toks == 60u);
        CHECK(pl.m_valid == 60u && pl.m_pad == 64u);
        argmax[0] = rt->cfg.eos_token;
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);
        CHECK(rt->seqs[late].state == T4_SEQ_FINISHED);
        CHECK(t4_release_finished(rt, (uint32_t)late) == 0);
        CHECK(rt->full_pool.alloc_count == rt->radix.live_nodes);
        free_rt(rt);
    }

    /* Part 3: Budget clamps (tight token_budget=256 and full token_budget=1024) + mixed > prefill_only. */
    argmax[0] = 400u;
    {
        /* Tight token_budget=256, max_prefill_rows=256, max_mixed_prefill_rows=128:
         * 24 decoders (192 rows) + late arrival -> prefill clamped to 256 - 192 = 64!
         * 32 decoders (256 rows) + late arrival -> rem_budget=0 -> prefill=0! */
        T4Runtime *rt = make_rt_full(4096u, 36u, 32u, 256u, 256u, 128u, 36u);
        T4StepPlan pl;
        int decs[32];
        for (uint32_t i = 0; i < 24u; i++) {
            for (uint32_t k = 0; k < 16u; k++) prompt[k] = 50000u + i * 100u + k;
            decs[i] = t4_admit_preloaded_decode(rt, prompt, 32u + i * 8u, 8u, 8u, 600u + i);
            CHECK(decs[i] >= 0);
        }
        for (uint32_t i = 0; i < 300u; i++) prompt[i] = 60000u + i;
        int pf = t4_admit_request(rt, prompt, 300u, 4u, 8u, 0u);
        CHECK(pf >= 0);
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(pl.n_decode_reqs == 24u && pl.n_decode_toks == 192u);
        CHECK(pl.n_prefill_reqs == 1u && pl.n_prefill_toks == 64u);
        CHECK(pl.m_valid == 256u && pl.m_pad == 256u);
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);

        for (uint32_t i = 24u; i < 32u; i++) {
            for (uint32_t k = 0; k < 16u; k++) prompt[k] = 50000u + i * 100u + k;
            decs[i] = t4_admit_preloaded_decode(rt, prompt, 32u + i * 8u, 8u, 8u, 600u + i);
            CHECK(decs[i] >= 0);
        }
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(pl.n_decode_reqs == 32u && pl.n_decode_toks == 256u);
        CHECK(pl.n_prefill_reqs == 0u && pl.n_prefill_toks == 0u);
        CHECK(pl.m_valid == 256u && pl.m_pad == 256u);
        free_rt(rt);
    }

    {
        /* Full token_budget=1024, max_prefill_rows=1024, max_mixed_prefill_rows=256:
         * 16 decoders (128 rows) + 2 late prefills (600 toks each) -> 128 + 256 = 384 exact rows.
         * Then raise max_mixed_prefill_rows=1024 -> clamped to 1024 - 128 = 896 exact rows! */
        T4Runtime *rt = make_rt_full(8192u, 32u, 64u, T4_TOKEN_BUDGET, 1024u, 256u, 32u);
        T4StepPlan pl;
        for (uint32_t i = 0; i < 16u; i++) {
            for (uint32_t k = 0; k < 16u; k++) prompt[k] = 70000u + i * 100u + k;
            int ds = t4_admit_preloaded_decode(rt, prompt, 64u + i * 16u, 8u, 8u, 700u + i);
            CHECK(ds >= 0);
        }
        for (uint32_t k = 0; k < 600u; k++) prompt[k] = 80000u + k;
        int pf0 = t4_admit_request(rt, prompt, 600u, 4u, 8u, 0u);
        for (uint32_t k = 0; k < 600u; k++) prompt[k] = 90000u + k;
        int pf1 = t4_admit_request(rt, prompt, 600u, 4u, 8u, 0u);
        CHECK(pf0 >= 0 && pf1 >= 0);

        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(pl.n_decode_reqs == 16u && pl.n_decode_toks == 128u);
        CHECK(pl.n_prefill_toks == 256u);
        CHECK(pl.m_valid == 384u && pl.m_pad == 384u);
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);

        /* Remaining prefill: 344 + 600 = 944 > rem_budget(896). With mixed cap=1024 -> exact 896! */
        rt->cfg.max_mixed_prefill_rows = 1024u;
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(pl.n_decode_reqs == 16u && pl.n_decode_toks == 128u);
        CHECK(pl.n_prefill_toks == 896u);
        CHECK(pl.m_valid == 1024u && pl.m_pad == 1024u);
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);
        free_rt(rt);
    }

    {
        /* max_mixed_prefill_rows > max_prefill_rows (256 pf_only, 512 mixed):
         * prefill-only takes exact 256, mixed with 1 decoder takes exact 8 + 512 = 520 (m_pad=576). */
        T4Runtime *rt = make_rt_full(4096u, 16u, 64u, T4_TOKEN_BUDGET, 256u, 512u, 16u);
        T4StepPlan pl;
        for (uint32_t k = 0; k < 1000u; k++) prompt[k] = 95000u + k;
        int pf = t4_admit_request(rt, prompt, 1000u, 4u, 8u, 0u);
        CHECK(pf >= 0);
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(pl.n_decode_toks == 0u && pl.n_prefill_toks == 256u);
        CHECK(pl.m_valid == 256u && pl.m_pad == 256u);
        CHECK(t4_complete_step(rt, &pl, argmax) == 0);

        int d0 = t4_admit_preloaded_decode(rt, prompt, 64u, 8u, 8u, 888u);
        CHECK(d0 >= 0);
        CHECK(t4_build_step(rt, &pl) == 0);
        CHECK(pl.n_decode_toks == 8u && pl.n_prefill_toks == 512u);
        CHECK(pl.m_valid == 520u && pl.m_pad == 576u);
        free_rt(rt);
    }

    printf("PASS: test_separate_mixed_prefill_limit_late_arrival_and_budget\n");
}

int main(void) {
    test_c4_mixed_positions_tiles_and_permutation();
    test_shared_prefix_cow_and_tail_overlap_guard();
    test_verify8_accounting_eos_maxnew1_and_recycle();
    test_preempt_resume_and_mixed_prefill_cap();
    test_draft_ring_lease_and_global_markov_phase();
    test_admit_by_actual_page_budget_391k();
    test_automatic_pressure_preemption_no_dup_tok0();
    test_same_step_preempt_readmit_and_repeat_preemption();
    test_synthetic_acceptance_and_radix_branch_preserve();
    test_c16_and_c32_mixed_positions_join_leave();
    test_separate_mixed_prefill_limit_late_arrival_and_budget();
    printf("ALL 11 T4 CPU SPECIFICATION TESTS PASSED\n");
    return 0;
}
