// SPDX-License-Identifier: MIT
// Five dependent rounds. For each round a group owns up to 128 vocab
// rows, reuses W2 over up to 16 requests, and emits one max per request.
#include "../dsv41_head.h"
#include "dsv41_top.h"

extern "C" IQ_ENTRY void k_dsv41_markov(Dsv41Markov p){
    static IQ_LDS Key local[16][16];
    U tid=iq_tid(),lane=tid%32,wave=tid/32,g=iq_group();
    if(g>=253 || !p.batch || p.batch>DSV41_DRAFT_LIMIT || p.step>=5 || p.rank>=4)return;
    U tile=g*8+wave, r=lane%16, half=(lane/16)*16;
    U token=r<p.batch?p.ids[6*r+p.step]:0;
    Key best=0;
    if(tile<DSV41_HEAD_TILES){
        U prev=token<DSV41_HEAD_VOCAB?token:0;
        auto e=p.e+prev*256+half;
        auto w=p.w+(tile*16+r)*256+half;
        const bool live=r<p.batch && token<DSV41_HEAD_VOCAB;
        const U col=tile*16+(lane/16)*8;
        // Only a live row can dereference the logits or publish a result.
        auto z=reinterpret_cast<Acc IQ_GLOBAL *>(
                p.logits+(5*(live?r:0)+p.step)*DSV41_HEAD_LOCAL+col);
        Acc base={};
        if(live)base=*z;
        // Issue all eight weight and token fragments before the first WMMA.
        BFFrag a[8],b[8];
        #pragma unroll
        for(U i=0;i<8;i++){
            a[i]=*reinterpret_cast<const BFFrag IQ_GLOBAL *>(w+i*32);
            b[i]=*reinterpret_cast<const BFFrag IQ_GLOBAL *>(e+i*32);
        }
#ifndef IQ_CPU
        __builtin_amdgcn_sched_barrier(0);
#endif
        Acc acc={};
        #pragma unroll
        for(U i=0;i<8;i++)acc=bf_matrix(a[i],b[i],acc);
        if(live){
            Acc scores=base+acc;
            *z=scores;
            float peak=scores[0];
            U win=0;
            #pragma unroll
            for(U i=1;i<8;i++){
                if(scores[i]>peak){peak=scores[i];win=i;}
            }
            best=top_key(peak,p.rank*DSV41_HEAD_LOCAL+col+win);
        }
    }
    local[tid/16][r]=best;
    iq_barrier();
    if(tid<p.batch){
        Key winner=0;
        #pragma unroll
        for(U j=0;j<16;j++){
            Key k=local[j][tid];
            if(k>winner)winner=k;
        }
        if(winner)top_update(p.top+tid,winner);
    }
}
