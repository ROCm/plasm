// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* See step1_tp8_set.h. */
#include "step1_tp8_set.h"

#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

__attribute__((format(printf, 3, 4))) static int fail(char *err, size_t cap, const char *f, ...) {
    va_list v; va_start(v, f); if (err && cap) vsnprintf(err, cap, f, v); va_end(v); return -1;
}
static int hex64(const char *s) { return strlen(s) == 64 && strspn(s, "0123456789abcdef") == 64; }

static int file_sha(const char *path, char hex[65], char **text, char *err, size_t cap) {
    FILE *f = fopen(path, "rb");
    long n;
    char *b;
    if (!f) return fail(err, cap, "cannot open %s", path);
    if (fseek(f, 0, SEEK_END) || (n = ftell(f)) < 0 || n > 1 << 24 || !(b = malloc((size_t)n + 1))) { fclose(f); return fail(err, cap, "cannot read %s", path); }
    rewind(f);
    const size_t k = fread(b, 1, (size_t)n, f);
    fclose(f);
    if (k != (size_t)n) { free(b); return fail(err, cap, "cannot read %s", path); }
    b[n] = 0;
    step1_gpu4_sha256(b, (size_t)n, hex);
    *text = b;
    return 0;
}

int step1_tp8_set_load(const char *file, int rank0, Step1Tp8Set *o, char *err, size_t cap) {
    char line[1200], dir[512] = "", reg_sha[65] = "";
    int seen_t = 0, seen_d = 0, no = 0;
    memset(o, 0, sizeof *o);
    FILE *f = fopen(file, "r");
    if (!f) return fail(err, cap, "cannot open the object set %s", file);
    const char *sl = strrchr(file, '/');
    if (sl) snprintf(dir, sizeof dir, "%.*s", (int)(sl - file + 1), file);
    while (fgets(line, sizeof line, f)) {
        char k[32], a[128], b[512], x[8], *c = strchr(line, '#');
        ++no;
        if (c) *c = 0;
        const int n = sscanf(line, "%31s %127s %511s %7s", k, a, b, x);
        if (n <= 0) continue;
#define BAD(...) do { fclose(f); return fail(err, cap, __VA_ARGS__); } while (0)
        int *flag = !strcmp(k, "target_weights") ? &seen_t : !strcmp(k, "draft_weights") ? &seen_d : NULL;
        if (flag) {
            if (n != 2 || *flag || (strcmp(a, "tile16") && strcmp(a, "rows"))) BAD("%s:%d: want one line '%s tile16|rows'", file, no, k);
            *flag = 1;
            *(flag == &seen_t ? &o->target_tile16 : &o->draft_tile16) = a[0] == 't';
            continue;
        }
        char *sha = NULL, *path = NULL;
        if (k[0] == 'r' && k[1] >= '0' && k[1] <= '7' && (!strcmp(k + 2, "_target") || !strcmp(k + 2, "_draft"))) {
            const int i = (k[1] - '0') * 2 + (k[3] == 'd');
            sha = o->sha[i]; path = o->path[i];
        } else if (!strcmp(k, "wt_copy")) { sha = o->wt_sha; path = o->wt_path; }
        else if (!strcmp(k, "hi_copy")) { sha = o->hi_sha; path = o->hi_path; }
        else if (!strcmp(k, "registry")) { sha = reg_sha; path = o->registry; }
        else BAD("%s:%d: unknown entry %s", file, no, k);
        if (n != 3 || !hex64(a)) BAD("%s:%d: want '%s SHA256 PATH'", file, no, k);
        if (sha[0]) BAD("%s:%d: %s is there twice", file, no, k);
        if (strlen(dir) + strlen(b) >= 512) BAD("%s:%d: path too long", file, no);
        memcpy(sha, a, 65);
        if (b[0] == '/') snprintf(path, 512, "%s", b);
        else snprintf(path, 512, "%.*s%.*s", (int)strlen(dir), dir, (int)(511 - strlen(dir)), b);
#undef BAD
    }
    fclose(f);
    if (!seen_t || !seen_d) return fail(err, cap, "%s: no line %s", file, !seen_t ? "target_weights" : "draft_weights");
    if (!reg_sha[0]) return fail(err, cap, "%s: no line registry", file);
    for (int i = 0; i < 16; ++i) if (!o->sha[i][0]) return fail(err, cap, "%s: no line r%d_%s", file, i / 2, i & 1 ? "draft" : "target");
    if (!o->wt_sha[0] || !o->hi_sha[0]) return fail(err, cap, "%s: no line %s", file, o->wt_sha[0] ? "hi_copy" : "wt_copy");
    for (int i = 0; i < 16; ++i) for (int j = 0; j < i; ++j)
        if (!strcmp(o->sha[i], o->sha[j])) return fail(err, cap, "ranks %d and %d have the same object (%.12s): not a set for 8 ranks", j / 2, i / 2, o->sha[i]);

    /* every rank object, also those of the other tray, against the registry */
    char hex[65], *text = NULL;
    if (file_sha(o->registry, hex, &text, err, cap)) return -1;
    if (strcmp(hex, reg_sha)) { free(text); return fail(err, cap, "registry %s has SHA-256 %.12s, the object set says %.12s", o->registry, hex, reg_sha); }
    int ok[16] = {0};
    no = 0;
    for (char *p = text, *e; *p; p = e) {
        char s[80], kind[24], rk[8], nm[256];
        e = strchr(p, '\n');
        if (e) *e++ = 0; else e = p + strlen(p);
        ++no;
        if (*p == '#' || !*p) continue;
        if (sscanf(p, "%79s %23s %7s %255s", s, kind, rk, nm) != 4 || !hex64(s)) { free(text); return fail(err, cap, "registry line %d is damaged", no); }
        for (int i = 0; i < 16; ++i) if (!strcmp(s, o->sha[i])) {
            const char *want = i & 1 ? "draft" : "target";
            char w[256];
            snprintf(w, sizeof w, "r%d_%s: object %.12s is %s rank %s (%.80s), wanted %s rank %d", i / 2, i & 1 ? "draft" : "target", s, kind, rk, nm, want, i / 2);
            if (strcmp(kind, want) || rk[0] != '0' + i / 2 || rk[1]) { free(text); return fail(err, cap, "%s", w); }
            ok[i] = 1;
        }
    }
    free(text);
    for (int i = 0; i < 16; ++i) if (!ok[i]) return fail(err, cap, "r%d_%s: object %.12s is not in the registry", i / 2, i & 1 ? "draft" : "target", o->sha[i]);

    /* the files this tray loads */
    char why[384];
    for (int i = rank0 * 2; i < rank0 * 2 + 8; ++i) if (step1_gpu4_verify_object(o->path[i], o->sha[i], NULL, why, sizeof why)) return fail(err, cap, "r%d_%s: %s", i / 2, i & 1 ? "draft" : "target", why);
    if (step1_gpu4_verify_object(o->wt_path, o->wt_sha, NULL, why, sizeof why)) return fail(err, cap, "wt_copy: %s", why);
    if (step1_gpu4_verify_object(o->hi_path, o->hi_sha, NULL, why, sizeof why)) return fail(err, cap, "hi_copy: %s", why);

    char all[2048];
    size_t n = (size_t)snprintf(all, sizeof all, "%d %d %s %s", o->target_tile16, o->draft_tile16, o->wt_sha, o->hi_sha);
    for (int i = 0; i < 16; ++i) n += (size_t)snprintf(all + n, sizeof all - n, " %s", o->sha[i]);
    step1_gpu4_sha256(all, n, o->set_sha);
    return 0;
}

void step1_tp8_set_local(const Step1Tp8Set *s, int rank0, Step1Gpu4Manifest *m) {
    memset(m, 0, sizeof *m);
    for (int i = 0; i < 8; ++i) {
        const int g = rank0 * 2 + i;
        memcpy(m->obj_paths[i], s->path[g], sizeof m->obj_paths[i]);
        memcpy(m->obj_shas[i], s->sha[g], 65);
        m->objs[i] = (Step1Gpu4ObjSpec){m->obj_paths[i], m->obj_shas[i], i / 2, i & 1};
    }
    memcpy(m->wt_path, s->wt_path, sizeof m->wt_path); memcpy(m->wt_sha, s->wt_sha, 65);
    memcpy(m->set_sha256, s->set_sha, 65);
}
