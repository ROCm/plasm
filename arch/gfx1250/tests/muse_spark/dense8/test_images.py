"""Check dense8 descriptors, wide K128 TDM pipeline, and WMMA hazards offline."""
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


@pytest.mark.parametrize("mode,k,split,wide,reduce", [
    (0, 8192, 16, 0, True), (1, 8192, 8, 0, True),
    (1, 8192, 8, 1, True),
    (2, 2048, 4, 0, False), (3, 4096, 8, 0, False),
])
def test_image(tmp_path, mode, k, split, wide, reduce):
    if not shutil.which("nasm"):
        pytest.skip("requires nasm")
    image = tmp_path / f"projection_m{mode}_w{wide}.bin"
    res = subprocess.run(
        ["nasm", "-f", "bin", "-Wall", "-Werror",
         f"-I{ROOT}/toolchain/isa/", f"-I{KERNEL}/",
         "-DGFX1250_STRICT=1", f"-DD3_MODE={mode}", f"-DD3_WIDE={wide}",
         KERNEL / "d3.asm", "-o", image],
        capture_output=True, text=True, check=True,
    )
    assert not res.stderr.strip(), f"NASM emitted warnings: {res.stderr}"
    raw = image.read_bytes()
    lds, private, ka, _, entry = struct.unpack_from("<4IQ", raw)
    assert private == 0 and entry == 256
    row_stride = 272 if wide else 144
    assert lds == split * (3 * 16 * row_stride + 512 * reduce)
    assert ka == (64 if reduce else 48)
    rsrc3 = struct.unpack_from("<I", raw, 44)[0]
    expected_rsrc3 = ((((len(raw) - entry) + 127) // 128) << 4) if wide else 0x10
    assert rsrc3 == expected_rsrc3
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
    tsteps = steps // 2 if wide else steps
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
    assert outstanding == 0 and waits == [2] * (tsteps - 2) + [1, 0]
    limits = re.findall(r"s_wait_loadcnt\s+(\S+)", body)
    expected_loads = [8] * (steps - 2) + [4, 0]
    assert [int(x, 0) for x in limits] == expected_loads
    assert body.count("global_load_b128") == 4 * steps
    assert body.count("v_wmma_f32_16x16x32_bf16") == 2 * steps
    if wide:
        assert "s_mov_b32 s40, 0x7500000" in body
        assert "s_mov_b32 s41, 0x1000000" in body
        assert "s_mov_b32 s52, 0x110" in body
    check = runpy.run_path(str(SCANNER))
    hazards = list(check["violations"](check["decode"](image, str(mc))))
    assert not hazards, f"WMMA hazards found: {hazards}"
