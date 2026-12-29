; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; k_hy41_ihc_post.asm - 4-stream iHC writeback with optional sum & RMSNorm.
; Computes:
;   y = y1 [+ y2 if y2_ptr != 0]
;   if norm_w != 0: y = RMSNorm(y, norm_w, 1e-5)
;   h[t, c, d] += post[t, c] * y[d]   for c = 0..3, d = 0..3071
;
; Kernarg (64 B):
;   +0x00: u64 h_inout   ([B, 4, 3072] f32, updated in-place)
;   +0x08: u64 y1_in     ([B, 3072] f32)
;   +0x10: u64 y2_in     ([B, 3072] f32, or 0)
;   +0x18: u64 norm_w    ([3072] bf16, or 0)
;   +0x20: u64 post_in   ([B, 4] f32)
;   +0x28: u32 B
;   +0x2C: u32 reserved
;
; Launch: block_x = 256 (8 Wave32s), grid_x = B * 256, lds_bytes = 64
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "hy41_gpu_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 64, 48, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = token t
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=h, s[6:7]=y1, s[8:9]=y2, s[10:11]=norm_w
    R4_S_LOAD_B128       12, 0, 32                  ; s[12:13]=post, s14=B, s15=rsv
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 14
    R4_S_CBRANCH_SCC0    .exit

    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0            ; v2 = wave
    R4_V_READFIRSTLANE_B32 16, 2                    ; s16 = wave

    ; Advance h by t * 49152
    R4_S_MOV_B32_LIT     17, 49152
    R4_S_MUL_I32         18, 2, 17
    R4_S_MUL_HI_U32      19, 2, 17
    R4_S_ADD_CO_U32      4, 4, 18
    R4_S_ADD_CO_CI_U32   5, 5, 19

    ; Advance y1 and y2 (if non-null) by t * 12288
    R4_S_MOV_B32_LIT     20, 12288
    R4_S_MUL_I32         18, 2, 20
    R4_S_MUL_HI_U32      19, 2, 20
    R4_S_ADD_CO_U32      6, 6, 18
    R4_S_ADD_CO_CI_U32   7, 7, 19

    R4_S_OR_B32          21, 8, 9                   ; s21 = has_y2
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_y2_adv
    R4_S_ADD_CO_U32      8, 8, 18
    R4_S_ADD_CO_CI_U32   9, 9, 19
.no_y2_adv:

    ; Advance post by t * 16
    R4_S_LSHL_B32        18, 2, R_IMM(4)
    R4_S_LSHR_B32        19, 2, R_IMM(28)
    R4_S_ADD_CO_U32      12, 12, 18
    R4_S_ADD_CO_CI_U32   13, 13, 19

    ; Load y1 (and + y2) into v[32:43], accumulate sum(y^2) in v4
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0             ; v3 = tid * 16
    R4_V_MOV_B32_E32     4, R_IMM(0)
%assign _it 0
%rep 3
    R4_GLOBAL_LOAD_B128  (32 + _it * 4), 3, 6, (_it * 4096)
%assign _it (_it + 1)
%endrep
    R4_S_WAIT_LOADCNT    0

    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .skip_y2
%assign _it 0
%rep 3
    R4_GLOBAL_LOAD_B128  16, 3, 8, (_it * 4096)
    R4_S_WAIT_LOADCNT    0
%assign _k 0
%rep 4
    R4_V_ADD_F32_E32     (32 + _it * 4 + _k), R_VSRC(32 + _it * 4 + _k), (16 + _k)
%assign _k (_k + 1)
%endrep
%assign _it (_it + 1)
%endrep
.skip_y2:

    ; Optional RMSNorm if norm_w != 0
    R4_S_OR_B32          22, 10, 11
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .skip_norm

%assign _k 0
%rep 12
    R4_V_FMAC_F32_E32    4, R_VSRC(32 + _k), (32 + _k)
%assign _k (_k + 1)
%endrep

    R4_WAVE32_SUM_F32    4, 16
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_S_LSHL_B32        18, 16, R_IMM(2)
    R4_V_MOV_B32_E32     25, 18
    R4_DS_STORE_B32      25, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 24
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_DS_LOAD_B32       16, 25, 0
    R4_DS_LOAD_B32       17, 25, 4
    R4_DS_LOAD_B32       18, 25, 8
    R4_DS_LOAD_B32       19, 25, 12
    R4_DS_LOAD_B32       20, 25, 16
    R4_DS_LOAD_B32       21, 25, 20
    R4_DS_LOAD_B32       22, 25, 24
    R4_DS_LOAD_B32       23, 25, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     4,  R_VSRC(16), 20

    R4_V_MUL_F32_LIT     4, HY41_INV_3072_EXACT, 4
    R4_V_ADD_F32_LIT     4, HY41_RMS_EPS_F32, 4
    HY41_RSQ_NR_F32      5, 4, 26, 27               ; v5 = inv_rms

    R4_V_LSHLREV_B32_E32 12, R_IMM(3), 0            ; v12 = tid * 8
%assign _it 0
%rep 3
    R4_GLOBAL_LOAD_B64   16, 12, 10, (_it * 2048)
    R4_S_WAIT_LOADCNT    0
    HY41_UNPACK_BF16X2   18, 19, 16
    HY41_UNPACK_BF16X2   20, 21, 17
    R4_V_MUL_F32_E32     (32 + _it * 4 + 0), R_VSRC(32 + _it * 4 + 0), 5
    R4_V_MUL_F32_E32     (32 + _it * 4 + 1), R_VSRC(32 + _it * 4 + 1), 5
    R4_V_MUL_F32_E32     (32 + _it * 4 + 2), R_VSRC(32 + _it * 4 + 2), 5
    R4_V_MUL_F32_E32     (32 + _it * 4 + 3), R_VSRC(32 + _it * 4 + 3), 5
    R4_V_MUL_F32_E32     (32 + _it * 4 + 0), R_VSRC(32 + _it * 4 + 0), 18
    R4_V_MUL_F32_E32     (32 + _it * 4 + 1), R_VSRC(32 + _it * 4 + 1), 19
    R4_V_MUL_F32_E32     (32 + _it * 4 + 2), R_VSRC(32 + _it * 4 + 2), 20
    R4_V_MUL_F32_E32     (32 + _it * 4 + 3), R_VSRC(32 + _it * 4 + 3), 21
%assign _it (_it + 1)
%endrep

.skip_norm:
    ; Load post[t, 0..3] via SMEM (uniform across WG) -> s[24:27]
    R4_S_LOAD_B128       24, 12, 0
    R4_S_WAIT_KMCNT      0

    ; Update all 4 streams: h[t, c, d] += post[c] * y[d]
%assign _c 0
%rep 4
%assign _it 0
%rep 3
    R4_GLOBAL_LOAD_B128  16, 3, 4, (_c * 12288 + _it * 4096)
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    16, (24 + _c), (32 + _it * 4 + 0)
    R4_V_FMAC_F32_E32    17, (24 + _c), (32 + _it * 4 + 1)
    R4_V_FMAC_F32_E32    18, (24 + _c), (32 + _it * 4 + 2)
    R4_V_FMAC_F32_E32    19, (24 + _c), (32 + _it * 4 + 3)
    R4_GLOBAL_STORE_B128 3, 16, 4, (_c * 12288 + _it * 4096)
%assign _it (_it + 1)
%endrep
%assign _c (_c + 1)
%endrep

.exit:
    R4_S_ENDPGM
