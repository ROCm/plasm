# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Build and independently verify Package 4 TP8 ablation cuts (Draft: draft_r0..r7) across all 8 ranks:
  Plan 1 (draft entry + draft L0 in pieces + dlayers1): d_entry, dL0_01_wqkv .. dL0_15_ex2sum, dlayers1
  Plan 2 (whole draft layers + 16-wave head + Markov rounds): dlayers1..3, d_head, d_mk_setup,
         d_mk1_{local,reduced,sent,polled}, d_mk1..4
Every cut draft NOPs the exit tpep=ep+1 store (ex['tpep_store_a']), eliminating the draft tpep exit race
(paired with the 1-line want_ep check in c1_run_tp8)."""

from __future__ import annotations

import json
import sys
from multiprocessing import Pool
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cut4_tp8
import verify_tp8
from anchors_draft_tp8 import anchors

OUT = Path("p4/cuts")


def cases(a: dict, ix: dict, ex: dict) -> dict:
    H0 = [a["help0"], a["part1"]]
    HP = [a["park"], a["part1"]]
    V = {}

    # Plan 1 covers d_entry through dlayers1 with unconditional cuts.
    V["d_entry"] = {"cuts": [(a["loop"], None)], "drain": True}
    # Cut helpers at help0 before either flag poll.
    V["dL0_01_wqkv"] = {"cuts": [(a["wqkv_end"], None)] + [(x, None) for x in H0], "drain": True}
    # After cflag post (dL0_02_wqb..dL0_10_topk_shared): helpers finish hpp2+kvh and cut at park (+part1 guard)
    for v, ms, dr in (
        ("dL0_02_wqb", ["c_end"], True),
        ("dL0_03_attn", ["attn_end"], True),
        ("dL0_04_woa", ["woa_end"], True),
        ("dL0_05_wob", ["ex1pre"], True),
        ("dL0_06_ex1sent", ["ex1sent"], False),
        ("dL0_07_ex1polled", ["ex1other", "ex1polled", "ex1skip", "ex1join"], True),
        ("dL0_08_ex1sum", ["ex1other", "ex1sum", "ex1join"], True),
        ("dL0_09_router", ["post_end"], True),
        ("dL0_10_topk_shared", ["topk_end", "part0_end"], True),
    ):
        V[v] = {"cuts": [(a[m], None) for m in ms] + [(x, None) for x in HP], "drain": dr}
    # Keep the helpers that join dn_row.
    V["dL0_11_experts_up"] = {"cuts": [(a["ug_end"], None)], "drain": True}
    V["dL0_12_experts_dn"] = {"cuts": [(a["dn_end"], None)], "drain": True}
    # EX2: helpers re-aimed at helpnext straight to exit stub
    V["dL0_13_ex2sent"] = {"cuts": [(a["ex2sent"], None)], "aim": [a["helpnext"]], "drain": False}
    V["dL0_14_ex2polled"] = {
        "cuts": [(a["ex2polled"], None), (a["ex2skip"], None), (a["ex2sum"], None)],
        "aim": [a["helpnext"]],
        "drain": True,
    }
    V["dL0_15_ex2sum"] = {"cuts": [(a["ex2sum"], None)], "aim": [a["helpnext"]], "drain": True}

    # ---- Plan 2: whole draft layers (40..42), 16-wave head, Markov rounds 1..5 ----
    V["dlayers1"] = {"cuts": [(a["after"], None)], "bound": (ix["bound"], 41), "drain": True}
    V["dlayers2"] = {"cuts": [(a["after"], None)], "bound": (ix["bound"], 42), "drain": True}
    V["dlayers3"] = {"cuts": [(a["after"], None)], "drain": True}
    # Tail: all 16 waves run head_once_r8_16w_tp8, helpers branch to exit at helpout -> re-aim to .L_stub
    V["d_head"] = {"cuts": [(a["head_end"], None)], "aim": [a["helpout"]], "drain": True}
    V["d_mk_setup"] = {"cuts": [(a["round"], None)], "aim": [a["helpout"]], "drain": True}
    V["d_mk1_local"] = {"cuts": [(a["r_local"], None)], "aim": [a["helpout"]], "drain": True}
    V["d_mk1_reduced"] = {"cuts": [(a["r_reduced"], None), (a["r_other"], None)], "aim": [a["helpout"]], "drain": True}
    V["d_mk1_sent"] = {"cuts": [(a["r_sent"], None), (a["r_other"], None)], "aim": [a["helpout"]], "drain": False}
    V["d_mk1_polled"] = {"cuts": [(a["r_polled"], None), (a["r_other"], None)], "aim": [a["helpout"]], "drain": True}
    # For K rounds, set mbound to K and retarget the following branch to .L_stub.
    mb_br = a["mbound"] + 4  # s_cmp_lg_u32 is 4 bytes -> mbound+1 insn is at a["mbound"]+4
    for k in (1, 2, 3, 4):
        V[f"d_mk{k}"] = {
            "cuts": [],
            "bound": ((ix["mbound"], ex["mbound_reg"], 5), k),
            "aim": [a["helpout"], mb_br],
            "drain": True,
        }
    return V


def build_rank(r: int):
    n = f"draft_r{r}"
    c, a, ix, ex = anchors(n)
    assert c.I[ix["mbound"] + 1][0] == a["mbound"] + 4, (n, hex(c.I[ix["mbound"] + 1][0]), hex(a["mbound"] + 4))
    R = []
    for v, o in cases(a, ix, ex).items():
        out = str(OUT / f"{v}_r{r}")
        rep = cut4_tp8.make(
            n,
            o["cuts"],
            out,
            ex,
            bound=o.get("bound"),
            aim=o.get("aim", ()),
            nop=(ex["tpep_store_a"],),
            title=v,
            c=c,
            drain=o["drain"],
            part="draft",
        )
        chk = verify_tp8.main(f"orig/{n}.hsaco", out + ".hsaco", rep["segments"], expect_ends=2)
        assert not chk["errors"], (out, chk["errors"])
        if r > 0:
            Path(out + ".s").unlink()
        R.append(dict(rep, drained=o["drain"], tpep_nop=hex(ex["tpep_store_a"]), check=chk))
    return R


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    with Pool(8) as pool:
        Z = pool.map(build_rank, range(8))
    all_recs = [x for z in Z for x in z]
    Path("p4/cuts.json").write_text(json.dumps(all_recs, indent=1) + "\n")
    lines = []
    for x in Z[0]:
        k = x["check"]
        n = k["counts"]
        dr = "drain" if x["drained"] else "nodr "
        s = (
            f"{x['name']:24s} {dr} insns {k['instructions'][0]:5d}/{k['instructions'][1]:5d} "
            f"new={sum(y[1] != 's_nop 0' for y in k['new']):2d} off_chg={k['offsets_changed']:3d} "
            f"wmma={n['matrix'][0]:3d}/{n['matrix'][1]:3d} gload={n['global load'][0]:4d} "
            f"gstore={n['global store'][0]:3d} bar={n['barrier'][0]:3d}"
        )
        lines.append(s)
        print(s)
    Path("p4/cuts.txt").write_text("\n".join(lines) + "\n")
    print(f"\nALL {len(all_recs)} P4 DRAFT CUTS BUILT & VERIFIED (0 errors across all 8 ranks)")
