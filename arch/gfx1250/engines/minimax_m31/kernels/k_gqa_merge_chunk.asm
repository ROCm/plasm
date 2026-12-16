; ============================================================================
; k_gqa_merge_chunk.asm - B17 Variable-Row (1..1024) Split-KV Merge Kernel
;
; Shares the exact 96 B kernarg struct with k_gqa_chunk.asm.
; One Wave32 per (row, head). Reads ns = RowMeta[row].n_splits.
; If ns <= 1, exits immediately (k_gqa_chunk already wrote normalized out[row, head]).
; Otherwise merges partials[(row * grid_splits + s) * n_q + head] for s = 0 .. ns-1
; and writes normalized BF16 output to out[row, head].
;
; Launch: block_x = 32, lds = 0, grid_x = M * n_q * 32
; ============================================================================
bits 64
%include "b17_common.inc"

GFX1250_KERNEL_DESC 256, 96, 0, 28, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid (0 .. M*n_q - 1)
    R4_S_LOAD_B64        4,  0, 0                   ; s[4:5] = out
    R4_S_LOAD_B64        6,  0, 32                  ; s[6:7] = partials
    R4_S_LOAD_B64        8,  0, 48                  ; s[8:9] = meta
    R4_S_LOAD_B256       12, 0, 64                  ; s[12:13]=err, s14=M, s15=n_q, s16=n_kv, s17=grid_splits, s18=q_stride, s19=bt_stride
    R4_S_WAIT_KMCNT      0

    ; row (s20) = tgid / n_q, head (s21) = tgid % n_q
    B17_UDIV_MOD         2, 15, 20, 21, 22, 2, 3
    R4_S_CMP_LT_U32      20, 14
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:

    ; Load ns = RowMeta[row].n_splits (offset +12)
    R4_S_LSHL_B32        22, 20, R_IMM(4)
    B17_ADD_U64_U32      8, 22
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_GLOBAL_LOAD_B32   2, 1, 8, 12
    R4_S_WAIT_LOADCNT    0
    R4_V_READFIRSTLANE_B32 23, 2                    ; s23 = n_splits

    ; If n_splits <= 1: k_gqa_chunk already wrote direct normalized output
    R4_S_CMP_LT_U32      23, R_IMM(2)
    R4_S_CBRANCH_SCC0    .do_merge
    R4_S_ENDPGM

.do_merge:
    ; out_ptr (s[4:5]) += (u64)row * q_stride + head * 256
    B17_ADD_MUL_U64      4, 20, 18, 24, 25
    R4_S_LSHL_B32        24, 21, R_IMM(8)
    B17_ADD_U64_U32      4, 24

    ; partial_ptr (s[6:7]) += (u64)(row * grid_splits * n_q + head) * 528
    R4_S_MUL_I32         24, 20, 17                 ; row * grid_splits
    R4_S_MUL_I32         24, 24, 15                 ; row * grid_splits * n_q
    R4_S_ADD_CO_U32      24, 24, 21                 ; + head
    R4_S_MOV_B32_LIT     25, 528
    B17_ADD_MUL_U64      6, 24, 25, 26, 27

    ; split_step_bytes (s26) = n_q * 528
    R4_S_MUL_I32         26, 15, 25
    R4_S_MOV_B32_LIT     27, 0x3FB8AA3B             ; log2(e)

    ; v1 = lane * 16 bytes (4 FP32), v26 = 0 (for scalar m, l load at +512)
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_V_MOV_B32_E32     26, R_IMM(0)

    ; Load split 0: o[0..3] -> v[6:9], (m, l) -> v[10:11]
    R4_GLOBAL_LOAD_B128  6, 1, 6, 0
    R4_GLOBAL_LOAD_B64   10, 26, 6, 512
    R4_S_WAIT_LOADCNT    0
    R4_S_SUB_CO_U32      23, 23, R_IMM(1)           ; remaining = n_splits - 1 (>= 1)

.merge_lp:
    B17_ADD_U64_U32      6, 26
    R4_GLOBAL_LOAD_B64   12, 26, 6, 512             ; v12 = m_s, v13 = l_s
    R4_GLOBAL_LOAD_B128  2, 1, 6, 0                 ; v[2:5] = o_s[0..3]
    R4_S_WAIT_LOADCNT    1                          ; wait for (m_s, l_s)

    R4_V_MAX_NUM_F32_E32 21, R_VSRC(10), 12
    R4_V_SUB_F32_E32     22, R_VSRC(10), 21
    R4_V_SUB_F32_E32     23, R_VSRC(12), 21
    R4_V_MUL_F32_E32     22, 27, 22
    R4_V_MUL_F32_E32     23, 27, 23
    R4_V_EXP_F32_E32     22, R_VSRC(22)             ; alpha
    R4_V_EXP_F32_E32     23, R_VSRC(23)             ; beta

    R4_V_MOV_B32_E32     10, R_VSRC(21)             ; m = m_new
    R4_V_MUL_F32_E32     11, R_VSRC(11), 22
    R4_V_FMAC_F32_E32    11, R_VSRC(13), 23         ; l = l * alpha + l_s * beta

    R4_S_WAIT_LOADCNT    0                          ; wait for o_s[0..3]
    %assign j 0
    %rep 4
        R4_V_MUL_F32_E32  6+j, R_VSRC(6+j), 22
        R4_V_FMAC_F32_E32 6+j, R_VSRC(2+j), 23
        %assign j j+1
    %endrep

    R4_S_SUB_CO_U32      23, 23, R_IMM(1)
    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC0    .merge_lp

    ; Normalize o /= l and store BF16
    R4_V_RCP_F32_E32     11, R_VSRC(11)
    %assign j 0
    %rep 4
        R4_V_MUL_F32_E32 6+j, R_VSRC(6+j), 11
        %assign j j+1
    %endrep
    R4_V_LSHLREV_B32_E32 1, R_IMM(3), 0             ; lane * 8 bytes (4 BF16)
    BF16_STORE4          1, 6, 4
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
