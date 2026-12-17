"""CPU-only build, descriptor, gfx1250 disassembly, WMMA hazard, and parity-harness
self-checks for k_cb_gemm_fp8_m16_n64_ab_sk.asm (plus opt-in 1-GPU parity test).
"""
import os
import re
import runpy
import shutil
import struct
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[4]
ISA = ROOT / "toolchain/isa"
ENGINE = ROOT / "arch/gfx1250/engines/muse_spark"
KERNEL_ASM = ENGINE / "serving/kernels/k_cb_gemm_fp8_m16_n64_ab_sk.asm"
SCANNER = ROOT / "toolchain/isa/tests/test_gfx1250_wmma.py"
PARITY_SRC = Path(__file__).resolve().parent / "gemm_fp8_m16_n64_sk_parity.c"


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
            help_txt = info.stderr + info.stdout
            if "gfx1250-strict" in help_txt:
                return cand, "gfx1250-strict"
            if "gfx1250" in help_txt:
                return cand, "gfx1250"
    return None, None


def assemble_kernel(out_path: Path, extra_flags=()):
    nasm = shutil.which("nasm")
    if not nasm:
        pytest.skip("requires nasm")
    cmd = [
        nasm,
        "-f",
        "bin",
        "-Wall",
        "-Werror",
        "-w-unknown-warning",
        f"-I{ISA}/",
        *extra_flags,
        str(KERNEL_ASM),
        "-o",
        str(out_path),
    ]
    subprocess.run(cmd, check=True)
    return out_path.read_bytes()


def check_kdesc(data: bytes, exp_lds: int, exp_ka: int, exp_vgprs: int):
    assert len(data) > 256
    assert (len(data) - 256) % 4 == 0
    w = struct.unpack("<16I", data[:64])
    assert w[0] == exp_lds, f"LDS mismatch: {w[0]} != {exp_lds}"
    assert w[1] == 0, f"private_segment_fixed_size != 0: {w[1]}"
    assert w[2] == exp_ka, f"kernarg_size mismatch: {w[2]} != {exp_ka}"
    assert w[4] == 256 and w[5] == 0, f"entry offset mismatch: {w[4]}, {w[5]}"
    assert w[13] == 0x84 and (w[14] & 0xFFFF) == 0x0408
    gran = w[12] & 0x3F
    assert (gran + 1) * 8 == exp_vgprs, (
        f"VGPR gran mismatch: {(gran + 1) * 8} != {exp_vgprs}"
    )


def test_gemm_fp8_m16_n64_sk_build_desc_disasm_and_wmma_hazards(tmp_path):
    default_bin = tmp_path / "k_cb_gemm_fp8_m16_n64_ab_sk.bin"
    tp4_bin = tmp_path / "k_cb_gemm_fp8_m16_n64_ab_sk_tp4.bin"
    data = assemble_kernel(default_bin)
    data_tp4 = assemble_kernel(tp4_bin, extra_flags=("-DTP4=1",))
    assert data == data_tp4, "kernel output must be invariant to -DTP4=1"
    check_kdesc(data, exp_lds=34560, exp_ka=80, exp_vgprs=96)

    llvm_mc, mcpu = find_llvm_mc()
    if llvm_mc is None:
        pytest.skip("requires llvm-mc with gfx1250 support")

    body = data[256:]
    hex_bytes = " ".join(f"0x{b:02x}" for b in body)
    res = subprocess.run(
        [llvm_mc, "--triple=amdgcn", f"--mcpu={mcpu}", "--disassemble", "--show-encoding"],
        input=hex_bytes,
        capture_output=True,
        text=True,
        check=True,
    )
    assert not res.stderr.strip(), f"llvm-mc errors: {res.stderr}"
    dis = res.stdout

    encodings = re.findall(r"encoding: \[([^]]+)\]", dis)
    decoded_bytes = sum(enc.count(",") + 1 for enc in encodings)
    assert decoded_bytes == len(body), f"decoded {decoded_bytes} != {len(body)}"

    # Structural invariants for the coalesced LDS-transpose Split-K epilogue
    assert len(re.findall(r"\bglobal_store_b128\b[^\n]*scope:SCOPE_DEV", dis)) >= 4
    assert len(re.findall(r"\bglobal_load_b128\b[^\n]*scope:SCOPE_DEV", dis)) >= 4
    assert len(re.findall(r"\bds_load_b128\b", dis)) >= 24
    assert len(re.findall(r"\bs_cbranch_execz\b", dis)) >= 4
    assert "global_inv" not in dis, "redundant global_inv must be absent"
    assert len(re.findall(r"\bv_wmma_f32_16x16x64_fp8_fp8\b", dis)) >= 8

    # Max VGPR check against declared 96 VGPRs
    vs = [int(x) for x in re.findall(r"\bv(\d+)\b", dis)]
    for lo, hi in re.findall(r"\bv\[(\d+):(\d+)\]", dis):
        vs.extend([int(lo), int(hi)])
    assert max(vs) < 96, f"max VGPR v{max(vs)} >= declared 96"

    # Every C_out store exit must drain s_wait_storecnt 0 immediately before s_endpgm
    # (the only other s_endpgm exits are the early M/N/sk==0 guard and non-last atomic slices).
    endpgm_positions = [m.start() for m in re.finditer(r"\bs_endpgm\b", dis)]
    assert len(endpgm_positions) >= 7
    store_exits = 0
    for pos in endpgm_positions:
        window = dis[max(0, pos - 240):pos]
        if "s_wait_storecnt 0x0" in window or "s_wait_storecnt 0" in window:
            store_exits += 1
        else:
            assert ("global_atomic_add_u32" in window) or ("s_cmp_eq_u32" in window), (
                f"s_endpgm without store drain in unexpected context:\n{window}"
            )
    assert store_exits >= 4, f"expected >=4 drained store exits, got {store_exits}"

    # Zero WMMA hazards via repo scanner
    check = runpy.run_path(str(SCANNER))
    hazards = list(check["violations"](check["decode"](default_bin, llvm_mc)))
    assert not hazards, f"WMMA hazards found: {hazards}"


def build_parity_harness(out_dir: Path) -> Path:
    for tool in ("gcc", "make", "nasm"):
        if not shutil.which(tool):
            pytest.skip(f"requires {tool}")
    kfd_obj = out_dir / "kfd_mgpu.o"
    subprocess.run(
        ["make", "-s", "ARCH=gfx1250-strict", f"BUILD={out_dir}", str(kfd_obj)],
        cwd=ENGINE,
        check=True,
    )
    binary = out_dir / "gemm_fp8_m16_n64_sk_parity"
    subprocess.run(
        [
            "gcc",
            "-O2",
            "-Wall",
            "-Wextra",
            "-Werror",
            "-no-pie",
            "-o",
            str(binary),
            str(PARITY_SRC),
            str(kfd_obj),
            "-lm",
        ],
        check=True,
    )
    return binary


def test_gemm_fp8_m16_n64_sk_parity_harness_cpu_self_check(tmp_path):
    binary = build_parity_harness(tmp_path)
    res = subprocess.run([str(binary), "--cpu-self-check"], capture_output=True, text=True, check=True)
    assert "CPU_SELF_CHECK PASS cases=70" in res.stdout


def test_gemm_fp8_m16_n64_sk_gpu_parity(tmp_path):
    if os.getenv("PLASM_RUN_GFX1250_UNIT") != "1":
        pytest.skip("requires dedicated gfx1250 host and PLASM_RUN_GFX1250_UNIT=1")
    if not os.access("/dev/kfd", os.R_OK | os.W_OK):
        pytest.skip("requires KFD access")
    cand_bin = tmp_path / "k_cb_gemm_fp8_m16_n64_ab_sk.bin"
    assemble_kernel(cand_bin)
    binary = build_parity_harness(tmp_path)
    subprocess.run([str(binary), "--cand", str(cand_bin)], check=True)
