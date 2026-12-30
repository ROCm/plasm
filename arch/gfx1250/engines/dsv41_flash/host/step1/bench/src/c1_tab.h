/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
/* Buffers and pointer tables of the one-launch step (TP8, 6 rows, 2-tray 8 ranks). */
#ifndef C1_TAB_H
#define C1_TAB_H
#include "c1_mem.h"
#include <stdio.h>
enum { C1_TP = 8, C1_NL = 40, C1_NDR = 3, C1_NLT = 43, C1_GUARD = 4096, C1_MAXBUF = 4096, C1_ILW = 1048576,
       C1_TRD = 5, C1_DEXP = 128, C1_DTOP = 3, C1_TAIL = C1_NLT*512 };
typedef struct { char name[24]; uint8_t *dev; size_t bytes; int write; } C1Buf;
typedef struct { C1Buf *b; uint8_t *host; char kind; int id; size_t w; } C1Keep;
typedef struct {
    int gpu;                                                                             /* local GPU index: 0..3 */
    int rank;                                                                            /* global TP8 rank: 4*tray + gpu (0..7) */
    int n;
    int loaded, draft;                                                                   /* layers with weights: 0..loaded-1; draft too */
    C1Buf b[C1_MAXBUF];
    int64_t ctx, rows, npages, page_rows, slots, slot, ring, window, rope_rows, epoch;   /* geom.txt */
    int64_t step;                                                                        /* next step number, only goes up */
    C1Fp fp; C1Tp tp; C1Ctx cx; C1Args args;
    void *outh; struct { char name[24]; void *p; size_t bytes; } host[8]; int nhost;     /* pinned host memory */
    C1Keep keep[112]; int nkeep; int32_t bt0[65536]; int32_t page[2]; int npage;
    int kv4;                                                                             /* 1: FP4 main KV + FP8 window rings */
    size_t total; int allfine; int preshuf_attn; int preshuf_draft;
    uint64_t peer_recv[C1_TP];                                                           /* per-GPU VAs of recv0..recv7 */
} C1State;
extern const char *const c1_fp_names[C1_FP_COUNT], *const c1_at_names[C1_AT_COUNT], *const c1_l_names[C1_L_COUNT],
                  *const c1_tp_names[C1_TP_COUNT], *const c1_cx_names[C1_CTX_COUNT];
typedef void (*c1_die_hook_t)(void);
void c1_set_die_hook(c1_die_hook_t fn);
void c1_die(const char *fmt, ...) __attribute__((format(printf, 1, 2), noreturn));
C1Buf *c1_new(C1State *s, const char *name, size_t bytes, int write);
C1Buf *c1_find(C1State *s, const char *name);
uint64_t c1_va(C1State *s, const char *name);
void c1_put(C1Buf *b, size_t off, const void *src, size_t n);
void c1_get(void *dst, const C1Buf *b, size_t off, size_t n);
void c1_zero(C1State *s, const char *name);
void c1_alloc_step(C1State *s);
void c1_alloc_step_ext_recv(C1State *s, uint8_t *recv_raw, size_t recv_alloc_sz);
void c1_load_case(C1State *s, const char *dir);
void c1_reset(C1State *s, const char *dir);
void c1_weights(C1State *s, const char *model_dir, int nl, int draft);
void c1_fill(C1State *s, int nl, int nd);
int  c1_walk(const C1State *s, FILE *out);
int  c1_kept(C1State *s, int nl, int more);
void c1_window(C1State *s, int layer, uint16_t out[133*512]);
void c1_main_rows(C1State *s, uint16_t *out);
void *c1_host(C1State *s, const char *name, size_t bytes);
void c1_list(const C1State *s, FILE *out);
int  c1_guards(C1State *s);
static inline int c1_ratio(int l) { return l < 2 || l >= C1_NL ? 0 : l < 20 ? 2 : 1; }
static inline int c1_owner(int l) { return l < 8 ? 2 : l < 14 ? 8 : l < 20 ? 14 : 20; }
static inline int c1_sel(int l)   { return l < 24 ? c1_owner(l) : l < 28 ? 24 : l < 32 ? 28 : l < 36 ? 32 : 36; }
static inline int c1_first(int o) { return o == 2 ? 0 : o == 8 ? 8 : o == 14 ? 16 : 24; }
static inline int c1_prow(int kv4, int l, int page, int id) { int n = 16/c1_ratio(l); return kv4 ? page*n + id%n : page*40 + c1_first(c1_owner(l)) + id%n; }
#endif
