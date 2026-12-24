// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// Runs the real kernel source on one CPU thread. Threads yield at each barrier and lane shuffle.
// Groups run in launch order, so a root finds its filters finished. up=true: in reverse, roots first (filters late). dead: a workgroup that never runs.
#pragma once
#include <cassert>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <ucontext.h>
#define DSV41_TEST_CPU
#define DSV41_SELECT96
#include "../../engines/dsv41_flash/kernels/k_dsv41_select1.cpp"
namespace emu {
ucontext_t scheduler,wi[THREADS];
alignas(64) unsigned char stacks[THREADS][65536];
U exchange[2][THREADS],phase,tid,group_id;
Dsv41Select96Args args; unsigned long barriers;
enum Event {RUNNING,SHUFFLE,BARRIER,DONE} event;
void pause_at(Event e){assert(event==RUNNING||event==e);event=e;int rc=swapcontext(&wi[tid],&scheduler);assert(!rc);}
void execute(){k_dsv41_select96(args.tasks,args.owner,args.count,0);assert(event==RUNNING||event==DONE);event=DONE;}
void run_group(U g,U salt){
    group_id=g; std::memset((void*)&local,0xa5,sizeof local);
    for(U i=0;i<THREADS;i++){getcontext(&wi[i]);wi[i].uc_stack.ss_sp=stacks[i];wi[i].uc_stack.ss_size=sizeof stacks[i];wi[i].uc_link=&scheduler;makecontext(&wi[i],execute,0);}
    for(phase=0;phase<5000;phase++){
        event=RUNNING;
        for(U i=0;i<THREADS;i++){tid=(i*(1+2*salt)+phase*(salt+1))&(THREADS-1);int rc=swapcontext(&scheduler,&wi[tid]);assert(!rc);}
        if(event==DONE)break;
        barriers++;
    }
    assert(event==DONE);
}
void run(const Dsv41Select96Args &a,U groups,U salt,bool up=false,U dead=~0u){
    args=a; for(U i=0;i<groups;i++) if((up?groups-1-i:i)!=dead) run_group(up?groups-1-i:i,salt);
}
}
static U workitem(){return emu::tid;}
static U groupid(){return emu::group_id;}
static void sync_threads(){emu::pause_at(emu::BARRIER);}
static U shuffle(U x,U lane){U b=emu::phase&1;emu::exchange[b][emu::tid]=x;emu::pause_at(emu::SHUFFLE);return emu::exchange[b][(emu::tid&~31u)+lane];}
