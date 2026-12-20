; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_vram_copy.asm - RDNA4 (gfx1201) High-Bandwidth
;   PCIe GTT -> VRAM Copy Kernel (2x unrolled coalesced B128, 32 KiB/WG stride)
;
; Kernarg (32B):
;   +0x00: u64 dst_vram    (16B aligned)
;   +0x08: u64 src_gtt     (16B aligned, coherent GTT)
;   +0x10: u32 n_bytes     (multiple of 16)
;   +0x14: u32 reserved
;   +0x18: u64 reserved2
; Launch: block_x = 256, grid_x = 128 * 256 (32768 threads), lds_bytes = 0
; VGPRs: 16 (v0..v15)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"

RDNA4_KERNEL_DESC 256, 32, 0, 16, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = wg_id (0..127)
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=dst, s[6:7]=src, s8=n_bytes
    R4_S_WAIT_KMCNT      0

    ; v1 = (wg_id * 256 + tid) * 16
    R4_S_LSHL_B32        10, 2, R_IMM(8)
    R4_V_ADD_NC_U32_E32  1, 10, 0
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 1             ; v1 = byte offset
    R4_S_MOV_B32_LIT     11, 524288                 ; 128 * 256 * 16 = 512 KiB stride
    R4_S_MOV_B32_LIT     12, 1048576                ; 1 MiB (2x unrolled stride)

    ; 2x unrolled loop while off + 512 KiB < n_bytes
.lp2:
    R4_V_ADD_NC_U32_E32  2, 11, 1                   ; v2 = v1 + 512 KiB
    R4_V_CMP_GT_U32_E32  8, 2                       ; n_bytes > v2?
    R4_S_AND_SAVEEXEC_B32 14, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .tail
    R4_GLOBAL_LOAD_B128  4, 1, 6, 0
    R4_GLOBAL_LOAD_B128  8, 2, 6, 0
    R4_S_WAIT_LOADCNT    1
    R4_COLL_GLOBAL_STORE_B128 1, 4, 4, 0
    R4_S_WAIT_LOADCNT    0
    R4_COLL_GLOBAL_STORE_B128 2, 8, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 14
    R4_V_ADD_NC_U32_E32  1, 12, 1
    R4_S_BRANCH          .lp2

.tail:
    R4_S_MOV_B32         S_EXEC_LO, 14
    R4_V_CMP_GT_U32_E32  8, 1                       ; n_bytes > v1?
    R4_S_AND_SAVEEXEC_B32 14, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_GLOBAL_LOAD_B128  4, 1, 6, 0
    R4_S_WAIT_LOADCNT    0
    R4_COLL_GLOBAL_STORE_B128 1, 4, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 14

.done:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
