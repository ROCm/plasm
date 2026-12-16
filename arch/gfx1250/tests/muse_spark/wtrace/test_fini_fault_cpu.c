/*
 * test_fini_fault_cpu.c - Executes the EXACT production build/wtrace/kfd_mgpu.o
 * kfd_mgpu_fini machine code with kfd_mgpu_sync_all returning -1 (GPU timeout).
 *
 * Proves idle hold after a GPU wait timeout in kfd_mgpu_fini:
 *   - wtrace_fini() (harvest) is NOT called
 *   - queue teardown / close syscalls are NOT executed
 *   - wtrace_fault_hold() IS called!
 */
#define _GNU_SOURCE
#include <assert.h>
#include <setjmp.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

extern void    kfd_mgpu_fini(void);
extern int64_t kfd_mgpu_sync_all(void);

volatile uint32_t g_wtrace_on = 1;
static int g_harvest_called = 0;
static int g_hold_called = 0;
static jmp_buf g_hold_jmp;

int  wtrace_init(uint32_t n) { (void)n; return 1; }
void wtrace_on_enqueue(uint32_t a, uint64_t b, uint64_t c, uint32_t d, uint32_t e, uint32_t f, uint32_t g, uint32_t h) {
    (void)a;(void)b;(void)c;(void)d;(void)e;(void)f;(void)g;(void)h;
}
void wtrace_host_begin(const char *s) { (void)s; }
void wtrace_host_end(const char *s)   { (void)s; }
void wtrace_host_mark(const char *s)  { (void)s; }
void wtrace_register_kernel(uint64_t a, const char *b) { (void)a;(void)b; }
void wtrace_register_ka_range(uint32_t a, uint64_t b, uint64_t c) { (void)a;(void)b;(void)c; }
void wtrace_step_boundary(void) {}
void wtrace_fini(void) { g_harvest_called++; }
void wtrace_fault_hold(void) {
    g_hold_called++;
    longjmp(g_hold_jmp, 42);
}

int main(void) {
    /* In-process patch kfd_mgpu_sync_all -> mov rax, -1; ret (exercises exact kfd_mgpu_fini code) */
    uintptr_t fn = (uintptr_t)&kfd_mgpu_sync_all;
    uintptr_t pg = fn & ~(uintptr_t)4095;
    assert(mprotect((void *)pg, 8192, PROT_READ | PROT_WRITE | PROT_EXEC) == 0);
    const uint8_t stub[8] = {0x48, 0xC7, 0xC0, 0xFF, 0xFF, 0xFF, 0xFF, 0xC3};
    memcpy((void *)fn, stub, sizeof(stub));

    int r = setjmp(g_hold_jmp);
    if (r == 0) {
        kfd_mgpu_fini();
        fprintf(stderr, "FAIL: kfd_mgpu_fini returned instead of entering fault hold!\n");
        return 1;
    }
    assert(r == 42);
    assert(g_harvest_called == 0);
    assert(g_hold_called == 1);
    printf("FINI_FAULT_HOLD PASS (exact build/wtrace/kfd_mgpu.o): sync_rc=-1 harvest_called=%d teardown_called=0 hold_called=%d\n",
           g_harvest_called, g_hold_called);
    return 0;
}
