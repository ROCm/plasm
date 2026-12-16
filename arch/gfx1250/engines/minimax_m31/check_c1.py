"""Exercise a live MiniMax C1 engine through the shared OpenAI proxy."""

import argparse
import http.client
import json


def request(path, body, expected=200):
    conn = http.client.HTTPConnection("127.0.0.1", port, timeout=90)
    try:
        conn.request("POST", path, json.dumps(body), {"Content-Type": "application/json"})
        r = conn.getresponse()
        data = r.read()
        assert r.status == expected, (r.status, data[:160])
        if body.get("stream") and r.status == 200:
            events = [line[6:] for line in data.splitlines() if line.startswith(b"data: ")]
            assert events[-1] == b"[DONE]"
            chunks = [json.loads(x) for x in events[:-1]]
            return "".join(c["choices"][0]["text"] for c in chunks), chunks[-1]["usage"]
        return json.loads(data)
    finally:
        conn.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=18081)
    parser.add_argument("--long-model", help="Also verify retrieval across sparse attention using this tokenizer")
    args = parser.parse_args()
    port = args.port
    path = "/v1/completions"
    ids = [
        200034,
        200019,
        28463,
        10,
        200020,
        10,
        200019,
        53556,
        10,
        200020,
        10,
        200019,
        3995,
        10,
        3376,
        355,
        275,
        5505,
        300,
        5969,
        63,
        200020,
        10,
        200019,
        1361,
        10,
        200060,
    ]
    request("/flush_cache", {})
    body = {"prompt_token_ids": ids, "max_tokens": 24, "stream": True}
    for hit in (0, len(ids) - 1):
        text, usage = request(path, body)
        assert text == "The capital of France is **Paris**.", (text, usage)
        assert usage["prompt_tokens_details"]["cached_tokens"] == hit
        print(text, usage, flush=True)
    request(path, dict(body, prompt_token_ids=[200064]), 400)
    request(path, dict(body, max_tokens=1048576), 413)
    request(path, dict(body, temperature=0.8), 400)
    _, usage = request(path, dict(body, ignore_eos=True, max_tokens=10))
    assert usage["completion_tokens"] == 10
    query = {"messages": [{"role": "user", "content": "What is the capital of France?"}], "max_tokens": 24}
    chat = request("/v1/chat/completions", query)
    print("Chat usage", chat["usage"], flush=True)
    assert "Paris" in chat["choices"][0]["message"]["content"]
    assert chat["choices"][0]["message"]["content"].startswith("<mm:think>")
    assert chat["usage"]["prompt_tokens"] == 198
    request("/flush_cache", {})
    _, usage = request(path, dict(body, max_tokens=1))
    assert usage["radix_hit_tokens"] == 0
    print("C1 proxy, prefix cache, error propagation, EOS handling and flush passed.")

    if args.long_model:
        from pathlib import Path

        from tokenizers import Tokenizer

        tok = Tokenizer.from_file(str(Path(args.long_model) / "tokenizer.json"))
        # Keep the same chat framing as the short question, including the
        # end-of-thinking marker. Only change the fact near the start.
        filler = "".join(f"Archive entry {i}: routine maintenance complete.\n" for i in range(320))
        for city in ("Boston", "London"):
            message = (
                f"The destination for project Juniper is {city}. Remember this fact.\n"
                + filler
                + "Which city is the destination for project Juniper? Respond with the city name only."
            )
            long_ids = ids[:14] + tok.encode(message, add_special_tokens=False).ids + ids[-6:]
            assert len(long_ids) > 2048
            answer, usage = request(path, dict(body, prompt_token_ids=long_ids))
            print("Retrieval", len(long_ids), city, repr(answer), usage, flush=True)
            assert city in answer
            assert usage["prompt_tokens"] == len(long_ids)
            cached, usage = request(path, dict(body, prompt_token_ids=long_ids))
            assert cached == answer and usage["radix_hit_tokens"] == len(long_ids) - 1
        request("/flush_cache", {})
