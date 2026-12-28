# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Run the build matrix on isolated copies of the tracked working files."""

import argparse
import hashlib
import os
import shutil
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DSV = Path("arch/gfx1250/engines/dsv41_flash/host")
GROUPS = ("standard", "strict", "translations", "dsv41")


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def tracked():
    # A runner may mount the checkout into the container under a different UID.
    command = ["git", "-c", f"safe.directory={ROOT}", "ls-files", "--cached", "-z"]
    raw = subprocess.check_output(command, cwd=ROOT)
    files = [Path(os.fsdecode(name)) for name in raw.split(b"\0") if name]
    if Path("Makefile") not in files or len(files) != len(set(files)):
        raise ValueError("missing root Makefile or unmerged files")
    result = {}
    for name in files:
        p = ROOT / name
        if not p.is_file() or p.resolve() != p:
            raise ValueError(f"missing or linked source {name}")
        result[name] = digest(p)
    return result


def inventory(folder, group, inputs):
    for name, expected in inputs.items():
        path = folder / name
        if path.resolve() != path or digest(path) != expected:
            raise ValueError(f"{group} changed {name}")
    count = 0
    for path in sorted(folder.rglob("*")):
        if path.is_symlink() or not path.is_file() or path.relative_to(folder) in inputs:
            continue
        if path.suffix.lower() in {".efi", ".bin", ".kbn", ".rcpt", ".u32"} or os.access(path, os.X_OK):
            print(f"artifact {group} {digest(path)} {path.relative_to(folder)}")
            count += 1
    if not count:
        raise ValueError(f"{group} produced no images")
    print(f"{group} passed with {count} recorded files", flush=True)


def check_suite(lines):
    # "make test" has multiple submakes. A lost recipe can otherwise look
    # like success even in a fresh directory with the binary present.
    expected = Counter(
        {
            name: 1
            for name in (
                "PLAN_OK",
                "COMPRESSION_OK",
                "KV_XFER_OK",
                "ENGINE_L0_DRY_OK",
                "CONF_SCHED_OK",
                "FIT_STS_OK",
                "SERVE_OK",
                "OFFLOAD_OK",
                "GEMM_EPI_CPU_OK",
                "WMMA_SCALE_VGPR_OK",
                "TOP_EXCHANGE_BIG_OK",
                "BIG_BUILD_OK",
                "DRAFT_KARGS_OK",
                "E3_INDEX_OK",
                "RESUME_OK",
                "TEXT_DISTINCT_OK",
                "TEXT_WINDOW_OK",
            )
        }
    )
    expected.update(INDEX_TILES_OK=2, KVMEM_OK=2, INDEX_PLAN_OK=2, KARGS_OK=6, ENGINE_OK=3, ENGINE_TEXT_OK=3, HTTP_OK=4)
    observed = Counter(line.split()[0] for line in lines if line.strip())
    missing = expected - observed
    if missing:
        raise ValueError(f"missing DSV4.1 results {dict(missing)}")


def check_translations(chip, names=("qwen4_mtp3", "qwen4_other"), output="isa", count=99):
    expected = []
    for name in names:
        for row in (chip / f"translate/lists/{name}.txt").read_text().splitlines():
            if row.strip() and not row.startswith("#"):
                engine, path = row.split("\t")
                expected.append((engine, Path(path).stem))
    isa = chip / "build" / output
    status = (isa / "status.tsv").read_text().splitlines()
    rows = [f"{engine}\t{name}\tOK\t-\tcensus-bytes-equal" for engine, name in expected]
    if len(expected) != count or len({name for _, name in expected}) != count or status != rows:
        raise ValueError(f"missing or unsuccessful translation or census mismatch in {chip.name}/{output}")
    for _, name in expected:
        if not any((isa / f"bin/{name}.bin").read_bytes()[256:]):
            raise ValueError(f"empty code for {chip.name} {name}")


def check_overlays(chip):
    src = chip / "engines"
    build = chip / "build"
    qwen = build / "engine/qwen4"
    for ext in ("asm", "inc"):
        path = src / "qwen4" / f"prefill_qwen4.{ext}"
        if digest(path) != digest(qwen / path.name):
            raise ValueError(f"wrong prefill source {path}")
    if not (qwen / "build/prefill_qwen4.o").stat().st_size:
        raise ValueError("empty prefill object")
    muse = build / "engine_mg/muse_glimmer/build"
    for blob in (build / "isa_mg/bin").glob("*.bin"):
        if digest(blob) != digest(muse / blob.name):
            raise ValueError(f"wrong Muse input {blob}")
    native = {path.stem for path in (src / "muse_glimmer").glob("*.s")}
    if len(native) != 12:
        raise ValueError("changed native Muse kernel inventory")
    for name in native:
        if not any((muse / f"{name}.bin").read_bytes()[256:]):
            raise ValueError(f"empty native kernel {name}")


def check_gfx1100_modes(program):
    # An empty @ path stops the ordinary build at prompt parsing (E035), before KFD.
    # Unsupported kernels must be refused even earlier (E036).
    for args, env in (
        ([], {}),
        (["--kv8"], {}),
        (["--wmma-i8"], {}),
        (["--wmma-i8-decode"], {}),
        ([], {"PLASM_KV8": "1"}),
        ([], {"PLASM_WMMA_I8": "1"}),
        ([], {"PLASM_WMMA_I8": "2"}),
        ([], {"PLASM_WMMA_I8_DECODE": "1"}),
    ):
        result = subprocess.run([program, *args, "@"], env=env, capture_output=True, text=True, timeout=5, check=False)
        code = 0xE036 if args or env else 0xE035
        if result.returncode != 1 or not result.stdout.endswith(f"QWEN4-KFD FAIL code=0x{code:016x}\n"):
            raise ValueError(f"gfx1100 mode check failed for {args} {env}: {result}")
        print(f"gfx1100 {args} {env} stopped at {code:#x}")


def check_server(server, env):
    # Omit the model, tokenizer and blobs on purpose. The device binary
    # must reject parallel enqueue even before reporting the missing inputs.
    refused = "server: --par-enqueue requires the dry server with fake KFD"
    missing = "server: --model, --lut, --blobs required"
    for value, message in (("0", missing), ("1", refused), ("2", refused)):
        result = subprocess.run(
            [server, "--par-enqueue", value],
            cwd=server.parent,
            env=env,
            check=False,
            text=True,
            capture_output=True,
            timeout=10,
        )
        if result.returncode != 2 or not result.stderr.startswith(message):
            raise ValueError(f"server --par-enqueue {value} gave {result.returncode}, {result.stderr!r}")
        print(f"server --par-enqueue {value} refused with {message}")


def build(folder, group, env, llvm, newer, model):
    def run(*command, **settings):
        print("+", *command, settings, flush=True)
        subprocess.run(command, cwd=folder, env=env | settings, check=True)

    def make(*args, jobs=1):
        run("make", f"-j{jobs}", *args)

    jobs = int(env.get("JOBS", "2"))
    if jobs < 1:
        raise ValueError("JOBS must be positive")
    if group in ("standard", "strict"):
        target = "verify" if group == "standard" else "verify-gfx1250-strict"
        make(target, f"OBJDUMP={newer}/llvm-objdump", jobs=jobs)
    elif group == "translations":
        make("gfx1100", "gfx1151-kernels", jobs=jobs)
        check_gfx1100_modes(folder / "arch/gfx1100/build/engine/qwen4/build/qwen4_kfd")
        chip = Path("arch/gfx1151")
        translate = chip / "translate"
        run(
            "bash",
            str(translate / "build_kernels.sh"),
            "-o",
            str(folder / chip / "build/isa"),
            *(str(translate / f"lists/qwen4_{part}.txt") for part in ("mtp3", "other")),
            LLVM=str(newer),
        )
        run("bash", str(chip / "tools/build_qwen4.sh"), SERVE="1", PF="1", MAX_SEQ="32768")
        run(
            "bash",
            str(translate / "build_kernels.sh"),
            "-o",
            str(folder / chip / "build/isa_mg"),
            str(translate / "lists/muse_glimmer.txt"),
            LLVM=str(newer),
        )
        run("bash", str(chip / "tools/build_muse_glimmer.sh"))
        check_translations(folder / chip, ("muse_glimmer",), "isa_mg", 20)
        check_overlays(folder / chip)
        muse = chip / "build/engine_mg/muse_glimmer/build"
        run("python3", "-I", "toolchain/verify/x86_stack.py", str(muse / "main.o"), str(muse / "main_cb.o"))
        for arch in ("gfx1100", "gfx1151"):
            root = Path("arch") / arch / "build"
            check_translations(folder / root.parent)
            obj = root / "engine/qwen4/build"
            run("python3", "-I", "toolchain/verify/x86_stack.py", str(obj / "main.o"), str(obj / "test_unit.o"))
    elif group == "dsv41":
        # One full host suite, using the actual tokenizer and the committed offload assembly.
        opts = ("-C", str(DSV), f"LLVM_BIN={llvm}", f"H32_MC={newer}/llvm-mc", f"MQA_LLVM_BIN={newer}")
        make(*opts, "lut", f"MODEL={model}")
        make(*opts, "blobs", jobs=jobs)
        for blob in (
            DSV / "offload/k_dsv41_seg_copy.bin",
            DSV.parent / "build/k_dsv41_mqa_indexer.bin",
            DSV.parent / "build/k_dsv41_indexer_topk.bin",
        ):
            run(
                "python3",
                "-I",
                "toolchain/verify/amdgpu.py",
                "--arch",
                "gfx1250",
                "--objdump",
                f"{newer}/llvm-objdump",
                "--skip-desc",
                "256",
                str(blob),
            )
        command = ["make", "-j1", *opts, "test"]
        print("+", *command, flush=True)
        result = subprocess.run(
            command, cwd=folder, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, check=False
        )
        sys.stdout.buffer.write(result.stdout)
        sys.stdout.flush()
        result.check_returncode()
        check_suite(result.stdout.decode(errors="replace").splitlines())
        make("-C", str(DSV / "serve"), f"LLVM_BIN={llvm}", "dsv41_server")
        check_server(folder / DSV / "serve/dsv41_server", env)
    else:
        raise ValueError(group)


def build_environment(source):
    # Some sub-builds remove and recreate their output directory. Never
    # forward a caller's WORK, B, PORT or other output/overlay selection.
    keep = (
        "PATH",
        "HOME",
        "TMPDIR",
        "LANG",
        "LC_ALL",
        "LD_LIBRARY_PATH",
        "PYTHONPATH",
        "PYTHONDONTWRITEBYTECODE",
        "CC",
        "CXX",
        "PLASM_CPU_MARCH",
        "NASM",
        "LLVM",
        "LLVM_NEXT",
        "DSV41_MODEL",
        "JOBS",
    )
    return {key: source[key] for key in keep if key in source}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--group", choices=GROUPS)
    args = parser.parse_args()
    env = build_environment(os.environ)
    env.update(PLACEHOLDER="0", OPENBLAS_NUM_THREADS="1")
    llvm = Path(env.get("LLVM", "/opt/rocm/llvm/bin")).resolve()
    newer = Path(env.get("LLVM_NEXT", str(llvm))).resolve()
    env["LLVM"] = str(llvm)
    groups = (args.group,) if args.group else GROUPS
    model = Path(env.get("DSV41_MODEL", "")).resolve()
    if "dsv41" in groups and not (model / "tokenizer.json").is_file():
        parser.error("set DSV41_MODEL to the directory containing the DSV4.1 Flash tokenizer.json")
    inputs = tracked()
    print(f"{len(inputs)} tracked inputs, LLVM={llvm}, LLVM_NEXT={newer}", flush=True)
    for tool in (llvm / "llvm-mc", newer / "llvm-objdump", newer / "llvm-mc"):
        print(tool, digest(tool), flush=True)
    for group in groups:
        with tempfile.TemporaryDirectory(prefix=f"plasm-{group}-") as tmp:
            folder = Path(tmp).resolve()
            for name, expected in inputs.items():
                dest = folder / name
                dest.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy(ROOT / name, dest)
                if digest(dest) != expected:
                    raise ValueError(f"input changed while copying {name}")
            build(folder, group, env, llvm, newer, model)
            inventory(folder, group, inputs)
    if tracked() != inputs:
        raise ValueError("tracked inputs changed during verification")


if __name__ == "__main__":
    main()
