// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* The object set of an 8-rank server: one text file, the same on both trays. One entry a line, # starts a comment:
 *   target_weights tile16|rows    how the objects read wqkv, wqb, woa, wob, iqw
 *   draft_weights  tile16|rows
 *   registry SHA PATH             the list of known objects (below)
 *   r0_target SHA PATH  ..  r7_target, r0_draft .. r7_draft, wt_copy, hi_copy
 * A path is relative to this file. Nothing has a default: an object cannot say which weights it reads.
 * The registry has one object a line: SHA KIND RANK NAME, KIND = target, draft or blocked, RANK = 0 .. 7
 * (- for blocked). A rank object that is not in it, is blocked, or has another kind or rank ends the start. */
#ifndef STEP1_TP8_SET_H
#define STEP1_TP8_SET_H
#include "step1_gpu4.h"
typedef struct {
    int  target_tile16, draft_tile16;
    char registry[512], sha[16][65], path[16][512];     /* rank * 2 + draft */
    char wt_path[512], wt_sha[65], hi_path[512], hi_sha[65];
    char set_sha[65];                                   /* of everything above except the paths */
} Step1Tp8Set;
/* Reads the file and the registry and checks the objects of ranks rank0 .. rank0 + 3 and the two copy kernels on disk. */
int step1_tp8_set_load(const char *file, int rank0, Step1Tp8Set *out, char *err, size_t cap);
/* The part of this tray in the form of the 4-rank server. */
void step1_tp8_set_local(const Step1Tp8Set *s, int rank0, Step1Gpu4Manifest *m);
#endif
