// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
static const unsigned index_layers[8]={2,8,14,20,24,28,32,36};

static int index_number(unsigned layer) {
    for (int j=0;j<8;j++) if (index_layers[j]==layer) return j;
    return -1;
}
static int index_phase(int j) { return j<3 ? 0 : j==3 ? 1 : 2; }

static unsigned index_groups(const Dsv41IndexBound *v,int j,unsigned k,unsigned r) {
    const Dsv41IndexPlan *p=&v->plans[index_phase(j)];
    switch(k) {
    case K_INDEX_KEY: return v->proj[j].key_groups;
    case K_INDEX_IQW: return v->proj[j].query_groups;
    case K_INDEX_H32: return p->score_groups;
    case K_SELECT: return r<3 ? p->select_groups[r] : 0;
    case K_SELECT1:
        if (!v->one_groups[index_phase(j)]) return 0;
        if (r == (v->one_q22[index_phase(j)] ? 2u : 0u)) return v->one_groups[index_phase(j)];
        return (r == 1u && dsv41_c64_v4_enabled()) ? p->select_count[2] : 0;
    default: return 0;
    }
}

static int build_index(const B *c,uint8_t *dst,unsigned ks) {
    const Dsv41Launch *l=c->l;
    const Dsv41IndexBound *v=c->b->index;
    int j=index_number(l->layer);
    const unsigned want_m=(j<3 || l->kernel==K_INDEX_KEY) ? v->rows : v->rows_lo;
    if (!v || j<0 || !l->grid_wgs || l->M!=want_m || v->max_m!=c->a->max_m ||
        v->rank!=(unsigned)c->b->rank || v->arena_base!=c->b->arena_va[v->rank]) return -1;
    if (l->kernel==K_INDEX_H32 && dsv41_launch_scorer_mqa(l)) {
        Dsv41MqaIndexerArgs mqa;
        const unsigned mg=dsv41_mqa_indexer_args(&v->score[j],v->plans[index_phase(j)].score_count,&mqa);
        if (!mg || mg!=l->grid_wgs || ks!=sizeof(mqa)) return -1;
        put(dst,&mqa,sizeof(mqa));
        return 0;
    }
    const unsigned want_g=(l->kernel==K_INDEX_H32 && (dsv41_launch_h32_v3(l) || dsv41_launch_h32_v4(l)))
        ? (v->plans[index_phase(j)].score_groups >> 2)
        : index_groups(v,j,l->kernel,l->round);
    if (want_g!=l->grid_wgs) return -1;
#define IPACK(x) do { if (ks!=sizeof(x)) return -1; put(dst,&(x),sizeof(x)); return 0; } while(0)
    switch(l->kernel) {
    case K_INDEX_KEY: IPACK(v->proj[j].key_arg);
    case K_INDEX_IQW: IPACK(v->proj[j].query_arg);
    case K_INDEX_H32: IPACK(v->score[j]);
    case K_SELECT: IPACK(v->plans[index_phase(j)].select[l->round]);
    case K_SELECT1: IPACK(v->one_arg[index_phase(j)]);
    default: return -1;
    }
#undef IPACK
}

static int index_expand(const Dsv41Plan *src,Dsv41Plan *dst,const Dsv41IndexBound *v) {
    dst->flags=src->flags;
    dst->n_allreduce=src->n_allreduce;
    dst->n=0;
    for (int k=0;k<B_COUNT;k++) dst->zero_at_init[k]=src->zero_at_init[k];
    unsigned seen[8]={0};
    for (unsigned i=0;i<src->n;i++) {
        const Dsv41Launch *l=src->l+i;
        unsigned k=l->kernel;
        if (k!=K_INDEX_KEY && k!=K_INDEX_IQW && k!=K_INDEX_H32 && k!=K_SELECT) {
            if (dst->n>=PL_MAX_LAUNCH) return -1;
            Dsv41Launch *a=dst->l+dst->n++;
            *a=*l;
            /* First token, ratio 2: prefix_ptr is all zeros and the mapped
             * list has no producer or reader in this phase. */
            if ((k==K_ATTN || k==K_ATTN_INV) && dsv41_layer_ratio(l->layer)==2 && !v->plans[0].size.prefix) {
                unsigned n=0;
                for (int j=0;j<l->n_rd;j++) if (l->rd[j]!=B_TOPK) a->rd[n++]=l->rd[j];
                a->n_rd=(uint16_t)n;
            }
            continue;
        }
        int j=index_number(l->layer);
        const unsigned want_m=(j<3 || k==K_INDEX_KEY) ? v->rows : v->rows_lo;
        if (j<0 || l->M!=want_m || l->grid_wgs || l->round) return -1;
        unsigned stage=k==K_INDEX_KEY ? 1 : k==K_INDEX_IQW ? 2 : k==K_INDEX_H32 ? 4 : 8;
        if (seen[j]!=(stage-1u-(j>=4))) return -1;
        seen[j]|=stage;
        const int phase=index_phase(j);
        const Dsv41IndexPlan *p=&v->plans[phase];
        if (k==K_SELECT && v->one_groups[phase]) {   /* select1 (1 launch) or v4 lock-free select2 (2 launches) */
            if (dsv41_c64_v4_enabled()) {
                if (dst->n + 2u > PL_MAX_LAUNCH) return -1;
                Dsv41Launch *f1 = dst->l + dst->n++;
                *f1 = *l; f1->kernel = K_SELECT1; f1->round = v->one_q22[phase] ? 2u : 0u; f1->grid_wgs = v->one_groups[phase];
                f1->block = PL_SEL1_BLOCK; f1->lds = dsv41_select_w3_enabled() ? PL_W3_SEL2_FILTER_LDS : PL_V4_SEL2_FILTER_LDS;
                f1->acc = 1; f1->epi_zero = 0; f1->zrd = 0; f1->n_rd = 0; f1->n_wr = 0;
                f1->rd[f1->n_rd++] = B_IDX_SCORE;
                f1->wr[f1->n_wr++] = B_SEL_SYNC; f1->wr[f1->n_wr++] = B_SEL_PAIRS;
                Dsv41Launch *f2 = dst->l + dst->n++;
                *f2 = *l; f2->kernel = K_SELECT1; f2->round = 1; f2->grid_wgs = p->select_count[2];
                f2->block = PL_SEL1_BLOCK; f2->lds = dsv41_select_w3_enabled() ? PL_W3_SEL2_ROOT_LDS : PL_V4_SEL2_ROOT_LDS;
                f2->acc = 0; f2->epi_zero = 0; f2->zrd = 1u; f2->n_rd = 0; f2->n_wr = 0;
                f2->rd[f2->n_rd++] = B_SEL_SYNC; f2->rd[f2->n_rd++] = B_SEL_PAIRS; f2->rd[f2->n_rd++] = B_IDX_SCORE;
                if (phase == 2) f2->rd[f2->n_rd++] = B_IDX_CAND;
                f2->wr[f2->n_wr++] = B_TOPK;
                if (phase == 1) f2->wr[f2->n_wr++] = B_IDX_CAND;
                continue;
            }
            if (dst->n>=PL_MAX_LAUNCH) return -1;
            Dsv41Launch *a=dst->l+dst->n++;
            *a=*l; a->kernel=K_SELECT1; a->grid_wgs=v->one_groups[phase];
            a->block=dsv41_kernels[K_SELECT1].block; a->lds=dsv41_kernels[K_SELECT1].lds;
            a->acc=1; a->epi_zero=1; a->n_rd=0; a->n_wr=0;
            a->rd[a->n_rd++]=B_IDX_SCORE;
            if (phase==2) a->rd[a->n_rd++]=B_IDX_CAND;
            a->wr[a->n_wr++]=B_SEL_SYNC; a->wr[a->n_wr++]=B_SEL_PAIRS; a->wr[a->n_wr++]=B_TOPK;
            if (phase==1) a->wr[a->n_wr++]=B_IDX_CAND;
            continue;
        }
        for (unsigned r=0;r<(k==K_SELECT?3u:1u);r++) {
            unsigned grid=index_groups(v,j,k,r);
            if (!grid) continue;
            if (dst->n>=PL_MAX_LAUNCH) return -1;
            Dsv41Launch *a=dst->l+dst->n++;
            *a=*l; a->round=(uint16_t)r; a->grid_wgs=grid;
            if (k==K_INDEX_KEY) a->wt=W_INDEX_K;
            if (k==K_INDEX_IQW) {
                a->wt=W_INDEX_Q;
                if (dsv41_c64_v3_enabled() && v->proj[j].queries[0].query.rows > 16u) {
                    a->block = PL_V3_IQW_BLOCK;
                    a->lds   = PL_V3_IQW_LDS;
                }
            }
            if (k==K_INDEX_H32) {
                if (phase < 2 && dsv41_scorer_mqa_enabled()) {
                    Dsv41MqaIndexerArgs mqa;
                    const uint32_t mg = dsv41_mqa_indexer_args(&v->score[j], p->score_count, &mqa);
                    if (mg) {
                        a->block    = PL_SCORER_MQA_BLOCK;
                        a->lds      = PL_SCORER_MQA_LDS;
                        a->grid_wgs = mg;
                        a->epi      = 2u;
                    }
                } else if (phase==2 && dsv41_c64_v4_enabled() && p->score.tile_shift >= 2u && (grid & 3u) == 0u) {
                    a->block    = PL_V4_H32_P2_BLOCK;
                    a->grid_wgs = grid >> 2;
                    a->epi      = 1u;
                } else if (dsv41_c64_v3_enabled() && p->score.tile_shift >= 2u && (grid & 3u) == 0u) {
                    a->block    = PL_V3_H32_BLOCK;
                    a->grid_wgs = grid >> 2;
                }
                if (phase==2 && p->size.candidates) {
                    if (a->n_rd>=PL_MAX_RW) return -1;
                    a->rd[a->n_rd++]=B_IDX_CAND;
                }
            }
            if (k==K_SELECT) {
                /* Each level has distinct subranges of B_IDX_SCORE. */
                a->n_rd=0; a->n_wr=0;
                if (p->size.scored) a->rd[a->n_rd++]=B_IDX_SCORE;
                if (r && p->select_groups[r-1]) a->rd[a->n_rd++]=r==1?B_IDX_MERGE0:B_IDX_MERGE1;
                if (phase==2 && p->size.candidates) a->rd[a->n_rd++]=B_IDX_CAND;
                a->wr[a->n_wr++]=r==0?B_IDX_MERGE0:r==1?B_IDX_MERGE1:B_TOPK;
                if (phase==1 && r==2 && p->size.candidates) a->wr[a->n_wr++]=B_IDX_CAND;
            }
        }
    }
    const int cut=(src->flags & PL_EARLY_END)!=0;   /* layer 20: only its index key; no later index layer */
    for (int j=0;j<8;j++) if (seen[j]!=(cut && j>=3 ? (j==3?1u:0u) : j<4?15u:14u)) return -1;
    return 0;
}

_Static_assert(PL_SEL1_SYNC_TASK==DSV41_SELECT1_SYNC*8 && PL_SEL1_PAIR_TASK==DSV41_SELECT1_PAIRS*8 &&
               PL_SEL1_W3_MAX_M==DSV41_SELECT1_CAP_ROWS && PL_SEL1_W3_MAX_M==PL_MAX_M_BIG, "select1 buffers");
_Static_assert(DSV41_BATCH_ROWS>=PL_MAX_M_BIG, "index plan rows below the big step");
int dsv41_index_expand_checked_template(const Dsv41Plan *src,Dsv41Plan *dst,const Dsv41Arena *a,
                     Dsv41Bind *b,const Dsv41IndexSetup *in,Dsv41IndexBound *out) {
    if (!src || !dst || src==dst || !a || !b || !in || !out ||
        ((uintptr_t)out&63) || !b->w || b->rank<0 || b->rank>=4 ||
        !b->arena_va[b->rank] || !src->n || src->n>PL_MAX_LAUNCH ||
        !in->pages || in->pages>INT32_MAX/16 || !in->rot || !in->rot_rows ||
        !a->max_m || a->max_m>PL_MAX_M_BIG) return -1;
    if (dsv41_scorer_mqa_enabled() && in->pages>DSV41_MQA_INDEXER_MAX_PAGES) return -1;
    const int split=(src->flags & PL_EARLY_END_MIXED)!=0;
    const unsigned q_count=split ? in->keep_count : in->count;
    if (split ? (!q_count || q_count>=in->count) : (in->keep_count && in->keep_count!=in->count)) return -1;
    unsigned m_lo=src->l[0].M;
    if (split) {
        m_lo=0;
        for (unsigned i=0;i<src->n;i++) {
            const Dsv41Launch *l=src->l+i;
            if (l->layer==20 && l->kernel==K_INDEX_IQW) { m_lo=l->M; break; }
        }
        if (!m_lo || m_lo>=src->l[0].M) return -1;
    }
    Dsv41IndexSize sizes[3];
    unsigned tiles=0;
    for (int f=0;f<3;f++) {
        const unsigned fc=f==0 ? in->count : q_count;
        const unsigned want_r=f==0 ? src->l[0].M : m_lo;
        if (dsv41_index_size(in->runs,fc,(unsigned)f,&sizes[f])) return -1;
        const Dsv41IndexSize *z=sizes+f;
        if (z->words>in->words || z->candidates>in->candidate_count ||
            z->rows!=want_r || z->rows>a->max_m || z->prefix*4ull>a->size[B_TOPK]) return -1;
        tiles+=z->tiles;
    }
    if (tiles>in->tile_count || (tiles && !in->tiles)) return -1;
    if (sizes[1].candidates!=sizes[2].candidates || sizes[1].prefix!=sizes[2].prefix) return -1;
    out->rows=sizes[0].rows; out->rows_lo=m_lo; out->rank=(unsigned)b->rank; out->max_m=a->max_m;
    out->arena_base=b->arena_va[b->rank];
    unsigned row=0;
    for (unsigned i=0;i<in->count;i++) {
        const Dsv41IndexRun *r=in->runs+i;
        if (r->first_position+r->rows>in->rot_rows) return -1;
        for (unsigned t=0;t<r->rows;t++,row++)
            __builtin_memcpy((uint8_t *)out->q_rot[row],in->rot+64*(r->first_position+t),64*sizeof(float));
    }
    B c={a,b,src->l,0};
    Dsv41IndexBuffers buf;
    zfill((uint8_t *)&buf,sizeof buf);
    buf.pages=in->pages;
    buf.q=P(va(&c,B_IDX_Q)); buf.qs=P(sc(&c,B_IDX_Q,2048)); buf.weights=P(va(&c,B_IDX_W));
    buf.prefix=P(va(&c,B_TOPK)); buf.candidates=in->candidates;
    buf.scratch=P(va(&c,B_IDX_SCORE));
    buf.tile_base=in->tiles; buf.tile_total=in->cache_tiles?in->tile_count+in->cache_tiles:0;
    unsigned used=0;
    for (int f=0;f<3;f++) {
        const unsigned fc=f==0 ? in->count : q_count;
        Dsv41IndexPlan *p=&out->plans[f];
        buf.capacity=sizes[f];
        buf.tiles=buf.capacity.tiles?in->tiles+used:0;
        used+=buf.capacity.tiles;
        buf.key=P(in->index_k[f?3:0]); buf.ks=P(in->index_ks[f?3:0]);
        if (dsv41_index_plan(in->runs,fc,(unsigned)f,&buf,p)) return -1;
        if (f==1 && split) {
            /* Stage B: L20 keys (K_CSA2 + K_INDEX_KEY) still cover all in->count runs (M_hi rows),
             * while L20 queries/scores/selects/candidates cover only the first q_count runs (M_lo rows). */
            unsigned app=p->size.appends;
            for (unsigned i=q_count;i<in->count;i++) {
                const Dsv41IndexRun *r=in->runs+i;
                const unsigned first=r->first_position, end=first+r->rows;
                if (!r->pids || !r->rows || end>in->rot_rows || r->n_pages<(end+15u)/16u) return -1;
                for (unsigned pg=0;pg<(end+15u)/16u;pg++) if (r->pids[pg]>=in->pages) return -1;
                for (unsigned key=first;key<end;key++) {
                    if (app>=DSV41_BATCH_ROWS) return -1;
                    p->origin[app]=key;
                    p->dest[app++]=r->pids[key>>4]*16u+(key&15u);
                }
            }
            if (app!=out->rows) return -1;
            p->size.appends=app;
        }
        if (f<2) for (unsigned i=0;i<p->size.appends;i++)
            __builtin_memcpy((uint8_t *)out->key_rot[f][i],in->rot+64*p->origin[i],64*sizeof(float));
    }
    for (int f=0;f<3;f++) {
        const Dsv41IndexPlan *p=&out->plans[f];
        out->one_groups[f]=0;
        out->one_q22[f]=0;
        zfill((uint8_t *)&out->one_arg[f],sizeof out->one_arg[f]);
        /* short contexts have no block candidates: they keep the rounds, except with DSV41_SELECT_MIXED=1,
         * where layers 2, 8, 14 keep them in place of layers 20..36 */
        const uint32_t max_r=a->max_m<dsv41_select1_max()?a->max_m:dsv41_select1_max();
        if (dsv41_select1_enabled() && a->size[B_SEL_SYNC] && (dsv41_select_mixed() ? f || out->plans[1].size.candidates : !f || p->size.candidates)) {
            if (dsv41_select_w3_full_enabled() && dsv41_select_mixed()) {
                int q22 = 0;
                out->one_groups[f] = dsv41_select2_plan_full(p, max_r, P(va(&c, B_SEL_SYNC)), P(va(&c, B_SEL_PAIRS)),
                                                             out->one[f], out->one[f], &out->one_arg[f], &q22);
                out->one_q22[f] = (uint8_t)(q22 != 0);
            } else {
                out->one_groups[f]=dsv41_c64_v4_enabled()
                    ? dsv41_select2_plan_mixed(p,max_r,P(va(&c,B_SEL_SYNC)),P(va(&c,B_SEL_PAIRS)),out->one[f],out->one[f],&out->one_arg[f],dsv41_select_mixed()!=0)
                    : dsv41_select1_plan_wide(p,max_r,P(va(&c,B_SEL_SYNC)),P(va(&c,B_SEL_PAIRS)),out->one[f],out->one[f],&out->one_arg[f]);
            }
        }
    }
    for (int j=0;j<8;j++) {
        int f=index_phase(j),owner=j<3?j:3;
        const Dsv41IndexPlan *p=&out->plans[f];
        buf.key=P(in->index_k[owner]); buf.ks=P(in->index_ks[owner]);
        const Dsv41WRef *w=b->w[index_layers[j]];
        const Dsv41IndexInputs args={
            P(va(&c,B_QR_X)),P(sc(&c,B_QR_X,1280)),P(w[W_INDEX_Q].a),P(w[W_INDEX_Q].b),out->q_rot[0],
            P(va(&c,B_XN)),P(w[W_INDEX_Q].c),P(va(&c,B_LATENT)),P(w[W_INDEX_K].a),P(w[W_INDEX_K].b),
            f<2?out->key_rot[f][0]:0
        };
        if (dsv41_index_bind(&args,&buf,p,&out->proj[j])) return -1;
        if (dsv41_c64_v3_enabled() && p->size.rows > PL_MAX_M && out->proj[j].query_groups >= 160u) {
            const uint32_t qn = out->proj[j].query_groups / 160u;
            const uint32_t act = (qn - 1u) * 16u + out->proj[j].queries[qn - 1u].query.rows;
            if (act > PL_MAX_M) {
                out->proj[j].queries[0].query.rows = act;
                out->proj[j].query_groups = 384u + 2u * ((act + 15u) / 16u);
            }
        }
        out->score[j]=p->score;
        if (f==2 && dsv41_c64_v4_enabled() && p->score.tile_shift >= 2u && (p->score_groups & 3u) == 0u) {
            out->score[j].tile_shift = p->score.tile_shift - 2u;
            out->score[j].tile_mask  = (1u << out->score[j].tile_shift) - 1u;
        }
        if (j==1 || j==2) {
            Dsv41ScoreRecord *r=out->other[j-1];
            out->score[j].records=(uintptr_t)r;
            for (unsigned t=0;t<p->score_count;t++) {
                r[t]=p->scores[t];
                r[t].key=(uintptr_t)buf.key; r[t].key_scale=(uintptr_t)buf.ks;
            }
        }
    }
    if (dsv41_compression_plan(in->runs,in->count,&out->plans[0],in->states,in->slots,&out->compression[0]) ||
        dsv41_compression_plan(in->runs,in->count,&out->plans[1],0,0,&out->compression[1])) return -1;
    unsigned prior=0, v=0, n=0;
    if (src->l[src->n-1].kernel==K_CONFIDENCE) {
        v=src->l[src->n-1].M;
        if (!v || v>in->count) return -1;
        for (unsigned j=0;j<v;j++) {
            if (in->runs[j].rows>6) return -1;
            n+=in->runs[j].rows;
        }
        unsigned k=src->n;
        while(k && src->l[k-1].kernel!=K_ADVANCE) k--;
        if (!k || src->l[k-1].M!=n || src->l[k-1].grid_wgs!=v) return -1;
    }
    for (unsigned j=0;j<in->count;j++) {
        prior |= in->runs[j].first_position&1;
        if (v && in->states[j].verify!=(j<v)) return -1;
    }
    for (int j=0;j<3;j++) {
        const Dsv41Pool *pl=&b->pool[index_layers[j]];
        if ((prior || out->compression[0].n_tails) &&
            (!pl->prev_v || !pl->prev_g || pl->prev_v==pl->prev_g ||
             ((pl->prev_v|pl->prev_g)&15))) return -1;
    }
    if (index_expand(src,dst,out)) return -1;
    for (int f=0;f<2;f++) {
        const Dsv41CompressionPlan *t=&out->compression[f];
        b->csa2[f]=(Dsv41Csa2Step){t->n_emit?(uintptr_t)t->emit:0,t->n_tails?(uintptr_t)t->tails:0,t->n_emit,t->n_tails};
        Dsv41Csr *csr=&b->csr[f+1];
        csr->indptr_prefix=(uintptr_t)out->plans[f].prefix_ptr;
        csr->indices_prefix=(uintptr_t)buf.prefix;
        csr->total_pages=(int)in->pages*(f==0?8:16);
    }
    b->index=out;
    return 0;
}

int dsv41_index_step(const Dsv41Plan *src,Dsv41Plan *dst,const Dsv41Arena *a,
                     Dsv41Bind *b,const Dsv41IndexSetup *in,Dsv41IndexBound *out) {
    const char *why=0;
    if (!src || !a || !src->n || src->n>PL_MAX_LAUNCH ||
        !a->max_m || a->max_m>PL_MAX_M_BIG || dsv41_plan_check(src,a,&why)) return -1;
    if (dsv41_index_expand_checked_template(src,dst,a,b,in,out)) return -1;
    return dsv41_plan_check(dst,a,&why) ? -1 : 0;
}
