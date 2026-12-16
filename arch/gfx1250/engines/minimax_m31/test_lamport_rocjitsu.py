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


def test_fused_batch_poll_budget():
    mode = BUILD / ".spx_tp4"
    bf16 = BUILD / ".bf16_act"
    chunk = BUILD / ".chunk_rows"
    batch_bin = BUILD / "k_lamport_ar_8gpu_res_batch.bin"
    if (
        not mode.exists() or mode.read_text().strip() != "1"
        or not bf16.exists() or bf16.read_text().strip() != "1"
        or not chunk.exists() or chunk.read_text().strip() != "256"
        or not batch_bin.exists()
    ):
        pytest.skip("Build with SPX_TP4=1 BF16_ACT=1 CHUNK_ROWS=256")
    data = batch_bin.read_bytes()[256:]
    words = struct.unpack(f"<{len(data) // 4}I", data)
    counts = [words[i + 1] for i, op in enumerate(words) if op == 0xBEA700FF]
    assert len(counts) == 6
    for count in counts:
        assert count * 150 >= 12_000_000
        assert 120 * count * 400 <= 5_600_000_000


@pytest.mark.parametrize("mode", ["full_missing", "partial_wave"])
def test_fused_batch_uniform_timeout(mode):
    if "librocjitsu" not in os.environ.get("LD_PRELOAD", ""):
        pytest.skip("Requires the in-process ROCjitsu emulator, including for missing peers")
    chunk = BUILD / ".chunk_rows"
    batch_bin = BUILD / "k_lamport_ar_8gpu_res_batch.bin"
    if not chunk.exists() or chunk.read_text().strip() != "256" or not batch_bin.exists():
        pytest.skip("Build with SPX_TP4=1 BF16_ACT=1 CHUNK_ROWS=256")
    H = 6144
    rows = 256
    msg_bytes = rows * H * 4
    slot_bytes = 4 * msg_bytes
    sentinel = 0x80000000
    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k_fused = kfd.load_kernel(batch_bin)
        out = kfd.alloc(rows * H * 4)
        residual = kfd.alloc(rows * H * 4)
        local = kfd.alloc(rows * H * 2)
        norm_out = kfd.alloc(rows * H * 2)
        norm_w = kfd.alloc(H * 2)
        peers = [kfd.alloc(3 * slot_bytes) for _ in range(4)]
        error = kfd.alloc(64)

        residual.write_array(np.ones(H, dtype=np.float32))
        local.write_array(np.full(H, 0x3E80, dtype=np.uint16))
        norm_w.write_array(np.zeros(H, dtype=np.uint16))
        norm_out.write_array(np.full(H, 0xBEEF, dtype=np.uint16))
        error.zero()

        # Populate row 0 in inbox[0] slot 0: peers 1 and 2 present, peer 3 missing or partial-wave.
        row_sent = np.full(H, sentinel, dtype=np.uint32)
        row_half = np.full(H, np.float32(0.5).view(np.uint32), dtype=np.uint32)
        peers[0].write_array(row_sent, offset=0)
        peers[0].write_array(row_half, offset=1 * msg_bytes)
        peers[0].write_array(row_half, offset=2 * msg_bytes)
        if mode == "partial_wave":
            p3 = np.full(H, sentinel, dtype=np.uint32)
            for it in range(6):
                base = it * 1024
                p3[base : base + 7 * 128] = np.float32(0.5).view(np.uint32)
            peers[0].write_array(p3, offset=3 * msg_bytes)
        else:
            peers[0].write_array(row_sent, offset=3 * msg_bytes)

        ka = struct.pack(
            "<3Q8Q4IQ5Q3I",
            out.va, residual.va, local.va,
            peers[0].va, peers[1].va, peers[2].va, peers[3].va, 0, 0, 0, 0,
            H, 0, 0, 2 * slot_bytes,
            error.va,
            norm_out.va, norm_w.va, 0, 0, 0,
            0x358637BD, 0, 0,
        ).ljust(176, b"\0")
        kfd.dispatch(k_fused, ka, grid_x=256, block_x=256, lds_bytes=32)
        assert error.read_array(np.uint32, 1)[0] == 1
        assert np.all(norm_out.read_array(np.uint16, H) == 0xBEEF)

