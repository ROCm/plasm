/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * CPU-only verification of the prompt cache frontier fixes:
 *  1. dsv41_serve_init2 grows radix_nodes power-of-two >= pool_pages (no 524288 cap).
 *  2. >524,288 cached pages (600,000 distinct 16-token pages) insert with 0 failed inserts
 *     and match exact full/SWA page IDs past the old 524,288 limit.
 *  3. Non-power-of-two pool_pages (600,000) rounds up to 1,048,576 nodes (hash 2x).
 *  4. Node-exhaustion OOM accurately increments radix_insert_fails.
 *  5. Clear error on impossible pool_pages overflow (> 2^30).
 *  6. Exact per-rank KV VRAM sum for pages=2097152, swa_pages=131072, slots=256.
 */
#define _POSIX_C_SOURCE 200809L
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "dsv41_serve.h"
#include "../engine/dsv41_kvmem.h"

extern void     kv_pool_init(void *pool, uint32_t cap, void *arena);
extern int32_t  kv_pool_alloc(void *pool);
extern void     kv_pool_release(void *pool, uint32_t pid);
extern int32_t  radix_init(void *tree, uint32_t max_nodes, uint32_t hash_cap,
                           void *arena, void *full_pool, void *swa_pool);
extern uint32_t radix_match_prefix(void *tree, const uint32_t *tok, uint32_t n_tok,
                                   uint32_t *out_full, uint32_t *out_swa, uint32_t *out_last);
extern int32_t  radix_insert(void *tree, const uint32_t *tok, uint32_t n_tok,
                             const uint32_t *full_p, const uint32_t *swa_p);
extern uint64_t radix_insert_fails;

#define CHECK(cond, ...) do { \
    if (!(cond)) { \
        fprintf(stderr, "FAIL: " __VA_ARGS__); \
        fputc('\n', stderr); \
        return 1; \
    } \
} while (0)

static void free_serve_arenas(Dsv41Serve *s) {
    free(s->full_arena);
    free(s->swa_arena);
    free(s->tree_arena);
    free(s->meta);
    free(s->tiles);
    free(s->q_off);
    free(s->seq_lens);
}

int main(void) {
    /* 1. Exact KV VRAM sum check for pages=2097152, swa_pages=131072, slots=256 (max_reqs=64) */
    const uint64_t kv_bytes = dsv41_kvmem_bytes(2097152u, 131072u, 256u);
    CHECK(kv_bytes == 97614036992ULL,
          "kvmem bytes expected 97614036992, got %llu", (unsigned long long)kv_bytes);

    /* Minimal dummy config and block tables for dsv41_serve_init2 */
    static uint32_t bt_full[64], bt_swa[64];
    Dsv41TextConfig cfg;
    memset(&cfg, 0, sizeof cfg);
    cfg.rot_rows = 1048576u;

    /* 2. Full target pool_pages=2097152, swa_pages=131072 -> radix_nodes == 2097152 */
    static Dsv41Serve sv;
    const char *why = NULL;
    int rc = dsv41_serve_init2(&sv, NULL, NULL, &cfg, 1u, 64u, 2097152u, 131072u,
                               bt_full, bt_swa, 1u, &why);
    CHECK(rc == 0, "dsv41_serve_init2(2097152, 131072) failed: %s", why ? why : "null");

    uint32_t rn_max = 0, rn_free = 0, rn_live = 0;
    uint64_t rn_fail = 99;
    dsv41_serve_radix_stats(&sv, &rn_max, &rn_free, &rn_live, &rn_fail);
    CHECK(rn_max == 2097152u, "radix_nodes expected 2097152, got %u", rn_max);
    CHECK(rn_free == 2097152u, "free_nodes expected 2097152, got %u", rn_free);
    CHECK(rn_live == 0u, "live_nodes expected 0, got %u", rn_live);
    CHECK(rn_fail == 0u, "failed_inserts expected 0, got %llu", (unsigned long long)rn_fail);

    /* 3. Insert 600,000 distinct 16-token pages (> 524,288.) across 150 sequences x 4,000 pages */
    const uint32_t N_SEQS = 150u;
    const uint32_t SEQ_PAGES = 4000u;
    const uint32_t TOTAL_PAGES = N_SEQS * SEQ_PAGES; /* 600,000 > 524,288 */
    uint32_t *tok = malloc((size_t)SEQ_PAGES * 16u * sizeof(uint32_t));
    uint32_t *pf  = malloc((size_t)SEQ_PAGES * sizeof(uint32_t));
    uint32_t *ps  = malloc((size_t)SEQ_PAGES * sizeof(uint32_t));
    uint32_t *mf  = malloc((size_t)SEQ_PAGES * sizeof(uint32_t));
    uint32_t *ms  = malloc((size_t)SEQ_PAGES * sizeof(uint32_t));
    CHECK(tok && pf && ps && mf && ms, "test buffer alloc");

    uint32_t last_seq_first_pid = 0, last_seq_last_pid = 0, last_seq_last_swa = 0;
    for (uint32_t s = 0; s < N_SEQS; ++s) {
        const uint32_t k0 = SEQ_PAGES - 16u; /* live SWA window at tail */
        for (uint32_t p = 0; p < SEQ_PAGES; ++p) {
            int32_t a = kv_pool_alloc(sv.full_pool);
            CHECK(a >= 0, "kv_pool_alloc full failed at seq=%u page=%u", s, p);
            pf[p] = (uint32_t)a;
            if (p >= k0) {
                int32_t b = kv_pool_alloc(sv.swa_pool);
                CHECK(b >= 0, "kv_pool_alloc swa failed at seq=%u page=%u", s, p);
                ps[p] = (uint32_t)b;
            } else {
                ps[p] = 0xFFFFFFFFu;
            }
            for (uint32_t k = 0; k < 16u; ++k)
                tok[p * 16u + k] = (s + 1u) * 2654435761u + (p * 16u + k) * 40503u;
        }
        int32_t leaf = radix_insert(sv.tree, tok, SEQ_PAGES * 16u, pf, ps);
        CHECK(leaf >= 0, "radix_insert failed at seq=%u (inserted %u pages)", s, s * SEQ_PAGES);
        if (s == N_SEQS - 1u) {
            last_seq_first_pid = pf[0];
            last_seq_last_pid  = pf[SEQ_PAGES - 1u];
            last_seq_last_swa  = ps[SEQ_PAGES - 1u];
        }
        for (uint32_t p = 0; p < SEQ_PAGES; ++p) {
            kv_pool_release(sv.full_pool, pf[p]);
            if (ps[p] != 0xFFFFFFFFu) kv_pool_release(sv.swa_pool, ps[p]);
        }
    }

    dsv41_serve_radix_stats(&sv, &rn_max, &rn_free, &rn_live, &rn_fail);
    CHECK(rn_fail == 0u, "expected 0 failed inserts after 600k pages, got %llu", (unsigned long long)rn_fail);
    CHECK(rn_live == TOTAL_PAGES, "live_nodes expected %u, got %u", TOTAL_PAGES, rn_live);
    CHECK(rn_free == 2097152u - TOTAL_PAGES, "free_nodes expected %u, got %u", 2097152u - TOTAL_PAGES, rn_free);

    /* Match the final sequence (inserted entirely past page 596,000 > 524,288) */
    uint32_t last_node = 0xFFFFFFFFu;
    uint32_t hit = radix_match_prefix(sv.tree, tok, SEQ_PAGES * 16u, mf, ms, &last_node);
    CHECK(hit == SEQ_PAGES, "expected %u matched pages past 524288, got %u", SEQ_PAGES, hit);
    CHECK(mf[0] == last_seq_first_pid && mf[SEQ_PAGES - 1u] == last_seq_last_pid &&
          ms[SEQ_PAGES - 1u] == last_seq_last_swa,
          "matched pid mismatch on post-524288 sequence");

    free_serve_arenas(&sv);

    /* 4. Non-power-of-two pool_pages=600000 -> radix_nodes == 1048576 */
    rc = dsv41_serve_init2(&sv, NULL, NULL, &cfg, 1u, 64u, 600000u, 131072u,
                           bt_full, bt_swa, 1u, &why);
    CHECK(rc == 0, "dsv41_serve_init2(600000, 131072) failed: %s", why ? why : "null");
    dsv41_serve_radix_stats(&sv, &rn_max, &rn_free, &rn_live, &rn_fail);
    CHECK(rn_max == 1048576u && rn_free == 1048576u && rn_fail == 0u,
          "non-pow2 expected 1048576, got max=%u free=%u fail=%llu",
          rn_max, rn_free, (unsigned long long)rn_fail);
    free_serve_arenas(&sv);

    /* 5. Overflow guard (> 2^30 pool_pages) returns clear error */
    rc = dsv41_serve_init2(&sv, NULL, NULL, &cfg, 1u, 64u, (1u << 30) + 1u, 131072u,
                           bt_full, bt_swa, 1u, &why);
    CHECK(rc == -2 && why && strstr(why, "radix"),
          "expected radix overflow error, got rc=%d why=%s", rc, why ? why : "null");

    /* 6. Node-exhaustion OOM accurately increments radix_insert_fails */
    uint64_t tiny_fp[8], tiny_tree[16];
    void *fp_a = calloc(1, (128u + 64u) * 6u);
    void *tr_a = calloc(1, 64u * 132u + 128u * 16u + 64u);
    CHECK(fp_a && tr_a, "tiny alloc");
    kv_pool_init(tiny_fp, 128u, fp_a);
    CHECK(radix_init(tiny_tree, 64u, 128u, tr_a, tiny_fp, NULL) == 0, "tiny radix_init");
    CHECK(radix_insert_fails == 0u, "radix_init did not reset radix_insert_fails");
    for (uint32_t p = 0; p < 65u; ++p) {
        pf[p] = (uint32_t)kv_pool_alloc(tiny_fp);
        ps[p] = 0xFFFFFFFFu;
        for (uint32_t k = 0; k < 16u; ++k) tok[p * 16u + k] = 900000u + p * 16u + k;
    }
    int32_t oom_rc = radix_insert(tiny_tree, tok, 65u * 16u, pf, ps);
    CHECK(oom_rc == -1 && radix_insert_fails == 1u,
          "expected oom_rc=-1 and radix_insert_fails=1, got rc=%d fails=%llu",
          oom_rc, (unsigned long long)radix_insert_fails);
    free(fp_a);
    free(tr_a);
    free(tok); free(pf); free(ps); free(mf); free(ms);

    printf("RADIX_FRONTIER_OK kv_bytes=%llu pages_cached=%u radix_nodes=2097152 nonpow2=1048576 oom_fails=1\n",
           (unsigned long long)kv_bytes, TOTAL_PAGES);
    return 0;
}
