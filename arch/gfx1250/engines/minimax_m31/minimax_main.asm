; ============================================================================
; arch/gfx1250/engines/minimax_m31/minimax_main.asm
; Zero-libc Static ELF64 TP4/EP4 or TP8/EP8 Inference Engine for MiniMax M3.1 Flash
;
; CLI:
;   minimax_m31_kfd --model-dir <dir> [--prompt-ids <id,id,...>]
;                   [--max-tokens <N>] [--dry-run] [--repeat <N>] [--timings]
;                   [--serve <loopback-port>]
;                   [--dump-hidden] (rank-0 residuals to fd 3 on first pass)
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"
%include "minimax_consts.inc"
%include "prefill_layout.inc"

extern kfd_mgpu_init
extern kfd_mgpu_alloc_vram
extern kfd_mgpu_alloc_vram_p2p
extern kfd_mgpu_alloc_shared
extern kfd_mgpu_enqueue
extern kfd_mgpu_enqueue_nobar
extern kfd_mgpu_enqueue_sys
extern kfd_mgpu_enqueue_norel
extern kfd_mgpu_enqueue_nobar_norel
extern kfd_mgpu_ib_alloc
extern kfd_mgpu_ib_begin
extern kfd_mgpu_ib_end
extern kfd_mgpu_enqueue_ib
extern kfd_mgpu_sync_all
extern report_replay_timeout
global write_cstr, write_u64
extern kfd_mgpu_fini

extern serve_c1
%ifndef MM_CHECK_ATTENTION
extern c1_fd_cancelled
%endif
global forward_prompt, forward_one_token, g_n_prompt, g_decode_steps, g_durations
global g_cache_slots, g_c1_cancel_fd
global g_kv_k_pool, g_kv_v_pool, g_kv_ik_pool, g_kv_layer_stride_b
global g_karg_base, g_patch_rope, g_patch_gqa, g_last_splits
%ifdef MM_SPX_TP4
global g_last_block
%ifdef MM_BF16_ACT
global g_prefix_copy_bin, g_prefix_copy_len
%endif
%ifdef MM_CHUNK_PREFILL
global g_chunk_ib, g_chunk_code, g_chunk_dw
%endif
%endif
%ifdef MM_DSPARK
global forward_verify_8, rollback_kv_cache
global g_kcode_va, g_dspark_kcode_base, g_dspark_prefill_off
global g_hidden, g_normed, g_q_buf, g_k_buf, g_v_buf, g_attn_out
global g_p_attn, g_p_ffn, g_act_buf, g_lm_logits, g_dspark_aux, g_c1_aux_slots, g_patch_aux, g_replay_errors
global g_dspark_synth_al_str, g_dspark_synth_seed_str
extern forward_dspark_draft_7
extern dspark_validate_synth_args
extern st_load_dspark_shard
%endif
extern st_load_model_dir
extern st_expert_layout
%include "moe_layout.inc"
extern st_get_layer
extern st_print_stats
extern g_embed_tokens_vram
extern g_final_norm
extern g_lm_head
extern g_st_dry_run

%define SYS_clock_gettime       228
%define CLOCK_MONOTONIC         1
%define SYS_exit_group          231

%ifdef MM_CHECK_ATTENTION
; Standalone test executable only. No weights, collectives or logits.
%define MM_N_LAYER 1
%define MM_MAX_SEQ 4224
global g_prefill, g_patch_score, g_kcode_va, g_ib_va, g_ib_dw
extern check_attention
%endif
%define N_GPUS                  MM_TP_SIZE
%define KSLOT_SIZE              0x1000          ; 4096 B per kernel slot
%ifdef MM_SPX_TP4
%ifdef MM_BF16_ACT
%define MM_TILED_HEAD
%if (MM_VOCAB_PER_GPU % 16) || (MM_HIDDEN % 128)
    %error "Invalid BF16 LM head tile dimensions"
%endif
%endif
%define KID_INDEX_SCORE         17
%define KID_INDEX_TOPK          18
%ifdef MM_GROUPED_MOE
%define KID_GROUP               19
%define KID_FOLD                20
%ifdef MM_DSPARK
%define KID_AUX_CAPTURE         21
%define N_KERNELS               22
%else
%define N_KERNELS               21
%endif
%else
%ifdef MM_DSPARK
%define KID_AUX_CAPTURE         19
%define N_KERNELS               20
%else
%define N_KERNELS               19
%endif
%endif
%else
%define N_KERNELS               17
%endif
%define KCODE_TOTAL             (N_KERNELS * KSLOT_SIZE)
%ifdef MM_SPX_TP4
%ifdef MM_CHUNK_PREFILL
extern chunk_stream
%define MM_STREAMS              3
%define MM_SCRATCH_ROWS         MM_CHUNK_ROWS
%else
%define MM_STREAMS              2
%define MM_SCRATCH_ROWS         MM_ROWS
%endif
%else
%define MM_STREAMS              1
%define MM_SCRATCH_ROWS         1
%endif
%define KCODE_ALLOC             (MM_STREAMS * KCODE_TOTAL + 4096)

; Kernel slot IDs
%define KID_EMBED               0
%define KID_RMSNORM             1
%define KID_GEMV_MXFP8          2
%define KID_GEMV_MXFP4          3
%define KID_GEMV_BF16           4
%define KID_GEMV_F32            5
%define KID_QK_ROPE_KV          6
%define KID_GQA_DECODE          7
%define KID_SWIGLUOAI           8
%define KID_ROUTER_TOPK4        9
%define KID_ALLREDUCE_RES       10
%define KID_ARGMAX              11
%define KID_MLP_GU_MXFP8        12
%define KID_MOE_GU_MXFP4        13
%define KID_MOE_DN_MXFP4        14
%define KID_LAMPORT_AR_RES      15
%define KID_GQA_MERGE           16

; FP32 residual, score and reduction buffers. Other activations use ACT_BYTES.
%define SZ_HIDDEN               (MM_HIDDEN * 4)             ; 24576 B
%define SZ_Q                    (MM_Q_DIM_PER_GPU * ACT_BYTES)
%define SZ_KV                   (MM_KV_DIM_PER_GPU * ACT_BYTES)
%define SZ_INTER                (MM_MOE_INTER * ACT_BYTES)
%define SZ_ROUTER_LOGITS        (MM_N_EXPERT * 4)           ; 512 B
%define SZ_LM_LOGITS            (MM_VOCAB_PER_GPU * 4)
%define SZ_KV_CACHE_LAYER       (MM_MAX_SEQ * MM_KV_PER_GPU * MM_HEAD_DIM * ACT_BYTES)
%define SZ_MOE_ACT              (MM_N_EXPERT_USED * MM_MOE_INTER * ACT_BYTES)
; The slot stride must stay fixed across scalar and batched steps. Both
; streams finish with slot 2 populated and clear it on the next call.
%define SZ_LAMPORT_SLOT         (N_GPUS * SZ_HIDDEN * MM_SCRATCH_ROWS)
%define SZ_LAMPORT_INBOX        (3 * SZ_LAMPORT_SLOT)
%define SZ_KARG_RING            (512 * 1024)                ; 512 KiB per GPU
%define SZ_IB_BUF               (128 * 1024)                ; 128 KiB per GPU (2048 pkts)
%define N_POS_PATCHES           (N_GPUS * MM_N_LAYER)
%define AQL_DWORDS              16
%define HEAD_DWORDS             (3 * AQL_DWORDS) ; final norm, LM head, argmax
%if MM_N_LAYER > 1 && (MM_N_LAYER * 2) % 3 != 0
    %error "Lamport slot rotation must wrap between tokens"
%endif

%define MAX_PROMPT              (MM_MAX_SEQ - MAX_GEN)
%define MAX_GEN                 256

; The same pipelined kernels serve both streams. Their argument records
; contain the row capacity. The grid selects the active rows for each call.
%ifdef MM_CHUNK_GQA
%define GQA_BIN "k_gqa_heads.bin"
%define MERGE_BIN "k_gqa_merge_chunk.bin"
%define GQA_PREFILL_BIN GQA_BIN
%define MERGE_PREFILL_BIN MERGE_BIN
%else
%define GQA_BIN "k_gqa_decode.bin"
%define MERGE_BIN "k_gqa_merge.bin"
%define GQA_PREFILL_BIN "k_gqa_decode_prefill.bin"
%define MERGE_PREFILL_BIN "k_gqa_merge_prefill.bin"
%endif

section .rodata
%ifdef MM_SPX_TP4
; The prefill descriptors have the same slot IDs as the decode kernels.
; Their packets share decode kernargs and omit the three head dispatches.
align 64
; FP32 inverse frequencies for theta=1e7, rotary dimension 64.
rope_freq:
    dd 0x3f800000, 0x3f1ab32b, 0x3ebaf81a, 0x3e61f836
    dd 0x3e088d77, 0x3da50957, 0x3d47763f, 0x3cf11176
    dd 0x3c91ad39, 0x3c301052, 0x3bd4ca14, 0x3b80967d
    dd 0x3b1b690d, 0x3abbd3ec, 0x3a6301e2, 0x3a092e02
    dd 0x39a5cb5f, 0x394860c1, 0x38f22ce3, 0x3892587f
    dd 0x3830df51, 0x37d5c442, 0x37812dac, 0x371c1fc4
    dd 0x36bcb0c1, 0x36640cc6, 0x3609cf4b, 0x35a68e4c
    dd 0x35494c56, 0x34f3499c, 0x3493048e, 0x3431af44
align 64
prefill_code:
%macro PREFILL_BIN 2
    times ((%1)*KSLOT_SIZE - ($-prefill_code)) db 0
    incbin %2
%endmacro
    PREFILL_BIN KID_EMBED,           "k_embed_bf16_prefill.bin"
    PREFILL_BIN KID_RMSNORM,         "k_rmsnorm_gemma_prefill.bin"
%ifdef MM_CHUNK_PREFILL
    PREFILL_BIN KID_GEMV_MXFP8,      "k_gemm_mxfp8_linear_prefill.bin"
%else
    PREFILL_BIN KID_GEMV_MXFP8,      "k_gemv_mxfp8_prefill.bin"
%endif
%ifdef MM_DSPARK
    PREFILL_BIN KID_GEMV_BF16,       "k_gemv_bf16_prefill.bin"
%endif
    PREFILL_BIN KID_GEMV_F32,        "k_gemv_f32_prefill.bin"
    PREFILL_BIN KID_QK_ROPE_KV,      "k_qk_norm_rope_kv_prefill.bin"
    PREFILL_BIN KID_GQA_DECODE,      GQA_PREFILL_BIN
    PREFILL_BIN KID_ROUTER_TOPK4,    "k_router_topk4_prefill.bin"
%ifdef MM_DSPARK
    PREFILL_BIN KID_ARGMAX,          "k_argmax_f32.bin"
%endif
%ifdef MM_CHUNK_PREFILL
    PREFILL_BIN KID_MLP_GU_MXFP8,    "k_gemm_mxfp8_gate_prefill.bin"
%else
    PREFILL_BIN KID_MLP_GU_MXFP8,    "k_mlp_gu_swigluoai_mxfp8_prefill.bin"
%endif
%ifdef MM_GROUPED_MOE
    PREFILL_BIN KID_MOE_GU_MXFP4,    "k_moe_w4a16.bin"
    PREFILL_BIN KID_MOE_DN_MXFP4,    "k_moe_w4a16_dn.bin"
%else
    PREFILL_BIN KID_MOE_GU_MXFP4,    "k_moe_gu_swigluoai_mxfp4_prefill.bin"
    PREFILL_BIN KID_MOE_DN_MXFP4,    "k_moe_dn_accum_mxfp4_prefill.bin"
%endif
    PREFILL_BIN KID_LAMPORT_AR_RES,  "k_lamport_ar_8gpu_res_prefill.bin"
    PREFILL_BIN KID_GQA_MERGE,       MERGE_PREFILL_BIN
    PREFILL_BIN KID_INDEX_SCORE,     "k_index_score_prefill.bin"
    PREFILL_BIN KID_INDEX_TOPK,      "k_index_topk_prefill.bin"
%ifdef MM_GROUPED_MOE
    PREFILL_BIN KID_GROUP,           "k_moe_group8.bin"
    PREFILL_BIN KID_FOLD,            "k_moe_fold.bin"
%endif
%ifdef MM_DSPARK
    PREFILL_BIN KID_AUX_CAPTURE,     "k_aux_capture_bf16_prefill.bin"
%endif
    times (KCODE_TOTAL - ($-prefill_code)) db 0
%ifdef MM_CHUNK_PREFILL
tile_code:
%macro TILE_BIN 2
    times ((%1)*KSLOT_SIZE - ($-tile_code)) db 0
    incbin %2
%endmacro
    TILE_BIN KID_EMBED,           "k_embed_bf16_batch.bin"
    TILE_BIN KID_RMSNORM,         "k_rmsnorm_gemma_batch.bin"
    TILE_BIN KID_GEMV_MXFP8,      "k_gemm_mxfp8_linear_batch.bin"
    TILE_BIN KID_GEMV_F32,        "k_gemv_f32_batch.bin"
    TILE_BIN KID_QK_ROPE_KV,      "k_qk_norm_rope_kv_batch.bin"
    TILE_BIN KID_GQA_DECODE,      GQA_PREFILL_BIN
    TILE_BIN KID_ROUTER_TOPK4,    "k_router_topk4_batch.bin"
    TILE_BIN KID_MLP_GU_MXFP8,    "k_gemm_mxfp8_gate_batch.bin"
    TILE_BIN KID_MOE_GU_MXFP4,    "large/k_moe_w4a16.bin"
    TILE_BIN KID_MOE_DN_MXFP4,    "large/k_moe_w4a16_dn.bin"
    TILE_BIN KID_LAMPORT_AR_RES,  "k_lamport_ar_8gpu_res_batch.bin"
    TILE_BIN KID_GQA_MERGE,       MERGE_PREFILL_BIN
    TILE_BIN KID_INDEX_SCORE,     "k_index_score_wmma.bin"
    TILE_BIN KID_INDEX_TOPK,      "k_index_topk_chunk.bin"
    TILE_BIN KID_GROUP,           "large/k_moe_group_chunk.bin"
    TILE_BIN KID_FOLD,            "large/k_moe_fold.bin"
%ifdef MM_DSPARK
    TILE_BIN KID_AUX_CAPTURE,     "k_aux_capture_bf16_batch.bin"
%endif
    times (KCODE_TOTAL - ($-tile_code)) db 0
%endif
%endif
align 64
kbin_embed:         incbin "k_embed_bf16.bin"
kbin_embed_end:
align 64
kbin_rmsnorm:       incbin "k_rmsnorm_gemma.bin"
kbin_rmsnorm_end:
align 64
%ifdef MM_CHUNK_PREFILL
kbin_mxfp8:         incbin "k_gemm_mxfp8_linear.bin"
%else
kbin_mxfp8:         incbin "k_gemv_mxfp8.bin"
%endif
kbin_mxfp8_end:
align 64
kbin_mxfp4:         incbin "k_gemv_mxfp4.bin"
kbin_mxfp4_end:
align 64
kbin_bf16:          incbin "k_gemv_bf16.bin"
kbin_bf16_end:
align 64
kbin_f32:           incbin "k_gemv_f32.bin"
kbin_f32_end:
align 64
kbin_qkrope:        incbin "k_qk_norm_rope_kv.bin"
kbin_qkrope_end:
align 64
kbin_gqa:           incbin GQA_BIN
kbin_gqa_end:
align 64
kbin_swiglu:        incbin "k_swigluoai.bin"
kbin_swiglu_end:
align 64
kbin_router:        incbin "k_router_topk4.bin"
kbin_router_end:
align 64
kbin_ar:            incbin "k_allreduce_8gpu_res.bin"
kbin_ar_end:
align 64
kbin_argmax:        incbin "k_argmax_f32.bin"
kbin_argmax_end:
align 64
%ifdef MM_CHUNK_PREFILL
kbin_mlp_gu:        incbin "k_gemm_mxfp8_gate.bin"
%else
kbin_mlp_gu:        incbin "k_mlp_gu_swigluoai_mxfp8.bin"
%endif
kbin_mlp_gu_end:
align 64
%ifdef MM_GROUPED_MOE
kbin_group:         incbin "k_moe_group1.bin"
kbin_group_end:
align 64
kbin_fold:          incbin "k_moe_fold.bin"
kbin_fold_end:
align 64
kbin_moe_gu:        incbin "k_moe_w4a16.bin"
kbin_moe_gu_end:
align 64
kbin_moe_dn:        incbin "k_moe_w4a16_dn.bin"
kbin_moe_dn_end:
align 64
%else
kbin_moe_gu:        incbin "k_moe_gu_swigluoai_mxfp4.bin"
kbin_moe_gu_end:
align 64
kbin_moe_dn:        incbin "k_moe_dn_accum_mxfp4.bin"
kbin_moe_dn_end:
align 64
%endif
kbin_lamport_ar:    incbin "k_lamport_ar_8gpu_res.bin"
kbin_lamport_ar_end:
align 64
%ifdef MM_SPX_TP4
kbin_score: incbin "k_index_score.bin"
kbin_score_end:
align 64
kbin_topk: incbin "k_index_topk.bin"
kbin_topk_end:
align 64
%endif
kbin_merge:         incbin MERGE_BIN
kbin_merge_end:
%ifdef MM_DSPARK
align 64
kbin_aux_cap:       incbin "k_aux_capture_bf16.bin"
kbin_aux_cap_end:
align 64
dspark_draft_code:
%macro DS_BIN 2
    times ((%1)*KSLOT_SIZE - ($-dspark_draft_code)) db 0
    incbin %2
%endmacro
    DS_BIN 0, "k_dspark_fc_bf16.bin"
    DS_BIN 1, "k_dspark_rope_ring.bin"
    DS_BIN 2, "k_dspark_attn_4096.bin"
    DS_BIN 3, "k_dspark_markov_conf_batched.bin"
    DS_BIN 4, "k_gemm_mxfp8_dspark_linear.bin"
    DS_BIN 5, "k_gemm_mxfp8_dspark_gate.bin"
    DS_BIN 6, "k_rmsnorm_gemma_tile64.bin"
    DS_BIN 7, "k_dspark_attn_merge.bin"
    DS_BIN 8, "k_gemm_mxfp8_dspark_batch.bin"
%define DSPARK_N_SLOTS 9
    times (DSPARK_N_SLOTS*KSLOT_SIZE - ($-dspark_draft_code)) db 0
%define DSPARK_CODE_ALLOC (DSPARK_N_SLOTS*KSLOT_SIZE + 4096)
g_dspark_prefill_off: dq KCODE_TOTAL
%endif
%ifdef MM_SPX_TP4
%ifdef MM_BF16_ACT
align 64
g_prefix_copy_bin:
    incbin "k_prefix_copy.bin"
g_prefix_copy_end:
align 8
g_prefix_copy_len:
    dq g_prefix_copy_end - g_prefix_copy_bin
%endif
%endif

align 8
kbin_ptrs:
    dq kbin_embed, kbin_rmsnorm, kbin_mxfp8, kbin_mxfp4
    dq kbin_bf16, kbin_f32, kbin_qkrope, kbin_gqa
    dq kbin_swiglu, kbin_router, kbin_ar, kbin_argmax
    dq kbin_mlp_gu, kbin_moe_gu, kbin_moe_dn, kbin_lamport_ar
    dq kbin_merge
%ifdef MM_SPX_TP4
    dq kbin_score, kbin_topk
%ifdef MM_GROUPED_MOE
    dq kbin_group, kbin_fold
%endif
%ifdef MM_DSPARK
    dq kbin_aux_cap
%endif
%endif
kbin_lens:
    dq kbin_embed_end - kbin_embed
    dq kbin_rmsnorm_end - kbin_rmsnorm
    dq kbin_mxfp8_end - kbin_mxfp8
    dq kbin_mxfp4_end - kbin_mxfp4
    dq kbin_bf16_end - kbin_bf16
    dq kbin_f32_end - kbin_f32
    dq kbin_qkrope_end - kbin_qkrope
    dq kbin_gqa_end - kbin_gqa
    dq kbin_swiglu_end - kbin_swiglu
    dq kbin_router_end - kbin_router
    dq kbin_ar_end - kbin_ar
    dq kbin_argmax_end - kbin_argmax
    dq kbin_mlp_gu_end - kbin_mlp_gu
    dq kbin_moe_gu_end - kbin_moe_gu
    dq kbin_moe_dn_end - kbin_moe_dn
    dq kbin_lamport_ar_end - kbin_lamport_ar
    dq kbin_merge_end - kbin_merge
%ifdef MM_SPX_TP4
    dq kbin_score_end - kbin_score, kbin_topk_end - kbin_topk
%ifdef MM_GROUPED_MOE
    dq kbin_group_end - kbin_group, kbin_fold_end - kbin_fold
%endif
%ifdef MM_DSPARK
    dq kbin_aux_cap_end - kbin_aux_cap
%endif
%endif

s_arg_model:        db '--model-dir',0
s_arg_prompt:       db '--prompt-ids',0
s_arg_maxtok:       db '--max-tokens',0
s_arg_repeat:       db '--repeat',0
s_arg_serve:        db '--serve',0
s_arg_cache_slots:  db '--cache-slots',0
s_arg_time:         db '--timings',0
s_times:            db '[minimax-m31] phase_ns attention shared_router routed debug_residual head',0
s_arg_dump:         db '--dump-hidden',0
s_arg_dry:          db '--dry-run',0
%ifdef MM_DSPARK
s_arg_synth_al:     db '--synthetic-acceptance',0
s_arg_synth_seed:   db '--synthetic-seed',0
s_synth_banner1:    db '[minimax-m31] SYNTHETIC ACCEPTANCE enabled (K=7, target_al=',0
s_synth_banner2:    db ')',10,0
%endif
s_def_model:        db '/mnt/model/MiniMax-M3.1-Flash-Quark-MXFP4',0

%ifdef MM_TP_EXPERTS
%ifdef MM_FP8_INDEX_K
s_banner:           db '[minimax-m31] gfx1250 SPX TP4, tensor-parallel experts, fp8 index-K',10,0
%else
s_banner:           db '[minimax-m31] gfx1250 SPX TP4, tensor-parallel experts',10,0
%endif
%elifdef MM_SPX_TP4
%ifdef MM_FP8_INDEX_K
s_banner:           db '[minimax-m31] gfx1250 SPX TP4/EP4, fp8 index-K',10,0
%else
s_banner:           db '[minimax-m31] gfx1250 SPX TP4/EP4',10,0
%endif
%else
s_banner:           db '[minimax-m31] gfx1250 DPX TP8/EP8',10,0
%endif
s_err_kfd:          db '[minimax-m31] FATAL: kfd_mgpu_init failed',10,0
s_err_layout:       db '[minimax-m31] FATAL: incompatible expert weight layout',10,0
s_err_st:           db '[minimax-m31] FATAL: safetensors load failed',10,0
s_err_code:         db '[minimax-m31] FATAL: kernel image readback mismatch',10,0
s_err_alloc:        db '[minimax-m31] FATAL: VRAM/GTT alloc failed',10,0
s_err_replay:       db '[minimax-m31] FATAL: invalid replay stream or residual dump failed',10,0
s_err_sync:         db '[minimax-m31] FATAL: GPU sync timeout at position ',0
s_err_index:        db '[minimax-m31] FATAL: invalid sparse block, rank=',0
s_layer:            db ' layer=',0
s_err_peer:         db '[minimax-m31] FATAL: peer timeout, rank=',0
s_call:             db ' reduction=',0
s_position:         db ' position=',0
s_tok_pre:          db '[minimax-m31] generated_ids:',0
s_sp:               db ' ',0
s_nl:               db 10,0
s_perf1:            db '[minimax-m31] decode_steps=',0
s_perf2:            db ' elapsed_ms=',0
s_perf3:            db ' us_per_tok=',0
s_dry_ok:           db '[minimax-m31] dry-run complete',10,0

section .bss
alignb 8
g_port:             resq 1
g_cache_slots:      resd 1
g_c1_cancel_fd:     resd 1
g_kv_k_pool:        resq N_GPUS
g_kv_v_pool:        resq N_GPUS
g_kv_ik_pool:       resq N_GPUS
g_kv_layer_stride_b: resq 1
g_decode_steps:     resq 1
g_repeat:           resq 1
%ifdef MM_DSPARK
g_dspark_synth_al_str:   resq 1
g_dspark_synth_seed_str: resq 1
%endif
g_timing:           resq 1
g_time_start:       resq 1
g_time_now:         resq 2
g_durations:        resq 5
g_dump_hidden:      resq 1
g_model_dir:        resq 1
g_max_tokens:       resd 1
g_n_prompt:         resd 1
g_prompt_ids:       resd MAX_PROMPT
g_gen_ids:          resd MAX_GEN

g_kcode_va:         resq N_GPUS
%ifdef MM_SPX_TP4
alignb 64
g_code_image:       resb KCODE_ALLOC
%endif
g_position:         resq 1
%ifdef MM_SPX_TP4
%define N_REDUCTIONS (2*MM_N_LAYER)
%define N_PEER_FLAGS (N_GPUS*N_REDUCTIONS)
%define N_FLAGS (N_PEER_FLAGS+N_POS_PATCHES)
%if N_FLAGS*4 > 4096
    %error "replay status exceeds allocation"
%endif
g_replay_errors:      resq 1
%endif
g_karg_base:        resq N_GPUS
g_karg_cur:         resq N_GPUS

; Per-GPU activation buffers (VRAM)
g_hidden:           resq N_GPUS
g_normed:           resq N_GPUS
g_q_buf:            resq N_GPUS
g_k_buf:            resq N_GPUS
g_v_buf:            resq N_GPUS
g_attn_out:         resq N_GPUS
%ifdef MM_SPX_TP4
g_iq:               resq N_GPUS
g_ik:               resq N_GPUS
g_blocks:           resq N_GPUS
g_scores:           resq N_GPUS
%ifdef MM_CHUNK_GQA
g_row_meta:         resq N_GPUS
%endif
g_last_block:       resd 1
alignb 8
g_partials:         resq N_GPUS
g_patch_grid:       resq N_POS_PATCHES
g_patch_score:      resq N_POS_PATCHES
g_prefill:          resq 1
%ifdef MM_DSPARK
g_verify_head:      resq 1
g_dspark_kcode_base: resq N_GPUS
g_dspark_aux:       resq N_GPUS
g_c1_aux_slots:     resq (N_GPUS * 8)
g_patch_aux:        resq (N_GPUS * 5)
%endif
g_dump_rows:        resb MM_ROWS * MM_N_LAYER * SZ_HIDDEN
%endif
g_ib_va:            resq N_GPUS
%ifdef MM_CHUNK_PREFILL
g_chunk_ib:         resq N_GPUS
g_chunk_code:       resq N_GPUS
g_chunk_score:      resq N_POS_PATCHES
g_chunk_dw:         resd 2
%endif
g_ib_dw:            resd 1
g_last_splits:      resd 1
g_patch_tok:        resq N_GPUS
g_patch_rope:       resq N_POS_PATCHES
g_patch_gqa:        resq N_POS_PATCHES
g_moe_act:          resq N_GPUS
%ifdef MM_GROUPED_MOE
g_moe_plan:         resq N_GPUS
g_moe_down:         resq N_GPUS
%endif
g_lamport_inbox:    resq N_GPUS
g_act_buf:          resq N_GPUS
g_router_logits:    resq N_GPUS
g_lm_logits:        resq N_GPUS

g_p_attn:           resq N_GPUS
g_p_ffn:            resq N_GPUS
g_local_ids:        resq N_GPUS
g_local_w:          resq N_GPUS
; Coherent host memory for the final readback.
g_argmax_val:       resq N_GPUS
g_argmax_idx:       resq N_GPUS

g_ts0:              resq 2
g_ts1:              resq 2
g_numbuf:           resb 32

section .text
global _start

; --- Tiny string/IO helpers ---
str_eq:
.lp:
    mov al,[rdi]
    cmp al,[rsi]
    jne .ne
    test al,al
    jz .eq
    inc rdi
    inc rsi
    jmp .lp
.eq:
    mov eax,1
    ret
.ne:
    xor eax,eax
    ret

write_cstr:
    push rdi
    xor edx,edx
.ln:
    cmp byte [rdi+rdx],0
    je .go
    inc rdx
    jmp .ln
.go:
    pop rsi
    mov eax,SYS_write
    mov edi,1
    syscall
    ret

write_u64:
    lea rsi,[g_numbuf + 31]
    mov byte [rsi],0
    mov rax,rdi
    mov rcx,10
.lp:
    xor edx,edx
    div rcx
    add dl,'0'
    dec rsi
    mov [rsi],dl
    test rax,rax
    jnz .lp
    mov rdi,rsi
    jmp write_cstr

parse_u32:
    xor eax,eax
.lp:
    movzx ecx,byte [rdi]
    sub ecx,'0'
    cmp ecx,9
    ja .done
    imul eax,eax,10
    add eax,ecx
    cmp eax,MM_VOCAB
    jae parse_prompt_csv.bad
    inc rdi
    jmp .lp
.done:
    ret

; Parse comma-separated prompt IDs from rdi
parse_prompt_csv:
    xor r9d,r9d
    lea r8,[g_prompt_ids]
.lp:
    mov al,[rdi]
    test al,al
    jz .done
    cmp al,','
    jne .num
    test r9d,r9d
    jz .bad
    inc rdi
    mov al,[rdi]
    jmp .num
.num:
    cmp r9d,MAX_PROMPT
    jge .bad
    cmp al,'0'
    jb .bad
    cmp al,'9'
    ja .bad
    call parse_u32
    mov [r8 + r9*4],eax
    inc r9d
    jmp .lp
.done:
    test r9d,r9d
    jnz .store
.bad:
    mov edi,64
    mov eax,SYS_exit_group
    syscall
.store:
    mov [g_n_prompt],r9d
    ret

; Reset per-GPU kernarg cursors
karg_reset_all:
    xor ecx,ecx
.lp:
    lea rax,[g_karg_base]
    mov rdx,[rax + rcx*8]
    lea rax,[g_karg_cur]
    mov [rax + rcx*8],rdx
    inc ecx
    cmp ecx,N_GPUS
    jl .lp
    ret

; karg_alloc(edi=gpu, esi=bytes) -> rax = 64B-aligned VA
karg_alloc:
    lea rcx,[g_karg_cur]
    mov rax,[rcx + rdi*8]
    add esi,63
    and esi,~63
    mov rdx,rax
    add rdx,rsi
    lea r8,[g_karg_base]
    mov r8,[r8 + rdi*8]
    add r8,SZ_KARG_RING
    cmp rdx,r8
    ja replay_error
    mov [rcx + rdi*8],rdx
    ret

; kdesc_va(ebx=rank, edi=kid) -> rax = g_kcode_va[rank] + kid * KSLOT_SIZE
kdesc_va:
    mov eax,edi
    shl eax,12
    lea rsi,[g_kcode_va]
    add rax,[rsi + rbx*8]
    ret

; Optional diagnostic replay splits the stream at phase boundaries.
%macro TIME_MARK 1
    cmp byte [g_timing],0
    je %%skip
    cmp dword [g_decode_steps],0
    je %%skip
    mov edi,CLOCK_MONOTONIC
    lea rsi,[g_time_now]
    mov eax,SYS_clock_gettime
    syscall
    imul rax,[g_time_now],1000000000
    add rax,[g_time_now+8]
%if %1 >= 0
    mov rdx,rax
    sub rdx,[g_time_start]
    add [g_durations + 8*%1],rdx
%endif
    mov [g_time_start],rax
%%skip:
%endmacro

; emit_lamport_ar_safe(edi=gpu, rsi=in_local_va, edx=call_idx)
; Enqueues k_lamport_ar_8gpu_res: g_hidden[gpu] += sum_r in_local_r
; ============================================================================
emit_lamport_ar_safe:
    push rbx
    push rbp
    push r12
    push r13
    mov ebx,edi                 ; gpu
    mov r12,rsi                 ; in_local_va
    mov r13d,edx                ; call_idx

    mov edi,ebx
    mov esi,128
    call karg_alloc
    mov rbp,rax                 ; rbp = kernarg

    lea rcx,[g_hidden]
    mov r8,[rcx + rbx*8]
    mov [rbp + 0x00],r8         ; out_f32 = hidden
    mov [rbp + 0x08],r8         ; res_f32 = hidden
    mov [rbp + 0x10],r12        ; in_local_f32

    lea rcx,[g_lamport_inbox]
    xor r9d,r9d
.cp_ibx:
    mov r8,[rcx + r9*8]
    mov [rbp + 0x18 + r9*8],r8
    inc r9d
    cmp r9d,N_GPUS
    jl .cp_ibx

    mov dword [rbp + 0x58],MM_HIDDEN
    mov [rbp + 0x5C],ebx        ; my_rank

    mov eax,r13d
    xor edx,edx
    mov ecx,3
    div ecx                     ; edx = cur_slot (0..2)
    imul eax,edx,SZ_LAMPORT_SLOT
    mov [rbp + 0x60],eax        ; cur_slot_bytes
    lea eax,[edx + 2]
    cmp eax,3
    jl .clr_ok
    sub eax,3
.clr_ok:
    imul eax,eax,SZ_LAMPORT_SLOT
    mov [rbp + 0x64],eax        ; clr_slot_bytes
%ifdef MM_SPX_TP4
    imul eax,ebx,N_REDUCTIONS
    add eax,r13d
    mov rcx,[g_replay_errors]
    lea rcx,[rcx + rax*4]
    mov [rbp + 104],rcx
%endif

    mov edi,KID_LAMPORT_AR_RES
    call kdesc_va
    mov rsi,rax
    mov rdx,rbp
    mov edi,ebx
    mov ecx,((MM_HIDDEN / 256) * 64)
    mov r8d,64
    xor r9d,r9d
    call kfd_mgpu_enqueue_norel

    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; record_step_ib()
; Records the entire 60-layer + embed + lm_head + argmax AQL stream once per GPU.
; ============================================================================
record_step_ib:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    call karg_reset_all

    xor ebx,ebx                 ; ebx = gpu
.gpu_lp:
    mov edi,ebx
    lea rcx,[g_ib_va]
    mov rsi,[rcx + rbx*8]
    mov edx,SZ_IB_BUF
    call kfd_mgpu_ib_begin

    ; 1. Embedding lookup (first packet -> auto-upgraded to SYS by kfd_mgpu_enqueue!)
    mov edi,ebx
    mov esi,24 + 4*MM_SCRATCH_ROWS
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_hidden]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    lea rcx,[g_embed_tokens_vram]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x08],r8
    mov dword [rdx + 0x10],0    ; patched per step!
    mov dword [rdx + 0x14],MM_HIDDEN
    lea r8,[rdx + 0x10]
    lea rcx,[g_patch_tok]
    mov [rcx + rbx*8],r8
    mov edi,KID_EMBED
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    mov ecx,(MM_HIDDEN / 4)
    mov r8d,64
    xor r9d,r9d
    call kfd_mgpu_enqueue_norel

    ; 2. 60 Transformer Layers
    xor r12d,r12d               ; r12d = layer (0..59)
    xor r15d,r15d               ; r15d = ar_call_idx (0..119)
.layer_lp:
    cmp r12d,MM_N_LAYER
    jge .layers_done

    mov edi,ebx
    mov esi,r12d
    call st_get_layer
    mov r13,rax                 ; MiniMaxLayer*

    ; --- 2a. Input GemmaRMSNorm ---
    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_normed]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    lea rcx,[g_hidden]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x08],r8
    mov r8,[r13 + MiniMaxLayer.input_layernorm]
    mov [rdx + 0x10],r8
    mov dword [rdx + 0x18],MM_HIDDEN
    mov dword [rdx + 0x1C],MM_RMS_EPS_F32
    mov edi,KID_RMSNORM
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    mov ecx,256
    mov r8d,256
    mov r9d,32
    call kfd_mgpu_enqueue_norel

    ; Split-K handles up to 16 rows in one workgroup per 16 columns.
    %macro LINEAR_GRID 1
%ifdef MM_CHUNK_PREFILL
        mov ecx,((%1)/16 * 256)
        mov r8d,256
        mov r9d,8192
%else
        mov ecx,((%1)*32)
        mov r8d,32
        xor r9d,r9d
%endif
    %endmacro
%ifdef MM_SPX_TP4
    ; One dispatch for Q/K/V and index Q/K. Descriptors share the normalized input.
    ; First record is a standard GEMV, subsequent records are 32B each.
    %macro PROJECTION 4
        lea rcx,[%2]
        mov r8,[rcx + rbx*8]
        mov [rdx + %1],r8
        mov r8,[r13 + MiniMaxLayer.%3 %+ _w]
        mov [rdx + %1 + 8],r8
        mov r8,[r13 + MiniMaxLayer.%3 %+ _s]
        mov [rdx + %1 + 16],r8
        %if %1 == 0
            lea rcx,[g_normed]
            mov r8,[rcx + rbx*8]
            mov [rdx + 24],r8
            mov dword [rdx + 32],%4
            mov dword [rdx + 36],MM_HIDDEN
            mov qword [rdx + 40],0
        %else
            mov dword [rdx + %1 + 24],%4
        %endif
    %endmacro
    mov edi,ebx
    mov esi,192
    call karg_alloc
    mov rdx,rax
    PROJECTION  0, g_q_buf, q_proj, MM_Q_DIM_PER_GPU
    PROJECTION 48, g_k_buf, k_proj, MM_KV_DIM_PER_GPU
    PROJECTION 80, g_v_buf, v_proj, MM_KV_DIM_PER_GPU
    PROJECTION 112, g_iq, iq, MM_HEAD_DIM
    PROJECTION 144, g_ik, ik, MM_HEAD_DIM
    mov edi,KID_GEMV_MXFP8
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    LINEAR_GRID MM_Q_DIM_PER_GPU + 2*MM_KV_DIM_PER_GPU + 2*MM_HEAD_DIM
    call kfd_mgpu_enqueue

%else
    ; --- 2b. Q, K, V MXFP8 GEMVs (K & V run concurrently via NOBAR_NOREL!) ---
    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_q_buf]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    mov r8,[r13 + MiniMaxLayer.q_proj_w]
    mov [rdx + 0x08],r8
    mov r8,[r13 + MiniMaxLayer.q_proj_s]
    mov [rdx + 0x10],r8
    lea rcx,[g_normed]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x18],r8
    mov dword [rdx + 0x20],MM_Q_DIM_PER_GPU
    mov dword [rdx + 0x24],MM_HIDDEN
    mov dword [rdx + 0x28],0
    mov edi,KID_GEMV_MXFP8
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    mov ecx,(MM_Q_DIM_PER_GPU * 32)
    mov r8d,32
    xor r9d,r9d
    call kfd_mgpu_enqueue

    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_k_buf]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    mov r8,[r13 + MiniMaxLayer.k_proj_w]
    mov [rdx + 0x08],r8
    mov r8,[r13 + MiniMaxLayer.k_proj_s]
    mov [rdx + 0x10],r8
    lea rcx,[g_normed]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x18],r8
    mov dword [rdx + 0x20],MM_KV_DIM_PER_GPU
    mov dword [rdx + 0x24],MM_HIDDEN
    mov dword [rdx + 0x28],0
    mov edi,KID_GEMV_MXFP8
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    mov ecx,(MM_KV_DIM_PER_GPU * 32)
    mov r8d,32
    xor r9d,r9d
    call kfd_mgpu_enqueue

    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_v_buf]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    mov r8,[r13 + MiniMaxLayer.v_proj_w]
    mov [rdx + 0x08],r8
    mov r8,[r13 + MiniMaxLayer.v_proj_s]
    mov [rdx + 0x10],r8
    lea rcx,[g_normed]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x18],r8
    mov dword [rdx + 0x20],MM_KV_DIM_PER_GPU
    mov dword [rdx + 0x24],MM_HIDDEN
    mov dword [rdx + 0x28],0
    mov edi,KID_GEMV_MXFP8
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    mov ecx,(MM_KV_DIM_PER_GPU * 32)
    mov r8d,32
    xor r9d,r9d
    call kfd_mgpu_enqueue

%endif
    ; --- 2c. Combined QK + Index GemmaRMSNorm + partial RoPE + KV/Index store ---
    ; On SPX, waves 18..19 process index Q and index K in the same dispatch.
    %macro RANK_ARG 2
        lea rcx,[%1]
        mov r8,[rcx + rbx*8]
        mov [rdx + %2],r8
    %endmacro
    %macro LAYER_ARG 2
        mov r8,[r13 + MiniMaxLayer.%1]
        mov [rdx + %2],r8
    %endmacro
    mov edi,ebx
    mov esi,256
    call karg_alloc
    mov rdx,rax
    RANK_ARG g_q_buf, 0
    RANK_ARG g_k_buf, 8
    RANK_ARG g_v_buf, 16
    LAYER_ARG kv_cache_k, 24
    LAYER_ARG kv_cache_v, 32
    LAYER_ARG q_norm, 40
    LAYER_ARG k_norm, 48
    mov dword [rdx + 60],MM_Q_PER_GPU
    mov dword [rdx + 64],MM_KV_PER_GPU
    lea rcx,[g_patch_rope]
    lea r8,[rdx + 56]
    imul eax,ebx,MM_N_LAYER
    add eax,r12d
    mov [rcx + rax*8],r8
%ifdef MM_SPX_TP4
    mov dword [rdx + 68],1
    lea rsi,[rope_freq]
    lea rdi,[rdx + 80]
    mov ecx,16
    rep movsq
    RANK_ARG g_iq, 208
    RANK_ARG g_ik, 216
    LAYER_ARG index_cache, 224
    LAYER_ARG iq_norm, 232
    LAYER_ARG ik_norm, 240
    %assign rope_waves MM_Q_PER_GPU + 2*MM_KV_PER_GPU + 2
%else
    %assign rope_waves MM_Q_PER_GPU + 2*MM_KV_PER_GPU
%endif
    mov edi,KID_QK_ROPE_KV
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    mov ecx,(rope_waves * 32)
    mov r8d,32
    xor r9d,r9d
    call kfd_mgpu_enqueue

    ; --- 2d. GQA Online-Softmax Decode ---
    mov edi,ebx
%ifdef MM_CHUNK_GQA
    mov esi,256                 ; index and GQA records, separately aligned
%else
    mov esi,128
%endif
    call karg_alloc
    mov rdx,rax
    RANK_ARG g_attn_out, 0
    RANK_ARG g_q_buf, 8
    LAYER_ARG kv_cache_k, 16
    LAYER_ARG kv_cache_v, 24
    mov dword [rdx + 0x20],0    ; pos: patched per step!
    mov dword [rdx + 0x24],MM_Q_PER_GPU
    mov dword [rdx + 0x28],MM_KV_PER_GPU
    ; SPX patches this count as the context changes. DPX keeps one split.
    mov dword [rdx + 0x2C],1
%ifdef MM_SPX_TP4
    RANK_ARG g_partials, 48
    RANK_ARG g_blocks, 56
    RANK_ARG g_iq, 64
    LAYER_ARG index_cache, 72
    RANK_ARG g_scores, 80
    imul eax,ebx,MM_N_LAYER
    add eax,r12d
    mov rcx,[g_replay_errors]
    lea rcx,[rcx + N_PEER_FLAGS*4 + rax*4]
    mov [rdx + 88],rcx
    mov rbp,rdx
    ; The index packets share the patched position and the key history.
    %macro INDEX_DISPATCH 3
        mov edi,%1
        call kdesc_va
        mov rsi,rax
        mov rdx,rbp
        mov edi,ebx
        mov ecx,%2
        mov r8d,%2
        mov r9d,%3
        call kfd_mgpu_enqueue
    %endmacro
%ifdef MM_BF16_ACT
    INDEX_DISPATCH KID_INDEX_SCORE, 256, 512
    INDEX_DISPATCH KID_INDEX_TOPK, 512, 29696
%else
    INDEX_DISPATCH KID_INDEX_SCORE, 256, 32
    INDEX_DISPATCH KID_INDEX_TOPK, 256, 64
%endif
    mov rdx,rbp
%else
    mov qword [rdx + 0x30],0
%endif
    lea r8,[rdx + 0x20]
    imul eax,ebx,MM_N_LAYER
    add eax,r12d
    lea rcx,[g_patch_gqa]
    mov [rcx + rax*8],r8
%ifdef MM_CHUNK_GQA
    ; Build the independent GQA record immediately after the index record.
    ; Logical and physical KV blocks are identical with a null page table.
    add rdx,128
    mov rbp,rdx
    RANK_ARG g_attn_out, 0
    RANK_ARG g_q_buf, 8
    LAYER_ARG kv_cache_k, 16
    LAYER_ARG kv_cache_v, 24
    RANK_ARG g_partials, 32
    RANK_ARG g_blocks, 40
    RANK_ARG g_row_meta, 48
    mov qword [rdx + 56],0
    mov rcx,[g_replay_errors]
    lea rcx,[rcx + N_PEER_FLAGS*4 + rax*4]
    mov [rdx + 64],rcx
    mov dword [rdx + 72],MM_ROWS
    mov dword [rdx + 76],MM_Q_PER_GPU
    mov dword [rdx + 80],MM_KV_PER_GPU
    mov dword [rdx + 84],1
    mov dword [rdx + 88],MM_ROW_BYTES
    mov dword [rdx + 92],0
%endif
    mov edi,KID_GQA_DECODE
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
%ifdef MM_CHUNK_GQA
    ; One wave processes all 16 query heads of a KV split.
    mov ecx,32
    mov r9d,8192
%else
    mov ecx,(MM_Q_PER_GPU * 32)
    xor r9d,r9d
%endif
    mov r8d,32
    call kfd_mgpu_enqueue

%ifdef MM_SPX_TP4
    ; Both packets reference the same patched position, split count and scratch.
    mov rdx,rbp
    mov edi,KID_GQA_MERGE
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    mov ecx,(MM_Q_PER_GPU * 32)
    mov r8d,32
    xor r9d,r9d
    call kfd_mgpu_enqueue
%endif

    ; --- 2e. O proj [MM_HIDDEN, MM_Q_DIM_PER_GPU] -> local VRAM g_p_attn[ebx] ---
    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_p_attn]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    mov r8,[r13 + MiniMaxLayer.o_proj_w]
    mov [rdx + 0x08],r8
    mov r8,[r13 + MiniMaxLayer.o_proj_s]
    mov [rdx + 0x10],r8
    lea rcx,[g_attn_out]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x18],r8
    mov dword [rdx + 0x20],MM_HIDDEN
    mov dword [rdx + 0x24],MM_Q_DIM_PER_GPU
    mov dword [rdx + 0x28],0
    mov edi,KID_GEMV_MXFP8
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    LINEAR_GRID MM_HIDDEN
    call kfd_mgpu_enqueue_norel

    ; --- 2f. Zero-Barrier Lamport AllReduce (Attn) + Residual ---
    mov edi,ebx
    lea rcx,[g_p_attn]
    mov rsi,[rcx + rbx*8]
    mov edx,r15d
    call emit_lamport_ar_safe
    inc r15d

    ; --- 2g. Post-Attention GemmaRMSNorm ---
    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_normed]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    lea rcx,[g_hidden]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x08],r8
    mov r8,[r13 + MiniMaxLayer.post_attn_layernorm]
    mov [rdx + 0x10],r8
    mov dword [rdx + 0x18],MM_HIDDEN
    mov dword [rdx + 0x1C],MM_RMS_EPS_F32
    mov edi,KID_RMSNORM
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    mov ecx,256
    mov r8d,256
    mov r9d,32
    call kfd_mgpu_enqueue_norel

    ; --- 2h. Dense MLP (L0..2) OR Shared Expert + Routed MoE (L3..59) ---
    mov r14d,MM_DENSE_INTER_GPU
    cmp dword [r13 + MiniMaxLayer.is_moe],0
    je .got_inter
    mov r14d,MM_SHARED_INTER_GPU
.got_inter:

    ; Fused MXFP8 Gate + Up + SwiGLU-OAI -> g_act_buf[ebx]
    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_act_buf]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    mov r8,[r13 + MiniMaxLayer.mlp_gate_w]
    mov [rdx + 0x08],r8
    mov r8,[r13 + MiniMaxLayer.mlp_gate_s]
    mov [rdx + 0x10],r8
    mov r8,[r13 + MiniMaxLayer.mlp_up_w]
    mov [rdx + 0x18],r8
    mov r8,[r13 + MiniMaxLayer.mlp_up_s]
    mov [rdx + 0x20],r8
    lea rcx,[g_normed]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x28],r8
    mov [rdx + 0x30],r14d
    mov dword [rdx + 0x34],MM_HIDDEN
    mov edi,KID_MLP_GU_MXFP8
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    mov ecx,r14d
%ifdef MM_CHUNK_PREFILL
    shl ecx,4                   ; N/16 workgroups of 256 threads
    mov r8d,256
    mov r9d,16384
%else
    shl ecx,7                   ; M * 128 (4 waves/WG!)
    mov r8d,128
    mov r9d,32
%endif
    call kfd_mgpu_enqueue_norel

    ; If MoE layer: launch Router F32 GEMV concurrently (NOBAR_NOREL) with Shared Gate+Up!
    cmp dword [r13 + MiniMaxLayer.is_moe],0
    je .mlp_down

    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_router_logits]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    mov r8,[r13 + MiniMaxLayer.router_w]
    mov [rdx + 0x08],r8
    lea rcx,[g_normed]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x10],r8
    mov dword [rdx + 0x18],MM_N_EXPERT
    mov dword [rdx + 0x1C],MM_HIDDEN
    mov edi,KID_GEMV_F32
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
%ifdef MM_BF16_ACT
    mov ecx,(MM_N_EXPERT * 256)
    mov r8d,256
    mov r9d,256
%else
    mov ecx,(MM_N_EXPERT * 32)
    mov r8d,32
    xor r9d,r9d
%endif
    call kfd_mgpu_enqueue_nobar_norel

.mlp_down:
    ; Dense / Shared Down Proj [6144, r14d] -> local VRAM g_p_ffn[ebx]
    ; (barrier waits for BOTH shared gate+up AND router GEMV!)
    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_p_ffn]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    mov r8,[r13 + MiniMaxLayer.mlp_down_w]
    mov [rdx + 0x08],r8
    mov r8,[r13 + MiniMaxLayer.mlp_down_s]
    mov [rdx + 0x10],r8
    lea rcx,[g_act_buf]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x18],r8
    mov dword [rdx + 0x20],MM_HIDDEN
    mov [rdx + 0x24],r14d
    mov dword [rdx + 0x28],0
    mov edi,KID_GEMV_MXFP8
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    LINEAR_GRID MM_HIDDEN
    call kfd_mgpu_enqueue_norel

    cmp dword [r13 + MiniMaxLayer.is_moe],0
    je .ffn_ar

    ; Router Top-4 runs concurrently (NOBAR_NOREL) with Shared Down Proj!
    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_local_ids]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    lea rcx,[g_local_w]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x08],r8
    lea rcx,[g_router_logits]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x10],r8
    mov r8,[r13 + MiniMaxLayer.router_bias]
    mov [rdx + 0x18],r8
%ifdef MM_TP_EXPERTS
    ; Every rank routes all four winners with global expert IDs.
    mov dword [rdx + 0x20],0
    mov dword [rdx + 0x24],MM_N_EXPERT
%else
    mov [rdx + 0x20],ebx
    mov dword [rdx + 0x24],MM_EXPERTS_PER_GPU
%endif
    mov dword [rdx + 0x28],MM_ROUTED_SCALE_F32
    mov edi,KID_ROUTER_TOPK4
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    mov ecx,32
    mov r8d,32
    xor r9d,r9d
%ifdef MM_GROUPED_MOE
    call kfd_mgpu_enqueue_nobar
    ; Both streams use the same projections and slot-order fold. This
    ; preserves the rounding of rows replayed from partial cache hits.
    %macro EXPERT_ARGS 0
        mov edi,ebx
        mov esi,64
        call karg_alloc
        mov rdx,rax
    %endmacro
    %macro EXPERT_PACKET 4
        mov edi,%1
        call kdesc_va
        mov rsi,rax
        mov edi,ebx
        mov ecx,%2
        mov r8d,%3
        mov r9d,%4
        call kfd_mgpu_enqueue
    %endmacro
    EXPERT_ARGS
    RANK_ARG g_moe_plan, 0
    RANK_ARG g_local_ids, 8
    RANK_ARG g_local_w, 16
    EXPERT_PACKET KID_GROUP, 32, 32, 0

    EXPERT_ARGS
    RANK_ARG g_moe_act, 0
    LAYER_ARG exp_w1_w, 8
    LAYER_ARG exp_w1_s, 16
    LAYER_ARG exp_w3_w, 24
    LAYER_ARG exp_w3_s, 32
    RANK_ARG g_normed, 40
    RANK_ARG g_moe_plan, 48
%ifdef MM_TP_EXPERTS
    EXPERT_PACKET KID_MOE_GU_MXFP4, (MM_N_EXPERT_USED*MM_MOE_INTER/64*128), 128, 4096
%else
    EXPERT_PACKET KID_MOE_GU_MXFP4, (MM_N_EXPERT_USED*MM_MOE_INTER/16*128), 128, 4096
%endif

    EXPERT_ARGS
    RANK_ARG g_moe_down, 0
    LAYER_ARG exp_w2_w, 8
    LAYER_ARG exp_w2_s, 16
    RANK_ARG g_moe_act, 40
    RANK_ARG g_moe_plan, 48
%ifdef MM_TP_EXPERTS
    EXPERT_PACKET KID_MOE_DN_MXFP4, (MM_N_EXPERT_USED*MM_HIDDEN/16*32), 64, 0
%else
    EXPERT_PACKET KID_MOE_DN_MXFP4, (MM_N_EXPERT_USED*MM_HIDDEN/16*128), 128, 2048
%endif

    EXPERT_ARGS
    RANK_ARG g_p_ffn, 0
    RANK_ARG g_moe_down, 8
    RANK_ARG g_moe_plan, 16
    RANK_ARG g_local_w, 24
    EXPERT_PACKET KID_FOLD, (MM_HIDDEN/4), 128, 0
%else
    call kfd_mgpu_enqueue_nobar_norel

    ; GPU-Indirect Routed MoE Gate + Up + SwiGLU-OAI (MXFP4, all 4 slots)
    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_moe_act]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    mov r8,[r13 + MiniMaxLayer.exp_w1_w]
    mov [rdx + 0x08],r8
    mov r8,[r13 + MiniMaxLayer.exp_w1_s]
    mov [rdx + 0x10],r8
    mov r8,[r13 + MiniMaxLayer.exp_w3_w]
    mov [rdx + 0x18],r8
    mov r8,[r13 + MiniMaxLayer.exp_w3_s]
    mov [rdx + 0x20],r8
    lea rcx,[g_normed]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x28],r8
    lea rcx,[g_local_ids]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x30],r8
    mov edi,KID_MOE_GU_MXFP4
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    mov ecx,(MM_N_EXPERT_USED * 4096 * 32)
    mov r8d,32
    xor r9d,r9d
    call kfd_mgpu_enqueue_norel

    ; GPU-Indirect Routed MoE Down + Weighted Accumulate into g_p_ffn[ebx]
    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_p_ffn]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    mov r8,[r13 + MiniMaxLayer.exp_w2_w]
    mov [rdx + 0x08],r8
    mov r8,[r13 + MiniMaxLayer.exp_w2_s]
    mov [rdx + 0x10],r8
    lea rcx,[g_moe_act]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x18],r8
    lea rcx,[g_local_ids]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x20],r8
    lea rcx,[g_local_w]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x28],r8
    mov edi,KID_MOE_DN_MXFP4
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    mov ecx,(MM_HIDDEN * 32)
    mov r8d,32
    xor r9d,r9d
    call kfd_mgpu_enqueue_norel

%endif
.ffn_ar:
    ; --- 2i. Zero-Barrier Lamport AllReduce (FFN) + Residual ---
    mov edi,ebx
    lea rcx,[g_p_ffn]
    mov rsi,[rcx + rbx*8]
    mov edx,r15d
    call emit_lamport_ar_safe
    inc r15d

%ifdef MM_DSPARK
    ; Capture post-layer residual hidden state at DSpark tap layers [3,17,31,45,59]
    ; into g_dspark_aux[rank][row, tap_idx, :] (BF16 [MM_ROWS, 5, 6144]).
    mov eax,-1
    cmp r12d,3
    jne .tap_chk1
    xor eax,eax
    jmp .tap_emit
.tap_chk1:
    cmp r12d,17
    jne .tap_chk2
    mov eax,1
    jmp .tap_emit
.tap_chk2:
    cmp r12d,31
    jne .tap_chk3
    mov eax,2
    jmp .tap_emit
.tap_chk3:
    cmp r12d,45
    jne .tap_chk4
    mov eax,3
    jmp .tap_emit
.tap_chk4:
    cmp r12d,59
    jne .tap_done
    mov eax,4
.tap_emit:
    push rax
    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    pop rax
    mov r8,rax                  ; save tap_idx (0..4)
    imul rax,rax,(MM_HIDDEN * 2)
    lea rcx,[g_dspark_aux]
    add rax,[rcx + rbx*8]
    mov [rdx + 0x00],rax
    lea rcx,[g_hidden]
    mov r9,[rcx + rbx*8]
    mov [rdx + 0x08],r9
    mov dword [rdx + 0x10],MM_HIDDEN
    mov dword [rdx + 0x14],(5 * MM_HIDDEN * 2)
    mov dword [rdx + 0x18],0    ; start_pos: patched per step!
    mov dword [rdx + 0x1C],16383 ; ring_mask (16384-slot physical aux ring)
    imul eax,ebx,5
    add eax,r8d
    lea r9,[rdx + 0x18]
    lea rcx,[g_patch_aux]
    mov [rcx + rax*8],r9
    mov edi,KID_AUX_CAPTURE
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    mov ecx,(MM_HIDDEN / 4)
    mov r8d,64
    xor r9d,r9d
    call kfd_mgpu_enqueue_norel
.tap_done:
%endif

    inc r12d
    jmp .layer_lp

.layers_done:
    ; 3. Final GemmaRMSNorm + LM Head BF16 GEMV + Local Argmax (SYS)
    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_normed]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    lea rcx,[g_hidden]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x08],r8
    lea rcx,[g_final_norm]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x10],r8
    mov dword [rdx + 0x18],MM_HIDDEN
    mov dword [rdx + 0x1C],MM_RMS_EPS_F32
    mov edi,KID_RMSNORM
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
    mov ecx,256
    mov r8d,256
    mov r9d,32
    call kfd_mgpu_enqueue_norel

    ; LM head [MM_VOCAB_PER_GPU, MM_HIDDEN]
    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_lm_logits]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    lea rcx,[g_lm_head]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x08],r8
    lea rcx,[g_normed]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x10],r8
    mov dword [rdx + 0x18],MM_VOCAB_PER_GPU
    mov dword [rdx + 0x1C],MM_HIDDEN
    mov edi,KID_GEMV_BF16
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
%ifdef MM_TILED_HEAD
    mov ecx,(MM_VOCAB_PER_GPU / 16 * 32)
%else
    mov ecx,(MM_VOCAB_PER_GPU * 32)
%endif
    mov r8d,32
    xor r9d,r9d
    call kfd_mgpu_enqueue_norel

    ; Local argmax over the local logits -> SYS release so host sees result!
    mov edi,ebx
    mov esi,64
    call karg_alloc
    mov rdx,rax
    lea rcx,[g_argmax_val]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x00],r8
    lea rcx,[g_argmax_idx]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x08],r8
    lea rcx,[g_lm_logits]
    mov r8,[rcx + rbx*8]
    mov [rdx + 0x10],r8
    mov dword [rdx + 0x18],MM_VOCAB_PER_GPU
    mov eax,ebx
    imul eax,eax,MM_VOCAB_PER_GPU
    mov [rdx + 0x1C],eax
    mov edi,KID_ARGMAX
    call kdesc_va
    mov rsi,rax
    mov edi,ebx
%ifdef MM_TILED_HEAD
    mov ecx,512
    mov r8d,512
    mov r9d,4096
%else
    mov ecx,32
    mov r8d,32
    xor r9d,r9d
%endif
    call kfd_mgpu_enqueue_sys

    ; End IB recording for GPU ebx
    mov edi,ebx
    call kfd_mgpu_ib_end
    ; The runtime stops appending packets at capacity. Reject truncation
    ; and unequal stream lengths before any rank can enter a collective.
    cmp eax,HEAD_DWORDS
    jbe replay_error
    cmp eax,SZ_IB_BUF / 4
    jae replay_error
    test ebx,ebx
    jz .size_ok
    cmp eax,[g_ib_dw]
    jne replay_error
.size_ok:
    mov [g_ib_dw],eax
%ifdef MM_SPX_TP4
    ; Copy the transformer body (and batched head packets when MM_DSPARK is set)
    ; once. Only the grid and kernel object differ between the two streams.
    lea rcx,[g_ib_va]
    mov rsi,[rcx + rbx*8]
    lea rdi,[rsi + SZ_IB_BUF]
    mov ecx,eax
%ifndef MM_DSPARK
    sub ecx,HEAD_DWORDS
%endif
    shr ecx,1
    rep movsq
    ; Save grid_size_x addresses in the same rank/layer order as g_patch_gqa.
    ; AQL packets are 64 bytes with kernel_object at +32 and grid_size_x at +12.
    lea rcx,[g_ib_va]
    mov rsi,[rcx + rbx*8]
%ifdef MM_DSPARK
    lea rdi,[rsi + rax*4]
%else
    lea rdi,[rsi + rax*4 - HEAD_DWORDS*4]
%endif
    imul eax,ebx,MM_N_LAYER
    lea rcx,[g_patch_grid]
    lea rcx,[rcx + rax*8]
    lea r9,[g_patch_score]
    lea r9,[r9 + rax*8]
    xor eax,eax
    xor edx,edx
.scan:
    shl dword [rsi + SZ_IB_BUF + 12],MM_ROW_BITS
    add qword [rsi + SZ_IB_BUF + 32],KCODE_TOTAL
    mov r8,[rsi + 32]
    lea r10,[g_kcode_va]
    sub r8,[r10 + rbx*8]
%ifdef MM_CHUNK_PREFILL
    ; The scalar and 8-row split-K grids are identical.
    cmp r8,KID_GEMV_MXFP8 * KSLOT_SIZE
    je .split_grid
    cmp r8,KID_MLP_GU_MXFP8 * KSLOT_SIZE
    je .split_grid
%endif
%ifdef MM_BF16_ACT
    ; One head tile covers all eight rows. Argmax still needs one group per row.
    cmp r8,KID_GEMV_BF16 * KSLOT_SIZE
    je .split_grid
    cmp r8,KID_GEMV_F32 * KSLOT_SIZE
    jne .not_split
%else
    jmp .not_split
%endif
.split_grid:
    mov r10d,[rsi + 12]
    mov [rsi + SZ_IB_BUF + 12],r10d
    jmp .next
.not_split:
%ifdef MM_GROUPED_MOE
    ; One wave builds the plan for the entire group of rows.
    cmp r8,KID_GROUP * KSLOT_SIZE
    jne .not_group
    mov dword [rsi + SZ_IB_BUF + 12],32
    jmp .next
.not_group:
%endif
    cmp r8,KID_INDEX_SCORE * KSLOT_SIZE
    jne .check_gqa
    cmp edx,MM_N_LAYER
    jae replay_error
%ifdef MM_BF16_ACT
    ; 8-wave WMMA score covers all MM_ROWS rows in one WG per block (same grid as scalar).
    mov r10d,[rsi + 12]
    mov [rsi + SZ_IB_BUF + 12],r10d
%endif
    lea r8,[rsi + 12]
    mov [r9 + rdx*8],r8
    inc edx
    jmp .next
.check_gqa:
    cmp r8,KID_GQA_DECODE * KSLOT_SIZE
    jne .next
    cmp eax,MM_N_LAYER
    jae replay_error
    lea r8,[rsi + 12]
    mov [rcx + rax*8],r8
    inc eax
.next:
    add rsi,64
    cmp rsi,rdi
    jb .scan
    cmp eax,MM_N_LAYER
    jne replay_error
    cmp edx,MM_N_LAYER
    jne replay_error
%ifdef MM_CHUNK_PREFILL
    mov edi,ebx
    mov esi,128*1024
    call karg_alloc
    mov rcx,rax
    lea rsi,[g_ib_va]
    mov rsi,[rsi + rbx*8]
    lea rdi,[rsi + 2*SZ_IB_BUF]
    mov edx,[g_ib_dw]
    sub edx,HEAD_DWORDS
    shr edx,4
    lea r8,[g_row_meta]
    mov r8,[r8 + rbx*8]
    lea rax,[g_chunk_ib]
    mov [rax+rbx*8],rdi
    lea rax,[g_kcode_va]
    mov rax,[rax+rbx*8]
    add rax,2*KCODE_TOTAL
    lea r9,[g_chunk_code]
    mov [r9+rbx*8],rax
    imul eax,ebx,MM_N_LAYER
    lea r9,[g_chunk_score]
    lea r9,[r9+rax*8]
    call chunk_stream
    test eax,eax
    jz replay_error
    shl eax,4
    cmp eax,[g_ib_dw]
    jae replay_error
    test ebx,ebx
    jz .chunk_size_ok
    cmp eax,[g_chunk_dw]
    jne replay_error
.chunk_size_ok:
    mov [g_chunk_dw],eax
%endif
%endif

    inc ebx
    cmp ebx,N_GPUS
    jl .gpu_lp

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; forward_prompt(rdi=prompt IDs, esi=first uncached position) -> next ID.
; Keep the last row for logits. A stream with per-row metadata may span
; attention splits. Every row, including any overlap, uses a real prompt ID.
forward_prompt:
    push rbx
    push r12
    push r13
    mov r12,rdi
    mov ebx,esi
    mov r13d,[g_n_prompt]
.loop:
%ifndef MM_CHECK_ATTENTION
    mov edi,[g_c1_cancel_fd]
    test edi,edi
    js .no_cancel
    call c1_fd_cancelled
    test eax,eax
    jz .no_cancel
    mov eax,0xFFFFFFFF
    pop r13
    pop r12
    pop rbx
    ret
.no_cancel:
%endif
    mov esi,ebx
%ifdef MM_SPX_TP4
%ifdef MM_CHUNK_PREFILL
    ; Keep the scalar final row for logits. The larger stream has its own
    ; per-row metadata and may cross a split or a sparse block boundary.
    cmp byte [g_dump_hidden],0
    jne .small
%if MM_SCRATCH_ROWS = 256
    ; For a tail of at least five eight-row batches, finish with one
    ; end-aligned tile. Recompute only IDs from the matched prefix or
    ; this prompt. Never pad or write past the end of its KV or aux data.
    cmp r13d,MM_SCRATCH_ROWS
    jbe .small
    lea eax,[rbx + 5*MM_ROWS]
    cmp eax,r13d
    jae .small
    lea eax,[r13 - MM_SCRATCH_ROWS - 1]
    cmp ebx,eax
    cmova ebx,eax
    mov esi,ebx
%else
    lea eax,[rbx + MM_SCRATCH_ROWS]
    cmp eax,r13d
    jae .small
%endif
    mov byte [g_prefill],2
    lea rdi,[r12 + rbx*4]
    call forward_one_token
    mov byte [g_prefill],0
    add ebx,MM_SCRATCH_ROWS
    jmp .loop
.small:
    ; Two or more remaining rows justify one eight-row pass. As with
    ; verify, the grid covers the split counts of both endpoints.
    cmp byte [g_dump_hidden],0
    jne .aligned_only
    cmp r13d,MM_ROWS
    jbe .scalar
    lea eax,[rbx + 2]
    cmp eax,r13d
    jae .scalar
    lea eax,[r13 - MM_ROWS - 1]
    cmp ebx,eax
    cmova ebx,eax
    mov esi,ebx
    jmp .batch
.aligned_only:
%endif
    lea eax,[rbx + MM_ROWS]
    cmp eax,r13d
    jae .scalar
    ; Without per-row metadata the batch cannot cross a split.
    mov eax,ebx
    and eax,31
    cmp eax,32-MM_ROWS
    ja .scalar
.batch:
    mov byte [g_prefill],1
    lea rdi,[r12 + rbx*4]
    call forward_one_token
    mov byte [g_prefill],0
    add ebx,MM_ROWS
    jmp .loop
.scalar:
%endif
    mov edi,[r12 + rbx*4]
    call forward_one_token
    inc ebx
    cmp ebx,r13d
    jb .loop
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; forward_one_token(edi = token_id, esi = pos) -> eax = next_token_id
; Patches token_id & pos, replays full 60-layer IB on all ranks, one host wait.
; ============================================================================
forward_one_token:
    push rbx
    push r15
    push r14
    push r13
    push r12

    ; The batched embedding kernel reads eight IDs from kernarg +24.
%ifdef MM_SPX_TP4
    cmp byte [g_prefill],0
    je .single
%ifdef MM_CHUNK_PREFILL
    cmp byte [g_prefill],2
    jne .eight
    mov r8,rdi
    mov r9d,esi
    xor ebx,ebx
    lea r10,[g_patch_tok]
.tile_ids:
    mov rdi,[r10+rbx*8]
    add rdi,8
    mov rsi,r8
    mov ecx,MM_SCRATCH_ROWS/2
    rep movsq
    inc ebx
    cmp ebx,N_GPUS
    jb .tile_ids
    mov esi,r9d
    jmp .positions
.eight:
%endif
    movdqu xmm0,[rdi]
    movdqu xmm1,[rdi + 16]
    lea rcx,[g_patch_tok]
    xor ebx,ebx
.batch_ids:
    mov rax,[rcx + rbx*8]
    movdqu [rax + 8],xmm0
    movdqu [rax + 24],xmm1
    inc ebx
    cmp ebx,N_GPUS
    jb .batch_ids
    jmp .positions
.single:
%endif
    ; Patch token_id on all ranks
    lea rcx,[g_patch_tok]
    xor ebx,ebx
.pt_lp:
    mov rax,[rcx + rbx*8]
    mov [rax],edi
    inc ebx
    cmp ebx,N_GPUS
    jl .pt_lp

.positions:
    mov [g_position],esi
    ; Patch both QK/RoPE and attention arguments for each layer.
    lea rcx,[g_patch_gqa]
    lea r8,[g_patch_rope]
    xor ebx,ebx
.pp_lp:
    mov rax,[r8 + rbx*8]
    mov [rax],esi
    mov rax,[rcx + rbx*8]
    mov [rax],esi
    inc ebx
    cmp ebx,N_POS_PATCHES
    jb .pp_lp
%ifdef MM_DSPARK
    ; Patch start_pos for all 5 DSpark aux-capture taps on all ranks
    ; (shared across 1-row, 8-row, and 64-row streams).
    lea rcx,[g_patch_aux]
    xor ebx,ebx
.pa_lp:
    mov rax,[rcx + rbx*8]
    test rax,rax
    jz .pa_nxt
    mov [rax],esi
.pa_nxt:
    inc ebx
    cmp ebx,(N_GPUS * 5)
    jb .pa_lp
    lea rcx,[g_patch_gqa]
%endif
%ifdef MM_SPX_TP4
%ifdef MM_CHUNK_PREFILL
    cmp byte [g_prefill],2
    jne .short_grid
    ; The last row sets the upper bound on the number of completed blocks.
    lea eax,[rsi+MM_SCRATCH_ROWS-1]
    shr eax,7
    cmp eax,16
    jae .tile_sparse
    mov eax,1
.tile_sparse:
    imul eax,eax,(256 * (MM_SCRATCH_ROWS / 32))
    lea r11,[g_chunk_score]
    xor ebx,ebx
.tile_grid:
    mov rdi,[r11+rbx*8]
    mov [rdi],eax
    inc ebx
    cmp ebx,N_POS_PATCHES
    jb .tile_grid
    mov r8d,MM_SCRATCH_ROWS
    jmp .fill_meta
.short_grid:
%endif
    ; Update the recorded grid only at 32-position boundaries or cache jumps.
    ; When MM_CHUNK_GQA is active on the 8-row stream, a row group may cross a
    ; 32-token split, 128-token block, or 2048 dense->sparse transition: size
    ; the grid to max(splits(start), splits(last)) and full_blocks(last).
    mov edx,esi
    shr edx,5
    inc edx
    mov eax,esi
    shr eax,7
    cmp eax,16
    jb .lo_done
    dec edx
    and edx,3
    add edx,61
.lo_done:
    mov r10d,eax
%ifdef MM_CHUNK_GQA
    cmp byte [g_prefill],0
    je .hi_done
    lea eax,[esi + MM_ROWS - 1]
    mov r8d,eax
    shr r8d,5
    inc r8d
    shr eax,7
    mov r10d,eax
    cmp eax,16
    jb .hi_cmp
    dec r8d
    and r8d,3
    add r8d,61
.hi_cmp:
    cmp r8d,edx
    cmova edx,r8d
.hi_done:
%endif
    cmp r10d,16
    jae .grid
    mov r10d,1
.grid:
    cmp r10d,[g_last_block]
    jne .update
    cmp edx,[g_last_splits]
    je .grid_ready
.update:
    mov [g_last_block],r10d
    shl r10d,8
    mov [g_last_splits],edx
%ifdef MM_CHUNK_GQA
    imul edi,edx,32
%else
    imul edi,edx,(MM_Q_PER_GPU * 32)
%endif
    lea r8,[g_patch_grid]
    lea r11,[g_patch_score]
    xor ebx,ebx
.grid_lp:
    mov rax,[rcx + rbx*8]
    mov [rax + 12],edx          ; splits at kernarg + 0x2c
%ifdef MM_CHUNK_GQA
    mov [rax + 128 + 84 - 32],edx
%endif
    mov rax,[r11 + rbx*8]
    mov [rax],r10d
%ifdef MM_BF16_ACT
    mov [rax + SZ_IB_BUF],r10d
%else
    imul r9d,r10d,MM_ROWS
    mov [rax + SZ_IB_BUF],r9d
%endif
    mov rax,[r8 + rbx*8]
    mov [rax],edi
    imul r9d,edi,MM_ROWS
    mov [rax + SZ_IB_BUF],r9d
    inc ebx
    cmp ebx,N_POS_PATCHES
    jb .grid_lp
.grid_ready:
%ifdef MM_CHUNK_GQA
    ; RowMeta = {position, sequence slot, full blocks, active splits}.
    ; Each query uses its own causal boundary even when the stream spans splits.
    mov r8d,1
    cmp byte [g_prefill],0
    je .fill_meta
    mov r8d,MM_ROWS
.fill_meta:
    lea r11,[g_row_meta]
    xor ebx,ebx
.meta_rank:
    mov rdi,[r11 + rbx*8]
    xor ecx,ecx
.meta_row:
    lea eax,[rsi + rcx]
    mov [rdi],rax
    shr eax,7
    mov [rdi+8],eax
    lea edx,[rsi+rcx]
    shr edx,5
    cmp eax,16
    jb .meta_dense
    and edx,3
    add edx,60
.meta_dense:
    inc edx
    mov [rdi+12],edx
    add rdi,16
    inc ecx
    cmp ecx,r8d
    jb .meta_row
    inc ebx
    cmp ebx,N_GPUS
    jb .meta_rank
%endif
%endif
    sfence

%ifdef MM_CHECK_ATTENTION
    ; check_attention verifies all four descriptors on every rank first.
    mov r12,[g_patch_score]
    sub r12,[g_ib_va]
    sub r12,12                  ; grid_size_x -> packet start
    shr r12,2
    lea r13d,[r12 + 4*AQL_DWORDS]
    call replay_range
    xor eax,eax
    jmp .return
%endif
    ; All ranks have identical packet counts. Omit final norm, head and
    ; argmax for intermediate prompt rows. Each AQL packet is 16 dwords.
    xor r12d,r12d
    mov r14d,[g_ib_dw]
%ifdef MM_DSPARK
    cmp byte [g_verify_head],0
    jne .select
%endif
    inc esi
    cmp esi,[g_n_prompt]
    jae .select
    sub r14d,HEAD_DWORDS
%ifdef MM_CHUNK_PREFILL
    cmp byte [g_prefill],2
    jne .select
    mov r14d,[g_chunk_dw]
%endif
.select:
    cmp byte [g_dump_hidden],0
    jne .debug
    cmp byte [g_timing],0
    je .fast
    cmp dword [g_decode_steps],0
    jne .debug
.fast:
    mov r13d,r14d
    call replay_range
    jmp .result
.debug:
    call replay_diagnostic
.result:
    xor eax,eax
    cmp r14d,[g_ib_dw]
    jne .return
    ; Host-side global argmax
    lea rcx,[g_argmax_val]
    lea rdx,[g_argmax_idx]
    mov rax,[rcx]
    movss xmm0,[rax]
    mov rax,[rdx]
    mov r15d,[rax]
    mov ebx,1
.gm_lp:
    mov rax,[rcx + rbx*8]
    movss xmm1,[rax]
    ucomiss xmm1,xmm0
    jbe .gm_nxt
    movaps xmm0,xmm1
    mov rax,[rdx + rbx*8]
    mov r15d,[rax]
.gm_nxt:
    inc ebx
    cmp ebx,N_GPUS
    jl .gm_lp

    mov eax,r15d
.return:
    pop r12
    pop r13
    pop r14
    pop r15
    pop rbx
    ret

%ifdef MM_DSPARK
; ============================================================================
; forward_verify_8(rdi=verify_tokens[8], esi=start_pos, rdx=out_argmax[8]) -> eax=0
; Reuses the existing 8-row prefill IB with aux capture + 8-row head/argmax
; when all 8 rows lie in one 32-token split; falls back to 8 scalar steps
; across 32-token split boundaries while assembling g_dspark_aux[0..7].
; ============================================================================
forward_verify_8:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov r12,rdi                 ; verify_tokens[8]
    mov r13d,esi                ; start_pos
    mov r14,rdx                 ; out_argmax[8]

%ifndef MM_CHUNK_GQA
    mov eax,r13d
    and eax,31
    cmp eax,32 - MM_ROWS
    ja .split_cross
%endif

    ; Fast path: single 8-row IB replay (body + aux capture + 8-row head + argmax).
    mov byte [g_prefill],1
    mov byte [g_verify_head],1
    mov rdi,r12
    mov esi,r13d
    call forward_one_token
    mov byte [g_verify_head],0
    mov byte [g_prefill],0

    ; Host-side global TP4 argmax for each row r = 0..7 -> out_argmax[r]
    xor r15d,r15d
.vrow_lp:
    cmp r15d,MM_ROWS
    jge .ok
    lea rcx,[g_argmax_val]
    lea rdx,[g_argmax_idx]
    mov rax,[rcx]
    movss xmm0,[rax + r15*4]
    mov rax,[rdx]
    mov ebp,[rax + r15*4]
    mov ebx,1
.vgpu_lp:
    cmp ebx,N_GPUS
    jge .vrow_store
    mov rax,[rcx + rbx*8]
    movss xmm1,[rax + r15*4]
    ucomiss xmm1,xmm0
    jbe .vgpu_nxt
    movaps xmm0,xmm1
    mov rax,[rdx + rbx*8]
    mov ebp,[rax + r15*4]
.vgpu_nxt:
    inc ebx
    jmp .vgpu_lp
.vrow_store:
    mov [r14 + r15*4],ebp
    inc r15d
    jmp .vrow_lp

.split_cross:
    ; Boundary path: 8 scalar forward_one_token steps; each step writes directly
    ; into g_dspark_aux ring slot (start_pos + r) & 16383.
    xor r15d,r15d
.sc_lp:
    cmp r15d,MM_ROWS
    jge .ok
    mov edi,[r12 + r15*4]
    lea esi,[r13d + r15d]
    call forward_one_token
    mov [r14 + r15*4],eax
    inc r15d
    jmp .sc_lp

.ok:
    sfence
    xor eax,eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; rollback_kv_cache(edi=new_valid, esi=old_end, edx=rolled_back_block, ecx=block_id)
; KV and index entries are overwritten by position on subsequent steps.
; Invalidate cached split/block counts so the next step repatches grid_size_x.
rollback_kv_cache:
    mov dword [g_last_block],-1
    mov dword [g_last_splits],-1
    ret
%endif

; Replay [r12d, r13d) in dwords on all ranks. sync_all appends a system
; barrier and kicks the queues. The normal path calls this once per token.
replay_range:
    xor ebx,ebx
.rank:
    mov edi,ebx
    lea rcx,[g_ib_va]
    mov rsi,[rcx + rbx*8]
%ifdef MM_SPX_TP4
    cmp byte [g_prefill],0
    je .source
    add rsi,SZ_IB_BUF
%ifdef MM_CHUNK_PREFILL
    cmp byte [g_prefill],2
    jne .source
    add rsi,SZ_IB_BUF
%endif
.source:
%endif
    lea rsi,[rsi + r12*4]
    mov edx,r13d
    sub edx,r12d
    call kfd_mgpu_enqueue_ib
    inc ebx
    cmp ebx,N_GPUS
    jb .rank
    call kfd_mgpu_sync_all
    test rax,rax
    jnz sync_error
    mov r12d,r13d
%ifdef MM_SPX_TP4
    ; Read coherent host memory only after the system completion barrier.
    mov rdi,[g_replay_errors]
    mov ecx,N_FLAGS
    xor eax,eax
    repe scasd
    jne replay_status_error
%endif
    ret

; Replay the same packets in smaller ranges for optional phase timings
; and layer dumps. Only split before a barrier packet, never inside a
; group of concurrent dispatches. r14d is the end of this token's stream.
replay_diagnostic:
    TIME_MARK -1
    xor r13d,r13d
    xor r15d,r15d               ; two reductions per layer
.scan:
    mov rax,[g_ib_va]
    mov rdx,[g_kcode_va]
%ifdef MM_CHUNK_PREFILL
    cmp byte [g_prefill],2
    jne .packet
    mov rax,[g_chunk_ib]
    mov rdx,[g_chunk_code]
.packet:
%endif
    mov rax,[rax + r13*4 + 32]  ; kernel_object on rank zero
    sub rax,rdx
%ifdef MM_GROUPED_MOE
    cmp eax,KID_GROUP * KSLOT_SIZE
%else
    cmp eax,KID_MOE_GU_MXFP4 * KSLOT_SIZE
%endif
    jne .check_ar
    call replay_range
    TIME_MARK 1
    jmp .advance
.check_ar:
    cmp eax,KID_LAMPORT_AR_RES * KSLOT_SIZE
    jne .advance
    add r13d,AQL_DWORDS
    call replay_range
    inc r15d
    test r15d,1
    jz .ffn
    TIME_MARK 0
    jmp .next
.ffn:
    cmp r15d,2*MM_N_DENSE_LAYERS
    ja .routed
    TIME_MARK 1
    jmp .dump
.routed:
    TIME_MARK 2
.dump:
    cmp byte [g_dump_hidden],0
    je .next
%ifdef MM_SPX_TP4
    cmp byte [g_prefill],0
    je .scalar_dump
    ; Preserve the token-major trace format while visiting layers first.
    mov eax,r15d
    shr eax,1
    dec eax
    imul eax,eax,SZ_HIDDEN
    lea rdi,[g_dump_rows]
    add rdi,rax
    mov rsi,[g_hidden]
    mov edx,MM_ROWS
.copy_row:
    mov ecx,SZ_HIDDEN/8
    rep movsq
    add rdi,(MM_N_LAYER-1)*SZ_HIDDEN
    dec edx
    jnz .copy_row
    cmp r15d,2*MM_N_LAYER
    jne .next
    lea rsi,[g_dump_rows]
    mov edx,MM_ROWS*MM_N_LAYER*SZ_HIDDEN
    jmp .write_dump
.scalar_dump:
%endif
    mov rsi,[g_hidden]
    mov edx,SZ_HIDDEN
.write_dump:
    mov eax,1
    mov edi,3
    syscall
    cmp rax,rdx
    jne replay_error
    TIME_MARK 3
    jmp .next
.advance:
    add r13d,AQL_DWORDS
.next:
    cmp r13d,r14d
    jb .scan
    cmp r12d,r14d
    je .done
    call replay_range
    TIME_MARK 4
.done:
    ret

replay_error:
    lea rdi,[s_err_replay]
    jmp fatal
%ifdef MM_SPX_TP4
replay_status_error:
    mov eax,N_FLAGS-1
    sub eax,ecx
    xor edx,edx
    cmp eax,N_PEER_FLAGS
    jb .peer
    sub eax,N_PEER_FLAGS
    mov ecx,MM_N_LAYER
    div ecx
    lea rdi,[s_err_index]
    lea r12,[s_layer]
    jmp .report
.peer:
    mov ecx,N_REDUCTIONS
    div ecx
    lea rdi,[s_err_peer]
    lea r12,[s_call]
.report:
    mov ebx,eax
    mov ebp,edx
    call write_cstr
    mov edi,ebx
    call write_u64
    mov rdi,r12
    call write_cstr
    mov edi,ebp
    call write_u64
    lea rdi,[s_position]
    jmp position_error
%endif
sync_error:
    ; The compact chunk stream has its own packet offsets.
    lea rdi,[g_ib_va]
    lea rsi,[g_kcode_va]
%ifdef MM_CHUNK_PREFILL
    cmp byte [g_prefill],2
    jne .report
    lea rdi,[g_chunk_ib]
    lea rsi,[g_chunk_code]
.report:
%endif
    mov edx,r12d
    mov ecx,r13d
    mov r8d,N_GPUS
    mov r9d,MM_N_LAYER
    and rsp,-16                 ; fatal path, no return to caller
    call report_replay_timeout
    lea rdi,[s_err_sync]
position_error:
    call write_cstr
    mov edi,[g_position]
    call write_u64
    lea rdi,[s_nl]
fatal:
    call write_cstr
    mov edi,2
    mov eax,SYS_exit_group
    syscall

_start:
    ; Reject mixed objects before opening any device or loading the model.
%ifdef MM_GROUPED_MOE
    mov eax,MM_EXPERT_LAYOUT
    cmp [kbin_moe_gu + MM_EXPERT_TAG_OFFSET],eax
    jne .layout_error
    cmp [kbin_moe_dn + MM_EXPERT_TAG_OFFSET],eax
    jne .layout_error
%macro CHECK_EXPERT_STREAM 1
    cmp [%1 + KID_MOE_GU_MXFP4 * KSLOT_SIZE + MM_EXPERT_TAG_OFFSET],eax
    jne .layout_error
    cmp [%1 + KID_MOE_DN_MXFP4 * KSLOT_SIZE + MM_EXPERT_TAG_OFFSET],eax
    jne .layout_error
%endmacro
    CHECK_EXPERT_STREAM prefill_code
%ifdef MM_CHUNK_PREFILL
    CHECK_EXPERT_STREAM tile_code
%endif
%else
    xor eax,eax
%endif
    cmp [st_expert_layout],eax
    je .layout_ok
.layout_error:
    lea rdi,[s_err_layout]
    call write_cstr
    mov edi,1
    jmp .exit
.layout_ok:
    mov r12,[rsp]               ; argc
    lea r13,[rsp+8]             ; argv

    lea rax,[s_def_model]
    mov [g_model_dir],rax
    mov dword [g_repeat],1
    mov dword [g_max_tokens],32
    mov dword [g_n_prompt],1
    mov dword [g_prompt_ids],MM_BOS_ID
    mov dword [g_cache_slots],0
    mov dword [g_c1_cancel_fd],-1

    mov ebx,1
.arg_lp:
    cmp rbx,r12
    jge .arg_done
    mov rdi,[r13 + rbx*8]
    lea rsi,[s_arg_model]
    call str_eq
    test eax,eax
    jz .chk_p
    inc rbx
    cmp rbx,r12
    jge .bad_args
    mov rax,[r13 + rbx*8]
    mov [g_model_dir],rax
    jmp .arg_nxt
.chk_p:
    mov rdi,[r13 + rbx*8]
    lea rsi,[s_arg_prompt]
    call str_eq
    test eax,eax
    jz .chk_m
    inc rbx
    cmp rbx,r12
    jge .bad_args
    mov rdi,[r13 + rbx*8]
    call parse_prompt_csv
    jmp .arg_nxt
.chk_m:
    mov rdi,[r13 + rbx*8]
    lea rsi,[s_arg_maxtok]
    call str_eq
    test eax,eax
    jz .chk_d
    inc rbx
    cmp rbx,r12
    jge .bad_args
    mov rdi,[r13 + rbx*8]
    call parse_u32
    cmp byte [rdi],0
    jne .bad_args
    cmp eax,MAX_GEN
    jbe .set_m
    mov eax,MAX_GEN
.set_m:
    mov [g_max_tokens],eax
    jmp .arg_nxt
.chk_d:
    mov rdi,[r13 + rbx*8]
    lea rsi,[s_arg_dry]
    call str_eq
    test eax,eax
    jz .chk_dump
    mov dword [g_st_dry_run],1
    jmp .arg_nxt
.chk_dump:
    mov rdi,[r13 + rbx*8]
    lea rsi,[s_arg_dump]
    call str_eq
    test eax,eax
    jz .chk_time
    mov byte [g_dump_hidden],1
    jmp .arg_nxt
.chk_time:
    mov rdi,[r13 + rbx*8]
    lea rsi,[s_arg_time]
    call str_eq
    test eax,eax
    jz .chk_repeat
    mov byte [g_timing],1
    jmp .arg_nxt
.chk_repeat:
    mov rdi,[r13 + rbx*8]
    lea rsi,[s_arg_serve]
    call str_eq
    test eax,eax
    jz .repeat_flag
    inc rbx
    cmp rbx,r12
    jae .bad_args
    mov rdi,[r13 + rbx*8]
    call parse_u32
    cmp byte [rdi],0
    jne .bad_args
    test eax,eax
    jz .bad_args
    cmp eax,65535
    ja .bad_args
    mov [g_port],eax
    jmp .arg_nxt
.repeat_flag:
    mov rdi,[r13 + rbx*8]
    lea rsi,[s_arg_repeat]
    call str_eq
    test eax,eax
    jz .chk_synth
    inc rbx
    cmp rbx,r12
    jae .bad_args
    mov rdi,[r13 + rbx*8]
    call parse_u32
    cmp byte [rdi],0
    jne .bad_args
    test eax,eax
    jz .bad_args
    mov [g_repeat],eax
    jmp .arg_nxt
.chk_synth:
    mov rdi,[r13 + rbx*8]
    lea rsi,[s_arg_cache_slots]
    call str_eq
    test eax,eax
    jz .chk_synth_al
    inc rbx
    cmp rbx,r12
    jae .bad_args
    mov rdi,[r13 + rbx*8]
    call parse_u32
    cmp byte [rdi],0
    jne .bad_args
    test eax,eax
    jz .bad_args
    cmp eax,8
    ja .bad_args
    mov [g_cache_slots],eax
    jmp .arg_nxt
.chk_synth_al:
%ifdef MM_DSPARK
    mov rdi,[r13 + rbx*8]
    lea rsi,[s_arg_synth_al]
    call str_eq
    test eax,eax
    jz .chk_synth_seed
    inc rbx
    cmp rbx,r12
    jae .bad_args
    mov rax,[r13 + rbx*8]
    mov [g_dspark_synth_al_str],rax
    jmp .arg_nxt
.chk_synth_seed:
    mov rdi,[r13 + rbx*8]
    lea rsi,[s_arg_synth_seed]
    call str_eq
    test eax,eax
    jz .bad_args
    inc rbx
    cmp rbx,r12
    jae .bad_args
    mov rax,[r13 + rbx*8]
    mov [g_dspark_synth_seed_str],rax
    jmp .arg_nxt
%else
    jmp .bad_args
%endif
.arg_nxt:
    inc rbx
    jmp .arg_lp
.bad_args:
    mov edi,64
    jmp .exit
.arg_done:
    cmp dword [g_port],0
    je .args_ok
    cmp byte [g_dump_hidden],0
    jne .bad_args
    cmp dword [g_repeat],1
    jne .bad_args
.args_ok:
    cmp dword [g_cache_slots],0
    jne .slots_set
    mov dword [g_cache_slots],1
%ifdef MM_SPX_TP4
%ifdef MM_BF16_ACT
    cmp dword [g_port],0
    je .slots_set
    mov dword [g_cache_slots],4
%endif
%endif
.slots_set:
    cmp dword [g_port],0
    jne .slots_ready
    mov dword [g_cache_slots],1
.slots_ready:
%ifdef MM_DSPARK
    mov rdi,[g_dspark_synth_al_str]
    mov rsi,[g_dspark_synth_seed_str]
    call dspark_validate_synth_args
    test eax,eax
    jnz .bad_args
%endif

    lea rdi,[s_banner]
    call write_cstr
%ifdef MM_DSPARK
    cmp qword [g_dspark_synth_al_str],0
    je .no_synth_banner
    lea rdi,[s_synth_banner1]
    call write_cstr
    mov rdi,[g_dspark_synth_al_str]
    call write_cstr
    lea rdi,[s_synth_banner2]
    call write_cstr
.no_synth_banner:
%endif

    cmp dword [g_st_dry_run],0
    jne .load_weights

    ; Init GPUs
    mov edi,N_GPUS
    call kfd_mgpu_init
    test rax,rax
    jz .kfd_ok
    lea rdi,[s_err_kfd]
    call write_cstr
    mov edi,1
    jmp .exit
.kfd_ok:
%ifdef MM_SPX_TP4
    mov edi,4096
    call kfd_mgpu_alloc_shared
    test rax,rax
    jz .alloc_err
    mov [g_replay_errors],rax
    mov rdi,rax
    xor eax,eax
    mov ecx,N_FLAGS
    rep stosd
%endif

%ifdef MM_SPX_TP4
    ; Assemble the two streams and a zero guard page once in host memory.
    lea r15,[g_code_image]
%else
    ; DPX retains the shared executable GTT allocation.
    mov edi,KCODE_ALLOC
    call kfd_mgpu_alloc_shared
    test rax,rax
    jz .alloc_err
    mov r15,rax
    lea rdi,[g_kcode_va]
    mov ecx,N_GPUS
    rep stosq
%endif

    xor ebx,ebx
.kcp_lp:
    mov rdi,r15
    mov eax,ebx
    shl eax,12
    add rdi,rax
    lea rdx,[kbin_ptrs]
    mov rsi,[rdx + rbx*8]
    lea rdx,[kbin_lens]
    mov rcx,[rdx + rbx*8]
    rep movsb
    inc ebx
    cmp ebx,N_KERNELS
    jl .kcp_lp
%ifdef MM_SPX_TP4
    mov rdi,r15
    add rdi,KCODE_TOTAL
    lea rsi,[prefill_code]
    mov ecx,(MM_STREAMS - 1) * KCODE_TOTAL / 8
    rep movsq

    ; Avoid concurrent reads of one GTT descriptor by all four queues.
    ; Each executable allocation is fresh and immutable after this upload.
    xor r12d,r12d
.code_rank:
    mov edi,r12d
    mov esi,KCODE_ALLOC
    mov edx,(KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_EXECUTABLE)
    call kfd_mgpu_alloc_vram
    test rax,rax
    jz .alloc_err
    lea rcx,[g_kcode_va]
    mov [rcx + r12*8],rax
    mov rdi,rax
    mov rsi,r15
    mov ecx,KCODE_ALLOC / 8
    rep movsq
    mfence
    mov rdi,rax
    mov rsi,r15
    mov ecx,KCODE_ALLOC / 8
    repe cmpsq
    jne .code_err
    inc r12d
    cmp r12d,N_GPUS
    jb .code_rank
%ifdef MM_DSPARK
    ; Upload the DSpark draft kernels + guard page to each GPU.
    xor r12d,r12d
.ds_code_rank:
    mov edi,r12d
    mov esi,DSPARK_CODE_ALLOC
    mov edx,(KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_EXECUTABLE)
    call kfd_mgpu_alloc_vram
    test rax,rax
    jz .alloc_err
    lea rcx,[g_dspark_kcode_base]
    mov [rcx + r12*8],rax
    mov rdi,rax
    lea rsi,[dspark_draft_code]
    mov ecx,(DSPARK_N_SLOTS * KSLOT_SIZE) / 8
    rep movsq
    xor eax,eax
    mov ecx,4096 / 8
    rep stosq
    mfence
    lea rcx,[g_dspark_kcode_base]
    mov rdi,[rcx + r12*8]
    lea rsi,[dspark_draft_code]
    mov ecx,(DSPARK_N_SLOTS * KSLOT_SIZE) / 8
    repe cmpsq
    jne .code_err
    inc r12d
    cmp r12d,N_GPUS
    jb .ds_code_rank
%endif
%endif

    ; Allocate per-GPU scratch and shared buffers
    xor ebx,ebx
.buf_lp:
    %macro ALLOC_VRAM 2
    mov edi,ebx
    mov rsi,%2
    mov edx,KFD_ALLOC_VRAM_PUBLIC
    call kfd_mgpu_alloc_vram
    test rax,rax
    jz .alloc_err
    lea rcx,[%1]
    mov [rcx + rbx*8],rax
    %endmacro

    %macro ALLOC_SH 2
    mov rdi,%2
    call kfd_mgpu_alloc_shared
    test rax,rax
    jz .alloc_err
    lea rcx,[%1]
    mov [rcx + rbx*8],rax
    %endmacro

    ; Q/K/V, attention and MLP activations share the same padded row
    ; stride so a grouped projection can select its destination first.
    %macro ALLOC_ACT 3
%ifdef MM_SPX_TP4
        ALLOC_VRAM %1, (MM_SCRATCH_ROWS * (%3))
%else
        ALLOC_VRAM %1, %2
%endif
    %endmacro
    ALLOC_ACT g_hidden,        SZ_HIDDEN, MM_RES_BYTES
    ALLOC_ACT g_normed,        MM_ROW_BYTES, MM_ROW_BYTES
    ALLOC_ACT g_q_buf,         SZ_Q, MM_ROW_BYTES
    ALLOC_ACT g_k_buf,         SZ_KV, MM_ROW_BYTES
    ALLOC_ACT g_v_buf,         SZ_KV, MM_ROW_BYTES
    ALLOC_ACT g_attn_out,      SZ_Q, MM_ROW_BYTES
%ifdef MM_SPX_TP4
%ifdef MM_GROUPED_MOE
%ifdef MM_CHUNK_PREFILL
    ALLOC_VRAM g_moe_plan,     40960
%else
    ALLOC_VRAM g_moe_plan,     4096
%endif
    ALLOC_VRAM g_moe_down,     (MM_SCRATCH_ROWS * MM_N_EXPERT_USED * MM_ROW_BYTES)
%endif
    ALLOC_VRAM g_iq,           (MM_SCRATCH_ROWS * MM_ROW_BYTES)
    ALLOC_VRAM g_ik,           (MM_SCRATCH_ROWS * MM_ROW_BYTES)
    ALLOC_VRAM g_scores,       (MM_SCRATCH_ROWS * MM_SCORE_BYTES)
%ifdef MM_CHUNK_GQA
    ALLOC_VRAM g_row_meta,     (MM_SCRATCH_ROWS * 16)
%endif
    ALLOC_VRAM g_blocks,       (MM_SCRATCH_ROWS * MM_ROUTE_BYTES)
    ALLOC_VRAM g_partials,     (MM_SCRATCH_ROWS * MM_PARTIAL_BYTES)
%endif
    ALLOC_ACT g_act_buf,       SZ_INTER, MM_ROW_BYTES
    ALLOC_ACT g_moe_act,       SZ_MOE_ACT, MM_MOE_BYTES
    ALLOC_ACT g_router_logits, SZ_ROUTER_LOGITS, MM_LOGIT_BYTES
%ifdef MM_DSPARK
    ALLOC_VRAM g_lm_logits,    (MM_ROWS * SZ_LM_LOGITS)
%ifdef MM_SPX_TP4
%ifdef MM_BF16_ACT
    cmp dword [g_cache_slots],2
    jb .aux_single
    xor r14d,r14d
.aux_slot_lp:
    mov edi,ebx
    mov rsi,(16384 * 5 * MM_HIDDEN * 2)
    mov edx,KFD_ALLOC_VRAM
    call kfd_mgpu_alloc_vram
    test rax,rax
    jz .alloc_err
    mov ecx,ebx
    shl ecx,3
    add ecx,r14d
    lea rdx,[g_c1_aux_slots]
    mov [rdx + rcx*8],rax
    test r14d,r14d
    jnz .aux_slot_nxt
    lea rdx,[g_dspark_aux]
    mov [rdx + rbx*8],rax
.aux_slot_nxt:
    inc r14d
    cmp r14d,[g_cache_slots]
    jb .aux_slot_lp
    jmp .aux_alloc_done
.aux_single:
%endif
%endif
    ALLOC_VRAM g_dspark_aux,   (16384 * 5 * MM_HIDDEN * 2)
    lea rdx,[g_dspark_aux]
    mov rax,[rdx + rbx*8]
    mov ecx,ebx
    shl ecx,3
    lea rdx,[g_c1_aux_slots]
    mov [rdx + rcx*8],rax
.aux_alloc_done:
%else
    ALLOC_VRAM g_lm_logits,    SZ_LM_LOGITS
%endif
    ALLOC_ACT g_p_attn,        MM_ROW_BYTES, MM_ROW_BYTES
    ALLOC_ACT g_p_ffn,         MM_ROW_BYTES, MM_ROW_BYTES
    ALLOC_ACT g_local_ids,     64, MM_ROUTE_BYTES
    ALLOC_ACT g_local_w,       64, MM_ROUTE_BYTES

%ifndef MM_CHECK_ATTENTION
    ; Allocate XGMI P2P VRAM Lamport inbox and pre-fill with SENT = 0x80000000 (-0.0f)
    mov edi,ebx
    mov rsi,SZ_LAMPORT_INBOX
    call kfd_mgpu_alloc_vram_p2p
    test rax,rax
    jz .alloc_err
    lea rcx,[g_lamport_inbox]
    mov [rcx + rbx*8],rax
    mov rdi,rax
    mov eax,0x80000000
    mov ecx,(SZ_LAMPORT_INBOX / 4)
    rep stosd

%endif
    ; Allocate per-GPU AQL IB replay buffer
    mov edi,ebx
    mov rsi,(SZ_IB_BUF * MM_STREAMS)
    call kfd_mgpu_ib_alloc
    test rax,rax
    jz .alloc_err
    lea rcx,[g_ib_va]
    mov [rcx + rbx*8],rax

    ; The GPU fetches these arguments for every dispatch. Only token,
    ; position and split counts are patched by the host between replays.
    ALLOC_VRAM g_karg_base,     SZ_KARG_RING
    ALLOC_SH   g_argmax_val,    64
    ALLOC_SH   g_argmax_idx,    64

    ; Allocate 60-layer KV caches on GPU ebx
%ifdef MM_SPX_TP4
%ifdef MM_BF16_ACT
    cmp dword [g_cache_slots],2
    jb .kv_single
    ; Multi-slot full-KV pool: allocate 60 contiguous per-layer BOs for K, then V,
    ; then IK (each BO = g_cache_slots * SZ_KV_CACHE_LAYER = 1 GiB for 4 slots).
    ; Consecutive kfd_mgpu_alloc_vram calls bump va_cursor linearly by layer_stride_b.
    mov eax,[g_cache_slots]
    mov r12,SZ_KV_CACHE_LAYER
    imul r12,rax
    mov [g_kv_layer_stride_b],r12

    xor r14d,r14d
.kv_mk_lp:
    mov edi,ebx
    mov rsi,r12
    mov edx,KFD_ALLOC_VRAM
    call kfd_mgpu_alloc_vram
    test rax,rax
    jz .alloc_err
    test r14d,r14d
    jnz .kv_mk_bind
    lea rcx,[g_kv_k_pool]
    mov [rcx + rbx*8],rax
.kv_mk_bind:
    mov r15,rax
    mov edi,ebx
    mov esi,r14d
    call st_get_layer
    mov [rax + MiniMaxLayer.kv_cache_k],r15
    inc r14d
    cmp r14d,MM_N_LAYER
    jl .kv_mk_lp

    xor r14d,r14d
.kv_mv_lp:
    mov edi,ebx
    mov rsi,r12
    mov edx,KFD_ALLOC_VRAM
    call kfd_mgpu_alloc_vram
    test rax,rax
    jz .alloc_err
    test r14d,r14d
    jnz .kv_mv_bind
    lea rcx,[g_kv_v_pool]
    mov [rcx + rbx*8],rax
.kv_mv_bind:
    mov r15,rax
    mov edi,ebx
    mov esi,r14d
    call st_get_layer
    mov [rax + MiniMaxLayer.kv_cache_v],r15
    inc r14d
    cmp r14d,MM_N_LAYER
    jl .kv_mv_lp

    xor r14d,r14d
.kv_mik_lp:
    mov edi,ebx
    mov rsi,r12
%ifdef MM_FP8_INDEX_K
    shr rsi,1
%endif
    mov edx,KFD_ALLOC_VRAM
    call kfd_mgpu_alloc_vram
    test rax,rax
    jz .alloc_err
    test r14d,r14d
    jnz .kv_mik_bind
    lea rcx,[g_kv_ik_pool]
    mov [rcx + rbx*8],rax
.kv_mik_bind:
    mov r15,rax
    mov edi,ebx
    mov esi,r14d
    call st_get_layer
    mov [rax + MiniMaxLayer.index_cache],r15
    inc r14d
    cmp r14d,MM_N_LAYER
    jl .kv_mik_lp
    jmp .kv_alloc_done
.kv_single:
%endif
%endif
    xor r14d,r14d
.kv_lp:
    mov edi,ebx
    mov esi,r14d
    call st_get_layer
    mov r15,rax
    mov edi,ebx
    mov rsi,SZ_KV_CACHE_LAYER
    mov edx,KFD_ALLOC_VRAM_PUBLIC
    call kfd_mgpu_alloc_vram
    test rax,rax
    jz .alloc_err
    mov [r15 + MiniMaxLayer.kv_cache_k],rax
    mov edi,ebx
    mov rsi,SZ_KV_CACHE_LAYER
    mov edx,KFD_ALLOC_VRAM_PUBLIC
    call kfd_mgpu_alloc_vram
    test rax,rax
    jz .alloc_err
    mov [r15 + MiniMaxLayer.kv_cache_v],rax
%ifdef MM_SPX_TP4
    mov edi,ebx
%ifdef MM_FP8_INDEX_K
    mov rsi,(SZ_KV_CACHE_LAYER >> 1)
%else
    mov rsi,SZ_KV_CACHE_LAYER
%endif
    mov edx,KFD_ALLOC_VRAM_PUBLIC
    call kfd_mgpu_alloc_vram
    test rax,rax
    jz .alloc_err
    mov [r15 + MiniMaxLayer.index_cache],rax
%endif
    inc r14d
    cmp r14d,MM_N_LAYER
    jl .kv_lp
.kv_alloc_done:

    inc ebx
    cmp ebx,N_GPUS
    jl .buf_lp
    sfence

.load_weights:
    mov rdi,[g_model_dir]
    mov esi,N_GPUS
    mov edx,MM_N_SHARDS
    call st_load_model_dir
    test rax,rax
    jns .st_ok
    lea rdi,[s_err_st]
    call write_cstr
    mov edi,1
    jmp .exit_fini
.st_ok:
%ifdef MM_DSPARK
    mov rdi,[g_model_dir]
    mov esi,N_GPUS
    call st_load_dspark_shard
    test rax,rax
    jns .st_ds_ok
    lea rdi,[s_err_st]
    call write_cstr
    mov edi,1
    jmp .exit_fini
.st_ds_ok:
%endif
    call st_print_stats
    cmp dword [g_st_dry_run],0
    je .prep_decode
    lea rdi,[s_dry_ok]
    call write_cstr
    xor edi,edi
    jmp .exit

.prep_decode:
    call record_step_ib
%ifdef MM_CHECK_ATTENTION
    call check_attention
    mov edi,eax
    jmp .exit_fini
%endif
    mov edi,[g_port]
    test edi,edi
    jz .run_decode
    mov esi,MM_MAX_SEQ
    mov edx,MM_VOCAB
    mov ecx,MM_EOS_ID
    call serve_c1
    mov edi,eax
    jmp .exit_fini
.run_decode:
    ; Prefill from position zero overwrites every KV entry read on each pass.
    mov dword [g_decode_steps],0
    lea rdi,[g_durations]
    xor eax,eax
    mov ecx,5
    rep stosq
    lea rdi,[g_prompt_ids]
    xor esi,esi
    call forward_prompt
    mov r15d,eax
    mov r14d,[g_n_prompt]

    ; Time only forward passes after the first token produced by prefill
    mov edi,CLOCK_MONOTONIC
    lea rsi,[g_ts0]
    mov eax,SYS_clock_gettime
    syscall

    xor ebx,ebx
.dec_lp:
    cmp ebx,[g_max_tokens]
    jge .dec_done
    lea rcx,[g_gen_ids]
    mov [rcx + rbx*4],r15d
    inc ebx
    cmp ebx,[g_max_tokens]
    jae .dec_done
    cmp r15d,MM_EOS_ID
    je .dec_done
    inc dword [g_decode_steps]
    mov edi,r15d
    mov esi,r14d
    call forward_one_token
    mov r15d,eax
    inc r14d
    jmp .dec_lp
.dec_done:
    mov r12d,ebx                ; generated count

    mov edi,CLOCK_MONOTONIC
    lea rsi,[g_ts1]
    mov eax,SYS_clock_gettime
    syscall

    cmp byte [g_timing],0
    je .no_times
    lea rdi,[s_times]
    call write_cstr
    xor ebx,ebx
.print_times:
    lea rdi,[s_sp]
    call write_cstr
    lea rcx,[g_durations]
    mov rdi,[rcx+rbx*8]
    call write_u64
    inc ebx
    cmp ebx,5
    jb .print_times
    lea rdi,[s_nl]
    call write_cstr
.no_times:
    ; Print generated token IDs
    lea rdi,[s_tok_pre]
    call write_cstr
    xor ebx,ebx
.pr_lp:
    cmp ebx,r12d
    jge .pr_done
    lea rdi,[s_sp]
    call write_cstr
    lea rcx,[g_gen_ids]
    mov edi,[rcx + rbx*4]
    call write_u64
    inc ebx
    jmp .pr_lp
.pr_done:
    lea rdi,[s_nl]
    call write_cstr

    ; Elapsed ns -> ms & per-token latency
    mov rax,[g_ts1]
    sub rax,[g_ts0]
    imul rax,rax,1000000000
    add rax,[g_ts1+8]
    sub rax,[g_ts0+8]
    mov r13,rax                 ; elapsed_ns

    lea rdi,[s_perf1]
    call write_cstr
    mov edi,[g_decode_steps]
    call write_u64
    lea rdi,[s_perf2]
    call write_cstr
    mov rax,r13
    xor edx,edx
    mov rcx,1000000
    div rcx
    mov rdi,rax
    call write_u64
    lea rdi,[s_perf3]
    call write_cstr
    mov rax,r13
    xor edx,edx
    mov rcx,1000
    div rcx                     ; elapsed_us
    mov ecx,[g_decode_steps]
    test ecx,ecx
    jz .zero_tok
    xor edx,edx
    div rcx
    jmp .duration_done
.zero_tok:
    xor eax,eax
.duration_done:
    mov rdi,rax
    call write_u64
    lea rdi,[s_nl]
    call write_cstr

    mov byte [g_dump_hidden],0
    dec dword [g_repeat]
    jnz .run_decode
    xor edi,edi
.exit_fini:
    push rdi
    call kfd_mgpu_fini
    pop rdi
.exit:
    mov eax,SYS_exit_group
    syscall

.code_err:
    lea rdi,[s_err_code]
    call write_cstr
    mov edi,1
    jmp .exit_fini

.alloc_err:
    lea rdi,[s_err_alloc]
    call write_cstr
    mov edi,1
    jmp .exit_fini
