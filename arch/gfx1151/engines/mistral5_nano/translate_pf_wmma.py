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
    # Hide 3 cycles of ds_bpermute latency by saving d[1..3] before waiting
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


def analyze_wmma_defer(lines):
    """CFG-exact deferred D11->D12 layout analysis for WMMA accumulator groups.

    Returns (groups, bb_of_line, in_state, flush_before_line, flush_at_bb_end, need_vT8):
      - groups: sorted list of disjoint (d_lo, d_hi) 8-VGPR WMMA dst tuples
      - in_state[bb][g]: 'D12' | 'ZERO' | 'D11'
      - flush_before_line[idx]: list of groups g to convert D11->D12 right before lines[idx]
      - flush_at_bb_end[bb]: list of groups g to convert D11->D12 right before bb's terminator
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
        return [], {}, {}, {}, {}, False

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
        # Find last real instruction in bb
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

    zero_mov_re = re.compile(r"^v_mov_b32(?:_e32|_e64)?\s+v(\d+)\s*,\s*0\s*(?:;.*)?$")

    # Per-group monotonic CFG dataflow (BOT < ZERO < D11 < D12)
    # force_flush_term[(bi, g)] forces g to flush before terminator of bb bi to resolve split edges
    force_flush_term = set()

    def run_group(g):
        d_lo, d_hi = g
        gset = set(range(d_lo, d_hi + 1))

        def sim_bb(bi, st_in):
            st = st_in
            zmask = 0
            flushes = []
            s, e = bbs[bi]
            t_i = term_idx[bi]
            for idx in range(s, e):
                if idx == t_i and (bi, g) in force_flush_term:
                    if st == "D11":
                        flushes.append(idx)
                        st = "D12"
                    zmask = 0
                t = lines[idx].strip()
                if not t or t.startswith(".") or t.endswith(":"):
                    continue
                if t.startswith("s_endpgm"):
                    st = "D12"
                    zmask = 0
                    continue
                if t.startswith("; HAND-REWRITE "):
                    if idx in parsed_wmma:
                        _, d_rng, a_rng, b_rng, c_rng, _ = parsed_wmma[idx]
                        ab_overlap = (a_rng is not None and not (a_rng[1] < d_lo or d_hi < a_rng[0])) or (
                            b_rng is not None and not (b_rng[1] < d_lo or d_hi < b_rng[0])
                        )
                        if d_rng == g and not ab_overlap and (c_rng is None or c_rng == g):
                            if c_rng is None or st in ("ZERO", "D11"):
                                st = "D11"
                                zmask = 0
                            else:
                                st = "D12"
                                zmask = 0
                        else:
                            # Uses g as A/B/other-C or overlaps g
                            c_overlap = c_rng is not None and not (c_rng[1] < d_lo or d_hi < c_rng[0])
                            d_overlap = d_rng is not None and not (d_rng[1] < d_lo or d_hi < d_rng[0])
                            if ab_overlap or c_overlap or d_overlap:
                                if st == "D11":
                                    flushes.append(idx)
                                st = "D12"
                                zmask = 0
                    else:
                        # Non-WMMA HAND-REWRITE (FP8 cvt): check VGPR overlap conservatively
                        if vgprs_referenced_by(t[len("; HAND-REWRITE ") :]) & gset:
                            if st == "D11":
                                flushes.append(idx)
                            st = "D12"
                            zmask = 0
                    continue
                if t.startswith(";"):
                    continue
                # Non-WMMA exec changes do NOT touch D; only prevent partial-exec zero-init
                if "exec" in t.split(";", 1)[0]:
                    zmask = 0
                    continue
                m_z = zero_mov_re.match(t)
                if m_z:
                    vr = int(m_z.group(1))
                    if d_lo <= vr <= d_hi:
                        if st == "D11":
                            # Only safe to skip flush if all 8 regs are zeroed before any read;
                            # conservatively flush first so partial zeroing can never corrupt D11.
                            flushes.append(idx)
                            st = "D12"
                        zmask |= 1 << (vr - d_lo)
                        if zmask == 0xFF:
                            st = "ZERO"
                        continue
                if vgprs_referenced_by(t) & gset:
                    if st == "D11":
                        flushes.append(idx)
                    st = "D12"
                    zmask = 0
            return st, flushes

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
                    ost, _ = sim_bb(bi, in_st[bi])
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

            # Check edge compatibility: if out_st[p] == D11 and in_st[s] == D12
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
                    # Split edge (e.g., conditional branch): force flush before terminator & re-solve
                    force_flush_term.add((bi, g))
                    split_fixed = True
            if not split_fixed:
                flushes_by_line = {}
                for bi in range(len(bbs)):
                    if in_st[bi] == "BOT":
                        continue
                    _, fl = sim_bb(bi, in_st[bi])
                    for idx in fl:
                        flushes_by_line.setdefault(idx, []).append(g)
                return in_st, flushes_by_line, bb_end_flush

    in_state = {bi: {} for bi in range(len(bbs))}
    flush_before_line = {}
    flush_at_bb_end = {}
    for g in groups:
        ist, fbl, fbe = run_group(g)
        for bi, st in enumerate(ist):
            in_state[bi][g] = st
        for idx, gl in fbl.items():
            flush_before_line.setdefault(idx, []).extend(gl)
        for bi in fbe:
            # Flush right before terminator if present, else at end of bb
            t_i = term_idx[bi]
            if t_i is not None:
                flush_before_line.setdefault(t_i, []).append(g)
            else:
                flush_at_bb_end.setdefault(bi, []).append(g)

    # Check if any WMMA still executes in fallback D12 mode
    need_vT8 = False
    bb_of_line = {}
    for bi, (s, e) in enumerate(bbs):
        for idx in range(s, e):
            bb_of_line[idx] = bi
        st_cur = dict(in_state[bi])
        zmask = {g: 0 for g in groups}
        for idx in range(s, e):
            for fg in flush_before_line.get(idx, ()):
                st_cur[fg] = "D12"
                zmask[fg] = 0
            t = lines[idx].strip()
            if idx in parsed_wmma:
                _, d_rng, a_rng, b_rng, c_rng, _ = parsed_wmma[idx]
                if d_rng in st_cur and (c_rng is None or c_rng == d_rng):
                    if c_rng is None or st_cur[d_rng] in ("ZERO", "D11"):
                        st_cur[d_rng] = "D11"
                        zmask[d_rng] = 0
                    else:
                        need_vT8 = True
                else:
                    need_vT8 = True
            else:
                m_z = zero_mov_re.match(t)
                if m_z:
                    vr = int(m_z.group(1))
                    for g in groups:
                        if g[0] <= vr <= g[1]:
                            zmask[g] |= 1 << (vr - g[0])
                            if zmask[g] == 0xFF:
                                st_cur[g] = "ZERO"
                elif t and not t.startswith((";", ".")) and not t.endswith(":"):
                    refs = vgprs_referenced_by(t)
                    for g in groups:
                        if refs & set(range(g[0], g[1] + 1)):
                            st_cur[g] = "D12"
                            zmask[g] = 0

    return groups, bbs, in_state, flush_before_line, flush_at_bb_end, need_vT8


def lower_gfx11_src(src11: str, rep: dict):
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

    # Run CFG deferred D11->D12 analysis before VGPR allocation (saves 5 VGPRs if all WMMAs defer)
    if has_wmma:
        wmma_groups, bbs, bb_in_state, flush_before_line, flush_at_bb_end, need_vT8 = analyze_wmma_defer(lines)
    else:
        wmma_groups, bbs, bb_in_state, flush_before_line, flush_at_bb_end, need_vT8 = (
            [],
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

    s_fp8 = {}
    if has_fp8_dec or has_fp8_enc:
        v_fp8_src = alloc_v(1)
        v_fp8_b0 = alloc_v(1)
        v_fp8_t0 = alloc_v(1)
        v_fp8_t1 = alloc_v(1)
        v_fp8_t2 = alloc_v(1)
        v_fp8_t3 = alloc_v(1)
        s_fp8["vcc"] = alloc_s(1)
        for k in ("7f", "80", "960", "16k", "qnan"):
            s_fp8[k] = alloc_s(1)
        if has_fp8_enc:
            for k in ("abs", "inf", "sub", "rnd", "n960", "7e", "512"):
                s_fp8[k] = alloc_s(1)

    assert vcur <= 256, f"VGPR overflow: {vcur} > 256"
    assert scur <= 106, f"SGPR overflow: {scur} > 106"

    out = []
    # Intra-block operand cache for A and B replications
    cache_A = None
    cache_B = None
    zero_mov_re = re.compile(r"^v_mov_b32(?:_e32|_e64)?\s+v(\d+)\s*,\s*0\s*(?:;.*)?$")

    for bi, (bb_s, bb_e) in enumerate(bbs):
        st_cur = dict(bb_in_state.get(bi, {}))
        zmask = {g: 0 for g in wmma_groups}
        cache_A = cache_B = None

        for idx in range(bb_s, bb_e):
            ln = lines[idx]
            t = ln.strip()

            # Emit any scheduled D11->D12 flushes BEFORE this line
            for fg in flush_before_line.get(idx, ()):
                emit_d11_to_d12_inplace(out, fg[0], vS, vT, v_xor16, s_hi16, s_exec_save)
                st_cur[fg] = "D12"
                zmask[fg] = 0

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
                if wmma_groups:
                    m_z = zero_mov_re.match(t)
                    if m_z:
                        vr = int(m_z.group(1))
                        for g in wmma_groups:
                            if g[0] <= vr <= g[1]:
                                zmask[g] |= 1 << (vr - g[0])
                                if zmask[g] == 0xFF:
                                    st_cur[g] = "ZERO"
                    elif t and not t.startswith((";", ".")) and not t.endswith(":"):
                        refs = vgprs_referenced_by(t)
                        for g in wmma_groups:
                            if refs & set(range(g[0], g[1] + 1)):
                                st_cur[g] = "D12"
                                zmask[g] = 0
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
                d_key = (d_lo, d_hi)
                ab_overlap = not (a_hi < d_lo or d_hi < a_lo) or not (b_hi < d_lo or d_hi < b_lo)
                can_defer = (
                    d_key in st_cur
                    and not ab_overlap
                    and (c_rng is None or (c_rng == d_key and st_cur[d_key] in ("ZERO", "D11")))
                )

                if can_defer:
                    # Native gfx1151 D11 accumulation (1 instruction, 0 bpermute, 0 waitcnt!)
                    c_op = "0" if c_rng is None else f"v[{d_lo}:{d_hi}]"
                    out.append(
                        f"  {mnem} v[{d_lo}:{d_hi}], v[{vA}:{vA + 2 * na - 1}], v[{vB}:{vB + 2 * nb - 1}], {c_op}{mod_str}"
                    )
                    st_cur[d_key] = "D11"
                    zmask[d_key] = 0
                else:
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
                    if d_key in st_cur:
                        st_cur[d_key] = "D12"
                        zmask[d_key] = 0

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
                dset = {d_lo, d_lo + 1}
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


def translate_one(asm_path: Path, out_dir: Path, out_name: str, nasm_defs: list, nasm: str, llvm_dir: Path):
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
    run(
        [
            nasm,
            "-Wall",
            "-Werror",
            *def_flags,
            "-I",
            sub,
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

    # 6. Lower WMMA + software FP8 -> pure gfx1151 assembly
    src11, rep = lower_gfx11_src(raw11, rep)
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


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out_dir")
    ap.add_argument("asm_path")
    ap.add_argument("--out-name", default="")
    ap.add_argument("--nasm-def", action="append", default=[])
    a = ap.parse_args()
    nasm = os.environ.get("NASM", "nasm")
    llvm_dir = Path(os.environ.get("LLVM", "/opt/rocm/llvm/bin"))
    translate_one(Path(a.asm_path).resolve(), Path(a.out_dir), a.out_name, a.nasm_def, nasm, llvm_dir)


if __name__ == "__main__":
    main()
