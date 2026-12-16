; SPX routed experts, W4A16. One 128-thread block per plan entry and
; 16 output columns. Four waves split K. Read the native checkpoint
; layout and convert 8 E2M1 values at a time with their E8M0 scale.
; Kernarg {out, W, S, Wup, Sup, x, plan, reserved}. Down ignores Wup/Sup.
; Both projections write BF16 [pair, column] in plan order.
bits 64
%include "gfx1250_strict.inc"
%include "kernels/activation.inc"
%ifndef MM_BF16_ACT
    %error "Grouped expert projections require BF16 activations"
%endif
%ifdef DOWN
    %define N 6144
    %define K 3072
    %define PROJS 1
    %define DIV_SHIFT 24
%else
    %define N 3072
    %define K 6144
    %define PROJS 2
    %define DIV_SHIFT 23
%endif
%define SPLIT 4
%define STEP (128*SPLIT)
%ifdef MM_CHUNK_MOE
    %define TILE_ROWS 16
    %define SPLIT_SHIFT 10
%else
    %define TILE_ROWS 8
    %define SPLIT_SHIFT 9
%endif
%define SPLIT_BYTES (1 << SPLIT_SHIFT)
%define LDS_PER_PROJ (SPLIT_BYTES*SPLIT)
%macro ADD_BASE 2
    R4_S_ADD_CO_U32    %1, %1, %2
    R4_S_ADD_CO_CI_U32 %1+1, %1+1, R_IMM(0)
%endmacro
; v_cvt_scale_pk8_bf16_fp4 dest[0:3], packed, scale
%macro UNPACK8 3
    dd 0xd6a00000 | (%1), 0x02020100 | (%2) | ((%3) << 9)
%endmacro
GFX1250_KERNEL_DESC 256, 64, (LDS_PER_PROJ*PROJS), 112, 0, 0x80
times (256-64) db 0
    R4_S_MOV_B32 2, S_TTMP9
    R4_S_LOAD_B256 4, 0, 0
    R4_S_LOAD_B256 12, 0, 32
    ; floor(block / (N/16)). Factor out powers of two first for the
    ; large grid so the multiply cannot overflow at 286 * 384 blocks.
%ifdef MM_CHUNK_MOE
    R4_S_LSHR_B32 3, 2, R_IMM(DIV_SHIFT-17)
    R4_S_MOV_B32_LIT 28, 43691
    R4_S_MUL_I32 3, 3, 28
    R4_S_LSHR_B32 3, 3, R_IMM(17)
%else
    R4_S_MOV_B32_LIT 3, 43691
    R4_S_MUL_I32 3, 2, 3
    R4_S_LSHR_B32 3, 3, R_IMM(DIV_SHIFT)
%endif
    R4_S_WAIT_KMCNT 0
    R4_S_LOAD_B32 18, 16, 0
    R4_S_LSHL_B32 19, 3, R_IMM(6)
    R4_S_ADD_CO_U32 38, 16, 19
    R4_S_ADD_CO_CI_U32 39, 17, R_IMM(0)
    R4_S_LOAD_B256 20, 38, 64
    R4_S_MOV_B32_LIT 28, N/16
    R4_S_MUL_I32 28, 3, 28
    R4_S_SUB_CO_U32 2, 2, 28
    R4_S_LSHL_B32 2, 2, R_IMM(4)
    R4_S_WAIT_KMCNT 0
    R4_S_CMP_LT_U32 3, 18
    R4_S_CBRANCH_SCC1 .active
    R4_S_ENDPGM
.active:
    ; s20 expert, s21 count, s23:s24 packed row IDs, s25 pair offset.
    ; v1 wave, v2 column, v3 source row, v4 lane half (0 or 16).
    R4_V_LSHRREV_B32_E32 1, R_IMM(5), 0
    R4_V_AND_B32_E32 2, R_IMM(15), 0
    R4_V_ADD_NC_U32_E32 2, 2, 2
    R4_V_AND_B32_E32 3, R_IMM(TILE_ROWS-1), 0
    R4_V_AND_B32_E32 4, R_IMM(16), 0
%ifdef DOWN
    R4_V_CMP_GT_U32_E32 21, 3
    R4_V_CNDMASK_B32_E32 3, R_IMM(0), 3
    R4_V_ADD_NC_U32_E32 3, 25, 3
%elifdef MM_CHUNK_MOE
    ; Duplicate the first valid row for the unused lanes of a partial tile.
    R4_V_CMP_GT_U32_E32 21, 3
    R4_V_CNDMASK_B32_E32 3, R_IMM(0), 3
    R4_V_LSHLREV_B32_E32 3, R_IMM(1), 3
    R4_GLOBAL_LOAD_U16 3, 3, 38, 96
    R4_S_WAIT_LOADCNT 0
%else
    R4_V_MOV_B32_E32 5, 24
    R4_V_CMP_LE_U32_E32 R_IMM(4), 3
    R4_V_CNDMASK_B32_E32 5, 23, 5
    R4_V_AND_B32_E32 3, R_IMM(3), 3
    R4_V_LSHLREV_B32_E32 3, R_IMM(3), 3
    R4_V_BFE_U32 3, R_VSRC(5), R_VSRC(3), R_IMM(8)
%endif
    R4_S_MOV_B32_LIT 28, N
    R4_S_MUL_I32 28, 20, 28
    R4_V_ADD_NC_U32_E32 5, 28, 2
    R4_S_MOV_B32_LIT 29, K/2
    R4_V_MUL_LO_U32 6, R_VSRC(5), 29
    R4_V_LSHLREV_B32_E32 7, R_IMM(6), 1
    R4_V_ADD_NC_U32_E32 6, R_VSRC(7), 6
    R4_V_LSHRREV_B32_E32 7, R_IMM(4), 6
    R4_V_LSHRREV_B32_E32 5, R_IMM(1), 4
    R4_V_ADD_NC_U32_E32 6, R_VSRC(5), 6
    R4_S_MOV_B32_LIT 29, K*2
    R4_V_MUL_LO_U32 3, R_VSRC(3), 29
    R4_V_LSHLREV_B32_E32 5, R_IMM(8), 1
    R4_V_ADD_NC_U32_E32 3, R_VSRC(5), 3
    R4_V_LSHLREV_B32_E32 5, R_IMM(1), 4
    R4_V_ADD_NC_U32_E32 3, R_VSRC(5), 3
    R4_S_MOV_B32 40, R_IMM(0)
    R4_S_MOV_B32_LIT 41, 0x01010101
    R4_S_MOV_B32_LIT 42, 0x02020202
    R4_S_MOV_B32_LIT 43, 0x03030303
    R4_S_MOV_B32 30, R_IMM(K/STEP)
    R4_S_MOV_B32_LIT 31, STEP/2
    R4_S_MOV_B32_LIT 32, STEP*2
    %assign i 0
    %rep 8*PROJS
        R4_V_MOV_B32_E32 8+i, R_IMM(0)
        %assign i i+1
    %endrep
.loop:
    ; v3 activation byte offset, v6 weight byte offset, v7 scale offset.
    ; All 4 consecutive K tiles for a wave share one scale load.
    R4_GLOBAL_LOAD_B32 24, 7, 8, 0
%ifndef DOWN
    R4_GLOBAL_LOAD_B32 25, 7, 12, 0
%endif
    %assign i 0
    %rep 4
        R4_GLOBAL_LOAD_B64 32+2*i, 6, 6, 16*i
%ifndef DOWN
        R4_GLOBAL_LOAD_B64 40+2*i, 6, 10, 16*i
%endif
        R4_GLOBAL_LOAD_B128 48+8*i, 3, 14, 64*i
        R4_GLOBAL_LOAD_B128 52+8*i, 3, 14, 64*i+16
        %assign i i+1
    %endrep
    ADD_BASE 14, 32
    ADD_BASE 6, 31
    ADD_BASE 8, R_IMM(STEP/32)
%ifndef DOWN
    ADD_BASE 10, 31
    ADD_BASE 12, R_IMM(STEP/32)
%endif
    %assign i 0
    %rep 4
        R4_S_WAIT_LOADCNT ((3-i)*(2+PROJS)+2)
        %assign p 0
        %rep PROJS
            %assign dst 80+(i&1)*16+8*p
            ; Both half-waves need the same E8M0 scale for this K=32
            ; block. Replicate its byte before either packed conversion.
            R4_V_PERM_B32 26+p, R_VSRC(24+p), R_VSRC(24+p), 40+i
            UNPACK8 dst,   32+8*p+2*i, 26+p
            UNPACK8 dst+4, 33+8*p+2*i, 26+p
            %assign p p+1
        %endrep
        R4_S_WAIT_LOADCNT ((3-i)*(2+PROJS))
        G1250_V_WMMA_F32_16X16X32_BF16 8, 48+8*i, 80+(i&1)*16, 8
%ifndef DOWN
        G1250_V_WMMA_F32_16X16X32_BF16 16, 48+8*i, 88+(i&1)*16, 16
%endif
        %assign i i+1
    %endrep
    R4_S_SUB_CO_U32 30, 30, R_IMM(1)
    R4_S_CMP_EQ_U32 30, R_IMM(0)
    R4_S_CBRANCH_SCC0 .loop
    ; Transpose to [projection, split, row, column] in LDS.
    R4_V_LSHLREV_B32_E32 5, R_IMM(SPLIT_SHIFT), 1
    R4_V_AND_B32_E32 3, R_IMM(15), 0
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 3
    R4_V_ADD_NC_U32_E32 5, R_VSRC(3), 5
%ifdef MM_CHUNK_MOE
    ; The upper half-wave owns rows 8..15, 512 bytes after rows 0..7.
    R4_V_LSHLREV_B32_E32 3, R_IMM(5), 4
    R4_V_ADD_NC_U32_E32 5, R_VSRC(3), 5
%else
    R4_V_CMP_EQ_U32_E32 R_IMM(0), 4
    R4_S_AND_SAVEEXEC_B32 33, S_VCC_LO
%endif
    %assign i 0
    %rep 8*PROJS
        R4_DS_STORE_B32 5, 8+i, (i/8)*LDS_PER_PROJ + 64*(i&7)
        %assign i i+1
    %endrep
%ifndef MM_CHUNK_MOE
    R4_S_MOV_B32 S_EXEC_LO, 33
%endif
    R4_S_WAIT_DSCNT 0
    R4_S_BARRIER

%macro REDUCE_ROWS 1
    R4_V_LSHRREV_B32_E32 3, R_IMM(4), 0
%if %1
    R4_V_ADD_NC_U32_E32 3, R_IMM(%1), 3
%endif
    R4_V_CMP_GT_U32_E32 21, 3
    R4_S_AND_SAVEEXEC_B32 33, S_VCC_LO
    R4_S_CBRANCH_EXECZ .end
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 0
    %assign i 0
    %rep SPLIT*PROJS
        R4_DS_LOAD_B32 8+i, 5, i*SPLIT_BYTES+%1*64
        %assign i i+1
    %endrep
    R4_S_MOV_B32_LIT 34, N
    R4_V_ADD_NC_U32_E32 3, 25, 3
    R4_V_MUL_LO_U32 3, R_VSRC(3), 34
    R4_V_ADD_NC_U32_E32 3, R_VSRC(2), 3
    R4_V_LSHLREV_B32_E32 3, R_IMM(1), 3
    R4_S_WAIT_DSCNT 0
    %assign p 0
    %rep PROJS
        %assign base 8+4*p
        R4_V_ADD_F32_E32 base, R_VSRC(base), base+2
        R4_V_ADD_F32_E32 base+1, R_VSRC(base+1), base+3
        R4_V_ADD_F32_E32 base, R_VSRC(base), base+1
        %assign p p+1
    %endrep
%ifndef DOWN
    ; SwiGLU-OAI in FP32.
    R4_S_MOV_B32_LIT 35, 0x40e00000
    R4_S_MOV_B32_LIT 36, 0xc0e00000
    R4_S_MOV_B32_LIT 37, 0xc01d265f
    R4_V_MIN_NUM_F32_E32 8, 35, 8
    R4_V_MIN_NUM_F32_E32 12, 35, 12
    R4_V_MAX_NUM_F32_E32 12, 36, 12
    R4_V_ADD_F32_E32 12, R_F1, 12
    R4_V_MUL_F32_E32 9, 37, 8
    R4_V_EXP_F32_E32 9, R_VSRC(9)
    R4_V_ADD_F32_E32 9, R_F1, 9
    R4_V_RCP_F32_E32 9, R_VSRC(9)
    R4_V_MUL_F32_E32 8, R_VSRC(8), 9
    R4_V_MUL_F32_E32 8, R_VSRC(8), 12
%endif
    ACT_STORE 3, 8, 4, 0
%endmacro
    REDUCE_ROWS 0
%ifdef MM_CHUNK_MOE
    R4_S_MOV_B32 S_EXEC_LO, 33
    REDUCE_ROWS 8
%endif
.end:
    R4_S_ENDPGM
