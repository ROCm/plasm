// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

#ifndef DSV41_SELECT2_H
#define DSV41_SELECT2_H
#include <stdint.h>
#include "dsv41_index_plan.h"

/* All K_SELECT rounds of an index phase in two launches with the same arguments (K_SELECT2).
 * Round 0, filter: each task has `groups` workgroups. They read interleaved parts of the scores and pass on the
 * pairs that can still be in the top k. Round 1, root: one workgroup per task selects the k results from the
 * pairs, in index order, and zeroes the sync words of the task again. */
enum {
    DSV41_SELECT2_LIMIT  = 262144,   /* scores per task, one bit each in LDS */
    DSV41_SELECT2_SLOTS  = 24,       /* groups << cap_shift <= 256 * SLOTS */
    DSV41_SELECT2_QUADS  = 12,       /* 16-byte loads per thread */
    DSV41_SELECT2_GROUPS = 64,       /* filter workgroups per task */
    DSV41_SELECT2_SYNC   = 72,       /* qwords per task */
    DSV41_SELECT2_PAIRS  = 256 * DSV41_SELECT2_SLOTS,   /* qwords per task */
    DSV41_SELECT2_ROWS   = 384,
    DSV41_SELECT2_TASKS  = 2 * DSV41_SELECT2_ROWS,      /* a k=512 task per row, in the reindex source also a k=2048 task */
    DSV41_SELECT2_SMALL_ROWS = 7,    /* up to here: more workgroups per task, SMALL_WGS in total */
    DSV41_SELECT2_SMALL_WGS  = 252
};
typedef struct {
    const uint32_t *scores;          /* finite float32, 16-byte aligned, padded to four */
    const uint32_t *ids;             /* block map with DSV41_SELECT_LIFT, else null */
    uint32_t *ids_out;               /* [k] or null */
    uint32_t *mapped_out;            /* [k] */
    const uint32_t *pids;
    uint64_t *sync;                  /* [SYNC], zero before the first launch */
    uint64_t *pairs;                 /* [PAIRS], scratch */
    uint32_t n, k, flags;
    uint32_t groups, cap_shift, want, quads;   /* dsv41_select2_shape() */
    uint32_t reserved[11];
} Dsv41Select2Task;
typedef struct {
    const Dsv41Select2Task *tasks;
    uint32_t count_a, groups_a, groups_b;      /* tasks [0, count_a) have groups_a workgroups, the others groups_b */
    uint32_t reserved;
} Dsv41Select2Args;
_Static_assert(sizeof(Dsv41Select2Task) == 128 && sizeof(Dsv41Select2Args) == 24, "select2 kernel ABI");

/* Fill groups, cap_shift, want and quads. -1: the kernels do not take this task. */
static inline int dsv41_select2_shape(Dsv41Select2Task *t, uint32_t groups) {
    if (!groups || groups > DSV41_SELECT2_GROUPS || (t->k != 512 && t->k != 2048) || t->n <= t->k || t->n > DSV41_SELECT2_LIMIT ||
        (t->flags & ~15u) || (t->k == 512) != !!(t->flags & DSV41_SELECT_PHYSICAL)) return -1;
    uint32_t mean = (t->k + groups - 1) / groups, root = 0;
    while ((root + 1) * (root + 1) <= mean) root++;
    uint32_t want = mean + 6 * (root + 1) + 20, shift = 7;
    while ((1u << shift) < want + want / 8 + 32) shift++;
    /* pass on more pairs where the same capacity has room */
    const uint32_t cap = 1u << shift, top = cap * 7 / 8 - 16;
    uint32_t more = want * 5 / 4 > cap * 3 / 4 ? want * 5 / 4 : cap * 3 / 4;
    if (more > top) more = top;
    t->groups = groups;
    t->cap_shift = shift;
    t->want = more > want ? more : want;
    const uint32_t units = ((t->n + 7) / 8 + groups - 1) / groups;   /* of eight scores, per workgroup */
    t->quads = (2 * units + 255) / 256;
    return shift <= 9 && (groups << shift) <= DSV41_SELECT2_PAIRS && t->quads <= DSV41_SELECT2_QUADS ? 0 : -1;
}

/* fewest filter workgroups for a task, 0 if no count fits */
static inline uint32_t dsv41_select2_min_groups(uint32_t n, uint32_t k, uint32_t flags) {
    for (uint32_t g = 1; g <= DSV41_SELECT2_GROUPS; ++g) {
        Dsv41Select2Task t = {.n = n, .k = k, .flags = flags};
        if (!dsv41_select2_shape(&t, g)) return g;
    }
    return 0;
}

/* The round-0 task a final task gets its scores from. cur: a cursor per round, the lists have the same order. */
static inline const Dsv41SelectTask *dsv41_select2_leaf(const Dsv41IndexPlan *p, const Dsv41SelectTask *root, uint32_t cur[2]) {
    const Dsv41SelectTask *leaf = root;
    for (int l = 1; l >= 0; --l) {
        const Dsv41SelectTask *t = p->tasks[l];
        const uint32_t n = p->select_count[l];
        uint32_t j = cur[l];
        if (j >= n || !t[j].values_out || t[j].values_out != leaf->scores)
            for (j = 0; j < n && (!t[j].values_out || t[j].values_out != leaf->scores); ++j) {}
        if (j >= n) break;
        leaf = t + j;
        if (j >= cur[l]) cur[l] = j + 1;
    }
    return leaf;
}

/* sync and pairs: SYNC and PAIRS qwords for each of 2 * max_rows tasks. tasks: 64-byte aligned, read by the GPU.
 * Returns the filter workgroup count (the root launch has select_count[2]), or 0 if the phase keeps its rounds. */
static inline uint32_t dsv41_select2_plan(const Dsv41IndexPlan *p, uint32_t max_rows, uint64_t *sync, uint64_t *pairs,
                                          Dsv41Select2Task *tasks, Dsv41Select2Args *args) {
    const uint32_t roots = p->select_count[2];
    if (max_rows > DSV41_SELECT2_ROWS) max_rows = DSV41_SELECT2_ROWS;
    if (!roots || roots > 2 * max_rows) return 0;
    uint32_t count[2] = {0, 0}, n[2] = {0, 0}, flags[2] = {0, 0}, cur[2] = {0, 0};   /* [0] k = 512, [1] k = 2048 */
    for (uint32_t i = 0; i < roots; ++i) count[p->tasks[2][i].k != 512]++;
    if (!count[0] || count[0] > max_rows || (count[1] && count[1] != count[0])) return 0;
    uint32_t at[2] = {0, count[0]};
    for (uint32_t i = 0; i < roots; ++i) {
        const Dsv41SelectTask *root = &p->tasks[2][i], *leaf = dsv41_select2_leaf(p, root, cur);
        const int b = root->k != 512, lift = (leaf->flags & DSV41_SELECT_LIFT) != 0;
        const uint32_t fl = (leaf->flags & (DSV41_SELECT_BLOCKS | DSV41_SELECT_LIFT)) |
                            (root->flags & (DSV41_SELECT_PHYSICAL | DSV41_SELECT_RATIO2)), a = at[b]++;
        if (!leaf->scores || ((uintptr_t)leaf->scores & 15) || (lift && !leaf->ids) || !root->mapped_out || !root->pids || !sync || !pairs) return 0;
        tasks[a] = (Dsv41Select2Task){.scores = leaf->scores, .ids = lift ? leaf->ids : 0, .ids_out = root->ids_out,
            .mapped_out = root->mapped_out, .pids = root->pids, .sync = sync + (uint64_t)a * DSV41_SELECT2_SYNC,
            .pairs = pairs + (uint64_t)a * DSV41_SELECT2_PAIRS, .n = leaf->n, .k = root->k, .flags = fl};
        if (leaf->n > n[b]) { n[b] = leaf->n; flags[b] = fl; }
    }
    const uint32_t ga_min = dsv41_select2_min_groups(n[0], 512, flags[0]);
    const uint32_t gb_min = count[1] ? dsv41_select2_min_groups(n[1], 2048, flags[1]) : 0;
    if (!ga_min || (count[1] && !gb_min)) return 0;
    uint32_t ga = ga_min, gb = gb_min;
    if (count[0] <= DSV41_SELECT2_SMALL_ROWS) {
        if (count[1] && gb < 7) gb = 7;
        const uint32_t per = DSV41_SELECT2_SMALL_WGS / count[0];
        if (per > gb && per - gb > ga) ga = per - gb < 42 ? per - gb : 42;
        if (ga < ga_min) ga = ga_min;
    }
    for (uint32_t i = 0; i < count[0]; ++i)
        if (dsv41_select2_shape(tasks + i, ga)) {
            if (ga == ga_min) return 0;
            ga = ga_min; i = (uint32_t)-1;       /* again with the fewest workgroups */
        }
    for (uint32_t i = count[0]; i < roots; ++i)
        if (dsv41_select2_shape(tasks + i, gb)) return 0;
    *args = (Dsv41Select2Args){tasks, count[0], ga, gb, 0};
    return count[0] * ga + count[1] * gb;
}
#endif
