; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_build_head_screen.asm - RDNA4 (gfx1201) Load-Time
;   Lloyd-Max 2-Bit LM Head Shadow Builder (int8_w32 -> Chunk-Transposed W_2bit)
;
; Runs once at startup on each rank to build the 102 MiB/GPU
; 2-bit head_screen shadow directly from output_i8 + output_scales in VRAM.
;
; Format (exact match to k_m5_head_screen_2bit.asm & qwen4-exl3 pack_w2bit_row):
;   - R = 128 vocab rows per chunk (n_chunks = N_loc / 128: 1024 TP2 / 2048 TP1)
;   - K = 3072 = 24 groups of 128 elements (g = 0..23)
;   - 4,352 bytes/group (104,448 bytes/chunk):
;       +0..+255:     scales[128]   (fp16, 2B/row)
;       +256..+2303:  codes_lo[128] (4 u32/row = 64 2-bit codes)
;       +2304..+4351: codes_hi[128] (4 u32/row = 64 2-bit codes)
;
; Kernarg (32B):
;   +0x00: u64 W_2bit    (n_chunks * 104448 bytes)
;   +0x08: u64 W_i8      (int8[N_loc, 3072])
;   +0x10: u64 W_scale   (fp16[N_loc, 96])
;   +0x18: u32 N_loc     (131072 or 262144)
;   +0x1C: u32 n_chunks  (1024 or 2048)
; Launch: block_x = 256 (8 Wave32s), grid_x = n_chunks * 256, lds_bytes = 0
; VGPRs: 32 (v0..v31)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"

RDNA4_KERNEL_DESC 256, 32, 0, 32, 0, 0x80
times (256 - 64) db 0

; Lloyd-Max 1-iteration update: s in v12 -> refined s in v12
; Weights in v4..v7; uses v13..v20 scratch; s30=1.5f, s31=3.0f
%macro LLOYD_MAX_ITER 0
    R4_V_RCP_F32_E32     13, R_VSRC(12)             ; inv = 1/s
    R4_V_MOV_B32_E32     14, R_IMM(0)               ; num = 0
    R4_V_MOV_B32_E32     15, R_IMM(0)               ; den = 0
%assign _k 0
%rep 4
    R4_V_MUL_F32_E32     16, R_VSRC(4 + _k), 13     ; w * inv
    R4_V_ADD_F32_E32     16, 30, 16                 ; + 1.5f
    R4_V_RNDNE_F32_E32   16, R_VSRC(16)
    R4_V_MAX_NUM_F32_E32 16, R_IMM(0), 16           ; max(c, 0.0f)
    R4_V_MIN_NUM_F32_E32 16, 31, 16                 ; min(c, 3.0f)
    R4_V_SUBREV_F32_E32  16, 30, 16                 ; l = c - 1.5f (v16 - s30)
    R4_V_FMAC_F32_E32    14, R_VSRC(4 + _k), 16     ; num += w * l
    R4_V_FMAC_F32_E32    15, R_VSRC(16), 16         ; den += l * l
%assign _k (_k + 1)
%endrep
    R4_WAVE32_SUM_F32    14, 16
    R4_WAVE32_SUM_F32    15, 16
    ; Broadcast lane 0 num/den to all lanes
    R4_V_READFIRSTLANE_B32 28, 14
    R4_V_READFIRSTLANE_B32 29, 15
    R4_V_MOV_B32_E32     14, 28
    R4_V_MOV_B32_E32     15, 29
    ; If num > 0 && den > 0: s = num / den
    R4_V_RCP_F32_E32     16, R_VSRC(15)
    R4_V_MUL_F32_E32     16, R_VSRC(14), 16
    R4_V_CMP_LT_F32_E32  R_IMM(0), 14               ; 0 < num
    R4_S_MOV_B32         28, S_VCC_LO
    R4_V_CMP_LT_F32_E32  R_IMM(0), 15               ; 0 < den
    R4_S_AND_B32         S_VCC_LO, 28, S_VCC_LO
    R4_V_CNDMASK_B32_E32 12, R_VSRC(12), 16
%endmacro

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = chunk_id
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=W_2bit, s[6:7]=W_i8, s[8:9]=W_scale, s10=N_loc, s11=n_chunks
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 11
    R4_S_CBRANCH_SCC0    .exit

    ; Lane & wave geometry
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5), 0             ; v2 = wave (0..7)
    R4_V_READFIRSTLANE_B32 12, 2                    ; s12 = wave (0..7)

    ; Constant lane offsets:
    ;   v2 = lane * 4 (W_i8 b32 offset within 128B group)
    ;   v3 = (lane >> 3) * 2 (W_scale u16 offset within 4 scales of group)
    ;   v24 = (lane & 3) * 2 (bit shift 0, 2, 4, 6 inside packed 2-bit word)
    ;   v25 = (lane >> 2) * 4 (byte offset 0..12 for lo, 16..28 for hi)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 1
    R4_V_LSHRREV_B32_E32 3, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 3, R_IMM(1), 3
    R4_V_AND_B32_E32     24, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 24, R_IMM(1), 24           ; (lane & 3) * 2
    R4_V_AND_B32_E32     25, R_IMM(15), 1
    R4_V_LSHRREV_B32_E32 25, R_IMM(2), 25
    R4_V_LSHLREV_B32_E32 25, R_IMM(2), 25           ; ((lane & 15) >> 2) * 4 = 0,4,8,12

    ; Advance W_2bit to chunk_id * 104448 (64-bit safe)
    R4_S_MOV_B32_LIT     14, 104448
    R4_S_MUL_I32         15, 2, 14
    R4_S_MUL_HI_U32      16, 2, 14
    R4_S_ADD_CO_U32      4, 4, 15
    R4_S_ADD_CO_CI_U32   5, 5, 16

    ; Constants
    R4_S_MOV_B32_LIT     30, 0x3FC00000             ; 1.5f
    R4_S_MOV_B32_LIT     31, 0x40400000             ; 3.0f
    R4_S_MOV_B32_LIT     32, 0x3C000000             ; 1/128.0f
    R4_S_MOV_B32_LIT     33, 0x3F7EE632             ; 0.9957f
    R4_S_MOV_B32_LIT     34, 3072
    R4_S_MOV_B32_LIT     35, 192
    R4_S_MOV_B32_LIT     36, 4352
    R4_S_MOV_B32_LIT     37, 0x00000400             ; perm0
    R4_S_MOV_B32_LIT     38, 0x05040100             ; perm1

    ; Row loop: r_in = wave, wave+8, ..., wave+120 (< 128)
    R4_S_MOV_B32         13, 12                     ; s13 = r_in (0..127)
.row_lp:
    R4_S_LSHL_B32        14, 2, R_IMM(7)            ; chunk_id * 128
    R4_S_ADD_CO_U32      14, 14, 13                 ; s14 = global local row r
    R4_S_CMP_LT_U32      14, 10                     ; r < N_loc?
    R4_S_CBRANCH_SCC0    .exit

    ; Compute W_i8 row ptr -> s[16:17] (64-bit safe)
    R4_S_MUL_I32         18, 14, 34
    R4_S_MUL_HI_U32      19, 14, 34
    R4_S_ADD_CO_U32      16, 6, 18
    R4_S_ADD_CO_CI_U32   17, 7, 19

    ; Compute W_scale row ptr -> s[20:21]
    R4_S_MUL_I32         18, 14, 35
    R4_S_MUL_HI_U32      19, 14, 35
    R4_S_ADD_CO_U32      20, 8, 18
    R4_S_ADD_CO_CI_U32   21, 9, 19

    ; Group ptr inside chunk -> s[22:23] = W_2bit_chunk
    R4_S_MOV_B32         22, 4
    R4_S_MOV_B32         23, 5

    ; Precompute r_in * 2 (v26) and r_in * 16 + v25 (v27)
    R4_S_LSHL_B32        18, 13, R_IMM(1)
    R4_V_MOV_B32_E32     26, 18                     ; v26 = r_in * 2
    R4_S_LSHL_B32        18, 13, R_IMM(4)
    R4_V_ADD_NC_U32_E32  27, 18, 25                 ; v27 = r_in * 16 + ((lane&15)>>2)*4

    R4_S_MOV_B32         24, R_IMM(0)               ; s24 = g (0..23)
.grp_lp:
    ; Load 4 int8s + fp16 scale
    R4_GLOBAL_LOAD_B32   8, 2, 16, 0
    R4_GLOBAL_LOAD_U16   9, 3, 20, 0
    R4_S_WAIT_LOADCNT    0

    ; Unpack 4 int8s -> f32 * scale in v4..v7
    R4_V_CVT_F32_F16_E32 9, R_VSRC(9)
    R4_V_BFE_I32         4, R_VSRC(8), R_IMM(0),  R_IMM(8)
    R4_V_BFE_I32         5, R_VSRC(8), R_IMM(8),  R_IMM(8)
    R4_V_BFE_I32         6, R_VSRC(8), R_IMM(16), R_IMM(8)
    R4_V_BFE_I32         7, R_VSRC(8), R_IMM(24), R_IMM(8)
    R4_V_CVT_F32_I32_E32 4, R_VSRC(4)
    R4_V_CVT_F32_I32_E32 5, R_VSRC(5)
    R4_V_CVT_F32_I32_E32 6, R_VSRC(6)
    R4_V_CVT_F32_I32_E32 7, R_VSRC(7)
    R4_V_MUL_F32_E32     4, R_VSRC(9), 4
    R4_V_MUL_F32_E32     5, R_VSRC(9), 5
    R4_V_MUL_F32_E32     6, R_VSRC(9), 6
    R4_V_MUL_F32_E32     7, R_VSRC(9), 7

    ; Initial s = 0.9957 * sqrt(sum(w^2) / 128.0) -> v12
    R4_V_MUL_F32_E32     10, R_VSRC(4), 4
    R4_V_FMAC_F32_E32    10, R_VSRC(5), 5
    R4_V_FMAC_F32_E32    10, R_VSRC(6), 6
    R4_V_FMAC_F32_E32    10, R_VSRC(7), 7
    R4_WAVE32_SUM_F32    10, 11
    R4_V_READFIRSTLANE_B32 28, 10
    R4_V_MOV_B32_E32     10, 28
    R4_V_MUL_F32_E32     10, 32, 10                 ; mean(w^2)
    ; sqrt(x) = (x > 0) ? (x * rsqrt(x)) : 0
    R4_V_RSQ_F32_E32     11, R_VSRC(10)
    R4_V_MUL_F32_E32     11, R_VSRC(10), 11
    R4_V_CMP_LT_F32_E32  R_IMM(0), 10
    R4_V_MOV_B32_E32     12, R_IMM(0)
    R4_V_CNDMASK_B32_E32 12, R_VSRC(12), 11
    R4_V_MUL_F32_E32     12, 33, 12                 ; s = 0.9957 * sigma

    ; 3 Lloyd-Max iterations (when s > 0)
    R4_V_READFIRSTLANE_B32 28, 12
    R4_S_CMP_EQ_U32      28, R_IMM(0)
    R4_S_CBRANCH_SCC1    .s_zero
    LLOYD_MAX_ITER
    LLOYD_MAX_ITER
    LLOYD_MAX_ITER
.s_zero:
    ; Convert s -> fp16, store scale (lane 0), convert back fp16 -> sq (f32)
    R4_V_CVT_F16_F32_E32 13, R_VSRC(12)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_GLOBAL_STORE_B16  26, 13, 22, 0
    R4_S_MOV_B32         S_EXEC_LO, 28

    R4_V_CVT_F32_F16_E32 12, R_VSRC(13)             ; sq
    R4_V_RCP_F32_E32     13, R_VSRC(12)
    R4_V_CMP_LT_F32_E32  R_IMM(0), 12
    R4_V_MOV_B32_E32     14, R_IMM(0)
    R4_V_CNDMASK_B32_E32 13, R_VSRC(14), 13         ; inv = (sq > 0) ? 1/sq : 0

    ; Quantize v4..v7 -> i32 in {0,1,2,3}
%assign _k 0
%rep 4
    R4_V_MUL_F32_E32     (4 + _k), R_VSRC(4 + _k), 13
    R4_V_ADD_F32_E32     (4 + _k), 30, (4 + _k)
    R4_V_RNDNE_F32_E32   (4 + _k), R_VSRC(4 + _k)
    R4_V_MAX_NUM_F32_E32 (4 + _k), R_IMM(0), (4 + _k)
    R4_V_MIN_NUM_F32_E32 (4 + _k), 31, (4 + _k)
    R4_V_CVT_I32_F32_E32 (4 + _k), R_VSRC(4 + _k)
%assign _k (_k + 1)
%endrep

    ; Pack 4 bytes (v4, v5, v6, v7) into u32 v10, shift by (lane & 3)*2, OR across 4-lane quad
    R4_V_PERM_B32        10, R_VSRC(5), R_VSRC(4), 37
    R4_V_PERM_B32        11, R_VSRC(7), R_VSRC(6), 37
    R4_V_PERM_B32        10, R_VSRC(11), R_VSRC(10), 38
    R4_V_LSHLREV_B32_E32 10, R_VSRC(24), 10
    R4_V_MOV_B32_DPP     11, 10, 0x00B1             ; xor 1
    R4_V_OR_B32_E32      10, R_VSRC(10), 11
    R4_V_MOV_B32_DPP     11, 10, 0x004E             ; xor 2
    R4_V_OR_B32_E32      10, R_VSRC(10), 11

    ; Lanes 0,4,8,12 write codes_lo (+256), lanes 16,20,24,28 write codes_hi (+2304)
    R4_V_AND_B32_E32     11, R_IMM(3), 1
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 11               ; (lane & 3) == 0
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_V_CMP_GT_U32_E32  R_IMM(16), 1               ; lane < 16 (codes_lo)
    R4_S_AND_SAVEEXEC_B32 29, S_VCC_LO
    R4_GLOBAL_STORE_B32  27, 10, 22, 256
    R4_S_XOR_B32         S_EXEC_LO, 29, S_EXEC_LO   ; lane >= 16 & (lane&3)==0 (codes_hi)
    R4_GLOBAL_STORE_B32  27, 10, 22, 2304
    R4_S_MOV_B32         S_EXEC_LO, 28

    ; Advance pointers for next group g
    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_CMP_LT_U32      24, R_IMM(24)
    R4_S_CBRANCH_SCC0    .row_next
    R4_S_MOV_B32_LIT     18, 128
    R4_S_ADD_CO_U32      16, 16, 18
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_S_ADD_CO_U32      20, 20, R_IMM(8)
    R4_S_ADD_CO_CI_U32   21, 21, R_IMM(0)
    R4_S_ADD_CO_U32      22, 22, 36
    R4_S_ADD_CO_CI_U32   23, 23, R_IMM(0)
    R4_S_BRANCH          .grp_lp

.row_next:
    R4_S_ADD_CO_U32      13, 13, R_IMM(8)
    R4_S_MOV_B32_LIT     18, 128
    R4_S_CMP_LT_U32      13, 18
    R4_S_CBRANCH_SCC1    .row_lp

.exit:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
