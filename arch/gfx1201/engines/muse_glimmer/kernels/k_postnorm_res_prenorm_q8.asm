; ============================================================================
; muse_glimmer/kernels/k_postnorm_res_prenorm_q8.asm
; Fused Post-Norm (eps=1e-8) + Residual Add (+ optional tap save)
;     + Next Pre-Norm (eps=1e-5) + inline Q8_1 quantize!
;
; Register-cached V2 (64 VGPRs -> 24 waves/CU on gfx1201 & gfx1151):
;   - Caches all 26 per-thread elements in v[32..57] (sub_in -> x_new in-place!)
;   - Eliminates Pass 2 sub_in reload, s_wait_storecnt 0, and Pass 3 x_inout reload!
;   - 4-wide batched global loads (offsets 0, 1024, 2048, 3072 <= 3072 for gfx1151!)
;     cut global load waits from 78 -> 21 while keeping 100% bit-exact FP32 math!
;
; For each token tok = 0..B-1 (D = 6656 = 26 * 256):
;   1. rstd_post = rsqrt(mean(sub_in[tok]^2) + 1e-8)
;   2. x_new[i]  = x_inout[tok, i] + (sub_in[tok, i] * rstd_post) * post_w[i]
;      x_inout[tok, i] = x_new[i]
;      if (tap_out != 0) tap_out[tok, i] = x_new[i]
;   3. rstd_pre  = rsqrt(mean(x_new^2) + 1e-5)
;   4. out_q8[tok] = quant_q8_1(x_new[i] * rstd_pre * pre_w[i])
;
; Kernarg (48B):
;   +0x00: u64 x_inout   (float[B, 6656])
;   +0x08: u64 sub_in    (float[B, 6656])
;   +0x10: u64 post_w    (float[6656])
;   +0x18: u64 pre_w     (float[6656])
;   +0x20: u64 out_q8    (Q8_1[B, 208], stride 8320 B)
;   +0x28: u64 tap_out   (0 => none; else float[B, 6656])
; Launch: block_x = 256, grid_x = B * 256, lds_bytes = 32
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "q8_1_inline.inc"

RDNA4_KERNEL_DESC 256, 48, 32, 64, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tok
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=x_inout, s[6:7]=sub_in, s[8:9]=post_w, s[10:11]=pre_w
    R4_S_LOAD_B128       12, 0, 32                  ; s[12:13]=out_q8, s[14:15]=tap_out
    R4_S_WAIT_KMCNT      0

    ; Offset x_inout, sub_in, tap_out by tok * 26624; out_q8 by tok * 8320
    R4_S_MOV_B32_LIT     16, 26624
    R4_S_MUL_I32         16, 2, 16
    R4_S_ADD_CO_U32      4, 4, 16
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_ADD_CO_U32      6, 6, 16
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    R4_S_OR_B32          30, 14, 15                 ; s30 != 0 iff tap_out != 0
    R4_S_CMP_EQ_U32      30, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_tap_off
    R4_S_ADD_CO_U32      14, 14, 16
    R4_S_ADD_CO_CI_U32   15, 15, R_IMM(0)
.no_tap_off:

    R4_S_MOV_B32_LIT     16, 8320
    R4_S_MUL_I32         16, 2, 16
    R4_S_ADD_CO_U32      12, 12, 16
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)

    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; v1 = tid * 4
    R4_V_LSHRREV_B32_E32 2, R_IMM(5), 0             ; v2 = wave_id
    R4_V_AND_B32_E32     3, R_IMM(31), 0            ; v3 = lane
    R4_S_MOV_B32_LIT     16, 4096                   ; 4 * 256 floats stride

    ; --- Pass 1: load all 26 sub_in into v[32..57] (4-wide batched!) + accumulate ss1 ---
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_S_MOV_B32         18, 6                      ; running sub_in
    R4_S_MOV_B32         19, 7
%assign _g 0
%rep 6
    %assign _r (32 + _g * 4)
    R4_GLOBAL_LOAD_B32   (_r + 0), 1, 18, 0
    R4_GLOBAL_LOAD_B32   (_r + 1), 1, 18, 1024
    R4_GLOBAL_LOAD_B32   (_r + 2), 1, 18, 2048
    R4_GLOBAL_LOAD_B32   (_r + 3), 1, 18, 3072
    R4_S_ADD_CO_U32      18, 18, 16
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    4, R_VSRC(_r + 0), (_r + 0)
    R4_V_FMAC_F32_E32    4, R_VSRC(_r + 1), (_r + 1)
    R4_V_FMAC_F32_E32    4, R_VSRC(_r + 2), (_r + 2)
    R4_V_FMAC_F32_E32    4, R_VSRC(_r + 3), (_r + 3)
%assign _g (_g + 1)
%endrep
    R4_GLOBAL_LOAD_B32   56, 1, 18, 0
    R4_GLOBAL_LOAD_B32   57, 1, 18, 1024
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    4, R_VSRC(56), 56
    R4_V_FMAC_F32_E32    4, R_VSRC(57), 57

    R4_WAVE32_SUM_F32    4, 5
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 2
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 3
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_DS_STORE_B32      5, 4, 0
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_EXEC_LO, 28
    R4_S_BARRIER

    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_DS_LOAD_B32       4, 6, 0
    R4_DS_LOAD_B32       5, 6, 4
    R4_DS_LOAD_B32       7, 6, 8
    R4_DS_LOAD_B32       8, 6, 12
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     4, R_VSRC(4), 5
    R4_V_ADD_F32_E32     7, R_VSRC(7), 8
    R4_V_ADD_F32_E32     4, R_VSRC(4), 7
    R4_DS_LOAD_B32       5, 6, 16
    R4_DS_LOAD_B32       7, 6, 20
    R4_DS_LOAD_B32       8, 6, 24
    R4_DS_LOAD_B32       9, 6, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     5, R_VSRC(5), 7
    R4_V_ADD_F32_E32     8, R_VSRC(8), 9
    R4_V_ADD_F32_E32     5, R_VSRC(5), 8
    R4_V_ADD_F32_E32     4, R_VSRC(4), 5
    R4_S_BARRIER                                    ; ensure LDS read done before Pass 2 reuses LDS

    ; rstd_post = rsq(ss1 / 6656 + 1e-8) -> v6
    R4_V_MUL_F32_LIT     6, 0x391D89D9, 4
    R4_V_ADD_F32_LIT     6, 0x322BCC77, 6           ; + 1e-8f
    R4_V_RSQ_F32_E32     6, R_VSRC(6)

    ; --- Pass 2: x_new = x + sub * rstd_post * post_w, cache x_new in v[32..57], store x_inout (+ tap_out), ss2 ---
    R4_V_MOV_B32_E32     4, R_IMM(0)                ; v4 = ss2
    R4_S_MOV_B32         18, 4                      ; running x_inout
    R4_S_MOV_B32         19, 5
    R4_S_MOV_B32         20, 8                      ; running post_w
    R4_S_MOV_B32         21, 9
    R4_S_MOV_B32         24, 14                     ; running tap_out
    R4_S_MOV_B32         25, 15
%assign _g 0
%rep 6
    %assign _r (32 + _g * 4)
    R4_GLOBAL_LOAD_B32   22, 1, 18, 0               ; x[0..3]
    R4_GLOBAL_LOAD_B32   23, 1, 18, 1024
    R4_GLOBAL_LOAD_B32   24, 1, 18, 2048
    R4_GLOBAL_LOAD_B32   25, 1, 18, 3072
    R4_GLOBAL_LOAD_B32   26, 1, 20, 0               ; post_w[0..3]
    R4_GLOBAL_LOAD_B32   27, 1, 20, 1024
    R4_GLOBAL_LOAD_B32   28, 1, 20, 2048
    R4_GLOBAL_LOAD_B32   29, 1, 20, 3072
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_E32     (_r + 0), R_VSRC(_r + 0), 6
    R4_V_MUL_F32_E32     (_r + 1), R_VSRC(_r + 1), 6
    R4_V_MUL_F32_E32     (_r + 2), R_VSRC(_r + 2), 6
    R4_V_MUL_F32_E32     (_r + 3), R_VSRC(_r + 3), 6
    R4_V_FMAC_F32_E32    22, R_VSRC(_r + 0), 26
    R4_V_FMAC_F32_E32    23, R_VSRC(_r + 1), 27
    R4_V_FMAC_F32_E32    24, R_VSRC(_r + 2), 28
    R4_V_FMAC_F32_E32    25, R_VSRC(_r + 3), 29
    R4_V_MOV_B32_E32     (_r + 0), R_VSRC(22)       ; cache x_new in v[_r+0..3]!
    R4_V_MOV_B32_E32     (_r + 1), R_VSRC(23)
    R4_V_MOV_B32_E32     (_r + 2), R_VSRC(24)
    R4_V_MOV_B32_E32     (_r + 3), R_VSRC(25)
    R4_GLOBAL_STORE_B32  1, (_r + 0), 18, 0
    R4_GLOBAL_STORE_B32  1, (_r + 1), 18, 1024
    R4_GLOBAL_STORE_B32  1, (_r + 2), 18, 2048
    R4_GLOBAL_STORE_B32  1, (_r + 3), 18, 3072
    R4_S_CMP_EQ_U32      30, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_tap_st_%+_g
    R4_GLOBAL_STORE_B32  1, (_r + 0), 24, 0
    R4_GLOBAL_STORE_B32  1, (_r + 1), 24, 1024
    R4_GLOBAL_STORE_B32  1, (_r + 2), 24, 2048
    R4_GLOBAL_STORE_B32  1, (_r + 3), 24, 3072
    R4_S_ADD_CO_U32      24, 24, 16
    R4_S_ADD_CO_CI_U32   25, 25, R_IMM(0)
.no_tap_st_%+_g:
    R4_V_FMAC_F32_E32    4, R_VSRC(_r + 0), (_r + 0)
    R4_V_FMAC_F32_E32    4, R_VSRC(_r + 1), (_r + 1)
    R4_V_FMAC_F32_E32    4, R_VSRC(_r + 2), (_r + 2)
    R4_V_FMAC_F32_E32    4, R_VSRC(_r + 3), (_r + 3)
    R4_S_ADD_CO_U32      18, 18, 16
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_S_ADD_CO_U32      20, 20, 16
    R4_S_ADD_CO_CI_U32   21, 21, R_IMM(0)
%assign _g (_g + 1)
%endrep
    ; Tail 2 elements (j = 24, 25)
    R4_GLOBAL_LOAD_B32   22, 1, 18, 0
    R4_GLOBAL_LOAD_B32   23, 1, 18, 1024
    R4_GLOBAL_LOAD_B32   26, 1, 20, 0
    R4_GLOBAL_LOAD_B32   27, 1, 20, 1024
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_E32     56, R_VSRC(56), 6
    R4_V_MUL_F32_E32     57, R_VSRC(57), 6
    R4_V_FMAC_F32_E32    22, R_VSRC(56), 26
    R4_V_FMAC_F32_E32    23, R_VSRC(57), 27
    R4_V_MOV_B32_E32     56, R_VSRC(22)
    R4_V_MOV_B32_E32     57, R_VSRC(23)
    R4_GLOBAL_STORE_B32  1, 56, 18, 0
    R4_GLOBAL_STORE_B32  1, 57, 18, 1024
    R4_S_CMP_EQ_U32      30, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_tap_st_tail
    R4_GLOBAL_STORE_B32  1, 56, 24, 0
    R4_GLOBAL_STORE_B32  1, 57, 24, 1024
.no_tap_st_tail:
    R4_V_FMAC_F32_E32    4, R_VSRC(56), 56
    R4_V_FMAC_F32_E32    4, R_VSRC(57), 57

    ; ZERO s_wait_storecnt needed: Pass 3 reads x_new directly from v[32..57]!

    ; Reduce ss2 across 8 waves
    R4_WAVE32_SUM_F32    4, 5
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 2
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 3
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_DS_STORE_B32      5, 4, 0
    R4_S_WAIT_DSCNT      0
    R4_S_MOV_B32         S_EXEC_LO, 28
    R4_S_BARRIER

    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_DS_LOAD_B32       4, 6, 0
    R4_DS_LOAD_B32       5, 6, 4
    R4_DS_LOAD_B32       7, 6, 8
    R4_DS_LOAD_B32       8, 6, 12
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     4, R_VSRC(4), 5
    R4_V_ADD_F32_E32     7, R_VSRC(7), 8
    R4_V_ADD_F32_E32     4, R_VSRC(4), 7
    R4_DS_LOAD_B32       5, 6, 16
    R4_DS_LOAD_B32       7, 6, 20
    R4_DS_LOAD_B32       8, 6, 24
    R4_DS_LOAD_B32       9, 6, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     5, R_VSRC(5), 7
    R4_V_ADD_F32_E32     8, R_VSRC(8), 9
    R4_V_ADD_F32_E32     5, R_VSRC(5), 8
    R4_V_ADD_F32_E32     4, R_VSRC(4), 5

    ; rstd_pre = rsq(ss2 / 6656 + 1e-5) -> v6
    R4_V_MUL_F32_LIT     6, 0x391D89D9, 4
    R4_V_ADD_F32_LIT     6, 0x3727C5AC, 6           ; + 1e-5f
    R4_V_RSQ_F32_E32     6, R_VSRC(6)

    ; --- Pass 3: load pre_w ONLY (batched 4-wide!) * cached x_new[v32..57] -> Q8_1 ---
    R4_S_MOV_B32         18, 10                     ; running pre_w
    R4_S_MOV_B32         19, 11
    R4_S_MOV_B32_LIT     29, 256                    ; gid stride
    R4_V_MOV_B32_E32     7, R_VSRC(0)               ; gid = tid
%assign _g 0
%rep 6
    %assign _r (32 + _g * 4)
    R4_GLOBAL_LOAD_B32   22, 1, 18, 0
    R4_GLOBAL_LOAD_B32   23, 1, 18, 1024
    R4_GLOBAL_LOAD_B32   24, 1, 18, 2048
    R4_GLOBAL_LOAD_B32   25, 1, 18, 3072
    R4_S_ADD_CO_U32      18, 18, 16
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_S_WAIT_LOADCNT    0
    %assign _k 0
    %rep 4
        R4_V_MUL_F32_E32     8, R_VSRC(_r + _k), 6
        R4_V_MUL_F32_E32     8, R_VSRC(8), (22 + _k)
        WAVE32_QUANT_Q8_1    8, 7, 12, 10, 22
        R4_V_ADD_NC_U32_E32  7, 29, 7
    %assign _k (_k + 1)
    %endrep
%assign _g (_g + 1)
%endrep
    R4_GLOBAL_LOAD_B32   22, 1, 18, 0
    R4_GLOBAL_LOAD_B32   23, 1, 18, 1024
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_E32     8, R_VSRC(56), 6
    R4_V_MUL_F32_E32     8, R_VSRC(8), 22
    WAVE32_QUANT_Q8_1    8, 7, 12, 10, 22
    R4_V_ADD_NC_U32_E32  7, 29, 7
    R4_V_MUL_F32_E32     8, R_VSRC(57), 6
    R4_V_MUL_F32_E32     8, R_VSRC(8), 23
    WAVE32_QUANT_Q8_1    8, 7, 12, 10, 22

    R4_S_ENDPGM
