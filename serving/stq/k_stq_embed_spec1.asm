; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; serving/stq/k_stq_embed_spec1.asm - RDNA4 (gfx1201) STQ SPEC1 Embedding
; Gather (any even rate n in [16..128], w15/w16, pack/pair_major, B >= 1,
; optional hc_mult >= 1 stream replication)
;
; Decodes token embeddings from model.embed_tokens.{trellis,suh,svh} stored
; as W[in=D, out=V] (see Sushi src/trellis/sources/stq_embed_source.zig):
;   tmp[k] = sum_{o=0..127} H128[o, id%128] * W_inner[ch*128 + k, blk*128 + o]
;   out[tok, s, ch*128 + c] = (sum_k H128[k, c] * tmp[k]) * suh[ch*128 + c] * svh[id]
;
; Kernarg (96B):
;   +0x00: u64 out_f32       (f32[B, hc_mult, D])
;   +0x08: u64 tok_ids_u32   (u32[B])
;   +0x10: u64 trellis       (u16[D/16, V/16, n] pack or [V/32, D/16, 2, n] pm)
;   +0x18: u64 suh_fp16      (fp16[D])
;   +0x20: u64 svh_fp16      (fp16[V])
;   +0x28: u32 D             (hidden dim, multiple of 128)
;   +0x2C: u32 V             (vocab size, multiple of 128)
;   +0x30: u32 B             (number of tokens >= 1)
;   +0x34: u32 hc_mult       (0 or 1 -> 1; 4 replicates to [B, 4, D])
;   +0x38: u32 n             (even rate in [16..128], e.g. 80 or 96)
;   +0x3C: u32 mult          (SPEC1 mult)
;   +0x40: u32 mask          (SPEC1 mask)
;   +0x44: u32 win_mask      (0x7FFF for w15, 0xFFFF for w16)
;   +0x48: u32 tile_order    (0 = pack, 1 = pair_major)
;   +0x4C: u32 out_tok_stride (bytes between tokens in out_f32; 0 -> hc_mult*D*4)
;   +0x50: u64 reserved
;
; Launch: block_x = 256 (8 Wave32s), grid_x = (B * (D / 128)) * 256
; LDS: 512 bytes, VGPRs: 48 (v0..v47)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"
%include "stq_tables.inc"

RDNA4_KERNEL_DESC 256, 96, 512, 48, 0, 0x80
times (256 - 64) db 0

; Gather word at v_idx (0..W-1) from v2 (0..31) and v3 (32..W-1)
%macro EMB_GATHER_W64 2             ; v_dst, v_idx
    R4_V_AND_B32_E32     36, R_IMM(31), %2
    R4_V_LSHLREV_B32_E32 36, R_IMM(2),  36
    R4_DS_BPERMUTE_B32   37, 36, 2
    R4_DS_BPERMUTE_B32   38, 36, 3
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_LE_U32_E32  R_IMM(32), %2
    R4_V_CNDMASK_B32_E32 %1, R_VSRC(37), 38
%endmacro

%macro EMB_EXTRACT_CW96 2           ; v_dst, s_sh
    R4_S_CMP_LT_U32      %2, R_IMM(32)
    R4_S_CBRANCH_SCC0    %%hi
    R4_V_ALIGNBIT_B32    %1, R_VSRC(13), R_VSRC(12), %2
    R4_S_BRANCH          %%done
%%hi:
    R4_S_SUB_CO_U32      55, %2, R_IMM(32)
    R4_V_ALIGNBIT_B32    %1, R_VSRC(14), R_VSRC(13), 55
%%done:
%endmacro

; Decode two SPEC1 codewords (v_cw0, v_cw1) -> scaled fp16x2(w0, w1) in v_dst
%macro EMB_SPEC1_DEC_PAIR 3         ; v_dst, v_cw0, v_cw1
    R4_V_AND_B32_E32     28, 35, %2
    R4_V_AND_B32_E32     29, 35, %3
    R4_V_MUL_LO_U32      28, R_VSRC(28), 33
    R4_V_MUL_LO_U32      29, R_VSRC(29), 33
    R4_V_AND_B32_E32     30, 34, 28
    R4_V_AND_B32_E32     31, 34, 29
    R4_V_PERM_B32        28, R_VSRC(31), R_VSRC(30), R_VSRC(22)
    R4_V_PERM_B32        29, R_VSRC(31), R_VSRC(30), R_VSRC(23)
    R4_V_PK_ADD_F16      %1, R_VSRC(28), R_VSRC(29)
    R4_V_PK_MUL_F16      %1, R_VSRC(%1), R_VSRC(24)
%endmacro

; Parity of low 7 bits of %1 -> sign bit (0 or 0x80000000) in %1; clobbers %2
%macro EMB_SIGN_BIT7 2              ; v_val, v_tmp
    R4_V_LSHRREV_B32_E32 %2, R_IMM(4), %1
    R4_V_XOR_B32_E32     %1, R_VSRC(%1), %2
    R4_V_LSHRREV_B32_E32 %2, R_IMM(2), %1
    R4_V_XOR_B32_E32     %1, R_VSRC(%1), %2
    R4_V_LSHRREV_B32_E32 %2, R_IMM(1), %1
    R4_V_XOR_B32_E32     %1, R_VSRC(%1), %2
    R4_V_LSHLREV_B32_E32 %1, R_IMM(31), %1
%endmacro

    ; --- Load kernargs ---
    R4_S_MOV_B32         3,  S_TTMP9                ; s3 = tgid = tok * (D/128) + ch
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=out, s[6:7]=tok_ids, s[8:9]=trellis, s[10:11]=suh
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=svh, s14=D, s15=V, s16=B, s17=hc_mult, s18=n, s19=mult
    R4_S_LOAD_B128       36, 0, 64                  ; s36=mask, s37=win_mask, s38=tile_order, s39=out_tok_stride (4-aligned)
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32         20, 14                     ; s20 = D
    R4_S_MOV_B32         21, 15                     ; s21 = V
    R4_S_MOV_B32         22, 16                     ; s22 = B
    R4_S_MOV_B32         23, 17                     ; s23 = hc_mult
    R4_S_MOV_B32         32, 18                     ; s32 = n
    R4_S_MOV_B32         33, 19                     ; s33 = mult
    R4_S_MOV_B32         34, 36                     ; s34 = mask
    R4_S_MOV_B32         35, 37                     ; s35 = win_mask
    R4_S_MOV_B32         36, 38                     ; s36 = tile_order
    R4_S_MOV_B32         37, 39                     ; s37 = out_tok_stride

    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC0    .hc_ok
    R4_S_MOV_B32         23, R_IMM(1)
.hc_ok:
    R4_S_CMP_EQ_U32      37, R_IMM(0)
    R4_S_CBRANCH_SCC0    .ots_ok
    R4_S_LSHL_B32        37, 20, R_IMM(2)
    R4_S_MUL_I32         37, 37, 23                 ; hc_mult * D * 4
.ots_ok:

    ; Decompose tgid = tok * n_ch + ch
    R4_S_LSHR_B32        40, 20, R_IMM(7)           ; n_ch = D / 128
    R4_S_MOV_B32         24, R_IMM(0)               ; s24 = tok
    R4_S_MOV_B32         25, 3                      ; s25 = ch
.div_ch:
    R4_S_CMP_LT_U32      25, 40
    R4_S_CBRANCH_SCC1    .div_ch_done
    R4_S_SUB_CO_U32      25, 25, 40
    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_BRANCH          .div_ch
.div_ch_done:
    R4_S_CMP_LT_U32      24, 22
    R4_S_CBRANCH_SCC0    .done

    ; Load tok_id = tok_ids_u32[tok]
    R4_S_LSHL_B32        40, 24, R_IMM(2)
    R4_S_ADD_CO_U32      42, 6,  40
    R4_S_ADD_CO_CI_U32   43, 7,  R_IMM(0)
    R4_S_LOAD_B32        26, 42, 0                  ; s26 = id
    R4_S_WAIT_KMCNT      0

    ; Clamp id < V
    R4_S_CMP_LT_U32      26, 21
    R4_S_CBRANCH_SCC1    .id_ok
    R4_S_MOV_B32         26, R_IMM(0)
.id_ok:
    R4_S_LSHR_B32        27, 26, R_IMM(7)           ; s27 = blk = id >> 7
    R4_S_MOV_B32_LIT     28, 127
    R4_S_AND_B32         28, 26, 28                 ; s28 = col = id & 127

    ; Lane & wave geometry
    R4_V_AND_B32_E32     1,  R_IMM(31), 0           ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2,  R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 16, 2                    ; s16 = wave (0..7)

    ; W = n >> 1, Wm1 = W - 1
    R4_S_LSHR_B32        42, 32, R_IMM(1)           ; s42 = W
    R4_S_SUB_CO_U32      43, 42, R_IMM(1)           ; s43 = W - 1

    ; Precompute shifts sh0..sh6 in s44..s50 (sh7 = 0)
    R4_S_LSHR_B32        44, 32, R_IMM(4)
    R4_S_SUB_CO_U32      44, 42, 44
    R4_S_LSHR_B32        45, 32, R_IMM(3)
    R4_S_SUB_CO_U32      45, 42, 45
    R4_S_MUL_I32         46, 32, R_IMM(3)
    R4_S_LSHR_B32        46, 46, R_IMM(4)
    R4_S_SUB_CO_U32      46, 42, 46
    R4_S_LSHR_B32        47, 32, R_IMM(2)
    R4_S_SUB_CO_U32      47, 42, 47
    R4_S_MUL_I32         48, 32, R_IMM(5)
    R4_S_LSHR_B32        48, 48, R_IMM(4)
    R4_S_SUB_CO_U32      48, 42, 48
    R4_S_MUL_I32         49, 32, R_IMM(3)
    R4_S_LSHR_B32        49, 49, R_IMM(3)
    R4_S_SUB_CO_U32      49, 42, 49
    R4_S_MUL_I32         50, 32, R_IMM(7)
    R4_S_LSHR_B32        50, 50, R_IMM(4)
    R4_S_SUB_CO_U32      50, 42, 50

    ; Static lane bit-window indices in v6, v7, v20, v21 and shift in v35
    R4_V_MOV_B32_E32     4,  43                     ; v4 = W - 1
    R4_V_ADD_NC_U32_E32  5,  R_IMM(1), 1
    R4_V_MUL_LO_U32      5,  R_VSRC(5), 42          ; end = (lane+1) * W
    R4_V_SUB_NC_U32_E32  35, R_IMM(0), 5
    R4_V_AND_B32_E32     35, R_IMM(31), 35          ; v35 = s = (-end) & 31
    R4_V_ADD_NC_U32_E32  6,  R_NEG(1), 5
    R4_V_LSHRREV_B32_E32 6,  R_IMM(5), 6            ; v6 = last
    R4_V_ADD_NC_U32_E32  7,  R_NEG(1), 6
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 6
    R4_V_CNDMASK_B32_E32 7,  R_VSRC(7), 4           ; v7 = prev1
    R4_V_ADD_NC_U32_E32  20, R_NEG(1), 7
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 7
    R4_V_CNDMASK_B32_E32 20, R_VSRC(20), 4          ; v20 = prev2
    R4_V_ADD_NC_U32_E32  21, R_NEG(1), 20
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 20
    R4_V_CNDMASK_B32_E32 21, R_VSRC(21), 4          ; v21 = prev3

    ; Load offsets: v44 = min(lane, W-1)*4, v45 = min(lane+32, W-1)*4
    R4_V_MIN_U32_E32     44, 43, 1
    R4_V_LSHLREV_B32_E32 44, R_IMM(2), 44
    R4_V_ADD_NC_U32_E32  45, R_IMM(32), 1
    R4_V_MIN_U32_E32     45, 43, 45
    R4_V_LSHLREV_B32_E32 45, R_IMM(2), 45

    ; Decode constants
    R4_V_MOV_B32_LIT     22, STQ_PERM_LO
    R4_V_MOV_B32_LIT     23, STQ_PERM_HI
    R4_V_MOV_B32_LIT     24, STQ_SCALE_PK_F16

    ; col0 (0..7) = lane >> 2 in v46, col1 (8..15) = col0 + 8 in v47
    R4_V_LSHRREV_B32_E32 46, R_IMM(2), 1
    R4_V_ADD_NC_U32_E32  47, R_IMM(8), 46

    ; Zero 4 row accumulators v8..v11
    R4_V_MOV_B32_E32     8,  R_IMM(0)
    R4_V_MOV_B32_E32     9,  R_IMM(0)
    R4_V_MOV_B32_E32     10, R_IMM(0)
    R4_V_MOV_B32_E32     11, R_IMM(0)

    ; Precompute tk = ch*8 + wave (s51), tn0 = blk*8 (s52), tile_bytes = n*2 (s53)
    R4_S_LSHL_B32        51, 25, R_IMM(3)
    R4_S_ADD_CO_U32      51, 51, 16                 ; s51 = tk
    R4_S_LSHL_B32        52, 27, R_IMM(3)           ; s52 = tn0 = blk * 8
    R4_S_LSHL_B32        53, 32, R_IMM(1)           ; s53 = tile_bytes = n * 2

    R4_S_MOV_B32         29, R_IMM(0)               ; s29 = ot = 0..7

    ; ========================================================================
    ; Loop over 8 column tiles ot = 0..7 (128 vocab columns of block blk)
    ; ========================================================================
.ot_loop:
    R4_S_ADD_CO_U32      54, 52, 29                 ; s54 = tn = tn0 + ot
    R4_S_CMP_EQ_U32      36, R_IMM(0)
    R4_S_CBRANCH_SCC0    .ot_pm

    ; pack: tile_idx = tk * OT + tn
    R4_S_LSHR_B32        56, 21, R_IMM(4)           ; OT = V / 16
    R4_S_MUL_I32         56, 51, 56
    R4_S_ADD_CO_U32      56, 56, 54
    R4_S_BRANCH          .ot_addr

.ot_pm:
    ; pair_major: tile_idx = ((tn>>1)*IT + tk)*2 + (tn&1)
    R4_S_LSHR_B32        56, 54, R_IMM(1)
    R4_S_LSHR_B32        57, 20, R_IMM(4)           ; IT = D / 16
    R4_S_MUL_I32         56, 56, 57
    R4_S_ADD_CO_U32      56, 56, 51
    R4_S_LSHL_B32        56, 56, R_IMM(1)
    R4_S_AND_B32         57, 54, R_IMM(1)
    R4_S_OR_B32          56, 56, 57

.ot_addr:
    R4_S_MUL_I32         58, 56, 53
    R4_S_MUL_HI_U32      59, 56, 53
    R4_S_ADD_CO_U32      6,  8,  58
    R4_S_ADD_CO_CI_U32   7,  9,  59

    R4_GLOBAL_LOAD_B32   2,  44, 6, 0
    R4_V_MOV_B32_E32     3,  R_IMM(0)
    R4_S_CMP_LT_U32      R_IMM(32), 42
    R4_S_CBRANCH_SCC0    .ot_no_hi
    R4_GLOBAL_LOAD_B32   3,  45, 6, 0
.ot_no_hi:
    R4_S_WAIT_LOADCNT    0

    ; Gather w_last (v12), w_prev1 (v13), w_prev2 (v14), w_prev3 (v19)
    R4_S_CMP_LT_U32      R_IMM(32), 42
    R4_S_CBRANCH_SCC1    .ot_g64

    R4_V_LSHLREV_B32_E32 36, R_IMM(2), 6
    R4_V_LSHLREV_B32_E32 37, R_IMM(2), 7
    R4_V_LSHLREV_B32_E32 38, R_IMM(2), 20
    R4_DS_BPERMUTE_B32   12, 36, 2
    R4_DS_BPERMUTE_B32   13, 37, 2
    R4_DS_BPERMUTE_B32   14, 38, 2
    R4_S_WAIT_DSCNT      0
    R4_V_MOV_B32_E32     19, R_IMM(0)
    R4_S_BRANCH          .ot_gdone

.ot_g64:
    EMB_GATHER_W64       12, 6
    EMB_GATHER_W64       13, 7
    EMB_GATHER_W64       14, 20
    EMB_GATHER_W64       19, 21

.ot_gdone:
    ; Build 96-bit window: d0 (v12), d1 (v13), d2 (v14)
    R4_V_ALIGNBIT_B32    36, R_VSRC(13), R_VSRC(12), R_VSRC(35)
    R4_V_ALIGNBIT_B32    37, R_VSRC(14), R_VSRC(13), R_VSRC(35)
    R4_V_ALIGNBIT_B32    38, R_VSRC(19), R_VSRC(14), R_VSRC(35)
    R4_V_MOV_B32_E32     12, R_VSRC(36)
    R4_V_MOV_B32_E32     13, R_VSRC(37)
    R4_V_MOV_B32_E32     14, R_VSRC(38)

    ; Decode 4 fp16x2 pairs -> v15 (p0), v16 (p1), v17 (p2), v18 (p3)
    EMB_EXTRACT_CW96     36, 44
    EMB_EXTRACT_CW96     37, 45
    EMB_SPEC1_DEC_PAIR   15, 36, 37

    EMB_EXTRACT_CW96     36, 46
    EMB_EXTRACT_CW96     37, 47
    EMB_SPEC1_DEC_PAIR   16, 36, 37

    EMB_EXTRACT_CW96     36, 48
    EMB_EXTRACT_CW96     37, 49
    EMB_SPEC1_DEC_PAIR   17, 36, 37

    EMB_EXTRACT_CW96     36, 50
    EMB_SPEC1_DEC_PAIR   18, 36, 12

    ; Compute Hadamard sign bits for o0 = ot*16 + col0 (v39) and o1 = ot*16 + col1 (v40)
    R4_S_LSHL_B32        56, 29, R_IMM(4)           ; ot * 16
    R4_V_ADD_NC_U32_E32  39, 56, 46                 ; o0
    R4_V_AND_B32_E32     39, 28, 39                 ; o0 & col
    EMB_SIGN_BIT7        39, 36                     ; v39 = sign0_bit (0 or 0x80000000)

    R4_V_ADD_NC_U32_E32  40, 56, 47                 ; o1
    R4_V_AND_B32_E32     40, 28, 40                 ; o1 & col
    EMB_SIGN_BIT7        40, 36                     ; v40 = sign1_bit (0 or 0x80000000)

    ; Accumulate row0..row3 into v8..v11
    ; p0 = (r0, r1) at col0, p2 = (r0, r1) at col1
    R4_V_LSHRREV_B32_E32 36, R_IMM(16), 15
    R4_V_CVT_F32_F16_E32 28, R_VSRC(15)
    R4_V_CVT_F32_F16_E32 29, R_VSRC(36)
    R4_V_XOR_B32_E32     28, R_VSRC(28), 39
    R4_V_XOR_B32_E32     29, R_VSRC(29), 39
    R4_V_ADD_F32_E32     8,  R_VSRC(8),  28
    R4_V_ADD_F32_E32     9,  R_VSRC(9),  29

    R4_V_LSHRREV_B32_E32 36, R_IMM(16), 17
    R4_V_CVT_F32_F16_E32 28, R_VSRC(17)
    R4_V_CVT_F32_F16_E32 29, R_VSRC(36)
    R4_V_XOR_B32_E32     28, R_VSRC(28), 40
    R4_V_XOR_B32_E32     29, R_VSRC(29), 40
    R4_V_ADD_F32_E32     8,  R_VSRC(8),  28
    R4_V_ADD_F32_E32     9,  R_VSRC(9),  29

    ; p1 = (r2, r3) at col0, p3 = (r2, r3) at col1
    R4_V_LSHRREV_B32_E32 36, R_IMM(16), 16
    R4_V_CVT_F32_F16_E32 28, R_VSRC(16)
    R4_V_CVT_F32_F16_E32 29, R_VSRC(36)
    R4_V_XOR_B32_E32     28, R_VSRC(28), 39
    R4_V_XOR_B32_E32     29, R_VSRC(29), 39
    R4_V_ADD_F32_E32     10, R_VSRC(10), 28
    R4_V_ADD_F32_E32     11, R_VSRC(11), 29

    R4_V_LSHRREV_B32_E32 36, R_IMM(16), 18
    R4_V_CVT_F32_F16_E32 28, R_VSRC(18)
    R4_V_CVT_F32_F16_E32 29, R_VSRC(36)
    R4_V_XOR_B32_E32     28, R_VSRC(28), 40
    R4_V_XOR_B32_E32     29, R_VSRC(29), 40
    R4_V_ADD_F32_E32     10, R_VSRC(10), 28
    R4_V_ADD_F32_E32     11, R_VSRC(11), 29

    R4_S_ADD_CO_U32      29, 29, R_IMM(1)
    R4_S_CMP_LT_U32      29, R_IMM(8)
    R4_S_CBRANCH_SCC1    .ot_loop

    ; ========================================================================
    ; Reduce v8..v11 across 8 column lanes (strides 4, 8, 16) -> lanes 0..3
    ; ========================================================================
    R4_V_ADD_F32_DPP     8,  8,  8,  0x0164
    R4_V_ADD_F32_DPP     9,  9,  9,  0x0164
    R4_V_ADD_F32_DPP     10, 10, 10, 0x0164
    R4_V_ADD_F32_DPP     11, 11, 11, 0x0164

    R4_V_ADD_F32_DPP     8,  8,  8,  0x0168
    R4_V_ADD_F32_DPP     9,  9,  9,  0x0168
    R4_V_ADD_F32_DPP     10, 10, 10, 0x0168
    R4_V_ADD_F32_DPP     11, 11, 11, 0x0168

    R4_V_XOR_B32_E32     7,  R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 7,  R_IMM(2),  7           ; v7 = (lane ^ 16) * 4
    R4_DS_BPERMUTE_B32   28, 7, 8
    R4_DS_BPERMUTE_B32   29, 7, 9
    R4_DS_BPERMUTE_B32   30, 7, 10
    R4_DS_BPERMUTE_B32   31, 7, 11
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     8,  R_VSRC(8),  28
    R4_V_ADD_F32_E32     9,  R_VSRC(9),  29
    R4_V_ADD_F32_E32     10, R_VSRC(10), 30
    R4_V_ADD_F32_E32     11, R_VSRC(11), 31

    ; Lanes 0..3 of each wave write 16 rows into LDS[w*64 .. w*64 + 63]
    ; row0 = lane*2, row1 = lane*2+1, row2 = lane*2+8, row3 = lane*2+9
    R4_V_CMP_GT_U32_E32  R_IMM(4), 1
    R4_S_AND_SAVEEXEC_B32 54, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .lds_skip

    R4_S_LSHL_B32        56, 16, R_IMM(6)           ; wave * 64
    R4_V_LSHLREV_B32_E32 28, R_IMM(3), 1            ; lane * 8 (bytes for row0)
    R4_V_ADD_NC_U32_E32  28, 56, 28
    R4_DS_STORE_B32      28, 8,  0
    R4_DS_STORE_B32      28, 9,  4
    R4_DS_STORE_B32      28, 10, 32
    R4_DS_STORE_B32      28, 11, 36

.lds_skip:
    R4_S_MOV_B32         S_EXEC_LO, 54
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; ========================================================================
    ; Wave 0: FWHT128(tmp) * (1/128) * suh[ch*128..] * svh[id] -> out[tok, s]
    ; ========================================================================
    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC0    .done

    R4_V_LSHLREV_B32_E32 6,  R_IMM(4), 1            ; v6 = lane * 16
    R4_DS_LOAD_B32       24, 6, 0
    R4_DS_LOAD_B32       25, 6, 4
    R4_DS_LOAD_B32       26, 6, 8
    R4_DS_LOAD_B32       27, 6, 12
    R4_S_WAIT_DSCNT      0

    STQ_FWHT128_V24_27_REG 7

    ; Load svh[id] (fp16) via 4-byte aligned scalar load
    R4_S_LSHR_B32        56, 26, R_IMM(1)
    R4_S_LSHL_B32        56, 56, R_IMM(2)           ; (id & ~1) * 2
    R4_S_ADD_CO_U32      58, 12, 56
    R4_S_ADD_CO_CI_U32   59, 13, R_IMM(0)
    R4_S_LOAD_B32        57, 58, 0
    ; Load suh[ch*128 + lane*4 + 0..3] (fp16x4)
    R4_S_LSHL_B32        56, 25, R_IMM(8)           ; ch * 256
    R4_S_ADD_CO_U32      10, 10, 56
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_V_LSHLREV_B32_E32 2,  R_IMM(3), 1            ; lane * 8
    R4_GLOBAL_LOAD_B64   28, 2,  10, 0
    R4_S_WAIT_KMCNT      0
    R4_S_WAIT_LOADCNT    0

    ; Extract svh[id] -> v32 (f32) * (1/128.0f)
    R4_S_AND_B32         56, 26, R_IMM(1)
    R4_S_CMP_EQ_U32      56, R_IMM(0)
    R4_S_CBRANCH_SCC1    .svh_lo
    R4_S_LSHR_B32        57, 57, R_IMM(16)
.svh_lo:
    R4_V_MOV_B32_E32     32, 57
    R4_V_CVT_F32_F16_E32 32, R_VSRC(32)
    R4_S_MOV_B32_LIT     56, 0x3C000000             ; 1.0f / 128.0f
    R4_V_MUL_F32_E32     32, 56, 32                 ; v32 = svh[id] / 128.0f

    ; Unpack suh -> f32 and apply scale
    R4_V_LSHRREV_B32_E32 30, R_IMM(16), 28
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 29
    R4_V_CVT_F32_F16_E32 28, R_VSRC(28)
    R4_V_CVT_F32_F16_E32 30, R_VSRC(30)
    R4_V_CVT_F32_F16_E32 29, R_VSRC(29)
    R4_V_CVT_F32_F16_E32 31, R_VSRC(31)

    R4_V_MUL_F32_E32     28, R_VSRC(32), 28
    R4_V_MUL_F32_E32     30, R_VSRC(32), 30
    R4_V_MUL_F32_E32     29, R_VSRC(32), 29
    R4_V_MUL_F32_E32     31, R_VSRC(32), 31

    R4_V_MUL_F32_E32     24, R_VSRC(28), 24
    R4_V_MUL_F32_E32     25, R_VSRC(30), 25
    R4_V_MUL_F32_E32     26, R_VSRC(29), 26
    R4_V_MUL_F32_E32     27, R_VSRC(31), 27

    ; Base out ptr = out + tok * out_tok_stride + ch * 512
    R4_S_MUL_I32         56, 24, 37
    R4_S_MUL_HI_U32      57, 24, 37
    R4_S_ADD_CO_U32      4,  4,  56
    R4_S_ADD_CO_CI_U32   5,  5,  57
    R4_S_LSHL_B32        56, 25, R_IMM(9)
    R4_S_ADD_CO_U32      4,  4,  56
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)

    ; Store to streams s = 0 .. hc_mult - 1 (stride D * 4)
    R4_S_LSHL_B32        58, 20, R_IMM(2)           ; D * 4
    R4_S_MOV_B32         59, R_IMM(0)
.st_loop:
    R4_GLOBAL_STORE_B128 6,  24, 4, 0
    R4_S_ADD_CO_U32      4,  4,  58
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)
    R4_S_ADD_CO_U32      59, 59, R_IMM(1)
    R4_S_CMP_LT_U32      59, 23
    R4_S_CBRANCH_SCC1    .st_loop

.done:
    R4_S_ENDPGM
