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
    Step1HiDesc hndesc;
#if STEP1_TP == 8
    uint8_t  mid8[384 * 16 * C1_FFN_PAD], qr8[C1_T * 1280], ypart[256 * C1_T * 32 * 4], y8[C1_T * 2048];
#else
    uint8_t  mid8[36 * 6 * 18 * 72], qr8[24576 + 40 * 6 * 64], ypart[6 * 16 * 8 * 256], y8[32768 + 4 * 6 * 16 * 64];
#endif
    /* Bank 1 mirror for overlap prep unit tests */
    uint8_t  cnt_b1[C1_CNT_BYTES];
    uint8_t  ss_b1[STEP1_BR_SS_BYTES];
    uint8_t  tcom_b1[STEP1_BR_TCOM_BYTES];
    int64_t  mbest_b1[STEP1_BR_MBEST_N];
    uint8_t  fp_b1[64], tp_b1[64];
    uint32_t tids_b1[6], dids_b1[5];
    uint32_t sparam_b1[STEP1_BR_SPARAM_F32];
    int64_t  snap_b1[6][4];
    int32_t  kmeta_b1[24], kvw_b1[6], ctx_kvw_b1[6], ibound1_b1[6], ibound2_b1[6];
    int32_t  cplan1_b1[STEP1_BR_PLAN_CAP * 4], cplan2_b1[STEP1_BR_PLAN_CAP * 4];
    int32_t  wplan1_b1[STEP1_BR_PLAN_CAP * 4], wplan2_b1[STEP1_BR_PLAN_CAP * 4];
    int64_t  rpos_b1[6];
    float    ctx_rcos_b1[6 * 32], ctx_rsin_b1[6 * 32];
    Step1WtDesc wt_desc_b1;
} MockRankMem;

typedef struct {
    MockRankMem rk[4];
    int32_t     last_rot[4];
    int32_t     last_draft_rot[4];
    uint64_t    last_fp[4], last_tp[4], last_cnt[4], last_wt[4];
    uint64_t    put_calls, put_bytes, btab_put_bytes, zero_calls;
    uint64_t    prep_put_bytes, prep_zero_calls;
    int         in_prep;
    int         simulate_early_prep;
    int         suppress_early;
    int         verify_disjoint_bank;
    int         fail_sync_after_prep;
    int         fail_prep_put;
    Step1ServeBridge *bridge_ref;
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
    if (m->in_prep) m->prep_zero_calls++;
    else m->zero_calls++;
    memset((void *)(uintptr_t)va, 0, n);
    return 0;
}

static int m_put(void *vc, int r, uint64_t va, const void *src, size_t n) {
    MockCtx *m = (MockCtx *)vc;
    if (m->in_prep) {
        if (r == 2 && m->fail_prep_put) { m->fail_prep_put = 0; return -1; }
        m->prep_put_bytes += n;
    } else {
        m->put_calls++;
        m->put_bytes += n;
    }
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
    if (is_draft) {
        m->last_draft_rot[r] = a->rot;
    } else {
        m->last_rot[r] = a->rot;
        m->last_fp[r]  = a->fp;
        m->last_tp[r]  = a->tp;
        m->last_cnt[r] = a->cnt;
    }
    return 0;
}

static int m_enq_wt(void *vc, int r, uint64_t wt_va) {
    MockCtx *m = (MockCtx *)vc;
    m->last_wt[r] = wt_va;
    return 0;
}

static int m_sync(void *vc) {
    MockCtx *m = (MockCtx *)vc;
    const uint32_t acc = m->force_acc ? m->force_acc : 3u;
    for (int r = 0; r < 4; ++r) {
        MockRankMem *k = &m->rk[r];
        const int is_b1 = (m->last_fp[r] == (uint64_t)(uintptr_t)k->fp_b1);
        const uint32_t *sp = is_b1 ? k->sparam_b1 : k->sparam;
        const uint32_t *ti = is_b1 ? k->tids_b1 : k->tids;
        const uint32_t os = sp[C1_OUT_SLOT_ROW * 8 + STEP1_BR_OUT_SLOT_WORD] & 1u;
        const int32_t accepted = (int32_t)(acc - 1u);
        for (int i = 0; i < 6; ++i)
            k->outsl.out[os][0][i] = (i < accepted) ? (int32_t)ti[i + 1] : (i == accepted ? 42 + i : -1);
        k->outsl.verdict[os][0][0] = accepted;
        k->outsl.verdict[os][1][0] = 5 - accepted;
        k->outsl.verdict[os][2][0] = accepted;
        k->outh = k->outsl;
        for (int i = 0; i < 5; ++i) k->mids[i] = 100 + i;
        k->tpep[0] += 2;
        uint32_t *lite = (uint32_t *)(void *)(k->recv + C1_STOP_OFF + STEP1_BR_LITE_PAD);
        int64_t  *ex   = (int64_t  *)(void *)((is_b1 ? k->tcom_b1 : k->tcom) + STEP1_BR_TCOM_EXIT_OFF);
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
    if (m->simulate_early_prep && m->bridge_ref && !m->suppress_early) {
        Step1ServeBridge *b = m->bridge_ref;
        const uint32_t cb = b->cur_bank & 1u;
        const uint32_t os = b->out_slot & 1u;
        /* Snapshot active bank + active outh slot on rank 0 before prep_early to prove zero clobber */
        uint8_t snap_cnt[C1_CNT_BYTES];
        uint32_t snap_sp[STEP1_BR_SPARAM_F32];
        int32_t snap_out[6], snap_v[3];
        if (m->verify_disjoint_bank) {
            memcpy(snap_cnt, cb ? m->rk[0].cnt_b1 : m->rk[0].cnt, sizeof(snap_cnt));
            memcpy(snap_sp, cb ? m->rk[0].sparam_b1 : m->rk[0].sparam, sizeof(snap_sp));
            memcpy(snap_out, m->rk[0].outh.out[os][0], sizeof(snap_out));
            for (int kk = 0; kk < 3; ++kk) snap_v[kk] = m->rk[0].outh.verdict[os][kk][0];
        }
        int32_t etok[6];
        const int en = step1_bridge_early_look(b, etok);
        if (en > 0) {
            memcpy(b->early_tok, etok, (size_t)en * sizeof(etok[0]));
            b->early_n = (uint32_t)en;
            b->early_steps++;
            m->in_prep = 1;
            step1_bridge_prep_early(b);
            m->in_prep = 0;
        }
        if (m->verify_disjoint_bank) {
            assert(memcmp(snap_cnt, cb ? m->rk[0].cnt_b1 : m->rk[0].cnt, sizeof(snap_cnt)) == 0);
            assert(memcmp(snap_sp, cb ? m->rk[0].sparam_b1 : m->rk[0].sparam, sizeof(snap_sp)) == 0);
            assert(memcmp(snap_out, m->rk[0].outh.out[os][0], sizeof(snap_out)) == 0);
            for (int kk = 0; kk < 3; ++kk) assert(snap_v[kk] == m->rk[0].outh.verdict[os][kk][0]);
        }
    }
    m->step_idx++;
    if (m->fail_sync_after_prep) {
        m->fail_sync_after_prep = 0;
        return -1;
    }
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
#if STEP1_TP == 8
        for (int p = 0; p < 4; ++p) ranks[r].recv_low[p] = (uint64_t)(uintptr_t)m->rk[p].recv;
#endif
        ranks[r].cnt_va      = (uint64_t)(uintptr_t)k->cnt;
        ranks[r].ss_va       = (uint64_t)(uintptr_t)k->ss;
        ranks[r].tcom_va     = (uint64_t)(uintptr_t)k->tcom;
        ranks[r].mbest_va    = (uint64_t)(uintptr_t)k->mbest;
        ranks[r].cyc_va      = (uint64_t)(uintptr_t)k->cyc;
        ranks[r].mid8_va     = (uint64_t)(uintptr_t)k->mid8;
        ranks[r].qr8_va      = (uint64_t)(uintptr_t)k->qr8;
        ranks[r].ypart_va    = (uint64_t)(uintptr_t)k->ypart;
        ranks[r].y8_va       = (uint64_t)(uintptr_t)k->y8;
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
        ranks[r].bank[1].cnt_va      = (uint64_t)(uintptr_t)k->cnt_b1;
        ranks[r].bank[1].ss_va       = (uint64_t)(uintptr_t)k->ss_b1;
        ranks[r].bank[1].tcom_va     = (uint64_t)(uintptr_t)k->tcom_b1;
        ranks[r].bank[1].mbest_va    = (uint64_t)(uintptr_t)k->mbest_b1;
        ranks[r].bank[1].fp_va       = (uint64_t)(uintptr_t)k->fp_b1;
        ranks[r].bank[1].tp_va       = (uint64_t)(uintptr_t)k->tp_b1;
        ranks[r].bank[1].tids_va     = (uint64_t)(uintptr_t)k->tids_b1;
        ranks[r].bank[1].dids_va     = (uint64_t)(uintptr_t)k->dids_b1;
        ranks[r].bank[1].sparam_va   = (uint64_t)(uintptr_t)k->sparam_b1;
        ranks[r].bank[1].snap_va     = (uint64_t)(uintptr_t)k->snap_b1;
        ranks[r].bank[1].kmeta_va    = (uint64_t)(uintptr_t)k->kmeta_b1;
        ranks[r].bank[1].kvw_va      = (uint64_t)(uintptr_t)k->kvw_b1;
        ranks[r].bank[1].ctx_kvw_va  = (uint64_t)(uintptr_t)k->ctx_kvw_b1;
        ranks[r].bank[1].rpos_va     = (uint64_t)(uintptr_t)k->rpos_b1;
        ranks[r].bank[1].ibound1_va  = (uint64_t)(uintptr_t)k->ibound1_b1;
        ranks[r].bank[1].ibound2_va  = (uint64_t)(uintptr_t)k->ibound2_b1;
        ranks[r].bank[1].cplan1_va   = (uint64_t)(uintptr_t)k->cplan1_b1;
        ranks[r].bank[1].cplan2_va   = (uint64_t)(uintptr_t)k->cplan2_b1;
        ranks[r].bank[1].wplan1_va   = (uint64_t)(uintptr_t)k->wplan1_b1;
        ranks[r].bank[1].wplan2_va   = (uint64_t)(uintptr_t)k->wplan2_b1;
        ranks[r].bank[1].ctx_rcos_va = (uint64_t)(uintptr_t)k->ctx_rcos_b1;
        ranks[r].bank[1].ctx_rsin_va = (uint64_t)(uintptr_t)k->ctx_rsin_b1;
        ranks[r].bank[1].wt_desc_va  = (uint64_t)(uintptr_t)&k->wt_desc_b1;
        ranks[r].has_bank1           = 1;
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

/* The tagged scratch is cleared before step 0 and every 4096 steps, never in between, and not below the tagged part. */
static void test_short_tags(void) {
    static Step1ServeBridge b;
    static MockCtx m;
    setup_bridge(&b, &m, 1);
    b.ops.handoff_copy = dummy_copy;
    static const uint32_t at[] = {0, 1, 4095, 4096, 4097};
    for (uint32_t n = 0; n < sizeof at / sizeof at[0]; ++n) {
        const uint32_t step = at[n];
        b.steps_run = step;
        for (int r = 0; r < 4; ++r) {
            MockRankMem *k = &m.rk[r];
            memset(k->mid8, 0xA5, sizeof k->mid8);
            memset(k->qr8, 0xA5, sizeof k->qr8);
            memset(k->ypart, 0xA5, sizeof k->ypart);
            memset(k->y8, 0xA5, sizeof k->y8);
        }
        Step1BridgeReq rq;
        Step1BridgeResult res;
        const char *why = NULL;
        const uint32_t draft[6] = {44, 100, 101, 102, 103, 104};
        fill_req(&rq, 0, 7, 100 + 3 * n, g_bt_swa, 8, draft);
        assert(step1_serve_bridge_step(&b, &rq, &res, &why) == 0);
        const uint8_t want = step % 4096 ? 0xA5 : 0;
        for (int r = 0; r < 4; ++r) {
            const MockRankMem *k = &m.rk[r];
            for (size_t i = 0; i < sizeof k->mid8; ++i) assert(k->mid8[i] == want);
            for (size_t i = 0; i < sizeof k->qr8; ++i) assert(k->qr8[i] == (STEP1_TP == 4 && i < 24576 ? 0xA5 : want));
            for (size_t i = 0; i < sizeof k->ypart; ++i) assert(k->ypart[i] == want);
            for (size_t i = 0; i < sizeof k->y8; ++i) assert(k->y8[i] == (STEP1_TP == 4 && i < 32768 ? 0xA5 : want));
        }
    }
}

static void test_handoff_vocab(void) {
    const uint32_t vocab = 4096;
    int32_t out[6] = {0, 4095, 1, -1, -1, -1}, mids[5] = {4095, 0, 1, 2, 3};
    uint32_t emitted[6], accepted, next[6], n;
    assert(step1_handoff_draft_to_prefill(out, 2, 3, 2, mids, vocab, emitted, &accepted, next, &n) == 0);
    assert(accepted == 3 && emitted[1] == vocab - 1 && n == 6 && next[1] == vocab - 1);
    out[1] = (int32_t)vocab;
    assert(step1_handoff_draft_to_prefill(out, 2, 3, 2, NULL, vocab, emitted, &accepted, next, &n) != 0);
    out[1] = 0;
    mids[4] = (int32_t)vocab + 1;
    assert(step1_handoff_draft_to_prefill(out, 2, 3, 2, mids, vocab, emitted, &accepted, next, &n) != 0);
    printf("PASS test_handoff_vocab (emitted and next draft tokens)\n");
}

static int32_t g_stop[4];
static int get_stop(void *c, int r, void *dst, uint64_t va, size_t n) { (void)c; (void)va; memcpy(dst, &g_stop[r], n); return 0; }

/* The 9 host words of each rank arrive in any order: no tokens before the last needed word, exactly the step's tokens after
 * it, and none at all with STOP set, one rank different or a wrong forced count. */
static void test_early_look(void) {
    static Step1ServeBridge b;
    static C1Outputs o[4];
    typedef struct { int32_t *at, v; int need; } Word;
    srand(7);
    b.ops.get_dev = get_stop;
    b.early_vocab = 129280;
    for (int r = 0; r < 4; ++r) b.rank[r].outh = &o[r];
    for (int it = 0; it < 50000; ++it) {
        const uint32_t os = (uint32_t)it & 1u;
        const int f = rand() % 6, kind = it % 8;   /* 5: stop, 6: a rank differs, 7: wrong forced count, else good */
        int32_t t[6], got[6];
        Word w[36];
        int n = 0, open = 0;
        for (int i = 0; i < 6; ++i) t[i] = i <= f ? rand() % 129280 : -1;
        b.out_slot = os;
        b.early_forced = kind == 7 ? (uint32_t)(f + 1) % 6 + 1 : it & 2 ? (uint32_t)f + 1 : 0;
        memset(o, 0xFF, sizeof o);
        for (int r = 0; r < 4; ++r) {
            g_stop[r] = kind == 5 && r == it % 4;
            for (int i = 0; i < 6; ++i) w[n++] = (Word){&o[r].out[os][0][i], t[i], i <= f};
            w[n++] = (Word){&o[r].verdict[os][0][0], f, 1};
            w[n++] = (Word){&o[r].verdict[os][1][0], 5 - f, 1};
            w[n++] = (Word){&o[r].verdict[os][2][0], f, 1};
        }
        if (kind == 6) w[9 * (1 + rand() % 3)].v ^= 1;
        for (int i = 0; i < n; ++i) open += w[i].need;
        for (int left = n; left; --left) {
            const int k = rand() % left;
            *w[k].at = w[k].v;
            open -= w[k].need;
            w[k] = w[left - 1];
            const int g = step1_bridge_early_look(&b, got);
            if (kind < 5) assert(g == (open ? 0 : f + 1) && (!g || !memcmp(got, t, (size_t)g * 4)));
            else assert(g <= 0 && (open || g == -1));
        }
    }
}

/* The descriptor of the GPU copy at the hand-over, run on the CPU, gives the bytes of the host copy. */
static void test_hand_over_copy(void) {
    enum { PAGES = 12, ROWS = PAGES * STEP1_HO_PAGE_TOKENS, SLOTS = 2 };
    const size_t kv = (size_t)ROWS * STEP1_HO_SWA_DATA_ROW, sc = (size_t)ROWS * STEP1_HO_SWA_SCALE_ROW;
    const size_t rd = (size_t)SLOTS * STEP1_HO_RING_SLOTS * STEP1_HO_SWA_DATA_ROW, rs = (size_t)SLOTS * STEP1_HO_RING_SLOTS * STEP1_HO_SWA_SCALE_ROW;
    const size_t cs = STEP1_HO_COMP_RING * STEP1_HO_COMP_ROW_B, pv = 3 * STEP1_HO_COMP_ROW_B, L = STEP1_HO_SWA_LAYERS, O = STEP1_HO_COMP_OWNERS;
    const size_t ring = L * (rd + rs) + 2 * O * SLOTS * cs;
    uint8_t *src = malloc(L * (kv + sc) + 2 * O * pv), *out[2] = {malloc(ring), malloc(ring)};
    static uint32_t bt[65536];
    assert(src && out[0] && out[1]);
    for (size_t i = 0; i < L * (kv + sc) + 2 * O * pv; ++i) src[i] = (uint8_t)((i * 2654435761u) >> 13);
    const uint32_t len[] = {1, 2, 15, 16, 17, 127, 128, 129, 133, 134, 700, 701, 4097};
    for (size_t n = 0; n < sizeof len / sizeof len[0]; ++n) {
        for (uint32_t i = 0; i < 65536; ++i) bt[i] = (i * 5 + 3) % PAGES;
        Step1PagedSwa ps = {.bt_swa = bt, .n_bt_swa = 65536, .swa_pages = PAGES};
        Step1PagedComp pc = {.prior_slot = len[n] & 1u ? 2 : STEP1_HO_NO_TAIL, .n_prev_slots = 3};
        Step1RingSwa sw[2] = {{.ring_num_slots = SLOTS, .step_slot = 1}, {.ring_num_slots = SLOTS, .step_slot = 1}};
        Step1RingComp co[2] = {{.cstate_bytes = cs, .num_slots = SLOTS, .step_slot = 1}, {.cstate_bytes = cs, .num_slots = SLOTS, .step_slot = 1}};
        for (size_t l = 0; l < L; ++l) {
            ps.swa_kv[l] = src + l * (kv + sc);
            ps.swa_sc[l] = src + l * (kv + sc) + kv;
            for (int k = 0; k < 2; ++k) { sw[k].kwd[l] = out[k] + l * (rd + rs); sw[k].kws[l] = out[k] + l * (rd + rs) + rd; }
        }
        for (size_t c = 0; c < O; ++c) {
            pc.prev_v[c] = (float *)(void *)(src + L * (kv + sc) + 2 * c * pv);
            pc.prev_g[c] = (float *)(void *)(src + L * (kv + sc) + (2 * c + 1) * pv);
            for (int k = 0; k < 2; ++k) { co[k].ckv[c] = out[k] + L * (rd + rs) + 2 * c * SLOTS * cs; co[k].cscore[c] = co[k].ckv[c] + SLOTS * cs; }
        }
        memset(out[0], 0x5A, ring);
        memset(out[1], 0x5A, ring);
        assert(step1_handoff_swa_to_step(&ps, &sw[0], len[n], NULL, NULL) == 0);
        assert(step1_handoff_comp_to_step(&pc, &co[0], len[n], NULL, NULL) == 0);
        Step1HiDesc d;
        assert(step1_hi_desc_build(&d, &sw[1], &ps, &co[1], &pc, len[n]) == 0 && step1_hi_copy_cpu_exec(&d) == 0);
        assert(memcmp(out[0], out[1], ring) == 0);
        bt[(len[n] - 1) / STEP1_HO_PAGE_TOKENS] = PAGES;   /* a page that does not exist */
        assert(step1_hi_desc_build(&d, &sw[1], &ps, &co[1], &pc, len[n]) != 0);
    }
    free(src);
    free(out[0]);
    free(out[1]);
}

/* Host Step A unit tests: (1) 20-step bit-exact equivalence + bank toggle + post-sync byte drop,
 * (2) disjoint-bank isolation during draft, (3) EOS / request-switch abort, (4) page-boundary crossing
 * with lazy page allocation, (5) drop/evict/mark_obj_changed/4096-step invalidation, (6) missed early tokens. */
static void test_overlap_prep(uint32_t al) {
    static Step1ServeBridge b_ref, b_ov;
    static MockCtx m_ref, m_ov;
    static uint32_t bt_a[128], bt_b[128];
    for (uint32_t i = 0; i < 128; ++i) {
        bt_a[i] = i;
        bt_b[i] = 1000u + i;
        g_bt_swa[i] = i % 8u;
    }
    setup_bridge(&b_ref, &m_ref, 1);
    setup_bridge(&b_ov, &m_ov, 1);
    b_ref.ops.handoff_copy = dummy_copy;
    b_ov.ops.handoff_copy  = dummy_copy;
    step1_serve_bridge_set_overlap_prep(&b_ov, 1);
    m_ov.bridge_ref = &b_ov;
    m_ov.simulate_early_prep = 1;
    m_ov.verify_disjoint_bank = 1;
    m_ref.force_acc = 4u;
    m_ov.force_acc = 4u;

    uint32_t seq = 10u;
    uint32_t draft_ref[6] = {11, 12, 13, 14, 15, 16};
    uint32_t draft_ov[6]  = {11, 12, 13, 14, 15, 16};
    int32_t eng_ref[3] = {1, 2, 3}, eng_ov[3] = {1, 2, 3};

    /* (1) & (2) & (4): 20 steps crossing page boundaries 16, 32, 48, 64, 80 with lazy n_pages growth */
    uint32_t prev_bank = 0u;
    uint64_t ref_bytes_after0 = 0, ov_bytes_after0 = 0, ref_zeros_after0 = 0, ov_zeros_after0 = 0;
    for (int st = 0; st < 20; ++st) {
        const uint32_t np = (seq + 6u + 15u) / 16u; /* lazy allocation: only pages needed for current step */
        Step1BridgeReq rq_ref, rq_ov;
        Step1BridgeResult rs_ref, rs_ov;
        const char *why = NULL;
        fill_req(&rq_ref, 0, 777, seq, bt_a, np, draft_ref);
        fill_req(&rq_ov,  0, 777, seq, bt_a, np, draft_ov);
        memcpy(rq_ref.engram_hist, eng_ref, sizeof(eng_ref));
        memcpy(rq_ov.engram_hist,  eng_ov,  sizeof(eng_ov));
        if (st == 1) {
            m_ref.put_bytes = m_ov.put_bytes = 0;
            m_ref.zero_calls = m_ov.zero_calls = 0;
        }
        /* Alternate pairs of synthetic widths so both changes and repeats occur. */
        const uint32_t forced = al ? (st % 4 < 2 ? 3u : 4u) : 0u;
        if (al) {
            m_ref.force_acc = m_ov.force_acc = forced;
            rq_ov.next_forced = (st + 1) % 4 < 2 ? 3u : 4u;
        }
        assert(step1_bridge_run(&b_ref, &rq_ref, &rs_ref, &why, al, forced) == 0);
        assert(step1_bridge_run(&b_ov,  &rq_ov,  &rs_ov,  &why, al, forced) == 0);
        assert(memcmp(&rs_ref, &rs_ov, sizeof(rs_ref)) == 0);
        /* Active bank inputs must match reference byte-for-byte */
        const uint32_t bk = b_ov.cur_bank & 1u;
        if (st > 0) assert(bk == (prev_bank ^ 1u));
        prev_bank = bk;
        const MockRankMem *kr = &m_ref.rk[0], *ko = &m_ov.rk[0];
        assert(memcmp(kr->tids,     bk ? ko->tids_b1     : ko->tids,     sizeof(kr->tids)) == 0);
        assert(memcmp(kr->dids,     bk ? ko->dids_b1     : ko->dids,     sizeof(kr->dids)) == 0);
        assert(memcmp(kr->snap,     bk ? ko->snap_b1     : ko->snap,     sizeof(kr->snap)) == 0);
        assert(memcmp(kr->kmeta,    bk ? ko->kmeta_b1    : ko->kmeta,    sizeof(kr->kmeta)) == 0);
        assert(memcmp(kr->kvw,      bk ? ko->kvw_b1      : ko->kvw,      sizeof(kr->kvw)) == 0);
        assert(memcmp(kr->ctx_kvw,  bk ? ko->ctx_kvw_b1  : ko->ctx_kvw,  sizeof(kr->ctx_kvw)) == 0);
        assert(memcmp(kr->rpos,     bk ? ko->rpos_b1     : ko->rpos,     sizeof(kr->rpos)) == 0);
        assert(memcmp(kr->ibound1,  bk ? ko->ibound1_b1  : ko->ibound1,  sizeof(kr->ibound1)) == 0);
        assert(memcmp(kr->ibound2,  bk ? ko->ibound2_b1  : ko->ibound2,  sizeof(kr->ibound2)) == 0);
        assert(memcmp(kr->cplan1,   bk ? ko->cplan1_b1   : ko->cplan1,   6 * 4 * sizeof(int32_t)) == 0);
        assert(memcmp(kr->cplan2,   bk ? ko->cplan2_b1   : ko->cplan2,   6 * 4 * sizeof(int32_t)) == 0);
        assert(memcmp(kr->wplan1,   bk ? ko->wplan1_b1   : ko->wplan1,   6 * 4 * sizeof(int32_t)) == 0);
        assert(memcmp(kr->wplan2,   bk ? ko->wplan2_b1   : ko->wplan2,   6 * 4 * sizeof(int32_t)) == 0);
        assert(memcmp(kr->ctx_rcos, bk ? ko->ctx_rcos_b1 : ko->ctx_rcos, sizeof(kr->ctx_rcos)) == 0);
        assert(memcmp(kr->ctx_rsin, bk ? ko->ctx_rsin_b1 : ko->ctx_rsin, sizeof(kr->ctx_rsin)) == 0);
        assert(memcmp(kr->sparam,   bk ? ko->sparam_b1   : ko->sparam,   sizeof(kr->sparam)) == 0);
        {
            Step1WtDesc w_ref = kr->wt_desc, w_ov = bk ? ko->wt_desc_b1 : ko->wt_desc;
            assert(w_ref.verdict_va - (uint64_t)(uintptr_t)&kr->outsl ==
                   w_ov.verdict_va  - (uint64_t)(uintptr_t)&ko->outsl);
            w_ref.verdict_va = w_ov.verdict_va = 0;
            assert(memcmp(&w_ref, &w_ov, sizeof(w_ref)) == 0);
        }
        seq = rs_ref.seq_len_next;
        memcpy(draft_ref, rs_ref.next_draft, sizeof(draft_ref));
        memcpy(draft_ov,  rs_ov.next_draft,  sizeof(draft_ov));
        memcpy(eng_ref,   rs_ref.engram_hist_next, sizeof(eng_ref));
        memcpy(eng_ov,    rs_ov.engram_hist_next,  sizeof(eng_ov));
    }
    ref_bytes_after0 = m_ref.put_bytes;
    ov_bytes_after0  = m_ov.put_bytes;
    ref_zeros_after0 = m_ref.zero_calls;
    ov_zeros_after0  = m_ov.zero_calls;
    assert(b_ov.overlap_hits == 19u && b_ov.overlap_aborts == 0u);
    assert(b_ov.overlap_wt_hits > 0u && b_ov.overlap_wt_hits < 19u); /* page crossings skip pre-wt cleanly */
    assert(ov_zeros_after0 == 0u && ref_zeros_after0 == 19u * 12u);  /* 0 post-sync zeroes instead of 228 */
    assert(ov_bytes_after0 * 4u < ref_bytes_after0);                 /* >4x drop in post-sync put bytes + 100% of 42KB/rank zeros hidden */

    if (al) {
        puts("PASS synthetic overlap (3/3/4/4, 19 hits, exact bank inputs)");
        return;
    }

    /* (3) EOS / request-switch abort: prepped for req 777, next step runs req 888 on slot 1 */
    assert(b_ov.prepped.valid == 1);
    {
        uint32_t d_b[6] = {21, 22, 23, 24, 25, 26};
        Step1BridgeReq rq_ref, rq_ov;
        Step1BridgeResult rs_ref, rs_ov;
        const char *why = NULL;
        fill_req(&rq_ref, 1, 888, 20, bt_b, 4, d_b);
        fill_req(&rq_ov,  1, 888, 20, bt_b, 4, d_b);
        assert(step1_serve_bridge_step(&b_ref, &rq_ref, &rs_ref, &why) == 0);
        assert(step1_serve_bridge_step(&b_ov,  &rq_ov,  &rs_ov,  &why) == 0);
        assert(memcmp(&rs_ref, &rs_ov, sizeof(rs_ref)) == 0);
        assert(b_ov.overlap_aborts == 1u);
    }

    /* (5) Invalidation on drop_slot / mark_obj_changed / 4096-step boundary */
    assert(b_ov.prepped.valid == 1);
    step1_serve_bridge_drop_slot(&b_ov, 1);
    assert(b_ov.prepped.valid == 0 && b_ov.overlap_aborts == 2u);
    assert(b_ov.overlap_preps == b_ov.overlap_hits + b_ov.overlap_aborts + (uint64_t)b_ov.prepped.valid);
    step1_serve_bridge_mark_obj_changed(&b_ov);
    assert(b_ov.cyc_dirty == 1 && b_ov.prepped.valid == 0);

    /* (6) Missed early tokens (suppress_early=1): prep_early does not run, next step still exact */
    m_ov.suppress_early = 1;
    {
        uint32_t d_b[6] = {31, 32, 33, 34, 35, 36};
        Step1BridgeReq rq_ref, rq_ov;
        Step1BridgeResult rs_ref, rs_ov;
        const char *why = NULL;
        fill_req(&rq_ref, 2, 999, 30, bt_b, 4, d_b);
        fill_req(&rq_ov,  2, 999, 30, bt_b, 4, d_b);
        assert(step1_serve_bridge_step(&b_ref, &rq_ref, &rs_ref, &why) == 0);
        assert(step1_serve_bridge_step(&b_ov,  &rq_ov,  &rs_ov,  &why) == 0);
        assert(b_ov.prepped.valid == 0);
        assert(b_ov.overlap_preps == b_ov.overlap_hits + b_ov.overlap_aborts);
        assert(memcmp(&rs_ref, &rs_ov, sizeof(rs_ref)) == 0);
    }

    /* (7) Rank-3-only SWA page remap has to miss overlap_wt_ok and re-upload rank 3 wt_desc */
    m_ov.suppress_early = 0;
    {
        uint32_t bt_swa_r3[64];
        for (uint32_t i = 0; i < 64; ++i) bt_swa_r3[i] = i;
        uint32_t d_c[6] = {41, 42, 43, 44, 45, 46};
        Step1BridgeReq rq_ref, rq_ov;
        Step1BridgeResult rs_ref, rs_ov;
        const char *why = NULL;
        fill_req(&rq_ref, 3, 1001, 4, bt_b, 4, d_c);
        fill_req(&rq_ov,  3, 1001, 4, bt_b, 4, d_c);
        rq_ref.paged_swa[3].bt_swa = bt_swa_r3; rq_ref.paged_swa[3].n_bt_swa = 64;
        rq_ov.paged_swa[3].bt_swa  = bt_swa_r3; rq_ov.paged_swa[3].n_bt_swa  = 64;
        assert(step1_serve_bridge_step(&b_ref, &rq_ref, &rs_ref, &why) == 0);
        assert(step1_serve_bridge_step(&b_ov,  &rq_ov,  &rs_ov,  &why) == 0);
        assert(b_ov.prepped.valid == 1 && b_ov.prepped.has_wt_desc == 1);
        /* Remap rank 3 SWA page 0 -> 5 only (ranks 0..2 unchanged) */
        const uint64_t wt_hits_before = b_ov.overlap_wt_hits;
        bt_swa_r3[0] = 5u;
        fill_req(&rq_ref, 3, 1001, rs_ref.seq_len_next, bt_b, 4, rs_ref.next_draft);
        fill_req(&rq_ov,  3, 1001, rs_ov.seq_len_next,  bt_b, 4, rs_ov.next_draft);
        memcpy(rq_ref.engram_hist, rs_ref.engram_hist_next, sizeof(rq_ref.engram_hist));
        memcpy(rq_ov.engram_hist,  rs_ov.engram_hist_next,  sizeof(rq_ov.engram_hist));
        rq_ref.paged_swa[3].bt_swa = bt_swa_r3; rq_ref.paged_swa[3].n_bt_swa = 64;
        rq_ov.paged_swa[3].bt_swa  = bt_swa_r3; rq_ov.paged_swa[3].n_bt_swa  = 64;
        assert(step1_serve_bridge_step(&b_ref, &rq_ref, &rs_ref, &why) == 0);
        assert(step1_serve_bridge_step(&b_ov,  &rq_ov,  &rs_ov,  &why) == 0);
        assert(b_ov.overlap_wt_hits == wt_hits_before); /* rank-3 remap must NOT hit pre-wt */
        const uint32_t bk = b_ov.cur_bank & 1u;
        Step1WtDesc w3_ref = m_ref.rk[3].wt_desc;
        Step1WtDesc w3_ov  = bk ? m_ov.rk[3].wt_desc_b1 : m_ov.rk[3].wt_desc;
        w3_ref.verdict_va = w3_ov.verdict_va = 0;
        assert(memcmp(&w3_ref, &w3_ov, sizeof(w3_ref)) == 0);
        assert(b_ov.overlap_preps == b_ov.overlap_hits + b_ov.overlap_aborts + (uint64_t)b_ov.prepped.valid);
    }

    /* A partial upload (two ranks written) must leave no reusable shadow, and turning overlap_prep
     * off afterwards must still upload sparam in full when reusing that invalidated bank. */
    {
        uint32_t d_f[6] = {51, 52, 53, 54, 55, 56};
        Step1BridgeReq rq;
        Step1BridgeResult rs;
        const char *why = NULL;
        fill_req(&rq, 0, 1002, 4, bt_b, 4, d_f);
        m_ov.fail_prep_put = 1;
        assert(step1_serve_bridge_step(&b_ov, &rq, &rs, &why) == 0);
        const uint32_t nb = b_ov.cur_bank ^ 1u;
        assert(!m_ov.fail_prep_put && !b_ov.prepped.valid);
        assert(!b_ov.bank_const_valid[nb] && !b_ov.bank_synth_valid[nb]);

        for (int r = 0; r < 4; ++r) {
            uint32_t *sp = nb ? m_ov.rk[r].sparam_b1 : m_ov.rk[r].sparam;
            sp[0] = 0xDEADBEEFu;
            sp[C1_OUT_SLOT_ROW * 8u + STEP1_BR_OUT_SLOT_WORD] = 0xDEADBEEFu;
        }
        const uint32_t want_os = b_ov.out_slot & 1u;
        b_ov.cur_bank = nb;
        step1_serve_bridge_set_overlap_prep(&b_ov, 0);
        fill_req(&rq, 0, 1002, rs.seq_len_next, bt_b, 4, rs.next_draft);
        memcpy(rq.engram_hist, rs.engram_hist_next, sizeof(rq.engram_hist));
        assert(step1_serve_bridge_step(&b_ov, &rq, &rs, &why) == 0);
        assert(b_ov.bank_const_valid[nb] == 1);
        for (int r = 0; r < 4; ++r) {
            const uint32_t *sp = nb ? m_ov.rk[r].sparam_b1 : m_ov.rk[r].sparam;
            assert(sp[0] == 0x3F800000u);
            assert(sp[C1_OUT_SLOT_ROW * 8u + STEP1_BR_OUT_SLOT_WORD] == want_os);
        }
        step1_serve_bridge_set_overlap_prep(&b_ov, 1);
    }

    /* (8) Injected kick_and_sync failure after prep_early must account via invalidate_prepped */
    {
        uint32_t d_f[6] = {51, 52, 53, 54, 55, 56};
        Step1BridgeReq rq_ov;
        Step1BridgeResult rs_ov;
        const char *why = NULL;
        fill_req(&rq_ov, 0, 1003, 4, bt_b, 4, d_f);
        m_ov.fail_sync_after_prep = 1;
        assert(step1_serve_bridge_step(&b_ov, &rq_ov, &rs_ov, &why) != 0);
        assert(b_ov.faulted == 1 && b_ov.prepped.valid == 0);
        assert(b_ov.overlap_preps == b_ov.overlap_hits + b_ov.overlap_aborts);
    }
    printf("PASS test_overlap_prep (20-step exact equiv, bank toggle, disjoint check, page cross, switch abort, invalidation, miss fallback, rank3 SWA remap, partial upload, sync fault accounting; post-sync bytes %llu vs %llu, zeros %llu vs %llu)\n",
           (unsigned long long)ov_bytes_after0, (unsigned long long)ref_bytes_after0,
           (unsigned long long)ov_zeros_after0, (unsigned long long)ref_zeros_after0);
}

int main(void) {
    for (int i = 0; i < 4096; ++i) g_lut[i] = (uint32_t)i;
    g_rope = (float *)calloc((size_t)(1048576 + 16) * 32u, sizeof(float));
    assert(g_rope != NULL);
    for (int i = 0; i < 1024 * 32; ++i) g_rope[i] = 0.5f;
    test_classifier();
    test_rot_vote_and_probe();
    test_fast_host_and_rollback();
    test_short_tags();
    test_handoff_vocab();
    test_early_look();
    test_hand_over_copy();
    test_overlap_prep(351);
    test_overlap_prep(0);
    free(g_rope);
    printf("test_step1_bridge: PASS\n");
    return 0;
}
