; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; k_q38_moe_ops.asm - RDNA4 (gfx1201, auto-translates to gfx1151)
; Qwen3.8-Flash-Next MoE Router, Softmax Top-10, Shared Expert Gate Tail,
; SwiGLU, Split-K / Slot Reduction & Argmax Kernel (B >= 1)
;
; Uniform Kernarg (64B):
;   +0x00: u64 p0
;   +0x08: u64 p1
;   +0x10: u64 p2
;   +0x18: u64 p3
;   +0x20: u64 p4
;   +0x28: u32 B          (batch tokens >= 1)
;   +0x2C: u32 N          (rows / dim)
;   +0x30: u32 mode       (0..4)
;   +0x34: u32 param0
;   +0x38: u32 param1
;   +0x3C: u32 reserved
;
; Modes:
;   mode 0: router_bf16_gemv   (block=128, grid=ceil(B/8)*129*128, lds=0)
;           8-token batched BF16 router GEMM (cuts router weight DRAM reads by 8x!)
;           p0=logits[B,512], p1=sh_gate_logit[B], p2=x[B,2560], p3=router_w_bf16[512,2560],
;           p4=sh_gate_w_bf16[2560]
;           Row 0..511 -> logits[b, row]; Row 512 -> sh_gate_logit[b]
;   mode 1: softmax_top10      (block=32, grid=B*32, lds=0)
;           p0=topk_ids[B,10] u32, p1=topk_w[B,10] f32, p2=logits[B,512] f32
;           Exact 512-way softmax + top-10 selection + weight renormalization
;   mode 2: swiglu_inplace     (block=256, grid=ceil(B*N/256)*256, lds=0)
;           p0=out[B,N], p1=gate[B,N], p2=up[B,N]  (N=640 for shared expert)
;   mode 3: moe_shared_tail    (block=256, grid=B*10*256, lds=0)
;           p0=out[B,2560], p1=routed_in (f32[B,2560] if param0==0 else f32[B,param0,2560] slots),
;           p2=sh_down[B,2560], p3=sh_gate_logit[B]
;           out[b,i] = routed_sum[b,i] + sigmoid(sh_gate_logit[b]) * sh_down[b,i]
;   mode 4: argmax_f32         (block=256, grid=256, lds=2048)
;           p0=out_id_u32, p1=out_val_f32, p2=logits[N] (N=248320)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 2048, 48, 0, 0x80
times (256 - 64) db 0

; Wave32 sum butterfly on %1, scratch %2, %3, v1=lane
%macro W32_SUM 3
%assign _x 1
%rep 5
    R4_V_XOR_B32_E32     %2, R_IMM(_x), 1
    R4_V_LSHLREV_B32_E32 %2, R_IMM(2), %2
    R4_DS_BPERMUTE_B32   %3, %2, %1
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     %1, R_VSRC(%1), %3
%assign _x (_x * 2)
%endrep
%endmacro

; Wave32 max butterfly on %1, scratch %2, %3, v1=lane
%macro W32_MAX 3
%assign _x 1
%rep 5
    R4_V_XOR_B32_E32     %2, R_IMM(_x), 1
    R4_V_LSHLREV_B32_E32 %2, R_IMM(2), %2
    R4_DS_BPERMUTE_B32   %3, %2, %1
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 %1, R_VSRC(%1), %3
%assign _x (_x * 2)
%endrep
%endmacro

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=p0, s[6:7]=p1, s[8:9]=p2, s[10:11]=p3
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=p4, s14=B, s15=N, s16=mode, s17=param0, s18=param1
    R4_S_WAIT_KMCNT      0

    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; v1 = lane

    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC1    .mode0_router_gemv
    R4_S_CMP_EQ_U32      16, R_IMM(1)
    R4_S_CBRANCH_SCC1    .mode1_softmax_top10
    R4_S_CMP_EQ_U32      16, R_IMM(2)
    R4_S_CBRANCH_SCC1    .mode2_swiglu
    R4_S_CMP_EQ_U32      16, R_IMM(3)
    R4_S_CBRANCH_SCC1    .mode3_shared_tail
    R4_S_CMP_EQ_U32      16, R_IMM(4)
    R4_S_CBRANCH_SCC1    .mode4_argmax
    R4_S_BRANCH          .done

; ============================================================================
; mode 0: router_bf16_gemv (block=128, 4 rows/WG, 8 tokens/WG)
;   grid = ceil(B/8) * 129 * 128
;   row 0..511 -> router_w[row, 2560], row 512 -> sh_gate_w[2560]
; ============================================================================
.mode0_router_gemv:
    R4_V_LSHRREV_B32_E32 2, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 20, 2                    ; wave (0..3)
    ; b_blk = tgid / 129, rblk = tgid % 129
    R4_S_MOV_B32         21, R_IMM(0)               ; b_blk
    R4_S_MOV_B32         22, 2                      ; rblk
    R4_S_MOV_B32_LIT     23, 129
.m0_div:
    R4_S_CMP_LT_U32      22, 23
    R4_S_CBRANCH_SCC1    .m0_div_done
    R4_S_SUB_CO_U32      22, 22, 23
    R4_S_ADD_CO_U32      21, 21, R_IMM(1)
    R4_S_BRANCH          .m0_div
.m0_div_done:

    R4_S_LSHL_B32        24, 22, R_IMM(2)
    R4_S_ADD_CO_U32      24, 24, 20                 ; row (0..515)
    R4_S_MOV_B32_LIT     25, 513
    R4_S_CMP_LT_U32      24, 25
    R4_S_CBRANCH_SCC0    .done

    ; b0 = b_blk * 8; nb = min(8, B - b0)
    R4_S_LSHL_B32        21, 21, R_IMM(3)           ; s21 = b0
    R4_S_CMP_LT_U32      21, 14
    R4_S_CBRANCH_SCC0    .done
    R4_S_SUB_CO_U32      35, 14, 21                 ; rem = B - b0
    R4_S_CMP_LT_U32      35, R_IMM(8)
    R4_S_CBRANCH_SCC1    .m0_nb_ok
    R4_S_MOV_B32         35, R_IMM(8)               ; s35 = nb (1..8)
.m0_nb_ok:

    ; x[b0] = p2 + b0 * 10240
    R4_S_MOV_B32_LIT     36, 10240
    R4_S_MUL_I32         26, 21, 36
    R4_S_MUL_HI_U32      27, 21, 36
    R4_S_ADD_CO_U32      8, 8, 26
    R4_S_ADD_CO_CI_U32   9, 9, 27                   ; s[8:9] = x[b0]

    ; Precompute x[b0 + t] pointers in s[38..51] for t = 1..7 (clamped to b0 + nb - 1)
    R4_S_MOV_B32         38, 8
    R4_S_MOV_B32         39, 9
%assign _xt 1
%rep 7
    R4_S_CMP_LT_U32      R_IMM(_xt), 35
    R4_S_CBRANCH_SCC0    .m0_xp_cl_%[_xt]
%if _xt == 1
    R4_S_ADD_CO_U32      38, 8, 36
    R4_S_ADD_CO_CI_U32   39, 9, R_IMM(0)
%else
    R4_S_ADD_CO_U32      (36 + _xt * 2), (34 + _xt * 2), 36
    R4_S_ADD_CO_CI_U32   (37 + _xt * 2), (35 + _xt * 2), R_IMM(0)
%endif
    R4_S_BRANCH          .m0_xp_ok_%[_xt]
.m0_xp_cl_%[_xt]:
    R4_S_MOV_B32         (36 + _xt * 2), 8
    R4_S_MOV_B32         (37 + _xt * 2), 9
.m0_xp_ok_%[_xt]:
%assign _xt (_xt + 1)
%endrep

    ; Weight row ptr in s[28:29]
    R4_S_MOV_B32_LIT     25, 512
    R4_S_CMP_EQ_U32      24, 25
    R4_S_CBRANCH_SCC1    .m0_use_shw
    R4_S_MOV_B32_LIT     25, 5120                   ; 2560 * 2
    R4_S_MUL_I32         26, 24, 25
    R4_S_MUL_HI_U32      27, 24, 25
    R4_S_ADD_CO_U32      28, 10, 26
    R4_S_ADD_CO_CI_U32   29, 11, 27
    R4_S_BRANCH          .m0_dot_start
.m0_use_shw:
    R4_S_MOV_B32         28, 12
    R4_S_MOV_B32         29, 13
.m0_dot_start:

    ; 2560 dims / (32 lanes * 2 dims) = 40 iters; 8 accumulators v[10..17]
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 1             ; w_off = lane * 4
    R4_V_LSHLREV_B32_E32 3, R_IMM(3), 1             ; x_off = lane * 8
%assign _a 10
%rep 8
    R4_V_MOV_B32_E32     _a, R_IMM(0)
%assign _a (_a + 1)
%endrep
    R4_S_MOV_B32_LIT     30, 40                     ; iters
    R4_S_MOV_B32_LIT     31, 128                    ; w_step
    R4_S_MOV_B32_LIT     32, 256                    ; x_step
    R4_S_MOV_B32_LIT     33, 0xFFFF0000
.m0_k_lp:
    R4_GLOBAL_LOAD_B32   4,  2, 28, 0               ; bf16x2 weight (read ONCE for up to 8 toks!)
    R4_GLOBAL_LOAD_B64   18, 3, 8,  0               ; tok 0 f32x2
    R4_S_CMP_LT_U32      R_IMM(1), 35
    R4_S_CBRANCH_SCC0    .m0_ld_wt
    R4_GLOBAL_LOAD_B64   20, 3, 38, 0               ; tok 1
    R4_S_CMP_LT_U32      R_IMM(2), 35
    R4_S_CBRANCH_SCC0    .m0_ld_wt
    R4_GLOBAL_LOAD_B64   22, 3, 40, 0               ; tok 2
    R4_S_CMP_LT_U32      R_IMM(3), 35
    R4_S_CBRANCH_SCC0    .m0_ld_wt
    R4_GLOBAL_LOAD_B64   24, 3, 42, 0               ; tok 3
    R4_S_CMP_LT_U32      R_IMM(4), 35
    R4_S_CBRANCH_SCC0    .m0_ld_wt
    R4_GLOBAL_LOAD_B64   26, 3, 44, 0               ; tok 4
    R4_S_CMP_LT_U32      R_IMM(5), 35
    R4_S_CBRANCH_SCC0    .m0_ld_wt
    R4_GLOBAL_LOAD_B64   28, 3, 46, 0               ; tok 5
    R4_S_CMP_LT_U32      R_IMM(6), 35
    R4_S_CBRANCH_SCC0    .m0_ld_wt
    R4_GLOBAL_LOAD_B64   30, 3, 48, 0               ; tok 6
    R4_S_CMP_LT_U32      R_IMM(7), 35
    R4_S_CBRANCH_SCC0    .m0_ld_wt
    R4_GLOBAL_LOAD_B64   32, 3, 50, 0               ; tok 7
.m0_ld_wt:
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 5, R_IMM(16), 4            ; w0
    R4_V_AND_B32_E32     4, 33, 4                   ; w1

    R4_V_FMAC_F32_E32    10, R_VSRC(5), 18
    R4_V_FMAC_F32_E32    10, R_VSRC(4), 19
%assign _xt 1
%rep 7
    R4_S_CMP_LT_U32      R_IMM(_xt), 35
    R4_S_CBRANCH_SCC0    .m0_k_nx
    R4_V_FMAC_F32_E32    (10 + _xt), R_VSRC(5), (18 + _xt * 2)
    R4_V_FMAC_F32_E32    (10 + _xt), R_VSRC(4), (19 + _xt * 2)
%assign _xt (_xt + 1)
%endrep
.m0_k_nx:
    R4_V_ADD_NC_U32_E32  2, 31, 2
    R4_V_ADD_NC_U32_E32  3, 32, 3
    R4_S_SUB_CO_U32      30, 30, R_IMM(1)
    R4_S_CMP_EQ_U32      30, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m0_k_lp

    ; Reduce active accumulators
    W32_SUM              10, 34, 35
%assign _xt 1
%rep 7
    R4_S_CMP_LT_U32      R_IMM(_xt), 35
    R4_S_CBRANCH_SCC0    .m0_red_done
    W32_SUM              (10 + _xt), 34, 35
%assign _xt (_xt + 1)
%endrep
.m0_red_done:
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 34, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done

    R4_S_MOV_B32_LIT     25, 512
    R4_S_CMP_EQ_U32      24, 25
    R4_S_CBRANCH_SCC1    .m0_store_sh
    ; Store logits[b0 + t, row] = p0 + (b0 + t) * 2048 + row * 4
    R4_S_LSHL_B32        26, 21, R_IMM(11)
    R4_S_ADD_CO_U32      4, 4, 26
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_V_MOV_B32_E32     2, 24
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 2
    R4_S_MOV_B32_LIT     27, 2048
%assign _xt 0
%rep 8
%if _xt > 0
    R4_S_CMP_LT_U32      R_IMM(_xt), 35
    R4_S_CBRANCH_SCC0    .done
    R4_S_ADD_CO_U32      4, 4, 27
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
%endif
    R4_GLOBAL_STORE_B32  2, (10 + _xt), 4, 0
%assign _xt (_xt + 1)
%endrep
    R4_S_BRANCH          .done
.m0_store_sh:
    R4_V_MOV_B32_E32     2, 21
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 2
%assign _xt 0
%rep 8
%if _xt > 0
    R4_S_CMP_LT_U32      R_IMM(_xt), 35
    R4_S_CBRANCH_SCC0    .done
%endif
    R4_GLOBAL_STORE_B32  2, (10 + _xt), 6, (_xt * 4)
%assign _xt (_xt + 1)
%endrep
    R4_S_BRANCH          .done

; ============================================================================
; mode 1: softmax_top10 (block=32, grid=B*32, lds=0)
;   1 Wave32 per token b: 32 lanes x 16 experts = 512 experts in v[8:23]
;   Exact 512-way softmax -> 10 iterations of wave32 argmax -> renorm
; ============================================================================
.mode1_softmax_top10:
    ; b = tgid (s2)
    ; logits[b] = p2 + b * 2048
    R4_S_LSHL_B32        20, 2, R_IMM(11)
    R4_S_ADD_CO_U32      8, 8, 20
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    ; topk_ids[b] = p0 + b * 40; topk_w[b] = p1 + b * 40
    R4_S_MOV_B32_LIT     21, 40
    R4_S_MUL_I32         20, 2, 21
    R4_S_ADD_CO_U32      4, 4, 20
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_ADD_CO_U32      6, 6, 20
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    ; Load 16 logits per lane: expert e = lane + k * 32 (k = 0..15)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 1             ; lane * 4
%assign _k 0
%rep 16
    R4_GLOBAL_LOAD_B32   (8 + _k), 2, 8, (_k * 128)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0

    ; Find max over all 512 logits
    R4_V_MOV_B32_E32     24, R_VSRC(8)
%assign _k 1
%rep 15
    R4_V_MAX_NUM_F32_E32 24, R_VSRC(24), (8 + _k)
%assign _k (_k + 1)
%endrep
    W32_MAX              24, 25, 26                 ; v24 = global max

    ; Compute exp(logit - max) and sum across 512
    R4_V_MOV_B32_E32     25, R_IMM(0)               ; sum_exp
%assign _k 0
%rep 16
    R4_V_SUB_F32_E32     (8 + _k), R_VSRC(8 + _k), 24
    R4_V_MUL_F32_LIT     (8 + _k), 0x3FB8AA3B, (8 + _k)
    R4_V_EXP_F32_E32     (8 + _k), R_VSRC(8 + _k)
    R4_V_ADD_F32_E32     25, R_VSRC(25), (8 + _k)
%assign _k (_k + 1)
%endrep
    W32_SUM              25, 26, 27
    R4_V_RCP_F32_E32     25, R_VSRC(25)             ; inv_sum
%assign _k 0
%rep 16
    R4_V_MUL_F32_E32     (8 + _k), R_VSRC(8 + _k), 25 ; prob[lane + k*32]
%assign _k (_k + 1)
%endrep

    ; Pick top-10 iteratively (10 rounds, store picked probs in v[28:37] & ids in v[38:47] on lane 0,
    ; wait: store picked id/w directly via scalar/lane0 then renorm)
    ; Keep sum_top10 in v26 = 0, pick 10 pairs -> write raw topk_w[k] & topk_ids[k] -> divide topk_w by sum_top10
    R4_V_MOV_B32_E32     26, R_IMM(0)               ; sum_top10
    R4_S_MOV_B32         22, R_IMM(0)               ; slot = 0..9
    R4_S_MOV_B32_LIT     23, 0xBF800000             ; -1.0f sentinel (all probs >= 0)
.m1_pick_lp:
    ; Local best (val=v27, id=v28) over k=0..15
    R4_V_MOV_B32_E32     27, R_VSRC(8)
    R4_V_MOV_B32_E32     28, R_VSRC(1)              ; id = lane
%assign _k 1
%rep 15
    R4_V_CMP_LT_F32_E32  R_VSRC(27), (8 + _k)       ; best < prob[k]?
    R4_V_CNDMASK_B32_E32 27, R_VSRC(27), (8 + _k)
    R4_S_MOV_B32_LIT     24, (_k * 32)
    R4_V_ADD_NC_U32_E32  29, 24, 1
    R4_V_CNDMASK_B32_E32 28, R_VSRC(28), 29
%assign _k (_k + 1)
%endrep

    ; Wave32 argmax butterfly (ties -> lower id)
%assign _x 1
%rep 5
    R4_V_XOR_B32_E32     29, R_IMM(_x), 1
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 29
    R4_DS_BPERMUTE_B32   30, 29, 27                 ; other_val
    R4_DS_BPERMUTE_B32   31, 29, 28                 ; other_id
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_LT_F32_E32  R_VSRC(27), 30             ; best < other?
    R4_V_CNDMASK_B32_E32 27, R_VSRC(27), 30
    R4_V_CNDMASK_B32_E32 28, R_VSRC(28), 31
%assign _x (_x * 2)
%endrep
    ; Broadcast winning (val, id) from lane 0
    R4_V_READFIRSTLANE_B32 25, 27                   ; s25 = win_val
    R4_V_READFIRSTLANE_B32 26, 28                   ; s26 = win_id

    ; Mask out winning expert from v[8:23]
    R4_V_MOV_B32_E32     32, 23                     ; -1.0f
%assign _k 0
%rep 16
    R4_S_MOV_B32_LIT     24, (_k * 32)
    R4_V_ADD_NC_U32_E32  29, 24, 1
    R4_V_CMP_EQ_U32_E32  26, 29
    R4_V_CNDMASK_B32_E32 (8 + _k), R_VSRC(8 + _k), 32
%assign _k (_k + 1)
%endrep

    ; Lane 0 writes topk_ids[slot] = win_id, topk_w[slot] = win_val, sum_top10 += win_val
    R4_V_ADD_F32_E32     26, 25, 26                 ; sum_top10 += win_val
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_pick_nx
    R4_V_MOV_B32_E32     29, 22
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 29           ; slot * 4
    R4_V_MOV_B32_E32     30, 26                     ; win_id
    R4_V_MOV_B32_E32     31, 25                     ; win_val
    R4_GLOBAL_STORE_B32  29, 30, 4, 0
    R4_GLOBAL_STORE_B32  29, 31, 6, 0
.m1_pick_nx:
    R4_S_MOV_B32         S_EXEC_LO, 27
    R4_S_ADD_CO_U32      22, 22, R_IMM(1)
    R4_S_CMP_LT_U32      22, R_IMM(10)
    R4_S_CBRANCH_SCC1    .m1_pick_lp

    ; Renormalize top-10 weights: lanes 0..9 divide topk_w[lane] by sum_top10
    R4_S_WAIT_STORECNT   0
    R4_V_CMP_GT_U32_E32  R_IMM(10), 1
    R4_S_AND_SAVEEXEC_B32 27, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_V_RCP_F32_E32     26, R_VSRC(26)             ; 1 / sum_top10
    R4_V_LSHLREV_B32_E32 29, R_IMM(2), 1
    R4_GLOBAL_LOAD_B32   30, 29, 6, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_E32     30, R_VSRC(30), 26
    R4_GLOBAL_STORE_B32  29, 30, 6, 0
    R4_S_BRANCH          .done

; ============================================================================
; mode 2: swiglu_inplace (block=256, grid=ceil(B*N/256)*256)
;   out[i] = silu(gate[i]) * up[i]
; ============================================================================
.mode2_swiglu:
    R4_S_MUL_I32         20, 14, 15                 ; total = B * N
    R4_S_LSHL_B32        21, 2, R_IMM(8)
    R4_V_ADD_NC_U32_E32  2, 21, 0                   ; idx
    R4_V_CMP_GT_U32_E32  20, 2
    R4_S_AND_SAVEEXEC_B32 22, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 2
    R4_GLOBAL_LOAD_B32   4, 3, 6, 0                 ; gate
    R4_GLOBAL_LOAD_B32   5, 3, 8, 0                 ; up
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_LIT     6, 0xBFB8AA3B, 4
    R4_V_EXP_F32_E32     6, R_VSRC(6)
    R4_V_ADD_F32_E32     6, R_F1, 6
    R4_V_RCP_F32_E32     6, R_VSRC(6)
    R4_V_MUL_F32_E32     4, R_VSRC(4), 6            ; silu(gate)
    R4_V_MUL_F32_E32     4, R_VSRC(4), 5            ; * up
    R4_GLOBAL_STORE_B32  3, 4, 4, 0
    R4_S_BRANCH          .done

; ============================================================================
; mode 3: moe_shared_tail (block=256, grid=B*10*256)
;   out[b, col] = routed_sum[b, col] + sigmoid(sh_gate_logit[b]) * sh_down[b, col]
;   If param0 (s17) > 0: routed_in is f32[B, param0, 2560] and we sum over param0 slots
; ============================================================================
.mode3_shared_tail:
    R4_S_MOV_B32_LIT     22, 0xCCCCCCCD
    R4_S_MUL_HI_U32      20, 2, 22
    R4_S_LSHR_B32        20, 20, R_IMM(3)           ; b = tgid / 10
    R4_S_MUL_I32         21, 20, R_IMM(10)
    R4_S_SUB_CO_U32      21, 2, 21                  ; blk (0..9)
    R4_S_LSHL_B32        22, 21, R_IMM(8)
    R4_V_ADD_NC_U32_E32  2, 22, 0                   ; col (0..2559)
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 2             ; col * 4

    ; Load sh_gate_logit[b] -> sigmoid -> v6
    R4_S_LSHL_B32        23, 20, R_IMM(2)
    R4_S_ADD_CO_U32      10, 10, 23
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_LOAD_B32        24, 10, 0
    R4_S_WAIT_KMCNT      0
    R4_V_MOV_B32_E32     6, 24
    R4_V_MUL_F32_LIT     6, 0xBFB8AA3B, 6
    R4_V_EXP_F32_E32     6, R_VSRC(6)
    R4_V_ADD_F32_E32     6, R_F1, 6
    R4_V_RCP_F32_E32     6, R_VSRC(6)               ; v6 = sigmoid(sh_gate_logit[b])

    ; Load sh_down[b, col]
    R4_S_MOV_B32_LIT     25, 10240
    R4_S_MUL_I32         26, 20, 25
    R4_S_MUL_HI_U32      27, 20, 25
    R4_S_ADD_CO_U32      8, 8, 26
    R4_S_ADD_CO_CI_U32   9, 9, 27                   ; sh_down[b]
    R4_S_ADD_CO_U32      4, 4, 26
    R4_S_ADD_CO_CI_U32   5, 5, 27                   ; out[b]
    R4_GLOBAL_LOAD_B32   5, 3, 8, 0                 ; sh_down[b, col]
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_E32     5, R_VSRC(5), 6            ; acc = sigmoid * sh_down

    R4_S_CMP_EQ_U32      17, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m3_multi_slot
    ; Single pre-reduced routed_in[b, col]
    R4_S_ADD_CO_U32      6, 6, 26
    R4_S_ADD_CO_CI_U32   7, 7, 27
    R4_GLOBAL_LOAD_B32   4, 3, 6, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     5, R_VSRC(5), 4
    R4_GLOBAL_STORE_B32  3, 5, 4, 0
    R4_S_BRANCH          .done

.m3_multi_slot:
    ; Sum param0 slots from routed_in[b, 0..param0-1, col]
    R4_S_MUL_I32         28, 20, 17                 ; b * param0
    R4_S_MUL_I32         26, 28, 25
    R4_S_MUL_HI_U32      27, 28, 25
    R4_S_ADD_CO_U32      6, 6, 26
    R4_S_ADD_CO_CI_U32   7, 7, 27
    R4_S_MOV_B32         29, 17
.m3_slot_lp:
    R4_GLOBAL_LOAD_B32   4, 3, 6, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     5, R_VSRC(5), 4
    R4_S_ADD_CO_U32      6, 6, 25
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_SUB_CO_U32      29, 29, R_IMM(1)
    R4_S_CMP_EQ_U32      29, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m3_slot_lp
    R4_GLOBAL_STORE_B32  3, 5, 4, 0
    R4_S_BRANCH          .done

; ============================================================================
; mode 4: argmax_f32 (block=256, grid=256, lds=2048)
;   Exact argmax over logits[0..N-1] -> out_id (p0), out_val (p1)
; ============================================================================
.mode4_argmax:
    R4_V_MOV_B32_LIT     4, 0xFF800000              ; best_val = -inf
    R4_V_MOV_B32_E32     5, R_IMM(0)                ; best_id = 0
    R4_V_MOV_B32_E32     2, R_VSRC(0)               ; idx = tid
    R4_S_MOV_B32_LIT     20, 256
.m4_scan:
    R4_V_CMP_GT_U32_E32  15, 2
    R4_S_AND_SAVEEXEC_B32 21, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m4_scan_done
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 2
    R4_GLOBAL_LOAD_B32   6, 3, 8, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_CMP_LT_F32_E32  R_VSRC(4), 6
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), 6
    R4_V_CNDMASK_B32_E32 5, R_VSRC(5), 2
    R4_S_MOV_B32         S_EXEC_LO, 21
    R4_V_ADD_NC_U32_E32  2, 20, 2
    R4_V_CMP_GT_U32_E32  15, 2
    R4_S_CBRANCH_VCCNZ   .m4_scan
.m4_scan_done:
    R4_S_MOV_B32         S_EXEC_LO, 21

    ; LDS tree reduction (256 -> 1): vals at +0x000, ids at +0x400
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0
    R4_DS_STORE_B32      2, 4, 0
    R4_DS_STORE_B32      2, 5, 0x400
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_S_MOV_B32_LIT     22, 128
.m4_red:
    R4_V_CMP_GT_U32_E32  22, 0
    R4_S_AND_SAVEEXEC_B32 21, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m4_rskip
    R4_V_ADD_NC_U32_E32  3, 22, 0
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 3
    R4_DS_LOAD_B32       6, 3, 0
    R4_DS_LOAD_B32       7, 3, 0x400
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_LT_F32_E32  R_VSRC(4), 6
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), 6
    R4_V_CNDMASK_B32_E32 5, R_VSRC(5), 7
    R4_DS_STORE_B32      2, 4, 0
    R4_DS_STORE_B32      2, 5, 0x400
    R4_S_WAIT_DSCNT      0
.m4_rskip:
    R4_S_MOV_B32         S_EXEC_LO, 21
    R4_S_BARRIER
    R4_S_LSHR_B32        22, 22, R_IMM(1)
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m4_red

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 21, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_GLOBAL_STORE_B32  3, 5, 4, 0                 ; out_id
    R4_GLOBAL_STORE_B32  3, 4, 6, 0                 ; out_val

.done:
    R4_S_ENDPGM
