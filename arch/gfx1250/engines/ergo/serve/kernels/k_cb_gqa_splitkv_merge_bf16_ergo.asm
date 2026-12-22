; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; ergo/serve/kernels/k_cb_gqa_splitkv_merge_bf16_ergo.asm
; Ergo (head_dim 128) FlashDecoding split-KV LSE merge -> RNE BF16. Merge only:
; NO per-head norm, NO sigmoid gate (Muse's k_cb_gqa_splitkv_merge_bf16.asm applies
; both). Pairs with k_cb_gqa_mixed_splitkv_fp8_ergo.asm (n_splits >= 1).
; 1 wave32 = 1 (token, q head); lane l owns dims 4l..4l+3.
;
; Kernarg (48 B) - Muse layout:
; +0x00: u64 out_bf16    bf16[M, q_heads_pg, 128]  (== [M, q_heads_pg * 128], o_proj input)
; +0x08: u64 O_part      f32[n_splits, M, q_heads_pg, 128]
; +0x10: u64 ml_part     f32[n_splits, M, q_heads_pg, 2]  (m, l), log2 domain
; +0x18: u64 _unused     (Muse attn_gate; ignored, pass 0)
; +0x20: u32 total_heads (M * q_heads_pg)
; +0x24: u32 n_splits    (>= 1)
; +0x28: u64 _pad
;
; Launch: block_x = 32, grid = total_heads workgroups (Muse: grid_x = total_heads * 32
;         threads), lds_bytes = 0, vgprs = 144.
; Math per head h: m* = max_k m_k; w_k = (l_k == 0) ? 0 : 2^(m_k - m*);
;   out[h, d] = bf16_rne( sum_k w_k O_k[h, d] / sum_k w_k l_k )
;   (splits accumulated in ascending k; l_k == 0 splits are skipped, never loaded)
; n_splits <= 32: one scalar (m, l) burst + one parallel O burst (v[16:143]).
; n_splits == 64: two vector gathers of m/l, 32-way maximum and two O bursts.
; Other n_splits > 32: original general fallback.
; ============================================================================
bits 64
%include "gfx1250_ext.inc"

%define WAIT_VA_VDST    G1250_S_WAIT_ALU 0x0f9f

GFX1250_KERNEL_DESC 256, 48, 0, 144, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = h
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out, s[6:7]=O_part, s[8:9]=ml_part, s[10:11]=unused
    R4_S_LOAD_B64        12, 0, 32                  ; s12=total_heads, s13=n_splits
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 12
    R4_S_CBRANCH_SCC1    .in_bounds
    R4_S_ENDPGM
.in_bounds:
    R4_S_LSHL_B32        14, 12, R_IMM(9)           ; s14 = O split stride = total_heads * 512
    R4_S_LSHL_B32        15, 12, R_IMM(3)           ; s15 = ml split stride = total_heads * 8

    R4_S_LSHL_B32        16, 2, R_IMM(8)            ; h * 256 (bf16 x 128)
    R4_S_ADD_CO_U32      4, 4, 16
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_LSHL_B32        16, 2, R_IMM(9)            ; h * 512 (f32 x 128)
    R4_S_ADD_CO_U32      6, 6, 16
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_LSHL_B32        16, 2, R_IMM(3)            ; h * 8
    R4_S_ADD_CO_U32      8, 8, 16
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; v1 = lane * 16 (f32x4)
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; v2 = lane * 8 (bf16x4)
    R4_V_MOV_B32_LIT     3, 0xFF800000              ; v3 = m* = -inf
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_IMM(0)
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_V_MOV_B32_E32     9, R_IMM(0)                ; v9 = l_tot
    WAIT_VA_VDST
    R4_S_MOV_B32         16, 6                      ; s[16:17] = cur O ptr
    R4_S_MOV_B32         17, 7
    R4_S_MOV_B32         18, 8                      ; s[18:19] = cur ml ptr
    R4_S_MOV_B32         19, 9

    R4_S_CMP_LT_U32      13, R_IMM(33)
    R4_S_CBRANCH_SCC0    .big

    ; ---- n_splits <= 32: scalar (m, l) burst into s[32 + 2k : 33 + 2k] ----
    R4_S_LOAD_B64        32, 18, 0
    %assign _k 1
    %rep 31
    R4_S_CMP_LT_U32      R_IMM(_k), 13
    R4_S_CBRANCH_SCC0    .sm_ld_done
    R4_S_ADD_CO_U32      18, 18, 15
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_S_LOAD_B64        (32 + _k * 2), 18, 0
    %assign _k _k + 1
    %endrep
.sm_ld_done:
    R4_S_WAIT_KMCNT      0

    ; Parallel O burst: split k -> v[16 + 4k : 19 + 4k] (skipped when l_k == 0)
    %assign _k 0
    %rep 32
    %if _k >= 1
    R4_S_CMP_LT_U32      R_IMM(_k), 13
    R4_S_CBRANCH_SCC0    .sm_iss_done
    %endif
    R4_S_CMP_EQ_U32      (33 + _k * 2), R_IMM(0)
    R4_S_CBRANCH_SCC1    .sm_iss_nxt_%[_k]
    R4_GLOBAL_LOAD_B128  (16 + _k * 4), 1, 16, 0
.sm_iss_nxt_%[_k]:
    R4_S_ADD_CO_U32      16, 16, 14
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    %assign _k _k + 1
    %endrep
.sm_iss_done:

    ; m* from the SGPR copies (under the O loads)
    R4_V_MAX_NUM_F32_E32 3, 32, 3
    %assign _k 1
    %rep 31
    R4_S_CMP_LT_U32      R_IMM(_k), 13
    R4_S_CBRANCH_SCC0    .sm_p1_done
    R4_V_MAX_NUM_F32_E32 3, (32 + _k * 2), 3
    %assign _k _k + 1
    %endrep
.sm_p1_done:
    R4_S_WAIT_LOADCNT    0

    %assign _k 0
    %rep 32
    %if _k >= 1
    R4_S_CMP_LT_U32      R_IMM(_k), 13
    R4_S_CBRANCH_SCC0    .do_out
    %endif
    R4_S_CMP_EQ_U32      (33 + _k * 2), R_IMM(0)
    R4_S_CBRANCH_SCC1    .sm_acc_nxt_%[_k]
    R4_V_SUB_F32_E32     12, (32 + _k * 2), 3
    R4_V_EXP_F32_E32     12, R_VSRC(12)             ; w_k
    R4_V_FMAC_F32_E32    9, (33 + _k * 2), 12
    R4_V_FMAC_F32_E32    4, R_VSRC(12), (16 + _k * 4)
    R4_V_FMAC_F32_E32    5, R_VSRC(12), (17 + _k * 4)
    R4_V_FMAC_F32_E32    6, R_VSRC(12), (18 + _k * 4)
    R4_V_FMAC_F32_E32    7, R_VSRC(12), (19 + _k * 4)
.sm_acc_nxt_%[_k]:
    %assign _k _k + 1
    %endrep
    R4_S_BRANCH          .do_out

.big:
    R4_S_CMP_EQ_U32      13, R_IMM(64)
    R4_S_CBRANCH_SCC0    .fallback
    ; One lane per split for statistics, one lane per four dims for O.
    R4_V_MUL_LO_U32      10, R_VSRC(0), 15
    R4_S_LSHL_B32        20, 15, R_IMM(5)
    R4_V_ADD_NC_U32_E32  14, 20, 10
    WAIT_VA_VDST
    R4_GLOBAL_LOAD_B64   10, 10, 8, 0
    R4_GLOBAL_LOAD_B64   12, 14, 8, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_MAX_NUM_F32_E32 3, R_VSRC(10), 12
    %assign _delta 16
    %rep 5
    R4_V_XOR_B32_E32      14,R_IMM(_delta),0
    R4_V_LSHLREV_B32_E32  14,R_IMM(2),14
    WAIT_VA_VDST
    G1250_DS_BPERMUTE_B32 15,14,3
    R4_S_WAIT_DSCNT       0
    R4_V_MAX_NUM_F32_E32  3,R_VSRC(15),3
    %assign _delta _delta/2
    %endrep
    R4_V_SUB_F32_E32      10,R_VSRC(10),3
    R4_V_SUB_F32_E32      12,R_VSRC(12),3
    R4_V_EXP_F32_E32      10,R_VSRC(10)
    R4_V_EXP_F32_E32      12,R_VSRC(12)
    ; Avoid all loads from uninitialized O for empty splits. Preserve the
    ; ascending FMA order and do not round the denominator contributions.
    %assign _half 0
    %rep 2
    %assign _k 0
    %rep 32
    G1250_V_READLANE_B32 (64+_k),R_VSRC(11+2*_half),R_IMM(_k)
    R4_S_CMP_EQ_U32      (64+_k), R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_ld_%[_half]_%[_k]
    R4_GLOBAL_LOAD_B128  (16+4*_k),1,16,0
.no_ld_%[_half]_%[_k]:
    R4_S_ADD_CO_U32      16,16,14
    R4_S_ADD_CO_CI_U32   17,17,R_IMM(0)
    %assign _k _k+1
    %endrep
    %assign _k 0
    %rep 32
    G1250_V_READLANE_B32 (32+_k),R_VSRC(10+2*_half),R_IMM(_k)
    %assign _k _k+1
    %endrep
    R4_S_WAIT_LOADCNT 0
    %assign _k 0
    %rep 32
    R4_S_CMP_EQ_U32      (64+_k),R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_acc_%[_half]_%[_k]
    R4_V_MOV_B32_E32     8,(32+_k)
    R4_V_FMAC_F32_E32    9,(64+_k),8
    R4_V_FMAC_F32_E32    4,(32+_k),(16+4*_k)
    R4_V_FMAC_F32_E32    5,(32+_k),(17+4*_k)
    R4_V_FMAC_F32_E32    6,(32+_k),(18+4*_k)
    R4_V_FMAC_F32_E32    7,(32+_k),(19+4*_k)
.no_acc_%[_half]_%[_k]:
    %assign _k _k+1
    %endrep
    %assign _half _half+1
    %endrep
    R4_S_BRANCH .do_out
.fallback:
    R4_S_MOV_B32         20, R_IMM(0)
.big_p1:
    R4_S_LOAD_B64        32, 18, 0
    R4_S_ADD_CO_U32      18, 18, 15
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_S_WAIT_KMCNT      0
    R4_V_MAX_NUM_F32_E32 3, 32, 3
    R4_S_ADD_CO_U32      20, 20, R_IMM(1)
    R4_S_CMP_LT_U32      20, 13
    R4_S_CBRANCH_SCC1    .big_p1

    R4_S_MOV_B32         18, 8
    R4_S_MOV_B32         19, 9
    R4_S_MOV_B32         20, R_IMM(0)
.big_p2:
    R4_S_LOAD_B64        32, 18, 0
    R4_S_ADD_CO_U32      18, 18, 15
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_EQ_U32      33, R_IMM(0)
    R4_S_CBRANCH_SCC1    .big_p2_nxt
    R4_GLOBAL_LOAD_B128  16, 1, 16, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_SUB_F32_E32     12, 32, 3
    R4_V_EXP_F32_E32     12, R_VSRC(12)
    R4_V_FMAC_F32_E32    9, 33, 12
    R4_V_FMAC_F32_E32    4, R_VSRC(12), 16
    R4_V_FMAC_F32_E32    5, R_VSRC(12), 17
    R4_V_FMAC_F32_E32    6, R_VSRC(12), 18
    R4_V_FMAC_F32_E32    7, R_VSRC(12), 19
.big_p2_nxt:
    R4_S_ADD_CO_U32      16, 16, 14
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_S_ADD_CO_U32      20, 20, R_IMM(1)
    R4_S_CMP_LT_U32      20, 13
    R4_S_CBRANCH_SCC1    .big_p2

.do_out:
    R4_V_RCP_F32_E32     9, R_VSRC(9)
    R4_V_MUL_F32_E32     4, R_VSRC(4), 9
    R4_V_MUL_F32_E32     5, R_VSRC(5), 9
    R4_V_MUL_F32_E32     6, R_VSRC(6), 9
    R4_V_MUL_F32_E32     7, R_VSRC(7), 9
    G1250_V_CVT_PK_BF16_F32 4, (256 + 4), (256 + 5)
    G1250_V_CVT_PK_BF16_F32 5, (256 + 6), (256 + 7)
    WAIT_VA_VDST
    G1250_GLOBAL_STORE_B64 2, 4, 4, 0
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM

    ; Instruction-prefetch guard: 16 KB of s_nop past the end of code.
    times 4096 dd 0xBF800000
