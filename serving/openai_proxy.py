#!/usr/bin/env python3
"""
OpenAI-compatible BPE + chat_template proxy for plasm-serve.

Fronts plasm-serve (default http://127.0.0.1:18080) with HuggingFace byte-level BPE
tokenization (`tokenizer.json`), special-token handling, Jinja2 chat template rendering
(`chat_template.jinja` or `tokenizer_config.json`), incremental UTF-8 streaming decode,
EOS stopping, and OpenAI `/v1/chat/completions` + `/v1/completions` compatibility.
"""

import argparse
import bisect
import codecs
import collections
import ctypes
import datetime
import functools
import http.client
import json
import os
import re
import socket
import threading
import time
import urllib.parse
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import jinja2

try:
    import orjson as _orjson
except ImportError:
    _orjson = None


def _json_loads(raw: bytes):
    if _orjson is not None:
        return _orjson.loads(raw)
    return json.loads(raw.decode("utf-8"))


def _json_dumps_bytes(obj) -> bytes:
    if _orjson is not None:
        return _orjson.dumps(obj)
    return json.dumps(obj, separators=(",", ":")).encode("utf-8")


# ---------------------------------------------------------------------------------------------------------------
# Tool calls and reasoning (serving/tool_call.c through libplasm_tool_call.so, or the pure-Python port below).
# Generated tokens are parsed before control tokens are dropped: <think>..</think> -> reasoning_content,
# <tool_call>..</tool_call> -> tool_calls (Qwen4 XML <function=..><parameter=..> or a JSON {"name", "arguments"}
# object), the rest -> content. A tool call cut off by max_tokens is not reported (finish_reason "length").
# ---------------------------------------------------------------------------------------------------------------


class _ToolParserConfig(ctypes.Structure):
    _fields_ = [
        ("think", ctypes.c_int32),
        ("think_end", ctypes.c_int32),
        ("tool_call", ctypes.c_int32),
        ("tool_call_end", ctypes.c_int32),
        ("start_in_reasoning", ctypes.c_int),
        ("tools_enabled", ctypes.c_int),
        ("max_calls", ctypes.c_int),
        ("id_seed", ctypes.c_uint64),
    ]


def _load_tool_call_lib():
    if os.environ.get("PLASM_TOOL_CALL_PURE"):
        return None
    path = os.environ.get("PLASM_TOOL_CALL_LIB") or os.path.join(
        os.path.dirname(os.path.abspath(__file__)), "libplasm_tool_call.so"
    )
    try:
        lib = ctypes.CDLL(path)
    except OSError:
        return None
    c_sz_p = ctypes.POINTER(ctypes.c_size_t)
    lib.plasm_tool_parser_new.restype = ctypes.c_void_p
    lib.plasm_tool_parser_new.argtypes = [ctypes.POINTER(_ToolParserConfig), ctypes.c_char_p, ctypes.c_size_t]
    lib.plasm_tool_parser_free.argtypes = [ctypes.c_void_p]
    lib.plasm_tool_parser_feed.argtypes = [ctypes.c_void_p, ctypes.c_int32, ctypes.c_char_p, ctypes.c_size_t]
    lib.plasm_tool_parser_finish.argtypes = [ctypes.c_void_p, ctypes.c_int]
    for fn in ("plasm_tool_parser_take_reasoning", "plasm_tool_parser_take_content"):
        getattr(lib, fn).restype = ctypes.c_void_p
        getattr(lib, fn).argtypes = [ctypes.c_void_p, c_sz_p]
    lib.plasm_tool_parser_num_calls.restype = ctypes.c_size_t
    lib.plasm_tool_parser_num_calls.argtypes = [ctypes.c_void_p]
    for fn in ("plasm_tool_parser_call_id", "plasm_tool_parser_call_name", "plasm_tool_parser_call_arguments"):
        getattr(lib, fn).restype = ctypes.c_char_p
        getattr(lib, fn).argtypes = [ctypes.c_void_p, ctypes.c_size_t]
    lib.plasm_tool_parser_finish_reason.restype = ctypes.c_char_p
    lib.plasm_tool_parser_finish_reason.argtypes = [ctypes.c_void_p]
    lib.plasm_tool_parser_truncated.restype = ctypes.c_int
    lib.plasm_tool_parser_truncated.argtypes = [ctypes.c_void_p]
    lib.plasm_tool_validate_request.restype = ctypes.c_int
    lib.plasm_tool_validate_request.argtypes = [
        ctypes.c_char_p,
        ctypes.c_size_t,
        ctypes.c_int,
        ctypes.c_char_p,
        ctypes.c_size_t,
    ]
    return lib


_TC_LIB = _load_tool_call_lib()


class _CToolParser:
    """PlasmToolParser from libplasm_tool_call.so."""

    def __init__(self, ids, start_in_reasoning, tools_enabled, max_calls, tools):
        cfg = _ToolParserConfig(
            ids.get("think", -1),
            ids.get("think_end", -1),
            ids.get("tool_call", -1),
            ids.get("tool_call_end", -1),
            int(bool(start_in_reasoning)),
            int(bool(tools_enabled)),
            int(max_calls),
            int.from_bytes(os.urandom(8), "little"),
        )
        tj = json.dumps(tools).encode("utf-8") if tools else b""
        self._p = _TC_LIB.plasm_tool_parser_new(ctypes.byref(cfg), tj, len(tj))
        self._sent = 0

    def __del__(self):
        p = getattr(self, "_p", None)
        if p:
            _TC_LIB.plasm_tool_parser_free(p)
            self._p = None

    def feed(self, tid, piece):
        _TC_LIB.plasm_tool_parser_feed(self._p, tid, piece, len(piece))

    def finish(self, hit_length):
        _TC_LIB.plasm_tool_parser_finish(self._p, int(bool(hit_length)))

    def _take(self, fn):
        n = ctypes.c_size_t(0)
        ptr = fn(self._p, ctypes.byref(n))
        return ctypes.string_at(ptr, n.value).decode("utf-8") if n.value else ""

    def take(self):
        """(reasoning delta, content delta, new tool calls)"""
        r = self._take(_TC_LIB.plasm_tool_parser_take_reasoning)
        c = self._take(_TC_LIB.plasm_tool_parser_take_content)
        n = _TC_LIB.plasm_tool_parser_num_calls(self._p)
        new = [self._call(i) for i in range(self._sent, n)]
        self._sent = n
        return r, c, new

    def _call(self, i):
        return {
            "index": i,
            "id": _TC_LIB.plasm_tool_parser_call_id(self._p, i).decode("utf-8"),
            "type": "function",
            "function": {
                "name": _TC_LIB.plasm_tool_parser_call_name(self._p, i).decode("utf-8"),
                "arguments": _TC_LIB.plasm_tool_parser_call_arguments(self._p, i).decode("utf-8"),
            },
        }

    @property
    def finish_reason(self):
        return _TC_LIB.plasm_tool_parser_finish_reason(self._p).decode("ascii")

    @property
    def truncated(self):
        return bool(_TC_LIB.plasm_tool_parser_truncated(self._p))


class _RawNum(str):
    """A JSON number kept as its source text (no float64 round trip)."""


_MISSING = object()


class _Pairs(list):
    """A JSON object as its (key, value) pairs: key order and duplicates as written."""

    def get(self, key, default=None):
        for k, v in reversed(self):  # last duplicate wins, as in Python dicts and plasm_json_get
            if k == key:
                return v
        return default


def _reject_constant(name):
    raise ValueError("invalid JSON constant " + name)


_LONE_SURROGATE = re.compile("[\ud800-\udfff]")


def _fix_surrogates(v):
    """Lone \\uD800-\\uDFFF escapes become U+FFFD, as plasm_json_parse decodes them."""
    if type(v) is str:
        return _LONE_SURROGATE.sub("\ufffd", v)
    if isinstance(v, _Pairs):
        return _Pairs((_fix_surrogates(k), _fix_surrogates(x)) for k, x in v)
    if isinstance(v, list):
        return [_fix_surrogates(x) for x in v]
    return v


def _jloads(s):
    v = json.loads(s, parse_int=_RawNum, parse_float=_RawNum, parse_constant=_reject_constant, object_pairs_hook=_Pairs)
    if "\\u" in s:  # only escapes can produce a lone surrogate
        v = _fix_surrogates(v)
    return v


def _jdump(v):
    """Compact JSON (",", ":"), raw UTF-8, numbers verbatim: what plasm_json_write(style 0) writes."""
    if isinstance(v, _RawNum):
        return str(v)
    if isinstance(v, _Pairs):
        return "{" + ",".join(json.dumps(k, ensure_ascii=False) + ":" + _jdump(x) for k, x in v) + "}"
    if isinstance(v, list):
        return "[" + ",".join(_jdump(x) for x in v) + "]"
    if v is True:
        return "true"
    if v is False:
        return "false"
    if v is None:
        return "null"
    return json.dumps(v, ensure_ascii=False)


_JSON_NUM_RE = re.compile(r"-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?")
_ASCII_WS = " \t\n\r\f\v"
_TY_BITS = {"string": 1, "integer": 2, "number": 4, "boolean": 8, "object": 16, "array": 32, "null": 64}


def _schema_types(s, depth=0):
    if not isinstance(s, dict) or depth > 4:
        return 0
    m = 0
    t = s.get("type")
    if isinstance(t, str):
        m |= _TY_BITS.get(t, 0)
    elif isinstance(t, list):
        for x in t:
            m |= _TY_BITS.get(x, 0) if isinstance(x, str) else 0
    for alt in ("anyOf", "oneOf", "allOf"):
        a = s.get(alt)
        if isinstance(a, list):
            for x in a:
                m |= _schema_types(x, depth + 1)
    if not m and isinstance(s.get("enum"), list):
        for v in s["enum"]:
            if isinstance(v, str):
                m |= 1
            elif v is None:
                m |= 64
            elif isinstance(v, bool):
                m |= 8
            elif isinstance(v, (int, float)):
                m |= 4
            elif isinstance(v, dict):
                m |= 16
            elif isinstance(v, list):
                m |= 32
    return m


def _tool_function(t):
    if not isinstance(t, dict):
        return None
    f = t.get("function")
    if isinstance(f, dict):
        return f
    if "name" in t and "type" not in t:
        return t
    return None


class _PySection:
    def __init__(self):
        self.dec = codecs.getincrementaldecoder("utf-8")("replace")
        self.out = []
        self.ws = ""
        self.at_start = True

    def _chars(self, text):
        for ch in text:
            if self.at_start and ch in "\n\r":
                continue
            self.at_start = False
            if ch in " \t\n\r":
                self.ws += ch
                continue
            if self.ws:
                self.out.append(self.ws)
                self.ws = ""
            self.out.append(ch)

    def push(self, b):
        self._chars(self.dec.decode(b))

    def end(self, by_tag):
        self._chars(self.dec.decode(b"", final=True))
        if not by_tag and self.ws:
            self.out.append(self.ws)
        self.ws = ""
        self.at_start = True

    def take(self):
        s = "".join(self.out)
        self.out = []
        return s


class _PyToolParser:
    """Pure-Python port of PlasmToolParser (used when libplasm_tool_call.so is not built)."""

    def __init__(self, ids, start_in_reasoning, tools_enabled, max_calls, tools):
        self.ids = {k: ids.get(k, -1) for k in ("think", "think_end", "tool_call", "tool_call_end")}
        self.state = 1 if start_in_reasoning else 0  # 0 content, 1 reasoning, 2 tool call
        self.sec = [_PySection(), _PySection()]
        self.body = bytearray()
        self.tools_enabled = bool(tools_enabled)
        self.max_calls = int(max_calls)
        self.tools = tools if isinstance(tools, list) else []
        self.calls = []
        self._sent = 0
        self.truncated = False
        self.finished = False
        self.finish_reason = "stop"

    def _add_call(self, name, args):
        if self.max_calls > 0 and len(self.calls) >= self.max_calls:
            return
        alnum = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
        cid = "call_" + "".join(alnum[b % 62] for b in os.urandom(24))
        self.calls.append({"id": cid, "name": name, "arguments": args})

    def _param_types(self, fn, key):
        for t in self.tools:
            f = _tool_function(t)
            if not f or f.get("name") != fn:
                continue
            params = f.get("parameters")
            props = params.get("properties") if isinstance(params, dict) else None
            if not isinstance(props, dict):
                return 0
            return _schema_types(props.get(key)) if key in props else 0
        return 0

    @staticmethod
    def _convert(v, types):
        t = v.strip(_ASCII_WS)
        if types & 6 and t and _JSON_NUM_RE.fullmatch(t):
            return t
        tl = t.lower() if t.isascii() else t
        if types & 8 and tl in ("true", "false"):
            return tl
        if types & 64 and tl in ("null", "none"):
            return "null"
        if types & (16 | 32):
            try:
                r = _jloads(t)
            except ValueError:
                r = None
            if (types & 16 and isinstance(r, _Pairs)) or (
                types & 32 and isinstance(r, list) and not isinstance(r, _Pairs)
            ):
                return _jdump(r)
        if types & 1:
            return json.dumps(v, ensure_ascii=False)
        if t:
            try:
                return _jdump(_jloads(t))
            except ValueError:
                pass
        return json.dumps(v, ensure_ascii=False)

    def _parse_xml(self, b, need_close):
        found = 0
        pos = 0
        while True:
            f = b.find("<function=", pos)
            if f < 0:
                break
            gt = b.find(">", f + 10)
            if gt < 0:
                break
            name = b[f + 10 : gt].strip(_ASCII_WS)
            if not name or "<" in name or "\n" in name:
                break
            fe = b.find("</function>", gt + 1)
            if fe < 0 and need_close:
                break
            be = fe if fe >= 0 else len(b)
            args = []  # [key, json value]
            q = gt + 1
            while True:
                ps = b.find("<parameter=", q, be)
                if ps < 0:
                    break
                kg = b.find(">", ps + 11, be)
                if kg < 0:
                    break
                key = b[ps + 11 : kg].strip(_ASCII_WS)
                vs = kg + 1
                pe = b.find("</parameter>", vs, be)
                if pe >= 0:
                    ve = pe
                    q = pe + 12
                else:
                    nx = b.find("<parameter=", vs, be)
                    ve = nx if nx >= 0 else be
                    q = ve
                if not key:
                    continue
                val = b[vs:ve]
                val = val.removeprefix("\n")
                val = val.removesuffix("\n")
                jv = self._convert(val, self._param_types(name, key))
                for a in args:
                    if a[0] == key:
                        a[1] = jv
                        break
                else:
                    args.append([key, jv])
            self._add_call(name, "{" + ",".join(json.dumps(k, ensure_ascii=False) + ":" + v for k, v in args) + "}")
            found += 1
            if fe < 0:
                break
            pos = fe + 11
        return found

    def _json_call(self, o):
        if not isinstance(o, _Pairs):
            return 0
        f = o.get("function")
        src = f if isinstance(f, _Pairs) else o
        name = src.get("name")
        if type(name) is not str or not name:  # a _RawNum is a str subclass: numbers are not names
            return 0
        a = src.get("arguments", _MISSING)
        if a is _MISSING:
            a = src.get("parameters")
        if isinstance(a, str):
            try:
                a = _jloads(a)
            except ValueError:
                return 0
        if a is None:
            args = "{}"
        elif isinstance(a, _Pairs):
            args = _jdump(a)
        else:
            return 0
        self._add_call(name, args)
        return 1

    def _finish_body(self, closed):
        raw = bytes(self.body).decode("utf-8", "replace")
        self.body = bytearray()
        t = raw.strip(_ASCII_WS)
        found = 0
        if t and t[0] in "{[":
            try:
                r = _jloads(t)
            except ValueError:
                r = None
            if isinstance(r, _Pairs):
                found = self._json_call(r)
            elif isinstance(r, list):
                found = sum(self._json_call(x) for x in r)
        if not found:
            found = self._parse_xml(t, not closed)
        if not found:
            s = self.sec[0]
            s.push(b"<tool_call>")
            s.push(raw.encode("utf-8"))
            if closed:
                s.push(b"</tool_call>")

    def feed(self, tid, piece):
        if self.finished:
            return
        ids = self.ids
        if tid == ids["think"] >= 0:
            if self.state == 0:
                self.sec[0].end(True)
                self.state = 1
                self.sec[1].at_start = True
            return
        if tid == ids["think_end"] >= 0:
            if self.state == 1:
                self.sec[1].end(True)
                self.state = 0
                self.sec[0].at_start = True
            return
        if tid >= 0 and tid in (ids["tool_call"], ids["tool_call_end"]) and not self.tools_enabled:
            self.sec[1 if self.state == 1 else 0].push(b"<tool_call>" if tid == ids["tool_call"] else b"</tool_call>")
            return
        if tid == ids["tool_call"] >= 0:
            if self.state == 2:
                self._finish_body(True)
            else:
                self.sec[self.state].end(True)
            self.state = 2
            self.body = bytearray()
            return
        if tid == ids["tool_call_end"] >= 0:
            if self.state == 2:
                self._finish_body(True)
                self.state = 0
                self.sec[0].at_start = True
            return
        if not piece:
            return
        if self.state == 2:
            self.body.extend(piece)
        else:
            self.sec[self.state].push(piece)

    def finish(self, hit_length):
        if self.finished:
            return
        if self.state == 2:
            if hit_length:
                self.truncated = True
                self.body = bytearray()
            else:
                self._finish_body(False)
            self.state = 0
        self.sec[1].end(False)
        self.sec[0].end(False)
        self.finished = True
        if self.truncated or (hit_length and not self.calls):
            self.finish_reason = "length"
        elif self.calls:
            self.finish_reason = "tool_calls"
        else:
            self.finish_reason = "stop"

    def take(self):
        r = self.sec[1].take()
        c = self.sec[0].take()
        new = [
            {
                "index": i,
                "id": self.calls[i]["id"],
                "type": "function",
                "function": {"name": self.calls[i]["name"], "arguments": self.calls[i]["arguments"]},
            }
            for i in range(self._sent, len(self.calls))
        ]
        self._sent = len(self.calls)
        return r, c, new


def make_tool_parser(ids, start_in_reasoning, tools_enabled, max_calls=0, tools=None, pure=False):
    cls = _PyToolParser if (pure or _TC_LIB is None) else _CToolParser
    return cls(ids, start_in_reasoning, tools_enabled, max_calls, tools)


def _py_validate_request(req):
    """Pure-Python plasm_tool_validate_request(check_effort = 0). Returns an error message or None."""

    kw = req.get("chat_template_kwargs")
    if kw is not None and not isinstance(kw, dict):
        return "chat_template_kwargs must be an object"
    tools = req.get("tools")
    if tools is not None:
        if not isinstance(tools, list):
            return "tools must be an array"
        for t in tools:
            if not isinstance(t, dict):
                return "each tool must be an object"
            ty = t.get("type")
            if ty is not None and ty != "function":
                return 'only tools of type "function" are supported'
            f = _tool_function(t)
            if f is None:
                return 'each tool needs a "function" object'
            name = f.get("name")
            if not isinstance(name, str) or not name:
                return 'each tool function needs a non-empty "name"'
            if f.get("parameters") is not None and not isinstance(f.get("parameters"), dict):
                return 'tool function "parameters" must be a JSON Schema object'
            if f.get("strict") is True or t.get("strict") is True:
                return (
                    "strict: true tool schemas need constrained decoding, which this server does not support yet; "
                    "omit strict or set it to false"
                )
    tc = req.get("tool_choice")
    if tc is not None:
        if isinstance(tc, str):
            if tc == "required":
                return (
                    'tool_choice "required" needs constrained decoding, which this server does not support yet; '
                    'use "auto" or "none"'
                )
            if tc not in ("auto", "none"):
                return 'tool_choice must be "auto" or "none"'
        elif isinstance(tc, dict):
            return (
                "a named tool_choice needs constrained decoding, which this server does not support yet; "
                'use "auto" or "none"'
            )
        else:
            return 'tool_choice must be "auto" or "none"'
    ptc = req.get("parallel_tool_calls")
    if ptc is not None and not isinstance(ptc, bool):
        return "parallel_tool_calls must be a boolean"

    def pick(key):
        a = req.get(key)
        b = kw.get(key) if isinstance(kw, dict) else None
        if a is not None and b is not None and (type(a) is not type(b) or a != b):
            return None, "%s and chat_template_kwargs.%s disagree" % (key, key)
        return (a if a is not None else b), None

    re_, err = pick("reasoning_effort")
    if err:
        return err
    et, err = pick("enable_thinking")
    if err:
        return err
    if et is not None and not isinstance(et, bool):
        return "enable_thinking must be a boolean"
    if re_ is not None and not isinstance(re_, str):
        return "reasoning_effort must be a string"
    off = re_ in ("off", "none") if re_ is not None else None
    if et is False and off is False:
        return "enable_thinking is false but reasoning_effort asks for reasoning"
    if et is True and off is True:
        return 'enable_thinking is true but reasoning_effort is "off"'
    return None


def validate_tool_request(req):
    """None, or the 400 message for tools / tool_choice / strict / enable_thinking vs reasoning_effort."""
    if _TC_LIB is None:
        return _py_validate_request(req)
    try:
        raw = json.dumps(req, allow_nan=False).encode("utf-8")
    except ValueError:  # NaN / Infinity: not JSON for the C parser; the checks do not depend on them
        return _py_validate_request(req)
    err = ctypes.create_string_buffer(512)
    rc = _TC_LIB.plasm_tool_validate_request(raw, len(raw), 0, err, len(err))
    return err.value.decode("utf-8", "replace") if rc else None


def _fast_lcp(a: str, b: str) -> int:
    """Return exact longest common prefix length of two strings."""
    n = min(len(a), len(b))
    step = 65536
    i = 0
    while i + step <= n and a[i : i + step] == b[i : i + step]:
        i += step
    lo, hi = i, min(n, i + step)
    while lo < hi:
        mid = (lo + hi + 1) // 2
        if a[i:mid] == b[i:mid]:
            lo = mid
        else:
            hi = mid - 1
    return lo


def _is_clean_ascii_boundary(text: str, pos: int) -> bool:
    """True when pos sits at a safe ASCII boundary (avoids NFC, digit-group, or multi-space drift)."""
    if pos <= 0 or pos >= len(text):
        return False
    prev_ch = text[pos - 1]
    curr_ch = text[pos]
    if ord(prev_ch) >= 128 or ord(curr_ch) >= 128:
        return False
    if prev_ch.isdigit():
        return False
    return not (prev_ch.isspace() and curr_ch.isspace())


class _PrefixEntry:
    __slots__ = ("anchors_c", "anchors_t", "head_sig", "ids", "text")

    def __init__(self, text: str, ids: list[int], anchors_c: list[int], anchors_t: list[int]):
        self.text = text
        self.ids = ids
        self.anchors_c = anchors_c
        self.anchors_t = anchors_t
        self.head_sig = hash(text[:1024])


class IncrementalPrefixCache:
    """Thread-safe LRU prefix cache for exact incremental BPE tokenization.

    Reuses token IDs from a previously tokenized prompt sharing a long character
    prefix, tokenizing only a short overlap window plus the new suffix, and
    verifies exact token-ID and character-offset synchronization across
    VERIFY_K consecutive tokens strictly before the divergence margin.
    Falls back to full tokenization if verification fails.
    """

    VERIFY_K = 8
    SPARSE_STRIDE = 512
    DENSE_TAIL_TOKENS = 2048
    DENSE_STRIDE = 16
    MIN_CACHE_CHARS = 512
    WARMUP_CHARS = 128

    def __init__(self, max_added_len: int = 32, max_entries: int = 32, max_total_chars: int = 64_000_000):
        self.margin_chars = max(64, 2 * max_added_len)
        self.max_entries = max_entries
        self.max_total_chars = max_total_chars
        self._lock = threading.Lock()
        self._entries: collections.OrderedDict[int, _PrefixEntry] = collections.OrderedDict()
        self._next_id = 0
        self._total_chars = 0
        # Counters for observability / testing
        self.hits_exact = 0
        self.hits_incremental = 0
        self.misses = 0
        self.fallbacks = 0

    def clear(self):
        with self._lock:
            self._entries.clear()
            self._total_chars = 0

    @classmethod
    def _sample_anchors(cls, n_tok: int, token_to_chars) -> tuple[list[int], list[int]]:
        if n_tok <= 0:
            return [], []
        dense_start = max(0, n_tok - cls.DENSE_TAIL_TOKENS)
        idxs = list(range(0, dense_start, cls.SPARSE_STRIDE))
        idxs.extend(range(dense_start, n_tok, cls.DENSE_STRIDE))
        ac: list[int] = []
        at: list[int] = []
        last_c = -1
        for ti in idxs:
            sp = token_to_chars(ti)
            if sp is not None and sp[0] > last_c:
                ac.append(sp[0])
                at.append(ti)
                last_c = sp[0]
        return ac, at

    @classmethod
    def _merge_anchors(
        cls,
        prev_ac: list[int],
        prev_at: list[int],
        a1_idx: int,
        tok1: int,
        c0: int,
        j_start: int,
        tail_n_tok: int,
        tail_token_to_chars,
        total_tok: int,
    ) -> tuple[list[int], list[int]]:
        """Keep prefix anchors before tok1 (thinning old dense ones) and append shifted tail anchors."""
        dense_start = max(0, total_tok - cls.DENSE_TAIL_TOKENS)
        ac: list[int] = []
        at: list[int] = []
        last_t = -cls.SPARSE_STRIDE
        for k in range(a1_idx):
            ti = prev_at[k]
            if ti < dense_start and ti - last_t < cls.SPARSE_STRIDE:
                continue
            ac.append(prev_ac[k])
            at.append(ti)
            last_t = ti

        # Add anchors from the spliced tail [j_start .. tail_n_tok)
        tail_dense_j = max(j_start, total_tok - cls.DENSE_TAIL_TOKENS - (tok1 - j_start))
        idxs = list(range(j_start, min(tail_n_tok, tail_dense_j), cls.SPARSE_STRIDE))
        idxs.extend(range(min(tail_n_tok, tail_dense_j), tail_n_tok, cls.DENSE_STRIDE))
        last_c = ac[-1] if ac else -1
        for tj in idxs:
            sp = tail_token_to_chars(tj)
            if sp is not None:
                cpos = c0 + sp[0]
                if cpos > last_c:
                    ac.append(cpos)
                    at.append(tok1 + (tj - j_start))
                    last_c = cpos
        return ac, at

    def _put(self, entry: _PrefixEntry):
        if len(entry.text) < self.MIN_CACHE_CHARS or len(entry.text) > self.max_total_chars:
            return
        with self._lock:
            self._next_id += 1
            self._entries[self._next_id] = entry
            self._total_chars += len(entry.text)
            while len(self._entries) > self.max_entries or self._total_chars > self.max_total_chars:
                _, evicted = self._entries.popitem(last=False)
                self._total_chars -= len(evicted.text)

    def encode(self, text: str, encode_full_fn) -> list[int]:
        """Return exact token IDs for text, using verified prefix reuse when possible.

        encode_full_fn(s) must return (ids, token_to_chars_fn, char_to_token_fn).
        """
        if len(text) < self.MIN_CACHE_CHARS:
            ids, _, _ = encode_full_fn(text)
            return ids

        head_sig = hash(text[:1024])
        # Snapshot candidate entries matching head_sig (MRU first) under lock
        with self._lock:
            candidates = [e for e in reversed(self._entries.values()) if e.head_sig == head_sig][:8]

        best_entry: _PrefixEntry | None = None
        best_lcp = 0
        for entry in candidates:
            lcp = _fast_lcp(entry.text, text)
            if lcp == len(entry.text) == len(text):
                with self._lock:
                    self.hits_exact += 1
                return list(entry.ids)
            if lcp > best_lcp:
                best_lcp = lcp
                best_entry = entry

        if best_entry is not None and best_lcp >= self.MIN_CACHE_CHARS and best_entry.anchors_c:
            safe_end = best_lcp - self.margin_chars
            # Pick a clean splice anchor (c1, tok1) strictly inside safe_end - 64
            max_c1 = safe_end - 64
            a1_pos = bisect.bisect_right(best_entry.anchors_c, max_c1) - 1
            chosen_a1 = -1
            while a1_pos >= 1:
                c1 = best_entry.anchors_c[a1_pos]
                tok1 = best_entry.anchors_t[a1_pos]
                if tok1 + self.VERIFY_K <= len(best_entry.ids) and _is_clean_ascii_boundary(text, c1):
                    chosen_a1 = a1_pos
                    break
                a1_pos -= 1

            if chosen_a1 >= 1:
                c1 = best_entry.anchors_c[chosen_a1]
                tok1 = best_entry.anchors_t[chosen_a1]
                # Pick warm-up anchor (c0, tok0) at least WARMUP_CHARS before c1
                a0_pos = bisect.bisect_right(best_entry.anchors_c, c1 - self.WARMUP_CHARS) - 1
                if a0_pos >= 0:
                    c0 = best_entry.anchors_c[a0_pos]
                    # Only take incremental path when tail is meaningfully shorter than full text
                    if c0 > 0 and (len(text) - c0) < int(0.75 * len(text)):
                        tail_ids, tail_t2c, tail_c2t = encode_full_fn(text[c0:])
                        rel_c1 = c1 - c0
                        j = tail_c2t(rel_c1)
                        if j is not None and j + self.VERIFY_K <= len(tail_ids):
                            sp_j = tail_t2c(j)
                            sp_end = tail_t2c(j + self.VERIFY_K - 1)
                            if (
                                sp_j is not None
                                and sp_end is not None
                                and sp_j[0] == rel_c1
                                and c0 + sp_end[1] <= safe_end
                                and tail_ids[j : j + self.VERIFY_K] == best_entry.ids[tok1 : tok1 + self.VERIFY_K]
                            ):
                                ids = best_entry.ids[:tok1] + tail_ids[j:]
                                ac, at = self._merge_anchors(
                                    best_entry.anchors_c,
                                    best_entry.anchors_t,
                                    chosen_a1,
                                    tok1,
                                    c0,
                                    j,
                                    len(tail_ids),
                                    tail_t2c,
                                    len(ids),
                                )
                                self._put(_PrefixEntry(text, ids, ac, at))
                                with self._lock:
                                    self.hits_incremental += 1
                                return list(ids)
                        with self._lock:
                            self.fallbacks += 1

        # Full tokenization fallback / cold miss
        ids, t2c, _ = encode_full_fn(text)
        ac, at = self._sample_anchors(len(ids), t2c)
        self._put(_PrefixEntry(text, ids, ac, at))
        with self._lock:
            self.misses += 1
        return list(ids)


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

    def render_chat(self, messages, tools=None, add_generation_prompt=True, reasoning_effort="medium", extra=None):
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
        kwargs = dict(extra or {})
        kwargs.update(
            messages=norm_msgs,
            tools=tools,
            add_generation_prompt=add_generation_prompt,
            reasoning_effort=reasoning_effort,
            bos_token=self.bos_token or "",
            eos_token=self.eos_token or "",
        )
        return self.chat_tpl.render(**kwargs)


class CheckpointTokenizer(BPETokenizer):
    """Use the local HF template and exact pre-tokenizer for byte-level BPE models."""

    def __init__(self, model_dir):
        from transformers import AutoTokenizer

        super().__init__(model_dir)
        self.hf = AutoTokenizer.from_pretrained(model_dir, local_files_only=True, trust_remote_code=False)
        self._rust_tok = getattr(self.hf, "_tokenizer", None)
        max_added = max((len(k) for k in self.added_special), default=32)
        self._prefix_cache = IncrementalPrefixCache(max_added_len=max_added)

    def _encode_rust_with_spans(self, text: str):
        # The Rust batch binding releases the GIL, even for one prompt.
        enc = self._rust_tok.encode_batch([text], add_special_tokens=False)[0]
        return enc.ids, enc.token_to_chars, enc.char_to_token

    def encode(self, text, add_bos=False):
        if not text:
            ids = []
        elif self._rust_tok is not None:
            ids = self._prefix_cache.encode(text, self._encode_rust_with_spans)
        else:
            ids = self.hf.encode(text, add_special_tokens=False)
        if add_bos and self.bos_id is not None and ids[:1] != [self.bos_id]:
            ids.insert(0, self.bos_id)
        return ids

    def chat_ids(self, request):
        # A template may put a document marker before BOS. Never add another BOS.
        options = dict(_template_kwargs(request))
        options.update({k: request[k] for k in ("reasoning_effort",) if k in request})
        if _tools_active(request):
            options["tools"] = request["tools"]
        if self._rust_tok is not None:
            rendered = self.hf.apply_chat_template(
                request.get("messages", []),
                add_generation_prompt=request.get("add_generation_prompt", True),
                tokenize=False,
                **options,
            )
            return self.encode(rendered, add_bos=False)
        return self.hf.apply_chat_template(
            request.get("messages", []),
            add_generation_prompt=request.get("add_generation_prompt", True),
            tokenize=True,
            return_dict=False,
            **options,
        )


def _tools_active(req):
    return bool(req.get("tools")) and req.get("tool_choice") != "none"


def _template_kwargs(req):
    """chat_template_kwargs plus a top-level enable_thinking (validate_tool_request rejects disagreements)."""
    kw = dict(req.get("chat_template_kwargs") or {})
    if req.get("enable_thinking") is not None:
        kw["enable_thinking"] = req["enable_thinking"]
    return kw


def _special_id(tok, text):
    tid = tok.added_special.get(text)
    if tid is None:
        tid = tok.vocab.get(text)
    return -1 if tid is None else int(tid)


def _chat_tool_parser(tok, req, prompt_ids):
    """PlasmToolParser for one chat request: starts in reasoning when the prompt ends inside an open <think>."""
    ids = {
        "think": _special_id(tok, "<think>"),
        "think_end": _special_id(tok, "</think>"),
        "tool_call": _special_id(tok, "<tool_call>"),
        "tool_call_end": _special_id(tok, "</tool_call>"),
    }
    open_think = False
    for tid in reversed(prompt_ids[-4:]):
        if tid == ids["think_end"] >= 0:
            break
        if tid == ids["think"] >= 0:
            open_think = True
            break
    return make_tool_parser(
        ids,
        open_think,
        _tools_active(req),
        max_calls=1 if req.get("parallel_tool_calls") is False else 0,
        tools=req.get("tools") if _tools_active(req) else None,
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
        raw = _json_dumps_bytes(obj)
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
        # Tool arguments can contain integers beyond the 64-bit range.
        # Preserve their decimal values when rendering the chat template.
        req_obj = json.loads(self.rfile.read(clen).decode("utf-8"))

        tok = self.server.tok
        model = req_obj.get("model", self.server.model_name)
        max_tokens = int(req_obj.get("max_tokens") or req_obj.get("max_completion_tokens") or 256)
        stream = bool(req_obj.get("stream", False))
        ignore_eos = bool(req_obj.get("ignore_eos", False))
        temperature = float(req_obj.get("temperature", 0.0))

        if is_chat:
            if not isinstance(req_obj, dict):
                self._send_json(400, {"error": "body must be a JSON object"})
                return
            tc_err = validate_tool_request(req_obj)
            if tc_err:
                self._send_json(400, {"error": tc_err})
                return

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
                    tools=req_obj.get("tools") if _tools_active(req_obj) else None,
                    add_generation_prompt=req_obj.get("add_generation_prompt", True),
                    reasoning_effort=req_obj.get("reasoning_effort", "medium"),
                    extra=_template_kwargs(req_obj),
                )
            except (ValueError, TypeError, jinja2.TemplateError) as e:
                self._send_json(400, {"error": str(e)})
                return
            has_bos = bool(tok.bos_token and rendered.startswith(tok.bos_token))
            prompt_ids = tok.encode(rendered, add_bos=(not has_bos))
        else:
            prompt = req_obj.get("prompt", "")
            if isinstance(prompt, list):
                prompt = prompt[0] if prompt else ""
            prompt_ids = tok.encode(str(prompt), add_bos=True)

        be_body = _json_dumps_bytes(
            {
                "model": model,
                "prompt_token_ids": prompt_ids,
                "max_tokens": max_tokens,
                "stream": True,
                "ignore_eos": ignore_eos,
                "temperature": temperature,
            }
        )

        conn = http.client.HTTPConnection(
            self.server.backend_host, self.server.backend_port, timeout=self.server.backend_timeout
        )
        try:
            conn.connect()
            if conn.sock is not None:
                conn.sock.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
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

                def send_sse(payload: bytes | str):
                    pl_b = payload if isinstance(payload, bytes) else payload.encode("utf-8")
                    chunk = b"data: " + pl_b + b"\n\n"
                    self.wfile.write(f"{len(chunk):x}\r\n".encode("ascii") + chunk + b"\r\n")
                    self.wfile.flush()

                utf8_dec = codecs.getincrementaldecoder("utf-8")("replace")
                comp_toks = 0
                finish_reason = "length"
                first_chunk = True
                tp = _chat_tool_parser(tok, req_obj, prompt_ids) if is_chat else None

                def chat_chunk(delta, finish=None):
                    return {
                        "id": req_id,
                        "object": "chat.completion.chunk",
                        "created": created,
                        "model": model,
                        "choices": [{"index": 0, "delta": delta, "finish_reason": finish}],
                    }

                def send_parsed():
                    r_d, c_d, calls = tp.take()
                    if r_d:
                        send_sse(_json_dumps_bytes(chat_chunk({"reasoning_content": r_d})))
                    if c_d:
                        send_sse(_json_dumps_bytes(chat_chunk({"content": c_d})))
                    if calls:
                        send_sse(_json_dumps_bytes(chat_chunk({"tool_calls": calls})))

                if tp is not None:
                    send_sse(_json_dumps_bytes(chat_chunk({"role": "assistant", "content": ""})))
                    first_chunk = False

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
                    obj = _json_loads(pl.encode("utf-8"))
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
                        b = b"" if tid in tok.special_ids else (tok.id_to_bytes.get(tid) or b"")
                        if tp is not None:
                            tp.feed(tid, b)
                        elif b:
                            step_bytes.extend(b)
                    if tp is not None:
                        send_parsed()
                        if hit_eos:
                            break
                        continue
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
                        send_sse(_json_dumps_bytes(chunk_obj))
                    if hit_eos:
                        break

                if tp is not None:
                    tp.finish(finish_reason == "length")
                    send_parsed()
                    finish_reason = tp.finish_reason
                    fin_choice = {"index": 0, "delta": {}, "finish_reason": finish_reason}
                    if tp.truncated:
                        fin_choice["truncated_tool_call"] = True
                else:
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
                send_sse(_json_dumps_bytes(fin_obj))
                send_sse(b"[DONE]")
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
                    obj = _json_loads(pl.encode("utf-8"))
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

                choice_extra = {}
                if is_chat:
                    tp = _chat_tool_parser(tok, req_obj, prompt_ids)
                    for tid in gen_ids:
                        tp.feed(tid, b"" if tid in tok.special_ids else (tok.id_to_bytes.get(tid) or b""))
                    tp.finish(finish_reason == "length")
                    reasoning, full_text, calls = tp.take()
                    finish_reason = tp.finish_reason
                    message = {"role": "assistant", "content": full_text if (full_text or not calls) else None}
                    if reasoning:
                        message["reasoning_content"] = reasoning
                    if calls:
                        message["tool_calls"] = calls
                    if tp.truncated:
                        choice_extra["truncated_tool_call"] = True
                else:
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
                        "choices": [{"index": 0, "message": message, "finish_reason": finish_reason, **choice_extra}],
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
        backend_timeout=args.backend_timeout,
    )
    print(
        f"OpenAI proxy listening on http://{args.host}:{args.port} -> {args.backend_host}:{args.backend_port}",
        flush=True,
    )
    srv.serve_forever()


if __name__ == "__main__":
    main()
