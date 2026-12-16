; ============================================================================
; minimax_m31/kernels/k_prefix_copy.asm - Multi-plane 256-byte row D2D copy
;
; Copies arbitrary-length token prefixes across 1, 2, or 3 planar buffers and
; n_layers in a single dispatch:
;   - 3 planes (60 layers): target K, V, and index_k caches (256 B/token)
;   - 2 planes (5 layers):  draft ring K and V caches (256 B/token)
;   - 1 plane  (1 layer):   auxiliary tap ring (240 x 256 B/token)
;
; Each Wave32 workgroup copies up to chunk_rows consecutive 256-byte rows
; (32 lanes x 8 bytes = 256 bytes per loop iteration) for one layer.
; Supports arbitrary non-128-aligned token counts down to a single token.
;
; Kernarg (80 B):
;   +0x00: u64 src_base0      (plane 0 source base; required, non-zero)
;   +0x08: u64 dst_base0      (plane 0 dest base; required, non-zero)
;   +0x10: u64 src_base1      (plane 1 source base; 0 to disable plane 1)
;   +0x18: u64 dst_base1      (plane 1 dest base)
;   +0x20: u64 src_base2      (plane 2 source base; 0 to disable plane 2)
;   +0x28: u64 dst_base2      (plane 2 dest base)
;   +0x30: u64 layer_stride_b (bytes between layers, full 64-bit)
;   +0x38: u32 n_chunks       (workgroups per layer)
;   +0x3C: u32 n_layers       (e.g. 60, 5, or 1)
;   +0x40: u32 start_row      (first 256-byte row index)
;   +0x44: u32 total_rows     (number of 256-byte rows to copy)
;   +0x48: u32 chunk_rows     (256-byte rows per workgroup)
;   +0x4C: u32 reserved
;
; Launch: block_x = 32, grid_x = n_chunks * n_layers * 32, lds_bytes = 0, vgprs = 16
; ============================================================================
bits 64
%include "kernels/chunk_attention.inc"

%macro PCOPY_ADD64 3 ; dst_lo (even), a_lo, b_lo
    R4_S_ADD_CO_U32    %1, %2, %3
    R4_S_ADD_CO_CI_U32 (%1)+1, (%2)+1, (%3)+1
%endmacro

%macro PCOPY_STORE_B64 3 ; vaddr, vdata_pair, saddr_pair
    dd (0xEE06C000 | ((%3) & 0x7F)), (((%2) & 0xFF) << 23), ((%1) & 0xFF)
%endmacro

GFX1250_KERNEL_DESC 256, 80, 0, 16, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=s0, s[6:7]=d0, s[8:9]=s1, s[10:11]=d1
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=s2, s[14:15]=d2, s[16:17]=layer_stride, s18=n_chunks, s19=n_layers
    R4_S_LOAD_B128       20, 0, 64                  ; s20=start_row, s21=total_rows, s22=chunk_rows, s23=reserved
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      19, R_IMM(0)
    R4_S_CBRANCH_SCC1    .done
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC1    .done
    R4_S_CMP_EQ_U32      22, R_IMM(0)
    R4_S_CBRANCH_SCC1    .done

    ; chunk_idx (s24) = tgid / n_layers, layer (s25) = tgid % n_layers
    CHUNK_UDIV_MOD       2, 19, 24, 25, 26, 2, 3
    R4_S_CMP_LT_U32      24, 18
    R4_S_CBRANCH_SCC0    .done

    ; row_off (s26) = chunk_idx * chunk_rows; exit if row_off >= total_rows
    R4_S_MUL_I32         26, 24, 22
    R4_S_CMP_LT_U32      26, 21
    R4_S_CBRANCH_SCC0    .done

    ; count (s27) = min(chunk_rows, total_rows - row_off)
    R4_S_SUB_CO_U32      27, 21, 26
    R4_S_CMP_LT_U32      27, 22
    R4_S_CBRANCH_SCC1    .cnt_ok
    R4_S_MOV_B32         27, 22
.cnt_ok:

    ; abs_start_row (s28) = start_row + row_off
    R4_S_ADD_CO_U32      28, 20, 26

    ; byte_off (s[30:31]) = (u64)abs_start_row << 8
    R4_S_LSHL_B32        30, 28, R_IMM(8)
    R4_S_LSHR_B32        31, 28, R_IMM(24)

    ; layer_off (s[32:33]) = (u64)layer * layer_stride_b (full 64-bit)
    R4_S_MUL_I32         32, 25, 16
    CHUNK_S_MUL_HI_U32   33, 25, 16
    R4_S_MUL_I32         34, 25, 17
    R4_S_ADD_CO_U32      33, 33, 34

    ; total_off (s[32:33]) = layer_off + byte_off
    PCOPY_ADD64          32, 32, 30

    ; Plane 0 addresses: s[4:5] = src0 + total_off, s[6:7] = dst0 + total_off
    PCOPY_ADD64          4, 4, 32
    PCOPY_ADD64          6, 6, 32

    R4_V_LSHLREV_B32_E32 1, R_IMM(3), 0             ; v1 = lane * 8 B (32 lanes = 256 B/row)
    R4_S_MOV_B32         36, R_IMM(0)               ; r = 0
    R4_S_MOV_B32_LIT     37, 256                    ; row stride = 256 B

    ; Check if plane 1 is enabled (src_base1 != 0)
    R4_S_OR_B32          38, 8, 9
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC1    .loop_1p

    ; Plane 1 addresses: s[8:9] = src1 + total_off, s[10:11] = dst1 + total_off
    PCOPY_ADD64          8, 8, 32
    PCOPY_ADD64          10, 10, 32

    ; Check if plane 2 is enabled (src_base2 != 0)
    R4_S_OR_B32          38, 12, 13
    R4_S_CMP_EQ_U32      38, R_IMM(0)
    R4_S_CBRANCH_SCC1    .loop_2p

    ; Plane 2 addresses: s[12:13] = src2 + ik_off, s[14:15] = dst2 + ik_off
%ifdef MM_FP8_INDEX_K
    ; FP8 index-K plane uses half layer stride and 128 B/row: ik_off = total_off >> 1
    R4_S_LSHR_B32        40, 32, R_IMM(1)
    R4_S_LSHL_B32        42, 33, R_IMM(31)
    R4_S_OR_B32          40, 40, 42
    R4_S_LSHR_B32        41, 33, R_IMM(1)
    PCOPY_ADD64          12, 12, 40
    PCOPY_ADD64          14, 14, 40
    R4_V_LSHLREV_B32_E32 8, R_IMM(2), 0             ; v8 = lane * 4 B (32 lanes = 128 B/row)
    R4_S_MOV_B32_LIT     42, 128                    ; FP8 row stride = 128 B
%else
    PCOPY_ADD64          12, 12, 32
    PCOPY_ADD64          14, 14, 32
%endif

.loop_3p:
    R4_GLOBAL_LOAD_B64   2, 1, 4, 0                 ; plane 0 (K)
    R4_GLOBAL_LOAD_B64   4, 1, 8, 0                 ; plane 1 (V)
%ifdef MM_FP8_INDEX_K
    R4_GLOBAL_LOAD_B32   6, 8, 12, 0                ; plane 2 (FP8 IK, 128 B/row)
%else
    R4_GLOBAL_LOAD_B64   6, 1, 12, 0                ; plane 2 (IK)
%endif
    R4_S_WAIT_LOADCNT    0
    PCOPY_STORE_B64      1, 2, 6
    PCOPY_STORE_B64      1, 4, 10
%ifdef MM_FP8_INDEX_K
    R4_GLOBAL_STORE_B32  8, 6, 14, 0
    R4_V_ADD_NC_U32_E32  8, 42, 8                   ; v8 += 128
%else
    PCOPY_STORE_B64      1, 6, 14
%endif
    R4_V_ADD_NC_U32_E32  1, 37, 1                   ; v1 += 256
    R4_S_ADD_CO_U32      36, 36, R_IMM(1)
    R4_S_CMP_LT_U32      36, 27
    R4_S_CBRANCH_SCC1    .loop_3p
    R4_S_BRANCH          .wait_store

.loop_2p:
    R4_GLOBAL_LOAD_B64   2, 1, 4, 0                 ; plane 0 (draft K)
    R4_GLOBAL_LOAD_B64   4, 1, 8, 0                 ; plane 1 (draft V)
    R4_S_WAIT_LOADCNT    0
    PCOPY_STORE_B64      1, 2, 6
    PCOPY_STORE_B64      1, 4, 10
    R4_V_ADD_NC_U32_E32  1, 37, 1
    R4_S_ADD_CO_U32      36, 36, R_IMM(1)
    R4_S_CMP_LT_U32      36, 27
    R4_S_CBRANCH_SCC1    .loop_2p
    R4_S_BRANCH          .wait_store

.loop_1p:
    R4_GLOBAL_LOAD_B64   2, 1, 4, 0                 ; plane 0 (aux ring)
    R4_S_WAIT_LOADCNT    0
    PCOPY_STORE_B64      1, 2, 6
    R4_V_ADD_NC_U32_E32  1, 37, 1
    R4_S_ADD_CO_U32      36, 36, R_IMM(1)
    R4_S_CMP_LT_U32      36, 27
    R4_S_CBRANCH_SCC1    .loop_1p

.wait_store:
    R4_S_WAIT_STORECNT   0
.done:
    R4_S_ENDPGM
