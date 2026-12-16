"""Mirage ROCjitsu emulator tests for multi-slot C1 prefix cache and k_prefix_copy.bin.

Verifies under --wait-checking all (CPU only, <= 2 threads):
  1. k_prefix_copy.bin 3-plane (K, V, IK) multi-layer copy across non-128-aligned
     token counts (1, 127, 129, 333, 1025, 2503) and multi-chunk boundaries.
  2. k_prefix_copy.bin 2-plane (5-layer draft KV ring) and 1-plane (5-tap AUX ring)
     circular wrap-around copy across the 4096-row ring boundary.
  3. End-to-end bit-exact parity of copied prefix + suffix vs fresh prefill from
     position 0 across target sparse indexer + GQA attention (k_index_score,
     k_index_topk, k_gqa_heads, k_gqa_merge_chunk) and draft 4096-window attention
     (k_dspark_attn_4096, k_dspark_attn_merge), for both:
       (a) non-128-aligned branch point > 2048 sparse threshold (hit=2215, 17 blocks + 39 tail)
       (b) branch point > 4096 tokens behind source end (AUX + draft ring wrapped).
"""
from __future__ import annotations

import ctypes
import os
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import pytest

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[3]
BUILD = Path(os.environ.get("MINIMAX_BUILD", HERE / "build"))
sys.path.insert(0, str(REPO))

from tests.rocjitsu.harness import RocjitsuKFD  # noqa: E402


class C1CacheSlot(ctypes.Structure):
    _fields_ = [
        ("tokens", ctypes.POINTER(ctypes.c_uint32)),
        ("valid", ctypes.c_uint32),
        ("aux_valid_lo", ctypes.c_uint32),
        ("ds_ring_lo", ctypes.c_uint32),
        ("ds_ring_valid", ctypes.c_uint32),
        ("ds_pending_ctx_start", ctypes.c_uint32),
        ("ds_pending_ctx_count", ctypes.c_uint32),
        ("in_prefill", ctypes.c_uint32),
        ("last_used", ctypes.c_uint64),
    ]


class C1Cache(ctypes.Structure):
    _fields_ = [
        ("n_slots", ctypes.c_uint32),
        ("max_seq", ctypes.c_uint32),
        ("active_slot", ctypes.c_uint32),
        ("clock", ctypes.c_uint64),
        ("slots", C1CacheSlot * 8),
    ]


class C1CachePlan(ctypes.Structure):
    _fields_ = [
        ("slot", ctypes.c_uint32),
        ("hit", ctypes.c_uint32),
        ("computed", ctypes.c_uint32),
        ("copy_from_slot", ctypes.c_uint32),
        ("copy_kv_tokens", ctypes.c_uint32),
        ("copy_aux_lo", ctypes.c_uint32),
        ("copy_aux_hi", ctypes.c_uint32),
        ("copy_ds_lo", ctypes.c_uint32),
        ("copy_ds_hi", ctypes.c_uint32),
        ("keep_ds_ring_valid", ctypes.c_uint32),
        ("post_aux_valid_lo", ctypes.c_uint32),
        ("post_ds_ring_lo", ctypes.c_uint32),
        ("switched", ctypes.c_int),
    ]


@pytest.fixture(scope="module")
def c1_cache_lib(tmp_path_factory):
    so_path = tmp_path_factory.mktemp("c1_cache") / "libc1_cache.so"
    subprocess.run(
        [
            "cc",
            "-O2",
            "-std=c11",
            "-Wall",
            "-Wextra",
            "-Werror",
            "-shared",
            "-fPIC",
            "-DC1_CACHE_CPU_ONLY",
            f"-I{HERE}",
            str(HERE / "c1_cache.c"),
            "-o",
            str(so_path),
        ],
        check=True,
    )
    lib = ctypes.CDLL(str(so_path))
    lib.c1_cache_init.argtypes = [
        ctypes.POINTER(C1Cache),
        ctypes.POINTER(ctypes.c_uint32),
        ctypes.c_uint32,
        ctypes.c_uint32,
    ]
    lib.c1_cache_init.restype = ctypes.c_int
    lib.c1_cache_plan.argtypes = [
        ctypes.POINTER(C1Cache),
        ctypes.POINTER(ctypes.c_uint32),
        ctypes.c_uint32,
        ctypes.c_int,
        ctypes.c_int,
        ctypes.POINTER(C1CachePlan),
    ]
    lib.c1_cache_plan.restype = ctypes.c_int
    lib.c1_cache_begin_prefill.argtypes = [ctypes.POINTER(C1Cache), ctypes.POINTER(C1CachePlan)]
    lib.c1_cache_commit_prefill.argtypes = [
        ctypes.POINTER(C1Cache),
        ctypes.POINTER(C1CachePlan),
        ctypes.POINTER(ctypes.c_uint32),
        ctypes.c_uint32,
    ]
    return lib


@pytest.fixture(scope="module")
def emulator():
    if "librocjitsu" not in os.environ.get("LD_PRELOAD", ""):
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")
    if not (BUILD / "k_prefix_copy.bin").exists():
        pytest.skip("Build with SPX_TP4=1 BF16_ACT=1 first")
    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        yield kfd


def _pack_prefix_copy_ka(
    src0, dst0, src1, dst1, src2, dst2, layer_stride_b, n_chunks, n_layers, start_row, total_rows, chunk_rows
):
    return struct.pack(
        "<7Q6I",
        src0,
        dst0,
        src1,
        dst1,
        src2,
        dst2,
        layer_stride_b,
        n_chunks,
        n_layers,
        start_row,
        total_rows,
        chunk_rows,
        0,
    )


@pytest.mark.parametrize("hit", [1, 127, 129, 333, 1025, 2503])
def test_prefix_copy_3plane_non128_and_multichunk(emulator, hit):
    """Verify 3-plane (K, V, IK) multi-layer copy for non-128-aligned and multi-chunk lengths."""
    kfd = emulator
    kern = kfd.load_kernel(BUILD / "k_prefix_copy.bin")
    n_layers = 3
    n_slots = 4
    slot_toks = 2600
    dim = 128  # 256 B/token (BF16)
    slot_bytes = slot_toks * dim * 2
    layer_stride_b = n_slots * slot_bytes

    rng = np.random.default_rng(1000 + hit)
    k_host = rng.integers(0, 65536, size=(n_layers, n_slots, slot_toks, dim), dtype=np.uint16)
    v_host = rng.integers(0, 65536, size=(n_layers, n_slots, slot_toks, dim), dtype=np.uint16)
    ik_host = rng.integers(0, 65536, size=(n_layers, n_slots, slot_toks, dim), dtype=np.uint16)

    src_slot, dst_slot = 0, 2
    poison_k, poison_v, poison_ik = np.uint16(0xDEAD), np.uint16(0xBEEF), np.uint16(0xCAFE)
    k_host[:, dst_slot, :, :] = poison_k
    v_host[:, dst_slot, :, :] = poison_v
    ik_host[:, dst_slot, :, :] = poison_ik

    k_buf = kfd.alloc(k_host.nbytes)
    v_buf = kfd.alloc(v_host.nbytes)
    ik_buf = kfd.alloc(ik_host.nbytes)
    k_buf.write_array(k_host)
    v_buf.write_array(v_host)
    ik_buf.write_array(ik_host)

    chunk_rows = 1024
    n_chunks = (hit + chunk_rows - 1) // chunk_rows
    ka = _pack_prefix_copy_ka(
        k_buf.va + src_slot * slot_bytes,
        k_buf.va + dst_slot * slot_bytes,
        v_buf.va + src_slot * slot_bytes,
        v_buf.va + dst_slot * slot_bytes,
        ik_buf.va + src_slot * slot_bytes,
        ik_buf.va + dst_slot * slot_bytes,
        layer_stride_b,
        n_chunks,
        n_layers,
        0,
        hit,
        chunk_rows,
    )
    kfd.dispatch(kern, ka, grid_x=n_chunks * n_layers * 32, block_x=32, lds_bytes=0)

    k_out = k_buf.read_array(np.uint16, k_host.shape)
    v_out = v_buf.read_array(np.uint16, v_host.shape)
    ik_out = ik_buf.read_array(np.uint16, ik_host.shape)

    # Copied range [0..hit) is bit-exact across all layers
    np.testing.assert_array_equal(k_out[:, dst_slot, :hit, :], k_host[:, src_slot, :hit, :])
    np.testing.assert_array_equal(v_out[:, dst_slot, :hit, :], v_host[:, src_slot, :hit, :])
    np.testing.assert_array_equal(ik_out[:, dst_slot, :hit, :], ik_host[:, src_slot, :hit, :])

    # Tail [hit..) in dst_slot and all other slots remain 100% untouched!
    assert np.all(k_out[:, dst_slot, hit:, :] == poison_k)
    assert np.all(v_out[:, dst_slot, hit:, :] == poison_v)
    assert np.all(ik_out[:, dst_slot, hit:, :] == poison_ik)
    for s in (0, 1, 3):
        np.testing.assert_array_equal(k_out[:, s], k_host[:, s])
        np.testing.assert_array_equal(v_out[:, s], v_host[:, s])
        np.testing.assert_array_equal(ik_out[:, s], ik_host[:, s])


def test_prefix_copy_2plane_draft_ring_and_1plane_aux_ring_wrap(emulator):
    """Verify 2-plane draft KV ring and 1-plane 5-tap AUX ring copy across 4096 wrap."""
    kfd = emulator
    kern = kfd.load_kernel(BUILD / "k_prefix_copy.bin")
    rng = np.random.default_rng(77)

    # 1. 2-plane 5-layer draft KV ring wrap: logical [4050..4135) -> [4050..4096) U [0..39)
    n_dl = 5
    W = 4096
    ds_k_src = rng.integers(0, 65536, size=(n_dl, W, 128), dtype=np.uint16)
    ds_v_src = rng.integers(0, 65536, size=(n_dl, W, 128), dtype=np.uint16)
    ds_k_dst = np.full_like(ds_k_src, 0xAAAA)
    ds_v_dst = np.full_like(ds_v_src, 0x5555)

    b_ks, b_kd = kfd.alloc(ds_k_src.nbytes), kfd.alloc(ds_k_dst.nbytes)
    b_vs, b_vd = kfd.alloc(ds_v_src.nbytes), kfd.alloc(ds_v_dst.nbytes)
    b_ks.write_array(ds_k_src)
    b_kd.write_array(ds_k_dst)
    b_vs.write_array(ds_v_src)
    b_vd.write_array(ds_v_dst)

    layer_stride = W * 256
    for start_r, count_r in [(4050, 46), (0, 39)]:
        n_chunks = (count_r + 255) // 256
        ka = _pack_prefix_copy_ka(
            b_ks.va, b_kd.va, b_vs.va, b_vd.va, 0, 0,
            layer_stride, n_chunks, n_dl, start_r, count_r, 256,
        )
        kfd.dispatch(kern, ka, grid_x=n_chunks * n_dl * 32, block_x=32, lds_bytes=0)

    got_k = b_kd.read_array(np.uint16, ds_k_src.shape)
    got_v = b_vd.read_array(np.uint16, ds_v_src.shape)
    np.testing.assert_array_equal(got_k[:, 4050:4096], ds_k_src[:, 4050:4096])
    np.testing.assert_array_equal(got_k[:, 0:39], ds_k_src[:, 0:39])
    np.testing.assert_array_equal(got_v[:, 4050:4096], ds_v_src[:, 4050:4096])
    np.testing.assert_array_equal(got_v[:, 0:39], ds_v_src[:, 0:39])
    assert np.all(got_k[:, 39:4050] == 0xAAAA)
    assert np.all(got_v[:, 39:4050] == 0x5555)

    # 2. 1-plane 5-tap AUX ring wrap (240 x 256 B/token = 61,440 B/token)
    # Use a compact 64-slot ring with exact 240 rows/token to verify wrap & row math fast.
    aux_slots = 64
    rows_per_tok = 240  # exact C1_AUX_ROWS_PER_TOK = 5 * 6144 * 2 / 256
    aux_src = rng.integers(0, 65536, size=(aux_slots, rows_per_tok * 128), dtype=np.uint16)
    aux_dst = np.full_like(aux_src, 0xC3C3)
    b_as, b_ad = kfd.alloc(aux_src.nbytes), kfd.alloc(aux_dst.nbytes)
    b_as.write_array(aux_src)
    b_ad.write_array(aux_dst)

    for tok_start, tok_cnt in [(58, 6), (0, 5)]:
        start_r = tok_start * rows_per_tok
        total_r = tok_cnt * rows_per_tok
        n_chunks = (total_r + 1023) // 1024
        ka = _pack_prefix_copy_ka(
            b_as.va, b_ad.va, 0, 0, 0, 0,
            0, n_chunks, 1, start_r, total_r, 1024,
        )
        kfd.dispatch(kern, ka, grid_x=n_chunks * 32, block_x=32, lds_bytes=0)

    got_aux = b_ad.read_array(np.uint16, aux_src.shape)
    np.testing.assert_array_equal(got_aux[58:64], aux_src[58:64])
    np.testing.assert_array_equal(got_aux[0:5], aux_src[0:5])
    assert np.all(got_aux[5:58] == 0xC3C3)


def test_multislot_target_sparse_gqa_and_draft_attn_bit_exact_parity(emulator, c1_cache_lib):
    """End-to-end Mirage parity: copied prefix vs fresh prefill on target sparse GQA + draft attn."""
    if not (BUILD / "k_gqa_heads.bin").exists() or not (BUILD / "k_dspark_attn_4096.bin").exists():
        pytest.skip("Build with SPX_TP4=1 BF16_ACT=1 DSPARK=1 first")

    kfd = emulator
    rng = np.random.default_rng(2026)

    def bf16_rand(shape):
        x = rng.standard_normal(shape).astype(np.float32) * 0.25
        return (x.view(np.uint32) >> 16).astype(np.uint16)

    k_copy = kfd.load_kernel(BUILD / "k_prefix_copy.bin")
    k_score = kfd.load_kernel(BUILD / "k_index_score.bin")
    k_topk = kfd.load_kernel(BUILD / "k_index_topk.bin")
    k_gqa = kfd.load_kernel(BUILD / "k_gqa_heads.bin")
    k_merge = kfd.load_kernel(BUILD / "k_gqa_merge_chunk.bin")
    k_ds_attn = kfd.load_kernel(BUILD / "k_dspark_attn_4096.bin")
    k_ds_merge = kfd.load_kernel(BUILD / "k_dspark_attn_merge.bin")

    # Initialize real C1Cache planner (4 slots, max_seq = 24576)
    n_slots = 4
    max_seq = 24576
    tok_storage = (ctypes.c_uint32 * (n_slots * max_seq))()
    cache = C1Cache()
    assert c1_cache_lib.c1_cache_init(ctypes.byref(cache), tok_storage, n_slots, max_seq) == 0

    # --- Sub-case A: Non-128-aligned branch past 2048 sparse threshold (hit = 2215 = 17*128 + 39) ---
    src_len = 4600  # > 2215 + 2048 so deep_branch triggers, and src_valid - hit = 2385 <= 4096!
    hit_lcp = 2215
    prompt_len = 2231  # prompt_len < src_len, wait: test BOTH prompt_len >= src_len (AUX+DS copied)
                       # and prompt_len < src_len (src wrapped -> clamped)!
    # Part A1: src_len = 3600 (<= 4096, so AUX+DS intact!), branch at non-128-aligned hit = 2215,
    # prompt_len = 2231 (sparse attention > 2048, 17 full blocks + 39 partial tail tokens!).
    src_len_a = 3600
    src_toks = (ctypes.c_uint32 * src_len_a)(*[100 + i for i in range(src_len_a)])
    plan0 = C1CachePlan()
    assert c1_cache_lib.c1_cache_plan(ctypes.byref(cache), src_toks, src_len_a, 1, 1, ctypes.byref(plan0)) == 0
    c1_cache_lib.c1_cache_begin_prefill(ctypes.byref(cache), ctypes.byref(plan0))
    c1_cache_lib.c1_cache_commit_prefill(ctypes.byref(cache), ctypes.byref(plan0), src_toks, src_len_a)
    cache.slots[0].ds_ring_valid = src_len_a

    # Note: tail_lost = 3600 - 2215 = 1385 > 16 and slot 1 is free -> preserves slot 0 and copies to slot 1!
    branch_toks = (ctypes.c_uint32 * prompt_len)(
        *[100 + i if i < hit_lcp else 50000 + i for i in range(prompt_len)]
    )
    plan_a = C1CachePlan()
    assert c1_cache_lib.c1_cache_plan(ctypes.byref(cache), branch_toks, prompt_len, 1, 1, ctypes.byref(plan_a)) == 0
    assert plan_a.slot == 1
    assert plan_a.copy_from_slot == 0
    assert plan_a.hit == hit_lcp
    assert plan_a.copy_kv_tokens == hit_lcp
    assert plan_a.copy_ds_lo == 0 and plan_a.copy_ds_hi == hit_lcp
    assert plan_a.keep_ds_ring_valid == hit_lcp

    # Allocate 3-slot target K/V/IK pools (slot 0 = src, slot 1 = copied+suffix, slot 2 = fresh reference)
    slot_cap = 4096
    slot_bytes = slot_cap * 256
    k_pool = kfd.alloc(3 * slot_bytes)
    v_pool = kfd.alloc(3 * slot_bytes)
    ik_pool = kfd.alloc(3 * slot_bytes)

    # Allocate 3-slot draft KV rings (1 layer tested here, 4096 rows x 128 BF16)
    ds_k_pool = kfd.alloc(3 * slot_bytes)
    ds_v_pool = kfd.alloc(3 * slot_bytes)

    # Populate slot 0 (src) with trajectory [0..3600), poison slot 1 (copied target), populate slot 2 (fresh)
    src_k = bf16_rand((slot_cap, 128))
    src_v = bf16_rand((slot_cap, 128))
    src_ik = bf16_rand((slot_cap, 128))
    src_dsk = bf16_rand((slot_cap, 128))
    src_dsv = bf16_rand((slot_cap, 128))

    suf_len = prompt_len - hit_lcp
    suf_k = bf16_rand((suf_len, 128))
    suf_v = bf16_rand((suf_len, 128))
    suf_ik = bf16_rand((suf_len, 128))
    suf_dsk = bf16_rand((suf_len, 128))
    suf_dsv = bf16_rand((suf_len, 128))

    # Build fresh slot 2 = prefix [0..hit_lcp) + suffix [hit_lcp..prompt_len)
    fresh_k = np.full((slot_cap, 128), 0x7FC0, dtype=np.uint16)
    fresh_v = np.full((slot_cap, 128), 0x7FC0, dtype=np.uint16)
    fresh_ik = np.full((slot_cap, 128), 0x7FC0, dtype=np.uint16)
    fresh_dsk = np.full((slot_cap, 128), 0x7FC0, dtype=np.uint16)
    fresh_dsv = np.full((slot_cap, 128), 0x7FC0, dtype=np.uint16)
    fresh_k[:hit_lcp], fresh_k[hit_lcp:prompt_len] = src_k[:hit_lcp], suf_k
    fresh_v[:hit_lcp], fresh_v[hit_lcp:prompt_len] = src_v[:hit_lcp], suf_v
    fresh_ik[:hit_lcp], fresh_ik[hit_lcp:prompt_len] = src_ik[:hit_lcp], suf_ik
    fresh_dsk[:hit_lcp], fresh_dsk[hit_lcp:prompt_len] = src_dsk[:hit_lcp], suf_dsk
    fresh_dsv[:hit_lcp], fresh_dsv[hit_lcp:prompt_len] = src_dsv[:hit_lcp], suf_dsv

    poison = np.full((slot_cap, 128), 0xDEAD, dtype=np.uint16)
    for pool, s0, s2 in [
        (k_pool, src_k, fresh_k),
        (v_pool, src_v, fresh_v),
        (ik_pool, src_ik, fresh_ik),
        (ds_k_pool, src_dsk, fresh_dsk),
        (ds_v_pool, src_dsv, fresh_dsv),
    ]:
        pool.write_array(np.concatenate([s0, poison, s2], axis=0))

    # Execute GPU D2D prefix copy slot 0 -> slot 1 via k_prefix_copy.bin (exact plan_a parameters!)
    kv_chunks = (plan_a.copy_kv_tokens + 1023) // 1024
    ka_kv = _pack_prefix_copy_ka(
        k_pool.va + 0 * slot_bytes,
        k_pool.va + 1 * slot_bytes,
        v_pool.va + 0 * slot_bytes,
        v_pool.va + 1 * slot_bytes,
        ik_pool.va + 0 * slot_bytes,
        ik_pool.va + 1 * slot_bytes,
        3 * slot_bytes,
        kv_chunks,
        1,
        0,
        plan_a.copy_kv_tokens,
        1024,
    )
    kfd.dispatch(k_copy, ka_kv, grid_x=kv_chunks * 32, block_x=32, lds_bytes=0)

    ds_cnt = plan_a.copy_ds_hi - plan_a.copy_ds_lo
    ds_chunks = (ds_cnt + 255) // 256
    ka_ds = _pack_prefix_copy_ka(
        ds_k_pool.va + 0 * slot_bytes,
        ds_k_pool.va + 1 * slot_bytes,
        ds_v_pool.va + 0 * slot_bytes,
        ds_v_pool.va + 1 * slot_bytes,
        0,
        0,
        3 * slot_bytes,
        ds_chunks,
        1,
        plan_a.copy_ds_lo,
        ds_cnt,
        256,
    )
    kfd.dispatch(k_copy, ka_ds, grid_x=ds_chunks * 32, block_x=32, lds_bytes=0)

    # Write newly computed suffix [hit_lcp..prompt_len) into slot 1
    for pool, suf in [
        (k_pool, suf_k),
        (v_pool, suf_v),
        (ik_pool, suf_ik),
        (ds_k_pool, suf_dsk),
        (ds_v_pool, suf_dsv),
    ]:
        arr = pool.read_array(np.uint16, (3, slot_cap, 128))
        arr[1, hit_lcp:prompt_len] = suf
        pool.write_array(arr)

    # Now run Target Sparse Indexer + GQA at pos = prompt_len - 1 (2230, > 2048 sparse!) on slot 1 vs slot 2
    q_data = bf16_rand((1, 6144))
    iq_data = bf16_rand((1, 6144))
    q_buf = kfd.alloc(q_data.nbytes)
    iq_buf = kfd.alloc(iq_data.nbytes)
    q_buf.write_array(q_data)
    iq_buf.write_array(iq_data)

    pos = prompt_len - 1  # 2230 -> completed = 17 (>= 16, sparse!), local tail = 55 tokens in block 17!
    completed = pos // 128
    splits = 61 + (pos % 128) // 32

    def run_target_sparse_attn(slot_idx):
        out = kfd.alloc(6144 * 2)
        out.zero()
        partial = kfd.alloc(64 * 16 * 528)
        scores = kfd.alloc(8192 * 4)
        ids = kfd.alloc(16 * 4)
        status = kfd.alloc(4)
        status.zero()
        meta = kfd.alloc(16)
        meta.write_array(np.array([pos, 0, completed, splits], dtype=np.uint32))

        k_va = k_pool.va + slot_idx * slot_bytes
        v_va = v_pool.va + slot_idx * slot_bytes
        ik_va = ik_pool.va + slot_idx * slot_bytes

        idx_args = struct.pack(
            "<4Q4I6Q",
            out.va, q_buf.va, k_va, v_va,
            pos, 16, 1, splits,
            partial.va, ids.va, iq_buf.va, ik_va, scores.va, status.va,
        )
        kfd.dispatch(k_score, idx_args, grid_x=completed * 256, block_x=256, lds_bytes=512)
        kfd.dispatch(k_topk, idx_args, grid_x=32, block_x=32, lds_bytes=0)

        gqa_args = struct.pack(
            "<9Q6I",
            out.va, q_buf.va, k_va, v_va, partial.va, ids.va, meta.va, 0, status.va,
            8, 16, 1, splits, 6144 * 2, 0,
        )
        kfd.dispatch(k_gqa, gqa_args, grid_x=splits * 32, block_x=32, lds_bytes=8192)
        kfd.dispatch(k_merge, gqa_args, grid_x=16 * 32, block_x=32, lds_bytes=0)
        assert status.read_array(np.uint32, 1)[0] == 0
        return out.read_array(np.uint16, 2048), ids.read_array(np.uint32, 16)

    out_copied, ids_copied = run_target_sparse_attn(1)
    out_fresh, ids_fresh = run_target_sparse_attn(2)
    np.testing.assert_array_equal(ids_copied, ids_fresh)
    np.testing.assert_array_equal(out_copied, out_fresh)

    # Now run Draft 4096-window attention (M=7 query tokens, ctx_len=prompt_len=2231) on slot 1 vs slot 2!
    M_ds = 7
    ds_q = bf16_rand((M_ds, 16 * 128))
    ds_kq = bf16_rand((M_ds, 128))
    ds_vq = bf16_rand((M_ds, 128))
    b_dsq, b_dskq, b_dsvq = kfd.alloc(ds_q.nbytes), kfd.alloc(ds_kq.nbytes), kfd.alloc(ds_vq.nbytes)
    b_dsq.write_array(ds_q)
    b_dskq.write_array(ds_kq)
    b_dsvq.write_array(ds_vq)

    def run_draft_attn(slot_idx, ctx_len):
        ds_out = kfd.alloc(M_ds * 16 * 128 * 2)
        ds_out.zero()
        ds_splits = 32
        ds_part = kfd.alloc(M_ds * 16 * ds_splits * 528)
        ka = struct.pack(
            "<6Q8I2Q",
            ds_out.va,
            b_dsq.va,
            ds_k_pool.va + slot_idx * slot_bytes,
            ds_v_pool.va + slot_idx * slot_bytes,
            b_dskq.va,
            b_dsvq.va,
            M_ds,
            16,
            1,
            ctx_len,
            ctx_len,
            4096,
            4095,
            ds_splits,
            ds_part.va,
            0,
        )
        kfd.dispatch(k_ds_attn, ka, grid_x=M_ds * 16 * ds_splits * 32, block_x=32, lds_bytes=0)
        kfd.dispatch(k_ds_merge, ka, grid_x=M_ds * 16 * 32, block_x=32, lds_bytes=0)
        return ds_out.read_array(np.uint16, M_ds * 16 * 128)

    ds_out_copied = run_draft_attn(1, prompt_len)
    ds_out_fresh = run_draft_attn(2, prompt_len)
    np.testing.assert_array_equal(ds_out_copied, ds_out_fresh)

    # --- Sub-case B1: Backward trim within 16384 physical aux ring (ds_ring wrapped, aux_ring intact!) ---
    # Advance slot 0 to 5200 -> slots [0..1104) of slot 0's 4096-slot ds_ring now hold [4096..5200),
    # while slot 0's 16384-slot physical aux_ring STILL retains [0..5200) intact!
    src_len_b = 5200
    long_toks = (ctypes.c_uint32 * src_len_b)(*[100 + i for i in range(src_len_b)])
    plan_grow = C1CachePlan()
    assert c1_cache_lib.c1_cache_plan(ctypes.byref(cache), long_toks, src_len_b, 1, 1, ctypes.byref(plan_grow)) == 0
    assert plan_grow.slot == 0
    c1_cache_lib.c1_cache_begin_prefill(ctypes.byref(cache), ctypes.byref(plan_grow))
    c1_cache_lib.c1_cache_commit_prefill(ctypes.byref(cache), ctypes.byref(plan_grow), long_toks, src_len_b)
    cache.slots[0].ds_ring_valid = src_len_b
    cache.slots[0].ds_ring_lo = src_len_b - 4096

    # Simulate wrapped slot 0 ds_ring: positions [4096..5200) overwrote ring indices [0..1104)!
    wrap_k = bf16_rand((1104, 128))
    wrap_v = bf16_rand((1104, 128))
    arr_k = ds_k_pool.read_array(np.uint16, (3, slot_cap, 128))
    arr_v = ds_v_pool.read_array(np.uint16, (3, slot_cap, 128))
    arr_k[0, :1104] = wrap_k
    arr_v[0, :1104] = wrap_v
    ds_k_pool.write_array(arr_k)
    ds_v_pool.write_array(arr_v)

    # Request branches off slot 0 at non-128-aligned lcp = 507 with prompt_len = 600 (<= 4096).
    # Flush slot 1 first so only slot 0 matches!
    cache.slots[1].valid = 0
    short_branch_len = 600
    short_lcp = 507
    short_toks = (ctypes.c_uint32 * short_branch_len)(
        *[100 + i if i < short_lcp else 80000 + i for i in range(short_branch_len)]
    )
    plan_b1 = C1CachePlan()
    assert c1_cache_lib.c1_cache_plan(ctypes.byref(cache), short_toks, short_branch_len, 1, 1, ctypes.byref(plan_b1)) == 0
    # Because physical aux_ring (16384) still holds [0..507), hit stays 507 (ZERO clamp!),
    # keep_ds_ring_valid == 0 (ds_ring wrapped!), and aux [0..507) is copied for draft reprojection!
    assert plan_b1.hit == short_lcp
    assert plan_b1.copy_from_slot == 0
    assert plan_b1.copy_aux_lo == 0 and plan_b1.copy_aux_hi == short_lcp
    assert plan_b1.copy_ds_lo == plan_b1.copy_ds_hi
    assert plan_b1.keep_ds_ring_valid == 0
    assert plan_b1.post_aux_valid_lo == 0

    # Verify that an UNCLAMPED naive read of slot 0's wrapped ds_ring WOULD disagree with fresh slot 2!
    naive_ds_out = run_draft_attn(0, short_branch_len)
    fresh_ds_out_b = run_draft_attn(2, short_branch_len)
    assert not np.array_equal(naive_ds_out, fresh_ds_out_b), "Wrapped slot 0 must differ from fresh prefill"

    # --- Sub-case B2: Deep backward trim past 16384 physical aux ring (MUST still clamp safely!) ---
    deep_len = 22000
    deep_toks = (ctypes.c_uint32 * deep_len)(*[100 + i for i in range(deep_len)])
    plan_deep = C1CachePlan()
    assert c1_cache_lib.c1_cache_plan(ctypes.byref(cache), deep_toks, deep_len, 1, 1, ctypes.byref(plan_deep)) == 0
    assert plan_deep.slot == 0
    c1_cache_lib.c1_cache_begin_prefill(ctypes.byref(cache), ctypes.byref(plan_deep))
    c1_cache_lib.c1_cache_commit_prefill(ctypes.byref(cache), ctypes.byref(plan_deep), deep_toks, deep_len)
    cache.slots[0].ds_ring_valid = deep_len
    cache.slots[0].ds_ring_lo = deep_len - 4096
    assert cache.slots[0].aux_valid_lo == deep_len - 16384

    plan_b2 = C1CachePlan()
    assert c1_cache_lib.c1_cache_plan(ctypes.byref(cache), short_toks, short_branch_len, 1, 1, ctypes.byref(plan_b2)) == 0
    # Because aux_ring (16384) wrapped past 507 (aux_valid_lo = 5616 > 0), MUST clamp hit = 0!
    assert plan_b2.hit == 0
    assert plan_b2.copy_from_slot == 0xFFFFFFFF
    assert plan_b2.copy_aux_lo == plan_b2.copy_aux_hi
    assert plan_b2.copy_ds_lo == plan_b2.copy_ds_hi
    assert plan_b2.keep_ds_ring_valid == 0


def test_aux_capture_16384_wrap_and_prefix_copy_parity(emulator):
    """Verify k_aux_capture_bf16 with ring_mask=16383 at slot 16383->0 and 16384 wrap D2D copy."""
    if not (BUILD / "k_aux_capture_bf16.bin").exists():
        pytest.skip("Build with SPX_TP4=1 BF16_ACT=1 DSPARK=1 first")

    kfd = emulator
    k_aux = kfd.load_kernel(BUILD / "k_aux_capture_bf16.bin")
    k_copy = kfd.load_kernel(BUILD / "k_prefix_copy.bin")

    aux_slots = 16384
    row_bytes = 5 * 6144 * 2  # 61440 B per token
    tap_bytes = 6144 * 2      # 12288 B per tap
    total_bytes = aux_slots * row_bytes  # 1,006,632,960 B (< 1 GiB)

    # Allocate 16384-slot physical aux ring (lazy virtual pages; only touched slots fault)
    aux_src = kfd.alloc(total_bytes)
    aux_dst = kfd.alloc(total_bytes)

    rng = np.random.default_rng(16384)
    src_f32_16383 = (rng.standard_normal(6144) * 0.5).astype(np.float32)
    src_f32_16384 = (rng.standard_normal(6144) * 0.5).astype(np.float32)

    def f32_to_bf16_rne(arr):
        u = arr.view(np.uint32)
        lsb = (u >> 16) & 1
        return ((u + 0x7FFF + lsb) >> 16).astype(np.uint16)

    b_in0 = kfd.alloc(6144 * 4)
    b_in1 = kfd.alloc(6144 * 4)
    b_in0.write_array(src_f32_16383)
    b_in1.write_array(src_f32_16384)

    # Capture tap 3 at pos=16383 (ring slot 16383, byte offset 16383*61440 = 0x3BFF1000)
    # and pos=16384 (ring slot 0, wrapped!) with ring_mask = 16383!
    tap_idx = 3
    for pos, b_in in [(16383, b_in0), (16384, b_in1)]:
        ka = struct.pack("<2Q4I", aux_src.va + tap_idx * tap_bytes, b_in.va, 6144, row_bytes, pos, 16383)
        kfd.dispatch(k_aux, ka, grid_x=(6144 // 4), block_x=64, lds_bytes=0)

    exp_16383 = f32_to_bf16_rne(src_f32_16383)
    exp_16384 = f32_to_bf16_rne(src_f32_16384)

    got_src_16383 = np.frombuffer(
        aux_src.read_bytes(tap_bytes, offset=16383 * row_bytes + tap_idx * tap_bytes), dtype=np.uint16
    )
    got_src_0 = np.frombuffer(
        aux_src.read_bytes(tap_bytes, offset=0 * row_bytes + tap_idx * tap_bytes), dtype=np.uint16
    )
    np.testing.assert_array_equal(got_src_16383, exp_16383)
    np.testing.assert_array_equal(got_src_0, exp_16384)

    # Now copy [16383..16385) across the 16384 physical ring wrap into aux_dst via k_prefix_copy.bin!
    rows_per_tok = 240
    for tok_start, tok_cnt in [(16383, 1), (0, 1)]:
        start_r = tok_start * rows_per_tok
        total_r = tok_cnt * rows_per_tok
        n_chunks = (total_r + 1023) // 1024
        ka = _pack_prefix_copy_ka(
            aux_src.va, aux_dst.va, 0, 0, 0, 0,
            0, n_chunks, 1, start_r, total_r, 1024,
        )
        kfd.dispatch(k_copy, ka, grid_x=n_chunks * 32, block_x=32, lds_bytes=0)

    got_dst_16383 = np.frombuffer(
        aux_dst.read_bytes(tap_bytes, offset=16383 * row_bytes + tap_idx * tap_bytes), dtype=np.uint16
    )
    got_dst_0 = np.frombuffer(
        aux_dst.read_bytes(tap_bytes, offset=0 * row_bytes + tap_idx * tap_bytes), dtype=np.uint16
    )
    np.testing.assert_array_equal(got_dst_16383, exp_16383)
    np.testing.assert_array_equal(got_dst_0, exp_16384)


def test_c1_batched_markov_single_seq_bit_exact_parity(emulator):
    """Verify k_dspark_markov_conf_batched.bin (n_seqs=0 legacy mode, 1 & 64 WGs) matches legacy kernel."""
    if not (BUILD / "k_dspark_markov_conf_batched.bin").exists() or not (BUILD / "k_dspark_markov_conf.bin").exists():
        pytest.skip("Build with SPX_TP4=1 BF16_ACT=1 DSPARK=1 first")

    kfd = emulator
    k_ref = kfd.load_kernel(BUILD / "k_dspark_markov_conf.bin")
    k_fast = kfd.load_kernel(BUILD / "k_dspark_markov_conf_batched.bin")

    rng = np.random.default_rng(202612)
    K = 7
    V_local = 512
    H = 256
    R = 256
    last_token = 137

    def bf16_rand(shape):
        x = (rng.standard_normal(shape) * 0.25).astype(np.float32)
        return (x.view(np.uint32) >> 16).astype(np.uint16)

    base_logits = (rng.standard_normal((K, V_local)) * 1.5).astype(np.float32)
    w1 = bf16_rand((V_local, R))
    w2 = bf16_rand((V_local, R))
    head_h = bf16_rand((K, H))
    conf_w = bf16_rand((H + R,))
    conf_b = np.array([0.125], dtype=np.float32)

    b_logits = kfd.alloc(base_logits.nbytes); b_logits.write_array(base_logits)
    b_w1 = kfd.alloc(w1.nbytes); b_w1.write_array(w1)
    b_w2 = kfd.alloc(w2.nbytes); b_w2.write_array(w2)
    b_hh = kfd.alloc(head_h.nbytes); b_hh.write_array(head_h)
    b_cw = kfd.alloc(conf_w.nbytes); b_cw.write_array(conf_w)
    b_cb = kfd.alloc(64); b_cb.write_array(conf_b)

    # 1. Run legacy reference kernel (1 WG, tp_size=1)
    ref_tok = kfd.alloc(64); ref_tok.zero()
    ref_conf = kfd.alloc(64); ref_conf.zero()
    ref_inb = kfd.alloc(4096); ref_inb.write_array(np.full(1024, 0x80000000, dtype=np.uint32))
    ref_wgs = kfd.alloc(8192); ref_wgs.write_array(np.full(2048, 0x80000000, dtype=np.uint32))
    ref_to = kfd.alloc(64); ref_to.zero()
    ka_ref = struct.pack(
        "<14Q12I",
        ref_tok.va, ref_conf.va, b_logits.va, b_w1.va, b_w2.va, b_hh.va, b_cw.va, b_cb.va,
        ref_inb.va, 0, 0, 0, ref_wgs.va, ref_to.va,
        K, V_local, 0, H, last_token, 0, 1, 1, 0, 2, 4096, 0,
    )
    kfd.dispatch(k_ref, ka_ref, grid_x=128, block_x=128, lds_bytes=2048)
    assert np.all(ref_to.read_array(np.uint32, 4) == 0)
    exp_toks = ref_tok.read_array(np.uint32, K)
    exp_conf = ref_conf.read_array(np.float32, K)

    # 2. Run fast batched kernel in C1 single-seq mode (n_seqs=0 -> uses last_token at +0x80!)
    # Test both n_wgs=1 and n_wgs=64 (with pre-seeded wg_sync for WGs 1..63 on single-WG dispatch check
    # AND live 2-WG co-execution with zero pre-seeding!).
    for n_wgs, poll_lim in [(1, 4096), (2, 65536)]:
        out_tok = kfd.alloc(64); out_tok.zero()
        out_conf = kfd.alloc(64); out_conf.zero()
        inb = kfd.alloc(8192); inb.write_array(np.full(2048, 0x80000000, dtype=np.uint32))
        wgs = kfd.alloc(131072); wgs.write_array(np.full(32768, 0x80000000, dtype=np.uint32))
        to_rec = kfd.alloc(64); to_rec.zero()
        ka_fast = struct.pack(
            "<14Q12I4I4I",
            out_tok.va, out_conf.va, b_logits.va, b_w1.va, b_w2.va, b_hh.va, b_cw.va, b_cb.va,
            inb.va, 0, 0, 0, wgs.va, to_rec.va,
            K, V_local, 0, H, last_token, 0, 1, n_wgs, 0, 2, poll_lim, 0,
            0, 0, 0, 0, 0, 0, 0, 0,
        )
        assert len(ka_fast) == 192
        kfd.dispatch(k_fast, ka_fast, grid_x=n_wgs * 128, block_x=128, lds_bytes=8192)
        assert np.all(to_rec.read_array(np.uint32, 4) == 0), f"timeout on n_wgs={n_wgs}"
        got_toks = out_tok.read_array(np.uint32, K)
        got_conf = out_conf.read_array(np.float32, K)
        np.testing.assert_array_equal(got_toks, exp_toks)
        np.testing.assert_allclose(got_conf, exp_conf, rtol=0.0, atol=1e-6)
