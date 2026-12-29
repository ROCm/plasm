; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_ar_wide_write.asm - RDNA4 (gfx1201) Single-Wave
;   P2P-Push Lamport Multi-Row (B=1 or B=4) AllReduce + Wide-Residual Write
;   (+ Coalesced MoE Latent Tail)
;
; Race-free P2P-Push Lamport design (0 PCIe reads, 0 PCIe polls, 0 PCIe clears):
;   - Single wave: only 24 WGs (H_per_row=3072) or 30 WGs (H_per_row=3840)
;     for BOTH B=1 AND B=4 -> zero wave-2 serialization
;   - Data-is-the-flag Lamport sentinel (-0.0f = 0x80000000 for FP32 wire,
;     {-0.0f16,-0.0f16} = 0x80008000 for FP16 wire) -> zero separate flag,
;     100% immune to PCIe channel/address overtaking
;   - Pushes payload directly to peer GPU's VRAM (`peer_inbox[slot]`, slot=call&3).
;   - Polls & reads peer's payload from local VRAM (`own_inbox[slot]`),
;     then resets `own_inbox[slot]` to sentinel in local VRAM.
;   - Supports BOTH bit-exact FP32 wire (flags & 4 == 0, b128) AND 11-bit-mantissa
;     FP16 wire (flags & 4 != 0, b64: 6 KiB B=1 / 30 KiB B=4 one-way).
;   - Hides write_logit / ret_logit loads, 6x exp/rcp, AND S[row0, 0..2] loads
;     completely inside the one-way PCIe push latency
;
; Kernarg (80 bytes):
;   +0x00: u64 streams      (local f32[rows, 3, 3072], row stride 36864 B)
;   +0x08: u64 part         (local f32[rows, 3072] + optional f32[rows, 768])
;   +0x10: u64 peer_inbox   (peer P2P VRAM or GTT inbox, 4 * 64 KiB = 256 KiB)
;   +0x18: u64 own_inbox    (own local VRAM or GTT inbox, 4 * 64 KiB = 256 KiB)
;   +0x20: u64 status       (coherent GTT u32[8], init 0)
;   +0x28: u32 n            (1 or 2)
;   +0x2C: u32 call         (monotonic >= 0)
;   +0x30: u32 timeout      (100 MHz ticks, 0 => 200000000)
;   +0x34: u32 flags        ((rows << 16) | bit1:bf16r | bit2:fp16_wire |
;                            bit3:splitk_S4 | bit4:add_up_lo | bit5:add_up_hi |
;                            bit6:splitk_S3 | bit7:fused_me_pair)
;   +0x38: u64 write_logit  (bf16[3])
;   +0x40: u64 ret_logit    (bf16[3])
;   +0x48: u64 extra_out    (f32[rows, 768] if wg_id>=24, OR add_ptr ACT_SC_IN if flags&48)
; Launch: block_x = 32, grid_x = (H_per_row / 128) * 32 (768 or 960), lds = 0
; VGPRs: 56 (v0..v55)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 0, 56, 0, 0x80
times (256 - 64) db 0

; Canonicalize 4 FP32 floats: replace -0.0f (s3=0x80000000) with +0.0f
%macro CANON_F32_4 1
%assign _e 0
%rep 4
    R4_V_CMP_NE_U32_E32         3, (%1 + _e)
    R4_V_CNDMASK_B32_E32        (%1 + _e), R_IMM(0), (%1 + _e)
%assign _e (_e + 1)
%endrep
%endmacro

; Convert 4 FP32 floats v[%1..%1+3] -> 2 packed FP16x2 u32s v[%2..%2+1] (canonicalized != 0x80008000)
; Also updates v[%1..%1+3] to fp32(fp16(v)) so BOTH ranks compute the bit-identical commutative sum
; Uses v37, v38, s3=0x80008000, s45=0x05040100
%macro PACK_FP16_4 2
    R4_V_CVT_F16_F32_E32        37, R_VSRC(%1 + 0)
    R4_V_CVT_F16_F32_E32        38, R_VSRC(%1 + 1)
    R4_V_PERM_B32               (%2 + 0), R_VSRC(38), R_VSRC(37), 45
    R4_V_CMP_NE_U32_E32         3, (%2 + 0)
    R4_V_CNDMASK_B32_E32        (%2 + 0), R_IMM(0), (%2 + 0)
    R4_V_CVT_F32_F16_E32        (%1 + 0), R_VSRC(37)
    R4_V_CVT_F32_F16_E32        (%1 + 1), R_VSRC(38)

    R4_V_CVT_F16_F32_E32        37, R_VSRC(%1 + 2)
    R4_V_CVT_F16_F32_E32        38, R_VSRC(%1 + 3)
    R4_V_PERM_B32               (%2 + 1), R_VSRC(38), R_VSRC(37), 45
    R4_V_CMP_NE_U32_E32         3, (%2 + 1)
    R4_V_CNDMASK_B32_E32        (%2 + 1), R_IMM(0), (%2 + 1)
    R4_V_CVT_F32_F16_E32        (%1 + 2), R_VSRC(37)
    R4_V_CVT_F32_F16_E32        (%1 + 3), R_VSRC(38)
%endmacro

; Unpack 2 FP16x2 u32s v[%2..%2+1] and add to v[%1..%1+3] (uses v37, v38)
%macro ADD_UNPACK_FP16_4 2
    R4_V_LSHRREV_B32_E32        38, R_IMM(16), (%2 + 0)
    R4_V_CVT_F32_F16_E32        37, R_VSRC(%2 + 0)
    R4_V_CVT_F32_F16_E32        38, R_VSRC(38)
    R4_V_ADD_F32_E32            (%1 + 0), R_VSRC(%1 + 0), 37
    R4_V_ADD_F32_E32            (%1 + 1), R_VSRC(%1 + 1), 38

    R4_V_LSHRREV_B32_E32        38, R_IMM(16), (%2 + 1)
    R4_V_CVT_F32_F16_E32        37, R_VSRC(%2 + 1)
    R4_V_CVT_F32_F16_E32        38, R_VSRC(38)
    R4_V_ADD_F32_E32            (%1 + 2), R_VSRC(%1 + 2), 37
    R4_V_ADD_F32_E32            (%1 + 3), R_VSRC(%1 + 3), 38
%endmacro

; RNE BF16 round of 4 floats v[%1..%1+3] (in-place, uses v37, s43=0x7FFF, s44=0xFFFF0000)
%macro BF16R_4 1
%assign _e 0
%rep 4
    R4_V_BFE_U32                37, R_VSRC(%1 + _e), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32         37, 43, 37
    R4_V_ADD_NC_U32_E32         (%1 + _e), R_VSRC(37), (%1 + _e)
    R4_V_AND_B32_E32            (%1 + _e), 44, (%1 + _e)
%assign _e (_e + 1)
%endrep
%endmacro

%macro COMPUTE_LOGITS_W_RET 0
%assign _r 0
%rep 3
    R4_V_LSHLREV_B32_E32        (52 + _r), R_IMM(16), (52 + _r)
    R4_V_MUL_F32_LIT            (52 + _r), 0xBFB8AA3B, (52 + _r)
    R4_V_EXP_F32_E32            (52 + _r), R_VSRC(52 + _r)
    R4_V_ADD_F32_E32            (52 + _r), R_F1, (52 + _r)
    R4_V_RCP_F32_E32            (52 + _r), R_VSRC(52 + _r)
    R4_V_MUL_F32_E32            (52 + _r), R_F2, (52 + _r)
    R4_V_READFIRSTLANE_B32      (36 + _r), (52 + _r)
%assign _r (_r + 1)
%endrep
    R4_S_MOV_B32_LIT            42, 0x3DCCCCCD
    R4_V_LSHLREV_B32_E32        55, R_IMM(16), 55
    R4_V_MUL_F32_LIT            55, 0x3FB8AA3B, 55
    R4_V_EXP_F32_E32            55, R_VSRC(55)
    R4_V_ADD_F32_E32            55, R_F1, 55
    R4_V_RCP_F32_E32            55, R_VSRC(55)
    R4_V_MUL_F32_E32            55, 42, 55
    R4_V_SUB_F32_E32            55, R_F1, 55
    R4_V_READFIRSTLANE_B32      39, 55

    R4_V_LSHLREV_B32_E32        37, R_IMM(16), 37
    R4_V_MUL_F32_LIT            37, 0x3FB8AA3B, 37
    R4_V_EXP_F32_E32            37, R_VSRC(37)
    R4_V_ADD_F32_E32            37, R_F1, 37
    R4_V_RCP_F32_E32            37, R_VSRC(37)
    R4_V_MUL_F32_E32            37, 42, 37
    R4_V_SUB_F32_E32            37, R_F1, 37
    R4_V_READFIRSTLANE_B32      40, 37

    R4_V_LSHLREV_B32_E32        38, R_IMM(16), 38
    R4_V_MUL_F32_LIT            38, 0x3FB8AA3B, 38
    R4_V_EXP_F32_E32            38, R_VSRC(38)
    R4_V_ADD_F32_E32            38, R_F1, 38
    R4_V_RCP_F32_E32            38, R_VSRC(38)
    R4_V_MUL_F32_E32            38, 42, 38
    R4_V_SUB_F32_E32            38, R_F1, 38
    R4_V_READFIRSTLANE_B32      41, 38
%endmacro

%macro PRELOAD_LOGITS_ONLY 0
    R4_V_MOV_B32_E32            39, R_IMM(0)
    R4_GLOBAL_LOAD_U16          52, 39, 30, 0
    R4_GLOBAL_LOAD_U16          53, 39, 30, 2
    R4_GLOBAL_LOAD_U16          54, 39, 30, 4
    R4_GLOBAL_LOAD_U16          55, 39, 32, 0
    R4_GLOBAL_LOAD_U16          37, 39, 32, 2
    R4_GLOBAL_LOAD_U16          38, 39, 32, 4
%endmacro

%macro PRELOAD_S0 0
    R4_GLOBAL_LOAD_B128         40, 1, 4, 0
    R4_GLOBAL_LOAD_B128         44, 1, 4, 12288
    R4_GLOBAL_LOAD_B128         48, 1, 4, 24576
%endmacro

%macro PRELOAD_LOGITS_S0 0
    PRELOAD_LOGITS_ONLY
    PRELOAD_S0
%endmacro

%macro WIDE_WRITE_STORE 2
%assign _e 0
%rep 4
    R4_V_MUL_F32_E32            (40 + _e), 39, (40 + _e)
    R4_V_FMAC_F32_E32           (40 + _e), 36, (%1 + _e)
    R4_V_MUL_F32_E32            (44 + _e), 40, (44 + _e)
    R4_V_FMAC_F32_E32           (44 + _e), 37, (%1 + _e)
    R4_V_MUL_F32_E32            (48 + _e), 41, (48 + _e)
    R4_V_FMAC_F32_E32           (48 + _e), 38, (%1 + _e)
%assign _e (_e + 1)
%endrep
    R4_COLL_GLOBAL_STORE_B128   1, 40, 4, (%2 + 0)
    R4_COLL_GLOBAL_STORE_B128   1, 44, 4, (%2 + 12288)
    R4_COLL_GLOBAL_STORE_B128   1, 48, 4, (%2 + 24576)
%endmacro

    R4_S_MOV_B32                2, S_TTMP9          ; s2 = wg_id (0..23 or 0..29)
    R4_COLL_S_GET_REALTIME      20                  ; s[20:21] = start tick
    R4_S_LOAD_B256              4, 0, 0             ; s[4:5]=streams, s[6:7]=part, s[8:9]=peer_inbox, s[10:11]=own_inbox
    R4_S_LOAD_B256              12, 0, 32           ; s[12:13]=status, s14=n, s15=call, s16=timeout, s17=flags, s[18:19]=write_logit
    R4_S_LOAD_B128              32, 0, 64           ; s[32:33]=ret_logit, s[34:35]=extra_out
    R4_S_WAIT_KMCNT             0

    R4_S_MOV_B32                29, 17              ; s29 = flags
    R4_S_MOV_B32                30, 18              ; s[30:31] = write_logit
    R4_S_MOV_B32                31, 19
    R4_S_LSHR_B32               26, 29, R_IMM(16)   ; s26 = rows (0 => 1)
    R4_S_CMP_EQ_U32             26, R_IMM(0)
    R4_S_CBRANCH_SCC0           .rows_ok
    R4_S_MOV_B32                26, R_IMM(1)
.rows_ok:
    R4_S_MOV_B32_LIT            3, 0x80000000       ; s3 = FP32 sentinel (-0.0f)
    R4_COLL_S_BITCMP1_B32       29, R_IMM(2)        ; fp16_wire?
    R4_S_CBRANCH_SCC0           .sent_ok
    R4_S_MOV_B32_LIT            3, 0x80008000       ; s3 = FP16x2 sentinel ({-0.0f16,-0.0f16})
.sent_ok:
    R4_S_MOV_B32_LIT            43, 0x00007FFF      ; bf16 RNE bias
    R4_S_MOV_B32_LIT            44, 0xFFFF0000      ; bf16 hi mask
    R4_S_MOV_B32_LIT            45, 0x05040100      ; fp16x2 lo16 pack perm
    R4_S_CMP_EQ_U32             16, R_IMM(0)
    R4_S_CBRANCH_SCC0           .to_ok
    R4_S_MOV_B32_LIT            16, 200000000
.to_ok:

    ; Slot byte offset = (call & 3) << 16 (4 slots * 64 KiB = 256 KiB)
    R4_S_AND_B32                18, 15, R_IMM(3)
    R4_S_LSHL_B32               18, 18, R_IMM(16)

    ; Main (wg_id < 24 -> s27=0) vs Tail (wg_id >= 24 -> s27=1)
    R4_S_MOV_B32                27, R_IMM(0)
    R4_S_CMP_LT_U32             2, R_IMM(24)
    R4_S_CBRANCH_SCC1           .addr_main
    R4_S_MOV_B32                27, R_IMM(1)
    ; If fused_me_pair (bit 7), part already points to moe_w2 ACT_SPLITK_TMP + 0
    R4_COLL_S_BITCMP1_B32       29, R_IMM(7)
    R4_S_CBRANCH_SCC1           .addr_tail_off
    R4_S_MOV_B32_LIT            24, 12288
    R4_S_MUL_I32                24, 26, 24
    R4_S_ADD_CO_U32             6, 6, 24
    R4_S_ADD_CO_CI_U32          7, 7, R_IMM(0)
.addr_tail_off:
    R4_S_SUB_CO_U32             24, 2, R_IMM(24)
    R4_S_LSHL_B32               24, 24, R_IMM(5)
    R4_V_ADD_NC_U32_E32         1, 24, 0
    R4_V_LSHLREV_B32_E32        1, R_IMM(4), 1
    R4_S_BRANCH                 .addr_done
.addr_main:
    ; If fused_me_pair (bit 7), mixer wo split-K partials live at part + 1048576 (+1 MiB)
    R4_COLL_S_BITCMP1_B32       29, R_IMM(7)
    R4_S_CBRANCH_SCC0           .addr_main_off
    R4_S_MOV_B32_LIT            24, 1048576
    R4_S_ADD_CO_U32             6, 6, 24
    R4_S_ADD_CO_CI_U32          7, 7, R_IMM(0)
.addr_main_off:
    R4_S_LSHL_B32               24, 2, R_IMM(5)
    R4_V_ADD_NC_U32_E32         1, 24, 0
    R4_V_LSHLREV_B32_E32        1, R_IMM(4), 1
.addr_done:

    R4_S_CMP_EQ_U32             26, R_IMM(4)
    R4_S_CBRANCH_SCC1           .path_b4

; ============================================================================
; FAST PATH B = 1 (single-wave 24 or 30 WGs, P2P-Push Lamport)
; Supports optional fused splitk_reduce (S=3/S=4) + up_proj add BEFORE push
; ============================================================================
    R4_GLOBAL_LOAD_B128         4, 1, 6, 0
    ; Tail (s27==1): if fused_me_pair (bit7), run exact S=24 MoE w2 split-K reduce
    R4_S_CMP_EQ_U32             27, R_IMM(0)
    R4_S_CBRANCH_SCC1           .b1_sk_main
    R4_COLL_S_BITCMP1_B32       29, R_IMM(7)
    R4_S_CBRANCH_SCC0           .b1_up_done
    R4_S_MOV_B32_LIT            24, 3072
    R4_S_ADD_CO_U32             6, 6, 24            ; -> split 1
    R4_S_ADD_CO_CI_U32          7, 7, R_IMM(0)
    R4_S_MOV_B32                25, R_IMM(7)        ; 7 * 3 = 21 splits (1..21)
.b1_moe_lp:
    R4_GLOBAL_LOAD_B128         20, 1, 6, 0
    R4_GLOBAL_LOAD_B128         24, 1, 6, 3072
    R4_GLOBAL_LOAD_B128         28, 1, 6, 6144
    R4_S_WAIT_LOADCNT           0
%assign _e 0
%rep 4
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (20 + _e)
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (24 + _e)
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (28 + _e)
%assign _e (_e + 1)
%endrep
    R4_S_MOV_B32_LIT            24, 9216
    R4_S_ADD_CO_U32             6, 6, 24
    R4_S_ADD_CO_CI_U32          7, 7, R_IMM(0)
    R4_S_SUB_CO_U32             25, 25, R_IMM(1)
    R4_S_CMP_EQ_U32             25, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b1_moe_lp
    ; Last 2 splits (22, 23)
    R4_GLOBAL_LOAD_B128         20, 1, 6, 0
    R4_GLOBAL_LOAD_B128         24, 1, 6, 3072
    R4_S_WAIT_LOADCNT           0
%assign _e 0
%rep 4
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (20 + _e)
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (24 + _e)
%assign _e (_e + 1)
%endrep
    R4_S_BRANCH                 .b1_up_done

.b1_sk_main:
    ; Optional fused split-K reduce (bit3=S4, bit6=S3)
    R4_S_MOV_B32_LIT            24, 72
    R4_S_AND_B32                24, 29, 24          ; 8 | 64
    R4_S_CMP_EQ_U32             24, R_IMM(0)
    R4_S_CBRANCH_SCC1           .b1_sk_done
    R4_GLOBAL_LOAD_B128         20, 1, 6, 12288     ; split 1
    R4_GLOBAL_LOAD_B128         24, 1, 6, 24576     ; split 2
    R4_COLL_S_BITCMP1_B32       29, R_IMM(3)        ; S=4?
    R4_S_CBRANCH_SCC0           .b1_s3_sum
    R4_GLOBAL_LOAD_B128         28, 1, 6, 36864     ; split 3
    R4_S_WAIT_LOADCNT           0
%assign _e 0
%rep 4
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (20 + _e)
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (24 + _e)
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (28 + _e)
%assign _e (_e + 1)
%endrep
    R4_S_BRANCH                 .b1_sk_done
.b1_s3_sum:
    R4_S_WAIT_LOADCNT           0
%assign _e 0
%rep 4
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (20 + _e)
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (24 + _e)
%assign _e (_e + 1)
%endrep
.b1_sk_done:
    ; Optional fused up_proj add from extra_out (ACT_SC_IN): bit4=lo1536, bit5=hi1536, both=full3072
    R4_S_AND_B32                24, 29, R_IMM(48)
    R4_S_CMP_EQ_U32             24, R_IMM(0)
    R4_S_CBRANCH_SCC1           .b1_up_done
    R4_S_CMP_EQ_U32             24, R_IMM(48)
    R4_S_CBRANCH_SCC1           .b1_up_lo_go        ; TP1 full 3072: v37 = v1
    R4_S_CMP_EQ_U32             24, R_IMM(16)
    R4_S_CBRANCH_SCC0           .b1_up_hi
    R4_S_CMP_LT_U32             2, R_IMM(12)
    R4_S_CBRANCH_SCC0           .b1_up_done
.b1_up_lo_go:
    R4_GLOBAL_LOAD_B128         20, 1, 34, 0
    R4_S_WAIT_LOADCNT           0
%assign _e 0
%rep 4
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (20 + _e)
%assign _e (_e + 1)
%endrep
    R4_S_BRANCH                 .b1_up_done
.b1_up_hi:
    R4_S_CMP_GE_U32             2, R_IMM(12)
    R4_S_CBRANCH_SCC0           .b1_up_done
    R4_S_MOV_B32_LIT            24, -6144
    R4_V_ADD_NC_U32_E32         37, 24, 1
    R4_GLOBAL_LOAD_B128         20, 37, 34, 0
    R4_S_WAIT_LOADCNT           0
%assign _e 0
%rep 4
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (20 + _e)
%assign _e (_e + 1)
%endrep
.b1_up_done:
    R4_S_CMP_EQ_U32             14, R_IMM(1)
    R4_S_CBRANCH_SCC1           .b1_tp1

    R4_COLL_S_BITCMP1_B32       29, R_IMM(2)        ; fp16_wire?
    R4_S_CBRANCH_SCC1           .b1_push_fp16

    ; --- B=1 FP32 Lamport push (12 or 15 KiB one-way) ---
    R4_S_LSHL_B32               24, 2, R_IMM(9)     ; wg_id * 512
    R4_S_ADD_CO_U32             24, 18, 24
    R4_V_LSHLREV_B32_E32        39, R_IMM(4), 0     ; lane * 16
    R4_V_ADD_NC_U32_E32         2, 24, 39
    R4_S_WAIT_LOADCNT           0
    CANON_F32_4                 4
    R4_COLL_GLOBAL_STORE_B128   2, 4, 8, 0, R4_COLL_SYS_BYPASS

    ; Hide write_logit, ret_logit, S[0..2] loads + transcendentals INSIDE PCIe push RTT
    R4_S_CMP_EQ_U32             27, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b1_poll_f32
    PRELOAD_LOGITS_ONLY
    R4_S_WAIT_LOADCNT           0
    PRELOAD_S0
    COMPUTE_LOGITS_W_RET

.b1_poll_f32:
    R4_COLL_GLOBAL_LOAD_B128_SYS 20, 2, 10, 0
    R4_S_WAIT_LOADCNT           0
    R4_S_MOV_B32                28, R_IMM(0)
%assign _e 0
%rep 4
    R4_V_CMP_EQ_U32_E32         3, (20 + _e)
    R4_S_OR_B32                 28, 28, S_VCC_LO
%assign _e (_e + 1)
%endrep
    R4_S_CMP_EQ_U32             28, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b1_miss_f32

    ; Sum peer + immediately clear OWN LOCAL VRAM slot to sentinel
%assign _e 0
%rep 4
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (20 + _e)
    R4_V_MOV_B32_E32            (20 + _e), 3
%assign _e (_e + 1)
%endrep
    R4_COLL_GLOBAL_STORE_B128   2, 20, 10, 0, R4_COLL_SYS_BYPASS
    R4_S_BRANCH                 .b1_epi

.b1_push_fp16:
    ; --- B=1 FP16 Lamport push (6 or 7.5 KiB one-way, 11-bit mantissa) ---
    R4_S_LSHL_B32               24, 2, R_IMM(8)     ; wg_id * 256
    R4_S_ADD_CO_U32             24, 18, 24
    R4_V_LSHLREV_B32_E32        39, R_IMM(3), 0     ; lane * 8
    R4_V_ADD_NC_U32_E32         2, 24, 39
    R4_S_WAIT_LOADCNT           0
    PACK_FP16_4                 4, 20
    R4_COLL_GLOBAL_STORE_B64    2, 20, 8, 0, R4_COLL_SYS_BYPASS

    R4_S_CMP_EQ_U32             27, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b1_poll_f16
    PRELOAD_LOGITS_ONLY
    R4_S_WAIT_LOADCNT           0
    PRELOAD_S0
    COMPUTE_LOGITS_W_RET

.b1_poll_f16:
    R4_COLL_GLOBAL_LOAD_B64_SYS 20, 2, 10, 0
    R4_S_WAIT_LOADCNT           0
    R4_V_CMP_EQ_U32_E32         3, 20
    R4_S_MOV_B32                28, S_VCC_LO
    R4_V_CMP_EQ_U32_E32         3, 21
    R4_S_OR_B32                 28, 28, S_VCC_LO
    R4_S_CMP_EQ_U32             28, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b1_miss_f16

    ADD_UNPACK_FP16_4           4, 20
    R4_V_MOV_B32_E32            20, 3
    R4_V_MOV_B32_E32            21, 3
    R4_COLL_GLOBAL_STORE_B64    2, 20, 10, 0, R4_COLL_SYS_BYPASS
    R4_S_BRANCH                 .b1_epi

.b1_tp1:
    R4_S_CMP_EQ_U32             27, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b1_tp1_w
    PRELOAD_LOGITS_S0
    R4_S_WAIT_LOADCNT           0
    COMPUTE_LOGITS_W_RET
    R4_S_BRANCH                 .b1_epi
.b1_tp1_w:
    R4_S_WAIT_LOADCNT           0

.b1_epi:
    R4_S_CMP_EQ_U32             27, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b1_tail
    R4_COLL_S_BITCMP1_B32       29, R_IMM(1)
    R4_S_CBRANCH_SCC0           .b1_nobf
    BF16R_4                     4
.b1_nobf:
    WIDE_WRITE_STORE            4, 0
    R4_S_WAIT_STORECNT          0
    R4_S_ENDPGM

.b1_tail:
    R4_S_OR_B32                 28, 34, 35
    R4_S_CMP_EQ_U32             28, R_IMM(0)
    R4_S_CBRANCH_SCC1           .done
    R4_COLL_GLOBAL_STORE_B128   1, 4, 34, 0
    R4_S_WAIT_STORECNT          0
    R4_S_ENDPGM

.b1_miss_f32:
    R4_V_MOV_B32_E32            52, R_IMM(0)
    R4_COLL_GLOBAL_LOAD_B32_SYS 53, 52, 12, 0
    R4_COLL_S_GET_REALTIME      22
    R4_S_WAIT_KMCNT             0
    R4_S_SUB_CO_U32             24, 22, 20
    R4_COLL_S_SUB_CO_CI_U32     25, 23, 21
    R4_S_WAIT_LOADCNT           0
    R4_V_CMP_NE_U32_E32         R_IMM(0), 53
    R4_S_CBRANCH_VCCNZ          .done
    R4_S_CMP_EQ_U32             25, R_IMM(0)
    R4_S_CBRANCH_SCC0           .timeout
    R4_S_CMP_GE_U32             24, 16
    R4_S_CBRANCH_SCC1           .timeout
    R4_COLL_S_SLEEP             1
    R4_S_BRANCH                 .b1_poll_f32

.b1_miss_f16:
    R4_V_MOV_B32_E32            52, R_IMM(0)
    R4_COLL_GLOBAL_LOAD_B32_SYS 53, 52, 12, 0
    R4_COLL_S_GET_REALTIME      22
    R4_S_WAIT_KMCNT             0
    R4_S_SUB_CO_U32             24, 22, 20
    R4_COLL_S_SUB_CO_CI_U32     25, 23, 21
    R4_S_WAIT_LOADCNT           0
    R4_V_CMP_NE_U32_E32         R_IMM(0), 53
    R4_S_CBRANCH_VCCNZ          .done
    R4_S_CMP_EQ_U32             25, R_IMM(0)
    R4_S_CBRANCH_SCC0           .timeout
    R4_S_CMP_GE_U32             24, 16
    R4_S_CBRANCH_SCC1           .timeout
    R4_COLL_S_SLEEP             1
    R4_S_BRANCH                 .b1_poll_f16

; ============================================================================
; FAST PATH B = 4 (single-wave 24 or 30 WGs, P2P-Push Lamport)
; ============================================================================
.path_b4:
    R4_S_CMP_EQ_U32             27, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b4_ld_tail
    R4_GLOBAL_LOAD_B128         4,  1, 6, 0
    R4_GLOBAL_LOAD_B128         8,  1, 6, 12288
    R4_GLOBAL_LOAD_B128         12, 1, 6, 24576
    R4_GLOBAL_LOAD_B128         16, 1, 6, 36864
    R4_S_BRANCH                 .b4_ld_done
.b4_ld_tail:
    R4_GLOBAL_LOAD_B128         4,  1, 6, 0
    R4_GLOBAL_LOAD_B128         8,  1, 6, 3072
    R4_GLOBAL_LOAD_B128         12, 1, 6, 6144
    R4_GLOBAL_LOAD_B128         16, 1, 6, 9216
.b4_ld_done:
    ; Tail (s27==1): if fused_me_pair (bit7), run exact S=32 MoE w2 split-K reduce
    R4_S_CMP_EQ_U32             27, R_IMM(0)
    R4_S_CBRANCH_SCC1           .b4_sk_main
    R4_COLL_S_BITCMP1_B32       29, R_IMM(7)
    R4_S_CBRANCH_SCC0           .b4_up_done
    R4_S_MOV_B32                25, R_IMM(31)       ; splits 1..31 (stride 12288 B)
.b4_moe_lp:
    R4_S_MOV_B32_LIT            24, 12288
    R4_S_ADD_CO_U32             6, 6, 24
    R4_S_ADD_CO_CI_U32          7, 7, R_IMM(0)
    R4_GLOBAL_LOAD_B128         20, 1, 6, 0
    R4_GLOBAL_LOAD_B128         24, 1, 6, 3072
    R4_GLOBAL_LOAD_B128         28, 1, 6, 6144
    R4_GLOBAL_LOAD_B128         32, 1, 6, 9216
    R4_S_WAIT_LOADCNT           0
%assign _k 0
%rep 16
    R4_V_ADD_F32_E32            (4 + _k), R_VSRC(4 + _k), (20 + _k)
%assign _k (_k + 1)
%endrep
    R4_S_SUB_CO_U32             25, 25, R_IMM(1)
    R4_S_CMP_EQ_U32             25, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b4_moe_lp
    R4_S_BRANCH                 .b4_up_done

.b4_sk_main:
    ; Optional fused split-K reduce for B=4 (bit3=S4, bit6=S3; split_stride=49152)
    R4_S_MOV_B32_LIT            24, 72
    R4_S_AND_B32                24, 29, 24
    R4_S_CMP_EQ_U32             24, R_IMM(0)
    R4_S_CBRANCH_SCC1           .b4_sk_done
    ; Split 1 (+49152)
    R4_GLOBAL_LOAD_B128         20, 1, 6, (49152 + 0)
    R4_GLOBAL_LOAD_B128         24, 1, 6, (49152 + 12288)
    R4_GLOBAL_LOAD_B128         28, 1, 6, (49152 + 24576)
    R4_GLOBAL_LOAD_B128         32, 1, 6, (49152 + 36864)
    R4_S_WAIT_LOADCNT           0
%assign _k 0
%rep 16
    R4_V_ADD_F32_E32            (4 + _k), R_VSRC(4 + _k), (20 + _k)
%assign _k (_k + 1)
%endrep
    ; Split 2 (+98304)
    R4_GLOBAL_LOAD_B128         20, 1, 6, (98304 + 0)
    R4_GLOBAL_LOAD_B128         24, 1, 6, (98304 + 12288)
    R4_GLOBAL_LOAD_B128         28, 1, 6, (98304 + 24576)
    R4_GLOBAL_LOAD_B128         32, 1, 6, (98304 + 36864)
    R4_S_WAIT_LOADCNT           0
%assign _k 0
%rep 16
    R4_V_ADD_F32_E32            (4 + _k), R_VSRC(4 + _k), (20 + _k)
%assign _k (_k + 1)
%endrep
    R4_COLL_S_BITCMP1_B32       29, R_IMM(3)        ; S=4?
    R4_S_CBRANCH_SCC0           .b4_sk_done
    ; Split 3 (+147456)
    R4_GLOBAL_LOAD_B128         20, 1, 6, (147456 + 0)
    R4_GLOBAL_LOAD_B128         24, 1, 6, (147456 + 12288)
    R4_GLOBAL_LOAD_B128         28, 1, 6, (147456 + 24576)
    R4_GLOBAL_LOAD_B128         32, 1, 6, (147456 + 36864)
    R4_S_WAIT_LOADCNT           0
%assign _k 0
%rep 16
    R4_V_ADD_F32_E32            (4 + _k), R_VSRC(4 + _k), (20 + _k)
%assign _k (_k + 1)
%endrep
.b4_sk_done:
    ; Optional fused up_proj add for B=4 (bit4=lo1536, bit5=hi1536, both=full3072)
    R4_S_AND_B32                24, 29, R_IMM(48)
    R4_S_CMP_EQ_U32             24, R_IMM(0)
    R4_S_CBRANCH_SCC1           .b4_up_done
    R4_S_CMP_EQ_U32             24, R_IMM(48)
    R4_S_CBRANCH_SCC1           .b4_up_tp1
    R4_S_CMP_EQ_U32             24, R_IMM(16)
    R4_S_CBRANCH_SCC0           .b4_up_hi
    R4_S_CMP_LT_U32             2, R_IMM(12)
    R4_S_CBRANCH_SCC0           .b4_up_done
    R4_V_MOV_B32_E32            37, R_VSRC(1)
    R4_S_BRANCH                 .b4_up_tp2_go
.b4_up_hi:
    R4_S_CMP_GE_U32             2, R_IMM(12)
    R4_S_CBRANCH_SCC0           .b4_up_done
    R4_S_MOV_B32_LIT            24, -6144
    R4_V_ADD_NC_U32_E32         37, 24, 1
.b4_up_tp2_go:
    R4_GLOBAL_LOAD_B128         20, 37, 34, 0
    R4_GLOBAL_LOAD_B128         24, 37, 34, 6144
    R4_GLOBAL_LOAD_B128         28, 37, 34, 12288
    R4_GLOBAL_LOAD_B128         32, 37, 34, 18432
    R4_S_WAIT_LOADCNT           0
%assign _k 0
%rep 16
    R4_V_ADD_F32_E32            (4 + _k), R_VSRC(4 + _k), (20 + _k)
%assign _k (_k + 1)
%endrep
    R4_S_BRANCH                 .b4_up_done
.b4_up_tp1:
    R4_GLOBAL_LOAD_B128         20, 1, 34, 0
    R4_GLOBAL_LOAD_B128         24, 1, 34, 12288
    R4_GLOBAL_LOAD_B128         28, 1, 34, 24576
    R4_GLOBAL_LOAD_B128         32, 1, 34, 36864
    R4_S_WAIT_LOADCNT           0
%assign _k 0
%rep 16
    R4_V_ADD_F32_E32            (4 + _k), R_VSRC(4 + _k), (20 + _k)
%assign _k (_k + 1)
%endrep
.b4_up_done:
    R4_S_CMP_EQ_U32             14, R_IMM(1)
    R4_S_CBRANCH_SCC1           .b4_tp1

    R4_COLL_S_BITCMP1_B32       29, R_IMM(2)        ; fp16_wire?
    R4_S_CBRANCH_SCC1           .b4_push_fp16

    ; --- B=4 FP32 Lamport push (48 or 60 KiB one-way) ---
    R4_S_LSHL_B32               24, 2, R_IMM(11)    ; wg_id * 2048
    R4_S_ADD_CO_U32             24, 18, 24
    R4_V_LSHLREV_B32_E32        39, R_IMM(4), 0     ; lane * 16
    R4_V_ADD_NC_U32_E32         2, 24, 39
    R4_S_WAIT_LOADCNT           0
    CANON_F32_4                 4
    CANON_F32_4                 8
    CANON_F32_4                 12
    CANON_F32_4                 16
    R4_COLL_GLOBAL_STORE_B128   2, 4,  8, 0,    R4_COLL_SYS_BYPASS
    R4_COLL_GLOBAL_STORE_B128   2, 8,  8, 512,  R4_COLL_SYS_BYPASS
    R4_COLL_GLOBAL_STORE_B128   2, 12, 8, 1024, R4_COLL_SYS_BYPASS
    R4_COLL_GLOBAL_STORE_B128   2, 16, 8, 1536, R4_COLL_SYS_BYPASS

    R4_S_CMP_EQ_U32             27, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b4_poll_f32
    PRELOAD_LOGITS_ONLY
    R4_S_WAIT_LOADCNT           0
    PRELOAD_S0
    COMPUTE_LOGITS_W_RET

.b4_poll_f32:
    R4_COLL_GLOBAL_LOAD_B128_SYS 20, 2, 10, 0
    R4_COLL_GLOBAL_LOAD_B128_SYS 24, 2, 10, 512
    R4_COLL_GLOBAL_LOAD_B128_SYS 28, 2, 10, 1024
    R4_COLL_GLOBAL_LOAD_B128_SYS 32, 2, 10, 1536
    R4_S_WAIT_LOADCNT           0
    R4_S_MOV_B32                28, R_IMM(0)
%assign _k 0
%rep 16
    R4_V_CMP_EQ_U32_E32         3, (20 + _k)
    R4_S_OR_B32                 28, 28, S_VCC_LO
%assign _k (_k + 1)
%endrep
    R4_S_CMP_EQ_U32             28, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b4_miss_f32

%assign _k 0
%rep 16
    R4_V_ADD_F32_E32            (4 + _k), R_VSRC(4 + _k), (20 + _k)
%assign _k (_k + 1)
%endrep
%assign _e 0
%rep 4
    R4_V_MOV_B32_E32            (20 + _e), 3
%assign _e (_e + 1)
%endrep
    R4_COLL_GLOBAL_STORE_B128   2, 20, 10, 0,    R4_COLL_SYS_BYPASS
    R4_COLL_GLOBAL_STORE_B128   2, 20, 10, 512,  R4_COLL_SYS_BYPASS
    R4_COLL_GLOBAL_STORE_B128   2, 20, 10, 1024, R4_COLL_SYS_BYPASS
    R4_COLL_GLOBAL_STORE_B128   2, 20, 10, 1536, R4_COLL_SYS_BYPASS
    R4_S_BRANCH                 .b4_epi

.b4_push_fp16:
    ; --- B=4 FP16 Lamport push (24 or 30 KiB one-way, 11-bit mantissa) ---
    R4_S_LSHL_B32               24, 2, R_IMM(10)    ; wg_id * 1024
    R4_S_ADD_CO_U32             24, 18, 24
    R4_V_LSHLREV_B32_E32        39, R_IMM(3), 0     ; lane * 8
    R4_V_ADD_NC_U32_E32         2, 24, 39
    R4_S_WAIT_LOADCNT           0
    PACK_FP16_4                 4,  20
    PACK_FP16_4                 8,  22
    PACK_FP16_4                 12, 24
    PACK_FP16_4                 16, 26
    R4_COLL_GLOBAL_STORE_B64    2, 20, 8, 0,   R4_COLL_SYS_BYPASS
    R4_COLL_GLOBAL_STORE_B64    2, 22, 8, 256, R4_COLL_SYS_BYPASS
    R4_COLL_GLOBAL_STORE_B64    2, 24, 8, 512, R4_COLL_SYS_BYPASS
    R4_COLL_GLOBAL_STORE_B64    2, 26, 8, 768, R4_COLL_SYS_BYPASS

    R4_S_CMP_EQ_U32             27, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b4_poll_f16
    PRELOAD_LOGITS_ONLY
    R4_S_WAIT_LOADCNT           0
    PRELOAD_S0
    COMPUTE_LOGITS_W_RET

.b4_poll_f16:
    R4_COLL_GLOBAL_LOAD_B64_SYS 20, 2, 10, 0
    R4_COLL_GLOBAL_LOAD_B64_SYS 22, 2, 10, 256
    R4_COLL_GLOBAL_LOAD_B64_SYS 24, 2, 10, 512
    R4_COLL_GLOBAL_LOAD_B64_SYS 26, 2, 10, 768
    R4_S_WAIT_LOADCNT           0
    R4_S_MOV_B32                28, R_IMM(0)
%assign _k 0
%rep 8
    R4_V_CMP_EQ_U32_E32         3, (20 + _k)
    R4_S_OR_B32                 28, 28, S_VCC_LO
%assign _k (_k + 1)
%endrep
    R4_S_CMP_EQ_U32             28, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b4_miss_f16

    ADD_UNPACK_FP16_4           4,  20
    ADD_UNPACK_FP16_4           8,  22
    ADD_UNPACK_FP16_4           12, 24
    ADD_UNPACK_FP16_4           16, 26
    R4_V_MOV_B32_E32            20, 3
    R4_V_MOV_B32_E32            21, 3
    R4_COLL_GLOBAL_STORE_B64    2, 20, 10, 0,   R4_COLL_SYS_BYPASS
    R4_COLL_GLOBAL_STORE_B64    2, 20, 10, 256, R4_COLL_SYS_BYPASS
    R4_COLL_GLOBAL_STORE_B64    2, 20, 10, 512, R4_COLL_SYS_BYPASS
    R4_COLL_GLOBAL_STORE_B64    2, 20, 10, 768, R4_COLL_SYS_BYPASS
    R4_S_BRANCH                 .b4_epi

.b4_tp1:
    R4_S_CMP_EQ_U32             27, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b4_tp1_w
    PRELOAD_LOGITS_S0
    R4_S_WAIT_LOADCNT           0
    COMPUTE_LOGITS_W_RET
    R4_S_BRANCH                 .b4_epi
.b4_tp1_w:
    R4_S_WAIT_LOADCNT           0

.b4_epi:
    R4_S_CMP_EQ_U32             27, R_IMM(0)
    R4_S_CBRANCH_SCC0           .b4_tail

    R4_COLL_S_BITCMP1_B32       29, R_IMM(1)
    R4_S_CBRANCH_SCC0           .b4_nobf
    BF16R_4                     4
    BF16R_4                     8
    BF16R_4                     12
    BF16R_4                     16
.b4_nobf:
    WIDE_WRITE_STORE            4, 0
    R4_GLOBAL_LOAD_B128         40, 1, 4, (36864 + 0)
    R4_GLOBAL_LOAD_B128         44, 1, 4, (36864 + 12288)
    R4_GLOBAL_LOAD_B128         48, 1, 4, (36864 + 24576)
    R4_S_WAIT_LOADCNT           0
    WIDE_WRITE_STORE            8, 36864
    R4_GLOBAL_LOAD_B128         40, 1, 4, (73728 + 0)
    R4_GLOBAL_LOAD_B128         44, 1, 4, (73728 + 12288)
    R4_GLOBAL_LOAD_B128         48, 1, 4, (73728 + 24576)
    R4_S_WAIT_LOADCNT           0
    WIDE_WRITE_STORE            12, 73728
    R4_GLOBAL_LOAD_B128         40, 1, 4, (110592 + 0)
    R4_GLOBAL_LOAD_B128         44, 1, 4, (110592 + 12288)
    R4_GLOBAL_LOAD_B128         48, 1, 4, (110592 + 24576)
    R4_S_WAIT_LOADCNT           0
    WIDE_WRITE_STORE            16, 110592
    R4_S_WAIT_STORECNT          0
    R4_S_ENDPGM

.b4_tail:
    R4_S_OR_B32                 28, 34, 35
    R4_S_CMP_EQ_U32             28, R_IMM(0)
    R4_S_CBRANCH_SCC1           .done
    R4_COLL_GLOBAL_STORE_B128   1, 4,  34, 0
    R4_COLL_GLOBAL_STORE_B128   1, 8,  34, 3072
    R4_COLL_GLOBAL_STORE_B128   1, 12, 34, 6144
    R4_COLL_GLOBAL_STORE_B128   1, 16, 34, 9216
    R4_S_WAIT_STORECNT          0
    R4_S_ENDPGM

.b4_miss_f32:
    R4_V_MOV_B32_E32            52, R_IMM(0)
    R4_COLL_GLOBAL_LOAD_B32_SYS 53, 52, 12, 0
    R4_COLL_S_GET_REALTIME      22
    R4_S_WAIT_KMCNT             0
    R4_S_SUB_CO_U32             24, 22, 20
    R4_COLL_S_SUB_CO_CI_U32     25, 23, 21
    R4_S_WAIT_LOADCNT           0
    R4_V_CMP_NE_U32_E32         R_IMM(0), 53
    R4_S_CBRANCH_VCCNZ          .done
    R4_S_CMP_EQ_U32             25, R_IMM(0)
    R4_S_CBRANCH_SCC0           .timeout
    R4_S_CMP_GE_U32             24, 16
    R4_S_CBRANCH_SCC1           .timeout
    R4_COLL_S_SLEEP             1
    R4_S_BRANCH                 .b4_poll_f32

.b4_miss_f16:
    R4_V_MOV_B32_E32            52, R_IMM(0)
    R4_COLL_GLOBAL_LOAD_B32_SYS 53, 52, 12, 0
    R4_COLL_S_GET_REALTIME      22
    R4_S_WAIT_KMCNT             0
    R4_S_SUB_CO_U32             24, 22, 20
    R4_COLL_S_SUB_CO_CI_U32     25, 23, 21
    R4_S_WAIT_LOADCNT           0
    R4_V_CMP_NE_U32_E32         R_IMM(0), 53
    R4_S_CBRANCH_VCCNZ          .done
    R4_S_CMP_EQ_U32             25, R_IMM(0)
    R4_S_CBRANCH_SCC0           .timeout
    R4_S_CMP_GE_U32             24, 16
    R4_S_CBRANCH_SCC1           .timeout
    R4_COLL_S_SLEEP             1
    R4_S_BRANCH                 .b4_poll_f16

.timeout:
    R4_S_MOV_B32                S_EXEC_LO, R_IMM(1)
    R4_V_MOV_B32_E32            54, R_IMM(1)
    R4_V_MOV_B32_E32            55, R_IMM(0)
    R4_COLL_GLOBAL_ATOMIC_CMPSWAP_B32_SYS 53, 52, 54, 12, 0
    R4_S_WAIT_LOADCNT           0
    R4_V_CMP_NE_U32_E32         R_IMM(0), 53
    R4_S_CBRANCH_VCCNZ          .done
    R4_V_MOV_B32_E32            5, 14
    R4_V_MOV_B32_E32            6, 15
    R4_V_MOV_B32_E32            7, 28
    R4_V_MOV_B32_E32            8, 18
    R4_V_MOV_B32_E32            9, 2
    R4_V_MOV_B32_E32            10, 24
    R4_V_MOV_B32_E32            11, R_IMM(0)
    R4_COLL_GLOBAL_STORE_B32_SYS 52, 5, 12, 4
    R4_COLL_GLOBAL_STORE_B64    52, 6, 12, 8, R4_COLL_SYS_BYPASS
    R4_COLL_GLOBAL_STORE_B128   52, 8, 12, 16, R4_COLL_SYS_BYPASS
.done:
    R4_S_WAIT_STORECNT          0
    R4_S_ENDPGM
