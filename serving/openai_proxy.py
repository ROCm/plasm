#!/usr/bin/env python3
"""
OpenAI-compatible BPE + chat_template proxy for plasm-serve.

Fronts plasm-serve (default http://127.0.0.1:18080) with HuggingFace byte-level BPE
tokenization (`tokenizer.json`), special-token handling, Jinja2 chat template rendering
(`chat_template.jinja` or `tokenizer_config.json`), incremental UTF-8 streaming decode,
EOS stopping, and OpenAI `/v1/chat/completions` + `/v1/completions` compatibility.
"""

import argparse
import codecs
import datetime
import functools
import http.client
import json
import os
import re
import time
import urllib.parse
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import jinja2


def _load_json_opt(path: str):
    if not os.path.isfile(path):
        return {}
    with open(path, "r", encoding="utf-8") as f:
        return json.load(f)


def _extract_tok_str(val):
    if isinstance(val, str):
        return val
    if isinstance(val, dict):
        return val.get("content")
    return None


class BPETokenizer:
    def __init__(self, model_dir: str):
        tok_path = os.path.join(model_dir, "tokenizer.json")
        with open(tok_path, "r", encoding="utf-8") as f:
            data = json.load(f)

        self.vocab = data["model"]["vocab"]
        self.id_to_tok = {idx: tok for tok, idx in self.vocab.items()}
        self.added_special = {}
        self.added_ids = {}
        # Added tokens can carry visible content, e.g. MiniMax <mm:think>.
        # Only IDs marked special should be dropped during decoding.
        self.special_ids = set()
        for item in data.get("added_tokens", []):
            content = item["content"]
            tid = item["id"]
            self.added_special[content] = tid
            self.added_ids[tid] = content
            if item.get("special", True):
                self.special_ids.add(tid)
            self.id_to_tok[tid] = content

        merges = data["model"]["merges"]
        self.ranks = {tuple(m.split() if isinstance(m, str) else m): i for i, m in enumerate(merges)}

        bs = (
            list(range(ord("!"), ord("~") + 1))
            + list(range(ord("¡"), ord("¬") + 1))
            + list(range(ord("®"), ord("ÿ") + 1))
        )
        cs = bs[:]
        n = 0
        for b in range(256):
            if b not in bs:
                bs.append(b)
                cs.append(256 + n)
                n += 1
        self.b2u = dict(zip(bs, [chr(c) for c in cs]))
        self.u2b = {chr(c): b for b, c in zip(bs, cs)}

        # Pre-compute bytes for every vocab ID for O(1) streaming decode
        self.id_to_bytes = {}
        for tid, tok in self.id_to_tok.items():
            if tid in self.added_ids:
                self.id_to_bytes[tid] = tok.encode("utf-8")
            else:
                try:
                    self.id_to_bytes[tid] = bytes(self.u2b[ch] for ch in tok)
                except KeyError:
                    self.id_to_bytes[tid] = tok.encode("utf-8")

        # Regex for splitting special tokens first (longest-first)
        if self.added_special:
            sp_sorted = sorted(self.added_special.keys(), key=len, reverse=True)
            self.special_re = re.compile("(" + "|".join(re.escape(s) for s in sp_sorted) + ")")
        else:
            self.special_re = None

        # Pre-tokenizer regex (approximate tiktoken / GPT-4 / Llama3 splitting)
        self.word_re = re.compile(r"\s+\S+|\S+|\s+")

        # Load BOS/EOS metadata from generation_config.json / tokenizer_config.json / config.json
        gcfg = _load_json_opt(os.path.join(model_dir, "generation_config.json"))
        tcfg = _load_json_opt(os.path.join(model_dir, "tokenizer_config.json"))
        mcfg = _load_json_opt(os.path.join(model_dir, "config.json"))

        self.bos_token = _extract_tok_str(tcfg.get("bos_token"))
        self.eos_token = _extract_tok_str(tcfg.get("eos_token"))

        bos_id = gcfg.get("bos_token_id")
        if bos_id is None:
            bos_id = mcfg.get("bos_token_id")
        if bos_id is None and self.bos_token is not None:
            bos_id = self.added_special.get(self.bos_token, self.vocab.get(self.bos_token))
        self.bos_id = int(bos_id) if bos_id is not None else None
        if self.bos_token is None and self.bos_id is not None:
            self.bos_token = self.id_to_tok.get(self.bos_id)

        eos = gcfg.get("eos_token_id")
        if eos is None:
            eos = mcfg.get("eos_token_id")
        if eos is None and self.eos_token is not None:
            eid = self.added_special.get(self.eos_token, self.vocab.get(self.eos_token))
            eos = [eid] if eid is not None else []
        if eos is None:
            eos = []
        self.eos_ids = {int(x) for x in (eos if isinstance(eos, list) else [eos])}
        if self.eos_token is None and self.eos_ids:
            self.eos_token = self.id_to_tok.get(min(self.eos_ids))

        # Load chat template from chat_template.jinja or tokenizer_config.json
        tpl_src = None
        jinja_path = os.path.join(model_dir, "chat_template.jinja")
        if os.path.isfile(jinja_path):
            with open(jinja_path, "r", encoding="utf-8") as f:
                tpl_src = f.read()
        elif isinstance(tcfg.get("chat_template"), str):
            tpl_src = tcfg["chat_template"]

        if tpl_src is not None:
            # Strip HF training-only {% generation %}...{% endgeneration %} tags
            tpl_src = re.sub(r"\{%-?\s*(?:end)?generation\s*-?%\}", "", tpl_src)
            env = jinja2.Environment(
                trim_blocks=False,
                lstrip_blocks=False,
                extensions=["jinja2.ext.loopcontrols"],
            )
            env.globals["raise_exception"] = self._raise_exc
            env.globals["strftime_now"] = lambda fmt: datetime.datetime.now(datetime.timezone.utc).strftime(fmt)
            self.chat_tpl = env.from_string(tpl_src)
        else:
            self.chat_tpl = None

    @staticmethod
    def _raise_exc(msg):
        raise ValueError(msg)

    @functools.lru_cache(maxsize=262144)  # noqa: B019 - one tokenizer per process: the cache is the point
    def _bpe_word(self, wb: bytes):
        toks = [self.b2u[b] for b in wb]
        ranks = self.ranks
        while len(toks) >= 2:
            best = None
            best_r = 10**9
            for i in range(len(toks) - 1):
                r = ranks.get((toks[i], toks[i + 1]))
                if r is not None and r < best_r:
                    best_r = r
                    best = (toks[i], toks[i + 1])
            if best is None:
                break
            a, b = best
            out = []
            i = 0
            n = len(toks)
            while i < n:
                if i < n - 1 and toks[i] == a and toks[i + 1] == b:
                    out.append(a + b)
                    i += 2
                else:
                    out.append(toks[i])
                    i += 1
            toks = out
        return tuple(self.vocab[t] for t in toks)

    def encode(self, text: str, add_bos: bool = False):
        ids = [self.bos_id] if (add_bos and self.bos_id is not None) else []
        if not text:
            return ids
        parts = self.special_re.split(text) if self.special_re else [text]
        for p in parts:
            if not p:
                continue
            sp_id = self.added_special.get(p)
            if sp_id is not None:
                ids.append(sp_id)
            else:
                for m in self.word_re.finditer(p):
                    ids.extend(self._bpe_word(m.group(0).encode("utf-8")))
        return ids

    def decode_ids(self, ids):
        buf = bytearray()
        for tid in ids:
            if tid in self.special_ids:
                continue
            b = self.id_to_bytes.get(tid)
            if b:
                buf.extend(b)
        return buf.decode("utf-8", errors="replace")

    def render_chat(self, messages, tools=None, add_generation_prompt=True, reasoning_effort="medium"):
        if self.chat_tpl is None:
            raise ValueError("Model directory has no chat_template.jinja or tokenizer_config.json chat_template")
        # Deserialize JSON string tool_call arguments if needed by chat template
        norm_msgs = []
        for m in messages:
            mc = dict(m)
            if "tool_calls" in mc and isinstance(mc["tool_calls"], list):
                tcs = []
                for tc in mc["tool_calls"]:
                    tcc = dict(tc)
                    fn = dict(tcc.get("function", {}))
                    if isinstance(fn.get("arguments"), str):
                        try:
                            fn["arguments"] = json.loads(fn["arguments"])
                        except Exception:  # noqa: BLE001 - any malformed arguments fall back to {}
                            fn["arguments"] = {}
                    tcc["function"] = fn
                    tcs.append(tcc)
                mc["tool_calls"] = tcs
            norm_msgs.append(mc)
        return self.chat_tpl.render(
            messages=norm_msgs,
            tools=tools,
            add_generation_prompt=add_generation_prompt,
            reasoning_effort=reasoning_effort,
            bos_token=self.bos_token or "",
            eos_token=self.eos_token or "",
        )


class CheckpointTokenizer(BPETokenizer):
    """Use the local HF template and exact pre-tokenizer for byte-level BPE models."""

    def __init__(self, model_dir):
        from transformers import AutoTokenizer

        super().__init__(model_dir)
        self.hf = AutoTokenizer.from_pretrained(model_dir, local_files_only=True, trust_remote_code=False)

    def encode(self, text, add_bos=False):
        ids = self.hf.encode(text, add_special_tokens=False)
        if add_bos and self.bos_id is not None and ids[:1] != [self.bos_id]:
            ids.insert(0, self.bos_id)
        return ids

    def chat_ids(self, request):
        # A template may put a document marker before BOS. Never add another BOS.
        options = {k: request[k] for k in ("tools", "reasoning_effort") if k in request}
        return self.hf.apply_chat_template(
            request.get("messages", []),
            add_generation_prompt=request.get("add_generation_prompt", True),
            tokenize=True,
            return_dict=False,
            **options,
        )


class ProxyServer(ThreadingHTTPServer):
    request_queue_size = 256
    daemon_threads = True
    allow_reuse_address = True

    def __init__(
        self,
        addr,
        handler_cls,
        tok: BPETokenizer,
        model_name: str,
        backend_host: str,
        backend_port: int,
        backend_timeout: int = 1800,
    ):
        super().__init__(addr, handler_cls)
        self.tok = tok
        self.model_name = model_name
        self.backend_host = backend_host
        self.backend_port = backend_port
        self.backend_timeout = backend_timeout


class ProxyHandler(BaseHTTPRequestHandler):
    disable_nagle_algorithm = True  # Send each SSE token without waiting for a delayed ACK.
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt, *args):
        pass

    def _send_json(self, code, obj, extra_headers=None):
        raw = json.dumps(obj).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(raw)))
        if extra_headers:
            for k, v in extra_headers.items():
                self.send_header(k, v)
        self.end_headers()
        self.wfile.write(raw)

    def _passthrough(self, method):
        clen = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(clen) if clen > 0 else b""
        conn = http.client.HTTPConnection(self.server.backend_host, self.server.backend_port, timeout=120)
        try:
            conn.request(method, self.path, body=body, headers={"Content-Type": "application/json"})
            resp = conn.getresponse()
            data = resp.read()
            self.send_response(resp.status)
            self.send_header("Content-Type", resp.getheader("Content-Type", "application/json"))
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
        finally:
            conn.close()

    def do_GET(self):
        if self.path.startswith("/v1/models"):
            self._send_json(
                200,
                {
                    "object": "list",
                    "data": [
                        {
                            "id": self.server.model_name,
                            "object": "model",
                            "created": int(time.time()),
                            "owned_by": "amd-plasm",
                        }
                    ],
                },
            )
            return
        self._passthrough("GET")

    def do_POST(self):
        path = urllib.parse.urlparse(self.path).path
        if path in ("/flush_cache", "/shutdown"):
            self._passthrough("POST")
            return
        if path not in ("/v1/completions", "/v1/chat/completions"):
            self._send_json(404, {"error": f"Unknown endpoint {path}"})
            return

        is_chat = path == "/v1/chat/completions"
        clen = int(self.headers.get("Content-Length", "0"))
        req_obj = json.loads(self.rfile.read(clen).decode("utf-8"))

        tok = self.server.tok
        model = req_obj.get("model", self.server.model_name)
        max_tokens = int(req_obj.get("max_tokens") or req_obj.get("max_completion_tokens") or 256)
        stream = bool(req_obj.get("stream", False))
        ignore_eos = bool(req_obj.get("ignore_eos", False))
        temperature = float(req_obj.get("temperature", 0.0))

        # Encode prompt -> BPE token IDs
        if req_obj.get("prompt_token_ids"):
            prompt_ids = [int(x) for x in req_obj["prompt_token_ids"]]
        elif is_chat and isinstance(tok, CheckpointTokenizer):
            try:
                prompt_ids = tok.chat_ids(req_obj)
            except (ValueError, TypeError, jinja2.TemplateError) as e:
                self._send_json(400, {"error": str(e)})
                return
        elif is_chat:
            try:
                rendered = tok.render_chat(
                    req_obj.get("messages", []),
                    tools=req_obj.get("tools"),
                    add_generation_prompt=req_obj.get("add_generation_prompt", True),
                    reasoning_effort=req_obj.get("reasoning_effort", "medium"),
                )
            except ValueError as e:
                self._send_json(400, {"error": str(e)})
                return
            has_bos = bool(tok.bos_token and rendered.startswith(tok.bos_token))
            prompt_ids = tok.encode(rendered, add_bos=(not has_bos))
        else:
            prompt = req_obj.get("prompt", "")
            if isinstance(prompt, list):
                prompt = prompt[0] if prompt else ""
            prompt_ids = tok.encode(str(prompt), add_bos=True)

        be_body = json.dumps(
            {
                "model": model,
                "prompt_token_ids": prompt_ids,
                "max_tokens": max_tokens,
                "stream": True,
                "ignore_eos": ignore_eos,
                "temperature": temperature,
            }
        ).encode("utf-8")

        conn = http.client.HTTPConnection(
            self.server.backend_host, self.server.backend_port, timeout=self.server.backend_timeout
        )
        try:
            conn.request("POST", "/v1/completions", body=be_body, headers={"Content-Type": "application/json"})
            resp = conn.getresponse()
            if resp.status != 200:
                # Surface admission failures before sending a successful SSE header.
                body = resp.read()
                self.send_response(resp.status)
                self.send_header("Content-Type", resp.getheader("Content-Type", "application/json"))
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)
                return
            radix_hits = int(resp.getheader("X-Plasm-Radix-Hit-Tokens") or "0")
            req_id = ("chatcmpl-" if is_chat else "cmpl-") + uuid.uuid4().hex[:16]
            created = int(time.time())

            if stream:
                self.send_response(200)
                self.send_header("Content-Type", "text/event-stream")
                self.send_header("Cache-Control", "no-cache")
                self.send_header("X-Plasm-Radix-Hit-Tokens", str(radix_hits))
                self.send_header("Transfer-Encoding", "chunked")
                self.end_headers()

                def send_sse(payload_str: str):
                    chunk = f"data: {payload_str}\n\n".encode()
                    self.wfile.write(f"{len(chunk):x}\r\n".encode("ascii") + chunk + b"\r\n")
                    self.wfile.flush()

                utf8_dec = codecs.getincrementaldecoder("utf-8")("replace")
                comp_toks = 0
                finish_reason = "length"
                first_chunk = True

                while True:
                    raw = resp.readline()
                    if not raw:
                        break
                    line = raw.decode("utf-8", errors="ignore").strip()
                    if not line.startswith("data: "):
                        continue
                    pl = line[6:]
                    if pl == "[DONE]":
                        break
                    obj = json.loads(pl)
                    txt = obj.get("choices", [{}])[0].get("text", "").strip()
                    if not txt:
                        continue
                    hit_eos = False
                    step_bytes = bytearray()
                    for tok_s in txt.split():
                        try:
                            tid = int(tok_s)
                        except ValueError:
                            continue
                        if not ignore_eos and tid in tok.eos_ids:
                            finish_reason = "stop"
                            hit_eos = True
                            break
                        comp_toks += 1
                        if tid not in tok.special_ids:
                            b = tok.id_to_bytes.get(tid)
                            if b:
                                step_bytes.extend(b)
                    piece = utf8_dec.decode(bytes(step_bytes), final=hit_eos) if step_bytes or hit_eos else ""
                    if piece or first_chunk:
                        first_chunk = False
                        if is_chat:
                            delta = (
                                {"role": "assistant", "content": piece}
                                if comp_toks <= 8 and not piece
                                else {"content": piece}
                            )
                            chunk_obj = {
                                "id": req_id,
                                "object": "chat.completion.chunk",
                                "created": created,
                                "model": model,
                                "choices": [{"index": 0, "delta": delta, "finish_reason": None}],
                            }
                        else:
                            chunk_obj = {
                                "id": req_id,
                                "object": "text_completion",
                                "created": created,
                                "model": model,
                                "choices": [{"index": 0, "text": piece, "finish_reason": None}],
                            }
                        send_sse(json.dumps(chunk_obj))
                    if hit_eos:
                        break

                tail = utf8_dec.decode(b"", final=True)
                fin_choice = (
                    {"index": 0, "delta": {"content": tail} if tail else {}, "finish_reason": finish_reason}
                    if is_chat
                    else {"index": 0, "text": tail, "finish_reason": finish_reason}
                )
                fin_obj = {
                    "id": req_id,
                    "object": "chat.completion.chunk" if is_chat else "text_completion",
                    "created": created,
                    "model": model,
                    "choices": [fin_choice],
                    "usage": {
                        "prompt_tokens": len(prompt_ids),
                        "completion_tokens": comp_toks,
                        "total_tokens": len(prompt_ids) + comp_toks,
                        "radix_hit_tokens": radix_hits,
                        "prompt_tokens_details": {"cached_tokens": radix_hits},
                    },
                }
                send_sse(json.dumps(fin_obj))
                send_sse("[DONE]")
                self.wfile.write(b"0\r\n\r\n")
                self.wfile.flush()
            else:
                gen_ids = []
                finish_reason = "length"
                while True:
                    raw = resp.readline()
                    if not raw:
                        break
                    line = raw.decode("utf-8", errors="ignore").strip()
                    if not line.startswith("data: "):
                        continue
                    pl = line[6:]
                    if pl == "[DONE]":
                        break
                    obj = json.loads(pl)
                    txt = obj.get("choices", [{}])[0].get("text", "").strip()
                    if not txt:
                        continue
                    hit_eos = False
                    for tok_s in txt.split():
                        try:
                            tid = int(tok_s)
                        except ValueError:
                            continue
                        if not ignore_eos and tid in tok.eos_ids:
                            finish_reason = "stop"
                            hit_eos = True
                            break
                        gen_ids.append(tid)
                    if hit_eos:
                        break

                full_text = tok.decode_ids(gen_ids)
                usage = {
                    "prompt_tokens": len(prompt_ids),
                    "completion_tokens": len(gen_ids),
                    "total_tokens": len(prompt_ids) + len(gen_ids),
                    "prompt_tokens_details": {"cached_tokens": radix_hits},
                    "radix_hit_tokens": radix_hits,
                }
                if is_chat:
                    out_obj = {
                        "id": req_id,
                        "object": "chat.completion",
                        "created": created,
                        "model": model,
                        "choices": [
                            {
                                "index": 0,
                                "message": {"role": "assistant", "content": full_text},
                                "finish_reason": finish_reason,
                            }
                        ],
                        "usage": usage,
                    }
                else:
                    out_obj = {
                        "id": req_id,
                        "object": "text_completion",
                        "created": created,
                        "model": model,
                        "choices": [{"index": 0, "text": full_text, "finish_reason": finish_reason}],
                        "usage": usage,
                    }
                self._send_json(200, out_obj, {"X-Plasm-Radix-Hit-Tokens": str(radix_hits)})
        finally:
            conn.close()


def main():
    ap = argparse.ArgumentParser(description="OpenAI-compatible BPE + chat_template proxy for plasm-serve")
    ap.add_argument("--model-dir", required=True, help="HuggingFace model directory containing tokenizer.json")
    ap.add_argument(
        "--model-name", default=None, help="Model ID reported by /v1/models (defaults to model-dir basename)"
    )
    ap.add_argument("--hf-tokenizer", action="store_true", help="Use the local Transformers tokenizer and template")
    ap.add_argument("--host", default="127.0.0.1")
    ap.add_argument("--port", type=int, default=18081)
    ap.add_argument("--backend-host", default="127.0.0.1")
    ap.add_argument("--backend-port", type=int, default=18080)
    ap.add_argument("--backend-timeout", type=int, default=1800, help="Generation socket timeout in seconds")
    args = ap.parse_args()
    if args.backend_timeout <= 0:
        ap.error("--backend-timeout must be positive")

    model_name = args.model_name or os.path.basename(os.path.normpath(args.model_dir))
    t0 = time.monotonic()
    tok = (CheckpointTokenizer if args.hf_tokenizer else BPETokenizer)(args.model_dir)
    print(
        f"Loaded {type(tok).__name__} for {model_name} in {time.monotonic() - t0:.2f}s "
        f"(vocab={len(tok.vocab)}, special={len(tok.special_ids)}, bos={tok.bos_id}, eos={sorted(tok.eos_ids)})",
        flush=True,
    )
    srv = ProxyServer(
        (args.host, args.port),
        ProxyHandler,
        tok,
        model_name,
        args.backend_host,
        args.backend_port,
        args.backend_timeout,
    )
    print(
        f"OpenAI proxy listening on http://{args.host}:{args.port} -> {args.backend_host}:{args.backend_port}",
        flush=True,
    )
    srv.serve_forever()


if __name__ == "__main__":
    main()
