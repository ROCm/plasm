; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_dsa_mqa.asm - RDNA4 (gfx1201) NoPE Sparse MQA
;   Decode (8 or 16 Q heads, 1 KV head, head_dim=256, scale=0.0625, FP8 E4M3FN)
;
; Shape-optimized 8-Wave Split-KV Wave32 Online-Softmax MQA:
;   - Supports 2 modes for full 64-CU saturation at B=1..4:
;     * log2_S == 0: 1-pass direct to out (grid_x = n_heads * 256, lds = 8256)
;     * log2_S > 0, mode=0: S = 1 << log2_S splits per head (e.g. S=8 for B=1
;       -> 64 WGs, S=2 for B=4 -> 64 WGs). Writes (acc_s[256], m_s, l_s)
;       (1088 B/slot) to tmp_buf + wg_id * 1088.
;     * log2_S > 0, mode=1: n_heads WGs (lds = 0) merge S partials -> out.
;   - Native GFX12 hardware FP8 E4M3FN decode (PF_V_CVT_PK_F32_FP8_LO/HI).
;
; Kernarg (80B):
;   +0x00: u64 q             (f32[n_heads, 256])
;   +0x08: u64 k_cache       (u8[max_seq, 256], FP8 E4M3FN)
;   +0x10: u64 k_scale       (f32[max_seq])
;   +0x18: u64 v_cache       (u8[max_seq, 256], FP8 E4M3FN)
;   +0x20: u64 v_scale       (f32[max_seq])
;   +0x28: u64 topk_indices  (i32[topk] or 0)
;   +0x30: u64 out           (f32[n_heads, 256])
;   +0x38: u32 seq_len
;   +0x3C: u32 topk          (2048)
;   +0x40: u64 tmp_buf       (scratch for Split-KV: n_heads * S * 1088 B)
;   +0x48: u32 log2_S        (0=1-pass, 1=S2, 2=S4, 3=S8)
;   +0x4C: u32 mode          (0=compute, 1=reduce)
;
; Launch:
;   mode=0: grid_x = (n_heads << log2_S) * 256, block_x = 256, lds_bytes = 8256
;   mode=1: grid_x = n_heads * 256,             block_x = 256, lds_bytes = 0
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "pf_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 8256, 40, 0, 0x80
times (256 - 64) db 0

%macro S_ADD64_U32 3
    R4_S_ADD_CO_U32      %1, %1, %3
    R4_S_ADD_CO_CI_U32   (%1 + 1), (%1 + 1), R_IMM(0)
%endmacro

; ============================================================================
; Prologue
; ============================================================================
    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = wg_id
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=q, s[6:7]=k_cache, s[8:9]=k_scale, s[10:11]=v_cache
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=v_scale, s[14:15]=topk_idx, s[16:17]=out, s18=seq_len, s19=topk
    R4_S_LOAD_B128       36, 0, 64                  ; s[36:37]=tmp_buf, s38=log2_S, s39=mode
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      39, R_IMM(0)
    R4_S_CBRANCH_SCC0    .mode1_reduce

    ; Compute S = 1 << log2_S, s_id = wg_id & (S-1), h = wg_id >> log2_S
    R4_S_MOV_B32         34, 2                      ; s34 = raw wg_id
    R4_S_MOV_B32         33, R_IMM(1)
    R4_S_LSHL_B32        33, 33, 38                 ; s33 = S
    R4_S_SUB_CO_U32      35, 33, R_IMM(1)
    R4_S_AND_B32         35, 2, 35                  ; s35 = s_id (0..S-1)
    R4_S_LSHR_B32        2, 2, 38                   ; s2  = h (0..n_heads-1)

    ; Thread coordinates
    R4_V_LSHRREV_B32_E32 1, R_IMM(5), 0             ; wave_id (0..7)
    R4_V_READFIRSTLANE_B32 3, 1                     ; s3 = wave_id (uniform)
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_LSHLREV_B32_E32 6, R_IMM(3), 1             ; v6 = lane * 8  (FP8 byte offset in row)
    R4_V_LSHLREV_B32_E32 7, R_IMM(5), 1             ; v7 = lane * 32 (F32 byte offset in q[256])

    ; Load q[h, lane*8 + 0..7] -> v8..v15 (2 x B128)
    R4_S_LSHL_B32        20, 2, R_IMM(10)           ; h * 1024 (256 * 4)
    S_ADD64_U32          4, 4, 20
    S_ADD64_U32          16, 16, 20                 ; out += h * 1024
    R4_GLOBAL_LOAD_B128  8, 7, 4, 0
    R4_GLOBAL_LOAD_B128  12, 7, 4, 16

    ; Determine num_active (s20) and use_topk (s21)
    R4_S_MOV_B32         20, 18                     ; num_active = seq_len
    R4_S_MOV_B32         21, R_IMM(0)               ; use_topk = 0
    R4_S_CMP_LT_U32      19, 18                     ; topk < seq_len?
    R4_S_CBRANCH_SCC0    .init_acc
    R4_S_MOV_B32         20, 19                     ; num_active = topk
    R4_S_OR_B32          22, 14, 15                 ; topk_indices != 0?
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .init_acc
    R4_S_MOV_B32         21, R_IMM(1)               ; use_topk = 1

.init_acc:
    ; Zero acc[0..7] in v16..v23; init online softmax m (s22) = -1e30f, l (s23) = 0.0f
%assign _j 0
%rep 8
    R4_V_MOV_B32_E32     (16 + _j), R_IMM(0)
%assign _j (_j + 1)
%endrep
    R4_S_MOV_B32_LIT     22, 0xF149F2CA             ; s22 = m = -1e30f
    R4_S_MOV_B32         23, R_IMM(0)               ; s23 = l = 0.0f
    R4_S_WAIT_LOADCNT    0                          ; q[0..7] ready in v8..v15

    ; Main KV loop: i (s24) = s_id * 8 + wave_id, stride += S * 8 (s35)
    R4_S_LSHL_B32        24, 35, R_IMM(3)           ; s_id * 8
    R4_S_ADD_CO_U32      24, 24, 3                  ; s_id * 8 + wave_id
    R4_S_LSHL_B32        35, 33, R_IMM(3)           ; s35 = S * 8 (step)
    R4_S_CMP_LT_U32      24, 20
    R4_S_CBRANCH_SCC0    .loop_done

.kv_lp:
    ; Resolve pos -> s25
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .pos_direct
    R4_S_LSHL_B32        26, 24, R_IMM(2)
    R4_S_ADD_CO_U32      28, 14, 26
    R4_S_ADD_CO_CI_U32   29, 15, R_IMM(0)
    R4_S_LOAD_B32        25, 28, 0
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_LT_U32      25, 18
    R4_S_CBRANCH_SCC0    .kv_next
    R4_S_BRANCH          .pos_ready
.pos_direct:
    R4_S_MOV_B32         25, 24
.pos_ready:
    ; Load ks = k_scale[pos] (s26) and vs = v_scale[pos] (s27) via SMEM
    R4_S_LSHL_B32        30, 25, R_IMM(2)           ; pos * 4
    R4_S_ADD_CO_U32      28, 8, 30
    R4_S_ADD_CO_CI_U32   29, 9, R_IMM(0)
    R4_S_LOAD_B32        26, 28, 0                  ; s26 = ks
    R4_S_ADD_CO_U32      28, 12, 30
    R4_S_ADD_CO_CI_U32   29, 13, R_IMM(0)
    R4_S_LOAD_B32        27, 28, 0                  ; s27 = vs

    ; Load 8 FP8 K bytes -> v2:v3 and 8 FP8 V bytes -> v4:v5 (coalesced B64)
    R4_S_LSHL_B32        30, 25, R_IMM(8)           ; pos * 256
    R4_V_ADD_NC_U32_E32  26, 30, 6                  ; pos*256 + lane*8
    R4_GLOBAL_LOAD_B64   2, 26, 6, 0                ; K[pos, lane*8..+7]
    R4_GLOBAL_LOAD_B64   4, 26, 10, 0               ; V[pos, lane*8..+7]
    R4_S_WAIT_LOADCNT    1                          ; K ready (overlap V load with K dot)

    ; Dot product over 8 K bytes via native GFX12 hardware FP8 decode (4 insns)
    PF_V_CVT_PK_F32_FP8_LO 26, R_VSRC(2)
    PF_V_CVT_PK_F32_FP8_HI 28, R_VSRC(2)
    PF_V_CVT_PK_F32_FP8_LO 30, R_VSRC(3)
    PF_V_CVT_PK_F32_FP8_HI 32, R_VSRC(3)
    R4_V_MUL_F32_E32     24, R_VSRC(8),  26
    R4_V_FMAC_F32_E32    24, R_VSRC(9),  27
    R4_V_FMAC_F32_E32    24, R_VSRC(10), 28
    R4_V_FMAC_F32_E32    24, R_VSRC(11), 29
    R4_V_FMAC_F32_E32    24, R_VSRC(12), 30
    R4_V_FMAC_F32_E32    24, R_VSRC(13), 31
    R4_V_FMAC_F32_E32    24, R_VSRC(14), 32
    R4_V_FMAC_F32_E32    24, R_VSRC(15), 33

    ; Wave32 DPP reduction -> score = dot * ks * 0.0625f
    R4_WAVE32_SUM_F32    24, 25
    R4_S_WAIT_KMCNT      0                          ; ks & vs ready
    R4_V_READFIRSTLANE_B32 30, 24                   ; s30 = dot
    R4_V_MOV_B32_E32     24, 30
    R4_V_MUL_F32_E32     24, 26, 24                 ; dot * ks
    R4_V_MUL_F32_LIT     24, 0x3D800000, 24         ; score = dot * ks * 0.0625f

    ; Online softmax update (propagate NaN through max_num)
    R4_V_MAX_NUM_F32_E32 25, 22, 24                 ; v25 = m_new
    PF_V_CMP_NEQ_F32_E32 R_VSRC(24), 24
    R4_V_CNDMASK_B32_E32 25, R_VSRC(25), 24
    R4_V_MOV_B32_E32     28, 22
    PF_V_CMP_NEQ_F32_E32 R_VSRC(28), 28
    R4_V_CNDMASK_B32_E32 25, R_VSRC(25), 28
    R4_V_SUB_F32_E32     28, 22, 25                 ; m - m_new
    R4_V_MUL_F32_LIT     28, 0x3FB8AA3B, 28
    R4_V_EXP_F32_E32     28, R_VSRC(28)             ; v28 = alpha
    R4_V_SUB_F32_E32     29, R_VSRC(24), 25         ; score - m_new
    R4_V_MUL_F32_LIT     29, 0x3FB8AA3B, 29
    R4_V_EXP_F32_E32     29, R_VSRC(29)             ; v29 = p
    R4_V_MUL_F32_E32     30, 23, 28                 ; l * alpha
    R4_V_ADD_F32_E32     30, R_VSRC(30), 29         ; l_new
    R4_V_MUL_F32_E32     29, 27, 29                 ; p_vs = p * vs
    R4_V_READFIRSTLANE_B32 22, 25                   ; s22 = m_new
    R4_V_READFIRSTLANE_B32 23, 30                   ; s23 = l_new
    R4_V_READFIRSTLANE_B32 31, 28                   ; s31 = alpha
    R4_V_READFIRSTLANE_B32 32, 29                   ; s32 = p_vs

    ; Wait for V load (already overlapped with K dot + softmax)
    R4_S_WAIT_LOADCNT    0

    ; Accumulate 8 V bytes via native GFX12 hardware FP8 decode (4 insns)
    PF_V_CVT_PK_F32_FP8_LO 26, R_VSRC(4)
    PF_V_CVT_PK_F32_FP8_HI 28, R_VSRC(4)
    PF_V_CVT_PK_F32_FP8_LO 30, R_VSRC(5)
    PF_V_CVT_PK_F32_FP8_HI 32, R_VSRC(5)
%assign _j 0
%rep 8
    R4_V_MUL_F32_E32     (16 + _j), 31, (16 + _j)
    R4_V_FMAC_F32_E32    (16 + _j), 32, (26 + _j)
%assign _j (_j + 1)
%endrep

.kv_next:
    R4_S_ADD_CO_U32      24, 24, 35                 ; i += S * 8
    R4_S_CMP_LT_U32      24, 20
    R4_S_CBRANCH_SCC1    .kv_lp

; ============================================================================
; Final 8-Wave Online-Softmax Merge (1 single barrier 1 thread per dim d)
; ============================================================================
.loop_done:
    ; Store acc_w[lane*8..+7] to LDS[wave_id*1024 + lane*32]
    R4_S_LSHL_B32        25, 3, R_IMM(10)           ; wave_id * 1024
    R4_V_ADD_NC_U32_E32  26, 25, 7                  ; wave_id*1024 + lane*32
    R4_COLL_DS_STORE_B128 26, 16, 0
    R4_COLL_DS_STORE_B128 26, 20, 16

    ; Lane 0 of each wave stores m_w and l_w
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_LSHL_B32        25, 3, R_IMM(2)            ; wave_id * 4
    R4_V_MOV_B32_E32     26, 25
    R4_V_MOV_B32_E32     27, 22                     ; m_w
    R4_V_MOV_B32_E32     28, 23                     ; l_w
    R4_DS_STORE_B32      26, 27, 0x2000
    R4_DS_STORE_B32      26, 28, 0x2020
    R4_S_MOV_B32         S_EXEC_LO, 26

    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; All 256 threads load m[0..7] (v2..v9) and l[0..7] (v10..v17)
    R4_V_MOV_B32_E32     26, R_IMM(0)
%assign _w 0
%rep 8
    R4_DS_LOAD_B32       (2 + _w), 26, (0x2000 + _w * 4)
    R4_DS_LOAD_B32       (10 + _w), 26, (0x2020 + _w * 4)
%assign _w (_w + 1)
%endrep
    R4_S_WAIT_DSCNT      0

    ; m_all = max(m0..m7) -> v18 (propagate NaN from any wave)
    R4_V_MAX_NUM_F32_E32 18, R_VSRC(2), 3
    R4_V_MAX_NUM_F32_E32 19, R_VSRC(4), 5
    R4_V_MAX_NUM_F32_E32 20, R_VSRC(6), 7
    R4_V_MAX_NUM_F32_E32 21, R_VSRC(8), 9
    R4_V_MAX_NUM_F32_E32 18, R_VSRC(18), 19
    R4_V_MAX_NUM_F32_E32 20, R_VSRC(20), 21
    R4_V_MAX_NUM_F32_E32 18, R_VSRC(18), 20
%assign _w 0
%rep 8
    PF_V_CMP_NEQ_F32_E32 R_VSRC(2 + _w), (2 + _w)
    R4_V_CNDMASK_B32_E32 18, R_VSRC(18), (2 + _w)
%assign _w (_w + 1)
%endrep

    ; c_w = (l_w > 0) ? exp(m_w - m_all) : 0.0f -> v2..v9
    R4_V_MOV_B32_E32     25, R_IMM(0)
%assign _w 0
%rep 8
    R4_V_SUB_F32_E32     (2 + _w), R_VSRC(2 + _w), 18
    R4_V_MUL_F32_LIT     (2 + _w), 0x3FB8AA3B, (2 + _w)
    R4_V_EXP_F32_E32     (2 + _w), R_VSRC(2 + _w)
    R4_V_CMP_LT_F32_E32  R_IMM(0), (10 + _w)        ; 0.0f < l_w
    R4_V_CNDMASK_B32_E32 (2 + _w), R_VSRC(25), (2 + _w)
%assign _w (_w + 1)
%endrep

    ; l_all = sum_w c_w * l_w -> v19
    R4_V_MUL_F32_E32     19, R_VSRC(2), 10
%assign _w 1
%rep 7
    R4_V_FMAC_F32_E32    19, R_VSRC(2 + _w), (10 + _w)
%assign _w (_w + 1)
%endrep

    ; Each thread tid = 0..255 merges its 1 element d = tid across all 8 waves
    R4_V_LSHLREV_B32_E32 20, R_IMM(2), 0            ; tid * 4
%assign _w 0
%rep 8
    R4_DS_LOAD_B32       (24 + _w), 20, (_w * 1024)
%assign _w (_w + 1)
%endrep
    R4_S_WAIT_DSCNT      0

    R4_V_MUL_F32_E32     24, R_VSRC(24), 2
%assign _w 1
%rep 7
    R4_V_FMAC_F32_E32    24, R_VSRC(24 + _w), (2 + _w)
%assign _w (_w + 1)
%endrep

    ; If log2_S > 0, store unnormalized (acc_s[256], m_s, l_s) to tmp_buf + wg_id * 1088
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC0    .store_split

    R4_V_RCP_F32_E32     26, R_VSRC(19)
    R4_V_CMP_LT_F32_E32  R_IMM(0), 19
    R4_V_CNDMASK_B32_E32 26, R_VSRC(25), 26         ; v26 = inv_l
    R4_V_MUL_F32_E32     24, R_VSRC(24), 26         ; out[h, tid]
    PF_V_CMP_NEQ_F32_E32 R_VSRC(18), 18
    R4_V_CNDMASK_B32_E32 24, R_VSRC(24), 18         ; preserve NaN if m_all is NaN
    R4_GLOBAL_STORE_B32  20, 24, 16, 0
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM

.store_split:
    R4_S_MOV_B32_LIT     30, 1088
    R4_S_MUL_I32         30, 34, 30                 ; raw wg_id * 1088
    S_ADD64_U32          36, 36, 30
    R4_GLOBAL_STORE_B32  20, 24, 36, 0              ; acc_s[tid]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0                ; tid == 0
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_GLOBAL_STORE_B32  25, 18, 36, 1024           ; m_s
    R4_GLOBAL_STORE_B32  25, 19, 36, 1028           ; l_s
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM

; ============================================================================
; MODE 1: Split-KV Online-Softmax Merge (n_heads WGs, 0 LDS)
; ============================================================================
.mode1_reduce:
    ; s2 = h, s[16:17] = out, s[36:37] = tmp_buf, s38 = log2_S
    R4_S_MOV_B32         33, R_IMM(1)
    R4_S_LSHL_B32        33, 33, 38                 ; s33 = S (2, 4, or 8)
    R4_S_LSHL_B32        20, 2, R_IMM(10)           ; h * 1024
    S_ADD64_U32          16, 16, 20                 ; out += h * 1024

    R4_S_LSHL_B32        21, 2, 38                  ; h * S
    R4_S_MOV_B32_LIT     22, 1088
    R4_S_MUL_I32         21, 21, 22
    S_ADD64_U32          36, 36, 21                 ; tmp_base = tmp_buf + h * S * 1088

    R4_V_LSHLREV_B32_E32 20, R_IMM(2), 0            ; v20 = tid * 4

    ; Pass 1: m_all = max_{s=0..S-1} m_s -> v18
    R4_S_MOV_B32_LIT     25, 0xF149F2CA             ; -1e30f
    R4_V_MOV_B32_E32     18, 25
    R4_S_MOV_B32         24, R_IMM(0)               ; s = 0
    R4_S_MOV_B32         26, 36
    R4_S_MOV_B32         27, 37
.m1_max_lp:
    R4_S_LOAD_B32        28, 26, 1024               ; s28 = m_s
    R4_S_WAIT_KMCNT      0
    R4_V_MAX_NUM_F32_E32 18, 28, 18
    R4_V_MOV_B32_E32     27, 28
    PF_V_CMP_NEQ_F32_E32 R_VSRC(27), 27
    R4_V_CNDMASK_B32_E32 18, R_VSRC(18), 27
    S_ADD64_U32          26, 26, 22                 ; += 1088
    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_CMP_LT_U32      24, 33
    R4_S_CBRANCH_SCC1    .m1_max_lp

    ; Pass 2: merge (l_s, acc_s[tid]) -> (v19 = l_all, v24 = acc_all)
    R4_V_MOV_B32_E32     19, R_IMM(0)
    R4_V_MOV_B32_E32     24, R_IMM(0)
    R4_V_MOV_B32_E32     25, R_IMM(0)
    R4_S_MOV_B32         24, R_IMM(0)
    R4_S_MOV_B32         26, 36
    R4_S_MOV_B32         27, 37
.m1_sum_lp:
    R4_S_LOAD_B64        28, 26, 1024               ; s28 = m_s, s29 = l_s
    R4_GLOBAL_LOAD_B32   26, 20, 26, 0              ; v26 = acc_s[tid]
    R4_S_WAIT_KMCNT      0
    R4_V_MOV_B32_E32     27, 28
    R4_V_SUB_F32_E32     27, R_VSRC(27), 18         ; m_s - m_all
    R4_V_MUL_F32_LIT     27, 0x3FB8AA3B, 27
    R4_V_EXP_F32_E32     27, R_VSRC(27)
    R4_V_MOV_B32_E32     28, 29                     ; l_s
    R4_V_CMP_LT_F32_E32  R_IMM(0), 28               ; 0.0f < l_s
    R4_V_CNDMASK_B32_E32 27, R_VSRC(25), 27         ; v27 = c_s
    R4_V_FMAC_F32_E32    19, R_VSRC(27), 28         ; l_all += c_s * l_s
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    24, R_VSRC(27), 26         ; acc_all += c_s * acc_s[tid]
    S_ADD64_U32          26, 26, 22
    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_CMP_LT_U32      24, 33
    R4_S_CBRANCH_SCC1    .m1_sum_lp

    ; Normalize and store out[h, tid]
    R4_V_RCP_F32_E32     27, R_VSRC(19)
    R4_V_CMP_LT_F32_E32  R_IMM(0), 19
    R4_V_CNDMASK_B32_E32 27, R_VSRC(25), 27
    R4_V_MUL_F32_E32     24, R_VSRC(24), 27
    PF_V_CMP_NEQ_F32_E32 R_VSRC(18), 18
    R4_V_CNDMASK_B32_E32 24, R_VSRC(24), 18
    R4_GLOBAL_STORE_B32  20, 24, 16, 0
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
