"""CPU-only verification for CK80 pre-send optimizations on gfx1250."""
import os
import re
import shutil
import struct
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[4]
ISA = ROOT / "toolchain/isa"
KERN = ROOT / "arch/gfx1250/engines/muse_spark/serving/kernels/k_cb_moe_norm_scatter_ar1hop_4k_bf16.asm"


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
            if "gfx1250" in info.stderr + info.stdout:
                return cand
    return None


def test_ck80_presend_combo_cpu(tmp_path):
    nasm = shutil.which("nasm")
    if not nasm:
        pytest.skip("requires nasm")
    out = tmp_path / "k_cb_moe_norm_scatter_ar1hop_4k_bf16.bin"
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
            str(KERN),
            "-o",
            str(out),
        ],
        capture_output=True,
        text=True,
        check=True,
    )
    assert not res.stderr.strip(), f"NASM warnings: {res.stderr}"

    data = out.read_bytes()
    assert len(data) == 7128, f"unexpected CK80 combo size {len(data)}"
    w = struct.unpack("<16I", data[:64])
    assert w[0] == 256 and w[1] == 0 and w[2] == 128
    assert w[4] == 256 and w[5] == 0
    assert w[11] == (((len(data) - 256 + 127) // 128) << 4) == 0x0360
    assert w[12] == 0xE00F000B  # gfx1250 gran=16 -> (11+1)*16 = 192 VGPRs
    assert w[13] == 0x84 and (w[14] & 0xFFFF) == 0x0408
    assert ((w[12] & 0x3F) + 1) * 16 == 192

    llvm_mc = find_llvm_mc()
    if not llvm_mc:
        pytest.skip("requires llvm-mc with gfx1250 support")

    body = data[256:]
    hex_in = " ".join(f"0x{b:02x}" for b in body)
    proc = subprocess.run(
        [llvm_mc, "--triple=amdgcn", "--mcpu=gfx1250", "--disassemble", "--show-encoding"],
        input=hex_in,
        text=True,
        capture_output=True,
        check=True,
    )
    assert not proc.stderr.strip(), f"llvm-mc errors: {proc.stderr}"
    lines = [ln.strip() for ln in proc.stdout.splitlines() if "; encoding: [" in ln]

    # Verify deferred s_wait_kmcnt 0 comes AFTER the 16 accumulator clears (v48..v63 = 0)
    first_v48_clr = next(i for i, ln in enumerate(lines) if "v_mov_b32_e32 v48, 0" in ln)
    last_v63_clr = next(i for i, ln in enumerate(lines) if "v_mov_b32_e32 v63, 0" in ln)
    kmcnt_indices = [i for i, ln in enumerate(lines) if "s_wait_kmcnt 0x0" in ln]
    assert len(kmcnt_indices) >= 2
    assert kmcnt_indices[1] > last_v63_clr > first_v48_clr

    # Verify sign-bit AND reduction + direct unsigned < s45 (0x80000000) comparisons
    assert not any("s_lshr_b32" in ln and ", 31" in ln for ln in lines)
    cmp_s45 = [ln for ln in lines if "s_cmp_lt_u32" in ln and ", s45" in ln]
    assert len(cmp_s45) == 43, f"expected 43 unsigned < s45 checks, got {len(cmp_s45)}"

    # Verify lane-0 deferred cross-half add sits inside the lane-0 EXEC block before ds_store_b32
    and_saveexec_idx = next(i for i, ln in enumerate(lines) if "s_and_saveexec_b32 s41" in ln)
    ds_store_idx = next(i for i, ln in enumerate(lines) if "ds_store_b32 v12" in ln)
    assert any(
        "v_add_f32_e32 v4, v4, v16" in lines[i] for i in range(and_saveexec_idx, ds_store_idx)
    )
