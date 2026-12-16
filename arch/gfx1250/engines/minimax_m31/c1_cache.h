/*
 * c1_cache.h - Multi-slot full-KV prefix cache manager for single-request serving
 *
 * Manages 1..C1_MAX_CACHE_SLOTS full 1M-token KV/index/aux/draft-ring slots
 * with LRU eviction, longest-common-prefix selection, deep-branch preservation,
 * GPU D2D prefix copy (k_prefix_copy), and transactional prefill commit/abort.
 *
 * Freestanding C11 (zero libc dependencies).
 */
#ifndef MINIMAX_C1_CACHE_H
#define MINIMAX_C1_CACHE_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    C1_MAX_CACHE_SLOTS = 8u,
    C1_DEFAULT_CACHE_SLOTS = 4u,
    C1_NO_COPY = 0xFFFFFFFFu,
    C1_PREFILL_CANCELLED = 0xFFFFFFFFu,
    C1_BRANCH_TAIL_THRESHOLD = 2048u,
    C1_DSPARK_WINDOW = 4096u,
    C1_AUX_RING_SLOTS = 16384u,
    C1_AUX_RING_MASK = 16383u,
    C1_AUX_COPY_MAX = 8192u,
    C1_KV_COPY_CHUNK = 1024u,
    C1_DS_COPY_CHUNK = 256u,
    C1_AUX_ROWS_PER_TOK = 240u, /* 5 taps * 6144 BF16 * 2 B / 256 B = 240 */
};

typedef struct {
    uint32_t *tokens;
    uint32_t valid;
    uint32_t aux_valid_lo;
    uint32_t ds_ring_lo;
    uint32_t ds_ring_valid;
    uint32_t ds_pending_ctx_start;
    uint32_t ds_pending_ctx_count;
    uint32_t in_prefill;
    uint64_t last_used;
} C1CacheSlot;

typedef struct {
    uint32_t n_slots;
    uint32_t max_seq;
    uint32_t active_slot;
    uint64_t clock;
    C1CacheSlot slots[C1_MAX_CACHE_SLOTS];
} C1Cache;

typedef struct {
    uint32_t slot;               /* target slot to execute on */
    uint32_t hit;                /* reused tokens skipped by prefill */
    uint32_t computed;           /* prompt_len - hit tokens computed by prefill */
    uint32_t copy_from_slot;     /* source slot for D2D copy, or C1_NO_COPY */
    uint32_t copy_kv_tokens;     /* target K/V/IK tokens to copy (0 if C1_NO_COPY) */
    uint32_t copy_aux_lo;        /* inclusive logical token start for aux ring copy */
    uint32_t copy_aux_hi;        /* exclusive logical token end for aux ring copy */
    uint32_t copy_ds_lo;         /* inclusive logical token start for draft ring copy */
    uint32_t copy_ds_hi;         /* exclusive logical token end for draft ring copy */
    uint32_t keep_ds_ring_valid; /* exact ds_ring_valid after copy / before prefill_done */
    uint32_t post_aux_valid_lo;  /* exact aux_valid_lo to record when prefill commits */
    uint32_t post_ds_ring_lo;    /* exact ds_ring_lo to record when prefill commits */
    int switched;                /* 1 if target slot != current active_slot */
} C1CachePlan;

/* Initialize cache using caller-provided token storage of length n_slots * max_seq u32s. */
int c1_cache_init(C1Cache *c, uint32_t *token_storage, uint32_t n_slots, uint32_t max_seq);

/* Pure read-only planner: selects slot, reusable prefix, D2D copy ranges, and draft
 * ring validity without mutating cache state. Leaves at least 1 token to compute. */
int c1_cache_plan(const C1Cache *c, const uint32_t *prompt, uint32_t prompt_len,
                  int has_dspark, int allow_d2d_copy, C1CachePlan *out);

/* Begin prefill transaction on plan->slot. Immediately clears plan->slot's valid length
 * before any GPU writes occur so an error or cancellation mid-prefill can never leave
 * the slot claiming an invalid length. Source slot (if copying) is untouched. */
void c1_cache_begin_prefill(C1Cache *c, const C1CachePlan *plan);

/* Commit a completed prefill on plan->slot, storing prompt tokens and exact lengths. */
void c1_cache_commit_prefill(C1Cache *c, const C1CachePlan *plan,
                             const uint32_t *prompt, uint32_t prompt_len);

/* Abort an interrupted or failed prefill on slot, resetting it cleanly to empty. */
void c1_cache_abort_prefill(C1Cache *c, uint32_t slot);

/* Reset all slots (POST /flush_cache). */
void c1_cache_flush(C1Cache *c);

/* Non-blocking Linux poll() check: returns 1 if client socket disconnected/errored. */
int c1_fd_cancelled(int fd);

/* Switch active GPU KV/index/aux/draft-ring slot across all 3 streams (1-row, 8-row,
 * chunk prefill) and DSpark draft IBs. Returns 0 on success. */
int c1_kv_select_slot(uint32_t slot);

/* Execute D2D prefix copy on all GPUs for plan (target K/V/IK, plus optional aux ring
 * and draft KV ring segments) in a single GPU sync. Returns 0 on success. */
int c1_kv_copy_prefix_gpu(const C1CachePlan *plan);

#ifdef __cplusplus
}
#endif

#endif /* MINIMAX_C1_CACHE_H */
