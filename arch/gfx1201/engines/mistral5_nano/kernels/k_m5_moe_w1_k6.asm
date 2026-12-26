; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_moe_w1_k6.asm - RDNA4 (gfx1201) Single-Read
; Deduplicated MoE w1 (K=768 -> N=4096) + Fused clamped_relu2 Epilogue
; EXL3-INT8 K2=6 (3.0 bpw, 24 u32/tile, 96 B/tile, uniform 3 bits/elem,
; s(t) = ((t+1)*3 - 16) mod 768, mul24 = 0x00DCD12D, INT8 WMMA)
;
; Supports:
;   - B = 1..8 tokens, up to 256 local experts (EP2) or 512 (TP1), top-10
;   - Fused on-the-fly H_128(z_in * suh) -> INT8 LDS (double-buffered)
;   - Single coalesced 96B global_load_b32 per tile + 2 ds_bpermute_b32 (double-buffered)
;   - Fused FWHT128 + kOutScale * svh + exact clamped_relu2 in Epilogue 2
;     (Define -DNO_CRELU2 to omit clamped_relu2 for linear-only debugging)
;
; Kernarg (80B):
;   +0x00: u64 out_f32           (f32[B, 10, 4096], slot stride 16384B, tok stride out_tok_stride)
;   +0x08: u64 w1_trellis_base   (expert e at + e * stride_trellis; 1,179,648B for K=768,N=4096)
;   +0x10: u64 w1_suh_base       (fp16[n_experts, K], expert e at + e * K * 2)
;   +0x18: u64 w1_svh_base       (fp16[n_experts, 4096], expert e at + e * 8192)
;   +0x20: u64 x_f32_base        (f32[B, K], unrotated z_in, stride K * 4)
;   +0x28: u64 uniq_ids          (u32[U_max], 0xFFFFFFFF unused)
;   +0x30: u64 uniq_mask         (u32[U_max], 8-bit active token mask)
;   +0x38: u64 uniq_slots        (u32[U_max], 8x 4-bit nibbles, slot in 0..9)
;   +0x40: u32 stride_trellis    (bytes per expert trellis, e.g. 1179648)
;   +0x44: u32 K                 (768, multiple of 128)
;   +0x48: u32 out_tok_stride    (e.g. 10 * 4096 * 4 = 163840)
;   +0x4C: u32 reserved
;
; Launch: block_x = 256, grid_x = (U_max * 32) * 256, lds_bytes = 4096
; VGPRs: 48 (v0..v47), max Wave32 occupancy on gfx1201
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 4096, 48, 0, 0x80
times (256 - 64) db 0

; K2=6 (3.0 bpw) quad0->v24, quad1->(v29,v28,v30,v31); w0=v32, w1=v33, s_hi=v36, s_lo=v37
%macro DECODE_K6_HEAD 0
    R4_V_ALIGNBIT_B32    34, R_VSRC(32), R_VSRC(33), R_VSRC(36) ; v34 = u_hi (bits 0..31 from p0)
    R4_V_ALIGNBIT_B32    35, R_VSRC(32), R_VSRC(33), R_VSRC(37) ; v35 = u_lo (bits 5..36 from p0)
    ; Quad 0 (j=0..3)
    R4_V_LSHRREV_B32_E32 29, R_IMM(16), 34
    R4_V_BFE_U32         28, R_VSRC(34), R_IMM(13), R_IMM(16)
    R4_V_BFE_U32         30, R_VSRC(34), R_IMM(10), R_IMM(16)
    R4_V_BFE_U32         31, R_VSRC(34), R_IMM(7),  R_IMM(16)
    R4_V_MUL_U32_U24_E32 29, 24, 29
    R4_V_MUL_U32_U24_E32 28, 24, 28
    R4_V_MUL_U32_U24_E32 30, 24, 30
    R4_V_MUL_U32_U24_E32 31, 24, 31
    R4_V_SAD_U8          29, R_VSRC(29), R_IMM(0), 40
    R4_V_SAD_U8          28, R_VSRC(28), R_IMM(0), 40
    R4_V_SAD_U8          30, R_VSRC(30), R_IMM(0), 40
    R4_V_SAD_U8          31, R_VSRC(31), R_IMM(0), 40
    R4_V_LSHRREV_B32_E32 29, R_IMM(2), 29
    R4_V_LSHRREV_B32_E32 28, R_IMM(2), 28
    R4_V_LSHRREV_B32_E32 30, R_IMM(2), 30
    R4_V_LSHRREV_B32_E32 31, R_IMM(2), 31
    R4_V_PERM_B32        28, R_VSRC(28), R_VSRC(29), 44
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 44
    R4_V_PERM_B32        24, R_VSRC(30), R_VSRC(28), 45
    ; Extract Quad 1 states (j=4..7)
    R4_V_BFE_U32         29, R_VSRC(34), R_IMM(4), R_IMM(16)
    R4_V_BFE_U32         28, R_VSRC(34), R_IMM(1), R_IMM(16)
    R4_V_BFE_U32         30, R_VSRC(35), R_IMM(3), R_IMM(16)
    R4_V_AND_B32_E32     31, 49, 35
%endmacro

%macro DECODE_K6_TAIL 0
    R4_V_MUL_U32_U24_E32 29, 24, 29
    R4_V_MUL_U32_U24_E32 28, 24, 28
    R4_V_MUL_U32_U24_E32 30, 24, 30
    R4_V_MUL_U32_U24_E32 31, 24, 31
    R4_V_SAD_U8          29, R_VSRC(29), R_IMM(0), 40
    R4_V_SAD_U8          28, R_VSRC(28), R_IMM(0), 40
    R4_V_SAD_U8          30, R_VSRC(30), R_IMM(0), 40
    R4_V_SAD_U8          31, R_VSRC(31), R_IMM(0), 40
    R4_V_LSHRREV_B32_E32 29, R_IMM(2), 29
    R4_V_LSHRREV_B32_E32 28, R_IMM(2), 28
    R4_V_LSHRREV_B32_E32 30, R_IMM(2), 30
    R4_V_LSHRREV_B32_E32 31, R_IMM(2), 31
    R4_V_PERM_B32        28, R_VSRC(28), R_VSRC(29), 44
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 44
    R4_V_PERM_B32        25, R_VSRC(30), R_VSRC(28), 45
%endmacro

%macro FWHT_DPP_SCRATCH 2
    R4_V_LSHLREV_B32_E32 34, R_IMM(%2), 1
%if %2 != 31
    R4_V_AND_B32_E32     34, 47, 34
%endif
    R4_V_XOR_B32_E32     28, R_VSRC(34), 24
    R4_V_XOR_B32_E32     29, R_VSRC(34), 25
    R4_V_XOR_B32_E32     30, R_VSRC(34), 26
    R4_V_XOR_B32_E32     31, R_VSRC(34), 27
    R4_V_ADD_F32_DPP     24, 24, 28, %1
    R4_V_ADD_F32_DPP     25, 25, 29, %1
    R4_V_ADD_F32_DPP     26, 26, 30, %1
    R4_V_ADD_F32_DPP     27, 27, 31, %1
%endmacro

%macro FWHT128_V24_27 0
    R4_V_ADD_F32_E32     28, R_VSRC(24), 25
    R4_V_SUB_F32_E32     29, R_VSRC(24), 25
    R4_V_ADD_F32_E32     30, R_VSRC(26), 27
    R4_V_SUB_F32_E32     31, R_VSRC(26), 27
    R4_V_ADD_F32_E32     24, R_VSRC(28), 30
    R4_V_ADD_F32_E32     25, R_VSRC(29), 31
    R4_V_SUB_F32_E32     26, R_VSRC(28), 30
    R4_V_SUB_F32_E32     27, R_VSRC(29), 31
    FWHT_DPP_SCRATCH     0x00B1, 31
    FWHT_DPP_SCRATCH     0x004E, 30
    FWHT_DPP_SCRATCH     0x0164, 29
    FWHT_DPP_SCRATCH     0x0168, 28
    R4_DS_BPERMUTE_B32   28, 42, 24
    R4_DS_BPERMUTE_B32   29, 42, 25
    R4_DS_BPERMUTE_B32   30, 42, 26
    R4_DS_BPERMUTE_B32   31, 42, 27
    R4_V_LSHLREV_B32_E32 34, R_IMM(27), 1
    R4_V_AND_B32_E32     34, 47, 34
    R4_V_XOR_B32_E32     24, R_VSRC(34), 24
    R4_V_XOR_B32_E32     25, R_VSRC(34), 25
    R4_V_XOR_B32_E32     26, R_VSRC(34), 26
    R4_V_XOR_B32_E32     27, R_VSRC(34), 27
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     24, R_VSRC(28), 24
    R4_V_ADD_F32_E32     25, R_VSRC(29), 25
    R4_V_ADD_F32_E32     26, R_VSRC(30), 26
    R4_V_ADD_F32_E32     27, R_VSRC(31), 27
%endmacro

    ; --- Decode workgroup ID: u = tgid >> 5, nb = tgid & 31 (N=4096 -> 32 chunks) ---
    R4_S_MOV_B32         2,  S_TTMP9
    R4_S_LSHR_B32        3,  2, R_IMM(5)            ; s3  = u
    R4_S_AND_B32         15, 2, R_IMM(31)           ; s15 = nb (0..31)

    ; Load uniq_ids (+0x28), uniq_mask (+0x30), uniq_slots (+0x38), stride (+0x40), K (+0x44), out_tok_stride (+0x48)
    R4_S_LOAD_B64        32, 0, 40                  ; s[32:33] = uniq_ids
    R4_S_LOAD_B64        34, 0, 48                  ; s[34:35] = uniq_mask
    R4_S_LOAD_B64        36, 0, 56                  ; s[36:37] = uniq_slots
    R4_S_LOAD_B128       40, 0, 64                  ; s40=stride_trellis, s41=K, s42=out_tok_stride, s43=res
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        21, 3, R_IMM(2)            ; u * 4
    R4_S_ADD_CO_U32      32, 32, 21
    R4_S_ADD_CO_CI_U32   33, 33, R_IMM(0)
    R4_S_ADD_CO_U32      34, 34, 21
    R4_S_ADD_CO_CI_U32   35, 35, R_IMM(0)
    R4_S_ADD_CO_U32      36, 36, 21
    R4_S_ADD_CO_CI_U32   37, 37, R_IMM(0)
    R4_S_LOAD_B32        12, 32, 0                  ; s12 = e
    R4_S_LOAD_B32        13, 34, 0                  ; s13 = mask
    R4_S_LOAD_B32        14, 36, 0                  ; s14 = slots
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     21, 0xFFFFFFFF
    R4_S_CMP_EQ_U32      12, 21
    R4_S_CBRANCH_SCC1    .exit
    R4_S_CMP_EQ_U32      13, R_IMM(0)
    R4_S_CBRANCH_SCC1    .exit

    ; Save scalar metadata
    R4_S_LSHR_B32        17, 41, R_IMM(7)           ; s17 = K / 128 (= 6)
    R4_S_MOV_B32         18, 40                     ; s18 = stride_trellis
    R4_S_MOV_B32         19, 41                     ; s19 = K
    R4_S_MOV_B32         20, 42                     ; s20 = out_tok_stride

    ; --- Lane & wave geometry ---
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0            ; v2 = wave (0..7)
    R4_V_READFIRSTLANE_B32 16, 2                    ; s16 = wave (0..7)

    ; Precompute K2=6 per-lane addresses:
    ;   v3 = min(lane, 23) * 4 (global_load_b32, 96B tile, zero OOB)
    ;   p0 = (lane == 0) ? 755 : (24 * lane - 13)
    ;   i0 = p0 >> 5, i1 = (i0 == 23) ? 0 : (i0 + 1)
    ;   v4 = i0 * 4 (bp0), v2 = i1 * 4 (bp1)
    ;   v36 = s_hi = (13 + 8 * (lane & 3)) & 31, v37 = s_lo = s_hi - 5
    R4_V_MIN_U32_E32     3, R_IMM(23), 1
    R4_V_LSHLREV_B32_E32 3, R_IMM(2),  3            ; v3 = min(lane, 23) * 4

    R4_V_MUL_LO_U32      28, R_VSRC(1), R_IMM(24)   ; 24 * lane
    R4_V_MOV_B32_E32     29, R_IMM(13)
    R4_V_SUB_NC_U32_E32  28, R_VSRC(28), 29         ; 24 * lane - 13
    R4_V_MOV_B32_LIT     29, 755
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1                ; lane == 0?
    R4_V_CNDMASK_B32_E32 28, R_VSRC(28), 29         ; v28 = p0
    R4_V_LSHRREV_B32_E32 4, R_IMM(5), 28            ; v4 = i0 (0..23)

    R4_V_ADD_NC_U32_E32  2, R_IMM(1), 4             ; i0 + 1
    R4_V_MOV_B32_E32     29, R_IMM(0)
    R4_V_CMP_EQ_U32_E32  R_IMM(23), 4               ; i0 == 23?
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), 29           ; v2 = i1 (0..23)

    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 4             ; v4 = i0 * 4
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 2             ; v2 = i1 * 4

    R4_V_AND_B32_E32     36, R_IMM(3), 1            ; lane & 3
    R4_V_LSHLREV_B32_E32 36, R_IMM(3), 36           ; 8 * (lane & 3)
    R4_V_ADD_NC_U32_E32  36, R_IMM(13), 36
    R4_V_AND_B32_E32     36, R_IMM(31), 36          ; v36 = s_hi in {5, 13, 21, 29}
    R4_V_MOV_B32_E32     29, R_IMM(5)
    R4_V_SUB_NC_U32_E32  37, R_VSRC(36), 29         ; v37 = s_lo in {0, 8, 16, 24}

    ; v5 = WMMA A LDS load base: (lane & 7) * 16 + (lane >> 4) * 8
    R4_V_AND_B32_E32     5,  R_IMM(7), 1
    R4_V_LSHLREV_B32_E32 5,  R_IMM(4), 5
    R4_V_LSHRREV_B32_E32 28, R_IMM(4), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(3), 28
    R4_V_ADD_NC_U32_E32  5,  R_VSRC(5), 28

    R4_V_LSHLREV_B32_E32 6,  R_IMM(3), 1            ; v6 = lane * 8 (suh/svh b64 off)

    ; v7 = LDS qx store addr: (lane >> 2) * 128 + wave * 16 + (lane & 3) * 4
    R4_V_LSHRREV_B32_E32 7,  R_IMM(2), 1
    R4_V_LSHLREV_B32_E32 7,  R_IMM(7), 7
    R4_S_LSHL_B32        21, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  7,  21, 7
    R4_V_AND_B32_E32     28, R_IMM(3), 1
    R4_V_LSHLREV_B32_E32 28, R_IMM(2), 28
    R4_V_ADD_NC_U32_E32  7,  R_VSRC(7), 28

    ; v44 = LDS scale store addr: 1024 + wave * 4
    R4_S_LSHL_B32        21, 16, R_IMM(2)
    R4_V_MOV_B32_LIT     28, 1024
    R4_V_ADD_NC_U32_E32  44, 21, 28

    R4_V_LSHLREV_B32_E32 40, R_IMM(4), 1            ; v40 = lane * 16
    R4_V_XOR_B32_E32     42, R_IMM(16), 1
    R4_V_LSHLREV_B32_E32 42, R_IMM(2),  42          ; v42 = (lane ^ 16) * 4
    R4_V_MOV_B32_E32     45, R_IMM(0)               ; v45 = LDS double-buffer base (0 or 2048)

    ; Load weight & activation base pointers: trellis (+0x08), suh (+0x10), x (+0x20)
    R4_S_LOAD_B64        6,  0, 8                   ; s[6:7] = w1_trellis_base
    R4_S_LOAD_B64        8,  0, 16                  ; s[8:9] = w1_suh_base
    R4_S_LOAD_B64        10, 0, 32                  ; s[10:11] = x_f32_base
    R4_S_WAIT_KMCNT      0

    ; Advance trellis ptr: indirect u64[512] table if stride_trellis == 1, else contiguous + e * stride
    R4_S_CMP_EQ_U32      18, R_IMM(1)
    R4_S_CBRANCH_SCC0    .w1_tr_contig
    R4_S_LSHL_B32        21, 12, R_IMM(3)
    R4_S_ADD_CO_U32      6,  6,  21
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_LOAD_B64        6,  6,  0
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         21, R_IMM(0)
    R4_S_BRANCH          .w1_tr_intra
.w1_tr_contig:
    R4_S_MUL_I32         21, 12, 18                 ; e * stride_trellis
.w1_tr_intra:
    R4_S_MOV_B32_LIT     25, 768
    R4_S_MUL_I32         25, 15, 25                 ; nb * 768 (8 tiles * 96B)
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_MOV_B32_LIT     25, 96
    R4_S_MUL_I32         25, 16, 25                 ; wave * 96
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_ADD_CO_U32      6,  6,  21
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)

    ; Advance suh ptr: + e * K * 2
    R4_S_LSHL_B32        21, 19, R_IMM(1)
    R4_S_MUL_I32         21, 12, 21
    R4_S_ADD_CO_U32      8,  8,  21
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)

    ; Advance x ptr: + wave * K * 4
    R4_S_LSHL_B32        21, 19, R_IMM(2)
    R4_S_MUL_I32         21, 16, 21
    R4_S_ADD_CO_U32      10, 10, 21
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    ; Constants (SGPRs)
    R4_S_MOV_B32_LIT     24, 0x00DCD12D             ; EXL3-INT8 mul24
    R4_S_MOV_B32_LIT     22, 24576                  ; k_stride_bytes = (4096/16) * 96 = 256 * 96
    R4_S_MOV_B32_LIT     28, 256                    ; suh kb step
    R4_S_MOV_B32_LIT     29, 512                    ; x_f32 kb step
    R4_S_MOV_B32_LIT     40, 515                    ; 3 + (128 << 2) -> direct i8 in low byte
    R4_S_MOV_B32_LIT     41, 0x7FFFFFFF             ; abs mask
    R4_S_MOV_B32_LIT     42, 0x42FDFF7D             ; 126.999f
    R4_S_MOV_B32_LIT     43, 0x2B8CBCCC             ; 1e-12f
    R4_S_MOV_B32_LIT     44, 0x00000400             ; perm0
    R4_S_MOV_B32_LIT     45, 0x05040100             ; perm1
    R4_S_MOV_B32_LIT     46, 128                    ; LDS kt_sub stride
    R4_S_MOV_B32_LIT     47, 0x80000000             ; FP32 sign bit mask
    R4_S_MOV_B32_LIT     48, 2048                   ; LDS double-buffer flip mask
    R4_S_MOV_B32_LIT     49, 0xFFFF                 ; 16-bit mask for st7

    ; Zero 8 outer FP32 accumulators: v8..v15
%assign _r 8
%rep 8
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_MOV_B32         26, R_IMM(0)

.kb_loop:
    R4_S_BITCMP1_B32     13, 16
    R4_S_CBRANCH_SCC0    .skip_rot

    R4_GLOBAL_LOAD_B128  24, 40, 10, 0
    R4_GLOBAL_LOAD_B64   28, 6,  8,  0
    R4_GLOBAL_LOAD_B32   47, 3,  6,  0
    R4_S_ADD_CO_U32      6,  6,  22
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_GLOBAL_LOAD_B32   43, 3,  6,  0
    R4_S_ADD_CO_U32      6,  6,  22
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)
    R4_S_WAIT_LOADCNT    2

    R4_V_LSHRREV_B32_E32 30, R_IMM(16), 28
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 29
    R4_V_CVT_F32_F16_E32 28, R_VSRC(28)
    R4_V_CVT_F32_F16_E32 30, R_VSRC(30)
    R4_V_CVT_F32_F16_E32 29, R_VSRC(29)
    R4_V_CVT_F32_F16_E32 31, R_VSRC(31)

    R4_V_MUL_F32_E32     24, R_VSRC(28), 24
    R4_V_MUL_F32_E32     25, R_VSRC(30), 25
    R4_V_MUL_F32_E32     26, R_VSRC(29), 26
    R4_V_MUL_F32_E32     27, R_VSRC(31), 27

    FWHT128_V24_27

    ; Wave-wide amax
    R4_V_AND_B32_E32     28, 41, 24
    R4_V_AND_B32_E32     29, 41, 25
    R4_V_AND_B32_E32     30, 41, 26
    R4_V_AND_B32_E32     31, 41, 27
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 30, R_VSRC(30), 31
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 30
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x00B1
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x004E
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0164
    R4_V_MAX_NUM_F32_DPP 28, 28, 28, 0x0168
    R4_DS_BPERMUTE_B32   29, 42, 28
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 28, R_VSRC(28), 29
    R4_V_MAX_NUM_F32_E32 28, 43, 28

    ; Store amax (lane 0 only)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 23, S_VCC_LO
    R4_DS_STORE_B32      44, 28, 0
    R4_S_MOV_B32         S_EXEC_LO, 23

    ; Quantize -> packed i8x4
    R4_V_RCP_F32_E32     29, R_VSRC(28)
    R4_V_MUL_F32_E32     29, 42, 29
    R4_V_MUL_F32_E32     24, R_VSRC(29), 24
    R4_V_MUL_F32_E32     25, R_VSRC(29), 25
    R4_V_MUL_F32_E32     26, R_VSRC(29), 26
    R4_V_MUL_F32_E32     27, R_VSRC(29), 27
    R4_V_RNDNE_F32_E32   24, R_VSRC(24)
    R4_V_RNDNE_F32_E32   25, R_VSRC(25)
    R4_V_RNDNE_F32_E32   26, R_VSRC(26)
    R4_V_RNDNE_F32_E32   27, R_VSRC(27)
    R4_V_CVT_I32_F32_E32 24, R_VSRC(24)
    R4_V_CVT_I32_F32_E32 25, R_VSRC(25)
    R4_V_CVT_I32_F32_E32 26, R_VSRC(26)
    R4_V_CVT_I32_F32_E32 27, R_VSRC(27)
    R4_V_PERM_B32        30, R_VSRC(25), R_VSRC(24), 44
    R4_V_PERM_B32        31, R_VSRC(27), R_VSRC(26), 44
    R4_V_PERM_B32        30, R_VSRC(31), R_VSRC(30), 45
    R4_DS_STORE_B32      7,  30, 0
    R4_S_BRANCH          .after_rot

.skip_rot:
    R4_GLOBAL_LOAD_B32   47, 3, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
    R4_GLOBAL_LOAD_B32   43, 3, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
.after_rot:
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_ADD_CO_U32      8,  8,  28
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 29
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    ; Zero inner INT32 WMMA accumulators v16..v23
%assign _r 16
%rep 8
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    R4_S_MOV_B32         27, R_IMM(0)               ; kt_pair = 0..3 (8 tiles = 128 K)
    R4_V_MOV_B32_E32     41, R_VSRC(5)

.kt_loop:
    ; --- Tile A (v47) ---
    R4_S_WAIT_LOADCNT    1
    R4_DS_BPERMUTE_B32   32, 4, 47                  ; w0 = tw[i0]
    R4_DS_BPERMUTE_B32   33, 2, 47                  ; w1 = tw[i1]
    R4_DS_LOAD_B64       26, 41, 0                  ; load WMMA A fragment in parallel
    R4_S_WAIT_DSCNT      1                          ; wait for bpermutes, A overlaps decode

    DECODE_K6_HEAD

    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .no_tpf_a
    R4_GLOBAL_LOAD_B32   47, 3, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
.no_tpf_a:

    DECODE_K6_TAIL
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8 16, R_VSRC(26), R_VSRC(24), R_VSRC(16)
    R4_V_ADD_NC_U32_E32  41, 46, 41

    ; --- Tile B (v43) ---
    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .wait_b0
    R4_S_WAIT_LOADCNT    1
    R4_S_BRANCH          .wait_b_ok
.wait_b0:
    R4_S_WAIT_LOADCNT    0
.wait_b_ok:
    R4_DS_BPERMUTE_B32   32, 4, 43                  ; w0 = tw[i0]
    R4_DS_BPERMUTE_B32   33, 2, 43                  ; w1 = tw[i1]
    R4_DS_LOAD_B64       26, 41, 0
    R4_S_WAIT_DSCNT      1

    DECODE_K6_HEAD

    R4_S_CMP_LT_U32      27, R_IMM(3)
    R4_S_CBRANCH_SCC0    .no_tpf_b
    R4_GLOBAL_LOAD_B32   43, 3, 6, 0
    R4_S_ADD_CO_U32      6,  6, 22
    R4_S_ADD_CO_CI_U32   7,  7, R_IMM(0)
.no_tpf_b:

    DECODE_K6_TAIL
    R4_S_WAIT_DSCNT      0
    R4_V_WMMA_I32_16X16X16_I8 16, R_VSRC(26), R_VSRC(24), R_VSRC(16)
    R4_V_ADD_NC_U32_E32  41, 46, 41

    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, R_IMM(4)
    R4_S_CBRANCH_SCC1    .kt_loop

    ; Fold 128-K int32 WMMA sums into FP32 v8..v15 (see k_m5_exl3_k12.asm)
    R4_DS_LOAD_B128      24, 45, 1024
    R4_DS_LOAD_B128      28, 45, 1040
    R4_S_WAIT_DSCNT      0
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (16 + _t), R_VSRC(16 + _t)
    R4_V_FMAC_F32_E32    (8 + _t),  R_VSRC(24 + _t), (16 + _t)
%assign _t (_t + 1)
%endrep
%assign _t 0
%rep 4
    R4_V_CVT_F32_I32_E32 (20 + _t), R_VSRC(20 + _t)
    R4_V_FMAC_F32_E32    (12 + _t), R_VSRC(28 + _t), (20 + _t)
%assign _t (_t + 1)
%endrep

    R4_V_XOR_B32_E32     5,  48, 5
    R4_V_XOR_B32_E32     7,  48, 7
    R4_V_XOR_B32_E32     44, 48, 44
    R4_V_XOR_B32_E32     45, 48, 45
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_LT_U32      26, 17
    R4_S_CBRANCH_SCC1    .kb_loop

    R4_S_BARRIER

    ; ========================================================================
    ; Epilogue 1: Lanes 0..15 hold full K-reduced tok 0..7 -> 4 KiB LDS
    ; ========================================================================
    R4_V_CMP_GT_U32_E32  R_IMM(16), 1
    R4_S_AND_SAVEEXEC_B32 25, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .lds_skip

    R4_S_LSHL_B32        21, 16, R_IMM(4)
    R4_V_ADD_NC_U32_E32  29, 21, 1
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 29

%assign _t 0
%rep 8
    R4_S_BITCMP1_B32     13, R_IMM(_t)
    R4_S_CBRANCH_SCC0    .skip_st_%[_t]
    R4_DS_STORE_B32      29, (8 + _t), (_t * 512)
.skip_st_%[_t]:
%assign _t (_t + 1)
%endrep

.lds_skip:
    R4_S_MOV_B32         S_EXEC_LO, 25
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; ========================================================================
    ; Epilogue 2: active wave t -> FWHT128 + kOutScale * svh + clamped_relu2 -> out[t, slot, nb]
    ; ========================================================================
    R4_S_BITCMP1_B32     13, 16
    R4_S_CBRANCH_SCC0    .exit

    R4_S_LSHL_B32        21, 16, R_IMM(9)
    R4_V_ADD_NC_U32_E32  29, 21, 40
    R4_DS_LOAD_B128      24, 29, 0

    ; Prefetch w1_svh_base + e * 8192 + nb * 256 BEFORE FWHT128
    R4_S_LOAD_B64        4, 0, 24                   ; s[4:5] = w1_svh_base
    R4_S_WAIT_KMCNT      0
    R4_S_LSHL_B32        21, 12, R_IMM(13)          ; e * 8192
    R4_S_LSHL_B32        25, 15, R_IMM(8)           ; nb * 256
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_ADD_CO_U32      4,  4,  21
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)
    R4_GLOBAL_LOAD_B64   16, 6,  4, 0

    R4_S_WAIT_DSCNT      0
    FWHT128_V24_27
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHRREV_B32_E32 30, R_IMM(16), 16
    R4_V_LSHRREV_B32_E32 31, R_IMM(16), 17
    R4_V_CVT_F32_F16_E32 28, R_VSRC(16)
    R4_V_CVT_F32_F16_E32 30, R_VSRC(30)
    R4_V_CVT_F32_F16_E32 29, R_VSRC(17)
    R4_V_CVT_F32_F16_E32 31, R_VSRC(31)

    ; kOutScale = ((1/128) * (4 * 887 / 131072)) / 126.999 = 0x35DF7F71
    R4_S_MOV_B32_LIT     21, 0x35DF7F71
    R4_V_MUL_F32_E32     24, 21, 24
    R4_V_MUL_F32_E32     25, 21, 25
    R4_V_MUL_F32_E32     26, 21, 26
    R4_V_MUL_F32_E32     27, 21, 27
    R4_V_MUL_F32_E32     24, R_VSRC(28), 24
    R4_V_MUL_F32_E32     25, R_VSRC(30), 25
    R4_V_MUL_F32_E32     26, R_VSRC(29), 26
    R4_V_MUL_F32_E32     27, R_VSRC(31), 27

%ifndef NO_CRELU2
    R4_S_MOV_B32_LIT     30, 0xBE38AA3B             ; -log2(e)/8
    R4_S_MOV_B32_LIT     31, 0x41800000             ; 16.0f
    R4_S_MOV_B32_LIT     32, 0x3D800000             ; 0.0625f
    R4_S_MOV_B32_LIT     33, 0x00007FFF             ; bf16 RNE bias
    R4_S_MOV_B32_LIT     34, 0xFFFF0000             ; bf16 mask
    M5_CLAMPED_RELU2_F32 24, 30, 31, 30, 31, 32, 33, 34
    M5_CLAMPED_RELU2_F32 25, 30, 31, 30, 31, 32, 33, 34
    M5_CLAMPED_RELU2_F32 26, 30, 31, 30, 31, 32, 33, 34
    M5_CLAMPED_RELU2_F32 27, 30, 31, 30, 31, 32, 33, 34
%endif

    ; Store to out_f32 + wave * out_tok_stride + slot * 16384 + nb * 512
    R4_S_LOAD_B64        4, 0, 0                    ; s[4:5] = out_f32
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        21, 16, R_IMM(2)           ; wave * 4
    R4_S_LSHR_B32        21, 14, 21                 ; slots >> (wave * 4)
    R4_S_AND_B32         21, 21, R_IMM(15)          ; slot in 0..9
    R4_S_LSHL_B32        21, 21, R_IMM(14)          ; slot * 16384 (4096 * 4)
    R4_S_MUL_I32         25, 16, 20                 ; wave * out_tok_stride
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_LSHL_B32        25, 15, R_IMM(9)           ; nb * 512
    R4_S_ADD_CO_U32      21, 21, 25
    R4_S_ADD_CO_U32      4,  4,  21
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)

    R4_GLOBAL_STORE_B128 40, 24, 4, 0

.exit:
    R4_S_ENDPGM
