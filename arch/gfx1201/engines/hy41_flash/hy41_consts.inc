; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/hy41_flash/hy41_consts.inc
; Hy4.1-Flash STQ Streaming Engine Constants & Struct Definitions.
;
; Targets beamster/Hy4.1-Flash-Sushi-STQ-2.25bpw (SPEC1 n=80 trunk, PAIR1
; n in {32,36,40} routed) and 4bpw (SPEC1 n=96 trunk, PAIR1 n=64 routed)
; on gfx1201 (1x/2x R9700) and gfx1151 (Strix Halo). ABI: SysV, zero libc.
; ============================================================================

%ifndef HY41_CONSTS_INC
%define HY41_CONSTS_INC

%include "weight_stream_consts.inc"

; --- Linux x86-64 syscall numbers ---
%define HY41_SYS_read               0
%define HY41_SYS_write              1
%define HY41_SYS_open               2
%define HY41_SYS_close              3
%define HY41_SYS_fstat              5
%define HY41_SYS_mmap               9
%define HY41_SYS_munmap             11
%define HY41_SYS_pread64            17
%define HY41_SYS_clock_gettime      228
%define HY41_SYS_exit_group         231
%define HY41_SYS_io_uring_setup     425
%define HY41_SYS_io_uring_enter     426

%define HY41_CLOCK_MONOTONIC        1
%define HY41_O_RDONLY               0
%define HY41_O_DIRECT               0x4000
%define HY41_PROT_READ              1
%define HY41_PROT_WRITE             2
%define HY41_MAP_SHARED             1
%define HY41_MAP_PRIVATE            2
%define HY41_MAP_ANONYMOUS          0x20
%define HY41_MAP_POPULATE           0x8000
%define HY41_EINTR                  4
%define HY41_IORING_OP_READ         22
%define HY41_IOSQE_ASYNC            0x10
%define HY41_IORING_ENTER_GETEVENTS 1
%define HY41_IORING_OFF_SQ_RING     0
%define HY41_IORING_OFF_CQ_RING     0x8000000
%define HY41_IORING_OFF_SQES        0x10000000
%define HY41_ENGRAM_URING_ENTRIES   128
%define HY41_ENGRAM_URING_BATCH     64
%define HY41_PAGE_SIZE              4096
%define HY41_PAGE_MASK              4095
%define HY41_STAT_SIZE_OFF          48

; --- Hy4.1-Flash Architecture Dimensions ---
%define HY41_N_LAYERS               42
%define HY41_N_MOE_LAYERS           41          ; layers 1..41 (layer 0 is dense)
%define HY41_HIDDEN                 3072
%define HY41_HC_STREAMS             4
%define HY41_HC_DIM                 12288       ; 4 * 3072
%define HY41_VOCAB                  120832
%define HY41_HEAD_CHUNKS            944         ; 120832 / 128
%define HY41_DENSE_INTER            13824       ; layer 0 FFN
%define HY41_LAT_DIM                1536        ; routed_expert_hidden_size
%define HY41_MOE_INTER              1536        ; moe_intermediate_size & shared_experts
%define HY41_N_EXPERTS              512
%define HY41_TOP_K                  16
%define HY41_TOTAL_RECS             20992       ; 41 * 512

; --- Hybrid Gated MLA & Compressed Indexer ---
%define HY41_Q_LORA                 1024
%define HY41_KV_LORA                512
%define HY41_QK_NOPE                192
%define HY41_QK_ROPE                64
%define HY41_QK_DIM                 256
%define HY41_V_DIM                  256
%define HY41_KVB_HEAD_ROWS          448         ; 192 + 256
%define HY41_SPARSE_HEADS           32
%define HY41_SWA_HEADS              64
%define HY41_SWA_WIN                512
%define HY41_SWA_RING               1024        ; 2x window so spec rollback never overwrites live slots
%define HY41_N_SPARSE_LAYERS        12          ; 0,1,5,9,13,17,21,25,29,33,37,41
%define HY41_N_SWA_LAYERS           30
%define HY41_SPARSE_MASK            0x0000022222222223
%define HY41_IDX_HEADS              16
%define HY41_IDX_DIM                128
%define HY41_IDX_RATIO              4
%define HY41_IDX_GROUP_TOPK         512         ; 511 + own group = 2048 tokens

; --- DFly2.1 5-Layer Speculative Drafter ---
%define HY41_DFLY_LAYERS            5
%define HY41_DFLY_DRAFT             7           ; max drafted tokens (block_size = 8)
%define HY41_DFLY_DEFAULT_DRAFT     3           ; default draft depth (sweet spot on 512-expert MoE)
%define HY41_DFLY_BLOCK             8           ; 1 bonus + 7 drafted
%define HY41_DFLY_MASK_ID           120009
%define HY41_DFLY_INTER             9216
%define HY41_DFLY_LC_INTER          3072
%define HY41_DFLY_LC_RANK           128
%define HY41_DFLY_PICKS_N           514         ; 512 target groups + up to 2 draft groups
%define HY41_SPEC1_N64_MULT         0x3FED4CEF
%define HY41_SPEC1_N64_MASK         0x8FF08FF0

; --- Engram (4 modules at 0-based layers 1, 11, 21, 31; 1-based hash_ids 2, 12, 22, 32) ---
%define HY41_ENGRAM_N_MODULES       4
%define HY41_ENGRAM_MASK            0x0000000080200802
%define HY41_ENGRAM_COLS            16          ; 8 x 2-gram + 8 x 3-gram
%define HY41_ENGRAM_N_HEAD_NGRAM    8
%define HY41_ENGRAM_MAX_NGRAM       3
%define HY41_ENGRAM_HEAD_DIM        96
%define HY41_ENGRAM_U_DIM           1536        ; 16 * 96
%define HY41_ENGRAM_ROW_BYTES       98          ; sym_i8_row: 96 i8 + 2B LE f16
%define HY41_ENGRAM_PAD_ID          120002
%define HY41_ENGRAM_LOOKUP_LEN      120818
%define HY41_ENGRAM_DEAD_ID         0xFFFFFFFF
%define HY41_ENGRAM_CACHE_WAYS      8
%define HY41_ENGRAM_CACHE_EMPTY     0xFFFFFFFF
%define HY41_ENGRAM_AGE_TICK_MASK   0x00FFFFFF

; --- STQ Routed Expert Tile Geometry (K=1536, N=1536 -> IT=96, OT=96, OT/2=48) ---
%define HY41_MAX_RATE_GROUPS        8
%define HY41_MOE_OT_HALF            48          ; 1536 / 16 / 2
%define HY41_MOE_IT                 96          ; 1536 / 16
%define HY41_TRELLIS_BYTES_PER_N    18432       ; 48 * 96 * 2 * 2 B
%define HY41_SUH_MOE_BYTES          3072        ; 1536 * 2 (F16)
%define HY41_SVH_MOE_BYTES          3072        ; 1536 * 2 (F16)

; --- FP32 bit constants ---
%define HY41_SWIGLU_LIMIT_F32       0x41200000  ; 10.0f
%define HY41_ROUTED_SCALE_F32       0x407FDF3B  ; 3.998f
%define HY41_SPEC1_N80_MULT         0x8000387B
%define HY41_SPEC1_N80_MASK         0x8FE08FF7
%define HY41_SPEC1_N96_MULT         0xD0003751
%define HY41_SPEC1_N96_MASK         0x8FF98FFF
%define HY41_SPEC1_WIN_MASK         0x00007FFF

; --- Dtype Enum ---
%define HY41_DT_UNKNOWN             0
%define HY41_DT_U8                  1
%define HY41_DT_I8                  2
%define HY41_DT_U16                 3
%define HY41_DT_I32                 4
%define HY41_DT_U32                 5
%define HY41_DT_F16                 6
%define HY41_DT_BF16                7
%define HY41_DT_F32                 8

; --- Tile Order ---
%define HY41_TILE_PACK              0
%define HY41_TILE_PAIR_MAJOR        1

; --- Error Codes ---
%define HY41_ERR_OPEN               -1
%define HY41_ERR_READ               -2
%define HY41_ERR_HEADER             -3
%define HY41_ERR_JSON               -4
%define HY41_ERR_GEOMETRY           -5
%define HY41_ERR_MMAP               -6
%define HY41_ERR_PARAM              -7
%define HY41_ERR_KFD                -8
%define HY41_ERR_WS                 -9
%define HY41_ERR_ENGRAM             -10
%define HY41_ERR_SEQ                -11

; ============================================================================
; Hy41DenseRef (40 bytes) - dense / norm / affine / bias / indexer / engram tensor
; ============================================================================
struc Hy41DenseRef
    .gpu_va:            resq 1      ; +0x00 GPU VA (0 before upload)
    .file_off:          resq 1      ; +0x08 absolute file offset
    .byte_len:          resq 1      ; +0x10 byte length
    .dim0:              resd 1      ; +0x18 shape[0]
    .dim1:              resd 1      ; +0x1C shape[1]
    .file_idx:          resw 1      ; +0x20 shard file index
    .dtype:             resb 1      ; +0x22 HY41_DT_*
    .present:           resb 1      ; +0x23 1 if present
    ._pad:              resd 1      ; +0x24
endstruc                            ; 40 bytes

; ============================================================================
; Hy41StqLin (80 bytes) - resident SPEC1 trellis linear (trunk, embed, lm_head)
; ============================================================================
struc Hy41StqLin
    .trellis_off:       resq 1      ; +0x00 file offset of trellis
    .suh_off:           resq 1      ; +0x08 file offset of suh
    .svh_off:           resq 1      ; +0x10 file offset of svh
    .trellis_va:        resq 1      ; +0x18 GPU VA of trellis
    .suh_va:            resq 1      ; +0x20 GPU VA of suh
    .svh_va:            resq 1      ; +0x28 GPU VA of svh
    .trellis_bytes:     resq 1      ; +0x30 byte length of trellis
    .suh_bytes:         resd 1      ; +0x38 byte length of suh
    .svh_bytes:         resd 1      ; +0x3C byte length of svh
    .in_dim:            resd 1      ; +0x40 K
    .out_dim:           resd 1      ; +0x44 N
    .rate_n:            resw 1      ; +0x48 80 (2.25bpw) or 96 (4bpw)
    .tile_order:        resw 1      ; +0x4A 0=pack, 1=pair_major
    .file_idx:          resw 1      ; +0x4C shard index
    .present:           resb 1      ; +0x4E bit0=tr, bit1=suh, bit2=svh
    ._pad:              resb 1      ; +0x4F
endstruc                            ; 80 bytes

; ============================================================================
; Hy41RateGroup (256 bytes) - one PAIR1 pair_major rate group gN of layer 1..41
; ============================================================================
struc Hy41RateGroup
    .expert_start:      resw 1      ; +0x00 first expert index [0..511]
    .expert_count:      resw 1      ; +0x02 E_g
    .n_gate:            resw 1      ; +0x04 halfwords/tile for gate_proj
    .n_up:              resw 1      ; +0x06 halfwords/tile for up_proj
    .n_dn:              resw 1      ; +0x08 halfwords/tile for down_proj
    .flags:             resw 1      ; +0x0A bitmask of 9 tensors (0x01FF complete)
    .file_idx:          resw 1      ; +0x0C shard index
    ._pad0:             resw 1      ; +0x0E
    .gate_tr_off:       resq 1      ; +0x10
    .up_tr_off:         resq 1      ; +0x18
    .dn_tr_off:         resq 1      ; +0x20
    .gate_tr_len:       resq 1      ; +0x28
    .up_tr_len:         resq 1      ; +0x30
    .dn_tr_len:         resq 1      ; +0x38
    .gate_suh_off:      resq 1      ; +0x40
    .gate_svh_off:      resq 1      ; +0x48
    .up_suh_off:        resq 1      ; +0x50
    .up_svh_off:        resq 1      ; +0x58
    .dn_suh_off:        resq 1      ; +0x60
    .dn_svh_off:        resq 1      ; +0x68
    .gate_suh_va:       resq 1      ; +0x70 resident GPU VA
    .gate_svh_va:       resq 1      ; +0x78
    .up_suh_va:         resq 1      ; +0x80
    .up_svh_va:         resq 1      ; +0x88
    .dn_suh_va:         resq 1      ; +0x90
    .dn_svh_va:         resq 1      ; +0x98
    .gate_rec_bytes:    resd 1      ; +0xA0 per-expert gate trellis bytes
    .up_rec_bytes:      resd 1      ; +0xA4 per-expert up trellis bytes
    .dn_rec_bytes:      resd 1      ; +0xA8 per-expert down trellis bytes
    .up_dst_off:        resd 1      ; +0xAC up offset inside WsEngine slot
    .dn_dst_off:        resd 1      ; +0xB0 down offset inside WsEngine slot
    .total_rec_bytes:   resd 1      ; +0xB4 total bytes inside WsEngine slot
    ._pad1:             resb 72     ; +0xB8..+0xFF
endstruc                            ; 256 bytes

; ============================================================================
; Hy41EngramLayerW - resident gate weights for one Engram module (L1/11/21/31)
; ============================================================================
struc Hy41EngramLayerW
    .head_norms:        resb (16 * Hy41DenseRef_size)  ; 16 x [96] bf16
    .key_w:             resb (4 * Hy41DenseRef_size)   ; 4 x [3072, 1536] bf16
    .key_b:             resb (4 * Hy41DenseRef_size)   ; 4 x [3072] bf16
    .norm_key:          resb (4 * Hy41DenseRef_size)   ; 4 x [3072] bf16
    .norm_query:        resb (4 * Hy41DenseRef_size)   ; 4 x [3072] bf16
    .scales:            resb (4 * Hy41DenseRef_size)   ; 4 x [3072] bf16
    .value_w:           resb Hy41DenseRef_size         ; [3072, 1536] bf16
    .value_b:           resb Hy41DenseRef_size         ; [3072] bf16
    .gamma:             resb Hy41DenseRef_size         ; [3072] bf16
    .lookup_table:      resb Hy41DenseRef_size         ; [120818] i32 (in trunk shard)
    ; Contiguous packed GPU VAs (set by loader so kernel takes 1 base ptr per array.)
    .head_norms_va:     resq 1                         ; bf16[16, 96]
    .norm_key_va:       resq 1                         ; bf16[4, 3072]
    .norm_query_va:     resq 1                         ; bf16[4, 3072]
    .scales_va:         resq 1                         ; bf16[4, 3072]
    ; SSD shard metadata (engram-layer-XX.safetensors)
    .emb_file_off:      resq 1
    .emb_byte_len:      resq 1
    .emb_rows:          resq 1
    .present:           resd 1
    ._pad:              resd 1
endstruc

; ============================================================================
; Hy41Layer - Complete descriptor for one Hy4.1-Flash layer (0..41)
; ============================================================================
struc Hy41Layer
    .layer_idx:         resd 1
    .is_sparse:         resd 1      ; 1 = DSA 32-head sparse, 0 = SWA-512 64-head
    .sparse_slot:       resd 1      ; 0..11 if sparse, else -1
    .swa_slot:          resd 1      ; 0..29 if SWA, else -1
    .engram_slot:       resd 1      ; 0..3 if L in {1,11,21,31}, else -1
    .n_heads:           resd 1      ; 32 or 64
    .log2_heads:        resd 1      ; 5 or 6
    .n_rate_groups:     resd 1

    ; 4-stream iHC sublayer weights (attn & mlp)
    .hc_attn_fn:        resb Hy41DenseRef_size      ; F32 [8, 12288]
    .hc_attn_base:      resb Hy41DenseRef_size      ; F32 [8]
    .hc_attn_scale:     resb Hy41DenseRef_size      ; F32 [2]
    .hc_mlp_fn:         resb Hy41DenseRef_size      ; F32 [8, 12288]
    .hc_mlp_base:       resb Hy41DenseRef_size      ; F32 [8]
    .hc_mlp_scale:      resb Hy41DenseRef_size      ; F32 [2]

    ; Norms
    .input_norm:        resb Hy41DenseRef_size      ; BF16 [3072]
    .post_attn_norm:    resb Hy41DenseRef_size      ; BF16 [3072]
    .q_a_norm:          resb Hy41DenseRef_size      ; BF16 [1024]
    .kv_a_norm:         resb Hy41DenseRef_size      ; BF16 [512]
    .post_proj_norm:    resb Hy41DenseRef_size      ; BF16 [3072]
    .sink_param:        resb Hy41DenseRef_size      ; F32 [H]

    ; Hybrid Gated MLA linears
    .q_a_proj:          resb Hy41StqLin_size        ; SPEC1 3072 -> 1024
    .q_b_proj:          resb Hy41StqLin_size        ; SPEC1 1024 -> H*256
    .kv_a_proj:         resb Hy41DenseRef_size      ; BF16 [576, 3072]
    .kv_b_proj:         resb Hy41StqLin_size        ; SPEC1 512 -> H*448 (decoded to kv_b_bf16_va.)
    .linear_gate:       resb Hy41StqLin_size        ; SPEC1 3072 -> H*256
    .o_proj:            resb Hy41StqLin_size        ; SPEC1 H*256 -> 3072
    .kv_b_bf16_va:      resq 1                      ; Decoded BF16 [H*448, 512] GPU VA

    ; Compressed Indexer (sparse layers only)
    .idx_query:         resb Hy41DenseRef_size      ; BF16 [2048, 1024]
    .idx_tok_key:       resb Hy41DenseRef_size      ; BF16 [128, 3072]
    .idx_tok_key_norm:  resb Hy41DenseRef_size      ; BF16 [128]
    .idx_hw:            resb Hy41DenseRef_size      ; BF16 [16, 3072]
    .idx_key_val:       resb Hy41DenseRef_size      ; F32 [128, 128]
    .idx_key_gate:      resb Hy41DenseRef_size      ; F32 [128, 128]
    .idx_ape:           resb Hy41DenseRef_size      ; F32 [4, 128]
    .idx_key_norm:      resb Hy41DenseRef_size      ; F32 [128]

    ; FFN: Layer 0 dense OR Layers 1..41 Latent MoE
    .dense_gate:        resb Hy41StqLin_size        ; L0 SPEC1 3072 -> 13824
    .dense_up:          resb Hy41StqLin_size        ; L0 SPEC1 3072 -> 13824
    .dense_down:        resb Hy41StqLin_size        ; L0 SPEC1 13824 -> 3072
    .post_fc2_norm:     resb Hy41DenseRef_size      ; L0 BF16 [3072]

    .router_gate:       resb Hy41DenseRef_size      ; L1..41 BF16 [512, 3072]
    .router_bias:       resb Hy41DenseRef_size      ; L1..41 F32 [512]
    .lat_down:          resb Hy41StqLin_size        ; L1..41 SPEC1 3072 -> 1536
    .lat_up:            resb Hy41StqLin_size        ; L1..41 SPEC1 1536 -> 3072
    .shared_gate:       resb Hy41StqLin_size        ; L1..41 SPEC1 3072 -> 1536
    .shared_up:         resb Hy41StqLin_size        ; L1..41 SPEC1 3072 -> 1536
    .shared_down:       resb Hy41StqLin_size        ; L1..41 SPEC1 1536 -> 3072
    .combine_norm:      resb Hy41DenseRef_size      ; L1..41 BF16 [3072]

    ; Routed PAIR1 rate groups (L1..41)
    .rate_groups:       resb (HY41_MAX_RATE_GROUPS * Hy41RateGroup_size)
endstruc

; ============================================================================
; Hy41DflyLayer - One DFly2.1 draft layer (0..4, SPEC1 n=64, 32-head GatedMLA)
; ============================================================================
struc Hy41DflyLayer
    .target_layer:      resd 1      ; target KV/indexer layer: 25, 29, 33, 37, 41
    ._pad0:             resd 1
    .input_norm:        resb Hy41DenseRef_size      ; BF16 [3072]
    .post_attn_norm:    resb Hy41DenseRef_size      ; BF16 [3072]
    .q_a_norm:          resb Hy41DenseRef_size      ; BF16 [1024]
    .kv_a_norm:         resb Hy41DenseRef_size      ; BF16 [512]
    .post_proj_norm:    resb Hy41DenseRef_size      ; BF16 [3072]
    .sink_param:        resb Hy41DenseRef_size      ; BF16 [32] (converted to F32 on load)
    .sink_f32_va:       resq 1                      ; F32 [32] GPU VA
    .kv_a_proj:         resb Hy41DenseRef_size      ; BF16 [576, 3072]
    .q_a_proj:          resb Hy41StqLin_size        ; SPEC1 n=64 3072 -> 1024
    .q_b_proj:          resb Hy41StqLin_size        ; SPEC1 n=64 1024 -> 32*256
    .kv_b_proj:         resb Hy41StqLin_size        ; SPEC1 n=64 512 -> 32*448
    .linear_gate:       resb Hy41StqLin_size        ; SPEC1 n=64 3072 -> 32*256
    .o_proj:            resb Hy41StqLin_size        ; SPEC1 n=64 32*256 -> 3072
    .kv_b_bf16_va:      resq 1                      ; Decoded BF16 [32*448, 512] GPU VA
    .mlp_gate:          resb Hy41StqLin_size        ; SPEC1 n=64 3072 -> 9216
    .mlp_up:            resb Hy41StqLin_size        ; SPEC1 n=64 3072 -> 9216
    .mlp_down:          resb Hy41StqLin_size        ; SPEC1 n=64 9216 -> 3072
endstruc

; ============================================================================
; Hy41DflyIndex - Complete scanned DFly2.1 drafter descriptor
; ============================================================================
struc Hy41DflyIndex
    .present:           resd 1
    ._pad0:             resd 1
    .enorm:             resb Hy41DenseRef_size      ; BF16 [3072]
    .hnorm:             resb Hy41DenseRef_size      ; BF16 [3072]
    .eh_proj:           resb Hy41StqLin_size        ; SPEC1 n=64 6144 -> 3072
    .gate0:             resb Hy41DenseRef_size      ; BF16 [3072]
    .gate1:             resb Hy41DenseRef_size      ; BF16 [3072]
    .gate2:             resb Hy41DenseRef_size      ; BF16 [3072]
    .lc_embed_norm:     resb Hy41DenseRef_size      ; BF16 [3072]
    .lc_hidden_norm:    resb Hy41DenseRef_size      ; BF16 [3072]
    .lc_gate:           resb Hy41StqLin_size        ; SPEC1 n=64 6144 -> 3072
    .lc_up:             resb Hy41StqLin_size        ; SPEC1 n=64 6144 -> 3072
    .lc_down:           resb Hy41StqLin_size        ; SPEC1 n=64 3072 -> 128
    .lc_out:            resb Hy41StqLin_size        ; SPEC1 n=96 128 -> 120832
    .lc_slot_scale:     resb Hy41DenseRef_size      ; BF16 [7]
    .lc_slot_scale_f32: resq 1                      ; F32 [7] GPU VA
    .conf_w:            resb Hy41DenseRef_size      ; BF16 [1, 3200]
    .conf_b:            resb Hy41DenseRef_size      ; BF16 [1]
    .final_norm:        resb Hy41DenseRef_size      ; BF16 [3072]
    .layers:            resb (HY41_DFLY_LAYERS * Hy41DflyLayer_size)
endstruc

; ============================================================================
; Hy41PackIndex - Complete scanned pack descriptor (mmap'd once during load)
; ============================================================================
struc Hy41PackIndex
    .pack_dir:          resb 512
    .trunk_n:           resd 1                      ; 80 (2.25bpw) or 96 (4bpw)
    .max_rec_bytes:     resd 1                      ; max WsEngine slot bytes (4K-aligned)
    .n_layers_found:    resd 1
    .n_engram_found:    resd 1
    .engram_primes:     resq (4 * 16)               ; explicit primes from config.json (4 modules x 16 heads)
    .has_engram_primes: resd 1
    ._pad0:             resd 1

    ; Globals
    .embed_tokens:      resb Hy41StqLin_size        ; SPEC1 [192, 7552, n]
    .lm_head:           resb Hy41StqLin_size        ; SPEC1 [192, 7552, n]
    .hc_head_fn:        resb Hy41DenseRef_size      ; F32 [4, 12288]
    .hc_head_base:      resb Hy41DenseRef_size      ; F32 [4]
    .hc_head_scale:     resb Hy41DenseRef_size      ; F32 [1]
    .final_norm:        resb Hy41DenseRef_size      ; BF16 [3072]

    ; 4 Engram modules (slots 0..3 -> layers 1, 11, 21, 31)
    .engram:            resb (4 * Hy41EngramLayerW_size)
    ; 42 Layers
    .layers:            resb (HY41_N_LAYERS * Hy41Layer_size)
    ; DFly2.1 5-layer speculative drafter (model-dfly.safetensors)
    .dfly:              resb Hy41DflyIndex_size
endstruc

; ============================================================================
; Hy41EngramHash - 4-module 3-gram PCG64 hash state
; ============================================================================
struc Hy41EngramHash
    .mult:              resq (4 * 3)                ; 4 modules x 3 odd multipliers (k=0..2)
    .primes:            resq (4 * 16)               ; 4 modules x 16 primes
    .offsets:           resq (4 * 16)               ; prefix sums of primes per module
    .rows:              resq 4                      ; total rows per module
    .pad_comp:          resd 1                      ; compressed pad id
    .comp_vocab:        resd 1                      ; compressed vocab size
    .lookup_len:        resd 1                      ; 120818
    ._pad:              resd 1
endstruc

; ============================================================================
; Hy41EngramTable - One SSD-backed sym_i8_row table with 8-way RowCache
; ============================================================================
struc Hy41EngramTable
    .fd:                resd 1
    .use_odirect:       resd 1
    .data_off:          resq 1                      ; file offset of embedding.weight
    .n_rows:            resq 1
    ; 8-way LFU-LRU RowCache
    .cache_sets:        resd 1                      ; power of 2
    .cache_mask:        resd 1
    .cache_tick:        resd 1
    ._pad0:             resd 1
    .cache_mem:         resq 1
    .cache_mem_sz:      resq 1
    .cache_tags:        resq 1                      ; u32[sets * 8]
    .cache_ages:        resq 1                      ; u32[sets * 8]
    .cache_data:        resq 1                      ; u8[sets * 8 * 98]
    .bounce_buf:        resq 1                      ; 64 * 8192 B aligned bounce pool
    .miss_meta:         resq 1                      ; 64 * 16 B wave miss scratch
    .hits:              resq 1
    .misses:            resq 1
    .ssd_reads:         resq 1
    ; io_uring state for batched parallel SSD reads
    .uring_fd:          resd 1
    .uring_active:      resd 1
    .uring_sq_entries:  resd 1
    .uring_cq_entries:  resd 1
    .uring_sq_mask:     resd 1
    .uring_cq_mask:     resd 1
    .uring_sq_ring:     resq 1
    .uring_sq_ring_sz:  resq 1
    .uring_cq_ring:     resq 1
    .uring_cq_ring_sz:  resq 1
    .uring_sqes:        resq 1
    .uring_sqes_sz:     resq 1
    .uring_sq_head:     resq 1
    .uring_sq_tail:     resq 1
    .uring_sq_array:    resq 1
    .uring_cq_head:     resq 1
    .uring_cq_tail:     resq 1
    .uring_cqes:        resq 1
endstruc

%endif
