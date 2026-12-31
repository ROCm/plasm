# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Build and independently verify Package 1 TP8 ablation cuts across all 8 ranks (r0..r7):
  Plan 1 (L0 + whole layers): entry, l0_ex1pre, l0_ex1sent, l0_ex1sum, layers1, layers2, layers3, layers4
  Plan 2 (plain layer 10):    layers10, L10_01_wqkv .. L10_14_ex2sum, layers11
Kept code is byte-identical to orig/target_r{0..7}.hsaco; removed code is s_code_end filler."""

from __future__ import annotations

import json
import sys
from multiprocessing import Pool
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cut_tp8
import verify_tp8
from anchors_tp8 import anchors

OUT = Path("p1/cuts")


def cases(a: dict) -> dict:
    # Only guard the 4 index-layer-only branches (lflags & 8 == 0 on L0 and L1).
    # Keep idx2 for the ENG_ENTRY check (bit 9) on the first layer.
    idx_only = [(addr, None) for addr in a["idx_only"]]
    end = [(a["loopout"], None)]
    H0, H1 = ["help0"], ["park"]
    V = {}

    # ---- Plan 1: entry, L0 around EX1, whole layers 1..4 ----
    V["entry"] = {"cuts": [(a["loop"], None)]}
    V["l0_ex1pre"] = {"cuts": [(a["park"], None), (a["part1"], None), (a["ex1pre"], None)] + idx_only}
    V["l0_ex1sent"] = {"cuts": [(a["park"], None), (a["part1"], None), (a["ex1sent"], None)] + idx_only}
    V["l0_ex1sum"] = {
        "cuts": [
            (a["park"], None),
            (a["part1"], None),
            (a["ex1other"], None),
            (a["ex1sum"], None),
            (a["ex1join"], None),
        ]
        + idx_only
    }
    V["layers1"] = {"cuts": end + idx_only, "bound": 1}
    V["layers2"] = {"cuts": end + idx_only, "bound": 2}
    V["layers3"] = {"cuts": end, "bound": 3}
    V["layers4"] = {"cuts": end, "bound": 4}

    # ---- Plan 2: plain layer 10 in pieces (layers10 .. layers11) ----
    V["layers10"] = {"cuts": end, "bound": 10}
    V["layers11"] = {"cuts": end, "bound": 11}

    def lay(L, main, helper, hl=None):
        return {"cuts": [(a[m], L) for m in main] + [(a[h], L if hl is None else hl) for h in helper] + end}

    L = 10
    for v, m, h, hl in (
        ("01_wqkv", ["a_end"], H0, None),
        ("02_wqb_kv", ["c_end"], H1, None),
        ("03_attn", ["d_end"], H1, None),
        ("04_woa", ["woa_end"], H1, None),
        ("05_wob", ["ex1pre"], H1, None),
        ("06_ex1sent", ["ex1sent"], H1, None),
        ("07_ex1polled", ["ex1other", "ex1polled", "ex1skip"], H1, None),
        ("08_ex1sum", ["ex1other", "ex1sum"], H1, None),
        ("09_router", ["topk_end", "sc_begin"], H1, None),
        ("10_experts_up", ["ug_end"], [], None),
        ("11_experts_dn", ["dn_end"], [], None),
        ("12_ex2sent", ["ex2sent"], H0, L + 1),
        ("13_ex2polled", ["ex2polled", "ex2skip", "ex2sum"], H0, L + 1),
        ("14_ex2sum", ["ex2sum"], H0, L + 1),
    ):
        V[f"L10_{v}"] = lay(L, m, h, hl)
    return V


def build_rank(r: int):
    n = f"target_r{r}"
    c, a, ix, ex = anchors(n)
    R = []
    for v, o in cases(a).items():
        out = str(OUT / f"{v}_r{r}")
        rep = cut_tp8.make(
            n,
            o["cuts"],
            out,
            ex,
            bound=(ix["bound"], o["bound"]) if o.get("bound") else None,
            aim=o.get("aim", ()),
            title=v,
            c=c,
        )
        chk = verify_tp8.main(f"orig/{n}.hsaco", out + ".hsaco", rep["segments"], expect_ends=2)
        assert not chk["errors"], (out, chk["errors"])
        # Keep .s for r0 only to stay lean on disk
        if r > 0:
            Path(out + ".s").unlink()
        R.append(
            dict(
                rep,
                anchors={k: (hex(x) if isinstance(x, int) else [hex(u) for u in x]) for k, x in a.items()}
                if v == "layers1"
                else None,
                check=chk,
            )
        )
    return R


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    with Pool(8) as pool:
        Z = pool.map(build_rank, range(8))
    all_recs = [x for z in Z for x in z]
    Path("p1/cuts.json").write_text(json.dumps(all_recs, indent=1) + "\n")
    lines = []
    for x in Z[0]:
        k = x["check"]
        n = k["counts"]
        s = (
            f"{x['name']:20s} insns {k['instructions'][0]:5d}/{k['instructions'][1]:5d} "
            f"new={sum(y[1] != 's_nop 0' for y in k['new']):2d} off_chg={k['offsets_changed']:2d} "
            f"wmma={n['matrix'][0]:3d}/{n['matrix'][1]:3d} gload={n['global load'][0]:4d} "
            f"gstore={n['global store'][0]:3d} bar={n['barrier'][0]:3d} "
            f"sys_st={n['to other GPUs or shared (SCOPE_SYS store)'][0]:3d}"
        )
        lines.append(s)
        print(s)
    Path("p1/cuts.txt").write_text("\n".join(lines) + "\n")
    print(f"\nALL {len(all_recs)} CUTS BUILT & VERIFIED (0 errors across all 8 ranks)")
