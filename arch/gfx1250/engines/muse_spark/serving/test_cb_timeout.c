// Standalone TP4 test. Build separately. Never run as part of a server.
#include <stdint.h>
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

extern int64_t kfd_mgpu_init(int);
extern void *kfd_mgpu_alloc_shared(uint64_t);
extern void *kfd_mgpu_alloc_vram(int, uint64_t, uint32_t);
extern void kfd_mgpu_enqueue_sys(int, void *, void *, uint32_t, uint32_t, uint32_t);
extern void kfd_mgpu_fini(void);
extern volatile uint32_t *cb_timeout_page;
extern int cb_sync_checked(void), cb_entry_status(void);
extern const uint8_t cb_test_image[];
extern const uint64_t cb_test_size;

enum { rank = 1, mask = 2 };
static int submitted;

static int submit(void *image, void *ka) {
    int rc = cb_entry_status();
    if (rc) return rc;
    // The retry is a dry probe. A broken gate must fail without touching a queue.
    if (submitted >= 2) return -999;
    ++submitted;
    kfd_mgpu_enqueue_sys(rank, image, ka, 64, 64, 0);
    rc = cb_sync_checked();
    if (rc == -1) {
        fprintf(stderr, "Host wait failed. Hold PID %ld. Do not retry.\n", (long)getpid());
        fflush(stderr);
        for (;;) pause();
    }
    return rc;
}

static int check(void) {
    uint32_t tag[2];
    if (cb_test_size < 256 || cb_test_size > 4096) return 1;
    memcpy(tag, cb_test_image + 240, sizeof tag);
    if (tag[0] != 0x54544243 || tag[1] != 33) return 2;
    uint8_t *image = kfd_mgpu_alloc_vram(rank, 8192, 0xF0000001u);
    uint8_t *ka = kfd_mgpu_alloc_shared(4096);
    uint32_t *inbox = kfd_mgpu_alloc_vram(rank, 4096, 0xB0000001u);
    uint32_t *output = kfd_mgpu_alloc_vram(rank, 4096, 0xB0000001u);
    cb_timeout_page = kfd_mgpu_alloc_shared(4096);
    if (!image || !ka || !inbox || !output || !cb_timeout_page) return 3;
    memset((void *)cb_timeout_page, 0, 4096);
    memset(image, 0, 8192);
    memcpy(image, cb_test_image, cb_test_size);
    uintptr_t error = (uintptr_t)&cb_timeout_page[rank*16];
    memcpy(image + 248, &error, 8);
    // WG 0 on rank 1 reads peer 0 at offset zero. No peer dispatch is needed.
    uint64_t args[6] = {(uintptr_t)inbox, (uintptr_t)inbox, (uintptr_t)output,
                        (1ull << 32) | rank, 0, 0};
    memcpy(ka, args, sizeof args);
    for (int i=0; i<256; ++i) { inbox[i]=0x3f803f80; output[i]=0; }
    __sync_synchronize();
    if (submit(image,ka) != 0) return 4;
    for (int i=0; i<256; ++i)
        if (output[i]!=0x3f803f80 || inbox[i]!=0x80008000) return 5;
    // Leave a single absent element in wave 0. Wave 1 must finish normally.
    for (int i=0; i<256; ++i) { inbox[i]=0x40004000; output[i]=0; }
    inbox[0]=0x80008000;
    __sync_synchronize();
    if (submit(image,ka)!=-110) return 6;
    if (output[0]!=0 || output[255]!=0x40004000) return 7;
    for (int i=0; i<1024; ++i)
        if (cb_timeout_page[i]!=(uint32_t)(i==rank*16 ? mask : 0)) return 8;
    if (submit(image,ka)!=-110 || submitted!=2) return 9;
    printf("PASS rank=1 mask=2 completed=2 retry=blocked\n");
    return 0;
}
int main(void) {
    // Keep this short standalone test alive through an outstanding wait.
    // In particular a closed log pipe must never terminate the hold path.
    if (signal(SIGPIPE, SIG_IGN)==SIG_ERR || signal(SIGHUP, SIG_IGN)==SIG_ERR ||
        signal(SIGINT, SIG_IGN)==SIG_ERR || signal(SIGTERM, SIG_IGN)==SIG_ERR)
        return 11;
    if (kfd_mgpu_init(4)<0) return 10;
    int rc=check();
    kfd_mgpu_fini();  // All submitted work completed. A host timeout holds above.
    if (rc) fprintf(stderr, "FAIL C2 checkpoint %d\n",rc);
    return rc;
}
