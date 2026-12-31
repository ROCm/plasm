; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_wide_rw.asm - RDNA4 (gfx1201) Wide-Residual Ops
;
; Mode 0 (wideReadNorm):
;   f[r]   = sigmoid(bf16_to_f32(read_logit[r]))        for r = 0..2
;   mix[c] = bf16r(sum_{r=0..2} f[r] * S[row, r, c])    for c = 0..3071
;   inv    = rsqrt(sum_c(mix[c]^2) / 3072.0 + eps)      (eps = 1e-5f)
;   y[c]   = mix[c] * inv * bf16_to_f32(norm_w[c])
;   Writes out_f32[row, c] = y[c] (if out_f32 != 0)
;      and out_bf16[row, c] = f32_to_bf16_rn(y[c]) (if out_bf16 != 0).
;
; Mode 1 (wideWrite):
;   w[r]   = 2.0 * sigmoid(bf16_to_f32(write_logit[r])) for r = 0..2
;   ret[r] = 1.0 - max_forget * sigmoid(-bf16_to_f32(ret_logit[r])) (0.1f)
;   u[c]   = (flags & 1) ? bf16r(upd[row, c]) : upd[row, c]
;   S[row, r, c] = S[row, r, c] * ret[r] + u[c] * w[r]
;
; Shape-optimized for Mistral 5 Nano: dim = 3072, num_residuals = 3.
;   1 WG of 256 threads per row: 12 floats/thread = 3 x B128 coalesced loads.
;   mix[3072] stays 100% in VGPRs (v16..v27); only 32B LDS for 8-wave sum.
;
; Kernarg (64B):
;   +0x00: u64 streams          (f32[rows, 3, 3072], in for m0, in/out for m1)
;   +0x08: u64 out_f32_or_upd   (m0: f32[rows, 3072] out or 0; m1: f32 upd in)
;   +0x10: u64 out_bf16         (m0: bf16[rows, 3072] out or 0; m1: unused)
;   +0x18: u64 norm_w           (m0: bf16[3072]; m1: unused)
;   +0x20: u64 logit_a          (m0: bf16[3] read_logit; m1: bf16[3] write_logit)
;   +0x28: u64 logit_b          (m1: bf16[3] ret_logit; m0: unused)
;   +0x30: u32 mode             (0 = wideReadNorm, 1 = wideWrite)
;   +0x34: u32 flags            (bit 0: bf16r(upd) in wideWrite)
;   +0x38: f32 eps_or_forget    (m0: eps if !=0 else 1e-5f; m1: max_forget if !=0 else 0.1f)
;   +0x3C: u32 D                (0 -> 3072 Nano fast path; else general D multiple of 4, e.g. 5632)
; Launch: grid_x = rows * 256, block_x = 256, lds_bytes = 32
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"

RDNA4_KERNEL_DESC 256, 64, 32, 32, 0, 0x80
times (256 - 64) db 0

; Helper: exact BF16 round-to-nearest-even (in-place F32 -> rounded F32 in %1)
; Uses %2 as scratch VGPR, s30 = 0x7FFF, s31 = 0xFFFF0000
%macro BF16R_INPLACE 2
    R4_V_BFE_U32         %2, R_VSRC(%1), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  %2, 30, %2
    R4_V_ADD_NC_U32_E32  %1, R_VSRC(%2), %1
    R4_V_AND_B32_E32     %1, 31, %1
%endmacro

; Helper: sigmoid(v%1) -> v%1
%macro SIGMOID_V 1
    R4_V_MUL_F32_LIT     %1, 0xBFB8AA3B, %1         ; -x * log2(e)
    R4_V_EXP_F32_E32     %1, R_VSRC(%1)             ; exp(-x)
    R4_V_ADD_F32_E32     %1, R_F1, %1               ; 1 + exp(-x)
    R4_V_RCP_F32_E32     %1, R_VSRC(%1)             ; 1 / (1 + exp(-x))
%endmacro

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = row = tgid_x
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=streams, s[6:7]=out_f32/upd, s[8:9]=out_bf16, s[10:11]=norm_w
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=logit_a, s[14:15]=logit_b, s16=mode, s17=flags, s18=param
    R4_S_WAIT_KMCNT      0

    ; Common constants
    R4_S_MOV_B32_LIT     30, 0x00007FFF
    R4_S_MOV_B32_LIT     31, 0xFFFF0000

    ; Dispatch general D != 3072 (e.g. 5632 for Flash)
    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC1    .fast_3072
    R4_S_MOV_B32_LIT     29, 3072
    R4_S_CMP_EQ_U32      19, 29
    R4_S_CBRANCH_SCC0    .wide_gen

.fast_3072:
    R4_S_MOV_B32_LIT     29, 12288                  ; 3072 * 4 (one stream stride)

    ; Advance streams by row * 36864
    R4_S_MOV_B32_LIT     26, 36864
    R4_S_MUL_I32         26, 2, 26
    R4_S_ADD_CO_U32      4, 4, 26
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    ; Advance out_f32_or_upd by row * 12288 (if ptr != 0)
    R4_S_OR_B32          26, 6, 7
    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_adv_f32
    R4_S_MUL_I32         26, 2, 29
    R4_S_ADD_CO_U32      6, 6, 26
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
.no_adv_f32:

    ; Advance out_bf16 by row * 6144 (if ptr != 0)
    R4_S_OR_B32          26, 8, 9
    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_adv_bf16
    R4_S_MOV_B32_LIT     26, 6144
    R4_S_MUL_I32         26, 2, 26
    R4_S_ADD_CO_U32      8, 8, 26
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
.no_adv_bf16:

    ; Thread byte offsets
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; v1 = tid * 16 (F32 B128 offset)
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; v2 = tid * 8  (BF16 B64 offset)
    R4_V_MOV_B32_E32     3, R_IMM(0)                ; v3 = 0 for scalar-like u16 loads

    ; Branch on mode
    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC0    .mode_write

; ============================================================================
; MODE 0: wideReadNorm
; ============================================================================
    ; Default eps = 1e-5f if s18 == 0
    R4_S_CMP_EQ_U32      18, R_IMM(0)
    R4_S_CBRANCH_SCC0    .eps_ok
    R4_S_MOV_B32_LIT     18, 0x3727C5AC             ; 1e-5f
.eps_ok:

    ; Load read_logit[0..2] (BF16) -> f[0..2] = sigmoid(read_logit[r]) in s20..s22
    R4_GLOBAL_LOAD_U16   4, 3, 12, 0
    R4_GLOBAL_LOAD_U16   5, 3, 12, 2
    R4_GLOBAL_LOAD_U16   6, 3, 12, 4
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 4, R_IMM(16), 4
    R4_V_LSHLREV_B32_E32 5, R_IMM(16), 5
    R4_V_LSHLREV_B32_E32 6, R_IMM(16), 6
    SIGMOID_V            4
    SIGMOID_V            5
    SIGMOID_V            6
    R4_V_READFIRSTLANE_B32 20, 4                    ; s20 = f[0]
    R4_V_READFIRSTLANE_B32 21, 5                    ; s21 = f[1]
    R4_V_READFIRSTLANE_B32 22, 6                    ; s22 = f[2]

    ; Load S[0] chunks 0,1,2 -> v16..v27
    R4_GLOBAL_LOAD_B128  16, 1, 4, 0
    R4_GLOBAL_LOAD_B128  20, 1, 4, 4096
    R4_GLOBAL_LOAD_B128  24, 1, 4, 8192
    ; Advance streams -> S[1]
    R4_S_ADD_CO_U32      4, 4, 29
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    ; Issue S[1] loads into v4..v15 while waiting on S[0]
    R4_GLOBAL_LOAD_B128  4, 1, 4, 0
    R4_GLOBAL_LOAD_B128  8, 1, 4, 4096
    R4_GLOBAL_LOAD_B128  12, 1, 4, 8192
    R4_S_WAIT_LOADCNT    3                          ; S[0] ready
%assign _i 0
%rep 12
    R4_V_MUL_F32_E32     (16 + _i), 20, (16 + _i)
%assign _i (_i + 1)
%endrep

    R4_S_WAIT_LOADCNT    0                          ; S[1] ready
    ; Advance streams -> S[2]
    R4_S_ADD_CO_U32      4, 4, 29
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
%assign _i 0
%rep 12
    R4_V_FMAC_F32_E32    (16 + _i), 21, (4 + _i)
%assign _i (_i + 1)
%endrep

    ; Load S[2] into v4..v15
    R4_GLOBAL_LOAD_B128  4, 1, 4, 0
    R4_GLOBAL_LOAD_B128  8, 1, 4, 4096
    R4_GLOBAL_LOAD_B128  12, 1, 4, 8192
    R4_S_WAIT_LOADCNT    0
%assign _i 0
%rep 12
    R4_V_FMAC_F32_E32    (16 + _i), 22, (4 + _i)
%assign _i (_i + 1)
%endrep

    ; Exact bf16r(mix) + accumulate sum_sq in v28
    R4_V_MOV_B32_E32     28, R_IMM(0)
%assign _i 0
%rep 12
    BF16R_INPLACE        (16 + _i), 29
    R4_V_FMAC_F32_E32    28, R_VSRC(16 + _i), (16 + _i)
%assign _i (_i + 1)
%endrep

    ; 256-thread sum reduction: Wave32 DPP + 32B LDS across 8 waves
    R4_WAVE32_SUM_F32    28, 29
    R4_V_AND_B32_E32     29, R_IMM(31), 0           ; lane
    R4_V_LSHRREV_B32_E32 3, R_IMM(5), 0             ; wave_id (0..7)
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 3             ; wave_id * 4
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 29
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_DS_STORE_B32      3, 28, 0
    R4_S_MOV_B32         S_EXEC_LO, 23
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Load all 8 wave sums -> v4..v11 and sum into v28
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_LOAD_B32       4, 3, 0
    R4_DS_LOAD_B32       5, 3, 4
    R4_DS_LOAD_B32       6, 3, 8
    R4_DS_LOAD_B32       7, 3, 12
    R4_DS_LOAD_B32       8, 3, 16
    R4_DS_LOAD_B32       9, 3, 20
    R4_DS_LOAD_B32       10, 3, 24
    R4_DS_LOAD_B32       11, 3, 28
    ; Overlap norm_w BF16 loads (3 x B64 = 12 BF16 weights)
    R4_GLOBAL_LOAD_B64   12, 2, 10, 0
    R4_GLOBAL_LOAD_B64   14, 2, 10, 2048
    R4_GLOBAL_LOAD_B64   30, 2, 10, 4096
    R4_S_WAIT_DSCNT      0

    R4_V_ADD_F32_E32     4, R_VSRC(4), 5
    R4_V_ADD_F32_E32     6, R_VSRC(6), 7
    R4_V_ADD_F32_E32     8, R_VSRC(8), 9
    R4_V_ADD_F32_E32     10, R_VSRC(10), 11
    R4_V_ADD_F32_E32     4, R_VSRC(4), 6
    R4_V_ADD_F32_E32     8, R_VSRC(8), 10
    R4_V_ADD_F32_E32     28, R_VSRC(4), 8           ; total sum_sq

    ; inv_rms = rsqrt(sum_sq / 3072.0 + eps)
    R4_V_MUL_F32_LIT     28, 0x39AAAAAB, 28         ; * (1/3072)
    R4_V_ADD_F32_E32     28, 18, 28                 ; + eps
    R4_V_RSQ_F32_E32     28, R_VSRC(28)             ; inv_rms

    R4_S_WAIT_LOADCNT    0                          ; norm_w in v12:13, v14:15, v30:31

    ; Unpack 12 BF16 norm_w weights & scale mix[0..11] *= inv_rms * w
    ; Chunk 0 (v12:13 -> v4..v7)
    R4_V_LSHLREV_B32_E32 4, R_IMM(16), 12
    R4_V_AND_B32_E32     5, 31, 12
    R4_V_LSHLREV_B32_E32 6, R_IMM(16), 13
    R4_V_AND_B32_E32     7, 31, 13
    ; Chunk 1 (v14:15 -> v8..v11)
    R4_V_LSHLREV_B32_E32 8, R_IMM(16), 14
    R4_V_AND_B32_E32     9, 31, 14
    R4_V_LSHLREV_B32_E32 10, R_IMM(16), 15
    R4_V_AND_B32_E32     11, 31, 15
    ; Chunk 2 (v30:31 -> v12..v15)
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 30
    R4_V_AND_B32_E32     13, 31, 30
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 31
    R4_V_AND_B32_E32     15, 31, 31

%assign _i 0
%rep 12
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), 28
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), (4 + _i)
%assign _i (_i + 1)
%endrep

    ; Store out_f32 if non-null
    R4_S_OR_B32          26, 6, 7
    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .skip_f32_out
    R4_COLL_GLOBAL_STORE_B128 1, 16, 6, 0
    R4_COLL_GLOBAL_STORE_B128 1, 20, 6, 4096
    R4_COLL_GLOBAL_STORE_B128 1, 24, 6, 8192
.skip_f32_out:

    ; Store out_bf16 if non-null
    R4_S_OR_B32          26, 8, 9
    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .done
    R4_S_MOV_B32_LIT     27, 0x07060302             ; v_perm_b32 pack (hi16(src1), hi16(src0))
%assign _i 0
%rep 12
    BF16R_INPLACE        (16 + _i), 29
%assign _i (_i + 1)
%endrep
    R4_V_PERM_B32        4, R_VSRC(17), R_VSRC(16), 27
    R4_V_PERM_B32        5, R_VSRC(19), R_VSRC(18), 27
    R4_V_PERM_B32        6, R_VSRC(21), R_VSRC(20), 27
    R4_V_PERM_B32        7, R_VSRC(23), R_VSRC(22), 27
    R4_V_PERM_B32        8, R_VSRC(25), R_VSRC(24), 27
    R4_V_PERM_B32        9, R_VSRC(27), R_VSRC(26), 27
    R4_COLL_GLOBAL_STORE_B64 2, 4, 8, 0
    R4_COLL_GLOBAL_STORE_B64 2, 6, 8, 2048
    R4_COLL_GLOBAL_STORE_B64 2, 8, 8, 4096
    R4_S_BRANCH          .done

; ============================================================================
; MODE 1: wideWrite
; ============================================================================
.mode_write:
    ; Default max_forget = 0.1f if s18 == 0
    R4_S_CMP_EQ_U32      18, R_IMM(0)
    R4_S_CBRANCH_SCC0    .mf_ok
    R4_S_MOV_B32_LIT     18, 0x3DCCCCCD             ; 0.1f
.mf_ok:

    ; Load write_logit[0..2] (s[12:13]) and ret_logit[0..2] (s[14:15]) BF16
    R4_GLOBAL_LOAD_U16   4, 3, 12, 0
    R4_GLOBAL_LOAD_U16   5, 3, 12, 2
    R4_GLOBAL_LOAD_U16   6, 3, 12, 4
    R4_GLOBAL_LOAD_U16   7, 3, 14, 0
    R4_GLOBAL_LOAD_U16   8, 3, 14, 2
    R4_GLOBAL_LOAD_U16   9, 3, 14, 4
    ; Overlap upd F32 loads -> v16..v27
    R4_GLOBAL_LOAD_B128  16, 1, 6, 0
    R4_GLOBAL_LOAD_B128  20, 1, 6, 4096
    R4_GLOBAL_LOAD_B128  24, 1, 6, 8192
    R4_S_WAIT_LOADCNT    0

    ; w[r] = 2.0 * sigmoid(write_logit[r]) -> s20..s22
%assign _r 0
%rep 3
    R4_V_LSHLREV_B32_E32 (4 + _r), R_IMM(16), (4 + _r)
    SIGMOID_V            (4 + _r)
    R4_V_MUL_F32_E32     (4 + _r), R_F2, (4 + _r)
    R4_V_READFIRSTLANE_B32 (20 + _r), (4 + _r)
%assign _r (_r + 1)
%endrep

    ; ret[r] = 1.0 - max_forget * sigmoid(-ret_logit[r]) -> s23..s25
    ; Note: sigmoid(-x) = 1 / (1 + exp(+x))
%assign _r 0
%rep 3
    R4_V_LSHLREV_B32_E32 (7 + _r), R_IMM(16), (7 + _r)
    R4_V_MUL_F32_LIT     (7 + _r), 0x3FB8AA3B, (7 + _r) ; +x * log2(e)
    R4_V_EXP_F32_E32     (7 + _r), R_VSRC(7 + _r)       ; exp(+x)
    R4_V_ADD_F32_E32     (7 + _r), R_F1, (7 + _r)       ; 1 + exp(+x)
    R4_V_RCP_F32_E32     (7 + _r), R_VSRC(7 + _r)       ; sigmoid(-x)
    R4_V_MUL_F32_E32     (7 + _r), 18, (7 + _r)         ; max_forget * sigmoid(-x)
    R4_V_SUB_F32_E32     (7 + _r), R_F1, (7 + _r)       ; 1.0 - ...
    R4_V_READFIRSTLANE_B32 (23 + _r), (7 + _r)
%assign _r (_r + 1)
%endrep

    ; Optional bf16r(upd) if flags & 1
    R4_COLL_S_BITCMP1_B32 17, R_IMM(0)
    R4_S_CBRANCH_SCC0    .no_bf16_upd
%assign _i 0
%rep 12
    BF16R_INPLACE        (16 + _i), 29
%assign _i (_i + 1)
%endrep
.no_bf16_upd:

    ; Update streams r = 0, 1, 2: S[r] = S[r] * ret[r] + upd * w[r]
%assign _r 0
%rep 3
    R4_GLOBAL_LOAD_B128  4, 1, 4, 0
    R4_GLOBAL_LOAD_B128  8, 1, 4, 4096
    R4_GLOBAL_LOAD_B128  12, 1, 4, 8192
    R4_S_WAIT_LOADCNT    0
%assign _i 0
%rep 12
    R4_V_MUL_F32_E32     (4 + _i), (23 + _r), (4 + _i)
    R4_V_FMAC_F32_E32    (4 + _i), (20 + _r), (16 + _i)
%assign _i (_i + 1)
%endrep
    R4_COLL_GLOBAL_STORE_B128 1, 4, 4, 0
    R4_COLL_GLOBAL_STORE_B128 1, 8, 4, 4096
    R4_COLL_GLOBAL_STORE_B128 1, 12, 4, 8192
%if _r < 2
    R4_S_ADD_CO_U32      4, 4, 29
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
%endif
%assign _r (_r + 1)
%endrep

.done:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM

; ============================================================================
; GENERAL D PATH (D != 3072, multiple of 4; e.g. D = 5632 for Flash-422B)
;   s19 = D, s29 = D * 4 (stream stride), s26 = 3 * D * 4
; ============================================================================
.wide_gen:
    R4_S_LSHL_B32        29, 19, R_IMM(2)           ; s29 = D * 4
    R4_S_MUL_I32         26, 29, R_IMM(3)           ; 3 * D * 4
    R4_S_MUL_I32         26, 2, 26
    R4_S_ADD_CO_U32      4, 4, 26
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    R4_S_OR_B32          26, 6, 7
    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .gen_no_f32
    R4_S_MUL_I32         26, 2, 29
    R4_S_ADD_CO_U32      6, 6, 26
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
.gen_no_f32:
    R4_S_OR_B32          26, 8, 9
    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .gen_no_bf16
    R4_S_LSHL_B32        26, 19, R_IMM(1)           ; D * 2
    R4_S_MUL_I32         26, 2, 26
    R4_S_ADD_CO_U32      8, 8, 26
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
.gen_no_bf16:

    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_S_MOV_B32_LIT     32, 4096                   ; chunk stride (256 * 16B)

    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC0    .gen_write

    ; --- General Mode 0: wideReadNorm ---
    R4_S_CMP_EQ_U32      18, R_IMM(0)
    R4_S_CBRANCH_SCC0    .gen_eps_ok
    R4_S_MOV_B32_LIT     18, 0x3727C5AC
.gen_eps_ok:
    R4_GLOBAL_LOAD_U16   4, 3, 12, 0
    R4_GLOBAL_LOAD_U16   5, 3, 12, 2
    R4_GLOBAL_LOAD_U16   6, 3, 12, 4
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 4, R_IMM(16), 4
    R4_V_LSHLREV_B32_E32 5, R_IMM(16), 5
    R4_V_LSHLREV_B32_E32 6, R_IMM(16), 6
    SIGMOID_V            4
    SIGMOID_V            5
    SIGMOID_V            6
    R4_V_READFIRSTLANE_B32 20, 4
    R4_V_READFIRSTLANE_B32 21, 5
    R4_V_READFIRSTLANE_B32 22, 6

    ; Compute s[34:35] = S1, s[36:37] = S2
    R4_S_ADD_CO_U32      34, 4, 29
    R4_S_ADD_CO_CI_U32   35, 5, R_IMM(0)
    R4_S_ADD_CO_U32      36, 34, 29
    R4_S_ADD_CO_CI_U32   37, 35, R_IMM(0)

    ; Pass 1: accumulate sum_sq over chunks of 1024 floats (4096 B)
    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_S_MOV_B32         33, R_IMM(0)               ; base = 0
.gen_r1_lp:
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  1, 33, 1
    R4_V_CMP_GT_U32_E32  29, 1
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .gen_r1_nx
    R4_GLOBAL_LOAD_B128  16, 1, 4,  0
    R4_GLOBAL_LOAD_B128  4,  1, 34, 0
    R4_GLOBAL_LOAD_B128  8,  1, 36, 0
    R4_S_WAIT_LOADCNT    0
%assign _i 0
%rep 4
    R4_V_MUL_F32_E32     (16 + _i), 20, (16 + _i)
    R4_V_FMAC_F32_E32    (16 + _i), 21, (4 + _i)
    R4_V_FMAC_F32_E32    (16 + _i), 22, (8 + _i)
    BF16R_INPLACE        (16 + _i), 29
    R4_V_FMAC_F32_E32    28, R_VSRC(16 + _i), (16 + _i)
%assign _i (_i + 1)
%endrep
.gen_r1_nx:
    R4_S_MOV_B32         S_EXEC_LO, 23
    R4_S_ADD_CO_U32      33, 33, 32
    R4_S_CMP_LT_U32      33, 29
    R4_S_CBRANCH_SCC1    .gen_r1_lp

    ; 256-thread sum reduction
    R4_WAVE32_SUM_F32    28, 29
    R4_V_AND_B32_E32     29, R_IMM(31), 0
    R4_V_LSHRREV_B32_E32 3, R_IMM(5), 0
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 3
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 29
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_DS_STORE_B32      3, 28, 0
    R4_S_MOV_B32         S_EXEC_LO, 23
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_DS_LOAD_B32       4, 3, 0
    R4_DS_LOAD_B32       5, 3, 4
    R4_DS_LOAD_B32       6, 3, 8
    R4_DS_LOAD_B32       7, 3, 12
    R4_DS_LOAD_B32       8, 3, 16
    R4_DS_LOAD_B32       9, 3, 20
    R4_DS_LOAD_B32       10, 3, 24
    R4_DS_LOAD_B32       11, 3, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     4, R_VSRC(4), 5
    R4_V_ADD_F32_E32     6, R_VSRC(6), 7
    R4_V_ADD_F32_E32     8, R_VSRC(8), 9
    R4_V_ADD_F32_E32     10, R_VSRC(10), 11
    R4_V_ADD_F32_E32     4, R_VSRC(4), 6
    R4_V_ADD_F32_E32     8, R_VSRC(8), 10
    R4_V_ADD_F32_E32     28, R_VSRC(4), 8

    ; inv_rms = rsqrt(sum_sq / float(D) + eps) -> v28
    R4_V_CVT_F32_U32_E32 4, 19
    R4_V_RCP_F32_E32     4, R_VSRC(4)
    R4_V_MUL_F32_E32     28, R_VSRC(28), 4
    R4_V_ADD_F32_E32     28, 18, 28
    R4_V_RSQ_F32_E32     28, R_VSRC(28)

    ; Pass 2: reload S0/S1/S2 + norm_w, scale by inv_rms * w, store out_f32 / out_bf16
    R4_S_MOV_B32_LIT     27, 0x07060302
    R4_S_MOV_B32         33, R_IMM(0)
.gen_r2_lp:
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  1, 33, 1
    R4_V_CMP_GT_U32_E32  29, 1
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .gen_r2_nx
    R4_V_LSHRREV_B32_E32 2, R_IMM(1), 1             ; bf16 byte offset = off / 2
    R4_GLOBAL_LOAD_B128  16, 1, 4,  0
    R4_GLOBAL_LOAD_B128  4,  1, 34, 0
    R4_GLOBAL_LOAD_B128  8,  1, 36, 0
    R4_GLOBAL_LOAD_B64   12, 2, 10, 0               ; norm_w[4] bf16
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 20, R_IMM(16), 12
    R4_V_AND_B32_E32     21, 31, 12
    R4_V_LSHLREV_B32_E32 22, R_IMM(16), 13
    R4_V_AND_B32_E32     23, 31, 13
%assign _i 0
%rep 4
    R4_V_MUL_F32_E32     (16 + _i), 20, (16 + _i)
    R4_V_FMAC_F32_E32    (16 + _i), 21, (4 + _i)
    R4_V_FMAC_F32_E32    (16 + _i), 22, (8 + _i)
    BF16R_INPLACE        (16 + _i), 29
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), 28
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), (20 + _i)
%assign _i (_i + 1)
%endrep
    R4_S_OR_B32          26, 6, 7
    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .gen_r2_no_f32
    R4_COLL_GLOBAL_STORE_B128 1, 16, 6, 0
.gen_r2_no_f32:
    R4_S_OR_B32          26, 8, 9
    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .gen_r2_nx
%assign _i 0
%rep 4
    BF16R_INPLACE        (16 + _i), 29
%assign _i (_i + 1)
%endrep
    R4_V_PERM_B32        4, R_VSRC(17), R_VSRC(16), 27
    R4_V_PERM_B32        5, R_VSRC(19), R_VSRC(18), 27
    R4_COLL_GLOBAL_STORE_B64 2, 4, 8, 0
.gen_r2_nx:
    R4_S_MOV_B32         S_EXEC_LO, 23
    R4_S_ADD_CO_U32      33, 33, 32
    R4_S_CMP_LT_U32      33, 29
    R4_S_CBRANCH_SCC1    .gen_r2_lp
    R4_S_BRANCH          .done

    ; --- General Mode 1: wideWrite ---
.gen_write:
    R4_S_CMP_EQ_U32      18, R_IMM(0)
    R4_S_CBRANCH_SCC0    .gen_mf_ok
    R4_S_MOV_B32_LIT     18, 0x3DCCCCCD
.gen_mf_ok:
    R4_GLOBAL_LOAD_U16   4, 3, 12, 0
    R4_GLOBAL_LOAD_U16   5, 3, 12, 2
    R4_GLOBAL_LOAD_U16   6, 3, 12, 4
    R4_GLOBAL_LOAD_U16   7, 3, 14, 0
    R4_GLOBAL_LOAD_U16   8, 3, 14, 2
    R4_GLOBAL_LOAD_U16   9, 3, 14, 4
    R4_S_WAIT_LOADCNT    0
%assign _r 0
%rep 3
    R4_V_LSHLREV_B32_E32 (4 + _r), R_IMM(16), (4 + _r)
    SIGMOID_V            (4 + _r)
    R4_V_MUL_F32_E32     (4 + _r), R_F2, (4 + _r)
    R4_V_READFIRSTLANE_B32 (20 + _r), (4 + _r)
%assign _r (_r + 1)
%endrep
%assign _r 0
%rep 3
    R4_V_LSHLREV_B32_E32 (7 + _r), R_IMM(16), (7 + _r)
    R4_V_MUL_F32_LIT     (7 + _r), 0x3FB8AA3B, (7 + _r)
    R4_V_EXP_F32_E32     (7 + _r), R_VSRC(7 + _r)
    R4_V_ADD_F32_E32     (7 + _r), R_F1, (7 + _r)
    R4_V_RCP_F32_E32     (7 + _r), R_VSRC(7 + _r)
    R4_V_MUL_F32_E32     (7 + _r), 18, (7 + _r)
    R4_V_SUB_F32_E32     (7 + _r), R_F1, (7 + _r)
    R4_V_READFIRSTLANE_B32 (23 + _r), (7 + _r)
%assign _r (_r + 1)
%endrep

    R4_S_ADD_CO_U32      34, 4, 29
    R4_S_ADD_CO_CI_U32   35, 5, R_IMM(0)
    R4_S_ADD_CO_U32      36, 34, 29
    R4_S_ADD_CO_CI_U32   37, 35, R_IMM(0)

    R4_S_MOV_B32         33, R_IMM(0)
.gen_w_lp:
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  1, 33, 1
    R4_V_CMP_GT_U32_E32  29, 1
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .gen_w_nx
    R4_GLOBAL_LOAD_B128  16, 1, 6,  0               ; upd
    R4_GLOBAL_LOAD_B128  4,  1, 4,  0               ; S[0]
    R4_GLOBAL_LOAD_B128  8,  1, 34, 0               ; S[1]
    R4_GLOBAL_LOAD_B128  12, 1, 36, 0               ; S[2]
    R4_S_WAIT_LOADCNT    0
    R4_COLL_S_BITCMP1_B32 17, R_IMM(0)
    R4_S_CBRANCH_SCC0    .gen_w_nobf
%assign _i 0
%rep 4
    BF16R_INPLACE        (16 + _i), 29
%assign _i (_i + 1)
%endrep
.gen_w_nobf:
%assign _i 0
%rep 4
    R4_V_MUL_F32_E32     (4 + _i),  23, (4 + _i)
    R4_V_FMAC_F32_E32    (4 + _i),  20, (16 + _i)
    R4_V_MUL_F32_E32     (8 + _i),  24, (8 + _i)
    R4_V_FMAC_F32_E32    (8 + _i),  21, (16 + _i)
    R4_V_MUL_F32_E32     (12 + _i), 25, (12 + _i)
    R4_V_FMAC_F32_E32    (12 + _i), 22, (16 + _i)
%assign _i (_i + 1)
%endrep
    R4_COLL_GLOBAL_STORE_B128 1, 4,  4,  0
    R4_COLL_GLOBAL_STORE_B128 1, 8,  34, 0
    R4_COLL_GLOBAL_STORE_B128 1, 12, 36, 0
.gen_w_nx:
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_ADD_CO_U32      33, 33, 32
    R4_S_CMP_LT_U32      33, 29
    R4_S_CBRANCH_SCC1    .gen_w_lp
    R4_S_BRANCH          .done
