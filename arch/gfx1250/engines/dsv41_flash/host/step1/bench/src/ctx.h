/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
#ifndef CTX_H
#define CTX_H
#include <stdint.h>
/* "again" is the control object loaded a second time: its difference to the control is the noise of this test. */
enum { NCTX=2, NARM=5, NFULL=4, TR=6, ROUNDS=8, REPS=4, NHASH=5 };
static const int lengths[NCTX]={142000,700000};
static const int layers[NFULL]={2,8,14,20};
static const char *const labels[NARM]={"ctl","k7a","k9","k9a","again"};
static const char *const objects[NARM]={"ctl","k7a","k9","k9a","ctl"};
typedef struct {
    double gpu_us, wall_us;
    unsigned slow[NFULL];
    float anchor[NFULL][TR];
    uint64_t hash[NHASH];                /* logits, hidden, tokens, selected keys, written KV (KV: guard launches only, else 0) */
    int epoch;
} Sample;
typedef struct {
    void (*load)(int arm);
    void (*run)(int arm,int length,int guards,Sample *out);
} Ops;
extern const Ops tp8;
void compare_logits(int length,int rd);
double seconds(void);
#endif
