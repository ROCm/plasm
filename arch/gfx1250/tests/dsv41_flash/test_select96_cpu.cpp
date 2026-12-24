// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// Kernel source on the CPU against a plain stable sort. Usage: test_select96_cpu SEED CASES
#define DSV41_SELECT1_POLL 4u
#include "select96_emu.h"
#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <numeric>
#include <random>
#include <vector>
static U bits(float f){U u;memcpy(&u,&f,4);return u;} static float val(U u){float f;memcpy(&f,&u,4);return f;}
static const char *names[]={"normal","tied","clustered","runs","stride","constant","ramp_up","ramp_dn","neg","minus_inf","zeros","wide","denormal","bin_edge"};

// One launch holds tasks of all four kinds and of different lengths. Every task is checked against the sort.
int main(int c,char**v){
    // The slow scan hides a broken filter: allowed only for keys with many equal scores.
    U seed=c>1?atoi(v[1]):1,cases=c>2?atoi(v[2]):30; std::mt19937 rng(seed); std::normal_distribution<float> N(.3f,1.25f);
    U full=0,total=0,by[14][2]={},gmin=99,gmax=0,most=0; const U pages=32768;   // ratio-2 rows of up to 200,000 keys
    std::vector<U> pids(pages); std::iota(pids.begin(),pids.end(),0); std::shuffle(pids.begin(),pids.end(),rng);
    for(U it=0;it<cases;it++){
        const U rows=8; struct Row{U kind,mode,n,k;std::vector<U> mem,ids,out,lid;U*s;}; std::vector<Row> R(rows);
        std::vector<Dsv41Select1Task> t(rows); std::vector<W> sync(rows*DSV41_SELECT1_SYNC),pairs(rows*(W)DSV41_SELECT96_PAIRS,0x5555555555555555ull); std::vector<U> owner;
        for(U r=0;r<rows;r++){
            Row&q=R[r]; q.kind=(r+it)%4; q.mode=(it*rows+r)/4%14; const U k=q.k=q.kind==2?2048:512;
            U n; switch(q.kind){case 0:n=it%3?71000+rng()%64:513+rng()%200000;break;case 1:n=it%3?142000+rng()%64:16385+rng()%229000;break;case 2:n=it%3?17750+rng()%64:2049+rng()%28000;break;default:n=it%3?16377+rng()%8:513+rng()%16000;}
            q.n=n; q.mem.assign(n+16,0); q.s=q.mem.data(); while((uintptr_t)q.s&15)q.s++;
            q.out.assign(k+32,0xdeadbeef);q.lid.assign(k+32,0xdeadbeef);q.ids.resize(30000);U id=0;for(auto&x:q.ids){id+=1+rng()%3;x=id;}
            const U hg=rng()%7,hn=1+rng()%3; float ar=0;
            for(U j=0;j<n;j++){float x=N(rng);
                switch(q.mode){case 1:x=std::round(x*8)/8;break;case 2:ar=.98f*ar+.2f*(N(rng)-.3f);x=.3f+ar+.25f*(x-.3f);break;
                case 3:x=x*.1f+((j/300)%23==5?5.f:0);break;case 4:x=x*.1f+((j/8%7+7-hg)%7<hn?5.f:0);break;case 5:x=1.5f;break;case 6:x=j*1e-3f;break;case 7:x=-float(j);break;
                case 8:x=-std::fabs(x)-1;break;case 9:x=rng()%50?-INFINITY:x;break;case 10:x=rng()&1?0.f:-0.f;break;case 11:x=std::ldexp(x,int(rng()%120)-60);break;case 12:x=val((rng()&0x807fffff));break;
                case 13:{const U z=rng()%n; x=z<4?val(0x40800000u):z<460?val(0x40800000u-rng()%(20*0x20000u)):z<860?val(0x40800000u-20*0x20000u+1):-1-std::fabs(x);}break;}   // with two groups the last winners equal the filter bound
                if(q.kind!=2&&!std::isfinite(x)&&q.mode!=9)x=0;
                q.s[j]=bits(x);}
            for(U j=n;j<((n+3)&~3u);j++)q.s[j]=0x7fc00000;         // quad padding: NaN must be ignored
            Dsv41Select1Task&a=t[r]; a={}; a.scores=q.s;a.ids=q.kind==3?q.ids.data():nullptr;a.ids_out=q.kind==2?&q.lid[16]:nullptr;a.mapped_out=&q.out[16];a.pids=pids.data();
            a.sync=&sync[r*DSV41_SELECT1_SYNC];a.pairs=&pairs[r*(W)DSV41_SELECT96_PAIRS];a.n=n;a.k=k;a.flags=q.kind==0?12u:q.kind==1?4u:q.kind==2?1u:6u;
            if(dsv41_select96_shape(&a)){fprintf(stderr,"shape kind %u n %u\n",q.kind,n);return 1;}
            gmin=std::min(gmin,a.groups);gmax=std::max(gmax,a.groups);
            for(U g=1;g<a.groups;g++)owner.push_back(r<<8|g);owner.push_back(r<<8);
        }
        most=std::max<U>(most,owner.size());
        const Dsv41Select96Args a{t.data(),owner.data(),rows,0}; const bool lost=it%11==10; const U dead=it%11==9?0:~0u, dead_row=owner[0]>>8;   // group 0 of the launch is a filter
        for(U rep=0;rep<2;rep++){
            for(auto&q:R){std::fill(q.out.begin(),q.out.end(),0xdeadbeef);std::fill(q.lid.begin(),q.lid.end(),0xdeadbeef);}
            emu::run(a,owner.size(),rng()%7,lost&&!rep,rep?~0u:dead);
            for(U r=0;r<rows;r++){ const Row&q=R[r]; const U n=q.n,k=q.k,kind=q.kind;
                auto key=[&](U i){return kind==2&&i==n-1?INFINITY:val(q.s[i]);};
                std::vector<U> o(n);std::iota(o.begin(),o.end(),0);std::partial_sort(o.begin(),o.begin()+k,o.end(),[&](U i,U j){float x=key(i),y=key(j);return x>y||(x==y&&i<j);});std::sort(o.begin(),o.begin()+k);
                const U s=kind==0?3:kind==2?1:4;
                for(U j=0;j<k;j++){U id=kind==3?8*q.ids[o[j]/8]+o[j]%8:o[j],m=(pids[id>>s]<<s)+(id&((1u<<s)-1));
                    if(q.out[16+j]!=m||(kind==2&&q.lid[16+j]!=o[j])){fprintf(stderr,"MISMATCH it %u kind %u mode %s n %u row %u out %u\n",it,kind,names[q.mode],n,r,j);return 1;}}
                for(U j=0;j<16;j++)if(q.out[j]!=0xdeadbeef||q.out[16+k+j]!=0xdeadbeef){fprintf(stderr,"overrun\n");return 1;}
                const W*z=&sync[r*DSV41_SELECT1_SYNC]; const U f=U(z[0]>>32),p=U(z[0])&1;
                if(dead==0&&r==dead_row){if(!p||f!=rep+1){fprintf(stderr,"dead not seen %u %u\n",p,f);return 1;}}
                else if(!lost){for(U g=1;g<DSV41_SELECT1_SYNC;g++)if(z[g]){fprintf(stderr,"sync not cleared\n");return 1;} if(p){fprintf(stderr,"poison\n");return 1;}}
                else if(!p||f!=rep+1){fprintf(stderr,"lost not seen %u %u\n",p,f);return 1;}
                if(rep){total++;if(f&&!lost&&!(dead==0&&r==dead_row)){full++;by[q.mode][1]++;if(q.mode!=4&&q.mode!=5&&q.mode!=9&&q.mode!=10){fprintf(stderr,"full scan in mode %s\n",names[q.mode]);return 1;}}else by[q.mode][0]++;}
            }
            for(U r=0;r<rows;r++)for(U i=t[r].groups<<t[r].cap_shift;i<DSV41_SELECT96_PAIRS;i++)if(t[r].pairs[i]!=0x5555555555555555ull){fprintf(stderr,"scratch overrun\n");return 1;}
        }
    }
    printf("EMU96_OK seed %u rows %u groups per task %u..%u, per launch up to %u, full-scan rows %u |",seed,total,gmin,gmax,most,full);for(U m=0;m<14;m++)printf(" %s %u/%u",names[m],by[m][1],by[m][0]+by[m][1]);puts("");
}
