; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; k_hy41_mla_absorb.asm - Absorbed MLA kv_b projections (BF16 kv_b[H, 448, 512]):
;   mode 0 (q_absorb):
;     q_lat[t, h, l] = sum_{k=0..191} q[t, h, k] * bf16(W_k^T[h, l, k])
;     q is [B, H, 256] f32 (first 192 = q_nope), kv_b is [H, 458752 B] where W_k^T[h] is [512, 192] bf16.
;     grid_x = B * H * 512 * 32, block_x = 32 (1 Wave32 per (t, h, l), 0 LDS, coalesced!)
;   mode 1 (v_absorb_gate):
;     out[t, h, v] = (sum_{l=0..511} u_lat[t, h, l] * bf16(kv_b[h*448 + 192 + v, l]))
;                    * sigmoid(gate[t, h, v])
;     u_lat is [B, H, 512] f32, gate is [B, H*256] f32, out is [B, H*256] f32.
;     grid_x = B * H * 256 * 32, block_x = 32 (wg_id = (t*H + h)*256 + v; 1 Wave32/v, 0 LDS.)
;
; Kernarg (64 B):
;   +0x00: u64 out_f32    (m0: q_lat[B,H,512], m1: gated_out[B,H*256])
;   +0x08: u64 in_f32     (m0: q[B,H,256],     m1: u_lat[B,H,512])
;   +0x10: u64 kv_b_bf16  ([H*448, 512] bf16)
;   +0x18: u64 gate_f32   (m1: gate[B,H*256] f32, m0: unused)
;   +0x20: u32 B
;   +0x24: u32 H          (32 or 64)
;   +0x28: u32 log2_H     (5 or 6)
;   +0x2C: u32 mode       (0 = q_absorb, 1 = v_absorb_gate)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "hy41_gpu_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 768, 32, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; wg_id
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=out, s[6:7]=in, s[8:9]=kv_b, s[10:11]=gate
    R4_S_LOAD_B128       12, 0, 32                  ; s12=B, s13=H, s14=log2_H, s15=mode
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      15, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m0_qabsorb
    R4_S_CMP_EQ_U32      15, R_IMM(1)
    R4_S_CBRANCH_SCC1    .m1_vgate
    R4_S_ENDPGM

; ============================================================================
; Mode 0: q_absorb — wg_id = (t*H + h)*512 + l (block_x=32, 1 Wave32/l, 0 LDS!)
; Each lane reads 6 floats of q[t, h, 0..191] and 6 bf16 of W_k^T[h, l, 0..191]
; (100% coalesced across 32 lanes: iter0=k[0..127] b128/b64, iter1=k[128..191] b64/b32!).
; ============================================================================
.m0_qabsorb:
    R4_S_MOV_B32_LIT     16, 511
    R4_S_AND_B32         16, 2, 16                  ; s16 = l (0..511)
    R4_S_LSHR_B32        17, 2, R_IMM(9)            ; s17 = th = t*H + h
    R4_S_LSHR_B32        18, 17, 14                 ; s18 = t
    R4_S_CMP_LT_U32      18, 12
    R4_S_CBRANCH_SCC0    .exit
    R4_S_SUB_CO_U32      19, 13, R_IMM(1)
    R4_S_AND_B32         19, 17, 19                 ; s19 = h

    ; q_base = in + th * 1024 (256 * 4)
    R4_S_LSHL_B32        20, 17, R_IMM(10)
    R4_S_LSHR_B32        21, 17, R_IMM(22)
    R4_S_ADD_CO_U32      6, 6, 20
    R4_S_ADD_CO_CI_U32   7, 7, 21

    ; W_k^T row = kv_b + h * 458752 + l * 384
    R4_S_MOV_B32_LIT     20, 458752
    R4_S_MUL_I32         22, 19, 20
    R4_S_MUL_HI_U32      23, 19, 20
    R4_S_ADD_CO_U32      8, 8, 22
    R4_S_ADD_CO_CI_U32   9, 9, 23
    R4_S_MOV_B32_LIT     20, 384                    ; 192 * 2
    R4_S_MUL_I32         22, 16, 20
    R4_S_ADD_CO_U32      8, 8, 22
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    ; Part 1: k = 0..127 (4 elems/lane -> b128 q, b64 bf16 W_k^T)
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; lane * 16 (q byte off)
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; lane * 8  (bf16 byte off)
    R4_GLOBAL_LOAD_B128  8,  1, 6, 0                ; q[4*lane .. +3]
    R4_GLOBAL_LOAD_B64   12, 2, 8, 0                ; w[4*lane .. +3] (4 bf16)
    ; Part 2: k = 128..191 (2 elems/lane -> b64 q at +512, b32 bf16 at +256)
    R4_V_LSHLREV_B32_E32 3, R_IMM(3), 0             ; lane * 8
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 0             ; lane * 4
    R4_GLOBAL_LOAD_B64   16, 3, 6, 512              ; q[128 + 2*lane .. +1]
    R4_GLOBAL_LOAD_B32   18, 5, 8, 256              ; w[128 + 2*lane .. +1] (2 bf16)
    R4_S_WAIT_LOADCNT    0

    R4_V_AND_B32_LIT     15, 0xFFFF0000, 13
    R4_V_LSHLREV_B32_E32 14, R_IMM(16),  13
    R4_V_AND_B32_LIT     13, 0xFFFF0000, 12
    R4_V_LSHLREV_B32_E32 12, R_IMM(16),  12
    R4_V_MUL_F32_E32     4, R_VSRC(8),   12
    R4_V_FMAC_F32_E32    4, R_VSRC(9),   13
    R4_V_FMAC_F32_E32    4, R_VSRC(10),  14
    R4_V_FMAC_F32_E32    4, R_VSRC(11),  15

    R4_V_AND_B32_LIT     19, 0xFFFF0000, 18
    R4_V_LSHLREV_B32_E32 18, R_IMM(16),  18
    R4_V_FMAC_F32_E32    4, R_VSRC(16),  18
    R4_V_FMAC_F32_E32    4, R_VSRC(17),  19

    R4_WAVE32_SUM_F32    4, 6
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_LSHL_B32        20, 2, R_IMM(2)            ; wg_id * 4
    R4_S_LSHR_B32        21, 2, R_IMM(30)
    R4_S_ADD_CO_U32      4, 4, 20
    R4_S_ADD_CO_CI_U32   5, 5, 21
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_GLOBAL_STORE_B32  3, 4, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_ENDPGM

; ============================================================================
; Mode 1: v_absorb_gate — wg_id = (t*H + h)*256 + v (block_x=32, 1 Wave32/v)
; ============================================================================
.m1_vgate:
    R4_S_MOV_B32_LIT     16, 255
    R4_S_AND_B32         16, 2, 16                  ; s16 = v (0..255)
    R4_S_LSHR_B32        17, 2, R_IMM(8)            ; s17 = th = t*H + h
    R4_S_LSHR_B32        18, 17, 14                 ; s18 = t
    R4_S_CMP_LT_U32      18, 12
    R4_S_CBRANCH_SCC0    .exit
    R4_S_SUB_CO_U32      19, 13, R_IMM(1)
    R4_S_AND_B32         19, 17, 19                 ; s19 = h

    ; u_lat_base = in + th * 2048 (512 * 4)
    R4_S_LSHL_B32        20, 17, R_IMM(11)
    R4_S_LSHR_B32        21, 17, R_IMM(21)
    R4_S_ADD_CO_U32      6, 6, 20
    R4_S_ADD_CO_CI_U32   7, 7, 21

    ; kv_b row = h*448 + 192 + v, byte offset = row * 1024
    R4_S_MOV_B32_LIT     20, 448
    R4_S_MUL_I32         22, 19, 20
    R4_S_ADD_CO_U32_LIT  22, 22, 192
    R4_S_ADD_CO_U32      22, 22, 16                 ; row index
    R4_S_LSHL_B32        23, 22, R_IMM(10)
    R4_S_LSHR_B32        24, 22, R_IMM(22)
    R4_S_ADD_CO_U32      8, 8, 23
    R4_S_ADD_CO_CI_U32   9, 9, 24

    ; Dot u_lat[0..511] (f32) with kv_b[row, 0..511] (bf16): 4 iterations of 4 floats/lane = 16/lane * 32 = 512
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; lane * 16 (u_lat byte off)
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; lane * 8  (bf16 byte off)
%assign _it 0
%rep 4
    R4_GLOBAL_LOAD_B128  8,  1, 6, (_it * 512)
    R4_GLOBAL_LOAD_B64   12, 2, 8, (_it * 256)
    R4_S_WAIT_LOADCNT    0
    R4_V_AND_B32_LIT     15, 0xFFFF0000, 13
    R4_V_LSHLREV_B32_E32 14, R_IMM(16),  13
    R4_V_AND_B32_LIT     13, 0xFFFF0000, 12
    R4_V_LSHLREV_B32_E32 12, R_IMM(16),  12
    R4_V_FMAC_F32_E32    4, R_VSRC(8),  12
    R4_V_FMAC_F32_E32    4, R_VSRC(9),  13
    R4_V_FMAC_F32_E32    4, R_VSRC(10), 14
    R4_V_FMAC_F32_E32    4, R_VSRC(11), 15
%assign _it (_it + 1)
%endrep

    R4_WAVE32_SUM_F32    4, 6
    ; Lane 0 multiplies by sigmoid(gate[wg_id]) and stores out[wg_id]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_LSHL_B32        20, 2, R_IMM(2)            ; wg_id * 4
    R4_S_LSHR_B32        21, 2, R_IMM(30)
    R4_S_ADD_CO_U32      10, 10, 20
    R4_S_ADD_CO_CI_U32   11, 11, 21
    R4_S_ADD_CO_U32      4, 4, 20
    R4_S_ADD_CO_CI_U32   5, 5, 21
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_GLOBAL_LOAD_B32   8, 3, 10, 0                ; gate[wg_id]
    R4_S_WAIT_LOADCNT    0
    HY41_SIGMOID_F32     8, 8, 9
    R4_V_MUL_F32_E32     4, R_VSRC(4), 8
    R4_GLOBAL_STORE_B32  3, 4, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 25

.exit:
    R4_S_ENDPGM
