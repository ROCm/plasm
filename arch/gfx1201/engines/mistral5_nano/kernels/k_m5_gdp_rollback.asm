; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_gdp_rollback.asm - RDNA4 (gfx1201) Single-Dispatch
;   GDP-3 Snapshot Rollback for All 32 Linear-Attention Layers (MTP-3 Verify)
;
; Restores (S_mat, q_conv, k_conv, v_conv) for all 32 GDP layers from snapshot
; row `snap_row` (0, 1, or 2) back to live GDP state in ONE GPU dispatch
;
; Per-layer layout (H_loc = 12 for TP2, 24 for TP1):
;   live[g] at live_base + g * live_stride:
;     +0:                         S_mat   (sz_S = H_loc * 32768)
;     +sz_S:                      q_conv  (sz_q = H_loc * 1536)
;     +sz_S + sz_q:               k_conv  (sz_k = H_loc * 4608)
;     +sz_S + sz_q + sz_k:        v_conv  (sz_v = H_loc * 2304)
;   snap[g] at snap_base + g * snap_stride:
;     +0:                         snap_S[4] (each sz_S)
;     +4*sz_S:                    snap_q[4] (each sz_q)
;     +4*(sz_S + sz_q):           snap_k[4] (each sz_k)
;     +4*(sz_S + sz_q + sz_k):    snap_v[4] (each sz_v)
;
; Kernarg (32B):
;   +0x00: u64 live_base
;   +0x08: u64 snap_base
;   +0x10: u32 H_loc        (12 or 24)
;   +0x14: u32 snap_row     (0, 1, or 2)
;   +0x18: u32 live_stride  (e.g. 524288 TP2 / 1048576 TP1)
;   +0x1C: u32 snap_stride  (e.g. 2097152 TP2 / 4194304 TP1)
; Launch: grid_x = 128 * 256 (32 layers x 4 WGs/layer), block_x = 256, lds = 0
; VGPRs: 16 (v0..v15)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"

RDNA4_KERNEL_DESC 256, 32, 0, 16, 0, 0x80
times (256 - 64) db 0

%macro S_ADD64_U32 3
    R4_S_ADD_CO_U32      %1, %1, %3
    R4_S_ADD_CO_CI_U32   (%1 + 1), (%1 + 1), R_IMM(0)
%endmacro

; Copy region of size_s bytes from [src_s:src_s+1] to [dst_s:dst_s+1]
; v1 = init_off = (wg_sub * 256 + tid) * 16, s28 = 16384 (step)
%macro COPY_REGION 4                ; dst_s, src_s, size_s, tag
    R4_V_MOV_B32_E32     2, R_VSRC(1)
.lp_%[%4]:
    R4_V_CMP_GT_U32_E32  %3, 2
    R4_S_AND_SAVEEXEC_B32 29, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done_%[%4]
    R4_GLOBAL_LOAD_B128  4, 2, %2, 0
    R4_S_WAIT_LOADCNT    0
    R4_COLL_GLOBAL_STORE_B128 2, 4, %1, 0
    R4_S_MOV_B32         S_EXEC_LO, 29
    R4_V_ADD_NC_U32_E32  2, 28, 2
    R4_S_BRANCH          .lp_%[%4]
.done_%[%4]:
    R4_S_MOV_B32         S_EXEC_LO, 29
%endmacro

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid_x (0..127)
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=live, s[6:7]=snap, s8=H_loc, s9=snap_row, s10=live_stride, s11=snap_stride
    R4_S_WAIT_KMCNT      0

    ; g = tgid_x >> 2, wg_sub = tgid_x & 3
    R4_S_LSHR_B32        12, 2, R_IMM(2)            ; s12 = g (0..31)
    R4_S_AND_B32         13, 2, R_IMM(3)            ; s13 = wg_sub (0..3)

    ; v1 = (wg_sub * 256 + tid) * 16
    R4_S_LSHL_B32        14, 13, R_IMM(8)
    R4_V_ADD_NC_U32_E32  1, 14, 0
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 1
    R4_S_MOV_B32_LIT     28, 16384                  ; 4 * 256 * 16

    ; Advance live_base += g * live_stride, snap_base += g * snap_stride
    R4_S_MUL_I32         14, 12, 10
    S_ADD64_U32          4, 4, 14
    R4_S_MUL_I32         14, 12, 11
    S_ADD64_U32          6, 6, 14

    ; Compute sizes: s16=sz_S, s17=sz_q, s18=sz_k, s19=sz_v
    R4_S_LSHL_B32        16, 8, R_IMM(15)           ; H_loc * 32768
    R4_S_MOV_B32_LIT     20, 1536
    R4_S_MUL_I32         17, 8, 20                  ; H_loc * 1536
    R4_S_MOV_B32_LIT     20, 4608
    R4_S_MUL_I32         18, 8, 20                  ; H_loc * 4608
    R4_S_MOV_B32_LIT     20, 2304
    R4_S_MUL_I32         19, 8, 20                  ; H_loc * 2304

    ; 1. S_mat: dst=live, src=snap + snap_row*sz_S
    R4_S_MOV_B32         22, 6
    R4_S_MOV_B32         23, 7
    R4_S_MUL_I32         20, 9, 16
    S_ADD64_U32          22, 22, 20
    COPY_REGION          4, 22, 16, smat

    ; Advance live += sz_S, snap += 4*sz_S
    S_ADD64_U32          4, 4, 16
    R4_S_LSHL_B32        20, 16, R_IMM(2)
    S_ADD64_U32          6, 6, 20

    ; 2. q_conv: dst=live, src=snap + snap_row*sz_q
    R4_S_MOV_B32         22, 6
    R4_S_MOV_B32         23, 7
    R4_S_MUL_I32         20, 9, 17
    S_ADD64_U32          22, 22, 20
    COPY_REGION          4, 22, 17, qconv

    ; Advance live += sz_q, snap += 4*sz_q
    S_ADD64_U32          4, 4, 17
    R4_S_LSHL_B32        20, 17, R_IMM(2)
    S_ADD64_U32          6, 6, 20

    ; 3. k_conv: dst=live, src=snap + snap_row*sz_k
    R4_S_MOV_B32         22, 6
    R4_S_MOV_B32         23, 7
    R4_S_MUL_I32         20, 9, 18
    S_ADD64_U32          22, 22, 20
    COPY_REGION          4, 22, 18, kconv

    ; Advance live += sz_k, snap += 4*sz_k
    S_ADD64_U32          4, 4, 18
    R4_S_LSHL_B32        20, 18, R_IMM(2)
    S_ADD64_U32          6, 6, 20

    ; 4. v_conv: dst=live, src=snap + snap_row*sz_v
    R4_S_MOV_B32         22, 6
    R4_S_MOV_B32         23, 7
    R4_S_MUL_I32         20, 9, 19
    S_ADD64_U32          22, 22, 20
    COPY_REGION          4, 22, 19, vconv

    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
