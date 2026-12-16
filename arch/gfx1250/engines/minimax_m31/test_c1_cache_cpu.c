/*
 * test_c1_cache_cpu.c - CPU unit, oracle, and fault-injection tests for c1_cache
 *
 * Verifies:
 *   1. 4-slot LRU eviction and longest-common-prefix selection.
 *   2. Deep-branch preservation + D2D prefix copy (parent + interleaved sub-agents).
 *   3. Bit-exact software oracle across 500 randomized sequences covering:
 *      - non-128-aligned branch points
 *      - shallow backward trims (< 4096 behind source end: ds_ring wrapped, aux_ring 16384 intact -> zero 4096 clamp!)
 *      - deep backward trims (> 12288 behind source end: aux_ring 16384 wrapped -> clamps safely!)
 *      - child aux_valid_lo / ds_ring_lo inheritance (never claims uncopied rows!)
 *      - verify-8 rollback aux_valid_lo tracking
 *      - in-place shallow rollbacks shorter/longer than source
 *   4. Mid-prefill error / cancellation safety (no slot ever left with a wrong length).
 *   5. Non-blocking Linux poll() disconnect detection via socketpair.
 */
#define _GNU_SOURCE
#include "c1_cache.h"
#include "dspark_host.h"

#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

static uint32_t rng_next(uint64_t *st) {
    uint64_t x = *st;
    x ^= x >> 12;
    x ^= x << 25;
    x ^= x >> 27;
    *st = x;
    return (uint32_t)((x * 2685821657736338717ULL) >> 32);
}

/* Deterministic token-position hash representing exact computed KV/IK/AUX/DS state
 * for prompt[0..pos] (depends on entire causal prefix via running hash!). */
static uint64_t causal_hash_step(uint64_t prev_h, uint32_t tok, uint32_t pos) {
    uint64_t x = prev_h ^ ((uint64_t)tok * 0x9E3779B97F4A7C15ULL) ^ ((uint64_t)pos * 0xBF58476D1CE4E5B9ULL);
    x ^= x >> 30;
    x *= 0xBF58476D1CE4E5B9ULL;
    x ^= x >> 27;
    x *= 0x94D049BB133111EBULL;
    return x ^ (x >> 31);
}

/* Test 1: Parent + 3 interleaved sub-agents + LRU eviction */
static void test_branch_preserve_and_lru(void) {
    const uint32_t n_slots = 4u;
    const uint32_t max_seq = 200000u;
    uint32_t *storage = (uint32_t *)calloc((size_t)n_slots * max_seq, sizeof(uint32_t));
    assert(storage != NULL);

    C1Cache cache;
    assert(c1_cache_init(&cache, storage, n_slots, max_seq) == 0);

    uint32_t *parent = (uint32_t *)malloc(170000u * sizeof(uint32_t));
    uint32_t *sub = (uint32_t *)malloc(30000u * sizeof(uint32_t));
    assert(parent && sub);
    for (uint32_t i = 0; i < 170000u; i++)
        parent[i] = 100u + (i % 50000u);

    /* Request 1: parent grows to 166,000 in slot 0 */
    C1CachePlan p;
    assert(c1_cache_plan(&cache, parent, 166000u, 1, 1, &p) == 0);
    assert(p.slot == 0u && p.hit == 0u && p.copy_from_slot == C1_NO_COPY && p.computed == 166000u);
    c1_cache_begin_prefill(&cache, &p);
    c1_cache_commit_prefill(&cache, &p, parent, 166000u);
    cache.slots[0].ds_ring_valid = 166000u;

    /* Requests 2..4: 3 sub-agents sharing 25,003 tokens (non-128-aligned) with parent */
    for (uint32_t s = 1u; s <= 3u; s++) {
        memcpy(sub, parent, 25003u * sizeof(uint32_t));
        for (uint32_t i = 25003u; i < 26000u; i++)
            sub[i] = 70000u + s * 10000u + (i - 25003u);

        /* With DSpark:
         * - s==1 copies from parent slot 0 (src_valid=166000 wrapped past 25003 -> clamps hit to 21904).
         * - s==2,3 see slot 1 (src_valid=26000, aux_lo=21904 <= need_lo=21904) and copy FULL 25,003
         *   into free slots 2 and 3, preserving parent slot 0 AND sibling sub-agents! */
        assert(c1_cache_plan(&cache, sub, 26000u, 1, 1, &p) == 0);
        assert(p.slot == s);
        if (s == 1u) {
            assert(p.copy_from_slot == 0u);
            assert(p.hit == 26000u - C1_DSPARK_WINDOW);
            assert(p.copy_kv_tokens == 26000u - C1_DSPARK_WINDOW);
            assert(p.copy_aux_lo == p.copy_aux_hi); /* no stale aux copied */
            assert(p.copy_ds_lo == p.copy_ds_hi);   /* no stale ds copied */
            assert(p.keep_ds_ring_valid == 0u);
            assert(p.computed == C1_DSPARK_WINDOW);
        } else {
            assert(p.copy_from_slot >= 1u && p.copy_from_slot < s);
            assert(p.hit == 25003u);
            assert(p.copy_kv_tokens == 25003u);
            assert(p.copy_aux_lo == 26000u - C1_DSPARK_WINDOW && p.copy_aux_hi == 25003u);
            assert(p.copy_ds_lo == 26000u - C1_DSPARK_WINDOW && p.copy_ds_hi == 25003u);
            assert(p.keep_ds_ring_valid == 25003u);
            assert(p.computed == 997u);
        }

        /* Without DSpark: full non-128-aligned 25,003 prefix reused & copied! */
        C1CachePlan p_nods;
        assert(c1_cache_plan(&cache, sub, 26000u, 0, 1, &p_nods) == 0);
        assert(p_nods.slot == s && p_nods.copy_from_slot != C1_NO_COPY);
        assert(p_nods.hit == 25003u && p_nods.copy_kv_tokens == 25003u && p_nods.computed == 997u);

        c1_cache_begin_prefill(&cache, &p);
        c1_cache_commit_prefill(&cache, &p, sub, 26000u);
        cache.slots[s].ds_ring_valid = 26000u;
        cache.slots[s].ds_ring_lo = 26000u - C1_DSPARK_WINDOW;
    }

    /* Parent slot 0 must still be 100% preserved! */
    assert(cache.slots[0].valid == 166000u);

    /* Request 5: parent continues to 168,000 -> hits slot 0 in-place with full 166,000 reuse! */
    assert(c1_cache_plan(&cache, parent, 168000u, 1, 1, &p) == 0);
    assert(p.slot == 0u && p.copy_from_slot == C1_NO_COPY);
    assert(p.hit == 166000u && p.computed == 2000u && p.keep_ds_ring_valid == 166000u);
    c1_cache_begin_prefill(&cache, &p);
    c1_cache_commit_prefill(&cache, &p, parent, 168000u);
    cache.slots[0].ds_ring_valid = 168000u;
    cache.slots[0].ds_ring_lo = 168000u - C1_DSPARK_WINDOW;

    /* Request 6: sub-agent 4 branches off parent -> must evict LRU slot 1 (NOT slot 0!) */
    memcpy(sub, parent, 25003u * sizeof(uint32_t));
    for (uint32_t i = 25003u; i < 30000u; i++)
        sub[i] = 150000u + (i - 25003u);
    assert(c1_cache_plan(&cache, sub, 30000u, 1, 1, &p) == 0);
    assert(p.slot == 1u && p.copy_from_slot == 0u);
    /* Here prompt_len - lcp = 30000 - 25003 = 4997 >= 4096 -> NO clamp needed! Full 25,003 copied! */
    assert(p.hit == 25003u && p.copy_kv_tokens == 25003u && p.computed == 4997u);
    assert(p.copy_aux_lo == p.copy_aux_hi && p.copy_ds_lo == p.copy_ds_hi && p.keep_ds_ring_valid == 0u);

    free(parent);
    free(sub);
    free(storage);
    printf("PASS: test_branch_preserve_and_lru\n");
}

/* Test 2: Exact DSpark 16384-slot AUX + 4096-slot draft ring cases (backward trims, deep clamp, child bounds) */
static void test_dspark_ring_cases(void) {
    const uint32_t n_slots = 4u;
    const uint32_t max_seq = 65536u;
    uint32_t *storage = (uint32_t *)calloc((size_t)n_slots * max_seq, sizeof(uint32_t));
    uint32_t *prompt = (uint32_t *)malloc(max_seq * sizeof(uint32_t));
    uint32_t *branch = (uint32_t *)malloc(max_seq * sizeof(uint32_t));
    assert(storage && prompt && branch);

    C1Cache cache;
    assert(c1_cache_init(&cache, storage, n_slots, max_seq) == 0);
    for (uint32_t i = 0; i < max_seq; i++)
        prompt[i] = 10u + i;

    /* Case A: src_valid = 3000 <= 4096, branch at non-128-aligned 507, prompt_len = 700 */
    C1CachePlan p;
    assert(c1_cache_plan(&cache, prompt, 3000u, 1, 1, &p) == 0);
    c1_cache_begin_prefill(&cache, &p);
    c1_cache_commit_prefill(&cache, &p, prompt, 3000u);
    cache.slots[0].ds_ring_valid = 2990u;

    memcpy(branch, prompt, 507u * sizeof(uint32_t));
    for (uint32_t i = 507u; i < 700u; i++)
        branch[i] = 90000u + i;
    assert(c1_cache_plan(&cache, branch, 700u, 1, 1, &p) == 0);
    assert(p.slot == 1u && p.copy_from_slot == 0u);
    assert(p.hit == 507u && p.copy_kv_tokens == 507u);
    assert(p.copy_aux_lo == 0u && p.copy_aux_hi == 507u);
    assert(p.copy_ds_lo == 0u && p.copy_ds_hi == 507u);
    assert(p.keep_ds_ring_valid == 507u);
    assert(p.post_aux_valid_lo == 0u && p.post_ds_ring_lo == 0u);

    /* Case B: src_valid = 7000, ds_ring_valid = 6990, branch at 4205 (wrapping 4096 ds_ring!), prompt_len = 7996 */
    c1_cache_flush(&cache);
    assert(c1_cache_plan(&cache, prompt, 7000u, 1, 1, &p) == 0);
    c1_cache_begin_prefill(&cache, &p);
    c1_cache_commit_prefill(&cache, &p, prompt, 7000u);
    cache.slots[0].ds_ring_valid = 6990u;
    cache.slots[0].ds_ring_lo = 6990u - C1_DSPARK_WINDOW;

    memcpy(branch, prompt, 4205u * sizeof(uint32_t));
    for (uint32_t i = 4205u; i < 7996u; i++)
        branch[i] = 120000u + i;
    assert(c1_cache_plan(&cache, branch, 7996u, 1, 1, &p) == 0);
    assert(p.slot == 1u && p.copy_from_slot == 0u);
    assert(p.hit == 4205u && p.copy_kv_tokens == 4205u);
    /* Physical aux ring (16384) holds [0..7000) intact -> copies [0..4205) for backward-trim slack! */
    assert(p.copy_aux_lo == 0u && p.copy_aux_hi == 4205u);
    assert(p.post_aux_valid_lo == 0u);
    /* Draft KV ring (4096) copies [3900..4205) across 4096 wrap and sets post_ds_ring_lo = 3900! */
    assert(p.copy_ds_lo == 3900u && p.copy_ds_hi == 4205u);
    assert(p.keep_ds_ring_valid == 4205u && p.post_ds_ring_lo == 3900u);

    /* Case C: verify-8 rollback continuation at high position (src_valid = 20000, written_end = 20008) */
    c1_cache_flush(&cache);
    assert(c1_cache_plan(&cache, prompt, 20000u, 1, 1, &p) == 0);
    c1_cache_begin_prefill(&cache, &p);
    c1_cache_commit_prefill(&cache, &p, prompt, 20000u);
    cache.slots[0].aux_valid_lo = 20008u - C1_AUX_RING_SLOTS; /* verify-8 wrote [20000..20008) */
    cache.slots[0].ds_ring_valid = 19999u;
    cache.slots[0].ds_ring_lo = 19999u - C1_DSPARK_WINDOW;
    assert(c1_cache_plan(&cache, prompt, 20005u, 1, 1, &p) == 0);
    assert(p.slot == 0u && p.copy_from_slot == C1_NO_COPY);
    assert(p.hit == 20000u && p.keep_ds_ring_valid == 19999u && p.computed == 5u);
    assert(p.post_aux_valid_lo == 20008u - C1_AUX_RING_SLOTS);

    /* Case D: shallow backward trim < 4096 (src_valid = 50800, lcp = 50000, prompt_len = 50100, need_lo = 46004):
     * ds_ring (4096) wrapped to 46699 > 46004 -> keep_ds == 0,
     * BUT physical aux_ring (16384) holds [34416..50800) -> ZERO 4096-token target prefill clamp! */
    c1_cache_flush(&cache);
    assert(c1_cache_plan(&cache, prompt, 50800u, 1, 1, &p) == 0);
    c1_cache_begin_prefill(&cache, &p);
    c1_cache_commit_prefill(&cache, &p, prompt, 50800u);
    cache.slots[0].ds_ring_valid = 50795u;
    cache.slots[0].ds_ring_lo = 50795u - C1_DSPARK_WINDOW;
    assert(cache.slots[0].aux_valid_lo == 50800u - C1_AUX_RING_SLOTS);

    memcpy(branch, prompt, 50000u * sizeof(uint32_t));
    for (uint32_t i = 50000u; i < 50100u; i++)
        branch[i] = 150000u + i;
    /* D1: with free slots available, preserves slot 0, copies [41808..50000) aux to slot 1, computes ONLY 100! */
    assert(c1_cache_plan(&cache, branch, 50100u, 1, 1, &p) == 0);
    assert(p.slot == 1u && p.copy_from_slot == 0u);
    assert(p.hit == 50000u && p.computed == 100u);
    assert(p.keep_ds_ring_valid == 0u && p.copy_ds_lo == p.copy_ds_hi);
    assert(p.copy_aux_lo == 50000u - C1_AUX_COPY_MAX && p.copy_aux_hi == 50000u);
    assert(p.post_aux_valid_lo == 50000u - C1_AUX_COPY_MAX);

    /* Commit child into slot 1, then verify Case F (child bound safety!):
     * child ONLY holds aux in [41808..50100), NOT [33716..41808)!
     * A follow-up turn trimming back to prompt_len = 45100 (need_lo = 41004 < 41808) MUST clamp on slot 1! */
    c1_cache_begin_prefill(&cache, &p);
    c1_cache_commit_prefill(&cache, &p, branch, 50100u);
    assert(cache.slots[1].aux_valid_lo == 50000u - C1_AUX_COPY_MAX);
    /* Temporarily invalidate slot 0 so only child slot 1 can match */
    C1CacheSlot saved_slot0 = cache.slots[0];
    cache.slots[0].valid = 0u;
    memcpy(branch, prompt, 45000u * sizeof(uint32_t));
    for (uint32_t i = 45000u; i < 45100u; i++)
        branch[i] = 175000u + i;
    assert(c1_cache_plan(&cache, branch, 45100u, 1, 1, &p) == 0);
    assert(p.hit == 45100u - C1_DSPARK_WINDOW && p.computed == C1_DSPARK_WINDOW && p.keep_ds_ring_valid == 0u);
    cache.slots[0] = saved_slot0;

    /* D2: with all 4 slots occupied, shallow backward trim reuses slot 0 in-place with ZERO 4096 clamp! */
    for (uint32_t s = 1u; s < n_slots; s++) {
        cache.slots[s].valid = 100u;
        cache.slots[s].aux_valid_lo = 0u;
        cache.slots[s].tokens[0] = 199000u + s;
    }
    memcpy(branch, prompt, 50000u * sizeof(uint32_t));
    for (uint32_t i = 50000u; i < 50100u; i++)
        branch[i] = 150000u + i;
    assert(c1_cache_plan(&cache, branch, 50100u, 1, 1, &p) == 0);
    assert(p.slot == 0u && p.copy_from_slot == C1_NO_COPY);
    assert(p.hit == 50000u && p.computed == 100u && p.keep_ds_ring_valid == 0u);
    assert(p.post_aux_valid_lo == 50800u - C1_AUX_RING_SLOTS);

    /* Case E: deep backward trim past 16384 physical aux ring (src_valid = 60000 -> aux_lo = 43616,
     * prompt_len = 45100 -> need_lo = 41004 < 43616) MUST still clamp to need_lo (computed == 4096)! */
    c1_cache_flush(&cache);
    assert(c1_cache_plan(&cache, prompt, 60000u, 1, 1, &p) == 0);
    c1_cache_begin_prefill(&cache, &p);
    c1_cache_commit_prefill(&cache, &p, prompt, 60000u);
    cache.slots[0].ds_ring_valid = 60000u;
    cache.slots[0].ds_ring_lo = 60000u - C1_DSPARK_WINDOW;
    memcpy(branch, prompt, 45000u * sizeof(uint32_t));
    for (uint32_t i = 45000u; i < 45100u; i++)
        branch[i] = 188000u + i;
    assert(c1_cache_plan(&cache, branch, 45100u, 1, 1, &p) == 0);
    assert(p.hit == 45100u - C1_DSPARK_WINDOW && p.computed == C1_DSPARK_WINDOW && p.keep_ds_ring_valid == 0u);

    free(branch);
    free(prompt);
    free(storage);
    printf("PASS: test_dspark_ring_cases\n");
}

/* Test 3: 500-request randomized full-state oracle (KV, IK, 16384 AUX ring, 4096 DS ring) */
static void test_randomized_full_state_oracle(void) {
    const uint32_t n_slots = 4u;
    const uint32_t max_seq = 40960u;
    const uint32_t W = C1_DSPARK_WINDOW;
    const uint32_t AUX_W = C1_AUX_RING_SLOTS;

    uint32_t *storage = (uint32_t *)calloc((size_t)n_slots * max_seq, sizeof(uint32_t));
    uint64_t *kv_mem = (uint64_t *)calloc((size_t)n_slots * max_seq, sizeof(uint64_t));
    uint64_t *ik_mem = (uint64_t *)calloc((size_t)n_slots * max_seq, sizeof(uint64_t));
    uint64_t *aux_mem = (uint64_t *)calloc((size_t)n_slots * AUX_W, sizeof(uint64_t));
    uint64_t *ds_mem = (uint64_t *)calloc((size_t)n_slots * W, sizeof(uint64_t));
    uint32_t *prompt = (uint32_t *)malloc(max_seq * sizeof(uint32_t));
    uint32_t *trajs[6];
    uint32_t traj_lens[6];
    for (int t = 0; t < 6; t++) {
        trajs[t] = (uint32_t *)malloc(max_seq * sizeof(uint32_t));
        traj_lens[t] = 0u;
    }
    assert(storage && kv_mem && ik_mem && aux_mem && ds_mem && prompt);

    C1Cache cache;
    assert(c1_cache_init(&cache, storage, n_slots, max_seq) == 0);

    DsparkState ds_st;
    dspark_state_init(&ds_st, max_seq, 200020u, DSPARK_DEFAULT_POLL_LIMIT);

    uint64_t rng = 0x123456789ABCDEF0ULL;
    /* Seed a shared base system prompt of 2503 tokens (non-128-aligned) */
    uint32_t base_prompt[3000];
    for (uint32_t i = 0; i < 3000u; i++)
        base_prompt[i] = 1u + (rng_next(&rng) % 50000u);

    uint64_t total_copies = 0, total_clamps = 0, total_aborts = 0, total_reproj_saved = 0;

    for (uint32_t step = 0u; step < 500u; step++) {
        uint32_t mode = rng_next(&rng) % 100u;
        uint32_t prompt_len = 0u;

        if (mode < 3u) {
            /* Flush cache occasionally */
            c1_cache_flush(&cache);
            dspark_state_reset(&ds_st);
            memset(kv_mem, 0xCC, (size_t)n_slots * max_seq * sizeof(uint64_t));
            memset(ik_mem, 0xCC, (size_t)n_slots * max_seq * sizeof(uint64_t));
            memset(aux_mem, 0xCC, (size_t)n_slots * AUX_W * sizeof(uint64_t));
            memset(ds_mem, 0xCC, (size_t)n_slots * W * sizeof(uint64_t));
            continue;
        }

        int tid = (int)(rng_next(&rng) % 6u);
        if (traj_lens[tid] == 0u || mode < 20u) {
            /* New branch off shared base or another existing trajectory */
            uint32_t shared = 0u;
            if (mode < 12u) {
                shared = 1u + (rng_next(&rng) % 2999u);
                memcpy(prompt, base_prompt, shared * sizeof(uint32_t));
            } else {
                int parent_tid = (int)(rng_next(&rng) % 6u);
                if (traj_lens[parent_tid] > 20u) {
                    shared = 1u + (rng_next(&rng) % (traj_lens[parent_tid] - 1u));
                    memcpy(prompt, trajs[parent_tid], shared * sizeof(uint32_t));
                } else {
                    shared = 1u + (rng_next(&rng) % 2000u);
                    memcpy(prompt, base_prompt, shared * sizeof(uint32_t));
                }
            }
            uint32_t extra = 1u + (rng_next(&rng) % 9000u);
            prompt_len = shared + extra;
            if (prompt_len >= max_seq - 64u)
                prompt_len = max_seq - 64u;
            for (uint32_t i = shared; i < prompt_len; i++)
                prompt[i] = 1u + (rng_next(&rng) % 100000u);
        } else if (mode < 72u) {
            /* Continue existing trajectory */
            uint32_t cur = traj_lens[tid];
            uint32_t add = 1u + (rng_next(&rng) % 6000u);
            if (cur + add >= max_seq - 64u) {
                cur = 100u + (rng_next(&rng) % 2500u);
                memcpy(prompt, base_prompt, cur * sizeof(uint32_t));
                add = 100u + (rng_next(&rng) % 500u);
            } else {
                memcpy(prompt, trajs[tid], cur * sizeof(uint32_t));
            }
            prompt_len = cur + add;
            for (uint32_t i = cur; i < prompt_len; i++)
                prompt[i] = 1u + (rng_next(&rng) % 100000u);
        } else {
            /* Shallow or medium backward trim on existing trajectory (exercises 16384 aux reprojection!) */
            uint32_t cur = traj_lens[tid];
            uint32_t max_back = (mode < 90u) ? 3500u : 18000u;
            uint32_t span = (cur > 10u) ? ((cur - 1u < max_back) ? (cur - 1u) : max_back) : 1u;
            uint32_t cut = (cur > 10u) ? (cur - 1u - (rng_next(&rng) % span)) : 1u;
            memcpy(prompt, trajs[tid], cut * sizeof(uint32_t));
            uint32_t add = 1u + (rng_next(&rng) % 600u);
            prompt_len = cut + add;
            if (prompt_len >= max_seq - 64u)
                prompt_len = max_seq - 64u;
            for (uint32_t i = cut; i < prompt_len; i++)
                prompt[i] = 1u + (rng_next(&rng) % 100000u);
        }

        C1CachePlan plan;
        assert(c1_cache_plan(&cache, prompt, prompt_len, 1, 1, &plan) == 0);
        assert(plan.hit < prompt_len);
        assert(plan.computed == prompt_len - plan.hit);

        /* Randomly inject mid-prefill abort 8% of the time */
        if ((rng_next(&rng) % 100u) < 8u) {
            uint32_t saved_valid[C1_MAX_CACHE_SLOTS];
            for (uint32_t s = 0; s < n_slots; s++)
                saved_valid[s] = cache.slots[s].valid;
            c1_cache_begin_prefill(&cache, &plan);
            /* Simulate partial corruption of target slot during aborted prefill */
            memset(kv_mem + (size_t)plan.slot * max_seq, 0xEE, max_seq * sizeof(uint64_t));
            memset(aux_mem + (size_t)plan.slot * AUX_W, 0xEE, AUX_W * sizeof(uint64_t));
            c1_cache_abort_prefill(&cache, plan.slot);
            assert(cache.slots[plan.slot].valid == 0u);
            assert(cache.slots[plan.slot].in_prefill == 0u);
            /* Every other slot must be completely untouched! */
            for (uint32_t s = 0; s < n_slots; s++) {
                if (s != plan.slot)
                    assert(cache.slots[s].valid == saved_valid[s]);
            }
            total_aborts++;
            continue;
        }

        c1_cache_begin_prefill(&cache, &plan);

        uint64_t *dst_kv = kv_mem + (size_t)plan.slot * max_seq;
        uint64_t *dst_ik = ik_mem + (size_t)plan.slot * max_seq;
        uint64_t *dst_aux = aux_mem + (size_t)plan.slot * AUX_W;
        uint64_t *dst_ds = ds_mem + (size_t)plan.slot * W;

        /* Execute exact GPU D2D copy semantics */
        if (plan.copy_from_slot != C1_NO_COPY) {
            total_copies++;
            assert(plan.copy_from_slot != plan.slot);
            const uint64_t *src_kv = kv_mem + (size_t)plan.copy_from_slot * max_seq;
            const uint64_t *src_ik = ik_mem + (size_t)plan.copy_from_slot * max_seq;
            const uint64_t *src_aux = aux_mem + (size_t)plan.copy_from_slot * AUX_W;
            const uint64_t *src_ds = ds_mem + (size_t)plan.copy_from_slot * W;

            /* Poison destination before copy to catch any missing copied row! */
            memset(dst_kv, 0xDD, max_seq * sizeof(uint64_t));
            memset(dst_ik, 0xDD, max_seq * sizeof(uint64_t));
            memset(dst_aux, 0xDD, AUX_W * sizeof(uint64_t));
            memset(dst_ds, 0xDD, W * sizeof(uint64_t));

            for (uint32_t i = 0; i < plan.copy_kv_tokens; i++) {
                dst_kv[i] = src_kv[i];
                dst_ik[i] = src_ik[i];
            }
            for (uint32_t pos = plan.copy_aux_lo; pos < plan.copy_aux_hi; pos++)
                dst_aux[pos & (AUX_W - 1u)] = src_aux[pos & (AUX_W - 1u)];
            for (uint32_t pos = plan.copy_ds_lo; pos < plan.copy_ds_hi; pos++)
                dst_ds[pos & (W - 1u)] = src_ds[pos & (W - 1u)];
        } else if (plan.hit == 0u) {
            memset(dst_kv, 0xBB, max_seq * sizeof(uint64_t));
            memset(dst_ik, 0xBB, max_seq * sizeof(uint64_t));
            memset(dst_aux, 0xBB, AUX_W * sizeof(uint64_t));
            memset(dst_ds, 0xBB, W * sizeof(uint64_t));
        }

        uint32_t win_lo = (prompt_len > W) ? (prompt_len - W) : 0u;
        if (plan.hit > 0u && plan.computed == W)
            total_clamps++;
        if (plan.hit > win_lo && plan.keep_ds_ring_valid == 0u)
            total_reproj_saved++;

        /* Execute prefill for [plan.hit .. prompt_len):
         * causal state at pos depends on previously stored dst_kv[pos-1]! */
        for (uint32_t pos = plan.hit; pos < prompt_len; pos++) {
            uint64_t prev_h = (pos == 0u) ? 0x1122334455667788ULL : dst_kv[pos - 1u];
            uint64_t h = causal_hash_step(prev_h, prompt[pos], pos);
            dst_kv[pos] = h;
            dst_ik[pos] = h ^ 0xA5A5A5A5A5A5A5A5ULL;
            dst_aux[pos & (AUX_W - 1u)] = h ^ 0x5A5A5A5A5A5A5A5AULL;
        }

        c1_cache_commit_prefill(&cache, &plan, prompt, prompt_len);

        /* Run dspark_on_prefill_done + simulated draft ctx projection into dst_ds */
        ds_st.ring_valid = plan.keep_ds_ring_valid;
        ds_st.pending_ctx_start = 0u;
        ds_st.pending_ctx_count = 0u;
        dspark_on_prefill_done(&ds_st, plan.hit, prompt_len);

        if (ds_st.pending_ctx_count > 0u) {
            assert(ds_st.pending_ctx_count <= W);
            for (uint32_t r = 0; r < ds_st.pending_ctx_count; r++) {
                uint32_t pos = ds_st.pending_ctx_start + r;
                /* Draft KV ring row is projected directly from 16384-slot dst_aux[pos & 16383]! */
                dst_ds[pos & (W - 1u)] = dst_aux[pos & (AUX_W - 1u)] ^ 0xF0F0F0F0F0F0F0F0ULL;
            }
            ds_st.ring_valid = ds_st.pending_ctx_start + ds_st.pending_ctx_count;
            ds_st.pending_ctx_count = 0u;
        }

        /* ORACLE CHECK: Compare ALL target KV, IK, 16384 AUX ring, and 4096 DS ring entries
         * against a FRESH PREFILL FROM POSITION 0! */
        uint64_t ref_h = 0x1122334455667788ULL;
        uint32_t aux_lo = cache.slots[plan.slot].aux_valid_lo;
        assert(aux_lo <= prompt_len);
        assert(prompt_len - aux_lo <= AUX_W);
        for (uint32_t pos = 0; pos < prompt_len; pos++) {
            ref_h = causal_hash_step(ref_h, prompt[pos], pos);
            assert(dst_kv[pos] == ref_h);
            assert(dst_ik[pos] == (ref_h ^ 0xA5A5A5A5A5A5A5A5ULL));
            if (pos >= aux_lo) {
                /* Physical 16384 AUX ring MUST match fresh prefill for EVERY row >= aux_valid_lo! */
                assert(dst_aux[pos & (AUX_W - 1u)] == (ref_h ^ 0x5A5A5A5A5A5A5A5AULL));
            }
            if (pos >= win_lo) {
                /* Draft KV ring MUST match fresh prefill bit-for-bit across full 4096 window! */
                assert(dst_ds[pos & (W - 1u)] == ((ref_h ^ 0x5A5A5A5A5A5A5A5AULL) ^ 0xF0F0F0F0F0F0F0F0ULL));
            }
        }

        /* Simulate 0..3 verify-8 decode steps (with random tau in 0..7 and rollback!) */
        uint32_t valid = prompt_len;
        uint32_t dec_rounds = rng_next(&rng) % 4u;
        for (uint32_t d = 0; d < dec_rounds && valid + 8u < max_seq; d++) {
            uint32_t base_pos = valid;
            uint32_t tau = rng_next(&rng) % 8u; /* 0..7 accepted drafts */
            /* verify_8 writes all 8 rows into KV, IK, and 16384-slot AUX ring */
            for (uint32_t r = 0; r < 8u; r++) {
                uint32_t pos = base_pos + r;
                uint32_t tok = 1u + (rng_next(&rng) % 50000u);
                if (r <= tau)
                    cache.slots[plan.slot].tokens[pos] = tok;
                uint64_t h = causal_hash_step(dst_kv[pos - 1u], tok, pos);
                dst_kv[pos] = h;
                dst_ik[pos] = h ^ 0xA5A5A5A5A5A5A5A5ULL;
                dst_aux[pos & (AUX_W - 1u)] = h ^ 0x5A5A5A5A5A5A5A5AULL;
            }
            uint32_t written_end = base_pos + 8u;
            if (written_end > AUX_W) {
                uint32_t wlo = written_end - AUX_W;
                if (wlo > cache.slots[plan.slot].aux_valid_lo)
                    cache.slots[plan.slot].aux_valid_lo = wlo;
            }
            valid = base_pos + tau + 1u;
            /* Project only accepted [base_pos .. valid) on next step (or leave pending on last round) */
            if (d + 1u < dec_rounds) {
                for (uint32_t pos = base_pos; pos < valid; pos++)
                    dst_ds[pos & (W - 1u)] = dst_aux[pos & (AUX_W - 1u)] ^ 0xF0F0F0F0F0F0F0F0ULL;
                ds_st.ring_valid = valid;
            }
        }
        cache.slots[plan.slot].valid = valid;
        cache.slots[plan.slot].ds_ring_valid = ds_st.ring_valid;
        if (ds_st.ring_valid > W) {
            uint32_t dlo = ds_st.ring_valid - W;
            if (dlo > cache.slots[plan.slot].ds_ring_lo)
                cache.slots[plan.slot].ds_ring_lo = dlo;
        }

        memcpy(trajs[tid], cache.slots[plan.slot].tokens, valid * sizeof(uint32_t));
        traj_lens[tid] = valid;
    }

    for (int t = 0; t < 6; t++)
        free(trajs[t]);
    free(prompt);
    free(ds_mem);
    free(aux_mem);
    free(ik_mem);
    free(kv_mem);
    free(storage);
    printf("PASS: test_randomized_full_state_oracle (500 steps, copies=%llu, reproj_saved=%llu, clamps=%llu, aborts=%llu)\n",
           (unsigned long long)total_copies, (unsigned long long)total_reproj_saved,
           (unsigned long long)total_clamps, (unsigned long long)total_aborts);
    assert(total_copies > 20u);
    assert(total_reproj_saved > 5u);
    assert(total_aborts > 10u);
}

/* Test 4: Socket disconnect detection via c1_fd_cancelled */
static void test_fd_cancelled(void) {
    assert(c1_fd_cancelled(-1) == 0);
    int sv[2];
    assert(socketpair(AF_UNIX, SOCK_STREAM, 0, sv) == 0);
    assert(c1_fd_cancelled(sv[0]) == 0);
    close(sv[1]);
    assert(c1_fd_cancelled(sv[0]) == 1);
    close(sv[0]);
    printf("PASS: test_fd_cancelled\n");
}

int main(void) {
    test_branch_preserve_and_lru();
    test_dspark_ring_cases();
    test_randomized_full_state_oracle();
    test_fd_cancelled();
    printf("ALL C1 CACHE CPU TESTS PASSED\n");
    return 0;
}
