# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Build and independently verify Package 3 TP8 ablation cuts (Layer 10 WORK vs SYNC inside the GPU)
across all 8 ranks (r0..r7): 54 cut variants x 8 ranks = 432 cut objects in p3/cuts/.
Uses drain=False on the 48 fine-grained Layer 10 cuts (like Dec 25 Package 6) so exit-stub
s_wait_storecnt does not distort send-vs-poll splits, plus 4 drain=True controls and layers10/11."""

from __future__ import annotations

import json
import sys
from multiprocessing import Pool
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cut2_tp8
import verify_tp8
from anchors_tp8 import anchors
from rankmap_tp8 import Map

OUT = Path("p3/cuts")

# (name, rank0_cuts_spec, helper_mode, stage, class)
# helper_mode: E = help0 (L10), P = park (L10), U = none (helpers join dn_row), N = help0 (L11)
L10_SPEC = [
    ("01_a_polled", "6c14+ 6edc 70cc", "E", "wqkv", "sync"),
    ("02_wqkv_done", "70cc", "E", "wqkv", "layer"),
    ("03_wqkv_cluster", "7124+", "E", "wqkv", "sync"),
    ("04_wqkv_posted", "a_end", "E", "wqkv", "layer"),
    ("05_q_polled", "7f10", "E", "wqb", "sync"),
    ("06_wqb_done", "8cc4", "E", "wqb", "layer"),
    ("07_wqb_posted", "c_end", "P", "wqb", "sync"),
    ("08_attn_polled", "8fac+ d_end", "P", "attn", "sync"),
    ("09_attn_done", "a804 d_end", "P", "attn", "layer"),
    ("10_attn_cluster", "a830+ d_end", "P", "attn", "sync"),
    ("11_attn_posted", "d_end", "P", "attn", "layer"),
    ("12_mix1_done", "mix_end", "P", "mix1", "layer+sync"),
    ("13_woa_polled", "d05c woa_end", "P", "woa", "sync"),
    ("14_woa_done", "d9c8 woa_end", "P", "woa", "layer"),
    ("15_woa_posted", "woa_end", "P", "woa", "sync"),
    ("16_wob_polled", "dd5c ex1pre", "P", "wob", "sync"),
    ("17_wob_done", "ex1pre", "P", "wob", "layer"),
    ("18_ex1_sent", "ex1sent", "P", "ex1", "GPUs"),
    ("19_sink1_polled", "ex1join ex1other f39c+", "P", "ex1", "sync"),
    ("20_ex1_loads", "ex1join ex1other ex1poll", "P", "ex1", "layer"),
    ("21_ex1_polled", "ex1join ex1other ex1polled ex1skip", "P", "ex1", "GPUs"),
    ("22_ex1_sum", "ex1join ex1other ex1sum", "P", "ex1", "layer"),
    ("23_post1_done", "ex1join ex1other 100b4", "P", "post1", "layer"),
    ("24_post1_posted", "ex1other post_end", "P", "post1", "sync"),
    ("25_router_polled", "post_end e8e4+", "P", "router", "sync"),
    ("26_router_done", "post_end", "P", "router", "layer"),
    ("27_ffnmix_done", "ffnmix_end", "P", "ffnmix", "layer+sync"),
    ("28_x8_polled", "11218 11954 11c04 sc_begin", "P", "x8", "sync"),
    ("29_x8_done", "1191c 11954 11c04 sc_begin", "P", "x8", "layer"),
    ("30_x8_posted", "11954 11c04 sc_begin", "P", "x8", "sync"),
    ("31_scores_polled", "11df4 12824 13478 sc_begin", "P", "topk", "sync"),
    ("32_topk_done", "topk_end sc_begin", "P", "topk", "layer+sync"),
    ("33_sh_done", "topk_end 18840 part0_end", "P", "shared", "layer"),
    ("34_mix2_polled", "topk_end 188d4 18ca0 part0_end", "P", "mix2", "sync"),
    ("35_mix2_done", "topk_end 18c58 18ca0 part0_end", "P", "mix2", "layer"),
    ("36_sink2_polled", "topk_end 18d58 part0_end", "P", "sink2", "sync"),
    ("37_sink2_done", "topk_end 191ac part0_end", "P", "sink2", "layer"),
    ("38_shared_posted", "topk_end part0_end", "P", "sink2", "sync"),
    ("39_up_posted", "ug_end", "U", "experts_up", "layer+sync"),
    ("40_mid_polled", "19d3c 1a228 dn_end", "U", "experts_dn", "sync"),
    ("41_shact_polled", "1ac50 1b18c dn_end", "U", "experts_dn", "sync"),
    ("42_dn_done", "dn_end", "U", "experts_dn", "layer"),
    ("43_ex2_sent", "ex2sent", "N", "ex2", "GPUs"),
    ("44_sink2_wait", "1b524 ex2sum", "N", "ex2", "sync"),
    ("45_ex2_loads", "ex2poll ex2sum", "N", "ex2", "layer"),
    ("46_ex2_polled", "ex2polled ex2skip ex2sum", "N", "ex2", "GPUs"),
    ("47_ex2_sum", "ex2sum", "N", "ex2", "layer"),
    ("48_post2_done", "1c658 1c6cc", "N", "post2", "layer"),
]

DRAINED_CONTROLS = {"02_wqkv_done", "06_wqb_done", "18_ex1_sent", "43_ex2_sent"}


def build_rank(r: int):
    c0, _, _, _ = anchors("target_r0")
    n = f"target_r{r}"
    c, a, ix, ex = anchors(n)
    mp = (lambda x: x) if r == 0 else Map(c0, c)

    def pl(x: str) -> int:
        if x in a:
            return a[x]
        if x.endswith("+"):
            p = mp(int(x[:-1], 16))
            return c.I[c.at[p] + 1][0]
        return mp(int(x, 16))

    end = [(a["loopout"], None)]
    H = {
        "E": lambda L: [(a["help0"], L)],
        "P": lambda L: [(a["park"], L)],
        "U": lambda L: [],
        "N": lambda L: [(a["help0"], L + 1)],
    }
    L = 10
    V = {}
    V["layers10"] = {"cuts": end, "bound": 10, "drain": False, "stage": "start", "cls": "start"}
    V["layers11"] = {"cuts": end, "bound": 11, "drain": False, "stage": "post2", "cls": "sync"}
    for name, spec, hm, stage, cls in L10_SPEC:
        cuts = [(pl(x), L) for x in spec.split()] + H[hm](L) + end
        V[f"L10_{name}"] = {"cuts": cuts, "drain": False, "stage": stage, "cls": cls}
        if name in DRAINED_CONTROLS:
            V[f"L10_{name}_dr"] = {"cuts": cuts, "drain": True, "stage": stage, "cls": "drain_ctrl"}

    R = []
    for v, o in V.items():
        out = str(OUT / f"{v}_r{r}")
        rep = cut2_tp8.make(
            n,
            o["cuts"],
            out,
            ex,
            bound=(ix["bound"], o["bound"]) if o.get("bound") else None,
            title=v,
            c=c,
            drain=o["drain"],
            part="target",
        )
        # Verify every conditional cut was actually emitted
        emitted = {ch["at"] for ch in rep["changes"]}
        for addr, lay in rep["cuts"]:
            if lay is not None:
                assert addr in emitted, (out, "missing emitted conditional cut", addr, lay)
        chk = verify_tp8.main(f"orig/{n}.hsaco", out + ".hsaco", rep["segments"], expect_ends=2)
        assert not chk["errors"], (out, chk["errors"])
        if r > 0:
            Path(out + ".s").unlink()
        R.append(dict(rep, drained=o["drain"], stage=o["stage"], cls=o["cls"], check=chk))
    return R


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    with Pool(8) as pool:
        Z = pool.map(build_rank, range(8))
    all_recs = [x for z in Z for x in z]
    Path("p3/cuts.json").write_text(json.dumps(all_recs, indent=1) + "\n")
    lines = []
    for x in Z[0]:
        k = x["check"]
        n = k["counts"]
        dr = "drain" if x["drained"] else "nodr "
        s = (
            f"{x['name']:24s} {dr} {x['stage']:10s} {x['cls']:10s} "
            f"insns {k['instructions'][0]:5d}/{k['instructions'][1]:5d} "
            f"new={sum(y[1] != 's_nop 0' for y in k['new']):2d} off_chg={k['offsets_changed']:3d} "
            f"wmma={n['matrix'][0]:3d}/{n['matrix'][1]:3d} bar={n['barrier'][0]:3d}"
        )
        lines.append(s)
        print(s)
    Path("p3/cuts.txt").write_text("\n".join(lines) + "\n")
    print(f"\nALL {len(all_recs)} P3 CUTS BUILT & VERIFIED (0 errors across all 8 ranks)")
