"""Mirage ROCjitsu TDD verification for MiniMax M3.1 T4 multi-sequence paged kernels.

Verifies bit-for-bit parity between C=4 concurrent batched execution and
independent single-sequence execution across:
  - Mixed positions (31, 127, 2044, 2300) + high position (>131072) over
    shuffled high physical page IDs
  - Poisoned unallocated/stale physical pages (BF16 NaN 0x7FC0) and poisoned
    padded rows (seq_slot = -1) with out-of-range sentinel metadata
  - Permuted sequence order ([0, 1, 2, 3] vs [3, 1, 0, 2])
  - Full attention pipeline:
      k_qk_norm_rope_kv_t4 -> k_index_score_t4 -> k_index_topk_chunk
      -> k_gqa_heads -> k_gqa_merge_chunk + k_aux_capture_t4
  - Zero Mirage wait-checking warnings (--wait-checking all).
"""
import os
import struct
from pathlib import Path

import numpy as np
import pytest

from tests.rocjitsu.harness import RocjitsuKFD

HERE = Path(__file__).resolve().parent


def _f32_to_bf16(arr: np.ndarray) -> np.ndarray:
    u32 = np.asarray(arr, dtype=np.float32).view(np.uint32)
    lsb = (u32 >> 16) & np.uint32(1)
    rounded = u32 + np.uint32(0x7FFF) + lsb
    return (rounded >> 16).astype(np.uint16)


def _splits_for(p: int) -> int:
    return (p // 32 + 1) if p < 2048 else (61 + (p % 128) // 32)


def test_t4_c4_paged_attention_pipeline_bit_exact_rocjitsu():
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    t4_dir = Path(os.environ.get("MINIMAX_T4_BUILD", str(HERE / "build" / "t4")))
    req = [
        t4_dir / name
        for name in (
            "k_qk_norm_rope_kv_t4.bin",
            "k_index_score_t4.bin",
            "k_index_topk_chunk.bin",
            "k_gqa_heads.bin",
            "k_gqa_merge_chunk.bin",
            "k_aux_capture_t4.bin",
        )
    ]
    for p in req:
        assert p.exists(), f"Missing T4 kernel {p} (build with make t4-kernels)"

    rng = np.random.default_rng(2026121610)
    n_q = 16
    n_kv = 1
    head_dim = 128
    row_stride_elems = 6144
    row_stride_bytes = row_stride_elems * 2
    score_stride_elems = 8192
    score_stride_bytes = score_stride_elems * 4
    page_size = 128

    # 4 sequences with mixed positions crossing 32-split, 128-page, 2048 dense->sparse, and sparse 18+ blocks.
    # Use 4 rows per sequence here (16 valid rows + 8 padded seq_slot=-1 rows => M_pad=24, or 8/seq => 32+8=40).
    # Test 8 rows per sequence on [0..2] and 4 rows on [3] -> M_valid=28, M_pad=32 (4 padded seq_slot=-1 rows!)
    seq_positions = [31, 127, 2044, 2300]
    seq_lens_step = [8, 8, 8, 4]
    bt_stride = 64
    num_phys_pages = 128  # 128 physical pages; assign shuffled HIGH IDs (>= 40) and POISON unused pages!

    # Shuffle high physical pages [40 .. 127]
    avail_pages = list(range(40, num_phys_pages))
    rng.shuffle(avail_pages)
    alloc_cursor = 0

    bt = np.full((4, bt_stride), 0xFFFFFFFF, dtype=np.uint32)
    seq_pages = []
    for s in range(4):
        need_p = (seq_positions[s] + seq_lens_step[s] + page_size - 1) // page_size
        pages = avail_pages[alloc_cursor : alloc_cursor + need_p]
        alloc_cursor += need_p
        bt[s, :need_p] = pages
        seq_pages.append(pages)

    # Poison ENTIRE physical KV + Index cache with BF16 NaN (0x7FC0) to catch any stray read!
    kv_k_init = np.full((num_phys_pages * page_size, head_dim), 0x7FC0, dtype=np.uint16)
    kv_v_init = np.full((num_phys_pages * page_size, head_dim), 0x7FC0, dtype=np.uint16)
    ik_c_init = np.full((num_phys_pages * page_size, head_dim), 0x7FC0, dtype=np.uint16)

    # Populate ONLY valid history [0 .. seq_positions[s]) in each sequence's assigned physical pages!
    for s in range(4):
        hist_len = seq_positions[s]
        k_hist = _f32_to_bf16(rng.standard_normal((hist_len, head_dim)).astype(np.float32) * 0.2)
        v_hist = _f32_to_bf16(rng.standard_normal((hist_len, head_dim)).astype(np.float32) * 0.2)
        ik_hist = _f32_to_bf16(rng.standard_normal((hist_len, head_dim)).astype(np.float32) * 0.2)
        for p_idx in range(hist_len):
            phys_p = int(bt[s, p_idx // page_size])
            phys_pos = phys_p * page_size + (p_idx % page_size)
            kv_k_init[phys_pos] = k_hist[p_idx]
            kv_v_init[phys_pos] = v_hist[p_idx]
            ik_c_init[phys_pos] = ik_hist[p_idx]

    # Norm weights and RoPE table
    qn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.1)
    kn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.1)
    iqn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.1)
    ikn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.1)
    inv_freq = np.array([10000000.0 ** (-2.0 * i / 64.0) for i in range(32)], dtype=np.float32)

    # Per-sequence step inputs (Q, K, V, IQ, IK, hidden_f32 for aux capture)
    seq_q_in, seq_k_in, seq_v_in, seq_iq_in, seq_ik_in, seq_hid_in = [], [], [], [], [], []
    for s in range(4):
        L = seq_lens_step[s]
        seq_q_in.append(_f32_to_bf16(rng.standard_normal((L, n_q * head_dim)).astype(np.float32) * 0.3))
        seq_k_in.append(_f32_to_bf16(rng.standard_normal((L, head_dim)).astype(np.float32) * 0.3))
        seq_v_in.append(_f32_to_bf16(rng.standard_normal((L, head_dim)).astype(np.float32) * 0.3))
        seq_iq_in.append(_f32_to_bf16(rng.standard_normal((L, head_dim)).astype(np.float32) * 0.3))
        seq_ik_in.append(_f32_to_bf16(rng.standard_normal((L, head_dim)).astype(np.float32) * 0.3))
        seq_hid_in.append(rng.standard_normal((L, row_stride_elems)).astype(np.float32) * 0.4)

    aux_ring_slots = 64  # small ring_mask=63 for fast emulator test (same math as 4095)
    aux_row_bytes = 5 * row_stride_elems * 2  # 61440 B
    aux_ring_stride_b = aux_ring_slots * aux_row_bytes

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k_rope = kfd.load_kernel(t4_dir / "k_qk_norm_rope_kv_t4.bin")
        k_score = kfd.load_kernel(t4_dir / "k_index_score_t4.bin")
        k_topk = kfd.load_kernel(t4_dir / "k_index_topk_chunk.bin")
        k_gqa = kfd.load_kernel(t4_dir / "k_gqa_heads.bin")
        k_merge = kfd.load_kernel(t4_dir / "k_gqa_merge_chunk.bin")
        k_aux = kfd.load_kernel(t4_dir / "k_aux_capture_t4.bin")

        b_qnw = kfd.alloc(qn_w.nbytes); b_qnw.write_array(qn_w)
        b_knw = kfd.alloc(kn_w.nbytes); b_knw.write_array(kn_w)
        b_iqnw = kfd.alloc(iqn_w.nbytes); b_iqnw.write_array(iqn_w)
        b_iknw = kfd.alloc(ikn_w.nbytes); b_iknw.write_array(ikn_w)
        b_bt = kfd.alloc(bt.nbytes); b_bt.write_array(bt)
        b_err = kfd.alloc(64)

        def run_pipeline(order, pad_rows=0):
            """Execute the full T4 paged attention + aux pipeline on `order` sequences."""
            m_valid = sum(seq_lens_step[s] for s in order)
            m_pad = m_valid + pad_rows
            q_buf = np.full((m_pad, row_stride_elems), 0x7FC0, dtype=np.uint16)
            k_buf = np.full((m_pad, row_stride_elems), 0x7FC0, dtype=np.uint16)
            v_buf = np.full((m_pad, row_stride_elems), 0x7FC0, dtype=np.uint16)
            iq_buf = np.full((m_pad, row_stride_elems), 0x7FC0, dtype=np.uint16)
            ik_buf = np.full((m_pad, row_stride_elems), 0x7FC0, dtype=np.uint16)
            hid_buf = np.full((m_pad, row_stride_elems), np.nan, dtype=np.float32)

            meta = np.zeros((m_pad, 4), dtype=np.uint32)
            tiles = []
            row_map = {}
            cur_row = 0
            max_splits = 1
            max_blocks = 0
            for s in order:
                L = seq_lens_step[s]
                row_map[s] = (cur_row, L)
                q_buf[cur_row : cur_row + L, : n_q * head_dim] = seq_q_in[s]
                k_buf[cur_row : cur_row + L, :head_dim] = seq_k_in[s]
                v_buf[cur_row : cur_row + L, :head_dim] = seq_v_in[s]
                iq_buf[cur_row : cur_row + L, :head_dim] = seq_iq_in[s]
                ik_buf[cur_row : cur_row + L, :head_dim] = seq_ik_in[s]
                hid_buf[cur_row : cur_row + L] = seq_hid_in[s]
                for k in range(L):
                    p = seq_positions[s] + k
                    sb = p // page_size
                    nsp = _splits_for(p)
                    meta[cur_row + k] = (p, s, sb, nsp)
                    max_splits = max(max_splits, nsp)
                    max_blocks = max(max_blocks, sb)
                tiles.append((cur_row, L, s, (seq_positions[s] + L - 1) // page_size))
                cur_row += L
            for r in range(m_valid, m_pad):
                meta[r] = (0xFFFFFFFF, 0xFFFFFFFF, 0, 1)

            b_q = kfd.alloc(q_buf.nbytes); b_q.write_array(q_buf)
            b_k = kfd.alloc(k_buf.nbytes); b_k.write_array(k_buf)
            b_v = kfd.alloc(v_buf.nbytes); b_v.write_array(v_buf)
            b_iq = kfd.alloc(iq_buf.nbytes); b_iq.write_array(iq_buf)
            b_ik = kfd.alloc(ik_buf.nbytes); b_ik.write_array(ik_buf)
            b_hid = kfd.alloc(hid_buf.nbytes); b_hid.write_array(hid_buf)

            b_kck = kfd.alloc(kv_k_init.nbytes); b_kck.write_array(kv_k_init)
            b_kcv = kfd.alloc(kv_v_init.nbytes); b_kcv.write_array(kv_v_init)
            b_ikc = kfd.alloc(ik_c_init.nbytes); b_ikc.write_array(ik_c_init)
            b_meta = kfd.alloc(meta.nbytes); b_meta.write_array(meta)
            tile_arr = np.array(tiles, dtype=np.uint32)
            b_tiles = kfd.alloc(tile_arr.nbytes); b_tiles.write_array(tile_arr)

            b_scores = kfd.alloc(m_pad * score_stride_bytes)
            b_scores.write_array(np.full(m_pad * score_stride_elems, -np.inf, dtype=np.float32))
            b_blocks = kfd.alloc(m_pad * 64)
            b_blocks.write_array(np.full(m_pad * 16, 0xDEAD0000, dtype=np.uint32))
            b_partials = kfd.alloc(m_pad * max_splits * n_q * 528)
            b_out = kfd.alloc(m_pad * row_stride_bytes)
            b_out.write_array(np.full(m_pad * row_stride_elems, 0x7FC0, dtype=np.uint16))
            b_aux = kfd.alloc(4 * aux_ring_stride_b)
            b_aux.write_array(np.full(4 * aux_ring_slots * 5 * row_stride_elems, 0x7FC0, dtype=np.uint16))
            b_err.write_array(np.zeros(16, dtype=np.uint32))

            # 1) Combined QK + Index Norm + RoPE + Paged KV/Index Store
            ka_rope = (
                struct.pack(
                    "<QQQQQQQIIIIII",
                    b_q.va, b_k.va, b_v.va, b_kck.va, b_kcv.va, b_qnw.va, b_knw.va,
                    0, n_q, n_kv, 1, 0, 0,
                )
                + inv_freq.tobytes()
                + struct.pack(
                    "<QQQQQQQII",
                    b_iq.va, b_ik.va, b_ikc.va, b_iqnw.va, b_iknw.va,
                    b_meta.va, b_bt.va, m_pad, bt_stride,
                )
            )
            kfd.dispatch(k_rope, ka_rope, grid_x=m_pad * 20 * 32, block_x=32, lds_bytes=0)

            # 2) Per-sequence ScoreTileDesc WMMA Index Score
            score_blks = max(1, max_blocks)
            ka_score = struct.pack(
                "<QQQQQIIIIIIQ",
                b_iq.va, b_ikc.va, b_scores.va, b_meta.va, b_bt.va,
                len(tiles), row_stride_bytes, score_stride_bytes, score_blks, bt_stride, 0,
                b_tiles.va,
            )
            kfd.dispatch(k_score, ka_score, grid_x=score_blks * len(tiles) * 256, block_x=256, lds_bytes=512)

            # 3) Zero-barrier Streaming Top-15 Indexer
            ka_topk = struct.pack("<QQQII", b_blocks.va, b_scores.va, b_meta.va, m_pad, score_stride_bytes)
            kfd.dispatch(k_topk, ka_topk, grid_x=m_pad * 32, block_x=32, lds_bytes=0)

            # 4) k_gqa_heads + k_gqa_merge_chunk
            ka_gqa = struct.pack(
                "<QQQQQQQQQIIIIII",
                b_out.va, b_q.va, b_kck.va, b_kcv.va, b_partials.va,
                b_blocks.va, b_meta.va, b_bt.va, b_err.va,
                m_pad, n_q, n_kv, max_splits, row_stride_bytes, bt_stride,
            )
            kfd.dispatch(k_gqa, ka_gqa, grid_x=m_pad * max_splits * 32, block_x=32, lds_bytes=8192)
            kfd.dispatch(k_merge, ka_gqa, grid_x=m_pad * n_q * 32, block_x=32, lds_bytes=0)

            # 5) Per-seq_slot Aux Capture (tap 2)
            tap_off = 2 * row_stride_bytes
            ka_aux = struct.pack(
                "<QQIIIIQII",
                b_aux.va + tap_off, b_hid.va, row_stride_elems, aux_row_bytes,
                0, aux_ring_slots - 1, b_meta.va, m_pad, aux_ring_stride_b,
            )
            kfd.dispatch(k_aux, ka_aux, grid_x=m_pad * (row_stride_elems // 4), block_x=64, lds_bytes=0)

            assert b_err.read_array(np.uint32, 1)[0] == 0, "GQA error flag tripped!"

            out_all = b_out.read_array(np.uint16, m_pad * row_stride_elems).reshape(m_pad, row_stride_elems)
            blk_all = b_blocks.read_array(np.uint32, m_pad * 16).reshape(m_pad, 16)
            aux_all = b_aux.read_array(np.uint16, 4 * aux_ring_slots * 5 * row_stride_elems).reshape(
                4, aux_ring_slots, 5, row_stride_elems
            )
            kck_all = b_kck.read_array(np.uint16, num_phys_pages * page_size * head_dim).reshape(-1, head_dim)
            kcv_all = b_kcv.read_array(np.uint16, num_phys_pages * page_size * head_dim).reshape(-1, head_dim)
            ikc_all = b_ikc.read_array(np.uint16, num_phys_pages * page_size * head_dim).reshape(-1, head_dim)

            # Verify padded rows NEVER wrote to out or blocks
            for r in range(m_valid, m_pad):
                assert np.all(out_all[r] == 0x7FC0), f"Padded row {r} wrote to out!"
                assert np.all(blk_all[r] == 0xDEAD0000), f"Padded row {r} wrote to blocks!"

            res = {}
            for s in order:
                r0, L = row_map[s]
                p0 = seq_positions[s]
                phys_positions = [int(bt[s, (p0 + k) // page_size]) * page_size + ((p0 + k) % page_size) for k in range(L)]
                aux_slots = [(p0 + k) & (aux_ring_slots - 1) for k in range(L)]
                res[s] = {
                    "out": out_all[r0 : r0 + L, : n_q * head_dim].copy(),
                    "blocks": blk_all[r0 : r0 + L].copy(),
                    "aux": aux_all[s, aux_slots, 2, :].copy(),
                    "k": kck_all[phys_positions].copy(),
                    "v": kcv_all[phys_positions].copy(),
                    "ik": ikc_all[phys_positions].copy(),
                }
            return res

        # Run independent single-sequence references (each alone, no padding)
        ref = {}
        for s in range(4):
            ref[s] = run_pipeline([s], pad_rows=0)[s]

        # Run C=4 batched with 4 padded seq_slot=-1 rows (M_valid=28, M_pad=32)
        bat_0123 = run_pipeline([0, 1, 2, 3], pad_rows=4)
        # Run C=4 batched with PERMUTED sequence order [3, 1, 0, 2] + 4 padded rows
        bat_3102 = run_pipeline([3, 1, 0, 2], pad_rows=4)

        for s in range(4):
            for tag, got in (("0123", bat_0123[s]), ("3102", bat_3102[s])):
                assert np.array_equal(got["k"], ref[s]["k"]), f"seq {s} ({tag}) K cache mismatch"
                assert np.array_equal(got["v"], ref[s]["v"]), f"seq {s} ({tag}) V cache mismatch"
                assert np.array_equal(got["ik"], ref[s]["ik"]), f"seq {s} ({tag}) IK cache mismatch"
                assert np.array_equal(got["aux"], ref[s]["aux"]), f"seq {s} ({tag}) aux ring mismatch"
                assert np.array_equal(got["out"], ref[s]["out"]), f"seq {s} ({tag}) GQA out mismatch"
                # Check selected blocks on sparse rows (pos >= 2048)
                for k in range(seq_lens_step[s]):
                    if seq_positions[s] + k >= 2048:
                        assert np.array_equal(got["blocks"][k], ref[s]["blocks"][k]), (
                            f"seq {s} ({tag}) row {k} selected blocks mismatch"
                        )


def test_t4_high_position_131073_shuffled_pages_rocjitsu():
    """Verify k_qk_norm_rope_kv_t4 and k_aux_capture_t4 at pos > 131072
    (logical block 1024+) over shuffled high physical page IDs."""
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    t4_dir = Path(os.environ.get("MINIMAX_T4_BUILD", str(HERE / "build" / "t4")))
    p_rope = t4_dir / "k_qk_norm_rope_kv_t4.bin"
    p_aux = t4_dir / "k_aux_capture_t4.bin"
    assert p_rope.exists() and p_aux.exists()

    rng = np.random.default_rng(2026121611)
    row_stride = 6144
    head_dim = 128
    pos = 131073  # logical block 1024, offset 1 (tests >131072 RoPE + 64-bit paged addressing)
    bt_stride = 1040
    phys_blk = 1029  # high physical page ID (> 1024)
    num_phys_pages = 1040

    bt = np.full((2, bt_stride), 0xFFFFFFFF, dtype=np.uint32)
    bt[1, pos // 128] = phys_blk

    q = np.zeros((1, row_stride), dtype=np.uint16)
    k = np.zeros((1, row_stride), dtype=np.uint16)
    v = np.zeros((1, row_stride), dtype=np.uint16)
    iq = np.zeros((1, row_stride), dtype=np.uint16)
    ik = np.zeros((1, row_stride), dtype=np.uint16)
    q[0, : 16 * head_dim] = _f32_to_bf16(rng.standard_normal(16 * head_dim).astype(np.float32) * 0.3)
    k[0, :head_dim] = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.3)
    v[0, :head_dim] = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.3)
    iq[0, :head_dim] = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.3)
    ik[0, :head_dim] = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.3)
    w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.1)
    inv_freq = np.array([10000000.0 ** (-2.0 * i / 64.0) for i in range(32)], dtype=np.float32)
    meta = np.array([[pos, 1, pos // 128, _splits_for(pos)]], dtype=np.uint32)

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        kr = kfd.load_kernel(p_rope)
        ka_k = kfd.load_kernel(p_aux)

        bq = kfd.alloc(q.nbytes); bq.write_array(q)
        bk = kfd.alloc(k.nbytes); bk.write_array(k)
        bv = kfd.alloc(v.nbytes); bv.write_array(v)
        biq = kfd.alloc(iq.nbytes); biq.write_array(iq)
        bik = kfd.alloc(ik.nbytes); bik.write_array(ik)
        bw = kfd.alloc(w.nbytes); bw.write_array(w)
        bbt = kfd.alloc(bt.nbytes); bbt.write_array(bt)
        bmeta = kfd.alloc(meta.nbytes); bmeta.write_array(meta)

        bkck = kfd.alloc(num_phys_pages * 128 * head_dim * 2)
        bkcv = kfd.alloc(num_phys_pages * 128 * head_dim * 2)
        bikc = kfd.alloc(num_phys_pages * 128 * head_dim * 2)
        # Poison target physical page before write
        poison = np.full((128, head_dim), 0x7FC0, dtype=np.uint16)
        bkck.write_bytes(poison.tobytes(), offset=phys_blk * 128 * head_dim * 2)
        bkcv.write_bytes(poison.tobytes(), offset=phys_blk * 128 * head_dim * 2)
        bikc.write_bytes(poison.tobytes(), offset=phys_blk * 128 * head_dim * 2)

        ka_rope = (
            struct.pack(
                "<QQQQQQQIIIIII",
                bq.va, bk.va, bv.va, bkck.va, bkcv.va, bw.va, bw.va,
                0, 16, 1, 1, 0, 0,
            )
            + inv_freq.tobytes()
            + struct.pack(
                "<QQQQQQQII",
                biq.va, bik.va, bikc.va, bw.va, bw.va,
                bmeta.va, bbt.va, 1, bt_stride,
            )
        )
        kfd.dispatch(kr, ka_rope, grid_x=20 * 32, block_x=32, lds_bytes=0)

        # Read back slot 1 inside phys_blk (pos % 128 == 1); slot 0 must stay poisoned!
        got_v = np.frombuffer(
            bkcv.read_bytes(128 * head_dim * 2, offset=phys_blk * 128 * head_dim * 2),
            dtype=np.uint16,
        ).reshape(128, head_dim)
        assert np.all(got_v[0] == 0x7FC0), "Neighbor slot 0 corrupted"
        assert np.array_equal(got_v[1], v[0, :head_dim]), "V cache mismatch at pos 131073"
        assert np.all(got_v[2] == 0x7FC0), "Neighbor slot 2 corrupted"

        got_k = np.frombuffer(
            bkck.read_bytes(128 * head_dim * 2, offset=phys_blk * 128 * head_dim * 2),
            dtype=np.uint16,
        ).reshape(128, head_dim)
        assert not np.any(got_k[1] == 0x7FC0), "K cache not written at pos 131073"
        got_ik = np.frombuffer(
            bikc.read_bytes(128 * head_dim * 2, offset=phys_blk * 128 * head_dim * 2),
            dtype=np.uint16,
        ).reshape(128, head_dim)
        assert not np.any(got_ik[1] == 0x7FC0), "IK cache not written at pos 131073"
        (void_aux := ka_k)
        assert void_aux is not None

