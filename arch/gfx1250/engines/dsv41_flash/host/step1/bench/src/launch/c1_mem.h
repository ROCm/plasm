/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
/* Memory and non-blocking launch functions the one-GPU harness needs next to step1_launch.h. */
#ifndef C1_MEM_H
#define C1_MEM_H
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include "step1_c1.h"
#include "step1_launch.h"
#ifdef __cplusplus
extern "C" {
#endif
/* Device memory, 4 KiB aligned. *host = CPU pointer to the same bytes when the BAR maps them, else NULL. */
void *step1_mem_dev(int gpu, size_t bytes, void **host);
/* Pinned coherent host memory. The same address is valid on the CPU and on the GPU. */
void *step1_mem_host(int gpu, size_t bytes);
void  step1_mem_free(void *p);
/* Configure bounded non-blocking poll timeout & external stop signal for mem put/get/zero/ctrl writes. */
void  step1_mem_set_bounds(double timeout_s, const volatile sig_atomic_t *stop_sig);
/* Register an external VMM/fabric device address range with its owning local GPU (avoids hipPointerGetAttributes fallback). */
void  step1_mem_register_dev(int gpu, const void *dev, size_t bytes);
/* Non-blocking async transfer on g_ctrl_stream[gpu] + bounded hipEventQuery poll. Never called while a launch runs. 0 = ok. */
int   step1_mem_put(void *dev, const void *src, size_t bytes);
int   step1_mem_get(void *dst, const void *dev, size_t bytes);
int   step1_mem_zero(void *dev, size_t bytes);
/* One launch with a 76-byte argument block. Returns at once. 0 = ok. */
int   step1_start(int gpu, const Step1Kernel *k, const C1Args *a, char *err, size_t err_sz);
/* Enqueue target and (when k_drf != NULL) draft directly behind it on the same stream. 0 = ok. */
int   step1_start_pair(int gpu, const Step1Kernel *k_tgt, const C1Args *a_tgt,
                       const Step1Kernel *k_drf, const C1Args *a_drf, char *err, size_t err_sz);
/* GPU-side elapsed microseconds between target completion and draft completion (after step1_poll==1). */
int   step1_draft_elapsed_us(int gpu, double *us_out);
/* Control-stream writes (allowed while g_in_flight[gpu]==1, for gate arm and STOP). 0 = ok. */
int   step1_ctrl_write_u64(int gpu, void *dev, uint64_t val, char *err, size_t err_sz);
int   step1_ctrl_write_u32(int gpu, void *dev, uint32_t val, char *err, size_t err_sz);
/* 0 = still running, 1 = finished, <0 = error or fault. Never blocks. */
int   step1_poll(int gpu, char *err, size_t err_sz);
#ifdef __cplusplus
}
#endif
#endif
