# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Run the verifier recipes through their real Make parents on tiny fixtures."""

import contextlib
import hashlib
import io
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from replay import LLVM, ROOT, assemble

sys.path.insert(0, str(ROOT / "toolchain/verify"))
import matrix

# (architecture, engine, Makefile, target, list variables, prebuilt host program)
RECIPES = (
    ("gfx1201", "dense", "Makefile", "verify", "KERNELS", "test_kernels"),
    ("gfx1201", "qwen4-dflash2", "Makefile", "verify", "KERNELS", "bench_dflash2"),
    ("gfx1201", "qwen4-dflash2", "Makefile_e2e", "verify", "Q4_KERNELS DF_KERNELS", "qwen4_dflash2_kfd"),
    ("gfx1201", "qwen4-exl3", "Makefile_exl3", "verify", "EXTRA_KERNELS EXL3_KERNELS", "qwen4_exl3_kfd"),
    ("gfx1250", "ergo/serve", "Makefile", "verify", "KERNEL_BINS REQUIRED_BINS", "ergo_serve_kfd"),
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

# The parent Makefile checks these objects directly after its recursive
# builds. Supply them even when the fixture selects just one submake.
PARENT_FRAMES = {
    "gfx1201": ("tests/hotswap/build/managed_copy.o", "tests/hotswap/build/managed_copy_vram.o"),
    "gfx1250": ("engines/ergo/build/ergo_main.o", "engines/glm53_flash/build/glm53_main.o"),
    "gfx950": (
        "bench/build/dispatch_bench.o",
        "tests/ktest/build/ktest.o",
        "engines/kimi_k3/build/kimi_k3_host.o",
        "engines/minimax_m31/build/minimax_host_gfx950.o",
    ),
}


def assemble_entry(path, misaligned=False):
    path.parent.mkdir(parents=True, exist_ok=True)
    entry = b".global _start\n_start: "
    if misaligned:
        entry += b"push %rax\n"
    subprocess.run(["as", "-o", path], input=entry + b"call helper\nud2\nhelper: ret\n", check=True)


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
for obj in $FRAMES; do set -- "$@" -o "build/$obj"; done
for var in $VARIABLES; do
    value=probe
    case "$var" in DSPARK_BINS|KERNEL_BINS|REQUIRED_BINS) value=build/probe.bin;; esac
    if [ "$var" = REQUIRED_BINS ]; then
        if [ "$MODE" = empty-required ]; then value=; fi
        if [ "$MODE" = missing-required ]; then value=build/missing.bin; fi
    elif [ "$MODE" = empty ]; then
        value=
    fi
    if [ "$MODE" = first ]; then value="first probe"; set -- "$@" -o build/first.bin; fi
    set -- "$@" "$var=$value"
done
exec make "$@" ARCH="$CHIP" OBJDUMP="$LLVM/llvm-objdump"
"""

PRODUCER = """import os, sys
from pathlib import Path
tool = Path(__file__).name
mode = os.environ["MODE"]
image = Path(sys.argv[-1]).resolve()
expected = Path(os.environ["BINARY"])
if mode == "first" and image == expected.with_name("first.bin") and tool == "rdna.py":
    print("first kernel failed")
    sys.exit(3)
assert image == expected
print("inspecting probe.bin with", tool, file=sys.stderr, flush=True)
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
        for tool in ("host_elf.py", "x86_stack.py", "x86_call_clobber.py"):
            shutil.copy(ROOT / "toolchain/verify" / tool, self.tools)
        self.exe = self.folder / "program"
        subprocess.run(["as", "-o", self.folder / "host.o"], input=b".global _start\n_start: ret\n", check=True)
        subprocess.run(["ld", "-z", "noexecstack", self.folder / "host.o", "-o", self.exe], check=True)

    def test_frame_companions(self):
        # Ask Make what the standalone checks would build when the entry
        # objects exist but the object containing the abort routine is absent.
        for chip in ("1201", "950", "942", "90a"):
            qwen = chip == "1201"
            port = self.folder / "arch" / f"gfx{chip}"
            folder = port / "engines" / ("qwen4" if qwen else "glm53_flash")
            (folder / "build").mkdir(parents=True)
            (port / "runtime").mkdir()
            for name in ("kfd.asm", "kfd_consts.inc"):
                (port / "runtime" / name).touch()
            shutil.copy(ROOT / folder.relative_to(self.folder) / "Makefile", folder)
            entries = ("main", "main_serve", "main_cb") if qwen else (f"glm53_main_{chip}",)
            args = [arg for entry in entries for arg in ("-o", f"build/{entry}.o")]
            if qwen:
                args.append(f"Q4CTX={ROOT / 'arch/gfx1151/engines/qwen4ctx'}")
                for name in ("prefill_qwen4.asm", "prefill_qwen4.inc", "qwen4_consts.inc", "qwen4_ctx.inc"):
                    (folder / name).touch()
            goal = "verify-frames" if qwen else "verify-isa"
            with self.subTest(chip=chip):
                plan = subprocess.check_output(["make", "-n", *args, goal, "ALL_BINS="], cwd=folder, text=True)
                self.assertIn("-o build/kfd.o", plan)
                compile_at = plan.index("-o build/kfd.o")
                self.assertLess(compile_at, plan.index("x86_stack.py"))
                if qwen:
                    check = plan.index("x86_stack.py --qwen4-prefill build/prefill_qwen4.o build/prefill_qwen4_cb.o")
                    for obj in ("prefill_qwen4.o", "prefill_qwen4_cb.o"):
                        self.assertLess(plan.index(f"-o build/{obj}"), check)
                    dense = subprocess.check_output(["make", "-n", *args, "PF=0", goal], cwd=folder, text=True)
                    self.assertIn("x86_stack.py", dense)
                    self.assertNotIn("prefill_qwen4", dense)

    def test_suite_results(self):
        singles = "PLAN_OK COMPRESSION_OK KV_XFER_OK ENGINE_L0_DRY_OK CONF_SCHED_OK FIT_STS_OK SERVE_OK "
        lines = (singles + "OFFLOAD_OK GEMM_EPI_CPU_OK WMMA_SCALE_VGPR_OK TOP_EXCHANGE_BIG_OK BIG_BUILD_OK").split()
        lines += ["DRAFT_KARGS_OK", "E3_INDEX_OK", "RESUME_OK", "TEXT_DISTINCT_OK", "TEXT_WINDOW_OK"]
        lines += ["INDEX_TILES_OK", "KVMEM_OK"] * 2
        lines += ["INDEX_PLAN_OK"] * 2 + ["KARGS_OK"] * 6 + ["ENGINE_OK"] * 3 + ["ENGINE_TEXT_OK"] * 3 + ["HTTP_OK"] * 4
        matrix.check_suite(lines + ["", "unrelated PASS"])
        for i, marker in enumerate(lines):
            with self.subTest(marker=marker), self.assertRaisesRegex(ValueError, "missing DSV4.1"):
                matrix.check_suite(lines[:i] + [marker + "_OLD"] + lines[i + 1 :])

    def test_matrix_inputs(self):
        root = self.folder.resolve()
        make = root / "Makefile"
        make.write_text("original")
        build = root / "export"
        build.mkdir()
        copy = build / "Makefile"
        shutil.copy(make, copy)
        with (
            patch.object(matrix, "ROOT", root),
            patch.object(subprocess, "check_output", return_value=b"Makefile\0"),
        ):
            inputs = matrix.tracked()
            self.assertEqual(inputs, {Path("Makefile"): matrix.digest(make)})
            with self.assertRaisesRegex(ValueError, "no images"):
                matrix.inventory(build, "fixture", inputs)
            out = build / "kernel.bin"
            out.write_bytes(b"code")
            with contextlib.redirect_stdout(io.StringIO()) as recorded:
                matrix.inventory(build, "fixture", inputs)
            self.assertIn(f"artifact fixture {matrix.digest(out)} kernel.bin", recorded.getvalue())
            copy.write_text("changed")
            with self.assertRaisesRegex(ValueError, "changed Makefile"):
                matrix.inventory(build, "fixture", inputs)
            backup = root / "original"
            make.rename(backup)
            backup.write_text("original")
            make.symlink_to(backup)
            copy.unlink()
            copy.symlink_to(backup)
            with self.assertRaisesRegex(ValueError, "linked source"):
                matrix.tracked()
            with self.assertRaisesRegex(ValueError, "changed Makefile"):
                matrix.inventory(build, "fixture", inputs)

    def test_matrix_rehash(self):
        root = self.folder.resolve()
        make = root / "Makefile"
        make.write_text("original")
        for name in ("llvm-objdump", "llvm-mc"):
            (root / name).write_bytes(b"fixture")

        def build(folder, group, *_):
            self.assertEqual(group, "standard")
            self.assertNotEqual(folder, root)
            self.assertEqual((folder / "Makefile").read_text(), "original")
            (folder / "result.EFI").write_bytes(b"code")
            if change:
                make.write_text("changed")

        env = {"LLVM": str(root), "LLVM_NEXT": str(root)}
        with (
            patch.object(matrix, "ROOT", root),
            patch.object(matrix, "build", build),
            patch.object(subprocess, "check_output", return_value=b"Makefile\0"),
            patch.object(sys, "argv", ["matrix.py", "--group", "standard"]),
            patch.dict(os.environ, env),
            contextlib.redirect_stdout(io.StringIO()),
        ):
            change = False
            matrix.main()
            change = True
            with self.assertRaisesRegex(ValueError, "tracked inputs changed"):
                matrix.main()

    def test_offload_regeneration(self):
        root = Path("arch/gfx1250")
        src = root / "engines/dsv41_flash/host/offload"
        d = self.folder / src
        d.mkdir(parents=True)
        asm = "k_dsv41_seg_copy.asm"
        blob = "k_dsv41_seg_copy.bin"
        inputs = {
            "dsv41_seg_copy.cpp": "1ecd5b0d18d757ec608e9ff94f7253d868cedf1587f16e9e94b5ce7f11d9c0aa",
            "dsv41_seg_copy.h": "e42cf43edca9e626cb5521e71d4b817bf43261bac43723edfa63ffa93b5a3ce4",
        }
        for name in (*inputs, "Makefile", "header.txt", asm):
            shutil.copy(ROOT / src / name, d)
        for name, expected in inputs.items():
            self.assertEqual(hashlib.sha256((d / name).read_bytes()).hexdigest(), expected, name)
        subprocess.run(["make", "blob"], cwd=d, check=True, capture_output=True)
        data = (d / blob).read_bytes()
        self.assertEqual(len(data), 1144)
        self.assertEqual(
            hashlib.sha256(data).hexdigest(), "51f03d8221cfe9c2bc53a2dd17e03d0d7acf3a4e9286e48bbea72705292889c1"
        )
        # A stale deployed binary must neither decide the result nor be replaced.
        (d / blob).write_bytes(b"stale")
        original = (d / asm).read_bytes()
        (d / "trial").write_bytes(data)
        converter = self.folder / root / "tools/co2plasm.py"
        converter.parent.mkdir()
        converter.write_text(
            "import sys\nfrom pathlib import Path\n"
            "assert '--verify' in sys.argv\n"
            "assert sys.argv[2] == 'k_dsv41_seg_copy'\n"
            "out = Path(sys.argv[3])\n"
            "out.write_text('; trial assembly')\n"
            "data = Path(sys.argv[1]).read_bytes()\n"
            "Path(sys.argv[sys.argv.index('--blob') + 1]).write_bytes(data)\n"
            "sys.exit(3 if Path('fail').exists() else 0)\n"
        )
        compiler = d / "compiler"
        compiler.write_text(
            '#!/bin/sh\nwhile [ "$1" != -o ]; do [ "$#" -gt 1 ] || exit 1; shift; done\ncp trial "$2"\n'
        )
        compiler.chmod(0o700)
        for name in ("match", "descriptor", "code", "failed"):
            with self.subTest(name=name):
                trial = bytearray(data)
                if name in ("descriptor", "code"):
                    trial[0 if name == "descriptor" else 256] ^= 1
                if name == "failed":
                    (d / "fail").touch()
                (d / "trial").write_bytes(trial)
                result = subprocess.run(
                    ["make", "regen", "CLANG=./compiler"], cwd=d, capture_output=True, timeout=15, check=False
                )
                self.assertEqual(result.returncode == 0, name == "match", result.stdout + result.stderr)
                self.assertEqual((d / asm).read_bytes(), original)
                self.assertEqual((d / blob).read_bytes(), b"stale")
        self.assertEqual(len(list((d / "build").glob("regen.*/seg_copy.co"))), 4)

    def test_matrix_server(self):
        server = self.folder.resolve() / "server"
        server.write_text(
            "#!/bin/sh\n"
            'if [ "$2" = 0 ]; then\n'
            '    echo "server: --model, --lut, --blobs required" >&2\n'
            "else\n"
            '    echo "server: --par-enqueue requires the dry server with fake KFD" >&2\n'
            "fi\n"
            'if [ "$2" = "$BAD" ]; then exit 0; fi\n'
            "exit 2\n"
        )
        server.chmod(0o700)
        with contextlib.redirect_stdout(io.StringIO()):
            matrix.check_server(server, {})
            for value in ("0", "1", "2"):
                with self.subTest(value=value), self.assertRaisesRegex(ValueError, f"enqueue {value} gave 0"):
                    matrix.check_server(server, {"BAD": value})

    def test_matrix_environment(self):
        source = dict.fromkeys(("B", "PORT", "WORK", "KBIN", "NOLINK", "MAKEFLAGS", "PF", "BUILD"), "/outside")
        source["CC"] = "gcc-14"
        source["PLASM_CPU_MARCH"] = "znver4"
        self.assertEqual(matrix.build_environment(source), {"CC": "gcc-14", "PLASM_CPU_MARCH": "znver4"})

    def test_indexer_tools(self):
        # Capture the matrix commands up to the CPU suite, then expand the real blob recipes.
        def capture(command, **kwargs):
            if command[-1] == "test":
                raise StopIteration

        with (
            patch.object(subprocess, "run", side_effect=capture) as run,
            contextlib.redirect_stdout(io.StringIO()),
            self.assertRaises(StopIteration),
        ):
            matrix.build(self.folder, "dsv41", {}, "/rocm", "/next", self.folder)
        commands = [call.args[0] for call in run.call_args_list]
        opts = next(cmd for cmd in commands if cmd[-1] == "blobs")
        self.assertIn("H32_MC=/next/llvm-mc", opts)
        flags = [arg for arg in opts if "=" in arg]
        plan = subprocess.check_output(
            ["make", "-nB", "-f", "MqaIndexer.mk", "mqa-indexer", "indexer-topk", *flags],
            cwd=ROOT / matrix.DSV.parent,
            text=True,
        )
        self.assertRegex(plan, r"/next/llvm-mc .*kernels/k_dsv41_mqa_indexer\.s")
        self.assertIn("mqa_indexer.asm --objdump /next/llvm-objdump", plan)
        self.assertIn("/rocm/clang++ ", plan)
        self.assertRegex(plan, r"/rocm/llvm-mc .*mqa/k_dsv41_indexer_topk\.s")
        self.assertIn("--count 9 --objdump /rocm/llvm-objdump", plan)
        self.assertEqual(plan.count("--verify"), 2)
        decoded = [cmd for cmd in commands if "toolchain/verify/amdgpu.py" in cmd]
        self.assertCountEqual(
            [Path(cmd[-1]).name for cmd in decoded],
            ["k_dsv41_seg_copy.bin", "k_dsv41_mqa_indexer.bin", "k_dsv41_indexer_topk.bin"],
        )
        for cmd in decoded:
            self.assertIn("/next/llvm-objdump", cmd)

    def test_translation_results(self):
        lists = self.folder / "translate/lists"
        lists.mkdir(parents=True)
        isa = self.folder / "build/isa"
        (isa / "bin").mkdir(parents=True)
        for name in ("mtp3", "other"):
            (lists / f"qwen4_{name}.txt").write_text(f"# list\nqwen4\tqwen4/kernels/k_{name}.asm\n")
            (isa / f"bin/k_{name}.bin").write_bytes(bytes(256) + b"code")
        status = isa / "status.tsv"
        ok = "qwen4\tk_mtp3\tOK\t-\tcensus-bytes-equal\nqwen4\tk_other\tOK\t-\tcensus-bytes-equal\n"
        for damaged in (
            ok.splitlines()[0],
            ok.replace("OK", "FAIL"),
            ok.replace("k_mtp3", "k_other"),
            ok.replace("equal", "DIFFER"),
        ):
            status.write_text(damaged)
            with self.assertRaisesRegex(ValueError, "translation"):
                matrix.check_translations(self.folder, count=2)
        status.write_text(ok)
        matrix.check_translations(self.folder, count=2)
        (isa / "bin/k_other.bin").write_bytes(bytes(512))
        with self.assertRaisesRegex(ValueError, "empty code"):
            matrix.check_translations(self.folder, count=2)

    def test_census_conditionals(self):
        src = self.folder / "conditions.asm"
        src.write_text(
            """bits 64
%define ENABLED 0
%ifdef ENABLED
%ifndef OTHER
db 1
%else
db 9
%endif
%endif
%assign INDEX 0
%rep 4
%if INDEX == 0
db 2
%elif INDEX == 1
db 3
%elif INDEX == 2
db 4
%else
db 5
%endif
%assign INDEX INDEX + 1
%endrep
%ifdef INDEX
db 6
%endif
"""
        )
        reference = assemble(self.folder, src, flat=True)
        self.assertEqual(reference.read_bytes(), bytes(range(1, 7)))
        lite = ROOT / "arch/gfx1151/translate/nasm_lite.py"
        output = self.folder / "census.bin"
        subprocess.run([sys.executable, "-I", lite, src, self.folder, "--bin", output], check=True, timeout=10)
        self.assertEqual(output.read_bytes(), reference.read_bytes())

    def test_translation_inputs(self):
        qwen = self.folder / "build/engine/qwen4"
        muse = self.folder / "build/engine_mg/muse_glimmer/build"
        src = self.folder / "engines"
        isa = self.folder / "build/isa_mg/bin"
        for directory in (qwen / "build", muse, isa, src / "qwen4", src / "muse_glimmer"):
            directory.mkdir(parents=True)
        for ext in ("asm", "inc"):
            for root in (qwen, src / "qwen4"):
                (root / f"prefill_qwen4.{ext}").write_text(ext)
        (qwen / "build/prefill_qwen4.o").write_bytes(b"object")
        for i in range(12):
            (src / f"muse_glimmer/k_{i}.s").touch()
            (muse / f"k_{i}.bin").write_bytes(bytes(256) + b"code")
        for root in (muse, isa):
            (root / "translated.bin").write_bytes(b"expected")
        matrix.check_overlays(self.folder)
        for path, message in (
            (qwen / "prefill_qwen4.inc", "wrong prefill source"),
            (qwen / "build/prefill_qwen4.o", "empty prefill object"),
            (muse / "translated.bin", "wrong Muse input"),
            (muse / "k_0.bin", "empty native kernel"),
        ):
            original = path.read_bytes()
            path.write_bytes(b"")
            with self.subTest(path=path), self.assertRaisesRegex(ValueError, message):
                matrix.check_overlays(self.folder)
            path.write_bytes(original)

    def test_verifier_status(self):
        exercised = set()
        for gpu, engine, recipe, goal, variables, program in RECIPES:
            directory = Path("arch") / gpu / "engines" / engine
            build = self.folder / directory / "build"
            build.mkdir(parents=True, exist_ok=True)
            shutil.copy(ROOT / directory / recipe, build.parent)
            image = build / "probe.bin"
            unrelated = [
                f"verify-gfx{target}"
                for target in ("950", "90a", "942", "1201", "1030", "1250", "1151", "1100", "1103")
            ]
            unrelated.remove(f"verify-{gpu}")
            skip = [f"--old-file={item}" for item in (*unrelated, "verify-serving", "verify-baremetal")]
            modes = ["good", "malformed", "deceptive", "empty"]
            if engine == "ergo/serve":
                modes.extend(["empty-required", "missing-required"])
            if gpu == "gfx1201" and engine == "dense":
                modes.extend(["readelf", "execstack"])
            frames = {
                "ergo_serve_kfd": ["ergo_serve_main.o"],
                "kimi_k3_kfd": ["kimi_k3_main.o"],
                "muse_spark_kfd": ["muse_main.o"],
                "test_dflash2_bench": ["test_dflash2_bench.o"],
                "qwen4_kfd": ["main.o"],
                "test_kernels": ["test_kernels.o"],
                "bench_dflash2": ["bench_dflash2.o"],
                "qwen4_dflash2_kfd": ["dflash2_main.o", "dflash2_main_cpu.o"],
                "qwen4_exl3_kfd": [
                    f"exl3{precision}_main{drafter}.o"
                    for precision in ("", "_int8", "_int8_b16")
                    for drafter in ("", "_cpu")
                ],
            }.get(program, [])
            modes.extend("misaligned-" + obj for obj in frames)
            if gpu not in exercised:
                modes.extend("misaligned-" + obj for obj in PARENT_FRAMES[gpu])
                exercised.add(gpu)
            if recipe == "Makefile.dflash":
                modes.extend(["reassembly", "first"])
            jobs = [("all", gpu, mode) for mode in modes]
            if gpu == "gfx1250":
                jobs += [("verify-gfx1250-strict", "gfx1250-strict", m) for m in modes]
            for parent, chip, mode in jobs:
                with self.subTest(path=directory / recipe, mode=mode, parent=parent):
                    if program:
                        shutil.copy(self.exe, build / program)
                    raw = bytearray(260)
                    struct.pack_into("<Q", raw, 16, 256)
                    struct.pack_into("<H", raw, 56, 8 if gpu == "gfx950" else 0x408)
                    if mode != "malformed":
                        struct.pack_into("<I", raw, 256, 0xBF810000 if gpu == "gfx950" else 0xBFB00000)
                    image.write_bytes(raw)
                    if mode == "first":
                        (build / "first.bin").write_bytes(raw)
                    env = dict(
                        os.environ,
                        SOURCE=str(ROOT),
                        DIRECTORY=str(directory),
                        RECIPE=recipe,
                        GOAL=goal,
                        VARIABLES=variables,
                        PROGRAM=program,
                        FRAMES=" ".join(frames),
                        MODE=mode,
                        BINARY=str(image),
                        CHIP=chip,
                        LLVM=str(LLVM),
                    )
                    for obj in frames:
                        assemble_entry(build / obj, mode == "misaligned-" + obj)
                    for obj in PARENT_FRAMES[gpu]:
                        assemble_entry(self.folder / "arch" / gpu / obj, mode == "misaligned-" + obj)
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
                    elif mode == "empty-required":
                        self.assertIn("empty required kernel list", log, log)
                    elif mode == "missing-required":
                        self.assertIn("MISSING KERNEL (engine init will fail): build/missing.bin", log, log)
                    elif mode == "first":
                        self.assertIn("first kernel failed", log, log)
                        self.assertNotIn("inspecting probe.bin", log, log)
                    else:
                        self.assertIn("inspecting probe.bin", log, log)
                    if mode == "execstack":
                        self.assertIn("RW GNU_STACK", log, log)
                    if mode == "readelf":
                        self.assertIn("failed (3)", log, log)
                    if mode == "good":
                        self.assertIn("VERIFY PASS", log, log)
                    if mode.startswith("misaligned-"):
                        self.assertIn("misaligned call", log, log)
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

    def test_krun_stack(self):
        build = self.folder / "krun"
        result = subprocess.run(
            ["make", "-C", ROOT / "arch/gfx1250/engines/ergo/tep4", f"BUILD={build}", "krun"],
            check=False,
            capture_output=True,
            text=True,
            timeout=30,
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        sections = subprocess.check_output(["readelf", "-SW", build / "kfd_mgpu.o"], text=True, timeout=5)
        self.assertIn(".note.GNU-stack ", sections)
        headers = subprocess.check_output(["readelf", "-lW", build / "krun"], text=True, timeout=5)
        self.assertEqual([line.split()[6] for line in headers.splitlines() if "GNU_STACK" in line], ["RW"])

    def test_dsv41_producer(self):
        # Compile the normal engine with inert KFD calls. A missing engine
        # must still fail preparation without dereferencing a null pointer.
        flash = Path("arch/gfx1250/engines/dsv41_flash")
        dst = self.folder / flash
        # Copy only sources needed by the host planner, keeping its path
        # to the ELF checker. Build products and weights stay outside.
        shutil.copy(ROOT / "toolchain/verify/host_elf.py", self.tools)
        for part in (
            "",
            "host/plan",
            "host/engine",
            "host/gemm_src",
            "host/offload",
            "hc/hc_src",
            "e24a",
            "e24b",
            "kernels",
        ):
            (dst / part).mkdir(parents=True, exist_ok=True)
            for path in (ROOT / flash / part).iterdir():
                if path.suffix in (".c", ".h", ".inc") or path.name in ("Makefile", "nm_clean.sh"):
                    shutil.copy(path, dst / part)
        engine = dst / "host/engine"
        subprocess.run(["make", "-C", dst / "host/plan", "plan_all.o"], check=True, timeout=60)
        probe = self.folder / "producer.c"
        probe.write_text(
            """
#include "dsv41_engine.h"
#include <assert.h>
#include <string.h>
int main(void) {
    static Dsv41Engine engine;
    const char *why = 0;
    assert(dsv41_engine_step(NULL, 1, NULL) == -1);
    assert(dsv41_engine_step(&engine, 1, &why) == -1);
    assert(!strcmp(why, "engine not initialized"));
    engine.par_enqueue = 1;
#ifdef FAKE_KFD
    assert(dsv41_engine_step(&engine, 1, &why) == -1);
    assert(!strcmp(why, "engine not initialized"));
#else
    assert(dsv41_engine_step(&engine, 1, &why) == -14);
    assert(!strcmp(why, "parallel enqueue requires fake KFD"));
    engine.par_enqueue = -1;
    assert(dsv41_engine_step_range(&engine, 1, 0, 1, NULL) == -14);
#endif
}
"""
        )
        for flags in ([], ["-DFAKE_KFD"]):
            exe = self.folder / "producer"
            subprocess.run(
                [
                    "cc",
                    "-std=c11",
                    "-O2",
                    "-I.",
                    "-I../plan",
                    "-I../../e24a",
                    "-I../../kernels",
                    "-I../..",
                    *flags,
                    probe,
                    "dsv41_engine.c",
                    "fake_kfd.c",
                    "../plan/plan_all.o",
                    "-lm",
                    "-lpthread",
                    "-o",
                    exe,
                ],
                cwd=engine,
                check=True,
                timeout=60,
            )
            subprocess.run([exe], check=True, timeout=5)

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

    def test_gfx1250_decoder(self):
        # Inspect each recursive invocation. A different LLVM must not
        # override an explicit decoder on either the normal or strict path.
        self.submake.write_text(
            '#!/bin/sh\nif [ "$1" = verify-gfx1250 ]; then exec make "$@"; fi\nprintf "%s\\n" "$*"\n'
        )
        for obj in PARENT_FRAMES["gfx1250"]:
            assemble_entry(self.folder / "arch/gfx1250" / obj)
        for target in ("verify-gfx1250", "verify-gfx1250-strict"):
            output = subprocess.check_output(
                ["make", target, "-o", "verify-serving", f"MAKE={self.submake}", "LLVM=/absent", "OBJDUMP=/selected"],
                cwd=self.folder,
                text=True,
            )
            for path in ("tests/smoke", "engines/muse_spark", "engines/muse_spark/dflash2"):
                prefix = f"-C arch/gfx1250/{path} "
                calls = [line for line in output.splitlines() if line.startswith(prefix)]
                self.assertEqual(len(calls), 1, output)
                self.assertEqual([a for a in calls[0].split() if a.startswith("OBJDUMP=")], ["OBJDUMP=/selected"])

    def test_reassembly_bytes(self):
        script = ROOT / "arch/gfx950/tests/qwen4/gemv/reasm_check.py"
        binary = self.folder / "input.bin"
        # Keep LLVM disassembly and assembly intact. Change the extracted
        # bytes to exercise both ends of the stream and both size errors.
        (self.folder / "llvm-mc").symlink_to(LLVM / "llvm-mc")
        objcopy = self.folder / "llvm-objcopy"
        objcopy.write_text(
            """#!/bin/sh
set -eu
"$REAL_OBJCOPY" "$@"
out=${2#.text=}
case "$FAULT" in
    first) printf x | dd of="$out" conv=notrunc status=none ;;
    pair|reverse)
        if [ -f "$LLVM/$FAULT" ]; then position=reverse; else position=pair; fi
        touch "$LLVM/$FAULT"
        if [ "$position" = "$FAULT" ]; then printf x | dd of="$out" conv=notrunc status=none; fi ;;
    last) printf x | dd of="$out" bs=1 seek=3 conv=notrunc status=none ;;
    short) truncate -s 3 "$out" ;;
    long) printf x >> "$out" ;;
esac
"""
        )
        objcopy.chmod(0o700)
        for fault, offset, size in (
            ("good", None, 4),
            ("empty", None, 0),
            ("first", 0, 4),
            ("pair", 0, 4),
            ("reverse", 0, 4),
            ("last", 3, 4),
            ("short", 3, 3),
            ("long", 4, 5),
        ):
            with self.subTest(fault=fault):
                binary.write_bytes(bytes(256) + (b"" if fault == "empty" else bytes.fromhex("000081bf")))
                inputs = [binary]
                if fault in ("pair", "reverse"):
                    second = self.folder / "second.bin"
                    second.write_bytes(binary.read_bytes())
                    inputs.append(second)
                run = subprocess.run(
                    [sys.executable, "-B", script, *inputs],
                    env={
                        **os.environ,
                        "LLVM": str(self.folder),
                        "OBJDUMP": str(LLVM / "llvm-objdump"),
                        "REAL_OBJCOPY": str(LLVM / "llvm-objcopy"),
                        "FAULT": fault,
                    },
                    text=True,
                    capture_output=True,
                    check=False,
                )
                self.assertEqual(run.returncode, int(fault != "good"), run.stdout + run.stderr)
                if fault == "good":
                    self.assertIn("1 instructions, 4 bytes match", run.stdout)
                elif fault == "empty":
                    self.assertIn("invalid or incomplete gfx950 listing", run.stderr)
                else:
                    self.assertIn(f"mismatch at byte {offset}, original 4 bytes, assembled {size}", run.stdout)
                    if fault in ("pair", "reverse"):
                        bad, good = inputs if fault == "pair" else reversed(inputs)
                        self.assertIn(f"{bad.name}: mismatch", run.stdout)
                        self.assertIn(f"{good.name}: reassembled 1 instructions, 4 bytes match", run.stdout)

    def test_host_elf(self):
        def obj(name, body):
            path = self.folder / f"{name}.o"
            subprocess.run(["as", "-o", path], input=(body + "\n").encode(), check=True)
            return path

        def inspect(message, *args, nm="nm"):
            run = subprocess.run(
                [sys.executable, self.tools / "host_elf.py", *args],
                env={**os.environ, "NM": str(nm)},
                text=True,
                capture_output=True,
                check=False,
            )
            self.assertEqual(run.returncode, int(bool(message)), run.stderr)
            if message:
                self.assertIn(message, run.stderr)

        provider = obj("export", ".globl IO_read\nIO_read: ret")
        local = obj("local", "IO_read: ret")
        weak = obj("weak", ".weak IO_read\ncall IO_read")
        imported = obj("import", "call IO_read")
        for src in (weak, imported):
            with self.subTest(obj=src):
                inspect("", "--allow", "IO_read", src)
                inspect("IO_read", "--allow", "IO", src)
                inspect("IO_read", "--deny", "io_", src)
                inspect("", "--freestanding", src, provider)
                inspect("IO_read", "--freestanding", src, local)

        reader = self.folder / "symbols"
        reader.write_text("#!/bin/sh\nexit 0\n")
        reader.chmod(0o700)
        inspect("failed (0)", "--deny", "io_", imported, nm=reader)
        for row in ("IO_read", "IO_read BAD", "IO_read ?"):
            with self.subTest(row=row):
                reader.write_text(f"#!/bin/sh\necho 'known T 0 1'\necho '{row}'\n")
                inspect("malformed symbol table", "--deny", "io_", imported, nm=reader)

        def program_headers(path):
            raw = bytearray(path.read_bytes())
            ph = struct.unpack_from("<Q", raw, 32)[0]
            size, count = struct.unpack_from("<HH", raw, 54)
            offsets = range(ph, ph + size * count, size)
            return raw, offsets, {struct.unpack_from("<I", raw, off)[0]: off for off in offsets}

        inspect("", "--static", self.exe)
        dynamic = self.folder / "dynamic"
        subprocess.run(["gcc", "-x", "c", "-", "-o", dynamic], input=b"int main(void) {return 0;}\n", check=True)
        inspect("expected a static executable", "--static", dynamic)

        # The linked executable has both tags. Neutralize each in turn
        # so that omitting either exclusion is independently detectable.
        damaged = self.folder / "bad"
        raw, _, headers = program_headers(dynamic)
        for tag in (2, 3):  # PT_DYNAMIC, PT_INTERP
            copy = raw.copy()
            struct.pack_into("<I", copy, headers[tag], 0)
            damaged.write_bytes(copy)
            inspect("expected a static executable", "--static", damaged)

        pie = self.folder / "static-pie"
        subprocess.run(
            ["ld", "-pie", "--no-dynamic-linker", "-z", "noexecstack", self.folder / "host.o", "-o", pie], check=True
        )
        _, _, tags = program_headers(pie)
        self.assertIn(2, tags)
        self.assertNotIn(3, tags)
        inspect("expected a static executable", "--static", pie)

        # Alter the program headers without executing the damaged ELF.
        raw, offsets, headers = program_headers(self.exe)
        copy = raw.copy()
        for offset in offsets:
            if struct.unpack_from("<I", raw, offset)[0] == 1:
                struct.pack_into("<I", copy, offset, 0)
        damaged.write_bytes(copy)
        inspect("expected a static executable", "--static", damaged)

        for offset, value, reason in [
            (headers[0x6474E551], 0, "RW GNU_STACK"),
            (headers[1] + 4, 7, "writable executable"),
        ]:
            copy = raw.copy()
            struct.pack_into("<I", copy, offset, value)
            damaged.write_bytes(copy)
            inspect(reason, "--static", damaged)

    def test_cdna_checks(self):
        # v_dot4_i32_i8 v0,v1,v2,v0 then a read of v0 with zero, two or three wait states.
        dot = bytes.fromhex("0040a8d3 0105021c")
        read = bytes.fromhex("0003067e")
        end = bytes.fromhex("000081bf")
        branch = bytes.fromhex("000082bf")
        binary = self.folder / "code.bin"
        decoder = self.folder / "partial"
        decoder.write_text("#!/bin/sh\necho 's_endpgm // 000000000000: BF810000'\n")
        decoder.chmod(0o700)
        padding = self.folder / "padding"
        padding.write_text(decoder.read_text() + "echo 'v_illegal // 000000000004: 00000000'\n")
        padding.chmod(0o700)
        for arch in ("gfx90a", "gfx942", "gfx950"):
            folder = ROOT / f"arch/{arch}/tests/qwen4/gemv"

            def check(tool, code, status, message, objdump=LLVM / "llvm-objdump", folder=folder):
                binary.write_bytes(bytes(256) + code)
                run = subprocess.run(
                    [sys.executable, folder / tool, binary],
                    env={**os.environ, "OBJDUMP": str(objdump), "LLVM": str(LLVM)},
                    text=True,
                    capture_output=True,
                    check=False,
                    timeout=10,
                )
                output = run.stdout + run.stderr
                self.assertEqual(run.returncode, status, output)
                self.assertIn(message, output)

            with self.subTest(arch=arch):
                check("reasm_check.py", branch + end, 0, "8 bytes match")
                for tool in ("reasm_check.py", "dot_haz_check.py"):
                    check(tool, branch + end, 1, f"incomplete {arch} listing", decoder)
                    check(tool, end + bytes(4), 1, f"incomplete {arch} listing", padding)
                check("dot_haz_check.py", end, 1, "no v_dot4 instructions")
                check("dot_haz_check.py", dot + read + end, 1, "after 0 wait states")
                check("dot_haz_check.py", dot + bytes.fromhex("010080bf") + read + end, 1, "after 2 wait states")
                check("dot_haz_check.py", dot + bytes.fromhex("020080bf") + read + end, 0, "0 dot hazards")
