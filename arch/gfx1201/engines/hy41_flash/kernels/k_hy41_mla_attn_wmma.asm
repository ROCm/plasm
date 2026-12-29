; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; k_hy41_mla_attn_wmma.asm - RDNA4 (gfx1201) Shape-Optimized 16-Head/WG BF16
; WMMA FlashMLA Attention for Hy4.1-Flash (SWA-512, Dense Sparse, Gathered
; Sparse with compress_ratio=4, Learnable Sink, and Split-KV FlashDecoding).
;
; 1 WG (256 threads = 8 Wave32s) owns (tok t, 16 query heads h0..h0+15, split sp):
;   - Each wave w (0..7) owns 64 of the 512 c_kv dims (4 x 16 WMMA tiles).
;   - Waves w (0..3) also own 16 of the 64 k_pe dims (1 x 16 WMMA tile).
;   - Q_lat[16, 64] (16 VGPRs), Q_pe[16, 16] (4 VGPRs), O_f32[16, 64] (32 VGPRs)
;     stay 100% resident in VGPRs (96 VGPRs, 27648 B LDS).
;   - KV tile = 16 keys: 8 waves cooperatively load 16 keys (2/wave) via
;     100% coalesced global_load_b128/b64 -> XOR-swizzled LDS (16x KV reuse).
;   - QK^T (4+1 WMMAs/wave) -> 8-wave S reduction + 16-lane online softmax ->
;     PV (4 WMMAs/wave).
;
; Kernarg (96 B):
;   +0x00: u64 u_lat_out   (f32[B, H, 512] if split_shift==0, else partial_o)
;   +0x08: u64 q_lat_in    (f32[B, H, 512])
;   +0x10: u64 q_full_in   (f32[B, H, 256]; q_pe at +192..+255)
;   +0x18: u64 c_kv_cache  (bf16[cap, 512])
;   +0x20: u64 k_pe_cache  (bf16[cap, 64])
;   +0x28: u64 sink_f32    (f32[H])
;   +0x30: u64 sel_groups  (i32[B, n_sel] or 0)
;   +0x38: u64 partial_md  (f32[B*split_kv, H, 2] if split_shift>0, else 0)
;   +0x40: u32 B
;   +0x44: u32 H           (32 or 64)
;   +0x48: u32 log2_H      (5 or 6)
;   +0x4C: u32 p0
;   +0x50: u32 win         (512 for SWA ring, 0 for sparse)
;   +0x54: u32 n_sel       (0 = dense/SWA, >0 = gathered sparse groups)
;   +0x58: u32 split_shift (0 = no split, 3 = 8-way FlashDecoding)
;   +0x5C: u32 reserved
;
; Launch: block_x = 256, grid_x = (B * (H/16) * (1 << split_shift)) * 256,
;         lds_bytes = 27648, VGPRs = 96
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "hy41_gpu_isa.inc"

%macro MLA_WMMA_BF16 4              ; vdst(8), srcA(4), srcB(4), srcC(8 or R_IMM(0))
    dd (0xCC414000 | ((%1) & 0xFF))
    dd (0x18000000 | (((%4) & 0x1FF) << 18) | (((%3) & 0x1FF) << 9) | ((%2) & 0x1FF))
%endmacro

; RNE pack 2 F32 -> BF16x2 (uses s58=0x7FFF, v60=0x07060302)
%macro MLA_PACK_BF16X2 5            ; vdst, vlo, vhi, vt0, vt1
    R4_V_BFE_U32         %4, R_VSRC(%2), R_IMM(16), R_IMM(1)
    R4_V_BFE_U32         %5, R_VSRC(%3), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  %2, 58, %2
    R4_V_ADD_NC_U32_E32  %3, 58, %3
    R4_V_ADD_NC_U32_E32  %2, R_VSRC(%4), %2
    R4_V_ADD_NC_U32_E32  %3, R_VSRC(%5), %3
    R4_V_PERM_B32        %1, R_VSRC(%3), R_VSRC(%2), R_VSRC(60)
%endmacro

; RNE pack 1 F32 -> low 16 bits BF16 in vdst (uses s58=0x7FFF)
%macro MLA_PACK_BF16_1 3            ; vdst, vsrc, vtmp
    R4_V_BFE_U32         %3, R_VSRC(%2), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32  %1, 58, %2
    R4_V_ADD_NC_U32_E32  %1, R_VSRC(%3), %1
    R4_V_LSHRREV_B32_E32 %1, R_IMM(16), %1
%endmacro

; Resolve key slot for key index s_idx = s41 + 2*wave + j (j=0 or 1):
; Sets s_val (0/1), s_slot (physical KV slot). Uses s50..s53.
%macro MLA_RESOLVE_KEY 3            ; s_val, s_slot, j
    R4_S_LSHL_B32        50, 28, R_IMM(1)           ; 2 * wave
%if (%3) == 1
    R4_S_ADD_CO_U32      50, 50, R_IMM(1)
%endif
    R4_S_ADD_CO_U32      50, 41, 50                 ; idx = it + 2*wave + j
    R4_S_MOV_B32         %1, R_IMM(0)               ; valid = 0
    R4_S_MOV_B32         %2, R_IMM(0)
    R4_S_CMP_LT_U32      50, 39                     ; idx < it_end?
    R4_S_CBRANCH_SCC0    .rk_dn_%3
    R4_S_CMP_EQ_U32      25, R_IMM(0)               ; n_sel == 0?
    R4_S_CBRANCH_SCC0    .rk_g_%3
    ; Dense / SWA
    R4_S_ADD_CO_U32      %2, 37, 50                 ; p = lo + idx
    R4_S_CMP_EQ_U32      24, R_IMM(0)               ; win == 0?
    R4_S_CBRANCH_SCC1    .rk_ok_%3
    R4_S_AND_B32         %2, %2, 40                 ; p & (win - 1)
    R4_S_BRANCH          .rk_ok_%3
.rk_g_%3:
    ; Gathered sparse: g = sel_groups[idx >> 2]; p = (g << 2) | (idx & 3)
    R4_S_LSHR_B32        51, 50, R_IMM(2)
    R4_S_LSHL_B32        51, 51, R_IMM(2)
    R4_S_ADD_CO_U32      52, 16, 51
    R4_S_ADD_CO_CI_U32   53, 17, R_IMM(0)
    R4_S_LOAD_B32        51, 52, 0
    R4_S_WAIT_KMCNT      0
    R4_S_CMP_LT_I32      51, R_IMM(0)
    R4_S_CBRANCH_SCC1    .rk_dn_%3
    R4_S_LSHL_B32        51, 51, R_IMM(2)
    R4_S_AND_B32         52, 50, R_IMM(3)
    R4_S_OR_B32          %2, 51, 52                 ; p
    R4_S_CMP_GT_U32      %2, 34                     ; p > pos?
    R4_S_CBRANCH_SCC1    .rk_dn_%3
.rk_ok_%3:
    R4_S_MOV_B32         %1, R_IMM(1)
.rk_dn_%3:
%endmacro

; Load one key (c_kv[512] + k_pe[64]) into LDS if s_val != 0 else store zeros.
%macro MLA_LOAD_KEY_TO_LDS 3        ; s_val, s_slot, j (0 or 1)
    R4_S_CMP_EQ_U32      %1, R_IMM(0)
    R4_S_CBRANCH_SCC0    .lk_rd_%3
    R4_V_MOV_B32_E32     80, R_IMM(0)
    R4_V_MOV_B32_E32     81, R_IMM(0)
    R4_V_MOV_B32_E32     82, R_IMM(0)
    R4_V_MOV_B32_E32     83, R_IMM(0)
    R4_V_MOV_B32_E32     84, R_IMM(0)
    R4_V_MOV_B32_E32     85, R_IMM(0)
    R4_V_MOV_B32_E32     86, R_IMM(0)
    R4_V_MOV_B32_E32     87, R_IMM(0)
    R4_V_MOV_B32_E32     88, R_IMM(0)
    R4_V_MOV_B32_E32     89, R_IMM(0)
    R4_S_BRANCH          .lk_st_%3
.lk_rd_%3:
    ; c_kv ptr = s[10:11] + s_slot * 1024
    R4_S_LSHL_B32        50, %2, R_IMM(10)
    R4_S_LSHR_B32        51, %2, R_IMM(22)
    R4_S_ADD_CO_U32      50, 10, 50
    R4_S_ADD_CO_CI_U32   51, 11, 51
    ; k_pe ptr = s[12:13] + s_slot * 128
    R4_S_LSHL_B32        52, %2, R_IMM(7)
    R4_S_LSHR_B32        53, %2, R_IMM(25)
    R4_S_ADD_CO_U32      52, 12, 52
    R4_S_ADD_CO_CI_U32   53, 13, 53
    ; 32 lanes * 32B = 1024B c_kv (2x b128); lanes 0..15 * 8B = 128B k_pe (1x b64)
    R4_GLOBAL_LOAD_B128  80, 62, 50, 0
    R4_GLOBAL_LOAD_B128  84, 62, 50, 16
    R4_V_CMP_GT_U32_E32  R_IMM(16), 3
    R4_S_AND_SAVEEXEC_B32 54, S_VCC_LO
    R4_GLOBAL_LOAD_B64   88, 63, 52, 0
    R4_S_MOV_B32         S_EXEC_LO, 54
    R4_S_WAIT_LOADCNT    0
.lk_st_%3:
    R4_DS_STORE_B128     (64 + (%3)), 80, 0
    R4_DS_STORE_B128     (64 + (%3)), 84, 16
    R4_V_CMP_GT_U32_E32  R_IMM(16), 3
    R4_S_AND_SAVEEXEC_B32 54, S_VCC_LO
    R4_DS_STORE_B64      (66 + (%3)), 88, 0
    R4_S_MOV_B32         S_EXEC_LO, 54
%endmacro

RDNA4_KERNEL_DESC 256, 96, 27648, 96, 0, 0x80
times (256 - 64) db 0

    ; --- 1. Load kernargs & decode wg_id ---
    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = wg_id
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=out, s[6:7]=q_lat, s[8:9]=q_full, s[10:11]=c_kv
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=k_pe, s[14:15]=sink, s[16:17]=sel, s[18:19]=pmd
    R4_S_LOAD_B256       20, 0, 64                  ; s20=B, s21=H, s22=log2H, s23=p0, s24=win, s25=n_sel, s26=sp_sh, s27=rsv
    R4_S_WAIT_KMCNT      0

    ; Thread coordinates
    R4_V_AND_B32_E32     3, R_IMM(31), 0            ; v3 = lane (0..31)
    R4_V_AND_B32_E32     1, R_IMM(15), 3            ; v1 = lane & 15
    R4_V_LSHRREV_B32_E32 2, R_IMM(4),  3            ; v2 = half (0/1)
    R4_V_LSHRREV_B32_E32 80, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 28, 80                   ; s28 = wave (0..7)

    ; Decode wg_id = ((t * (H/16) + hg) << split_shift) | sp
    R4_S_MOV_B32         29, R_IMM(1)
    R4_S_LSHL_B32        29, 29, 26                 ; s29 = split_kv
    R4_S_SUB_CO_U32      50, 29, R_IMM(1)           ; split_kv - 1
    R4_S_AND_B32         30, 2, 50                  ; s30 = sp (0..split_kv-1)
    R4_S_LSHR_B32        51, 2, 26                  ; t*(H/16) + hg
    R4_S_LSHR_B32        52, 21, R_IMM(4)           ; H / 16
    R4_S_SUB_CO_U32      53, 52, R_IMM(1)           ; (H/16) - 1
    R4_S_AND_B32         31, 51, 53                 ; s31 = hg (0..H/16-1)
    R4_S_SUB_CO_U32      54, 22, R_IMM(4)           ; log2_H - 4
    R4_S_LSHR_B32        32, 51, 54                 ; s32 = t
    R4_S_CMP_LT_U32      32, 20                     ; t < B?
    R4_S_CBRANCH_SCC0    .exit
    R4_S_LSHL_B32        33, 31, R_IMM(4)           ; s33 = h0 = hg * 16
    R4_S_ADD_CO_U32      34, 23, 32                 ; s34 = pos = p0 + t

    ; Constants
    R4_S_MOV_B32_LIT     58, 0x7FFF
    R4_S_MOV_B32_LIT     59, HY41_NEG_INF
    R4_V_MOV_B32_LIT     60, 0x07060302
    R4_V_MOV_B32_E32     61, 59                     ; v61 = -inf

    ; --- 2. Load Q_lat[16, w*64..w*64+63] -> v[40:55] & Q_pe[16, w*16..+15] -> v[56:59] ---
    ; th0 = t * H + h0
    R4_S_LSHL_B32        35, 32, 22                 ; t * H
    R4_S_ADD_CO_U32      35, 35, 33                 ; s35 = th0 = t*H + h0

    ; q_lat_base = q_lat_in + th0 * 2048 + wave * 256
    R4_S_LSHL_B32        50, 35, R_IMM(11)
    R4_S_LSHR_B32        51, 35, R_IMM(21)
    R4_S_ADD_CO_U32      6, 6, 50
    R4_S_ADD_CO_CI_U32   7, 7, 51
    R4_S_LSHL_B32        50, 28, R_IMM(8)           ; wave * 256 (64 floats)
    R4_S_ADD_CO_U32      6, 6, 50
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    ; Lane offset within Q_lat: h_loc * 2048 + half * 32
    R4_V_LSHLREV_B32_E32 80, R_IMM(11), 1           ; v1 * 2048
    R4_V_LSHLREV_B32_E32 81, R_IMM(5),  2           ; v2 * 32 (8 floats)
    R4_V_ADD_NC_U32_E32  80, R_VSRC(80), 81

%assign _db 0
%rep 4
    R4_GLOBAL_LOAD_B128  82, 80, 6, (_db * 64 + 0)
    R4_GLOBAL_LOAD_B128  86, 80, 6, (_db * 64 + 16)
    R4_S_WAIT_LOADCNT    0
    MLA_PACK_BF16X2      (40 + _db * 4 + 0), 82, 83, 90, 91
    MLA_PACK_BF16X2      (40 + _db * 4 + 1), 84, 85, 90, 91
    MLA_PACK_BF16X2      (40 + _db * 4 + 2), 86, 87, 90, 91
    MLA_PACK_BF16X2      (40 + _db * 4 + 3), 88, 89, 90, 91
%assign _db (_db + 1)
%endrep

    ; Q_pe for waves 0..3: q_full_in + th0 * 1024 + 768 + wave * 64
    R4_S_CMP_LT_U32      28, R_IMM(4)
    R4_S_CBRANCH_SCC0    .qpe_done
    R4_S_LSHL_B32        50, 35, R_IMM(10)
    R4_S_LSHR_B32        51, 35, R_IMM(22)
    R4_S_ADD_CO_U32      8, 8, 50
    R4_S_ADD_CO_CI_U32   9, 9, 51
    R4_S_LSHL_B32        50, 28, R_IMM(6)           ; wave * 64 (16 floats)
    R4_S_ADD_CO_U32_LIT  50, 50, 768                ; + 192 * 4
    R4_S_ADD_CO_U32      8, 8, 50
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_V_LSHLREV_B32_E32 80, R_IMM(10), 1           ; v1 * 1024
    R4_V_LSHLREV_B32_E32 81, R_IMM(5),  2           ; v2 * 32
    R4_V_ADD_NC_U32_E32  80, R_VSRC(80), 81
    R4_GLOBAL_LOAD_B128  82, 80, 8, 0
    R4_GLOBAL_LOAD_B128  86, 80, 8, 16
    R4_S_WAIT_LOADCNT    0
    MLA_PACK_BF16X2      56, 82, 83, 90, 91
    MLA_PACK_BF16X2      57, 84, 85, 90, 91
    MLA_PACK_BF16X2      58, 86, 87, 90, 91
    MLA_PACK_BF16X2      59, 88, 89, 90, 91
.qpe_done:

    ; --- 3. Zero O_f32[8..39] & init softmax state (v4=m=-inf, v5=l=0.0f) ---
%assign _r 8
%rep 32
    R4_V_MOV_B32_E32     _r, R_IMM(0)
%assign _r (_r + 1)
%endrep
    R4_V_MOV_B32_E32     4, 59                      ; v4 = m_old = -inf (for head 2*w + half)
    R4_V_MOV_B32_E32     5, R_IMM(0)                ; v5 = l_old = 0.0f

    ; --- 4. Precompute LDS & Global load addresses (v62..v79) ---
    R4_V_LSHLREV_B32_E32 62, R_IMM(5), 3            ; v62 = lane * 32 (c_kv global load off)
    R4_V_LSHLREV_B32_E32 63, R_IMM(3), 3            ; v63 = lane * 8  (k_pe global load off)

    ; LDS_KV store addr for key j=0 (k_loc = 2*w) -> v64, j=1 (k_loc = 2*w+1) -> v65
    ; w_dst = lane >> 2, db = lane & 3; addr = w_dst*2048 + k_loc*128 + (db ^ (k_loc&3))*32
    R4_V_LSHRREV_B32_E32 80, R_IMM(2), 3            ; w_dst (0..7)
    R4_V_LSHLREV_B32_E32 80, R_IMM(11), 80          ; w_dst * 2048
    R4_V_AND_B32_E32     81, R_IMM(3), 3            ; db (0..3)
    R4_S_LSHL_B32        50, 28, R_IMM(1)           ; k0 = 2 * wave
    R4_S_AND_B32         51, 50, R_IMM(3)           ; k0 & 3
    R4_V_XOR_B32_E32     64, 51, 81
    R4_V_LSHLREV_B32_E32 64, R_IMM(5), 64           ; (db ^ (k0&3)) * 32
    R4_S_LSHL_B32        52, 50, R_IMM(7)           ; k0 * 128
    R4_V_ADD_NC_U32_E32  64, 52, 64
    R4_V_ADD_NC_U32_E32  64, R_VSRC(80), 64         ; v64 = kv_st_0

    R4_S_ADD_CO_U32      50, 50, R_IMM(1)           ; k1 = 2 * wave + 1
    R4_S_AND_B32         51, 50, R_IMM(3)
    R4_V_XOR_B32_E32     65, 51, 81
    R4_V_LSHLREV_B32_E32 65, R_IMM(5), 65
    R4_S_LSHL_B32        52, 50, R_IMM(7)
    R4_V_ADD_NC_U32_E32  65, 52, 65
    R4_V_ADD_NC_U32_E32  65, R_VSRC(80), 65         ; v65 = kv_st_1

    ; LDS_KPE store addr for key j=0 -> v66, j=1 -> v67 (base 16384 + k_loc*128 + lane*8)
    R4_S_LSHL_B32        50, 28, R_IMM(8)           ; 2*w * 128
    R4_S_ADD_CO_U32_LIT  50, 50, 16384
    R4_V_ADD_NC_U32_E32  66, 50, 63                 ; v66 = kpe_st_0
    R4_V_MOV_B32_LIT     80, 128
    R4_V_ADD_NC_U32_E32  67, R_VSRC(66), 80         ; v67 = kpe_st_1

    ; LDS_KV read addrs for QK^T (db=0..3) -> v[68..71]:
    ;   w*2048 + v1*128 + (db ^ (v1&3))*32 + v2*16
    R4_S_LSHL_B32        50, 28, R_IMM(11)          ; w * 2048
    R4_V_LSHLREV_B32_E32 80, R_IMM(7), 1            ; v1 * 128
    R4_V_LSHLREV_B32_E32 81, R_IMM(4), 2            ; v2 * 16
    R4_V_ADD_NC_U32_E32  80, R_VSRC(80), 81
    R4_V_ADD_NC_U32_E32  80, 50, 80
    R4_V_AND_B32_E32     81, R_IMM(3), 1            ; v1 & 3
    R4_V_LSHLREV_B32_E32 68, R_IMM(5), 81
    R4_V_ADD_NC_U32_E32  68, R_VSRC(80), 68         ; v68 = k_rd_0
    R4_V_XOR_B32_E32     69, R_IMM(1), 81
    R4_V_LSHLREV_B32_E32 69, R_IMM(5), 69
    R4_V_ADD_NC_U32_E32  69, R_VSRC(80), 69         ; v69 = k_rd_1
    R4_V_XOR_B32_E32     70, R_IMM(2), 81
    R4_V_LSHLREV_B32_E32 70, R_IMM(5), 70
    R4_V_ADD_NC_U32_E32  70, R_VSRC(80), 70         ; v70 = k_rd_2
    R4_V_XOR_B32_E32     71, R_IMM(3), 81
    R4_V_LSHLREV_B32_E32 71, R_IMM(5), 71
    R4_V_ADD_NC_U32_E32  71, R_VSRC(80), 71         ; v71 = k_rd_3

    ; LDS_KPE read addr for QK^T (waves 0..3) -> v72: 16384 + v1*128 + w*32 + v2*16
    R4_S_LSHL_B32        50, 28, R_IMM(5)           ; w * 32
    R4_S_ADD_CO_U32_LIT  50, 50, 16384
    R4_V_LSHLREV_B32_E32 72, R_IMM(7), 1
    R4_V_LSHLREV_B32_E32 81, R_IMM(4), 2
    R4_V_ADD_NC_U32_E32  72, R_VSRC(72), 81
    R4_V_ADD_NC_U32_E32  72, 50, 72                 ; v72 = kpe_rd

    ; LDS_KV base for V^T (PV): w*2048 + v2*1024 + v1*2 -> v73
    R4_S_LSHL_B32        50, 28, R_IMM(11)
    R4_V_LSHLREV_B32_E32 73, R_IMM(10), 2           ; v2 * 8 * 128 = v2 * 1024
    R4_V_LSHLREV_B32_E32 81, R_IMM(1),  1           ; v1 * 2 (d_loc * 2)
    R4_V_ADD_NC_U32_E32  73, R_VSRC(73), 81
    R4_V_ADD_NC_U32_E32  73, 50, 73                 ; v73 = vt_base

    ; LDS_S store addr: 18432 + w*1024 + v1*64 + v2*32 -> v74
    R4_S_LSHL_B32        50, 28, R_IMM(10)
    R4_S_ADD_CO_U32_LIT  50, 50, 18432
    R4_V_LSHLREV_B32_E32 74, R_IMM(6), 1
    R4_V_LSHLREV_B32_E32 81, R_IMM(5), 2
    R4_V_ADD_NC_U32_E32  74, R_VSRC(74), 81
    R4_V_ADD_NC_U32_E32  74, 50, 74                 ; v74 = s_st

    ; LDS_S softmax read addr (h_a = 2*w + half, k_loc = v1): 18432 + h_a*64 + v1*4 -> v75
    R4_S_LSHL_B32        50, 28, R_IMM(7)           ; 2*w * 64
    R4_S_ADD_CO_U32_LIT  50, 50, 18432
    R4_V_LSHLREV_B32_E32 75, R_IMM(6), 2            ; half * 64
    R4_V_LSHLREV_B32_E32 81, R_IMM(2), 1            ; v1 * 4
    R4_V_ADD_NC_U32_E32  75, R_VSRC(75), 81
    R4_V_ADD_NC_U32_E32  75, 50, 75                 ; v75 = s_rd

    ; LDS_P store addr (h_a = 2*w + half, k_loc = v1): 26624 + h_a*32 + v1*2 -> v76
    R4_S_LSHL_B32        50, 28, R_IMM(6)           ; 2*w * 32
    R4_S_ADD_CO_U32_LIT  50, 50, 26624
    R4_V_LSHLREV_B32_E32 76, R_IMM(5), 2            ; half * 32
    R4_V_LSHLREV_B32_E32 81, R_IMM(1), 1            ; v1 * 2
    R4_V_ADD_NC_U32_E32  76, R_VSRC(76), 81
    R4_V_ADD_NC_U32_E32  76, 50, 76                 ; v76 = p_st

    ; LDS_P PV read addr (h_loc = v1, half = v2): 26624 + v1*32 + v2*16 -> v77
    R4_V_LSHLREV_B32_E32 77, R_IMM(5), 1
    R4_V_LSHLREV_B32_E32 81, R_IMM(4), 2
    R4_V_ADD_NC_U32_E32  77, R_VSRC(77), 81
    R4_V_MOV_B32_LIT     80, 26624
    R4_V_ADD_NC_U32_E32  77, R_VSRC(77), 80         ; v77 = p_rd

    ; --- 5. Compute Key Range [it_start .. it_end) ---
    R4_S_CMP_EQ_U32      25, R_IMM(0)               ; n_sel == 0?
    R4_S_CBRANCH_SCC0    .rng_gath
    ; Dense / SWA
    R4_S_ADD_CO_U32      36, 34, R_IMM(1)           ; hi = pos + 1
    R4_S_MOV_B32         37, R_IMM(0)               ; lo = 0
    R4_S_CMP_EQ_U32      24, R_IMM(0)
    R4_S_CBRANCH_SCC1    .rng_d_ok
    R4_S_CMP_GT_U32      36, 24
    R4_S_CBRANCH_SCC0    .rng_d_ok
    R4_S_SUB_CO_U32      37, 36, 24                 ; lo = hi - win
.rng_d_ok:
    R4_S_SUB_CO_U32      38, 36, 37                 ; s38 = total_keys
    R4_S_LSHL_B32        40, 24, R_IMM(1)           ; 2 * win (1024-slot SWA ring)
    R4_S_SUB_CO_U32      40, 40, R_IMM(1)           ; s40 = 2*win - 1 (1023)
    R4_S_BRANCH          .rng_split
.rng_gath:
    ; Gathered sparse: sel_groups += t * n_sel * 4; total_keys = n_sel * 4
    R4_S_LSHL_B32        38, 25, R_IMM(2)           ; total_keys = n_sel * 4
    R4_S_MUL_I32         50, 32, 38
    R4_S_MUL_HI_U32      51, 32, 38
    R4_S_ADD_CO_U32      16, 16, 50
    R4_S_ADD_CO_CI_U32   17, 17, 51
    R4_S_MOV_B32         37, R_IMM(0)

.rng_split:
    R4_S_MOV_B32         41, R_IMM(0)               ; s41 = it_start = 0
    R4_S_MOV_B32         39, 38                     ; s39 = it_end = total_keys
    R4_S_CMP_EQ_U32      26, R_IMM(0)               ; split_shift == 0?
    R4_S_CBRANCH_SCC1    .loop_chk
    R4_S_ADD_CO_U32      50, 38, R_IMM(15)
    R4_S_LSHR_B32        50, 50, R_IMM(4)           ; n_tiles
    R4_S_SUB_CO_U32      51, 29, R_IMM(1)           ; split_kv - 1
    R4_S_ADD_CO_U32      52, 50, 51
    R4_S_LSHR_B32        52, 52, 26                 ; tiles_per_sp
    R4_S_MUL_I32         41, 30, 52
    R4_S_LSHL_B32        41, 41, R_IMM(4)           ; it_start
    R4_S_ADD_CO_U32      53, 30, R_IMM(1)
    R4_S_MUL_I32         53, 53, 52
    R4_S_LSHL_B32        53, 53, R_IMM(4)           ; it_end_raw
    R4_S_CMP_LT_U32      53, 39
    R4_S_CBRANCH_SCC0    .loop_chk
    R4_S_MOV_B32         39, 53
.loop_chk:
    R4_S_CMP_LT_U32      41, 39
    R4_S_CBRANCH_SCC0    .epilogue

    ; =========================================================================
    ; 6. Main 16-Key FlashMLA Tile Loop (s41 = it .. s39 - 1 step 16)
    ; =========================================================================
.tile_lp:
    ; 6a. Resolve & cooperatively load 16 keys (2/wave) into LDS_KV + LDS_KPE + valid[16]
    MLA_RESOLVE_KEY      42, 43, 0                  ; s42=val0, s43=slot0
    MLA_RESOLVE_KEY      44, 45, 1                  ; s44=val1, s45=slot1
    MLA_LOAD_KEY_TO_LDS  42, 43, 0
    MLA_LOAD_KEY_TO_LDS  44, 45, 1

    ; Lane 0 writes valid[2*w] and valid[2*w+1] to LDS_META[27136..]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 3
    R4_S_AND_SAVEEXEC_B32 54, S_VCC_LO
    R4_S_LSHL_B32        50, 28, R_IMM(3)           ; w * 8
    R4_V_MOV_B32_E32     80, 50
    R4_V_MOV_B32_E32     81, 42
    R4_V_MOV_B32_E32     82, 44
    R4_DS_STORE_B64      80, 81, 27136
    R4_S_MOV_B32         S_EXEC_LO, 54
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; 6b. QK^T: 4x c_kv WMMAs + (if wave < 4) 1x k_pe WMMA -> S_part in v[80:87]
    R4_DS_LOAD_B128      88, 68, 0
    R4_DS_LOAD_B128      92, 69, 0
    R4_S_WAIT_DSCNT      1
    MLA_WMMA_BF16        80, R_VSRC(88), R_VSRC(40), R_IMM(0)
    R4_DS_LOAD_B128      88, 70, 0
    R4_S_WAIT_DSCNT      1
    MLA_WMMA_BF16        80, R_VSRC(92), R_VSRC(44), R_VSRC(80)
    R4_DS_LOAD_B128      92, 71, 0
    R4_S_WAIT_DSCNT      1
    MLA_WMMA_BF16        80, R_VSRC(88), R_VSRC(48), R_VSRC(80)
    R4_S_WAIT_DSCNT      0
    MLA_WMMA_BF16        80, R_VSRC(92), R_VSRC(52), R_VSRC(80)

    R4_S_CMP_LT_U32      28, R_IMM(4)
    R4_S_CBRANCH_SCC0    .qk_st
    R4_DS_LOAD_B128      88, 72, 0
    R4_S_WAIT_DSCNT      0
    MLA_WMMA_BF16        80, R_VSRC(88), R_VSRC(56), R_VSRC(80)
.qk_st:
    R4_DS_STORE_B128     74, 80, 0
    R4_DS_STORE_B128     74, 84, 16
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; 6c. 8-Wave S Reduction + 16-Lane Online Softmax (2 heads/wave: h_a = 2*w + half)
    R4_DS_LOAD_B32       80, 75, 0
    R4_DS_LOAD_B32       81, 75, 1024
    R4_DS_LOAD_B32       82, 75, 2048
    R4_DS_LOAD_B32       83, 75, 3072
    R4_DS_LOAD_B32       84, 75, 4096
    R4_DS_LOAD_B32       85, 75, 5120
    R4_DS_LOAD_B32       86, 75, 6144
    R4_DS_LOAD_B32       87, 75, 7168
    R4_V_LSHLREV_B32_E32 88, R_IMM(2), 1            ; k_loc * 4
    R4_DS_LOAD_B32       89, 88, 27136              ; valid[k_loc]
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     80, R_VSRC(80), 81
    R4_V_ADD_F32_E32     82, R_VSRC(82), 83
    R4_V_ADD_F32_E32     84, R_VSRC(84), 85
    R4_V_ADD_F32_E32     86, R_VSRC(86), 87
    R4_V_ADD_F32_E32     80, R_VSRC(80), 82
    R4_V_ADD_F32_E32     84, R_VSRC(84), 86
    R4_V_ADD_F32_E32     80, R_VSRC(80), 84         ; dot
    R4_V_MUL_F32_LIT     80, HY41_ATTN_SCALE_F32, 80 ; score = dot * 0.0625f
    R4_V_CMP_NE_U32_E32  R_IMM(0), 89               ; valid?
    R4_V_CNDMASK_B32_E32 80, R_VSRC(61), 80         ; -inf if invalid

    ; 16-lane max reduction (within each half of Wave32: lane ^ {8,4,2,1})
    R4_V_MOV_B32_E32     81, R_VSRC(80)
%assign _xo 8
%rep 4
    R4_V_XOR_B32_E32     82, R_IMM(_xo), 3
    R4_V_LSHLREV_B32_E32 82, R_IMM(2), 82
    R4_DS_BPERMUTE_B32   83, 82, 81
    R4_S_WAIT_DSCNT      0
    R4_V_MAX_NUM_F32_E32 81, R_VSRC(81), 83
%assign _xo (_xo / 2)
%endrep

    ; m_new = max(m_old, row_max); corr = (m_old == -inf) ? 0.0f : exp2((m_old - m_new)*LOG2_E)
    R4_V_MAX_NUM_F32_E32 82, R_VSRC(4), 81          ; v82 = m_new
    R4_V_SUB_F32_E32     83, R_VSRC(4), 82
    R4_V_MUL_F32_LIT     83, HY41_LOG2_E, 83
    R4_V_EXP_F32_E32     83, R_VSRC(83)
    R4_V_CMP_EQ_U32_E32  59, 4                      ; m_old == -inf?
    R4_V_MOV_B32_E32     84, R_IMM(0)
    R4_V_CNDMASK_B32_E32 83, R_VSRC(83), 84         ; v83 = corr

    ; p = (score == -inf) ? 0.0f : exp2((score - m_new)*LOG2_E)
    R4_V_SUB_F32_E32     85, R_VSRC(80), 82
    R4_V_MUL_F32_LIT     85, HY41_LOG2_E, 85
    R4_V_EXP_F32_E32     85, R_VSRC(85)
    R4_V_CMP_EQ_U32_E32  59, 80                     ; score == -inf?
    R4_V_CNDMASK_B32_E32 85, R_VSRC(85), 84         ; v85 = p

    ; Store P_bf16[h_a, k_loc] -> LDS_P
    MLA_PACK_BF16_1      86, 85, 87
    R4_DS_STORE_B16      76, 86, 0

    ; 16-lane sum of p
    R4_V_MOV_B32_E32     86, R_VSRC(85)
%assign _xo 8
%rep 4
    R4_V_XOR_B32_E32     87, R_IMM(_xo), 3
    R4_V_LSHLREV_B32_E32 87, R_IMM(2), 87
    R4_DS_BPERMUTE_B32   88, 87, 86
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     86, R_VSRC(86), 88
%assign _xo (_xo / 2)
%endrep

    ; Update m_old (v4), l_old (v5), and store corr -> LDS_META[27200 + h_a*4]
    R4_V_MOV_B32_E32     4, R_VSRC(82)
    R4_V_FMA_F32         5, R_VSRC(5), R_VSRC(83), R_VSRC(86)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1                ; v1 == 0 (lanes 0 & 16)
    R4_S_AND_SAVEEXEC_B32 54, S_VCC_LO
    R4_S_LSHL_B32        50, 28, R_IMM(3)           ; 2*w * 4
    R4_V_LSHLREV_B32_E32 87, R_IMM(2), 2            ; half * 4
    R4_V_ADD_NC_U32_E32  87, 50, 87
    R4_DS_STORE_B32      87, 83, 27200
    R4_S_MOV_B32         S_EXEC_LO, 54
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; 6d. Rescale O_f32[8..39] by corr[v1] & PV (4x WMMA: P[16,16] @ V[16,64])
    R4_V_LSHLREV_B32_E32 80, R_IMM(2), 1
    R4_DS_LOAD_B32       81, 80, 27200              ; v81 = corr[h_loc]
    R4_DS_LOAD_B128      84, 77, 0                  ; v[84:87] = P[h_loc, half*8..+7]
    R4_S_WAIT_DSCNT      1
%assign _r 8
%rep 32
    R4_V_MUL_F32_E32     _r, R_VSRC(_r), 81
%assign _r (_r + 1)
%endrep

    ; PV for db = 0..3: load V^T[16, 8] from LDS_KV (XOR-swizzled) -> v[88:91], WMMA into O
%assign _db 0
%rep 4
    R4_DS_LOAD_U16        88, 73, (0 * 128 + (_db ^ 0) * 32)
    R4_DS_LOAD_U16        89, 73, (2 * 128 + (_db ^ 2) * 32)
    R4_DS_LOAD_U16        90, 73, (4 * 128 + (_db ^ 0) * 32)
    R4_DS_LOAD_U16        91, 73, (6 * 128 + (_db ^ 2) * 32)
    R4_S_WAIT_DSCNT       0
    R4_DS_LOAD_U16_D16_HI 88, 73, (1 * 128 + (_db ^ 1) * 32)
    R4_DS_LOAD_U16_D16_HI 89, 73, (3 * 128 + (_db ^ 3) * 32)
    R4_DS_LOAD_U16_D16_HI 90, 73, (5 * 128 + (_db ^ 1) * 32)
    R4_DS_LOAD_U16_D16_HI 91, 73, (7 * 128 + (_db ^ 3) * 32)
    R4_S_WAIT_DSCNT       0
    MLA_WMMA_BF16         (8 + _db * 8), R_VSRC(88), R_VSRC(84), R_VSRC(8 + _db * 8)
%assign _db (_db + 1)
%endrep

    R4_S_BARRIER
    R4_S_ADD_CO_U32      41, 41, R_IMM(16)
    R4_S_CMP_LT_U32      41, 39
    R4_S_CBRANCH_SCC1    .tile_lp

    ; =========================================================================
    ; 7. Epilogue: Sink Normalize (split_shift==0) OR Partial Store (split_shift>0)
    ; =========================================================================
.epilogue:
    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC0    .ep_split

    ; Exact sink merge per head h_a = 2*w + half (only lane v1 == 0 needs to write)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 54, S_VCC_LO
    R4_S_LSHL_B32        50, 28, R_IMM(1)           ; 2 * w
    R4_V_ADD_NC_U32_E32  80, 50, 2                  ; v80 = h_a (0..15)
    R4_V_ADD_NC_U32_E32  81, 33, 80                 ; h0 + h_a
    R4_V_LSHLREV_B32_E32 81, R_IMM(2), 81
    R4_GLOBAL_LOAD_B32   82, 81, 14, 0              ; v82 = sink[h0 + h_a]
    R4_S_WAIT_LOADCNT    0
    R4_V_MAX_NUM_F32_E32 83, R_VSRC(4), 82          ; m_fin = max(m_old, sink)
    R4_V_SUB_F32_E32     84, R_VSRC(4), 83
    R4_V_MUL_F32_LIT     84, HY41_LOG2_E, 84
    R4_V_EXP_F32_E32     84, R_VSRC(84)
    R4_V_CMP_EQ_U32_E32  59, 4                      ; m_old == -inf?
    R4_V_MOV_B32_E32     85, R_IMM(0)
    R4_V_CNDMASK_B32_E32 84, R_VSRC(84), 85         ; v84 = scale_o
    R4_V_SUB_F32_E32     86, R_VSRC(82), 83
    R4_V_MUL_F32_LIT     86, HY41_LOG2_E, 86
    R4_V_EXP_F32_E32     86, R_VSRC(86)             ; exp(sink - m_fin)
    R4_V_FMA_F32         86, R_VSRC(5), R_VSRC(84), R_VSRC(86) ; l_fin
    HY41_RCP_NR_F32      87, 86, 88
    R4_V_MUL_F32_E32     84, R_VSRC(84), 87         ; inv_l = scale_o / l_fin
    R4_V_LSHLREV_B32_E32 80, R_IMM(2), 80
    R4_DS_STORE_B32      80, 84, 27200
    R4_S_MOV_B32         S_EXEC_LO, 54
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_LSHLREV_B32_E32 80, R_IMM(2), 1
    R4_DS_LOAD_B32       81, 80, 27200              ; inv_l[h_loc]
    R4_S_WAIT_DSCNT      0
%assign _r 8
%rep 32
    R4_V_MUL_F32_E32     _r, R_VSRC(_r), 81
%assign _r (_r + 1)
%endrep
    R4_S_MOV_B32         46, 35                     ; flat_th0 = t*H + h0
    R4_S_BRANCH          .ep_store_o

.ep_split:
    ; flat_th0 = ((t << split_shift) | sp) * H + h0
    R4_S_LSHL_B32        46, 32, 26
    R4_S_OR_B32          46, 46, 30
    R4_S_LSHL_B32        46, 46, 22
    R4_S_ADD_CO_U32      46, 46, 33                 ; s46 = flat_th0

    ; Store (m_old, l_old) to partial_md[(flat_th0 + h_a) * 8]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 54, S_VCC_LO
    R4_S_LSHL_B32        50, 46, R_IMM(3)
    R4_S_LSHR_B32        51, 46, R_IMM(29)
    R4_S_ADD_CO_U32      50, 18, 50
    R4_S_ADD_CO_CI_U32   51, 19, 51
    R4_S_LSHL_B32        52, 28, R_IMM(4)           ; 2*w * 8
    R4_V_LSHLREV_B32_E32 80, R_IMM(3), 2            ; half * 8
    R4_V_ADD_NC_U32_E32  80, 52, 80
    R4_GLOBAL_STORE_B64  80, 4, 50, 0
    R4_S_MOV_B32         S_EXEC_LO, 54

.ep_store_o:
    ; Coalesced O_f32[16, 64] store via LDS[w*4096] (16 heads * 64 floats = 4096 B/wave? Wait: 8*4096=32K > 27K.)
    ; Even cleaner: 2 waves at a time? NO. Direct coalesced store in 2 halves of 16 heads:
    ; Use LDS[0.16383] (16 KiB = 8 waves * 2048 B -> 8 heads * 64 floats = 2048 B/wave, 2 passes: h=0.7 then h=8.15).
    ; Even simpler: in O_f32[db], v1 = h_loc (0..15) and r = 0..7 is d_loc = half*8 + r ->
    ; 4 contiguous floats = 16 B (global_store_b128.) directly to u_lat_out[(flat_th0 + v1)*2048 + w*256 + db*64 + half*32 + {0, 16}].
    R4_S_LSHL_B32        50, 46, R_IMM(11)          ; flat_th0 * 2048
    R4_S_LSHR_B32        51, 46, R_IMM(21)
    R4_S_ADD_CO_U32      4, 4, 50
    R4_S_ADD_CO_CI_U32   5, 5, 51
    R4_S_LSHL_B32        50, 28, R_IMM(8)           ; w * 256 (64 floats)
    R4_S_ADD_CO_U32      4, 4, 50
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    R4_V_LSHLREV_B32_E32 80, R_IMM(11), 1           ; h_loc * 2048
    R4_V_LSHLREV_B32_E32 81, R_IMM(5),  2           ; half * 32
    R4_V_ADD_NC_U32_E32  80, R_VSRC(80), 81
%assign _db 0
%rep 4
    R4_GLOBAL_STORE_B128 80, (8 + _db * 8 + 0), 4, (_db * 64 + 0)
    R4_GLOBAL_STORE_B128 80, (8 + _db * 8 + 4), 4, (_db * 64 + 16)
%assign _db (_db + 1)
%endrep

.exit:
    R4_S_ENDPGM
