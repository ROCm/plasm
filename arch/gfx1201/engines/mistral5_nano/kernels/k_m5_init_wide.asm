; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_init_wide.asm - RDNA4 (gfx1201) Broadcast
;   Embedding f32[rows, 3072] -> Wide-Residual Streams f32[rows, 3, 3072]
;
; Kernarg (32B):
;   +0x00: u64 streams  (f32[rows, 3, 3072], stride 36864B/row)
;   +0x08: u64 emb      (f32[rows, 3072], stride 12288B/row)
;   +0x10: u32 rows
;   +0x14: u32 reserved
;   +0x18: u64 reserved2
; Launch: grid_x = rows * 256, block_x = 256, lds_bytes = 0
; VGPRs: 16 (v0..v15)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"

RDNA4_KERNEL_DESC 256, 32, 0, 16, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = row
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=streams, s[6:7]=emb, s8=rows
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 8
    R4_S_CBRANCH_SCC0    .exit

    ; Advance streams += row * 36864, emb += row * 12288
    R4_S_MOV_B32_LIT     10, 36864
    R4_S_MUL_I32         10, 2, 10
    R4_S_ADD_CO_U32      4, 4, 10
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    R4_S_MOV_B32_LIT     10, 12288
    R4_S_MUL_I32         10, 2, 10
    R4_S_ADD_CO_U32      6, 6, 10
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; v1 = tid * 16 (B128)

    ; Load 3 x B128 (12 floats/thread = 3072 floats/WG)
    R4_GLOBAL_LOAD_B128  4,  1, 6, 0
    R4_GLOBAL_LOAD_B128  8,  1, 6, 4096
    R4_GLOBAL_LOAD_B128  12, 1, 6, 8192
    R4_S_WAIT_LOADCNT    0

    ; Broadcast to streams 0, 1, 2
    R4_COLL_GLOBAL_STORE_B128 1, 4,  4, 0
    R4_COLL_GLOBAL_STORE_B128 1, 8,  4, 4096
    R4_COLL_GLOBAL_STORE_B128 1, 12, 4, 8192
    R4_COLL_GLOBAL_STORE_B128 1, 4,  4, 12288
    R4_COLL_GLOBAL_STORE_B128 1, 8,  4, 16384
    R4_COLL_GLOBAL_STORE_B128 1, 12, 4, 20480
    R4_COLL_GLOBAL_STORE_B128 1, 4,  4, 24576
    R4_COLL_GLOBAL_STORE_B128 1, 8,  4, 28672
    R4_COLL_GLOBAL_STORE_B128 1, 12, 4, 32768
    R4_S_WAIT_STORECNT   0

.exit:
    R4_S_ENDPGM
