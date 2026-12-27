; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_pf_ar_wide_write.asm - RDNA4 (gfx1201) Bulk
;   Contiguous-Slice SYS_BYPASS Per-128-Block INT8 P2P-Push AllReduce + WideWrite
;
; Each of 64 WGs owns contiguous rows [(wg*M)>>6, ((wg+1)*M)>>6):
;   - Remote P2P stores/loads use R4_COLL_SYS_BYPASS (0x003C0000 = TH_BYPASS|SCOPE_SYS).
;   - Per-128-block scales stage in LDS (2048B) and flush in one coalesced burst.
;   - Local quantized copy stored at own_inbox[slot]+0x320000 for identical sums on both ranks.
;
; Inbox slot layout (4 slots x 6.25 MiB = 25.0 MiB/GPU, init 0):
;   +0x000000 peer_q(i8[M,3072]), +0x300000 peer_sc(f32[M,24]),
;   +0x320000 local_q, +0x620000 local_sc, +0x638000 flags[64] (tag = call + 1).
;
; Kernarg (80B): +0x00 streams_or_out, +0x08 part, +0x10 peer_inbox, +0x18 own_inbox,
;   +0x20 status(GTT u32[8]), +0x28 n(1|2), +0x2C call, +0x30 timeout(0=>200000000),
;   +0x34 flags(bit0: 0=m0 wideWrite H=3072 / 1=m1 AR H=768; bit1: bf16r upd),
;   +0x38 write_logit, +0x40 ret_logit, +0x48 M(1..1024), +0x4C reserved(0).
; Launch: grid_x = 64*256, block_x = 256, LDS = 2048B, VGPRs = 48, SGPRs = 0x80.
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"
%include "pf_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 2048, 48, 0, 0x80
times (256 - 64) db 0

%define PF_SLOT_STRIDE 0x00640000
%define PF_SC_OFF      0x00300000
%define PF_LOC_Q_OFF   0x00320000
%define PF_LOC_SC_OFF  0x00620000
%define PF_FLAG_OFF    0x00638000

; Global B32 store with explicit cache/scope flags
%macro GLOBAL_STORE_B32_F 5         ; vaddr, vdata, saddr, offset, cpol
    dd (0xEE068000 | ((%3) & 0x7F))
    dd ((%5) | (((%2) & 0xFF) << 23))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

; Global B32 load with explicit cache/scope flags
%macro GLOBAL_LOAD_B32_F 5          ; vdst, vaddr, saddr, offset, cpol
    dd (0xEE050000 | ((%3) & 0x7F))
    dd ((%5) | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endmacro

; RNE BF16 round of %2 floats starting at v%1 (uses v36, s66=0x7FFF, s67=0xFFFF0000)
%macro PF_BF16R_N 2
%assign _e 0
%rep %2
    R4_V_BFE_U32                36, R_VSRC((%1) + _e), R_IMM(16), R_IMM(1)
    R4_V_ADD_NC_U32_E32         36, 66, 36
    R4_V_ADD_NC_U32_E32         ((%1) + _e), R_VSRC(36), ((%1) + _e)
    R4_V_AND_B32_E32            ((%1) + _e), 67, ((%1) + _e)
%assign _e (_e + 1)
%endrep
%endmacro

; Quantize 128-float Wave32 block v[%1..%1+3] -> packed i8x4 in v%2 + scale in v%3
; Uses v36..v39, v40=(lane^16)*4, s68=0x7FFFFFFF, s69=1e-12f, s70=127.0f, s71=1/127.0f,
; s72=0x0400, s73=0x05040100, s74=0x7F800000, s75=wave_nan_mask
%macro QUANT_I8_128 3
    R4_V_AND_B32_E32            36, 68, ((%1) + 0)
    R4_V_AND_B32_E32            37, 68, ((%1) + 1)
    R4_V_AND_B32_E32            38, 68, ((%1) + 2)
    R4_V_AND_B32_E32            39, 68, ((%1) + 3)
    PF_V_MAX_U32_E32            36, R_VSRC(36), 37
    PF_V_MAX_U32_E32            38, R_VSRC(38), 39
    PF_V_MAX_U32_E32            36, R_VSRC(36), 38
    R4_V_CMP_LT_U32_E32         74, 36              ; vcc_lo != 0 iff any lane has NaN
    R4_S_MOV_B32                75, S_VCC_LO
    R4_V_MAX_NUM_F32_DPP        36, 36, 36, 0x00B1
    R4_V_MAX_NUM_F32_DPP        36, 36, 36, 0x004E
    R4_V_MAX_NUM_F32_DPP        36, 36, 36, 0x0164
    R4_V_MAX_NUM_F32_DPP        36, 36, 36, 0x0168
    R4_DS_BPERMUTE_B32          37, 40, 36
    R4_S_WAIT_DSCNT             0
    R4_V_MAX_NUM_F32_E32        36, R_VSRC(36), 37
    R4_V_MAX_NUM_F32_E32        36, 69, 36          ; amax = max(amax, 1e-12f)
    R4_V_MUL_F32_E32            %3, 71, 36          ; sc = amax / 127.0f
    R4_S_CMP_EQ_U32             75, R_IMM(0)
    R4_S_CBRANCH_SCC1           %%q_no_nan
    R4_V_MOV_B32_LIT            %3, 0x7FC00000      ; propagate qNaN in block scale
%%q_no_nan:
    R4_V_RCP_F32_E32            37, R_VSRC(36)
    R4_V_MUL_F32_E32            37, 70, 37          ; inv_sc = 127.0f / amax
    R4_V_MUL_F32_E32            36, R_VSRC(37), ((%1) + 0)
    R4_V_MUL_F32_E32            38, R_VSRC(37), ((%1) + 1)
    R4_V_MUL_F32_E32            39, R_VSRC(37), ((%1) + 2)
    R4_V_MUL_F32_E32            37, R_VSRC(37), ((%1) + 3)
    R4_V_RNDNE_F32_E32          36, R_VSRC(36)
    R4_V_RNDNE_F32_E32          38, R_VSRC(38)
    R4_V_RNDNE_F32_E32          39, R_VSRC(39)
    R4_V_RNDNE_F32_E32          37, R_VSRC(37)
    R4_V_CVT_I32_F32_E32        36, R_VSRC(36)
    R4_V_CVT_I32_F32_E32        38, R_VSRC(38)
    R4_V_CVT_I32_F32_E32        39, R_VSRC(39)
    R4_V_CVT_I32_F32_E32        37, R_VSRC(37)
    R4_V_PERM_B32               36, R_VSRC(38), R_VSRC(36), 72
    R4_V_PERM_B32               38, R_VSRC(37), R_VSRC(39), 72
    R4_V_PERM_B32               %2, R_VSRC(38), R_VSRC(36), 73
%endmacro

; Dequantize & sum (v_qloc, v_scloc) + (v_qpeer, v_scpeer) -> v[%1..%1+3] (uses v36, v37)
; Uses two separate muls + commutative v_add_f32 so both TP=2 ranks get bit-identical sums.
%macro DEQUANT_SUM_I8_4 5
%assign _b 0
%rep 4
    R4_V_BFE_I32                36, R_VSRC(%2), R_IMM(_b * 8), R_IMM(8)
    R4_V_BFE_I32                37, R_VSRC(%4), R_IMM(_b * 8), R_IMM(8)
    R4_V_CVT_F32_I32_E32        36, R_VSRC(36)
    R4_V_CVT_F32_I32_E32        37, R_VSRC(37)
    R4_V_MUL_F32_E32            36, R_VSRC(36), %3
    R4_V_MUL_F32_E32            37, R_VSRC(37), %5
    R4_V_ADD_F32_E32            ((%1) + _b), R_VSRC(36), 37
%assign _b (_b + 1)
%endrep
%endmacro

    R4_S_MOV_B32                2, S_TTMP9          ; s2 = wg_id (0..63)
    R4_COLL_S_GET_REALTIME      20                  ; s[20:21] = start tick
    R4_S_LOAD_B256              4, 0, 0             ; s[4:5]=streams/out, s[6:7]=part, s[8:9]=peer_inb, s[10:11]=own_inb
    R4_S_LOAD_B256              12, 0, 32           ; s[12:13]=status, s14=n, s15=call, s16=timeout, s17=flags, s[18:19]=write_logit
    R4_S_LOAD_B128              32, 0, 64           ; s[32:33]=ret_logit, s34=M
    R4_S_WAIT_KMCNT             0

    R4_S_MOV_B32                29, 17              ; s29 = flags
    R4_S_MOV_B32                30, 18              ; s[30:31] = write_logit
    R4_S_MOV_B32                31, 19
    R4_S_ADD_CO_U32             3, 15, R_IMM(1)     ; s3 = tag = call + 1
    R4_S_CMP_EQ_U32             3, R_IMM(0)
    R4_S_CBRANCH_SCC0           .tag_ok
    R4_S_MOV_B32                3, R_IMM(1)         ; avoid tag == 0 wrap
.tag_ok:

    ; Contiguous row slice: r_start (s35) = (wg_id * M) >> 6, r_end (s43) = ((wg_id + 1) * M) >> 6
    R4_S_MUL_I32                24, 2, 34
    R4_S_LSHR_B32               35, 24, R_IMM(6)    ; s35 = r_start
    R4_S_ADD_CO_U32             25, 2, R_IMM(1)
    R4_S_MUL_I32                25, 25, 34
    R4_S_LSHR_B32               43, 25, R_IMM(6)    ; s43 = r_end
    R4_S_SUB_CO_U32             44, 43, 35          ; s44 = n_rows
    R4_S_CMP_EQ_U32             44, R_IMM(0)
    R4_S_CBRANCH_SCC1           .done

    R4_S_MOV_B32_LIT            66, 0x00007FFF
    R4_S_MOV_B32_LIT            67, 0xFFFF0000
    R4_S_MOV_B32_LIT            68, 0x7FFFFFFF
    R4_S_MOV_B32_LIT            69, 0x2B8CBCCC      ; 1e-12f
    R4_S_MOV_B32_LIT            70, 0x42FE0000      ; 127.0f
    R4_S_MOV_B32_LIT            71, 0x3C010204      ; 1/127.0f
    R4_S_MOV_B32_LIT            72, 0x00000400
    R4_S_MOV_B32_LIT            73, 0x05040100
    R4_S_MOV_B32_LIT            74, 0x7F800000

    R4_S_CMP_EQ_U32             16, R_IMM(0)
    R4_S_CBRANCH_SCC0           .to_ok
    R4_S_MOV_B32_LIT            16, 200000000
.to_ok:

    ; Advance peer_inbox (s[8:9]) & own_inbox (s[10:11]) to slot base = (call & 3) * PF_SLOT_STRIDE
    R4_S_AND_B32                24, 15, R_IMM(3)
    R4_S_MOV_B32_LIT            25, PF_SLOT_STRIDE
    R4_S_MUL_I32                24, 24, 25
    PF_S_ADD64_U32              8,  24
    PF_S_ADD64_U32              10, 24

    ; Thread & wave offsets
    R4_V_LSHLREV_B32_E32        1, R_IMM(4), 0      ; v1 = tid * 16 (F32 B128)
    R4_V_LSHLREV_B32_E32        2, R_IMM(2), 0      ; v2 = tid * 4  (I8 B32 / LDS B32)
    R4_V_MOV_B32_E32            3, R_IMM(0)         ; v3 = 0
    R4_V_AND_B32_E32            40, R_IMM(31), 0    ; lane
    R4_V_XOR_B32_E32            40, R_IMM(16), 40
    R4_V_LSHLREV_B32_E32        40, R_IMM(2), 40    ; v40 = (lane ^ 16) * 4 (bpermute)
    R4_V_LSHRREV_B32_E32        41, R_IMM(5), 0     ; wave (0..7)
    R4_V_READFIRSTLANE_B32      55, 41              ; s55 = wave
    R4_V_LSHLREV_B32_E32        41, R_IMM(2), 41    ; v41 = wave * 4 (scale byte offset)

    ; Dispatch Mode 0 (wideWrite H=3072) vs Mode 1 (pure AR H=768)
    R4_COLL_S_BITCMP1_B32       29, R_IMM(0)
    R4_S_CBRANCH_SCC1           .mode1_start

; ============================================================================
; MODE 0: Contiguous-Slice SYS_BYPASS INT8 P2P-Push AR + WideWrite (H=3072)
; ============================================================================
    ; Precompute w[0..2] (s36..s38) & ret[0..2] (s39..s41) ONCE
    R4_GLOBAL_LOAD_U16          42, 3, 30, 0
    R4_GLOBAL_LOAD_U16          43, 3, 30, 2
    R4_GLOBAL_LOAD_U16          44, 3, 30, 4
    R4_GLOBAL_LOAD_U16          45, 3, 32, 0
    R4_GLOBAL_LOAD_U16          46, 3, 32, 2
    R4_GLOBAL_LOAD_U16          47, 3, 32, 4
    R4_S_WAIT_LOADCNT           0
%assign _r 0
%rep 3
    R4_V_LSHLREV_B32_E32        (42 + _r), R_IMM(16), (42 + _r)
    R4_V_MUL_F32_LIT            (42 + _r), 0xBFB8AA3B, (42 + _r)
    R4_V_EXP_F32_E32            (42 + _r), R_VSRC(42 + _r)
    R4_V_ADD_F32_E32            (42 + _r), R_F1, (42 + _r)
    R4_V_RCP_F32_E32            (42 + _r), R_VSRC(42 + _r)
    R4_V_MUL_F32_E32            (42 + _r), R_F2, (42 + _r)
    R4_V_READFIRSTLANE_B32      (36 + _r), (42 + _r)
%assign _r (_r + 1)
%endrep
    R4_S_MOV_B32_LIT            42, 0x3DCCCCCD
%assign _r 0
%rep 3
    R4_V_LSHLREV_B32_E32        (45 + _r), R_IMM(16), (45 + _r)
    R4_V_MUL_F32_LIT            (45 + _r), 0x3FB8AA3B, (45 + _r)
    R4_V_EXP_F32_E32            (45 + _r), R_VSRC(45 + _r)
    R4_V_ADD_F32_E32            (45 + _r), R_F1, (45 + _r)
    R4_V_RCP_F32_E32            (45 + _r), R_VSRC(45 + _r)
    R4_V_MUL_F32_E32            (45 + _r), 42, (45 + _r)
    R4_V_SUB_F32_E32            (45 + _r), R_F1, (45 + _r)
    R4_V_READFIRSTLANE_B32      (39 + _r), (45 + _r)
%assign _r (_r + 1)
%endrep

    ; If n == 1 (TP1), jump straight to FP32 wideWrite
    R4_S_CMP_EQ_U32             14, R_IMM(1)
    R4_S_CBRANCH_SCC1           .m0_tp1_ww

    ; --- Phase 1: Quantize & Stream contiguous rows [r_start..r_end) -> peer_q (SYS_BYPASS) + loc_q ---
    ; cur_part (s[48:49]) = part + r_start * 12288
    R4_S_MOV_B32                48, 6
    R4_S_MOV_B32                49, 7
    R4_S_MOV_B32_LIT            24, 12288
    R4_S_MUL_I32                24, 35, 24
    PF_S_ADD64_U32              48, 24

    ; cur_peer_q (s[52:53]) = peer_inbox + r_start * 3072
    ; cur_loc_q  (s[56:57]) = own_inbox + PF_LOC_Q_OFF + r_start * 3072
    R4_S_MOV_B32_LIT            24, 3072
    R4_S_MUL_I32                24, 35, 24
    R4_S_MOV_B32                52, 8
    R4_S_MOV_B32                53, 9
    PF_S_ADD64_U32              52, 24
    R4_S_MOV_B32                56, 10
    R4_S_MOV_B32                57, 11
    R4_S_MOV_B32_LIT            25, PF_LOC_Q_OFF
    PF_S_ADD64_U32              56, 25
    PF_S_ADD64_U32              56, 24

    ; cur_peer_sc (s[58:59]) = peer_inbox + PF_SC_OFF + r_start * 96
    ; cur_loc_sc  (s[60:61]) = own_inbox  + PF_LOC_SC_OFF + r_start * 96
    R4_S_MOV_B32_LIT            24, 96
    R4_S_MUL_I32                24, 35, 24
    R4_S_MOV_B32                58, 8
    R4_S_MOV_B32                59, 9
    R4_S_MOV_B32_LIT            25, PF_SC_OFF
    PF_S_ADD64_U32              58, 25
    PF_S_ADD64_U32              58, 24
    R4_S_MOV_B32                60, 10
    R4_S_MOV_B32                61, 11
    R4_S_MOV_B32_LIT            25, PF_LOC_SC_OFF
    PF_S_ADD64_U32              60, 25
    PF_S_ADD64_U32              60, 24

    R4_S_MOV_B32_LIT            51, 12288           ; stride 1 row part
    R4_S_MOV_B32_LIT            54, 3072            ; stride 1 row q
    R4_S_MOV_B32_LIT            62, 96              ; stride 1 row sc
    R4_S_MOV_B32                26, R_IMM(0)        ; loc_row = 0..n_rows-1
    R4_V_MOV_B32_E32            42, R_VSRC(41)      ; v42 = lds_sc_off = wave*4 (advances by +96/row)

.m0_push_lp:
    R4_GLOBAL_LOAD_B128         16, 1, 48, 0
    R4_GLOBAL_LOAD_B128         20, 1, 48, 4096
    R4_GLOBAL_LOAD_B128         24, 1, 48, 8192
    R4_S_WAIT_LOADCNT           0

    QUANT_I8_128                16, 28, 31          ; chunk 0: q -> v28, sc -> v31
    QUANT_I8_128                20, 29, 32          ; chunk 1: q -> v29, sc -> v32
    QUANT_I8_128                24, 30, 33          ; chunk 2: q -> v30, sc -> v33

    ; Stream 3 x 128B INT8 posted MWrs straight to peer (SYS_BYPASS) + own hot L2
    GLOBAL_STORE_B32_F          2, 28, 52, 0,    R4_COLL_SYS_BYPASS
    GLOBAL_STORE_B32_F          2, 29, 52, 1024, R4_COLL_SYS_BYPASS
    GLOBAL_STORE_B32_F          2, 30, 52, 2048, R4_COLL_SYS_BYPASS
    R4_GLOBAL_STORE_B32         2, 28, 56, 0
    R4_GLOBAL_STORE_B32         2, 29, 56, 1024
    R4_GLOBAL_STORE_B32         2, 30, 56, 2048

    ; Stage scales into LDS (zero PCIe partial writes inside loop)
    R4_V_AND_B32_E32            36, R_IMM(31), 0
    R4_V_CMP_EQ_U32_E32         R_IMM(0), 36
    R4_S_AND_SAVEEXEC_B32       63, S_VCC_LO
    R4_DS_STORE_B32             42, 31, 0
    R4_DS_STORE_B32             42, 32, 32
    R4_DS_STORE_B32             42, 33, 64
    R4_S_MOV_B32                S_EXEC_LO, 63

    R4_V_ADD_NC_U32_E32         42, 62, 42          ; lds_sc_off += 96
    PF_S_ADD64_U32              48, 51
    PF_S_ADD64_U32              52, 54
    PF_S_ADD64_U32              56, 54
    R4_S_ADD_CO_U32             26, 26, R_IMM(1)
    R4_S_CMP_LT_U32             26, 44
    R4_S_CBRANCH_SCC1           .m0_push_lp

    ; Flush ALL n_rows * 24 scales from LDS in 1..2 coalesced 128B bursts
    R4_S_WAIT_DSCNT             0
    R4_S_BARRIER
    R4_S_MUL_I32                27, 44, 62          ; s27 = n_rows * 96 bytes (<= 1536)
    R4_V_CMP_GT_U32_E32         27, 2               ; tid*4 < n_rows*96
    R4_S_AND_SAVEEXEC_B32       63, S_VCC_LO
    R4_DS_LOAD_B32              31, 2, 0
    R4_S_WAIT_DSCNT             0
    GLOBAL_STORE_B32_F          2, 31, 58, 0, R4_COLL_SYS_BYPASS
    R4_GLOBAL_STORE_B32         2, 31, 60, 0
    R4_S_MOV_B32                S_EXEC_LO, 63

    R4_S_MOV_B32_LIT            24, 1024
    R4_S_CMP_LT_U32             24, 27              ; more than 1024B?
    R4_S_CBRANCH_SCC0           .m0_sc_done
    R4_V_ADD_NC_U32_E32         42, 24, 2           ; tid*4 + 1024
    R4_V_CMP_GT_U32_E32         27, 42
    R4_S_AND_SAVEEXEC_B32       63, S_VCC_LO
    R4_DS_LOAD_B32              31, 42, 0
    R4_S_WAIT_DSCNT             0
    GLOBAL_STORE_B32_F          42, 31, 58, 0, R4_COLL_SYS_BYPASS
    R4_GLOBAL_STORE_B32         42, 31, 60, 0
    R4_S_MOV_B32                S_EXEC_LO, 63
.m0_sc_done:

    ; --- Phase 2: Wait for posted MWrs -> 1 Flag Publish + Poll (zero global_wb/inv) ---
    R4_S_WAIT_STORECNT          0
    R4_S_BARRIER

    R4_V_CMP_EQ_U32_E32         R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32       28, S_VCC_LO
    R4_S_CBRANCH_EXECZ          .m0_sync_bar

    R4_S_LSHL_B32               24, 2, R_IMM(2)
    R4_S_MOV_B32_LIT            25, PF_FLAG_OFF
    R4_S_ADD_CO_U32             24, 24, 25
    R4_V_MOV_B32_E32            42, 24
    R4_V_MOV_B32_E32            43, 3
    R4_COLL_GLOBAL_STORE_B32_SYS 42, 43, 8, 0

.m0_poll_flag:
    R4_COLL_GLOBAL_LOAD_B32_SYS 44, 42, 10, 0
    R4_S_WAIT_LOADCNT           0
    R4_V_CMP_EQ_U32_E32         3, 44
    R4_S_CBRANCH_VCCNZ          .m0_sync_bar

    R4_COLL_GLOBAL_LOAD_B32_SYS 44, 3, 12, 0
    R4_COLL_S_GET_REALTIME      22
    R4_S_WAIT_KMCNT             0
    R4_S_SUB_CO_U32             24, 22, 20
    R4_COLL_S_SUB_CO_CI_U32     25, 23, 21
    R4_S_WAIT_LOADCNT           0
    R4_V_CMP_NE_U32_E32         R_IMM(0), 44
    R4_S_CBRANCH_VCCNZ          .m0_sync_bar
    R4_S_CMP_EQ_U32             25, R_IMM(0)
    R4_S_CBRANCH_SCC0           .m0_set_to
    R4_S_CMP_LT_U32             24, 16
    R4_S_CBRANCH_SCC0           .m0_set_to
    R4_COLL_S_SLEEP             1
    R4_S_BRANCH                 .m0_poll_flag

.m0_set_to:
    R4_V_MOV_B32_E32            44, R_IMM(1)
    R4_COLL_GLOBAL_STORE_B32_SYS 3, 44, 12, 0
    R4_S_WAIT_STORECNT          0

.m0_sync_bar:
    R4_S_MOV_B32                S_EXEC_LO, 28
    R4_S_BARRIER

    ; --- Phase 3: Local Read (Peer SYS_BYPASS + Local Hot L2) + WideWrite ---
    R4_S_MOV_B32                46, 4
    R4_S_MOV_B32                47, 5
    R4_S_MOV_B32_LIT            24, 36864
    R4_S_MUL_I32                24, 35, 24
    PF_S_ADD64_U32              46, 24              ; cur_streams

    R4_S_MOV_B32_LIT            24, 3072
    R4_S_MUL_I32                24, 35, 24
    R4_S_MOV_B32                52, 10
    R4_S_MOV_B32                53, 11
    PF_S_ADD64_U32              52, 24              ; cur_own_peer_q
    R4_S_MOV_B32                56, 10
    R4_S_MOV_B32                57, 11
    R4_S_MOV_B32_LIT            25, PF_LOC_Q_OFF
    PF_S_ADD64_U32              56, 25
    PF_S_ADD64_U32              56, 24              ; cur_own_loc_q

    R4_S_MOV_B32_LIT            24, 96
    R4_S_MUL_I32                24, 35, 24
    R4_S_MOV_B32                58, 10
    R4_S_MOV_B32                59, 11
    R4_S_MOV_B32_LIT            25, PF_SC_OFF
    PF_S_ADD64_U32              58, 25
    PF_S_ADD64_U32              58, 24              ; cur_own_peer_sc

    R4_S_MOV_B32_LIT            50, 36864           ; stride 1 row streams
    R4_S_MOV_B32                26, R_IMM(0)        ; loc_row = 0..n_rows-1
    R4_V_MOV_B32_E32            42, R_VSRC(41)      ; v42 = lds_sc_off = wave*4 (local scales STILL in LDS)

.m0_ww_lp:
    GLOBAL_LOAD_B32_F           28, 2,  52, 0,    R4_COLL_SYS_BYPASS
    GLOBAL_LOAD_B32_F           29, 2,  52, 1024, R4_COLL_SYS_BYPASS
    GLOBAL_LOAD_B32_F           30, 2,  52, 2048, R4_COLL_SYS_BYPASS
    GLOBAL_LOAD_B32_F           31, 41, 58, 0,    R4_COLL_SYS_BYPASS
    GLOBAL_LOAD_B32_F           32, 41, 58, 32,   R4_COLL_SYS_BYPASS
    GLOBAL_LOAD_B32_F           33, 41, 58, 64,   R4_COLL_SYS_BYPASS
    R4_GLOBAL_LOAD_B32          43, 2,  56, 0
    R4_GLOBAL_LOAD_B32          44, 2,  56, 1024
    R4_GLOBAL_LOAD_B32          45, 2,  56, 2048
    R4_DS_LOAD_B32              46, 42, 0           ; local sc0 straight from LDS
    R4_DS_LOAD_B32              47, 42, 32          ; local sc1 straight from LDS
    R4_S_WAIT_LOADCNT           0
    R4_S_WAIT_DSCNT             0

    DEQUANT_SUM_I8_4            16, 43, 46, 28, 31
    DEQUANT_SUM_I8_4            20, 44, 47, 29, 32
    R4_DS_LOAD_B32              46, 42, 64          ; local sc2 straight from LDS
    R4_S_WAIT_DSCNT             0
    DEQUANT_SUM_I8_4            24, 45, 46, 30, 33

    R4_COLL_S_BITCMP1_B32       29, R_IMM(1)
    R4_S_CBRANCH_SCC0           .m0_ww_str
    PF_BF16R_N                  16, 12
.m0_ww_str:
%assign _r 0
%rep 3
    R4_GLOBAL_LOAD_B128         4,  1, 46, (_r * 12288 + 0)
    R4_GLOBAL_LOAD_B128         8,  1, 46, (_r * 12288 + 4096)
    R4_GLOBAL_LOAD_B128         12, 1, 46, (_r * 12288 + 8192)
    R4_S_WAIT_LOADCNT           0
%assign _e 0
%rep 12
    R4_V_MUL_F32_E32            (4 + _e), (39 + _r), (4 + _e)
    R4_V_FMAC_F32_E32           (4 + _e), (36 + _r), (16 + _e)
%assign _e (_e + 1)
%endrep
    R4_COLL_GLOBAL_STORE_B128   1, 4,  46, (_r * 12288 + 0)
    R4_COLL_GLOBAL_STORE_B128   1, 8,  46, (_r * 12288 + 4096)
    R4_COLL_GLOBAL_STORE_B128   1, 12, 46, (_r * 12288 + 8192)
%assign _r (_r + 1)
%endrep
    R4_V_ADD_NC_U32_E32         42, 62, 42
    PF_S_ADD64_U32              46, 50
    PF_S_ADD64_U32              52, 54
    PF_S_ADD64_U32              56, 54
    PF_S_ADD64_U32              58, 62
    R4_S_ADD_CO_U32             26, 26, R_IMM(1)
    R4_S_CMP_LT_U32             26, 44
    R4_S_CBRANCH_SCC1           .m0_ww_lp
    R4_S_BRANCH                 .done

    ; TP=1 exact FP32 wideWrite path (no AR)
.m0_tp1_ww:
    R4_S_MOV_B32                46, 4
    R4_S_MOV_B32                47, 5
    R4_S_MOV_B32_LIT            24, 36864
    R4_S_MUL_I32                24, 35, 24
    PF_S_ADD64_U32              46, 24
    R4_S_MOV_B32                48, 6
    R4_S_MOV_B32                49, 7
    R4_S_MOV_B32_LIT            24, 12288
    R4_S_MUL_I32                24, 35, 24
    PF_S_ADD64_U32              48, 24
    R4_S_MOV_B32_LIT            50, 36864
    R4_S_MOV_B32_LIT            51, 12288
    R4_S_MOV_B32                26, R_IMM(0)
.m0_tp1_lp:
    R4_GLOBAL_LOAD_B128         16, 1, 48, 0
    R4_GLOBAL_LOAD_B128         20, 1, 48, 4096
    R4_GLOBAL_LOAD_B128         24, 1, 48, 8192
    R4_S_WAIT_LOADCNT           0
    R4_COLL_S_BITCMP1_B32       29, R_IMM(1)
    R4_S_CBRANCH_SCC0           .m0_tp1_str
    PF_BF16R_N                  16, 12
.m0_tp1_str:
%assign _r 0
%rep 3
    R4_GLOBAL_LOAD_B128         4,  1, 46, (_r * 12288 + 0)
    R4_GLOBAL_LOAD_B128         8,  1, 46, (_r * 12288 + 4096)
    R4_GLOBAL_LOAD_B128         12, 1, 46, (_r * 12288 + 8192)
    R4_S_WAIT_LOADCNT           0
%assign _e 0
%rep 12
    R4_V_MUL_F32_E32            (4 + _e), (39 + _r), (4 + _e)
    R4_V_FMAC_F32_E32           (4 + _e), (36 + _r), (16 + _e)
%assign _e (_e + 1)
%endrep
    R4_COLL_GLOBAL_STORE_B128   1, 4,  46, (_r * 12288 + 0)
    R4_COLL_GLOBAL_STORE_B128   1, 8,  46, (_r * 12288 + 4096)
    R4_COLL_GLOBAL_STORE_B128   1, 12, 46, (_r * 12288 + 8192)
%assign _r (_r + 1)
%endrep
    PF_S_ADD64_U32              46, 50
    PF_S_ADD64_U32              48, 51
    R4_S_ADD_CO_U32             26, 26, R_IMM(1)
    R4_S_CMP_LT_U32             26, 44
    R4_S_CBRANCH_SCC1           .m0_tp1_lp
    R4_S_BRANCH                 .done

; ============================================================================
; MODE 1: Contiguous-Slice SYS_BYPASS INT8 Pure AllReduce (H = 768, waves 0..5)
; ============================================================================
.mode1_start:
    R4_S_CMP_EQ_U32             14, R_IMM(1)
    R4_S_CBRANCH_SCC0           .m1_push_init
    R4_S_XOR_B32                24, 4, 6
    R4_S_XOR_B32                25, 5, 7
    R4_S_OR_B32                 24, 24, 25
    R4_S_CMP_EQ_U32             24, R_IMM(0)
    R4_S_CBRANCH_SCC1           .done
    R4_S_BRANCH                 .m1_tp1_copy

.m1_push_init:
    R4_S_MOV_B32                62, R_IMM(24)       ; stride 1 row sc (all waves need it)
    R4_S_MOV_B32                24, R_IMM(24)
    R4_S_MUL_I32                24, 35, 24
    R4_S_MOV_B32                58, 8
    R4_S_MOV_B32                59, 9
    R4_S_MOV_B32_LIT            25, PF_SC_OFF
    PF_S_ADD64_U32              58, 25
    PF_S_ADD64_U32              58, 24              ; cur_peer_sc

    R4_S_CMP_LT_U32             55, R_IMM(6)
    R4_S_CBRANCH_SCC0           .m1_after_push

    R4_S_MOV_B32                48, 6
    R4_S_MOV_B32                49, 7
    R4_S_MOV_B32_LIT            24, 3072
    R4_S_MUL_I32                24, 35, 24
    PF_S_ADD64_U32              48, 24

    R4_S_MOV_B32_LIT            24, 768
    R4_S_MUL_I32                24, 35, 24
    R4_S_MOV_B32                52, 8
    R4_S_MOV_B32                53, 9
    PF_S_ADD64_U32              52, 24
    R4_S_MOV_B32                56, 10
    R4_S_MOV_B32                57, 11
    R4_S_MOV_B32_LIT            25, PF_LOC_Q_OFF
    PF_S_ADD64_U32              56, 25
    PF_S_ADD64_U32              56, 24

    R4_S_MOV_B32_LIT            51, 3072
    R4_S_MOV_B32_LIT            54, 768
    R4_S_MOV_B32                26, R_IMM(0)
    R4_V_MOV_B32_E32            42, R_VSRC(41)

.m1_push_lp:
    R4_GLOBAL_LOAD_B128         16, 1, 48, 0
    R4_S_WAIT_LOADCNT           0
    QUANT_I8_128                16, 28, 31
    GLOBAL_STORE_B32_F          2, 28, 52, 0, R4_COLL_SYS_BYPASS
    R4_GLOBAL_STORE_B32         2, 28, 56, 0

    R4_V_AND_B32_E32            36, R_IMM(31), 0
    R4_V_CMP_EQ_U32_E32         R_IMM(0), 36
    R4_S_AND_SAVEEXEC_B32       63, S_VCC_LO
    R4_DS_STORE_B32             42, 31, 0
    R4_S_MOV_B32                S_EXEC_LO, 63

    R4_V_ADD_NC_U32_E32         42, 62, 42
    PF_S_ADD64_U32              48, 51
    PF_S_ADD64_U32              52, 54
    PF_S_ADD64_U32              56, 54
    R4_S_ADD_CO_U32             26, 26, R_IMM(1)
    R4_S_CMP_LT_U32             26, 44
    R4_S_CBRANCH_SCC1           .m1_push_lp

.m1_after_push:
    R4_S_WAIT_DSCNT             0
    R4_S_BARRIER
    ; Coalesced scale burst (n_rows * 24 bytes <= 384 B -> 1 single coalesced store)
    R4_S_MUL_I32                27, 44, 62
    R4_V_CMP_GT_U32_E32         27, 2
    R4_S_AND_SAVEEXEC_B32       63, S_VCC_LO
    R4_DS_LOAD_B32              31, 2, 0
    R4_S_WAIT_DSCNT             0
    GLOBAL_STORE_B32_F          2, 31, 58, 0, R4_COLL_SYS_BYPASS
    R4_S_MOV_B32                S_EXEC_LO, 63

    R4_S_WAIT_STORECNT          0
    R4_S_BARRIER

    R4_V_CMP_EQ_U32_E32         R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32       28, S_VCC_LO
    R4_S_CBRANCH_EXECZ          .m1_sync_bar

    R4_S_LSHL_B32               24, 2, R_IMM(2)
    R4_S_MOV_B32_LIT            25, PF_FLAG_OFF
    R4_S_ADD_CO_U32             24, 24, 25
    R4_V_MOV_B32_E32            42, 24
    R4_V_MOV_B32_E32            43, 3
    R4_COLL_GLOBAL_STORE_B32_SYS 42, 43, 8, 0

.m1_poll_flag:
    R4_COLL_GLOBAL_LOAD_B32_SYS 44, 42, 10, 0
    R4_S_WAIT_LOADCNT           0
    R4_V_CMP_EQ_U32_E32         3, 44
    R4_S_CBRANCH_VCCNZ          .m1_sync_bar

    R4_COLL_GLOBAL_LOAD_B32_SYS 44, 3, 12, 0
    R4_COLL_S_GET_REALTIME      22
    R4_S_WAIT_KMCNT             0
    R4_S_SUB_CO_U32             24, 22, 20
    R4_COLL_S_SUB_CO_CI_U32     25, 23, 21
    R4_S_WAIT_LOADCNT           0
    R4_V_CMP_NE_U32_E32         R_IMM(0), 44
    R4_S_CBRANCH_VCCNZ          .m1_sync_bar
    R4_S_CMP_EQ_U32             25, R_IMM(0)
    R4_S_CBRANCH_SCC0           .m1_set_to
    R4_S_CMP_LT_U32             24, 16
    R4_S_CBRANCH_SCC0           .m1_set_to
    R4_COLL_S_SLEEP             1
    R4_S_BRANCH                 .m1_poll_flag

.m1_set_to:
    R4_V_MOV_B32_E32            44, R_IMM(1)
    R4_COLL_GLOBAL_STORE_B32_SYS 3, 44, 12, 0
    R4_S_WAIT_STORECNT          0

.m1_sync_bar:
    R4_S_MOV_B32                S_EXEC_LO, 28
    R4_S_BARRIER

    R4_S_CMP_LT_U32             55, R_IMM(6)
    R4_S_CBRANCH_SCC0           .done

    R4_S_MOV_B32                46, 4
    R4_S_MOV_B32                47, 5
    R4_S_MOV_B32_LIT            24, 3072
    R4_S_MUL_I32                24, 35, 24
    PF_S_ADD64_U32              46, 24

    R4_S_MOV_B32_LIT            24, 768
    R4_S_MUL_I32                24, 35, 24
    R4_S_MOV_B32                52, 10
    R4_S_MOV_B32                53, 11
    PF_S_ADD64_U32              52, 24
    R4_S_MOV_B32                56, 10
    R4_S_MOV_B32                57, 11
    R4_S_MOV_B32_LIT            25, PF_LOC_Q_OFF
    PF_S_ADD64_U32              56, 25
    PF_S_ADD64_U32              56, 24

    R4_S_MOV_B32                24, R_IMM(24)
    R4_S_MUL_I32                24, 35, 24
    R4_S_MOV_B32                58, 10
    R4_S_MOV_B32                59, 11
    R4_S_MOV_B32_LIT            25, PF_SC_OFF
    PF_S_ADD64_U32              58, 25
    PF_S_ADD64_U32              58, 24

    R4_S_MOV_B32                26, R_IMM(0)
    R4_V_MOV_B32_E32            42, R_VSRC(41)
.m1_rd_lp:
    GLOBAL_LOAD_B32_F           28, 2,  52, 0, R4_COLL_SYS_BYPASS
    GLOBAL_LOAD_B32_F           31, 41, 58, 0, R4_COLL_SYS_BYPASS
    R4_GLOBAL_LOAD_B32          43, 2,  56, 0
    R4_DS_LOAD_B32              46, 42, 0
    R4_S_WAIT_LOADCNT           0
    R4_S_WAIT_DSCNT             0
    DEQUANT_SUM_I8_4            16, 43, 46, 28, 31
    R4_COLL_GLOBAL_STORE_B128   1, 16, 46, 0
    R4_V_ADD_NC_U32_E32         42, 62, 42
    PF_S_ADD64_U32              46, 51
    PF_S_ADD64_U32              52, 54
    PF_S_ADD64_U32              56, 54
    PF_S_ADD64_U32              58, 62
    R4_S_ADD_CO_U32             26, 26, R_IMM(1)
    R4_S_CMP_LT_U32             26, 44
    R4_S_CBRANCH_SCC1           .m1_rd_lp
    R4_S_BRANCH                 .done

.m1_tp1_copy:
    R4_S_CMP_LT_U32             55, R_IMM(6)
    R4_S_CBRANCH_SCC0           .done
    R4_S_MOV_B32                46, 4
    R4_S_MOV_B32                47, 5
    R4_S_MOV_B32                48, 6
    R4_S_MOV_B32                49, 7
    R4_S_MOV_B32_LIT            24, 3072
    R4_S_MUL_I32                24, 35, 24
    PF_S_ADD64_U32              46, 24
    PF_S_ADD64_U32              48, 24
    R4_S_MOV_B32_LIT            51, 3072
    R4_S_MOV_B32                26, R_IMM(0)
.m1_tp1_lp:
    R4_GLOBAL_LOAD_B128         16, 1, 48, 0
    R4_S_WAIT_LOADCNT           0
    R4_COLL_GLOBAL_STORE_B128   1, 16, 46, 0
    PF_S_ADD64_U32              46, 51
    PF_S_ADD64_U32              48, 51
    R4_S_ADD_CO_U32             26, 26, R_IMM(1)
    R4_S_CMP_LT_U32             26, 44
    R4_S_CBRANCH_SCC1           .m1_tp1_lp

.done:
    R4_S_WAIT_STORECNT          0
    R4_S_ENDPGM
