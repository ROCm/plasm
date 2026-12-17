"""Check the dense8 descriptors, multi-WG K-group decode, TDM pipeline, and WMMA hazards."""
import re
import runpy
import shutil
import struct
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[5]
KERNEL = ROOT / "arch/gfx1250/engines/muse_spark/serving/kernels"
SCANNER = ROOT / "toolchain/isa/tests/test_gfx1250_wmma.py"


@pytest.mark.parametrize("mode,k,split,kg,reduce", [
    (0, 8192, 16, 1, True), (1, 8192, 8, 1, True),
    (2, 2048, 4, 1, False), (3, 4096, 8, 1, False),
    (3, 4096, 8, 8, False),
])
def test_image(tmp_path, mode, k, split, kg, reduce):
    if not shutil.which("nasm"):
        pytest.skip("requires nasm")
    image = tmp_path / f"projection_m{mode}_kg{kg}.bin"
    res = subprocess.run(
        ["nasm", "-f", "bin", "-Wall", "-Werror",
         f"-I{ROOT}/toolchain/isa/", f"-I{KERNEL}/",
         "-DGFX1250_STRICT=1", f"-DD3_MODE={mode}", f"-DD3_KG={kg}",
         KERNEL / "d3.asm", "-o", image],
        capture_output=True, text=True, check=True,
    )
    assert not res.stderr.strip(), f"NASM emitted warnings: {res.stderr}"
    raw = image.read_bytes()
    lds, private, ka, _, entry = struct.unpack_from("<4IQ", raw)
    assert private == 0 and entry == 256
    wg_splits = split // kg
    assert lds == wg_splits * 3 * 16 * 144 + (split * 512 if reduce else 0)
    assert ka == (64 if reduce else 48)
    assert struct.unpack_from("<IIH", raw, 48) == (0xE00F0005, 0x84, 0x408)

    mc = Path("/opt/rocm/llvm/bin/llvm-mc")
    if not mc.exists():
        pytest.skip("pipeline inspection needs ROCm llvm-mc with gfx1250 support")
    code = " ".join(f"0x{v:02x}" for v in raw[entry:])
    decoded = subprocess.run([mc, "-triple=amdgcn", "-mcpu=gfx1250", "-disassemble", "-show-encoding"],
                             input=code, text=True, capture_output=True, check=True)
    assert not decoded.stderr
    body = decoded.stdout
    encodings = re.findall(r"encoding: \[([^]]+)\]", body)
    assert sum(enc.count(",") + 1 for enc in encodings) == len(raw) - entry
    steps = k // split // 64
    outstanding = 0
    waits = []
    for line in body.splitlines():
        insn = line.split(";", 1)[0]
        if "tensor_load_to_lds " in insn:
            outstanding += 1
            assert outstanding <= 3
        if "s_wait_tensorcnt " in insn:
            limit = int(insn.split()[-1], 0)
            assert limit == outstanding - 1
            outstanding = limit
            waits.append(limit)
    assert outstanding == 0 and waits == [2]*(steps-2) + [1, 0]
    limits = re.findall(r"s_wait_loadcnt\s+(\S+)", body)
    assert [int(x, 0) for x in limits] == [4*x for x in waits]
    assert body.count("global_load_b128") == 4*steps
    assert body.count("v_wmma_f32_16x16x32_bf16") == 2*steps
    if kg > 1:
        assert "s_and_b32 s26, s2, 7" in body
        assert "s_lshr_b32 s2, s2, 3" in body
        assert "s_mov_b32 s56, 0" in body
    check = runpy.run_path(str(SCANNER))
    hazards = list(check["violations"](check["decode"](image, str(mc))))
    assert not hazards, f"WMMA hazards found: {hazards}"
