"""CPU-only verification of per-wave timestamp trace, clock check, and step-bench CLI."""
import os
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[5]
HERE = Path(__file__).resolve().parent


def _copy_sources(dst_repo: Path) -> None:
    ignore = shutil.ignore_patterns(
        "build", "wtrace", "*.o", "*.bin", "*.elf", "wtrace_clock_check", "__pycache__",
    )
    for rel in (
        "arch/gfx1250/runtime",
        "arch/gfx1250/tools/wtrace",
        "arch/gfx1250/engines/muse_spark",
        "serving",
        "toolchain",
        "tools/prof",
    ):
        shutil.copytree(ROOT / rel, dst_repo / rel, ignore=ignore)


def test_wtrace_cpu_end_to_end(tmp_path):
    for tool in ("make", "nasm", "gcc", "objcopy"):
        if not shutil.which(tool):
            pytest.skip(f"requires {tool}")
    llvm_mc = Path("/opt/rocm/llvm/bin/llvm-mc")
    llvm_objcopy = Path("/opt/rocm/llvm/bin/llvm-objcopy")
    if not (llvm_mc.exists() and llvm_objcopy.exists()):
        pytest.skip("requires /opt/rocm/llvm/bin/llvm-mc and llvm-objcopy")

    repo = tmp_path / "repo"
    _copy_sources(repo)

    muse = repo / "arch/gfx1250/engines/muse_spark"
    serving = muse / "serving"
    runtime = repo / "arch/gfx1250/runtime"
    tools = repo / "arch/gfx1250/tools/wtrace"
    out_dir = tmp_path / "out"
    out_dir.mkdir()

    # 1. Build stock + wtrace binaries and all CB/dflash2/base kernels in isolated temp copy
    subprocess.run(
        [
            "make", "-s", "-j8",
            "ARCH=gfx1250-strict", "SPX_TP4=1",
            "all", "build/muse_spark_kfd_wtrace",
        ],
        cwd=muse,
        check=True,
    )

    # 2. Build entry.bin/exit.bin stubs and wtrace_clock_check, run --cpu-self-test
    subprocess.run(["make", "-s", "all"], cwd=tools, check=True)
    r_clk = subprocess.run(
        [str(tools / "wtrace_clock_check"), "--cpu-self-test"],
        capture_output=True, text=True, check=True,
    )
    assert "CLOCK_CHECK_CPU_SELF_TEST PASS" in r_clk.stdout

    # 3. Stamp and verify all real TP4 CB kernel images into serving/build/trace/
    r_stamp = subprocess.run(
        [sys.executable, str(tools / "stamp.py"), str(muse)],
        capture_output=True, text=True, check=True,
    )
    assert "Built " in r_stamp.stdout
    r_verify = subprocess.run(
        [sys.executable, str(tools / "stamp.py"), str(muse), "--verify"],
        capture_output=True, text=True, check=True,
    )
    assert "Verified " in r_verify.stdout
    assert (serving / "build/trace/manifest.tsv").is_file()

    # 4. Build & run test_fini_fault_cpu against isolated build/wtrace/kfd_mgpu.o
    kfd_obj = tmp_path / "kfd_mgpu_wtrace_test.o"
    subprocess.run(
        ["objcopy", "--weaken-symbol=kfd_mgpu_sync_all", str(muse / "build/wtrace/kfd_mgpu.o"), str(kfd_obj)],
        check=True,
    )
    fini_bin = tmp_path / "test_fini_fault_cpu"
    subprocess.run(
        [
            "gcc", "-std=c11", "-O2", "-fno-pie", "-no-pie", "-Wall", "-Wextra", "-Werror",
            "-Wl,-z,noexecstack",
            str(HERE / "test_fini_fault_cpu.c"),
            str(kfd_obj),
            "-o", str(fini_bin),
        ],
        check=True,
    )
    r_fini = subprocess.run([str(fini_bin)], capture_output=True, text=True, check=True)
    assert "PASS" in r_fini.stdout

    # 5. Build & run test_wtrace_cpu against real stamped serving/build/trace/ and real wtrace objects
    batch_obj = tmp_path / "muse_batch_816b_test.o"
    globalize = [
        "--weaken-symbol=cb_shared_meta",
        "--globalize-symbol=cb_ws",
        "--globalize-symbol=cb_inited",
        "--globalize-symbol=cb_4wg_enabled",
        "--globalize-symbol=cb_argmax_vals",
        "--globalize-symbol=cb_argmax_ids",
        "--globalize-symbol=cb_df_kv_base",
        "--globalize-symbol=cb_p2p_a",
        "--globalize-symbol=cb_lamp_rs",
        "--globalize-symbol=cb_load_kern_one",
        "--globalize-symbol=cb_kern_va",
    ]
    subprocess.run(
        ["objcopy", *globalize, str(serving / "wtrace/muse_batch_816b.o"), str(batch_obj)],
        check=True,
    )
    wt_bin = tmp_path / "test_wtrace_cpu"
    subprocess.run(
        [
            "gcc", "-std=c11", "-O2", "-fno-pie", "-no-pie", "-Wall", "-Wextra",
            "-Wl,-z,noexecstack", f"-I{runtime}",
            str(HERE / "test_wtrace_cpu.c"),
            str(serving / "wtrace/muse_wtrace.o"),
            str(batch_obj),
            "-o", str(wt_bin),
        ],
        check=True,
    )

    base_env = os.environ.copy()
    base_env.pop("PLASM_KPROF", None)
    base_env.pop("PLASM_WTRACE", None)

    # 5a. off mode
    env_off = dict(base_env, PLASM_WTRACE="0")
    subprocess.run([str(wt_bin), "off"], cwd=muse, env=env_off, check=True)

    # 5b. kprof mutual exclusion
    env_kp = dict(base_env, PLASM_WTRACE="1", PLASM_KPROF="1")
    r_kp = subprocess.run([str(wt_bin), "kprof"], cwd=muse, env=env_kp, capture_output=True, text=True, check=True)
    assert "WTRACE_KPROF_REFUSE PASS" in r_kp.stdout

    # 5c. exhaust mode
    env_ex = dict(base_env, PLASM_WTRACE="1", PLASM_WTRACE_OUT=str(out_dir / "ex.bin"), PLASM_WTRACE_ARENA_MB="1")
    subprocess.run([str(wt_bin), "exhaust"], cwd=muse, env=env_ex, check=True)

    # 5d. cases mode
    env_cs = dict(base_env, PLASM_WTRACE="1", PLASM_WTRACE_OUT=str(out_dir / "cases.bin"), PLASM_WTRACE_ARENA_MB="8")
    subprocess.run([str(wt_bin), "cases"], cwd=muse, env=env_cs, check=True)

    # 5e. main mode (real stamped trace images) + raw wave analyzer
    out_bin = out_dir / "main.bin"
    env_mn = dict(base_env, PLASM_WTRACE="1", PLASM_WTRACE_OUT=str(out_bin), PLASM_WTRACE_ARENA_MB="8")
    subprocess.run([str(wt_bin), "main"], cwd=muse, env=env_mn, check=True)
    assert out_bin.exists() and (out_dir / "main.bin.waves.csv").exists() and (out_dir / "main.bin.raw.bin").exists()

    r_ana = subprocess.run(
        [sys.executable, str(tools / "analyze_raw_waves.py"), str(out_dir / "main.bin.raw.bin")],
        capture_output=True, text=True, check=True,
    )
    assert "launches" in r_ana.stdout.lower()

    # 5f. Negative VRAM flag checks (must refuse wrong data/code flags with rc=77 / rc=78)
    r_bd = subprocess.run([str(wt_bin), "badflags_data"], cwd=muse, env=env_mn)
    assert r_bd.returncode == 77
    r_bc = subprocess.run([str(wt_bin), "badflags_code"], cwd=muse, env=env_mn)
    assert r_bc.returncode == 78

    # 6. CLI & spec validation for --step-bench and --bench-layers (exits 64 before GPU init)
    bad_argvs = [
        ["--bench-layers", "4"],
        ["--bench-layers", "4", "--serve", "8080"],
        ["--bench-layers", "4", "/nonexistent", "1", "4", "0"],
        ["--step-bench"],
        ["--step-bench", ""],
        ["--step-bench", ";;;"],
        ["--step-bench", "len=1k"],
        ["--step-bench", "lens=xyz"],
        ["--step-bench", "ts="],
        ["--step-bench", "lens=4294967295;b=8"],
        ["--step-bench", "lens=1064953;b=8"],
        ["--step-bench", "--serve", "8080"],
        ["--step-bench", "lens=1024", "--step-bench", "lens=1024"],
        ["--step-bench", "lens=1024", "--bench-layers"],
        ["--step-bench", "lens=1024", "--bench-layers", "0"],
        ["--step-bench", "lens=1024", "--bench-layers", "63"],
        ["--step-bench", "lens=1024", "--bench-layers", "4x"],
        ["--step-bench", "lens=1024", "--bench-layers", "-1"],
        ["--step-bench", "lens=1024", "--bench-layers", "4", "--bench-layers", "4"],
        ["--step-bench", "lens=1024", "--serve", "8080"],
        ["--serve", "8080", "--step-bench", "lens=1024"],
        ["--step-bench", "lens=1024", "--serve"],
        ["--step-bench", "lens=1024", "--load-only"],
        ["--load-only", "--step-bench", "lens=1024"],
        ["--step-bench", "lens=1024", "--dry-run"],
        ["--step-bench", "lens=1024", "--prompt-ids", "p.bin"],
        ["--step-bench", "lens=1024", "--dump-l01"],
    ]
    good_specs = [
        ["--step-bench", "default"],
        ["--step-bench", "lens=1024;cs=1;b=8", "--bench-layers", "4"],
        ["--step-bench", "lens=1064952;b=8"],
    ]
    for binary in (muse / "build/muse_spark_kfd", muse / "build/muse_spark_kfd_wtrace"):
        for argv in bad_argvs:
            r = subprocess.run([str(binary), *argv], capture_output=True, timeout=5)
            assert r.returncode == 64, f"{binary.name} {argv}: expected rc=64, got {r.returncode}"
        for argv in good_specs:
            # Valid spec with no model_dir reaches usage (rc=1), proving validation accepts it before KFD init
            r = subprocess.run([str(binary), *argv], capture_output=True, timeout=5)
            assert r.returncode == 1, f"{binary.name} {argv}: expected rc=1 (usage), got {r.returncode}"
