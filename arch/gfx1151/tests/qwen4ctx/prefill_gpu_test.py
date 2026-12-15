"""Chunked prefill on a Strix Halo (gfx1151 GPU); settings in arch/gfx1151/tests/conftest.py.

test_prefill_kernels: build the prefill kernels and pf_gpu_test, run it on the GPU and check it with
pf_gpu_check: every prefill kernel against float64 and against Plasm's decode kernels run token by token.

test_engine_prefill_ab: build qwen4_kfd three times: per-token prefill (PF=0), chunked prefill with the
pf_gemm GEMMs (PF=1), and chunked prefill with Plasm's one-row GEMVs (PF=1 PF_GEMV=1, isolates the prefill
kernels from pf_gemm); run the same prompts (one ~1.5K tokens = 3 chunks) and compare the token ids with
the per-token build. The prompt ids must match and every build must produce output; where the output ids
first diverge is reported only. Needs the model (MODELS) and the translated kernels (KBIN).
"""

import os
import re
import shutil
import subprocess
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
# Plasm's decode kernels (translated, KBIN) that pf_gpu_test runs next to the prefill kernels
HARNESS_KERNELS = ["k_delta128", "k_conv4_silu", "k_ple_conv_add", "k_ple_gate", "k_gqa_gate_fast", "k_gemv_f32"]
LONG = (
    " ".join(
        [
            "Unified memory lets the CPU and the GPU of an APU share one pool of DRAM, so a model loaded once is"
            " visible to both without copies."
        ]
        * 40
    )
    + " Summarize the text above in one sentence."
)
PROMPTS = [
    "Explain in two short sentences what a GPU is.",
    "What is the capital of France? Answer in one sentence.",
    "List three uses of unified memory on an APU.",
    LONG,
]
BUILDS = {"tok": ("0", "0"), "pf": ("1", "0"), "gemv": ("1", "1")}  # PF, PF_GEMV


def run(*cmd, **kw):
    subprocess.run([str(c) for c in cmd], check=True, **kw)


def build_prefill(halo):
    qctx = halo.root / "arch" / "gfx1151" / "engines" / "qwen4ctx"
    run(qctx / "build_prefill.sh", env={**os.environ, "OUT": str(halo.w / "pf-build"), "LLVM": halo.llvm})


def test_prefill_kernels(halo):
    build_prefill(halo)
    h = halo.w / "harness"
    shutil.rmtree(h, ignore_errors=True)
    (h / "build").mkdir(parents=True)
    for b in (halo.w / "pf-build").glob("pf_*.bin"):
        shutil.copy(b, h / "build")
    for k in HARNESS_KERNELS:
        shutil.copy(halo.kbin / f"{k}.bin", h / "build")
    host = halo.root / "arch" / "gfx1151" / "shim" / "host"
    shutil.copy(host / "kfd_consts.inc", halo.w / "kfd_consts.inc")
    flags = ["-Wall", "-Werror", "-w-reloc-rel", "-w-reloc-abs"]
    run(halo.nasm, *flags, f"-I{halo.w}/", "-f", "elf64", host / "kfd.asm", "-o", "kfd.o", cwd=h)
    run(
        halo.nasm,
        *flags,
        f"-I{h}/",
        f"-I{halo.w}/",
        "-f",
        "elf64",
        HERE / "pf_gpu_test.asm",
        "-o",
        "pf_gpu_test.o",
        cwd=h,
    )
    run("ld", "-static", "-nostdlib", "-z", "noexecstack", "-o", "pf_gpu_test", "pf_gpu_test.o", "kfd.o", cwd=h)
    check = halo.cbuild("pf_gpu_check")
    run(check, "gen", halo.w / "run")
    run(*halo.lock(), "timeout", "-k", "5", "120", "./pf_gpu_test", halo.w / "run", cwd=h)
    run(check, "verify", halo.w / "run")


def ids(text):
    """(prompt ids, output ids) from a PRINT_IDS=1 engine run."""
    prompt = [int(x, 16) for x in re.findall(r"^P:([0-9a-f]{16})$", text, re.M)]
    out = [int(x, 16) for x in re.findall(r"\[([0-9a-f]{16})\]", text)]
    return prompt, out


def test_engine_prefill_ab(halo):
    assert (halo.models / "qwen4-35b-a3b").is_dir(), f"set MODELS to a folder with qwen4-35b-a3b/ ({halo.models})"
    build_prefill(halo)
    run(
        "bash",
        halo.root / "arch" / "gfx1151" / "engines" / "qwen4ctx" / "pf_gemm" / "build_pf.sh",
        env={**os.environ, "LLVM": halo.llvm},
    )
    for name, (pf, gemv) in BUILDS.items():
        env = {
            **os.environ,
            "B": str(halo.w / f"b-{name}"),
            "NASM": halo.nasm,
            "KBIN": str(halo.kbin),
            "PF_KBIN": str(halo.w / "pf-build"),
            "PRINT_IDS": "1",
            "PF": pf,
            "PF_GEMV": gemv,
            "PF_C": halo.pf_c,
        }
        run(*halo.lock(), "bash", halo.root / "arch" / "gfx1151" / "shim" / "engines" / "build_qwen4.sh", env=env)
    env = {**os.environ, "PLASM_MODEL_DIR": str(halo.models)}
    bad = []
    for i, prompt in enumerate(PROMPTS, 1):
        got = {}
        for name in BUILDS:
            engine = halo.w / f"b-{name}" / "qwen4" / "build" / "qwen4_kfd"
            t = time.time()
            r = subprocess.run(
                [*halo.lock(1800), "timeout", "-k", "10", "1800", str(engine), prompt, "64"],
                capture_output=True,
                text=True,
                errors="replace",
                env=env,
                check=False,
            )
            text = r.stdout + r.stderr
            (halo.w / "run" / f"eng{i}.{name}.txt").write_text(text)
            print(f"prompt {i} {name}: exit {r.returncode}, {time.time() - t:.1f} s (includes the model load)")
            got[name] = ids(text)
        tok_prompt, tok_out = got["tok"]
        if not tok_out:
            bad.append(f"prompt {i}: no output from the per-token build")
        for name in ("pf", "gemv"):
            prompt_ids, out = got[name]
            n = 0
            while n < min(len(tok_out), len(out)) and tok_out[n] == out[n]:
                n += 1
            same = prompt_ids == tok_prompt
            print(
                f"prompt {i} {name} vs tok: prompt ids {len(prompt_ids)} ({'same' if same else 'DIFFER'}), "
                f"output {len(tok_out)} / {len(out)}, identical prefix {n}"
            )
            if not same:
                bad.append(f"prompt {i}: {name} prompt ids differ from the per-token build")
    assert not bad, bad
