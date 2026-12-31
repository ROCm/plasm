; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen4-stq/kernels/k_q4stq_exp_gather.asm
; Gathers per-unique-expert STQ PAIR1 pointers and rates for decode/verify
; from the layer's Q4ExpDesc[256] VRAM table (96 B/entry).
;
; Kernarg (128B):
;   +0x00: u64 uniq_ids       (u32[64], 0xFFFFFFFF = unused)
;   +0x08: u64 exp_table      (Q4ExpDesc[256], 96 B/entry)
;   +0x10: u64 gate_ptrs      (u64[64])
;   +0x18: u64 up_ptrs        (u64[64])
;   +0x20: u64 dn_ptrs        (u64[64])
;   +0x28: u64 gate_suh_ptrs  (u64[64])
;   +0x30: u64 gate_svh_ptrs  (u64[64])
;   +0x38: u64 up_suh_ptrs    (u64[64])
;   +0x40: u64 up_svh_ptrs    (u64[64])
;   +0x48: u64 dn_suh_ptrs    (u64[64])
;   +0x50: u64 dn_svh_ptrs    (u64[64])
;   +0x58: u64 gate_n         (u32[64])
;   +0x60: u64 up_n           (u32[64])
;   +0x68: u64 dn_n           (u32[64])
;   +0x70: u32 max_u          (<= 64, e.g. 8 or 32)
;   +0x74: u32 reserved
;
; Launch: block_x = 64, grid_x = 64, lds_bytes = 0, VGPRs = 24
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"

RDNA4_KERNEL_DESC 256, 128, 0, 24, 0, 0x80
times (256 - 64) db 0

    ; Load kernargs into SGPRs
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=u_ids, s[6:7]=tbl, s[8:9]=g_p, s[10:11]=u_p
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=d_p, s[14:15]=g_suh, s[16:17]=g_svh, s[18:19]=u_suh
    R4_S_LOAD_B256       20, 0, 64                  ; s[20:21]=u_svh, s[22:23]=d_suh, s[24:25]=d_svh, s[26:27]=g_n
    R4_S_LOAD_B128       28, 0, 96                  ; s[28:29]=u_n, s[30:31]=d_n
    R4_S_LOAD_B32        32, 0, 112                 ; s32 = max_u
    R4_S_WAIT_KMCNT      0

    ; v0 = u (0..63), v1 = u*4, v2 = u*8
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0

    ; Default outputs to zero for inactive lanes
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_IMM(0)

    ; Check u < max_u
    R4_V_CMP_GT_U32_E32  32, 0
    R4_S_MOV_B32         34, S_EXEC_LO
    R4_S_AND_B32         S_EXEC_LO, 34, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .store_zeros

    ; Load eid = uniq_ids[u]
    R4_GLOBAL_LOAD_B32   3, 1, 4, 0
    R4_S_WAIT_LOADCNT    0

    ; Valid iff eid < 256
    R4_S_MOV_B32_LIT     33, 256
    R4_V_CMP_GT_U32_E32  33, 3
    R4_S_AND_B32         S_EXEC_LO, S_EXEC_LO, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .store_zeros

    ; Compute byte offset eid * 96 = (eid * 3) << 5 in v6
    R4_V_LSHL_ADD_U32    6, R_VSRC(3), R_IMM(1), R_VSRC(3)
    R4_V_LSHLREV_B32_E32 6, R_IMM(5), 6

    ; Load Q4ExpDesc fields (g_tr, u_tr, d_tr, g_suh, g_svh, u_suh, u_svh, d_suh, d_svh, g_n, u_n, d_n)
    R4_GLOBAL_LOAD_B128  8,  6, 6, 0                ; v[8:9]=g_tr, v[10:11]=u_tr
    R4_GLOBAL_LOAD_B128  12, 6, 6, 16               ; v[12:13]=d_tr, v[14:15]=g_suh
    R4_GLOBAL_LOAD_B128  16, 6, 6, 32               ; v[16:17]=g_svh, v[18:19]=u_suh
    R4_S_WAIT_LOADCNT    0

    R4_GLOBAL_STORE_B64  2, 8,  8,  0               ; gate_ptrs[u]
    R4_GLOBAL_STORE_B64  2, 10, 10, 0               ; up_ptrs[u]
    R4_GLOBAL_STORE_B64  2, 12, 12, 0               ; dn_ptrs[u]
    R4_GLOBAL_STORE_B64  2, 14, 14, 0               ; gate_suh_ptrs[u]
    R4_GLOBAL_STORE_B64  2, 16, 16, 0               ; gate_svh_ptrs[u]
    R4_GLOBAL_STORE_B64  2, 18, 18, 0               ; up_suh_ptrs[u]

    R4_GLOBAL_LOAD_B128  8,  6, 6, 48               ; v[8:9]=u_svh, v[10:11]=d_suh
    R4_GLOBAL_LOAD_B128  12, 6, 6, 64               ; v[12:13]=d_svh, v14=g_n, v15=u_n
    R4_GLOBAL_LOAD_B32   16, 6, 6, 80               ; v16=d_n
    R4_S_WAIT_LOADCNT    0

    R4_GLOBAL_STORE_B64  2, 8,  20, 0               ; up_svh_ptrs[u]
    R4_GLOBAL_STORE_B64  2, 10, 22, 0               ; dn_suh_ptrs[u]
    R4_GLOBAL_STORE_B64  2, 12, 24, 0               ; dn_svh_ptrs[u]
    R4_GLOBAL_STORE_B32  1, 14, 26, 0               ; gate_n[u]
    R4_GLOBAL_STORE_B32  1, 15, 28, 0               ; up_n[u]
    R4_GLOBAL_STORE_B32  1, 16, 30, 0               ; dn_n[u]

.store_zeros:
    ; For lanes that were NOT valid (34 & ~S_EXEC_LO), zero gate_ptrs[u] and dn_ptrs[u]
    R4_S_AND_NOT1_B32    S_EXEC_LO, 34, S_EXEC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_GLOBAL_STORE_B64  2, 4,  8,  0               ; gate_ptrs[u] = 0
    R4_GLOBAL_STORE_B64  2, 4,  12, 0               ; dn_ptrs[u] = 0
.done:
    R4_S_ENDPGM
