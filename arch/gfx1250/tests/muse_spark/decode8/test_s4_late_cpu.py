"""CPU-only build, descriptor, gfx1250 disassembly, and WMMA hazard checks
for the optimized S4 FP8 decode attention kernel (stacked on PR #43).
"""
import os
import re
import runpy
import shutil
import struct
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[5]
ISA = ROOT / "toolchain/isa"
KERNEL = ROOT / "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_gqa_s4_fp8.asm"
SCANNER = ROOT / "toolchain/isa/tests/test_gfx1250_wmma.py"


def find_llvm_mc():
    for cand in (
        os.getenv("LLVM_MC"),
        "/opt/rocm/lib/llvm/bin/llvm-mc",
        "/opt/rocm/llvm/bin/llvm-mc",
        "llvm-mc",
    ):
        if cand and shutil.which(cand):
            info = subprocess.run(
                [cand, "--triple=amdgcn", "--mcpu=help"],
                input="",
                capture_output=True,
                text=True,
            )
            help_text = info.stderr + info.stdout
            if "gfx1250-strict" in help_text:
                return cand, "gfx1250-strict"
            if "gfx1250" in help_text:
                return cand, "gfx1250"
    return None, None


def check_kdesc(data: bytes):
    assert len(data) > 256
    assert (len(data) - 256) % 4 == 0
    w = struct.unpack("<16I", data[:64])
    assert w[0] == 33792, f"LDS mismatch: {w[0]} != 33792"
    assert w[1] == 0, f"private_segment_fixed_size != 0: {w[1]}"
    assert w[2] == 112, f"kernarg_size mismatch: {w[2]} != 112"
    assert w[4] == 256 and w[5] == 0, f"entry offset mismatch: {w[4]}, {w[5]}"
    assert w[12] == 0xE00F000F, f"rsrc1 mismatch: {w[12]:#x} != 0xe00f000f"
    assert w[13] == 0x84 and (w[14] & 0xFFFF) == 0x0408


def test_s4_late_kernel(tmp_path):
    nasm = shutil.which("nasm")
    if not nasm:
        pytest.skip("requires nasm")

    out = tmp_path / "k_cb_gqa_s4_fp8.bin"
    res = subprocess.run(
        [
            nasm,
            "-f",
            "bin",
            "-Wall",
            "-Werror",
            "-w-unknown-warning",
            f"-I{ISA}/",
            "-DGFX1250_STRICT=1",
            "-DMS_SPX_TP4",
            str(KERNEL),
            "-o",
            str(out),
        ],
        capture_output=True,
        text=True,
        check=True,
    )
    assert not res.stderr.strip(), f"NASM emitted warnings: {res.stderr}"

    data = out.read_bytes()
    check_kdesc(data)

    llvm_mc, mcpu = find_llvm_mc()
    if not llvm_mc:
        pytest.skip("requires llvm-mc with gfx1250 support")

    body = data[256:]
    hex_in = " ".join(f"0x{b:02x}" for b in body)
    proc = subprocess.run(
        [
            llvm_mc,
            "--triple=amdgcn",
            f"--mcpu={mcpu}",
            "--disassemble",
            "--show-encoding",
        ],
        input=hex_in,
        text=True,
        capture_output=True,
        check=True,
    )
    assert not proc.stderr.strip(), f"llvm-mc errors: {proc.stderr}"

    encodings = re.findall(r"encoding: \[([^]]+)\]", proc.stdout)
    decoded_bytes = sum(enc.count(",") + 1 for enc in encodings)
    assert decoded_bytes == len(body), f"decoded {decoded_bytes} != {len(body)}"

    required = [
        (r"\bds_load_tr8_b64\b", 32),
        (r"\bv_max3_num_f32\b", 60),
        (r"\bv_permlanex16_b32\b", 28),
        (r"\bv_pk_mul_f32\b", 192),
        (r"\bv_pk_fma_f32\b", 64),
        (r"\bv_wmma_f32_16x16x64_fp8_fp8\b", 24),
        (r"\bv_cvt_scalef32_pk8_fp8_f32\b", 8),
        (r"\bv_dual_add_f32\b", 48),
        (r"\bv_dual_add_nc_u32\b", 24),
        (r"\bv_dual_sub_f32\b", 4),
        (r"\bv_dual_mul_f32\b", 4),
        (r"\bv_dual_cndmask_b32\b", 8),
    ]
    for pattern, min_count in required:
        hits = len(re.findall(pattern, proc.stdout))
        assert hits >= min_count, (
            f"expected >= {min_count} matches for {pattern}, got {hits}"
        )
    assert not re.search(r"\bv_nop\b", proc.stdout), "unexpected v_nop in S4 kernel"

    vs = [int(x) for x in re.findall(r"\bv(\d+)\b", proc.stdout)]
    for lo, hi in re.findall(r"\bv\[(\d+):(\d+)\]", proc.stdout):
        vs.extend([int(lo), int(hi)])
    assert max(vs) < 256, f"max VGPR v{max(vs)} >= 256"

    check = runpy.run_path(str(SCANNER))
    hazards = list(check["violations"](check["decode"](out, llvm_mc)))
    assert not hazards, f"WMMA hazards found: {hazards}"
