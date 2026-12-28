// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// Exact top-k of an index row in one launch. See dsv41_select1.h.
//
// Filter, all workgroups of a task. Scores are dealt out in units of eight, so a
// run of good neighbours is spread over the workgroups. A histogram below the
// local maximum gives a bound t. All scores >= t go to `pairs`, then one qword
// {count, t} is published in `sync`.
// Root, workgroup 0. Let F be the largest bound. Every score >= F of the row is
// in `pairs`. If there are k or more of them, they contain the winners, ties
// included. Otherwise the root scans the row itself (full()).
// DSV41_SELECT96: the build for up to 96 rows, see dsv41_select96.h. A list names the task of every workgroup.
#include "../dsv41_select1.h"
#ifdef DSV41_SELECT96
#include "../dsv41_select96.h"
#endif
using U=unsigned;
using W=unsigned long long;
constexpr U THREADS=256, WAVES=8, WORDS=DSV41_SELECT1_LIMIT/32, CAND=2*THREADS;
constexpr U FAIL=~0u;
#ifdef DSV41_SELECT96
constexpr U SLOTS=DSV41_SELECT96_SLOTS, QUADS=DSV41_SELECT96_QUADS;
using Mask=W;                   // one bit per loaded score
static_assert(4*QUADS<=64);
#else
constexpr U SLOTS=DSV41_SELECT1_SLOTS, QUADS=DSV41_SELECT1_QUADS;
using Mask=U;
#endif
struct Local {
    U h[256];
    U totals[WAVES];
    U top, cut, floor, bad, bin, size, need, used;
    U count[DSV41_SELECT1_GROUPS];
    W cand[CAND];
    U bitmap[WORDS];
    U rank[WORDS];
    U list[2048], list_id[2048];
};
#ifndef DSV41_SELECT1_POLL
#define DSV41_SELECT1_POLL (1u<<20)
#endif
#ifdef DSV41_TEST_CPU
#define GROUP
#define LDS
#define INLINE inline
static Local local;
static U workitem(), groupid(), shuffle(U,U);
static void sync_threads();
static U bump(U &v,U x=1){U o=v;v+=x;return o;}
static void raise(U &v,U x){if(x>v)v=x;}
static void put(U &v,U x){v|=x;}
static W load_dev(const W *p){return *p;}
static void store_dev(W *p,W v){*p=v;}
static void drain(){}
static void keep(U){}
static U uniform(U x){return x;}
#else
#define GROUP __attribute__((amdgpu_kernel,amdgpu_flat_work_group_size(THREADS,THREADS)))
#define LDS __attribute__((address_space(3)))
#define INLINE inline __attribute__((always_inline))
static INLINE U workitem(){return __builtin_amdgcn_workitem_id_x();}
static INLINE U groupid(){return __builtin_amdgcn_workgroup_id_x();}
static INLINE U shuffle(U x,U lane){return __builtin_amdgcn_ds_bpermute(lane*4,x);}
// Only LDS is ordered here. Global data uses load_dev, store_dev and drain.
static INLINE void sync_threads(){
    __builtin_amdgcn_fence(__ATOMIC_RELEASE,"workgroup","local");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE,"workgroup","local");
}
static INLINE U bump(LDS U &v,U x=1){return __atomic_fetch_add(&v,x,__ATOMIC_RELAXED);}
static INLINE void raise(LDS U &v,U x){__atomic_fetch_max(&v,x,__ATOMIC_RELAXED);}
static INLINE void put(LDS U &v,U x){__atomic_fetch_or(&v,x,__ATOMIC_RELAXED);}
static INLINE W load_dev(const W DSV41_GLOBAL *p){return __scoped_atomic_load_n(p,__ATOMIC_RELAXED,__MEMORY_SCOPE_DEVICE);}
static INLINE void store_dev(W DSV41_GLOBAL *p,W v){__scoped_atomic_store_n(p,v,__ATOMIC_RELAXED,__MEMORY_SCOPE_DEVICE);}
static INLINE void drain(){__asm__ volatile("s_wait_storecnt 0x0":::"memory");}
static INLINE void keep(U x){__asm__ volatile(""::"v"(x));}
static INLINE U uniform(U x){return __builtin_amdgcn_readfirstlane(x);}
#endif
// Unrolled loop over [0,N) in blocks that a uniform branch can skip.
#define TIERED(v,N,limit) _Pragma("unroll") for(U b_=0;b_<(N);b_+=4) if(b_<(limit)) \
    _Pragma("unroll") for(U v=b_;v<b_+4;v++)
static INLINE U least(U a,U b){return a<b?a:b;}
static INLINE U most(U a,U b){return a>b?a:b;}
static INLINE U order(U x){
    if((x<<1)==0) x=0;
    return x&0x80000000u ? ~x : x^0x80000000u;
}
// Exclusive prefix sum over all threads. The barrier inside also closes earlier LDS writes.
static INLINE U before(LDS Local &sm,U value,U tid){
    U lane=tid&31, wave=tid>>5, sum=value;
    #pragma unroll
    for(U step=1;step<32;step*=2){
        U prior=shuffle(sum,(lane-step)&31);
        if(lane>=step) sum+=prior;
    }
    if(lane==31) sm.totals[wave]=sum;
    sync_threads();
    #pragma unroll
    for(U i=0;i<WAVES-1;i++) if(i<wave) sum+=sm.totals[i];
    return sum-value;
}
static INLINE U all_threads(LDS Local &sm){
    U s=0;
    #pragma unroll
    for(U i=0;i<WAVES;i++) s+=sm.totals[i];
    return uniform(s);
}
static INLINE void quad(U *k,const unsigned DSV41_GLOBAL *p){
    __builtin_memcpy(k,__builtin_assume_aligned((const void *)p,16),16);
}
static INLINE U row_id(const Dsv41Select1Task &a,U i){
    return a.flags&DSV41_SELECT_LIFT ? 8*a.ids[i/8]+(i&7) : i;
}
static INLINE U physical(const Dsv41Select1Task &a,U id){
    U s=a.flags&DSV41_SELECT_PHYSICAL ? (a.flags&DSV41_SELECT_RATIO2?3u:4u) : 1u;
    return (a.pids[id>>s]<<s)+(id&((1u<<s)-1));
}
// rank[w] = winners before word w. Each thread owns up to 32 adjacent words.
// Words past the row are zero. 256 threads x 32 words is the whole bitmap.
static INLINE U rank_words(U n){return uniform((n+32*4*THREADS-1)/(32*4*THREADS)*4);}
static INLINE U ranks(LDS Local &sm,U n,U tid){
    const U per=rank_words(n), first=tid*per;
    U c[32], sum=0;
    #pragma unroll
    for(U i=0;i<32;i++) c[i]=0;
    LDS U *from=&sm.bitmap[first], *to=&sm.rank[first];
    TIERED(i,32,per) c[i]=from[i];
    #pragma unroll
    for(U i=0;i<32;i++){U v=__builtin_popcount(c[i]);c[i]=sum;sum+=v;}
    U base=before(sm,sum,tid);
    TIERED(i,32,per) to[i]=base+c[i];
    return base;
}

// Whole row in the root workgroup. Slow and rare, but exact for every input:
// too few passed scores, more than CAND equal scores, or a lost workgroup.
static INLINE void full(LDS Local &sm,const Dsv41Select1Task &a,U tid){
    const U n=a.n, last=(n-1)&~3u, pinned=a.flags&DSV41_SELECT_BLOCKS?n-1:~0u;
    U prefix=0, mask=0, need=a.k, base=0;
    sm.h[tid]=0;
    sync_threads();
    #pragma clang loop unroll(disable)
    for(U pass=0;pass<5;pass++){
        U bit=24-8*least(pass,3u);
        #pragma clang loop unroll(disable)
        for(U c=0;c<n;c+=32*THREADS){
            U row=c+32*tid, gt=0, eq=0;
            alignas(16) U k[32];
            #pragma unroll
            for(U i=0;i<32;i+=4) quad(&k[i],a.scores+least(row+i,last));
            #pragma unroll
            for(U i=0;i<32;i++){
                U key=row+i==pinned?order(0x7f800000u):order(k[i]);
                bool live=row+i<n;
                if(pass<4){
                    if(live && (key&mask)==prefix) bump(sm.h[255-((key>>bit)&255)]);
                } else {
                    gt|=U(live && key>prefix)<<i;
                    eq|=U(live && key==prefix)<<i;
                }
            }
            if(pass==4){
                U seen=base+before(sm,__builtin_popcount(eq),tid), keep=gt;
                base+=all_threads(sm);
                #pragma clang loop unroll(disable)
                for(U m=eq; m && seen<need; m&=m-1,seen++) keep|=m&-m;
                if(row<n) sm.bitmap[(row/32)&(WORDS-1)]=keep;
                sync_threads();
            }
        }
        if(pass==4) break;
        sync_threads();
        U size=sm.h[tid];
        sm.h[tid]=0;
        U prior=before(sm,size,tid);
        if(prior<need && need<=prior+size){sm.bin=prefix|((255-tid)<<bit);sm.need=need-prior;}
        sync_threads();
        prefix=uniform(sm.bin); need=uniform(sm.need);
        mask|=255u<<bit;
        sync_threads();
    }
    U at=ranks(sm,n,tid);
    const U words=(n+31)/32, per=rank_words(n);
    #pragma clang loop unroll(disable)
    for(U i=0;i<per;i++){
        U w=tid*per+i;
        if(w>=words) break;
        #pragma clang loop unroll(disable)
        for(U m=sm.bitmap[w];m;m&=m-1,at++) sm.list[at&2047]=32*w+__builtin_ctz(m);
    }
    sync_threads();
    #pragma clang loop unroll(disable)
    for(U p=tid;p<a.k;p+=THREADS){
        U i=least(sm.list[p],n-1), id=row_id(a,i);
        if(a.ids_out) a.ids_out[p]=id;
        a.mapped_out[p]=physical(a,id);
    }
}

#ifdef DSV41_SELECT96
extern "C" GROUP void k_dsv41_select96(const Dsv41Select1Task DSV41_GLOBAL *tasks,const U DSV41_GLOBAL *owner,U,U){
#else
extern "C" GROUP void k_dsv41_select1(const Dsv41Select1Task DSV41_GLOBAL *tasks,U count_a,U groups_a,U groups_b,U){
#endif
#ifndef DSV41_TEST_CPU
    static LDS Local local;
#endif
    U tid=workitem(), g=groupid(), task=0;
#ifdef DSV41_SELECT96
    task=owner[g]; g=task&255; task>>=8;
#else
    #pragma clang loop unroll(disable)
    while(g>=(task<count_a?groups_a:groups_b)){g-=task<count_a?groups_a:groups_b;task++;}
#endif
    const Dsv41Select1Task a=tasks[task];
    const U n=a.n, G=a.groups, lastq=(n-1)/4, pinned=a.flags&DSV41_SELECT_BLOCKS?n-1:~0u;
    const U cap=1u<<a.cap_shift;

    // ---- filter
    alignas(16) U keys[4*QUADS];
    #pragma unroll
    for(U i=0;i<4*QUADS;i++) keys[i]=0;
    #pragma unroll
    for(U b=0;b<QUADS;b+=2) if(b<a.quads){
        #pragma unroll
        for(U q=b;q<b+2;q++) quad(&keys[4*q],a.scores+4*least(2*((tid/2+128*q)*G+g)+(tid&1),lastq));
    }
    // Only roots write this word, so it can be read early. Bit 0: a workgroup was lost before.
    const U state=g==0?U(load_dev(a.sync)):0;
    local.h[tid]=0;
    if(tid<DSV41_SELECT1_GROUPS) local.count[tid]=0;
    if(tid==0){local.top=0;local.floor=0;local.bad=0;local.used=0;}
    if(g==0){
        #pragma unroll 8
        for(U i=tid;i<WORDS;i+=THREADS) local.bitmap[i]=0;
    }
    sync_threads();
    // Quads that were not loaded, or lie past the row, get key 0. No real score has it.
    U peak=0;
    #pragma unroll
    for(U q=0;q<QUADS;q++){
        U from=8*((tid/2+128*q)*G+g)+4*(tid&1);
        #pragma unroll
        for(U e=0;e<4;e++){
            U i=from+e, key=order(keys[4*q+e]);
            if(i==pinned) key=order(0x7f800000u);
            keys[4*q+e]=key=q<a.quads && i<n?key:0;
            peak=most(peak,i==pinned?0:key);   // the pinned block always passes
        }
    }
    raise(local.top,peak);
    sync_threads();
    const U top=uniform(local.top);
    // First try 64 bins per octave over the 4 octaves below the maximum. If they hold too
    // few scores, take the whole range in 256 bins. Split a bin that is too full once more.
    U bound=0, hi=top, have=0;
    #pragma clang loop unroll(disable)
    for(U shift=17;;){
        TIERED(i,4*QUADS,4*a.quads){
            U d=(hi-keys[i])>>shift;
            if(d<256 && keys[i] && keys[i]<=hi) bump(local.h[d]);
        }
        sync_threads();
        U size=local.h[tid];
        local.h[tid]=0;
        U prior=have+before(local,size,tid);
        if(prior<a.want && a.want<=prior+size){
            local.bin=tid;local.need=prior;local.cut=prior+size<cap?tid+1:tid;
        }
        if(tid==255 && prior+size<a.want) local.cut=FAIL;
        sync_threads();
        U cut=uniform(local.cut), bin=uniform(local.bin);
        have=uniform(local.need);
        sync_threads();
        if(cut==FAIL){
            if(shift==24) break;            // fewer than want scores: pass all
            shift=24; have=0;
            continue;
        }
        if(cut==bin && shift>=8){hi-=bin<<shift;shift-=8;continue;}
        U width=(cut<<shift)-1;             // shift 24: hi - key < 2^32 - 2^23, cut << 24 may wrap to 0
        bound=cut==0?hi+1:width>=hi?0:hi-width;
        break;
    }
    Mask pass=0;
    const U pick=most(bound,1u);
    #pragma unroll
    for(U i=0;i<4*QUADS;i++) pass|=Mask(keys[i]>=pick)<<i;
    U at=before(local,sizeof(Mask)==8?U(__builtin_popcountll(pass)):U(__builtin_popcount(U(pass))),tid);
    const U sent=all_threads(local);
    auto mine=a.pairs+(W(g)<<a.cap_shift);
    const bool room=sent<=cap;          // always true, see cut. The root would scan the row.
    if(!room) pass=0;
    // Pack in LDS first. Then each thread has one or two stores with their own address registers.
    TIERED(i,4*QUADS,4*a.quads) if(pass>>i&1)
        local.cand[at++]=W(keys[i])|W(8*((tid/2+128*(i/4))*G+g)+4*(tid&1)+(i&3))<<32;
    sync_threads();
    W pair0=local.cand[tid], pair1=local.cand[tid+THREADS];
    if(tid<sent && room) store_dev(mine+tid,pair0);
    if(tid+THREADS<sent && room) store_dev(mine+tid+THREADS,pair1);
    drain();
    sync_threads();
    if(tid==0) store_dev(a.sync+1+g,room?W(0x80000000u|sent)|W(bound)<<32:W(0x80000000u)|W(~0u)<<32);
    if(g) return;

    // ---- root. local.h is zero, local.top is a lower limit of the row maximum.
    if(tid<G){
        W v=0;
        if(!(state&1)){
            #pragma clang loop unroll(disable)
            for(U t=0;t<DSV41_SELECT1_POLL;t++){v=load_dev(a.sync+1+tid);if(v)break;}
        }
        if(v){
            store_dev(a.sync+1+tid,0);
            local.count[tid]=U(v)&0x7fffffffu;
            raise(local.floor,U(v>>32));
        } else put(local.bad,1);
    }
    sync_threads();
    const U least_key=most(uniform(local.floor),1u), slots=uniform(((G<<a.cap_shift)+THREADS-1)/THREADS);
    bool lost=uniform(local.bad)!=0, failed=lost;
    if(!failed){
        U key[SLOTS], idx[SLOTS], phys[SLOTS];
        #pragma unroll
        for(U j=0;j<SLOTS;j++) key[j]=idx[j]=phys[j]=0;
        TIERED(j,SLOTS,slots){
            // No branch around the load: a changed exec mask waits for its address.
            W v=load_dev(a.pairs+tid+THREADS*j);
            key[j]=U(v); idx[j]=U(v>>32);
        }
        TIERED(j,SLOTS,slots){
            U s=tid+THREADS*j;
            if((s&(cap-1))>=local.count[s>>a.cap_shift]) key[j]=idx[j]=0;
        }
        U high=0;
        #pragma unroll
        for(U j=0;j<SLOTS;j++){
            if(key[j]<least_key) key[j]=0;
            high=most(high,idx[j]==pinned?0:key[j]);
        }
        raise(local.top,high);
        // Look up all candidates now. The loads finish during the selection.
        // Empty slots read entry 0.
        const U span=uniform(a.flags&DSV41_SELECT_PHYSICAL?(a.flags&DSV41_SELECT_RATIO2?3u:4u):1u);
        #pragma unroll
        for(U j=0;j<SLOTS;j++) phys[j]=idx[j];
        U entry[SLOTS];                 // stay in their registers until all loads are out
        if(a.flags&DSV41_SELECT_LIFT){
            #pragma unroll
            for(U j=0;j<SLOTS;j++) entry[j]=idx[j]/8;
            TIERED(j,SLOTS,slots) phys[j]=a.ids[entry[j]];
            #pragma unroll
            for(U j=0;j<SLOTS;j++) keep(entry[j]);
            #pragma unroll
            for(U j=0;j<SLOTS;j++) phys[j]=8*phys[j]+(idx[j]&7);
        }
        U low[SLOTS];
        #pragma unroll
        for(U j=0;j<SLOTS;j++){entry[j]=phys[j]>>span;low[j]=phys[j]&((1u<<span)-1);}
        #pragma unroll
        for(U j=0;j<SLOTS;j++) keep(entry[j]);
        TIERED(j,SLOTS,slots) phys[j]=a.pids[entry[j]];
        #pragma unroll
        for(U j=0;j<SLOTS;j++) keep(entry[j]);
        sync_threads();
        U hi=uniform(local.top), lo=least_key, need=a.k-(pinned!=~0u), size=0;
        failed=hi<lo;
        #pragma clang loop unroll(disable)
        while(!failed){
            U range=hi-lo, shift=range<256?0:24-__builtin_clz(range);
            TIERED(j,SLOTS,slots)
                if(key[j]>=lo && key[j]<=hi) bump(local.h[(hi-key[j])>>shift]);
            sync_threads();
            U s=local.h[tid];
            local.h[tid]=0;
            U prior=before(local,s,tid);
            if(prior<need && need<=prior+s){local.bin=tid;local.size=s;local.need=need-prior;}
            if(tid==255 && prior+s<need) local.size=FAIL;
            sync_threads();
            size=uniform(local.size);
            if(size==FAIL){failed=true;break;}
            hi-=uniform(local.bin)<<shift;
            need=uniform(local.need);
            U width=(1u<<shift)-1;
            lo=hi-lo>width?hi-width:lo;
            if(size<=CAND) break;
            if(!shift){failed=true;break;}
            sync_threads();
        }
        if(!failed){
            // Scores above hi win. Order the ones in [lo,hi] by score, then index.
            TIERED(j,SLOTS,slots){
                if(key[j]>hi) put(local.bitmap[idx[j]/32],1u<<(idx[j]&31));
                else if(key[j]>=lo) local.cand[bump(local.used)]=W(key[j])<<32|(~idx[j]);
            }
            sync_threads();
            #pragma clang loop unroll(disable)
            for(U c=tid;c<size;c+=THREADS){
                W own=local.cand[c];
                U better=0, j=0;
                #pragma clang loop unroll(disable)
                for(;j+8<=size;j+=8){
                    #pragma unroll
                    for(U e=0;e<8;e++) better+=local.cand[j+e]>own;
                }
                #pragma clang loop unroll(disable)
                for(;j<size;j++) better+=local.cand[j]>own;
                U i=~U(own);
                if(better<need) put(local.bitmap[i/32],1u<<(i&31));
            }
            sync_threads();
            ranks(local,n,tid);
            sync_threads();
            U bits[SLOTS], rank[SLOTS];
            #pragma unroll
            for(U j=0;j<SLOTS;j++) bits[j]=rank[j]=0;
            TIERED(j,SLOTS,slots){
                U w=idx[j]/32;
                bits[j]=local.bitmap[w]; rank[j]=local.rank[w];
            }
            TIERED(j,SLOTS,slots) if(key[j] && bits[j]>>(idx[j]&31)&1){
                U p=rank[j]+__builtin_popcount(bits[j]&((1u<<(idx[j]&31))-1));
                local.list[p]=(phys[j]<<span)+low[j];
                local.list_id[p]=idx[j];
            }
            sync_threads();
            const U tiers=a.k/THREADS;
            #pragma unroll
            for(U b=0;b<8;b+=2) if(b<tiers){
                U v0=local.list[tid+THREADS*b], v1=local.list[tid+THREADS*(b+1)];
                a.mapped_out[tid+THREADS*b]=v0;
                a.mapped_out[tid+THREADS*(b+1)]=v1;
            }
            if(a.ids_out){
                #pragma unroll
                for(U b=0;b<8;b+=2) if(b<tiers){
                    U v0=local.list_id[tid+THREADS*b], v1=local.list_id[tid+THREADS*(b+1)];
                    a.ids_out[tid+THREADS*b]=v0;
                    a.ids_out[tid+THREADS*(b+1)]=v1;
                }
            }
            return;
        }
    }
    // A lost workgroup may still write later: never trust this sync slot again.
    if(tid==0) store_dev(a.sync,(load_dev(a.sync)+(1ull<<32))|W(lost));
    full(local,a,tid);
}
