#!/usr/bin/env python3
"""Tests of toolchain/verify/amdgpu.py: raw words and a missing s_endpgm fail on every architecture.

CPU-only; needs llvm-objdump (LLVM=<dir>, default /opt/rocm/llvm/bin). With NASM available it also
re-checks the one shipping gfx1201 kernel that relies on a reviewed non-canonical encoding.
"""

import contextlib
import io
import os
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "toolchain" / "verify"))
import amdgpu

OBJDUMP = str(Path(os.environ.get("LLVM", "/opt/rocm/llvm/bin")) / "llvm-objdump")
NOP = 0xBF800000
ENDPGM = {"gfx1201": 0xBFB00000, "gfx1250": 0xBFB00000, "gfx1151": 0xBFB00000, "gfx1100": 0xBFB00000,
          "gfx1030": 0xBF810000, "gfx950": 0xBF810000, "gfx942": 0xBF810000, "gfx90a": 0xBF810000}  # fmt: skip


def verify(words, arch, strict=False):
    """(exit status, text printed) of amdgpu.verify_bin for a code stream given as dwords."""
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "k.bin"
        path.write_bytes(struct.pack(f"<{len(words)}I", *words))
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
            rc = amdgpu.verify_bin(path, OBJDUMP, arch, 0, strict)
    return rc, out.getvalue()


def main():
    checks = 0
    for arch, end in ENDPGM.items():
        cases = (
            ("valid stream", [NOP, end], 0),
            ("raw words 0xDEADBEEF 0xCAFEBABE", [0xDEADBEEF, 0xCAFEBABE, NOP, end], 1),
            ("one raw word between valid instructions", [NOP, 0xDEADBEEF, NOP, end], 1),
            ("raw word after s_endpgm", [NOP, end, 0xDEADBEEF], 1),
            ("no s_endpgm", [NOP, NOP], 1),
        )
        for what, words, want in cases:
            rc, text = verify(words, arch)
            assert rc == want, f"{arch}: {what}: exit {rc}, expected {want}\n{text[-600:]}"
            if want:
                assert "VERIFY FAIL" in text and "VERIFY PASS" not in text, f"{arch}: {what}\n{text[-400:]}"
            checks += 1
        # --strict also wants s_endpgm to be the last instruction
        assert verify([end, NOP], arch)[0] == 0 and verify([end, NOP], arch, strict=True)[0] == 1, arch
        checks += 2

    # reviewed non-canonical encodings: accepted (and reported) by default, refused with --strict
    fp8 = [0xD7690030, 0x02025328]  # v_cvt_pk_fp8_f32 v48, v40, v41 with the unused src2 field = 0x80
    rc, text = verify(fp8 + [ENDPGM["gfx1201"]], "gfx1201")
    assert rc == 0 and "VERIFY NOTE" in text and "vop3-unused-src:v_cvt_pk_fp8_f32 x1" in text, text[-500:]
    assert verify(fp8 + [ENDPGM["gfx1201"]], "gfx1201", strict=True)[0] == 1
    waived_1250 = (
        ("vop3-unused-src:v_readlane_b32", [0xD760000F, 0x02010703]),
        ("vop3-unused-src:v_cvt_pk_f32_fp8", [0xD5EE080A, 0x02010105]),  # src1 and src2 both 0x80
        ("tdm-null-fill:tensor_load_to_lds", [0xD0710001, 0x7C000000, 0x7C7C1000]),
    )
    for rule, words in waived_1250:
        rc, text = verify([NOP] + words + [NOP, ENDPGM["gfx1250"]], "gfx1250")
        assert rc == 0 and rule in text, f"{rule}\n{text[-500:]}"
        assert verify([NOP] + words + [ENDPGM["gfx1250"]], "gfx1250", strict=True)[0] == 1, rule
        checks += 2
    # look-alikes that no rule covers stay errors
    not_waived = (
        ("gfx1201", [0xD7FF0030, 0x02025328]),  # VOP3 with the 0x80 filler but an opcode LLVM does not know
        ("gfx1201", [0xD7690030, 0x04025328]),  # another value in the unused field
        ("gfx1250", [0xD0710001, 0x7B000000, 0x7C7C1000]),  # tensor_load_to_lds with another filler byte
        ("gfx1201", [0xD0710001, 0x7C000000, 0x7C7C1000]),  # the gfx1250 rule does not apply to gfx1201
        ("gfx950", fp8),  # no rule at all for gfx950
        ("gfx942", fp8),
        ("gfx1030", fp8),
    )
    for arch, words in not_waived:
        rc, text = verify(words + [ENDPGM[arch]], arch)
        assert rc == 1, f"{arch}: {[hex(w) for w in words]} was accepted\n{text[-500:]}"
        checks += 1

    # the shipping kernel with the non-canonical v_cvt_pk_fp8_f32 (needs NASM to assemble it)
    nasm = os.environ.get("NASM") or shutil.which("nasm")
    kdir = ROOT / "arch" / "gfx1201" / "engines" / "qwen4-dflash2" / "kernels"
    if nasm and (kdir / "k_df_wmma_fp4_b8.asm").exists():
        with tempfile.TemporaryDirectory() as tmp:
            blob = Path(tmp) / "k_df_wmma_fp4_b8.bin"
            inc = [f"-I{ROOT / 'toolchain' / 'isa'}/", f"-I{kdir}/"]
            subprocess.check_call([nasm, *inc, "-f", "bin", str(kdir / "k_df_wmma_fp4_b8.asm"), "-o", str(blob)])
            out = io.StringIO()
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
                rc = amdgpu.verify_bin(blob, OBJDUMP, "gfx1201", 256)
                rc_strict = amdgpu.verify_bin(blob, OBJDUMP, "gfx1201", 256, True)
            assert rc == 0 and "vop3-unused-src:v_cvt_pk_fp8_f32 x4" in out.getvalue(), out.getvalue()[-600:]
            assert rc_strict == 1, "--strict accepted a non-canonical encoding"
            checks += 2
    print(f"amdgpu.py verifier test PASS ({checks} checks, {len(ENDPGM)} architectures)")


if __name__ == "__main__":
    main()
