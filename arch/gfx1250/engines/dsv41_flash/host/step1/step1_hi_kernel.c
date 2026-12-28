// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Copy at the hand-over: builds the descriptor of the kernel, and the same copy on the CPU for the tests.
 */
#include "step1_hi_kernel.h"

#include <stddef.h>
#include <string.h>

_Static_assert(sizeof(Step1HiDesc) == 0x600u, "Step1HiDesc ABI size mismatch");
_Static_assert(offsetof(Step1HiDesc, kwd) == 0x000u, "Step1HiDesc.kwd offset");
_Static_assert(offsetof(Step1HiDesc, kws) == 0x158u, "Step1HiDesc.kws offset");
_Static_assert(offsetof(Step1HiDesc, swa_kv) == 0x2B0u, "Step1HiDesc.swa_kv offset");
_Static_assert(offsetof(Step1HiDesc, swa_sc) == 0x408u, "Step1HiDesc.swa_sc offset");
_Static_assert(offsetof(Step1HiDesc, ckv) == 0x560u, "Step1HiDesc.ckv offset");
_Static_assert(offsetof(Step1HiDesc, cscore) == 0x578u, "Step1HiDesc.cscore offset");
_Static_assert(offsetof(Step1HiDesc, prev_v) == 0x590u, "Step1HiDesc.prev_v offset");
_Static_assert(offsetof(Step1HiDesc, prev_g) == 0x5A8u, "Step1HiDesc.prev_g offset");
_Static_assert(offsetof(Step1HiDesc, seq_len) == 0x5C0u, "Step1HiDesc.seq_len offset");
_Static_assert(offsetof(Step1HiDesc, step_slot) == 0x5C4u, "Step1HiDesc.step_slot offset");
_Static_assert(offsetof(Step1HiDesc, prior_slot) == 0x5C8u, "Step1HiDesc.prior_slot offset");
_Static_assert(offsetof(Step1HiDesc, cstate_bytes) == 0x5CCu, "Step1HiDesc.cstate_bytes offset");
_Static_assert(offsetof(Step1HiDesc, swa_pages) == 0x5D0u, "Step1HiDesc.swa_pages offset");
_Static_assert(offsetof(Step1HiDesc, n_prev_slots) == 0x5D4u, "Step1HiDesc.n_prev_slots offset");
_Static_assert(offsetof(Step1HiDesc, swa_page_ids) == 0x5D8u, "Step1HiDesc.swa_page_ids offset");

int step1_hi_desc_build(Step1HiDesc *out,
                        const Step1RingSwa *rswa, const Step1PagedSwa *pswa,
                        const Step1RingComp *rcomp, const Step1PagedComp *pcomp,
                        uint32_t seq_len) {
    if (!out || !rswa || !pswa || !rcomp || !pcomp) return -1;
    if (rswa->ring_num_slots == 0u || rswa->step_slot >= rswa->ring_num_slots) return -1;
    if (rcomp->num_slots == 0u || rcomp->step_slot >= rcomp->num_slots || rcomp->step_slot != rswa->step_slot) return -1;
    if (rcomp->cstate_bytes < STEP1_HO_COMP_RING * STEP1_HO_COMP_ROW_B || rcomp->cstate_bytes > 0xFFFFFFFFu) return -1;

    /* Match step1_handoff_comp_to_step exact prior_slot contract for even vs odd seq_len. */
    if ((seq_len & 1u) == 0u) {
        if (pcomp->prior_slot != STEP1_HO_NO_TAIL) return -1;
    } else {
        if (pcomp->prior_slot == STEP1_HO_NO_TAIL || pcomp->prior_slot >= pcomp->n_prev_slots) return -1;
    }

    uint32_t page_ids[STEP1_HI_MAX_PAGES];
    memset(page_ids, 0, sizeof(page_ids));
    if (seq_len > 0u) {
        if (!pswa->bt_swa || pswa->swa_pages == 0u || pswa->n_bt_swa == 0u) return -1;
        const uint32_t lo = (seq_len > STEP1_HO_SWA_WINDOW) ? (seq_len - STEP1_HO_SWA_WINDOW) : 0u;
        const uint32_t lp0 = lo / STEP1_HO_PAGE_TOKENS;
        const uint32_t lp1 = (seq_len - 1u) / STEP1_HO_PAGE_TOKENS;
        if (lp1 < lp0 || (lp1 - lp0) >= STEP1_HI_MAX_PAGES || lp1 >= pswa->n_bt_swa) return -1;
        for (uint32_t lp = lp0; lp <= lp1; ++lp) {
            const uint32_t pp = pswa->bt_swa[lp];
            if (pp >= pswa->swa_pages) return -1;
            page_ids[lp - lp0] = pp;
        }
    }

    memset(out, 0, sizeof(*out));
    for (uint32_t L = 0u; L < STEP1_HO_SWA_LAYERS; ++L) {
        if (!rswa->kwd[L] || !rswa->kws[L] || !pswa->swa_kv[L] || !pswa->swa_sc[L]) return -1;
        out->kwd[L]    = (uint64_t)(uintptr_t)rswa->kwd[L];
        out->kws[L]    = (uint64_t)(uintptr_t)rswa->kws[L];
        out->swa_kv[L] = (uint64_t)(uintptr_t)pswa->swa_kv[L];
        out->swa_sc[L] = (uint64_t)(uintptr_t)pswa->swa_sc[L];
    }
    for (uint32_t o = 0u; o < STEP1_HO_COMP_OWNERS; ++o) {
        if (!rcomp->ckv[o] || !rcomp->cscore[o] || !pcomp->prev_v[o] || !pcomp->prev_g[o]) return -1;
        out->ckv[o]    = (uint64_t)(uintptr_t)rcomp->ckv[o];
        out->cscore[o] = (uint64_t)(uintptr_t)rcomp->cscore[o];
        out->prev_v[o] = (uint64_t)(uintptr_t)pcomp->prev_v[o];
        out->prev_g[o] = (uint64_t)(uintptr_t)pcomp->prev_g[o];
    }
    out->seq_len      = seq_len;
    out->step_slot    = rswa->step_slot;
    out->prior_slot   = pcomp->prior_slot;
    out->cstate_bytes = (uint32_t)rcomp->cstate_bytes;
    out->swa_pages    = pswa->swa_pages;
    out->n_prev_slots = pcomp->n_prev_slots;
    memcpy(out->swa_page_ids, page_ids, sizeof(page_ids));
    out->reserved     = 0u;
    return 0;
}

int step1_hi_copy_cpu_exec(const Step1HiDesc *d) {
    if (!d) return -1;
    const uint32_t seq_len = d->seq_len;
    if (seq_len > 0u) {
        const uint32_t lo = (seq_len > STEP1_HO_SWA_WINDOW) ? (seq_len - STEP1_HO_SWA_WINDOW) : 0u;
        const uint32_t n_rows = seq_len - lo;
        const uint32_t lp0 = lo / STEP1_HO_PAGE_TOKENS;
        const uint32_t ring_base = d->step_slot * STEP1_HO_RING_SLOTS;

        for (uint32_t L = 0u; L < STEP1_HO_SWA_LAYERS; ++L) {
            if (!d->kwd[L] || !d->kws[L] || !d->swa_kv[L] || !d->swa_sc[L]) return -1;
            uint8_t       *kwd = (uint8_t *)(uintptr_t)d->kwd[L];
            uint8_t       *kws = (uint8_t *)(uintptr_t)d->kws[L];
            const uint8_t *pkv = (const uint8_t *)(uintptr_t)d->swa_kv[L];
            const uint8_t *psc = (const uint8_t *)(uintptr_t)d->swa_sc[L];
            for (uint32_t k = 0u; k < n_rows; ++k) {
                const uint32_t pos = lo + k;
                const uint32_t pidx = (pos / STEP1_HO_PAGE_TOKENS) - lp0;
                if (pidx >= STEP1_HI_MAX_PAGES) return -1;
                const uint32_t pp = d->swa_page_ids[pidx];
                if (pp >= d->swa_pages) return -1;
                const uint32_t phys_row = pp * STEP1_HO_PAGE_TOKENS + (pos % STEP1_HO_PAGE_TOKENS);
                const uint32_t ring_row = ring_base + (pos % STEP1_HO_RING_SLOTS);
                memcpy(kwd + (size_t)ring_row * STEP1_HO_SWA_DATA_ROW,
                       pkv + (size_t)phys_row * STEP1_HO_SWA_DATA_ROW, STEP1_HO_SWA_DATA_ROW);
                memcpy(kws + (size_t)ring_row * STEP1_HO_SWA_SCALE_ROW,
                       psc + (size_t)phys_row * STEP1_HO_SWA_SCALE_ROW, STEP1_HO_SWA_SCALE_ROW);
            }
        }
    }

    if (seq_len & 1u) {
        if (d->prior_slot >= d->n_prev_slots || d->cstate_bytes < STEP1_HO_COMP_RING * STEP1_HO_COMP_ROW_B)
            return -1;
        const uint32_t ring_idx = (seq_len - 1u) % STEP1_HO_COMP_RING;
        const size_t ring_off = (size_t)d->step_slot * (size_t)d->cstate_bytes +
                                (size_t)ring_idx * STEP1_HO_COMP_ROW_B;
        const size_t prev_off = (size_t)d->prior_slot * STEP1_HO_COMP_ROW_B;
        for (uint32_t o = 0u; o < STEP1_HO_COMP_OWNERS; ++o) {
            if (!d->ckv[o] || !d->cscore[o] || !d->prev_v[o] || !d->prev_g[o]) return -1;
            memcpy((uint8_t *)(uintptr_t)d->ckv[o] + ring_off,
                   (const uint8_t *)(uintptr_t)d->prev_v[o] + prev_off, STEP1_HO_COMP_ROW_B);
            memcpy((uint8_t *)(uintptr_t)d->cscore[o] + ring_off,
                   (const uint8_t *)(uintptr_t)d->prev_g[o] + prev_off, STEP1_HO_COMP_ROW_B);
        }
    }
    return 0;
}
