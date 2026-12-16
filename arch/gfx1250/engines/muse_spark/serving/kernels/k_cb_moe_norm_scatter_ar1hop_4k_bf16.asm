; ============================================================================
; serving/kernels/k_cb_moe_norm_scatter_ar1hop_4k_bf16.asm
; Fused Post-Expert ZC_INSCALED RMSNorm + Deterministic Weighted MoE Scatter
; + 1-Hop Direct 4-GPU 4K Broadcast Push + Poll + Self-Clear + AllReduce!
;
; Replaces k_cb_moe_norm_scatter_bcast4k_bf16 + k_cb_lamp_ar1hop_4k_bf16 on
; 4-GPU TP4 (M <= 64): ZERO grid barrier, ZERO cb_p2p_a traffic, -62 launches!
;
; Kernarg (128B, identical ABI to k_cb_moe_norm_scatter_bcast4k_bf16.asm):
; +0x00..+0x1F: u64 rs_inbox[0..3]
; +0x20..+0x3F: u64 _pad_peers[4..7]
; +0x40: u64 dst_out (bf16[M, 4096], ws.moe_pre_bf16)
; +0x48: u64 tile_dn_f32 (f32[max_tiles*M_TILE, 4096])
; +0x50: u64 tok_tile_slot (i32[M, 8])
; +0x58: u64 topk_weights (f32[M, 8])
; +0x60: u64 w_bf16 (bf16[4096] post_expert_norm, ZC_INSCALED)
; +0x68: u32 M (1..64)
; +0x6C: f32 eps (1e-8f)
; +0x70: u32 my_rank (0..3)
; +0x74: u32 rs_slot_off (rs_slot << 26)
; +0x78..+0x7F: u32 _pad[2]
;
; Launch: block_x = 256, grid_x = M * 256, lds_bytes = 256, vgprs = 64
; ============================================================================
bits 64
%include "gfx1250_strict.inc"
%include "kernels/cb_timeout.inc"

%define LAMP_MEM_MOD 0x003C0000

%macro G1250_GLOBAL_LOAD_B128_SYS 4
    dd (0xEE05C000 | ((%3) & 0x7F))
    dd (LAMP_MEM_MOD | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endmacro

%macro G1250_GLOBAL_STORE_B128 4
    dd (0xEE074000 | ((%3) & 0x7F))
    dd (((%2) & 0xFF) << 23)
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

%macro G1250_GLOBAL_STORE_B128_SYS 4
    dd (0xEE074000 | ((%3) & 0x7F))
    dd (LAMP_MEM_MOD | (((%2) & 0xFF) << 23))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

; RNE pack 2 F32s -> sanitized BF16 dword (-0.0 -> +0.0). Scratch: v14, v15.
; s38=0x7FFF, s39=0xFFFF0000, s44=0x00008000, s45=0x80000000
%macro PACK_2F32_BF16_SAN 3 ; vdst, vlo, vhi
    R4_V_LSHRREV_B32_E32 14, R_IMM(16), (%2)
    R4_V_AND_B32_E32     14, R_IMM(1), 14
    R4_V_ADD_NC_U32_E32  15, 38, (%2)
    R4_V_ADD_NC_U32_E32  15, R_VSRC(14), 15
    R4_V_LSHRREV_B32_E32 15, R_IMM(16), 15
    R4_V_CMP_NE_U32_E32  44, 15
    R4_V_CNDMASK_B32_E32 15, R_IMM(0), 15

    R4_V_LSHRREV_B32_E32 14, R_IMM(16), (%3)
    R4_V_AND_B32_E32     14, R_IMM(1), 14
    R4_V_ADD_NC_U32_E32  (%1), 38, (%3)
    R4_V_ADD_NC_U32_E32  (%1), R_VSRC(14), (%1)
    R4_V_AND_B32_E32     (%1), 39, (%1)
    R4_V_CMP_NE_U32_E32  45, (%1)
    R4_V_CNDMASK_B32_E32 (%1), R_IMM(0), (%1)

    R4_V_OR_B32_E32      (%1), R_VSRC(%1), 15
%endmacro

; RNE pack 2 F32s -> BF16 dword. Scratch: v14, v15. s38=0x7FFF, s39=0xFFFF0000
%macro PACK_2F32_BF16 3 ; vdst, vlo, vhi
    R4_V_LSHRREV_B32_E32 14, R_IMM(16), (%2)
    R4_V_AND_B32_E32     14, R_IMM(1), 14
    R4_V_ADD_NC_U32_E32  15, 38, (%2)
    R4_V_ADD_NC_U32_E32  15, R_VSRC(14), 15
    R4_V_LSHRREV_B32_E32 15, R_IMM(16), 15

    R4_V_LSHRREV_B32_E32 14, R_IMM(16), (%3)
    R4_V_AND_B32_E32     14, R_IMM(1), 14
    R4_V_ADD_NC_U32_E32  (%1), 38, (%3)
    R4_V_ADD_NC_U32_E32  (%1), R_VSRC(14), (%1)
    R4_V_AND_B32_E32     (%1), 39, (%1)

    R4_V_OR_B32_E32      (%1), R_VSRC(%1), 15
%endmacro

GFX1250_KERNEL_DESC 256, 128, 256, 64, 0, 0x80
CB_TIMEOUT_HEADER 80

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = m (0..M-1)
    R4_S_LOAD_B256       48, 0, 0                   ; s[48:55] = rs_inbox[0..3]
    R4_S_LOAD_B256       4,  0, 64                  ; s[4:5]=dst_out, s[6:7]=tile_dn, s[8:9]=slots, s[10:11]=weights
    R4_S_LOAD_B256       12, 0, 96                  ; s[12:13]=w_bf16, s14=M, s15=eps, s16=my_rank, s17=rs_slot_off
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_LT_U32      2, 14
    R4_S_CBRANCH_SCC1    .in_bounds
    R4_S_ENDPGM
.in_bounds:

    ; Save my_rank (s42) and rs_slot_off (s43) before loading slots into s[16:23]
    R4_S_MOV_B32         42, 16
    R4_S_MOV_B32         43, 17

    ; Decompose tid -> wave p (s46 = 0..7) and lane (v3 = 0..31)
    R4_V_LSHRREV_B32_E32 12, R_IMM(5), 0
    R4_V_READFIRSTLANE_B32 46, 12                   ; s46 = p (wave_id 0..7)
    R4_V_LSHLREV_B32_E32 12, R_IMM(2), 12           ; v12 = p * 4 (LDS store off)
    R4_V_AND_B32_E32     3, R_IMM(31), 0            ; v3 = lane (0..31)
    R4_V_MOV_B32_E32     13, R_IMM(0)               ; v13 = 0

    ; Load tok_tile_slot[m, 0..7] -> s[16:23] and topk_weights[m, 0..7] -> s[24:31]
    R4_S_LSHL_B32        32, 2, R_IMM(5)
    R4_S_ADD_CO_U32      8,  8,  32
    R4_S_ADD_CO_CI_U32   9,  9,  R_IMM(0)
    R4_S_ADD_CO_U32      10, 10, 32
    R4_S_ADD_CO_CI_U32   11, 11, R_IMM(0)
    R4_S_LOAD_B256       16, 8,  0
    R4_S_LOAD_B256       24, 10, 0
    R4_S_WAIT_KMCNT      0

    ; Advance dst_out += m * 8192 + p * 1024
    R4_S_LSHL_B32        32, 2,  R_IMM(13)
    R4_S_LSHL_B32        33, 46, R_IMM(10)
    R4_S_ADD_CO_U32      32, 32, 33
    R4_S_ADD_CO_U32      4,  4,  32
    R4_S_ADD_CO_CI_U32   5,  5,  R_IMM(0)

    ; Advance w_bf16 += p * 1024
    R4_S_ADD_CO_U32      12, 12, 33
    R4_S_ADD_CO_CI_U32   13, 13, R_IMM(0)

    ; Advance tile_dn_f32 base by p * 2048 (512 F32s per wave)
    R4_S_LSHL_B32        33, 46, R_IMM(11)
    R4_S_ADD_CO_U32      6,  6,  33
    R4_S_ADD_CO_CI_U32   7,  7,  R_IMM(0)

    ; Per-lane contiguous offsets within wave p's 512-element slice:
    R4_V_LSHLREV_B32_E32 1, R_IMM(5), 3             ; v1 = lane * 32 (F32)
    R4_V_LSHLREV_B32_E32 2, R_IMM(4), 3             ; v2 = lane * 16 (BF16)

    R4_S_MOV_B32_LIT     38, 0x00007FFF
    R4_S_MOV_B32_LIT     39, 0xFFFF0000
    R4_S_MOV_B32_LIT     40, 0x39800000             ; 1.0f / 4096.0f
    R4_S_MOV_B32_LIT     44, 0x00008000
    R4_S_MOV_B32_LIT     45, 0x80000000

    ; Zero accumulators v[48..63]
    %assign _a 48
    %rep 16
    R4_V_MOV_B32_E32     _a, R_IMM(0)
    %assign _a _a + 1
    %endrep

    ; Check if this token has ANY local expert slots
    R4_S_MOV_B32         34, R_IMM(0)
    %assign _k 0
    %rep 8
    R4_S_LSHR_B32        35, (16 + _k), R_IMM(31)
    R4_S_CMP_EQ_U32      35, R_IMM(0)
    R4_S_CBRANCH_SCC0    .chk_next_%+_k
    R4_S_MOV_B32         34, R_IMM(1)
.chk_next_%+_k:
    %assign _k _k + 1
    %endrep
    R4_S_CMP_EQ_U32      34, R_IMM(0)
    R4_S_CBRANCH_SCC1    .do_ar

    ; Preload 16 eff_w = (1.0f + w_bf16) into v[32..47] via 2x B128
    R4_GLOBAL_LOAD_B128  16, 2, 12, 0               ; half 0 (8 BF16s)
    R4_GLOBAL_LOAD_B128  20, 2, 12, 512             ; half 1 (8 BF16s)
    R4_S_WAIT_LOADCNT    0

    %assign _d 0
    %rep 8
    R4_V_LSHLREV_B32_E32 (32 + _d*2 + 0), R_IMM(16), (16 + _d)
    R4_V_AND_B32_E32     (32 + _d*2 + 1), 39, (16 + _d)
    R4_V_ADD_F32_E32     (32 + _d*2 + 0), R_F1, (32 + _d*2 + 0)
    R4_V_ADD_F32_E32     (32 + _d*2 + 1), R_F1, (32 + _d*2 + 1)
    %assign _d _d + 1
    %endrep

    ; Loop over 8 expert slots
    %assign _k 0
    %rep 8
    R4_S_LSHR_B32        34, (16 + _k), R_IMM(31)
    R4_S_CMP_EQ_U32      34, R_IMM(0)
    R4_S_CBRANCH_SCC0    .skip_%+_k

    R4_S_LSHL_B32        35, (16 + _k), R_IMM(14)   ; slot * 16384
    R4_S_ADD_CO_U32      36, 6, 35
    R4_S_ADD_CO_CI_U32   37, 7, R_IMM(0)

    R4_GLOBAL_LOAD_B128  16, 1, 36, 0
    R4_GLOBAL_LOAD_B128  20, 1, 36, 16
    R4_GLOBAL_LOAD_B128  24, 1, 36, 1024
    R4_GLOBAL_LOAD_B128  28, 1, 36, 1040
    R4_S_WAIT_LOADCNT    0

    R4_V_MOV_B32_E32     4, R_IMM(0)
    %assign _i 0
    %rep 16
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), (32 + _i)
    R4_V_FMAC_F32_E32    4, R_VSRC(16 + _i), (16 + _i)
    %assign _i _i + 1
    %endrep

    R4_WAVE32_SUM_F32    4, 5
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 3
    R4_S_AND_SAVEEXEC_B32 41, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .sk_st_%+_k
    R4_DS_STORE_B32      12, 4, (_k * 32)
    R4_S_WAIT_DSCNT      0
.sk_st_%+_k:
    R4_S_MOV_B32         S_EXEC_LO, 41
    R4_S_BARRIER
    R4_DS_LOAD_B128      4,  13, (_k * 32)
    R4_DS_LOAD_B128      8,  13, (_k * 32 + 16)
    R4_S_WAIT_DSCNT      0

    R4_V_ADD_F32_E32     4,  R_VSRC(4),  5
    R4_V_ADD_F32_E32     6,  R_VSRC(6),  7
    R4_V_ADD_F32_E32     8,  R_VSRC(8),  9
    R4_V_ADD_F32_E32     10, R_VSRC(10), 11
    R4_V_ADD_F32_E32     4,  R_VSRC(4),  6
    R4_V_ADD_F32_E32     8,  R_VSRC(8),  10
    R4_V_ADD_F32_E32     4,  R_VSRC(4),  8

    R4_V_MUL_F32_E32     5, 40, 4
    R4_V_ADD_F32_E32     5, 15, 5
    R4_V_RSQ_F32_E32     5, R_VSRC(5)

    %assign _i 0
    %rep 16
    R4_V_MUL_F32_E32     (16 + _i), R_VSRC(16 + _i), 5
    R4_V_FMAC_F32_E32    (48 + _i), (24 + _k), (16 + _i)
    %assign _i _i + 1
    %endrep

.skip_%+_k:
    %assign _k _k + 1
    %endrep

.do_ar:
    ; Step 1: Pack local 16 F32s (v[48..63]) -> 8 sanitized BF16 dwords (v[16..23])
    PACK_2F32_BF16_SAN 16, 48, 49
    PACK_2F32_BF16_SAN 17, 50, 51
    PACK_2F32_BF16_SAN 18, 52, 53
    PACK_2F32_BF16_SAN 19, 54, 55
    PACK_2F32_BF16_SAN 20, 56, 57
    PACK_2F32_BF16_SAN 21, 58, 59
    PACK_2F32_BF16_SAN 22, 60, 61
    PACK_2F32_BF16_SAN 23, 62, 63

    ; Step 2: Push full bf16[M, 4096] directly to all 3 remote peers' rs_inbox!
    ; base_off = rs_slot_off + (m << 13) + (p << 10) -> s33
    R4_S_LSHL_B32        32, 2,  R_IMM(13)
    R4_S_LSHL_B32        33, 46, R_IMM(10)
    R4_S_ADD_CO_U32      33, 32, 33
    R4_S_ADD_CO_U32      33, 33, 43                 ; s33 = rs_slot_off + (m<<13) + (p<<10)

    R4_S_LSHL_B32        32, 42, R_IMM(24)
    R4_S_ADD_CO_U32      32, 32, 33
    R4_V_ADD_NC_U32_E32  24, 32, 2                  ; v24 = push_off for my_rank

    %assign _p 0
    %rep 4
    R4_S_CMP_EQ_U32      42, R_IMM(_p)
    R4_S_CBRANCH_SCC1    .bcast_skip_%[_p]
    G1250_GLOBAL_STORE_B128_SYS 24, 16, (48 + _p * 2), 0
    G1250_GLOBAL_STORE_B128_SYS 24, 20, (48 + _p * 2), 512
.bcast_skip_%[_p]:
    %assign _p _p + 1
    %endrep

    ; Step 3: Select own_rs_inbox -> s[6:7] while remote pushes are in flight!
    R4_S_MOV_B32         6, 48
    R4_S_MOV_B32         7, 49
    R4_S_CMP_EQ_U32      42, R_IMM(1)
    R4_S_CBRANCH_SCC0    .chk_o2
    R4_S_MOV_B32         6, 50
    R4_S_MOV_B32         7, 51
.chk_o2:
    R4_S_CMP_EQ_U32      42, R_IMM(2)
    R4_S_CBRANCH_SCC0    .chk_o3
    R4_S_MOV_B32         6, 52
    R4_S_MOV_B32         7, 53
.chk_o3:
    R4_S_CMP_EQ_U32      42, R_IMM(3)
    R4_S_CBRANCH_SCC0    .own_ok
    R4_S_MOV_B32         6, 54
    R4_S_MOV_B32         7, 55
.own_ok:

    ; Sentinel payload for inbox self-clear -> v[28..31]
    R4_V_MOV_B32_LIT     28, 0x80008000
    R4_V_MOV_B32_LIT     29, 0x80008000
    R4_V_MOV_B32_LIT     30, 0x80008000
    R4_V_MOV_B32_LIT     31, 0x80008000

    ; Precompute all 4 peer inbox offsets in v[24..27] (overwrites v24 safely after push issue? Wait: keep v24 = push_off?
    ; Better: put poll_off[0..3] in v[4..7] so v24 stays untouched until S_WAIT_STORECNT!)
    %assign _p 0
    %rep 4
    R4_S_MOV_B32_LIT     34, (_p << 24)
    R4_S_ADD_CO_U32      34, 33, 34
    R4_V_ADD_NC_U32_E32  (4 + _p), 34, 2            ; v[4..7] = poll_off[0..3]
    %assign _p _p + 1
    %endrep

    ; Step 4a: PARALLEL 3-Peer Poll Half 0 (off=0, 1x XGMI RTT!) + Self-Clear + Sum into v[48..55]
    %assign _p 0
    %rep 4
    R4_S_CMP_EQ_U32      42, R_IMM(_p)
    R4_S_CBRANCH_SCC0    .cp0_sk_%[_p]
    R4_V_MOV_B32_E32     (32 + _p * 4 + 0), R_VSRC(16)
    R4_V_MOV_B32_E32     (32 + _p * 4 + 1), R_VSRC(17)
    R4_V_MOV_B32_E32     (32 + _p * 4 + 2), R_VSRC(18)
    R4_V_MOV_B32_E32     (32 + _p * 4 + 3), R_VSRC(19)
.cp0_sk_%[_p]:
    %assign _p _p + 1
    %endrep

    R4_S_MOV_B32_LIT     35, 0x04000000
.spin_h0:
    %assign _p 0
    %rep 4
    R4_S_CMP_EQ_U32      42, R_IMM(_p)
    R4_S_CBRANCH_SCC1    .ld0_sk_%[_p]
    G1250_GLOBAL_LOAD_B128_SYS (32 + _p * 4), (4 + _p), 6, 0
.ld0_sk_%[_p]:
    %assign _p _p + 1
    %endrep
    R4_S_WAIT_LOADCNT    0

    R4_S_MOV_B32         36, R_IMM(0)
    %assign _p 0
    %rep 4
    R4_S_CMP_EQ_U32      42, R_IMM(_p)
    R4_S_CBRANCH_SCC1    .chk0_sk_%[_p]
    %assign _d 0
    %rep 4
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), (32 + _p * 4 + _d)
    R4_V_CMP_EQ_U32_E32  45, 14
    R4_S_OR_B32          36, 36, S_VCC_LO
    R4_V_AND_B32_E32     14, 39, (32 + _p * 4 + _d)
    R4_V_CMP_EQ_U32_E32  45, 14
    R4_S_OR_B32          36, 36, S_VCC_LO
    %assign _d _d + 1
    %endrep
.chk0_sk_%[_p]:
    %assign _p _p + 1
    %endrep

    R4_S_CMP_EQ_U32      36, R_IMM(0)
    R4_S_CBRANCH_SCC1    .clr_h0
    R4_S_NOP             15
    R4_S_SUB_CO_U32      35, 35, R_IMM(1)
    R4_S_CMP_EQ_U32      35, R_IMM(0)
    R4_S_CBRANCH_SCC0    .spin_h0
    CB_TIMEOUT           12
    R4_S_BRANCH          .timeout_exit

.clr_h0:
    %assign _p 0
    %rep 4
    R4_S_CMP_EQ_U32      42, R_IMM(_p)
    R4_S_CBRANCH_SCC1    .clr0_sk_%[_p]
    G1250_GLOBAL_STORE_B128_SYS (4 + _p), 28, 6, 0
.clr0_sk_%[_p]:
    %assign _p _p + 1
    %endrep

    ; Deterministic 0..3 F32 reduction Half 0 -> v[48..55]
    %assign _d 0
    %rep 4
    R4_V_LSHLREV_B32_E32 (48 + _d*2 + 0), R_IMM(16), (32 + _d)
    R4_V_AND_B32_E32     (48 + _d*2 + 1), 39, (32 + _d)
    %assign _d _d + 1
    %endrep
    %assign _p 1
    %rep 3
    %assign _d 0
    %rep 4
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), (32 + _p * 4 + _d)
    R4_V_AND_B32_E32     15, 39, (32 + _p * 4 + _d)
    R4_V_ADD_F32_E32     (48 + _d*2 + 0), R_VSRC(48 + _d*2 + 0), 14
    R4_V_ADD_F32_E32     (48 + _d*2 + 1), R_VSRC(48 + _d*2 + 1), 15
    %assign _d _d + 1
    %endrep
    %assign _p _p + 1
    %endrep

    ; Step 4b: PARALLEL 3-Peer Poll Half 1 (off=512) + Self-Clear + Sum into v[56..63]
    %assign _p 0
    %rep 4
    R4_S_CMP_EQ_U32      42, R_IMM(_p)
    R4_S_CBRANCH_SCC0    .cp1_sk_%[_p]
    R4_V_MOV_B32_E32     (32 + _p * 4 + 0), R_VSRC(20)
    R4_V_MOV_B32_E32     (32 + _p * 4 + 1), R_VSRC(21)
    R4_V_MOV_B32_E32     (32 + _p * 4 + 2), R_VSRC(22)
    R4_V_MOV_B32_E32     (32 + _p * 4 + 3), R_VSRC(23)
.cp1_sk_%[_p]:
    %assign _p _p + 1
    %endrep

    R4_S_MOV_B32_LIT     35, 0x04000000
.spin_h1:
    %assign _p 0
    %rep 4
    R4_S_CMP_EQ_U32      42, R_IMM(_p)
    R4_S_CBRANCH_SCC1    .ld1_sk_%[_p]
    G1250_GLOBAL_LOAD_B128_SYS (32 + _p * 4), (4 + _p), 6, 512
.ld1_sk_%[_p]:
    %assign _p _p + 1
    %endrep
    R4_S_WAIT_LOADCNT    0

    R4_S_MOV_B32         36, R_IMM(0)
    %assign _p 0
    %rep 4
    R4_S_CMP_EQ_U32      42, R_IMM(_p)
    R4_S_CBRANCH_SCC1    .chk1_sk_%[_p]
    %assign _d 0
    %rep 4
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), (32 + _p * 4 + _d)
    R4_V_CMP_EQ_U32_E32  45, 14
    R4_S_OR_B32          36, 36, S_VCC_LO
    R4_V_AND_B32_E32     14, 39, (32 + _p * 4 + _d)
    R4_V_CMP_EQ_U32_E32  45, 14
    R4_S_OR_B32          36, 36, S_VCC_LO
    %assign _d _d + 1
    %endrep
.chk1_sk_%[_p]:
    %assign _p _p + 1
    %endrep

    R4_S_CMP_EQ_U32      36, R_IMM(0)
    R4_S_CBRANCH_SCC1    .clr_h1
    R4_S_NOP             15
    R4_S_SUB_CO_U32      35, 35, R_IMM(1)
    R4_S_CMP_EQ_U32      35, R_IMM(0)
    R4_S_CBRANCH_SCC0    .spin_h1
    CB_TIMEOUT           13
    R4_S_BRANCH          .timeout_exit

.clr_h1:
    %assign _p 0
    %rep 4
    R4_S_CMP_EQ_U32      42, R_IMM(_p)
    R4_S_CBRANCH_SCC1    .clr1_sk_%[_p]
    G1250_GLOBAL_STORE_B128_SYS (4 + _p), 28, 6, 512
.clr1_sk_%[_p]:
    %assign _p _p + 1
    %endrep

    ; Deterministic 0..3 F32 reduction Half 1 -> v[56..63]
    %assign _d 0
    %rep 4
    R4_V_LSHLREV_B32_E32 (56 + _d*2 + 0), R_IMM(16), (32 + _d)
    R4_V_AND_B32_E32     (56 + _d*2 + 1), 39, (32 + _d)
    %assign _d _d + 1
    %endrep
    %assign _p 1
    %rep 3
    %assign _d 0
    %rep 4
    R4_V_LSHLREV_B32_E32 14, R_IMM(16), (32 + _p * 4 + _d)
    R4_V_AND_B32_E32     15, 39, (32 + _p * 4 + _d)
    R4_V_ADD_F32_E32     (56 + _d*2 + 0), R_VSRC(56 + _d*2 + 0), 14
    R4_V_ADD_F32_E32     (56 + _d*2 + 1), R_VSRC(56 + _d*2 + 1), 15
    %assign _d _d + 1
    %endrep
    %assign _p _p + 1
    %endrep

    ; Step 5: RNE pack 16 F32s (v[48..63]) -> 8 BF16 dwords (v[32..39], avoiding WAR hazard on in-flight push v[16..23]!)
    PACK_2F32_BF16       32, 48, 49
    PACK_2F32_BF16       33, 50, 51
    PACK_2F32_BF16       34, 52, 53
    PACK_2F32_BF16       35, 54, 55
    PACK_2F32_BF16       36, 56, 57
    PACK_2F32_BF16       37, 58, 59
    PACK_2F32_BF16       38, 60, 61
    PACK_2F32_BF16       39, 62, 63

    G1250_GLOBAL_STORE_B128 2, 32, 4, 0
    G1250_GLOBAL_STORE_B128 2, 36, 4, 512

.timeout_exit:
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
