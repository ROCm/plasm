// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Hand-off of a request between the engine (prefill, fallback) and the one-launch step. FP4 main KV, FP4 index keys.
 *
 * All O(ctx) state (main FP4 KV pool kmd/kms, FP4 index keys iplane/iscale, full block table
 * bt_full, and Engram UVA host tables) is shared directly with zero conversion.
 * This module handles the O(1) per-request transition state in BOTH directions:
 *   1. 43 SWA window rings (L=0..39 target + L=40..42 draft): paged bt_swa MXFP8 <-> flat [slots*133] rings
 *      including incremental post-step range mirroring [pos_lo, pos_hi) for radix prefix cache coherence.
 *   2. Compressor tail state (owners 2,8,14): prev_v/prev_g [slots][512] f32 <-> ckv/cscore [slots][7][512] f32
 *   3. Engram history & config: Dsv41EngramState.history[3] <-> int64 snapshot[6][4] + englook[64]
 *   4. Draft tokens & outputs: s->draft[0..5]/n_draft <-> tids[6], dids[5], C1Outputs + mids[5]
 */
#ifndef DSV41_STEP1_HANDOFF_H
#define DSV41_STEP1_HANDOFF_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    STEP1_HO_SWA_LAYERS    = 43u,   /* 40 target + 3 draft SWA layers */
    STEP1_HO_SWA_WINDOW    = 128u,  /* trailing SWA window tokens */
    STEP1_HO_RING_SLOTS    = 133u,  /* [slots * 133][512] / [slots * 133][16] */
    STEP1_HO_PAGE_TOKENS   = 16u,   /* tokens per SWA page */
    STEP1_HO_SWA_DATA_ROW  = 512u,  /* E4M3 bytes per SWA row */
    STEP1_HO_SWA_SCALE_ROW = 16u,   /* E8M0 bytes per SWA row */
    STEP1_HO_COMP_OWNERS   = 3u,    /* ratio-2 owners: layers 2, 8, 14 */
    STEP1_HO_COMP_RING     = 7u,    /* compressor speculative tail ring slots */
    STEP1_HO_COMP_DIM      = 512u,  /* f32 elements per compressor tail row */
    STEP1_HO_COMP_ROW_B    = 2048u, /* 512 * sizeof(float) */
    STEP1_HO_NO_TAIL       = 0xFFFFFFFFu,
    STEP1_HO_MAX_ROWS      = 6u,    /* anchor + 5 draft predictions */
    STEP1_HO_ENGRAM_NGR    = 4u,    /* 4-gram lookback */
    STEP1_HO_ENGRAM_LW     = 64u,   /* int64 words per Engram slot in englook */
    STEP1_HO_ENGRAM_DEAD   = -1,
    STEP1_HO_ENGRAM_PADROW = -2
};

/* Optional synchronous copy callback (NULL => memcpy). Returns 0 on success, <0 on error.
 * It must be synchronous: on return 0 the copy is finished and visible, because the caller then
 * publishes full SWA pages (sched_step_complete). The launched copy is Step1BridgeOps.enqueue_wt_copy. */
typedef int (*Step1CopyFn)(void *ctx, void *dst, const void *src, size_t nbytes);

/* ---- 1. 43 SWA Window Rings (paged bt_swa MXFP8 <-> flat [slots * 133] rings) ---- */
typedef struct {
    uint8_t        *swa_kv[STEP1_HO_SWA_LAYERS]; /* [swa_pages * 16][512] E4M3 */
    uint8_t        *swa_sc[STEP1_HO_SWA_LAYERS]; /* [swa_pages * 16][16]  E8M0 */
    uint32_t        swa_pages;                   /* physical page capacity */
    const uint32_t *bt_swa;                      /* [n_bt_swa] logical page -> physical SWA page */
    uint32_t        n_bt_swa;
} Step1PagedSwa;

typedef struct {
    uint8_t  *kwd[STEP1_HO_SWA_LAYERS];          /* [ring_num_slots * 133][512] E4M3 */
    uint8_t  *kws[STEP1_HO_SWA_LAYERS];          /* [ring_num_slots * 133][16]  E8M0 */
    uint32_t  ring_num_slots;
    uint32_t  step_slot;                         /* request slot index in ring */
} Step1RingSwa;

/* Copy trailing min(seq_len, 128) tokens for all 43 layers: paged -> flat ring. */
int step1_handoff_swa_to_step(const Step1PagedSwa *src, Step1RingSwa *dst,
                              uint32_t seq_len, Step1CopyFn copy_fn, void *copy_ctx);

/* Copy trailing min(seq_len, 128) tokens for all 43 layers: flat ring -> paged. */
int step1_handoff_swa_to_prefill(const Step1RingSwa *src, Step1PagedSwa *dst,
                                 uint32_t seq_len, Step1CopyFn copy_fn, void *copy_ctx);

/* Mirror committed token range [pos_lo, pos_hi) for all 43 layers: flat ring -> paged.
 * Ensures newly committed SWA pages published to the radix tree always contain valid rows. */
int step1_handoff_swa_sync_range(const Step1RingSwa *src, Step1PagedSwa *dst,
                                 uint32_t pos_lo, uint32_t pos_hi,
                                 Step1CopyFn copy_fn, void *copy_ctx);

/* ---- 2. Compressor Tail State (owners 2, 8, 14: prev_v/g <-> ckv/cscore[slots][7][512]) ---- */
typedef struct {
    float    *prev_v[STEP1_HO_COMP_OWNERS];      /* [n_prev_slots][512] f32 */
    float    *prev_g[STEP1_HO_COMP_OWNERS];      /* [n_prev_slots][512] f32 */
    uint32_t  n_prev_slots;
    uint32_t  prior_slot;                        /* active slot when seq_len odd, else STEP1_HO_NO_TAIL */
} Step1PagedComp;

typedef struct {
    uint8_t  *ckv[STEP1_HO_COMP_OWNERS];         /* base ptr; slot stride = cstate_bytes; [7][512] f32 */
    uint8_t  *cscore[STEP1_HO_COMP_OWNERS];      /* base ptr; slot stride = cstate_bytes; [7][512] f32 */
    size_t    cstate_bytes;                      /* byte stride per slot (>= 7 * 2048) */
    uint32_t  num_slots;
    uint32_t  step_slot;
} Step1RingComp;

/* Copy active odd-position tail (if seq_len & 1) from prev_v/g[prior_slot] -> ckv/cscore[step_slot][(seq_len-1)%7]. */
int step1_handoff_comp_to_step(const Step1PagedComp *src, Step1RingComp *dst,
                               uint32_t seq_len, Step1CopyFn copy_fn, void *copy_ctx);

/* Copy active odd-position tail (if seq_len & 1) from ckv/cscore[step_slot][(seq_len-1)%7] -> prev_v/g[dst_slot].
 * Writes active slot or STEP1_HO_NO_TAIL into *prior_slot_out. */
int step1_handoff_comp_to_prefill(const Step1RingComp *src, Step1PagedComp *dst,
                                  uint32_t seq_len, uint32_t dst_prior_slot,
                                  uint32_t *prior_slot_out,
                                  Step1CopyFn copy_fn, void *copy_ctx);

/* ---- 3. Engram Config & History (Dsv41EngramState.history[3] <-> int64 snap[6][4] + englook[64]) ---- */
int step1_handoff_fill_englook(int64_t englook_out[STEP1_HO_ENGRAM_LW],
                               const int64_t mult[4], const int64_t primes[24],
                               const int64_t offsets[24], int64_t pad_id,
                               int64_t row0, uint64_t table_w_va,
                               uint64_t table_s_va, uint64_t snap_va);

int step1_handoff_engram_to_step(const int32_t history_in[3],
                                 const uint32_t *tokens, uint32_t n_live,
                                 const uint32_t *compressed_lut, uint32_t vocab_size,
                                 int64_t snap_out[STEP1_HO_MAX_ROWS][STEP1_HO_ENGRAM_NGR]);

int step1_handoff_engram_from_snap0(const int64_t snap0[STEP1_HO_ENGRAM_NGR],
                                    int32_t history_out[3]);

int step1_handoff_engram_to_prefill(const int64_t snap[STEP1_HO_MAX_ROWS][STEP1_HO_ENGRAM_NGR],
                                    uint32_t accepted, uint32_t n_live,
                                    int32_t history_out[3]);

/* ---- 4. Draft Tokens & Verify Outputs (s->draft[0..5] <-> tids[6], dids[5], C1Outputs + mids[5]) ---- */
int step1_handoff_draft_to_step(const uint32_t draft_in[STEP1_HO_MAX_ROWS], uint32_t n_draft,
                                uint32_t tids_out[STEP1_HO_MAX_ROWS],
                                uint32_t dids_out[STEP1_HO_MAX_ROWS - 1]);

int step1_handoff_draft_to_prefill(const int32_t out_row[STEP1_HO_MAX_ROWS],
                                   int32_t acc_drafts, int32_t rej_drafts, int32_t anchor_row,
                                   const int32_t *mids5, uint32_t vocab_size,
                                   uint32_t emitted_out[STEP1_HO_MAX_ROWS],
                                   uint32_t *accepted_out,
                                   uint32_t next_draft_out[STEP1_HO_MAX_ROWS],
                                   uint32_t *n_draft_out);

#ifdef __cplusplus
}
#endif
#endif /* DSV41_STEP1_HANDOFF_H */
