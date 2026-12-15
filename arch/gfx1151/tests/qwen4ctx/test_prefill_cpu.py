"""Chunked-prefill CPU test (any x86-64 Linux): pf_cpu_test.c checks the prefill kernels' float32 order
models against float64, with planted failures."""

import subprocess


def test_prefill_cpu(halo):
    subprocess.run([str(halo.cbuild("pf_cpu_test"))], check=True)
