; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_dsa_kv_idx.asm - RDNA4 (gfx1201) Fused DSA
;   KV+Indexer FP8 E4M3FN Cache Write + LayerNorm Pre-Step (eps=1e-6)
;
; 2 workgroups of 256 threads (grid_x = 512, block_x = 256, lds_bytes = 64):
;   - WG 0 (tgid_x == 0):
;       1. Per-token symmetric OCP FP8 E4M3FN quant of k_in[256] ->
;          k_cache[pos, 256] + k_scale[pos]  (scale = amax>0 ? amax/448 : 1.0)
;       2. Per-token symmetric OCP FP8 E4M3FN quant of v_in[256] ->
;          v_cache[pos, 256] + v_scale[pos]
;       3. If k_idx_in != 0:
;          LayerNorm(k_idx_in[128], w, b, eps=1e-6) -> OCP FP8 E4M3FN ->
;          k_idx_cache[pos, 128] + k_idx_scale[pos]
;   - WG 1 (tgid_x == 1):
;       If q_in != 0:
;          LayerNorm(q_in[3072], q_ln_w, q_ln_b, eps=1e-6) -> q_ln_out[3072]
;          (12 floats/thread = 3 x B128 loads/stores, 100% VGPR-resident)
;
; Kernarg (128B = 0x80):
;   +0x00: u64 k_in          (f32[256])
;   +0x08: u64 v_in          (f32[256])
;   +0x10: u64 k_idx_in      (f32[128] raw pre-LN, or 0)
;   +0x18: u64 k_idx_ln_w    (bf16[128])
;   +0x20: u64 k_idx_ln_b    (bf16[128])
;   +0x28: u64 q_in          (f32[3072] pre-LN, or 0)
;   +0x30: u64 q_ln_w        (bf16[3072])
;   +0x38: u64 q_ln_b        (bf16[3072])
;   +0x40: u64 q_ln_out      (f32[3072])
;   +0x48: u64 k_cache       (u8[max_seq, 256])
;   +0x50: u64 k_scale       (f32[max_seq])
;   +0x58: u64 v_cache       (u8[max_seq, 256])
;   +0x60: u64 v_scale       (f32[max_seq])
;   +0x68: u64 k_idx_cache   (u8[max_seq, 128])
;   +0x70: u64 k_idx_scale   (f32[max_seq])
;   +0x78: u32 pos           (token position 0..max_seq-1)
;   +0x7C: u32 q_dim         (0 -> 3072; Flash uses 5632)
; Launch: grid_x = 512, block_x = 256, lds_bytes = 64
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"

RDNA4_KERNEL_DESC 256, 128, 64, 40, 0, 0x80
times (256 - 64) db 0

; Local verified GFX12 macros
%macro M5_GLOBAL_STORE_B8 4         ; vaddr, vdata, saddr, offset
    dd (0xEE060000 | ((%3) & 0x7F))
    dd (((%2) & 0xFF) << 23)
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro M5_V_MIN_U32_E32 3           ; vdst, src0, vsrc1 (op=0x13 -> 0x26)
    dd ((0x13 << 25) | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
%endmacro

%macro M5_V_MAX_U32_E32 3           ; vdst, src0, vsrc1 (op=0x14 -> 0x28)
    dd ((0x14 << 25) | (((%1) & 0xFF) << 17) | (((%3) & 0xFF) << 9) | ((%2) & 0x1FF))
%endmacro

%macro S_ADD64_U32 3
    R4_S_ADD_CO_U32      %1, %1, %3
    R4_S_ADD_CO_CI_U32   (%1 + 1), (%1 + 1), R_IMM(0)
%endmacro

; Helper: 256-thread SUM reduction of v%1 -> v%2 (uses v%3, v%4, s50; v3=wave*4)
%macro SUM_256_F32 4
    R4_V_MOV_B32_E32     %2, R_VSRC(%1)
    R4_WAVE32_SUM_F32    %2, %3
    R4_V_AND_B32_E32     %3, R_IMM(31), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), %3
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_DS_STORE_B32      3, %2, 0
    R4_S_MOV_B32         S_EXEC_LO, 50
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_V_MOV_B32_E32     %3, R_IMM(0)
    R4_DS_LOAD_B32       %2, %3, 0
    R4_DS_LOAD_B32       %4, %3, 4
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 8
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 12
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 16
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 20
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 24
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %2, R_VSRC(%2), %4
    R4_S_BARRIER
%endmacro

; Helper: 256-thread MAX_NUM reduction of v%1 -> v%2 (uses v%3, v%4, s50; v3=wave*4)
%macro MAX_256_F32 4
    R4_V_MOV_B32_E32     %2, R_VSRC(%1)
    R4_COLL_V_MAX_NUM_F32_DPP %2, %2, %2, 0x00B1
    R4_COLL_V_MAX_NUM_F32_DPP %2, %2, %2, 0x004E
    R4_COLL_V_MAX_NUM_F32_DPP %2, %2, %2, 0x0164
    R4_COLL_V_MAX_NUM_F32_DPP %2, %2, %2, 0x0168
    R4_V_MOV_B32_E32     %3, R_IMM(64)
    R4_DS_BPERMUTE_B32   %3, %3, %2
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %3
    R4_V_AND_B32_E32     %3, R_IMM(31), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), %3
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_DS_STORE_B32      3, %2, 0
    R4_S_MOV_B32         S_EXEC_LO, 50
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER
    R4_V_MOV_B32_E32     %3, R_IMM(0)
    R4_DS_LOAD_B32       %2, %3, 0
    R4_DS_LOAD_B32       %4, %3, 4
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 8
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 12
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 16
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 20
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 24
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %4
    R4_DS_LOAD_B32       %4, %3, 28
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %2, R_VSRC(%2), %4
    R4_S_BARRIER
%endmacro

; Helper: branchless exact OCP FP8 E4M3FN encode: v_in (%1) -> v_out (%2)
; Uses scratch VGPRs v28, v29, v30, v31 and preloaded SGPR constants s32..s40:
;   s32=0x7FFFFFFF, s33=0x7F800000, s34=0x3C800000, s35=0x0007FFFF
;   s36=960, s37=0xFFFFFC40 (-960), s38=0x7E, s39=0x7F, s40=0x80, s41=0x44000000 (512.0f)
%macro F32_TO_FP8_E4M3 2
    R4_V_LSHRREV_B32_E32 28, R_IMM(24), %1
    R4_V_AND_B32_E32     28, 40, 28                 ; v28 = sign = (u >> 24) & 0x80
    R4_V_AND_B32_E32     29, 32, %1                 ; v29 = mag = u & 0x7FFFFFFF
    ; Normal path cn -> v30
    R4_V_BFE_U32         30, R_VSRC(29), R_IMM(20), R_IMM(1)
    R4_V_ADD_NC_U32_E32  30, 35, 30
    R4_V_ADD_NC_U32_E32  30, R_VSRC(29), 30
    R4_V_LSHRREV_B32_E32 30, R_IMM(20), 30          ; qn
    M5_V_MAX_U32_E32     30, 36, 30                 ; max(960, qn)
    R4_V_ADD_NC_U32_E32  30, 37, 30                 ; max(qn - 960, 0)
    M5_V_MIN_U32_E32     30, 38, 30                 ; cn = min(cn, 0x7e)
    ; Subnormal path cb -> v31
    R4_V_MUL_F32_E32     31, 41, 29                 ; a * 512.0f
    R4_V_RNDNE_F32_E32   31, R_VSRC(31)
    R4_V_CVT_I32_F32_E32 31, R_VSRC(31)
    M5_V_MIN_U32_E32     31, R_IMM(8), 31           ; cb = min_u32(rsub, 8)
    ; Select code = (mag < 0x3C800000) ? cb : cn
    R4_V_CMP_GT_U32_E32  34, 29                     ; 0x3C800000 > mag
    R4_V_CNDMASK_B32_E32 %2, R_VSRC(30), 31
    R4_V_OR_B32_E32      %2, R_VSRC(28), %2         ; sign | code
    ; NaN -> 0x7f
    R4_V_CMP_LT_U32_E32  33, 29                     ; 0x7F800000 < mag
    R4_V_MOV_B32_E32     31, 39
    R4_V_CNDMASK_B32_E32 %2, R_VSRC(%2), 31
%endmacro

; ============================================================================
; Prologue
; ============================================================================
    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = wg_id (0 or 1)
    R4_V_LSHRREV_B32_E32 3, R_IMM(5), 0             ; wave_id (0..7)
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 3             ; v3 = wave_id * 4
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 0             ; v4 = tid * 4
    R4_V_MOV_B32_E32     5, R_IMM(0)                ; v5 = 0

    R4_S_CMP_EQ_U32      2, R_IMM(0)
    R4_S_CBRANCH_SCC0    .wg1_q_ln

; ============================================================================
; WG 0: Quantize K[256], V[256], and (if k_idx_in != 0) LayerNorm + Quant k_idx[128]
; ============================================================================
    ; Preload FP8 E4M3FN constants in s32..s44
    R4_S_MOV_B32_LIT     32, 0x7FFFFFFF
    R4_S_MOV_B32_LIT     33, 0x7F800000
    R4_S_MOV_B32_LIT     34, 0x3C800000
    R4_S_MOV_B32_LIT     35, 0x0007FFFF
    R4_S_MOV_B32_LIT     36, 960
    R4_S_MOV_B32_LIT     37, 0xFFFFFC40             ; -960
    R4_S_MOV_B32_LIT     38, 0x7E
    R4_S_MOV_B32_LIT     39, 0x7F
    R4_S_MOV_B32_LIT     40, 0x80
    R4_S_MOV_B32_LIT     41, 0x44000000             ; 512.0f
    R4_S_MOV_B32_LIT     42, 0x43E00000             ; 448.0f
    R4_S_MOV_B32_LIT     43, 0xC3E00000             ; -448.0f
    R4_S_MOV_B32_LIT     44, 0x3B124925             ; 1/448.0f
    R4_S_MOV_B32_LIT     45, 0x7FC00000             ; qNaN

    R4_S_LOAD_B128       4, 0, 0x00                 ; s[4:5]=k_in, s[6:7]=v_in
    R4_S_LOAD_B128       8, 0, 0x48                 ; s[8:9]=k_cache, s[10:11]=k_scale
    R4_S_LOAD_B128       12, 0, 0x58                ; s[12:13]=v_cache, s[14:15]=v_scale
    R4_S_LOAD_B32        16, 0, 0x78                ; s16 = pos
    R4_S_WAIT_KMCNT      0

    ; Load k_in[tid] -> v10, v_in[tid] -> v11
    R4_GLOBAL_LOAD_B32   10, 4, 4, 0
    R4_GLOBAL_LOAD_B32   11, 4, 6, 0
    R4_S_WAIT_LOADCNT    0

    ; --- A. K[256] -> FP8 E4M3FN ---
    R4_V_AND_B32_E32     12, 32, 10                 ; |k|
    MAX_256_F32          12, 13, 14, 15             ; v13 = amax_k
    ; ks = (amax > 0) ? (amax / 448.0f) : 1.0f
    R4_V_MUL_F32_E32     14, 44, 13                 ; amax * (1/448)
    R4_V_MOV_B32_E32     15, R_F1
    R4_V_CMP_LT_F32_E32  R_IMM(0), 13               ; 0.0f < amax
    R4_V_CNDMASK_B32_E32 13, R_VSRC(15), 14         ; v13 = ks
    R4_V_RCP_F32_E32     14, R_VSRC(13)             ; inv_ks
    R4_V_MUL_F32_E32     10, R_VSRC(10), 14         ; k / ks
    R4_V_AND_B32_E32     14, 32, 10                 ; preserve NaN across clamp
    R4_V_MAX_NUM_F32_E32 10, 43, 10                 ; clamp >= -448
    R4_V_MIN_NUM_F32_E32 10, 42, 10                 ; clamp <= 448
    R4_V_CMP_LT_U32_E32  33, 14                     ; 0x7F800000 < |k/ks| (NaN)
    R4_V_MOV_B32_E32     14, 45                     ; qNaN
    R4_V_CNDMASK_B32_E32 10, R_VSRC(10), 14
    F32_TO_FP8_E4M3      10, 15                     ; v15 = fp8(k)

    R4_S_LSHL_B32        17, 16, R_IMM(8)           ; pos * 256
    S_ADD64_U32          8, 8, 17
    M5_GLOBAL_STORE_B8   0, 15, 8, 0                ; k_cache[pos, tid]

    R4_S_LSHL_B32        18, 16, R_IMM(2)           ; pos * 4
    S_ADD64_U32          10, 10, 18
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_GLOBAL_STORE_B32  5, 13, 10, 0               ; k_scale[pos]
    R4_S_MOV_B32         S_EXEC_LO, 50

    ; --- B. V[256] -> FP8 E4M3FN ---
    R4_V_AND_B32_E32     12, 32, 11                 ; |v|
    MAX_256_F32          12, 13, 14, 15             ; v13 = amax_v
    R4_V_MUL_F32_E32     14, 44, 13
    R4_V_MOV_B32_E32     15, R_F1
    R4_V_CMP_LT_F32_E32  R_IMM(0), 13
    R4_V_CNDMASK_B32_E32 13, R_VSRC(15), 14         ; v13 = vs
    R4_V_RCP_F32_E32     14, R_VSRC(13)
    R4_V_MUL_F32_E32     11, R_VSRC(11), 14
    R4_V_AND_B32_E32     14, 32, 11
    R4_V_MAX_NUM_F32_E32 11, 43, 11
    R4_V_MIN_NUM_F32_E32 11, 42, 11
    R4_V_CMP_LT_U32_E32  33, 14
    R4_V_MOV_B32_E32     14, 45
    R4_V_CNDMASK_B32_E32 11, R_VSRC(11), 14
    F32_TO_FP8_E4M3      11, 15                     ; v15 = fp8(v)

    S_ADD64_U32          12, 12, 17                 ; v_cache + pos*256
    M5_GLOBAL_STORE_B8   0, 15, 12, 0               ; v_cache[pos, tid]
    S_ADD64_U32          14, 14, 18                 ; v_scale + pos*4
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_GLOBAL_STORE_B32  5, 13, 14, 0               ; v_scale[pos]
    R4_S_MOV_B32         S_EXEC_LO, 50

    ; --- C. Optional k_idx[128]: LayerNorm(eps=1e-6) -> FP8 E4M3FN ---
    R4_S_LOAD_B64        4, 0, 0x10                 ; k_idx_in
    R4_S_LOAD_B64        6, 0, 0x18                 ; k_idx_ln_w
    R4_S_LOAD_B64        8, 0, 0x20                 ; k_idx_ln_b
    R4_S_LOAD_B64        10, 0, 0x68                ; k_idx_cache
    R4_S_LOAD_B64        12, 0, 0x70                ; k_idx_scale
    R4_S_WAIT_KMCNT      0

    R4_S_OR_B32          19, 4, 5
    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC1    .done

    ; Threads 0..127 load k_idx_in, w, b; threads 128..255 hold 0.0f
    R4_V_MOV_B32_E32     10, R_IMM(0)               ; x = 0
    R4_V_MOV_B32_E32     11, R_IMM(0)               ; w = 0
    R4_V_MOV_B32_E32     12, R_IMM(0)               ; b = 0
    R4_S_MOV_B32_LIT     20, 128
    R4_V_CMP_GT_U32_E32  20, 0                      ; 128 > tid
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_V_LSHLREV_B32_E32 6, R_IMM(1), 0             ; tid * 2
    R4_GLOBAL_LOAD_B32   10, 4, 4, 0                ; x
    R4_GLOBAL_LOAD_U16   11, 6, 6, 0                ; bf16 w
    R4_GLOBAL_LOAD_U16   12, 6, 8, 0                ; bf16 b
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 11, R_IMM(16), 11
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 12
    R4_S_MOV_B32         S_EXEC_LO, 50

    ; Mean over 128
    SUM_256_F32          10, 13, 14, 15             ; sum(x)
    R4_V_MUL_F32_LIT     13, 0x3C000000, 13         ; mean = sum / 128.0f

    ; d = (tid < 128) ? (x - mean) : 0.0f
    R4_V_SUB_F32_E32     14, R_VSRC(10), 13         ; x - mean
    R4_V_MOV_B32_E32     15, R_IMM(0)
    R4_V_CMP_GT_U32_E32  20, 0
    R4_V_CNDMASK_B32_E32 10, R_VSRC(15), 14         ; v10 = d (0 for tid>=128)
    R4_V_MUL_F32_E32     14, R_VSRC(10), 10         ; d^2

    ; Var over 128 + inv_std = rsqrt(var + 1e-6)
    SUM_256_F32          14, 13, 15, 16
    R4_V_MUL_F32_LIT     13, 0x3C000000, 13         ; var = sum(d^2) / 128.0f
    R4_V_ADD_F32_LIT     13, 0x358637BD, 13         ; + 1e-6f
    R4_V_RSQ_F32_E32     13, R_VSRC(13)             ; inv_std

    ; y = d * inv_std * w + b (0 for tid >= 128 since d=w=b=0)
    R4_V_MUL_F32_E32     10, R_VSRC(10), 13
    R4_V_MUL_F32_E32     10, R_VSRC(10), 11
    R4_V_ADD_F32_E32     10, R_VSRC(10), 12

    ; Quantize y[0..127] -> OCP FP8 E4M3FN
    R4_V_AND_B32_E32     12, 32, 10                 ; |y|
    MAX_256_F32          12, 13, 14, 15             ; amax_idx
    R4_V_MUL_F32_E32     14, 44, 13
    R4_V_MOV_B32_E32     15, R_F1
    R4_V_CMP_LT_F32_E32  R_IMM(0), 13
    R4_V_CNDMASK_B32_E32 13, R_VSRC(15), 14         ; v13 = is
    R4_V_RCP_F32_E32     14, R_VSRC(13)
    R4_V_MUL_F32_E32     10, R_VSRC(10), 14
    R4_V_AND_B32_E32     14, 32, 10
    R4_V_MAX_NUM_F32_E32 10, 43, 10
    R4_V_MIN_NUM_F32_E32 10, 42, 10
    R4_V_CMP_LT_U32_E32  33, 14
    R4_V_MOV_B32_E32     14, 45
    R4_V_CNDMASK_B32_E32 10, R_VSRC(10), 14
    F32_TO_FP8_E4M3      10, 15                     ; v15 = fp8(k_idx)

    R4_S_LSHL_B32        17, 16, R_IMM(7)           ; pos * 128
    S_ADD64_U32          10, 10, 17
    R4_V_CMP_GT_U32_E32  20, 0                      ; tid < 128
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    M5_GLOBAL_STORE_B8   0, 15, 10, 0               ; k_idx_cache[pos, tid]
    R4_S_MOV_B32         S_EXEC_LO, 50

    S_ADD64_U32          12, 12, 18                 ; k_idx_scale + pos*4
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_GLOBAL_STORE_B32  5, 13, 12, 0               ; k_idx_scale[pos]
    R4_S_MOV_B32         S_EXEC_LO, 50
    R4_S_BRANCH          .done

; ============================================================================
; WG 1: LayerNorm(q_in[3072], q_ln_w, q_ln_b, eps=1e-6) -> q_ln_out[3072]
; ============================================================================
.wg1_q_ln:
    R4_S_LOAD_B64        4, 0, 0x28                 ; s[4:5] = q_in
    R4_S_LOAD_B64        6, 0, 0x30                 ; s[6:7] = q_ln_w
    R4_S_LOAD_B64        8, 0, 0x38                 ; s[8:9] = q_ln_b
    R4_S_LOAD_B64        10, 0, 0x40                ; s[10:11] = q_ln_out
    R4_S_LOAD_B32        13, 0, 0x7C                ; s13 = q_dim (0 -> 3072)
    R4_S_WAIT_KMCNT      0

    R4_S_OR_B32          12, 4, 5
    R4_S_CMP_EQ_U32      12, R_IMM(0)
    R4_S_CBRANCH_SCC1    .done

    R4_S_MOV_B32_LIT     31, 0xFFFF0000
    R4_S_CMP_EQ_U32      13, R_IMM(0)
    R4_S_CBRANCH_SCC1    .wg1_fast3072
    R4_S_MOV_B32_LIT     12, 3072
    R4_S_CMP_EQ_U32      13, 12
    R4_S_CBRANCH_SCC0    .wg1_gen

.wg1_fast3072:
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; v1 = tid * 16 (F32 B128)
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; v2 = tid * 8  (BF16 B64)

    ; Load 12 floats of q_in -> v16..v27
    R4_GLOBAL_LOAD_B128  16, 1, 4, 0
    R4_GLOBAL_LOAD_B128  20, 1, 4, 4096
    R4_GLOBAL_LOAD_B128  24, 1, 4, 8192
    R4_S_WAIT_LOADCNT    0

    ; Local sum -> v28
    R4_V_ADD_F32_E32     28, R_VSRC(16), 17
    R4_V_ADD_F32_E32     29, R_VSRC(18), 19
    R4_V_ADD_F32_E32     28, R_VSRC(28), 29
    R4_V_ADD_F32_E32     29, R_VSRC(20), 21
    R4_V_ADD_F32_E32     28, R_VSRC(28), 29
    R4_V_ADD_F32_E32     29, R_VSRC(22), 23
    R4_V_ADD_F32_E32     28, R_VSRC(28), 29
    R4_V_ADD_F32_E32     29, R_VSRC(24), 25
    R4_V_ADD_F32_E32     28, R_VSRC(28), 29
    R4_V_ADD_F32_E32     29, R_VSRC(26), 27
    R4_V_ADD_F32_E32     28, R_VSRC(28), 29

    SUM_256_F32          28, 30, 31, 32             ; v30 = total sum
    R4_V_MUL_F32_LIT     30, 0x39AAAAAB, 30         ; mean = sum / 3072.0f

    ; d[i] = x[i] - mean, accumulate sum(d^2) -> v28
    R4_V_MOV_B32_E32     28, R_IMM(0)
%assign _i 0
%rep 12
    R4_V_SUB_F32_E32     (16 + _i), R_VSRC(16 + _i), 30
    R4_V_FMAC_F32_E32    28, R_VSRC(16 + _i), (16 + _i)
%assign _i (_i + 1)
%endrep

    SUM_256_F32          28, 30, 31, 32             ; v30 = total sum(d^2)
    R4_V_MUL_F32_LIT     30, 0x39AAAAAB, 30         ; var = sum_sq / 3072.0f
    R4_V_ADD_F32_LIT     30, 0x358637BD, 30         ; + 1e-6f
    R4_V_RSQ_F32_E32     30, R_VSRC(30)             ; v30 = inv_std

    ; Scale all 12 d[i] *= inv_std
%assign _i 0
%rep 12
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), 30
%assign _i (_i + 1)
%endrep

    ; Load q_ln_w (BF16, 3 x B64) -> v6..v11, q_ln_b (BF16, 3 x B64) -> v32..v37
    R4_GLOBAL_LOAD_B64   6, 2, 6, 0
    R4_GLOBAL_LOAD_B64   8, 2, 6, 2048
    R4_GLOBAL_LOAD_B64   10, 2, 6, 4096
    R4_GLOBAL_LOAD_B64   32, 2, 8, 0
    R4_GLOBAL_LOAD_B64   34, 2, 8, 2048
    R4_GLOBAL_LOAD_B64   36, 2, 8, 4096
    R4_S_WAIT_LOADCNT    0

    ; Apply * w + b for all 3 chunks (4 elems each)
    ; Chunk 0: w in v6:7, b in v32:33 -> d in v16..v19
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 6
    R4_V_AND_B32_E32     13, 31, 6
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 7
    R4_V_AND_B32_E32     15, 31, 7
    R4_V_MUL_F32_E32     16, R_VSRC(16), 12
    R4_V_MUL_F32_E32     17, R_VSRC(17), 13
    R4_V_MUL_F32_E32     18, R_VSRC(18), 14
    R4_V_MUL_F32_E32     19, R_VSRC(19), 15
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 32
    R4_V_AND_B32_E32     13, 31, 32
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 33
    R4_V_AND_B32_E32     15, 31, 33
    R4_V_ADD_F32_E32     16, R_VSRC(16), 12
    R4_V_ADD_F32_E32     17, R_VSRC(17), 13
    R4_V_ADD_F32_E32     18, R_VSRC(18), 14
    R4_V_ADD_F32_E32     19, R_VSRC(19), 15

    ; Chunk 1: w in v8:9, b in v34:35 -> d in v20..v23
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 8
    R4_V_AND_B32_E32     13, 31, 8
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 9
    R4_V_AND_B32_E32     15, 31, 9
    R4_V_MUL_F32_E32     20, R_VSRC(20), 12
    R4_V_MUL_F32_E32     21, R_VSRC(21), 13
    R4_V_MUL_F32_E32     22, R_VSRC(22), 14
    R4_V_MUL_F32_E32     23, R_VSRC(23), 15
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 34
    R4_V_AND_B32_E32     13, 31, 34
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 35
    R4_V_AND_B32_E32     15, 31, 35
    R4_V_ADD_F32_E32     20, R_VSRC(20), 12
    R4_V_ADD_F32_E32     21, R_VSRC(21), 13
    R4_V_ADD_F32_E32     22, R_VSRC(22), 14
    R4_V_ADD_F32_E32     23, R_VSRC(23), 15

    ; Chunk 2: w in v10:11, b in v36:37 -> d in v24..v27
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 10
    R4_V_AND_B32_E32     13, 31, 10
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 11
    R4_V_AND_B32_E32     15, 31, 11
    R4_V_MUL_F32_E32     24, R_VSRC(24), 12
    R4_V_MUL_F32_E32     25, R_VSRC(25), 13
    R4_V_MUL_F32_E32     26, R_VSRC(26), 14
    R4_V_MUL_F32_E32     27, R_VSRC(27), 15
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 36
    R4_V_AND_B32_E32     13, 31, 36
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 37
    R4_V_AND_B32_E32     15, 31, 37
    R4_V_ADD_F32_E32     24, R_VSRC(24), 12
    R4_V_ADD_F32_E32     25, R_VSRC(25), 13
    R4_V_ADD_F32_E32     26, R_VSRC(26), 14
    R4_V_ADD_F32_E32     27, R_VSRC(27), 15

    ; Store q_ln_out[3072] (3 x B128)
    R4_COLL_GLOBAL_STORE_B128 1, 16, 10, 0
    R4_COLL_GLOBAL_STORE_B128 1, 20, 10, 4096
    R4_COLL_GLOBAL_STORE_B128 1, 24, 10, 8192

.done:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM

; --- WG 1 General q_dim LayerNorm (any multiple of 4, e.g. 5632 for Flash) ---
.wg1_gen:
    R4_S_LSHL_B32        14, 13, R_IMM(2)           ; s14 = q_dim * 4
    R4_S_MOV_B32_LIT     15, 4096
    R4_V_CVT_F32_U32_E32 27, 13
    R4_V_RCP_F32_E32     27, R_VSRC(27)             ; v27 = 1.0f / float(q_dim)

    ; Pass 1: mean
    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_S_MOV_B32         16, R_IMM(0)
.wg1g_p1:
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  1, 16, 1
    R4_V_CMP_GT_U32_E32  14, 1
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .wg1g_p1_nx
    R4_GLOBAL_LOAD_B128  16, 1, 4, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     16, R_VSRC(16), 17
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19
    R4_V_ADD_F32_E32     16, R_VSRC(16), 18
    R4_V_ADD_F32_E32     28, R_VSRC(28), 16
.wg1g_p1_nx:
    R4_S_MOV_B32         S_EXEC_LO, 50
    R4_S_ADD_CO_U32      16, 16, 15
    R4_S_CMP_LT_U32      16, 14
    R4_S_CBRANCH_SCC1    .wg1g_p1
    SUM_256_F32          28, 26, 31, 32
    R4_V_MUL_F32_E32     26, R_VSRC(26), 27         ; v26 = mean

    ; Pass 2: variance
    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_S_MOV_B32         16, R_IMM(0)
.wg1g_p2:
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  1, 16, 1
    R4_V_CMP_GT_U32_E32  14, 1
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .wg1g_p2_nx
    R4_GLOBAL_LOAD_B128  16, 1, 4, 0
    R4_S_WAIT_LOADCNT    0
%assign _i 0
%rep 4
    R4_V_SUB_F32_E32     (16 + _i), R_VSRC(16 + _i), 26
    R4_V_FMAC_F32_E32    28, R_VSRC(16 + _i), (16 + _i)
%assign _i (_i + 1)
%endrep
.wg1g_p2_nx:
    R4_S_MOV_B32         S_EXEC_LO, 50
    R4_S_ADD_CO_U32      16, 16, 15
    R4_S_CMP_LT_U32      16, 14
    R4_S_CBRANCH_SCC1    .wg1g_p2
    SUM_256_F32          28, 30, 31, 32
    R4_V_MUL_F32_E32     30, R_VSRC(30), 27
    R4_V_ADD_F32_LIT     30, 0x358637BD, 30
    R4_V_RSQ_F32_E32     30, R_VSRC(30)             ; v30 = inv_std

    ; Pass 3: normalize * w + b -> q_ln_out
    R4_S_MOV_B32         16, R_IMM(0)
.wg1g_p3:
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  1, 16, 1
    R4_V_CMP_GT_U32_E32  14, 1
    R4_S_AND_SAVEEXEC_B32 50, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .wg1g_p3_nx
    R4_V_LSHRREV_B32_E32 2, R_IMM(1), 1
    R4_GLOBAL_LOAD_B128  16, 1, 4, 0
    R4_GLOBAL_LOAD_B64   6,  2, 6, 0
    R4_GLOBAL_LOAD_B64   8,  2, 8, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 12, R_IMM(16), 6
    R4_V_AND_B32_E32     13, 31, 6
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), 7
    R4_V_AND_B32_E32     15, 31, 7
    R4_V_LSHLREV_B32_E32 20, R_IMM(16), 8
    R4_V_AND_B32_E32     21, 31, 8
    R4_V_LSHLREV_B32_E32 22, R_IMM(16), 9
    R4_V_AND_B32_E32     23, 31, 9
%assign _i 0
%rep 4
    R4_V_SUB_F32_E32     (16 + _i), R_VSRC(16 + _i), 26
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), 30
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), (12 + _i)
    R4_V_ADD_F32_E32     (16 + _i), R_VSRC(16 + _i), (20 + _i)
%assign _i (_i + 1)
%endrep
    R4_COLL_GLOBAL_STORE_B128 1, 16, 10, 0
.wg1g_p3_nx:
    R4_S_MOV_B32         S_EXEC_LO, 50
    R4_S_ADD_CO_U32      16, 16, 15
    R4_S_CMP_LT_U32      16, 14
    R4_S_CBRANCH_SCC1    .wg1g_p3
    R4_S_BRANCH          .done
