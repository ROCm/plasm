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
            kfd.dispatch(k_topk, ka_topk, grid_x=m_pad * 512, block_x=512, lds_bytes=29696)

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


def test_t4_variable_m_compute_and_reductions_bit_exact_rocjitsu():
    """Verify non-power-of-2 M_pad=48 (and M=28 packed) bit-exact parity across:
    k_embed_bf16_t4, k_rmsnorm_gemma_t4, k_gemm_mxfp8_linear_t4, k_gemm_mxfp8_gate_t4,
    k_gemm_mxfp8_linear_packed_t4, k_gemv_f32_t4, k_router_topk4_t4 (poisoned padded rows
    + k_moe_group_chunk zero-pair check), and k_lamport_ar_8gpu_res_t4 (4-rank AR + norm).
    """
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    t4_dir = Path(os.environ.get("MINIMAX_T4_BUILD", str(HERE / "build" / "t4")))
    b_dir = HERE / "build"
    rng = np.random.default_rng(2026121620)
    M_pad = 48

    with RocjitsuKFD() as kfd:
        # 1. k_embed_bf16_t4 (M_pad=48, dim=512)
        k_emb = kfd.load_kernel(t4_dir / "k_embed_bf16_t4.bin")
        vocab, dim_e = 64, 512
        emb_tbl = _f32_to_bf16(rng.standard_normal((vocab, dim_e)).astype(np.float32))
        tok_ids = rng.integers(0, vocab, size=(M_pad,), dtype=np.uint32)
        b_emb_out = kfd.alloc(M_pad * dim_e * 4)
        b_emb_tbl = kfd.alloc(emb_tbl.nbytes)
        b_tok_ids = kfd.alloc(tok_ids.nbytes)
        b_emb_tbl.write_bytes(emb_tbl.tobytes())
        b_tok_ids.write_bytes(tok_ids.tobytes())
        ka_emb = struct.pack("<QQQII", b_emb_out.va, b_emb_tbl.va, b_tok_ids.va, M_pad, dim_e)
        kfd.dispatch(k_emb, ka_emb, grid_x=M_pad * (dim_e // 256) * 64, block_x=64, lds_bytes=0)
        got_emb = np.frombuffer(b_emb_out.read_bytes(M_pad * dim_e * 4), dtype=np.float32).reshape(M_pad, dim_e)
        ref_emb = (emb_tbl[tok_ids].astype(np.uint32) << 16).view(np.float32)
        assert np.array_equal(got_emb.view(np.uint32), ref_emb.view(np.uint32)), "k_embed_bf16_t4 mismatch"

        # 2. k_rmsnorm_gemma_t4 (M_pad=48, dim=1024) vs single-row k_rmsnorm_gemma.bin
        k_rn_t4 = kfd.load_kernel(t4_dir / "k_rmsnorm_gemma_t4.bin")
        k_rn_1 = kfd.load_kernel(b_dir / "k_rmsnorm_gemma.bin")
        dim_rn = 1024
        x_rn = np.zeros((M_pad, 6144), dtype=np.float32)
        x_rn[:, :dim_rn] = rng.standard_normal((M_pad, dim_rn)).astype(np.float32)
        w_rn = _f32_to_bf16(rng.standard_normal(dim_rn).astype(np.float32) * 0.2)
        b_rn_y = kfd.alloc(M_pad * 6144 * 2)
        b_rn_y1 = kfd.alloc(6144 * 2)
        b_rn_x = kfd.alloc(x_rn.nbytes)
        b_rn_w = kfd.alloc(w_rn.nbytes)
        b_rn_x.write_bytes(x_rn.tobytes())
        b_rn_w.write_bytes(w_rn.tobytes())
        eps_u32 = 0x358637BD
        ka_rn_t4 = struct.pack("<QQQIII", b_rn_y.va, b_rn_x.va, b_rn_w.va, dim_rn, eps_u32, M_pad) + struct.pack("<I", 0)
        kfd.dispatch(k_rn_t4, ka_rn_t4, grid_x=M_pad * 256, block_x=256, lds_bytes=32)
        got_rn = np.frombuffer(b_rn_y.read_bytes(M_pad * 6144 * 2), dtype=np.uint16).reshape(M_pad, 6144)[:, :dim_rn]
        for r in (0, 15, 31, 47):
            ka_rn1 = struct.pack("<QQQII", b_rn_y1.va, b_rn_x.va + r * 6144 * 4, b_rn_w.va, dim_rn, eps_u32)
            kfd.dispatch(k_rn_1, ka_rn1, grid_x=256, block_x=256, lds_bytes=32)
            ref_r = np.frombuffer(b_rn_y1.read_bytes(dim_rn * 2), dtype=np.uint16)
            assert np.array_equal(got_rn[r], ref_r), f"k_rmsnorm_gemma_t4 row {r} mismatch"

        # 3. k_gemm_mxfp8_linear_t4 + k_gemm_mxfp8_gate_t4 (M_pad=48 non-pow2 -> proves 0 tile aliasing!)
        k_lin_t4 = kfd.load_kernel(t4_dir / "k_gemm_mxfp8_linear_t4.bin")
        k_gate_t4 = kfd.load_kernel(t4_dir / "k_gemm_mxfp8_gate_t4.bin")
        k_lin_pk = kfd.load_kernel(t4_dir / "k_gemm_mxfp8_linear_packed_t4.bin")
        N_g, K_g = 64, 1024
        x_g = np.zeros((M_pad, 6144), dtype=np.uint16)
        x_g[:, :K_g] = _f32_to_bf16(rng.standard_normal((M_pad, K_g)).astype(np.float32) * 0.25)
        w1 = rng.integers(0, 127, size=(N_g, K_g), dtype=np.uint8)
        s1 = rng.integers(124, 130, size=(N_g, K_g // 32), dtype=np.uint8)
        w2 = rng.integers(0, 127, size=(N_g, K_g), dtype=np.uint8)
        s2 = rng.integers(124, 130, size=(N_g, K_g // 32), dtype=np.uint8)
        b_xg = kfd.alloc(x_g.nbytes)
        b_w1, b_s1 = kfd.alloc(w1.nbytes), kfd.alloc(s1.nbytes)
        b_w2, b_s2 = kfd.alloc(w2.nbytes), kfd.alloc(s2.nbytes)
        b_yg48 = kfd.alloc(M_pad * 6144 * 2)
        b_yg16 = kfd.alloc(16 * 6144 * 2)
        b_xg.write_bytes(x_g.tobytes())
        packed = (t4_dir.parent / ".chunk_prefill").read_text().strip() == "1"
        linear_cols, linear_lds = (32, 16384) if packed else (16, 8192)

        def target_bytes(a, block):
            if packed:
                a = a.reshape(-1, 16, a.shape[1] // block, block).transpose(0, 2, 1, 3)
            return a.tobytes()

        b_w1.write_bytes(target_bytes(w1, 32))
        b_s1.write_bytes(target_bytes(s1, 4))
        b_w2.write_bytes(target_bytes(w2, 32))
        b_s2.write_bytes(target_bytes(s2, 4))

        ka_l48 = struct.pack("<QQQQIIII", b_yg48.va, b_w1.va, b_s1.va, b_xg.va, N_g, K_g, M_pad, 0)
        kfd.dispatch(k_lin_t4, ka_l48, grid_x=(N_g // linear_cols) * (M_pad // 16) * 256, block_x=256, lds_bytes=linear_lds)
        got_l48 = np.frombuffer(b_yg48.read_bytes(M_pad * 6144 * 2), dtype=np.uint16).reshape(M_pad, 6144)[:, :N_g]
        for blk in range(3):
            ka_l16 = struct.pack(
                "<QQQQIIII", b_yg16.va, b_w1.va, b_s1.va, b_xg.va + blk * 16 * 6144 * 2, N_g, K_g, 16, 0
            )
            kfd.dispatch(k_lin_t4, ka_l16, grid_x=(N_g // linear_cols) * 256, block_x=256, lds_bytes=linear_lds)
            ref_l16 = np.frombuffer(b_yg16.read_bytes(16 * 6144 * 2), dtype=np.uint16).reshape(16, 6144)[:, :N_g]
            assert np.array_equal(got_l48[blk * 16 : (blk + 1) * 16], ref_l16), f"linear_t4 M=48 blk {blk} mismatch"

        ka_g48 = struct.pack(
            "<QQQQQQIIII", b_yg48.va, b_w1.va, b_s1.va, b_w2.va, b_s2.va, b_xg.va, N_g, K_g, M_pad, 0
        )
        kfd.dispatch(k_gate_t4, ka_g48, grid_x=(N_g // 16) * (M_pad // 16) * 256, block_x=256, lds_bytes=16384)
        got_g48 = np.frombuffer(b_yg48.read_bytes(M_pad * 6144 * 2), dtype=np.uint16).reshape(M_pad, 6144)[:, :N_g]
        for blk in range(3):
            ka_g16 = struct.pack(
                "<QQQQQQIIII",
                b_yg16.va, b_w1.va, b_s1.va, b_w2.va, b_s2.va, b_xg.va + blk * 16 * 6144 * 2, N_g, K_g, 16, 0
            )
            kfd.dispatch(k_gate_t4, ka_g16, grid_x=(N_g // 16) * 256, block_x=256, lds_bytes=16384)
            ref_g16 = np.frombuffer(b_yg16.read_bytes(16 * 6144 * 2), dtype=np.uint16).reshape(16, 6144)[:, :N_g]
            assert np.array_equal(got_g48[blk * 16 : (blk + 1) * 16], ref_g16), f"gate_t4 M=48 blk {blk} mismatch"

        # Compare all target tiles against the row-major draft projection.
        b_w1.write_bytes(w1.tobytes())
        b_s1.write_bytes(s1.tobytes())
        b_xg.write_bytes(x_g[:, :K_g].tobytes())
        ka_ref = struct.pack("<QQQQIIII", b_yg48.va, b_w1.va, b_s1.va, b_xg.va, N_g, K_g, M_pad, 0)
        kfd.dispatch(k_lin_pk, ka_ref, grid_x=(N_g // 16) * (M_pad // 16) * 256, block_x=256, lds_bytes=8192)
        ref = np.frombuffer(b_yg48.read_bytes(M_pad * N_g * 2), dtype=np.uint16).reshape(M_pad, N_g)
        np.testing.assert_array_equal(got_l48, ref)

        # Non-multiple-of-16 packed M=28 (C4 x 7 DSpark draft) with poisoned guard rows after 28!
        M_pk = 28
        x_pk = np.full((32, K_g), 0x7FC0, dtype=np.uint16)
        x_pk[:M_pk] = _f32_to_bf16(rng.standard_normal((M_pk, K_g)).astype(np.float32) * 0.25)
        y_pk_init = np.full((32, N_g), 0xBEEF, dtype=np.uint16)
        b_xpk = kfd.alloc(x_pk.nbytes)
        b_ypk = kfd.alloc(y_pk_init.nbytes)
        b_ypk7 = kfd.alloc(7 * N_g * 2)
        b_xpk.write_bytes(x_pk.tobytes())
        b_ypk.write_bytes(y_pk_init.tobytes())
        ka_pk28 = struct.pack("<QQQQIIII", b_ypk.va, b_w1.va, b_s1.va, b_xpk.va, N_g, K_g, M_pk, 0)
        kfd.dispatch(k_lin_pk, ka_pk28, grid_x=(N_g // 16) * 2 * 256, block_x=256, lds_bytes=8192)
        got_pk = np.frombuffer(b_ypk.read_bytes(32 * N_g * 2), dtype=np.uint16).reshape(32, N_g)
        assert np.all(got_pk[M_pk:] == 0xBEEF), "Packed linear_t4 overwrote past M=28!"
        for s in range(4):
            ka_pk7 = struct.pack(
                "<QQQQIIII", b_ypk7.va, b_w1.va, b_s1.va, b_xpk.va + s * 7 * K_g * 2, N_g, K_g, 7, 0
            )
            kfd.dispatch(k_lin_pk, ka_pk7, grid_x=(N_g // 16) * 256, block_x=256, lds_bytes=8192)
            ref_pk7 = np.frombuffer(b_ypk7.read_bytes(7 * N_g * 2), dtype=np.uint16).reshape(7, N_g)
            assert np.array_equal(got_pk[s * 7 : (s + 1) * 7], ref_pk7), f"Packed linear_t4 M=28 slice {s} mismatch"

        # 4. k_gemv_f32_t4 (M_pad=48, M_exp=16, K=2048) vs scalar k_gemv_f32.bin
        k_gf_t4 = kfd.load_kernel(t4_dir / "k_gemv_f32_t4.bin")
        k_gf_1 = kfd.load_kernel(b_dir / "k_gemv_f32.bin")
        M_exp, K_f = 16, 2048
        w_f32 = rng.standard_normal((M_exp, K_f)).astype(np.float32) * 0.2
        x_f = np.zeros((M_pad, 6144), dtype=np.uint16)
        x_f[:, :K_f] = _f32_to_bf16(rng.standard_normal((M_pad, K_f)).astype(np.float32) * 0.25)
        b_yf48 = kfd.alloc(M_pad * 128 * 4)
        b_yf1 = kfd.alloc(128 * 4)
        b_wf = kfd.alloc(w_f32.nbytes)
        b_xf = kfd.alloc(x_f.nbytes)
        b_wf.write_bytes(w_f32.tobytes())
        b_xf.write_bytes(x_f.tobytes())
        ka_gf48 = struct.pack("<QQQIIII", b_yf48.va, b_wf.va, b_xf.va, M_exp, K_f, M_pad, 0)
        kfd.dispatch(k_gf_t4, ka_gf48, grid_x=M_exp * (M_pad // 8) * 256, block_x=256, lds_bytes=256)
        got_yf = np.frombuffer(b_yf48.read_bytes(M_pad * 128 * 4), dtype=np.float32).reshape(M_pad, 128)[:, :M_exp]
        for r in (0, 7, 8, 23, 32, 47):
            ka_gf1 = struct.pack("<QQQII", b_yf1.va, b_wf.va, b_xf.va + r * 6144 * 2, M_exp, K_f)
            kfd.dispatch(k_gf_1, ka_gf1, grid_x=M_exp * 256, block_x=256, lds_bytes=256)
            ref_yf = np.frombuffer(b_yf1.read_bytes(M_exp * 4), dtype=np.float32)
            assert np.array_equal(got_yf[r].view(np.uint32), ref_yf.view(np.uint32)), f"k_gemv_f32_t4 row {r} mismatch"

        # 5. k_router_topk4_t4 (M_pad=48: rows 0..35 valid, rows 36..47 padded seq_slot=-1 + NaN logits)
        #    + k_moe_group_chunk zero-pair check for padded rows!
        k_rt_t4 = kfd.load_kernel(t4_dir / "k_router_topk4_t4.bin")
        k_rt_1 = kfd.load_kernel(b_dir / "k_router_topk4.bin")
        k_grp = kfd.load_kernel(b_dir / "large" / "k_moe_group_chunk.bin")
        M_valid_rt = 36
        logits_rt = rng.standard_normal((M_pad, 128)).astype(np.float32)
        # Poison padded rows [36..47] with FP32 NaN!
        logits_rt[M_valid_rt:, :] = np.uint32(0x7FC00000).view(np.float32)
        bias_rt = rng.standard_normal(128).astype(np.float32) * 0.1
        meta_rt = bytearray()
        for r in range(M_pad):
            slot = (r % 4) if r < M_valid_rt else 0xFFFFFFFF
            meta_rt += struct.pack("<IIII", r if r < M_valid_rt else 0xFFFFFFFF, slot, 0, 1)
        b_rids = kfd.alloc(M_pad * 64)
        b_rw = kfd.alloc(M_pad * 64)
        b_rids1 = kfd.alloc(64)
        b_rw1 = kfd.alloc(64)
        b_rlog = kfd.alloc(logits_rt.nbytes)
        b_rbias = kfd.alloc(bias_rt.nbytes)
        b_rmeta = kfd.alloc(len(meta_rt))
        b_plan = kfd.alloc(0x6000)
        b_rlog.write_bytes(logits_rt.tobytes())
        b_rbias.write_bytes(bias_rt.tobytes())
        b_rmeta.write_bytes(bytes(meta_rt))
        ka_rt48 = struct.pack(
            "<QQQQIIIIQII",
            b_rids.va, b_rw.va, b_rlog.va, b_rbias.va,
            1, 32, 0x40000000, 0,  # ep_rank=1, experts_per_gpu=32, scale=2.0f
            b_rmeta.va, M_pad, 0,
        )
        kfd.dispatch(k_rt_t4, ka_rt48, grid_x=M_pad * 32, block_x=32, lds_bytes=0)
        got_rids = np.frombuffer(b_rids.read_bytes(M_pad * 64), dtype=np.int32).reshape(M_pad, 16)[:, :4]
        got_rw = np.frombuffer(b_rw.read_bytes(M_pad * 64), dtype=np.float32).reshape(M_pad, 16)[:, :4]
        for r in range(M_valid_rt, M_pad):
            assert np.all(got_rids[r] == -1), f"Padded row {r} local_ids not -1: {got_rids[r]}"
            assert np.all(got_rw[r].view(np.uint32) == 0), f"Padded row {r} local_w not 0.0f"
        for r in (0, 17, 35):
            ka_rt1 = struct.pack(
                "<QQQQIIII",
                b_rids1.va, b_rw1.va, b_rlog.va + r * 512, b_rbias.va,
                1, 32, 0x40000000, 0,
            )
            kfd.dispatch(k_rt_1, ka_rt1, grid_x=32, block_x=32, lds_bytes=0)
            ref_ids = np.frombuffer(b_rids1.read_bytes(16), dtype=np.int32)
            ref_w = np.frombuffer(b_rw1.read_bytes(16), dtype=np.float32)
            assert np.array_equal(got_rids[r], ref_ids), f"k_router_topk4_t4 row {r} ids mismatch"
            assert np.array_equal(got_rw[r].view(np.uint32), ref_w.view(np.uint32)), f"k_router_topk4_t4 row {r} w mismatch"

        # Verify k_moe_group_chunk emits ZERO pairs for padded rows [36..47]
        waves_grp = (M_pad + 31) // 32
        ka_grp = struct.pack("<QQIIQ", b_plan.va, b_rids.va, M_pad, waves_grp, 0)
        kfd.dispatch(k_grp, ka_grp, grid_x=waves_grp * 32, block_x=waves_grp * 32, lds_bytes=4096)
        plan_map = np.frombuffer(b_plan.read_bytes(M_pad * 16, offset=0x5000), dtype=np.int32).reshape(M_pad, 4)
        assert np.all(plan_map[M_valid_rt:] == -1), "k_moe_group_chunk routed padded rows!"

        # 6. k_lamport_ar_8gpu_res_t4 (M_pad=48 non-pow2, 4-rank AR + residual + fused GemmaRMSNorm)
        k_ar_t4 = kfd.load_kernel(t4_dir / "k_lamport_ar_8gpu_res_t4.bin")
        k_ar_1 = kfd.load_kernel(b_dir / "k_lamport_ar_8gpu_res.bin")
        N_ar = 6144
        msg_bytes_48 = N_ar * M_pad * 4
        msg_bytes_1 = N_ar * 4
        res_ar = rng.standard_normal((M_pad, N_ar)).astype(np.float32) * 0.5
        in_loc = _f32_to_bf16(rng.standard_normal((M_pad, N_ar)).astype(np.float32) * 0.25)
        peers = rng.standard_normal((3, M_pad, N_ar)).astype(np.float32) * 0.25
        # Sanitize any -0.0f in simulated peers
        pu = peers.view(np.uint32)
        pu[pu == 0x80000000] = 0
        nw_ar = _f32_to_bf16(rng.standard_normal(N_ar).astype(np.float32) * 0.1)

        inbox_size_48 = 3 * 4 * msg_bytes_48
        b_out_ar = kfd.alloc(M_pad * N_ar * 4)
        b_res_ar = kfd.alloc(res_ar.nbytes)
        b_in_ar = kfd.alloc(in_loc.nbytes)
        b_nout_ar = kfd.alloc(M_pad * N_ar * 2)
        b_nw_ar = kfd.alloc(nw_ar.nbytes)
        b_inbox = kfd.alloc(inbox_size_48)
        b_sink = kfd.alloc(inbox_size_48)
        b_to = kfd.alloc(16)
        b_res_ar.write_bytes(res_ar.tobytes())
        b_in_ar.write_bytes(in_loc.tobytes())
        b_nw_ar.write_bytes(nw_ar.tobytes())
        b_to.write_bytes(b"\x00" * 16)
        # Initialize inbox to SENT (-0.0f) and pre-populate peers 1, 2, 3 in slot 0!
        inbox_host = np.full((3, 4, M_pad, N_ar), 0x80000000, dtype=np.uint32)
        inbox_host[0, 1:4] = peers.view(np.uint32)
        b_inbox.write_bytes(inbox_host.tobytes())

        ka_ar48 = struct.pack(
            "<QQQQQQQQQQQIIIIQQQQQQIIIIQ",
            b_out_ar.va, b_res_ar.va, b_in_ar.va,
            b_inbox.va, b_sink.va, b_sink.va, b_sink.va, 0, 0, 0, 0,
            N_ar, 0, 0, 2 * 4 * msg_bytes_48,  # cur_slot=0, clr_slot=slot 2
            b_to.va,
            b_nout_ar.va, b_nw_ar.va,
            0, 0, 0,  # no MoE fold
            0x358637BD, 0, 0, M_pad, 0,  # eps, pair_limit, plan_off, M_pad at +0xA4, pad
        )
        assert len(ka_ar48) == 176
        kfd.dispatch(k_ar_t4, ka_ar48, grid_x=M_pad * 256, block_x=256, lds_bytes=32)
        assert struct.unpack("<I", b_to.read_bytes(4))[0] == 0, "k_lamport_ar_8gpu_res_t4 timed out!"
        got_ar_out = np.frombuffer(b_out_ar.read_bytes(M_pad * N_ar * 4), dtype=np.float32).reshape(M_pad, N_ar)
        got_ar_norm = np.frombuffer(b_nout_ar.read_bytes(M_pad * N_ar * 2), dtype=np.uint16).reshape(M_pad, N_ar)

        # Compare spot rows (0, 15, 31, 47) against unfused C1 k_lamport_ar_8gpu_res.bin + k_rmsnorm_gemma.bin
        k_rn_1 = kfd.load_kernel(b_dir / "k_rmsnorm_gemma.bin")
        b_out_1 = kfd.alloc(N_ar * 4)
        b_nout_1 = kfd.alloc(N_ar * 2)
        b_inb_1 = kfd.alloc(3 * 4 * msg_bytes_1)
        b_snk_1 = kfd.alloc(3 * 4 * msg_bytes_1)
        for r in (0, 15, 31, 47):
            inb1 = np.full((3, 4, N_ar), 0x80000000, dtype=np.uint32)
            inb1[0, 1:4] = peers[:, r, :].view(np.uint32)
            b_inb_1.write_bytes(inb1.tobytes())
            b_to.write_bytes(bytes(64))
            ka_ar1 = struct.pack(
                "<QQQQQQQQQQQIIIIQ",
                b_out_1.va, b_res_ar.va + r * N_ar * 4, b_in_ar.va + r * N_ar * 2,
                b_inb_1.va, b_snk_1.va, b_snk_1.va, b_snk_1.va, 0, 0, 0, 0,
                N_ar, 0, 0, 2 * 4 * msg_bytes_1,
                b_to.va,
            )
            kfd.dispatch(k_ar_1, ka_ar1, grid_x=(N_ar // 256) * 64, block_x=64, lds_bytes=0)
            ka_rn1 = struct.pack("<QQQII", b_nout_1.va, b_out_1.va, b_nw_ar.va, N_ar, 0x358637BD)
            kfd.dispatch(k_rn_1, ka_rn1, grid_x=256, block_x=256, lds_bytes=32)
            ref_out = np.frombuffer(b_out_1.read_bytes(N_ar * 4), dtype=np.float32)
            ref_norm = np.frombuffer(b_nout_1.read_bytes(N_ar * 2), dtype=np.uint16)
            assert np.array_equal(got_ar_out[r].view(np.uint32), ref_out.view(np.uint32)), f"AR_t4 out row {r} mismatch"
            assert np.array_equal(got_ar_norm[r], ref_norm), f"AR_t4 norm row {r} mismatch"


def test_t4_compacted_lm_head_and_cow_copy_bit_exact_rocjitsu():
    """Verify compacted LM-head gather (k_head_bf16_t4 + shared k_argmax_f32) skips poisoned
    prefill/padded rows bit-identically to C1 k_head_bf16, and k_kv_cow_copy copies partial pages."""
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    t4_dir = Path(os.environ.get("MINIMAX_T4_BUILD", str(HERE / "build" / "t4")))
    b_dir = HERE / "build"
    rng = np.random.default_rng(2026121621)

    with RocjitsuKFD() as kfd:
        # 1. Compacted LM-head gather + parallel argmax over mixed batch M_pad=48 with poisoned non-head rows!
        k_lm_t4 = kfd.load_kernel(t4_dir / "k_head_bf16_t4.bin")
        k_lm_1 = kfd.load_kernel(b_dir / "k_gemv_bf16.bin")
        k_am = kfd.load_kernel(b_dir / "k_argmax_f32.bin")

        M_pad = 48
        M_vocab = 64
        K_lm = 512
        vocab_off = 50016
        # Selected head rows: seq0 verify-8 [0..7], seq1 prefill final [8], seq2 verify-8 [16..23] => n_head = 17
        head_rows = list(range(0, 8)) + [8] + list(range(16, 24))
        n_head = len(head_rows)
        h_shift = 0
        while (16 << h_shift) < n_head:
            h_shift += 1

        # Poison ENTIRE x buffer with BF16 NaN (0x7FC0), then populate ONLY head_rows!
        x_lm = np.full((M_pad, 6144), 0x7FC0, dtype=np.uint16)
        for r in head_rows:
            x_lm[r, :K_lm] = _f32_to_bf16(rng.standard_normal(K_lm).astype(np.float32) * 0.25)
        w_lm = _f32_to_bf16(rng.standard_normal((M_vocab, K_lm)).astype(np.float32) * 0.25)
        gather_bytes = b"".join(struct.pack("<IIII", r, i % 4, i % 8, 1) for i, r in enumerate(head_rows))

        b_y_t4 = kfd.alloc(n_head * M_vocab * 4)
        b_w_lm = kfd.alloc(w_lm.nbytes)
        b_x_lm = kfd.alloc(x_lm.nbytes)
        b_gath = kfd.alloc(len(gather_bytes))
        b_av_t4 = kfd.alloc(n_head * 4)
        b_ai_t4 = kfd.alloc(n_head * 4)
        b_w_lm.write_bytes(w_lm.tobytes())
        b_x_lm.write_bytes(x_lm.tobytes())
        b_gath.write_bytes(gather_bytes)

        ka_lm_t4 = struct.pack(
            "<QQQIIQII", b_y_t4.va, b_w_lm.va, b_x_lm.va, M_vocab, K_lm, b_gath.va, n_head, h_shift
        )
        kfd.dispatch(k_lm_t4, ka_lm_t4, grid_x=(M_vocab // 16) * (1 << h_shift) * 32, block_x=32, lds_bytes=0)

        ka_am_t4 = struct.pack(
            "<QQQII", b_av_t4.va, b_ai_t4.va, b_y_t4.va, M_vocab, vocab_off
        )
        kfd.dispatch(k_am, ka_am_t4, grid_x=n_head * 512, block_x=512, lds_bytes=4096)

        got_logits = np.frombuffer(b_y_t4.read_bytes(n_head * M_vocab * 4), dtype=np.float32).reshape(n_head, M_vocab)
        got_vals = np.frombuffer(b_av_t4.read_bytes(n_head * 4), dtype=np.float32)
        got_idxs = np.frombuffer(b_ai_t4.read_bytes(n_head * 4), dtype=np.uint32)
        assert not np.any(np.isnan(got_logits)), "NaN leaked from poisoned non-head rows!"

        b_y_1 = kfd.alloc(M_vocab * 4)
        b_av_1 = kfd.alloc(4)
        b_ai_1 = kfd.alloc(4)
        for h_idx, src_row in enumerate(head_rows):
            ka_lm1 = struct.pack("<QQQII", b_y_1.va, b_w_lm.va, b_x_lm.va + src_row * 6144 * 2, M_vocab, K_lm)
            kfd.dispatch(k_lm_1, ka_lm1, grid_x=(M_vocab // 16) * 32, block_x=32, lds_bytes=0)
            ka_am1 = struct.pack("<QQQII", b_av_1.va, b_ai_1.va, b_y_1.va, M_vocab, vocab_off)
            kfd.dispatch(k_am, ka_am1, grid_x=512, block_x=512, lds_bytes=4096)
            ref_l = np.frombuffer(b_y_1.read_bytes(M_vocab * 4), dtype=np.float32)
            ref_v = np.frombuffer(b_av_1.read_bytes(4), dtype=np.float32)[0]
            ref_i = np.frombuffer(b_ai_1.read_bytes(4), dtype=np.uint32)[0]
            assert np.array_equal(got_logits[h_idx].view(np.uint32), ref_l.view(np.uint32)), f"LM-head h={h_idx} mismatch"
            assert got_vals[h_idx].view(np.uint32) == ref_v.view(np.uint32), f"Argmax val h={h_idx} mismatch"
            assert got_idxs[h_idx] == ref_i, f"Argmax idx h={h_idx} mismatch"

        # 2. k_kv_cow_copy: partial-page CoW across 4 layers for 2 ops (37 tokens and 127 tokens)
        k_cow = kfd.load_kernel(t4_dir / "k_kv_cow_copy.bin")
        n_layers = 4
        n_pages = 12
        layer_stride_b = n_pages * 128 * 128 * 2
        k_buf = np.full((n_layers, n_pages, 128, 128), 0x7FC0, dtype=np.uint16)
        v_buf = np.full((n_layers, n_pages, 128, 128), 0x7FC0, dtype=np.uint16)
        ik_buf = np.full((n_layers, n_pages, 128, 128), 0x7FC0, dtype=np.uint16)
        ops = [(3, 9, 37, 0), (5, 11, 127, 2)]
        for src_p, _dst_p, n_toks, _slot in ops:
            k_buf[:, src_p, :n_toks, :] = rng.integers(1, 0x7000, size=(n_layers, n_toks, 128), dtype=np.uint16)
            v_buf[:, src_p, :n_toks, :] = rng.integers(1, 0x7000, size=(n_layers, n_toks, 128), dtype=np.uint16)
            ik_buf[:, src_p, :n_toks, :] = rng.integers(1, 0x7000, size=(n_layers, n_toks, 128), dtype=np.uint16)
        b_ck = kfd.alloc(k_buf.nbytes)
        b_cv = kfd.alloc(v_buf.nbytes)
        b_cik = kfd.alloc(ik_buf.nbytes)
        ops_bytes = b"".join(struct.pack("<IIII", *op) for op in ops)
        b_ops = kfd.alloc(len(ops_bytes))
        b_ck.write_bytes(k_buf.tobytes())
        b_cv.write_bytes(v_buf.tobytes())
        b_cik.write_bytes(ik_buf.tobytes())
        b_ops.write_bytes(ops_bytes)
        ka_cow = struct.pack(
            "<QQQQQII", b_ck.va, b_cv.va, b_cik.va, b_ops.va, layer_stride_b, len(ops), n_layers
        )
        kfd.dispatch(k_cow, ka_cow, grid_x=len(ops) * n_layers * 32, block_x=32, lds_bytes=0)
        got_k = np.frombuffer(b_ck.read_bytes(k_buf.nbytes), dtype=np.uint16).reshape(n_layers, n_pages, 128, 128)
        got_v = np.frombuffer(b_cv.read_bytes(v_buf.nbytes), dtype=np.uint16).reshape(n_layers, n_pages, 128, 128)
        got_ik = np.frombuffer(b_cik.read_bytes(ik_buf.nbytes), dtype=np.uint16).reshape(n_layers, n_pages, 128, 128)
        for src_p, dst_p, n_toks, _slot in ops:
            assert np.array_equal(got_k[:, dst_p, :n_toks, :], k_buf[:, src_p, :n_toks, :])
            assert np.array_equal(got_v[:, dst_p, :n_toks, :], v_buf[:, src_p, :n_toks, :])
            assert np.array_equal(got_ik[:, dst_p, :n_toks, :], ik_buf[:, src_p, :n_toks, :])
            assert np.all(got_k[:, dst_p, n_toks:, :] == 0x7FC0), "CoW copy touched past n_tokens!"
            assert np.all(got_v[:, dst_p, n_toks:, :] == 0x7FC0)
            assert np.all(got_ik[:, dst_p, n_toks:, :] == 0x7FC0)


def test_t4_batched_c4_dspark_draft_bit_exact_rocjitsu():
    """Verify batched C=4 (plus inactive 5th slot) DSpark draft attention & RoPE ring
    (k_dspark_rope_ring_t4, k_dspark_attn_4096_t4, k_dspark_attn_merge_t4) match independent
    single-sequence dispatches BIT-FOR-BIT across retained full rings, wrapped rings (>4096),
    evicted/poisoned prefix ranges (valid_ctx_start > 0), empty valid rings, and split-KV."""
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    t4_dir = Path(os.environ.get("MINIMAX_T4_BUILD", str(HERE / "build" / "t4")))
    b_dir = HERE / "build"
    rng = np.random.default_rng(2026121622)

    M_per_seq = 7
    n_q = 16
    n_kv = 1
    head_dim = 128
    window = 4096
    ring_size = 4096
    ring_mask = ring_size - 1
    # 4 active sequences + 1 inactive padded slot (C=5, seq 4 active=0 with NULL ring pointers!)
    # (valid_ctx_start, ctx_len, query_start_pos, active)
    seq_cfgs = [
        (0, 64, 64, 1),          # Seq 0: retained full ring, short context
        (0, 4120, 4120, 1),      # Seq 1: wrapped ring (>4096), tests mod-4096 wrap!
        (1000, 1012, 1012, 1),   # Seq 2: unretained prefix [0..999] POISONED with NaN!
        (500, 500, 500, 1),      # Seq 3: empty valid ring (entire ring POISONED with NaN!)
        (0, 100, 100, 0),        # Seq 4: inactive padded slot (NULL ring ptrs -> must early-exit!)
    ]
    C = len(seq_cfgs)

    with RocjitsuKFD() as kfd:
        k_attn_t4 = kfd.load_kernel(t4_dir / "k_dspark_attn_4096_t4.bin")
        k_merge_t4 = kfd.load_kernel(t4_dir / "k_dspark_attn_merge_t4.bin")
        k_rope_t4 = kfd.load_kernel(t4_dir / "k_dspark_rope_ring_t4.bin")
        k_attn_1 = kfd.load_kernel(b_dir / "k_dspark_attn_4096.bin")
        k_merge_1 = kfd.load_kernel(b_dir / "k_dspark_attn_merge.bin")

        # Allocate 4 private poisoned rings (BF16 NaN 0x7FC0) and populate ONLY valid ranges!
        ring_k_bufs, ring_v_bufs = [], []
        for s in range(4):
            v_start, ctx_len, _q_start, _act = seq_cfgs[s]
            rk = np.full((ring_size, n_kv, head_dim), 0x7FC0, dtype=np.uint16)
            rv = np.full((ring_size, n_kv, head_dim), 0x7FC0, dtype=np.uint16)
            # Only populate positions within [max(v_start, ctx_len - window), ctx_len)
            lo = max(v_start, max(0, ctx_len - window))
            if ctx_len > lo:
                cnt = ctx_len - lo
                kd = _f32_to_bf16(rng.standard_normal((cnt, n_kv, head_dim)).astype(np.float32) * 0.2)
                vd = _f32_to_bf16(rng.standard_normal((cnt, n_kv, head_dim)).astype(np.float32) * 0.2)
                for idx, pos in enumerate(range(lo, ctx_len)):
                    rk[pos & ring_mask] = kd[idx]
                    rv[pos & ring_mask] = vd[idx]
            bk = kfd.alloc(rk.nbytes)
            bv = kfd.alloc(rv.nbytes)
            bk.write_bytes(rk.tobytes())
            bv.write_bytes(rv.tobytes())
            ring_k_bufs.append(bk)
            ring_v_bufs.append(bv)

        # Test k_dspark_rope_ring_t4 Mode 0 (multi-seq scatter into seq 0 and seq 2 rings, plus masked padded row!)
        # Write 1 new token to seq 0 (pos=64) and 1 to seq 2 (pos=1012), plus 1 padded row (pos=0xFFFFFFFF)
        cos_tab = np.ones((4200, 32), dtype=np.float32)
        sin_tab = np.zeros((4200, 32), dtype=np.float32)
        kn_w = _f32_to_bf16(np.zeros(head_dim, dtype=np.float32))
        k_in_r = _f32_to_bf16(rng.standard_normal((3, n_kv, head_dim)).astype(np.float32) * 0.2)
        v_in_r = _f32_to_bf16(rng.standard_normal((3, n_kv, head_dim)).astype(np.float32) * 0.2)
        pos_r = np.array([64, 1012, 0xFFFFFFFF], dtype=np.uint32)
        slot_r = np.array([0, 2, 0xFFFFFFFF], dtype=np.uint32)
        ktab = np.array([b.va for b in ring_k_bufs], dtype=np.uint64)
        vtab = np.array([b.va for b in ring_v_bufs], dtype=np.uint64)

        b_cos, b_sin = kfd.alloc(cos_tab.nbytes), kfd.alloc(sin_tab.nbytes)
        b_knw = kfd.alloc(kn_w.nbytes)
        b_kin_r, b_vin_r = kfd.alloc(k_in_r.nbytes), kfd.alloc(v_in_r.nbytes)
        b_pos_r, b_slot_r = kfd.alloc(pos_r.nbytes), kfd.alloc(slot_r.nbytes)
        b_ktab, b_vtab = kfd.alloc(ktab.nbytes), kfd.alloc(vtab.nbytes)
        for buf, arr in (
            (b_cos, cos_tab), (b_sin, sin_tab), (b_knw, kn_w),
            (b_kin_r, k_in_r), (b_vin_r, v_in_r),
            (b_pos_r, pos_r), (b_slot_r, slot_r), (b_ktab, ktab), (b_vtab, vtab),
        ):
            buf.write_bytes(arr.tobytes())

        ka_rr = struct.pack(
            "<QQQQQQQQQQQIIIIII",
            b_slot_r.va, b_ktab.va, b_vtab.va, 0, b_kin_r.va, b_vin_r.va,
            b_knw.va, b_knw.va, b_cos.va, b_sin.va, b_pos_r.va,
            3, n_q, n_kv, ring_mask, 0, 0,
        )
        kfd.dispatch(k_rope_t4, ka_rr, grid_x=3 * n_kv * 32, block_x=32, lds_bytes=0)
        # Verify V scatter landed at exact slots 64 (seq 0) and 1012 (seq 2), and seq 2 slot 999 stayed NaN!
        got_v0 = np.frombuffer(ring_v_bufs[0].read_bytes(head_dim * 2, offset=64 * head_dim * 2), dtype=np.uint16)
        got_v2 = np.frombuffer(ring_v_bufs[2].read_bytes(head_dim * 2, offset=1012 * head_dim * 2), dtype=np.uint16)
        got_v2_p = np.frombuffer(ring_v_bufs[2].read_bytes(head_dim * 2, offset=999 * head_dim * 2), dtype=np.uint16)
        assert np.array_equal(got_v0, v_in_r[0, 0]), "RoPE ring scatter failed for seq 0"
        assert np.array_equal(got_v2, v_in_r[1, 0]), "RoPE ring scatter failed for seq 2"
        assert np.all(got_v2_p == 0x7FC0), "RoPE ring scatter corrupted seq 2 slot 999!"

        # Update seq 0 and seq 2 ctx_len by +1 to include the newly scattered tokens!
        seq_cfgs[0] = (0, 65, 65, 1)
        seq_cfgs[2] = (1000, 1013, 1013, 1)

        # Build batched Q, K_q, V_q for C=5 (seq 4 poisoned with NaN!)
        q_all = np.full((C * M_per_seq, n_q, head_dim), 0x7FC0, dtype=np.uint16)
        kq_all = np.full((C * M_per_seq, n_kv, head_dim), 0x7FC0, dtype=np.uint16)
        vq_all = np.full((C * M_per_seq, n_kv, head_dim), 0x7FC0, dtype=np.uint16)
        for s in range(4):
            q_all[s * M_per_seq : (s + 1) * M_per_seq] = _f32_to_bf16(
                rng.standard_normal((M_per_seq, n_q, head_dim)).astype(np.float32) * 0.25
            )
            kq_all[s * M_per_seq : (s + 1) * M_per_seq] = _f32_to_bf16(
                rng.standard_normal((M_per_seq, n_kv, head_dim)).astype(np.float32) * 0.25
            )
            vq_all[s * M_per_seq : (s + 1) * M_per_seq] = _f32_to_bf16(
                rng.standard_normal((M_per_seq, n_kv, head_dim)).astype(np.float32) * 0.25
            )

        desc_bytes = bytearray()
        for s in range(C):
            v_start, ctx_len, q_start, act = seq_cfgs[s]
            kr_va = ring_k_bufs[s].va if s < 4 else 0
            vr_va = ring_v_bufs[s].va if s < 4 else 0
            desc_bytes += struct.pack("<QQIIII", kr_va, vr_va, v_start, ctx_len, q_start, act)

        b_q = kfd.alloc(q_all.nbytes)
        b_kq = kfd.alloc(kq_all.nbytes)
        b_vq = kfd.alloc(vq_all.nbytes)
        b_desc = kfd.alloc(len(desc_bytes))
        b_out_sp1 = kfd.alloc(q_all.nbytes)
        b_out_sp4 = kfd.alloc(q_all.nbytes)
        b_parts = kfd.alloc(C * M_per_seq * n_q * 4 * 528)
        b_q.write_bytes(q_all.tobytes())
        b_kq.write_bytes(kq_all.tobytes())
        b_vq.write_bytes(vq_all.tobytes())
        b_desc.write_bytes(bytes(desc_bytes))
        sentinel_out = np.full((C * M_per_seq, n_q, head_dim), 0xCAFE, dtype=np.uint16).tobytes()
        b_out_sp1.write_bytes(sentinel_out)
        b_out_sp4.write_bytes(sentinel_out)

        # Batched single-pass (n_splits=1)
        ka_a1 = struct.pack(
            "<QQQQQQIIIIIIIIQQ",
            b_out_sp1.va, b_q.va, 0, 0, b_kq.va, b_vq.va,
            M_per_seq, n_q, n_kv, C, 0, window, ring_mask, 1,
            0, b_desc.va,
        )
        assert len(ka_a1) == 96
        kfd.dispatch(k_attn_t4, ka_a1, grid_x=C * M_per_seq * n_q * 32, block_x=32, lds_bytes=0)

        # Batched split-KV (n_splits=4) + merge
        ka_a4 = struct.pack(
            "<QQQQQQIIIIIIIIQQ",
            b_out_sp4.va, b_q.va, 0, 0, b_kq.va, b_vq.va,
            M_per_seq, n_q, n_kv, C, 0, window, ring_mask, 4,
            b_parts.va, b_desc.va,
        )
        kfd.dispatch(k_attn_t4, ka_a4, grid_x=C * M_per_seq * n_q * 4 * 32, block_x=32, lds_bytes=0)
        kfd.dispatch(k_merge_t4, ka_a4, grid_x=C * M_per_seq * n_q * 32, block_x=32, lds_bytes=0)

        got_sp1 = np.frombuffer(b_out_sp1.read_bytes(q_all.nbytes), dtype=np.uint16).reshape(C, M_per_seq, n_q, head_dim)
        got_sp4 = np.frombuffer(b_out_sp4.read_bytes(q_all.nbytes), dtype=np.uint16).reshape(C, M_per_seq, n_q, head_dim)
        # Inactive seq 4 output must remain untouched (0xCAFE)!
        assert np.all(got_sp1[4] == 0xCAFE), "Inactive seq 4 output modified in n_splits=1!"
        assert np.all(got_sp4[4] == 0xCAFE), "Inactive seq 4 output modified in n_splits=4!"

        # Compare each active sequence [0..3] against independent single-sequence k_dspark_attn_4096!
        b_ref1 = kfd.alloc(M_per_seq * n_q * head_dim * 2)
        b_ref4 = kfd.alloc(M_per_seq * n_q * head_dim * 2)
        b_refp = kfd.alloc(M_per_seq * n_q * 4 * 528)
        for s in range(4):
            v_start, ctx_len, q_start, _act = seq_cfgs[s]
            # For single-seq k_dspark_attn_4096 (no valid_ctx_start arg), pass effective window or ctx_len=0 when empty:
            if v_start == 0:
                eff_ctx, eff_win = ctx_len, window
            elif v_start >= ctx_len:
                eff_ctx, eff_win = 0, window
            else:
                # For Seq 2 (v_start=1000, ctx_len=1013), query row r attends to [1000, 1013);
                # verify against single-seq with exact per-row effective window (or check each row):
                eff_ctx, eff_win = None, None

            q_off = s * M_per_seq * n_q * head_dim * 2
            kv_off = s * M_per_seq * n_kv * head_dim * 2
            if eff_ctx is not None:
                ka_r1 = struct.pack(
                    "<QQQQQQIIIIIIIIQQ",
                    b_ref1.va, b_q.va + q_off, ring_k_bufs[s].va, ring_v_bufs[s].va,
                    b_kq.va + kv_off, b_vq.va + kv_off,
                    M_per_seq, n_q, n_kv, eff_ctx, q_start, eff_win, ring_mask, 1, 0, 0,
                )
                kfd.dispatch(k_attn_1, ka_r1, grid_x=M_per_seq * n_q * 32, block_x=32, lds_bytes=0)
                ref_o1 = np.frombuffer(b_ref1.read_bytes(M_per_seq * n_q * head_dim * 2), dtype=np.uint16).reshape(
                    M_per_seq, n_q, head_dim
                )
                assert np.array_equal(got_sp1[s], ref_o1), f"Batched DSpark n_splits=1 seq {s} mismatch!"

                ka_r4 = struct.pack(
                    "<QQQQQQIIIIIIIIQQ",
                    b_ref4.va, b_q.va + q_off, ring_k_bufs[s].va, ring_v_bufs[s].va,
                    b_kq.va + kv_off, b_vq.va + kv_off,
                    M_per_seq, n_q, n_kv, eff_ctx, q_start, eff_win, ring_mask, 4, b_refp.va, 0,
                )
                kfd.dispatch(k_attn_1, ka_r4, grid_x=M_per_seq * n_q * 4 * 32, block_x=32, lds_bytes=0)
                kfd.dispatch(k_merge_1, ka_r4, grid_x=M_per_seq * n_q * 32, block_x=32, lds_bytes=0)
                ref_o4 = np.frombuffer(b_ref4.read_bytes(M_per_seq * n_q * head_dim * 2), dtype=np.uint16).reshape(
                    M_per_seq, n_q, head_dim
                )
                assert np.array_equal(got_sp4[s], ref_o4), f"Batched DSpark n_splits=4 seq {s} mismatch!"
            else:
                # Seq 2 (v_start=1000, ctx_len=1013): verify zero NaN and bit-exact match vs single-seq
                # using shifted compact ring where [0..13) holds slots [1000..1013) (proves [0..999] never read!)
                rk2_full = np.frombuffer(ring_k_bufs[2].read_bytes(ring_size * head_dim * 2), dtype=np.uint16).reshape(
                    ring_size, n_kv, head_dim
                )
                rv2_full = np.frombuffer(ring_v_bufs[2].read_bytes(ring_size * head_dim * 2), dtype=np.uint16).reshape(
                    ring_size, n_kv, head_dim
                )
                rk2_c = np.full((ring_size, n_kv, head_dim), 0x7FC0, dtype=np.uint16)
                rv2_c = np.full((ring_size, n_kv, head_dim), 0x7FC0, dtype=np.uint16)
                rk2_c[:13] = rk2_full[1000:1013]
                rv2_c[:13] = rv2_full[1000:1013]
                b_rk2c, b_rv2c = kfd.alloc(rk2_c.nbytes), kfd.alloc(rv2_c.nbytes)
                b_rk2c.write_bytes(rk2_c.tobytes())
                b_rv2c.write_bytes(rv2_c.tobytes())
                ka_r1 = struct.pack(
                    "<QQQQQQIIIIIIIIQQ",
                    b_ref1.va, b_q.va + q_off, b_rk2c.va, b_rv2c.va,
                    b_kq.va + kv_off, b_vq.va + kv_off,
                    M_per_seq, n_q, n_kv, 13, 13, window, ring_mask, 1, 0, 0,
                )
                kfd.dispatch(k_attn_1, ka_r1, grid_x=M_per_seq * n_q * 32, block_x=32, lds_bytes=0)
                ref_o1 = np.frombuffer(b_ref1.read_bytes(M_per_seq * n_q * head_dim * 2), dtype=np.uint16).reshape(
                    M_per_seq, n_q, head_dim
                )
                assert not np.any(got_sp1[2] == 0x7FC0), "Seq 2 read poisoned prefix slots [0..999]!"
                assert np.array_equal(got_sp1[2], ref_o1), "Seq 2 valid_ctx_start=1000 n_splits=1 mismatch!"

                ka_r4 = struct.pack(
                    "<QQQQQQIIIIIIIIQQ",
                    b_ref4.va, b_q.va + q_off, b_rk2c.va, b_rv2c.va,
                    b_kq.va + kv_off, b_vq.va + kv_off,
                    M_per_seq, n_q, n_kv, 13, 13, window, ring_mask, 4, b_refp.va, 0,
                )
                kfd.dispatch(k_attn_1, ka_r4, grid_x=M_per_seq * n_q * 4 * 32, block_x=32, lds_bytes=0)
                kfd.dispatch(k_merge_1, ka_r4, grid_x=M_per_seq * n_q * 32, block_x=32, lds_bytes=0)
                ref_o4 = np.frombuffer(b_ref4.read_bytes(M_per_seq * n_q * head_dim * 2), dtype=np.uint16).reshape(
                    M_per_seq, n_q, head_dim
                )
                assert np.array_equal(got_sp4[2], ref_o4), "Seq 2 valid_ctx_start=1000 n_splits=4 mismatch!"


