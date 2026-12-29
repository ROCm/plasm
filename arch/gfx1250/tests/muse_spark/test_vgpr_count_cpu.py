# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""The Muse Makefiles keep the vector register count that GFX1250_KERNEL_DESC wrote (CPU only)."""

import re
import shutil
import subprocess
from pathlib import Path

import pytest

ENGINE = Path(__file__).resolve().parents[2] / "engines/muse_spark"
DESC = re.compile(r"^GFX1250_KERNEL_DESC 256, *\w+, *\w+, *(\d+),", re.MULTILINE)


@pytest.mark.parametrize("folder", [".", "serving", "dflash2"])
def test_built_images_keep_the_register_count(folder, tmp_path):
    for tool in ("make", "nasm"):
        if not shutil.which(tool):
            pytest.skip(f"requires {tool}")
    subprocess.run(
        ["make", "-s", "-j8", "ARCH=gfx1250-strict", "SPX_TP4=1", f"BUILD={tmp_path}", *targets(folder, tmp_path)],
        cwd=ENGINE / folder,
        check=True,
    )
    checked = 0
    for image in sorted(tmp_path.glob("*.bin")):
        source = ENGINE / folder / "kernels" / f"{image.stem}.asm"
        counts = set(DESC.findall(source.read_text())) if source.exists() else set()
        if len(counts) != 1:
            continue
        want = int(counts.pop())
        got = ((image.read_bytes()[48] & 63) + 1) * 16
        assert got == (want + 15) // 16 * 16, f"{image.name}: {got} registers for {want}"
        checked += 1
    assert checked >= 5, f"only {checked} images checked"


def targets(folder, out):
    if folder == "serving":
        return ["kernels"]
    text = (ENGINE / folder / "Makefile").read_text()
    names = [p.stem for p in sorted((ENGINE / folder / "kernels").glob("*.asm")) if re.search(rf"\b{p.stem}\b", text)]
    return [str(out / f"{name}.bin") for name in names]
