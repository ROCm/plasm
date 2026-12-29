; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; k_hy41_indexer_pool.asm - Compressed Indexer token key norm & gated 4-token
; pooling (12 sparse DSA layers):
;   mode 0 (tok_key_norm):
;     tok_keys_cache[p0 + t, 128] = RMSNorm(raw[t, 128], tok_key_norm[128] bf16, 1e-5)
;     grid_x = B * 32, block_x = 32 (4 floats/lane = 128), lds_bytes = 0
;   mode 1 (pool_groups):
;     For group g = g0 + wg_id (wg_id = 0..ng-1), reads tok_keys[4*g .. 4*g+3, 128] f32:
;       val[s, d]  = dot(tok_keys[4*g + s], key_value[d])      (key_value F32 [128, 128])
;       gate[s, d] = dot(tok_keys[4*g + s], key_gate[d]) + ape[s, d]
;       prob[0..3, d] = softmax_s(gate[0..3, d])
;       p[d] = sum_{s=0..3} prob[s, d] * val[s, d]
;       pooled_cache[g, d] = RMSNorm(p, key_norm[128] f32, 1e-5)
;     grid_x = ng * 128, block_x = 128 (4 Wave32s, 1 thread per dim d = 0..127),
;     lds_bytes = 2048 (4 * 128 * 4 B to stage the 4 token keys + 16B wave sum)
;
; Kernarg (80 B):
;   +0x00: u64 dst_cache   (m0: tok_keys_cache, m1: pooled_cache)
;   +0x08: u64 src_in      (m0: raw_tok_key,    m1: tok_keys_cache)
;   +0x10: u64 norm_w      (m0: tok_key_norm bf16, m1: key_norm f32)
;   +0x18: u64 key_value   (m1: F32 [128, 128])
;   +0x20: u64 key_gate    (m1: F32 [128, 128])
;   +0x28: u64 ape         (m1: F32 [4, 128])
;   +0x30: u32 count       (m0: B, m1: ng)
;   +0x34: u32 start_idx   (m0: p0, m1: g0)
;   +0x38: u32 mode        (0 or 1)
;   +0x3C: u32 reserved
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "hy41_gpu_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 2080, 40, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; wg_id
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=dst, s[6:7]=src, s[8:9]=norm_w, s[10:11]=key_val
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=key_gate, s[14:15]=ape, s16=cnt, s17=start, s18=mode
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 16
    R4_S_CBRANCH_SCC0    .exit
    R4_S_CMP_EQ_U32      18, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m0_tknorm
    R4_S_CMP_EQ_U32      18, R_IMM(1)
    R4_S_CBRANCH_SCC1    .m1_pool
    R4_S_ENDPGM

; ============================================================================
; Mode 0: tok_key_norm (block_x = 32, 4 floats/lane = 128)
; ============================================================================
.m0_tknorm:
    ; src += wg_id * 512 (128 * 4); dst += (start + wg_id) * 512
    R4_S_LSHL_B32        20, 2, R_IMM(9)
    R4_S_LSHR_B32        21, 2, R_IMM(23)
    R4_S_ADD_CO_U32      6, 6, 20
    R4_S_ADD_CO_CI_U32   7, 7, 21
    R4_S_ADD_CO_U32      22, 17, 2
    R4_S_LSHL_B32        20, 22, R_IMM(9)
    R4_S_LSHR_B32        21, 22, R_IMM(23)
    R4_S_ADD_CO_U32      4, 4, 20
    R4_S_ADD_CO_CI_U32   5, 5, 21

    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0             ; lane * 16
    R4_GLOBAL_LOAD_B128  8, 3, 6, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_E32     4, R_VSRC(8),  8
    R4_V_FMAC_F32_E32    4, R_VSRC(9),  9
    R4_V_FMAC_F32_E32    4, R_VSRC(10), 10
    R4_V_FMAC_F32_E32    4, R_VSRC(11), 11
    R4_WAVE32_SUM_F32    4, 12
    ; Broadcast lane 0 sum to all 32 lanes
    R4_V_READFIRSTLANE_B32 23, 4
    R4_V_MOV_B32_E32     4, 23
    R4_V_MUL_F32_LIT     4, HY41_INV_128_EXACT, 4
    R4_V_ADD_F32_LIT     4, HY41_RMS_EPS_F32, 4
    HY41_RSQ_NR_F32      5, 4, 14, 15

    R4_V_LSHLREV_B32_E32 12, R_IMM(3), 0            ; lane * 8 (4 bf16)
    R4_GLOBAL_LOAD_B64   16, 12, 8, 0
    R4_S_WAIT_LOADCNT    0
    HY41_UNPACK_BF16X2   18, 19, 16
    HY41_UNPACK_BF16X2   20, 21, 17
    R4_V_MUL_F32_E32     8,  R_VSRC(8),  5
    R4_V_MUL_F32_E32     9,  R_VSRC(9),  5
    R4_V_MUL_F32_E32     10, R_VSRC(10), 5
    R4_V_MUL_F32_E32     11, R_VSRC(11), 5
    R4_V_MUL_F32_E32     8,  R_VSRC(8),  18
    R4_V_MUL_F32_E32     9,  R_VSRC(9),  19
    R4_V_MUL_F32_E32     10, R_VSRC(10), 20
    R4_V_MUL_F32_E32     11, R_VSRC(11), 21
    R4_GLOBAL_STORE_B128 3, 8, 4, 0
    R4_S_ENDPGM

; ============================================================================
; Mode 1: Gated 4-token key pooling (block_x = 128, thread d = 0..127)
; ============================================================================
.m1_pool:
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; lane
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0            ; wave (0..3)
    R4_V_READFIRSTLANE_B32 20, 2

    R4_S_ADD_CO_U32      21, 17, 2                  ; s21 = g = g0 + wg_id
    ; Stage tok_keys[4*g .. 4*g+3, 128] (2048 B) into LDS[0..2047]
    ; src += g * 2048 (4 * 128 * 4)
    R4_S_LSHL_B32        22, 21, R_IMM(11)
    R4_S_LSHR_B32        23, 21, R_IMM(21)
    R4_S_ADD_CO_U32      6, 6, 22
    R4_S_ADD_CO_CI_U32   7, 7, 23

    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 0             ; v3 = d * 4 (0..508)
    R4_GLOBAL_LOAD_B32   8,  3, 6, 0                ; slot 0
    R4_GLOBAL_LOAD_B32   9,  3, 6, 512              ; slot 1
    R4_GLOBAL_LOAD_B32   10, 3, 6, 1024             ; slot 2
    R4_GLOBAL_LOAD_B32   11, 3, 6, 1536             ; slot 3
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B32      3, 8,  0
    R4_DS_STORE_B32      3, 9,  512
    R4_DS_STORE_B32      3, 10, 1024
    R4_DS_STORE_B32      3, 11, 1536
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Load ape[0..3, d] into v[12:15] as initial gate[0..3]; zero val[0..3] in v[8:11]
    R4_GLOBAL_LOAD_B32   12, 3, 14, 0
    R4_GLOBAL_LOAD_B32   13, 3, 14, 512
    R4_GLOBAL_LOAD_B32   14, 3, 14, 1024
    R4_GLOBAL_LOAD_B32   15, 3, 14, 1536
    R4_V_MOV_B32_E32     8,  R_IMM(0)
    R4_V_MOV_B32_E32     9,  R_IMM(0)
    R4_V_MOV_B32_E32     10, R_IMM(0)
    R4_V_MOV_B32_E32     11, R_IMM(0)
    R4_S_WAIT_LOADCNT    0

    ; Thread d computes dot with row d of key_value[128,128] and key_gate[128,128]:
    ; byte offset of element [d, k] is d * 512 + k * 4.
    R4_V_LSHLREV_B32_E32 16, R_IMM(9), 0            ; v16 = d * 512
    R4_S_MOV_B32         24, R_IMM(0)               ; s24 = k_byte = 0..508 step 4
    R4_S_MOV_B32_LIT     25, 512
.m1_k_lp:
    R4_V_MOV_B32_E32     17, 24                     ; k * 4 (LDS offset)
    R4_DS_LOAD_B32       18, 17, 0                  ; tk[0, k]
    R4_DS_LOAD_B32       19, 17, 512                ; tk[1, k]
    R4_DS_LOAD_B32       20, 17, 1024               ; tk[2, k]
    R4_DS_LOAD_B32       21, 17, 1536               ; tk[3, k]
    R4_V_ADD_NC_U32_E32  22, 24, 16                 ; d*512 + k*4
    R4_GLOBAL_LOAD_B32   23, 22, 10, 0              ; key_value[d, k]
    R4_GLOBAL_LOAD_B32   24, 22, 12, 0              ; key_gate[d, k]
    R4_S_WAIT_LOADCNT_DSCNT 0
    R4_V_FMAC_F32_E32    8,  R_VSRC(18), 23
    R4_V_FMAC_F32_E32    9,  R_VSRC(19), 23
    R4_V_FMAC_F32_E32    10, R_VSRC(20), 23
    R4_V_FMAC_F32_E32    11, R_VSRC(21), 23
    R4_V_FMAC_F32_E32    12, R_VSRC(18), 24
    R4_V_FMAC_F32_E32    13, R_VSRC(19), 24
    R4_V_FMAC_F32_E32    14, R_VSRC(20), 24
    R4_V_FMAC_F32_E32    15, R_VSRC(21), 24
    R4_S_ADD_CO_U32      24, 24, R_IMM(4)
    R4_S_CMP_LT_U32      24, 25
    R4_S_CBRANCH_SCC1    .m1_k_lp

    ; Softmax over 4 slots (v12..v15) -> weighted sum of val (v8..v11) in v4
    R4_V_MAX_NUM_F32_E32 18, R_VSRC(12), 13
    R4_V_MAX_NUM_F32_E32 19, R_VSRC(14), 15
    R4_V_MAX_NUM_F32_E32 18, R_VSRC(18), 19         ; max_g
%assign _s 0
%rep 4
    R4_V_SUB_F32_E32     (12 + _s), R_VSRC(12 + _s), 18
    R4_V_MUL_F32_LIT     (12 + _s), HY41_LOG2_E, (12 + _s)
    R4_V_EXP_F32_E32     (12 + _s), R_VSRC(12 + _s)
%assign _s (_s + 1)
%endrep
    R4_V_ADD_F32_E32     18, R_VSRC(12), 13
    R4_V_ADD_F32_E32     19, R_VSRC(14), 15
    R4_V_ADD_F32_E32     18, R_VSRC(18), 19         ; sum_exp
    HY41_RCP_NR_F32      19, 18, 20
    R4_V_MUL_F32_E32     4,  R_VSRC(12), 8
    R4_V_FMAC_F32_E32    4,  R_VSRC(13), 9
    R4_V_FMAC_F32_E32    4,  R_VSRC(14), 10
    R4_V_FMAC_F32_E32    4,  R_VSRC(15), 11
    R4_V_MUL_F32_E32     4,  R_VSRC(4),  19         ; v4 = pooled[d]

    ; RMSNorm across 128 threads with key_norm[d] (F32), eps = 1e-5
    R4_V_MUL_F32_E32     5, R_VSRC(4), 4
    R4_WAVE32_SUM_F32    5, 18
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_LSHL_B32        22, 20, R_IMM(2)
    R4_V_MOV_B32_E32     18, 22
    R4_DS_STORE_B32      18, 5, 2048                ; LDS[2048..2063]
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     18, R_IMM(0)
    R4_DS_LOAD_B32       20, 18, 2048
    R4_DS_LOAD_B32       21, 18, 2052
    R4_DS_LOAD_B32       22, 18, 2056
    R4_DS_LOAD_B32       23, 18, 2060
    R4_GLOBAL_LOAD_B32   24, 3, 8, 0                ; key_norm[d] (F32)
    R4_S_WAIT_LOADCNT_DSCNT 0
    R4_V_ADD_F32_E32     20, R_VSRC(20), 21
    R4_V_ADD_F32_E32     22, R_VSRC(22), 23
    R4_V_ADD_F32_E32     5,  R_VSRC(20), 22
    R4_V_MUL_F32_LIT     5, HY41_INV_128_EXACT, 5
    R4_V_ADD_F32_LIT     5, HY41_RMS_EPS_F32, 5
    HY41_RSQ_NR_F32      6, 5, 18, 19
    R4_V_MUL_F32_E32     4, R_VSRC(4), 6
    R4_V_MUL_F32_E32     4, R_VSRC(4), 24

    ; Store pooled_cache[g, d] -> dst + g * 512 + d * 4
    R4_S_LSHL_B32        22, 21, R_IMM(9)
    R4_S_LSHR_B32        23, 21, R_IMM(23)
    R4_S_ADD_CO_U32      4, 4, 22
    R4_S_ADD_CO_CI_U32   5, 5, 23
    R4_GLOBAL_STORE_B32  3, 4, 4, 0

.exit:
    R4_S_ENDPGM
