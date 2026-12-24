#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Pack Qwen4-35B-A3B and its DFlash2 drafter into the one file the qwen4-mega engine loads.

  pack_qwen4_mega.py CHECKPOINT_DIR DRAFTER.safetensors OUT.bin

CHECKPOINT_DIR holds the BF16 safetensors of Qwen4-35B-A3B. Routed experts, the drafter's input layer and
MLPs and the head it drafts with become MXFP4; input and output projections and the LM head MXFP8; the
rest stays BF16. The tensors are stored in the order in which the kernel's waves load them.

The file starts with a header (struc Pack in main.asm). Behind it are the kernel's Args and DraftW
structures, whose pointers are offsets in this file or in the kernel's zeroed buffers, and the lists of
both kinds of pointers. Needs PyTorch. It uses a GPU if there is one; on a CPU about one MXFP4 scale in a
million rounds the other way, which can change the text of an answer.
"""

import glob
import json
import struct
import sys

import numpy as np
import torch

H, NL, NE = 2048, 40, 256  # hidden size, layers, experts
MAXP = 2048 + 64  # positions
MAXPASS = 2048 // 8 + 2048  # a prompt of 2048 tokens, or one token per pass
LIMIT = 200_000_000  # 100 MHz ticks until a waiting workgroup gives up
P = "model.language_model."
PAGE = 4096
DEV = "cuda" if torch.cuda.is_available() else "cpu"
BF16 = torch.bfloat16


def names(text):
    return text.split()


# pointer fields of the kernel's structures, in order (kernels/qwen4_mega_layer.h, qwen4_mega_draft.h)
LAYER = names("a.down a.up a.norm m.down m.up m.norm ip ba o rt gu dn sgu sdn cw na dt nw qn kn S sv kc vc ip8 o8 bax")
ARGS = names(
    "mix.down mix.up mix.norm arena ap z ps keys pd emb lm ple plk plq plc plw tab ngm ngs ngo rope err cnt "
    "prompt oracle out tl prof dw hout lm8"
)
DLAYER = names("ln pn ab mb qn kn ap mp qkv o gu dn K V")
DRAFT = names("hn fn pcb scb fc kv hp lm rope mb fp th rk fl hid tk cnd nx dec")
REQUEST = "<8iq"  # behind the pointers of Args: prompt tokens, max tokens, 0, passes, stop tokens [2], 0, 0, limit


class Safetensors:
    """Tensors of a set of safetensors files by name, memory mapped."""

    def __init__(self, files):
        self.t, self.mm = {}, {}
        for f in files:
            with open(f, "rb") as h:
                n = struct.unpack("<Q", h.read(8))[0]
                index = json.loads(h.read(n))
            for k, v in index.items():
                if k != "__metadata__":
                    a, b = v["data_offsets"]
                    self.t[k] = (f, v["dtype"], v["shape"], 8 + n + a, b - a)

    def raw(self, k):
        f, _, _, off, size = self.t[k]
        if f not in self.mm:
            self.mm[f] = np.memmap(f, dtype=np.uint8, mode="r")
        return self.mm[f][off : off + size]

    def get(self, k):
        _, dtype, shape, _, _ = self.t[k]
        kind = {"BF16": np.int16, "F32": np.float32, "I64": np.int64}[dtype]
        x = torch.from_numpy(np.array(self.raw(k)).view(kind)).to(DEV)
        return (x.view(BF16) if dtype == "BF16" else x).reshape(shape)


# ---- number formats: blocks of 32 inputs of one output row share a power-of-two scale ----
GRID = torch.tensor([0.0, 0.5, 1.0, 1.5, 2.0, 3.0, 4.0, 6.0])
MID = torch.tensor([0.25, 0.75, 1.25, 1.75, 2.5, 3.5, 5.0])


def fp4(w, e):
    """E2M1 codes of w / 2^e (half away from zero) and their values."""
    c = torch.bucketize(torch.ldexp(w.abs(), -e), MID.to(w.device), right=True)
    v = torch.ldexp(GRID.to(w.device)[c], e)
    return c + 8 * (w < 0), torch.where(w < 0, -v, v)


def mxfp4(W):
    """codes and the blocks' exponents: of the three nearest scales the one with the smallest squared error"""
    w = W.float().reshape(-1, 32)
    top = w.abs().amax(-1, keepdim=True)
    e0 = torch.ceil(torch.log2(torch.clamp(top, min=2.0**-100) / 6.0)).int()
    best = None
    for d in (0, -1, 1):
        e = torch.clamp(e0 + d, -120, 120)
        c, v = fp4(w, e)
        new = ((v - w) ** 2).sum(-1, keepdim=True), c, e
        best = new if best is None else [torch.where(new[0] < best[0], a, b) for a, b in zip(new, best)]
    return best[1].to(torch.uint8).reshape(W.shape), best[2].reshape(*W.shape[:-1], W.shape[-1] // 32)


def mxfp8(W):
    """E4M3 values (bytes) and the blocks' exponents, from each block's largest magnitude."""
    w = W.float().reshape(-1, 32)
    top = w.abs().amax(-1, keepdim=True)
    e = torch.clamp(torch.ceil(torch.log2(torch.clamp(top, min=2.0**-100) / 448.0)), -120, 120).int()
    q = torch.ldexp(w, -e).to(torch.float8_e4m3fn)
    return q.view(torch.uint8).reshape(W.shape), e.reshape(*W.shape[:-1], W.shape[-1] // 32)


def nibbles(c):
    """codes [.., 8] -> int32, code i in nibble i"""
    w = (c.to(torch.int64) << torch.arange(0, 32, 4, device=c.device)).sum(-1)
    return torch.where(w >= 2**31, w - 2**32, w).to(torch.int32)


def u8(x):
    return x.contiguous().view(torch.uint8)


def scale(e):
    return (e + 127).to(torch.uint8)


# ---- record orders. A BF16 record is 1 KB: 16 output rows x 32 inputs, lane 16 kg + r has row r, inputs 8 kg .. ----
def rec16(W):
    """[N][K] -> [N / 16][K / 32][64 lanes][8]"""
    n, k = W.shape
    return W.contiguous().view(torch.int16).view(n // 16, 16, k // 32, 4, 8).permute(0, 2, 3, 1, 4).contiguous()


def rec16x(W):
    """[16 n][512 m] -> [n][m][8 records][2][64 lanes][8]: the MXFP8 tiles' input order"""
    n, m = W.shape[0] // 16, W.shape[1] // 512
    x = W.contiguous().view(torch.int16).view(n, 16, m, 8, 4, 2, 8)
    return x.permute(0, 2, 3, 5, 4, 1, 6).contiguous()


def tile8(W):
    """MXFP8 [16 n][512 m] -> bytes [n][m][8704]: 8 records of 64 inputs, then 8 scale bytes a lane"""
    n, m = W.shape[0] // 16, W.shape[1] // 512
    q, e = mxfp8(W)
    w = q.view(n, 16, m, 8, 4, 16).permute(0, 2, 3, 4, 1, 5).contiguous().view(n, m, 8192)
    s = scale(e.view(n, 16, m, 8, 2)).repeat_interleave(2, -1).permute(0, 2, 4, 1, 3).contiguous().view(n, m, 512)
    return torch.cat([w, s], 2)


def tile4(W):
    """MXFP4 [16 n][2048] -> bytes [n][17408]"""
    n = W.shape[0] // 16
    c, e = mxfp4(W)
    w = u8(nibbles(c.view(n, 16, 4, 4, 4, 4, 8)).permute(0, 2, 3, 4, 1, 5).contiguous().view(n, -1))
    s = scale(e.view(n, 16, 4, 4, 4)).permute(0, 2, 4, 1, 3).contiguous().view(n, -1)
    return torch.cat([w, s], 1)


def expert_gate_up(W):
    """[gate 512, up 512][2048] -> bytes [32 pairs][34816]"""
    c, e = mxfp4(W)
    w = nibbles(c.view(2, 32, 16, 4, 4, 4, 4, 8)).permute(1, 3, 0, 4, 5, 2, 6)
    s = scale(e.view(2, 32, 16, 4, 4, 4)).permute(1, 3, 5, 2, 0, 4)
    return torch.cat([u8(w.contiguous().view(32, -1)), s.contiguous().view(32, -1)], 1)


def expert_down(W):
    """[2048][512] -> bytes [128 tiles][8 chunks of 64 inputs][576]"""
    c, e = mxfp4(W)
    w = u8(nibbles(c.view(128, 16, 8, 4, 2, 8)).permute(0, 2, 3, 1, 4).contiguous().view(128, 8, -1))
    s = scale(e.view(128, 16, 8, 2)).repeat_interleave(2, -1).permute(0, 2, 3, 1).contiguous().view(128, 8, -1)
    return torch.cat([w, s], 2)


def drafter_down(W):
    """[2048][6144] -> bytes [128][8][6656]: 6 records of 128 inputs, then 8 scale bytes a lane"""
    c, e = mxfp4(W)
    w = u8(nibbles(c.view(128, 16, 8, 6, 4, 4, 8)).permute(0, 2, 3, 4, 1, 5).contiguous().view(128, 8, -1))
    s = scale(e.view(128, 16, 8, 6, 4)).permute(0, 2, 4, 1, 3).contiguous()
    return torch.cat([w, torch.cat([s, torch.zeros_like(s[..., :2])], -1).view(128, 8, -1)], 2)


def zeros(n, k):
    return torch.zeros(n, k, dtype=BF16, device=DEV)


# ---- which tile of a matrix each of the 256 workgroups multiplies (wid = xcd + 8 rank) ----
def tiles_state():
    """of [q 2048 | k 2048 | v 4096 | z 4096]"""
    t = []
    for x, r in ((w & 7, w >> 3) for w in range(256)):
        v = (4 * x + (r >> 3)) * 8 + (r & 7)
        t.append([256 + v, 512 + v, (128 if r >= 16 else 0) + (2 * x + ((r & 15) >> 3)) * 8 + (r & 7)])
    return torch.tensor(t, device=DEV)


def tiles_attn():
    """of [q and gate 8192 | k 512 | v 512]"""
    t = []
    for x, r in ((w & 7, w >> 3) for w in range(256)):
        kv = 512 + ((x >> 1) & 1) * 32 + (x >> 2) * 16 + (x & 1) * 8 + r if r < 8 else 0
        t.append([2 * x * 32 + r, (2 * x + 1) * 32 + r, kv])
    return torch.tensor(t, device=DEV)


def mixer(st, pre, inject=True):
    """a hyper-connection mixer; its down matrix (and the injection gates) times the streams' norm weights"""
    norm = st.get(pre + ".hc_norm.weight")
    gates = st.get(pre + ".block_inject_weight.weight") if inject else zeros(4, 4 * H)
    down = torch.cat([st.get(pre + ".input_mix_weight_down.weight"), gates, zeros(12, 4 * H)])
    up = rec16(st.get(pre + ".input_mix_weight_up.weight")).view(4, 128, 8, 64, 8)
    return {
        "down": rec16((down.float() * (1 + norm.float().view(-1))).to(BF16)),
        "up": up.permute(1, 0, 2, 3, 4),
        "norm": norm,
    }


def layer(st, i):
    p = f"{P}layers.{i}."

    def g(n):
        return st.get(p + n)

    w = {}
    for half, name in (("a", "attn"), ("m", "mlp")):
        w |= {f"{half}.{k}": v for k, v in mixer(st, f"{p}{name}_hyper_connection").items()}
    if i % 4 == 3:
        a = "self_attn."
        w["ip8"] = tile8(torch.cat([g(a + f"{n}_proj.weight") for n in "qkv"]))[tiles_attn()]
        w["qn"], w["kn"] = g(a + "q_norm.weight"), g(a + "k_norm.weight")
        o = g(a + "o_proj.weight")
    else:
        a = "linear_attn."
        w["ip8"] = tile8(torch.cat([g(a + "in_proj_qkv.weight"), g(a + "in_proj_z.weight")]))[tiles_state()]
        b, c = g(a + "in_proj_b.weight"), g(a + "in_proj_a.weight")
        ba = [torch.cat([b[4 * x : 4 * x + 4], c[4 * x : 4 * x + 4], zeros(8, H)]) for x in range(8)]
        w["bax"] = torch.stack([rec16x(x)[0] for x in ba])
        w["cw"] = g(a + "conv1d.weight").view(1024, 8, 4).permute(0, 2, 1)
        w["na"], w["dt"] = -torch.exp(g(a + "A_log").float()), g(a + "dt_bias").float()
        w["nw"] = g(a + "norm.weight").float()
        o = g(a + "out_proj.weight")
    w["o8"] = tile8(o).view(4, 32, 8, 8704).permute(2, 1, 0, 3)
    w["rt"] = rec16(torch.cat([g("mlp.gate.weight"), g("mlp.shared_expert_gate.weight"), zeros(15, H)]))
    s = "mlp.shared_expert."
    sgu = rec16(torch.cat([g(s + "gate_proj.weight"), g(s + "up_proj.weight")])).view(2, 32, 4, 16, 64, 8)
    w["sgu"], w["sdn"] = sgu.permute(1, 2, 0, 3, 4, 5), rec16(g(s + "down_proj.weight"))
    gu, dn = g("mlp.experts.gate_up_proj"), g("mlp.experts.down_proj")
    w["gu"] = torch.stack([expert_gate_up(gu[e]) for e in range(NE)])
    w["dn"] = torch.stack([expert_down(dn[e]) for e in range(NE)])
    return w


def rope(n, dims):
    a = torch.arange(n, dtype=torch.float64)[:, None] / (1e7 ** (torch.arange(0, dims, 2, dtype=torch.float64) / dims))
    return torch.stack([torch.cos(a), torch.sin(a)], -1).float()


def model(st):
    """(name in Args, tensor) of everything outside the layers but the n-gram table"""
    for k, v in mixer(st, P + "hyper_connection_mixer", inject=False).items():
        yield f"mix.{k}", v
    yield "emb", st.get(P + "embed_tokens.weight")
    yield "lm8", torch.cat([tile8(x) for x in st.get("lm_head.weight").split(16384)])
    q = {k.split(".ple.")[1]: k for k in st.t if ".ple." in k and "shard_" not in k}
    yield "ple", rec16(torch.cat([st.get(q[k + "_proj.weight"]) for k in ("key", "value")]))
    for a, n in (("plk", "key"), ("plq", "query"), ("plc", "conv")):
        yield a, st.get(q[f"norm_{n}.weight"])
    yield "plw", st.get(q["conv1d.weight"]).reshape(4, H, 4)
    for a, n in (("ngm", "layer_multipliers"), ("ngs", "ngram_heads_vocab_sizes"), ("ngo", "ngram_heads_offsets")):
        yield a, st.get(q["ple_embedding." + n]).flatten()
    yield "rope", rope(MAXP, 64)


def table(st):
    """the n-gram embedding shards in order, as raw bytes"""
    k = next(k for k in st.t if "shard_0.weight" in k)[: -len("0.weight")]
    for i in range(128):
        yield st.raw(f"{k}{i}.weight")


def drafter(st, target):
    def g(n):
        return st.get(n)

    yield "hn", g("hidden_norm.weight")
    yield "fn", g("norm.weight")
    book = [k for k in st.t if k.startswith("candidate_selector.") and "hidden_projection" not in k]
    yield "pcb", g(next(k for k in book if "pred" in k))
    yield "scb", g(next(k for k in book if "succ" in k))
    fc = g("fc.weight")
    yield "fc", torch.stack([tile4(fc[:, H * f : H * f + H]) for f in range(5)], 1)
    yield "hp", rec16(g("candidate_selector.hidden_projection.weight"))
    kv = []
    order = [
        [16 * x + r if r < 16 else 128 + (r >= 24) * 16 + (x >> 2) * 8 + (r & 7) for r in range(32)] for x in range(8)
    ]
    for i in range(5):
        p = f"layers.{i}."
        a = p + "self_attn."
        q, k, v = (g(a + f"{n}_proj.weight") for n in "qkv")
        kv += [k, v]
        yield f"{i}.qkv", rec16(torch.cat([q, k, v]))[torch.tensor(order, device=DEV)]
        yield f"{i}.o", rec16(g(a + "o_proj.weight"))
        for n, c in (("a", "attention_conv"), ("m", "mlp_conv")):
            yield f"{i}.{n}p", rec16(g(f"{p}{c}.kernel_projection.weight"))
            yield f"{i}.{n}b", g(f"{p}{c}.base_kernel").reshape(2, 2, H)
        for n, m in (
            ("ln", p + "input_layernorm"),
            ("pn", p + "post_attention_layernorm"),
            ("qn", a + "q_norm"),
            ("kn", a + "k_norm"),
        ):
            yield f"{i}.{n}", g(m + ".weight")
        gate, up = (g(f"{p}mlp.{n}_proj.weight").view(768, 8, H) for n in ("gate", "up"))
        yield f"{i}.gu", tile4(torch.cat([gate, up], 1).view(768 * 16, H))
        yield f"{i}.dn", drafter_down(g(p + "mlp.down_proj.weight"))
    yield "kv", rec16(torch.cat(kv))
    yield "lm", torch.cat([tile4(x) for x in target.get("lm_head.weight").split(16384)])
    yield "rope", rope(MAXP, 128)


def state():
    """(name, bytes) of the kernel's buffers, all zero at the start"""
    yield "args.arena", (NL + 1) * 337920 * 4
    yield "args.ap", 10 * 256 * 4160 * 4
    yield "args.z", 640 * 64 * 4
    yield "args.ps", 128 * 32 * 16
    yield "args.keys", 256 * 128
    yield "args.pd", 256
    yield "args.err", 1024 * 16
    yield "args.cnt", 32
    yield "args.out", 8192 * 4
    yield "args.tl", (MAXPASS + 8) * 64
    yield "args.prompt", MAXP * 4
    yield "args.oracle", MAXP * 4
    for i in range(NL):
        if i % 4 == 3:
            yield f"{i}.kc", 2 * MAXP * 512
            yield f"{i}.vc", 2 * MAXP * 512
        else:
            yield f"{i}.S", 32 * 128 * 128 * 4
            yield f"{i}.sv", 2 * 409600
    yield "draft.mb", 6 * 200704 * 4
    yield "draft.fp", 128 * 160 * 16
    yield "draft.th", 8192 * 4
    yield "draft.rk", 80 * 256
    yield "draft.fl", 96 * 4
    yield "draft.hid", 4096
    yield "draft.tk", 256 * 512
    yield "draft.cnd", 512
    yield "draft.nx", 512
    yield "draft.dec", 16
    for i in range(5):
        yield f"draft.{i}.K", 2 * MAXP * 256
        yield f"draft.{i}.V", 2 * MAXP * 256


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    target = Safetensors(sorted(glob.glob(sys.argv[1] + "/*.safetensors")))
    draft = Safetensors([sys.argv[2]])
    buffers, size = {}, 0
    for name, n in state():
        buffers[name] = size
        size += n + -n % PAGE

    # the structures: field name -> its place in the file
    args = [f"{i}.{k}" for i in range(NL) for k in LAYER] + ["args." + k for k in ARGS]
    drafts = [f"draft.{i}.{k}" for i in range(5) for k in DLAYER] + ["draft." + k for k in DRAFT]
    args_at = PAGE
    request_at = args_at + 8 * len(args)
    draft_at = args_at + 4 * PAGE
    lists_at = draft_at + PAGE
    field = {k: args_at + 8 * i for i, k in enumerate(args)} | {k: draft_at + 8 * i for i, k in enumerate(drafts)}

    tensors = {"args.dw": draft_at}
    with open(sys.argv[3], "wb") as f:
        f.seek(lists_at + 2 * PAGE)

        def put(name, x):
            data = u8(x.contiguous().flatten()).cpu().numpy() if torch.is_tensor(x) else x
            if name not in tensors:
                f.write(bytes(-f.tell() % PAGE))
                tensors[name] = f.tell()
            f.write(memoryview(data))

        for i in range(NL):
            for k, x in layer(target, i).items():
                put(f"{i}.{k}", x)
            print(f"layer {i}", flush=True)
        for k, x in model(target):
            put("args." + k, x)
        for x in table(target):
            put("args.tab", x)
        for k, x in drafter(draft, target):
            put("draft." + k, x)
        f.write(bytes(-f.tell() % PAGE))
        end = f.tell()

        for k, at in field.items():
            f.seek(at)
            f.write(struct.pack("<Q", tensors.get(k, buffers.get(k, 0))))
        f.seek(request_at)
        f.write(struct.pack(REQUEST, 0, 0, 0, MAXPASS, 0, 0, 0, 0, LIMIT))
        lists = [[at for k, at in field.items() if k in known] for known in (tensors, buffers)]
        f.seek(lists_at)
        f.write(
            struct.pack(f"<{len(field)}I", *lists[0], *lists[1], *[0] * (len(field) - len(lists[0]) - len(lists[1])))
        )
        head = [end, size, args_at, lists_at, len(lists[0]), lists_at + 4 * len(lists[0]), len(lists[1])]
        head += [field["args.hout"], request_at, *(buffers["args." + k] for k in ("prompt", "pd", "err", "out"))]
        f.seek(0)
        f.write(struct.pack("<8s13Q", b"Q4MEGA01", *head))
    print(f"{sys.argv[3]}: {end / 1e9:.1f} GB, {len(tensors) - 1} tensors; buffers {size / 1e6:.0f} MB")


if __name__ == "__main__":
    main()
