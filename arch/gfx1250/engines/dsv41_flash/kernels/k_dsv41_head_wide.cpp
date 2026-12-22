// SPDX-License-Identifier: MIT
// LM head for many rows: 128 rows x 64 vocabulary columns per workgroup.
// Each of the 8 waves reads 20 of the 160 K fragments of all 8 row tiles and
// 4 column tiles, so the group reads x and w once. The dot products use the
// fragments of k_dsv41_head.cpp in the same order: results are bit-equal.
// A last block of at most 64 rows runs the 4-tile path.
#include "../dsv41_head_wide.h"
#include "dsv41_index_ops.h"
#ifdef DS_GREEDY
#include "dsv41_top.h"
using HeadArgs=Dsv41TopHead;
#else
using HeadArgs=Dsv41Head;
#endif
#ifndef DS_HEAD_KERNEL
#define DS_HEAD_KERNEL k_dsv41_head_wide
#endif
#ifndef DS_DEPTH
#define DS_DEPTH 2
#endif
static constexpr U NT=4, STEPS=20, DEPTH=DS_DEPTH, HALF=4;
#ifdef IQ_CPU
static inline void keep_order(){}
#else
// The scheduler must not trade the load window for fewer registers.
static inline void keep_order(){__builtin_amdgcn_sched_barrier(0);}
#endif
using Partial=float[8][HALF][NT][8][32];

#ifdef DS_GREEDY
// Best of 64 columns, lowest token on ties: one update per row and workgroup.
static inline void best64(const float *v,U base,U r,Key IQ_GLOBAL *o){
    U best=0;
    float z=v[0];
    #pragma unroll
    for(U t=1;t<NT;t++)if(v[t]>z){z=v[t];best=t;}
    const U token=base+16*best+r;
    float peak=z;
    peak=max2(peak,peer<1>(peak));
    peak=max2(peak,peer<2>(peak));
    peak=max2(peak,peer<4>(peak));
    peak=max2(peak,peer<8>(peak));
    U first=z==peak?token:~0u;
    auto lower=[](U a,float b){U c=__builtin_bit_cast(U,b);return a<c?a:c;};
    first=lower(first,peer<1>(__builtin_bit_cast(float,first)));
    first=lower(first,peer<2>(__builtin_bit_cast(float,first)));
    first=lower(first,peer<4>(__builtin_bit_cast(float,first)));
    first=lower(first,peer<8>(__builtin_bit_cast(float,first)));
    if(token==first)top_update(o,top_key(z,token));
}
#endif

template<U MT,class LDS> static inline __attribute__((always_inline)) void block_run(const HeadArgs &p,U g,U first,LDS &partial){
    const U tid=iq_tid(),lane=tid%32,wave=tid/32,half=(lane/16)*16,r=lane&15;
    auto ws=p.w+(64*g+r)*5120+half+wave*32;
    const unsigned short IQ_GLOBAL *xs[MT];
    #pragma unroll
    for(U t=0;t<MT;t++){
        U q=first+16*t+r;
        xs[t]=p.x+(q<p.rows?q:p.rows-1)*5120+half+wave*32;
    }
    Acc acc[MT][NT]={};
    BFFrag w[DEPTH][NT],x[DEPTH][MT];
    auto load=[&](U j){
        #pragma unroll
        for(U t=0;t<NT;t++)w[j%DEPTH][t]=*reinterpret_cast<const BFFrag IQ_GLOBAL *>(ws+t*(16*5120)+j*256);
        #pragma unroll
        for(U t=0;t<MT;t++)x[j%DEPTH][t]=*reinterpret_cast<const BFFrag IQ_GLOBAL *>(xs[t]+j*256);
    };
    #pragma unroll
    for(U j=0;j<DEPTH;j++)load(j);
    keep_order();
    auto step=[&](U j){
        #pragma unroll
        for(U a=0;a<MT;a++)
            #pragma unroll
            for(U t=0;t<NT;t++)acc[a][t]=bf_matrix(x[j%DEPTH][a],w[j%DEPTH][t],acc[a][t]);
        keep_order();
        if(j+DEPTH<STEPS)load(j+DEPTH);
        keep_order();
    };
    if constexpr(MT>HALF){
        #pragma unroll
        for(U j=0;j<STEPS;j++)step(j);
    }else{      // the rare path: less code
        #pragma unroll 4
        for(U j=0;j<STEPS;j++)step(j);
    }
    // Add the 8 partial sums in a fixed order, 64 rows at a time.
    #pragma unroll
    for(U h=0;h<MT/HALF;h++){
        if(h)iq_barrier();
        #pragma unroll
        for(U a=0;a<HALF;a++)
            #pragma unroll
            for(U t=0;t<NT;t++)
                #pragma unroll
                for(U i=0;i<8;i++)partial[wave][a][t][i][lane]=acc[h*HALF+a][t][i];
        iq_barrier();
        #pragma unroll
        for(U a=0;a<HALF;a++){
            const U row=first+(h*HALF+a)*16+(lane/16)*8+wave;
            float v[NT];
            #pragma unroll
            for(U t=0;t<NT;t++){
                v[t]=0.f;
                #pragma unroll
                for(U k=0;k<8;k++)v[t]+=partial[k][a][t][wave][lane];
            }
            if(row<p.rows){
#ifdef DS_GREEDY
                best64(v,p.rank*DSV41_HEAD_LOCAL+64*g,r,p.top+row);
#else
                #pragma unroll
                for(U t=0;t<NT;t++)p.logits[row*DSV41_HEAD_LOCAL+64*g+16*t+r]=v[t];
#endif
            }
        }
    }
}
extern "C" IQ_ENTRY void DS_HEAD_KERNEL(HeadArgs p){
#ifdef DS_GREEDY
    if(p.rank>=4)return;
#endif
    if(!p.rows || p.rows>DSV41_HEADW_MAX)return;
    static IQ_LDS Partial partial;
    const U blocks=(p.rows+DSV41_HEADW_ROWS-1)/DSV41_HEADW_ROWS,b=iq_group(),g=b/blocks,first=(b-g*blocks)*DSV41_HEADW_ROWS;
    if(g>=DSV41_HEADW_COLS)return;
    if(__builtin_expect(p.rows-first>HALF*16,1))block_run<8>(p,g,first,partial);
    else block_run<4>(p,g,first,partial);
}
