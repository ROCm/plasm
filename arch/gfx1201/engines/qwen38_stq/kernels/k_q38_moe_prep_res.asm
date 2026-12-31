; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; k_q38_moe_prep_res.asm - RDNA4 (gfx1201, auto-translates to gfx1151)
; Zero-Sync Resident GPU MoE Deduplication & Pointer/Rate Table Builder (B=1..4)
;
; Eliminates all 48 per-layer host kfd_sync drains during resident decode and
; MTP speculative verify (and 1 mid-draft sync inside q38_mtp_draft).
;
; Kernarg (128B):
;   +0x00: u64 topk_ids       (u32[B * 10], expert ids 0..511)
;   +0x08: u64 res_va_layer   (u64[512] base VAs for layer; 0 = MTP uniform stride mode)
;   +0x10: u64 meta_layer     (Q38ExpMeta[512] 16B/expert; 0 = MTP mode)
;   +0x18: u64 exp_g_suh      (fp16[512, 2560])
;   +0x20: u64 exp_g_svh      (fp16[512, 640])
;   +0x28: u64 exp_u_suh      (fp16[512, 2560])
;   +0x30: u64 exp_u_svh      (fp16[512, 640])
;   +0x38: u64 exp_d_suh      (fp16[512, 640])
;   +0x40: u64 exp_d_svh      (fp16[512, 2560])
;   +0x48: u64 hs_moe_base    (gtt_hs_va + Q38_HS_MOE_GPTRS_OFF)
;   +0x50: u32 B              (1..4)
;   +0x54: u32 max_u          (B * 10 <= 40)
;   +0x58: u64 mtp_g_va       (MTP mode: gate trellis base VA)
;   +0x60: u64 mtp_u_va       (MTP mode: up trellis base VA)
;   +0x68: u64 mtp_d_va       (MTP mode: down trellis base VA)
;   +0x70: u32 mtp_g_stride   (MTP mode: bytes/expert gate/up)
;   +0x74: u32 mtp_d_stride   (MTP mode: bytes/expert down)
;   +0x78: u32 mtp_n_rate     (MTP mode: 64)
;   +0x7C: u32 reserved
;
; Output layout relative to hs_moe_base (matches qwen38_engine.inc):
;   +0x00000 GPTRS (u64)  +0x02000 UPTRS (u64)  +0x04000 DPTRS (u64)
;   +0x06000 GSUH  (u64)  +0x08000 GSVH  (u64)  +0x0A000 USUH  (u64)
;   +0x0C000 USVH  (u64)  +0x0E000 DSUH  (u64)  +0x10000 DSVH  (u64)
;   +0x12000 GN    (u32)  +0x13000 UN    (u32)  +0x14000 DN    (u32)
;   +0x15000 UCNT  (u32: uniq_mask)             +0x16000 UOFF  (u32: uniq_slots)
;
; Launch: block_x = 32 (1 Wave32), grid_x = 32, lds_bytes = 512, VGPRs = 16
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"

RDNA4_KERNEL_DESC 256, 128, 512, 16, 0, 0x80
times (256 - 64) db 0

; Store 64-bit SGPR pair (%1, %2) at base s[58:59] + v1 (u*8), then advance s[58:59] by s60 (0x2000)
%macro ST_U64_ADV 2
    R4_V_MOV_B32_E32     2, %1
    R4_V_MOV_B32_E32     3, %2
    R4_GLOBAL_STORE_B32  1, 2, 58, 0
    R4_GLOBAL_STORE_B32  1, 3, 58, 4
    R4_S_ADD_CO_U32      58, 58, 60
    R4_S_ADD_CO_CI_U32   59, 59, R_IMM(0)
%endmacro

; Store 32-bit SGPR (%1) at base s[58:59] + v4 (u*4), then advance s[58:59] by s61 (0x1000)
%macro ST_U32_ADV 1
    R4_V_MOV_B32_E32     2, %1
    R4_GLOBAL_STORE_B32  4, 2, 58, 0
    R4_S_ADD_CO_U32      58, 58, 61
    R4_S_ADD_CO_CI_U32   59, 59, R_IMM(0)
%endmacro

    ; Load all 128B kernarg into s[4..35]
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=topk_ids, s[6:7]=res_va, s[8:9]=meta, s[10:11]=g_suh
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=g_svh, s[14:15]=u_suh, s[16:17]=u_svh, s[18:19]=d_suh
    R4_S_LOAD_B256       20, 0, 64                  ; s[20:21]=d_svh, s[22:23]=hs_moe_base, s24=B, s25=max_u, s[26:27]=mtp_g_va
    R4_S_LOAD_B256       28, 0, 96                  ; s[28:29]=mtp_u_va, s[30:31]=mtp_d_va, s32=mtp_g_str, s33=mtp_d_str, s34=mtp_n
    R4_S_WAIT_KMCNT      0

    ; Only lane 0 executes (single wave32, <= 40 entries, < single-WG GPU prep total)
    R4_V_AND_B32_E32     1, R_IMM(31), 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 1
    R4_S_AND_SAVEEXEC_B32 36, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done

    ; ========================================================================
    ; Phase 1: Deduplicate topk_ids[B, 10] into LDS:
    ;   LDS[0..159]   = uniq_e[0..39]
    ;   LDS[160..319] = uniq_mask[0..39]
    ;   LDS[320..479] = uniq_slots[0..39]
    ; ========================================================================
    R4_S_MOV_B32         37, R_IMM(0)               ; s37 = n_uniq = 0
    R4_S_MOV_B32         38, R_IMM(0)               ; s38 = b = 0..B-1
    R4_S_MOV_B32_LIT     39, 511                    ; mask 0..511
.dedup_b:
    R4_S_CMP_LT_U32      38, 24
    R4_S_CBRANCH_SCC0    .dedup_done
    R4_S_MOV_B32         40, R_IMM(0)               ; s40 = slot = 0..9
.dedup_s:
    ; idx = b * 10 + slot
    R4_S_MUL_I32         41, 38, R_IMM(10)
    R4_S_ADD_CO_U32      41, 41, 40
    R4_S_LSHL_B32        41, 41, R_IMM(2)           ; byte offset
    R4_S_ADD_CO_U32      42, 4, 41
    R4_S_ADD_CO_CI_U32   43, 5, R_IMM(0)
    R4_S_LOAD_B32        44, 42, 0                  ; s44 = raw expert id
    R4_S_WAIT_KMCNT      0
    R4_S_AND_B32         44, 44, 39                 ; e = raw & 511

    ; Search existing uniq_e[0..n_uniq-1] in LDS
    R4_S_MOV_B32         45, R_IMM(0)               ; u = 0
.search_lp:
    R4_S_CMP_LT_U32      45, 37
    R4_S_CBRANCH_SCC0    .new_uniq
    R4_V_MOV_B32_E32     5, 45
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 5             ; u * 4
    R4_DS_LOAD_B32       6, 5, 0                    ; uniq_e[u]
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 46, 6
    R4_S_CMP_EQ_U32      46, 44
    R4_S_CBRANCH_SCC1    .found_u
    R4_S_ADD_CO_U32      45, 45, R_IMM(1)
    R4_S_BRANCH          .search_lp

.found_u:
    ; uniq_mask[u] |= (1 << b), uniq_slots[u] |= (slot << (b * 4))
    R4_DS_LOAD_B32       6, 5, 160
    R4_DS_LOAD_B32       7, 5, 320
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 46, 6
    R4_V_READFIRSTLANE_B32 47, 7
    R4_S_LSHL_B32        48, R_IMM(1), 38           ; 1 << b
    R4_S_OR_B32          46, 46, 48
    R4_S_LSHL_B32        49, 38, R_IMM(2)           ; b * 4
    R4_S_LSHL_B32        48, 40, 49                 ; slot << (b * 4)
    R4_S_OR_B32          47, 47, 48
    R4_V_MOV_B32_E32     6, 46
    R4_V_MOV_B32_E32     7, 47
    R4_DS_STORE_B32      5, 6, 160
    R4_DS_STORE_B32      5, 7, 320
    R4_S_WAIT_DSCNT      0
    R4_S_BRANCH          .next_slot

.new_uniq:
    R4_V_MOV_B32_E32     5, 37
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 5             ; n_uniq * 4
    R4_V_MOV_B32_E32     6, 44                      ; e
    R4_S_LSHL_B32        48, R_IMM(1), 38           ; 1 << b
    R4_V_MOV_B32_E32     7, 48                      ; mask
    R4_S_LSHL_B32        49, 38, R_IMM(2)           ; b * 4
    R4_S_LSHL_B32        48, 40, 49                 ; slot << (b * 4)
    R4_V_MOV_B32_E32     8, 48                      ; slots
    R4_DS_STORE_B32      5, 6, 0
    R4_DS_STORE_B32      5, 7, 160
    R4_DS_STORE_B32      5, 8, 320
    R4_S_WAIT_DSCNT      0
    R4_S_ADD_CO_U32      37, 37, R_IMM(1)

.next_slot:
    R4_S_ADD_CO_U32      40, 40, R_IMM(1)
    R4_S_CMP_LT_U32      40, R_IMM(10)
    R4_S_CBRANCH_SCC1    .dedup_s
    R4_S_ADD_CO_U32      38, 38, R_IMM(1)
    R4_S_BRANCH          .dedup_b

.dedup_done:
    ; ========================================================================
    ; Phase 2: Populate GPTRS..DSVH, GN..DN, UCNT(mask), UOFF(slots) for u=0..max_u-1
    ; ========================================================================
    R4_S_MOV_B32_LIT     60, 0x2000                 ; u64 array stride (1024 * 8)
    R4_S_MOV_B32_LIT     61, 0x1000                 ; u32 array stride (1024 * 4)
    R4_S_OR_B32          62, 6, 7                   ; non-zero if trunk resident mode, 0 if MTP
    R4_S_MOV_B32         38, R_IMM(0)               ; u = 0
.fill_lp:
    R4_S_CMP_LT_U32      38, 25                     ; u < max_u?
    R4_S_CBRANCH_SCC0    .done

    R4_V_MOV_B32_E32     4, 38
    R4_V_LSHLREV_B32_E32 4, R_IMM(2), 4             ; v4 = u * 4
    R4_V_LSHLREV_B32_E32 1, R_IMM(1), 4             ; v1 = u * 8

    R4_S_CMP_LT_U32      38, 37                     ; u < n_uniq?
    R4_S_CBRANCH_SCC0    .fill_zero

    ; Load e (s44), mask (s45), slots (s46) from LDS
    R4_DS_LOAD_B32       6, 4, 0
    R4_DS_LOAD_B32       7, 4, 160
    R4_DS_LOAD_B32       8, 4, 320
    R4_S_WAIT_DSCNT      0
    R4_V_READFIRSTLANE_B32 44, 6                    ; e
    R4_V_READFIRSTLANE_B32 45, 7                    ; mask
    R4_V_READFIRSTLANE_B32 46, 8                    ; slots

    R4_S_CMP_EQ_U32      62, R_IMM(0)
    R4_S_CBRANCH_SCC1    .mode_mtp

    ; --- Trunk Resident Mode: load base_va = res_va_layer[e] & meta = meta_layer[e] ---
    R4_S_LSHL_B32        41, 44, R_IMM(3)           ; e * 8
    R4_S_ADD_CO_U32      42, 6, 41
    R4_S_ADD_CO_CI_U32   43, 7, R_IMM(0)
    R4_S_LOAD_B64        48, 42, 0                  ; s[48:49] = base_va (gate_va)

    R4_S_LSHL_B32        41, 44, R_IMM(4)           ; e * 16
    R4_S_ADD_CO_U32      42, 8, 41
    R4_S_ADD_CO_CI_U32   43, 9, R_IMM(0)
    R4_S_LOAD_B128       52, 42, 0                  ; s52={gn,un}, s53={dn,fl}, s54=up_off, s55=dn_off
    R4_S_WAIT_KMCNT      0

    ; up_va -> s[50:51], dn_va -> s[56:57]
    R4_S_ADD_CO_U32      50, 48, 54
    R4_S_ADD_CO_CI_U32   51, 49, R_IMM(0)
    R4_S_ADD_CO_U32      56, 48, 55
    R4_S_ADD_CO_CI_U32   57, 49, R_IMM(0)
    ; Unpack gn (s54), un (s55), dn (s53)
    R4_S_MOV_B32_LIT     41, 0xFFFF
    R4_S_AND_B32         54, 52, 41                 ; gate_n
    R4_S_LSHR_B32        55, 52, R_IMM(16)          ; up_n
    R4_S_AND_B32         53, 53, 41                 ; dn_n
    R4_S_BRANCH          .store_entry

.mode_mtp:
    ; --- MTP Uniform Stride Mode ---
    R4_S_MUL_I32         41, 44, 32                 ; lo(e * mtp_g_stride)
    R4_S_MUL_HI_U32      42, 44, 32                 ; hi
    R4_S_ADD_CO_U32      48, 26, 41
    R4_S_ADD_CO_CI_U32   49, 27, 42                 ; gate_va
    R4_S_ADD_CO_U32      50, 28, 41
    R4_S_ADD_CO_CI_U32   51, 29, 42                 ; up_va
    R4_S_MUL_I32         41, 44, 33                 ; lo(e * mtp_d_stride)
    R4_S_MUL_HI_U32      42, 44, 33
    R4_S_ADD_CO_U32      56, 30, 41
    R4_S_ADD_CO_CI_U32   57, 31, 42                 ; dn_va
    R4_S_MOV_B32         54, 34                     ; gate_n = mtp_n_rate
    R4_S_MOV_B32         55, 34                     ; up_n
    R4_S_MOV_B32         53, 34                     ; dn_n

.store_entry:
    R4_S_MOV_B32         58, 22                     ; walking dst base = hs_moe_base
    R4_S_MOV_B32         59, 23
    ST_U64_ADV           48, 49                     ; GPTRS
    ST_U64_ADV           50, 51                     ; UPTRS
    ST_U64_ADV           56, 57                     ; DPTRS

    ; Scale offsets: off_2560 = e * 5120 (s41), off_640 = e * 1280 (s42)
    R4_S_MOV_B32_LIT     43, 5120
    R4_S_MUL_I32         41, 44, 43
    R4_S_MOV_B32_LIT     43, 1280
    R4_S_MUL_I32         42, 44, 43

    R4_S_ADD_CO_U32      48, 10, 41
    R4_S_ADD_CO_CI_U32   49, 11, R_IMM(0)
    ST_U64_ADV           48, 49                     ; GSUH
    R4_S_ADD_CO_U32      48, 12, 42
    R4_S_ADD_CO_CI_U32   49, 13, R_IMM(0)
    ST_U64_ADV           48, 49                     ; GSVH
    R4_S_ADD_CO_U32      48, 14, 41
    R4_S_ADD_CO_CI_U32   49, 15, R_IMM(0)
    ST_U64_ADV           48, 49                     ; USUH
    R4_S_ADD_CO_U32      48, 16, 42
    R4_S_ADD_CO_CI_U32   49, 17, R_IMM(0)
    ST_U64_ADV           48, 49                     ; USVH
    R4_S_ADD_CO_U32      48, 18, 42
    R4_S_ADD_CO_CI_U32   49, 19, R_IMM(0)
    ST_U64_ADV           48, 49                     ; DSUH
    R4_S_ADD_CO_U32      48, 20, 41
    R4_S_ADD_CO_CI_U32   49, 21, R_IMM(0)
    ST_U64_ADV           48, 49                     ; DSVH

    ST_U32_ADV           54                         ; GN
    ST_U32_ADV           55                         ; UN
    ST_U32_ADV           53                         ; DN
    ST_U32_ADV           45                         ; UCNT (uniq_mask)
    ST_U32_ADV           46                         ; UOFF (uniq_slots)
    R4_S_BRANCH          .fill_nx

.fill_zero:
    ; Unused slot u >= n_uniq: zero GPTRS[u], DPTRS[u], and UCNT[u]
    R4_V_MOV_B32_E32     2, R_IMM(0)
    R4_GLOBAL_STORE_B32  1, 2, 22, 0                ; GPTRS lo = 0
    R4_GLOBAL_STORE_B32  1, 2, 22, 4                ; GPTRS hi = 0
    R4_S_MOV_B32_LIT     41, 0x4000                 ; DPTRS offset
    R4_S_ADD_CO_U32      58, 22, 41
    R4_S_ADD_CO_CI_U32   59, 23, R_IMM(0)
    R4_GLOBAL_STORE_B32  1, 2, 58, 0                ; DPTRS lo = 0 (early break.)
    R4_GLOBAL_STORE_B32  1, 2, 58, 4                ; DPTRS hi = 0
    R4_S_MOV_B32_LIT     41, 0x15000                ; UCNT offset
    R4_S_ADD_CO_U32      58, 22, 41
    R4_S_ADD_CO_CI_U32   59, 23, R_IMM(0)
    R4_GLOBAL_STORE_B32  4, 2, 58, 0                ; UCNT = 0

.fill_nx:
    R4_S_ADD_CO_U32      38, 38, R_IMM(1)
    R4_S_BRANCH          .fill_lp

.done:
    R4_S_ENDPGM
