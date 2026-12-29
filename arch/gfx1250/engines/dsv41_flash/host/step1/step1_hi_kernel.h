// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Copy of a request's window rows and compressor state into the rings of the one-launch step, by the GPU: one launch per
 * rank (175 groups x 64 threads, no LDS, no scratch), queued before the target with a barrier, in place of the CPU's copy
 * through the PCIe window (11.65 MB for 4 ranks).
 *   - Host validates all trailing SWA page-table entries [lo, seq_len) (lo = max(0, seq_len-128),
 *     spanning at most 9 pages) in step1_hi_desc_build() and embeds the resolved physical page
 *     IDs directly in Step1HiDesc, failing closed before launch on any invalid page.
 *   - WGs 0..171 (43 SWA layers x 4 stripes) copy [lo, seq_len) from paged swa_kv/swa_sc to
 *     flat rings kwd/kws (512 B E4M3 data + 16 B E8M0 scale per row).
 *   - WGs 172..174 (3 ratio-2 compressor owners) copy the active odd compressor tail from
 *     prev_v/prev_g[prior_slot] to ckv/cscore[step_slot][(seq_len - 1) % 7] when seq_len & 1.
 */
#ifndef DSV41_STEP1_HI_KERNEL_H
#define DSV41_STEP1_HI_KERNEL_H

#include "step1_handoff.h"

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    STEP1_HI_SWA_STRIPES = 4u,                                          /* 4 WGs/layer (<= 32 rows/WG) */
    STEP1_HI_SWA_WGS     = STEP1_HO_SWA_LAYERS * STEP1_HI_SWA_STRIPES,  /* 172 SWA WGs */
    STEP1_HI_WGS         = STEP1_HI_SWA_WGS + STEP1_HO_COMP_OWNERS,     /* 175 WGs total */
    STEP1_HI_THREADS     = 64u,                                         /* 64 threads/WG (8 B/lane = 512 B) */
    STEP1_HI_LDS_BYTES   = 0u,
    STEP1_HI_SCRATCH_BPL = 0u,
    STEP1_HI_MAX_PAGES   = 9u                                           /* max pages for 128 trailing tokens */
};

/* Flat POD device descriptor uploaded on !same_owner (1,536 B = 0x600) and passed to step1_hi_copy_kernel. */
typedef struct {
    uint64_t kwd[STEP1_HO_SWA_LAYERS];        /* 0x000: [ring_num_slots * 133][512] E4M3 ring data VAs */
    uint64_t kws[STEP1_HO_SWA_LAYERS];        /* 0x158: [ring_num_slots * 133][16]  E8M0 ring scale VAs */
    uint64_t swa_kv[STEP1_HO_SWA_LAYERS];     /* 0x2B0: [swa_pages * 16][512]       E4M3 paged data VAs */
    uint64_t swa_sc[STEP1_HO_SWA_LAYERS];     /* 0x408: [swa_pages * 16][16]        E8M0 paged scale VAs */
    uint64_t ckv[STEP1_HO_COMP_OWNERS];       /* 0x560: [num_slots][cstate_bytes]   f32 ring comp VAs */
    uint64_t cscore[STEP1_HO_COMP_OWNERS];    /* 0x578: [num_slots][cstate_bytes]   f32 ring score VAs */
    uint64_t prev_v[STEP1_HO_COMP_OWNERS];    /* 0x590: [n_prev_slots][512]         f32 paged comp VAs */
    uint64_t prev_g[STEP1_HO_COMP_OWNERS];    /* 0x5A8: [n_prev_slots][512]         f32 paged score VAs */
    uint32_t seq_len;                         /* 0x5C0: pre-step committed token count */
    uint32_t step_slot;                       /* 0x5C4: active ring slot index */
    uint32_t prior_slot;                      /* 0x5C8: active paged comp slot if seq_len odd, else NO_TAIL */
    uint32_t cstate_bytes;                    /* 0x5CC: byte stride per slot in ckv/cscore (>= 14336) */
    uint32_t swa_pages;                       /* 0x5D0: physical SWA page pool capacity */
    uint32_t n_prev_slots;                    /* 0x5D4: physical compressor tail slot count */
    uint32_t swa_page_ids[STEP1_HI_MAX_PAGES];/* 0x5D8..0x5FB: validated physical SWA pages for [lo>>4 .. (seq_len-1)>>4] */
    uint32_t reserved;                        /* 0x5FC: zero pad to 0x600 */
} Step1HiDesc;

/* Populate Step1HiDesc from paged/ring views.
 * Validates all trailing SWA page entries [lo, seq_len) and prior_slot exact parity (matching
 * step1_handoff_swa_to_step + step1_handoff_comp_to_step). Returns 0 on success, <0 on error. */
int step1_hi_desc_build(Step1HiDesc *out,
                        const Step1RingSwa *rswa, const Step1PagedSwa *pswa,
                        const Step1RingComp *rcomp, const Step1PagedComp *pcomp,
                        uint32_t seq_len);

/* Bit-identical CPU reference executor for Step1HiDesc (for host/stand-in verification).
 * Interprets all uint64_t fields in *desc as host-accessible pointers (uintptr_t).
 * Returns 0 on success, <0 on invalid bounds. */
int step1_hi_copy_cpu_exec(const Step1HiDesc *desc);

#ifdef __cplusplus
}
#endif
#endif /* DSV41_STEP1_HI_KERNEL_H */
