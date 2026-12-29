; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; k_hy41_indexer_score_topk.asm - Compressed Indexer scoring & top-511 select:
;   mode 0 (score):
;     For token t (0..B-1) at pos = p0 + t, group g (0..n_groups-1):
;       If g >= pos / 4: scores[t, g] = -inf
;       Else:
;         Rotate pooled[g, 64..127] at pos_k = g * 4 (interleaved pairs, inv_freqs 10M)
;         For each head h = 0..15:
;           Rotate q_idx[t, h, 64..127] at pos (interleaved pairs, inv_freqs 10M)
;           dot_h = dot(q_rot[h], k_rot)
;         scores[t, g] = sum_{h=0..15} (hw[t, h] * 0.022097087f) * max(0, dot_h)
;     grid_x = B * n_groups * 128, block_x = 128 (16 heads * 8 lanes/head -> 16 dims/lane!)
;     Wait: 128 threads = 1 WG per (t, g). First stage k_rot[0..127] in LDS[0..511] (1 thread/dim),
;     then 16 heads * 8 threads/head compute dot_h over 128 dims (16 dims/thread, 2 pairs in rope tail!).
;   mode 1 (topk511):
;     Exact 2-pass radix top-511 selection over scores[t, 0..n_groups-1] using
;     HY41_FLOAT_SORT_KEY (NaN high; -inf lowest), appending own group (pos / 4)
;     at slot 511 -> sel_groups[t, 512] i32.
;     grid_x = B * 256, block_x = 256, lds_bytes = 2048
;
; Kernarg (80 B):
;   +0x00: u64 dst_ptr     (m0: scores[B, n_groups] f32, m1: sel_groups[B, 512] i32)
;   +0x08: u64 ptr1        (m0: q_idx[B, 2048] f32,      m1: scores[B, n_groups] f32)
;   +0x10: u64 ptr2        (m0: pooled[n_groups, 128] f32, m1: unused)
;   +0x18: u64 ptr3        (m0: hw[B, 16] f32,           m1: unused)
;   +0x20: u64 ptr4        (m0: inv_freqs_10m[32] f32,   m1: unused)
;   +0x28: u32 B
;   +0x2C: u32 n_groups
;   +0x30: u32 p0
;   +0x34: u32 mode        (0 = score, 1 = topk511)
;   +0x38: u64 reserved
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "hy41_gpu_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 2048, 40, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; wg_id
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=dst, s[6:7]=p1, s[8:9]=p2, s[10:11]=p3
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=inv_f, s14=B, s15=n_groups, s16=p0, s17=mode
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      17, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m0_score
    R4_S_CMP_EQ_U32      17, R_IMM(1)
    R4_S_CBRANCH_SCC1    .m1_topk
    R4_S_ENDPGM

; ============================================================================
; Mode 0: Score (t, g) — block_x = 128, grid_x = B * n_groups * 128
; ============================================================================
.m0_score:
    ; Fast path B == 1: t = 0, g = wg_id
    R4_S_CMP_EQ_U32      14, R_IMM(1)
    R4_S_CBRANCH_SCC0    .m0_div
    R4_S_MOV_B32         18, R_IMM(0)               ; t = 0
    R4_S_MOV_B32         19, 2                      ; g = wg_id
    R4_S_BRANCH          .m0_tg_ok
.m0_div:
    HY41_SDIV24          18, 19, 2, 15, 20, 21      ; s18 = t, s19 = g
.m0_tg_ok:
    R4_S_CMP_LT_U32      18, 14
    R4_S_CBRANCH_SCC0    .exit
    R4_S_CMP_LT_U32      19, 15
    R4_S_CBRANCH_SCC0    .exit

    ; pos = p0 + t; own_g = pos >> 2. If g >= own_g -> write -inf and exit!
    R4_S_ADD_CO_U32      22, 16, 18                 ; s22 = pos
    R4_S_LSHR_B32        23, 22, R_IMM(2)           ; s23 = own_g
    ; Out offset = (t * n_groups + g) * 4 = wg_id * 4
    R4_S_LSHL_B32        24, 2, R_IMM(2)
    R4_S_LSHR_B32        25, 2, R_IMM(30)
    R4_S_ADD_CO_U32      4, 4, 24
    R4_S_ADD_CO_CI_U32   5, 5, 25

    R4_S_CMP_LT_U32      19, 23                     ; g < own_g?
    R4_S_CBRANCH_SCC1    .m0_valid
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_V_MOV_B32_LIT     8, HY41_NEG_INF
    R4_GLOBAL_STORE_B32  3, 8, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_ENDPGM

.m0_valid:
    ; Stage rotated k_rot = rope(pooled[g], g*4) into LDS[0..511] (128 floats)
    ; Stage cos_q[0..31] into LDS[512..639], sin_q[0..31] into LDS[640..767]
    ; pooled += g * 512
    R4_S_LSHL_B32        24, 19, R_IMM(9)
    R4_S_LSHR_B32        25, 19, R_IMM(23)
    R4_S_ADD_CO_U32      8, 8, 24
    R4_S_ADD_CO_CI_U32   9, 9, 25

    ; Threads 0..63 copy pooled[g, 0..63] directly to LDS[0..255]
    R4_V_CMP_GT_U32_E32  R_IMM(64), 0
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 0
    R4_GLOBAL_LOAD_B32   8, 3, 8, 0
    R4_S_WAIT_LOADCNT    0
    R4_DS_STORE_B32      3, 8, 0
    R4_S_MOV_B32         S_EXEC_LO, 26

    ; Threads 0..31 rotate pooled[g, 64..127] at pos_k = g*4 -> LDS[256..511]
    ; AND precompute cos_q/sin_q at pos -> LDS[512..767]!
    R4_V_CMP_GT_U32_E32  R_IMM(32), 0
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_LSHLREV_B32_E32 3, R_IMM(3), 0             ; i * 8
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 0             ; i * 4
    R4_GLOBAL_LOAD_B64   8,  3, 8, 256              ; k0, k1
    R4_GLOBAL_LOAD_B32   10, 4, 12, 0               ; inv_freq[i]
    R4_S_WAIT_LOADCNT    0
    ; Key rotation at pos_k = g * 4
    R4_S_LSHL_B32        27, 19, R_IMM(2)
    R4_V_CVT_F32_U32_E32 11, 27
    R4_V_MUL_F32_E32     11, R_VSRC(11), 10
    HY41_SINCOS_F32      12, 13, 11, 14, 15         ; cos_k, sin_k
    R4_V_MUL_F32_E32     16, R_VSRC(8), 12
    R4_V_MUL_F32_E32     17, R_VSRC(9), 13
    R4_V_SUB_F32_E32     16, R_VSRC(16), 17
    R4_V_MUL_F32_E32     18, R_VSRC(8), 13
    R4_V_FMAC_F32_E32    18, R_VSRC(9), 12
    R4_DS_STORE_B32      3, 16, 256                 ; LDS[256 + 8*i]
    R4_DS_STORE_B32      3, 18, 260                 ; LDS[256 + 8*i + 4]
    ; Query cos/sin at pos (s22)
    R4_V_CVT_F32_U32_E32 11, 22
    R4_V_MUL_F32_E32     11, R_VSRC(11), 10
    HY41_SINCOS_F32      12, 13, 11, 14, 15
    R4_DS_STORE_B32      4, 12, 512                 ; cos_q[i]
    R4_DS_STORE_B32      4, 13, 640                 ; sin_q[i]
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Now 128 threads = 16 heads * 8 lanes/head!
    ; h = tid >> 3 (0..15), sub = tid & 7 (0..7)
    ; Each lane handles 8 nope dims (sub*8 .. sub*8+7) + 4 rope pairs (sub*4 .. sub*4+3 -> 8 rope dims)!
    R4_V_LSHRREV_B32_E32 1, R_IMM(3), 0             ; v1 = h (0..15)
    R4_V_AND_B32_E32     2, R_IMM(7), 0             ; v2 = sub (0..7)

    ; q_idx += t * 8192 (2048 * 4)
    R4_S_LSHL_B32        24, 18, R_IMM(13)
    R4_S_LSHR_B32        25, 18, R_IMM(19)
    R4_S_ADD_CO_U32      6, 6, 24
    R4_S_ADD_CO_CI_U32   7, 7, 25

    ; hw += t * 64 (16 * 4)
    R4_S_LSHL_B32        24, 18, R_IMM(6)
    R4_S_LSHR_B32        25, 18, R_IMM(26)
    R4_S_ADD_CO_U32      10, 10, 24
    R4_S_ADD_CO_CI_U32   11, 11, 25

    ; Byte offset of q_idx[t, h, 0]: h * 512
    R4_V_LSHLREV_B32_E32 3, R_IMM(9), 1             ; h * 512
    ; Nope offset within head: sub * 32 (8 floats = 32 B)
    R4_V_LSHLREV_B32_E32 4, R_IMM(5), 2             ; sub * 32
    R4_V_ADD_NC_U32_E32  5, R_VSRC(3), 4            ; q_nope byte off

    R4_V_MOV_B32_E32     20, R_IMM(0)               ; dot accumulator
    ; Nope part: 8 floats (2 x b128)
    R4_GLOBAL_LOAD_B128  8,  5, 6, 0
    R4_GLOBAL_LOAD_B128  12, 5, 6, 16
    R4_S_WAIT_LOADCNT    0
%assign _k 0
%rep 8
    R4_DS_LOAD_B32       16, 4, (_k * 4)
    R4_S_WAIT_DSCNT      0
    R4_V_FMAC_F32_E32    20, R_VSRC(8 + _k), 16
%assign _k (_k + 1)
%endrep

    ; Rope part: 4 pairs starting at pair = sub*4 (byte off = 256 + sub*32 in head)
    R4_GLOBAL_LOAD_B128  8,  5, 6, 256              ; pairs 0, 1
    R4_GLOBAL_LOAD_B128  12, 5, 6, 272              ; pairs 2, 3
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 22, R_IMM(4), 2            ; sub * 16 (4 floats = cos/sin LDS off)
%assign _p 0
%rep 4
    R4_DS_LOAD_B32       24, 22, (512 + _p * 4)     ; cos_q[sub*4 + _p]
    R4_DS_LOAD_B32       25, 22, (640 + _p * 4)     ; sin_q[sub*4 + _p]
    R4_DS_LOAD_B32       26, 4,  (256 + _p * 8)     ; k_rot[64 + 2*pair]
    R4_DS_LOAD_B32       27, 4,  (260 + _p * 8)     ; k_rot[64 + 2*pair + 1]
    R4_S_WAIT_DSCNT      0
    R4_V_MUL_F32_E32     28, R_VSRC(8 + _p * 2), 24
    R4_V_MUL_F32_E32     29, R_VSRC(8 + _p * 2 + 1), 25
    R4_V_SUB_F32_E32     28, R_VSRC(28), 29         ; q_rot_0
    R4_V_MUL_F32_E32     30, R_VSRC(8 + _p * 2), 25
    R4_V_FMAC_F32_E32    30, R_VSRC(8 + _p * 2 + 1), 24 ; q_rot_1
    R4_V_FMAC_F32_E32    20, R_VSRC(28), 26
    R4_V_FMAC_F32_E32    20, R_VSRC(30), 27
%assign _p (_p + 1)
%endrep

    ; Reduce dot across the 8 lanes of each head (DPP xor 1, 2, 4!)
    R4_V_ADD_F32_DPP     20, 20, 20, 0x00B1         ; xor 1
    R4_V_ADD_F32_DPP     20, 20, 20, 0x004E         ; xor 2
    R4_V_ADD_F32_DPP     20, 20, 20, 0x0164         ; xor 4

    ; Lane sub == 0 applies ReLU * hw[t, h] * wscale, writes to LDS[768 + h*4]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 2
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_MAX_NUM_F32_E32 20, R_IMM(0), 20           ; max(0, dot_h)
    R4_V_LSHLREV_B32_E32 22, R_IMM(2), 1            ; h * 4
    R4_GLOBAL_LOAD_B32   24, 22, 10, 0              ; hw[t, h]
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_LIT     24, HY41_IDX_WSCALE_F32, 24
    R4_V_MUL_F32_E32     20, R_VSRC(20), 24
    R4_DS_STORE_B32      22, 20, 768
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Thread 0 sums 16 head terms and stores scores[t, g]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_MOV_B32_E32     3, R_IMM(0)
    R4_V_MOV_B32_E32     20, R_IMM(0)
%assign _h 0
%rep 16
    R4_DS_LOAD_B32       24, 3, (768 + _h * 4)
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     20, R_VSRC(20), 24
%assign _h (_h + 1)
%endrep
    R4_GLOBAL_STORE_B32  3, 20, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_ENDPGM

; ============================================================================
; Mode 1: Exact 2-pass 8-bit+8-bit... 4-pass 8-bit radix top-511 select!
;   Wait: 4 passes of 8-bit histogram (256 buckets = 1024B LDS) over 32-bit
;   HY41_FLOAT_SORT_KEY! Exact for ANY n_groups up to 1M!
;   sel_groups[t, 0..510] = top-511 group indices; sel_groups[t, 511] = pos/4.
;   s[4:5]=sel_groups, s[6:7]=scores, s14=B, s15=n_groups, s16=p0
;   wg_id = t, block_x = 256, lds_bytes = 2048
;   LDS layout:
;     [0..1023]   = hist[256] (u32)
;     [1024..1027]= threshold prefix / write cursor (u32)
;     [1028..1031]= rem_k (u32)
; ============================================================================
.m1_topk:
    R4_S_CMP_LT_U32      2, 14
    R4_S_CBRANCH_SCC0    .exit

    ; Advance sel_groups by t * 2048 (512 * 4)
    R4_S_LSHL_B32        20, 2, R_IMM(11)
    R4_S_LSHR_B32        21, 2, R_IMM(21)
    R4_S_ADD_CO_U32      4, 4, 20
    R4_S_ADD_CO_CI_U32   5, 5, 21

    ; Advance scores by t * n_groups * 4
    R4_S_LSHL_B32        22, 15, R_IMM(2)
    R4_S_MUL_I32         20, 2, 22
    R4_S_MUL_HI_U32      21, 2, 22
    R4_S_ADD_CO_U32      6, 6, 20
    R4_S_ADD_CO_CI_U32   7, 7, 21

    ; pos = p0 + t; own_g = pos >> 2; avail = min(n_groups, own_g)
    R4_S_ADD_CO_U32      22, 16, 2                  ; pos
    R4_S_LSHR_B32        23, 22, R_IMM(2)           ; own_g
    R4_S_MIN_U32         24, 15, 23                 ; s24 = avail (strictly valid groups)

    ; Write slot 511 = own_g immediately
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_MOV_B32_LIT     3, 2044                    ; 511 * 4
    R4_V_MOV_B32_E32     8, 23                      ; own_g
    R4_GLOBAL_STORE_B32  3, 8, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 26

    ; If avail <= 511: fill 0..avail-1 with g, and avail..510 with -1, exit!
    R4_S_MOV_B32_LIT     25, 511
    R4_S_CMP_LE_U32      24, 25
    R4_S_CBRANCH_SCC0    .m1_radix
    ; Each of 256 threads fills slots tid and tid+256 (for < 511)
    R4_V_MOV_B32_E32     8, R_VSRC(0)               ; slot0 = tid
    R4_V_MOV_B32_E32     9, R_NEG(1)
    R4_V_CMP_GT_U32_E32  24, 8                      ; tid < avail
    R4_V_CNDMASK_B32_E32 10, R_VSRC(9), 8
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 8
    R4_GLOBAL_STORE_B32  3, 10, 4, 0
    R4_V_ADD_NC_U32_LIT  8, 256, 0                  ; slot1 = tid + 256
    R4_V_CMP_GT_U32_E32  25, 8                      ; slot1 < 511
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_V_CMP_GT_U32_E32  24, 8
    R4_V_CNDMASK_B32_E32 10, R_VSRC(9), 8
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 8
    R4_GLOBAL_STORE_B32  3, 10, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 26
    R4_S_ENDPGM

.m1_radix:
    ; 4 passes of 8-bit MSB->LSB radix selection to find exact 511th largest sort key!
    ; s27 = prefix (matched upper bits), s28 = mask (upper bits checked), s29 = rem_k (511)
    ; s30 = shift (24, 16, 8, 0)
    R4_S_MOV_B32         27, R_IMM(0)               ; prefix = 0
    R4_S_MOV_B32         28, R_IMM(0)               ; mask = 0
    R4_S_MOV_B32_LIT     29, 511                    ; rem_k = 511
    R4_S_MOV_B32         30, R_IMM(24)              ; shift = 24
    R4_V_LSHLREV_B32_E32 1, R_IMM(2), 0             ; v1 = tid * 4

.rad_pass:
    ; Zero hist[0..255]
    R4_V_MOV_B32_E32     8, R_IMM(0)
    R4_DS_STORE_B32      1, 8, 0
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Scan all g in 0..avail-1 (stride 256)
    R4_V_MOV_B32_E32     3, R_VSRC(0)               ; g = tid
    R4_S_MOV_B32_LIT     31, 256
.rad_hist_lp:
    R4_V_CMP_GT_U32_E32  24, 3                      ; g < avail
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .rad_hist_done
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 3
    R4_GLOBAL_LOAD_B32   8, 4, 6, 0                 ; score[g]
    R4_S_WAIT_LOADCNT    0
    HY41_FLOAT_SORT_KEY  9, 8, 10, 11               ; v9 = key
    R4_V_AND_B32_E32     10, 28, 9                  ; key & mask
    R4_V_CMP_EQ_U32_E32  27, 10                     ; (key & mask) == prefix
    R4_S_AND_SAVEEXEC_B32 33, S_VCC_LO
    R4_V_LSHRREV_B32_E32 11, 30, 9                  ; (key >> shift)
    R4_V_AND_B32_LIT     11, 255, 11                ; bucket 0..255
    R4_V_LSHLREV_B32_E32 11, R_IMM(2), 11
    R4_V_MOV_B32_E32     12, R_IMM(1)
    R4_DS_ADD_U32        11, 12, 0
    R4_S_MOV_B32         S_EXEC_LO, 33
    R4_V_ADD_NC_U32_E32  3, 31, 3
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_S_BRANCH          .rad_hist_lp
.rad_hist_done:
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Thread 0 walks buckets b = 255 down to 0 to find threshold bucket & updated rem_k
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_S_MOV_B32_LIT     34, 255                    ; b = 255
.rad_walk:
    R4_S_LSHL_B32        35, 34, R_IMM(2)
    R4_V_MOV_B32_E32     8, 35
    R4_DS_LOAD_B32       9, 8, 0                    ; cnt = hist[b]
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 36, 9                    ; s36 = cnt
    R4_S_CMP_GE_U32      36, 29                     ; cnt >= rem_k?
    R4_S_CBRANCH_SCC1    .rad_found
    R4_S_SUB_CO_U32      29, 29, 36                 ; rem_k -= cnt
    R4_S_CMP_EQ_U32      34, R_IMM(0)
    R4_S_CBRANCH_SCC1    .rad_found
    R4_S_SUB_CO_U32      34, 34, R_IMM(1)
    R4_S_BRANCH          .rad_walk
.rad_found:
    ; Store chosen b -> LDS[1024], rem_k -> LDS[1028]
    R4_V_MOV_B32_E32     8, R_IMM(0)
    R4_V_MOV_B32_E32     9, 34
    R4_V_MOV_B32_E32     10, 29
    R4_DS_STORE_B32      8, 9,  1024
    R4_DS_STORE_B32      8, 10, 1028
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Broadcast chosen b (s34) and rem_k (s29) to all threads
    R4_V_MOV_B32_E32     8, R_IMM(0)
    R4_DS_LOAD_B32       9,  8, 1024
    R4_DS_LOAD_B32       10, 8, 1028
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 34, 9
    R4_V_READFIRSTLANE_B32 29, 10

    ; Update prefix |= (b << shift); mask |= (0xFF << shift)
    R4_S_LSHL_B32        35, 34, 30
    R4_S_OR_B32          27, 27, 35
    R4_S_MOV_B32_LIT     35, 255
    R4_S_LSHL_B32        35, 35, 30
    R4_S_OR_B32          28, 28, 35

    R4_S_CMP_EQ_U32      30, R_IMM(0)
    R4_S_CBRANCH_SCC1    .rad_emit
    R4_S_SUB_CO_U32      30, 30, R_IMM(8)
    R4_S_BRANCH          .rad_pass

.rad_emit:
    ; Exact threshold key is in s27.
    ; Pass 0 emits all g with key > s27; pass 1 emits g with key == s27 up to 511 total.
    R4_S_MOV_B32_LIT     31, 256
    R4_S_MOV_B32_LIT     37, 511
    R4_S_MOV_B32         38, R_IMM(0)               ; pass = 0 (gt), 1 (eq)
    R4_S_MOV_B32         39, R_IMM(0)               ; out_cnt = 0 (uniform scalar)

.emit_pass_lp:
    R4_S_MOV_B32         36, R_IMM(0)               ; base = 0
.emit_chunk_lp:
    R4_S_CMP_LT_U32      36, 24                     ; base < avail
    R4_S_CBRANCH_SCC0    .emit_pass_next
    R4_S_CMP_LT_U32      39, 37                     ; out_cnt < 511
    R4_S_CBRANCH_SCC0    .exit

    R4_V_ADD_NC_U32_E32  3, 36, 0                   ; g = base + tid
    R4_V_MOV_B32_E32     12, R_IMM(0)               ; match = 0
    R4_V_CMP_GT_U32_E32  24, 3                      ; g < avail
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 3
    R4_GLOBAL_LOAD_B32   8, 4, 6, 0
    R4_S_WAIT_LOADCNT    0
    HY41_FLOAT_SORT_KEY  9, 8, 10, 11
    R4_V_MOV_B32_E32     13, R_IMM(1)
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC0    .chk_eq
    R4_V_CMP_LT_U32_E32  27, 9                      ; key > thresh
    R4_S_BRANCH          .chk_set
.chk_eq:
    R4_V_CMP_EQ_U32_E32  27, 9                      ; key == thresh
.chk_set:
    R4_V_CNDMASK_B32_E32 12, R_VSRC(12), 13
    R4_S_MOV_B32         S_EXEC_LO, 32

    ; Store match (0/1) to LDS[tid*4], thread 0 does prefix sum & writes matched g's!
    R4_DS_STORE_B32      1, 12, 0
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Prefix sum over 256 entries by thread 0 (or 8 waves): 8-wave prefix sum is super fast!
    ; Even simpler: wave ballot! Wait: we want exact out_cnt uniform -> LDS[1024 + wave*4] = wave popcnt!
    R4_V_CMP_EQ_U32_E32  R_IMM(1), 12               ; vcc = match
    R4_S_MOV_B32         34, S_VCC_LO
    R4_S_BCNT1_I32_B32   35, 34                     ; wave_cnt
    R4_V_MBCNT_LO_U32_ZERO 14, 34                   ; rank_in_wave (0..wave_cnt-1)
    R4_V_AND_B32_E32     15, R_IMM(31), 0           ; lane
    R4_V_LSHRREV_B32_E32 16, R_IMM(5),  0           ; wave (0..7)
    R4_V_READFIRSTLANE_B32 40, 16                   ; s40 = wave
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 15
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_S_LSHL_B32        41, 40, R_IMM(2)
    R4_V_MOV_B32_E32     17, 41
    R4_V_MOV_B32_E32     18, 35
    R4_DS_STORE_B32      17, 18, 1024               ; LDS[1024 + wave*4] = wave_cnt
    R4_S_MOV_B32         S_EXEC_LO, 32
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; Every wave computes its exclusive prefix wave_off (s42) and chunk total (s43)
    R4_V_MOV_B32_E32     17, R_IMM(0)
    R4_S_MOV_B32         42, R_IMM(0)               ; wave_off
    R4_S_MOV_B32         43, R_IMM(0)               ; chunk_tot
    R4_S_MOV_B32         44, R_IMM(0)               ; w = 0..7
.w_pref_lp:
    R4_S_LSHL_B32        45, 44, R_IMM(2)
    R4_V_MOV_B32_E32     17, 45
    R4_DS_LOAD_B32       18, 17, 1024
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 45, 18                   ; cnt[w]
    R4_S_CMP_LT_U32      44, 40                     ; w < my_wave?
    R4_S_CBRANCH_SCC0    .w_pref_no
    R4_S_ADD_CO_U32      42, 42, 45
.w_pref_no:
    R4_S_ADD_CO_U32      43, 43, 45
    R4_S_ADD_CO_U32      44, 44, R_IMM(1)
    R4_S_CMP_LT_U32      44, R_IMM(8)
    R4_S_CBRANCH_SCC1    .w_pref_lp

    ; Matched threads write g to sel_groups[out_cnt + wave_off + rank_in_wave] if < 511
    R4_S_ADD_CO_U32      42, 42, 39                 ; out_cnt + wave_off
    R4_V_ADD_NC_U32_E32  14, 42, 14                 ; final slot
    R4_V_CMP_EQ_U32_E32  R_IMM(1), 12               ; match == 1
    R4_S_AND_SAVEEXEC_B32 32, S_VCC_LO
    R4_V_CMP_GT_U32_E32  37, 14                     ; slot < 511
    R4_S_AND_SAVEEXEC_B32 33, S_VCC_LO
    R4_V_LSHLREV_B32_E32 17, R_IMM(2), 14
    R4_GLOBAL_STORE_B32  17, 3, 4, 0
    R4_S_MOV_B32         S_EXEC_LO, 33
    R4_S_MOV_B32         S_EXEC_LO, 32

    R4_S_ADD_CO_U32      39, 39, 43                 ; out_cnt += chunk_tot
    R4_S_ADD_CO_U32      36, 36, 31                 ; base += 256
    R4_S_BARRIER
    R4_S_BRANCH          .emit_chunk_lp

.emit_pass_next:
    R4_S_ADD_CO_U32      38, 38, R_IMM(1)
    R4_S_CMP_LT_U32      38, R_IMM(2)
    R4_S_CBRANCH_SCC1    .emit_pass_lp

.exit:
    R4_S_ENDPGM
