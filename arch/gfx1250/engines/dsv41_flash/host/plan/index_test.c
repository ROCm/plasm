// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
#include "dsv41_index_step.h"
#include "dsv41_kargs_abi.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
enum { LIM=1<<20, NT=16*(LIM/64+LIM/128+256) };
static _Alignas(64) Dsv41IndexBound bound;
static _Alignas(64) Dsv41IndexTile tiles[NT];
static Dsv41IndexSetup in;
static Dsv41IndexRun runs[16];
static Dsv41TailState states[16];
static uint32_t grid[PL_MAX_LAUNCH];
static unsigned ids[16][65536];
static Dsv41Plan p,base;
static Dsv41Arena a;
static Dsv41Bind b;
static Dsv41DraftInputs x;
static Dsv41WRef w[44][W_COUNT];
static _Alignas(64) unsigned char out[512*1024];
static uint32_t off[PL_MAX_LAUNCH],nb,checks,zero_skips,ones,many;
static const char *why;
static float *rot;
#define V(id) ((uintptr_t)dsv41_buf_va(&a,&b,b.rank,(id)))
#define A(x) ((uintptr_t)(x))
#define D(type) type k;memcpy(&k,out+off[j],sizeof k);assert(sizeof(k)==dsv41_kernels[l->kernel].karg_size)
static int bind(void){return dsv41_kargs_build(&p,&a,&b,out,sizeof out,off,grid,&nb,&why);}
static void setup(void){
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
 x.weights=(Dsv41DraftWeights){(void*)0x10000,(void*)0x20000,(void*)0x30000,(void*)0x40000,(void*)0x50000,(void*)0x60000,(void *)0x70000, 0};
 rot=calloc(LIM,64*sizeof(float));assert(rot);
 in.rot=rot;in.rot_rows=LIM;in.pages=16*65536;in.runs=runs;in.tiles=tiles;
 in.states=states;in.slots=64;
 for(unsigned q=0;q<3;q++){
   Dsv41Pool *pl=&b.pool[2+6*q];
   pl->prev_v=0x16000000000ull+q*0x200000;
   pl->prev_g=pl->prev_v+0x100000;
 }
 in.candidates=(void*)0x500000000000ull;
 for(unsigned j=0;j<4;j++){
   in.index_k[j]=0x330000000000ull+j*0x100000000ull;
   in.index_ks[j]=in.index_k[j]+0x80000000;
 }
 for(unsigned q=0;q<16;q++){
   for(unsigned t=0;t<65536;t++)ids[q][t]=(65535-t)*16+q;
   runs[q]=(Dsv41IndexRun){ids[q],(void*)(0x660000000000ull+q*0x100000),65536,0,1,0,0,0};
 }
 for(unsigned cls=1;cls<3;cls++){
    b.csr[cls].indptr_extend=b.csr[0].indptr_extend;
    b.csr[cls].indices_extend=b.csr[0].indices_extend;
    b.csr[cls].total_tokens=8192;
 }
}
static unsigned layers[8]={2,8,14,20,24,28,32,36};
static void cases(unsigned n,unsigned pos,unsigned width,unsigned mixed,unsigned rank,unsigned flags){
 unsigned m=0;
 in.count=n;
 for(unsigned q=0;q<n;q++){
   unsigned len=mixed?1+q%6:width;
   unsigned start=mixed?(q%3==0?0:q%3==1?1021:pos):pos;
   states[q]=(Dsv41TailState){4*q,4,start%2?4*q+2:DSV41_NO_TAIL,width<=6};
   runs[q].first_position=start;runs[q].rows=len;m+=len;
   for(unsigned t=start?start-1:0;t<start+len;t++){
     rot[64*t]=(float)t;rot[64*t+63]=(float)(t+1);
   }
 }
 unsigned max=(rank&1)?96:m<5*n?5*n:m;
 b.rank=(int)rank;x.batch=n;b.index=0;
 assert(!dsv41_arena_init(&a,max,dsv41_moe_tasks_bound(max)));
 assert(!dsv41_plan_step(&base,m,flags));
 assert(!dsv41_append_draft(&base,m,n,width>6));
 in.tile_count=0;in.words=0;in.candidate_count=0;
 for(unsigned f=0;f<3;f++){
   Dsv41IndexSize z;assert(!dsv41_index_size(runs,n,f,&z));
   in.tile_count+=z.tiles;
   if(in.words<z.words)in.words=z.words;
   if(in.candidate_count<z.candidates)in.candidate_count=z.candidates;
 }
 assert(in.tile_count<=NT);
 if(dsv41_index_step(&base,&p,&a,&b,&in,&bound)){
   fprintf(stderr,"index fail n%u pos%u w%u mx%u r%u f%u\n",n,pos,width,mixed,rank,flags);abort();
 }
 assert(!dsv41_plan_check(&p,&a,&why)&&!bind());
 assert(b.index==&bound);
 unsigned mask[8]={0},attn=0;
 for(unsigned j=0;j<p.n;j++){
  Dsv41Launch *l=p.l+j;
  unsigned L=l->layer;
  if(l->kernel==K_CSA2){
    D(Dsv41Csa2CompressArgs);
    Dsv41CompressionPlan *t=&bound.compression[L==20];
    assert(k.n_emit==t->n_emit&&k.n_tails==t->n_tails&&grid[j]==t->n_emit+t->n_tails);
    assert(k.n_emit==bound.plans[L==20].size.appends);
    if(k.n_emit)assert(k.emit_table==t->emit);
    if(k.n_tails)assert(k.tail_table==t->tails&&k.prev_v_out==k.prev_v_in&&k.prev_g_in==k.prev_g_out);
    assert(A(k.v_in)==V(B_COMP_VG)&&A(k.g_in)==(L==20?0:V(B_COMP_VG)+2048*max));
  }else assert(dsv41_kargs_built(&b,l->kernel) ? l->grid_wgs==grid[j] : grid[j]==0);
  if(l->kernel==K_ATTN&&L>=2&&L<40){
    D(AttnKargs);
    unsigned f=L>=20;
    assert(A(k.kv_indices_prefix)==V(B_TOPK)&&k.kv_indptr_prefix==bound.plans[f].prefix_ptr);
    assert(A(k.kv_indices_extend)==b.csr[0].indices_extend&&k.total_tokens==8192);
    assert(k.total_pages==(int)(in.pages*(f?16:8)));attn++;
  }
  if(l->kernel!=K_INDEX_KEY&&l->kernel!=K_INDEX_IQW&&l->kernel!=K_INDEX_H32&&l->kernel!=K_SELECT&&l->kernel!=K_SELECT1&&l->kernel!=K_SELECT96)continue;
  unsigned ix=0;
  while(ix<8&&layers[ix]!=L)ix++;
  assert(ix<8&&l->grid_wgs>0&&l->M==m);
  unsigned f=ix<3?0:ix==3?1:2,owner=ix<3?ix:3;
  Dsv41IndexPlan *ip=&bound.plans[f];Dsv41IndexProjections *proj=&bound.proj[ix];
  unsigned g=l->grid_wgs;
  if(l->kernel==K_INDEX_KEY){
    D(uint64_t);assert(k==A(proj->keys)&&g==(ip->size.appends+7)/8&&ix<4);
    for(unsigned u=0;u<g;u++){
      Dsv41IndexKey *a0=proj->keys+u;
      assert(A(a0->key)==in.index_k[owner]&&A(a0->scale)==in.index_ks[owner]&&A(a0->w)==w[L][W_INDEX_K].a);
      assert(A(a0->latent)==V(B_LATENT)+8192*u&&a0->dest==ip->dest+8*u);
      for(unsigned t=0;t<a0->rows;t++)assert(a0->rot[64*t]==ip->origin[8*u+t]);
    }
    mask[ix]|=1;
  }else if(l->kernel==K_INDEX_IQW){
    /* the last writer of qr_x is this layer's prep launch, before this one */
    unsigned pw=j;while(pw&&!(p.l[pw-1].layer==L&&(p.l[pw-1].kernel==K_DUAL_QKV||p.l[pw-1].kernel==K_WQB_IN)))pw--;
    assert(pw&&(p.l[pw-1].kernel==K_WQB_IN)==(dsv41_wqb_in_enabled()&&m<=16&&(p.flags&PL_FUSE_EPI)));
    unsigned wr=0;for(int z=0;z<p.l[pw-1].n_wr;z++)wr|=p.l[pw-1].wr[z]==B_QR_X;assert(wr);
    D(uint64_t);assert(k==A(proj->queries)&&g%160==0&&g<=960);
    for(unsigned u=0;u<g/160;u++){
      Dsv41IndexQW *q=proj->queries+u;
      unsigned t=(A(q->query.x)-V(B_QR_X))/1280;
      assert(t<m&&A(q->query.xs)==V(B_QR_X)+1280*max+40*t);
      assert(A(q->query.q)==V(B_IDX_Q)+2048*t&&A(q->query.qs)==V(B_IDX_Q)+2048*max+128*t);
      assert(A(q->query.w)==w[L][W_INDEX_Q].a&&A(q->w)==w[L][W_INDEX_Q].c);
      assert(A(q->x)==V(B_XN)+10240*t&&A(q->out)==V(B_IDX_W)+128*t);
    }
    mask[ix]|=2;
  }else if(l->kernel==K_INDEX_H32){
    D(Dsv41ScoreArgs);
    assert(g==ip->score_count*(1u<<k.tile_shift));
    Dsv41ScoreRecord *rr=(void*)(uintptr_t)k.records;
    for(unsigned u=0;u<ip->score_count;u++){
      assert(rr[u].key==in.index_k[owner]&&rr[u].key_scale==in.index_ks[owner]);
      assert(rr[u].scores>=V(B_IDX_SCORE)&&rr[u].scores+rr[u].rows*rr[u].row_stride<=V(B_IDX_SCORE)+4ull*in.words);
      if(rr[u].blocks)assert(f==2&&rr[u].blocks>=A(in.candidates)&&rr[u].blocks<A(in.candidates+in.candidate_count));
    }
    mask[ix]|=4;
  }else if(l->kernel==K_SELECT96){
    /* one task per root on the leaf scores. Every workgroup of every task is named once, a root after its filters */
    D(Dsv41Select96Args);
    static unsigned char seen[DSV41_SELECT96_TASKS][DSV41_SELECT1_GROUPS];
    const unsigned roots=ip->select_count[2];
    assert(k.tasks==bound.many[f]&&k.owner==bound.owner[f]&&k.count==roots&&m>=8&&m<=96&&roots&&roots<=DSV41_SELECT96_TASKS);
    assert(bound.many_groups[f]==g&&g<=DSV41_SELECT96_WGS&&!bound.one_groups[f]);
    memset(seen,0,sizeof seen);
    for(unsigned u=0;u<g;u++){
      const unsigned t=k.owner[u]>>8,q=k.owner[u]&255;
      assert(t<roots&&q<k.tasks[t].groups&&!seen[t][q]);
      if(!q)for(unsigned z=1;z<k.tasks[t].groups;z++)assert(seen[t][z]);
      seen[t][q]=1;
    }
    unsigned sum=0;
    for(unsigned u=0;u<roots;u++){
      const Dsv41Select1Task *t=k.tasks+u;
      const Dsv41SelectTask *o=ip->tasks[2]+u;
      sum+=t->groups;
      assert(seen[u][0]&&t->n>t->k&&t->k==o->k&&t->mapped_out==o->mapped_out&&t->ids_out==o->ids_out&&t->pids==o->pids);
      assert(A(t->sync)==V(B_SEL_SYNC)+8ull*DSV41_SELECT1_SYNC*u&&A(t->pairs)==V(B_SEL_PAIRS)+8ull*DSV41_SELECT96_PAIRS*u);
      assert((t->groups<<t->cap_shift)<=DSV41_SELECT96_PAIRS&&t->groups+1<=DSV41_SELECT1_SYNC);
      assert((unsigned long long)t->groups*t->quads*1024>=((t->n+7u)&~7u)-0ull);
      const Dsv41SelectTask *leaf=o;   /* walk back to the scores of the index launch */
      for(int z=1;z>=0;z--)for(unsigned r=0;r<ip->select_count[z];r++)if(ip->tasks[z][r].values_out==leaf->scores){leaf=ip->tasks[z]+r;break;}
      assert(t->scores==leaf->scores&&t->n==leaf->n&&(t->ids?leaf->flags&DSV41_SELECT_LIFT&&t->ids==leaf->ids:!(leaf->flags&DSV41_SELECT_LIFT)));
      assert(A(t->scores)>=V(B_IDX_SCORE)&&A(t->scores)+4ull*t->n<=V(B_IDX_SCORE)+4ull*in.words);
    }
    assert(sum==g);
    mask[ix]|=64;many++;
  }else if(l->kernel==K_SELECT1){
    /* one task per root, with its outputs and page table, on the leaf scores; groups and scratch do not overlap */
    D(Dsv41Select1Args);
    const unsigned roots=ip->select_count[2];
    assert(k.tasks==bound.one[f]&&m<=7&&roots&&roots<=DSV41_SELECT1_TASKS&&k.count_a<=roots&&g<=DSV41_SELECT1_WGS);
    assert(g==k.count_a*k.groups_a+(roots-k.count_a)*k.groups_b&&bound.one_groups[f]==g);
    unsigned used=0;
    for(unsigned u=0;u<roots;u++){
      const Dsv41Select1Task *t=k.tasks+u;
      assert(t->groups==(u<k.count_a?k.groups_a:k.groups_b)&&(t->k==512)==(u<k.count_a)&&t->n>t->k);
      assert(A(t->sync)==V(B_SEL_SYNC)+8ull*DSV41_SELECT1_SYNC*u&&A(t->pairs)==V(B_SEL_PAIRS)+8ull*DSV41_SELECT1_PAIRS*u);
      assert((t->groups<<t->cap_shift)<=DSV41_SELECT1_PAIRS&&t->groups+1<=DSV41_SELECT1_SYNC);
      assert(A(t->scores)>=V(B_IDX_SCORE)&&A(t->scores)+4ull*t->n<=V(B_IDX_SCORE)+4ull*in.words);
      for(unsigned r=0;r<roots;r++){
        const Dsv41SelectTask *o=ip->tasks[2]+r;
        if(o->mapped_out!=t->mapped_out)continue;
        assert(!(used>>r&1)&&o->k==t->k&&o->ids_out==t->ids_out&&o->pids==t->pids);
        used|=1u<<r;
      }
    }
    assert(used==(1u<<roots)-1);
    mask[ix]|=64;ones++;
  }else{
    D(Dsv41SelectArgs);
    assert(l->round<=2&&k.tasks==ip->tasks[l->round]);
    assert(g==ip->select_count[l->round]*(1u<<k.shift));
    mask[ix]|=8u<<l->round;
  }
 }
 assert(attn==38);
 for(unsigned ix=0;ix<8;ix++){
   Dsv41IndexPlan *ip=&bound.plans[ix<3?0:ix==3?1:2];
   unsigned want=(!!ip->size.appends)|(ip->size.scored?6u:0u);
   if(bound.one_groups[ix<3?0:ix==3?1:2]||bound.many_groups[ix<3?0:ix==3?1:2])want|=64;
   else for(unsigned lev=0;lev<3;lev++)if(ip->select_count[lev])want|=8u<<lev;
   assert(mask[ix]==want);
   if(!want)zero_skips++;
   unsigned row=0,pre=0,app=0;
   for(unsigned i=0;i<n;i++)for(unsigned t=0;t<runs[i].rows;t++,row++){
      unsigned position=runs[i].first_position+t,live=(position+1)/(ix<3?2:1);
      assert(bound.q_rot[row][0]==position&&bound.q_rot[row][63]==position+1);
      assert(ip->ends[row]==live&&ip->prefix_ptr[row]==(int)pre);
      pre+=live<512?live:512;
      if(ix<4&&(ix==3||position%2)){
        unsigned gid=ids[i][position/16]*(ix<3?8:16)+(position%16)/(ix<3?2:1);
        assert(ip->dest[app++]==gid);
      }
   }
   assert(ip->prefix_ptr[m]==(int)pre&&app==ip->size.appends);
 }
 checks++;
}
int main(void){
 if(getenv("DSV41_WQB_IN")){dsv41_kernels_use_gemm_k8_mask(31);dsv41_kernels_use_wqb_in(1);}
 if(getenv("DSV41_SELECT1"))dsv41_kernels_use_select1(1);
 if(getenv("DSV41_SELECT96"))dsv41_kernels_use_select96(1);
 setup();
 unsigned pos[]={0,1,509,511,512,513,1022,1023,1024,8191,8192,16381,16383,16384,16385,65537,131070,LIM-6};
 for(unsigned i=0;i<sizeof pos/sizeof *pos;i++){
   for(unsigned r=0;r<4;r++)cases(1,pos[i],r+1,0,r,i%8);
   cases(16,pos[i],6,1,i%4,i%8);
 }
 for(unsigned m=7;m<=96;m++)cases(1,16385-m,m,0,m%4,m%8);
 cases(1,LIM-96,96,0,1,7);
 cases(16,LIM-6,6,0,3,7);
 assert(zero_skips);
 assert(dsv41_index_step(&base,&base,&a,&b,&in,&bound));
 unsigned words=in.words;in.words--;assert(dsv41_index_step(&base,&p,&a,&b,&in,&bound));in.words=words;
 in.tile_count--;assert(dsv41_index_step(&base,&p,&a,&b,&in,&bound));in.tile_count++;
 in.candidate_count--;assert(dsv41_index_step(&base,&p,&a,&b,&in,&bound));in.candidate_count++;
 in.rot_rows--;assert(dsv41_index_step(&base,&p,&a,&b,&in,&bound));in.rot_rows++;
 ids[0][0]=in.pages;assert(dsv41_index_step(&base,&p,&a,&b,&in,&bound));ids[0][0]=65535*16;
 assert(!dsv41_index_step(&base,&p,&a,&b,&in,&bound));
 for(unsigned j=0;j<p.n;j++)if(p.l[j].kernel==K_SELECT){
   p.l[j].round=3;assert(bind());break;
 }
 if(dsv41_select96_enabled()){
   assert(many>200);
   for(unsigned q=0;q<4;q++){cases(16,17000+41000*q,6,0,q,7);cases(16,142016,6,0,q,5);cases(7,142016,6,0,q,7);cases(2,65537,6,0,q,7);}
   unsigned at=p.n;
   for(unsigned j=0;j<p.n;j++)if(p.l[j].kernel==K_SELECT96&&p.l[j].layer==20)at=j;
   assert(at<p.n&&!dsv41_plan_check(&p,&a,&why)&&!bind());
   Dsv41Launch keep=p.l[at];
#define BAD96(edit,msg) do{Dsv41Launch *l=p.l+at;edit;assert(dsv41_plan_check(&p,&a,&why)&&!strcmp(why,msg));p.l[at]=keep;}while(0)
   BAD96(l->grid_wgs=4097,"select96 rows, block, LDS, grid or cluster differs from blob");
   BAD96(l->lds=0,"select96 rows, block, LDS, grid or cluster differs from blob");
   BAD96(l->cluster=8,"select96 rows, block, LDS, grid or cluster differs from blob");
   BAD96(l->M=7,"select96 rows, block, LDS, grid or cluster differs from blob");
   BAD96(l->epi_zero=0,"select1 layer or zero flags");
   BAD96(l->layer=25,"select1 layer or zero flags");
   BAD96(l->n_wr=3,"select1 buffers");
   BAD96(l->wr[1]=B_IDX_MERGE0,"select1 buffers");
   BAD96(l->kernel=K_SELECT,"select1 buffer used by another kernel");
   p.l[at].grid_wgs--;assert(bind());p.l[at]=keep;
   const uint64_t sy=a.size[B_SEL_SYNC];a.size[B_SEL_SYNC]=PL_SEL1_SYNC;
   assert(dsv41_plan_check(&p,&a,&why)&&!strcmp(why,"select96 buffers not in the arena"));a.size[B_SEL_SYNC]=sy;
   dsv41_kernels_use_select96(0);assert(dsv41_plan_check(&p,&a,&why)&&!strcmp(why,"select96 launch with the switch off"));dsv41_kernels_use_select96(1);
   printf("SELECT96_PLAN_OK %u single launches\n",many);
 }else assert(!many);
 if(dsv41_select1_enabled()){
   assert(ones>200);
   cases(1,65537,6,0,1,7);
   unsigned at=p.n;
   for(unsigned j=0;j<p.n;j++)if(p.l[j].kernel==K_SELECT1&&p.l[j].layer==24)at=j;
   assert(at<p.n&&!dsv41_plan_check(&p,&a,&why)&&!bind());
   Dsv41Launch keep=p.l[at];
#define BAD(edit,msg) do{Dsv41Launch *l=p.l+at;edit;assert(dsv41_plan_check(&p,&a,&why)&&!strcmp(why,msg));p.l[at]=keep;}while(0)
   BAD(l->grid_wgs=253,"select1 block, LDS, grid or cluster differs from blob");
   BAD(l->lds=0,"select1 block, LDS, grid or cluster differs from blob");
   BAD(l->cluster=8,"select1 block, LDS, grid or cluster differs from blob");
   BAD(l->epi_zero=0,"select1 layer or zero flags");
   BAD(l->layer=25,"select1 layer or zero flags");
   BAD(l->n_rd=1,"select1 buffers");
   BAD(l->wr[1]=B_IDX_MERGE0,"select1 buffers");
   BAD(l->kernel=K_SELECT,"select1 buffer used by another kernel");
   p.l[at].grid_wgs--;assert(bind());p.l[at]=keep;
   dsv41_kernels_use_select1(0);assert(dsv41_plan_check(&p,&a,&why)&&!strcmp(why,"select1 launch with the switch off"));dsv41_kernels_use_select1(1);
   printf("SELECT1_PLAN_OK %u single launches\n",ones);
 }else assert(!ones);
 free(rot);
 printf("E3_INDEX_OK %u shapes M1..96 ctx1..1048576, %u empty phases skipped, bound=%zu B\n",checks,zero_skips,sizeof bound);
 return 0;
}
