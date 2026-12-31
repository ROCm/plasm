; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_splitk_reduce.asm - RDNA4 (gfx1201) Split-K /
;   Split-U Partial Sum Reducer with Optional BF16R Rounding
;
; Sums S partial FP32 buffers (each of total_f32 floats, stride split_stride
; bytes) into out_f32[total_f32].
;
; Kernarg (48B; +0x20..+0x2F only read when flags & 4):
;   +0x00: u64 out_f32       (f32[total_f32])
;   +0x08: u64 in_f32        (f32[S, ...], stride split_stride bytes)
;   +0x10: u32 total_f32     (multiple of 4)
;   +0x14: u32 S             (number of splits >= 1)
;   +0x18: u32 split_stride  (bytes between splits)
;   +0x1C: u32 flags         (bit 0: bf16r, bit 1: clamped_relu2, bit 2: add_half)
;   +0x20: u64 add_ptr       (optional f32[B, 1536] or f32[B, 3072] to add)
;   +0x28: u32 add_mode      (1=rank0 lo half, 2=rank1 hi half, 3=full row)
;   +0x2C: u32 row_D         (0 -> 3072; Flash uses 5632)
; Launch: block_x = 64, grid_x = ((total_f32 + 255) / 256) * 64, lds_bytes = 0
; VGPRs: 16 (v0..v15)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"

RDNA4_KERNEL_DESC 256, 48, 0, 16, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = wg_id
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out, s[6:7]=in, s8=total_f32, s9=S, s10=split_stride, s11=flags
    R4_S_WAIT_KMCNT      0

    ; byte_off = (wg_id * 64 + tid) * 16
    R4_S_LSHL_B32        12, 2, R_IMM(6)            ; wg_id * 64
    R4_V_ADD_NC_U32_E32  1, 12, 0
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 1             ; v1 = byte_off
    R4_S_LSHL_B32        13, 8, R_IMM(2)            ; s13 = total_bytes = total_f32 * 4

    R4_V_CMP_GT_U32_E32  13, 1                      ; vcc = (total_bytes > byte_off)
    R4_S_AND_SAVEEXEC_B32 14, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .exit

    ; Zero accumulators v4..v7
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_IMM(0)
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)

    R4_S_MOV_B32         15, R_IMM(0)               ; s = 0
.lp:
    R4_GLOBAL_LOAD_B128  8, 1, 6, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     4, R_VSRC(4), 8
    R4_V_ADD_F32_E32     5, R_VSRC(5), 9
    R4_V_ADD_F32_E32     6, R_VSRC(6), 10
    R4_V_ADD_F32_E32     7, R_VSRC(7), 11
    R4_S_ADD_CO_U32      6, 6, 10
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      15, 15, R_IMM(1)
    R4_S_CMP_LT_U32      15, 9
    R4_S_CBRANCH_SCC1    .lp

    ; Optional fused add (flags & 4): adds up_proj[B, 1536] or [B, 3072] into half/full row
    R4_S_AND_B32         12, 11, R_IMM(4)
    R4_S_CMP_EQ_U32      12, R_IMM(0)
    R4_S_CBRANCH_SCC1    .chk_crelu
    R4_S_LOAD_B128       16, 0, 32                  ; s[16:17]=add_ptr, s18=add_mode, s19=row_D
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_EQ_U32      18, R_IMM(3)
    R4_S_CBRANCH_SCC0    .add_tp2
    ; TP=1 full row add at byte_off = v1
    R4_GLOBAL_LOAD_B128  8, 1, 16, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     4, R_VSRC(4), 8
    R4_V_ADD_F32_E32     5, R_VSRC(5), 9
    R4_V_ADD_F32_E32     6, R_VSRC(6), 10
    R4_V_ADD_F32_E32     7, R_VSRC(7), 11
    R4_S_BRANCH          .chk_crelu
.add_tp2:
    ; Compute row_wgs = (row_D ? row_D : 3072) / 256, half_wgs = row_wgs / 2
    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC0    .add_d_ok
    R4_S_MOV_B32_LIT     19, 3072
.add_d_ok:
    R4_S_LSHR_B32        22, 19, R_IMM(8)           ; s22 = row_wgs (12 Nano / 22 Flash)
    R4_S_LSHR_B32        23, 22, R_IMM(1)           ; s23 = half_wgs (6 Nano / 11 Flash)
    R4_S_MOV_B32         20, 2                      ; s20 = wg_id (rem)
    R4_S_MOV_B32         21, R_IMM(0)               ; s21 = row
.add_div_lp:
    R4_S_CMP_GE_U32      20, 22
    R4_S_CBRANCH_SCC0    .add_div_dn
    R4_S_SUB_CO_U32      20, 20, 22
    R4_S_ADD_CO_U32      21, 21, R_IMM(1)
    R4_S_BRANCH          .add_div_lp
.add_div_dn:
    R4_S_CMP_EQ_U32      18, R_IMM(1)
    R4_S_CBRANCH_SCC0    .add_hi
    R4_S_CMP_LT_U32      20, 23
    R4_S_CBRANCH_SCC0    .chk_crelu
    R4_S_BRANCH          .add_do
.add_hi:
    R4_S_CMP_GE_U32      20, 23
    R4_S_CBRANCH_SCC0    .chk_crelu
    R4_S_SUB_CO_U32      20, 20, 23
.add_do:
    ; add_byte_off = row * (row_D * 2) + (col_wg * 64 + tid) * 16
    R4_S_LSHL_B32        19, 19, R_IMM(1)           ; row_D * 2 = half_row_bytes
    R4_S_MUL_I32         19, 21, 19
    R4_S_LSHL_B32        20, 20, R_IMM(10)          ; col_wg * 1024
    R4_S_ADD_CO_U32      19, 19, 20
    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 0             ; tid * 16
    R4_V_ADD_NC_U32_E32  2, 19, 2
    R4_GLOBAL_LOAD_B128  8, 2, 16, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     4, R_VSRC(4), 8
    R4_V_ADD_F32_E32     5, R_VSRC(5), 9
    R4_V_ADD_F32_E32     6, R_VSRC(6), 10
    R4_V_ADD_F32_E32     7, R_VSRC(7), 11

.chk_crelu:
    ; Optional clamped_relu2 if flags & 2
    R4_S_AND_B32         12, 11, R_IMM(2)
    R4_S_CMP_EQ_U32      12, R_IMM(0)
    R4_S_CBRANCH_SCC1    .chk_bf16
    R4_S_MOV_B32_LIT     16, 0xBE38AA3B             ; -log2(e)/8
    R4_S_MOV_B32_LIT     17, 0x41800000             ; 16.0f
    R4_S_MOV_B32_LIT     18, 0x3D800000             ; 0.0625f
    R4_S_MOV_B32_LIT     19, 0x00007FFF             ; bf16 RNE bias
    R4_S_MOV_B32_LIT     20, 0xFFFF0000             ; bf16 mask
    M5_CLAMPED_RELU2_F32 4, 8, 9, 16, 17, 18, 19, 20
    M5_CLAMPED_RELU2_F32 5, 8, 9, 16, 17, 18, 19, 20
    M5_CLAMPED_RELU2_F32 6, 8, 9, 16, 17, 18, 19, 20
    M5_CLAMPED_RELU2_F32 7, 8, 9, 16, 17, 18, 19, 20
    R4_S_BRANCH          .store

.chk_bf16:
    ; Optional bf16r if flags & 1
    R4_S_AND_B32         12, 11, R_IMM(1)
    R4_S_CMP_EQ_U32      12, R_IMM(0)
    R4_S_CBRANCH_SCC1    .store
    R4_S_MOV_B32_LIT     16, 0x00007FFF
    R4_S_MOV_B32_LIT     17, 0xFFFF0000
%assign _i 0
%rep 4
    R4_V_BFE_U32         8, R_VSRC(4 + _i), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  8, 16, 8
    R4_V_ADD_NC_U32_E32  (4 + _i), R_VSRC(8), (4 + _i)
    R4_V_AND_B32_E32     (4 + _i), 17, (4 + _i)
%assign _i (_i + 1)
%endrep

.store:
    R4_COLL_GLOBAL_STORE_B128 1, 4, 4, 0
    R4_S_WAIT_STORECNT   0

.exit:
    R4_S_ENDPGM
