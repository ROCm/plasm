; ============================================================================
; kernels/k_cb_moe_quant_gather_ergo.asm
; Ergo serve (--moe-asm): MXFP8 quantization of the MoE input fused with the
; expert-tile gather. Replaces k_cb_quant_mxfp8_bf16_ergo (B3t) + k_cb_moe_gather_x_ergo
; (B5a); runs after the routing tables (tok_tile_slot, tile_tok_ids, meta) exist.
;
;   x_bf16 [M, 8192]  ->  xg [rows, 8192] e4m3 + xgs [rows, 256] e8m0 in tile order
;
; Token workgroup m < NQ = max(M, M_prev): quantizes row m (the rule and the
; instruction sequence of k_cb_quant_mxfp8_bf16_ergo: bitwise the same codes) and
; stores it into each slot s = tok_tile_slot[8 m + k] with 0 <= s < nlive * BM
; (nlive = min(meta[0], max_tiles)): one read of the bf16 row, up to 8 row writes.
;
; Pad rows hold X = 0, XS = 0x7F. With a slot list (prev_in / prev_out != 0) the kernel
; keeps the invariant "every row of xg / xgs that is not a live slot holds the pad value"
; (the host fills xg = 0, xgs = 0x7F once): prev_in[8 m + k] is the live slot of pick
; (m, k) in the dispatch before (-1 none), M_prev its row count; prev_out gets this
; dispatch's list (rows NQ; -1 past M). prev_in != prev_out (the host swaps two).
;   mode bit 0 = 1 "pad":    tile workgroups write every pad slot of the live tiles (as
;                            the gather); token workgroups zero their prev slots at or
;                            past nlive * BM.
;   mode bit 0 = 0 "sticky": no pad-slot pass; token workgroups zero each prev slot that
;                            is not live now. Pad writes = rows that stopped being live.
; Without lists (prev_in = prev_out = 0) and mode 1 the result is the gather's exactly
; (rows past nlive * BM untouched).
; tilecnt[t] = live rows of tile t, t < nlive (both modes).
;
; ready != 0 (barrier-free hand-over to the up GEMM: ergo_asm_moe_up_sx, gen_moe_ksp.py QG=1;
; ergo_moe_asm.inc): every row
; store is device scope; after s_wait_storecnt 0 + a workgroup barrier (token workgroups)
; or s_wait_storecnt 0 (pad-pass waves) the writer stores, at device scope,
;   ready[s] = epoch               for each live row s it wrote,
;   ready[s] = epoch | 0x80000000  for each row it padded (zeroed or pad pass).
; The host gives epoch = last epoch + 1 (consecutive, 2 <= epoch < 2^31; ready starts 0).
; A consumer of tile t may read its rows once, for every row s of the tile,
;   tiletok[s] >= 0:  ready[s] == epoch
;   tiletok[s] <  0:  ready[s] != epoch - 1   (a row live in the dispatch before is
;                                              zeroed in this one: wait for it)
; The workgroup never waits on anything outside itself.
;
; Kernarg (128 B):
;   +0x00 u64 x_bf16   (bf16 [M, 8192])
;   +0x08 u64 tokslot  (i32 [M, 8], tile row of pick (m, k) or -1)
;   +0x10 u64 tiletok  (i32 [max_tiles * BM], -1 = pad)
;   +0x18 u64 meta     (i32, meta[0] = live tiles)
;   +0x20 u64 xg       (u8 [n_rows, 8192])
;   +0x28 u64 xgs      (u8 [n_rows, 256])
;   +0x30 u64 tilecnt  (i32 [max_tiles])
;   +0x38 u64 prev_in  (i32 [M_prev * 8]) or 0
;   +0x40 u64 ready    (u32 [n_rows]) or 0
;   +0x48 u32 M
;   +0x4C u32 M_prev   (ignored when prev_in = 0)
;   +0x50 u32 log2bm   (5 or 6)
;   +0x54 u32 max_tiles
;   +0x58 u32 epoch
;   +0x5C u32 n_rows   (capacity of xg / xgs / ready: no store at or past it)
;   +0x60 u64 prev_out (i32 [NQ * 8]) or 0
;   +0x68 u32 mode     (bit 0: pad pass)
;   +0x6C u32 _pad
;   +0x70 u64 xq_out   (u8 [M, 8192]) or 0: also the token-order codes (the B3t output, for other readers)
;   +0x78 u64 xs_out   (u8 [M, 256]), used when xq_out != 0
; Launch: block_x = 256 (8 waves), grid = NQ + NT workgroups,
;   NQ = max(M, prev_in ? M_prev : 0), NT = (mode & 1) ? max_tiles : ceil(max_tiles / 8).
; lds_bytes = 8192 (the descriptor's), 96 VGPRs.
;
; Registers (token path): v0 tid, v1 tid*64, v2 tid*32, v3 lane*4, v[4:19] bf16,
; v[20:51] f32, v52 amax, v53 u, v54 mant, v55 e, v56 2^(127-e), v[58:65] codes,
; v[66:69] 0, v70 0x7F7F7F7F, v71 list / flag data, v72 flag addresses, v73 1024 wave + 16 lane,
; v[80:87] the codes in store order.
; s[4:27], s[64:67] kernargs, s2 wg id, s3 wave, s28 nlive, s29 live-slot limit, s30 NQ,
; s[40:47] new slots (-1 none), s[48:55] slots to zero (-1 none), s[56:63] tiletok of prev.
; ============================================================================
bits 64
%include "gfx1250_ext.inc"

%define WAIT_VA_VDST    G1250_S_WAIT_ALU 0x0f9f     ; depctr_va_vdst(0)
%define WAIT_VA_SDST    G1250_S_WAIT_ALU 0xf1fd     ; depctr_va_sdst(0) va_vcc(0): VALU SGPR -> SALU
%define WAIT_SA_SDST    G1250_S_WAIT_ALU 0xfffe     ; depctr_sa_sdst(0)

%define S_X        4
%define S_TSLOT    6
%define S_TTOK     8
%define S_META     10
%define S_XG       12
%define S_XGS      14
%define S_TCNT     16
%define S_PREV     18
%define S_READY    20
%define S_M        22
%define S_MPREV    23
%define S_LOG2BM   24
%define S_MAXT     25
%define S_EPOCH    26
%define S_NROWS    27
%define S_POUT     64
%define S_MODE     66
%define S_XQO      68
%define S_XSO      70

%ifndef STRIDED
; default: the codes are restaged through LDS (8 KB a workgroup) so that every b128 row store covers 512
; contiguous bytes (lane L: bytes 16 L, 512 + 16 L of its wave's 1 KB). -DSTRIDED: thread t stores its own
; 32 bytes (two b128 at a 32-byte lane stride, as k_cb_quant_mxfp8_bf16_ergo): 1.1 - 1.7x slower at M >= 1024.
%define CA   73
%define CO2  512
%define VLO  80
%define VHI  84
GFX1250_KERNEL_DESC 256, 128, 8192, 96, 0, 0x80
%else
%define CA   2
%define CO2  16
%define VLO  58
%define VHI  62
GFX1250_KERNEL_DESC 256, 128, 0, 80, 0, 0x80
%endif
times (256 - 64) db 0

    ; Triton prologue of the quantizer (WAVE_MODE bits 25 and 23 as ergo_ag_consume_mx sets them)
    G1250_S_SETREG_IMM32_B32 HWREG(1, 25, 1), 0x1
    G1250_S_SETREG_IMM32_B32 HWREG(1, 23, 1), 0x1

    G1250_S_LOAD_B256    4, 0, 0                    ; x, tokslot, tiletok, meta
    G1250_S_LOAD_B256    12, 0, 0x20                ; xg, xgs, tilecnt, prev_in
    G1250_S_LOAD_B256    20, 0, 0x40                ; ready, M, M_prev, log2bm, max_tiles, epoch, n_rows
    G1250_S_LOAD_B256    64, 0, 0x60                ; prev_out, mode, xq_out, xs_out
    G1250_S_MOV_B32      2, S_TTMP9                 ; s2 = workgroup id
    G1250_V_READFIRSTLANE_B32 3, R_VSRC(0)          ; s3 = 32 * wave
    G1250_V_AND_B32_E32  3, R_IMM(31), 0            ; v3 = lane
    G1250_V_LSHLREV_B32_E32 3, R_IMM(2), 3          ; v3 = lane * 4
    G1250_V_LSHLREV_B32_E32 1, R_IMM(6), 0          ; v1 = tid * 64
    G1250_V_LSHLREV_B32_E32 2, R_IMM(5), 0          ; v2 = tid * 32
    G1250_V_MOV_B32_E32  66, R_IMM(0)
    G1250_V_MOV_B32_E32  67, R_IMM(0)
    G1250_V_MOV_B32_E32  68, R_IMM(0)
    G1250_V_MOV_B32_E32  69, R_IMM(0)
    G1250_V_MOV_B32_E32  70, S_LIT32, 0x7f7f7f7f
%ifndef STRIDED
    G1250_V_AND_B32_E32  73, S_LIT32, 0, 0xffffffe0
    G1250_V_ADD_NC_U32_E32 73, R_VSRC(73), 0
    G1250_V_LSHLREV_B32_E32 73, R_IMM(4), 73        ; v73 = 1024 wave + 16 lane
%endif
    G1250_S_WAIT_KMCNT   0
    G1250_S_LOAD_B32     28, S_META, 0              ; s28 = meta[0] (waited for below)
    ; s30 = NQ = max(M, prev_in ? M_prev : 0)
    G1250_S_OR_B32       31, S_PREV, S_PREV + 1
    G1250_S_CMP_LG_U32   31, R_IMM(0)
    G1250_S_CSELECT_B32  S_MPREV, S_MPREV, R_IMM(0)
    G1250_S_MAX_U32      30, S_M, S_MPREV
    WAIT_VA_SDST                                    ; s3 (v_readfirstlane) -> SALU
    G1250_S_LSHR_B32     3, 3, R_IMM(5)             ; s3 = wave
    G1250_S_CMP_LT_U32   2, 30
    G1250_S_CBRANCH_SCC1 .tok
    G1250_S_BRANCH       .tile

; ============================ token workgroups ============================
.tok:
    ; the bf16 row first (m < M), then the tables
    G1250_S_CMP_LT_U32   2, S_M
    G1250_S_CBRANCH_SCC0 .no_new
    G1250_S_LSHL_B32     34, 2, R_IMM(14)
    G1250_S_LSHR_B32     35, 2, R_IMM(18)
    R4_S_ADD_CO_U32      32, S_X, 34
    G1250_S_ADD_CO_CI_U32 33, S_X + 1, 35
    WAIT_SA_SDST
    WAIT_VA_VDST
    G1250_GLOBAL_LOAD_B128 4,  1, 32, 0
    G1250_GLOBAL_LOAD_B128 8,  1, 32, 16
    G1250_GLOBAL_LOAD_B128 12, 1, 32, 32
    G1250_GLOBAL_LOAD_B128 16, 1, 32, 48
    G1250_S_LSHL_B32     31, 2, R_IMM(5)
    G1250_S_LOAD_B256    40, S_TSLOT, 0, 31         ; s[40:47] = tokslot[8 m ..]
    G1250_S_BRANCH       .new_done
.no_new:
    %assign _k 0
    %rep 8
    G1250_S_MOV_B32      (40 + _k), R_NEG(1)
    %assign _k _k + 1
    %endrep
.new_done:
    G1250_S_CMP_LT_U32   2, S_MPREV
    G1250_S_CBRANCH_SCC0 .no_prev
    G1250_S_LSHL_B32     31, 2, R_IMM(5)
    G1250_S_LOAD_B256    48, S_PREV, 0, 31          ; s[48:55] = prev_in[8 m ..]
    G1250_S_BRANCH       .prev_done
.no_prev:
    %assign _k 0
    %rep 8
    G1250_S_MOV_B32      (48 + _k), R_NEG(1)
    %assign _k _k + 1
    %endrep
.prev_done:
    G1250_S_WAIT_KMCNT   0
    G1250_S_MIN_U32      28, 28, S_MAXT             ; nlive
    G1250_S_LSHL_B32     29, 28, S_LOG2BM           ; live-slot limit nlive * BM ...
    G1250_S_MIN_U32      29, 29, S_NROWS            ; ... within the buffer
    ; new slots: keep s only if s < nlive * BM (unsigned: -1 fails)
    %assign _k 0
    %rep 8
    G1250_S_CMP_LT_U32   (40 + _k), 29
    G1250_S_CSELECT_B32  (40 + _k), (40 + _k), R_NEG(1)
    %assign _k _k + 1
    %endrep
    G1250_S_AND_B32      31, S_MODE, R_IMM(1)
    G1250_S_CMP_LG_U32   31, R_IMM(0)
    G1250_S_CBRANCH_SCC1 .prev_pad
    ; sticky: s[56+k] = tiletok[p] (p < nlive * BM; else tiletok[0], unused)
    %assign _k 0
    %rep 8
    G1250_S_CMP_LT_U32   (48 + _k), 29
    G1250_S_CSELECT_B32  31, (48 + _k), R_IMM(0)
    G1250_S_LSHL_B32     31, 31, R_IMM(2)
    G1250_S_LOAD_B32     (56 + _k), S_TTOK, 0, 31
    %assign _k _k + 1
    %endrep
    G1250_S_BRANCH       .prev_issued
.prev_pad:
    ; pad mode: the pad pass rewrites every non-live slot below nlive * BM -> "live" there
    %assign _k 0
    %rep 8
    G1250_S_MOV_B32      (56 + _k), R_IMM(0)
    %assign _k _k + 1
    %endrep
.prev_issued:

    ; ---- this dispatch's list (prev_out, wave 0, lanes 0..7) ----
    G1250_S_OR_B32       31, S_POUT, S_POUT + 1
    G1250_S_CMP_LG_U32   31, R_IMM(0)
    G1250_S_CBRANCH_SCC0 .list_done
    G1250_S_CMP_LG_U32   3, R_IMM(0)
    G1250_S_CBRANCH_SCC1 .list_done
    %assign _k 0
    %rep 8
    G1250_V_WRITELANE_B32 71, (40 + _k), R_IMM(_k)
    %assign _k _k + 1
    %endrep
    G1250_S_LSHL_B32     34, 2, R_IMM(5)
    R4_S_ADD_CO_U32      32, S_POUT, 34
    G1250_S_ADD_CO_CI_U32 33, S_POUT + 1, R_IMM(0)
    G1250_S_MOV_B32      S_EXEC_LO, S_LIT32, 0xff
    WAIT_SA_SDST
    WAIT_VA_VDST
    G1250_GLOBAL_STORE_B32 3, 71, 32, 0
    G1250_S_MOV_B32      S_EXEC_LO, R_NEG(1)
.list_done:

    G1250_S_CMP_LT_U32   2, S_M
    G1250_S_CBRANCH_SCC0 .zero                      ; m >= M: nothing to quantize

    ; ---- quantize row m (k_cb_quant_mxfp8_bf16_ergo) ----
    G1250_S_WAIT_LOADCNT 0
    %assign _j 0
    %rep 16
    G1250_V_LSHLREV_B32_E32 (20 + 2*_j), R_IMM(16), (4 + _j)
    G1250_V_AND_B32_E32     (21 + 2*_j), S_LIT32, (4 + _j), 0xffff0000
    %assign _j _j + 1
    %endrep

    G1250_V_MAX3_NUM_F32 52, R_VSRC(20), R_VSRC(21), R_VSRC(22), V3_ABS(7)
    %assign _i 23
    %rep 14
    G1250_V_MAX3_NUM_F32 52, R_VSRC(52), R_VSRC(_i), R_VSRC(_i + 1), V3_ABS(6)
    %assign _i _i + 2
    %endrep
    G1250_V_MAX_NUM_F32_E64 52, R_VSRC(52), R_VSRC(51), R_IMM(0), V3_ABS(2)

    G1250_V_MUL_F32_E32  53, S_LIT32, 52, 0x3b124925
    G1250_V_AND_B32_E32  54, S_LIT32, 53, 0x7fffff
    G1250_V_BFE_U32      55, R_VSRC(53), R_IMM(23), R_IMM(8)
    G1250_V_CMP_NE_U32_E32 R_IMM(0), 54                         ; vcc = mant != 0
    G1250_V_CMP_GT_U32_E64 31, S_LIT32, R_VSRC(55), R_IMM(0), 0, 0xfe   ; s31 = e < 254
    G1250_S_AND_B32      S_VCC_LO, S_VCC_LO, 31
    G1250_V_ADD_CO_CI_U32_E64 55, S_NULL, R_IMM(0), R_VSRC(55), S_VCC_LO
    G1250_V_MAX_U32_E32  55, R_IMM(1), 55
    G1250_V_LSHLREV_B32_E32 56, R_IMM(23), 55
    G1250_V_SUB_NC_U32_E32 56, S_LIT32, 56, 0x7f000000          ; (254 - e) << 23

    %assign _i 0
    %rep 32
    G1250_V_MUL_F32_E32  (20 + _i), R_VSRC(56), (20 + _i)
    %assign _i _i + 1
    %endrep

    %assign _k 0
    %rep 4
    G1250_V_CVT_SCALEF32_PK8_FP8_F32 (58 + 2*_k), R_VSRC(20 + 8*_k), R_F1, R_IMM(0)
    %assign _k _k + 1
    %endrep
    WAIT_VA_VDST                                    ; codes, v55 (VALU) -> VMEM store data
%ifndef STRIDED
    G1250_DS_STORE_B128  2, 58, 0
    G1250_DS_STORE_B128  2, 62, 16
    G1250_S_WAIT_DSCNT   0
    G1250_DS_LOAD_B128   80, 73, 0
    G1250_DS_LOAD_B128   84, 73, 512
    G1250_S_WAIT_DSCNT   0
%endif

    ; ---- live rows: up to 8 copies ----
%macro STORE_ROW 5  ; sslot, vlo, vhi, vscale, cpol
    G1250_S_CMP_LT_I32   %1, R_IMM(0)
    G1250_S_CBRANCH_SCC1 %%skip
    G1250_S_LSHL_B32     34, %1, R_IMM(13)
    G1250_S_LSHR_B32     35, %1, R_IMM(19)
    R4_S_ADD_CO_U32      32, S_XG, 34
    G1250_S_ADD_CO_CI_U32 33, S_XG + 1, 35
    G1250_S_LSHL_B32     34, %1, R_IMM(8)
    G1250_S_LSHR_B32     35, %1, R_IMM(24)
    R4_S_ADD_CO_U32      36, S_XGS, 34
    G1250_S_ADD_CO_CI_U32 37, S_XGS + 1, 35
    WAIT_SA_SDST
    G1250_GLOBAL_STORE_B128 CA, %2, 32, 0, %5
    G1250_GLOBAL_STORE_B128 CA, %3, 32, CO2, %5
    G1250_GLOBAL_STORE_B8   0, %4, 36, 0, %5
%%skip:
%endmacro
    G1250_S_OR_B32       31, S_READY, S_READY + 1
    G1250_S_CMP_LG_U32   31, R_IMM(0)
    G1250_S_CBRANCH_SCC1 .live_dev
    %assign _k 0
    %rep 8
    STORE_ROW (40 + _k), VLO, VHI, 55, 0
    %assign _k _k + 1
    %endrep
    G1250_S_BRANCH       .xqo
.live_dev:
    %assign _k 0
    %rep 8
    STORE_ROW (40 + _k), VLO, VHI, 55, M_SCOPE_DEV
    %assign _k _k + 1
    %endrep

    ; ---- token-order copy (xq_out != 0) ----
.xqo:
    G1250_S_OR_B32       31, S_XQO, S_XQO + 1
    G1250_S_CMP_LG_U32   31, R_IMM(0)
    G1250_S_CBRANCH_SCC0 .zero
    G1250_S_LSHL_B32     34, 2, R_IMM(13)
    G1250_S_LSHR_B32     35, 2, R_IMM(19)
    R4_S_ADD_CO_U32      32, S_XQO, 34
    G1250_S_ADD_CO_CI_U32 33, S_XQO + 1, 35
    G1250_S_LSHL_B32     34, 2, R_IMM(8)
    G1250_S_LSHR_B32     35, 2, R_IMM(24)
    R4_S_ADD_CO_U32      36, S_XSO, 34
    G1250_S_ADD_CO_CI_U32 37, S_XSO + 1, 35
    WAIT_SA_SDST
    G1250_GLOBAL_STORE_B128 CA, VLO, 32, 0
    G1250_GLOBAL_STORE_B128 CA, VHI, 32, CO2
    G1250_GLOBAL_STORE_B8   0, 55, 36, 0

    ; ---- prev slots that are not live now: pad value ----
    ; zero p iff p < n_rows and not (p < nlive * BM and tiletok[p] >= 0)  (pad mode: tiletok := 0)
.zero:
    G1250_S_WAIT_KMCNT   0
    %assign _k 0
    %rep 8
    G1250_S_CMP_LT_U32   (48 + _k), 29
    G1250_S_CSELECT_B32  31, (56 + _k), R_NEG(1)
    G1250_S_CMP_GE_I32   31, R_IMM(0)
    G1250_S_CSELECT_B32  (48 + _k), R_NEG(1), (48 + _k)
    G1250_S_CMP_LT_U32   (48 + _k), S_NROWS
    G1250_S_CSELECT_B32  (48 + _k), (48 + _k), R_NEG(1)
    %assign _k _k + 1
    %endrep
    WAIT_VA_VDST
    G1250_S_OR_B32       31, S_READY, S_READY + 1
    G1250_S_CMP_LG_U32   31, R_IMM(0)
    G1250_S_CBRANCH_SCC1 .zero_dev
    %assign _k 0
    %rep 8
    STORE_ROW (48 + _k), 66, 66, 70, 0
    %assign _k _k + 1
    %endrep
    G1250_S_BRANCH       .tok_done
.zero_dev:
    %assign _k 0
    %rep 8
    STORE_ROW (48 + _k), 66, 66, 70, M_SCOPE_DEV
    %assign _k _k + 1
    %endrep

    ; ---- ready flags: after every wave's row stores ----
    G1250_S_WAIT_STORECNT 0
    G1250_S_BARRIER_SIGNAL R_NEG(1)
    G1250_S_BARRIER_WAIT 0xffff
    G1250_S_CMP_LG_U32   3, R_IMM(0)
    G1250_S_CBRANCH_SCC1 .tok_done
    ; wave 0: lane k < 8: live slot k -> epoch; lane 8 + k: zeroed slot k -> epoch | 0x80000000
    G1250_S_OR_B32       35, S_EPOCH, S_LIT32, 0x80000000
    G1250_S_MOV_B32      31, R_IMM(0)
    %assign _k 0
    %rep 8
    G1250_V_WRITELANE_B32 72, (40 + _k), R_IMM(_k)
    G1250_V_WRITELANE_B32 71, S_EPOCH, R_IMM(_k)
    G1250_S_CMP_GE_I32   (40 + _k), R_IMM(0)
    G1250_S_CSELECT_B32  34, S_LIT32, R_IMM(0), (1 << _k)
    G1250_S_OR_B32       31, 31, 34
    G1250_V_WRITELANE_B32 72, (48 + _k), R_IMM(8 + _k)
    G1250_V_WRITELANE_B32 71, 35, R_IMM(8 + _k)
    G1250_S_CMP_GE_I32   (48 + _k), R_IMM(0)
    G1250_S_CSELECT_B32  34, S_LIT32, R_IMM(0), (1 << (8 + _k))
    G1250_S_OR_B32       31, 31, 34
    %assign _k _k + 1
    %endrep
    G1250_V_LSHLREV_B32_E32 72, R_IMM(2), 72
    G1250_S_MOV_B32      S_EXEC_LO, 31
    WAIT_SA_SDST
    WAIT_VA_VDST
    G1250_GLOBAL_STORE_B32 72, 71, S_READY, 0, M_SCOPE_DEV
.tok_done:
    G1250_S_ENDPGM

; ============================ tile workgroups ============================
.tile:
    G1250_S_WAIT_KMCNT   0
    G1250_S_MIN_U32      28, 28, S_MAXT             ; nlive
    G1250_S_LSHL_B32     29, 28, S_LOG2BM
    G1250_S_MIN_U32      29, 29, S_NROWS
    G1250_S_SUB_CO_I32   31, 2, 30                  ; s31 = g - NQ
    G1250_S_AND_B32      34, S_MODE, R_IMM(1)
    G1250_S_CMP_LG_U32   34, R_IMM(0)
    G1250_S_CBRANCH_SCC1 .padtile
    ; sticky: wave w counts tile t = 8 (g - NQ) + w
    G1250_S_LSHL_B32     38, 31, R_IMM(3)
    G1250_S_ADD_CO_I32   38, 38, 3                  ; s38 = t
    G1250_S_CMP_LT_U32   38, 28
    G1250_S_CBRANCH_SCC0 .tile_done
    G1250_S_LSHL_B32     39, 38, S_LOG2BM           ; s39 = first slot of tile t
    G1250_S_CMP_LT_U32   39, 29
    G1250_S_CBRANCH_SCC0 .tile_done
    G1250_S_LSHL_B32     34, 39, R_IMM(2)
    R4_S_ADD_CO_U32      32, S_TTOK, 34
    G1250_S_ADD_CO_CI_U32 33, S_TTOK + 1, R_IMM(0)
    WAIT_SA_SDST
    WAIT_VA_VDST
    G1250_GLOBAL_LOAD_B32 74, 3, 32, 0
    G1250_V_MOV_B32_E32  75, R_NEG(1)
    G1250_S_CMP_EQ_U32   S_LOG2BM, R_IMM(5)
    G1250_S_CBRANCH_SCC1 .cnt
    G1250_GLOBAL_LOAD_B32 75, 3, 32, 128
    G1250_S_BRANCH       .cnt

.padtile:
    ; pad: workgroup of tile t = g - NQ; wave w writes the pad rows r = w + 8 i of the tile
    G1250_S_CMP_LT_U32   31, 28
    G1250_S_CBRANCH_SCC0 .tile_done
    G1250_S_LSHL_B32     39, 31, S_LOG2BM           ; s39 = first slot of tile t
    G1250_S_CMP_LT_U32   39, 29
    G1250_S_CBRANCH_SCC0 .tile_done
    G1250_S_LSHL_B32     34, 39, R_IMM(2)
    R4_S_ADD_CO_U32      32, S_TTOK, 34
    G1250_S_ADD_CO_CI_U32 33, S_TTOK + 1, R_IMM(0)
    WAIT_SA_SDST
    WAIT_VA_VDST
    G1250_GLOBAL_LOAD_B32 74, 3, 32, 0
    G1250_V_MOV_B32_E32  75, R_NEG(1)
    G1250_S_CMP_EQ_U32   S_LOG2BM, R_IMM(5)
    G1250_S_CBRANCH_SCC1 .pt_l
    G1250_GLOBAL_LOAD_B32 75, 3, 32, 128
.pt_l:
    G1250_V_LSHLREV_B32_E32 72, R_IMM(2), 3         ; v72 = lane * 16
    G1250_V_LSHLREV_B32_E32 73, R_IMM(1), 3         ; v73 = lane * 8
    G1250_S_WAIT_LOADCNT 0
    G1250_V_CMP_GT_I32_E32 R_IMM(0), 74             ; vcc = (0 > tok): pad rows 0..31
    WAIT_VA_SDST
    G1250_S_MOV_B32      40, S_VCC_LO
    G1250_V_CMP_GT_I32_E32 R_IMM(0), 75             ; rows 32..63 (BM 32: v75 = -1, masked below)
    WAIT_VA_SDST
    G1250_S_MOV_B32      41, S_VCC_LO
    G1250_S_CMP_EQ_U32   S_LOG2BM, R_IMM(5)
    G1250_S_CSELECT_B32  41, R_IMM(0), 41
    G1250_S_LSHL_B32     42, R_IMM(1), S_LOG2BM     ; BM
    ; v[4:7] = 0, v[68:69] = 0x7F7F7F7F (store data)
    G1250_V_MOV_B32_E32  4, R_IMM(0)
    G1250_V_MOV_B32_E32  5, R_IMM(0)
    G1250_V_MOV_B32_E32  6, R_IMM(0)
    G1250_V_MOV_B32_E32  7, R_IMM(0)
    G1250_V_MOV_B32_E32  68, S_LIT32, 0x7f7f7f7f
    G1250_V_MOV_B32_E32  69, S_LIT32, 0x7f7f7f7f
    WAIT_VA_VDST
%macro PAD_ROWS 1  ; cpol
    G1250_S_MOV_B32      45, R_IMM(0)               ; bit i: row w + 8 i written
    %assign _i 0
    %rep 8
    ; r = w + 8 i: pad if bit (r & 31) of s(40 + (r >> 5)) is set
    G1250_S_LSHL_B32     43, R_IMM(1), 3            ; 1 << w (w < 8)
    %if _i < 4
    G1250_S_LSHL_B32     43, 43, R_IMM(8 * _i)
    G1250_S_AND_B32      43, 43, 40
    %else
    G1250_S_LSHL_B32     43, 43, R_IMM(8 * (_i - 4))
    G1250_S_AND_B32      43, 43, 41
    %endif
    G1250_S_CMP_LG_U32   43, R_IMM(0)
    G1250_S_CBRANCH_SCC0 %%pr%[_i]
    G1250_S_ADD_CO_I32   44, 3, R_IMM(8 * _i)
    G1250_S_ADD_CO_I32   44, 44, 39                 ; slot (< nlive * BM: its tile is live)
    G1250_S_LSHL_B32     34, 44, R_IMM(13)
    G1250_S_LSHR_B32     35, 44, R_IMM(19)
    R4_S_ADD_CO_U32      32, S_XG, 34
    G1250_S_ADD_CO_CI_U32 33, S_XG + 1, 35
    G1250_S_LSHL_B32     34, 44, R_IMM(8)
    G1250_S_LSHR_B32     35, 44, R_IMM(24)
    R4_S_ADD_CO_U32      36, S_XGS, 34
    G1250_S_ADD_CO_CI_U32 37, S_XGS + 1, 35
    WAIT_SA_SDST
    %assign _k 0
    %rep 16
    G1250_GLOBAL_STORE_B128 72, 4, 32, (512*_k), %1
    %assign _k _k + 1
    %endrep
    G1250_GLOBAL_STORE_B64 73, 68, 36, 0, %1
    G1250_S_OR_B32       45, 45, S_LIT32, (1 << _i)
%%pr%[_i]:
    %assign _i _i + 1
    %endrep
%endmacro
    G1250_S_OR_B32       34, S_READY, S_READY + 1
    G1250_S_CMP_LG_U32   34, R_IMM(0)
    G1250_S_CBRANCH_SCC1 .pad_dev
    PAD_ROWS 0
    G1250_S_BRANCH       .pad_end
.pad_dev:
    PAD_ROWS M_SCOPE_DEV
    ; flags of the rows written: lane i -> row w + 8 i, epoch | 0x80000000
    G1250_S_WAIT_STORECNT 0
    G1250_V_LSHLREV_B32_E32 77, R_IMM(1), 3         ; lane * 8
    G1250_S_ADD_CO_I32   34, 39, 3                  ; first slot + w
    G1250_V_ADD_NC_U32_E32 77, 34, 77
    G1250_V_LSHLREV_B32_E32 77, R_IMM(2), 77
    G1250_S_OR_B32       35, S_EPOCH, S_LIT32, 0x80000000
    G1250_V_MOV_B32_E32  71, 35
    G1250_S_MOV_B32      S_EXEC_LO, 45
    WAIT_SA_SDST
    WAIT_VA_VDST
    G1250_GLOBAL_STORE_B32 77, 71, S_READY, 0, M_SCOPE_DEV
    G1250_S_MOV_B32      S_EXEC_LO, R_NEG(1)
.pad_end:
    ; wave 0 counts the tile
    G1250_S_CMP_LG_U32   3, R_IMM(0)
    G1250_S_CBRANCH_SCC1 .tile_done

.cnt:
    ; s39 = first slot of the tile; v74 / v75 = its tiletok (v75 = -1 for BM 32)
    G1250_S_WAIT_LOADCNT 0
    G1250_V_CMP_LT_I32_E32 193, 74                  ; vcc = (-1 < tok)
    WAIT_VA_SDST
    G1250_S_BCNT1_I32_B32 37, S_VCC_LO
    G1250_V_CMP_LT_I32_E32 193, 75
    WAIT_VA_SDST
    G1250_S_BCNT1_I32_B32 38, S_VCC_LO
    G1250_S_ADD_CO_I32   37, 37, 38
    G1250_S_LSHR_B32     34, 39, S_LOG2BM
    G1250_S_LSHL_B32     34, 34, R_IMM(2)
    R4_S_ADD_CO_U32      32, S_TCNT, 34
    G1250_S_ADD_CO_CI_U32 33, S_TCNT + 1, R_IMM(0)
    G1250_V_MOV_B32_E32  76, 37
    G1250_V_MOV_B32_E32  74, R_IMM(0)
    G1250_S_MOV_B32      S_EXEC_LO, R_IMM(1)
    WAIT_VA_VDST
    WAIT_SA_SDST
    G1250_GLOBAL_STORE_B32 74, 76, 32, 0
.tile_done:
    G1250_S_ENDPGM

    ; 16 KB instruction-prefetch guard
    times 4096 dd 0xBF800000
