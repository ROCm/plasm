; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen38_stq/qwen38_consts.inc
; Shared Constants, Pack Layout, and Runtime Context Structs for
; Qwen3.8-Flash-Next-Sushi-STQ (qwen4_exp, 2bpw PAIR1 + 2.75/4bpw SPEC1,
; gfx1201 R9700 2-hop WsEngine / --pp2 + gfx1151 Strix Halo 100% resident).
; ============================================================================

%ifndef QWEN38_CONSTS_INC
%define QWEN38_CONSTS_INC

%include "weight_stream_consts.inc"

; --- Linux x86-64 syscalls ---
%define Q38_SYS_read                0
%define Q38_SYS_write               1
%define Q38_SYS_open                2
%define Q38_SYS_close               3
%define Q38_SYS_fstat               5
%define Q38_SYS_mmap                9
%define Q38_SYS_munmap              11
%define Q38_SYS_pread64             17
%define Q38_SYS_exit                60
%define Q38_SYS_getdents64          217
%define Q38_SYS_clock_gettime       228
%define Q38_SYS_openat              257

%define Q38_O_RDONLY                0
%define Q38_O_DIRECTORY             0x10000
%define Q38_O_DIRECT                0x4000
%define Q38_PROT_READ               1
%define Q38_PROT_WRITE              2
%define Q38_MAP_PRIVATE             2
%define Q38_MAP_ANONYMOUS           0x20
%define Q38_EINTR                   4
%define Q38_CLOCK_MONOTONIC         1

; --- Qwen3.8-Flash-Next (qwen4_exp) Architecture Constants ---
%define Q38_N_LAYERS                48
%define Q38_N_GDN_LAYERS            36
%define Q38_N_ATTN_LAYERS           12
%define Q38_FULL_ATTN_INT           4           ; il % 4 == 3 -> full attention + QSA
%define Q38_HIDDEN                  2560
%define Q38_HC_COUNT                4
%define Q38_HC_DIM                  10240       ; 4 * 2560
%define Q38_HC_LR                   320
%define Q38_VOCAB                   248320
%define Q38_HEAD_CHUNKS             1940        ; 248320 / 128
%define Q38_HEAD_SCREEN_H           64
%define Q38_HEAD_W2BIT_BYTES        (((Q38_HEAD_CHUNKS * (Q38_HIDDEN / 128) * 4352) + 4095) & ~4095)

; Full Attention + QSA
%define Q38_N_Q_HEADS               24
%define Q38_N_KV_HEADS              2
%define Q38_GQA_GROUP               12          ; 24 / 2
%define Q38_HEAD_DIM                256
%define Q38_Q_GATE_DIM              12288       ; 24 * 512 (Q256 + gate256 per head)
%define Q38_Q_DIM                   6144        ; 24 * 256
%define Q38_KV_DIM                  512         ; 2 * 256
%define Q38_ROPE_DIM                64
%define Q38_IDX_Q_HEADS             4
%define Q38_IDX_KV_HEADS            1
%define Q38_IDX_HEAD_DIM            128
%define Q38_IDX_QK_DIM              640         ; 4*128 + 1*128
%define Q38_QSA_RATIO               4
%define Q38_QSA_BUDGET              2048
%define Q38_QSA_TOPK                512         ; 2048 / 4

; Gated DeltaNet (GDN)
%define Q38_GDN_HK                  16
%define Q38_GDN_HV                  48
%define Q38_GDN_GRP                 3           ; 48 / 16 (hk = hv / 3)
%define Q38_GDN_DK                  128
%define Q38_GDN_DV                  128
%define Q38_GDN_CONV_K              4
%define Q38_GDN_CONV_STATE          3           ; K - 1
%define Q38_GDN_CONV_DIM            10240       ; 2*16*128 + 48*128
%define Q38_GDN_VAL_DIM             6144        ; 48 * 128

; MoE
%define Q38_N_EXPERTS               512
%define Q38_TOPK                    10
%define Q38_MOE_INTER               640
%define Q38_SHEXP_INTER             640
%define Q38_TOTAL_EXPERT_RECS       (Q38_N_LAYERS * Q38_N_EXPERTS)  ; 24576
%define Q38_MAX_EXP_GROUPS          4           ; g0..g3

; PLE n-gram (layer_id=2 1-based -> layer_idx=1 0-based)
%define Q38_PLE_LAYER               1
%define Q38_PLE_NGRAM               3
%define Q38_PLE_HEADS_PER           8
%define Q38_PLE_N_HEADS             16
%define Q38_PLE_HEAD_DIM            160
%define Q38_PLE_DIM                 2560        ; 16 * 160
%define Q38_PLE_CONV_K              4
%define Q38_PLE_DILATION            3
%define Q38_PLE_STATE_LEN           9           ; (4 - 1) * 3
%define Q38_PLE_BITS                4
%define Q38_PLE_GS                  32
%define Q38_PLE_WCOLS               20          ; 160 * 4 / 32
%define Q38_PLE_SCOLS               5           ; 160 / 32

; Token IDs & Float Constants
%define Q38_BOS_ID                  248044      ; <|endoftext|>
%define Q38_IM_START_ID             248045      ; <|im_start|>
%define Q38_EOS_ID                  248046      ; <|im_end|>
%define Q38_RMS_EPS_F32             0x358637BD  ; 1e-6f
%define Q38_ATTN_SCALE_F32          0x3D800000  ; 1/sqrt(256) = 0.0625f
%define Q38_GDN_QSCALE_F32          0x3DB504F3  ; 1/sqrt(128) = 0.08838835f
%define Q38_PLE_INV_SQRTH_F32       0x3CA1A534  ; 1/sqrt(2560) = 0.019764235f
%define Q38_YARN_MSCALE_F32         0x3F91BE9C  ; 0.1*ln(4) + 1 = 1.1386294f
%define Q38_HC_INV_F32              0x3E800000  ; 1/4 = 0.25f

; Expert quant format enum
%define Q38_FMT_PAIR1               0
%define Q38_FMT_SPEC1               1

; Runtime limits
%define Q38_DEFAULT_MAX_SEQ         8192
%define Q38_DEFAULT_PF_CHUNK        256
%define Q38_MAX_PF_CHUNK            256
%define Q38_MAX_MOE_WORK            1024
%define Q38_KARG_SLOTS              2048
%define Q38_KARG_STRIDE             256
%define Q38_MAX_SHARDS              256
%define Q38_SHARD_PATH_MAX          512

; Error codes
%define Q38_ERR_PARAM               -1
%define Q38_ERR_OPEN                -2
%define Q38_ERR_READ                -3
%define Q38_ERR_MMAP                -4
%define Q38_ERR_PARSE               -5
%define Q38_ERR_MISSING             -6
%define Q38_ERR_KFD                 -7
%define Q38_ERR_WS                  -8
%define Q38_ERR_DISPATCH            -9
%define Q38_ERR_SEQ                 -10

; ============================================================================
; TensorRef (24 bytes) - Disk location of one safetensors tensor
; ============================================================================
struc Q38TensorRef
    .file_off:          resq 1      ; +0x00 byte offset in shard file (data_base + off0)
    .nbytes:            resq 1      ; +0x08 byte length
    .shard_idx:         resd 1      ; +0x10 index into shard table (0xFFFFFFFF = absent)
    .meta:              resd 1      ; +0x14 packed: bits 0..15 = n/gs/cols, bits 16..31 = flags/rows_lo
endstruc                            ; 24 bytes

; ============================================================================
; StqLinGpu (32 bytes) - Resident GPU pointers for one STQ SPEC1 linear
; ============================================================================
struc Q38StqLin
    .trellis_va:        resq 1      ; +0x00
    .suh_va:            resq 1      ; +0x08
    .svh_va:            resq 1      ; +0x10
    .n_rate:            resd 1      ; +0x18 64, 80, or 96
    .tile_order:        resd 1      ; +0x1C 0=pack, 1=pair_major
endstruc                            ; 32 bytes

; ============================================================================
; Q8LinGpu (32 bytes) - Resident GPU pointers for one MLX 8-bit affine linear
; ============================================================================
struc Q38Q8Lin
    .w_va:              resq 1      ; +0x00 u32[N, K/4]
    .sc_va:             resq 1      ; +0x08 bf16[N, K/gs]
    .bi_va:             resq 1      ; +0x10 bf16[N, K/gs]
    .gs:                resd 1      ; +0x18 64 or 128
    ._pad:              resd 1      ; +0x1C
endstruc                            ; 32 bytes

; ============================================================================
; HcGpu (80 bytes) - Resident GPU pointers for one Hyper-Connection block
; ============================================================================
struc Q38HcGpu
    .norm_va:           resq 1      ; +0x00 bf16[10240]
    .inject_va:         resq 1      ; +0x08 bf16[4, 10240] (0 for final mixer)
    .down:              resb Q38Q8Lin_size  ; +0x10 (10240 -> 320, gs=64)
    .up:                resb Q38Q8Lin_size  ; +0x30 (320 -> 10240, gs=64)
endstruc                            ; 80 bytes

; ============================================================================
; PleGpu (112 bytes) - Resident GPU pointers for Layer 1 PLE module
; ============================================================================
struc Q38PleGpu
    .key_proj:          resb Q38Q8Lin_size  ; +0x00 (2560 -> 10240, gs=64)
    .val_proj:          resb Q38Q8Lin_size  ; +0x20 (2560 -> 2560, gs=64)
    .conv_w_va:         resq 1      ; +0x40 bf16[10240, 4]
    .norm_conv_va:      resq 1      ; +0x48 bf16[10240]
    .norm_key_va:       resq 1      ; +0x50 bf16[10240]
    .norm_query_va:     resq 1      ; +0x58 bf16[10240]
    .present:           resd 1      ; +0x60 1 if loaded
    ._pad:              resd 1      ; +0x64
    ._pad2:             resq 1      ; +0x68
endstruc                            ; 112 bytes

; ============================================================================
; Q38LayerGpu (512 bytes) - All resident GPU pointers for one transformer layer
; ============================================================================
struc Q38LayerGpu
    .hc_attn:           resb Q38HcGpu_size      ; +0x000 (80 B)
    .hc_mlp:            resb Q38HcGpu_size      ; +0x050 (80 B)
    ; Token mixer STQ linears (4 slots for GDN or 5 for Full Attn + QSA):
    ;   GDN : lin0=in_proj_qkv, lin1=in_proj_z, lin2=out_proj
    ;   Full: lin0=q_proj, lin1=k_proj, lin2=v_proj, lin3=o_proj, lin4=idx_qk
    .lin0:              resb Q38StqLin_size     ; +0x0A0 (32 B)
    .lin1:              resb Q38StqLin_size     ; +0x0C0 (32 B)
    .lin2:              resb Q38StqLin_size     ; +0x0E0 (32 B)
    .lin3:              resb Q38StqLin_size     ; +0x100 (32 B)
    .lin4:              resb Q38StqLin_size     ; +0x120 (32 B)
    ; GDN MLX-Q8 linears (in_proj_a, in_proj_b, gs=128)
    .gdn_a:             resb Q38Q8Lin_size      ; +0x140 (32 B)
    .gdn_b:             resb Q38Q8Lin_size      ; +0x160 (32 B)
    ; Shared expert STQ linears
    .sh_gate:           resb Q38StqLin_size     ; +0x180 (32 B)
    .sh_up:             resb Q38StqLin_size     ; +0x1A0 (32 B)
    .sh_down:           resb Q38StqLin_size     ; +0x1C0 (32 B)
    ; Small BF16/F32 tensors
    ;   GDN : p0=conv1d_w(bf16[10240,4]), p1=neg_exp_a(f32[48]), p2=dt_bias(bf16[48]), p3=norm_w(bf16[128])
    ;   Full: p0=q_norm(bf16[256]), p1=k_norm(bf16[256]), p2=idx_q_norm(bf16[128]), p3=idx_k_norm(bf16[128])
    .p0_va:             resq 1                  ; +0x1E0
    .p1_va:             resq 1                  ; +0x1E8
    .p2_va:             resq 1                  ; +0x1F0
    .p3_va:             resq 1                  ; +0x1F8
    .router_w_va:       resq 1                  ; +0x200 bf16[512, 2560]
    .sh_gate_w_va:      resq 1                  ; +0x208 bf16[2560]
    ; Routed expert scale tables (resident GPU VAs: contiguous [512, dim] fp16)
    .exp_g_suh_va:      resq 1                  ; +0x210 fp16[512, 2560]
    .exp_g_svh_va:      resq 1                  ; +0x218 fp16[512, 640]
    .exp_u_suh_va:      resq 1                  ; +0x220 fp16[512, 2560]
    .exp_u_svh_va:      resq 1                  ; +0x228 fp16[512, 640]
    .exp_d_suh_va:      resq 1                  ; +0x230 fp16[512, 640]
    .exp_d_svh_va:      resq 1                  ; +0x238 fp16[512, 2560]
    ; Metadata
    .is_full_attn:      resd 1                  ; +0x240 1 if il%4==3
    .state_idx:         resd 1                  ; +0x244 GDN idx (0..35) or Attn idx (0..11)
    .exp_fmt:           resd 1                  ; +0x248 Q38_FMT_PAIR1 or Q38_FMT_SPEC1
    .exp_tile_order:    resd 1                  ; +0x24C 0=pack, 1=pair_major
    .exp_win_flags:     resd 1                  ; +0x250 bits 2:1 for PAIR1 / 0 for SPEC1
    .device_id:         resd 1                  ; +0x254 0 or 1 (--pp2)
    ._pad:              resb 40                 ; pad to 640 bytes (0x280)
endstruc                                        ; 640 bytes

; ============================================================================
; Q38MtpGpu (640 bytes) - Resident GPU weights for MTP-1 head (optional)
; ============================================================================
struc Q38MtpGpu
    .present:           resd 1                  ; +0x000
    .exp_n_rate:        resd 1                  ; +0x004 64 (SPEC1-w15)
    .pre_norm_emb_va:   resq 1                  ; +0x008 bf16[2560]
    .pre_norm_hid_va:   resq 1                  ; +0x010 bf16[10240]
    .fc_emb:            resb Q38Q8Lin_size      ; +0x018 (2560 -> 2560, gs=64)
    .fc_hid:            resb Q38Q8Lin_size      ; +0x038 (2560 -> 2560, gs=64)
    .hc_attn:           resb Q38HcGpu_size      ; +0x058 (80 B)
    .hc_mlp:            resb Q38HcGpu_size      ; +0x0A8 (80 B)
    .mixer:             resb Q38HcGpu_size      ; +0x0F8 (80 B)
    ; MTP layer 0 full attn + QSA (all MLX Q8 affine)
    .q_proj:            resb Q38Q8Lin_size      ; +0x148 (2560 -> 12288)
    .k_proj:            resb Q38Q8Lin_size      ; +0x168 (2560 -> 512)
    .v_proj:            resb Q38Q8Lin_size      ; +0x188 (2560 -> 512)
    .o_proj:            resb Q38Q8Lin_size      ; +0x1A8 (6144 -> 2560)
    .idx_qk:            resb Q38Q8Lin_size      ; +0x1C8 (2560 -> 640)
    .q_norm_va:         resq 1                  ; +0x1E8 bf16[256]
    .k_norm_va:         resq 1                  ; +0x1F0 bf16[256]
    .idx_q_norm_va:     resq 1                  ; +0x1F8 bf16[128]
    .idx_k_norm_va:     resq 1                  ; +0x200 bf16[128]
    ; MTP layer 0 MoE (shared MLX Q8 + routed STQ SPEC1 n=64 resident)
    .router_w_va:       resq 1                  ; +0x208 bf16[512, 2560]
    .sh_gate_w_va:      resq 1                  ; +0x210 bf16[2560]
    .sh_gate:           resb Q38Q8Lin_size      ; +0x218
    .sh_up:             resb Q38Q8Lin_size      ; +0x238
    .sh_down:           resb Q38Q8Lin_size      ; +0x258
    .exp_g_trellis_va:  resq 1                  ; +0x278 [512, 160, 40, 64] u16
    .exp_u_trellis_va:  resq 1                  ; +0x280
    .exp_d_trellis_va:  resq 1                  ; +0x288
    .exp_g_suh_va:      resq 1                  ; +0x290
    .exp_g_svh_va:      resq 1                  ; +0x298
    .exp_u_suh_va:      resq 1                  ; +0x2A0
    .exp_u_svh_va:      resq 1                  ; +0x2A8
    .exp_d_suh_va:      resq 1                  ; +0x2B0
    .exp_d_svh_va:      resq 1                  ; +0x2B8
    .exp_tile_bytes_g:  resq 1                  ; +0x2C0 bytes per expert gate/up trellis
    .exp_tile_bytes_d:  resq 1                  ; +0x2C8 bytes per expert down trellis
endstruc                                        ; 0x2D0 = 720 bytes

; ============================================================================
; Q38ExpMeta (16 bytes) - Per-(layer, expert) rate & intra-slot offsets
; ============================================================================
struc Q38ExpMeta
    .gate_n:            resw 1                  ; +0x00 even rate n (e.g. 32, 40, 64, 80)
    .up_n:              resw 1                  ; +0x02
    .dn_n:              resw 1                  ; +0x04
    .flags:             resw 1                  ; +0x06 bit0=SPEC1, bit1=pair_major
    .up_dst_off:        resd 1                  ; +0x08 offset of up trellis inside Ws slot
    .dn_dst_off:        resd 1                  ; +0x0C offset of down trellis inside Ws slot
endstruc                                        ; 16 bytes

; ============================================================================
; Q38PleTable (256 bytes) - Host-side ngram_table.bin reader & RowCache
; ============================================================================
struc Q38PleTable
    .fd:                resd 1                  ; +0x00 open fd for ngram_table.bin (-1 if off)
    .present:           resd 1                  ; +0x04
    .rows:              resq 1                  ; +0x08 320,001,536
    .w_off:             resq 1                  ; +0x10 file byte offset of weight U32[R, 20]
    .s_off:             resq 1                  ; +0x18 file byte offset of scales BF16[R, 5]
    .b_off:             resq 1                  ; +0x20 file byte offset of biases BF16[R, 5]
    .multipliers:       resq 3                  ; +0x28 [3] i64 SplitMix64 multipliers
    .vocab:             resq 16                 ; +0x40 [16] i64 head vocab sizes
    .offsets:           resq 16                 ; +0xC0 [16] i64 head row offsets
    .cache_keys:        resq 1                  ; +0x140 host mmap u64[cache_cap]
    .cache_vals:        resq 1                  ; +0x148 host mmap f32[cache_cap * 160]
    .cache_mask:        resq 1                  ; +0x150 cache_cap - 1 (power of 2)
    .cache_bytes:       resq 1                  ; +0x158
    .hits:              resq 1                  ; +0x160
    .misses:            resq 1                  ; +0x168
    .eos_id:            resd 1                  ; +0x170 248044
    .uring_fd:          resd 1                  ; +0x174 io_uring fd (-1 if disabled)
    .uring_sq_ring:     resq 1                  ; +0x178
    .uring_sq_ring_sz:  resq 1                  ; +0x180
    .uring_cq_ring:     resq 1                  ; +0x188
    .uring_cq_ring_sz:  resq 1                  ; +0x190
    .uring_sqes:        resq 1                  ; +0x198
    .uring_sqes_sz:     resq 1                  ; +0x1A0
    .uring_sq_head:     resq 1                  ; +0x1A8
    .uring_sq_tail:     resq 1                  ; +0x1B0
    .uring_sq_array:    resq 1                  ; +0x1B8
    .uring_cq_head:     resq 1                  ; +0x1C0
    .uring_cq_tail:     resq 1                  ; +0x1C8
    .uring_cqes:        resq 1                  ; +0x1D0
    .uring_sq_mask:     resd 1                  ; +0x1D8
    .uring_cq_mask:     resd 1                  ; +0x1DC
    .batch_buf:         resq 1                  ; +0x1E0 mmap scratch for batched io_uring reads
    .batch_buf_sz:      resq 1                  ; +0x1E8
endstruc                                        ; 0x1F0 = 496 bytes

; ============================================================================
; Q38InitCfg (128 bytes) - Engine configuration passed to q38_ctx_init
; ============================================================================
struc Q38InitCfg
    .pack_dir:          resq 1                  ; +0x00 NUL-terminated pack dir
    .ws_mode:           resd 1                  ; +0x08 0=auto, 1=RAM->VRAM, 2=SSD->RAM->VRAM, 3=SSD->UNIFIED
    .is_unified:        resd 1                  ; +0x0C 1=gfx1151 APU, 0=gfx1201 discrete
    .pool_a_bytes:      resq 1                  ; +0x10 VRAM cache budget (0=auto)
    .pool_b_bytes:      resq 1                  ; +0x18 RAM/GTT staging budget (0=auto)
    .promote_thresh:    resd 1                  ; +0x20 LFU threshold (default 2)
    .use_odirect:       resd 1                  ; +0x24 1=O_DIRECT, 0=buffered
    .max_seq:           resd 1                  ; +0x28 max context (default 8192)
    .no_ple:            resd 1                  ; +0x2C 1=disable PLE
    .no_mtp:            resd 1                  ; +0x30 1=disable MTP-1
    .no_head_screen:    resd 1                  ; +0x34 1=disable 2-bit head screen
    .pf_chunk:          resd 1                  ; +0x38 prefill chunk size (default 64)
    .debug_stats:       resd 1                  ; +0x3C 1=print per-layer norms + top-5
    .smoke_layers:      resd 1                  ; +0x40 0=all 48, >0=first N layers
    .pp2:               resd 1                  ; +0x44 1=2-GPU pipeline split at layer 24
    .split_layer:       resd 1                  ; +0x48 default 24
    .ple_cache_rows:    resd 1                  ; +0x4C power of 2 (default 65536)
    .force_stream:      resd 1                  ; +0x50 1=force WsEngine even if resident fits
    .mtp_depth:         resd 1                  ; +0x54 speculative MTP verify depth (0=off, 1..3)
    ._pad:              resb 40
endstruc                                        ; 128 bytes

; ============================================================================
; Q38Weights - Loaded weights + streaming engine state
; ============================================================================
struc Q38Weights
    .embed:             resb Q38Q8Lin_size      ; embed_tokens (248320 x 2560, gs=64)
    .final_mixer:       resb Q38HcGpu_size      ; hyper_connection_mixer (no inject)
    .lm_head:           resb Q38StqLin_size     ; lm_head STQ SPEC1 (n=80 or 96)
    .ple:               resb Q38PleGpu_size     ; layer 1 PLE weights
    .mtp:               resb Q38MtpGpu_size     ; optional MTP-1 head
    .layers:            resb (Q38_N_LAYERS * Q38LayerGpu_size)

    ; Expert residency / WsEngine state
    .resident_experts:  resd 1                  ; 1 if all routed experts resident in GPU memory
    .ws_active:         resd 1                  ; 1 if WsEngine active (2-hop streaming)
    .ws_mode:           resd 1
    .n_layer_fds:       resd 1                  ; number of open layer-*.safetensors fds
    .max_slot_bytes:    resq 1                  ; 4096-aligned WsEngine slot size
    .total_exp_bytes:   resq 1                  ; exact sum of all routed expert trellis bytes
    .resident_gpu_bytes:resq 1                  ; total resident GPU bytes allocated
    .exp_meta_ptr:      resq 1                  ; host mmap Q38ExpMeta[48 * 512]
    .exp_res_va_ptr:    resq 1                  ; host mmap u64[48 * 512] (resident base VA, or 0)
    .ws_ptr:            resq 1                  ; host mmap WsEngine struct + metadata
    .ws_meta_bytes:     resq 1
    .ws_descs_ptr:      resq 1                  ; host mmap WsRecDesc[24576]
    .ws_pool_a_va:      resq 1
    .ws_pool_b_va:      resq 1
    .ws_pool_a_bytes:   resq 1
    .ws_pool_b_bytes:   resq 1
    .layer_fds:         resd Q38_N_LAYERS       ; open fds for layer-0..47.safetensors
    .ple_table:         resb Q38PleTable_size   ; host ngram_table.bin reader
endstruc

%endif
