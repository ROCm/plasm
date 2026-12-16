"""Emulator integration tests for T2 DSpark host controller (dspark_host.c + serve_c1.c).

Compiles dspark_host.c directly via gcc (-Wall -Wextra -Werror) and drives its exact
C dispatch packers, greedy accept/reject loop, bounded-poll timeout fallback, and
128-token block-boundary KV/index/score rollback against the compiled B20 GPU kernels
under Mirage ROCjitsu.

Run inside Mirage (CPU only, <= 2 threads):
  ROCR_VISIBLE_DEVICES="" HIP_VISIBLE_DEVICES="" CUDA_VISIBLE_DEVICES="" \
  mirage run --in-process --profile mi450x --wait-checking all --cpu-thread-budget 2 -- \
    python3 -m pytest -v -s arch/gfx1250/engines/minimax_m31/test_dspark_host_rocjitsu.py
"""
from __future__ import annotations

import ctypes
import math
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
sys.path.insert(0, str(REPO))

from tests.rocjitsu.harness import RocjitsuKFD  # noqa: E402


class DsparkFcKernarg(ctypes.Structure):
    _pack_ = 1
    _fields_ = [
        ("y_ptr", ctypes.c_uint64),
        ("w_ptr", ctypes.c_uint64),
        ("x_ptr", ctypes.c_uint64),
        ("M", ctypes.c_uint32),
        ("N", ctypes.c_uint32),
        ("K", ctypes.c_uint32),
        ("y_stride_b", ctypes.c_uint32),
        ("w_stride_b", ctypes.c_uint32),
        ("x_stride_b", ctypes.c_uint32),
        ("flags", ctypes.c_uint32),
        ("reserved", ctypes.c_uint32),
        ("reserved2", ctypes.c_uint64),
    ]


class DsparkRopeRingKernarg(ctypes.Structure):
    _pack_ = 1
    _fields_ = [
        ("q_out_ptr", ctypes.c_uint64),
        ("k_out_ptr", ctypes.c_uint64),
        ("v_out_ptr", ctypes.c_uint64),
        ("q_in_ptr", ctypes.c_uint64),
        ("k_in_ptr", ctypes.c_uint64),
        ("v_in_ptr", ctypes.c_uint64),
        ("q_norm_w_ptr", ctypes.c_uint64),
        ("k_norm_w_ptr", ctypes.c_uint64),
        ("cos_tab_ptr", ctypes.c_uint64),
        ("sin_tab_ptr", ctypes.c_uint64),
        ("pos_ptr", ctypes.c_uint64),
        ("M", ctypes.c_uint32),
        ("n_q", ctypes.c_uint32),
        ("n_kv", ctypes.c_uint32),
        ("ring_mask", ctypes.c_uint32),
        ("flags", ctypes.c_uint32),
        ("reserved", ctypes.c_uint32),
    ]


class DsparkAttnKernarg(ctypes.Structure):
    _pack_ = 1
    _fields_ = [
        ("out_ptr", ctypes.c_uint64),
        ("q_ptr", ctypes.c_uint64),
        ("k_ring_ptr", ctypes.c_uint64),
        ("v_ring_ptr", ctypes.c_uint64),
        ("k_q_ptr", ctypes.c_uint64),
        ("v_q_ptr", ctypes.c_uint64),
        ("M", ctypes.c_uint32),
        ("n_q", ctypes.c_uint32),
        ("n_kv", ctypes.c_uint32),
        ("ctx_len", ctypes.c_uint32),
        ("query_start_pos", ctypes.c_uint32),
        ("window", ctypes.c_uint32),
        ("ring_mask", ctypes.c_uint32),
        ("reserved", ctypes.c_uint32),
        ("reserved2", ctypes.c_uint64),
        ("reserved3", ctypes.c_uint64),
    ]


class DsparkMarkovKernarg(ctypes.Structure):
    _pack_ = 1
    _fields_ = [
        ("draft_tokens_ptr", ctypes.c_uint64),
        ("conf_probs_ptr", ctypes.c_uint64),
        ("base_logits_ptr", ctypes.c_uint64),
        ("markov_w1_ptr", ctypes.c_uint64),
        ("markov_w2_ptr", ctypes.c_uint64),
        ("head_hidden_ptr", ctypes.c_uint64),
        ("conf_w_ptr", ctypes.c_uint64),
        ("conf_b_ptr", ctypes.c_uint64),
        ("inbox_p0", ctypes.c_uint64),
        ("inbox_p1", ctypes.c_uint64),
        ("inbox_p2", ctypes.c_uint64),
        ("inbox_p3", ctypes.c_uint64),
        ("wg_sync_ptr", ctypes.c_uint64),
        ("timeout_rec_ptr", ctypes.c_uint64),
        ("K", ctypes.c_uint32),
        ("V_local", ctypes.c_uint32),
        ("vocab_base", ctypes.c_uint32),
        ("H", ctypes.c_uint32),
        ("last_token", ctypes.c_uint32),
        ("my_rank", ctypes.c_uint32),
        ("tp_size", ctypes.c_uint32),
        ("n_wgs", ctypes.c_uint32),
        ("cur_slot_idx", ctypes.c_uint32),
        ("clr_slot_idx", ctypes.c_uint32),
        ("poll_limit", ctypes.c_uint32),
        ("reserved", ctypes.c_uint32),
    ]


assert ctypes.sizeof(DsparkFcKernarg) == 64
assert ctypes.sizeof(DsparkRopeRingKernarg) == 112
assert ctypes.sizeof(DsparkAttnKernarg) == 96
assert ctypes.sizeof(DsparkMarkovKernarg) == 160


class DsparkDispatch(ctypes.Structure):
    _fields_ = [
        ("kind", ctypes.c_uint32),
        ("grid_x", ctypes.c_uint32),
        ("block_x", ctypes.c_uint32),
        ("lds_bytes", ctypes.c_uint32),
        ("ka_size", ctypes.c_uint32),
        ("ka", ctypes.c_uint8 * 160),
    ]


class DsparkState(ctypes.Structure):
    _fields_ = [
        ("ring_valid", ctypes.c_uint32),
        ("pending_ctx_start", ctypes.c_uint32),
        ("pending_ctx_count", ctypes.c_uint32),
        ("call_idx", ctypes.c_uint32),
        ("poll_limit", ctypes.c_uint32),
        ("eos_token", ctypes.c_uint32),
        ("max_seq", ctypes.c_uint32),
        ("last_timeout", ctypes.c_uint32 * 4),
        ("draft_rounds", ctypes.c_uint64),
        ("total_proposed", ctypes.c_uint64),
        ("total_accepted", ctypes.c_uint64),
        ("total_emitted", ctypes.c_uint64),
        ("total_rollbacks", ctypes.c_uint64),
        ("block_rollbacks", ctypes.c_uint64),
        ("markov_timeouts", ctypes.c_uint64),
        ("synthetic_enabled", ctypes.c_uint32),
        ("synthetic_al", ctypes.c_float),
        ("synthetic_rates", ctypes.c_float * 7),
        ("synthetic_seed", ctypes.c_uint64),
        ("synthetic_req_idx", ctypes.c_uint64),
    ]


class DsparkVerifyResult(ctypes.Structure):
    _fields_ = [
        ("accepted", ctypes.c_uint32),
        ("emitted_count", ctypes.c_uint32),
        ("emitted_tokens", ctypes.c_uint32 * 8),
        ("new_valid", ctypes.c_uint32),
        ("rollback_tokens", ctypes.c_uint32),
        ("rolled_back_block", ctypes.c_uint32),
        ("rolled_back_block_id", ctypes.c_uint32),
        ("next_ctx_start", ctypes.c_uint32),
        ("next_ctx_count", ctypes.c_uint32),
        ("used_fallback", ctypes.c_uint32),
    ]


DRAFT_CB = ctypes.CFUNCTYPE(
    ctypes.c_int,
    ctypes.c_void_p,
    ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32,
    ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32,
    ctypes.POINTER(ctypes.c_uint32),
    ctypes.POINTER(ctypes.c_float),
    ctypes.POINTER(ctypes.c_uint32),
)
VERIFY_CB = ctypes.CFUNCTYPE(
    ctypes.c_int,
    ctypes.c_void_p,
    ctypes.POINTER(ctypes.c_uint32),
    ctypes.c_uint32,
    ctypes.POINTER(ctypes.c_uint32),
)
ROLLBACK_CB = ctypes.CFUNCTYPE(
    None,
    ctypes.c_void_p,
    ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32,
)
FWD1_CB = ctypes.CFUNCTYPE(
    ctypes.c_uint32,
    ctypes.c_void_p,
    ctypes.c_uint32, ctypes.c_uint32,
)


class DsparkBackendOps(ctypes.Structure):
    _fields_ = [
        ("draft_7", DRAFT_CB),
        ("verify_8", VERIFY_CB),
        ("rollback_kv", ROLLBACK_CB),
        ("forward_one", FWD1_CB),
    ]


def _f32_to_bf16(x: np.ndarray) -> np.ndarray:
    u = np.asarray(x, dtype=np.float32).view(np.uint32)
    lsb = (u >> 16) & np.uint32(1)
    u = u + np.uint32(0x7FFF) + lsb
    return (u >> 16).astype(np.uint16)


def _bf16_to_f32(x: np.ndarray) -> np.ndarray:
    return (np.asarray(x, dtype=np.uint16).astype(np.uint32) << 16).view(np.float32)


def _softmax(x: np.ndarray) -> np.ndarray:
    m = np.max(x, axis=-1, keepdims=True)
    e = np.exp(x - m)
    return e / np.sum(e, axis=-1, keepdims=True)


@pytest.fixture(scope="module")
def dspark_lib():
    with tempfile.TemporaryDirectory() as td:
        so_path = Path(td) / "libdspark_host.so"
        subprocess.run(
            [
                "gcc", "-O2", "-shared", "-fPIC", "-Wall", "-Wextra", "-Werror",
                str(HERE / "dspark_host.c"), "-o", str(so_path),
            ],
            check=True,
        )
        # Also verify serve_c1.c compiles cleanly with and without -DMM_DSPARK!
        for extra in ([], ["-DMM_DSPARK"]):
            obj = Path(td) / ("serve_" + ("dsp" if extra else "base") + ".o")
            subprocess.run(
                [
                    "gcc", "-O2", "-c", "-Wall", "-Wextra", "-Werror",
                    "-DMM_SPX_TP4", f"-I{REPO / 'serving'}", f"-I{HERE}",
                    *extra, str(HERE / "serve_c1.c"), "-o", str(obj),
                ],
                check=True,
            )
        lib = ctypes.CDLL(str(so_path))
        yield lib


def test_c_host_state_prefill_clamp_and_rollback(dspark_lib):
    """Pure CPU unit test of C dspark_host.c prefill 4096-clamp, accept/reject, and block rollback."""
    st = DsparkState()
    dspark_lib.dspark_state_init(ctypes.byref(st), 1048576, 200020, 98304)

    # Long prefill > 4096 rows must clamp pending_ctx_count to 4096 (single-writer ring guard)
    dspark_lib.dspark_on_prefill_done(ctypes.byref(st), 0, 10000)
    assert st.pending_ctx_start == 10000 - 4096
    assert st.pending_ctx_count == 4096

    # Warm prefix hit ahead of ring_valid must NOT skip [ring_valid .. prefix_hit)
    st.ring_valid = 492
    dspark_lib.dspark_on_prefill_done(ctypes.byref(st), 500, 520)
    assert st.ring_valid == 492
    assert st.pending_ctx_start == 492
    assert st.pending_ctx_count == 28

    # Prefix divergence backwards past ring_valid resets ring_valid and re-projects from 0
    dspark_lib.dspark_on_prefill_done(ctypes.byref(st), 400, 520)
    assert st.ring_valid == 0
    assert st.pending_ctx_start == 0
    assert st.pending_ctx_count == 520

    # Verify accept/reject across 128-token block boundary (base_pos = 124, tau = 2 -> block 1 rolled back!)
    draft = (ctypes.c_uint32 * 7)(10, 20, 30, 40, 50, 60, 70)
    target = (ctypes.c_uint32 * 8)(10, 20, 99, 40, 50, 60, 70, 80)
    seq_valid = ctypes.c_uint32(124)
    vr = DsparkVerifyResult()
    dspark_lib.dspark_verify_accept_and_rollback(
        ctypes.byref(st), draft, target, 124, ctypes.byref(seq_valid), ctypes.byref(vr)
    )
    assert vr.accepted == 2
    assert vr.emitted_count == 3
    assert list(vr.emitted_tokens[:3]) == [10, 20, 99]
    assert seq_valid.value == 127
    assert vr.rollback_tokens == 5
    assert vr.rolled_back_block == 1
    assert vr.rolled_back_block_id == 1
    assert vr.next_ctx_start == 124 and vr.next_ctx_count == 3

    # Full 7/7 accept emits 8 tokens (including bonus) with zero rollback
    target_all = (ctypes.c_uint32 * 8)(10, 20, 30, 40, 50, 60, 70, 88)
    seq_valid2 = ctypes.c_uint32(127)
    dspark_lib.dspark_verify_accept_and_rollback(
        ctypes.byref(st), draft, target_all, 127, ctypes.byref(seq_valid2), ctypes.byref(vr)
    )
    assert vr.accepted == 7 and vr.emitted_count == 8
    assert list(vr.emitted_tokens[:8]) == [10, 20, 30, 40, 50, 60, 70, 88]
    assert seq_valid2.value == 135
    assert vr.rollback_tokens == 0 and vr.rolled_back_block == 0


def test_c_host_drives_b20_kernels_and_rollback_in_rocjitsu(dspark_lib):
    """Drive REAL B20 GPU kernels via dspark_host.c packers + greedy decode loop in Mirage ROCjitsu.

    Tests:
      1. C dspark_pack_{fc,rope_ring,attn,markov}_dispatch execute cleanly on ROCjitsu.
      2. Bounded-poll timeout in k_dspark_markov_conf triggers automatic 1-token fallback.
      3. Full C dspark_run_greedy_decode crossing a 128-token block boundary with rejection,
         KV/index/score rollback, and continuation matches non-speculative greedy bit-exact.
    """
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    build_dir = Path(os.environ.get("MINIMAX_DSPARK_BUILD", str(HERE / "build" / "dspark_wip")))
    b17_dir = Path(os.environ.get("MINIMAX_PREFILL_BUILD", str(build_dir)))
    req = [build_dir / f for f in ("k_dspark_fc_bf16.bin", "k_dspark_rope_ring.bin", "k_dspark_attn_4096.bin", "k_dspark_markov_conf.bin")]
    req.append(b17_dir / "k_index_score_wmma.bin")
    if not all(p.exists() for p in req):
        pytest.skip("Missing compiled B20/B17 binaries for ROCjitsu integration test")

    rng = np.random.default_rng(20261216)
    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k_fc = kfd.load_kernel(build_dir / "k_dspark_fc_bf16.bin")
        k_rope = kfd.load_kernel(build_dir / "k_dspark_rope_ring.bin")
        k_mk = kfd.load_kernel(build_dir / "k_dspark_markov_conf.bin")
        k_score = kfd.load_kernel(b17_dir / "k_index_score_wmma.bin")

        # 1. Verify C packer -> ROCjitsu execution for k_dspark_fc_bf16
        M, K, N = 7, 128, 64
        x_bf = _f32_to_bf16(rng.normal(0.0, 0.3, size=(M, K)).astype(np.float32))
        w_bf = _f32_to_bf16(rng.normal(0.0, 0.3, size=(N, K)).astype(np.float32))
        bx, bw, by = kfd.alloc(x_bf.nbytes), kfd.alloc(w_bf.nbytes), kfd.alloc(M * N * 4, zero=True)
        bx.write_array(x_bf); bw.write_array(w_bf)
        fc_ka = DsparkFcKernarg(by.va, bw.va, bx.va, M, N, K, N * 4, K * 2, K * 2, 1, 0, 0)
        disp = DsparkDispatch()
        dspark_lib.dspark_pack_fc_dispatch(ctypes.byref(disp), ctypes.byref(fc_ka))
        kfd.dispatch(k_fc, bytes(disp.ka[: disp.ka_size]), grid_x=disp.grid_x, block_x=disp.block_x, lds_bytes=disp.lds_bytes)
        got_fc = by.read_array(np.float32, M * N).reshape(M, N)
        ref_fc = _bf16_to_f32(x_bf).astype(np.float64) @ _bf16_to_f32(w_bf).astype(np.float64).T
        assert np.linalg.norm(got_fc - ref_fc) / np.linalg.norm(ref_fc) < 1e-5

        # 2. Full C dspark_run_greedy_decode crossing 128-token boundary + real GPU Markov & timeout fallback!
        V, D, H, R = 64, 128, 128, 256
        max_pos = 180
        E = rng.normal(0.0, 0.4, size=(V, D)).astype(np.float32)
        Wq = rng.normal(0.0, 0.15, size=(D, D)).astype(np.float32)
        Wk = rng.normal(0.0, 0.15, size=(D, D)).astype(np.float32)
        Wv = rng.normal(0.0, 0.15, size=(D, D)).astype(np.float32)
        Wiq = rng.normal(0.0, 0.15, size=(D, D)).astype(np.float32)
        Wik = rng.normal(0.0, 0.15, size=(D, D)).astype(np.float32)
        Wlm = rng.normal(0.0, 0.2, size=(V, D)).astype(np.float32)

        inv_freq = 1.0 / (10_000_000.0 ** (np.arange(0, 64, 2, dtype=np.float64) / 64))
        ang = np.arange(max_pos, dtype=np.float64)[:, None] * inv_freq[None, :]
        cos_t, sin_t = np.cos(ang).astype(np.float32), np.sin(ang).astype(np.float32)
        knw = _f32_to_bf16(np.zeros((D,), dtype=np.float32))

        b_dk = kfd.alloc(4096 * D * 2, zero=True)
        b_dv = kfd.alloc(4096 * D * 2, zero=True)
        b_knw = kfd.alloc(knw.nbytes); b_knw.write_array(knw)
        b_cos = kfd.alloc(cos_t.nbytes); b_cos.write_array(cos_t)
        b_sin = kfd.alloc(sin_t.nbytes); b_sin.write_array(sin_t)

        # Markov GPU buffers
        w1 = _f32_to_bf16(rng.normal(0.0, 0.2, size=(V, R)).astype(np.float32))
        w2 = _f32_to_bf16(rng.normal(0.0, 0.2, size=(V, R)).astype(np.float32))
        hh = _f32_to_bf16(rng.normal(0.0, 0.2, size=(7, H)).astype(np.float32))
        cw = _f32_to_bf16(rng.normal(0.0, 0.1, size=(H + R,)).astype(np.float32))
        cb = np.array([0.0], dtype=np.float32)
        sent = np.full(3 * 7 * 4 * 4, 0x80000000, dtype=np.uint32)
        b_dt, b_cp, b_tr = kfd.alloc(7 * 4, zero=True), kfd.alloc(7 * 4, zero=True), kfd.alloc(64, zero=True)
        b_bl = kfd.alloc(7 * V * 4, zero=True)
        b_w1, b_w2, b_hh, b_cw = (kfd.alloc(a.nbytes) for a in (w1, w2, hh, cw))
        b_cb = kfd.alloc(64, zero=True)
        b_ib, b_wg = kfd.alloc(sent.nbytes), kfd.alloc(sent.nbytes)
        b_w1.write_array(w1); b_w2.write_array(w2); b_hh.write_array(hh); b_cw.write_array(cw); b_cb.write_array(cb)

        def run_target_range(toks, start_pos, kv_k, kv_v, ik_c, sc_h):
            M_r = len(toks)
            x = E[toks]
            q, k, v, iq, ik = x @ Wq.T, x @ Wk.T, x @ Wv.T, x @ Wiq.T, x @ Wik.T
            for r in range(M_r):
                p = start_pos + r
                kv_k[p] = _bf16_to_f32(_f32_to_bf16(k[r]))
                kv_v[p] = _bf16_to_f32(_f32_to_bf16(v[r]))
                ik_c[p] = _bf16_to_f32(_f32_to_bf16(ik[r]))
            pos = np.arange(start_pos, start_pos + M_r, dtype=np.int64)
            max_sb = int(pos[-1] // 128)
            if max_sb > 0:
                meta = np.zeros((M_r, 4), dtype=np.uint32)
                for r, p in enumerate(pos):
                    meta[r, 0], meta[r, 2] = int(p), int(p // 128)
                bsc = kfd.alloc(M_r * max_sb * 4, zero=True)
                biq = kfd.alloc(M_r * D * 2); biq.write_array(_f32_to_bf16(iq))
                bik = kfd.alloc(max_sb * 128 * D * 2); bik.write_array(_f32_to_bf16(ik_c[: max_sb * 128]))
                bmt = kfd.alloc(meta.nbytes); bmt.write_array(meta)
                ka = struct.pack("<QQQQQIIIIII", bsc.va, biq.va, bik.va, bmt.va, 0, M_r, max_sb, D * 2, max_sb, 0, 0)
                kfd.dispatch(k_score, ka, grid_x=max_sb * ((M_r + 63) // 64) * 128, block_x=128, lds_bytes=4096)
                gsc = bsc.read_array(np.float32, M_r * max_sb).reshape(M_r, max_sb)
                for r, p in enumerate(pos):
                    sb = int(p // 128)
                    if sb > 0:
                        sc_h[int(p), :sb] = gsc[r, :sb]
            out_argmax = []
            for r, p in enumerate(pos):
                pr = _softmax((q[r] @ kv_k[: int(p) + 1].T) / math.sqrt(D))
                o = pr @ kv_v[: int(p) + 1]
                sb = int(p // 128)
                if sb > 0:
                    o = o + 0.01 * float(np.sum(sc_h[int(p), :sb]))
                out_argmax.append(int(np.argmax(o @ Wlm.T)))
            return out_argmax

        prompt = list(rng.integers(0, V, size=124))
        # Reference non-speculative greedy run (20 generated tokens crossing 128 boundary)
        rk, rv, rik, rsc = tuple(np.zeros((max_pos, D), np.float32) for _ in range(3)) + (np.zeros((max_pos, 4), np.float32),)
        ref_first = run_target_range(prompt, 0, rk, rv, rik, rsc)[-1]
        ref_out = [ref_first]
        rpos = len(prompt)
        for _ in range(19):
            ref_out.append(run_target_range([ref_out[-1]], rpos, rk, rv, rik, rsc)[0])
            rpos += 1

        # Speculative run driven by C dspark_run_greedy_decode + real B20 kernels!
        sk, sv, sik, ssc = tuple(np.zeros((max_pos, D), np.float32) for _ in range(3)) + (np.zeros((max_pos, 4), np.float32),)
        sp_first = run_target_range(prompt, 0, sk, sv, sik, ssc)[-1]
        st = DsparkState()
        dspark_lib.dspark_state_init(ctypes.byref(st), max_pos, 200020, 32)
        dspark_lib.dspark_on_prefill_done(ctypes.byref(st), 0, len(prompt))

        round_num = [0]
        rb_events = []

        @DRAFT_CB
        def draft_cb(_ctx, last_tok, ctx_start, ctx_count, q_start, cur_slot, clr_slot, poll_lim, out_d, out_c, out_to):
            # Project accepted context rows into GPU 4096-ring via C dspark_pack_rope_ring_dispatch!
            if ctx_count > 0:
                cpos = np.arange(ctx_start, ctx_start + ctx_count, dtype=np.uint32)
                bki = kfd.alloc(ctx_count * D * 2); bki.write_array(_f32_to_bf16(sk[ctx_start : ctx_start + ctx_count]))
                bvi = kfd.alloc(ctx_count * D * 2); bvi.write_array(_f32_to_bf16(sv[ctx_start : ctx_start + ctx_count]))
                bcp = kfd.alloc(cpos.nbytes); bcp.write_array(cpos)
                rka = DsparkRopeRingKernarg(
                    0, b_dk.va, b_dv.va, 0, bki.va, bvi.va, 0, b_knw.va, b_cos.va, b_sin.va, bcp.va,
                    ctx_count, 1, 1, 4095, 0, 0,
                )
                rd = DsparkDispatch()
                dspark_lib.dspark_pack_rope_ring_dispatch(ctypes.byref(rd), ctypes.byref(rka))
                kfd.dispatch(k_rope, bytes(rd.ka[: rd.ka_size]), grid_x=rd.grid_x, block_x=rd.block_x)

            # Round 1: inject a genuine GPU bounded-poll timeout (tp_size=2 with missing peer 1) to test fallback!
            rn = round_num[0]
            round_num[0] += 1
            b_ib.write_array(sent)
            b_wg.write_array(sent)
            b_tr.write_array(np.zeros(4, dtype=np.uint32))
            tp_s = 2 if rn == 1 else 1
            # Bias base_logits to produce partial match across 128-boundary on round 0
            bl = rng.normal(0.0, 0.2, size=(7, V)).astype(np.float32)
            if rn == 0:
                bl[0, ref_out[1]] = 50.0
                bl[1, ref_out[2]] = 50.0
                bl[2, (ref_out[3] + 1) % V] = 50.0  # force reject at tau=2 across 128-boundary!
            b_bl.write_array(bl)

            mka = DsparkMarkovKernarg(
                b_dt.va, b_cp.va, b_bl.va, b_w1.va, b_w2.va, b_hh.va, b_cw.va, b_cb.va,
                b_ib.va, b_ib.va, 0, 0, b_wg.va, b_tr.va,
                7, V, 0, H, last_tok, 0, tp_s, 1, cur_slot, clr_slot, poll_lim, 0,
            )
            md = DsparkDispatch()
            dspark_lib.dspark_pack_markov_dispatch(ctypes.byref(md), ctypes.byref(st), ctypes.byref(mka))
            kfd.dispatch(k_mk, bytes(md.ka[: md.ka_size]), grid_x=md.grid_x, block_x=md.block_x, lds_bytes=md.lds_bytes)

            dt = b_dt.read_array(np.uint32, 7)
            cp = b_cp.read_array(np.float32, 7)
            tr = b_tr.read_array(np.uint32, 4)
            for i in range(7):
                out_d[i] = int(dt[i])
                out_c[i] = float(cp[i])
            for i in range(4):
                out_to[i] = int(tr[i])
            return 0

        @VERIFY_CB
        def verify_cb(_ctx, vtoks_p, start_pos, out_arg_p):
            toks = [int(vtoks_p[i]) for i in range(8)]
            ags = run_target_range(toks, start_pos, sk, sv, sik, ssc)
            for i in range(8):
                out_arg_p[i] = ags[i]
            return 0

        @ROLLBACK_CB
        def rollback_cb(_ctx, new_v, old_e, blk_rb, blk_id):
            rb_events.append((new_v, old_e, blk_rb, blk_id))
            # Poison rolled-back K, V, index keys, and block scores to prove zero stale reads!
            sk[new_v:old_e] = np.nan
            sv[new_v:old_e] = np.nan
            sik[new_v:old_e] = np.nan
            ssc[new_v:old_e] = np.nan

        @FWD1_CB
        def fwd1_cb(_ctx, tok, pos):
            return run_target_range([tok], pos, sk, sv, sik, ssc)[0]

        ops = DsparkBackendOps(draft_cb, verify_cb, rollback_cb, fwd1_cb)
        cached = (ctypes.c_uint32 * max_pos)()
        for i, t in enumerate(prompt):
            cached[i] = t
        seq_valid = ctypes.c_uint32(len(prompt))
        sp_out = (ctypes.c_uint32 * 20)()

        n_sent = dspark_lib.dspark_run_greedy_decode(
            ctypes.byref(st), ctypes.byref(ops), None, sp_first,
            cached, ctypes.byref(seq_valid), 20, 1, sp_out,
        )
        assert n_sent == 20
        assert list(sp_out) == ref_out, f"Speculative {list(sp_out)} != reference {ref_out}"
        assert st.markov_timeouts == 1, "Expected 1 bounded-poll timeout fallback!"
        assert st.block_rollbacks >= 1, "Expected >= 1 128-token block-boundary rollback!"
        # Target K, V, index keys, and valid block scores must match non-speculative bit-exact!
        v_end = seq_valid.value
        assert np.array_equal(sk[:v_end], rk[:v_end])
        assert np.array_equal(sv[:v_end], rv[:v_end])
        assert np.array_equal(sik[:v_end], rik[:v_end])
        for p in range(v_end):
            sb = p // 128
            if sb > 0:
                assert np.array_equal(ssc[p, :sb], rsc[p, :sb])


def test_verify8_aux_capture_and_batched_head_in_rocjitsu():
    """Verify 8-row aux tap capture, batched BF16 lm_head, and batched argmax on ROCjitsu."""
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    build_dir = Path(os.environ.get("MINIMAX_VERIFY8_BUILD", str(HERE / "build")))
    req = [build_dir / f for f in ("k_aux_capture_bf16_prefill.bin", "k_gemv_bf16_prefill.bin", "k_gemv_bf16.bin", "k_argmax_f32.bin")]
    if not all(p.exists() for p in req):
        pytest.skip("Missing compiled 8-row verify binaries (build with SPX_TP4=1 DSPARK=1)")

    rng = np.random.default_rng(20261217)
    rows = 8
    H = 6144
    M_vocab = 64
    K_head = 256

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k_aux = kfd.load_kernel(build_dir / "k_aux_capture_bf16_prefill.bin")
        k_head = kfd.load_kernel(build_dir / "k_gemv_bf16_prefill.bin")
        k_scalar = kfd.load_kernel(build_dir / "k_gemv_bf16.bin")
        k_arg = kfd.load_kernel(build_dir / "k_argmax_f32.bin")

        # 1. 5-tap aux capture: F32 [8, 6144] -> BF16 [8, 5, 6144] (row stride 61440 B)
        b_aux = kfd.alloc(rows * 5 * H * 2)
        b_hid = kfd.alloc(rows * H * 4)
        ref_aux = np.zeros((rows, 5, H), dtype=np.uint16)
        for tap in range(5):
            hid = rng.standard_normal((rows, H)).astype(np.float32) * 2.0
            b_hid.write_array(hid)
            ref_aux[:, tap, :] = _f32_to_bf16(hid)
            ka = struct.pack("<QQIIII", b_aux.va + tap * H * 2, b_hid.va, H, 5 * H * 2, 0, 4095)
            kfd.dispatch(k_aux, ka, grid_x=(H // 4) * rows, block_x=64, lds_bytes=0)
        got_aux = b_aux.read_array(np.uint16, rows * 5 * H).reshape(rows, 5, H)
        assert np.array_equal(got_aux, ref_aux), "8-row aux BF16 RNE mismatch!"

        # 2. 8-row BF16 lm_head + 8-row argmax
        # Note: k_gemv_bf16_prefill advances x by MM_ROW_BYTES = 6144*2 = 12288 B.
        x_f32 = rng.standard_normal((rows, H)).astype(np.float32) * 0.5
        x_bf16 = _f32_to_bf16(x_f32)
        w_f32 = rng.standard_normal((M_vocab, K_head)).astype(np.float32) * 0.5
        w_bf16 = _f32_to_bf16(w_f32)
        bx = kfd.alloc(x_bf16.nbytes); bx.write_array(x_bf16)
        bw = kfd.alloc(w_bf16.nbytes); bw.write_array(w_bf16)
        blog = kfd.alloc(rows * M_vocab * 4)
        bval = kfd.alloc(rows * 4)
        bidx = kfd.alloc(rows * 4)

        ka_head = struct.pack("<QQQII", blog.va, bw.va, bx.va, M_vocab, K_head)
        kfd.dispatch(k_head, ka_head, grid_x=(M_vocab // 16) * 32, block_x=32, lds_bytes=0)

        voff = 50016
        ka_arg = struct.pack("<QQQII", bval.va, bidx.va, blog.va, M_vocab, voff)
        kfd.dispatch(k_arg, ka_arg, grid_x=512 * rows, block_x=512, lds_bytes=4096)

        got_log = blog.read_array(np.float32, rows * M_vocab).reshape(rows, M_vocab)
        ref_log = _bf16_to_f32(x_bf16[:, :K_head]) @ _bf16_to_f32(w_bf16).T
        assert np.max(np.abs(got_log - ref_log)) < 1e-4, "8-row lm_head logits mismatch!"

        got_val = bval.read_array(np.float32, rows)
        got_idx = bidx.read_array(np.uint32, rows)
        ref_idx = np.argmax(got_log, axis=1).astype(np.uint32) + voff
        ref_val = np.max(got_log, axis=1)
        assert np.array_equal(got_idx, ref_idx), f"8-row argmax idx {got_idx} != {ref_idx}"
        assert np.array_equal(got_val, ref_val), "8-row argmax val mismatch!"

        for r in range(rows):
            ka = struct.pack("<QQQII", blog.va, bw.va, bx.va + r * H * 2, M_vocab, K_head)
            kfd.dispatch(k_scalar, ka, grid_x=(M_vocab // 16) * 32, block_x=32, lds_bytes=0)
            assert np.array_equal(blog.read_array(np.float32, M_vocab), got_log[r])

        # The original wave visited stripes in order, then reduced lanes
        # with XOR 16,8,4,2,1. Preserve both tie rules across wave boundaries.
        n = 50016
        scores = np.zeros((2, n), dtype=np.float32)
        scores[0, [1, 16, n - 16]] = 10
        scores[1, -1] = 20
        buf = kfd.alloc(scores.nbytes)
        buf.write_array(scores)
        ka = struct.pack("<QQQII", bval.va, bidx.va, buf.va, n, voff)
        kfd.dispatch(k_arg, ka, grid_x=2 * 512, block_x=512, lds_bytes=4096)
        assert np.array_equal(bidx.read_array(np.uint32, 2), [voff + 16, voff + n - 1])
        assert np.array_equal(bval.read_array(np.float32, 2), [10, 20])


def test_dspark_draft_c_dispatch_plan_and_sincos():
    """Compile dspark_draft.c against a mock KFD harness and verify packet plan,
    kernargs, Lamport AR slot rotation, BF16->F32 conf_b, timeout aggregation, and RoPE sin/cos."""
    harness_c = r"""
    #include <stdint.h>
    #include <stdlib.h>
    #include <string.h>
    #include "dspark_host.h"

    typedef struct {
        uint64_t f[18];
    } MockLayer;

    uint64_t g_kcode_va[4] = {0x10000000ULL, 0x20000000ULL, 0x30000000ULL, 0x40000000ULL};
    uint64_t g_dspark_kcode_base[4] = {0x11000000ULL, 0x21000000ULL, 0x31000000ULL, 0x41000000ULL};
    uint64_t g_dspark_prefill_off = 0x20000ULL;
    uint64_t g_hidden[4], g_normed[4], g_q_buf[4], g_k_buf[4], g_v_buf[4], g_attn_out[4];
    uint64_t g_p_attn[4], g_p_ffn[4], g_act_buf[4], g_lm_logits[4], g_dspark_aux[4];
    uint64_t g_replay_errors = 0x55000000ULL;
    uint64_t g_embed_tokens_vram[4], g_lm_head[4], g_dspark_fc[4], g_dspark_hidden_norm[4];
    uint64_t g_dspark_final_norm[4], g_dspark_conf_w[4], g_dspark_conf_b[4];
    uint64_t g_dspark_markov_w1[4], g_dspark_markov_w2[4];

    static MockLayer g_mock_layers[4][65];
    static uint16_t g_mock_conf_b_bf16[4] = {0x3FC0u, 0x3FC0u, 0x3FC0u, 0x3FC0u}; /* +1.5f */
    static uint32_t g_pkt_count[4];
    static uint32_t g_live_direct[4];
    static uint32_t g_ib_calls[4];
    static uint32_t g_ib_rec_calls[4];
    static uint32_t g_sys_count[4];
    static uint32_t g_ar_cur_slots[32];
    static uint32_t g_ar_recorded[4], g_ar_invalid;
    static uint64_t g_ar_end[4];
    static uint32_t g_ar_n;
    static uint32_t g_attn_ctx_lens[64];
    static uint32_t g_attn_qstarts[64];
    static uint32_t g_attn_n;
    static uint32_t g_ctx_rope_gx[16];
    static uint32_t g_ctx_rope_n;
    static uint32_t g_embed_toks[8];
    static uint32_t g_embed_n;
    static uint32_t g_mk_toks[8];
    static uint32_t g_mk_n;
    static uint64_t g_last_sh_io;
    static uint64_t g_cos_va0, g_sin_va0;
    static uint64_t g_conf_b_f32_va0;
    static int g_inject_timeout_rank2;

    static uint64_t g_rec_va[4];
    static uint32_t g_rec_max_dw[4];
    static uint32_t g_rec_dw[4];
    static int g_rec_on[4];

    static void mock_inspect_pkt(uint32_t gpu, uint64_t desc, uint64_t ka, uint32_t gx, int is_sys) {
        g_pkt_count[gpu]++;
        if (is_sys) g_sys_count[gpu]++;
        if (gpu == 0 && desc == g_kcode_va[0] + g_dspark_prefill_off + 0u * 4096u && g_embed_n < 8u) {
            const uint32_t *p32 = (const uint32_t *)(uintptr_t)ka;
            g_embed_toks[g_embed_n++] = p32[6];
        }
        if (gpu == 0 && desc == g_kcode_va[0] + g_dspark_prefill_off + 15u * 4096u && g_ar_n < 32u) {
            const uint32_t *p32 = (const uint32_t *)(uintptr_t)ka;
            g_ar_cur_slots[g_ar_n++] = p32[24] / (4u * 6144u * 4u * 8u);
        }
        if (gpu == 0 && desc == g_dspark_kcode_base[0] + 1u * 4096u) {
            const DsparkRopeRingKernarg *rka = (const DsparkRopeRingKernarg *)(uintptr_t)ka;
            if (rka->flags == 0u && g_ctx_rope_n < 16u) g_ctx_rope_gx[g_ctx_rope_n++] = gx;
        }
        if (gpu == 0 && desc == g_dspark_kcode_base[0] + 2u * 4096u && g_attn_n < 64u) {
            const DsparkAttnKernarg *aka = (const DsparkAttnKernarg *)(uintptr_t)ka;
            g_attn_ctx_lens[g_attn_n] = aka->ctx_len;
            g_attn_qstarts[g_attn_n] = aka->query_start_pos;
            g_attn_n++;
        }
        if (gpu == 0 && desc == g_dspark_kcode_base[0] + 3u * 4096u && g_mk_n < 8u) {
            const DsparkMarkovKernarg *mka = (const DsparkMarkovKernarg *)(uintptr_t)ka;
            g_mk_toks[g_mk_n++] = mka->last_token;
        }
    }

    static void mock_emit(uint32_t gpu, uint64_t desc, uint64_t ka, uint32_t gx, uint32_t bx, uint32_t lds, int is_sys) {
        if (g_rec_on[gpu]) {
            if (g_ar_end[gpu] && ka < g_ar_end[gpu])
                g_ar_invalid = 1;
            g_ar_end[gpu] = 0;
            if (desc == g_kcode_va[gpu] + g_dspark_prefill_off + 15u * 4096u) {
                const uint64_t *args = (const uint64_t *)(uintptr_t)ka;
                g_ar_recorded[gpu]++;
                if (gx != 8u * 1536u || bx != 64u || lds != 0u)
                    g_ar_invalid = 1;
                if (args[13] != g_replay_errors)
                    g_ar_invalid = 1;
                g_ar_end[gpu] = ka + 112u;
            }
            uint8_t *p = (uint8_t *)(uintptr_t)(g_rec_va[gpu] + (uint64_t)g_rec_dw[gpu] * 4u);
            memset(p, 0, 64u);
            *(uint16_t *)(p + 0x00) = is_sys ? 0x1502u : 0x0B02u;
            *(uint16_t *)(p + 0x04) = (uint16_t)bx;
            *(uint32_t *)(p + 0x0C) = gx;
            *(uint32_t *)(p + 0x1C) = lds;
            *(uint64_t *)(p + 0x20) = desc;
            *(uint64_t *)(p + 0x28) = ka;
            g_rec_dw[gpu] += 16u;
            return;
        }
        g_live_direct[gpu]++;
        mock_inspect_pkt(gpu, desc, ka, gx, is_sys);
    }

    uint64_t kfd_mgpu_ib_alloc(uint32_t gpu, uint64_t size) {
        (void)gpu;
        return (uint64_t)(uintptr_t)calloc(1, (size_t)size);
    }
    void kfd_mgpu_ib_begin(uint32_t gpu, uint64_t ib_va, uint32_t max_bytes) {
        g_rec_va[gpu] = ib_va;
        g_rec_max_dw[gpu] = max_bytes / 4u;
        g_rec_dw[gpu] = 0u;
        g_rec_on[gpu] = 1;
        g_ib_rec_calls[gpu]++;
    }
    uint32_t kfd_mgpu_ib_end(uint32_t gpu) {
        g_rec_on[gpu] = 0;
        return g_rec_dw[gpu];
    }
    void kfd_mgpu_enqueue_ib(uint32_t gpu, uint64_t ib_va, uint32_t ib_dw) {
        g_ib_calls[gpu]++;
        uint32_t npkts = ib_dw / 16u;
        for (uint32_t i = 0u; i < npkts; ++i) {
            const uint8_t *p = (const uint8_t *)(uintptr_t)(ib_va + (uint64_t)i * 64u);
            uint16_t hdr = *(const uint16_t *)(p + 0x00);
            uint32_t gx = *(const uint32_t *)(p + 0x0C);
            uint64_t desc = *(const uint64_t *)(p + 0x20);
            uint64_t ka = *(const uint64_t *)(p + 0x28);
            mock_inspect_pkt(gpu, desc, ka, gx, hdr == 0x1502u);
        }
    }

    const void *st_get_layer(uint32_t gpu, uint32_t layer_idx) {
        return &g_mock_layers[gpu][layer_idx];
    }
    uint64_t kfd_mgpu_alloc_vram(uint32_t gpu, uint64_t size, uint32_t flags) {
        (void)flags;
        /* Keep cos/sin mock allocations tiny (only used for test positions < 16384 in mock? No: real malloc) */
        void *p = calloc(1, (size_t)size);
        if (gpu == 0 && size == (uint64_t)1048576u * 32u * 4u) {
            if (!g_cos_va0) g_cos_va0 = (uint64_t)(uintptr_t)p;
            else if (!g_sin_va0) g_sin_va0 = (uint64_t)(uintptr_t)p;
        }
        if (gpu == 0 && size == 64u) g_conf_b_f32_va0 = (uint64_t)(uintptr_t)p;
        return (uint64_t)(uintptr_t)p;
    }
    uint64_t kfd_mgpu_alloc_vram_p2p(uint32_t owner_gpu, uint64_t size) {
        (void)owner_gpu;
        return (uint64_t)(uintptr_t)calloc(1, (size_t)size);
    }
    uint64_t kfd_mgpu_alloc_shared(uint64_t size) {
        void *p = calloc(1, (size_t)size);
        g_last_sh_io = (uint64_t)(uintptr_t)p;
        return g_last_sh_io;
    }
    void kfd_mgpu_enqueue(uint32_t gpu, uint64_t desc, uint64_t ka, uint32_t gx, uint32_t bx, uint32_t lds) {
        mock_emit(gpu, desc, ka, gx, bx, lds, 0);
    }
    void kfd_mgpu_enqueue_norel(uint32_t gpu, uint64_t desc, uint64_t ka, uint32_t gx, uint32_t bx, uint32_t lds) {
        mock_emit(gpu, desc, ka, gx, bx, lds, 0);
    }
    void kfd_mgpu_enqueue_sys(uint32_t gpu, uint64_t desc, uint64_t ka, uint32_t gx, uint32_t bx, uint32_t lds) {
        mock_emit(gpu, desc, ka, gx, bx, lds, 1);
    }
    int64_t kfd_mgpu_sync_all(void) {
        uint32_t *sh = (uint32_t *)(uintptr_t)g_last_sh_io;
        float *cf = (float *)(uintptr_t)(g_last_sh_io + 32u);
        for (uint32_t i = 0; i < 7u; ++i) { sh[i] = 100u + i; cf[i] = 0.5f + 0.05f * (float)i; }
        if (g_inject_timeout_rank2) {
            uint32_t *r2 = (uint32_t *)(uintptr_t)(g_last_sh_io + 2u * 128u + 64u);
            r2[0] = 1u; r2[1] = 2u; r2[2] = 4u; r2[3] = 2u;
        }
        return 0;
    }

    extern int forward_dspark_draft_7(
        uint32_t, uint32_t, uint32_t, uint32_t, uint32_t, uint32_t, uint32_t,
        uint32_t[7], float[7], uint32_t[4]);

    int run_mock_test(uint32_t out_counts[8], float out_conf_b[1], float out_sc[4], uint32_t out_to[4], uint32_t out_ar[20], uint32_t out_attn_ctx[4], uint32_t out_attn_qstart[4], uint32_t out_ib_stats[12]) {
        for (uint32_t g = 0; g < 4u; ++g) {
            g_dspark_conf_b[g] = (uint64_t)(uintptr_t)&g_mock_conf_b_bf16[g];
            g_pkt_count[g] = 0; g_sys_count[g] = 0; g_live_direct[g] = 0; g_ib_calls[g] = 0; g_ib_rec_calls[g] = 0;
        }
        g_ar_n = 0; g_attn_n = 0; g_ctx_rope_n = 0; g_embed_n = 0; g_mk_n = 0; g_inject_timeout_rank2 = 0;
        uint32_t dt[7], to[4]; float cf[7];
        /* Call 1: ctx_count = 3, query_start_pos = 131072 -> 66 packets/rank via 2 IB replays */
        if (forward_dspark_draft_7(42u, 131069u, 3u, 131072u, 0u, 2u, 98304u, dt, cf, to) != 0)
            return -1;
        for (uint32_t g = 0; g < 4u; ++g) {
            if (g_ar_invalid || g_ar_recorded[g] != 10u)
                return -6;
            out_counts[g] = g_pkt_count[g];
        }
        out_ib_stats[0] = g_ib_calls[0];
        out_ib_stats[1] = g_live_direct[0];
        out_ib_stats[2] = g_ctx_rope_gx[0];
        if (dt[0] != 100u || dt[6] != 106u || to[0] != 0u) return -2;
        out_attn_ctx[0] = g_attn_ctx_lens[0];
        out_attn_qstart[0] = g_attn_qstarts[0];

        /* Call 2: ctx_count = 0, query_start_pos = 131080, inject rank-2 timeout -> 54 packets/rank via 1 IB replay */
        for (uint32_t g = 0; g < 4u; ++g) { g_pkt_count[g] = 0; g_ib_calls[g] = 0; g_live_direct[g] = 0; }
        g_inject_timeout_rank2 = 1;
        if (forward_dspark_draft_7(77u, 131080u, 0u, 131080u, 1u, 0u, 98304u, dt, cf, to) != 0)
            return -3;
        for (uint32_t g = 0; g < 4u; ++g) out_counts[4u + g] = g_pkt_count[g];
        out_ib_stats[3] = g_ib_calls[0];
        out_ib_stats[4] = g_live_direct[0];
        for (uint32_t i = 0; i < 4u; ++i) out_to[i] = to[i];
        out_attn_ctx[1] = g_attn_ctx_lens[5];
        out_attn_qstart[1] = g_attn_qstarts[5];

        /* Calls 3 & 4: long-context ring wrap positions 4097 and 8191 */
        g_inject_timeout_rank2 = 0;
        if (forward_dspark_draft_7(11u, 4096u, 1u, 4097u, 2u, 1u, 98304u, dt, cf, to) != 0)
            return -4;
        out_attn_ctx[2] = g_attn_ctx_lens[10];
        out_attn_qstart[2] = g_attn_qstarts[10];
        if (forward_dspark_draft_7(12u, 8190u, 1u, 8191u, 0u, 2u, 98304u, dt, cf, to) != 0)
            return -5;
        out_attn_ctx[3] = g_attn_ctx_lens[15];
        out_attn_qstart[3] = g_attn_qstarts[15];
        out_ib_stats[5] = g_ib_rec_calls[0];
        out_ib_stats[6] = g_ctx_rope_gx[5];
        out_ib_stats[7] = g_embed_toks[0];
        out_ib_stats[8] = g_embed_toks[1];
        out_ib_stats[9] = g_mk_toks[0];
        out_ib_stats[10] = g_mk_toks[1];
        out_ib_stats[11] = g_mk_toks[3];

        out_conf_b[0] = *(const float *)(uintptr_t)g_conf_b_f32_va0;
        const float *ct = (const float *)(uintptr_t)g_cos_va0;
        const float *st = (const float *)(uintptr_t)g_sin_va0;
        out_sc[0] = st[131072u * 32u + 0u];
        out_sc[1] = ct[131072u * 32u + 0u];
        out_sc[2] = st[131072u * 32u + 15u];
        out_sc[3] = ct[131072u * 32u + 15u];
        for (uint32_t i = 0; i < 20u; ++i) out_ar[i] = g_ar_cur_slots[i];
        return 0;
    }
    """
    with tempfile.TemporaryDirectory() as td:
        hc = Path(td) / "mock_harness.c"
        so = Path(td) / "libdspark_draft_mock.so"
        hc.write_text(harness_c)
        subprocess.run(
            [
                "gcc", "-O2", "-shared", "-fPIC", "-Wall", "-Wextra", "-Werror",
                f"-I{HERE}", str(HERE / "dspark_host.c"), str(HERE / "dspark_draft.c"),
                str(hc), "-o", str(so),
            ],
            check=True,
        )
        lib = ctypes.CDLL(str(so))
        counts = (ctypes.c_uint32 * 8)()
        conf_b = (ctypes.c_float * 1)()
        sc = (ctypes.c_float * 4)()
        to = (ctypes.c_uint32 * 4)()
        ar = (ctypes.c_uint32 * 20)()
        attn_ctx = (ctypes.c_uint32 * 4)()
        attn_qs = (ctypes.c_uint32 * 4)()
        ib_stats = (ctypes.c_uint32 * 12)()
        rc = lib.run_mock_test(counts, conf_b, sc, to, ar, attn_ctx, attn_qs, ib_stats)
        assert rc == 0, f"run_mock_test failed with {rc}"
        # Call 1 (ctx=3): 71 packets via 2 IB replays (12 ctx_ib + 59 bb_ib incl. 5 split-KV merges), 0 direct enqueues
        assert list(counts[:4]) == [71, 71, 71, 71]
        assert ib_stats[0] == 2 and ib_stats[1] == 0 and ib_stats[2] == 3 * 32
        # Call 2 (ctx==0): 59 packets via 1 IB replay (bb_ib), 0 direct enqueues
        assert list(counts[4:]) == [59, 59, 59, 59]
        assert ib_stats[3] == 1 and ib_stats[4] == 0
        # IBs recorded once during init (ctx_ib + bb_ib = 2), patched across calls
        assert ib_stats[5] == 2 and ib_stats[6] == 1 * 32
        assert list(ib_stats[7:12]) == [42, 77, 42, 77, 12]
        # Long-context ctx_len must equal query_start_pos (exclusive upper bound), never capped at 4096!
        assert list(attn_ctx) == [131072, 131080, 4097, 8191]
        assert list(attn_qs) == [131072, 131080, 4097, 8191]
        # BF16 0x3FC0 -> +1.5f exact
        assert conf_b[0] == 1.5
        # Rank-2 timeout aggregated cleanly
        assert list(to) == [1, 2, 4, 2]
        # Dedicated Lamport AR 3-slot rotation wraps cleanly across 2 calls (10 ARs each)
        assert list(ar) == [i % 3 for i in range(20)]
        # Freestanding sin/cos accuracy at pos=131072 (< 2e-6)
        inv0 = np.float32(1.0)
        inv15 = np.frombuffer(struct.pack("<I", 0x3a092e02), dtype=np.float32)[0]
        assert abs(sc[0] - math.sin(131072.0 * float(inv0))) < 2e-6
        assert abs(sc[1] - math.cos(131072.0 * float(inv0))) < 2e-6
        assert abs(sc[2] - math.sin(131072.0 * float(inv15))) < 2e-6
        assert abs(sc[3] - math.cos(131072.0 * float(inv15))) < 2e-6


def test_long_context_ring_attn_in_rocjitsu():
    """Verify k_dspark_attn_4096 visits all 4095 ring context rows at q_start = 4097, 8191, 131072."""
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")
    build_dir = Path(os.environ.get("MINIMAX_DSPARK_BUILD", str(HERE / "build" / "dspark_wip")))
    k_path = build_dir / "k_dspark_attn_4096.bin"
    if not k_path.exists():
        pytest.skip("Missing compiled k_dspark_attn_4096.bin")

    rng = np.random.default_rng(20261218)
    M, n_q, n_kv, D, ring_sz = 7, 1, 1, 128, 4096
    scale = 1.0 / math.sqrt(D)
    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k_attn = kfd.load_kernel(k_path)
        k_ring = _bf16_to_f32(_f32_to_bf16(rng.standard_normal((ring_sz, n_kv, D)).astype(np.float32) * 0.25))
        v_ring = _bf16_to_f32(_f32_to_bf16(rng.standard_normal((ring_sz, n_kv, D)).astype(np.float32) * 0.25))
        q_in = _bf16_to_f32(_f32_to_bf16(rng.standard_normal((M, n_q, D)).astype(np.float32) * 0.25))
        k_q = _bf16_to_f32(_f32_to_bf16(rng.standard_normal((M, n_kv, D)).astype(np.float32) * 0.25))
        v_q = _bf16_to_f32(_f32_to_bf16(rng.standard_normal((M, n_kv, D)).astype(np.float32) * 0.25))
        b_kr = kfd.alloc(ring_sz * D * 2); b_kr.write_array(_f32_to_bf16(k_ring))
        b_vr = kfd.alloc(ring_sz * D * 2); b_vr.write_array(_f32_to_bf16(v_ring))
        b_q = kfd.alloc(M * D * 2); b_q.write_array(_f32_to_bf16(q_in))
        b_kq = kfd.alloc(M * D * 2); b_kq.write_array(_f32_to_bf16(k_q))
        b_vq = kfd.alloc(M * D * 2); b_vq.write_array(_f32_to_bf16(v_q))
        b_out = kfd.alloc(M * D * 2)

        for q_start in (4097, 8191, 131072):
            aka = DsparkAttnKernarg(
                b_out.va, b_q.va, b_kr.va, b_vr.va, b_kq.va, b_vq.va,
                M, n_q, n_kv, q_start, q_start, ring_sz, ring_sz - 1, 0, 0, 0,
            )
            kfd.dispatch(k_attn, bytes(aka), grid_x=M * n_q * 128, block_x=128, lds_bytes=0)
            got = _bf16_to_f32(b_out.read_array(np.uint16, M * D).reshape(M, D))
            for r in range(M):
                q_pos = q_start + r
                p_lo = q_pos - (ring_sz - 1)
                c_idx = np.arange(p_lo, q_start, dtype=np.int64) & (ring_sz - 1)
                K_all = np.concatenate([k_ring[c_idx, 0], k_q[:, 0]], axis=0)
                V_all = np.concatenate([v_ring[c_idx, 0], v_q[:, 0]], axis=0)
                probs = _softmax((q_in[r, 0] @ K_all.T) * scale)
                ref = probs @ V_all
                err = float(np.max(np.abs(got[r] - ref)))
                assert err < 2e-2, f"q_start={q_start} row={r} max_err={err}"


def test_prompt_tail_aux_ring_capture_1_8_64_in_rocjitsu():
    """Verify 1-row, 8-row, and 64-row k_aux_capture_bf16 write into the 4096-slot aux ring across wraparound."""
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")
    build_dir = Path(os.environ.get("MINIMAX_VERIFY8_BUILD", str(HERE / "build")))
    req = [build_dir / f for f in (
        "k_aux_capture_bf16.bin",
        "k_aux_capture_bf16_prefill.bin",
        "k_aux_capture_bf16_tile64.bin",
    )]
    if not all(p.exists() for p in req):
        pytest.skip("Missing compiled 1/8/64-row aux capture binaries (build with CHUNK_PREFILL=1 DSPARK=1)")

    # Verify kernel descriptor kernarg_segment_size (+0x08) >= 32 B on all three variants!
    for p in req:
        ka_size = struct.unpack_from("<I", p.read_bytes(), 8)[0]
        assert ka_size >= 32, f"{p.name} descriptor kernarg_segment_size={ka_size} < 32"

    rng = np.random.default_rng(20261219)
    H = 6144
    ring_sz = 4096
    ring_mask = ring_sz - 1
    row_stride = 5 * H * 2  # 61440 B

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k1 = kfd.load_kernel(build_dir / "k_aux_capture_bf16.bin")
        k8 = kfd.load_kernel(build_dir / "k_aux_capture_bf16_prefill.bin")
        k64 = kfd.load_kernel(build_dir / "k_aux_capture_bf16_tile64.bin")

        b_ring = kfd.alloc(ring_sz * row_stride)
        b_hid = kfd.alloc(64 * H * 4)

        # Keep reference only for the positions we write (check wraparound around 4096)
        expected = {}  # slot -> uint16[5, H]

        def run_capture(kern, rows, start_pos):
            for tap in range(5):
                hid = rng.standard_normal((rows, H)).astype(np.float32) * 1.5
                b_hid.write_array(hid)
                bf = _f32_to_bf16(hid)
                for r in range(rows):
                    slot = (start_pos + r) & ring_mask
                    if slot not in expected:
                        expected[slot] = np.zeros((5, H), dtype=np.uint16)
                    expected[slot][tap, :] = bf[r]
                ka = struct.pack("<QQIIII", b_ring.va + tap * H * 2, b_hid.va, H, row_stride, start_pos, ring_mask)
                kfd.dispatch(kern, ka, grid_x=(H // 4) * rows, block_x=64, lds_bytes=0)

        # 64-row chunk ending at 4096, 64-row chunk wrapping to slot 0..63, 8-row straddling 4092..4099, 1-row at 8191
        run_capture(k64, 64, 4032)
        run_capture(k64, 64, 4096)
        run_capture(k8, 8, 4092)
        run_capture(k1, 1, 8191)

        ring_raw = b_ring.read_array(np.uint16, ring_sz * 5 * H).reshape(ring_sz, 5, H)
        for slot, ref_mat in expected.items():
            assert np.array_equal(ring_raw[slot], ref_mat), f"Aux ring mismatch at slot {slot}"


def test_dspark_draft_c_prompt_tail_multi_chunk_wrap():
    """Verify dspark_draft.c projects full prompt tails (130 rows across 4096 wrap and full 4096 rows at 128K)."""
    harness_c = r"""
    #include <stdint.h>
    #include <stdlib.h>
    #include <string.h>
    #include "dspark_host.h"

    typedef struct { uint64_t f[18]; } MockLayer;

    uint64_t g_kcode_va[4] = {0x10000000ULL, 0x20000000ULL, 0x30000000ULL, 0x40000000ULL};
    uint64_t g_dspark_kcode_base[4] = {0x11000000ULL, 0x21000000ULL, 0x31000000ULL, 0x41000000ULL};
    uint64_t g_dspark_prefill_off = 0x20000ULL;
    uint64_t g_hidden[4], g_normed[4], g_q_buf[4], g_k_buf[4], g_v_buf[4], g_attn_out[4];
    uint64_t g_p_attn[4], g_p_ffn[4], g_act_buf[4], g_lm_logits[4];
    uint64_t g_dspark_aux[4] = {0x70000000ULL, 0x71000000ULL, 0x72000000ULL, 0x73000000ULL};
    uint64_t g_replay_errors = 0x55000000ULL;
    uint64_t g_embed_tokens_vram[4], g_lm_head[4], g_dspark_fc[4], g_dspark_hidden_norm[4];
    uint64_t g_dspark_final_norm[4], g_dspark_conf_w[4], g_dspark_conf_b[4];
    uint64_t g_dspark_markov_w1[4], g_dspark_markov_w2[4];

    static MockLayer g_mock_layers[4][65];
    static uint16_t g_mock_conf_b_bf16[4] = {0x3F80u, 0x3F80u, 0x3F80u, 0x3F80u};
    static uint64_t g_last_sh_io;
    static uint32_t g_fc_m_list[128];
    static uint64_t g_fc_x_list[128];
    static uint32_t g_fc_n;
    static uint32_t g_rope_pos0_list[128];
    static uint32_t g_rope_n;
    static uint64_t g_rec_va[4];
    static uint32_t g_rec_dw[4];
    static int g_rec_on[4];

    const void *st_get_layer(uint32_t gpu, uint32_t layer_idx) { return &g_mock_layers[gpu][layer_idx]; }
    uint64_t kfd_mgpu_alloc_vram(uint32_t gpu, uint64_t size, uint32_t flags) {
        (void)gpu; (void)flags;
        return (uint64_t)(uintptr_t)calloc(1, (size_t)size);
    }
    uint64_t kfd_mgpu_alloc_vram_p2p(uint32_t owner_gpu, uint64_t size) {
        (void)owner_gpu;
        return (uint64_t)(uintptr_t)calloc(1, (size_t)size);
    }
    uint64_t kfd_mgpu_alloc_shared(uint64_t size) {
        g_last_sh_io = (uint64_t)(uintptr_t)calloc(1, (size_t)size);
        return g_last_sh_io;
    }
    uint64_t kfd_mgpu_ib_alloc(uint32_t gpu, uint64_t size) {
        (void)gpu;
        return (uint64_t)(uintptr_t)calloc(1, (size_t)size);
    }
    void kfd_mgpu_ib_begin(uint32_t gpu, uint64_t ib_va, uint32_t max_bytes) {
        (void)max_bytes;
        g_rec_va[gpu] = ib_va;
        g_rec_dw[gpu] = 0u;
        g_rec_on[gpu] = 1;
    }
    uint32_t kfd_mgpu_ib_end(uint32_t gpu) {
        g_rec_on[gpu] = 0;
        return g_rec_dw[gpu];
    }
    static void tail_inspect(uint32_t gpu, uint64_t desc, uint64_t ka) {
        if (gpu == 0 && desc == g_dspark_kcode_base[0] + 0u * 4096u) {
            const DsparkFcKernarg *fka = (const DsparkFcKernarg *)(uintptr_t)ka;
            if (fka->K == 5u * 6144u && g_fc_n < 128u) {
                g_fc_m_list[g_fc_n] = fka->M;
                g_fc_x_list[g_fc_n] = fka->x_ptr - g_dspark_aux[0];
                g_fc_n++;
            }
        }
        if (gpu == 0 && desc == g_dspark_kcode_base[0] + 1u * 4096u) {
            const DsparkRopeRingKernarg *rka = (const DsparkRopeRingKernarg *)(uintptr_t)ka;
            if (rka->flags == 0u && g_rope_n < 128u) {
                const uint32_t *pp = (const uint32_t *)(uintptr_t)rka->pos_ptr;
                g_rope_pos0_list[g_rope_n++] = pp[0];
            }
        }
    }
    static void tail_emit(uint32_t gpu, uint64_t desc, uint64_t ka, uint32_t gx) {
        if (g_rec_on[gpu]) {
            uint8_t *p = (uint8_t *)(uintptr_t)(g_rec_va[gpu] + (uint64_t)g_rec_dw[gpu] * 4u);
            memset(p, 0, 64u);
            *(uint32_t *)(p + 0x0C) = gx;
            *(uint64_t *)(p + 0x20) = desc;
            *(uint64_t *)(p + 0x28) = ka;
            g_rec_dw[gpu] += 16u;
            return;
        }
        tail_inspect(gpu, desc, ka);
    }
    void kfd_mgpu_enqueue_ib(uint32_t gpu, uint64_t ib_va, uint32_t ib_dw) {
        uint32_t n = ib_dw / 16u;
        for (uint32_t i = 0u; i < n; ++i) {
            const uint8_t *p = (const uint8_t *)(uintptr_t)(ib_va + (uint64_t)i * 64u);
            tail_inspect(gpu, *(const uint64_t *)(p + 0x20), *(const uint64_t *)(p + 0x28));
        }
    }
    void kfd_mgpu_enqueue(uint32_t gpu, uint64_t desc, uint64_t ka, uint32_t gx, uint32_t bx, uint32_t lds) {
        (void)bx; (void)lds;
        tail_emit(gpu, desc, ka, gx);
    }
    void kfd_mgpu_enqueue_norel(uint32_t gpu, uint64_t desc, uint64_t ka, uint32_t gx, uint32_t bx, uint32_t lds) {
        (void)bx; (void)lds;
        tail_emit(gpu, desc, ka, gx);
    }
    void kfd_mgpu_enqueue_sys(uint32_t gpu, uint64_t desc, uint64_t ka, uint32_t gx, uint32_t bx, uint32_t lds) {
        (void)bx; (void)lds;
        tail_emit(gpu, desc, ka, gx);
    }
    int64_t kfd_mgpu_sync_all(void) { return 0; }

    extern int forward_dspark_draft_7(
        uint32_t, uint32_t, uint32_t, uint32_t, uint32_t, uint32_t, uint32_t,
        uint32_t[7], float[7], uint32_t[4]);

    int run_tail_test(uint32_t out_n[2], uint32_t out_sum[2], uint32_t out_m3[3], uint64_t out_x3[3], uint32_t out_p3[3]) {
        for (uint32_t g = 0; g < 4u; ++g) g_dspark_conf_b[g] = (uint64_t)(uintptr_t)&g_mock_conf_b_bf16[g];
        uint32_t dt[7], to[4]; float cf[7];

        /* Case A: 130 rows straddling 4096 wrap [4050..4180) -> chunks 46, 64, 20 */
        g_fc_n = 0; g_rope_n = 0;
        if (forward_dspark_draft_7(5u, 4050u, 130u, 4180u, 0u, 2u, 98304u, dt, cf, to) != 0)
            return -1;
        out_n[0] = g_fc_n;
        uint32_t s0 = 0;
        for (uint32_t i = 0; i < g_fc_n; ++i) s0 += g_fc_m_list[i];
        out_sum[0] = s0;
        for (uint32_t i = 0; i < 3u && i < g_fc_n; ++i) {
            out_m3[i] = g_fc_m_list[i];
            out_x3[i] = g_fc_x_list[i];
            out_p3[i] = g_rope_pos0_list[i * 5u];
        }

        /* Case B: full 4096-row prompt tail at 128K [126976..131072) -> 64 chunks of 64 */
        g_fc_n = 0; g_rope_n = 0;
        if (forward_dspark_draft_7(6u, 126976u, 4096u, 131072u, 1u, 0u, 98304u, dt, cf, to) != 0)
            return -2;
        out_n[1] = g_fc_n;
        uint32_t s1 = 0;
        for (uint32_t i = 0; i < g_fc_n; ++i) s1 += g_fc_m_list[i];
        out_sum[1] = s1;

        /* Case C: small 5-row wrap [4093..4098) -> MUST split into [3, 2], never use single-chunk ctx_ib */
        g_fc_n = 0; g_rope_n = 0;
        if (forward_dspark_draft_7(7u, 4093u, 5u, 4098u, 2u, 1u, 98304u, dt, cf, to) != 0)
            return -3;
        if (g_fc_n != 2u || g_fc_m_list[0] != 3u || g_fc_m_list[1] != 2u)
            return -4;
        if (g_fc_x_list[0] != 4093ull * 61440ull || g_fc_x_list[1] != 0ull)
            return -5;
        return 0;
    }
    """
    with tempfile.TemporaryDirectory() as td:
        hc = Path(td) / "tail_harness.c"
        so = Path(td) / "libdspark_tail_mock.so"
        hc.write_text(harness_c)
        subprocess.run(
            [
                "gcc", "-O2", "-shared", "-fPIC", "-Wall", "-Wextra", "-Werror",
                f"-I{HERE}", str(HERE / "dspark_host.c"), str(HERE / "dspark_draft.c"),
                str(hc), "-o", str(so),
            ],
            check=True,
        )
        lib = ctypes.CDLL(str(so))
        out_n = (ctypes.c_uint32 * 2)()
        out_sum = (ctypes.c_uint32 * 2)()
        out_m3 = (ctypes.c_uint32 * 3)()
        out_x3 = (ctypes.c_uint64 * 3)()
        out_p3 = (ctypes.c_uint32 * 3)()
        rc = lib.run_tail_test(out_n, out_sum, out_m3, out_x3, out_p3)
        assert rc == 0, f"run_tail_test failed with {rc}"
        assert out_n[0] == 3 and out_sum[0] == 130
        assert list(out_m3) == [46, 64, 20]
        assert list(out_x3) == [4050 * 61440, 0, 64 * 61440]
        assert list(out_p3) == [4050, 4096, 4160]
        assert out_n[1] == 64 and out_sum[1] == 4096


def test_verify8_split_and_block_crossing_rocjitsu():
    """Run compiled k_index_score_prefill, k_index_topk_prefill, k_gqa_heads, and
    k_gqa_merge_chunk in Mirage ROCjitsu across 32-split, 128-block, and 2048
    dense->sparse transitions in a single 8-row pass."""
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    build_dir = Path(os.environ.get("MINIMAX_VERIFY8_BUILD", str(HERE / "build")))
    req = [
        build_dir / f
        for f in (
            "k_index_score_prefill.bin",
            "k_index_topk_prefill.bin",
            "k_gqa_heads.bin",
            "k_gqa_merge_chunk.bin",
        )
    ]
    if not all(p.exists() for p in req):
        pytest.skip("Missing compiled 8-row chunk GQA / indexer binaries (build with CHUNK_GQA=1 DSPARK=1)")

    rows = 8
    n_q = 16
    n_kv = 1
    head_dim = 128
    row_stride_elems = 6144
    max_tokens = 2304  # covers up to pos 2179 (18 blocks)

    # Zero Q and K -> uniform attention weights over attended tokens.
    # Block 0 has V = 2.0, all other blocks have V = 1.0.
    # Index Q has d0 = 1.0, Index K has d0 = block_id -> block score == float(block_id),
    # so sparse attention (complete >= 16) selects the top 15 blocks (dropping block 0 -> out == 1.0)
    # whereas dense attention (complete < 16) includes block 0 (-> out == 1.0 + 128/(pos + 1)).
    q_arr = np.zeros((rows, row_stride_elems), dtype=np.uint16)
    iq_arr = np.zeros((rows, row_stride_elems), dtype=np.uint16)
    iq_arr[:, 0] = _f32_to_bf16(np.ones(rows, dtype=np.float32))

    k_arr = np.zeros((max_tokens, head_dim), dtype=np.uint16)
    v_f32 = np.ones((max_tokens, head_dim), dtype=np.float32)
    v_f32[:128, :] = 2.0
    v_arr = _f32_to_bf16(v_f32)

    ik_f32 = np.zeros((max_tokens, head_dim), dtype=np.float32)
    ik_f32[:, 0] = (np.arange(max_tokens) // 128).astype(np.float32)
    ik_arr = _f32_to_bf16(ik_f32)

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k_score = kfd.load_kernel(build_dir / "k_index_score_prefill.bin")
        k_topk = kfd.load_kernel(build_dir / "k_index_topk_prefill.bin")
        k_gqa = kfd.load_kernel(build_dir / "k_gqa_heads.bin")
        k_merge = kfd.load_kernel(build_dir / "k_gqa_merge_chunk.bin")

        b_out = kfd.alloc(rows * row_stride_elems * 2)
        b_q = kfd.alloc(q_arr.nbytes); b_q.write_array(q_arr)
        b_k = kfd.alloc(k_arr.nbytes); b_k.write_array(k_arr)
        b_v = kfd.alloc(v_arr.nbytes); b_v.write_array(v_arr)
        b_iq = kfd.alloc(iq_arr.nbytes); b_iq.write_array(iq_arr)
        b_ik = kfd.alloc(ik_arr.nbytes); b_ik.write_array(ik_arr)
        b_partials = kfd.alloc(rows * 64 * n_q * 528)
        b_blocks = kfd.alloc(rows * 64)
        b_scores = kfd.alloc(rows * 8192 * 4)
        b_meta = kfd.alloc(rows * 16)
        b_err = kfd.alloc(64)

        def splits_for(p: int) -> int:
            return (p // 32 + 1) if p < 2048 else (61 + (p % 128) // 32)

        for start_pos in (28, 2044, 2076, 2172):
            last_pos = start_pos + rows - 1
            grid_splits = max(splits_for(start_pos), splits_for(last_pos))
            max_blocks = last_pos // 128
            score_groups = max_blocks if max_blocks >= 16 else 1

            meta = np.zeros((rows, 4), dtype=np.uint32)
            for r in range(rows):
                p = start_pos + r
                meta[r] = (p, 0, p // 128, splits_for(p))
            b_meta.write_array(meta)
            b_err.write_array(np.zeros(16, dtype=np.uint32))
            b_out.write_array(np.full(rows * row_stride_elems, 0xBF80, dtype=np.uint16))
            b_blocks.write_array(np.full(rows * 16, 0xFFFFFFFF, dtype=np.uint32))
            b_scores.write_array(np.full(rows * 8192, -1.0, dtype=np.float32))

            ka_idx = struct.pack(
                "<QQQQIIIIQQQQQQ",
                b_out.va, b_q.va, b_k.va, b_v.va,
                start_pos, n_q, n_kv, grid_splits,
                b_partials.va, b_blocks.va, b_iq.va, b_ik.va, b_scores.va, b_err.va,
            )
            ka_gqa = struct.pack(
                "<QQQQQQQQQIIIIII",
                b_out.va, b_q.va, b_k.va, b_v.va,
                b_partials.va, b_blocks.va, b_meta.va, 0,
                b_err.va, rows, n_q, n_kv, grid_splits, row_stride_elems * 2, 0,
            )

            kfd.dispatch(k_score, ka_idx, grid_x=score_groups * 256, block_x=256, lds_bytes=512)
            kfd.dispatch(k_topk, ka_idx, grid_x=rows * 32, block_x=32, lds_bytes=0)
            kfd.dispatch(k_gqa, ka_gqa, grid_x=rows * grid_splits * 32, block_x=32, lds_bytes=8192)
            kfd.dispatch(k_merge, ka_gqa, grid_x=rows * n_q * 32, block_x=32, lds_bytes=0)

            err_val = int(b_err.read_array(np.uint32, 1)[0])
            assert err_val == 0, f"start_pos={start_pos}: GQA reported invalid block error!"

            got_scores = b_scores.read_array(np.float32, rows * 8192).reshape(rows, 8192)
            got_blocks = b_blocks.read_array(np.uint32, rows * 16).reshape(rows, 16)
            got_out = _bf16_to_f32(
                b_out.read_array(np.uint16, rows * row_stride_elems).reshape(rows, row_stride_elems)
            )
            for r in range(rows):
                p = start_pos + r
                comp = p // 128
                if comp >= 16:
                    exp_sc = np.arange(comp, dtype=np.float32)
                    assert np.array_equal(got_scores[r, :comp], exp_sc), (
                        f"start_pos={start_pos} row={r} scores mismatch"
                    )
                    exp_blks = [comp - 1 - i for i in range(15)] + [comp]
                    assert got_blocks[r].tolist() == exp_blks, (
                        f"start_pos={start_pos} row={r} blocks {got_blocks[r].tolist()} != {exp_blks}"
                    )
                    expected = 1.0
                else:
                    expected = 1.0 + min(128, p + 1) / float(p + 1)
                row_vals = got_out[r, : n_q * head_dim]
                max_err = float(np.max(np.abs(row_vals - expected)))
                assert max_err < expected * 0.005, (
                    f"start_pos={start_pos} row={r} (p={p}, comp={comp}): max_err={max_err} vs exp={expected}"
                )


def test_dspark_attn_4096_split_kv_rocjitsu():
    """Verify split-KV k_dspark_attn_4096 + k_dspark_attn_merge in Mirage ROCjitsu across
    n_splits={1, 16, 32} and ctx_len={0, 1, 128, 4097, 8191, 131072} against NumPy FP32."""
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    build_dir = Path(os.environ.get("MINIMAX_DSPARK_BUILD", str(HERE / "build")))
    p_attn = build_dir / "k_dspark_attn_4096.bin"
    p_merge = build_dir / "k_dspark_attn_merge.bin"
    if not p_attn.exists() or not p_merge.exists():
        pytest.skip("Missing compiled k_dspark_attn_4096.bin or k_dspark_attn_merge.bin")

    rng = np.random.default_rng(20261216)
    M, n_q, n_kv, D, W, ring_mask = 7, 16, 1, 128, 4096, 4095
    scale = 1.0 / math.sqrt(D)

    q_f32 = rng.standard_normal((M, n_q, D)).astype(np.float32) * 0.5
    kr_f32 = rng.standard_normal((W, n_kv, D)).astype(np.float32) * 0.5
    vr_f32 = rng.standard_normal((W, n_kv, D)).astype(np.float32) * 0.5
    kq_f32 = rng.standard_normal((M, n_kv, D)).astype(np.float32) * 0.5
    vq_f32 = rng.standard_normal((M, n_kv, D)).astype(np.float32) * 0.5

    q_bf = _f32_to_bf16(q_f32)
    kr_bf = _f32_to_bf16(kr_f32)
    vr_bf = _f32_to_bf16(vr_f32)
    kq_bf = _f32_to_bf16(kq_f32)
    vq_bf = _f32_to_bf16(vq_f32)

    q_r = _bf16_to_f32(q_bf)
    kr_r = _bf16_to_f32(kr_bf)[:, 0, :]
    vr_r = _bf16_to_f32(vr_bf)[:, 0, :]
    kq_r = _bf16_to_f32(kq_bf)[:, 0, :]
    vq_r = _bf16_to_f32(vq_bf)[:, 0, :]

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k_attn = kfd.load_kernel(p_attn)
        k_merge = kfd.load_kernel(p_merge)

        b_out = kfd.alloc(M * n_q * D * 2)
        b_q = kfd.alloc(q_bf.nbytes); b_q.write_array(q_bf)
        b_kr = kfd.alloc(kr_bf.nbytes); b_kr.write_array(kr_bf)
        b_vr = kfd.alloc(vr_bf.nbytes); b_vr.write_array(vr_bf)
        b_kq = kfd.alloc(kq_bf.nbytes); b_kq.write_array(kq_bf)
        b_vq = kfd.alloc(vq_bf.nbytes); b_vq.write_array(vq_bf)
        b_part = kfd.alloc(M * n_q * 32 * 528)

        # Test edge cases (0, 1, 128) and long-context ring wrap (4097, 8191, 131072)
        cases = [
            (0, 32),
            (1, 32),
            (128, 16),
            (128, 32),
            (4097, 32),
            (8191, 16),
            (131072, 32),
            (128, 1),  # single-pass backwards-compatibility check
        ]
        for ctx_len, n_splits in cases:
            q_start = ctx_len
            b_out.write_array(np.zeros(M * n_q * D, dtype=np.uint16))
            ka = struct.pack(
                "<QQQQQQIIIIIIIIQQ",
                b_out.va, b_q.va, b_kr.va, b_vr.va, b_kq.va, b_vq.va,
                M, n_q, n_kv, ctx_len, q_start, W, ring_mask, n_splits,
                b_part.va if n_splits > 1 else 0, 0,
            )
            kfd.dispatch(k_attn, ka, grid_x=M * n_q * n_splits * 32, block_x=32, lds_bytes=0)
            if n_splits > 1:
                kfd.dispatch(k_merge, ka, grid_x=M * n_q * 32, block_x=32, lds_bytes=0)
            got = _bf16_to_f32(b_out.read_array(np.uint16, M * n_q * D).reshape(M, n_q, D))

            # Reference FP32 non-causal 4096-window attention
            ref = np.zeros((M, n_q, D), dtype=np.float32)
            for r in range(M):
                q_pos = q_start + r
                c_lo = max(0, q_pos - W + 1)
                if c_lo < ctx_len:
                    slots = np.arange(c_lo, ctx_len, dtype=np.int64) & ring_mask
                    k_all = np.concatenate([kr_r[slots], kq_r], axis=0)
                    v_all = np.concatenate([vr_r[slots], vq_r], axis=0)
                else:
                    k_all = kq_r
                    v_all = vq_r
                scores = (q_r[r] @ k_all.T) * scale  # [n_q, T]
                scores -= np.max(scores, axis=-1, keepdims=True)
                probs = np.exp(scores)
                probs /= np.sum(probs, axis=-1, keepdims=True)
                ref[r] = probs @ v_all

            max_err = float(np.max(np.abs(got - ref)))
            assert max_err < 1e-2, f"ctx_len={ctx_len} n_splits={n_splits}: max_err={max_err}"
            # Cosine similarity across all M*n_q*D elements > 0.99995
            cos = float(np.dot(got.ravel(), ref.ravel()) / (np.linalg.norm(got) * np.linalg.norm(ref)))
            assert cos > 0.99995, f"ctx_len={ctx_len} n_splits={n_splits}: cos={cos}"


def _fp8_e4m3_to_f32(u8: np.ndarray) -> np.ndarray:
    u = u8.astype(np.uint32)
    sign = np.where((u & 0x80) != 0, -1.0, 1.0).astype(np.float32)
    exp = (u >> 3) & 0xF
    mant = u & 0x7
    normal = (1.0 + mant.astype(np.float32) / 8.0) * np.ldexp(np.float32(1.0), exp.astype(np.int32) - 7)
    sub = (mant.astype(np.float32) / 8.0) * np.float32(2.0 ** -6)
    return (sign * np.where(exp == 0, sub, normal)).astype(np.float32)


def _make_mxfp8_weights(rng: np.random.Generator, N: int, K: int):
    # Valid non-NaN E4M3 codes: exponents 1..11, mantissas 0..7, random sign
    sign = rng.integers(0, 2, size=(N, K), dtype=np.uint8) << 7
    exp = rng.integers(4, 10, size=(N, K), dtype=np.uint8) << 3
    mant = rng.integers(0, 8, size=(N, K), dtype=np.uint8)
    w_u8 = (sign | exp | mant).astype(np.uint8)
    s_u8 = rng.integers(123, 128, size=(N, K // 32), dtype=np.uint8)
    w_f32 = _fp8_e4m3_to_f32(w_u8) * np.repeat(
        np.ldexp(np.float32(1.0), s_u8.astype(np.int32) - 127), 32, axis=1
    )
    return w_u8, s_u8, w_f32


def test_dspark_mxfp8_split_generalized_rocjitsu():
    """Verify generalized k_gemm_mxfp8_split.asm across all DSpark shapes
    (grouped QKV with heterogeneous packed strides, O K=2048, Down K=3072,
    steady ctx_kv M=1..8, SwiGLU-OAI M=7, batch64 ctx_kv M=17/37/64, small K=768)
    with sentinel guard rows to prove zero out-of-bounds writes, plus target fixed-stride ABI."""
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    build_dir = Path(os.environ.get("MINIMAX_DSPARK_BUILD", str(HERE / "build")))
    p_lin = build_dir / "k_gemm_mxfp8_dspark_linear.bin"
    p_gate = build_dir / "k_gemm_mxfp8_dspark_gate.bin"
    p_batch = build_dir / "k_gemm_mxfp8_dspark_batch.bin"
    p_tgt = build_dir / "k_gemm_mxfp8_linear_prefill.bin"
    assert p_lin.exists(), f"Missing {p_lin}"
    assert p_gate.exists(), f"Missing {p_gate}"
    assert p_batch.exists(), f"Missing {p_batch}"
    assert p_tgt.exists(), f"Missing {p_tgt}"

    rng = np.random.default_rng(2026121602)
    sentinel = np.uint16(0xBEEF)

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k_lin = kfd.load_kernel(p_lin)
        k_gate = kfd.load_kernel(p_gate)
        k_batch = kfd.load_kernel(p_batch)
        k_tgt = kfd.load_kernel(p_tgt)

        # 1. Grouped 3-proj QKV (M=7, K=1024, heterogeneous packed y_strides: N=64, 32, 32)
        M, K = 7, 1024
        x_f32 = rng.standard_normal((M, K)).astype(np.float32) * 0.25
        x_bf = _f32_to_bf16(x_f32)
        x_r = _bf16_to_f32(x_bf)
        b_x = kfd.alloc(x_bf.nbytes)
        b_x.write_array(x_bf)

        proj_ns = [64, 32, 32]
        projs = []
        for N in proj_ns:
            w_u8, s_u8, w_f32 = _make_mxfp8_weights(rng, N, K)
            b_w = kfd.alloc(w_u8.nbytes); b_w.write_array(w_u8)
            b_s = kfd.alloc(s_u8.nbytes); b_s.write_array(s_u8)
            # Allocate M+2 rows filled with sentinel to catch any OOB row write
            b_y = kfd.alloc((M + 2) * N * 2)
            b_y.write_array(np.full((M + 2, N), sentinel, dtype=np.uint16))
            projs.append((N, b_y, b_w, b_s, w_f32))

        ka = struct.pack(
            "<QQQQIIII",
            projs[0][1].va, projs[0][2].va, projs[0][3].va, b_x.va,
            projs[0][0], K, M, 0,
        )
        for N, b_y, b_w, b_s, _ in projs[1:]:
            ka += struct.pack("<QQQII", b_y.va, b_w.va, b_s.va, N, 0)
        kfd.dispatch(k_lin, ka, grid_x=(sum(proj_ns) // 16) * 256, block_x=256, lds_bytes=8192)
        for N, b_y, _, _, w_f32 in projs:
            raw = b_y.read_array(np.uint16, (M + 2) * N).reshape(M + 2, N)
            assert np.all(raw[M:] == sentinel), f"OOB write in grouped QKV N={N}"
            got = _bf16_to_f32(raw[:M])
            ref = x_r @ w_f32.T
            cos = float(np.dot(got.ravel(), ref.ravel()) / (np.linalg.norm(got) * np.linalg.norm(ref)))
            assert cos > 0.9999, f"grouped QKV N={N}: cos={cos}"

        # 2. Single-proj O (K=2048), Down (K=3072), and small-K (K=768) with M=7
        for K_case in (2048, 3072, 768):
            N_case = 64
            x_bf_k = _f32_to_bf16(rng.standard_normal((M, K_case)).astype(np.float32) * 0.2)
            x_r_k = _bf16_to_f32(x_bf_k)
            w_u8, s_u8, w_f32 = _make_mxfp8_weights(rng, N_case, K_case)
            bx = kfd.alloc(x_bf_k.nbytes); bx.write_array(x_bf_k)
            bw = kfd.alloc(w_u8.nbytes); bw.write_array(w_u8)
            bs = kfd.alloc(s_u8.nbytes); bs.write_array(s_u8)
            by = kfd.alloc((M + 2) * N_case * 2)
            by.write_array(np.full((M + 2, N_case), sentinel, dtype=np.uint16))
            ka = struct.pack("<QQQQIIII", by.va, bw.va, bs.va, bx.va, N_case, K_case, M, 0)
            kfd.dispatch(k_lin, ka, grid_x=(N_case // 16) * 256, block_x=256, lds_bytes=8192)
            raw = by.read_array(np.uint16, (M + 2) * N_case).reshape(M + 2, N_case)
            assert np.all(raw[M:] == sentinel), f"OOB write in single linear K={K_case}"
            got = _bf16_to_f32(raw[:M])
            ref = x_r_k @ w_f32.T
            cos = float(np.dot(got.ravel(), ref.ravel()) / (np.linalg.norm(got) * np.linalg.norm(ref)))
            assert cos > 0.9999, f"single linear K={K_case}: cos={cos}"

        # 3. Steady ctx_kv grouped 2-proj across runtime-patched M in {1, 3, 5, 8}
        K_ctx, N_kv = 1024, 32
        wk, sk, wk_f = _make_mxfp8_weights(rng, N_kv, K_ctx)
        wv, sv, wv_f = _make_mxfp8_weights(rng, N_kv, K_ctx)
        bwk = kfd.alloc(wk.nbytes); bwk.write_array(wk)
        bsk = kfd.alloc(sk.nbytes); bsk.write_array(sk)
        bwv = kfd.alloc(wv.nbytes); bwv.write_array(wv)
        bsv = kfd.alloc(sv.nbytes); bsv.write_array(sv)
        for m_ctx in (1, 3, 5, 8):
            x_bf_c = _f32_to_bf16(rng.standard_normal((m_ctx, K_ctx)).astype(np.float32) * 0.25)
            x_r_c = _bf16_to_f32(x_bf_c)
            bx = kfd.alloc(x_bf_c.nbytes); bx.write_array(x_bf_c)
            byk = kfd.alloc((m_ctx + 2) * N_kv * 2)
            byv = kfd.alloc((m_ctx + 2) * N_kv * 2)
            byk.write_array(np.full((m_ctx + 2, N_kv), sentinel, dtype=np.uint16))
            byv.write_array(np.full((m_ctx + 2, N_kv), sentinel, dtype=np.uint16))
            ka = struct.pack("<QQQQIIII", byk.va, bwk.va, bsk.va, bx.va, N_kv, K_ctx, m_ctx, 0)
            ka += struct.pack("<QQQII", byv.va, bwv.va, bsv.va, N_kv, 0)
            kfd.dispatch(k_lin, ka, grid_x=((2 * N_kv) // 16) * 256, block_x=256, lds_bytes=8192)
            for tag, by, wf in (("K", byk, wk_f), ("V", byv, wv_f)):
                raw = by.read_array(np.uint16, (m_ctx + 2) * N_kv).reshape(m_ctx + 2, N_kv)
                assert np.all(raw[m_ctx:] == sentinel), f"OOB write in steady ctx_kv {tag} M={m_ctx}"
                got = _bf16_to_f32(raw[:m_ctx])
                ref = x_r_c @ wf.T
                cos = float(np.dot(got.ravel(), ref.ravel()) / (np.linalg.norm(got) * np.linalg.norm(ref)))
                assert cos > 0.9999, f"steady ctx_kv {tag} M={m_ctx}: cos={cos}"

        # 4. Fused SwiGLU-OAI (M=7, K=1024, N=64, packed strides)
        N_sw = 64
        wg, sg, wg_f = _make_mxfp8_weights(rng, N_sw, K)
        wu, su, wu_f = _make_mxfp8_weights(rng, N_sw, K)
        bwg = kfd.alloc(wg.nbytes); bwg.write_array(wg)
        bsg = kfd.alloc(sg.nbytes); bsg.write_array(sg)
        bwu = kfd.alloc(wu.nbytes); bwu.write_array(wu)
        bsu = kfd.alloc(su.nbytes); bsu.write_array(su)
        by_sw = kfd.alloc((M + 2) * N_sw * 2)
        by_sw.write_array(np.full((M + 2, N_sw), sentinel, dtype=np.uint16))
        ka_sw = struct.pack(
            "<QQQQQQIIII",
            by_sw.va, bwg.va, bsg.va, bwu.va, bsu.va, b_x.va,
            N_sw, K, M, 0,
        )
        kfd.dispatch(k_gate, ka_sw, grid_x=(N_sw // 16) * 256, block_x=256, lds_bytes=16384)
        raw_sw = by_sw.read_array(np.uint16, (M + 2) * N_sw).reshape(M + 2, N_sw)
        assert np.all(raw_sw[M:] == sentinel), "OOB write in DSpark SwiGLU"
        got_sw = _bf16_to_f32(raw_sw[:M])
        g_ref = np.minimum(x_r @ wg_f.T, 7.0)
        u_ref = np.clip(x_r @ wu_f.T, -7.0, 7.0) + 1.0
        ref_sw = (g_ref / (1.0 + np.exp(-1.702 * g_ref))) * u_ref
        cos_sw = float(np.dot(got_sw.ravel(), ref_sw.ravel()) / (np.linalg.norm(got_sw) * np.linalg.norm(ref_sw)))
        assert cos_sw > 0.9999, f"DSpark SwiGLU: cos={cos_sw}"

        # 5. Batch64 (MM_TILE_BITS=6) grouped 2-proj ctx_kv across M in {17, 37, 64}
        for m_b in (17, 37, 64):
            x_bf_b = _f32_to_bf16(rng.standard_normal((m_b, K_ctx)).astype(np.float32) * 0.25)
            x_r_b = _bf16_to_f32(x_bf_b)
            bx = kfd.alloc(x_bf_b.nbytes); bx.write_array(x_bf_b)
            byk = kfd.alloc((m_b + 2) * N_kv * 2)
            byv = kfd.alloc((m_b + 2) * N_kv * 2)
            byk.write_array(np.full((m_b + 2, N_kv), sentinel, dtype=np.uint16))
            byv.write_array(np.full((m_b + 2, N_kv), sentinel, dtype=np.uint16))
            ka = struct.pack("<QQQQIIII", byk.va, bwk.va, bsk.va, bx.va, N_kv, K_ctx, m_b, 0)
            ka += struct.pack("<QQQII", byv.va, bwv.va, bsv.va, N_kv, 0)
            # 64/16 = 4 m-tiles per 16-col n-tile
            kfd.dispatch(k_batch, ka, grid_x=((2 * N_kv) // 16) * 4 * 256, block_x=256, lds_bytes=8192)
            for tag, by, wf in (("K", byk, wk_f), ("V", byv, wv_f)):
                raw = by.read_array(np.uint16, (m_b + 2) * N_kv).reshape(m_b + 2, N_kv)
                assert np.all(raw[m_b:] == sentinel), f"OOB write in batch64 ctx_kv {tag} M={m_b}"
                got = _bf16_to_f32(raw[:m_b])
                ref = x_r_b @ wf.T
                cos = float(np.dot(got.ravel(), ref.ravel()) / (np.linalg.norm(got) * np.linalg.norm(ref)))
                assert cos > 0.9999, f"batch64 ctx_kv {tag} M={m_b}: cos={cos}"

        # 6. Target fixed-stride (MM_ROW_BYTES=12288) ABI compatibility check
        M_t, K_t, N_t, stride_elems = 8, 1024, 32, 6144
        x_t = np.zeros((M_t, stride_elems), dtype=np.uint16)
        x_t_f = rng.standard_normal((M_t, K_t)).astype(np.float32) * 0.25
        x_t[:, :K_t] = _f32_to_bf16(x_t_f)
        x_t_r = _bf16_to_f32(x_t[:, :K_t])
        wt, st, wt_f = _make_mxfp8_weights(rng, N_t, K_t)
        bx_t = kfd.alloc(x_t.nbytes); bx_t.write_array(x_t)
        bw_t = kfd.alloc(wt.nbytes); bw_t.write_array(wt)
        bs_t = kfd.alloc(st.nbytes); bs_t.write_array(st)
        by_t = kfd.alloc(M_t * stride_elems * 2)
        by_t.write_array(np.zeros((M_t, stride_elems), dtype=np.uint16))
        ka_t = struct.pack("<QQQQIIII", by_t.va, bw_t.va, bs_t.va, bx_t.va, N_t, K_t, 0, 0)
        kfd.dispatch(k_tgt, ka_t, grid_x=(N_t // 16) * 256, block_x=256, lds_bytes=8192)
        got_t = _bf16_to_f32(by_t.read_array(np.uint16, M_t * stride_elems).reshape(M_t, stride_elems)[:, :N_t])
        ref_t = x_t_r @ wt_f.T
        cos_t = float(np.dot(got_t.ravel(), ref_t.ravel()) / (np.linalg.norm(got_t) * np.linalg.norm(ref_t)))
        assert cos_t > 0.9999, f"target fixed-stride prefill: cos={cos_t}"


def test_dspark_synthetic_acceptance_mode(dspark_lib):
    """Verify opt-in synthetic acceptance mode (K=7, mean 4.04) matches the public
    minimum-variance schedule + Philox4x32-10 (seed, pos) RNG, preserves exact
    KV rollback / ring invariants, and stays OFF by default."""
    lib = dspark_lib
    lib.dspark_state_init.argtypes = [
        ctypes.POINTER(DsparkState), ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32
    ]
    lib.dspark_state_set_synthetic.argtypes = [
        ctypes.POINTER(DsparkState), ctypes.c_float, ctypes.c_uint64
    ]
    lib.dspark_state_set_synthetic.restype = ctypes.c_int
    lib.dspark_parse_al_str.argtypes = [ctypes.c_char_p]
    lib.dspark_parse_al_str.restype = ctypes.c_float
    lib.dspark_parse_u64_str.argtypes = [ctypes.c_char_p, ctypes.POINTER(ctypes.c_uint64)]
    lib.dspark_parse_u64_str.restype = ctypes.c_int
    lib.dspark_philox_rand32.argtypes = [ctypes.c_uint64, ctypes.c_uint32]
    lib.dspark_philox_rand32.restype = ctypes.c_float
    lib.dspark_verify_accept_and_rollback.argtypes = [
        ctypes.POINTER(DsparkState),
        ctypes.POINTER(ctypes.c_uint32),
        ctypes.POINTER(ctypes.c_uint32),
        ctypes.c_uint32,
        ctypes.POINTER(ctypes.c_uint32),
        ctypes.POINTER(DsparkVerifyResult),
    ]

    # 1. Decimal AL parser validation
    assert abs(lib.dspark_parse_al_str(b"4.04") - 4.04) < 1e-5
    assert abs(lib.dspark_parse_al_str(b"1.0") - 1.0) < 1e-5
    assert abs(lib.dspark_parse_al_str(b"8") - 8.0) < 1e-5
    assert abs(lib.dspark_parse_al_str(b"3.5") - 3.5) < 1e-5
    for bad in (b"", b"0.5", b"8.01", b"-4.0", b"4.0.4", b"abc", b".5"):
        assert lib.dspark_parse_al_str(bad) < 0.0, f"expected reject for {bad!r}"

    u64_out = ctypes.c_uint64(0)
    assert lib.dspark_parse_u64_str(b"123456789", ctypes.byref(u64_out)) == 0
    assert u64_out.value == 123456789
    assert lib.dspark_parse_u64_str(b"bad", ctypes.byref(u64_out)) != 0

    # 2. Default state has synthetic mode OFF -> exact greedy verification
    st = DsparkState()
    lib.dspark_state_init(ctypes.byref(st), 1048576, 200020, 98304)
    assert st.synthetic_enabled == 0
    draft = (ctypes.c_uint32 * 7)(10, 20, 30, 40, 50, 60, 70)
    target = (ctypes.c_uint32 * 8)(10, 999, 30, 40, 50, 60, 70, 80)
    seq_valid = ctypes.c_uint32(100)
    res = DsparkVerifyResult()
    lib.dspark_verify_accept_and_rollback(
        ctypes.byref(st), draft, target, 100, ctypes.byref(seq_valid), ctypes.byref(res)
    )
    assert res.accepted == 1 and res.emitted_count == 2
    assert list(res.emitted_tokens[:2]) == [10, 999]

    # 3. Range validation & exact vLLM minimum-variance rate schedule for K=7, al=4.04
    assert lib.dspark_state_set_synthetic(ctypes.byref(st), 0.99, 42) != 0
    assert lib.dspark_state_set_synthetic(ctypes.byref(st), 8.01, 42) != 0
    assert lib.dspark_state_set_synthetic(ctypes.byref(st), 4.04, 42) == 0
    assert st.synthetic_enabled == 1
    expected_rates = [1.0, 1.0, 1.0, 0.04, 0.0, 0.0, 0.0]
    for i, exp_r in enumerate(expected_rates):
        assert abs(st.synthetic_rates[i] - exp_r) < 1e-6

    # 4. Statistical mean over 10,000 steps + determinism + token/rollback invariants
    target_all_mismatch = (ctypes.c_uint32 * 8)(101, 102, 103, 104, 105, 106, 107, 108)
    counts = []
    lib.dspark_state_init(ctypes.byref(st), 1048576, 200020, 98304)
    assert lib.dspark_state_set_synthetic(ctypes.byref(st), 4.04, 42) == 0
    pos = 123  # crosses 128-token block boundary on first step!
    for step in range(10000):
        seq_v = ctypes.c_uint32(pos)
        lib.dspark_verify_accept_and_rollback(
            ctypes.byref(st), draft, target_all_mismatch, pos, ctypes.byref(seq_v), ctypes.byref(res)
        )
        assert res.accepted in (3, 4), f"step={step}: non-min-variance tau={res.accepted}"
        assert res.emitted_count == res.accepted + 1
        assert seq_v.value == pos + res.emitted_count
        assert res.rollback_tokens == 7 - res.accepted
        # Real-draft-token prefix + target bonus token at tau
        for j in range(res.accepted):
            assert res.emitted_tokens[j] == draft[j]
        assert res.emitted_tokens[res.accepted] == target_all_mismatch[res.accepted]
        assert res.next_ctx_start == pos and res.next_ctx_count == res.emitted_count
        if step == 0:
            # pos=123: verify_last=130 (blk 1), accepted_last=126 or 127 (blk 0) -> block rollback!
            assert res.rolled_back_block == 1 and res.rolled_back_block_id == 1
        counts.append(res.emitted_count)
        pos += res.emitted_count
    mean_al = sum(counts) / len(counts)
    assert abs(mean_al - 4.04) < 0.02, f"mean_al={mean_al} outside 4.04 +/- 0.02"

    # Reproducibility check: same seed + same pos -> identical sequence
    st2 = DsparkState()
    lib.dspark_state_init(ctypes.byref(st2), 1048576, 200020, 98304)
    assert lib.dspark_state_set_synthetic(ctypes.byref(st2), 4.04, 42) == 0
    pos2 = 123
    for step in range(100):
        seq_v = ctypes.c_uint32(pos2)
        lib.dspark_verify_accept_and_rollback(
            ctypes.byref(st2), draft, target_all_mismatch, pos2, ctypes.byref(seq_v), ctypes.byref(res)
        )
        assert res.emitted_count == counts[step]
        pos2 += res.emitted_count

    # 5. Boundary AL=1.0 (always 1 token, tau=0) and AL=8.0 (always 8 tokens, tau=7)
    for al_val, exp_tau in ((1.0, 0), (8.0, 7)):
        assert lib.dspark_state_set_synthetic(ctypes.byref(st), al_val, 7) == 0
        for p in range(20):
            seq_v = ctypes.c_uint32(p * 10)
            lib.dspark_verify_accept_and_rollback(
                ctypes.byref(st), draft, target_all_mismatch, p * 10, ctypes.byref(seq_v), ctypes.byref(res)
            )
            assert res.accepted == exp_tau
            assert res.emitted_count == exp_tau + 1
            assert res.rollback_tokens == 7 - exp_tau

    # Disabling via 0.0 restores real greedy verification
    assert lib.dspark_state_set_synthetic(ctypes.byref(st), 0.0, 0) == 0
    assert st.synthetic_enabled == 0
    seq_v = ctypes.c_uint32(200)
    lib.dspark_verify_accept_and_rollback(
        ctypes.byref(st), draft, target, 200, ctypes.byref(seq_v), ctypes.byref(res)
    )
    assert res.accepted == 1 and list(res.emitted_tokens[:2]) == [10, 999]


def _ref_topk15(scores_row: np.ndarray, sb: int) -> list[int]:
    # Exact descending score, ascending blk_id tie-break + mandatory causal block sb
    order = sorted(range(sb), key=lambda b: (-float(scores_row[b]), b))
    return order[:15] + [sb]


def test_index_score_and_topk_fast_exact_rocjitsu():
    """Verify zero-serial-barrier 8-wave WMMA k_index_score (M=1, M=8, M=64) and
    zero-barrier 1-wave/row streaming k_index_topk (M=1, M=8, M=64, B up to 2500
    with multi-slice merge and deliberate ties) produce exact same selected blocks."""
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    build_dir = Path(os.environ.get("MINIMAX_DSPARK_BUILD", str(HERE / "build")))
    p_sc1 = build_dir / "k_index_score.bin"
    p_sc8 = build_dir / "k_index_score_prefill.bin"
    p_sc64 = build_dir / "k_index_score_wmma.bin"
    p_tk1 = build_dir / "k_index_topk.bin"
    p_tk8 = build_dir / "k_index_topk_prefill.bin"
    p_tk64 = build_dir / "k_index_topk_chunk.bin"
    for p in (p_sc1, p_sc8, p_sc64, p_tk1, p_tk8, p_tk64):
        assert p.exists(), f"Missing {p}"

    # Verify new zero-LDS topk and low-LDS score kernel descriptors (bytes 0..63)
    # group_segment_fixed_size sits at offset +0 in AMDGPU HSA kernel descriptor
    tk8_lds = struct.unpack_from("<I", p_tk8.read_bytes(), 0)[0]
    tk64_lds = struct.unpack_from("<I", p_tk64.read_bytes(), 0)[0]
    sc64_lds = struct.unpack_from("<I", p_sc64.read_bytes(), 0)[0]
    assert tk8_lds == 0, f"Expected 0 LDS for 1-wave/row k_index_topk_prefill, got {tk8_lds}"
    assert tk64_lds == 0, f"Expected 0 LDS for 1-wave/row k_index_topk_chunk, got {tk64_lds}"
    assert sc64_lds == 1024, f"Expected 1024 B LDS for 8-wave zero-serial k_index_score_wmma, got {sc64_lds}"

    rng = np.random.default_rng(2026121603)
    row_stride_elems = 6144   # MM_ROW_BYTES / 2
    score_stride_elems = 8192 # MM_SCORE_BYTES / 4

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k_sc1 = kfd.load_kernel(p_sc1)
        k_sc8 = kfd.load_kernel(p_sc8)
        k_sc64 = kfd.load_kernel(p_sc64)
        k_tk1 = kfd.load_kernel(p_tk1)
        k_tk8 = kfd.load_kernel(p_tk8)
        k_tk64 = kfd.load_kernel(p_tk64)

        # 1. End-to-end M=8 (block-crossing at 2044 and 2172) + M=1 exact score -> topk
        n_blks = 20
        ik_f32 = rng.standard_normal((n_blks, 128, 128)).astype(np.float32) * 0.25
        ik_bf = _f32_to_bf16(ik_f32)
        ik_r = _bf16_to_f32(ik_bf)
        iq8_buf = np.zeros((8, row_stride_elems), dtype=np.uint16)
        iq8_bf = _f32_to_bf16(rng.standard_normal((8, 128)).astype(np.float32) * 0.25)
        iq8_buf[:, :128] = iq8_bf
        iq8_r = _bf16_to_f32(iq8_bf)

        b_iq = kfd.alloc(iq8_buf.nbytes); b_iq.write_array(iq8_buf)
        b_ik = kfd.alloc(ik_bf.nbytes); b_ik.write_array(ik_bf)
        b_sc = kfd.alloc(8 * score_stride_elems * 4)
        b_blk = kfd.alloc(8 * 16 * 4)

        # Reference FP32 block scores [8, n_blks]
        ref_sc8 = np.zeros((8, n_blks), dtype=np.float32)
        for b in range(n_blks):
            dots = iq8_r @ ik_r[b].T  # [8, 128]
            ref_sc8[:, b] = np.max(dots, axis=1)

        for start_pos in (2044, 2172, 2432):
            last_sb = (start_pos + 7) >> 7
            b_sc.write_array(np.full((8, score_stride_elems), -999.0, dtype=np.float32))
            b_blk.write_array(np.full((8, 16), 0xDEAD, dtype=np.uint32))
            # 88-byte GQA kernarg: +32=pos, +56=blocks, +64=iq, +72=ik, +80=scores
            ka = bytearray(88)
            struct.pack_into("<I", ka, 32, start_pos)
            struct.pack_into("<QQQQ", ka, 56, b_blk.va, b_iq.va, b_ik.va, b_sc.va)
            kfd.dispatch(k_sc8, bytes(ka), grid_x=last_sb * 256, block_x=256, lds_bytes=512)
            kfd.dispatch(k_tk8, bytes(ka), grid_x=8 * 32, block_x=32, lds_bytes=0)

            got_sc = b_sc.read_array(np.float32, 8 * score_stride_elems).reshape(8, score_stride_elems)
            got_blk = b_blk.read_array(np.uint32, 8 * 16).reshape(8, 16)
            for r in range(8):
                sb = (start_pos + r) >> 7
                if sb < 16:
                    assert np.all(got_sc[r, :last_sb] == -999.0), f"M=8 dense row {r} touched scores"
                    assert np.all(got_blk[r] == 0xDEAD), f"M=8 dense row {r} touched blocks"
                else:
                    diff = float(np.max(np.abs(got_sc[r, :sb] - ref_sc8[r, :sb])))
                    assert diff < 1e-4, f"M=8 start={start_pos} row={r}: score diff={diff}"
                    if sb < last_sb:
                        assert got_sc[r, sb] == -999.0, f"M=8 row {r} wrote past sb={sb}"
                    exp_blk = _ref_topk15(got_sc[r], sb)
                    assert list(got_blk[r]) == exp_blk, f"M=8 start={start_pos} row={r}: {list(got_blk[r])} != {exp_blk}"

        # M=1 scalar check at pos=2432 (sb=19)
        b_sc.write_array(np.full((8, score_stride_elems), -999.0, dtype=np.float32))
        b_blk.write_array(np.full((8, 16), 0xDEAD, dtype=np.uint32))
        ka1 = bytearray(88)
        struct.pack_into("<I", ka1, 32, 2432)
        struct.pack_into("<QQQQ", ka1, 56, b_blk.va, b_iq.va, b_ik.va, b_sc.va)
        kfd.dispatch(k_sc1, bytes(ka1), grid_x=19 * 256, block_x=256, lds_bytes=512)
        kfd.dispatch(k_tk1, bytes(ka1), grid_x=32, block_x=32, lds_bytes=0)
        got_sc1 = b_sc.read_array(np.float32, score_stride_elems)
        got_blk1 = b_blk.read_array(np.uint32, 16)
        assert float(np.max(np.abs(got_sc1[:19] - ref_sc8[0, :19]))) < 1e-4
        assert list(got_blk1) == _ref_topk15(got_sc1, 19)

        # 2. M=64 chunk score (8-wave, 32 Q/WG, mixed dense/sparse + paged block_table) -> topk
        M64 = 64
        iq64_buf = np.zeros((M64, row_stride_elems), dtype=np.uint16)
        iq64_bf = _f32_to_bf16(rng.standard_normal((M64, 128)).astype(np.float32) * 0.25)
        iq64_buf[:, :128] = iq64_bf
        iq64_r = _bf16_to_f32(iq64_bf)

        # Paged block_table: permute physical blocks!
        perm = rng.permutation(n_blks).astype(np.uint32)
        b_iq64 = kfd.alloc(iq64_buf.nbytes); b_iq64.write_array(iq64_buf)
        b_sc64 = kfd.alloc(M64 * score_stride_elems * 4)
        b_blk64 = kfd.alloc(M64 * 16 * 4)
        b_meta = kfd.alloc(M64 * 16)
        b_bt = kfd.alloc(n_blks * 4); b_bt.write_array(perm)

        # Rows 0..19 have sb=15 (dense), rows 20..44 have sb=18, rows 45..63 have sb=19
        meta = np.zeros((M64, 4), dtype=np.uint32)
        for r in range(M64):
            sb = 15 if r < 20 else (18 if r < 45 else 19)
            meta[r] = [sb * 128, 0, sb, 61]
        b_meta.write_array(meta)
        b_sc64.write_array(np.full((M64, score_stride_elems), -999.0, dtype=np.float32))
        b_blk64.write_array(np.full((M64, 16), 0xDEAD, dtype=np.uint32))

        ka_sc64 = struct.pack(
            "<QQQQQIIIIII",
            b_iq64.va, b_ik.va, b_sc64.va, b_meta.va, b_bt.va,
            M64, row_stride_elems * 2, score_stride_elems * 4, 19, n_blks, 0,
        )
        # 2 q-tiles of 32 rows * 19 blocks * 256 threads
        kfd.dispatch(k_sc64, ka_sc64, grid_x=(M64 // 32) * 19 * 256, block_x=256, lds_bytes=1024)
        ka_tk64 = struct.pack(
            "<QQQII",
            b_blk64.va, b_sc64.va, b_meta.va, M64, score_stride_elems * 4,
        )
        kfd.dispatch(k_tk64, ka_tk64, grid_x=M64 * 32, block_x=32, lds_bytes=0)

        got_sc64 = b_sc64.read_array(np.float32, M64 * score_stride_elems).reshape(M64, score_stride_elems)
        got_blk64 = b_blk64.read_array(np.uint32, M64 * 16).reshape(M64, 16)
        for r in range(M64):
            sb = int(meta[r, 2])
            if sb < 16:
                assert np.all(got_sc64[r, :19] == -999.0)
                assert np.all(got_blk64[r] == 0xDEAD)
            else:
                ref_r = np.array([float(np.max(iq64_r[r] @ ik_r[perm[b]].T)) for b in range(sb)], dtype=np.float32)
                diff = float(np.max(np.abs(got_sc64[r, :sb] - ref_r)))
                assert diff < 1e-4, f"M=64 row={r} sb={sb}: score diff={diff}"
                if sb < 19:
                    assert got_sc64[r, sb] == -999.0
                exp_blk = _ref_topk15(got_sc64[r], sb)
                assert list(got_blk64[r]) == exp_blk, f"M=64 row={r}: {list(got_blk64[r])} != {exp_blk}"

        # 3. Stress k_index_topk_chunk across B={16, 64, 256, 1024, 1025, 2500}
        #    with deliberate exact ties across lanes, chunks, and 1024-block slice boundaries!
        sb_cases = [16, 17, 64, 256, 1024, 1025, 2500]
        M_st = len(sb_cases)
        sc_st = rng.standard_normal((M_st, score_stride_elems)).astype(np.float32) - 2.0
        meta_st = np.zeros((M_st, 4), dtype=np.uint32)
        for r, sb in enumerate(sb_cases):
            meta_st[r] = [sb * 128, 0, sb, 61]
            # Inject exact ties (same value 5.0f) at multiple block IDs including > 1024!
            tie_ids = [b for b in (0, 3, 31, 32, 35, 511, 1023, 1024, 1027, 2048, sb - 1) if b < sb]
            for b in tie_ids[:8]:
                sc_st[r, b] = 5.0
            # Higher unique value near the end (tests multi-slice replacement)
            sc_st[r, sb - 1] = 9.5
            # Guard garbage past sb must be ignored!
            sc_st[r, sb:sb + 64] = 9999.0

        b_sc_st = kfd.alloc(sc_st.nbytes); b_sc_st.write_array(sc_st)
        b_meta_st = kfd.alloc(meta_st.nbytes); b_meta_st.write_array(meta_st)
        b_blk_st = kfd.alloc(M_st * 16 * 4)
        b_blk_st.write_array(np.full((M_st, 16), 0xDEAD, dtype=np.uint32))
        ka_st = struct.pack("<QQQII", b_blk_st.va, b_sc_st.va, b_meta_st.va, M_st, score_stride_elems * 4)
        kfd.dispatch(k_tk64, ka_st, grid_x=M_st * 32, block_x=32, lds_bytes=0)
        got_st = b_blk_st.read_array(np.uint32, M_st * 16).reshape(M_st, 16)
        for r, sb in enumerate(sb_cases):
            exp_blk = _ref_topk15(sc_st[r], sb)
            assert list(got_st[r]) == exp_blk, f"stress sb={sb}: {list(got_st[r])} != {exp_blk}"


def _fp4_e2m1_lut() -> np.ndarray:
    return np.array(
        [0.0, 0.5, 1.0, 1.5, 2.0, 3.0, 4.0, 6.0,
         -0.0, -0.5, -1.0, -1.5, -2.0, -3.0, -4.0, -6.0],
        dtype=np.float32,
    )


def _unpack_mxfp4_f32(w_u8: np.ndarray, s_u8: np.ndarray) -> np.ndarray:
    lut = _fp4_e2m1_lut()
    lo = lut[w_u8 & 0xF]
    hi = lut[(w_u8 >> 4) & 0xF]
    vals = np.empty((w_u8.shape[0], w_u8.shape[1] * 2), dtype=np.float32)
    vals[:, 0::2] = lo
    vals[:, 1::2] = hi
    scales = np.repeat(np.ldexp(np.float32(1.0), s_u8.astype(np.int32) - 127), 32, axis=1)
    return vals * scales


def test_moe_w4a16_bit_exact_1_8_64_rocjitsu():
    """Verify software-pipelined B128 k_moe_w4a16 (Gate+Up and Down, M=1, M=8,
    and MM_CHUNK_MOE M=64) is accurate vs FP32 reference, bit-identical across
    1/8/64 rows, and uses wide B128 weight loads (no B64 weight loads)."""
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    build_dir = Path(os.environ.get("MINIMAX_DSPARK_BUILD", str(HERE / "build")))
    p_gu8 = build_dir / "k_moe_w4a16.bin"
    p_dn8 = build_dir / "k_moe_w4a16_dn.bin"
    p_gu64 = build_dir / "large" / "k_moe_w4a16.bin"
    p_dn64 = build_dir / "large" / "k_moe_w4a16_dn.bin"
    for p in (p_gu8, p_dn8, p_gu64, p_dn64):
        assert p.exists(), f"Missing {p}"

    # Verify k_moe_w4a16.bin uses wide global_load_b128 (zero global_load_b64 in code)
    code_words = np.frombuffer(p_gu8.read_bytes()[256:], dtype=np.uint32)
    n_b64 = int(np.sum((code_words & np.uint32(0xFFFFFF80)) == np.uint32(0xEE054000)))
    assert n_b64 == 0, f"Expected wide B128 weight loads (no global_load_b64), found {n_b64}"

    rng = np.random.default_rng(2026121604)
    # Test 16 columns (1 WG of entry 0, expert 0) across full K=6144 (GU) and K=3072 (Down)
    cols = 16
    M_total = 13

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k_gu8 = kfd.load_kernel(p_gu8)
        k_dn8 = kfd.load_kernel(p_dn8)
        k_gu64 = kfd.load_kernel(p_gu64)
        k_dn64 = kfd.load_kernel(p_dn64)

        # --- 1. Gate+Up (K=6144, N=3072, testing columns 0..15) ---
        K_gu, N_gu = 6144, 3072
        x_gu_bf = _f32_to_bf16(rng.standard_normal((M_total, K_gu)).astype(np.float32) * 0.15)
        x_gu_r = _bf16_to_f32(x_gu_bf)
        wg = rng.integers(0, 256, size=(cols, K_gu // 2), dtype=np.uint8)
        sg = rng.integers(123, 128, size=(cols, K_gu // 32), dtype=np.uint8)
        wu = rng.integers(0, 256, size=(cols, K_gu // 2), dtype=np.uint8)
        su = rng.integers(123, 128, size=(cols, K_gu // 32), dtype=np.uint8)
        wg_f = _unpack_mxfp4_f32(wg, sg)
        wu_f = _unpack_mxfp4_f32(wu, su)

        bx_gu = kfd.alloc(x_gu_bf.nbytes); bx_gu.write_array(x_gu_bf)
        bwg = kfd.alloc(wg.nbytes); bwg.write_array(wg)
        bsg = kfd.alloc(sg.nbytes); bsg.write_array(sg)
        bwu = kfd.alloc(wu.nbytes); bwu.write_array(wu)
        bsu = kfd.alloc(su.nbytes); bsu.write_array(su)

        def run_gu(kernel, rows_list, is_chunk: bool):
            cnt = len(rows_list)
            plan = bytearray(128)
            struct.pack_into("<I", plan, 0, 1)    # n_active = 1
            struct.pack_into("<II", plan, 64, 0, cnt)  # expert=0, count=cnt
            struct.pack_into("<I", plan, 64 + 20, 0)   # pair_offset=0
            if is_chunk:
                for i, r in enumerate(rows_list):
                    struct.pack_into("<H", plan, 96 + 2 * i, r)
            else:
                padded = list(rows_list) + [rows_list[0]] * (8 - cnt)
                for i in range(8):
                    plan[64 + 12 + i] = padded[i]
            b_plan = kfd.alloc(128); b_plan.write_array(np.frombuffer(plan, dtype=np.uint8))
            by = kfd.alloc(cnt * N_gu * 2)
            by.write_array(np.zeros((cnt, N_gu), dtype=np.uint16))
            ka = struct.pack("<QQQQQQQQ", by.va, bwg.va, bsg.va, bwu.va, bsu.va, bx_gu.va, b_plan.va, 0)
            lds = 8192 if is_chunk else 4096
            kfd.dispatch(kernel, ka, grid_x=128, block_x=128, lds_bytes=lds)
            return by.read_array(np.uint16, cnt * N_gu).reshape(cnt, N_gu)[:, :cols]

        out_gu_1 = run_gu(k_gu8, [2], False)
        out_gu_8 = run_gu(k_gu8, [0, 2, 4, 5, 7], False)
        out_gu_64 = run_gu(k_gu64, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12], True)

        # Bit-identical across M=1, M=8, and M=64!
        assert np.array_equal(out_gu_1[0], out_gu_8[1]), "GU M=1 vs M=8 mismatch!"
        assert np.array_equal(out_gu_1[0], out_gu_64[2]), "GU M=1 vs M=64 mismatch!"
        for idx8, r in enumerate([0, 2, 4, 5, 7]):
            assert np.array_equal(out_gu_8[idx8], out_gu_64[r]), f"GU M=8 vs M=64 row {r} mismatch!"

        # Accuracy vs NumPy FP32 SwiGLU-OAI reference
        g_ref = np.minimum(x_gu_r @ wg_f.T, 7.0)
        u_ref = np.clip(x_gu_r @ wu_f.T, -7.0, 7.0) + 1.0
        ref_gu = (g_ref / (1.0 + np.exp(-1.702 * g_ref))) * u_ref
        got_gu_f = _bf16_to_f32(out_gu_64)
        cos_gu = float(np.dot(got_gu_f.ravel(), ref_gu.ravel()) / (np.linalg.norm(got_gu_f) * np.linalg.norm(ref_gu)))
        assert cos_gu > 0.9999, f"GU cos={cos_gu}"

        # --- 2. Down (K=3072, N=6144, testing columns 0..15) ---
        K_dn, N_dn = 3072, 6144
        x_dn_bf = _f32_to_bf16(rng.standard_normal((M_total, K_dn)).astype(np.float32) * 0.15)
        x_dn_r = _bf16_to_f32(x_dn_bf)
        wd = rng.integers(0, 256, size=(cols, K_dn // 2), dtype=np.uint8)
        sd = rng.integers(123, 128, size=(cols, K_dn // 32), dtype=np.uint8)
        wd_f = _unpack_mxfp4_f32(wd, sd)

        bx_dn = kfd.alloc(x_dn_bf.nbytes); bx_dn.write_array(x_dn_bf)
        bwd = kfd.alloc(wd.nbytes); bwd.write_array(wd)
        bsd = kfd.alloc(sd.nbytes); bsd.write_array(sd)

        def run_dn(kernel, count: int, pair_off: int, is_chunk: bool):
            plan = bytearray(128)
            struct.pack_into("<I", plan, 0, 1)
            struct.pack_into("<II", plan, 64, 0, count)
            struct.pack_into("<I", plan, 64 + 20, pair_off)
            b_plan = kfd.alloc(128); b_plan.write_array(np.frombuffer(plan, dtype=np.uint8))
            by = kfd.alloc((pair_off + count) * N_dn * 2)
            by.write_array(np.zeros((pair_off + count, N_dn), dtype=np.uint16))
            ka = struct.pack("<QQQQQQQQ", by.va, bwd.va, bsd.va, 0, 0, bx_dn.va, b_plan.va, 0)
            lds = 4096 if is_chunk else 2048
            kfd.dispatch(kernel, ka, grid_x=128, block_x=128, lds_bytes=lds)
            return by.read_array(np.uint16, (pair_off + count) * N_dn).reshape(pair_off + count, N_dn)[pair_off:pair_off + count, :cols]

        out_dn_1 = run_dn(k_dn8, 1, 2, False)
        out_dn_8 = run_dn(k_dn8, 5, 0, False)
        out_dn_64 = run_dn(k_dn64, 13, 0, True)

        assert np.array_equal(out_dn_1[0], out_dn_8[2]), "Down M=1 vs M=8 mismatch!"
        assert np.array_equal(out_dn_1[0], out_dn_64[2]), "Down M=1 vs M=64 mismatch!"
        for r in range(5):
            assert np.array_equal(out_dn_8[r], out_dn_64[r]), f"Down M=8 vs M=64 row {r} mismatch!"

        ref_dn = x_dn_r @ wd_f.T
        got_dn_f = _bf16_to_f32(out_dn_64)
        cos_dn = float(np.dot(got_dn_f.ravel(), ref_dn.ravel()) / (np.linalg.norm(got_dn_f) * np.linalg.norm(ref_dn)))
        assert cos_dn > 0.9999, f"Down cos={cos_dn}"


def _batch_rows(build_dir: Path) -> int:
    # The batch kernels embed the row count in their grid indexing.
    stamp = build_dir / ".chunk_rows"
    rows = int(stamp.read_text())
    assert rows in (64, 256, 1024)
    return rows


def test_router_gemv_f32_splitk_bit_exact_1_8_batch_rocjitsu():
    """Verify 8-wave split-K shared-weight k_gemv_f32 (M=1, M=8, M=batch) matches
    FP32 reference and produces bit-identical router logits across 1, 8, and batch rows."""
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    build_dir = Path(os.environ.get("MINIMAX_DSPARK_BUILD", str(HERE / "build")))
    batch_rows = _batch_rows(build_dir)
    p_r1 = build_dir / "k_gemv_f32.bin"
    p_r8 = build_dir / "k_gemv_f32_prefill.bin"
    p_r_batch = build_dir / "k_gemv_f32_batch.bin"
    for p in (p_r1, p_r8, p_r_batch):
        assert p.exists(), f"Missing {p}"

    # Verify new 8-wave split-K kernel descriptor has 256 B LDS
    r8_lds = struct.unpack_from("<I", p_r8.read_bytes(), 0)[0]
    r_batch_lds = struct.unpack_from("<I", p_r_batch.read_bytes(), 0)[0]
    assert r8_lds == 256, f"Expected 256 B LDS for 8-wave split-K k_gemv_f32_prefill, got {r8_lds}"
    assert r_batch_lds == 256, f"Expected 256 B LDS for 8-wave split-K k_gemv_f32_batch, got {r_batch_lds}"

    rng = np.random.default_rng(2026121605)
    M_exp = 16  # test 16 experts (same math as 128)
    row_stride_elems = 6144
    logit_stride_elems = 128

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k_r1 = kfd.load_kernel(p_r1)
        k_r8 = kfd.load_kernel(p_r8)
        k_r_batch = kfd.load_kernel(p_r_batch)

        for K in (2048, 4096, 6144):
            w_f32 = rng.standard_normal((M_exp, K)).astype(np.float32) * 0.1
            x_batch_buf = np.zeros((batch_rows, row_stride_elems), dtype=np.uint16)
            x_batch_bf = _f32_to_bf16(rng.standard_normal((batch_rows, K)).astype(np.float32) * 0.25)
            x_batch_buf[:, :K] = x_batch_bf
            x_batch_r = _bf16_to_f32(x_batch_bf)

            bw = kfd.alloc(w_f32.nbytes); bw.write_array(w_f32)
            bx = kfd.alloc(x_batch_buf.nbytes); bx.write_array(x_batch_buf)
            by1 = kfd.alloc(logit_stride_elems * 4)
            by8 = kfd.alloc(8 * logit_stride_elems * 4)
            by_batch = kfd.alloc(batch_rows * logit_stride_elems * 4)
            by1.write_array(np.zeros(logit_stride_elems, dtype=np.float32))
            by8.write_array(np.zeros(8 * logit_stride_elems, dtype=np.float32))
            by_batch.write_array(np.zeros(batch_rows * logit_stride_elems, dtype=np.float32))

            ka1 = struct.pack("<QQQII", by1.va, bw.va, bx.va, M_exp, K)
            ka8 = struct.pack("<QQQII", by8.va, bw.va, bx.va, M_exp, K)
            ka_batch = struct.pack("<QQQII", by_batch.va, bw.va, bx.va, M_exp, K)

            kfd.dispatch(k_r1, ka1, grid_x=M_exp * 256, block_x=256, lds_bytes=256)
            kfd.dispatch(k_r8, ka8, grid_x=M_exp * 256, block_x=256, lds_bytes=256)
            # One group per eight rows per expert
            kfd.dispatch(k_r_batch, ka_batch, grid_x=M_exp * (batch_rows // 8) * 256, block_x=256, lds_bytes=256)

            g1 = by1.read_array(np.float32, logit_stride_elems)[:M_exp]
            g8 = by8.read_array(np.float32, 8 * logit_stride_elems).reshape(8, logit_stride_elems)[:, :M_exp]
            g_batch = by_batch.read_array(np.float32, batch_rows * logit_stride_elems).reshape(batch_rows, logit_stride_elems)[:, :M_exp]

            # Bit-for-bit identical across M=1, M=8, and M=batch!
            assert np.array_equal(g1.view(np.uint32), g8[0].view(np.uint32)), f"K={K}: M=1 vs M=8 bit mismatch"
            assert np.array_equal(g8.view(np.uint32), g_batch[:8].view(np.uint32)), f"K={K}: M=8 vs M=batch bit mismatch"

            ref_batch = x_batch_r @ w_f32.T
            max_err = float(np.max(np.abs(g_batch - ref_batch)))
            assert max_err < 1e-4, f"K={K}: max_err={max_err}"


def test_qk_index_rope_fused_bit_exact_1_8_batch_rocjitsu():
    """Verify combined Q/K/V + Index IQ/IK QK-Norm + Partial RoPE + KV/Index Store
    in one packet (20 waves/row) is bit-identical across M=1, M=8, and M=batch and
    matches unfused separate QK + Index dispatches bit-for-bit."""
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    build_dir = Path(os.environ.get("MINIMAX_DSPARK_BUILD", str(HERE / "build")))
    batch_rows = _batch_rows(build_dir)
    p1 = build_dir / "k_qk_norm_rope_kv.bin"
    p8 = build_dir / "k_qk_norm_rope_kv_prefill.bin"
    p_batch = build_dir / "k_qk_norm_rope_kv_batch.bin"
    for p in (p1, p8, p_batch):
        assert p.exists(), f"Missing {p}"

    rng = np.random.default_rng(2026121606)
    n_q = 16
    n_kv = 1
    head_dim = 128
    row_stride = 6144
    start_pos = 2044  # crosses 2048 boundary inside 8 rows
    max_seq = start_pos + batch_rows

    q_init = np.zeros((batch_rows, row_stride), dtype=np.uint16)
    k_init = np.zeros((batch_rows, row_stride), dtype=np.uint16)
    v_init = np.zeros((batch_rows, row_stride), dtype=np.uint16)
    iq_init = np.zeros((batch_rows, row_stride), dtype=np.uint16)
    ik_init = np.zeros((batch_rows, row_stride), dtype=np.uint16)

    q_init[:, : n_q * head_dim] = _f32_to_bf16(rng.standard_normal((batch_rows, n_q * head_dim)).astype(np.float32) * 0.5)
    k_init[:, : n_kv * head_dim] = _f32_to_bf16(rng.standard_normal((batch_rows, n_kv * head_dim)).astype(np.float32) * 0.5)
    v_init[:, : n_kv * head_dim] = _f32_to_bf16(rng.standard_normal((batch_rows, n_kv * head_dim)).astype(np.float32) * 0.5)
    iq_init[:, :head_dim] = _f32_to_bf16(rng.standard_normal((batch_rows, head_dim)).astype(np.float32) * 0.5)
    ik_init[:, :head_dim] = _f32_to_bf16(rng.standard_normal((batch_rows, head_dim)).astype(np.float32) * 0.5)

    qn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.1)
    kn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.1)
    iqn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.1)
    ikn_w = _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.1)

    inv_freq = np.array([10000000.0 ** (-2.0 * i / 64.0) for i in range(32)], dtype=np.float32)

    def pack_fused_ka(q_va, k_va, v_va, kck_va, kcv_va, qnw_va, knw_va, pos, iq_va, ik_va, ic_va, iqnw_va, iknw_va):
        return (
            struct.pack(
                "<QQQQQQQIIIIII",
                q_va, k_va, v_va, kck_va, kcv_va, qnw_va, knw_va,
                pos, n_q, n_kv, 1, 0, 0,
            )
            + inv_freq.tobytes()
            + struct.pack("<QQQQQ", iq_va, ik_va, ic_va, iqnw_va, iknw_va)
        )

    def pack_index_only_ka(iq_va, ik_va, ic_va, iqnw_va, iknw_va, pos):
        return (
            struct.pack(
                "<QQQQQQQIIIIII",
                iq_va, ik_va, 0, ic_va, 0, iqnw_va, iknw_va,
                pos, 1, 1, 1, 0, 0,
            )
            + inv_freq.tobytes()
            + bytes(40)
        )

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k1 = kfd.load_kernel(p1)
        k8 = kfd.load_kernel(p8)
        k_batch = kfd.load_kernel(p_batch)

        b_qnw = kfd.alloc(qn_w.nbytes); b_qnw.write_array(qn_w)
        b_knw = kfd.alloc(kn_w.nbytes); b_knw.write_array(kn_w)
        b_iqnw = kfd.alloc(iqn_w.nbytes); b_iqnw.write_array(iqn_w)
        b_iknw = kfd.alloc(ikn_w.nbytes); b_iknw.write_array(ikn_w)
        b_k = kfd.alloc(k_init.nbytes); b_k.write_array(k_init)
        b_v = kfd.alloc(v_init.nbytes); b_v.write_array(v_init)
        b_ik = kfd.alloc(ik_init.nbytes); b_ik.write_array(ik_init)

        # Reference unfused index-only pass on M=8 (2 waves/row)
        b_iq_ref = kfd.alloc(8 * row_stride * 2); b_iq_ref.write_array(iq_init[:8])
        b_ic_ref = kfd.alloc(max_seq * head_dim * 2)
        b_ic_ref.write_array(np.zeros(max_seq * head_dim, dtype=np.uint16))
        ka_ref = pack_index_only_ka(b_iq_ref.va, b_ik.va, b_ic_ref.va, b_iqnw.va, b_iknw.va, start_pos)
        kfd.dispatch(k8, ka_ref, grid_x=8 * 2 * 32, block_x=32, lds_bytes=0)
        iq_ref8 = b_iq_ref.read_array(np.uint16, 8 * row_stride).reshape(8, row_stride)[:, :head_dim]
        ic_ref8 = b_ic_ref.read_array(np.uint16, max_seq * head_dim).reshape(max_seq, head_dim)[start_pos : start_pos + 8]

        # Fused M=1 (run for rows 0..7)
        b_q1 = kfd.alloc(8 * row_stride * 2); b_q1.write_array(q_init[:8])
        b_iq1 = kfd.alloc(8 * row_stride * 2); b_iq1.write_array(iq_init[:8])
        b_kck1 = kfd.alloc(max_seq * head_dim * 2); b_kck1.write_array(np.zeros(max_seq * head_dim, dtype=np.uint16))
        b_kcv1 = kfd.alloc(max_seq * head_dim * 2); b_kcv1.write_array(np.zeros(max_seq * head_dim, dtype=np.uint16))
        b_ic1 = kfd.alloc(max_seq * head_dim * 2); b_ic1.write_array(np.zeros(max_seq * head_dim, dtype=np.uint16))
        for r in range(8):
            off = r * row_stride * 2
            ka1 = pack_fused_ka(
                b_q1.va + off, b_k.va + off, b_v.va + off, b_kck1.va, b_kcv1.va,
                b_qnw.va, b_knw.va, start_pos + r,
                b_iq1.va + off, b_ik.va + off, b_ic1.va, b_iqnw.va, b_iknw.va,
            )
            kfd.dispatch(k1, ka1, grid_x=20 * 32, block_x=32, lds_bytes=0)

        # Fused M=8
        b_q8 = kfd.alloc(8 * row_stride * 2); b_q8.write_array(q_init[:8])
        b_iq8 = kfd.alloc(8 * row_stride * 2); b_iq8.write_array(iq_init[:8])
        b_kck8 = kfd.alloc(max_seq * head_dim * 2); b_kck8.write_array(np.zeros(max_seq * head_dim, dtype=np.uint16))
        b_kcv8 = kfd.alloc(max_seq * head_dim * 2); b_kcv8.write_array(np.zeros(max_seq * head_dim, dtype=np.uint16))
        b_ic8 = kfd.alloc(max_seq * head_dim * 2); b_ic8.write_array(np.zeros(max_seq * head_dim, dtype=np.uint16))
        ka8 = pack_fused_ka(
            b_q8.va, b_k.va, b_v.va, b_kck8.va, b_kcv8.va,
            b_qnw.va, b_knw.va, start_pos,
            b_iq8.va, b_ik.va, b_ic8.va, b_iqnw.va, b_iknw.va,
        )
        kfd.dispatch(k8, ka8, grid_x=8 * 20 * 32, block_x=32, lds_bytes=0)

        # Fused M=batch
        b_q_batch = kfd.alloc(batch_rows * row_stride * 2); b_q_batch.write_array(q_init)
        b_iq_batch = kfd.alloc(batch_rows * row_stride * 2); b_iq_batch.write_array(iq_init)
        b_kck_batch = kfd.alloc(max_seq * head_dim * 2); b_kck_batch.write_array(np.zeros(max_seq * head_dim, dtype=np.uint16))
        b_kcv_batch = kfd.alloc(max_seq * head_dim * 2); b_kcv_batch.write_array(np.zeros(max_seq * head_dim, dtype=np.uint16))
        b_ic_batch = kfd.alloc(max_seq * head_dim * 2); b_ic_batch.write_array(np.zeros(max_seq * head_dim, dtype=np.uint16))
        ka_batch = pack_fused_ka(
            b_q_batch.va, b_k.va, b_v.va, b_kck_batch.va, b_kcv_batch.va,
            b_qnw.va, b_knw.va, start_pos,
            b_iq_batch.va, b_ik.va, b_ic_batch.va, b_iqnw.va, b_iknw.va,
        )
        kfd.dispatch(k_batch, ka_batch, grid_x=batch_rows * 20 * 32, block_x=32, lds_bytes=0)

        q1 = b_q1.read_array(np.uint16, 8 * row_stride).reshape(8, row_stride)[:, : n_q * head_dim]
        q8 = b_q8.read_array(np.uint16, 8 * row_stride).reshape(8, row_stride)[:, : n_q * head_dim]
        q_batch = b_q_batch.read_array(np.uint16, batch_rows * row_stride).reshape(batch_rows, row_stride)[:8, : n_q * head_dim]

        k1_o = b_kck1.read_array(np.uint16, max_seq * head_dim).reshape(max_seq, head_dim)[start_pos : start_pos + 8]
        k8_o = b_kck8.read_array(np.uint16, max_seq * head_dim).reshape(max_seq, head_dim)[start_pos : start_pos + 8]
        k_batch_o = b_kck_batch.read_array(np.uint16, max_seq * head_dim).reshape(max_seq, head_dim)[start_pos : start_pos + 8]

        v1_o = b_kcv1.read_array(np.uint16, max_seq * head_dim).reshape(max_seq, head_dim)[start_pos : start_pos + 8]
        v8_o = b_kcv8.read_array(np.uint16, max_seq * head_dim).reshape(max_seq, head_dim)[start_pos : start_pos + 8]
        v_batch_o = b_kcv_batch.read_array(np.uint16, max_seq * head_dim).reshape(max_seq, head_dim)[start_pos : start_pos + 8]

        iq1 = b_iq1.read_array(np.uint16, 8 * row_stride).reshape(8, row_stride)[:, :head_dim]
        iq8 = b_iq8.read_array(np.uint16, 8 * row_stride).reshape(8, row_stride)[:, :head_dim]
        iq_batch = b_iq_batch.read_array(np.uint16, batch_rows * row_stride).reshape(batch_rows, row_stride)[:8, :head_dim]

        ic1 = b_ic1.read_array(np.uint16, max_seq * head_dim).reshape(max_seq, head_dim)[start_pos : start_pos + 8]
        ic8 = b_ic8.read_array(np.uint16, max_seq * head_dim).reshape(max_seq, head_dim)[start_pos : start_pos + 8]
        ic_batch = b_ic_batch.read_array(np.uint16, max_seq * head_dim).reshape(max_seq, head_dim)[start_pos : start_pos + 8]

        assert np.array_equal(iq8, iq_ref8), "Fused IQ != unfused reference IQ"
        assert np.array_equal(ic8, ic_ref8), "Fused IK cache != unfused reference IK cache"
        assert np.array_equal(q1, q8) and np.array_equal(q8, q_batch), "Q bit mismatch across M=1/8/batch"
        assert np.array_equal(k1_o, k8_o) and np.array_equal(k8_o, k_batch_o), "K bit mismatch across M=1/8/batch"
        assert np.array_equal(v1_o, v8_o) and np.array_equal(v8_o, v_batch_o), "V bit mismatch across M=1/8/batch"
        assert np.array_equal(iq1, iq8) and np.array_equal(iq8, iq_batch), "IQ bit mismatch across M=1/8/batch"
        assert np.array_equal(ic1, ic8) and np.array_equal(ic8, ic_batch), "IK cache bit mismatch across M=1/8/batch"


def test_lamport_ar_fused_fold_rmsnorm_bit_exact_1_8_batch_rocjitsu():
    """Verify shape-selected [optional MoE Fold] + Lamport AllReduce + Residual +
    [optional GemmaRMSNorm] in k_lamport_ar_8gpu_res.asm is bit-identical across
    M=1, M=8, and M=batch and bit-identical to unfused k_moe_fold + AR + k_rmsnorm_gemma."""
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    build_dir = Path(os.environ.get("MINIMAX_DSPARK_BUILD", str(HERE / "build")))
    batch_rows = _batch_rows(build_dir)
    p1 = build_dir / "k_lamport_ar_8gpu_res.bin"
    p8 = build_dir / "k_lamport_ar_8gpu_res_prefill.bin"
    p_batch = build_dir / "k_lamport_ar_8gpu_res_batch.bin"
    p_fold = build_dir / "k_moe_fold.bin"
    p_rms8 = build_dir / "k_rmsnorm_gemma_prefill.bin"
    for p in (p1, p8, p_batch, p_fold, p_rms8):
        assert p.exists(), f"Missing {p}"

    # Only the 256-row stream combines the fold, reduction and norm.
    for path, rows in ((p1, 1), (p8, 8), (p_batch, batch_rows)):
        lds, _, args = struct.unpack_from("<III", path.read_bytes())
        assert (lds, args) == ((32, 176) if rows == 256 else (0, 112))

    rng = np.random.default_rng(2026121607)
    H = 6144
    RANKS = 4
    SENT_U32 = np.uint32(0x80000000)
    EPS_U32 = np.uint32(0x358637BD)

    res_init = rng.standard_normal((batch_rows, H)).astype(np.float32) * 0.5
    shared_bf = _f32_to_bf16(rng.standard_normal((batch_rows, H)).astype(np.float32) * 0.25)
    # Inject -0.0f in BF16 (0x8000) on row 0 col 0..3 to verify -0.0f sanitization
    shared_bf[0, 0:4] = np.uint16(0x8000)
    norm_w_bf = _f32_to_bf16(rng.standard_normal(H).astype(np.float32) * 0.1)

    # Peer contributions for ranks 1, 2, 3 (F32, sanitized)
    peer_vals = rng.standard_normal((RANKS, batch_rows, H)).astype(np.float32) * 0.2

    # MoE down + plan + local_w for the full batch (varied active counts: 0, 1, 2, 4 slots)
    n_pairs = 24
    moe_down_bf = _f32_to_bf16(rng.standard_normal((n_pairs, H)).astype(np.float32) * 0.3)
    moe_w = np.zeros((batch_rows, 16), dtype=np.float32)  # 64 B/row stride
    slots_batch = np.full((batch_rows, 4), 0xFFFFFFFF, dtype=np.uint32)
    # Row 0: 0 active (tests all -1 skip + -0.0f sanitize); Row 1: 1 active; Row 2: 2 active; Row 3..7: 4 active
    slots_batch[1, 0] = 0; moe_w[1, 0] = 0.75
    slots_batch[2, :2] = [1, 2]; moe_w[2, :2] = [0.6, 1.4]
    for r in range(3, batch_rows):
        for s in range(4):
            slots_batch[r, s] = (r * 3 + s) % n_pairs
            moe_w[r, s] = float(rng.uniform(0.2, 1.8))

    plan8_bytes = bytearray(0x840 + 8 * 16)
    plan8_bytes[0x840 : 0x840 + 8 * 16] = slots_batch[:8].tobytes()
    plan_batch_bytes = bytearray(0x5000 + batch_rows * 16)
    plan_batch_bytes[0x5000 : 0x5000 + batch_rows * 16] = slots_batch.tobytes()

    def make_ka(
        out_va, res_va, in_va, ibx_vas, my_rank, cur_off, clr_off, to_va,
        norm_out_va, norm_w_va, down_va, plan_va, mw_va, pair_limit, plan_off,
    ):
        return struct.pack(
            "<QQQQQQQQQQQIIIIQQQQQQIIII",
            out_va, res_va, in_va,
            ibx_vas[0], ibx_vas[1], ibx_vas[2], ibx_vas[3], 0, 0, 0, 0,
            H, my_rank, cur_off, clr_off, to_va,
            norm_out_va, norm_w_va, down_va, plan_va, mw_va,
            int(EPS_U32), pair_limit, plan_off, 0,
        )

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k1 = kfd.load_kernel(p1)
        k8 = kfd.load_kernel(p8)
        k_batch = kfd.load_kernel(p_batch)
        k_fold = kfd.load_kernel(p_fold)
        k_rms8 = kfd.load_kernel(p_rms8)
        rms = {
            1: kfd.load_kernel(build_dir / "k_rmsnorm_gemma.bin"),
            8: k_rms8,
            batch_rows: kfd.load_kernel(build_dir / "k_rmsnorm_gemma_batch.bin"),
        }
        k_fold_batch = kfd.load_kernel(build_dir / "large/k_moe_fold.bin")

        b_nw = kfd.alloc(norm_w_bf.nbytes); b_nw.write_array(norm_w_bf)
        b_down = kfd.alloc(moe_down_bf.nbytes); b_down.write_array(moe_down_bf)
        b_mw = kfd.alloc(moe_w.nbytes); b_mw.write_array(moe_w)
        b_plan8 = kfd.alloc(len(plan8_bytes)); b_plan8.write_array(np.frombuffer(plan8_bytes, dtype=np.uint8))
        b_plan_batch = kfd.alloc(len(plan_batch_bytes)); b_plan_batch.write_array(np.frombuffer(plan_batch_bytes, dtype=np.uint8))
        b_to = kfd.alloc(64); b_to.write_array(np.zeros(16, dtype=np.uint32))

        # --- Reference unfused k_moe_fold + exact FP32 AR + unfused k_rmsnorm_gemma on M=8 ---
        b_pffn_ref = kfd.alloc(8 * H * 2); b_pffn_ref.write_array(shared_bf[:8])
        ka_fold = struct.pack("<QQQQ", b_pffn_ref.va, b_down.va, b_plan8.va, b_mw.va)
        kfd.dispatch(k_fold, ka_fold, grid_x=8 * (H // 4), block_x=128, lds_bytes=0)
        folded_bf8 = b_pffn_ref.read_array(np.uint16, 8 * H).reshape(8, H)
        folded_f32_8 = _bf16_to_f32(folded_bf8)
        # Sanitize -0.0f -> +0.0f
        folded_u32 = folded_f32_8.view(np.uint32).copy()
        folded_u32[folded_u32 == SENT_U32] = 0
        folded_f32_8 = folded_u32.view(np.float32)

        # Exact peer sum order: (((res + p0) + p1) + p2) + p3
        ref_hid_moe8 = res_init[:8].copy()
        ref_hid_moe8 = ref_hid_moe8 + folded_f32_8
        for pr in range(1, RANKS):
            ref_hid_moe8 = ref_hid_moe8 + peer_vals[pr, :8]

        b_ref_hid = kfd.alloc(ref_hid_moe8.nbytes); b_ref_hid.write_array(ref_hid_moe8)
        b_ref_norm = kfd.alloc(8 * H * 2); b_ref_norm.write_array(np.zeros(8 * H, dtype=np.uint16))
        ka_rms8 = struct.pack("<QQQII", b_ref_norm.va, b_ref_hid.va, b_nw.va, H, int(EPS_U32))
        kfd.dispatch(k_rms8, ka_rms8, grid_x=8 * 256, block_x=256, lds_bytes=32)
        ref_norm_moe8 = b_ref_norm.read_array(np.uint16, 8 * H).reshape(8, H)

        def run_reduction(k_obj, rows, use_moe, use_norm, plan_buf, pair_limit, plan_off, row_offset=0):
            slot_bytes = RANKS * rows * H * 4
            cur_slot = 0
            clr_slot = 2 * slot_bytes
            # Allocate 4 peer inboxes (3 slots each)
            inboxes = [kfd.alloc(3 * slot_bytes) for _ in range(RANKS)]
            # Initialize rank 0 inbox: slot 0 has SENT for rank 0, peer_vals for ranks 1..3; slot 2 has garbage (to verify clear)
            ibx0 = np.full((3, RANKS, rows, H), SENT_U32, dtype=np.uint32)
            for pr in range(1, RANKS):
                ibx0[0, pr] = peer_vals[pr, row_offset : row_offset + rows].view(np.uint32)
            ibx0[2] = np.uint32(0x12345678)
            inboxes[0].write_array(ibx0)
            for pr in range(1, RANKS):
                inboxes[pr].write_array(np.full(3 * RANKS * rows * H, SENT_U32, dtype=np.uint32))

            b_hid = kfd.alloc(rows * H * 4); b_hid.write_array(res_init[row_offset : row_offset + rows])
            b_in = kfd.alloc(rows * H * 2); b_in.write_array(shared_bf[row_offset : row_offset + rows])
            b_nout = kfd.alloc(rows * H * 2); b_nout.write_array(np.full(rows * H, 0xBEEF, dtype=np.uint16))
            b_to.write_array(np.zeros(16, dtype=np.uint32))

            ka = make_ka(
                b_hid.va, b_hid.va, b_in.va, [b.va for b in inboxes],
                0, cur_slot, clr_slot, b_to.va,
                b_nout.va if use_norm else 0,
                b_nw.va if use_norm else 0,
                b_down.va if use_moe else 0,
                (plan_buf.va + (row_offset * 16 if rows == 1 else 0)) if use_moe else 0,
                (b_mw.va + (row_offset * 64 if rows == 1 else 0)) if use_moe else 0,
                pair_limit, plan_off,
            )
            if rows == 256:
                kfd.dispatch(k_obj, ka.ljust(176, b"\0"), grid_x=rows * 256, block_x=256, lds_bytes=32)
            else:
                if use_moe:
                    args = struct.pack("<QQQQ", b_in.va, b_down.va, plan_buf.va + 16 * row_offset,
                                       b_mw.va + 64 * row_offset)
                    kfd.dispatch(k_fold if rows <= 8 else k_fold_batch, args,
                                 grid_x=rows * (H // 4), block_x=128, lds_bytes=0)
                kfd.dispatch(k_obj, ka[:112], grid_x=rows * (H // 4), block_x=64, lds_bytes=0)
                if use_norm:
                    args = struct.pack("<QQQII", b_nout.va, b_hid.va, b_nw.va, H, int(EPS_U32))
                    kfd.dispatch(rms[rows], args, grid_x=rows * 256, block_x=256, lds_bytes=32)
            assert b_to.read_array(np.uint32, 1)[0] == 0, "Unexpected Lamport timeout"
            # Verify clr_slot was fully cleared to SENT
            ibx0_after = inboxes[0].read_array(np.uint32, 3 * RANKS * rows * H).reshape(3, RANKS, rows, H)
            assert np.all(ibx0_after[2] == SENT_U32), "clr_slot not cleared to SENT"
            # Verify rank 0 push sanitized -0.0f
            assert not np.any(ibx0_after[0, 0] == SENT_U32), "Unsanitized -0.0f pushed to inbox"
            hid = b_hid.read_array(np.float32, rows * H).reshape(rows, H)
            nout = b_nout.read_array(np.uint16, rows * H).reshape(rows, H)
            return hid, nout

        # 1) MoE Fold + Lamport AR + RMSNorm across M=1, M=8, M=batch
        hid1_rows, norm1_rows = [], []
        for r in range(8):
            h1, n1 = run_reduction(k1, 1, True, True, b_plan8, 32, 0x840, row_offset=r)
            hid1_rows.append(h1[0]); norm1_rows.append(n1[0])
        hid1 = np.stack(hid1_rows, axis=0)
        norm1 = np.stack(norm1_rows, axis=0)
        hid8, norm8 = run_reduction(k8, 8, True, True, b_plan8, 32, 0x840)
        hid_batch, norm_batch = run_reduction(k_batch, batch_rows, True, True, b_plan_batch, 4096, 0x5000)

        assert np.array_equal(hid8.view(np.uint32), ref_hid_moe8.view(np.uint32)), "Fused MoE+AR hidden != unfused reference"
        assert np.array_equal(norm8, ref_norm_moe8), "Fused MoE+AR+RMSNorm != unfused k_rmsnorm_gemma"
        assert np.array_equal(hid1.view(np.uint32), hid8.view(np.uint32)), "Hidden M=1 != M=8"
        assert np.array_equal(hid8.view(np.uint32), hid_batch[:8].view(np.uint32)), "Hidden M=8 != M=batch"
        assert np.array_equal(norm1, norm8), "Normed M=1 != M=8"
        assert np.array_equal(norm8, norm_batch[:8]), "Normed M=8 != M=batch"

        # 2) Attn AR + RMSNorm (no MoE fold) across M=1, M=8, M=batch
        ah1, an1 = run_reduction(k1, 1, False, True, b_plan8, 0, 0, row_offset=0)
        ah8, an8 = run_reduction(k8, 8, False, True, b_plan8, 0, 0)
        ah_batch, an_batch = run_reduction(k_batch, batch_rows, False, True, b_plan_batch, 0, 0)
        assert np.array_equal(ah1[0].view(np.uint32), ah8[0].view(np.uint32)), "Attn hidden M=1 != M=8"
        assert np.array_equal(ah8.view(np.uint32), ah_batch[:8].view(np.uint32)), "Attn hidden M=8 != M=batch"
        assert np.array_equal(an1[0], an8[0]), "Attn normed M=1 != M=8"
        assert np.array_equal(an8, an_batch[:8]), "Attn normed M=8 != M=batch"

        # 3) Last-layer FFN AR (with MoE fold, no RMSNorm) leaves norm_out untouched
        lh8, ln8 = run_reduction(k8, 8, True, False, b_plan8, 32, 0x840)
        assert np.array_equal(lh8.view(np.uint32), ref_hid_moe8.view(np.uint32)), "Last-layer hidden mismatch"
        assert np.all(ln8 == 0xBEEF), "norm_out written when norm_w == 0"


def test_markov_uniform_timeout_and_zero_limit_rocjitsu():
    """Verify uniform 4-wave timeout exit, poll_limit == 0 zero-spin rejection,
    exact stage == 2 missing-rank reporting (n_wgs=1, tp_size=4), NaN bounds
    guard (stage == 4), and exact multi-WG TP4 outputs in k_dspark_markov_conf.
    """
    if "librocjitsu" not in os.environ.get("LD_PRELOAD", ""):
        pytest.skip("Requires the in-process ROCjitsu emulator")
    build_dir = HERE / "build"
    mk_bin = build_dir / "k_dspark_markov_conf.bin"
    if not mk_bin.exists():
        pytest.skip("Build with DSPARK=1 first")

    rng = np.random.default_rng(2026121603)
    K = 7
    V_local = 128
    tp_size = 4
    n_wgs = 4
    H = 256
    V_total = V_local * tp_size
    SENT = 0x80000000

    base_logits = rng.standard_normal((K, V_local)).astype(np.float32)
    markov_w1 = _f32_to_bf16(rng.standard_normal((V_total, 256)).astype(np.float32) * 0.1)
    markov_w2 = _f32_to_bf16(rng.standard_normal((V_local, 256)).astype(np.float32) * 0.1)
    head_h = _f32_to_bf16(rng.standard_normal((K, H)).astype(np.float32) * 0.1)
    conf_w = _f32_to_bf16(rng.standard_normal(H + 256).astype(np.float32) * 0.1)
    conf_b = np.array([0.25], dtype=np.float32)

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k_mk = kfd.load_kernel(mk_bin)
        b_out_toks = kfd.alloc(64)
        b_out_conf = kfd.alloc(64)
        b_logits = kfd.alloc(base_logits.nbytes); b_logits.write_array(base_logits)
        b_w1 = kfd.alloc(markov_w1.nbytes); b_w1.write_array(markov_w1)
        b_w2 = kfd.alloc(markov_w2.nbytes); b_w2.write_array(markov_w2)
        b_hh = kfd.alloc(head_h.nbytes); b_hh.write_array(head_h)
        b_cw = kfd.alloc(conf_w.nbytes); b_cw.write_array(conf_w)
        b_cb = kfd.alloc(64); b_cb.write_array(conf_b)
        b_inboxes = [kfd.alloc(4096) for _ in range(4)]
        b_wgsync = kfd.alloc(8192)
        b_to = kfd.alloc(64)

        def _reset(prefill_peers=False, missing_rank=None):
            b_out_toks.zero()
            b_out_conf.zero()
            b_to.zero()
            b_wgsync.write_array(np.full(8192 // 4, SENT, dtype=np.uint32))
            for r in range(4):
                b_inboxes[r].write_array(np.full(4096 // 4, SENT, dtype=np.uint32))
            if prefill_peers:
                arr = np.full(4096 // 4, SENT, dtype=np.uint32)
                for step in range(K):
                    for r in range(1, tp_size):
                        if r == missing_rank:
                            continue
                        off = (step * tp_size + r) * 4
                        arr[off + 0] = np.float32(-100.0).view(np.uint32)
                        arr[off + 1] = np.uint32(r * V_local)
                        arr[off + 2] = np.uint32(step + 1)
                        arr[off + 3] = np.uint32(0)
                b_inboxes[0].write_array(arr)

        def _pack(poll_limit, nw=n_wgs, tp=tp_size):
            return struct.pack(
                "<14Q12I",
                b_out_toks.va, b_out_conf.va, b_logits.va,
                b_w1.va, b_w2.va, b_hh.va, b_cw.va, b_cb.va,
                b_inboxes[0].va, b_inboxes[1].va, b_inboxes[2].va, b_inboxes[3].va,
                b_wgsync.va, b_to.va,
                K, V_local, 0, H, 13, 0, tp, nw, 0, 2, poll_limit, 0,
            )

        # 1) Exact stage == 2 missing-rank timeout (n_wgs=1, tp_size=4, rank 3 missing)
        _reset(prefill_peers=True, missing_rank=3)
        kfd.dispatch(k_mk, _pack(poll_limit=64, nw=1, tp=4), grid_x=128, block_x=128, lds_bytes=2048)
        to = tuple(int(x) for x in b_to.read_array(np.uint32, 4))
        assert to == (1, 0, 0, 2), f"expected exact stage==2, got {to}"

        # 2) poll_limit == 0 immediate timeout without 4B wraparound (exact stage == 2)
        _reset(prefill_peers=True, missing_rank=3)
        kfd.dispatch(k_mk, _pack(poll_limit=0, nw=1, tp=4), grid_x=128, block_x=128, lds_bytes=2048)
        to = tuple(int(x) for x in b_to.read_array(np.uint32, 4))
        assert to == (1, 0, 0, 2), f"expected zero-limit exact stage==2, got {to}"

        # 3) poll_limit == 0 in multi-WG arrival / broadcast (n_wgs=4, missing WG 3)
        _reset(prefill_peers=True)
        kfd.dispatch(k_mk, _pack(poll_limit=0, nw=4, tp=4), grid_x=3 * 128, block_x=128, lds_bytes=2048)
        to = tuple(int(x) for x in b_to.read_array(np.uint32, 4))
        assert to[0] == 1 and to[3] in (1, 3), f"expected zero-limit stage 1/3, got {to}"

        # 4) Missing WG 3 with bounded poll_limit=64
        _reset(prefill_peers=True)
        kfd.dispatch(k_mk, _pack(poll_limit=64, nw=4, tp=4), grid_x=3 * 128, block_x=128, lds_bytes=2048)
        to = tuple(int(x) for x in b_to.read_array(np.uint32, 4))
        assert to[0] == 1 and to[3] in (1, 3), f"expected stage 1/3, got {to}"

        # 5) NaN base_logits bounds guard -> exact stage == 4 (both n_wgs=1 and n_wgs=4)
        b_logits.write_array(np.full((K, V_local), np.nan, dtype=np.float32))
        for nw in (1, 4):
            _reset(prefill_peers=False)
            arr = np.full(4096 // 4, SENT, dtype=np.uint32)
            for r in range(1, tp_size):
                arr[r * 4 + 0] = np.float32(-np.inf).view(np.uint32)
                arr[r * 4 + 1] = np.uint32(0xFFFFFFFF)
                arr[r * 4 + 2] = np.uint32(1)
                arr[r * 4 + 3] = np.uint32(0)
            b_inboxes[0].write_array(arr)
            kfd.dispatch(k_mk, _pack(poll_limit=64, nw=nw, tp=4), grid_x=nw * 128, block_x=128, lds_bytes=2048)
            to = tuple(int(x) for x in b_to.read_array(np.uint32, 4))
            assert to == (1, 0, 0, 4), f"nw={nw}: expected stage==4 NaN guard, got {to}"

        # 6) Exact multi-WG TP4 normal execution matches CPU reference
        b_logits.write_array(base_logits)
        _reset(prefill_peers=True)
        kfd.dispatch(k_mk, _pack(poll_limit=256, nw=4, tp=4), grid_x=4 * 128, block_x=128, lds_bytes=2048)
        to = tuple(int(x) for x in b_to.read_array(np.uint32, 4))
        assert to[0] == 0, f"unexpected timeout: {to}"

        w1_f = _bf16_to_f32(markov_w1)
        w2_f = _bf16_to_f32(markov_w2)
        hh_f = _bf16_to_f32(head_h)
        cw_f = _bf16_to_f32(conf_w)
        prev = 13
        ref_toks, ref_conf = [], []
        for s in range(K):
            emb = w1_f[prev]
            scores = base_logits[s] + w2_f @ emb
            tok = int(np.argmax(scores))
            ref_toks.append(tok)
            logit = float(np.dot(hh_f[s], cw_f[:H]) + np.dot(emb, cw_f[H:]) + conf_b[0])
            ref_conf.append(1.0 / (1.0 + math.exp(-logit)))
            prev = tok
        got_toks = b_out_toks.read_array(np.uint32, K)
        got_conf = b_out_conf.read_array(np.float32, K)
        assert np.array_equal(got_toks, np.array(ref_toks, dtype=np.uint32))
        np.testing.assert_allclose(got_conf, np.array(ref_conf, dtype=np.float32), atol=1e-4, rtol=1e-4)













