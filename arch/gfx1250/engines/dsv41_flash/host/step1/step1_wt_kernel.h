// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Descriptor of the copy kernel (kernels/k_dsv41_step1_wt_copy.s) and its CPU reference.
 *
 * Copies the rows that a step has written from the rings to the pages, with one small
 * launch per rank (46 WGs x 64 threads, 0 LDS, 0 scratch), enqueued immediately
 * behind the target launch (barrier=1, acquire=SYSTEM, release=SYSTEM) before kick_and_sync():
 *   - Host validates all 6 SWA page-table entries [seq_len, seq_len + 6) in step1_wt_desc_build()
 *     and embeds the resolved physical page IDs (swa_page0, swa_page1) directly in Step1WtDesc;
 *     an invalid page fails before the launch.
 *   - Reads acc_drafts directly from device VRAM outsl verdict[out_slot][0][0] (no host GTT poll).
 *   - Copies the accepted rows [seq_len, seq_len + acc_drafts + 1) across all 43 SWA
 *     layers (data 512 B + scale 16 B per row):
 *       (a) a concurrent draft launch may overwrite the rejected slots
 *           [seq_len + accepted, seq_len + accepted + 4] in draft rings L40..L42;
 *       (b) rejected rows are not written to the paged SWA pages;
 *       (c) the active odd ratio-2 compressor tail (seq_len_next - 1) % 7 is copied for owners 2, 8, 14 in the same launch when (seq_len + accepted) & 1.
 */
#ifndef DSV41_STEP1_WT_KERNEL_H
#define DSV41_STEP1_WT_KERNEL_H

#include "step1_handoff.h"

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    STEP1_WT_WGS         = STEP1_HO_SWA_LAYERS + STEP1_HO_COMP_OWNERS, /* 46 WGs: 43 SWA + 3 comp */
    STEP1_WT_THREADS     = 64u,                                         /* 64 threads/WG (8 B/lane = 512 B) */
    STEP1_WT_LDS_BYTES   = 0u,
    STEP1_WT_SCRATCH_BPL = 0u
};

/* Flat POD device descriptor uploaded once per step (1,512 B) and passed to step1_wt_copy_kernel. */
typedef struct {
    uint64_t kwd[STEP1_HO_SWA_LAYERS];        /* [ring_num_slots * 133][512] E4M3 ring data VAs */
    uint64_t kws[STEP1_HO_SWA_LAYERS];        /* [ring_num_slots * 133][16]  E8M0 ring scale VAs */
    uint64_t swa_kv[STEP1_HO_SWA_LAYERS];     /* [swa_pages * 16][512]       E4M3 paged data VAs */
    uint64_t swa_sc[STEP1_HO_SWA_LAYERS];     /* [swa_pages * 16][16]        E8M0 paged scale VAs */
    uint64_t ckv[STEP1_HO_COMP_OWNERS];       /* [num_slots][cstate_bytes]   f32 ring comp VAs */
    uint64_t cscore[STEP1_HO_COMP_OWNERS];    /* [num_slots][cstate_bytes]   f32 ring score VAs */
    uint64_t prev_v[STEP1_HO_COMP_OWNERS];    /* [n_prev_slots][512]         f32 paged comp VAs */
    uint64_t prev_g[STEP1_HO_COMP_OWNERS];    /* [n_prev_slots][512]         f32 paged score VAs */
    uint64_t verdict_va;                      /* const int32_t* device VRAM VA of outsl verdict[os][0][0] */
    uint32_t seq_len;                         /* pre-step committed length */
    uint32_t step_slot;                       /* active ring slot index */
    uint32_t dst_prior_slot;                  /* request's paged compressor tail slot (st->slot_base) */
    uint32_t cstate_bytes;                    /* byte stride per slot in ckv/cscore (>= 14336) */
    uint32_t swa_page0;                       /* validated physical SWA page for seq_len >> 4 */
    uint32_t swa_page1;                       /* validated physical SWA page for (seq_len + 5) >> 4 */
    uint32_t swa_pages;                       /* physical SWA page pool capacity */
    uint32_t n_prev_slots;                    /* physical compressor tail slot count */
} Step1WtDesc;

/* Populate a Step1WtDesc from paged/ring views and device VRAM verdict VA.
 * Validates all 6 SWA page entries [seq_len, seq_len + 6) up front and stores swa_page0/swa_page1.
 * Returns 0 on success, <0 on any invalid pointer, page entry, or bounds violation. */
int step1_wt_desc_build(Step1WtDesc *out,
                        const Step1RingSwa *rswa, const Step1PagedSwa *pswa,
                        const Step1RingComp *rcomp, const Step1PagedComp *pcomp,
                        uint64_t verdict_va, uint32_t seq_len, uint32_t dst_prior_slot);

/* Bit-identical CPU reference executor for Step1WtDesc (for host/stand-in verification).
 * Interprets all uint64_t fields in *desc as host-accessible pointers (uintptr_t).
 * Returns 0 on success, <0 on invalid verdict/bounds. */
int step1_wt_copy_cpu_exec(const Step1WtDesc *desc);

#ifdef __cplusplus
}
#endif
#endif /* DSV41_STEP1_WT_KERNEL_H */
