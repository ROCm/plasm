// SPDX-License-Identifier: MIT
// Finish greedy verification and build all three draft layers' row maps.
// No host readback or grid-wide rendezvous. The input row ranges and
// SWA CSR are built and checked by the host before target dispatch.
#include "../dsv41_advance.h"
#include "dsv41_index_ops.h"

static inline U window(U count){return count<128?count:128;}
static inline U keep(Dsv41Advance p,Dsv41DraftRun r){
    if(r.forced)return r.forced;
    U n=1;
    #pragma unroll
    for(U j=1;j<6;j++){
        if(j>=r.width || p.candidates[r.first+j]!=p.target[r.first+j-1])break;
        n++;
    }
    return n;
}
extern "C" IQ_ENTRY void k_dsv41_advance(Dsv41Advance p){
    static IQ_LDS U cuts[16];
    U b=iq_group(),t=iq_tid();
    if(b>=p.batch || p.batch>16 || !p.rows || p.rows>96)return;
    // Duplicate at most 16 tiny decisions instead of an extra dispatch.
    if(t<=b){
        Dsv41DraftRun r=p.runs[t];
        cuts[t]=keep(p,r);
    }
    iq_barrier();
    Dsv41DraftRun r=p.runs[b];
    U n=cuts[b],last=r.first+n-1,end=r.position+n;
    U len=window(end),row=b*5;
    U base=0;
    #pragma unroll 1
    for(U i=0;i<b;i++)base+=5*window(p.runs[i].position+cuts[i]);
    if(!t){
        p.accepted[b]=n;
        if(!b){p.prefix_ptr[0]=0;p.extend_ptr[0]=0;}
    }
    if(t<6)p.next[6*b+t]=t?DSV41_DRAFT_NOISE:p.target[last];
    if(t<r.width){
        U q=r.first+t;
        p.dest[q]=t<n?U(p.swa_ids[p.swa_ptr[q+1]-1]):~0u;
    }
    if(t<5){
        p.pos[row+t]=end+t;
        p.prefix_ptr[row+t+1]=int(base+(t+1)*len);
        p.extend_ptr[row+t+1]=int(5*(row+t+1));
    }
    if(t<25)p.extend_ids[5*row+t]=int(row+t%5);
    if(t<len){
        int key=p.swa_ids[p.swa_ptr[last]+t];
        #pragma unroll
        for(U j=0;j<5;j++)p.prefix_ids[base+j*len+t]=key;
    }
}
