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
import unicodedata
import urllib.parse
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import jinja2
import jinja2.ext
import jinja2.nodes
from jinja2.compiler import CodeGenerator, optimizeconst
from jinja2.sandbox import ImmutableSandboxedEnvironment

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
    lib.plasm_tool_request_options.restype = ctypes.c_int
    lib.plasm_tool_request_options.argtypes = [
        ctypes.c_char_p,
        ctypes.c_size_t,
        ctypes.POINTER(ctypes.c_int),
        ctypes.POINTER(ctypes.c_int),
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


def _name_valid(s):
    """plasm_tool_name_valid: non-empty, no control characters (NUL included), no '<' or '>'."""
    return isinstance(s, str) and bool(s) and not any(c < " " or c in "<>\x7f" for c in s)


def _skip_ws(b, i, end=None):
    end = len(b) if end is None else end
    while i < end and b[i] in _ASCII_WS:
        i += 1
    return i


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

    def _parse_xml(self, b):
        """The Qwen4 XML grammar only (see parse_xml in tool_call.c): [(name, arguments JSON)] or None."""
        out = []
        n = len(b)
        pos = _skip_ws(b, 0)
        if pos == n:
            return None
        while pos < n:
            if not b.startswith("<function=", pos):
                return None
            gt = b.find(">", pos + 10)
            if gt < 0:
                return None
            name = b[pos + 10 : gt].strip(_ASCII_WS)
            fe = b.find("</function>", gt + 1)
            if not _name_valid(name) or fe < 0 or b.find("<function=", gt + 1, fe) >= 0:
                return None
            args = []  # [key, json value]
            q = _skip_ws(b, gt + 1, fe)
            while q < fe:
                if not b.startswith("<parameter=", q, fe):
                    return None
                kg = b.find(">", q + 11, fe)
                if kg < 0:
                    return None
                key = b[q + 11 : kg].strip(_ASCII_WS)
                vs = kg + 1
                pe = b.find("</parameter>", vs, fe)
                if not key or "<" in key or "\n" in key or pe < 0 or b.find("<parameter=", vs, pe) >= 0:
                    return None
                val = b[vs:pe]
                val = val.removeprefix("\n")
                val = val.removesuffix("\n")
                jv = self._convert(val, self._param_types(name, key))
                for a in args:
                    if a[0] == key:
                        a[1] = jv
                        break
                else:
                    args.append([key, jv])
                q = _skip_ws(b, pe + 12, fe)
            out.append((name, "{" + ",".join(json.dumps(k, ensure_ascii=False) + ":" + v for k, v in args) + "}"))
            pos = _skip_ws(b, fe + 11)
        return out

    @staticmethod
    def _json_call(o):
        if not isinstance(o, _Pairs):
            return None
        f = o.get("function")
        src = f if isinstance(f, _Pairs) else o
        name = src.get("name")
        if type(name) is not str or not _name_valid(name):  # a _RawNum is a str subclass: numbers are not names
            return None
        a = src.get("arguments", _MISSING)
        if a is _MISSING:
            a = src.get("parameters")
        if type(a) is str:
            try:
                a = _jloads(a)
            except ValueError:
                return None
        if a is None:
            return name, "{}"
        if isinstance(a, _Pairs):
            return name, _jdump(a)
        return None

    def _body_to_content(self, raw, closed):
        s = self.sec[0]
        s.push(b"<tool_call>")
        s.push(raw.encode("utf-8"))
        if closed:
            s.push(b"</tool_call>")

    def _finish_body(self, closed):
        raw = bytes(self.body).decode("utf-8", "replace")
        self.body = bytearray()
        t = raw.strip(_ASCII_WS)
        calls = None
        if t and t[0] in "{[":
            try:
                r = _jloads(t)
            except ValueError:
                r = None
            if isinstance(r, _Pairs):
                c = self._json_call(r)
                calls = [c] if c else None
            elif isinstance(r, list) and r:
                calls = [self._json_call(x) for x in r]
                if not all(calls):
                    calls = None
        elif t.startswith("<function="):
            calls = self._parse_xml(t)
        if calls:
            for name, args in calls:
                self._add_call(name, args)
        else:
            self._body_to_content(raw, closed)

    def feed(self, tid, piece):
        if self.finished:
            return
        ids = self.ids
        if tid == ids["think"] >= 0:
            if self.state == 0:
                self.sec[0].end(True)
                self.state = 1
                self.sec[1].at_start = True
            elif self.state == 2:
                self.body.extend(b"<think>")
            return
        if tid == ids["think_end"] >= 0:
            if self.state == 1:
                self.sec[1].end(True)
                self.state = 0
                self.sec[0].at_start = True
            elif self.state == 2:
                self.body.extend(b"</think>")
            return
        is_tc = tid == ids["tool_call"] >= 0
        is_tce = tid == ids["tool_call_end"] >= 0
        if not is_tc and not is_tce:
            if not piece:
                return
            if self.state == 2:
                self.body.extend(piece)
            else:
                self.sec[self.state].push(piece)
            return
        tag = b"<tool_call>" if is_tc else b"</tool_call>"
        # tools off, or inside reasoning: the markup stays text; only a call opened in content is executable
        if not self.tools_enabled or self.state == 1:
            self.sec[1 if self.state == 1 else 0].push(tag)
            return
        if is_tc:
            if self.state == 2:  # a second <tool_call> before </tool_call>: the first one never closed
                self._body_to_content(bytes(self.body).decode("utf-8", "replace"), False)
            else:
                self.sec[0].end(True)
            self.state = 2
            self.body = bytearray()
            return
        if self.state == 2:
            self._finish_body(True)
            self.state = 0
            self.sec[0].at_start = True
        else:  # a stray </tool_call> in content
            self.sec[0].push(tag)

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


_EFFORTS = ("off", "low", "high", "xhigh")
TEMPLATE_KWARGS = ("enable_thinking", "reasoning_effort", "preserve_thinking")


def _py_request_options(req):
    """Pure-Python plasm_tool_request_options: (error message or None, effort name, preserve_thinking)."""
    if not isinstance(req, dict):
        return "body must be a JSON object", None, None
    kw = req.get("chat_template_kwargs")
    if kw is not None and not isinstance(kw, dict):
        return "chat_template_kwargs must be an object", None, None
    for k in kw or {}:
        if k not in TEMPLATE_KWARGS:
            key = k.split("\0", 1)[0].encode("utf-8")[:64].decode("utf-8", "ignore")
            return (
                "chat_template_kwargs.%s is not supported; allowed keys: enable_thinking, reasoning_effort, "
                "preserve_thinking" % key,
                None,
                None,
            )
    tools = req.get("tools")
    if tools is not None:
        if not isinstance(tools, list):
            return "tools must be an array", None, None
        for t in tools:
            if not isinstance(t, dict):
                return "each tool must be an object", None, None
            ty = t.get("type")
            if ty is not None and ty != "function":
                return 'only tools of type "function" are supported', None, None
            f = _tool_function(t)
            if f is None:
                return 'each tool needs a "function" object', None, None
            name = f.get("name")
            if not isinstance(name, str) or not name:
                return 'each tool function needs a non-empty "name"', None, None
            if not _name_valid(name):
                return "tool function names must not contain control characters, '<' or '>'", None, None
            if f.get("parameters") is not None and not isinstance(f.get("parameters"), dict):
                return 'tool function "parameters" must be a JSON Schema object', None, None
            if f.get("strict") is True or t.get("strict") is True:
                return (
                    (
                        "strict: true tool schemas need constrained decoding, which this server does not support "
                        "yet; omit strict or set it to false"
                    ),
                    None,
                    None,
                )
    tc = req.get("tool_choice")
    if tc is not None:
        if isinstance(tc, str):
            if tc == "required":
                return (
                    (
                        'tool_choice "required" needs constrained decoding, which this server does not support yet; '
                        'use "auto" or "none"'
                    ),
                    None,
                    None,
                )
            if tc not in ("auto", "none"):
                return 'tool_choice must be "auto" or "none"', None, None
        elif isinstance(tc, dict):
            return (
                (
                    "a named tool_choice needs constrained decoding, which this server does not support yet; "
                    'use "auto" or "none"'
                ),
                None,
                None,
            )
        else:
            return 'tool_choice must be "auto" or "none"', None, None
    ptc = req.get("parallel_tool_calls")
    if ptc is not None and not isinstance(ptc, bool):
        return "parallel_tool_calls must be a boolean", None, None

    def pick(key):
        a = req.get(key)
        b = kw.get(key) if isinstance(kw, dict) else None
        if a is not None and b is not None and (type(a) is not type(b) or isinstance(a, (dict, list)) or a != b):
            return None, "%s and chat_template_kwargs.%s disagree" % (key, key)
        return (a if a is not None else b), None

    re_, err = pick("reasoning_effort")
    if err:
        return err, None, None
    et, err = pick("enable_thinking")
    if err:
        return err, None, None
    if et is not None and not isinstance(et, bool):
        return "enable_thinking must be a boolean", None, None
    eff = None
    if re_ is not None:
        if type(re_) is not str or (re_ != "none" and re_ not in _EFFORTS):
            return 'reasoning_effort must be one of "off", "low", "high", "xhigh"', None, None
        eff = "off" if re_ == "none" else re_
    if et is False:
        if eff not in (None, "off"):
            return "enable_thinking is false but reasoning_effort asks for reasoning", None, None
        eff = "off"
    elif et is True:
        if eff == "off":
            return 'enable_thinking is true but reasoning_effort is "off"', None, None
        if eff is None:
            eff = "high"
    pt, err = pick("preserve_thinking")
    if err:
        return err, None, None
    if pt is not None and not isinstance(pt, bool):
        return "preserve_thinking must be a boolean", None, None
    return None, eff or "off", pt is not False


def _py_validate_request(req):
    """Pure-Python plasm_tool_validate_request(check_effort = 1). Returns an error message or None."""
    return _py_request_options(req)[0]


def request_options(req):
    """(error message or None, reasoning effort, preserve_thinking) for a chat request, resolved once.

    The same rules as the native front (plasm_chat_resolve_options): effort "off" (default), "low", "high",
    "xhigh"; "none" means "off"; top level and chat_template_kwargs must agree; anything else is a 400."""
    if _TC_LIB is None or not isinstance(req, dict):
        return _py_request_options(req)
    try:
        raw = json.dumps(req, allow_nan=False).encode("utf-8")
    except ValueError:  # NaN / Infinity: not JSON for the C parser; the checks do not depend on them
        return _py_request_options(req)
    err = ctypes.create_string_buffer(512)
    eff = ctypes.c_int(0)
    pt = ctypes.c_int(1)
    rc = _TC_LIB.plasm_tool_request_options(raw, len(raw), ctypes.byref(eff), ctypes.byref(pt), err, len(err))
    if rc:
        return err.value.decode("utf-8", "replace"), None, None
    return None, _EFFORTS[eff.value], bool(pt.value)


def validate_tool_request(req):
    """None, or the 400 message for tools / tool_choice / strict / chat_template_kwargs / reasoning options."""
    return request_options(req)[0]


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


def _hf_tojson(x, ensure_ascii=False, indent=None, separators=None, sort_keys=False):
    return json.dumps(x, ensure_ascii=ensure_ascii, indent=indent, separators=separators, sort_keys=sort_keys)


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


# ---------------------------------------------------------------------------------------------------------------
# Trusted template text vs untrusted request text (anti-injection). The chat template prints request strings
# (message content, reasoning, tool definitions, tool call names, argument keys and values) next to its own
# markup, and string concatenation erases the boundary between them: two content parts "<|im_" + "end|>", an
# argument key "<|im_end|" before the template's ">", or a value the template transforms ("THINK" | lower inside
# "<" and ">") spell a control token that no request string holds. So the template is compiled with a code
# generator that tracks provenance instead of touching the request: the template's own text, its string constants
# and the tokenizer's bos / eos tokens are _Trusted strings that carry the character spans they own, and +, ~,
# output, macro / block / {% set %} buffers and strip / trim keep those spans. Anything else - every request value,
# every filter or method result (lower, split, replace, slicing, format, tojson, ...) - is plain text with no
# span, whatever it spells (join keeps the spans of its items and separator). Request objects reach the template
# unmodified (lookups, defaults, membership and equality are exactly the template's). After rendering, a control
# literal is a control id only when all of its characters are trusted; every other character is encoded as plain
# text, with no added-token matching, and checked at the id level: no protected id (added tokens, BOS, EOS, the
# reasoning and tool-call tokens, mergeable or not) ever stands for plain text, whatever the normalizer or the
# merges make of it (see BPETokenizer._init_controls and CheckpointTokenizer._encode_checked).
# ---------------------------------------------------------------------------------------------------------------

_ROLES = ("system", "developer", "user", "assistant", "tool")


# A _Trusted string's spans are a persistent tree, never copied when the string is: a leaf ("L", spans), a
# concatenation ("C", ((offset, length, node), ...)) of the trusted pieces of a join, or a window ("S", node, a, b)
# of one node (strip / trim). Concatenation and strip are O(pieces) whatever the spans beneath them, so a template
# that accumulates text in a loop ({% set ns.s = ns.s ~ key ~ ',' %}) stays linear; the spans are flattened once,
# when the rendered prompt is encoded (or when a filter needs them).


def _flatten_spans(node, n):
    """The sorted, disjoint (start, end) spans of a span tree over a string of length n (adjacent spans merge).
    Iterative, and a subtree outside the window being read is never entered."""
    out = []
    stack = [(node, 0, 0, n)]  # node, absolute position of its 0, window [lo, hi) in its coordinates
    while stack:
        nd, sh, lo, hi = stack.pop()
        kind = nd[0]
        if kind == "L":
            for x, y in nd[1]:
                x, y = max(x, lo), min(y, hi)
                if x < y:
                    if out and out[-1][1] == x + sh:
                        out[-1] = (out[-1][0], y + sh)
                    else:
                        out.append((x + sh, y + sh))
        elif kind == "C":
            for off, ln, ch in reversed(nd[1]):
                x, y = max(lo - off, 0), min(hi - off, ln)
                if x < y:
                    stack.append((ch, sh + off, x, y))
        else:  # "S": the window [a, b) of a node, shifted to 0
            _, ch, a, b = nd
            x, y = lo + a, min(hi + a, b)
            if x < y:
                stack.append((ch, sh - a, x, y))
    return tuple(out)


# char::is_whitespace (Unicode White_Space): what tokenizers' lstrip / rstrip consume next to an added token
_RUST_WS = "\t\n\x0b\x0c\r \x85\xa0\u1680" + "".join(map(chr, range(0x2000, 0x200B))) + "\u2028\u2029\u202f\u205f\u3000"
_OTHER_ALPHA_SO = ((0x24B6, 0x24E9), (0x1F130, 0x1F149), (0x1F150, 0x1F169), (0x1F170, 0x1F189))


def _word_char(c):
    """a regex \\w character (Alphabetic, marks, decimal digits, connector punctuation, joiners): what a
    single_word added token must not touch"""
    cat = unicodedata.category(c)
    if cat[0] in "LM" or cat in ("Nd", "Nl", "Pc") or c in "\u200c\u200d":
        return True
    o = ord(c)
    return cat == "So" and any(a <= o <= b for a, b in _OTHER_ALPHA_SO)


def _touches(left, right):
    """a single_word added token with these neighbouring characters ("" for none) touches a word character"""
    return bool(left) and _word_char(left) or bool(right) and _word_char(right)


def _identity(s):
    return s


def _norm_forms(nz):
    """the Unicode normalization forms a tokenizer.json normalizer applies, in order (a Sequence's included)"""
    if not isinstance(nz, dict):
        return ()
    if nz.get("type") == "Sequence":
        return tuple(f for n in nz.get("normalizers") or () for f in _norm_forms(n))
    return (nz["type"],) if nz.get("type") in ("NFC", "NFD", "NFKC", "NFKD") else ()


def _literal_re(lits):
    """the regex matching any of lits, longest first (None: no literal)"""
    srt = sorted(lits, key=len, reverse=True)
    return re.compile("|".join(map(re.escape, srt))) if srt else None


class _Lit(str):
    """a control literal of a split prompt: its text and the control id it is (tid)"""

    def __new__(cls, s, tid):
        o = super().__new__(cls, s)
        o.tid = tid
        return o


class _Trusted(str):
    """Rendered template text with the character spans the template itself produced (see the span tree above)."""

    def __new__(cls, s, node=None):
        o = str.__new__(cls, s)
        o._t = ("L", ((0, len(o)),)) if node is None else node
        return o

    @property
    def spans(self):
        f = self.__dict__.get("_flat")
        if f is None:
            f = self._flat = _flatten_spans(self._t, len(self))
        return f

    def __add__(self, other):
        return _pjoin((self, other)) if isinstance(other, str) else NotImplemented

    def __radd__(self, other):  # str + _Trusted: Python tries the subclass's reflected method first
        return _pjoin((other, self)) if isinstance(other, str) else NotImplemented

    def _sub(self, a, b):
        if a == 0 and b == len(self):
            return self
        s = str.__getitem__(self, slice(a, b))
        return _Trusted(s, ("S", self._t, a, b)) if s else s

    def strip(self, chars=None):
        a = len(self) - len(str.lstrip(self, chars))
        return self._sub(a, max(a, len(str.rstrip(self, chars))))

    def lstrip(self, chars=None):
        return self._sub(len(self) - len(str.lstrip(self, chars)), len(self))

    def rstrip(self, chars=None):
        return self._sub(0, len(str.rstrip(self, chars)))


def _pjoin(seq):
    """ "".join keeping the trusted spans of _Trusted pieces: O(pieces), the pieces' span trees are shared."""
    parts, kids, n = [], [], 0
    for x in seq:
        if type(x) is _Trusted:
            kids.append((n, len(x), x._t))
        parts.append(x)
        n += len(x)
    s = "".join(parts)
    if not kids:
        return s
    if len(kids) == 1 and kids[0][0] == 0 and kids[0][1] == n:
        return _Trusted(s, kids[0][2])
    return _Trusted(s, ("C", tuple(kids)))


def _pout(v):
    """An expression's output: a _Trusted value keeps its spans, anything else is plain text (str(v), as Jinja)."""
    return v if type(v) is _Trusted else str(v)


@jinja2.pass_environment
def _pjoin_filter(environment, value, d="", attribute=None):
    """Jinja's join (autoescape off: str(d).join(map(str, value))) keeping the spans of trusted items and of a
    trusted separator: [bos_token, content, eos_token] | join('') keeps BOS and EOS markup, content stays text."""
    if attribute is not None:
        from jinja2.filters import make_attrgetter

        value = map(make_attrgetter(environment, attribute), value)
    sep = d if type(d) is _Trusted else str(d)
    out = []
    for i, x in enumerate(value):
        if i:
            out.append(sep)
        out.append(_pout(x))
    return _pjoin(out)


class _GenerationExtension(jinja2.ext.Extension):
    """{% generation %} ... {% endgeneration %} as Transformers' AssistantTracker parses it (a call block that
    renders its body unchanged), so whitespace control on the tags ({%- generation -%}) trims as it does there."""

    tags = frozenset({"generation"})

    def parse(self, parser):
        lineno = next(parser.stream).lineno
        body = parser.parse_statements(("name:endgeneration",), drop_needle=True)
        return jinja2.nodes.CallBlock(self.call_method("_generation_support"), [], [], body).set_lineno(lineno)

    def _generation_support(self, caller):
        return caller()


_CONST_COLLECTIONS = (list, tuple, set, frozenset, dict)


def _const_has_str(v):
    if isinstance(v, str):
        return True
    if isinstance(v, dict):
        return any(_const_has_str(k) or _const_has_str(x) for k, x in v.items())
    return isinstance(v, _CONST_COLLECTIONS) and any(_const_has_str(x) for x in v)


def _trusted_const(v):
    """A compile-time constant (Jinja's optimizer folds ['<|im_start|>', '<|im_end|>'] into one) with its strings
    as _Trusted: only template source reaches a constant, request values never do."""
    if isinstance(v, str):
        return _Trusted(v) if v else v
    if isinstance(v, dict):
        return {_trusted_const(k): _trusted_const(x) for k, x in v.items()}
    if isinstance(v, _CONST_COLLECTIONS):
        return type(v)(_trusted_const(x) for x in v)
    return v


class _ProvenanceCodeGenerator(CodeGenerator):
    """Jinja's code generator with template text and string constants as _Trusted, provenance-keeping output and
    ~, and no other change (autoescape is off in both environments below)."""

    def visit_Const(self, node, frame):
        val = node.as_const(frame.eval_ctx)
        if isinstance(val, str):
            self.write(f"environment.trusted({val!r})")
        elif _const_has_str(val):  # a constant-folded collection: its strings are template literals too
            self.write("environment.trusted_const(")
            super().visit_Const(node, frame)
            self.write(")")
        else:
            super().visit_Const(node, frame)

    def visit_TemplateData(self, node, frame):
        self.write(f"environment.trusted({node.data!r})")

    def _output_const_repr(self, group):
        return f"environment.trusted({''.join(map(str, group))!r})"

    def _output_child_pre(self, node, frame, finalize):
        self.write("environment.out(")
        if finalize.src is not None:
            self.write(finalize.src)

    @optimizeconst
    def visit_Concat(self, node, frame):
        self.write("environment.concat(map(environment.out, (")
        for arg in node.nodes:
            self.visit(arg, frame)
            self.write(", ")
        self.write(")))")


class _ProvenanceMixin:
    code_generator_class = _ProvenanceCodeGenerator
    concat = staticmethod(_pjoin)  # template output and every macro / block / {% set %} buffer
    trusted = staticmethod(_Trusted)
    trusted_const = staticmethod(_trusted_const)
    out = staticmethod(_pout)


class _ProvenanceEnvironment(_ProvenanceMixin, jinja2.Environment):
    pass


class _ProvenanceSandbox(_ProvenanceMixin, ImmutableSandboxedEnvironment):
    def wrap_str_format(self, value):
        # The sandbox rebuilds a format result with type(the format string): a computed value, so plain text.
        f = super().wrap_str_format(value)
        return None if f is None else (lambda *a, **kw: str(f(*a, **kw)))


def _compile_chat_template(src, raise_exc, hf):
    """A chat template under provenance tracking. hf: Transformers' apply_chat_template environment (immutable
    sandbox, trim_blocks and lstrip_blocks); otherwise the proxy's historical BPE-path settings."""
    exts = [_GenerationExtension, "jinja2.ext.loopcontrols"]  # generation blocks: HF training-only markup
    if hf:
        env = _ProvenanceSandbox(trim_blocks=True, lstrip_blocks=True, extensions=exts)
    else:
        env = _ProvenanceEnvironment(trim_blocks=False, lstrip_blocks=False, extensions=exts)
    env.filters["join"] = _pjoin_filter
    env.globals["raise_exception"] = raise_exc
    env.globals["strftime_now"] = lambda fmt: datetime.datetime.now(datetime.timezone.utc).strftime(fmt)
    # tojson as Transformers' chat templates have it: raw UTF-8 and no HTML escaping of < > & '
    env.filters["tojson"] = _hf_tojson
    return env.from_string(src)


def _trusted_token(s):
    return _Trusted(s) if isinstance(s, str) and s else (s or "")


def _normalize_messages(messages):
    """A copy of the messages with assistant tool call arguments as objects (both tokenizer paths).

    OpenAI-style clients send arguments as a JSON string; the Qwen4 template iterates a mapping. Integers keep
    their exact value (Python ints). Malformed arguments are a 400 (ValueError), never silently {}."""
    if not isinstance(messages, list):
        raise ValueError("messages must be a list")  # noqa: TRY004 - a 400
    out = []
    for m in messages:
        if not isinstance(m, dict):
            raise ValueError("each message must be an object")  # noqa: TRY004 - a 400
        role = m.get("role")
        if type(role) is not str or role not in _ROLES:  # before rendering: a template may print it
            raise ValueError("unsupported role; supported roles are system, developer, user, assistant and tool")
        tcs = m.get("tool_calls")
        if tcs is not None:
            if not isinstance(tcs, list):
                raise ValueError("assistant tool_calls must be an array")
            norm = []
            for tc in tcs:
                fn = tc.get("function") if isinstance(tc, dict) else None
                if not isinstance(fn, dict):
                    raise ValueError('each assistant tool call needs a "function" object')  # noqa: TRY004 - a 400
                if not _name_valid(fn.get("name")):
                    raise ValueError("each assistant tool call needs a function name without control characters")
                a = fn.get("arguments")
                if isinstance(a, str):  # a JSON text: it must hold an object ("null", "[]", "1" are a 400)
                    a = a.strip(_ASCII_WS)
                    if not a:
                        a = {}
                    else:
                        try:
                            a = json.loads(a, parse_constant=_reject_constant)
                        except (ValueError, RecursionError):
                            raise ValueError("tool call arguments must be a JSON object") from None
                        if not isinstance(a, dict):
                            raise ValueError("tool call arguments must be a JSON object")
                elif a is None:  # absent or JSON null: no arguments
                    a = {}
                if not isinstance(a, dict):
                    raise ValueError("tool call arguments must be a JSON object")  # noqa: TRY004 - a 400
                norm.append({**tc, "function": {**fn, "arguments": a}})
            m = {**m, "tool_calls": norm}
        out.append(m)
    return out


class BPETokenizer:
    _reconciles = False  # the token tables are final once read (CheckpointTokenizer: after reconciliation)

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
        self.added_rules = {}  # id -> (lstrip, rstrip, single_word): how the tokenizer matches the added token
        self.added_normalized = set()  # added ids matched on the normalized text (after the normalizer)
        for item in data.get("added_tokens", []):
            content = item["content"]
            # tokenizers gives an added token that is a base-vocabulary key that entry's id, whatever id
            # tokenizer.json serialized for it (a stale "ĊĊ" at 266 is the base "ĊĊ" at 256), and keeps the first
            # registration of a content
            if content in self.added_special:
                continue
            tid = self.vocab.get(content, item["id"])
            self.added_special[content] = tid
            self.added_ids[tid] = content
            special = item.get("special", True)
            if special:
                self.special_ids.add(tid)
            self.id_to_tok[tid] = content
            self.added_rules[tid] = (bool(item.get("lstrip")), bool(item.get("rstrip")), bool(item.get("single_word")))
            if item.get("normalized", not special):
                self.added_normalized.add(tid)
        # the Unicode normalization forms, in order, normalized added tokens are matched after (their single_word
        # boundaries), a Sequence's included
        self._norm_forms = _norm_forms(data.get("normalizer"))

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

        self._index()

        # Pre-tokenizer regex (approximate tiktoken / GPT-4 / Llama3 splitting)
        self.word_re = re.compile(r"\s+\S+|\S+|\s+")

        # Load BOS/EOS metadata from generation_config.json / tokenizer_config.json / special_tokens_map.json /
        # config.json
        gcfg = _load_json_opt(os.path.join(model_dir, "generation_config.json"))
        tcfg = _load_json_opt(os.path.join(model_dir, "tokenizer_config.json"))
        smap = _load_json_opt(os.path.join(model_dir, "special_tokens_map.json"))
        mcfg = _load_json_opt(os.path.join(model_dir, "config.json"))

        # The configured BOS / EOS tokens: vocabulary symbols, kept apart from the strings the template sees, which
        # are derived from the resolved ids when none is configured (see _resolve_bos_eos). As Transformers loads
        # them: special_tokens_map.json overrides tokenizer_config.json, unless tokenizer_config.json has an
        # added_tokens_decoder (then special_tokens_map.json is not read).
        srcs = (tcfg,) if "added_tokens_decoder" in tcfg else (smap, tcfg)
        self._cfg_bos = next(filter(None, (_extract_tok_str(c.get("bos_token")) for c in srcs)), None)
        self._cfg_eos = next(filter(None, (_extract_tok_str(c.get("eos_token")) for c in srcs)), None)
        self.bos_token = self.eos_token = None
        self._extra_controls = set()  # control ids the checkpoint's tokenizer adds (see CheckpointTokenizer)

        # explicit generation metadata (None: not given); the tokenizer's own BOS / EOS tokens are added to it
        bos_id = gcfg.get("bos_token_id")
        self._meta_bos = bos_id if bos_id is not None else mcfg.get("bos_token_id")
        eos = gcfg.get("eos_token_id")
        self._meta_eos = eos if eos is not None else mcfg.get("eos_token_id")
        if not self._reconciles:  # (a checkpoint resolves them over the loaded tokenizer's tables only)
            self._resolve_bos_eos()
            self._init_controls()

        # Load chat template from chat_template.jinja or tokenizer_config.json
        tpl_src = None
        jinja_path = os.path.join(model_dir, "chat_template.jinja")
        if os.path.isfile(jinja_path):
            with open(jinja_path, "r", encoding="utf-8") as f:
                tpl_src = f.read()
        elif isinstance(tcfg.get("chat_template"), str):
            tpl_src = tcfg["chat_template"]

        self.chat_src = None
        self.chat_tpl = None
        if tpl_src is not None:
            self.set_chat_template(tpl_src)

    def _index(self):
        """id_to_tok, id_to_bytes (O(1) streaming decode), the added-token split regex and the id bound, from the
        base vocabulary and the added tokens"""
        self._base_tok = {idx: tok for tok, idx in self.vocab.items()}  # byte-level symbols: one char per byte
        self.id_to_tok = {**self._base_tok, **self.added_ids}
        self.n_vocab = max(self.id_to_tok) + 1 if self.id_to_tok else 0  # generated ids are checked against it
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

    def _resolve_bos_eos(self, tok_bos_id=None, tok_eos_ids=()):
        """bos_id and eos_ids from the explicit generation metadata and the configured BOS / EOS tokens (with the
        final tables): every EOS any of them names is terminal; BOS is the metadata's, else the tokenizer's. The
        strings the template sees are the configured tokens, else the text of the resolved id (never a string
        derived from an earlier table)."""
        bos = self._meta_bos
        if bos is None:
            bos = tok_bos_id
        if bos is None:
            bos = self._sym_id(self._cfg_bos)
        self.bos_id = int(bos) if bos is not None else None
        eos = self._meta_eos
        eos = [] if eos is None else (eos if isinstance(eos, list) else [eos])
        # the configured EOS token is terminal too, whichever file names it
        eos = [*eos, *tok_eos_ids, self._sym_id(self._cfg_eos)]
        self.eos_ids = {int(x) for x in eos if x is not None}
        # (bos id, eos id) the template strings are derived from (None: configured); see _init_controls
        self._derived = (
            self.bos_id if self._cfg_bos is None else None,
            min(self.eos_ids) if self._cfg_eos is None and self.eos_ids else None,
        )
        self.bos_token = self._cfg_bos if self._cfg_bos is not None else self._id_text(self.bos_id)
        self.eos_token = self._cfg_eos if self._cfg_eos is not None else self._id_text(self._derived[1])

    def _sym_id(self, sym):
        """the id of a vocabulary symbol, as token metadata names one (Transformers' convert_tokens_to_ids): a
        base-vocabulary key exactly as written (a byte-level symbol, "ĊĊ" for two newlines; an added token with the
        same content has that id), else an added token's content; None when neither"""
        if not isinstance(sym, str) or not sym:
            return None
        tid = self.vocab.get(sym)
        return self.added_special.get(sym) if tid is None else tid

    def _sym_text(self, sym):
        """the text a byte-level base-vocabulary symbol stands for (None when it is not valid UTF-8)"""
        try:
            b = bytes(self.u2b[c] for c in sym)
        except KeyError:
            b = sym.encode("utf-8")
        try:
            return b.decode("utf-8")
        except UnicodeDecodeError:
            return None

    def _id_text(self, tid):
        """the text that spells a token id: an added token's content, else its base-vocabulary symbol's text"""
        if tid is None:
            return None
        if tid in self.added_ids:
            return self.added_ids[tid]
        sym = self.id_to_tok.get(tid)
        return (self._sym_text(sym) or None) if sym is not None else None

    def _text_id(self, text):
        """the base-vocabulary id of a text that is one byte-level vocabulary entry, else None (rendered text, not
        a vocabulary symbol: see _sym_id)"""
        if not isinstance(text, str) or not text:
            return None
        return self.vocab.get("".join(self.b2u[b] for b in text.encode("utf-8", "surrogatepass")))

    def _init_controls(self):
        """The control ids request text must never produce, and the literals template markup spells them with.

        Protected: every added token, BOS, every EOS id and the reasoning / tool-call tokens the output parser
        reacts to, even when one of them is an ordinary, mergeable vocabulary entry (<think> in the base vocabulary
        is reachable by BPE merges from the text "<think>"), and whether or not it is also registered as an added
        token. Template markup spells a control two ways. An added literal is matched first, like the added tokens
        it stands for: an added token's content, or a configured BOS / EOS vocabulary symbol (Transformers registers
        it as an added token: {{ eos_token }} is the id). An alias is the text of a protected base-vocabulary token
        (a secondary EOS id included, also when the same id is an added token spelled otherwise: "ĠEND" added,
        " END" merged); it is that control only where the encoding of the text around it makes it one (see
        _trusted_split). Every other character is encoded with merges into any protected base-vocabulary entry
        refused. A protected base-vocabulary token of a single byte could not be avoided, so such a tokenizer is
        refused."""
        prot = set(self.added_ids) | self.special_ids | self.eos_ids | self._extra_controls
        for t in ("<think>", "</think>", "<tool_call>", "</tool_call>"):
            tid = self._text_id(t)
            if tid is not None and t not in self.added_special:
                prot.add(tid)
        if self.bos_id is not None:
            prot.add(self.bos_id)
        added = dict(self.added_special)
        for sym in (self._cfg_bos, self._cfg_eos):
            tid = self._sym_id(sym)
            if tid is not None:
                prot.add(tid)
                added.setdefault(sym, tid)
        alias = {}  # text -> the protected base-vocabulary id the merges can make of it
        for t, tid in self.vocab.items():
            if tid in prot:
                txt = self._sym_text(t)
                if txt:
                    alias[txt] = tid
        # A BOS / EOS string derived from an id (none configured) must spell that id: its text when that is not
        # another token's literal (generation EOS ĠEND is " END", unless the added token " END" is another id),
        # else its vocabulary symbol as an added literal of its own, else nothing (as Transformers renders an
        # unconfigured token)
        for attr, tid in zip(("bos_token", "eos_token"), self._derived):
            t = getattr(self, attr)
            if tid is None or (t is not None and added.get(t, alias.get(t)) == tid):
                continue
            sym = self.id_to_tok.get(tid)
            setattr(self, attr, sym if sym and added.setdefault(sym, tid) == tid else None)
        self._added_lits, self._alias_lits = added, alias
        self.control_lits = {**alias, **added}  # every literal markup can spell a control with (added first)
        self.protected_ids = frozenset(prot)
        # every base-vocabulary entry with a protected id, added-token registration or not
        self._protected_toks = frozenset(t for t, i in self.vocab.items() if i in prot)
        for t in self._protected_toks:
            if len(t) < 2:
                raise ValueError(
                    "incompatible tokenizer: control token id %d is the single byte %r, which request text could "
                    "not avoid" % (self.vocab[t], t)
                )
        # how the tokenizer matches each added literal: (lstrip, rstrip, single_word, normalized), the rules only
        # for an added token's content; None when no literal has a rule
        info = {}
        for lit, tid in added.items():
            r = self.added_rules.get(tid, ()) if self.added_special.get(lit) == tid else ()
            info[lit] = (*(r or (False,) * 3), tid in self.added_normalized)
        self._lit_info = info if any(any(r[:3]) for r in info.values()) else None
        self._lit_objs = {lit: _Lit(lit, tid) for lit, tid in added.items()}
        self.lit_re = _literal_re(added)
        self._alias_re = _literal_re(alias)

    def set_chat_template(self, src):
        """Compile a chat template under provenance tracking (see _ProvenanceCodeGenerator)."""
        self.chat_src = src
        self.chat_tpl = _compile_chat_template(src, self._raise_exc, hf=False)

    @staticmethod
    def _raise_exc(msg):
        raise ValueError(msg)

    def _trusted_split(self, rendered):
        """The rendered text as [plain, literal, plain, ..., literal, plain] (each literal a _Lit: its text and
        the control id it is). Literals lie wholly inside trusted spans (template markup). As tokenizers does,
        the added literals are matched first, with their lstrip / rstrip / single_word rules (_token_rules); then,
        in the plain text left, an alias is a literal where the encoding in context makes it that token
        (_recognized: an earlier merge of "x<" leaves no </think>, a pre-tokenizer may split <think>). Everything
        else, request text included, is plain. Linear in the length of the text."""
        text = str(rendered)
        spans = rendered.spans if type(rendered) is _Trusted else ()
        found = []
        if self.lit_re is not None:
            for a, b in spans:
                found += [(m.start(), m.end(), m.group()) for m in self.lit_re.finditer(text, a, b)]
        parts, pos, si = [], 0, 0
        for lo, _a, _b, hi, lit in self._token_rules(text, found):
            si = self._plain_aliases(text, pos, lo, spans, si, parts)
            parts.append(self._lit_objs[lit])
            pos = hi
        self._plain_aliases(text, pos, len(text), spans, si, parts)
        return parts

    def _plain_aliases(self, text, x, y, spans, si, parts):
        """Append the plain text text[x:y] to parts, with the trusted aliases its encoding makes their own
        tokens as literals; spans[si:] are the trusted spans not before x. Returns the new si."""
        if self._alias_re is None:
            parts.append(text[x:y])
            return si
        while si < len(spans) and spans[si][1] <= x:
            si += 1
        cands, k = [], si
        while k < len(spans) and spans[k][0] < y:
            a, b = spans[k]
            it = self._alias_re.finditer(text, max(a, x), min(b, y))
            cands += [(m.start(), m.end(), self._alias_lits[m.group()]) for m in it]
            k += 1
        pos = x
        for a, b, tid in self._recognized(text, x, y, cands) if cands else ():
            parts += (text[pos:a], _Lit(text[a:b], tid))
            pos = b
        parts.append(text[pos:y])
        return si

    def _plain_pipeline(self):
        """(normalizer, words) as plain text is encoded: words(s) yields (byte length, ids thunk) per pre-tokenized
        word of s. The BPE path: no normalizer, its word regex and merges."""

        def words(s):
            for m in self.word_re.finditer(s):
                wb = m.group(0).encode("utf-8")
                yield len(wb), functools.partial(self._bpe_word, wb)

        return _identity, words

    def _recognized(self, text, x, y, cands):
        """The candidates (a, b, id), trusted alias matches in the plain text text[x:y], that the encoding of that
        text (normalizer, pre-tokenizer, merges, in context) makes exactly that token. Byte-level positions; an
        alias the normalizer changes, or a text that cannot be aligned, is never one."""
        norm, words = self._plain_pipeline()
        chunks, want, pos, nb = [], [], x, 0
        for a, b, tid in cands:
            pre, lit = norm(text[pos:a]), norm(text[a:b])
            nb += len(pre.encode("utf-8", "surrogatepass"))
            n = len(lit.encode("utf-8", "surrogatepass"))
            chunks += (pre, lit)
            want.append((nb, nb + n, tid) if lit == text[a:b] else None)
            nb += n
            pos = b
        chunks.append(norm(text[pos:y]))
        s = "".join(chunks)
        if s != norm(text[x:y]):  # the normalizer does not keep the aliases' boundaries: none is recognized
            return ()
        starts = [w[0] for w in want if w]
        tok = {}  # byte start -> (byte end, id) of the tokens of the words that hold a candidate
        off, ci = 0, 0
        for n, ids in words(s):
            end = off + n
            if ci < len(starts) and starts[ci] < end:
                o = off
                for t in ids():
                    ln = len(self._base_tok.get(t, ""))
                    tok[o] = (o + ln, t)
                    o += ln
                if o != end:
                    return ()
                while ci < len(starts) and starts[ci] < end:
                    ci += 1
            off = end
        if off != len(s.encode("utf-8", "surrogatepass")):
            return ()
        return [c for c, w in zip(cands, want) if w and tok.get(w[0]) == w[1:]]

    def _normalizer(self):
        """the normalizer normalized added tokens are matched after (the identity: none)"""
        forms = self._norm_forms
        if not forms:
            return _identity
        return lambda s: functools.reduce(lambda t, f: unicodedata.normalize(f, t), forms, s)

    def _token_rules(self, text, found):
        """The added literals found in trusted text (a, b, literal), in order, as the tokenizer matches its added
        tokens: [(lo, a, b, hi, literal)] for the ones it keeps, an lstrip / rstrip literal consuming the
        whitespace [lo, a) / [b, hi) next to it (char::is_whitespace, as tokenizers' AddedVocabulary does). A
        single_word literal touching a word character is not the added token there. Like tokenizers, the
        non-normalized added tokens are matched on the raw text first; a normalized one is judged on the
        normalized text of the piece between two kept non-normalized ones (NFKC makes "Ŀ" "L·"), whether or not
        the tokenizer has a normalizer. Every piece is normalized once (linear). A dropped literal is plain text;
        request text is only ever made shorter or kept as text."""
        if self._lit_info is None:
            return [(a, a, b, b, lit) for a, b, lit in found]
        rule = [self._lit_info[lit] for _, _, lit in found]  # (lstrip, rstrip, single_word, normalized)
        keep = [
            not (r[2] and not r[3] and _touches(text[a - 1 : a], text[b : b + 1])) for (a, b, _), r in zip(found, rule)
        ]
        if any(r[2] and r[3] for r in rule):
            norm, lit_norm = self._normalizer(), {}
            # each piece between two literals normalized once (pre[j]: the one before literal j), the literals'
            # own text once per literal; a kept non-normalized token bounds the pieces
            pre, pos = [], 0
            for a, b, _ in found:
                pre.append(norm(text[pos:a]))
                pos = b
            tail = norm(text[pos:])
            for _, _, lit in found:
                if lit not in lit_norm:
                    lit_norm[lit] = norm(lit)
            bound = [k and not r[3] for k, r in zip(keep, rule)]
            left, last = [""] * len(found), ""
            for j, (_, _, lit) in enumerate(found):
                if bound[j]:
                    last = ""
                    continue
                last = pre[j][-1:] or last
                left[j] = last
                last = lit_norm[lit][-1:] or last
            first = tail[:1]  # the first normalized character after literal j, up to the next bound
            for j in reversed(range(len(found))):
                lit = found[j][2]
                if bound[j]:
                    first = pre[j][:1]
                    continue
                if rule[j][2] and rule[j][3] and _touches(left[j], first):
                    keep[j] = False
                first = pre[j][:1] or lit_norm[lit][:1] or first
        kept = [(f, r) for f, r, k in zip(found, rule, keep) if k]
        out, prev = [], 0
        for k, ((a, b, lit), (ls, rs, _, _)) in enumerate(kept):
            lo, hi = a, b
            if ls:
                while lo > prev and text[lo - 1] in _RUST_WS:
                    lo -= 1
            if rs:
                nxt = kept[k + 1][0][0] if k + 1 < len(kept) else len(text)
                while hi < nxt and text[hi] in _RUST_WS:
                    hi += 1
            out.append((lo, a, b, hi, lit))
            prev = hi
        return out

    def _encode_text(self, text):
        """Plain text: no added-token matching, and never a protected id."""
        ids = []
        for m in self.word_re.finditer(text):
            ids.extend(self._bpe_word_safe(m.group(0).encode("utf-8")))
        return ids

    def _encode_parts(self, parts, add_bos=False):
        """[plain, literal, ..., plain] (see _trusted_split): literals are their control ids, plain text never is."""
        ids = [self.bos_id] if (add_bos and self.bos_id is not None) else []
        for i, p in enumerate(parts):
            if not p:
                continue
            if i % 2:
                ids.append(p.tid)
            else:
                ids.extend(self._encode_text(p))
        return ids

    def encode_rendered(self, rendered, add_bos=False):
        """Encode a rendered chat template: its trusted control literals are control ids, all other text is
        encoded as plain text (no added-token matching, no protected id)."""
        return self._encode_parts(self._trusted_split(rendered), add_bos)

    def _starts_with_bos(self, parts):
        """The rendered prompt starts with BOS markup: a trusted BOS literal at offset 0 (request text that merely
        spells the BOS token is not one)."""
        return self.bos_id is not None and len(parts) > 1 and not parts[0] and parts[1].tid == self.bos_id

    @functools.lru_cache(maxsize=262144)  # noqa: B019 - one tokenizer per process: the cache is the point
    def _bpe_word_safe(self, wb: bytes):
        """The BPE of one pre-tokenized word, never a protected id: when the ordinary merges reach a protected
        token (a mergeable <think> spelled by request text), the word is merged again with every merge into a
        protected token refused (single protected bytes are refused at load, so this always succeeds)."""
        ids = self._bpe_word(wb)
        if self.protected_ids.isdisjoint(ids):
            return ids
        ids = self._bpe_word(wb, self._protected_toks)
        if not self.protected_ids.isdisjoint(ids):  # cannot happen (see _init_controls): never send one
            raise ValueError("the request text cannot be encoded without a control token by this tokenizer")
        return ids

    def _bpe_word(self, wb: bytes, forbid=frozenset()):
        return self._bpe_word_cached(wb) if not forbid else self._bpe_merge(wb, forbid)

    @functools.lru_cache(maxsize=262144)  # noqa: B019 - one tokenizer per process: the cache is the point
    def _bpe_word_cached(self, wb: bytes):
        return self._bpe_merge(wb, frozenset())

    def _bpe_merge(self, wb: bytes, forbid):
        toks = [self.b2u[b] for b in wb]
        ranks = self.ranks
        while len(toks) >= 2:
            best = None
            best_r = 10**9
            for i in range(len(toks) - 1):
                r = ranks.get((toks[i], toks[i + 1]))
                if r is not None and r < best_r and not (forbid and toks[i] + toks[i + 1] in forbid):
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

    def render_chat(self, messages, tools=None, add_generation_prompt=True, reasoning_effort="off", extra=None):
        """The chat template over the request (unmodified): encode the result with encode_rendered()."""
        if self.chat_tpl is None:
            raise ValueError("Model directory has no chat_template.jinja or tokenizer_config.json chat_template")
        kwargs = dict(extra or {})
        kwargs.update(
            messages=_normalize_messages(messages),
            tools=tools,
            add_generation_prompt=add_generation_prompt,
            reasoning_effort=reasoning_effort,
            bos_token=_trusted_token(self.bos_token),
            eos_token=_trusted_token(self.eos_token),
        )
        return self.chat_tpl.render(**kwargs)

    def chat_ids(self, request):
        """Prompt ids for a validated chat request."""
        err, effort, _preserve = request_options(request)
        if err:
            raise ValueError(err)
        rendered = self.render_chat(
            request.get("messages", []),
            tools=request.get("tools") if _tools_active(request) else None,
            add_generation_prompt=_add_generation_prompt(request),
            reasoning_effort=effort,
            extra=_template_kwargs(request),
        )
        parts = self._trusted_split(rendered)
        return self._encode_parts(parts, add_bos=not self._starts_with_bos(parts))


class CheckpointTokenizer(BPETokenizer):
    """Use the local HF template and exact pre-tokenizer for byte-level BPE models."""

    _reconciles = True

    def __init__(self, model_dir):
        from transformers import AutoTokenizer

        super().__init__(model_dir)
        self.hf = AutoTokenizer.from_pretrained(model_dir, local_files_only=True, trust_remote_code=False)
        self._rust_tok = getattr(self.hf, "_tokenizer", None)
        self._reconcile_checkpoint()
        max_added = max((len(k) for k in self.added_special), default=32)
        self._prefix_cache = IncrementalPrefixCache(max_added_len=max_added)

    def _reconcile_checkpoint(self):
        """The loaded tokenizer is the authority on token ids: its base vocabulary, its added tokens (tokenizers
        renumbers tokenizer.json entries, tokenizer_config.json registers more) with their match rules, and the
        BOS / EOS ids it resolves (special_tokens_map.json among its sources). Encoding, decoding, the output
        parser's ids, the protected set and the backend's id / EOS checks all follow from these tables."""
        hf = self.hf
        tk = self._rust_tok
        gv = getattr(tk, "get_vocab", None)
        base = gv(with_added_tokens=False) if callable(gv) else None
        if isinstance(base, dict) and base:
            self.vocab = base
        dec = getattr(hf, "added_tokens_decoder", None)
        if isinstance(dec, dict):
            self.added_ids, self.added_special, self.added_rules, self.special_ids = {}, {}, {}, set()
            self.added_normalized = set()
            for tid in sorted(t for t in dec if isinstance(t, int) and not isinstance(t, bool)):
                at = dec[tid]
                content = getattr(at, "content", None)
                if not (isinstance(content, str) and content):
                    continue
                self.added_ids[tid] = content
                self.added_special.setdefault(content, tid)
                self.added_rules[tid] = tuple(bool(getattr(at, k, False)) for k in ("lstrip", "rstrip", "single_word"))
                special = getattr(at, "special", True)
                if special:
                    self.special_ids.add(tid)
                if getattr(at, "normalized", not special):
                    self.added_normalized.add(tid)
        self._index()

        # BOS / EOS as the tokenizer resolves them: EOS is terminal whichever file names it; a BOS other than the
        # generation metadata's is a control too
        def tok_id(v):
            return v if isinstance(v, int) and not isinstance(v, bool) and v >= 0 else None

        for attr in ("eos_token", "bos_token"):  # the tokenizer's resolution (special_tokens_map.json first)
            v = getattr(hf, attr, None)
            if isinstance(v, str) and v:
                setattr(self, "_cfg_" + attr[:3], v)
        bid, eid = tok_id(getattr(hf, "bos_token_id", None)), tok_id(getattr(hf, "eos_token_id", None))
        self._resolve_bos_eos(bid, () if eid is None else (eid,))
        if bid is not None and bid != self.bos_id:
            self._extra_controls.add(bid)
        self._init_controls()
        self._bpe_word_safe.cache_clear()
        self._bpe_word_cached.cache_clear()

    def _normalizer(self):
        """the loaded tokenizer's normalizer (normalized added tokens are matched after it)"""
        if self._rust_tok is None:
            return super()._normalizer()
        n = getattr(self._rust_tok, "normalizer", None)
        return n.normalize_str if n is not None else _identity

    def _plain_pipeline(self):
        """the loaded tokenizer's normalizer, pre-tokenizer and model, as _encode_plain runs them"""
        tk = self._rust_tok
        if tk is None or getattr(tk, "pre_tokenizer", None) is None:
            return super()._plain_pipeline()
        model = tk.model

        def words(s):
            for w, _ in tk.pre_tokenizer.pre_tokenize_str(s):  # byte-level words: one character per byte
                yield len(w), functools.partial(lambda w: [t.id for t in model.tokenize(w)], w)

        return self._normalizer(), words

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

    def _encode_plain(self, text):
        """Plain text (request text among it) with no added-token matching and never a protected id: the
        tokenizer's normalizer, pre-tokenizer and model, each word checked id by id (a normalized "<think>" from
        a fullwidth spelling, or a mergeable control in the base vocabulary, is merged again without it)."""
        if not text:
            return []
        tk = self._rust_tok
        prot = self.protected_ids
        if tk is None:
            ids = self.hf.encode(text, add_special_tokens=False, split_special_tokens=True)
            return ids if prot.isdisjoint(ids) else self._encode_text(text)
        s = tk.normalizer.normalize_str(text) if tk.normalizer is not None else text
        words = tk.pre_tokenizer.pre_tokenize_str(s) if tk.pre_tokenizer is not None else [(s, None)]
        ids = []
        for w, _ in words:
            wid = [t.id for t in tk.model.tokenize(w)]
            if not prot.isdisjoint(wid):
                try:  # a byte-level word: its bytes, merged with merges into protected tokens refused
                    wb = bytes(self.u2b[c] for c in w)
                except KeyError:
                    raise ValueError(
                        "the request text cannot be encoded without a control token by this tokenizer"
                    ) from None
                wid = self._bpe_word_safe(wb)
            ids.extend(wid)
        return ids

    def _verified(self, ids, parts):
        """True when ids are exactly parts' shape: the protected ids are the trusted literals' ids, in order, and
        the ids between two of them decode to exactly the plain text between those literals (so no protected id
        stands for request text, whatever the normalizer or the merges did)."""
        prot = self.protected_ids
        idx = [i for i, t in enumerate(ids) if t in prot]
        if len(idx) != len(parts) // 2:
            return False
        get = self.id_to_bytes.__getitem__
        prev = 0
        try:
            for k, i in enumerate(idx):
                if ids[i] != parts[2 * k + 1].tid:
                    return False
                if b"".join(map(get, ids[prev:i])) != parts[2 * k].encode("utf-8", "surrogatepass"):
                    return False
                prev = i + 1
            return b"".join(map(get, ids[prev:])) == parts[-1].encode("utf-8", "surrogatepass")
        except KeyError:
            return False

    def encode_rendered(self, rendered, add_bos=False):
        return self._encode_checked(self._trusted_split(rendered), add_bos)

    def _encode_checked(self, parts, add_bos=False):
        """The checkpoint's own encoding of the whole text (and its prefix cache) when it is verifiably the
        trusted literals and nothing else as controls (_verified, on the ids it returns, cached or not); else each
        plain part on its own with no added-token matching and no protected id."""
        plain = "".join(parts)
        # request text that spells an added literal outright never takes the whole-text path (it could not verify)
        n_added = sum(p in self._added_lits for p in parts[1::2])
        whole = self.lit_re is None or len(self.lit_re.findall(plain)) == n_added
        ids = self.encode(plain) if whole else None
        if ids is None or not self._verified(ids, parts):
            ids = []
            for i, p in enumerate(parts):
                if i % 2:
                    ids.append(p.tid)
                elif p:
                    ids.extend(self._encode_plain(p))
        if add_bos and self.bos_id is not None and ids[:1] != [self.bos_id]:
            ids.insert(0, self.bos_id)
        return ids

    def _hf_template(self, tools):
        """The checkpoint's chat template (the tokenizer's own, as apply_chat_template picks it, else the model
        directory's), compiled under provenance tracking in Transformers' environment settings."""
        src = getattr(self.hf, "chat_template", None)
        if isinstance(src, dict):  # named templates: apply_chat_template's choice
            src = src.get("tool_use") if tools is not None and "tool_use" in src else src.get("default")
        if not isinstance(src, str):
            src = self.chat_src
        if src is None:
            raise ValueError("Model directory has no chat_template.jinja or tokenizer_config.json chat_template")
        cached = self.__dict__.get("_hf_tpl")
        if cached is None or cached[0] != src:
            cached = (src, _compile_chat_template(src, self._raise_exc, hf=True))
            self._hf_tpl = cached
        return cached[1]

    def chat_ids(self, request):
        """Prompt ids as apply_chat_template(tokenize=False) + encode would give them, rendered by this proxy
        (with provenance) so that request text never becomes a control id."""
        err, effort, _preserve = request_options(request)
        if err:
            raise ValueError(err)
        tools = request["tools"] if _tools_active(request) else None
        kwargs = dict(_template_kwargs(request))
        stm = getattr(self.hf, "special_tokens_map", None)
        for k, v in (stm if isinstance(stm, dict) else {}).items():
            kwargs[k] = _trusted_token(v) if isinstance(v, str) else v
        kwargs.setdefault("bos_token", _trusted_token(self.bos_token))
        kwargs.setdefault("eos_token", _trusted_token(self.eos_token))
        kwargs.update(
            messages=_normalize_messages(request.get("messages", [])),
            tools=tools,
            documents=None,
            add_generation_prompt=_add_generation_prompt(request),
            reasoning_effort=effort,
        )
        rendered = self._hf_template(tools).render(**kwargs)
        # A template may put a document marker before BOS. Never add another BOS.
        return self._encode_checked(self._trusted_split(rendered), add_bos=False)


def _tools_active(req):
    return bool(req.get("tools")) and req.get("tool_choice") != "none"


def _template_kwargs(req):
    """The allowed chat_template_kwargs (TEMPLATE_KWARGS; validation rejects other keys and disagreements) plus
    top-level enable_thinking / preserve_thinking. reasoning_effort is passed resolved, separately."""
    kw = {k: v for k, v in (req.get("chat_template_kwargs") or {}).items() if k in TEMPLATE_KWARGS and v is not None}
    for k in ("enable_thinking", "preserve_thinking"):
        if req.get(k) is not None:
            kw[k] = req[k]
    kw.pop("reasoning_effort", None)
    return kw


def _add_generation_prompt(req):
    v = req.get("add_generation_prompt", True)
    if not isinstance(v, bool):
        raise ValueError("add_generation_prompt must be a boolean")  # noqa: TRY004 - a 400
    return v


def _special_id(tok, text):
    tid = getattr(tok, "added_special", {}).get(text)
    if tid is None:
        tid = getattr(tok, "vocab", {}).get(text)
    return -1 if tid is None else int(tid)


def _chat_tool_parser(tok, req, prompt_ids):
    """PlasmToolParser for one chat request: starts in reasoning when the prompt ends inside an open <think>."""
    ids = {
        "think": _special_id(tok, "<think>"),
        "think_end": _special_id(tok, "</think>"),
        "tool_call": _special_id(tok, "<tool_call>"),
        "tool_call_end": _special_id(tok, "</tool_call>"),
    }
    if all(v < 0 for v in ids.values()):
        return None  # no reasoning / tool call tokens in this vocabulary: plain text
    # the prompt ends inside reasoning when its last reasoning token opens it, whatever follows (whitespace an
    # rstrip did not take, a prefill)
    open_think = False
    if ids["think"] >= 0:
        for tid in reversed(prompt_ids):
            if tid == ids["think_end"]:
                break
            if tid == ids["think"]:
                open_think = True
                break
    return make_tool_parser(
        ids,
        open_think,
        _tools_active(req),
        max_calls=1 if req.get("parallel_tool_calls") is False else 0,
        tools=req.get("tools") if _tools_active(req) else None,
    )


MAX_REQUEST_BODY = 64 << 20  # bytes, as the native front
_MAX_LENGTH_DIGITS = 20  # a longer Content-Length is a 400 before int() sees it
_HTTP_TOKEN_RE = re.compile(r"[!#$%&'*+\-.^_`|~0-9A-Za-z]+")
_HTTP_BAD_VALUE_RE = re.compile(r"[\x00-\x08\x0a-\x1f\x7f]")  # CR / LF (folded lines), NUL and other controls
# one raw header line: a token, a colon, a value of visible octets, SP / HTAB and obs-text, then CRLF
# the request line, as the native front takes it: a token method, one SP, a request-target of visible ASCII (no
# control, space, DEL or non-ASCII octet: 0x1c, 0x85 and 0xa0 are whitespace to str.split), one SP, HTTP/1.0 or
# HTTP/1.1, CRLF
_HTTP_REQUEST_LINE_RE = re.compile(rb"[!#$%&'*+\-.^_`|~0-9A-Za-z]+ [\x21-\x7e]+ HTTP/1\.[01]\r\n")
_HTTP_RAW_FIELD_RE = re.compile(rb"([!#$%&'*+\-.^_`|~0-9A-Za-z]+):([^\x00-\x08\x0a-\x1f\x7f]*)\r\n")


class _HeaderRecorder:
    """The connection's reader during parse_request: keeps the raw header lines http.client.parse_headers reads
    (its parser treats a bare CR as a line break, so framing is judged on the raw bytes, never the parsed result)."""

    def __init__(self, f):
        self._f = f
        self.lines = []

    def readline(self, *a):
        line = self._f.readline(*a)
        self.lines.append(line)
        return line

    def __getattr__(self, name):
        return getattr(self._f, name)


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

    def parse_request(self):
        """Request framing, checked once for every method and path before routing (a bad frame is answered and the
        connection closed: the next request's start is unknown). The raw request line and header lines are kept
        while the base class parses them."""
        self._clen = None
        self._raw_fields = None
        if not _HTTP_REQUEST_LINE_RE.fullmatch(getattr(self, "raw_requestline", b"")):
            # judged on the raw bytes before the base class splits the line on any whitespace (and before it
            # reads the headers or sends 100 Continue): never routed
            self.command, self.request_version, self.requestline = None, "HTTP/1.1", ""
            self.close_connection = True
            self._send_json(400, {"error": "bad request line"}, {"Connection": "close"})
            return False
        rec = _HeaderRecorder(self.rfile)
        self.rfile = rec
        try:
            ok = super().parse_request()
        finally:
            self.rfile = rec._f
        self._raw_fields = rec.lines
        return ok and (self._clen is not None or self._check_framing())

    def handle_expect_100(self):
        self._raw_fields = self.rfile.lines  # still the recorder: judge the frame before any 100 Continue
        return self._check_framing() and super().handle_expect_100()

    def _check_framing(self):
        self._clen = None
        err = self._framing_error()
        if err:
            code, msg = err
            self.close_connection = True
            self._send_json(code, {"error": msg}, {"Connection": "close"})
            return False
        return True

    def _raw_items(self):
        """(name, value) of every raw header line, or None when a line is not one field: a bare CR or LF, a line
        not ending in CRLF (or a header block cut short), a folded line, a field name that is not a token, a
        control character in a value."""
        lines = self._raw_fields
        rl = getattr(self, "raw_requestline", b"")
        if not rl.endswith(b"\r\n") or b"\r" in rl[:-2] or not lines or lines[-1] != b"\r\n":
            return None
        items = []
        for line in lines[:-1]:
            m = _HTTP_RAW_FIELD_RE.fullmatch(line)
            if m is None:
                return None
            items.append((m.group(1).decode("ascii"), m.group(2).decode("latin-1").strip(" \t")))
        return items

    def _framing_error(self):
        """None (self._clen set), or (status, message). Header lines that are not exactly one field (see
        _raw_items), Transfer-Encoding, more than one Content-Length, and a Content-Length that is not decimal
        digits are 400s; one beyond MAX_REQUEST_BODY is a 413. The digit count is bounded before int()."""
        if getattr(self, "_raw_fields", None) is not None:
            items = self._raw_items()
            if items is None:
                return 400, "malformed header fields"
        else:  # a test driving a handler directly: an http.client.HTTPMessage or a plain mapping
            h = self.headers
            if getattr(h, "defects", None) or (hasattr(h, "get_payload") and h.get_payload()):
                return 400, "malformed header fields"
            items = list(h.raw_items() if hasattr(h, "raw_items") else h.items())
            for name, value in items:
                if not _HTTP_TOKEN_RE.fullmatch(name) or _HTTP_BAD_VALUE_RE.search(value):
                    return 400, "malformed header fields"
        lens = [v for k, v in items if k.lower() == "content-length"]
        if any(k.lower() == "transfer-encoding" for k, _ in items):
            return 400, "both Transfer-Encoding and Content-Length" if lens else "Transfer-Encoding is not supported"
        if len(lens) > 1:
            return 400, "more than one Content-Length"
        self._clen = 0
        if lens:
            v = lens[0].strip(" \t")
            if not (v.isascii() and v.isdigit()) or len(v) > _MAX_LENGTH_DIGITS:
                return 400, "bad Content-Length"
            n = int(v)
            if n > MAX_REQUEST_BODY:
                return 413, "request body too large (at most %d bytes)" % MAX_REQUEST_BODY
            self._clen = n
        return None

    def _body(self):
        """The request body, read on every route so that it is never taken as the next request; None after a
        framing error or a body cut short by EOF (both answered, and the connection closed) - never routed."""
        if getattr(self, "_clen", None) is None and not self._check_framing():
            return None
        if self._clen <= 0:
            return b""
        body = self.rfile.read(self._clen)
        if len(body) != self._clen:
            self.close_connection = True
            self._send_json(400, {"error": "request body shorter than Content-Length"}, {"Connection": "close"})
            return None
        return body

    def _passthrough(self, method, body):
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
        body = self._body()
        if body is None:
            return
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
        self._passthrough("GET", body)

    def do_POST(self):
        path = urllib.parse.urlparse(self.path).path
        body = self._body()
        if body is None:
            return
        if path in ("/flush_cache", "/shutdown"):
            self._passthrough("POST", body)
            return
        if path not in ("/v1/completions", "/v1/chat/completions"):
            self._send_json(404, {"error": f"Unknown endpoint {path}"})
            return

        is_chat = path == "/v1/chat/completions"
        # Tool arguments can contain integers beyond the 64-bit range: json keeps them exact (Python ints).
        try:
            req_obj = json.loads(body.decode("utf-8"))
        except (ValueError, UnicodeDecodeError) as e:
            self._send_json(400, {"error": "invalid JSON body: %s" % e})
            return
        if not isinstance(req_obj, dict):
            self._send_json(400, {"error": "body must be a JSON object"})
            return
        try:
            opts = _request_scalars(req_obj)
        except (ValueError, TypeError, OverflowError) as e:
            self._send_json(400, {"error": str(e)})
            return
        model, max_tokens, stream, ignore_eos, temperature, include_usage = opts
        model = model or self.server.model_name

        tok = self.server.tok
        if is_chat:
            try:
                tc_err = validate_tool_request(req_obj)
            except (ValueError, TypeError, OverflowError, RecursionError) as e:
                tc_err = str(e) or "invalid request"
            if tc_err:
                self._send_json(400, {"error": tc_err})
                return

        # Encode prompt -> BPE token IDs
        try:
            if req_obj.get("prompt_token_ids"):
                ptids = req_obj["prompt_token_ids"]
                nv, assigned = _vocab_size(tok), _vocab_ids(tok)
                if not isinstance(ptids, list) or not all(_token_id_ok(x, nv, assigned) for x in ptids):
                    raise ValueError("prompt_token_ids must be a list of token ids in the vocabulary range")
                prompt_ids = list(ptids)
            elif is_chat:
                prompt_ids = tok.chat_ids(req_obj)
            else:
                prompt = req_obj.get("prompt", "")
                if isinstance(prompt, list):
                    prompt = prompt[0] if prompt else ""
                prompt_ids = tok.encode(str(prompt), add_bos=True)
        except (ValueError, TypeError, OverflowError, RecursionError, jinja2.TemplateError) as e:
            self._send_json(400, {"error": str(e)})
            return

        try:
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
        except (ValueError, TypeError, OverflowError) as e:  # e.g. orjson and an integer beyond 64 bits
            self._send_json(400, {"error": "request values out of range: %s" % e})
            return

        conn = http.client.HTTPConnection(
            self.server.backend_host, self.server.backend_port, timeout=self.server.backend_timeout
        )
        try:
            try:
                conn.connect()
                if conn.sock is not None:
                    conn.sock.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
                conn.request("POST", "/v1/completions", body=be_body, headers={"Content-Type": "application/json"})
                resp = conn.getresponse()
            except (OSError, http.client.HTTPException) as e:
                self._send_json(502, {"error": "backend unavailable: %s" % e})
                return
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
            events = _backend_tokens(resp, tok, ignore_eos)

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

                def end_stream():
                    send_sse(b"[DONE]")
                    self.wfile.write(b"0\r\n\r\n")
                    self.wfile.flush()

                utf8_dec = codecs.getincrementaldecoder("utf-8")("replace")
                comp_toks = 0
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

                try:
                    for step in events:
                        comp_toks += len(step.ids)
                        step_bytes = bytearray()
                        for tid in step.ids:
                            b = b"" if tid in tok.special_ids else (tok.id_to_bytes.get(tid) or b"")
                            if tp is not None:
                                tp.feed(tid, b)
                            elif b:
                                step_bytes.extend(b)
                        if tp is not None:
                            send_parsed()
                            continue
                        piece = utf8_dec.decode(bytes(step_bytes)) if step_bytes else ""
                        if piece or first_chunk:
                            first_chunk = False
                            if is_chat:
                                delta = (
                                    {"role": "assistant", "content": piece}
                                    if comp_toks <= 8 and not piece
                                    else {"content": piece}
                                )
                                chunk_obj = chat_chunk(delta)
                            else:
                                chunk_obj = {
                                    "id": req_id,
                                    "object": "text_completion",
                                    "created": created,
                                    "model": model,
                                    "choices": [{"index": 0, "text": piece, "finish_reason": None}],
                                }
                            send_sse(_json_dumps_bytes(chunk_obj))
                except BackendError as e:
                    # The response is already a 200 stream: report the failure as an error event, never as a
                    # normal finish (a completed tool call before the failure is not a successful turn).
                    send_sse(_json_dumps_bytes({"error": {"message": str(e), "type": "server_error"}}))
                    end_stream()
                    return
                finish_reason = events.finish_reason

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
                obj_name = "chat.completion.chunk" if is_chat else "text_completion"
                head = {"id": req_id, "object": obj_name, "created": created, "model": model}
                # stream_options.include_usage true: the finish chunk, then a usage chunk with no choices (the
                # OpenAI-style order); false: no usage; not given: the usage rides on the finish chunk, as it always
                # has. Then [DONE]. The native front does the same.
                usage = _usage(len(prompt_ids), comp_toks, radix_hits)
                if include_usage is None:
                    send_sse(_json_dumps_bytes({**head, "choices": [fin_choice], "usage": usage}))
                else:
                    send_sse(_json_dumps_bytes({**head, "choices": [fin_choice]}))
                    if include_usage:
                        send_sse(_json_dumps_bytes({**head, "choices": [], "usage": usage}))
                end_stream()
            else:
                gen_ids = []
                try:
                    for step in events:
                        gen_ids.extend(step.ids)
                except BackendError as e:
                    self._send_json(502, {"error": str(e)})
                    return
                finish_reason = events.finish_reason

                choice_extra = {}
                if is_chat:
                    tp = _chat_tool_parser(tok, req_obj, prompt_ids)
                if is_chat and tp is not None:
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
                    message = {"role": "assistant", "content": full_text}
                usage = _usage(len(prompt_ids), len(gen_ids), radix_hits)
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


MAX_TOKEN_ID = 0x7FFFFFFF  # token ids and counts cross the backend and ctypes as int32


def _vocab_size(tok):
    """the id bound of tok (None: unknown, then only the int32 range applies)"""
    n = getattr(tok, "n_vocab", None)
    return n if isinstance(n, int) and n > 0 else None


def _vocab_ids(tok):
    """the assigned ids of tok (a sparse vocabulary has holes below its bound), or None when unknown"""
    ids = getattr(tok, "id_to_tok", None)
    return ids if isinstance(ids, dict) and ids else None


def _token_id_ok(tid, n_vocab, assigned=None):
    return (
        type(tid) is int
        and 0 <= tid <= MAX_TOKEN_ID
        and (n_vocab is None or tid < n_vocab)
        and (assigned is None or tid in assigned)
    )


_USAGE_COUNTS = ("prompt_tokens", "completion_tokens", "total_tokens", "radix_hit_tokens")


def _usage_only_ok(obj):
    """a genuine usage-only event: a usage object with at least one count, every count a non-negative integer"""
    u = obj.get("usage")
    if not isinstance(u, dict):
        return False
    counts = [u[k] for k in _USAGE_COUNTS if k in u]
    return bool(counts) and all(type(c) is int and 0 <= c <= MAX_TOKEN_ID for c in counts)


def _usage(n_prompt, n_completion, radix_hits):
    return {
        "prompt_tokens": n_prompt,
        "completion_tokens": n_completion,
        "total_tokens": n_prompt + n_completion,
        "radix_hit_tokens": radix_hits,
        "prompt_tokens_details": {"cached_tokens": radix_hits},
    }


def _request_scalars(req):
    """(model, max_tokens, stream, ignore_eos, temperature, include_usage: True / False / None); ValueError ->
    400."""
    mt = req.get("max_completion_tokens")
    if mt is None:
        mt = req.get("max_tokens")
    if mt is None:
        mt = 256
    if type(mt) is not int or mt < 1:
        raise ValueError("max_tokens must be a positive integer")
    if mt > MAX_TOKEN_ID:  # the backend reads 32 bits; a context is far smaller anyway
        raise ValueError("max_tokens is larger than any context (at most %d)" % MAX_TOKEN_ID)
    temperature = req.get("temperature", 0.0)
    if temperature is None:
        temperature = 0.0
    if type(temperature) not in (int, float) or not (temperature >= 0.0) or temperature == float("inf"):
        raise ValueError("temperature must be a finite number >= 0")
    try:
        temperature = float(temperature)  # a 400-digit integer overflows here
    except OverflowError:
        raise ValueError("temperature must be a finite number >= 0") from None
    for k in ("stream", "ignore_eos"):
        if req.get(k) is not None and not isinstance(req.get(k), bool):
            raise ValueError("%s must be a boolean" % k)
    so = req.get("stream_options")
    if so is not None and not isinstance(so, dict):
        raise ValueError("stream_options must be an object")
    iu = so.get("include_usage") if isinstance(so, dict) else None
    if iu is not None and not isinstance(iu, bool):
        raise ValueError("stream_options.include_usage must be a boolean")
    include_usage = iu  # True, False, or None (not given)
    model = req.get("model")
    return (
        model if isinstance(model, str) and model else None,
        mt,
        bool(req.get("stream", False)),
        bool(req.get("ignore_eos", False)),
        temperature,
        include_usage,
    )


class BackendError(Exception):
    """The backend failed mid-generation: an error event, a malformed event or a stream cut before [DONE]."""


class _Step:
    __slots__ = ("ids",)

    def __init__(self, ids):
        self.ids = ids


class _backend_tokens:  # used as a generator function
    """Iterate a plasm-serve SSE response as steps of generated token ids (EOS excluded).

    The stream ends at [DONE] only: finish "stop" after an EOS id (unless ignore_eos), else the backend's
    finish_reason, else "length". An EOS id is terminal like a finish event: nothing after it is yielded, and the
    rest of the stream is still read and checked. An error event, an unparseable or malformed event (not exactly
    one choice, a missing or non-string text, an id that is not in the vocabulary anywhere in it, an unknown
    finish reason, any choice after a finish event, generation data after EOS - in a later event or after the EOS
    id in its own event -, an empty or absent choices list without a usage object of integer counts) or EOF
    before [DONE] raises BackendError, before any id of that event is yielded."""

    def __init__(self, resp, tok, ignore_eos):
        self.resp, self.tok, self.ignore_eos = resp, tok, ignore_eos
        self.finish_reason = None

    @staticmethod
    def _bad(what):
        return BackendError("the backend sent a malformed event (%s)" % what)

    def __iter__(self):
        be_finish = None
        eos_seen = False
        n_vocab = _vocab_size(self.tok)
        assigned = _vocab_ids(self.tok)
        while True:
            try:
                raw = self.resp.readline()
            except (OSError, http.client.HTTPException) as e:
                raise BackendError("backend connection failed: %s" % e) from None
            if not raw:
                raise BackendError("the backend closed the stream before it finished")
            line = raw.decode("utf-8", errors="replace").strip()
            if not line.startswith("data:"):  # blank separators, comments, event: / id: fields
                continue
            pl = line[5:].removeprefix(" ")  # SSE: one optional space after the colon
            if pl == "[DONE]":
                self.finish_reason = "stop" if eos_seen else (be_finish or "length")
                return
            try:
                obj = _json_loads(pl.encode("utf-8"))
            except (ValueError, RecursionError):
                raise self._bad("not JSON") from None
            if not isinstance(obj, dict):
                raise self._bad("not an object")
            if obj.get("error") is not None:
                e = obj["error"]
                msg = e.get("message") if isinstance(e, dict) else e
                raise BackendError("backend error: %s" % (msg if isinstance(msg, str) else json.dumps(msg)))
            choices = obj.get("choices")
            if not choices and ("choices" not in obj or isinstance(choices, list)):
                if _usage_only_ok(obj):  # a usage-only event
                    continue
                raise self._bad("no choices" if "usage" not in obj else "a usage-only event without valid usage")
            if not isinstance(choices, list):
                raise self._bad("choices is not a list")
            # the whole event is checked before any of it is used: one choice (the backend runs one sequence),
            # a string text of valid ids, a known finish reason, and nothing after a finish event
            if len(choices) != 1:
                raise self._bad("%d choices" % len(choices))
            if be_finish is not None:
                raise self._bad("generation data after the finish event")
            ch = choices[0]
            if not isinstance(ch, dict):
                raise self._bad("a choice is not an object")
            fr = ch.get("finish_reason")
            if fr is not None and fr not in ("stop", "length"):  # "error", "abort", ...: never a successful turn
                raise BackendError("the backend finished with %s" % json.dumps(fr))
            if "text" in ch or fr is None:  # only a finish event may leave the text out
                txt = ch.get("text")
                if not isinstance(txt, str):
                    raise self._bad("text is missing" if txt is None else "text is not a string")
            else:
                txt = ""
            ids = []
            for tok_s in txt.split():
                # decimal digits only (int() would also take "+1", "1_0" and non-ASCII digits), in range: an id
                # beyond int32 must not wrap into a control id on its way to the parser
                if not (tok_s.isascii() and tok_s.isdigit()) or len(tok_s) > 10:
                    raise self._bad("token id %r" % tok_s[:24])
                tid = int(tok_s)
                if not _token_id_ok(tid, n_vocab, assigned):
                    raise self._bad("token id %d is not in the vocabulary" % tid)
                ids.append(tid)
            if eos_seen and ids:
                raise self._bad("generation data after EOS")
            be_finish = fr
            if not self.ignore_eos:
                for i, tid in enumerate(ids):
                    if tid in self.tok.eos_ids:  # terminal: nothing may follow it, in this event or a later one
                        if i + 1 < len(ids):
                            raise self._bad("generation data after EOS")
                        eos_seen = True
                        ids = ids[:i]
                        break
            if ids:
                yield _Step(ids)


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
