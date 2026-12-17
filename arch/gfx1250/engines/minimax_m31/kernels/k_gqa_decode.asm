; ============================================================================
; minimax_m31/kernels/k_gqa_decode.asm - gfx1250 GQA Online-Softmax (head_dim=128)
;
; Computes causal scaled dot-product GQA attention for MiniMax M3.1:
;   - head_dim = 128, scale = 1/sqrt(128) = 0.0883883476f (0x3DB504F3)
;   - DPX TP8: n_q = 8, n_kv = 1 (all 8 Q heads share local kv_h = 0)
;   - Causal over t = 0 .. pos (inclusive)
;
; 1 Wave32 per (32-position split, Q head), ZERO LDS:
;   - Each lane l (0..31) owns 4 head_dim elements: 4*l .. 4*l+3 (GLOBAL_LOAD_B128!)
;
; Kernarg (56B):
;   +0x00: u64 out_ptr    (f32[n_q, 128])
;   +0x08: u64 q_ptr      (f32[n_q, 128])
;   +0x10: u64 kv_cache_k (f32[max_seq, n_kv, 128])
;   +0x18: u64 kv_cache_v (f32[max_seq, n_kv, 128])
;   +0x20: u32 pos        (current token position; attends 0..pos)
;   +0x24: u32 n_q        (8)
;   +0x28: u32 n_kv       (1)
;   +0x2C: u32 splits = 1 for full history or ceil((pos+1)/32)
;   +0x30: u64 partials [splits, n_q, 132] (128 output, max, sum, padding)
; Launch: block_x = 32, grid_x = splits * n_q * 32, lds_bytes = 0
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 56, 0, 28, 0, 0x80, kernel_end
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = q_h
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out, s[6:7]=q, s[8:9]=kc_k, s[10:11]=kc_v
    R4_S_LOAD_B128       12, 0, 32                  ; s12=pos, s13=n_q, s14=n_kv, s15=splits
    R4_S_LOAD_B64        22, 0, 48
    R4_S_WAIT_KMCNT      0

    R4_S_ADD_CO_U32 17, 12, R_IMM(1)
    R4_S_LSHL_B32 16, 14, R_IMM(9)
    R4_S_MOV_B32 18, R_IMM(0)
    R4_S_CMP_EQ_U32 15, R_IMM(1)
    R4_S_CBRANCH_SCC1 .single

    ; TGID = split * n_q + head. SPX has 16 local heads, DPX has 8.
    R4_S_MOV_B32_LIT 24, 528
    R4_S_MUL_I32 24, 2, 24
    R4_S_ADD_CO_U32 4, 22, 24
    R4_S_ADD_CO_CI_U32 5, 23, R_IMM(0)
    R4_S_LSHR_B32 18, 2, R_IMM(3)
    R4_S_CMP_EQ_U32 13, R_IMM(8)
    R4_S_CBRANCH_SCC1 .split
    R4_S_LSHR_B32 18, 18, R_IMM(1)
.split:
    R4_S_SUB_CO_U32 24, 13, R_IMM(1)
    R4_S_AND_B32 2, 2, 24
    R4_S_LSHL_B32 18, 18, R_IMM(5)
    R4_S_LSHL_B32 24, 18, R_IMM(9)
    R4_S_ADD_CO_U32 8, 8, 24
    R4_S_ADD_CO_CI_U32 9, 9, R_IMM(0)
    R4_S_ADD_CO_U32 10, 10, 24
    R4_S_ADD_CO_CI_U32 11, 11, R_IMM(0)
    R4_S_ADD_CO_U32 24, 18, R_IMM(32)
    R4_S_CMP_LT_U32 17, 24
    R4_S_CBRANCH_SCC1 .query
    R4_S_MOV_B32 17, 24
    R4_S_BRANCH .query
.single:
    R4_S_LSHL_B32 24, 2, R_IMM(9)
    R4_S_ADD_CO_U32 4, 4, 24
    R4_S_ADD_CO_CI_U32 5, 5, R_IMM(0)
.query:
    R4_S_LSHL_B32 24, 2, R_IMM(9)
    R4_S_ADD_CO_U32 6, 6, 24
    R4_S_ADD_CO_CI_U32 7, 7, R_IMM(0)

    R4_S_MOV_B32_LIT     19, 0x3FB8AA3B             ; log2(e)
    R4_S_MOV_B32_LIT     20, 0x3DB504F3             ; 1 / sqrt(128)

    ; Load Q[q_h, 4*lane..4*lane+3] -> v[2:5]
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; v1 = lane * 16
    R4_GLOBAL_LOAD_B128  2, 1, 6, 0
    R4_S_WAIT_LOADCNT    0

    ; Online softmax state: o[0..3] = v[6:9], m_i = v10, l_i = v11
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_V_MOV_B32_E32     8, R_IMM(0)
    R4_V_MOV_B32_E32     9, R_IMM(0)
    R4_V_MOV_B32_LIT     10, 0xF149F2CA             ; -1e30f
    R4_V_MOV_B32_E32     11, R_IMM(0)

.kv_lp:
    R4_GLOBAL_LOAD_B128  12, 1, 8, 0                ; v[12:15] = K
    R4_GLOBAL_LOAD_B128  16, 1, 10, 0               ; v[16:19] = V
    R4_S_WAIT_LOADCNT    0

    ; dot(Q, K)
    R4_V_MUL_F32_E32     20, R_VSRC(2), 12
    R4_V_FMAC_F32_E32    20, R_VSRC(3), 13
    R4_V_FMAC_F32_E32    20, R_VSRC(4), 14
    R4_V_FMAC_F32_E32    20, R_VSRC(5), 15
    R4_WAVE32_SUM_F32    20, 21
    R4_V_READFIRSTLANE_B32 21, 20
    R4_V_MOV_B32_E32     20, 21
    R4_V_MUL_F32_E32     20, 20, 20                 ; v20 = score = dot * (1/sqrt(128))

    ; m_new = max(m_i, score)
    R4_V_MAX_NUM_F32_E32 21, R_VSRC(10), 20

    ; alpha = exp2((m_i - m_new) * log2(e))
    R4_V_SUB_F32_E32     22, R_VSRC(10), 21
    R4_V_MUL_F32_E32     22, 19, 22
    R4_V_EXP_F32_E32     22, R_VSRC(22)

    ; p = exp2((score - m_new) * log2(e))
    R4_V_SUB_F32_E32     23, R_VSRC(20), 21
    R4_V_MUL_F32_E32     23, 19, 23
    R4_V_EXP_F32_E32     23, R_VSRC(23)

    ; o = o * alpha + p * V; l = l * alpha + p; m = m_new
    R4_V_MUL_F32_E32     6, R_VSRC(6), 22
    R4_V_MUL_F32_E32     7, R_VSRC(7), 22
    R4_V_MUL_F32_E32     8, R_VSRC(8), 22
    R4_V_MUL_F32_E32     9, R_VSRC(9), 22
    R4_V_FMAC_F32_E32    6, R_VSRC(23), 16
    R4_V_FMAC_F32_E32    7, R_VSRC(23), 17
    R4_V_FMAC_F32_E32    8, R_VSRC(23), 18
    R4_V_FMAC_F32_E32    9, R_VSRC(23), 19

    R4_V_MUL_F32_E32     11, R_VSRC(11), 22
    R4_V_ADD_F32_E32     11, R_VSRC(11), 23
    R4_V_MOV_B32_E32     10, R_VSRC(21)

    ; Advance K, V pointers
    R4_S_ADD_CO_U32      8, 8, 16
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 16
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_ADD_CO_U32      18, 18, R_IMM(1)
    R4_S_CMP_LT_U32      18, 17
    R4_S_CBRANCH_SCC1    .kv_lp

    R4_S_CMP_EQ_U32 15, R_IMM(1)
    R4_S_CBRANCH_SCC1 .normalize
    ; Save the unnormalized numerator and the two softmax statistics.
    R4_GLOBAL_STORE_B32 1, 6, 4, 0
    R4_GLOBAL_STORE_B32 1, 7, 4, 4
    R4_GLOBAL_STORE_B32 1, 8, 4, 8
    R4_GLOBAL_STORE_B32 1, 9, 4, 12
    R4_V_CMP_EQ_U32_E32 R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 24, S_VCC_LO
    R4_GLOBAL_STORE_B32 1, 10, 4, 512
    R4_GLOBAL_STORE_B32 1, 11, 4, 516
    R4_S_ENDPGM
.normalize:
    ; Normalize o /= l_i and store
    R4_V_RCP_F32_E32     11, R_VSRC(11)
    R4_V_MUL_F32_E32     6, R_VSRC(6), 11
    R4_V_MUL_F32_E32     7, R_VSRC(7), 11
    R4_V_MUL_F32_E32     8, R_VSRC(8), 11
    R4_V_MUL_F32_E32     9, R_VSRC(9), 11
    R4_GLOBAL_STORE_B32  1, 6, 4, 0
    R4_GLOBAL_STORE_B32  1, 7, 4, 4
    R4_GLOBAL_STORE_B32  1, 8, 4, 8
    R4_GLOBAL_STORE_B32  1, 9, 4, 12
    R4_S_ENDPGM
kernel_end:
