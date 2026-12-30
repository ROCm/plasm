# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""CPU-only unit tests for gfx1250 2 MiB VA alignment and contiguous VRAM allocation.

Tests the live assembly in arch/gfx1250/runtime/kfd_mgpu.asm
with zero GPU or /dev/kfd access:
  1. Standalone NASM assembly with -Wall -Werror and zero external libc symbols.
  2. Live execution of m_va_alloc_step across 64 KiB and 2 MiB boundaries,
     interleaved small/large allocations, monotonicity, and PLASM_VA_2M=0 fallback.
  3. Live execution of the contiguous-VRAM flag code in kfd_mgpu_alloc_vram and
     kfd_mgpu_alloc_vram_p2p across exact [2 MiB, 512 MiB] bounds, VRAM vs GTT
     flags, flag preservation, and PLASM_VRAM_CONTIG=0 disable.
  4. Live execution of the option parsing in kfd_mgpu_init against synthetic /proc/self/environ blobs
     (unset, "0", "1", "01", combined env strings).
  5. Verification of KFD_MEM_CONTIGUOUS bit value (1 << 23) and non-contiguous
     ioctl retry fallback in both m_alloc_one and kfd_mgpu_alloc_vram_p2p.
"""

import re
import shutil
import subprocess
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).resolve().parents[4]
RUNTIME_DIR = REPO_ROOT / "arch/gfx1250/runtime"
KFD_MGPU_ASM = RUNTIME_DIR / "kfd_mgpu.asm"

NASM_FLAGS = [
    "-f",
    "elf64",
    "-Wall",
    "-Werror",
    "-w-unknown-warning",
    "-w-reloc-rel",
    "-w-reloc-abs",
    f"-I{REPO_ROOT / 'toolchain/isa'}/",
    f"-I{REPO_ROOT / 'tools/prof'}/",
    f"-I{RUNTIME_DIR}/",
]


def _block(func: str, first: str, end_label: str) -> str:
    """The lines of `func` from `first` through `end_label`, copied from kfd_mgpu.asm."""
    src = KFD_MGPU_ASM.read_text()
    body = src[src.index(f"\n{func}:\n") :]
    start = body.index(first)
    return body[start : body.index(f"\n{end_label}:", start)] + f"\n{end_label}:\n"


SHIM_ASM = r"""
%include "kfd_mgpu.asm"

section .text
global test_va_step
global test_contig_flags
global test_p2p_contig_flags
global test_init_vram_opts
global test_set_contig_max
global test_get_contig_max
global test_set_contig_stats
global test_log_contig_stats

; uint64_t test_va_step(uint64_t *cursor_inout [rdi], uint64_t size [rsi], uint32_t va_2m_en [edx])
test_va_step:
    push rbx
    push rbp
    push r12
    mov [g_va_2m], edx
    lea rbp, [g_gpus]
    mov rax, [rdi]
    mov [rbp + GpuCtx.va_cursor], rax
    mov r12, rsi
    add r12, 4095
    and r12, -4096
    call m_va_alloc_step
    mov rax, [rbp + GpuCtx.va_cursor]
    mov [rdi], rax
    mov rax, rbx
    pop r12
    pop rbp
    pop rbx
    ret

; uint32_t test_contig_flags(uint32_t flags [edi], uint64_t size [rsi], uint32_t contig_en [edx])
test_contig_flags:
    push r12
    mov [g_vram_contig], edx
    mov r12, rsi
    add r12, 4095
    and r12, -4096
    mov edx, edi
@ALLOC_VRAM_CONTIG@
    mov eax, edx
    pop r12
    ret

; uint32_t test_p2p_contig_flags(uint64_t size [rdi], uint32_t contig_en [esi])
test_p2p_contig_flags:
    push r12
    mov [g_vram_contig], esi
    mov r12, rdi
    add r12, 4095
    and r12, -4096
    sub rsp, 16
    mov dword [rsp+12], KFD_ALLOC_VRAM_PUBLIC   ; the caller's allocation flags
@P2P_CONTIG@
    mov eax, ecx
    add rsp, 16
    pop r12
    ret

; void test_init_vram_opts(const char *env_blob [rdi], uint32_t len [esi],
;                          uint32_t *out_va_2m [rdx], uint32_t *out_contig [rcx])
test_init_vram_opts:
    push rbx
    push r12
    push r13
    mov r12, rdx
    mov r13, rcx
    ; Copy env_blob[0..len) into pp_env and double-NUL terminate
    lea r8, [pp_env]
    xor eax, eax
    mov ecx, esi
.cp:
    cmp eax, ecx
    jae .cp_done
    mov bl, [rdi + rax]
    mov [r8 + rax], bl
    inc eax
    jmp .cp
.cp_done:
    mov byte [r8 + rax], 0
    mov byte [r8 + rax + 1], 0
@INIT_OPTS@
    mov eax, [g_va_2m]
    mov [r12], eax
    mov eax, [g_vram_contig]
    mov [r13], eax
    pop r13
    pop r12
    pop rbx
    ret

; void test_set_contig_max(uint64_t max_bytes [rdi], uint32_t max_mb [esi])
test_set_contig_max:
    mov [g_vram_contig_max], rdi
    mov [g_vram_contig_max_mb], esi
    ret

; uint64_t test_get_contig_max(void)
test_get_contig_max:
    mov rax, [g_vram_contig_max]
    ret

; void test_set_contig_stats(uint64_t asked_cnt [rdi], uint64_t asked_bytes [rsi],
;                            uint64_t fb_cnt [rdx], uint64_t fb_bytes [rcx])
test_set_contig_stats:
    mov [g_vram_contig_asked_cnt], rdi
    mov [g_vram_contig_asked_bytes], rsi
    mov [g_vram_contig_fb_cnt], rdx
    mov [g_vram_contig_fb_bytes], rcx
    ret

; void test_log_contig_stats(void)
test_log_contig_stats:
@FINI_VC_STATS@
    ret
"""

DRIVER_C = r"""
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

#define KFD_MEM_VRAM          0x00000001u
#define KFD_MEM_GTT           0x00000002u
#define KFD_MEM_CONTIGUOUS    0x00800000u
#define KFD_MEM_UNCACHED      0x02000000u
#define KFD_MEM_COHERENT      0x04000000u
#define KFD_MEM_NO_SUBSTITUTE 0x10000000u
#define KFD_MEM_PUBLIC        0x20000000u
#define KFD_MEM_EXECUTABLE    0x40000000u
#define KFD_MEM_WRITABLE      0x80000000u

#define KFD_ALLOC_VRAM        (KFD_MEM_VRAM | KFD_MEM_WRITABLE | KFD_MEM_NO_SUBSTITUTE)
#define KFD_ALLOC_VRAM_PUBLIC (KFD_ALLOC_VRAM | KFD_MEM_PUBLIC)
#define KFD_ALLOC_VRAM_EXEC   (KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_EXECUTABLE)
#define KFD_ALLOC_GTT_COH     (KFD_MEM_GTT | KFD_MEM_WRITABLE | KFD_MEM_PUBLIC | KFD_MEM_COHERENT | KFD_MEM_UNCACHED)

#define KIB(x) ((uint64_t)(x) * 1024ULL)
#define MIB(x) ((uint64_t)(x) * 1024ULL * 1024ULL)
#define GIB(x) ((uint64_t)(x) * 1024ULL * 1024ULL * 1024ULL)

extern uint64_t test_va_step(uint64_t *cursor_inout, uint64_t size, uint32_t va_2m_en);
extern uint32_t test_contig_flags(uint32_t flags, uint64_t size, uint32_t contig_en);
extern uint32_t test_p2p_contig_flags(uint64_t size, uint32_t contig_en);
extern void test_init_vram_opts(const char *env_blob, uint32_t len,
                                uint32_t *out_va_2m, uint32_t *out_contig);
extern void test_set_contig_max(uint64_t max_bytes, uint32_t max_mb);
extern uint64_t test_get_contig_max(void);
extern void test_set_contig_stats(uint64_t asked_cnt, uint64_t asked_bytes,
                                  uint64_t fb_cnt, uint64_t fb_bytes);
extern void test_log_contig_stats(void);

static void
capture_stderr_init(const char *env_blob, uint32_t len,
                    uint32_t *out_va_2m, uint32_t *out_contig,
                    char *buf, size_t cap)
{
    int pfd[2];
    assert(pipe(pfd) == 0);
    int saved = dup(2);
    assert(saved >= 0);
    assert(dup2(pfd[1], 2) == 2);
    close(pfd[1]);
    test_init_vram_opts(env_blob, len, out_va_2m, out_contig);
    assert(dup2(saved, 2) == 2);
    close(saved);
    ssize_t n = read(pfd[0], buf, cap - 1);
    close(pfd[0]);
    assert(n >= 0);
    buf[n] = '\0';
}

static void
capture_stderr_stats(char *buf, size_t cap)
{
    int pfd[2];
    assert(pipe(pfd) == 0);
    int saved = dup(2);
    assert(saved >= 0);
    assert(dup2(pfd[1], 2) == 2);
    close(pfd[1]);
    test_log_contig_stats();
    assert(dup2(saved, 2) == 2);
    close(saved);
    ssize_t n = read(pfd[0], buf, cap - 1);
    close(pfd[0]);
    assert(n >= 0);
    buf[n] = '\0';
}

static uint64_t
align_up(uint64_t x, uint64_t a)
{
    return (x + a - 1ULL) & ~(a - 1ULL);
}

static void
check_va_alignment(void)
{
    /* 1. VA_2M enabled: small allocs stay 64 KiB strided; >=2 MiB snap to 2 MiB */
    uint64_t cur = 0x0000010000010000ULL; /* 64 KiB aligned, NOT 2 MiB aligned */
    uint64_t va;

    /* 4 KiB alloc -> stays at 64 KiB boundary, advances by 64 KiB */
    va = test_va_step(&cur, KIB(4), 1);
    assert(va == 0x0000010000010000ULL);
    assert(cur == 0x0000010000020000ULL);

    /* Just below 2 MiB (2 MiB - 4 KiB) -> stays 64 KiB strided */
    va = test_va_step(&cur, MIB(2) - KIB(4), 1);
    assert(va == 0x0000010000020000ULL);
    assert(cur == 0x0000010000220000ULL);

    /* Exactly 2 MiB from unaligned cursor -> snaps up to next 2 MiB boundary */
    va = test_va_step(&cur, MIB(2), 1);
    assert(va == 0x0000010000400000ULL);
    assert((va & (MIB(2) - 1ULL)) == 0);
    assert(cur == 0x0000010000600000ULL);

    /* Consecutive 2 MiB + 1 byte -> packed cleanly at current 2 MiB boundary, advances by 4 MiB */
    va = test_va_step(&cur, MIB(2) + 1ULL, 1);
    assert(va == 0x0000010000600000ULL);
    assert((va & (MIB(2) - 1ULL)) == 0);
    assert(cur == 0x0000010000A00000ULL);

    /* Interleaved small + large + huge (3 GiB) preserves monotonicity and no overlap */
    const uint64_t seq[] = {
        1ULL, KIB(64), KIB(128), MIB(2), MIB(16), KIB(4), MIB(512), KIB(12), GIB(3)
    };
    uint64_t prev_end = cur;
    for (size_t i = 0; i < sizeof(seq) / sizeof(seq[0]); i++) {
        uint64_t sz4k = align_up(seq[i], KIB(4));
        va = test_va_step(&cur, seq[i], 1);
        assert(va >= prev_end);
        assert(cur >= va + sz4k);
        if (sz4k >= MIB(2)) {
            assert((va & (MIB(2) - 1ULL)) == 0);
            assert((cur & (MIB(2) - 1ULL)) == 0);
            assert(cur == va + align_up(sz4k, MIB(2)));
        } else {
            assert(va == prev_end);
            assert(cur == va + align_up(sz4k, KIB(64)));
        }
        prev_end = cur;
    }

    /* 2. VA_2M disabled: preserves legacy 64 KiB cursor stride even for >= 2 MiB */
    cur = 0x0000010000010000ULL;
    va = test_va_step(&cur, MIB(2), 0);
    assert(va == 0x0000010000010000ULL);
    assert(cur == 0x0000010000210000ULL);

    va = test_va_step(&cur, MIB(2) + KIB(4), 0);
    assert(va == 0x0000010000210000ULL);
    assert(cur == 0x0000010000420000ULL);
}

static void
check_contig_flags(void)
{
    /* Exact boundary checks with contig enabled */
    assert(test_contig_flags(KFD_ALLOC_VRAM, KIB(4), 1) == KFD_ALLOC_VRAM);
    assert(test_contig_flags(KFD_ALLOC_VRAM, MIB(2) - KIB(4), 1) == KFD_ALLOC_VRAM);
    assert(test_contig_flags(KFD_ALLOC_VRAM, MIB(2), 1) == (KFD_ALLOC_VRAM | KFD_MEM_CONTIGUOUS));
    assert(test_contig_flags(KFD_ALLOC_VRAM_PUBLIC, MIB(2), 1) == (KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_CONTIGUOUS));
    assert(test_contig_flags(KFD_ALLOC_VRAM_EXEC, MIB(128), 1) == (KFD_ALLOC_VRAM_EXEC | KFD_MEM_CONTIGUOUS));
    assert(test_contig_flags(KFD_ALLOC_VRAM_PUBLIC, MIB(512), 1) == (KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_CONTIGUOUS));
    assert(test_contig_flags(KFD_ALLOC_VRAM_PUBLIC, MIB(512) + KIB(4), 1) == KFD_ALLOC_VRAM_PUBLIC);
    assert(test_contig_flags(KFD_ALLOC_VRAM_PUBLIC, GIB(3), 1) == KFD_ALLOC_VRAM_PUBLIC);

    /* Non-VRAM (GTT) must never get KFD_MEM_CONTIGUOUS */
    assert(test_contig_flags(KFD_ALLOC_GTT_COH, MIB(4), 1) == KFD_ALLOC_GTT_COH);
    assert(test_contig_flags(KFD_ALLOC_GTT_COH, MIB(64), 1) == KFD_ALLOC_GTT_COH);

    /* Disabled via PLASM_VRAM_CONTIG=0: never sets KFD_MEM_CONTIGUOUS */
    assert(test_contig_flags(KFD_ALLOC_VRAM, MIB(2), 0) == KFD_ALLOC_VRAM);
    assert(test_contig_flags(KFD_ALLOC_VRAM_PUBLIC, MIB(64), 0) == KFD_ALLOC_VRAM_PUBLIC);
    assert(test_contig_flags(KFD_ALLOC_VRAM_PUBLIC, MIB(512), 0) == KFD_ALLOC_VRAM_PUBLIC);

    assert(test_p2p_contig_flags(MIB(2) - KIB(4), 1) == KFD_ALLOC_VRAM_PUBLIC);
    assert(test_p2p_contig_flags(MIB(2), 1) == (KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_CONTIGUOUS));
    assert(test_p2p_contig_flags(MIB(512), 1) == (KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_CONTIGUOUS));
    assert(test_p2p_contig_flags(MIB(512) + KIB(4), 1) == KFD_ALLOC_VRAM_PUBLIC);
    assert(test_p2p_contig_flags(MIB(2), 0) == KFD_ALLOC_VRAM_PUBLIC);
}

static void
check_env_parsing(void)
{
    uint32_t va2m = 99, contig = 99;

    /* Empty environment -> both default to 1 */
    test_init_vram_opts("", 0, &va2m, &contig);
    assert(va2m == 1 && contig == 1);

    /* PLASM_VA_2M=0 disables only va2m */
    const char e1[] = "FOO=bar\0PLASM_VA_2M=0\0BAZ=1\0";
    test_init_vram_opts(e1, (uint32_t)(sizeof(e1) - 1), &va2m, &contig);
    assert(va2m == 0 && contig == 1);

    /* PLASM_VRAM_CONTIG=0 disables only contig */
    const char e2[] = "PLASM_VRAM_CONTIG=0\0";
    test_init_vram_opts(e2, (uint32_t)(sizeof(e2) - 1), &va2m, &contig);
    assert(va2m == 1 && contig == 0);

    /* Both set to 0 */
    const char e3[] = "PLASM_VA_2M=0\0PLASM_VRAM_CONTIG=0\0";
    test_init_vram_opts(e3, (uint32_t)(sizeof(e3) - 1), &va2m, &contig);
    assert(va2m == 0 && contig == 0);

    /* Non-"0" values ("1", "01", "") keep enabled */
    const char e4[] = "PLASM_VA_2M=1\0PLASM_VRAM_CONTIG=01\0";
    test_init_vram_opts(e4, (uint32_t)(sizeof(e4) - 1), &va2m, &contig);
    assert(va2m == 1 && contig == 1);

    const char e5[] = "PLASM_VA_2M=01\0PLASM_VRAM_CONTIG=\0";
    test_init_vram_opts(e5, (uint32_t)(sizeof(e5) - 1), &va2m, &contig);
    assert(va2m == 1 && contig == 1);
    assert(test_get_contig_max() == MIB(512));

    /* PLASM_VRAM_CONTIG_MAX_MB: default 512, 1536, 6144 (>4 GiB), 0 disable, invalid fallback */
    char log[256];
    capture_stderr_init("", 0, &va2m, &contig, log, sizeof(log));
    assert(va2m == 1 && contig == 1 && test_get_contig_max() == MIB(512));
    assert(strcmp(log, "[VRAM_CONTIG] enabled=1 range=2M..512M\n") == 0);

    const char m1536[] = "PLASM_VRAM_CONTIG_MAX_MB=1536\0";
    capture_stderr_init(m1536, (uint32_t)(sizeof(m1536) - 1), &va2m, &contig, log, sizeof(log));
    assert(va2m == 1 && contig == 1 && test_get_contig_max() == MIB(1536));
    assert(strcmp(log, "[VRAM_CONTIG] enabled=1 range=2M..1536M\n") == 0);
    assert(test_contig_flags(KFD_ALLOC_VRAM_PUBLIC, MIB(720), 1) == (KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_CONTIGUOUS));
    assert(test_contig_flags(KFD_ALLOC_VRAM_PUBLIC, MIB(1536), 1) == (KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_CONTIGUOUS));
    assert(test_contig_flags(KFD_ALLOC_VRAM_PUBLIC, MIB(1536) + KIB(4), 1) == KFD_ALLOC_VRAM_PUBLIC);
    assert(test_p2p_contig_flags(MIB(1536), 1) == (KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_CONTIGUOUS));
    assert(test_p2p_contig_flags(MIB(1536) + KIB(4), 1) == KFD_ALLOC_VRAM_PUBLIC);

    /* > 4 GiB limit (6144 MiB = 6 GiB = 0x180000000) verifies 64-bit register comparison */
    const char m6144[] = "PLASM_VRAM_CONTIG_MAX_MB=6144\0";
    capture_stderr_init(m6144, (uint32_t)(sizeof(m6144) - 1), &va2m, &contig, log, sizeof(log));
    assert(va2m == 1 && contig == 1 && test_get_contig_max() == GIB(6));
    assert(strcmp(log, "[VRAM_CONTIG] enabled=1 range=2M..6144M\n") == 0);
    assert(test_contig_flags(KFD_ALLOC_VRAM_PUBLIC, MIB(4096) + KIB(64), 1) == (KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_CONTIGUOUS));
    assert(test_contig_flags(KFD_ALLOC_VRAM_PUBLIC, MIB(5472), 1) == (KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_CONTIGUOUS));
    assert(test_contig_flags(KFD_ALLOC_VRAM_PUBLIC, GIB(6), 1) == (KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_CONTIGUOUS));
    assert(test_contig_flags(KFD_ALLOC_VRAM_PUBLIC, GIB(6) + KIB(4), 1) == KFD_ALLOC_VRAM_PUBLIC);
    assert(test_contig_flags(KFD_ALLOC_VRAM_PUBLIC, GIB(124), 1) == KFD_ALLOC_VRAM_PUBLIC);
    assert(test_p2p_contig_flags(GIB(6), 1) == (KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_CONTIGUOUS));
    assert(test_p2p_contig_flags(GIB(6) + KIB(4), 1) == KFD_ALLOC_VRAM_PUBLIC);

    /* PLASM_VRAM_CONTIG_MAX_MB=0 disables contiguous requests cleanly */
    const char m0[] = "PLASM_VRAM_CONTIG_MAX_MB=0\0";
    capture_stderr_init(m0, (uint32_t)(sizeof(m0) - 1), &va2m, &contig, log, sizeof(log));
    assert(va2m == 1 && contig == 0 && test_get_contig_max() == 0);
    assert(log[0] == '\0');

    /* PLASM_VRAM_CONTIG=0 wins even when PLASM_VRAM_CONTIG_MAX_MB=6144 is also set */
    const char mdis[] = "PLASM_VRAM_CONTIG=0\0PLASM_VRAM_CONTIG_MAX_MB=6144\0";
    capture_stderr_init(mdis, (uint32_t)(sizeof(mdis) - 1), &va2m, &contig, log, sizeof(log));
    assert(va2m == 1 && contig == 0);
    assert(log[0] == '\0');

    /* Invalid / below-min / overflow values fall back safely to default 512 MiB */
    const char *bad_envs[] = {
        "PLASM_VRAM_CONTIG_MAX_MB=\0",
        "PLASM_VRAM_CONTIG_MAX_MB=1\0",
        "PLASM_VRAM_CONTIG_MAX_MB=abc\0",
        "PLASM_VRAM_CONTIG_MAX_MB=-1\0",
        "PLASM_VRAM_CONTIG_MAX_MB=1536x\0",
        "PLASM_VRAM_CONTIG_MAX_MB=1048577\0",
        "PLASM_VRAM_CONTIG_MAX_MB=99999999999999999999\0",
    };
    for (size_t i = 0; i < sizeof(bad_envs) / sizeof(bad_envs[0]); ++i) {
        capture_stderr_init(bad_envs[i], (uint32_t)strlen(bad_envs[i]) + 1u, &va2m, &contig, log, sizeof(log));
        assert(va2m == 1 && contig == 1 && test_get_contig_max() == MIB(512));
        assert(strcmp(log, "[VRAM_CONTIG] enabled=1 range=2M..512M\n") == 0);
    }

    /* Stats log gating: unset PLASM_VRAM_CONTIG_MAX_MB emits NOTHING on fini (0 stderr diff) */
    capture_stderr_init("", 0, &va2m, &contig, log, sizeof(log));
    test_set_contig_stats(1234ULL, 107374182400ULL, 5ULL, 21474836480ULL);
    capture_stderr_stats(log, sizeof(log));
    assert(log[0] == '\0');

    /* Explicitly setting PLASM_VRAM_CONTIG_MAX_MB=512 logs control stats on fini */
    const char m512[] = "PLASM_VRAM_CONTIG_MAX_MB=512\0";
    capture_stderr_init(m512, (uint32_t)(sizeof(m512) - 1), &va2m, &contig, log, sizeof(log));
    assert(strcmp(log, "[VRAM_CONTIG] enabled=1 range=2M..512M\n") == 0);
    test_set_contig_stats(100ULL, MIB(5120), 0ULL, 0ULL);
    capture_stderr_stats(log, sizeof(log));
    assert(strcmp(log, "[VRAM_CONTIG] stats max_mb=512 asked=100 asked_bytes=5368709120 fallback=0 fallback_bytes=0\n") == 0);

    /* Stats log formatting with >4 GiB byte totals on 6144 MiB override */
    capture_stderr_init(m6144, (uint32_t)(sizeof(m6144) - 1), &va2m, &contig, log, sizeof(log));
    test_set_contig_stats(1234ULL, 107374182400ULL, 5ULL, 21474836480ULL);
    capture_stderr_stats(log, sizeof(log));
    assert(strcmp(log, "[VRAM_CONTIG] stats max_mb=6144 asked=1234 asked_bytes=107374182400 fallback=5 fallback_bytes=21474836480\n") == 0);

    /* Restore default 512 MiB */
    test_set_contig_max(MIB(512), 512);
}

int
main(void)
{
    check_va_alignment();
    check_contig_flags();
    check_env_parsing();
    printf("PASS kfd_mgpu va2m + contig CPU tests\n");
    return 0;
}
"""


def _require_tools():
    for tool in ("nasm", "gcc", "nm"):
        if shutil.which(tool) is None:
            pytest.skip(f"requires {tool}")


def test_kfd_mgpu_assembles_clean_and_zero_libc(tmp_path: Path) -> None:
    _require_tools()
    obj = tmp_path / "kfd_mgpu.o"
    subprocess.run(
        ["nasm", *NASM_FLAGS, str(KFD_MGPU_ASM), "-o", str(obj)],
        check=True,
    )
    nm_undef = subprocess.run(["nm", "-u", str(obj)], capture_output=True, text=True, check=True)
    assert nm_undef.stdout.strip() == "", f"unexpected external symbols:\n{nm_undef.stdout}"

    nm_def = subprocess.run(["nm", "--defined-only", "-g", str(obj)], capture_output=True, text=True, check=True)
    globals_set = {line.split()[-1] for line in nm_def.stdout.splitlines() if line.strip()}
    for expected in ("kfd_mgpu_init", "kfd_mgpu_alloc_vram", "kfd_mgpu_alloc_vram_p2p", "g_vram_contig"):
        assert expected in globals_set
    # Keep internal override/counter symbols private (do not bloat exported ELF symbol table)
    for private in (
        "g_vram_contig_max",
        "g_vram_contig_asked_cnt",
        "g_vram_contig_asked_bytes",
        "g_vram_contig_fb_cnt",
        "g_vram_contig_fb_bytes",
        "kfd_mgpu_log_vram_contig_stats",
    ):
        assert private not in globals_set


def test_kfd_consts_and_fallback_structure() -> None:
    src = KFD_MGPU_ASM.read_text()
    m = re.search(r"%define\s+KFD_MEM_CONTIGUOUS\s+(0x[0-9a-fA-F]+)", src)
    assert m is not None, "KFD_MEM_CONTIGUOUS missing from kfd_mgpu.asm"
    assert int(m.group(1), 16) == (1 << 23)

    # Both m_alloc_one and kfd_mgpu_alloc_vram_p2p count asked + fallback and retry once on failure
    ask = _block("m_alloc_one", "bt r14d,23", ".no_ask_cnt")
    assert "g_vram_contig_asked_cnt" in ask and "g_vram_contig_asked_bytes" in ask
    retry = _block("m_alloc_one", "test r14d,KFD_MEM_CONTIGUOUS", ".alloc_ok")
    assert retry.index("and r14d,~KFD_MEM_CONTIGUOUS") < retry.index("AMDKFD_IOC_ALLOC_MEMORY_OF_GPU")
    assert retry.index("AMDKFD_IOC_ALLOC_MEMORY_OF_GPU") < retry.index("g_vram_contig_fb_cnt")
    assert "g_vram_contig_fb_bytes" in retry

    ask_p2p = _block("kfd_mgpu_alloc_vram_p2p", "bt ecx,23", ".p2p_no_ask_cnt")
    assert "g_vram_contig_asked_cnt" in ask_p2p and "g_vram_contig_asked_bytes" in ask_p2p
    retry = _block("kfd_mgpu_alloc_vram_p2p", "test dword [rdx+36],KFD_MEM_CONTIGUOUS", ".p2p_alloc_ok")
    assert retry.index("mov eax,[rsp+12]\n    mov dword [rdx+36],eax") < retry.index("AMDKFD_IOC_ALLOC_MEMORY_OF_GPU")
    assert retry.index("AMDKFD_IOC_ALLOC_MEMORY_OF_GPU") < retry.index("g_vram_contig_fb_cnt")
    assert "g_vram_contig_fb_bytes" in retry


def test_kfd_va2m_and_contig_live_helpers(tmp_path: Path) -> None:
    _require_tools()
    shim_asm = tmp_path / "shim.asm"
    contig = "cmp dword [g_vram_contig],0"
    shim_asm.write_text(
        SHIM_ASM.replace("@ALLOC_VRAM_CONTIG@", _block("kfd_mgpu_alloc_vram", contig, ".no_contig"))
        .replace("@P2P_CONTIG@", _block("kfd_mgpu_alloc_vram_p2p", "mov ecx,[rsp+12]", ".p2p_no_contig"))
        .replace("@INIT_OPTS@", _block("kfd_mgpu_init", "mov dword [g_va_2m],1", ".vram_contig_done"))
        .replace("@FINI_VC_STATS@", _block("kfd_mgpu_fini", "cmp dword [g_vram_contig_max_set],0", ".no_vc_stats"))
    )
    shim_o = tmp_path / "shim.o"
    subprocess.run(
        ["nasm", *NASM_FLAGS, str(shim_asm), "-o", str(shim_o)],
        check=True,
    )

    driver_c = tmp_path / "driver.c"
    driver_c.write_text(DRIVER_C)
    exe = tmp_path / "test_va2m_contig"
    subprocess.run(
        [
            "gcc",
            "-O2",
            "-Wall",
            "-Wextra",
            "-Werror",
            "-std=c11",
            "-no-pie",
            str(driver_c),
            str(shim_o),
            "-o",
            str(exe),
        ],
        check=True,
    )
    res = subprocess.run([str(exe)], capture_output=True, text=True, check=True)
    assert "PASS kfd_mgpu va2m + contig CPU tests" in res.stdout
