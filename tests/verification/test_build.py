# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Run the verifier recipes through their real Make parents on tiny fixtures."""

import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from replay import LLVM, ROOT

# (architecture, engine, Makefile, target, list variables, prebuilt host program)
RECIPES = (
    ("gfx1201", "dense", "Makefile", "verify", "KERNELS", "test_kernels"),
    ("gfx1201", "qwen4-dflash2", "Makefile", "verify", "KERNELS", "bench_dflash2"),
    ("gfx1201", "qwen4-dflash2", "Makefile_e2e", "verify", "Q4_KERNELS DF_KERNELS", "qwen4_dflash2_kfd"),
    ("gfx1201", "qwen4-exl3", "Makefile_exl3", "verify", "EXTRA_KERNELS EXL3_KERNELS", "qwen4_exl3_kfd"),
    ("gfx1250", "ergo/serve/dspark", "Makefile", "verify", "DSPARK_BINS", ""),
    ("gfx1250", "kimi_k3", "Makefile", "verify", "KERNELS", "kimi_k3_kfd"),
    ("gfx1250", "muse_spark", "Makefile", "verify", "KERNELS", "muse_spark_kfd"),
    ("gfx1250", "muse_spark/dflash2", "Makefile", "verify", "KERNELS", "test_dflash2_bench"),
    ("gfx950", "dense", "Makefile", "verify", "KERNELS", "test_kernels"),
    ("gfx950", "kimi_k3", "Makefile", "verify", "KERNELS", "kimi_k3_gfx950"),
    ("gfx950", "qwen4", "Makefile", "verify", "KERNELS", "qwen4_kfd"),
    ("gfx950", "minimax_m31", "Makefile", "verify", "KERNELS", "minimax_m31_gfx950"),
    ("gfx950", "qwen4/kernels", "Makefile.dflash", "verify", "DF_KERNELS", ""),
    ("gfx950", "qwen4/kernels", "Makefile.gdn", "verify", "GDN_KERNELS", ""),
    ("gfx950", "qwen4/kernels", "Makefile.gemv", "gemv-verify", "GEMV_KERNELS", ""),
    ("gfx950", "qwen4/kernels", "Makefile.misc", "verify", "MISC_KERNELS", ""),
    ("gfx950", "qwen4/kernels", "Makefile.moe", "moe-verify", "MOE_KERNELS", ""),
)

# Filter unrelated builds. The root recipe has to select this exact subdirectory,
# makefile and target. Leave its exit handling and the entire local target intact.
SUBMAKE = """#!/bin/sh
set -eu
if [ "$1" = verify-gfx1250 ]; then exec make "$@"; fi
[ "$1" = -C ] && [ "$2" = "$DIRECTORY" ] || exit 0
shift 2
file=Makefile
if [ "$1" = -f ]; then file=$2; shift 2; fi
[ "$file" = "$RECIPE" ] || exit 0
case " $* " in *" $GOAL "*) ;; *) exit 0;; esac
cd "$DIRECTORY"
set -- -f "$file" -o all -o build/probe.bin BUILD=build ALL_BINS=build/probe.bin "$GOAL"
if [ -n "$PROGRAM" ]; then set -- "$@" -o "build/$PROGRAM"; fi
for var in $VARIABLES; do
    value=probe
    if [ "$var" = DSPARK_BINS ]; then value=build/probe.bin; fi
    if [ "$MODE" = empty ]; then value=; fi
    set -- "$@" "$var=$value"
done
exec make "$@" ARCH="$CHIP" OBJDUMP="$LLVM/llvm-objdump"
"""

PRODUCER = """import os, sys
from pathlib import Path
tool = Path(__file__).name
mode = os.environ["MODE"]
assert Path(sys.argv[-1]).resolve() == Path(os.environ["BINARY"])
print("inspecting probe.bin with", tool, flush=True)
if (mode == "deceptive" and tool != "reasm_check.py") or (mode == "reassembly" and tool == "reasm_check.py"):
    print("injected PASS")
    sys.exit(3)
source = Path(os.environ["SOURCE"])
directory = "arch/gfx950/tests/qwen4/gemv" if tool == "reasm_check.py" else "toolchain/verify"
os.execv(sys.executable, [sys.executable, str(source / directory / tool), *sys.argv[1:]])
"""


class Build(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name)
        shutil.copy(ROOT / "Makefile", self.folder)
        self.submake = self.folder / "submake"
        self.submake.write_text(SUBMAKE)
        self.submake.chmod(0o700)
        self.tools = self.folder / "toolchain/verify"
        self.tools.mkdir(parents=True)
        for name in ("rdna.py", "amdgpu.py"):
            (self.tools / name).write_text(PRODUCER)
        gemv = self.folder / "arch/gfx950/tests/qwen4/gemv"
        gemv.mkdir(parents=True)
        (gemv / "reasm_check.py").write_text(PRODUCER)
        # These checks need other kernels, exercised by the full architecture builds.
        for script in (gemv / "dot_haz_check.py", self.tools / "g1250_alu_hazards.py", self.tools / "cdna4_verify.py"):
            script.write_text("print('separate check')\n")
        shutil.copy(ROOT / "toolchain/verify/host_elf.py", self.tools)
        self.exe = self.folder / "program"
        subprocess.run(["as", "-o", self.folder / "host.o"], input=b".global _start\n_start: ret\n", check=True)
        subprocess.run(["ld", "-z", "noexecstack", self.folder / "host.o", "-o", self.exe], check=True)

    def test_verifier_status(self):
        for gpu, engine, recipe, goal, variables, program in RECIPES:
            directory = Path("arch") / gpu / "engines" / engine
            build = self.folder / directory / "build"
            build.mkdir(parents=True, exist_ok=True)
            shutil.copy(ROOT / directory / recipe, build.parent)
            if program:
                shutil.copy(self.exe, build / program)
            image = build / "probe.bin"
            unrelated = [
                f"verify-gfx{target}" for target in ("950", "90a", "942", "1201", "1030", "1250", "1151", "1100")
            ]
            unrelated.remove(f"verify-{gpu}")
            skip = [f"--old-file={item}" for item in (*unrelated, "verify-serving", "verify-baremetal")]
            modes = ["good", "malformed", "deceptive", "empty"]
            if gpu == "gfx1201" and engine == "dense":
                modes.extend(["readelf", "execstack"])
            if recipe == "Makefile.dflash":
                modes.append("reassembly")
            jobs = [("all", gpu, mode) for mode in modes]
            if gpu == "gfx1250":
                jobs += [("verify-gfx1250-strict", "gfx1250-strict", m) for m in modes]
            for parent, chip, mode in jobs:
                with self.subTest(path=directory / recipe, mode=mode, parent=parent):
                    raw = bytearray(260)
                    struct.pack_into("<Q", raw, 16, 256)
                    struct.pack_into("<H", raw, 56, 8 if gpu == "gfx950" else 0x408)
                    if mode != "malformed":
                        struct.pack_into("<I", raw, 256, 0xBF810000 if gpu == "gfx950" else 0xBFB00000)
                    image.write_bytes(raw)
                    env = dict(
                        os.environ,
                        SOURCE=str(ROOT),
                        DIRECTORY=str(directory),
                        RECIPE=recipe,
                        GOAL=goal,
                        VARIABLES=variables,
                        PROGRAM=program,
                        MODE=mode,
                        BINARY=str(image),
                        CHIP=chip,
                        LLVM=str(LLVM),
                    )
                    if mode == "execstack":
                        subprocess.run(
                            ["ld", "-z", "execstack", self.folder / "host.o", "-o", build / program], check=True
                        )
                    if mode == "readelf":
                        env["READELF"] = str(self.reader("readelf"))
                    for var in ("MAKEFLAGS", "MFLAGS", "MAKEOVERRIDES"):
                        env.pop(var, None)
                    result = subprocess.run(
                        ["make", parent, *skip, f"MAKE={self.submake}"],
                        cwd=self.folder,
                        env=env,
                        stdout=subprocess.PIPE,
                        stderr=subprocess.STDOUT,
                        text=True,
                        timeout=20,
                        check=False,
                    )
                    log = result.stdout
                    if mode == "empty":
                        self.assertIn("empty kernel list", log, log)
                    else:
                        self.assertIn("inspecting probe.bin", log, log)
                    if mode == "execstack":
                        self.assertIn("RW GNU_STACK", log, log)
                    if mode == "readelf":
                        self.assertIn("failed (3)", log, log)
                    if mode == "good":
                        self.assertIn("VERIFY PASS", log, log)
                    if mode == "malformed":
                        self.assertIn("VERIFY FAIL", log, log)
                    if mode in ("deceptive", "reassembly"):
                        self.assertIn("injected PASS", log, log)
                    if mode == "reassembly":
                        self.assertIn("VERIFY PASS", log, log)
                        self.assertIn("inspecting probe.bin with reasm_check.py", log, log)
                    self.assertEqual(result.returncode == 0, mode == "good", log)

    def reader(self, name):
        # Supply genuine output and then fail. Checking the text alone is unsound.
        path = self.folder / f"fail-{name}"
        path.write_text(f'#!/bin/sh\n{name} "$@" || exit 4\nexit 3\n')
        path.chmod(0o700)
        return path

    def test_symbol_audits(self):
        bad = self.folder / "forbidden.o"
        subprocess.run(["as", "-o", bad], input=b".globl entry\nentry: call kfd_forbidden\n", check=True)
        fail = self.reader("nm")
        flash = Path("arch/gfx1250/engines/dsv41_flash")
        for subdir in (Path("serving"), flash, flash / "e24a", flash / "e24b", flash / "loader"):
            where = self.folder / subdir
            (where / "build").mkdir(parents=True)
            makefile = where / "Makefile"
            shutil.copy(ROOT / subdir / "Makefile", makefile)
            if subdir.name == "serving":
                target = "verify-zero-libc"
                names = ["core.o", "tools.o", "plasm_openai_serve.o"]
                options = ["CORE_OBJS=core.o", "TOOL_OBJS=tools.o"]
            else:
                target = "nm_check" if subdir.name == "loader" else "sym-check"
                names = (
                    re.search(rf"^{target}: (.+)$", makefile.read_text(), re.MULTILINE)[1]
                    .replace("$(BUILD)", "build")
                    .split()
                )
                options = ["BUILD=build"]
            args = ["make", *options, *[f"--old-file={name}" for name in names], target]
            for name in names:
                shutil.copy(self.folder / "host.o", where / name)
            for i, name in enumerate(names):
                for fault in ("good", "forbidden", "reader"):
                    with self.subTest(target=where.name, name=name, fault=fault):
                        shutil.copy(bad if fault == "forbidden" else self.folder / "host.o", where / name)
                        env = {**os.environ, "NM": str(fail) if fault == "reader" else "nm"}
                        result = subprocess.run(args, cwd=where, env=env, capture_output=True, text=True, check=False)
                        log = result.stdout + result.stderr
                        self.assertEqual(result.returncode == 0, fault == "good", log)
                        if fault == "forbidden":
                            self.assertIn("kfd_forbidden", log, log)
                        if fault == "reader":
                            self.assertIn("failed (3)", log, log)
                if i == 0 and subdir.name == "serving":
                    self.submake.write_text('#!/bin/sh\nexec make "$@" -o all ' + " ".join(args[1:-1]) + "\n")
                    result = subprocess.run(
                        ["make", "verify-serving", f"MAKE={self.submake}", f"NM={fail}"],
                        cwd=self.folder,
                        capture_output=True,
                        text=True,
                        check=False,
                    )
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn("failed (3)", result.stderr, result.stderr)

    def test_reassembly_bytes(self):
        script = ROOT / "arch/gfx950/tests/qwen4/gemv/reasm_check.py"
        binary = self.folder / "input.bin"
        # Preserve the real disassembly and assembly. Inject a same-length byte
        # change after extraction, independent of LLVM's literal canonicalization.
        (self.folder / "llvm-mc").symlink_to(LLVM / "llvm-mc")
        objcopy = self.folder / "llvm-objcopy"
        objcopy.write_text(
            '#!/bin/sh\n"$REAL_OBJCOPY" "$@" || exit 1\nprintf x | dd of="${2#.text=}" conv=notrunc status=none\n'
        )
        objcopy.chmod(0o700)
        for code, tools, ok in [("000081bf", LLVM, True), ("", LLVM, False), ("000081bf", self.folder, False)]:
            binary.write_bytes(bytes(256) + bytes.fromhex(code))
            run = subprocess.run(
                [sys.executable, "-B", script, binary],
                env={
                    **os.environ,
                    "LLVM": str(tools),
                    "OBJDUMP": str(LLVM / "llvm-objdump"),
                    "REAL_OBJCOPY": str(LLVM / "llvm-objcopy"),
                },
                text=True,
                capture_output=True,
                check=False,
            )
            self.assertEqual(run.returncode == 0, ok, run.stdout + run.stderr)
            if tools == self.folder:
                self.assertIn("mismatch at byte 0", run.stdout)
