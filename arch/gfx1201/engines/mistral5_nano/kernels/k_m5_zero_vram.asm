; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_zero_vram.asm - RDNA4 (gfx1201) Fast VRAM Zero
;   Resets per-request GDP-3 live state (18.8 MiB/GPU) in VRAM.
;
; Kernarg (32B):
;   +0x00: u64 dst_vram    (16B aligned)
;   +0x08: u32 n_bytes     (multiple of 16)
;   +0x0C: u32 reserved
;   +0x10: u64 reserved2
;   +0x18: u64 reserved3
; Launch: block_x = 256, grid_x = 128 * 256 (32768 threads), lds_bytes = 0
; VGPRs: 8 (v0..v7)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"

RDNA4_KERNEL_DESC 256, 32, 0, 8, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = wg_id (0..127)
    R4_S_LOAD_B128       4, 0, 0                    ; s[4:5]=dst_vram, s6=n_bytes
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        10, 2, R_IMM(8)
    R4_V_ADD_NC_U32_E32  1, 10, 0
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 1             ; v1 = byte offset
    R4_S_MOV_B32_LIT     11, 524288                 ; 512 KiB grid stride

    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_IMM(0)
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)

.lp:
    R4_V_CMP_GT_U32_E32  6, 1                       ; n_bytes > v1?
    R4_S_AND_SAVEEXEC_B32 14, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_COLL_GLOBAL_STORE_B128 1, 4, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 14
    R4_V_ADD_NC_U32_E32  1, 11, 1
    R4_S_BRANCH          .lp

.done:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
