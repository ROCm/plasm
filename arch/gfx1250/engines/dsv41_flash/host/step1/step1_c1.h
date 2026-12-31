// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

#ifndef DSV41_STEP1_C1_H
#define DSV41_STEP1_C1_H
/* Interface of the step kernels: kernel arguments, pointer tables, outputs. Six rows, FP4 index.
 * STEP1_TP is the number of ranks that share one step: 4 (default, one process), or 8 (two processes of 4 ranks each). */
#ifndef STEP1_TP
#define STEP1_TP 4
#endif
#if STEP1_TP != 4 && STEP1_TP != 8
#error "STEP1_TP must be 4 or 8"
#endif
#include <stddef.h>
#include <stdint.h>
enum {
 C1_ARG_BYTES=76, C1_FP_COUNT=81, C1_AT_COUNT=34+STEP1_TP, C1_L_COUNT=77,
 C1_ROWS=45, C1_TP_COUNT=27, C1_CTX_COUNT=30, C1_CNT_BYTES=23296,
 C1_HALF_BYTES=STEP1_TP*3145728, C1_STOP_OFF=2*C1_HALF_BYTES, C1_RECV_BYTES=C1_STOP_OFF+4194304,
 C1_GROUPS=256, C1_THREADS=512, C1_CLUSTER=16, C1_LDS=315920, C1_PRIVATE=8,
 C1_T=48, C1_B=8, C1_ACTIVE=6, C1_MAX_KEYS=1048576, C1_BCOLS=65536,
 C1_OUT_SLOT_ROW=47, C1_OUT_BYTES=192, C1_VER_BYTES=96, C1_VER_OFF=384,
 /* share of one rank: expert columns, their padded count, head tiles of 16 rows */
 C1_FFN_COLS=2304/STEP1_TP, C1_FFN_PAD=STEP1_TP==8 ? 384 : 640, C1_HEAD_TILES=8080/STEP1_TP, C1_HEAD_ROWS=C1_HEAD_TILES*16
};
#if STEP1_TP == 8
/* Words of the start gate and of the stop path, offsets from the start of a receive buffer or of outh. */
enum {
 C1_LITE_OFF=C1_STOP_OFF+4096, C1_GATE_GO_OFF=C1_STOP_OFF+8320, C1_GATE_LOC_OFF=C1_STOP_OFF+8448, C1_EX1_STAMP_OFF=C1_STOP_OFF+12288,
 C1_OUTH_GATE_ARM_OFF=2048, C1_OUTH_HOST_STOP_OFF=2056, C1_GATE_LAYER_SLOT=63, C1_GATE_SITE=15, C1_EX1_STAMPS=160
};
static inline uint32_t c1_gate_tag(uint32_t step) {
 return (step*1024u + (uint32_t)C1_GATE_LAYER_SLOT*16u + (uint32_t)C1_GATE_SITE) | 0x80000000u;
}
static inline uint64_t c1_gate_word(uint32_t step) { return ((uint64_t)c1_gate_tag(step) << 32) | step; }
#endif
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
C1_ASSERT(offsetof(C1Fp,attn)==648 && offsetof(C1Fp,layer)==920+8*STEP1_TP && sizeof(C1Fp)==28640+8*STEP1_TP);
C1_ASSERT(sizeof(C1Tp)==216 && sizeof(C1Ctx)==240);
C1_ASSERT(offsetof(C1Outputs,verdict)==C1_VER_OFF && sizeof(C1Outputs)==576);
#undef C1_ASSERT
#endif
