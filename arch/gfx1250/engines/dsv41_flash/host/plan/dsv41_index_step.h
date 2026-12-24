// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
#ifndef DSV41_INDEX_STEP_H
#define DSV41_INDEX_STEP_H
#include "dsv41_kargs.h"
#include "dsv41_compression.h"
#include "dsv41_select2.h"

/* Inputs for a rank and a batch. Keep run page tables and tiles live
 * until attention completes. tiles and Dsv41IndexBound use CPU writable
 * memory at the same virtual address on the rank. Device buffers are
 * addresses only. index_ks and index_k have owners 2,8,14,20 in order.
 * All four planes share the physical 16-token page map. */
typedef struct {
    const Dsv41IndexRun *runs;
    uint32_t count, pages;
    const Dsv41TailState *states;
    uint32_t slots;
    Dsv41IndexTile *tiles;               /* sum of phase tile counts */
    uint32_t tile_count;
    uint32_t words;                      /* capacity of ext[B_IDX_SCORE] */
    Dsv41IndexCandidates *candidates;     /* layer 20 writes, layers 24..36 read */
    uint32_t candidate_count;
    uint64_t index_k[4], index_ks[4];
    const float *rot;                    /* CPU mirror of rot[1], cos/sin */
    uint32_t rot_rows;
    uint32_t cache_tiles;                /* persistent tile cache at tiles + tile_count (runs' cache_r2/r1) */
} Dsv41IndexSetup;

typedef struct Dsv41IndexBound {
    Dsv41IndexPlan plans[3];             /* ratio 2, source, reindex */
    Dsv41CompressionPlan compression[2];
    Dsv41IndexProjections proj[8];       /* 2,8,14,20,24,28,32,36 */
    /* rows up to PL_MAX_M_BIG (big mid-prefill steps): a->max_m <= PL_MAX_M_BIG bounds every row loop */
    Dsv41ScoreRecord other[2][PL_MAX_M_BIG]; /* separate key pointers for 8,14 */
    Dsv41ScoreArgs score[8];
    float q_rot[PL_MAX_M_BIG][64], key_rot[2][PL_MAX_M_BIG][64];
    _Alignas(64) Dsv41Select2Task sel2[3][DSV41_SELECT2_TASKS];   /* K_SELECT2 tasks per phase */
    Dsv41Select2Args sel2_arg[3];
    uint32_t sel2_groups[3];             /* filter workgroups, 0: the phase keeps its K_SELECT rounds */
    uint32_t rows, rank, max_m;
    uint64_t arena_base;
} Dsv41IndexBound;

/* DSV41_C64 argument changes, shared by the per-rank and the shared expansion.
 * Query records in use: one per 16 rows, or a single record with all rows (dsv41_index_merge_queries). */
static inline uint32_t dsv41_index_query_records(const Dsv41IndexProjections *p) {
    return p->query_groups && p->queries[0].query.rows > 16u ? 1u : p->query_groups / 160u;
}
/* The index_iqw image for more than 96 rows reads one record: 384 projection and 2 IQW workgroups per 16 rows. */
static inline void dsv41_index_merge_queries(Dsv41IndexProjections *p, uint32_t rows) {
    if (!dsv41_c64_enabled() || rows <= PL_MAX_M || !p->query_groups) return;
    p->queries[0].query.rows = rows;
    p->query_groups = 384u + 2u * ((rows + 15u) / 16u);
}
/* The index_h32 images take four times the tiles per workgroup. Returns Dsv41Launch.epi: 0 usual image,
 * 1 four tiles per wave in a larger workgroup, 2 (reindex) tiles joined through the score arguments. */
static inline uint8_t dsv41_index_h32_variant(const Dsv41IndexPlan *p, int phase) {
    return !dsv41_c64_enabled() || p->score.tile_shift < 2u || (p->score_groups & 3u) ? 0 : phase == 2 ? 2 : 1;
}
static inline void dsv41_index_h32_args(Dsv41ScoreArgs *s, const Dsv41IndexPlan *p, int phase) {
    if (dsv41_index_h32_variant(p, phase) != 2) return;
    s->tile_shift = p->score.tile_shift - 2u;
    s->tile_mask = (1u << s->tile_shift) - 1u;
}

/* Prepared from an unmodified template (optionally with DSpark). All
 * nonzero groups are materialized into dst. Zero work is omitted. On
 * success b->index and the two compressed CSR prefix halves are bound.
 * On failure discard dst and out. No writes to the device-only planes. */
int dsv41_index_step(const Dsv41Plan *src, Dsv41Plan *dst, const Dsv41Arena *a,
                     Dsv41Bind *b, const Dsv41IndexSetup *in, Dsv41IndexBound *out);
/* Internal executor path. The caller MUST validate src first and
 * validate every distinct dst before building kernargs. */
int dsv41_index_expand_checked_template(const Dsv41Plan *src,Dsv41Plan *dst,const Dsv41Arena *a,
                     Dsv41Bind *b,const Dsv41IndexSetup *in,Dsv41IndexBound *out);
#endif
