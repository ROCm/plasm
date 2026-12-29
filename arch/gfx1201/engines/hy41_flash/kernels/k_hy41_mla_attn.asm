; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; k_hy41_mla_attn.asm - Absorbed MLA online-softmax attention with learnable
; sink (sink[H] f32). Supports SWA-512 ring, full causal sparse, and gathered
; sparse (sel_groups[B, n_sel] i32, compress_ratio=4), for B >= 1.
;
; Online softmax initialized with sink:
;   m = sink[h], l = 1.0f, acc = 0.0f
;   For each visible key at pos_k <= pos:
;     score = (dot(q_lat, c_kv[slot]) + dot(q_pe, k_pe[slot])) * 0.0625f
;     m_new = max(m, score)
;     alpha = exp(m - m_new), beta = exp(score - m_new)
;     l = l * alpha + beta
;     acc = acc * alpha + beta * c_kv[slot]
;   u_lat = acc / l
;
; Kernarg (80 B):
;   +0x00: u64 u_lat_out   ([B, H, 512] f32)
;   +0x08: u64 q_lat_in    ([B, H, 512] f32)
;   +0x10: u64 q_full_in   ([B, H, 256] f32; q_pe is at +192..+255 of each head)
;   +0x18: u64 c_kv_cache  ([cap, 512] bf16)
;   +0x20: u64 k_pe_cache  ([cap, 64] bf16)
;   +0x28: u64 sink_f32    ([H] f32)
;   +0x30: u64 sel_groups  ([B, n_sel] i32, or 0 when n_sel == 0)
;   +0x38: u32 B
;   +0x3C: u32 H           (32 or 64)
;   +0x40: u32 log2_H      (5 or 6)
;   +0x44: u32 p0          (first token position)
;   +0x48: u32 win         (512 for SWA ring, 0 for sparse)
;   +0x4C: u32 n_sel       (0 = dense causal/SWA, >0 = gathered sparse groups)
;
; Launch: block_x = 256 (8 Wave32s, 2 latent dims/thread = 512), grid_x = B*H*256,
;         lds_bytes = 64
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "hy41_gpu_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 64, 40, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; wg_id = t * H + h
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=u_lat, s[6:7]=q_lat, s[8:9]=q_full, s[10:11]=c_kv
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=k_pe, s[14:15]=sink, s[16:17]=sel_grp, s18=B, s19=H
    R4_S_LOAD_B128       20, 0, 64                  ; s20=log2_H, s21=p0, s22=win, s23=n_sel
    R4_S_WAIT_KMCNT      0

    R4_S_LSHR_B32        24, 2, 20                  ; s24 = t
    R4_S_CMP_LT_U32      24, 18
    R4_S_CBRANCH_SCC0    .exit
    R4_S_SUB_CO_U32      25, 19, R_IMM(1)
    R4_S_AND_B32         25, 2, 25                  ; s25 = h
    R4_S_ADD_CO_U32      26, 21, 24                 ; s26 = pos = p0 + t

    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane (0..31)
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0            ; v2 = wave (0..7)
    R4_V_READFIRSTLANE_B32 27, 2                    ; s27 = wave

    ; Load q_lat[th, 2*tid..2*tid+1] -> v[8:9]
    R4_S_LSHL_B32        28, 2, R_IMM(11)           ; th * 2048
    R4_S_LSHR_B32        29, 2, R_IMM(21)
    R4_S_ADD_CO_U32      4, 4, 28                   ; u_lat_out += th * 2048
    R4_S_ADD_CO_CI_U32   5, 5, 29
    R4_S_ADD_CO_U32      6, 6, 28                   ; q_lat_in += th * 2048
    R4_S_ADD_CO_CI_U32   7, 7, 29
    R4_V_LSHLREV_B32_E32 3, R_IMM(3), 0             ; v3 = tid * 8
    R4_GLOBAL_LOAD_B64   8, 3, 6, 0                 ; v8=ql0, v9=ql1

    ; Load q_pe[th, tid] for tid < 64 (0.0f for tid >= 64) -> v10
    R4_S_LSHL_B32        28, 2, R_IMM(10)           ; th * 1024
    R4_S_LSHR_B32        29, 2, R_IMM(22)
    R4_S_ADD_CO_U32      8, 8, 28
    R4_S_ADD_CO_CI_U32   9, 9, 29
    R4_S_ADD_CO_U32_LIT  8, 8, 768                  ; +192*4
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_V_MOV_B32_E32     10, R_IMM(0)
    R4_V_CMP_GT_U32_E32  R_IMM(64), 0
    R4_S_AND_SAVEEXEC_B32 30, S_VCC_LO
    R4_V_LSHLREV_B32_E32 11, R_IMM(2), 0            ; tid * 4
    R4_GLOBAL_LOAD_B32   10, 11, 8, 0
    R4_S_MOV_B32         S_EXEC_LO, 30

    ; Load sink[h] via SMEM -> s31 (uniform)
    R4_S_LSHL_B32        28, 25, R_IMM(2)
    R4_S_ADD_CO_U32      14, 14, 28
    R4_S_ADD_CO_CI_U32   15, 15, R_IMM(0)
    R4_S_LOAD_B32        31, 14, 0
    R4_S_WAIT_KMCNT      0
    R4_S_WAIT_LOADCNT    0

    ; Init online softmax state: v12=m=sink[h], v13=l=1.0f, v14=acc0=0, v15=acc1=0
    R4_V_MOV_B32_E32     12, 31
    R4_V_MOV_B32_E32     13, R_F1
    R4_V_MOV_B32_E32     14, R_IMM(0)
    R4_V_MOV_B32_E32     15, R_IMM(0)

    ; Prepare byte offsets: v16 = tid * 4 (2 bf16 in c_kv), v17 = tid * 2 (1 bf16 in k_pe)
    R4_V_LSHLREV_B32_E32 16, R_IMM(2), 0
    R4_V_LSHLREV_B32_E32 17, R_IMM(1), 0

    ; Determine loop bounds: dense (n_sel == 0) vs gathered sparse (n_sel > 0)
    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC0    .setup_gathered

    ; Dense causal / SWA: hi = pos + 1; lo = (win > 0 && pos + 1 > win) ? (pos + 1 - win) : 0
    R4_S_ADD_CO_U32      32, 26, R_IMM(1)           ; s32 = hi = pos + 1
    R4_S_MOV_B32         33, R_IMM(0)               ; s33 = lo = 0
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .dense_go
    R4_S_CMP_GT_U32      32, 22
    R4_S_CBRANCH_SCC0    .dense_go
    R4_S_SUB_CO_U32      33, 32, 22                 ; lo = hi - win
.dense_go:
    R4_S_LSHL_B32        34, 22, R_IMM(1)           ; 2 * win (1024-slot SWA ring)
    R4_S_SUB_CO_U32      34, 34, R_IMM(1)           ; s34 = 2*win - 1 (1023)
    R4_S_MOV_B32         35, 33                     ; s35 = iter p = lo..hi-1
    R4_S_BRANCH          .key_lp

.setup_gathered:
    ; Gathered sparse: sel_groups += t * n_sel * 4; iter idx = 0 .. n_sel*4 - 1
    R4_S_LSHL_B32        28, 23, R_IMM(2)           ; n_sel * 4 bytes
    R4_S_MUL_I32         29, 24, 28
    R4_S_MUL_HI_U32      30, 24, 28
    R4_S_ADD_CO_U32      16, 16, 29
    R4_S_ADD_CO_CI_U32   17, 17, 30
    R4_S_MOV_B32         32, 28                     ; s32 = n_sel * 4 (total candidate tokens)
    R4_S_MOV_B32         35, R_IMM(0)               ; s35 = idx = 0..n_sel*4-1

.key_lp:
    R4_S_CMP_LT_U32      35, 32
    R4_S_CBRANCH_SCC0    .key_done

    ; Compute physical slot s36 for this iteration
    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC0    .gath_slot
    R4_S_MOV_B32         36, 35                     ; slot = p
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .slot_ready
    R4_S_AND_B32         36, 35, 34                 ; slot = p & (win - 1)
    R4_S_BRANCH          .slot_ready

.gath_slot:
    ; g = sel_groups[idx >> 2]; p = (g << 2) | (idx & 3); skip if g < 0 or p > pos
    R4_S_LSHR_B32        28, 35, R_IMM(2)
    R4_S_LSHL_B32        28, 28, R_IMM(2)           ; (idx >> 2) * 4
    R4_S_ADD_CO_U32      38, 16, 28
    R4_S_ADD_CO_CI_U32   39, 17, R_IMM(0)
    R4_S_LOAD_B32        36, 38, 0                  ; s36 = g (i32)
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_LT_I32      36, R_IMM(0)
    R4_S_CBRANCH_SCC1    .key_next
    R4_S_LSHL_B32        36, 36, R_IMM(2)
    R4_S_AND_B32         28, 35, R_IMM(3)
    R4_S_OR_B32          36, 36, 28                 ; p = g*4 + (idx&3)
    R4_S_CMP_GT_U32      36, 26                     ; p > pos?
    R4_S_CBRANCH_SCC1    .key_next

.slot_ready:
    ; c_kv row ptr = c_kv_cache + slot * 1024 -> s[38:39]
    R4_S_LSHL_B32        28, 36, R_IMM(10)
    R4_S_LSHR_B32        29, 36, R_IMM(22)
    R4_S_ADD_CO_U32      38, 10, 28
    R4_S_ADD_CO_CI_U32   39, 11, 29

    ; k_pe row ptr = k_pe_cache + slot * 128 -> s[40:41]
    R4_S_LSHL_B32        28, 36, R_IMM(7)
    R4_S_LSHR_B32        29, 36, R_IMM(25)
    R4_S_ADD_CO_U32      40, 12, 28
    R4_S_ADD_CO_CI_U32   41, 13, 29

    ; Load c_kv[slot, 2*tid..2*tid+1] -> v18 (bf16x2 -> v18, v19)
    R4_GLOBAL_LOAD_B32   18, 16, 38, 0
    ; Load k_pe[slot, tid] for tid < 64 -> v20
    R4_V_MOV_B32_E32     20, R_IMM(0)
    R4_V_CMP_GT_U32_E32  R_IMM(64), 0
    R4_S_AND_SAVEEXEC_B32 30, S_VCC_LO
    R4_GLOBAL_LOAD_U16   20, 17, 40, 0
    R4_S_MOV_B32         S_EXEC_LO, 30
    R4_S_WAIT_LOADCNT    0

    HY41_UNPACK_BF16X2   21, 19, 18                 ; v21=ckv0, v19=ckv1
    R4_V_LSHLREV_B32_E32 20, R_IMM(16), 20          ; v20=kpe (0 for tid>=64)

    ; Partial dot = ql0*ckv0 + ql1*ckv1 + qpe*kpe
    R4_V_MUL_F32_E32     22, R_VSRC(8),  21
    R4_V_FMAC_F32_E32    22, R_VSRC(9),  19
    R4_V_FMAC_F32_E32    22, R_VSRC(10), 20

    ; Reduce dot across 256 threads via Wave32 + LDS
    R4_WAVE32_SUM_F32    22, 23
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 30, S_VCC_LO
    R4_S_LSHL_B32        28, 27, R_IMM(2)
    R4_V_MOV_B32_E32     23, 28
    R4_DS_STORE_B32      23, 22, 0
    R4_S_MOV_B32         S_EXEC_LO, 30
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_MOV_B32_E32     23, R_IMM(0)
    R4_DS_LOAD_B32       24, 23, 0
    R4_DS_LOAD_B32       25, 23, 4
    R4_DS_LOAD_B32       26, 23, 8
    R4_DS_LOAD_B32       27, 23, 12
    R4_DS_LOAD_B32       28, 23, 16
    R4_DS_LOAD_B32       29, 23, 20
    R4_DS_LOAD_B32       30, 23, 24
    R4_DS_LOAD_B32       31, 23, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     24, R_VSRC(24), 25
    R4_V_ADD_F32_E32     26, R_VSRC(26), 27
    R4_V_ADD_F32_E32     28, R_VSRC(28), 29
    R4_V_ADD_F32_E32     30, R_VSRC(30), 31
    R4_V_ADD_F32_E32     24, R_VSRC(24), 26
    R4_V_ADD_F32_E32     28, R_VSRC(28), 30
    R4_V_ADD_F32_E32     22, R_VSRC(24), 28         ; total dot
    R4_V_MUL_F32_LIT     22, HY41_ATTN_SCALE_F32, 22 ; score = dot * 0.0625f

    ; Online softmax update:
    ; m_new = max(m, score); alpha = exp(m - m_new); beta = exp(score - m_new)
    R4_V_MAX_NUM_F32_E32 24, R_VSRC(12), 22         ; v24 = m_new
    R4_V_SUB_F32_E32     25, R_VSRC(12), 24         ; m - m_new
    R4_V_MUL_F32_LIT     25, HY41_LOG2_E, 25
    R4_V_EXP_F32_E32     25, R_VSRC(25)             ; v25 = alpha
    R4_V_SUB_F32_E32     26, R_VSRC(22), 24         ; score - m_new
    R4_V_MUL_F32_LIT     26, HY41_LOG2_E, 26
    R4_V_EXP_F32_E32     26, R_VSRC(26)             ; v26 = beta

    R4_V_MOV_B32_E32     12, R_VSRC(24)             ; m = m_new
    R4_V_FMA_F32         13, R_VSRC(13), R_VSRC(25), R_VSRC(26) ; l = l*alpha + beta
    R4_V_MUL_F32_E32     14, R_VSRC(14), 25
    R4_V_FMAC_F32_E32    14, R_VSRC(26), 21         ; acc0 = acc0*alpha + beta*ckv0
    R4_V_MUL_F32_E32     15, R_VSRC(15), 25
    R4_V_FMAC_F32_E32    15, R_VSRC(26), 19         ; acc1 = acc1*alpha + beta*ckv1
    R4_S_BARRIER

.key_next:
    R4_S_ADD_CO_U32      35, 35, R_IMM(1)
    R4_S_BRANCH          .key_lp

.key_done:
    ; u_lat = acc / l
    HY41_RCP_NR_F32      24, 13, 25
    R4_V_MUL_F32_E32     14, R_VSRC(14), 24
    R4_V_MUL_F32_E32     15, R_VSRC(15), 24
    R4_GLOBAL_STORE_B64  3, 14, 4, 0

.exit:
    R4_S_ENDPGM
