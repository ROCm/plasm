; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_lmhead_reduce_tp.asm - RDNA4 (gfx1201)
;   TP-Aware Per-WG Argmax Partial Reducer for k_m5_i8w32_lmhead
;
; Reduces H partial (val, idx) pairs per token into {f32 max_val, u32 global_idx}
; written directly to coherent GTT (out_pair[t]) with SYS_BYPASS
; Adds vocab_offset (0 for GPU0, 131072 for GPU1) to winning index.
;
; Kernarg (48B):
;   +0x00: u64 out_pair        ({f32 val, u32 global_idx}[n_tok], 8B/tok)
;   +0x08: u64 in_val_f32      (f32[n_tok, H])
;   +0x10: u64 in_idx_u32      (u32[n_tok, H], or 0 for implicit 0..H-1)
;   +0x18: u32 H               (num_wg, e.g. 512 or 1024)
;   +0x1C: u32 n_tok           (1..4)
;   +0x20: u32 vocab_offset    (0 for GPU0, 131072 for GPU1)
;   +0x24: u32 reserved
;   +0x28: u64 reserved2
; Launch: block_x = 32 (1 Wave32), grid_x = n_tok * 32, lds_bytes = 0
; VGPRs: 16 (v0..v15)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"

RDNA4_KERNEL_DESC 256, 48, 0, 16, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = token t
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out_pair, s[6:7]=in_val, s[8:9]=in_idx, s10=H, s11=n_tok
    R4_S_LOAD_B32        15, 0, 32                  ; s15 = vocab_offset
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 11
    R4_S_CBRANCH_SCC0    .exit

    R4_S_OR_B32          16, 8, 9                   ; s16 != 0 iff in_idx != 0
    R4_S_MUL_I32         12, 2, 10
    R4_S_LSHL_B32        12, 12, R_IMM(2)
    R4_S_ADD_CO_U32      6, 6, 12
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC1    .idx_off_done
    R4_S_ADD_CO_U32      8, 8, 12
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
.idx_off_done:

    R4_V_AND_B32_E32     1, R_IMM(31), 0
    R4_V_MOV_B32_LIT     2, 0xF1000000              ; -1e30f
    R4_V_MOV_B32_E32     3, R_IMM(0)

    R4_S_MOV_B32         13, R_IMM(0)
.scan_lp:
    R4_V_ADD_NC_U32_E32  4, 13, 1
    R4_V_CMP_GT_U32_E32  10, 4
    R4_S_AND_SAVEEXEC_B32 14, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .scan_skip
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 4
    R4_GLOBAL_LOAD_B32   6, 5, 6, 0
    R4_V_MOV_B32_E32     7, R_VSRC(4)               ; implicit idx = i
    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC1    .idx_ld_done
    R4_GLOBAL_LOAD_B32   7, 5, 8, 0
.idx_ld_done:
    R4_S_WAIT_LOADCNT    0
    R4_V_CMP_GT_F32_E32  R_VSRC(6), 2
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), 6
    R4_V_CNDMASK_B32_E32 3, R_VSRC(3), 7
.scan_skip:
    R4_S_MOV_B32         S_EXEC_LO, 14
    R4_S_ADD_CO_U32      13, 13, R_IMM(32)
    R4_S_CMP_LT_U32      13, 10
    R4_S_CBRANCH_SCC1    .scan_lp

%macro ARGMAX_DPP 1
    R4_V_MOV_B32_DPP     6, 2, %1
    R4_V_MOV_B32_DPP     7, 3, %1
    R4_V_CMP_GT_F32_E32  R_VSRC(6), 2
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), 6
    R4_V_CNDMASK_B32_E32 3, R_VSRC(3), 7
%endmacro
    ARGMAX_DPP           0x00B1
    ARGMAX_DPP           0x004E
    ARGMAX_DPP           0x0164
    ARGMAX_DPP           0x0168

    R4_V_XOR_B32_E32     8, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 8, R_IMM(2), 8
    R4_DS_BPERMUTE_B32   6, 8, 2
    R4_DS_BPERMUTE_B32   7, 8, 3
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_GT_F32_E32  R_VSRC(6), 2
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), 6
    R4_V_CNDMASK_B32_E32 3, R_VSRC(3), 7

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 14, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .exit

    ; Add vocab_offset to winning local index and write {v2=val, v3=global_idx}
    R4_V_ADD_NC_U32_E32  3, 15, 3
    R4_S_LSHL_B32        12, 2, R_IMM(3)            ; t * 8 bytes
    R4_V_MOV_B32_E32     5, 12
    R4_COLL_GLOBAL_STORE_B64 5, 2, 4, 0, R4_COLL_SYS_BYPASS
    R4_S_WAIT_STORECNT   0

.exit:
    R4_S_ENDPGM
