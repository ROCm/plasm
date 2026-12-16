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

%ifdef MM_INT8_INDEX_K
    ; Compute INT8 IK layer_off (s[40:41]) = (layer_off >> 1) + (layer_off >> 6)
    ; BEFORE adding byte_off to s[32:33]!
    R4_S_LSHR_B32        40, 32, R_IMM(1)
    R4_S_LSHL_B32        41, 33, R_IMM(31)
    R4_S_OR_B32          40, 40, 41
    R4_S_LSHR_B32        41, 33, R_IMM(1)
    R4_S_LSHR_B32        42, 32, R_IMM(6)
    R4_S_LSHL_B32        43, 33, R_IMM(26)
    R4_S_OR_B32          42, 42, 43
    R4_S_LSHR_B32        43, 33, R_IMM(6)
    PCOPY_ADD64          40, 40, 42
%endif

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

    ; Plane 2 addresses: s[12:13] = src2 + total_off, s[14:15] = dst2 + total_off
%ifdef MM_INT8_INDEX_K
    ; Plane 2 (IK) uses block-packed 16896 B/block (16384 B int8 keys + 512 B FP32 scales).
    ; s[12:13] / s[14:15] hold the layer base; per-token block+offset computed from s28 (tok).
    PCOPY_ADD64          12, 12, 40
    PCOPY_ADD64          14, 14, 40
    R4_V_LSHLREV_B32_E32 9, R_IMM(2), 0             ; v9 = lane * 4 B (32 lanes = 128 B/tok)
    R4_S_MOV_B32_LIT     44, 16896                  ; bytes per 128-token IK block
    R4_S_MOV_B32_LIT     46, 16384                  ; scale offset within block

.loop_3p:
    ; Compute block-packed IK key offset (s42) and FP32 scale offset (s43) for token s28
    R4_S_LSHR_B32        40, 28, R_IMM(7)           ; blk = tok >> 7
    R4_S_MUL_I32         40, 40, 44                 ; blk * 16896
    R4_S_MOV_B32_LIT     41, 127
    R4_S_AND_B32         41, 28, 41                 ; in_blk = tok & 127
    R4_S_LSHL_B32        42, 41, R_IMM(7)           ; in_blk * 128
    R4_S_ADD_CO_U32      42, 40, 42                 ; key_off = blk*16896 + in_blk*128
    R4_V_ADD_NC_U32_E32  10, 42, 9                  ; v10 = key_off + lane * 4
    R4_S_LSHL_B32        43, 41, R_IMM(2)           ; in_blk * 4
    R4_S_ADD_CO_U32      43, 43, 46                 ; + 16384
    R4_S_ADD_CO_U32      43, 40, 43                 ; scale_off = blk*16896 + 16384 + in_blk*4
    R4_V_MOV_B32_E32     11, 43                     ; v11 = scale_off

    R4_GLOBAL_LOAD_B64   2, 1, 4, 0                 ; plane 0 (K) -> v[2:3]
    R4_GLOBAL_LOAD_B64   4, 1, 8, 0                 ; plane 1 (V) -> v[4:5]
    R4_GLOBAL_LOAD_B32   6, 10, 12, 0               ; plane 2 (IK int8 key, 128 B) -> v6
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0                ; lane == 0
    R4_S_AND_SAVEEXEC_B32 45, S_VCC_LO
    R4_GLOBAL_LOAD_B32   12, 11, 12, 0              ; plane 2 (IK scale_k, 4 B) -> v12
    R4_S_MOV_B32         S_EXEC_LO, 45
    R4_S_WAIT_LOADCNT    0
    PCOPY_STORE_B64      1, 2, 6
    PCOPY_STORE_B64      1, 4, 10
    R4_GLOBAL_STORE_B32  10, 6, 14, 0
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 45, S_VCC_LO
    R4_GLOBAL_STORE_B32  11, 12, 14, 0
    R4_S_MOV_B32         S_EXEC_LO, 45
    R4_V_ADD_NC_U32_E32  1, 37, 1                   ; v1 += 256
    R4_S_ADD_CO_U32      28, 28, R_IMM(1)           ; tok++
    R4_S_ADD_CO_U32      36, 36, R_IMM(1)
    R4_S_CMP_LT_U32      36, 27
    R4_S_CBRANCH_SCC1    .loop_3p
    R4_S_BRANCH          .wait_store
%else
    PCOPY_ADD64          12, 12, 32
    PCOPY_ADD64          14, 14, 32

.loop_3p:
    R4_GLOBAL_LOAD_B64   2, 1, 4, 0                 ; plane 0 (K)
    R4_GLOBAL_LOAD_B64   4, 1, 8, 0                 ; plane 1 (V)
    R4_GLOBAL_LOAD_B64   6, 1, 12, 0                ; plane 2 (IK)
    R4_S_WAIT_LOADCNT    0
    PCOPY_STORE_B64      1, 2, 6
    PCOPY_STORE_B64      1, 4, 10
    PCOPY_STORE_B64      1, 6, 14
    R4_V_ADD_NC_U32_E32  1, 37, 1                   ; v1 += 256
    R4_S_ADD_CO_U32      36, 36, R_IMM(1)
    R4_S_CMP_LT_U32      36, 27
    R4_S_CBRANCH_SCC1    .loop_3p
    R4_S_BRANCH          .wait_store
%endif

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
