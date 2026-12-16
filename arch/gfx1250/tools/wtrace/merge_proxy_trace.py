#!/usr/bin/env python3
"""merge_proxy_trace.py - Merge openai_proxy_trace.py CLOCK_MONOTONIC JSONL into plasm_prof_report trace.json.

Aligns proxy request timestamps (req_recv_ns, tokenized_ns, srv_sent_ns, resp_hdr_ns,
first_byte_ns, first_sse_ns, done_ns) to summary.json's meta.t0_monotonic_ns and emits
non-overlapping Chrome Trace Event X/i/M records that pass tools/prof/check_trace_json.py.
"""
import argparse
import json
import sys
from pathlib import Path


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("trace_json", type=Path)
    ap.add_argument("summary_json", type=Path)
    ap.add_argument("proxy_jsonl", type=Path)
    ap.add_argument("-o", "--out", type=Path, required=True)
    args = ap.parse_args()

    trace = json.loads(args.trace_json.read_text())
    summary = json.loads(args.summary_json.read_text())
    t0_ns = int(summary["meta"]["t0_monotonic_ns"])

    evs = list(trace.get("traceEvents", []))
    proxy_pid = 900
    evs.append({"ph": "M", "pid": proxy_pid, "tid": 0, "name": "process_name", "args": {"name": "OpenAI Proxy"}})
    evs.append({"ph": "M", "pid": proxy_pid, "tid": 0, "name": "process_sort_index", "args": {"sort_index": -10}})

    rows = []
    for line in args.proxy_jsonl.read_text().splitlines():
        line = line.strip()
        if not line:
            continue
        rows.append(json.loads(line))

    def to_us(ns):
        return (int(ns) - t0_ns) / 1000.0

    added = 0
    for idx, r in enumerate(rows):
        tid = idx + 1
        req_id = r.get("req_id", f"req-{tid}")
        evs.append({"ph": "M", "pid": proxy_pid, "tid": tid, "name": "thread_name", "args": {"name": req_id}})
        evs.append({"ph": "M", "pid": proxy_pid, "tid": tid, "name": "thread_sort_index", "args": {"sort_index": tid}})

        t_recv = r.get("req_recv_ns")
        t_tok = r.get("tokenized_ns")
        t_sent = r.get("srv_sent_ns")
        t_fb = r.get("first_byte_ns")
        t_fsse = r.get("first_sse_ns")
        t_done = r.get("done_ns")
        meta_args = {
            "req_id": req_id,
            "prompt_tokens": r.get("prompt_tokens", 0),
            "completion_tokens": r.get("completion_tokens", 0),
            "radix_hit_tokens": r.get("radix_hit_tokens", 0),
        }

        # Emit strictly non-overlapping sequential phase slices on this request's tid
        phases = [
            ("proxy_tokenize", t_recv, t_tok),
            ("proxy_send_req", t_tok, t_sent),
            ("proxy_wait_first_byte", t_sent, t_fb),
            ("proxy_first_sse_encode", t_fb, t_fsse),
            ("proxy_stream_rest", t_fsse, t_done),
        ]
        prev_end = None
        for pname, a, b in phases:
            if a is None or b is None:
                continue
            ts = to_us(a)
            te = to_us(b)
            if prev_end is not None and ts < prev_end:
                ts = prev_end
            if te < ts:
                te = ts
            evs.append({
                "ph": "X",
                "cat": "proxy",
                "name": pname,
                "pid": proxy_pid,
                "tid": tid,
                "ts": round(ts, 3),
                "dur": round(te - ts, 3),
                "args": meta_args,
            })
            prev_end = te
            added += 1

        if t_fsse is not None:
            evs.append({
                "ph": "i",
                "s": "t",
                "cat": "proxy",
                "name": "proxy_ttft",
                "pid": proxy_pid,
                "tid": tid,
                "ts": round(to_us(t_fsse), 3),
                "args": meta_args,
            })
            added += 1

    trace["traceEvents"] = evs
    args.out.write_text(json.dumps(trace))
    print(f"MERGED_OK requests={len(rows)} added_events={added} total_events={len(evs)} -> {args.out}")


if __name__ == "__main__":
    main()
