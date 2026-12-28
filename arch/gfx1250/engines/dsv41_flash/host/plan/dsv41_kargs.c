/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * DSv4.1 Flash kernel argument builders (E3-K). See dsv41_kargs.h. Freestanding C.
 * Kernarg layouts come from the kernels' own ABI headers, so a layout change breaks this build.
 */
#include "dsv41_kargs.h"

#include "dsv41_kargs_abi.h"
#include "dsv41_ws_n32k4.h"
#include "dsv41_index_step.h"
#include "dsv41_engram_abi.h"
#include "dsv41_seed_head.h"   /* */

#define P(x) ((void *)(uintptr_t)(x))

uint64_t dsv41_inbox_sub(const Dsv41Arena *a) { return 2ull * a->max_m * DIM; }

uint64_t dsv41_buf_va(const Dsv41Arena *a, const Dsv41Bind *b, int rank, int buf) {
    if (buf <= B_NONE || buf >= B_COUNT) return 0;
    if (a->size[buf]) return b->arena_va[rank] + a->off[buf];
    return b->ext[buf];
}

static void zfill(uint8_t *p, uint32_t n) { for (uint32_t i = 0; i < n; ++i) p[i] = 0; }
static void put(uint8_t *dst, const void *src, uint32_t n) {
    const uint8_t *s = (const uint8_t *)src;
    for (uint32_t i = 0; i < n; ++i) dst[i] = s[i];
}
static uint32_t al(uint32_t x) { return (x + KARGS_ALIGN - 1) & ~(KARGS_ALIGN - 1); }

uint64_t dsv41_kargs_bytes(const Dsv41Plan *p) {
    uint64_t n = 0;
    if (!p || p->n > PL_MAX_LAUNCH) return 0;
    for (uint32_t i = 0; i < p->n; ++i)
        if (p->l[i].kernel>=K_COUNT) return 0;
    for (uint32_t i = 0; i < p->n; ++i) { const uint32_t ks = dsv41_launch_karg_size(&p->l[i]); n += al(ks ? ks : 1); }
    return n;
}

typedef struct {
    const Dsv41Arena *a;
    const Dsv41Bind *b;
    const Dsv41Launch *l;
    const Dsv41DraftDispatch *d;
} B;

#include "draft_glue.inc"


static uint64_t va(const B *c, int buf) { return dsv41_buf_va(c->a, c->b, c->b->rank, buf); }
static uint64_t sc(const B *c, int buf, uint32_t row) { return va(c, buf) + (uint64_t)c->a->max_m * row; }  /* MXFP8 scales */
#include "index_glue.inc"
static uint64_t rot(const B *c) { return c->b->rot[dsv41_layer_ratio(c->l->layer) != 0]; }
static const Dsv41WRef *wref(const B *c) { return &c->b->w[c->l->wl][c->l->wt]; }
static int zsrc(const B *c, int r) { return (c->l->zrd >> r) & 1; }
static uint64_t inbox(const B *c, int rank, int slot, int src) {
    return c->b->arena_va[rank] + c->a->off[B_INBOX0 + slot] + (uint64_t)src * dsv41_inbox_sub(c->a);
}

static int build_engram(const B *c,uint8_t *dst,unsigned bytes) {
    const Dsv41Launch *l=c->l;
    const Dsv41EngramBind *t=c->b->engram;
    if (!t || !dsv41_layer_engram(l->layer)) return -1;
    const unsigned j=l->layer==14;
    if (l->kernel==K_ENGRAM_GATHER) {
        Dsv41EngramGatherArgs k;
        if (bytes!=sizeof k || l->grid_wgs!=24*l->M || !t->row_ids[j] || !t->table_w[j] ||
            !t->table_s[j] || (t->row_ids[j]&3) || (t->table_w[j]&15) || (t->table_s[j]&3)) return -1;
        zfill((uint8_t*)&k,sizeof k);
        k.row_ids=P(t->row_ids[j]); k.table_w=P(t->table_w[j]); k.table_s=P(t->table_s[j]);
        k.out_x=P(va(c,B_ENG_X)); k.out_xs=P(sc(c,B_ENG_X,6144));
        k.M=l->M; k.total_rows=j?DSV41_ENGRAM_N_EMB_L14:DSV41_ENGRAM_N_EMB_L1;
        put(dst,&k,sizeof k);
    } else {
        Dsv41EngramGateArgs k;
        if (bytes!=sizeof k || l->grid_wgs!=4*l->M || !t->gw[j] || (t->gw[j]&15) ||
            l->rd[0]!=B_ENG_KV || (l->rd[1]!=B_S0 && l->rd[1]!=B_S1) ||
            (l->wr[0]!=B_S0 && l->wr[0]!=B_S1) || l->wr[0]==l->rd[1]) return -1;
        zfill((uint8_t*)&k,sizeof k);
        k.s_in=P(va(c,l->rd[1])); k.s_out=P(va(c,l->wr[0]));
        k.kv=P(va(c,B_ENG_KV)); k.gw=P(t->gw[j]); k.token_mask=P(t->mask);
        k.M=l->M; k.kv_is_f32=0;
        put(dst,&k,sizeof k);
    }
    return 0;
}

/* seam counters: ceil(M/4) u32 at KC_SEAM, or at KC_SEAM_BIG in big steps (M > PL_MAX_M) */
static uint64_t seam_kc(const B *c) { return c->l->M > PL_MAX_M ? KC_SEAM_BIG : KC_SEAM; }

static int build_gemm(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    const uint32_t G = l->g_g, N = l->g_n, Kp = l->g_kp, shx = (l->g_flags & PL_G_SHARED_X) != 0, row = shx ? Kp : G * Kp;
    const Dsv41WRef *w = wref(c);
    GemmKargs k;
    zfill((uint8_t *)&k, sizeof k);
    k.x = P(va(c, l->rd[0])); k.xs = P(sc(c, l->rd[0], row));
    k.wp = P(w->a); k.ws = P(w->b);
    k.y = P(va(c, l->wr[0]));
    k.M = (int)l->M; k.N = (int)N; k.Kp = (int)Kp; k.groups = (int)G; k.out_bf16 = l->wt == W_ENG_WKV;
    k.x_g = shx ? 0 : Kp; k.xs_g = shx ? 0 : Kp / 32; k.wp_g = (long long)N * Kp; k.ws_g = (long long)(N / 32) * (Kp / 32);
    if (l->g_flags & PL_G_PLANAR) { k.ldy = (int)N; k.y_g = (long long)c->a->max_m * N; }   /* [G][max_m][N] */
    else { k.ldy = (int)(G * N); k.y_g = N; }                                  /* [M][G * N] */
    k.kslices = l->g_ks; k.ldx = (int)row;
    if (dsv41_kernel_is_tdm(l->kernel)) {   /* n32k4 scales: dsv41_kargs_build checked the slot and the address */
        k.ws = P(c->b->ws_n32k4[l->wl][ws_n32k4_slot(l->wt)]);
        k.ws_g = (long long)ws_n32k4_group_stride(N, Kp);
    }
    if (l->kernel == K_GEMM_V3_SH_GU) {
        k.y = 0;
        k.epi.q = P(va(c, B_SH_ACT)); k.epi.qs = P(sc(c, B_SH_ACT, 640u));
        k.epi.q_ld = 640; k.epi.qs_ld = 20;
    } else if (l->epi) {
        k.epi.mode = l->epi;
        k.epi.zero_after = 1;
        k.epi.cnt = P(va(c, B_COUNTERS) + (l->M > PL_MAX_M ? KC_GEMM_BIG : KC_GEMM));   /* [blocks][slabs] */
        if (l->epi == EPI_PUSH) {
            for (int q = 0; q < 4; ++q) k.epi.dst[q] = P(inbox(c, q, l->lamport_slot, c->b->rank));
            k.epi.n_dst = 4; k.epi.dst_ld = (int)DIM;
        } else {
            const int ob = l->wr[1];
            k.epi.q = P(va(c, ob)); k.epi.qs = P(sc(c, ob, G * N));
            k.epi.q_ld = (int)(G * N); k.epi.qs_ld = (int)(G * N / 32);
            if (l->epi == EPI_QROPE) { k.epi.rot = P(rot(c)); k.epi.pos = P(va(c, l->layer>=40 ? B_DPOS : B_POS)); }
        }
    }
    put(out, &k, sizeof k);
    return 0;
}

/* cluster split-K GEMM: epi.cnt = the f32 partial buffer. The kernel gives no error on a case it does not support, so
 * everything it relies on is checked on the built block. zero_after stays 0: it never writes y with an epilogue. */
static int build_gemm_c8(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    GemmKargs k;
    if (l->cluster != PL_GEMM_C8_CLUSTER || l->block != PL_GEMM_C8_BLOCK || !l->n_wr || l->wr[l->n_wr - 1] != B_GEMM_PART ||
        l->grid_wgs != l->g_g * (l->g_n / 32u) * PL_GEMM_C8_CLUSTER ||
        c->a->size[B_GEMM_PART] < (uint64_t)l->g_g * (l->g_n / 32u) * PL_GEMM_C8_PART) return -1;
    build_gemm(c, out);
    put((uint8_t *)&k, out, sizeof k);
    k.epi.zero_after = 0;
    k.epi.cnt = P(va(c, B_GEMM_PART));
    const int qkv = l->wt == W_WQKV_A && l->epi == 0 && k.groups == 1 && k.N == 1792 && k.Kp == 5120;
    const int woa = l->wt == W_WO_A && l->epi == EPI_MXFP8 && k.groups == 2 && k.N == 1024 && k.Kp == 4096 && k.epi.q && k.epi.qs;
    if ((!qkv && !woa) || k.M < 2 || k.M > 16 || k.kslices != 1 || k.out_bf16 || k.epi.add2 || k.epi.n_dst || l->g_flags ||
        !k.epi.cnt || ((uintptr_t)k.epi.cnt & 255) || !k.y) return -1;
    put(out, &k, sizeof k);
    return 0;
}

/* fn of a seam launch: BF16 for the launches that run the BF16 build, F32 for all others. The same test picks the blob. */
static uint64_t seam_fn(const B *c) {
    const Dsv41Launch *l = c->l;
    if (!dsv41_launch_seam_v7(l) && !dsv41_launch_seam16_bf16(l)) return wref(c)->a;
    return c->b->hc_fn_bf16 && (l->wt == W_HC_ATTN || l->wt == W_HC_FFN) ? c->b->hc_fn_bf16[l->wl][l->wt == W_HC_FFN] : 0;
}

static int build_seam(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    const int first = l->n_rd == 2, final_ = l->wt == W_FINAL;   /* first: RD(inbox, counters) */
    const Dsv41WRef *w = wref(c);
    Dsv41HcSeamArgs k;
    zfill((uint8_t *)&k, sizeof k);
    for (int s = 0; s < 4; ++s) k.src[s] = P(inbox(c, c->b->rank, l->lamport_slot, s));
    k.R = P(first ? c->b->zero_stream : va(c, l->rd[1]));
    k.S = P(va(c, l->wr[0]));
    k.coef_in = P(first ? c->b->first_coef : va(c, l->rd[2]));
    k.coef_out = final_ ? 0 : P(va(c, l->wr[1]));
    const uint64_t fn = final_ ? 0 : seam_fn(c);
    if (!final_ && (dsv41_launch_seam_v7(l) || dsv41_launch_seam16_bf16(l)) && !fn) return -1;
    k.fn = P(fn);
    k.base = final_ ? 0 : P(w->b);
    k.scale = final_ ? 0 : P(w->c);
    k.norm_w = P(w->d);
    k.xb = P(va(c, B_XB)); k.part = P(va(c, B_HC_PART)); k.counters = P(va(c, B_COUNTERS) + seam_kc(c));
    k.xq = P(va(c, B_XQ)); k.xs = P(sc(c, B_XQ, DIM)); k.xn = P(va(c, B_XN));
    k.src_ld = DIM; k.n_src = 4; k.M = (int)l->M;
    k.norm_eps = 1e-20f; k.hc_eps = 1e-6f; k.sinkhorn_iters = 20; k.src_kind = 1;
    k.lamport_err = P(va(c, B_LAMPORT_ERR));
    put(out, &k, sizeof k);
    return 0;
}

/* Engram layers: the seam split in two launches of the same kernel (dsv41_hc_seam.h) */
static int build_hc_post(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    Dsv41HcSeamArgs k;
    zfill((uint8_t *)&k, sizeof k);
    for (int s = 0; s < 4; ++s) k.src[s] = P(inbox(c, c->b->rank, l->lamport_slot, s));
    k.R = P(va(c, l->rd[1])); k.S = P(va(c, l->wr[0])); k.coef_in = P(va(c, l->rd[2]));
    k.part = P(va(c, B_HC_PART)); k.counters = P(va(c, B_COUNTERS) + seam_kc(c));     /* fn, norm_w, xb, xq, xs, xn: null */
    k.src_ld = DIM; k.n_src = 4; k.M = (int)l->M;
    k.norm_eps = 1e-20f; k.hc_eps = 1e-6f; k.sinkhorn_iters = 20; k.src_kind = HC_SRC_LAMPORT;
    k.lamport_err = P(va(c, B_LAMPORT_ERR));
    put(out, &k, sizeof k);
    return 0;
}

static int build_hc_mix(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    const Dsv41WRef *w = wref(c);
    Dsv41HcSeamArgs k;
    zfill((uint8_t *)&k, sizeof k);
    k.R = P(va(c, l->rd[0])); k.S = 0; k.coef_in = P(va(c, l->rd[1])); k.coef_out = P(va(c, l->wr[0]));
    const uint64_t fn = seam_fn(c);
    if (dsv41_launch_seam_v7(l) && !fn) return -1;
    k.fn = P(fn); k.base = P(w->b); k.scale = P(w->c); k.norm_w = P(w->d);
    k.xb = P(va(c, B_XB)); k.part = P(va(c, B_HC_PART)); k.counters = P(va(c, B_COUNTERS) + seam_kc(c));
    k.xq = P(va(c, B_XQ)); k.xs = P(sc(c, B_XQ, DIM)); k.xn = P(va(c, B_XN));
    k.src_ld = DIM; k.n_src = 0; k.M = (int)l->M;
    k.norm_eps = 1e-20f; k.hc_eps = 1e-6f; k.sinkhorn_iters = 20; k.src_kind = HC_SRC_IDENTITY;
    k.lamport_err = P(va(c, B_LAMPORT_ERR));    /* push builds: a part slot poll that runs out reports here */
    put(out, &k, sizeof k);
    return 0;
}

static int build_push(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    ArPushKargs k;
    zfill((uint8_t *)&k, sizeof k);
    k.a = P(va(c, l->rd[0]));
    k.b = l->n_rd > 1 ? P(va(c, l->rd[1])) : 0;
    for (int q = 0; q < 4; ++q) k.dst[q] = P(inbox(c, q, l->lamport_slot, c->b->rank));
    k.ld = DIM; k.M = (int)l->M; k.n_dst = 4;
    k.zero_src = l->zrd != 0;
    put(out, &k, sizeof k);
    return 0;
}

static int build_router(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    const Dsv41WRef *w = wref(c);
    const uint32_t P3=3*l->M,U=P3<128?P3:128;
    const uint32_t T = l->layer>=40 ? U+(P3-U)/16 : dsv41_moe_tasks_bound(l->M);
    Dsv41RouterArgs k;
    zfill((uint8_t *)&k, sizeof k);
    k.xn = P(va(c, B_XN)); k.w = P(w->a); k.bias = P(w->b);
    k.part = P(va(c, B_ROUTER_PART)); k.counter = P(va(c, B_COUNTERS) + KC_ROUTER);
    k.topk_ids = P(va(c, B_TOPK_IDS)); k.topk_w = P(va(c, B_TOPK_W));
    k.tasks = P(va(c, B_TASKS)); k.n_tasks = P(va(c, B_TASKS) + 208ull * T);
    k.M = (int)l->M; k.E = l->layer>=40 ? 128 : 384; k.top_k = l->layer>=40 ? 3 : 6; k.max_tasks = (int)T;
    k.gate_temp = 1.0f; k.route_scale = 1.5f;
    put(out, &k, sizeof k);
    return 0;
}

static int build_dual_qkv(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    const Dsv41WRef *w = wref(c);
    const Dsv41Pool noise = {.swa_kv=va(c,B_DNOISE), .swa_sc=sc(c,B_DNOISE,HDIM)};
    const Dsv41Pool *pl = l->layer>=40 ? &noise : &c->b->pool[l->layer];
    Dsv41DualQkvPrepArgs k;
    zfill((uint8_t *)&k, sizeof k);
    k.wqkv_a_out = P(va(c, B_QKV_A)); k.q_norm_w = P(w->a); k.kv_norm_w = P(w->b);
    k.rot = P(rot(c)); k.pos = P(va(c, l->layer>=40 ? B_DPOS : B_POS)); k.swa_pids = P(va(c, l->layer>=40 ? B_DDIRECT : B_SWA_PIDS));
    k.qr_x = P(va(c, B_QR_X)); k.qr_xs = P(sc(c, B_QR_X, QLORA));
    k.swa_kv_ptr = P(pl->swa_kv); k.swa_kv_sc_ptr = P(pl->swa_sc);
    k.M = l->M; k.ld_in = 1792; k.in_bf16 = 0;
    k.flags = DSV41_E24A_FLAG_DIRECT_PHYS_ROW | (zsrc(c, 0) ? DSV41_E24A_FLAG_ZERO_SRC : 0);
    put(out, &k, sizeof k);
    return 0;
}

static int build_wqb_in(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    const Dsv41WRef *w = wref(c), *n = &c->b->w[l->wl][W_QKV_NORMS];
    const int draft = l->layer >= 40, qr = l->n_wr == 4;
    WqbInKargs k;
    zfill((uint8_t *)&k, sizeof k);
    k.in = P(va(c, B_QKV_F)); k.q_norm = P(n->a); k.kv_norm = P(n->b);
    k.rot = P(rot(c)); k.pos = P(va(c, draft ? B_DPOS : B_POS)); k.row = P(va(c, draft ? B_DDIRECT : B_SWA_PIDS));
    k.wp = P(w->a); k.ws = P(w->b);
    k.q = P(va(c, B_Q8)); k.qs = P(sc(c, B_Q8, QB_N));
    k.kv = P(draft ? va(c, B_DNOISE) : c->b->pool[l->layer].swa_kv);
    k.kvs = P(draft ? sc(c, B_DNOISE, HDIM) : c->b->pool[l->layer].swa_sc);
    k.qr_x = qr ? P(va(c, B_QR_X)) : 0; k.qr_xs = qr ? P(sc(c, B_QR_X, QLORA)) : 0;
    k.status = P(va(c, B_LAMPORT_ERR));      /* sticky step error: written only on rejected arguments */
    k.M = l->M; k.N = QB_N;
    put(out, &k, sizeof k);
    return 0;
}

static int build_q_rope(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    Dsv41QRopePackArgs k;
    zfill((uint8_t *)&k, sizeof k);
    k.q_in = P(va(c, B_Q_B)); k.rot = P(rot(c)); k.pos = P(va(c, l->layer>=40 ? B_DPOS : B_POS));
    k.q_ptr = P(va(c, B_Q8)); k.q_sc_ptr = P(sc(c, B_Q8, QB_N));
    k.M = l->M; k.H = NHEAD; k.ld_in_m = QB_N; k.in_bf16 = 0;
    k.flags = zsrc(c, 0) ? DSV41_E24A_FLAG_ZERO_SRC : 0;
    put(out, &k, sizeof k);
    return 0;
}

static int build_inv_rope(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    Dsv41InvRopePackArgs k;
    zfill((uint8_t *)&k, sizeof k);
    k.attn_out = P(va(c, B_ATTN_OUT)); k.rot = P(rot(c)); k.pos = P(va(c, l->layer>=40 ? B_DPOS : B_POS));
    k.wo_a_x = P(va(c, B_WO_A_X)); k.wo_a_xs = P(sc(c, B_WO_A_X, 2 * 4096));
    k.M = l->M; k.H = NHEAD; k.ld_in_m = QB_N; k.in_f32 = 0;
    put(out, &k, sizeof k);
    return 0;
}

static int build_to_mxfp8(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    Dsv41Bf16ToMxfp8Args k;
    zfill((uint8_t *)&k, sizeof k);
    k.in_ptr = P(va(c, l->rd[0])); k.out_fp8 = P(va(c, l->wr[0])); k.out_sc = P(sc(c, l->wr[0], WOB_K));
    k.M = l->M; k.K = WOB_K; k.Kp = WOB_K; k.ld_in = WOB_K; k.ld_out = WOB_K; k.ld_sc = WOB_K / 32; k.in_bf16 = 0;
    k.flags = DSV41_E24A_FLAG_ROUND_BF16 | (zsrc(c, 0) ? DSV41_E24A_FLAG_ZERO_SRC : 0);
    put(out, &k, sizeof k);
    return 0;
}

/* routed MoE: K padded to 640 between GU and DN; dense expert strides */
#define MOE_I     576u
#define MOE_KP    640u
static int build_moe_gu(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    const Dsv41WRef *w = wref(c);
    const uint32_t P3=3*l->M,U=P3<128?P3:128;
    const uint32_t T = l->layer>=40 ? U+(P3-U)/16 : dsv41_moe_tasks_bound(l->M);
    Dsv41MoeGuArgs k;
    zfill((uint8_t *)&k, sizeof k);
    k.x_fp8 = va(c, B_XQ); k.x_scale = sc(c, B_XQ, DIM);
    k.w1_fp4 = w->a; k.w1_scale = w->b; k.w3_fp4 = w->c; k.w3_scale = w->d;
    k.task_list = va(c, B_TASKS);
    k.out_mid_fp8 = va(c, B_MOE_ACT); k.out_mid_scale = va(c, B_MOE_ACT) + 16ull * c->a->max_tasks * MOE_KP;
    k.n_tasks = T; k.H = DIM; k.I_local = MOE_I; k.mid_k_stride = MOE_KP; k.mid_s_stride = MOE_KP / 32;
    k.exp_w_stride = MOE_I * (DIM / 2); k.exp_s_stride = MOE_I * (DIM / 32);
    k.flags = DSV41_MOE_GU_FLAG_PAD_K640;
    k.n_tasks_ptr = va(c, B_TASKS) + 208ull * T;      /* the router's device count: early exit */
    put(out, &k, sizeof k);
    return 0;
}

static int build_moe_dn(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    const Dsv41WRef *w = wref(c);
    const uint32_t P3=3*l->M,U=P3<128?P3:128;
    const uint32_t T = l->layer>=40 ? U+(P3-U)/16 : dsv41_moe_tasks_bound(l->M);
    Dsv41MoeDnArgs k;
    zfill((uint8_t *)&k, sizeof k);
    k.mid_fp8 = va(c, B_MOE_ACT); k.mid_scale = va(c, B_MOE_ACT) + 16ull * c->a->max_tasks * MOE_KP;
    k.w2_fp4 = w->a; k.w2_scale = w->b;
    k.task_list = va(c, B_TASKS); k.out_ptr = va(c, l->wr[0]);
    k.n_tasks = T; k.H = DIM; k.I_local = MOE_I; k.mid_k_stride = MOE_KP; k.mid_s_stride = MOE_KP / 32;
    k.exp_w_stride = DIM * (MOE_KP / 2); k.exp_s_stride = DIM * (MOE_KP / 32);
    k.out_mode = DSV41_MOE_DN_OUT_ATOMIC_F32;
    k.w2_row_bytes = MOE_KP / 2; k.w2_s_row_bytes = MOE_KP / 32;
    k.n_tasks_ptr = va(c, B_TASKS) + 208ull * T;
    if (l->epi == 3) {   /* PL_FUSE_MOE: fused Lamport push of moe_out + shared_out */
        k.out_mode = DSV41_MOE_DN_OUT_ATOMIC_F32_PUSH;
        k.push_add2_ptr = va(c, B_SH_OUT);
        k.push_counters_ptr = va(c, B_COUNTERS) + KC_MOE;
        k.push_err_ptr = va(c, B_LAMPORT_ERR);
        for (int q = 0; q < 4; ++q) k.push_dst[q] = inbox(c, q, l->lamport_slot, c->b->rank);
        k.push_n_dst = 4;
        k.push_flags = DSV41_MOE_DN_PUSH_FLAG_ZERO_AFTER;
        k.push_M = l->M;
        k.push_dst_ld = DIM;
    }
    put(out, &k, sizeof k);
    return 0;
}

/* PL_FUSE_SHARED: routed args + implicit shared chunks at task ids n_tasks..n_tasks+ceil(M/16)-1.
 * Mid slots: codes for max_tasks + ceil(max_m/16) slots, then scales (same base for GU and DN). */
static uint64_t mid_scales_sh(const B *c) {
    return va(c, B_MOE_ACT) + 16ull * (c->a->max_tasks + dsv41_shared_tasks(c->a->max_m)) * MOE_KP;
}
static int build_moe_gu_sh(const B *c, uint8_t *out) {
    Dsv41MoeGuSharedArgs k;
    zfill((uint8_t *)&k, sizeof k);
    build_moe_gu(c, (uint8_t *)&k.base);
    k.base.out_mid_scale = mid_scales_sh(c);
    const Dsv41WRef *s = &c->b->w[c->l->wl][c->l->wt2];
    k.sh_w1_ptr = s->a; k.sh_w1s_ptr = s->b; k.sh_w3_ptr = s->c; k.sh_w3s_ptr = s->d;
    k.sh_M = c->l->M;
    put(out, &k, sizeof k);
    return 0;
}
static int build_moe_dn_sh(const B *c, uint8_t *out) {
    const Dsv41WRef *s = &c->b->w[c->l->wl][c->l->wt2];
    if (dsv41_launch_moe_dn_sh_m384(c->l)) {
        Dsv41MoeDnSharedBArgs k;
        zfill((uint8_t *)&k, sizeof k);
        build_moe_dn(c, (uint8_t *)&k.base);
        k.base.push_add2_ptr = 0;            /* shared expert accumulates directly into B_MOE_OUT */
        k.sh_w2_ptr = s->a; k.sh_w2s_ptr = s->b;
        k.sh_M = c->l->M;
        k.sh_flags = 0;
        k.sh_mid_fp8 = va(c, B_SH_ACT);
        k.sh_mid_scale = sc(c, B_SH_ACT, MOE_KP);
        put(out, &k, sizeof k);
        return 0;
    }
    Dsv41MoeDnSharedArgs k;
    zfill((uint8_t *)&k, sizeof k);
    build_moe_dn(c, (uint8_t *)&k.base);
    k.base.mid_scale = mid_scales_sh(c);
    k.base.push_add2_ptr = 0;            /* the shared expert is inside moe_out: no second addend */
    k.sh_w2_ptr = s->a; k.sh_w2s_ptr = s->b;
    k.sh_M = c->l->M;
    put(out, &k, sizeof k);
    return 0;
}

/* one launch for the whole target MoE. The mid scratch (112 slots) lies at the start of B_MOE_ACT. */
_Static_assert(MM_SYNC_BYTES == PL_MOE_MONO_SYNC && MM_ERR_WORD == PL_MOE_MONO_ERR && MM_WGS == PL_MOE_MONO_WGS &&
               MM_THREADS == PL_MOE_MONO_BLOCK && MM_H == DIM && MM_I == MOE_I && MM_K == MOE_KP, "moe_mono shape");
#define MONO_MIDS 112u
static int build_moe_mono(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    const Dsv41WRef *w = c->b->w[l->wl], *gu = &w[W_MOE_GU], *dn = &w[W_MOE_DN], *sg = &w[W_SH8_GU], *sd = &w[W_SH8_DN];
    if (c->a->size[B_MOE_SYNC] < MM_SYNC_BYTES || c->a->size[B_MOE_ACT] < (uint64_t)MONO_MIDS * (MOE_KP + MOE_KP / 32) ||
        va(c, B_LAMPORT_ERR) != va(c, B_MOE_SYNC) + 4ull * MM_ERR_WORD) return -1;
    if (!w[W_ROUTER].a || !w[W_ROUTER].b || !gu->a || !gu->b || !gu->c || !gu->d || !dn->a || !dn->b ||
        !sg->a || !sg->b || !sg->c || !sg->d || !sd->a || !sd->b) return -1;
    Dsv41MoeMonoArgs k;
    zfill((uint8_t *)&k, sizeof k);
    k.xn = P(va(c, B_XN)); k.rw = P(w[W_ROUTER].a); k.bias = P(w[W_ROUTER].b); k.part = P(va(c, B_ROUTER_PART));
    k.x = P(va(c, B_XQ)); k.xs = P(sc(c, B_XQ, DIM));
    k.w1 = P(gu->a); k.w1s = P(gu->b); k.w3 = P(gu->c); k.w3s = P(gu->d);
    k.sw1 = P(sg->a); k.sw1s = P(sg->b); k.sw3 = P(sg->c); k.sw3s = P(sg->d);
    k.w2 = P(dn->a); k.w2s = P(dn->b); k.sw2 = P(sd->a); k.sw2s = P(sd->b);
    k.mid = P(va(c, B_MOE_ACT)); k.mids = P(va(c, B_MOE_ACT) + (uint64_t)MONO_MIDS * MOE_KP);
    k.sync = P(va(c, B_MOE_SYNC));
    k.topk_ids = P(va(c, B_TOPK_IDS)); k.topk_w = P(va(c, B_TOPK_W));
    for (int q = 0; q < 4; ++q) k.dst[q] = inbox(c, q, l->lamport_slot, c->b->rank);
    k.M = l->M; k.E = 384; k.top_k = 6; k.out_mode = MM_OUT_PUSH;
    k.gate_temp = 1.0f; k.route_scale = 1.5f;      /* as the separate router */
    k.n_dst = 4; k.dst_ld = DIM;
    k.timeout_ticks = 10000000u;                   /* 100 MHz ticks: a traced or slow first launch must not trip it */
    put(out, &k, sizeof k);
    return 0;
}

static int build_swiglu(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    Dsv41SharedSwigluPadArgs k;
    zfill((uint8_t *)&k, sizeof k);
    k.in_ptr = P(va(c, B_SH_GU)); k.up_ptr = 0;
    k.out_fp8 = P(va(c, B_SH_ACT)); k.out_sc = P(sc(c, B_SH_ACT, MOE_KP));
    k.M = l->M; k.ld_in = 2 * MOE_I; k.up_offset = MOE_I; k.in_bf16 = 0;
    k.swiglu_limit = 10.0f;                         /* config.json swiglu_limit */
    k.flags = zsrc(c, 0) ? DSV41_E24A_FLAG_ZERO_SRC : 0;
    put(out, &k, sizeof k);
    return 0;
}

/* CSA2 (E2-4a): planar compressor output (v at +0, g at + max_m*512 f32), YaRN table */
static int build_csa2(const B *c, uint8_t *out, uint32_t *grid) {
    const Dsv41Launch *l = c->l;
    const int L = l->layer, ratio = dsv41_layer_ratio(L);
    const Dsv41Csa2Step *st = &c->b->csa2[ratio == 2 ? 0 : 1];
    const Dsv41Pool *pl = &c->b->pool[L];
    Dsv41Csa2CompressArgs k;
    zfill((uint8_t *)&k, sizeof k);
    k.v_in = P(va(c, B_COMP_VG));
    k.g_in = ratio == 2 ? P(va(c, B_COMP_VG) + 4ull * c->a->max_m * HDIM) : 0;
    k.prev_v_in = P(pl->prev_v); k.prev_g_in = ratio == 2 ? P(pl->prev_g) : 0;     /* one persistent plane */
    k.prev_v_out = st->n_tails ? P(pl->prev_v) : 0;
    k.prev_g_out = st->n_tails && ratio == 2 ? P(pl->prev_g) : 0;
    k.comp_norm_w = P(wref(c)->c);
    k.rot = P(c->b->rot[1]);
    k.emit_table = P(st->emit); k.tail_table = st->n_tails ? P(st->tail) : 0;
    k.latent_bf16 = P(va(c, B_LATENT));
    k.comp_kv_ptr = P(pl->comp_kv); k.comp_kv_sc_ptr = P(pl->comp_sc);
    k.n_emit = st->n_emit; k.n_tails = st->n_tails; k.ratio = (uint32_t)ratio;
    k.v_in_bf16 = 0; k.g_in_bf16 = 0; k.flags = dsv41_launch_kv4(l) ? PL_CSA2_FLAG_FP4 : 0;
    put(out, &k, sizeof k);
    *grid = st->n_emit + st->n_tails;
    return 0;
}

static int build_attn(const B *c, uint8_t *out) {
    const Dsv41Launch *l = c->l;
    const int L = l->layer, cls = dsv41_layer_ratio(L) == 0 ? 0 : dsv41_layer_ratio(L) == 2 ? 1 : 2;
    const Dsv41Pool *pl = L>=40 ? 0 : &c->b->pool[L];
    const Dsv41Csr *cs = &c->b->csr[cls];
    AttnKargs k;
    zfill((uint8_t *)&k, sizeof k);
    k.q_ptr = P(va(c, B_Q8)); k.q_scale_ptr = P(sc(c, B_Q8, QB_N));
    if (L>=40) {
        const Dsv41Advance *r = &c->d->advance;
        k.unified_kv_ptr = c->d->kv.kv[L-40]; k.unified_kv_scale_ptr = c->d->kv.ks[L-40];
        k.kv_ptr = P(va(c,B_DNOISE)); k.kv_scale_ptr = P(sc(c,B_DNOISE,HDIM));
        k.kv_indptr_prefix = r->prefix_ptr; k.kv_indices_prefix = r->prefix_ids;
        k.kv_indptr_extend = r->extend_ptr; k.kv_indices_extend = r->extend_ids;
        k.total_pages = (int)c->d->kv.capacity; k.total_tokens = (int)l->M;
    } else {
        k.unified_kv_ptr = P(cls ? pl->comp_kv : pl->swa_kv); k.unified_kv_scale_ptr = P(cls ? pl->comp_sc : pl->swa_sc);
        k.kv_ptr = P(pl->swa_kv); k.kv_scale_ptr = P(pl->swa_sc);
        k.kv_indptr_prefix = P(cs->indptr_prefix); k.kv_indices_prefix = P(cs->indices_prefix);
        k.kv_indptr_extend = P(cs->indptr_extend); k.kv_indices_extend = P(cs->indices_extend);
        k.total_pages = cls ? cs->total_pages : 0; k.total_tokens = cs->total_tokens;
    }
    k.N = (int)l->M; k.H = (int)NHEAD;
    k.attn_sink_ptr = P(wref(c)->a); k.out_ptr = P(va(c, B_ATTN_OUT));
    k.stride_q_n = (int)QB_N; k.stride_q_h = (int)HDIM; k.stride_q_scale_n = (int)(QB_N / 32); k.stride_q_scale_h = 16;
    k.stride_o_n = (int)QB_N; k.stride_o_h = (int)HDIM;
    k.stride_unified_kv_page = (int)HDIM; k.stride_unified_kv_scale_page = 16; k.stride_kv_page = (int)HDIM; k.stride_kv_scale_page = 16;
    if (dsv41_launch_kv4(l)) { k.stride_unified_kv_page = (int)PL_KV4_ROW; k.stride_unified_kv_scale_page = (int)PL_KV4_SC; }
    k.softmax_scale = 0.04419417382415922f;   /* 512^-0.5 */
    if (l->kernel == K_ATTN_INV) {
        k.out_ptr = P(va(c, B_WO_A_X));
        AttnInvKargs f = {k, P(rot(c)), P(va(c, L>=40 ? B_DPOS : B_POS)), P(sc(c, B_WO_A_X, QB_N))};
        put(out, &f, sizeof f);
    } else put(out, &k, sizeof k);
    return 0;
}

int dsv41_kargs_built(const Dsv41Bind *b, int kernel) {
    if (dsv41_kernel_is_tdm(kernel)) return dsv41_kernels[kernel].blob != 0;
    switch (kernel) {
    case K_ENGRAM_GATE: case K_ENGRAM_GATHER: return b && b->engram;
    case K_INDEX_KEY: case K_INDEX_IQW: case K_INDEX_H32: case K_SELECT: case K_SELECT1:
        return b && b->index;                 /* bound by dsv41_index_step for this step */
    case K_EMBED: case K_TAP: case K_HEAD16: case K_HEAD: case K_TOP_EXCHANGE: case K_SEED_HEAD:
    case K_ADVANCE: case K_DNORM: case K_DKV: case K_BASE16: case K_BASE:
    case K_MARKOV: case K_CONFIDENCE:
        return b && b->draft;                 /* DSpark / step-level inputs bound */
    case K_GEMM_M1: case K_GEMM_M2: case K_GEMM_M4: case K_GEMM_M6: case K_GEMM_M32: case K_GEMM_K4:
    case K_GEMM_K8: case K_GEMM_K16: case K_GEMM_C8: case K_GEMM_TDM5:
    case K_GEMM_C512_0: case K_GEMM_C512_1: case K_GEMM_C512_2: case K_GEMM_C512_3:
    case K_GEMM_M1024_64: case K_GEMM_M1024_128:
    case K_GEMM_ENG_128: case K_GEMM_ENG_256: case K_GEMM_WOB_128X160:
    case K_GEMM_DPROJ_WK: case K_GEMM_ENG_N224:
    case K_GEMM_V3_K1_C1X1: case K_GEMM_V3_K1_WOA: case K_GEMM_V3_K1_WOB: case K_GEMM_V3_K1_WQB:
    case K_GEMM_V3_SH_DN: case K_GEMM_V3_DPROJ: case K_GEMM_V3_ENG: case K_GEMM_V3_SH_GU:
    case K_GEMM_V5_M64N64: case K_GEMM_V5_M64N128: case K_GEMM_V5_M32N64:
    case K_HC_SEAM: case K_HC_POST: case K_HC_MIX: case K_AR_PUSH: case K_ROUTER: case K_ROUTER_M16:
    case K_DUAL_QKV: case K_Q_ROPE: case K_WQB_IN: case K_INV_ROPE: case K_TO_MXFP8: case K_ATTN: case K_ATTN_INV: case K_SWIGLU: case K_CSA2:
        return 1;
    case K_MOE_GU: return dsv41_kernels[K_MOE_GU].karg_size == sizeof(Dsv41MoeGuArgs);
    case K_MOE_DN: return dsv41_kernels[K_MOE_DN].karg_size == sizeof(Dsv41MoeDnArgs);
    case K_MOE_GU_SH: return dsv41_kernels[K_MOE_GU_SH].karg_size == sizeof(Dsv41MoeGuSharedArgs);
    case K_MOE_DN_SH: return dsv41_kernels[K_MOE_DN_SH].karg_size == sizeof(Dsv41MoeDnSharedArgs);
    case K_MOE_MONO: return dsv41_kernels[K_MOE_MONO].karg_size == sizeof(Dsv41MoeMonoArgs);
    default: return 0;
    }
}

int dsv41_kargs_slice(const Dsv41Plan *p, const Dsv41Arena *a, const Dsv41Bind *b, uint8_t *out, uint64_t cap,
                      uint32_t *off, uint32_t *grid, uint32_t *unbuilt, const char **why,
                      uint32_t first, uint32_t end, uint64_t *cursor) {
    uint64_t o = cursor ? *cursor : 0;
    uint32_t nb = 0;
    if (!why || !p || !a || !b || !out || !off) return -1;
    if (!p->n || p->n > PL_MAX_LAUNCH || !a->max_m || a->max_m > PL_MAX_M_BIG) { *why="bad plan size"; return -1; }
    if (!cursor || first >= end || end > p->n || o > cap || o > 0xffffffffu || (o % KARGS_ALIGN)) {
        *why = "invalid kernarg slice"; return -1;
    }
    if (b->rank < 0 || b->rank > 3 || !a->max_m) { *why = "bad bind or arena"; return -1; }
    if (b->ep_experts) { *why = "expert-parallel weights with the TP4 MoE kernels"; return -1; }
    Dsv41DraftDispatch args, *draft = 0;
    const int last = p->l[p->n-1].kernel;
    const int decode = last==K_CONFIDENCE;
    if (b->draft) {
        if (draft_args(p,a,b,&args,!decode)) { *why="bad draft inputs"; return -1; }
        draft=&args;
    } else if (decode || last==K_DKV) { *why="missing draft inputs"; return -1; }
    for (uint32_t i = first; i < end; ++i) {
        const Dsv41Launch *l = &p->l[i];
        if (l->kernel >= K_COUNT) { *why = "bad kernel id"; return -1; }
        if (l->M > a->max_m) { *why = "launch M above the arena capacity"; return -1; }
        const uint32_t ks = dsv41_launch_karg_size(l), n = al(ks ? ks : 1);
        if (o + n > cap || o + n > 0xFFFFFFFFull) { *why = "kernarg buffer too small"; return -1; }
        uint8_t *dst = out + o;
        zfill(dst, n);
        off[i] = (uint32_t)o;
        uint32_t g = l->grid_wgs;
        o += n;
        if (l->wt >= W_COUNT || l->wl > (decode ? 43 : PL_LAYERS) || l->layer > (decode ? 43 : PL_LAYERS) || l->wl != l->layer) { *why = "bad weight id"; return -1; }
        if (l->wt != W_NONE && !b->w) { *why = "no weight table"; return -1; }
        const B c = {a, b, l, draft};
        if ((l->kernel==K_ATTN || l->kernel==K_ATTN_INV || l->kernel==K_DUAL_QKV || l->kernel==K_WQB_IN || l->kernel==K_Q_ROPE ||
             l->kernel==K_INV_ROPE || l->kernel==K_ROUTER || l->kernel==K_ROUTER_M16)
            && l->layer>=40 && (!decode || l->layer>42 || l->M!=draft->draft_embed.rows)) {
            *why="bad draft stage"; return -1;
        }
        if ((l->kernel==K_ATTN || l->kernel==K_ATTN_INV || l->kernel==K_DUAL_QKV || l->kernel==K_WQB_IN || l->kernel==K_HC_SEAM || l->kernel==K_MOE_GU || l->kernel==K_MOE_DN || l->kernel==K_MOE_GU_SH || l->kernel==K_MOE_DN_SH ||
             l->kernel==K_ROUTER || l->kernel==K_ROUTER_M16) && l->wt==W_NONE) {
            *why="missing stage weight"; return -1;
        }
        if (l->wt==W_ENG_WKV && l->g_ks!=1) { *why="split Engram cannot write bf16"; return -1; }
        if (dsv41_kernel_is_tdm(l->kernel)) {
            const int slot = ws_n32k4_slot(l->wt);
            if (ks != sizeof(GemmKargs)) { *why = "gemm_tdm launch of a disabled kernel"; return -1; }
            if (slot < 0 || !l->g_g || !l->g_n || !l->g_kp || l->g_ks != 1) { *why = "GEMM launch without shape or weights"; return -1; }
            if (l->epi == EPI_PUSH && l->lamport_slot >= PL_LAMPORT_SLOTS) { *why = "push epilogue without a slot"; return -1; }
            if (!b->ws_n32k4 || !b->ws_n32k4[l->wl][slot]) { *why = "gemm_tdm launch without n32k4 weight scales"; return -1; }
            build_gemm(&c, dst);
            if (grid) grid[i] = g;
            continue;
        }
        switch (l->kernel) {
        case K_ENGRAM_GATHER: case K_ENGRAM_GATE:
            if (!b->engram) { ++nb; g=0; break; }
            if (build_engram(&c,dst,ks)) { *why="bad Engram inputs"; return -1; }
            break;
        case K_INDEX_KEY: case K_INDEX_IQW: case K_INDEX_H32: case K_SELECT: case K_SELECT1:
            if (!b->index) { ++nb; g = 0; break; }
            if (build_index(&c,dst,ks)) { *why="bad index launch"; return -1; }
            break;
        case K_EMBED: case K_TAP: case K_HEAD16: case K_HEAD: case K_TOP_EXCHANGE: case K_SEED_HEAD:
        case K_ADVANCE: case K_DNORM: case K_DKV: case K_BASE16: case K_BASE:
        case K_MARKOV: case K_CONFIDENCE:
            if (!draft) { ++nb; g = 0; break; }
            if (build_draft(&c,dst,decode,ks)) { *why="bad draft launch"; return -1; }
            break;
        case K_GEMM_M1: case K_GEMM_M2: case K_GEMM_M4: case K_GEMM_M6: case K_GEMM_M32: case K_GEMM_K4:
        case K_GEMM_K8: case K_GEMM_K16: case K_GEMM_TDM5:
        case K_GEMM_C512_0: case K_GEMM_C512_1: case K_GEMM_C512_2: case K_GEMM_C512_3:
    case K_GEMM_M1024_64: case K_GEMM_M1024_128:
        case K_GEMM_ENG_128: case K_GEMM_ENG_256: case K_GEMM_WOB_128X160:
        case K_GEMM_DPROJ_WK: case K_GEMM_ENG_N224:
        case K_GEMM_V3_K1_C1X1: case K_GEMM_V3_K1_WOA: case K_GEMM_V3_K1_WOB: case K_GEMM_V3_K1_WQB:
        case K_GEMM_V3_SH_DN: case K_GEMM_V3_DPROJ: case K_GEMM_V3_ENG: case K_GEMM_V3_SH_GU:
        case K_GEMM_V5_M64N64: case K_GEMM_V5_M64N128: case K_GEMM_V5_M32N64:
            if (!l->g_g || !l->g_n || !l->g_kp || !l->g_ks || l->wt == W_NONE) { *why = "GEMM launch without shape or weights"; return -1; }
            if (l->kernel == K_GEMM_TDM5 && (l->g_ks != 1 || (l->g_n % 32u) || (l->g_kp % 512u) || l->g_kp < 2048u ||
                                             l->M < PL_GEMM_TDM5_MIN_M || l->M > PL_GEMM_TDM5_MAX_M ||
                                             (l->wt != W_WO_A && l->wt != W_WQKV_A) || l->g_flags || l->cluster)) {
                *why = "gemm_tdm5 unsupported launch geometry"; return -1;
            }
            if (dsv41_kernel_is_c512(l->kernel)) {
                const int s = l->kernel - K_GEMM_C512_0;
                const uint32_t nt = s == 0 ? 64u : 128u;
                const uint32_t cn = s == 2 ? 1u : 2u;
                const uint32_t cl = s == 2 ? 4u : 8u;
                const uint32_t min_m = (s == 0 && l->wt == W_SH_GU) ? PL_GEMM_C512_SH_MID_MIN_M
                                     : (s == 0 && l->wt == W_WO_B)  ? PL_GEMM_C512_WOB_MID_MIN_M
                                     : (l->wt == W_COMP || l->wt == W_DKV) ? PL_GEMM_M1024_MIN_M
                                     : PL_GEMM_C512_MIN_M;
                const uint32_t max_m = (l->wt == W_WQ_B) ? PL_GEMM_C512_WQB_MAX_M : PL_GEMM_C512_MAX_M;
                const uint8_t want_gf = (l->wt == W_COMP) ? (uint8_t)(PL_G_PLANAR | PL_G_SHARED_X) : 0u;
                if (l->g_ks != 1 || l->g_flags != want_gf || l->cluster != cl ||
                    l->M < min_m || l->M > max_m ||
                    (l->g_kp % 256u) || l->g_kp < 1024u || l->g_kp > 5120u ||
                    (l->g_n % (nt * cn)) != 0u) {
                    *why = "gemm_c512 unsupported launch geometry"; return -1;
                }
            }
            if (dsv41_kernel_is_gemm_m1024(l->kernel)) {
                const uint32_t want_n  = l->wt == W_WQ_B ? 8192u : 5120u;
                const uint32_t want_kp = l->wt == W_WQ_B ? 1280u : 640u;
                const uint8_t  want_ep = l->wt == W_WQ_B ? 3u    : 0u;
                if ((l->wt != W_WQ_B && l->wt != W_SH_DN) || l->g_g != 1u || l->g_n != want_n || l->g_kp != want_kp ||
                    l->g_ks != 1 || l->g_flags || l->epi != want_ep || l->lamport_slot != 0xFFFF ||
                    l->M < PL_GEMM_M1024_MIN_M || l->M > PL_GEMM_M1024_MAX_M ||
                    l->cluster != PL_GEMM_M1024_CLUSTER) {
                    *why = "gemm_m1024 unsupported launch geometry"; return -1;
                }
            }
            if (dsv41_kernel_is_engram_bigm(l->kernel)) {
                const uint32_t mt = l->kernel == K_GEMM_ENG_128 ? 128u : 256u;
                const uint32_t cl = 2u * ((l->M + mt - 1u) / mt);
                const uint32_t lo = l->kernel == K_GEMM_ENG_128 ? PL_ENG_BIGM_MIN_M : (PL_ENG_BIGM_SPLIT_M + 1u);
                const uint32_t hi = l->kernel == K_GEMM_ENG_128 ? PL_ENG_BIGM_SPLIT_M : PL_ENG_BIGM_MAX_M;
                if (l->wt != W_ENG_WKV || l->g_g != 1u || l->g_n != PL_ENG_BIGM_N || l->g_kp != PL_ENG_BIGM_KP ||
                    l->g_ks != 1 || l->g_flags || l->epi != 0u || l->M < lo || l->M > hi || l->cluster != cl) {
                    *why = "engram_bigm unsupported launch geometry"; return -1;
                }
            }
            if (l->kernel == K_GEMM_WOB_128X160) {
                if (l->wt != W_WO_B || l->g_g != 1u || l->g_n != DIM || l->g_kp != 2048u ||
                    l->g_ks != 1 || l->g_flags || l->epi != 1u || l->lamport_slot >= PL_LAMPORT_SLOTS ||
                    l->M < PL_WOB_128X160_MIN_M || l->M > PL_WOB_128X160_MAX_M ||
                    l->cluster != PL_WOB_128X160_CLUSTER || l->grid_wgs != PL_WOB_128X160_WGS) {
                    *why = "wob_128x160 unsupported launch geometry"; return -1;
                }
            }
            if (l->kernel == K_GEMM_DPROJ_WK) {
                const uint32_t want_wgs = ((l->M + 255u) / 256u) * PL_WIDEK_DPROJ_N_CLUST * PL_WIDEK_DPROJ_CLUSTER;
                if (l->wt != W_DPROJ || l->g_g != 1u || l->g_n != PL_WIDEK_DPROJ_N || l->g_kp != PL_WIDEK_DPROJ_KP ||
                    l->g_ks != 1 || l->g_flags || l->epi != 0u || l->lamport_slot != 0xFFFF ||
                    l->M < PL_WIDEK_DPROJ_MIN_M || l->M > PL_WIDEK_DPROJ_MAX_M ||
                    l->cluster != PL_WIDEK_DPROJ_CLUSTER || l->grid_wgs != want_wgs) {
                    *why = "dproj_wk unsupported launch geometry"; return -1;
                }
            }
            if (l->kernel == K_GEMM_ENG_N224) {
                const uint32_t cl = 2u * ((l->M + 127u) / 128u);
                if (l->wt != W_ENG_WKV || l->g_g != 1u || l->g_n != PL_ENG_BIGM_N || l->g_kp != PL_ENG_BIGM_KP ||
                    l->g_ks != 1 || l->g_flags || l->epi != 0u || l->lamport_slot != 0xFFFF ||
                    l->M < PL_WIDEK_ENG_MIN_M || l->M > PL_WIDEK_ENG_MAX_M ||
                    l->cluster != cl || l->grid_wgs != PL_WIDEK_ENG_N_CLUST * cl) {
                    *why = "engram_n224 unsupported launch geometry"; return -1;
                }
            }
            if (dsv41_kernel_is_v3_gemm(l->kernel)) {
                const int v5_c3x2_lift = dsv41_c64_v5_enabled() && l->kernel == K_GEMM_V3_K1_WOB && (l->wt == W_WO_A || l->wt == W_COMP);
                const uint32_t want_cl = dsv41_kernel_is_v3_cl6(l->kernel) ? 6u : 0u;
                const uint32_t min_m = v5_c3x2_lift ? (PL_V3_GEMM_MAX_M + 1u)
                                     : l->kernel == K_GEMM_V3_K1_WQB ? PL_V3_WQB_MIN_M : PL_V3_MIN_M;
                const uint32_t max_m = v5_c3x2_lift ? PL_V5_GEMM_MAX_M
                                     : l->kernel == K_GEMM_V3_K1_WQB ? PL_V3_WQB_MAX_M
                                     : (l->kernel == K_GEMM_V3_SH_DN || l->kernel == K_GEMM_V3_SH_GU) ? PL_V3_SH_MAX_M
                                     : (l->kernel == K_GEMM_V3_DPROJ || l->kernel == K_GEMM_V3_ENG)   ? PL_V3_K16_MAX_M
                                     : PL_V3_GEMM_MAX_M;
                uint32_t want_wgs = 0u;
                switch (l->kernel) {
                case K_GEMM_V3_K1_C1X1: want_wgs = l->g_g * ((l->M + 31u) / 32u) * (l->g_n / 64u); break;
                case K_GEMM_V3_K1_WOA:
                case K_GEMM_V3_K1_WOB:  want_wgs = l->g_g * ((l->M + 95u) / 96u) * (l->g_n / 128u) * 6u; break;
                case K_GEMM_V3_K1_WQB:  want_wgs = l->g_g * ((l->M + 191u) / 192u) * (l->g_n / 256u) * 6u; break;
                case K_GEMM_V3_SH_DN:   want_wgs = l->g_g * ((l->M + 63u) / 64u) * (l->g_n / 64u); break;
                case K_GEMM_V3_DPROJ:   want_wgs = l->g_g * ((l->M + 31u) / 32u) * (l->g_n / 128u); break;
                case K_GEMM_V3_ENG:     want_wgs = l->g_g * ((l->M + 63u) / 64u) * (l->g_n / 128u); break;
                case K_GEMM_V3_SH_GU:   want_wgs = l->g_g * ((l->M + 31u) / 32u) * (l->g_n / 64u); break;
                default: break;
                }
                if (l->g_ks != 1 || l->M < min_m || l->M > max_m || l->cluster != want_cl ||
                    l->grid_wgs != want_wgs ||
                    (l->kernel == K_GEMM_V3_K1_WQB && dsv41_c64_v5_enabled()) ||
                    (l->kernel == K_GEMM_V3_ENG) ||
                    (l->kernel == K_GEMM_V3_K1_WOB && !v5_c3x2_lift && (l->epi != 1u || l->lamport_slot >= PL_LAMPORT_SLOTS)) ||
                    (v5_c3x2_lift && l->wt == W_WO_A && l->epi != 2u) ||
                    (v5_c3x2_lift && l->wt == W_COMP && l->epi != 0u) ||
                    (l->kernel == K_GEMM_V3_K1_WOA && l->epi != 2u) ||
                    (l->kernel == K_GEMM_V3_K1_WQB && l->epi != 3u) ||
                    (l->kernel == K_GEMM_V3_SH_GU  && (l->wt != W_SH_GU || l->g_n != 1152u || l->g_kp != 5120u))) {
                    *why = "gemm_v3 unsupported launch geometry"; return -1;
                }
            }
            if (dsv41_kernel_is_v5_gemm(l->kernel)) {
                uint32_t want_wgs = 0u;
                switch (l->kernel) {
                case K_GEMM_V5_M64N64:  want_wgs = l->g_g * ((l->M + 63u) / 64u) * (l->g_n / 64u); break;
                case K_GEMM_V5_M64N128: want_wgs = l->g_g * ((l->M + 63u) / 64u) * (l->g_n / 128u); break;
                case K_GEMM_V5_M32N64:  want_wgs = l->g_g * ((l->M + 31u) / 32u) * (l->g_n / 64u); break;
                default: break;
                }
                const int ok =
                    (l->kernel == K_GEMM_V5_M64N64  && ((l->wt == W_WQ_B && l->M >= PL_V3_MIN_M && l->M <= PL_V3_GEMM_MAX_M && l->epi == 3u) ||
                                                        (l->wt == W_WO_B && l->M > PL_V3_GEMM_MAX_M && l->M <= PL_V5_GEMM_MAX_M && l->epi == 1u && l->lamport_slot < PL_LAMPORT_SLOTS))) ||
                    (l->kernel == K_GEMM_V5_M64N128 && l->wt == W_WQ_B && l->M > PL_V3_GEMM_MAX_M && l->M <= PL_V5_GEMM_MAX_M && l->epi == 3u) ||
                    (l->kernel == K_GEMM_V5_M32N64  && (l->wt == W_WQKV_A || l->wt == W_DKV) && l->M > PL_V3_GEMM_MAX_M && l->M <= PL_V5_GEMM_MAX_M && l->epi == 0u);
                if (!ok || l->g_g != 1u || l->g_ks != 1 || l->cluster != 0u || l->grid_wgs != want_wgs) {
                    *why = "gemm_v5 unsupported launch geometry"; return -1;
                }
            }
            if (l->epi == EPI_PUSH && l->lamport_slot >= PL_LAMPORT_SLOTS) { *why = "push epilogue without a slot"; return -1; }
            if (build_gemm(&c, dst)) { *why = "draft wo_a BF16 launch without its BF16 weight"; return -1; }
            break;
        case K_GEMM_C8:
            if (l->wt == W_NONE || build_gemm_c8(&c, dst)) { *why = "gemm_c8 launch the cluster kernel does not support"; return -1; }
            break;
        case K_HC_SEAM:
            if (l->lamport_slot >= PL_LAMPORT_SLOTS) { *why = "seam without a slot"; return -1; }
            if (build_seam(&c, dst)) { *why = "BF16 seam launch without its BF16 fn"; return -1; }
            break;
        case K_HC_POST:
            if (l->lamport_slot >= PL_LAMPORT_SLOTS) { *why = "hc_post without a slot"; return -1; }
            build_hc_post(&c, dst);
            break;
        case K_HC_MIX:
            if (build_hc_mix(&c, dst)) { *why = "BF16 seam launch without its BF16 fn"; return -1; }
            break;
        case K_AR_PUSH:
            if (l->lamport_slot >= PL_LAMPORT_SLOTS) { *why = "push without a slot"; return -1; }
            build_push(&c, dst);
            break;
        case K_ROUTER: case K_ROUTER_M16: build_router(&c, dst); break;
        case K_DUAL_QKV: build_dual_qkv(&c, dst); break;
        case K_WQB_IN:
            if (l->wt2 != W_QKV_NORMS || l->M > PL_WQB_IN_MAX_M) { *why = "wqb_in without its norms or M above 16"; return -1; }
            build_wqb_in(&c, dst);
            break;
        case K_Q_ROPE: build_q_rope(&c, dst); break;
        case K_INV_ROPE: build_inv_rope(&c, dst); break;
        case K_TO_MXFP8: build_to_mxfp8(&c, dst); break;
        case K_ATTN: case K_ATTN_INV:
            if (build_attn(&c, dst)) { *why = "bad attn launch"; return -1; }
            break;
        case K_SWIGLU: build_swiglu(&c, dst); break;
        case K_CSA2:
            {
                const Dsv41Csa2Step *st = &b->csa2[dsv41_layer_ratio(l->layer) == 2 ? 0 : 1];
                if (!dsv41_layer_owner(l->layer) || l->wt!=W_COMP || st->n_emit>l->M || st->n_tails>l->M-st->n_emit) { *why = "CSA2 tables longer than the step"; return -1; }
                if (dsv41_layer_ratio(l->layer) == 1 && st->n_tails) { *why = "ratio-1 CSA2 with tails"; return -1; }
            }
            build_csa2(&c, dst, &g);
            break;
        case K_MOE_GU:
            if (ks != sizeof(Dsv41MoeGuArgs)) { ++nb; g = 0; break; }
            build_moe_gu(&c, dst);
            break;
        case K_MOE_DN:   /* the 176 B v3 layout: built once the planner table carries the v3 blob */
            if (ks != sizeof(Dsv41MoeDnArgs)) { ++nb; g = 0; break; }
            if (l->epi == 3 && l->lamport_slot >= PL_LAMPORT_SLOTS) { *why = "MoE push without a slot"; return -1; }
            build_moe_dn(&c, dst);
            break;
        case K_MOE_GU_SH:
            if (ks != sizeof(Dsv41MoeGuSharedArgs)) { ++nb; g = 0; break; }
            if (l->wt2 != W_SH8_GU) { *why = "shared MoE GU without its FP8 weights"; return -1; }
            build_moe_gu_sh(&c, dst);
            break;
        case K_MOE_DN_SH:
            if (dsv41_launch_moe_dn_sh_m384(l)) {
                if (ks != sizeof(Dsv41MoeDnSharedBArgs)) { ++nb; g = 0; break; }
                if (l->epi != 0) { *why = "moe_dn_sh_m384 unexpected epilogue"; return -1; }
                if (l->wt2 != W_SH8_DN) { *why = "moe_dn_sh_m384 without its FP8 weights"; return -1; }
            } else {
                if (ks != sizeof(Dsv41MoeDnSharedArgs)) { ++nb; g = 0; break; }
                if (l->epi == 3 && l->lamport_slot >= PL_LAMPORT_SLOTS) { *why = "shared MoE DN without its push slot"; return -1; }
                if (l->wt2 != W_SH8_DN) { *why = "shared MoE DN without its FP8 weights"; return -1; }
            }
            build_moe_dn_sh(&c, dst);
            break;
        case K_MOE_MONO:
            if (ks != sizeof(Dsv41MoeMonoArgs)) { ++nb; g = 0; break; }
            if (l->lamport_slot >= PL_LAMPORT_SLOTS) { *why = "moe_mono without its push slot"; return -1; }
            if (l->wt != W_ROUTER || !dsv41_moe_mono_runs(l->M, l->layer, p->flags)) { *why = "moe_mono launch the kernel was not checked for"; return -1; }
            if (build_moe_mono(&c, dst)) { *why = "moe_mono without its weights, sync block or scratch"; return -1; }
            break;
        default: ++nb; g = 0; break;   /* builder not written yet: zero block, grid 0 (never launched) */
        }
        if (grid) grid[i] = g;
    }
    *cursor = o;
    if (unbuilt) *unbuilt = nb;
    return 0;
}

int dsv41_kargs_build(const Dsv41Plan *p, const Dsv41Arena *a, const Dsv41Bind *b, uint8_t *out, uint64_t cap,
                      uint32_t *off, uint32_t *grid, uint32_t *unbuilt, const char **why) {
    uint64_t cursor = 0;
    return dsv41_kargs_slice(p, a, b, out, cap, off, grid, unbuilt, why, 0, p ? p->n : 0, &cursor);
}
