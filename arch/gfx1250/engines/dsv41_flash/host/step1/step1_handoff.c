// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Hand-off between the engine's paged KV and the rings of the one-launch step. See step1_handoff.h.
 */
#include "step1_handoff.h"

#include <string.h>

static int do_copy(Step1CopyFn fn, void *ctx, void *dst, const void *src, size_t n) {
    if (n == 0) return 0;
    if (fn) return fn(ctx, dst, src, n);
    memcpy(dst, src, n);
    return 0;
}

static int validate_swa_args(const Step1PagedSwa *paged, const Step1RingSwa *ring,
                             uint32_t pos_lo, uint32_t pos_hi) {
    if (!paged || !ring) return -1;
    if (pos_hi < pos_lo) return -1;
    if (ring->ring_num_slots == 0 || ring->step_slot >= ring->ring_num_slots) return -1;
    if (pos_lo == pos_hi) return 0;
    if (!paged->bt_swa || paged->swa_pages == 0) return -1;
    const uint32_t p_lo = pos_lo / STEP1_HO_PAGE_TOKENS;
    const uint32_t p_hi = (pos_hi - 1u) / STEP1_HO_PAGE_TOKENS;
    if (p_hi >= paged->n_bt_swa) return -1;
    for (uint32_t lp = p_lo; lp <= p_hi; ++lp) {
        if (paged->bt_swa[lp] >= paged->swa_pages) return -1;
    }
    for (uint32_t L = 0; L < STEP1_HO_SWA_LAYERS; ++L) {
        if (!paged->swa_kv[L] || !paged->swa_sc[L] || !ring->kwd[L] || !ring->kws[L]) return -1;
    }
    return 0;
}

static int swa_copy_range(const Step1PagedSwa *paged_ro, Step1PagedSwa *paged_rw,
                          const Step1RingSwa *ring_ro, Step1RingSwa *ring_rw,
                          uint32_t pos_lo, uint32_t pos_hi, int to_step,
                          Step1CopyFn copy_fn, void *copy_ctx) {
    const Step1PagedSwa *pchk = to_step ? paged_ro : paged_rw;
    const Step1RingSwa  *rchk = to_step ? ring_rw  : ring_ro;
    if (validate_swa_args(pchk, rchk, pos_lo, pos_hi) != 0) return -1;
    if (pos_lo == pos_hi) return 0;

    const uint32_t ring_base = rchk->step_slot * STEP1_HO_RING_SLOTS;
    for (uint32_t L = 0; L < STEP1_HO_SWA_LAYERS; ++L) {
        uint32_t pos = pos_lo;
        while (pos < pos_hi) {
            const uint32_t lp = pos / STEP1_HO_PAGE_TOKENS;
            const uint32_t page_rem = STEP1_HO_PAGE_TOKENS - (pos % STEP1_HO_PAGE_TOKENS);
            const uint32_t ring_slot = pos % STEP1_HO_RING_SLOTS;
            const uint32_t ring_rem = STEP1_HO_RING_SLOTS - ring_slot;
            uint32_t chunk = pos_hi - pos;
            if (page_rem < chunk) chunk = page_rem;
            if (ring_rem < chunk) chunk = ring_rem;

            const uint32_t phys_row = pchk->bt_swa[lp] * STEP1_HO_PAGE_TOKENS + (pos % STEP1_HO_PAGE_TOKENS);
            const uint32_t ring_row = ring_base + ring_slot;
            const size_t d_off_p = (size_t)phys_row * STEP1_HO_SWA_DATA_ROW;
            const size_t d_off_r = (size_t)ring_row * STEP1_HO_SWA_DATA_ROW;
            const size_t s_off_p = (size_t)phys_row * STEP1_HO_SWA_SCALE_ROW;
            const size_t s_off_r = (size_t)ring_row * STEP1_HO_SWA_SCALE_ROW;
            const size_t d_bytes = (size_t)chunk * STEP1_HO_SWA_DATA_ROW;
            const size_t s_bytes = (size_t)chunk * STEP1_HO_SWA_SCALE_ROW;

            if (to_step) {
                if (do_copy(copy_fn, copy_ctx, ring_rw->kwd[L] + d_off_r, paged_ro->swa_kv[L] + d_off_p, d_bytes) != 0)
                    return -1;
                if (do_copy(copy_fn, copy_ctx, ring_rw->kws[L] + s_off_r, paged_ro->swa_sc[L] + s_off_p, s_bytes) != 0)
                    return -1;
            } else {
                if (do_copy(copy_fn, copy_ctx, paged_rw->swa_kv[L] + d_off_p, ring_ro->kwd[L] + d_off_r, d_bytes) != 0)
                    return -1;
                if (do_copy(copy_fn, copy_ctx, paged_rw->swa_sc[L] + s_off_p, ring_ro->kws[L] + s_off_r, s_bytes) != 0)
                    return -1;
            }
            pos += chunk;
        }
    }
    return 0;
}

int step1_handoff_swa_to_step(const Step1PagedSwa *src, Step1RingSwa *dst,
                              uint32_t seq_len, Step1CopyFn copy_fn, void *copy_ctx) {
    const uint32_t lo = (seq_len > STEP1_HO_SWA_WINDOW) ? (seq_len - STEP1_HO_SWA_WINDOW) : 0u;
    return swa_copy_range(src, NULL, NULL, dst, lo, seq_len, 1, copy_fn, copy_ctx);
}

int step1_handoff_swa_to_prefill(const Step1RingSwa *src, Step1PagedSwa *dst,
                                 uint32_t seq_len, Step1CopyFn copy_fn, void *copy_ctx) {
    const uint32_t lo = (seq_len > STEP1_HO_SWA_WINDOW) ? (seq_len - STEP1_HO_SWA_WINDOW) : 0u;
    return swa_copy_range(NULL, dst, src, NULL, lo, seq_len, 0, copy_fn, copy_ctx);
}

int step1_handoff_swa_sync_range(const Step1RingSwa *src, Step1PagedSwa *dst,
                                 uint32_t pos_lo, uint32_t pos_hi,
                                 Step1CopyFn copy_fn, void *copy_ctx) {
    return swa_copy_range(NULL, dst, src, NULL, pos_lo, pos_hi, 0, copy_fn, copy_ctx);
}

static int validate_comp_ring(const Step1RingComp *r) {
    if (!r || r->num_slots == 0 || r->step_slot >= r->num_slots) return -1;
    if (r->cstate_bytes < STEP1_HO_COMP_RING * STEP1_HO_COMP_ROW_B) return -1;
    for (uint32_t o = 0; o < STEP1_HO_COMP_OWNERS; ++o)
        if (!r->ckv[o] || !r->cscore[o]) return -1;
    return 0;
}

int step1_handoff_comp_to_step(const Step1PagedComp *src, Step1RingComp *dst,
                               uint32_t seq_len, Step1CopyFn copy_fn, void *copy_ctx) {
    if (!src || validate_comp_ring(dst) != 0) return -1;
    if ((seq_len & 1u) == 0u) {
        if (src->prior_slot != STEP1_HO_NO_TAIL) return -1;
        return 0;
    }
    if (src->prior_slot == STEP1_HO_NO_TAIL || src->prior_slot >= src->n_prev_slots) return -1;
    const uint32_t ring_idx = (seq_len - 1u) % STEP1_HO_COMP_RING;
    const size_t ring_off = (size_t)dst->step_slot * dst->cstate_bytes + (size_t)ring_idx * STEP1_HO_COMP_ROW_B;
    const size_t prev_off = (size_t)src->prior_slot * STEP1_HO_COMP_DIM;

    for (uint32_t o = 0; o < STEP1_HO_COMP_OWNERS; ++o) {
        if (!src->prev_v[o] || !src->prev_g[o]) return -1;
        if (do_copy(copy_fn, copy_ctx, dst->ckv[o] + ring_off,
                    src->prev_v[o] + prev_off, STEP1_HO_COMP_ROW_B) != 0)
            return -1;
        if (do_copy(copy_fn, copy_ctx, dst->cscore[o] + ring_off,
                    src->prev_g[o] + prev_off, STEP1_HO_COMP_ROW_B) != 0)
            return -1;
    }
    return 0;
}

int step1_handoff_comp_to_prefill(const Step1RingComp *src, Step1PagedComp *dst,
                                  uint32_t seq_len, uint32_t dst_prior_slot,
                                  uint32_t *prior_slot_out,
                                  Step1CopyFn copy_fn, void *copy_ctx) {
    if (!dst || !prior_slot_out || validate_comp_ring(src) != 0) return -1;
    if ((seq_len & 1u) == 0u) {
        *prior_slot_out = STEP1_HO_NO_TAIL;
        return 0;
    }
    if (dst_prior_slot == STEP1_HO_NO_TAIL || dst_prior_slot >= dst->n_prev_slots) return -1;
    const uint32_t ring_idx = (seq_len - 1u) % STEP1_HO_COMP_RING;
    const size_t ring_off = (size_t)src->step_slot * src->cstate_bytes + (size_t)ring_idx * STEP1_HO_COMP_ROW_B;
    const size_t prev_off = (size_t)dst_prior_slot * STEP1_HO_COMP_DIM;

    for (uint32_t o = 0; o < STEP1_HO_COMP_OWNERS; ++o) {
        if (!dst->prev_v[o] || !dst->prev_g[o]) return -1;
        if (do_copy(copy_fn, copy_ctx, dst->prev_v[o] + prev_off,
                    src->ckv[o] + ring_off, STEP1_HO_COMP_ROW_B) != 0)
            return -1;
        if (do_copy(copy_fn, copy_ctx, dst->prev_g[o] + prev_off,
                    src->cscore[o] + ring_off, STEP1_HO_COMP_ROW_B) != 0)
            return -1;
    }
    *prior_slot_out = dst_prior_slot;
    return 0;
}

int step1_handoff_fill_englook(int64_t englook_out[STEP1_HO_ENGRAM_LW],
                               const int64_t mult[4], const int64_t primes[24],
                               const int64_t offsets[24], int64_t pad_id,
                               int64_t row0, uint64_t table_w_va,
                               uint64_t table_s_va, uint64_t snap_va) {
    if (!englook_out || !mult || !primes || !offsets || !table_w_va || !table_s_va || !snap_va)
        return -1;
    memset(englook_out, 0, sizeof(int64_t) * STEP1_HO_ENGRAM_LW);
    for (int i = 0; i < 4;  ++i) englook_out[0 + i]  = mult[i];
    for (int i = 0; i < 24; ++i) englook_out[4 + i]  = primes[i];
    for (int i = 0; i < 24; ++i) englook_out[28 + i] = offsets[i];
    englook_out[52] = pad_id;
    englook_out[53] = row0;
    englook_out[54] = (int64_t)table_w_va;
    englook_out[55] = (int64_t)table_s_va;
    englook_out[56] = (int64_t)snap_va;
    return 0;
}

int step1_handoff_engram_to_step(const int32_t history_in[3],
                                 const uint32_t *tokens, uint32_t n_live,
                                 const uint32_t *compressed_lut, uint32_t vocab_size,
                                 int64_t snap_out[STEP1_HO_MAX_ROWS][STEP1_HO_ENGRAM_NGR]) {
    if (!history_in || !tokens || !compressed_lut || !snap_out) return -1;
    if (n_live == 0 || n_live > STEP1_HO_MAX_ROWS || vocab_size == 0) return -1;

    int64_t h0 = (int64_t)history_in[0];
    int64_t h1 = (int64_t)history_in[1];
    int64_t h2 = (int64_t)history_in[2];

    for (uint32_t r = 0; r < n_live; ++r) {
        if (tokens[r] >= vocab_size) return -1;
        int64_t cur = (int64_t)compressed_lut[tokens[r]];
        snap_out[r][0] = cur;
        snap_out[r][1] = h2;
        snap_out[r][2] = h1;
        snap_out[r][3] = h0;
        h0 = h1;
        h1 = h2;
        h2 = cur;
    }
    for (uint32_t r = n_live; r < STEP1_HO_MAX_ROWS; ++r) {
        for (uint32_t k = 0; k < STEP1_HO_ENGRAM_NGR; ++k)
            snap_out[r][k] = STEP1_HO_ENGRAM_PADROW;
    }
    return 0;
}

int step1_handoff_engram_from_snap0(const int64_t snap0[STEP1_HO_ENGRAM_NGR],
                                    int32_t history_out[3]) {
    if (!snap0 || !history_out) return -1;
    if (snap0[0] == STEP1_HO_ENGRAM_PADROW) return -1;
    history_out[0] = (int32_t)snap0[3];
    history_out[1] = (int32_t)snap0[2];
    history_out[2] = (int32_t)snap0[1];
    return 0;
}

int step1_handoff_engram_to_prefill(const int64_t snap[STEP1_HO_MAX_ROWS][STEP1_HO_ENGRAM_NGR],
                                    uint32_t accepted, uint32_t n_live,
                                    int32_t history_out[3]) {
    if (!snap || !history_out) return -1;
    if (n_live == 0 || n_live > STEP1_HO_MAX_ROWS || accepted == 0 || accepted > n_live) return -1;
    const uint32_t last = accepted - 1u;
    if (snap[last][0] == STEP1_HO_ENGRAM_PADROW) return -1;
    history_out[0] = (int32_t)snap[last][2];
    history_out[1] = (int32_t)snap[last][1];
    history_out[2] = (int32_t)snap[last][0];
    return 0;
}

int step1_handoff_draft_to_step(const uint32_t draft_in[STEP1_HO_MAX_ROWS], uint32_t n_draft,
                                uint32_t tids_out[STEP1_HO_MAX_ROWS],
                                uint32_t dids_out[STEP1_HO_MAX_ROWS - 1]) {
    if (!draft_in || !tids_out || !dids_out) return -1;
    if (n_draft == 0 || n_draft > STEP1_HO_MAX_ROWS) return -1;
    for (uint32_t i = 0; i < STEP1_HO_MAX_ROWS; ++i)
        tids_out[i] = (i < n_draft) ? draft_in[i] : draft_in[0];
    for (uint32_t i = 0; i < STEP1_HO_MAX_ROWS - 1u; ++i)
        dids_out[i] = tids_out[i + 1u];
    return 0;
}

int step1_handoff_draft_to_prefill(const int32_t out_row[STEP1_HO_MAX_ROWS],
                                   int32_t acc_drafts, int32_t rej_drafts, int32_t anchor_row,
                                   const int32_t *mids5, uint32_t vocab_size,
                                   uint32_t emitted_out[STEP1_HO_MAX_ROWS],
                                   uint32_t *accepted_out,
                                   uint32_t next_draft_out[STEP1_HO_MAX_ROWS],
                                   uint32_t *n_draft_out) {
    if (!out_row || !emitted_out || !accepted_out || !next_draft_out || !n_draft_out) return -1;
    if (acc_drafts < 0 || acc_drafts > 5 || rej_drafts < 0 || rej_drafts > 5) return -1;
    if (acc_drafts + rej_drafts != 5 || anchor_row != acc_drafts) return -1;

    const uint32_t acc_total = (uint32_t)(acc_drafts + 1);
    for (uint32_t i = 0; i < acc_total; ++i) {
        if (out_row[i] < 0 || (uint32_t)out_row[i] >= vocab_size) return -1;
        emitted_out[i] = (uint32_t)out_row[i];
    }
    for (uint32_t i = acc_total; i < STEP1_HO_MAX_ROWS; ++i) {
        if (out_row[i] != -1) return -1;
        emitted_out[i] = 0;
    }
    *accepted_out = acc_total;

    next_draft_out[0] = emitted_out[acc_total - 1u];
    if (mids5) {
        for (uint32_t i = 0; i < 5u; ++i) {
            if (mids5[i] < 0 || (uint32_t)mids5[i] >= vocab_size) return -1;
            next_draft_out[i + 1u] = (uint32_t)mids5[i];
        }
        *n_draft_out = 6u;
    } else {
        for (uint32_t i = 1u; i < STEP1_HO_MAX_ROWS; ++i) next_draft_out[i] = 0;
        *n_draft_out = 1u;
    }
    return 0;
}
