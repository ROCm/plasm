/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
#include "ctx.h"
#include "c1_mem.h"
#include <glob.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
double seconds(void) {
    struct timespec ts;
    if(clock_gettime(CLOCK_MONOTONIC,&ts)) exit(2);
    return ts.tv_sec+ts.tv_nsec*1e-9;
}
static void fail(const char *why) {
    fprintf(stderr,"CTX_FAIL %s\n",why);
    exit(2);
}
#ifndef DRY
static long long evictions(void) {
    static char globpath[160];
    static glob_t counters;
    if(!counters.gl_pathc){
        snprintf(globpath,sizeof globpath,"/sys/class/kfd/kfd/proc/%d/stats_*/evicted_ms",getpid());
        if(glob(globpath,0,NULL,&counters) || !counters.gl_pathc) fail("missing eviction counters");
    }
    long long total=0;
    for(size_t i=0;i<counters.gl_pathc;i++){
        FILE *fp=fopen(counters.gl_pathv[i],"r");
        long long v;
        if(!fp || fscanf(fp,"%lld",&v)!=1 || v<0) fail("evicted_ms read");
        fclose(fp);
        total+=v;
    }
    return total;
}
#else
static long long evictions(void) {static int n; return getenv("TEST_EVICT") ? n++:0;}
#endif

void save_picks(void);
int main(int argc,char **argv){
#ifdef DRY
    const char *mode="--dry";
#else
    const char *mode="--run";
#endif
    /* First statement that runs: without an explicit mode argument nothing else happens. */
    if(argc!=4 || strcmp(argv[1],mode) || (strcmp(argv[2],"fwd") && strcmp(argv[2],"rev")) ||
       strlen(argv[3])!=1 || !strchr("01234",argv[3][0]) || getenv("C1_ROT")) return 64;
#ifndef DRY
    if (getenv("PLASM_KPROF")) fail("unset PLASM_KPROF");
    if (!getenv("PICK_FILE") || *getenv("PICK_FILE") != '/') fail("set an absolute PICK_FILE");
    if (!getenv("MODEL") || !*getenv("MODEL")) fail("set MODEL to the checkpoint directory");
    const char *gpu=getenv("ROCR_VISIBLE_DEVICES");
    if(!gpu || strlen(gpu)!=1 || !strchr("0123",*gpu) || getenv("HIP_VISIBLE_DEVICES"))
        fail("set ROCR_VISIBLE_DEVICES to one local GPU and unset HIP_VISIBLE_DEVICES");
#endif
    setvbuf(stdout,NULL,_IOLBF,0);
    int reverse=!strcmp(argv[2],"rev"), pair=argv[3][0]-'0';
    char err[256]={0};
    printf("BEGIN %s pid=%d order=%s pair=%d\n",mode,getpid(),argv[2],pair);
    if(step1_runtime_init_scratch(0,256,NULL,err,sizeof err)) fail(err);
    for(int a=0;a<NARM;a++){
        int arm=reverse?NARM-1-a:a;
        tp8.load(arm);
    }
    long long initial=evictions();
    printf("BASELINE evicted_ms=%lld\n",initial);
    /* Reverse the entire traversal every round. Two extra untimed rounds warm the anchors. */
    for(int rd=-2;rd<ROUNDS;rd++){
        int flip=(rd+2+reverse)%2;
        int rot=2*pair+5*((rd+2)/2);  /* Same offset in both directions of a pair. */
        for(int slot=0;slot<NCTX;slot++){
            int i=((flip?NCTX-1-slot:slot)+pair)%NCTX;
            for(int k=0;k<NARM;k++){
                int arm=((flip?NARM-1-k:k)+rot)%NARM;
                for(int q=0;q<REPS;q++){
                    Sample m={0};
                    int guards=(rd==-2 && q==0)||(rd==ROUNDS-1 && q==REPS-1);
                    tp8.run(arm,i,guards,&m);
                    long long delta=evictions()-initial;
                    printf("ROW %s %d %d %d %d %d %.2f %.2f %lld",labels[arm],lengths[i],
                           rd,q,rd>=0 && q>0,m.epoch,m.gpu_us,m.wall_us,delta);
                    for(int j=0;j<NFULL;j++) printf(" %u",m.slow[j]);
                    for(int j=0;j<NFULL;j++) for(int r=0;r<TR;r++) printf(" %.8g",m.anchor[j][r]);
                    for(int j=0;j<NHASH;j++) printf(" %016llx",(unsigned long long)m.hash[j]);
                    puts("");
                    if(delta!=0) fail("eviction during session");
                }
            }
            compare_logits(i,rd);
        }
    }
    if(evictions()!=initial) fail("last eviction check");
    save_picks();
    puts("CTX_OK");
    return 0;
}
