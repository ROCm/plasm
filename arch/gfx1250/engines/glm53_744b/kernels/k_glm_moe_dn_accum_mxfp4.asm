; ============================================================================
; glm53_744b/kernels/k_glm_moe_dn_accum_mxfp4.asm - EP8 Routed Down + Accum
;
; For each output row m = tgid_x (0..6143):
;   Reads existing y_io[m] (from shared expert partial), then for slot = 0..7:
;     e = local_ids[slot]; if e < 0: skip
;     y_io[m] += local_w[slot] * dot(dequant_mxfp4(W_down[e, m]), h[slot, :])
;
; K = 2048 (16 iters of 128), M = 6144.
; Expert strides:
;   W_down: 6144 * 1024 = 6,291,456 bytes (0x600000) per expert
;   S_down: 6144 * 64   =   393,216 bytes (0x060000) per expert
;
; Kernarg (48B):
;   +0x00: u64 y_io         (f32[6144], read-modify-write += routed experts)
;   +0x08: u64 W_down       (u8[32, 6144, 1024])
;   +0x10: u64 S_down       (u8[32, 6144, 64])
;   +0x18: u64 h_in         (f32[8, 2048])
;   +0x20: u64 local_ids    (i32[8])
;   +0x28: u64 local_w      (f32[8])
; Launch: block_x = 32, grid_x = 6144 * 32, lds_bytes = 32
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 48, 32, 24, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = m (0..6143)
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=y, s[6:7]=Wd, s[8:9]=Sd, s[10:11]=h
    R4_S_LOAD_B128       12, 0, 32                  ; s[12:13]=ids, s[14:15]=w
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     16, 6144
    R4_S_CMP_LT_U32      2, 16
    R4_S_CBRANCH_SCC1    .row_ok
    R4_S_ENDPGM
.row_ok:

    ; Init 8-entry E2M1 mag LUT in LDS[0..28]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 17, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .lut_done
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_LIT     2, 0x00000000
    R4_DS_STORE_B32      1, 2, 0
    R4_V_MOV_B32_LIT     2, 0x3F000000
    R4_DS_STORE_B32      1, 2, 4
    R4_V_MOV_B32_LIT     2, 0x3F800000
    R4_DS_STORE_B32      1, 2, 8
    R4_V_MOV_B32_LIT     2, 0x3FC00000
    R4_DS_STORE_B32      1, 2, 12
    R4_V_MOV_B32_LIT     2, 0x40000000
    R4_DS_STORE_B32      1, 2, 16
    R4_V_MOV_B32_LIT     2, 0x40400000
    R4_DS_STORE_B32      1, 2, 20
    R4_V_MOV_B32_LIT     2, 0x40800000
    R4_DS_STORE_B32      1, 2, 24
    R4_V_MOV_B32_LIT     2, 0x40C00000
    R4_DS_STORE_B32      1, 2, 28
    R4_S_WAIT_DSCNT      0
.lut_done:
    R4_S_MOV_B32         S_EXEC_LO, 17

    ; Pre-advance W_down by m * 1024, S_down by m * 64
    R4_S_LSHL_B32        16, 2, R_IMM(10)           ; m * 1024
    R4_S_ADD_CO_U32      6, 6, 16
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_LSHL_B32        16, 2, R_IMM(6)            ; m * 64
    R4_S_ADD_CO_U32      8, 8, 16
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    R4_V_MOV_B32_E32     1, R_IMM(0)                ; v1 = total_routed_acc = 0.0f
    R4_V_LSHLREV_B32_E32 2, R_IMM(1), 0             ; v2 = lane * 2 (W u16 off)
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0             ; v3 = lane * 16 (h b128 off)
    R4_V_LSHRREV_B32_E32 4, R_IMM(3), 0             ; v4 = lane >> 3 (S u8 off)

    R4_S_MOV_B32         16, R_IMM(0)               ; s16 = slot = 0
    R4_S_MOV_B32_LIT     28, 0x600000               ; W expert stride
    R4_S_MOV_B32_LIT     29, 0x060000               ; S expert stride
    R4_S_MOV_B32_LIT     30, 64                     ; W iter stride
    R4_S_MOV_B32_LIT     31, 512                    ; h iter stride

.slot_lp:
    R4_S_LSHL_B32        17, 16, R_IMM(2)
    R4_S_ADD_CO_U32      18, 12, 17
    R4_S_ADD_CO_CI_U32   19, 13, R_IMM(0)
    R4_S_LOAD_B32        20, 18, 0                  ; s20 = e = local_ids[slot]
    R4_S_ADD_CO_U32      22, 14, 17
    R4_S_ADD_CO_CI_U32   23, 15, R_IMM(0)
    R4_S_LOAD_B32        21, 22, 0                  ; s21 = weight = local_w[slot]
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      20, R_IMM(32)
    R4_S_CBRANCH_SCC0    .slot_next

    ; Compute pointers for expert e, slot s16
    R4_S_MUL_I32         17, 20, 28                 ; e * 0x600000
    R4_S_ADD_CO_U32      22, 6, 17
    R4_S_ADD_CO_CI_U32   23, 7, R_IMM(0)            ; s[22:23] = W_ptr

    R4_S_MUL_I32         17, 20, 29                 ; e * 0x060000
    R4_S_ADD_CO_U32      24, 8, 17
    R4_S_ADD_CO_CI_U32   25, 9, R_IMM(0)            ; s[24:25] = S_ptr

    R4_S_LSHL_B32        17, 16, R_IMM(13)          ; slot * 2048 * 4 = slot * 8192
    R4_S_ADD_CO_U32      26, 10, 17
    R4_S_ADD_CO_CI_U32   27, 11, R_IMM(0)           ; s[26:27] = h_ptr

    R4_V_MOV_B32_E32     15, R_IMM(0)               ; v15 = exp_acc = 0.0f
    R4_S_MOV_B32         18, R_IMM(0)               ; iter = 0 (16 iters for K=2048)

.k_lp:
    R4_GLOBAL_LOAD_U16   5, 2, 22, 0
    R4_GLOBAL_LOAD_U8    6, 4, 24, 0
    R4_GLOBAL_LOAD_B128  8, 3, 26, 0
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 6, R_IMM(23), 6
    R4_V_MOV_B32_E32     7, R_IMM(0)

    %assign _n 0
    %rep 4
    %if _n > 0
    R4_V_LSHRREV_B32_E32 5, R_IMM(4), 5
    %endif
    R4_V_AND_B32_E32     12, R_IMM(7), 5
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 12
    R4_DS_LOAD_B32       13, 12, 0
    R4_V_AND_B32_E32     14, R_IMM(8), 5
    R4_V_LSHLREV_B32_E32 14, R_IMM(28), 14
    R4_S_WAIT_DSCNT      0
    R4_V_OR_B32_E32      13, R_VSRC(13), 14
    R4_V_FMAC_F32_E32    7, R_VSRC(13), (8 + _n)
    %assign _n _n + 1
    %endrep

    R4_V_FMAC_F32_E32    15, R_VSRC(7), 6

    R4_S_ADD_CO_U32      22, 22, 30
    R4_S_ADD_CO_CI_U32   23, 23, R_IMM(0)
    R4_S_ADD_CO_U32      24, 24, R_IMM(4)
    R4_S_ADD_CO_CI_U32   25, 25, R_IMM(0)
    R4_S_ADD_CO_U32      26, 26, 31
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_S_ADD_CO_U32      18, 18, R_IMM(1)
    R4_S_CMP_LT_U32      18, R_IMM(16)
    R4_S_CBRANCH_SCC1    .k_lp

    ; total_routed_acc += weight * exp_acc
    R4_V_FMAC_F32_E32    1, 21, 15

.slot_next:
    R4_S_ADD_CO_U32      16, 16, R_IMM(1)
    R4_S_CMP_LT_U32      16, R_IMM(8)
    R4_S_CBRANCH_SCC1    .slot_lp

    ; Reduce across Wave32 -> lane 0 adds to y_io[m]
    R4_WAVE32_SUM_F32    1, 12
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 17, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_S_LSHL_B32        18, 2, R_IMM(2)
    R4_V_MOV_B32_E32     13, 18
    R4_GLOBAL_LOAD_B32   14, 13, 4, 0               ; existing shared_expert partial
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     1, R_VSRC(1), 14
    R4_GLOBAL_STORE_B32  13, 1, 4, 0
    R4_S_WAIT_STORECNT   0
.done:
    R4_S_ENDPGM
