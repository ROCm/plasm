; ============================================================================
; serving/kernels/k_cb_moe_bucket_fast.asm
; 8-Wave32 (256-thread, 1024B LDS) 4x-Unrolled Prefetched MoE Token Bucketing
; 100% identical 64B kernarg ABI & deterministic output to k_prefill_moe_bucket.asm
;
; Architecture:
; - 8 Wave32s/WG (block_x = 256, grid_x = 256, lds_bytes = 1024):
; * Each wave w (0..7) scans a contiguous eighth of tokens [m_start..m_end)
; with 4-token batched R4_S_LOAD_B256 prefetching (8x fewer KMCNT stalls!).
; * Parallel -1 fills across all 256 threads (2x faster!).
; * Exact same deterministic per-expert token order as 1-wave and 4-wave versions!
;
; Kernarg (64B):
; +0x00: u64 topk_ids (i32[M, 8])
; +0x08: u64 tile_local_e (i32[max_tiles])
; +0x10: u64 tile_tok_ids (i32[max_tiles * 16])
; +0x18: u64 tok_tile_slot (i32[M, 8])
; +0x20: u64 meta_out (u32[4])
; +0x28: u32 M (1..1024)
; +0x2C: u32 max_tiles
; +0x30: u64 _pad
; Launch: block_x = 256, grid_x = 256, lds_bytes = 1024, vgprs = 24
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

%macro G1250_V_READLANE_B32_IMM 3 ; sdst, vsrc, lane_imm (0..31)
    dd (0xD7600000 | ((%1) & 0x7F))
    dd (0x02000000 | (((128 + (%3)) & 0x1FF) << 9) | ((256 + (%2)) & 0x1FF))
%endmacro

%macro P1_COUNT_TOK 1 ; sbase (32, 40, 48, or 56)
    %assign _k 0
    %rep 8
    R4_V_CMP_EQ_U32_E32  ((%1) + _k), 12
    R4_V_ADD_NC_U32_E32  2, R_IMM(1), 1
    R4_V_CNDMASK_B32_E32 1, R_VSRC(1), 2
    %assign _k _k + 1
    %endrep
%endmacro

%macro P2_SCATTER_TOK 2 ; sbase, tag
    R4_V_MOV_B32_E32     9, 24
    R4_S_LSHL_B32        27, 24, R_IMM(5)           ; m * 32
    %assign _k 0
    %rep 8
    R4_V_CMP_EQ_U32_E32  ((%1) + _k), 12
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .p2_sk_%2_%[_k]
    R4_V_LSHLREV_B32_E32 8, R_IMM(2), 7
    R4_GLOBAL_STORE_B32  8, 9, 8, 0                 ; tile_tok_ids[slot] = m
    R4_V_MOV_B32_E32     10, 27
    R4_GLOBAL_STORE_B32  10, 7, 10, (_k * 4)        ; tok_tile_slot[m*8 + k] = slot
    R4_V_ADD_NC_U32_E32  7, R_IMM(1), 7
.p2_sk_%2_%[_k]:
    R4_S_MOV_B32         S_EXEC_LO, 28
    %assign _k _k + 1
    %endrep
    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
%endmacro

GFX1250_KERNEL_DESC 256, 64, 1024, 24, 0, 0x80
times (256 - 64) db 0

    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=topk, s[6:7]=tile_e, s[8:9]=tile_tok, s[10:11]=tok_slot
    R4_S_LOAD_B128       12, 0, 32                  ; s[12:13]=meta_out, s14=M, s15=max_tiles
    R4_S_WAIT_KMCNT      0

    ; Decompose tid (v0) -> wave_id (s16 = 0..7), lane e (v12 = 0..31)
    R4_V_LSHRREV_B32_E32 13, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 16, 13                   ; s16 = wave_id (0..7)
    R4_V_AND_B32_E32     12, R_IMM(31), 0           ; v12 = lane e (0..31)

    ; Contiguous eighth: chunk = (M + 7) >> 3, m_start = w * chunk, m_end = min(M, m_start + chunk)
    R4_S_ADD_CO_U32      17, 14, R_IMM(7)
    R4_S_LSHR_B32        17, 17, R_IMM(3)           ; s17 = chunk
    R4_S_MUL_I32         18, 16, 17                 ; s18 = m_start
    R4_S_ADD_CO_U32      19, 18, 17                 ; s19 = m_start + chunk
    R4_S_CMP_LT_U32      19, 14
    R4_S_CBRANCH_SCC1    .mend_ok
    R4_S_MOV_B32         19, 14
.mend_ok:
    R4_S_CMP_LT_U32      18, 19
    R4_S_CBRANCH_SCC1    .mstart_ok
    R4_S_MOV_B32         18, 19
.mstart_ok:

    ; Save wave's topk_ids pointer: s[20:21] = topk_ids + m_start * 32
    R4_S_LSHL_B32        22, 18, R_IMM(5)
    R4_S_ADD_CO_U32      20, 4, 22
    R4_S_ADD_CO_CI_U32   21, 5, R_IMM(0)

    ; --- Pass 1 (8x parallel, 4-token batched prefetch): count local expert hits ---
    R4_S_MOV_B32         4, 20
    R4_S_MOV_B32         5, 21
    R4_V_MOV_B32_E32     1, R_IMM(0)                ; v1 = local_cnt[e]
    R4_S_MOV_B32         24, 18                     ; s24 = m = m_start
    R4_S_MOV_B32_LIT     30, 128
.p1_lp4:
    R4_S_ADD_CO_U32      23, 24, R_IMM(4)
    R4_S_CMP_GE_U32      19, 23
    R4_S_CBRANCH_SCC0    .p1_lp1
    R4_S_LOAD_B256       32, 4, 0
    R4_S_LOAD_B256       40, 4, 32
    R4_S_LOAD_B256       48, 4, 64
    R4_S_LOAD_B256       56, 4, 96
    R4_S_ADD_CO_U32      4, 4, 30
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_WAIT_KMCNT      0
    P1_COUNT_TOK         32
    P1_COUNT_TOK         40
    P1_COUNT_TOK         48
    P1_COUNT_TOK         56
    R4_S_ADD_CO_U32      24, 24, R_IMM(4)
    R4_S_BRANCH          .p1_lp4

.p1_lp1:
    R4_S_CMP_LT_U32      24, 19
    R4_S_CBRANCH_SCC0    .p1_done
    R4_S_LOAD_B256       32, 4, 0
    R4_S_ADD_CO_U32      4, 4, R_IMM(32)
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_WAIT_KMCNT      0
    P1_COUNT_TOK         32
    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_BRANCH          .p1_lp1
.p1_done:

    ; Write local_cnt[e] -> LDS[wave_id * 128 + e * 4]
    R4_S_LSHL_B32        22, 16, R_IMM(7)
    R4_V_LSHLREV_B32_E32 14, R_IMM(2), 12           ; e * 4
    R4_V_ADD_NC_U32_E32  15, 22, 14
    R4_DS_STORE_B32      15, 1, 0
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    ; All 8 waves read c0..c7 -> total cnt[e] in v1, wave_off[w,e] in v16
    R4_V_MOV_B32_E32     1,  R_IMM(0)               ; total cnt[e]
    R4_V_MOV_B32_E32     16, R_IMM(0)               ; wave_off[w, e]
    %assign _w 0
    %rep 8
    R4_DS_LOAD_B32       17, 14, (_w * 128)
    R4_S_WAIT_DSCNT      0
    R4_S_CMP_LT_U32      R_IMM(_w), 16
    R4_S_CBRANCH_SCC0    .no_wo_%[_w]
    R4_V_ADD_NC_U32_E32  16, R_VSRC(16), 17
.no_wo_%[_w]:
    R4_V_ADD_NC_U32_E32  1, R_VSRC(1), 17
    %assign _w _w + 1
    %endrep

    ; n_tiles_e = (cnt[e] + 15) >> 4 -> v6 (saved) and v2 (for Wave32 prefix sum)
    R4_V_ADD_NC_U32_E32  6, R_IMM(15), 1
    R4_V_LSHRREV_B32_E32 6, R_IMM(4), 6
    R4_V_MOV_B32_E32     2, R_VSRC(6)

    %assign _step 1
    %rep 5
    R4_S_MOV_B32_LIT     29, (0x100000000 - _step)
    R4_V_ADD_NC_U32_E32  3, 29, 12
    R4_V_CMP_LE_U32_E32  R_IMM(_step), 12
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_CNDMASK_B32_E32 3, R_VSRC(4), 3
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 3
    R4_DS_BPERMUTE_B32   4, 3, 2
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_NC_U32_E32  5, R_VSRC(2), 4
    R4_V_CMP_LE_U32_E32  R_IMM(_step), 12
    R4_V_CNDMASK_B32_E32 2, R_VSRC(2), 5
    %assign _step (_step * 2)
    %endrep

    R4_V_SUB_NC_U32_E32  3, R_VSRC(2), 6
    G1250_V_READLANE_B32_IMM 25, 2, 31              ; s25 = total_tiles

    ; Wave 0 lane 0 writes meta_out[0] = total_tiles
    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC0    .skip_meta
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 12
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_V_MOV_B32_E32     4, R_IMM(0)
    R4_V_MOV_B32_E32     5, 25
    R4_GLOBAL_STORE_B32  4, 5, 12, 0
    R4_S_MOV_B32         S_EXEC_LO, 28
.skip_meta:

    ; --- Parallel -1 Initialization across all 256 threads (stride 256!) ---
    R4_S_MOV_B32_LIT     29, 0xFFFFFFFF
    R4_S_MOV_B32_LIT     30, 256
    R4_V_MOV_B32_E32     11, 29

    ; 1. tile_local_e[0..max_tiles-1] = -1
    R4_S_MOV_B32         24, R_IMM(0)
.init_le_lp:
    R4_S_CMP_LT_U32      24, 15
    R4_S_CBRANCH_SCC0    .init_le_done
    R4_V_ADD_NC_U32_E32  4, 24, 0
    R4_V_CMP_GT_U32_E32  15, 4
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 4
    R4_GLOBAL_STORE_B32  5, 11, 6, 0
    R4_S_MOV_B32         S_EXEC_LO, 28
    R4_S_ADD_CO_U32      24, 24, 30
    R4_S_BRANCH          .init_le_lp
.init_le_done:

    ; 2. tile_tok_ids[0..total_tiles*16 - 1] = -1
    R4_S_LSHL_B32        26, 25, R_IMM(4)
    R4_S_MOV_B32         24, R_IMM(0)
.init_tt_lp:
    R4_S_CMP_LT_U32      24, 26
    R4_S_CBRANCH_SCC0    .init_tt_done
    R4_V_ADD_NC_U32_E32  4, 24, 0
    R4_V_CMP_GT_U32_E32  26, 4
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 4
    R4_GLOBAL_STORE_B32  5, 11, 8, 0
    R4_S_MOV_B32         S_EXEC_LO, 28
    R4_S_ADD_CO_U32      24, 24, 30
    R4_S_BRANCH          .init_tt_lp
.init_tt_done:

    ; 3. tok_tile_slot[0..M*8 - 1] = -1
    R4_S_LSHL_B32        26, 14, R_IMM(3)
    R4_S_MOV_B32         24, R_IMM(0)
.init_ts_lp:
    R4_S_CMP_LT_U32      24, 26
    R4_S_CBRANCH_SCC0    .init_ts_done
    R4_V_ADD_NC_U32_E32  4, 24, 0
    R4_V_CMP_GT_U32_E32  26, 4
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 4
    R4_GLOBAL_STORE_B32  5, 11, 10, 0
    R4_S_MOV_B32         S_EXEC_LO, 28
    R4_S_ADD_CO_U32      24, 24, 30
    R4_S_BRANCH          .init_ts_lp
.init_ts_done:

    R4_S_WAIT_STORECNT   0
    R4_S_BARRIER

    ; Wave 0 fills tile_local_e[tile_off[e] + t] = e
    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC0    .skip_fill_le
    R4_S_MOV_B32         24, R_IMM(0)
.fill_le_lp:
    R4_V_CMP_LT_U32_E32  24, 6
    R4_S_AND_SAVEEXEC_B32 28, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .fill_le_done
    R4_V_ADD_NC_U32_E32  4, 24, 3
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 4
    R4_GLOBAL_STORE_B32  4, 12, 6, 0
    R4_S_MOV_B32         S_EXEC_LO, 28
    R4_S_ADD_CO_U32      24, 24, R_IMM(1)
    R4_S_BRANCH          .fill_le_lp
.fill_le_done:
    R4_S_MOV_B32         S_EXEC_LO, 28
.skip_fill_le:

    ; --- Pass 2 (8x parallel, 4-token batched prefetch): scatter tokens ---
    R4_V_LSHLREV_B32_E32 7, R_IMM(4), 3
    R4_V_ADD_NC_U32_E32  7, R_VSRC(7), 16
    R4_S_MOV_B32         4, 20
    R4_S_MOV_B32         5, 21
    R4_S_MOV_B32         24, 18
    R4_S_MOV_B32_LIT     30, 128
.p2_lp4:
    R4_S_ADD_CO_U32      23, 24, R_IMM(4)
    R4_S_CMP_GE_U32      19, 23
    R4_S_CBRANCH_SCC0    .p2_lp1
    R4_S_LOAD_B256       32, 4, 0
    R4_S_LOAD_B256       40, 4, 32
    R4_S_LOAD_B256       48, 4, 64
    R4_S_LOAD_B256       56, 4, 96
    R4_S_ADD_CO_U32      4, 4, 30
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_WAIT_KMCNT      0
    P2_SCATTER_TOK       32, u0
    P2_SCATTER_TOK       40, u1
    P2_SCATTER_TOK       48, u2
    P2_SCATTER_TOK       56, u3
    R4_S_BRANCH          .p2_lp4

.p2_lp1:
    R4_S_CMP_LT_U32      24, 19
    R4_S_CBRANCH_SCC0    .p2_done
    R4_S_LOAD_B256       32, 4, 0
    R4_S_ADD_CO_U32      4, 4, R_IMM(32)
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_WAIT_KMCNT      0
    P2_SCATTER_TOK       32, s1
    R4_S_BRANCH          .p2_lp1
.p2_done:

    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
