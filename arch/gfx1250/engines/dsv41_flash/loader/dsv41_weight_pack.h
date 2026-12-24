/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * Placement of the small weights (DSV41_WEIGHT_PACK, off by default).
 * The runtime puts every buffer below 2 MB on the next 64 KB step, so a seam's 1.9 MB matrix lies across two 2 MB pages and each
 * scale, norm and bias has an address translation of its own. Packed, the small weights of a layer share a few pages of 2 MB, each one
 * allocation on a 2 MB border: the weights of one kernel stay together, and no weight crosses a border.
 *   level 1   only the two seams of a layer, one page each
 *   level 2   every weight below 2 MB of the layer, in the order of its launches (WP_ORDER); then one page for the step's own small weights
 * Weights of 2 MB and more, and the routed experts, stay where they are: the runtime starts them on a 2 MB border already.
 * Pure host code: no allocation, no device call. */
#ifndef DSV41_WEIGHT_PACK_H
#define DSV41_WEIGHT_PACK_H
#include <stdint.h>
#include "dsv41_step_plan.h"

#define WP_PAGE     (2u << 20)
#define WP_ALIGN    256u
#define WP_MAX_PAGE 16u    /* pages of one layer */

typedef struct {
    uint32_t bytes;        /* in: 1..WP_PAGE */
    uint32_t group;        /* in: weights with the same number are read by the same kernel; equal numbers are neighbours in the list */
    uint32_t page, off;    /* out */
} WpItem;

/* The weights of a layer in the order in which its launches read them: attention half, then FFN half. */
static const uint8_t WP_ORDER[] = {
    W_HC_ATTN, W_WQKV_A, W_QKV_NORMS, W_SINK, W_WQ_B, W_WO_A, W_WO_B, W_COMP, W_INDEX_Q, W_INDEX_K, W_ENG_WKV, W_DPROJ, W_DKV,
    W_HC_FFN, W_ROUTER, W_SH8_GU, W_SH8_DN, W_SH_GU, W_SH_DN };
enum { WP_KINDS = sizeof WP_ORDER / sizeof *WP_ORDER };

/* does field `bytes` of weight wt move at this level? */
static inline int wp_moves(int level, uint32_t wt, uint64_t bytes) {
    if (!bytes || bytes >= WP_PAGE || wt == W_MOE_GU || wt == W_MOE_DN) return 0;
    return level == 2 || (level == 1 && (wt == W_HC_ATTN || wt == W_HC_FFN));
}

/* Fills page and off. A group goes as a whole into the newest page that has room, else into a new page; a group above 2 MB is split
 * between its weights. Returns the number of pages, -1 on a bad list. */
static inline int wp_plan(WpItem *it, uint32_t n) {
    uint32_t used[WP_MAX_PAGE], np = 0;
    for (uint32_t i = 0; i < n; ++i) if (!it[i].bytes || it[i].bytes > WP_PAGE) return -1;
    for (uint32_t i = 0; i < n;) {
        uint32_t j = i;
        uint64_t sum = 0;
        while (j < n && it[j].group == it[i].group) sum += (it[j++].bytes + WP_ALIGN - 1) & ~(uint64_t)(WP_ALIGN - 1);
        const int whole = sum <= WP_PAGE;
        while (i < j) {
            const uint32_t end = whole ? j : i + 1;
            const uint32_t need = whole ? (uint32_t)sum : (it[i].bytes + WP_ALIGN - 1) & ~(WP_ALIGN - 1);
            uint32_t p = np;
            while (p && WP_PAGE - used[p - 1] < need) --p;
            if (p) --p;
            else { if (np == WP_MAX_PAGE) return -1; p = np; used[np++] = 0; }
            for (; i < end; ++i) {
                it[i].page = p; it[i].off = used[p];
                used[p] += (it[i].bytes + WP_ALIGN - 1) & ~(WP_ALIGN - 1);
            }
        }
    }
    return (int)np;
}
#endif
