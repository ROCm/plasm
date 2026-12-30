// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* One model on 8 GPUs in two trays: two server processes, one a tray, each with 4 GPUs (build with STEP1_TP=8).
 *
 * Tray 0 has the HTTP port. Both run the whole server: scheduler, page tables, prefix cache, prefill on their own 4 GPUs.
 * Only the one-launch decode step uses all 8 GPUs. The two schedulers stay equal because they get the same calls in the
 * same iteration of the main loop: tray 0 records every submit, hang-up and the stop, and tray 1 repeats them.
 *
 *   iterations   counted from 1 on both sides. Tray 1 runs iteration k only after tray 0 has allowed it. While a request
 *                runs and no socket has anything to say, tray 0 allows the next one ahead of time: then no step waits
 *                for a message.
 *   results      what the engine's own steps return (prefill) is taken from tray 0, so that both continue with the same
 *                token even if the devices had rounded differently. Differences are counted. With CHECK_FIRST,
 *                tray 0 waits for and compares prompt-end IDs before HTTP delivery. Its own IDs always win.
 *   start gate   tray 0 opens it after its doorbells. In the first DSV41_TP8_ACK_STEPS steps only when tray 1 has rung too.
 *   read-back    the CPU never reads receive memory after the start. A small copy launch behind the draft writes the STOP
 *                word, the step number, the drafts and, when asked for, all stamps to host memory. The wait is bounded.
 *   overlap      during the draft both trays exchange the target tokens and input digest. Either may decline a late
 *                preview for both. OVERLAP_PREP writes only inactive storage. EARLY_TOKENS also requires a target
 *                STOP and epoch copy on every rank before delivery. Normal end-of-step validation still runs.
 *   hashes       after a step each tray sends a hash of its inputs and results. A difference stops both.
 *   watchdog     its own thread. When the main thread is stuck it sets the STOP words and tells the other tray.
 *   faults       the first error ends both servers. STOP words are written on all local ranks, nothing is tried again.
 *   the end      a tray drops its imports when its queues are empty and says so. It frees its own shared memory, and it
 *                exits, only after the other tray has said the same. If that one is silent, this process stays and holds
 *                the memory until the operator has checked the other tray and sends SIGUSR1.
 *
 *   --run-tp8-tray 0|1        required, there is no start without it
 *   --tp8-link IP:PORT        address of tray 0 for the link (tray 0 listens there, tray 1 connects)
 *   --check-only 1            check settings, objects and weights' names, print the memory plan, open no device and no port
 *   --tp8-stage serve|load    load: start, share and map everything, test the links with a copy, take it apart again
 *   DSV41_TP8_CHECK_FIRST=0   disable first-token comparison (default 1). The wait comes before the first token.
 *   DSV41_TP8_ACK_STEPS=N     default 64
 *   DSV41_TP8_EPOCH0=N        first step number, even, default 2 (tests of the clearing at multiples of 2^20)
 *   DSV41_TP8_STEP_S=N        a step that takes longer is a fault, default 5
 *   DSV41_TP8_PEER_S=N        seconds to wait for the other tray at the start and while weights load, default 1800
 */
#ifndef STEP1_TP8_H
#define STEP1_TP8_H
#include "dsv41_serve.h"
#include "step1_gpu4.h"

enum { STEP1_TP8_UNCLEAN = 3 };                  /* exit code: shared memory was not taken apart in order */

int  step1_tp8_arg(const char *name, const char *value);           /* 0: taken, -1: bad value, 1: not one of these */
int  step1_tp8_args_ok(char *err, size_t cap);                     /* after all arguments */
int  step1_tp8_tray(void);
int  step1_tp8_check_only(void);
int  step1_tp8_load_only(void);

/* The settings of this process as text; they must be the same on both trays. Paths, ports and the tray are left out.
 * blobs: folders of kernels, files: further files whose contents must be the same; both end with NULL */
int  step1_tp8_settings(int argc, char **argv, const char *model, const char *const *blobs, const char *const *files, const char *set_sha, char *err, size_t cap);
int  step1_tp8_open(char *err, size_t cap);                        /* the link and the watchdog; before any device is opened */

/* callbacks of step1_gpu4 */
void *step1_tp8_alloc(void *ctx, int gpu, size_t bytes);
int  step1_tp8_share(void *ctx, const int gpu_map[4], const uint64_t recv[4], uint64_t peer[4][4], char *err, size_t cap);
int  step1_tp8_ring(void *ctx);

int  step1_tp8_attach(Step1Gpu4Ctx *g, Step1ServeBridge *b, Dsv41Serve *s, char *err, size_t cap);   /* after the bridge is ready */
int  step1_tp8_ready(char *err, size_t cap);                       /* tests all links with a copy launch; both trays are loaded */

/* one step */
unsigned step1_tp8_more_wt(void);
void step1_tp8_prepared(void);
int  step1_tp8_target_copy(int rank);   /* after target + write-through, before draft */
void step1_tp8_early_wait(uint64_t limit_ns);
int  step1_tp8_before(int full);                                   /* behind the packets of a step: the status copy. full: also the stamps */
int  step1_tp8_synced(int rc);                                     /* after the wait: STOP words and, if full, stamps and counters of all ranks */
int  step1_tp8_get(int rank, void *dst, uint64_t va, size_t n);    /* from the last status copy; 1: not in it, -1: never by the CPU */
void step1_tp8_hash_in(const void *p, size_t n);
void step1_tp8_hash_out(const void *p, size_t n);                  /* results; ends the step's hash and sends it */

/* main loop */
int  step1_tp8_window(void);                                       /* tray 0: 1 = look at the sockets in this iteration */
int  step1_tp8_submit(Dsv41Serve *s, uint64_t id, const uint32_t *ids, uint32_t n, uint32_t max_new, uint32_t flags);
int  step1_tp8_hang_up(uint64_t id);                               /* takes effect on both trays at the next look at the sockets */
int  step1_tp8_go(int window, int pending, const char **why);      /* tray 0, before the iteration: 0 go, 1 stop, -1 fault */
int  step1_tp8_follow(Dsv41Serve *s, const char **why);            /* tray 1: one iteration; 0, 1 stop, -1 fault */
void step1_tp8_want_stop(void);

void step1_tp8_fault(const char *why);
int  step1_tp8_finish(int rc);                                     /* takes the shared memory apart; returns the exit code */
#endif
