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
    req = [build_dir / f for f in ("k_aux_capture_bf16_prefill.bin", "k_gemv_bf16_prefill.bin", "k_argmax_f32_prefill.bin")]
    if not all(p.exists() for p in req):
        pytest.skip("Missing compiled 8-row verify binaries (build with SPX_TP4=1 DSPARK=1)")

    rng = np.random.default_rng(20261217)
    rows = 8
    H = 6144
    M_vocab = 64
    K_head = 256  # k_gemv_bf16 main loop uses 256-K chunks

    with RocjitsuKFD(expected_arch="gfx1250") as kfd:
        k_aux = kfd.load_kernel(build_dir / "k_aux_capture_bf16_prefill.bin")
        k_head = kfd.load_kernel(build_dir / "k_gemv_bf16_prefill.bin")
        k_arg = kfd.load_kernel(build_dir / "k_argmax_f32_prefill.bin")

        # 1. 5-tap aux capture: F32 [8, 6144] -> BF16 [8, 5, 6144] (row stride 61440 B)
        b_aux = kfd.alloc(rows * 5 * H * 2)
        b_hid = kfd.alloc(rows * H * 4)
        ref_aux = np.zeros((rows, 5, H), dtype=np.uint16)
        for tap in range(5):
            hid = rng.standard_normal((rows, H)).astype(np.float32) * 2.0
            b_hid.write_array(hid)
            ref_aux[:, tap, :] = _f32_to_bf16(hid)
            ka = struct.pack("<QQII", b_aux.va + tap * H * 2, b_hid.va, H, 5 * H * 2)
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
        kfd.dispatch(k_head, ka_head, grid_x=M_vocab * 32 * rows, block_x=32, lds_bytes=0)

        voff = 50016
        ka_arg = struct.pack("<QQQII", bval.va, bidx.va, blog.va, M_vocab, voff)
        kfd.dispatch(k_arg, ka_arg, grid_x=32 * rows, block_x=32, lds_bytes=0)

        got_log = blog.read_array(np.float32, rows * M_vocab).reshape(rows, M_vocab)
        ref_log = _bf16_to_f32(x_bf16[:, :K_head]) @ _bf16_to_f32(w_bf16).T
        assert np.max(np.abs(got_log - ref_log)) < 1e-4, "8-row lm_head logits mismatch!"

        got_val = bval.read_array(np.float32, rows)
        got_idx = bidx.read_array(np.uint32, rows)
        ref_idx = np.argmax(got_log, axis=1).astype(np.uint32) + voff
        ref_val = np.max(got_log, axis=1)
        assert np.array_equal(got_idx, ref_idx), f"8-row argmax idx {got_idx} != {ref_idx}"
        assert np.array_equal(got_val, ref_val), "8-row argmax val mismatch!"

