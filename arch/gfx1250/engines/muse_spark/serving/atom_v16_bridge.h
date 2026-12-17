/*
 * SPDX-License-Identifier: MIT
 * Copyright (C) 2024-2026, Advanced Micro Devices, Inc. All rights reserved.
 *
 * atom_v16_bridge.h — Freestanding Zero-Libc C11 Bridge for ATOM SWA 2tg
 * Paged Attention on 4x gfx1250 SPX (TP4/EP4).
 *
 * Adapted from ROCm/aiter (MIT License, see kernels/aiter/LICENSE):
 *   - aiter/csrc/py_itfs_cu/asm_pa_decode_bf16.cu (HmSwaKernelArgs ABI)
 *   - aiter/aiter/ops/attention.py                (256-tok KV swizzle layout)
 *
 * Linkable into BOTH:
 *   1. -static -nostdlib muse_spark_kfd (ZERO libc symbols, ZERO heap allocs)
 *   2. CPU-only verification harness    (ZERO KFD/DRI symbols, device-free bwrap)
 */
#ifndef ATOM_V16_BRIDGE_H
#define ATOM_V16_BRIDGE_H

#include <stddef.h>
#include <stdint.h>

enum {
    ATOM_V16_HEAD_DIM           = 64,
    ATOM_V16_PAGE_TOKS          = 256,
    ATOM_V16_GQA                = 8,
    ATOM_V16_KV_HEADS           = 4,
    ATOM_V16_Q_HEADS            = 32,
    ATOM_V16_Q_LEN              = 8,
    ATOM_V16_KV_HEAD_BYTES      = ATOM_V16_PAGE_TOKS * ATOM_V16_HEAD_DIM,        /* 16384 B */
    ATOM_V16_PAGE_STRIDE_B      = 2 * ATOM_V16_KV_HEADS * ATOM_V16_KV_HEAD_BYTES,/* 131072 B */
    ATOM_V16_V_OFFSET_B         = ATOM_V16_KV_HEADS * ATOM_V16_KV_HEAD_BYTES,    /* 65536 B */
    ATOM_V16_MAX_REQS           = 64,
    ATOM_V16_MAX_PAGES_REQ      = 4160,                                          /* 4160 * 256 = 1,064,960 */
    ATOM_V16_MAX_BATCH          = 8,
    ATOM_V16_ELF_MAX_LOADS      = 8,
    ATOM_V16_RADIX_NULL         = 0xFFFFFFFFu,

    /* ATOM SWA 2tg no-preload (16-page/slot injective ring across 46 SWA layers) */
    ATOM_V16_N_SWA_LAYERS       = 46,
    ATOM_V16_SWA_RING_PAGES     = 16,                                            /* 16 * 256 = 4096 == CB_MAX_M */
    ATOM_V16_SWA_POOL_PAGES     = ATOM_V16_MAX_REQS * ATOM_V16_SWA_RING_PAGES,   /* 1024 pages = 5.75 GiB / 46L */
    ATOM_V16_SWA_WINDOW_SZ      = 2048,
    ATOM_V16_SWA_WIN_LEFT       = 2047,
    ATOM_V16_SWA_WAVES          = 8,
    ATOM_V16_SWA_BLOCK_X        = 32 * ATOM_V16_SWA_WAVES,                       /* 256 */
    ATOM_V16_SWA_SLOTS          = 3,
    ATOM_V16_SWA_LDS_BYTES      = ATOM_V16_SWA_WAVES * (ATOM_V16_SWA_SLOTS * 8192), /* 196608 B */
    ATOM_V16_SWA_2TG_WGS_B1     = 2 * ATOM_V16_KV_HEADS,                         /* 8 WGs at B=1 */
    ATOM_V16_SWA_REPACK_MAX_P16 = 128                                            /* 128 * 16 = 2048 tokens */
};

typedef struct {
    uint64_t p_offset;
    uint64_t p_vaddr;
    uint64_t p_filesz;
    uint64_t p_memsz;
    uint32_t p_flags;
    uint32_t _pad;
} AtomV16ElfLoadSeg;

typedef struct {
    uint32_t          n_loads;
    uint32_t          _pad0;
    AtomV16ElfLoadSeg loads[ATOM_V16_ELF_MAX_LOADS];
    uint64_t          mem_extent;
    uint64_t          kd_vaddr;
    uint64_t          text_vaddr;
    uint64_t          text_size;
    uint32_t          group_seg_fixed;
    uint32_t          priv_seg_fixed;
    uint32_t          kernarg_size;
    uint32_t          _pad1;
    int64_t           entry_byte_off;
    uint32_t          rsrc3;
    uint32_t          rsrc1;
    uint32_t          rsrc2;
    uint16_t          kernel_props;
    uint16_t          kernarg_preload;
} AtomV16CoInfo;

_Static_assert(sizeof(AtomV16ElfLoadSeg) == 40, "AtomV16ElfLoadSeg must be 40 B");
_Static_assert(offsetof(AtomV16CoInfo, mem_extent) == 0x148 &&
               offsetof(AtomV16CoInfo, kd_vaddr)   == 0x150 &&
               sizeof(AtomV16CoInfo) <= 512,
               "AtomV16CoInfo ABI offsets");

/* AttnTileDesc matching serving/scheduler_consts.inc */
typedef struct {
    uint32_t tok_offset;
    uint32_t seq_pos;
    uint32_t req_slot;
    uint32_t tile_m;
} AtomV16TileDesc;

/* Exact 144 B ATOM SWA 2tg no-preload kernel arguments */
typedef struct {
    uint64_t output;        /* 0x00 bf16 [B*q_len, 32, 64] */
    uint64_t query;         /* 0x08 fp8  [B*q_len, 32, 64] */
    uint64_t kv;            /* 0x10 KV page buffer (K base) */
    uint64_t context_lens;  /* 0x18 int32 [B] */
    uint64_t kv_indptr;     /* 0x20 int32 [>=B], first kv_indices entry (256-tok page units) */
    uint64_t kv_indices;    /* 0x28 int32 [64 * 4160] static ring table */
    uint32_t page_stride;   /* 0x30 131072 */
    uint32_t kv_heads;      /* 0x34 4 */
    uint32_t q_len;         /* 0x38 8 */
    int32_t  window_left;   /* 0x3C 2047 (2048-token window inclusive) */
    float    scales[4];     /* 0x40 {0.125f, 1.0f, 1.0f, 1.0f} */
    uint32_t v_offset;      /* 0x50 65536 */
    uint32_t query_stride;  /* 0x54 2048 */
    uint32_t output_stride; /* 0x58 4096 */
    uint32_t batch;         /* 0x5C 1..8 */
    uint64_t order;         /* 0x60 0 */
    uint64_t reserved[3];   /* 0x68 0 */
    uint64_t gate;          /* 0x80 bf16 gate rows [B*q_len, 32, 64] */
    uint32_t gate_stride;   /* 0x88 4096 */
    float    eps;           /* 0x8C 1e-5f */
} AtomV16HmSwaKernelArgs;

_Static_assert(sizeof(AtomV16HmSwaKernelArgs) == 144, "AtomV16HmSwaKernelArgs must be 144 B");
_Static_assert(offsetof(AtomV16HmSwaKernelArgs, output)        == 0x00 &&
               offsetof(AtomV16HmSwaKernelArgs, query)         == 0x08 &&
               offsetof(AtomV16HmSwaKernelArgs, kv)            == 0x10 &&
               offsetof(AtomV16HmSwaKernelArgs, context_lens)  == 0x18 &&
               offsetof(AtomV16HmSwaKernelArgs, kv_indptr)     == 0x20 &&
               offsetof(AtomV16HmSwaKernelArgs, kv_indices)    == 0x28 &&
               offsetof(AtomV16HmSwaKernelArgs, page_stride)   == 0x30 &&
               offsetof(AtomV16HmSwaKernelArgs, kv_heads)      == 0x34 &&
               offsetof(AtomV16HmSwaKernelArgs, q_len)         == 0x38 &&
               offsetof(AtomV16HmSwaKernelArgs, window_left)   == 0x3C &&
               offsetof(AtomV16HmSwaKernelArgs, scales)        == 0x40 &&
               offsetof(AtomV16HmSwaKernelArgs, v_offset)      == 0x50 &&
               offsetof(AtomV16HmSwaKernelArgs, query_stride)  == 0x54 &&
               offsetof(AtomV16HmSwaKernelArgs, output_stride) == 0x58 &&
               offsetof(AtomV16HmSwaKernelArgs, batch)         == 0x5C &&
               offsetof(AtomV16HmSwaKernelArgs, order)         == 0x60 &&
               offsetof(AtomV16HmSwaKernelArgs, gate)          == 0x80 &&
               offsetof(AtomV16HmSwaKernelArgs, gate_stride)   == 0x88 &&
               offsetof(AtomV16HmSwaKernelArgs, eps)           == 0x8C,
               "AtomV16HmSwaKernelArgs offsets");

typedef struct {
    const AtomV16TileDesc *tiles;         /* +0x00 */
    uint32_t               M;             /* +0x08 */
    uint32_t               n_tiles;       /* +0x0C */
    uint64_t               n_decode_reqs; /* +0x10 */
    uint32_t               n_gpus;        /* +0x18 */
    uint32_t               fp8_kv_en;     /* +0x1C */
    uint32_t               atom_swa_en;   /* +0x20 */
    uint32_t               sticky_off;    /* +0x24 */
    uint32_t               max_batch;     /* +0x28 */
    uint32_t               _pad0;         /* +0x2C */
    int32_t               *ctx_lens_dst;  /* +0x30 int32[8] */
    int32_t               *kv_indptr_dst; /* +0x38 int32[8] */
} AtomV16SwaPlanIn;

_Static_assert(offsetof(AtomV16SwaPlanIn, tiles)         == 0x00 &&
               offsetof(AtomV16SwaPlanIn, M)             == 0x08 &&
               offsetof(AtomV16SwaPlanIn, n_tiles)       == 0x0C &&
               offsetof(AtomV16SwaPlanIn, n_decode_reqs) == 0x10 &&
               offsetof(AtomV16SwaPlanIn, n_gpus)        == 0x18 &&
               offsetof(AtomV16SwaPlanIn, fp8_kv_en)     == 0x1C &&
               offsetof(AtomV16SwaPlanIn, atom_swa_en)   == 0x20 &&
               offsetof(AtomV16SwaPlanIn, sticky_off)    == 0x24 &&
               offsetof(AtomV16SwaPlanIn, max_batch)     == 0x28 &&
               offsetof(AtomV16SwaPlanIn, ctx_lens_dst)  == 0x30 &&
               offsetof(AtomV16SwaPlanIn, kv_indptr_dst) == 0x38 &&
               sizeof(AtomV16SwaPlanIn) == 0x40,
               "AtomV16SwaPlanIn ABI offsets");

typedef struct {
    uint32_t active;                        /* +0x00 */
    uint32_t batch;                         /* +0x04 */
    uint32_t req_slots[ATOM_V16_MAX_BATCH]; /* +0x08..+0x27 */
    uint32_t ctx_lens[ATOM_V16_MAX_BATCH];  /* +0x28..+0x47 */
} AtomV16SwaPlanOut;

_Static_assert(offsetof(AtomV16SwaPlanOut, active)    == 0x00 &&
               offsetof(AtomV16SwaPlanOut, batch)     == 0x04 &&
               offsetof(AtomV16SwaPlanOut, req_slots) == 0x08 &&
               offsetof(AtomV16SwaPlanOut, ctx_lens)  == 0x28 &&
               sizeof(AtomV16SwaPlanOut) == 0x48,
               "AtomV16SwaPlanOut ABI offsets");

typedef struct {
    uint64_t out_bf16;      /* +0x00 */
    uint64_t q_fp8;         /* +0x08 */
    uint64_t gate_bf16;     /* +0x10 */
    uint64_t kv_layer_base; /* +0x18 */
    uint64_t ctx_lens_va;   /* +0x20 */
    uint64_t kv_indptr_va;  /* +0x28 */
    uint64_t kv_indices_va; /* +0x30 */
    uint32_t batch;         /* +0x38 */
    uint32_t _pad0;         /* +0x3C */
} AtomV16SwaKaParams;

_Static_assert(offsetof(AtomV16SwaKaParams, out_bf16)      == 0x00 &&
               offsetof(AtomV16SwaKaParams, q_fp8)         == 0x08 &&
               offsetof(AtomV16SwaKaParams, gate_bf16)     == 0x10 &&
               offsetof(AtomV16SwaKaParams, kv_layer_base) == 0x18 &&
               offsetof(AtomV16SwaKaParams, ctx_lens_va)   == 0x20 &&
               offsetof(AtomV16SwaKaParams, kv_indptr_va)  == 0x28 &&
               offsetof(AtomV16SwaKaParams, kv_indices_va) == 0x30 &&
               offsetof(AtomV16SwaKaParams, batch)         == 0x38 &&
               sizeof(AtomV16SwaKaParams) == 0x40,
               "AtomV16SwaKaParams ABI offsets");

/* Freestanding exported API */
int32_t  atom_v16_swa_co_parse(const uint8_t *co, uint64_t co_len, AtomV16CoInfo *out);
int32_t  atom_v16_co_map(const uint8_t *co, uint64_t co_len, const AtomV16CoInfo *info,
                         uint8_t *vram_base, uint64_t vram_size);
void     atom_v16_swa_init_bt(uint32_t *swa_bt_64x4160);
void     atom_v16_swa_reset(void);
void     atom_v16_swa_release_slot(uint32_t req_slot);
void     atom_v16_swa_reap_slots(const uint8_t *sched_reqs_base, uint32_t max_reqs);
int64_t  atom_v16_swa_sync_slot(uint32_t req_slot, uint64_t req_id, uint64_t admit_step,
                                uint32_t target_toks, uint32_t radix_hit_pages,
                                const uint32_t *bt_swa_row);
uint32_t atom_v16_swa_slot_is_valid(uint32_t req_slot);
uint32_t atom_v16_swa_any_slot_active_in_tiles(const AtomV16TileDesc *tiles, uint32_t n_tiles);
int32_t  atom_v16_swa_plan_step(const AtomV16SwaPlanIn *in, AtomV16SwaPlanOut *out);
void     atom_v16_swa_fill_ka(AtomV16HmSwaKernelArgs *ka, const AtomV16SwaKaParams *p);

#endif /* ATOM_V16_BRIDGE_H */
