#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""CPU verification for the five MoE gate/up EXIT_ROWS=1 kernels.

Checks:
  1. Reproducible NASM assembly of all five families (EXIT_ROWS=0 and EXIT_ROWS=1)
     against the committed host/c64_build/*.asm listings.
  2. Static disassembly diff (+56 B, +14 instructions: seven s_cmp_lt_u32 +
     s_cbranch_scc0 pairs and shifted branch offsets).
  3. gfx1250 VALU/memory hazard check (0 RAW, 0 WAR, 0 LOAD) and v_nop after
     every tensor_load_*.
  4. Wave32 CPU emulation bit-exact against each family's EXIT_ROWS=0 baseline.

CPU tests only, no GPU run yet.
"""

import argparse
import difflib
import hashlib
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import time
import zlib
from multiprocessing import get_context
from pathlib import Path

import numpy as np

SRC_DIR = Path(__file__).resolve().parent
HOST_DIR = SRC_DIR.parent
FLASH_DIR = HOST_DIR.parent
REPO_ROOT = FLASH_DIR.parents[3]
C64_BUILD = HOST_DIR / "c64_build"
KERNELS_DIR = FLASH_DIR / "kernels"
ISA_DIR = REPO_ROOT / "toolchain" / "isa"
VERIFY_DIR = REPO_ROOT / "toolchain" / "verify"

sys.path.insert(0, str(SRC_DIR))
from emu_tdm import MemSpace, decode_bin, run_wg

FAMILIES = [
    (
        "w15_s2nb2_nt",
        "gu_w15_exit.asm",
        112,
        ["-DGR_S=2", "-DGR_NB=2", "-DGR_WTH=0x10"],
        "k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb2_nt.asm",
        "k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb2_nt_exit1.asm",
    ),
    (
        "w15_s2nb3_ntrt",
        "gu_w15_exit.asm",
        112,
        ["-DGR_S=2", "-DGR_NB=3", "-DGR_WTH=0x40"],
        "k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb3_ntrt.asm",
        "k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb3_ntrt_exit1.asm",
    ),
    (
        "sh2_v5_s2nb3",
        "gu_sh2_v5_exit.asm",
        160,
        ["-DGR_S=2", "-DGR_NB=3", "-DGR_WTH=0x10", "-DGR_STH=0"],
        "k_dsv41_moe_gu_w4a8_sh2_v5_n32_s2nb3.asm",
        "k_dsv41_moe_gu_w4a8_sh2_v5_n32_s2nb3_exit1.asm",
    ),
    (
        "sh2_w15_s2nb2_nt",
        "gu_sh2_w15_exit.asm",
        160,
        ["-DGR_S=2", "-DGR_NB=2", "-DGR_WTH=0x10", "-DGR_STH=0"],
        "k_dsv41_moe_gu_w4a8_sh2_w15_s10_s2nb2_nt.asm",
        "k_dsv41_moe_gu_w4a8_sh2_w15_s10_s2nb2_nt_exit1.asm",
    ),
    (
        "gu_r32",
        "gu_r32_exit.asm",
        112,
        [],
        "k_dsv41_moe_gu_w4a8_r32.asm",
        "k_dsv41_moe_gu_w4a8_r32_exit1.asm",
    ),
]

K_CACHE: dict[str, dict] = {}
BIN_PATHS: dict[str, Path] = {}


def find_tool(env_key: str, default_name: str, fallback: str) -> str:
    val = os.environ.get(env_key)
    if val:
        return val
    found = shutil.which(default_name)
    if found:
        return found
    if Path(fallback).exists():
        return fallback
    raise FileNotFoundError(f"missing tool {default_name} (set {env_key})")


def disasm_mc(mc: str, raw: bytes) -> list[str]:
    hexs = " ".join(f"0x{x:02x}" for x in raw[256:])
    out = subprocess.check_output(
        [mc, "--disassemble", "--triple=amdgcn-amd-amdhsa", "--mcpu=gfx1250"],
        input=hexs,
        text=True,
        stderr=subprocess.PIPE,
    )
    return [ln.strip() for ln in out.splitlines() if ln.strip() and not ln.strip().startswith(".text")]


def check_tdm_vnop(lines: list[str], label: str) -> int:
    n_tdm = 0
    for idx, ln in enumerate(lines):
        if ln.startswith("tensor_load_"):
            n_tdm += 1
            nxt = lines[idx + 1] if idx + 1 < len(lines) else ""
            if nxt != "v_nop":
                raise AssertionError(f"{label}: tensor_load at insn {idx} followed by {nxt!r}, want 'v_nop'")
    return n_tdm


def get_k(name: str) -> dict:
    if name not in K_CACHE:
        k = decode_bin(BIN_PATHS[name])
        k["lax"] = False
        K_CACHE[name] = k
    return K_CACHE[name]


def pack_gu(src: np.ndarray, sc: np.ndarray) -> tuple[bytes, bytes]:
    n_out = src.shape[0]
    blk = n_out // 16
    perm = src.reshape(blk, 16, 40, 64).transpose(0, 2, 1, 3)
    dst = np.zeros((blk, 40, 1024), np.uint8)
    quad = dst.reshape(blk, 40, 64, 16)
    quad[:, :, 0:16] = perm[..., 0:16]
    quad[:, :, 32:48] = perm[..., 16:32]
    quad[:, :, 16:32] = perm[..., 32:48]
    quad[:, :, 48:64] = perm[..., 48:64]
    return dst.tobytes(), sc.reshape(blk, 16, 40, 4).transpose(0, 2, 1, 3).tobytes()


def gen_data(kind: str, seed: int, m_rows: int, n_exp: int, n_out: int, with_sh: bool = False):
    rng = np.random.default_rng(seed)
    if kind == "floor":
        x = rng.integers(0, 8, (m_rows, 5120), dtype=np.uint8)
        xs = rng.integers(60, 80, (m_rows, 160), dtype=np.uint8)
    elif kind == "big":
        x = rng.integers(0, 256, (m_rows, 5120), dtype=np.uint8)
        x[(x & 0x7F) == 0x7F] = 0x7E
        xs = rng.integers(118, 130, (m_rows, 160), dtype=np.uint8)
    else:
        x = rng.integers(0, 256, (m_rows, 5120), dtype=np.uint8)
        x = np.where((x & 0x7F) > 0x40, x & 0xBF, x).astype(np.uint8)
        xs = rng.integers(122, 127, (m_rows, 160), dtype=np.uint8)
    weights = [
        [
            pack_gu(
                rng.integers(0, 256, (n_out, 2560), dtype=np.uint8),
                rng.integers(118, 124, (n_out, 160), dtype=np.uint8),
            )
            for _ in range(n_exp)
        ]
        for _ in range(2)
    ]
    pk = [tuple(b"".join(z) for z in zip(*w, strict=True)) for w in weights]
    sh = None
    if with_sh:
        sw1 = rng.integers(0, 256, (n_out, 5120), dtype=np.uint8)
        sw1 = np.where((sw1 & 0x7F) > 0x40, sw1 & 0xBF, sw1).astype(np.uint8)
        ss1 = rng.integers(118, 124, (n_out // 32, 160), dtype=np.uint8)
        sw3 = rng.integers(0, 256, (n_out, 5120), dtype=np.uint8)
        sw3 = np.where((sw3 & 0x7F) > 0x40, sw3 & 0xBF, sw3).astype(np.uint8)
        ss3 = rng.integers(118, 124, (n_out // 32, 160), dtype=np.uint8)
        sh = (sw1.tobytes(), ss1.tobytes(), sw3.tobytes(), ss3.tobytes())
    return x.tobytes(), xs.tobytes(), pk, sh, rng


def build_tasks(ch: list[tuple[int, int]], m_rows: int, rng, slots: int, poison: bool = True) -> bytes:
    perm = rng.permutation(slots)[: len(ch)]
    tb = bytearray()
    for i, (exp, cnt) in enumerate(ch):
        buf = bytearray(208)
        struct.pack_into("<4I", buf, 0, exp, cnt, int(perm[i]), 0)
        for q in range(16):
            if q < cnt:
                struct.pack_into("<I", buf, 16 + 4 * q, int(rng.integers(m_rows)))
                struct.pack_into("<f", buf, 80 + 4 * q, float(rng.random()))
            elif poison:
                struct.pack_into("<I", buf, 16 + 4 * q, 0xFFFFFFFF)
                struct.pack_into("<f", buf, 80 + 4 * q, float("nan"))
        tb += buf
    return bytes(tb)


def run_kernel(k, wgs, data, tasks, nt, n_t, n_out, flags, slots, use_ptr, sh_m=0):
    x, xs, pk, sh = data
    mem = MemSpace()
    ptrs = [
        mem.alloc(len(b), b, False, nm)[0]
        for b, nm in (
            (x, "X"),
            (xs, "XS"),
            (pk[0][0], "W1"),
            (pk[0][1], "S1"),
            (pk[1][0], "W3"),
            (pk[1][1], "S3"),
            (tasks, "TK"),
        )
    ]
    mid_k = 640 if n_out == 576 else 2304
    mid_s = 20 if n_out == 576 else 72
    ao, bo = mem.alloc(slots * 16 * mid_k, b"\xa5" * (slots * 16 * mid_k), True, "O")
    as_, bs = mem.alloc(slots * 16 * mid_s, b"\xa5" * (slots * 16 * mid_s), True, "OS")
    an = mem.alloc(4, struct.pack("<I", nt), False, "N")[0]
    ka = struct.pack(
        "<9Q8IQ",
        *ptrs,
        ao,
        as_,
        n_t if use_ptr else nt,
        5120,
        n_out,
        mid_k,
        mid_s,
        n_out * 2560,
        n_out * 160,
        flags,
        an if use_ptr else 0,
    )
    if k["ka"] == 160:
        assert sh is not None
        sa = [
            mem.alloc(len(b), b, False, nm)[0]
            for b, nm in ((sh[0], "SW1"), (sh[1], "SS1"), (sh[2], "SW3"), (sh[3], "SS3"))
        ]
        ka += struct.pack("<4Q4I", *sa, sh_m, 0, 0, 0)
    kp = mem.alloc(len(ka), ka, False, "KA")[0]
    steps = []
    wmma = tdm = lbk = 0
    for g in wgs:
        st = run_wg(k, mem, g, kp, 6)
        steps.append(st["steps"])
        wmma += st["wmma"]
        tdm += st["tdm"]
        lbk += sum(v for q, v in st["bank64_conflicts"].items() if q.startswith("ds_load"))
    return bytes(bo), bytes(bs), steps, wmma, tdm, lbk


def make_jobs(full: bool) -> list[tuple]:
    jobs = []
    n_vals = list(range(1, 17)) if full else [1, 2, 7, 8, 9, 15, 16]
    for fam in ("w15_s2nb2_nt", "w15_s2nb3_ntrt"):
        for n in n_vals:
            jobs.append((fam, f"n{n:02d}", "norm", 576, [(0, n)], 1, None, True, 0, None))
        extras = [
            ("big_13", "big", 576, [(0, 13)], 1, None, True),
            ("floor_9", "floor", 576, [(0, 9)], 1, None, True),
            ("zero_mix", "norm", 576, [(0, 11), (1, 0), (0, 6)], 1, None, True),
            ("nt0", "norm", 576, [(0, 16)], 1, 0, True),
            ("ntm1", "norm", 576, [(0, 16)], 1, 0xFFFFFFFF, True),
        ]
        if full:
            extras.extend(
                [
                    ("two_tasks", "norm", 576, [(0, 16), (1, 5)], 1, None, True),
                    ("ep_2304", "norm", 2304, [(0, 12)], 0, None, True),
                ]
            )
        for nm, kd, n_out, ch, fl, nto, ptr in extras:
            jobs.append((fam, nm, kd, n_out, ch, fl, nto, ptr, 0, None))

    sh_ms = (1, 5, 7, 8, 9, 16, 17, 23) if full else (1, 7, 9, 16, 17)
    for fam in ("sh2_v5_s2nb3", "sh2_w15_s2nb2_nt"):
        for n in n_vals:
            jobs.append((fam, f"rt_n{n:02d}", "norm", 576, [(0, n)], 1, None, True, 0, None))
        for sh_m in sh_ms:
            jobs.append((fam, f"sh_m{sh_m:02d}", "norm", 576, [(0, 3)], 1, None, True, sh_m, "sh_sample"))

    for n in n_vals:
        jobs.append(("gu_r32", f"t1_n{n:02d}", "norm", 576, [(0, n)], 1, None, True, 0, None))
    for n2 in n_vals:
        jobs.append(("gu_r32", f"t2_16_{n2:02d}", "norm", 576, [(0, 16), (0, n2)], 1, None, True, 0, None))
    r32_extras = [
        ("uneven", "norm", [(0, 11), (0, 16), (0, 0), (0, 2)], 1, None),
        ("big_13_5", "big", [(0, 13), (0, 5)], 1, None),
        ("nt0", "norm", [(0, 16)], 1, 0),
        ("ntm1", "norm", [(0, 16)], 1, 0xFFFFFFFF),
    ]
    if full:
        r32_extras.extend(
            [
                ("mixed", "norm", [(0, 16), (0, 3), (1, 7), (2, 16), (2, 1)], 1, None),
                ("floor_9", "floor", [(0, 9)], 1, None),
            ]
        )
    for nm, kd, ch, fl, nto in r32_extras:
        jobs.append(("gu_r32", nm, kd, 576, ch, fl, nto, True, 0, None))
    return jobs


def run_one(job: tuple) -> tuple[bool, dict]:
    fam, name, kind, n_out, ch, flags, nto, ptr, sh_m, wg_mode = job
    t0 = time.time()
    try:
        k0 = get_k(f"{fam}_base")
        k1 = get_k(f"{fam}_exit1")
        is_sh = k0["ka"] == 160
        n_exp = max(e for e, _ in ch) + 1
        m_rows = max(32, sh_m)
        seed = zlib.crc32(f"{fam}:{name}".encode())
        x, xs, pk, sh, rng = gen_data(kind, seed, m_rows, n_exp, n_out, with_sh=is_sh)
        n_t = len(ch)
        sh_chunks = (sh_m + 15) // 16 if (is_sh and sh_m > 0) else 0
        slots = n_t + sh_chunks + 1
        tasks = build_tasks(ch, m_rows, rng, n_t, poison=True)
        nt = n_t if nto is None else nto
        data = (x, xs, pk, sh)
        wgs_per_task = 3 if n_out == 576 else 12
        sh_wgs = sh_chunks * 18
        if wg_mode == "sh_sample":
            last_c = sh_chunks - 1
            wgs = [last_c * 18 + 0, last_c * 18 + 17] + [sh_wgs + i for i in range(wgs_per_task * n_t + 1)]
        else:
            wgs = list(range(sh_wgs + wgs_per_task * n_t + 1))
        o0, s0, st0, w0, t0c, b0 = run_kernel(k0, wgs, data, tasks, nt, n_t, n_out, flags, slots, ptr, sh_m=sh_m)
        o1, s1, st1, w1, t1c, b1 = run_kernel(k1, wgs, data, tasks, nt, n_t, n_out, flags, slots, ptr, sh_m=sh_m)
        bad_o = sum(a != b for a, b in zip(o0, o1, strict=True))
        bad_s = sum(a != b for a, b in zip(s0, s1, strict=True))
        ok = bad_o == 0 and bad_s == 0 and w0 == w1 and t0c == t1c and b1 == 0
        rec = {
            "fam": fam,
            "name": name,
            "ok": ok,
            "bad": [bad_o, bad_s],
            "ref_steps": st0,
            "arm_steps": st1,
            "wmma": [w0, w1],
            "tdm": [t0c, t1c],
            "lbk": [b0, b1],
            "sec": round(time.time() - t0, 2),
        }
        return ok, rec
    except (AssertionError, KeyError, RuntimeError, ValueError, OSError) as exc:
        return False, {"fam": fam, "name": name, "ok": False, "err": f"{type(exc).__name__}: {str(exc)[:400]}"}


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--full", action="store_true", help="Run all 131 Wave32 emulator cases")
    ap.add_argument("--skip-emu", action="store_true", help="Only run assembly, disasm diff, and hazard gates")
    ap.add_argument("--jobs", type=int, default=min(12, os.cpu_count() or 1), help="Emulator worker processes")
    args = ap.parse_args()

    nasm = find_tool("NASM", "nasm", "nasm")
    llvm_bin = Path(os.environ.get("LLVM_BIN", "/opt/rocm/llvm/bin"))
    llvm_mc = str(llvm_bin / "llvm-mc")
    llvm_objdump = str(llvm_bin / "llvm-objdump")

    with tempfile.TemporaryDirectory() as td:
        tdp = Path(td)
        exit_bins: list[str] = []
        for fam, src, want_karg, defs, base_asm, exit_asm in FAMILIES:
            for tag, exit_flag, ref_asm in [("base", "0", base_asm), ("exit1", "1", exit_asm)]:
                out_src = tdp / f"{fam}_{tag}.bin"
                out_ref = tdp / f"{fam}_{tag}.ref.bin"
                cmd = [
                    nasm,
                    "-f",
                    "bin",
                    "-I",
                    f"{KERNELS_DIR}/",
                    "-I",
                    f"{ISA_DIR}/",
                    "-I",
                    f"{SRC_DIR}/",
                    *defs,
                    f"-DEXIT_ROWS={exit_flag}",
                    str(SRC_DIR / src),
                    "-o",
                    str(out_src),
                ]
                subprocess.check_call(cmd)
                subprocess.check_call([nasm, "-f", "bin", str(C64_BUILD / ref_asm), "-o", str(out_ref)])
                raw_src = out_src.read_bytes()
                raw_ref = out_ref.read_bytes()
                if raw_src != raw_ref:
                    raise AssertionError(f"{fam}_{tag}: source assembly differs from c64_build/{ref_asm}")
                lds, priv, karg = struct.unpack_from("<III", raw_src, 0)
                (entry,) = struct.unpack_from("<q", raw_src, 16)
                kprops = struct.unpack_from("<H", raw_src, 56)[0]
                if not (priv == 0 and entry == 256 and kprops == 0x0408 and karg == want_karg):
                    raise AssertionError(f"{fam}_{tag}: bad descriptor {(priv, entry, kprops, karg)}")
                BIN_PATHS[f"{fam}_{tag}"] = out_src
                if tag == "exit1":
                    exit_bins.append(str(out_src))
                print(
                    f"[asm] {fam + '_' + tag:24s} {len(raw_src):5d} B  lds={lds:6d}  karg={karg:3d}  "
                    f"sha={hashlib.sha256(raw_src).hexdigest()[:12]}  == c64_build/{ref_asm}"
                )

            b0 = BIN_PATHS[f"{fam}_base"].read_bytes()
            b1 = BIN_PATHS[f"{fam}_exit1"].read_bytes()
            assert len(b1) - len(b0) == 56, (fam, len(b0), len(b1))
            d0 = disasm_mc(llvm_mc, b0)
            d1 = disasm_mc(llvm_mc, b1)
            assert len(d1) - len(d0) == 14, (fam, len(d0), len(d1))
            n_tdm = check_tdm_vnop(d1, f"{fam}_exit1")
            added = []
            removed = []
            for ln in difflib.unified_diff(d0, d1, n=0):
                if ln.startswith(("+++", "---", "@@")):
                    continue
                if ln.startswith("+"):
                    added.append(ln[1:])
                elif ln.startswith("-"):
                    removed.append(ln[1:])
            for r in removed:
                assert r.startswith(("s_cbranch_", "s_branch ")), (fam, "unexpected removed:", r)
            cmps = [a for a in added if a.startswith("s_cmp_lt_u32 ")]
            assert cmps == [f"s_cmp_lt_u32 {i}, s59" for i in range(1, 8)], (fam, cmps)
            other = [a for a in added if not a.startswith(("s_cmp_lt_u32 ", "s_cbranch_", "s_branch "))]
            assert not other, (fam, "unexpected added:", other)
            print(f"[disasm] {fam:20s} +56 B, +14 insns, {n_tdm:2d} tensor_load v_nop OK")

        subprocess.check_call(
            [sys.executable, "-B", str(VERIFY_DIR / "g1250_alu_hazards.py"), "--objdump", llvm_objdump, "--summary"]
            + exit_bins
        )

        if args.skip_emu:
            print("GU_EXIT_ALL_STATIC_OK")
            return 0

        jobs = make_jobs(args.full)
        n_ok = 0
        t_start = time.time()
        with get_context("fork").Pool(min(args.jobs, len(jobs))) as pool:
            for ok, rec in pool.imap(run_one, jobs):
                n_ok += int(ok)
                if ok:
                    rsum = sum(rec["ref_steps"][:-1])
                    asum = sum(rec["arm_steps"][:-1])
                    inact = rec["arm_steps"][-1]
                    print(
                        f"PASS {rec['fam']:18s} {rec['name']:10s} ref={rsum:6d} arm={asum:6d} "
                        f"({asum - rsum:+6d}) inact={inact:3d} wmma={rec['wmma'][1]:5d} "
                        f"tdm={rec['tdm'][1]:5d} lbk={rec['lbk'][1]} {rec['sec']:.1f}s",
                        flush=True,
                    )
                else:
                    print(f"FAIL {rec['fam']:18s} {rec['name']:10s} {rec}", flush=True)
        print(f"GU_EXIT_ALL_CPU {n_ok}/{len(jobs)} in {time.time() - t_start:.1f}s", flush=True)
        return 0 if n_ok == len(jobs) else 1


if __name__ == "__main__":
    sys.exit(main())
