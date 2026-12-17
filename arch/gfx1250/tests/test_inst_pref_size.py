"""CPU-only tests of the GFX1250 flat kernel image descriptor."""
from pathlib import Path
import re
import shutil
import struct
import subprocess

import pytest

ARCH = Path(__file__).resolve().parents[1]
ISA = ARCH.parents[1] / "toolchain/isa"


def assemble(tmp_path, src, *flags):
    if not shutil.which("nasm"):
        pytest.skip("requires nasm")
    out = tmp_path / "image.bin"
    subprocess.run(
        ["nasm", "-f", "bin", "-Wall", "-Werror", "-w-unknown-warning",
         f"-I{tmp_path}/", f"-I{ISA}/", "-DGFX1250_STRICT=1", *flags, str(src), "-o", str(out)],
        check=True,
    )
    return out.read_bytes()


def check_image(image):
    entry, = struct.unpack_from("<q", image, 16)
    assert 64 <= entry < len(image)
    lines = min(255, (len(image) - entry + 127) // 128)
    assert struct.unpack_from("<I", image, 44) == (lines << 4,)


@pytest.mark.parametrize("size", [1, 127, 128, 129, 254 * 128, 254 * 128 + 1,
                                  255 * 128, 255 * 128 + 1, 512 * 128])
def test_boundaries(tmp_path, size):
    src = tmp_path / "probe.asm"
    src.write_text(f'''bits 64
%include "gfx1250_strict.inc"
GFX1250_KERNEL_DESC 512, 64, 0, 32, 0, 0x80, kernel_end
times (512 - 64) db 0
times {size} db 0
kernel_end:
''')
    image = assemble(tmp_path, src)
    assert len(image) == 512 + size
    check_image(image)
    for macro in ("GFX1250_KERNEL_DESC", "RDNA4_KERNEL_DESC"):
        src.write_text(f'''bits 64
%include "gfx1250_strict.inc"
{macro} 512, 64, 0, 32, 0, 0x80
times (512 - 64) db 0
times {size} db 0
''')
        gran = 1 if macro == "GFX1250_KERNEL_DESC" else 3
        expected = struct.pack("<II", 16, 0xE00F0000 | gran)
        assert assemble(tmp_path, src) == image[:44] + expected + image[52:]


@pytest.mark.parametrize("flags", [(), ("-DMS_SPX_TP4",)])
def test_serving_image(tmp_path, flags):
    src = ARCH / "engines/muse_spark/serving/kernels/k_cb_gqa_splitkv_merge_bf16.asm"
    check_image(assemble(tmp_path, src, *flags))


def test_in_tree_descriptors_supply_image_end():
    # Kernels may contain several exits or end in a branch back to a loop.
    desc = re.compile(r"^\s*GFX1250_KERNEL_DESC\s+(.+)", re.MULTILINE)
    for src in ARCH.rglob("*.asm"):
        text = re.sub(r";.*", "", src.read_text())
        for args in desc.findall(text):
            assert args.split(",")[-1].strip() == "kernel_end", src
            assert text.rstrip().endswith("kernel_end:"), src


@pytest.mark.parametrize("vgprs", [1, 8, 9, 16, 17, 96, 104, 128, 200, 256])
def test_granularity(tmp_path, vgprs):
    src = tmp_path / "desc.asm"
    for macro, gran in (("RDNA4_KERNEL_DESC", 8), ("GFX1250_KERNEL_DESC", 16)):
        src.write_text(f'''bits 64
%include "gfx1250_strict.inc"
{macro} 256, 64, 0, {vgprs}, 0, 0x80
''')
        desc = assemble(tmp_path, src)
        assert len(desc) == 64
        assert struct.unpack_from("<II", desc, 44) == (16, 0xE00F0000 | ((vgprs - 1) // gran))


def variants(src):
    if src.stem == "k_math_rate":
        return [(f"-DWIDTH={w}",) for w in (4, 8, 16, 32)]
    if src.stem == "k_verify_mxfp4":
        shapes = [(6144, 6144), (6144, 3072), (1536, 6144), (6144, 768)]
        return [(f"-DN={n}", f"-DK={k}") for n, k in shapes]
    flags = [()]
    if src.stem == "k_lxe_moe_gu_v3_pipe" and "muse_spark" in src.parts:
        flags.append(("-DTILE_ORDER=1", "-DTDM_SCALE_FLAGS=TDM_FLAG_DEFAULT"))
    if src.stem == "k_lxe_moe_dn_v3_pipe" and "muse_spark" in src.parts:
        flags.append(("-DWAVES_PER_WG=2", "-DSTAGES=4", "-DWS_PAD=0",
                      "-DPOLL_BEFORE_TDM=0", "-DTILE_ORDER=1"))
    if "serving" in src.parts:
        if src.stem == "k_gqa_paged_wmma_bf16":
            flags.append(("-DSPLITS=16",))
        if src.stem == "k_cb_gemm_fp8_m64_n128_tdm":
            flags.append(("-DDF_TOP1",))
        flags += [f + ("-DMS_SPX_TP4",) for f in flags]
    return flags


def test_kernel_registers(tmp_path):
    """Audit explicit vector operands, including tuple endpoints, in assembled images."""
    llvm = shutil.which("llvm-mc", path="/opt/rocm/llvm/bin") or shutil.which("llvm-mc")
    if not llvm:
        pytest.skip("requires llvm-mc with gfx1250 support")

    # Capture the expanded declaration in a trailer after kernel_end. The descriptor
    # and instruction bytes are assembled as usual. Never decode the trailer.
    header = (ISA / "gfx1250_strict.inc").read_text()
    header, count = re.subn(r"(?m)^(%macro GFX1250_KERNEL_DESC .+)$",
                            r"\1\n%assign TEST_DECLARED_VGPRS (%4)", header)
    assert count == 1
    (tmp_path / "gfx1250_strict.inc").write_text(header)
    probe = tmp_path / "probe.asm"
    seen = 0
    for src in sorted(ARCH.rglob("*.asm")):
        text = src.read_text()
        if not re.search(r"(?m)^\s*GFX1250_KERNEL_DESC\s", text):
            continue
        probe.write_text(text + "\ndd TEST_DECLARED_VGPRS\n")
        directory = src.parent.parent if src.parent.name == "kernels" else src.parent
        for flags in variants(src):
            data = assemble(tmp_path, probe, f"-I{directory}/", *flags)
            image = data[:-4]
            declared, = struct.unpack_from("<I", data, len(image))
            check_image(image)
            entry, = struct.unpack_from("<q", image, 16)
            body = image[entry:]
            result = subprocess.run(
                [llvm, "-triple=amdgcn", "-mcpu=gfx1250", "-disassemble", "-show-encoding"],
                input=" ".join(map(hex, body)), text=True, capture_output=True, check=True,
            )
            assert not result.stderr, (src, flags, result.stderr)
            encodings = re.findall(r"encoding: \[([^]]+)\]", result.stdout)
            assert sum(s.count(",") + 1 for s in encodings) == len(body), (src, flags)
            regs = re.findall(r"\bv(?:\d+|\[\d+:\d+\])", result.stdout)
            high = max((int(re.findall(r"\d+", op)[-1]) for op in regs), default=-1)
            gran = image[48] & 63
            assert gran == (declared - 1) // 16, (src, flags, declared, gran)
            assert high < declared <= 256, (src, flags, high, declared)
            seen += 1
    assert seen
