// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* One-launch decode step in the server's main program (build with DSV41_WITH_STEP1, run with DSV41_STEP1=1).
 *
 *   step1_main_check   before anything is loaded: switches, page limits, the nine code objects by SHA-256
 *   step1_main_start   after dsv41_serve_init2: weights, step buffers, bridge, format buffers cleared, attach
 *   step1_main_tick    after every poll: times, log line, and the rows of a lone request's next step
 *   step1_main_report  at the end
 *
 * A lone request decodes in the one-launch step. The engine keeps prefill, every step with two or more requests, and
 * positions above the step's limit. An error or a time-out ends the server; nothing is tried again.
 *
 *   DSV41_STEP1_SET=FILE         the nine code objects: role, SHA-256, path (required; make -C host/step1 writes build/step1.sha256)
 *   DSV41_STEP1_GUARD_STEPS=N    compare the guards of all step buffers after each of the first N steps (default 64)
 *   DSV41_STEP1_PRESHUFFLED=1    wqkv, wqb, woa, wob, iqw of the 40 target layers are stored in tiles (16, 16) (default 1). The start is refused
 *                                unless every target object reads the layout that is loaded. Memory: no byte more
 *   DSV41_STEP1_DRAFT_PRESHUFFLED=1   The three draft layers use tiles (16, 16) by default.
 *                                Set to 0 for older row-major draft objects. All four ranks must agree.
 *   DSV41_STEP1_LOG=N            a log line every N one-launch steps (default 1000, 0 = only at the end)
 *   DSV41_STEP1_STAMPS=0         do not read the 512 clock stamps of each rank after a step (default 1). Lost with 0: "a group has no exit stamp" and the
 *                                18 s span check. Kept: STOP word, step number, equal results on all ranks, time-out of the wait
 *   DSV41_STEP1_EARLY_TOKENS=1   send the tokens when the target has written them on all four ranks, not after the draft (default 0; step1_early.h)
 *   DSV41_STEP1_OVERLAP_PREP=1   prepare the next step in a second input bank while the draft runs (default 0; with four ranks it needs EARLY_TOKENS=1)
 *   DSV41_STEP1_GPU_HANDOFF_IN=1 the copy at the hand-over of a request runs on the GPUs (default 0; step1_hi_kernel.h). Needs DSV41_STEP1_HI_SHA, the
 *                                SHA-256 of hi_copy.co beside the nine objects, or of the file in DSV41_STEP1_HI_OBJ
 *   DSV41_STEP1_WIDEN_ACTIVE=1   with --max-running 1: requests that only wait do not end the one-launch steps of the running one (default 0)
 *   DSV41_STEP1_MAX_POS=N        steps that end above position N stay on the engine (default: the server's own limit)
 */
#ifndef DSV41_STEP1_MAIN_H
#define DSV41_STEP1_MAIN_H
#include "dsv41_kvmem.h"
#include "dsv41_model_loader.h"
#include "dsv41_serve.h"
#include "step1_gpu4.h"

typedef struct {
    Dsv41Engine *e;
    Dsv41Serve *sv;
    const Dsv41KvMem *km;
    const Dsv41Model *model;
    const Dsv41MemOps *mem;             /* the loader's memory callbacks */
    const Dsv41EngramSpec *spec;        /* [2]: layers 1 and 14 */
    const float *rot_plain;             /* [max_pos][32][cos, sin] */
    const char *model_dir;
    int32_t fixed_rot[4];               /* target and draft role rotation by rank (when fixed) */
    char rot_spec[16];                  /* "0,0,0,0" | "R0,R1,R2,R3" | "vote" | "probe" */
    uint32_t fast_host;                 /* 0=full upload, 1=delta btab + constants + streaming */
    uint32_t max_pos, max_reqs, max_pages_req, pages, swa_pages;
    /* settings that keep every step on the engine, or that this path does not support */
    uint32_t plain, synth, conf_sched, host_pages, kv4;
    uint32_t widen_active;              /* 1: widen() counts only SV_PREFILLING/SV_DECODING (requires --max-running 1) */
} Step1MainArgs;

int  step1_main_check(const Step1MainArgs *a, char *err, size_t cap);   /* 0, or -1 with the reason */
#if STEP1_TP == 8
const char *step1_main_set_sha(void);                                  /* after the check */
int  step1_main_plan(const char *model_dir, uint32_t pages, uint32_t swa_pages, uint32_t rope_rows);   /* prints the device memory of this path */
#endif
int  step1_main_start(const Step1MainArgs *a, char *err, size_t cap);
void step1_main_tick(void);
int  step1_main_report(void);                                          /* 1: a guard was overwritten, the server must not end with 0 */

/* set by step1_main_start before step1_gpu4_init. Device build: the kfd runtime. SV_DRY: step1_standin.c */
Step1Gpu4KfdOps step1_main_kfd_ops(void);
#ifdef SV_DRY
int  step1_standin_weights(const Step1MainArgs *a, Step1Gpu4ExtRank ext[4], char *err, size_t cap);
void step1_standin_attach(const Step1MainArgs *a, Step1Gpu4Ctx *g, Step1ServeBridge *b);
void step1_standin_report(void);
#endif
#endif
