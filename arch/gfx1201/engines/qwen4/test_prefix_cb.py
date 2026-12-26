#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Exercise retained prefixes over the Qwen4 CB protocol on a GPU."""

import argparse
import os
import struct
import time
from pathlib import Path

from test_hardening_qwen4 import CBClient


class Requests:
    def __init__(self, client):
        self.client = client
        self.rid = 0

    def run(self, ids, cached, limit=16, cancel_on=None, cancel_delay=0, seed=None):
        self.rid += 1
        start = time.monotonic()
        if seed is None:
            self.client.send_add(self.rid, ids, limit)
        else:
            frame = struct.pack("<IIIIffIfQ", 3, self.rid, len(ids), limit, 0.8, 0.9, 40, 0.0, seed)
            self.client.proc.stdin.write(frame + struct.pack(f"<{len(ids)}I", *ids))
            self.client.proc.stdin.flush()
        tokens = []
        reported = None
        ttft = None
        while True:
            fields = self.client.readline().split(":")
            if fields[0] not in ("P", "T", "D"):
                continue
            kind, rid, value = fields
            assert int(rid, 16) == self.rid, fields
            value = int(value, 16)
            if kind == "P":
                assert reported is None and not tokens
                reported = value
            elif kind == "T":
                if not tokens:
                    ttft = time.monotonic() - start
                tokens.append(value)
            elif kind == "D":
                assert value == len(tokens)
                break
            if kind == cancel_on:
                if cancel_delay:
                    time.sleep(cancel_delay)
                self.client.send_cancel(self.rid)
                cancel_on = None
        assert reported == cached, (self.rid, len(ids), reported, cached)
        assert cancel_on is None
        return tokens, ttft

    def forget(self):
        self.client.send_cancel(self.rid)


def parity(requests, ids, chunk, tail):
    def boundary(n):
        return (n - tail) // chunk * chunk

    saved = boundary(len(ids))
    assert saved > 0
    short = ids[: saved + tail]
    branch = ids[: saved + 1] + [321] + ids[saved + 2 :]
    if branch == ids:
        branch[saved + 1] = 123
    lookahead = list(ids)
    lookahead[saved] ^= 1
    early = list(ids)
    early[min(saved - 1, 2047)] ^= 1
    cases = {"base": ids, "shorter": short, "branch": branch, "lookahead": lookahead, "early": early}

    def cold_reference(prompt):
        tokens, _ = requests.run(prompt, 0)
        assert tokens, "parity needs at least the first token"
        requests.forget()
        return tokens

    refs = {name: cold_reference(prompt) for name, prompt in cases.items()}
    turn = ids
    output = refs["base"]
    for name in ("turn2", "turn3"):
        turn = turn + output + ids[-chunk:]
        output = cold_reference(turn)
        cases[name] = turn
        refs[name] = output

    tokens, cold = requests.run(ids, 0)
    assert tokens == refs["base"]
    tokens, warm = requests.run(ids, saved)
    assert tokens == refs["base"]
    print(f"{len(ids)} tokens, {saved} cached, cold {cold:.6f}s, warm {warm:.6f}s, {cold / warm:.2f}x", flush=True)
    for name, expected in [
        ("shorter", saved),
        ("branch", saved),
        ("lookahead", 0),
        ("early", 0),
        ("turn2", saved),
        ("turn3", boundary(len(cases["turn2"]))),
    ]:
        tokens, _ = requests.run(cases[name], expected)
        assert tokens == refs[name], (name, tokens, refs[name])
        if expected == 0:
            requests.forget()
    requests.forget()
    print("Exact generated lengths:", {name: len(tokens) for name, tokens in refs.items()})
    return cold * chunk / len(ids)


def lifecycle(requests, chunk, tail, chunk_seconds):
    def saved(n):
        return max(0, (n - tail) // chunk) * chunk

    p = [300 + i % 97 for i in range(tail + 4 * chunk + 9)]
    b = p[: tail + 2 * chunk + 9]
    b[chunk + tail] += 1
    # Populate both slots with compatible checkpoints using a concurrent ADD.
    earlier = p[: tail + chunk + 9]
    requests.rid += 1
    first = requests.rid
    requests.client.send_add(first, earlier, 1)
    requests.rid += 1
    requests.client.send_add(requests.rid, p, 1)
    pending = {first, requests.rid}
    reports = {}
    while pending:
        fields = requests.client.readline().split(":")
        if fields[0] == "P":
            reports[int(fields[1], 16)] = int(fields[2], 16)
        elif fields[0] == "D":
            pending.remove(int(fields[1], 16))
    assert reports == {first: 0, requests.rid: 0}
    requests.run(p, saved(len(p)), 1)
    requests.run(b, saved(len(earlier)), 1)

    miss = [v + 500 for v in p]
    requests.run(miss, 0, 1)
    # Let prefill start on a multi-chunk suffix before cancelling its warm slot.
    extension = miss + miss[: 2 * chunk]
    aborted, _ = requests.run(extension, saved(len(miss)), 128, cancel_on="P", cancel_delay=chunk_seconds / 2)
    assert not aborted
    requests.run(extension, 0, 128, cancel_on="T")
    requests.run(extension, 0, 1)
    requests.run([], None)
    requests.run([0xFFFFFFFF], None)
    requests.run(extension, saved(len(extension)), 1)

    tiny = [51, 52, 53, 54, 55, 56]
    expected = 0 if tail > 1 else len(tiny)
    cold, _ = requests.run(tiny, 0)
    warm, _ = requests.run(tiny, expected)
    assert cold and cold == warm
    sampled, _ = requests.run(tiny, expected, 1, seed=123)
    requests.forget()
    cold_sample, _ = requests.run(tiny, 0, 1, seed=123)
    assert sampled == cold_sample

    if tail == 1:
        requests.run(tiny + [57], 0, 1)
        edge = [87] * (chunk + 1)
        requests.run(edge, 0, 1)
        cold, _ = requests.run(edge[:-1], 0)
        warm, _ = requests.run(edge[:-1], chunk)
        assert cold and cold == warm

    # Fill every slot with disjoint prefixes, refresh the oldest, then evict.
    prompts = [[i + 1000] * (tail + chunk + 1) for i in range(requests.client.max_slots + 1)]
    size = saved(len(prompts[0]))
    for prompt in prompts[:-1]:
        requests.run(prompt, 0, 1)
    requests.run(prompts[0], size, 1)
    requests.run(prompts[-1], 0, 1)
    requests.run(prompts[0], size, 1)
    requests.run(prompts[1], 0, 1)
    print("Admission, cancellation, empty and invalid input, exact repeats and LRU passed", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine", required=True)
    parser.add_argument("--model-dir", required=True)
    parser.add_argument("--chunk", type=int, default=512, help="prefill build width")
    parser.add_argument("--prompt-ids", type=Path, help="little-endian uint32 token IDs")
    parser.add_argument("--dflash2", action="store_true", help="expect an enabled 2048-token draft window")
    args = parser.parse_args()
    ids = [1500 + i % 267 for i in range(8166)]
    if args.prompt_ids:
        ids = [v for (v,) in struct.iter_unpack("<I", args.prompt_ids.read_bytes())]
    os.environ["PLASM_DFLASH2"] = "1" if args.dflash2 else "0"
    client = CBClient(args.engine, args.model_dir)
    try:
        assert client.max_slots >= 2
        requests = Requests(client)
        tail = 2048 if args.dflash2 else 1
        assert len(ids) + 2 * args.chunk + 48 <= client.max_ctx
        chunk_seconds = parity(requests, ids, args.chunk, tail)
        lifecycle(requests, args.chunk, tail, chunk_seconds)
    finally:
        client.close()


if __name__ == "__main__":
    main()
