"""SPX Lamport reduction regression cases. Never remove a peer on hardware."""

import os
import struct
from pathlib import Path

import numpy as np
import pytest

from tests.rocjitsu.harness import RocjitsuKFD

BUILD = Path(__file__).resolve().parent / "build"


def kernel_path(rows):
    mode = BUILD / ".spx_tp4"
    if not mode.exists() or mode.read_text().strip() != "1":
        pytest.skip("Build with SPX_TP4=1")
    suffix = "_prefill" if rows == 8 else ""
    return BUILD / f"k_lamport_ar_8gpu_res{suffix}.bin"


@pytest.mark.parametrize("rows", [1, 8])
def test_poll_budget(rows):
    # Check each s_mov_b32 s39, literal after the kernel descriptor.
    data = kernel_path(rows).read_bytes()[256:]
    words = struct.unpack(f"<{len(data) // 4}I", data)
    counts = [words[i + 1] for i, op in enumerate(words) if op == 0xBEA700FF]
    assert counts
    for count in counts:
        # Design envelope at 150 to 400 ns/poll. The host wait is a spin
        # count too, so these are estimates, not a wall-clock guarantee.
        assert count * 150 >= 12_000_000
        assert 120 * count * 400 <= 5_600_000_000


@pytest.mark.parametrize(("rows", "missing"), [(1, False), (8, False), (1, True)])
def test_reduction(rows, missing):
    path = kernel_path(rows)
    if "librocjitsu" not in os.environ.get("LD_PRELOAD", ""):
        pytest.skip("Requires the in-process ROCjitsu emulator, including for missing peers")
    if (BUILD / ".bf16_act").read_text().strip() != "1":
        pytest.skip("Build with BF16_ACT=1")
    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        n = rows * 256
        slot = 4 * n * 4
        out, residual, local = kfd.alloc(n * 4), kfd.alloc(n * 4), kfd.alloc(n * 2)
        peers = [kfd.alloc(3 * slot) for _ in range(4)]
        error = kfd.alloc(64)
        error.zero()
        sentinel = 0x80000000
        inbox = np.full((3, 4, n), sentinel, dtype=np.uint32)
        for peer in peers:
            peer.write_array(inbox.ravel())
        inbox[2].fill(0x3F800000)
        rng = np.random.default_rng(77 + rows)
        bypass = rng.standard_normal(n).astype(np.float32)
        values = rng.standard_normal((4, n)).astype(np.float32)
        values[0, 0] = -0.0
        packed = (values[0].view(np.uint32) >> 16).astype(np.uint16)
        values[0] = (packed.astype(np.uint32) << 16).view(np.float32)
        residual.write_array(bypass)
        local.write_array(packed)
        start = 2 if missing else 1
        inbox[0, start:] = values[start:].view(np.uint32)
        peers[0].write_array(inbox.ravel())
        args = struct.pack(
            "<11Q4IQ", out.va, residual.va, local.va, *(p.va for p in peers), 0, 0, 0, 0, 256, 0, 0, 2 * slot, error.va
        )
        kfd.dispatch(kfd.load_kernel(path), args, grid_x=64 * rows, block_x=64)
        assert error.read_array(np.uint32, 1)[0] == int(missing)
        np.testing.assert_array_equal(peers[0].read_array(np.uint32, 4 * n, offset=2 * slot), sentinel)
        if not missing:
            assert peers[1].read_array(np.uint32, 1)[0] == 0
            np.testing.assert_allclose(out.read_array(np.float32, n), bypass + values.sum(0), atol=1e-5)
