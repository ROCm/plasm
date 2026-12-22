// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

/*
 * serving/test_openai_serve_conn.c - the connection state machine of plasm_openai_serve.c with the raw
 * syscalls of http_epoll.o mocked: lingering close, combined EPOLLIN|EPOLLOUT events and request-line checks.
 * Every plasm_sys_* call succeeds; read() returns the scripted input, then EAGAIN.
 */
#define main plasm_openai_serve_main
#include "plasm_openai_serve.c"
#undef main

/* ------------------------------------------------------------------------------------------- syscall mocks */

static struct {
    const char *in;
    size_t in_n, in_off;
    int in_eof;
    PlasmBuf out;
    int shutdown_calls, close_calls;
} M;

int64_t plasm_sys_epoll_create1(int flags) {
    (void)flags;
    return 100;
}
int64_t plasm_sys_epoll_ctl(int epfd, int op, int fd, void *event) {
    (void)epfd, (void)op, (void)fd, (void)event;
    return 0;
}
int64_t plasm_sys_epoll_wait(int epfd, void *events, int maxevents, int timeout_ms) {
    (void)epfd, (void)events, (void)maxevents, (void)timeout_ms;
    return 0;
}
int64_t plasm_sys_accept4(int fd, void *addr, uint32_t *addrlen, int flags) {
    (void)fd, (void)addr, (void)addrlen, (void)flags;
    return -EAGAIN;
}
int64_t plasm_sys_setsockopt(int fd, int level, int optname, const void *optval, uint32_t optlen) {
    (void)fd, (void)level, (void)optname, (void)optval, (void)optlen;
    return 0;
}
int64_t plasm_sys_read(int fd, void *buf, uint64_t count) {
    (void)fd;
    if (M.in_off < M.in_n) {
        size_t k = M.in_n - M.in_off < count ? M.in_n - M.in_off : (size_t)count;
        memcpy(buf, M.in + M.in_off, k);
        M.in_off += k;
        return (int64_t)k;
    }
    return M.in_eof ? 0 : -EAGAIN;
}
int64_t plasm_sys_write(int fd, const void *buf, uint64_t count) {
    (void)fd;
    plasm_buf_put(&M.out, buf, (size_t)count);
    return (int64_t)count;
}
int64_t plasm_sys_close(int fd) {
    (void)fd;
    M.close_calls++;
    return 0;
}
int64_t plasm_sys_shutdown(int fd, int how) {
    (void)fd, (void)how;
    M.shutdown_calls++;
    return 0;
}
int64_t plasm_http_listen_tcp4(uint32_t ip, uint16_t port, uint16_t *out_bound_port) {
    (void)ip, (void)port, (void)out_bound_port;
    return -1;
}
int64_t plasm_http_write_all(int fd, const void *buf, uint64_t len) {
    (void)fd, (void)buf, (void)len; /* logs are not checked */
    return (int64_t)len;
}

/* ------------------------------------------------------------------------------------------- harness */

static int checks, failures;
#define CHECK(c)                                                                                                       \
    do {                                                                                                               \
        checks++;                                                                                                      \
        if (!(c)) {                                                                                                    \
            failures++;                                                                                                \
            fprintf(stderr, "%s:%d: CHECK failed: %s\n", __FILE__, __LINE__, #c);                                    \
        }                                                                                                              \
    } while (0)

static Conn *new_conn(const char *in, size_t n) {
    M.in = in;
    M.in_n = n;
    M.in_off = 0;
    M.in_eof = 0;
    M.out.n = 0;
    M.shutdown_calls = M.close_calls = 0;
    Conn *c = calloc(1, sizeof(*c));
    if (!c)
        abort();
    c->fd = 7;
    c->ev = EPOLLIN | EPOLLRDHUP;
    c->all_next = G.conns;
    if (G.conns)
        G.conns->all_prev = c;
    G.conns = c;
    return c;
}

static int linger_list_ok(void) {
    size_t k = 0;
    for (Conn *c = G.linger; c; c = c->linger_next) {
        if (c->linger_next == c || ++k > 1000)
            return 0; /* a self-loop or a cycle */
    }
    return 1;
}

static int out_starts(const char *s) { return M.out.n >= strlen(s) && !memcmp(M.out.p, s, strlen(s)); }

/* the reviewed sequence: one EPOLLIN|EPOLLOUT event whose read answers with Connection: close */
static void one_event(const char *req, size_t n, const char *status) {
    Conn *c = new_conn(req, n);
    conn_event(c, EPOLLIN | EPOLLOUT);
    CHECK(out_starts(status));
    CHECK(!c->closed && c->lingering);
    CHECK(M.shutdown_calls == 1);
    CHECK(G.linger == c && c->linger_next == NULL);
    CHECK(linger_list_ok());
    /* more combined events, a direct flush and a second linger: still one shutdown and one list entry */
    conn_event(c, EPOLLIN | EPOLLOUT);
    conn_flush(c);
    conn_linger(c);
    conn_event(c, EPOLLOUT);
    CHECK(M.shutdown_calls == 1);
    CHECK(G.linger == c && c->linger_next == NULL);
    CHECK(linger_list_ok());
    if (linger_list_ok()) /* a corrupted list would make the sweep spin forever */
        CHECK(linger_sweep() > 0); /* the deadline is still ahead */
    /* EOF from the client ends the linger */
    M.in_eof = 1;
    conn_event(c, EPOLLIN);
    CHECK(c->closed && G.linger == NULL);
    CHECK(M.close_calls == 1);
    bury();
}

/* two connections lingering at once: the list keeps both, no cycle */
static void two_lingering(void) {
    static const char req[] = "GET /health HTTP/1.1\r\nConnection: close\r\n\r\n";
    Conn *a = new_conn(req, sizeof(req) - 1);
    conn_event(a, EPOLLIN | EPOLLOUT);
    Conn *b = new_conn(req, sizeof(req) - 1);
    conn_event(b, EPOLLIN | EPOLLOUT);
    conn_event(a, EPOLLOUT);
    conn_event(b, EPOLLIN | EPOLLOUT);
    CHECK(G.linger == b && b->linger_next == a && a->linger_next == NULL);
    CHECK(linger_list_ok());
    conn_close(b);
    CHECK(G.linger == a && a->linger_next == NULL);
    conn_close(a);
    CHECK(G.linger == NULL);
    bury();
}

static void request_line(const char *req, size_t n, const char *status) {
    Conn *c = new_conn(req, n);
    conn_event(c, EPOLLIN);
    if (!out_starts(status))
        fprintf(stderr, "request %zu bytes: got %.*s\n", n, (int)(M.out.n < 40 ? M.out.n : 40), M.out.p ? M.out.p : "");
    CHECK(out_starts(status));
    if (!c->closed)
        conn_close(c);
    bury();
}

int main(void) {
    alarm(30); /* a regression that spins fails instead of hanging the test run */
    G.epfd = 100;
    G.eng.state = E_READY;
    G.eng.max_total = 0; /* body_limit() without a vocabulary */
    G.eng.in_fd = G.eng.out_fd = -1;

    static const char close_req[] = "GET /health HTTP/1.1\r\nHost: x\r\nConnection: close\r\n\r\n";
    one_event(close_req, sizeof(close_req) - 1, "HTTP/1.1 200 ");
    static const char dup_len[] = "POST /v1/completions HTTP/1.1\r\nContent-Length: 2\r\nContent-Length: 2\r\n\r\n{}";
    one_event(dup_len, sizeof(dup_len) - 1, "HTTP/1.1 400 ");
    static const char te_len[] =
        "POST /v1/completions HTTP/1.1\r\nTransfer-Encoding: chunked\r\nContent-Length: 2\r\n\r\n{}";
    one_event(te_len, sizeof(te_len) - 1, "HTTP/1.1 400 ");
    two_lingering();

    /* NUL, control characters and DEL in the request line are a 400, never a route */
    static const char nul_target[] = "GET /health\0/hidden HTTP/1.1\r\n\r\n";
    request_line(nul_target, sizeof(nul_target) - 1, "HTTP/1.1 400 ");
    static const char nul_method[] = "GE\0T /health HTTP/1.1\r\n\r\n";
    request_line(nul_method, sizeof(nul_method) - 1, "HTTP/1.1 400 ");
    static const char ctl_target[] = "GET /health\x01 HTTP/1.1\r\n\r\n";
    request_line(ctl_target, sizeof(ctl_target) - 1, "HTTP/1.1 400 ");
    static const char del_target[] = "GET /he\x7flth HTTP/1.1\r\n\r\n";
    request_line(del_target, sizeof(del_target) - 1, "HTTP/1.1 400 ");
    static const char nul_version[] = "GET /health HTTP/1.\0\r\n\r\n";
    request_line(nul_version, sizeof(nul_version) - 1, "HTTP/1.1 400 ");
    /* the proxy's request-line grammar: one SP each side of a visible-ASCII target (0x1c, 0x1e, 0x85 and 0xa0 are
       whitespace to Python's str.split, and a target with them must not reach a route on either front) */
    static const char *const bad_lines[] = {
        "POST\x1c/shutdown HTTP/1.1\r\n\r\n", "POST\x1e/shutdown HTTP/1.1\r\n\r\n",
        "POST\x85/shutdown HTTP/1.1\r\n\r\n", "POST\xa0/shutdown HTTP/1.1\r\n\r\n",
        "POST\t/shutdown HTTP/1.1\r\n\r\n",   "POST  /shutdown HTTP/1.1\r\n\r\n",
        "POST /shutdown  HTTP/1.1\r\n\r\n",    "GET /he\x85lth HTTP/1.1\r\n\r\n",
        "GET /he\xa0lth HTTP/1.1\r\n\r\n",     "GET /h\xc3\xa9 HTTP/1.1\r\n\r\n",
        "GET /health HTTP/1.1 \r\n\r\n",        "GET /health HTTP/2.0\r\n\r\n",
    };
    for (size_t k = 0; k < sizeof(bad_lines) / sizeof(bad_lines[0]); k++)
        request_line(bad_lines[k], strlen(bad_lines[k]), "HTTP/1.1 400 ");
    static const char ok_line[] = "GET /health HTTP/1.1\r\n\r\n";
    request_line(ok_line, sizeof(ok_line) - 1, "HTTP/1.1 200 ");

    plasm_buf_free(&M.out);
    printf("test_openai_serve_conn: %d checks, %d failures\n", checks, failures);
    return failures ? 1 : 0;
}
