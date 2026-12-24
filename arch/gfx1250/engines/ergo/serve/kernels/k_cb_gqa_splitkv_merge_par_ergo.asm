; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; ergo/serve/kernels/k_cb_gqa_splitkv_merge_par_ergo.asm
; Merge of the split-KV partials of k_cb_attn_bf16_q8_ergo for steps of few rows: the kernarg, the partials and the result
; are those of k_cb_gqa_splitkv_merge_bf16_ergo, but a (token, q head) has a workgroup of several waves, wave w takes the
; splits 32 w .. 32 w + 31, and the statistics and the partial rows are loaded together. So a row of up to 256 splits
; needs one round trip to memory; the other kernel loads its groups of 32 splits one after the other.
;
; Launch: block_x = 32 * W with W >= ceil(most splits of a row / 32), at most 8; grid = total_heads workgroups; LDS from the
;         descriptor; vgprs = 176.
; Math per head h: m* = max_k m_k; w_k = 2^(m_k - m*); out[h, d] = bf16_rne(sum_k w_k O_k[h, d] / sum_k w_k l_k); splits with
; l_k == +0 are skipped (their O may be uninitialized), but their m still enters the maximum: the producer must write l = +0
; (not -0) and an m that cannot win, -inf or about -1e30, for an empty split, and every row needs one split that is not empty.
; Otherwise the weights of the real splits underflow and the row becomes NaN. The same holds for the _bf16 merge.
; Every wave adds its splits in ascending order, wave 0 then adds the waves' sums in ascending order: the result depends on the
; split counts only.
; ============================================================================
bits 64
%include "gfx1250_ext.inc"

%define WAIT_VA_VDST    G1250_S_WAIT_ALU 0x0f9f
%define LDS_L           4096                    ; the waves' l sums: 4 B a lane, behind their 512 B rows
%define LDS_B           (LDS_L + 8 * 128)

G1250_KERNEL_DESC_FULL LDS_B, 0, 48, (0xC00F0000 | (176 / 16 - 1)), 0x00000384, ((((code_end - code_start + 127) / 128) << 4)), 0x0408, 0x0000

%macro PERMLANE 4 ; op, vdst, vsrc, first selector SGPR
    dd (%1 | %2), ((256 + %3) | ((%4) << 9) | ((%4 + 1) << 18))
%endmacro

code_start:
    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = h
    G1250_S_BFE_U32      3, S_TTMP(8), S_LIT32, 0x50019 ; s3 = wave
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out, s[6:7]=O_part, s[8:9]=ml_part, s[10:11]=row_splits
    R4_S_LOAD_B64        12, 0, 32                  ; s12=total_heads, s13=n_splits
    R4_V_AND_B32_E32     0, R_IMM(31), 0            ; lane
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; v1 = lane * 16 (f32x4)
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; v2 = lane * 8 (bf16x4)
    R4_V_MOV_B32_LIT     3, 0xFF800000              ; v3 = m* = -inf
    %assign _i 4
    %rep 4
    R4_V_MOV_B32_E32     _i, R_IMM(0)
    %assign _i _i + 1
    %endrep
    R4_V_MOV_B32_E32     9, R_IMM(0)                ; v9 = l sum
    %assign _g 0
    %rep 9
    R4_V_MOV_B32_LIT     (144+2*_g), 0xFF800000     ; (m, l) of absent splits; the ninth pair: this wave's group
    R4_V_MOV_B32_E32     (145+2*_g), R_IMM(0)
    %assign _g _g+1
    %endrep
    R4_S_WAIT_KMCNT      0
    R4_S_OR_B32          16, 10, 11
    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC1    .ns_done
    R4_S_LSHR_B32        16, 2, R_IMM(4)            ; row = h / 16
    R4_S_LSHL_B32        16, 16, R_IMM(2)
    R4_S_ADD_CO_U32      10, 10, 16
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_LOAD_B32        13, 10, 0                  ; this row's split count
.ns_done:
    R4_S_LSHL_B32        14, 12, R_IMM(9)           ; s14 = O split stride = total_heads * 512
    R4_S_LSHL_B32        15, 12, R_IMM(3)           ; s15 = ml split stride = total_heads * 8
    R4_V_MUL_LO_U32      40, R_VSRC(0), 15
    R4_S_LSHL_B32        20, 15, R_IMM(5)           ; s20 = 32 ml split strides
    %assign _g 1
    %rep 7
    R4_V_ADD_NC_U32_E32  (40+_g), 20, (39+_g)
    %assign _g _g+1
    %endrep
    R4_S_MUL_I32         21, 20, 3
    R4_V_ADD_NC_U32_E32  48, 21, 40                 ; this wave's group
    R4_S_LSHL_B32        16, 2, R_IMM(8)            ; h * 256 (bf16 x 128)
    R4_S_ADD_CO_U32      4, 4, 16
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_LSHL_B32        16, 2, R_IMM(9)            ; h * 512 (f32 x 128)
    R4_S_ADD_CO_U32      6, 6, 16
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_LSHL_B32        16, 2, R_IMM(3)            ; h * 8
    R4_S_ADD_CO_U32      8, 8, 16
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_LSHL_B32        16, 3, R_IMM(5)            ; O of split 32 w (64-bit product: 256 splits of many rows pass 4 GB)
    G1250_S_MUL_HI_U32   17, 14, 16
    R4_S_MUL_I32         16, 14, 16
    R4_S_ADD_CO_U32      16, 6, 16
    R4_S_ADD_CO_CI_U32   17, 7, 17
    R4_S_MOV_B32_LIT     60, 0xFEDCBA98             ; permlane selectors: lane ^ 8, ^ 4, ^ 2, ^ 1; ^ 16 is the identity on the other half
    R4_S_MOV_B32_LIT     61, 0x76543210
    R4_S_MOV_B32_LIT     62, 0x32107654
    R4_S_MOV_B32_LIT     63, 0xBA98FEDC
    R4_S_MOV_B32_LIT     64, 0x54761032
    R4_S_MOV_B32_LIT     65, 0xDCFE98BA
    R4_S_MOV_B32_LIT     66, 0x67452301
    R4_S_MOV_B32_LIT     67, 0xEFCDAB89
    R4_S_MOV_B32_LIT     68, 0x76543210
    R4_S_MOV_B32_LIT     69, 0xFEDCBA98
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_EQ_U32      13, R_IMM(0)
    R4_S_CBRANCH_SCC1    .end                       ; the row belongs to another kernel
    R4_S_ADD_CO_U32      21, 13, R_IMM(31)
    R4_S_LSHR_B32        21, 21, R_IMM(5)           ; s21 = G groups of 32 splits (the last may be partial), one a wave
    R4_S_CMP_LT_U32      3, 21
    R4_S_CBRANCH_SCC1    .work
    R4_S_CMP_EQ_U32      21, R_IMM(1)
    R4_S_CBRANCH_SCC1    .end                       ; one group: no wave of this workgroup uses the barrier
    G1250_S_BARRIER_SIGNAL R_NEG(1)
    G1250_S_BARRIER_WAIT 0xffff
.end:
    R4_S_ENDPGM

.work:
    R4_S_MOV_B32         23, R_NEG(1)               ; s23 = lanes of the last group
    R4_S_AND_B32         22, 13, R_IMM(31)
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .mask_ok
    R4_S_LSHL_B32        23, R_IMM(1), 22
    R4_S_SUB_CO_U32      23, 23, R_IMM(1)
.mask_ok:
    R4_S_LSHL_B32        24, 3, R_IMM(5)
    R4_S_SUB_CO_U32      24, 13, 24                 ; s24 = splits of this wave
    G1250_S_MIN_U32      24, 24, R_IMM(32)
    WAIT_VA_VDST
    %assign _g 0
    %rep 8
    R4_S_CMP_LT_U32      R_IMM(_g), 21
    R4_S_CBRANCH_SCC0    .ml_done
    R4_S_CMP_EQ_U32      21, R_IMM(_g + 1)
    R4_S_CBRANCH_SCC0    .ml_full_%[_g]
    R4_S_MOV_B32         S_EXEC_LO, 23
.ml_full_%[_g]:
    R4_GLOBAL_LOAD_B64   (144+2*_g), (40+_g), 8, 0
    %assign _g _g+1
    %endrep
.ml_done:
    R4_S_SUB_CO_U32      25, R_IMM(32), 24
    R4_S_LSHR_B32        S_EXEC_LO, R_NEG(1), 25
    R4_GLOBAL_LOAD_B64   160, 48, 8, 0
    R4_S_MOV_B32         S_EXEC_LO, R_NEG(1)
    %assign _k 0
    %rep 32
    %if _k >= 1
    R4_S_CMP_LT_U32      R_IMM(_k), 24
    R4_S_CBRANCH_SCC0    .o_done
    %endif
    R4_GLOBAL_LOAD_B128  (16+4*_k), 1, 16, 0
    R4_S_ADD_CO_U32      16, 16, 14
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    %assign _k _k+1
    %endrep
.o_done:
    R4_S_WAIT_LOADCNT    0

    ; m* over all splits
    R4_V_MAX_NUM_F32_E32 144, R_VSRC(144), 146
    R4_V_MAX_NUM_F32_E32 148, R_VSRC(148), 150
    R4_V_MAX_NUM_F32_E32 152, R_VSRC(152), 154
    R4_V_MAX_NUM_F32_E32 156, R_VSRC(156), 158
    R4_V_MAX_NUM_F32_E32 144, R_VSRC(144), 148
    R4_V_MAX_NUM_F32_E32 152, R_VSRC(152), 156
    R4_V_MAX_NUM_F32_E32 3, R_VSRC(144), 152
    PERMLANE             0xD65C0000, 14, 3, 68
    R4_V_MAX_NUM_F32_E32 3, R_VSRC(14), 3
    %assign _s 60
    %rep 4
    PERMLANE             0xD65B0000, 14, 3, _s
    R4_V_MAX_NUM_F32_E32 3, R_VSRC(14), 3
    %assign _s _s+2
    %endrep
    R4_V_SUB_F32_E32     10, R_VSRC(160), 3
    R4_V_EXP_F32_E32     10, R_VSRC(10)             ; w = 2^(m - m*), one split a lane
    R4_V_NOP
    %assign _k 0
    %rep 32
    G1250_V_READLANE_B32 (72+_k),R_VSRC(161),R_IMM(_k)
    %assign _k _k+1
    %endrep
    %assign _k 0
    %rep 32
    %if _k >= 1
    R4_S_CMP_LT_U32      R_IMM(_k), 24
    R4_S_CBRANCH_SCC0    .acc_done
    %endif
    R4_S_CMP_EQ_U32      (72+_k),R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_acc_%[_k]
    G1250_V_READLANE_B32 25,R_VSRC(10),R_IMM(_k)
    R4_V_MOV_B32_E32     8, 25
    R4_V_FMAC_F32_E32    9, (72+_k), 8
    R4_V_FMAC_F32_E32    4, 25, (16+4*_k)
    R4_V_FMAC_F32_E32    5, 25, (17+4*_k)
    R4_V_FMAC_F32_E32    6, 25, (18+4*_k)
    R4_V_FMAC_F32_E32    7, 25, (19+4*_k)
.no_acc_%[_k]:
    %assign _k _k+1
    %endrep
.acc_done:
    R4_S_CMP_EQ_U32      21, R_IMM(1)
    R4_S_CBRANCH_SCC1    .out

    ; the waves' sums meet in LDS
    R4_S_LSHL_B32        26, 3, R_IMM(9)
    R4_V_ADD_NC_U32_E32  12, 26, 1
    R4_S_LSHL_B32        26, 3, R_IMM(7)
    R4_V_LSHLREV_B32_E32 13, R_IMM(2), 0
    R4_V_ADD_NC_U32_E32  15, 26, 13
    WAIT_VA_VDST
    G1250_DS_STORE_B128  12, 4, 0
    G1250_DS_STORE_B32   15, 9, LDS_L
    R4_S_WAIT_DSCNT      0
    G1250_S_BARRIER_SIGNAL R_NEG(1)
    G1250_S_BARRIER_WAIT 0xffff
    R4_S_CMP_EQ_U32      3, R_IMM(0)
    R4_S_CBRANCH_SCC1    .add
    R4_S_ENDPGM
.add:
    %assign _g 1
    %rep 7
    R4_S_CMP_LT_U32      R_IMM(_g), 21
    R4_S_CBRANCH_SCC0    .ld_done
    G1250_DS_LOAD_B128   (16+4*_g), 1, (512*_g)
    G1250_DS_LOAD_B32    (56+_g), 13, (LDS_L+128*_g)
    %assign _g _g+1
    %endrep
.ld_done:
    R4_S_WAIT_DSCNT      0
    %assign _g 1
    %rep 7
    R4_S_CMP_LT_U32      R_IMM(_g), 21
    R4_S_CBRANCH_SCC0    .out
    R4_V_ADD_F32_E32     4, R_VSRC(16+4*_g), 4
    R4_V_ADD_F32_E32     5, R_VSRC(17+4*_g), 5
    R4_V_ADD_F32_E32     6, R_VSRC(18+4*_g), 6
    R4_V_ADD_F32_E32     7, R_VSRC(19+4*_g), 7
    R4_V_ADD_F32_E32     9, R_VSRC(56+_g), 9
    %assign _g _g+1
    %endrep
.out:
    R4_V_RCP_F32_E32     9, R_VSRC(9)
    R4_V_NOP                                        ; a transcendental result needs one slot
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
code_end:

    ; Instruction-prefetch guard: 16 KB of s_nop past the end of code.
    times 4096 dd 0xBF800000
