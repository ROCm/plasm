// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Loads step1_hi_copy_kernel on the four GPUs and queues it (enqueue_hi_copy).
 */
#include "step1_hi_kfd.h"

#include <elf.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern int step1_gpu4_verify_object(const char *path, const char *expected_sha256_hex,
                                        uint8_t digest_out[32], char *err, size_t err_cap);

static void set_err(char *err, size_t cap, const char *fmt, ...) {
    if (!err || cap == 0) return;
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(err, cap, fmt, ap);
    va_end(ap);
}

static int find_substr(const uint8_t *buf, size_t len, const char *needle) {
    const size_t nlen = strlen(needle);
    if (nlen == 0 || len < nlen) return 0;
    for (size_t i = 0; i + nlen <= len; ++i)
        if (memcmp(buf + i, needle, nlen) == 0) return 1;
    return 0;
}

static int find_msgpack_u32(const uint8_t *buf, size_t len, const char *key, uint32_t *val_out) {
    const size_t klen = strlen(key);
    for (size_t i = 0; i + klen + 1 < len; ++i) {
        if (memcmp(buf + i, key, klen) == 0) {
            const uint8_t *p = buf + i + klen;
            const size_t rem = len - (i + klen);
            if (rem < 1) return -1;
            uint8_t t = p[0];
            if (t <= 0x7Fu) { *val_out = t; return 0; }
            if (t == 0xCCu && rem >= 2) { *val_out = p[1]; return 0; }
            if (t == 0xCDu && rem >= 3) { *val_out = ((uint32_t)p[1] << 8) | p[2]; return 0; }
            if (t == 0xCEu && rem >= 5) {
                *val_out = ((uint32_t)p[1] << 24) | ((uint32_t)p[2] << 16) |
                           ((uint32_t)p[3] << 8) | p[4];
                return 0;
            }
        }
    }
    return -1;
}

int step1_hi_kfd_init(Step1HiKfdCtx *ctx,
                      const Step1WtKfdOps *kfd, void *kfd_ctx,
                      const int gpu_map[STEP1_BR_RANKS],
                      const char *obj_path,
                      const char *expected_sha256_hex,
                      char *err, size_t err_cap) {
    if (!ctx || !kfd || !gpu_map || !obj_path) {
        set_err(err, err_cap, "null argument to step1_hi_kfd_init");
        return -1;
    }
    if (!kfd->alloc_vram_coarse || !kfd->alloc_vram_exec || !kfd->enqueue_sys) {
        set_err(err, err_cap, "incomplete Step1WtKfdOps for hi_copy");
        return -1;
    }
    memset(ctx, 0, sizeof(*ctx));
    ctx->kfd = *kfd;
    ctx->kfd_ctx = kfd_ctx;

    /* 0. Verify SHA-256 (optional pin) and 0 relocations via shared ELF verifier when expected hash supplied. */
    uint8_t digest[32];
    memset(digest, 0, sizeof(digest));
    if (expected_sha256_hex && *expected_sha256_hex) {
        if (step1_gpu4_verify_object(obj_path, expected_sha256_hex, digest, err, err_cap) != 0)
            return -1;
        static const char hx[] = "0123456789abcdef";
        for (int i = 0; i < 32; ++i) {
            ctx->sha256_hex[2 * i]     = hx[(digest[i] >> 4) & 0xF];
            ctx->sha256_hex[2 * i + 1] = hx[digest[i] & 0xF];
        }
        ctx->sha256_hex[64] = '\0';
    }

    /* 1. Read the code object from disk */
    FILE *f = fopen(obj_path, "rb");
    if (!f) { set_err(err, err_cap, "cannot open %s", obj_path); return -1; }
    if (fseek(f, 0, SEEK_END) != 0) { fclose(f); set_err(err, err_cap, "fseek failed"); return -1; }
    long flen = ftell(f);
    if (flen < (long)sizeof(Elf64_Ehdr) || flen > (16l << 20)) {
        fclose(f);
        set_err(err, err_cap, "invalid code object size %ld", flen);
        return -1;
    }
    rewind(f);
    uint8_t *raw = (uint8_t *)malloc((size_t)flen);
    if (!raw) { fclose(f); set_err(err, err_cap, "OOM reading %s", obj_path); return -1; }
    if (fread(raw, 1, (size_t)flen, f) != (size_t)flen) {
        free(raw); fclose(f); set_err(err, err_cap, "short read %s", obj_path); return -1;
    }
    fclose(f);
    const size_t n = (size_t)flen;

    /* 2. Validate ELF64 AMDGPU header */
    Elf64_Ehdr eh;
    memcpy(&eh, raw, sizeof(eh));
    if (memcmp(eh.e_ident, ELFMAG, SELFMAG) != 0 ||
        eh.e_ident[EI_CLASS] != ELFCLASS64 ||
        eh.e_ident[EI_DATA] != ELFDATA2LSB ||
        eh.e_type != ET_DYN || eh.e_machine != EM_AMDGPU) {
        free(raw);
        set_err(err, err_cap, "%s is not a little-endian ELF64 AMDGPU DYN object", obj_path);
        return -1;
    }
    if (eh.e_phnum == 0 || eh.e_phentsize != sizeof(Elf64_Phdr) ||
        eh.e_phoff + (uint64_t)eh.e_phnum * sizeof(Elf64_Phdr) > n ||
        eh.e_shnum == 0 || eh.e_shentsize != sizeof(Elf64_Shdr) ||
        eh.e_shoff + (uint64_t)eh.e_shnum * sizeof(Elf64_Shdr) > n) {
        free(raw);
        set_err(err, err_cap, "invalid ELF program/section header table in %s", obj_path);
        return -1;
    }

    /* 3. Inspect PT_LOAD span, PT_NOTE metadata, and reject any dynamic relocations */
    uint64_t max_vaddr = 0, note_off = 0, note_sz = 0;
    int has_exec = 0, has_note = 0;
    for (uint16_t i = 0; i < eh.e_phnum; ++i) {
        Elf64_Phdr ph;
        memcpy(&ph, raw + eh.e_phoff + (size_t)i * sizeof(ph), sizeof(ph));
        if (ph.p_type == PT_LOAD) {
            if (ph.p_offset + ph.p_filesz > n || ph.p_filesz > ph.p_memsz) {
                free(raw); set_err(err, err_cap, "corrupt PT_LOAD %u in %s", i, obj_path); return -1;
            }
            if (ph.p_vaddr + ph.p_memsz > max_vaddr) max_vaddr = ph.p_vaddr + ph.p_memsz;
            if (ph.p_flags & PF_X) has_exec = 1;
        } else if (ph.p_type == PT_NOTE && ph.p_offset + ph.p_filesz <= n) {
            has_note = 1;
            note_off = ph.p_offset;
            note_sz  = ph.p_filesz;
        } else if (ph.p_type == PT_DYNAMIC && ph.p_offset + ph.p_filesz <= n) {
            for (uint64_t off = 0; off + sizeof(Elf64_Dyn) <= ph.p_filesz; off += sizeof(Elf64_Dyn)) {
                Elf64_Dyn dyn;
                memcpy(&dyn, raw + ph.p_offset + off, sizeof(dyn));
                if (dyn.d_tag == DT_NULL) break;
                if ((dyn.d_tag == DT_REL || dyn.d_tag == DT_RELA || dyn.d_tag == DT_RELSZ ||
                     dyn.d_tag == DT_RELASZ || dyn.d_tag == DT_JMPREL || dyn.d_tag == 35 || dyn.d_tag == 36) &&
                    dyn.d_un.d_val != 0) {
                    free(raw);
                    set_err(err, err_cap, "%s contains dynamic relocations (tag=%lld)", obj_path, (long long)dyn.d_tag);
                    return -1;
                }
            }
        }
    }
    if (!has_exec || max_vaddr == 0 || max_vaddr > (16ull << 20)) {
        free(raw); set_err(err, err_cap, "missing executable PT_LOAD in %s", obj_path); return -1;
    }
    if (!has_note || !find_substr(raw + note_off, (size_t)note_sz, "gfx1250")) {
        free(raw); set_err(err, err_cap, "%s missing gfx1250 AMDHSA note", obj_path); return -1;
    }
    uint32_t max_flat_wg = 0;
    if (find_msgpack_u32(raw + note_off, (size_t)note_sz, ".max_flat_workgroup_size", &max_flat_wg) != 0 ||
        max_flat_wg < STEP1_HI_THREADS) {
        free(raw);
        set_err(err, err_cap, "%s max_flat_workgroup_size=%u < %u", obj_path, max_flat_wg, STEP1_HI_THREADS);
        return -1;
    }

    /* 4. Reject relocation sections and locate step1_hi_copy_kernel + .kd in .dynsym */
    uint64_t fn_va = 0, kd_va = 0, kd_sz = 0;
    int found_fn = 0, found_kd = 0;
    for (uint16_t s = 0; s < eh.e_shnum; ++s) {
        Elf64_Shdr sh;
        memcpy(&sh, raw + eh.e_shoff + (size_t)s * sizeof(sh), sizeof(sh));
        if ((sh.sh_type == SHT_REL || sh.sh_type == SHT_RELA || sh.sh_type == 19 /* SHT_RELR */) && sh.sh_size > 0) {
            free(raw);
            set_err(err, err_cap, "%s contains relocation section type %u", obj_path, (unsigned)sh.sh_type);
            return -1;
        }
        if (sh.sh_type != SHT_DYNSYM || sh.sh_entsize != sizeof(Elf64_Sym) || sh.sh_link >= eh.e_shnum)
            continue;
        Elf64_Shdr strsh;
        memcpy(&strsh, raw + eh.e_shoff + (size_t)sh.sh_link * sizeof(strsh), sizeof(strsh));
        if (sh.sh_offset + sh.sh_size > n || strsh.sh_offset + strsh.sh_size > n) continue;
        const size_t nsym = (size_t)(sh.sh_size / sizeof(Elf64_Sym));
        for (size_t j = 0; j < nsym; ++j) {
            Elf64_Sym sym;
            memcpy(&sym, raw + sh.sh_offset + j * sizeof(sym), sizeof(sym));
            if (sym.st_name >= strsh.sh_size) continue;
            const char *sname = (const char *)(raw + strsh.sh_offset + sym.st_name);
            if (strcmp(sname, "step1_hi_copy_kernel") == 0) {
                fn_va = sym.st_value;
                found_fn = 1;
            } else if (strcmp(sname, "step1_hi_copy_kernel.kd") == 0) {
                kd_va = sym.st_value;
                kd_sz = sym.st_size;
                found_kd = 1;
            }
        }
    }
    if (!found_fn || !found_kd || kd_sz != 64u || (kd_va & 63u) != 0 || kd_va + 64u > max_vaddr) {
        free(raw);
        set_err(err, err_cap, "%s missing valid step1_hi_copy_kernel / 64B aligned .kd", obj_path);
        return -1;
    }

    /* 5. Materialize PT_LOAD image in host staging and validate 64-byte kernel descriptor */
    const size_t img_aligned = (size_t)((max_vaddr + 4095ull) & ~4095ull);
    const size_t alloc_bytes = img_aligned + STEP1_HI_KFD_EXEC_GUARD;
    uint8_t *stage = (uint8_t *)calloc(1, alloc_bytes);
    if (!stage) { free(raw); set_err(err, err_cap, "OOM staging hi_copy image"); return -1; }
    for (uint16_t i = 0; i < eh.e_phnum; ++i) {
        Elf64_Phdr ph;
        memcpy(&ph, raw + eh.e_phoff + (size_t)i * sizeof(ph), sizeof(ph));
        if (ph.p_type == PT_LOAD && ph.p_filesz > 0)
            memcpy(stage + ph.p_vaddr, raw + ph.p_offset, (size_t)ph.p_filesz);
    }
    free(raw);

    uint32_t gs = 0, ps = 0, ks = 0;
    int64_t entry_off = 0;
    memcpy(&gs, stage + kd_va + 0, 4);
    memcpy(&ps, stage + kd_va + 4, 4);
    memcpy(&ks, stage + kd_va + 8, 4);
    memcpy(&entry_off, stage + kd_va + 16, 8);
    if (gs != STEP1_HI_LDS_BYTES || ps != STEP1_HI_SCRATCH_BPL || ks != STEP1_HI_KFD_KARG_BYTES ||
        (int64_t)kd_va + entry_off != (int64_t)fn_va) {
        free(stage);
        set_err(err, err_cap, "%s descriptor mismatch (lds=%u scratch=%u karg=%u)", obj_path, gs, ps, ks);
        return -1;
    }

    /* 6. Upload code image + allocate coarse-VRAM Step1HiDesc & kernarg slots on all 4 ranks */
    const size_t desc_alloc = (sizeof(Step1HiDesc) + 4095u) & ~(size_t)4095u;
    for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
        Step1HiKfdRank *rk = &ctx->rk[r];
        rk->gpu = gpu_map[r];
        rk->code_base_va = kfd->alloc_vram_exec(kfd_ctx, rk->gpu, alloc_bytes);
        rk->hi_desc_va   = kfd->alloc_vram_coarse(kfd_ctx, rk->gpu, desc_alloc);
        rk->karg_va      = kfd->alloc_vram_coarse(kfd_ctx, rk->gpu, 4096u);
        if (!rk->code_base_va || !rk->hi_desc_va || !rk->karg_va) {
            free(stage);
            set_err(err, err_cap, "rank %u VRAM alloc failed for hi_copy", r);
            return -1;
        }
        memcpy(rk->code_base_va, stage, alloc_bytes);
        memset(rk->hi_desc_va, 0, desc_alloc);
        memset(rk->karg_va, 0, 4096u);
        rk->desc_va         = (uint8_t *)rk->code_base_va + kd_va;
        rk->image_bytes     = max_vaddr;
        rk->group_seg_fixed = gs;
        rk->priv_seg_fixed  = ps;
        rk->kernarg_size    = ks;
        rk->max_flat_wg     = max_flat_wg;
    }
    free(stage);
    ctx->initialized = 1;
    return 0;
}

int step1_hi_kfd_enqueue(void *vctx, int rank, uint64_t hi_desc_va) {
    Step1HiKfdCtx *ctx = (Step1HiKfdCtx *)vctx;
    if (!ctx || !ctx->initialized || rank < 0 || rank >= (int)STEP1_BR_RANKS || !hi_desc_va)
        return -1;
    Step1HiKfdRank *rk = &ctx->rk[rank];
    if (!rk->desc_va || !rk->karg_va) return -1;

    memcpy(rk->karg_va, &hi_desc_va, sizeof(hi_desc_va));

    /* Plain AQL dispatch on the same queue ahead of target:
     *   grid_x = 175 * 64 = 11200 work-items, block_x = 64 (cluster bits = 0), lds = 0 B.
     *   enqueue_sys emits AQL header 0x1502: barrier=1, acq=SYSTEM, rel=SYSTEM. */
    if (ctx->kfd.enqueue_sys(ctx->kfd_ctx, rk->gpu, rk->desc_va, rk->karg_va,
                             STEP1_HI_WGS * STEP1_HI_THREADS, STEP1_HI_THREADS,
                             STEP1_HI_LDS_BYTES) != 0)
        return -1;
    ctx->dispatches++;
    return 0;
}
