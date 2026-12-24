// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Host side: turn the two or three K_SELECT launches of an index plan into one K_SELECT96 launch. */
#ifndef DSV41_SELECT96_PLAN_H
#define DSV41_SELECT96_PLAN_H
#include "dsv41_index_plan.h"
#include "dsv41_select96.h"
/* sync: TASKS*DSV41_SELECT1_SYNC qwords, zero before the first launch and never written by the host again.
 * pairs: TASKS*PAIRS qwords of scratch. tasks (64-byte aligned) and owner [WGS]: written here, read by the device.
 * tasks[i] belongs to root i of the plan. The filter workgroups of a task come before its root in the launch order,
 * so a waiting root never keeps its own filters off the device.
 * Returns the workgroup count, or 0 if this step keeps the old launches. Linear in the number of tasks. */
static inline unsigned dsv41_select96_plan(const Dsv41IndexPlan *p, unsigned long long *sync, unsigned long long *pairs,
                                           Dsv41Select1Task *tasks, unsigned *owner,
                                           const Dsv41Select1Task *tasks_va, const unsigned *owner_va, Dsv41Select96Args *args) {
    const unsigned roots=p->select_count[2];
    unsigned at[2]={0,0}, n=0;
    if (!roots || roots>DSV41_SELECT96_TASKS) return 0;
    for (unsigned i=0;i<roots;i++) {
        const Dsv41SelectTask *root=&p->tasks[2][i], *leaf=root;
        for (int l=1;l>=0;l--) {                       /* a level holds its tasks in the order of the roots */
            const unsigned j=at[l];
            if (j>=p->select_count[l] || !p->tasks[l][j].values_out || p->tasks[l][j].values_out!=leaf->scores) break;
            leaf=&p->tasks[l][j]; at[l]++;
        }
        Dsv41Select1Task t;
        t.scores=leaf->scores; t.ids=leaf->flags&DSV41_SELECT_LIFT?leaf->ids:0;
        t.ids_out=root->ids_out; t.mapped_out=root->mapped_out; t.pids=root->pids;
        t.sync=sync+i*DSV41_SELECT1_SYNC; t.pairs=pairs+i*DSV41_SELECT96_PAIRS;
        t.n=leaf->n; t.k=root->k;
        t.flags=(leaf->flags&(DSV41_SELECT_BLOCKS|DSV41_SELECT_LIFT))|(root->flags&(DSV41_SELECT_PHYSICAL|DSV41_SELECT_RATIO2));
        t.groups=t.cap_shift=t.want=t.quads=0;
        for (unsigned j=0;j<11;j++) t.reserved[j]=0;
        if (dsv41_select96_shape(&t) || n+t.groups>DSV41_SELECT96_WGS) return 0;
        for (unsigned g=1;g<t.groups;g++) owner[n++]=i<<8|g;
        owner[n++]=i<<8;
        tasks[i]=t;
    }
    if (at[0]!=p->select_count[0] || at[1]!=p->select_count[1]) return 0;    /* a merge task without its root */
    args->tasks=tasks_va; args->owner=owner_va; args->count=roots; args->reserved=0;
    return n;
}
#endif
