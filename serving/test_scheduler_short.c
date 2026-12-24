// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

/*
 * serving/test_scheduler_short.c
 * sched_prefill_short: every prefill grant of random loads against a C model of the rule (least remaining rows minus
 * age first), the same work with the switch off in slot order, and no starvation of a long prompt. Pure CPU test.
 */
#define main big_main
#include "test_scheduler_big.c"
#undef main
#include <stdlib.h>
extern uint32_t sched_prefill_short, sched_max_run, sched_batch_prefill;

static uint32_t rnd_state = 1;
static uint32_t rnd(uint32_t n) { rnd_state = rnd_state * 1664525u + 1013904223u; return (rnd_state >> 8) % n; }

/* The model needs the state after admission and before the grants: admission sets prefill_done, so read it back as
 * prefill_done now (grants change it only at completion). */
static void check_batch(uint32_t credit, uint32_t budget) {
    uint8_t seen[SLOTS] = {0};
    uint32_t m = batch.n_decode_toks;
    for (uint32_t i = 0; i < batch.n_prefill_reqs; ++i) {
        const uint32_t slot = batch.req_slots[batch.n_decode_reqs + i], got = batch.req_tok_count[batch.n_decode_reqs + i];
        int64_t best = INT64_MAX; uint32_t b = UINT32_MAX;
        for (uint32_t r = 0; r < SLOTS; ++r) {
            if (seen[r] || reqs[r].state != REQ_STATE_PREFILLING) continue;
            const int64_t rem = (int64_t)reqs[r].prompt_len + reqs[r].gen_toks - reqs[r].prefill_done;
            const int64_t age = (int64_t)(sched.step_counter - 1 - reqs[r].admit_step);   /* the build has counted this step */
            const int64_t key = credit ? rem - age * credit : (int64_t)r;
            if (rem > 0 && key < best) { best = key; b = r; }
        }
        const uint32_t rem = reqs[slot].prompt_len + reqs[slot].gen_toks - reqs[slot].prefill_done, want = rem < budget - m ? rem : budget - m;
        if (slot != b || got != want) { fprintf(stderr, "FAIL credit %u: grant %u is slot %u, %u rows; want slot %u, %u rows\n", credit, i, slot, got, b, want); exit(1); }
        seen[slot] = 1; m += got;
    }
    if (m < budget) for (uint32_t r = 0; r < SLOTS; ++r)
        if (!seen[r] && reqs[r].state == REQ_STATE_PREFILLING) { fprintf(stderr, "FAIL credit %u: slot %u left out with %u free rows\n", credit, r, budget - m); exit(1); }
}

static uint64_t random_load(uint32_t credit, uint32_t seed, uint32_t mixed) {
    setup(); rnd_state = seed; sched_prefill_short = credit; sched_decode_cap = 96; sched_mixed_budget = mixed; sched_max_run = 16;
    uint64_t id = 1, grants = 0; uint32_t done = 0, sent = 0;
    for (uint32_t step = 0; done < 60; ++step) {
        assert(step < 20000);
        while (sent < 60 && rnd(3) == 0) {
            const uint32_t q = sent % SLOTS, n = rnd(4) ? 1 + rnd(400) : 1 + rnd(3500);
            for (uint32_t i = 0; i < 4096; ++i) toks[q][i] = 7000u * sent + i;   /* no shared prefixes */
            if (reqs[q].state && reqs[q].state != REQ_STATE_FINISHED) break;
            if (sched_submit_req(&sched, id, toks[q], n, 1 + rnd(40), 6) < 0) break;
            ++id; ++sent;
        }
        if (!sched_build_batch(&sched, &batch)) continue;
        check_batch(credit, batch.n_decode_reqs && mixed ? mixed : 1024);
        grants += batch.n_prefill_reqs;
        const uint32_t n = batch.n_decode_reqs + batch.n_prefill_reqs;
        for (uint32_t i = 0; i < n; ++i) {
            const uint32_t sl = batch.req_slots[i];
            const int st = sched_step_complete(&sched, sl, reqs[sl].state == REQ_STATE_DECODING ? 1 + rnd(6) : 0, 0);
            if (st == (int)REQ_STATE_FINISHED) { ++done; extern void sched_reap_finished(Scheduler *, uint32_t); sched_reap_finished(&sched, sl); }
        }
    }
    return grants;
}

/* one 3,000-row prompt against a steady stream of 1,000-row prompts, 1,024 rows a step: steps until it is done */
static uint32_t long_prompt(uint32_t credit) {
    setup(); sched_prefill_short = credit; sched_decode_cap = 96; sched_mixed_budget = 0; sched_max_run = 0;
    assert(sched_submit_req(&sched, 1, toks[SLOTS], 3000, 1, 6) == 0);
    for (uint32_t step = 0; step < 400; ++step) {
        for (uint32_t k = 0; k < 2; ++k) for (uint32_t r = 1; r < 8; ++r)
            if (!reqs[r].state) { for (uint32_t i = 0; i < 1000; ++i) toks[r][i] = 5000u * (step * 2 + k + 3) + i; assert(sched_submit_req(&sched, 10 + 2 * step + k, toks[r], 1000, 1, 6) >= 0); break; }
        (void)sched_build_batch(&sched, &batch);
        const uint32_t n = batch.n_decode_reqs + batch.n_prefill_reqs;
        for (uint32_t i = 0; i < n; ++i) {
            const uint32_t sl = batch.req_slots[i];
            const int st = sched_step_complete(&sched, sl, reqs[sl].state == REQ_STATE_DECODING ? 1 : 0, 0);
            if (st == (int)REQ_STATE_FINISHED) { extern void sched_reap_finished(Scheduler *, uint32_t); sched_reap_finished(&sched, sl); if (!sl) return step; }
        }
    }
    return 400;
}

int main(void) {
    uint64_t g = 0; uint32_t loads = 0;
    for (uint32_t seed = 1; seed <= 40; ++seed)
        for (uint32_t c = 0; c < 4; ++c) { static const uint32_t credit[4] = {0, 1, 16, 1024}; g += random_load(credit[c], seed * 77, seed % 2 ? 0 : 512); ++loads; }
    printf("PASS: %u random loads, %llu grants as in the model\n", loads, (unsigned long long)g);
    const uint32_t off = long_prompt(0), a1 = long_prompt(1), a64 = long_prompt(64);
    printf("long prompt done after %u steps in slot order, %u with credit 64, %u with credit 1\n", off, a64, a1);
    if (!(a64 < 400 && a64 >= off && a1 >= a64)) { fprintf(stderr, "FAIL starvation order\n"); return 1; }
    puts("SCHED_SHORT_OK");
    return 0;
}
