/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * Host side (freestanding C): turn the K_SELECT rounds of an index plan into one K_SELECT1 launch.
 * Supports both small-batch decode (<= 7 rows, filling up to 252 WGs) and wide c64 decode
 * (select1_min: minimum valid groups per task), up to max_rows rows: 384, with DSV41_SELECT_W3_1024=1 1,024.
 */
#ifndef DSV41_SELECT1_PLAN_H
#define DSV41_SELECT1_PLAN_H
#include "dsv41_index_plan.h"
#include "dsv41_select1.h"

enum {
    DSV41_SELECT1_CAP_ROWS  = 1024,                     /* compile-time row capacity: PL_SEL1_W3_MAX_M */
    DSV41_SELECT1_DEF_ROWS  = 256,                      /* default wide row ceiling (c64 M=160/192..256) */
    DSV41_SELECT1_TASKS     = 2 * DSV41_SELECT1_CAP_ROWS, /* 2048 max tasks (1024 dense + 1024 block) */
    DSV41_SELECT1_WGS_SMALL = 252,                      /* small-batch (dense <= 7) target WG budget */
    DSV41_SELECT1_PAIRS     = 256 * DSV41_SELECT1_SLOTS /* 6144 u64 = 49,152 B/task */
};

/* Minimum valid workgroup count g in [1..DSV41_SELECT1_GROUPS] for a task of size max_n (select1_min). */
static inline unsigned dsv41_select1_min_groups(unsigned max_n, unsigned k, unsigned flags) {
    static const unsigned dummy_u = 0;
    static unsigned long long dummy_w = 0;
    unsigned dummy_out = 0;
    for (unsigned g = 1; g <= DSV41_SELECT1_GROUPS; ++g) {
        Dsv41Select1Task t;
        t.scores = (const unsigned *)(uintptr_t)0x1000u;
        t.ids = (flags & DSV41_SELECT_LIFT) ? &dummy_u : 0;
        t.ids_out = 0;
        t.mapped_out = &dummy_out;
        t.pids = &dummy_u;
        t.sync = &dummy_w;
        t.pairs = &dummy_w;
        t.n = max_n;
        t.k = k;
        t.flags = flags;
        if (dsv41_select1_shape(&t, g) == 0) return g;
    }
    return 0;
}

/* Locate leaf task for root i using O(1) amortized monotonic cursors (with fallback scan). */
static inline const Dsv41SelectTask *dsv41_select1_leaf(const Dsv41IndexPlan *p, const Dsv41SelectTask *root,
                                                        unsigned *c1, unsigned *c0) {
    const Dsv41SelectTask *leaf = root;
    for (int l = 1; l >= 0; --l) {
        unsigned *cur = l == 1 ? c1 : c0;
        const unsigned n = p->select_count[l];
        const Dsv41SelectTask *up = 0;
        if (*cur < n && p->tasks[l][*cur].values_out && p->tasks[l][*cur].values_out == leaf->scores) {
            up = &p->tasks[l][(*cur)++];
        } else {
            for (unsigned j = 0; j < n; ++j) {
                if (p->tasks[l][j].values_out && p->tasks[l][j].values_out == leaf->scores) {
                    up = &p->tasks[l][j];
                    if (j >= *cur) *cur = j + 1;
                    break;
                }
            }
        }
        if (!up) break;
        leaf = up;
    }
    return leaf;
}

/* sync: (2*max_rows)*SYNC qwords, zero before the first launch and self-resetting thereafter.
 * pairs: (2*max_rows)*PAIRS qwords of scratch. tasks: device-readable, 64-byte aligned.
 * Returns the workgroup count, or 0 if this phase keeps the separate K_SELECT rounds. */
static inline unsigned dsv41_select1_plan_wide(const Dsv41IndexPlan *p, unsigned max_rows,
                                               unsigned long long *sync, unsigned long long *pairs,
                                               Dsv41Select1Task *tasks, const Dsv41Select1Task *tasks_va,
                                               Dsv41Select1Args *args) {
    const unsigned roots = p->select_count[2];
    if (!max_rows || max_rows > DSV41_SELECT1_CAP_ROWS) max_rows = DSV41_SELECT1_CAP_ROWS;
    if (!roots || roots > 2u * max_rows || roots > DSV41_SELECT1_TASKS) return 0;

    unsigned dense = 0, blocks = 0;
    unsigned max_na = 0, max_nb = 0;
    unsigned flags_a = 0, flags_b = 0;
    const Dsv41SelectTask *leaves[DSV41_SELECT1_TASKS];
    unsigned c1 = 0, c0 = 0;

    for (unsigned i = 0; i < roots; ++i) {
        const Dsv41SelectTask *root = &p->tasks[2][i];
        const Dsv41SelectTask *leaf = dsv41_select1_leaf(p, root, &c1, &c0);
        leaves[i] = leaf;
        const unsigned fl = (leaf->flags & (DSV41_SELECT_BLOCKS | DSV41_SELECT_LIFT)) |
                            (root->flags & (DSV41_SELECT_PHYSICAL | DSV41_SELECT_RATIO2));
        if (root->k == 512) {
            dense++;
            if (leaf->n > max_na) { max_na = leaf->n; flags_a = fl; }
        } else {
            blocks++;
            if (leaf->n > max_nb) { max_nb = leaf->n; flags_b = fl; }
        }
    }
    if (!dense || dense > max_rows || (blocks && blocks != dense)) return 0;

    const unsigned ga_min = dsv41_select1_min_groups(max_na, 512, flags_a);
    const unsigned gb_min = blocks ? dsv41_select1_min_groups(max_nb, 2048, flags_b) : 0;
    if (!ga_min || (blocks && !gb_min)) return 0;

    unsigned ga, gb;
    if (dense <= 7u) {
        gb = blocks ? (gb_min > 7u ? gb_min : 7u) : 0u;
        const unsigned per = DSV41_SELECT1_WGS_SMALL / dense;
        ga = per > gb ? (per - gb < 42u ? per - gb : 42u) : ga_min;
        if (ga < ga_min) ga = ga_min;
    } else {
        /* Wide c64 select1_min: minimum valid groups per task (e.g. @142K: p0 ga=12, p1 ga=24/gb=7, p2 ga=3). */
        ga = ga_min;
        gb = gb_min;
    }

    unsigned ia = 0, ib = dense;
    for (unsigned i = 0; i < roots; ++i) {
        const Dsv41SelectTask *root = &p->tasks[2][i];
        const Dsv41SelectTask *leaf = leaves[i];
        const unsigned at = root->k == 512 ? ia++ : ib++;
        Dsv41Select1Task t;
        unsigned char *zp = (unsigned char *)&t;
        for (unsigned z = 0; z < sizeof t; ++z) zp[z] = 0;
        t.scores = leaf->scores;
        t.ids = (leaf->flags & DSV41_SELECT_LIFT) ? leaf->ids : 0;
        t.ids_out = root->ids_out;
        t.mapped_out = root->mapped_out;
        t.pids = root->pids;
        t.sync = sync + (unsigned long long)at * DSV41_SELECT1_SYNC;
        t.pairs = pairs + (unsigned long long)at * DSV41_SELECT1_PAIRS;
        t.n = leaf->n;
        t.k = root->k;
        t.flags = (leaf->flags & (DSV41_SELECT_BLOCKS | DSV41_SELECT_LIFT)) |
                  (root->flags & (DSV41_SELECT_PHYSICAL | DSV41_SELECT_RATIO2));
        if (dsv41_select1_shape(&t, root->k == 512 ? ga : gb)) {
            if (dense <= 7u && root->k == 512 && ga != ga_min) {
                /* Retry once with select1_min ga_min if small-batch ga exceeded SLOTS on large n. */
                ga = ga_min;
                if (dsv41_select1_shape(&t, ga)) return 0;
                /* Dense tasks of this step that are already in the table need the same shape. */
                for (unsigned j = 0; j < at; ++j)
                    if (dsv41_select1_shape(&tasks[j], ga)) return 0;
            } else {
                return 0;
            }
        }
        tasks[at] = t;
    }
    *args = (Dsv41Select1Args){tasks_va, dense, ga, gb, 0};
    return dense * ga + blocks * gb;
}

static inline unsigned dsv41_select1_plan(const Dsv41IndexPlan *p, unsigned long long *sync, unsigned long long *pairs,
                                          Dsv41Select1Task *tasks, const Dsv41Select1Task *tasks_va, Dsv41Select1Args *args) {
    return dsv41_select1_plan_wide(p, DSV41_SELECT1_DEF_ROWS, sync, pairs, tasks, tasks_va, args);
}

/* Minimum valid workgroup count for v4 lock-free 2-launch select (max_quads = 12). */
static inline unsigned dsv41_select1_min_groups_ex(unsigned max_n, unsigned k, unsigned flags, unsigned max_quads, unsigned limit) {
    static const unsigned dummy_u = 0;
    static unsigned long long dummy_w = 0;
    unsigned dummy_out = 0;
    for (unsigned g = 1; g <= DSV41_SELECT1_GROUPS; ++g) {
        Dsv41Select1Task t;
        t.scores = (const unsigned *)(uintptr_t)0x1000u;
        t.ids = (flags & DSV41_SELECT_LIFT) ? &dummy_u : 0;
        t.ids_out = 0;
        t.mapped_out = &dummy_out;
        t.pids = &dummy_u;
        t.sync = &dummy_w;
        t.pairs = &dummy_w;
        t.n = max_n;
        t.k = k;
        t.flags = flags;
        if (dsv41_select1_shape_lim(&t, g, max_quads, 0, limit) == 0) return g;
    }
    return 0;
}

/* Minimum valid workgroup count for W3 full select (allows short rows 1 <= n <= k and long rows up to 1,048,576). */
static inline unsigned dsv41_select1_min_groups_full(unsigned max_n, unsigned k, unsigned flags, unsigned max_quads, unsigned limit) {
    static const unsigned dummy_u = 0;
    static unsigned long long dummy_w = 0;
    unsigned dummy_out = 0;
    for (unsigned g = 1; g <= DSV41_SELECT1_GROUPS; ++g) {
        Dsv41Select1Task t;
        t.scores = (const unsigned *)(uintptr_t)0x1000u;
        t.ids = (flags & DSV41_SELECT_LIFT) ? &dummy_u : 0;
        t.ids_out = 0;
        t.mapped_out = &dummy_out;
        t.pids = &dummy_u;
        t.sync = &dummy_w;
        t.pairs = &dummy_w;
        t.n = max_n;
        t.k = k;
        t.flags = flags;
        if (dsv41_select1_shape_full(&t, g, max_quads, 0, limit) == 0) return g;
    }
    return 0;
}

/* Plan for v4 lock-free 2-launch select (s2_c32_q12_bw: max_quads=12, boosted want within same cap_shift).
 * Same Dsv41Select1Task / Dsv41Select1Args ABI and sync/pairs capacity as dsv41_select1_plan_wide.
 * Returns Pass 1 (filter) workgroup count, or 0 if this phase falls back to K_SELECT rounds.
 * Pass 2 (root) launches with p->select_count[2] workgroups (1 WG per task) using the same args.
 * mixed (W3 kernels only): rows of any lengths in one launch. A row of at most 16,384 keys has no block task, and a task may have up to
 * DSV41_SELECT1_LIMIT_W3 scores. Without it one such row sends the whole layer back to the K_SELECT rounds. */
static inline unsigned dsv41_select2_plan_mixed(const Dsv41IndexPlan *p, unsigned max_rows,
                                                  unsigned long long *sync, unsigned long long *pairs,
                                                  Dsv41Select1Task *tasks, const Dsv41Select1Task *tasks_va,
                                                  Dsv41Select1Args *args, int mixed) {
    const unsigned limit = mixed ? DSV41_SELECT1_LIMIT_W3 : DSV41_SELECT1_LIMIT;
    const unsigned roots = p->select_count[2];
    if (!max_rows || max_rows > DSV41_SELECT1_CAP_ROWS) max_rows = DSV41_SELECT1_CAP_ROWS;
    if (!roots || roots > 2u * max_rows || roots > DSV41_SELECT1_TASKS) return 0;

    unsigned dense = 0, blocks = 0;
    unsigned max_na = 0, max_nb = 0;
    unsigned flags_a = 0, flags_b = 0;
    const Dsv41SelectTask *leaves[DSV41_SELECT1_TASKS];
    unsigned c1 = 0, c0 = 0;

    for (unsigned i = 0; i < roots; ++i) {
        const Dsv41SelectTask *root = &p->tasks[2][i];
        const Dsv41SelectTask *leaf = dsv41_select1_leaf(p, root, &c1, &c0);
        leaves[i] = leaf;
        const unsigned fl = (leaf->flags & (DSV41_SELECT_BLOCKS | DSV41_SELECT_LIFT)) |
                            (root->flags & (DSV41_SELECT_PHYSICAL | DSV41_SELECT_RATIO2));
        if (root->k == 512) {
            dense++;
            if (leaf->n > max_na) { max_na = leaf->n; flags_a = fl; }
        } else {
            blocks++;
            if (leaf->n > max_nb) { max_nb = leaf->n; flags_b = fl; }
        }
    }
    if (!dense || dense > max_rows || (mixed ? blocks > dense : (blocks && blocks != dense))) return 0;

    const unsigned ga_min = dsv41_select1_min_groups_ex(max_na, 512, flags_a, DSV41_SELECT1_QUADS_V4, limit);
    const unsigned gb_min = blocks ? dsv41_select1_min_groups_ex(max_nb, 2048, flags_b, DSV41_SELECT1_QUADS_V4, limit) : 0;
    if (!ga_min || (blocks && !gb_min)) return 0;

    unsigned ga, gb;
    if (dense <= 7u) {
        gb = blocks ? (gb_min > 7u ? gb_min : 7u) : 0u;
        const unsigned per = DSV41_SELECT1_WGS_SMALL / dense;
        ga = per > gb ? (per - gb < 42u ? per - gb : 42u) : ga_min;
        if (ga < ga_min) ga = ga_min;
    } else {
        /* Wide c64 s2_c32_q12_bw: minimum valid groups at QUADS<=12 (@142K: p0 ga=6, p1 ga=12/gb=7, p2 ga=2). */
        ga = ga_min;
        gb = gb_min;
    }

    unsigned ia = 0, ib = dense;
    for (unsigned i = 0; i < roots; ++i) {
        const Dsv41SelectTask *root = &p->tasks[2][i];
        const Dsv41SelectTask *leaf = leaves[i];
        const unsigned at = root->k == 512 ? ia++ : ib++;
        Dsv41Select1Task t;
        unsigned char *zp = (unsigned char *)&t;
        for (unsigned z = 0; z < sizeof t; ++z) zp[z] = 0;
        t.scores = leaf->scores;
        t.ids = (leaf->flags & DSV41_SELECT_LIFT) ? leaf->ids : 0;
        t.ids_out = root->ids_out;
        t.mapped_out = root->mapped_out;
        t.pids = root->pids;
        t.sync = sync + (unsigned long long)at * DSV41_SELECT1_SYNC;
        t.pairs = pairs + (unsigned long long)at * DSV41_SELECT1_PAIRS;
        t.n = leaf->n;
        t.k = root->k;
        t.flags = (leaf->flags & (DSV41_SELECT_BLOCKS | DSV41_SELECT_LIFT)) |
                  (root->flags & (DSV41_SELECT_PHYSICAL | DSV41_SELECT_RATIO2));
        if (dsv41_select1_shape_lim(&t, root->k == 512 ? ga : gb, DSV41_SELECT1_QUADS_V4, 1, limit)) {
            if (dense <= 7u && root->k == 512 && ga != ga_min) {
                ga = ga_min;
                if (dsv41_select1_shape_lim(&t, ga, DSV41_SELECT1_QUADS_V4, 1, limit)) return 0;
                for (unsigned j = 0; j < at; ++j)
                    if (dsv41_select1_shape_lim(&tasks[j], ga, DSV41_SELECT1_QUADS_V4, 1, limit)) return 0;
            } else {
                return 0;
            }
        }
        tasks[at] = t;
    }
    *args = (Dsv41Select1Args){tasks_va, dense, ga, gb, 0};
    return dense * ga + blocks * gb;
}

/* DSV41_SELECT_W3_FULL=1:
 * any mix of 1 <= n <= 1,048,576 keys, never the K_SELECT rounds:
 *   - Short rows 1 <= n <= k (scores may be NULL): filter returns immediately; root emits exact identity mapping.
 *   - Medium rows k < n <= 589,824: routes to q12_s_filter (*use_q22 = 0, round 0) + s_root (round 1).
 *   - Long rows 589,824 < n <= 1,048,576: routes to q22_s_filter (*use_q22 = 1, round 2) + s_root (round 1).
 * Zero arena/sync/pairs change (groups << cap_shift <= 6144 = 256 * SLOTS in all cases). */
static inline unsigned dsv41_select2_plan_full(const Dsv41IndexPlan *p, unsigned max_rows,
                                               unsigned long long *sync, unsigned long long *pairs,
                                               Dsv41Select1Task *tasks, const Dsv41Select1Task *tasks_va,
                                               Dsv41Select1Args *args, int *use_q22) {
    if (use_q22) *use_q22 = 0;
    const unsigned roots = p->select_count[2];
    if (!max_rows || max_rows > DSV41_SELECT1_CAP_ROWS) max_rows = DSV41_SELECT1_CAP_ROWS;
    if (!roots || roots > 2u * max_rows || roots > DSV41_SELECT1_TASKS) return 0;

    unsigned dense = 0, blocks = 0;
    unsigned max_na = 0, max_nb = 0;
    unsigned flags_a = 0, flags_b = 0;
    const Dsv41SelectTask *leaves[DSV41_SELECT1_TASKS];
    unsigned c1 = 0, c0 = 0;

    for (unsigned i = 0; i < roots; ++i) {
        const Dsv41SelectTask *root = &p->tasks[2][i];
        const Dsv41SelectTask *leaf = dsv41_select1_leaf(p, root, &c1, &c0);
        leaves[i] = leaf;
        const unsigned fl = (leaf->flags & (DSV41_SELECT_BLOCKS | DSV41_SELECT_LIFT)) |
                            (root->flags & (DSV41_SELECT_PHYSICAL | DSV41_SELECT_RATIO2));
        if (root->k == 512) {
            dense++;
            if (leaf->n > max_na) { max_na = leaf->n; flags_a = fl; }
        } else {
            blocks++;
            if (leaf->n > max_nb) { max_nb = leaf->n; flags_b = fl; }
        }
    }
    if (!dense || dense > max_rows || blocks > dense) return 0;

    const int q22 = (max_na > DSV41_SELECT1_LIMIT_W3) || (max_nb > DSV41_SELECT1_LIMIT_W3);
    const unsigned max_q = q22 ? DSV41_SELECT1_QUADS_W3_LONG : DSV41_SELECT1_QUADS_V4;
    const unsigned limit = q22 ? DSV41_SELECT1_LIMIT_W3_LONG : DSV41_SELECT1_LIMIT_W3;

    const unsigned ga_min = dsv41_select1_min_groups_full(max_na, 512, flags_a, max_q, limit);
    const unsigned gb_min = blocks ? dsv41_select1_min_groups_full(max_nb, 2048, flags_b, max_q, limit) : 0;
    if (!ga_min || (blocks && !gb_min)) return 0;

    unsigned ga, gb;
    if (max_na <= 512u) {
        ga = ga_min;
        gb = blocks ? gb_min : 0u;
    } else if (dense <= 7u) {
        gb = blocks ? (gb_min > 7u ? gb_min : 7u) : 0u;
        const unsigned per = DSV41_SELECT1_WGS_SMALL / dense;
        ga = per > gb ? (per - gb < 42u ? per - gb : 42u) : ga_min;
        if (ga < ga_min) ga = ga_min;
    } else {
        ga = ga_min;
        gb = gb_min;
    }

    unsigned ia = 0, ib = dense;
    for (unsigned i = 0; i < roots; ++i) {
        const Dsv41SelectTask *root = &p->tasks[2][i];
        const Dsv41SelectTask *leaf = leaves[i];
        const unsigned at = root->k == 512 ? ia++ : ib++;
        Dsv41Select1Task t;
        unsigned char *zp = (unsigned char *)&t;
        for (unsigned z = 0; z < sizeof t; ++z) zp[z] = 0;
        t.scores = leaf->scores;
        t.ids = (leaf->flags & DSV41_SELECT_LIFT) ? leaf->ids : 0;
        t.ids_out = root->ids_out;
        t.mapped_out = root->mapped_out;
        t.pids = root->pids;
        t.sync = sync + (unsigned long long)at * DSV41_SELECT1_SYNC;
        t.pairs = pairs + (unsigned long long)at * DSV41_SELECT1_PAIRS;
        t.n = leaf->n;
        t.k = root->k;
        t.flags = (leaf->flags & (DSV41_SELECT_BLOCKS | DSV41_SELECT_LIFT)) |
                  (root->flags & (DSV41_SELECT_PHYSICAL | DSV41_SELECT_RATIO2));
        if (dsv41_select1_shape_full(&t, root->k == 512 ? ga : gb, max_q, 1, limit)) {
            if (dense <= 7u && root->k == 512 && ga != ga_min) {
                ga = ga_min;
                if (dsv41_select1_shape_full(&t, ga, max_q, 1, limit)) return 0;
                for (unsigned j = 0; j < at; ++j)
                    if (dsv41_select1_shape_full(&tasks[j], ga, max_q, 1, limit)) return 0;
            } else {
                return 0;
            }
        }
        tasks[at] = t;
    }
    if (use_q22) *use_q22 = q22;
    *args = (Dsv41Select1Args){tasks_va, dense, ga, gb, 0};
    return dense * ga + blocks * gb;
}

static inline unsigned dsv41_select2_v4_plan_wide(const Dsv41IndexPlan *p, unsigned max_rows,
                                                  unsigned long long *sync, unsigned long long *pairs,
                                                  Dsv41Select1Task *tasks, const Dsv41Select1Task *tasks_va,
                                                  Dsv41Select1Args *args) {
    return dsv41_select2_plan_mixed(p, max_rows, sync, pairs, tasks, tasks_va, args, 0);
}

#endif
