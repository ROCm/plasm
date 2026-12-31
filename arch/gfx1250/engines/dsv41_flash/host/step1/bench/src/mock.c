/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
/* A sparse, CPU-only stand-in. No HIP includes, linkage, weights or computation. */
#include "ctx.h"
#include "c1_mem.h"
#include <sys/mman.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
void *step1_mem_dev_typed(int g,size_t n,Step1MemType ty,void **host){
    (void)g;(void)ty;(void)host;
    void *p=mmap(NULL,n,PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS|MAP_NORESERVE,-1,0);
    return p==MAP_FAILED?NULL:p;
}
void *step1_mem_host(int g,size_t n){(void)g;return calloc(1,n);}
int step1_mem_zero(void *p,size_t n){if(n<=8192) memset(p,0,n);return 0;}
int step1_mem_put(void *p,const void *h,size_t n){if(n<=32768) memcpy(p,h,n);return 0;}
int step1_mem_get(void *h,const void *p,size_t n){memcpy(h,p,n);return 0;}
int step1_runtime_init_scratch(int g,uint32_t n,Step1ScratchInfo *info,char *e,size_t sz){
    (void)info;(void)e;(void)sz;return g!=0||n!=256;
}
int step1_load_ref_c1_a_target(int g,const char *path,Step1Kernel *k,char *e,size_t sz){
    (void)g;(void)k;(void)e;(void)sz;
    FILE *f=fopen(path,"rb");char magic[4];
    if(!f || fread(magic,1,4,f)!=4) return -1;
    fclose(f);return memcmp(magic,"\177ELF",4);
}
