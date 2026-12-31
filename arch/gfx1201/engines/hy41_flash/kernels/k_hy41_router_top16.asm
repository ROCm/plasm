; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; k_hy41_router_top16.asm - Hy4.1-Flash MoE sigmoid router top-16 over E=512.
; Computes:
;   s[e] = sigmoid(logits[t, e])
;   choice[e] = s[e] + bias[e]
;   picks[t, 0..15] = top-16 indices of choice (tie-break: smaller index)
;   w[t, k] = (s[picks[k]] / (sum_j s[picks[j]] + 1e-20)) * scale (3.998)
;
; Kernarg (64 B):
;   +0x00: u64 topk_ids_out ([B, 16] u32)
;   +0x08: u64 topk_w_out   ([B, 16] f32)
;   +0x10: u64 logits_in    ([B, 512] f32)
;   +0x18: u64 bias_in      ([512] f32)
;   +0x20: u32 B
;   +0x24: u32 scale_f32    (default 0x407FDF3B = 3.998f)
;   +0x28: u64 reserved
;
; Launch: block_x = 32 (1 Wave32), grid_x = B * 32, lds_bytes = 0
;   Each of 32 lanes owns 16 experts (e = lane + 32*j, j=0..15) in VGPRs.
;   Zero LDS, zero barriers, deterministic tie-breaking via lane-0 canonical
;   broadcast (R4_ROUTER_BROADCAST_MASK_WINNER).
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "hy41_gpu_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 0, 56, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = token t
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=ids, s[6:7]=w, s[8:9]=logits, s[10:11]=bias
    R4_S_LOAD_B64        12, 0, 32                  ; s12=B, s13=scale_f32
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 12
    R4_S_CBRANCH_SCC0    .exit

    ; Advance logits by t * 2048 (512 * 4), ids & w by t * 64 (16 * 4)
    R4_S_LSHL_B32        14, 2, R_IMM(11)
    R4_S_LSHR_B32        15, 2, R_IMM(21)
    R4_S_ADD_CO_U32      8, 8, 14
    R4_S_ADD_CO_CI_U32   9, 9, 15

    R4_S_LSHL_B32        14, 2, R_IMM(6)
    R4_S_LSHR_B32        15, 2, R_IMM(26)
    R4_S_ADD_CO_U32      4, 4, 14
    R4_S_ADD_CO_CI_U32   5, 5, 15
    R4_S_ADD_CO_U32      6, 6, 14
    R4_S_ADD_CO_CI_U32   7, 7, 15

    ; v0 = lane (0..31). Load 16 logits & biases -> v[16:31] = s, v[32:47] = choice
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; v1 = lane * 4
%assign _j 0
%rep 16
    R4_GLOBAL_LOAD_B32   (16 + _j), 1, 8,  (_j * 128)
    R4_GLOBAL_LOAD_B32   (32 + _j), 1, 10, (_j * 128)
%assign _j (_j + 1)
%endrep
    R4_S_WAIT_LOADCNT    0

%assign _j 0
%rep 16
    HY41_SIGMOID_F32     (16 + _j), (16 + _j), 2    ; s[j]
    R4_V_ADD_F32_E32     (32 + _j), R_VSRC(16 + _j), (32 + _j) ; choice[j] = s[j] + bias[j]
%assign _j (_j + 1)
%endrep

    R4_V_MOV_B32_LIT     14, HY41_NEG_INF           ; v14 = -inf
    R4_V_MOV_B32_E32     15, R_IMM(0)               ; v15 = sum_s (lane 0)
    R4_S_MOV_B32         16, R_IMM(0)               ; s16 = pick k = 0..15

.pick_lp:
    ; Local max over 16 slots per lane -> v2=best_c, v3=best_id, v4=best_s
    R4_V_MOV_B32_E32     2, R_VSRC(32)
    R4_V_MOV_B32_E32     3, R_VSRC(0)
    R4_V_MOV_B32_E32     4, R_VSRC(16)
%assign _j 1
%rep 15
    R4_V_CMP_GT_F32_E32  R_VSRC(32 + _j), 2         ; choice[_j] > best_c?
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), (32 + _j)
    R4_V_ADD_NC_U32_LIT  5, (_j * 32), 0
    R4_V_CNDMASK_B32_E32 3, R_VSRC(3), 5
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), (16 + _j)
%assign _j (_j + 1)
%endrep

    ; Wave32 XOR reduction (xor 16, 8, 4, 2, 1) with deterministic tie-break (smaller ID wins.)
%assign _xo 16
%rep 5
    R4_V_XOR_B32_E32     5, R_IMM(_xo), 0
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 5             ; peer_lane * 4
    R4_DS_BPERMUTE_B32   6, 5, 2                    ; peer choice
    R4_DS_BPERMUTE_B32   7, 5, 3                    ; peer id
    R4_DS_BPERMUTE_B32   8, 5, 4                    ; peer s
    R4_S_WAIT_DSCNT      0
    ; peer wins if (peer_c > cur_c) || (peer_c == cur_c && peer_id < cur_id)
    R4_V_CMP_GT_F32_E32  R_VSRC(6), 2               ; vcc = (peer_c > cur_c)
    R4_S_MOV_B32         20, S_VCC_LO
    R4_V_CMP_EQ_F32_E32  R_VSRC(6), 2               ; vcc = (peer_c == cur_c)
    R4_S_MOV_B32         21, S_VCC_LO
    R4_V_CMP_LT_U32_E32  R_VSRC(7), 3               ; vcc = (peer_id < cur_id)
    R4_S_AND_B32         21, 21, S_VCC_LO
    R4_S_OR_B32          S_VCC_LO, 20, 21
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), 6
    R4_V_CNDMASK_B32_E32 3, R_VSRC(3), 7
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), 8
%assign _xo (_xo / 2)
%endrep

    ; Broadcast lane-0 canonical winner (s18=win_id, s19=win_s) and mask that slot to -inf
    R4_ROUTER_BROADCAST_MASK_WINNER 3, 4, 18, 19, 0, 5, 32, 16, 14

    ; Lane k stores its own picked id & s in v12 (id) and v13 (s) for final normalize.
    R4_V_CMP_EQ_U32_E32  16, 0                      ; lane == k
    R4_V_CNDMASK_B32_E32 12, R_VSRC(12), 3
    R4_V_CNDMASK_B32_E32 13, R_VSRC(13), 4
    R4_V_ADD_F32_E32     15, 19, 15                 ; v15 += win_s (uniform)

    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_CMP_LT_U32      16, R_IMM(16)
    R4_S_CBRANCH_SCC1    .pick_lp

    ; Lanes 0..15 write topk_ids[t, k] and normalized topk_w[t, k] = (s / (sum_s + 1e-20)) * scale
    R4_V_CMP_GT_U32_E32  R_IMM(16), 0               ; lane < 16
    R4_S_AND_SAVEEXEC_B32 22, S_VCC_LO
    R4_V_ADD_F32_LIT     15, HY41_ROUTE_EPS_F32, 15
    HY41_RCP_NR_F32      5, 15, 6
    R4_V_MUL_F32_E32     5, 13, 5                   ; scale / (sum_s + 1e-20)
    R4_V_MUL_F32_E32     13, R_VSRC(13), 5          ; w[k]
    R4_GLOBAL_STORE_B32  1, 12, 4, 0
    R4_GLOBAL_STORE_B32  1, 13, 6, 0
    R4_S_MOV_B32         S_EXEC_LO, 22

.exit:
    R4_S_ENDPGM
