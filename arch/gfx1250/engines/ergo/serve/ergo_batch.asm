; ============================================================================
; arch/gfx1250/engines/ergo/serve/ergo_batch.asm
; Ergo (Amazon-FMR/Ergo 1.1T-A55B MXFP4) continuous-batching forward engine
; 4x gfx1250 SPX, TP4 attention / EP4 experts. Zero-libc x86-64 NASM.
;
; Forked from muse_spark/serving/muse_batch_816b.asm (the Muse Spark TP4
; continuous-batching engine). Generic machinery kept from Muse: the CbFwdArgs
; ABI the serve layer drives, ragged mixed prefill+decode batches over 8-token
; AttnTileDescs, the paged KV pool (16-token pages, zero-copy GTT block tables),
; the coherent GTT metadata slab, VRAM kernarg rings, the BF16 TDM GEMM
; dispatcher (cb_disp_gemm_bf16_opt, dynamic split-K), the zero-barrier
; Lamport 8K all-reduce (cb_ar_8k_bf16_to_f32), the split-KV attention sizing,
; MoE token bucketing, and host argmax reduction.
;
; Exported ABI (the muse_* names are aliases so an unmodified fork of
; muse_serve_816b.asm links too):
;   i32 ergo_cb_init(void)                         (= muse_cb_init)
;   i32 ergo_cb_forward(rdi = const CbFwdArgs *)   (= muse_cb_forward_816b)
;   i32 ergo_cb_dflash2_step(rdi = const CbDfArgs*)(= muse_cb_dflash2_step)
;       -> -38 (ENOSYS): no drafter yet; serve with g_dflash2_dir == 0.
;   u64 ergo_cb_get_logits(edi = g) -> F32 [n_lm, 65536] logits of GPU g
;   u64 ergo_cb_get_hidden(edi = g) -> F32 residual [M, 8192] of GPU g (bring-up)
;   ergo_cb_debug_layers: dd N (0 = all 64; N > 0 = run layers 0..N-1 only)
;   ergo_cb_sample_hook: dq fn (0 = greedy argmax). Called after the LM head
;       GEMMs were enqueued (GPU work not yet synced) as
;       eax = fn(rdi = const CbFwdArgs *, esi = n_lm, rdx = lm_row_idx or 0)
;       It must sync, sample from ergo_cb_get_logits(g) rows (row j = the j-th
;       LM row; vocab shard g covers ids [g*65536, (g+1)*65536)) and write
;       out_preds exactly like the argmax path (out_preds[row_idx[j]] or
;       out_preds[j]). eax < 0 = error.
;
; Per layer il (ErgoLayer from safetensors_ergo.asm), M ragged tokens:
;   residual x_hidden F32 [M, 8192]; x_bf16 = normed layer input (BF16)
;   A1 (il == 0 only): x_bf16 = RMSNorm(x_hidden) * attention_norm (F32 w)
;      (layers >= 1 get it from the previous layer's tail)
;   A2 QKV GEMM  [M,8192] x wqkv[2560,8192]^T -> qkv_out F32 [M,2560]
;   A3 k_cb_qkv_rope_paged_kv_fp8_ergo: q/k RMSNorm (q_norm/k_norm F32[128]),
;      GPT-J RoPE theta 1e6 on sliding layers / NoPE on global layers, FP8 KV
;      scatter into the layer's paged pool -> q_rot F32 [M, 16*128]
;   A4 k_cb_gqa_mixed_splitkv_fp8_ergo (+ k_cb_gqa_splitkv_merge_bf16_ergo when
;      n_splits > 1): GQA 8:1, head_dim 128, window 512 on sliding layers
;      -> attn_out_bf16 [M, 2048]  (no attention gate / per-head output norm)
;   A5 o_proj GEMM [M,2048] x wo[8192,2048]^T -> BF16 partial in cb_p2p_a[g]
;   A6 Lamport AR (4 GPUs) -> br_f32 [M, 8192]
;   A7 k_cb_ergo_blend_norm_rows: x_hidden = bc*RMSNorm(br)*post_attention_norm
;      + rc*x_hidden; x_norm/x_bf16 = RMSNorm(x_hidden) * ffn_norm
;   FFN, layer 0 (dense, TP4 8192 of 32768 inter per GPU):
;   D1 up GEMM [M,8192] x dense_up[8192,8192]^T -> ffn_mid F32; relu^2 (in place)
;      -> BF16 ffn_mid_bf16; D2 down GEMM x dense_down[8192,8192]^T -> BF16
;      partial cb_p2p_a[g]; AR -> br_f32
;   FFN, layers 1..63 (MoE, EP4: 64 local experts per GPU, + TP4 shared expert):
;   B1 router GEMM [M,8192] x gate_kernel[256,8192]^T -> router_logits F32
;   B2 k_ergo_router: sigmoid, top-8 by score + router_bias, weights =
;      renormalised scores * sqrt(8); local ids 0..63 or -1 -> topk_ids/weights
;   B3 k_quant_mxfp4: x_norm F32 -> moe_pre_q4 [M,4096 B] + moe_pre_sc [M,256]
;   B4 k_cb_moe_bucket_fast (TP4: 64 WGs, one per local expert) -> 16-row tiles
;   B5 k_cb_moe_up_relu2_mxfp4_persist_tk512_ergo: tile rows gathered by token id
;      (direct indirect gather), up [4096, 8192] MXFP4, relu^2, MXFP4 requant
;      -> tile_mid_q4/sc
;   B6 k_cb_moe_dn_mxfp4_persist_tk512_ergo: down [8192, 4096] -> tile_dn_f32
;      [rows, 8192]
;   B7 k_cb_ergo_moe_norm_scatter_bf16: per route RMSNorm *
;      expert_output_norm.scale[e] * topk_w, summed per token -> BF16 cb_p2p_a[g];
;      AR -> br_f32 (routed sum over all 256 experts)
;   B3-B7 with -DERGO_MOE_TEP4 (Makefile MOE_TEP4=1, the default; MOE_TEP4.md):
;      A8W4 tep4 expert GEMMs instead of the A4W4 kernels above:
;   B3t k_cb_quant_mxfp8_bf16_ergo: x_bf16 -> moe_pre_q4 as e4m3 [M, 8192] +
;      moe_pre_sc e8m0 [M, 256] (vLLM Ergo MXFP8 rule)
;   B4t BM-row tiles, BM = 16 (M < ERGO_T4_M32_MIN_M: k_cb_moe_bucket_fast,
;      pack_valid 0) or 32 (k_cb_moe_bucket_m32_ergo); max_tiles = the bound
;      min((8M + 64 (BM-1)) / BM, 64 ceil(M / BM), 8M) ([rsp+64])
;   B5t tep4 ergo_moe_up_m{BM}_n128_k512_b2: TDM gather of the tile rows,
;      preshuffled MXFP4 up (loader relayout), relu^2 -> MXFP8 tile_mid_q4
;      [max_tiles*BM, 4096] + tile_mid_sc [.., 128]; grid max_tiles * 32
;   B6t tep4 ergo_moe_dn_m{BM}_n128_k512_b2 -> BF16 tile rows in tile_dn_f32
;      [max_tiles*BM, 8192]; grid max_tiles * 64
;   B7t k_cb_ergo_moe_norm_scatter_y16_ergo: B7 on the BF16 tile rows,
;      tile = slot >> log2(BM)
;   B8 shared expert: up GEMM shared_up[2048,8192] -> relu^2 -> BF16 -> down
;      GEMM shared_dn[8192,2048] -> BF16 cb_p2p_a[g]; AR -> sh_f32
;   B9 k_cb_ergo_norm_accum_rows: br_f32 += RMSNorm(sh_f32) * shared_out_norm
;   FFN tail: k_cb_ergo_blend_norm_rows with post_ffn_norm / ffn residual
;      coefficients; next norm = attention_norm of layer il+1, or the final
;      norm (norm.weight) after layer 63 (x_bf16 then holds the final hidden).
;   LM head: rows (contiguous from lm_start_tok, or gathered by lm_row_idx
;   with k_cb_embed_lookup over x_bf16 + k_f32_to_bf16) x output[65536,8192]^T
;   -> logits F32; greedy: k_lmhead_softcap_argmax mode 2 (raw argmax, no
;   softcap) + host 4-GPU reduce; or ergo_cb_sample_hook.
;   Embedding: F32 rows gathered on the host from the loader's mmap of
;   tok_embeddings.weight straight into the CPU-visible x_hidden (no embed norm).
;
; ---------------------------------------------------------------------------
; DESIGN LOG / STATUS (2026-12-18, CPU-only port; nothing run on a GPU yet)
; - Unfused v1: every Muse fused tail (lamp_ar1hop_attn_tail_4wg_tp4,
;   lamp_ag_postffn_tail_4wg_tp4, split_ag_preexp_norm_q4, router_bucket_fused,
;   moe_norm_scatter_ar1hop) bakes Muse math (zero-centred BF16 norms, residual
;   gate temperature 1/0.3, 4096 latent, pre/post expert projections) and is
;   dropped. Collectives are the generic Lamport AR to F32 + Ergo row kernels.
;   Expect ~5 extra launches/layer vs Muse; fuse once correct.
; - FP8 KV (per-(token, head) E4M3 + F32 scale) on all 64 layers (Muse TP4
;   default); BF16 KV path removed (no Ergo BF16 attention kernels).
; - Uniform KV pool: each layer owns a plane of CB_KV_POOL_PAGES pages.
; - MoE activations are MXFP4 (A4W4 like Muse's kernels). HF Ergo runs the
;   experts W4A16; accuracy check pending (switch to a BF16-activation path if
;   GSM8K drops).
; - Router weights are not rounded to BF16 (HF rounds topk weights to bf16).
; - BF16 partials into the all-reduce (as Muse); HF reduces in BF16 too.
; - Embedding gathered on the host (M * 32 KiB per GPU per step).
;   TODO: F32 table in VRAM + F32 gather kernel (k_cb_embed_lookup is BF16).
; - Kernel-agent kernels wired per their headers (2026-12-18): qkv_rope (q/k norm
;   pointers +0x60/+0x68, q_scale 1.0, grid M WGs), gqa_mixed_splitkv (window at
;   +0x30: 512 sliding / 0 global, LDS 36864), merge (total_heads WGs x 32),
;   moe_up (W/Ws at +0x20/+0x28, token-row gather via +0x68), moe_dn (F32 out).
;   Launch sizes are the ERGO_*_GRID / _BLOCK / _LDS defines below.
; - No DSpark drafter (draft_b = 1, capture_taps ignored).
; ============================================================================
bits 64
default rel

%include "serving_consts.inc"
%include "scheduler_consts.inc"
%include "ergo_batch_consts.inc"
%include "ergo_serve_consts.inc"
%include "kfd_consts.inc"

%define SYS_read                0
%define SYS_open                2
%define SYS_close               3
%define SYS_fstat               5
%define STAT_BUF_SIZE           144
%define STAT_ST_SIZE_OFF        48

%define CB_KA_POOL_SZ           8388608         ; 8 MiB/GPU VRAM kernarg ring
%define KFD_ALLOC_VRAM_EXEC     (KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_EXECUTABLE)

; Paged FP8 KV pool (Ergo TP4: 2 KV heads x 128 per GPU; same bytes as Muse TP4)
%define CB_KV_FP8_PAGE_B        4096            ; 16 toks * 2 KV heads * 128 * 1 B
%define CB_KV_FP8_SC_PAGE_B     256             ; 16 toks * 2 heads * 4 B = 128 used (Muse stride kept)
%define CB_SK_ML_OFF            (512 * 1024 * 1024)    ; attention O_part budget; ml after it
%define CB_SK_ATT_ROWS          (CB_SK_ML_OFF / (MS_Q_PER_GPU * 128 * 4))  ; n_splits * M <= this
%define CB_KV_FP8_PLANE_B       (CB_KV_POOL_PAGES * CB_KV_FP8_PAGE_B)
%define CB_KV_FP8_LAYER_B       (2 * CB_KV_FP8_PLANE_B)
%define CB_KV_FP8_SC_PLANE_B    (CB_KV_POOL_PAGES * CB_KV_FP8_SC_PAGE_B)
%define CB_KV_FP8_SC_LAYER_B    (2 * CB_KV_FP8_SC_PLANE_B)

; Workspace slab per GPU (see the CB_SLICE table in ergo_cb_init: ~2.9 GiB used)
%define CB_WS_SLAB_B            (3584 * 1024 * 1024)
%define CB_MAX_LM_ROWS          2048            ; argmax buffers: 2048 entries per GPU

; Offsets inside the coherent GTT metadata slab (cb_shared_meta), TP4 layout
%define CB_SM_SIZE              524288          ; 512 KiB
%define CB_BT_BYTES             (CB_MAX_REQS * CB_MAX_PAGES_REQ * 4)   ; one block table
%define CB_SM_TOK_IDS           0x00000         ; u32[4096] (16 KiB)
%define CB_SM_TOK_META          0x04000         ; u64[4096] (32 KiB)
%define CB_SM_ATTN_TILES        0x0C000         ; AttnTileDesc[576] (9 KiB, 16 KiB slot)
%define CB_SM_LM_ROWS           0x1E000         ; u32[4096] (16 KiB, selective LM row map)
%define CB_SM_ATTN_PF_TILES     0x10000         ; AttnTileDesc[<=1024]: prefill tiles of <= 32 tokens (k_cb_gqa_pf)
%define CB_SM_ATTN_DEC_TILES    0x14000         ; AttnTileDesc[<=1024]: the <= 2-row tiles of a mixed step (decodev)

; Launch geometry of the kernel-agent kernels (checked against the headers of
; ergo/serve/kernels/*_ergo.asm on 2026-12-18)
%ifndef ERGO_UP_GRID_WGS
%define ERGO_UP_GRID_WGS        2560
%endif
%ifndef ERGO_UP_BLOCK
%define ERGO_UP_BLOCK           32
%endif
%ifndef ERGO_UP_LDS
%define ERGO_UP_LDS             34816
%endif
%ifndef ERGO_DN_GRID_WGS
%define ERGO_DN_GRID_WGS        1024
%endif
%ifndef ERGO_DN_BLOCK
%define ERGO_DN_BLOCK           64
%endif
%ifndef ERGO_DN_LDS
%define ERGO_DN_LDS             43008
%endif
%ifndef ERGO_GQA_LDS
%define ERGO_GQA_LDS            36864
%endif

; tep4 A8W4 expert GEMMs (MOE_TEP4.md): launch geometry and kernarg offsets come
; from the hsaco2plasm interface files next to the images (ergo/tep4/kernels).
%include "tep4/kernels/ergo_moe_up_m16_n128_k512_b2.inc"
%include "tep4/kernels/ergo_moe_dn_m16_n128_k512_b2.inc"
%include "tep4/kernels/ergo_moe_up_m32_n128_k512_b2.inc"
%include "tep4/kernels/ergo_moe_dn_m32_n128_k512_b2.inc"
%include "tep4/kernels/ergo_moe_up_m64_n256_k256_b2_w4m2.inc"   ; prefill tier (BM 64, BLOCK_N 256, 2x2 warps)
%include "tep4/kernels/ergo_moe_dn_m64_n256_k256_b2_w4m2.inc"
%include "tep4/kernels/ergo_moe_up_m64_n256_k256_v3_agy.inc"
%include "tep4/kernels/ergo_moe_dn_m64_n256_k256_v3_agy.inc"
%define T4U(f)                  ERGO_MOE_UP_M16_N128_K512_B2_ %+ f
%define T4D(f)                  ERGO_MOE_DN_M16_N128_K512_B2_ %+ f
%if (ERGO_MOE_UP_M16_N128_K512_B2_KARG_SIZE != ERGO_MOE_UP_M32_N128_K512_B2_KARG_SIZE) || (ERGO_MOE_DN_M16_N128_K512_B2_KARG_SIZE != ERGO_MOE_DN_M32_N128_K512_B2_KARG_SIZE)
    %error "tep4 m16 / m32 expert GEMM kernarg layouts differ"
%endif
%if (ERGO_MOE_UP_M16_N128_K512_B2_KA_MAX_TILES != ERGO_MOE_UP_M32_N128_K512_B2_KA_MAX_TILES) || (ERGO_MOE_DN_M16_N128_K512_B2_KA_N_X_ROWS != ERGO_MOE_DN_M32_N128_K512_B2_KA_N_X_ROWS)
    %error "tep4 m16 / m32 expert GEMM kernarg layouts differ"
%endif
%if (ERGO_MOE_UP_M16_N128_K512_B2_BLOCK_X != 128) || (ERGO_MOE_UP_M32_N128_K512_B2_BLOCK_X != 128) || (ERGO_MOE_DN_M16_N128_K512_B2_BLOCK_X != 128) || (ERGO_MOE_DN_M32_N128_K512_B2_BLOCK_X != 128)
    %error "tep4 expert GEMMs: expected 128-thread workgroups"
%endif
%if (ERGO_MOE_UP_M64_N256_K256_B2_W4M2_KARG_SIZE != ERGO_MOE_UP_M16_N128_K512_B2_KARG_SIZE) || (ERGO_MOE_DN_M64_N256_K256_B2_W4M2_KARG_SIZE != ERGO_MOE_DN_M16_N128_K512_B2_KARG_SIZE)
    %error "tep4 m64 / m16 expert GEMM kernarg layouts differ"
%endif
%if (ERGO_MOE_UP_M64_N256_K256_B2_W4M2_KA_MAX_TILES != ERGO_MOE_UP_M16_N128_K512_B2_KA_MAX_TILES) || (ERGO_MOE_UP_M64_N256_K256_B2_W4M2_KA_PROFILE_SCRATCH != ERGO_MOE_UP_M16_N128_K512_B2_KA_PROFILE_SCRATCH) || (ERGO_MOE_DN_M64_N256_K256_B2_W4M2_KA_N_X_ROWS != ERGO_MOE_DN_M16_N128_K512_B2_KA_N_X_ROWS) || (ERGO_MOE_DN_M64_N256_K256_B2_W4M2_KA_PROFILE_SCRATCH != ERGO_MOE_DN_M16_N128_K512_B2_KA_PROFILE_SCRATCH)
    %error "tep4 m64 / m16 expert GEMM kernarg layouts differ"
%endif
%if (ERGO_MOE_UP_M64_N256_K256_B2_W4M2_BLOCK_X != 128) || (ERGO_MOE_DN_M64_N256_K256_B2_W4M2_BLOCK_X != 128)
    %error "tep4 m64 expert GEMMs: expected 128-thread workgroups"
%endif
%define T4_UP_NB                (MS_MOE_INTER / 128)    ; 32 N blocks (BLOCK_N 128)
%define T4_DN_NB                (MS_HIDDEN / 128)       ; 64 N blocks
%ifndef ERGO_T4_M32_MIN_M
%define ERGO_T4_M32_MIN_M       256             ; M >= this: 32-row expert tiles
%endif
%ifndef ERGO_T4_M64_MIN_M
%define ERGO_T4_M64_MIN_M       640             ; M >= this: 64-row tiles, BLOCK_N 256 (12-21: M 1024 237 -> 206 us, M 4096 675 -> 468 us up+down)
%endif

; ---------------------------------------------------------------------------
; Kernel indices. All binaries are loaded from g_kern_dir (set by
; ergo_serve_main: --kern-dir, default = directory of the executable, i.e.
; ergo/serve/build/), falling back to ./build/.
; ---------------------------------------------------------------------------
%define CK_GEMM_BF16_N128       0   ; muse_spark/kernels/k_gemm_bf16_wmma_n128_tdm
%define CK_GEMM_BF16_M32        1   ; serving k_cb_gemm_bf16_m32_n128_tdm
%define CK_GEMM_BF16_M64        2   ; serving k_cb_gemm_bf16_m64_n128_tdm
%define CK_GEMM_BF16_M64_N64    3   ; serving k_cb_gemm_bf16_m64_n64_tdm
%define CK_GEMM_BF16_M64_AB     4   ; serving k_cb_gemm_bf16_m64_n64_ab
%define CK_GEMM_BF16_M16_AB     5   ; serving k_cb_gemm_bf16_m16_n64_ab
%define CK_GEMM_BF16_M16_AB_SK  6   ; serving k_cb_gemm_bf16_m16_n64_ab_sk
%define CK_REDUCE_SPLITK        7   ; serving k_cb_reduce_splitk
%define CK_F32_TO_BF16          8   ; muse_spark/kernels/k_f32_to_bf16
%define CK_LAMP_PUSH_RS         9   ; serving k_cb_lamp_push_rs_bf16
%define CK_LAMP_RS_PUSH_AG      10  ; serving k_cb_lamp_rs_push_ag_bf16
%define CK_LAMP_AG_8K_F32       11  ; serving k_cb_lamp_ag_8k_f32
%define CK_LAMP_BCAST8K         12  ; serving k_cb_lamp_bcast8k_bf16
%define CK_LAMP_AR1HOP_8K_F32   13  ; serving k_cb_lamp_ar1hop_8k_f32
%define CK_LAMP_AR1HOP_8K_F32_FUSED 14 ; serving k_cb_lamp_ar1hop_8k_f32_fused_tp4
%define CK_MOE_BUCKET_FAST      15  ; serving k_cb_moe_bucket_fast (TP4 64-WG variant)
%define CK_QUANT_MXFP4          16  ; muse_spark/kernels/k_quant_mxfp4
%define CK_LMHEAD_ARGMAX        17  ; muse_spark/kernels/k_lmhead_softcap_argmax (mode 2 = raw)
%define CK_EMBED_BF16           18  ; serving k_cb_embed_lookup (BF16 row gather -> F32)
%define CK_ERGO_RMSNORM         19  ; ergo/kernels/k_ergo_rmsnorm (F32 w, rows)
%define CK_ERGO_RELU2           20  ; ergo/kernels/k_ergo_relu2 (flat)
%define CK_ERGO_ROUTER          21  ; ergo/kernels/k_ergo_router (rows)
%define CK_ERGO_BLEND_ROWS      22  ; engine_kernels/k_cb_ergo_blend_norm_rows
%define CK_ERGO_NORM_ACC_ROWS   23  ; engine_kernels/k_cb_ergo_norm_accum_rows
%define CK_ERGO_MOE_NORM_SCAT   24  ; engine_kernels/k_cb_ergo_moe_norm_scatter_bf16
%define CK_ERGO_QKV_ROPE_PKV    25  ; kernels/k_cb_qkv_rope_paged_kv_fp8_ergo (kernel agent)
%define CK_ERGO_GQA_SPLITKV     26  ; kernels/k_cb_gqa_mixed_splitkv_fp8_ergo (kernel agent)
%define CK_ERGO_GQA_MERGE       27  ; kernels/k_cb_gqa_splitkv_merge_bf16_ergo (kernel agent)
%define CK_ERGO_MOE_UP          28  ; kernels/k_cb_moe_up_relu2_mxfp4_persist_tk512_ergo (kernel agent)
%define CK_ERGO_MOE_DN          29  ; kernels/k_cb_moe_dn_mxfp4_persist_tk512_ergo (kernel agent)
%define CK_ERGO_GQA_PAIRV       30  ; kernels/k_cb_gqa_pairv_fp8_ergo (tiles <= 8 rows, 128 thr)
%define CK_ERGO_GQA_DECODEV     31  ; kernels/k_cb_gqa_decodev_fp8_ergo (tiles <= 2 rows, 32 thr)
%define CK_ERGO_TSTAMP          32  ; engine_kernels/k_cb_ergo_tstamp (sampled per-kernel timing)
%define CK_ERGO_GQA_PF          33  ; kernels/k_cb_gqa_pf_fp8_ergo (32-token query tiles, 128 thr, Gluon import)
%define CK_T4_UP_M16            34  ; tep4/kernels/ergo_moe_up_m16_n128_k512_b2 (A8W4, relu^2 -> MXFP8)
%define CK_T4_DN_M16            35  ; tep4/kernels/ergo_moe_dn_m16_n128_k512_b2 (A8W4 -> BF16 tile rows)
%define CK_T4_UP_M32            36  ; tep4/kernels/ergo_moe_up_m32_n128_k512_b2
%define CK_T4_DN_M32            37  ; tep4/kernels/ergo_moe_dn_m32_n128_k512_b2
%define CK_QUANT_MXFP8          38  ; kernels/k_cb_quant_mxfp8_bf16_ergo
%define CK_BUCKET_M32           39  ; kernels/k_cb_moe_bucket_m32_ergo (32-row tiles)
%define CK_NORM_SCAT_Y16        40  ; kernels/k_cb_ergo_moe_norm_scatter_y16_ergo (BF16 tile rows)
%define CK_LAMP_AR2_FUSED       41  ; kernels/k_cb_lamp_ar2_fused_tp4_ergo (one-dispatch two-hop AR, TP4)
%define CK_T4_UP_M64            42  ; tep4/kernels/ergo_moe_up_m64_n256_k256_b2_w4m2 (prefill tier)
%define CK_T4_DN_M64            43  ; tep4/kernels/ergo_moe_dn_m64_n256_k256_b2_w4m2
%define CK_BUCKET_M64           44  ; kernels/k_cb_moe_bucket_m32_ergo with BM_LOG2 6
%define CB_AR2_NWG              512             ; its workgroups (256 threads, rows strided): min(M, this)
; Dense BF16 GEMM images (kernels/k_cb_dense_*_ergo.asm: the TEP4 Gluon core tep4/gluon/dense_gemm.py,
; compiled by gluon/build_dense.py) dispatched by cb_disp_dense; geometry in cb_dg_geom, M ranges in cb_dg_sel_*
%define CK_NORM_ADD_BF16        45  ; engine_kernels/k_cb_ergo_norm_add_bf16_rows (token-parallel shared expert)
%define CK_ERGO_GQA_VERIFY      46  ; kernels/k_cb_gqa_verify_fp8_ergo (tiles <= 8 rows, 1 wave of 1024 VGPRs a WG)
%define GQA_VERIFY_LDS          56832           ; its LDS (generator --nst 3)
%define CK_EMBED_F32            47  ; engine_kernels/k_cb_ergo_embed_gather_f32 (VRAM embedding row gather)
%define CK_ZERO_B128            48  ; engine_kernels/k_cb_ergo_zero_b128 (split-KV m/l clear for the prefill split cap)
%define CK_T4_UP_V3             49  ; tep4/kernels/ergo_moe_up_m64_n256_k256_v3_agy (agy, 3 WGs/CU, drop-in for CK_T4_UP_M64)
%define CK_T4_DN_V3             50  ; tep4/kernels/ergo_moe_dn_m64_n256_k256_v3_agy
%define CK_ERGO_GQA_PF16        51  ; kernels/k_cb_gqa_pf16_fp8_ergo (agy: 16-token query tiles, 256 thr)
%define CK_DG_BASE              52  ; first dense GEMM image id (after the tep4 / AR ids above)
%include "ergo_dense_sel.inc"
%define CK_COUNT                (CK_DG_BASE + CK_DG_N)
%define CB_PF_TILE_Q            32              ; k_cb_gqa_pf_fp8_ergo query tokens a tile
%define CB_PF_LDS               36848           ; its LDS bytes (build/ergo_attn_pf_fp8_q32_n64_b2_w4.inc)
%define CB_PF_KA                112
%define CB_PF16_LDS             113664          ; k_cb_gqa_pf16_fp8_ergo LDS (3 stages x 37888)

; Stamp tags (g_stamp_tag = layer << 8 | phase; layer 255 = after the layer loop)
%define PH_EMBED        0
%define PH_A1_NORM      1
%define PH_QKV          2
%define PH_ROPE_KV      3
%define PH_ATTN         4
%define PH_MERGE        5
%define PH_OPROJ        6
%define PH_AR_ATTN      7
%define PH_BLEND        8
%define PH_DENSE        9
%define PH_ROUTER_GEMM  10
%define PH_ROUTER       11
%define PH_QUANT        12
%define PH_BUCKET       13
%define PH_MOE_UP       14
%define PH_MOE_DN       15
%define PH_SCATTER      16
%define PH_AR_FFN       17
%define PH_SH_UP        18
%define PH_SH_DN        19
%define PH_AR_SH        20
%define PH_NORM_ACC     21
%define PH_TAIL         22
%define PH_ATTN_DEC     23              ; mixed steps with k_cb_gqa_pf: decodev over the decode tiles
%define PH_LMHEAD       30
%define PH_SAMPLE       31
%macro KSTAG 1                          ; layer = r14w; flags untouched (two plain stores)
    mov     byte [g_stamp_tag], %1
    mov     word [g_stamp_tag + 1], r14w
%endmacro
%macro KSTAG_FIXED 1                    ; layer 255
    mov     dword [g_stamp_tag], (0xFF00 | %1)
%endmacro

; Per-GPU CB workspace pointers
struc CbGpuWs
    .x_hidden:          resq 1          ; f32[M, 8192]  residual stream
    .x_norm:            resq 1          ; f32[M, 8192]  normed layer input (F32 copy of x_bf16)
    .x_bf16:            resq 1          ; bf16[M, 8192] normed layer input (GEMM A)
    .qkv_out:           resq 1          ; f32[M, 2560]
    .q_rot:             resq 1          ; f32[M, 2048]
    .attn_out_bf16:     resq 1          ; bf16[M, 2048]
    .br_f32:            resq 1          ; f32[M, 8192]  all-reduced branch (attn o / ffn routed / dense)
    .sh_f32:            resq 1          ; f32[M, 8192]  all-reduced shared expert output
    .router_logits:     resq 1          ; f32[M, 256]
    .topk_ids:          resq 1          ; i32[M, 8]     local expert id or -1
    .topk_weights:      resq 1          ; f32[M, 8]
    .moe_pre_q4:        resq 1          ; u8[M, 4096]   MXFP4 x_norm (TEP4: u8[M, 8192] e4m3 x_bf16)
    .moe_pre_sc:        resq 1          ; u8[M, 256]
    .tile_local_e:      resq 1          ; i32[CB_MAX_TILES]
    .tile_tok_ids:      resq 1          ; i32[CB_MAX_TILES * 16]
    .tok_tile_slot:     resq 1          ; i32[CB_MAX_M * 8]
    .meta:              resq 1          ; u32[16]
    .tile_mid_q4:       resq 1          ; u8[CB_MAX_TILES*16, 2048] (TEP4: e4m3 [max_tiles*BM, 4096])
    .tile_mid_sc:       resq 1          ; u8[CB_MAX_TILES*16, 128]
    .tile_dn_f32:       resq 1          ; f32[CB_MAX_TILES*16, 8192] (TEP4: bf16 [max_tiles*BM, 8192])
    .ffn_mid:           resq 1          ; f32[M, 8192]  dense-L0 / shared-expert up output
    .ffn_mid_bf16:      resq 1          ; bf16[M, 8192]
    .logits:            resq 1          ; f32[CB_MAX_LM_ROWS, 65536]
    .kernargs:          resq 1          ; 8 MiB VRAM kernarg ring
    .ka_cursor:         resq 1
    .sk_partials:       resq 1          ; 128 MiB split-K / split-KV partials
    .sk_tile_done:      resq 1          ; 64 KiB self-resetting split-K tile counters
    .ssq_scratch:       resq 1          ; 8 KiB (Muse 4-WG sum_sq ring; kept for the fused AR kernels)
endstruc

; --- Externs: ergo_serve_main / safetensors_ergo / kfd_mgpu ---
extern g_n_gpus
extern g_kern_dir
extern g_vocab_per_gpu
extern g_ergo_output_w
extern g_ergo_final_norm
extern g_ergo_embed_host
extern ergo_get_layer
extern muse_print_str
extern muse_print_dec

extern kfd_mgpu_alloc_vram
extern kfd_mgpu_alloc_vram_p2p
extern kfd_mgpu_alloc_shared
extern kfd_mgpu_enqueue
extern kfd_mgpu_enqueue_sys
extern kfd_mgpu_stamp_init
extern kfd_mgpu_stamp_set_kernel
extern kfd_mgpu_stamp_arm
extern kfd_mgpu_stamp_disarm
extern g_stamp_tag
extern g_stamp_vals
extern g_stamp_n
extern g_stamp_drops
extern g_stamp_meta
extern kfd_mgpu_enqueue_nobar
extern kfd_mgpu_enqueue_norel
extern kfd_mgpu_kick_all
extern kfd_mgpu_sync_all

section .rodata
%defstr CB_REQS_TEXT CB_MAX_REQS
%defstr CB_PAGES_TEXT CB_KV_POOL_PAGES
%defstr CB_COUNT_TEXT CK_COUNT
m_cb_init_ok:       db 'ERGO-CB: continuous batching engine READY (c=1..', CB_REQS_TEXT, ', ', CB_PAGES_TEXT, ' FP8 KV pages x 64 layers, ', CB_COUNT_TEXT, ' kernels)',10,0
m_cb_init_err:      db 'ERGO-CB FATAL: init failed err=',0
m_cb_kern_err:      db 'ERGO-CB FATAL: missing kernel: ',0
m_cb_nl:            db 10,0
m_ks_on:            db 'ERGO-CB: kstamp on: every ',0
m_ks_on2:           db '-th forward, GPU realtime ticks/s = ',0
m_ks_off:           db 'ERGO-CB: kstamp disabled (could not open the file / allocate / calibrate)',10,0
ks_magic:           db 'KSTAMP01'
s_cb_dir2:          db 'build/',0

kn_00: db 'k_gemm_bf16_wmma_n128_tdm.bin',0
kn_01: db 'k_cb_gemm_bf16_m32_n128_tdm.bin',0
kn_02: db 'k_cb_gemm_bf16_m64_n128_tdm.bin',0
kn_03: db 'k_cb_gemm_bf16_m64_n64_tdm.bin',0
kn_04: db 'k_cb_gemm_bf16_m64_n64_ab.bin',0
kn_05: db 'k_cb_gemm_bf16_m16_n64_ab.bin',0
kn_06: db 'k_cb_gemm_bf16_m16_n64_ab_sk.bin',0
kn_07: db 'k_cb_reduce_splitk.bin',0
kn_08: db 'k_f32_to_bf16.bin',0
kn_09: db 'k_cb_lamp_push_rs_bf16.bin',0
kn_10: db 'k_cb_lamp_rs_push_ag_bf16.bin',0
kn_11: db 'k_cb_lamp_ag_8k_f32.bin',0
kn_12: db 'k_cb_lamp_bcast8k_bf16.bin',0
kn_13: db 'k_cb_lamp_ar1hop_8k_f32.bin',0
kn_14: db 'k_cb_lamp_ar1hop_8k_f32_fused_tp4.bin',0
kn_15: db 'k_cb_moe_bucket_fast.bin',0
kn_16: db 'k_quant_mxfp4.bin',0
kn_17: db 'k_lmhead_softcap_argmax.bin',0
kn_18: db 'k_cb_embed_lookup.bin',0
kn_19: db 'k_ergo_rmsnorm.bin',0
kn_20: db 'k_ergo_relu2.bin',0
kn_21: db 'k_ergo_router.bin',0
kn_22: db 'k_cb_ergo_blend_norm_rows.bin',0
kn_23: db 'k_cb_ergo_norm_accum_rows.bin',0
kn_24: db 'k_cb_ergo_moe_norm_scatter_bf16.bin',0
kn_25: db 'k_cb_qkv_rope_paged_kv_fp8_ergo.bin',0
kn_26: db 'k_cb_gqa_mixed_splitkv_fp8_ergo.bin',0
kn_27: db 'k_cb_gqa_splitkv_merge_bf16_ergo.bin',0
kn_28: db 'k_cb_moe_up_relu2_mxfp4_persist_tk512_ergo.bin',0
kn_29: db 'k_cb_moe_dn_mxfp4_persist_tk512_ergo.bin',0
kn_30: db 'k_cb_gqa_pairv_fp8_ergo.bin',0
kn_31: db 'k_cb_gqa_decodev_fp8_ergo.bin',0
kn_32: db 'k_cb_ergo_tstamp.bin',0
kn_33: db 'k_cb_gqa_pf_fp8_ergo.bin',0
kn_34: db 'ergo_moe_up_m16_n128_k512_b2.bin',0
kn_35: db 'ergo_moe_dn_m16_n128_k512_b2.bin',0
kn_36: db 'ergo_moe_up_m32_n128_k512_b2.bin',0
kn_37: db 'ergo_moe_dn_m32_n128_k512_b2.bin',0
kn_38: db 'k_cb_quant_mxfp8_bf16_ergo.bin',0
kn_39: db 'k_cb_moe_bucket_m32_ergo.bin',0
kn_40: db 'k_cb_ergo_moe_norm_scatter_y16_ergo.bin',0
kn_41: db 'k_cb_lamp_ar2_fused_tp4_ergo.bin',0
kn_42: db 'ergo_moe_up_m64_n256_k256_b2_w4m2.bin',0
kn_43: db 'ergo_moe_dn_m64_n256_k256_b2_w4m2.bin',0
kn_44: db 'k_cb_moe_bucket_m64_ergo.bin',0
kn_45: db 'k_cb_ergo_norm_add_bf16_rows.bin',0
kn_46: db 'k_cb_gqa_verify_fp8_ergo.bin',0
kn_47: db 'k_cb_ergo_embed_gather_f32.bin',0
kn_48: db 'k_cb_ergo_zero_b128.bin',0
kn_49: db 'ergo_moe_up_m64_n256_k256_v3_agy.bin',0
kn_50: db 'ergo_moe_dn_m64_n256_k256_v3_agy.bin',0
kn_51: db 'k_cb_gqa_pf16_fp8_ergo.bin',0
    CB_DG_KNAME_STRS                    ; ergo_dense_sel.inc: dense GEMM image file names
align 8
    CB_DG_TABLES                        ; ergo_dense_sel.inc: cb_dg_geom, cb_dg_site (per-site M ranges)

align 8
cb_kname_tbl:
    dq kn_00, kn_01, kn_02, kn_03, kn_04, kn_05, kn_06, kn_07, kn_08, kn_09
    dq kn_10, kn_11, kn_12, kn_13, kn_14, kn_15, kn_16, kn_17, kn_18, kn_19
    dq kn_20, kn_21, kn_22, kn_23, kn_24, kn_25, kn_26, kn_27, kn_28, kn_29
    dq kn_30, kn_31, kn_32, kn_33, kn_34, kn_35, kn_36, kn_37, kn_38, kn_39, kn_40
    dq kn_41, kn_42, kn_43, kn_44, kn_45, kn_46, kn_47, kn_48, kn_49, kn_50, kn_51
    CB_DG_KNAMES                        ; ergo_dense_sel.inc: dq of the dense GEMM image names
%if ($ - cb_kname_tbl) != (CK_COUNT * 8)
    %error "cb_kname_tbl length mismatch vs CK_COUNT"
%endif

section .data
global ergo_kstamp_period, ergo_kstamp_path
global ergo_attn_pf
global cb_bt_sync_blocks
global cb_get_ws, cb_alloc_ka, cb_disp_gemm_bf16_opt, cb_ar_8k_bf16_to_f32, cb_p2p_a  ; DSpark runner
ergo_attn_pf:       dd 1                ; 1: prefill tiles through k_cb_gqa_pf_fp8_ergo (32-token tiles); 0: pairv
%ifndef CB_AR2_FUSED_DEFAULT
%define CB_AR2_FUSED_DEFAULT 1
%endif
cb_ar2_fused_on:    dd CB_AR2_FUSED_DEFAULT ; 1: M > 1-hop limit all-reduces in one k_cb_lamp_ar2_fused_tp4_ergo dispatch; 0: 3 kernels
global ergo_dense_gl
global ergo_shtp_min_m, ergo_attn_verify
; 1: verify / multi-row decode tiles of the 16 global layers through k_cb_gqa_verify_fp8_ergo (K/V read
; once a (tile, KV head, split); 3x pairv at 16 x 7 rows, 95K context); 0: pairv (SWA layers always pairv)
ergo_attn_verify:   dd 1
global ergo_embed_gpu
; 1: F32 embedding table in VRAM on every GPU (8 GiB each) + k_cb_ergo_embed_gather_f32; 0: host gather
ergo_embed_gpu:     dd 1
global ergo_blend_f32
global ergo_pf_overlap
global ergo_pf_split_cap
global ergo_moe_v3
global ergo_pf16
ergo_moe_v3:        dd 1                ; 1: BM 64 tier through the agy v3 up/down images (CK_T4_UP_V3 / DN_V3)
ergo_pf16:          dd 1                ; 1: prefill tiles of 16 tokens through k_cb_gqa_pf16_fp8_ergo; 0: 32 / k_cb_gqa_pf
ergo_pf_split_cap:  dd 8                ; mixed steps: k_cb_gqa_pf runs at most this many splits (0 = the step's)
cb_pf_nsp:          dd 0                ; this layer's k_cb_gqa_pf split count
ergo_pf_overlap:    dd 1                ; 1: k_cb_gqa_pf without the barrier bit after decode/verify tiles
ergo_blend_f32:     dd 0                ; 1: blend_norm also writes x_norm F32 (no reader on the TEP4 path)
; Token-parallel shared expert from this M up (0 = off): GPU r runs the whole shared expert on its quarter
; of the rows and adds the normed output into its routed partials, so the FFN all-reduce is M rows, not 2M.
%ifdef ERGO_SHARED_TOKPAR
ergo_shtp_min_m:    dd ERGO_SHTP_MIN_M
%else
ergo_shtp_min_m:    dd 0
%endif
ergo_dense_gl:      dd 1                ; 1: dense GEMMs through cb_disp_dense's Gluon images; 0: cb_disp_gemm_bf16_opt only
ergo_kstamp_period: dd 0                ; > 0: per-kernel stamps on every N-th forward (set before ergo_cb_init)
                    dd 0
ergo_kstamp_path:   dq 0                ; char*: output file (truncated at init)
cb_ks_fd:           dd -1
                    dd 0
align 8
global ergo_cb_sample_hook
ergo_cb_sample_hook: dq 0               ; eax = fn(rdi = CbFwdArgs*, esi = n_lm, rdx = lm_row_idx)
global ergo_cb_debug_layers
ergo_cb_debug_layers: dd 0              ; bring-up: > 0 = stop after that many layers (x_hidden = residual after layer N-1)
                    dd 0
global cb_df_overlap_fn
cb_df_overlap_fn:   dq 0                ; kept for the serve layer (no drafter: never called)
global cb_df_splits, cb_swa_splits
cb_df_splits:       dd 0                ; Muse env knobs referenced by the serve layer; unused
cb_swa_splits:      dd 0

section .bss
alignb 8
; kstamp state (see cb_kstamp_*)
%define CB_KS_SLOTS     8192            ; = MGPU_STAMP_MAX in kfd_mgpu.asm
%define CB_KS_STEP_REC  64
%define CB_KS_DISP_REC  48
cb_ks_step:         resd 1              ; forward counter
cb_ks_on:           resd 1              ; this forward is stamped
cb_ks_hdr:          resd 8              ; M, n_tiles, n_decode, n_lm, lm_start, step id, -, -
cb_ks_t0:           resq 1              ; host CLOCK_MONOTONIC ns at arm
cb_ks_tps:          resq 1              ; GPU realtime ticks per second (calibrated at init)
cb_ks_ts:           resq 2              ; timespec scratch
alignb 64
cb_ks_buf:          resb (CB_KS_STEP_REC + CB_MAX_GPUS * CB_KS_SLOTS * CB_KS_DISP_REC)
alignb 64
cb_inited:          resd 1
cb_shared_meta:     resq 1          ; 512 KiB coherent GTT
cb_argmax_vals:     resq 1          ; coherent GTT, 2048 f32 per GPU
cb_argmax_ids:      resq 1          ; coherent GTT, 2048 u32 per GPU
alignb 64
cb_kern_va:         resq (CB_MAX_GPUS * CK_COUNT)
cb_p2p_a:           resq CB_MAX_GPUS ; 64 MiB/GPU P2P slab A (BF16 [M, 8192] AR source)
cb_p2p_b:           resq CB_MAX_GPUS ; 64 MiB/GPU P2P slab B
cb_lamp_rs:         resq CB_MAX_GPUS ; 192 MiB/GPU P2P 3-slot Lamport RS inbox
cb_lamp_ag:         resq CB_MAX_GPUS ; 192 MiB/GPU P2P 3-slot Lamport AG inbox
cb_lamp_rs_slot:    resd 1
cb_lamp_ag_slot:    resd 1
global ergo_lamp_err_va
ergo_lamp_err_va:   resq 1           ; coherent GTT u32: sticky Lamport poll-timeout code (lamp_err.inc), 0 = none
cb_kv_base:         resq CB_MAX_GPUS ; FP8 paged KV pool (64 layers x K,V planes)
cb_kv_scale_base:   resq CB_MAX_GPUS ; FP8 KV scale pool
cb_ssq_slot:        resd 1
global ergo_fault_lamp_skip
ergo_fault_lamp_skip: resd 1         ; test only (--fault-lamp-skip N): rank 3 withholds its N-th fused AR (1-based), once
cb_fault_ar_calls:  resd 1
cb_fault_skip_now:  resd 1
cb_4wg_enabled:     resd 1           ; 1 = fused 1-hop AR for M <= 32 (Muse default on TP4)
; Per-step metadata and block tables live in each GPU's VRAM (CPU-visible), not in host memory: kernels read
; them every layer. Metadata is staged in cb_meta_host and written to every GPU's copy each step; block-table
; rows are synced as deltas against cb_bt_*_shadow (what the mirrors hold), for the rows this step reads.
cb_meta_dev:        resq CB_MAX_GPUS     ; VRAM, CB_SM_SIZE each (CB_SM_* layout)
cb_bt_full_dev:     resq CB_MAX_GPUS     ; VRAM mirror of the scheduler's bt_full (same row stride)
cb_bt_swa_dev:      resq CB_MAX_GPUS     ; VRAM mirror of bt_swa
cb_embed_dev:       resq CB_MAX_GPUS     ; VRAM F32 tok_embeddings [vocab, 8192] (0: host gather)
cb_ids_dev:         resq CB_MAX_GPUS     ; CPU-visible VRAM u32[CB_MAX_M]: the step's token ids
cb_bt_need:         resd CB_MAX_REQS     ; this step: pages read per request slot (0 = not in the batch)
cb_bt_sync_blocks:  resq 1               ; 32-byte blocks written to the mirrors (all steps, diagnostics)
alignb 4096
cb_meta_host:       resb CB_SM_SIZE      ; host staging of the CB_SM_* layout
cb_bt_full_shadow:  resb CB_BT_BYTES     ; copy of what every GPU's bt_full mirror holds
cb_bt_swa_shadow:   resb CB_BT_BYTES
cb_max_seq_pos:     resd 1           ; max seq_pos across active attn_tiles
cb_n_pf_tiles:      resd 1           ; > 0: this step's prefill tiles (CB_SM_ATTN_PF_TILES) go to k_cb_gqa_pf
cb_n_dec_tiles:     resd 1           ; with them, the single-tile requests (CB_SM_ATTN_DEC_TILES): decodev / pairv
cb_dec_maxm:        resd 1           ; max rows of those tiles (> 2: pairv)
alignb 64
cb_ws:              resb (CB_MAX_GPUS * CbGpuWs_size)
alignb 64
cb_path_buf:        resb 512
cb_stat_buf:        resb STAT_BUF_SIZE

section .text
global ergo_cb_init
global ergo_cb_forward
global ergo_cb_dflash2_step
global ergo_cb_get_logits
global ergo_cb_get_hidden
global ergo_lamp_err_read
global muse_cb_init
global muse_cb_forward_816b
global muse_cb_dflash2_step

; ============================================================================
; Internal Helpers
; ============================================================================

; cb_get_ws(edi = g) -> rax = CbGpuWs*
cb_get_ws:
    mov     eax, edi
    imul    rax, rax, CbGpuWs_size
    lea     rdx, [cb_ws]
    add     rax, rdx
    ret

; cb_get_kern(edi = g, esi = kid) -> rax = kern_va
cb_get_kern:
    imul    eax, edi, CK_COUNT
    add     eax, esi
    lea     rdx, [cb_kern_va]
    mov     rax, [rdx + rax*8]
    ret

; cb_alloc_ka(edi = g, esi = bytes) -> rax = VRAM kernarg ptr (64B aligned)
cb_alloc_ka:
    mov     eax, edi
    imul    rax, rax, CbGpuWs_size
    lea     r8, [cb_ws + rax]
    mov     rcx, [r8 + CbGpuWs.ka_cursor]
    mov     edx, esi
    add     edx, 63
    and     edx, ~63
    lea     r9, [rcx + rdx]
    cmp     r9, CB_KA_POOL_SZ
    jbe     .ok
    xor     ecx, ecx
    mov     r9d, edx
.ok:
    mov     [r8 + CbGpuWs.ka_cursor], r9
    mov     rax, [r8 + CbGpuWs.kernargs]
    add     rax, rcx
    ret

; cb_reset_ka
cb_reset_ka:
    xor     ecx, ecx
.lp:
    cmp     ecx, [g_n_gpus]
    jge     .done
    imul    rax, rcx, CbGpuWs_size
    mov     qword [cb_ws + rax + CbGpuWs.ka_cursor], 0
    inc     ecx
    jmp     .lp
.done:
    ret

; ergo_cb_get_logits(edi = g) -> rax = F32 logits [n_lm, 65536] of GPU g (0 before init)
; ergo_lamp_err_read -> eax = Lamport poll-timeout code (0 = none). Host read only.
ergo_lamp_err_read:
    mov     rax, [ergo_lamp_err_va]
    test    rax, rax
    jz      .none
    mov     eax, [rax]
    ret
.none:
    xor     eax, eax
    ret

; cb_lamp_err_rc(eax = forward result) -> eax: a non-negative result becomes -71 (ELAMP) when a
; Lamport poll timed out during the step (its output is stale); negative results pass through.
%define ERGO_ELAMP 71
cb_lamp_err_rc:
    test    eax, eax
    js      .ret
    mov     rcx, [ergo_lamp_err_va]
    test    rcx, rcx
    jz      .ret
    cmp     dword [rcx], 0
    je      .ret
    mov     eax, -ERGO_ELAMP
.ret:
    ret

ergo_cb_get_logits:
    xor     eax, eax
    cmp     dword [cb_inited], 0
    je      .r
    call    cb_get_ws
    mov     rax, [rax + CbGpuWs.logits]
.r:
    ret

; ergo_cb_get_hidden(edi = g) -> rax = F32 residual x_hidden [M, 8192] of GPU g (CPU-visible VRAM)
ergo_cb_get_hidden:
    xor     eax, eax
    cmp     dword [cb_inited], 0
    je      .r
    call    cb_get_ws
    mov     rax, [rax + CbGpuWs.x_hidden]
.r:
    ret

; cb_strcat(rdi = dst, rsi = src) -> rax = end
cb_strcat:
    mov     rax, rdi
.lp:
    mov     dl, [rsi]
    test    dl, dl
    jz      .done
    mov     [rax], dl
    inc     rax
    inc     rsi
    jmp     .lp
.done:
    mov     byte [rax], 0
    ret

; cb_open_kern(r12 = name) -> rax = fd or < 0. Tries g_kern_dir/<name>, then build/<name>.
cb_open_kern:
    mov     rsi, [g_kern_dir]
    test    rsi, rsi
    jz      .fallback
    lea     rdi, [cb_path_buf]
    call    cb_strcat
    lea     rcx, [cb_path_buf]
    cmp     rax, rcx
    je      .noslash
    cmp     byte [rax - 1], '/'
    je      .noslash
    mov     byte [rax], '/'
    inc     rax
    mov     byte [rax], 0
.noslash:
    mov     rdi, rax
    mov     rsi, r12
    call    cb_strcat
    lea     rdi, [cb_path_buf]
    xor     esi, esi
    xor     edx, edx
    mov     eax, SYS_open
    syscall
    test    rax, rax
    jns     .ret
.fallback:
    lea     rdi, [cb_path_buf]
    lea     rsi, [s_cb_dir2]
    call    cb_strcat
    mov     rdi, rax
    mov     rsi, r12
    call    cb_strcat
    lea     rdi, [cb_path_buf]
    xor     esi, esi
    xor     edx, edx
    mov     eax, SYS_open
    syscall
.ret:
    ret

; cb_load_kern_one(edi = kid) -> eax = 0 or -1
cb_load_kern_one:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 24                 ; [rsp+0]=kid, [rsp+8]=file_sz, [rsp+16]=fd

    mov     [rsp + 0], edi
    lea     r8, [cb_kname_tbl]
    mov     r12, [r8 + rdi*8]
    call    cb_open_kern
    test    rax, rax
    jns     .opened

    lea     rdi, [m_cb_kern_err]
    call    muse_print_str
    mov     rdi, r12
    call    muse_print_str
    lea     rdi, [m_cb_nl]
    call    muse_print_str
    mov     eax, -1
    jmp     .ret

.opened:
    mov     [rsp + 16], rax         ; fd
    mov     rdi, rax
    lea     rsi, [cb_stat_buf]
    mov     eax, SYS_fstat
    syscall
    test    rax, rax
    js      .err_close
    mov     r13, [cb_stat_buf + STAT_ST_SIZE_OFF]
    cmp     r13, 256
    jb      .err_close
    mov     [rsp + 8], r13

    ; +32 KiB zeroed executable guard (instruction prefetch reads past s_endpgm;
    ; a 4 KiB guard faulted at code + 20 KiB on 12-17, and many images are unpadded)
    lea     r14, [r13 + 32768]
    add     r14, 4095
    and     r14, ~4095
    xor     edi, edi
    mov     rsi, r14
    mov     edx, KFD_ALLOC_VRAM_EXEC
    call    kfd_mgpu_alloc_vram
    test    rax, rax
    jz      .err_close
    mov     r15, rax

    mov     rdi, r15
    add     rdi, r13
    mov     rcx, r14
    sub     rcx, r13
    xor     eax, eax
    rep     stosb

    mov     rbx, r15
    mov     rbp, r13
.rd_lp:
    test    rbp, rbp
    jz      .rd_done
    mov     rdi, [rsp + 16]
    mov     rsi, rbx
    mov     rdx, rbp
    mov     eax, SYS_read
    syscall
    test    rax, rax
    jle     .err_close
    add     rbx, rax
    sub     rbp, rax
    jmp     .rd_lp
.rd_done:
    mov     rdi, [rsp + 16]
    mov     eax, SYS_close
    syscall
    sfence

    mov     eax, [rsp + 0]
    lea     rdx, [cb_kern_va]
    mov     [rdx + rax*8], r15

    ; Replicate to GPUs 1..n_gpus-1
    mov     ebx, 1
.rep_lp:
    cmp     ebx, [g_n_gpus]
    jge     .ok
    mov     edi, ebx
    mov     rsi, r14
    mov     edx, KFD_ALLOC_VRAM_EXEC
    call    kfd_mgpu_alloc_vram
    test    rax, rax
    jz      .err_oom
    mov     rdi, rax
    mov     rsi, r15
    mov     rcx, r14
    shr     rcx, 3
    rep     movsq
    sfence
    imul    ecx, ebx, CK_COUNT
    add     ecx, [rsp + 0]
    lea     rdx, [cb_kern_va]
    mov     [rdx + rcx*8], rax
    inc     ebx
    jmp     .rep_lp

.ok:
    xor     eax, eax
    jmp     .ret
.err_close:
    mov     rdi, [rsp + 16]
    mov     eax, SYS_close
    syscall
.err_oom:
    mov     eax, -1
.ret:
    add     rsp, 24
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; ============================================================================
; i32 ergo_cb_init(void) -> eax = 0 or < 0 (idempotent)
; ============================================================================

; ============================================================================
; kstamp: sampled per-kernel GPU timing (runtime stamp mode, kfd_mgpu_stamp_*).
; ergo_kstamp_period = N > 0 and ergo_kstamp_path set before ergo_cb_init: every N-th
; ergo_cb_forward arms stamps after validation; after its final successful sync the
; per-dispatch durations of every GPU are appended to the file. Stamping serializes
; each GPU queue (every stamp has the AQL barrier bit), so a stamped step runs slower
; than an unstamped one; durations include the kernel's launch and the stamp's launch.
;
; File (little-endian):
;   header (64 B): 'KSTAMP01', u32 version 1, u32 n_gpus, u64 ticks_per_s, u32 n_kernels,
;     u32 period, u32 step_rec (64), u32 disp_rec (48), 16 B 0
;   n_kernels x 64 B: u32 ck, char name[60] (NUL-terminated, '.bin' kept)
;   per stamped step:
;     step record (64 B): u32 type 1, u32 step, u32 M, u32 n_tiles, u32 n_decode_reqs,
;       u32 n_lm, u32 lm_start_tok, u32 n_gpus, u64 host_ns_arm, u64 host_ns_end,
;       u32 drops, u32 n_disp, u64 0
;     n_disp dispatch records (48 B): u32 type 2, u16 gpu, u16 ck (0xFFFF = not an engine
;       kernel, e.g. the sampler), u32 index, u32 tag (layer << 8 | phase, layer 255 =
;       LM head / sampler), u32 grid_x, u32 block_x, u64 t_start, u64 t_end (GPU realtime
;       ticks: previous stamp, this stamp), u64 kernel descriptor VA
; ============================================================================

; cb_ks_now -> rax = CLOCK_MONOTONIC ns (clobbers rax only)
cb_ks_now:
    push    rcx
    push    rdx
    push    rsi
    push    rdi
    push    r11
    mov     eax, 228                ; SYS_clock_gettime
    mov     edi, 1                  ; CLOCK_MONOTONIC
    lea     rsi, [cb_ks_ts]
    syscall
    mov     rax, [cb_ks_ts]
    imul    rax, rax, 1000000000
    add     rax, [cb_ks_ts + 8]
    pop     r11
    pop     rdi
    pop     rsi
    pop     rdx
    pop     rcx
    ret

; cb_ks_write(rdi = buf, rsi = len): write all to cb_ks_fd (gives up on error)
cb_ks_write:
    push    rbx
    push    r12
    mov     rbx, rdi
    mov     r12, rsi
.lp:
    test    r12, r12
    jz      .done
    mov     edi, [cb_ks_fd]
    mov     rsi, rbx
    mov     rdx, r12
    mov     eax, 1                  ; SYS_write
    syscall
    cmp     rax, -4                 ; EINTR
    je      .lp
    test    rax, rax
    jle     .done
    add     rbx, rax
    sub     r12, rax
    jmp     .lp
.done:
    pop     r12
    pop     rbx
    ret

; cb_ks_calib_stamp -> rax = GPU 0 realtime ticks of a fresh arm stamp, or 0 on failure
cb_ks_calib_stamp:
    call    kfd_mgpu_stamp_arm
    test    eax, eax
    js      .fail
    call    kfd_mgpu_stamp_disarm
    call    kfd_mgpu_sync_all
    test    rax, rax
    js      .fail
    mov     rax, [g_stamp_vals]
    mov     rax, [rax]              ; GPU 0, slot 0
    ret
.fail:
    call    kfd_mgpu_stamp_disarm
    xor     eax, eax
    ret

; cb_kstamp_init: called at the end of ergo_cb_init. Opens the file, allocates the stamp
; arrays, points the runtime at k_cb_ergo_tstamp, calibrates ticks/s over 200 ms and
; writes the header. On any failure stamping stays off (ergo_kstamp_period = 0).
cb_kstamp_init:
    cmp     dword [ergo_kstamp_period], 0
    je      .ret0
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    mov     rdi, [ergo_kstamp_path]
    test    rdi, rdi
    jz      .off
    mov     esi, 0x241              ; O_WRONLY | O_CREAT | O_TRUNC
    mov     edx, 420                ; 0644
    mov     eax, SYS_open
    syscall
    test    eax, eax
    js      .off
    mov     [cb_ks_fd], eax
    call    kfd_mgpu_stamp_init
    test    eax, eax
    js      .off
    xor     ebx, ebx
.k_lp:
    cmp     ebx, [g_n_gpus]
    jge     .calib
    mov     edi, ebx
    mov     esi, CK_ERGO_TSTAMP
    call    cb_get_kern
    mov     rsi, rax
    mov     edi, ebx
    call    kfd_mgpu_stamp_set_kernel
    inc     ebx
    jmp     .k_lp
.calib:
    call    cb_ks_calib_stamp
    test    rax, rax
    jz      .off
    mov     r13, rax                ; t0
    call    cb_ks_now
    mov     r12, rax                ; h0
    sub     rsp, 16
    mov     qword [rsp], 0
    mov     qword [rsp + 8], 200000000
    mov     rdi, rsp
    xor     esi, esi
    mov     eax, 35                 ; SYS_nanosleep
    syscall
    add     rsp, 16
    call    cb_ks_calib_stamp
    test    rax, rax
    jz      .off
    mov     r15, rax                ; t1
    call    cb_ks_now
    mov     r14, rax                ; h1
    mov     rax, r15
    sub     rax, r13
    jbe     .off
    mov     rcx, 1000000000
    mul     rcx                     ; rdx:rax = dticks * 1e9
    mov     rcx, r14
    sub     rcx, r12
    jbe     .off
    div     rcx
    mov     [cb_ks_tps], rax
    ; header
    lea     rdi, [cb_ks_buf]
    mov     ecx, 64 / 8
    xor     eax, eax
    rep     stosq
    lea     rdi, [cb_ks_buf]
    mov     rax, [ks_magic]
    mov     [rdi + 0], rax
    mov     dword [rdi + 8], 1
    mov     eax, [g_n_gpus]
    mov     [rdi + 12], eax
    mov     rax, [cb_ks_tps]
    mov     [rdi + 16], rax
    mov     dword [rdi + 24], CK_COUNT
    mov     eax, [ergo_kstamp_period]
    mov     [rdi + 28], eax
    mov     dword [rdi + 32], CB_KS_STEP_REC
    mov     dword [rdi + 36], CB_KS_DISP_REC
    ; kernel names
    lea     r12, [cb_ks_buf + 64]
    xor     ebx, ebx
.n_lp:
    cmp     ebx, CK_COUNT
    jge     .n_done
    mov     rdi, r12
    mov     ecx, 64 / 8
    xor     eax, eax
    rep     stosq
    mov     [r12], ebx
    lea     rax, [cb_kname_tbl]
    mov     rsi, [rax + rbx*8]
    lea     rdi, [r12 + 4]
    mov     ecx, 59
.c_lp:
    mov     al, [rsi]
    test    al, al
    jz      .c_done
    mov     [rdi], al
    inc     rsi
    inc     rdi
    dec     ecx
    jnz     .c_lp
.c_done:
    add     r12, 64
    inc     ebx
    jmp     .n_lp
.n_done:
    lea     rdi, [cb_ks_buf]
    mov     rsi, r12
    sub     rsi, rdi
    call    cb_ks_write
    lea     rdi, [m_ks_on]
    call    muse_print_str
    mov     edi, [ergo_kstamp_period]
    call    muse_print_dec
    lea     rdi, [m_ks_on2]
    call    muse_print_str
    mov     rdi, [cb_ks_tps]
    call    muse_print_dec
    lea     rdi, [m_cb_nl]
    call    muse_print_str
    jmp     .ret
.off:
    mov     dword [ergo_kstamp_period], 0
    lea     rdi, [m_ks_off]
    call    muse_print_str
.ret:
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
.ret0:
    ret

; cb_kstamp_begin(rdi = CbFwdArgs*, esi = n_lm): on every ergo_kstamp_period-th forward,
; record the batch shape and arm stamps. Preserves every register.
cb_kstamp_begin:
    cmp     dword [ergo_kstamp_period], 0
    je      .ret0
    push    rax
    push    rcx
    push    rdx
    push    rsi
    push    rdi
    push    r8
    push    r9
    push    r10
    push    r11
    inc     dword [cb_ks_step]
    mov     eax, [cb_ks_step]
    xor     edx, edx
    div     dword [ergo_kstamp_period]
    test    edx, edx
    jnz     .ret
    mov     eax, [rdi + CbFwdArgs.M]
    mov     [cb_ks_hdr + 0], eax
    mov     eax, [rdi + CbFwdArgs.n_tiles]
    mov     [cb_ks_hdr + 4], eax
    mov     eax, [rdi + CbFwdArgs.n_decode_reqs]
    mov     [cb_ks_hdr + 8], eax
    mov     [cb_ks_hdr + 12], esi
    mov     eax, [rdi + CbFwdArgs.lm_start_tok]
    mov     [cb_ks_hdr + 16], eax
    mov     eax, [cb_ks_step]
    mov     [cb_ks_hdr + 20], eax
    call    cb_ks_now
    mov     [cb_ks_t0], rax
    mov     dword [g_stamp_tag], PH_EMBED
    call    kfd_mgpu_stamp_arm
    test    eax, eax
    js      .ret
    mov     dword [cb_ks_on], 1
.ret:
    pop     r11
    pop     r10
    pop     r9
    pop     r8
    pop     rdi
    pop     rsi
    pop     rdx
    pop     rcx
    pop     rax
.ret0:
    ret

; cb_kstamp_end(eax = forward result): disarm; on eax >= 0 (the final sync succeeded)
; append the step's stamps to the file. Preserves every register.
cb_kstamp_end:
    cmp     dword [cb_ks_on], 0
    je      .ret0
    mov     dword [cb_ks_on], 0
    call    kfd_mgpu_stamp_disarm
    test    eax, eax
    js      .ret0
    push    rax
    push    rbx
    push    rcx
    push    rdx
    push    rsi
    push    rdi
    push    r8
    push    r9
    push    r10
    push    r11
    push    r12
    push    r13
    push    r14
    push    r15
    call    cb_ks_harvest
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     r11
    pop     r10
    pop     r9
    pop     r8
    pop     rdi
    pop     rsi
    pop     rdx
    pop     rcx
    pop     rbx
    pop     rax
.ret0:
    ret

; cb_ks_harvest: step record + one record per stamped dispatch of every GPU -> file
cb_ks_harvest:
    lea     r15, [cb_ks_buf + CB_KS_STEP_REC]   ; write cursor
    xor     r13d, r13d                          ; n_disp
    xor     r14d, r14d                          ; drops
    xor     ebx, ebx                            ; gpu
.g_lp:
    cmp     ebx, [g_n_gpus]
    jge     .g_done
    lea     rax, [g_stamp_drops]
    add     r14d, [rax + rbx*4]
    lea     rax, [g_stamp_n]
    mov     r12d, [rax + rbx*4]                 ; n stamps on this GPU
    mov     ecx, 1                              ; k
.k_lp:
    cmp     ecx, r12d
    jge     .g_next
    imul    rsi, rbx, CB_KS_SLOTS
    add     rsi, rcx                            ; slot s
    mov     rdi, rsi
    shl     rdi, 5
    lea     rax, [g_stamp_meta]
    add     rdi, rax                            ; meta
    mov     rax, [g_stamp_vals]
    lea     rsi, [rax + rsi*8]                  ; &vals[s]
    mov     dword [r15 + 0], 2
    mov     [r15 + 4], bx
    mov     [r15 + 8], ecx
    mov     eax, [rdi + 16]
    mov     [r15 + 12], eax                     ; tag
    mov     eax, [rdi + 8]
    mov     [r15 + 16], eax                     ; grid
    mov     eax, [rdi + 12]
    mov     [r15 + 20], eax                     ; block
    mov     rax, [rsi - 8]
    mov     [r15 + 24], rax                     ; t_start = previous stamp
    mov     rax, [rsi]
    mov     [r15 + 32], rax                     ; t_end
    mov     rax, [rdi + 0]
    mov     [r15 + 40], rax                     ; desc VA
    ; ck = index of the desc VA in this GPU's engine kernel table
    mov     word [r15 + 6], 0xFFFF
    imul    r8d, ebx, CK_COUNT
    lea     r9, [cb_kern_va]
    xor     edx, edx
.ck_lp:
    cmp     edx, CK_COUNT
    jge     .ck_done
    lea     r10d, [r8d + edx]
    cmp     rax, [r9 + r10*8]
    je      .ck_hit
    inc     edx
    jmp     .ck_lp
.ck_hit:
    mov     [r15 + 6], dx
.ck_done:
    add     r15, CB_KS_DISP_REC
    inc     r13d
    inc     ecx
    jmp     .k_lp
.g_next:
    inc     ebx
    jmp     .g_lp
.g_done:
    lea     rdi, [cb_ks_buf]
    mov     dword [rdi + 0], 1
    mov     eax, [cb_ks_hdr + 20]
    mov     [rdi + 4], eax                      ; step
    mov     eax, [cb_ks_hdr + 0]
    mov     [rdi + 8], eax                      ; M
    mov     eax, [cb_ks_hdr + 4]
    mov     [rdi + 12], eax                     ; n_tiles
    mov     eax, [cb_ks_hdr + 8]
    mov     [rdi + 16], eax                     ; n_decode_reqs
    mov     eax, [cb_ks_hdr + 12]
    mov     [rdi + 20], eax                     ; n_lm
    mov     eax, [cb_ks_hdr + 16]
    mov     [rdi + 24], eax                     ; lm_start_tok
    mov     eax, [g_n_gpus]
    mov     [rdi + 28], eax
    mov     rax, [cb_ks_t0]
    mov     [rdi + 32], rax
    call    cb_ks_now
    lea     rdi, [cb_ks_buf]
    mov     [rdi + 40], rax
    mov     [rdi + 48], r14d                    ; drops
    mov     [rdi + 52], r13d                    ; n_disp
    mov     qword [rdi + 56], 0
    mov     rsi, r15
    sub     rsi, rdi
    call    cb_ks_write
    ret

ergo_cb_init:
muse_cb_init:
    cmp     dword [cb_inited], 0
    je      .do_init
    xor     eax, eax
    ret
.do_init:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15

    mov     dword [cb_4wg_enabled], 1
    mov     dword [cb_ssq_slot], 0
    mov     dword [cb_lamp_rs_slot], 0
    mov     dword [cb_lamp_ag_slot], 0

    ; 1. Load all kernels
    xor     ebx, ebx
.ld_k:
    cmp     ebx, CK_COUNT
    jge     .alloc_shared
    mov     edi, ebx
    call    cb_load_kern_one
    test    eax, eax
    js      .fail
    inc     ebx
    jmp     .ld_k

.alloc_shared:
    ; 2. Coherent GTT: argmax vals+ids (2 x 64 KiB), shared meta (512 KiB)
    mov     rdi, 131072
    call    kfd_mgpu_alloc_shared
    test    rax, rax
    jz      .fail_oom
    mov     [cb_argmax_vals], rax
    add     rax, 65536
    mov     [cb_argmax_ids], rax

    mov     rdi, CB_SM_SIZE
    call    kfd_mgpu_alloc_shared
    test    rax, rax
    jz      .fail_oom
    mov     [cb_shared_meta], rax

    ; Per-GPU VRAM (CPU-visible): step metadata + block-table mirrors, zeroed to match the zero shadow
    push    rbx
    xor     ebx, ebx
.dm_g:
    cmp     ebx, [g_n_gpus]
    jge     .dm_done
    mov     edi, ebx
    mov     rsi, CB_SM_SIZE
    mov     edx, KFD_ALLOC_VRAM_PUBLIC
    call    kfd_mgpu_alloc_vram
    test    rax, rax
    jz      .dm_oom
    mov     [cb_meta_dev + rbx*8], rax
    mov     edi, ebx
    mov     rsi, CB_BT_BYTES
    mov     edx, KFD_ALLOC_VRAM_PUBLIC
    call    kfd_mgpu_alloc_vram
    test    rax, rax
    jz      .dm_oom
    mov     [cb_bt_full_dev + rbx*8], rax
    mov     rdi, rax
    xor     eax, eax
    mov     ecx, CB_BT_BYTES / 8
    rep     stosq
    mov     edi, ebx
    mov     rsi, CB_BT_BYTES
    mov     edx, KFD_ALLOC_VRAM_PUBLIC
    call    kfd_mgpu_alloc_vram
    test    rax, rax
    jz      .dm_oom
    mov     [cb_bt_swa_dev + rbx*8], rax
    mov     rdi, rax
    xor     eax, eax
    mov     ecx, CB_BT_BYTES / 8
    rep     stosq
    ; F32 embedding table in VRAM (+ the ids buffer); any failure keeps the host gather
    mov     qword [cb_embed_dev + rbx*8], 0
    cmp     dword [ergo_embed_gpu], 0
    je      .dm_next
    cmp     qword [g_ergo_embed_host], 0
    je      .dm_next
    mov     edi, ebx
    mov     rsi, (CB_MAX_M * 4)
    mov     edx, KFD_ALLOC_VRAM_PUBLIC
    call    kfd_mgpu_alloc_vram
    test    rax, rax
    jz      .dm_next
    mov     [cb_ids_dev + rbx*8], rax
    mov     edi, ebx
    mov     rsi, (MS_VOCAB * MS_HIDDEN * 4)
    mov     edx, KFD_ALLOC_VRAM_PUBLIC
    call    kfd_mgpu_alloc_vram
    test    rax, rax
    jz      .dm_next
    mov     [cb_embed_dev + rbx*8], rax
    mov     rdi, rax
    mov     rsi, [g_ergo_embed_host]
    mov     rcx, (MS_VOCAB * MS_HIDDEN * 4 / 8)
    rep     movsq
.dm_next:
    inc     ebx
    jmp     .dm_g
.dm_oom:
    pop     rbx
    jmp     .fail_oom
.dm_done:
    pop     rbx
    sfence

    ; Sticky Lamport poll-timeout word (lamp_err.inc): one u32 in coherent GTT, all GPUs
    ; store / read it at system scope; only a process restart clears it.
    mov     rdi, 4096
    call    kfd_mgpu_alloc_shared
    test    rax, rax
    jz      .fail_oom
    mov     dword [rax], 0
    sfence
    mov     [ergo_lamp_err_va], rax

    ; 3. Per-GPU P2P slabs + Lamport inboxes + paged FP8 KV pool + workspace + kernargs
    xor     ebx, ebx
.gpu_lp:
    cmp     ebx, [g_n_gpus]
    jge     .init_ok

    mov     edi, ebx
    mov     rsi, (64 * 1024 * 1024)
    call    kfd_mgpu_alloc_vram_p2p
    test    rax, rax
    jz      .fail_oom
    lea     rdx, [cb_p2p_a]
    mov     [rdx + rbx*8], rax

    mov     edi, ebx
    mov     rsi, (64 * 1024 * 1024)
    call    kfd_mgpu_alloc_vram_p2p
    test    rax, rax
    jz      .fail_oom
    lea     rdx, [cb_p2p_b]
    mov     [rdx + rbx*8], rax

    ; 3-slot Lamport RS & AG inboxes (192 MiB each, 0x8000 BF16 sentinel)
    mov     edi, ebx
    mov     rsi, (192 * 1024 * 1024)
    call    kfd_mgpu_alloc_vram_p2p
    test    rax, rax
    jz      .fail_oom
    lea     rdx, [cb_lamp_rs]
    mov     [rdx + rbx*8], rax
    mov     rdi, rax
    mov     rax, 0x8000800080008000
    mov     rcx, (192 * 1024 * 1024) / 8
    rep     stosq

    mov     edi, ebx
    mov     rsi, (192 * 1024 * 1024)
    call    kfd_mgpu_alloc_vram_p2p
    test    rax, rax
    jz      .fail_oom
    lea     rdx, [cb_lamp_ag]
    mov     [rdx + rbx*8], rax
    mov     rdi, rax
    mov     rax, 0x8000800080008000
    mov     rcx, (192 * 1024 * 1024) / 8
    rep     stosq
    sfence

    ; Paged FP8 KV pool: 64 layers x (K, V) planes of CB_KV_POOL_PAGES pages (128 GiB at 262144)
    mov     edi, ebx
    mov     rsi, (MS_N_LAYER * CB_KV_FP8_LAYER_B)
    mov     edx, KFD_ALLOC_VRAM
    call    kfd_mgpu_alloc_vram
    test    rax, rax
    jz      .fail_oom
    lea     rdx, [cb_kv_base]
    mov     [rdx + rbx*8], rax

    mov     edi, ebx
    mov     rsi, (MS_N_LAYER * CB_KV_FP8_SC_LAYER_B)
    mov     edx, KFD_ALLOC_VRAM
    call    kfd_mgpu_alloc_vram
    test    rax, rax
    jz      .fail_oom
    lea     rdx, [cb_kv_scale_base]
    mov     [rdx + rbx*8], rax

    ; Workspace slab (CPU-visible: the host writes embedding rows into x_hidden)
    mov     edi, ebx
    mov     rsi, CB_WS_SLAB_B
    mov     edx, KFD_ALLOC_VRAM_PUBLIC
    call    kfd_mgpu_alloc_vram
    test    rax, rax
    jz      .fail_oom
    mov     r12, rax

    mov     edi, ebx
    call    cb_get_ws
    mov     rbp, rax

    %macro CB_SLICE 2
        mov     [rbp + CbGpuWs.%1], r12
        add     r12, (%2)
    %endmacro
    ; M = 4096 (CB_MAX_M), CB_MAX_TILES = 2112 (33,792 tile rows)
    CB_SLICE x_hidden,       (128 * 1024 * 1024)
    CB_SLICE x_norm,         (128 * 1024 * 1024)
    CB_SLICE x_bf16,         ( 64 * 1024 * 1024)
    CB_SLICE qkv_out,        ( 40 * 1024 * 1024)
    CB_SLICE q_rot,          ( 32 * 1024 * 1024)
    CB_SLICE attn_out_bf16,  ( 16 * 1024 * 1024)
    CB_SLICE br_f32,         (128 * 1024 * 1024)
    CB_SLICE sh_f32,         (128 * 1024 * 1024)
    CB_SLICE router_logits,  (  4 * 1024 * 1024)
    CB_SLICE topk_ids,       (128 * 1024)
    CB_SLICE topk_weights,   (128 * 1024)
    CB_SLICE moe_pre_q4,     ( 32 * 1024 * 1024)    ; TEP4 MXFP8: 4096 x 8192
    CB_SLICE moe_pre_sc,     (  1 * 1024 * 1024)
    CB_SLICE tile_local_e,   ( 16 * 1024)
    CB_SLICE tile_tok_ids,   (256 * 1024)
    CB_SLICE tok_tile_slot,  (128 * 1024)
    CB_SLICE meta,           (  4 * 1024)
    CB_SLICE tile_mid_q4,    (152 * 1024 * 1024)    ; TEP4 MXFP8: <= 38912 rows x 4096 (BM 64 at M 4096: 8M + 64*63 = 36800)
    CB_SLICE tile_mid_sc,    (  6 * 1024 * 1024)
    CB_SLICE tile_dn_f32,    (1056 * 1024 * 1024)
    CB_SLICE ffn_mid,        (128 * 1024 * 1024)
    CB_SLICE ffn_mid_bf16,   ( 64 * 1024 * 1024)
    CB_SLICE logits,         (512 * 1024 * 1024)
    CB_SLICE sk_partials,    (640 * 1024 * 1024)
    CB_SLICE sk_tile_done,   ( 64 * 1024)
    CB_SLICE ssq_scratch,    (  8 * 1024)
    %unmacro CB_SLICE 2

    ; Zero self-resetting sk_tile_done[16384] once at init (CPU-mapped VRAM)
    mov     rdi, [rbp + CbGpuWs.sk_tile_done]
    xor     eax, eax
    mov     ecx, (64 * 1024 / 8)
    rep stosq

    ; ssq_scratch[2048] = 0x80000000 (-0.0f sentinel of the fused 1-hop AR kernels)
    mov     rdi, [rbp + CbGpuWs.ssq_scratch]
    mov     eax, 0x80000000
    mov     ecx, (8 * 1024 / 4)
    rep stosd

    ; Local VRAM kernarg ring
    mov     edi, ebx
    mov     rsi, CB_KA_POOL_SZ
    mov     edx, KFD_ALLOC_VRAM_PUBLIC
    call    kfd_mgpu_alloc_vram
    test    rax, rax
    jz      .fail_oom
    mov     [rbp + CbGpuWs.kernargs], rax
    mov     qword [rbp + CbGpuWs.ka_cursor], 0

    inc     ebx
    jmp     .gpu_lp

.init_ok:
    call    cb_kstamp_init          ; no-op unless ergo_kstamp_period > 0
    mov     dword [cb_inited], 1
    lea     rdi, [m_cb_init_ok]
    call    muse_print_str
    xor     eax, eax
    jmp     .ret

.fail_oom:
    mov     eax, -12
.fail:
    push    rax
    lea     rdi, [m_cb_init_err]
    call    muse_print_str
    pop     rax
    push    rax
    mov     rdi, rax
    neg     rdi
    call    muse_print_dec
    lea     rdi, [m_cb_nl]
    call    muse_print_str
    pop     rax
.ret:
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret


; ============================================================================
; Compact Dispatch Helpers for BF16 GEMM (sk=1), RMSNorm, and 8-GPU Argmax
; ============================================================================

; cb_disp_gemm_bf16(edi=g, rsi=C_out, rdx=A_bf16, rcx=B_bf16, r8d=M, r9d=N, [rsp+8]=K)
cb_disp_gemm_bf16:
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 24
    mov     ebx, edi                ; g
    mov     r12, rsi                ; C_out
    mov     r13, rdx                ; A_bf16
    mov     r14, rcx                ; B_bf16
    mov     [rsp + 0], r8d          ; M
    mov     [rsp + 4], r9d          ; N
    mov     eax, [rsp + 24 + 40 + 8] ; K (5 pushes=40, sub=24, ret=8)
    mov     [rsp + 8], eax

    mov     edi, ebx
    mov     esi, CK_GEMM_BF16_N128
    call    cb_get_kern
    mov     r15, rax

    mov     edi, ebx
    mov     esi, 48
    call    cb_alloc_ka
    mov     [rax + 0x00], r12
    mov     [rax + 0x08], r13
    mov     [rax + 0x10], r14
    mov     ecx, [rsp + 0]
    mov     [rax + 0x18], ecx       ; M
    mov     edx, [rsp + 4]
    mov     [rax + 0x1C], edx       ; N
    mov     r8d, [rsp + 8]
    mov     [rax + 0x20], r8d       ; K
    mov     dword [rax + 0x24], 1   ; split_k = 1
    mov     qword [rax + 0x28], 0

    ; grid_x = ((M+15)>>4) * ((N+127)>>7) * 128
    add     ecx, 15
    shr     ecx, 4
    add     edx, 127
    shr     edx, 7
    imul    ecx, edx
    shl     ecx, 7
    mov     edi, ebx
    mov     rsi, r15
    mov     rdx, rax
    mov     r8d, 128
    mov     r9d, 55296
    call    kfd_mgpu_enqueue

    add     rsp, 24
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret

; ============================================================================
; High-BW Dense BF16 TDM GEMM (M_TILE=32, N_TILE=128, dynamic Split-K, opt BF16)
; cb_disp_gemm_bf16_opt(edi=g, rsi=C_out, rdx=A_bf16, rcx=B_bf16,
; r8d=M, r9d=N, [rsp+8]=K, [rsp+16]=out_bf16)
; ============================================================================
cb_disp_gemm_bf16_opt:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 32
    ; [rsp+0]=M, [rsp+4]=N, [rsp+8]=K, [rsp+12]=out_bf16, [rsp+16]=sk, [rsp+20]=base_wgs
    mov     ebx, edi                ; g
    mov     r12, rsi                ; C_out
    mov     r13, rdx                ; A_bf16
    mov     r14, rcx                ; B_bf16
    mov     [rsp + 0], r8d          ; M
    mov     [rsp + 4], r9d          ; N
    ; 6 pushes = 48, sub 32 = 80, ret = 8 -> arg7 at [rsp+88], arg8 at [rsp+96]
    mov     eax, [rsp + 88]
    mov     [rsp + 8], eax          ; K
    mov     eax, [rsp + 96]
    mov     [rsp + 12], eax         ; out_bf16 (0=F32, 1=BF16)

    ; Select M_TILE=64, N_TILE=64 (CK_GEMM_BF16_M64_N64, 27 KiB LDS -> 2 WGs/CU!) for ALL M >= 48!
    ; At M=512: qkvg (N=2304) gets 288 WGs at sk=1 (ZERO k_cb_reduce_splitk!),
    ; B_rtr (N=768) gets 192 WGs at sk=2 (2x less Split-K traffic!).
    ; M_TILE=32, N_TILE=128 (CK_GEMM_BF16_M32) when M >= 24, else M_TILE=16.
    ; [rsp+24] = tile_mode (0=M16_N128, 1=M32, 2=M64_N128, 3=M64_N64, 4=M64_N64_AB, 5=M16_N64_AB)
    mov     ecx, [rsp + 0]
%ifdef MS_SPX_TP4
    ; Empirically optimal 256-CU gfx1250 SPX BF16 tile selection (cold HBM4 rotating B pool):
    ; - M <= 16 (or rtr_pexp N<=1280 & M<=64) with N%64==0: M16_N64_AB (96 VGPRs, 34.5 KiB LDS, f=0/1!)
    ; - M >= 17 with N%64==0 & K>=128 & (out_bf16==0 || (M<=192 && N==8192)): M64_N64_AB (sk>=2 when out_bf16=1!)
    ; - Fallback (e.g. N%64!=0 LM head): M16_N128 / M64_N128 / M64_N64
    test    dword [rsp + 4], 63
    jnz     .tp4_non_ab
    cmp     ecx, 17
    jl      .use_m16_ab
    cmp     dword [rsp + 4], 1280
    ja      .tp4_chk_m64_ab
    cmp     ecx, 64
    jbe     .use_m16_ab
.tp4_chk_m64_ab:
    cmp     dword [rsp + 8], 128
    jb      .tp4_non_ab
    cmp     dword [rsp + 12], 0
    je      .use_m64_ab
    cmp     ecx, 192
    ja      .tp4_non_ab
    cmp     dword [rsp + 4], 8192
    je      .use_m64_ab
.tp4_non_ab:
    cmp     ecx, 17
    jl      .use_m16
    cmp     dword [rsp + 4], 8192
    jae     .use_m64_n128
    cmp     dword [rsp + 4], 2048
    jne     .use_m64_n64
    cmp     ecx, 256
    jae     .use_m64_n128
    jmp     .use_m64_n64
.use_m16_ab:
    mov     dword [rsp + 24], 5
    add     ecx, 15
    shr     ecx, 4                  ; m_tiles = (M + 15) >> 4
    mov     edx, [rsp + 4]
    add     edx, 63
    shr     edx, 6                  ; n_tiles = (N + 63) >> 6
    imul    ecx, edx
    mov     [rsp + 20], ecx         ; base_wgs
    jmp     .wgs_ready
.use_m64_ab:
    mov     dword [rsp + 24], 4
    add     ecx, 63
    shr     ecx, 6                  ; m_tiles = (M + 63) >> 6
    mov     edx, [rsp + 4]
    add     edx, 63
    shr     edx, 6                  ; n_tiles = (N + 63) >> 6
    imul    ecx, edx
    mov     [rsp + 20], ecx         ; base_wgs
    jmp     .wgs_ready
%else
    cmp     ecx, 48
    jl      .chk_m32
    jmp     .use_m64_n64
%endif
.use_m64_n128:
    mov     dword [rsp + 24], 2
    add     ecx, 63
    shr     ecx, 6                  ; m_tiles = (M + 63) >> 6
    jmp     .mtiles_n128
.use_m64_n64:
    mov     dword [rsp + 24], 3
    add     ecx, 63
    shr     ecx, 6                  ; m_tiles = (M + 63) >> 6
    mov     edx, [rsp + 4]
    add     edx, 63
    shr     edx, 6                  ; n_tiles = (N + 63) >> 6
    imul    ecx, edx
    mov     [rsp + 20], ecx         ; base_wgs
    jmp     .wgs_ready
.chk_m32:
    cmp     ecx, 24
    jl      .use_m16
    mov     dword [rsp + 24], 1
    add     ecx, 31
    shr     ecx, 5                  ; m_tiles = (M + 31) >> 5
    jmp     .mtiles_n128
.use_m16:
    mov     dword [rsp + 24], 0
    add     ecx, 15
    shr     ecx, 4                  ; m_tiles = (M + 15) >> 4
.mtiles_n128:
    mov     edx, [rsp + 4]
    add     edx, 127
    shr     edx, 7
    imul    ecx, edx
    mov     [rsp + 20], ecx         ; base_wgs
.wgs_ready:

    ; Dynamic split_k selection: target >= 160 WGs when tile_mode == 2 && K >= 4096,
    ; else target >= 96 WGs across 96 CUs.
    mov     r15d, 1                 ; sk = 1
    ; Check (M * N) % 256 == 0 (required by k_cb_reduce_splitk)
    mov     eax, [rsp + 0]
    imul    eax, [rsp + 4]
    test    eax, 255
    jnz     .sk_chosen
    mov     ebp, eax                ; ebp = total_elems = M * N
%ifdef MS_SPX_TP4
    ; Cold HBM4 optimal target on 256-CU gfx1250 SPX: target >= 512 WGs (capped at sk <= 8)
    ; Saturates all 256 CUs at M=8..256 (4.1x faster cold qkvg, 2.5x o_proj/rtr_pexp!)
    ; while large-M (M>=512) naturally stays sk=1 with zero reduce overhead!
    mov     r10d, 512
%else
    mov     r10d, 96
    cmp     dword [rsp + 24], 2
    jb      .sk_try
    cmp     dword [rsp + 8], 4096
    jb      .sk_try
    mov     r10d, 192
%endif
.sk_try:
    mov     eax, ecx
    imul    eax, r15d
    cmp     eax, r10d
    jge     .sk_chosen
%ifdef MS_SPX_TP4
    cmp     r15d, 8
    jl      .sk_cap_ok
    cmp     r15d, 16
    jge     .sk_chosen
    ; Allow sk=16 for M16_AB_SK when base_wgs*sk < 256 (e.g. rtr_preexp N=1280 M<=16 -> 320 WGs)
    cmp     dword [rsp + 24], 5
    jne     .sk_chosen
    cmp     eax, 256
    jge     .sk_chosen
.sk_cap_ok:
%else
    cmp     r15d, 16
    jge     .sk_chosen
%endif
    ; Check K % (64 * sk * 2) == 0 (and K >= 128 * (2 * sk) for M64_N64_AB & M16_N64_AB_SK)
    mov     edx, r15d
    shl     edx, 7                  ; 128 * sk = 64 * (2 * sk)
    dec     edx
    test    [rsp + 8], edx
    jnz     .sk_chosen
    cmp     dword [rsp + 24], 4
    jb      .sk_ab_ok
    mov     edx, r15d
    shl     edx, 8                  ; 256 * sk = 128 * (2 * sk)
    cmp     [rsp + 8], edx
    jb      .sk_chosen
.sk_ab_ok:
    ; Check total_elems * (2 * sk) * 4 <= sk_partials budget (48 MiB TP4 / 32 MiB TP8)
    mov     eax, ebp
    imul    eax, r15d
    shl     eax, 3                  ; total_elems * (2 * sk) * 4
%ifdef MS_SPX_TP4
    cmp     eax, (96 * 1024 * 1024)
%else
    cmp     eax, (32 * 1024 * 1024)
%endif
    ja      .sk_chosen
    shl     r15d, 1
    jmp     .sk_try
.sk_chosen:
    mov     [rsp + 16], r15d        ; sk

    mov     edi, ebx
    call    cb_get_ws
    mov     rbp, rax                ; rbp = CbGpuWs*

    mov     edi, ebx
    mov     esi, CK_GEMM_BF16_N128
    cmp     dword [rsp + 24], 0
    je      .got_kid
    mov     esi, CK_GEMM_BF16_M32
    cmp     dword [rsp + 24], 1
    je      .got_kid
    mov     esi, CK_GEMM_BF16_M64
    cmp     dword [rsp + 24], 2
    je      .got_kid
    mov     esi, CK_GEMM_BF16_M64_N64
%ifdef MS_SPX_TP4
    cmp     dword [rsp + 24], 3
    je      .got_kid
    mov     esi, CK_GEMM_BF16_M64_AB
    cmp     dword [rsp + 24], 4
    je      .got_kid
    mov     esi, CK_GEMM_BF16_M16_AB
    cmp     dword [rsp + 16], 1
    jle     .got_kid
    ; Single-pass self-reducing atomic Split-K (eliminates k_cb_reduce_splitk + AQL barrier)
    mov     esi, CK_GEMM_BF16_M16_AB_SK
    call    cb_get_kern
    mov     r15, rax

    mov     edi, ebx
    mov     esi, 64
    call    cb_alloc_ka
    mov     [rax + 0x00], r12       ; final C_out
    mov     [rax + 0x08], r13       ; A
    mov     [rax + 0x10], r14       ; B
    mov     ecx, [rsp + 0]
    mov     [rax + 0x18], ecx       ; M
    mov     ecx, [rsp + 4]
    mov     [rax + 0x1C], ecx       ; N
    mov     ecx, [rsp + 8]
    mov     [rax + 0x20], ecx       ; K
    mov     ecx, [rsp + 16]
    mov     [rax + 0x24], ecx       ; split_k
    mov     ecx, [rsp + 12]
    mov     [rax + 0x28], ecx       ; flags = out_bf16
    mov     dword [rax + 0x2C], 0
    mov     rdx, [rbp + CbGpuWs.sk_partials]
    mov     [rax + 0x30], rdx       ; sk_partials
    mov     rdx, [rbp + CbGpuWs.sk_tile_done]
    mov     [rax + 0x38], rdx       ; tile_done (self-resetting)

    mov     ecx, [rsp + 20]
    imul    ecx, [rsp + 16]
    shl     ecx, 5                  ; base_wgs * sk * 32
    mov     edi, ebx
    mov     rsi, r15
    mov     rdx, rax
    mov     r8d, 32
    mov     r9d, 34560
    call    kfd_mgpu_enqueue
    jmp     .opt_done
%else
    ; A2 and B4 produce F32. The AB kernel uses the same tile and split-K
    ; partition, with one wave per tile and three pairs of LDS panels.
    cmp     dword [rsp + 12], 0
    jne     .got_kid
    cmp     dword [rsp + 8], MS_HIDDEN
    jne     .got_kid
    cmp     dword [rsp + 4], (2 * MS_Q_DIM_PER_GPU + 2 * MS_KV_DIM_PER_GPU)
    je      .use_ab
    cmp     dword [rsp + 4], (256 + MS_PRE_EXP_PER_GPU)
    jne     .got_kid
.use_ab:
    mov     dword [rsp + 24], 4
    mov     esi, CK_GEMM_BF16_M64_AB
%endif
.got_kid:
    call    cb_get_kern
    mov     r15, rax

    mov     edi, ebx
    mov     esi, 48
    call    cb_alloc_ka
    ; Determine C_out and flags:
    ; If sk == 1 && use_m32 == 1: write directly to C_out with flags = out_bf16 (ZERO k_f32_to_bf16!)
    ; Else if sk == 1 && out_bf16 == 0: write directly to C_out with flags = 0
    ; Else: write F32 partials to ws.sk_partials with flags = 0
    cmp     dword [rsp + 16], 1
    jne     .use_partials
    cmp     dword [rsp + 24], 0
    jne     .direct_m32
    cmp     dword [rsp + 12], 0
    jne     .use_partials
    mov     [rax + 0x00], r12
    mov     qword [rax + 0x28], 0
    jmp     .ka_rest
.direct_m32:
    mov     [rax + 0x00], r12
    mov     ecx, [rsp + 12]
    mov     [rax + 0x28], ecx       ; flags = out_bf16 (0=F32, 1=BF16)
    mov     dword [rax + 0x2C], 0
    jmp     .ka_rest
.use_partials:
    mov     rdx, [rbp + CbGpuWs.sk_partials]
    mov     [rax + 0x00], rdx
    mov     qword [rax + 0x28], 0
.ka_rest:
    mov     [rax + 0x08], r13
    mov     [rax + 0x10], r14
    mov     ecx, [rsp + 0]
    mov     [rax + 0x18], ecx       ; M
    mov     ecx, [rsp + 4]
    mov     [rax + 0x1C], ecx       ; N
    mov     ecx, [rsp + 8]
    mov     [rax + 0x20], ecx       ; K
    mov     ecx, [rsp + 16]
    mov     [rax + 0x24], ecx       ; split_k

    ; grid_x = base_wgs * sk * block_x (32 for AB, 64 for M64_N64, 128 otherwise)
    mov     ecx, [rsp + 20]
    imul    ecx, [rsp + 16]
    cmp     dword [rsp + 24], 5
    je      .enq_m16_ab
    cmp     dword [rsp + 24], 4
    je      .enq_ab
    cmp     dword [rsp + 24], 3
    je      .enq_n64
    ja      .enq_ab
    shl     ecx, 7
    mov     r8d, 128
    mov     r9d, 55296
    jmp     .enq_do
.enq_m16_ab:
    shl     ecx, 5
    mov     r8d, 32
    mov     r9d, 34560
    jmp     .enq_do
.enq_ab:
    shl     ecx, 5
    mov     r8d, 32
    mov     r9d, 55296
    jmp     .enq_do
.enq_n64:
    shl     ecx, 6
    mov     r8d, 64
    mov     r9d, 27648
.enq_do:
    mov     edi, ebx
    mov     rsi, r15
    mov     rdx, rax
    call    kfd_mgpu_enqueue

    ; If sk > 1: dispatch k_cb_reduce_splitk (ws.sk_partials -> C_out, out_bf16)
    cmp     dword [rsp + 16], 1
    jg      .do_reduce_sk
    ; If use_m32 == 1: BF16 output already written directly by k_cb_gemm_bf16_m32_n128_tdm!
    cmp     dword [rsp + 24], 0
    jne     .opt_done
    ; If sk == 1 && out_bf16 == 1 && use_m32 == 0: dispatch k_f32_to_bf16
    cmp     dword [rsp + 12], 0
    je      .opt_done

    mov     edi, ebx
    mov     esi, CK_F32_TO_BF16
    call    cb_get_kern
    mov     r15, rax
    mov     edi, ebx
    mov     esi, 32
    call    cb_alloc_ka
    mov     [rax + 0x00], r12
    mov     rdx, [rbp + CbGpuWs.sk_partials]
    mov     [rax + 0x08], rdx
    mov     ecx, [rsp + 0]
    imul    ecx, [rsp + 4]
    mov     [rax + 0x10], ecx
    mov     dword [rax + 0x14], 0
    mov     qword [rax + 0x18], 0
    shr     ecx, 1
    mov     edi, ebx
    mov     rsi, r15
    mov     rdx, rax
    mov     r8d, 64
    xor     r9d, r9d
    call    kfd_mgpu_enqueue
    jmp     .opt_done

.do_reduce_sk:

    mov     edi, ebx
    mov     esi, CK_REDUCE_SPLITK
    call    cb_get_kern
    mov     r15, rax

    mov     edi, ebx
    mov     esi, 32
    call    cb_alloc_ka
    mov     [rax + 0x00], r12       ; out_ptr
    mov     rdx, [rbp + CbGpuWs.sk_partials]
    mov     [rax + 0x08], rdx       ; partials_ptr
    mov     ecx, [rsp + 0]
    imul    ecx, [rsp + 4]          ; total_elems = M * N
    mov     [rax + 0x10], ecx
    mov     edx, [rsp + 16]
    mov     [rax + 0x14], edx       ; split_k
    mov     edx, [rsp + 12]
    mov     [rax + 0x18], edx       ; out_bf16
    mov     dword [rax + 0x1C], 0

    ; grid_x = ((total_elems + 255) >> 8) * 64 = (total_elems >> 8) << 6
    add     ecx, 255
    shr     ecx, 8
    shl     ecx, 6
    mov     edi, ebx
    mov     rsi, r15
    mov     rdx, rax
    mov     r8d, 64
    xor     r9d, r9d
    call    kfd_mgpu_enqueue

.opt_done:
    add     rsp, 32
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret



; ============================================================================
; Zero-Barrier Lamport BF16 Packed XGMI Collectives + Fused Epilogues!
; Eliminates ALL 372 cb_xgmi_barrier calls/step (0 barriers/layer!)
; 3-slot rotating P2P inbox ring with immediate self-clear -> 100% safe for
; variable M (1..1024) and 100% deadlock-free!
; ============================================================================

; cb_next_rs_slot -> eax = slot << 26 (TP4: 64 MiB/slot) | slot << 25 (TP8: 32 MiB/slot)
cb_next_rs_slot:
    mov     eax, [cb_lamp_rs_slot]
    lea     ecx, [eax + 1]
    cmp     ecx, 3
    jb      .ok
    xor     ecx, ecx
.ok:
    mov     [cb_lamp_rs_slot], ecx
%ifdef MS_SPX_TP4
    shl     eax, 26
%else
    shl     eax, 25
%endif
    ret

; cb_next_ag_slot -> eax = slot << 26 (TP4: 64 MiB/slot) | slot << 25 (TP8: 32 MiB/slot)
cb_next_ag_slot:
    mov     eax, [cb_lamp_ag_slot]
    lea     ecx, [eax + 1]
    cmp     ecx, 3
    jb      .ok
    xor     ecx, ecx
.ok:
    mov     [cb_lamp_ag_slot], ecx
%ifdef MS_SPX_TP4
    shl     eax, 26
%else
    shl     eax, 25
%endif
    ret

; cb_next_ssq_slot -> eax = cur_ssq_off (slot*2048), edx = clr_ssq_off (((slot+2)%3)*2048)
cb_next_ssq_slot:
    mov     eax, [cb_ssq_slot]
    lea     ecx, [eax + 1]
    cmp     ecx, 3
    jb      .s_ok
    xor     ecx, ecx
.s_ok:
    mov     [cb_ssq_slot], ecx
    lea     edx, [eax + 2]
    cmp     edx, 3
    jb      .c_ok
    sub     edx, 3
.c_ok:
    shl     eax, 11                 ; * 2048
    shl     edx, 11                 ; * 2048
    ret

; cb_lamp_rs_push_ag(edi = M, esi = col_shift, edx = rs_slot_off, ecx = ag_slot_off)
; Stage 1: k_cb_lamp_push_rs_bf16 (non-blocking 7-peer push)
; Stage 2: k_cb_lamp_rs_push_ag_bf16 (poll RS + det 0..7 reduce -> local p2p_b + 7-peer AG push + clear RS)
cb_lamp_rs_push_ag:
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 16
    mov     r12d, edi               ; M
    mov     r13d, esi               ; col_shift
    mov     [rsp + 0], edx          ; rs_slot_off
    mov     [rsp + 4], ecx          ; ag_slot_off

    ; Stage 1: Push local cb_p2p_a[g] slices -> peers' cb_lamp_rs[p]
    xor     ebx, ebx
.push_lp:
    cmp     ebx, [g_n_gpus]
    jge     .rs_stage
    mov     edi, ebx
    mov     esi, CK_LAMP_PUSH_RS
    call    cb_get_kern
    mov     r14, rax

    mov     edi, ebx
    mov     esi, 96
    call    cb_alloc_ka
    xor     ecx, ecx
.cp1:
    mov     rdx, [cb_lamp_rs + rcx*8]
    mov     [rax + rcx*8], rdx
    inc     ecx
    cmp     ecx, 8
    jl      .cp1
    mov     rdx, [cb_p2p_a + rbx*8]
    mov     [rax + 0x40], rdx
    mov     [rax + 0x48], ebx
    mov     [rax + 0x4C], r12d
    mov     [rax + 0x50], r13d
    mov     edx, [rsp + 0]
    mov     [rax + 0x54], edx
    mov     qword [rax + 0x58], 0

    mov     ecx, r12d
    test    r13d, r13d
    jz      .p_sh0
    shl     ecx, 1
.p_sh0:
%ifdef MS_SPX_TP4
    shl     ecx, 7
%else
    shl     ecx, 6
%endif
    mov     edi, ebx
    mov     rsi, r14
    mov     rdx, rax
    mov     r8d, 64
    xor     r9d, r9d
    call    kfd_mgpu_enqueue_norel
    inc     ebx
    jmp     .push_lp

.rs_stage:
    ; Stage 2: Poll RS inbox + det 0..7 sum -> local cb_p2p_b[g] + push peers' cb_lamp_ag[p] + clear RS
    xor     ebx, ebx
.rs_lp:
    cmp     ebx, [g_n_gpus]
    jge     .done
    mov     edi, ebx
    mov     esi, CK_LAMP_RS_PUSH_AG
    call    cb_get_kern
    mov     r14, rax

    mov     edi, ebx
    mov     esi, 128
    call    cb_alloc_ka
    xor     ecx, ecx
.cp2:
    mov     rdx, [cb_lamp_ag + rcx*8]
    mov     [rax + rcx*8], rdx
    inc     ecx
    cmp     ecx, 8
    jl      .cp2
    mov     rdx, [cb_lamp_rs + rbx*8]
    mov     [rax + 0x40], rdx
    mov     rdx, [cb_p2p_a + rbx*8]
    mov     [rax + 0x48], rdx
    mov     rdx, [cb_p2p_b + rbx*8]
    mov     [rax + 0x50], rdx
    mov     [rax + 0x58], ebx
    mov     [rax + 0x5C], r12d
    mov     [rax + 0x60], r13d
    mov     edx, [rsp + 0]
    mov     [rax + 0x64], edx
    mov     edx, [rsp + 4]
    mov     [rax + 0x68], edx
    mov     dword [rax + 0x6C], 0
    mov     rdx, [ergo_lamp_err_va]
    mov     [rax + 0x70], rdx       ; lamp_err

    mov     ecx, r12d
    test    r13d, r13d
    jz      .r_sh0
    shl     ecx, 1
.r_sh0:
%ifdef MS_SPX_TP4
    shl     ecx, 7
%else
    shl     ecx, 6
%endif
    mov     edi, ebx
    mov     rsi, r14
    mov     rdx, rax
    mov     r8d, 64
    xor     r9d, r9d
    call    kfd_mgpu_enqueue
    inc     ebx
    jmp     .rs_lp

.done:
    add     rsp, 16
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret


; cb_lamp_bcast8k(edi = M, edx = rs_slot_off)
; 1-Hop direct 4-GPU 8K BF16 broadcast push from cb_p2p_a[g] -> peers' cb_lamp_rs[p] (M <= 64)
cb_lamp_bcast8k:
    push    rbx
    push    r12
    push    r13
    push    r14
    mov     r12d, edi               ; M
    mov     r13d, edx               ; rs_slot_off
    xor     ebx, ebx
.lp:
    cmp     ebx, [g_n_gpus]
    jge     .done
    mov     edi, ebx
    mov     esi, CK_LAMP_BCAST8K
    call    cb_get_kern
    mov     r14, rax

    mov     edi, ebx
    mov     esi, 96
    call    cb_alloc_ka
    xor     ecx, ecx
.cp:
    mov     rdx, [cb_lamp_rs + rcx*8]
    mov     [rax + rcx*8], rdx
    inc     ecx
    cmp     ecx, 8
    jl      .cp
    mov     rdx, [cb_p2p_a + rbx*8]
    mov     [rax + 0x40], rdx
    mov     [rax + 0x48], ebx
    mov     [rax + 0x4C], r12d
    mov     dword [rax + 0x50], 0
    mov     [rax + 0x54], r13d
    mov     qword [rax + 0x58], 0

    mov     ecx, r12d
    shl     ecx, 10                 ; M * 16 * 64
    mov     edi, ebx
    mov     rsi, r14
    mov     rdx, rax
    mov     r8d, 64
    xor     r9d, r9d
    call    kfd_mgpu_enqueue_norel
    inc     ebx
    jmp     .lp
.done:
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret

; cb_ar_8k_bf16_to_f32(edi = M, esi = dst_ws_off)
; ZERO-BARRIER Lamport 8K BF16 RS + AG -> ws[g] + dst_ws_off (f32[M, 8192])
cb_ar_8k_bf16_to_f32:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    sub     rsp, 16
    mov     r12d, edi               ; M
    mov     r13d, esi               ; dst_ws_off

    call    cb_next_rs_slot
    mov     [rsp + 0], eax          ; rs_slot_off

    ; fault injection (test only): on the N-th call rank 3 withholds its fused AR dispatch
    mov     dword [cb_fault_skip_now], 0
    mov     eax, [ergo_fault_lamp_skip]
    test    eax, eax
    jz      .no_fault
    inc     dword [cb_fault_ar_calls]
    cmp     eax, [cb_fault_ar_calls]
    jne     .no_fault
    mov     dword [cb_fault_skip_now], 1
.no_fault:

%ifdef MS_SPX_TP4
    ; 1-Hop Direct 4-GPU Lamport AR->F32 for M <= 32 (c=1..4 DFlash2)
    cmp     r12d, 32
    ja      .df_2hop
    cmp     dword [cb_4wg_enabled], 0
    je      .df_ar1_2kern
    ; Single-dispatch fused Bcast8K + Poll + Self-Clear + AR->F32
    xor     ebx, ebx
.df_ar1_fus_lp:
    cmp     ebx, [g_n_gpus]
    jge     .done
    mov     edi, ebx
    call    cb_get_ws
    mov     rbp, rax
    cmp     dword [cb_fault_skip_now], 0
    je      .df_fus_go
    cmp     ebx, 3
    jne     .df_fus_go
    inc     ebx                     ; injected fault: rank 3 skips this collective
    jmp     .df_ar1_fus_lp
.df_fus_go:
    mov     edi, ebx
    mov     esi, CK_LAMP_AR1HOP_8K_F32_FUSED
    call    cb_get_kern
    mov     r14, rax

    mov     edi, ebx
    mov     esi, 112
    call    cb_alloc_ka
    xor     ecx, ecx
.df_fus_cp:
    mov     rdx, [cb_lamp_rs + rcx*8]
    mov     [rax + rcx*8], rdx
    inc     ecx
    cmp     ecx, 8
    jl      .df_fus_cp
    mov     rdx, [cb_p2p_a + rbx*8]
    mov     [rax + 0x40], rdx
    mov     rdx, [rbp + r13]
    mov     [rax + 0x48], rdx       ; dst_out (f32[M, 8192])
    mov     [rax + 0x50], ebx       ; my_rank
    mov     [rax + 0x54], r12d      ; M
    mov     edx, [rsp + 0]
    mov     [rax + 0x58], edx       ; rs_slot_off
    mov     dword [rax + 0x5C], 0
    mov     rdx, [ergo_lamp_err_va]
    mov     [rax + 0x60], rdx       ; lamp_err

    mov     ecx, r12d
    shl     ecx, 10                 ; 8 * M * 128
    mov     edi, ebx
    mov     rsi, r14
    mov     rdx, rax
    mov     r8d, 128
    xor     r9d, r9d
    call    kfd_mgpu_enqueue
    inc     ebx
    jmp     .df_ar1_fus_lp
.df_ar1_2kern:
    mov     edi, r12d
    mov     edx, [rsp + 0]
    call    cb_lamp_bcast8k

    xor     ebx, ebx
.df_ar1_lp:
    cmp     ebx, [g_n_gpus]
    jge     .done
    mov     edi, ebx
    call    cb_get_ws
    mov     rbp, rax
    mov     edi, ebx
    mov     esi, CK_LAMP_AR1HOP_8K_F32
    call    cb_get_kern
    mov     r14, rax

    mov     edi, ebx
    mov     esi, 48
    call    cb_alloc_ka
    mov     rdx, [cb_lamp_rs + rbx*8]
    mov     [rax + 0x00], rdx
    mov     rdx, [cb_p2p_a + rbx*8]
    mov     [rax + 0x08], rdx
    mov     rdx, [rbp + r13]
    mov     [rax + 0x10], rdx       ; dst_out (f32[M, 8192])
    mov     [rax + 0x18], ebx       ; my_rank
    mov     [rax + 0x1C], r12d      ; M
    mov     edx, [rsp + 0]
    mov     [rax + 0x20], edx       ; rs_slot_off
    mov     dword [rax + 0x24], 0
    mov     rdx, [ergo_lamp_err_va]
    mov     [rax + 0x28], rdx       ; lamp_err

    mov     ecx, r12d
    shl     ecx, 10                 ; 8 * M * 128
    mov     edi, ebx
    mov     rsi, r14
    mov     rdx, rax
    mov     r8d, 128
    xor     r9d, r9d
    call    kfd_mgpu_enqueue
    inc     ebx
    jmp     .df_ar1_lp
.df_2hop:
%endif
    call    cb_next_ag_slot
    mov     [rsp + 4], eax          ; ag_slot_off
%ifdef MS_SPX_TP4
    ; One-dispatch two-hop AR (RS push, RS reduce + AG push, AG consume in one persistent grid);
    ; same inboxes, slots, BF16 rounding and 0..3 order as the three-kernel path below.
    cmp     dword [cb_ar2_fused_on], 0
    je      .df_2hop_3k
    xor     ebx, ebx
.ar2_lp:
    cmp     ebx, [g_n_gpus]
    jge     .done
    mov     edi, ebx
    call    cb_get_ws
    mov     rbp, rax
    cmp     dword [cb_fault_skip_now], 0
    je      .ar2_go
    cmp     ebx, 3
    jne     .ar2_go
    inc     ebx                     ; injected fault: rank 3 skips this collective
    jmp     .ar2_lp
.ar2_go:
    mov     edi, ebx
    mov     esi, CK_LAMP_AR2_FUSED
    call    cb_get_kern
    mov     r14, rax

    mov     edi, ebx
    mov     esi, 112
    call    cb_alloc_ka
    xor     ecx, ecx
.ar2_cp:
    mov     rdx, [cb_lamp_rs + rcx*8]
    mov     [rax + rcx*8], rdx              ; rs_inbox[0..3]
    mov     rdx, [cb_lamp_ag + rcx*8]
    mov     [rax + 0x20 + rcx*8], rdx       ; ag_inbox[0..3]
    inc     ecx
    cmp     ecx, 4
    jl      .ar2_cp
    mov     rdx, [cb_p2p_a + rbx*8]
    mov     [rax + 0x40], rdx       ; local_in (bf16[M, 8192])
    mov     rdx, [rbp + r13]
    mov     [rax + 0x48], rdx       ; dst_out (f32[M, 8192])
    mov     [rax + 0x50], ebx       ; my_rank
    mov     [rax + 0x54], r12d      ; M
    mov     edx, [rsp + 0]
    mov     [rax + 0x58], edx       ; rs_slot_off
    mov     edx, [rsp + 4]
    mov     [rax + 0x5C], edx       ; ag_slot_off
    mov     rdx, [ergo_lamp_err_va]
    mov     [rax + 0x60], rdx       ; lamp_err
    mov     ecx, r12d
    cmp     ecx, CB_AR2_NWG
    jbe     .ar2_nwg
    mov     ecx, CB_AR2_NWG
.ar2_nwg:
    mov     [rax + 0x68], ecx       ; nwg = min(M, CB_AR2_NWG)
    mov     dword [rax + 0x6C], 0   ; spin limit: kernel default
    shl     ecx, 8                  ; nwg * 256 threads
    mov     edi, ebx
    mov     rsi, r14
    mov     rdx, rax
    mov     r8d, 256
    xor     r9d, r9d
    call    kfd_mgpu_enqueue
    inc     ebx
    jmp     .ar2_lp
.df_2hop_3k:
%endif

    mov     edi, r12d
    mov     esi, 1                  ; col_shift = 1 (1024/GPU, 8K)
    mov     edx, [rsp + 0]
    mov     ecx, [rsp + 4]
    call    cb_lamp_rs_push_ag

    xor     ebx, ebx
.ag_lp:
    cmp     ebx, [g_n_gpus]
    jge     .done
    mov     edi, ebx
    call    cb_get_ws
    mov     rbp, rax
    mov     edi, ebx
    mov     esi, CK_LAMP_AG_8K_F32
    call    cb_get_kern
    mov     r14, rax

    mov     edi, ebx
    mov     esi, 48
    call    cb_alloc_ka
    mov     rdx, [cb_lamp_ag + rbx*8]
    mov     [rax + 0x00], rdx
    mov     rdx, [cb_p2p_b + rbx*8]
    mov     [rax + 0x08], rdx
    mov     rdx, [rbp + r13]
    mov     [rax + 0x10], rdx       ; dst_out (f32[M, 8192])
    mov     [rax + 0x18], ebx       ; my_rank
    mov     [rax + 0x1C], r12d      ; M
    mov     edx, [rsp + 4]
    mov     [rax + 0x20], edx       ; ag_slot_off
    mov     dword [rax + 0x24], 0
    mov     rdx, [ergo_lamp_err_va]
    mov     [rax + 0x28], rdx       ; lamp_err

    mov     ecx, r12d
    shl     ecx, 10                 ; 8 * M * 128
    mov     edi, ebx
    mov     rsi, r14
    mov     rdx, rax
    mov     r8d, 128
    xor     r9d, r9d
    call    kfd_mgpu_enqueue
    inc     ebx
    jmp     .ag_lp
.done:
    add     rsp, 16
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret


cb_reduce_argmax_host:
    mov     r11, rdx                ; r11 = row_idx (0 = contiguous)
    mov     r8, [cb_argmax_vals]
    mov     r9, [cb_argmax_ids]
    xor     ecx, ecx                ; t = 0..n_toks-1
.t_lp:
    cmp     ecx, esi
    jge     .done
    vmovss  xmm0, dword [r8 + rcx*4]
    mov     eax, [r9 + rcx*4]
    mov     edx, 1
.g_lp:
    cmp     edx, [g_n_gpus]
    jge     .t_st
    mov     r10d, edx
    shl     r10d, 11                ; g * 2048
    add     r10d, ecx
    vmovss  xmm1, dword [r8 + r10*4]
    vucomiss xmm1, xmm0
    jbe     .g_next
    vmovaps xmm0, xmm1
    mov     eax, [r9 + r10*4]
.g_next:
    inc     edx
    jmp     .g_lp
.t_st:
    test    r11, r11
    jz      .t_st_contig
    mov     r10d, [r11 + rcx*4]
    mov     [rdi + r10*4], eax
    inc     ecx
    jmp     .t_lp
.t_st_contig:
    mov     [rdi + rcx*4], eax
    inc     ecx
    jmp     .t_lp
.done:
    ret

; ============================================================================
; Ergo row-kernel dispatch helpers (all use ws of GPU edi; M rows)
; ============================================================================

; cb_disp_blend(edi = g, rsi = post_w, rdx = bc, rcx = rc, r8 = next_w, r9d = M)
; x_hidden = bc * RMSNorm(br_f32) * post_w + rc * x_hidden;
; x_norm / x_bf16 = RMSNorm(x_hidden) * next_w
cb_disp_blend:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 24
    mov     ebx, edi
    mov     r12, rsi
    mov     r13, rdx
    mov     r14, rcx
    mov     r15, r8
    mov     [rsp + 0], r9d
    call    cb_get_ws
    mov     rbp, rax
    mov     edi, ebx
    mov     esi, 64
    call    cb_alloc_ka
    mov     rdx, [rbp + CbGpuWs.x_hidden]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.br_f32]
    mov     [rax + 0x08], rdx
    mov     [rax + 0x10], r12
    mov     [rax + 0x18], r13
    mov     [rax + 0x20], r14
    mov     [rax + 0x28], r15
    mov     rdx, [rbp + CbGpuWs.x_norm]
%ifdef ERGO_MOE_TEP4
    cmp     dword [ergo_blend_f32], 0   ; TEP4: every reader of the normed input takes x_bf16
    jne     .bl_f32
    xor     edx, edx
.bl_f32:
%endif
    mov     [rax + 0x30], rdx
    mov     rdx, [rbp + CbGpuWs.x_bf16]
    mov     [rax + 0x38], rdx
    mov     [rsp + 8], rax
    mov     edi, ebx
    mov     esi, CK_ERGO_BLEND_ROWS
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, [rsp + 8]
    mov     ecx, [rsp + 0]
    shl     ecx, 8                  ; M * 256
    mov     edi, ebx
    mov     r8d, 256
    mov     r9d, 64                 ; agy kernels: 2 x 32 B reduction slots
    call    kfd_mgpu_enqueue
    add     rsp, 24
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; cb_disp_flat(edi = g, esi = kid (CK_ERGO_RELU2 | CK_F32_TO_BF16), rdx = out, rcx = in, r8d = N)
; relu2: out = max(in, 0)^2 (N % 256 == 0); f32_to_bf16: out = bf16(in) (N % 128 == 0)
cb_disp_flat:
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    mov     ebx, edi
    mov     r15d, esi
    mov     r12, rdx
    mov     r13, rcx
    mov     r14d, r8d
    mov     edi, ebx
    mov     esi, 32
    call    cb_alloc_ka
    mov     [rax + 0x00], r12
    mov     [rax + 0x08], r13
    mov     [rax + 0x10], r14d
    mov     dword [rax + 0x14], 0
    mov     qword [rax + 0x18], 0
    mov     r12, rax
    mov     edi, ebx
    mov     esi, r15d
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, r14d
    cmp     r15d, CK_ERGO_RELU2
    jne     .cvt
    shr     ecx, 2                  ; relu2: (N / 256) * 64 threads
    jmp     .go
.cvt:
    shr     ecx, 1                  ; f32_to_bf16: (N / 128) * 64 threads
.go:
    mov     edi, ebx
    mov     r8d, 64
    xor     r9d, r9d
    call    kfd_mgpu_enqueue
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret

; cb_disp_dense(edi = g, esi = site DG_*, rdx = Y, rcx = X_bf16, r8 = W_bf16, r9d = M)
; Y[M, N] = X[M, K] W[N, K]^T for one Ergo dense GEMM site (N, K, epilogue fixed per site, ergo_dense_sel.inc):
; the site's M ranges pick a Gluon image (one dispatch: split-K fixup and epilogue in-kernel, relu(y)^2 -> bf16 on
; the relu2 sites), or -1 = cb_disp_gemm_bf16_opt (relu2 sites: GEMM f32 into ws.ffn_mid, relu2, f32 -> bf16 into Y,
; the engine's former sequence). ergo_dense_gl = 0 forces the fallback everywhere (A/B switch, --dense-gl 0).
; Gluon kernargs (96 B): Y, X, W, Inbox0..3 = Y (EPI 3 images: rows_per_rank = M puts every row on owner 0),
; Part = ws.sk_partials, Cnt = ws.sk_tile_done (the last split-K unit of a tile resets its counter), M,
; rows_per_rank = M, two null scratch pointers. Grid ceil(M / BM) * N / BN * SPLIT_K workgroups of BLOCK threads.
cb_disp_dense:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 24                 ; [rsp+0] = kernarg, [rsp+8] = kid, [rsp+16] = ws.ffn_mid (fallback)
    mov     ebx, edi
    mov     r12, rdx                ; Y
    mov     r13, rcx                ; X
    mov     r14, r8                 ; W
    mov     r15d, r9d               ; M
    mov     eax, esi
    shl     eax, 5
    lea     rbp, [cb_dg_site]
    add     rbp, rax                ; rbp = site entry (32 B)
    cmp     dword [ergo_dense_gl], 0
    je      .fallback
    mov     rax, [rbp + 0]          ; (M_max, kid) pairs, ascending; the last M_max = 0xFFFFFFFF
.sel:
    cmp     r15d, [rax]
    jbe     .hit
    add     rax, 8
    jmp     .sel
.hit:
    mov     eax, [rax + 4]
    cmp     eax, -1
    je      .fallback
    mov     [rsp + 8], eax
    mov     edi, ebx
    mov     esi, 96
    call    cb_alloc_ka
    mov     [rsp + 0], rax
    mov     [rax + 0x00], r12       ; Y
    mov     [rax + 0x08], r13       ; X
    mov     [rax + 0x10], r14       ; W
    mov     [rax + 0x18], r12       ; Inbox0..3
    mov     [rax + 0x20], r12
    mov     [rax + 0x28], r12
    mov     [rax + 0x30], r12
    mov     edi, ebx
    call    cb_get_ws
    mov     rdx, [rax + CbGpuWs.sk_partials]
    mov     rcx, [rax + CbGpuWs.sk_tile_done]
    mov     rax, [rsp + 0]
    mov     [rax + 0x38], rdx       ; Part
    mov     [rax + 0x40], rcx       ; Cnt
    mov     [rax + 0x48], r15d      ; M
    mov     [rax + 0x4C], r15d      ; rows_per_rank
    mov     qword [rax + 0x50], 0   ; global_scratch
    mov     qword [rax + 0x58], 0   ; profile_scratch
    mov     ebp, [rsp + 8]
    sub     ebp, CK_DG_BASE
    shl     ebp, 5
    lea     rcx, [cb_dg_geom]
    add     rbp, rcx                ; rbp = geometry entry: BM, N / BN, SPLIT_K, LDS, BLOCK
    mov     eax, r15d
    add     eax, [rbp + 0]
    dec     eax
    xor     edx, edx
    div     dword [rbp + 0]         ; m tiles
    imul    eax, [rbp + 4]
    imul    eax, [rbp + 8]
    imul    eax, [rbp + 16]         ; grid in threads
    mov     r15d, eax
    mov     edi, ebx
    mov     esi, [rsp + 8]
    call    cb_get_kern
    mov     rsi, rax
    mov     edi, ebx
    mov     rdx, [rsp + 0]
    mov     ecx, r15d
    mov     r8d, [rbp + 16]
    mov     r9d, [rbp + 12]
    call    kfd_mgpu_enqueue
    jmp     .done

.fallback:
    cmp     dword [rbp + 20], 0
    jne     .fb_relu2
    mov     eax, [rbp + 12]         ; K
    mov     ecx, [rbp + 16]         ; out_bf16
    sub     rsp, 16
    mov     [rsp + 0], eax
    mov     [rsp + 8], ecx
    mov     edi, ebx
    mov     rsi, r12
    mov     rdx, r13
    mov     rcx, r14
    mov     r8d, r15d
    mov     r9d, [rbp + 8]          ; N
    call    cb_disp_gemm_bf16_opt
    add     rsp, 16
    jmp     .done
.fb_relu2:
    mov     edi, ebx
    call    cb_get_ws
    mov     rax, [rax + CbGpuWs.ffn_mid]
    mov     [rsp + 16], rax
    mov     eax, [rbp + 12]         ; K
    sub     rsp, 16
    mov     [rsp + 0], eax
    mov     dword [rsp + 8], 0      ; F32
    mov     edi, ebx
    mov     rsi, [rsp + 32]         ; ws.ffn_mid
    mov     rdx, r13
    mov     rcx, r14
    mov     r8d, r15d
    mov     r9d, [rbp + 8]          ; N
    call    cb_disp_gemm_bf16_opt
    add     rsp, 16
    imul    r15d, [rbp + 8]         ; M * N
    mov     edi, ebx
    mov     esi, CK_ERGO_RELU2
    mov     rdx, [rsp + 16]
    mov     rcx, rdx
    mov     r8d, r15d
    call    cb_disp_flat
    mov     edi, ebx
    mov     esi, CK_F32_TO_BF16
    mov     rdx, r12
    mov     rcx, [rsp + 16]
    mov     r8d, r15d
    call    cb_disp_flat
.done:
    add     rsp, 24
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; CB_DENSE site, g, Y, X, W, M  (operands: registers other than rdi/rsi/rdx/rcx/r8/r9, or [rbp + ...] memory)
%macro CB_DENSE 6
    mov     edi, %2
    mov     esi, %1
    mov     rdx, %3
    mov     rcx, %4
    mov     r8, %5
    mov     r9d, %6
    call    cb_disp_dense
%endmacro

; cb_gemm(edi = g, rsi = C, rdx = A_bf16, rcx = B_bf16, r8d = M, r9d = N, [rsp+8] = K, [rsp+16] = out_bf16)
; thin wrapper: same ABI as cb_disp_gemm_bf16_opt
%macro CB_GEMM 8 ; g, C, A, B, M, N, K, out_bf16  (operands: registers/memory, not rsp-relative)
    sub     rsp, 16
    mov     dword [rsp + 0], %7
    mov     dword [rsp + 8], %8
    mov     edi, %1
    mov     rsi, %2
    mov     rdx, %3
    mov     rcx, %4
    mov     r8d, %5
    mov     r9d, %6
    call    cb_disp_gemm_bf16_opt
    add     rsp, 16
%endmacro

; ============================================================================
; i32 ergo_cb_forward(rdi = const CbFwdArgs *args) -> eax = 0 or < 0
; 64-layer ragged paged continuous-batching Ergo forward (TP4/EP4)
; ============================================================================
ergo_cb_forward:
muse_cb_forward_816b:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 88
    ; Stack locals:
    ; [rsp+0]  = CbFwdArgs*
    ; [rsp+8]  = M
    ; [rsp+12] = n_tiles
    ; [rsp+16] = num_moe_slots
    ; [rsp+20] = max_pages_req
    ; [rsp+24] = ErgoLayer* (cur layer, cur GPU)
    ; [rsp+32] = n_splits (attention)
    ; [rsp+40] = sm_base (cb_shared_meta)
    ; [rsp+48] = n_lm
    ; [rsp+52] = lm_start_tok
    ; [rsp+56] = next-norm weight (FFN tail) / scratch
    ; [rsp+64] = shared expert folded into the routed all-reduce (1) / 0
    ; [rsp+72] = tep4 log2(BM), [rsp+76] = tep4 max_tiles (ERGO_MOE_TEP4)
    mov     [rsp + 0], rdi

    call    ergo_cb_init
    test    eax, eax
    js      .ret

    mov     r12, [rsp + 0]
    mov     eax, [r12 + CbFwdArgs.M]
    test    eax, eax
    jle     .err_inval
    cmp     eax, CB_MAX_M
    ja      .err_inval
    mov     [rsp + 8], eax
    mov     ecx, [r12 + CbFwdArgs.n_tiles]
    test    ecx, ecx
    jle     .err_inval
    cmp     ecx, CB_MAX_ATTN_TILES
    ja      .err_inval
    mov     [rsp + 12], ecx
    mov     ecx, [r12 + CbFwdArgs.max_reqs]
    cmp     ecx, CB_MAX_REQS
    ja      .err_inval
    mov     ecx, [r12 + CbFwdArgs.max_pages_req]
    cmp     ecx, CB_MAX_PAGES_REQ
    ja      .err_inval
    mov     [rsp + 20], ecx

%if (((CB_MAX_M * 8 + 15) >> 4) + MS_EXPERTS_PER_GPU) > CB_MAX_TILES
    %error "CB_MAX_TILES is smaller than worst-case M16 tile count for CB_MAX_M"
%endif
    mov     ecx, eax
    shl     ecx, 3
    add     ecx, 15
    shr     ecx, 4
    add     ecx, MS_EXPERTS_PER_GPU
    cmp     ecx, CB_MAX_TILES
    ja      .err_inval
    mov     [rsp + 16], ecx
%ifdef ERGO_MOE_TEP4
    ; tep4 expert tiles: [rsp+72] = log2(BM) (5 from ERGO_T4_M32_MIN_M rows, else 4),
    ; [rsp+76] = max_tiles = min((P + 64 (BM-1)) >> log2 BM, 64 ceil(M / BM), P), P = 8M
    ; (tiles = sum over <= 64 hit experts of ceil(rows / BM); rows <= M an expert; >= 1 a tile)
    mov     eax, [rsp + 8]
    mov     ecx, 4
    cmp     eax, ERGO_T4_M32_MIN_M
    jb      .t4_bm_ok
    mov     ecx, 5
    cmp     eax, ERGO_T4_M64_MIN_M
    jb      .t4_bm_ok
    mov     ecx, 6
.t4_bm_ok:
    mov     [rsp + 72], ecx
    mov     r9d, 1
    shl     r9d, cl
    lea     r10d, [r9d - 1]         ; BM - 1
    lea     r11d, [eax * 8]         ; P
    mov     edx, r10d
    shl     edx, 6
    add     edx, r11d
    shr     edx, cl                 ; T1
    lea     esi, [eax + r10d]
    shr     esi, cl
    shl     esi, 6                  ; T2
    cmp     edx, esi
    cmova   edx, esi
    cmp     edx, r11d
    cmova   edx, r11d
    mov     [rsp + 76], edx
%endif

    ; LM row count (validated before any GPU work)
    mov     dword [rsp + 48], 0
    mov     dword [rsp + 52], 0
    cmp     qword [r12 + CbFwdArgs.out_preds], 0
    je      .lm_cnt_done
    cmp     qword [r12 + CbFwdArgs.lm_row_idx], 0
    je      .lm_contig_cnt
    mov     ecx, [r12 + CbFwdArgs.n_lm]
    jmp     .lm_cnt_chk
.lm_contig_cnt:
    mov     edx, [r12 + CbFwdArgs.lm_start_tok]
    cmp     edx, eax
    jae     .err_inval
    mov     [rsp + 52], edx
    mov     ecx, eax
    sub     ecx, edx
.lm_cnt_chk:
    cmp     ecx, CB_MAX_LM_ROWS
    ja      .err_inval
    mov     [rsp + 48], ecx
.lm_cnt_done:

    ; Validate token ids (the host gathers embedding rows by id)
    mov     rsi, [r12 + CbFwdArgs.tok_ids]
    xor     ecx, ecx
.tok_chk:
    cmp     ecx, eax
    jge     .tok_ok
    cmp     dword [rsi + rcx*4], MS_VOCAB
    jae     .err_inval
    inc     ecx
    jmp     .tok_chk
.tok_ok:
    mov     rdi, r12
    mov     esi, [rsp + 48]
    call    cb_kstamp_begin         ; sampled steps: arm per-kernel stamps (preserves all)

    ; Upload tok_ids, tok_meta, attn_tiles (+ LM row map) -> coherent GTT slab
    lea     r13, [cb_meta_host]     ; host staging; cb_publish_meta writes each GPU's VRAM copy
    mov     [rsp + 40], r13

    lea     rdi, [r13 + CB_SM_TOK_IDS]
    mov     rsi, [r12 + CbFwdArgs.tok_ids]
    mov     ecx, [rsp + 8]
    rep     movsd

    lea     rdi, [r13 + CB_SM_TOK_META]
    mov     rsi, [r12 + CbFwdArgs.tok_meta]
    mov     ecx, [rsp + 8]
    rep     movsq

    lea     rdi, [r13 + CB_SM_ATTN_TILES]
    mov     rsi, [r12 + CbFwdArgs.attn_tiles]
    mov     ecx, [rsp + 12]
    shl     ecx, 1                  ; 16B = 2 qwords per AttnTileDesc
    rep     movsq

    ; Prefill attention tiles: a request with more than one 8-row tile (a prefill chunk) has its tiles
    ; merged into tiles of up to CB_PF_TILE_Q tokens for k_cb_gqa_pf_fp8_ergo. Single-tile requests
    ; (decodes: 1 row; speculative verify: K + 1 rows) go to a second list for decodev (all <= 2 rows)
    ; or pairv (cb_dec_maxm > 2). Steps without a multi-tile request keep the single list.
    ; Scratch: rbx/r14 are set again before their next use (emb loop, layer loop).
    mov     dword [cb_n_pf_tiles], 0
    mov     dword [cb_n_dec_tiles], 0
    mov     dword [cb_dec_maxm], 0
    cmp     dword [ergo_attn_pf], 0
    je      .pf_split_done
    mov     eax, [rsp + 8]
    cmp     eax, [rsp + 12]
    je      .pf_split_done          ; every tile one row
    mov     rsi, [r12 + CbFwdArgs.attn_tiles]
    mov     ecx, [rsp + 12]
    lea     rdi, [r13 + CB_SM_ATTN_PF_TILES]
    lea     r8, [r13 + CB_SM_ATTN_DEC_TILES]
    xor     r9d, r9d                ; n_pf
    xor     r10d, r10d              ; n_dec
    xor     r11d, r11d              ; open pf tile rows (0 = none)
    mov     rdx, rsi                ; first tile (no predecessor)
.pf_lp:
    ; continues the previous tile (same request, contiguous tokens)?
    cmp     rsi, rdx
    je      .pf_chk_next
    mov     eax, [rsi - 16 + 8]
    cmp     eax, [rsi + 8]
    jne     .pf_chk_next
    mov     eax, [rsi - 16]
    add     eax, [rsi - 16 + 12]
    cmp     eax, [rsi]
    je      .pf_big
.pf_chk_next:
    ; continued by the next tile?
    cmp     ecx, 1
    jbe     .pf_small
    mov     eax, [rsi + 16 + 8]
    cmp     eax, [rsi + 8]
    jne     .pf_small
    mov     eax, [rsi]
    add     eax, [rsi + 12]
    cmp     eax, [rsi + 16]
    je      .pf_big
.pf_small:
    push    rdx
    mov     rdx, [rsi]              ; single-tile request -> decode / verify list
    mov     [r8], rdx
    mov     rdx, [rsi + 8]
    mov     [r8 + 8], rdx
    pop     rdx
    mov     eax, [rsi + 12]
    cmp     eax, [cb_dec_maxm]
    jbe     .pf_small_m
    mov     [cb_dec_maxm], eax
.pf_small_m:
    add     r8, 16
    inc     r10d
    xor     r11d, r11d
    jmp     .pf_next
.pf_big:
    mov     eax, [rsi + 12]         ; tile_m
    test    r11d, r11d
    jz      .pf_new
    push    rdx
    mov     edx, [rsi + 8]          ; same request, contiguous tokens, fits
    cmp     edx, r14d
    jne     .pf_new_pop
    mov     edx, [rsi]
    cmp     edx, ebx
    jne     .pf_new_pop
    lea     edx, [r11d + eax]
    cmp     edx, (CB_PF_TILE_Q / 2)
    jbe     .pf_fits
    cmp     dword [ergo_pf16], 0
    jne     .pf_new_pop             ; k_cb_gqa_pf16: 16-token tiles
    cmp     edx, CB_PF_TILE_Q
    ja      .pf_new_pop
.pf_fits:
    mov     r11d, edx
    mov     [rdi - 4], edx          ; open tile's tile_m
    add     ebx, eax
    pop     rdx
    jmp     .pf_next
.pf_new_pop:
    pop     rdx
.pf_new:
    push    rdx
    mov     rdx, [rsi]
    mov     [rdi], rdx
    mov     rdx, [rsi + 8]
    mov     [rdi + 8], rdx
    pop     rdx
    add     rdi, 16
    inc     r9d
    mov     r11d, eax               ; open rows
    mov     ebx, [rsi]
    add     ebx, eax                ; open tile token end
    mov     r14d, [rsi + 8]         ; open tile request slot
.pf_next:
    add     rsi, 16
    dec     ecx
    jnz     .pf_lp
    test    r9d, r9d
    jz      .pf_split_done
    mov     [cb_n_pf_tiles], r9d
    mov     [cb_n_dec_tiles], r10d
.pf_split_done:

    mov     rsi, [r12 + CbFwdArgs.lm_row_idx]
    test    rsi, rsi
    jz      .lm_rows_done
    mov     ecx, [rsp + 48]
    test    ecx, ecx
    jle     .lm_rows_done
    lea     rdi, [r13 + CB_SM_LM_ROWS]
    rep     movsd
.lm_rows_done:

    ; Max seq_pos across attention tiles (split-KV sizing)
    mov     rsi, [r12 + CbFwdArgs.attn_tiles]
    mov     ecx, [rsp + 12]
    xor     edx, edx
.msp_lp:
    test    ecx, ecx
    jz      .msp_done
    mov     eax, [rsi + 4]          ; tile.seq_pos
    cmp     eax, edx
    cmova   edx, eax
    add     rsi, 16
    dec     ecx
    jmp     .msp_lp
.msp_done:
    mov     [cb_max_seq_pos], edx

    ; Publish this step's metadata and block-table rows into every GPU's VRAM. GPUs are idle here; the
    ; step's first kernel is enqueued with a system-scope acquire, so no stale L2 lines of them survive.
    mov     rdi, r12
    mov     esi, [rsp + 8]          ; M
    mov     edx, [rsp + 12]         ; n_tiles
    mov     ecx, [rsp + 48]         ; n_lm (row-map entries)
    call    cb_publish_meta
    sfence

    ; --- Stage 0: F32 embedding rows -> x_hidden (host gather into CPU-visible VRAM) ---
    ; GPUs are idle here (every forward ends in kfd_mgpu_sync_all). The first
    ; kernel of the step is enqueued with a system-scope acquire (enqueue_sys)
    ; so no stale L2 lines of x_hidden survive.
    xor     ebx, ebx
.emb_g:
    cmp     ebx, [g_n_gpus]
    jge     .emb_done
    mov     rdi, [cb_embed_dev + rbx*8]
    test    rdi, rdi
    jz      .emb_host
    mov     rdi, [cb_ids_dev + rbx*8]     ; VRAM table: the host writes only the ids (gather kernel below)
    mov     r12, [rsp + 0]
    mov     rsi, [r12 + CbFwdArgs.tok_ids]
    mov     ecx, [rsp + 8]
    rep     movsd
    jmp     .emb_next_g
.emb_host:
    mov     edi, ebx
    call    cb_get_ws
    mov     r8, [rax + CbGpuWs.x_hidden]
    mov     r12, [rsp + 0]
    mov     r9, [r12 + CbFwdArgs.tok_ids]
    xor     r10d, r10d
.emb_t:
    cmp     r10d, [rsp + 8]
    jge     .emb_next_g
    mov     eax, [r9 + r10*4]
    shl     rax, 15                 ; tok * 8192 * 4
    mov     rsi, [g_ergo_embed_host]
    add     rsi, rax
    mov     rdi, r8
    mov     rax, r10
    shl     rax, 15
    add     rdi, rax
    mov     ecx, (MS_HIDDEN * 4 / 8)
    rep     movsq
    inc     r10d
    jmp     .emb_t
.emb_next_g:
    inc     ebx
    jmp     .emb_g
.emb_done:
    sfence

    call    cb_reset_ka

    ; VRAM embedding gather (first kernel of the step: system-scope acquire sees the ids)
    xor     ebx, ebx
.embk_g:
    cmp     ebx, [g_n_gpus]
    jge     .embk_done
    cmp     qword [cb_embed_dev + rbx*8], 0
    je      .embk_next
    mov     edi, ebx
    mov     esi, 32
    call    cb_alloc_ka
    mov     r12, rax
    mov     edi, ebx
    call    cb_get_ws
    mov     rdx, [rax + CbGpuWs.x_hidden]
    mov     [r12 + 0x00], rdx
    mov     rdx, [cb_embed_dev + rbx*8]
    mov     [r12 + 0x08], rdx
    mov     rdx, [cb_ids_dev + rbx*8]
    mov     [r12 + 0x10], rdx
    mov     qword [r12 + 0x18], 0
    mov     edi, ebx
    mov     esi, CK_EMBED_F32
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 8]
    shl     ecx, 8
    mov     edi, ebx
    mov     r8d, 256
    xor     r9d, r9d
    call    kfd_mgpu_enqueue
.embk_next:
    inc     ebx
    jmp     .embk_g
.embk_done:

    ; --- Stage 1: 64 layers ---
    xor     r14d, r14d              ; il
.layer_lp:
    cmp     r14d, MS_N_LAYER
    jge     .final_stage
    mov     eax, [ergo_cb_debug_layers] ; bring-up: run only the first N layers (0 = all)
    test    eax, eax
    jz      .layer_go
    cmp     r14d, eax
    jge     .final_stage
.layer_go:

    ; ======================= Attention =======================
    xor     ebx, ebx
.attn_g:
    cmp     ebx, [g_n_gpus]
    jge     .attn_ar

    mov     edi, ebx
    call    cb_get_ws
    mov     rbp, rax
    mov     edi, ebx
    mov     esi, r14d
    call    ergo_get_layer
    mov     [rsp + 24], rax

    KSTAG   PH_A1_NORM
    ; A1 (layer 0 only): x_norm = RMSNorm(x_hidden) * attention_norm; x_bf16 = bf16(x_norm)
    test    r14d, r14d
    jnz     .a1_skip
    mov     edi, ebx
    mov     esi, 32
    call    cb_alloc_ka
    mov     r8, [rsp + 24]
    mov     rdx, [rbp + CbGpuWs.x_norm]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.x_hidden]
    mov     [rax + 0x08], rdx
    mov     rdx, [r8 + ErgoLayer.attn_norm]
    mov     [rax + 0x10], rdx
    mov     dword [rax + 0x18], MS_HIDDEN
    mov     dword [rax + 0x1C], MS_RMS_EPS_F32
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_ERGO_RMSNORM
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 8]
    shl     ecx, 8
    mov     edi, ebx
    mov     r8d, 256
    mov     r9d, 32
    call    kfd_mgpu_enqueue_sys    ; first kernel of the step: system-scope acquire

    mov     ecx, [rsp + 8]
    shl     ecx, 13                 ; M * 8192
    mov     edi, ebx
    mov     esi, CK_F32_TO_BF16
    mov     rdx, [rbp + CbGpuWs.x_bf16]
    mov     r8d, ecx
    mov     rcx, [rbp + CbGpuWs.x_norm]
    call    cb_disp_flat
.a1_skip:

    KSTAG   PH_QKV
    ; A2. QKV GEMM: [M, 8192] x wqkv[2560, 8192]^T -> qkv_out (F32)
    mov     r8, [rsp + 24]
    mov     r10, [r8 + ErgoLayer.wqkv]
    mov     r11d, [rsp + 8]
    CB_DENSE DG_QKV, ebx, [rbp + CbGpuWs.qkv_out], [rbp + CbGpuWs.x_bf16], r10, r11d

    KSTAG   PH_ROPE_KV
    ; A3. k_cb_qkv_rope_paged_kv_fp8_ergo -> q_rot + FP8 KV pool of layer il
    mov     edi, ebx
    mov     esi, 112
    call    cb_alloc_ka
    mov     r8, [rsp + 24]
    mov     rdx, [rbp + CbGpuWs.qkv_out]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.q_rot]
    mov     [rax + 0x08], rdx
    mov     qword [rax + 0x10], 0
    mov     r9, [cb_kv_base + rbx*8]
    mov     r10, CB_KV_FP8_LAYER_B
    imul    r10, r14
    add     r9, r10
    mov     [rax + 0x18], r9        ; k_pool[il]
    mov     r10, CB_KV_FP8_PLANE_B
    add     r9, r10
    mov     [rax + 0x20], r9        ; v_pool[il]
    mov     rdx, [cb_meta_dev + rbx*8]
    lea     r10, [rdx + CB_SM_TOK_META]
    mov     [rax + 0x28], r10
    mov     ecx, [r8 + ErgoLayer.is_full_attn]
    mov     r10, [cb_bt_swa_dev + rbx*8]
    test    ecx, ecx
    jz      .qkv_bt_ok
    mov     r10, [cb_bt_full_dev + rbx*8]
.qkv_bt_ok:
    mov     [rax + 0x30], r10
    mov     edx, [rsp + 8]
    mov     [rax + 0x38], edx       ; M
    mov     dword [rax + 0x3C], MS_Q_PER_GPU
    mov     dword [rax + 0x40], MS_KV_PER_GPU
    mov     [rax + 0x44], ecx       ; is_full_attn (1 = NoPE)
    mov     edx, [rsp + 20]
    mov     [rax + 0x48], edx       ; max_pages_req
    mov     dword [rax + 0x4C], MS_F32_ONE ; q_scale (attention applies 1/sqrt(128))
    mov     r9, [cb_kv_scale_base + rbx*8]
    mov     r10, CB_KV_FP8_SC_LAYER_B
    imul    r10, r14
    add     r9, r10
    mov     [rax + 0x50], r9        ; k_scale_pool[il]
    mov     r10, CB_KV_FP8_SC_PLANE_B
    add     r9, r10
    mov     [rax + 0x58], r9        ; v_scale_pool[il]
    mov     rdx, [r8 + ErgoLayer.q_norm]
    mov     [rax + 0x60], rdx
    mov     rdx, [r8 + ErgoLayer.k_norm]
    mov     [rax + 0x68], rdx
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_ERGO_QKV_ROPE_PKV
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 8]
    shl     ecx, 8                  ; M workgroups x 256
    mov     edi, ebx
    mov     r8d, 256
    xor     r9d, r9d
    call    kfd_mgpu_enqueue

    ; A4. Split-KV sizing (Muse TP4 heuristic; SWA cap = window 512; base = n_tiles * 2 KV heads)
    mov     r8, [rsp + 24]
    mov     eax, [cb_max_seq_pos]
    add     eax, 8                  ; eff_len
    mov     ecx, [r8 + ErgoLayer.is_full_attn]
    test    ecx, ecx
    jnz     .sp_len_ok
    cmp     eax, (MS_SLIDING_WINDOW + 8)
    jbe     .sp_len_ok
    mov     eax, (MS_SLIDING_WINDOW + 8)
.sp_len_ok:
    cmp     eax, 256
    jb      .sp_one
    mov     r8d, [rsp + 12]
    shl     r8d, 1                  ; base_wgs = n_tiles * MS_KV_PER_GPU
    lea     r10d, [eax + 127]
    shr     r10d, 7                 ; max_useful = ceil(eff_len / 128)
    mov     r11d, 4                 ; max_cap
    mov     r9d, 256                ; target_wgs
    test    ecx, ecx
    jz      .sp_tgt_ok
    cmp     eax, 8192
    jb      .sp_tgt_ok
    mov     r9d, 1024
    mov     r11d, 64
    mov     edx, [rsp + 8]
    cmp     edx, [rsp + 12]
    jne     .sp_mixed               ; any tile > 1 row
    mov     r9d, 4096               ; decode-only: decodev is 1 wave a WG (cdx 12-18: 32 splits at 64 reqs)
    jmp     .sp_tgt_ok
.sp_mixed:
    mov     edx, [cb_n_dec_tiles]   ; k_cb_gqa_pf step with decode tiles: size the splits for them
    test    edx, edx                ; (decodev is 1 wave a WG; 4 splits left it at 1 ms a layer, 12-20),
    jz      .sp_tgt_ok              ; the prefill kernel takes the same n_splits
    lea     r8d, [edx * 2]
    mov     r9d, 4096
    cmp     dword [cb_dec_maxm], 2
    jbe     .sp_tgt_ok
    mov     r9d, 1024               ; verify tiles: pairv, 4 waves a WG
.sp_tgt_ok:
    lea     eax, [r9d + r8d - 1]
    xor     edx, edx
    div     r8d
    mov     r13d, eax
    cmp     r13d, r11d
    jbe     .sp_cap_ok
    mov     r13d, r11d
.sp_cap_ok:
    cmp     r13d, r10d
    jbe     .sp_mu_ok
    mov     r13d, r10d
.sp_mu_ok:
    ; O_part budget: n_splits * M * 16 heads * 128 * 4 B <= CB_SK_ML_OFF  ->  n_splits <= CB_SK_ATT_ROWS / M
    mov     eax, CB_SK_ATT_ROWS
    xor     edx, edx
    mov     ecx, [rsp + 8]
    div     ecx
    cmp     r13d, eax
    jbe     .sp_mem_ok
    mov     r13d, eax
.sp_mem_ok:
    mov     eax, 1
.sp_p2_lp:
    lea     ecx, [eax * 2]
    cmp     ecx, r13d
    ja      .sp_p2_done
    mov     eax, ecx
    jmp     .sp_p2_lp
.sp_p2_done:
    mov     r13d, eax
    jmp     .sp_done
.sp_one:
    mov     r13d, 1
.sp_done:
    mov     [rsp + 32], r13d

    KSTAG   PH_ATTN
    ; A4. k_cb_gqa_mixed_splitkv_fp8_ergo
    mov     edi, ebx
    mov     esi, 112
    call    cb_alloc_ka
    mov     r8, [rsp + 24]
    mov     r13d, [rsp + 32]
    cmp     r13d, 1
    je      .gqa_ka_fused
    mov     rdx, [rbp + CbGpuWs.sk_partials]
    mov     [rax + 0x00], rdx       ; O_part
    add     rdx, CB_SK_ML_OFF
    mov     [rax + 0x20], rdx       ; ml_part
    mov     [rax + 0x44], r13d      ; n_splits (>= 2)
    jmp     .gqa_ka_rest
.gqa_ka_fused:
    mov     rdx, [rbp + CbGpuWs.attn_out_bf16]
    mov     [rax + 0x00], rdx       ; direct BF16 out
    mov     qword [rax + 0x20], 0
    mov     dword [rax + 0x44], 0   ; n_splits == 0 -> fused single-split epilogue
.gqa_ka_rest:
    mov     rdx, [rbp + CbGpuWs.q_rot]
    mov     [rax + 0x08], rdx
    mov     r9, [cb_kv_base + rbx*8]
    mov     r10, CB_KV_FP8_LAYER_B
    imul    r10, r14
    add     r9, r10
    mov     [rax + 0x10], r9        ; k_pool[il]
    mov     r10, CB_KV_FP8_PLANE_B
    add     r9, r10
    mov     [rax + 0x18], r9        ; v_pool[il]
    mov     edx, [rsp + 20]
    mov     [rax + 0x28], edx       ; max_pages_req
    mov     edx, [rsp + 12]
    mov     [rax + 0x2C], edx       ; n_tiles
    mov     ecx, [r8 + ErgoLayer.is_full_attn]
    mov     edx, MS_SLIDING_WINDOW
    test    ecx, ecx
    jz      .gqa_win_ok
    xor     edx, edx                ; global layer: full causal
.gqa_win_ok:
    mov     [rax + 0x30], edx       ; window
    mov     dword [rax + 0x34], MS_Q_PER_GPU
    mov     dword [rax + 0x38], MS_KV_PER_GPU
    mov     dword [rax + 0x3C], 0xFFFFFFFF
    mov     edx, [rsp + 8]
    mov     [rax + 0x40], edx       ; M_total
    mov     r10, [cb_bt_swa_dev + rbx*8]
    test    ecx, ecx
    jz      .gqa_bt_ok
    mov     r10, [cb_bt_full_dev + rbx*8]
.gqa_bt_ok:
    mov     [rax + 0x48], r10
    mov     rdx, [cb_meta_dev + rbx*8]
    lea     r10, [rdx + CB_SM_ATTN_TILES]
    mov     [rax + 0x50], r10
    mov     r9, [cb_kv_scale_base + rbx*8]
    mov     r10, CB_KV_FP8_SC_LAYER_B
    imul    r10, r14
    add     r9, r10
    mov     [rax + 0x58], r9        ; k_scale_pool[il]
    mov     r10, CB_KV_FP8_SC_PLANE_B
    add     r9, r10
    mov     [rax + 0x60], r9        ; v_scale_pool[il]
    mov     qword [rax + 0x68], 0
    mov     r12, rax
    ; Packed-head kernels (cdx): decodev (1 wave, 4608 B LDS) when every tile is
    ; one row (M_total == n_tiles), else pairv (4 waves, 18432 B LDS).
    mov     edx, [rsp + 8]
    cmp     edx, [rsp + 12]
    jne     .gqa_pairv
    mov     edi, ebx
    mov     esi, CK_ERGO_GQA_DECODEV
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 12]
    imul    ecx, [rsp + 32]
    imul    ecx, ecx, (MS_KV_PER_GPU * 32)
    mov     edi, ebx
    mov     r8d, 32
    mov     r9d, 4608
    call    kfd_mgpu_enqueue
    jmp     .gqa_disp_done
.gqa_pairv:
    cmp     dword [cb_n_pf_tiles], 0
    jne     .gqa_pf
    call    .gqa_use_verify
    jnz     .gqa_verify
    mov     edi, ebx
    mov     esi, CK_ERGO_GQA_PAIRV
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 12]
    imul    ecx, [rsp + 32]
    imul    ecx, ecx, (MS_KV_PER_GPU * 128)
    mov     edi, ebx
    mov     r8d, 128
    mov     r9d, 18432
    call    kfd_mgpu_enqueue
    jmp     .gqa_disp_done
.gqa_verify:
    mov     edi, ebx                ; global layer, no prefill tiles: k_cb_gqa_verify_fp8_ergo
    mov     esi, CK_ERGO_GQA_VERIFY
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 12]
    imul    ecx, [rsp + 32]
    imul    ecx, ecx, (MS_KV_PER_GPU * 32)
    mov     edi, ebx
    mov     r8d, 32
    mov     r9d, GQA_VERIFY_LDS
    call    kfd_mgpu_enqueue
    jmp     .gqa_disp_done
.gqa_use_verify:
    ; ZF = 0: use k_cb_gqa_verify_fp8_ergo (ergo_attn_verify and a global layer); frame of the caller
    ; is [rsp + 8 + ...] here (return address on the stack)
    mov     rax, [rsp + 8 + 24]
    mov     eax, [rax + ErgoLayer.is_full_attn]
    and     eax, [ergo_attn_verify]
    ret
.gqa_pf:
    ; Mixed / prefill step with k_cb_gqa_pf: decodev over the <= 2-row tiles (this kernarg, list and count
    ; patched), then k_cb_gqa_pf over the prefill tiles; both write the same partials (or the fused BF16 out).
    mov     eax, [rsp + 32]
    mov     [cb_pf_nsp], eax
    mov     ecx, [cb_n_dec_tiles]
    test    ecx, ecx
    jz      .gqa_pf_main
    ; The step's n_splits is sized for the decode/verify tiles (32 at c32); the prefill tiles alone fill the
    ; GPU with fewer (8: 648 vs 709 us a global layer at 145K). They write splits [0, cap) of the same
    ; [n_splits, M, 16] layout; the (m, l) of splits [cap, n_splits) are zeroed first (all rows, before the
    ; verify kernel writes its own), and the merge skips l == 0 splits.
    mov     edx, [ergo_pf_split_cap]
    test    edx, edx
    jz      .pfc_done
    cmp     edx, eax
    jae     .pfc_done
    cmp     qword [r12 + 0x20], 0
    je      .pfc_done
    mov     [cb_pf_nsp], edx
    mov     edi, ebx
    mov     esi, 16
    call    cb_alloc_ka
    mov     ecx, [r12 + 0x40]       ; M_total
    shl     ecx, 7                  ; bytes a split: M * 16 heads * (m, l) f32
    mov     edx, [cb_pf_nsp]
    imul    edx, ecx                ; offset of split cap
    mov     r8, [r12 + 0x20]
    add     r8, rdx
    mov     [rax + 0x00], r8
    mov     edx, [rsp + 32]
    sub     edx, [cb_pf_nsp]
    imul    edx, ecx
    shr     edx, 4                  ; 16 B chunks
    mov     [rax + 0x08], edx
    mov     dword [rax + 0x0C], 0
    mov     r8, rax
    add     edx, 255
    and     edx, ~255               ; grid threads
    push    rdx
    push    r8
    mov     edi, ebx
    mov     esi, CK_ZERO_B128
    call    cb_get_kern
    pop     rdx                     ; kernarg
    pop     rcx                     ; grid
    mov     rsi, rax
    mov     edi, ebx
    mov     r8d, 256
    xor     r9d, r9d
    call    kfd_mgpu_enqueue
    mov     ecx, [cb_n_dec_tiles]
.pfc_done:
    mov     [r12 + 0x2C], ecx
    mov     rdx, [cb_meta_dev + rbx*8]
    lea     r10, [rdx + CB_SM_ATTN_DEC_TILES]
    mov     [r12 + 0x50], r10
    KSTAG   PH_ATTN_DEC
    cmp     dword [cb_dec_maxm], 2
    ja      .gqa_pf_dec_pairv
    mov     edi, ebx
    mov     esi, CK_ERGO_GQA_DECODEV
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [cb_n_dec_tiles]
    imul    ecx, [rsp + 32]
    imul    ecx, ecx, (MS_KV_PER_GPU * 32)
    mov     edi, ebx
    mov     r8d, 32
    mov     r9d, 4608
    call    kfd_mgpu_enqueue
    jmp     .gqa_pf_dec_done
.gqa_pf_dec_pairv:
    call    .gqa_use_verify
    jz      .gqa_pf_dec_pairv_k
    mov     edi, ebx                ; global layer: k_cb_gqa_verify_fp8_ergo over the verify tiles
    mov     esi, CK_ERGO_GQA_VERIFY
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [cb_n_dec_tiles]
    imul    ecx, [rsp + 32]
    imul    ecx, ecx, (MS_KV_PER_GPU * 32)
    mov     edi, ebx
    mov     r8d, 32
    mov     r9d, GQA_VERIFY_LDS
    call    kfd_mgpu_enqueue
    jmp     .gqa_pf_dec_done
.gqa_pf_dec_pairv_k:
    mov     edi, ebx                ; speculative verify tiles (K + 1 rows)
    mov     esi, CK_ERGO_GQA_PAIRV
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [cb_n_dec_tiles]
    imul    ecx, [rsp + 32]
    imul    ecx, ecx, (MS_KV_PER_GPU * 128)
    mov     edi, ebx
    mov     r8d, 128
    mov     r9d, 18432
    call    kfd_mgpu_enqueue
.gqa_pf_dec_done:
    KSTAG   PH_ATTN
.gqa_pf_main:
    ; kernarg on its own 128 B line: with --pf-overlap the dispatch has no acquire fence
    mov     eax, ebx
    imul    rax, rax, CbGpuWs_size
    test    qword [cb_ws + rax + CbGpuWs.ka_cursor], 64
    jz      .pf_ka_al
    mov     edi, ebx
    mov     esi, 64
    call    cb_alloc_ka
.pf_ka_al:
    mov     edi, ebx
    mov     esi, CB_PF_KA
    call    cb_alloc_ka
    mov     rdx, [r12 + 0x00]
    mov     [rax + 0x00], rdx       ; O_part / BF16 out
    mov     rdx, [r12 + 0x20]
    mov     [rax + 0x08], rdx       ; ml_part (0 when fused)
    mov     rdx, [r12 + 0x08]
    mov     [rax + 0x10], rdx       ; q_rot
    mov     rdx, [r12 + 0x10]
    mov     [rax + 0x18], rdx       ; k_pool[il]
    mov     rdx, [r12 + 0x18]
    mov     [rax + 0x20], rdx       ; v_pool[il]
    mov     rdx, [r12 + 0x58]
    mov     [rax + 0x28], rdx       ; k_scale_pool[il]
    mov     rdx, [r12 + 0x60]
    mov     [rax + 0x30], rdx       ; v_scale_pool[il]
    mov     rdx, [r12 + 0x48]
    mov     [rax + 0x38], rdx       ; block table
    mov     rdx, [cb_meta_dev + rbx*8]
    lea     rdx, [rdx + CB_SM_ATTN_PF_TILES]
    mov     [rax + 0x40], rdx       ; prefill tiles
    mov     dword [rax + 0x48], CB_KV_POOL_PAGES
    mov     edx, [r12 + 0x28]
    mov     [rax + 0x4C], edx       ; max_pages_req
    mov     edx, [r12 + 0x30]
    mov     [rax + 0x50], edx       ; window
    mov     edx, [r12 + 0x40]
    mov     [rax + 0x54], edx       ; M_total
    mov     edx, [r12 + 0x44]
    test    edx, edx
    jz      .pf_nsp_ok              ; fused: stays 0
    mov     edx, [cb_pf_nsp]
.pf_nsp_ok:
    mov     [rax + 0x58], edx       ; n_splits (0 = fused; the prefill split cap in mixed steps)
    mov     dword [rax + 0x5C], 0
    mov     qword [rax + 0x60], 0   ; Triton scratch pointers
    mov     qword [rax + 0x68], 0
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_ERGO_GQA_PF
    cmp     dword [ergo_pf16], 0
    je      .pf_k32
    mov     esi, CK_ERGO_GQA_PF16
.pf_k32:
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [cb_n_pf_tiles]
    imul    ecx, [cb_pf_nsp]
    imul    ecx, ecx, (MS_KV_PER_GPU * 128)
    mov     edi, ebx
    mov     r8d, 128
    mov     r9d, CB_PF_LDS
    cmp     dword [ergo_pf16], 0
    je      .pf_geo32
    shl     ecx, 1                  ; 256 threads a workgroup
    mov     r8d, 256
    mov     r9d, CB_PF16_LDS
.pf_geo32:
    ; With decode/verify tiles dispatched just before (barrier + agent acquire, after the rope/KV
    ; write), the prefill tiles need nothing from them (disjoint rows of the partials / output):
    ; no barrier bit, so they start while the verify kernel runs. The merge keeps its barrier.
    cmp     dword [cb_n_dec_tiles], 0
    je      .pf_bar
    cmp     dword [ergo_pf_overlap], 0
    je      .pf_bar
    call    kfd_mgpu_enqueue_nobar
    jmp     .gqa_disp_done
.pf_bar:
    call    kfd_mgpu_enqueue
.gqa_disp_done:

    KSTAG   PH_MERGE
    ; A4b. LSE merge of the splits -> attn_out_bf16 (no gate, no per-head norm)
    cmp     dword [rsp + 32], 1
    je      .gqa_done
    mov     edi, ebx
    mov     esi, 48
    call    cb_alloc_ka
    mov     rdx, [rbp + CbGpuWs.attn_out_bf16]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.sk_partials]
    mov     [rax + 0x08], rdx       ; O_part
    add     rdx, CB_SK_ML_OFF
    mov     [rax + 0x10], rdx       ; ml_part
    mov     qword [rax + 0x18], 0   ; (Muse attn_gate) unused
    mov     ecx, [rsp + 8]
    imul    ecx, ecx, MS_Q_PER_GPU  ; total_heads = M * 16
    mov     [rax + 0x20], ecx
    mov     edx, [rsp + 32]
    mov     [rax + 0x24], edx       ; n_splits
    mov     qword [rax + 0x28], 0
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_ERGO_GQA_MERGE
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 8]
    imul    ecx, ecx, MS_Q_PER_GPU
    shl     ecx, 5                  ; total_heads workgroups x 32
    mov     edi, ebx
    mov     r8d, 32
    xor     r9d, r9d
    call    kfd_mgpu_enqueue
.gqa_done:

    KSTAG   PH_OPROJ
    ; A5. o_proj: [M, 2048] x wo[8192, 2048]^T -> BF16 partial into cb_p2p_a[g]
    mov     r8, [rsp + 24]
    mov     r10, [r8 + ErgoLayer.wo]
    mov     r11, [cb_p2p_a + rbx*8]
    mov     eax, [rsp + 8]
    CB_DENSE DG_WO, ebx, r11, [rbp + CbGpuWs.attn_out_bf16], r10, eax

    inc     ebx
    jmp     .attn_g

.attn_ar:
    KSTAG   PH_AR_ATTN
    ; A6. 4-GPU Lamport AR: cb_p2p_a BF16 partials -> br_f32
    mov     edi, [rsp + 8]
    mov     esi, CbGpuWs.br_f32
    call    cb_ar_8k_bf16_to_f32

    ; ======================= Attention tail + FFN =======================
    xor     ebx, ebx
.ffn_g:
    cmp     ebx, [g_n_gpus]
    jge     .ffn_ar

    mov     edi, ebx
    call    cb_get_ws
    mov     rbp, rax
    mov     edi, ebx
    mov     esi, r14d
    call    ergo_get_layer
    mov     [rsp + 24], rax

    KSTAG   PH_BLEND
    ; A7. x_hidden = bc*RMSNorm(br)*post_attention_norm + rc*x_hidden; x = RMSNorm(x_hidden)*ffn_norm
    mov     r10, rax
    mov     edi, ebx
    mov     rsi, [r10 + ErgoLayer.post_attn_norm]
    mov     rdx, [r10 + ErgoLayer.attn_res_bc]
    mov     rcx, [r10 + ErgoLayer.attn_res_rc]
    mov     r8, [r10 + ErgoLayer.ffn_norm]
    mov     r9d, [rsp + 8]
    call    cb_disp_blend

    mov     r8, [rsp + 24]
    cmp     dword [r8 + ErgoLayer.is_dense], 0
    je      .moe_layer

    KSTAG   PH_DENSE
    ; ---- Dense FFN (layer 0): up [8192/GPU, 8192] relu^2 -> down [8192, 8192/GPU] ----
    mov     r10, [r8 + ErgoLayer.dense_up]
    mov     eax, [rsp + 8]
    CB_DENSE DG_L0UP, ebx, [rbp + CbGpuWs.ffn_mid_bf16], [rbp + CbGpuWs.x_bf16], r10, eax   ; relu(y)^2 -> bf16
    mov     r8, [rsp + 24]
    mov     r10, [r8 + ErgoLayer.dense_down]
    mov     r11, [cb_p2p_a + rbx*8]
    mov     eax, [rsp + 8]
    CB_DENSE DG_L0DN, ebx, r11, [rbp + CbGpuWs.ffn_mid_bf16], r10, eax
    jmp     .ffn_next_g

.moe_layer:
    KSTAG   PH_ROUTER_GEMM
    ; B1. Router logits: [M, 8192] x gate_kernel[256, 8192]^T -> F32 [M, 256]
    mov     r10, [r8 + ErgoLayer.gate_kernel]
    mov     eax, [rsp + 8]
    CB_DENSE DG_ROUTER, ebx, [rbp + CbGpuWs.router_logits], [rbp + CbGpuWs.x_bf16], r10, eax

    KSTAG   PH_ROUTER
    ; B2. k_ergo_router: sigmoid + bias top-8, renorm * sqrt(8), EP4 local ids
    mov     edi, ebx
    mov     esi, 48
    call    cb_alloc_ka
    mov     r8, [rsp + 24]
    mov     rdx, [rbp + CbGpuWs.topk_ids]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.topk_weights]
    mov     [rax + 0x08], rdx
    mov     rdx, [rbp + CbGpuWs.router_logits]
    mov     [rax + 0x10], rdx
    mov     [rax + 0x18], ebx       ; ep_rank
    mov     dword [rax + 0x1C], MS_EXPERTS_PER_GPU
    mov     dword [rax + 0x20], MS_ROUTED_SCALE_F32
    mov     edx, [rsp + 8]
    mov     [rax + 0x24], edx       ; B = M
    mov     rdx, [r8 + ErgoLayer.router_bias]
    mov     [rax + 0x28], rdx
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_ERGO_ROUTER
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 8]
    shl     ecx, 5                  ; M * 32
    mov     edi, ebx
    mov     r8d, 32
    xor     r9d, r9d
    call    kfd_mgpu_enqueue

    KSTAG   PH_QUANT
%ifdef ERGO_MOE_TEP4
    ; B3t. MXFP8 of x_bf16 [M, 8192] -> moe_pre_q4 (e4m3 [M, 8192]) + moe_pre_sc (e8m0 [M, 256])
    mov     edi, ebx
    mov     esi, 32
    call    cb_alloc_ka
    mov     rdx, [rbp + CbGpuWs.moe_pre_q4]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.moe_pre_sc]
    mov     [rax + 0x08], rdx
    mov     rdx, [rbp + CbGpuWs.x_bf16]
    mov     [rax + 0x10], rdx
    mov     ecx, [rsp + 8]
    mov     [rax + 0x18], ecx
    mov     dword [rax + 0x1C], 0
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_QUANT_MXFP8
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 8]
    shl     ecx, 8                  ; M workgroups x 256
    mov     edi, ebx
    mov     r8d, 256
    xor     r9d, r9d
    call    kfd_mgpu_enqueue

    ; B4t. BM-row tiles (plain local ids: pack_valid 0), max_tiles = [rsp+64]
    mov     edi, ebx
    mov     esi, 64
    call    cb_alloc_ka
    mov     rdx, [rbp + CbGpuWs.topk_ids]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.tile_local_e]
    mov     [rax + 0x08], rdx
    mov     rdx, [rbp + CbGpuWs.tile_tok_ids]
    mov     [rax + 0x10], rdx
    mov     rdx, [rbp + CbGpuWs.tok_tile_slot]
    mov     [rax + 0x18], rdx
    mov     rdx, [rbp + CbGpuWs.meta]
    mov     [rax + 0x20], rdx
    mov     ecx, [rsp + 8]
    mov     [rax + 0x28], ecx
    mov     ecx, [rsp + 76]
    mov     [rax + 0x2C], ecx       ; max_tiles
    mov     dword [rax + 0x30], 0   ; pack_valid 0: tile_local_e = local expert
    mov     dword [rax + 0x34], 0
    mov     qword [rax + 0x38], 0
    mov     r12, rax
    mov     esi, CK_MOE_BUCKET_FAST
    cmp     dword [rsp + 72], 5
    jb      .t4_bk_k
    mov     esi, CK_BUCKET_M32
    je      .t4_bk_k
    mov     esi, CK_BUCKET_M64
.t4_bk_k:
    mov     edi, ebx
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, (64 * 256)
    mov     edi, ebx
    mov     r8d, 256
    mov     r9d, 2048
    call    kfd_mgpu_enqueue

    ; B5t. tep4 expert up (TDM row gather, relu^2 -> MXFP8 tile rows)
    mov     edi, ebx
    mov     esi, T4U(KARG_SIZE)
    call    cb_alloc_ka
    mov     r8, [rsp + 24]
    mov     rdx, [rbp + CbGpuWs.tile_mid_q4]
    mov     [rax + T4U(KA_Y)], rdx
    mov     rdx, [rbp + CbGpuWs.tile_mid_sc]
    mov     [rax + T4U(KA_YS)], rdx
    mov     rdx, [rbp + CbGpuWs.moe_pre_q4]
    mov     [rax + T4U(KA_X)], rdx
    mov     rdx, [rbp + CbGpuWs.moe_pre_sc]
    mov     [rax + T4U(KA_XS)], rdx
    mov     rdx, [r8 + ErgoLayer.exp_up_w]
    mov     [rax + T4U(KA_W)], rdx              ; preshuffled [64, 4096/16, 4096*16]
    mov     rdx, [r8 + ErgoLayer.exp_up_s]
    mov     [rax + T4U(KA_WS)], rdx             ; swizzled [64, 4096/32, 256*32]
    mov     rdx, [rbp + CbGpuWs.tile_local_e]
    mov     [rax + T4U(KA_TILEE)], rdx
    mov     rdx, [rbp + CbGpuWs.tile_tok_ids]
    mov     [rax + T4U(KA_TILETOK)], rdx
    mov     rdx, [rbp + CbGpuWs.meta]
    mov     [rax + T4U(KA_META)], rdx
    mov     ecx, [rsp + 76]
    mov     [rax + T4U(KA_MAX_TILES)], ecx
    mov     ecx, [rsp + 8]
    mov     [rax + T4U(KA_N_X_ROWS)], ecx
    mov     qword [rax + T4U(KA_GLOBAL_SCRATCH)], 0
    mov     qword [rax + T4U(KA_PROFILE_SCRATCH)], 0
    mov     r12, rax
    mov     esi, CK_T4_UP_M16
    mov     r13d, ERGO_MOE_UP_M16_N128_K512_B2_LDS
    mov     dword [rsp + 80], (T4_UP_NB * 128)      ; max_tiles * 32 workgroups x 128
    cmp     dword [rsp + 72], 5
    jb      .t4_up_k
    mov     esi, CK_T4_UP_M32
    mov     r13d, ERGO_MOE_UP_M32_N128_K512_B2_LDS
    je      .t4_up_k
    mov     esi, CK_T4_UP_M64
    mov     r13d, ERGO_MOE_UP_M64_N256_K256_B2_W4M2_LDS
    mov     dword [rsp + 80], (MS_MOE_INTER / 256 * 128)   ; BLOCK_N 256: max_tiles * 16 workgroups x 128
    cmp     dword [ergo_moe_v3], 0
    je      .t4_up_k
    mov     esi, CK_T4_UP_V3
    mov     r13d, ERGO_MOE_UP_M64_N256_K256_V3_AGY_LDS
.t4_up_k:
    mov     edi, ebx
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 76]
    imul    ecx, [rsp + 80]
    mov     edi, ebx
    mov     r8d, 128
    mov     r9d, r13d
    call    kfd_mgpu_enqueue

    ; B6t. tep4 expert down -> BF16 tile rows (in tile_dn_f32)
    mov     edi, ebx
    mov     esi, T4D(KARG_SIZE)
    call    cb_alloc_ka
    mov     r8, [rsp + 24]
    mov     rdx, [rbp + CbGpuWs.tile_dn_f32]
    mov     [rax + T4D(KA_Y)], rdx
    mov     rdx, [rbp + CbGpuWs.tile_mid_q4]
    mov     [rax + T4D(KA_X)], rdx
    mov     rdx, [rbp + CbGpuWs.tile_mid_sc]
    mov     [rax + T4D(KA_XS)], rdx
    mov     rdx, [r8 + ErgoLayer.exp_dn_w]
    mov     [rax + T4D(KA_W)], rdx              ; preshuffled [64, 8192/16, 2048*16]
    mov     rdx, [r8 + ErgoLayer.exp_dn_s]
    mov     [rax + T4D(KA_WS)], rdx             ; swizzled [64, 8192/32, 128*32]
    mov     rdx, [rbp + CbGpuWs.tile_local_e]
    mov     [rax + T4D(KA_TILEE)], rdx
    mov     rdx, [rbp + CbGpuWs.tile_tok_ids]
    mov     [rax + T4D(KA_TILETOK)], rdx
    mov     rdx, [rbp + CbGpuWs.meta]
    mov     [rax + T4D(KA_META)], rdx
    mov     ecx, [rsp + 76]
    mov     [rax + T4D(KA_MAX_TILES)], ecx
    mov     ecx, [rsp + 8]
    mov     [rax + T4D(KA_N_X_ROWS)], ecx
    mov     qword [rax + T4D(KA_GLOBAL_SCRATCH)], 0
    mov     qword [rax + T4D(KA_PROFILE_SCRATCH)], 0
    mov     r12, rax
    mov     esi, CK_T4_DN_M16
    mov     r13d, ERGO_MOE_DN_M16_N128_K512_B2_LDS
    mov     dword [rsp + 80], (T4_DN_NB * 128)      ; max_tiles * 64 workgroups x 128
    cmp     dword [rsp + 72], 5
    jb      .t4_dn_k
    mov     esi, CK_T4_DN_M32
    mov     r13d, ERGO_MOE_DN_M32_N128_K512_B2_LDS
    je      .t4_dn_k
    mov     esi, CK_T4_DN_M64
    mov     r13d, ERGO_MOE_DN_M64_N256_K256_B2_W4M2_LDS
    mov     dword [rsp + 80], (MS_HIDDEN / 256 * 128)      ; BLOCK_N 256: max_tiles * 32 workgroups x 128
    cmp     dword [ergo_moe_v3], 0
    je      .t4_dn_k
    mov     esi, CK_T4_DN_V3
    mov     r13d, ERGO_MOE_DN_M64_N256_K256_V3_AGY_LDS
.t4_dn_k:
    mov     edi, ebx
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 76]
    imul    ecx, [rsp + 80]
    mov     edi, ebx
    mov     r8d, 128
    mov     r9d, r13d
    call    kfd_mgpu_enqueue

    ; B7t. per-route expert_output_norm * topk weight, summed -> BF16 cb_p2p_a[g]
    mov     edi, ebx
    mov     esi, 64
    call    cb_alloc_ka
    mov     r8, [rsp + 24]
    mov     rdx, [cb_p2p_a + rbx*8]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.tile_dn_f32]
    mov     [rax + 0x08], rdx       ; BF16 tile rows
    mov     rdx, [rbp + CbGpuWs.tok_tile_slot]
    mov     [rax + 0x10], rdx
    mov     rdx, [rbp + CbGpuWs.topk_weights]
    mov     [rax + 0x18], rdx
    mov     rdx, [r8 + ErgoLayer.exp_out_norm]
    mov     [rax + 0x20], rdx
    mov     rdx, [rbp + CbGpuWs.tile_local_e]
    mov     [rax + 0x28], rdx
    mov     edx, [rsp + 8]
    mov     [rax + 0x30], edx
    mov     dword [rax + 0x34], MS_RMS_EPS_F32
    mov     edx, [rsp + 72]
    mov     [rax + 0x38], edx       ; tile_shift = log2(BM)
    mov     dword [rax + 0x3C], 0
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_NORM_SCAT_Y16
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 8]
    shl     ecx, 8
    mov     edi, ebx
    mov     r8d, 256
    mov     r9d, 64
    call    kfd_mgpu_enqueue
%else
    ; B3. MXFP4 quant of x_norm [M, 8192] -> moe_pre_q4 [M, 4096 B] + moe_pre_sc [M, 256]
    mov     edi, ebx
    mov     esi, 32
    call    cb_alloc_ka
    mov     rdx, [rbp + CbGpuWs.moe_pre_q4]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.moe_pre_sc]
    mov     [rax + 0x08], rdx
    mov     rdx, [rbp + CbGpuWs.x_norm]
    mov     [rax + 0x10], rdx
    mov     ecx, [rsp + 8]
    shl     ecx, 13                 ; N = M * 8192
    mov     [rax + 0x18], ecx
    mov     dword [rax + 0x1C], 0
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_QUANT_MXFP4
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 8]
    shl     ecx, 13                 ; grid_x = N
    mov     edi, ebx
    mov     r8d, 128
    mov     r9d, 16
    call    kfd_mgpu_enqueue

    KSTAG   PH_BUCKET
    ; B4. k_cb_moe_bucket_fast (TP4: 64 WGs, one per local expert; pack valid rows)
    mov     edi, ebx
    mov     esi, 64
    call    cb_alloc_ka
    mov     rdx, [rbp + CbGpuWs.topk_ids]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.tile_local_e]
    mov     [rax + 0x08], rdx
    mov     rdx, [rbp + CbGpuWs.tile_tok_ids]
    mov     [rax + 0x10], rdx
    mov     rdx, [rbp + CbGpuWs.tok_tile_slot]
    mov     [rax + 0x18], rdx
    mov     rdx, [rbp + CbGpuWs.meta]
    mov     [rax + 0x20], rdx
    mov     ecx, [rsp + 8]
    mov     [rax + 0x28], ecx
    mov     ecx, [rsp + 16]
    mov     [rax + 0x2C], ecx       ; max_tiles = num_moe_slots
    mov     dword [rax + 0x30], 1   ; pack valid rows (MXFP4 M16 kernels)
    mov     dword [rax + 0x34], 0
    mov     qword [rax + 0x38], 0
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_MOE_BUCKET_FAST
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, (64 * 256)
    mov     edi, ebx
    mov     r8d, 256
    mov     r9d, 2048
    call    kfd_mgpu_enqueue

    KSTAG   PH_MOE_UP
    ; B5. Routed up + relu^2 + MXFP4 requant (direct token-id gather of moe_pre rows)
    ;     Kernarg layout of k_cb_moe_up_relu2_mxfp4_persist_tk512_ergo (W/Ws in Muse's gate slots).
    mov     edi, ebx
    mov     esi, 112
    call    cb_alloc_ka
    mov     r8, [rsp + 24]
    mov     rdx, [rbp + CbGpuWs.tile_mid_q4]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.tile_mid_sc]
    mov     [rax + 0x08], rdx
    mov     rdx, [rbp + CbGpuWs.moe_pre_q4]
    mov     [rax + 0x10], rdx
    mov     rdx, [rbp + CbGpuWs.moe_pre_sc]
    mov     [rax + 0x18], rdx
    mov     rdx, [r8 + ErgoLayer.exp_up_w]
    mov     [rax + 0x20], rdx       ; W  [64, 4096, 4096 B] (Muse gate slot)
    mov     rdx, [r8 + ErgoLayer.exp_up_s]
    mov     [rax + 0x28], rdx       ; Ws [64, 4096, 256]
    mov     qword [rax + 0x30], 0   ; (Muse Wu) unused
    mov     qword [rax + 0x38], 0   ; (Muse Wus) unused
    mov     rdx, [rbp + CbGpuWs.tile_local_e]
    mov     [rax + 0x40], rdx
    mov     dword [rax + 0x48], 16                          ; M_TILE
    mov     dword [rax + 0x4C], MS_MOE_INTER                ; N = 4096
    mov     dword [rax + 0x50], MS_HIDDEN                   ; K = 8192
    mov     dword [rax + 0x54], (MS_MOE_INTER * (MS_HIDDEN / 2))   ; expert stride (weights)
    mov     dword [rax + 0x58], (MS_MOE_INTER * (MS_HIDDEN / 32))  ; expert stride (scales)
    mov     dword [rax + 0x5C], 0
    mov     rdx, [rbp + CbGpuWs.meta]
    mov     [rax + 0x60], rdx       ; meta[0] = active tiles
    mov     rdx, [rbp + CbGpuWs.tile_tok_ids]
    mov     [rax + 0x68], rdx       ; direct indirect gather
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_ERGO_MOE_UP
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, (ERGO_UP_GRID_WGS * ERGO_UP_BLOCK)
    mov     edi, ebx
    mov     r8d, ERGO_UP_BLOCK
    mov     r9d, ERGO_UP_LDS
    call    kfd_mgpu_enqueue

    KSTAG   PH_MOE_DN
    ; B6. Routed down: tile_mid [rows, 4096] x down[8192, 4096] -> tile_dn_f32 [rows, 8192]
    mov     edi, ebx
    mov     esi, 96
    call    cb_alloc_ka
    mov     r8, [rsp + 24]
    mov     rdx, [rbp + CbGpuWs.tile_dn_f32]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.tile_mid_q4]
    mov     [rax + 0x08], rdx
    mov     rdx, [rbp + CbGpuWs.tile_mid_sc]
    mov     [rax + 0x10], rdx
    mov     rdx, [r8 + ErgoLayer.exp_dn_w]
    mov     [rax + 0x18], rdx
    mov     rdx, [r8 + ErgoLayer.exp_dn_s]
    mov     [rax + 0x20], rdx
    mov     rdx, [rbp + CbGpuWs.tile_local_e]
    mov     [rax + 0x28], rdx
    mov     dword [rax + 0x30], 16                          ; M_TILE
    mov     dword [rax + 0x34], MS_HIDDEN                   ; N = 8192
    mov     dword [rax + 0x38], MS_MOE_INTER                ; K = 4096
    mov     dword [rax + 0x3C], (16 * (MS_MOE_INTER / 2))
    mov     dword [rax + 0x40], (16 * (MS_MOE_INTER / 32))
    mov     dword [rax + 0x44], (MS_HIDDEN * (MS_MOE_INTER / 2))   ; expert stride (weights)
    mov     dword [rax + 0x48], (MS_HIDDEN * (MS_MOE_INTER / 32))  ; expert stride (scales)
    mov     dword [rax + 0x4C], 0
    mov     rdx, [rbp + CbGpuWs.meta]
    mov     [rax + 0x50], rdx
    mov     qword [rax + 0x58], 0
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_ERGO_MOE_DN
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, (ERGO_DN_GRID_WGS * ERGO_DN_BLOCK)
    mov     edi, ebx
    mov     r8d, ERGO_DN_BLOCK
    mov     r9d, ERGO_DN_LDS
    call    kfd_mgpu_enqueue

    KSTAG   PH_SCATTER
    ; B7. Per-route expert_output_norm + topk weight + deterministic sum -> BF16 cb_p2p_a[g]
    mov     edi, ebx
    mov     esi, 64
    call    cb_alloc_ka
    mov     r8, [rsp + 24]
    mov     rdx, [cb_p2p_a + rbx*8]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.tile_dn_f32]
    mov     [rax + 0x08], rdx
    mov     rdx, [rbp + CbGpuWs.tok_tile_slot]
    mov     [rax + 0x10], rdx
    mov     rdx, [rbp + CbGpuWs.topk_weights]
    mov     [rax + 0x18], rdx
    mov     rdx, [r8 + ErgoLayer.exp_out_norm]
    mov     [rax + 0x20], rdx
    mov     rdx, [rbp + CbGpuWs.tile_local_e]
    mov     [rax + 0x28], rdx
    mov     edx, [rsp + 8]
    mov     [rax + 0x30], edx
    mov     dword [rax + 0x34], MS_RMS_EPS_F32
    mov     qword [rax + 0x38], 0
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_ERGO_MOE_NORM_SCAT
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 8]
    shl     ecx, 8
    mov     edi, ebx
    mov     r8d, 256
    mov     r9d, 64                 ; agy kernels: 2 x 32 B reduction slots
    call    kfd_mgpu_enqueue
%endif

.ffn_next_g:
    inc     ebx
    jmp     .ffn_g

.ffn_ar:
    ; MoE layers with M <= CB_FOLD_SH_MAX_M: the shared expert's down projection writes its BF16
    ; partials into rows M..2M-1 of cb_p2p_a, after the routed partials, and ONE all-reduce of
    ; 2M rows returns both sums in br_f32 (routed rows 0..M-1, shared rows M..2M-1). The
    ; shared sum cannot be added to the routed partials before the reduction: its output
    ; RMSNorm needs the full sum. Saves one collective per MoE layer (63 per step).
    xor     ebx, ebx
    mov     edi, ebx
    mov     esi, r14d
    call    ergo_get_layer
    mov     dword [rsp + 64], 0     ; 1 = shared expert folded into the routed all-reduce, 2 = token-parallel
    cmp     dword [rax + ErgoLayer.is_dense], 0
    jne     .ffn_ar_one
    mov     ecx, [ergo_shtp_min_m]
    test    ecx, ecx
    jz      .no_shtp
    cmp     [rsp + 8], ecx
    jb      .no_shtp
    cmp     qword [rax + ErgoLayer.shared_dn_full], 0
    je      .no_shtp
    mov     dword [rsp + 64], 2
    jmp     .sh_g
.no_shtp:
    cmp     dword [rsp + 8], CB_FOLD_SH_MAX_M
    ja      .ffn_ar_one
    mov     dword [rsp + 64], 1
    jmp     .sh_g
.ffn_ar_one:
    KSTAG   PH_AR_FFN
    ; AR of the dense FFN output (L0) or the routed sum (L1..63) -> br_f32
    mov     edi, [rsp + 8]
    mov     esi, CbGpuWs.br_f32
    call    cb_ar_8k_bf16_to_f32

    KSTAG   PH_SH_UP
    ; Shared expert (MoE layers): TP4 up [2048/GPU, 8192] relu^2 -> down [8192, 2048/GPU]
    xor     ebx, ebx
    mov     edi, ebx
    mov     esi, r14d
    call    ergo_get_layer
    cmp     dword [rax + ErgoLayer.is_dense], 0
    jne     .ffn_tail
.sh_g:
    KSTAG   PH_SH_UP
    cmp     ebx, [g_n_gpus]
    jge     .sh_ar
    mov     edi, ebx
    call    cb_get_ws
    mov     rbp, rax
    mov     edi, ebx
    mov     esi, r14d
    call    ergo_get_layer
    mov     [rsp + 24], rax
    cmp     dword [rsp + 64], 2
    je      .shtp_g

    mov     r10, [rax + ErgoLayer.shared_up]
    mov     eax, [rsp + 8]
    CB_DENSE DG_SHUP, ebx, [rbp + CbGpuWs.ffn_mid_bf16], [rbp + CbGpuWs.x_bf16], r10, eax   ; relu(y)^2 -> bf16
    KSTAG   PH_SH_DN
    mov     r8, [rsp + 24]
    mov     r10, [r8 + ErgoLayer.shared_dn]
    mov     r11, [cb_p2p_a + rbx*8]
    cmp     dword [rsp + 64], 0
    je      .sh_dn_out
    mov     eax, [rsp + 8]
    shl     rax, 14                 ; folded: rows M.. (BF16 row = 16 KiB)
    add     r11, rax
.sh_dn_out:
    mov     eax, [rsp + 8]
    CB_DENSE DG_SHDN, ebx, r11, [rbp + CbGpuWs.ffn_mid_bf16], r10, eax
    inc     ebx
    jmp     .sh_g

.shtp_g:
    ; Token-parallel shared expert: GPU ebx owns rows r0 .. r0 + n - 1, q = ceil(M / 4),
    ; r0 = min(M, ebx q), n = min(M - r0, q); whole shared weights (L0-shaped GEMMs, 8192 x 8192)
    mov     eax, [rsp + 8]
    add     eax, 3
    shr     eax, 2
    mov     ecx, eax
    imul    ecx, ebx
    mov     edx, [rsp + 8]
    cmp     ecx, edx
    cmova   ecx, edx
    sub     edx, ecx
    cmp     edx, eax
    cmova   edx, eax
    mov     r12d, ecx               ; r0
    mov     r13d, edx               ; n
    test    r13d, r13d
    jz      .shtp_next
    mov     rcx, [rbp + CbGpuWs.x_bf16]
    mov     eax, r12d
    shl     rax, 14                 ; BF16 row = 16 KiB
    add     rcx, rax
    mov     r8, [rsp + 24]
    mov     r10, [r8 + ErgoLayer.shared_up_full]
    CB_DENSE DG_L0UP, ebx, [rbp + CbGpuWs.ffn_mid_bf16], rcx, r10, r13d   ; relu(y)^2 -> bf16 [n, 8192]
    KSTAG   PH_SH_DN
    mov     r8, [rsp + 24]
    mov     r10, [r8 + ErgoLayer.shared_dn_full]
    CB_DENSE DG_L0DN, ebx, [rbp + CbGpuWs.sh_f32], [rbp + CbGpuWs.ffn_mid_bf16], r10, r13d   ; bf16 [n, 8192]
    KSTAG   PH_NORM_ACC
    ; routed partial rows r0.. (cb_p2p_a, BF16) += RMSNorm(shared rows) * shared_expert_output_norm
    mov     edi, ebx
    mov     esi, 32
    call    cb_alloc_ka
    mov     rdx, [cb_p2p_a + rbx*8]
    mov     ecx, r12d
    shl     rcx, 14
    add     rdx, rcx
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.sh_f32]
    mov     [rax + 0x08], rdx
    mov     r8, [rsp + 24]
    mov     rdx, [r8 + ErgoLayer.shared_out_norm]
    mov     [rax + 0x10], rdx
    mov     dword [rax + 0x18], MS_F32_ONE
    mov     dword [rax + 0x1C], MS_HIDDEN
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_NORM_ADD_BF16
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, r13d
    shl     ecx, 8
    mov     edi, ebx
    mov     r8d, 256
    mov     r9d, 32
    call    kfd_mgpu_enqueue
.shtp_next:
    inc     ebx
    jmp     .sh_g

.sh_ar:
    cmp     dword [rsp + 64], 2
    jne     .sh_ar_fold
    KSTAG   PH_AR_FFN
    mov     edi, [rsp + 8]          ; one all-reduce of M rows: routed + normed shared -> br_f32
    mov     esi, CbGpuWs.br_f32
    call    cb_ar_8k_bf16_to_f32
    jmp     .ffn_tail
.sh_ar_fold:
    cmp     dword [rsp + 64], 0
    je      .sh_ar_sep
    KSTAG   PH_AR_FFN
    mov     edi, [rsp + 8]
    shl     edi, 1                  ; one all-reduce of 2M rows -> br_f32 [routed | shared]
    mov     esi, CbGpuWs.br_f32
    call    cb_ar_8k_bf16_to_f32
    jmp     .shn_start
.sh_ar_sep:
    KSTAG   PH_AR_SH
    mov     edi, [rsp + 8]
    mov     esi, CbGpuWs.sh_f32
    call    cb_ar_8k_bf16_to_f32
.shn_start:

    KSTAG   PH_NORM_ACC
    ; B9. br_f32 += RMSNorm(sh_f32) * shared_expert_output_norm
    xor     ebx, ebx
.shn_g:
    cmp     ebx, [g_n_gpus]
    jge     .ffn_tail
    mov     edi, ebx
    call    cb_get_ws
    mov     rbp, rax
    mov     edi, ebx
    mov     esi, r14d
    call    ergo_get_layer
    mov     r13, rax
    mov     edi, ebx
    mov     esi, 32
    call    cb_alloc_ka
    mov     rdx, [rbp + CbGpuWs.br_f32]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.sh_f32]
    cmp     dword [rsp + 64], 0
    je      .shn_src
    mov     rdx, [rbp + CbGpuWs.br_f32]  ; folded: shared sum = br_f32 rows M..2M-1 (f32 row = 32 KiB)
    mov     ecx, [rsp + 8]
    shl     rcx, 15
    add     rdx, rcx
.shn_src:
    mov     [rax + 0x08], rdx
    mov     rdx, [r13 + ErgoLayer.shared_out_norm]
    mov     [rax + 0x10], rdx
    mov     dword [rax + 0x18], MS_F32_ONE
    mov     dword [rax + 0x1C], MS_HIDDEN
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_ERGO_NORM_ACC_ROWS
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp + 8]
    shl     ecx, 8
    mov     edi, ebx
    mov     r8d, 256
    mov     r9d, 32
    call    kfd_mgpu_enqueue
    inc     ebx
    jmp     .shn_g

.ffn_tail:
    KSTAG   PH_TAIL
    ; FFN tail: x_hidden = bc*RMSNorm(br)*post_ffn_norm + rc*x_hidden;
    ; x = RMSNorm(x_hidden) * (attention_norm of il+1 | final norm after il = 63)
    xor     ebx, ebx
.tail_g:
    cmp     ebx, [g_n_gpus]
    jge     .layer_next
    lea     eax, [r14d + 1]
    cmp     eax, MS_N_LAYER
    jb      .tail_next_attn
    mov     rax, [g_ergo_final_norm + rbx*8]
    mov     [rsp + 56], rax
    jmp     .tail_go
.tail_next_attn:
    mov     edi, ebx
    lea     esi, [r14d + 1]
    call    ergo_get_layer
    mov     rax, [rax + ErgoLayer.attn_norm]
    mov     [rsp + 56], rax
.tail_go:
    mov     edi, ebx
    mov     esi, r14d
    call    ergo_get_layer
    mov     r10, rax
    mov     edi, ebx
    mov     rsi, [r10 + ErgoLayer.post_ffn_norm]
    mov     rdx, [r10 + ErgoLayer.ffn_res_bc]
    mov     rcx, [r10 + ErgoLayer.ffn_res_rc]
    mov     r8, [rsp + 56]
    mov     r9d, [rsp + 8]
    call    cb_disp_blend
    inc     ebx
    jmp     .tail_g

.layer_next:
    ; DSpark taps: pack this layer's residual into the drafter's tap buffer (no-op off the 5 tap layers)
    mov     rax, [rsp + 0]
    cmp     dword [rax + CbFwdArgs.capture_taps], 0
    je      .no_tap
    mov     edi, r14d
    mov     esi, [rsp + 8]
    call    ergo_cb_dspark_capture
.no_tap:
    ; Kick GPUs after layer 0 and every 4 layers to overlap host enqueue with GPU execution
    mov     eax, r14d
    and     eax, 3
    cmp     eax, 3
    je      .do_kick
    test    r14d, r14d
    jnz     .no_kick
.do_kick:
    call    kfd_mgpu_kick_all
.no_kick:
    inc     r14d
    jmp     .layer_lp

    ; --- Stage 2: LM head (x_bf16 already holds RMSNorm(x_hidden) * norm.weight) ---
    KSTAG_FIXED PH_LMHEAD
.final_stage:
    mov     r14d, [rsp + 48]        ; n_lm
    test    r14d, r14d
    jz      .sync_only

    xor     ebx, ebx
.lm_g:
    cmp     ebx, [g_n_gpus]
    jge     .lm_enqueued
    mov     edi, ebx
    call    cb_get_ws
    mov     rbp, rax

    mov     r12, [rsp + 0]
    cmp     qword [r12 + CbFwdArgs.lm_row_idx], 0
    je      .lm_contig
    ; Gather the selected rows: x_bf16[lm_row_idx[j]] -> x_norm F32 [n_lm] -> ffn_mid_bf16
    mov     edi, ebx
    mov     esi, 32
    call    cb_alloc_ka
    mov     rdx, [rbp + CbGpuWs.x_norm]
    mov     [rax + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.x_bf16]
    mov     [rax + 0x08], rdx
    mov     rdx, [cb_meta_dev + rbx*8]
    add     rdx, CB_SM_LM_ROWS
    mov     [rax + 0x10], rdx
    mov     dword [rax + 0x18], MS_HIDDEN
    mov     [rax + 0x1C], r14d
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_EMBED_BF16
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, r14d
    shl     ecx, 10                 ; n_lm * (8192 / 512) * 64
    mov     edi, ebx
    mov     r8d, 64
    xor     r9d, r9d
    call    kfd_mgpu_enqueue
    mov     r8d, r14d
    shl     r8d, 13
    mov     edi, ebx
    mov     esi, CK_F32_TO_BF16
    mov     rdx, [rbp + CbGpuWs.ffn_mid_bf16]
    mov     rcx, [rbp + CbGpuWs.x_norm]
    call    cb_disp_flat
    mov     r13, [rbp + CbGpuWs.ffn_mid_bf16]
    jmp     .lm_gemm
.lm_contig:
    mov     r13, [rbp + CbGpuWs.x_bf16]
    mov     eax, [rsp + 52]
    shl     rax, 14                 ; lm_start_tok * 8192 * 2
    add     r13, rax
.lm_gemm:
    ; logits F32 [n_lm, 65536] = A x output[65536, 8192]^T
    mov     r10, [g_ergo_output_w + rbx*8]
    CB_GEMM ebx, [rbp + CbGpuWs.logits], r13, r10, r14d, MS_VOCAB_PER_GPU, MS_HIDDEN, 0

    cmp     qword [ergo_cb_sample_hook], 0
    jne     .lm_next_g
    ; Greedy: k_lmhead_softcap_argmax with write_capped = 2 (raw argmax, no softcap)
    mov     edi, ebx
    mov     esi, 40
    call    cb_alloc_ka
    mov     rcx, rbx
    shl     rcx, 13                 ; g * 2048 * 4
    mov     rdx, [cb_argmax_vals]
    add     rdx, rcx
    mov     [rax + 0x00], rdx
    mov     rdx, [cb_argmax_ids]
    add     rdx, rcx
    mov     [rax + 0x08], rdx
    mov     rdx, [rbp + CbGpuWs.logits]
    mov     [rax + 0x10], rdx
    mov     dword [rax + 0x18], MS_VOCAB_PER_GPU
    mov     ecx, ebx
    shl     ecx, 16                 ; vocab_offset = g * 65536
    mov     [rax + 0x1C], ecx
    mov     [rax + 0x20], r14d      ; B = n_lm
    mov     dword [rax + 0x24], 2   ; raw argmax
    mov     r12, rax
    mov     edi, ebx
    mov     esi, CK_LMHEAD_ARGMAX
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, r14d
    shl     ecx, 5                  ; n_lm * 32
    mov     edi, ebx
    mov     r8d, 32
    xor     r9d, r9d
    call    kfd_mgpu_enqueue
.lm_next_g:
    inc     ebx
    jmp     .lm_g

.lm_enqueued:
    KSTAG_FIXED PH_SAMPLE
    mov     rax, [ergo_cb_sample_hook]
    test    rax, rax
    jz      .lm_argmax
    ; Sampling hook: syncs, samples from ergo_cb_get_logits(g), writes out_preds
    call    kfd_mgpu_kick_all
    mov     r12, [rsp + 0]
    mov     rdi, r12
    mov     esi, r14d
    mov     rdx, [r12 + CbFwdArgs.lm_row_idx]
    mov     rax, [ergo_cb_sample_hook]
    call    rax
    call    cb_lamp_err_rc
    jmp     .ret

.lm_argmax:
    call    kfd_mgpu_sync_all
    test    rax, rax
    js      .ret
    mov     r12, [rsp + 0]
    mov     rdi, [r12 + CbFwdArgs.out_preds]
    mov     esi, r14d
    mov     rdx, [r12 + CbFwdArgs.lm_row_idx]
    call    cb_reduce_argmax_host
    xor     eax, eax
    call    cb_lamp_err_rc
    jmp     .ret

.sync_only:
    call    kfd_mgpu_sync_all
    test    rax, rax
    js      .ret
    xor     eax, eax
    call    cb_lamp_err_rc
    jmp     .ret

.err_inval:
    mov     eax, -22
.ret:
    call    cb_kstamp_end           ; disarm; write the step's stamps if eax >= 0 (preserves all)
    add     rsp, 88
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret


; ============================================================================
; cb_publish_meta(rdi = CbFwdArgs*, esi = M, edx = n_tiles, ecx = n_lm)
; Writes this step's GPU-read metadata from cb_meta_host into every GPU's cb_meta_dev (tok_meta, the tile
; lists, the LM row map), then syncs the block-table rows the step reads into every GPU's VRAM mirrors:
; for each request slot in the batch, entries [0, pages needed) of bt_full and bt_swa are compared in
; 32-byte blocks against the shadow, and only changed blocks are written (to the shadow and every mirror).
; The scheduler's tables are plain host memory; nothing on the GPU reads them.
; ============================================================================
cb_publish_meta:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 24
    mov     r12, rdi
    mov     [rsp + 0], esi          ; M
    mov     [rsp + 4], edx          ; n_tiles
    mov     [rsp + 8], ecx          ; n_lm

    ; 1. metadata, every GPU
    xor     ebx, ebx
.pm_g:
    cmp     ebx, [g_n_gpus]
    jge     .pm_bt
    mov     rbp, [cb_meta_dev + rbx*8]
    lea     rsi, [cb_meta_host + CB_SM_TOK_META]
    lea     rdi, [rbp + CB_SM_TOK_META]
    mov     ecx, [rsp + 0]          ; M u64
    rep     movsq
    lea     rsi, [cb_meta_host + CB_SM_ATTN_TILES]
    lea     rdi, [rbp + CB_SM_ATTN_TILES]
    mov     ecx, [rsp + 4]
    shl     ecx, 1                  ; 16 B a tile
    rep     movsq
    mov     ecx, [cb_n_pf_tiles]
    test    ecx, ecx
    jz      .pm_lm
    lea     rsi, [cb_meta_host + CB_SM_ATTN_PF_TILES]
    lea     rdi, [rbp + CB_SM_ATTN_PF_TILES]
    shl     ecx, 1
    rep     movsq
    mov     ecx, [cb_n_dec_tiles]
    lea     rsi, [cb_meta_host + CB_SM_ATTN_DEC_TILES]
    lea     rdi, [rbp + CB_SM_ATTN_DEC_TILES]
    shl     ecx, 1
    rep     movsq
.pm_lm:
    cmp     qword [r12 + CbFwdArgs.lm_row_idx], 0
    je      .pm_g_next
    mov     ecx, [rsp + 8]
    test    ecx, ecx
    jle     .pm_g_next
    lea     rsi, [cb_meta_host + CB_SM_LM_ROWS]
    lea     rdi, [rbp + CB_SM_LM_ROWS]
    rep     movsd
.pm_g_next:
    inc     ebx
    jmp     .pm_g

    ; 2. block tables: pages needed per slot = max over its tiles of (seq_pos + tile_m - 1) / 16 + 1
.pm_bt:
    lea     rdi, [cb_bt_need]
    xor     eax, eax
    mov     ecx, CB_MAX_REQS
    rep     stosd
    mov     rsi, [r12 + CbFwdArgs.attn_tiles]
    mov     ecx, [rsp + 4]
.pm_need:
    test    ecx, ecx
    jz      .pm_rows
    mov     edx, [rsi + 8]          ; req_slot
    cmp     edx, CB_MAX_REQS
    jae     .pm_need_next
    mov     eax, [rsi + 4]          ; seq_pos
    add     eax, [rsi + 12]         ; + tile_m
    dec     eax
    shr     eax, 4
    inc     eax                     ; pages
    add     eax, 7
    and     eax, -8                 ; whole 32-byte blocks
    cmp     eax, [r12 + CbFwdArgs.max_pages_req]
    jbe     .pm_need_cap
    mov     eax, [r12 + CbFwdArgs.max_pages_req]
.pm_need_cap:
    cmp     eax, [cb_bt_need + rdx*4]
    jbe     .pm_need_next
    mov     [cb_bt_need + rdx*4], eax
.pm_need_next:
    add     rsi, 16
    dec     ecx
    jmp     .pm_need
.pm_rows:
    xor     r13d, r13d              ; slot
.pm_slot:
    cmp     r13d, CB_MAX_REQS
    jge     .pm_done
    mov     r14d, [cb_bt_need + r13*4]
    test    r14d, r14d
    jz      .pm_slot_next
    mov     eax, r13d
    imul    eax, [r12 + CbFwdArgs.max_pages_req]
    shl     rax, 2
    mov     r15, rax                ; row byte offset
    mov     rdi, [r12 + CbFwdArgs.bt_full]
    lea     rsi, [cb_bt_full_shadow]
    lea     rdx, [cb_bt_full_dev]
    call    cb_sync_bt_row
    mov     rdi, [r12 + CbFwdArgs.bt_swa]
    lea     rsi, [cb_bt_swa_shadow]
    lea     rdx, [cb_bt_swa_dev]
    call    cb_sync_bt_row
.pm_slot_next:
    inc     r13d
    jmp     .pm_slot
.pm_done:
    vzeroupper
    add     rsp, 24
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; cb_sync_bt_row(rdi = source table, rsi = shadow, rdx = &mirror pointers[gpu]; r15 = row byte offset,
; r14d = entries to sync, a multiple of 8). Clobbers rax, rcx, r8-r11, ymm0-1.
cb_sync_bt_row:
    add     rdi, r15
    add     rsi, r15
    xor     ecx, ecx                ; byte offset in the row
    lea     r8d, [r14d * 4]
.sb_lp:
    cmp     ecx, r8d
    jae     .sb_ret
    vmovdqu ymm0, [rdi + rcx]
    vpcmpeqd ymm1, ymm0, [rsi + rcx]
    vpmovmskb eax, ymm1
    cmp     eax, -1
    je      .sb_next
    vmovdqu [rsi + rcx], ymm0
    inc     qword [cb_bt_sync_blocks]
    xor     r9d, r9d
.sb_g:
    cmp     r9d, [g_n_gpus]
    jge     .sb_next
    mov     r10, [rdx + r9*8]
    add     r10, r15
    vmovdqu [r10 + rcx], ymm0
    inc     r9d
    jmp     .sb_g
.sb_next:
    add     ecx, 32
    jmp     .sb_lp
.sb_ret:
    ret

; ============================================================================
; i32 ergo_cb_dflash2_step(rdi = const CbDfArgs *): the serve layer's drafting entry -> DSpark
; (dspark/dspark_runner.asm; -38 until ergo_cb_dspark_init has run).
; ============================================================================
extern ergo_cb_dspark_step_df
extern ergo_cb_dspark_capture
ergo_cb_dflash2_step:
muse_cb_dflash2_step:
    jmp     ergo_cb_dspark_step_df
