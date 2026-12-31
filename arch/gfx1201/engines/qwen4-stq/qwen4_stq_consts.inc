; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen4-stq/qwen4_stq_consts.inc
; Qwen4-35B-A3B Sushi 2.0 STQ Engine Constants, Weight Records, and Memory Map
; ============================================================================

%ifndef QWEN4_STQ_CONSTS_INC
%define QWEN4_STQ_CONSTS_INC

; --- Linux x86-64 syscalls ---
%define SYS_read                0
%define SYS_write               1
%define SYS_open                2
%define SYS_close               3
%define SYS_fstat               5
%define SYS_mmap                9
%define SYS_munmap              11
%define SYS_pread64             17
%define SYS_madvise             28
%define SYS_exit                60
%define SYS_clock_gettime       228
%define SYS_exit_group          231
%define SYS_openat              257
%define SYS_io_uring_setup      425
%define SYS_io_uring_enter      426

%define AT_FDCWD                -100
%define O_RDONLY                0
%define PROT_READ               1
%define PROT_WRITE              2
%define MAP_SHARED              0x01
%define MAP_PRIVATE             0x02
%define MAP_ANONYMOUS           0x20
%define MAP_NORESERVE           0x4000
%define MAP_POPULATE            0x8000
%define MADV_WILLNEED           3
%define CLOCK_MONOTONIC         1
%define EINTR                   4

; --- Linux io_uring constants ---
%define IORING_OFF_SQ_RING      0x00000000
%define IORING_OFF_CQ_RING      0x08000000
%define IORING_OFF_SQES         0x10000000
%define IORING_OP_READ          22
%define IORING_ENTER_GETEVENTS  1

; --- Qwen4-35B-A3B Architecture Dimensions ---
%define Q4_N_LAYER              40
%define Q4_TOTAL_LAYERS         41          ; 40 trunk + 1 MTP (index 40)
%define Q4_N_EMBD               2048
%define Q4_HC_MULT              4
%define Q4_HC_DIM               8192        ; 4 * 2048
%define Q4_HC_LR                256
%define Q4_N_VOCAB              248320
%define Q4_N_HEAD               16
%define Q4_N_HEAD_KV            2
%define Q4_HEAD_DIM             256
%define Q4_ROPE_DIM             64
%define Q4_SSM_D_CONV           4
%define Q4_SSM_D_STATE          128
%define Q4_SSM_N_K_HEADS        16
%define Q4_SSM_N_V_HEADS        32
%define Q4_SSM_CONV_DIM         8192
%define Q4_SSM_VAL_DIM          4096
%define Q4_N_EXPERT             256
%define Q4_N_EXPERT_USED        8
%define Q4_WS_N_RECS            (Q4_N_LAYER * Q4_N_EXPERT) ; 10240 streamable trunk experts
%define Q4_WS_MIN_SLOTS         256
%define KFD_ALLOC_POOL_B        (KFD_MEM_GTT | KFD_MEM_WRITABLE | KFD_MEM_PUBLIC) ; 0xA0000002 MTYPE_NC
%define Q4_N_FF_EXP             512
%define Q4_N_FF_SHEXP           512
%define Q4_PLE_N_HEADS          16
%define Q4_PLE_HEAD_DIM         128
%define Q4_PLE_HIST             9
%define Q4_PLE_EOS_ID           248044
%define Q4_EOS_ID               248046
%define Q4_IM_START_ID          248045
%define Q4_RMS_EPS_F32          0x358637BD  ; 1e-6f
%define Q4_ROPE_LOG2_THETA      0x41BA0727  ; log2(1e7)
%define Q4_ATTN_SCALE_F32       0x3D800000  ; 1/sqrt(256) = 0.0625f
%define Q4_GDN_QSCALE_F32       0x3DB504F3  ; 1/sqrt(128)

; --- STQ SPEC1 / PAIR1 Defaults (overridden from config.json at load) ---
%define STQ_SPEC1_N96_MULT      0xD0003751  ; spec1-w15 n=96
%define STQ_SPEC1_N96_MASK      0x8FF98FFF
%define STQ_SPEC1_W15_MASK      0x00007FFF
%define STQ_SPEC1_W16_MASK      0x0000FFFF
%define STQ_HEAD_CHUNKS         1940        ; 248320 / 128
%define STQ_HEAD_TOPH           32          ; top-H verified chunks per token
%define LM_W2BIT_SIZE           0x080E0000  ; 1940 * 16 * 4352 aligned to 64 KiB

; --- QSA Long-Context Constants (FP16 KV, dynamic --max-seq) ---
%define QSA_IDX_HEADS           4
%define QSA_IDX_DIM             128
%define QSA_IDX_ROWS            640
%define QSA_KPOOL               4
%define QSA_TOPB                512
%define QSA_DENSE_NV            512
%define QSA_SHORT_CELLS         512
%define QSA_B_MAX               64
%define QSA_CHUNK               64
%define QSA_NCH                 33
%define QSA_CTX_LAYERS          11          ; 10 trunk QSA + 1 MTP
%define QSA_KV_F16_BPP          2368        ; K(1024) + V(1024) + IK(256) + IP(64)
%define QSA_DEFAULT_MAX_SEQ     32768
%define QSA_MIN_MAX_SEQ         4096
%define QSA_MAX_MAX_SEQ         1048576

; --- Prefill Chunk Size ---
%ifndef PF_C
%define PF_C                    256
%endif
%define PF_U_MAX                384         ; max expert buckets (256 + 512*8/64 + margin)
%define WS_PF_SUPER_CHUNKS      16          ; 16 x 256 = 4096 tokens per streaming super-batch
%define WS_PF_SUPER_MAX_TOKS    (WS_PF_SUPER_CHUNKS * PF_C)

; --- Per-Expert STQ Descriptor (96 bytes in VRAM, 256 per layer = 24 KiB) ---
struc Q4ExpDesc
    .g_tr:          resq 1      ; +0x00 gate trellis GPU VA
    .u_tr:          resq 1      ; +0x08 up trellis GPU VA
    .d_tr:          resq 1      ; +0x10 down trellis GPU VA
    .g_suh:         resq 1      ; +0x18 gate suh fp16[2048] VA
    .g_svh:         resq 1      ; +0x20 gate svh fp16[512] VA
    .u_suh:         resq 1      ; +0x28 up suh fp16[2048] VA
    .u_svh:         resq 1      ; +0x30 up svh fp16[512] VA
    .d_suh:         resq 1      ; +0x38 down suh fp16[512] VA
    .d_svh:         resq 1      ; +0x40 down svh fp16[2048] VA
    .g_n:           resd 1      ; +0x48 gate rate n in [24..64]
    .u_n:           resd 1      ; +0x4C up rate n in [24..64]
    .d_n:           resd 1      ; +0x50 down rate n in [24..64]
    .pad:           resd 3      ; +0x54..0x5F (96 bytes total)
endstruc

; --- Per-Layer Weight Record (512 bytes = 0x200 per layer, 41 layers) ---
struc Q4StqLayer
    ; Hyper-Connections (Q8_0 down_inject/up + F32 norms)
    .hc_attn_norm:          resq 1      ; +0x000 F32[8192]
    .hc_attn_down_inject:   resq 1      ; +0x008 Q8_0[260, 8192]
    .hc_attn_up:            resq 1      ; +0x010 Q8_0[8192, 256]
    .hc_ffn_norm:           resq 1      ; +0x018 F32[8192]
    .hc_ffn_down_inject:    resq 1      ; +0x020 Q8_0[260, 8192]
    .hc_ffn_up:             resq 1      ; +0x028 Q8_0[8192, 256]

    ; Token mixer STQ banks (trunk 0..39) or Q8_0 (MTP layer 40 in *_tr fields)
    ; GDN: mq=in_proj_qkv, mk=in_proj_z, mo=out_proj
    ; QSA: mq=q_proj, mk=k_proj, mv=v_proj, mo=o_proj, idx=index_qk_proj
    .mq_tr:                 resq 1      ; +0x030
    .mq_suh:                resq 1      ; +0x038
    .mq_svh:                resq 1      ; +0x040
    .mk_tr:                 resq 1      ; +0x048
    .mk_suh:                resq 1      ; +0x050
    .mk_svh:                resq 1      ; +0x058
    .mv_tr:                 resq 1      ; +0x060
    .mv_suh:                resq 1      ; +0x068
    .mv_svh:                resq 1      ; +0x070
    .mo_tr:                 resq 1      ; +0x078
    .mo_suh:                resq 1      ; +0x080
    .mo_svh:                resq 1      ; +0x088
    .idx_tr:                resq 1      ; +0x090 trunk STQ trellis / MTP BF16[640,2048]
    .idx_suh:               resq 1      ; +0x098
    .idx_svh:               resq 1      ; +0x0A0

    ; Token mixer dense aux
    ; GDN: aux0=ssm_ba(Q8_0), aux1=ssm_conv(F32), aux2=dt_bias(F32), aux3=ssm_a(F32), aux4=ssm_norm(F32)
    ; QSA: aux0=q_norm(F32), aux1=k_norm(F32), aux2=idx_q_norm(F32), aux3=idx_k_norm(F32), aux4=0
    .aux0:                  resq 1      ; +0x0A8
    .aux1:                  resq 1      ; +0x0B0
    .aux2:                  resq 1      ; +0x0B8
    .aux3:                  resq 1      ; +0x0C0
    .aux4:                  resq 1      ; +0x0C8

    ; MoE router & shared expert
    .router_bf16:           resq 1      ; +0x0D0 BF16[256, 2048]
    .shexp_gate_f32:        resq 1      ; +0x0D8 F32[2048]
    .shg_tr:                resq 1      ; +0x0E0 trunk STQ / MTP Q8_0
    .shg_suh:               resq 1      ; +0x0E8
    .shg_svh:               resq 1      ; +0x0F0
    .shu_tr:                resq 1      ; +0x0F8 trunk STQ / MTP Q8_0
    .shu_suh:               resq 1      ; +0x100
    .shu_svh:               resq 1      ; +0x108
    .shd_tr:                resq 1      ; +0x110 trunk STQ / MTP Q8_0
    .shd_suh:               resq 1      ; +0x118
    .shd_svh:               resq 1      ; +0x120

    ; Routed experts descriptor table in VRAM (Q4ExpDesc[256])
    .exp_table_va:          resq 1      ; +0x128

    ; Per-projection STQ rates n (even, 0 if Q8_0/BF16)
    .mq_n:                  resd 1      ; +0x130
    .mk_n:                  resd 1      ; +0x134
    .mv_n:                  resd 1      ; +0x138
    .mo_n:                  resd 1      ; +0x13C
    .idx_n:                 resd 1      ; +0x140
    .shg_n:                 resd 1      ; +0x144
    .shu_n:                 resd 1      ; +0x148
    .shd_n:                 resd 1      ; +0x14C

    ; Metadata scalars
    .is_full_attn:          resd 1      ; +0x150 (1 if il%4==3 or il==40)
    .state_idx:             resd 1      ; +0x154 (0..29 GDN, 0..10 QSA)
    .is_mtp:                resd 1      ; +0x158 (1 if il==40)
    .layer_idx:             resd 1      ; +0x15C (0..40)
    .pad:                   resb 160    ; +0x160..0x1FF (512 bytes total)
endstruc

; --- GPU Runtime State & Activation Buffer Offsets (inside 512 MiB state BO) ---
; 6 x 64 MiB state slots (0..4 active ring for MTP_K<=3 B<=4 + slot 5 dummy sink) = 384 MiB
%define ST_N_SLOTS              6
%define ST_DUMMY_SLOT           5
%define ST_SLOT_STRIDE          0x04000000  ; 64 MiB per state slot
%define ST_GDN_STATE            0x00000000  ; 30 * 32 * 128 * 128 * 4 = 60 MiB
%define ST_GDN_CONV             0x03C00000  ; 30 * 3 * 8192 * 4       = 2.88 MiB
%define ST_PLE_CONV             0x03F00000  ; 9 * 8192 * 4            = 288 KiB

; QSA per-launch scratch (0x18000000..0x1C000000 = 64 MiB)
%define ACT_QSA_IQK             0x18000000  ; f32 [64][640] (160 KiB, stride 2560)
%define ACT_QSA_IQK_STRIDE      2560
%define ACT_QSA_IQ              0x18030000  ; f32 [512][4][128] (1 MiB, stride 2048)
%define ACT_QSA_IQ_STRIDE       2048
%define ACT_QSA_SEL             0x18130000  ; u32 [512][1024] (2 MiB, stride 4096)
%define QSA_SEL_STRIDE          4096
%define ACT_QSA_PART_ML         0x18330000  ; f32 [64][16][33][2] (264 KiB)
%define ACT_QSA_PART_O          0x18380000  ; f32 [64][16][33][256] (33 MiB, ends 0x1A480000)

; Decode / B=4 verify activation buffers (0x1C000000..0x20000000 = 64 MiB)
%define ACT_RES_HC              0x1C000000  ; float[8 * 8192]   (256 KiB)
%define ACT_XN                  0x1C040000  ; float[8 * 8192]   (256 KiB)
%define ACT_CUR                 0x1C080000  ; float[8 * 2048]   (64 KiB)
%define ACT_HC_LO_INJ           0x1C090000  ; float[8 * 512]    (16 KiB, stride 2048B)
%define ACT_HC_GATE             0x1C0A0000  ; float[8 * 8192]   (256 KiB)
%define ACT_QKVZ                0x1C0E0000  ; float[8 * 12288]  (384 KiB: qkv 8192 | z 4096)
%define ACT_QKV_CONV            0x1C140000  ; float[8 * 8192]   (256 KiB)
%define ACT_BA                  0x1C180000  ; float[8 * 64]     (2 KiB)
%define ACT_GDN_OUT             0x1C184000  ; float[8 * 4096]   (128 KiB)
%define ACT_ATTN_QFULL          0x1C1B0000  ; float[8 * 8192]   (256 KiB)
%define ACT_ATTN_Q              0x1C1F0000  ; float[8 * 4096]   (128 KiB)
%define ACT_ATTN_GATE           0x1C210000  ; float[8 * 4096]   (128 KiB)
%define ACT_ATTN_K              0x1C230000  ; float[8 * 512]    (16 KiB)
%define ACT_ATTN_V              0x1C234000  ; float[8 * 512]    (16 KiB)
%define ACT_ATTN_OUT            0x1C240000  ; float[8 * 4096]   (128 KiB)
%define ACT_BLOCK_OUT           0x1C260000  ; float[8 * 2048]   (64 KiB)
%define ACT_PLE_EMB             0x1C270000  ; float[8 * 2048]   (64 KiB)
%define ACT_PLE_KEY             0x1C280000  ; float[8 * 8192]   (256 KiB)
%define ACT_PLE_VAL             0x1C2C0000  ; float[8 * 2048]   (64 KiB)
%define ACT_PLE_GATED           0x1C2D0000  ; float[8 * 8192]   (256 KiB)
%define ACT_PLE_NORMED          0x1C310000  ; float[8 * 8192]   (256 KiB)
%define ACT_ROUTER_LOGITS       0x1C350000  ; float[8 * 256]    (8 KiB)
%define ACT_TOPK_IDS            0x1C354000  ; u32[8 * 8]
%define ACT_TOPK_W              0x1C358000  ; float[8 * 8]
%define ACT_UNIQ_IDS            0x1C35C000  ; u32[64]
%define ACT_UNIQ_MASK           0x1C35C100  ; u32[64]
%define ACT_UNIQ_SLOTS          0x1C35C200  ; u32[64]
; Gathered per-unique-expert arrays for k_stq_pair1_moe_{gu,dn} (64 entries each)
%define ACT_EXP_G_PTRS          0x1C35D000  ; u64[64] (512B)
%define ACT_EXP_U_PTRS          0x1C35D200  ; u64[64]
%define ACT_EXP_D_PTRS          0x1C35D400  ; u64[64]
%define ACT_EXP_G_SUH           0x1C35D600  ; u64[64]
%define ACT_EXP_G_SVH           0x1C35D800  ; u64[64]
%define ACT_EXP_U_SUH           0x1C35DA00  ; u64[64]
%define ACT_EXP_U_SVH           0x1C35DC00  ; u64[64]
%define ACT_EXP_D_SUH           0x1C35DE00  ; u64[64]
%define ACT_EXP_D_SVH           0x1C35E000  ; u64[64]
%define ACT_EXP_G_N             0x1C35E200  ; u32[64] (256B)
%define ACT_EXP_U_N             0x1C35E300  ; u32[64]
%define ACT_EXP_D_N             0x1C35E400  ; u32[64]
%define ACT_EXP_MID             0x1C360000  ; float[8 * 8 * 512] (128 KiB)
%define ACT_MOE_OUT             0x1C3A0000  ; float[8 * 2048]    (64 KiB)
%define ACT_SHEXP_OUT           0x1C3B0000  ; float[8 * 2048]    (64 KiB)
%define ACT_SHEXP_GATE          0x1C3C0000  ; float[8 * 4]
%define ACT_SHEXP_G             0x1C3C4000  ; float[8 * 512]     (16 KiB)
%define ACT_SHEXP_U             0x1C3C8000  ; float[8 * 512]     (16 KiB)
%define ACT_SHEXP_MID           0x1C3CC000  ; float[8 * 512]     (16 KiB)
; Q8_1 quantized scratch (for HC Q8_0, ssm_ba Q8_0, MTP Q8_0)
%define ACT_XN_Q8               0x1C3D0000  ; Q8_1[8 * 8192]     (80 KiB)
%define ACT_LO_Q8               0x1C3E8000  ; Q8_1[8 * 256]      (2.56 KiB)
%define ACT_CUR_Q8              0x1C3EC000  ; Q8_1[8 * 2048]     (20 KiB)
%define ACT_MIX_Q8              0x1C3F4000  ; Q8_1[8 * 4096]     (40 KiB)
%define ACT_SHEXP_G_Q8          0x1C400000  ; Q8_1[8 * 512]      (5.12 KiB)
; Split-U / Split-K partial scratch (2 MiB)
%define ACT_SPLIT_PART          0x1C410000  ; float[8 * 8 * 8192] (2 MiB)
; MTP hidden-state & scratch buffers
%define ACT_H_TRUNK             0x1C610000  ; float[8 * 8192]    (256 KiB)
%define ACT_H_MTP               0x1C650000  ; float[8192]        (32 KiB)
%define ACT_MTP_E_Q8            0x1C658000  ; Q8_1[2048]         (2560 B)
%define ACT_MTP_H_Q8            0x1C659000  ; Q8_1[8192]         (10240 B)
%define ACT_MTP_EH_Q8           0x1C65C000  ; Q8_1[4 * 4096]     (20480 B)
; LM head screen + verify + optional full logits
%define ACT_LOGITS              0x1C700000  ; float[4 * 248320]  (3.97 MiB)
%define ACT_HEAD_PVAL           0x1CB00000  ; float[8 * 2048]    (64 KiB)
%define ACT_HEAD_PIDX           0x1CB10000  ; u32[8 * 2048]      (64 KiB)
%define ACT_HEAD_CHUNKS         0x1CB20000  ; u32[8 * 256]       (8 KiB)
%define ACT_HEAD_VER_VAL        0x1CB22000  ; f32[8 * 256]       (8 KiB)
%define ACT_HEAD_VER_IDX        0x1CB24000  ; u32[8 * 256]       (8 KiB)
; PAIR1 GPU codebook table (21 * 16 = 336 B, aligned)
%define ACT_PAIR1_TABLE         0x1CB28000
%define ST_TOTAL_SIZE           0x20000000  ; 512 MiB

; --- Host Exchange & Kernarg Ring inside g_arena (GTT_COHERENT, 2 MiB) ---
%define KSLOT_HOST_EMB          0x00000     ; float[8 * 2048] (64 KiB)
%define KSLOT_HOST_PLE          0x10000     ; float[8 * 2048] (64 KiB)
%define KSLOT_HOST_ARGMAX       0x20000     ; u32[8]
%define KSLOT_HOST_ARGVAL       0x20040     ; f32[8]
%define KSLOT_KERNARG_BASE      0x21000     ; 7664 * 256B kernarg ring (fits 160B pf_moe_prep)
%define KSLOT_KERNARG_STRIDE    256
%define KSLOT_ARENA_SIZE        0x200000    ; 2 MiB

; --- QSA Kernarg Field Offsets (match arch/gfx1151/engines/qwen4ctx/qsa_*.s) ---
%define KA_QR_Q_OUT             0x00
%define KA_QR_GATE_OUT          0x08
%define KA_QR_QFULL             0x10
%define KA_QR_K_IN              0x18
%define KA_QR_V_IN              0x20
%define KA_QR_K_CACHE           0x28
%define KA_QR_V_CACHE           0x30
%define KA_QR_Q_NORM            0x38
%define KA_QR_K_NORM            0x40
%define KA_QR_POS0              0x48
%define KA_QR_NROWS             0x4C

%define KA_IP_IQK               0x00
%define KA_IP_IQ_OUT            0x08
%define KA_IP_IK                0x10
%define KA_IP_IP                0x18
%define KA_IP_Q_NORM            0x20
%define KA_IP_K_NORM            0x28
%define KA_IP_POS0              0x30
%define KA_IP_NROWS             0x34

%define KA_SC_IQ                0x00
%define KA_SC_IP                0x08
%define KA_SC_SCORES            0x10
%define KA_SC_POS0              0x18
%define KA_SC_NROWS             0x1C
%define KA_SC_STRIDE            0x20
%define KA_SC_NV_MAX            0x24

%define KA_TK_SCORES            0x00
%define KA_TK_SEL               0x08
%define KA_TK_POS0              0x10
%define KA_TK_NROWS             0x14
%define KA_TK_STRIDE            0x18
%define KA_TK_NCOLS             0x1C

%define KA_AT_Q                 0x00
%define KA_AT_K_CACHE           0x08
%define KA_AT_V_CACHE           0x10
%define KA_AT_SEL               0x18
%define KA_AT_PART_O            0x20
%define KA_AT_PART_ML           0x28
%define KA_AT_POS0              0x30
%define KA_AT_NROWS             0x34
%define KA_AT_SCALE             0x38

%define KA_CB_OUT               0x00
%define KA_CB_GATE              0x08
%define KA_CB_PART_O            0x10
%define KA_CB_PART_ML           0x18
%define KA_CB_POS0              0x20
%define KA_CB_NROWS             0x24

%define KA_APF_OUT              0x00
%define KA_APF_Q                0x08
%define KA_APF_K_CACHE          0x10
%define KA_APF_V_CACHE          0x18
%define KA_APF_GATE             0x20
%define KA_APF_SEL              0x28
%define KA_APF_POS0             0x30
%define KA_APF_NROWS            0x34
%define KA_APF_SCALE            0x38

; --- Kernel IDs (indices into g_kva[] table, dynamically packed in GTT_EXEC) ---
%define KID_GEMV_Q8             0
%define KID_GEMV_Q8_B4_FAST     1
%define KID_GEMV_Q8_B4_K8192    2
%define KID_GEMV_Q8_B4_K256     3
%define KID_GEMV_BF16           4
%define KID_GEMV_BF16_B8_FAST   5
%define KID_GEMV_F32            6
%define KID_HC_NORM             7
%define KID_HC_PRE_MIX          8
%define KID_HC_COMBINE          9
%define KID_HC_UP_MIX_B4        10
%define KID_PLE_CONV_ADD        11
%define KID_PLE_CONV_ADD_B8     12
%define KID_CONV4_SILU          13
%define KID_CONV4_SILU_B4       14
%define KID_DELTA128_F32        15
%define KID_DELTA128_B4_FAST    16
%define KID_GDN_NORM_GATE_F32   17
%define KID_MOE_ROUTER          18
%define KID_MOE_DEDUP_B1        19
%define KID_RTR_DEDUP_B4        20
%define KID_SWIGLU              21
%define KID_SCALE_SILU          22
%define KID_ADD_SHEXP           23
%define KID_INIT_HC             24
%define KID_QUANT_Q8_1          25
%define KID_COPY_F32            26
%define KID_MTP_PACK_EH         27
%define KID_ARGMAX_S1           28
%define KID_ARGMAX_S2           29
; STQ decode & head-screen kernels
%define KID_STQ_SPEC1_GEMV      30
%define KID_STQ_SPEC1_N64       31
%define KID_STQ_SPEC1_N96       32
%define KID_STQ_SPLIT_RED       33
%define KID_STQ_PAIR1_GU        34
%define KID_STQ_PAIR1_DN        35
%define KID_STQ_BUILD_2BIT      36
%define KID_STQ_HEAD_SCR        37
%define KID_STQ_HEAD_PICK       38
%define KID_STQ_HEAD_VFY96      39
; QSA long-context kernels
%define KID_QSA_QK_ROPE         40
%define KID_QSA_IPREP           41
%define KID_QSA_SCORE           42
%define KID_QSA_TOPK            43
%define KID_QSA_ATTN            44
%define KID_QSA_COMBINE         45
%define KID_QSA_ATTN_PF         46
; Qwen4-STQ glue + STQ WMMA prefill + Qwen4 prefill misc kernels
%define KID_EXP_GATHER          47
%define KID_PF_MOE_PREP         48
%define KID_PF_HAD128_SUH       49
%define KID_PF_SPEC1_N96        50
%define KID_PF_SPEC1_N64        51
%define KID_PF_PAIR1_GU         52
%define KID_PF_PAIR1_DN         53
%define KID_PF_GLUE             54
%define KID_PF_GDN_SCAN         55
%define KID_PF_CONV_C           56
%define KID_PF_PLE_GATE         57
%define KID_PF_PLE_CONV         58
%define KID_PF_ROWDOT           59
%define KID_PF_MTP_PACK         60
%define KID_PF_ROWCOPY          61
; Q8_0 / BF16 pf_gemm kernels (HC, GDN ba, router, PLE, MTP)
%define KID_PFG_HC_DN           62
%define KID_PFG_HC_UP           63
%define KID_PFG_GDN_BA          64
%define KID_PFG_ROUTER          65
%define KID_PFG_PLE             66
%define KID_PFG_INDEXER         67
%define KID_STREAM_COPY         68
%define KID_COUNT               69

; --- Opt-In Phase Profiler Buckets (--profile) ---
%define PROF_PF_EMBED           0
%define PROF_PF_PLE_IO          1
%define PROF_PF_PLE_GPU         2
%define PROF_PF_HC              3
%define PROF_PF_GDN_PROJ        4
%define PROF_PF_GDN_CORE        5
%define PROF_PF_QSA_PROJ        6
%define PROF_PF_QSA_CORE        7
%define PROF_PF_RTR_PREP        8
%define PROF_PF_MOE_GU          9
%define PROF_PF_MOE_DN          10
%define PROF_PF_SHEXP           11
%define PROF_PF_MTP             12
%define PROF_PF_LM_HEAD         13
%define PROF_DEC_EMBED          14
%define PROF_DEC_PLE_IO         15
%define PROF_DEC_PLE_GPU        16
%define PROF_DEC_HC             17
%define PROF_DEC_GDN_PROJ       18
%define PROF_DEC_GDN_CORE       19
%define PROF_DEC_QSA_PROJ       20
%define PROF_DEC_QSA_CORE       21
%define PROF_DEC_RTR_SH         22
%define PROF_DEC_MOE_GU         23
%define PROF_DEC_MOE_DN         24
%define PROF_DEC_LM_HEAD        25
%define PROF_DEC_MTP_STEP       26
%define PROF_DEC_COMMIT         27
%define PROF_COUNT              28

%endif
