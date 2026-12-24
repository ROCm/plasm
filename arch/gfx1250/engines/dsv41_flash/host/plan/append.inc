// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

/* Append immediately after the target top exchange. Reuse the target's
 * temporaries with an arena sized for max(target rows, 5*batch). Allocate
 * the SWA pools for layers 40-42, the top inboxes and the input metadata
 * separately. During seed-only prefill supply D_DEST from the host and
 * omit the advance, noise, attention and draft-head dispatches.
 *
 * All phase numbers below are ordinals, never model layer indexes.
 * Top-exchange parity follows the dispatch count across step boundaries.
 * The ar_push slot follows p->n_allreduce for the whole plan. */
int dsv41_append_draft(Dsv41Plan *p,uint32_t M,uint32_t batch,int seed_only) {
    return dsv41_append_draft_rows(p,M,batch,seed_only?0:M);
}
/* first launch of layer L with this kernel, or with these weights if kernel is 0; -1: none */
static int par_find(const Dsv41Plan *p,int L,int kernel,int wt) {
    for (uint32_t i=0;i<p->n;i++)
        if (p->l[i].layer==L && (kernel ? p->l[i].kernel==kernel : p->l[i].wt==wt)) return (int)i;
    return -1;
}
/* move launch `from` up to the place behind launch `to` */
static int par_move(Dsv41Plan *p,int from,int to) {
    if (from<0 || to<0 || from<=to) return -1;
    const Dsv41Launch l=p->l[from];
    for (int i=from;i>to+1;i--) p->l[i]=p->l[i-1];
    p->l[to+1]=l;
    return 0;
}
static int par_attn(const Dsv41Plan *p,int L) {
    const int i=par_find(p,L,K_ATTN_INV,0);
    return i>=0 ? i : par_find(p,L,K_ATTN,0);
}
static int par_reorder(Dsv41Plan *p) {
    int bad=0;
    if (g_par & PL_PAR_INDEX) for (int L=0;L<PL_LAYERS;L++) {
        if (!dsv41_layer_owner(L)) continue;
        const int a=par_find(p,L,0,W_WQKV_A), wq=par_find(p,L,K_WQB_IN,0);
        if (a<0 || p->l[a+1].wt!=W_COMP || p->l[a+2].kernel!=K_CSA2 || p->l[a+3].kernel!=K_INDEX_KEY ||
            p->l[a+4].kernel!=(wq>=0?K_WQB_IN:K_DUAL_QKV)) return -1;
        /* plain:   wqkv_a comp | wqb_in csa2 | key iqw    or  wqkv_a comp | dual_qkv csa2 | wq_b key iqw
         * cluster: nothing runs beside a cluster launch, so everything behind it moves one place */
        const int clu=p->l[a].cluster>1;
        bad|=par_move(p,a+4,clu?a:a+1);              /* wqb_in / dual_qkv before comp / csa2 */
        if (wq<0) bad|=par_move(p,a+5,clu?a+2:a+3);  /* wq_b before csa2 / key */
    }
    if (g_par & PL_PAR_ENGRAM) for (int L=1;L<PL_LAYERS;L++) {
        if (!dsv41_layer_engram(L)) continue;
        int at=par_find(p,L-1,K_WQB_IN,0);
        if (at<0) at=par_find(p,L-1,K_DUAL_QKV,0);
        bad|=par_move(p,par_find(p,L,K_ENGRAM_GATHER,0),at);
        bad|=par_move(p,par_find(p,L,0,W_ENG_WKV),par_attn(p,L-1));
    }
    if (g_par & PL_PAR_DRAFT) {
        const int x=par_find(p,PL_LAYERS,K_TOP_EXCHANGE,0);
        if (x<1 || p->l[x-1].wr[0]!=B_LOGIT_TOP) return -1;
        bad|=par_move(p,par_find(p,40,0,W_DKV),x);
        bad|=par_move(p,par_find(p,40,K_DNORM,0),x-1);
        bad|=par_move(p,par_find(p,40,0,W_DPROJ),par_attn(p,39));
    }
    return bad;
}
int dsv41_append_draft_rows(Dsv41Plan *p,uint32_t M,uint32_t batch,uint32_t v) {
    const int seed_only = !v;
    if (!p || !p->n || !M || M>PL_MAX_M_BIG || (M>PL_MAX_M && (v ? M>DSV41_DRAFT_VERIFY_M : !(p->flags & PL_MID_PREFILL))) ||
        !batch || batch>M || batch>DSV41_DRAFT_MAX ||
        (v && (batch>v || v>M || v>6*batch || (v<M && batch==DSV41_DRAFT_MAX))) || p->n>=PL_MAX_LAUNCH ||
        (!seed_only && p->l[p->n-1].epi) ||
        p->l[p->n-1].kernel!=K_TOP_EXCHANGE || p->l[p->n-1].M!=M ||
        p->l[p->n-1].n_wr!=3 || p->l[p->n-1].wr[0]!=B_TOP_IDS) return -1;
    if (p->flags & PL_MID_PREFILL) {
        /* The layer-39 tap and DUAL_QKV (or WQB_IN) complete the final persistent
         * writes. Remove its attention output and FFN, final collapse,
         * head and exchange. The two skipped pushes have no live readers. */
        if (!seed_only || p->n_allreduce<2) return -1;
        uint32_t keep=p->n, pushes=0;
        while (keep && !(p->l[keep-1].layer==39 && (p->l[keep-1].kernel==K_DUAL_QKV || p->l[keep-1].kernel==K_WQB_IN))) {
            --keep;
            pushes+=is_pusher(&p->l[keep]);
        }
        if (!keep || pushes!=2 || p->l[keep-1].M!=M) return -1;
        p->n=keep;
        p->n_allreduce-=pushes;
    }
    Ctx c={p,M,0,40,0};
    if (p->flags & PL_FUSE_ZERO)
        p->zero_at_init[B_DPROJ]=p->zero_at_init[B_DKV]=1;
    if (!seed_only) {
        c.M=v;
        emit(&c,K_ADVANCE,batch,RD(B_DRUN,B_TOKENS,B_TOP_IDS,B_ATTN_IDX),
             WR(B_DKEEP,B_DNEXT,B_DDEST,B_DPOS,B_DMAP));
        c.M=M;
    }
    // Context uses M target rows, including provisional rows. dsv41_draft_kv
    // suppresses rejected writes, including when zero_after is set.
    gemm(&c,W_DPROJ,1,DIM,3*DIM,B_TAP_X,B_DPROJ);
    consume_zero(&c,emit(&c,K_DNORM,M,RD(B_DPROJ),WR(B_DX)));
    gemm(&c,W_DKV,1,3*HDIM,DIM,B_DX,B_DKV);
    consume_zero(&c,emit(&c,K_DKV,3*M,RD(B_DKV,B_DROPE,B_DDEST),WR(B_DMAIN)));
    if (seed_only || c.err) return c.err;

    // Draft embed sets rank_mode=rank|4. Direct row IDs are [0,5*B).
    c.M=5*batch;
    Stream st={B_S0,B_COEF0};
    emit(&c,K_EMBED,c.M,RD(B_DNEXT),WR(B_PARTIAL));
    int slot=push(&c,B_PARTIAL,0);
    for (int L=40; L<43 && !c.err; ++L) {
        c.layer=(uint16_t)L; c.sub=0;
        seam(&c,&st,slot,L==40,0);
        attention(&c,L);
        slot=p->flags & PL_FUSE_EPI ? push_epi(&c) : push(&c,B_PARTIAL,0);
        c.sub=1; seam(&c,&st,slot,0,0);
        const int ms=moe(&c);
        slot=ms>=0?ms:push(&c,B_MOE_OUT,B_SH_OUT);
    }
    c.layer=43;
    seam(&c,&st,slot,0,1);
    const int h64=g_head64 && c.M<=16,h96=g_head96 && c.M>16 && c.M<=80;
    if (g_par && M<=16 && (p->flags & PL_FUSE_EPI) && !c.err && par_reorder(p)) return -4;
    const int hw=!h96 && dsv41_head_wide_runs(c.M,1);
    emit(&c,hw?K_BASE_WIDE:h96?(c.M<=48?K_BASE96M:K_BASE96):h64?K_BASE64:c.M<=16?K_BASE16:K_BASE,
         hw?dsv41_head_wide_groups(c.M):h96?PL_HEAD96_WGS:h64?PL_HEAD64_WGS:2020*cdiv(c.M,c.M<=16?16:48),
         RD(B_XN),WR(B_DLOGITS));

    // Round j consumes prior IDs and mutates only column j of the base
    // logits. Exchange writes column j+1 of next. No second local max
    // buffer is needed because the preceding exchange cleared LOGIT_TOP.
    c.M=batch;
    if (g_draft_loop && batch<=16) {   /* the same rounds in one launch; the base logits stay as they are */
        Dsv41Launch *l=emit(&c,K_DRAFT_LOOP,PL_DLOOP_WGS,RD(B_DLOGITS,B_DNEXT,B_XB),WR(B_DLOOP,B_DNEXT,B_DCONF,B_DERR));
        if (l) l->acc=l->epi_zero=1;   /* the sync block is ready for the next launch at the end */
        return c.err;
    }
    for (uint16_t j=0;j<5;j++) {
        Dsv41Launch *l=emit(&c,K_MARKOV,253*cdiv(batch,16),RD(B_DLOGITS,B_DNEXT),WR(B_LOGIT_TOP));   /* 253 per 16-request block */
        if (l) {l->acc=1;l->round=j;}
        l=emit(&c,K_TOP_EXCHANGE,1,RD(B_LOGIT_TOP),WR(B_DNEXT,B_DTBOX,B_DERR));
        if (l) {l->zrd=1;l->round=j+1;}
    }
    emit(&c,K_CONFIDENCE,5*batch,RD(B_XB,B_DNEXT),WR(B_DCONF));
    return c.err;
}
