# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Locate and dominator-verify all TP8 draft (draft_r0..r7) cut anchors and exit metadata."""

from __future__ import annotations

import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cfg import Cfg
from spine import dominators, pending


def find_draft_exit_info(c: Cfg) -> dict:
    I, S = c.I, c.src
    end = next(k for k in range(len(I)) if I[k][1] == "s_code_end")
    endpgms = [k for k in range(end) if I[k][1] == "s_endpgm"]
    assert len(endpgms) == 2, (c.n, len(endpgms))
    e0 = endpgms[0]
    # Normal exit starts at step.tp_epoch_end:148 (v_mov_b32_e32 v1, v0 or v_or_b32_e32 v1, sNN, v0)
    X = next(k for k in range(e0 - 50, e0) if "step.tp_epoch_end:" in S[k])
    # Walk back 1..2 insns if exit block starts slightly before the first tagged insn
    while X > 0 and len(c.pred[X]) == 1 and c.pred[X][0] == X - 1 and "step.tp_epoch_end:" in S[X - 1]:
        X -= 1
    # Both exit edges must target X.
    # Locate the tpep = ep + 1 store to omit in cut drafts.
    tpep_stores = [
        k for k in range(X, e0) if "step.tp_epoch_end:152" in S[k] and I[k][1].startswith("global_store_b32")
    ]
    assert len(tpep_stores) == 1, (c.n, "expected 1 tpep store in exit", tpep_stores)
    return {
        "X": X,
        "Xa": I[X][0],
        "endpgms": endpgms,
        "tpep_store": tpep_stores[0],
        "tpep_store_a": I[tpep_stores[0]][0],
    }


def anchors(n: str):
    c = Cfg(n)
    I, S = c.I, c.src
    end = next(k for k in range(len(I)) if I[k][1] == "s_code_end")
    P = pending(c, 0)
    A = {}

    def first(p, t="", lo=0, hi=end):
        return next(k for k in range(lo, min(hi, end)) if re.search(p, S[k]) and re.match(t, I[k][1]))

    ex = find_draft_exit_info(c)

    # Loop bound & header
    b = first(r"^step\.build\.body:", r"s_cmp_lg_u32 s\d+, 43$")
    A["bound"] = b
    bound_reg = re.match(r"s_cmp_lg_u32 (s\d+), 43$", I[b][1])[1]
    m_ly = re.match(rf"s_mov_b32 (s\d+), {bound_reg}$", I[b + 1][1])
    assert m_ly, (n, I[b + 1][1])
    layer_reg = m_ly[1]
    assert I[b + 2][1].startswith("s_cbranch_scc0"), (n, I[b + 2])
    A["after"] = c.succ[b + 2][0]
    top = b + 3
    A["loop"] = top

    # Helper split & park & part1
    hb = first(r"step\.target_layer:554", r"s_cbranch_vccz", top)
    A["help0"] = hb + 1
    A["park"] = first(r"^device\.nb_park:329", r"ds_load_b32", top)
    wsc = first(r"^device\.nb_park:332", r"s_wait_storecnt", A["park"])
    sp = first("", r"s_cbranch_vccz", wsc)
    A["part1"] = c.succ[sp][0]
    assert A["part1"] > top + 8000, (n, hex(I[A["part1"]][0]))

    # Check the helper exit against X.
    A["helpout"] = first(r"^tail\.draft:113\b", r"s_cbranch_scc1", A["after"])
    ex["X"] = c.succ[A["helpout"]][0]
    ex["Xa"] = I[ex["X"]][0]

    # Attention / EX1 anchors inside draft layer loop
    A["wqkv_end"] = first(r"^attention\.pf_rows:", r"v_min_i32", top)
    A["c_end"] = first(r"^attention\.stage_D:1507", r"s_lshr_b32", A["wqkv_end"])
    A["attn_end"] = first(r"^step\.layer_part:1144", r"s_cmp_lt_i32", A["c_end"])
    A["mix_end"] = first(r"^attention\.stage_E4:", r"s_cmp_lt_i32", A["attn_end"])
    A["woa_end"] = first(r"^attention\.stage_F3:2221", r"s_cmp_lt_i32", A["mix_end"])
    A["ex1pre"] = first(r"^attention\.tp3_push:2342", r"s_and_saveexec_b32", A["woa_end"])
    A["ex1sent"] = first(r"^step\.layer_part:1196", r"v_mov_b32_e32", A["ex1pre"])

    j = first(r"^step\.layer_part:1198", r"s_cbranch_vccz", A["ex1sent"])
    A["ex1other"] = j + 1
    A["ex1poll"] = first(r"^attention\.tp3_sum:2367", r"s_and_saveexec_b32", A["ex1other"])
    A["ex1polled"] = first(r"^device\._stop_mark:756", r"s_cbranch_execnz", A["ex1poll"]) + 1
    last_tp3 = max(k for k in range(A["ex1poll"], A["part1"]) if S[k].startswith("attention.tp3_sum:"))
    A["ex1sum"] = first(r"^step\.layer_part:1198", r"s_wait_dscnt 0x0", last_tp3)
    A["ex1skip"] = A["ex1sum"] - 1
    assert I[A["ex1polled"]][1].startswith("s_or_b32 exec_lo"), (n, I[A["ex1polled"]])
    assert I[A["ex1skip"]][1].startswith("s_or_b32 exec_lo"), (n, I[A["ex1skip"]])
    m = max(k for k in range(j, A["ex1sum"]) if I[k][1].startswith("s_cbranch_vccz") and c.succ[k][0] > A["ex1sum"])
    A["ex1join"] = c.succ[m][0]

    # Router / MoE / EX2 anchors
    A["post_end"] = first(r"^step\.layer_part:1230", r"s_add_co_i32", A["ex1join"])
    A["ffnmix_end"] = first(r"^moe\.rslot:1305", r"s_and_b32", A["post_end"])
    q_sc = first(r"^step\.layer_part:1262", r"s_cbranch_scc0", A["ffnmix_end"])
    A["sc_begin"] = c.succ[q_sc][0]
    A["topk_end"] = first(r"^moe\.uni_masks:1848", r"", A["ffnmix_end"], A["sc_begin"])
    # part0_end = right before shared CTAs wake helpers (step.target_layer:554 s_wait_storecnt at part1-3)
    A["part0_end"] = first(r"^step\.target_layer:554", r"s_wait_storecnt", A["sc_begin"])

    # part1 -> ug_end -> dn_end -> helpnext -> ex2sent -> ex2poll/polled/skip/sum
    A["ug_end"] = first(r"^step\.layer_part:707", r"s_addk_co_i32", A["part1"])
    A["dn_end"] = first(r"^step\.target_layer:598", r"s_and_b32", A["ug_end"])
    A["helpnext"] = first("", r"s_cbranch_scc1", A["dn_end"])
    while not (b - 4 <= c.succ[A["helpnext"]][0] <= b):
        A["helpnext"] = first("", r"s_cbranch_scc1", A["helpnext"] + 1)
    q_p2 = A["helpnext"] + 1
    assert I[q_p2][1] == "v_mov_b32_e32 v1, v0", (n, I[q_p2])
    A["ex2sent"] = first(r"^step\.layer_part:727", r"s_cbranch_scc1", q_p2)
    # Cut before s_cbranch_scc1 while SCC is dead.
    A["ex2sent"] = A["ex2sent"] - 2
    while P[A["ex2sent"]] or I[A["ex2sent"]][1].startswith(("s_cmp", "s_cbranch")):
        A["ex2sent"] -= 1
    # Locate the dominator following push_row and SINK_DONE.
    # Anchor after push_row at step.layer_part:716, before post_loads.
    A["ex2sent"] = first(r"^step\.layer_part:716", r"s_and_b32", q_p2)
    A["ex2poll"] = first(r"^moe\.recv_owner_s:1556", r"s_mov_b32 s\d+, exec_lo", A["ex2sent"])
    A["ex2polled"] = first(r"^device\._stop_mark:756", r"s_cbranch_execnz", A["ex2poll"]) + 1
    k741 = first(r"^step\.layer_part:741", r"s_cmp_lg_u32", A["ex2polled"])
    A["ex2skip"] = max(k for k in range(A["ex2polled"] + 1, k741) if I[k][1].startswith("s_or_b32 exec_lo"))
    A["ex2sum"] = A["ex2skip"] + 1
    assert I[A["ex2polled"]][1].startswith("s_or_b32 exec_lo"), (n, I[A["ex2polled"]])
    assert I[A["ex2skip"]][1].startswith("s_or_b32 exec_lo"), (n, I[A["ex2skip"]])

    # Tail: 16-wave head -> helpout -> head_end (= helpout + 1) -> Markov rounds (mbound = 5)
    A["head_end"] = A["helpout"] + 1
    A["mbound"] = first(r"^markov\.markov_once:119", r"s_cmp_lg_u32 s\d+, 5$", A["head_end"])
    mbound_reg = re.match(r"s_cmp_lg_u32 (s\d+), 5$", I[A["mbound"]][1])[1]
    assert c.succ[A["mbound"] + 1][0] == ex["X"], (n, I[A["mbound"] + 1])
    A["round"] = A["mbound"] + 2
    A["r_local"] = first(r"^markov\.markov_once:150", r"s_and_saveexec", A["round"])
    k154 = first(r"^markov\.markov_once:154", r"s_cbranch_execz", A["r_local"])
    A["r_other"] = c.succ[k154][0]
    A["r_reduced"] = first(r"^markov\.markov_once:166", r"s_and_saveexec", k154)
    A["r_sent"] = first(r"^markov\.markov_once:182", r"s_and_saveexec", A["r_reduced"])
    k182 = first(r"^markov\.markov_once:182", r"s_cbranch_execz", A["r_sent"])
    A["r_polled"] = c.succ[k182][0]
    assert I[A["r_polled"]][1].startswith("s_or_b32 exec_lo"), (n, I[A["r_polled"]])

    # Check dominance of the selected cuts.
    cut = [(hb, hb + 1), (sp, A["part1"])]
    D = set(dominators(c, top, b, cut))
    D2 = set(dominators(c, q_p2, b, []))
    H = set(dominators(c, A["part1"], b, []))
    DM = set(dominators(c, A["head_end"], ex["X"], []))
    DR = set(dominators(c, A["round"], A["mbound"], []))
    DR0 = set(dominators(c, k154 + 1, A["r_other"], []))

    for x in (
        "wqkv_end",
        "c_end",
        "attn_end",
        "mix_end",
        "woa_end",
        "ex1pre",
        "ex1sent",
        "post_end",
        "ffnmix_end",
        "ug_end",
        "dn_end",
    ):
        assert A[x] in D, (n, x, hex(I[A[x]][0]), I[A[x]][1])
    for x in ("ex2sent", "ex2sum"):
        assert A[x] in D2, (n, x, hex(I[A[x]][0]))
    for x in ("ug_end", "dn_end"):
        assert A[x] in H, (n, x)
    assert A["head_end"] in DM and A["round"] in DM, (n, "tail dom")
    assert A["r_local"] in DR and A["r_other"] in DR, (n, "markov dom")
    for x in ("r_reduced", "r_sent", "r_polled"):
        assert A[x] in DR0, (n, x, hex(I[A[x]][0]))

    ex["bound_reg"] = bound_reg
    ex["bound_val"] = 43
    ex["layer_reg"] = layer_reg
    ex["mbound_reg"] = mbound_reg
    addrs = {k: I[v][0] for k, v in A.items()}
    return c, addrs, A, ex


if __name__ == "__main__":
    for r in range(8):
        n = f"draft_r{r}"
        c, a, ix, ex = anchors(n)
        print(
            f"OK {n}: bound={ex['bound_reg']} layer={ex['layer_reg']} mbound={ex['mbound_reg']} exit={hex(ex['Xa'])} tpep_store={hex(ex['tpep_store_a'])}"
        )
        if r == 0:
            for k, v in a.items():
                print(f"   {k:12s} {v:#07x}  {c.I[ix[k]][1]:42s} | {c.src[ix[k]][:55]}")
