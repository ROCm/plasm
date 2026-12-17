/*
 * t4_batch.h - Freestanding T4 Multi-Sequence Serving Adapter for MiniMax M3.1
 *
 * Uses the SHARED serving/scheduler.asm, serving/paged_kv.asm, and
 * serving/radix_tree.asm (assembled with KV_PAGE_SIZE=128, KV_PAGE_SHIFT=7,
 * swa_pool=NULL) — no separate scheduler.
 *
 * Provides:
 *   - Per-row T4RowMeta[M_pad] with padded seq_slot = T4_INVALID_SLOT (-1)
 *   - Per-sequence T4ScoreTileDesc[n_tiles] (max_blocks = last valid row)
 *   - Compacted LM-head gather table T4HeadGatherEntry[n_head]
 *   - Partial-page CoW detection & copy descriptors + tail-overlap clamp
 *   - Verify-8 completion accounting (anchor+accepted commit, EOS/cap trim,
 *     bonus retained as next anchor, max_new=1, preempt/resume parity)
 *   - Retained 10 MiB draft KV ring + <=8 unprojected aux rows LRU lease pool
 *   - Single global monotonic Markov Lamport slot phase across shared inbox
 */
#ifndef MINIMAX_T4_BATCH_H
#define MINIMAX_T4_BATCH_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    T4_PAGE_SIZE = 128,
    T4_PAGE_SHIFT = 7,
    T4_MAX_REQS = 128,
    T4_TOKEN_BUDGET = 1024,
    T4_DEFAULT_MAX_PREFILL_ROWS = 128,
    T4_INVALID_SLOT = 0xFFFFFFFFu,
    T4_RADIX_NULL = 0xFFFFFFFFu,
    T4_DRAFT_K = 7,
    T4_VERIFY_ROWS = 8,
    T4_DRAFT_WINDOW = 4096,
    T4_RETAIN_AUX_MAX = 8,
    T4_MAX_SCORE_TILES = 128,
    T4_MAX_COW_OPS = 64,
    T4_MAX_EMIT_BUF = 4096,
};

#define RADIX_NULL T4_RADIX_NULL

/* Matches serving/scheduler_consts.inc REQ_STATE_* exactly */
enum {
    T4_SEQ_FREE = 0,
    T4_SEQ_WAITING = 1,
    T4_SEQ_PREFILLING = 2,
    T4_SEQ_DECODING = 3,
    T4_SEQ_FINISHED = 4,
};

/* --- Exact C mirrors of serving/serving_consts.inc & scheduler_consts.inc --- */

typedef struct {
    uint32_t *free_stack;
    uint16_t *ref_cnt;
    uint32_t num_pages;
    uint32_t free_top;
    uint32_t alloc_count;
    uint32_t _pad;
} KvPool;
_Static_assert(sizeof(KvPool) == 32, "KvPool ABI mismatch");

typedef struct {
    void *nodes;
    void *hash_tbl;
    void *tok_arena;
    uint32_t *node_free_stack;
    KvPool *full_pool;
    KvPool *swa_pool;
    uint32_t max_nodes;
    uint32_t hash_cap;
    uint32_t hash_mask;
    uint32_t node_free_top;
    uint32_t live_nodes;
    uint32_t lru_head;
    uint32_t lru_tail;
    uint32_t lru_count;
    uint64_t access_step;
    uint32_t hash_tombstones;
    uint32_t hash_entries;
    uint64_t stat_hits;
    uint64_t stat_lookups;
    uint64_t stat_evictions;
    uint64_t _pad;
} RadixTree;
_Static_assert(sizeof(RadixTree) == 128, "RadixTree ABI mismatch");

typedef struct {
    uint32_t tok_offset;
    uint32_t seq_pos;
    uint32_t req_slot;
    uint32_t tile_m;
} AttnTileDesc;
_Static_assert(sizeof(AttnTileDesc) == 16, "AttnTileDesc ABI mismatch");

typedef struct {
    void *reqs;
    uint32_t *bt_full;
    uint32_t *bt_swa;
    KvPool *full_pool;
    KvPool *swa_pool;
    RadixTree *radix;
    uint32_t max_reqs;
    uint32_t max_pages_req;
    uint32_t token_budget;
    uint32_t default_draft_b;
} SchedConfig;
_Static_assert(sizeof(SchedConfig) == 64, "SchedConfig ABI mismatch");

typedef struct {
    uint64_t req_id;
    uint32_t state;
    uint32_t slot_idx;
    uint32_t prompt_len;
    uint32_t prefill_done;
    uint32_t seq_len;
    uint32_t max_new_toks;
    uint32_t gen_toks;
    uint32_t draft_b;
    uint32_t radix_tail_node;
    uint32_t radix_hit_pages;
    uint32_t n_pages_alloc;
    uint32_t pending_toks;
    uint32_t last_tok_start;
    uint32_t flags;
    uint32_t *tok_buf_ptr;
    uint64_t admit_step;
    uint32_t draft_toks[8];
    uint32_t committed_pages;
    uint32_t _pad[3];
} SchedReq;
_Static_assert(sizeof(SchedReq) == 128, "SchedReq ABI mismatch");

typedef struct {
    uint32_t M_total;
    uint32_t M_pad16;
    uint32_t n_decode_reqs;
    uint32_t n_prefill_reqs;
    uint32_t n_decode_toks;
    uint32_t n_prefill_toks;
    uint32_t n_lmhead_toks;
    uint32_t n_attn_tiles;
    uint32_t preempted_count;
    uint32_t _pad0;
    uint64_t *tok_meta_ptr;
    AttnTileDesc *attn_tiles_ptr;
    uint32_t *q_offsets_ptr;
    uint32_t *seq_lens_ptr;
    uint32_t req_slots[T4_MAX_REQS];
    uint32_t req_tok_start[T4_MAX_REQS];
    uint32_t req_tok_count[T4_MAX_REQS];
} SchedBatch;

typedef struct {
    SchedReq *reqs;
    uint32_t *bt_full;
    uint32_t *bt_swa;
    KvPool *full_pool;
    KvPool *swa_pool;
    RadixTree *radix;
    uint32_t max_reqs;
    uint32_t max_pages_req;
    uint32_t token_budget;
    uint32_t default_draft_b;
    uint32_t n_active;
    uint32_t n_waiting;
    uint32_t n_finished_total;
    uint32_t n_preemptions;
    uint64_t step_counter;
    uint64_t stat_radix_hits;
    uint64_t stat_prefill_toks;
    uint64_t stat_decode_toks;
    uint64_t stat_swa_evicted;
    uint64_t stat_radix_commits;
} Scheduler;
_Static_assert(sizeof(Scheduler) == 128, "Scheduler ABI mismatch");

/* --- Shared assembly exports (serving/paged_kv.o, radix_tree.o, scheduler.o) --- */
extern void kv_pool_init(KvPool *pool, uint32_t num_pages, void *mem_arena);
extern int32_t kv_pool_alloc(KvPool *pool);
extern void kv_pool_retain(KvPool *pool, uint32_t page_id);
extern int32_t kv_pool_release(KvPool *pool, uint32_t page_id);
extern uint32_t kv_pool_free_count(const KvPool *pool);

extern int32_t radix_init(RadixTree *tree, uint32_t max_nodes, uint32_t hash_cap,
                          void *arena_mem, KvPool *full_pool, KvPool *swa_pool);
extern uint32_t radix_match_prefix(RadixTree *tree, const uint32_t *tokens,
                                   uint32_t n_tokens, uint32_t *out_full_pages,
                                   uint32_t *out_swa_pages, uint32_t *out_last_node);
extern int32_t radix_insert(RadixTree *tree, const uint32_t *tokens, uint32_t n_tokens,
                            const uint32_t *full_pages, const uint32_t *swa_pages);
extern void radix_pin_path(RadixTree *tree, uint32_t node_id);
extern void radix_unpin_path(RadixTree *tree, uint32_t node_id);
extern uint32_t radix_evict_lru(RadixTree *tree, uint32_t need_full_pages,
                                uint32_t need_swa_pages);

extern int32_t sched_init(Scheduler *s, const SchedConfig *cfg);
extern int32_t sched_submit_req(Scheduler *s, uint64_t req_id, const uint32_t *tok_buf,
                                uint32_t prompt_len, uint32_t max_new_toks, uint32_t draft_b);
extern uint32_t sched_build_batch(Scheduler *s, SchedBatch *batch);
extern int32_t sched_step_complete(Scheduler *s, uint32_t slot_idx,
                                   uint32_t accepted_len, uint32_t is_eos);
extern int32_t sched_preempt_req(Scheduler *s, uint32_t slot_idx);
extern void sched_reap_finished(Scheduler *s, uint32_t slot_idx);
extern void sched_cancel_req(Scheduler *s, uint32_t slot_idx);

/* --- GPU-facing T4 per-step descriptors --- */

typedef struct {
    uint32_t pos;          /* logical token position (T4_INVALID_SLOT if padded) */
    uint32_t seq_slot;     /* active sequence slot (T4_INVALID_SLOT if padded) */
    uint32_t score_blocks; /* completed 128-token blocks = pos >> 7 (0 if padded) */
    uint32_t n_splits;     /* GQA splits for this row (1 if padded) */
} T4RowMeta;
_Static_assert(sizeof(T4RowMeta) == 16, "T4RowMeta size mismatch");

typedef struct {
    uint32_t q_base;     /* starting row index in [0..M_valid) */
    uint32_t q_len;      /* valid rows in this tile (1..16), never crosses sequence */
    uint32_t seq_slot;   /* owning sequence slot (single sequence per tile!) */
    uint32_t max_blocks; /* score_blocks of the LAST valid row (q_base + q_len - 1) */
} T4ScoreTileDesc;
_Static_assert(sizeof(T4ScoreTileDesc) == 16, "T4ScoreTileDesc size mismatch");

typedef struct {
    uint32_t batch_row; /* row index in [0..M_valid) to gather for LM head */
    uint32_t seq_slot;  /* owning sequence slot */
    uint32_t verify_idx;/* 0..7 for verify, 0 for prefill final token */
    uint32_t is_decode; /* 1 = decode/verify row, 0 = final prefill row */
} T4HeadGatherEntry;
_Static_assert(sizeof(T4HeadGatherEntry) == 16, "T4HeadGatherEntry size mismatch");

typedef struct {
    uint32_t src_page; /* shared physical page to copy from */
    uint32_t dst_page; /* newly allocated private physical page */
    uint32_t n_tokens; /* valid prefix tokens to copy (pos & 127) */
    uint32_t seq_slot; /* owning sequence slot */
} T4CowCopyOp;
_Static_assert(sizeof(T4CowCopyOp) == 16, "T4CowCopyOp size mismatch");

typedef struct {
    uint32_t m_valid;
    uint32_t m_pad;
    uint32_t n_decode_reqs;
    uint32_t n_prefill_reqs;
    uint32_t n_decode_toks;
    uint32_t n_prefill_toks;
    uint32_t n_score_tiles;
    uint32_t n_head;
    uint32_t n_cow_ops;
    uint32_t grid_splits;
    uint32_t max_score_blocks;
    uint32_t tok_ids[T4_TOKEN_BUDGET];
    T4RowMeta row_meta[T4_TOKEN_BUDGET];
    T4ScoreTileDesc score_tiles[T4_MAX_SCORE_TILES];
    T4HeadGatherEntry head_gather[T4_TOKEN_BUDGET];
    T4CowCopyOp cow_ops[T4_MAX_COW_OPS];
    uint32_t active_slots[T4_MAX_REQS];
    uint32_t active_is_decode[T4_MAX_REQS];
    uint32_t active_head_off[T4_MAX_REQS];
    uint32_t active_head_cnt[T4_MAX_REQS];
    uint32_t n_active_in_step;
} T4StepPlan;

/* --- Retained 10 MiB draft KV ring + <=8 unproj aux rows lease entry --- */
typedef struct {
    uint64_t prefix_hash;     /* FNV-1a64 chain over committed tokens [0..valid_end) */
    uint32_t radix_tail_node; /* RadixNode leaf proving identical committed pages */
    uint32_t oldest_pos;      /* oldest valid position in 4096-slot draft KV ring */
    uint32_t valid_end;       /* exclusive end position of valid draft KV ring */
    uint32_t unproj_aux_cnt;  /* <= 8 unprojected accepted aux rows retained */
    uint32_t ring_id;         /* physical draft KV ring slot index */
    uint32_t in_use;          /* 1 while leased to an active sequence */
    uint32_t valid;           /* 1 if holds proven committed prefix history */
    uint64_t last_used_step;  /* LRU timestamp */
} T4DraftLease;

/* --- Per-sequence MiniMax T4 sidecar state (mirrors SchedReq[slot]) --- */
typedef struct {
    uint32_t state;
    uint32_t prompt_len;
    uint32_t seq_len;           /* committed KV length */
    uint32_t max_new_toks;
    uint32_t gen_toks;          /* total tokens emitted to user */
    uint32_t ignore_eos;
    uint32_t draft_b;
    uint32_t pending_anchor;    /* last emitted token awaiting KV commit */
    uint32_t has_anchor;        /* 1 once tok0 emitted */
    uint32_t resuming;          /* 1 while re-prefilling after preemption */
    uint32_t resume_target_kv;  /* KV tokens to re-prefill on resume */
    uint32_t radix_hit_toks;    /* shared Radix prefix hit tokens */
    uint32_t first_private_row; /* tail overlap must never start before this */
    uint32_t n_pages_alloc;     /* mirror of SchedReq.n_pages_alloc */
    uint32_t committed_pages;   /* mirror of SchedReq.committed_pages */
    uint32_t draft_toks[8];
    /* Draft KV ring ownership & exact valid range [oldest, valid_end) */
    uint32_t draft_ring_id;
    uint32_t draft_ring_cow_src; /* T4_INVALID_SLOT if no CoW copy needed */
    uint32_t draft_ring_oldest;
    uint32_t draft_ring_valid_end;
    uint32_t draft_projected_end; /* exclusive pos actually projected into draft KV ring */
    uint32_t unproj_aux_cnt;
    uint64_t synth_req_idx;     /* monotonic request index for deterministic synthetic acceptance */
    uint64_t draft_rounds;
    uint64_t draft_accepted;
    uint64_t draft_emitted;
    uint32_t *tok_buf;          /* per-slot token history buffer */
    uint32_t tok_buf_cap;
    uint32_t emitted_toks[T4_MAX_EMIT_BUF];
} T4SeqState;

typedef struct {
    uint32_t pool_pages;
    uint32_t max_reqs;
    uint32_t max_pages_req;
    uint32_t token_budget;
    uint32_t max_prefill_rows;
    uint32_t retain_draft_slots;
    uint32_t eos_token;
    uint32_t max_mixed_prefill_rows; /* 0 = default to max_prefill_rows */
} T4Config;
_Static_assert(sizeof(T4Config) == 32, "T4Config size mismatch");

typedef struct {
    T4Config cfg;
    void *arena_base;
    KvPool full_pool;
    RadixTree radix;
    Scheduler sched;
    SchedReq *sched_reqs;
    uint32_t *bt_full;
    T4SeqState *seqs;
    T4DraftLease *leases;
    uint32_t n_leases;
    uint64_t next_req_id;
    uint64_t lease_clock;
    /* Global monotonic Markov Lamport slot phase across shared physical inbox! */
    uint32_t markov_call_idx;
    /* Opt-in synthetic acceptance (OFF by default; matches C1 minimum-variance Philox schedule). */
    uint32_t synth_enabled;
    float synth_al;
    float synth_rates[T4_DRAFT_K];
    uint64_t synth_seed;
    uint64_t synth_req_counter;
    /* Scratch for SchedBatch built inside t4_build_step */
    SchedBatch sbatch;
    uint64_t tok_meta_buf[T4_TOKEN_BUDGET];
    AttnTileDesc attn_tiles_buf[T4_TOKEN_BUDGET];
} T4Runtime;

size_t t4_runtime_arena_bytes(const T4Config *cfg);
int t4_runtime_init(T4Runtime *rt, const T4Config *cfg, void *arena, size_t arena_bytes);
int t4_runtime_set_synthetic(T4Runtime *rt, float target_al, uint64_t seed);
float t4_philox_rand32(uint64_t seed, uint32_t offset);

/* Admission check strictly by actual free + evictable page budget. */
int t4_can_admit_pages(const T4Runtime *rt, uint32_t prompt_len, uint32_t shared_hit_toks);

/* Admit a new request (matches Radix prefix, checks CoW/lease, pins pages). */
int t4_admit_request(T4Runtime *rt, const uint32_t *prompt_toks, uint32_t prompt_len,
                     uint32_t max_new_toks, uint32_t draft_b, uint32_t ignore_eos);

/* Helper for unit/emulator tests: admit a request already at `seq_len` in DECODING. */
int t4_admit_preloaded_decode(T4Runtime *rt, const uint32_t *kv_toks, uint32_t seq_len,
                              uint32_t max_new_toks, uint32_t draft_b, uint32_t anchor_tok);

/* Build one mixed prefill + decode/verify step plan (with CoW & boundary reservation). */
int t4_build_step(T4Runtime *rt, T4StepPlan *plan);

/* Complete step using compacted LM-head argmax results (`head_argmax[plan->n_head]`). */
int t4_complete_step(T4Runtime *rt, const T4StepPlan *plan, const uint32_t *head_argmax);

/* Preempt, cancel, or release a finished slot (retaining draft KV ring on finish). */
int t4_preempt_request(T4Runtime *rt, uint32_t slot);
int t4_cancel_request(T4Runtime *rt, uint32_t slot);
int t4_release_finished(T4Runtime *rt, uint32_t slot);

/* Helpers */
uint32_t t4_get_phys_page(const T4Runtime *rt, uint32_t slot, uint32_t logical_page);
uint32_t t4_clamp_tail_overlap_start(const T4SeqState *seq, uint32_t proposed_start);
uint32_t t4_draft_valid_ctx_len(const T4SeqState *seq, uint32_t query_start_pos);
void t4_next_markov_slot(T4Runtime *rt, uint32_t *out_cur, uint32_t *out_clr);
void t4_mark_draft_projected(T4Runtime *rt, uint32_t slot, uint32_t projected_end);
uint64_t t4_hash_tokens(const uint32_t *toks, uint32_t n_tokens);

#ifdef __cplusplus
}
#endif

#endif /* MINIMAX_T4_BATCH_H */
