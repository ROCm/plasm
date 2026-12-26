; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_quant_x_q8_1.asm - RDNA4 (gfx1201) F32 -> Q8_1
;   Activation Quantizer for 2-Bit LM Head Screen (K=3072 = 96 blocks/tok)
;
; Block layout (40 bytes per 32-element block -> 3,840 bytes/tok):
;   +0..+3:  f32 dx  (= amax / 127.0f)
;   +4..+7:  f32 sx  (= dx * sum(q[0..31]))
;   +8..+39: i8 q[32]
;
; Kernarg (32B):
;   +0x00: u64 out_q8_1  (n_tok * 3840 bytes)
;   +0x08: u64 in_f32    (n_tok * 12288 bytes)
;   +0x10: u32 n_tok     (1..4)
;   +0x14: u32 reserved
; Launch: block_x = 32 (1 Wave32 per 32-elem block), grid_x = n_tok * 96 * 32
; VGPRs: 16 (v0..v15), LDS: 0
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"

RDNA4_KERNEL_DESC 256, 32, 0, 16, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = blk_id (0 .. n_tok*96 - 1)
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out, s[6:7]=in, s8=n_tok
    R4_S_WAIT_KMCNT      0

    ; out += blk_id * 40, in += blk_id * 128
    R4_S_MUL_I32         10, 2, R_IMM(40)
    R4_S_ADD_CO_U32      4, 4, 10
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_LSHL_B32        10, 2, R_IMM(7)
    R4_S_ADD_CO_U32      6, 6, 10
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; v1 = lane * 4
    R4_GLOBAL_LOAD_B32   2, 1, 6, 0                 ; v2 = x[lane]
    R4_S_WAIT_LOADCNT    0

    ; Wave32 amax(|x|) -> v3; track NaN across wave in s17 so NaN is never swallowed
    R4_S_MOV_B32_LIT     11, 0x7FFFFFFF
    R4_S_MOV_B32_LIT     16, 0x7F800000
    R4_S_MOV_B32_LIT     18, 0x7FC00000
    R4_V_AND_B32_E32     3, 11, 2
    R4_V_CMP_LT_U32_E32  16, 3                      ; vcc_lo != 0 iff any lane is NaN
    R4_S_MOV_B32         17, S_VCC_LO
    R4_V_MAX_NUM_F32_DPP 3, 3, 3, 0x00B1
    R4_V_MAX_NUM_F32_DPP 3, 3, 3, 0x004E
    R4_V_MAX_NUM_F32_DPP 3, 3, 3, 0x0164
    R4_V_MAX_NUM_F32_DPP 3, 3, 3, 0x0168
    R4_V_XOR_B32_E32     4, R_IMM(16), 0
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 4
    R4_DS_BPERMUTE_B32   5, 4, 3
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 3, R_VSRC(3), 5            ; v3 = amax (uniform)

    ; dx = amax * (1/127.0f) -> v5 (or qNaN if any input lane was NaN)
    ; inv = (amax > 0) ? (127.0f / amax) : 0 -> v6
    R4_S_MOV_B32_LIT     12, 0x3C010204             ; 1.0f / 127.0f
    R4_S_MOV_B32_LIT     13, 0x42FE0000             ; 127.0f
    R4_V_MUL_F32_E32     5, 12, 3                   ; dx
    R4_S_CMP_EQ_U32      17, R_IMM(0)
    R4_S_CBRANCH_SCC1    .dx_no_nan
    R4_V_MOV_B32_E32     5, 18                      ; propagate qNaN in block scale dx
.dx_no_nan:
    R4_V_RCP_F32_E32     6, R_VSRC(3)
    R4_V_MUL_F32_E32     6, 13, 6                   ; 127.0f / amax
    R4_V_CMP_LT_F32_E32  R_IMM(0), 3
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_V_CNDMASK_B32_E32 6, R_VSRC(7), 6

    ; qi = clamp(rint(x * inv), -127, 127); preserve NaN instead of turning into -127
    R4_V_MUL_F32_E32     7, R_VSRC(2), 6
    R4_V_RNDNE_F32_E32   7, R_VSRC(7)
    R4_V_AND_B32_E32     8, 11, 7
    R4_S_MOV_B32_LIT     14, 0xC2FE0000             ; -127.0f
    R4_V_MAX_NUM_F32_E32 7, 14, 7
    R4_V_MIN_NUM_F32_E32 7, 13, 7
    R4_V_CMP_LT_U32_E32  16, 8                      ; is NaN?
    R4_V_MOV_B32_E32     9, 18                      ; qNaN
    R4_V_CNDMASK_B32_E32 7, R_VSRC(7), 9

    ; sum_q = wave32_sum_f32(qi) -> sx = dx * sum_q in v6
    R4_V_MOV_B32_E32     8, R_VSRC(7)
    R4_WAVE32_SUM_F32    8, 9
    R4_V_MUL_F32_E32     6, R_VSRC(5), 8            ; v6 = sx (lane 0 valid)

    ; Lane 0 stores {v5=dx, v6=sx} at out+0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 15, S_VCC_LO
    R4_V_MOV_B32_E32     9, R_IMM(0)
    R4_GLOBAL_STORE_B64  9, 5, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 15

    ; Convert qi -> i32, mask low byte, pack 4 bytes per quad via DPP -> 8 stores of b32
    R4_V_CVT_I32_F32_E32 7, R_VSRC(7)
    R4_S_MOV_B32_LIT     11, 0xFF
    R4_V_AND_B32_E32     7, 11, 7
    R4_V_AND_B32_E32     8, R_IMM(3), 0
    R4_V_LSHLREV_B32_E32 8, R_IMM(3), 8             ; (lane & 3) * 8
    R4_V_LSHLREV_B32_E32 7, R_VSRC(8), 7
    R4_V_MOV_B32_DPP     9, 7, 0x00B1
    R4_V_OR_B32_E32      7, R_VSRC(7), 9
    R4_V_MOV_B32_DPP     9, 7, 0x004E
    R4_V_OR_B32_E32      7, R_VSRC(7), 9

    ; Lanes 0,4,8,12,16,20,24,28 write packed i8x4 at out + 8 + lane
    R4_V_AND_B32_E32     8, R_IMM(3), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 8
    R4_S_AND_SAVEEXEC_B32 15, S_VCC_LO
    R4_GLOBAL_STORE_B32  0, 7, 4, 8
    R4_S_MOV_B32         S_EXEC_LO, 15
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
