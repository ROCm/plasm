"""CPU unit tests for TP4 per-GPU VRAM metadata mirroring (CB_META_VRAM).

Extracts the live CB_META_VRAM implementation and draft metadata upload/base
selection from muse_batch_816b.asm, assembles them with NASM, and verifies:
  - Env parser (PLASM_META_VRAM, PLASM_DF_META_VRAM, PLASM_DF_META_FULL;
    malformed/duplicate exit 64).
  - Clean write-skip protection via mprotect(PROT_READ) on mirrored page tables.
  - Same-slot equal-length reuse mutations and 3,600 randomized multi-slot steps
    covering evictions, sliding prefix releases, rewinds, shared pages, and
    asymmetric active readers across boundary strides (1..66560).
  - Draft Phase A/B VRAM metadata mirroring (PLASM_DF_META_VRAM and
    PLASM_DF_META_FULL), base-pointer selection, GTT preservation, equal-length
    refresh, and fallback when target mirrors are inactive.
  - OOM fallback on every rank (0..3) and invalid argument bounds rejection.
"""
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).resolve().parents[4]
MUSE_DIR = REPO_ROOT / "arch/gfx1250/engines/muse_spark"
BATCH_ASM = MUSE_DIR / "serving/muse_batch_816b.asm"

HARNESS_ASM_HEADER = """\
bits 64
default rel
%include "muse_batch_consts.inc"
%include "kfd_consts.inc"
%define MS_N_LAYER 62
%define CB_SM_TOK_IDS 0
%define CB_SM_TOK_META 0x4000
%define CB_SM_ATTN_TILES 0xC000
%define CB_SM_DF_CTX_IDX 0x10000
%define CB_SM_DF_CTX_META 0x14000
%define CB_SM_DF_TOK_IDS 0x1C000
%define CB_SM_DF_SLOTS 0x1D000
%define CB_SM_DF_BASEPOS 0x1D400
%define CB_SM_LM_ROWS 0x1E000
%define DF_MASK_TOKEN_ID 200002
extern cb_fp8_kv_enabled
extern kfd_mgpu_alloc_vram, cb_shared_meta, g_n_gpus, cb_ep_remap_gpu
global cb_meta_publish, cb_meta_sm, cb_meta_full, cb_meta_swa, cb_meta_ep
global cb_meta_nomem, cb_df_meta_full_act
"""

HARNESS_C = r"""
#include <assert.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

typedef uint32_t U;
typedef unsigned char B;
typedef uint64_t Q;

enum {
    WIDTH = 66560,
    SLOTS = 64,
    MAX = WIDTH * SLOTS,
    PLANE = 4 * MAX,
    EP_OFF = 0x2C000,
    FULL = 0x30000,
    SWA = FULL + PLANE,
    SIZE = SWA + PLANE,
};

typedef struct {
    U *id;
    Q *meta;
    U *tiles, *full, *swa, *out;
    U m, n, req, width, capture, lmstart;
    Q ndecode;
    U *lm;
    U nlm, pad;
} Args;

_Static_assert(sizeof(Args) == 96 && offsetof(Args, width) == 60, "CbBatchArgs ABI");

typedef struct {
    U *ctx_src_idx;
    Q *ctx_tok_meta;
    U *cur_toks;
    Q *req_slots;
    Q *req_base_pos;
    U *out_draft_ids;
    U n_ctx;
    U c_draft;
} DfArgs;

_Static_assert(sizeof(DfArgs) == 56 && offsetof(DfArgs, c_draft) == 52, "CbDfArgs ABI");

static B sm[524288], map[2][16384], *mem[4];
static U f[MAX], w[MAX], lms[4096];

B *cb_shared_meta = sm;
B *cb_ep_remap_gpu = NULL;
int g_n_gpus = 4;
U cb_fp8_kv_enabled = 1;

extern U cb_meta_vram, cb_df_meta_vram, cb_df_meta_full, cb_meta_nomem, cb_df_meta_full_act;
extern int cb_meta_publish(Args *);
extern void cb_meta_env(char **);
extern U cb_df_meta_upload_test(const DfArgs *args, B **out_pb, B **out_full);
extern B *cb_meta_sm[4], *cb_meta_full[4], *cb_meta_swa[4], *cb_meta_ep[4];

static int fail_rank = -1;
static int allocations = 0;
static U seed = 7902;
static U steps = 0;

static U rnd(void) {
    seed = seed * 1664525u + 1013904223u;
    return seed ^ (seed >> 16);
}

void *kfd_mgpu_alloc_vram(int g, Q size, U flags) {
    assert(g == allocations && g < 4 && size == SIZE && flags != 0);
    allocations++;
    if (g == fail_rank) return NULL;
    B *p = mmap(NULL, size + 8192, PROT_READ | PROT_WRITE, MAP_ANONYMOUS | MAP_PRIVATE, -1, 0);
    assert(p != MAP_FAILED);
    assert(mprotect(p, 4096, PROT_NONE) == 0);
    assert(mprotect(p + 4096 + size, 4096, PROT_NONE) == 0);
    mem[g] = p + 4096;
    return mem[g];
}

static Args a = {.full = f, .swa = w, .m = 8, .n = 1, .req = 64, .width = WIDTH};
static Q *meta = (Q *)(sm + 0x4000);
static U *tile = (U *)(sm + 0xC000);

static void cover(U count) {
    assert(count > 0 && count <= 64);
    a.m = 8 * count;
    a.n = count;
    for (U i = 0; i < count; i++) {
        U slot = (i + 63) % 64;
        tile[i * 4 + 0] = i * 8;
        tile[i * 4 + 1] = rnd() % (a.width * 16 - 7);
        tile[i * 4 + 2] = slot;
        tile[i * 4 + 3] = 8;
        for (U t = 0; t < 8; t++) {
            meta[8 * i + t] = ((Q)slot << 32) + tile[i * 4 + 1] + t;
        }
    }
}

static void verify(void) {
    Q active = 0;
    for (U i = 0; i < a.n; i++) active |= 1ULL << tile[4 * i + 2];
    for (U i = 0; i < a.m; i++) active |= 1ULL << (meta[i] >> 32);

    U lo[64], hi[64] = {0};
    for (int s = 0; s < 64; s++) lo[s] = a.width;
    for (U i = 0; i < a.n + a.m; i++) {
        U pos = i < a.n ? tile[4 * i + 1] : (U)meta[i - a.n];
        U slot = i < a.n ? tile[4 * i + 2] : (U)(meta[i - a.n] >> 32);
        U num = i < a.n ? tile[4 * i + 3] : 1;
        U first = pos < 2048 ? 0 : (pos - 2048) / 16;
        U end = 1 + (pos + num - 1) / 16;
        if (first < lo[slot]) lo[slot] = first;
        if (end > hi[slot]) hi[slot] = end;
    }

    assert(cb_meta_publish(&a) == 0);
    steps++;

    for (int i = 0; i < 4; i++) {
        B *p = mem[i];
        if (!cb_meta_vram) {
            assert(cb_meta_sm[i] == sm && cb_meta_ep[i] == cb_ep_remap_gpu);
            assert(cb_meta_full[i] == (B *)a.full && cb_meta_swa[i] == (B *)a.swa);
            continue;
        }
        assert(cb_meta_sm[i] == p && cb_meta_full[i] == p + FULL && cb_meta_swa[i] == p + SWA);
        assert(cb_meta_ep[i] == (cb_ep_remap_gpu ? p + EP_OFF : NULL));
        if (cb_ep_remap_gpu) assert(memcmp(p + EP_OFF, cb_ep_remap_gpu, 62 * 256) == 0);
        assert(memcmp(p, sm, a.m * 4) == 0);
        assert(memcmp(p + 0x4000, meta, a.m * 8) == 0);
        assert(memcmp(p + 0xC000, tile, a.n * 16) == 0);
        if (a.lm) assert(memcmp(p + 0x1E000, sm + 0x1E000, a.nlm * 4) == 0);
        for (Q mask = active; mask; mask &= mask - 1) {
            int slot = __builtin_ctzll(mask);
            size_t off = (size_t)slot * a.width;
            U start = cb_fp8_kv_enabled ? lo[slot] : 0;
            U end = cb_fp8_kv_enabled ? hi[slot] : a.width;
            assert(memcmp(p + FULL + 4 * off, a.full + off, end * 4) == 0);
            assert(memcmp(p + SWA + 4 * (off + start), a.swa + off + start, (end - start) * 4) == 0);
        }
    }
}

int main(int argc, char **argv) {
    if (argc > 1) {
        if (strcmp(argv[1], "env") == 0) {
            cb_meta_env(argv + 2);
            printf("ENV %u %u %u\n", cb_meta_vram, cb_df_meta_vram, cb_df_meta_full);
            return (int)cb_meta_vram;
        }
        if (strcmp(argv[1], "df") == 0) {
            static U ctx_idx[128], cur_toks[64], exp_tok_ids[64 * 8], exp_lm_rows[64 * 7];
            static Q ctx_meta[128], req_slots[64], req_base[64];
            memset(f, 0xFF, sizeof(f));
            memset(w, 0xFF, sizeof(w));
            cb_meta_vram = 1;
            cover(2);
            verify();
            assert(allocations == 4);

            for (U mode = 0; mode < 4; mode++) {
                U want_pb = mode & 1u;
                U want_full = (mode >> 1) & 1u;
                cb_df_meta_vram = want_pb;
                cb_df_meta_full = want_full;

                for (U rep = 0; rep < 2; rep++) {
                    U n_ctx = 17;
                    U c_draft = 5;
                    for (U i = 0; i < n_ctx; i++) {
                        ctx_idx[i] = 1000u + rep * 100u + mode * 10u + i;
                        ctx_meta[i] = ((Q)(i % 64) << 32) | (Q)(4096u + rep * 64u + i);
                    }
                    for (U r = 0; r < c_draft; r++) {
                        cur_toks[r] = 50000u + rep * 1000u + mode * 100u + r;
                        req_slots[r] = ((Q)(0x12340000u + rep * 16u + r) << 32) | (Q)(r * 3u + 1u);
                        req_base[r] = ((Q)(0x56780000u + rep * 16u + r) << 32) | (Q)(2048u + r * 32u);
                        exp_tok_ids[r * 8 + 0] = cur_toks[r];
                        for (U k = 1; k < 8; k++) {
                            exp_tok_ids[r * 8 + k] = 200002u;
                            exp_lm_rows[r * 7 + (k - 1)] = r * 8u + k;
                        }
                    }

                    /* Poison mirrors in draft metadata region before upload. */
                    for (int g = 0; g < 4; g++) {
                        memset(mem[g] + 0x10000, 0xA5, 0x18000);
                    }

                    DfArgs da = {
                        .ctx_src_idx = ctx_idx,
                        .ctx_tok_meta = ctx_meta,
                        .cur_toks = cur_toks,
                        .req_slots = req_slots,
                        .req_base_pos = req_base,
                        .out_draft_ids = NULL,
                        .n_ctx = n_ctx,
                        .c_draft = c_draft,
                    };
                    B *pb_base[4] = {0}, *full_base[4] = {0};
                    U pb_act = cb_df_meta_upload_test(&da, pb_base, full_base);
                    assert(pb_act == want_pb);
                    assert(cb_df_meta_full_act == want_full);

                    /* Host GTT copy is always populated in all modes. */
                    assert(memcmp(sm + 0x10000, ctx_idx, n_ctx * 4) == 0);
                    assert(memcmp(sm + 0x14000, ctx_meta, n_ctx * 8) == 0);
                    assert(memcmp(sm + 0x1C000, exp_tok_ids, c_draft * 32) == 0);
                    assert(memcmp(sm + 0x1D000, req_slots, c_draft * 8) == 0);
                    assert(memcmp(sm + 0x1D400, req_base, c_draft * 8) == 0);
                    assert(memcmp(sm + 0x1E000, exp_lm_rows, c_draft * 28) == 0);

                    for (int g = 0; g < 4; g++) {
                        assert(pb_base[g] == (want_pb ? mem[g] : sm));
                        assert(full_base[g] == (want_full ? mem[g] : sm));
                        if (want_pb) {
                            assert(memcmp(mem[g] + 0x1D000, req_slots, c_draft * 8) == 0);
                            assert(memcmp(mem[g] + 0x1D400, req_base, c_draft * 8) == 0);
                        } else {
                            assert(mem[g][0x1D000] == 0xA5);
                            assert(mem[g][0x1D400] == 0xA5);
                        }
                        if (want_full) {
                            assert(memcmp(mem[g] + 0x10000, ctx_idx, n_ctx * 4) == 0);
                            assert(memcmp(mem[g] + 0x14000, ctx_meta, n_ctx * 8) == 0);
                            assert(memcmp(mem[g] + 0x1C000, exp_tok_ids, c_draft * 32) == 0);
                            assert(memcmp(mem[g] + 0x1E000, exp_lm_rows, c_draft * 28) == 0);
                        } else {
                            assert(mem[g][0x10000] == 0xA5);
                            assert(mem[g][0x14000] == 0xA5);
                            assert(mem[g][0x1C000] == 0xA5);
                            assert(mem[g][0x1E000] == 0xA5);
                        }
                    }
                }
            }

            /* Phase A only (c_draft == 0): phase_b inactive, full active when enabled. */
            cb_df_meta_vram = 1;
            cb_df_meta_full = 1;
            DfArgs a_only = {
                .ctx_src_idx = ctx_idx,
                .ctx_tok_meta = ctx_meta,
                .n_ctx = 9,
                .c_draft = 0,
            };
            B *pb_base[4] = {0}, *full_base[4] = {0};
            assert(cb_df_meta_upload_test(&a_only, pb_base, full_base) == 0);
            assert(cb_df_meta_full_act == 1);
            for (int g = 0; g < 4; g++) {
                assert(pb_base[g] == sm && full_base[g] == mem[g]);
                assert(memcmp(mem[g] + 0x10000, ctx_idx, 9 * 4) == 0);
                assert(memcmp(mem[g] + 0x14000, ctx_meta, 9 * 8) == 0);
            }

            /* Target VRAM mirror disabled -> both draft mirrors fall back to GTT. */
            cb_meta_vram = 0;
            DfArgs fb = {
                .ctx_src_idx = ctx_idx,
                .ctx_tok_meta = ctx_meta,
                .cur_toks = cur_toks,
                .req_slots = req_slots,
                .req_base_pos = req_base,
                .n_ctx = 4,
                .c_draft = 2,
            };
            assert(cb_df_meta_upload_test(&fb, pb_base, full_base) == 0);
            assert(cb_df_meta_full_act == 0);
            for (int g = 0; g < 4; g++) {
                assert(pb_base[g] == sm && full_base[g] == sm);
            }

            /* nomem fallback -> both draft mirrors fall back to GTT. */
            cb_meta_vram = 1;
            cb_meta_nomem = 1;
            assert(cb_df_meta_upload_test(&fb, pb_base, full_base) == 0);
            assert(cb_df_meta_full_act == 0);
            for (int g = 0; g < 4; g++) {
                assert(pb_base[g] == sm && full_base[g] == sm);
            }

            printf("DF_META_PASS\n");
            return 0;
        }
        fail_rank = atoi(argv[1]);
        cb_meta_vram = 1;
        cover(1);
        assert(cb_meta_publish(&a) == -12 && allocations == fail_rank + 1);
        assert(cb_meta_publish(&a) == -12 && allocations == fail_rank + 1);
        cb_meta_vram = 0;
        verify();
        return 0;
    }

    for (U i = 0; i < sizeof(sm); i++) sm[i] = (B)rnd();
    for (U i = 0; i < sizeof(map[0]); i++) {
        map[0][i] = (B)rnd();
        map[1][i] = (B)rnd();
    }
    memset(f, 0xFF, sizeof(f));
    memset(w, 0xFF, sizeof(w));

    /* Mode 0 does not allocate. */
    cover(64);
    verify();
    assert(allocations == 0);

    /* Mode 1 allocates all 4 rank mirrors and skips clean page-table stores. */
    cb_meta_vram = 1;
    a.nlm = 512;
    a.lm = lms;
    cb_ep_remap_gpu = map[0];
    verify();
    assert(allocations == 4);
    for (int i = 0; i < 4; i++) assert(mprotect(mem[i] + FULL, 2 * PLANE, PROT_READ) == 0);
    verify();
    for (int i = 0; i < 4; i++) assert(mprotect(mem[i] + FULL, 2 * PLANE, PROT_READ | PROT_WRITE) == 0);

    /* Same-slot equal-length reuse: A -> B -> C -> A page table mutation at identical seq_pos. */
    cb_fp8_kv_enabled = 1;
    a.width = WIDTH;
    a.m = 8;
    a.n = 1;
    tile[0] = 0; tile[1] = 1024; tile[2] = 0; tile[3] = 8;
    for (U t = 0; t < 8; t++) meta[t] = 1024 + t;
    for (U p = 0; p < 65; p++) { f[p] = 100 + p; w[p] = 500 + p; }
    verify();
    for (U p = 0; p < 65; p++) { f[p] = 200 + p; w[p] = 600 + p; }
    verify();
    for (U p = 0; p < 65; p++) { f[p] = 300 + p; w[p] = 700 + p; }
    verify();
    for (U p = 0; p < 65; p++) { f[p] = 100 + p; w[p] = 500 + p; }
    verify();

    /* Toggle off -> mutate -> toggle on must catch mutations made while disabled. */
    cover(1);
    cb_meta_vram = 0;
    f[63 * WIDTH + WIDTH - 1] = 1234;
    w[63 * WIDTH] = 0;
    verify();
    cb_meta_vram = 1;
    verify();

    /* Max tile and LM-row boundaries. */
    a.m = 4096;
    a.n = 576;
    a.nlm = 4096;
    for (U i = 0; i < a.m; i++) meta[i] = (Q)(i & 63) << 32;
    for (U i = 0; i < a.n; i++) {
        tile[i * 4 + 0] = i * 8;
        tile[i * 4 + 1] = 8 * i;
        tile[i * 4 + 2] = i & 63;
        tile[i * 4 + 3] = 8;
    }
    verify();
    a.nlm = 8;

    /* 3,600 randomized mutation steps across boundary widths. */
    const U widths[12] = {1, 3, 4, 5, 17, 257, 513, 1025, 2049, 4096, WIDTH, 511};
    for (U step = 0; step < 3600; step++) {
        if (step % 100 == 0) a.width = widths[(step / 100) % 12];
        cover(1 + rnd() % 4);
        cb_meta_vram = (rnd() % 7) != 0;
        cb_fp8_kv_enabled = (step % 11) != 0;
        cb_ep_remap_gpu = (rnd() % 4) ? map[(step / 37) % 2] : NULL;
        a.lm = (rnd() % 3) ? lms : NULL;
        for (U i = 0; i < a.n; i++) {
            U slot = rnd() % 64;
            U base = slot * a.width;
            tile[i * 4 + 2] = slot;
            for (U j = 0; j < 8; j++) meta[i * 8 + j] = ((Q)slot << 32) | (rnd() % (a.width * 16));
            U col = rnd() % a.width;
            switch (rnd() % 7) {
                case 0: f[base + col] = w[base + col] = 0xFFFFFFFFu; break;
                case 1: memset(w + base, 0xFF, col * 4); break;
                case 2: memset(f + base + col, 0xFF, 4 * (a.width - col)); break;
                case 3: f[base + col] = f[(rnd() % 64) * a.width + col]; break;
                case 4: memset(w + base, 0xFF, 4 * a.width); memset(f + base, 0xFF, 4 * a.width); break;
                default: f[base + col] = rnd() % 262144; w[base + col] = rnd() % 262144; break;
            }
        }
        if (step % 29 == 0) meta[0] = (Q)(rnd() % 64) << 32;
        sm[0]++;
        sm[0x1E003]++;
        verify();
    }

    /* Bounds negatives. */
    cb_meta_vram = 1;
    cover(1);
    a.req = 63; assert(cb_meta_publish(&a) == -22);
    a.req = 64; tile[2] = 64; assert(cb_meta_publish(&a) == -22);
    tile[2] = 63;
    a.width = 0; assert(cb_meta_publish(&a) == -22);
    a.width = WIDTH + 1; assert(cb_meta_publish(&a) == -22);
    g_n_gpus = 3; assert(cb_meta_publish(&a) == -22); g_n_gpus = 4;
    a.width = WIDTH;
    cover(1);
    tile[1] = UINT32_MAX; assert(cb_meta_publish(&a) == -22);
    tile[1] = WIDTH * 16 - 7; assert(cb_meta_publish(&a) == -22);
    tile[1] = WIDTH * 16 - 8; verify();
    tile[3] = 0; assert(cb_meta_publish(&a) == -22);
    tile[3] = 9; assert(cb_meta_publish(&a) == -22);

    /* Out-of-window mutations defer until entering visibility. */
    cb_fp8_kv_enabled = 1;
    cover(1);
    tile[1] = 74000;
    for (U i = 0; i < 8; i++) meta[i] = ((Q)63 << 32) + 74000 + i;
    verify();
    U *dst_swa = (U *)cb_meta_swa[0] + 63 * WIDTH;
    U *dst_full = (U *)cb_meta_full[0] + 63 * WIDTH;
    w[63 * WIDTH] = dst_swa[0] ^ 42;
    f[MAX - 1] = dst_full[WIDTH - 1] ^ 42;
    verify();
    assert(w[63 * WIDTH] != dst_swa[0] && f[MAX - 1] != dst_full[WIDTH - 1]);
    tile[1] = 0;
    verify();
    assert(w[63 * WIDTH] == dst_swa[0]);
    tile[1] = WIDTH * 16 - 8;
    verify();
    assert(f[MAX - 1] == dst_full[WIDTH - 1]);

    printf("PASS %u snapshots\n", steps);
    return 0;
}
"""


def _extract_meta_block() -> str:
    text = BATCH_ASM.read_text()
    start_marker = "%ifdef CB_META_VRAM\n%ifndef MS_SPX_TP4"
    start = text.index(start_marker)
    lines = text[start:].splitlines(keepends=True)
    depth = 0
    out = []
    for line in lines:
        s = line.strip()
        if re.match(r"^%if", s):
            depth += 1
        elif s == "%endif":
            depth -= 1
        out.append(line)
        if depth == 0:
            break
    assert depth == 0 and "cb_meta_publish:" in "".join(out)
    return "".join(out)


def _extract_df_upload_block() -> str:
    text = BATCH_ASM.read_text()
    m_start = text.index("%macro CB_DF_PHASE_B_BASE 0\n")
    m_end = text.index("muse_cb_dflash2_step:\n", m_start)
    macros = text[m_start:m_end]

    u_start = text.index("%ifdef CB_META_VRAM\n%if CB_SM_DF_CTX_IDX", m_end)
    u_end = text.index("\n.up_fence:\n", u_start)
    upload = text[u_start:u_end]

    return f"""
{macros}
global cb_df_meta_upload_test
cb_df_meta_upload_test:
    ; rdi = const CbDfArgs*, rsi = B **out_pb[4], rdx = B **out_full[4]
    ; returns eax = [rsp + 20] (phase B mirror active flag)
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48
    mov r12, rdi
    mov r14, rsi
    mov r15, rdx
    mov eax, [r12 + CbDfArgs.n_ctx]
    mov [rsp + 8], eax
    mov ecx, [r12 + CbDfArgs.c_draft]
    mov [rsp + 12], ecx
    shl ecx, 3
    mov [rsp + 16], ecx
    mov r13, [cb_shared_meta]
    mov [rsp + 32], r13
{upload}
.up_fence:
    xor ebx, ebx
.probe_lp:
    CB_DF_PHASE_B_BASE
    mov [r14 + rbx*8], rdx
    CB_DF_FULL_BASE
    mov [r15 + rbx*8], rdx
    inc ebx
    cmp ebx, 4
    jb .probe_lp
    mov eax, [rsp + 20]
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
"""


@pytest.fixture(scope="module")
def meta_harness_bin():
    nasm = shutil.which("nasm")
    gcc = shutil.which("gcc")
    if not nasm or not gcc:
        pytest.skip("nasm and gcc required")

    with tempfile.TemporaryDirectory() as tmp:
        td = Path(tmp)
        asm_path = td / "meta_harness.asm"
        obj_path = td / "meta_harness.o"
        c_path = td / "meta_harness.c"
        bin_path = td / "meta_harness"

        asm_src = (
            HARNESS_ASM_HEADER
            + _extract_meta_block()
            + "\nsection .text\n"
            + _extract_df_upload_block()
            + "\nsection .note.GNU-stack noalloc noexec nowrite progbits\n"
        )
        asm_path.write_text(asm_src)
        c_path.write_text(HARNESS_C)

        subprocess.run(
            [
                nasm, "-f", "elf64", "-Wall", "-Werror",
                "-w-unknown-warning", "-w-reloc-rel", "-w-reloc-abs",
                "-DMS_SPX_TP4", "-DCB_META_VRAM",
                f"-I{MUSE_DIR / 'serving'}/",
                f"-I{REPO_ROOT / 'serving'}/",
                f"-I{REPO_ROOT / 'arch/gfx1250/runtime'}/",
                str(asm_path), "-o", str(obj_path),
            ],
            check=True,
        )
        subprocess.run(
            [
                gcc, "-O2", "-std=c11", "-Wall", "-Wextra", "-Werror",
                "-no-pie", "-Wl,-z,noexecstack",
                str(c_path), str(obj_path), "-o", str(bin_path),
            ],
            check=True,
        )
        yield bin_path


def test_meta_vram_mutations_and_bounds(meta_harness_bin):
    res = subprocess.run([str(meta_harness_bin)], check=True, capture_output=True, text=True)
    assert "PASS " in res.stdout


@pytest.mark.parametrize("fail_rank", [0, 1, 2, 3])
def test_meta_vram_oom_fallback(meta_harness_bin, fail_rank):
    res = subprocess.run([str(meta_harness_bin), str(fail_rank)], capture_output=True, text=True)
    assert res.returncode == 0, res.stderr


@pytest.mark.parametrize(
    "args,expected_rc,expected_triplet",
    [
        ([], 0, (0, 0, 0)),
        (["PLASM_META_VRAM=0"], 0, (0, 0, 0)),
        (["PLASM_META_VRAM=1"], 1, (1, 0, 0)),
        (["OTHER=1", "PLASM_META_VRAM=1"], 1, (1, 0, 0)),
        (["PLASM_DF_META_VRAM=1"], 0, (0, 1, 0)),
        (["PLASM_DF_META_FULL=1"], 0, (0, 0, 1)),
        (["PLASM_META_VRAM=1", "PLASM_DF_META_VRAM=1", "PLASM_DF_META_FULL=1"], 1, (1, 1, 1)),
        (["PLASM_META_VRAM=1", "PLASM_DF_META_VRAM=0", "PLASM_DF_META_FULL=1"], 1, (1, 0, 1)),
        (["PLASM_META_VRAM="], 64, None),
        (["PLASM_META_VRAM=2"], 64, None),
        (["PLASM_META_VRAM=01"], 64, None),
        (["PLASM_META_VRAM=1", "PLASM_META_VRAM=1"], 64, None),
        (["PLASM_META_VRAM=0", "PLASM_META_VRAM=1"], 64, None),
        (["PLASM_DF_META_VRAM="], 64, None),
        (["PLASM_DF_META_VRAM=2"], 64, None),
        (["PLASM_DF_META_VRAM=01"], 64, None),
        (["PLASM_DF_META_VRAM=1", "PLASM_DF_META_VRAM=0"], 64, None),
        (["PLASM_DF_META_FULL="], 64, None),
        (["PLASM_DF_META_FULL=2"], 64, None),
        (["PLASM_DF_META_FULL=01"], 64, None),
        (["PLASM_DF_META_FULL=1", "PLASM_DF_META_FULL=1"], 64, None),
    ],
)
def test_meta_vram_env_parser(meta_harness_bin, args, expected_rc, expected_triplet):
    res = subprocess.run([str(meta_harness_bin), "env", *args], capture_output=True, text=True)
    assert res.returncode == expected_rc
    if expected_triplet is not None:
        assert res.stdout.strip() == f"ENV {expected_triplet[0]} {expected_triplet[1]} {expected_triplet[2]}"


def test_df_meta_vram_upload_and_base_selection(meta_harness_bin):
    res = subprocess.run([str(meta_harness_bin), "df"], capture_output=True, text=True)
    assert res.returncode == 0, f"rc={res.returncode}\nstdout={res.stdout}\nstderr={res.stderr}"
    assert "DF_META_PASS" in res.stdout
