"""Run an AgentX C1 profile on four exclusive SPX GPUs.

--official uses the pinned public corpus and AgentX preset. The local
diagnostics use --unsafe-override and are ineligible for submission.
--full preserves every Weka request and trajectory. The short diagnostics
select complete first turns or pairs. Never truncate a request to fit.
"""

import argparse
import json
import os
import shlex
import shutil
import socket
import subprocess
import sys
import time
from pathlib import Path
from urllib.error import URLError
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parent
PROXY = ROOT.parents[3] / "serving/openai_proxy.py"
# The first four traces in the June corpus that begin with two short turns
# sharing the same hash sequence. Preserve the trace IDs for synthesis.
PAIRS = {
    "55585e80d717eb04ce0a145395cbcaa15f27",
    "61c4d4d16f2ff84b31dc5970560c55d07dc7",
    "7ff48bb238572dba164f441fc274d0cb6e52",
    "8e9656e01451be8f2bfcad65595a5d48fd7a",
}


def full_dataset(dataset, target):
    """AgentX's local Weka loader takes a directory of per-trajectory JSON."""
    target.mkdir()
    count = 0
    with dataset.open("rb") as stream:
        for line in stream:
            if not line.strip():
                continue
            trace_id = json.loads(line)["id"]
            if not trace_id or not trace_id.isalnum():
                raise ValueError("Invalid Weka trace ID")
            with (target / f"{trace_id}.json").open("xb") as f:
                f.write(line)
            count += 1
    if not count:
        raise ValueError("Empty Weka dataset")
    return count


def subset(dataset, target, pairs):
    target.mkdir()
    needed = set(PAIRS) if pairs else {"002001296e8a8c38ad9d7cc436d691afc602"}
    with dataset.open("rb") as stream:
        for line in stream:
            # Match only the fixed IDs above and decode one trajectory at a time.
            if not any(key.encode() in line for key in needed):
                continue
            trace = json.loads(line)
            if trace["id"] not in needed:
                continue
            needed.remove(trace["id"])
            trace["requests"] = trace["requests"][: 2 if pairs else 1]
            (target / f"{trace['id']}.json").write_text(json.dumps(trace))
            if not needed:
                return
    raise ValueError(f"Expected cc-traces-weka-062126, missing traces {needed}")


def wait_health(proc, url, timeout):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        if proc.poll() is not None:
            raise RuntimeError(f"Server exited with status {proc.returncode}")
        try:
            with urlopen(url + "/health", timeout=2) as r:
                if json.load(r).get("status") == "ok":
                    return
        except (URLError, TimeoutError):
            pass
        time.sleep(0.5)
    raise TimeoutError(url)


def run(a):
    if not shutil.which("agentx"):
        raise SystemExit("Install agentx-harness==1.0.14 into the active Python environment")
    if (ROOT / "build/.spx_tp4").read_text().strip() != "1":
        raise SystemExit("Build SPX_TP4=1 before running")
    a.out.mkdir(parents=True, exist_ok=False)
    if a.official:
        dataset = [
            "--scenario",
            "agentx",
            "--streaming",
            "--public-dataset",
            "semianalysis_cc_traces_weka_062126",
            "--random-seed",
            "42",
            "--cache-bust",
            "first_turn_prefix",
            "--system-idle-gap-cap-seconds",
            "10",
            "--warmup-grace-period",
            "3600",
            "--benchmark-grace-period",
            "1800",
        ]
        label = "Public AgentX C1, seed 42"
        guard_timeout = 7200
    else:
        if a.full:
            data = a.out / "trajectories"
            entries = full_dataset(a.traces, data)
        else:
            data = a.out / "subset"
            subset(a.traces, data, a.pairs)
            entries = len(PAIRS) if a.pairs else 1
        dataset = [
            "--custom-dataset-type",
            "weka_trace",
            "--input-file",
            str(data),
            "--warmup-requests-per-lane",
            "1",
            "--unsafe-override",
            "--num-dataset-entries",
            str(entries),
        ]
        if a.full:
            dataset.extend(["--request-timeout-seconds", "1800", "--benchmark-grace-period", "1800"])
        label = f"Non-submission C1 diagnostic, {entries} traces"
        guard_timeout = a.seconds + 360 + (5400 if a.full else 0)
    # Allocate loopback ports before starting either process.
    with socket.socket() as x, socket.socket() as y:
        x.bind(("127.0.0.1", 0))
        y.bind(("127.0.0.1", 0))
        backend, proxy = x.getsockname()[1], y.getsockname()[1]
    base = f"http://127.0.0.1:{backend}"
    url = f"http://127.0.0.1:{proxy}"
    cpu = dict(
        os.environ,
        HF_HUB_OFFLINE="1",
        HF_DATASETS_OFFLINE="1",
        TOKENIZERS_PARALLELISM="false",
        OMP_NUM_THREADS="1",
        OPENBLAS_NUM_THREADS="1",
        ROCR_VISIBLE_DEVICES="",
        HIP_VISIBLE_DEVICES="",
        CUDA_VISIBLE_DEVICES="",
    )
    agent = [
        "agentx",
        "profile",
        "--url",
        url,
        "--endpoint",
        "/v1/chat/completions",
        "--model",
        a.model.name,
        "--tokenizer",
        str(a.model),
        "--concurrency",
        "1",
        *dataset,
        "--output-artifact-dir",
        str(a.out / "profile"),
        "--no-gpu-telemetry",
        "--benchmark-duration",
        str(a.seconds),
        "--extra-inputs",
        "ignore_eos:true",
        "--ui",
        "none",
    ]
    (a.out / "agentx-command.txt").write_text(shlex.join(agent) + "\n")
    print(f"{label}. Artifacts in {a.out}", flush=True)
    with (a.out / "engine.log").open("w") as engine, (a.out / "proxy.log").open("w") as log:
        guard = subprocess.Popen(
            [
                sys.executable,
                "spx_run.py",
                "--timeout",
                str(guard_timeout),
                "build/minimax_m31_kfd",
                "--model-dir",
                str(a.model),
                "--serve",
                str(backend),
                *(["--timings"] if a.timings else []),
            ],
            cwd=ROOT,
            stdout=engine,
            stderr=subprocess.STDOUT,
        )
        ready = False
        frontend = None
        try:
            wait_health(guard, base, 180)
            ready = True
            frontend = subprocess.Popen(
                [
                    sys.executable,
                    "-u",
                    str(PROXY),
                    "--model-dir",
                    str(a.model),
                    "--hf-tokenizer",
                    "--port",
                    str(proxy),
                    "--backend-port",
                    str(backend),
                    *(["--backend-timeout", "3600"] if a.official else []),
                ],
                env=cpu,
                stdout=log,
                stderr=subprocess.STDOUT,
            )
            wait_health(frontend, url, 30)
            if a.check:
                subprocess.run([sys.executable, str(ROOT / "check_c1.py"), "--port", str(proxy)], env=cpu, check=True)
                with urlopen(base + "/flush_cache", data=b"", timeout=5) as resp:
                    resp.read()
            with (a.out / "agentx.log").open("w") as out:
                subprocess.run(
                    agent,
                    cwd=a.out,
                    env=cpu,
                    stdout=out,
                    stderr=subprocess.STDOUT,
                    timeout=guard_timeout - 210,
                    check=True,
                )
        finally:
            if frontend is not None:
                frontend.terminate()
                frontend.wait(timeout=10)
            if ready and guard.poll() is None:
                try:
                    with urlopen(base + "/shutdown", data=b"", timeout=1800 if a.full or a.official else 75) as resp:
                        resp.read()
                except OSError:
                    pass
            if guard.wait() != 0:
                raise RuntimeError(f"Check GPU cleanup and {engine.name}")
    result = json.loads((a.out / "profile/profile_export_aiperf.json").read_text())
    meta = result.get("metadata", {})
    print("submission_valid", meta.get("submission_valid"), meta.get("submission_invalid_reasons"))
    for k in (
        "request_count",
        "request_error_rate",
        "input_sequence_length",
        "time_to_first_token",
        "inter_token_latency",
        "request_latency",
    ):
        print(k, result[k])
    if a.official and meta.get("submission_valid") is not True:
        raise RuntimeError("AgentX did not mark the public run as valid")
    # The summary excludes warmup. A missing first token would otherwise
    # silently invalidate TTFT even with a zero aggregate error rate.
    with (a.out / "profile/profile_export.jsonl").open() as records:
        for record in map(json.loads, records):
            if record.get("error") or record["metadata"].get("context_overflow_skip"):
                raise RuntimeError(f"Invalid {record['metadata']['phase_kind']} record. Inspect profile_export.jsonl")
    if result["request_error_rate"]["avg"] != 0 or result["request_count"]["avg"] < 1:
        raise RuntimeError("AgentX reported missing or failed requests")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    for name in ("model", "out"):
        p.add_argument("--" + name, type=lambda s: Path(s).resolve(), required=True)
    p.add_argument("--traces", type=lambda s: Path(s).resolve(), help="Local Weka JSONL for diagnostics")
    p.add_argument("--timings", action="store_true", help="Synchronize each decode phase for diagnostic timing")
    mode = p.add_mutually_exclusive_group()
    mode.add_argument("--official", action="store_true", help="Use the cached public Weka corpus and AgentX preset")
    mode.add_argument("--full", action="store_true", help="All complete Weka trajectories, default 1,200 seconds")
    mode.add_argument("--pairs", action="store_true", help="Use four two-turn prefixes instead of the first turn")
    p.add_argument("--check", action="store_true", help="Run proxy and KV correctness checks before the diagnostic")
    p.add_argument("--seconds", type=int)
    args = p.parse_args()
    if args.official:
        if args.timings or args.check or args.traces or args.seconds is not None:
            p.error("--official uses a fixed 1200-second profile and no diagnostic options")
        args.seconds = 1200
    elif not args.traces:
        p.error("Local diagnostics require --traces")
    if args.seconds is None:
        args.seconds = 1200 if args.full else 65
    if args.seconds < 1:
        p.error("Profile duration must be positive")
    run(args)
