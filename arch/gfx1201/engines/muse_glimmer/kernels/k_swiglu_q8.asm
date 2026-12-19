; ============================================================================
; muse_glimmer/kernels/k_swiglu_q8.asm - Fused SwiGLU(19968) + inline Q8_1
;
; For each token tok = 0..B-1 and block blk = 0..623 (624 * 32 = 19968):
;   val = silu(ffn_gu[tok, blk*32 + lane]) * ffn_gu[tok, 19968 + blk*32 + lane]
;   quantizes val directly into out_q8[tok, blk * 40] (40B Q8_1 block).
;
; Kernarg (16B):
;   +0x00: u64 out_q8    (Q8_1[B, 624], stride 24960 B)
;   +0x08: u64 ffn_gu    (float[B, 39936], gate at +0, up at +79872, stride 159744 B)
; Launch: block_x = 32, grid_x = B * 1024 * 32, lds_bytes = 0
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "q8_1_inline.inc"

RDNA4_KERNEL_DESC 256, 16, 0, 24, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LSHR_B32        10, 2, R_IMM(10)           ; s10 = tok = tgid >> 10
    R4_S_MOV_B32_LIT     11, 1023
    R4_S_AND_B32         11, 2, 11                  ; s11 = blk = tgid & 1023
    R4_S_MOV_B32_LIT     12, 624
    R4_S_CMP_LT_U32      11, 12
    R4_S_CBRANCH_SCC1    .blk_ok
    R4_S_ENDPGM
.blk_ok:
    R4_S_LOAD_B128       4, 0, 0                    ; s[4:5]=out_q8, s[6:7]=ffn_gu
    R4_S_WAIT_KMCNT      0

    ; Offset out_q8 += tok * 24960
    R4_S_MOV_B32_LIT     12, 24960
    R4_S_MUL_I32         12, 10, 12
    R4_S_ADD_CO_U32      4, 4, 12
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    ; Offset gate = ffn_gu + tok * 159744 + blk * 128; up = gate + 79872
    R4_S_MOV_B32_LIT     12, 159744
    R4_S_MUL_I32         12, 10, 12
    R4_S_LSHL_B32        13, 11, R_IMM(7)           ; blk * 128
    R4_S_ADD_CO_U32      12, 12, 13
    R4_S_ADD_CO_U32      6, 6, 12
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)             ; s[6:7] = gate_ptr
    R4_S_MOV_B32_LIT     12, 79872                  ; 19968 * 4
    R4_S_ADD_CO_U32      8, 6, 12
    R4_S_ADD_CO_CI_U32   9, 7, R_IMM(0)             ; s[8:9] = up_ptr

    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; lane * 4
    R4_GLOBAL_LOAD_B32   2, 1, 6, 0                 ; v2 = gate
    R4_GLOBAL_LOAD_B32   3, 1, 8, 0                 ; v3 = up
    R4_S_WAIT_LOADCNT    0

    ; val = (gate * sigmoid(gate)) * up
    R4_V_MUL_F32_LIT     4, 0xBFB8AA3B, 2           ; -gate * log2(e)
    R4_V_EXP_F32_E32     4, R_VSRC(4)
    R4_V_ADD_F32_E32     4, R_F1, 4
    R4_V_RCP_F32_E32     4, R_VSRC(4)
    R4_V_MUL_F32_E32     2, R_VSRC(2), 4            ; silu(gate)
    R4_V_MUL_F32_E32     2, R_VSRC(2), 3            ; * up

    ; gid = blk * 32 + lane -> v5
    R4_S_LSHL_B32        12, 11, R_IMM(5)
    R4_V_ADD_NC_U32_E32  5, 12, 0
    ; Uses v6..v17, s14..s19
    WAVE32_QUANT_Q8_1    2, 5, 4, 6, 14

    R4_S_ENDPGM
