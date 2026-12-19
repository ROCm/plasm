#!/usr/bin/env python3
"""plasm_openai.py: OpenAI-compatible HTTP front for Plasm's persistent serve engine (qwen4_kfd built with
build_qwen4.sh SERVE=1). Python stdlib only.

  plasm_openai.py --engine B/qwen4/build/qwen4_kfd --gguf SHARD1.gguf --udata unicode-data.cpp
                  [--host 127.0.0.1] [--port 18563] [--model-id qwen4-35b-a3b-plasm]
  The engine inherits the environment: set PLASM_MODEL_DIR (the directory that holds qwen4-35b-a3b/).

Engine wire protocol (stdin/stdout of qwen4_kfd, persistent serve build):
  engine -> "C:<16 hex>"   once after the model load: the most tokens per request (prompt + output) = MAX_SEQ - MTP_K - 1
  engine -> "READY"        before every request
  front  -> u32 n_prompt, u32 max_new, n_prompt x u32 token ids (little-endian); 1 <= n_prompt,
            1 <= max_new, n_prompt + max_new <= C. Anything else ends the engine (QWEN4-KFD FAIL code=0xE031/0xE032).
  engine -> "T:<16 hex>"   one line per output token (greedy, MTP=3), then its stats lines, then "READY" again.
            It stops at <|im_end|>, <|endoftext|> or the PLE EOS id (not printed) or after max_new tokens.
  front closes stdin       the engine exits 0 at the next request boundary.

The front renders the GGUF chat template (Qwen4, reasoning effort "off": the system line "Reasoning effort is set to
off.", assistant turns as <think></think>content) and tokenizes it with tokref.py (a port of llama.cpp v1.1.1's
tokenizer for this vocabulary; parse_special as llama-server does). Output ids are decoded with the GGUF vocabulary
(byte-level BPE; control tokens give no text). One request at a time; others wait. Greedy only: sampling fields are
accepted and ignored (temperature 0 is what the engine does).

Endpoints: GET /health, GET /v1/models, POST /v1/chat/completions (stream or not), POST /v1/completions (prompt
string, no template; stream or not). 400 when the prompt plus max_tokens does not fit the context.
"""

import argparse
import atexit
import contextlib
import json
import math
import os
import queue
import signal
import struct
import subprocess
import sys
import threading
import time
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
TOKDIR = os.path.join(HERE, "..", "..", "..", "gfx1201", "tests", "tok")

SYSTEM_OFF = "Reasoning effort is set to off."


class BadRequest(Exception):
    pass


def content_text(c):
    if c is None:
        return ""
    if isinstance(c, str):
        return c
    if isinstance(c, list):
        out = []
        for it in c:
            if isinstance(it, str):
                out.append(it)
            elif isinstance(it, dict) and it.get("type") == "text":
                out.append(it.get("text") or "")
            else:
                raise BadRequest("only text content parts are supported")
        return "".join(out)
    return json.dumps(c)


def render_chat(messages):
    """The GGUF template (chat_template.jinja) with enable_thinking=false, no tools, add_generation_prompt."""
    if not isinstance(messages, list) or not messages:
        raise BadRequest("messages must be a non-empty list")
    s = ["<|im_start|>system\n" + SYSTEM_OFF + "<|im_end|>\n"]
    for m in messages:
        if not isinstance(m, dict):
            raise BadRequest("each message must be an object")
        role = m.get("role")
        role = "system" if role == "developer" else role
        if role in ("system", "user"):
            s.append("<|im_start|>" + role + "\n" + content_text(m.get("content")) + "<|im_end|>\n")
        elif role == "assistant":
            if m.get("tool_calls"):
                raise BadRequest("tool calls are not supported")
            r = m.get("reasoning_content", m.get("reasoning"))
            r = content_text(r).strip() if r is not None else ""
            c = content_text(m.get("content")).strip()
            s.append("<|im_start|>assistant\n<think>" + (r + "</think>" if r else "</think>") + c + "<|im_end|>\n")
        elif role == "tool":
            s.append("<|im_start|>tool\n" + content_text(m.get("content")) + "\n<|im_end|>\n")
        else:
            raise BadRequest("unsupported role %r" % m.get("role"))
    s.append("<|im_start|>assistant\n<think></think>")
    return "".join(s)


class Vocab:
    def __init__(self, gguf, udata):
        sys.path.insert(0, os.path.abspath(TOKDIR))
        import tokref

        self.ref = tokref.Ref(gguf, udata)
        u2b = {v.decode("utf-8"): b for b, v in self.ref.b2u.items()}
        self.piece = []
        for t, ty in zip(self.ref.tokens, self.ref.ttype):
            if ty in (1, 4, 6):  # NORMAL, USER_DEFINED (text), BYTE: byte-level text
                try:
                    self.piece.append(bytes(u2b[ch] for ch in t.decode("utf-8")))
                except (KeyError, UnicodeDecodeError):
                    self.piece.append(t)
            else:  # CONTROL, UNKNOWN, UNUSED: no text (llama-server with special=false)
                self.piece.append(b"")

    def encode(self, text):
        return self.ref.tokenize(text.encode("utf-8"))

    def decode(self, ids):
        return b"".join(self.piece[i] for i in ids)


class Utf8Stream:
    """Bytes in, complete UTF-8 text out (holds back an incomplete tail)."""

    def __init__(self):
        self.buf = b""

    def push(self, b):
        self.buf += b
        n = len(self.buf)
        for back in range(min(4, n) + 1):
            try:
                s = self.buf[: n - back].decode("utf-8")
            except UnicodeDecodeError:
                continue
            self.buf = self.buf[n - back :]
            return s
        s = self.buf.decode("utf-8", "replace")
        self.buf = b""
        return s

    def flush(self):
        s = self.buf.decode("utf-8", "replace")
        self.buf = b""
        return s


class Engine:
    def __init__(self, path, model_dir=""):
        self.path = path
        self.model_dir = model_dir
        self.lock = threading.Lock()
        self.stdin_lock = threading.Lock()
        self.map_lock = threading.Lock()
        self.p = None
        self.max_total = 0
        self.max_slots = 0
        self.is_cb = False
        self.slot_sem = None
        self.next_id = 1
        self.queues = {}
        self.ready = False
        self.start()

    def start(self):
        self.ready = False
        env = os.environ.copy()
        if self.model_dir:
            env["PLASM_MODEL_DIR"] = self.model_dir
        self.p = subprocess.Popen(
            [self.path],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            env=env,
            bufsize=0,
        )
        t0 = time.monotonic()
        self.max_total = 0
        self.max_slots = 0
        for raw in self.p.stdout:
            line = raw.decode(errors="replace").rstrip("\n")
            if line.startswith("C:"):
                self.max_total = int(line.removeprefix("C:"), 16)
            elif line.startswith("S:"):
                self.max_slots = int(line.removeprefix("S:"), 16)
            elif line == "READY":
                break
            elif "FAIL" in line:
                print("engine:", line, file=sys.stderr, flush=True)
        else:
            raise RuntimeError("engine exited during load rc=%s" % self.p.wait())
        if not self.max_total:
            raise RuntimeError("engine did not print its context size (C: line): not a persistent serve build")
        self.is_cb = self.max_slots > 0
        if self.is_cb:
            self.slot_sem = threading.Semaphore(self.max_slots)
            self.queues = {}
            self.mtp_stats = {}
            self.reader = threading.Thread(target=self._cb_read_loop, daemon=True)
            self.reader.start()
        print(
            "engine ready in %.1f s, context %d tokens/req, mode=%s (max_slots=%d)"
            % (time.monotonic() - t0, self.max_total, "SERVE_CB" if self.is_cb else "SERVE_STDIN", self.max_slots or 1),
            file=sys.stderr,
            flush=True,
        )
        self.ready = True

    def _cb_read_loop(self):
        try:
            for raw in self.p.stdout:
                line = raw.decode(errors="replace").strip()
                if line.startswith("T:"):
                    parts = line.split(":")
                    if len(parts) == 3:
                        rid, tid = int(parts[1], 16), int(parts[2], 16)
                        with self.map_lock:
                            q = self.queues.get(rid)
                        if q is not None:
                            q.put(("tok", tid))
                elif line.startswith("M:"):
                    parts = line.split(":")
                    if len(parts) in (4, 5):
                        rid = int(parts[1], 16)
                        self.mtp_stats[rid] = ("mtp3", int(parts[2], 16), int(parts[3], 16), 3)
                elif line.startswith("F:"):
                    parts = line.split(":")
                    if len(parts) in (4, 5):
                        rid = int(parts[1], 16)
                        df_k = int(parts[4], 16) if len(parts) == 5 else 5
                        self.mtp_stats[rid] = ("dflash2", int(parts[2], 16), int(parts[3], 16), df_k)
                elif line.startswith("D:"):
                    parts = line.split(":")
                    if len(parts) == 3:
                        rid, cnt = int(parts[1], 16), int(parts[2], 16)
                        mode, ms, ma, mk = self.mtp_stats.pop(rid, ("mtp3", 0, 0, 3))
                        with self.map_lock:
                            q = self.queues.pop(rid, None)
                        if q is not None:
                            q.put(("end", {"decoded": cnt, "mode": mode, "steps": ms, "accepts": ma, "draft_k": mk}))
                        self.slot_sem.release()
                elif "FAIL" in line:
                    print("engine:", line, file=sys.stderr, flush=True)
        finally:
            self.ready = False
            with self.map_lock:
                for q in self.queues.values():
                    q.put(("err", "engine exited"))
                self.queues.clear()
            for _ in range(max(self.max_slots, 1)):
                self.slot_sem.release()

    def submit_cb(self, ids, max_new, sampling=None):
        if not self.ready:
            raise RuntimeError("engine not ready")
        self.slot_sem.acquire()
        if not self.ready:
            self.slot_sem.release()
            raise RuntimeError("engine not ready")
        q = queue.Queue()
        with self.map_lock:
            rid = self.next_id
            self.next_id = (self.next_id + 1) & 0xFFFFFFFF or 1
            self.queues[rid] = q
        if sampling and sampling["temperature"] > 0.0:
            hdr = struct.pack(
                "<IIIIffIfQ",
                3,
                rid,
                len(ids),
                max_new,
                sampling["temperature"],
                sampling["top_p"],
                sampling["top_k"],
                sampling["min_p"],
                sampling["seed"],
            )
        else:
            hdr = struct.pack("<IIII", 1, rid, len(ids), max_new)
        frame = hdr + struct.pack("<%dI" % len(ids), *ids)
        try:
            with self.stdin_lock:
                self.p.stdin.write(frame)
                self.p.stdin.flush()
        except BrokenPipeError:
            with self.map_lock:
                self.queues.pop(rid, None)
            self.slot_sem.release()
            raise RuntimeError("engine stdin broken pipe")
        return rid, q

    def cancel_cb(self, rid):
        with self.map_lock:
            active = rid in self.queues
        if active and self.ready:
            with self.stdin_lock, contextlib.suppress(OSError):
                self.p.stdin.write(struct.pack("<II", 2, rid))
                self.p.stdin.flush()

    def generate_cb(self, ids, max_new, cancel_box, sampling=None):
        rid, q = self.submit_cb(ids, max_new, sampling=sampling)
        cancel_box[0] = rid
        while True:
            kind, val = q.get()
            if kind == "err":
                raise RuntimeError(val)
            yield kind, val
            if kind == "end":
                return

    def generate(self, ids, max_new):
        """Yields ('tok', id) per token, then ('end', stats dict). Caller holds self.lock."""
        try:
            self.p.stdin.write(struct.pack("<II", len(ids), max_new) + struct.pack("<%dI" % len(ids), *ids))
            self.p.stdin.flush()
        except BrokenPipeError:
            self.restart()
            raise RuntimeError("engine was not running; restarted")
        stats = {}
        for raw in self.p.stdout:
            line = raw.decode(errors="replace").rstrip("\n")
            if line.startswith("T:") and len(line) == 18:
                yield "tok", int(line.removeprefix("T:"), 16)
            elif line == "READY":
                yield "end", stats
                return
            else:
                for key, name in (
                    ("Decoded tokens: ", "decoded"),
                    ("MTP steps: ", "steps"),
                    ("DFlash2 steps: ", "df_steps"),
                    ("DFlash2 accepts: ", "df_accepts"),
                ):
                    if key in line:
                        stats[name] = int(line.split(key)[1].split()[0])
                if "Decode time (ms): " in line:
                    stats["decode_ms"] = int(line.split("Decode time (ms): ")[1].split()[0])
                if "FAIL" in line:
                    stats["fail"] = line
        rc = self.p.wait()
        self.restart()
        raise RuntimeError("engine exited during a request rc=%s %s" % (rc, stats.get("fail", "")))

    def stop(self):
        self.ready = False
        if self.p is None:
            return
        with contextlib.suppress(Exception):
            if self.p.stdin:
                self.p.stdin.close()
        try:
            self.p.wait(timeout=5)
        except subprocess.TimeoutExpired:
            with contextlib.suppress(OSError):
                self.p.kill()
                self.p.wait(timeout=5)

    def restart(self):
        with contextlib.suppress(Exception):
            self.p.kill()
            self.p.wait()
        self.start()


class App:
    def __init__(self, a):
        self.a = a
        self.vocab = Vocab(a.gguf, a.udata)
        self.eng = Engine(a.engine, getattr(a, "model_dir", ""))

    def prepare(self, body, chat):
        ids = None
        if chat:
            text = render_chat(body.get("messages"))
        else:
            raw_p = body.get("prompt")
            if isinstance(raw_p, list) and raw_p and all(isinstance(x, int) and not isinstance(x, bool) for x in raw_p):
                n_vocab = len(self.vocab.piece)
                if any(x < 0 or x >= n_vocab for x in raw_p):
                    raise BadRequest("prompt token id out of range")
                ids = list(raw_p)
                text = None
            else:
                text = raw_p
                if isinstance(text, list) and len(text) == 1:
                    text = text[0]
                if not isinstance(text, str):
                    raise BadRequest("prompt must be a string or list of token IDs")
        if body.get("tools"):
            raise BadRequest("tools are not supported")
        if ids is None:
            ids = self.vocab.encode(text)
        if not ids:
            raise BadRequest("the prompt has no tokens")
        if len(ids) >= self.eng.max_total:
            raise BadRequest(
                "the prompt is %d tokens; this engine holds %d tokens per request (prompt + output)"
                % (len(ids), self.eng.max_total)
            )
        room = self.eng.max_total - len(ids)
        mt = body.get("max_completion_tokens", body.get("max_tokens"))
        if mt is None:
            mt = room
        if isinstance(mt, bool) or not isinstance(mt, int) or mt < 1:
            raise BadRequest("max_tokens must be a positive integer")
        if len(ids) + mt > self.eng.max_total:
            raise BadRequest(
                "the prompt is %d tokens and max_tokens is %d; this engine holds %d tokens per request "
                "(prompt + output)" % (len(ids), mt, self.eng.max_total)
            )
        # Sampling parameters (canonical protocol shared with Muse Glimmer PR #103)
        temp = body.get("temperature", 0.0)
        if temp is None:
            temp = 0.0
        if isinstance(temp, bool) or not isinstance(temp, (int, float)) or not math.isfinite(temp) or temp < 0.0:
            raise BadRequest("temperature must be a finite number >= 0")
        temp = float(temp)

        top_p = body.get("top_p", 1.0)
        if top_p is None:
            top_p = 1.0
        if (
            isinstance(top_p, bool)
            or not isinstance(top_p, (int, float))
            or not math.isfinite(top_p)
            or top_p <= 0.0
            or top_p > 1.0
        ):
            raise BadRequest("top_p must be a finite number in (0, 1]")
        top_p = float(top_p)

        top_k = body.get("top_k", 0)
        if top_k is None:
            top_k = 0
        if isinstance(top_k, bool) or not isinstance(top_k, int) or top_k < 0:
            raise BadRequest("top_k must be an integer >= 0")

        min_p = body.get("min_p", 0.0)
        if min_p is None:
            min_p = 0.0
        if (
            isinstance(min_p, bool)
            or not isinstance(min_p, (int, float))
            or not math.isfinite(min_p)
            or min_p < 0.0
            or min_p >= 1.0
        ):
            raise BadRequest("min_p must be a finite number in [0, 1)")
        min_p = float(min_p)

        seed = body.get("seed")
        if seed is not None:
            if isinstance(seed, bool) or not isinstance(seed, int):
                raise BadRequest("seed must be an integer")
            seed = seed & 0xFFFFFFFFFFFFFFFF
        elif temp > 0.0:
            seed = int.from_bytes(os.urandom(8), "little")
        else:
            seed = 0

        sampling = {
            "temperature": temp,
            "top_p": top_p,
            "top_k": top_k,
            "min_p": min_p,
            "seed": seed,
        }
        stop = body.get("stop") or []
        if isinstance(stop, str):
            stop = [stop]
        return ids, mt, [s for s in stop if s], sampling

    def run(self, ids, mt, stop, sampling=None):
        """Yields text deltas; returns (finish_reason, n_tokens, timings) via StopIteration value."""
        t0 = time.monotonic()
        t_first = None
        n = 0
        u8 = Utf8Stream()
        text = ""
        stopped = False
        closed = False
        stats = {}
        if self.eng.is_cb:
            cancel_box = [None]
            cancelled = False
            for kind, v in self.eng.generate_cb(ids, mt, cancel_box, sampling=sampling):
                if kind == "end":
                    stats = v
                    break
                n += 1
                if t_first is None:
                    t_first = time.monotonic()
                if stopped:
                    continue
                d = u8.push(self.vocab.decode([v]))
                if stop and d:
                    cut = None
                    full = text + d
                    for s in stop:
                        i = full.find(s, max(0, len(text) - len(s)))
                        if i >= 0 and (cut is None or i < cut):
                            cut = i
                    if cut is not None:
                        d = full[len(text) : cut] if cut > len(text) else ""
                        stopped = True
                        if not cancelled and cancel_box[0] is not None:
                            self.eng.cancel_cb(cancel_box[0])
                            cancelled = True
                text += d
                if d and not closed:
                    try:
                        yield d
                    except GeneratorExit:
                        closed = True
                        if not cancelled and cancel_box[0] is not None:
                            self.eng.cancel_cb(cancel_box[0])
                            cancelled = True
        else:
            with self.eng.lock:
                for kind, v in self.eng.generate(ids, mt):
                    if kind == "end":
                        stats = v
                        break
                    n += 1
                    if t_first is None:
                        t_first = time.monotonic()
                    if stopped:
                        continue  # drain: the engine has no cancel; keep the protocol in step
                    d = u8.push(self.vocab.decode([v]))
                    if stop and d:
                        cut = None
                        full = text + d
                        for s in stop:
                            i = full.find(s, max(0, len(text) - len(s)))
                            if i >= 0 and (cut is None or i < cut):
                                cut = i
                        if cut is not None:
                            d = full[len(text) : cut] if cut > len(text) else ""
                            stopped = True
                    text += d
                    if d and not closed:
                        try:
                            yield d
                        except GeneratorExit:
                            closed = True  # the handler went away: drain the engine, yield nothing more
        if closed:
            return None
        if not stopped:
            d = u8.flush()
            if d:
                yield d
        t_end = time.monotonic()
        finish = "stop" if (stopped or n < mt) else "length"
        steps = stats.get("df_steps", 0) or stats.get("steps", 0)
        dec = stats.get("decoded", n)
        is_df = stats.get("df_steps", 0) > 0 or stats.get("mode") == "dflash2"
        spec_mode = "dflash2" if is_df else "mtp3"
        draft_k = stats.get("draft_k", (stats.get("df_b", 6) - 1) if is_df else 3)
        drafted = max(1, draft_k) * steps
        if is_df:
            accepts = stats.get("df_accepts", stats.get("accepts", max(0, max(0, dec - 1) - steps) if steps else 0))
        else:
            accepts = stats.get("accepts", max(0, max(0, dec - 1) - steps) if steps else 0)
        if steps > 0:
            print(
                f"[spec-stats] mode={spec_mode} attempts={steps} accepts={accepts} drafted={drafted}",
                file=sys.stderr,
                flush=True,
            )
        timings = {
            "prompt_n": len(ids),
            "prompt_ms": round(1000 * ((t_first or t_end) - t0), 3),
            "predicted_n": n,
            "predicted_ms": round(1000 * (t_end - (t_first or t_end)), 3),
            "mtp_steps": steps,
            # each verify step checks 3 drafts; it emits its first token plus the accepted drafts
            "draft_n": drafted,
            "draft_n_accepted": accepts,
        }
        return finish, n, timings


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    app = None

    def log_message(self, fmt, *args):
        sys.stderr.write("%s %s\n" % (time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), fmt % args))

    def send_json(self, code, obj):
        b = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(b)))
        self.end_headers()
        self.wfile.write(b)

    def err(self, code, msg, typ="invalid_request_error"):
        self.send_json(code, {"error": {"message": msg, "type": typ, "code": code}})

    def do_GET(self):
        if self.path == "/health":
            ok = self.app.eng.ready
            self.send_json(
                200 if ok else 503,
                {"status": "ok" if ok else "loading", "max_slots": self.app.eng.max_slots or 1},
            )
        elif self.path == "/v1/models":
            self.send_json(
                200,
                {
                    "object": "list",
                    "data": [
                        {
                            "id": self.app.a.model_id,
                            "object": "model",
                            "created": int(time.time()),
                            "owned_by": "plasm",
                            "meta": {"n_ctx": self.app.eng.max_total},
                        }
                    ],
                },
            )
        else:
            self.err(404, "not found")

    def do_POST(self):
        chat = self.path == "/v1/chat/completions"
        if not chat and self.path != "/v1/completions":
            return self.err(404, "not found")
        try:
            n = int(self.headers.get("Content-Length") or 0)
            body = json.loads(self.rfile.read(n) or b"{}")
            if not isinstance(body, dict):
                raise BadRequest("body must be a JSON object")
            ids, mt, stop, sampling = self.app.prepare(body, chat)
        except (BadRequest, ValueError) as e:
            return self.err(400, str(e))
        rid = ("chatcmpl-" if chat else "cmpl-") + uuid.uuid4().hex[:24]
        created = int(time.time())
        model = self.app.a.model_id
        obj = "chat.completion" if chat else "text_completion"
        gen = self.app.run(ids, mt, stop, sampling=sampling)
        if body.get("stream"):
            self.send_response(200)
            self.send_header("Content-Type", "text/event-stream")
            self.send_header("Cache-Control", "no-cache")
            self.send_header("Connection", "close")
            self.end_headers()
            self.close_connection = True
            alive = [True]

            def ev(o):
                if not alive[0]:
                    return
                try:
                    self.wfile.write(b"data: " + json.dumps(o).encode() + b"\n\n")
                    self.wfile.flush()
                except (BrokenPipeError, ConnectionResetError):
                    alive[0] = False

            def chunk(delta, finish=None):
                if chat:
                    c = {"index": 0, "delta": delta, "finish_reason": finish}
                else:
                    c = {"index": 0, "text": delta.get("content", ""), "finish_reason": finish}
                return {
                    "id": rid,
                    "object": obj + ".chunk" if chat else obj,
                    "created": created,
                    "model": model,
                    "choices": [c],
                }

            if chat:
                ev(chunk({"role": "assistant", "content": ""}))
            try:
                while True:
                    d = next(gen)
                    ev(chunk({"content": d}))
                    if not alive[0]:
                        gen.close()
                        return
            except StopIteration as si:
                finish, ntok, timings = si.value
            except RuntimeError as e:
                ev({"error": {"message": str(e), "type": "server_error"}})
                ev_done = b"data: [DONE]\n\n"
                if alive[0]:
                    with contextlib.suppress(BrokenPipeError, ConnectionResetError):
                        self.wfile.write(ev_done)
                        self.wfile.flush()
                return
            ev(chunk({}, finish))
            if (body.get("stream_options") or {}).get("include_usage", True):
                ev(
                    {
                        "id": rid,
                        "object": obj + ".chunk" if chat else obj,
                        "created": created,
                        "model": model,
                        "choices": [],
                        "usage": {
                            "prompt_tokens": len(ids),
                            "completion_tokens": ntok,
                            "total_tokens": len(ids) + ntok,
                        },
                        "timings": timings,
                    }
                )
            if alive[0]:
                try:
                    self.wfile.write(b"data: [DONE]\n\n")
                    self.wfile.flush()
                except (BrokenPipeError, ConnectionResetError):
                    pass
            return
        parts = []
        try:
            while True:
                parts.append(next(gen))
        except StopIteration as si:
            finish, ntok, timings = si.value
        except RuntimeError as e:
            return self.err(500, str(e), "server_error")
        text = "".join(parts)
        if chat:
            choice = {"index": 0, "message": {"role": "assistant", "content": text}, "finish_reason": finish}
        else:
            choice = {"index": 0, "text": text, "finish_reason": finish}
        self.send_json(
            200,
            {
                "id": rid,
                "object": obj,
                "created": created,
                "model": model,
                "choices": [choice],
                "usage": {"prompt_tokens": len(ids), "completion_tokens": ntok, "total_tokens": len(ids) + ntok},
                "timings": timings,
            },
        )


class PlasmHTTPServer(ThreadingHTTPServer):
    allow_reuse_address = True
    daemon_threads = True
    request_queue_size = 256


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--engine", required=True)
    ap.add_argument("--gguf", required=True, help="shard 1 of the UD-Q4_K_M GGUF (tokenizer metadata)")
    ap.add_argument("--udata", required=True, help="llama.cpp v1.1.1 src/unicode-data.cpp (Unicode classes)")
    ap.add_argument("--model-dir", default=os.environ.get("PLASM_MODEL_DIR", ""))
    ap.add_argument("--host", default="127.0.0.1")
    ap.add_argument("--port", type=int, default=18563)
    ap.add_argument("--model-id", default="qwen4-35b-a3b-plasm")
    a = ap.parse_args()
    Handler.app = App(a)
    atexit.register(Handler.app.eng.stop)
    srv = PlasmHTTPServer((a.host, a.port), Handler)

    def _on_term(_signum, _frame):
        threading.Thread(target=srv.shutdown, daemon=True).start()

    signal.signal(signal.SIGTERM, _on_term)
    print("listening on %s:%d" % (a.host, a.port), file=sys.stderr, flush=True)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        srv.server_close()
        Handler.app.eng.stop()


if __name__ == "__main__":
    main()
