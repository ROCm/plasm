; ============================================================================
; ergo/serve/engine_kernels/k_cb_ergo_moe_norm_scatter_bf16.asm
; Ergo per-expert output RMSNorm + deterministic weighted MoE combine -> BF16
;
; For token m (one WG), over its 8 routes k = 0..7 in order:
;   slot = tok_tile_slot[m, k]                 (-1 = expert not on this GPU)
;   e    = tile_local_e[slot >> 4] & 0xFF      (local expert 0..63; the bucket
;                                               packs valid rows in bits 8+)
;   x    = tile_dn_f32[slot, 0..8191]          (relu^2 expert down-proj output)
;   acc += topk_w[m, k] * (x * rsqrt(mean(x^2) + eps) * exp_norm[e, :])
; out_bf16[m] = bf16_rne(acc)  (EP partial sum over this GPU's experts; the
; engine all-reduces it across the 4 GPUs.)
; Ergo reference: ErgoMoE: expert_output_norm.scale[e] RMSNorm per routed
; expert output, then weighted sum (sglang_srt_models_ergo.py).
; Structure follows serving/kernels/k_cb_moe_norm_scatter_bf16.asm (Muse:
; 4096 dims, shared zero-centred input-scaled norm); this variant is 8192
; dims, per-expert F32 scale rows, standard norm.
;
; Kernarg (64B):
;   +0x00: u64 out_bf16      (bf16[M, 8192])
;   +0x08: u64 tile_dn_f32   (f32[max_tiles*16, 8192])
;   +0x10: u64 tok_tile_slot (i32[M, 8])
;   +0x18: u64 topk_weights  (f32[M, 8])
;   +0x20: u64 exp_norm      (f32[64, 8192] expert_output_norm.scale, local)
;   +0x28: u64 tile_local_e  (i32[max_tiles])
;   +0x30: u32 M
;   +0x34: f32 eps           (1e-12f)
;   +0x38: u64 _pad
; Launch: block_x = 256, grid_x = M * 256, lds_bytes = 32, vgprs = 112
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

%macro PACK_2F32_BF16 3 ; vdst, vlo, vhi (uses v14, v15 scratch; s44=0x7FFF, s45=0xFFFF0000)
    R4_V_LSHRREV_B32_E32 14, R_IMM(16), (%2)
    R4_V_AND_B32_E32     14, R_IMM(1), 14
    R4_V_ADD_NC_U32_E32  15, 44, (%2)
    R4_V_ADD_NC_U32_E32  15, R_VSRC(14), 15
    R4_V_LSHRREV_B32_E32 15, R_IMM(16), 15

    R4_V_LSHRREV_B32_E32 14, R_IMM(16), (%3)
    R4_V_AND_B32_E32     14, R_IMM(1), 14
    R4_V_ADD_NC_U32_E32  (%1), 44, (%3)
    R4_V_ADD_NC_U32_E32  (%1), R_VSRC(14), (%1)
    R4_V_AND_B32_E32     (%1), 45, (%1)
    R4_V_OR_B32_E32      (%1), R_VSRC(%1), 15
%endmacro

GFX1250_KERNEL_DESC 256, 64, 32, 112, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = m (0..M-1)
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=out, s[6:7]=tile_dn, s[8:9]=slots, s[10:11]=weights
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=exp_norm, s[14:15]=tile_local_e, s16=M, s17=eps
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 16
    R4_S_CBRANCH_SCC1    .in_bounds
    R4_S_ENDPGM
.in_bounds:

    ; tok_tile_slot[m, 0..7] -> s[20:27], topk_weights[m, 0..7] -> s[28:35]
    R4_S_LSHL_B32        36, 2, R_IMM(5)
    R4_S_ADD_CO_U32      8,  8,  36
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 36
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_LOAD_B256       20, 8,  0
    R4_S_LOAD_B256       28, 10, 0
    R4_S_WAIT_KMCNT      0

    ; out_bf16 += m * 16384 (8192 bf16)
    R4_S_LSHL_B32        36, 2, R_IMM(14)
    R4_S_ADD_CO_U32      4,  4, 36
    R4_S_ADD_CO_CI_U32   5,  5, R_IMM(0)

    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; v1 = tid * 16 (F32 B128 off)
    R4_V_LSHLREV_B32_E32 2, R_IMM(3), 0             ; v2 = tid * 8 (BF16 pair off)
    R4_V_AND_B32_E32     3, R_IMM(31), 0            ; v3 = lane
    R4_V_LSHRREV_B32_E32 12, R_IMM(5), 0
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 12           ; v12 = wave_id * 4
    R4_V_MOV_B32_E32     13, R_IMM(0)               ; v13 = 0

    R4_S_MOV_B32_LIT     44, 0x00007FFF
    R4_S_MOV_B32_LIT     45, 0xFFFF0000
    R4_S_MOV_B32_LIT     46, 0x39000000             ; 1.0f / 8192.0f

    ; acc v[80..111] = 0
    %assign _a 80
    %rep 32
    R4_V_MOV_B32_E32     _a, R_IMM(0)
    %assign _a _a + 1
    %endrep

    %assign _k 0
    %rep 8
    ; skip if slot < 0
    R4_S_LSHR_B32        36, (20 + _k), R_IMM(31)
    R4_S_CMP_EQ_U32      36, R_IMM(0)
    R4_S_CBRANCH_SCC0    .skip_%+_k

    ; e = tile_local_e[slot >> 4] & 0xFF -> exp_norm row base s[40:41]
    R4_S_LSHR_B32        36, (20 + _k), R_IMM(4)
    R4_S_LSHL_B32        36, 36, R_IMM(2)
    R4_S_ADD_CO_U32      38, 14, 36
    R4_S_ADD_CO_CI_U32   39, 15, R_IMM(0)
    R4_S_LOAD_B32        37, 38, 0
    ; x row base s[38:39] = tile_dn + slot * 32768 (64-bit: slot < 2^17)
    R4_S_LSHL_B32        36, (20 + _k), R_IMM(15)
    R4_S_LSHR_B32        42, (20 + _k), R_IMM(17)
    R4_S_ADD_CO_U32      38, 6, 36
    R4_S_ADD_CO_CI_U32   39, 7, 42
    R4_S_WAIT_KMCNT      0
    R4_S_AND_B32         37, 37, R_IMM(0x3F)        ; local expert 0..63
    R4_S_LSHL_B32        36, 37, R_IMM(15)          ; e * 32768
    R4_S_ADD_CO_U32      40, 12, 36
    R4_S_ADD_CO_CI_U32   41, 13, R_IMM(0)

    %assign _i 0
    %rep 8
    R4_GLOBAL_LOAD_B128  (16 + 4*_i), 1, 38, (4096 * _i)
    %assign _i _i + 1
    %endrep
    %assign _i 0
    %rep 8
    R4_GLOBAL_LOAD_B128  (48 + 4*_i), 1, 40, (4096 * _i)
    %assign _i _i + 1
    %endrep
    R4_S_WAIT_LOADCNT    0

    ; sum_sq(x) -> v4
    R4_V_MOV_B32_E32     4, R_IMM(0)
    %assign _i 0
    %rep 32
    R4_V_FMAC_F32_E32    4, R_VSRC(16 + _i), (16 + _i)
    %assign _i _i + 1
    %endrep

    R4_WAVE32_SUM_F32    4, 5
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 3
    R4_S_AND_SAVEEXEC_B32 43, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .sk_st_%+_k
    R4_DS_STORE_B32      12, 4, 0
    R4_S_WAIT_DSCNT      0
.sk_st_%+_k:
    R4_S_MOV_B32         S_EXEC_LO, 43
    R4_S_BARRIER
    R4_DS_LOAD_B32       4,  13, 0
    R4_DS_LOAD_B32       5,  13, 4
    R4_DS_LOAD_B32       6,  13, 8
    R4_DS_LOAD_B32       7,  13, 12
    R4_DS_LOAD_B32       8,  13, 16
    R4_DS_LOAD_B32       9,  13, 20
    R4_DS_LOAD_B32       10, 13, 24
    R4_DS_LOAD_B32       11, 13, 28
    R4_S_WAIT_DSCNT      0
    R4_S_BARRIER

    R4_V_ADD_F32_E32     4,  R_VSRC(4),  5
    R4_V_ADD_F32_E32     6,  R_VSRC(6),  7
    R4_V_ADD_F32_E32     8,  R_VSRC(8),  9
    R4_V_ADD_F32_E32     10, R_VSRC(10), 11
    R4_V_ADD_F32_E32     4,  R_VSRC(4),  6
    R4_V_ADD_F32_E32     8,  R_VSRC(8),  10
    R4_V_ADD_F32_E32     4,  R_VSRC(4),  8

    ; v5 = topk_w * rsqrt(sum_sq / 8192 + eps)
    R4_V_MUL_F32_E32     5, 46, 4
    R4_V_ADD_F32_E32     5, 17, 5
    R4_V_RSQ_F32_E32     5, R_VSRC(5)
    R4_V_MUL_F32_E32     5, (28 + _k), 5

    ; acc += (x * scale_e) * v5
    %assign _i 0
    %rep 32
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), (48 + _i)
    R4_V_FMAC_F32_E32    (80 + _i), R_VSRC(16 + _i), 5
    %assign _i _i + 1
    %endrep

.skip_%+_k:
    %assign _k _k + 1
    %endrep

    ; Pack 32 F32 (v[80..111]) -> 16 u32 (v[16..31]); element pairs (4j, 4j+1), (4j+2, 4j+3)
    %assign _j 0
    %rep 16
    PACK_2F32_BF16 (16 + _j), (80 + 2*_j), (81 + 2*_j)
    %assign _j _j + 1
    %endrep

    ; Thread tid owns elements it*1024 + tid*4 .. +3 -> bf16 byte offset it*2048 + tid*8
    %assign _i 0
    %rep 8
    R4_GLOBAL_STORE_B32  2, (16 + 2*_i), 4, (2048 * _i)
    R4_GLOBAL_STORE_B32  2, (17 + 2*_i), 4, (2048 * _i + 4)
    %assign _i _i + 1
    %endrep
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
