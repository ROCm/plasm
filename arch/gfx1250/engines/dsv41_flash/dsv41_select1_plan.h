// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Host side: turn the two or three K_SELECT launches of an index plan into one K_SELECT1 launch. */
#ifndef DSV41_SELECT1_PLAN_H
#define DSV41_SELECT1_PLAN_H
#include "dsv41_index_plan.h"
#include "dsv41_select1.h"
enum { DSV41_SELECT1_TASKS=14, DSV41_SELECT1_WGS=252, DSV41_SELECT1_PAIRS=256*DSV41_SELECT1_SLOTS };
/* sync: TASKS*SYNC qwords, zero before the first launch and never written by the host again.
 * pairs: TASKS*PAIRS qwords of scratch. tasks: device-readable, 64-byte aligned.
 * Returns the workgroup count (<= 256), or 0 if this step keeps the old launches. */
static inline unsigned dsv41_select1_plan(const Dsv41IndexPlan *p, unsigned long long *sync, unsigned long long *pairs,
                                          Dsv41Select1Task *tasks, const Dsv41Select1Task *tasks_va, Dsv41Select1Args *args) {
    const unsigned roots=p->select_count[2];
    unsigned dense=0, blocks=0;
    if (!roots || roots>DSV41_SELECT1_TASKS) return 0;
    for (unsigned i=0;i<roots;i++) if (p->tasks[2][i].k==512) dense++; else blocks++;
    if (blocks && blocks!=dense) return 0;
    const unsigned per=DSV41_SELECT1_WGS/dense, gb=blocks?7:0;
    if (dense>7) return 0;
    const unsigned ga=per-gb<42?per-gb:42;
    unsigned ia=0, ib=dense;
    for (unsigned i=0;i<roots;i++) {
        const Dsv41SelectTask *root=&p->tasks[2][i], *leaf=root;
        for (int l=1;l>=0;l--) {                       /* follow the scores back to the leaf */
            const Dsv41SelectTask *up=0;
            for (unsigned j=0;j<p->select_count[l];j++)
                if (p->tasks[l][j].values_out && p->tasks[l][j].values_out==leaf->scores) { up=&p->tasks[l][j]; break; }
            if (!up) break;
            leaf=up;
        }
        const unsigned at=root->k==512?ia++:ib++;
        Dsv41Select1Task t={0};
        t.scores=leaf->scores; t.ids=leaf->flags&DSV41_SELECT_LIFT?leaf->ids:0;
        t.ids_out=root->ids_out; t.mapped_out=root->mapped_out; t.pids=root->pids;
        t.sync=sync+at*DSV41_SELECT1_SYNC; t.pairs=pairs+at*DSV41_SELECT1_PAIRS;
        t.n=leaf->n; t.k=root->k;
        t.flags=(leaf->flags&(DSV41_SELECT_BLOCKS|DSV41_SELECT_LIFT))|(root->flags&(DSV41_SELECT_PHYSICAL|DSV41_SELECT_RATIO2));
        if (dsv41_select1_shape(&t,root->k==512?ga:gb)) return 0;
        tasks[at]=t;
    }
    *args=(Dsv41Select1Args){tasks_va,dense,ga,gb,0};
    return dense*ga+blocks*gb;
}
#endif
