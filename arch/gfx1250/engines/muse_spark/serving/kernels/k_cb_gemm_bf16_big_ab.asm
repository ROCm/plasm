; k_cb_gemm_bf16_big_ab.asm  multi-wave large-tile variant of k_cb_gemm_bf16_m64_n64_ab.
; A workgroup of (BIG_WM * 2) Wave32s owns a (64*BIG_WM) x 128 tile. Wave w computes the 64 x 64 sub-tile
; (wm = w % BIG_WM, wn = w / BIG_WM) with exactly the AB kernel's per-wave WMMA sequence, fragment layout
; and K order, so C is bit-identical to k_cb_gemm_bf16_m64_n64_ab for the same split_k.
; The waves share LDS panels: per K=64 stage there are BIG_WM A panels and 2 B panels of 64 rows x 144 B;
; wave w < BIG_WM + 2 issues the TDM load of panel w. Three stages, one workgroup barrier per stage
; (it publishes stage s and retires all reads of stage s-1 before that buffer is refilled with stage s+2).
; Same 48-byte arguments as k_cb_gemm_bf16_m64_n64_ab, flags = 0 only (F32 out / split-K partials).
; N % 128 == 0, M > 0, K / split_k >= 128 and a multiple of 64.
; Launch ceil(M / (64*BIG_WM)) * (N / 128) * split_k workgroups of 64*BIG_WM threads, LDS_BYTES of LDS.
bits 64
%include "gfx1250_strict.inc"

%ifndef BIG_WM
%define BIG_WM 2                        ; 2 -> 128x128 (4 waves, 108 KiB), 4 -> 256x128 (8 waves, 162 KiB)
%endif
%define NPANEL      (BIG_WM + 2)
%define PANEL_BYTES (64 * 144)
%define STAGE_BYTES (NPANEL * PANEL_BYTES)
%define LDS_BYTES   (3 * STAGE_BYTES)
%define ACC         80      ; v16:47 = A, v48:79 = B, v80:207 = 16 accumulators
%if BIG_WM == 2
%define TILE_M_SHIFT 7
%elif BIG_WM == 4
%define TILE_M_SHIFT 8
%else
%error "BIG_WM must be 2 or 4"
%endif

; Descriptor in s32:35 (D0) / s40:47 (D1): 64 rows of 128 bytes, 16 B LDS row padding (same as the AB kernel).
%macro DESC 0
    R4_S_MOV_B32       32, R_IMM(1)
    R4_S_MOV_B32       34, 6
    R4_S_AND_B32       35, 7, 51
    R4_S_OR_B32        35, 35, 52
    R4_S_MOV_B32_LIT   40, 0x07100000
    R4_S_MOV_B32_LIT   41, (128 << 16)
    R4_S_MOV_B32_LIT   42, (64 << 16)
    R4_S_MOV_B32_LIT   43, (128 << 16)
    R4_S_MOV_B32_LIT   44, 64
    R4_S_MOV_B32       45, 19
    R4_S_MOV_B32       46, R_IMM(0)
    R4_S_MOV_B32       47, R_IMM(0)
%endmacro

; This wave's panel of stage %1 (s48+%1 = LDS destination); s53 = 1 if this wave loads.
%macro PREFETCH 1
    R4_S_CMP_EQ_U32     53, R_IMM(0)
    R4_S_CBRANCH_SCC1   %%skip
    R4_S_MOV_B32        33, (48 + %1)
    G1250_TENSOR_LOAD_TO_LDS 32,40
    R4_S_ADD_CO_U32      34, 34, 51
    R4_S_ADD_CO_CI_U32   35, 35, R_IMM(0)
%%skip:
%endmacro

; Identical to the AB kernel's DOT except that the A and B panels have separate bases (v0 = A, v3 = B).
%macro DOT 1
    R4_V_ADD_NC_U32_E32 0, (56+2*%1), 4
    R4_V_ADD_NC_U32_E32 3, (57+2*%1), 4
    %assign half 0
    %rep 2
        %assign row 0
        %rep 4
            R4_DS_LOAD_B128 (16 + 8 * row), 0, (row * 2304 + half*64)
            R4_DS_LOAD_B128 (20 + 8 * row), 0, (row * 2304 + half*64 + 16)
            %assign row row+1
        %endrep
        %assign row 0
        %rep 4
            R4_DS_LOAD_B128 (48 + 8 * row), 3, (row * 2304 + half*64)
            R4_DS_LOAD_B128 (52 + 8 * row), 3, (row * 2304 + half*64 + 16)
            %assign row row+1
        %endrep
        %assign col 0
        %rep 4
            R4_S_WAIT_DSCNT (2 * (4 - col - 1))
            %assign row 0
            %rep 4
                %assign dest (ACC + 8 * (row * 4 + col))
                G1250_V_WMMA_F32_16X16X32_BF16 dest, (16+8*row), (48 + 8 * col), dest
                %assign row row+1
            %endrep
            %assign col col+1
        %endrep
        %assign half half+1
    %endrep
%endmacro

; One pipeline step: wait for this wave's load of the current stage (%2 = loads allowed to stay in flight),
; barrier, optionally prefetch stage buffer %3 (-1 = none), then DOT on buffer %1.
%macro STEP 3
    G1250_S_WAIT_TENSORCNT %2
    R4_S_BARRIER
    %if %3 >= 0
        PREFETCH %3
    %endif
    DOT %1
%endmacro

GFX1250_KERNEL_DESC 256, 48, LDS_BYTES, 208, 0, 0x80
times (256 - 64) db 0
    R4_S_MOV_B32         2, S_TTMP9
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=C, s[6:7]=A, s[8:9]=B, s10=M, s11=N
    R4_S_LOAD_B128       12, 0, 32                  ; s12=K, s13=split_k, s14=flags, s15=_pad
    R4_V_LSHRREV_B32_E32 3, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 29, 3                    ; s29 = wave id
    R4_S_WAIT_KMCNT      0
    R4_S_MOV_B32         26, R_IMM(0)
    R4_S_MOV_B32         27, 13
.sk_log_lp:
    R4_S_CMP_GE_U32      27, R_IMM(2)
    R4_S_CBRANCH_SCC0    .sk_log_done
    R4_S_LSHR_B32        27, 27, R_IMM(1)
    R4_S_ADD_CO_U32      26, 26, R_IMM(1)
    R4_S_BRANCH          .sk_log_lp
.sk_log_done:
    R4_S_SUB_CO_U32      27, 13, R_IMM(1)
    R4_S_AND_B32         28, 2, 27                  ; s28 = k_slice
    R4_S_LSHR_B32        16, 2, 26                  ; s16 = mn_wg

    ; m_tiles of the big tile; consecutive M tiles reuse a weight panel.
    R4_S_MOV_B32_LIT     14, ((64 * BIG_WM) - 1)
    R4_S_ADD_CO_U32      14, 10, 14
    R4_S_LSHR_B32        14, 14, R_IMM(TILE_M_SHIFT)
    R4_S_MOV_B32         15, R_IMM(0)
.div_lp:
    R4_S_CMP_LT_U32      16, 14
    R4_S_CBRANCH_SCC1    .div_done
    R4_S_SUB_CO_U32      16, 16, 14
    R4_S_ADD_CO_U32      15, 15, R_IMM(1)
    R4_S_BRANCH          .div_lp
.div_done:
    R4_S_LSHL_B32        17, 16, R_IMM(TILE_M_SHIFT) ; s17 = big m_base
    R4_S_LSHL_B32        18, 15, R_IMM(7)           ; s18 = big n_base
    ; wm = w % BIG_WM -> s30, wn = w / BIG_WM -> s31
    R4_S_MOV_B32         30, R_IMM(BIG_WM - 1)
    R4_S_AND_B32         30, 29, 30
    R4_S_LSHR_B32        31, 29, R_IMM(BIG_WM / 2)  ; BIG_WM 2 -> >>1, 4 -> >>2

    R4_V_AND_B32_E32     1, R_IMM(15), 0            ; lane row
    R4_V_LSHRREV_B32_E32 2, R_IMM(4), 0
    R4_V_AND_B32_E32     2, R_IMM(1), 2             ; lane half

    ; Advance C_out to slice k_slice
    R4_S_MUL_I32         20, 10, 11
    R4_S_LSHL_B32        20, 20, R_IMM(2)
    R4_S_MUL_I32         20, 20, 28
    R4_S_ADD_CO_U32      4, 4, 20
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)

    R4_S_LSHL_B32        19, 12, R_IMM(1)           ; s19 = K * 2 (row bytes)
    R4_S_LSHR_B32        23, 12, R_IMM(6)
    R4_S_LSHR_B32        23, 23, 26                 ; s23 = n_ktiles
    R4_S_MUL_I32         24, 28, 23
    R4_S_LSHL_B32        24, 24, R_IMM(7)           ; s24 = k_start_bytes

    ; Which panel does this wave load?  s53 = 1 if any, s6:7 = its global row pointer, s22 = rows.
    R4_S_MOV_B32         53, R_IMM(0)
    R4_S_MOV_B32         22, R_IMM(64)
    R4_S_CMP_LT_U32      29, R_IMM(BIG_WM)
    R4_S_CBRANCH_SCC0    .ld_b
    ; A panel: row r0 = m_base + 64*w; rows = clamp(M - r0, 1, 64); if r0 >= M point at row M-1.
    R4_S_MOV_B32         53, R_IMM(1)
    R4_S_LSHL_B32        20, 29, R_IMM(6)
    R4_S_ADD_CO_U32      20, 17, 20                 ; r0
    R4_S_CMP_LT_U32      20, 10
    R4_S_CBRANCH_SCC1    .a_in
    R4_S_SUB_CO_U32      20, 10, R_IMM(1)
    R4_S_MOV_B32         22, R_IMM(1)
    R4_S_BRANCH          .a_ptr
.a_in:
    R4_S_SUB_CO_U32      21, 10, 20
    R4_S_CMP_GE_U32      21, R_IMM(64)
    R4_S_CBRANCH_SCC1    .a_ptr
    R4_S_MOV_B32         22, 21
.a_ptr:
    R4_S_MUL_I32         20, 20, 19
    R4_S_ADD_CO_U32      6, 6, 20
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_BRANCH          .ld_k
.ld_b:
    R4_S_SUB_CO_U32      20, 29, R_IMM(BIG_WM)
    R4_S_CMP_LT_U32      20, R_IMM(2)
    R4_S_CBRANCH_SCC0    .ld_k
    R4_S_MOV_B32         53, R_IMM(1)
    R4_S_LSHL_B32        20, 20, R_IMM(6)
    R4_S_ADD_CO_U32      20, 18, 20                 ; n row
    R4_S_MUL_I32         20, 20, 19
    R4_S_ADD_CO_U32      6, 8, 20
    R4_S_ADD_CO_CI_U32   7, 9, R_IMM(0)
.ld_k:
    R4_S_ADD_CO_U32      6, 6, 24
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)

    ; LDS: load destination of stage p = p*STAGE + w*PANEL (s48..50);
    ; DOT bases: A = p*STAGE + wm*PANEL (s56/58/60), B = p*STAGE + (BIG_WM + wn)*PANEL (s57/59/61).
    R4_S_MOV_B32_LIT     20, PANEL_BYTES
    R4_S_MUL_I32         48, 29, 20
    R4_S_MUL_I32         56, 30, 20
    R4_S_ADD_CO_U32      21, 31, R_IMM(BIG_WM)
    R4_S_MUL_I32         57, 21, 20
    R4_S_MOV_B32_LIT     20, STAGE_BYTES
    R4_S_ADD_CO_U32      49, 48, 20
    R4_S_ADD_CO_U32      58, 56, 20
    R4_S_ADD_CO_U32      59, 57, 20
    R4_S_ADD_CO_U32      50, 49, 20
    R4_S_ADD_CO_U32      60, 58, 20
    R4_S_ADD_CO_U32      61, 59, 20

    R4_S_MOV_B32_LIT     51, 0x01ffffff
    R4_S_MOV_B32_LIT     52, 0x80000000
    DESC
    R4_S_CMP_GE_U32      22, R_IMM(64)
    R4_S_CBRANCH_SCC1    .full
    R4_S_LSHL_B32        42, 22, R_IMM(16)
    R4_S_MOV_B32         44, 22
.full:
    R4_S_MOV_B32_LIT 51, 128
    R4_S_MOV_B32_LIT 52, 144
    R4_V_LSHLREV_B32_E32 8, R_IMM(5), 2
    R4_V_MUL_LO_U32 4, R_VSRC(1), 52
    R4_V_ADD_NC_U32_E32 4, R_VSRC(4), 8
    PREFETCH 0
    %assign reg ACC
    %rep 128
        R4_V_MOV_B32_E32 reg, R_IMM(0)
        %assign reg reg+1
    %endrep
    PREFETCH 1
    ; s23 = stages remaining including the current one (>= 2).
.loop:
    R4_S_CMP_GE_U32 23, R_IMM(5)
    R4_S_CBRANCH_SCC0 .tail
    STEP 0, 1, 2
    STEP 1, 1, 0
    STEP 2, 1, 1
    R4_S_SUB_CO_U32 23, 23, R_IMM(3)
    R4_S_BRANCH .loop
.tail:
    R4_S_CMP_EQ_U32 23, R_IMM(2)
    R4_S_CBRANCH_SCC1 .last2
    R4_S_CMP_EQ_U32 23, R_IMM(3)
    R4_S_CBRANCH_SCC1 .last3
    ; 4 remaining
    STEP 0, 1, 2
    STEP 1, 1, 0
    STEP 2, 1, -1
    STEP 0, 0, -1
    R4_S_BRANCH .done
.last3:
    STEP 0, 1, 2
    STEP 1, 1, -1
    STEP 2, 0, -1
    R4_S_BRANCH .done
.last2:
    STEP 0, 1, -1
    STEP 1, 0, -1
.done:
    ; This wave's sub-tile origin.
    R4_S_LSHL_B32 20, 30, R_IMM(6)
    R4_S_ADD_CO_U32 17, 17, 20
    R4_S_LSHL_B32 20, 31, R_IMM(6)
    R4_S_ADD_CO_U32 18, 18, 20
    ; Epilogue identical to the AB kernel.
    R4_V_LSHLREV_B32_E32 10, R_IMM(3), 2
    R4_V_ADD_NC_U32_E32 10, 17, 10
    R4_V_ADD_NC_U32_E32 11, 18, 1
    R4_V_MUL_LO_U32 13, R_VSRC(10), 11
    R4_V_ADD_NC_U32_E32 13, R_VSRC(13), 11
    R4_V_LSHLREV_B32_E32 13, R_IMM(2), 13
    R4_S_LSHL_B32 36, 11, R_IMM(2)
    R4_S_MUL_I32 37, 36, R_IMM(9)
    %assign row 0
    %rep 4
        %assign i 0
        %rep 8
            R4_V_CMP_GT_U32_E32 10, 10
            R4_S_AND_SAVEEXEC_B32 38, S_VCC_LO
            %assign col 0
            %rep 4
                %assign dest (ACC + 8*(row * 4 + col) + i)
                R4_GLOBAL_STORE_B32 13, dest, 4, (64*col)
                %assign col col+1
            %endrep
            R4_S_MOV_B32 S_EXEC_LO, 38
            %if i == 7
                R4_V_ADD_NC_U32_E32 10, R_IMM(9), 10
                R4_V_ADD_NC_U32_E32 13, 37, 13
            %else
                R4_V_ADD_NC_U32_E32 10, R_IMM(1), 10
                R4_V_ADD_NC_U32_E32 13, 36, 13
            %endif
            %assign i i+1
        %endrep
        %assign row row+1
    %endrep
    R4_S_WAIT_STORECNT 0
    R4_S_ENDPGM
