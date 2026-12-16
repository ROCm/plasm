; Embedded 4096-byte-aligned multi-sequence paged kernel table (34 slots = 136 KiB).
; Uploaded into VRAM per GPU only when --max-concurrency > 1.
bits 64
default rel

%define T4_KSLOT_SIZE 4096
%define T4_KSLOT_COUNT 34

global g_t4_kcode_blob
global g_t4_kcode_bytes

section .rodata
align 4096
g_t4_kcode_blob:
%macro T4_BIN 2
    times ((%1)*T4_KSLOT_SIZE - ($-g_t4_kcode_blob)) db 0
    incbin %2
%endmacro
    T4_BIN 0,  "t4/k_embed_bf16_t4.bin"
    T4_BIN 1,  "t4/k_rmsnorm_gemma_t4.bin"
    T4_BIN 2,  "t4/k_gemm_mxfp8_linear_t4.bin"
    T4_BIN 3,  "t4/k_gemm_mxfp8_gate_t4.bin"
    T4_BIN 4,  "t4/k_gemm_mxfp8_linear_packed_t4.bin"
    T4_BIN 5,  "t4/k_gemm_mxfp8_gate_packed_t4.bin"
    T4_BIN 6,  "t4/k_gemv_f32_t4.bin"
    T4_BIN 7,  "t4/k_router_topk4_t4.bin"
    T4_BIN 8,  "large/k_moe_group_chunk.bin"
    T4_BIN 9,  "large/k_moe_w4a16.bin"
    T4_BIN 10, "large/k_moe_w4a16_dn.bin"
    T4_BIN 11, "t4/k_lamport_ar_8gpu_res_t4.bin"
    T4_BIN 12, "t4/k_head_bf16_t4.bin"
    T4_BIN 13, "k_argmax_f32.bin"
    T4_BIN 14, "t4/k_qk_norm_rope_kv_t4.bin"
    T4_BIN 15, "t4/k_index_score_t4.bin"
    T4_BIN 16, "t4/k_index_topk_chunk.bin"
    T4_BIN 17, "t4/k_gqa_heads.bin"
    T4_BIN 18, "t4/k_gqa_merge_chunk.bin"
    T4_BIN 19, "t4/k_aux_capture_t4.bin"
    T4_BIN 20, "t4/k_kv_cow_copy.bin"
%ifdef MM_DSPARK
    T4_BIN 21, "t4/k_dspark_fc_bf16_t4.bin"
%endif
    T4_BIN 22, "t4/k_dspark_rope_ring_t4.bin"
    T4_BIN 23, "t4/k_dspark_attn_4096_t4.bin"
    T4_BIN 24, "t4/k_dspark_attn_merge_t4.bin"
%ifdef MM_DSPARK
    T4_BIN 25, "t4/k_dspark_markov_conf_t4.bin"
%endif
    T4_BIN 26, "large/k_moe_fold.bin"
    T4_BIN 27, "t4/k_lamport_ar_8gpu_res_unfused_t4.bin"
%ifdef MM_TP_EXPERTS
    T4_BIN 28, "k_moe_group8.bin"
    T4_BIN 29, "k_moe_w4a16.bin"
    T4_BIN 30, "k_moe_w4a16_dn.bin"
    T4_BIN 31, "k_moe_fold.bin"
%endif
    T4_BIN 32, "t4/k_gemm_mxfp8_linear8_t4.bin"
    T4_BIN 33, "t4/k_gemm_mxfp8_gate8_t4.bin"
    times (T4_KSLOT_COUNT*T4_KSLOT_SIZE - ($-g_t4_kcode_blob)) db 0

align 8
g_t4_kcode_bytes:
    dq (T4_KSLOT_COUNT * T4_KSLOT_SIZE)
