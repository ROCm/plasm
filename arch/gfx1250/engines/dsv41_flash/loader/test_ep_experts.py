#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Expert-parallel loader check on the real checkpoint (CPU only).
usage: test_ep_experts.py libep_shim.so [layers, default 3,41] [libref.so: a loader without ep_experts]
For each layer: every routed expert (w1, w2, w3, codes and scales) in the owner's buffer equals the raw tensor in the
documented tile order; every other weight is byte-equal to the TP4 load; with libref.so the TP4 load is byte-equal to
the reference loader. Then the size plan of all layers. The tensors are read here straight from the safetensors files."""

import ctypes
import json
import os
import struct
import sys

import numpy as np

DIR = os.environ.get("DSV41_MODEL_DIR", "/mnt/data/models/DeepSeek-V4.1-Flash")
layers = [int(x) for x in (sys.argv[2] if len(sys.argv) > 2 and sys.argv[2] else "3,41").split(",")]


def lib(p):
    l = ctypes.CDLL(os.path.abspath(p))
    u = ctypes.c_uint64
    v = ctypes.c_void_p
    i = ctypes.c_int
    l.ep_load.restype = v
    l.ep_load.argtypes = [ctypes.c_char_p, u, i, i, i, ctypes.c_char_p, ctypes.c_size_t]
    l.ep_field.restype = u
    l.ep_field.argtypes = [v, i, i, i, i]
    l.ep_vram.restype = u
    l.ep_vram.argtypes = [v, i]
    l.ep_free.argtypes = [v]
    return l


def load(l, mask, ep, dry=0, tile=1):
    e = ctypes.create_string_buffer(512)
    return l.ep_load(DIR.encode(), mask, ep, dry, tile, e, 512), e.value.decode()


def sizes(l, L, wt, ep):
    o = (ctypes.c_uint64 * 4)()
    m = l.ep_sizes(L, wt, ep, o)
    return [o[j] if m >> j & 1 else 0 for j in range(4)]


def view(l, m, r, L, wt, f, n):
    return np.ctypeslib.as_array((ctypes.c_uint8 * n).from_address(l.ep_field(m, r, L, wt, f)))


wmap = json.load(open(DIR + "/model.safetensors.index.json"))["weight_map"]  # noqa: SIM115
hdr = {}


def raw(name):
    p = DIR + "/" + wmap[name]
    if p not in hdr:
        with open(p, "rb") as f:
            n = struct.unpack("<Q", f.read(8))[0]
            hdr[p] = (8 + n, json.loads(f.read(n)))
    off, h = hdr[p]
    a, b = h[name]["data_offsets"]
    return np.fromfile(p, np.uint8, b - a, offset=off + a)


def tiles(w, s, N, K):  # 16 rows x K128: 16-byte segments 0, 2, 1, 3 at +0, +256, +512, +768; scales 4 bytes per row
    B, S = N // 16, K // 128
    return (
        w.reshape(B, 16, S, 4, 16).transpose(0, 2, 3, 1, 4)[:, :, [0, 2, 1, 3]].reshape(-1),
        s.reshape(B, 16, S, 4).transpose(0, 2, 1, 3).reshape(-1),
    )


l = lib(sys.argv[1])
ref = lib(sys.argv[3]) if len(sys.argv) > 3 else None
GU, DN, NW = (l.ep_ids(i) for i in range(3))
bad = 0


def check(ok, what):
    global bad
    print(("PASS " if ok else "FAIL ") + what, flush=True)
    bad += not ok


m, e = load(l, 1 << layers[0], 1, dry=1, tile=0)
check(m is None and "tile_moe" in e, "ep_experts without tiles is refused")
for L in layers:
    m, e = load(l, 1 << L, 1)
    assert m, e
    t, e = load(l, 1 << L, 0)
    assert t, e
    E = 384 if L < 40 else 128
    per = E // 4
    pre = f"layers.{L}." if L < 40 else f"mtp.{L - 40}."
    keys = {}
    for k in wmap:
        q = k.split(".")
        if ("." + k).find("." + pre) >= 0 and "experts" in q and "shared_experts" not in q:
            keys[int(q[q.index("experts") + 1]), q[-2], q[-1]] = k
    assert len(keys) == E * 6, (len(keys), E)
    wrong = 0
    for ex in range(E):
        for nm, wt, f, N, K in (("w1", GU, 0, 2304, 5120), ("w3", GU, 2, 2304, 5120), ("w2", DN, 0, 5120, 2304)):
            w, s = tiles(raw(keys[ex, nm, "weight"]), raw(keys[ex, nm, "scale"]), N, K)
            r, i = ex // per, ex % per
            for g, x in ((f, w), (f + 1, s)):
                wrong += not np.array_equal(view(l, m, r, L, wt, g, x.size * per)[i * x.size : (i + 1) * x.size], x)
    check(wrong == 0, f"layer {L}: {E} experts x 6 tensors against the raw checkpoint, {wrong} differ")
    diff = n = 0
    for wt in range(1, NW):
        if wt in (GU, DN):
            continue
        for j, z in enumerate(sizes(l, L, wt, 0)):
            for r in range(4 if z else 0):
                n += 1
                diff += not np.array_equal(view(l, m, r, L, wt, j, z), view(l, t, r, L, wt, j, z))
    check(diff == 0 and n > 0, f"layer {L}: {n} other buffers equal to the TP4 load, {diff} differ")
    if ref:
        o, e = load(ref, 1 << L, 0)
        assert o, e
        diff = n = 0
        for wt in range(1, NW):
            for j, z in enumerate(sizes(ref, L, wt, 0)):
                for r in range(4 if z else 0):
                    n += 1
                    diff += not np.array_equal(view(l, t, r, L, wt, j, z), view(ref, o, r, L, wt, j, z))
        check(
            diff == 0 and n > 0, f"layer {L}: {n} buffers of the TP4 load equal to the reference loader, {diff} differ"
        )
        ref.ep_free(o)
    l.ep_free(m)
    l.ep_free(t)
a, e = load(l, 0, 0, dry=1)
assert a, e
b, e = load(l, 0, 1, dry=1)
assert b, e
el = 2304 * 5120 * (40 * 96 + 3 * 32)
want = el * 3 // 2 + el * 3 // 32
got = sum(sum(sizes(l, L, w, 1)) for L in range(43) for w in (GU, DN))
tp = sum(sum(sizes(l, L, w, 0)) for L in range(43) for w in (GU, DN))
print(
    f"per rank: routed experts {tp / 1e9:.3f} -> {got / 1e9:.3f} GB, all weights {l.ep_vram(a, 0) / 1e9:.3f} -> {l.ep_vram(b, 0) / 1e9:.3f} GB"
)
check(got == want and all(l.ep_vram(b, r) - l.ep_vram(a, r) == got - tp for r in range(4)), "size plan of all layers")
print("EP_LOAD_FAIL" if bad else "EP_LOAD_OK")
sys.exit(bad != 0)
