// SPDX-License-Identifier: MIT
// LM head for 17..96 rows, 64 vocabulary columns per workgroup, one pass over the weights. A wave
// multiplies DS_RT x fragments (16 rows each) with four weight tiles per step, so every fragment that
// it loads is used by 4 or DS_RT products. The dot products use the fragments of k_dsv41_head.cpp in
// the same order: results are bit-equal.
// DS_RT: row tiles, 3 (48 rows) or 6 (96 rows). DS_TILED: weights in the layout of dsv41_head64_index().
// DS_NT: non-temporal weight loads.
#include "../dsv41_head96.h"
#include "dsv41_index_ops.h"
#ifdef DS_GREEDY
#include "dsv41_top.h"
using HeadArgs=Dsv41TopHead;
#else
using HeadArgs=Dsv41Head;
#endif
#ifndef DS_HEAD_KERNEL
#define DS_HEAD_KERNEL k_dsv41_head96
#endif
#ifndef DS_RT
#define DS_RT 6
#endif
#ifndef DS_WDEPTH
#define DS_WDEPTH (DS_RT==6?4:3)   // 458 VGPRs, one group per CU; 252 at 48 rows, two groups per CU
#endif
#ifndef DS_XDEPTH
#define DS_XDEPTH 2                 // x comes from the L2 cache
#endif
static constexpr U NT=4, RT=DS_RT, STEPS=DSV41_HEAD64_STEPS, WD=DS_WDEPTH, XD=DS_XDEPTH, WAVES=8;
static_assert(XD<=WD && WD<=STEPS);
#ifdef IQ_CPU
using BFHalf=unsigned short __attribute__((ext_vector_type(8)));
static inline void keep_order(){}
#else
using BFHalf=__bf16 __attribute__((ext_vector_type(8)));
// The scheduler must not trade the load window for fewer registers.
static inline void keep_order(){__builtin_amdgcn_sched_barrier(0);}
#endif
static inline BFHalf half_load(const unsigned short IQ_GLOBAL *p){
#ifdef DS_NT
    return IQ_NT(reinterpret_cast<const BFHalf IQ_GLOBAL *>(p));
#else
    return *reinterpret_cast<const BFHalf IQ_GLOBAL *>(p);
#endif
}
extern "C" IQ_ENTRY void DS_HEAD_KERNEL(HeadArgs p){
#ifdef DS_GREEDY
    if(p.rank>=4)return;
#endif
    static IQ_LDS float partial[WAVES][NT][RT][8][32];
    const U tid=iq_tid(),lane=tid%32,wave=tid/32,g=iq_group();
    if(!p.rows || p.rows>16*RT || g>=DSV41_HEAD96_GROUPS)return;
    const U half=(lane/16)*16, r=lane&15;
    const unsigned short IQ_GLOBAL *xs[RT];
    #pragma unroll
    for(U m=0;m<RT;m++){
        const U row=16*m+r;
        xs[m]=p.x+(row<p.rows?row:p.rows-1)*5120+half+wave*32;
    }
#ifdef DS_TILED
    auto ws=p.w+(g*8+wave)*(STEPS*NT*512)+lane*8;
#else
    auto ws=p.w+(64*g+r)*5120+half+wave*32;
#endif
    Acc acc[NT][RT]={};
    BFFrag w[WD][NT],x[XD][RT];
    auto load_w=[&](U j){
        #pragma unroll
        for(U t=0;t<NT;t++){
#ifdef DS_TILED
            auto q=ws+(j*NT+t)*512;
            BFHalf a=half_load(q),b=half_load(q+256);
#else
            auto q=ws+t*(16*5120)+j*256;
            BFHalf a=half_load(q),b=half_load(q+8);
#endif
            w[j%WD][t]=__builtin_shufflevector(a,b,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15);
        }
    };
    auto load_x=[&](U j){
        #pragma unroll
        for(U m=0;m<RT;m++)x[j%XD][m]=*reinterpret_cast<const BFFrag IQ_GLOBAL *>(xs[m]+j*256);
    };
    #pragma unroll
    for(U j=0;j<WD;j++){load_w(j);if(j<XD)load_x(j);}
    keep_order();
    #pragma unroll
    for(U j=0;j<STEPS;j++){
        #pragma unroll
        for(U m=0;m<RT;m++)
            #pragma unroll
            for(U t=0;t<NT;t++)acc[t][m]=bf_matrix(x[j%XD][m],w[j%WD][t],acc[t][m]);
        keep_order();
        if(j+WD<STEPS)load_w(j+WD);
        if(j+XD<STEPS)load_x(j+XD);
        keep_order();
    }
    #pragma unroll
    for(U t=0;t<NT;t++)
        #pragma unroll
        for(U m=0;m<RT;m++)
            #pragma unroll
            for(U i=0;i<8;i++)partial[wave][t][m][i][lane]=acc[t][m][i];
    iq_barrier();
    #pragma unroll
    for(U m=0;m<RT;m++){
        const U row=16*m+(lane/16)*8+wave;
        if(row>=p.rows)continue;
        float v[NT];
        #pragma unroll
        for(U t=0;t<NT;t++){
            v[t]=0.f;
            #pragma unroll
            for(U k=0;k<WAVES;k++)v[t]+=partial[k][t][m][wave][lane];
        }
#ifdef DS_GREEDY
        // Best of 64 columns, lowest token on ties: one update per row and workgroup.
        U best=0;
        float z=v[0];
        #pragma unroll
        for(U t=1;t<NT;t++)if(v[t]>z){z=v[t];best=t;}
        const U token=p.rank*DSV41_HEAD_LOCAL+64*g+16*best+r;
        float peak=z;
        peak=max2(peak,peer<1>(peak));
        peak=max2(peak,peer<2>(peak));
        peak=max2(peak,peer<4>(peak));
        peak=max2(peak,peer<8>(peak));
        const U mine=z==peak?token:~0u;
        U first=mine;
        auto lower=[](U a,float b){U c=__builtin_bit_cast(U,b);return a<c?a:c;};
        first=lower(first,peer<1>(__builtin_bit_cast(float,first)));
        first=lower(first,peer<2>(__builtin_bit_cast(float,first)));
        first=lower(first,peer<4>(__builtin_bit_cast(float,first)));
        first=lower(first,peer<8>(__builtin_bit_cast(float,first)));
        if(mine==first && first!=~0u)top_update(p.top+row,top_key(z,token));
#else
        #pragma unroll
        for(U t=0;t<NT;t++)p.logits[row*DSV41_HEAD_LOCAL+64*g+16*t+r]=v[t];
#endif
    }
}
