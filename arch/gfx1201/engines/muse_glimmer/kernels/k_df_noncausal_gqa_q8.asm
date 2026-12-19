; ============================================================================
; muse_glimmer/kernels/k_df_noncausal_gqa_q8.asm
; DFlash-2 Non-Causal SWA-2048 GQA SDPA (32 Q / 8 KV, HD=128) + inline Q8_1!
;
; Attends over:
;   1. Injected F16 KV cache for t = max(0, base_pos + row - 2047) .. base_pos - 1
;   2. All B draft tokens (F32 K_buf, V_buf, non-causal: d = 0..B-1)
; Writes inline Q8_1 to out_q8[row, 0..127] (stride 5120 B) directly for W_o!
;
; Kernarg (64B):
;   +0x00: u64 out_q8    (Q8_1[B, 128], stride 5120 B)
;   +0x08: u64 Q_buf     (float[B, 4096], stride 16384 B)
;   +0x10: u64 K_buf     (float[B, 1024], stride 4096 B)
;   +0x18: u64 V_buf     (float[B, 1024], stride 4096 B)
;   +0x20: u64 K_cache   (fp16[16, 2048, 8, 128], slot_bytes = 4 MiB)
;   +0x28: u64 V_cache   (fp16[16, 2048, 8, 128], slot_bytes = 4 MiB)
;   +0x30: u32 base_pos
;   +0x34: u32 slot_id
;   +0x38: u32 B         (16)
;   +0x3C: u32 pad
; Launch: block_x = 32, grid_x = B * 32 * 32, lds_bytes = 0
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "q8_1_inline.inc"

RDNA4_KERNEL_DESC 256, 64, 0, 32, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=out_q8, s[6:7]=Q, s[8:9]=K_buf, s[10:11]=V_buf
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=Kc, s[14:15]=Vc, s16=base_pos, s17=slot, s18=B
    R4_S_WAIT_KMCNT      0

    R4_S_LSHR_B32        20, 2, R_IMM(5)            ; s20 = row (0..B-1)
    R4_S_AND_B32         21, 2, R_IMM(31)           ; s21 = h (0..31)
    R4_S_LSHR_B32        22, 21, R_IMM(2)           ; s22 = kvh = h >> 2 (0..7)

    ; out_q8 += row * 5120
    R4_S_MOV_B32_LIT     23, 5120
    R4_S_MUL_I32         23, 20, 23
    R4_S_ADD_CO_U32      4, 4, 23
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    ; Q_ptr = Q_buf + row * 16384 + h * 512
    R4_S_LSHL_B32        23, 20, R_IMM(14)
    R4_S_LSHL_B32        24, 21, R_IMM(9)
    R4_S_ADD_CO_U32      23, 23, 24
    R4_S_ADD_CO_U32      6, 6, 23
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    ; K_buf/V_buf += kvh * 512 (F32)
    R4_S_LSHL_B32        23, 22, R_IMM(9)
    R4_S_ADD_CO_U32      8, 8, 23
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 23
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    ; K_cache/V_cache += slot_id * 4 MiB + kvh * 256 (F16)
    R4_S_LSHL_B32        23, 17, R_IMM(22)
    R4_S_LSHL_B32        24, 22, R_IMM(8)
    R4_S_ADD_CO_U32      23, 23, 24
    R4_S_ADD_CO_U32      12, 12, 23
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)
    R4_S_ADD_CO_U32      14, 14, 23
    R4_S_ADD_CO_CI_U32   15, 15, R_IMM(0)

    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; v1 = lane * 4 (F32)
    R4_V_LSHLREV_B32_E32 24, R_IMM(1), 0            ; v24 = lane * 2 (F16)

    ; Load Q[row, h] -> v10..v13
    R4_GLOBAL_LOAD_B32   10, 1, 6, 0
    R4_GLOBAL_LOAD_B32   11, 1, 6, 128
    R4_GLOBAL_LOAD_B32   12, 1, 6, 256
    R4_GLOBAL_LOAD_B32   13, 1, 6, 384

    ; Init O[0..3]=0 (v14..v17), m=-2^99 (v18), l_sum=0 (v19)
    R4_V_MOV_B32_E32     14, R_IMM(0)
    R4_V_MOV_B32_E32     15, R_IMM(0)
    R4_V_MOV_B32_E32     16, R_IMM(0)
    R4_V_MOV_B32_E32     17, R_IMM(0)
    R4_V_MOV_B32_LIT     18, 0xF1000000
    R4_V_MOV_B32_E32     19, R_IMM(0)
    R4_S_WAIT_LOADCNT    0

    ; --- Loop 1: Injected context [t_start .. base_pos - 1] (F16 KV) ---
    ; t_start = max(0, base_pos + row - 2047)
    R4_S_ADD_CO_U32      24, 16, 20                 ; cur_q_pos = base_pos + row
    R4_S_MOV_B32_LIT     25, 2047
    R4_S_MOV_B32         26, R_IMM(0)               ; t = 0
    R4_S_CMP_LT_U32      25, 24                     ; 2047 < cur_q_pos?
    R4_S_CBRANCH_SCC0    .ctx_chk
    R4_S_SUB_CO_U32      26, 24, 25                 ; t = cur_q_pos - 2047
.ctx_chk:
    R4_S_CMP_LT_U32      26, 16                     ; t < base_pos?
    R4_S_CBRANCH_SCC0    .ctx_done

.ctx_loop:
    R4_S_AND_B32         27, 26, 25                 ; t & 2047
    R4_S_LSHL_B32        27, 27, R_IMM(11)          ; * 2048 B
    R4_S_ADD_CO_U32      28, 12, 27
    R4_S_ADD_CO_CI_U32   29, 13, R_IMM(0)
    R4_S_ADD_CO_U32      30, 14, 27
    R4_S_ADD_CO_CI_U32   31, 15, R_IMM(0)

    R4_GLOBAL_LOAD_U16   2, 24, 28, 0
    R4_GLOBAL_LOAD_U16   3, 24, 28, 64
    R4_GLOBAL_LOAD_U16   4, 24, 28, 128
    R4_GLOBAL_LOAD_U16   5, 24, 28, 192
    R4_GLOBAL_LOAD_U16   6, 24, 30, 0
    R4_GLOBAL_LOAD_U16   7, 24, 30, 64
    R4_GLOBAL_LOAD_U16   8, 24, 30, 128
    R4_GLOBAL_LOAD_U16   9, 24, 30, 192
    R4_S_WAIT_LOADCNT    0

    R4_V_CVT_F32_F16_E32 2, R_VSRC(2)
    R4_V_CVT_F32_F16_E32 3, R_VSRC(3)
    R4_V_CVT_F32_F16_E32 4, R_VSRC(4)
    R4_V_CVT_F32_F16_E32 5, R_VSRC(5)
    R4_V_CVT_F32_F16_E32 6, R_VSRC(6)
    R4_V_CVT_F32_F16_E32 7, R_VSRC(7)
    R4_V_CVT_F32_F16_E32 8, R_VSRC(8)
    R4_V_CVT_F32_F16_E32 9, R_VSRC(9)

    R4_V_MUL_F32_E32     20, R_VSRC(10), 2
    R4_V_FMAC_F32_E32    20, R_VSRC(11), 3
    R4_V_FMAC_F32_E32    20, R_VSRC(12), 4
    R4_V_FMAC_F32_E32    20, R_VSRC(13), 5
    R4_WAVE32_SUM_F32    20, 21
    R4_V_READFIRSTLANE_B32 32, 20
    R4_V_MOV_B32_E32     20, 32
    R4_V_MUL_F32_LIT     20, 0x3DB504F3, 20

    R4_V_MAX_NUM_F32_E32 21, R_VSRC(18), 20
    R4_V_SUB_F32_E32     22, R_VSRC(18), 21
    R4_V_MUL_F32_LIT     22, 0x3FB8AA3B, 22
    R4_V_EXP_F32_E32     22, R_VSRC(22)
    R4_V_SUB_F32_E32     23, R_VSRC(20), 21
    R4_V_MUL_F32_LIT     23, 0x3FB8AA3B, 23
    R4_V_EXP_F32_E32     23, R_VSRC(23)
    R4_V_MUL_F32_E32     19, R_VSRC(19), 22
    R4_V_ADD_F32_E32     19, R_VSRC(19), 23
    R4_V_MOV_B32_E32     18, R_VSRC(21)

    R4_V_MUL_F32_E32     14, R_VSRC(14), 22
    R4_V_FMAC_F32_E32    14, R_VSRC(23), 6
    R4_V_MUL_F32_E32     15, R_VSRC(15), 22
    R4_V_FMAC_F32_E32    15, R_VSRC(23), 7
    R4_V_MUL_F32_E32     16, R_VSRC(16), 22
    R4_V_FMAC_F32_E32    16, R_VSRC(23), 8
    R4_V_MUL_F32_E32     17, R_VSRC(17), 22
    R4_V_FMAC_F32_E32    17, R_VSRC(23), 9

    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, 16
    R4_S_CBRANCH_SCC1    .ctx_loop
.ctx_done:

    ; --- Loop 2: All B draft tokens [0..B-1] (F32 K_buf/V_buf, non-causal!) ---
    R4_S_MOV_B32         26, R_IMM(0)               ; d = 0..B-1
    R4_S_MOV_B32_LIT     27, 4096                   ; stride per token in K_buf/V_buf
.dft_loop:
    R4_GLOBAL_LOAD_B32   2, 1, 8,  0
    R4_GLOBAL_LOAD_B32   3, 1, 8,  128
    R4_GLOBAL_LOAD_B32   4, 1, 8,  256
    R4_GLOBAL_LOAD_B32   5, 1, 8,  384
    R4_GLOBAL_LOAD_B32   6, 1, 10, 0
    R4_GLOBAL_LOAD_B32   7, 1, 10, 128
    R4_GLOBAL_LOAD_B32   8, 1, 10, 256
    R4_GLOBAL_LOAD_B32   9, 1, 10, 384
    R4_S_WAIT_LOADCNT    0

    R4_V_MUL_F32_E32     20, R_VSRC(10), 2
    R4_V_FMAC_F32_E32    20, R_VSRC(11), 3
    R4_V_FMAC_F32_E32    20, R_VSRC(12), 4
    R4_V_FMAC_F32_E32    20, R_VSRC(13), 5
    R4_WAVE32_SUM_F32    20, 21
    R4_V_READFIRSTLANE_B32 32, 20
    R4_V_MOV_B32_E32     20, 32
    R4_V_MUL_F32_LIT     20, 0x3DB504F3, 20

    R4_V_MAX_NUM_F32_E32 21, R_VSRC(18), 20
    R4_V_SUB_F32_E32     22, R_VSRC(18), 21
    R4_V_MUL_F32_LIT     22, 0x3FB8AA3B, 22
    R4_V_EXP_F32_E32     22, R_VSRC(22)
    R4_V_SUB_F32_E32     23, R_VSRC(20), 21
    R4_V_MUL_F32_LIT     23, 0x3FB8AA3B, 23
    R4_V_EXP_F32_E32     23, R_VSRC(23)
    R4_V_MUL_F32_E32     19, R_VSRC(19), 22
    R4_V_ADD_F32_E32     19, R_VSRC(19), 23
    R4_V_MOV_B32_E32     18, R_VSRC(21)

    R4_V_MUL_F32_E32     14, R_VSRC(14), 22
    R4_V_FMAC_F32_E32    14, R_VSRC(23), 6
    R4_V_MUL_F32_E32     15, R_VSRC(15), 22
    R4_V_FMAC_F32_E32    15, R_VSRC(23), 7
    R4_V_MUL_F32_E32     16, R_VSRC(16), 22
    R4_V_FMAC_F32_E32    16, R_VSRC(23), 8
    R4_V_MUL_F32_E32     17, R_VSRC(17), 22
    R4_V_FMAC_F32_E32    17, R_VSRC(23), 9

    R4_S_ADD_CO_U32      8,  8,  27
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 27
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, 18
    R4_S_CBRANCH_SCC1    .dft_loop

    ; Normalize O[0..3] /= l_sum and inline Q8_1 quantize!
    R4_V_RCP_F32_E32     19, R_VSRC(19)
    R4_S_LSHL_B32        23, 21, R_IMM(7)           ; h * 128
    R4_V_ADD_NC_U32_E32  6, 23, 0                   ; gid = h*128 + lane

    R4_V_MUL_F32_E32     14, R_VSRC(14), 19
    WAVE32_QUANT_Q8_1    14, 6, 4, 20, 24
    R4_V_ADD_NC_U32_E32  6, R_IMM(32), 6
    R4_V_MUL_F32_E32     15, R_VSRC(15), 19
    WAVE32_QUANT_Q8_1    15, 6, 4, 20, 24
    R4_V_ADD_NC_U32_E32  6, R_IMM(32), 6
    R4_V_MUL_F32_E32     16, R_VSRC(16), 19
    WAVE32_QUANT_Q8_1    16, 6, 4, 20, 24
    R4_V_ADD_NC_U32_E32  6, R_IMM(32), 6
    R4_V_MUL_F32_E32     17, R_VSRC(17), 19
    WAVE32_QUANT_Q8_1    17, 6, 4, 20, 24

    R4_S_ENDPGM
