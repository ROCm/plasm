// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Descriptor of the copy kernel, with the page checks, and its CPU reference.
 */
#include "step1_wt_kernel.h"

#include <limits.h>
#include <string.h>

int step1_wt_desc_build(Step1WtDesc *out,
                        const Step1RingSwa *rswa, const Step1PagedSwa *pswa,
                        const Step1RingComp *rcomp, const Step1PagedComp *pcomp,
                        uint64_t verdict_va, uint32_t seq_len, uint32_t dst_prior_slot) {
    if (!out || !rswa || !pswa || !rcomp || !pcomp || !verdict_va) return -1;
    if (!pswa->bt_swa || pswa->swa_pages == 0 || pswa->n_bt_swa == 0) return -1;
    if (seq_len > UINT32_MAX - STEP1_HO_MAX_ROWS) return -1;
    if (rswa->ring_num_slots == 0 || rswa->step_slot >= rswa->ring_num_slots) return -1;
    if (rcomp->num_slots == 0 || rcomp->step_slot >= rcomp->num_slots || rcomp->step_slot != rswa->step_slot) return -1;
    if (rcomp->cstate_bytes < STEP1_HO_COMP_RING * STEP1_HO_COMP_ROW_B) return -1;
    if (dst_prior_slot == STEP1_HO_NO_TAIL || dst_prior_slot >= pcomp->n_prev_slots) return -1;

    /* Validate all 6 candidate SWA rows [seq_len, seq_len + 6) on host before launch.
     * Since STEP1_HO_MAX_ROWS (6) <= STEP1_HO_PAGE_TOKENS (16), the window spans at most 2 pages. */
    const uint32_t lp0 = seq_len / STEP1_HO_PAGE_TOKENS;
    const uint32_t lp1 = (seq_len + STEP1_HO_MAX_ROWS - 1u) / STEP1_HO_PAGE_TOKENS;
    if (lp0 >= pswa->n_bt_swa || lp1 >= pswa->n_bt_swa) return -1;
    const uint32_t pp0 = pswa->bt_swa[lp0];
    const uint32_t pp1 = pswa->bt_swa[lp1];
    if (pp0 >= pswa->swa_pages || pp1 >= pswa->swa_pages) return -1;

    memset(out, 0, sizeof(*out));
    for (uint32_t L = 0; L < STEP1_HO_SWA_LAYERS; ++L) {
        if (!rswa->kwd[L] || !rswa->kws[L] || !pswa->swa_kv[L] || !pswa->swa_sc[L]) return -1;
        out->kwd[L]    = (uint64_t)(uintptr_t)rswa->kwd[L];
        out->kws[L]    = (uint64_t)(uintptr_t)rswa->kws[L];
        out->swa_kv[L] = (uint64_t)(uintptr_t)pswa->swa_kv[L];
        out->swa_sc[L] = (uint64_t)(uintptr_t)pswa->swa_sc[L];
    }
    for (uint32_t o = 0; o < STEP1_HO_COMP_OWNERS; ++o) {
        if (!rcomp->ckv[o] || !rcomp->cscore[o] || !pcomp->prev_v[o] || !pcomp->prev_g[o]) return -1;
        out->ckv[o]    = (uint64_t)(uintptr_t)rcomp->ckv[o];
        out->cscore[o] = (uint64_t)(uintptr_t)rcomp->cscore[o];
        out->prev_v[o] = (uint64_t)(uintptr_t)pcomp->prev_v[o];
        out->prev_g[o] = (uint64_t)(uintptr_t)pcomp->prev_g[o];
    }
    out->verdict_va     = verdict_va;
    out->seq_len        = seq_len;
    out->step_slot      = rswa->step_slot;
    out->dst_prior_slot = dst_prior_slot;
    out->cstate_bytes   = (uint32_t)rcomp->cstate_bytes;
    out->swa_page0      = pp0;
    out->swa_page1      = pp1;
    out->swa_pages      = pswa->swa_pages;
    out->n_prev_slots   = pcomp->n_prev_slots;
    return 0;
}

int step1_wt_copy_cpu_exec(const Step1WtDesc *d) {
    if (!d || !d->verdict_va) return -1;
    if (d->seq_len > UINT32_MAX - STEP1_HO_MAX_ROWS) return -1;
    if (d->swa_page0 >= d->swa_pages || d->swa_page1 >= d->swa_pages) return -1;
    const int32_t acc_drafts = *(const int32_t *)(uintptr_t)d->verdict_va;
    if (acc_drafts < 0 || acc_drafts > 5) return -1;
    const uint32_t accepted = (uint32_t)(acc_drafts + 1);
    const uint32_t ring_base = d->step_slot * STEP1_HO_RING_SLOTS;
    const uint32_t lp0 = d->seq_len / STEP1_HO_PAGE_TOKENS;

    /* WGs 0..42: copy the accepted rows [seq_len, seq_len + accepted) for all 43 SWA layers */
    for (uint32_t L = 0; L < STEP1_HO_SWA_LAYERS; ++L) {
        const uint8_t *kwd = (const uint8_t *)(uintptr_t)d->kwd[L];
        const uint8_t *kws = (const uint8_t *)(uintptr_t)d->kws[L];
        uint8_t       *pkv = (uint8_t *)(uintptr_t)d->swa_kv[L];
        uint8_t       *psc = (uint8_t *)(uintptr_t)d->swa_sc[L];
        for (uint32_t k = 0; k < accepted; ++k) {
            const uint32_t pos = d->seq_len + k;
            const uint32_t lp = pos / STEP1_HO_PAGE_TOKENS;
            const uint32_t pp = (lp == lp0) ? d->swa_page0 : d->swa_page1;
            const uint32_t phys_row = pp * STEP1_HO_PAGE_TOKENS + (pos % STEP1_HO_PAGE_TOKENS);
            const uint32_t ring_row = ring_base + (pos % STEP1_HO_RING_SLOTS);
            memcpy(pkv + (size_t)phys_row * STEP1_HO_SWA_DATA_ROW,
                   kwd + (size_t)ring_row * STEP1_HO_SWA_DATA_ROW, STEP1_HO_SWA_DATA_ROW);
            memcpy(psc + (size_t)phys_row * STEP1_HO_SWA_SCALE_ROW,
                   kws + (size_t)ring_row * STEP1_HO_SWA_SCALE_ROW, STEP1_HO_SWA_SCALE_ROW);
        }
    }

    /* WGs 43..45: copy active odd ratio-2 compressor tail when seq_len_next is odd */
    const uint32_t seq_len_next = d->seq_len + accepted;
    if (seq_len_next & 1u) {
        if (d->dst_prior_slot >= d->n_prev_slots) return -1;
        const uint32_t ring_idx = (seq_len_next - 1u) % STEP1_HO_COMP_RING;
        const size_t ring_off = (size_t)d->step_slot * (size_t)d->cstate_bytes +
                                (size_t)ring_idx * STEP1_HO_COMP_ROW_B;
        const size_t prev_off = (size_t)d->dst_prior_slot * STEP1_HO_COMP_ROW_B;
        for (uint32_t o = 0; o < STEP1_HO_COMP_OWNERS; ++o) {
            memcpy((uint8_t *)(uintptr_t)d->prev_v[o] + prev_off,
                   (const uint8_t *)(uintptr_t)d->ckv[o] + ring_off, STEP1_HO_COMP_ROW_B);
            memcpy((uint8_t *)(uintptr_t)d->prev_g[o] + prev_off,
                   (const uint8_t *)(uintptr_t)d->cscore[o] + ring_off, STEP1_HO_COMP_ROW_B);
        }
    }
    return 0;
}
