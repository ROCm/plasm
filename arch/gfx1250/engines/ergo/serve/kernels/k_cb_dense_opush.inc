; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; k_cb_dense_opush.inc - pre-include (nasm -p) that turns a k_cb_dense_wo_* image with a BF16 store epilogue (EPI 0) into
; its owner-push build k_cb_dense_*_opush: quarter r of the output (columns 2048 r .. + 2047) goes to the reduce-scatter
; inbox of GPU r only, as rows of 4 KiB, for k_cb_ar2p_tail_tp4_ergo.
;
; Kernarg +0x18 .. +0x37 (Inbox0..3, unused by the plain images) = where this GPU's partial starts in the inbox of GPU
; 0..3 (the own one included); +0x00 (Y) must be 0, so that the image's 64-bit store addresses are byte offsets
; row * 16 KiB + 2 * column. A workgroup's columns (BLOCK_N = 128, 256 bytes) lie in one quarter, so all its lanes have
; one destination. The address pair is recomputed by the image before every store: it is changed in place here.
; x + 0.0 turns -0.0 into +0.0: 0x8000 means "not arrived" in the inbox. s[80:89] and m0 are free in these images.
%ifndef K_CB_DENSE_OPUSH_INC
%define K_CB_DENSE_OPUSH_INC
%define G1250_S_LOAD_B32        DGP_S_LOAD_B32
%define G1250_GLOBAL_STORE_B128 DGP_GLOBAL_STORE_B128

%macro DGP_S_LOAD_B32 3-5 S_NULL, 0
%ifndef DGP_BASES
%define DGP_BASES
%if (%2) != 0
%error "the first s_load_b32 does not read the kernarg segment"
%endif
    G1250_ENC_SMEM 0x3, 80, 0, 0x18, S_NULL, M_NV   ; s_load_b256 s[80:87] = Inbox0..3, waited for with this load
%endif
    G1250_ENC_SMEM 0x0, %1, %2, %3, %4, %5
%endmacro

%macro DGP_GLOBAL_STORE_B128 3-5 0, 0
%if (%3) == S_NULL
%if (%4) != 0
%error "unexpected offset in a final store"
%endif
    %assign %%i 0
    %rep 4
    dd (0xCC234000 | (((%2) + %%i) & 0xFF))         ; v_pk_add_bf16 d, d, 0
    dd (0x1A000000 | (R_IMM(0) << 9) | R_VSRC((%2) + %%i))
    %assign %%i %%i + 1
    %endrep
    G1250_V_READFIRSTLANE_B32 88, R_VSRC(%1)
    G1250_V_LSHRREV_B32_E32 ((%1) + 1), R_IMM(2), (%1)
    dd (0xD6120000 | ((%1) & 0xFF))                 ; v_bfi_b32 a, 0xfff, a, a >> 2: row * 4 KiB + column byte in the quarter
    dd (255 | (R_VSRC(%1) << 9) | (R_VSRC((%1) + 1) << 18))
    dd 0x00000FFF
    G1250_S_WAIT_ALU 0x019e                         ; va_vdst(0) va_sdst(0) sa_sdst(0)
    R4_S_LSHR_B32        88, 88, R_IMM(11)
    R4_S_AND_B32         125, 88, R_IMM(6)          ; m0 = 2 * quarter
    dd (0xBE804100 | (88 << 16) | 80)               ; s_movrels_b64 s[88:89], s[80:81]
    G1250_S_WAIT_ALU 0x019e
    G1250_ENC_VGLOBAL 0x1d, 0, %1, %2, 88, 0, (M_SCOPE_SYS | M_TH(3))
    G1250_S_WAIT_ALU 0xff83                         ; vm_vsrc(0)
%else
    G1250_ENC_VGLOBAL 0x1d, 0, %1, %2, %3, %4, %5
%endif
%endmacro
%endif
