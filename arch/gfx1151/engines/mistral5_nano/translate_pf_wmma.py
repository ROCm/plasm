#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Translate gfx1201 Mistral 5 Nano Wide-M WMMA (+ FP8) Prefill Kernels to gfx1151 (RDNA 3.5).

Uses arch/gfx1151/translate/plasm_isa.py for exact lift + non-WMMA ISA translation, then lowers:
  1. gfx1201 v_wmma_i32_16x16x16_iu8  (A:2, B:2 -> gfx1151 A:4, B:4 replicated half-waves)
  2. gfx1201 v_wmma_f32_16x16x16_bf16 (A:4, B:4 -> gfx1151 A:8, B:8 replicated half-waves)
  3. gfx1201 v_wmma_f32_16x16x16_f16  (A:4, B:4 -> gfx1151 A:8, B:8 replicated half-waves)
     with exact 4-ds_bpermute D11 (row=2r + l>>4) -> D12 (row=(l>>4)*8 + r) output bijection
     and automatic intra-basic-block operand replication caching!
  4. gfx1201 hardware FP8 converts (v_cvt_pk_f32_fp8_e32/e64, v_cvt_pk_fp8_f32) ->
     exact branchless software OCP FP8 E4M3FN using dedicated SGPR compare target (never touches vcc_lo!).

Usage:
  translate_pf_wmma.py <out_dir> <kernel.asm> [--out-name <name>] [--nasm-def <DEF>]...
"""

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
PORT = HERE.parents[3]
TRANS_DIR = PORT / "arch/gfx1151/translate"
sys.path.insert(0, str(TRANS_DIR))
import plasm_isa


def _th_scope_to_cpol_ext(ctx, i):
    th = plasm_isa.get_mod(i.mods, "th")
    scope = plasm_isa.get_mod(i.mods, "scope")
    bits = []
    is_atomic = "atomic" in i.mnem
    is_store = i.mnem.startswith("global_store_")
    if th in (None, "TH_LOAD_RT", "TH_STORE_RT"):
        pass
    elif th in ("TH_LOAD_NT", "TH_STORE_NT", "TH_LOAD_BYPASS", "TH_STORE_BYPASS"):
        bits.append("slc")
    elif th == "TH_ATOMIC_RETURN" and is_atomic:
        bits.append("glc")
    else:
        raise plasm_isa.Fail("cache policy th:%s has no translator rule" % th)

    if scope in (None, "SCOPE_CU"):
        pass
    elif scope in ("SCOPE_SE", "SCOPE_DEV"):
        if "glc" not in bits:
            bits.append("glc")
    elif scope == "SCOPE_SYS":
        if "glc" not in bits:
            bits.append("glc")
        if is_atomic:
            if "slc" not in bits:
                bits.append("slc")
        elif not is_store and "dlc" not in bits:
            bits.append("dlc")
    else:
        raise plasm_isa.Fail("cache policy scope:%s has no translator rule for %s" % (scope, i.mnem))
    return bits


plasm_isa.th_scope_to_cpol = _th_scope_to_cpol_ext


def run(cmd, cwd=None):
    r = subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, check=False)
    if r.returncode != 0:
        raise RuntimeError(f"cmd failed ({r.returncode}): {' '.join(map(str, cmd))}\n{r.stdout}")
    return r.stdout


def parse_vrange(tok):
    tok = tok.strip()
    if tok == "0":
        return None
    m = re.match(r"^v\[(\d+):(\d+)\]$", tok)
    if m:
        return (int(m.group(1)), int(m.group(2)))
    m = re.match(r"^v(\d+)(?:\.[lh])?$", tok)
    if m:
        v = int(m.group(1))
        return (v, v)
    raise RuntimeError(f"Cannot parse VGPR operand: {tok!r}")


def vgpr_written_by(line):
    """Conservative set of VGPR indices written by a gfx1151 instruction line."""
    t = line.strip()
    if not t or t.startswith((";", ".", "s_")):
        return set()
    if t.startswith(
        ("global_store_", "ds_store_", "ds_write_", "v_cmp_", "v_cmpx_", "v_readfirstlane", "v_readlane", "v_nop")
    ):
        return set()
    parts = t.split(None, 1)
    if len(parts) < 2:
        return set()
    dst = parts[1].split(",", 1)[0].strip()
    m = re.match(r"^v\[(\d+):(\d+)\]$", dst)
    if m:
        return set(range(int(m.group(1)), int(m.group(2)) + 1))
    m = re.match(r"^v(\d+)(?:\.[lh])?$", dst)
    if m:
        return {int(m.group(1))}
    return set()


def emit_fp8_to_f32_byte(out, v_byte, v_dst, v_t0, v_t1, v_t2, s_map):
    """Exact OCP FP8 E4M3FN byte (in low 8 bits of v_byte) -> F32 in v_dst.
    Uses s_tmp_vcc (NEVER clobbers vcc_lo or scc!)."""
    sv = s_map["vcc"]
    out.append(f"  v_and_b32_e32 v{v_t0}, s{s_map['7f']}, v{v_byte}")
    out.append(f"  v_and_b32_e32 v{v_t1}, s{s_map['80']}, v{v_byte}")
    out.append(f"  v_lshlrev_b32_e32 v{v_t1}, 24, v{v_t1}")
    out.append(f"  v_add_nc_u32_e32 v{v_t2}, s{s_map['960']}, v{v_t0}")
    out.append(f"  v_lshlrev_b32_e32 v{v_t2}, 20, v{v_t2}")
    out.append(f"  v_or_b32_e32 v{v_dst}, s{s_map['16k']}, v{v_t0}")
    out.append(f"  v_subrev_f32_e32 v{v_dst}, s{s_map['16k']}, v{v_dst}")
    out.append(f"  v_cmp_gt_u32_e64 s{sv}, 8, v{v_t0}")
    out.append(f"  v_cndmask_b32_e64 v{v_dst}, v{v_t2}, v{v_dst}, s{sv}")
    out.append(f"  v_or_b32_e32 v{v_dst}, v{v_t1}, v{v_dst}")
    out.append(f"  v_cmp_eq_u32_e64 s{sv}, s{s_map['7f']}, v{v_t0}")
    out.append(f"  v_cndmask_b32_e64 v{v_dst}, v{v_dst}, s{s_map['qnan']}, s{sv}")


def emit_f32_to_fp8_byte(out, v_in, v_dst, v_t0, v_t1, v_t2, v_t3, s_map):
    """Exact branchless OCP FP8 E4M3FN encode: F32 v_in -> u8 in low byte of v_dst.
    Uses s_tmp_vcc (NEVER clobbers vcc_lo or scc!)."""
    sv = s_map["vcc"]
    out.append(f"  v_lshrrev_b32_e32 v{v_t0}, 24, v{v_in}")
    out.append(f"  v_and_b32_e32 v{v_t0}, s{s_map['80']}, v{v_t0}")
    out.append(f"  v_and_b32_e32 v{v_t1}, s{s_map['abs']}, v{v_in}")
    # Normal path cn -> v_t2
    out.append(f"  v_bfe_u32 v{v_t2}, v{v_t1}, 20, 1")
    out.append(f"  v_add_nc_u32_e32 v{v_t2}, s{s_map['rnd']}, v{v_t2}")
    out.append(f"  v_add_nc_u32_e32 v{v_t2}, v{v_t1}, v{v_t2}")
    out.append(f"  v_lshrrev_b32_e32 v{v_t2}, 20, v{v_t2}")
    out.append(f"  v_max_u32_e32 v{v_t2}, s{s_map['960']}, v{v_t2}")
    out.append(f"  v_add_nc_u32_e32 v{v_t2}, s{s_map['n960']}, v{v_t2}")
    out.append(f"  v_min_u32_e32 v{v_t2}, s{s_map['7e']}, v{v_t2}")
    # Subnormal path cb -> v_t3
    out.append(f"  v_mul_f32_e32 v{v_t3}, s{s_map['512']}, v{v_t1}")
    out.append(f"  v_rndne_f32_e32 v{v_t3}, v{v_t3}")
    out.append(f"  v_cvt_i32_f32_e32 v{v_t3}, v{v_t3}")
    out.append(f"  v_min_u32_e32 v{v_t3}, 8, v{v_t3}")
    # Select (mag < 0x3C800000) ? cb : cn
    out.append(f"  v_cmp_gt_u32_e64 s{sv}, s{s_map['sub']}, v{v_t1}")
    out.append(f"  v_cndmask_b32_e64 v{v_dst}, v{v_t2}, v{v_t3}, s{sv}")
    out.append(f"  v_or_b32_e32 v{v_dst}, v{v_t0}, v{v_dst}")
    # NaN -> 0x7f
    out.append(f"  v_cmp_lt_u32_e64 s{sv}, s{s_map['inf']}, v{v_t1}")
    out.append(f"  v_cndmask_b32_e64 v{v_dst}, v{v_dst}, s{s_map['7f']}, s{sv}")


def vgprs_referenced_by(line):
    """Conservative set of all VGPR indices read or written by a gfx1151 line."""
    t = line.split(";", 1)[0].strip()
    if not t or t.startswith((".", "s_")) or t.endswith(":"):
        return set()
    regs = set()
    for m in re.finditer(r"\bv\[(\d+):(\d+)\]", t):
        regs.update(range(int(m.group(1)), int(m.group(2)) + 1))
    for m in re.finditer(r"\bv(\d+)\b", t):
        regs.add(int(m.group(1)))
    return regs


def emit_d11_to_d12_inplace(out, d_lo, vS, vT, v_xor16, s_hi16, s_exec_save):
    """Convert 8-VGPR WMMA accumulator D[0..7] from gfx1151 D11 layout to gfx1201 D12 in place.
    Temporarily sets exec_lo = -1 so ds_bpermute exchanges all 32 lanes safely regardless of caller exec."""
    out.append(f"  s_mov_b32 s{s_exec_save}, exec_lo")
    out.append("  s_mov_b32 exec_lo, -1")
    for r in range(4):
        out.append(f"  v_cndmask_b32_e64 v{vS + r}, v{d_lo + 4 + r}, v{d_lo + r}, s{s_hi16}")
    for r in range(4):
        out.append(f"  ds_bpermute_b32 v{vS + r}, v{v_xor16}, v{vS + r}")
    # Save d[1..3] into vT[0..2] before waiting on ds_bpermute
    out.append(f"  v_mov_b32_e32 v{vT + 0}, v{d_lo + 2}")
    out.append(f"  v_mov_b32_e32 v{vT + 1}, v{d_lo + 3}")
    out.append(f"  v_mov_b32_e32 v{vT + 2}, v{d_lo + 1}")
    out.append("  s_waitcnt lgkmcnt(0)")
    out.append(f"  v_cndmask_b32_e64 v{d_lo + 0}, v{d_lo + 0}, v{vS + 0}, s{s_hi16}")
    out.append(f"  v_cndmask_b32_e64 v{d_lo + 7}, v{vS + 3}, v{d_lo + 7}, s{s_hi16}")
    out.append(f"  v_cndmask_b32_e64 v{d_lo + 1}, v{vS + 0}, v{d_lo + 4}, s{s_hi16}")
    out.append(f"  v_cndmask_b32_e64 v{d_lo + 2}, v{vT + 2}, v{vS + 1}, s{s_hi16}")
    out.append(f"  v_cndmask_b32_e64 v{d_lo + 3}, v{vS + 1}, v{d_lo + 5}, s{s_hi16}")
    out.append(f"  v_cndmask_b32_e64 v{d_lo + 4}, v{vT + 0}, v{vS + 2}, s{s_hi16}")
    out.append(f"  v_cndmask_b32_e64 v{d_lo + 5}, v{vS + 2}, v{d_lo + 6}, s{s_hi16}")
    out.append(f"  v_cndmask_b32_e64 v{d_lo + 6}, v{vT + 1}, v{vS + 3}, s{s_hi16}")
    out.append(f"  s_mov_b32 exec_lo, s{s_exec_save}")


ZERO_MOV_RE = re.compile(r"^v_mov_b32(?:_e32|_e64)?\s+v(\d+)\s*,\s*0\s*(?:;.*)?$")


def sgpr_written_by(code):
    """Conservative set of SGPR indices written by a stripped gfx1151 instruction."""
    if not code or code.startswith(".") or code.endswith(":"):
        return set()
    parts = code.split(None, 1)
    if len(parts) < 2:
        return set()
    mnem = parts[0]
    if mnem.startswith(
        (
            "s_branch",
            "s_cbranch",
            "s_waitcnt",
            "s_barrier",
            "s_cmp_",
            "s_bitcmp",
            "s_nop",
            "s_endpgm",
            "s_setpc",
            "s_clause",
            "s_sendmsg",
            "s_sleep",
            "s_sethalt",
            "s_setprio",
            "s_delay_alu",
            "s_denorm_mode",
            "s_store_",
            "s_buffer_store_",
        )
    ):
        return set()
    ops = [p.strip() for p in parts[1].split(",")]

    def _parse_sreg(op):
        m = re.match(r"^s\[(\d+):(\d+)\]$", op)
        if m:
            return set(range(int(m.group(1)), int(m.group(2)) + 1))
        m = re.match(r"^s(\d+)$", op)
        if m:
            return {int(m.group(1))}
        return set()

    if mnem.startswith(("s_", "v_readfirstlane", "v_readlane")) or (
        mnem.startswith("v_cmp_") and mnem.endswith("_e64")
    ):
        return _parse_sreg(ops[0])
    if mnem.startswith(("v_add_co_", "v_sub_co_", "v_subrev_co_", "v_div_scale_")) and len(ops) >= 2:
        return _parse_sreg(ops[1])
    return set()


def step_exec_state(t, exec_full, full_sgprs):
    """Transfer (exec_full, full_sgprs) across one line; exec_full is True iff exec_lo == -1."""
    code = t.split(";", 1)[0].strip()
    if not code or code.startswith(".") or code.endswith(":"):
        return exec_full, full_sgprs
    if re.match(r"^s_mov_b32\s+exec_lo\s*,\s*(-1|0x[fF]{8})\s*$", code):
        return True, full_sgprs
    m_rest = re.match(r"^s_mov_b32\s+exec_lo\s*,\s*s(\d+)\s*$", code)
    if m_rest:
        return (int(m_rest.group(1)) in full_sgprs), full_sgprs
    m_copy = re.match(r"^s_mov_b32\s+s(\d+)\s*,\s*exec_lo\s*$", code)
    if m_copy:
        sn = int(m_copy.group(1))
        return exec_full, ((full_sgprs | {sn}) if exec_full else (full_sgprs - {sn}))
    m_save = re.match(r"^s_(?:and|or|xor|andn2|orn2|nand|nor|xnor)_saveexec_b32\s+s(\d+)\s*,", code)
    if m_save:
        sn = int(m_save.group(1))
        return False, ((full_sgprs | {sn}) if exec_full else (full_sgprs - {sn}))
    if code.startswith("s_cbranch_exec"):
        return exec_full, full_sgprs
    if "exec" in code or code.startswith("v_cmpx"):
        return False, full_sgprs - sgpr_written_by(code)
    w = sgpr_written_by(code)
    if w:
        return exec_full, full_sgprs - w
    return exec_full, full_sgprs


def step_wmma_group_state(t, idx, g, gset, st, zmask, exec_full, parsed_wmma):
    """Single source of truth for per-group D11/D12/ZERO state transitions and WMMA deferral.

    Returns (new_st, new_zmask, need_flush, can_defer), where can_defer is bool when idx is a
    WMMA targeting g and None otherwise.
    """
    d_lo, d_hi = g
    if not t or t.startswith(".") or t.endswith(":"):
        return st, zmask, False, None
    if t.startswith("s_endpgm"):
        return "D12", 0, False, None
    if t.startswith("; HAND-REWRITE "):
        if idx in parsed_wmma:
            _, d_rng, a_rng, b_rng, c_rng, _ = parsed_wmma[idx]
            ab_overlap = (a_rng is not None and not (a_rng[1] < d_lo or d_hi < a_rng[0])) or (
                b_rng is not None and not (b_rng[1] < d_lo or d_hi < b_rng[0])
            )
            c_overlap = c_rng is not None and not (c_rng[1] < d_lo or d_hi < c_rng[0])
            if d_rng == g:
                can_defer = not ab_overlap and (c_rng is None or (c_rng == g and st in ("ZERO", "D11")))
                if can_defer:
                    return "D11", 0, False, True
                need_flush = st == "D11" and (ab_overlap or c_overlap)
                return "D12", 0, need_flush, False
            d_overlap = d_rng is not None and not (d_rng[1] < d_lo or d_hi < d_rng[0])
            if ab_overlap or c_overlap or d_overlap:
                return "D12", 0, st == "D11", None
            return st, zmask, False, None
        # Non-WMMA HAND-REWRITE (e.g. v_cvt_pk_*): flush and drop to D12 on any overlap
        if vgprs_referenced_by(t[len("; HAND-REWRITE ") :]) & gset:
            return "D12", 0, st == "D11", None
        return st, zmask, False, None
    if t.startswith(";"):
        return st, zmask, False, None
    code = t.split(";", 1)[0].strip()
    if "exec" in code or code.startswith("v_cmpx"):
        return st, 0, False, None
    m_z = ZERO_MOV_RE.match(t)
    if m_z:
        vr = int(m_z.group(1))
        if d_lo <= vr <= d_hi:
            if not exec_full:
                return "D12", 0, st == "D11", None
            need_flush = st == "D11"
            new_st = "D12" if need_flush else st
            new_zmask = zmask | (1 << (vr - d_lo))
            if new_zmask == 0xFF:
                new_st = "ZERO"
            return new_st, new_zmask, need_flush, None
        return st, zmask, False, None
    if vgprs_referenced_by(t) & gset:
        return "D12", 0, st == "D11", None
    return st, zmask, False, None


def analyze_wmma_defer(lines):
    """CFG-exact deferred D11->D12 layout analysis for WMMA accumulator groups.

    Returns (groups, bbs, flush_before_line, flush_at_bb_end, defer_wmma, need_vT8):
      - groups: sorted list of disjoint (d_lo, d_hi) 8-VGPR WMMA dst tuples
      - bbs: list of (start_line, end_line) basic blocks
      - flush_before_line[idx]: list of groups g to convert D11->D12 right before lines[idx]
      - flush_at_bb_end[bb]: list of groups g to convert D11->D12 at end of bb
      - defer_wmma[idx]: True iff WMMA at lines[idx] executes in native D11 deferred mode
      - need_vT8: True iff at least one WMMA executes in fallback D12 mode (needs 8-VGPR vT)
    """
    raw_groups = set()
    parsed_wmma = {}
    for idx, ln in enumerate(lines):
        t = ln.strip()
        if t.startswith("; HAND-REWRITE v_wmma_"):
            body = t[len("; HAND-REWRITE ") :].strip()
            mnem, ops, mods = plasm_isa.parse_one(body)
            d_rng = parse_vrange(ops[0])
            a_rng = parse_vrange(ops[1])
            b_rng = parse_vrange(ops[2])
            c_rng = parse_vrange(ops[3])
            parsed_wmma[idx] = (mnem, d_rng, a_rng, b_rng, c_rng, mods)
            if d_rng is not None and d_rng[1] - d_rng[0] == 7:
                raw_groups.add(d_rng)

    # Keep only mutually disjoint 8-VGPR WMMA dst groups
    groups = []
    for g in sorted(raw_groups):
        if any(g != h and not (g[1] < h[0] or h[1] < g[0]) for h in raw_groups):
            continue
        groups.append(g)

    if not groups:
        defer_wmma = {idx: False for idx in parsed_wmma}
        return [], [(0, len(lines))], {}, {}, defer_wmma, bool(parsed_wmma)

    # Build basic blocks over lines
    label_to_line = {}
    for idx, ln in enumerate(lines):
        t = ln.strip()
        if t.endswith(":") and not t.startswith(";"):
            label_to_line[t[:-1].strip()] = idx

    bb_starts = {0}
    for idx, ln in enumerate(lines):
        t = ln.strip()
        if t.endswith(":") and not t.startswith(";"):
            bb_starts.add(idx)
        elif t.startswith(("s_branch", "s_cbranch", "s_endpgm", "s_setpc")) and idx + 1 < len(lines):
            bb_starts.add(idx + 1)
    sorted_starts = sorted(bb_starts)
    start_to_bb = {s: bi for bi, s in enumerate(sorted_starts)}
    bbs = []
    for bi, s in enumerate(sorted_starts):
        e = sorted_starts[bi + 1] if bi + 1 < len(sorted_starts) else len(lines)
        bbs.append((s, e))

    # Build successor / predecessor lists
    succs = [[] for _ in bbs]
    preds = [[] for _ in bbs]
    term_idx = [None] * len(bbs)
    for bi, (s, e) in enumerate(bbs):
        last_i = None
        for idx in range(e - 1, s - 1, -1):
            t = lines[idx].strip()
            if t and not t.startswith((";", ".")):
                last_i = idx
                break
        if last_i is None:
            if bi + 1 < len(bbs):
                succs[bi].append(bi + 1)
            continue
        t = lines[last_i].strip()
        if t.startswith("s_endpgm"):
            term_idx[bi] = last_i
        elif t.startswith("s_branch"):
            term_idx[bi] = last_i
            tgt = t.split()[1].strip()
            if tgt in label_to_line:
                succs[bi].append(start_to_bb[label_to_line[tgt]])
        elif t.startswith("s_cbranch"):
            term_idx[bi] = last_i
            tgt = t.split()[1].strip()
            if tgt in label_to_line:
                succs[bi].append(start_to_bb[label_to_line[tgt]])
            if bi + 1 < len(bbs):
                succs[bi].append(bi + 1)
        elif t.startswith("s_setpc"):
            term_idx[bi] = last_i
        else:
            if bi + 1 < len(bbs):
                succs[bi].append(bi + 1)
    for bi, sl in enumerate(succs):
        for sb in sl:
            preds[sb].append(bi)

    # CFG dataflow for exec_full (True iff exec_lo is provably -1)
    exec_in = [None] * len(bbs)
    exec_out = [None] * len(bbs)
    exec_in[0] = (True, frozenset())
    changed = True
    while changed:
        changed = False
        for bi in range(len(bbs)):
            if exec_in[bi] is None:
                continue
            ef, fs = exec_in[bi]
            s, e = bbs[bi]
            for idx in range(s, e):
                ef, fs = step_exec_state(lines[idx].strip(), ef, fs)
            out_val = (ef, fs)
            if out_val != exec_out[bi]:
                exec_out[bi] = out_val
                changed = True
        for bi in range(1, len(bbs)):
            pvals = [exec_out[p] for p in preds[bi] if exec_out[p] is not None]
            if not pvals:
                continue
            nst = (all(v[0] for v in pvals), frozenset.intersection(*(v[1] for v in pvals)))
            if nst != exec_in[bi]:
                exec_in[bi] = nst
                changed = True

    exec_full_at_line = [False] * len(lines)
    for bi, (s, e) in enumerate(bbs):
        if exec_in[bi] is None:
            continue
        ef, fs = exec_in[bi]
        for idx in range(s, e):
            exec_full_at_line[idx] = ef
            ef, fs = step_exec_state(lines[idx].strip(), ef, fs)

    # Per-group monotonic CFG dataflow over accumulator lattice states
    force_flush_term = set()

    def run_group(g):
        d_lo, d_hi = g
        gset = set(range(d_lo, d_hi + 1))

        def sim_bb(bi, st_in):
            st = st_in
            zmask = 0
            flushes = []
            defer_map = {}
            s, e = bbs[bi]
            t_i = term_idx[bi]
            for idx in range(s, e):
                if idx == t_i and (bi, g) in force_flush_term:
                    if st == "D11":
                        flushes.append(idx)
                        st = "D12"
                    zmask = 0
                t = lines[idx].strip()
                st, zmask, need_flush, can_defer = step_wmma_group_state(
                    t, idx, g, gset, st, zmask, exec_full_at_line[idx], parsed_wmma
                )
                if need_flush:
                    flushes.append(idx)
                if can_defer is not None:
                    defer_map[idx] = can_defer
            return st, flushes, defer_map

        while True:
            in_st = ["BOT"] * len(bbs)
            out_st = ["BOT"] * len(bbs)
            in_st[0] = "D12"
            changed = True
            while changed:
                changed = False
                for bi in range(len(bbs)):
                    if in_st[bi] == "BOT":
                        continue
                    ost, _, _ = sim_bb(bi, in_st[bi])
                    if ost != out_st[bi]:
                        out_st[bi] = ost
                        changed = True
                for bi in range(1, len(bbs)):
                    pstates = [out_st[p] for p in preds[bi] if out_st[p] != "BOT"]
                    if not pstates:
                        continue
                    if "D12" in pstates:
                        nst = "D12"
                    elif "D11" in pstates:
                        nst = "D11"
                    else:
                        nst = "ZERO"
                    if nst != in_st[bi]:
                        in_st[bi] = nst
                        changed = True

            split_fixed = False
            bb_end_flush = set()
            for bi in range(len(bbs)):
                if out_st[bi] != "D11":
                    continue
                d12_succs = [sb for sb in succs[bi] if in_st[sb] == "D12"]
                if not d12_succs:
                    continue
                if len(d12_succs) == len(succs[bi]):
                    bb_end_flush.add(bi)
                else:
                    force_flush_term.add((bi, g))
                    split_fixed = True
            if not split_fixed:
                flushes_by_line = {}
                defer_map = {}
                for bi in range(len(bbs)):
                    if in_st[bi] == "BOT":
                        continue
                    _, fl, dm = sim_bb(bi, in_st[bi])
                    for idx in fl:
                        flushes_by_line.setdefault(idx, []).append(g)
                    defer_map.update(dm)
                return flushes_by_line, bb_end_flush, defer_map

    flush_before_line = {}
    flush_at_bb_end = {}
    defer_wmma = {idx: False for idx in parsed_wmma}
    for g in groups:
        fbl, fbe, dm = run_group(g)
        for idx, gl in fbl.items():
            flush_before_line.setdefault(idx, []).extend(gl)
        for bi in fbe:
            t_i = term_idx[bi]
            if t_i is not None:
                flush_before_line.setdefault(t_i, []).append(g)
            else:
                flush_at_bb_end.setdefault(bi, []).append(g)
        defer_wmma.update(dm)

    need_vT8 = any(not defer_wmma[idx] for idx in parsed_wmma)
    return groups, bbs, flush_before_line, flush_at_bb_end, defer_wmma, need_vT8


def lower_gfx11_src(src11: str, rep: dict, lut_off: int | None = None):
    lines = src11.splitlines()

    # Scan for HAND-REWRITE categories & true max VGPR/SGPR used in src11
    has_wmma = False
    has_wmma_f16 = False
    has_fp8_dec = False
    has_fp8_enc = False
    max_v = rep["vgprs_desc_out"] - 1
    max_s = max(rep.get("sgprs_max_ref", 1) - 1, 2)
    for ln in lines:
        for m in re.finditer(r"\bv(\d+)\b", ln):
            max_v = max(max_v, int(m.group(1)))
        for m in re.finditer(r"\bv\[(\d+):(\d+)\]", ln):
            max_v = max(max_v, int(m.group(1)), int(m.group(2)))
        for m in re.finditer(r"\bs(\d+)\b", ln):
            max_s = max(max_s, int(m.group(1)))
        for m in re.finditer(r"\bs\[(\d+):(\d+)\]", ln):
            max_s = max(max_s, int(m.group(1)), int(m.group(2)))
        t = ln.strip()
        if t.startswith("; HAND-REWRITE "):
            body = t[len("; HAND-REWRITE ") :].strip()
            if body.startswith("v_wmma_"):
                has_wmma = True
                if "_bf16" in body or "_f16" in body:
                    has_wmma_f16 = True
            elif body.startswith("v_cvt_pk_f32_fp8"):
                has_fp8_dec = True
            elif body.startswith("v_cvt_pk_fp8_f32"):
                has_fp8_enc = True
            else:
                raise RuntimeError(f"Unsupported HAND-REWRITE instruction: {body}")

    # Run CFG deferred D11->D12 analysis before VGPR allocation to size vT (3 vs 8 VGPRs)
    if has_wmma:
        _, bbs, flush_before_line, flush_at_bb_end, defer_wmma, need_vT8 = analyze_wmma_defer(lines)
    else:
        bbs, flush_before_line, flush_at_bb_end, defer_wmma, need_vT8 = (
            [(0, len(lines))],
            {},
            {},
            {},
            False,
        )

    # Allocate fresh scratch VGPRs and SGPRs above max_v / max_s
    vcur = max_v + 1
    scur = max_s + 1

    def alloc_v(n=1):
        nonlocal vcur
        r = vcur
        vcur += n
        return r

    def alloc_s(n=1):
        nonlocal scur
        r = scur
        scur += n
        return r

    v_xor16 = alloc_v(1) if has_wmma else None
    s_hi16 = alloc_s(1) if has_wmma else None
    s_exec_save = alloc_s(1) if has_wmma else None

    if has_wmma:
        ab_sz = 8 if has_wmma_f16 else 4
        vA = alloc_v(ab_sz)
        vB = alloc_v(ab_sz)
        vT = alloc_v(8 if need_vT8 else 3)  # 8 only if D12 fallback WMMA exists, else 3 for in-place flush
        vS = alloc_v(4)  # bpermute scratch for A and D11->D12 flush
        vSB = alloc_v(4) if (vcur + 4 <= 256) else None  # batch A+B ds_bpermute into 1 waitcnt
    else:
        vA = vB = vT = vS = vSB = None

    use_fp8_lut = has_fp8_dec and lut_off is not None

    s_fp8 = {}
    if has_fp8_dec or has_fp8_enc:
        v_fp8_src = alloc_v(1) if (has_fp8_enc or not use_fp8_lut) else None
        v_fp8_b0 = alloc_v(1)
        v_fp8_t0 = alloc_v(1)
        v_fp8_t1 = alloc_v(1)
        v_fp8_t2 = alloc_v(1)
        v_fp8_t3 = alloc_v(1) if has_fp8_enc else None
        s_fp8["vcc"] = alloc_s(1)
        for k in ("7f", "80", "960", "16k", "qnan"):
            s_fp8[k] = alloc_s(1)
        if has_fp8_enc:
            for k in ("abs", "inf", "sub", "rnd", "n960", "7e", "512"):
                s_fp8[k] = alloc_s(1)
            if use_fp8_lut:
                s_fp8["3fc"] = alloc_s(1)
        elif use_fp8_lut:
            # Reuse s_fp8["7f"] after prologue LUT build (zero extra SGPRs)
            s_fp8["3fc"] = s_fp8["7f"]

    assert vcur <= 256, f"VGPR overflow: {vcur} > 256"
    assert scur <= 106, f"SGPR overflow: {scur} > 106"

    out = []
    # Intra-block operand cache for A and B replications
    cache_A = None
    cache_B = None
    pending_fp8_dsts = set()

    for bi, (bb_s, bb_e) in enumerate(bbs):
        cache_A = cache_B = None
        pending_fp8_dsts.clear()

        for idx in range(bb_s, bb_e):
            ln = lines[idx]
            t = ln.strip()

            # Emit any scheduled D11->D12 flushes BEFORE this line
            for fg in flush_before_line.get(idx, ()):
                emit_d11_to_d12_inplace(out, fg[0], vS, vT, v_xor16, s_hi16, s_exec_save)

            if t == "plasm_kernel:":
                out.append(ln)
                # Emit prologue constants & v_xor16 BEFORE any kernel instruction modifies v0
                if has_wmma:
                    out.append(f"  s_mov_b32 s{s_hi16}, 0xFFFF0000")
                    out.append(f"  v_and_b32_e32 v{v_xor16}, 31, v0")
                    out.append(f"  v_xor_b32_e32 v{v_xor16}, 16, v{v_xor16}")
                    out.append(f"  v_lshlrev_b32_e32 v{v_xor16}, 2, v{v_xor16}")
                if has_fp8_dec or has_fp8_enc:
                    out.append(f"  s_mov_b32 s{s_fp8['7f']}, 0x7F")
                    out.append(f"  s_mov_b32 s{s_fp8['80']}, 0x80")
                    out.append(f"  s_mov_b32 s{s_fp8['960']}, 960")
                    out.append(f"  s_mov_b32 s{s_fp8['16k']}, 0x46800000")
                    out.append(f"  s_mov_b32 s{s_fp8['qnan']}, 0x7FC00000")
                if use_fp8_lut:
                    # Build exact 256-entry OCP FP8 E4M3FN -> F32 LUT in LDS[lut_off..lut_off+1023]
                    emit_fp8_to_f32_byte(out, 0, v_fp8_b0, v_fp8_t0, v_fp8_t1, v_fp8_t2, s_fp8)
                    out.append(f"  v_lshlrev_b32_e32 v{v_fp8_t0}, 2, v0")
                    out.append(f"  ds_store_b32 v{v_fp8_t0}, v{v_fp8_b0} offset:{lut_off}")
                    out.append("  s_waitcnt lgkmcnt(0)")
                    out.append("  s_barrier")
                    out.append(f"  s_mov_b32 s{s_fp8['3fc']}, 0x3FC")
                if has_fp8_enc:
                    out.append(f"  s_mov_b32 s{s_fp8['abs']}, 0x7FFFFFFF")
                    out.append(f"  s_mov_b32 s{s_fp8['inf']}, 0x7F800000")
                    out.append(f"  s_mov_b32 s{s_fp8['sub']}, 0x3C800000")
                    out.append(f"  s_mov_b32 s{s_fp8['rnd']}, 0x0007FFFF")
                    out.append(f"  s_mov_b32 s{s_fp8['n960']}, 0xFFFFFC40")
                    out.append(f"  s_mov_b32 s{s_fp8['7e']}, 0x7E")
                    out.append(f"  s_mov_b32 s{s_fp8['512']}, 0x44000000")
                cache_A = cache_B = None
                continue

            # Invalidate operand cache on labels, branches, barriers, exec changes
            if t.endswith(":") or t.startswith(("s_branch", "s_cbranch", "s_barrier", "s_endpgm")) or "exec" in t:
                cache_A = cache_B = None

            if not t.startswith("; HAND-REWRITE "):
                wset = vgpr_written_by(t)
                if cache_A is not None and any(r in wset for r in range(cache_A[0], cache_A[1] + 1)):
                    cache_A = None
                if cache_B is not None and any(r in wset for r in range(cache_B[0], cache_B[1] + 1)):
                    cache_B = None
                out.append(ln)
                continue

            body = t[len("; HAND-REWRITE ") :].strip()

            # --- Case 1: v_wmma_* ---
            if body.startswith("v_wmma_"):
                mnem, ops, mods = plasm_isa.parse_one(body)
                d_lo, d_hi = parse_vrange(ops[0])
                a_lo, a_hi = parse_vrange(ops[1])
                b_lo, b_hi = parse_vrange(ops[2])
                c_rng = parse_vrange(ops[3])
                assert d_hi - d_lo == 7
                na = a_hi - a_lo + 1
                nb = b_hi - b_lo + 1
                is_iu8 = "_iu8" in mnem
                assert na == (2 if is_iu8 else 4) and nb == na

                need_A = cache_A != (a_lo, a_hi)
                need_B = cache_B != (b_lo, b_hi)

                # Batch A + B ds_bpermute into a single s_waitcnt lgkmcnt(0) when vSB is available
                if need_A and need_B and vSB is not None:
                    for k in range(na):
                        out.append(f"  ds_bpermute_b32 v{vS + k}, v{v_xor16}, v{a_lo + k}")
                    for k in range(nb):
                        out.append(f"  ds_bpermute_b32 v{vSB + k}, v{v_xor16}, v{b_lo + k}")
                    out.append("  s_waitcnt lgkmcnt(0)")
                    for k in range(na):
                        out.append(f"  v_cndmask_b32_e64 v{vA + k}, v{a_lo + k}, v{vS + k}, s{s_hi16}")
                        out.append(f"  v_cndmask_b32_e64 v{vA + na + k}, v{vS + k}, v{a_lo + k}, s{s_hi16}")
                    for k in range(nb):
                        out.append(f"  v_cndmask_b32_e64 v{vB + k}, v{b_lo + k}, v{vSB + k}, s{s_hi16}")
                        out.append(f"  v_cndmask_b32_e64 v{vB + nb + k}, v{vSB + k}, v{b_lo + k}, s{s_hi16}")
                    cache_A = (a_lo, a_hi)
                    cache_B = (b_lo, b_hi)
                else:
                    if need_A:
                        for k in range(na):
                            out.append(f"  ds_bpermute_b32 v{vS + k}, v{v_xor16}, v{a_lo + k}")
                        out.append("  s_waitcnt lgkmcnt(0)")
                        for k in range(na):
                            out.append(f"  v_cndmask_b32_e64 v{vA + k}, v{a_lo + k}, v{vS + k}, s{s_hi16}")
                            out.append(f"  v_cndmask_b32_e64 v{vA + na + k}, v{vS + k}, v{a_lo + k}, s{s_hi16}")
                        cache_A = (a_lo, a_hi)
                    if need_B:
                        for k in range(nb):
                            out.append(f"  ds_bpermute_b32 v{vS + k}, v{v_xor16}, v{b_lo + k}")
                        out.append("  s_waitcnt lgkmcnt(0)")
                        for k in range(nb):
                            out.append(f"  v_cndmask_b32_e64 v{vB + k}, v{b_lo + k}, v{vS + k}, s{s_hi16}")
                            out.append(f"  v_cndmask_b32_e64 v{vB + nb + k}, v{vS + k}, v{b_lo + k}, s{s_hi16}")
                        cache_B = (b_lo, b_hi)

                mod_str = (" " + " ".join(mods)) if mods else ""
                can_defer = defer_wmma[idx]

                if can_defer:
                    # Native gfx1151 D11 accumulation (deferred conversion)
                    c_op = "0" if c_rng is None else f"v[{d_lo}:{d_hi}]"
                    out.append(
                        f"  {mnem} v[{d_lo}:{d_hi}], v[{vA}:{vA + 2 * na - 1}], v[{vB}:{vB + 2 * nb - 1}], {c_op}{mod_str}"
                    )
                else:
                    assert need_vT8, "fallback WMMA requires 8-VGPR vT"
                    # Fallback immediate D11 -> D12 lowering via vT[0:7]
                    out.append(
                        f"  {mnem} v[{vT}:{vT + 7}], v[{vA}:{vA + 2 * na - 1}], v[{vB}:{vB + 2 * nb - 1}], 0{mod_str}"
                    )
                    for r in range(4):
                        out.append(f"  v_cndmask_b32_e64 v{vS + r}, v{vT + 4 + r}, v{vT + r}, s{s_hi16}")
                    for r in range(4):
                        out.append(f"  ds_bpermute_b32 v{vS + r}, v{v_xor16}, v{vS + r}")
                    out.append("  s_waitcnt lgkmcnt(0)")
                    if c_rng is None:
                        for r in range(4):
                            out.append(f"  v_cndmask_b32_e64 v{d_lo + 2 * r}, v{vT + r}, v{vS + r}, s{s_hi16}")
                            out.append(f"  v_cndmask_b32_e64 v{d_lo + 2 * r + 1}, v{vS + r}, v{vT + 4 + r}, s{s_hi16}")
                    else:
                        c_lo, c_hi = c_rng
                        assert c_hi - c_lo == 7
                        add_op = "v_add_nc_u32_e32" if is_iu8 else "v_add_f32_e32"
                        for r in range(4):
                            out.append(f"  v_cndmask_b32_e64 v{vT + r}, v{vT + r}, v{vS + r}, s{s_hi16}")
                            out.append(f"  v_cndmask_b32_e64 v{vT + 4 + r}, v{vS + r}, v{vT + 4 + r}, s{s_hi16}")
                            out.append(f"  {add_op} v{d_lo + 2 * r}, v{c_lo + 2 * r}, v{vT + r}")
                            out.append(f"  {add_op} v{d_lo + 2 * r + 1}, v{c_lo + 2 * r + 1}, v{vT + 4 + r}")

                dset = set(range(d_lo, d_hi + 1))
                if cache_A is not None and any(r in dset for r in range(cache_A[0], cache_A[1] + 1)):
                    cache_A = None
                if cache_B is not None and any(r in dset for r in range(cache_B[0], cache_B[1] + 1)):
                    cache_B = None
                continue

            # --- Case 2: v_cvt_pk_f32_fp8_e32 / e64 ---
            if body.startswith("v_cvt_pk_f32_fp8"):
                mnem, ops, mods = plasm_isa.parse_one(body)
                d_lo, d_hi = parse_vrange(ops[0])
                s_lo, _ = parse_vrange(ops[1])
                assert d_hi - d_lo == 1
                is_hi = ("op_sel:[1" in " ".join(mods)) or ops[1].strip().endswith(".h")
                dset = {d_lo, d_lo + 1}
                if use_fp8_lut:
                    if s_lo in pending_fp8_dsts or (dset & pending_fp8_dsts):
                        out.append("  s_waitcnt lgkmcnt(0)")
                        pending_fp8_dsts.clear()
                    s3fc = s_fp8["3fc"]
                    if is_hi:
                        out.append(f"  v_lshrrev_b32_e32 v{v_fp8_t0}, 14, v{s_lo}")
                        out.append(f"  v_and_b32_e32 v{v_fp8_t0}, s{s3fc}, v{v_fp8_t0}")
                        out.append(f"  v_lshrrev_b32_e32 v{v_fp8_t1}, 22, v{s_lo}")
                        out.append(f"  v_and_b32_e32 v{v_fp8_t1}, s{s3fc}, v{v_fp8_t1}")
                    else:
                        out.append(f"  v_lshlrev_b32_e32 v{v_fp8_t0}, 2, v{s_lo}")
                        out.append(f"  v_and_b32_e32 v{v_fp8_t0}, s{s3fc}, v{v_fp8_t0}")
                        out.append(f"  v_lshrrev_b32_e32 v{v_fp8_t1}, 6, v{s_lo}")
                        out.append(f"  v_and_b32_e32 v{v_fp8_t1}, s{s3fc}, v{v_fp8_t1}")
                    out.append(f"  ds_load_b32 v{d_lo}, v{v_fp8_t0} offset:{lut_off}")
                    out.append(f"  ds_load_b32 v{d_lo + 1}, v{v_fp8_t1} offset:{lut_off}")
                    pending_fp8_dsts.update(dset)
                    # Batch consecutive v_cvt_pk_f32_fp8 into one s_waitcnt lgkmcnt(0)
                    can_batch = False
                    if idx + 1 < bb_e and not flush_before_line.get(idx + 1) and len(pending_fp8_dsts) < 16:
                        nxt = lines[idx + 1].strip()
                        if nxt.startswith("; HAND-REWRITE v_cvt_pk_f32_fp8"):
                            _, nops, _ = plasm_isa.parse_one(nxt[len("; HAND-REWRITE ") :].strip())
                            nd_lo, _ = parse_vrange(nops[0])
                            ns_lo, _ = parse_vrange(nops[1])
                            if ns_lo not in pending_fp8_dsts and not ({nd_lo, nd_lo + 1} & pending_fp8_dsts):
                                can_batch = True
                    if not can_batch:
                        out.append("  s_waitcnt lgkmcnt(0)")
                        pending_fp8_dsts.clear()
                else:
                    out.append(f"  v_mov_b32_e32 v{v_fp8_src}, v{s_lo}")
                    if is_hi:
                        out.append(f"  v_lshrrev_b32_e32 v{v_fp8_b0}, 16, v{v_fp8_src}")
                        emit_fp8_to_f32_byte(out, v_fp8_b0, d_lo, v_fp8_t0, v_fp8_t1, v_fp8_t2, s_fp8)
                        out.append(f"  v_lshrrev_b32_e32 v{v_fp8_b0}, 24, v{v_fp8_src}")
                        emit_fp8_to_f32_byte(out, v_fp8_b0, d_lo + 1, v_fp8_t0, v_fp8_t1, v_fp8_t2, s_fp8)
                    else:
                        emit_fp8_to_f32_byte(out, v_fp8_src, d_lo, v_fp8_t0, v_fp8_t1, v_fp8_t2, s_fp8)
                        out.append(f"  v_lshrrev_b32_e32 v{v_fp8_b0}, 8, v{v_fp8_src}")
                        emit_fp8_to_f32_byte(out, v_fp8_b0, d_lo + 1, v_fp8_t0, v_fp8_t1, v_fp8_t2, s_fp8)
                if cache_A is not None and any(r in dset for r in range(cache_A[0], cache_A[1] + 1)):
                    cache_A = None
                if cache_B is not None and any(r in dset for r in range(cache_B[0], cache_B[1] + 1)):
                    cache_B = None
                continue

            # --- Case 3: v_cvt_pk_fp8_f32 ---
            if body.startswith("v_cvt_pk_fp8_f32"):
                mnem, ops, mods = plasm_isa.parse_one(body)
                d_lo, _ = parse_vrange(ops[0])
                s0_lo, _ = parse_vrange(ops[1])
                s1_lo, _ = parse_vrange(ops[2])
                if s0_lo == s1_lo:
                    emit_f32_to_fp8_byte(out, s0_lo, v_fp8_b0, v_fp8_t0, v_fp8_t1, v_fp8_t2, v_fp8_t3, s_fp8)
                    out.append(f"  v_lshl_or_b32 v{d_lo}, v{v_fp8_b0}, 8, v{v_fp8_b0}")
                else:
                    emit_f32_to_fp8_byte(out, s0_lo, v_fp8_b0, v_fp8_t0, v_fp8_t1, v_fp8_t2, v_fp8_t3, s_fp8)
                    emit_f32_to_fp8_byte(out, s1_lo, v_fp8_src, v_fp8_t0, v_fp8_t1, v_fp8_t2, v_fp8_t3, s_fp8)
                    out.append(f"  v_lshl_or_b32 v{d_lo}, v{v_fp8_src}, 8, v{v_fp8_b0}")
                if cache_A is not None and d_lo in range(cache_A[0], cache_A[1] + 1):
                    cache_A = None
                if cache_B is not None and d_lo in range(cache_B[0], cache_B[1] + 1):
                    cache_B = None
                continue

            raise RuntimeError(f"Unhandled HAND-REWRITE: {body}")

        for fg in flush_at_bb_end.get(bi, ()):
            emit_d11_to_d12_inplace(out, fg[0], vS, vT, v_xor16, s_hi16, s_exec_save)

    rep["vgprs_desc_out"] = vcur
    rep["sgprs_max_ref"] = scur
    rep["needs_hand_rewrite"] = False
    return "\n".join(out) + "\n", rep


def translate_one(
    asm_path: Path, out_dir: Path, out_name: str, nasm_defs: list, nasm: str, llvm_dir: Path, inc_dirs=()
):
    k = out_name or asm_path.stem
    edir = asm_path.parent.parent
    sub = asm_path.parent.name
    w = out_dir / "work" / "pf_wmma" / k
    w.mkdir(parents=True, exist_ok=True)
    bin_dir = out_dir / "bin"
    bin_dir.mkdir(parents=True, exist_ok=True)

    mc = str(llvm_dir / "llvm-mc")
    objdump = str(llvm_dir / "llvm-objdump")
    mc12 = ["-triple=amdgcn-amd-amdhsa", "-mcpu=gfx1201", "-mattr=+wavefrontsize32"]
    mc11 = ["-triple=amdgcn-amd-amdhsa", "-mcpu=gfx1151", "-mattr=+wavefrontsize32"]

    # 1. Assemble gfx12 blob with NASM
    gfx12_bin = w / "k.gfx12.bin"
    def_flags = [f"-D{d}" for d in nasm_defs]
    inc_flags = []
    for inc in inc_dirs:
        inc_flags.extend(["-I", str(Path(inc).resolve())])
    run(
        [
            nasm,
            "-Wall",
            "-Werror",
            *def_flags,
            "-I",
            sub,
            *inc_flags,
            "-I",
            str(PORT / "toolchain/isa/"),
            "-f",
            "bin",
            f"{sub}/{asm_path.name}",
            "-o",
            str(gfx12_bin),
        ],
        cwd=edir,
    )

    # 2. Split descriptor + code
    desc, code = plasm_isa.split_blob(gfx12_bin.read_bytes())
    (w / "k.code").write_bytes(code)
    (w / "k.desc.json").write_text(json.dumps(desc, indent=1, sort_keys=True))

    # 3. Lift via llvm-mc + llvm-objdump --mcpu=gfx1201
    (w / "k.wrap.s").write_text(f'.text\n.p2align 8\nplasm_kernel:\n.incbin "{w / "k.code"}"\n')
    run([mc, *mc12, "-filetype=obj", str(w / "k.wrap.s"), "-o", str(w / "k.wrap.o")])
    dis12 = run([objdump, "-d", "--mcpu=gfx1201", "--mattr=+wavefrontsize32", str(w / "k.wrap.o")])
    (w / "k.gfx12.dis").write_text(dis12)

    # 4. Parse & roundtrip check using plasm_isa's exact cmp logic (skipping only v_cvt_pk_f32_fp8_e64 op_sel quirk)
    insns12 = plasm_isa.parse_dis(str(w / "k.gfx12.dis"), desc["code_bytes"])
    if "v_cvt_pk_f32_fp8_e64" not in dis12:
        (w / "k.rt.s").write_text(plasm_isa.rt_source(insns12))
        run([mc, *mc12, "-filetype=obj", str(w / "k.rt.s"), "-o", str(w / "k.rt.o")])
        rt_code = plasm_isa.elf_text(str(w / "k.rt.o"))
        (w / "k.rt.code").write_bytes(rt_code)
        rc = plasm_isa.main(["plasm_isa.py", "cmp", str(w / "k.code"), str(w / "k.rt.code"), str(w / "k.gfx12.dis")])
        assert rc == 0, f"{k}: gfx12 roundtrip failed"

    # 5. Translate non-WMMA/non-FP8 via plasm_isa.translate
    raw11, rep = plasm_isa.translate(f"mistral5_nano/{k}", insns12, desc)
    (w / "k.gfx11.raw.s").write_text(raw11)

    # 6. Lower WMMA + software FP8 -> pure gfx1151 assembly (1 KiB LDS LUT when fits <= 32 KiB)
    lut_off = None
    if "; HAND-REWRITE v_cvt_pk_f32_fp8" in raw11:
        cand_off = (desc["lds"] + 15) & ~15
        if cand_off + 1024 <= 32768:
            lut_off = cand_off
    src11, rep = lower_gfx11_src(raw11, rep, lut_off=lut_off)
    if lut_off is not None:
        desc["lds"] = lut_off + 1024
    assert "HAND-REWRITE" not in src11, f"{k}: remaining HAND-REWRITE!"
    (w / "k.gfx11.s").write_text(src11)
    (w / "report.json").write_text(json.dumps(rep, indent=1, sort_keys=True))

    # 7. Assemble & pack gfx1151 blob
    run([mc, *mc11, "-filetype=obj", str(w / "k.gfx11.s"), "-o", str(w / "k.gfx11.o")])
    code11 = plasm_isa.elf_text(str(w / "k.gfx11.o"))
    (w / "k.gfx11.code").write_bytes(code11)
    blob11 = plasm_isa.pack(desc, rep, code11)
    out_bin = bin_dir / f"{k}.bin"
    out_bin.write_bytes(blob11)

    # 8. Disassemble & verify 0 invalid instructions
    dis11 = run([objdump, "-d", "--mcpu=gfx1151", "--mattr=+wavefrontsize32", str(w / "k.gfx11.o")])
    (w / "k.gfx11.dis").write_text(dis11)
    bad = [ln for ln in dis11.splitlines() if "invalid" in ln.lower() or "<unknown>" in ln.lower()]
    if bad:
        raise RuntimeError(f"{k}: invalid gfx1151 instructions: {bad[:3]}")
    insns11 = plasm_isa.parse_dis(str(w / "k.gfx11.dis"), len(code11))
    print(
        f"OK pf_wmma {k}: code {len(code11)} B, vgprs {rep['vgprs_desc_out']}, sgprs {rep['sgprs_max_ref']}, lds {desc['lds']} B, insns {len(insns11)}"
    )


def run_self_tests():
    """Unit assertions for WMMA defer analysis (ab_overlap, masked exec zeroing, v_cvt_pk overlap)."""
    # 1. ab_overlap: dst overlaps A -> fallback WMMA must set need_vT8 and not alias vS
    src_ab = "plasm_kernel:\n  ; HAND-REWRITE v_wmma_f32_16x16x16_bf16 v[16:23], v[16:19], v[24:27], 0\n  s_endpgm"
    _, _, _, _, defer_ab, need_vt8_ab = analyze_wmma_defer(src_ab.splitlines())
    assert defer_ab == {1: False} and need_vt8_ab is True, (defer_ab, need_vt8_ab)
    out_ab, rep_ab = lower_gfx11_src(src_ab, {"vgprs_desc_out": 28, "sgprs_max_ref": 4})
    # v_xor16=28, vA=29..36, vB=37..44, vT=45..52 (8 VGPRs), vS=53..56 (must not alias vT[0..7])
    assert "v_wmma_f32_16x16x16_bf16 v[45:52]," in out_ab, out_ab
    assert "ds_bpermute_b32 v53," in out_ab, out_ab
    assert rep_ab["vgprs_desc_out"] >= 57

    # 2a. Split zero across s_and_saveexec_b32 (inline masked exec) must stay D12
    src_split = "\n".join(
        [
            "plasm_kernel:",
            *[f"  v_mov_b32_e32 v{r}, 0" for r in range(16, 20)],
            "  s_and_saveexec_b32 s10, vcc_lo",
            *[f"  v_mov_b32_e32 v{r}, 0" for r in range(20, 24)],
            "  s_mov_b32 exec_lo, s10",
            "  ; HAND-REWRITE v_wmma_f32_16x16x16_bf16 v[16:23], v[24:27], v[28:31], v[16:23]",
            "  s_endpgm",
        ]
    )
    _, _, _, _, defer_split, need_vt8_split = analyze_wmma_defer(src_split.splitlines())
    assert defer_split == {11: False} and need_vt8_split is True, (defer_split, need_vt8_split)

    # 2b. Full 8-reg zero inside masked-exec BB after s_cbranch_execz must stay D12
    src_masked_bb = "\n".join(
        [
            "plasm_kernel:",
            "  s_and_saveexec_b32 s10, vcc_lo",
            "  s_cbranch_execz .skip",
            *[f"  v_mov_b32_e32 v{r}, 0" for r in range(16, 24)],
            ".skip:",
            "  s_mov_b32 exec_lo, s10",
            "  ; HAND-REWRITE v_wmma_f32_16x16x16_bf16 v[16:23], v[24:27], v[28:31], v[16:23]",
            "  s_endpgm",
        ]
    )
    _, _, _, _, defer_mbb, need_vt8_mbb = analyze_wmma_defer(src_masked_bb.splitlines())
    assert defer_mbb == {13: False} and need_vt8_mbb is True, (defer_mbb, need_vt8_mbb)

    # 2c. Positive control: full 8-reg zero after s_mov_b32 exec_lo, s10 restores exec=-1 defers
    src_full = "\n".join(
        [
            "plasm_kernel:",
            "  s_and_saveexec_b32 s10, vcc_lo",
            "  s_mov_b32 exec_lo, s10",
            *[f"  v_mov_b32_e32 v{r}, 0" for r in range(16, 24)],
            "  ; HAND-REWRITE v_wmma_f32_16x16x16_bf16 v[16:23], v[24:27], v[28:31], v[16:23]",
            "  s_endpgm",
        ]
    )
    _, _, _, _, defer_full, need_vt8_full = analyze_wmma_defer(src_full.splitlines())
    assert defer_full == {11: True} and need_vt8_full is False, (defer_full, need_vt8_full)

    # 3. Non-WMMA HAND-REWRITE (v_cvt_pk_*) overlapping accumulator drops state to D12
    src_cvt = "\n".join(
        [
            "plasm_kernel:",
            *[f"  v_mov_b32_e32 v{r}, 0" for r in range(16, 24)],
            "  ; HAND-REWRITE v_cvt_pk_f32_fp8_e32 v[16:17], v4",
            "  ; HAND-REWRITE v_wmma_f32_16x16x16_bf16 v[16:23], v[24:27], v[28:31], v[16:23]",
            "  s_endpgm",
        ]
    )
    _, _, _, _, defer_cvt, need_vt8_cvt = analyze_wmma_defer(src_cvt.splitlines())
    assert defer_cvt == {10: False} and need_vt8_cvt is True, (defer_cvt, need_vt8_cvt)
    out_cvt, _ = lower_gfx11_src(src_cvt, {"vgprs_desc_out": 32, "sgprs_max_ref": 4})
    assert "HAND-REWRITE" not in out_cvt

    # 3b. D11 -> v_cvt_pk_fp8_f32 reading v16/v17 -> must flush D11->D12 before cvt and drop to D12
    src_cvt_d11 = (
        "plasm_kernel:\n"
        "  ; HAND-REWRITE v_wmma_f32_16x16x16_bf16 v[16:23], v[24:27], v[28:31], 0\n"
        "  ; HAND-REWRITE v_cvt_pk_fp8_f32 v4, v16, v17\n"
        "  ; HAND-REWRITE v_wmma_f32_16x16x16_bf16 v[16:23], v[24:27], v[28:31], v[16:23]\n"
        "  s_endpgm"
    )
    _, _, fbl_d11, _, defer_d11, need_vt8_d11 = analyze_wmma_defer(src_cvt_d11.splitlines())
    assert fbl_d11.get(2) == [(16, 23)], fbl_d11
    assert defer_d11 == {1: True, 3: False} and need_vt8_d11 is True, (defer_d11, need_vt8_d11)
    # 4. 1 KiB LDS FP8 LUT + run-batched LO+HI decode (1 single s_waitcnt lgkmcnt(0))
    src_lut = (
        "plasm_kernel:\n"
        "  ; HAND-REWRITE v_cvt_pk_f32_fp8_e32 v[8:9], v4\n"
        "  ; HAND-REWRITE v_cvt_pk_f32_fp8_e64 v[10:11], v4 op_sel:[1,0]\n"
        "  s_endpgm"
    )
    out_lut, _ = lower_gfx11_src(src_lut, {"vgprs_desc_out": 16, "sgprs_max_ref": 4}, lut_off=8256)
    assert "ds_store_b32 " in out_lut and "offset:8256" in out_lut, out_lut
    assert out_lut.count("ds_load_b32 ") == 4, out_lut
    assert out_lut.count("s_waitcnt lgkmcnt(0)") == 2, out_lut  # 1 prologue + 1 batched LO+HI
    print("OK translate_pf_wmma self-tests (7/7 passed)")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--self-test", action="store_true")
    ap.add_argument("out_dir", nargs="?")
    ap.add_argument("asm_path", nargs="?")
    ap.add_argument("--out-name", default="")
    ap.add_argument("--nasm-def", action="append", default=[])
    ap.add_argument("--inc-dir", action="append", default=[])
    a = ap.parse_args()
    if a.self_test:
        run_self_tests()
        return
    if not a.out_dir or not a.asm_path:
        ap.error("out_dir and asm_path are required unless --self-test is given")
    nasm = os.environ.get("NASM", "nasm")
    llvm_dir = Path(os.environ.get("LLVM", "/opt/rocm/llvm/bin"))
    translate_one(
        Path(a.asm_path).resolve(), Path(a.out_dir).resolve(), a.out_name, a.nasm_def, nasm, llvm_dir, a.inc_dir
    )


if __name__ == "__main__":
    main()
