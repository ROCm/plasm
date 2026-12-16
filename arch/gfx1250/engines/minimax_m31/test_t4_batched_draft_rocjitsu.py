"""Mirage ROCjitsu parity and edge-case tests for batched multi-sequence draft kernels:
  1. k_dspark_fc_bf16_t4.bin: indirect row-pointer batching (flags=3, mixed slots +
     wrapping aux ring) vs contiguous (flags=1) vs single-sequence k_dspark_fc_bf16.bin.
  2. k_dspark_markov_conf_t4.bin: batched multi-sequence Markov + confidence head
     (n_seqs=1..8, n_wgs=1/2/33/64, multi-rank Lamport 3-slot rotation, -0.0f sentinel
     sanitization, tie-breaking, NaN/invalid winner stage-4 fail-closed, peer timeout stage-2)
     verified bit-for-bit against single-sequence k_dspark_markov_conf.bin.
"""
import struct
from pathlib import Path

import numpy as np
import pytest

from tests.rocjitsu.harness import RocjitsuKFD

HERE = Path(__file__).resolve().parent
BUILD = HERE / "build"
T4_BUILD = BUILD / "t4"


def _f32_to_bf16(arr: np.ndarray) -> np.ndarray:
    u32 = np.asarray(arr, dtype=np.float32).view(np.uint32)
    lsb = (u32 >> 16) & np.uint32(1)
    rounded = u32 + np.uint32(0x7FFF) + lsb
    return (rounded >> 16).astype(np.uint16)


def _bf16_to_f32(u16: np.ndarray) -> np.ndarray:
    return (np.asarray(u16, dtype=np.uint16).astype(np.uint32) << 16).view(np.float32)


def _pack_fc_ka(y_ptr, w_ptr, x_ptr, M, N, K, y_stride_b, w_stride_b, x_stride_b, flags):
    return struct.pack(
        "<QQQIIIIIIIQQ",
        y_ptr, w_ptr, x_ptr,
        M, N, K,
        y_stride_b, w_stride_b, x_stride_b,
        flags, 0, 0,
    )


def _pack_c1_mk_ka(
    draft_tokens_ptr, conf_probs_ptr, base_logits_ptr,
    markov_w1_ptr, markov_w2_ptr, head_hidden_ptr,
    conf_w_ptr, conf_b_ptr,
    inboxes, wg_sync_ptr, timeout_rec_ptr,
    K, V_local, vocab_base, H, last_token,
    my_rank, tp_size, n_wgs, cur_slot, clr_slot, poll_limit,
):
    p0, p1, p2, p3 = (inboxes + [0, 0, 0, 0])[:4]
    return struct.pack(
        "<QQQQQQQQQQQQQQIIIIIIIIIIII",
        draft_tokens_ptr, conf_probs_ptr, base_logits_ptr,
        markov_w1_ptr, markov_w2_ptr, head_hidden_ptr,
        conf_w_ptr, conf_b_ptr,
        p0, p1, p2, p3,
        wg_sync_ptr, timeout_rec_ptr,
        K, V_local, vocab_base, H, last_token,
        my_rank, tp_size, n_wgs, cur_slot, clr_slot, poll_limit, 0,
    )


def _pack_t4_mk_ka(
    draft_tokens_ptr, conf_probs_ptr, base_logits_ptr,
    markov_w1_ptr, markov_w2_ptr, head_hidden_ptr,
    conf_w_ptr, conf_b_ptr,
    inboxes, wg_sync_ptr, timeout_rec_ptr,
    K, V_local, vocab_base, H, last_tokens,
    my_rank, tp_size, n_wgs, cur_slot, clr_slot, poll_limit, n_seqs,
):
    p0, p1, p2, p3 = (inboxes + [0, 0, 0, 0])[:4]
    lt = (list(last_tokens) + [0] * 8)[:8]
    return struct.pack(
        "<QQQQQQQQQQQQQQIIIIIIIIIIIIIIIIIIII",
        draft_tokens_ptr, conf_probs_ptr, base_logits_ptr,
        markov_w1_ptr, markov_w2_ptr, head_hidden_ptr,
        conf_w_ptr, conf_b_ptr,
        p0, p1, p2, p3,
        wg_sync_ptr, timeout_rec_ptr,
        K, V_local, vocab_base, H, lt[0],
        my_rank, tp_size, n_wgs, cur_slot, clr_slot, poll_limit, n_seqs,
        lt[0], lt[1], lt[2], lt[3], lt[4], lt[5], lt[6], lt[7],
    )


@pytest.mark.parametrize("M,N,K", [(1, 128, 160), (5, 192, 320), (19, 256, 320)])
def test_dspark_fc_indirect_bit_exact(M, N, K):
    """Indirect row-pointer FC (flags=3) across mixed slots + ring wrap matches contiguous C1 bit-exact."""
    fc_c1_path = BUILD / "k_dspark_fc_bf16.bin"
    fc_t4_path = T4_BUILD / "k_dspark_fc_bf16_t4.bin"
    assert fc_c1_path.exists() and fc_t4_path.exists()

    rng = np.random.default_rng(1000 + M * 17 + N)
    # Allocate 4 simulated sequence aux rings of 16 slots each and scatter M rows across them
    n_slots = 4
    ring_cap = 16
    aux_rings = _f32_to_bf16(rng.standard_normal((n_slots, ring_cap, K)).astype(np.float32) * 0.2)
    w_bf16 = _f32_to_bf16(rng.standard_normal((N, K)).astype(np.float32) * 0.2)

    row_coords = [(int(rng.integers(0, n_slots)), int(rng.integers(0, ring_cap))) for _ in range(M)]
    x_contig = np.stack([aux_rings[s, p] for (s, p) in row_coords], axis=0).copy()

    row_stride_b = K * 2
    ring_stride_b = ring_cap * row_stride_b
    y_stride_b = N * 4
    n_mtiles = (M + 15) >> 4
    n_ntiles = (N + 63) >> 6
    grid_x = n_ntiles * n_mtiles * 128

    with RocjitsuKFD() as kfd:
        k_c1 = kfd.load_kernel(fc_c1_path)
        k_t4 = kfd.load_kernel(fc_t4_path)

        b_aux = kfd.alloc(aux_rings.nbytes)
        b_aux.write_bytes(aux_rings.tobytes())
        b_x = kfd.alloc(x_contig.nbytes)
        b_x.write_bytes(x_contig.tobytes())
        b_w = kfd.alloc(w_bf16.nbytes)
        b_w.write_bytes(w_bf16.tobytes())

        ptrs = np.array(
            [b_aux.va + s * ring_stride_b + p * row_stride_b for (s, p) in row_coords],
            dtype=np.uint64,
        )
        b_ptrs = kfd.alloc(max(64, ptrs.nbytes))
        b_ptrs.write_bytes(ptrs.tobytes())

        b_y_c1 = kfd.alloc(M * y_stride_b)
        b_y_t4_c = kfd.alloc(M * y_stride_b)
        b_y_t4_i = kfd.alloc(M * y_stride_b)

        ka_c1 = _pack_fc_ka(b_y_c1.va, b_w.va, b_x.va, M, N, K, y_stride_b, row_stride_b, row_stride_b, 1)
        ka_t4_c = _pack_fc_ka(b_y_t4_c.va, b_w.va, b_x.va, M, N, K, y_stride_b, row_stride_b, row_stride_b, 1)
        ka_t4_i = _pack_fc_ka(b_y_t4_i.va, b_w.va, b_ptrs.va, M, N, K, y_stride_b, row_stride_b, row_stride_b, 3)

        kfd.dispatch(k_c1, ka_c1, grid_x=grid_x, block_x=128, lds_bytes=0)
        kfd.dispatch(k_t4, ka_t4_c, grid_x=grid_x, block_x=128, lds_bytes=0)
        kfd.dispatch(k_t4, ka_t4_i, grid_x=grid_x, block_x=128, lds_bytes=0)

        y_c1 = np.frombuffer(b_y_c1.read_bytes(M * y_stride_b), dtype=np.uint32)
        y_t4_c = np.frombuffer(b_y_t4_c.read_bytes(M * y_stride_b), dtype=np.uint32)
        y_t4_i = np.frombuffer(b_y_t4_i.read_bytes(M * y_stride_b), dtype=np.uint32)

    assert np.array_equal(y_c1, y_t4_c), "Contiguous T4 FC differed from C1 FC"
    assert np.array_equal(y_c1, y_t4_i), "Indirect T4 FC differed from C1 FC"


@pytest.mark.parametrize("n_seqs,n_wgs", [(1, 1), (2, 1), (4, 1), (5, 1), (7, 1), (8, 1)])
def test_markov_batched_parity_vs_c1(n_seqs, n_wgs):
    """Batched Markov+Confidence kernel (n_seqs=1..8) matches single-seq C1 bit-for-bit."""
    mk_c1_path = BUILD / "k_dspark_markov_conf.bin"
    mk_t4_path = T4_BUILD / "k_dspark_markov_conf_t4.bin"
    assert mk_c1_path.exists() and mk_t4_path.exists()

    rng = np.random.default_rng(2000 + n_seqs * 31 + n_wgs)
    K = 7
    V_local = 320
    H = 256
    R = 256

    w1 = _f32_to_bf16(rng.standard_normal((V_local, R)).astype(np.float32) * 0.25)
    w2 = _f32_to_bf16(rng.standard_normal((V_local, R)).astype(np.float32) * 0.25)
    base_logits = rng.standard_normal((n_seqs, K, V_local)).astype(np.float32)
    head_hidden = _f32_to_bf16(rng.standard_normal((n_seqs, K, H)).astype(np.float32) * 0.25)
    conf_w = _f32_to_bf16(rng.standard_normal(H + R).astype(np.float32) * 0.25)
    conf_b = np.array([0.35], dtype=np.float32)
    anchors = [int(rng.integers(0, V_local)) for _ in range(n_seqs)]

    # Inject an exact tie on sequence 0 step 0 to test deterministic lowest-index tie breaking
    base_logits[0, 0, 17] = 100.0
    base_logits[0, 0, 211] = 100.0
    w2[17] = w2[211]

    with RocjitsuKFD() as kfd:
        k_c1 = kfd.load_kernel(mk_c1_path)
        k_t4 = kfd.load_kernel(mk_t4_path)

        def _up(arr):
            b = kfd.alloc(max(64, arr.nbytes))
            b.write_bytes(arr.tobytes())
            return b

        b_w1 = _up(w1)
        b_w2 = _up(w2)
        b_bl = _up(base_logits)
        b_hh = _up(head_hidden)
        b_cw = _up(conf_w)
        b_cb = _up(conf_b)

        sent_wgs = np.full(262144 // 4, 0x80000000, dtype=np.uint32)
        sent_inb = np.full(16384 // 4, 0x80000000, dtype=np.uint32)
        b_wgs = _up(sent_wgs)
        b_inb = _up(sent_inb)
        b_to = _up(np.zeros(4, dtype=np.uint32))

        # Reference: run C1 single-sequence kernel once per sequence
        c1_toks = np.zeros((n_seqs, K), dtype=np.uint32)
        c1_conf = np.zeros((n_seqs, K), dtype=np.uint32)
        for s in range(n_seqs):
            b_dt = _up(np.zeros(K, dtype=np.uint32))
            b_cp = _up(np.zeros(K, dtype=np.float32))
            bl_off = s * K * V_local * 4
            hh_off = s * K * H * 2
            ka = _pack_c1_mk_ka(
                b_dt.va, b_cp.va, b_bl.va + bl_off,
                b_w1.va, b_w2.va, b_hh.va + hh_off,
                b_cw.va, b_cb.va,
                [b_inb.va], b_wgs.va, b_to.va,
                K, V_local, 0, H, anchors[s],
                0, 1, 1, s % 3, (s + 2) % 3, 256,
            )
            kfd.dispatch(k_c1, ka, grid_x=128, block_x=128, lds_bytes=2048)
            to_rec = np.frombuffer(b_to.read_bytes(16), dtype=np.uint32)
            assert to_rec[0] == 0, f"C1 unexpected timeout {to_rec}"
            c1_toks[s] = np.frombuffer(b_dt.read_bytes(K * 4), dtype=np.uint32)
            c1_conf[s] = np.frombuffer(b_cp.read_bytes(K * 4), dtype=np.uint32)

        # Batched T4 kernel: ONE launch for all n_seqs!
        b_dt_t4 = _up(np.zeros(n_seqs * K, dtype=np.uint32))
        b_cp_t4 = _up(np.zeros(n_seqs * K, dtype=np.float32))
        b_wgs.write_bytes(sent_wgs.tobytes())
        b_inb.write_bytes(sent_inb.tobytes())
        b_to.write_bytes(np.zeros(4, dtype=np.uint32).tobytes())
        ka_t4 = _pack_t4_mk_ka(
            b_dt_t4.va, b_cp_t4.va, b_bl.va,
            b_w1.va, b_w2.va, b_hh.va,
            b_cw.va, b_cb.va,
            [b_inb.va], b_wgs.va, b_to.va,
            K, V_local, 0, H, anchors,
            0, 1, n_wgs, 0, 2, 256, n_seqs,
        )
        kfd.dispatch(k_t4, ka_t4, grid_x=n_wgs * 128, block_x=128, lds_bytes=16384)
        to_rec = np.frombuffer(b_to.read_bytes(16), dtype=np.uint32)
        assert to_rec[0] == 0, f"T4 unexpected timeout {to_rec}"
        t4_toks = np.frombuffer(b_dt_t4.read_bytes(n_seqs * K * 4), dtype=np.uint32).reshape(n_seqs, K)
        t4_conf = np.frombuffer(b_cp_t4.read_bytes(n_seqs * K * 4), dtype=np.uint32).reshape(n_seqs, K)

    assert np.array_equal(t4_toks, c1_toks), f"Token mismatch:\nT4={t4_toks}\nC1={c1_toks}"
    assert np.array_equal(t4_conf, c1_conf), "Confidence bit-exact mismatch vs C1"
    assert t4_toks[0, 0] == 17, f"Tie-break expected lowest index 17, got {t4_toks[0, 0]}"


def test_markov_batched_neg_zero_sentinel_and_tp4_lamport():
    """Verify -0.0f sentinel sanitization, 4-rank Lamport exchange, and 3-slot clear/reuse at n_seqs=8."""
    mk_t4_path = T4_BUILD / "k_dspark_markov_conf_t4.bin"
    assert mk_t4_path.exists()

    n_seqs = 8
    K = 7
    V_local = 128
    tp_size = 4
    H = 128
    R = 256

    # Zero weights + exact -0.0f base logits so every local winner has bit pattern 0x80000000!
    w1 = np.zeros((V_local * tp_size, R), dtype=np.uint16)
    w2 = np.zeros((V_local, R), dtype=np.uint16)
    base_logits = np.full((n_seqs, K, V_local), -0.0, dtype=np.float32)
    head_hidden = np.zeros((n_seqs, K, H), dtype=np.uint16)
    conf_w = np.zeros(H + R, dtype=np.uint16)
    conf_b = np.zeros(1, dtype=np.float32)

    # Pre-populate peers 1..3 in rank 0's inbox for all 7 steps and 8 sequences!
    with RocjitsuKFD() as kfd:
        k_t4 = kfd.load_kernel(mk_t4_path)

        def _up(arr):
            b = kfd.alloc(max(64, arr.nbytes))
            b.write_bytes(arr.tobytes())
            return b

        b_w1 = _up(w1)
        b_w2 = _up(w2)
        b_bl = _up(base_logits)
        b_hh = _up(head_hidden)
        b_cw = _up(conf_w)
        b_cb = _up(conf_b)
        b_dt = _up(np.zeros(n_seqs * K, dtype=np.uint32))
        b_cp = _up(np.zeros(n_seqs * K, dtype=np.float32))
        b_to = _up(np.zeros(4, dtype=np.uint32))

        inb0 = np.full(16384 // 4, 0x80000000, dtype=np.uint32)
        step_words = tp_size * 8 * 4  # tp_size * 8 seqs * 4 u32
        cur_slot = 1
        clr_slot = 0
        slot_words = K * step_words

        # Fill clr_slot with non-sentinel garbage to verify kernel clears it back to 0x80000000!
        inb0[clr_slot * slot_words : (clr_slot + 1) * slot_words] = 0x12345678

        # Fill cur_slot peer ranks 1..3 (rank 0 will write its own rank-0 entries live!)
        for step in range(K):
            base = cur_slot * slot_words + step * step_words
            for peer in range(1, tp_size):
                for s in range(n_seqs):
                    off = base + (peer * 8 + s) * 4
                    val = np.float32(0.0).view(np.uint32)
                    idx = np.uint32(peer * V_local + 10)
                    if peer == 2 and s == 1:
                        val = np.float32(3.5).view(np.uint32)
                        idx = np.uint32(2 * V_local + 5)
                    elif peer == 3 and s == 3:
                        val = np.float32(1.25).view(np.uint32)
                        idx = np.uint32(3 * V_local + 9)
                    elif peer == 1 and s == 6:
                        val = np.float32(2.75).view(np.uint32)
                        idx = np.uint32(1 * V_local + 21)
                    elif peer == 3 and s == 7:
                        val = np.float32(4.5).view(np.uint32)
                        idx = np.uint32(3 * V_local + 33)
                    inb0[off + 0] = val
                    inb0[off + 1] = idx
                    inb0[off + 2] = np.uint32(step + 1)
                    inb0[off + 3] = np.uint32(s)

        b_inbs = [_up(inb0)] + [_up(np.full(16384 // 4, 0x80000000, dtype=np.uint32)) for _ in range(3)]
        b_wgs = _up(np.full(262144 // 4, 0x80000000, dtype=np.uint32))

        ka = _pack_t4_mk_ka(
            b_dt.va, b_cp.va, b_bl.va,
            b_w1.va, b_w2.va, b_hh.va,
            b_cw.va, b_cb.va,
            [b.va for b in b_inbs], b_wgs.va, b_to.va,
            K, V_local, 0, H, [1, 2, 3, 4, 5, 6, 7, 8],
            0, tp_size, 1, cur_slot, clr_slot, 64, n_seqs,
        )
        kfd.dispatch(k_t4, ka, grid_x=128, block_x=128, lds_bytes=16384)
        to_rec = np.frombuffer(b_to.read_bytes(16), dtype=np.uint32)
        assert to_rec[0] == 0, f"Unexpected timeout on -0.0f sentinel test: {to_rec}"

        toks = np.frombuffer(b_dt.read_bytes(n_seqs * K * 4), dtype=np.uint32).reshape(n_seqs, K)
        # Seqs 0,2,4,5: all ranks tied at +0.0f (rank 0 sanitized -0.0f -> +0.0f) -> rank 0 idx 0 wins!
        assert np.all(toks[0] == 0)
        assert np.all(toks[1] == 2 * V_local + 5)
        assert np.all(toks[2] == 0)
        assert np.all(toks[3] == 3 * V_local + 9)
        assert np.all(toks[4] == 0)
        assert np.all(toks[5] == 0)
        assert np.all(toks[6] == 1 * V_local + 21)
        assert np.all(toks[7] == 3 * V_local + 33)

        # Verify clr_slot was cleanly reset to 0x80000000!
        inb0_after = np.frombuffer(b_inbs[0].read_bytes(16384), dtype=np.uint32)
        assert np.all(inb0_after[clr_slot * slot_words : (clr_slot + 1) * slot_words] == 0x80000000)

        # Verify rank 0 pushed sanitized +0.0f (0x00000000) to peer 1's inbox!
        inb1_after = np.frombuffer(b_inbs[1].read_bytes(16384), dtype=np.uint32)
        for step in range(K):
            base = cur_slot * slot_words + step * step_words
            for s in range(n_seqs):
                off = base + s * 4
                assert inb1_after[off + 0] == 0x00000000, "Failed to sanitize -0.0f -> +0.0f!"
                assert inb1_after[off + 1] == 0
                assert inb1_after[off + 2] == step + 1


def test_markov_batched_fail_closed_nan_and_peer_timeout():
    """Verify fail-closed stage-4 (NaN/invalid token) and stage-2 (peer timeout) exits at n_seqs=8."""
    mk_t4_path = T4_BUILD / "k_dspark_markov_conf_t4.bin"
    assert mk_t4_path.exists()

    n_seqs = 8
    K = 7
    V_local = 128
    H = 128
    R = 256

    with RocjitsuKFD() as kfd:
        k_t4 = kfd.load_kernel(mk_t4_path)

        def _up(arr):
            b = kfd.alloc(max(64, arr.nbytes))
            b.write_bytes(arr.tobytes())
            return b

        b_w1 = _up(np.zeros((V_local * 4, R), dtype=np.uint16))
        b_w2 = _up(np.zeros((V_local, R), dtype=np.uint16))
        bl_nan = np.zeros((n_seqs, K, V_local), dtype=np.float32)
        bl_nan[6, 0, :] = np.nan  # NaN logits on seq 6 -> argmax stays 0xFFFFFFFF -> stage 4!
        b_bl = _up(bl_nan)
        b_hh = _up(np.zeros((n_seqs, K, H), dtype=np.uint16))
        b_cw = _up(np.zeros(H + R, dtype=np.uint16))
        b_cb = _up(np.zeros(1, dtype=np.float32))
        b_dt = _up(np.zeros(n_seqs * K, dtype=np.uint32))
        b_cp = _up(np.zeros(n_seqs * K, dtype=np.float32))
        b_inb = _up(np.full(16384 // 4, 0x80000000, dtype=np.uint32))
        b_wgs = _up(np.full(262144 // 4, 0x80000000, dtype=np.uint32))
        b_to = _up(np.zeros(4, dtype=np.uint32))

        # Case 1: NaN logits -> stage 4 fail-closed
        ka_nan = _pack_t4_mk_ka(
            b_dt.va, b_cp.va, b_bl.va,
            b_w1.va, b_w2.va, b_hh.va,
            b_cw.va, b_cb.va,
            [b_inb.va], b_wgs.va, b_to.va,
            K, V_local, 0, H, [0, 1, 2, 3, 4, 5, 6, 7],
            0, 1, 1, 0, 2, 16, n_seqs,
        )
        kfd.dispatch(k_t4, ka_nan, grid_x=128, block_x=128, lds_bytes=16384)
        to_nan = np.frombuffer(b_to.read_bytes(16), dtype=np.uint32)
        assert to_nan[0] == 1 and to_nan[3] == 4, f"Expected stage-4 NaN exit, got {to_nan}"

        # Case 2: Missing peer on TP4 -> bounded poll stage 2 timeout
        b_bl.write_bytes(np.zeros((n_seqs, K, V_local), dtype=np.float32).tobytes())
        b_to.write_bytes(np.zeros(4, dtype=np.uint32).tobytes())
        b_inb.write_bytes(np.full(16384 // 4, 0x80000000, dtype=np.uint32).tobytes())
        ka_to = _pack_t4_mk_ka(
            b_dt.va, b_cp.va, b_bl.va,
            b_w1.va, b_w2.va, b_hh.va,
            b_cw.va, b_cb.va,
            [b_inb.va, b_inb.va, b_inb.va, b_inb.va], b_wgs.va, b_to.va,
            K, V_local, 0, H, [0, 1, 2, 3, 4, 5, 6, 7],
            0, 4, 1, 0, 2, 8, n_seqs,
        )
        kfd.dispatch(k_t4, ka_to, grid_x=128, block_x=128, lds_bytes=16384)
        to_peer = np.frombuffer(b_to.read_bytes(16), dtype=np.uint32)
        assert to_peer[0] == 1 and to_peer[3] == 2, f"Expected stage-2 peer timeout, got {to_peer}"


@pytest.mark.parametrize("n_wgs", [33, 64])
def test_markov_batched_multi_wg_parallel_poll_and_bcast(n_wgs):
    """Exercise 32-lane parallel wg_sync poll (>32 WGs, partial & full wave masks),
    32-lane LDS reduction, dual-B128 broadcast for n_seqs=8, and clr_slot reset."""
    mk_t4_path = T4_BUILD / "k_dspark_markov_conf_t4.bin"
    assert mk_t4_path.exists()

    n_seqs = 8
    K = 7
    V_local = 128 * n_wgs
    H = 128
    R = 256
    cur_slot = 2
    clr_slot = 1

    w1 = np.zeros((V_local, R), dtype=np.uint16)
    w2 = np.zeros((V_local, R), dtype=np.uint16)
    base_logits = np.zeros((n_seqs, K, V_local), dtype=np.float32)
    head_hidden = np.zeros((n_seqs, K, H), dtype=np.uint16)
    conf_w = np.zeros(H + R, dtype=np.uint16)
    conf_b = np.zeros(1, dtype=np.float32)

    # WG 0 owns rows 0..127; set seq 0 winner at row 7 (val=2.0) to tie with WG 32 (row 4100, val=2.0)
    base_logits[0, :, 7] = 2.0
    base_logits[5, :, 99] = 3.25

    step_wg_words = (n_wgs * 8 + 2) * 4  # u32s per step
    slot_wg_words = K * step_wg_words
    wgs = np.full(3 * slot_wg_words, 0x80000000, dtype=np.uint32)
    # Poison clr_slot to verify WG 0 clears its own entries and both broadcast slots
    wgs[clr_slot * slot_wg_words : (clr_slot + 1) * slot_wg_words] = 0xDEADBEEF

    # Populate remote WGs 1..n_wgs-1 in cur_slot for all K steps:
    #   seq 0: WG 32 ties WG 0 (val=2.0, idx=4100) -> WG 0 (idx=7) MUST win!
    #   seq 1: WG (n_wgs-1) wins in 2nd 32-lane wave iter (val=5.5, idx=V_local-3)
    #   seq 2: WG 17 wins in 1st 32-lane wave iter (val=4.25, idx=17*128+11)
    #   seq 3: all WGs report +0.0f -> WG 0 idx=0 MUST win!
    #   seq 4: WG 32 wins (val=6.0, idx=32*128+9)
    #   seq 5: WG 0 wins (val=3.25, idx=99)
    #   seq 6: WG (n_wgs-1) wins (val=7.5, idx=V_local-1)
    #   seq 7: WG 5 wins (val=2.5, idx=5*128+2)
    for step in range(K):
        base = cur_slot * slot_wg_words + step * step_wg_words
        for g in range(1, n_wgs):
            for s in range(n_seqs):
                off = base + (g * 8 + s) * 4
                val = np.float32(0.0).view(np.uint32)
                idx = np.uint32(g * 128)
                if s == 0 and g == 32:
                    val = np.float32(2.0).view(np.uint32)
                    idx = np.uint32(32 * 128 + 4)
                elif s == 1 and g == n_wgs - 1:
                    val = np.float32(5.5).view(np.uint32)
                    idx = np.uint32(V_local - 3)
                elif s == 2 and g == 17:
                    val = np.float32(4.25).view(np.uint32)
                    idx = np.uint32(17 * 128 + 11)
                elif s == 4 and g == 32:
                    val = np.float32(6.0).view(np.uint32)
                    idx = np.uint32(32 * 128 + 9)
                elif s == 6 and g == n_wgs - 1:
                    val = np.float32(7.5).view(np.uint32)
                    idx = np.uint32(V_local - 1)
                elif s == 7 and g == 5:
                    val = np.float32(2.5).view(np.uint32)
                    idx = np.uint32(5 * 128 + 2)
                wgs[off + 0] = val
                wgs[off + 1] = idx
                wgs[off + 2] = np.uint32(step + 1)
                wgs[off + 3] = np.uint32(s)

    with RocjitsuKFD() as kfd:
        k_t4 = kfd.load_kernel(mk_t4_path)

        def _up(arr):
            b = kfd.alloc(max(64, arr.nbytes))
            b.write_bytes(arr.tobytes())
            return b

        b_w1 = _up(w1); b_w2 = _up(w2); b_bl = _up(base_logits)
        b_hh = _up(head_hidden); b_cw = _up(conf_w); b_cb = _up(conf_b)
        b_dt = _up(np.zeros(n_seqs * K, dtype=np.uint32))
        b_cp = _up(np.zeros(n_seqs * K, dtype=np.float32))
        b_inb = _up(np.full(16384 // 4, 0x80000000, dtype=np.uint32))
        b_wgs = _up(wgs)
        b_to = _up(np.zeros(4, dtype=np.uint32))

        ka = _pack_t4_mk_ka(
            b_dt.va, b_cp.va, b_bl.va,
            b_w1.va, b_w2.va, b_hh.va,
            b_cw.va, b_cb.va,
            [b_inb.va], b_wgs.va, b_to.va,
            K, V_local, 0, H, [1, 2, 3, 4, 5, 6, 7, 8],
            0, 1, n_wgs, cur_slot, clr_slot, 64, n_seqs,
        )
        # Launch WG 0 alone with n_wgs=33/64 to exercise full multi-iter 32-lane parallel poll + bcast
        kfd.dispatch(k_t4, ka, grid_x=128, block_x=128, lds_bytes=16384)
        to_rec = np.frombuffer(b_to.read_bytes(16), dtype=np.uint32)
        assert to_rec[0] == 0, f"Multi-WG poll unexpected timeout: {to_rec}"

        expected = [7, V_local - 3, 17 * 128 + 11, 0, 32 * 128 + 9, 99, V_local - 1, 5 * 128 + 2]
        toks = np.frombuffer(b_dt.read_bytes(n_seqs * K * 4), dtype=np.uint32).reshape(n_seqs, K)
        for s, exp_id in enumerate(expected):
            assert np.all(toks[s] == exp_id), f"seq {s} expected {exp_id}, got {toks[s]}"

        wgs_after = np.frombuffer(b_wgs.read_bytes(wgs.nbytes), dtype=np.uint32)
        for step in range(K):
            bcast_off = cur_slot * slot_wg_words + step * step_wg_words + n_wgs * 8 * 4
            assert list(wgs_after[bcast_off : bcast_off + 8]) == expected
            clr_bcast = clr_slot * slot_wg_words + step * step_wg_words + n_wgs * 8 * 4
            assert np.all(wgs_after[clr_bcast : clr_bcast + 8] == 0x80000000)


def test_markov_batched_non_wg0_live_bcast():
    """Launch 2 WGs (WG 0 + WG 1) at n_seqs=7 so WG 1 executes parallel wg_push and
    dual-B128 .non_wg0_wait_bcast consuming WG 0's live broadcast across all 7 steps."""
    mk_t4_path = T4_BUILD / "k_dspark_markov_conf_t4.bin"
    assert mk_t4_path.exists()

    n_seqs = 7
    n_wgs = 2
    K = 7
    V_local = 256
    H = 128
    R = 256

    w1 = np.zeros((V_local, R), dtype=np.uint16)
    w2 = np.zeros((V_local, R), dtype=np.uint16)
    base_logits = np.zeros((n_seqs, K, V_local), dtype=np.float32)
    expected = [13, 128 + 19, 25, 128 + 77, 41, 128 + 3, 255]
    for s, exp_id in enumerate(expected):
        base_logits[s, :, exp_id] = 3.0 + s * 0.25
    head_hidden = np.zeros((n_seqs, K, H), dtype=np.uint16)
    conf_w = np.zeros(H + R, dtype=np.uint16)
    conf_b = np.zeros(1, dtype=np.float32)

    step_wg_words = (n_wgs * 8 + 2) * 4
    slot_wg_words = K * step_wg_words
    wgs = np.full(3 * slot_wg_words, 0x80000000, dtype=np.uint32)

    with RocjitsuKFD() as kfd:
        k_t4 = kfd.load_kernel(mk_t4_path)

        def _up(arr):
            b = kfd.alloc(max(64, arr.nbytes))
            b.write_bytes(arr.tobytes())
            return b

        b_w1 = _up(w1); b_w2 = _up(w2); b_bl = _up(base_logits)
        b_hh = _up(head_hidden); b_cw = _up(conf_w); b_cb = _up(conf_b)
        b_dt = _up(np.zeros(n_seqs * K, dtype=np.uint32))
        b_cp = _up(np.zeros(n_seqs * K, dtype=np.float32))
        b_inb = _up(np.full(16384 // 4, 0x80000000, dtype=np.uint32))
        b_wgs = _up(wgs)
        b_to = _up(np.zeros(4, dtype=np.uint32))

        ka = _pack_t4_mk_ka(
            b_dt.va, b_cp.va, b_bl.va,
            b_w1.va, b_w2.va, b_hh.va,
            b_cw.va, b_cb.va,
            [b_inb.va], b_wgs.va, b_to.va,
            K, V_local, 0, H, [1, 2, 3, 4, 5, 6, 7],
            0, 1, n_wgs, 0, 2, 65536, n_seqs,
        )
        kfd.dispatch(k_t4, ka, grid_x=n_wgs * 128, block_x=128, lds_bytes=16384)
        to_rec = np.frombuffer(b_to.read_bytes(16), dtype=np.uint32)
        assert to_rec[0] == 0, f"2-WG live bcast unexpected timeout: {to_rec}"
        toks = np.frombuffer(b_dt.read_bytes(n_seqs * K * 4), dtype=np.uint32).reshape(n_seqs, K)
        for s, exp_id in enumerate(expected):
            assert np.all(toks[s] == exp_id), f"seq {s} expected {exp_id}, got {toks[s]}"


def test_dspark_attn_split32_merge_bit_exact_vs_c1():
    """Verify k_dspark_attn_4096_t4 + k_dspark_attn_merge_t4 with n_splits=32 across 4 mixed
    sequences (short, medium, wrapping ring) matches single-seq C1 split-32+merge bit-for-bit."""
    at_c1_path = BUILD / "k_dspark_attn_4096.bin"
    mg_c1_path = BUILD / "k_dspark_attn_merge.bin"
    at_t4_path = T4_BUILD / "k_dspark_attn_4096_t4.bin"
    mg_t4_path = T4_BUILD / "k_dspark_attn_merge_t4.bin"
    assert at_c1_path.exists() and mg_c1_path.exists() and at_t4_path.exists() and mg_t4_path.exists()

    rng = np.random.default_rng(4096)
    n_seqs = 4
    M = 7
    n_q = 4
    n_kv = 1
    head_dim = 128
    ring_slots = 512
    ring_mask = ring_slots - 1
    window = 512
    n_splits = 32
    ctx_lens = [5, 63, 256, 610]  # 610 wraps past ring_slots=512!

    q = _f32_to_bf16(rng.standard_normal((n_seqs, M, n_q, head_dim)).astype(np.float32) * 0.2)
    k_q = _f32_to_bf16(rng.standard_normal((n_seqs, M, n_kv, head_dim)).astype(np.float32) * 0.2)
    v_q = _f32_to_bf16(rng.standard_normal((n_seqs, M, n_kv, head_dim)).astype(np.float32) * 0.2)
    k_rings = _f32_to_bf16(rng.standard_normal((n_seqs, ring_slots, n_kv, head_dim)).astype(np.float32) * 0.2)
    v_rings = _f32_to_bf16(rng.standard_normal((n_seqs, ring_slots, n_kv, head_dim)).astype(np.float32) * 0.2)

    def _pack_attn_ka(out_p, q_p, kr_p, vr_p, kq_p, vq_p, M_, nq, nkv, ctx, qstart, win, rmask, nsp, part_p, desc_p):
        return struct.pack(
            "<QQQQQQIIIIIIIIQQ",
            out_p, q_p, kr_p, vr_p, kq_p, vq_p,
            M_, nq, nkv, ctx, qstart, win, rmask, nsp, part_p, desc_p,
        )

    with RocjitsuKFD() as kfd:
        k_at_c1 = kfd.load_kernel(at_c1_path)
        k_mg_c1 = kfd.load_kernel(mg_c1_path)
        k_at_t4 = kfd.load_kernel(at_t4_path)
        k_mg_t4 = kfd.load_kernel(mg_t4_path)

        def _up(arr):
            b = kfd.alloc(max(64, arr.nbytes))
            b.write_bytes(arr.tobytes())
            return b

        b_q = _up(q); b_kq = _up(k_q); b_vq = _up(v_q)
        b_kr = [_up(k_rings[s]) for s in range(n_seqs)]
        b_vr = [_up(v_rings[s]) for s in range(n_seqs)]
        b_part = kfd.alloc(n_seqs * M * n_q * n_splits * 528)
        b_out_t4 = kfd.alloc(q.nbytes)

        # C1 reference per sequence
        c1_outs = []
        for s in range(n_seqs):
            b_out_s = kfd.alloc(M * n_q * head_dim * 2)
            q_off = s * M * n_q * head_dim * 2
            kv_off = s * M * n_kv * head_dim * 2
            ka = _pack_attn_ka(
                b_out_s.va, b_q.va + q_off, b_kr[s].va, b_vr[s].va,
                b_kq.va + kv_off, b_vq.va + kv_off,
                M, n_q, n_kv, ctx_lens[s], ctx_lens[s], window, ring_mask, n_splits, b_part.va, 0,
            )
            kfd.dispatch(k_at_c1, ka, grid_x=M * n_q * n_splits * 32, block_x=32, lds_bytes=0)
            kfd.dispatch(k_mg_c1, ka, grid_x=M * n_q * 32, block_x=32, lds_bytes=0)
            c1_outs.append(np.frombuffer(b_out_s.read_bytes(M * n_q * head_dim * 2), dtype=np.uint16).copy())
        c1_all = np.concatenate(c1_outs)

        # T4 batched split-32 + merge in 2 launches for all 4 sequences
        desc_bytes = b"".join(
            struct.pack("<QQIIII", b_kr[s].va, b_vr[s].va, 0, ctx_lens[s], ctx_lens[s], 1)
            for s in range(n_seqs)
        )
        b_descs = kfd.alloc(len(desc_bytes))
        b_descs.write_bytes(desc_bytes)
        ka_t4 = _pack_attn_ka(
            b_out_t4.va, b_q.va, 0, 0, b_kq.va, b_vq.va,
            M, n_q, n_kv, n_seqs, 0, window, ring_mask, n_splits, b_part.va, b_descs.va,
        )
        kfd.dispatch(k_at_t4, ka_t4, grid_x=n_seqs * M * n_q * n_splits * 32, block_x=32, lds_bytes=0)
        kfd.dispatch(k_mg_t4, ka_t4, grid_x=n_seqs * M * n_q * 32, block_x=32, lds_bytes=0)
        t4_all = np.frombuffer(b_out_t4.read_bytes(q.nbytes), dtype=np.uint16)

    assert np.array_equal(t4_all, c1_all), "Batched T4 split-32 draft attention differed from C1!"


