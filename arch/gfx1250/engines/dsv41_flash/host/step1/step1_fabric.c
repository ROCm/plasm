// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* See step1_fabric.h. The runtime (kfd_mgpu.asm) has opened the GPUs. Its address cursor gives the addresses, its DRM files
 * hold the address spaces; this file opens the compute driver a second time, which is the same process to the driver. */
#include "step1_fabric.h"

#include <errno.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdio.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>

extern uint8_t g_gpus[];                      /* GpuCtx of kfd_mgpu.asm, 256 bytes each: gpu_id +0, fd_drm +4, va_cursor +0x38 */
#define GPU_ID(g) (*(uint32_t *)(void *)(g_gpus + 256 * (g)))
#define GPU_DRM(g) (*(int32_t *)(void *)(g_gpus + 256 * (g) + 4))
#define GPU_CURSOR(g) (*(uint64_t *)(void *)(g_gpus + 256 * (g) + 0x38))

/* driver interface, checked by size below */
typedef struct { uint64_t va, size, handle, mmap_offset; uint32_t gpu_id, flags; } KfdAlloc;
typedef struct { uint64_t handle, ids; uint32_t n, done; } KfdMap;
typedef struct { uint64_t handle; uint32_t flags; int32_t fd; } KfdDmabuf;
typedef struct { uint32_t handle, flags; int32_t fd; } DrmPrime;
typedef struct { uint32_t handle, pad; } DrmClose;
typedef union { struct { uint32_t op, flags; union { uint32_t gem; uint64_t import[2]; } u; } in; uint64_t exported[2]; uint32_t dmabuf; } DrmUalink;
typedef struct { uint32_t handle, pad, op, flags; uint64_t va, offset, size, point; uint32_t syncobj, n_in; uint64_t in; } DrmVa;
_Static_assert(sizeof(KfdAlloc) == 40 && sizeof(KfdMap) == 24 && sizeof(KfdDmabuf) == 16 && sizeof(DrmPrime) == 12 && sizeof(DrmUalink) == 24 && sizeof(DrmVa) == 64, "driver interface");
#define KFD_ALLOC   _IOWR('K', 0x16, KfdAlloc)
#define KFD_FREE    _IOW('K', 0x17, uint64_t)
#define KFD_MAP     _IOWR('K', 0x18, KfdMap)
#define KFD_UNMAP   _IOWR('K', 0x19, KfdMap)
#define KFD_DMABUF  _IOWR('K', 0x24, KfdDmabuf)
#define DRM_CLOSE   _IOW('d', 0x09, DrmClose)
#define DRM_FD2H    _IOWR('d', 0x2e, DrmPrime)
#define DRM_UALINK  _IOWR('d', 0x40 + 0x1b, DrmUalink)
#define DRM_VA      _IOW('d', 0x40 + 0x08, DrmVa)
/* Public device memory that the CPU can write, coherent; ranks of the other tray write into it. Without the UNCACHED flag (1 << 25): the
 * owner then caches it in L2; with the flag each of its polls and reads goes to memory. An import is never cached, whatever the flags here say. */
#define VRAM_FLAGS  (0xB0000001u | 0x04000000u)
#define VA_READ_WRITE 6u                      /* AMDGPU_VM_PAGE_READABLE | _WRITEABLE */
#define BIG 0x200000ull

typedef struct { int gpu; uint8_t *p; uint64_t bytes, handle; uint32_t gem; int mapped; } Own;
typedef struct { int gpu, mapped; uint64_t va, bytes; uint32_t gem; } Imp;
static Own own[8];
static Imp imp[32];
static int n_own, n_imp, kfd = -1;

__attribute__((format(printf, 3, 4))) static int fail(char *err, size_t cap, const char *f, ...) {
    va_list v; va_start(v, f); if (err && cap) vsnprintf(err, cap, f, v); va_end(v); return -1;
}
static uint64_t take_va(int g, uint64_t bytes) {
    const uint64_t va = (GPU_CURSOR(g) + BIG - 1) & ~(BIG - 1);
    GPU_CURSOR(g) = va + ((bytes + BIG - 1) & ~(BIG - 1)) + BIG;   /* one free step behind it */
    return va;
}
static int all_ids(uint32_t id[4]) { for (int g = 0; g < 4; ++g) if (!(id[g] = GPU_ID(g))) return -1; return 0; }

void *step1_fabric_alloc(int gpu, size_t bytes) {
    uint32_t id[4];
    if (gpu < 0 || gpu > 3 || !bytes || n_own == 8 || all_ids(id)) return NULL;
    if (kfd < 0 && (kfd = open("/dev/kfd", O_RDWR | O_CLOEXEC)) < 0) { perror("server: fabric: /dev/kfd"); return NULL; }
    Own *o = &own[n_own];
    *o = (Own){.gpu = gpu, .bytes = (bytes + BIG - 1) & ~(BIG - 1)};
    KfdAlloc a = {.va = take_va(gpu, o->bytes), .size = o->bytes, .gpu_id = id[gpu], .flags = VRAM_FLAGS};
    if (ioctl(kfd, KFD_ALLOC, &a)) { perror("server: fabric: allocation"); return NULL; }
    o->handle = a.handle;
    o->p = mmap((void *)(uintptr_t)a.va, o->bytes, PROT_READ | PROT_WRITE, MAP_SHARED | MAP_FIXED_NOREPLACE, GPU_DRM(gpu), (off_t)a.mmap_offset);
    n_own++;                                  /* from here on step1_fabric_free_owned knows it */
    if (o->p != (void *)(uintptr_t)a.va) { perror("server: fabric: CPU mapping"); if (o->p != MAP_FAILED) munmap(o->p, o->bytes); o->p = NULL; return NULL; }
    KfdMap m = {.handle = o->handle, .ids = (uint64_t)(uintptr_t)id, .n = 4};
    o->mapped = 1;
    if (ioctl(kfd, KFD_MAP, &m) || m.done != 4) { perror("server: fabric: GPU mapping"); return NULL; }
    memset(o->p, 0, o->bytes);
    return o->p;
}

int step1_fabric_export(const void *p, Step1FabricShare *s, char *err, size_t cap) {
    Own *o = NULL;
    for (int i = 0; i < n_own; ++i) if (own[i].p && (const uint8_t *)p >= own[i].p && (const uint8_t *)p < own[i].p + own[i].bytes) o = &own[i];
    if (!o) return fail(err, cap, "export: the address is in no shared buffer");
    if (!o->gem) {
        KfdDmabuf d = {.handle = o->handle, .flags = O_CLOEXEC | O_RDWR, .fd = -1};
        if (ioctl(kfd, KFD_DMABUF, &d)) return fail(err, cap, "export from GPU %d: file: %s", o->gpu, strerror(errno));
        DrmPrime h = {.fd = d.fd};
        const int rc = ioctl(GPU_DRM(o->gpu), DRM_FD2H, &h), e = errno;
        close(d.fd);
        if (rc) return fail(err, cap, "export from GPU %d: handle: %s", o->gpu, strerror(e));
        o->gem = h.handle;
    }
    DrmUalink u;
    memset(&u, 0, sizeof u);
    u.in.op = 0; u.in.u.gem = o->gem;
    if (ioctl(GPU_DRM(o->gpu), DRM_UALINK, &u)) return fail(err, cap, "export from GPU %d: %s%s", o->gpu, strerror(errno), errno == EOPNOTSUPP ? " (the links between the trays are not up)" : "");
    *s = (Step1FabricShare){{u.exported[0], u.exported[1]}, o->bytes, (uint64_t)((const uint8_t *)p - o->p)};
    return 0;
}

int step1_fabric_import(int gpu, const Step1FabricShare *s, uint64_t *va, char *err, size_t cap) {
    if (gpu < 0 || gpu > 3 || n_imp == 32 || !s->bytes || s->bytes & (BIG - 1) || s->bytes > 1ull << 32 || s->offset >= s->bytes) return fail(err, cap, "import on GPU %d: bad handle", gpu);
    DrmUalink u;
    memset(&u, 0, sizeof u);
    u.in.op = 1; u.in.u.import[0] = s->handle[0]; u.in.u.import[1] = s->handle[1];
    int rc, tries = 0;
    while ((rc = ioctl(GPU_DRM(gpu), DRM_UALINK, &u)) && errno == EAGAIN && tries++ < 5000) {   /* EAGAIN: the driver is still at it */
        usleep(1000); memset(&u, 0, sizeof u); u.in.op = 1; u.in.u.import[0] = s->handle[0]; u.in.u.import[1] = s->handle[1];
    }
    if (rc) return fail(err, cap, "import on GPU %d: %s", gpu, strerror(errno));
    const int fd = (int)u.dmabuf;
    DrmPrime h = {.fd = fd};
    rc = ioctl(GPU_DRM(gpu), DRM_FD2H, &h);
    const int e = errno;
    close(fd);                                /* the handle keeps the buffer */
    if (rc) return fail(err, cap, "import on GPU %d: handle: %s", gpu, strerror(e));
    Imp *m = &imp[n_imp++];                   /* from here on step1_fabric_drop_imports knows it */
    *m = (Imp){.gpu = gpu, .va = take_va(gpu, s->bytes), .bytes = s->bytes, .gem = h.handle};
    DrmVa v = {.handle = m->gem, .op = 1, .flags = VA_READ_WRITE, .va = m->va, .size = m->bytes};
    if (ioctl(GPU_DRM(gpu), DRM_VA, &v)) return fail(err, cap, "import on GPU %d: mapping: %s", gpu, strerror(errno));
    m->mapped = 1;
    *va = m->va + s->offset;
    return 0;
}

int step1_fabric_imports(void) { int n = 0; for (int i = 0; i < n_imp; ++i) n += imp[i].gem != 0; return n; }
int step1_fabric_owned(void) { int n = 0; for (int i = 0; i < n_own; ++i) n += own[i].handle != 0; return n; }

int step1_fabric_drop_imports(void) {
    int bad = 0;
    for (int i = n_imp - 1; i >= 0; --i) {
        Imp *m = &imp[i];
        if (!m->gem) continue;
        if (m->mapped) {
            DrmVa v = {.handle = m->gem, .op = 2, .va = m->va, .size = m->bytes};
            if (ioctl(GPU_DRM(m->gpu), DRM_VA, &v)) { perror("server: fabric: unmap of an import"); bad = 1; continue; }
            m->mapped = 0;
        }
        DrmClose c = {.handle = m->gem};
        if (ioctl(GPU_DRM(m->gpu), DRM_CLOSE, &c)) { perror("server: fabric: close of an import"); bad = 1; continue; }
        m->gem = 0;
    }
    return bad ? -1 : 0;
}

int step1_fabric_free_owned(void) {
    int bad = 0;
    uint32_t id[4];
    if (step1_fabric_imports() || all_ids(id)) return -1;
    for (int i = n_own - 1; i >= 0; --i) {
        Own *o = &own[i];
        if (!o->handle) continue;
        if (o->gem) {
            DrmClose c = {.handle = o->gem};
            if (ioctl(GPU_DRM(o->gpu), DRM_CLOSE, &c)) { perror("server: fabric: close of an owned buffer"); bad = 1; continue; }
            o->gem = 0;
        }
        if (o->mapped) {
            KfdMap m = {.handle = o->handle, .ids = (uint64_t)(uintptr_t)id, .n = 4};
            if (ioctl(kfd, KFD_UNMAP, &m)) { perror("server: fabric: unmap of an owned buffer"); bad = 1; continue; }
            o->mapped = 0;
        }
        if (o->p) { munmap(o->p, o->bytes); o->p = NULL; }
        uint64_t h = o->handle;
        if (ioctl(kfd, KFD_FREE, &h)) { perror("server: fabric: free of an owned buffer"); bad = 1; continue; }
        o->handle = 0;
    }
    if (!bad && kfd >= 0) { close(kfd); kfd = -1; }
    return bad ? -1 : 0;
}
