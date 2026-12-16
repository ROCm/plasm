"""Portable CPU unit tests for IncrementalPrefixCache and fast JSON helpers in serving/openai_proxy.py."""
from __future__ import annotations

import concurrent.futures
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "serving"))
import openai_proxy as op  # noqa: E402


def _make_word_encoder():
    """Deterministic span-tracking encoder mimicking regex + BPE with digit-group sensitivity."""

    def encode(text: str):
        ids: list[int] = []
        spans: list[tuple[int, int]] = []
        i = 0
        n = len(text)
        while i < n:
            if text[i].isdigit():
                # 3-digit grouping from start of digit run (like GPT-4 \p{N}{1,3})
                j = min(n, i + 3)
                while j > i and not text[i:j].isdigit():
                    j -= 1
                tok = text[i:j]
                ids.append(10000 + (hash(tok) & 0xFFFF))
                spans.append((i, j))
                i = j
            elif text[i].isspace():
                j = i + 1
                while j < n and text[j].isspace():
                    j += 1
                tok = text[i:j]
                ids.append(20000 + (hash(tok) & 0xFFFF))
                spans.append((i, j))
                i = j
            else:
                j = i + 1
                while j < n and not text[j].isspace() and not text[j].isdigit():
                    j += 1
                tok = text[i:j]
                ids.append(30000 + (hash(tok) & 0xFFFF))
                spans.append((i, j))
                i = j

        def t2c(ti: int):
            return spans[ti] if 0 <= ti < len(spans) else None

        def c2t(ci: int):
            lo, hi = 0, len(spans) - 1
            while lo <= hi:
                mid = (lo + hi) // 2
                s, e = spans[mid]
                if ci < s:
                    hi = mid - 1
                elif ci >= e:
                    lo = mid + 1
                else:
                    return mid
            return None

        return ids, t2c, c2t

    return encode


def test_incremental_prefix_cache_exact_grow_shrink_and_adversarial():
    enc = _make_word_encoder()
    cache = op.IncrementalPrefixCache(max_added_len=32, max_entries=8)

    base = "alpha beta gamma delta epsilon 42.\n" * 120
    turns = [
        base,
        base + "turn two extra text 123456 end.\n" * 10,
        base + "turn two extra text 123456 end.\n" * 10 + "turn three!\n" * 8,
        base + "turn two extra text 123456 end.\n" * 5 + "branched!\n",
        base,  # exact repeat
        base + "9" * 350 + " after digits",
        base + "9" * 351 + " after digits",
        base + " " * 260 + "after spaces",
        base + " " * 261 + "after spaces",
    ]
    for i, s in enumerate(turns):
        got = cache.encode(s, enc)
        ref, _, _ = enc(s)
        assert got == ref, f"mismatch on case {i}"
    assert cache.hits_exact >= 1
    assert cache.hits_incremental >= 4


def test_incremental_prefix_cache_thread_safety():
    enc = _make_word_encoder()
    cache = op.IncrementalPrefixCache(max_added_len=16, max_entries=16)
    seeds = [f"session-{k} header " + f"payload-{k} word " * 150 for k in range(4)]
    for s in seeds:
        assert cache.encode(s, enc) == enc(s)[0]

    def worker(k: int):
        cur = seeds[k]
        for step in range(5):
            cur = cur + f" step-{step}-val-{k}" * 8
            assert cache.encode(cur, enc) == enc(cur)[0]

    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        for fut in [pool.submit(worker, k) for k in range(4)]:
            fut.result()


def test_json_helpers_roundtrip():
    obj = {"model": "m", "prompt_token_ids": list(range(1000)), "stream": True, "temperature": 0.0}
    raw = op._json_dumps_bytes(obj)
    assert isinstance(raw, bytes)
    assert op._json_loads(raw) == obj
    assert json.loads(raw.decode("utf-8")) == obj
