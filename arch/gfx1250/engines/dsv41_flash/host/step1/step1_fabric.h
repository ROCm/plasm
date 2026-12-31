// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Device memory that the GPUs of another tray can read and write: the receive buffers of an 8-rank step.
 * An owner allocates and exports a buffer, the 16-byte handle goes to the other tray by the network, and every GPU there
 * imports it for itself. An import must be dropped before its owner frees the memory. No retry anywhere.
 * step1_fabric.c talks to the kernel driver, step1_fabric_shm.c is the stand-in of the dry server (shared host memory). */
#ifndef STEP1_FABRIC_H
#define STEP1_FABRIC_H
#include <stddef.h>
#include <stdint.h>

typedef struct { uint64_t handle[2], bytes, offset; } Step1FabricShare;   /* offset: of the wanted address in the buffer */

/* Zeroed memory on `gpu`, mapped by the four local GPUs and the CPU at one address. NULL on an error. */
void *step1_fabric_alloc(int gpu, size_t bytes);
/* The handle of the buffer that holds `p`. */
int   step1_fabric_export(const void *p, Step1FabricShare *out, char *err, size_t cap);
/* Maps a buffer of the other tray for one local GPU; *va is the wanted address as this GPU sees it. No CPU mapping. */
int   step1_fabric_import(int gpu, const Step1FabricShare *s, uint64_t *va, char *err, size_t cap);
int   step1_fabric_imports(void);             /* imports that are alive */
int   step1_fabric_owned(void);               /* owned buffers that are alive */
/* 0 when every import is gone. No GPU may use them any more. */
int   step1_fabric_drop_imports(void);
/* 0 when every owned buffer is freed. Only after both trays have dropped their imports. */
int   step1_fabric_free_owned(void);
#endif
