#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Summarise AgentX runs (client/profile_export_aiperf.json): total tok/s, p90 interactivity (aiperf
output_token_throughput_per_user p90), decode / prefill per user, TTFT, request latency, ITL; with --vs, ours vs Gluon deltas.

    tools/moe_ab_report.py RUN_DIR ...
    tools/moe_ab_report.py --vs OURS_DIR GLUON_DIR [OURS_DIR GLUON_DIR ...]
"""
import json, os, sys

K = [("effective_total_throughput", "avg", "total tok/s"), ("output_token_throughput_per_user", "p90", "p90 interactivity"),
     ("effective_decode_throughput_per_user", "avg", "decode/user"), ("effective_prefill_throughput_per_user", "avg", "prefill/user"),
     ("time_to_first_token", "avg", "TTFT ms"), ("request_latency", "avg", "req lat ms"), ("inter_token_latency", "avg", "ITL ms"),
     ("request_count", "avg", "requests"), ("error_request_count", "avg", "errors")]


def load(d):
    j = json.load(open(os.path.join(d, "client/profile_export_aiperf.json")))
    return {n: (j.get(k) or {}).get(s) for k, s, n in K}


def main(argv):
    if argv and argv[0] == "--vs":
        p = argv[1:]
        for o, g in zip(p[::2], p[1::2]):
            a, b = load(o), load(g)
            print(f"{os.path.basename(o.rstrip('/'))} vs {os.path.basename(g.rstrip('/'))}:")
            for _, _, n in K:
                x, y = a[n], b[n]
                if x is None or y is None:
                    print(f"  {n:18s} {x} / {y}")
                else:
                    print(f"  {n:18s} {x:14,.2f} / {y:14,.2f}  ({100 * (x - y) / y:+.2f}%)" if y else f"  {n:18s} {x} / {y}")
        return
    for d in argv:
        r = load(d)
        print(os.path.basename(d.rstrip("/")) + ": " + " | ".join(f"{n} {v:,.2f}" if v is not None else f"{n} -" for n, v in r.items()))


if __name__ == "__main__":
    main(sys.argv[1:])
