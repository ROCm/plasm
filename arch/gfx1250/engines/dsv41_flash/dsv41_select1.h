// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
#ifndef DSV41_SELECT1_H
#define DSV41_SELECT1_H
#include "dsv41_select.h"
// One launch for a whole selection tree. Each task has `groups` workgroups.
// They read interleaved parts of the scores and pass on what can still win.
// Workgroup 0 of the task then picks the exact k winners in index order.
enum {
    DSV41_SELECT1_LIMIT = 262144,   // scores per task, one bit each in LDS
    DSV41_SELECT1_SLOTS = 24,       // groups << cap_shift <= 256 * SLOTS
    DSV41_SELECT1_QUADS = 6,        // 16-byte loads per thread
    DSV41_SELECT1_GROUPS = 64,      // workgroups per task
    DSV41_SELECT1_SYNC = 72         // qwords per task in the sync buffer
};
typedef struct {
    const unsigned DSV41_GLOBAL *scores;       // finite float32, align 16 B, padded to four
    const unsigned DSV41_GLOBAL *ids;          // block map with SELECT_LIFT, else null
    unsigned DSV41_GLOBAL *ids_out;            // [k] or null
    unsigned DSV41_GLOBAL *mapped_out;         // [k]
    const unsigned DSV41_GLOBAL *pids;
    unsigned long long DSV41_GLOBAL *sync;     // [SYNC], zero before the first launch
    unsigned long long DSV41_GLOBAL *pairs;    // [256 * SLOTS] scratch, all readable
    unsigned n, k, flags;
    unsigned groups, cap_shift, want, quads;   // see dsv41_select1_shape()
    unsigned reserved[11];
} Dsv41Select1Task;
typedef struct {
    const Dsv41Select1Task *tasks;
    unsigned count_a, groups_a, groups_b;      // tasks [0,count_a) have groups_a, the rest groups_b
    unsigned reserved;
} Dsv41Select1Args;
typedef char dsv41_sel1_size[(sizeof(Dsv41Select1Task)==128)?1:-1];
typedef char dsv41_sel1_args[(sizeof(Dsv41Select1Args)==24)?1:-1];
#if !defined(__AMDGCN__)
#include <stdint.h>
/* Fill groups, cap_shift, want and quads. Returns 0, or -1 if the task needs the old kernels. */
static inline int dsv41_select1_shape(Dsv41Select1Task *t, unsigned groups) {
    if (!t || !groups || groups>DSV41_SELECT1_GROUPS || (t->k!=512 && t->k!=2048) ||
        t->n<=t->k || t->n>DSV41_SELECT1_LIMIT || !t->scores || ((uintptr_t)t->scores&15) ||
        !t->mapped_out || !t->pids || !t->sync || !t->pairs) return -1;
    if ((t->flags&~15u) || ((t->flags&DSV41_SELECT_LIFT) && (!t->ids || t->ids_out))) return -1;   // lifted rows and an id list never go together
    if ((t->k==512)!=!!(t->flags&DSV41_SELECT_PHYSICAL)) return -1;
    unsigned mean=(t->k+groups-1)/groups, root=0;
    while ((root+1)*(root+1)<=mean) root++;
    t->groups=groups;
    t->want=mean+6*(root+1)+20;
    t->cap_shift=7;
    while ((1u<<t->cap_shift)<t->want+t->want/8+32) t->cap_shift++;
    unsigned units=((t->n+7)/8+groups-1)/groups;   /* units of eight scores per workgroup */
    t->quads=(2*units+255)/256;
    return t->cap_shift<=9 && (groups<<t->cap_shift)<=256*DSV41_SELECT1_SLOTS && t->quads<=DSV41_SELECT1_QUADS ? 0 : -1;
}
#endif
#endif
