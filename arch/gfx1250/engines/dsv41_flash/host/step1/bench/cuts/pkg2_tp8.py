# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Build and independently verify Package 2 TP8 ablation cuts across all 8 ranks (r0..r7):
  Plan 1 (index half-window L2, L8, L14):    layers2/3, L2_{wqb,score,index,attn}, layers8/9, L8_{wqb,index,attn}, layers14/15, L14_{wqb,index,attn}
  Plan 2 (index full-window L20, L24, L36):  layers20/21, L20_{wqb,score,index,attn}, layers24/25, L24_{wqb,index,attn}, layers36/37, L36_{wqb,index,attn}
  Plan 3 (entry breakdown + Engram L13):     e_{state,front,look,polled,engram,all}, layers12, layers13, L13_ex2sum, layers14
  Plan 4 (tail: head, draft_ctx, sampling):  layers40, head, t_ctx_{proj,norm}, t_ctx, t_s_{x0pre,x0,p4,end}, t_both
Kept code is byte-identical to orig/target_r{0..7}.hsaco; removed code is s_code_end filler."""

from __future__ import annotations

import json
import sys
from multiprocessing import Pool
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cut2_tp8
import verify_tp8
from anchors_p2_tp8 import anchors

OUT = Path("p2/cuts")


def cases(c, a: dict, ix: dict) -> dict:
    I = c.I
    idx_only = [(addr, None) for addr in a["idx_only"]]
    end = [(a["loopout"], None)]
    H0, H1 = ["help0"], ["park"]
    V = {}

    def lay(L, main, helper, hl=None):
        return {"cuts": [(a[m], L) for m in main] + [(a[h], L if hl is None else hl) for h in helper] + end}

    # ---- Whole layer brackets ----
    for n in (2, 3, 8, 9, 12, 13, 14, 15, 20, 21, 24, 25, 36, 37, 40):
        V[f"layers{n}"] = {"cuts": end + (idx_only if n <= 2 else []), "bound": n if n != 40 else None}

    # ---- Index layers 2, 8, 14, 20, 24, 36 ----
    for L in (2, 8, 14, 20, 24, 36):
        V[f"L{L}_wqb"] = lay(L, ["c_end"], H1)
        V[f"L{L}_index"] = lay(L, ["d_begin"], H1)
        V[f"L{L}_attn"] = lay(L, ["d_end"], H1)
    # Extra score vs select split on L2 (half-window compressor) and L20 (full-window candidate)
    for L in (2, 20):
        V[f"L{L}_score"] = lay(L, ["score_end", "d_begin"], H1)

    # ---- Engram Layer 13 post-EX2 gate bracket ----
    V["L13_ex2sum"] = lay(13, ["ex2sum"], H0, 14)

    # ---- Entry breakdown (block_state, front, Engram lookup/poll/kv) ----
    out = a["e_out"]
    noeng = [I[ix["e_eng"] + i][0] for i in range(4)]
    nofront = [(a["e_front"], a["e_join"])]
    V["e_state"] = {"cuts": [(a["loop"], None)], "nop": noeng, "goto": nofront}
    V["e_front"] = {"cuts": [(a["loop"], None)], "nop": noeng}
    V["e_look"] = {"cuts": [(a["loop"], None)], "goto": nofront + [(a["e_look"], out)]}
    V["e_polled"] = {
        "cuts": [(a["loop"], None)],
        "goto": nofront + [(I[ix["e_polled"] + 1][0], out), (a["e_kvbr"], out)],
    }
    V["e_engram"] = {"cuts": [(a["loop"], None)], "goto": nofront}
    V["e_all"] = {"cuts": [(a["loop"], None)]}

    # ---- Tail: 16-wave head, draft_ctx (CTAs 96..255), sampling (CTAs 0..95) ----
    V["head"] = {"cuts": [(a["head_end"], None)], "aim": [a["helpout"]]}
    for v, m in (("t_ctx_proj", "ctx_hnorm"), ("t_ctx_norm", "ctx_wkv"), ("t_ctx", "ctx_end")):
        V[v] = {"cuts": [(a["t_samp"], None), (a[m], None)], "aim": [a["helpout"], a["t_ctxbr"]]}
    for v, m in (("t_s_x0pre", "s_x0"), ("t_s_x0", "s_x0done"), ("t_s_p4", "s_p4"), ("t_s_end", "s_end")):
        V[v] = {"cuts": [(a[m], None), (a["t_ctx"], None)], "aim": [a["helpout"]]}
    V["t_both"] = {"cuts": [(a["s_end"], None), (a["ctx_end"], None)], "aim": [a["helpout"], a["t_ctxbr"]]}
    return V


def build_rank(r: int):
    n = f"target_r{r}"
    c, a, ix, ex = anchors(n)
    R = []
    for v, o in cases(c, a, ix).items():
        out = str(OUT / f"{v}_r{r}")
        rep = cut2_tp8.make(
            n,
            o["cuts"],
            out,
            ex,
            bound=(ix["bound"], o["bound"]) if o.get("bound") else None,
            aim=o.get("aim", ()),
            goto=o.get("goto", ()),
            nop=o.get("nop", ()),
            title=v,
            c=c,
            part="target",
        )
        chk = verify_tp8.main(f"orig/{n}.hsaco", out + ".hsaco", rep["segments"], expect_ends=2)
        assert not chk["errors"], (out, chk["errors"])
        if r > 0:
            Path(out + ".s").unlink()
        R.append(
            dict(
                rep,
                anchors={k: (hex(x) if isinstance(x, int) else [hex(u) for u in x]) for k, x in a.items()}
                if v == "layers2"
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
    Path("p2/cuts.json").write_text(json.dumps(all_recs, indent=1) + "\n")
    lines = []
    for x in Z[0]:
        k = x["check"]
        n = k["counts"]
        s = (
            f"{x['name']:20s} insns {k['instructions'][0]:5d}/{k['instructions'][1]:5d} "
            f"new={sum(y[1] != 's_nop 0' for y in k['new']):2d} off_chg={k['offsets_changed']:3d} "
            f"wmma={n['matrix'][0]:3d}/{n['matrix'][1]:3d} gload={n['global load'][0]:4d} "
            f"gstore={n['global store'][0]:3d} bar={n['barrier'][0]:3d} "
            f"sys_st={n['to other GPUs or shared (SCOPE_SYS store)'][0]:3d}"
        )
        lines.append(s)
        print(s)
    Path("p2/cuts.txt").write_text("\n".join(lines) + "\n")
    print(f"\nALL {len(all_recs)} P2 CUTS BUILT & VERIFIED (0 errors across all 8 ranks)")
