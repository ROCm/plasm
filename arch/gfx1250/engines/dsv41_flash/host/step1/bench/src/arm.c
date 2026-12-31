/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
#include "ctx.h"
#include "c1_tab.h"
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include "sorted_capture.h"

_Static_assert(C1_AT_COUNT==34+WIDTH && C1_ARG_BYTES==76 && (int)C1_ACTIVE==TR,"ABI");
static C1State states[NARM][NCTX];
static Step1Kernel kernels[NARM];
static C1State *base;
static int weight_start;

static void capacity(C1State *s,const char *name,size_t need) {
    size_t n=c1_find(s,name)->bytes;
    if(n<need) c1_die("small %s %zu < %zu",name,n,need);
}
static void validate(C1State *s,int ctx) {
    size_t pages=(ctx+TR+15)/16+3;
    if(s->ctx!=ctx || s->rows!=TR || s->slots!=2 || s->slot!=1 ||
       s->npages!=(int64_t)pages || pages>C1_BCOLS || ctx+TR>C1_ILW ||
       s->rope_rows<ctx+TR || s->nkeep!=110) c1_die("case geometry %d",ctx);
    for(size_t j=0;j<pages-3;j++)
        if(s->bt0[j]!=(int)(pages-1-j)) c1_die("bad page %zu",j);
    capacity(s,"btab",8*C1_BCOLS*4);
    capacity(s,"ilog",49UL*C1_ILW*4);
    capacity(s,"ibmax",49UL*(C1_ILW/8)*4);
    capacity(s,"icand",49UL*2048*4);
    capacity(s,"mchist",1602432);
    capacity(s,"recv",C1_EX1_STAMP_OFF+1024);
    capacity(s,"logits",48UL*(129280/WIDTH)*4);
    capacity(s,"tcom",(32+256)*8);
    for(int j=0;j<4;j++){
        const char *names[]={"rope_window_cos","rope_window_sin","rope_global_cos","rope_global_sin"};
        capacity(s,names[j],(size_t)s->rope_rows*64);
    }
    char n[24];
    for(int j=0;j<43;j++) {
        snprintf(n,sizeof n,"kwd%d",j);capacity(s,n,266*512);
        snprintf(n,sizeof n,"kws%d",j);capacity(s,n,266*16);
    }
    for(int j=0;j<8;j++) {
        int l=j<4?layers[j]:24+(j-4)*4;
        snprintf(n,sizeof n,"isel%d",l);capacity(s,n,49*512*4);
        snprintf(n,sizeof n,"irow%d",l);capacity(s,n,49*512*16);
        if(j>=4) continue;
        size_t rows=pages*(l==20?16:8);
        const char *keys[]={"iplane","iscale","kmd","kms","ckv","cscore"};
        size_t need[]={rows*64,rows*4,rows*256,rows*32,2*14336,2*14336};
        for(int k=0;k<6;k++){
            snprintf(n,sizeof n,"%s%d",keys[k],l);capacity(s,n,need[k]);
        }
    }
    if(c1_walk(s,NULL)) c1_die("pointer table");
    for(int i=0;i<4;i++) if(s->args.recv[i]!=c1_va(s,"recv")) c1_die("loopback args");
    for(int i=0;i<WIDTH;i++)
        if(s->fp.attn[C1_AT_COUNT-WIDTH+i]!=c1_va(s,"recv")) c1_die("loopback table");
}

/* Only immutable weights are shared. Each arm x length owns the entire mutable state. */
static void attach(C1State *s) {
    if(!base){
        base=s;weight_start=s->n;
        c1_weights(s,getenv("MODEL"),40,1);
        return;
    }
    unsigned char a[1536],b[1536];
    c1_get(a,c1_find(base,"snapshot"),0,sizeof a);
    c1_get(b,c1_find(s,"snapshot"),0,sizeof b);
    if(memcmp(a,b,sizeof a)) c1_die("different Engram histories");
    for(int i=0;i<2;i++) {
        int64_t look[64],cur[64];
        c1_get(look,c1_find(base,"englook"),512*i,512);
        c1_get(cur,c1_find(s,"englook"),512*i,512);
        if(memcmp(look,cur,53*8)||cur[56]!=(int64_t)c1_va(s,"snapshot")) c1_die("englook");
        c1_put(c1_find(s,"englook"),512*i+53*8,look+53,3*8);
    }
    for(int i=weight_start;i<base->n;i++){
        if(s->n>=C1_MAXBUF || base->b[i].write) c1_die("mutable weight");
        s->b[s->n++]=base->b[i];
    }
    s->loaded=base->loaded;s->draft=base->draft;
}
static void load(int arm) {
    char path[128],err[256]={0};
    snprintf(path,sizeof path,"bins/%s.hsaco",objects[arm]);
    if(step1_load_ref_c1_a_target(0,path,&kernels[arm],err,sizeof err) ||
       kernels[arm].scratch_per_lane) c1_die("load %s %s",path,err);
    for(int i=0;i<NCTX;i++){
        C1State *s=&states[arm][i];
        s->kv4=1;
        c1_alloc_step(s);
        snprintf(path,sizeof path,"cases/%d",lengths[i]);
        c1_load_case(s,path);
        attach(s);
        s->preshuf_attn=2; s->preshuf_draft=1;
        c1_fill(s,40,3);
        validate(s,lengths[i]);
        printf("READY %s %d buffers=%d new_bytes=%zu\n",labels[arm],lengths[i],s->n,s->total);
    }
}

/* FNV-1a over 64-bit words. It covers the whole buffer, so rows that must stay untouched count too. */
static uint64_t mix(uint64_t h,const void *p,size_t n) {
    const uint8_t *b=p; uint64_t w;
    if(n%8) c1_die("hash size %zu",n);
    for(size_t i=0;i<n;i+=8){memcpy(&w,b+i,8);h=(h^w)*0x100000001b3ull;h^=h>>32;}
    return h;
}
static uint64_t mixbuf(C1State *s,uint64_t h,const char *name) {
    static uint8_t *t;static size_t cap;
    C1Buf *b=c1_find(s,name);
    size_t n=(b->bytes+7)&~(size_t)7;
    if(n>cap){free(t);t=malloc(cap=n);if(!t) c1_die("host memory");}
    memset(t+n-8,0,8);
    c1_get(t,b,0,b->bytes);
    return mix(h,t,n);
}
/* Retain active rank-local logits from the existing host readback. Compare only
   after visiting every arm at this context and epoch, including reverse order. */
enum { VOC=129280/WIDTH, NLGT=TR*VOC };
static float logits[NARM][REPS][NLGT];
void compare_logits(int i,int rd){
    for(int a=0;a<NARM;a++) for(int q=0;q<REPS;q++){
        int b=0;
        double peak=0, ss=0, ref=0;
        for(int k=0;k<NLGT;k++){
            double x=logits[b][q][k], d=logits[a][q][k]-x;
            if(!isfinite(d)) c1_die("nonfinite logits");
            if(fabs(d)>peak) peak=fabs(d);
            ss+=d*d; ref+=x*x;
        }
        if(ref==0) c1_die("zero control logits");
        printf("LOGIT %s %d %d %d %.9g %.9g %.9g\n",labels[a],lengths[i],rd,q,peak,sqrt(ss/NLGT),sqrt(ss/ref));
    }
}
static void bits(C1State *s,int kv,Sample *out,int arm) {
    const uint64_t seed=0xcbf29ce484222325ull; char n[24];
    static float all[48*VOC];
    C1Buf *buf=c1_find(s,"logits");
    if(buf->bytes!=sizeof all) c1_die("logits size");
    c1_get(all,buf,0,sizeof all);
    out->hash[0]=mix(seed,all,sizeof all);
    memcpy(logits[arm][(out->epoch-2)%REPS],all,NLGT*sizeof(float));
    out->hash[1]=mixbuf(s,seed,"xh");
    uint64_t h=mixbuf(s,seed,"sids"); h=mixbuf(s,h,"outtok"); h=mixbuf(s,h,"verdict");
    out->hash[2]=mix(h,s->outh,sizeof(C1Outputs));
    h=seed;
    /* The real row and pool row are local words 0 and 2. Word 3 changes with epoch. */
    if(nr>=NSAMPLE) c1_die("capture overflow");
    struct PickRecord *rec=&records[nr++]; rec->arm=arm; rec->epoch=out->epoch;
    uint32_t slots[TR*512][4], pairs[TR*512][2], candidates[TR*2048];
    for(int j=0;j<8;j++){
        int ly=j<4?layers[j]:24+(j-4)*4;
        snprintf(n,sizeof n,"irow%d",ly);
        c1_get(slots,c1_find(s,n),0,sizeof slots);
        for(int k=0;k<TR*512;k++){
            pairs[k][0]=slots[k][0]; pairs[k][1]=slots[k][2];
            uint32_t want=0x80000000u|(out->epoch*1024u+ly*16u+3u);
            if(slots[k][3]!=want) c1_die("missing key layer %d slot %d tag %x expected %x",ly,k,slots[k][3],want);
        }
        memcpy(rec->key[j],pairs,sizeof pairs);
        h=mix(h,pairs,sizeof pairs);
    }
    c1_get(candidates,c1_find(s,"icand"),0,sizeof candidates);
    memcpy(rec->cand,candidates,sizeof candidates);
    h=mix(h,candidates,sizeof candidates);
    out->hash[3]=h;
    if(!kv) return;
    h=seed;
    for(int j=0;j<C1_NL;j++){snprintf(n,sizeof n,"kwd%d",j);h=mixbuf(s,h,n);snprintf(n,sizeof n,"kws%d",j);h=mixbuf(s,h,n);}
    for(int j=0;j<NFULL;j++){
        const char *keys[]={"ckv","cscore","iplane","iscale","kmd","kms"};
        for(int k=0;k<6;k++){snprintf(n,sizeof n,"%s%d",keys[k],layers[j]);h=mixbuf(s,h,n);}
    }
    out->hash[4]=h;
}
static void inspect(C1State *s,Sample *out) {
    uint32_t stop,in[256],ep[4];
    uint64_t ex[256];
    c1_get(&stop,c1_find(s,"recv"),C1_STOP_OFF,4);
    c1_get(ep,c1_find(s,"tpep"),0,sizeof ep);
    if(stop || ep[0]!=s->step) c1_die("stop %u epoch %u want %lld",stop,ep[0],(long long)s->step);
    c1_get(in,c1_find(s,"recv"),C1_STOP_OFF+4096,sizeof in);
    c1_get(ex,c1_find(s,"tcom"),32*8,sizeof ex);
    uint32_t lo=in[0]; uint64_t hi=0;
    for(int b=0;b<256;b++){
        if(!in[b] || !ex[b]) c1_die("missing timestamp %d",b);
        if((int32_t)(in[b]-lo)<0) lo=in[b];
        if(ex[b]>hi) hi=ex[b];
    }
    uint32_t ticks=(uint32_t)hi-lo;
    if(!ticks || ticks>50000000) c1_die("timestamp span %u",ticks);
    out->gpu_us=ticks*.01;
    C1Buf *hist=c1_find(s,"mchist");
    for(int j=0;j<NFULL;j++){
        int32_t counts[TR][8];
        c1_get(counts,hist,layers[j]*33056+32768,sizeof counts);
        c1_get(out->anchor[j],hist,1520256+j*16448,TR*4);
        for(int r=0;r<TR;r++){
            if(!isfinite(out->anchor[j][r])) c1_die("anchor");
            if(counts[r][2]>0) out->slow[j]++;
            else if(counts[r][7]!=(j<3?42:32))
                c1_die("incomplete selection L%d row %d ctr2/6/7 %d %d %d",
                       layers[j],r,counts[r][2],counts[r][6],counts[r][7]);
        }
    }
}
#ifdef DRY
#include "standin.h"
#endif
static void run(int arm,int i,int guards,Sample *out){
    C1State *s=&states[arm][i];
    c1_reset(s,NULL);
    out->epoch=s->step-1;
    if(out->epoch<2) c1_die("bad epoch");
    c1_host_stop_set(s->outh,0);
    double start=seconds();
#ifndef DRY
    char err[256]={0};
    if(step1_start(0,&kernels[arm],&s->args,err,sizeof err)) c1_die("launch %s",err);
#endif
    c1_host_gate_arm(s->outh,(uint32_t)out->epoch);
#ifdef DRY
    simulate(s,arm);
#else
    for(;;){
        int rc=step1_poll(0,err,sizeof err);
        if(rc<0 || seconds()-start>5.){
            c1_host_stop_set(s->outh,1);
            c1_die("poll %s",err);
        }
        if(rc>0) break;
    }
#endif
    out->wall_us=(seconds()-start)*1e6;
    inspect(s,out);
    bits(s,guards,out,arm);
    if(guards && c1_guards(s)) c1_die("guard violation");
}
const Ops API={load,run};
