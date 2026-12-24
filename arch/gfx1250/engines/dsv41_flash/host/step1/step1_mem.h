// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Device allocations of the server with DSV41_STEP1=1: a table of all of them, and a mapped, filled tail behind each buffer the one-launch step can reach.
 * The device maps whole pages of 4 KB. A prefetch or a wide load that runs past a buffer is not seen where memory happens to follow, and is a page fault
 * where none does. With the tail a read past the end does no harm, and a write past the end is found: the tail starts at the byte behind the buffer. */
#ifndef STEP1_MEM_H
#define STEP1_MEM_H
#include <stddef.h>
#include <stdint.h>
#define STEP1_MEM_TAIL 65536u
#define STEP1_MEM_FILL 0xA5u
enum { STEP1_MEM_ONCE = 1, STEP1_MEM_EACH = 2 };              /* compared at chosen steps (weights) / after every guarded step (everything the step writes) */

size_t step1_mem_room(size_t bytes);                          /* what to allocate for `bytes`: whole pages plus the tail */
/* p was allocated with step1_mem_room(bytes): fills everything behind `bytes` and enters it in the table. Returns p, NULL if p is NULL or the table is full */
void  *step1_mem_add(void *p, int rank, size_t bytes, int when, const char *fmt, ...) __attribute__((format(printf, 5, 6)));
void   step1_mem_name(const void *p, const char *fmt, ...) __attribute__((format(printf, 2, 3)));   /* another name for the entry at p */
int    step1_mem_exact(const void *p, size_t bytes, const char *fmt, ...) __attribute__((format(printf, 3, 4)));   /* the buffer ends earlier than was asked for: fills from there. -1: not in the table */
void   step1_mem_scope(int when, const char *name);           /* until the next call: kfd_mgpu_alloc_vram gives a tail and this name (0, NULL: end) */
void   step1_mem_print(void);                                 /* the table; entries made later are printed when they are made */
int    step1_mem_check(int when, char *err, size_t cap);      /* number of tails that changed; when = EACH: those only, ONCE: all */
size_t step1_mem_first_bad(const uint8_t *p, size_t n);       /* index of the first byte that is not FILL, n if none. Reads whole lines: for write-combined memory */
void   step1_mem_put(void *dst, const void *src, size_t n);   /* copy to write-combined memory by whole lines */
#endif
