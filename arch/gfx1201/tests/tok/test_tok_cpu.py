"""Tokenizer test on the CPU (any x86-64 Linux): for every prompt of the corpus (gen_corpus.py, plus the
WORKLOADS_DIR request files when WORKLOADS is set), Plasm's tokenizer must give llama.cpp's own ids
(llama_ids.sh asks llama-server), and prompts longer than the engine's context must fail cleanly
(run_tests.sh). Needs MODELS (a folder with qwen4-35b-a3b/, default models/) and LL (the install prefix of a
llama.cpp v1.1.1 build); UDATA (llama.cpp's unicode-data.cpp) adds the character-class table check."""

import os
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
SHARD1 = "qwen4-35b-a3b/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf"


def run(*cmd, **kw):
    subprocess.run([str(c) for c in cmd], check=True, **kw)


def test_tokenizer(tmp_path):
    shard = Path(os.environ.get("MODELS", ROOT / "models")) / SHARD1
    assert shard.exists(), f"set MODELS to a folder with {SHARD1} ({shard} is missing)"
    assert os.environ.get("LL"), "set LL to the install prefix of a llama.cpp v1.1.1 build (LL/bin/llama-server)"
    corpus, ids, work = tmp_path / "corpus", tmp_path / "llama-ids", tmp_path / "work"
    workloads = [os.environ["WORKLOADS"]] if os.environ.get("WORKLOADS") else []
    run(sys.executable, "-I", HERE / "gen_corpus.py", corpus, *workloads)
    run("bash", HERE / "llama_ids.sh", corpus, ids, env={**os.environ, "MODEL": str(shard)})
    run(
        "bash",
        HERE / "run_tests.sh",
        ROOT / "arch" / "gfx1201" / "engines" / "qwen4",
        shard,
        corpus,
        ids,
        work,
        env={**os.environ, "UDATA": os.environ.get("UDATA", "/dev/null")},
    )
