// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
#include "dsv41_kargs.h"
#include "dsv41_kargs_abi.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static Dsv41Plan p;
static Dsv41Arena a;
static Dsv41Bind b;
static Dsv41DraftInputs x;
static Dsv41WRef w[44][W_COUNT];
static _Alignas(64) unsigned char out[512*1024];
static uint32_t off[PL_MAX_LAUNCH], nb;
static unsigned tests,wq;
static const char *why;
#define V(id) ((uintptr_t)dsv41_buf_va(&a,&b,b.rank,(id)))
#define A(x) ((uintptr_t)(x))
#define D(type) type k;memcpy(&k,out+off[j],sizeof k);assert(sizeof(k)==dsv41_kernels[l->kernel].karg_size)
static int bind(void){
 return dsv41_kargs_build(&p,&a,&b,out,sizeof out,off,0,&nb,&why);
}
static int h64,dl;static unsigned h64s,dls;static unsigned h96s;static int h96;
static void run(int m,int n,int seed,int rank,unsigned flags,int pad){
 int r=n*5,max=pad?96:(seed||m>r?m:r);
 assert(!dsv41_arena_init(&a,max,dsv41_moe_tasks_bound(max)));
 assert(!dsv41_plan_step(&p,m,flags));
 unsigned first=p.n;
 assert(!dsv41_append_draft(&p,m,n,seed));
 b.rank=rank;x.batch=n;x.parity=(m+n+rank)&1;
 assert(!dsv41_plan_check(&p,&a,&why));
 if(bind()){fprintf(stderr,"m=%d n=%d seed=%d %s\n",m,n,seed,why);assert(0);}
 unsigned taps=0,ex=0,att=0,head=0,marks=0,mix=0,routers=0;
 assert(dsv41_kargs_bytes(&p)<sizeof out);
 for(unsigned j=0;j<p.n;j++){
  Dsv41Launch *l=p.l+j;
  int L=l->layer,d=j>=first;
  assert(off[j]%64==0);
  if(d) assert(L>=40 && L<=43);
  switch(l->kernel){
   case K_TAP:{ D(Dsv41DraftTap);
    assert(k.tap==taps++ && k.tap+37==l->layer && A(k.stream)==V(l->rd[0]));
    assert(A(k.x)==V(B_TAP_X) && A(k.xs)==V(B_TAP_X)+15360*max); break; }
   case K_EMBED:{ D(Dsv41Embed);
    assert(k.rank_mode==(unsigned)(rank+4*d)&&A(k.partial)==V(B_PARTIAL)&&A(k.ids)==V(d?B_DNEXT:B_TOKENS));break; }
   case K_HEAD16:case K_HEAD:case K_HEAD_WIDE:{ D(Dsv41TopHead);assert(l->kernel==K_HEAD_WIDE||!h96||l->M<=16);
    assert(A(k.top)==V(B_LOGIT_TOP)&&A(k.x)==V(B_XN)&&k.w==x.weights.head&&k.rank==(unsigned)rank);head++;break; }
   case K_HEAD64:{ D(Dsv41TopHead);
    assert(h64&&l->M<=16&&l->grid_wgs==505&&k.rows==l->M&&A(k.top)==V(B_LOGIT_TOP)&&A(k.x)==V(B_XN)&&k.rank==(unsigned)rank);
    assert(k.w==(h64>1?x.weights.head64:x.weights.head));head++;h64s++;break; }
   case K_HEAD96M:case K_HEAD96:{ D(Dsv41TopHead);
    assert(h96&&(l->kernel==K_HEAD96M?l->M>16&&l->M<=48:l->M>48&&l->M<=96)&&l->grid_wgs==505&&k.rows==l->M&&A(k.top)==V(B_LOGIT_TOP)&&A(k.x)==V(B_XN)&&k.rank==(unsigned)rank);
    assert(k.w==(h96>1?x.weights.head64:x.weights.head));head++;h96s++;break; }
   case K_BASE96M:case K_BASE96:{ D(Dsv41Head);
    assert(h96&&(l->kernel==K_BASE96M?l->M>16&&l->M<=48:l->M>48&&l->M<=96)&&l->grid_wgs==505&&k.rows==l->M&&A(k.logits)==V(B_DLOGITS)&&A(k.x)==V(B_XN));
    assert(k.w==(h96>1?x.weights.head64:x.weights.head));head++;h96s++;break; }
   case K_BASE64:{ D(Dsv41Head);
    assert(h64&&l->M<=16&&l->grid_wgs==505&&k.rows==l->M&&A(k.logits)==V(B_DLOGITS)&&A(k.x)==V(B_XN));
    assert(k.w==(h64>1?x.weights.head64:x.weights.head));head++;h64s++;break; }
   case K_TOP_EXCHANGE:{ D(Dsv41TopExchange);
    assert(k.column==ex && k.parity==(x.parity^(ex&1)) && k.rows==(unsigned)(d?n:m));
    for(int q=0;q<4;q++)assert(A(k.peer[q])==b.arena_va[q]+a.off[B_DTBOX]);
    assert(A(k.error)==V(B_DERR)&&A(k.out)==V(d?B_DNEXT:B_TOP_IDS));ex++;break; }
   case K_ADVANCE:{ D(Dsv41Advance);
    assert(A(k.runs)==V(B_DRUN)&&A(k.candidates)==V(B_TOKENS)&&A(k.target)==V(B_TOP_IDS));
    assert(A(k.swa_ids)==b.csr[0].indices_extend&&A(k.dest)==V(B_DDEST)&&A(k.accepted)==V(B_DKEEP));
    assert(A(k.extend_ids)+20*r<=V(B_DMAP)+a.size[B_DMAP]);break; }
   case K_DNORM:{ D(Dsv41DraftNorm);
    assert(A(k.input)==V(B_DPROJ)&&A(k.xs)==V(B_DX)+5120*max&&k.zero_src==(flags&1));break; }
   case K_DKV:{ D(Dsv41DraftKV);
    for(int q=0;q<3;q++)assert(A(k.kv[q])==x.kv[q]&&A(k.ks[q])==x.ks[q]);
    assert(A(k.input)==V(B_DKV)&&A(k.dest)==V(B_DDEST)&&A(k.rot)==V(B_DROPE)&&k.zero_src==(flags&1));break; }
   case K_DUAL_QKV:{ D(Dsv41DualQkvPrepArgs);
    assert(A(k.rot)==b.rot[L>=2&&L<40]&&A(k.pos)==V(d?B_DPOS:B_POS));
    if(d)assert(A(k.swa_pids)==V(B_DDIRECT)&&A(k.swa_kv_ptr)==V(B_DNOISE)&&A(k.swa_kv_sc_ptr)==V(B_DNOISE)+512*max);
    break; }
   case K_WQB_IN:{ D(WqbInKargs);
    assert(l->M<=16&&k.M==l->M&&k.N==8192&&A(k.in)==V(B_QKV_F)&&A(k.status)==V(B_LAMPORT_ERR));
    assert(A(k.q_norm)==w[L][W_QKV_NORMS].a&&A(k.kv_norm)==w[L][W_QKV_NORMS].b&&A(k.wp)==w[L][W_WQ_B].a&&A(k.ws)==w[L][W_WQ_B].b);
    assert(A(k.rot)==b.rot[L>=2&&L<40]&&A(k.pos)==V(d?B_DPOS:B_POS)&&A(k.row)==V(d?B_DDIRECT:B_SWA_PIDS));
    assert(A(k.q)==V(B_Q8)&&A(k.qs)==V(B_Q8)+8192*max&&A(k.qr_x)==(dsv41_layer_indexes(L)?V(B_QR_X):0)&&A(k.qr_xs)==(dsv41_layer_indexes(L)?V(B_QR_X)+1280*max:0));
    if(d)assert(A(k.kv)==V(B_DNOISE)&&A(k.kvs)==V(B_DNOISE)+512*max);
    wq++;break; }
   case K_Q_ROPE:{ D(Dsv41QRopePackArgs); assert(A(k.rot)==b.rot[L>=2&&L<40]&&A(k.pos)==V(d?B_DPOS:B_POS));break; }
   case K_INV_ROPE:{ D(Dsv41InvRopePackArgs); assert(A(k.rot)==b.rot[L>=2&&L<40]&&A(k.pos)==V(d?B_DPOS:B_POS));break; }
   case K_ATTN:if(d){ D(AttnKargs);
    assert(A(k.unified_kv_ptr)==x.kv[L-40]&&A(k.unified_kv_scale_ptr)==x.ks[L-40]);
    assert(A(k.kv_ptr)==V(B_DNOISE)&&A(k.kv_scale_ptr)==V(B_DNOISE)+512*max);
    assert(A(k.kv_indptr_prefix)==V(B_DMAP)&&A(k.kv_indptr_extend)==V(B_DMAP)+4*(r+1));
    assert(A(k.kv_indices_prefix)==V(B_DMAP)+8*(r+1)&&A(k.kv_indices_extend)==V(B_DMAP)+8*(r+1)+512*r);
    assert(k.N==r&&k.total_tokens==r&&k.total_pages==(int)x.capacity);att++;}break;
   case K_GEMM_M1:case K_GEMM_M2:case K_GEMM_M4:case K_GEMM_M6:{ D(GemmKargs);
    assert(A(k.wp)==w[L][l->wt].a&&A(k.ws)==w[L][l->wt].b);
    assert(k.out_bf16==(l->wt==W_ENG_WKV));
    if(l->epi==EPI_QROPE)assert(A(k.epi.rot)==b.rot[L>=2&&L<40]&&A(k.epi.pos)==V(d?B_DPOS:B_POS));
    assert(A(k.xs)==V(l->rd[0])+(unsigned)(max*k.ldx));
    assert((uint64_t)(k.out_bf16?2:4)*k.ldy*k.M<=a.size[l->wr[0]]);
    break; }
   case K_MOE_GU:{ D(Dsv41MoeGuArgs);
    unsigned q=(d?3:6)*l->M,e=d?128:384,u=q<e?q:e,t=u+(q-u)/16;
    assert(k.n_tasks_ptr==V(B_TASKS)+208*t && k.n_tasks==t);
    assert(k.out_mid_scale==V(B_MOE_ACT)+16ull*a.max_tasks*640);
    assert(k.w1_fp4==w[L][W_MOE_GU].a && k.w3_fp4==w[L][W_MOE_GU].c);break;}
   case K_MOE_DN:{ D(Dsv41MoeDnArgs);
    unsigned q=(d?3:6)*l->M,e=d?128:384,u=q<e?q:e,t=u+(q-u)/16;
    assert(k.n_tasks_ptr==V(B_TASKS)+208*t && k.n_tasks==t);
    assert(k.mid_scale==V(B_MOE_ACT)+16ull*a.max_tasks*640);
    assert(k.w2_fp4==w[L][W_MOE_DN].a);
    if((flags&4) && l->M<=16){   /* M > 16: mode 2 + K_AR_PUSH */
      assert(k.out_mode==3 && k.push_n_dst==4 && k.push_M==l->M && k.push_counters_ptr==V(B_COUNTERS)+512);
      assert(k.push_add2_ptr==V(B_SH_OUT)&&k.push_err_ptr==V(B_LAMPORT_ERR));
      for(int rank2=0;rank2<4;rank2++)assert(k.push_dst[rank2]==b.arena_va[rank2]+a.off[B_INBOX0+l->lamport_slot]+rank*10240ull*max);
    }else assert(k.out_mode==2);
    break;}
   case K_ROUTER:case K_ROUTER_M16:if(d){ D(Dsv41RouterArgs);
    int q=3*r,u=q<128?q:128,t=u+(q-u)/16;
    assert(k.E==128 && k.top_k==3 && k.max_tasks==t && A(k.n_tasks)==V(B_TASKS)+208*t);
    routers++;}break;
   case K_HC_SEAM:if(d){ D(Dsv41HcSeamArgs);
    int wt=mix==6?W_FINAL:mix%2?W_HC_FFN:W_HC_ATTN;
    assert(l->wt==wt&&A(k.norm_w)==w[L][wt].d&&L==40+(int)mix/2);mix++;}break;
   case K_BASE16:case K_BASE:case K_BASE_WIDE:{ D(Dsv41Head);assert(l->kernel==K_BASE_WIDE||!h96||l->M<=16);assert(A(k.logits)==V(B_DLOGITS)&&k.w==x.weights.head);head++;break;}
   case K_MARKOV:{ D(Dsv41Markov);assert(k.step==marks++ && A(k.ids)==V(B_DNEXT)&&A(k.logits)==V(B_DLOGITS));break;}
   case K_CONFIDENCE:{ D(Dsv41Confidence);assert(A(k.scores)==V(B_DCONF));break;}
   case K_DRAFT_LOOP:{ D(Dsv41DraftLoop);
    assert(dl&&!seed&&j+1==p.n&&l->grid_wgs==253&&k.batch==(unsigned)n&&k.rank==(unsigned)rank&&!marks);
    assert(A(k.ids)==V(B_DNEXT)&&A(k.logits)==V(B_DLOGITS)&&A(k.hidden)==V(B_XB)&&A(k.scores)==V(B_DCONF)&&A(k.error)==V(B_DERR));
    assert(k.e==x.weights.markov_embed&&k.w==x.weights.markov_head&&k.cw==x.weights.confidence);
    for(int q=0;q<4;q++)assert(A(k.peer[q])==b.arena_va[q]+a.off[B_DLOOP]);
    dls++;break; }
   default:break;
  }
 }
 assert(p.zero_at_init[B_DLOOP]==(dl!=0)&&a.size[B_DLOOP]==(dl?12288u:0u));
 assert(taps==3&&ex==(seed||dl?1:6)&&head==(seed?1:2)&&att==(seed?0:3)&&marks==(seed||dl?0:5)&&mix==(seed?0:7)&&routers==att);
 ++tests;
}
int main(void){
 if(getenv("DSV41_HEAD64")){h64=atoi(getenv("DSV41_HEAD64"));assert(!dsv41_kernels_use_head64(h64)&&dsv41_kernels_use_head64(4)&&dsv41_head64_mode()==h64);}
 if(getenv("DSV41_HEAD96")){h96=atoi(getenv("DSV41_HEAD96"));assert(!dsv41_kernels_use_head96(h96)&&dsv41_kernels_use_head96(4)&&dsv41_head96_mode()==h96);}
 if(getenv("DSV41_DRAFT_LOOP")){dl=atoi(getenv("DSV41_DRAFT_LOOP"));assert(!dsv41_kernels_use_draft_loop(dl)&&dsv41_kernels_use_draft_loop(3)&&dsv41_draft_loop_mode()==dl);}
 if(getenv("DSV41_WQB_IN")){dsv41_kernels_use_gemm_k8_mask(31);dsv41_kernels_use_wqb_in(1);}
 b.w=w;b.draft=&x;x.capacity=16384;
 b.rot[0]=0xa00000000;b.rot[1]=0xb00000000;
 for(int j=0;j<4;j++)b.arena_va[j]=0x100000000ull*(1+j);
 for(int j=1;j<B_COUNT;j++)b.ext[j]=0x1000000000ull*(1+j);
 for(int l=0;l<44;l++)for(int j=0;j<W_COUNT;j++){
  uint64_t v=0x30000000000ull+(uint64_t)(l*W_COUNT+j)*0x10000000;
  w[l][j]=(Dsv41WRef){v,v+64,v+128,v+192};
 }
 for(int i=0;i<3;i++){x.kv[i]=0xc00000000ull+0x2000000*i;x.ks[i]=x.kv[i]+0x1000000;}
 b.csr[0].indptr_extend=0x900000000;b.csr[0].indices_extend=0x900010000;
 x.weights=(Dsv41DraftWeights){(void*)0x10000,(void*)0x20000,(void*)0x30000,(void*)0x40000,(void*)0x50000,(void*)0x60000,(void*)0x70000,(void*)0x80000};
 for(unsigned f=0;f<8;f++)for(int q=0;q<4;q++){
    for(int n=1;n<=16;n++)for(int m=n;m<=6*n;m++)run(m,n,0,q,f,(q&1));
    for(int m=1;m<=96;m++)run(m,1,1,q,f,q&1);
 }
 run(1,1,0,3,3,0);
 for(unsigned j=0;j<p.n;j++){
  Dsv41Launch *l=p.l+j, orig=*l;
  if(l->kernel==K_ATTN){l->layer=l->wl=43;assert(bind());}
  if(l->kernel==K_MARKOV){l->round=5;assert(bind());}
  if(l->kernel==K_TOP_EXCHANGE){l->round=6;assert(bind());}
  if(l->kernel==K_TAP){l->layer=36;assert(bind());}
  *l=orig;
 }
 x.batch=2;assert(bind());x.batch=1;
 b.draft=0;assert(bind());b.draft=&x;
 p.n=PL_MAX_LAUNCH+1;assert(bind()&&!dsv41_kargs_bytes(&p));
 assert(!wq==!dsv41_wqb_in_enabled());
 printf("DRAFT_KARGS_OK %u plans all TP ranks, %u wqb_in launches\n",tests,wq);
 assert(!h96==!h96s&&!h64==!h64s&&!dl==!dls);
 if(dl){
  assert(!dsv41_arena_init(&a,96,dsv41_moe_tasks_bound(96)));b.rank=0;x.batch=1;
  for(int t=0;t<8;t++){   /* 0: accepted; every other case is refused */
   dsv41_plan_step(&p,6,7);dsv41_append_draft(&p,6,1,0);Dsv41Launch*l=p.l+p.n-1;assert(l->kernel==K_DRAFT_LOOP);
   if(t==1)l->grid_wgs=252;
   if(t==2)l->lds=8192;
   if(t==3)l->wr[0]=B_DTBOX;
   if(t==4)l->rd[2]=B_XN;
   if(t==5)p.l[p.n++]=*l;
   if(t==6)a.size[B_DLOOP]=64;
   if(t==7){a.size[B_DLOOP]=12288;dsv41_kernels_use_draft_loop(0);}
   assert(!dsv41_plan_check(&p,&a,&why)==!t);
  }
  dsv41_kernels_use_draft_loop(dl);printf("DRAFT_LOOP_PLAN_OK mode %d, %u launches\n",dl,dls);
 }
 if(h64>1){   /* no tiled copy: refused */
  x.weights.head64=0;dsv41_plan_step(&p,6,7);dsv41_append_draft(&p,6,1,0);b.rank=0;x.batch=1;assert(bind());
 }
 if(h96>1){   /* no tiled copy: refused */
  const unsigned short *t=x.weights.head64;
  for(int n=4;n<=16;n+=12){dsv41_plan_step(&p,6*n,7);dsv41_append_draft(&p,6*n,(unsigned)n,0);b.rank=0;x.batch=(unsigned)n;x.weights.head64=0;assert(bind());}
  x.weights.head64=t;
 }
 if(h96){   /* 0: accepted; every other case is refused */
  for(int m=42;m<=96;m+=54)for(int t=0;t<7;t++){
   dsv41_plan_step(&p,m,7);int at=-1;for(unsigned j=0;j<p.n;j++)if(p.l[j].kernel==K_HEAD96M||p.l[j].kernel==K_HEAD96)at=(int)j;
   assert(at>=0);Dsv41Launch*l=p.l+at;
   if(t==1)l->grid_wgs=2020;
   if(t==2)l->lds=24576;
   if(t==3)l->M=m==42?16:48;
   if(t==4)l->M=m==42?49:97;
   if(t==5)l->kernel=m==42?K_HEAD96:K_HEAD96M;
   if(t==6)dsv41_kernels_use_head96(0);
   assert(!dsv41_plan_check(&p,0,&why)==!t);dsv41_kernels_use_head96(h96);
  }
  printf("HEAD96_PLAN_OK mode %d, %u launches\n",h96,h96s);
 }
 if(h64){
  dsv41_plan_step(&p,6,7);int at=-1;for(unsigned j=0;j<p.n;j++)if(p.l[j].kernel==K_HEAD64)at=(int)j;
  assert(at>=0&&!dsv41_plan_check(&p,0,&why));p.l[at].grid_wgs=2020;assert(dsv41_plan_check(&p,0,&why)==at+1);
  printf("HEAD64_PLAN_OK mode %d, %u launches\n",h64,h64s);
 }
 return 0;
}
