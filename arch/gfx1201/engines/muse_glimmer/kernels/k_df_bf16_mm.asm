; ============================================================================
; muse_glimmer/kernels/k_df_bf16_mm.asm
; Multi-Row (1 <= B <= 64) BF16 x F32 GEMM for DFlash-2 conv_proj & selector_hidden
;
; Computes Y[b, row] = sum_{j=0..6655} bf16_to_f32(W_bf16[row, j]) * x_f32[b, j]
;   - Supports arbitrary B = 1..64 via 16-row chunks: n_chunks = ceil(B / 16) (1..4)
;   - 1 Wave32 per (row, chunk), 4x batched global_load_b64 with exact b < b_cnt guards
;   - K = 6656 (104 iters of 64 elements = 2 BF16s/lane via global_load_b32)
;
; Kernarg (32B):
;   +0x00: u64 y        (float[B, M])
;   +0x08: u64 W_bf16   (bf16[M, 6656], stride 13312 B)
;   +0x10: u64 x_f32    (float[B, 6656], stride 26624 B)
;   +0x18: u32 M
;   +0x1C: u32 B        (1..64)
; Launch: block_x = 32, grid_x = M * ceil(B / 16) * 32, lds_bytes = 0
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"

RDNA4_KERNEL_DESC 256, 32, 0, 48, 0, 0x80
times (256 - 64) db 0

; Batch 4 token loads per wait (4x fewer load stalls!) + exact b < b_cnt guards (0 OOB!)
%macro BF16_TOK_GRP4 1              ; base_b (0, 4, 8, 12)
    R4_S_CMP_LT_U32      R_IMM((%1) + 3), 11        ; full 4-tok group (base_b + 3 < b_cnt)?
    R4_S_CBRANCH_SCC0    %%part_grp

    R4_GLOBAL_LOAD_B64   6, 2, 18, 0
    R4_S_ADD_CO_U32      18, 18, 13
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_GLOBAL_LOAD_B64   8, 2, 18, 0
    R4_S_ADD_CO_U32      18, 18, 13
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_GLOBAL_LOAD_B64   10, 2, 18, 0
    R4_S_ADD_CO_U32      18, 18, 13
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_GLOBAL_LOAD_B64   12, 2, 18, 0
%if (%1) < 12
    R4_S_ADD_CO_U32      18, 18, 13
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
%endif
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    (24 + (%1) + 0), R_VSRC(4), 6
    R4_V_FMAC_F32_E32    (24 + (%1) + 0), R_VSRC(5), 7
    R4_V_FMAC_F32_E32    (24 + (%1) + 1), R_VSRC(4), 8
    R4_V_FMAC_F32_E32    (24 + (%1) + 1), R_VSRC(5), 9
    R4_V_FMAC_F32_E32    (24 + (%1) + 2), R_VSRC(4), 10
    R4_V_FMAC_F32_E32    (24 + (%1) + 2), R_VSRC(5), 11
    R4_V_FMAC_F32_E32    (24 + (%1) + 3), R_VSRC(4), 12
    R4_V_FMAC_F32_E32    (24 + (%1) + 3), R_VSRC(5), 13
    R4_S_BRANCH          %%grp_done

%%part_grp:
    R4_S_CMP_LT_U32      R_IMM((%1) + 0), 11
    R4_S_CBRANCH_SCC0    %%grp_done
    R4_GLOBAL_LOAD_B64   6, 2, 18, 0
    R4_S_ADD_CO_U32      18, 18, 13
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_S_CMP_LT_U32      R_IMM((%1) + 1), 11
    R4_S_CBRANCH_SCC0    %%part_w1
    R4_GLOBAL_LOAD_B64   8, 2, 18, 0
    R4_S_ADD_CO_U32      18, 18, 13
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_S_CMP_LT_U32      R_IMM((%1) + 2), 11
    R4_S_CBRANCH_SCC0    %%part_w2
    R4_GLOBAL_LOAD_B64   10, 2, 18, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    (24 + (%1) + 0), R_VSRC(4), 6
    R4_V_FMAC_F32_E32    (24 + (%1) + 0), R_VSRC(5), 7
    R4_V_FMAC_F32_E32    (24 + (%1) + 1), R_VSRC(4), 8
    R4_V_FMAC_F32_E32    (24 + (%1) + 1), R_VSRC(5), 9
    R4_V_FMAC_F32_E32    (24 + (%1) + 2), R_VSRC(4), 10
    R4_V_FMAC_F32_E32    (24 + (%1) + 2), R_VSRC(5), 11
    R4_S_BRANCH          %%grp_done
%%part_w2:
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    (24 + (%1) + 0), R_VSRC(4), 6
    R4_V_FMAC_F32_E32    (24 + (%1) + 0), R_VSRC(5), 7
    R4_V_FMAC_F32_E32    (24 + (%1) + 1), R_VSRC(4), 8
    R4_V_FMAC_F32_E32    (24 + (%1) + 1), R_VSRC(5), 9
    R4_S_BRANCH          %%grp_done
%%part_w1:
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    (24 + (%1) + 0), R_VSRC(4), 6
    R4_V_FMAC_F32_E32    (24 + (%1) + 0), R_VSRC(5), 7
%%grp_done:
%endmacro

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=y, s[6:7]=W, s[8:9]=x, s10=M, s11=B
    R4_S_WAIT_KMCNT      0

    ; Decompose tgid -> (row = s2, chunk = s22) for n_chunks = ceil(B / 16) in 1..4
    R4_S_ADD_CO_U32      23, 11, R_IMM(15)
    R4_S_LSHR_B32        23, 23, R_IMM(4)           ; s23 = n_chunks (1..4)
    R4_S_CMP_EQ_U32      23, R_IMM(1)
    R4_S_CBRANCH_SCC1    .ch_1
    R4_S_CMP_EQ_U32      23, R_IMM(2)
    R4_S_CBRANCH_SCC1    .ch_2
    R4_S_CMP_EQ_U32      23, R_IMM(4)
    R4_S_CBRANCH_SCC1    .ch_4
    ; n_chunks == 3: row = (tgid * 21846) >> 16, ch = tgid - row * 3
    R4_S_MOV_B32_LIT     22, 21846
    R4_S_MUL_I32         24, 2, 22
    R4_S_LSHR_B32        24, 24, R_IMM(16)
    R4_S_MUL_I32         22, 24, R_IMM(3)
    R4_S_SUB_CO_U32      22, 2, 22
    R4_S_MOV_B32         2, 24
    R4_S_BRANCH          .ch_done
.ch_1:
    R4_S_MOV_B32         22, R_IMM(0)
    R4_S_BRANCH          .ch_done
.ch_2:
    R4_S_AND_B32         22, 2, R_IMM(1)
    R4_S_LSHR_B32        2, 2, R_IMM(1)
    R4_S_BRANCH          .ch_done
.ch_4:
    R4_S_AND_B32         22, 2, R_IMM(3)
    R4_S_LSHR_B32        2, 2, R_IMM(2)
.ch_done:

    ; b_base = chunk * 16 -> s22; b_cnt = min(16, B - b_base) -> s11
    R4_S_LSHL_B32        22, 22, R_IMM(4)
    R4_S_SUB_CO_U32      11, 11, 22
    R4_S_CMP_LT_U32      11, R_IMM(16)
    R4_S_CBRANCH_SCC1    .bcnt_ok
    R4_S_MOV_B32         11, R_IMM(16)
.bcnt_ok:

    R4_S_LSHL_B32        12, 10, R_IMM(2)           ; s12 = y_stride = M * 4
    R4_S_MOV_B32_LIT     13, 26624                  ; s13 = x_stride = 6656 * 4

    ; W += row * 13312
    R4_S_MOV_B32_LIT     14, 13312
    R4_S_MUL_I32         14, 2, 14
    R4_S_ADD_CO_U32      6, 6, 14
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    ; y += b_base * y_stride + row * 4
    R4_S_MUL_I32         14, 22, 12
    R4_S_ADD_CO_U32      4, 4, 14
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_LSHL_B32        14, 2, R_IMM(2)
    R4_S_ADD_CO_U32      4, 4, 14
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    ; x += b_base * 26624
    R4_S_MUL_I32         14, 22, 13
    R4_S_ADD_CO_U32      8, 8, 14
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    R4_S_MOV_B32_LIT     16, 128                    ; W advance per iter (64 * 2 B)
    R4_S_MOV_B32_LIT     17, 256                    ; X advance per iter (64 * 4 B)
    R4_S_MOV_B32_LIT     20, 0xFFFF0000

    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; v1 = lane * 4 (W b32 offset)
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; v2 = lane * 8 (X b64 offset)
    R4_V_MOV_B32_E32     3, R_IMM(0)                ; v3 = 0 (store vaddr)

%assign _r 24
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_MOV_B32         15, R_IMM(0)               ; it = 0..103
    R4_S_MOV_B32_LIT     21, 104

.k_loop:
    R4_GLOBAL_LOAD_B32   4, 1, 6, 0                 ; 2 BF16 weights
    R4_S_MOV_B32         18, 8
    R4_S_MOV_B32         19, 9
    R4_S_WAIT_LOADCNT    0

    R4_V_AND_B32_E32     5, 20, 4                   ; v5 = w1 (high bf16 -> f32)
    R4_V_LSHLREV_B32_E32 4, R_IMM(16), 4            ; v4 = w0 (low bf16 -> f32)

    BF16_TOK_GRP4        0
    BF16_TOK_GRP4        4
    BF16_TOK_GRP4        8
    BF16_TOK_GRP4        12

    R4_S_ADD_CO_U32      6, 6, 16
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      8, 8, 17
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      15, 15, R_IMM(1)
    R4_S_CMP_LT_U32      15, 21
    R4_S_CBRANCH_SCC1    .k_loop

%assign _t 0
%rep 16
    R4_S_CMP_LT_U32      R_IMM(_t), 11              ; _t < b_cnt?
    R4_S_CBRANCH_SCC0    .done
    R4_WAVE32_SUM_F32    (24 + _t), 6
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 14, S_VCC_LO
    R4_GLOBAL_STORE_B32  3, (24 + _t), 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 14
    R4_S_ADD_CO_U32      4, 4, 12
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
%assign _t (_t + 1)
%endrep

.done:
    R4_S_ENDPGM
