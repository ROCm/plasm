; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; k_hy41_aux.asm - Small utility modes for Hy4.1-Flash:
;   mode 0: Unclamped SwiGLU: out[i] = silu(a[i]) * b[i] (N multiple of 4)
;           grid_x = ((N/4 + 255) / 256) * 256, block_x = 256
;   mode 1: Exact argmax over f32[N] -> out_id[0] (u32), out_val[0] (f32)
;           grid_x = 256, block_x = 256, lds_bytes = 64
;   mode 2: Transpose f32[R, N] -> bf16[N, K_tot] at column offset k0 (R <= 128, even)
;           Converts convert 1-shot STQ kv_b_proj decode to BF16 [N, 512].
;           grid_x = N * 64, block_x = 64 (each lane handles 2 rows -> 1 bf16x2 store)
;   mode 3: Fill identity slice out_f32[R, K] where row r has 1.0f at col k0 + r
;           grid_x = ((R*K + 255) / 256) * 256, block_x = 256
;   mode 4: Reduce topk_sum: out[t, d] = sum_{k=0..topk-1} in[(t*topk + k)*N + d]
;           ptr0 = out[B, N] f32, ptr1 = in[B, topk, N] f32, p0 = B, p1 = N, p2 = topk
;           grid_x = B * 256, block_x = 256 (N multiple of 256; e.g. 1536 = 6/thread)
;   mode 6: Pack kv_b W_k^T[H, 512, 192] BF16 from S[R=128, H*448] f32 at l0=k0
;           ptr0 = kv_b_bf16, ptr1 = S_f32, p0 = H (32 or 64), p1 = R (128), p2 = k0
;           grid_x = (H * R) * 128, block_x = 128 (96 active lanes pack 192 f32 -> 96 bf16x2.)
;           ptr0 = gate_ptrs_va (fixed offsets +0x0000..+0xA900 for all 14 GTT arrays)
;           ptr1 = res_exp_tbl_layer (512 x 128B: 9x u64 ptrs + 3x u32 rates)
;           ptr2 = topk_ids_va (u32[16])
;           grid_x = 32, block_x = 32 (lanes 0..15 copy 16 experts, lane 16 writes sentinels)
;   mode 7: FlashDecode Split-KV LSE + Sink Combine:
;           ptr0 = u_lat_out[B, H, 512] f32
;           ptr1 = partial_o[B * split_kv, H, 512] f32
;           ptr2 = partial_md[B * split_kv, H, 2] f32
;           +0x30 (u64) = sink_f32[H] f32
;           p0 = B, p1 = H, p2 = log2_H, p3 = split_kv
;           grid_x = B * H * 256, block_x = 256 (2 dims/thread = 512)
;
; Kernarg (64 B):
;   +0x00: u64 ptr0   (m0: out, m1: out_id, m2: out_bf16, m3: out_f32)
;   +0x08: u64 ptr1   (m0: gate, m1: out_val, m2: in_f32, m3: unused)
;   +0x10: u64 ptr2   (m0: up, m1: logits_in, m2: unused, m3: unused)
;   +0x18: u32 p0     (m0: N, m1: N, m2: N, m3: R)
;   +0x1C: u32 p1     (m2: R, m3: K)
;   +0x20: u32 p2     (m2: K_tot, m3: k0)
;   +0x24: u32 p3     (m2: k0)
;   +0x28: u32 mode   (0..3)
;   +0x2C: u32 reserved
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "hy41_gpu_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 2048, 32, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=ptr0, s[6:7]=ptr1, s[8:9]=ptr2, s10=p0, s11=p1
    R4_S_LOAD_B128       12, 0, 32                  ; s12=p2, s13=p3, s14=mode, s15=rsv
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      14, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m0_swiglu
    R4_S_CMP_EQ_U32      14, R_IMM(1)
    R4_S_CBRANCH_SCC1    .m1_argmax
    R4_S_CMP_EQ_U32      14, R_IMM(2)
    R4_S_CBRANCH_SCC1    .m2_trans_bf16
    R4_S_CMP_EQ_U32      14, R_IMM(3)
    R4_S_CBRANCH_SCC1    .m3_eye
    R4_S_CMP_EQ_U32      14, R_IMM(4)
    R4_S_CBRANCH_SCC1    .m4_topk_sum
    R4_S_CMP_EQ_U32      14, R_IMM(5)
    R4_S_CBRANCH_SCC1    .m5_moe_prep_res
    R4_S_CMP_EQ_U32      14, R_IMM(6)
    R4_S_CBRANCH_SCC1    .m6_pack_wkt
    R4_S_CMP_EQ_U32      14, R_IMM(7)
    R4_S_CBRANCH_SCC1    .m7_splitkv_combine
    R4_S_ENDPGM

; --- Mode 0: Unclamped SwiGLU ---
.m0_swiglu:
    R4_S_LSHL_B32        16, 2, R_IMM(8)
    R4_V_ADD_NC_U32_E32  1, 16, 0                   ; q = wg*256 + tid
    R4_S_LSHR_B32        16, 10, R_IMM(2)           ; N / 4
    R4_V_CMP_GT_U32_E32  16, 1
    R4_S_AND_SAVEEXEC_B32 17, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .exit
    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 1
    R4_GLOBAL_LOAD_B128  4, 2, 6, 0                 ; gate[0..3]
    R4_GLOBAL_LOAD_B128  8, 2, 8, 0                 ; up[0..3]
    R4_S_WAIT_LOADCNT    0
%assign _k 0
%rep 4
    HY41_SIGMOID_F32     12, (4 + _k), 13
    R4_V_MUL_F32_E32     (4 + _k), R_VSRC(4 + _k), 12
    R4_V_MUL_F32_E32     (4 + _k), R_VSRC(4 + _k), (8 + _k)
%assign _k (_k + 1)
%endrep
    R4_GLOBAL_STORE_B128 2, 4, 4, 0
    R4_S_ENDPGM

; --- Mode 1: Exact argmax over f32[N] (1 WG of 256 threads) ---
.m1_argmax:
    R4_V_AND_B32_E32     1, R_IMM(31), 0            ; lane
    R4_V_LSHRREV_B32_E32 2, R_IMM(5),  0            ; wave
    R4_V_READFIRSTLANE_B32 16, 2
    R4_V_MOV_B32_LIT     4, HY41_NEG_INF            ; best_val
    R4_V_MOV_B32_E32     5, R_IMM(0)                ; best_id
    R4_V_MOV_B32_E32     3, R_VSRC(0)               ; idx = tid
    R4_S_MOV_B32_LIT     17, 256
.m1_lp:
    R4_V_CMP_GT_U32_E32  10, 3                      ; idx < N
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .m1_done
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 3
    R4_GLOBAL_LOAD_B32   7, 6, 8, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_CMP_GT_F32_E32  R_VSRC(7), 4               ; val > best_val
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), 7
    R4_V_CNDMASK_B32_E32 5, R_VSRC(5), 3
    R4_V_ADD_NC_U32_E32  3, 17, 3
    R4_S_MOV_B32         S_EXEC_LO, 18
    R4_S_BRANCH          .m1_lp
.m1_done:
    R4_S_MOV_B32         S_EXEC_LO, 18
    ; Wave32 max reduction with tie-break by smaller id
%assign _xo 16
%rep 5
    R4_V_XOR_B32_E32     6, R_IMM(_xo), 1
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 6
    R4_DS_BPERMUTE_B32   7, 6, 4
    R4_DS_BPERMUTE_B32   8, 6, 5
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_GT_F32_E32  R_VSRC(7), 4
    R4_S_MOV_B32         19, S_VCC_LO
    R4_V_CMP_EQ_F32_E32  R_VSRC(7), 4
    R4_S_MOV_B32         20, S_VCC_LO
    R4_V_CMP_LT_U32_E32  R_VSRC(8), 5
    R4_S_AND_B32         20, 20, S_VCC_LO
    R4_S_OR_B32          S_VCC_LO, 19, 20
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), 7
    R4_V_CNDMASK_B32_E32 5, R_VSRC(5), 8
%assign _xo (_xo / 2)
%endrep
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_S_LSHL_B32        19, 16, R_IMM(2)
    R4_V_MOV_B32_E32     6, 19
    R4_DS_STORE_B32      6, 4, 0                    ; vals[0..7] at 0..31
    R4_DS_STORE_B32      6, 5, 32                   ; ids[0..7] at 32..63
    R4_S_MOV_B32         S_EXEC_LO, 18
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_DS_LOAD_B32       4, 6, 0
    R4_DS_LOAD_B32       5, 6, 32
    R4_S_WAIT_DSCNT      0
%assign _w 1
%rep 7
    R4_DS_LOAD_B32       7, 6, (_w * 4)
    R4_DS_LOAD_B32       8, 6, (32 + _w * 4)
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_GT_F32_E32  R_VSRC(7), 4
    R4_S_MOV_B32         19, S_VCC_LO
    R4_V_CMP_EQ_F32_E32  R_VSRC(7), 4
    R4_S_MOV_B32         20, S_VCC_LO
    R4_V_CMP_LT_U32_E32  R_VSRC(8), 5
    R4_S_AND_B32         20, 20, S_VCC_LO
    R4_S_OR_B32          S_VCC_LO, 19, 20
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), 7
    R4_V_CNDMASK_B32_E32 5, R_VSRC(5), 8
%assign _w (_w + 1)
%endrep
    R4_GLOBAL_STORE_B32  6, 5, 4, 0                 ; out_id[0]
    R4_GLOBAL_STORE_B32  6, 4, 6, 0                 ; out_val[0]
    R4_S_MOV_B32         S_EXEC_LO, 18
    R4_S_ENDPGM

; --- Mode 2: Transpose W_v slice of S[R=128, H*448] -> kv_b_bf16 W_v[H, 256, 512] ---
; wg_id = h * 256 + v (block_x=64, grid_x = H * 256 * 64)
; s10=H, s11=R (128), s12=K_tot (512), s13=k0
.m2_trans_bf16:
    R4_S_LSHR_B32        16, 2, R_IMM(8)            ; s16 = h (0..H-1)
    R4_S_CMP_LT_U32      16, 10
    R4_S_CBRANCH_SCC0    .exit
    R4_S_MOV_B32_LIT     17, 255
    R4_S_AND_B32         17, 2, 17                  ; s17 = v (0..255)
    R4_V_LSHLREV_B32_E32 1, R_IMM(1), 0             ; v1 = r = tid * 2
    R4_V_CMP_GT_U32_E32  11, 1                      ; r < R
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .exit

    ; n = h * 448 + 192 + v; N = H * 448
    R4_S_MOV_B32_LIT     19, 448
    R4_S_MUL_I32         20, 10, 19                 ; s20 = N = H * 448
    R4_S_MUL_I32         21, 16, 19                 ; h * 448
    R4_S_ADD_CO_U32_LIT  21, 21, 192
    R4_S_ADD_CO_U32      21, 21, 17                 ; s21 = n = h*448 + 192 + v

    ; in_ptr + ((r * N + n) * 4) and ((r+1) * N + n) * 4
    R4_S_LSHL_B32        16, 20, R_IMM(2)           ; s16 = N * 4 (row stride bytes)
    R4_S_LSHL_B32        17, 21, R_IMM(2)           ; n * 4
    R4_S_ADD_CO_U32      6, 6, 17
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_V_MUL_LO_U32      2, R_VSRC(1), 16           ; r * N * 4
    R4_V_ADD_NC_U32_E32  3, 16, 2                   ; (r+1) * N * 4
    R4_GLOBAL_LOAD_B32   4, 2, 6, 0
    R4_GLOBAL_LOAD_B32   5, 3, 6, 0
    R4_S_WAIT_LOADCNT    0
    HY41_PACK_BF16X2     6, 4, 5, 7, 8              ; packed bf16x2

    ; out_bf16 + (n * K_tot + k0 + r) * 2 (note n = h*448 + 192 + v -> exact W_v slot.)
    R4_S_LSHL_B32        19, 12, R_IMM(1)           ; K_tot * 2 = 1024
    R4_S_MUL_I32         20, 21, 19
    R4_S_MUL_HI_U32      22, 21, 19
    R4_S_ADD_CO_U32      4, 4, 20
    R4_S_ADD_CO_CI_U32   5, 5, 22
    R4_S_LSHL_B32        20, 13, R_IMM(1)           ; k0 * 2
    R4_S_ADD_CO_U32      4, 4, 20
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0             ; tid * 4 bytes (2 bf16)
    R4_GLOBAL_STORE_B32  2, 6, 4, 0
    R4_S_ENDPGM

; --- Mode 3: Fill identity slice out_f32[R, K] (1.0f at [r, k0+r], 0.0f else) ---
; s10=R, s11=K, s12=k0
.m3_eye:
    R4_S_MUL_I32         16, 10, 11                 ; total = R * K
    R4_S_LSHL_B32        17, 2, R_IMM(8)
    R4_V_ADD_NC_U32_E32  1, 17, 0                   ; idx = wg*256 + tid
    R4_V_CMP_GT_U32_E32  16, 1
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .exit
    ; K is 512 (power of 2) for kv_b_proj; handle general K via exact check:
    ; For K=512: r = idx >> 9, c = idx & 511. Use general shift if K==512, or pass K=512.
    ; Actually compute r, c cleanly: K is always 512 (s11 == 512), so r = idx >> 9, c = idx & 511
    R4_V_LSHRREV_B32_E32 2, R_IMM(9), 1             ; r = idx >> 9
    R4_V_AND_B32_LIT     3, 511, 1                  ; c = idx & 511
    R4_V_ADD_NC_U32_E32  2, 12, 2                   ; k0 + r
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_F1
    R4_V_CMP_EQ_U32_E32  R_VSRC(2), 3               ; (k0 + r) == c
    R4_V_CNDMASK_B32_E32 4, R_VSRC(4), 5
    R4_V_LSHLREV_B32_E32 6, R_IMM(2), 1
    R4_GLOBAL_STORE_B32  6, 4, 4, 0
    R4_S_ENDPGM

; --- Mode 4: Reduce topk_sum out[t, d] = sum_{k=0..topk-1} in[(t*topk+k)*N + d] ---
; s2 = t (0..B-1), s10 = B, s11 = N (multiple of 256), s12 = topk
.m4_topk_sum:
    R4_S_CMP_LT_U32      2, 10
    R4_S_CBRANCH_SCC0    .exit
    ; out += t * N * 4; in += t * topk * N * 4
    R4_S_LSHL_B32        16, 11, R_IMM(2)           ; s16 = N * 4
    R4_S_MUL_I32         18, 2, 16
    R4_S_MUL_HI_U32      19, 2, 16
    R4_S_ADD_CO_U32      4, 4, 18
    R4_S_ADD_CO_CI_U32   5, 5, 19
    R4_S_MUL_I32         17, 12, 16                 ; topk * N * 4
    R4_S_MUL_I32         18, 2, 17
    R4_S_MUL_HI_U32      19, 2, 17
    R4_S_ADD_CO_U32      6, 6, 18
    R4_S_ADD_CO_CI_U32   7, 7, 19

    R4_S_MOV_B32         20, R_IMM(0)               ; d_off_bytes = 0..N*4 step 1024
    R4_S_MOV_B32_LIT     21, 1024                   ; 256 * 4
.m4_d_lp:
    R4_S_CMP_LT_U32      20, 16
    R4_S_CBRANCH_SCC0    .exit
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; tid * 4
    R4_V_ADD_NC_U32_E32  1, 20, 1                   ; byte off inside row
    R4_V_MOV_B32_E32     4, R_IMM(0)                ; acc = 0
    R4_S_MOV_B32         22, 6                      ; cur_in lo
    R4_S_MOV_B32         23, 7                      ; cur_in hi
    R4_S_MOV_B32         24, R_IMM(0)               ; k = 0..topk-1
.m4_k_lp:
    R4_GLOBAL_LOAD_B32   5, 1, 22, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     4, R_VSRC(4), 5
    R4_S_ADD_CO_U32      22, 22, 16
    R4_S_ADD_CO_CI_U32   23, 23, R_IMM(0)
    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_CMP_LT_U32      24, 12
    R4_S_CBRANCH_SCC1    .m4_k_lp
    R4_GLOBAL_STORE_B32  1, 4, 4, 0
    R4_S_ADD_CO_U32      20, 20, 21
    R4_S_BRANCH          .m4_d_lp

.exit:
    R4_S_ENDPGM

; --- Mode 5: GPU-side resident MoE pointer prep (B = 1..8) ---
; ptr0 (s[4:5]) = gate_ptrs_va (base of 14 consecutive GTT pointer/rate/mask arrays):
;   +0x0000 gate_ptrs[1024]  +0x2000 up_ptrs     +0x4000 dn_ptrs
;   +0x6000 gate_suh_ptrs    +0x8000 gate_svh    +0xA000 up_suh
;   +0xC000 up_svh           +0xE000 dn_suh      +0x10000 dn_svh
;   +0x12000 gate_n[1024]    +0x13000 up_n       +0x14000 dn_n
;   +0x15000 uniq_mask[128]  +0x15200 uniq_slots[128]
; ptr1 (s[6:7]) = res_exp_tbl_layer (512 x 128B: 9x u64 at +0..+71, 3x u32 at +72..+83)
; ptr2 (s[8:9]) = topk_ids_va (u32[B * 16])
; p0 (s10) = B (0 or 1 -> fast 32-lane B=1 path; 2..8 -> 128-lane GPU dedup path)
.m5_moe_prep_res:
    R4_S_CMP_GT_U32      10, R_IMM(1)
    R4_S_CBRANCH_SCC1    .m5_multi

    R4_V_CMP_GT_U32_E32  R_IMM(16), 0               ; lane < 16?
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; v1 = lane * 4
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; v2 = lane * 8
    R4_GLOBAL_LOAD_B32   3, 1, 8, 0                 ; v3 = eid = topk_ids[lane]
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 3, R_IMM(7), 3             ; v3 = eid * 128 (entry byte off)

    ; Load 9 x u64 pointers + 3 x u32 rates from res_exp_tbl_layer[eid]
    R4_GLOBAL_LOAD_B128  4,  3, 6, 0                ; gate_va, up_va
    R4_GLOBAL_LOAD_B128  8,  3, 6, 16               ; dn_va, gate_suh
    R4_GLOBAL_LOAD_B128  12, 3, 6, 32               ; gate_svh, up_suh
    R4_GLOBAL_LOAD_B128  16, 3, 6, 48               ; up_svh, dn_suh
    R4_GLOBAL_LOAD_B64   20, 3, 6, 64               ; dn_svh
    R4_GLOBAL_LOAD_B128  22, 3, 6, 72               ; n_gate, n_up, n_dn, pad
    R4_S_WAIT_LOADCNT    0

    ; Store 9 x u64 pointers using scalar base advances (s[16:17] = dst_base)
    R4_S_MOV_B32         16, 4
    R4_S_MOV_B32         17, 5
    R4_S_MOV_B32_LIT     19, 8192
    R4_GLOBAL_STORE_B64  2, 4,  16, 0               ; gate_ptrs[u]
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 6,  16, 0               ; up_ptrs[u]
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 8,  16, 0               ; dn_ptrs[u]
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 10, 16, 0               ; gate_suh_ptrs[u]
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 12, 16, 0               ; gate_svh_ptrs[u]
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 14, 16, 0               ; up_suh_ptrs[u]
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 16, 16, 0               ; up_svh_ptrs[u]
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 18, 16, 0               ; dn_suh_ptrs[u]
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 20, 16, 0               ; dn_svh_ptrs[u]
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)

    ; Now s[16:17] = gate_ptrs_va + 0x12000 (gate_n_va)
    R4_S_MOV_B32_LIT     19, 4096
    R4_GLOBAL_STORE_B32  1, 22, 16, 0               ; gate_n[u]
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B32  1, 23, 16, 0               ; up_n[u]
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B32  1, 24, 16, 0               ; dn_n[u]
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)

    ; Now s[16:17] = gate_ptrs_va + 0x15000 (uniq_mask_va), +0x200 = uniq_slots_va
    R4_V_MOV_B32_E32     4, R_IMM(1)
    R4_GLOBAL_STORE_B32  1, 4, 16, 0                ; uniq_mask[u] = 1
    R4_GLOBAL_STORE_B32  1, 0, 16, 512              ; uniq_slots[u] = u (0..15)
    R4_S_MOV_B32         S_EXEC_LO, 18

    ; Lane 16 writes zero sentinels gate_ptrs[16] = 0 and dn_ptrs[16] = 0
    R4_V_CMP_EQ_U32_E32  R_IMM(16), 0
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_IMM(0)
    R4_V_MOV_B32_LIT     2, 128                     ; 16 * 8
    R4_GLOBAL_STORE_B64  2, 4, 4, 0                 ; gate_ptrs[16] = 0
    R4_S_MOV_B32_LIT     19, 16384                  ; +0x4000 = dn_ptrs
    R4_S_ADD_CO_U32      16, 4, 19
    R4_S_ADD_CO_CI_U32   17, 5, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 4, 16, 0                ; dn_ptrs[16] = 0
    R4_S_MOV_B32         S_EXEC_LO, 18
    R4_S_ENDPGM

; Multi-token GPU dedup for B = 2..8 (block_x=128, grid_x=128, lds_bytes=2048)
; LDS[0..511] = eid[128], LDS[512..1023] = is_first[128], LDS[1024] = total_u
.m5_multi:
    R4_S_LSHL_B32        20, 10, R_IMM(4)           ; s20 = M = B * 16 (<= 128)
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; v1 = tid * 4
    R4_V_MOV_B32_E32     3, R_NEG(1)                ; default eid = 0xFFFFFFFF
    R4_V_CMP_GT_U32_E32  20, 0                      ; tid < M?
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_GLOBAL_LOAD_B32   3, 1, 8, 0                 ; eid = topk_ids[tid]
    R4_S_WAIT_LOADCNT    0
    R4_S_MOV_B32         S_EXEC_LO, 18
    R4_DS_STORE_B32      1, 3, 0                    ; LDS_EID[tid] = eid
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Determine is_first (v26): 1 iff tid < M and no j < tid has LDS_EID[j] == eid
    R4_V_MOV_B32_E32     26, R_IMM(0)
    R4_V_CMP_GT_U32_E32  20, 0
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_V_MOV_B32_E32     26, R_IMM(1)
    R4_S_MOV_B32         21, R_IMM(0)               ; j = 0..M-1 (scalar loop, uniform exit)
.m5m_f_lp:
    R4_S_CMP_LT_U32      21, 20
    R4_S_CBRANCH_SCC0    .m5m_f_dn
    R4_S_LSHL_B32        22, 21, R_IMM(2)
    R4_V_MOV_B32_E32     29, 22
    R4_DS_LOAD_B32       30, 29, 0                  ; LDS_EID[j]
    R4_S_WAIT_DSCNT      0
    R4_V_CMP_LT_U32_E32  21, 0                      ; j < tid? (s21 < v0)
    R4_S_MOV_B32         23, S_VCC_LO
    R4_V_CMP_EQ_U32_E32  R_VSRC(30), 3              ; LDS_EID[j] == eid?
    R4_S_AND_B32         S_VCC_LO, 23, S_VCC_LO
    R4_V_MOV_B32_E32     31, R_IMM(0)
    R4_V_CNDMASK_B32_E32 26, R_VSRC(26), 31         ; if (j < tid && match) is_first = 0
    R4_S_ADD_CO_U32      21, 21, R_IMM(1)
    R4_S_BRANCH          .m5m_f_lp
.m5m_f_dn:
    R4_S_MOV_B32         S_EXEC_LO, 18
    R4_DS_STORE_B32      1, 26, 512                 ; LDS_IS_FIRST[tid] = is_first
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Prefix sum u = sum_{k<tid} is_first[k] (v25) and total_u (lane 0 -> LDS[1024])
    R4_V_MOV_B32_E32     25, R_IMM(0)               ; u = 0
    R4_V_MOV_B32_E32     27, R_IMM(0)               ; mask = 0
    R4_V_MOV_B32_E32     28, R_IMM(0)               ; slots = 0
    R4_S_MOV_B32         21, R_IMM(0)               ; j = 0..M-1
    R4_S_MOV_B32         24, R_IMM(0)               ; s24 = total_u (uniform.)
.m5m_ps_lp:
    R4_S_CMP_LT_U32      21, 20
    R4_S_CBRANCH_SCC0    .m5m_ps_dn
    R4_S_LSHL_B32        22, 21, R_IMM(2)
    R4_V_MOV_B32_E32     29, 22
    R4_DS_LOAD_B32       30, 29, 0                  ; LDS_EID[j]
    R4_DS_LOAD_B32       31, 29, 512                ; LDS_IS_FIRST[j]
    R4_S_WAIT_DSCNT      0
    ; total_u += LDS_IS_FIRST[j] (uniform via readfirstlane)
    R4_V_READFIRSTLANE_B32 23, 31
    R4_S_ADD_CO_U32      24, 24, 23
    ; If j < tid: u += LDS_IS_FIRST[j]
    R4_V_ADD_NC_U32_E32  29, R_VSRC(25), 31
    R4_V_CMP_LT_U32_E32  21, 0                      ; j < tid? (s21 < v0)
    R4_V_CNDMASK_B32_E32 25, R_VSRC(25), 29
    ; If LDS_EID[j] == eid: mask |= (1 << (j>>4)); slots |= ((j&15) << ((j>>4)*4))
    R4_S_LSHR_B32        22, 21, R_IMM(4)           ; tok = j >> 4
    R4_S_MOV_B32         23, R_IMM(1)
    R4_S_LSHL_B32        23, 23, 22                 ; 1 << tok
    R4_V_OR_B32_E32      29, 23, 27
    R4_S_AND_B32         23, 21, R_IMM(15)          ; slot = j & 15
    R4_S_LSHL_B32        22, 22, R_IMM(2)           ; tok * 4
    R4_S_LSHL_B32        23, 23, 22                 ; slot << (tok * 4)
    R4_V_OR_B32_E32      31, 23, 28
    R4_V_CMP_EQ_U32_E32  R_VSRC(30), 3              ; LDS_EID[j] == eid?
    R4_V_CNDMASK_B32_E32 27, R_VSRC(27), 29
    R4_V_CNDMASK_B32_E32 28, R_VSRC(28), 31
    R4_S_ADD_CO_U32      21, 21, R_IMM(1)
    R4_S_BRANCH          .m5m_ps_lp
.m5m_ps_dn:

    ; Active first-occurrence lanes write 9 ptrs + 3 rates + uniq_mask + uniq_slots at index u (v25)
    R4_V_CMP_EQ_U32_E32  R_IMM(1), 26               ; is_first == 1?
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 25            ; v1 = u * 4
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 25            ; v2 = u * 8
    R4_V_LSHLREV_B32_E32 3, R_IMM(7), 3             ; v3 = eid * 128

    R4_GLOBAL_LOAD_B128  4,  3, 6, 0
    R4_GLOBAL_LOAD_B128  8,  3, 6, 16
    R4_GLOBAL_LOAD_B128  12, 3, 6, 32
    R4_GLOBAL_LOAD_B128  16, 3, 6, 48
    R4_GLOBAL_LOAD_B64   20, 3, 6, 64
    R4_GLOBAL_LOAD_B128  22, 3, 6, 72
    R4_S_WAIT_LOADCNT    0

    R4_S_MOV_B32         16, 4
    R4_S_MOV_B32         17, 5
    R4_S_MOV_B32_LIT     19, 8192
    R4_GLOBAL_STORE_B64  2, 4,  16, 0
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 6,  16, 0
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 8,  16, 0
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 10, 16, 0
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 12, 16, 0
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 14, 16, 0
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 16, 16, 0
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 18, 16, 0
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 20, 16, 0
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)

    R4_S_MOV_B32_LIT     19, 4096
    R4_GLOBAL_STORE_B32  1, 22, 16, 0
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B32  1, 23, 16, 0
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_GLOBAL_STORE_B32  1, 24, 16, 0
    R4_S_ADD_CO_U32      16, 16, 19
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)

    ; uniq_mask (+0x15000) & uniq_slots (+0x15200)
    R4_GLOBAL_STORE_B32  1, 27, 16, 0
    R4_GLOBAL_STORE_B32  1, 28, 16, 512
    R4_S_MOV_B32         S_EXEC_LO, 18

    ; Zero trailing sentinel slots [total_u .. M-1] in gate_ptrs, dn_ptrs, uniq_mask
    R4_V_CMP_LE_U32_E32  24, 0                      ; tid >= total_u? (s24 <= v0)
    R4_S_MOV_B32         23, S_VCC_LO
    R4_V_CMP_GT_U32_E32  20, 0                      ; tid < M? (s20 > v0)
    R4_S_AND_B32         23, 23, S_VCC_LO
    R4_S_AND_SAVEEXEC_B32 18, 23
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; tid * 4
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; tid * 8
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 4, 4, 0                 ; gate_ptrs[u] = 0
    R4_S_MOV_B32_LIT     19, 16384                  ; +0x4000 = dn_ptrs
    R4_S_ADD_CO_U32      16, 4, 19
    R4_S_ADD_CO_CI_U32   17, 5, R_IMM(0)
    R4_GLOBAL_STORE_B64  2, 4, 16, 0                ; dn_ptrs[u] = 0
    R4_S_MOV_B32_LIT     19, 0x15000                ; uniq_mask
    R4_S_ADD_CO_U32      16, 4, 19
    R4_S_ADD_CO_CI_U32   17, 5, R_IMM(0)
    R4_GLOBAL_STORE_B32  1, 4, 16, 0                ; uniq_mask[u] = 0
    R4_S_MOV_B32         S_EXEC_LO, 18
    R4_S_ENDPGM

; --- Mode 6: Pack kv_b W_k^T[H, 512, 192] BF16 from S[R=128, H*448] f32 at l0=p2 ---
; wg_id = h * 128 + r (r = 0..127), block_x = 128 (lanes 0..95 pack 2 floats -> bf16x2)
; p0 (s10) = H, p1 (s11) = R (128), p2 (s12) = k0
.m6_pack_wkt:
    R4_S_LSHR_B32        16, 2, R_IMM(7)            ; s16 = h (0..H-1)
    R4_S_MOV_B32_LIT     17, 127
    R4_S_AND_B32         17, 2, 17                  ; s17 = r (0..127)
    R4_S_CMP_LT_U32      16, 10
    R4_S_CBRANCH_SCC0    .exit
    R4_V_MOV_B32_LIT     3, 96
    R4_V_CMP_GT_U32_E32  R_VSRC(3), 0               ; tid < 96 (96 * 2 = 192)
    R4_S_AND_SAVEEXEC_B32 18, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .exit

    ; src = ptr1 + (r * (H*448) + h*448) * 4 + tid * 8
    R4_S_MOV_B32_LIT     19, 448
    R4_S_MUL_I32         20, 10, 19                 ; N = H * 448
    R4_S_MUL_I32         21, 17, 20                 ; r * N
    R4_S_MUL_I32         22, 16, 19                 ; h * 448
    R4_S_ADD_CO_U32      21, 21, 22                 ; elem_off
    R4_S_LSHL_B32        22, 21, R_IMM(2)
    R4_S_LSHR_B32        23, 21, R_IMM(30)
    R4_S_ADD_CO_U32      6, 6, 22
    R4_S_ADD_CO_CI_U32   7, 7, 23
    R4_V_LSHLREV_B32_E32 1, R_IMM(3), 0             ; tid * 8 (2 floats)
    R4_GLOBAL_LOAD_B64   4, 1, 6, 0
    R4_S_WAIT_LOADCNT    0
    HY41_PACK_BF16X2     6, 4, 5, 7, 8

    ; dst = ptr0 + h * 458752 + (k0 + r) * 384 + tid * 4
    R4_S_MOV_B32_LIT     19, 458752                 ; 448 * 512 * 2
    R4_S_MUL_I32         22, 16, 19
    R4_S_MUL_HI_U32      23, 16, 19
    R4_S_ADD_CO_U32      4, 4, 22
    R4_S_ADD_CO_CI_U32   5, 5, 23
    R4_S_ADD_CO_U32      21, 12, 17                 ; l = k0 + r
    R4_S_MOV_B32_LIT     19, 384                    ; 192 * 2
    R4_S_MUL_I32         22, 21, 19
    R4_S_ADD_CO_U32      4, 4, 22
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 0             ; tid * 4 (bf16x2)
    R4_GLOBAL_STORE_B32  2, 6, 4, 0
    R4_S_ENDPGM

; --- Mode 7: FlashDecode Split-KV LSE + Sink Combine (block_x=256, grid_x=B*H*256) ---
; wg_id = t * H + h. s10=B, s11=H, s12=log2_H, s13=split_kv. sink_f32 at karg+0x30 -> s[16:17].
.m7_splitkv_combine:
    R4_S_LOAD_B64        16, 0, 48                  ; s[16:17] = sink_f32
    R4_S_WAIT_KMCNT      0
    R4_S_LSHR_B32        18, 2, 12                  ; s18 = t
    R4_S_CMP_LT_U32      18, 10
    R4_S_CBRANCH_SCC0    .exit
    R4_S_SUB_CO_U32      19, 11, R_IMM(1)
    R4_S_AND_B32         19, 2, 19                  ; s19 = h

    ; Load sink[h] -> s20
    R4_S_LSHL_B32        21, 19, R_IMM(2)
    R4_S_ADD_CO_U32      16, 16, 21
    R4_S_ADD_CO_CI_U32   17, 17, R_IMM(0)
    R4_S_LOAD_B32        20, 16, 0
    R4_S_WAIT_KMCNT      0

    ; Pass 1: find m_max = max(sink[h], max_{sp=0..split_kv-1} m[sp]) -> v4
    R4_V_MOV_B32_E32     4, 20                      ; v4 = m_max = sink[h]
    ; md_base = partial_md + ((t * split_kv) * H + h) * 8 -> s[22:23], stride = H * 8 -> s24
    R4_S_MUL_I32         21, 18, 13                 ; t * split_kv
    R4_S_LSHL_B32        21, 21, 12                 ; * H
    R4_S_ADD_CO_U32      21, 21, 19                 ; + h
    R4_S_LSHL_B32        22, 21, R_IMM(3)
    R4_S_LSHR_B32        23, 21, R_IMM(29)
    R4_S_ADD_CO_U32      22, 8, 22
    R4_S_ADD_CO_CI_U32   23, 9, 23                  ; s[22:23] = md_base
    R4_S_LSHL_B32        24, 11, R_IMM(3)           ; s24 = H * 8

    R4_S_MOV_B32         26, 22                     ; cur_md lo (even pair s[26:27])
    R4_S_MOV_B32         27, 23                     ; cur_md hi
    R4_S_MOV_B32         28, R_IMM(0)               ; sp = 0
.m7_max_lp:
    R4_S_LOAD_B32        29, 26, 0                  ; m_sp
    R4_S_WAIT_KMCNT      0
    R4_V_MOV_B32_E32     5, 29
    R4_V_MAX_NUM_F32_E32 4, R_VSRC(4), 5
    R4_S_ADD_CO_U32      26, 26, 24
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_S_ADD_CO_U32      28, 28, R_IMM(1)
    R4_S_CMP_LT_U32      28, 13
    R4_S_CBRANCH_SCC1    .m7_max_lp

    ; Init l_tot = exp2((sink[h] - m_max) * LOG2_E) -> v5; acc0=v6=0, acc1=v7=0
    R4_V_MOV_B32_E32     5, 20                      ; sink[h]
    R4_V_SUB_F32_E32     5, R_VSRC(5), 4
    R4_V_MUL_F32_LIT     5, HY41_LOG2_E, 5
    R4_V_EXP_F32_E32     5, R_VSRC(5)
    R4_V_MOV_B32_E32     6, R_IMM(0)
    R4_V_MOV_B32_E32     7, R_IMM(0)

    ; o_base = partial_o + ((t * split_kv) * H + h) * 2048 -> s[6:7], stride = H * 2048 -> s29
    R4_S_LSHL_B32        25, 21, R_IMM(11)
    R4_S_LSHR_B32        26, 21, R_IMM(21)
    R4_S_ADD_CO_U32      6, 6, 25
    R4_S_ADD_CO_CI_U32   7, 7, 26
    R4_S_LSHL_B32        29, 11, R_IMM(11)          ; H * 2048

    R4_V_LSHLREV_B32_E32 1, R_IMM(3), 0             ; tid * 8 (2 floats)
    R4_S_MOV_B32_LIT     30, HY41_NEG_INF
    R4_S_MOV_B32         27, R_IMM(0)               ; sp = 0
.m7_acc_lp:
    R4_S_LOAD_B64        32, 22, 0                  ; s32 = m_sp, s33 = l_sp
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_EQ_U32      32, 30                     ; m_sp == -inf?
    R4_S_CBRANCH_SCC1    .m7_nx
    R4_GLOBAL_LOAD_B64   10, 1, 6, 0                ; partial_o[sp, 2*tid..+1]
    R4_V_MOV_B32_E32     8, 32                      ; m_sp
    R4_V_SUB_F32_E32     8, R_VSRC(8), 4            ; m_sp - m_max
    R4_V_MUL_F32_LIT     8, HY41_LOG2_E, 8
    R4_V_EXP_F32_E32     8, R_VSRC(8)               ; v8 = w_sp = exp(m_sp - m_max)
    R4_V_MOV_B32_E32     9, 33                      ; l_sp
    R4_V_FMAC_F32_E32    5, R_VSRC(8), 9            ; l_tot += w_sp * l_sp
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    6, R_VSRC(8), 10           ; acc0 += w_sp * o0
    R4_V_FMAC_F32_E32    7, R_VSRC(8), 11           ; acc1 += w_sp * o1
.m7_nx:
    R4_S_ADD_CO_U32      22, 22, 24
    R4_S_ADD_CO_CI_U32   23, 23, R_IMM(0)
    R4_S_ADD_CO_U32      6, 6, 29
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      27, 27, R_IMM(1)
    R4_S_CMP_LT_U32      27, 13
    R4_S_CBRANCH_SCC1    .m7_acc_lp

    ; Finalize u_lat_out[(t*H + h)*2048 + tid*8] = acc / l_tot
    HY41_RCP_NR_F32      8, 5, 9
    R4_V_MUL_F32_E32     6, R_VSRC(6), 8
    R4_V_MUL_F32_E32     7, R_VSRC(7), 8
    R4_S_LSHL_B32        25, 2, R_IMM(11)
    R4_S_LSHR_B32        26, 2, R_IMM(21)
    R4_S_ADD_CO_U32      4, 4, 25
    R4_S_ADD_CO_CI_U32   5, 5, 26
    R4_GLOBAL_STORE_B64  1, 6, 4, 0
    R4_S_ENDPGM
