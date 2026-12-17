/*
 * SPDX-License-Identifier: MIT
 * Copyright (C) 2024-2026, Advanced Micro Devices, Inc. All rights reserved.
 *
 * atom_v16_bridge.c — Freestanding Zero-Libc C11 Bridge for ATOM SWA 2tg
 * Paged Attention on 4x gfx1250 SPX (TP4/EP4).
 *
 * Adapted from ROCm/aiter (MIT License, see kernels/aiter/LICENSE):
 *   - aiter/csrc/py_itfs_cu/asm_pa_decode_bf16.cu (HmSwaKernelArgs ABI)
 *   - aiter/aiter/ops/attention.py                (256-tok KV swizzle layout)
 *
 * Compile with:
 *   -O2 -std=c11 -ffreestanding -fno-builtin -fno-strict-aliasing
 *   -fno-tree-loop-distribute-patterns -fno-tree-vectorize
 *   -fno-tree-slp-vectorize -mstackrealign -mincoming-stack-boundary=3
 *   -fno-stack-protector -mno-red-zone -fno-pic -fno-pie -Wall -Wextra -Werror
 * Zero external / libc / libm / KFD / DRI symbols (nm -u must be empty!).
 */
#include "atom_v16_bridge.h"

/* Exact SchedReq offsets from serving/scheduler_consts.inc */
enum {
    V16_SR_REQ_ID_OFF     = 0x00u,
    V16_SR_STATE_OFF      = 0x08u,
    V16_SR_ADMIT_STEP_OFF = 0x48u,
    V16_SR_SIZE           = 128u,
    V16_REQ_STATE_PREFILL = 2u,
    V16_REQ_STATE_DECODE  = 3u,
    V16_SLOT_EMPTY        = 0u,
    V16_SLOT_ACTIVE       = 1u,
    V16_SLOT_OPTED_OUT    = 2u
};

/* ============================================================================
 * Freestanding zero-libc helpers (64-bit unaligned loops; -fno-builtin +
 * -fno-tree-loop-distribute-patterns keeps nm -u 100% empty!)
 * ============================================================================ */

typedef uint64_t __attribute__((aligned(1), may_alias)) v16_u64_u;

static void v16_zero_bytes(void *dst, size_t n) {
    uint8_t *p = (uint8_t *)dst;
    size_t q = n >> 3;
    v16_u64_u *p64 = (v16_u64_u *)p;
    for (size_t i = 0; i < q; i++) p64[i] = 0ULL;
    for (size_t i = q << 3; i < n; i++) p[i] = 0u;
}

static void v16_copy_bytes(void *dst, const void *src, size_t n) {
    uint8_t *d = (uint8_t *)dst;
    const uint8_t *s = (const uint8_t *)src;
    size_t q = n >> 3;
    v16_u64_u *d64 = (v16_u64_u *)d;
    const v16_u64_u *s64 = (const v16_u64_u *)s;
    for (size_t i = 0; i < q; i++) d64[i] = s64[i];
    for (size_t i = q << 3; i < n; i++) d[i] = s[i];
}

static int v16_streq(const char *a, const char *b) {
    while (*a && *b) {
        if (*a != *b) return 0;
        a++;
        b++;
    }
    return (*a == *b) ? 1 : 0;
}

static uint16_t v16_rd16(const uint8_t *p) {
    return (uint16_t)p[0] | ((uint16_t)p[1] << 8);
}

static uint32_t v16_rd32(const uint8_t *p) {
    return (uint32_t)p[0]
         | ((uint32_t)p[1] << 8)
         | ((uint32_t)p[2] << 16)
         | ((uint32_t)p[3] << 24);
}

static uint64_t v16_rd64(const uint8_t *p) {
    return (uint64_t)v16_rd32(p) | ((uint64_t)v16_rd32(p + 4) << 32);
}

/* ============================================================================
 * 1. AMDGPU ELF64 Code-Object (.co) PT_LOAD Parser & Mapper (SWA 2tg No-Preload)
 * ============================================================================ */

int32_t atom_v16_swa_co_parse(const uint8_t *co, uint64_t co_len, AtomV16CoInfo *out) {
    if (!co || co_len < 64ULL || !out) return 0;
    v16_zero_bytes(out, sizeof(*out));

    if (co[0] != 0x7Fu || co[1] != 'E' || co[2] != 'L' || co[3] != 'F') return 0;
    if (co[4] != 2u || co[5] != 1u || co[6] != 1u) return 0;
    if (co[7] != 64u) return 0;
    if (v16_rd16(co + 16) != 3u) return 0;   /* ET_DYN */
    if (v16_rd16(co + 18) != 224u) return 0; /* EM_AMDGPU */

    const uint64_t e_phoff     = v16_rd64(co + 32);
    const uint64_t e_shoff     = v16_rd64(co + 40);
    const uint16_t e_phentsize = v16_rd16(co + 54);
    const uint16_t e_phnum     = v16_rd16(co + 56);
    const uint16_t e_shentsize = v16_rd16(co + 58);
    const uint16_t e_shnum     = v16_rd16(co + 60);
    const uint16_t e_shstrndx  = v16_rd16(co + 62);

    if (e_phentsize != 56u || e_shentsize != 64u || e_shstrndx >= e_shnum) return 0;
    if (e_phoff + (uint64_t)e_phnum * 56ULL > co_len) return 0;
    if (e_shoff + (uint64_t)e_shnum * 64ULL > co_len) return 0;

    for (uint16_t i = 0; i < e_phnum; i++) {
        const uint8_t *ph = co + e_phoff + (uint64_t)i * 56ULL;
        if (v16_rd32(ph + 0) != 1u) continue; /* PT_LOAD */
        if (out->n_loads >= ATOM_V16_ELF_MAX_LOADS) return 0;
        AtomV16ElfLoadSeg s;
        v16_zero_bytes(&s, sizeof(s));
        s.p_flags  = v16_rd32(ph + 4);
        s.p_offset = v16_rd64(ph + 8);
        s.p_vaddr  = v16_rd64(ph + 16);
        s.p_filesz = v16_rd64(ph + 32);
        s.p_memsz  = v16_rd64(ph + 40);
        if (s.p_offset + s.p_filesz > co_len || s.p_filesz > s.p_memsz) return 0;
        out->loads[out->n_loads++] = s;
        if (s.p_vaddr + s.p_memsz > out->mem_extent) {
            out->mem_extent = s.p_vaddr + s.p_memsz;
        }
    }
    if (out->n_loads == 0u || out->mem_extent == 0ULL) return 0;

    const uint8_t *shstr_hdr = co + e_shoff + (uint64_t)e_shstrndx * 64ULL;
    const uint64_t shstr_off = v16_rd64(shstr_hdr + 24);
    const uint64_t shstr_sz  = v16_rd64(shstr_hdr + 32);
    if (shstr_off + shstr_sz > co_len) return 0;
    const char *shstr = (const char *)(co + shstr_off);

    uint64_t kd_file_off = 0, kd_sz = 0, text_file_off = 0;
    int found_rodata = 0, found_text = 0;
    for (uint16_t i = 0; i < e_shnum; i++) {
        const uint8_t *sh = co + e_shoff + (uint64_t)i * 64ULL;
        const uint32_t sh_name = v16_rd32(sh + 0);
        const uint32_t sh_type = v16_rd32(sh + 4);
        const uint64_t sh_addr = v16_rd64(sh + 16);
        const uint64_t sh_off  = v16_rd64(sh + 24);
        const uint64_t sh_size = v16_rd64(sh + 32);
        if (sh_type == 4u || sh_type == 9u) return 0; /* 0 relocations allowed */
        if (sh_name >= shstr_sz) return 0;
        const char *name = shstr + sh_name;
        if (v16_streq(name, ".rodata")) {
            out->kd_vaddr = sh_addr;
            kd_file_off   = sh_off;
            kd_sz         = sh_size;
            found_rodata  = 1;
        } else if (v16_streq(name, ".text")) {
            out->text_vaddr = sh_addr;
            out->text_size  = sh_size;
            text_file_off   = sh_off;
            found_text      = 1;
        }
    }
    if (!found_rodata || !found_text || kd_sz != 64ULL || kd_file_off + 64ULL > co_len) return 0;
    if (out->text_size < 52ULL || text_file_off + 52ULL > co_len) return 0;
    if ((out->kd_vaddr & 63ULL) != 0ULL || (out->text_vaddr & 255ULL) != 0ULL) return 0;

    /* Verify exact s_version + patched 48-byte no-preload prologue */
    static const uint8_t k_swa_entry[52] = {
        0x09, 0x40, 0x80, 0xB0,                                 /* s_version */
        0x01, 0xFF, 0x01, 0x8B, 0xFF, 0xFF, 0xFF, 0x01,         /* s_and_b32 s1, s1, 0x1ffffff */
        0x00, 0x68, 0x00, 0xF4, 0x00, 0x00, 0x00, 0xF8,         /* s_load_b256 s[32:39], s[0:1], 0x0 */
        0x00, 0x6A, 0x00, 0xF4, 0x20, 0x00, 0x00, 0xF8,         /* s_load_b256 s[40:47], s[0:1], 0x20 */
        0x00, 0x44, 0x00, 0xF4, 0x40, 0x00, 0x00, 0xF8,         /* s_load_b128 s[16:19], s[0:1], 0x40 */
        0x00, 0x4F, 0x00, 0xF4, 0x50, 0x00, 0x00, 0xF8,         /* s_load_b128 s[60:63], s[0:1], 0x50 */
        0x00, 0x00, 0xC7, 0xBF,                                 /* s_wait_kmcnt 0x0 */
        0x00, 0x00, 0x80, 0xBF                                  /* s_nop 0 */
    };
    const uint8_t *txt = co + text_file_off;
    for (uint32_t i = 0; i < 52u; i++) {
        if (txt[i] != k_swa_entry[i]) return 0;
    }

    const uint8_t *kd = co + kd_file_off;
    out->group_seg_fixed = v16_rd32(kd + 0x00);
    out->priv_seg_fixed  = v16_rd32(kd + 0x04);
    out->kernarg_size    = v16_rd32(kd + 0x08);
    out->entry_byte_off  = (int64_t)v16_rd64(kd + 0x10);
    out->rsrc3           = v16_rd32(kd + 0x2C);
    out->rsrc1           = v16_rd32(kd + 0x30);
    out->rsrc2           = v16_rd32(kd + 0x34);
    out->kernel_props    = v16_rd16(kd + 0x38);
    out->kernarg_preload = v16_rd16(kd + 0x3A);

    if (out->group_seg_fixed != 0u) return 0;
    if (out->priv_seg_fixed  != 0u) return 0;
    if (out->kernarg_size    != (uint32_t)sizeof(AtomV16HmSwaKernelArgs)) return 0;
    if (out->kd_vaddr + (uint64_t)out->entry_byte_off != out->text_vaddr) return 0;
    if (out->rsrc3           != 0x00000870u) return 0; /* 2tg exact */
    if (out->rsrc1           != 0xC00C001Fu) return 0;
    if (out->rsrc2           != 0x00001384u) return 0; /* user_sgpr = 2 (no preload) */
    if (out->kernel_props    != 0x0408u) return 0;
    if (out->kernarg_preload != 0u) return 0;
    return 1;
}

int32_t atom_v16_co_map(const uint8_t *co, uint64_t co_len, const AtomV16CoInfo *info,
                        uint8_t *vram_base, uint64_t vram_size) {
    if (!co || !info || !vram_base || info->n_loads == 0u || info->mem_extent > vram_size) {
        return 0;
    }
    v16_zero_bytes(vram_base, (size_t)info->mem_extent);
    for (uint32_t i = 0; i < info->n_loads; i++) {
        const AtomV16ElfLoadSeg *s = &info->loads[i];
        if (s->p_offset + s->p_filesz > co_len) return 0;
        if (s->p_vaddr + s->p_memsz > vram_size) return 0;
        if (s->p_filesz > 0ULL) {
            v16_copy_bytes(vram_base + s->p_vaddr, co + s->p_offset, (size_t)s->p_filesz);
        }
    }
    return 1;
}

/* ============================================================================
 * 2. ATOM SWA 2tg 16-Page/Slot Injective Ring, Slot Lifecycle, & Step Planner
 * ============================================================================ */

typedef struct {
    uint32_t state;
    uint32_t _pad0;
    uint64_t req_id;
    uint64_t admit_step;
} V16AtomSwaSlot;

static V16AtomSwaSlot g_swa_slots[ATOM_V16_MAX_REQS];

void atom_v16_swa_init_bt(uint32_t *swa_bt_64x4160) {
    if (!swa_bt_64x4160) return;
    /* Static 64 x 4160 table (1,064,960 B): entry[slot * 4160 + j] = 16*slot + (j & 15) */
    v16_u64_u *dst64 = (v16_u64_u *)swa_bt_64x4160;
    size_t idx = 0;
    for (uint32_t slot = 0; slot < ATOM_V16_MAX_REQS; slot++) {
        const uint32_t base = slot << 4;
        for (uint32_t j = 0; j < ATOM_V16_MAX_PAGES_REQ; j += 2u) {
            const uint32_t e0 = base | (j & 15u);
            const uint32_t e1 = base | ((j + 1u) & 15u);
            dst64[idx++] = (uint64_t)e0 | ((uint64_t)e1 << 32);
        }
    }
}

void atom_v16_swa_reset(void) {
    for (uint32_t s = 0; s < ATOM_V16_MAX_REQS; s++) {
        g_swa_slots[s].state      = V16_SLOT_EMPTY;
        g_swa_slots[s].req_id     = 0ULL;
        g_swa_slots[s].admit_step = 0ULL;
    }
}

void atom_v16_swa_release_slot(uint32_t req_slot) {
    if (req_slot >= ATOM_V16_MAX_REQS) return;
    g_swa_slots[req_slot].state      = V16_SLOT_EMPTY;
    g_swa_slots[req_slot].req_id     = 0ULL;
    g_swa_slots[req_slot].admit_step = 0ULL;
}

void atom_v16_swa_reap_slots(const uint8_t *sched_reqs_base, uint32_t max_reqs) {
    if (!sched_reqs_base) return;
    if (max_reqs > ATOM_V16_MAX_REQS) max_reqs = ATOM_V16_MAX_REQS;
    for (uint32_t s = 0; s < max_reqs; s++) {
        V16AtomSwaSlot *st = &g_swa_slots[s];
        if (st->state == V16_SLOT_EMPTY) continue;
        const uint8_t *sr       = sched_reqs_base + (size_t)s * V16_SR_SIZE;
        const uint32_t sr_state = v16_rd32(sr + V16_SR_STATE_OFF);
        const uint64_t sr_id    = v16_rd64(sr + V16_SR_REQ_ID_OFF);
        const uint64_t sr_admit = v16_rd64(sr + V16_SR_ADMIT_STEP_OFF);
        if ((sr_state != V16_REQ_STATE_PREFILL && sr_state != V16_REQ_STATE_DECODE) ||
            sr_id != st->req_id || sr_admit != st->admit_step) {
            atom_v16_swa_release_slot(s);
        }
    }
}

/*
 * Sync a single SWA slot before Stage A3 / forward:
 *   Returns < 0 (-1): slot opted out / invalid (caller falls back to Plasm SWA)
 *   Returns 0:        slot active, no repack needed
 *   Returns > 0:      slot active, fresh Radix hit needs GPU repack:
 *                     lo32 = count_p16 (1..128), hi32 = start_p16 (max(0, H-128))
 */
int64_t atom_v16_swa_sync_slot(uint32_t req_slot, uint64_t req_id, uint64_t admit_step,
                               uint32_t target_toks, uint32_t radix_hit_pages,
                               const uint32_t *bt_swa_row) {
    if (req_slot >= ATOM_V16_MAX_REQS) return -1;
    V16AtomSwaSlot *st = &g_swa_slots[req_slot];

    /* Detect new request OR same-call preemption + re-admission */
    if (st->state != V16_SLOT_EMPTY &&
        (st->req_id != req_id || st->admit_step != admit_step)) {
        atom_v16_swa_release_slot(req_slot);
    }

    if (st->state == V16_SLOT_OPTED_OUT) {
        return -1;
    }

    const uint32_t max_toks = ATOM_V16_MAX_PAGES_REQ * ATOM_V16_PAGE_TOKS; /* 1,064,960 */
    if (target_toks > max_toks) {
        st->state      = V16_SLOT_OPTED_OUT;
        st->req_id     = req_id;
        st->admit_step = admit_step;
        return -1;
    }

    if (st->state == V16_SLOT_ACTIVE) {
        return 0; /* already synced for this (req_id, admit_step) */
    }

    /* Fresh admission (st->state == V16_SLOT_EMPTY) */
    if (radix_hit_pages > 0u) {
        const uint32_t max_p16 = ATOM_V16_MAX_PAGES_REQ * 16u; /* 66,560 */
        if (!bt_swa_row || radix_hit_pages > max_p16) {
            st->state      = V16_SLOT_OPTED_OUT;
            st->req_id     = req_id;
            st->admit_step = admit_step;
            return -1;
        }
        const uint32_t start_p16 = (radix_hit_pages > ATOM_V16_SWA_REPACK_MAX_P16)
                                       ? (radix_hit_pages - ATOM_V16_SWA_REPACK_MAX_P16)
                                       : 0u;
        const uint32_t count_p16 = radix_hit_pages - start_p16; /* 1..128 */
        for (uint32_t p = start_p16; p < radix_hit_pages; p++) {
            if (bt_swa_row[p] == ATOM_V16_RADIX_NULL) {
                st->state      = V16_SLOT_OPTED_OUT;
                st->req_id     = req_id;
                st->admit_step = admit_step;
                return -1;
            }
        }
        st->state      = V16_SLOT_ACTIVE;
        st->req_id     = req_id;
        st->admit_step = admit_step;
        return ((int64_t)start_p16 << 32) | (int64_t)count_p16;
    }

    /* Cold admission (H == 0): Stage A3 dual-writes all prefill/decode tokens directly */
    st->state      = V16_SLOT_ACTIVE;
    st->req_id     = req_id;
    st->admit_step = admit_step;
    return 0;
}

uint32_t atom_v16_swa_slot_is_valid(uint32_t req_slot) {
    if (req_slot >= ATOM_V16_MAX_REQS) return 0u;
    return (g_swa_slots[req_slot].state == V16_SLOT_ACTIVE) ? 1u : 0u;
}

uint32_t atom_v16_swa_any_slot_active_in_tiles(const AtomV16TileDesc *tiles, uint32_t n_tiles) {
    if (!tiles || n_tiles == 0u) return 0u;
    for (uint32_t i = 0; i < n_tiles; i++) {
        uint32_t s = tiles[i].req_slot;
        if (s < ATOM_V16_MAX_REQS && g_swa_slots[s].state == V16_SLOT_ACTIVE) {
            return 1u;
        }
    }
    return 0u;
}

int32_t atom_v16_swa_plan_step(const AtomV16SwaPlanIn *in, AtomV16SwaPlanOut *out) {
    if (!out) return 0;
    v16_zero_bytes(out, sizeof(*out));
    if (!in || !in->tiles || !in->ctx_lens_dst || !in->kv_indptr_dst) {
        return 0;
    }
    if (!in->atom_swa_en || in->sticky_off || in->n_gpus != 4u || !in->fp8_kv_en) {
        return 0;
    }

    uint32_t max_b = in->max_batch;
    if (max_b == 0u) max_b = 1u;
    if (max_b > ATOM_V16_MAX_BATCH) max_b = ATOM_V16_MAX_BATCH;

    /* Pure decode/verify Q8 batch: n_tiles in [1..max_b], n_decode_reqs == n_tiles, M == n_tiles * 8 */
    if (in->n_tiles == 0u || in->n_tiles > max_b) return 0;
    if (in->n_decode_reqs != (uint64_t)in->n_tiles) return 0;
    if (in->M != in->n_tiles * ATOM_V16_Q_LEN) return 0;

    const uint32_t max_toks = ATOM_V16_MAX_PAGES_REQ * ATOM_V16_PAGE_TOKS;
    const uint32_t batch    = in->n_tiles;
    for (uint32_t b = 0; b < batch; b++) {
        const AtomV16TileDesc *td = &in->tiles[b];
        if (td->tile_m != ATOM_V16_Q_LEN) return 0;
        if (td->tok_offset != b * ATOM_V16_Q_LEN) return 0;
        if (td->req_slot >= ATOM_V16_MAX_REQS) return 0;
        if (g_swa_slots[td->req_slot].state != V16_SLOT_ACTIVE) return 0;

        for (uint32_t prev = 0; prev < b; prev++) {
            if (out->req_slots[prev] == td->req_slot) return 0;
        }

        const uint32_t ctx_len = td->seq_pos + td->tile_m;
        if (ctx_len < ATOM_V16_Q_LEN || ctx_len > max_toks) return 0;

        out->req_slots[b]     = td->req_slot;
        out->ctx_lens[b]      = ctx_len;
        in->ctx_lens_dst[b]   = (int32_t)ctx_len;
        in->kv_indptr_dst[b]  = (int32_t)(td->req_slot * ATOM_V16_MAX_PAGES_REQ);
    }

    out->active = 1u;
    out->batch  = batch;
    return 1;
}

void atom_v16_swa_fill_ka(AtomV16HmSwaKernelArgs *ka, const AtomV16SwaKaParams *p) {
    if (!ka || !p) return;
    ka->output        = p->out_bf16;
    ka->query         = p->q_fp8;
    ka->kv            = p->kv_layer_base;
    ka->context_lens  = p->ctx_lens_va;
    ka->kv_indptr     = p->kv_indptr_va;
    ka->kv_indices    = p->kv_indices_va;
    ka->page_stride   = ATOM_V16_PAGE_STRIDE_B;       /* 131072 */
    ka->kv_heads      = ATOM_V16_KV_HEADS;            /* 4 */
    ka->q_len         = ATOM_V16_Q_LEN;               /* 8 */
    ka->window_left   = ATOM_V16_SWA_WIN_LEFT;        /* 2047 */
    ka->scales[0]     = 0.125f;
    ka->scales[1]     = 1.0f;
    ka->scales[2]     = 1.0f;
    ka->scales[3]     = 1.0f;
    ka->v_offset      = ATOM_V16_V_OFFSET_B;          /* 65536 */
    ka->query_stride  = ATOM_V16_Q_HEADS * ATOM_V16_HEAD_DIM;     /* 2048 */
    ka->output_stride = 2u * ka->query_stride;        /* 4096 */
    ka->batch         = p->batch;                     /* 1..8 */
    ka->order         = 0ULL;
    ka->reserved[0]   = 0ULL;
    ka->reserved[1]   = 0ULL;
    ka->reserved[2]   = 0ULL;
    ka->gate          = p->gate_bf16;
    ka->gate_stride   = 4096u;
    ka->eps           = 1e-5f;
}
