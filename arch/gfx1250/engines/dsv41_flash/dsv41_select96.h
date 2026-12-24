// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// One selection launch for up to 96 rows: the kernel of dsv41_select1.h with a list that names the task of
// every workgroup, so each task gets the workgroups that its own length needs.
#ifndef DSV41_SELECT96_H
#define DSV41_SELECT96_H
#include "dsv41_select1.h"
enum {
    DSV41_SELECT96_ROWS = 96,
    DSV41_SELECT96_TASKS = 192,     // 96 rows, and their 96 block lists in the source layer
    DSV41_SELECT96_SLOTS = 20,      // groups << cap_shift <= 256 * SLOTS. 154 VGPRs: three workgroups per CU
    DSV41_SELECT96_QUADS = 12,      // 16-byte loads per thread: up to 12,288 scores per workgroup
    DSV41_SELECT96_PAIRS = 256*DSV41_SELECT96_SLOTS,
    DSV41_SELECT96_WGS = 4096       // capacity of the owner list
};
typedef struct {
    const Dsv41Select1Task *tasks;
    const unsigned DSV41_GLOBAL *owner;        // [grid] task << 8 | workgroup in the task
    unsigned count, reserved;
} Dsv41Select96Args;
typedef char dsv41_sel96_args[(sizeof(Dsv41Select96Args)==24)?1:-1];
#if !defined(__AMDGCN__)
/* Fill groups, cap_shift, want and quads of one task: the fewest workgroups that can hold its scores and winners.
 * Returns 0, or -1 if the task needs the old kernels. */
static inline int dsv41_select96_shape(Dsv41Select1Task *t) {
    if (!t || (t->k!=512 && t->k!=2048) || t->n<=t->k || t->n>DSV41_SELECT1_LIMIT || !t->scores || ((uintptr_t)t->scores&15) ||
        !t->mapped_out || !t->pids || !t->sync || !t->pairs) return -1;
    if ((t->flags&~15u) || ((t->flags&DSV41_SELECT_LIFT) && (!t->ids || t->ids_out))) return -1;
    if ((t->k==512)!=!!(t->flags&DSV41_SELECT_PHYSICAL)) return -1;
    const unsigned units=(t->n+7)/8, per=DSV41_SELECT96_QUADS*128;   /* units of eight scores: all, and at most in a workgroup */
    unsigned g=(units+per-1)/per;
    if (g<(t->k==512?2u:7u)) g=t->k==512?2:7;
    for (; g<=DSV41_SELECT1_GROUPS; g++) {
        unsigned mean=(t->k+g-1)/g, root=0, cap=7;
        while ((root+1)*(root+1)<=mean) root++;
        const unsigned want=mean+6*(root+1)+20;
        while ((1u<<cap)<want+want/8+32) cap++;
        if (cap>9) continue;
        if ((g<<cap)>DSV41_SELECT96_PAIRS) return -1;               /* does not shrink with more workgroups */
        t->groups=g; t->want=want; t->cap_shift=cap;
        const unsigned mine=(units+g-1)/g;
        t->quads=(2*mine+255)/256;
        return t->quads<=DSV41_SELECT96_QUADS ? 0 : -1;
    }
    return -1;
}
#endif
#endif
