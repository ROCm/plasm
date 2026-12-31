# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Requests for the dry 8-rank server (dry_test_tp8.sh). The dry model's token at position P is 7 P + 3 + 1009 f, f = first token.
tp8_client.py PORT one N GEN | turns K | eos | cancel N AFTER | queued | partial | broken"""

import json
import socket
import sys
import time

port, mode, arg = int(sys.argv[1]), sys.argv[2], [int(a) for a in sys.argv[3:]]
V = 129280


def tok(p, f):
    return (7 * p + 3 + 1009 * f) % V


def prompt(n, h):
    return [(7 * p + 3 + 1009 * h) % V for p in range(n)]


def send(ids, gen, eos=False):
    body = json.dumps(
        {"prompt_token_ids": ids, "max_tokens": gen, "stream": True, "ignore_eos": not eos, "temperature": 0}
    )
    s = socket.create_connection(("127.0.0.1", port), timeout=60)
    s.sendall(f"POST /v1/completions HTTP/1.1\r\nHost: x\r\nContent-Length: {len(body)}\r\n\r\n{body}".encode())
    return s


def read(s, limit=None):
    out = b""
    while True:
        try:
            d = s.recv(65536)
        except ConnectionResetError:
            d = b""
        out += d
        t = [
            int(x)
            for l in out.decode(errors="ignore").split("\n")
            if l.startswith("data: {") and l.endswith("}")
            for x in json.loads(l[6:])["choices"][0]["text"].split()
        ]
        if not d or (limit and len(t) >= limit):
            return t, b"[DONE]" in out


def check(ids, gen, name, eos=False, want_n=None):
    got, done = read(send(ids, gen, eos))
    want = [tok(len(ids) + i, ids[0]) for i in range(gen if want_n is None else want_n)]
    if got != want or not done:
        sys.exit(
            f"{name}: {len(got)} tokens of {len(want)}, done {done}, first difference at "
            f"{next((i for i, (a, b) in enumerate(zip(got, want)) if a != b), min(len(got), len(want)))}"
        )
    print(name, "exact,", len(got), "tokens")
    return got


if mode == "one":
    check(prompt(arg[0], 1 + arg[0] % 13), arg[1], "one")
elif mode == "synthetic":
    # Forced accepts can include incorrect draft tokens. Compare to the
    # identical synthetic request with preparation disabled instead.
    got, done = read(send(prompt(arg[0], 1 + arg[0] % 13), arg[1]))
    if not done or len(got) != arg[1] or any(t < 0 or t >= V for t in got):
        sys.exit(f"synthetic: invalid stream, {len(got)} tokens, done {done}")
    print(*got)
elif mode == "turns":
    ids = prompt(150, 20)
    for k in range(arg[0]):
        ids += check(ids, 40 + 7 * k, f"turn {k}")
        ids += [(13 * i + 5 + k) % V for i in range(30 + 11 * k)]
elif mode == "eos":
    # a prompt whose answer reaches the end token (1) after 20 .. 200 tokens
    for h in range(1, 5000):
        f = (3 + 1009 * h) % V
        n = next((p for p in range(60, 1500) if tok(p, f) == 1), 0)
        if n > 100:
            check(prompt(n - 41, h), 400, "end token", eos=True, want_n=41 + (sys.argv[-1] == "1"))
            break
    else:
        sys.exit("no such prompt")
elif mode == "cancel":
    s = send(prompt(arg[0], 30), 2000)
    got, _ = read(s, arg[1])
    s.close()
    print("closed after", len(got))
    check(prompt(arg[0] + 60, 30), 90, "after the cancel")
elif mode == "queued":
    a = send(prompt(200, 31), 600)
    read(a, 20)
    b = send(prompt(300, 32), 50)
    c = send(prompt(310, 33), 50)
    time.sleep(0.05)
    b.close()  # leaves the queue
    got, done = read(c)
    if got != [tok(310 + i, prompt(1, 33)[0]) for i in range(50)] or not done:
        sys.exit("queued request is wrong")
    a.close()
    print("queued exact")
elif mode == "partial":
    s = socket.create_connection(("127.0.0.1", port))
    s.sendall(b'POST /v1/completions HTTP/1.1\r\nContent-Length: 5000\r\n\r\n{"prompt_token_ids": [1, 2')
    time.sleep(0.1)
    s.close()
    check(prompt(77, 5), 30, "after half a request")
elif mode == "broken":  # the server is expected to end inside this request
    try:
        got, done = read(send(prompt(100, 3), 1500))
    except OSError:
        got, done = [], False
    f = prompt(1, 3)[0]
    if done or got != [tok(100 + i, f) for i in range(len(got))]:
        sys.exit(f"expected a cut stream of correct tokens: {len(got)} tokens, done {done}")
    print("cut after", len(got), "correct tokens")
