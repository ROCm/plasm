; ============================================================================
; kernels/k_cb_moe_gather_x_ergo.asm
; Ergo serve: gather the MXFP8 MoE input into expert-tile order (tep4 A8W4 up
; GEMM input contract) and count the live rows of every tile.
;
;   xq [M, 8192] e4m3 + xs [M, 256] e8m0  ->  xg / xgs [max_tiles * BM, ..]
;
; For each slot s < meta[0] * BM: tok = tiletok[s];
;   tok >= 0: xg[s] = xq[tok], xgs[s] = xs[tok]
;   tok <  0: xg[s] = 0 (8192 B of 0x00), xgs[s] = 127 (256 B of 0x7F)
; For each tile t < meta[0]: tilecnt[t] = #{slots of tile t with tiletok >= 0}.
; Slots / tiles at or past meta[0] (clamped to max_tiles) are not written.
;
; Kernarg (64 B):
;   +0x00 u64 xq       (u8 [M, 8192])
;   +0x08 u64 xs       (u8 [M, 256])
;   +0x10 u64 tiletok  (i32 [max_tiles * BM], -1 = pad)
;   +0x18 u64 meta     (i32, meta[0] = live tiles)
;   +0x20 u64 xg       (u8 [max_tiles * BM, 8192])
;   +0x28 u64 xgs      (u8 [max_tiles * BM, 256])
;   +0x30 u64 tilecnt  (i32 [max_tiles])
;   +0x38 u32 log2bm   (5 or 6; BM = 1 << log2bm)
;   +0x3C u32 max_tiles
; Launch: block_x = 256 (8 waves), grid_x = max_tiles * BM / 8 workgroups
; (one wave a slot, 8 consecutive slots a workgroup), lds_bytes = 0, 80 VGPRs.
; BM % 8 == 0, so a workgroup is all live or all dead: dead workgroups exit
; after one scalar load of meta. Wave w of workgroup g owns slot s = 8 g + w:
; lane L moves bytes [16 L + 512 k, +16) of the row, k = 0..15 (b128, every
; instruction a contiguous 512 B), and bytes [8 L, +8) of the scale row (b64).
; The wave of the first slot of a tile (s % BM == 0) also loads the BM tiletok
; words of the tile, ballots tok >= 0 and stores the count (lane 0).
;
; Registers: v0 tid, v1 lane*16, v2 lane*8, v3 lane*4, v[4:67] row data,
; v[68:69] scale data, v[70:71] tiletok of the tile, v72 count;
; s[4:19] kernargs, s2 wg id, s3 wave id, s20 nlive tiles, s21 slot, s25 tok,
; s[28:29] / s[30:31] xg / xgs row, s[32:33] / s[34:35] xq / xs row, s36 slot % BM,
; s[42:43] &tiletok[slot], s[40:41] &tilecnt[t].
; ============================================================================
bits 64
%include "gfx1250_ext.inc"

%define WAIT_VA_VDST    G1250_S_WAIT_ALU 0x0f9f     ; depctr_va_vdst(0)
%define WAIT_VA_SDST    G1250_S_WAIT_ALU 0xf1fd     ; depctr_va_sdst(0) va_vcc(0): VALU SGPR -> SALU
%define WAIT_SA_SDST    G1250_S_WAIT_ALU 0xfffe     ; depctr_sa_sdst(0)

GFX1250_KERNEL_DESC 256, 64, 0, 80, 0, 0x80
times (256 - 64) db 0

    G1250_S_LOAD_B256    4, 0, 0                    ; s[4:5] xq, s[6:7] xs, s[8:9] tiletok, s[10:11] meta
    G1250_S_LOAD_B256    12, 0, 0x20                ; s[12:13] xg, s[14:15] xgs, s[16:17] tilecnt, s18 log2bm, s19 max_tiles
    G1250_S_MOV_B32      2, S_TTMP9                 ; s2 = workgroup id
    G1250_V_READFIRSTLANE_B32 3, R_VSRC(0)          ; s3 = tid of lane 0 (= 32 * wave)
    G1250_V_AND_B32_E32  1, R_IMM(31), 0            ; v1 = lane
    G1250_V_LSHLREV_B32_E32 3, R_IMM(2), 1          ; v3 = lane * 4
    G1250_V_LSHLREV_B32_E32 2, R_IMM(3), 1          ; v2 = lane * 8
    G1250_V_LSHLREV_B32_E32 1, R_IMM(4), 1          ; v1 = lane * 16
    G1250_S_WAIT_KMCNT   0
    G1250_S_LOAD_B32     20, 10, 0                  ; s20 = meta[0]
    G1250_S_LSHL_B32     24, 2, R_IMM(3)            ; s24 = 8 g (first slot of the workgroup)
    G1250_S_WAIT_KMCNT   0
    G1250_S_MIN_U32      20, 20, 19                 ; nlive = min(meta[0], max_tiles)
    G1250_S_LSHL_B32     23, 20, 18                 ; s23 = nlive * BM
    G1250_S_CMP_LT_U32   24, 23
    G1250_S_CBRANCH_SCC1 .live
    G1250_S_ENDPGM
.live:
    WAIT_VA_SDST                                    ; s3 (v_readfirstlane) -> SALU
    G1250_S_LSHR_B32     3, 3, R_IMM(5)             ; s3 = wave
    G1250_S_ADD_CO_I32   21, 24, 3                  ; s21 = slot
    G1250_S_LSHL_B32     26, 21, R_IMM(2)           ; s26 = slot * 4
    G1250_S_LOAD_B32     25, 8, 0, 26               ; s25 = tiletok[slot]
    ; s[42:43] = tiletok + slot * 4 (the tile's words when slot % BM == 0)
    R4_S_ADD_CO_U32      42, 8, 26
    G1250_S_ADD_CO_CI_U32 43, 9, R_IMM(0)
    ; s[28:29] = xg + slot * 8192
    G1250_S_LSHL_B32     26, 21, R_IMM(13)
    G1250_S_LSHR_B32     27, 21, R_IMM(19)
    R4_S_ADD_CO_U32      28, 12, 26
    G1250_S_ADD_CO_CI_U32 29, 13, 27
    ; s[30:31] = xgs + slot * 256
    G1250_S_LSHL_B32     26, 21, R_IMM(8)
    G1250_S_LSHR_B32     27, 21, R_IMM(24)
    R4_S_ADD_CO_U32      30, 14, 26
    G1250_S_ADD_CO_CI_U32 31, 15, 27
    ; s36 = slot & (BM - 1): 0 -> this wave counts the tile
    G1250_S_LSHL_B32     36, R_IMM(1), 18
    G1250_S_SUB_CO_I32   36, 36, R_IMM(1)
    G1250_S_AND_B32      36, 36, 21
    WAIT_VA_VDST                                    ; v1 / v2 / v3 (VALU) -> VMEM address
    G1250_S_CMP_LG_U32   36, R_IMM(0)
    G1250_S_CBRANCH_SCC1 .no_cnt_load
    WAIT_SA_SDST                                    ; s[42:43] (SALU) -> VMEM saddr
    G1250_GLOBAL_LOAD_B32 70, 3, 42, 0              ; tiletok[t BM + lane]
    G1250_S_CMP_EQ_U32   18, R_IMM(5)
    G1250_S_CBRANCH_SCC1 .no_cnt_load
    G1250_GLOBAL_LOAD_B32 71, 3, 42, 128            ; tiletok[t BM + 32 + lane] (BM 64)
.no_cnt_load:
    G1250_S_WAIT_KMCNT   0
    G1250_S_CMP_LT_I32   25, R_IMM(0)
    G1250_S_CBRANCH_SCC1 .pad

    ; s[32:33] = xq + tok * 8192, s[34:35] = xs + tok * 256
    G1250_S_LSHL_B32     26, 25, R_IMM(13)
    G1250_S_LSHR_B32     27, 25, R_IMM(19)
    R4_S_ADD_CO_U32      32, 4, 26
    G1250_S_ADD_CO_CI_U32 33, 5, 27
    G1250_S_LSHL_B32     26, 25, R_IMM(8)
    G1250_S_LSHR_B32     27, 25, R_IMM(24)
    R4_S_ADD_CO_U32      34, 6, 26
    G1250_S_ADD_CO_CI_U32 35, 7, 27
    WAIT_SA_SDST                                    ; s[32:35] (SALU) -> VMEM saddr
    %assign _k 0
    %rep 16
    G1250_GLOBAL_LOAD_B128 (4 + 4*_k), 1, 32, (512*_k)
    %assign _k _k + 1
    %endrep
    G1250_GLOBAL_LOAD_B64 68, 2, 34, 0
    ; loads return in order: store k once at most 16 - k loads are outstanding
    ; (the tile-count loads, if any, are older and so also done)
    %assign _k 0
    %rep 16
    G1250_S_WAIT_LOADCNT (16 - _k)
    G1250_GLOBAL_STORE_B128 1, (4 + 4*_k), 28, (512*_k)
    %assign _k _k + 1
    %endrep
    G1250_S_WAIT_LOADCNT 0
    G1250_GLOBAL_STORE_B64 2, 68, 30, 0
    G1250_S_BRANCH       .count

.pad:
    G1250_V_MOV_B32_E32  4, R_IMM(0)
    G1250_V_MOV_B32_E32  5, R_IMM(0)
    G1250_V_MOV_B32_E32  6, R_IMM(0)
    G1250_V_MOV_B32_E32  7, R_IMM(0)
    G1250_V_MOV_B32_E32  68, S_LIT32, 0x7f7f7f7f
    G1250_V_MOV_B32_E32  69, S_LIT32, 0x7f7f7f7f
    WAIT_VA_VDST                                    ; v[4:7], v[68:69] (VALU) -> VMEM store data
    %assign _k 0
    %rep 16
    G1250_GLOBAL_STORE_B128 1, 4, 28, (512*_k)
    %assign _k _k + 1
    %endrep
    G1250_GLOBAL_STORE_B64 2, 68, 30, 0

.count:
    G1250_S_CMP_LG_U32   36, R_IMM(0)
    G1250_S_CBRANCH_SCC1 .done
    G1250_S_WAIT_LOADCNT 0
    G1250_V_CMP_LT_I32_E32 193, 70                  ; vcc = (-1 < tok) = live
    WAIT_VA_SDST                                    ; vcc (VALU) -> SALU
    G1250_S_BCNT1_I32_B32 37, S_VCC_LO
    G1250_S_CMP_EQ_U32   18, R_IMM(5)
    G1250_S_CBRANCH_SCC1 .cnt_store
    G1250_V_CMP_LT_I32_E32 193, 71
    WAIT_VA_SDST
    G1250_S_BCNT1_I32_B32 38, S_VCC_LO
    G1250_S_ADD_CO_I32   37, 37, 38
.cnt_store:
    ; s[40:41] = tilecnt + (slot >> log2bm) * 4
    G1250_S_LSHR_B32     26, 21, 18
    G1250_S_LSHL_B32     26, 26, R_IMM(2)
    R4_S_ADD_CO_U32      40, 16, 26
    G1250_S_ADD_CO_CI_U32 41, 17, R_IMM(0)
    G1250_V_MOV_B32_E32  72, 37
    G1250_S_MOV_B32      S_EXEC_LO, R_IMM(1)
    WAIT_VA_VDST                                    ; v72 (VALU) -> VMEM store data
    WAIT_SA_SDST                                    ; exec, s[40:41] (SALU) -> VMEM
    G1250_GLOBAL_STORE_B32 3, 72, 40, 0             ; lane 0: v3 = 0
.done:
    G1250_S_ENDPGM

    ; 16 KB instruction-prefetch guard
    times 4096 dd 0xBF800000
