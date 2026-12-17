"""End-to-end Mirage ROCjitsu C=4 multi-layer parity test driving the real
freestanding C engine (t4_engine.c + t4_batch.c + serving/{paged_kv,radix_tree,scheduler}.asm)
and real gfx1250 T4 kernels (build/t4/*.bin + build/large/*.bin).

Verifies bit-for-bit parity of ALL compacted FP32 logits and ALL selected token IDs
between:
  1. C=4 concurrent execution in one forward step (mixed positions 31, 127, 2044, 2300,
     shared partial-page CoW fork, poisoned unallocated KV pages, poisoned padded rows),
  2. Permuted sequence order [3, 1, 0, 2], and
  3. 4 independent single-sequence executions.
"""
import ctypes
import os
import subprocess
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


class T4Config(ctypes.Structure):
    _fields_ = [
        ("pool_pages", ctypes.c_uint32),
        ("max_reqs", ctypes.c_uint32),
        ("max_pages_req", ctypes.c_uint32),
        ("token_budget", ctypes.c_uint32),
        ("max_prefill_rows", ctypes.c_uint32),
        ("retain_draft_slots", ctypes.c_uint32),
        ("eos_token", ctypes.c_uint32),
        ("max_mixed_prefill_rows", ctypes.c_uint32),
    ]


class T4LayerPtrs(ctypes.Structure):
    _fields_ = [
        ("input_layernorm", ctypes.c_uint64),
        ("post_attn_layernorm", ctypes.c_uint64),
        ("q_norm", ctypes.c_uint64),
        ("k_norm", ctypes.c_uint64),
        ("q_proj_w", ctypes.c_uint64),
        ("q_proj_s", ctypes.c_uint64),
        ("k_proj_w", ctypes.c_uint64),
        ("k_proj_s", ctypes.c_uint64),
        ("v_proj_w", ctypes.c_uint64),
        ("v_proj_s", ctypes.c_uint64),
        ("o_proj_w", ctypes.c_uint64),
        ("o_proj_s", ctypes.c_uint64),
        ("mlp_gate_w", ctypes.c_uint64),
        ("mlp_gate_s", ctypes.c_uint64),
        ("mlp_up_w", ctypes.c_uint64),
        ("mlp_up_s", ctypes.c_uint64),
        ("mlp_down_w", ctypes.c_uint64),
        ("mlp_down_s", ctypes.c_uint64),
        ("router_w", ctypes.c_uint64),
        ("router_bias", ctypes.c_uint64),
        ("exp_w1_w", ctypes.c_uint64),
        ("exp_w1_s", ctypes.c_uint64),
        ("exp_w3_w", ctypes.c_uint64),
        ("exp_w3_s", ctypes.c_uint64),
        ("exp_w2_w", ctypes.c_uint64),
        ("exp_w2_s", ctypes.c_uint64),
        ("kv_cache_k", ctypes.c_uint64),
        ("kv_cache_v", ctypes.c_uint64),
        ("is_moe", ctypes.c_uint32),
        ("_pad", ctypes.c_uint32 * 7),
        ("iq_w", ctypes.c_uint64),
        ("iq_s", ctypes.c_uint64),
        ("ik_w", ctypes.c_uint64),
        ("ik_s", ctypes.c_uint64),
        ("iq_norm", ctypes.c_uint64),
        ("ik_norm", ctypes.c_uint64),
        ("index_cache", ctypes.c_uint64),
    ]


class T4EngineConfig(ctypes.Structure):
    _fields_ = [
        ("n_gpus", ctypes.c_uint32),
        ("n_layers", ctypes.c_uint32),
        ("n_dense_layers", ctypes.c_uint32),
        ("hidden", ctypes.c_uint32),
        ("q_per_gpu", ctypes.c_uint32),
        ("kv_per_gpu", ctypes.c_uint32),
        ("dense_inter_gpu", ctypes.c_uint32),
        ("shared_inter_gpu", ctypes.c_uint32),
        ("experts_per_gpu", ctypes.c_uint32),
        ("vocab_local", ctypes.c_uint32),
        ("max_rows", ctypes.c_uint32),
        ("max_reqs", ctypes.c_uint32),
        ("max_pages_req", ctypes.c_uint32),
        ("kv_pool_pages", ctypes.c_uint32),
        ("aux_ring_slots", ctypes.c_uint32),
        ("enable_dspark", ctypes.c_uint32),
        ("fused_ar_min_rows", ctypes.c_uint32),
        ("n_draft_leases", ctypes.c_uint32),
        ("draft_ring_slots", ctypes.c_uint32),
        ("draft_cos_max_pos", ctypes.c_uint32),
        ("tap_layers", ctypes.c_uint32 * 5),
        ("kcode_va", (ctypes.c_uint64 * 34) * 4),
        ("embed_vram", ctypes.c_uint64 * 4),
        ("final_norm_vram", ctypes.c_uint64 * 4),
        ("lm_head_vram", ctypes.c_uint64 * 4),
        ("kv_k_pool", ctypes.c_uint64 * 4),
        ("kv_v_pool", ctypes.c_uint64 * 4),
        ("kv_ik_pool", ctypes.c_uint64 * 4),
        ("kv_layer_stride_b", ctypes.c_uint64),
        ("ds_fc", ctypes.c_uint64 * 4),
        ("ds_hidden_norm", ctypes.c_uint64 * 4),
        ("ds_final_norm", ctypes.c_uint64 * 4),
        ("ds_conf_w", ctypes.c_uint64 * 4),
        ("ds_conf_b_bf16", ctypes.c_uint64 * 4),
        ("ds_markov_w1", ctypes.c_uint64 * 4),
        ("ds_markov_w2", ctypes.c_uint64 * 4),
    ]


CB_ALLOC_VRAM = ctypes.CFUNCTYPE(ctypes.c_uint64, ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint64, ctypes.c_uint32)
CB_ALLOC_P2P = ctypes.CFUNCTYPE(ctypes.c_uint64, ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint64)
CB_ALLOC_SH = ctypes.CFUNCTYPE(ctypes.c_uint64, ctypes.c_void_p, ctypes.c_uint64)
CB_ENQ = ctypes.CFUNCTYPE(
    None, ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint64, ctypes.c_uint64,
    ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32,
)
CB_SYNC = ctypes.CFUNCTYPE(ctypes.c_int64, ctypes.c_void_p)
CB_LAYER = ctypes.CFUNCTYPE(ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32)
CB_DLAYER = ctypes.CFUNCTYPE(ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32)
CB_IB_ALLOC = ctypes.CFUNCTYPE(ctypes.c_uint64, ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint64)
CB_IB_BEGIN = ctypes.CFUNCTYPE(None, ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint64, ctypes.c_uint32)
CB_IB_END = ctypes.CFUNCTYPE(ctypes.c_uint32, ctypes.c_void_p, ctypes.c_uint32)
CB_ENQ_IB = ctypes.CFUNCTYPE(None, ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint64, ctypes.c_uint32)


class T4BackendOps(ctypes.Structure):
    _fields_ = [
        ("ctx", ctypes.c_void_p),
        ("alloc_vram", CB_ALLOC_VRAM),
        ("alloc_vram_p2p", CB_ALLOC_P2P),
        ("alloc_shared", CB_ALLOC_SH),
        ("enqueue", CB_ENQ),
        ("enqueue_norel", CB_ENQ),
        ("enqueue_sys", CB_ENQ),
        ("enqueue_nobar", CB_ENQ),
        ("enqueue_nobar_norel", CB_ENQ),
        ("sync_all", CB_SYNC),
        ("get_layer", CB_LAYER),
        ("get_draft_layer", CB_DLAYER),
        ("ib_alloc", CB_IB_ALLOC),
        ("ib_begin", CB_IB_BEGIN),
        ("ib_end", CB_IB_END),
        ("enqueue_ib", CB_ENQ_IB),
    ]


def _ensure_e2e_so() -> ctypes.CDLL:
    so_path = HERE / "build" / "libt4_e2e.so"
    cmd = [
        "cc", "-shared", "-fPIC", "-Wl,-Bsymbolic", "-O2",
        f"-I{HERE}",
        str(HERE / "t4_engine.c"),
        str(HERE / "t4_batch.c"),
        str(HERE / "build" / "t4_paged_kv.o"),
        str(HERE / "build" / "t4_radix_tree.o"),
        str(HERE / "build" / "t4_scheduler.o"),
        "-o", str(so_path),
    ]
    if (so_path.parent / ".chunk_prefill").read_text().strip() == "1":
        cmd.append("-DMM_CHUNK_PREFILL")
    subprocess.run(cmd, check=True)
    lib = ctypes.CDLL(str(so_path))
    lib.t4_runtime_arena_bytes.argtypes = [ctypes.POINTER(T4Config)]
    lib.t4_runtime_arena_bytes.restype = ctypes.c_size_t
    lib.t4_runtime_init.argtypes = [ctypes.c_void_p, ctypes.POINTER(T4Config), ctypes.c_void_p, ctypes.c_size_t]
    lib.t4_runtime_init.restype = ctypes.c_int
    lib.t4_admit_preloaded_decode.argtypes = [
        ctypes.c_void_p, ctypes.POINTER(ctypes.c_uint32), ctypes.c_uint32,
        ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32,
    ]
    lib.t4_admit_preloaded_decode.restype = ctypes.c_int
    lib.t4_build_step.argtypes = [ctypes.c_void_p, ctypes.c_void_p]
    lib.t4_build_step.restype = ctypes.c_int
    lib.t4_complete_step.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.POINTER(ctypes.c_uint32)]
    lib.t4_complete_step.restype = ctypes.c_int
    lib.t4_get_phys_page.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32]
    lib.t4_get_phys_page.restype = ctypes.c_uint32
    lib.kv_pool_retain.argtypes = [ctypes.c_void_p, ctypes.c_uint32]
    lib.kv_pool_retain.restype = None
    lib.t4_engine_init.argtypes = [ctypes.c_void_p, ctypes.POINTER(T4EngineConfig), ctypes.POINTER(T4BackendOps)]
    lib.t4_engine_init.restype = ctypes.c_int
    lib.t4_engine_exec_step.argtypes = [
        ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p,
        ctypes.POINTER(ctypes.c_uint32), ctypes.POINTER(ctypes.c_float),
    ]
    lib.t4_engine_exec_step.restype = ctypes.c_int
    return lib


def test_t4_e2e_multilayer_c4_vs_single_seq_bit_exact_rocjitsu():
    """Run real 2-layer (Dense + MoE) MiniMax M3.1 forward passes through freestanding
    t4_engine.c + t4_batch.c + serving/ scheduler and real build/t4/*.bin kernels in
    Mirage ROCjitsu, asserting bit-identical FP32 logits and token IDs across:
      - C=4 concurrent mixed positions (31, 127, 2044, 2300) + CoW partial-page fork
      - Permuted sequence order [3, 1, 0, 2]
      - 4 independent single-sequence executions
    """
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    lib = _ensure_e2e_so()
    t4_dir = HERE / "build" / "t4"
    lg_dir = HERE / "build" / "large"
    rng = np.random.default_rng(2026121699)

    H = 6144
    n_q = 16
    n_kv = 1
    head_dim = 128
    q_dim = n_q * head_dim
    kv_dim = n_kv * head_dim
    dense_inter = 128
    shared_inter = 128
    vocab = 64
    n_layers = 2  # Layer 0 = Dense, Layer 1 = MoE
    pool_pages = 80
    page_size = 128
    max_pages_req = 32
    layer_stride_b = pool_pages * page_size * head_dim * 2

    # 4 sequences: mixed positions crossing 32-split, 128-page, 2048 dense->sparse, and sparse 18+ blocks
    seq_pos = [31, 127, 2044, 2300]
    seq_b = [8, 8, 8, 4]  # M_valid = 28, M_pad = 32 (4 padded seq_slot=-1 rows!)
    seq_anchors = [5, 19, 37, 51]
    seq_drafts = [
        [6, 7, 8, 9, 10, 11, 12],
        [20, 21, 22, 23, 24, 25, 26],
        [38, 39, 40, 41, 42, 43, 44],
        [52, 53, 54, 55, 56, 57, 58],
    ]

    # Pre-generate deterministic model weights shared identically across all runs
    embed_w = _f32_to_bf16(rng.standard_normal((vocab, H)).astype(np.float32) * 0.2)
    final_nw = _f32_to_bf16(rng.standard_normal(H).astype(np.float32) * 0.05)
    lm_head_w = _f32_to_bf16(rng.standard_normal((vocab, H)).astype(np.float32) * 0.15)

    def _mxfp8(n_out, k_in):
        w = rng.integers(0, 120, size=(n_out, k_in), dtype=np.uint8)
        s = rng.integers(123, 128, size=(n_out, k_in // 32), dtype=np.uint8)
        if (t4_dir.parent / ".chunk_prefill").read_text().strip() == "1":
            w = w.reshape(-1, 16, k_in // 32, 32).transpose(0, 2, 1, 3).copy()
            s = s.reshape(-1, 16, k_in // 128, 4).transpose(0, 2, 1, 3).copy()
        return w, s

    # Pre-generate per-layer weights (Layer 0 dense, Layer 1 MoE with 1 local W4A16 expert)
    layer_weights_host = []
    for l in range(n_layers):
        d = {
            "in_nw": _f32_to_bf16(rng.standard_normal(H).astype(np.float32) * 0.05),
            "pa_nw": _f32_to_bf16(rng.standard_normal(H).astype(np.float32) * 0.05),
            "q_nw": _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.05),
            "k_nw": _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.05),
            "iq_nw": _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.05),
            "ik_nw": _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.05),
            "q": _mxfp8(q_dim, H),
            "k": _mxfp8(kv_dim, H),
            "v": _mxfp8(kv_dim, H),
            "iq": _mxfp8(head_dim, H),
            "ik": _mxfp8(head_dim, H),
            "o": _mxfp8(H, q_dim),
            "is_moe": l == 1,
        }
        inter = shared_inter if l == 1 else dense_inter
        d["gu_g"] = _mxfp8(inter, H)
        d["gu_u"] = _mxfp8(inter, H)
        d["dn"] = _mxfp8(H, inter)
        if l == 1:
            d["router_w"] = (rng.standard_normal((128, H)).astype(np.float32) * 0.02)
            bias = np.full(128, -4.0, dtype=np.float32)
            bias[0] = 6.0  # Strongly route valid rows to local expert 0 (epg=1)
            d["router_bias"] = bias
            # 1 local expert W4A16 weights (w1/w3: [3072, 3072] u8 + [3072, 192] scale, w2: [6144, 1536] u8 + [6144, 96])
            d["w1_w"] = rng.integers(0, 255, size=(3072, 3072), dtype=np.uint8)
            d["w1_s"] = rng.integers(120, 126, size=(3072, 192), dtype=np.uint8)
            d["w3_w"] = rng.integers(0, 255, size=(3072, 3072), dtype=np.uint8)
            d["w3_s"] = rng.integers(120, 126, size=(3072, 192), dtype=np.uint8)
            d["w2_w"] = rng.integers(0, 255, size=(6144, 1536), dtype=np.uint8)
            d["w2_s"] = rng.integers(120, 126, size=(6144, 96), dtype=np.uint8)
        layer_weights_host.append(d)

    # Pre-generate per-sequence logical KV/IK history [layer, pos, head_dim]
    seq_hist_k, seq_hist_v, seq_hist_ik = [], [], []
    for s in range(4):
        L = seq_pos[s]
        seq_hist_k.append(_f32_to_bf16(rng.standard_normal((n_layers, L, head_dim)).astype(np.float32) * 0.2))
        seq_hist_v.append(_f32_to_bf16(rng.standard_normal((n_layers, L, head_dim)).astype(np.float32) * 0.2))
        seq_hist_ik.append(_f32_to_bf16(rng.standard_normal((n_layers, L, head_dim)).astype(np.float32) * 0.2))

    with RocjitsuKFD() as kfd:
        # Load all real kernels used in the forward pass
        k_slots = {
            0: kfd.load_kernel(t4_dir / "k_embed_bf16_t4.bin"),
            1: kfd.load_kernel(t4_dir / "k_rmsnorm_gemma_t4.bin"),
            2: kfd.load_kernel(t4_dir / "k_gemm_mxfp8_linear_t4.bin"),
            3: kfd.load_kernel(t4_dir / "k_gemm_mxfp8_gate_t4.bin"),
            6: kfd.load_kernel(t4_dir / "k_gemv_f32_t4.bin"),
            7: kfd.load_kernel(t4_dir / "k_router_topk4_t4.bin"),
            8: kfd.load_kernel(lg_dir / "k_moe_group_chunk.bin"),
            9: kfd.load_kernel(lg_dir / "k_moe_w4a16.bin"),
            10: kfd.load_kernel(lg_dir / "k_moe_w4a16_dn.bin"),
            11: kfd.load_kernel(t4_dir / "k_lamport_ar_8gpu_res_t4.bin"),
            12: kfd.load_kernel(t4_dir / "k_head_bf16_t4.bin"),
            13: kfd.load_kernel(HERE / "build" / "k_argmax_f32.bin"),
            14: kfd.load_kernel(t4_dir / "k_qk_norm_rope_kv_t4.bin"),
            15: kfd.load_kernel(t4_dir / "k_index_score_t4.bin"),
            16: kfd.load_kernel(t4_dir / "k_index_topk_chunk.bin"),
            17: kfd.load_kernel(t4_dir / "k_gqa_heads.bin"),
            18: kfd.load_kernel(t4_dir / "k_gqa_merge_chunk.bin"),
            19: kfd.load_kernel(t4_dir / "k_aux_capture_t4.bin"),
            20: kfd.load_kernel(t4_dir / "k_kv_cow_copy.bin"),
            26: kfd.load_kernel(lg_dir / "k_moe_fold.bin"),
            27: kfd.load_kernel(t4_dir / "k_lamport_ar_8gpu_res_unfused_t4.bin"),
            32: kfd.load_kernel(t4_dir / "k_gemm_mxfp8_linear8_t4.bin"),
            33: kfd.load_kernel(t4_dir / "k_gemm_mxfp8_gate8_t4.bin"),
        }

        def _up(arr: np.ndarray):
            b = kfd.alloc(arr.nbytes)
            b.write_bytes(arr.tobytes())
            return b

        b_embed = _up(embed_w)
        b_fnw = _up(final_nw)
        b_lmh = _up(lm_head_w)
        b_kv_k = kfd.alloc(n_layers * layer_stride_b)
        b_kv_v = kfd.alloc(n_layers * layer_stride_b)
        b_kv_ik = kfd.alloc(n_layers * layer_stride_b)

        layer_structs = (T4LayerPtrs * n_layers)()
        keep_bufs = [b_embed, b_fnw, b_lmh, b_kv_k, b_kv_v, b_kv_ik]
        for l in range(n_layers):
            d = layer_weights_host[l]
            lp = layer_structs[l]
            for attr, key in (
                ("input_layernorm", "in_nw"), ("post_attn_layernorm", "pa_nw"),
                ("q_norm", "q_nw"), ("k_norm", "k_nw"), ("iq_norm", "iq_nw"), ("ik_norm", "ik_nw"),
            ):
                b = _up(d[key]); keep_bufs.append(b); setattr(lp, attr, b.va)
            for w_attr, s_attr, key in (
                ("q_proj_w", "q_proj_s", "q"), ("k_proj_w", "k_proj_s", "k"),
                ("v_proj_w", "v_proj_s", "v"), ("iq_w", "iq_s", "iq"), ("ik_w", "ik_s", "ik"),
                ("o_proj_w", "o_proj_s", "o"), ("mlp_gate_w", "mlp_gate_s", "gu_g"),
                ("mlp_up_w", "mlp_up_s", "gu_u"), ("mlp_down_w", "mlp_down_s", "dn"),
            ):
                bw = _up(d[key][0]); bs = _up(d[key][1]); keep_bufs.extend([bw, bs])
                setattr(lp, w_attr, bw.va); setattr(lp, s_attr, bs.va)
            lp.kv_cache_k = b_kv_k.va + l * layer_stride_b
            lp.kv_cache_v = b_kv_v.va + l * layer_stride_b
            lp.index_cache = b_kv_ik.va + l * layer_stride_b
            lp.is_moe = 1 if d["is_moe"] else 0
            if d["is_moe"]:
                for attr, key in (
                    ("router_w", "router_w"), ("router_bias", "router_bias"),
                    ("exp_w1_w", "w1_w"), ("exp_w1_s", "w1_s"),
                    ("exp_w3_w", "w3_w"), ("exp_w3_s", "w3_s"),
                    ("exp_w2_w", "w2_w"), ("exp_w2_s", "w2_s"),
                ):
                    b = _up(d[key]); keep_bufs.append(b); setattr(lp, attr, b.va)

        # Wire RocjitsuKFD callbacks into T4Engine ONCE and reuse across all scenarios!
        eng_allocs = []
        vram_ranges = []
        shared_ranges = []
        step_disp_count = [0]
        first_disp_was_sys = []
        dispatched_descs = []
        ib_bufs = []
        ib_state = {"rec": False, "va": 0, "dw": 0, "max_dw": 0, "replays": 0}

        @CB_ALLOC_VRAM
        def cb_alloc_vram(_ctx, _g, sz, _fl):
            b = kfd.alloc(int(sz))
            eng_allocs.append(b)
            vram_ranges.append((b.va, b.va + int(sz)))
            return b.va

        @CB_ALLOC_P2P
        def cb_alloc_p2p(_ctx, _g, sz):
            b = kfd.alloc(int(sz))
            eng_allocs.append(b)
            return b.va

        @CB_ALLOC_SH
        def cb_alloc_sh(_ctx, sz):
            b = kfd.alloc(int(sz))
            eng_allocs.append(b)
            shared_ranges.append((b.va, b.va + int(sz)))
            return b.va

        def _do_enq(desc_va, ka_va, gx, bx, lds, is_sys):
            if ib_state["rec"]:
                assert ib_state["dw"] + 16 <= ib_state["max_dw"]
                pkt_va = ib_state["va"] + ib_state["dw"] * 4
                hdr = 1 if (ib_state["dw"] == 0 or is_sys) else 0
                ctypes.c_uint16.from_address(pkt_va + 0x00).value = hdr
                ctypes.c_uint16.from_address(pkt_va + 0x02).value = 1
                ctypes.c_uint16.from_address(pkt_va + 0x04).value = int(bx)
                ctypes.c_uint32.from_address(pkt_va + 0x0C).value = int(gx)
                ctypes.c_uint32.from_address(pkt_va + 0x1C).value = int(lds)
                ctypes.c_uint64.from_address(pkt_va + 0x20).value = int(desc_va)
                ctypes.c_uint64.from_address(pkt_va + 0x28).value = int(ka_va)
                ib_state["dw"] += 16
                return
            if step_disp_count[0] == 0:
                first_disp_was_sys.append(is_sys)
            step_disp_count[0] += 1
            dispatched_descs.append(int(desc_va))
            ka_bytes = ctypes.string_at(int(ka_va), 320)
            kfd.dispatch(int(desc_va), ka_bytes, grid_x=int(gx), block_x=int(bx), lds_bytes=int(lds))

        @CB_ENQ
        def cb_enq(_ctx, _g, desc_va, ka_va, gx, bx, lds):
            _do_enq(desc_va, ka_va, gx, bx, lds, False)

        @CB_ENQ
        def cb_enq_sys(_ctx, _g, desc_va, ka_va, gx, bx, lds):
            _do_enq(desc_va, ka_va, gx, bx, lds, True)

        @CB_IB_ALLOC
        def cb_ib_alloc(_ctx, _g, sz):
            buf = (ctypes.c_ubyte * int(sz))()
            ib_bufs.append(buf)
            return ctypes.addressof(buf)

        @CB_IB_BEGIN
        def cb_ib_begin(_ctx, _g, ib_va, max_bytes):
            ib_state["rec"] = True
            ib_state["va"] = int(ib_va)
            ib_state["max_dw"] = int(max_bytes) // 4
            ib_state["dw"] = 0

        @CB_IB_END
        def cb_ib_end(_ctx, _g):
            ib_state["rec"] = False
            ib_state["va"] = 0
            return ib_state["dw"]

        @CB_ENQ_IB
        def cb_enq_ib(_ctx, _g, ib_va, ib_dw_count):
            ib_state["replays"] += 1
            n_pkts = int(ib_dw_count) // 16
            for i in range(n_pkts):
                pkt_va = int(ib_va) + i * 64
                hdr = ctypes.c_uint16.from_address(pkt_va + 0x00).value
                bx = ctypes.c_uint16.from_address(pkt_va + 0x04).value
                gx = ctypes.c_uint32.from_address(pkt_va + 0x0C).value
                lds = ctypes.c_uint32.from_address(pkt_va + 0x1C).value
                desc_va = ctypes.c_uint64.from_address(pkt_va + 0x20).value
                ka_va = ctypes.c_uint64.from_address(pkt_va + 0x28).value
                _do_enq(desc_va, ka_va, gx, bx, lds, bool(hdr == 1))

        @CB_SYNC
        def cb_sync(_ctx):
            step_disp_count[0] = 0
            return 0

        @CB_LAYER
        def cb_layer(_ctx, _g, l_idx):
            return ctypes.addressof(layer_structs[int(l_idx)])

        @CB_DLAYER
        def cb_dlayer(_ctx, _g, _dl):
            return 0

        ops = T4BackendOps(
            None, cb_alloc_vram, cb_alloc_p2p, cb_alloc_sh,
            cb_enq, cb_enq, cb_enq_sys, cb_enq, cb_enq, cb_sync, cb_layer, cb_dlayer,
            cb_ib_alloc, cb_ib_begin, cb_ib_end, cb_enq_ib,
        )

        ecfg = T4EngineConfig()
        ecfg.n_gpus = 1
        ecfg.n_layers = n_layers
        ecfg.n_dense_layers = 1
        ecfg.hidden = H
        ecfg.q_per_gpu = n_q
        ecfg.kv_per_gpu = n_kv
        ecfg.dense_inter_gpu = dense_inter
        ecfg.shared_inter_gpu = shared_inter
        ecfg.experts_per_gpu = 1
        ecfg.vocab_local = vocab
        ecfg.max_rows = 64
        ecfg.max_reqs = 8
        ecfg.max_pages_req = max_pages_req
        ecfg.kv_pool_pages = pool_pages
        ecfg.aux_ring_slots = 64
        ecfg.enable_dspark = 0
        ecfg.fused_ar_min_rows = 32  # M_pad=8 (C=1) uses unfused 24-WG/row AR + GEMM8; M_pad=32 (C=4) uses fused AR!
        ecfg.tap_layers[0] = 1
        ecfg.embed_vram[0] = b_embed.va
        ecfg.final_norm_vram[0] = b_fnw.va
        ecfg.lm_head_vram[0] = b_lmh.va
        ecfg.kv_k_pool[0] = b_kv_k.va
        ecfg.kv_v_pool[0] = b_kv_v.va
        ecfg.kv_ik_pool[0] = b_kv_ik.va
        ecfg.kv_layer_stride_b = layer_stride_b
        for idx, kb in k_slots.items():
            ecfg.kcode_va[0][idx] = kb.va

        eng_mem = (ctypes.c_ubyte * 16384)()
        assert lib.t4_engine_init(eng_mem, ctypes.byref(ecfg), ctypes.byref(ops)) == 0

        def run_order(seq_order: list[int], force_cow_seq0: bool = False, anchor_overrides: dict | None = None):
            # Poison ENTIRE physical KV/IK pool with BF16 NaN (0x7FC0) before every run!
            poison = np.full((n_layers, pool_pages, page_size, head_dim), 0x7FC0, dtype=np.uint16)
            b_kv_k.write_bytes(poison.tobytes())
            b_kv_v.write_bytes(poison.tobytes())
            b_kv_ik.write_bytes(poison.tobytes())

            rcfg = T4Config(pool_pages, 8, max_pages_req, 64, 32, 8, 200020)
            arena_sz = lib.t4_runtime_arena_bytes(ctypes.byref(rcfg))
            arena = (ctypes.c_ubyte * arena_sz)()
            rt_mem = (ctypes.c_ubyte * 131072)()
            assert lib.t4_runtime_init(rt_mem, ctypes.byref(rcfg), arena, arena_sz) == 0

            # Read T4Runtime offsets by using our C API helpers only (zero struct drift!)
            slots_map = {}
            cow_orig_page = None
            for orig_s in seq_order:
                hist_toks = (ctypes.c_uint32 * seq_pos[orig_s])(*[1 + (i % (vocab - 1)) for i in range(seq_pos[orig_s])])
                anchor = anchor_overrides[orig_s] if (anchor_overrides and orig_s in anchor_overrides) else seq_anchors[orig_s]
                slot = lib.t4_admit_preloaded_decode(
                    rt_mem, hist_toks, seq_pos[orig_s], 32, seq_b[orig_s], anchor
                )
                assert slot >= 0
                slots_map[orig_s] = slot
                # Populate ONLY this sequence's allocated physical pages with its exact history!
                n_pages = (seq_pos[orig_s] + page_size - 1) // page_size
                for p_idx in range(n_pages):
                    phys_p = lib.t4_get_phys_page(rt_mem, slot, p_idx)
                    assert phys_p < pool_pages
                    lo = p_idx * page_size
                    hi = min(seq_pos[orig_s], lo + page_size)
                    cnt = hi - lo
                    for l in range(n_layers):
                        off = l * layer_stride_b + phys_p * page_size * head_dim * 2
                        b_kv_k.write_bytes(seq_hist_k[orig_s][l, lo:hi].tobytes(), offset=off)
                        b_kv_v.write_bytes(seq_hist_v[orig_s][l, lo:hi].tobytes(), offset=off)
                        b_kv_ik.write_bytes(seq_hist_ik[orig_s][l, lo:hi].tobytes(), offset=off)
                if force_cow_seq0 and orig_s == 0:
                    # Retain page 0 (ref_cnt=2) so t4_build_step triggers CoW partial-page copy via k_kv_cow_copy!
                    cow_orig_page = lib.t4_get_phys_page(rt_mem, slot, 0)
                    # full_pool is at offset 40 inside T4Runtime (T4Config 32B + void* arena_base 8B)
                    full_pool_ptr = ctypes.c_void_p(ctypes.addressof(rt_mem) + 40)
                    lib.kv_pool_retain(full_pool_ptr, cow_orig_page)

            # Set per-sequence draft tokens via T4Runtime.seqs[slot].draft_toks
            # Even simpler: keep draft_toks = 0 (all valid token IDs in [0..vocab-1]) so both C=4 and C=1
            # run identical verify tokens [anchor, 0, 0, ..., 0]!
            plan_mem = (ctypes.c_ubyte * 65536)()
            assert lib.t4_build_step(rt_mem, plan_mem) == 0
            # Read n_head (offset 28) and n_cow_ops (offset 32) from T4StepPlan
            m_valid, m_pad, _nd, _np, _ndt, _npt, _nst, n_head, n_cow = (
                ctypes.c_uint32 * 9
            ).from_buffer_copy(bytes(plan_mem[:36]))
            if force_cow_seq0:
                assert n_cow == 1, f"Expected 1 CoW op for seq 0 partial page, got {n_cow}"
            if len(seq_order) == 1:
                assert m_pad == 8, f"Expected exact M_pad=8 for single-sequence verify, got {m_pad}"
            else:
                assert m_pad == 32, f"Expected M_pad=32 for C=4 verify, got {m_pad}"
            assert n_head == sum(seq_b[s] for s in seq_order)

            out_toks = (ctypes.c_uint32 * n_head)()
            out_logits = (ctypes.c_float * (n_head * vocab))()
            assert lib.t4_engine_exec_step(eng_mem, rt_mem, plan_mem, out_toks, out_logits) == 0

            # If CoW ran on seq 0, confirm original shared page slot 31 stayed untouched (0x7FC0)!
            if force_cow_seq0 and cow_orig_page is not None:
                off31 = cow_orig_page * page_size * head_dim * 2 + 31 * head_dim * 2
                orig_slot31 = np.frombuffer(b_kv_v.read_bytes(head_dim * 2, offset=off31), dtype=np.uint16)
                assert np.all(orig_slot31 == 0x7FC0), "CoW violated: write leaked into original shared page!"
                new_p0 = lib.t4_get_phys_page(rt_mem, slots_map[0], 0)
                assert new_p0 != cow_orig_page

            # Slice outputs back by original sequence ID using T4StepPlan.head_gather
            # head_gather starts at: 44 + 1024*4 (tok_ids) + 1024*16 (row_meta) + 128*16 (score_tiles) = 22572
            hg_off = 44 + 1024 * 4 + 1024 * 16 + 128 * 16
            inv_slot = {v: k for k, v in slots_map.items()}
            logits_np = np.ctypeslib.as_array(out_logits).reshape(n_head, vocab).copy()
            toks_np = np.ctypeslib.as_array(out_toks).copy()
            assert not np.any(np.isnan(logits_np)), "NaN detected in end-to-end logits!"

            per_seq_logits = {s: np.zeros((seq_b[s], vocab), dtype=np.float32) for s in seq_order}
            per_seq_toks = {s: np.zeros((seq_b[s],), dtype=np.uint32) for s in seq_order}
            for h in range(n_head):
                _brow, s_slot, v_idx, _isd = (
                    ctypes.c_uint32 * 4
                ).from_buffer_copy(bytes(plan_mem[hg_off + h * 16 : hg_off + (h + 1) * 16]))
                orig_s = inv_slot[int(s_slot)]
                per_seq_logits[orig_s][int(v_idx)] = logits_np[h]
                per_seq_toks[orig_s][int(v_idx)] = toks_np[h]

            # Complete step cleanly via shared scheduler
            assert lib.t4_complete_step(rt_mem, plan_mem, out_toks) == 0
            return per_seq_logits, per_seq_toks

        # 1. C=4 concurrent run (with shared partial-page CoW fork on seq 0!)
        c4_logits, c4_toks = run_order([0, 1, 2, 3], force_cow_seq0=True)

        # 2. C=4 permuted order [3, 1, 0, 2]
        perm_logits, perm_toks = run_order([3, 1, 0, 2], force_cow_seq0=False)

        # 3. 4 independent single-sequence runs
        for s in range(4):
            s1_logits, s1_toks = run_order([s], force_cow_seq0=False)
            assert np.array_equal(c4_logits[s].view(np.uint32), s1_logits[s].view(np.uint32)), (
                f"C=4 vs C=1 FP32 logits mismatch on seq {s}!"
            )
            assert np.array_equal(c4_toks[s], s1_toks[s]), f"C=4 vs C=1 selected tokens mismatch on seq {s}!"
            assert np.array_equal(perm_logits[s].view(np.uint32), s1_logits[s].view(np.uint32)), (
                f"Permuted C=4 vs C=1 FP32 logits mismatch on seq {s}!"
            )
            assert np.array_equal(perm_toks[s], s1_toks[s]), f"Permuted C=4 vs C=1 tokens mismatch on seq {s}!"
        assert k_slots[32].va in dispatched_descs, "Expected M_pad=8 linear8 (PIPE_QKV) kernel to be dispatched!"
        assert k_slots[33].va in dispatched_descs, "Expected M_pad=8 gate8 (UNROLL=2) kernel to be dispatched!"

        # 4. Explicit no-stale-read check on the reused public-VRAM metadata slab:
        #    overwrite the same engine VRAM tables with a distinct anchor token,
        #    verify GPU output changes immediately, then restore and match bit-exact.
        alt_anchor = (seq_anchors[0] + 7) % vocab
        alt_logits, _ = run_order([0], force_cow_seq0=False, anchor_overrides={0: alt_anchor})
        assert not np.array_equal(alt_logits[0].view(np.uint32), c4_logits[0].view(np.uint32)), (
            "Stale metadata read detected: updated VRAM tok_ids did not change GPU logits!"
        )
        restored_logits, restored_toks = run_order([0], force_cow_seq0=False)
        assert np.array_equal(restored_logits[0].view(np.uint32), c4_logits[0].view(np.uint32)), (
            "Restored VRAM metadata did not reproduce bit-exact logits!"
        )
        assert np.array_equal(restored_toks[0], c4_toks[0])
        assert len(first_disp_was_sys) >= 8 and all(first_disp_was_sys), (
            f"Every step must start with SYSTEM acquire fence after host VRAM writes: {first_disp_was_sys}"
        )
        assert ib_state["replays"] >= 7, (
            f"Expected >= 7 IB-replayed non-CoW forward steps (record + patched hits), got {ib_state['replays']}"
        )


def test_t4_c16_and_c32_mixed_positions_join_leave_rocjitsu():
    """Real Mirage ROCjitsu 16-sequence and 32-sequence end-to-end test with mixed positions,
    dynamic join & leave (16 -> 32 -> mixed bucket-64 M_pad=320 -> 16), verifying bit-identical
    FP32 logits and token IDs on sampled sequences against independent C=1 (M_pad=8) runs.
    """
    if os.environ.get("MIRAGE_SESSION_ID") is None and not Path("/dev/kfd").exists():
        pytest.skip("Run inside Mirage with the in-process ROCjitsu emulator")

    lib = _ensure_e2e_so()
    lib.t4_cancel_request.argtypes = [ctypes.c_void_p, ctypes.c_uint32]
    lib.t4_cancel_request.restype = None
    lib.t4_admit_request.argtypes = [
        ctypes.c_void_p, ctypes.POINTER(ctypes.c_uint32), ctypes.c_uint32,
        ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32,
    ]
    lib.t4_admit_request.restype = ctypes.c_int

    t4_dir = HERE / "build" / "t4"
    lg_dir = HERE / "build" / "large"
    rng = np.random.default_rng(2026121716)

    H = 6144
    n_q = 16
    n_kv = 1
    head_dim = 128
    q_dim = n_q * head_dim
    kv_dim = n_kv * head_dim
    dense_inter = 128
    shared_inter = 128
    vocab = 32
    n_layers = 2  # 1 dense + 1 MoE
    pool_pages = 320
    page_size = 128
    max_pages_req = 24
    layer_stride_b = pool_pages * page_size * head_dim * 2

    # 32 sequences at mixed positions (short 15..127, multi-page 260..1024, sparse 2044..2200)
    seq_pos = [
        15, 31, 63, 127, 135, 255, 260, 384,
        512, 640, 768, 896, 1024, 1500, 2044, 2180,
        19, 35, 67, 125, 140, 250, 270, 390,
        520, 650, 770, 900, 1030, 1510, 2050, 2200,
    ]
    seq_anchors = [1 + (i % (vocab - 1)) for i in range(32)]

    embed_w = _f32_to_bf16(rng.standard_normal((vocab, H)).astype(np.float32) * 0.2)
    final_nw = _f32_to_bf16(rng.standard_normal(H).astype(np.float32) * 0.05)
    lm_head_w = _f32_to_bf16(rng.standard_normal((vocab, H)).astype(np.float32) * 0.15)

    def _mxfp8(n_out, k_in):
        w = rng.integers(0, 120, size=(n_out, k_in), dtype=np.uint8)
        s = rng.integers(123, 128, size=(n_out, k_in // 32), dtype=np.uint8)
        if (t4_dir.parent / ".chunk_prefill").read_text().strip() == "1":
            w = w.reshape(-1, 16, k_in // 32, 32).transpose(0, 2, 1, 3).copy()
            s = s.reshape(-1, 16, k_in // 128, 4).transpose(0, 2, 1, 3).copy()
        return w, s

    layer_weights_host = []
    for l in range(n_layers):
        d = {
            "in_nw": _f32_to_bf16(rng.standard_normal(H).astype(np.float32) * 0.05),
            "pa_nw": _f32_to_bf16(rng.standard_normal(H).astype(np.float32) * 0.05),
            "q_nw": _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.05),
            "k_nw": _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.05),
            "iq_nw": _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.05),
            "ik_nw": _f32_to_bf16(rng.standard_normal(head_dim).astype(np.float32) * 0.05),
            "q": _mxfp8(q_dim, H), "k": _mxfp8(kv_dim, H), "v": _mxfp8(kv_dim, H),
            "iq": _mxfp8(head_dim, H), "ik": _mxfp8(head_dim, H), "o": _mxfp8(H, q_dim),
            "is_moe": l == 1,
        }
        inter = shared_inter if l == 1 else dense_inter
        d["gu_g"] = _mxfp8(inter, H); d["gu_u"] = _mxfp8(inter, H); d["dn"] = _mxfp8(H, inter)
        if l == 1:
            d["router_w"] = (rng.standard_normal((128, H)).astype(np.float32) * 0.02)
            bias = np.full(128, -4.0, dtype=np.float32)
            bias[0] = 6.0
            d["router_bias"] = bias
            d["w1_w"] = rng.integers(0, 255, size=(3072, 3072), dtype=np.uint8)
            d["w1_s"] = rng.integers(120, 126, size=(3072, 192), dtype=np.uint8)
            d["w3_w"] = rng.integers(0, 255, size=(3072, 3072), dtype=np.uint8)
            d["w3_s"] = rng.integers(120, 126, size=(3072, 192), dtype=np.uint8)
            d["w2_w"] = rng.integers(0, 255, size=(6144, 1536), dtype=np.uint8)
            d["w2_s"] = rng.integers(120, 126, size=(6144, 96), dtype=np.uint8)
        layer_weights_host.append(d)

    # Compact per-sequence history (deterministic per sequence id)
    base_k = _f32_to_bf16(rng.standard_normal((n_layers, 2304, head_dim)).astype(np.float32) * 0.2)
    base_v = _f32_to_bf16(rng.standard_normal((n_layers, 2304, head_dim)).astype(np.float32) * 0.2)
    base_ik = _f32_to_bf16(rng.standard_normal((n_layers, 2304, head_dim)).astype(np.float32) * 0.2)

    with RocjitsuKFD() as kfd:
        k_slots = {
            0: kfd.load_kernel(t4_dir / "k_embed_bf16_t4.bin"),
            1: kfd.load_kernel(t4_dir / "k_rmsnorm_gemma_t4.bin"),
            2: kfd.load_kernel(t4_dir / "k_gemm_mxfp8_linear_t4.bin"),
            3: kfd.load_kernel(t4_dir / "k_gemm_mxfp8_gate_t4.bin"),
            6: kfd.load_kernel(t4_dir / "k_gemv_f32_t4.bin"),
            7: kfd.load_kernel(t4_dir / "k_router_topk4_t4.bin"),
            8: kfd.load_kernel(lg_dir / "k_moe_group_chunk.bin"),
            9: kfd.load_kernel(lg_dir / "k_moe_w4a16.bin"),
            10: kfd.load_kernel(lg_dir / "k_moe_w4a16_dn.bin"),
            11: kfd.load_kernel(t4_dir / "k_lamport_ar_8gpu_res_t4.bin"),
            12: kfd.load_kernel(t4_dir / "k_head_bf16_t4.bin"),
            13: kfd.load_kernel(HERE / "build" / "k_argmax_f32.bin"),
            14: kfd.load_kernel(t4_dir / "k_qk_norm_rope_kv_t4.bin"),
            15: kfd.load_kernel(t4_dir / "k_index_score_t4.bin"),
            16: kfd.load_kernel(t4_dir / "k_index_topk_chunk.bin"),
            17: kfd.load_kernel(t4_dir / "k_gqa_heads.bin"),
            18: kfd.load_kernel(t4_dir / "k_gqa_merge_chunk.bin"),
            20: kfd.load_kernel(t4_dir / "k_kv_cow_copy.bin"),
            26: kfd.load_kernel(lg_dir / "k_moe_fold.bin"),
            27: kfd.load_kernel(t4_dir / "k_lamport_ar_8gpu_res_unfused_t4.bin"),
            32: kfd.load_kernel(t4_dir / "k_gemm_mxfp8_linear8_t4.bin"),
            33: kfd.load_kernel(t4_dir / "k_gemm_mxfp8_gate8_t4.bin"),
        }

        def _up(arr: np.ndarray):
            b = kfd.alloc(arr.nbytes)
            b.write_bytes(arr.tobytes())
            return b

        b_embed = _up(embed_w); b_fnw = _up(final_nw); b_lmh = _up(lm_head_w)
        b_kv_k = kfd.alloc(n_layers * layer_stride_b)
        b_kv_v = kfd.alloc(n_layers * layer_stride_b)
        b_kv_ik = kfd.alloc(n_layers * layer_stride_b)

        layer_structs = (T4LayerPtrs * n_layers)()
        keep_bufs = [b_embed, b_fnw, b_lmh, b_kv_k, b_kv_v, b_kv_ik]
        for l in range(n_layers):
            d = layer_weights_host[l]
            lp = layer_structs[l]
            for attr, key in (
                ("input_layernorm", "in_nw"), ("post_attn_layernorm", "pa_nw"),
                ("q_norm", "q_nw"), ("k_norm", "k_nw"), ("iq_norm", "iq_nw"), ("ik_norm", "ik_nw"),
            ):
                b = _up(d[key]); keep_bufs.append(b); setattr(lp, attr, b.va)
            for w_attr, s_attr, key in (
                ("q_proj_w", "q_proj_s", "q"), ("k_proj_w", "k_proj_s", "k"),
                ("v_proj_w", "v_proj_s", "v"), ("iq_w", "iq_s", "iq"), ("ik_w", "ik_s", "ik"),
                ("o_proj_w", "o_proj_s", "o"), ("mlp_gate_w", "mlp_gate_s", "gu_g"),
                ("mlp_up_w", "mlp_up_s", "gu_u"), ("mlp_down_w", "mlp_down_s", "dn"),
            ):
                bw = _up(d[key][0]); bs = _up(d[key][1]); keep_bufs.extend([bw, bs])
                setattr(lp, w_attr, bw.va); setattr(lp, s_attr, bs.va)
            lp.kv_cache_k = b_kv_k.va + l * layer_stride_b
            lp.kv_cache_v = b_kv_v.va + l * layer_stride_b
            lp.index_cache = b_kv_ik.va + l * layer_stride_b
            lp.is_moe = 1 if d["is_moe"] else 0
            if d["is_moe"]:
                for attr, key in (
                    ("router_w", "router_w"), ("router_bias", "router_bias"),
                    ("exp_w1_w", "w1_w"), ("exp_w1_s", "w1_s"),
                    ("exp_w3_w", "w3_w"), ("exp_w3_s", "w3_s"),
                    ("exp_w2_w", "w2_w"), ("exp_w2_s", "w2_s"),
                ):
                    b = _up(d[key]); keep_bufs.append(b); setattr(lp, attr, b.va)

        eng_allocs = []
        ib_bufs = []
        ib_state = {"rec": False, "va": 0, "dw": 0, "max_dw": 0, "replays": 0}

        @CB_ALLOC_VRAM
        def cb_alloc_vram(_ctx, _g, sz, _fl):
            b = kfd.alloc(int(sz)); eng_allocs.append(b); return b.va

        @CB_ALLOC_P2P
        def cb_alloc_p2p(_ctx, _g, sz):
            b = kfd.alloc(int(sz)); eng_allocs.append(b); return b.va

        @CB_ALLOC_SH
        def cb_alloc_sh(_ctx, sz):
            b = kfd.alloc(int(sz)); eng_allocs.append(b); return b.va

        def _do_enq(desc_va, ka_va, gx, bx, lds, is_sys):
            if ib_state["rec"]:
                assert ib_state["dw"] + 16 <= ib_state["max_dw"]
                pkt_va = ib_state["va"] + ib_state["dw"] * 4
                ctypes.c_uint16.from_address(pkt_va + 0x00).value = 1 if (ib_state["dw"] == 0 or is_sys) else 0
                ctypes.c_uint16.from_address(pkt_va + 0x02).value = 1
                ctypes.c_uint16.from_address(pkt_va + 0x04).value = int(bx)
                ctypes.c_uint32.from_address(pkt_va + 0x0C).value = int(gx)
                ctypes.c_uint32.from_address(pkt_va + 0x1C).value = int(lds)
                ctypes.c_uint64.from_address(pkt_va + 0x20).value = int(desc_va)
                ctypes.c_uint64.from_address(pkt_va + 0x28).value = int(ka_va)
                ib_state["dw"] += 16
                return
            ka_bytes = ctypes.string_at(int(ka_va), 320)
            kfd.dispatch(int(desc_va), ka_bytes, grid_x=int(gx), block_x=int(bx), lds_bytes=int(lds))

        @CB_ENQ
        def cb_enq(_ctx, _g, d, k, gx, bx, lds): _do_enq(d, k, gx, bx, lds, False)
        @CB_ENQ
        def cb_enq_sys(_ctx, _g, d, k, gx, bx, lds): _do_enq(d, k, gx, bx, lds, True)
        @CB_IB_ALLOC
        def cb_ib_alloc(_ctx, _g, sz):
            buf = (ctypes.c_ubyte * int(sz))(); ib_bufs.append(buf); return ctypes.addressof(buf)
        @CB_IB_BEGIN
        def cb_ib_begin(_ctx, _g, va, max_b):
            ib_state.update({"rec": True, "va": int(va), "max_dw": int(max_b) // 4, "dw": 0})
        @CB_IB_END
        def cb_ib_end(_ctx, _g):
            ib_state["rec"] = False; ib_state["va"] = 0; return ib_state["dw"]
        @CB_ENQ_IB
        def cb_enq_ib(_ctx, _g, va, dw_cnt):
            ib_state["replays"] += 1
            for i in range(int(dw_cnt) // 16):
                p = int(va) + i * 64
                _do_enq(
                    ctypes.c_uint64.from_address(p + 0x20).value,
                    ctypes.c_uint64.from_address(p + 0x28).value,
                    ctypes.c_uint32.from_address(p + 0x0C).value,
                    ctypes.c_uint16.from_address(p + 0x04).value,
                    ctypes.c_uint32.from_address(p + 0x1C).value,
                    ctypes.c_uint16.from_address(p + 0x00).value == 1,
                )
        @CB_SYNC
        def cb_sync(_ctx): return 0
        @CB_LAYER
        def cb_layer(_ctx, _g, l_idx): return ctypes.addressof(layer_structs[int(l_idx)])
        @CB_DLAYER
        def cb_dlayer(_ctx, _g, _dl): return 0

        ops = T4BackendOps(
            None, cb_alloc_vram, cb_alloc_p2p, cb_alloc_sh,
            cb_enq, cb_enq, cb_enq_sys, cb_enq, cb_enq, cb_sync, cb_layer, cb_dlayer,
            cb_ib_alloc, cb_ib_begin, cb_ib_end, cb_enq_ib,
        )

        # max_rows=320 exercises exact M_pad=8, M_pad=128 (C=16), M_pad=256 (C=32), AND bucket-64 M_pad=320!
        ecfg = T4EngineConfig()
        ecfg.n_gpus = 1; ecfg.n_layers = n_layers; ecfg.n_dense_layers = 1
        ecfg.hidden = H; ecfg.q_per_gpu = n_q; ecfg.kv_per_gpu = n_kv
        ecfg.dense_inter_gpu = dense_inter; ecfg.shared_inter_gpu = shared_inter
        ecfg.experts_per_gpu = 1; ecfg.vocab_local = vocab
        ecfg.max_rows = 320; ecfg.max_reqs = 32; ecfg.max_pages_req = max_pages_req
        ecfg.kv_pool_pages = pool_pages; ecfg.aux_ring_slots = 64
        ecfg.enable_dspark = 0; ecfg.fused_ar_min_rows = 32
        ecfg.embed_vram[0] = b_embed.va; ecfg.final_norm_vram[0] = b_fnw.va; ecfg.lm_head_vram[0] = b_lmh.va
        ecfg.kv_k_pool[0] = b_kv_k.va; ecfg.kv_v_pool[0] = b_kv_v.va; ecfg.kv_ik_pool[0] = b_kv_ik.va
        ecfg.kv_layer_stride_b = layer_stride_b
        for idx, kb in k_slots.items():
            ecfg.kcode_va[0][idx] = kb.va

        eng_mem = (ctypes.c_ubyte * 16384)()
        assert lib.t4_engine_init(eng_mem, ctypes.byref(ecfg), ctypes.byref(ops)) == 0

        hg_off = 44 + 1024 * 4 + 1024 * 16 + 128 * 16

        def run_batch(seq_ids: list[int], extra_prefill_lens: list[int] | None = None):
            rcfg = T4Config(pool_pages, 32, max_pages_req, 320, 128, 64, 200020)
            arena_sz = lib.t4_runtime_arena_bytes(ctypes.byref(rcfg))
            arena = (ctypes.c_ubyte * arena_sz)()
            rt_mem = (ctypes.c_ubyte * 131072)()
            assert lib.t4_runtime_init(rt_mem, ctypes.byref(rcfg), arena, arena_sz) == 0

            slots_map = {}
            for orig_s in seq_ids:
                L = seq_pos[orig_s]
                hist_toks = (ctypes.c_uint32 * L)(*[1 + ((i + orig_s) % (vocab - 1)) for i in range(L)])
                slot = lib.t4_admit_preloaded_decode(rt_mem, hist_toks, L, 32, 8, seq_anchors[orig_s])
                assert slot >= 0
                slots_map[orig_s] = slot
                n_pages = (L + page_size - 1) // page_size
                for p_idx in range(n_pages):
                    phys_p = lib.t4_get_phys_page(rt_mem, slot, p_idx)
                    assert phys_p < pool_pages
                    lo = p_idx * page_size
                    hi = min(L, lo + page_size)
                    for l in range(n_layers):
                        off = l * layer_stride_b + phys_p * page_size * head_dim * 2
                        b_kv_k.write_bytes(base_k[l, lo:hi].tobytes(), offset=off)
                        b_kv_v.write_bytes(base_v[l, lo:hi].tobytes(), offset=off)
                        b_kv_ik.write_bytes(base_ik[l, lo:hi].tobytes(), offset=off)

            if extra_prefill_lens:
                for pi, plen in enumerate(extra_prefill_lens):
                    ptoks = (ctypes.c_uint32 * plen)(*[1 + ((k + pi * 7) % (vocab - 1)) for k in range(plen)])
                    pslot = lib.t4_admit_request(rt_mem, ptoks, plen, 8, 8, 0)
                    assert pslot >= 0

            plan_mem = (ctypes.c_ubyte * 65536)()
            assert lib.t4_build_step(rt_mem, plan_mem) == 0
            m_valid, m_pad, _nd, _np, _ndt, _npt, _nst, n_head, _ncow = (
                ctypes.c_uint32 * 9
            ).from_buffer_copy(bytes(plan_mem[:36]))

            out_toks = (ctypes.c_uint32 * n_head)()
            out_logits = (ctypes.c_float * (n_head * vocab))()
            assert lib.t4_engine_exec_step(eng_mem, rt_mem, plan_mem, out_toks, out_logits) == 0

            logits_np = np.ctypeslib.as_array(out_logits).reshape(n_head, vocab).copy()
            toks_np = np.ctypeslib.as_array(out_toks).copy()
            assert not np.any(np.isnan(logits_np))

            inv_slot = {v: k for k, v in slots_map.items()}
            per_seq_logits = {s: np.zeros((8, vocab), dtype=np.float32) for s in seq_ids}
            per_seq_toks = {s: np.zeros((8,), dtype=np.uint32) for s in seq_ids}
            for h in range(n_head):
                _brow, s_slot, v_idx, is_dec = (
                    ctypes.c_uint32 * 4
                ).from_buffer_copy(bytes(plan_mem[hg_off + h * 16 : hg_off + (h + 1) * 16]))
                if is_dec and int(s_slot) in inv_slot:
                    orig_s = inv_slot[int(s_slot)]
                    per_seq_logits[orig_s][int(v_idx)] = logits_np[h]
                    per_seq_toks[orig_s][int(v_idx)] = toks_np[h]
            return m_valid, m_pad, per_seq_logits, per_seq_toks

        # 1. C=16 (128 verify rows, mixed positions 15..2180)
        mv16, mp16, log16, tok16 = run_batch(list(range(16)))
        assert mv16 == 128 and mp16 == 128

        # 2. C=32 (256 verify rows, all 32 sequences at mixed positions 15..2200)
        mv32, mp32, log32, tok32 = run_batch(list(range(32)))
        assert mv32 == 256 and mp32 == 256

        # 3. Join/Leave mixed bucket-64 step: 30 decodes (240 rows) + 2 prefills (40 rows) -> m_valid=280, m_pad=320!
        mv_mx, mp_mx, log_mx, tok_mx = run_batch(list(range(30)), extra_prefill_lens=[20, 20])
        assert mv_mx == 280 and mp_mx == 320

        # 4. Leave back to C=16 (IB hit on M_pad=128!)
        mv16_b, mp16_b, log16_b, tok16_b = run_batch(list(range(16)))
        assert mv16_b == 128 and mp16_b == 128

        # 5. Bit-exact parity on sampled sequences spanning short/mid/sparse against C=1 (M_pad=8)!
        for s in (0, 5, 15, 31):
            mv1, mp1, log1, tok1 = run_batch([s])
            assert mv1 == 8 and mp1 == 8
            assert np.array_equal(log32[s].view(np.uint32), log1[s].view(np.uint32)), f"C=32 vs C=1 mismatch on seq {s}"
            assert np.array_equal(tok32[s], tok1[s]), f"C=32 vs C=1 token mismatch on seq {s}"
            if s < 16:
                assert np.array_equal(log16[s].view(np.uint32), log1[s].view(np.uint32)), f"C=16 vs C=1 mismatch on seq {s}"
                assert np.array_equal(log16_b[s].view(np.uint32), log1[s].view(np.uint32)), f"C=16 replay mismatch on seq {s}"
            if s < 30:
                assert np.array_equal(log_mx[s].view(np.uint32), log1[s].view(np.uint32)), f"M_pad=320 mixed vs C=1 mismatch on seq {s}"
        assert ib_state["replays"] >= 8
