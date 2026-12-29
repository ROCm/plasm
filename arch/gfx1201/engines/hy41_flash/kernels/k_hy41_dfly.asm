; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; k_hy41_dfly.asm - DFly2.1 5-Layer Speculative Drafter Utility Kernel (6 modes)
; Modes (karg+0x3C):
;   0 (dfly_fuse012): x[s,d] = e[s==0?0:1,d] + (s<3 ? f[d]*bf16(gate_s[d]) : 0)
;   1 (dfly_pair_rms_concat): out[0..3071]=RMS(a,wa), out[3072..6143]=RMS(b,wb)
;   2 (dfly_add_rms): s = x + (y?y:0); if (p1) x=s; out = RMS(s, w, 1e-5)
;   3 (dfly_swiglu_scale): out[i] = silu(g[i]) * u[i] * (scale_arr ? scale_arr[p1] : 1)
;   4 (dfly_add_argmax): out_ids[b] = argmax(base[b] + (delta ? delta[b] : 0))
;   5 (dfly_prep_picks): dst[7,514] from src[512] + deduped draft groups g0, g1
; Kernarg (64 B): ptr0..ptr5 at +0x00..+0x28, u32 p0/p1/p2/mode at +0x30..+0x3C.
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "hy41_gpu_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 64, 40, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; wg_id
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=p0, s[6:7]=p1, s[8:9]=p2, s[10:11]=p3
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=p4, s[14:15]=p5, s16=p0, s17=p1, s18=p2, s19=mode
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m0_fuse012
    R4_S_CMP_EQ_U32      19, R_IMM(1)
    R4_S_CBRANCH_SCC1    .m1_pair_rms
    R4_S_CMP_EQ_U32      19, R_IMM(2)
    R4_S_CBRANCH_SCC1    .m2_add_rms
    R4_S_CMP_EQ_U32      19, R_IMM(3)
    R4_S_CBRANCH_SCC1    .m3_swiglu_sc
    R4_S_CMP_EQ_U32      19, R_IMM(4)
    R4_S_CBRANCH_SCC1    .m4_add_argmax
    R4_S_CMP_EQ_U32      19, R_IMM(5)
    R4_S_CBRANCH_SCC1    .m5_prep_picks
    R4_S_ENDPGM

; ============================================================================
; Mode 0: dfly_fuse012 (wg = slot s = 0..q-1, 256 threads x 12 floats = 3072)
; ============================================================================
.m0_fuse012:
    R4_S_CMP_LT_U32      2, 16
    R4_S_CBRANCH_SCC0    .exit
    ; x_out += s * 12288
    R4_S_MOV_B32_LIT     20, 12288
    R4_S_MUL_I32         21, 2, 20
    R4_S_ADD_CO_U32      4, 4, 21
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    ; e_src = (s == 0) ? ptr1 : ptr1 + 12288
    R4_S_CMP_EQ_U32      2, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m0_e_ok
    R4_S_ADD_CO_U32      6, 6, 20
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
.m0_e_ok:
    ; Select gate ptr in s[22:23]: s=0->s[10:11], s=1->s[12:13], s=2->s[14:15], s>=3->0
    R4_S_MOV_B32         22, R_IMM(0)
    R4_S_MOV_B32         23, R_IMM(0)
    R4_S_CMP_EQ_U32      2, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m0_g1
    R4_S_MOV_B32         22, 10
    R4_S_MOV_B32         23, 11
    R4_S_BRANCH          .m0_go
.m0_g1:
    R4_S_CMP_EQ_U32      2, R_IMM(1)
    R4_S_CBRANCH_SCC0    .m0_g2
    R4_S_MOV_B32         22, 12
    R4_S_MOV_B32         23, 13
    R4_S_BRANCH          .m0_go
.m0_g2:
    R4_S_CMP_EQ_U32      2, R_IMM(2)
    R4_S_CBRANCH_SCC0    .m0_go
    R4_S_MOV_B32         22, 14
    R4_S_MOV_B32         23, 15
.m0_go:
    R4_S_OR_B32          24, 22, 23                 ; has_gate
    ; 3 iterations x 4 floats (step 1024 floats = 4096 B, 2048 B bf16)
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; tid * 16 (f32x4)
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; tid * 8  (bf16x4)
%assign _it 0
%rep 3
    R4_GLOBAL_LOAD_B128  4, 1, 6, (_it * 4096)      ; e[0..3]
    R4_S_CMP_EQ_U32      24, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m0_ng_%[_it]
    R4_GLOBAL_LOAD_B128  8,  1, 8,  (_it * 4096)    ; f[0..3]
    R4_GLOBAL_LOAD_B64   12, 2, 22, (_it * 2048)    ; gate bf16[0..3]
    R4_S_WAIT_LOADCNT    0
    HY41_UNPACK_BF16X2   14, 15, 12
    HY41_UNPACK_BF16X2   16, 17, 13
    R4_V_FMAC_F32_E32    4, R_VSRC(8),  14
    R4_V_FMAC_F32_E32    5, R_VSRC(9),  15
    R4_V_FMAC_F32_E32    6, R_VSRC(10), 16
    R4_V_FMAC_F32_E32    7, R_VSRC(11), 17
    R4_S_BRANCH          .m0_st_%[_it]
.m0_ng_%[_it]:
    R4_S_WAIT_LOADCNT    0
.m0_st_%[_it]:
    R4_GLOBAL_STORE_B128 1, 4, 4, (_it * 4096)
%assign _it (_it + 1)
%endrep
    R4_S_ENDPGM

; ============================================================================
; Mode 1: dfly_pair_rms_concat (wg 0 -> half 0 [a, wa], wg 1 -> half 1 [b, wb])
; ============================================================================
.m1_pair_rms:
    R4_S_CMP_EQ_U32      2, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m1_h0
    ; Half 1: out += 12288, in = ptr2 (s[8:9]), w = ptr4 (s[12:13])
    R4_S_MOV_B32_LIT     20, 12288
    R4_S_ADD_CO_U32      4, 4, 20
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_MOV_B32         6, 8
    R4_S_MOV_B32         7, 9
    R4_S_MOV_B32         10, 12
    R4_S_MOV_B32         11, 13
.m1_h0:
    ; Reuse Mode 2 core with y_ptr=0, write_sum=0, row=0.
    R4_S_MOV_B32         2,  R_IMM(0)
    R4_S_MOV_B32         8,  R_IMM(0)
    R4_S_MOV_B32         9,  R_IMM(0)
    R4_S_MOV_B32         16, R_IMM(1)
    R4_S_MOV_B32         17, R_IMM(0)
    R4_S_BRANCH          .m2_add_rms

; ============================================================================
; Mode 2: dfly_add_rms (wg = row t = 0..B-1, D = 3072 = 256 threads x 12 floats)
; ============================================================================
.m2_add_rms:
    R4_S_CMP_LT_U32      2, 16
    R4_S_CBRANCH_SCC0    .exit
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; lane
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0            ; wave
    R4_V_READFIRSTLANE_B32 20, 2                    ; s20 = wave

    R4_S_MOV_B32_LIT     21, 12288
    R4_S_MUL_I32         22, 2, 21
    R4_S_MUL_HI_U32      23, 2, 21
    R4_S_ADD_CO_U32      4, 4, 22                   ; out += t * 12288
    R4_S_ADD_CO_CI_U32   5, 5, 23
    R4_S_ADD_CO_U32      6, 6, 22                   ; x += t * 12288
    R4_S_ADD_CO_CI_U32   7, 7, 23
    R4_S_OR_B32          24, 8, 9                   ; has_y
    R4_S_CMP_EQ_U32      24, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_ny_p
    R4_S_ADD_CO_U32      8, 8, 22                   ; y += t * 12288
    R4_S_ADD_CO_CI_U32   9, 9, 23
.m2_ny_p:
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0             ; tid * 16 (f32x4)
    ; Load 12 floats of x -> v[8..19]
    R4_GLOBAL_LOAD_B128  8,  3, 6, 0
    R4_GLOBAL_LOAD_B128  12, 3, 6, 4096
    R4_GLOBAL_LOAD_B128  16, 3, 6, 8192
    R4_S_CMP_EQ_U32      24, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_ny_add
    R4_GLOBAL_LOAD_B128  20, 3, 8, 0
    R4_GLOBAL_LOAD_B128  24, 3, 8, 4096
    R4_GLOBAL_LOAD_B128  28, 3, 8, 8192
    R4_S_WAIT_LOADCNT    0
%assign _k 0
%rep 12
    R4_V_ADD_F32_E32     (8 + _k), R_VSRC(8 + _k), (20 + _k)
%assign _k (_k + 1)
%endrep
    R4_S_CMP_EQ_U32      17, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m2_ss
    R4_GLOBAL_STORE_B128 3, 8,  6, 0
    R4_GLOBAL_STORE_B128 3, 12, 6, 4096
    R4_GLOBAL_STORE_B128 3, 16, 6, 8192
    R4_S_BRANCH          .m2_ss
.m2_ny_add:
    R4_S_WAIT_LOADCNT    0
.m2_ss:
    ; Sum of squares across 12 floats -> v4
    R4_V_MUL_F32_E32     4, R_VSRC(8), 8
%assign _k 1
%rep 11
    R4_V_FMAC_F32_E32    4, R_VSRC(8 + _k), (8 + _k)
%assign _k (_k + 1)
%endrep
    R4_WAVE32_SUM_F32    4, 32
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_LSHL_B32        21, 20, R_IMM(2)
    R4_V_MOV_B32_E32     32, 21
    R4_DS_STORE_B32      32, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     32, R_IMM(0)
    R4_DS_LOAD_B32       20, 32, 0
    R4_DS_LOAD_B32       21, 32, 4
    R4_DS_LOAD_B32       22, 32, 8
    R4_DS_LOAD_B32       23, 32, 12
    R4_DS_LOAD_B32       24, 32, 16
    R4_DS_LOAD_B32       25, 32, 20
    R4_DS_LOAD_B32       26, 32, 24
    R4_DS_LOAD_B32       27, 32, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     24, R_VSRC(24), 25
    R4_V_ADD_F32_E32     26, R_VSRC(26), 27
    R4_V_ADD_F32_E32     20, R_VSRC(20), 22
    R4_V_ADD_F32_E32     24, R_VSRC(24), 26
    R4_V_ADD_F32_E32     4,  R_VSRC(20), 24

    R4_V_MUL_F32_LIT     4, HY41_INV_3072_EXACT, 4
    R4_V_ADD_F32_LIT     4, HY41_RMS_EPS_F32, 4
    HY41_RSQ_NR_F32      5, 4, 32, 33               ; v5 = inv_rms

    ; Apply w_bf16[3072] (3 chunks of 4 bf16 = 8B each, stride 2048 B)
    R4_V_LSHLREV_B32_E32 34, R_IMM(3), 0            ; tid * 8
    R4_GLOBAL_LOAD_B64   20, 34, 10, 0
    R4_GLOBAL_LOAD_B64   22, 34, 10, 2048
    R4_GLOBAL_LOAD_B64   24, 34, 10, 4096
    R4_S_WAIT_LOADCNT    0
    HY41_UNPACK_BF16X2   26, 27, 20
    HY41_UNPACK_BF16X2   28, 29, 21
    R4_V_MUL_F32_E32     8,  R_VSRC(8),  5
    R4_V_MUL_F32_E32     9,  R_VSRC(9),  5
    R4_V_MUL_F32_E32     10, R_VSRC(10), 5
    R4_V_MUL_F32_E32     11, R_VSRC(11), 5
    R4_V_MUL_F32_E32     8,  R_VSRC(8),  26
    R4_V_MUL_F32_E32     9,  R_VSRC(9),  27
    R4_V_MUL_F32_E32     10, R_VSRC(10), 28
    R4_V_MUL_F32_E32     11, R_VSRC(11), 29
    R4_GLOBAL_STORE_B128 3, 8, 4, 0

    HY41_UNPACK_BF16X2   26, 27, 22
    HY41_UNPACK_BF16X2   28, 29, 23
    R4_V_MUL_F32_E32     12, R_VSRC(12), 5
    R4_V_MUL_F32_E32     13, R_VSRC(13), 5
    R4_V_MUL_F32_E32     14, R_VSRC(14), 5
    R4_V_MUL_F32_E32     15, R_VSRC(15), 5
    R4_V_MUL_F32_E32     12, R_VSRC(12), 26
    R4_V_MUL_F32_E32     13, R_VSRC(13), 27
    R4_V_MUL_F32_E32     14, R_VSRC(14), 28
    R4_V_MUL_F32_E32     15, R_VSRC(15), 29
    R4_GLOBAL_STORE_B128 3, 12, 4, 4096

    HY41_UNPACK_BF16X2   26, 27, 24
    HY41_UNPACK_BF16X2   28, 29, 25
    R4_V_MUL_F32_E32     16, R_VSRC(16), 5
    R4_V_MUL_F32_E32     17, R_VSRC(17), 5
    R4_V_MUL_F32_E32     18, R_VSRC(18), 5
    R4_V_MUL_F32_E32     19, R_VSRC(19), 5
    R4_V_MUL_F32_E32     16, R_VSRC(16), 26
    R4_V_MUL_F32_E32     17, R_VSRC(17), 27
    R4_V_MUL_F32_E32     18, R_VSRC(18), 28
    R4_V_MUL_F32_E32     19, R_VSRC(19), 29
    R4_GLOBAL_STORE_B128 3, 16, 4, 8192
    R4_S_ENDPGM

; ============================================================================
; Mode 3: dfly_swiglu_scale (N multiple of 4, optional * scale_f32[slot])
; ============================================================================
.m3_swiglu_sc:
    R4_S_LSHL_B32        20, 2, R_IMM(8)
    R4_V_ADD_NC_U32_E32  1, 20, 0
    R4_S_LSHR_B32        20, 16, R_IMM(2)           ; N / 4
    R4_V_CMP_GT_U32_E32  20, 1
    R4_S_AND_SAVEEXEC_B32 21, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .exit
    ; Load scale -> s22 (default 1.0f if ptr3 == 0)
    R4_S_MOV_B32_LIT     22, 0x3F800000             ; 1.0f
    R4_S_OR_B32          23, 10, 11
    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m3_sc_ok
    R4_S_LSHL_B32        23, 17, R_IMM(2)           ; slot * 4
    R4_S_ADD_CO_U32      10, 10, 23
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_LOAD_B32        22, 10, 0
    R4_S_WAIT_KMCNT      0
.m3_sc_ok:
    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 1
    R4_GLOBAL_LOAD_B128  4, 2, 6, 0                 ; g[0..3]
    R4_GLOBAL_LOAD_B128  8, 2, 8, 0                 ; u[0..3]
    R4_S_WAIT_LOADCNT    0
%assign _k 0
%rep 4
    HY41_SIGMOID_F32     12, (4 + _k), 13
    R4_V_MUL_F32_E32     (4 + _k), R_VSRC(4 + _k), 12
    R4_V_MUL_F32_E32     (4 + _k), R_VSRC(4 + _k), (8 + _k)
    R4_V_MUL_F32_E32     (4 + _k), 22, (4 + _k)
%assign _k (_k + 1)
%endrep
    R4_GLOBAL_STORE_B128 2, 4, 4, 0
    R4_S_ENDPGM

; ============================================================================
; Mode 4: dfly_add_argmax (wg = row b = 0..B-1; exact argmax over base + delta)
; ============================================================================
.m4_add_argmax:
    R4_S_CMP_LT_U32      2, 17                      ; b < B?
    R4_S_CBRANCH_SCC0    .exit
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; lane
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0            ; wave
    R4_V_READFIRSTLANE_B32 20, 2                    ; s20 = wave

    ; Advance base & optional delta by b * V * 4
    R4_S_LSHL_B32        21, 16, R_IMM(2)           ; V * 4
    R4_S_MUL_I32         22, 2, 21
    R4_S_MUL_HI_U32      23, 2, 21
    R4_S_ADD_CO_U32      6, 6, 22
    R4_S_ADD_CO_CI_U32   7, 7, 23
    R4_S_OR_B32          24, 8, 9                   ; has_delta
    R4_S_CMP_EQ_U32      24, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m4_nd_p
    R4_S_ADD_CO_U32      8, 8, 22
    R4_S_ADD_CO_CI_U32   9, 9, 23
.m4_nd_p:
    R4_V_MOV_B32_LIT     4, HY41_NEG_INF            ; best_val
    R4_V_MOV_B32_E32     5, R_IMM(0)                ; best_idx
    R4_V_MOV_B32_E32     6, R_VSRC(0)               ; idx = tid
.m4_lp:
    R4_V_CMP_GT_U32_E32  16, 6
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m4_lp_done
    R4_V_LSHLREV_B32_E32 7, R_IMM(2), 6
    R4_GLOBAL_LOAD_B32   8, 7, 6, 0                 ; base[idx]
    R4_S_CMP_EQ_U32      24, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m4_nd_ld
    R4_GLOBAL_LOAD_B32   9, 7, 8, 0                 ; delta[idx]
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     8, R_VSRC(8), 9
    R4_S_BRANCH          .m4_cmp
.m4_nd_ld:
    R4_S_WAIT_LOADCNT    0
.m4_cmp:
    R4_V_CMP_GT_F32_E32  R_VSRC(8), 4               ; val > best_val?
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), 8
    R4_V_CNDMASK_B32_E32 5, R_VSRC(5), 6
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_V_ADD_NC_U32_LIT  6, 256, 6
    R4_S_BRANCH          .m4_lp
.m4_lp_done:
    R4_S_MOV_B32         S_EXEC_LO, 25

    ; Wave32 argmax reduction (smallest idx wins ties)
%assign _xo 16
%rep 5
    R4_V_XOR_B32_E32     10, R_IMM(_xo), 1
    R4_V_LSHLREV_B32_E32 10, R_IMM(2), 10
    R4_DS_BPERMUTE_B32   11, 10, 4                  ; other_val
    R4_DS_BPERMUTE_B32   12, 10, 5                  ; other_idx
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_GT_F32_E32  R_VSRC(11), 4              ; other_val > best_val
    R4_S_MOV_B32         26, S_VCC_LO
    R4_V_CMP_EQ_F32_E32  R_VSRC(11), 4              ; tie?
    R4_S_MOV_B32         27, S_VCC_LO
    R4_V_CMP_LT_U32_E32  R_VSRC(12), 5              ; other_idx < best_idx
    R4_S_AND_B32         27, 27, S_VCC_LO
    R4_S_OR_B32          S_VCC_LO, 26, 27
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), 11
    R4_V_CNDMASK_B32_E32 5, R_VSRC(5), 12
%assign _xo (_xo / 2)
%endrep

    ; Lane 0 of each wave writes (val, idx) to LDS[wave*8]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_LSHL_B32        21, 20, R_IMM(3)
    R4_V_MOV_B32_E32     10, 21
    R4_DS_STORE_B32      10, 4, 0
    R4_DS_STORE_B32      10, 5, 4
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Thread 0 picks best of 8 waves and stores out_ids[b]
    R4_S_CMP_EQ_U32      20, R_IMM(0)
    R4_S_CBRANCH_SCC0    .exit
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_V_MOV_B32_E32     10, R_IMM(0)
    R4_DS_LOAD_B32       4, 10, 0
    R4_DS_LOAD_B32       5, 10, 4
    R4_S_WAIT_DSCNT      0
%assign _w 1
%rep 7
    R4_DS_LOAD_B32       11, 10, (_w * 8)
    R4_DS_LOAD_B32       12, 10, (_w * 8 + 4)
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_GT_F32_E32  R_VSRC(11), 4
    R4_S_MOV_B32         26, S_VCC_LO
    R4_V_CMP_EQ_F32_E32  R_VSRC(11), 4
    R4_S_MOV_B32         27, S_VCC_LO
    R4_V_CMP_LT_U32_E32  R_VSRC(12), 5
    R4_S_AND_B32         27, 27, S_VCC_LO
    R4_S_OR_B32          S_VCC_LO, 26, 27
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), 11
    R4_V_CNDMASK_B32_E32 5, R_VSRC(5), 12
%assign _w (_w + 1)
%endrep
    R4_S_LSHL_B32        21, 2, R_IMM(2)            ; b * 4
    R4_V_MOV_B32_E32     10, 21
    R4_GLOBAL_STORE_B32  10, 5, 4, 0                ; out_ids[b] = best_idx
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_ENDPGM

; ============================================================================
; Mode 5: dfly_prep_picks (1 WG of 256 threads -> dst[7, 514] from src[512])
; Broadcasts src[0..511] + up to 2 draft groups g0=(cur_pos>>2), g1=((cur_pos+q-1)>>2)
; without duplicating any group already present in src[511] (target's own group).
; ============================================================================
.m5_prep_picks:
    ; Each thread copies src[tid] and src[tid+256] into all 7 rows of dst[s, 514]
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; tid * 4
    R4_GLOBAL_LOAD_B32   4, 1, 6, 0                 ; src[tid]
    R4_GLOBAL_LOAD_B32   5, 1, 6, 1024              ; src[tid + 256]
    R4_S_WAIT_LOADCNT    0

    ; Thread 0 also computes g0, g1 and checks against src[511] (last group)
    ; s20 = g0 = cur_pos >> 2, s21 = g1 = (cur_pos + q - 1) >> 2
    R4_S_LSHR_B32        20, 16, R_IMM(2)           ; g0 = cur_pos >> 2
    R4_S_ADD_CO_U32      21, 16, 17
    R4_S_SUB_CO_U32      21, 21, R_IMM(1)
    R4_S_LSHR_B32        21, 21, R_IMM(2)           ; g1 = (cur_pos + q - 1) >> 2
    ; Load src[511] (offset 2044) -> s22 via SMEM (src is 4B-aligned)
    R4_S_LOAD_B32        22, 6, 2044                ; last_g = src[511]
    R4_S_WAIT_KMCNT      0
    ; If g0 == last_g: replace g0 with -1 (already in src[511].)
    R4_S_CMP_EQ_U32      20, 22
    R4_S_CBRANCH_SCC0    .m5_g0_ok
    R4_S_MOV_B32         20, R_NEG(1)
.m5_g0_ok:
    ; If g1 == last_g or g1 == (cur_pos >> 2): replace g1 with -1
    R4_S_LSHR_B32        23, 16, R_IMM(2)
    R4_S_CMP_EQ_U32      21, 23
    R4_S_CBRANCH_SCC1    .m5_g1_neg
    R4_S_CMP_EQ_U32      21, 22
    R4_S_CBRANCH_SCC0    .m5_g1_ok
.m5_g1_neg:
    R4_S_MOV_B32         21, R_NEG(1)
.m5_g1_ok:
    ; Write dst[s * 514 * 4 + ...] for s = 0..6 (row stride = 2056 B)
    R4_V_MOV_B32_E32     6, 20                      ; g0
    R4_V_MOV_B32_E32     7, 21                      ; g1
    R4_S_MOV_B32         24, R_IMM(0)               ; s = 0..q-1
.m5_row_lp:
    R4_GLOBAL_STORE_B32  1, 4, 4, 0
    R4_GLOBAL_STORE_B32  1, 5, 4, 1024
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_GLOBAL_STORE_B32  1, 6, 4, 2048              ; slot 512 = g0
    R4_GLOBAL_STORE_B32  1, 7, 4, 2052              ; slot 513 = g1
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_ADD_CO_U32_LIT  4, 4, 2056
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_CMP_LT_U32      24, 17
    R4_S_CBRANCH_SCC1    .m5_row_lp

.exit:
    R4_S_ENDPGM
