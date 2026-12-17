"""CPU-only verification for 4-WG static-gate + integer-pack TP4 tail kernels on gfx1250."""
import importlib.util
import os
import re
import shutil
import struct
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[4]
ISA = ROOT / "toolchain/isa"
SERVING = ROOT / "arch/gfx1250/engines/muse_spark/serving"
KERNELS = SERVING / "kernels"
WMMA_TEST = ROOT / "toolchain/isa/tests/test_gfx1250_wmma.py"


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


# (filename, expected_lds, expected_ka, expected_hw_vgprs, min_pk_min)
CASES = [
    ("k_cb_static_gate_init.asm", 0, 32, 64, 0),
    ("k_cb_lamp_ar1hop_attn_tail_4wg_sg_tp4.asm", 32, 160, 80, 17),
    ("k_cb_lamp_ag_postffn_tail_4wg_sg_pk_tp4.asm", 32, 176, 80, 3),
]


@pytest.mark.parametrize("name,exp_lds,exp_ka,exp_vgprs,min_pk_min", CASES)
def test_static_gate_4wg_kernel(tmp_path, name, exp_lds, exp_ka, exp_vgprs, min_pk_min):
    nasm = shutil.which("nasm")
    if not nasm:
        pytest.skip("requires nasm")
    src = KERNELS / name
    out = tmp_path / f"{src.stem}.bin"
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
            str(src),
            "-o",
            str(out),
        ],
        capture_output=True,
        text=True,
        check=True,
    )
    assert not res.stderr.strip(), f"NASM warnings: {res.stderr}"

    data = out.read_bytes()
    assert len(data) > 256 and (len(data) - 256) % 4 == 0
    w = struct.unpack("<16I", data[:64])
    assert w[0] == exp_lds
    assert w[1] == 0
    assert w[2] == exp_ka
    assert w[4] == 256 and w[5] == 0
    exp_pref = (((len(data) - 256) + 127) // 128) << 4
    assert w[11] == exp_pref
    assert w[13] == 0x84 and (w[14] & 0xFFFF) == 0x0408
    assert ((w[12] & 0x3F) + 1) * 16 == exp_vgprs

    llvm_mc = find_llvm_mc()
    if not llvm_mc:
        pytest.skip("requires llvm-mc with gfx1250 support")

    hex_in = " ".join(f"0x{b:02x}" for b in data[256:])
    proc = subprocess.run(
        [llvm_mc, "--triple=amdgcn", "--mcpu=gfx1250", "--disassemble", "--show-encoding"],
        input=hex_in,
        text=True,
        capture_output=True,
        check=True,
    )
    assert not proc.stderr.strip(), f"llvm-mc errors: {proc.stderr}"
    vs = [int(x) for x in re.findall(r"\bv(\d+)\b", proc.stdout)]
    for lo, hi in re.findall(r"\bv\[(\d+):(\d+)\]", proc.stdout):
        vs.extend([int(lo), int(hi)])
    assert max(vs) < exp_vgprs

    if min_pk_min:
        pk_min_count = len(re.findall(r"\bv_pk_min_i16\b", proc.stdout))
        assert pk_min_count >= min_pk_min
        # Static-gate tail kernels must NOT invoke exp/rcp transcendental ops for gate math
        assert "v_exp_f32" not in proc.stdout
        assert "v_rcp_f32" not in proc.stdout

    spec = importlib.util.spec_from_file_location("wmma_chk", WMMA_TEST)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    assert not list(mod.violations(mod.decode(out, llvm_mc)))


@pytest.mark.parametrize("tp4_flags", [("-DMS_SPX_TP4",), ()])
def test_muse_batch_static_gate_4wg_wiring(tmp_path, tp4_flags):
    nasm = shutil.which("nasm")
    if not nasm:
        pytest.skip("requires nasm")
    out = tmp_path / "muse_batch_816b.o"
    res = subprocess.run(
        [
            nasm,
            "-f",
            "elf64",
            "-Wall",
            "-Werror",
            "-w-unknown-warning",
            "-w-reloc-rel",
            "-w-reloc-abs",
            f"-I{ISA}/",
            f"-I{ROOT / 'arch/gfx1250/runtime'}/",
            f"-I{ROOT / 'tools/prof'}/",
            f"-I{ROOT / 'serving'}/",
            "-I.",
            *tp4_flags,
            "muse_batch_816b.asm",
            "-o",
            str(out),
        ],
        cwd=SERVING,
        capture_output=True,
        text=True,
        check=True,
    )
    assert not res.stderr.strip(), f"NASM warnings: {res.stderr}"
    assert out.stat().st_size > 0
    src = (SERVING / "muse_batch_816b.asm").read_text()
    assert "k_cb_static_gate_init.bin" in src
    assert "k_cb_lamp_ar1hop_attn_tail_4wg_sg_tp4.bin" in src
    assert "k_cb_lamp_ag_postffn_tail_4wg_sg_pk_tp4.bin" in src
    assert "cb_sg_ensure_tables:" in src
