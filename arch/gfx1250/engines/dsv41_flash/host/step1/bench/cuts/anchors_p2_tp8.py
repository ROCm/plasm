# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Package 2 TP8 target anchors: index score_end, entry front/Engram breakdown, and tail (head, sampling, draft_ctx)."""

from __future__ import annotations

import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from anchors_tp8 import anchors as base_anchors
from spine import dominators, pending


def regs(t: str) -> set[str]:
    R = set()
    for m in re.finditer(r"\b([sv])(?:\[(\d+):(\d+)\]|(\d+)\b)", t):
        if m[2]:
            R |= {m[1] + str(i) for i in range(int(m[2]), int(m[3]) + 1)}
        else:
            R.add(m[1] + m[4])
    for x in ("vcc", "vcc_lo", "vcc_hi"):
        if re.search(rf"\b{x}\b", t):
            R |= {"vcc_lo", "vcc_hi"} if x == "vcc" else {x}
    return R


def writes(t: str) -> set[str]:
    p = t.split(None, 1)
    if len(p) < 2 or p[0].startswith(
        (
            "s_cmp",
            "s_bitcmp",
            "ds_store",
            "global_store",
            "s_wait",
            "s_barrier",
            "s_cbranch",
            "s_branch",
            "global_prefetch",
            "s_prefetch",
            "v_writelane",
        )
    ):
        return set()
    W = regs(re.match(r"([^,]+)", p[1])[1])
    q = p[1].split(",")
    if len(q) > 1 and p[0].startswith(("v_add_co", "v_sub_co", "v_subrev_co", "v_div_scale", "v_mad_co")):
        W |= regs(q[1])
    return W


def reads(t: str) -> set[str]:
    if " " not in t:
        return set()
    _, x = t.split(None, 1)
    q = x.split(",", 1)
    return regs(q[1] if len(q) > 1 else "") | (set() if writes(t) else regs(q[0]))


def check_live(c, frm: int, to: int, end: int) -> set:
    """Verify code from `to`..`end` only reads registers untouched between `frm` and `to`."""
    W = set()
    st = [frm]
    seen = set()
    while st:
        k = st.pop()
        if k in seen or k == to:
            continue
        seen.add(k)
        W |= writes(c.I[k][1])
        st += c.succ[k]
    st = [(to, frozenset())]
    done = {}
    bad = set()
    while st:
        k, D = st.pop()
        if k in done and done[k] <= D:
            continue
        D = D & done.get(k, D)
        done[k] = D
        t = c.I[k][1]
        bad |= {(x, hex(c.I[k][0]), t) for x in reads(t) if x in W and x not in D}
        if k != end:
            st += [(x, D | writes(t)) for x in c.succ[k]]
    return bad


def anchors(n: str):
    c, _, A, ex = base_anchors(n)
    I, S = c.I, c.src
    N = len(I)
    P = pending(c, 0)

    def first(p, t="", lo=0, hi=1 << 30):
        return next(k for k in range(lo, min(hi, N)) if re.search(p, S[k]) and re.match(t, I[k][1]))

    top = A["loop"]

    def set_new(key: str, val: int):
        assert key not in A, (n, f"anchor collision: {key} already exists at {hex(I[A[key]][0])}")
        A[key] = val

    # 1. Index chain score_end (right after stage_score_* and optional handoff(SCORE), before select_mf/select_ord/select_ma)
    sc_br = first(r"^step\.layer_part:1125\b", r"s_cbranch_scc1", A["idx4"])
    set_new("score_end", c.succ[sc_br][0])
    assert not P[A["score_end"]], (n, "pending barrier at score_end", P[A["score_end"]])
    assert any("step.layer_part:1129" in S[A["score_end"] + d] for d in range(4)), (
        n,
        S[A["score_end"] : A["score_end"] + 4],
    )

    # 2. Entry breakdown (front + Engram)
    q = first(r"^step\.build\.body:416\b", r"s_cbranch_scc1", 400, top)
    set_new("e_front", q + 1)
    set_new("e_join", c.succ[q][0])
    v = first(r"^step\.build\.body:420\b", r"s_cbranch_vccnz", q, top)
    set_new("e_eng", v + 1)
    set_new("e_hand", c.succ[v][0])
    assert I[v + 1][1].startswith("s_get_pc_i64") and S[A["e_hand"]].startswith("device.handoff:835"), (
        n,
        I[v + 1],
        S[A["e_hand"]],
    )
    es = c.succ[v + 4][0]
    set_new("e_look", first(r"^engram\.stage_enga:252\b", r"s_cbranch_scc1", es))
    assert not P[A["e_look"]], (n, "pending barrier at e_look")
    set_new("e_other", c.succ[A["e_look"]][0])
    o = A["e_other"]
    while not I[o][1].startswith("s_cbranch_scc1"):
        o += 1
    set_new("e_kvbr", o)
    branches = [x for x in c.succ[o] if x != o + 1]
    set_new("e_out", branches[0])
    set_new("e_polled", first(r"^device\._stop_mark:771\b", r"s_cbranch_execnz", A["e_look"]) + 1)
    assert I[A["e_polled"]][1].startswith("s_or_b32 exec_lo"), (n, I[A["e_polled"]])
    # Verify register liveness across the e_polled+1 -> e_out shortcut
    assert A["e_join"] in c.succ[q] and A["e_other"] in c.succ[A["e_look"]] and A["e_out"] in c.succ[A["e_kvbr"]]
    bad_live = check_live(c, A["e_polled"] + 1, A["e_out"], top)
    assert not bad_live, (n, "check_live failed for e_polled->e_out:", list(bad_live)[:6])

    # 3. Tail (16-wave head -> helpers leave at helpout -> sampling vs draft_ctx)
    set_new("helpout", first(r"^tail\.target:85\b", r"s_cbranch_scc1", A["loopout"]))
    assert c.succ[A["helpout"]][0] == ex["X"], (n, "helpout does not jump to exit")
    set_new("head_end", first(r"^tail\.target:92\b", r"s_cbranch_scc0", A["helpout"]))
    assert not P[A["head_end"]], (n, "pending barrier at head_end")
    set_new("t_samp", A["head_end"] + 1)
    ctx_edges = [x for x in c.succ[A["head_end"]] if x != A["t_samp"]]
    J = ctx_edges[0]
    set_new("t_ctx", J)
    set_new("t_ctxbr", J + 1)
    assert re.match(r"s_cbranch_vccz", I[J + 1][1]) and c.succ[J + 1][0] == ex["X"], (n, I[J + 1])

    X = ex["X"]
    DS = set(dominators(c, A["t_samp"], X, [(J + 1, J + 2)]))
    DC = set(dominators(c, J + 2, X, []))

    set_new("s_x0", first(r"^sample\.xchg6:100\b", "", A["head_end"]))
    set_new("s_x0done", first(r"^sample\.sample_once_p:44[1-9]\b", "", A["s_x0"]))
    set_new("s_p4", first(r"^sample\.sample_once_p:54[4-9]\b", "", A["s_x0done"]))
    set_new("s_end", first(r"^sample\.sample_once_p:620\b", "", A["s_p4"]))
    for x in ("s_x0", "s_x0done", "s_p4", "s_end"):
        while P[A[x]] or A[x] not in DS:
            A[x] += 1
        assert I[A[x]][0] - I[A["t_samp"]][0] < 0x8000, (n, x, hex(I[A[x]][0]))

    set_new("ctx_hnorm", first(r"^draft_ctx\.stage_hnorm:73\b", r"s_cmp_gt_u32", J))
    set_new("ctx_wkv", first(r"^device\.handoff:835\b", r"s_wait_storecnt", A["ctx_hnorm"]))
    set_new("ctx_end", first(r"^tail\.target:99\b", r"s_cmp_lg_u32", A["ctx_wkv"]))
    for x in ("ctx_hnorm", "ctx_wkv", "ctx_end"):
        assert A[x] in DC and not P[A[x]], (n, x, hex(I[A[x]][0]), P[A[x]])

    # Keep stage_C c_end inside the layer loop.
    assert A["loop"] < A["c_end"] < A["d_begin"], (n, "c_end corrupted", hex(I[A["c_end"]][0]))

    addrs = {k: (I[v][0] if isinstance(v, int) else [I[u][0] for u in v]) for k, v in A.items()}
    return c, addrs, A, ex


if __name__ == "__main__":
    for r in range(8):
        n = f"target_r{r}"
        c, a, ix, ex = anchors(n)
        K = [
            "c_end",
            "score_end",
            "e_front",
            "e_join",
            "e_eng",
            "e_look",
            "e_polled",
            "e_kvbr",
            "e_out",
            "helpout",
            "head_end",
            "t_samp",
            "t_ctx",
            "s_x0",
            "s_x0done",
            "s_p4",
            "s_end",
            "ctx_hnorm",
            "ctx_wkv",
            "ctx_end",
        ]
        print(f"OK {n}: " + " ".join(f"{k}={a[k]:#x}" for k in K[:6]))
        if r == 0:
            for k in K:
                print(f"   {k:12s} {a[k]:#07x}  {c.I[ix[k]][1]:44s} | {c.src[ix[k]][:65]}")
