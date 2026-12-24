// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// Draft rounds in one launch, see dsv41_draft_loop.h. A wave keeps its 16 rows of the markov head and the base scores
// of all five rounds in registers. Round: token and its embedding (one wave a group) -> scores -> best key of the rank
// -> the last group sends it to the four ranks -> the leader takes the best of four and hands out the token.
// Edges: relaxed stores, wait for them, then the counter or the tagged word. No cache write-back.
// Waits are bounded by the 100 MHz clock. The leader (all groups with DL_DIRECT) waits up to DL_WAIT for the four ranks,
// the other groups longer for the leader: a late rank is an error only when the leader gives up. A row that failed once
// does not wait again.
// DL_DIRECT: every group reads the four ranks' words itself.
#include "../dsv41_draft_loop.h"
#include "dsv41_draft_ops.h"
#include "dsv41_top.h"
#ifndef DL_WAIT
#define DL_WAIT 100000000u          // 1 s
#endif
#ifndef DL_WAIT_GO
#define DL_WAIT_GO (3u*DL_WAIT)
#endif
#ifndef DL_KERNEL
#define DL_KERNEL k_dsv41_draft_loop
#endif
#ifdef IQ_CPU
#define DL_INLINE inline
static Key load_dev(const Key *),load_sys(const Key *),add_dev(Key *,Key),swap_dev(Key *,Key);
static void store_dev(Key *,Key),store_sys(Key *,Key),max_dev(Key *,Key),store_u32(U *,U),drain(),stall();
static U wave_first(U),ticks();
static void group_sync(){iq_barrier();}
static void keep_order(){}
#else
#define DL_INLINE inline __attribute__((always_inline))
static DL_INLINE Key load_dev(const Key IQ_GLOBAL *p){return __scoped_atomic_load_n(p,__ATOMIC_RELAXED,__MEMORY_SCOPE_DEVICE);}
static DL_INLINE Key load_sys(const Key IQ_GLOBAL *p){return __atomic_load_n(p,__ATOMIC_RELAXED);}
static DL_INLINE Key add_dev(Key IQ_GLOBAL *p,Key v){return __scoped_atomic_fetch_add(p,v,__ATOMIC_RELAXED,__MEMORY_SCOPE_DEVICE);}
static DL_INLINE Key swap_dev(Key IQ_GLOBAL *p,Key v){return __scoped_atomic_exchange_n(p,v,__ATOMIC_RELAXED,__MEMORY_SCOPE_DEVICE);}
static DL_INLINE void store_dev(Key IQ_GLOBAL *p,Key v){__scoped_atomic_store_n(p,v,__ATOMIC_RELAXED,__MEMORY_SCOPE_DEVICE);}
static DL_INLINE void store_u32(U IQ_GLOBAL *p,U v){__scoped_atomic_store_n(p,v,__ATOMIC_RELAXED,__MEMORY_SCOPE_DEVICE);}
static DL_INLINE void store_sys(Key IQ_GLOBAL *p,Key v){__atomic_store_n(p,v,__ATOMIC_RELAXED);}
static DL_INLINE void max_dev(Key IQ_GLOBAL *p,Key v){__scoped_atomic_fetch_max(p,v,__ATOMIC_RELAXED,__MEMORY_SCOPE_DEVICE);}
static DL_INLINE void drain(){__asm__ volatile("s_wait_storecnt 0x0":::"memory");}
static DL_INLINE void stall(){}
static DL_INLINE U wave_first(U x){return __builtin_amdgcn_readfirstlane(x);}
static DL_INLINE U ticks(){return U(__builtin_readsteadycounter());}
static DL_INLINE void group_sync(){   // LDS only
    __builtin_amdgcn_fence(__ATOMIC_RELEASE,"workgroup","local");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE,"workgroup","local");
}
static DL_INLINE void keep_order(){__builtin_amdgcn_sched_barrier(0);}
#endif
constexpr U ROUNDS=DSV41_DRAFT_ROUNDS, LOW=(1u<<17)-1;
struct Local {
    BFFrag bank[8][32];      // embeddings of the current tokens
    Key best[16][16];
    U token[ROUNDS][16];
    float scratch[8];
};
#ifdef IQ_CPU
static Local &group_lds();
#define DL_LDS(m) Local &m=group_lds()
#else
#define DL_LDS(m) static IQ_LDS Local m
#endif
static DL_INLINE bool key_ok(Key v,U rank){
    return ~U(v)<DSV41_HEAD_VOCAB && U(v>>32)>=0x00800000u && U(v>>32)<0xff800000u && (~U(v))/DSV41_HEAD_LOCAL==rank;
}
static DL_INLINE Key seal(Key v,U tag){return (v&~Key(~LOW))|(tag<<17);}      // the free bits of ~token carry the tag
static DL_INLINE Key open(Key v){return v|(~LOW);}
// One wait of one row. The clock is read after 256 polls and then every 256: a normal wait ends before that.
struct Wait {
    U limit,polls,start;
    DL_INLINE bool over(){
        stall();
        if(!limit)return true;
        if(++polls%256)return false;
        const U now=ticks();
        if(polls==256)start=now;
        return now-start>limit || polls>>28;
    }
};
// Best of the four ranks for one row, ~0u if a word is missing or bad. One time limit for the four, 0 after it ran out.
static DL_INLINE U take(const Key IQ_GLOBAL *box,U tag,U &limit){
    Wait wait={limit,0,0};
    Key winner=0;
    bool failed=false;
    #pragma unroll 1
    for(U q=0;q<4;q++){
        Key v=0;
        #pragma unroll 1
        for(;;){
            v=load_sys(box+q*16);
            if((U(v)>>17)==tag)break;
            if(wait.over()){v=0;wait.limit=limit=0;break;}
        }
        v=open(v);
        failed|=!key_ok(v,q);
        if(v>winner)winner=v;
    }
    return failed?~0u:~U(winner);
}
extern "C" IQ_ENTRY void DL_KERNEL(Dsv41DraftLoop p){
    DL_LDS(m);
    const U tid=iq_tid(),lane=tid%32,wave=tid/32,g=iq_group(),r=lane%16,half=(lane/16)*16;
    if(g>=DSV41_LOOP_WGS || !p.batch || p.batch>DSV41_DRAFT_LIMIT || p.rank>=4)return;
    auto sync=p.peer[p.rank];
    const bool leader=g==DSV41_LOOP_LEADER, row=r<p.batch, used=g*8+wave<DSV41_HEAD_TILES;
    const U tile=used?g*8+wave:0, col=tile*16+(lane/16)*8;
    BFFrag a[8];
    Acc base[ROUNDS];
    auto w=p.w+(tile*16+r)*256+half;
    #pragma unroll
    for(U i=0;i<8;i++)a[i]=*reinterpret_cast<const BFFrag IQ_GLOBAL *>(w+i*32);
    #pragma unroll
    for(U j=0;j<ROUNDS;j++)
        base[j]=*reinterpret_cast<const Acc IQ_GLOBAL *>(p.logits+(5*(row?r:0)+j)*DSV41_HEAD_LOCAL+col);
    U tag=0,next=0,limit=DL_WAIT,limit_go=DL_WAIT_GO;
    Key count=0;
    if(!wave){
        next=row?p.ids[6*r]:0;
        count=load_dev(sync);
    }
    keep_order();
    #pragma unroll
    for(U j=0;j<ROUNDS;j++){
        if(!wave){
            if(j && !leader){
#ifdef DL_DIRECT
                next=row?take(sync+DSV41_LOOP_BOX+(j-1)*64+r,tag,limit):0;
                if(next==~0u){store_u32(p.error,1);next=0;}
#else
                auto go=sync+DSV41_LOOP_GO+((j-1)*DSV41_LOOP_FAN+g%DSV41_LOOP_FAN)*16+r;
                Key v=0;
                Wait wait={limit_go,0,0};
                #pragma unroll 1
                for(;;){
                    v=load_dev(go);
                    if(U(v>>32)==tag)break;
                    if(wait.over()){v=0;limit_go=0;store_u32(p.error,1);break;}
                }
                next=U(v);
#endif
            }
            if(lane<16)m.token[j][r]=next;
            auto e=p.e+(next<DSV41_HEAD_VOCAB?next:0)*256+half;
            BFFrag t[8];
            #pragma unroll
            for(U i=0;i<8;i++)t[i]=*reinterpret_cast<const BFFrag IQ_GLOBAL *>(e+i*32);
            #pragma unroll
            for(U i=0;i<8;i++)m.bank[i][lane]=t[i];
            if(!j)tag=1+U(count%DSV41_LOOP_TAGS);
        }
        group_sync();
        Acc acc={};
        #pragma unroll
        for(U i=0;i<8;i++)acc=bf_matrix(a[i],m.bank[i][lane],acc);
        const Acc s=base[j]+acc;
        float peak=s[0];
        U win=0;
        #pragma unroll
        for(U i=1;i<8;i++)if(s[i]>peak){peak=s[i];win=i;}
        m.best[tid/16][r]=used && row && m.token[j][r]<DSV41_HEAD_VOCAB ? top_key(peak,p.rank*DSV41_HEAD_LOCAL+col+win) : 0;
        group_sync();
        if(wave)continue;
        // One wave closes the round.
        auto top=sync+DSV41_LOOP_TOP+j*16+r, arrive=sync+DSV41_LOOP_ARRIVE+j*16;
        Key best=0;
        #pragma unroll
        for(U i=0;i<16;i++){Key k=m.best[i][r];if(k>best)best=k;}
        if(lane<16 && best)max_dev(top,best);
        drain();
        U n=0;
        if(!lane)n=U(add_dev(arrive,1));
        n=wave_first(n);
        if(n==DSV41_LOOP_WGS-1){
            // Every group has added its keys. Leave counter and keys zero for the next launch, then send.
            if(lane<16)best=swap_dev(top,0);
            if(!lane)store_dev(arrive,0);
            drain();
            if(lane<16){
                const Key word=seal(key_ok(best,p.rank)?best:0,tag);
                #pragma unroll
                for(U d=0;d<4;d++)store_sys(p.peer[d]+DSV41_LOOP_BOX+(j*4+p.rank)*16+r,word);
            }
        }
        if(leader){
            next=row?take(sync+DSV41_LOOP_BOX+j*64+r,tag,limit):0;
            if(next==~0u){store_u32(p.error,1);next=0;}
            if(lane<16 && row)store_u32(p.ids+6*r+j+1,next);
#ifndef DL_DIRECT
            if(lane<16 && j+1<ROUNDS)
                #pragma unroll
                for(U c=0;c<DSV41_LOOP_FAN;c++)store_dev(sync+DSV41_LOOP_GO+(j*DSV41_LOOP_FAN+c)*16+r,(Key(tag)<<32)|next);
#endif
        }
    }
    if(leader){
        if(!tid)store_dev(sync,count+1);   // every group has read it: all arrived in round 0
        return;
    }
    // Confidence of row g uses the token before it. All five are known here.
    if(g>=5*p.batch)return;
    const U id=m.token[g%5][g/5];
    if(id>=DSV41_HEAD_VOCAB)return;
    auto h=p.hidden+g*5120;
    float sum=cv(p.e[256*id+tid])*cv(p.cw[5120+tid]);
    #pragma unroll
    for(U j=0;j<20;j++){
        const U i=256*j+tid;
        sum+=cv(h[i])*cv(p.cw[i]);
    }
    const float z=sum256(sum,tid,m.scratch);
    if(!tid)p.scores[g]=z;
}
