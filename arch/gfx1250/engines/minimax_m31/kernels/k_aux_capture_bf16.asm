; ============================================================================
; minimax_m31/kernels/k_aux_capture_bf16.asm - gfx1250 FP32->BF16 Aux Tap Capture
;
; Captures target residual hidden states (F32 [MM_ROWS, 6144]) into a DSpark
; concatenated BF16 aux buffer ([MM_ROWS, 5, 6144], row stride = 61440 B).
; Each thread converts 4 F32 elements (16 B load -> 8 B BF16 RNE store).
;
; Kernarg (32B):
;   +0x00: u64 dst_bf16      (g_dspark_aux ring base + tap_idx * 12288)
;   +0x08: u64 src_f32       (g_hidden)
;   +0x10: u32 dim           (6144, multiple of 256)
;   +0x14: u32 dst_row_bytes (61440 = 5 * 6144 * 2)
;   +0x18: u32 start_pos     (logical position of row 0, patched per step)
;   +0x1C: u32 ring_mask     (4095 for 4096-slot prompt-tail aux ring)
; Launch: block_x = 64, grid_x = dim / 4 (1536), lds_bytes = 0
;   (With -DMM_PREFILL: 8 rows; with -DMM_PREFILL -DMM_TILE64: 64 rows.)
; ============================================================================
bits 64
%include "gfx1250_strict.inc"
%include "kernels/prefill.inc"

%ifdef MM_PREFILL
GFX1250_KERNEL_DESC 256, 16, 0, 56, 0, 0x80
%else
GFX1250_KERNEL_DESC 256, 16, 0, 24, 0, 0x80
%endif
times (256 - 64) db 0

    MM_ROW_ID
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=dst, s[6:7]=src, s8=dim, s9=dst_row_bytes, s10=start_pos, s11=ring_mask
    R4_S_WAIT_KMCNT      0
%ifdef MM_PREFILL
    MM_ADVANCE MM_RES_BYTES, 6
    R4_S_ADD_CO_U32      48, 10, 3                  ; start_pos + row
    R4_S_AND_B32         48, 48, 11                 ; ring_slot = (start_pos + row) & ring_mask
    R4_S_MUL_I32         48, 48, 9                  ; ring_slot * dst_row_bytes (< 252 MB)
    R4_S_ADD_CO_U32      4, 4, 48
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
%else
    R4_S_AND_B32         15, 10, 11                 ; ring_slot = start_pos & ring_mask
    R4_S_MUL_I32         15, 15, 9                  ; ring_slot * dst_row_bytes
    R4_S_ADD_CO_U32      4, 4, 15
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
%endif

    ; elem_group = (wg_x << 6) + tid_x  (4 F32s per thread)
    R4_S_LSHL_B32        12, 2, R_IMM(6)
    R4_V_ADD_NC_U32_E32  1, 12, 0                   ; v1 = elem_group
    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 1             ; v2 = elem_group * 16 (F32 byte offset)
    R4_V_LSHLREV_B32_E32 3, R_IMM(3), 1             ; v3 = elem_group * 8  (BF16 byte offset)

    R4_GLOBAL_LOAD_B128  4, 2, 6, 0                 ; v[4:7] = 4 x F32
    R4_S_WAIT_LOADCNT    0

    R4_S_MOV_B32_LIT     13, 0x00007FFF
    R4_S_MOV_B32_LIT     14, 0xFFFF0000

    ; Convert v4, v5 -> packed BF16 pair in v8 (round-to-nearest-even)
    %macro F32_TO_BF16_LO 1
        R4_V_LSHRREV_B32_E32 10, R_IMM(16), %1
        R4_V_AND_B32_E32     10, R_IMM(1), 10
        R4_V_ADD_NC_U32_E32  %1, 13, %1
        R4_V_ADD_NC_U32_E32  %1, R_VSRC(10), %1
        R4_V_LSHRREV_B32_E32 %1, R_IMM(16), %1
    %endmacro
    %macro F32_TO_BF16_HI 1
        R4_V_LSHRREV_B32_E32 10, R_IMM(16), %1
        R4_V_AND_B32_E32     10, R_IMM(1), 10
        R4_V_ADD_NC_U32_E32  %1, 13, %1
        R4_V_ADD_NC_U32_E32  %1, R_VSRC(10), %1
        R4_V_AND_B32_E32     %1, 14, %1
    %endmacro

    F32_TO_BF16_LO 4
    F32_TO_BF16_HI 5
    R4_V_OR_B32_E32      8, R_VSRC(4), 5

    F32_TO_BF16_LO 6
    F32_TO_BF16_HI 7
    R4_V_OR_B32_E32      9, R_VSRC(6), 7

    R4_GLOBAL_STORE_B32  3, 8, 4, 0
    R4_GLOBAL_STORE_B32  3, 9, 4, 4
    R4_S_ENDPGM
