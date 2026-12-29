; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/fast_dense/k_fast6_g1_build_head_2bit.asm - RDNA4 (gfx1201)
; Load-Time Lloyd-Max 2-Bit LM Head Shadow Builder from FAST6-G1 Weights
;
; Decodes each 128-element group of each vocab row from FAST6-G1 (w, sc),
; applies inverse sm64_fwht128_v1 (FWHT128 + sm64_sign), runs 3-iteration
; Lloyd-Max 2-bit quantization, and writes the exact W_2bit format consumed
; by serving/stq/k_stq_head_screen_2bit.asm for any N, K multiples of 128.
;
; Output W_2bit chunk-group layout at (chunk_id * G + g) * 4352:
;   +0..+255:     scales[128]   (fp16, 2B/row)
;   +256..+2303:  codes_lo[128] (u32x4/row = 64 2-bit codes for k=0..63)
;   +2304..+4351: codes_hi[128] (u32x4/row = 64 2-bit codes for k=64..127)
;
; Kernarg (64B):
;   +0x00: u64 W_2bit           (n_chunks * (K/128) * 4352 bytes)
;   +0x08: u64 w_i32            (i32[N_loc, k_words])
;   +0x10: u64 sc_f32           (f32[N_loc])
;   +0x18: u64 tables           (FastDenseTables 6656B GPU VA)
;   +0x20: u32 N_loc            (vocab shard size, multiple of 128)
;   +0x24: u32 K                (hidden dim, multiple of 128, e.g. 3072 or 5632)
;   +0x28: u32 k_words          (words_for_k(K))
;   +0x2C: u32 n_chunks         (N_loc / 128)
;   +0x30: u32 k_offset_g       (usually 0)
;   +0x34: u32 reserved
;   +0x38: u64 reserved2
;
; Launch: block_x = 256 (8 Wave32s), grid_x = n_chunks * 256, lds_bytes = 8704
; VGPRs: 48 (v0..v47)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "fast_dense_tables.inc"
%include "fast_dense_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 8704, 48, 0, 0x80
times (256 - 64) db 0

; Lloyd-Max 1-iteration update: s in v39 -> refined s in v39; weights in v24..v27
; Clobbers v35..v38, s60..s61; s50=1.5f, s51=3.0f
%macro FD_LLOYD_MAX_ITER 0
    R4_V_RCP_F32_E32     35, R_VSRC(39)
    R4_V_MOV_B32_E32     36, R_IMM(0)
    R4_V_MOV_B32_E32     37, R_IMM(0)
%assign _k 0
%rep 4
    R4_V_MUL_F32_E32     38, R_VSRC(24 + _k), 35
    R4_V_ADD_F32_E32     38, 50, 38
    R4_V_RNDNE_F32_E32   38, R_VSRC(38)
    R4_V_MAX_NUM_F32_E32 38, R_IMM(0), 38
    R4_V_MIN_NUM_F32_E32 38, 51, 38
    R4_V_SUBREV_F32_E32  38, 50, 38
    R4_V_FMAC_F32_E32    36, R_VSRC(24 + _k), 38
    R4_V_FMAC_F32_E32    37, R_VSRC(38), 38
%assign _k (_k + 1)
%endrep
    R4_WAVE32_SUM_F32    36, 38
    R4_WAVE32_SUM_F32    37, 38
    R4_V_READFIRSTLANE_B32 60, 36
    R4_V_READFIRSTLANE_B32 61, 37
    R4_V_MOV_B32_E32     36, 60
    R4_V_MOV_B32_E32     37, 61
    R4_V_RCP_F32_E32     38, R_VSRC(37)
    R4_V_MUL_F32_E32     38, R_VSRC(36), 38
    R4_V_CMP_LT_F32_E32  R_IMM(0), 36
    R4_S_MOV_B32         60, S_VCC_LO
    R4_V_CMP_LT_F32_E32  R_IMM(0), 37
    R4_S_AND_B32         S_VCC_LO, 60, S_VCC_LO
    R4_V_CNDMASK_B32_E32 39, R_VSRC(39), 38
%endmacro

    R4_S_MOV_B32         2,  S_TTMP9                ; s2 = chunk_id
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=W_2bit, s[6:7]=w_i32, s[8:9]=sc, s[10:11]=tables
    R4_S_LOAD_B256       12, 0, 32                  ; s12=N_loc, s13=K, s14=k_words, s15=n_chunks, s16=k_off_g
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2,  15
    R4_S_CBRANCH_SCC0    .exit

    FD_LOAD_G1_TABLES_F32_LDS 10

    R4_V_AND_B32_E32     1,  R_IMM(31), 0           ; v1 = lane
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 40, 2                    ; s40 = wave (0..7)

    ; Advance W_2bit (s[4:5]) += (u64)chunk_id * G * 4352
    R4_S_LSHR_B32        41, 13, R_IMM(7)           ; s41 = G = K / 128
    R4_S_MOV_B32_LIT     54, 4352
    R4_S_MUL_I32         20, 41, 54                 ; chunk_bytes = G * 4352
    R4_S_MUL_HI_U32      21, 2,  20
    R4_S_MUL_I32         20, 2,  20
    R4_S_ADD_CO_U32      4,  4,  20
    R4_S_ADD_CO_CI_U32   5,  5,  21

    ; sm64_base (s[10:11]) += FD_TBL_SM64_OFF
    R4_S_MOV_B32_LIT     20, FD_TBL_SM64_OFF
    FD_S_ADD64_U32       10, 20

    ; Precompute lane offsets
    R4_V_LSHLREV_B32_E32 2,  R_IMM(1),  1           ; lane * 2
    R4_V_ADD_NC_U32_E32  3,  R_IMM(64), 1           ; 64 + lane
    R4_V_LSHRREV_B32_E32 4,  R_IMM(2),  1           ; sub16
    R4_V_OR_B32_E32      5,  R_IMM(8),  4           ; 8 | sub16
    R4_V_AND_B32_E32     6,  R_IMM(3),  1
    R4_V_LSHLREV_B32_E32 6,  R_IMM(2),  6           ; (lane & 3) * 4
    R4_V_LSHLREV_B32_E32 7,  R_IMM(1),  4           ; sub16 * 2
    R4_V_LSHRREV_B32_E32 9,  R_IMM(3),  1
    R4_V_LSHLREV_B32_E32 9,  R_IMM(2),  9           ; (lane >> 3) * 4
    R4_V_AND_B32_E32     10, R_IMM(7),  1
    R4_V_LSHLREV_B32_E32 10, R_IMM(2),  10          ; (lane & 7) * 4
    R4_V_XOR_B32_E32     42, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 42, R_IMM(2),  42          ; (lane ^ 16) * 4
    R4_V_AND_B32_E32     43, R_IMM(3),  1
    R4_V_LSHLREV_B32_E32 43, R_IMM(1),  43          ; v43 = (lane & 3) * 2
    R4_V_AND_B32_E32     44, R_IMM(15), 1
    R4_V_LSHRREV_B32_E32 44, R_IMM(2),  44
    R4_V_LSHLREV_B32_E32 44, R_IMM(2),  44          ; v44 = ((lane & 15) >> 2) * 4

    ; Constants
    R4_S_MOV_B32_LIT     48, FD_HAD_SCALE_F32
    R4_S_MOV_B32_LIT     49, 0x80000000
    R4_S_MOV_B32_LIT     50, 0x3FC00000             ; 1.5f
    R4_S_MOV_B32_LIT     51, 0x40400000             ; 3.0f
    R4_S_MOV_B32_LIT     52, 0x3C000000             ; 1/128.0f
    R4_S_MOV_B32_LIT     53, 0x3F7EE632             ; 0.9957f
    R4_S_MOV_B32_LIT     55, 0x00000400             ; perm0
    R4_S_MOV_B32_LIT     56, 0x05040100             ; perm1
    R4_S_LSHL_B32        57, 14, R_IMM(2)           ; s57 = row_bytes = k_words * 4
    R4_S_MUL_I32         58, 41, R_IMM(3)
    R4_S_LSHL_B32        58, 58, R_IMM(5)           ; s58 = G * 96 (meta offset in row)

    ; Row loop: r_in = wave, wave+8, ..., < 128
    R4_S_MOV_B32         42, 40                     ; s42 = r_in (0..127)
.row_lp:
    R4_S_LSHL_B32        43, 2,  R_IMM(7)
    R4_S_ADD_CO_U32      43, 43, 42                 ; s43 = row n
    R4_S_CMP_LT_U32      43, 12
    R4_S_CBRANCH_SCC0    .exit

    ; Load sc[n] -> s44
    R4_S_LSHL_B32        20, 43, R_IMM(2)
    R4_S_ADD_CO_U32      22, 8,  20
    R4_S_ADD_CO_CI_U32   23, 9,  R_IMM(0)
    R4_S_LOAD_B32        44, 22, 0

    ; Compute w_row -> s[46:47], meta_base -> s[62:63]
    R4_S_MUL_HI_U32      21, 43, 57
    R4_S_MUL_I32         20, 43, 57
    R4_S_ADD_CO_U32      46, 6,  20
    R4_S_ADD_CO_CI_U32   47, 7,  21
    R4_S_ADD_CO_U32      62, 46, 58
    R4_S_ADD_CO_CI_U32   63, 47, R_IMM(0)

    ; W_2bit group ptr -> s[64:65] = W_2bit_chunk
    R4_S_MOV_B32         64, 4
    R4_S_MOV_B32         65, 5

    ; r_in * 2 -> v45, r_in * 16 + v44 -> v46
    R4_S_LSHL_B32        20, 42, R_IMM(1)
    R4_V_MOV_B32_E32     45, 20
    R4_S_LSHL_B32        20, 42, R_IMM(4)
    R4_V_ADD_NC_U32_E32  46, 20, 44

    R4_S_WAIT_KMCNT      0                          ; s44 = sc[n] ready

    R4_S_MOV_B32         45, R_IMM(0)               ; s45 = g (0..G-1)
.grp_lp:
    ; Load meta_u16
    R4_S_LSHL_B32        20, 45, R_IMM(1)
    R4_S_AND_B32         21, 20, R_NEG(4)
    R4_S_ADD_CO_U32      22, 62, 21
    R4_S_ADD_CO_CI_U32   23, 63, R_IMM(0)
    R4_S_LOAD_B32        24, 22, 0

    R4_S_MUL_I32         20, 45, R_IMM(3)
    R4_S_LSHL_B32        20, 20, R_IMM(5)
    R4_S_ADD_CO_U32      26, 46, 20
    R4_S_ADD_CO_CI_U32   27, 47, R_IMM(0)
    R4_GLOBAL_LOAD_U16   11, 2,  26, 0
    R4_GLOBAL_LOAD_U8    12, 3,  26, 0

    R4_S_ADD_CO_U32      20, 45, 16
    R4_S_LSHL_B32        20, 20, R_IMM(4)
    R4_S_ADD_CO_U32      28, 10, 20
    R4_S_ADD_CO_CI_U32   29, 11, R_IMM(0)
    R4_GLOBAL_LOAD_B32   13, 9,  28, 0

    R4_S_WAIT_KMCNT      0
    R4_S_AND_B32         20, 45, R_IMM(1)
    R4_S_LSHL_B32        20, 20, R_IMM(4)
    R4_S_LSHR_B32        24, 24, 20
    R4_S_MOV_B32_LIT     20, 0xFFFF
    R4_S_AND_B32         24, 24, 20

    R4_S_AND_B32         25, 24, R_IMM(15)
    R4_S_LSHL_B32        25, 25, R_IMM(9)
    R4_S_LSHR_B32        26, 24, R_IMM(4)
    R4_S_LSHR_B32        27, 26, R_IMM(8)
    R4_S_LSHL_B32        27, 27, R_IMM(4)
    R4_S_AND_B32         28, 26, R_IMM(15)
    R4_S_LSHL_B32        28, 28, R_IMM(1)
    R4_S_LSHR_B32        29, 26, R_IMM(4)
    R4_S_AND_B32         29, 29, R_IMM(15)

    R4_V_ADD_NC_U32_E32  14, 27, 7
    R4_DS_LOAD_U16       15, 14, 8192
    R4_V_MOV_B32_E32     14, 28
    R4_DS_LOAD_U16       16, 14, 8448

    R4_V_AND_B32_E32     17, 29, 5
    R4_V_LSHRREV_B32_E32 18, R_IMM(2), 17
    R4_V_XOR_B32_E32     17, R_VSRC(18), 17
    R4_V_LSHRREV_B32_E32 18, R_IMM(1), 17
    R4_V_XOR_B32_E32     17, R_VSRC(18), 17
    R4_V_AND_B32_E32     17, R_IMM(1), 17
    R4_V_SUB_NC_U32_E32  17, R_IMM(0), 17

    R4_S_WAIT_LOADCNT_DSCNT 0

    R4_V_XOR_B32_E32     15, R_VSRC(15), 16
    R4_V_XOR_B32_E32     15, R_VSRC(15), 17
    R4_V_LSHRREV_B32_E32 15, R_VSRC(6), 15
    R4_V_AND_B32_E32     15, R_IMM(15), 15

    ; Decode 4 f32 weights -> v24..v27
    R4_V_AND_B32_E32     16, R_IMM(1),  15
    R4_V_LSHLREV_B32_E32 16, R_IMM(8),  16
    R4_V_AND_B32_E32     17, R_IMM(3),  12
    R4_V_LSHLREV_B32_E32 17, R_IMM(6),  17
    R4_V_AND_B32_E32     18, R_IMM(15), 11
    R4_V_LSHLREV_B32_E32 18, R_IMM(2),  18
    R4_V_OR_B32_E32      16, R_VSRC(16), 17
    R4_V_OR_B32_E32      16, R_VSRC(16), 18
    R4_V_OR_B32_E32      16, 25, 16
    R4_DS_LOAD_B32       24, 16, 0

    R4_V_AND_B32_E32     16, R_IMM(2),  15
    R4_V_LSHLREV_B32_E32 16, R_IMM(7),  16
    R4_V_AND_B32_E32     17, R_IMM(12), 12
    R4_V_LSHLREV_B32_E32 17, R_IMM(4),  17
    R4_V_BFE_U32         18, R_VSRC(11), R_IMM(4), R_IMM(4)
    R4_V_LSHLREV_B32_E32 18, R_IMM(2),  18
    R4_V_OR_B32_E32      16, R_VSRC(16), 17
    R4_V_OR_B32_E32      16, R_VSRC(16), 18
    R4_V_OR_B32_E32      16, 25, 16
    R4_DS_LOAD_B32       25, 16, 0

    R4_V_AND_B32_E32     16, R_IMM(4),  15
    R4_V_LSHLREV_B32_E32 16, R_IMM(6),  16
    R4_V_AND_B32_E32     17, R_IMM(48), 12
    R4_V_LSHLREV_B32_E32 17, R_IMM(2),  17
    R4_V_BFE_U32         18, R_VSRC(11), R_IMM(8), R_IMM(4)
    R4_V_LSHLREV_B32_E32 18, R_IMM(2),  18
    R4_V_OR_B32_E32      16, R_VSRC(16), 17
    R4_V_OR_B32_E32      16, R_VSRC(16), 18
    R4_V_OR_B32_E32      16, 25, 16
    R4_DS_LOAD_B32       26, 16, 0

    R4_V_AND_B32_E32     16, R_IMM(8),  15
    R4_V_LSHLREV_B32_E32 16, R_IMM(5),  16
    R4_V_BFE_U32         17, R_VSRC(12), R_IMM(6), R_IMM(2)
    R4_V_LSHLREV_B32_E32 17, R_IMM(6),  17
    R4_V_BFE_U32         18, R_VSRC(11), R_IMM(12), R_IMM(4)
    R4_V_LSHLREV_B32_E32 18, R_IMM(2),  18
    R4_V_OR_B32_E32      16, R_VSRC(16), 17
    R4_V_OR_B32_E32      16, R_VSRC(16), 18
    R4_V_OR_B32_E32      16, 25, 16
    R4_DS_LOAD_B32       27, 16, 0

    R4_S_WAIT_DSCNT      0

    ; Scale by sc[n] and apply inverse sm64_fwht128_v1 -> unrotated effective weights
    R4_V_MUL_F32_E32     24, 44, 24
    R4_V_MUL_F32_E32     25, 44, 25
    R4_V_MUL_F32_E32     26, 44, 26
    R4_V_MUL_F32_E32     27, 44, 27
    FD_FWHT128_V24_27_NORM 42, 48
    R4_V_LSHRREV_B32_E32 13, R_VSRC(10), 13
    FD_APPLY_SIGN4_V24_27 13, 14, 49

    ; Initial s = 0.9957 * sqrt(sum(w^2) / 128) -> v39
    R4_V_MUL_F32_E32     36, R_VSRC(24), 24
    R4_V_FMAC_F32_E32    36, R_VSRC(25), 25
    R4_V_FMAC_F32_E32    36, R_VSRC(26), 26
    R4_V_FMAC_F32_E32    36, R_VSRC(27), 27
    R4_WAVE32_SUM_F32    36, 37
    R4_V_READFIRSTLANE_B32 60, 36
    R4_V_MOV_B32_E32     36, 60
    R4_V_MUL_F32_E32     36, 52, 36
    R4_V_RSQ_F32_E32     37, R_VSRC(36)
    R4_V_MUL_F32_E32     37, R_VSRC(36), 37
    R4_V_CMP_LT_F32_E32  R_IMM(0), 36
    R4_V_MOV_B32_E32     39, R_IMM(0)
    R4_V_CNDMASK_B32_E32 39, R_VSRC(39), 37
    R4_V_MUL_F32_E32     39, 53, 39

    R4_V_READFIRSTLANE_B32 60, 39
    R4_S_CMP_EQ_U32      60, R_IMM(0)
    R4_S_CBRANCH_SCC1    .s_zero
    FD_LLOYD_MAX_ITER
    FD_LLOYD_MAX_ITER
    FD_LLOYD_MAX_ITER
.s_zero:
    R4_V_CVT_F16_F32_E32 35, R_VSRC(39)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 60, S_VCC_LO
    R4_GLOBAL_STORE_B16  45, 35, 64, 0
    R4_S_MOV_B32         S_EXEC_LO, 60

    R4_V_CVT_F32_F16_E32 39, R_VSRC(35)
    R4_V_RCP_F32_E32     35, R_VSRC(39)
    R4_V_CMP_LT_F32_E32  R_IMM(0), 39
    R4_V_MOV_B32_E32     36, R_IMM(0)
    R4_V_CNDMASK_B32_E32 35, R_VSRC(36), 35

%assign _k 0
%rep 4
    R4_V_MUL_F32_E32     (24 + _k), R_VSRC(24 + _k), 35
    R4_V_ADD_F32_E32     (24 + _k), 50, (24 + _k)
    R4_V_RNDNE_F32_E32   (24 + _k), R_VSRC(24 + _k)
    R4_V_MAX_NUM_F32_E32 (24 + _k), R_IMM(0), (24 + _k)
    R4_V_MIN_NUM_F32_E32 (24 + _k), 51, (24 + _k)
    R4_V_CVT_I32_F32_E32 (24 + _k), R_VSRC(24 + _k)
%assign _k (_k + 1)
%endrep

    R4_V_PERM_B32        36, R_VSRC(25), R_VSRC(24), 55
    R4_V_PERM_B32        37, R_VSRC(27), R_VSRC(26), 55
    R4_V_PERM_B32        36, R_VSRC(37), R_VSRC(36), 56
    R4_V_LSHLREV_B32_E32 36, R_VSRC(43), 36
    R4_V_MOV_B32_DPP     37, 36, 0x00B1
    R4_V_OR_B32_E32      36, R_VSRC(36), 37
    R4_V_MOV_B32_DPP     37, 36, 0x004E
    R4_V_OR_B32_E32      36, R_VSRC(36), 37

    R4_V_AND_B32_E32     37, R_IMM(3), 1
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 37
    R4_S_AND_SAVEEXEC_B32 60, S_VCC_LO
    R4_V_CMP_GT_U32_E32  R_IMM(16), 1
    R4_S_AND_SAVEEXEC_B32 61, S_VCC_LO
    R4_GLOBAL_STORE_B32  46, 36, 64, 256
    R4_S_XOR_B32         S_EXEC_LO, 61, S_EXEC_LO
    R4_GLOBAL_STORE_B32  46, 36, 64, 2304
    R4_S_MOV_B32         S_EXEC_LO, 60

    FD_S_ADD64_U32       64, 54
    R4_S_ADD_CO_U32      45, 45, R_IMM(1)
    R4_S_CMP_LT_U32      45, 41
    R4_S_CBRANCH_SCC1    .grp_lp

    R4_S_ADD_CO_U32      42, 42, R_IMM(8)
    R4_S_MOV_B32_LIT     20, 128
    R4_S_CMP_LT_U32      42, 20
    R4_S_CBRANCH_SCC1    .row_lp

.exit:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
