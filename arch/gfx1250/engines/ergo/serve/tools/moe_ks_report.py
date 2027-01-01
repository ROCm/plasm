#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Per step type (kernel stamps, --kstamp ks.bin of tools/agentx_run.sh), ours vs Gluon: stamped step GPU ms and the MoE up / down
GEMM time per layer.   tools/moe_ks_report.py OURS/ks.bin GLUON/ks.bin"""
import os, subprocess, sys, re
T = os.path.join(os.path.dirname(os.path.abspath(__file__)), "kstamp_report.py")
def parse(p):
    out = subprocess.run([sys.executable, T, p, "--top", "60", "--min-steps", "1"], capture_output=True, text=True).stdout
    r = {}; g = None
    for ln in out.splitlines():
        m = re.match(r"== (mixed\s+M<=\d+)\s*: (\d+) steps, mean GPU time per step ([\d.]+) ms", ln)
        if m: g = m.group(1).split()[-1]; r[g] = {"n": int(m.group(2)), "ms": float(m.group(3)), "up": 0, "dn": 0, "rt": 0}; continue
        if not g: continue
        f = ln.split()
        if len(f) >= 5 and f[0] == "router_topk" and len(f) == 5: r[g]["rt"] = float(f[1])
        if len(f) >= 5 and f[1] == "router_topk" and "moe" in f[0]:
            k = "up" if "_up" in f[0] else ("dn" if "_dn" in f[0] else None)
            if k: r[g][k] += float(f[2]) / 63.0
    return r
a, b = parse(sys.argv[1]), parse(sys.argv[2])
key = lambda s: int(s.split("<=")[1])
print(f"{'step':8s} {'steps A/B':>10s} {'step ms A':>9s} {'B':>7s} {'d%':>6s}  {'up us A':>7s} {'B':>6s}  {'dn us A':>7s} {'B':>6s}  (up/dn: us per layer, MoE GEMMs only)")
for g in sorted(set(a) & set(b), key=key):
    x, y = a[g], b[g]
    print(f"{g:8s} {x['n']:4d}/{y['n']:<5d} {x['ms']:9.2f} {y['ms']:7.2f} {100*(x['ms']-y['ms'])/y['ms']:+5.1f}%  {x['up']:7.1f} {y['up']:6.1f}  {x['dn']:7.1f} {y['dn']:6.1f}")
