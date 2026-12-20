/*
 * serving/tool_call.c - Qwen4 tool calling and reasoning: JSON DOM, chat template, streaming parser.
 * C11, libc only (allocation, memory and string functions, vsnprintf). See tool_call.h.
 */
#include "tool_call.h"

#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ============================================================================ buffer */

static void oom(void) {
    static const char m[] = "plasm tool_call: out of memory\n";
    fwrite(m, 1, sizeof(m) - 1, stderr);
    abort();
}

void plasm_buf_reserve(PlasmBuf *b, size_t extra) {
    if (b->n + extra + 1 <= b->cap)
        return;
    size_t cap = b->cap ? b->cap : 64;
    while (cap < b->n + extra + 1) {
        if (cap > ((size_t)-1) / 2)
            oom();
        cap *= 2;
    }
    char *p = realloc(b->p, cap);
    if (!p)
        oom();
    b->p = p;
    b->cap = cap;
}

void plasm_buf_put(PlasmBuf *b, const void *s, size_t n) {
    plasm_buf_reserve(b, n);
    if (n)
        memcpy(b->p + b->n, s, n);
    b->n += n;
    b->p[b->n] = 0;
}

void plasm_buf_puts(PlasmBuf *b, const char *s) { plasm_buf_put(b, s, strlen(s)); }

void plasm_buf_putc(PlasmBuf *b, char c) { plasm_buf_put(b, &c, 1); }

void plasm_buf_printf(PlasmBuf *b, const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    char tmp[256];
    va_list ap2;
    va_copy(ap2, ap);
    int k = vsnprintf(tmp, sizeof(tmp), fmt, ap);
    va_end(ap);
    if (k < 0) {
        va_end(ap2);
        return;
    }
    if ((size_t)k < sizeof(tmp)) {
        plasm_buf_put(b, tmp, (size_t)k);
    } else {
        plasm_buf_reserve(b, (size_t)k);
        vsnprintf(b->p + b->n, (size_t)k + 1, fmt, ap2);
        b->n += (size_t)k;
    }
    va_end(ap2);
}

void plasm_buf_free(PlasmBuf *b) {
    free(b->p);
    b->p = NULL;
    b->n = b->cap = 0;
}

/* Decode one UTF-8 scalar at s[0..n). Returns its length (1..4), or 0 if the bytes are not valid UTF-8. */
static size_t utf8_dec(const unsigned char *s, size_t n, uint32_t *cp) {
    unsigned c = s[0];
    if (c < 0x80) {
        *cp = c;
        return 1;
    }
    size_t len;
    uint32_t v;
    unsigned lo = 0x80, hi = 0xBF;
    if (c >= 0xC2 && c <= 0xDF) {
        len = 2;
        v = c & 0x1F;
    } else if (c >= 0xE0 && c <= 0xEF) {
        len = 3;
        v = c & 0x0F;
        if (c == 0xE0)
            lo = 0xA0;
        if (c == 0xED)
            hi = 0x9F;
    } else if (c >= 0xF0 && c <= 0xF4) {
        len = 4;
        v = c & 0x07;
        if (c == 0xF0)
            lo = 0x90;
        if (c == 0xF4)
            hi = 0x8F;
    } else {
        return 0;
    }
    if (n < len)
        return 0;
    for (size_t i = 1; i < len; i++) {
        unsigned d = s[i];
        if (d < lo || d > hi)
            return 0;
        lo = 0x80;
        hi = 0xBF;
        v = (v << 6) | (d & 0x3F);
    }
    *cp = v;
    return len;
}

/* Length of the maximal invalid subpart at s[0..n) (what one U+FFFD replaces in Python's "replace" decoding). */
static size_t utf8_bad_len(const unsigned char *s, size_t n) {
    unsigned c = s[0];
    size_t need;
    unsigned lo = 0x80, hi = 0xBF;
    if (c >= 0xC2 && c <= 0xDF)
        need = 2;
    else if (c >= 0xE0 && c <= 0xEF) {
        need = 3;
        lo = c == 0xE0 ? 0xA0 : 0x80;
        hi = c == 0xED ? 0x9F : 0xBF;
    } else if (c >= 0xF0 && c <= 0xF4) {
        need = 4;
        lo = c == 0xF0 ? 0x90 : 0x80;
        hi = c == 0xF4 ? 0x8F : 0xBF;
    } else
        return 1;
    size_t k = 1;
    while (k < need && k < n && s[k] >= lo && s[k] <= hi) {
        k++;
        lo = 0x80;
        hi = 0xBF;
    }
    return k;
}

static void put_utf8(PlasmBuf *b, uint32_t cp) {
    char t[4];
    if (cp < 0x80) {
        t[0] = (char)cp;
        plasm_buf_put(b, t, 1);
    } else if (cp < 0x800) {
        t[0] = (char)(0xC0 | (cp >> 6));
        t[1] = (char)(0x80 | (cp & 0x3F));
        plasm_buf_put(b, t, 2);
    } else if (cp < 0x10000) {
        t[0] = (char)(0xE0 | (cp >> 12));
        t[1] = (char)(0x80 | ((cp >> 6) & 0x3F));
        t[2] = (char)(0x80 | (cp & 0x3F));
        plasm_buf_put(b, t, 3);
    } else {
        t[0] = (char)(0xF0 | (cp >> 18));
        t[1] = (char)(0x80 | ((cp >> 12) & 0x3F));
        t[2] = (char)(0x80 | ((cp >> 6) & 0x3F));
        t[3] = (char)(0x80 | (cp & 0x3F));
        plasm_buf_put(b, t, 4);
    }
}

void plasm_buf_json_str(PlasmBuf *b, const char *s, size_t n, int ascii) {
    static const char hx[] = "0123456789abcdef";
    plasm_buf_reserve(b, n + 2);
    plasm_buf_putc(b, '"');
    size_t i = 0;
    while (i < n) {
        size_t run = i;
        while (run < n) {
            unsigned char c = (unsigned char)s[run];
            if (c < 0x20 || c == '"' || c == '\\' || (ascii && c >= 0x80))
                break;
            run++;
        }
        if (run > i) {
            plasm_buf_put(b, s + i, run - i);
            i = run;
            continue;
        }
        unsigned char c = (unsigned char)s[i];
        char e[12];
        if (c == '"' || c == '\\') {
            e[0] = '\\';
            e[1] = (char)c;
            plasm_buf_put(b, e, 2);
            i++;
        } else if (c < 0x20) {
            const char *sh = NULL;
            switch (c) {
            case '\n': sh = "\\n"; break;
            case '\r': sh = "\\r"; break;
            case '\t': sh = "\\t"; break;
            case '\b': sh = "\\b"; break;
            case '\f': sh = "\\f"; break;
            default: break;
            }
            if (sh) {
                plasm_buf_put(b, sh, 2);
            } else {
                memcpy(e, "\\u00", 4);
                e[4] = hx[c >> 4];
                e[5] = hx[c & 15];
                plasm_buf_put(b, e, 6);
            }
            i++;
        } else { /* ascii mode, non-ASCII byte */
            uint32_t cp;
            size_t l = utf8_dec((const unsigned char *)s + i, n - i, &cp);
            if (!l) {
                cp = 0xFFFD;
                l = 1;
            }
            i += l;
            uint32_t u[2];
            int nu = 1;
            if (cp >= 0x10000) {
                cp -= 0x10000;
                u[0] = 0xD800 | (cp >> 10);
                u[1] = 0xDC00 | (cp & 0x3FF);
                nu = 2;
            } else {
                u[0] = cp;
            }
            for (int k = 0; k < nu; k++) {
                e[0] = '\\';
                e[1] = 'u';
                e[2] = hx[(u[k] >> 12) & 15];
                e[3] = hx[(u[k] >> 8) & 15];
                e[4] = hx[(u[k] >> 4) & 15];
                e[5] = hx[u[k] & 15];
                plasm_buf_put(b, e, 6);
            }
        }
    }
    plasm_buf_putc(b, '"');
}

/* ============================================================================ JSON DOM */

typedef struct ArenaBlk {
    struct ArenaBlk *next;
    size_t used, cap;
    _Alignas(16) unsigned char data[];
} ArenaBlk;

struct PlasmJsonDoc {
    ArenaBlk *blk;
    PlasmJson *root;
    size_t values; /* values parsed (scalars, arrays and objects) */
};

static void *arena_alloc(PlasmJsonDoc *d, size_t n) {
    n = (n + 15) & ~(size_t)15;
    if (!d->blk || d->blk->cap - d->blk->used < n) {
        size_t cap = n > 65536 ? n : 65536;
        ArenaBlk *b = malloc(sizeof(ArenaBlk) + cap);
        if (!b)
            oom();
        b->next = d->blk;
        b->used = 0;
        b->cap = cap;
        d->blk = b;
    }
    void *p = d->blk->data + d->blk->used;
    d->blk->used += n;
    return p;
}

typedef struct {
    PlasmJsonDoc *d;
    const unsigned char *s;
    size_t n, i;
    int depth;
    char *err;
    size_t errn;
    int failed;
    size_t values, max_values; /* values parsed so far; the limit (0 = none) */
    int too_many;
} JP;

static void jp_fail(JP *p, const char *msg) {
    if (!p->failed && p->err && p->errn)
        snprintf(p->err, p->errn, "invalid JSON: %s at offset %zu", msg, p->i);
    p->failed = 1;
}

static void jp_ws(JP *p) {
    while (p->i < p->n) {
        unsigned char c = p->s[p->i];
        if (c != ' ' && c != '\t' && c != '\n' && c != '\r')
            break;
        p->i++;
    }
}

static PlasmJson *jp_node(JP *p, PlasmJsonType t) {
    PlasmJson *v = arena_alloc(p->d, sizeof(PlasmJson));
    memset(v, 0, sizeof(*v));
    v->type = t;
    return v;
}

static int hexv(unsigned char c) {
    if (c >= '0' && c <= '9')
        return c - '0';
    if (c >= 'a' && c <= 'f')
        return c - 'a' + 10;
    if (c >= 'A' && c <= 'F')
        return c - 'A' + 10;
    return -1;
}

static int jp_u4(JP *p, uint32_t *out) {
    if (p->n - p->i < 4)
        return 0;
    uint32_t v = 0;
    for (int k = 0; k < 4; k++) {
        int h = hexv(p->s[p->i + (size_t)k]);
        if (h < 0)
            return 0;
        v = (v << 4) | (uint32_t)h;
    }
    p->i += 4;
    *out = v;
    return 1;
}

/* Parse a string literal (p->i at the opening quote). Result in arena. */
static int jp_string(JP *p, char **out, size_t *outlen) {
    p->i++;
    size_t start = p->i;
    int simple = 1;
    while (p->i < p->n) {
        unsigned char c = p->s[p->i];
        if (c == '"')
            break;
        if (c == '\\' || c >= 0x80 || c < 0x20) {
            simple = 0;
            break;
        }
        p->i++;
    }
    if (simple) {
        if (p->i >= p->n) {
            jp_fail(p, "unterminated string");
            return 0;
        }
        size_t len = p->i - start;
        char *r = arena_alloc(p->d, len + 1);
        memcpy(r, p->s + start, len);
        r[len] = 0;
        p->i++;
        *out = r;
        *outlen = len;
        return 1;
    }
    p->i = start;
    PlasmBuf b = {0};
    for (;;) {
        if (p->i >= p->n) {
            jp_fail(p, "unterminated string");
            goto bad;
        }
        unsigned char c = p->s[p->i];
        if (c == '"') {
            p->i++;
            break;
        }
        if (c < 0x20) {
            jp_fail(p, "control character in string");
            goto bad;
        }
        if (c == '\\') {
            p->i++;
            if (p->i >= p->n) {
                jp_fail(p, "bad escape");
                goto bad;
            }
            unsigned char e = p->s[p->i++];
            switch (e) {
            case '"': plasm_buf_putc(&b, '"'); break;
            case '\\': plasm_buf_putc(&b, '\\'); break;
            case '/': plasm_buf_putc(&b, '/'); break;
            case 'b': plasm_buf_putc(&b, '\b'); break;
            case 'f': plasm_buf_putc(&b, '\f'); break;
            case 'n': plasm_buf_putc(&b, '\n'); break;
            case 'r': plasm_buf_putc(&b, '\r'); break;
            case 't': plasm_buf_putc(&b, '\t'); break;
            case 'u': {
                uint32_t u;
                if (!jp_u4(p, &u)) {
                    jp_fail(p, "bad \\u escape");
                    goto bad;
                }
                if (u >= 0xD800 && u <= 0xDBFF) {
                    uint32_t lo;
                    size_t save = p->i;
                    if (p->n - p->i >= 6 && p->s[p->i] == '\\' && p->s[p->i + 1] == 'u') {
                        p->i += 2;
                        if (jp_u4(p, &lo) && lo >= 0xDC00 && lo <= 0xDFFF) {
                            u = 0x10000 + ((u - 0xD800) << 10) + (lo - 0xDC00);
                        } else {
                            p->i = save;
                            u = 0xFFFD;
                        }
                    } else {
                        u = 0xFFFD;
                    }
                } else if (u >= 0xDC00 && u <= 0xDFFF) {
                    u = 0xFFFD;
                }
                put_utf8(&b, u);
                break;
            }
            default:
                jp_fail(p, "bad escape");
                goto bad;
            }
            continue;
        }
        if (c >= 0x80) {
            uint32_t cp;
            size_t l = utf8_dec(p->s + p->i, p->n - p->i, &cp);
            if (!l) {
                jp_fail(p, "invalid UTF-8");
                goto bad;
            }
            plasm_buf_put(&b, p->s + p->i, l);
            p->i += l;
            continue;
        }
        plasm_buf_putc(&b, (char)c);
        p->i++;
    }
    {
        char *r = arena_alloc(p->d, b.n + 1);
        if (b.n)
            memcpy(r, b.p, b.n);
        r[b.n] = 0;
        *out = r;
        *outlen = b.n;
        plasm_buf_free(&b);
        return 1;
    }
bad:
    plasm_buf_free(&b);
    return 0;
}

/* Length of a JSON number literal at s[0..n), or 0. */
static size_t json_number_len(const unsigned char *s, size_t n) {
    size_t i = 0;
    if (i < n && s[i] == '-')
        i++;
    if (i >= n)
        return 0;
    if (s[i] == '0') {
        i++;
    } else if (s[i] >= '1' && s[i] <= '9') {
        while (i < n && s[i] >= '0' && s[i] <= '9')
            i++;
    } else {
        return 0;
    }
    if (i < n && s[i] == '.') {
        i++;
        size_t d = i;
        while (i < n && s[i] >= '0' && s[i] <= '9')
            i++;
        if (i == d)
            return 0;
    }
    if (i < n && (s[i] == 'e' || s[i] == 'E')) {
        i++;
        if (i < n && (s[i] == '+' || s[i] == '-'))
            i++;
        size_t d = i;
        while (i < n && s[i] >= '0' && s[i] <= '9')
            i++;
        if (i == d)
            return 0;
    }
    return i;
}

static PlasmJson *jp_value(JP *p);

static PlasmJson *jp_container(JP *p, int is_obj) {
    if (++p->depth > 512) {
        jp_fail(p, "nesting too deep");
        return NULL;
    }
    p->i++;
    size_t cap = 0, cnt = 0;
    PlasmJson **items = NULL;
    char **keys = NULL;
    size_t *klens = NULL;
    PlasmJson *v = NULL;
    jp_ws(p);
    if (p->i < p->n && p->s[p->i] == (is_obj ? '}' : ']')) {
        p->i++;
        goto done;
    }
    for (;;) {
        char *k = NULL;
        size_t kl = 0;
        jp_ws(p);
        if (is_obj) {
            if (p->i >= p->n || p->s[p->i] != '"') {
                jp_fail(p, "expected object key");
                goto bad;
            }
            if (!jp_string(p, &k, &kl))
                goto bad;
            jp_ws(p);
            if (p->i >= p->n || p->s[p->i] != ':') {
                jp_fail(p, "expected ':'");
                goto bad;
            }
            p->i++;
        }
        PlasmJson *it = jp_value(p);
        if (!it)
            goto bad;
        if (cnt == cap) {
            cap = cap ? cap * 2 : 8;
            PlasmJson **ni = realloc(items, cap * sizeof(*ni));
            if (!ni)
                oom();
            items = ni;
            if (is_obj) {
                char **nk = realloc(keys, cap * sizeof(*nk));
                size_t *nl = realloc(klens, cap * sizeof(*nl));
                if (!nk || !nl)
                    oom();
                keys = nk;
                klens = nl;
            }
        }
        items[cnt] = it;
        if (is_obj) {
            keys[cnt] = k;
            klens[cnt] = kl;
        }
        cnt++;
        jp_ws(p);
        if (p->i < p->n && p->s[p->i] == ',') {
            p->i++;
            continue;
        }
        if (p->i < p->n && p->s[p->i] == (is_obj ? '}' : ']')) {
            p->i++;
            break;
        }
        jp_fail(p, is_obj ? "expected ',' or '}'" : "expected ',' or ']'");
        goto bad;
    }
done:
    v = jp_node(p, is_obj ? PLASM_JSON_OBJECT : PLASM_JSON_ARRAY);
    v->n = cnt;
    if (cnt) {
        v->items = arena_alloc(p->d, cnt * sizeof(PlasmJson *));
        memcpy(v->items, items, cnt * sizeof(PlasmJson *));
        if (is_obj) {
            v->keys = arena_alloc(p->d, cnt * sizeof(char *));
            v->key_lens = arena_alloc(p->d, cnt * sizeof(size_t));
            memcpy(v->keys, keys, cnt * sizeof(char *));
            memcpy(v->key_lens, klens, cnt * sizeof(size_t));
        }
    }
bad:
    free(items);
    free(keys);
    free(klens);
    p->depth--;
    return v;
}

static PlasmJson *jp_value(JP *p) {
    jp_ws(p);
    if (p->i >= p->n) {
        jp_fail(p, "unexpected end");
        return NULL;
    }
    if (++p->values > p->max_values && p->max_values) {
        if (!p->failed && p->err && p->errn)
            snprintf(p->err, p->errn, "the request has more than %zu JSON values", p->max_values);
        p->failed = p->too_many = 1;
        return NULL;
    }
    unsigned char c = p->s[p->i];
    if (c == '{')
        return jp_container(p, 1);
    if (c == '[')
        return jp_container(p, 0);
    if (c == '"') {
        PlasmJson *v = jp_node(p, PLASM_JSON_STRING);
        if (!jp_string(p, &v->str, &v->len))
            return NULL;
        return v;
    }
    static const struct {
        const char *w;
        PlasmJsonType t;
    } lits[] = {{"true", PLASM_JSON_TRUE}, {"false", PLASM_JSON_FALSE}, {"null", PLASM_JSON_NULL}};
    for (size_t k = 0; k < 3; k++) {
        size_t l = strlen(lits[k].w);
        if (p->n - p->i >= l && memcmp(p->s + p->i, lits[k].w, l) == 0) {
            p->i += l;
            return jp_node(p, lits[k].t);
        }
    }
    size_t l = json_number_len(p->s + p->i, p->n - p->i);
    if (l) {
        PlasmJson *v = jp_node(p, PLASM_JSON_NUMBER);
        v->str = arena_alloc(p->d, l + 1);
        memcpy(v->str, p->s + p->i, l);
        v->str[l] = 0;
        v->len = l;
        p->i += l;
        return v;
    }
    jp_fail(p, "unexpected character");
    return NULL;
}

PlasmJsonDoc *plasm_json_parse(const char *s, size_t n, char *err, size_t errn) {
    return plasm_json_parse_max(s, n, 0, NULL, err, errn);
}

PlasmJsonDoc *plasm_json_parse_max(const char *s, size_t n, size_t max_values, int *too_many, char *err, size_t errn) {
    PlasmJsonDoc *d = calloc(1, sizeof(*d));
    if (!d)
        oom();
    JP p = {d, (const unsigned char *)s, n, 0, 0, err, errn, 0, 0, max_values, 0};
    if (too_many)
        *too_many = 0;
    if (err && errn)
        err[0] = 0;
    PlasmJson *v = jp_value(&p);
    if (v && !p.failed) {
        jp_ws(&p);
        if (p.i != n)
            jp_fail(&p, "trailing data");
    }
    if (!v || p.failed) {
        if (too_many)
            *too_many = p.too_many;
        plasm_json_free(d);
        return NULL;
    }
    d->root = v;
    d->values = p.values;
    return d;
}

size_t plasm_json_values(const PlasmJsonDoc *d) { return d ? d->values : 0; }

PlasmJson *plasm_json_root(PlasmJsonDoc *d) { return d ? d->root : NULL; }

void plasm_json_free(PlasmJsonDoc *d) {
    if (!d)
        return;
    ArenaBlk *b = d->blk;
    while (b) {
        ArenaBlk *nx = b->next;
        free(b);
        b = nx;
    }
    free(d);
}

const PlasmJson *plasm_json_get(const PlasmJson *obj, const char *key) {
    if (!obj || obj->type != PLASM_JSON_OBJECT)
        return NULL;
    size_t kl = strlen(key);
    for (size_t i = obj->n; i-- > 0;)
        if (obj->key_lens[i] == kl && memcmp(obj->keys[i], key, kl) == 0)
            return obj->items[i];
    return NULL;
}

int plasm_json_is_str(const PlasmJson *v, const char *s) {
    return v && v->type == PLASM_JSON_STRING && v->len == strlen(s) && memcmp(v->str, s, v->len) == 0;
}

/* A JSON number as Python's json.dumps writes it after json.loads (style 1, the template's view): integers
   keep their exact digits ("-0" is 0), anything with a fraction or exponent is a float written as repr() does
   (shortest round-trip digits, fixed notation for exponents in [-4, 16), ".0" on whole values, Infinity past
   the double range): 1e3 -> 1000.0, 1.00 -> 1.0, 1E-5 -> 1e-05. */
static void py_number(PlasmBuf *b, const char *s, size_t n) {
    if (!memchr(s, '.', n) && !memchr(s, 'e', n) && !memchr(s, 'E', n)) {
        if (n == 2 && s[0] == '-' && s[1] == '0')
            plasm_buf_putc(b, '0');
        else
            plasm_buf_put(b, s, n);
        return;
    }
    double d = strtod(s, NULL); /* s is a NUL-terminated JSON number; out of range: +-HUGE_VAL or 0 */
    int neg = s[0] == '-';
    if (d > 1.7976931348623157e308 || d < -1.7976931348623157e308) {
        plasm_buf_puts(b, neg ? "-Infinity" : "Infinity");
        return;
    }
    /* shortest %.*e that reads back as d */
    char e[40];
    for (int prec = 0; prec <= 16; prec++) {
        snprintf(e, sizeof(e), "%.*e", prec, d);
        if (strtod(e, NULL) == d)
            break;
    }
    /* e: [-]D[.DDD]e[+-]XX */
    const char *q = e + (e[0] == '-');
    char dig[24];
    int nd = 0;
    for (; *q && *q != 'e'; q++)
        if (*q != '.')
            dig[nd++] = *q;
    int x = 0, xneg = q[1] == '-';
    for (q += 2; *q >= '0' && *q <= '9'; q++)
        x = x * 10 + (*q - '0');
    if (xneg)
        x = -x;
    while (nd > 1 && dig[nd - 1] == '0')
        nd--;
    if (neg)
        plasm_buf_putc(b, '-');
    if (x >= -4 && x < 16) {
        if (x >= 0) {
            for (int i = 0; i <= x; i++)
                plasm_buf_putc(b, i < nd ? dig[i] : '0');
            plasm_buf_putc(b, '.');
            if (nd > x + 1)
                plasm_buf_put(b, dig + x + 1, (size_t)(nd - x - 1));
            else
                plasm_buf_putc(b, '0');
        } else {
            plasm_buf_puts(b, "0.");
            for (int i = 0; i < -x - 1; i++)
                plasm_buf_putc(b, '0');
            plasm_buf_put(b, dig, (size_t)nd);
        }
    } else {
        plasm_buf_putc(b, dig[0]);
        if (nd > 1) {
            plasm_buf_putc(b, '.');
            plasm_buf_put(b, dig + 1, (size_t)(nd - 1));
        }
        char xs[16];
        snprintf(xs, sizeof(xs), "e%c%02d", x < 0 ? '-' : '+', x < 0 ? -x : x);
        plasm_buf_puts(b, xs);
    }
}

static void json_write(PlasmBuf *b, const PlasmJson *v, int style, int ascii) {
    const char *comma = style ? ", " : ",";
    const char *colon = style ? ": " : ":";
    switch (v->type) {
    case PLASM_JSON_NULL: plasm_buf_puts(b, "null"); break;
    case PLASM_JSON_TRUE: plasm_buf_puts(b, "true"); break;
    case PLASM_JSON_FALSE: plasm_buf_puts(b, "false"); break;
    case PLASM_JSON_NUMBER:
        if (style)
            py_number(b, v->str, v->len);
        else
            plasm_buf_put(b, v->str, v->len);
        break;
    case PLASM_JSON_STRING: plasm_buf_json_str(b, v->str, v->len, ascii); break;
    case PLASM_JSON_ARRAY:
        plasm_buf_putc(b, '[');
        for (size_t i = 0; i < v->n; i++) {
            if (i)
                plasm_buf_puts(b, comma);
            json_write(b, v->items[i], style, ascii);
        }
        plasm_buf_putc(b, ']');
        break;
    case PLASM_JSON_OBJECT:
        plasm_buf_putc(b, '{');
        for (size_t i = 0; i < v->n; i++) {
            if (i)
                plasm_buf_puts(b, comma);
            plasm_buf_json_str(b, v->keys[i], v->key_lens[i], ascii);
            plasm_buf_puts(b, colon);
            json_write(b, v->items[i], style, ascii);
        }
        plasm_buf_putc(b, '}');
        break;
    }
}

void plasm_json_write(PlasmBuf *b, const PlasmJson *v, int style) { json_write(b, v, style, 0); }

/* ============================================================================ names, UTF-8 */

int plasm_tool_name_valid(const char *s, size_t n) {
    if (!s || !n)
        return 0;
    for (size_t i = 0; i < n; i++) {
        unsigned char c = (unsigned char)s[i];
        if (c < 0x20 || c == 0x7F || c == '<' || c == '>')
            return 0;
    }
    return 1;
}

size_t plasm_utf8_prefix(const char *s, size_t n, size_t max) {
    if (n <= max)
        return n;
    size_t k = max;
    while (k > 0 && ((unsigned char)s[k] & 0xC0) == 0x80)
        k--;
    return k;
}

/* Python str.isspace(): what str.strip() and the template's trim filter remove */
static int py_space(uint32_t c) {
    return (c >= 0x09 && c <= 0x0D) || (c >= 0x1C && c <= 0x20) || c == 0x85 || c == 0xA0 || c == 0x1680 ||
           (c >= 0x2000 && c <= 0x200A) || c == 0x2028 || c == 0x2029 || c == 0x202F || c == 0x205F || c == 0x3000;
}

/* str.strip() on valid UTF-8 */
static void py_strip(const char **s, size_t *n) {
    const unsigned char *u = (const unsigned char *)*s;
    size_t a = 0, e = *n;
    while (a < e) {
        uint32_t cp;
        size_t l = utf8_dec(u + a, e - a, &cp);
        if (!l || !py_space(cp))
            break;
        a += l;
    }
    while (e > a) {
        size_t st = e - 1;
        while (st > a && (u[st] & 0xC0) == 0x80 && e - st < 4)
            st--;
        uint32_t cp;
        size_t l = utf8_dec(u + st, e - st, &cp);
        if (l != e - st || !py_space(cp))
            break;
        e = st;
    }
    *s += a;
    *n = e - a;
}

/* ============================================================================ request options */

const char *const plasm_effort_names[4] = {"off", "low", "high", "xhigh"};
const char *const plasm_template_kwargs[] = {"enable_thinking", "reasoning_effort", "preserve_thinking", NULL};

/* length up to the first NUL (for %.*s of a string that may hold NUL bytes) */
static size_t zlen(const char *s, size_t n) {
    const char *z = memchr(s, 0, n);
    return z ? (size_t)(z - s) : n;
}

static int fail400(char *err, size_t errn, const char *msg) {
    if (err && errn)
        snprintf(err, errn, "%s", msg);
    return 400;
}

/* function object of a tool entry ({"type": "function", "function": {...}} or a bare function) */
static const PlasmJson *tool_function(const PlasmJson *tool) {
    const PlasmJson *f = plasm_json_get(tool, "function");
    if (f && f->type == PLASM_JSON_OBJECT)
        return f;
    if (plasm_json_get(tool, "name") && !plasm_json_get(tool, "type"))
        return tool;
    return NULL;
}

static int effort_from_str(const PlasmJson *v) {
    if (!v || v->type != PLASM_JSON_STRING)
        return -1;
    if (plasm_json_is_str(v, "none"))
        return PLASM_EFFORT_OFF;
    for (int i = 0; i < 4; i++)
        if (plasm_json_is_str(v, plasm_effort_names[i]))
            return i;
    return -1;
}

static int is_nullish(const PlasmJson *v) { return !v || v->type == PLASM_JSON_NULL; }

static int json_equal_scalar(const PlasmJson *a, const PlasmJson *b) {
    if (a->type != b->type)
        return 0;
    if (a->type == PLASM_JSON_STRING || a->type == PLASM_JSON_NUMBER)
        return a->len == b->len && memcmp(a->str, b->str, a->len) == 0;
    return a->type != PLASM_JSON_ARRAY && a->type != PLASM_JSON_OBJECT;
}

/* top-level field or chat_template_kwargs field; 400 when both are present and differ */
static int pick_field(const PlasmJson *body, const char *key, const PlasmJson **out, char *err, size_t errn) {
    const PlasmJson *a = plasm_json_get(body, key);
    const PlasmJson *kw = plasm_json_get(body, "chat_template_kwargs");
    const PlasmJson *b = kw ? plasm_json_get(kw, key) : NULL;
    if (is_nullish(a))
        a = NULL;
    if (is_nullish(b))
        b = NULL;
    if (a && b && !json_equal_scalar(a, b)) {
        if (err && errn)
            snprintf(err, errn, "%s and chat_template_kwargs.%s disagree", key, key);
        return 400;
    }
    *out = a ? a : b;
    return 0;
}

int plasm_chat_resolve_options(const PlasmJson *body, PlasmChatOptions *o, int check_effort, char *err,
                               size_t errn) {
    PlasmChatOptions r = {PLASM_EFFORT_OFF, 0, 1, 1};
    if (!body || body->type != PLASM_JSON_OBJECT)
        return fail400(err, errn, "body must be a JSON object");
    const PlasmJson *kw = plasm_json_get(body, "chat_template_kwargs");
    if (!is_nullish(kw) && kw->type != PLASM_JSON_OBJECT)
        return fail400(err, errn, "chat_template_kwargs must be an object");
    /* chat_template_kwargs reach the template (and, in the proxy, apply_chat_template): only the model options */
    for (size_t i = 0; kw && kw->type == PLASM_JSON_OBJECT && i < kw->n; i++) {
        int ok = 0;
        for (size_t k = 0; plasm_template_kwargs[k]; k++)
            if (kw->key_lens[i] == strlen(plasm_template_kwargs[k]) &&
                !memcmp(kw->keys[i], plasm_template_kwargs[k], kw->key_lens[i]))
                ok = 1;
        if (!ok) {
            if (err && errn)
                snprintf(err, errn,
                         "chat_template_kwargs.%.*s is not supported; allowed keys: enable_thinking, "
                         "reasoning_effort, preserve_thinking",
                         (int)plasm_utf8_prefix(kw->keys[i], zlen(kw->keys[i], kw->key_lens[i]), 64),
                         kw->keys[i]);
            return 400;
        }
    }

    /* tools */
    size_t ntools = 0;
    const PlasmJson *tools = plasm_json_get(body, "tools");
    if (!is_nullish(tools)) {
        if (tools->type != PLASM_JSON_ARRAY)
            return fail400(err, errn, "tools must be an array");
        for (size_t i = 0; i < tools->n; i++) {
            const PlasmJson *t = tools->items[i];
            if (t->type != PLASM_JSON_OBJECT)
                return fail400(err, errn, "each tool must be an object");
            const PlasmJson *ty = plasm_json_get(t, "type");
            if (!is_nullish(ty) && !plasm_json_is_str(ty, "function"))
                return fail400(err, errn, "only tools of type \"function\" are supported");
            const PlasmJson *f = tool_function(t);
            if (!f)
                return fail400(err, errn, "each tool needs a \"function\" object");
            const PlasmJson *nm = plasm_json_get(f, "name");
            if (!nm || nm->type != PLASM_JSON_STRING || nm->len == 0)
                return fail400(err, errn, "each tool function needs a non-empty \"name\"");
            if (!plasm_tool_name_valid(nm->str, nm->len))
                return fail400(err, errn, "tool function names must not contain control characters, '<' or '>'");
            const PlasmJson *pa = plasm_json_get(f, "parameters");
            if (!is_nullish(pa) && pa->type != PLASM_JSON_OBJECT)
                return fail400(err, errn, "tool function \"parameters\" must be a JSON Schema object");
            const PlasmJson *st = plasm_json_get(f, "strict");
            const PlasmJson *st2 = plasm_json_get(t, "strict");
            if ((st && st->type == PLASM_JSON_TRUE) || (st2 && st2->type == PLASM_JSON_TRUE))
                return fail400(err, errn,
                               "strict: true tool schemas need constrained decoding, which this server does "
                               "not support yet; omit strict or set it to false");
        }
        ntools = tools->n;
    }

    /* tool_choice */
    int choice_none = 0;
    const PlasmJson *tc = plasm_json_get(body, "tool_choice");
    if (!is_nullish(tc)) {
        if (tc->type == PLASM_JSON_STRING) {
            if (plasm_json_is_str(tc, "none"))
                choice_none = 1;
            else if (plasm_json_is_str(tc, "required"))
                return fail400(err, errn,
                               "tool_choice \"required\" needs constrained decoding, which this server does not "
                               "support yet; use \"auto\" or \"none\"");
            else if (!plasm_json_is_str(tc, "auto"))
                return fail400(err, errn, "tool_choice must be \"auto\" or \"none\"");
        } else if (tc->type == PLASM_JSON_OBJECT) {
            return fail400(err, errn,
                           "a named tool_choice needs constrained decoding, which this server does not support "
                           "yet; use \"auto\" or \"none\"");
        } else {
            return fail400(err, errn, "tool_choice must be \"auto\" or \"none\"");
        }
    }
    const PlasmJson *ptc = plasm_json_get(body, "parallel_tool_calls");
    if (!is_nullish(ptc)) {
        if (ptc->type != PLASM_JSON_TRUE && ptc->type != PLASM_JSON_FALSE)
            return fail400(err, errn, "parallel_tool_calls must be a boolean");
        r.parallel_tool_calls = ptc->type == PLASM_JSON_TRUE;
    }
    r.tools_active = ntools > 0 && !choice_none;

    /* reasoning effort */
    const PlasmJson *re = NULL, *et = NULL;
    int rc = pick_field(body, "reasoning_effort", &re, err, errn);
    if (rc)
        return rc;
    rc = pick_field(body, "enable_thinking", &et, err, errn);
    if (rc)
        return rc;
    if (et && et->type != PLASM_JSON_TRUE && et->type != PLASM_JSON_FALSE)
        return fail400(err, errn, "enable_thinking must be a boolean");
    int eff = -1; /* -1: not given */
    if (re) {
        if (check_effort) {
            eff = effort_from_str(re);
            if (eff < 0)
                return fail400(err, errn, "reasoning_effort must be one of \"off\", \"low\", \"high\", \"xhigh\"");
        } else if (re->type == PLASM_JSON_STRING) {
            eff = (plasm_json_is_str(re, "off") || plasm_json_is_str(re, "none")) ? PLASM_EFFORT_OFF
                                                                                   : PLASM_EFFORT_HIGH;
        } else {
            return fail400(err, errn, "reasoning_effort must be a string");
        }
    }
    if (et && et->type == PLASM_JSON_FALSE) {
        if (eff > PLASM_EFFORT_OFF)
            return fail400(err, errn, "enable_thinking is false but reasoning_effort asks for reasoning");
        eff = PLASM_EFFORT_OFF;
    } else if (et && et->type == PLASM_JSON_TRUE) {
        if (eff == PLASM_EFFORT_OFF)
            return fail400(err, errn, "enable_thinking is true but reasoning_effort is \"off\"");
        if (eff < 0)
            eff = PLASM_EFFORT_HIGH;
    }
    r.effort = eff < 0 ? PLASM_EFFORT_OFF : eff;
    const PlasmJson *pt = NULL;
    rc = pick_field(body, "preserve_thinking", &pt, err, errn);
    if (rc)
        return rc;
    if (pt && pt->type != PLASM_JSON_TRUE && pt->type != PLASM_JSON_FALSE)
        return fail400(err, errn, "preserve_thinking must be a boolean");
    r.preserve_thinking = !pt || pt->type == PLASM_JSON_TRUE;
    if (o)
        *o = r;
    return 0;
}

int plasm_tool_validate_request(const char *json, size_t n, int check_effort, char *err, size_t errn) {
    PlasmJsonDoc *d = plasm_json_parse(json, n, err, errn);
    if (!d)
        return 400;
    int rc = plasm_chat_resolve_options(plasm_json_root(d), NULL, check_effort, err, errn);
    plasm_json_free(d);
    return rc;
}

int plasm_tool_request_options(const char *json, size_t n, int *effort, int *preserve_thinking, char *err,
                               size_t errn) {
    PlasmJsonDoc *d = plasm_json_parse(json, n, err, errn);
    if (!d)
        return 400;
    PlasmChatOptions o;
    int rc = plasm_chat_resolve_options(plasm_json_root(d), &o, 1, err, errn);
    plasm_json_free(d);
    if (!rc) {
        if (effort)
            *effort = o.effort;
        if (preserve_thinking)
            *preserve_thinking = o.preserve_thinking;
    }
    return rc;
}

/* ============================================================================ chat template */

const char *const plasm_ctl_text[PLASM_CTL_N] = {"<|im_start|>", "<|im_end|>",  "<think>",
                                                 "</think>",     "<tool_call>", "</tool_call>"};

void plasm_prompt_free(PlasmPrompt *p) {
    plasm_buf_free(&p->text);
    free(p->segs);
    p->segs = NULL;
    p->nsegs = p->cap = 0;
}

static void seg_add(PlasmPrompt *p, PlasmSegKind k, int ctl, const char *s, size_t n) {
    if (k != PLASM_SEG_CONTROL && n == 0)
        return;
    if (k == PLASM_SEG_CONTROL) {
        s = plasm_ctl_text[ctl];
        n = strlen(s);
    }
    size_t off = p->text.n;
    plasm_buf_put(&p->text, s, n);
    if (k != PLASM_SEG_CONTROL && p->nsegs && p->segs[p->nsegs - 1].kind == k &&
        p->segs[p->nsegs - 1].off + p->segs[p->nsegs - 1].len == off) {
        p->segs[p->nsegs - 1].len += n;
        return;
    }
    if (p->nsegs == p->cap) {
        p->cap = p->cap ? p->cap * 2 : 64;
        PlasmSeg *ns = realloc(p->segs, p->cap * sizeof(*ns));
        if (!ns)
            oom();
        p->segs = ns;
    }
    p->segs[p->nsegs++] = (PlasmSeg){k, ctl, off, n};
}

static void ctl(PlasmPrompt *p, int c) { seg_add(p, PLASM_SEG_CONTROL, c, NULL, 0); }
static void tpl(PlasmPrompt *p, const char *s) { seg_add(p, PLASM_SEG_TEMPLATE, 0, s, strlen(s)); }
static void dat(PlasmPrompt *p, const char *s, size_t n) { seg_add(p, PLASM_SEG_DATA, 0, s, n); }

static int is_sp(unsigned char c) { return c == ' ' || c == '\t' || c == '\n' || c == '\r' || c == '\f' || c == '\v'; }

static void strip(const char **s, size_t *n) {
    while (*n && is_sp((unsigned char)(*s)[0])) {
        (*s)++;
        (*n)--;
    }
    while (*n && is_sp((unsigned char)(*s)[*n - 1]))
        (*n)--;
}

/* message content -> text (string, null, or text parts); 400 on other parts. Other JSON values are written
 * as Python's json.dumps writes them (", ", ": ", ASCII escapes), as PR #104's renderer does. */
static int content_text(const PlasmJson *c, PlasmBuf *out, char *err, size_t errn) {
    out->n = 0;
    plasm_buf_reserve(out, 0);
    out->p[0] = 0;
    if (is_nullish(c))
        return 0;
    if (c->type == PLASM_JSON_STRING) {
        plasm_buf_put(out, c->str, c->len);
        return 0;
    }
    if (c->type == PLASM_JSON_ARRAY) {
        for (size_t i = 0; i < c->n; i++) {
            const PlasmJson *it = c->items[i];
            if (it->type == PLASM_JSON_STRING) {
                plasm_buf_put(out, it->str, it->len);
            } else if (it->type == PLASM_JSON_OBJECT && plasm_json_is_str(plasm_json_get(it, "type"), "text")) {
                const PlasmJson *t = plasm_json_get(it, "text");
                if (t && t->type == PLASM_JSON_STRING)
                    plasm_buf_put(out, t->str, t->len);
                else if (!is_nullish(t))
                    return fail400(err, errn, "text content parts need a string \"text\"");
            } else {
                return fail400(err, errn, "only text content parts are supported");
            }
        }
        return 0;
    }
    json_write(out, c, 1, 1);
    return 0;
}

static const char TOOLS_HEAD[] =
    "\n\n# Tools\n\nYou may call one or more functions to assist with the user query.\n\n"
    "You are provided with function signatures within <tools></tools> XML tags:\n<tools>\n";
static const char TOOLS_TAIL[] =
    "</tools>\n\nIf you choose to call a function, use exactly this format:\n"
    "<tool_call>\n<function={function-name}>\n<parameter={parameter-name}>\n{parameter-value}\n"
    "</parameter>\n</function>\n</tool_call>";

/* as the Qwen4 template: a {"type": "function", "function": ...} spec as given; a spec with "function" but no
   (or a null) "type" as {"type": "function", "function": <its function>} (other keys dropped); a bare
   function object wrapped */
static void render_tool_def(PlasmPrompt *p, const PlasmJson *t, PlasmBuf *tmp) {
    tmp->n = 0;
    const PlasmJson *f = plasm_json_get(t, "function");
    if (f && plasm_json_is_str(plasm_json_get(t, "type"), "function")) {
        plasm_json_write(tmp, t, 1);
    } else if (f) {
        plasm_buf_puts(tmp, "{\"type\": \"function\", \"function\": ");
        plasm_json_write(tmp, f, 1);
        plasm_buf_putc(tmp, '}');
    } else { /* a bare function object: wrap it */
        plasm_buf_puts(tmp, "{\"type\": \"function\", \"function\": ");
        plasm_json_write(tmp, t, 1);
        plasm_buf_putc(tmp, '}');
    }
    dat(p, tmp->p, tmp->n);
    tpl(p, "\n");
}

/* keep_reasoning = 0: preserve_thinking is false and the turn is before the last user turn */
static int render_assistant(PlasmPrompt *p, const PlasmJson *m, int keep_reasoning, size_t *budget, PlasmBuf *tmp,
                            char *err, size_t errn) {
    ctl(p, PLASM_CTL_IM_START);
    tpl(p, "assistant\n");
    ctl(p, PLASM_CTL_THINK);
    /* m.get("reasoning_content", m.get("reasoning")): an explicit null reasoning_content is no reasoning */
    const PlasmJson *r = plasm_json_get(m, "reasoning_content");
    if (!r)
        r = plasm_json_get(m, "reasoning");
    int rc = content_text(r, tmp, err, errn);
    if (rc)
        return rc;
    const char *s = tmp->p;
    size_t n = tmp->n;
    py_strip(&s, &n);
    if (keep_reasoning)
        dat(p, s, n);
    ctl(p, PLASM_CTL_THINK_END);
    rc = content_text(plasm_json_get(m, "content"), tmp, err, errn);
    if (rc)
        return rc;
    s = tmp->p;
    n = tmp->n;
    py_strip(&s, &n);
    dat(p, s, n);
    const PlasmJson *tcs = plasm_json_get(m, "tool_calls");
    if (!is_nullish(tcs)) {
        if (tcs->type != PLASM_JSON_ARRAY)
            return fail400(err, errn, "assistant tool_calls must be an array");
        for (size_t i = 0; i < tcs->n; i++) {
            const PlasmJson *tc = tcs->items[i];
            const PlasmJson *f = tc->type == PLASM_JSON_OBJECT ? plasm_json_get(tc, "function") : NULL;
            if (!f || f->type != PLASM_JSON_OBJECT)
                return fail400(err, errn, "each assistant tool call needs a \"function\" object");
            const PlasmJson *nm = plasm_json_get(f, "name");
            if (!nm || nm->type != PLASM_JSON_STRING || !nm->len)
                return fail400(err, errn, "each assistant tool call needs a function name");
            if (!plasm_tool_name_valid(nm->str, nm->len))
                return fail400(err, errn, "tool function names must not contain control characters, '<' or '>'");
            const PlasmJson *a = plasm_json_get(f, "arguments");
            PlasmJsonDoc *ad = NULL;
            if (a && a->type == PLASM_JSON_STRING) {
                const char *as = a->str;
                size_t al = a->len;
                strip(&as, &al);
                if (al) {
                    /* one budget for every embedded document: string-encoded arguments must not get around the
                       request's JSON value cap (*budget values left; SIZE_MAX = no cap) */
                    int too_many = 0;
                    if (*budget == 0) {
                        too_many = 1;
                    } else {
                        ad = plasm_json_parse_max(as, al, *budget == SIZE_MAX ? 0 : *budget, &too_many, NULL, 0);
                        if (ad && *budget != SIZE_MAX)
                            *budget -= ad->values;
                    }
                    if (too_many) {
                        if (err && errn)
                            snprintf(err, errn, "the request has too many JSON values (tool call arguments included)");
                        return 413;
                    }
                    a = ad ? plasm_json_root(ad) : NULL;
                    if (!a || a->type != PLASM_JSON_OBJECT) {
                        plasm_json_free(ad);
                        return fail400(err, errn, "tool call arguments must be a JSON object");
                    }
                } else {
                    a = NULL;
                }
            } else if (!is_nullish(a) && a->type != PLASM_JSON_OBJECT) {
                return fail400(err, errn, "tool call arguments must be a JSON object");
            }
            ctl(p, PLASM_CTL_TOOL_CALL);
            tpl(p, "\n<function=");
            dat(p, nm->str, nm->len);
            tpl(p, ">\n");
            if (a && a->type == PLASM_JSON_OBJECT) {
                for (size_t k = 0; k < a->n; k++) {
                    tpl(p, "<parameter=");
                    dat(p, a->keys[k], a->key_lens[k]);
                    tpl(p, ">\n");
                    const PlasmJson *v = a->items[k];
                    if (v->type == PLASM_JSON_STRING) {
                        dat(p, v->str, v->len);
                    } else {
                        tmp->n = 0;
                        plasm_json_write(tmp, v, 1);
                        dat(p, tmp->p, tmp->n);
                    }
                    tpl(p, "\n</parameter>\n");
                }
            }
            plasm_json_free(ad);
            tpl(p, "</function>\n");
            ctl(p, PLASM_CTL_TOOL_CALL_END);
        }
    }
    ctl(p, PLASM_CTL_IM_END);
    tpl(p, "\n");
    return 0;
}

static int render_simple(PlasmPrompt *p, const char *role, const PlasmJson *m, int tool, PlasmBuf *tmp, char *err,
                         size_t errn) {
    int rc = content_text(plasm_json_get(m, "content"), tmp, err, errn);
    if (rc)
        return rc;
    ctl(p, PLASM_CTL_IM_START);
    tpl(p, role);
    tpl(p, "\n");
    dat(p, tmp->p, tmp->n);
    if (tool)
        tpl(p, "\n");
    ctl(p, PLASM_CTL_IM_END);
    tpl(p, "\n");
    return 0;
}

/* the role string (exact, length-aware: "user\u0000x" is not "user") */
static int role_is(const PlasmJson *m, const char *role) { return plasm_json_is_str(plasm_json_get(m, "role"), role); }

typedef struct {
    const char *s;
    size_t n, idx;
} IdPos;

static int cmp_idpos(const void *a, const void *b) {
    const IdPos *x = a, *y = b;
    size_t m = x->n < y->n ? x->n : y->n;
    int c = m ? memcmp(x->s, y->s, m) : 0;
    if (c)
        return c;
    if (x->n != y->n)
        return x->n < y->n ? -1 : 1;
    return x->idx < y->idx ? -1 : x->idx > y->idx;
}

/* a run entry: pos = position of its tool call in a.tool_calls, idx = message index (pos values are distinct) */
typedef struct {
    size_t pos, idx;
} RunPos;

static int cmp_runpos(const void *a, const void *b) {
    const RunPos *x = a, *y = b;
    return x->pos < y->pos ? -1 : x->pos > y->pos;
}

/* order[] for a run of tool messages msgs[i..j) after assistant a: by tool_call_id position in a.tool_calls,
 * only when every message names a distinct id of that assistant turn. O(n log n): an id -> position table. */
static void tool_run_order(const PlasmJson *msgs, size_t i, size_t j, const PlasmJson *a, size_t *order) {
    for (size_t k = i; k < j; k++)
        order[k - i] = k;
    const PlasmJson *tcs = a ? plasm_json_get(a, "tool_calls") : NULL;
    if (!tcs || tcs->type != PLASM_JSON_ARRAY || j - i < 2 || !tcs->n)
        return;
    size_t n = j - i, nt = 0;
    IdPos *tab = malloc(tcs->n * sizeof(IdPos));
    RunPos *run = malloc(n * sizeof(RunPos));
    unsigned char *used = calloc(tcs->n, 1);
    if (!tab || !run || !used)
        oom();
    for (size_t t = 0; t < tcs->n; t++) {
        const PlasmJson *tid = plasm_json_get(tcs->items[t], "id");
        if (tid && tid->type == PLASM_JSON_STRING)
            tab[nt++] = (IdPos){tid->str, tid->len, t};
    }
    qsort(tab, nt, sizeof(IdPos), cmp_idpos);
    for (size_t k = 0; k < n; k++) {
        const PlasmJson *id = plasm_json_get(msgs->items[i + k], "tool_call_id");
        if (!id || id->type != PLASM_JSON_STRING)
            goto keep;
        /* lower bound: the first tool call with this id */
        IdPos key = {id->str, id->len, 0};
        size_t lo = 0, hi = nt;
        while (lo < hi) {
            size_t mid = lo + (hi - lo) / 2;
            if (cmp_idpos(&tab[mid], &key) < 0)
                lo = mid + 1;
            else
                hi = mid;
        }
        if (lo == nt || tab[lo].n != id->len || (id->len && memcmp(tab[lo].s, id->str, id->len)))
            goto keep;
        size_t found = tab[lo].idx;
        if (used[found])
            goto keep;
        used[found] = 1;
        run[k] = (RunPos){found, i + k};
    }
    qsort(run, n, sizeof(RunPos), cmp_runpos);
    for (size_t k = 0; k < n; k++)
        order[k] = run[k].idx;
keep:
    free(tab);
    free(run);
    free(used);
}

int plasm_render_qwen4_chat(const PlasmJson *body, PlasmPrompt *out, PlasmChatOptions *opts, char *err,
                            size_t errn) {
    return plasm_render_qwen4_chat_max(body, out, opts, SIZE_MAX, err, errn);
}

int plasm_render_qwen4_chat_max(const PlasmJson *body, PlasmPrompt *out, PlasmChatOptions *opts, size_t json_budget,
                                char *err, size_t errn) {
    PlasmChatOptions o;
    int rc = plasm_chat_resolve_options(body, &o, 1, err, errn);
    if (rc)
        return rc;
    const PlasmJson *msgs = plasm_json_get(body, "messages");
    if (!msgs || msgs->type != PLASM_JSON_ARRAY || msgs->n == 0)
        return fail400(err, errn, "messages must be a non-empty list");
    size_t last_user = (size_t)-1;
    for (size_t i = 0; i < msgs->n; i++) {
        const PlasmJson *m = msgs->items[i];
        if (m->type != PLASM_JSON_OBJECT)
            return fail400(err, errn, "each message must be an object");
        const PlasmJson *role = plasm_json_get(m, "role");
        if (!role || role->type != PLASM_JSON_STRING)
            return fail400(err, errn, "each message needs a string role");
        if (!role_is(m, "system") && !role_is(m, "developer") && !role_is(m, "user") && !role_is(m, "assistant") &&
            !role_is(m, "tool")) {
            if (err && errn) {
                size_t l = plasm_utf8_prefix(role->str, zlen(role->str, role->len), 64);
                snprintf(err, errn, "unsupported role '%.*s'", (int)l, role->str);
            }
            return 400;
        }
        if (role_is(m, "user"))
            last_user = i;
    }
    PlasmBuf tmp = {0};
    plasm_buf_reserve(&tmp, 256);
    PlasmPrompt p = {0};

    ctl(&p, PLASM_CTL_IM_START);
    tpl(&p, "system\nReasoning effort is set to ");
    tpl(&p, plasm_effort_names[o.effort]);
    tpl(&p, ".");
    if (o.tools_active) {
        const PlasmJson *tools = plasm_json_get(body, "tools");
        tpl(&p, TOOLS_HEAD);
        for (size_t i = 0; i < tools->n; i++)
            render_tool_def(&p, tools->items[i], &tmp);
        tpl(&p, TOOLS_TAIL);
    }
    ctl(&p, PLASM_CTL_IM_END);
    tpl(&p, "\n");

    size_t *order = malloc(msgs->n * sizeof(size_t));
    if (!order)
        oom();
    for (size_t i = 0; i < msgs->n && !rc;) {
        const PlasmJson *m = msgs->items[i];
        if (role_is(m, "tool")) {
            size_t j = i;
            while (j < msgs->n && role_is(msgs->items[j], "tool"))
                j++;
            const PlasmJson *prev = i > 0 && role_is(msgs->items[i - 1], "assistant") ? msgs->items[i - 1] : NULL;
            tool_run_order(msgs, i, j, prev, order);
            for (size_t k = i; k < j && !rc; k++)
                rc = render_simple(&p, "tool", msgs->items[order[k - i]], 1, &tmp, err, errn);
            i = j;
            continue;
        }
        if (role_is(m, "system") || role_is(m, "developer"))
            rc = render_simple(&p, "system", m, 0, &tmp, err, errn);
        else if (role_is(m, "user"))
            rc = render_simple(&p, "user", m, 0, &tmp, err, errn);
        else
            rc = render_assistant(&p, m, o.preserve_thinking || last_user == (size_t)-1 || i > last_user,
                                  &json_budget, &tmp, err, errn);
        i++;
    }
    free(order);
    plasm_buf_free(&tmp);
    if (rc) {
        plasm_prompt_free(&p);
        return rc;
    }
    ctl(&p, PLASM_CTL_IM_START);
    tpl(&p, "assistant\n");
    ctl(&p, PLASM_CTL_THINK);
    if (o.effort == PLASM_EFFORT_OFF)
        ctl(&p, PLASM_CTL_THINK_END);
    *out = p;
    if (opts)
        *opts = o;
    return 0;
}

char *plasm_render_qwen4_chat_flat(const char *json, size_t n, int *status, char *err, size_t errn) {
    PlasmJsonDoc *d = plasm_json_parse(json, n, err, errn);
    if (!d) {
        if (status)
            *status = 400;
        return NULL;
    }
    PlasmPrompt p = {0};
    int rc = plasm_render_qwen4_chat(plasm_json_root(d), &p, NULL, err, errn);
    plasm_json_free(d);
    if (status)
        *status = rc;
    if (rc)
        return NULL;
    char *s = p.text.p; /* NUL-terminated by plasm_buf_put */
    p.text.p = NULL;
    plasm_prompt_free(&p);
    return s;
}

void plasm_tool_free(void *p) { free(p); }

/* ============================================================================ streaming parser */

void plasm_tool_token_ids_qwen4(PlasmToolTokenIds *ids) {
    ids->think = 248068;
    ids->think_end = 248069;
    ids->tool_call = 248058;
    ids->tool_call_end = 248059;
}

typedef struct {
    PlasmBuf out, taken;
    unsigned char u8[4];
    int nu8, need;
    unsigned char lo, hi; /* allowed range of the next continuation byte */
    int at_start;         /* drop leading newlines */
    PlasmBuf ws;          /* trailing whitespace held back: dropped when a tag ends the section */
} Section;

typedef struct {
    char *id, *name, *args;
} ToolCall;

enum { ST_CONTENT = 0, ST_REASONING = 1, ST_TOOL = 2 };

struct PlasmToolParser {
    PlasmToolParserConfig cfg;
    PlasmJsonDoc *tools;
    int state;
    Section sec[2];
    PlasmBuf body;
    ToolCall *calls;
    size_t ncalls, cap;
    uint64_t rng;
    int finished, truncated;
    const char *finish;
};

static void sec_char(Section *s, const char *c, size_t n) {
    if (s->at_start && n == 1 && (c[0] == '\n' || c[0] == '\r'))
        return;
    s->at_start = 0;
    if (n == 1 && (c[0] == ' ' || c[0] == '\t' || c[0] == '\n' || c[0] == '\r')) {
        plasm_buf_put(&s->ws, c, 1);
        return;
    }
    if (s->ws.n) {
        plasm_buf_put(&s->out, s->ws.p, s->ws.n);
        s->ws.n = 0;
    }
    plasm_buf_put(&s->out, c, n);
}

static void sec_bad(Section *s) { sec_char(s, "\xEF\xBF\xBD", 3); }

/* Incremental UTF-8: invalid sequences become U+FFFD (one per maximal invalid subpart, as Python's
 * "replace" decoder does); an incomplete tail waits for the next token. */
static void sec_bytes(Section *s, const unsigned char *b, size_t n) {
    for (size_t i = 0; i < n; i++) {
        unsigned char c = b[i];
        if (s->nu8) {
            if (c >= s->lo && c <= s->hi) {
                s->u8[s->nu8++] = c;
                s->lo = 0x80;
                s->hi = 0xBF;
                if (s->nu8 == s->need) {
                    sec_char(s, (const char *)s->u8, (size_t)s->nu8);
                    s->nu8 = 0;
                }
                continue;
            }
            s->nu8 = 0;
            sec_bad(s);
            /* reprocess c as a fresh byte */
        }
        if (c < 0x80) {
            char ch = (char)c;
            sec_char(s, &ch, 1);
        } else if (c >= 0xC2 && c <= 0xF4) {
            s->u8[0] = c;
            s->nu8 = 1;
            s->need = c <= 0xDF ? 2 : c <= 0xEF ? 3 : 4;
            s->lo = c == 0xE0 ? 0xA0 : c == 0xF0 ? 0x90 : 0x80;
            s->hi = c == 0xED ? 0x9F : c == 0xF4 ? 0x8F : 0xBF;
        } else {
            sec_bad(s);
        }
    }
}

static void sec_end(Section *s, int by_tag) {
    if (s->nu8) {
        s->nu8 = 0;
        sec_bad(s);
    }
    if (!by_tag && s->ws.n)
        plasm_buf_put(&s->out, s->ws.p, s->ws.n);
    s->ws.n = 0;
    s->at_start = 1;
}

static const char *sec_take(Section *s, size_t *len) {
    PlasmBuf t = s->taken;
    s->taken = s->out;
    s->out = t;
    s->out.n = 0;
    if (s->out.p)
        s->out.p[0] = 0;
    if (len)
        *len = s->taken.n;
    return s->taken.p ? s->taken.p : "";
}

PlasmToolParser *plasm_tool_parser_new(const PlasmToolParserConfig *cfg, const char *tools_json, size_t tools_len) {
    PlasmToolParser *p = calloc(1, sizeof(*p));
    if (!p)
        oom();
    p->cfg = *cfg;
    if (tools_json && tools_len)
        p->tools = plasm_json_parse(tools_json, tools_len, NULL, 0);
    p->state = cfg->start_in_reasoning ? ST_REASONING : ST_CONTENT;
    p->sec[0].at_start = p->sec[1].at_start = 1;
    p->rng = cfg->id_seed ? cfg->id_seed : 0x9E3779B97F4A7C15ULL;
    return p;
}

void plasm_tool_parser_free(PlasmToolParser *p) {
    if (!p)
        return;
    for (int k = 0; k < 2; k++) {
        plasm_buf_free(&p->sec[k].out);
        plasm_buf_free(&p->sec[k].taken);
        plasm_buf_free(&p->sec[k].ws);
    }
    plasm_buf_free(&p->body);
    for (size_t i = 0; i < p->ncalls; i++) {
        free(p->calls[i].id);
        free(p->calls[i].name);
        free(p->calls[i].args);
    }
    free(p->calls);
    plasm_json_free(p->tools);
    free(p);
}

static uint64_t rng_next(uint64_t *s) {
    uint64_t x = *s;
    x ^= x >> 12;
    x ^= x << 25;
    x ^= x >> 27;
    *s = x;
    return x * 0x2545F4914F6CDD1DULL;
}

static char *dupn(const char *s, size_t n) {
    char *r = malloc(n + 1);
    if (!r)
        oom();
    memcpy(r, s, n);
    r[n] = 0;
    return r;
}

static void add_call(PlasmToolParser *p, const char *name, size_t nl, const char *args, size_t al) {
    if (p->cfg.max_calls > 0 && p->ncalls >= (size_t)p->cfg.max_calls)
        return;
    if (p->ncalls == p->cap) {
        p->cap = p->cap ? p->cap * 2 : 4;
        ToolCall *nc = realloc(p->calls, p->cap * sizeof(*nc));
        if (!nc)
            oom();
        p->calls = nc;
    }
    static const char al62[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789";
    char id[5 + 24 + 1] = "call_";
    for (int k = 0; k < 24; k++)
        id[5 + k] = al62[rng_next(&p->rng) % 62];
    id[29] = 0;
    ToolCall *c = &p->calls[p->ncalls++];
    c->id = dupn(id, 29);
    c->name = dupn(name, nl);
    c->args = dupn(args, al);
}

/* ---- tool body parsing */

static const char *memfind(const char *h, size_t hn, const char *needle) {
    size_t nn = strlen(needle);
    if (nn > hn)
        return NULL;
    for (size_t i = 0; i + nn <= hn; i++)
        if (h[i] == needle[0] && memcmp(h + i, needle, nn) == 0)
            return h + i;
    return NULL;
}

/* JSON Schema types declared for parameter `key` of function `name` (bit set). */
enum { TY_STRING = 1, TY_INTEGER = 2, TY_NUMBER = 4, TY_BOOLEAN = 8, TY_OBJECT = 16, TY_ARRAY = 32, TY_NULL = 64 };

static int type_bit(const PlasmJson *t) {
    static const char *names[] = {"string", "integer", "number", "boolean", "object", "array", "null"};
    for (int k = 0; k < 7; k++)
        if (plasm_json_is_str(t, names[k]))
            return 1 << k;
    return 0;
}

static int schema_types(const PlasmJson *s, int depth) {
    if (!s || s->type != PLASM_JSON_OBJECT || depth > 4)
        return 0;
    int m = 0;
    const PlasmJson *t = plasm_json_get(s, "type");
    if (t && t->type == PLASM_JSON_STRING)
        m |= type_bit(t);
    else if (t && t->type == PLASM_JSON_ARRAY)
        for (size_t i = 0; i < t->n; i++)
            m |= type_bit(t->items[i]);
    static const char *alts[] = {"anyOf", "oneOf", "allOf"};
    for (int k = 0; k < 3; k++) {
        const PlasmJson *a = plasm_json_get(s, alts[k]);
        if (a && a->type == PLASM_JSON_ARRAY)
            for (size_t i = 0; i < a->n; i++)
                m |= schema_types(a->items[i], depth + 1);
    }
    if (!m) {
        const PlasmJson *e = plasm_json_get(s, "enum");
        if (e && e->type == PLASM_JSON_ARRAY)
            for (size_t i = 0; i < e->n; i++) {
                const PlasmJson *v = e->items[i];
                m |= v->type == PLASM_JSON_STRING   ? TY_STRING
                     : v->type == PLASM_JSON_NUMBER ? TY_NUMBER
                     : v->type == PLASM_JSON_NULL   ? TY_NULL
                     : v->type == PLASM_JSON_OBJECT ? TY_OBJECT
                     : v->type == PLASM_JSON_ARRAY  ? TY_ARRAY
                                                    : TY_BOOLEAN;
            }
    }
    return m;
}

static int param_types(const PlasmToolParser *p, const char *fn, size_t fnl, const char *key, size_t kl) {
    const PlasmJson *tools = plasm_json_root(p->tools);
    if (!tools || tools->type != PLASM_JSON_ARRAY)
        return 0;
    for (size_t i = 0; i < tools->n; i++) {
        const PlasmJson *f = tool_function(tools->items[i]);
        const PlasmJson *nm = f ? plasm_json_get(f, "name") : NULL;
        if (!nm || nm->type != PLASM_JSON_STRING || nm->len != fnl || memcmp(nm->str, fn, fnl))
            continue;
        const PlasmJson *props = plasm_json_get(plasm_json_get(f, "parameters"), "properties");
        if (!props || props->type != PLASM_JSON_OBJECT)
            return 0;
        for (size_t k = props->n; k-- > 0;)
            if (props->key_lens[k] == kl && !memcmp(props->keys[k], key, kl))
                return schema_types(props->items[k], 0);
        return 0;
    }
    return 0;
}

static int ci_eq(const char *s, size_t n, const char *w) {
    size_t wl = strlen(w);
    if (n != wl)
        return 0;
    for (size_t i = 0; i < n; i++) {
        char c = s[i];
        if (c >= 'A' && c <= 'Z')
            c = (char)(c + 32);
        if (c != w[i])
            return 0;
    }
    return 1;
}

/* Append the JSON value for one XML parameter value to out. */
static void convert_value(PlasmBuf *out, const char *v, size_t vn, int types) {
    const char *t = v;
    size_t tn = vn;
    strip(&t, &tn);
    if ((types & (TY_INTEGER | TY_NUMBER)) && tn && json_number_len((const unsigned char *)t, tn) == tn) {
        plasm_buf_put(out, t, tn); /* verbatim: no float64 round trip */
        return;
    }
    if ((types & TY_BOOLEAN) && (ci_eq(t, tn, "true") || ci_eq(t, tn, "false"))) {
        plasm_buf_puts(out, ci_eq(t, tn, "true") ? "true" : "false");
        return;
    }
    if ((types & TY_NULL) && (ci_eq(t, tn, "null") || ci_eq(t, tn, "none"))) {
        plasm_buf_puts(out, "null");
        return;
    }
    if (types & (TY_OBJECT | TY_ARRAY)) {
        PlasmJsonDoc *d = plasm_json_parse(t, tn, NULL, 0);
        const PlasmJson *r = plasm_json_root(d);
        if (r && (((types & TY_OBJECT) && r->type == PLASM_JSON_OBJECT) ||
                  ((types & TY_ARRAY) && r->type == PLASM_JSON_ARRAY))) {
            plasm_json_write(out, r, 0);
            plasm_json_free(d);
            return;
        }
        plasm_json_free(d);
    }
    if (types & TY_STRING) {
        plasm_buf_json_str(out, v, vn, 0);
        return;
    }
    /* no schema type matched: any JSON value, else the text */
    PlasmJsonDoc *d = tn ? plasm_json_parse(t, tn, NULL, 0) : NULL;
    if (d) {
        plasm_json_write(out, plasm_json_root(d), 0);
        plasm_json_free(d);
        return;
    }
    plasm_buf_json_str(out, v, vn, 0);
}

typedef struct {
    PlasmBuf key, val;
} Arg;

/* calls of one <tool_call> body, recorded only when the whole body is well formed */
typedef struct {
    PlasmBuf name, args;
} Pend;

typedef struct {
    Pend *v;
    size_t n, cap;
} Pends;

static Pend *pend_add(Pends *ps) {
    if (ps->n == ps->cap) {
        ps->cap = ps->cap ? ps->cap * 2 : 4;
        Pend *nv = realloc(ps->v, ps->cap * sizeof(Pend));
        if (!nv)
            oom();
        ps->v = nv;
    }
    Pend *e = &ps->v[ps->n++];
    memset(e, 0, sizeof(*e));
    return e;
}

static void pends_free(Pends *ps) {
    for (size_t i = 0; i < ps->n; i++) {
        plasm_buf_free(&ps->v[i].name);
        plasm_buf_free(&ps->v[i].args);
    }
    free(ps->v);
    ps->v = NULL;
    ps->n = ps->cap = 0;
}

static size_t skip_ws(const char *b, size_t n, size_t i) {
    while (i < n && is_sp((unsigned char)b[i]))
        i++;
    return i;
}

static int starts(const char *b, size_t n, size_t i, const char *w) {
    size_t l = strlen(w);
    return n - i >= l && !memcmp(b + i, w, l);
}

/* The Qwen4 XML grammar, nothing else: (ws <function=NAME> ws (<parameter=KEY>VALUE</parameter> ws)*
 * </function>)+ ws. Every tag must be closed; a value may not hold another <parameter= or <function=. */
static int parse_xml(PlasmToolParser *p, const char *b, size_t n, Pends *ps) {
    Arg *args = NULL;
    size_t nargs = 0, acap = 0;
    int ok = 1;
    size_t pos = skip_ws(b, n, 0);
    if (pos == n)
        ok = 0;
    while (ok && pos < n) {
        if (!starts(b, n, pos, "<function=")) {
            ok = 0;
            break;
        }
        const char *ns = b + pos + 10;
        const char *gt = memchr(ns, '>', (size_t)(b + n - ns));
        if (!gt) {
            ok = 0;
            break;
        }
        const char *nm = ns;
        size_t nml = (size_t)(gt - ns);
        strip(&nm, &nml);
        const char *bs = gt + 1;
        const char *fe = memfind(bs, (size_t)(b + n - bs), "</function>");
        if (!plasm_tool_name_valid(nm, nml) || !fe || memfind(bs, (size_t)(fe - bs), "<function=")) {
            ok = 0;
            break;
        }
        size_t used = 0;
        size_t q = skip_ws(b, (size_t)(fe - b), (size_t)(bs - b));
        while (ok && q < (size_t)(fe - b)) {
            size_t fl = (size_t)(fe - b);
            if (!starts(b, fl, q, "<parameter=")) {
                ok = 0;
                break;
            }
            const char *ks = b + q + 11;
            const char *kg = memchr(ks, '>', (size_t)(fe - ks));
            if (!kg) {
                ok = 0;
                break;
            }
            const char *key = ks;
            size_t kl = (size_t)(kg - ks);
            strip(&key, &kl);
            const char *vs = kg + 1;
            const char *pe = memfind(vs, (size_t)(fe - vs), "</parameter>");
            if (!kl || memchr(key, '<', kl) || memchr(key, '\n', kl) || !pe ||
                memfind(vs, (size_t)(pe - vs), "<parameter=")) {
                ok = 0;
                break;
            }
            size_t vl = (size_t)(pe - vs);
            if (vl && vs[0] == '\n') {
                vs++;
                vl--;
            }
            if (vl && vs[vl - 1] == '\n')
                vl--;
            size_t slot = used;
            for (size_t k = 0; k < used; k++)
                if (args[k].key.n == kl && !memcmp(args[k].key.p, key, kl))
                    slot = k;
            if (slot == used) {
                if (used == acap) {
                    size_t nc = acap ? acap * 2 : 8;
                    Arg *na = realloc(args, nc * sizeof(*na));
                    if (!na)
                        oom();
                    memset(na + acap, 0, (nc - acap) * sizeof(*na));
                    args = na;
                    acap = nc;
                }
                if (used == nargs)
                    nargs++;
                used++;
                args[slot].key.n = 0;
                plasm_buf_put(&args[slot].key, key, kl);
            }
            args[slot].val.n = 0;
            convert_value(&args[slot].val, vs, vl, param_types(p, nm, nml, key, kl));
            q = skip_ws(b, fl, (size_t)(pe + 12 - b));
        }
        if (!ok)
            break;
        Pend *e = pend_add(ps);
        plasm_buf_put(&e->name, nm, nml);
        plasm_buf_putc(&e->args, '{');
        for (size_t k = 0; k < used; k++) {
            if (k)
                plasm_buf_putc(&e->args, ',');
            plasm_buf_json_str(&e->args, args[k].key.p, args[k].key.n, 0);
            plasm_buf_putc(&e->args, ':');
            plasm_buf_put(&e->args, args[k].val.p, args[k].val.n);
        }
        plasm_buf_putc(&e->args, '}');
        pos = skip_ws(b, n, (size_t)(fe + 11 - b));
    }
    for (size_t k = 0; k < nargs; k++) {
        plasm_buf_free(&args[k].key);
        plasm_buf_free(&args[k].val);
    }
    free(args);
    return ok;
}

/* {"name", "arguments"} or {"function": {"name", "arguments"}}; arguments: an object, a JSON string holding
 * an object, null or absent ({}) */
static int json_call(const PlasmJson *o, Pends *ps) {
    if (!o || o->type != PLASM_JSON_OBJECT)
        return 0;
    const PlasmJson *f = plasm_json_get(o, "function");
    const PlasmJson *src = (f && f->type == PLASM_JSON_OBJECT) ? f : o;
    const PlasmJson *nm = plasm_json_get(src, "name");
    if (!nm || nm->type != PLASM_JSON_STRING || !plasm_tool_name_valid(nm->str, nm->len))
        return 0;
    const PlasmJson *a = plasm_json_get(src, "arguments");
    if (!a)
        a = plasm_json_get(src, "parameters");
    PlasmJsonDoc *ad = NULL;
    if (a && a->type == PLASM_JSON_STRING) {
        ad = plasm_json_parse(a->str, a->len, NULL, 0);
        a = plasm_json_root(ad);
        if (!a) {
            plasm_json_free(ad);
            return 0;
        }
    }
    if (!is_nullish(a) && a->type != PLASM_JSON_OBJECT) {
        plasm_json_free(ad);
        return 0;
    }
    Pend *e = pend_add(ps);
    plasm_buf_put(&e->name, nm->str, nm->len);
    if (is_nullish(a))
        plasm_buf_puts(&e->args, "{}");
    else
        plasm_json_write(&e->args, a, 0);
    plasm_json_free(ad);
    return 1;
}

/* one call object, or a non-empty array of call objects */
static int parse_json_calls(const char *b, size_t n, Pends *ps) {
    PlasmJsonDoc *d = plasm_json_parse(b, n, NULL, 0);
    const PlasmJson *r = plasm_json_root(d);
    int ok = 0;
    if (r && r->type == PLASM_JSON_OBJECT) {
        ok = json_call(r, ps);
    } else if (r && r->type == PLASM_JSON_ARRAY && r->n) {
        ok = 1;
        for (size_t i = 0; i < r->n && ok; i++)
            ok = json_call(r->items[i], ps);
    }
    plasm_json_free(d);
    return ok;
}

/* the body as whole, valid UTF-8 (invalid bytes -> U+FFFD), so no malformed byte reaches the arguments JSON */
static void body_clean(const PlasmBuf *body, PlasmBuf *clean) {
    plasm_buf_reserve(clean, body->n);
    for (size_t i = 0; i < body->n;) {
        uint32_t cp;
        size_t l = utf8_dec((const unsigned char *)body->p + i, body->n - i, &cp);
        if (l) {
            plasm_buf_put(clean, body->p + i, l);
            i += l;
        } else {
            plasm_buf_put(clean, "\xEF\xBF\xBD", 3);
            i += utf8_bad_len((const unsigned char *)body->p + i, body->n - i);
        }
    }
}

/* a body that is not a call goes back to content, tags included */
static void body_to_content(PlasmToolParser *p, const char *b, size_t n, int closed) {
    Section *s = &p->sec[0];
    sec_bytes(s, (const unsigned char *)"<tool_call>", 11);
    sec_bytes(s, (const unsigned char *)b, n);
    if (closed)
        sec_bytes(s, (const unsigned char *)"</tool_call>", 12);
}

/* The tool call body is complete (closed = </tool_call> seen) or generation ended without the close tag.
 * The grammar follows the body: JSON when it starts with '{' or '[', Qwen4 XML when it starts with
 * <function=. The calls are recorded only when the whole body parses; otherwise it is content. */
static void finish_body(PlasmToolParser *p, int closed) {
    PlasmBuf clean = {0};
    body_clean(&p->body, &clean);
    const char *b = clean.p ? clean.p : "";
    size_t n = clean.n;
    const char *t = b;
    size_t tn = n;
    strip(&t, &tn);
    Pends ps = {0};
    int ok = 0;
    if (tn && (t[0] == '{' || t[0] == '['))
        ok = parse_json_calls(t, tn, &ps);
    else if (starts(t, tn, 0, "<function="))
        ok = parse_xml(p, t, tn, &ps);
    if (ok && ps.n) {
        for (size_t i = 0; i < ps.n; i++)
            add_call(p, ps.v[i].name.p, ps.v[i].name.n, ps.v[i].args.p, ps.v[i].args.n);
    } else {
        body_to_content(p, b, n, closed);
    }
    pends_free(&ps);
    plasm_buf_free(&clean);
    p->body.n = 0;
}

void plasm_tool_parser_feed(PlasmToolParser *p, int32_t id, const uint8_t *piece, size_t len) {
    if (p->finished)
        return;
    const PlasmToolTokenIds *ids = &p->cfg.ids;
    if (id >= 0 && id == ids->think) {
        if (p->state == ST_CONTENT) {
            sec_end(&p->sec[0], 1);
            p->state = ST_REASONING;
            p->sec[1].at_start = 1;
        } else if (p->state == ST_TOOL) {
            plasm_buf_puts(&p->body, "<think>");
        }
        return;
    }
    if (id >= 0 && id == ids->think_end) {
        if (p->state == ST_REASONING) {
            sec_end(&p->sec[1], 1);
            p->state = ST_CONTENT;
            p->sec[0].at_start = 1;
        } else if (p->state == ST_TOOL) {
            plasm_buf_puts(&p->body, "</think>");
        }
        return;
    }
    int is_tc = id >= 0 && id == ids->tool_call, is_tce = id >= 0 && id == ids->tool_call_end;
    if (!is_tc && !is_tce) {
        if (!len)
            return;
        if (p->state == ST_TOOL)
            plasm_buf_put(&p->body, piece, len);
        else
            sec_bytes(&p->sec[p->state], piece, len);
        return;
    }
    const char *tag = is_tc ? "<tool_call>" : "</tool_call>";
    /* tools off, or inside reasoning (a call the model only considers): the markup stays text. Only a call
       opened in content is executable; reasoning lasts until an explicit </think>. */
    if (!p->cfg.tools_enabled || p->state == ST_REASONING) {
        sec_bytes(&p->sec[p->state == ST_REASONING], (const unsigned char *)tag, strlen(tag));
        return;
    }
    if (is_tc) {
        if (p->state == ST_TOOL) { /* a second <tool_call> before </tool_call>: the first one never closed */
            PlasmBuf clean = {0};
            body_clean(&p->body, &clean);
            body_to_content(p, clean.p ? clean.p : "", clean.n, 0);
            plasm_buf_free(&clean);
        } else {
            sec_end(&p->sec[0], 1);
        }
        p->state = ST_TOOL;
        p->body.n = 0;
        return;
    }
    if (p->state == ST_TOOL) {
        finish_body(p, 1);
        p->state = ST_CONTENT;
        p->sec[0].at_start = 1;
    } else { /* a stray </tool_call> in content */
        sec_bytes(&p->sec[0], (const unsigned char *)tag, strlen(tag));
    }
}

void plasm_tool_parser_finish(PlasmToolParser *p, int hit_length) {
    if (p->finished)
        return;
    if (p->state == ST_TOOL) {
        if (hit_length) {
            p->truncated = 1; /* cut off mid-call: never reported as a call */
            p->body.n = 0;
        } else {
            finish_body(p, 0);
        }
        p->state = ST_CONTENT;
    }
    sec_end(&p->sec[1], 0);
    sec_end(&p->sec[0], 0);
    p->finished = 1;
    if (p->truncated || (hit_length && !p->ncalls))
        p->finish = "length";
    else if (p->ncalls)
        p->finish = "tool_calls";
    else
        p->finish = "stop";
}

const char *plasm_tool_parser_take_reasoning(PlasmToolParser *p, size_t *len) { return sec_take(&p->sec[1], len); }
const char *plasm_tool_parser_take_content(PlasmToolParser *p, size_t *len) { return sec_take(&p->sec[0], len); }
size_t plasm_tool_parser_num_calls(const PlasmToolParser *p) { return p->ncalls; }
const char *plasm_tool_parser_call_id(const PlasmToolParser *p, size_t i) { return i < p->ncalls ? p->calls[i].id : NULL; }
const char *plasm_tool_parser_call_name(const PlasmToolParser *p, size_t i) {
    return i < p->ncalls ? p->calls[i].name : NULL;
}
const char *plasm_tool_parser_call_arguments(const PlasmToolParser *p, size_t i) {
    return i < p->ncalls ? p->calls[i].args : NULL;
}
const char *plasm_tool_parser_finish_reason(const PlasmToolParser *p) { return p->finish ? p->finish : "stop"; }
int plasm_tool_parser_truncated(const PlasmToolParser *p) { return p->truncated; }

void plasm_tool_parser_calls_json(const PlasmToolParser *p, size_t from, size_t to, PlasmBuf *b) {
    if (to > p->ncalls)
        to = p->ncalls;
    plasm_buf_putc(b, '[');
    for (size_t i = from; i < to; i++) {
        const ToolCall *c = &p->calls[i];
        if (i > from)
            plasm_buf_putc(b, ',');
        plasm_buf_printf(b, "{\"index\":%zu,\"id\":", i);
        plasm_buf_json_str(b, c->id, strlen(c->id), 0);
        plasm_buf_puts(b, ",\"type\":\"function\",\"function\":{\"name\":");
        plasm_buf_json_str(b, c->name, strlen(c->name), 0);
        plasm_buf_puts(b, ",\"arguments\":");
        plasm_buf_json_str(b, c->args, strlen(c->args), 0);
        plasm_buf_puts(b, "}}");
    }
    plasm_buf_putc(b, ']');
}
