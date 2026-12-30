#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""CPU verification for the router_r6 store variants (winners and noscore).

Checks:
  1. Compiles router_r6.cpp on CPU (-DRT_CPU) for r6, winners (-DONLY_WINNERS),
     and noscore (-DOMIT_SCORES) and compares all 37 cases bit-for-bit.
  2. Verifies noscore leaves the raw score buffer untouched on the fast path
     (97 <= M <= 384, E == 384, k == 6).
  3. Assembles the committed host/c64_build/k_dsv41_router_v6_r6_16x48_*.asm
     listings, checks descriptors, verifies v_nop after every tensor_load_*,
     and checks gfx1250 VALU/memory hazards (0 RAW, 0 WAR, 0 LOAD).

CPU tests only, no GPU run yet.
"""

import ctypes
import hashlib
import os
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np

D = 5120
P = ctypes.c_void_p

SRC_DIR = Path(__file__).resolve().parent
HOST_DIR = SRC_DIR.parent
FLASH_DIR = HOST_DIR.parent
REPO_ROOT = FLASH_DIR.parents[3]
HC_SRC = FLASH_DIR / "hc" / "hc_src"
C64_BUILD = HOST_DIR / "c64_build"
VERIFY_DIR = REPO_ROOT / "toolchain" / "verify"


class RouterArgs(ctypes.Structure):
    _fields_ = (
        [(n, P) for n in ["xn", "w", "bias", "part", "counter", "ids", "wt", "tasks", "nt"]]
        + [(n, ctypes.c_int) for n in ["M", "E", "k", "mt"]]
        + [("gt", ctypes.c_float), ("rs", ctypes.c_float)]
    )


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


def load_lib(path: Path):
    lib = ctypes.CDLL(str(path))
    lib.dsv41_router_v3_cpu.argtypes = [ctypes.POINTER(RouterArgs), ctypes.c_int]
    return lib


def to_bf16(x: np.ndarray) -> np.ndarray:
    u = np.ascontiguousarray(x, np.float32).view(np.uint32)
    return ((u + np.uint32(0x7FFF) + ((u >> np.uint32(16)) & np.uint32(1))) >> np.uint32(16)).astype(np.uint16)


def run_cpu(lib, x, w, bias, k, mt, seed, gt=1.0, rs=1.5):
    m_rows, n_exp = x.shape[0], w.shape[0]
    part = np.full(8 * m_rows * n_exp + 65536, 7e7, np.float32)
    ctr = np.zeros(96, np.uint32)
    ids = np.full((m_rows, k), -7, np.int32)
    wt = np.zeros((m_rows, k), np.float32)
    tasks = np.full((mt + 2) * 52, 0xCDCDCDCD, np.uint32)
    nt = np.zeros(1, np.uint32)
    args = RouterArgs(
        *[z.ctypes.data for z in (x, w, bias, part, ctr, ids, wt, tasks, nt)], m_rows, n_exp, k, mt, gt, rs
    )
    lib.dsv41_router_v3_cpu(ctypes.byref(args), seed)
    assert (part[8 * m_rows * n_exp :] == np.float32(7e7)).all(), f"write past scratch buffer, M={m_rows}"
    return part[: m_rows * n_exp].copy(), ids, wt, tasks, int(nt[0]), ctr.copy()


def verify_asm_listings(tdp: Path) -> None:
    nasm = find_tool("NASM", "nasm", "nasm")
    llvm_bin = Path(os.environ.get("LLVM_BIN", "/opt/rocm/llvm/bin"))
    llvm_objdump = str(llvm_bin / "llvm-objdump")
    sys.path.insert(0, str(VERIFY_DIR))
    from amdgpu import INSN_RE, wrap_amdgpu_elf

    bins: list[str] = []
    for name in (
        "k_dsv41_router_v6_r6_16x48.asm",
        "k_dsv41_router_v6_r6_16x48_winners.asm",
        "k_dsv41_router_v6_r6_16x48_noscore.asm",
    ):
        asm_p = C64_BUILD / name
        bin_p = tdp / (asm_p.stem + ".bin")
        subprocess.check_call([nasm, "-f", "bin", str(asm_p), "-o", str(bin_p)])
        raw = bin_p.read_bytes()
        lds, priv, karg = struct.unpack_from("<III", raw, 0)
        (entry,) = struct.unpack_from("<q", raw, 16)
        assert priv == 0 and entry == 256 and lds == 308240 and karg == 96, (name, lds, priv, karg, entry)
        elf_p = tdp / (asm_p.stem + ".o")
        elf_p.write_bytes(wrap_amdgpu_elf(raw[256:], "gfx1250"))
        dis = subprocess.check_output(
            [llvm_objdump, "-d", "--mcpu=gfx1250", "--disassemble-zeroes", str(elf_p)],
            text=True,
            stderr=subprocess.PIPE,
        )
        insns = [m.group("text").strip() for ln in dis.splitlines() if (m := INSN_RE.match(ln))]
        n_tdm = 0
        for idx, txt in enumerate(insns):
            if txt.startswith("tensor_load_"):
                n_tdm += 1
                nxt = insns[idx + 1] if idx + 1 < len(insns) else ""
                assert nxt == "v_nop", f"{name}: tensor_load at {idx} followed by {nxt!r}"
        print(
            f"[asm] {name:44s} {len(raw):5d} B  lds={lds}  karg={karg}  "
            f"sha={hashlib.sha256(raw).hexdigest()[:12]}  {n_tdm} tensor_load v_nop OK"
        )
        bins.append(str(bin_p))

    subprocess.check_call(
        [sys.executable, "-B", str(VERIFY_DIR / "g1250_alu_hazards.py"), "--objdump", llvm_objdump, "--summary"] + bins
    )


def main() -> int:
    cxx = os.environ.get("CXX", "g++")
    base_defs = [
        "-DRT_TILE_M=16",
        "-DRT_KT=128",
        "-DRT_DEPTH=2",
        "-DRT_W_TH=1",
        "-DRT_COOP_P7=1",
        "-DRT_UNROLL_K=1",
        "-DRT_NOWAIT=1",
        "-DRT_SEPLDS=1",
        "-DRT_TILE_E=48",
        "-DRT_LOCALK=1",
    ]
    variants = [
        ("r6", []),
        ("winners", ["-DONLY_WINNERS"]),
        ("noscore", ["-DOMIT_SCORES"]),
    ]

    with tempfile.TemporaryDirectory() as td:
        tdp = Path(td)
        verify_asm_listings(tdp)

        libs = {}
        for nm, extra in variants:
            so_p = tdp / f"{nm}.so"
            subprocess.check_call(
                [
                    cxx,
                    "-std=c++17",
                    "-O2",
                    "-ffp-contract=off",
                    "-fPIC",
                    "-shared",
                    "-I",
                    str(HC_SRC),
                    "-I",
                    str(SRC_DIR),
                    "-DRT_CPU",
                    *base_defs,
                    *extra,
                    str(SRC_DIR / "router_r6.cpp"),
                    "-o",
                    str(so_p),
                ]
            )
            libs[nm] = load_lib(so_p)

        ref = libs["r6"]
        loaded = [(nm, libs[nm]) for nm in ("winners", "noscore")]
        cases = [
            ("M160_uni", 160, 384, 6, "uni", 0, 1.0),
            ("M160_skew", 160, 384, 6, "skew", 0, 1.0),
            ("M160_hot", 160, 384, 6, "hot", 0, 1.0),
            ("M160_ties", 160, 384, 6, "zero", 0, 1.0),
            ("M160_draft", 160, 128, 3, "uni", 0, 1.0),
            ("M192_uni", 192, 384, 6, "uni", 0, 1.0),
            ("M192_skew", 192, 384, 6, "skew", 0, 1.0),
            ("M192_hot", 192, 384, 6, "hot", 0, 1.0),
            ("M192_ties", 192, 384, 6, "zero", 0, 1.0),
            ("M192_gt07", 192, 384, 6, "uni", 0, 0.7),
            ("M192_draft", 192, 128, 3, "uni", 0, 1.0),
            ("M1_edge", 1, 384, 6, "uni", 0, 1.0),
            ("M16_edge", 16, 384, 6, "uni", 0, 1.0),
            ("M17_edge", 17, 384, 6, "uni", 0, 1.0),
            ("M32_edge", 32, 384, 6, "uni", 0, 1.0),
            ("M33_edge", 33, 384, 6, "uni", 0, 1.0),
            ("M97_edge", 97, 384, 6, "skew", 0, 1.0),
            ("M256_edge", 256, 384, 6, "uni", 0, 1.0),
            ("M257_edge", 257, 384, 6, "hot", 0, 1.0),
            ("M320_uni", 320, 384, 6, "uni", 0, 1.0),
            ("M384_uni", 384, 384, 6, "uni", 0, 1.0),
            ("M384_ties", 384, 384, 6, "zero", 0, 1.0),
            ("M384_skew", 384, 384, 6, "skew", 0, 1.0),
            ("M97_tq", 97, 384, 6, "tq", 0, 1.0),
            ("M98_uni", 98, 384, 6, "uni", 0, 1.0),
            ("M111_skew", 111, 384, 6, "skew", 0, 1.0),
            ("M193_gt07", 193, 384, 6, "uni", 0, 0.7),
            ("M511_tq2", 511, 384, 6, "tq2", 0, 1.0),
            ("M192_tq", 192, 384, 6, "tq", 0, 1.0),
            ("M384_tq", 384, 384, 6, "tq", 0, 1.0),
            ("M192_tq2", 192, 384, 6, "tq2", 0, 1.0),
            ("M384_tq2", 384, 384, 6, "tq2", 0, 1.0),
            ("M385_edge", 385, 384, 6, "uni", 0, 1.0),
            ("M512_edge", 512, 384, 6, "uni", 0, 1.0),
            ("M200_gen", 200, 96, 4, "uni", 0, 1.0),
            ("M192_ovf", 192, 384, 6, "uni", 1, 1.0),
            ("M1024_big", 1024, 384, 6, "skew", 0, 1.0),
        ]

        rng = np.random.default_rng(1223)
        ok = True
        for tag, m_rows, n_exp, k, mode, mtcut, gt in cases:
            if mode == "zero":
                x = np.zeros((m_rows, D), np.uint16)
                w = np.zeros((n_exp, D), np.uint16)
                bias = np.zeros(n_exp, np.float32)
            elif mode in ("tq", "tq2"):
                x = np.zeros((m_rows, D), np.uint16)
                w = np.zeros((n_exp, D), np.uint16)
                z = np.float32(-np.sqrt(np.log1p(np.float32(1))))
                vals = [-1.5, -1.25, z, -0.5] if mode == "tq" else [-3, -2, z] + [-2.5] * 40
                bias = rng.choice(np.array(vals, np.float32), n_exp)
            else:
                x = to_bf16(rng.standard_normal((m_rows, D)) * 0.5)
                w = to_bf16(rng.standard_normal((n_exp, D)) * 0.02)
                if mode == "skew":
                    e_idx = np.arange(n_exp, dtype=np.float32)
                    bias = (-1.1 * np.log(((e_idx * 131) % n_exp) + 1.0)).astype(np.float32)
                elif mode == "hot":
                    bias = np.zeros(n_exp, np.float32)
                    bias[:8] = 3.0
                else:
                    bias = (rng.standard_normal(n_exp) * 0.05).astype(np.float32)

            uniq = min(n_exp, m_rows * k)
            mt = 40 if mtcut else uniq + (m_rows * k - uniq) // 16
            r_sc, r_id, r_wt, r_tk, r_nt, r_ctr = run_cpu(ref, x, w, bias, k, mt, seed=1, gt=gt)
            assert not r_ctr.any()

            verdicts = []
            for nm, lib in loaded:
                seeds = [3, 7] if m_rows in (160, 192) else [3]
                cand_ok = True
                for sd in seeds:
                    sc, ids, wt, tk, nt, ctr = run_cpu(lib, x, w, bias, k, mt, seed=sd, gt=gt)
                    if nm == "noscore" and 97 <= m_rows <= 384 and n_exp == 384 and k == 6:
                        assert (sc == np.float32(7e7)).all(), (tag, nm)
                        sc = r_sc
                    eq = (
                        (not ctr.any())
                        and np.array_equal(sc.view(np.uint32), r_sc.view(np.uint32))
                        and np.array_equal(ids, r_id)
                        and np.array_equal(wt.view(np.uint32), r_wt.view(np.uint32))
                        and nt == r_nt
                        and np.array_equal(tk, r_tk)
                    )
                    if not eq:
                        print(f"FAIL {tag} {nm} seed={sd}", flush=True)
                        cand_ok = False
                ok &= cand_ok
                verdicts.append(f"{nm}={'EQ' if cand_ok else 'FAIL'}")
            print(f"{tag:12s} M={m_rows:4d} E={n_exp:3d} k={k} nt={r_nt:4d} | {' '.join(verdicts)}", flush=True)

        print("ROUTER_EXIT_CPU_OK" if ok else "ROUTER_EXIT_CPU_FAIL", flush=True)
        return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
