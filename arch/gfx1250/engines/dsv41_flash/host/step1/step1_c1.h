// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

#ifndef DSV41_STEP1_C1_H
#define DSV41_STEP1_C1_H
/* Interface of the step kernels: kernel arguments, pointer tables, outputs. TP4, six rows, FP4 index. */
#include <stddef.h>
#include <stdint.h>
enum {
 C1_ARG_BYTES=76, C1_FP_COUNT=81, C1_AT_COUNT=38, C1_L_COUNT=77,
 C1_ROWS=45, C1_TP_COUNT=27, C1_CTX_COUNT=30, C1_CNT_BYTES=23296,
 C1_HALF_BYTES=12582912, C1_STOP_OFF=25165824, C1_RECV_BYTES=29360128,
 C1_GROUPS=256, C1_THREADS=512, C1_CLUSTER=16, C1_LDS=315920, C1_PRIVATE=8,
 C1_T=48, C1_B=8, C1_ACTIVE=6, C1_MAX_KEYS=1048576, C1_BCOLS=65536,
 C1_OUT_SLOT_ROW=47, C1_OUT_BYTES=192, C1_VER_BYTES=96, C1_VER_OFF=384
};
/* 8-byte aligned storage, 76-byte payload. Do not rotate recv or add a rank field. */
typedef struct {
 uint64_t recv[4], cnt;
 float scale;
 uint32_t pad;
 uint64_t fp, tp;
 int32_t lo, hi, rot;
} C1Args;
typedef struct {
 uint64_t front[C1_FP_COUNT], attn[C1_AT_COUNT], layer[C1_ROWS][C1_L_COUNT];
} C1Fp;
typedef struct { uint64_t slot[C1_TP_COUNT]; } C1Tp;
typedef struct { uint64_t slot[C1_CTX_COUNT]; } C1Ctx;
typedef struct { int32_t out[2][8][6], verdict[2][3][8]; } C1Outputs;
#ifdef __cplusplus
#define C1_ASSERT(x) static_assert(x,#x)
#else
#define C1_ASSERT(x) _Static_assert(x,#x)
#endif
C1_ASSERT(offsetof(C1Args,cnt)==32 && offsetof(C1Args,scale)==40);
C1_ASSERT(offsetof(C1Args,fp)==48 && offsetof(C1Args,tp)==56);
C1_ASSERT(offsetof(C1Args,lo)==64 && offsetof(C1Args,hi)==68 && offsetof(C1Args,rot)+4==C1_ARG_BYTES);
C1_ASSERT(offsetof(C1Fp,attn)==648 && offsetof(C1Fp,layer)==952 && sizeof(C1Fp)==28672);
C1_ASSERT(sizeof(C1Tp)==216 && sizeof(C1Ctx)==240);
C1_ASSERT(offsetof(C1Outputs,verdict)==C1_VER_OFF && sizeof(C1Outputs)==576);
#undef C1_ASSERT
#endif
