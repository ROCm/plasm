; ============================================================================
; glm53_flash/kernels/k_glm_moe_mxfp4_dn_accum.asm - gfx1250-strict
;   GPU-Indirect Quark MXFP4 Down-Proj + Weighted Accumulation
;
; Computes out[m] = sum_{s=0..n_slots-1, ids[s]>=0} w[s] * dot(dequant_mxfp4(W_dn[ids[s], m, :]), mid[s, :])
; for m = 0..4095 (K = 2048 -> 16 iters of 128 K-elems per active expert!).
; 1 Wave32 per output row m = tgid_x (0..4095).
; Handles BOTH routed experts (n_slots=8) AND shared expert (n_slots=1, w={1.0f})!
;
; Kernarg (56B):
;   +0x00: u64 y_out       (f32[4096])
;   +0x08: u64 mid_in      (f32[n_slots, 2048])
;   +0x10: u64 local_ids   (i32[n_slots])
;   +0x18: u64 local_w     (f32[n_slots])
;   +0x20: u64 W_dn        (u8[n_exp, 4096, 1024])
;   +0x28: u64 S_dn        (u8[n_exp, 4096, 64])
;   +0x30: u32 n_slots     (8 or 1)
;   +0x34: u32 _pad
; Launch: block_x = 32, grid_x = 4096 * 32, lds_bytes = 32
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 56, 32, 24, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = row m (0..4095)
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=y, s[6:7]=mid, s[8:9]=ids, s[10:11]=w
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=Wdn, s[14:15]=Sdn, s16=n_slots
    R4_S_WAIT_KMCNT      0

    ; Init 8-entry E2M1 mag LUT in LDS[0..28]
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 17, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .lut_ok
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
.lut_ok:
    R4_S_MOV_B32         S_EXEC_LO, 17

    R4_V_MOV_B32_E32     1, R_IMM(0)                ; v1 = total weighted acc
    R4_V_LSHLREV_B32_E32 2, R_IMM(1), 0             ; v2 = lane * 2  (W u16)
    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0             ; v3 = lane * 16 (mid b128)
    R4_V_LSHRREV_B32_E32 4, R_IMM(3), 0             ; v4 = lane >> 3 (S u8)

    R4_S_MOV_B32         18, R_IMM(0)               ; slot s = 0
    R4_S_MOV_B32_LIT     30, 64                     ; W stride = 64 B
    R4_S_MOV_B32_LIT     31, 512                    ; mid stride = 512 B

.slot_lp:
    ; Load e = ids[s], ws = w[s] using distinct address pairs (XNACK-safe!)
    R4_S_LSHL_B32        19, 18, R_IMM(2)
    R4_S_ADD_CO_U32      20, 8, 19
    R4_S_ADD_CO_CI_U32   21, 9, R_IMM(0)
    R4_S_LOAD_B32        22, 20, 0                  ; s22 = e
    R4_S_ADD_CO_U32      32, 10, 19
    R4_S_ADD_CO_CI_U32   33, 11, R_IMM(0)
    R4_S_LOAD_B32        23, 32, 0                  ; s23 = ws (f32)
    R4_S_WAIT_KMCNT      0

    R4_S_MOV_B32_LIT     19, 0x80000000
    R4_S_CMP_GE_U32      22, 19
    R4_S_CBRANCH_SCC1    .next_slot

    ; mid_ptr = mid_in + s * 8192 (s << 13)
    R4_S_LSHL_B32        19, 18, R_IMM(13)
    R4_S_ADD_CO_U32      20, 6, 19
    R4_S_ADD_CO_CI_U32   21, 7, R_IMM(0)

    ; g_row = e * 4096 + m
    R4_S_LSHL_B32        24, 22, R_IMM(12)
    R4_S_ADD_CO_U32      24, 24, 2                  ; s24 = g_row

    ; W_ptr = W_dn + g_row * 1024 (lo = g_row << 10, hi = g_row >> 22)
    R4_S_LSHL_B32        25, 24, R_IMM(10)
    R4_S_LSHR_B32        26, 24, R_IMM(22)
    R4_S_ADD_CO_U32      24, 12, 25                 ; s[24:25] = W_ptr (reuse s24,s25!)
    R4_S_ADD_CO_CI_U32   25, 13, 26

    ; S_ptr = S_dn + (e * 4096 + m) * 64 (max 37.7 MB < 4 GB)
    R4_S_LSHL_B32        26, 22, R_IMM(12)
    R4_S_ADD_CO_U32      26, 26, 2
    R4_S_LSHL_B32        26, 26, R_IMM(6)
    R4_S_ADD_CO_U32      26, 14, 26                 ; s[26:27] = S_ptr
    R4_S_ADD_CO_CI_U32   27, 15, R_IMM(0)

    ; Loop K=2048 -> 16 iters of 128 K-elems
    R4_S_MOV_B32         28, R_IMM(0)
    R4_S_MOV_B32         29, R_IMM(16)
    R4_V_MOV_B32_E32     15, R_IMM(0)               ; v15 = expert_acc

.k_lp:
    R4_GLOBAL_LOAD_U16   5, 2, 24, 0                ; 4 FP4 nibbles
    R4_GLOBAL_LOAD_U8    6, 4, 26, 0                ; e8m0 scale
    R4_GLOBAL_LOAD_B128  8, 3, 20, 0                ; 4 F32 mid inputs
    R4_S_WAIT_LOADCNT    0

    R4_V_LSHLREV_B32_E32 6, R_IMM(23), 6            ; scale f32
    R4_V_MOV_B32_E32     7, R_IMM(0)                ; block_dot

    %assign _n 0
    %rep 4
    R4_V_AND_B32_E32     12, R_IMM(7), 5
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 12
    R4_DS_LOAD_B32       13, 12, 0
    R4_V_AND_B32_E32     14, R_IMM(8), 5
    R4_V_LSHLREV_B32_E32 14, R_IMM(28), 14
    R4_S_WAIT_DSCNT      0
    R4_V_OR_B32_E32      13, R_VSRC(13), 14
    R4_V_FMAC_F32_E32    7, R_VSRC(13), (8 + _n)
    %if _n < 3
    R4_V_LSHRREV_B32_E32 5, R_IMM(4), 5
    %endif
    %assign _n _n + 1
    %endrep

    R4_V_FMAC_F32_E32    15, R_VSRC(7), 6

    R4_S_ADD_CO_U32      20, 20, 31
    R4_S_ADD_CO_CI_U32   21, 21, R_IMM(0)
    R4_S_ADD_CO_U32      24, 24, 30
    R4_S_ADD_CO_CI_U32   25, 25, R_IMM(0)
    R4_S_ADD_CO_U32      26, 26, R_IMM(4)
    R4_S_ADD_CO_CI_U32   27, 27, R_IMM(0)
    R4_S_ADD_CO_U32      28, 28, R_IMM(1)
    R4_S_CMP_LT_U32      28, 29
    R4_S_CBRANCH_SCC1    .k_lp

    ; Weighted accumulation into v1
    R4_V_FMAC_F32_E32    1, 23, 15

.next_slot:
    R4_S_ADD_CO_U32      18, 18, R_IMM(1)
    R4_S_CMP_LT_U32      18, 16
    R4_S_CBRANCH_SCC1    .slot_lp

    R4_WAVE32_SUM_F32    1, 7

    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 17, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    R4_S_LSHL_B32        19, 2, R_IMM(2)
    R4_V_MOV_B32_E32     2, 19
    R4_GLOBAL_STORE_B32  2, 1, 4, 0
    R4_S_WAIT_STORECNT   0
.done:
    R4_S_ENDPGM
