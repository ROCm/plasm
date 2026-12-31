// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Dry server only: step1_fabric.h on shared host memory, so that two processes on one machine play two trays.
 * DSV41_DRY_TP8_BREAK=export|import|drop makes one of the calls fail. */
#ifdef SV_DRY
#define _GNU_SOURCE
#include "step1_fabric.h"

#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

static struct { uint8_t *p; size_t n; uint32_t id; } own[8];
static struct { uint8_t *p; size_t n; } imp[32];
static int n_own, n_imp;
static int broken(const char *w) { const char *b = getenv("DSV41_DRY_TP8_BREAK"); return b && !strcmp(b, w); }
static void name(char s[48], uint64_t pid, uint64_t i) { snprintf(s, 48, "/dsv41_dry_%llu_%llu", (unsigned long long)pid, (unsigned long long)i); }

void *step1_fabric_alloc(int gpu, size_t bytes) {
    char s[48];
    if (gpu < 0 || gpu > 3 || n_own == 8) return NULL;
    name(s, (uint64_t)getpid(), (uint64_t)n_own);
    const int fd = shm_open(s, O_RDWR | O_CREAT | O_EXCL, 0600);
    if (fd < 0) return NULL;
    bytes = (bytes + 0x1fffff) & ~(size_t)0x1fffff;
    void *p = ftruncate(fd, (off_t)bytes) ? MAP_FAILED : mmap(NULL, bytes, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    close(fd);
    if (p == MAP_FAILED) { shm_unlink(s); return NULL; }
    own[n_own].p = p; own[n_own].n = bytes; own[n_own].id = (uint32_t)n_own; n_own++;
    return p;
}
int step1_fabric_export(const void *p, Step1FabricShare *s, char *err, size_t cap) {
    if (broken("export")) { snprintf(err, cap, "export: made to fail"); return -1; }
    for (int i = 0; i < n_own; ++i) if ((const uint8_t *)p >= own[i].p && (const uint8_t *)p < own[i].p + own[i].n) {
        *s = (Step1FabricShare){{(uint64_t)getpid(), own[i].id}, own[i].n, (uint64_t)((const uint8_t *)p - own[i].p)};
        return 0;
    }
    snprintf(err, cap, "export: the address is in no shared buffer");
    return -1;
}
int step1_fabric_import(int gpu, const Step1FabricShare *s, uint64_t *va, char *err, size_t cap) {
    char t[48];
    if (broken("import") && n_imp == 5) { snprintf(err, cap, "import on GPU %d: made to fail", gpu); return -1; }
    name(t, s->handle[0], s->handle[1]);
    const int fd = shm_open(t, O_RDWR, 0);
    void *p = fd < 0 || n_imp == 32 || s->offset >= s->bytes ? MAP_FAILED : mmap(NULL, s->bytes, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (fd >= 0) close(fd);
    if (p == MAP_FAILED) { snprintf(err, cap, "import on GPU %d: %s", gpu, strerror(errno)); return -1; }
    imp[n_imp].p = p; imp[n_imp++].n = s->bytes;
    *va = (uint64_t)(uintptr_t)p + s->offset;
    return 0;
}
int step1_fabric_imports(void) { int n = 0; for (int i = 0; i < n_imp; ++i) n += imp[i].p != NULL; return n; }
int step1_fabric_owned(void) { int n = 0; for (int i = 0; i < n_own; ++i) n += own[i].p != NULL; return n; }
int step1_fabric_drop_imports(void) {
    if (broken("drop")) return -1;
    for (int i = 0; i < n_imp; ++i) if (imp[i].p) { munmap(imp[i].p, imp[i].n); imp[i].p = NULL; }
    return 0;
}
int step1_fabric_free_owned(void) {
    char s[48];
    for (int i = 0; i < n_own; ++i) if (own[i].p) { munmap(own[i].p, own[i].n); own[i].p = NULL; name(s, (uint64_t)getpid(), own[i].id); shm_unlink(s); }
    return 0;
}
#else
typedef int step1_fabric_shm_not_built;
#endif
