; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_init_wide.asm - RDNA4 (gfx1201) Broadcast
;   Embedding f32[rows, 3072] -> Wide-Residual Streams f32[rows, 3, 3072]
;
; Kernarg (32B):
;   +0x00: u64 streams  (f32[rows, 3, D], stride 3*D*4/row)
;   +0x08: u64 emb      (f32[rows, D], stride D*4/row)
;   +0x10: u32 rows
;   +0x14: u32 D        (0 -> 3072 Nano; 5632 Flash; any multiple of 128)
;   +0x18: u64 reserved2
; Launch: grid_x = rows * 256, block_x = 256, lds_bytes = 0
; VGPRs: 16 (v0..v15)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"

RDNA4_KERNEL_DESC 256, 32, 0, 16, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = row
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=streams, s[6:7]=emb, s8=rows, s9=D
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 8
    R4_S_CBRANCH_SCC0    .exit

    ; Default D = 3072 when s9 == 0
    R4_S_CMP_EQ_U32      9, R_IMM(0)
    R4_S_CBRANCH_SCC0    .dim_ok
    R4_S_MOV_B32_LIT     9, 3072
.dim_ok:
    R4_S_LSHL_B32        11, 9, R_IMM(2)            ; s11 = row_bytes = D * 4
    R4_S_MUL_I32         12, 11, R_IMM(3)           ; s12 = 3 * row_bytes

    ; Advance streams += row * 3*D*4, emb += row * D*4
    R4_S_MUL_I32         10, 2, 12
    R4_S_ADD_CO_U32      4, 4, 10
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    R4_S_MUL_I32         10, 2, 11
    R4_S_ADD_CO_U32      6, 6, 10
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    ; Stream 1 and Stream 2 base pointers
    R4_S_ADD_CO_U32      14, 4, 11
    R4_S_ADD_CO_CI_U32   15, 5, R_IMM(0)
    R4_S_ADD_CO_U32      16, 14, 11
    R4_S_ADD_CO_CI_U32   17, 15, R_IMM(0)

    ; Loop off = tid * 16; off < row_bytes; off += 4096
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_S_MOV_B32_LIT     13, 4096
.lp:
    R4_V_CMP_GT_U32_E32  11, 1
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_GLOBAL_LOAD_B128  4, 1, 6, 0
    R4_S_WAIT_LOADCNT    0
    R4_COLL_GLOBAL_STORE_B128 1, 4, 4,  0
    R4_COLL_GLOBAL_STORE_B128 1, 4, 14, 0
    R4_COLL_GLOBAL_STORE_B128 1, 4, 16, 0
    R4_S_MOV_B32         S_EXEC_LO, 18
    R4_V_ADD_NC_U32_E32  1, 13, 1
    R4_S_BRANCH          .lp
.done:
    R4_S_MOV_B32         S_EXEC_LO, 18
    R4_S_WAIT_STORECNT   0

.exit:
    R4_S_ENDPGM
