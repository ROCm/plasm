// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Unit tests for the bridge: cluster rotation (fixed/vote/probe)
 * and fast host prep (delta btab with rollback safety, one-time
 * constants, compact plans, synthetic sparam transitions, and equivalence).
 */
#include "step1_serve_bridge.h"
#include "step1_synth.h"

#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    uint8_t  recv[C1_RECV_BYTES];
    uint8_t  cnt[C1_CNT_BYTES];
    uint8_t  ss[STEP1_BR_SS_BYTES];
    uint8_t  tcom[STEP1_BR_TCOM_BYTES];
    int64_t  mbest[STEP1_BR_MBEST_N];
    uint8_t  cyc[STEP1_BR_CYC_BYTES];
    uint8_t  fp[64], tp[64];
    int32_t  tpep[4];
    uint32_t tids[6], dids[5];
    uint32_t sparam[STEP1_BR_SPARAM_F32];
    int64_t  snap[6][4];
    int32_t  kmeta[24], kvw[6], ctx_kvw[6], ibat[6], ibound1[6], ibound2[6];
    int32_t  cplan1[STEP1_BR_PLAN_CAP * 4], cplan2[STEP1_BR_PLAN_CAP * 4];
    int32_t  wplan1[STEP1_BR_PLAN_CAP * 4], wplan2[STEP1_BR_PLAN_CAP * 4];
    int64_t  rpos[6];
    int32_t  slots[8], dgeom[STEP1_BR_DGEOM_I32];
    uint32_t btab[C1_BCOLS];
    float    ctx_rcos[6 * 32], ctx_rsin[6 * 32];
    int32_t  mids[5];
    C1Outputs outsl;
    C1Outputs outh;
    Step1WtDesc wt_desc;
} MockRankMem;

typedef struct {
    MockRankMem rk[4];
    int32_t     last_rot[4];
    int32_t     last_draft_rot[4];
    uint64_t    put_calls, put_bytes, btab_put_bytes, zero_calls;
    uint32_t    force_acc;       /* 1..6 */
    int         use_cls;
    int         cls[4];
    int         use_probe_best;
    int         probe_best[4];
    int         step_idx;
    int         cold_jitter_step0;
} MockCtx;

static int m_zero(void *vc, int r, uint64_t va, size_t n) {
    MockCtx *m = (MockCtx *)vc;
    (void)r;
    m->zero_calls++;
    memset((void *)(uintptr_t)va, 0, n);
    return 0;
}

static int m_put(void *vc, int r, uint64_t va, const void *src, size_t n) {
    MockCtx *m = (MockCtx *)vc;
    m->put_calls++;
    m->put_bytes += n;
    const uint64_t bt0 = (uint64_t)(uintptr_t)m->rk[r].btab;
    if (va >= bt0 && va < bt0 + sizeof(m->rk[r].btab)) {
        assert((va - bt0) + n <= sizeof(m->rk[r].btab));
        m->btab_put_bytes += n;
    }
    memcpy((void *)(uintptr_t)va, src, n);
    return 0;
}

static int m_get(void *vc, int r, void *dst, uint64_t va, size_t n) {
    (void)vc; (void)r;
    memcpy(dst, (const void *)(uintptr_t)va, n);
    return 0;
}

static int m_enq(void *vc, int r, const C1Args *a, int is_draft) {
    MockCtx *m = (MockCtx *)vc;
    if (is_draft) m->last_draft_rot[r] = a->rot;
    else m->last_rot[r] = a->rot;
    return 0;
}

static int m_enq_wt(void *vc, int r, uint64_t wt_va) {
    (void)vc; (void)r; (void)wt_va;
    return 0;
}

static int m_sync(void *vc) {
    MockCtx *m = (MockCtx *)vc;
    const uint32_t acc = m->force_acc ? m->force_acc : 3u;
    for (int r = 0; r < 4; ++r) {
        MockRankMem *k = &m->rk[r];
        const uint32_t os = k->sparam[C1_OUT_SLOT_ROW * 8 + STEP1_BR_OUT_SLOT_WORD] & 1u;
        const int32_t accepted = (int32_t)(acc - 1u);
        for (int i = 0; i < 6; ++i)
            k->outsl.out[os][0][i] = (i < accepted) ? (int32_t)k->tids[i + 1] : (i == accepted ? 42 + i : -1);
        k->outsl.verdict[os][0][0] = accepted;
        k->outsl.verdict[os][1][0] = 5 - accepted;
        k->outsl.verdict[os][2][0] = accepted;
        k->outh = k->outsl;
        for (int i = 0; i < 5; ++i) k->mids[i] = 100 + i;
        k->tpep[0] += 2;
        uint32_t *lite = (uint32_t *)(void *)(k->recv + C1_STOP_OFF + STEP1_BR_LITE_PAD);
        int64_t  *ex   = (int64_t  *)(void *)(k->tcom + STEP1_BR_TCOM_EXIT_OFF);
        uint32_t span = 180000u;
        if (m->use_probe_best) {
            span = (m->last_rot[r] == m->probe_best[r]) ? 140000u : 200000u + 4000u * (uint32_t)(m->last_rot[r] & 3);
            if (m->cold_jitter_step0 && m->step_idx == 0) span += 120000u;
        }
        for (uint32_t i = 0; i < C1_GROUPS; ++i) {
            uint32_t lt = 1000u + i;
            if (m->use_cls) {
                const int g8 = (int)((i / 16u) & 7u);
                lt = 0xFFFFFF80u + ((((g8 - m->cls[r]) & 7) < 4) ? 200u : 0u);
            }
            lite[i] = lt;
            ex[i] = (1ll << 32) + (int64_t)(uint32_t)(lt + span + i);
        }
    }
    m->step_idx++;
    return 0;
}

static uint8_t g_swa_buf[4096];
static float   g_comp_buf[16384];
static uint32_t g_bt_swa[65536];
static uint32_t g_lut[4096];
static float  *g_rope;

static void setup_bridge(Step1ServeBridge *b, MockCtx *m, int fast_host) {
    memset(m, 0, sizeof(*m));
    Step1BridgeRank ranks[4];
    memset(ranks, 0, sizeof(ranks));
    for (int r = 0; r < 4; ++r) {
        MockRankMem *k = &m->rk[r];
        ranks[r].recv_va     = (uint64_t)(uintptr_t)k->recv;
        ranks[r].cnt_va      = (uint64_t)(uintptr_t)k->cnt;
        ranks[r].ss_va       = (uint64_t)(uintptr_t)k->ss;
        ranks[r].tcom_va     = (uint64_t)(uintptr_t)k->tcom;
        ranks[r].mbest_va    = (uint64_t)(uintptr_t)k->mbest;
        ranks[r].cyc_va      = (uint64_t)(uintptr_t)k->cyc;
        ranks[r].fp_va       = (uint64_t)(uintptr_t)k->fp;
        ranks[r].tp_va       = (uint64_t)(uintptr_t)k->tp;
        ranks[r].tpep_va     = (uint64_t)(uintptr_t)k->tpep;
        ranks[r].tids_va     = (uint64_t)(uintptr_t)k->tids;
        ranks[r].dids_va     = (uint64_t)(uintptr_t)k->dids;
        ranks[r].sparam_va   = (uint64_t)(uintptr_t)k->sparam;
        ranks[r].snap_va     = (uint64_t)(uintptr_t)k->snap;
        ranks[r].kmeta_va    = (uint64_t)(uintptr_t)k->kmeta;
        ranks[r].kvw_va      = (uint64_t)(uintptr_t)k->kvw;
        ranks[r].ctx_kvw_va  = (uint64_t)(uintptr_t)k->ctx_kvw;
        ranks[r].rpos_va     = (uint64_t)(uintptr_t)k->rpos;
        ranks[r].ibat_va     = (uint64_t)(uintptr_t)k->ibat;
        ranks[r].ibound1_va  = (uint64_t)(uintptr_t)k->ibound1;
        ranks[r].ibound2_va  = (uint64_t)(uintptr_t)k->ibound2;
        ranks[r].cplan1_va   = (uint64_t)(uintptr_t)k->cplan1;
        ranks[r].cplan2_va   = (uint64_t)(uintptr_t)k->cplan2;
        ranks[r].wplan1_va   = (uint64_t)(uintptr_t)k->wplan1;
        ranks[r].wplan2_va   = (uint64_t)(uintptr_t)k->wplan2;
        ranks[r].slots_va    = (uint64_t)(uintptr_t)k->slots;
        ranks[r].dgeom_va    = (uint64_t)(uintptr_t)k->dgeom;
        ranks[r].btab_va     = (uint64_t)(uintptr_t)k->btab;
        ranks[r].ctx_rcos_va = (uint64_t)(uintptr_t)k->ctx_rcos;
        ranks[r].ctx_rsin_va = (uint64_t)(uintptr_t)k->ctx_rsin;
        ranks[r].mids_va     = (uint64_t)(uintptr_t)k->mids;
        ranks[r].wt_desc_va  = (uint64_t)(uintptr_t)&k->wt_desc;
        ranks[r].outsl_va    = (uint64_t)(uintptr_t)&k->outsl;
        ranks[r].outh        = &k->outh;
        ranks[r].ring_swa.ring_num_slots = 1;
        ranks[r].ring_swa.step_slot = 0;
        for (int L = 0; L < STEP1_HO_SWA_LAYERS; ++L) {
            ranks[r].ring_swa.kwd[L] = g_swa_buf;
            ranks[r].ring_swa.kws[L] = g_swa_buf;
        }
        ranks[r].ring_comp.cstate_bytes = STEP1_HO_COMP_RING * STEP1_HO_COMP_ROW_B;
        ranks[r].ring_comp.num_slots = 1;
        ranks[r].ring_comp.step_slot = 0;
        for (int o = 0; o < STEP1_HO_COMP_OWNERS; ++o) {
            ranks[r].ring_comp.ckv[o] = (uint8_t *)(void *)g_comp_buf;
            ranks[r].ring_comp.cscore[o] = (uint8_t *)(void *)g_comp_buf;
        }
    }
    Step1BridgeOps ops = {
        .enqueue_step = m_enq, .kick_and_sync = m_sync,
        .zero_dev = m_zero, .put_dev = m_put, .get_dev = m_get,
        .handoff_copy = NULL, .handoff_ctx = NULL,
        .enqueue_wt_copy = m_enq_wt, .wt_ctx = m,
    };
    assert(step1_serve_bridge_init(b, 1, 1, 8, 1048576, 1, 0.04419417f, ranks, &ops, m) == 0);
    step1_serve_bridge_set_fast_host(b, fast_host);
}

static int dummy_copy(void *c, void *d, const void *s, size_t n) { (void)c; (void)d; (void)s; (void)n; return 0; }

static void fill_req(Step1BridgeReq *rq, uint32_t slot, uint64_t req_id, uint32_t seq_len,
                     const uint32_t *bt_full, uint32_t n_pages, const uint32_t draft[6]) {
    memset(rq, 0, sizeof(*rq));
    rq->slot = slot;
    rq->req_id = req_id;
    rq->seq_len = seq_len;
    rq->n_draft = 6;
    rq->draft_toks = draft;
    rq->bt_full = bt_full;
    rq->n_pages = n_pages;
    rq->engram_hist[0] = 1; rq->engram_hist[1] = 2; rq->engram_hist[2] = 3;
    rq->prior_slot = (seq_len & 1u) ? (slot * 4u) : STEP1_HO_NO_TAIL;
    rq->dst_prior_slot = slot * 4u;
    rq->compressed_lut = g_lut;
    rq->vocab_size = 4096;
    rq->draft_rope_cos = g_rope;
    rq->draft_rope_sin = g_rope;
    for (int r = 0; r < 4; ++r) {
        for (int L = 0; L < STEP1_HO_SWA_LAYERS; ++L) {
            rq->paged_swa[r].swa_kv[L] = g_swa_buf;
            rq->paged_swa[r].swa_sc[L] = g_swa_buf;
        }
        rq->paged_swa[r].swa_pages = 8192;
        rq->paged_swa[r].bt_swa = g_bt_swa;
        rq->paged_swa[r].n_bt_swa = 65536;
        for (int o = 0; o < 3; ++o) {
            rq->paged_comp[r].prev_v[o] = g_comp_buf;
            rq->paged_comp[r].prev_g[o] = g_comp_buf;
        }
        rq->paged_comp[r].n_prev_slots = 32;
        rq->paged_comp[r].prior_slot = rq->prior_slot;
    }
}

static void test_classifier(void) {
    uint32_t lite[C1_GROUPS];
    for (int want = 0; want < 8; ++want) {
        for (int i = 0; i < (int)C1_GROUPS; ++i) {
            int g8 = (i / 16) & 7;
            /* wrap across UINT32_MAX */
            lite[i] = 0xFFFFFF90u + ((((g8 - want) & 7) < 4) ? 200u : 0u);
        }
        assert(step1_rot_class_from_lite(lite) == want);
    }
    lite[73] = 0;
    assert(step1_rot_class_from_lite(lite) == -1);
    printf("PASS test_classifier (all 8 classes with u32 wrap + zero reject)\n");
}

static void test_rot_vote_and_probe(void) {
    static Step1ServeBridge b;
    static MockCtx m;
    char err[128] = "";
    setup_bridge(&b, &m, 0);
    b.ops.handoff_copy = dummy_copy;

    /* Invalid specs */
    assert(step1_serve_bridge_set_rot(&b, "4,0,0,0", err, sizeof err) != 0);
    assert(step1_serve_bridge_set_rot(&b, "0,1,2", err, sizeof err) != 0);
    assert(step1_serve_bridge_set_rot(&b, "vote2", err, sizeof err) != 0);
    assert(step1_serve_bridge_set_rot(&b, "0,1,2,3", err, sizeof err) == 0);
    assert(step1_serve_bridge_needs_stamps(&b) == 0);

    /* Vote mode: classes {1, 2, 3, 4} -> rot {3, 2, 1, 0}, locks in 3 steps */
    assert(step1_serve_bridge_set_rot(&b, "vote", err, sizeof err) == 0);
    assert(step1_serve_bridge_needs_stamps(&b) == 1);
    m.use_cls = 1;
    m.cls[0] = 1; m.cls[1] = 2; m.cls[2] = 3; m.cls[3] = 4;
    m.force_acc = 2;
    uint32_t bt[4] = {10, 11, 12, 13};
    uint32_t draft[6] = {10, 11, 12, 13, 14, 15};
    uint32_t pos = 0;
    for (int s = 0; s < 5; ++s) {
        Step1BridgeReq rq; Step1BridgeResult rs; const char *why = NULL;
        fill_req(&rq, 0, 1, pos, bt, 2, draft);
        assert(step1_bridge_run(&b, &rq, &rs, &why, 0, 0) == 0);
        pos = rs.seq_len_next;
        if (s < 2) assert(step1_serve_bridge_needs_stamps(&b) == 1);
        else assert(step1_serve_bridge_needs_stamps(&b) == 0);
    }
    assert(b.rot[0] == 3 && b.rot[1] == 2 && b.rot[2] == 1 && b.rot[3] == 0);
    assert(m.last_rot[0] == 3 && m.last_rot[1] == 2 && m.last_rot[2] == 1 && m.last_rot[3] == 0);
    assert(m.last_draft_rot[0] == 3 && m.last_draft_rot[3] == 0);

    /* Probe mode: best {3, 1, 2, 0}, cold jitter on step 0, locks after 8 steps */
    setup_bridge(&b, &m, 0);
    b.ops.handoff_copy = dummy_copy;
    assert(step1_serve_bridge_set_rot(&b, "probe", err, sizeof err) == 0);
    m.use_probe_best = 1;
    m.cold_jitter_step0 = 1;
    m.probe_best[0] = 0; m.probe_best[1] = 3; m.probe_best[2] = 1; m.probe_best[3] = 2;
    m.force_acc = 2;
    pos = 0;
    for (int s = 0; s < 10; ++s) {
        Step1BridgeReq rq; Step1BridgeResult rs; const char *why = NULL;
        fill_req(&rq, 0, 2, pos, bt, 2, draft);
        assert(step1_bridge_run(&b, &rq, &rs, &why, 0, 0) == 0);
        pos = rs.seq_len_next;
        if (s < 8) {
            for (int r = 0; r < 4; ++r) assert(m.last_rot[r] == (s & 3));
        } else {
            assert(step1_serve_bridge_needs_stamps(&b) == 0);
            assert(m.last_rot[0] == 0 && m.last_rot[1] == 3 && m.last_rot[2] == 1 && m.last_rot[3] == 2);
        }
    }
    assert(b.rot[0] == 0 && b.rot[1] == 3 && b.rot[2] == 1 && b.rot[3] == 2);
    printf("PASS test_rot_vote_and_probe (vote early-stop + probe cold-jitter recovery)\n");
}

static void assert_rank_mem_equal(const MockCtx *a, const MockCtx *b) {
    for (int r = 0; r < 4; ++r) {
        const MockRankMem *x = &a->rk[r], *y = &b->rk[r];
        assert(memcmp(x->sparam, y->sparam, sizeof(x->sparam)) == 0);
        assert(memcmp(x->ibat, y->ibat, sizeof(x->ibat)) == 0);
        assert(memcmp(x->slots, y->slots, sizeof(x->slots)) == 0);
        assert(memcmp(x->dgeom, y->dgeom, sizeof(x->dgeom)) == 0);
        assert(memcmp(x->cplan1, y->cplan1, sizeof(x->cplan1)) == 0);
        assert(memcmp(x->cplan2, y->cplan2, sizeof(x->cplan2)) == 0);
        assert(memcmp(x->wplan1, y->wplan1, sizeof(x->wplan1)) == 0);
        assert(memcmp(x->wplan2, y->wplan2, sizeof(x->wplan2)) == 0);
        assert(memcmp(x->btab, y->btab, sizeof(x->btab)) == 0);
        assert(memcmp(x->tids, y->tids, sizeof(x->tids)) == 0);
        assert(memcmp(x->dids, y->dids, sizeof(x->dids)) == 0);
        assert(memcmp(x->kmeta, y->kmeta, sizeof(x->kmeta)) == 0);
        assert(memcmp(x->kvw, y->kvw, sizeof(x->kvw)) == 0);
        assert(memcmp(x->rpos, y->rpos, sizeof(x->rpos)) == 0);
        assert(memcmp(x->ibound1, y->ibound1, sizeof(x->ibound1)) == 0);
        assert(memcmp(x->ibound2, y->ibound2, sizeof(x->ibound2)) == 0);
    }
}

static void test_fast_host_and_rollback(void) {
    static Step1ServeBridge b0, b1;
    static MockCtx m0, m1;
    setup_bridge(&b0, &m0, 0);
    setup_bridge(&b1, &m1, 1);
    b0.ops.handoff_copy = dummy_copy;
    b1.ops.handoff_copy = dummy_copy;

    uint32_t bt[C1_BCOLS];
    for (uint32_t i = 0; i < C1_BCOLS; ++i) bt[i] = 1000u + i;
    uint32_t draft[6] = {10, 11, 12, 13, 14, 15};

    /* Case 1: Exact page-1 rollback/reallocation (p=12 -> accept 3 -> p=15, bt[1]: 200 -> 999) */
    bt[0] = 100u; bt[1] = 200u;
    m0.force_acc = m1.force_acc = 3;
    Step1BridgeReq rq; Step1BridgeResult rs0, rs1; const char *why = NULL;
    fill_req(&rq, 0, 7, 12, bt, 2, draft);
    assert(step1_bridge_run(&b0, &rq, &rs0, &why, 0, 0) == 0);
    assert(step1_bridge_run(&b1, &rq, &rs1, &why, 0, 0) == 0);
    assert_rank_mem_equal(&m0, &m1);
    assert(b1.btab_full_writes == 1 && b1.btab_delta_writes == 0);

    /* Reallocate uncommitted page 1 to 999 while n_pages stays 2 at p=15 */
    bt[1] = 999u;
    uint64_t btab_bytes_before = m1.btab_put_bytes;
    fill_req(&rq, 0, 7, 15, bt, 2, draft);
    assert(step1_bridge_run(&b0, &rq, &rs0, &why, 351, 3) == 0);
    assert(step1_bridge_run(&b1, &rq, &rs1, &why, 351, 3) == 0);
    assert_rank_mem_equal(&m0, &m1);
    assert(m1.rk[0].btab[0] == 100u && m1.rk[0].btab[1] == 999u);
    assert(m1.btab_put_bytes - btab_bytes_before == 4u * 4u); /* 4 bytes x 4 ranks */
    assert(b1.btab_delta_writes == 1 && b1.btab_delta_bytes == 4u);

    /* Case 2: Zero-byte delta step (p=18, committed=2, n_pages=2, synthetic forced changes 3 -> 4) */
    m0.force_acc = m1.force_acc = 4;
    btab_bytes_before = m1.btab_put_bytes;
    fill_req(&rq, 0, 7, 18, bt, 2, draft);
    assert(step1_bridge_run(&b0, &rq, &rs0, &why, 351, 4) == 0);
    assert(step1_bridge_run(&b1, &rq, &rs1, &why, 351, 4) == 0);
    assert_rank_mem_equal(&m0, &m1);
    assert(m1.btab_put_bytes == btab_bytes_before); /* 0 bytes uploaded */

    /* Case 3: Synthetic transitions back OFF (al=0, forced=0) + new page append (p=22, n_pages=3) */
    m0.force_acc = m1.force_acc = 4;
    bt[2] = 555u;
    btab_bytes_before = m1.btab_put_bytes;
    fill_req(&rq, 0, 7, rs0.seq_len_next, bt, 3, draft);
    assert(step1_bridge_run(&b0, &rq, &rs0, &why, 0, 0) == 0);
    assert(step1_bridge_run(&b1, &rq, &rs1, &why, 0, 0) == 0);
    assert_rank_mem_equal(&m0, &m1);
    assert(m1.btab_put_bytes - btab_bytes_before == 4u * 4u); /* only page 2 */

    /* Case 4: Unexpected committed prefix remap -> memcmp triggers full upload */
    bt[0] = 777u;
    btab_bytes_before = m1.btab_put_bytes;
    fill_req(&rq, 0, 7, rs0.seq_len_next, bt, 3, draft);
    assert(step1_bridge_run(&b0, &rq, &rs0, &why, 0, 0) == 0);
    assert(step1_bridge_run(&b1, &rq, &rs1, &why, 0, 0) == 0);
    assert_rank_mem_equal(&m0, &m1);
    assert(m1.btab_put_bytes - btab_bytes_before == 12u * 4u); /* full 3 pages x 4 ranks */

    /* Case 5: Large 65,536-page table (1M ctx): full once, then 0-byte delta */
    fill_req(&rq, 1, 99, 1048448, bt, 65536, draft);
    m0.force_acc = m1.force_acc = 4;
    assert(step1_bridge_run(&b0, &rq, &rs0, &why, 0, 0) == 0);
    assert(step1_bridge_run(&b1, &rq, &rs1, &why, 0, 0) == 0);
    assert_rank_mem_equal(&m0, &m1);
    btab_bytes_before = m1.btab_put_bytes;
    fill_req(&rq, 1, 99, 1048452, bt, 65536, draft);
    assert(step1_bridge_run(&b0, &rq, &rs0, &why, 0, 0) == 0);
    assert(step1_bridge_run(&b1, &rq, &rs1, &why, 0, 0) == 0);
    assert_rank_mem_equal(&m0, &m1);
    /* committed = ceil(1048452/16) = 65529 -> tail = 65536 - 65529 = 7 pages (28 B/rank) vs 262,144 B/rank */
    assert(m1.btab_put_bytes - btab_bytes_before == 7u * 4u * 4u);

    /* Case 6: drop_slot invalidates btab shadow */
    step1_serve_bridge_drop_slot(&b1, 1);
    assert(b1.btab_valid == 0);

    printf("PASS test_fast_host_and_rollback (exact equivalence, p=12->15 rollback, remap, synth transitions, 1M delta)\n");
}

int main(void) {
    for (int i = 0; i < 4096; ++i) g_lut[i] = (uint32_t)i;
    g_rope = (float *)calloc((size_t)(1048576 + 16) * 32u, sizeof(float));
    assert(g_rope != NULL);
    for (int i = 0; i < 1024 * 32; ++i) g_rope[i] = 0.5f;
    test_classifier();
    test_rot_vote_and_probe();
    test_fast_host_and_rollback();
    free(g_rope);
    printf("test_step1_bridge: PASS\n");
    return 0;
}
