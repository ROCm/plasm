// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* ELF64 AMDGPU code object loader, manifest parser & validator for 0-scratch FP4 server objects on KFD.
 * Enforces mandatory SHA-256 verification, zero ELF relocations (SHT_REL/RELA/RELR & PT_DYNAMIC),
 * gfx1250 .note target, 0-scratch, 76 B kernarg, 512 WG, <= 315,920 B LDS, and 32 KiB tail guard.
 */
#include "step1_gpu4.h"

#include <elf.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifndef SHT_RELR
#define SHT_RELR 19
#endif
#ifndef DT_RELR
#define DT_RELR 36
#endif
#ifndef DT_RELRSZ
#define DT_RELRSZ 35
#endif

static void set_err(char *err, size_t cap, const char *fmt, ...) {
    if (!err || cap == 0) return;
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(err, cap, fmt, ap);
    va_end(ap);
}

/* ---- Minimal standalone SHA-256 (FIPS 180-4) ---- */
static const uint32_t K256[64] = {
    0x428a2f98u,0x71374491u,0xb5c0fbcfu,0xe9b5dba5u,0x3956c25bu,0x59f111f1u,0x923f82a4u,0xab1c5ed5u,
    0xd807aa98u,0x12835b01u,0x243185beu,0x550c7dc3u,0x72be5d74u,0x80deb1feu,0x9bdc06a7u,0xc19bf174u,
    0xe49b69c1u,0xefbe4786u,0x0fc19dc6u,0x240ca1ccu,0x2de92c6fu,0x4a7484aau,0x5cb0a9dcu,0x76f988dau,
    0x983e5152u,0xa831c66du,0xb00327c8u,0xbf597fc7u,0xc6e00bf3u,0xd5a79147u,0x06ca6351u,0x14292967u,
    0x27b70a85u,0x2e1b2138u,0x4d2c6dfcu,0x53380d13u,0x650a7354u,0x766a0abbu,0x81c2c92eu,0x92722c85u,
    0xa2bfe8a1u,0xa81a664bu,0xc24b8b70u,0xc76c51a3u,0xd192e819u,0xd6990624u,0xf40e3585u,0x106aa070u,
    0x19a4c116u,0x1e376c08u,0x2748774cu,0x34b0bcb5u,0x391c0cb3u,0x4ed8aa4au,0x5b9cca4fu,0x682e6ff3u,
    0x748f82eeu,0x78a5636fu,0x84c87814u,0x8cc70208u,0x90befffau,0xa4506cebu,0xbef9a3f7u,0xc67178f2u
};

static inline uint32_t ror32(uint32_t x, unsigned n) { return (x >> n) | (x << (32u - n)); }

static void sha256_block(uint32_t h[8], const uint8_t b[64]) {
    uint32_t w[64];
    for (int i = 0; i < 16; ++i) {
        w[i] = ((uint32_t)b[i * 4] << 24) | ((uint32_t)b[i * 4 + 1] << 16) |
               ((uint32_t)b[i * 4 + 2] << 8) | (uint32_t)b[i * 4 + 3];
    }
    for (int i = 16; i < 64; ++i) {
        uint32_t s0 = ror32(w[i - 15], 7) ^ ror32(w[i - 15], 18) ^ (w[i - 15] >> 3);
        uint32_t s1 = ror32(w[i - 2], 17) ^ ror32(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }
    uint32_t a=h[0], b0=h[1], c=h[2], d=h[3], e=h[4], f=h[5], g=h[6], h0=h[7];
    for (int i = 0; i < 64; ++i) {
        uint32_t S1 = ror32(e, 6) ^ ror32(e, 11) ^ ror32(e, 25);
        uint32_t ch = (e & f) ^ ((~e) & g);
        uint32_t t1 = h0 + S1 + ch + K256[i] + w[i];
        uint32_t S0 = ror32(a, 2) ^ ror32(a, 13) ^ ror32(a, 22);
        uint32_t maj = (a & b0) ^ (a & c) ^ (b0 & c);
        uint32_t t2 = S0 + maj;
        h0 = g; g = f; f = e; e = d + t1;
        d = c; c = b0; b0 = a; a = t1 + t2;
    }
    h[0]+=a; h[1]+=b0; h[2]+=c; h[3]+=d; h[4]+=e; h[5]+=f; h[6]+=g; h[7]+=h0;
}

static void sha256_bytes(const uint8_t *data, size_t len, uint8_t out[32]) {
    uint32_t h[8] = {
        0x6a09e667u,0xbb67ae85u,0x3c6ef372u,0xa54ff53au,
        0x510e527fu,0x9b05688cu,0x1f83d9abu,0x5be0cd19u
    };
    size_t off = 0;
    while (off + 64 <= len) { sha256_block(h, data + off); off += 64; }
    uint8_t tail[128];
    memset(tail, 0, sizeof(tail));
    size_t rem = len - off;
    if (rem) memcpy(tail, data + off, rem);
    tail[rem] = 0x80u;
    size_t total = (rem < 56) ? 64 : 128;
    uint64_t bits = (uint64_t)len * 8ull;
    for (int i = 0; i < 8; ++i) tail[total - 8 + (size_t)i] = (uint8_t)(bits >> (56 - i * 8));
    sha256_block(h, tail);
    if (total == 128) sha256_block(h, tail + 64);
    for (int i = 0; i < 8; ++i) {
        out[i * 4 + 0] = (uint8_t)(h[i] >> 24);
        out[i * 4 + 1] = (uint8_t)(h[i] >> 16);
        out[i * 4 + 2] = (uint8_t)(h[i] >> 8);
        out[i * 4 + 3] = (uint8_t)(h[i]);
    }
}

#if STEP1_TP == 8
void step1_gpu4_sha256(const void *p, size_t n, char hex[65]) {
    uint8_t d[32];
    sha256_bytes(p, n, d);
    for (int i = 0; i < 32; ++i) snprintf(hex + i * 2, 3, "%02x", d[i]);
}
#endif

static int is_lower_hex(const char *s, size_t n) {
    for (size_t i = 0; i < n; ++i) {
        char c = s[i];
        if (!((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))) return 0;
    }
    return 1;
}

static int verify_sha256_required(const uint8_t *raw, size_t n, const char *path,
                                  const char *expected_hex, int require_full_64hex,
                                  uint8_t out[32], char *err, size_t err_cap) {
    if (!expected_hex || expected_hex[0] == '\0') {
        set_err(err, err_cap, "missing required expected SHA-256 for %s", path);
        return -1;
    }
    const size_t cmp_len = strlen(expected_hex);
    if (require_full_64hex) {
        if (cmp_len != 64u || !is_lower_hex(expected_hex, 64u)) {
            set_err(err, err_cap, "live mode requires full 64-hex SHA-256 for %s (got len %zu)", path, cmp_len);
            return -1;
        }
    } else if ((cmp_len != 64u && cmp_len != 12u) || !is_lower_hex(expected_hex, cmp_len)) {
        set_err(err, err_cap, "invalid expected SHA-256 for %s (must be 12 or 64 lowercase hex)", path);
        return -1;
    }
    sha256_bytes(raw, n, out);
    char got_hex[65];
    for (int i = 0; i < 32; ++i) snprintf(got_hex + i * 2, 3, "%02x", out[i]);
    if (strncmp(got_hex, expected_hex, cmp_len) != 0) {
        set_err(err, err_cap, "sha256 mismatch for %s: got %s expected %s", path, got_hex, expected_hex);
        return -1;
    }
    return 0;
}

static void join_path(const char *base_dir, const char *rel, char out[512]) {
    if (rel[0] == '/' || !base_dir || base_dir[0] == '\0') {
        snprintf(out, 512, "%s", rel);
    } else {
        size_t blen = strlen(base_dir);
        while (blen > 1 && base_dir[blen - 1] == '/') blen--;
        snprintf(out, 512, "%.*s/%s", (int)blen, base_dir, rel);
    }
}

int step1_gpu4_load_manifest(const char *manifest_path, const char *obj_dir, const char *wt_dir,
                             Step1Gpu4Manifest *out, char *err, size_t err_cap) {
    if (!manifest_path || manifest_path[0] == '\0' || !out) {
        set_err(err, err_cap, "missing required object manifest path");
        return -1;
    }
    memset(out, 0, sizeof(*out));
    FILE *f = fopen(manifest_path, "r");
    if (!f) {
        set_err(err, err_cap, "cannot open object manifest %s", manifest_path);
        return -1;
    }

    char mdir[512] = "";
    const char *slash = strrchr(manifest_path, '/');
    if (slash) {
        size_t dlen = (size_t)(slash - manifest_path);
        if (dlen == 0) dlen = 1;
        if (dlen >= sizeof(mdir)) dlen = sizeof(mdir) - 1;
        memcpy(mdir, manifest_path, dlen);
        mdir[dlen] = '\0';
    }
    const char *rank_base = (obj_dir && obj_dir[0]) ? obj_dir : mdir;
    const char *wt_base   = (wt_dir && wt_dir[0])       ? wt_dir    : mdir;

    static const char *const k_roles[9] = {
        "r0_target", "r0_draft", "r1_target", "r1_draft",
        "r2_target", "r2_draft", "r3_target", "r3_draft", "wt_copy"
    };
    int seen[9] = {0};
    char line[1024];
    int lineno = 0;
    while (fgets(line, (int)sizeof(line), f)) {
        lineno++;
        char *p = line;
        while (*p == ' ' || *p == '\t') p++;
        if (*p == '\0' || *p == '\n' || *p == '\r' || *p == '#') continue;
        char role[64], sha[128], relpath[512], extra[16];
        int nf = sscanf(p, "%63s %127s %511s %15s", role, sha, relpath, extra);
        if (nf != 3) {
            fclose(f);
            set_err(err, err_cap, "%s:%d invalid manifest entry (expected: <role> <64-hex-sha256> <path>)",
                    manifest_path, lineno);
            return -1;
        }
        int idx = -1;
        for (int i = 0; i < 9; ++i) {
            if (strcmp(role, k_roles[i]) == 0) { idx = i; break; }
        }
        if (idx < 0) {
            fclose(f);
            set_err(err, err_cap, "%s:%d unknown manifest role '%s'", manifest_path, lineno, role);
            return -1;
        }
        if (seen[idx]) {
            fclose(f);
            set_err(err, err_cap, "%s:%d duplicate manifest role '%s'", manifest_path, lineno, role);
            return -1;
        }
        if (strlen(sha) != 64u || !is_lower_hex(sha, 64u)) {
            fclose(f);
            set_err(err, err_cap, "%s:%d invalid 64-hex sha256 for '%s'", manifest_path, lineno, role);
            return -1;
        }
        seen[idx] = 1;
        if (idx < 8) {
            join_path(rank_base, relpath, out->obj_paths[idx]);
            memcpy(out->obj_shas[idx], sha, 65u);
            out->objs[idx].path = out->obj_paths[idx];
            out->objs[idx].expected_sha256_hex = out->obj_shas[idx];
            out->objs[idx].rank = idx / 2;
            out->objs[idx].is_draft = idx & 1;
        } else {
            join_path(wt_base, relpath, out->wt_path);
            memcpy(out->wt_sha, sha, 65u);
        }
    }
    fclose(f);

    for (int i = 0; i < 9; ++i) {
        if (!seen[i]) {
            set_err(err, err_cap, "%s missing required role '%s'", manifest_path, k_roles[i]);
            return -1;
        }
    }

    char canon[9 * 80];
    size_t clen = 0;
    for (int i = 0; i < 8; ++i)
        clen += (size_t)snprintf(canon + clen, sizeof(canon) - clen, "%s %s\n", k_roles[i], out->obj_shas[i]);
    clen += (size_t)snprintf(canon + clen, sizeof(canon) - clen, "wt_copy %s\n", out->wt_sha);
    uint8_t digest[32];
    sha256_bytes((const uint8_t *)canon, clen, digest);
    for (int i = 0; i < 32; ++i) snprintf(out->set_sha256 + i * 2, 3, "%02x", digest[i]);
    return 0;
}

/* Refuse any ELF64 object containing non-empty relocations (SHT_REL/RELA/RELR or PT_DYNAMIC). */
static int check_no_relocations(const uint8_t *raw, size_t n, const Elf64_Ehdr *eh,
                                const char *path, char *err, size_t err_cap) {
    for (uint16_t s = 0; s < eh->e_shnum; ++s) {
        Elf64_Shdr sh;
        memcpy(&sh, raw + eh->e_shoff + (size_t)s * sizeof(sh), sizeof(sh));
        if ((sh.sh_type == SHT_REL || sh.sh_type == SHT_RELA || sh.sh_type == SHT_RELR) &&
            sh.sh_size > 0) {
            set_err(err, err_cap, "%s contains unsupported ELF relocation section (type=%u size=%llu)",
                    path, sh.sh_type, (unsigned long long)sh.sh_size);
            return -1;
        }
    }
    for (uint16_t i = 0; i < eh->e_phnum; ++i) {
        Elf64_Phdr ph;
        memcpy(&ph, raw + eh->e_phoff + (size_t)i * sizeof(ph), sizeof(ph));
        if (ph.p_type != PT_DYNAMIC) continue;
        if (ph.p_offset > n || ph.p_filesz > n - ph.p_offset) {
            set_err(err, err_cap, "corrupt PT_DYNAMIC in %s", path);
            return -1;
        }
        const size_t ndyn = (size_t)(ph.p_filesz / sizeof(Elf64_Dyn));
        for (size_t d = 0; d < ndyn; ++d) {
            Elf64_Dyn dyn;
            memcpy(&dyn, raw + ph.p_offset + d * sizeof(dyn), sizeof(dyn));
            if (dyn.d_tag == DT_NULL) break;
            if ((dyn.d_tag == DT_REL || dyn.d_tag == DT_RELA || dyn.d_tag == DT_RELR ||
                 dyn.d_tag == DT_RELSZ || dyn.d_tag == DT_RELASZ || dyn.d_tag == DT_RELRSZ ||
                 dyn.d_tag == DT_JMPREL) && dyn.d_un.d_val != 0) {
                set_err(err, err_cap, "%s contains unsupported dynamic relocation tag %lld",
                        path, (long long)dyn.d_tag);
                return -1;
            }
        }
    }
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

static int find_msgpack_reqd_wg0(const uint8_t *buf, size_t len, uint32_t *wg0_out) {
    const char *key = ".reqd_workgroup_size";
    const size_t klen = strlen(key);
    for (size_t i = 0; i + klen + 2 < len; ++i) {
        if (memcmp(buf + i, key, klen) == 0) {
            const uint8_t *p = buf + i + klen;
            const size_t rem = len - (i + klen);
            if (rem < 2 || p[0] != 0x93u) continue;
            p++;
            uint8_t t = p[0];
            if (t <= 0x7Fu) { *wg0_out = t; return 0; }
            if (t == 0xCCu && rem >= 3) { *wg0_out = p[1]; return 0; }
            if (t == 0xCDu && rem >= 4) { *wg0_out = ((uint32_t)p[1] << 8) | p[2]; return 0; }
            if (t == 0xCEu && rem >= 6) {
                *wg0_out = ((uint32_t)p[1] << 24) | ((uint32_t)p[2] << 16) |
                           ((uint32_t)p[3] << 8) | p[4];
                return 0;
            }
        }
    }
    return -1;
}

static int find_substr(const uint8_t *buf, size_t len, const char *needle) {
    const size_t nlen = strlen(needle);
    if (nlen == 0 || len < nlen) return 0;
    for (size_t i = 0; i + nlen <= len; ++i)
        if (memcmp(buf + i, needle, nlen) == 0) return 1;
    return 0;
}

static uint8_t *read_elf_file(const char *path, size_t *len_out, Elf64_Ehdr *eh_out,
                              char *err, size_t err_cap) {
    FILE *f = fopen(path, "rb");
    if (!f) { set_err(err, err_cap, "cannot open %s", path); return NULL; }
    if (fseek(f, 0, SEEK_END) != 0) { fclose(f); set_err(err, err_cap, "fseek failed"); return NULL; }
    long flen = ftell(f);
    if (flen < (long)sizeof(Elf64_Ehdr) || flen > (64l << 20)) {
        fclose(f);
        set_err(err, err_cap, "invalid code object file size %ld for %s", flen, path);
        return NULL;
    }
    rewind(f);
    uint8_t *raw = (uint8_t *)malloc((size_t)flen);
    if (!raw) { fclose(f); set_err(err, err_cap, "OOM reading %s", path); return NULL; }
    if (fread(raw, 1, (size_t)flen, f) != (size_t)flen) {
        free(raw); fclose(f); set_err(err, err_cap, "short read %s", path); return NULL;
    }
    fclose(f);
    const size_t n = (size_t)flen;

    Elf64_Ehdr eh;
    memcpy(&eh, raw, sizeof(eh));
    if (memcmp(eh.e_ident, ELFMAG, SELFMAG) != 0 ||
        eh.e_ident[EI_CLASS] != ELFCLASS64 ||
        eh.e_ident[EI_DATA] != ELFDATA2LSB ||
        eh.e_type != ET_DYN || eh.e_machine != EM_AMDGPU) {
        set_err(err, err_cap, "%s is not a little-endian ELF64 AMDGPU DYN object", path);
        free(raw);
        return NULL;
    }
    if (eh.e_phnum == 0 || eh.e_phentsize != sizeof(Elf64_Phdr) ||
        eh.e_phoff > n || (size_t)eh.e_phnum * sizeof(Elf64_Phdr) > n - eh.e_phoff ||
        eh.e_shnum == 0 || eh.e_shentsize != sizeof(Elf64_Shdr) ||
        eh.e_shoff > n || (size_t)eh.e_shnum * sizeof(Elf64_Shdr) > n - eh.e_shoff) {
        set_err(err, err_cap, "invalid ELF program/section header table in %s", path);
        free(raw);
        return NULL;
    }
    *len_out = n;
    *eh_out  = eh;
    return raw;
}

/* The assembler records the weight layout outside the loaded segments. An older
 * target with nine tensor loads also uses tiles but lacks the symbol. Reject
 * that object to avoid loading row-major weights for it. */
static int weight_layout(const uint8_t *raw, size_t n, const Elf64_Ehdr *eh, int draft,
                         int *tile16, char *err, size_t cap) {
    const uint8_t *headers = raw + eh->e_shoff;
    Elf64_Shdr tab = {0}, str, code = {0};
    for (unsigned i = 0; i < eh->e_shnum; ++i) {
        Elf64_Shdr sh;
        memcpy(&sh, headers + i * sizeof(sh), sizeof(sh));
        if (sh.sh_type == SHT_SYMTAB) {
            if (tab.sh_type) goto invalid;
            tab = sh;
        }
        if (sh.sh_type == SHT_PROGBITS && (sh.sh_flags & SHF_EXECINSTR)) code = sh;
    }
    if (!tab.sh_type || tab.sh_entsize != sizeof(Elf64_Sym) || !tab.sh_size || tab.sh_size % sizeof(Elf64_Sym) ||
        tab.sh_offset > n || tab.sh_size > n - tab.sh_offset || tab.sh_link >= eh->e_shnum) goto invalid;
    memcpy(&str, headers + tab.sh_link * sizeof(str), sizeof(str));
    if (str.sh_type != SHT_STRTAB || !str.sh_size || str.sh_offset > n ||
        str.sh_size > n - str.sh_offset || raw[str.sh_offset + str.sh_size - 1]) goto invalid;
    *tile16 = 0;
    for (size_t i = 0; i < tab.sh_size; i += sizeof(Elf64_Sym)) {
        Elf64_Sym sym;
        memcpy(&sym, raw + tab.sh_offset + i, sizeof(sym));
        if (sym.st_name >= str.sh_size) goto invalid;
        const char *name = (const char *)raw + str.sh_offset + sym.st_name;
        if (strcmp(name, "step1_weights_16x16")) continue;
        if (*tile16 || sym.st_shndx != SHN_ABS || sym.st_value != 1 ||
            ELF64_ST_VISIBILITY(sym.st_other) != STV_HIDDEN) goto invalid;
        *tile16 = 1;
    }
    if (*tile16) return 0;

    /* Only the old row-major objects may omit the marker. */
    if (!code.sh_size || code.sh_offset > n || code.sh_size > n - code.sh_offset) goto invalid;
    unsigned loads = 0;
    for (size_t i = 0; i + 16 <= code.sh_size; i += 4) {
        uint32_t w[4];
        memcpy(w, raw + code.sh_offset + i, sizeof(w));
        if ((w[0] & ~0x4000u) == 0xD0710001u && w[1] >> 24 == 0x7C && w[3] == 0x7E000000u) ++loads;
    }
    if (loads == 8 || (draft && loads == 6)) return 0;
    set_err(err, cap, "missing step1_weights_16x16, cannot use unmarked %s with %u tensor loads", draft ? "draft" : "target", loads);
    return -1;
invalid:
    set_err(err, cap, "missing or invalid ELF symbol table or weight layout marker");
    return -1;
}

static int verify_object(const char *path, const char *expected_sha256_hex, uint8_t digest_out[32],
                         int draft, int *tile16, char *err, size_t err_cap) {
    if (!path) { set_err(err, err_cap, "null code object path"); return -1; }
    size_t n = 0;
    Elf64_Ehdr eh;
    uint8_t *raw = read_elf_file(path, &n, &eh, err, err_cap);
    if (!raw) return -1;
    uint8_t digest[32];
    int rc = verify_sha256_required(raw, n, path, expected_sha256_hex, 0, digest, err, err_cap);
    if (rc == 0) rc = check_no_relocations(raw, n, &eh, path, err, err_cap);
    if (rc == 0 && tile16) rc = weight_layout(raw, n, &eh, draft, tile16, err, err_cap);
    if (rc == 0 && digest_out) memcpy(digest_out, digest, 32u);
    free(raw);
    return rc;
}

int step1_gpu4_verify_object(const char *path, const char *expected_sha256_hex,
                                 uint8_t digest_out[32], char *err, size_t err_cap) {
    return verify_object(path, expected_sha256_hex, digest_out, 0, NULL, err, err_cap);
}

int step1_gpu4_verify_kernel(const char *path, const char *expected_sha256_hex, int draft,
                             int *tile16, char *err, size_t err_cap) {
    return verify_object(path, expected_sha256_hex, NULL, draft, tile16, err, err_cap);
}

int step1_gpu4_load_object(const Step1Gpu4KfdOps *kfd, void *kfd_ctx, int gpu,
                          const Step1Gpu4ObjSpec *spec, Step1Gpu4Obj *out,
                          char *err, size_t err_cap) {
    if (!kfd || !kfd->alloc_vram_exec || !spec || !spec->path || !out) {
        set_err(err, err_cap, "null argument to load_object");
        return -1;
    }
    memset(out, 0, sizeof(*out));
    if (spec->rank < 0 || spec->rank >= (int)STEP1_GPU4_RANKS) {
        set_err(err, err_cap, "invalid rank %d", spec->rank);
        return -1;
    }

    size_t n = 0;
    Elf64_Ehdr eh;
    uint8_t *raw = read_elf_file(spec->path, &n, &eh, err, err_cap);
    if (!raw) return -1;

    /* 1. Mandatory SHA-256 verification (live mode requires full 64-hex; 12-hex refused) */
    if (verify_sha256_required(raw, n, spec->path, spec->expected_sha256_hex,
                               kfd->is_live_gpu ? 1 : 0, out->sha256, err, err_cap) != 0) {
        free(raw);
        return -1;
    }

    /* 2. Refuse any ELF relocations */
    if (check_no_relocations(raw, n, &eh, spec->path, err, err_cap) != 0) {
        free(raw);
        return -1;
    }

    /* 3. Compute PT_LOAD image span & check .note for gfx1250 + workgroup limits */
    uint64_t max_vaddr = 0;
    int has_exec_seg = 0, has_note = 0;
    uint64_t note_off = 0, note_sz = 0;
    for (uint16_t i = 0; i < eh.e_phnum; ++i) {
        Elf64_Phdr ph;
        memcpy(&ph, raw + eh.e_phoff + (size_t)i * sizeof(ph), sizeof(ph));
        if (ph.p_type == PT_LOAD) {
            if (ph.p_offset + ph.p_filesz > n || ph.p_filesz > ph.p_memsz) {
                set_err(err, err_cap, "corrupt PT_LOAD %u in %s", i, spec->path);
                free(raw);
                return -1;
            }
            if (ph.p_vaddr + ph.p_memsz > max_vaddr) max_vaddr = ph.p_vaddr + ph.p_memsz;
            if (ph.p_flags & PF_X) has_exec_seg = 1;
        } else if (ph.p_type == PT_NOTE && ph.p_offset + ph.p_filesz <= n) {
            has_note = 1;
            note_off = ph.p_offset;
            note_sz  = ph.p_filesz;
        }
    }
    if (!has_exec_seg || max_vaddr == 0 || max_vaddr > (64ull << 20)) {
        set_err(err, err_cap, "missing executable PT_LOAD or invalid span in %s", spec->path);
        free(raw);
        return -1;
    }
    if (!has_note || !find_substr(raw + note_off, (size_t)note_sz, "gfx1250")) {
        set_err(err, err_cap, "%s missing gfx1250 AMDHSA note", spec->path);
        free(raw);
        return -1;
    }
    uint32_t max_flat_wg = 0, reqd_wg0 = 0;
    if (find_msgpack_u32(raw + note_off, (size_t)note_sz, ".max_flat_workgroup_size", &max_flat_wg) != 0 ||
        max_flat_wg < C1_THREADS) {
        set_err(err, err_cap, "%s max_flat_workgroup_size=%u < %u", spec->path, max_flat_wg, C1_THREADS);
        free(raw);
        return -1;
    }
    if (find_msgpack_reqd_wg0(raw + note_off, (size_t)note_sz, &reqd_wg0) == 0 &&
        reqd_wg0 != C1_THREADS) {
        set_err(err, err_cap, "%s reqd_workgroup_size[0]=%u != %u", spec->path, reqd_wg0, C1_THREADS);
        free(raw);
        return -1;
    }
    if (reqd_wg0 == 0) reqd_wg0 = C1_THREADS;

    /* 4. Locate body_0 and body_0.kd in .dynsym */
    uint64_t body_va = 0, kd_va = 0, kd_sz = 0;
    int found_body = 0, found_kd = 0;
    for (uint16_t s = 0; s < eh.e_shnum; ++s) {
        Elf64_Shdr sh;
        memcpy(&sh, raw + eh.e_shoff + (size_t)s * sizeof(sh), sizeof(sh));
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
            if (strcmp(sname, "body_0") == 0) {
                body_va = sym.st_value;
                found_body = 1;
            } else if (strcmp(sname, "body_0.kd") == 0) {
                kd_va = sym.st_value;
                kd_sz = sym.st_size;
                found_kd = 1;
            }
        }
    }
    if (!found_body || !found_kd || kd_sz != 64u || (kd_va & 63u) != 0 || kd_va + 64u > max_vaddr) {
        set_err(err, err_cap, "%s missing valid body_0 / 64B aligned body_0.kd", spec->path);
        free(raw);
        return -1;
    }

    /* 5. Materialize PT_LOAD image in host staging, inspect 64-byte amdhsa_kernel_descriptor_t */
    const size_t img_aligned = (size_t)((max_vaddr + 4095ull) & ~4095ull);
    const size_t alloc_bytes = img_aligned + STEP1_GPU4_EXEC_GUARD;
    uint8_t *stage = (uint8_t *)calloc(1, alloc_bytes);
    if (!stage) { free(raw); set_err(err, err_cap, "OOM staging image"); return -1; }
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

    if (ps != 0u) {
        set_err(err, err_cap, "%s requires %u B/lane scratch (0-scratch object required)",
                spec->path, ps);
        free(stage);
        return -1;
    }
    if (ks != C1_ARG_BYTES) {
        set_err(err, err_cap, "%s kernarg_size=%u != %u", spec->path, ks, C1_ARG_BYTES);
        free(stage);
        return -1;
    }
    if (gs > C1_LDS) {
        set_err(err, err_cap, "%s group_segment_fixed_size=%u > C1_LDS (%u)", spec->path, gs, C1_LDS);
        free(stage);
        return -1;
    }
    if ((int64_t)kd_va + entry_off != (int64_t)body_va) {
        set_err(err, err_cap, "%s body_0.kd entry offset 0x%llx != body_0 0x%llx",
                spec->path, (unsigned long long)(kd_va + (uint64_t)entry_off),
                (unsigned long long)body_va);
        free(stage);
        return -1;
    }

    /* 6. Allocate executable VRAM on target GPU and copy materialized image + 32 KiB zero guard */
    void *dev_base = kfd->alloc_vram_exec(kfd_ctx, gpu, alloc_bytes);
    if (!dev_base) {
        set_err(err, err_cap, "alloc_vram_exec(%zu B) failed on gpu %d", alloc_bytes, gpu);
        free(stage);
        return -1;
    }
    memcpy(dev_base, stage, alloc_bytes);
    free(stage);

    out->base_va           = dev_base;
    out->desc_va           = (uint8_t *)dev_base + kd_va;
    out->image_bytes       = max_vaddr;
    out->alloc_bytes       = alloc_bytes;
    out->group_seg_fixed   = gs;
    out->private_seg_fixed = ps;
    out->kernarg_size      = ks;
    out->reqd_wg_x         = reqd_wg0;
    out->max_flat_wg       = max_flat_wg;
    out->lds_bytes         = C1_LDS;
    out->grid_wgs          = C1_GROUPS;
    out->block_x           = C1_THREADS;
    out->cluster_x         = C1_CLUSTER;
    out->rank              = spec->rank;
    out->is_draft          = spec->is_draft ? 1 : 0;
    return 0;
}
