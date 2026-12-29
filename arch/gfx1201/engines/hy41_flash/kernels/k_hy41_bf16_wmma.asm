; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; k_hy41_bf16_wmma.asm - RDNA4 (gfx1201) Shape-Optimized Batched BF16 WMMA GEMM
; (BM=32 x BN=64 x BK=32, 4 Waves/WG = 2x2 Wave Grid, 7680 B LDS)
;
; Computes for group g = 0..G-1, row m = 0..M-1, col n = 0..N-1:
;   acc = sum_{k=0..K-1} bf16(X[m, g, k]) * W[g, n, k]
;   if (bias_ptr != 0) acc += bf16(bias[n])
;   if (gate_ptr != 0) acc *= sigmoid(gate[m, g, n])
;   Y[m, g, n] = acc
;
; Covers ALL Hy4.1 BF16 prefill/verify GEMMs with 0% padding (N % 64 == 0, K % 32 == 0):
;   - q_absorb:       G=32/64, N=512,  K=192  (W = W_k^T[H, 512, 192])
;   - v_absorb_gate:  G=32/64, N=256,  K=512  (W = W_v[H, 256, 512], fused sigmoid gate)
;   - kv_a:           G=1,     N=576,  K=3072
;   - engram (5x):    G=1,     N=3072, K=1536 (fused bf16 bias)
;   - router_gate:    G=1,     N=512,  K=3072
;   - idx_tok_key:    G=1,     N=128,  K=3072
;   - idx_query:      G=1,     N=2048, K=1024
;
; Kernarg (96 B):
;   +0x00: u64 y_ptr          (f32 output)
;   +0x08: u64 x_ptr          (f32 input)
;   +0x10: u64 w_ptr          (bf16 [G, N, K] row-major)
;   +0x18: u64 bias_ptr       (bf16 [N] or 0)
;   +0x20: u64 gate_ptr       (f32 same layout as Y, or 0)
;   +0x28: u32 M              (batch tokens >= 1)
;   +0x2C: u32 N              (output dim, multiple of 64)
;   +0x30: u32 K              (input dim, multiple of 32)
;   +0x34: u32 G              (groups >= 1)
;   +0x38: u32 x_row_stride   (bytes between m rows in X; 0 -> K*4)
;   +0x3C: u32 x_grp_stride   (bytes between g groups in X)
;   +0x40: u32 y_row_stride   (bytes between m rows in Y/gate; 0 -> N*4)
;   +0x44: u32 y_grp_stride   (bytes between g groups in Y/gate)
;   +0x48: u32 w_grp_stride   (bytes between g groups in W)
;   +0x4C..0x5F: reserved
;
; Launch: block_x = 128 (4 Wave32s),
;         grid_x  = (G * ceil(M/32) * (N/64)) * 128,
;         lds_bytes = 7680, VGPRs = 64
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "hy41_gpu_isa.inc"

%macro BF16_WMMA_16X16X16 4         ; vdst(8), srcA(4), srcB(4), srcC(8)
    dd (0xCC414000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; Pack two F32 VGPRs -> RNE BF16x2 in vdst. Uses s48=0x7FFF, v58=0x07060302.
%macro BF16_PACK_RNE 5              ; vdst, vlo, vhi, vt0, vt1
    R4_V_BFE_U32         %4, R_VSRC(%2), R_IMM(16), R_IMM(1)
    R4_V_BFE_U32         %5, R_VSRC(%3), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  %2, 48, %2
    R4_V_ADD_NC_U32_E32  %3, 48, %3
    R4_V_ADD_NC_U32_E32  %2, R_VSRC(%4), %2
    R4_V_ADD_NC_U32_E32  %3, R_VSRC(%5), %3
    R4_V_PERM_B32        %1, R_VSRC(%3), R_VSRC(%2), R_VSRC(58)
%endmacro

RDNA4_KERNEL_DESC 256, 96, 7680, 64, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = wg_id
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=y, s[6:7]=x, s[8:9]=w, s[10:11]=bias
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=gate, s14=M, s15=N, s16=K, s17=G, s18=x_rs, s19=x_gs
    R4_S_LOAD_B128       20, 0, 64                  ; s20=y_rs, s21=y_gs, s22=w_gs, s23=rsv
    R4_S_WAIT_KMCNT      0

    ; Default strides when 0
    R4_S_CMP_EQ_U32      18, R_IMM(0)
    R4_S_CBRANCH_SCC0    .xrs_ok
    R4_S_LSHL_B32        18, 16, R_IMM(2)           ; K * 4
.xrs_ok:
    R4_S_CMP_EQ_U32      20, R_IMM(0)
    R4_S_CBRANCH_SCC0    .yrs_ok
    R4_S_LSHL_B32        20, 15, R_IMM(2)           ; N * 4
.yrs_ok:

    ; Decode wg_id = (g * n_m_tiles + tm) * n_n_tiles + tn
    R4_S_LSHR_B32        24, 15, R_IMM(6)           ; s24 = n_n_tiles = N / 64
    R4_S_ADD_CO_U32      25, 14, R_IMM(31)
    R4_S_LSHR_B32        25, 25, R_IMM(5)           ; s25 = n_m_tiles = ceil(M / 32)
    HY41_SDIV24          26, 27, 2, 24, 28, 29      ; s26 = g*n_m + tm, s27 = tn
    HY41_SDIV24          30, 31, 26, 25, 28, 29     ; s30 = g, s31 = tm
    R4_S_CMP_LT_U32      30, 17
    R4_S_CBRANCH_SCC0    .exit

    R4_S_LSHL_B32        32, 31, R_IMM(5)           ; s32 = m0 = tm * 32
    R4_S_LSHL_B32        33, 27, R_IMM(6)           ; s33 = n0 = tn * 64

    ; Advance X, Y, gate, W bases for group g (s30)
    R4_S_MUL_I32         28, 30, 19                 ; g * x_gs
    R4_S_MUL_HI_U32      29, 30, 19
    R4_S_ADD_CO_U32      6, 6, 28
    R4_S_ADD_CO_CI_U32   7, 7, 29

    R4_S_MUL_I32         28, 30, 21                 ; g * y_gs
    R4_S_MUL_HI_U32      29, 30, 21
    R4_S_ADD_CO_U32      4, 4, 28
    R4_S_ADD_CO_CI_U32   5, 5, 29
    R4_S_OR_B32          26, 12, 13
    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC1    .no_g_adv
    R4_S_ADD_CO_U32      12, 12, 28
    R4_S_ADD_CO_CI_U32   13, 13, 29
.no_g_adv:
    R4_S_MUL_I32         28, 30, 22                 ; g * w_gs
    R4_S_MUL_HI_U32      29, 30, 22
    R4_S_ADD_CO_U32      8, 8, 28
    R4_S_ADD_CO_CI_U32   9, 9, 29

    ; Advance W to row n0: w += n0 * (K * 2)
    R4_S_LSHL_B32        34, 16, R_IMM(1)           ; s34 = K * 2 (W row stride bytes)
    R4_S_MUL_I32         28, 33, 34
    R4_S_MUL_HI_U32      29, 33, 34
    R4_S_ADD_CO_U32      8, 8, 28
    R4_S_ADD_CO_CI_U32   9, 9, 29

    ; Thread coordinates
    R4_V_AND_B32_E32     1, R_IMM(15), 0            ; v1 = lane & 15 (0..15)
    R4_V_LSHRREV_B32_E32 2, R_IMM(4),  0
    R4_V_AND_B32_E32     2, R_IMM(1),  2            ; v2 = (lane >> 4) & 1 (half: 0/1)
    R4_V_LSHRREV_B32_E32 3, R_IMM(5),  0
    R4_V_READFIRSTLANE_B32 35, 3                    ; s35 = wave (0..3)
    R4_S_LSHR_B32        36, 35, R_IMM(1)           ; s36 = wm (0/1)
    R4_S_AND_B32         37, 35, R_IMM(1)           ; s37 = wn (0/1)

    ; Constants for RNE BF16 pack
    R4_S_MOV_B32_LIT     48, 0x7FFF
    R4_V_MOV_B32_LIT     58, 0x07060302

    ; Precompute X load coords (128 threads = 32 rows x 4 cols of 8 floats):
    ;   rx = tid >> 2 (0..31), cx = tid & 3 (0..3 -> k_off = cx*8 floats = cx*32 B)
    ;   x_valid = (m0 + rx < M), x_g_off = (m0 + rx)*x_rs + cx*32
    ;   x_lds_st = rx * 80 + cx * 16
    R4_V_LSHRREV_B32_E32 40, R_IMM(2), 0            ; v40 = rx (0..31)
    R4_V_AND_B32_E32     41, R_IMM(3), 0            ; v41 = cx (0..3)
    R4_V_ADD_NC_U32_E32  42, 32, 40                 ; v42 = m0 + rx
    R4_V_CMP_GT_U32_E32  14, 42                     ; vcc = (M > m0 + rx)
    R4_S_MOV_B32         38, S_VCC_LO               ; s38 = x_valid_mask (wave-level.)
    ; Clamp row for safe load when out of bounds
    R4_V_MOV_B32_E32     43, R_IMM(0)
    R4_V_CNDMASK_B32_E32 42, R_VSRC(43), 42         ; clamped row (0 if OOB)
    R4_V_MUL_LO_U32      44, R_VSRC(42), 18         ; row * x_rs (v44 = x_g_off)
    R4_V_LSHLREV_B32_E32 43, R_IMM(5), 41           ; cx * 32
    R4_V_ADD_NC_U32_E32  44, R_VSRC(44), 43         ; v44 = x_g_off (advances by +128 per BK=32)

    R4_V_MOV_B32_LIT     43, 80
    R4_V_MUL_LO_U32      45, R_VSRC(40), R_VSRC(43) ; rx * 80
    R4_V_LSHLREV_B32_E32 43, R_IMM(4), 41           ; cx * 16
    R4_V_ADD_NC_U32_E32  45, R_VSRC(45), 43         ; v45 = x_lds_st

    ; Precompute W load coords (128 threads = 64 rows x 2 halves of 16 bf16 = 32 B):
    ;   rw = tid >> 1 (0..63), cw = tid & 1 (0..1 -> k_off = cw*32 B)
    ;   w_g_off = rw * (K*2) + cw * 32; w_lds_st = 2560 + rw * 80 + cw * 32
    R4_V_LSHRREV_B32_E32 40, R_IMM(1), 0            ; v40 = rw (0..63)
    R4_V_AND_B32_E32     41, R_IMM(1), 0            ; v41 = cw (0..1)
    R4_V_MUL_LO_U32      46, R_VSRC(40), 34         ; rw * (K*2)
    R4_V_LSHLREV_B32_E32 43, R_IMM(5), 41           ; cw * 32
    R4_V_ADD_NC_U32_E32  46, R_VSRC(46), 43         ; v46 = w_g_off (advances by +64 per BK=32)

    R4_V_MOV_B32_LIT     43, 80
    R4_V_MUL_LO_U32      47, R_VSRC(40), R_VSRC(43) ; rw * 80
    R4_V_LSHLREV_B32_E32 43, R_IMM(5), 41           ; cw * 32
    R4_V_ADD_NC_U32_E32  47, R_VSRC(47), 43
    R4_V_MOV_B32_LIT     43, 2560
    R4_V_ADD_NC_U32_E32  47, R_VSRC(47), 43         ; v47 = w_lds_st

    ; Precompute WMMA LDS read offsets for this wave (wm, wn):
    ;   A (X_tile): row = wm*16 + v1, half = v2*16 -> a_lds = (wm*16 + v1)*80 + v2*16
    ;   B0 (W_tile0): col = wn*32 + v1 -> b0_lds = 2560 + (wn*32 + v1)*80 + v2*16
    ;   B1 (W_tile1): b1_lds = b0_lds + 16*80 (= b0_lds + 1280)
    R4_S_LSHL_B32        28, 36, R_IMM(4)           ; wm * 16
    R4_V_ADD_NC_U32_E32  40, 28, 1                  ; wm*16 + v1
    R4_V_MOV_B32_LIT     43, 80
    R4_V_MUL_LO_U32      48, R_VSRC(40), R_VSRC(43)
    R4_V_LSHLREV_B32_E32 43, R_IMM(4), 2            ; v2 * 16
    R4_V_ADD_NC_U32_E32  48, R_VSRC(48), 43         ; v48 = a_lds (k0 at +0, k1 at +32)

    R4_S_LSHL_B32        28, 37, R_IMM(5)           ; wn * 32
    R4_V_ADD_NC_U32_E32  40, 28, 1                  ; wn*32 + v1
    R4_V_MOV_B32_LIT     43, 80
    R4_V_MUL_LO_U32      49, R_VSRC(40), R_VSRC(43)
    R4_V_LSHLREV_B32_E32 43, R_IMM(4), 2            ; v2 * 16
    R4_V_ADD_NC_U32_E32  49, R_VSRC(49), 43
    R4_V_MOV_B32_LIT     43, 2560
    R4_V_ADD_NC_U32_E32  49, R_VSRC(49), 43         ; v49 = b0_lds (k0 at +0, k1 at +32)
    R4_V_MOV_B32_LIT     43, 1280
    R4_V_ADD_NC_U32_E32  50, R_VSRC(49), 43         ; v50 = b1_lds

    ; Zero accumulators: D0 = v[8:15] (N-tile 0), D1 = v[16:23] (N-tile 1)
%assign _r 8
%rep 16
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep

    ; Main K-loop (step BK = 32)
    R4_S_MOV_B32         39, R_IMM(0)               ; s39 = k = 0..K-32 step 32
    R4_S_MOV_B32_LIT     40, 128                    ; X step = 32 floats = 128 B
    R4_S_MOV_B32_LIT     41, 64                     ; W step = 32 bf16 = 64 B

.k_lp:
    ; Load 8 floats of X -> v[24:31] (zero if OOB via s38 mask), 16 bf16 of W -> v[32:39]
    R4_GLOBAL_LOAD_B128  24, 44, 6, 0
    R4_GLOBAL_LOAD_B128  28, 44, 6, 16
    R4_GLOBAL_LOAD_B128  32, 46, 8, 0
    R4_GLOBAL_LOAD_B128  36, 46, 8, 16
    R4_S_WAIT_LOADCNT    0

    ; Zero OOB X rows
    R4_S_MOV_B32         S_VCC_LO, 38
    R4_V_MOV_B32_E32     59, R_IMM(0)
%assign _j 24
%rep 8
    R4_V_CNDMASK_B32_E32 _j, R_VSRC(59), _j
%assign _j (_j + 1)
%endrep

    ; RNE pack 8 F32 -> 4 BF16x2 in v[24:27]
    BF16_PACK_RNE        24, 24, 25, 56, 57
    BF16_PACK_RNE        25, 26, 27, 56, 57
    BF16_PACK_RNE        26, 28, 29, 56, 57
    BF16_PACK_RNE        27, 30, 31, 56, 57

    ; Store X & W tiles to LDS
    R4_DS_STORE_B128     45, 24, 0
    R4_DS_STORE_B128     47, 32, 0
    R4_DS_STORE_B128     47, 36, 16
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; K-subtile 0 (k+0..k+15): A -> v[24:27], B0 -> v[28:31], B1 -> v[32:35]
    R4_DS_LOAD_B128      24, 48, 0
    R4_DS_LOAD_B128      28, 49, 0
    R4_DS_LOAD_B128      32, 50, 0
    ; K-subtile 1 (k+16..k+31): A -> v[52:55], B0 -> v[36:39], B1 -> v[60:63]
    R4_DS_LOAD_B128      52, 48, 32
    R4_DS_LOAD_B128      36, 49, 32
    R4_DS_LOAD_B128      60, 50, 32
    R4_S_WAIT_DSCNT      3
    BF16_WMMA_16X16X16   8,  R_VSRC(24), R_VSRC(28), R_VSRC(8)
    BF16_WMMA_16X16X16   16, R_VSRC(24), R_VSRC(32), R_VSRC(16)
    R4_S_WAIT_DSCNT      0
    BF16_WMMA_16X16X16   8,  R_VSRC(52), R_VSRC(36), R_VSRC(8)
    BF16_WMMA_16X16X16   16, R_VSRC(52), R_VSRC(60), R_VSRC(16)

    R4_S_BARRIER
    R4_V_ADD_NC_U32_E32  44, 40, 44                 ; x_g_off += 128
    R4_V_ADD_NC_U32_E32  46, 41, 46                 ; w_g_off += 64
    R4_S_ADD_CO_U32      39, 39, R_IMM(32)
    R4_S_CMP_LT_U32      39, 16
    R4_S_CBRANCH_SCC1    .k_lp

    ; =========================================================================
    ; Epilogue: optional +bf16_bias, optional *sigmoid(gate), coalesced store Y
    ; =========================================================================
    ; s42 = has_bias, s43 = has_gate
    R4_S_OR_B32          42, 10, 11
    R4_S_OR_B32          43, 12, 13

    ; m_base = m0 + wm*16 + v2*8 -> v40
    R4_S_LSHL_B32        28, 36, R_IMM(4)           ; wm * 16
    R4_S_ADD_CO_U32      28, 32, 28                 ; m0 + wm*16
    R4_V_LSHLREV_B32_E32 40, R_IMM(3), 2            ; v2 * 8
    R4_V_ADD_NC_U32_E32  40, 28, 40                 ; v40 = m_base (0..M)

    ; Emit both N-tiles (nt = 0: D=v[8:15], col_base=n0+wn*32; nt = 1: D=v[16:23], +16)
%assign _nt 0
%rep 2
    ; col n = n0 + wn*32 + _nt*16 + v1 -> v41
    R4_S_LSHL_B32        28, 37, R_IMM(5)           ; wn * 32
    R4_S_ADD_CO_U32      28, 33, 28                 ; n0 + wn*32
%if _nt == 1
    R4_S_ADD_CO_U32      28, 28, R_IMM(16)
%endif
    R4_V_ADD_NC_U32_E32  41, 28, 1                  ; v41 = n

    ; Optional bias[n] (bf16 -> f32) in v42
    R4_S_CMP_EQ_U32      42, R_IMM(0)
    R4_S_CBRANCH_SCC1    .ep_nb_%[_nt]
    R4_V_LSHLREV_B32_E32 43, R_IMM(1), 41           ; n * 2
    R4_GLOBAL_LOAD_U16   42, 43, 10, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 42, R_IMM(16), 42
%assign _r 0
%rep 8
    R4_V_ADD_F32_E32     (8 + _nt * 8 + _r), R_VSRC(8 + _nt * 8 + _r), 42
%assign _r (_r + 1)
%endrep
.ep_nb_%[_nt]:

    ; Store 8 rows r = 0..7: y_off = (m_base + r) * y_rs + n * 4
    R4_V_LSHLREV_B32_E32 44, R_IMM(2), 41           ; n * 4
    R4_V_MUL_LO_U32      45, R_VSRC(40), 20         ; m_base * y_rs
    R4_V_ADD_NC_U32_E32  45, R_VSRC(45), 44         ; v45 = y_off for r=0

%assign _r 0
%rep 8
    R4_V_ADD_NC_U32_E32  46, R_IMM(_r), 40          ; m = m_base + _r
    R4_V_CMP_GT_U32_E32  14, 46                     ; m < M?
    R4_S_AND_SAVEEXEC_B32 44, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .ep_sk_%[_nt]_%[_r]
    R4_S_CMP_EQ_U32      43, R_IMM(0)
    R4_S_CBRANCH_SCC1    .ep_st_%[_nt]_%[_r]
    R4_GLOBAL_LOAD_B32   47, 45, 12, 0              ; gate[m, g, n]
    R4_S_WAIT_LOADCNT    0
    HY41_SIGMOID_F32     47, 47, 48
    R4_V_MUL_F32_E32     (8 + _nt * 8 + _r), R_VSRC(8 + _nt * 8 + _r), 47
.ep_st_%[_nt]_%[_r]:
    R4_GLOBAL_STORE_B32  45, (8 + _nt * 8 + _r), 4, 0
.ep_sk_%[_nt]_%[_r]:
    R4_S_MOV_B32         S_EXEC_LO, 44
    R4_V_ADD_NC_U32_E32  45, 20, 45                 ; y_off += y_rs
%assign _r (_r + 1)
%endrep
%assign _nt (_nt + 1)
%endrep

.exit:
    R4_S_ENDPGM
