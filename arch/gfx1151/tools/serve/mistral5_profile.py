# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""mistral5_profile.py: Model profile (Tekken v15 tokenizer, chat/tool-calling template,
and streaming output parser) for Mistral 5 (NemoChonk Nano 95B / Flash 422B).
Python stdlib only.
"""

from __future__ import annotations

import base64
import heapq
import json
import math
import os
import unicodedata
from dataclasses import dataclass


class Special:
    """Mistral Tekken v15 special token IDs (InstructTokenizerV15)."""

    UNK = 0
    BOS = 1
    EOS = 2
    INST = 3
    INST_END = 4
    AVAILABLE_TOOLS = 5
    AVAILABLE_TOOLS_END = 6
    TOOL_RESULTS = 7
    TOOL_RESULTS_END = 8
    TOOL_CALLS = 9
    IMAGE = 10
    PAD = 11
    IMAGE_BREAK = 12
    IMAGE_END = 13
    PREFIX = 14
    MIDDLE = 15
    SUFFIX = 16
    SYSTEM_PROMPT = 17
    SYSTEM_PROMPT_END = 18
    TOOL_CONTENT = 19
    AUDIO = 24
    BEGIN_AUDIO = 25
    ARGS = 32
    CALL_ID = 33
    THINK = 34
    THINK_END = 35
    MODEL_SETTINGS = 36
    MODEL_SETTINGS_END = 37


@dataclass(frozen=True)
class SpecialToken:
    id: int
    content: str
    is_control: bool = True


def _is_upperish(ch: str) -> bool:
    cat = unicodedata.category(ch)
    return cat[0] == "M" or cat in ("Lu", "Lt", "Lm", "Lo")


def _is_lowerish(ch: str) -> bool:
    cat = unicodedata.category(ch)
    return cat[0] == "M" or cat in ("Ll", "Lm", "Lo")


def _is_digit(ch: str) -> bool:
    return unicodedata.category(ch)[0] == "N"


def _is_lead(ch: str) -> bool:
    return ch not in ("\r", "\n") and unicodedata.category(ch)[0] not in ("L", "N")


def _is_punct(ch: str) -> bool:
    return (not ch.isspace()) and unicodedata.category(ch)[0] not in ("L", "N")


def next_tekken_piece(text: str, i: int) -> int | None:
    """Returns end character offset of the next Tekken v15 split piece starting at `i`."""
    n = len(text)
    if i >= n:
        return None

    # Alt 1 & 2: optional lead + upperish/lowerish word run.
    after_lead = i + 1 if _is_lead(text[i]) else i
    u_end = after_lead
    while u_end < n and _is_upperish(text[u_end]):
        u_end += 1
    l_end = u_end
    while l_end < n and _is_lowerish(text[l_end]):
        l_end += 1
    if l_end > u_end:
        return l_end
    if u_end > after_lead:
        return u_end

    # Alt 3 & 4: right-aligned 3-digit grouping (e.g. "12345" -> ["12", "345"]).
    if _is_digit(text[i]):
        j = i
        while j < n and _is_digit(text[j]):
            j += 1
        count = j - i
        take = ((count - 1) % 3) + 1
        return i + take

    # Alt 5: optional single ASCII space + punctuation run + trailing CR/LF/slash.
    p0 = i + 1 if text[i] == " " else i
    p1 = p0
    while p1 < n and _is_punct(text[p1]):
        p1 += 1
    if p1 > p0:
        p2 = p1
        while p2 < n and text[p2] in ("\r", "\n", "/"):
            p2 += 1
        return p2

    # Alt 6, 7, 8: whitespace runs (newline-terminated, trailing-space split, or end-of-string).
    if text[i].isspace():
        last_nl: int | None = None
        j = i
        while j < n and text[j].isspace():
            if text[j] in ("\r", "\n"):
                last_nl = j + 1
            j += 1
        if last_nl is not None:
            return last_nl
        if j < n and j - 1 > i:
            return j - 1
        return j

    return i + 1


def split_tekken(text: str) -> list[bytes]:
    """Splits text into Tekken v15 pre-tokenization UTF-8 byte pieces."""
    out: list[bytes] = []
    i = 0
    n = len(text)
    while i < n:
        end = next_tekken_piece(text, i)
        if end is None or end <= i:
            break
        out.append(text[i:end].encode("utf-8"))
        i = end
    return out


class TekkenTokenizer:
    """Mistral Tekken v15 byte-level BPE tokenizer loaded from tekken.json."""

    def __init__(self, path_or_dir: str | None = None, *, _data: dict | None = None):
        if _data is None:
            if path_or_dir is None:
                raise ValueError("path_or_dir or _data must be provided")
            path = os.path.join(path_or_dir, "tekken.json") if os.path.isdir(path_or_dir) else path_or_dir
            with open(path, encoding="utf-8") as f:
                _data = json.load(f)
        if not isinstance(_data, dict):
            raise TypeError("tekken.json root must be a JSON object")

        cfg = _data.get("config") or {}
        self.num_special_tokens: int = int(cfg.get("default_num_special_tokens", 1000))
        self.default_vocab_size: int = int(cfg.get("default_vocab_size", 0))
        self.pattern: str = str(cfg.get("pattern", ""))

        self.specials: list[SpecialToken] = []
        self.special_by_id: dict[int, SpecialToken] = {}
        self.special_by_str: dict[str, int] = {}
        self._specials_by_first: dict[bytes, list[tuple[bytes, int]]] = {}

        for entry in _data.get("special_tokens") or []:
            if not isinstance(entry, dict):
                continue
            rank = entry.get("rank")
            tok_str = entry.get("token_str")
            if not isinstance(rank, int) or not isinstance(tok_str, str):
                continue
            is_ctrl = bool(entry.get("is_control", True))
            st = SpecialToken(id=rank, content=tok_str, is_control=is_ctrl)
            self.specials.append(st)
            self.special_by_id[rank] = st
            self.special_by_str[tok_str] = rank
            raw = tok_str.encode("utf-8")
            if raw:
                self._specials_by_first.setdefault(raw[:1], []).append((raw, rank))

        # Sort each first-byte bucket longest-first so earliest longest match wins cleanly.
        for bucket in self._specials_by_first.values():
            bucket.sort(key=lambda item: -len(item[0]))

        vocab_list = _data.get("vocab")
        if not isinstance(vocab_list, list):
            raise TypeError("tekken.json missing 'vocab' list")

        self.tokens: list[bytes] = []
        self.ranks: dict[bytes, int] = {}
        for entry in vocab_list:
            if not isinstance(entry, dict):
                raise TypeError("tekken.json vocab entry must be an object")
            rank = entry.get("rank")
            b64 = entry.get("token_bytes")
            if not isinstance(rank, int) or not isinstance(b64, str):
                raise TypeError("tekken.json vocab entry missing integer rank or string token_bytes")
            if rank != len(self.tokens):
                raise ValueError(f"tekken.json vocab ranks must be contiguous: expected {len(self.tokens)}, got {rank}")
            tok_bytes = base64.b64decode(b64)
            self.tokens.append(tok_bytes)
            self.ranks[tok_bytes] = rank

        self.vocab_size: int = self.default_vocab_size or (self.num_special_tokens + len(self.tokens))

        # Prebuilt decode tables (compatible with plasm_openai.py Vocab/MuseTokenizer interface).
        total_slots = max(self.vocab_size, self.num_special_tokens + len(self.tokens))
        self.piece: list[bytes] = [b""] * total_slots
        self.raw_piece: list[bytes] = [b""] * total_slots
        for st in self.specials:
            if 0 <= st.id < total_slots:
                self.raw_piece[st.id] = st.content.encode("utf-8")
                # Match tekken.zig:decode(..., skip_specials=true): all IDs < num_special_tokens
                # (including [THINK]=34 / [/THINK]=35 which tekken.json marks is_control=False)
                # are omitted from `piece` and emitted only in `raw_piece`.
                if st.id >= self.num_special_tokens and not st.is_control:
                    self.piece[st.id] = self.raw_piece[st.id]
        for rank, tok_bytes in enumerate(self.tokens):
            tid = rank + self.num_special_tokens
            if tid < total_slots:
                self.piece[tid] = tok_bytes
                self.raw_piece[tid] = tok_bytes

        self._bpe_cache: dict[bytes, tuple[int, ...]] = {}

    @classmethod
    def from_json(cls, json_text: str) -> TekkenTokenizer:
        return cls(_data=json.loads(json_text))

    @classmethod
    def from_dict(cls, data: dict) -> TekkenTokenizer:
        return cls(_data=data)

    def special_id(self, name: str) -> int | None:
        return self.special_by_str.get(name)

    def bpe_piece(self, piece: bytes) -> tuple[int, ...]:
        """Runs exact lowest-rank byte-level BPE merge on a single pre-tokenized UTF-8 piece."""
        if not piece:
            return ()
        cached = self._bpe_cache.get(piece)
        if cached is not None:
            return cached

        direct = self.ranks.get(piece)
        if direct is not None:
            res = (direct + self.num_special_tokens,)
            if len(self._bpe_cache) < 65536:
                self._bpe_cache[piece] = res
            return res

        n = len(piece)
        # Doubly-linked symbol list: [bytes_chunk, prev_idx, next_idx]
        syms: list[list] = [[piece[i : i + 1], i - 1, i + 1 if i + 1 < n else -1] for i in range(n)]
        heap: list[tuple[int, int, int, int]] = []
        ranks = self.ranks

        def push_pair(left: int, right: int) -> None:
            if left < 0 or right < 0:
                return
            rk = ranks.get(syms[left][0] + syms[right][0])
            if rk is not None:
                heapq.heappush(heap, (rk, left, right, len(syms[left][0]) + len(syms[right][0])))

        for i in range(1, n):
            push_pair(i - 1, i)

        while heap:
            _rk, left, right, combined_len = heapq.heappop(heap)
            ls = syms[left]
            rs = syms[right]
            if not ls[0] or not rs[0] or ls[2] != right or len(ls[0]) + len(rs[0]) != combined_len:
                continue
            ls[0] = ls[0] + rs[0]
            rs[0] = b""
            nxt = rs[2]
            ls[2] = nxt
            if nxt >= 0:
                syms[nxt][1] = left
            push_pair(ls[1], left)
            push_pair(left, nxt)

        out: list[int] = []
        idx = 0
        while idx >= 0:
            chunk = syms[idx][0]
            if chunk:
                rk = ranks.get(chunk)
                if rk is None:
                    raise ValueError(f"Unknown Tekken byte piece: {chunk!r}")
                out.append(rk + self.num_special_tokens)
            idx = syms[idx][2]

        res = tuple(out)
        if len(self._bpe_cache) < 65536:
            self._bpe_cache[piece] = res
        return res

    def encode_ordinary(self, text: str) -> list[int]:
        out: list[int] = []
        for piece in split_tekken(text):
            out.extend(self.bpe_piece(piece))
        return out

    def encode(self, text: str | bytes, parse_special: bool = True) -> list[int]:
        """Encodes UTF-8 text into Tekken v15 token IDs."""
        raw = text.encode("utf-8") if isinstance(text, str) else text
        if not parse_special or not self._specials_by_first:
            return self.encode_ordinary(raw.decode("utf-8", errors="replace"))

        out: list[int] = []
        i = 0
        n = len(raw)
        by_first = self._specials_by_first
        while i < n:
            hit_pos = -1
            hit_id = -1
            hit_len = 0
            j = i
            while j < n:
                bucket = by_first.get(raw[j : j + 1])
                if bucket is not None:
                    for sp_bytes, sp_id in bucket:
                        if raw.startswith(sp_bytes, j):
                            hit_pos = j
                            hit_id = sp_id
                            hit_len = len(sp_bytes)
                            break
                    if hit_pos >= 0:
                        break
                j += 1
            end = hit_pos if hit_pos >= 0 else n
            if end > i:
                out.extend(self.encode_ordinary(raw[i:end].decode("utf-8", errors="replace")))
            if hit_pos >= 0:
                out.append(hit_id)
                i = hit_pos + hit_len
            else:
                i = n
        return out

    def decode(self, ids: list[int] | tuple[int, ...], skip_special: bool = True) -> bytes:
        tbl = self.piece if skip_special else self.raw_piece
        n_tbl = len(tbl)
        return b"".join(tbl[tid] for tid in ids if 0 <= tid < n_tbl)

    def decode_text(self, ids: list[int] | tuple[int, ...], skip_special: bool = True) -> str:
        return self.decode(ids, skip_special=skip_special).decode("utf-8", errors="replace")


def _sanitize_json_obj(val, strip_strict: bool = False):
    """Sanitizes JSON values matching tool_chat.zig (patch 0010): NaN/Inf -> None, strips function.strict."""
    if val is None or isinstance(val, (bool, int, str)):
        return val
    if isinstance(val, float):
        return None if (math.isnan(val) or math.isinf(val)) else val
    if isinstance(val, list):
        return [_sanitize_json_obj(item, strip_strict=strip_strict) for item in val]
    if isinstance(val, dict):
        out = {}
        for k, v in val.items():
            if strip_strict and k == "strict":
                continue
            child_strip = strip_strict and (k == "function")
            out[k] = _sanitize_json_obj(v, strip_strict=child_strip)
        return out
    return str(val)


def serialize_tools_json(tools) -> str | None:
    """Serializes OpenAI `tools` list for Tekken v15 `[AVAILABLE_TOOLS]` (strips `strict`, sanitizes floats)."""
    if not isinstance(tools, list) or not tools:
        return None
    sanitized = [_sanitize_json_obj(item, strip_strict=True) for item in tools]
    return json.dumps(sanitized, separators=(",", ":"), ensure_ascii=False)


def append_pixtral_image_tokens(out: list[int], merged_rows: int, merged_cols: int) -> None:
    """Appends Pixtral image span tokens matching chat.zig: ([IMG]*cols + [IMG_BREAK])*(rows-1) + ... + [IMG_END]."""
    if merged_rows <= 0 or merged_cols <= 0:
        raise ValueError("merged_rows and merged_cols must be positive")
    for r in range(merged_rows):
        out.extend([Special.IMAGE] * merged_cols)
        out.append(Special.IMAGE_END if r + 1 == merged_rows else Special.IMAGE_BREAK)


def _extract_tool_call(tc: dict) -> tuple[str, str]:
    """Extracts (name, arguments_str) from either OpenAI nested `function` or flat tool_call dict."""
    fn = tc.get("function") if isinstance(tc.get("function"), dict) else tc
    name = str(fn.get("name") or "")
    raw_args = fn.get("arguments")
    if raw_args is None:
        args = "{}"
    elif isinstance(raw_args, str):
        args = raw_args if raw_args else "{}"
    else:
        args = json.dumps(_sanitize_json_obj(raw_args), separators=(",", ":"), ensure_ascii=False)
    return name, args


def _append_content_ids(tok: TekkenTokenizer, out: list[int], content, bad_req_cls=ValueError) -> None:
    if content is None:
        return
    if isinstance(content, str):
        if content:
            out.extend(tok.encode(content, parse_special=False))
        return
    if isinstance(content, list):
        for part in content:
            if isinstance(part, str):
                if part:
                    out.extend(tok.encode(part, parse_special=False))
            elif isinstance(part, dict):
                ptype = part.get("type")
                if ptype in ("text", "input_text", "output_text"):
                    txt = part.get("text") or ""
                    if txt:
                        out.extend(tok.encode(str(txt), parse_special=False))
                elif ptype == "image_grid":
                    append_pixtral_image_tokens(out, int(part["merged_rows"]), int(part["merged_cols"]))
                else:
                    raise bad_req_cls(f"unsupported content part type {ptype!r}")
        return
    out.extend(tok.encode(json.dumps(_sanitize_json_obj(content), separators=(",", ":")), parse_special=False))


def render_mistral5_chat_ids(
    tok: TekkenTokenizer,
    messages: list[dict],
    tools: list[dict] | None = None,
    bad_req_cls=ValueError,
) -> list[int]:
    """Encodes OpenAI chat messages + optional `tools` into exact Tekken v15 token IDs (matching chat.zig)."""
    if not isinstance(messages, list) or not messages:
        raise bad_req_cls("messages must be a non-empty list")

    tools_json = serialize_tools_json(tools) if tools else None
    first_user_idx: int | None = None
    for idx, m in enumerate(messages):
        if not isinstance(m, dict):
            raise bad_req_cls("each message must be an object")
        if m.get("role") == "user" and first_user_idx is None:
            first_user_idx = idx

    ids: list[int] = [Special.BOS]
    tools_emitted = False

    def emit_tools() -> None:
        nonlocal tools_emitted
        if tools_json:
            ids.append(Special.AVAILABLE_TOOLS)
            ids.extend(tok.encode(tools_json, parse_special=False))
            ids.append(Special.AVAILABLE_TOOLS_END)
            tools_emitted = True

    for idx, m in enumerate(messages):
        role = m.get("role")
        if role in ("system", "developer"):
            ids.append(Special.SYSTEM_PROMPT)
            _append_content_ids(tok, ids, m.get("content"), bad_req_cls=bad_req_cls)
            ids.append(Special.SYSTEM_PROMPT_END)
        elif role == "user":
            if tools_json and not tools_emitted and first_user_idx == idx:
                emit_tools()
            ids.append(Special.INST)
            _append_content_ids(tok, ids, m.get("content"), bad_req_cls=bad_req_cls)
            ids.append(Special.INST_END)
        elif role == "assistant":
            reasoning = m.get("reasoning_content")
            if reasoning is None:
                reasoning = m.get("reasoning")
            if isinstance(reasoning, str) and reasoning:
                ids.append(Special.THINK)
                ids.extend(tok.encode(reasoning, parse_special=False))
                ids.append(Special.THINK_END)
            _append_content_ids(tok, ids, m.get("content"), bad_req_cls=bad_req_cls)
            for tc in m.get("tool_calls") or []:
                if not isinstance(tc, dict):
                    continue
                name, args = _extract_tool_call(tc)
                ids.append(Special.TOOL_CALLS)
                if name:
                    ids.extend(tok.encode(name, parse_special=False))
                ids.append(Special.ARGS)
                ids.extend(tok.encode(args or "{}", parse_special=False))
            ids.append(Special.EOS)
        elif role == "tool":
            ids.append(Special.TOOL_RESULTS)
            _append_content_ids(tok, ids, m.get("content"), bad_req_cls=bad_req_cls)
            ids.append(Special.TOOL_RESULTS_END)
        else:
            if tools_json and not tools_emitted and first_user_idx is None:
                emit_tools()
            ids.append(Special.INST)
            _append_content_ids(tok, ids, m.get("content"), bad_req_cls=bad_req_cls)
            ids.append(Special.INST_END)

    if tools_json and not tools_emitted:
        emit_tools()

    return ids


def _content_str(content, bad_req_cls=ValueError) -> str:
    if content is None:
        return ""
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        parts = []
        for part in content:
            if isinstance(part, str):
                parts.append(part)
            elif isinstance(part, dict) and part.get("type") in ("text", "input_text", "output_text"):
                parts.append(str(part.get("text") or ""))
            else:
                raise bad_req_cls(f"unsupported content part {part!r}")
        return "".join(parts)
    return json.dumps(_sanitize_json_obj(content), separators=(",", ":"), ensure_ascii=False)


def render_mistral5_chat(messages: list[dict], tools: list[dict] | None = None, bad_req_cls=ValueError) -> str:
    """Renders OpenAI chat messages + optional tools into a Tekken v15 prompt string."""
    if not isinstance(messages, list) or not messages:
        raise bad_req_cls("messages must be a non-empty list")
    tools_json = serialize_tools_json(tools) if tools else None
    first_user_idx: int | None = None
    for idx, m in enumerate(messages):
        if not isinstance(m, dict):
            raise bad_req_cls("each message must be an object")
        if m.get("role") == "user" and first_user_idx is None:
            first_user_idx = idx

    out = ["<s>"]
    tools_emitted = False

    def emit_tools() -> None:
        nonlocal tools_emitted
        if tools_json:
            out.append(f"[AVAILABLE_TOOLS]{tools_json}[/AVAILABLE_TOOLS]")
            tools_emitted = True

    for idx, m in enumerate(messages):
        role = m.get("role")
        body = _content_str(m.get("content"), bad_req_cls=bad_req_cls)
        if role in ("system", "developer"):
            out.append(f"[SYSTEM_PROMPT]{body}[/SYSTEM_PROMPT]")
        elif role == "user":
            if tools_json and not tools_emitted and first_user_idx == idx:
                emit_tools()
            out.append(f"[INST]{body}[/INST]")
        elif role == "assistant":
            reasoning = m.get("reasoning_content")
            if reasoning is None:
                reasoning = m.get("reasoning")
            if isinstance(reasoning, str) and reasoning:
                out.append(f"[THINK]{reasoning}[/THINK]")
            out.append(body)
            for tc in m.get("tool_calls") or []:
                if not isinstance(tc, dict):
                    continue
                name, args = _extract_tool_call(tc)
                out.append(f"[TOOL_CALLS]{name}[ARGS]{args or '{}'}")
            out.append("</s>")
        elif role == "tool":
            out.append(f"[TOOL_RESULTS]{body}[/TOOL_RESULTS]")
        else:
            if tools_json and not tools_emitted and first_user_idx is None:
                emit_tools()
            out.append(f"[INST]{body}[/INST]")

    if tools_json and not tools_emitted:
        emit_tools()

    return "".join(out)


class Mistral5StreamParser:
    """Stateful Tekken v15 chat/reasoning/tool-call parser matching patches 0009-0010 (`tool_chat.zig`).

    Supports both:
      - `feed_events(tid)` / `finish_events()` -> list of OpenAI delta dicts
        (`{"reasoning_content": ...}`, `{"content": ...}`, `{"tool_calls": [...]}`),
      - `feed(tid)` / `finish()` -> `(reasoning_delta, content_delta)` tuple compatible with
        `plasm_openai.py`'s stream parser interface (tool call deltas are still tracked on
        `self.tool_calls` and `self.pending_tool_deltas`).
    """

    def __init__(self, tok: TekkenTokenizer, *, req_id: int | str = 0, is_chat: bool = True):
        self.tok = tok
        self.req_id = req_id
        self.is_chat = is_chat
        self.mode: str = "normal"  # normal | think | tool_name | tool_call_id | tool_args
        self._utf8_buf = bytearray()
        self._cur_name = bytearray()
        self._cur_id = bytearray()
        self._cur_args = bytearray()
        self._stream_header_sent = False
        self._stream_args_emitted = False
        self.tool_index: int = 0
        self.content_parts: list[str] = []
        self.reasoning_parts: list[str] = []
        self.tool_calls: list[dict] = []
        self.pending_tool_deltas: list[dict] = []

    @property
    def has_tool_calls(self) -> bool:
        return self.tool_index > 0

    @property
    def content(self) -> str:
        return "".join(self.content_parts)

    @property
    def reasoning_content(self) -> str:
        return "".join(self.reasoning_parts)

    def _flush_utf8(self, final: bool = False) -> str:
        if not self._utf8_buf:
            return ""
        if final:
            s = bytes(self._utf8_buf).decode("utf-8", errors="replace")
            self._utf8_buf.clear()
            return s
        n = len(self._utf8_buf)
        for cut in range(n, max(n - 4, 0), -1):
            try:
                s = bytes(self._utf8_buf[:cut]).decode("utf-8")
                del self._utf8_buf[:cut]
                return s
            except UnicodeDecodeError:
                continue
        if n >= 4:
            s = bytes(self._utf8_buf[:-3]).decode("utf-8", errors="replace")
            del self._utf8_buf[:-3]
            return s
        return ""

    def _make_call_id(self, idx: int) -> str:
        cid = self._cur_id.decode("utf-8", errors="replace").strip()
        return cid if cid else f"call_{self.req_id}_{idx}"

    def _clear_cur(self) -> None:
        self._cur_name.clear()
        self._cur_id.clear()
        self._cur_args.clear()
        self._stream_header_sent = False
        self._stream_args_emitted = False

    def _emit_tool_header(self, events: list[dict], idx: int, cid: str, name: str, init_args: str) -> None:
        tc_delta = {
            "index": idx,
            "id": cid,
            "type": "function",
            "function": {"name": name, "arguments": init_args},
        }
        events.append({"tool_calls": [tc_delta]})
        self.pending_tool_deltas.append(tc_delta)

    def _emit_tool_args(self, events: list[dict], idx: int, piece: str) -> None:
        tc_delta = {"index": idx, "function": {"arguments": piece}}
        events.append({"tool_calls": [tc_delta]})
        self.pending_tool_deltas.append(tc_delta)

    def _record_completed_tool(self, events: list[dict], cid: str, name: str, args: str) -> None:
        self._emit_tool_header(events, self.tool_index, cid, name, args)
        self.tool_calls.append(
            {
                "id": cid,
                "type": "function",
                "function": {"name": name, "arguments": args},
            }
        )
        self.tool_index += 1

    def _flush_text_mode_tail(self, events: list[dict]) -> None:
        rem = self._flush_utf8(final=True)
        if not rem:
            return
        if self.mode == "think":
            self.reasoning_parts.append(rem)
            events.append({"reasoning_content": rem})
        elif self.mode == "normal":
            self.content_parts.append(rem)
            events.append({"content": rem})
        elif self.mode == "tool_args":
            self._cur_args.extend(rem.encode("utf-8"))
            if self._stream_header_sent:
                self._emit_tool_args(events, self.tool_index, rem)
                self._stream_args_emitted = True

    def _finish_current_tool(self, events: list[dict]) -> None:
        self._flush_text_mode_tail(events)
        name = self._cur_name.decode("utf-8", errors="replace").strip()
        if self.mode == "tool_args":
            if self._stream_header_sent:
                if not self._stream_args_emitted:
                    self._emit_tool_args(events, self.tool_index, "{}")
                cid = self._make_call_id(self.tool_index)
                args_str = self._cur_args.decode("utf-8", errors="replace").strip() or "{}"
                self.tool_calls.append(
                    {
                        "id": cid,
                        "type": "function",
                        "function": {"name": name, "arguments": args_str},
                    }
                )
                self.tool_index += 1
        elif name:
            # JSON-array fallback: [TOOL_CALLS] [{"name": ..., "arguments": ...}] without [ARGS].
            if name.startswith("["):
                try:
                    parsed = json.loads(name)
                except json.JSONDecodeError:
                    parsed = None
                if isinstance(parsed, list):
                    for item in parsed:
                        if not isinstance(item, dict):
                            continue
                        fn_name = item.get("name")
                        if not isinstance(fn_name, str) or not fn_name:
                            continue
                        raw_id = item.get("id")
                        cid = raw_id if isinstance(raw_id, str) and raw_id else f"call_{self.req_id}_{self.tool_index}"
                        raw_args = item.get("arguments")
                        if raw_args is None:
                            args_str = "{}"
                        elif isinstance(raw_args, str):
                            args_str = raw_args
                        else:
                            args_str = json.dumps(
                                _sanitize_json_obj(raw_args), separators=(",", ":"), ensure_ascii=False
                            )
                        self._record_completed_tool(events, cid, fn_name, args_str)
                    self._clear_cur()
                    return
            cid = self._make_call_id(self.tool_index)
            self._record_completed_tool(events, cid, name, "{}")
        self._clear_cur()

    def feed_events(self, tid: int) -> list[dict]:
        """Feeds one generated token ID and returns a list of OpenAI delta dicts."""
        events: list[dict] = []
        if self.is_chat:
            if tid == Special.THINK:
                if self.mode not in ("normal", "think"):
                    self._finish_current_tool(events)
                else:
                    self._flush_text_mode_tail(events)
                self.mode = "think"
                return events
            if tid == Special.THINK_END:
                if self.mode == "think":
                    self._flush_text_mode_tail(events)
                    self.mode = "normal"
                return events
            if tid == Special.TOOL_CALLS:
                if self.mode not in ("normal", "think"):
                    self._finish_current_tool(events)
                else:
                    self._flush_text_mode_tail(events)
                self._clear_cur()
                self.mode = "tool_name"
                return events
            if tid == Special.CALL_ID and self.mode == "tool_name":
                self.mode = "tool_call_id"
                return events
            if tid == Special.ARGS and self.mode in ("tool_name", "tool_call_id"):
                self.mode = "tool_args"
                name = self._cur_name.decode("utf-8", errors="replace").strip()
                if name:
                    cid = self._make_call_id(self.tool_index)
                    self._emit_tool_header(events, self.tool_index, cid, name, "")
                    self._stream_header_sent = True
                return events

        piece = self.tok.piece[tid] if 0 <= tid < len(self.tok.piece) else b""
        if not piece:
            return events

        if self.mode == "tool_name":
            self._cur_name.extend(piece)
            return events
        if self.mode == "tool_call_id":
            self._cur_id.extend(piece)
            return events

        self._utf8_buf.extend(piece)
        txt = self._flush_utf8(final=False)
        if not txt:
            return events

        if self.mode == "normal":
            self.content_parts.append(txt)
            events.append({"content": txt})
        elif self.mode == "think":
            self.reasoning_parts.append(txt)
            events.append({"reasoning_content": txt})
        elif self.mode == "tool_args":
            self._cur_args.extend(txt.encode("utf-8"))
            if self._stream_header_sent:
                self._emit_tool_args(events, self.tool_index, txt)
                self._stream_args_emitted = True
        return events

    def finish_events(self) -> list[dict]:
        """Flushes any trailing UTF-8 bytes or open tool call at end-of-generation."""
        events: list[dict] = []
        if self.mode not in ("normal", "think"):
            self._finish_current_tool(events)
        else:
            self._flush_text_mode_tail(events)
        self.mode = "normal"
        return events

    def feed(self, tid: int) -> tuple[str, str]:
        """Compat wrapper returning `(reasoning_delta, content_delta)` like AtemStreamParser."""
        r_parts: list[str] = []
        c_parts: list[str] = []
        for ev in self.feed_events(tid):
            if "reasoning_content" in ev:
                r_parts.append(ev["reasoning_content"])
            if "content" in ev:
                c_parts.append(ev["content"])
        return "".join(r_parts), "".join(c_parts)

    def finish(self) -> tuple[str, str]:
        """Compat wrapper returning trailing `(reasoning_delta, content_delta)`."""
        r_parts: list[str] = []
        c_parts: list[str] = []
        for ev in self.finish_events():
            if "reasoning_content" in ev:
                r_parts.append(ev["reasoning_content"])
            if "content" in ev:
                c_parts.append(ev["content"])
        return "".join(r_parts), "".join(c_parts)


def _run_self_tests() -> None:
    # 1. Right-aligned 3-digit number grouping & Tekken pre-tokenization.
    assert split_tekken("12345") == [b"12", b"345"], split_tekken("12345")
    assert split_tekken("1234") == [b"1", b"234"], split_tekken("1234")
    assert split_tekken("123") == [b"123"], split_tekken("123")
    assert split_tekken("123456") == [b"123", b"456"], split_tekken("123456")
    assert split_tekken("1234567") == [b"1", b"234", b"567"], split_tekken("1234567")
    assert split_tekken("17 * 23 =") == [b"17", b" *", b" ", b"23", b" ="], split_tekken("17 * 23 =")
    assert split_tekken("Hello, world! 12345\n  foo") == [
        b"Hello",
        b",",
        b" world",
        b"!",
        b" ",
        b"12",
        b"345",
        b"\n",
        b" ",
        b" foo",
    ], split_tekken("Hello, world! 12345\n  foo")
    assert split_tekken("don't   go") == [b"don", b"'t", b"  ", b" go"], split_tekken("don't   go")
    assert split_tekken("café naïve") == ["café".encode(), " naïve".encode()]

    # 2. Tekken v15 tokenizer BPE + special tokens + round-trip (matching tekken.zig unit test).
    vocab_entries = [{"rank": b, "token_bytes": base64.b64encode(bytes([b])).decode("ascii")} for b in range(256)]
    vocab_entries.append({"rank": 256, "token_bytes": base64.b64encode(b"hi").decode("ascii")})
    tk = TekkenTokenizer.from_dict(
        {
            "config": {"default_num_special_tokens": 40, "default_vocab_size": 297},
            "special_tokens": [
                {"rank": 0, "token_str": "<unk>", "is_control": True},
                {"rank": 1, "token_str": "<s>", "is_control": True},
                {"rank": 2, "token_str": "</s>", "is_control": True},
                {"rank": 3, "token_str": "[INST]", "is_control": True},
                {"rank": 4, "token_str": "[/INST]", "is_control": True},
                {"rank": 5, "token_str": "[AVAILABLE_TOOLS]", "is_control": True},
                {"rank": 6, "token_str": "[/AVAILABLE_TOOLS]", "is_control": True},
                {"rank": 7, "token_str": "[TOOL_RESULTS]", "is_control": True},
                {"rank": 8, "token_str": "[/TOOL_RESULTS]", "is_control": True},
                {"rank": 9, "token_str": "[TOOL_CALLS]", "is_control": True},
                {"rank": 10, "token_str": "[IMG]", "is_control": True},
                {"rank": 12, "token_str": "[IMG_BREAK]", "is_control": True},
                {"rank": 13, "token_str": "[IMG_END]", "is_control": True},
                {"rank": 17, "token_str": "[SYSTEM_PROMPT]", "is_control": True},
                {"rank": 18, "token_str": "[/SYSTEM_PROMPT]", "is_control": True},
                {"rank": 32, "token_str": "[ARGS]", "is_control": True},
                {"rank": 33, "token_str": "[CALL_ID]", "is_control": True},
                {"rank": 34, "token_str": "[THINK]", "is_control": False},
                {"rank": 35, "token_str": "[/THINK]", "is_control": False},
            ],
            "vocab": vocab_entries,
        }
    )
    assert tk.special_id("[IMG]") == 10
    assert tk.special_id("[IMG_BREAK]") == 12
    assert tk.special_id("[IMG_END]") == 13
    ids = tk.encode("<s>[INST][IMG][IMG_END]hi[/INST][THINK]hi[/THINK]</s>", parse_special=True)
    assert ids == [1, 3, 10, 13, 296, 4, 34, 296, 35, 2], ids
    assert tk.decode(ids, skip_special=True) == b"hihi"
    assert tk.decode_text(ids, skip_special=False) == "<s>[INST][IMG][IMG_END]hi[/INST][THINK]hi[/THINK]</s>"

    # 3. Pixtral image span layout (matching chat.zig unit test).
    img_ids: list[int] = []
    append_pixtral_image_tokens(img_ids, merged_rows=2, merged_cols=3)
    assert img_ids == [10, 10, 10, 12, 10, 10, 10, 13], img_ids

    # 4. Multi-turn chat + tools formatting (matching chat.zig unit test).
    tk_small = TekkenTokenizer.from_dict(
        {
            "config": {"default_num_special_tokens": 40, "default_vocab_size": 44},
            "special_tokens": [],
            "vocab": [
                {"rank": 0, "token_bytes": base64.b64encode(b"a").decode("ascii")},
                {"rank": 1, "token_bytes": base64.b64encode(b"b").decode("ascii")},
                {"rank": 2, "token_bytes": base64.b64encode(b"c").decode("ascii")},
                {"rank": 3, "token_bytes": base64.b64encode(b"d").decode("ascii")},
            ],
        }
    )
    chat_ids = render_mistral5_chat_ids(
        tk_small,
        [
            {"role": "system", "content": "a"},
            {"role": "user", "content": "b"},
            {"role": "assistant", "tool_calls": [{"id": "call_1", "name": "a", "arguments": "b"}]},
            {"role": "tool", "tool_call_id": "call_1", "content": "c"},
            {"role": "user", "content": "d"},
        ],
        tools=None,
    )
    assert chat_ids == [1, 17, 40, 18, 3, 41, 4, 9, 40, 32, 41, 2, 7, 42, 8, 3, 43, 4], chat_ids

    # 5. serialize_tools_json strips function.strict and sanitizes NaN/Inf (patch 0010).
    tools_spec = [
        {
            "type": "function",
            "strict": True,
            "function": {
                "name": "bash",
                "strict": True,
                "parameters": {
                    "type": "object",
                    "properties": {"x": {"maximum": 1e308, "minimum": 0.5, "bad": float("nan")}},
                },
            },
        }
    ]
    tjson = serialize_tools_json(tools_spec)
    assert tjson is not None
    assert '"strict"' not in tjson
    assert '"name":"bash"' in tjson
    assert '"bad":null' in tjson
    assert "0.5" in tjson

    # 6. Mistral5StreamParser: [THINK] + parallel tool calls with/without [CALL_ID] (patch 0009).
    tk_tc = TekkenTokenizer.from_dict(
        {
            "config": {"default_num_special_tokens": 40, "default_vocab_size": 46},
            "special_tokens": [],
            "vocab": [
                {"rank": 0, "token_bytes": base64.b64encode(b"read").decode("ascii")},
                {"rank": 1, "token_bytes": base64.b64encode(b'{"p":"a"}').decode("ascii")},
                {"rank": 2, "token_bytes": base64.b64encode(b"hi").decode("ascii")},
                {"rank": 3, "token_bytes": base64.b64encode(b"cid1").decode("ascii")},
                {"rank": 4, "token_bytes": base64.b64encode(b"{}").decode("ascii")},
                {"rank": 5, "token_bytes": base64.b64encode(b"ok").decode("ascii")},
            ],
        }
    )
    seq = [34, 42, 35, 45, 9, 40, 32, 41, 9, 40, 33, 43, 32, 44]
    parser = Mistral5StreamParser(tk_tc, req_id=7, is_chat=True)
    all_events: list[dict] = []
    for t in seq:
        all_events.extend(parser.feed_events(t))
    all_events.extend(parser.finish_events())
    assert parser.reasoning_content == "hi", parser.reasoning_content
    assert parser.content == "ok", parser.content
    assert parser.has_tool_calls and len(parser.tool_calls) == 2
    assert parser.tool_calls[0] == {
        "id": "call_7_0",
        "type": "function",
        "function": {"name": "read", "arguments": '{"p":"a"}'},
    }
    assert parser.tool_calls[1] == {
        "id": "cid1",
        "type": "function",
        "function": {"name": "read", "arguments": "{}"},
    }
    assert {"reasoning_content": "hi"} in all_events
    assert {"content": "ok"} in all_events

    # 7. Patch 0010 edge case: streaming empty [ARGS] emits "{}" and stray [/THINK] is ignored.
    tk_edge = TekkenTokenizer.from_dict(
        {
            "config": {"default_num_special_tokens": 40, "default_vocab_size": 42},
            "special_tokens": [],
            "vocab": [
                {"rank": 0, "token_bytes": base64.b64encode(b"ping").decode("ascii")},
                {"rank": 1, "token_bytes": base64.b64encode(b'{"a":1}').decode("ascii")},
            ],
        }
    )
    edge_seq = [9, 40, 32, 9, 40, 32, 35, 41]
    p2 = Mistral5StreamParser(tk_edge, req_id=9, is_chat=True)
    ev2: list[dict] = []
    for t in edge_seq:
        ev2.extend(p2.feed_events(t))
    ev2.extend(p2.finish_events())
    assert p2.tool_index == 2
    assert {"tool_calls": [{"index": 0, "function": {"arguments": "{}"}}]} in ev2
    assert {"tool_calls": [{"index": 1, "function": {"arguments": '{"a":1}'}}]} in ev2

    # 8. Multi-byte UTF-8 split across consecutive tokens inside [THINK] and normal content.
    crab = "🦀".encode()
    tk_u8 = TekkenTokenizer.from_dict(
        {
            "config": {"default_num_special_tokens": 40, "default_vocab_size": 44},
            "special_tokens": [],
            "vocab": [{"rank": i, "token_bytes": base64.b64encode(crab[i : i + 1]).decode("ascii")} for i in range(4)],
        }
    )
    p3 = Mistral5StreamParser(tk_u8, req_id=1, is_chat=True)
    out_r = []
    out_c = []
    for t in [34, 40, 41, 42, 43, 35, 40, 41, 42, 43]:
        r_d, c_d = p3.feed(t)
        out_r.append(r_d)
        out_c.append(c_d)
    r_d, c_d = p3.finish()
    out_r.append(r_d)
    out_c.append(c_d)
    assert "".join(out_r) == "🦀"
    assert "".join(out_c) == "🦀"

    print("mistral5_profile.py self-tests PASSED (8/8 checks)")


if __name__ == "__main__":
    _run_self_tests()
