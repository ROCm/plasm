; ============================================================================
; serving/kernels/k_cb_gqa_splitkv_merge_bf16.asm
; Parallel-Burst FlashDecoding LSE Merge + Per-Head RMSNorm + Sigmoid Gate + RNE BF16
; Pairs with k_cb_gqa_mixed_splitkv_{bf16,fp8}.asm (1 Wave32 = 1 (tok, qh), 64 dims!)
;
; 16-way parallel O_part & (m,l) bursts eliminate serial per-split WAIT_LOADCNT stalls:
; - n_splits == 1: single-load direct norm + gate
; - 2 <= n_splits <= 16: 1 scalar burst + 1 vector burst for ALL splits + attn_gate!
; - 17 <= n_splits <= 64: 16-way parallel scalar & vector bursts (4 bursts @ 64 splits!)
; Zero LDS, zero barriers, 48 VGPRs!
;
; Kernarg (48B):
; +0x00: u64 out_bf16 (bf16[M, q_heads_pg, 64])
; +0x08: u64 O_part (f32[n_splits, M, q_heads_pg, 64])
; +0x10: u64 ml_part (f32[n_splits, M, q_heads_pg, 2])
; +0x18: u64 attn_gate (f32[M, q_heads_pg, 64])
; +0x20: u32 total_heads (M * q_heads_pg)
; +0x24: u32 n_splits (1..64)
; +0x28: u64 _pad
;
; Launch: block_x = 32, grid_x = (M * q_heads_pg) * 32, lds_bytes = 0, vgprs = 48
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 48, 0, 48, 0, 0x80, kernel_end
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = h (0 .. total_heads-1)
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out, s[6:7]=O_part, s[8:9]=ml_part, s[10:11]=gate
    R4_S_LOAD_B64        12, 0, 32                  ; s12=total_heads, s13=n_splits
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 12
    R4_S_CBRANCH_SCC1    .in_bounds
    R4_S_ENDPGM
.in_bounds:

    ; Strides per split:
    ; s14 = o_split_stride = total_heads * 256 (bytes)
    ; s15 = ml_split_stride = total_heads * 8 (bytes)
    R4_S_LSHL_B32        14, 12, R_IMM(8)
    R4_S_LSHL_B32        15, 12, R_IMM(3)

    ; Advance base pointers to head h:
    R4_S_LSHL_B32        16, 2, R_IMM(7)            ; h * 128 (BF16)
    R4_S_ADD_CO_U32      4, 4, 16
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    R4_S_LSHL_B32        16, 2, R_IMM(8)            ; h * 256 (F32)
    R4_S_ADD_CO_U32      6, 6, 16
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 16
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)

    R4_S_LSHL_B32        16, 2, R_IMM(3)            ; h * 8 (ml pair)
    R4_S_ADD_CO_U32      8, 8, 16
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    ; Precompute lane offsets
    R4_V_LSHLREV_B32_E32 1, R_IMM(3), 0             ; v1 = lane * 8 (F32 B64 off)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0             ; v2 = lane * 4 (BF16 B32 off)

    ; Preload attn_gate immediately so it hides behind split-KV loads!
    R4_GLOBAL_LOAD_B64   8, 1, 10, 0                ; v[8:9] = attn_gate

    ; Fast path: n_splits == 1
    R4_S_CMP_EQ_U32      13, R_IMM(1)
    R4_S_CBRANCH_SCC0    .multi_split
    R4_GLOBAL_LOAD_B64   4, 1, 6, 0                 ; v[4:5] = O_part[0, h]
    R4_S_LOAD_B64        22, 8, 0                   ; s22 = m_0, s23 = l_0
    R4_S_WAIT_KMCNT      0
    R4_V_MOV_B32_E32     7, 23                      ; v7 = l_tot = l_0
    R4_S_WAIT_LOADCNT    0
    R4_S_BRANCH          .do_norm

.multi_split:
    R4_V_MOV_B32_LIT     3, 0xFF800000              ; v3 = m_max = -inf
    R4_S_MOV_B32         18, 8                      ; s[18:19] = cur_ml_ptr
    R4_S_MOV_B32         19, 9
    R4_S_MOV_B32         20, R_IMM(0)               ; s20 = s

    ; Fast path for 2 <= n_splits <= 16:
    ; 1 scalar burst into s[32..63] + 1 parallel vector burst into v[16..47]!
    R4_S_CMP_GE_U32      13, R_IMM(17)
    R4_S_CBRANCH_SCC1    .p1_lp16

    ; Issue all n_splits (2..16) scalar loads in ONE burst
    R4_S_LOAD_B64        32, 18, 0
    R4_S_ADD_CO_U32      18, 18, 15
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_S_LOAD_B64        34, 18, 0
    %assign _k 2
    %rep 14
    R4_S_CMP_LT_U32      R_IMM(_k), 13
    R4_S_CBRANCH_SCC0    .sm_ld_done
    R4_S_ADD_CO_U32      18, 18, 15
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_S_LOAD_B64        (32 + _k * 2), 18, 0
    %assign _k _k + 1
    %endrep
.sm_ld_done:
    R4_S_WAIT_KMCNT      0

    ; Pass 1 purely from cached SGPRs s[32..63]
    R4_V_MOV_B32_E32     12, 32
    R4_V_MAX_NUM_F32_E32 3, R_VSRC(3), 12
    R4_V_MOV_B32_E32     12, 34
    R4_V_MAX_NUM_F32_E32 3, R_VSRC(3), 12
    %assign _k 2
    %rep 14
    R4_S_CMP_LT_U32      R_IMM(_k), 13
    R4_S_CBRANCH_SCC0    .sm_p1_done
    R4_V_MOV_B32_E32     12, (32 + _k * 2)
    R4_V_MAX_NUM_F32_E32 3, R_VSRC(3), 12
    %assign _k _k + 1
    %endrep
.sm_p1_done:

    ; Pass 2A: Issue ALL non-empty O_part[k] B64 loads IN PARALLEL into v[16 + 2k : 17 + 2k]!
    R4_S_MOV_B32         16, 6                      ; s[16:17] = cur_o_ptr
    R4_S_MOV_B32         17, 7
    %assign _k 0
    %rep 16
    %if _k >= 2
    R4_S_CMP_LT_U32      R_IMM(_k), 13
    R4_S_CBRANCH_SCC0    .sm_iss_done
    %endif
    R4_S_CMP_EQ_U32      (33 + _k * 2), R_IMM(0)
    R4_S_CBRANCH_SCC1    .sm_iss_nxt_%[_k]
    R4_GLOBAL_LOAD_B64   (16 + _k * 2), 1, 16, 0
.sm_iss_nxt_%[_k]:
    %if _k < 15
    R4_S_ADD_CO_U32      16, 16, 14
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    %endif
    %assign _k _k + 1
    %endrep
.sm_iss_done:

    ; Single wait for ALL O_part loads (and attn_gate!)
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_S_WAIT_LOADCNT    0

    ; Pass 2B: Pure register accumulation in exact order k = 0..n_splits-1
    %assign _k 0
    %rep 16
    %if _k >= 2
    R4_S_CMP_LT_U32      R_IMM(_k), 13
    R4_S_CBRANCH_SCC0    .do_norm
    %endif
    R4_S_CMP_EQ_U32      (33 + _k * 2), R_IMM(0)
    R4_S_CBRANCH_SCC1    .sm_acc_nxt_%[_k]
    R4_V_SUB_F32_E32     12, (32 + _k * 2), 3
    R4_V_EXP_F32_E32     12, R_VSRC(12)
    R4_V_FMAC_F32_E32    7, (33 + _k * 2), 12
    R4_V_FMAC_F32_E32    4, R_VSRC(12), (16 + _k * 2)
    R4_V_FMAC_F32_E32    5, R_VSRC(12), (17 + _k * 2)
.sm_acc_nxt_%[_k]:
    %assign _k _k + 1
    %endrep
    R4_S_BRANCH          .do_norm

    ; ========================================================================
    ; Large n_splits (17..64): 16-way parallel scalar & vector bursts!
    ; ========================================================================
.p1_lp16:
    R4_S_ADD_CO_U32      21, 20, R_IMM(16)
    R4_S_CMP_LT_U32      13, 21                     ; s + 16 > n_splits?
    R4_S_CBRANCH_SCC1    .p1_lp1
    %assign _k 0
    %rep 16
    R4_S_LOAD_B64        (32 + _k * 2), 18, 0
    R4_S_ADD_CO_U32      18, 18, 15
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    %assign _k _k + 1
    %endrep
    R4_S_WAIT_KMCNT      0
    %assign _k 0
    %rep 16
    R4_V_MOV_B32_E32     12, (32 + _k * 2)
    R4_V_MAX_NUM_F32_E32 3, R_VSRC(3), 12
    %assign _k _k + 1
    %endrep
    R4_S_ADD_CO_U32      20, 20, R_IMM(16)
    R4_S_BRANCH          .p1_lp16

.p1_lp1:
    R4_S_CMP_LT_U32      20, 13
    R4_S_CBRANCH_SCC0    .p1_done
    R4_S_LOAD_B64        22, 18, 0
    R4_S_WAIT_KMCNT      0
    R4_V_MOV_B32_E32     12, 22
    R4_V_MAX_NUM_F32_E32 3, R_VSRC(3), 12
    R4_S_ADD_CO_U32      18, 18, 15
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_S_ADD_CO_U32      20, 20, R_IMM(1)
    R4_S_BRANCH          .p1_lp1
.p1_done:

    ; Pass 2 (large n_splits): 16-way parallel O_part loads per burst!
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)
    R4_S_MOV_B32         16, 6                      ; s[16:17] = cur_o_ptr
    R4_S_MOV_B32         17, 7
    R4_S_MOV_B32         18, 8                      ; s[18:19] = cur_ml_ptr
    R4_S_MOV_B32         19, 9
    R4_S_MOV_B32         20, R_IMM(0)
.p2_lp16:
    R4_S_ADD_CO_U32      21, 20, R_IMM(16)
    R4_S_CMP_LT_U32      13, 21
    R4_S_CBRANCH_SCC1    .p2_lp
    %assign _k 0
    %rep 16
    R4_S_LOAD_B64        (32 + _k * 2), 18, 0
    R4_S_ADD_CO_U32      18, 18, 15
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    %assign _k _k + 1
    %endrep
    R4_S_WAIT_KMCNT      0

    ; Issue all non-empty O_part loads in this 16-split block IN PARALLEL!
    %assign _k 0
    %rep 16
    R4_S_CMP_EQ_U32      (33 + _k * 2), R_IMM(0)
    R4_S_CBRANCH_SCC1    .p2b_iss_%[_k]
    R4_GLOBAL_LOAD_B64   (16 + _k * 2), 1, 16, 0
.p2b_iss_%[_k]:
    R4_S_ADD_CO_U32      16, 16, 14
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    %assign _k _k + 1
    %endrep
    R4_S_WAIT_LOADCNT    0

    ; Accumulate all 16 splits in registers!
    %assign _k 0
    %rep 16
    R4_S_CMP_EQ_U32      (33 + _k * 2), R_IMM(0)
    R4_S_CBRANCH_SCC1    .p2b_acc_%[_k]
    R4_V_SUB_F32_E32     12, (32 + _k * 2), 3
    R4_V_EXP_F32_E32     12, R_VSRC(12)
    R4_V_FMAC_F32_E32    7, (33 + _k * 2), 12
    R4_V_FMAC_F32_E32    4, R_VSRC(12), (16 + _k * 2)
    R4_V_FMAC_F32_E32    5, R_VSRC(12), (17 + _k * 2)
.p2b_acc_%[_k]:
    %assign _k _k + 1
    %endrep
    R4_S_ADD_CO_U32      20, 20, R_IMM(16)
    R4_S_BRANCH          .p2_lp16

.p2_lp:
    R4_S_CMP_LT_U32      20, 13
    R4_S_CBRANCH_SCC0    .do_norm
    R4_S_LOAD_B64        22, 18, 0
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_EQ_U32      23, R_IMM(0)
    R4_S_CBRANCH_SCC1    .p2_next
    R4_GLOBAL_LOAD_B64   10, 1, 16, 0
    R4_V_SUB_F32_E32     12, 22, 3
    R4_V_EXP_F32_E32     12, R_VSRC(12)
    R4_V_FMAC_F32_E32    7, 23, 12
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    4, R_VSRC(12), 10
    R4_V_FMAC_F32_E32    5, R_VSRC(12), 11
.p2_next:
    R4_S_ADD_CO_U32      16, 16, 14
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_S_ADD_CO_U32      18, 18, 15
    R4_S_ADD_CO_CI_U32   19, 19, R_IMM(0)
    R4_S_ADD_CO_U32      20, 20, R_IMM(1)
    R4_S_BRANCH          .p2_lp

.do_norm:
    ; Normalize O by 1 / l_tot
    R4_V_RCP_F32_E32     7, R_VSRC(7)
    R4_V_MUL_F32_E32     4, R_VSRC(4), 7
    R4_V_MUL_F32_E32     5, R_VSRC(5), 7

    ; Per-head RMSNorm (dim=64, eps=1e-5)
    R4_V_MUL_F32_E32     12, R_VSRC(4), 4
    R4_V_FMAC_F32_E32    12, R_VSRC(5), 5
    R4_WAVE32_SUM_F32    12, 13
    R4_V_READFIRSTLANE_B32 24, 12
    R4_V_MOV_B32_E32     12, 24
    R4_V_MUL_F32_LIT     12, 0x3C800000, 12         ; / 64.0f
    R4_V_ADD_F32_LIT     12, 0x3727C5AC, 12         ; + 1e-5f
    R4_V_RSQ_F32_E32     12, R_VSRC(12)
    R4_V_MUL_F32_E32     4, R_VSRC(4), 12
    R4_V_MUL_F32_E32     5, R_VSRC(5), 12

    ; Sigmoid(attn_gate) multiplication (v[8:9] already loaded in Pass 1/2!)
    R4_S_MOV_B32_LIT     25, 0xBFB8AA3B             ; -log2(e)
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_E32     8, 25, 8
    R4_V_EXP_F32_E32     8, R_VSRC(8)
    R4_V_ADD_F32_E32     8, R_F1, 8
    R4_V_RCP_F32_E32     8, R_VSRC(8)
    R4_V_MUL_F32_E32     4, R_VSRC(4), 8

    R4_V_MUL_F32_E32     9, 25, 9
    R4_V_EXP_F32_E32     9, R_VSRC(9)
    R4_V_ADD_F32_E32     9, R_F1, 9
    R4_V_RCP_F32_E32     9, R_VSRC(9)
    R4_V_MUL_F32_E32     5, R_VSRC(5), 9

    ; RNE BF16 pack -> out_bf16
    R4_S_MOV_B32_LIT     26, 0x00007FFF
    R4_S_MOV_B32_LIT     28, 0x07060302
    R4_V_LSHRREV_B32_E32 14, R_IMM(16), 4
    R4_V_AND_B32_E32     14, R_IMM(1), 14
    R4_V_ADD_NC_U32_E32  4, 26, 4
    R4_V_ADD_NC_U32_E32  4, R_VSRC(14), 4

    R4_V_LSHRREV_B32_E32 15, R_IMM(16), 5
    R4_V_AND_B32_E32     15, R_IMM(1), 15
    R4_V_ADD_NC_U32_E32  5, 26, 5
    R4_V_ADD_NC_U32_E32  5, R_VSRC(15), 5

    R4_V_PERM_B32        4, R_VSRC(5), R_VSRC(4), 28
    R4_GLOBAL_STORE_B32  2, 4, 4, 0
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
kernel_end:
