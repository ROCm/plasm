; SPX dense MXFP8, BF16 input/output, FP32 accumulation.
; Reuse the scalar linear and gate+up arguments for all three streams.
; Each workgroup covers 16 columns and up to 16 rows. Eight waves
; partition K in 128-element blocks and reduce their partials in LDS.
bits 64
%include "kernels/chunk_attention.inc"
%include "kernels/activation.inc"
%ifndef MM_BF16_ACT
    %error "MXFP8 split-K requires BF16 activations"
%endif
%ifdef MM_BATCH
    %define ROWS 16
    %ifndef MM_TILE_BITS
        %define MM_TILE_BITS MM_ROW_BITS
    %endif
    %define TILE_ROWS (1 << MM_TILE_BITS)
%elifdef MM_PREFILL
    %define ROWS MM_ROWS
%else
    %define ROWS 1
%endif
%ifdef MM_PACKED_STRIDE
    %define MM_HAS_M_ARG 1
%elifdef MM_T4_PAGED
    %define MM_HAS_M_ARG 1
%endif
%ifdef SWIGLU
    %define PROJS 2
%ifdef MM_HAS_M_ARG
    %define ARG_BYTES 64
%else
    %define ARG_BYTES 56
%endif
%else
    %define PROJS 1
    %define ARG_BYTES 48
    %define MX_BITS 8
    %include "kernels/mx_dot.inc"
%endif
%define SPLIT 8
%define STEP (128*SPLIT)
%define SPLIT_SHIFT 10
%define SPLIT_BYTES (1 << SPLIT_SHIFT)
%define LDS_PER_PROJ (SPLIT_BYTES*SPLIT)

; v_cvt_scale_pk8_bf16_fp8 dest[0:3], packed[0:1], scale
%macro UNPACK8 3
    dd 0xd6a90000 | (%1), 0x02020100 | (%2) | ((%3) << 9)
%endmacro

GFX1250_KERNEL_DESC 256, ARG_BYTES, (LDS_PER_PROJ*PROJS), 128, 0, 0x80
times (256-64) db 0
    R4_S_MOV_B32 2, S_TTMP9
    R4_S_LOAD_B256 4, 0, 0
    R4_S_LOAD_B128 12, 0, 32
%ifdef SWIGLU
%ifdef MM_HAS_M_ARG
    R4_S_LOAD_B128 16, 0, 48
%else
    R4_S_LOAD_B64 16, 0, 48
%endif
%endif
%ifndef MM_T4_PAGED
%ifdef MM_BATCH
    ; Consecutive workgroups reuse the same 16 weight rows.
    R4_S_AND_B32 25, 2, R_IMM(TILE_ROWS/16-1)
    R4_S_LSHL_B32 25, 25, R_IMM(4)
    R4_S_LSHR_B32 2, 2, R_IMM(MM_TILE_BITS-4)
%else
    R4_S_MOV_B32 25, R_IMM(0)
%endif
    R4_S_LSHL_B32 2, 2, R_IMM(4)
%endif
    R4_S_WAIT_KMCNT 0
%ifdef SWIGLU
%ifdef MM_HAS_M_ARG
    R4_S_MOV_B32 24, 18
%endif
%ifdef MM_T4_PAGED
    R4_S_CMP_EQ_U32 24, R_IMM(0)
    R4_S_CBRANCH_SCC1 .end
    R4_S_ADD_CO_U32 26, 24, R_IMM(15)
    R4_S_LSHR_B32 26, 26, R_IMM(4)
    CHUNK_UDIV_MOD 2, 26, 27, 25, 28, 2, 3
    R4_S_LSHL_B32 25, 25, R_IMM(4)
    R4_S_LSHL_B32 2, 27, R_IMM(4)
    R4_S_CMP_LT_U32 2, 16
    R4_S_CBRANCH_SCC0 .end
%endif
    R4_S_MOV_B32 18, 17
%ifdef MM_PACKED_STRIDE
    R4_S_LSHL_B32 19, 18, R_IMM(1)
    R4_S_LSHL_B32 20, 16, R_IMM(1)
%else
    R4_S_MOV_B32_LIT 19, MM_ROW_BYTES
%endif
%else
    ; {out, W, S, x, N, K, flags/M, pad}, with up to four additional
    ; {out, W, S, N, pad} records for grouped Q/K/V/index Q/index K.
%ifdef MM_HAS_M_ARG
    R4_S_MOV_B32 24, 14
%endif
%ifdef MM_T4_PAGED
    R4_S_CMP_EQ_U32 24, R_IMM(0)
    R4_S_CBRANCH_SCC1 .end
    R4_S_ADD_CO_U32 26, 24, R_IMM(15)
    R4_S_LSHR_B32 26, 26, R_IMM(4)
    CHUNK_UDIV_MOD 2, 26, 27, 25, 28, 2, 3
    R4_S_LSHL_B32 25, 25, R_IMM(4)
    R4_S_LSHL_B32 2, 27, R_IMM(4)
%endif
    R4_S_MOV_B32 14, 10
    R4_S_MOV_B32 15, 11
    R4_S_MOV_B32 18, 13
    MX_GROUP_ROW
%ifdef MM_PACKED_STRIDE
    R4_S_LSHL_B32 19, 18, R_IMM(1)
    R4_S_LSHL_B32 20, 12, R_IMM(1)
%else
    R4_S_MOV_B32_LIT 19, MM_ROW_BYTES
%endif
%endif
%ifdef MM_HAS_M_ARG
    R4_S_CMP_EQ_U32 24, R_IMM(0)
    R4_S_CBRANCH_SCC0 .have_m
%ifdef MM_BATCH
    R4_S_MOV_B32_LIT 24, TILE_ROWS
%else
    R4_S_MOV_B32 24, R_IMM(ROWS)
%endif
.have_m:
%ifdef MM_BATCH
    R4_S_CMP_GE_U32 25, 24
    R4_S_CBRANCH_SCC1 .end
%endif
    R4_S_SUB_CO_U32 21, 24, R_IMM(1)
%endif
    ; v1 wave, v2 column, v3 source row, v4 lane half (0 or 16).
    R4_V_LSHRREV_B32_E32 1, R_IMM(5), 0
    R4_V_AND_B32_E32 2, R_IMM(15), 0
    R4_V_ADD_NC_U32_E32 2, 2, 2
    R4_V_AND_B32_E32 3, R_IMM(ROWS-1), 0
    R4_V_AND_B32_E32 4, R_IMM(16), 0
    R4_V_ADD_NC_U32_E32 3, 25, 3
%ifdef MM_HAS_M_ARG
    R4_V_CMP_GT_U32_E32 24, 3
    R4_V_CNDMASK_B32_E32 3, 21, 3
%endif
    R4_V_MUL_LO_U32 6, R_VSRC(2), 18
    R4_V_LSHLREV_B32_E32 7, R_IMM(7), 1
    R4_V_ADD_NC_U32_E32 6, R_VSRC(7), 6
    R4_V_LSHRREV_B32_E32 7, R_IMM(5), 6
    R4_V_ADD_NC_U32_E32 6, R_VSRC(4), 6
    R4_V_MUL_LO_U32 3, R_VSRC(3), 19
    R4_V_LSHLREV_B32_E32 5, R_IMM(8), 1
    R4_V_ADD_NC_U32_E32 3, R_VSRC(5), 3
    R4_V_LSHLREV_B32_E32 5, R_IMM(1), 4
    R4_V_ADD_NC_U32_E32 3, R_VSRC(5), 3
    R4_S_MOV_B32 40, R_IMM(0)
    R4_S_MOV_B32_LIT 41, 0x01010101
    R4_S_MOV_B32_LIT 42, 0x02020202
    R4_S_MOV_B32_LIT 43, 0x03030303
    R4_S_MOV_B32_LIT 31, STEP
    R4_S_MOV_B32_LIT 32, STEP*2
    R4_S_LSHR_B32 30, 18, R_IMM(10)
    %assign i 0
    %rep 8*PROJS
        R4_V_MOV_B32_E32 8+i, R_IMM(0)
        %assign i i+1
    %endrep
%ifndef SWIGLU
    ; O, dense down and QKV have K=2048, 3072 and 6144. Shared
    ; down has K=768 (or any K<1024 multiple of 128), so unused waves
    ; contribute zero and issue no loads.
    R4_S_CMP_EQ_U32 30, R_IMM(0)
    R4_S_CBRANCH_SCC0 .loop
    R4_S_MOV_B32 30, R_IMM(1)
    R4_S_LSHR_B32 22, 18, R_IMM(7)
    R4_V_CMP_GT_U32_E32 22, 1
    R4_S_MOV_B32 S_EXEC_LO, S_VCC_LO
    R4_S_CBRANCH_EXECZ .reduce
%endif
.loop:
    ; v3 activation byte offset, v6 weight byte offset, v7 scale offset.
    ; All 4 consecutive K tiles for a wave share one scale load.
    R4_GLOBAL_LOAD_B32 24, 7, 8, 0
%ifdef SWIGLU
    R4_GLOBAL_LOAD_B32 25, 7, 12, 0
%endif
    %assign i 0
    %rep 4
        R4_GLOBAL_LOAD_B128 32+4*i, 6, 6, 32*i
%ifdef SWIGLU
        R4_GLOBAL_LOAD_B128 48+4*i, 6, 10, 32*i
%endif
        R4_GLOBAL_LOAD_B128 64+8*i, 3, 14, 64*i
        R4_GLOBAL_LOAD_B128 68+8*i, 3, 14, 64*i+16
        %assign i i+1
    %endrep
    CHUNK_ADD_U64_U32 14, 32
    CHUNK_ADD_U64_U32 6, 31
    CHUNK_ADD_U64_U32 8, R_IMM(STEP/32)
%ifdef SWIGLU
    CHUNK_ADD_U64_U32 10, 31
    CHUNK_ADD_U64_U32 12, R_IMM(STEP/32)
%endif
    %assign i 0
    %rep 4
        R4_S_WAIT_LOADCNT ((3-i)*(2+PROJS)+2)
        %assign p 0
        %rep PROJS
            %assign dst 96+(i&1)*16+8*p
            ; Replicate the E8M0 scale for both FP8 conversions.
            R4_V_PERM_B32 26+p, R_VSRC(24+p), R_VSRC(24+p), 40+i
            UNPACK8 dst,   32+16*p+4*i, 26+p
            UNPACK8 dst+4, 34+16*p+4*i, 26+p
            %assign p p+1
        %endrep
        R4_S_WAIT_LOADCNT ((3-i)*(2+PROJS))
        G1250_V_WMMA_F32_16X16X32_BF16 8, 64+8*i, 96+(i&1)*16, 8
%ifdef SWIGLU
        G1250_V_WMMA_F32_16X16X32_BF16 16, 64+8*i, 104+(i&1)*16, 16
%endif
        %assign i i+1
    %endrep
    R4_S_SUB_CO_U32 30, 30, R_IMM(1)
    R4_S_CMP_EQ_U32 30, R_IMM(0)
    R4_S_CBRANCH_SCC0 .loop
%ifndef SWIGLU
.reduce:
    R4_S_MOV_B32 S_EXEC_LO, R_NEG(1)
%endif
    ; Transpose to [projection, split, row, column] in LDS.
    R4_V_LSHLREV_B32_E32 5, R_IMM(SPLIT_SHIFT), 1
    R4_V_AND_B32_E32 3, R_IMM(15), 0
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 3
    R4_V_ADD_NC_U32_E32 5, R_VSRC(3), 5
    ; The upper half-wave owns rows 8..15, 512 bytes after rows 0..7.
    R4_V_LSHLREV_B32_E32 3, R_IMM(5), 4
    R4_V_ADD_NC_U32_E32 5, R_VSRC(3), 5
    %assign i 0
    %rep 8*PROJS
        R4_DS_STORE_B32 5, 8+i, (i/8)*LDS_PER_PROJ + 64*(i&7)
        %assign i i+1
    %endrep
    R4_S_WAIT_DSCNT 0
    R4_S_BARRIER

    ; One thread per output element. Discard duplicated/out-of-range rows.
    R4_V_LSHRREV_B32_E32 3, R_IMM(4), 0
%ifdef MM_HAS_M_ARG
    R4_V_ADD_NC_U32_E32 3, 25, 3
    R4_V_CMP_GT_U32_E32 24, 3
    R4_S_MOV_B32 S_EXEC_LO, S_VCC_LO
    R4_S_CBRANCH_EXECZ .end
%elif ROWS < 16
    R4_V_CMP_GT_U32_E32 R_IMM(ROWS), 3
    R4_S_MOV_B32 S_EXEC_LO, S_VCC_LO
    R4_S_CBRANCH_EXECZ .end
%endif
    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 0
    %assign i 0
    %rep SPLIT*PROJS
        R4_DS_LOAD_B32 8+i, 5, i*SPLIT_BYTES
        %assign i i+1
    %endrep
%ifdef MM_PACKED_STRIDE
    R4_V_MUL_LO_U32 3, R_VSRC(3), 20
%elifdef MM_T4_PAGED
    R4_V_MUL_LO_U32 3, R_VSRC(3), 19
%else
    R4_V_ADD_NC_U32_E32 3, 25, 3
    R4_V_MUL_LO_U32 3, R_VSRC(3), 19
%endif
    R4_V_LSHLREV_B32_E32 5, R_IMM(1), 2
    R4_V_ADD_NC_U32_E32 3, R_VSRC(5), 3
    R4_S_WAIT_DSCNT 0
    %assign p 0
    %rep PROJS
        %assign base 8+SPLIT*p
        %assign i 0
        %rep 4
            R4_V_ADD_F32_E32 base+i, R_VSRC(base+i), base+i+4
            %assign i i+1
        %endrep
        R4_V_ADD_F32_E32 base, R_VSRC(base), base+2
        R4_V_ADD_F32_E32 base+1, R_VSRC(base+1), base+3
        R4_V_ADD_F32_E32 base, R_VSRC(base), base+1
        %assign p p+1
    %endrep
%ifdef SWIGLU
    R4_V_MOV_B32_E32 12, R_VSRC(16)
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
.end:
    R4_S_ENDPGM
