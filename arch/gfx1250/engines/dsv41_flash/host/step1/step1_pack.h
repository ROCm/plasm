// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Weights of the one-launch step for the four ranks of this process, from the checkpoint into the layouts that the kernels read.
 * Build: cc -std=gnu11 -O2 -march=native -fopenmp step1_pack.c step1_pack_tables.c ... -lm. Needs AVX-512 as c1_pack.h does; the files are read through
 * the page cache.
 * Every address comes with its size. Anything missing or of the wrong size is an error: no stand-in page, no exit(). */
#ifndef STEP1_PACK_H
#define STEP1_PACK_H
#include "step1_c1.h"
#include <stddef.h>
#include <stdint.h>
#include <string.h>
#ifdef __cplusplus
extern "C" {
#endif
enum { STEP1_PACK_RANKS = 4, STEP1_PACK_LAYERS = 43 };                 /* layers 0 .. 39, then the three draft layers */
/* The same struct holds addresses (va) and sizes in bytes (bytes).
 * layer_w[l][key]: layer l's own weights by the names of the layer table: wqkv wqkv_s wqb wqb_s woa woa_s wob wob_s qnw kvnw sink, fnh fnl
 *   hsc hbs nw gate gatef gbias, mw13 ms13 mw2 ms2 shplane, its own attention front afnh afnl ahsc ahbs anw; layers 2 8 14 20 24 28 32 36
 *   iqw iqws iww; layers 2 8 14 20 cwkv cnw cape cwk cknw; layers 1 and 14 engw engws enggw. Every other key is 0.
 *   A table row has the front of the NEXT layer, and rows 0 and 13 have the Engram weights of layers 1 and 14: step1_pack_tables() does this.
 * rope_*: bf16 [rows][32], 64 B a position, cos and sin apart. Window: layers without compression and the draft; global: all others.
 * eng_table_w / _s: the whole tables, one copy in host memory for all ranks, [rows][256] and [rows][8]. */
typedef struct {
    uint64_t layer_w[STEP1_PACK_LAYERS][C1_L_COUNT];
    uint64_t rope_window_cos, rope_window_sin, rope_global_cos, rope_global_sin;
    uint64_t emb, noise, hw, mw1, mw2, norm, dnorm, mpw, mps, mnw, wkv[3], wks[3], knw[3];
    uint64_t eng_table_w[2], eng_table_s[2];
} Step1PackSet;
typedef struct {
    Step1PackSet va, bytes;
    int64_t eng_mult[2][4], eng_primes[2][24], eng_offsets[2][24], eng_pad_id[2];   /* the same on every rank; offsets count from the start of the whole table */
    uint64_t rope_rows;
} Step1PackRank;
typedef struct {
    void *ctx;
    void *(*alloc)(void *ctx, int rank, size_t bytes, const char *name);            /* device memory, at least 256 B aligned; NULL = none left */
    int (*write)(void *ctx, int rank, void *dst, const void *src, size_t bytes);    /* host to device, 0 = good */
    int write_threads;                       /* 1: write may run in several threads at once; 0: only the calling thread writes */
    void *(*alloc_host)(void *ctx, size_t bytes, const char *name);                 /* page-locked, seen by all GPUs; only for the Engram tables */
} Step1PackMem;
typedef struct {
    const char *model_dir;
    unsigned ranks;                          /* bit r: load rank r; 0 = all four */
    int layers;                              /* 0 = all 40; 1 .. 39 only for tests */
    int no_draft, threads;                   /* threads: 0 = what OpenMP gives */
    uint64_t rope_rows;                      /* positions of the RoPE tables: longest context + rows of a step + 5 for the draft, at least */
    const void *eng_table_w[2], *eng_table_s[2];   /* layers 1 and 14, if the caller has the tables already; else all NULL and alloc_host is used */
    size_t eng_table_w_bytes[2], eng_table_s_bytes[2];
    Step1PackMem mem;
    void (*log)(const char *line);           /* may be NULL */
    int tile16;                              /* 1: wqkv, wqb, woa, wob and iqw of layers 0 .. 39 are written preshuffled, [N/16][K/16][16 rows][16 bytes], for target objects that read
                                              * them so; the same sizes and addresses, other target weights unchanged. The written bytes are read back and compared. */
    int draft_tile16;                       /* Apply the same layout to draft wqkv, wqb, woa and wob independently. */
#if STEP1_TP == 8
    int rank0;                               /* 0 or 4: the step rank of the first of the four */
#endif
} Step1PackOpt;
/* 0, or -1 with the reason in err. After an error the memory that was handed out belongs to the caller as before (no free here). */
int step1_pack_load(const Step1PackOpt *opt, Step1PackRank out[STEP1_PACK_RANKS], char *err, size_t err_cap);
/* Bytes of device memory a rank needs with these options, without reading weights; 0 on an error. */
uint64_t step1_pack_device_bytes(const Step1PackOpt *opt, char *err, size_t err_cap);

/* The three pointer tables of one rank for the FP4 KV build (target rows 0 .. 39, draft rows 40 .. 43, entry row 44).
 * find(ctx, name, bytes): address of the step buffer with that name, which must hold at least that many bytes; 0 = not there: error.
 * Names are those of the tables; kwd0 .. kwd42 [slots*133][512] and kws0 .. [slots*133][16] are the window rings; the owners' state is
 * ckv2 cscore2 .. ; the table's name decides where two share one: ctx_rcos ctx_rsin ctx_kvw ctx_roff belong to the draft context.
 * recv[r]: receive buffer of step rank r as this rank sees it. outh: host address of the step's results. */
typedef struct {
    uint64_t kmd[4], kms[4], iplane[4], iscale[4];             /* owners 2, 8, 14, 20: [pages*rpp][256], [..][32], [..][64], [..][4] */
    uint64_t kmd_bytes[4], kms_bytes[4], iplane_bytes[4], iscale_bytes[4];
    uint32_t pages, slots;                                     /* pages of 16 tokens; request slots of rings and state */
    uint64_t recv[STEP1_TP], outh;
} Step1PackKv;
typedef uint64_t (*Step1PackFind)(void *ctx, const char *name, size_t bytes);
int step1_pack_tables(const Step1PackRank *w, const Step1PackKv *kv, Step1PackFind find, void *ctx, C1Fp *fp, C1Tp *tp, C1Ctx *cx, char *err, size_t err_cap);
/* Compare tables made elsewhere with these; returns the number of different words and names the first ones in err. */
int step1_pack_compare(const C1Fp *a, const C1Tp *at, const C1Ctx *ac, const C1Fp *b, const C1Tp *bt, const C1Ctx *bc, char *err, size_t err_cap);
int step1_pack_key(const char *name);                          /* index of a layer key, -1 = no such key */

/* Copy into a struct with the same field names and a NAME_bytes field for each (the pools and main_pages stay the caller's). */
#define STEP1_PACK_ONE(ext, w, f) ((ext)->f = (w)->va.f, (ext)->f##_bytes = (w)->bytes.f)
#define STEP1_PACK_COPY(ext, w) do { \
    _Static_assert(sizeof((ext)->layer_w) == sizeof((w)->va.layer_w) && sizeof((ext)->layer_w_bytes) == sizeof((w)->bytes.layer_w), "layer keys"); \
    memcpy((ext)->layer_w, (w)->va.layer_w, sizeof((ext)->layer_w)); memcpy((ext)->layer_w_bytes, (w)->bytes.layer_w, sizeof((ext)->layer_w_bytes)); \
    (ext)->rope_rows = (uint32_t)(w)->rope_rows; \
    STEP1_PACK_ONE(ext, w, rope_window_cos); STEP1_PACK_ONE(ext, w, rope_window_sin); STEP1_PACK_ONE(ext, w, rope_global_cos); STEP1_PACK_ONE(ext, w, rope_global_sin); \
    STEP1_PACK_ONE(ext, w, emb); STEP1_PACK_ONE(ext, w, noise); STEP1_PACK_ONE(ext, w, hw); STEP1_PACK_ONE(ext, w, mw1); STEP1_PACK_ONE(ext, w, mw2); \
    STEP1_PACK_ONE(ext, w, norm); STEP1_PACK_ONE(ext, w, dnorm); STEP1_PACK_ONE(ext, w, mpw); STEP1_PACK_ONE(ext, w, mps); STEP1_PACK_ONE(ext, w, mnw); \
    for (int i_ = 0; i_ < 3; i_++) { \
        (ext)->wkv[i_] = (w)->va.wkv[i_]; (ext)->wkv_bytes[i_] = (w)->bytes.wkv[i_]; (ext)->wks[i_] = (w)->va.wks[i_]; (ext)->wks_bytes[i_] = (w)->bytes.wks[i_]; \
        (ext)->knw[i_] = (w)->va.knw[i_]; (ext)->knw_bytes[i_] = (w)->bytes.knw[i_]; \
    } \
    for (int i_ = 0; i_ < 2; i_++) { \
        (ext)->eng_table_w[i_] = (w)->va.eng_table_w[i_]; (ext)->eng_table_w_bytes[i_] = (w)->bytes.eng_table_w[i_]; (ext)->eng_table_s[i_] = (w)->va.eng_table_s[i_]; (ext)->eng_table_s_bytes[i_] = (w)->bytes.eng_table_s[i_]; \
        (ext)->eng_pad_id[i_] = (w)->eng_pad_id[i_]; (ext)->eng_row0[i_] = 0; memcpy((ext)->eng_mult[i_], (w)->eng_mult[i_], sizeof((w)->eng_mult[i_])); \
        memcpy((ext)->eng_primes[i_], (w)->eng_primes[i_], sizeof((w)->eng_primes[i_])); memcpy((ext)->eng_offsets[i_], (w)->eng_offsets[i_], sizeof((w)->eng_offsets[i_])); \
    } \
} while (0)
#ifdef __cplusplus
}
#endif
#endif
