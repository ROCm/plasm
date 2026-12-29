; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; k_q38_hc_ops.asm - RDNA4 (gfx1201, auto-translates to gfx1151)
; Multi-Mode Hyper-Connection, PLE, RMSNorm & MTP-Combine Kernel (B >= 1)
;
; Uniform Kernarg (80B):
;   +0x00..0x20: u64 p0..p4
;   +0x28: u32 B, +0x2C: u32 D (2560/10240), +0x30: u32 mode (0..7)
;   +0x34: u32 param0, +0x38: f32 fparam0, +0x3C: u32 reserved
;   +0x40: u64 ring_base (mode 5 optional ring), +0x48: u32 ring_stride, +0x4C: u32 ring_packed
;
; Modes (all block_x = 256):
;   0: hc_norm      p0=out_n4[B,4,2560], p1=in_xhc, p2=w_bf16[10240], grid=B*4*256, lds=1024
;   1: hc_inject    p0=out_inj[B,4], p1=in_n4, p2=inj_w[4,10240], grid=B*4*256, lds=1024
;   2: hc_mix       p0=out_mixed[B,2560], p1=up4, p2=n4, grid=B*10*256, lds=0
;   3: hc_write     p0=xhc_inout, p1=sub_out, p2=inj, grid=B*40*256, lds=0
;   4: ple_gate     p0=out_gv, p1=key_n, p2=query_n, p3=val, grid=B*4*256, lds=1024
;   5: ple_conv_add p0=xhc_inout, p1=gv, p2=gvn, p3=state[9,10240], p4=conv_w[10240,4], grid=40*256
;   6: rmsnorm      p0=out[B,D], p1=in[B,D], p2=w_bf16[D], grid=B*256, lds=1024
;   7: mtp_combine  p0=out_xhc, p1=fc_hid, p2=fc_emb, grid=B*40*256, lds=0
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "stq_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 1024, 32, 0, 0x80
times (256 - 64) db 0

; 1-barrier 256-thread sum reduction of VGPR %1 -> result in %2 (uses v28..v31, s28, s29)
%macro LDS_SUM_256 2
    R4_V_AND_B32_E32     28, R_IMM(31), 0           ; lane (0..31)
    R4_V_MOV_B32_E32     29, R_VSRC(%1)
%assign _rx 1
%rep 5
    R4_V_XOR_B32_E32     30, R_IMM(_rx), 28
    R4_V_LSHLREV_B32_E32 30, R_IMM(2), 30
    R4_DS_BPERMUTE_B32   31, 30, 29
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     29, R_VSRC(29), 31
%assign _rx (_rx * 2)
%endrep
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 28
    R4_S_AND_SAVEEXEC_B32 29, S_VCC_LO
    R4_S_CBRANCH_EXECZ   %%sk_st
    R4_V_LSHRREV_B32_E32 30, R_IMM(5), 0            ; wave (0..7)
    R4_V_LSHLREV_B32_E32 30, R_IMM(2), 30           ; wave * 4
    R4_DS_STORE_B32      30, 29, 0
    R4_S_WAIT_DSCNT      0
%%sk_st:
    R4_S_MOV_B32         S_EXEC_LO, 29
    R4_S_BARRIER
    R4_V_MOV_B32_E32     28, R_IMM(0)
    R4_DS_LOAD_B32       29, 28, 0
    R4_DS_LOAD_B32       30, 28, 4
    R4_DS_LOAD_B32       31, 28, 8
    R4_DS_LOAD_B32       %2, 28, 12
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     29, R_VSRC(29), 30
    R4_V_ADD_F32_E32     31, R_VSRC(31), %2
    R4_V_ADD_F32_E32     29, R_VSRC(29), 31
    R4_DS_LOAD_B32       30, 28, 16
    R4_DS_LOAD_B32       31, 28, 20
    R4_DS_LOAD_B32       %2, 28, 24
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     30, R_VSRC(30), 31
    R4_V_ADD_F32_E32     30, R_VSRC(30), %2
    R4_DS_LOAD_B32       31, 28, 28
    R4_S_WAIT_DSCNT      0
    R4_V_ADD_F32_E32     30, R_VSRC(30), 31
    R4_V_ADD_F32_E32     %2, R_VSRC(29), 30
%endmacro

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4, 0, 0                    ; s[4:5]=p0, s[6:7]=p1, s[8:9]=p2, s[10:11]=p3
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=p4, s14=B, s15=D, s16=mode, s17=param0, s18=fparam0
    R4_S_LOAD_B128       32, 0, 64                  ; s[32:33]=ring_base, s34=ring_stride, s35=ring_packed
    R4_S_WAIT_KMCNT      0

    R4_S_CMP_EQ_U32      16, R_IMM(0)
    R4_S_CBRANCH_SCC1    .mode0_hc_norm
    R4_S_CMP_EQ_U32      16, R_IMM(1)
    R4_S_CBRANCH_SCC1    .mode1_hc_inject
    R4_S_CMP_EQ_U32      16, R_IMM(2)
    R4_S_CBRANCH_SCC1    .mode2_hc_mix
    R4_S_CMP_EQ_U32      16, R_IMM(3)
    R4_S_CBRANCH_SCC1    .mode3_hc_write
    R4_S_CMP_EQ_U32      16, R_IMM(4)
    R4_S_CBRANCH_SCC1    .mode4_ple_gate
    R4_S_CMP_EQ_U32      16, R_IMM(5)
    R4_S_CBRANCH_SCC1    .mode5_ple_conv
    R4_S_CMP_EQ_U32      16, R_IMM(6)
    R4_S_CBRANCH_SCC1    .mode6_rmsnorm
    R4_S_CMP_EQ_U32      16, R_IMM(7)
    R4_S_CBRANCH_SCC1    .mode7_mtp_combine
    R4_S_BRANCH          .done

; ============================================================================
; mode 0: hc_norm (tgid = b*4 + c, 256 threads over 2560 dims = 10 iters)
; ============================================================================
.mode0_hc_norm:
    R4_S_AND_B32         20, 2, R_IMM(3)            ; c = tgid & 3
    ; in/out offset = tgid * 10240 bytes
    R4_S_MOV_B32_LIT     21, 10240
    R4_S_MUL_I32         22, 2, 21
    R4_S_MUL_HI_U32      23, 2, 21
    R4_S_ADD_CO_U32      4, 4, 22
    R4_S_ADD_CO_CI_U32   5, 5, 23                   ; out[b,c]
    R4_S_ADD_CO_U32      6, 6, 22
    R4_S_ADD_CO_CI_U32   7, 7, 23                   ; in[b,c]
    ; w_bf16 offset = c * 5120 bytes
    R4_S_MOV_B32_LIT     21, 5120
    R4_S_MUL_I32         22, 20, 21
    R4_S_ADD_CO_U32      8, 8, 22
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    ; Single-pass VGPR-cached hc_norm: load all 10 elems into v[10..19] in 1 burst.
    ; Split into two 5-elem base pointers (base0 = +0, base1 = +5120) so all offsets <= 4096.
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 0             ; tid * 4
    R4_V_LSHLREV_B32_E32 6, R_IMM(1), 0             ; tid * 2
    R4_S_MOV_B32_LIT     24, 5120
    R4_S_ADD_CO_U32      10, 6, 24
    R4_S_ADD_CO_CI_U32   11, 7, R_IMM(0)            ; in + 5120
    R4_S_ADD_CO_U32      12, 4, 24
    R4_S_ADD_CO_CI_U32   13, 5, R_IMM(0)            ; out + 5120
    R4_S_MOV_B32_LIT     24, 2560
    R4_S_ADD_CO_U32      14, 8, 24
    R4_S_ADD_CO_CI_U32   15, 9, R_IMM(0)            ; w + 2560

%assign _k 0
%rep 5
    R4_GLOBAL_LOAD_B32   (10 + _k), 3, 6,  (_k * 1024)
    R4_GLOBAL_LOAD_B32   (15 + _k), 3, 10, (_k * 1024)
%assign _k (_k + 1)
%endrep
    ; Also prefetch first 5 bf16 weights into v[20..24] while x loads run.
%assign _k 0
%rep 5
    R4_GLOBAL_LOAD_U16   (20 + _k), 6, 8, (_k * 512)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0

    R4_V_MOV_B32_E32     1, R_IMM(0)
%assign _k 0
%rep 10
    R4_V_FMAC_F32_E32    1, R_VSRC(10 + _k), (10 + _k)
%assign _k (_k + 1)
%endrep

    LDS_SUM_256          1, 5                       ; v5 = total sum_sq
    R4_V_MUL_F32_LIT     5, 0x39CCCCCD, 5           ; * (1/2560)
    R4_V_ADD_F32_LIT     5, 0x358637BD, 5           ; + 1e-6
    R4_V_RSQ_F32_E32     5, R_VSRC(5)               ; v5 = inv_rms

    ; Store first 5 normalized outputs while loading second 5 bf16 weights
%assign _k 0
%rep 5
    R4_V_LSHLREV_B32_E32 (20 + _k), R_IMM(16), (20 + _k)
    R4_V_MUL_F32_E32     (10 + _k), R_VSRC(10 + _k), 5
    R4_V_MUL_F32_E32     (10 + _k), R_VSRC(10 + _k), (20 + _k)
    R4_GLOBAL_STORE_B32  3, (10 + _k), 4, (_k * 1024)
%assign _k (_k + 1)
%endrep
%assign _k 0
%rep 5
    R4_GLOBAL_LOAD_U16   (20 + _k), 6, 14, (_k * 512)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0
%assign _k 0
%rep 5
    R4_V_LSHLREV_B32_E32 (20 + _k), R_IMM(16), (20 + _k)
    R4_V_MUL_F32_E32     (15 + _k), R_VSRC(15 + _k), 5
    R4_V_MUL_F32_E32     (15 + _k), R_VSRC(15 + _k), (20 + _k)
    R4_GLOBAL_STORE_B32  3, (15 + _k), 12, (_k * 1024)
%assign _k (_k + 1)
%endrep
    R4_S_BRANCH          .done

; ============================================================================
; mode 1: hc_inject (tgid = b*4 + c, dot over 10240 dims -> 2*sigmoid(0.25*dot))
; ============================================================================
.mode1_hc_inject:
    R4_S_LSHR_B32        20, 2, R_IMM(2)            ; b = tgid >> 2
    R4_S_AND_B32         21, 2, R_IMM(3)            ; c = tgid & 3
    ; n4[b] offset = b * 40960 bytes
    R4_S_MOV_B32_LIT     22, 40960
    R4_S_MUL_I32         23, 20, 22
    R4_S_MUL_HI_U32      24, 20, 22
    R4_S_ADD_CO_U32      6, 6, 23
    R4_S_ADD_CO_CI_U32   7, 7, 24
    ; inj_w[c] offset = c * 20480 bytes (10240 bf16)
    R4_S_MOV_B32_LIT     22, 20480
    R4_S_MUL_I32         23, 21, 22
    R4_S_ADD_CO_U32      8, 8, 23
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)

    ; 10240 elems / 256 threads = 40 elems/thread -> 10 iters of 4x unrolled loads
    R4_S_MOV_B32_LIT     24, 4096                   ; 1024 * 4 bytes (n4 stride)
    R4_S_MOV_B32_LIT     25, 2048                   ; 1024 * 2 bytes (w stride)
    R4_S_MOV_B32         26, R_IMM(10)              ; 10 iters
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 0             ; tid * 4
    R4_V_LSHLREV_B32_E32 6, R_IMM(1), 0             ; tid * 2
.m1_dot:
%assign _k 0
%rep 4
    R4_GLOBAL_LOAD_B32   (10 + _k), 3, 6, (_k * 1024)
    R4_GLOBAL_LOAD_U16   (14 + _k), 6, 8, (_k * 512)
%assign _k (_k + 1)
%endrep
    R4_S_WAIT_LOADCNT    0
%assign _k 0
%rep 4
    R4_V_LSHLREV_B32_E32 (14 + _k), R_IMM(16), (14 + _k)
    R4_V_FMAC_F32_E32    1, R_VSRC(10 + _k), (14 + _k)
%assign _k (_k + 1)
%endrep
    R4_S_ADD_CO_U32      6, 6, 24
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      8, 8, 25
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_SUB_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m1_dot

    LDS_SUM_256          1, 5                       ; v5 = dot
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 0
    R4_S_AND_SAVEEXEC_B32 26, S_VCC_LO
    R4_S_CBRANCH_EXECZ   .done
    ; raw = 0.25 * dot; g = 2.0 * sigmoid(raw)
    R4_V_MUL_F32_LIT     5, 0x3E800000, 5           ; * 0.25f
    R4_V_MUL_F32_LIT     5, 0xBFB8AA3B, 5           ; * (-log2(e))
    R4_V_EXP_F32_E32     5, R_VSRC(5)
    R4_V_ADD_F32_E32     5, R_F1, 5
    R4_V_RCP_F32_E32     5, R_VSRC(5)
    R4_V_MUL_F32_LIT     5, 0x40000000, 5           ; * 2.0f
    R4_V_MOV_B32_E32     3, 2
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 3             ; tgid * 4
    R4_GLOBAL_STORE_B32  3, 5, 4, 0
    R4_S_BRANCH          .done

; ============================================================================
; mode 2: hc_mix (tgid = b*10 + blk, 256 elems/WG)
; ============================================================================
.mode2_hc_mix:
    R4_S_MOV_B32_LIT     22, 0xCCCCCCCD
    R4_S_MUL_HI_U32      20, 2, 22
    R4_S_LSHR_B32        20, 20, R_IMM(3)           ; b = tgid / 10
    R4_S_MUL_I32         21, 20, R_IMM(10)
    R4_S_SUB_CO_U32      21, 2, 21                  ; blk = tgid % 10
    R4_S_LSHL_B32        22, 21, R_IMM(8)           ; blk * 256
    R4_V_ADD_NC_U32_E32  1, 22, 0                   ; col (0..2559)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 1             ; col * 4

    ; up4[b,0] and n4[b,0] offset = b * 40960
    R4_S_MOV_B32_LIT     22, 40960
    R4_S_MUL_I32         23, 20, 22
    R4_S_MUL_HI_U32      24, 20, 22
    R4_S_ADD_CO_U32      6, 6, 23
    R4_S_ADD_CO_CI_U32   7, 7, 24                   ; up4[b,0]
    R4_S_ADD_CO_U32      8, 8, 23
    R4_S_ADD_CO_CI_U32   9, 9, 24                   ; n4[b,0]

    R4_V_MOV_B32_E32     10, R_IMM(0)               ; acc
    R4_S_MOV_B32_LIT     25, 10240                  ; stream stride = 2560*4
    R4_S_MOV_B32         26, R_IMM(4)
.m2_lp:
    R4_GLOBAL_LOAD_B32   4, 2, 6, 0                 ; up4[b,c,col]
    R4_GLOBAL_LOAD_B32   5, 2, 8, 0                 ; n4[b,c,col]
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_LIT     4, 0xBFB8AA3B, 4
    R4_V_EXP_F32_E32     4, R_VSRC(4)
    R4_V_ADD_F32_E32     4, R_F1, 4
    R4_V_RCP_F32_E32     4, R_VSRC(4)               ; sigmoid(up4)
    R4_V_FMAC_F32_E32    10, R_VSRC(4), 5
    R4_S_ADD_CO_U32      6, 6, 25
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      8, 8, 25
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_SUB_CO_U32      26, 26, R_IMM(1)
    R4_S_CMP_EQ_U32      26, R_IMM(0)
    R4_S_CBRANCH_SCC0    .m2_lp

    R4_V_MUL_F32_LIT     10, 0x3E800000, 10         ; * 0.25f (mean over 4 streams)
    R4_S_MUL_I32         23, 20, 25                 ; b * 10240
    R4_S_MUL_HI_U32      24, 20, 25
    R4_S_ADD_CO_U32      4, 4, 23
    R4_S_ADD_CO_CI_U32   5, 5, 24
    R4_GLOBAL_STORE_B32  2, 10, 4, 0
    R4_S_BRANCH          .done

; ============================================================================
; mode 3: hc_write (tgid = b*40 + c*10 + blk, 256 elems/WG)
; ============================================================================
.mode3_hc_write:
    ; bc = tgid / 10, blk = tgid % 10; b = bc >> 2, c = bc & 3
    R4_S_MOV_B32_LIT     22, 0xCCCCCCCD
    R4_S_MUL_HI_U32      20, 2, 22
    R4_S_LSHR_B32        20, 20, R_IMM(3)           ; bc = tgid / 10
    R4_S_MUL_I32         21, 20, R_IMM(10)
    R4_S_SUB_CO_U32      21, 2, 21                  ; blk (0..9)
    R4_S_LSHR_B32        22, 20, R_IMM(2)           ; b = bc >> 2

    ; Load scalar inj[bc]
    R4_S_LSHL_B32        23, 20, R_IMM(2)
    R4_S_ADD_CO_U32      8, 8, 23
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_LOAD_B32        24, 8, 0                   ; s24 = inj[b,c] f32
    R4_S_WAIT_KMCNT      0

    ; xhc[bc] += sub_out[b] * inj
    R4_S_MOV_B32_LIT     25, 10240
    R4_S_MUL_I32         26, 20, 25
    R4_S_MUL_HI_U32      27, 20, 25
    R4_S_ADD_CO_U32      4, 4, 26
    R4_S_ADD_CO_CI_U32   5, 5, 27                   ; xhc[b,c]
    R4_S_MUL_I32         26, 22, 25
    R4_S_MUL_HI_U32      27, 22, 25
    R4_S_ADD_CO_U32      6, 6, 26
    R4_S_ADD_CO_CI_U32   7, 7, 27                   ; sub_out[b]

    R4_S_LSHL_B32        23, 21, R_IMM(8)           ; blk * 256
    R4_V_ADD_NC_U32_E32  1, 23, 0
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 1
    R4_GLOBAL_LOAD_B32   4, 2, 4, 0                 ; xhc
    R4_GLOBAL_LOAD_B32   5, 2, 6, 0                 ; sub_out
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    4, 24, 5
    R4_GLOBAL_STORE_B32  2, 4, 4, 0
    R4_S_BRANCH          .done

; ============================================================================
; mode 4: ple_gate (tgid = b*4 + c, 256 threads over 2560 dims)
; ============================================================================
.mode4_ple_gate:
    R4_S_LSHR_B32        20, 2, R_IMM(2)            ; b
    R4_S_MOV_B32_LIT     21, 10240
    R4_S_MUL_I32         22, 2, 21
    R4_S_MUL_HI_U32      23, 2, 21
    R4_S_ADD_CO_U32      4, 4, 22
    R4_S_ADD_CO_CI_U32   5, 5, 23                   ; gv[b,c]
    R4_S_ADD_CO_U32      6, 6, 22
    R4_S_ADD_CO_CI_U32   7, 7, 23                   ; key_n[b,c]
    R4_S_ADD_CO_U32      8, 8, 22
    R4_S_ADD_CO_CI_U32   9, 9, 23                   ; query_n[b,c]
    R4_S_MUL_I32         22, 20, 21
    R4_S_MUL_HI_U32      23, 20, 21
    R4_S_ADD_CO_U32      10, 10, 22
    R4_S_ADD_CO_CI_U32   11, 11, 23                 ; val[b]

    R4_S_MOV_B32_LIT     24, 256
    R4_S_MOV_B32_LIT     25, 2560
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_E32     2, R_VSRC(0)
.m4_dot:
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 2
    R4_GLOBAL_LOAD_B32   4, 3, 6, 0
    R4_GLOBAL_LOAD_B32   5, 3, 8, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    1, R_VSRC(4), 5
    R4_V_ADD_NC_U32_E32  2, 24, 2
    R4_V_CMP_GT_U32_E32  25, 2
    R4_S_CBRANCH_VCCNZ   .m4_dot

    LDS_SUM_256          1, 7                       ; v7 = dot
    ; s = dot / sqrt(2560) (0x3CA1A534)
    R4_V_MUL_F32_LIT     7, 0x3CA1A534, 7
    R4_S_MOV_B32_LIT     26, 0x7FFFFFFF
    R4_S_MOV_B32_LIT     27, 0x80000000
    R4_S_MOV_B32_LIT     28, 0x358637BD             ; 1e-6f
    R4_V_AND_B32_E32     8, 26, 7                   ; |s|
    R4_V_MAX_NUM_F32_E32 8, 28, 8                   ; max(|s|, 1e-6)
    R4_V_RSQ_F32_E32     9, R_VSRC(8)
    R4_V_MUL_F32_E32     8, R_VSRC(8), 9            ; sqrt(max(|s|, 1e-6))
    R4_V_AND_B32_E32     9, 27, 7                   ; sign(s)
    R4_V_OR_B32_E32      8, R_VSRC(8), 9
    R4_V_MOV_B32_E32     9, R_IMM(0)
    R4_V_CMP_EQ_U32_E32  R_IMM(0), 7
    R4_V_CNDMASK_B32_E32 8, R_VSRC(8), 9            ; 0 if s==0
    ; gate = sigmoid(v8)
    R4_V_MUL_F32_LIT     8, 0xBFB8AA3B, 8
    R4_V_EXP_F32_E32     8, R_VSRC(8)
    R4_V_ADD_F32_E32     8, R_F1, 8
    R4_V_RCP_F32_E32     8, R_VSRC(8)               ; v8 = gate

    R4_V_MOV_B32_E32     2, R_VSRC(0)
.m4_out:
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 2
    R4_GLOBAL_LOAD_B32   4, 3, 10, 0                ; val[b, i]
    R4_S_WAIT_LOADCNT    0
    R4_V_MUL_F32_E32     4, R_VSRC(4), 8
    R4_GLOBAL_STORE_B32  3, 4, 4, 0
    R4_V_ADD_NC_U32_E32  2, 24, 2
    R4_V_CMP_GT_U32_E32  25, 2
    R4_S_CBRANCH_VCCNZ   .m4_out
    R4_S_BRANCH          .done

; ============================================================================
; mode 5: ple_conv_add (K=4, dilation=3, state_len=9, C=10240, grid=40*256)
; p0=xhc[B,10240], p1=gv[B,10240], p2=gvn[B,10240], p3=state[9,10240], p4=conv_w[10240,4] bf16
; ============================================================================
.mode5_ple_conv:
    R4_S_LSHL_B32        20, 2, R_IMM(8)            ; tgid * 256
    R4_V_ADD_NC_U32_E32  1, 20, 0                   ; v1 = ch (0..10239)
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 1             ; v2 = ch * 4 (f32 offset)

    ; Load 4 conv weights conv_w[ch, 0..3] (bf16[10240, 4] -> ch*8 bytes)
    R4_V_LSHLREV_B32_E32 3, R_IMM(3), 1             ; ch * 8
    R4_GLOBAL_LOAD_B64   16, 3, 12, 0               ; v16 = {w0,w1}, v17 = {w2,w3}
    ; Load 9 history slots state[0..8, ch] (row stride = 40960 bytes)
    R4_S_MOV_B32_LIT     21, 40960
    R4_S_MOV_B32         22, 10
    R4_S_MOV_B32         23, 11                     ; s[22:23] = state ptr
%assign _s 0
%rep 9
    R4_GLOBAL_LOAD_B32   (4 + _s), 2, 22, 0
    R4_S_ADD_CO_U32      22, 22, 21
    R4_S_ADD_CO_CI_U32   23, 23, R_IMM(0)
%assign _s (_s + 1)
%endrep
    R4_S_WAIT_LOADCNT    0

    ; Unpack w0..w3 bf16 -> f32 in v18..v21
    R4_V_LSHLREV_B32_E32 18, R_IMM(16), 16          ; w0
    R4_S_MOV_B32_LIT     24, 0xFFFF0000
    R4_V_AND_B32_E32     19, 24, 16                 ; w1
    R4_V_LSHLREV_B32_E32 20, R_IMM(16), 17          ; w2
    R4_V_AND_B32_E32     21, 24, 17                 ; w3

    ; Unpack optional ring args for mode 5 (s36=ring_active, s37=slot0, s38=ring_n)
    R4_S_OR_B32          36, 32, 33
    R4_S_MOV_B32_LIT     39, 0xFFFF
    R4_S_AND_B32         37, 35, 39
    R4_S_LSHR_B32        38, 35, R_IMM(16)

    ; Loop b = 0..B-1 sequentially per channel:
    ;   conv = w0*s[0] + w1*s[3] + w2*s[6] + w3*gvn[b]
    ;   xhc[b] += gv[b] + silu(conv)
    ;   shift s[0..7] <- s[1..8], s[8] <- gvn[b]
    R4_S_MOV_B32         25, R_IMM(0)
.m5_tok:
    R4_GLOBAL_LOAD_B32   13, 2, 8, 0                ; v13 = gvn[b, ch]
    R4_GLOBAL_LOAD_B32   14, 2, 6, 0                ; v14 = gv[b, ch]
    R4_GLOBAL_LOAD_B32   15, 2, 4, 0                ; v15 = xhc[b, ch]
    R4_S_WAIT_LOADCNT    0

    R4_V_MUL_F32_E32     22, R_VSRC(18), 4          ; w0 * s[0]
    R4_V_FMAC_F32_E32    22, R_VSRC(19), 7          ; + w1 * s[3]
    R4_V_FMAC_F32_E32    22, R_VSRC(20), 10         ; + w2 * s[6]
    R4_V_FMAC_F32_E32    22, R_VSRC(21), 13         ; + w3 * gvn[b]
    ; silu(v22)
    R4_V_MUL_F32_LIT     23, 0xBFB8AA3B, 22
    R4_V_EXP_F32_E32     23, R_VSRC(23)
    R4_V_ADD_F32_E32     23, R_F1, 23
    R4_V_RCP_F32_E32     23, R_VSRC(23)
    R4_V_FMAC_F32_E32    14, R_VSRC(22), 23         ; gv + silu(conv)
    R4_V_ADD_F32_E32     15, R_VSRC(15), 14         ; xhc += gv + silu(conv)
    R4_GLOBAL_STORE_B32  2, 15, 4, 0

    ; Shift state window
    R4_V_MOV_B32_E32     4,  R_VSRC(5)
    R4_V_MOV_B32_E32     5,  R_VSRC(6)
    R4_V_MOV_B32_E32     6,  R_VSRC(7)
    R4_V_MOV_B32_E32     7,  R_VSRC(8)
    R4_V_MOV_B32_E32     8,  R_VSRC(9)
    R4_V_MOV_B32_E32     9,  R_VSRC(10)
    R4_V_MOV_B32_E32     10, R_VSRC(11)
    R4_V_MOV_B32_E32     11, R_VSRC(12)
    R4_V_MOV_B32_E32     12, R_VSRC(13)

    ; Optional per-token ring store (MTP verify B = 2..4)
    R4_S_CMP_EQ_U32      36, R_IMM(0)
    R4_S_CBRANCH_SCC1    .m5_skip_ring
    R4_S_MUL_I32         26, 37, 34
    R4_S_MUL_HI_U32      27, 37, 34
    R4_S_ADD_CO_U32      22, 32, 26
    R4_S_ADD_CO_CI_U32   23, 33, 27
%assign _s 0
%rep 9
    R4_GLOBAL_STORE_B32  2, (4 + _s), 22, 0
    R4_S_ADD_CO_U32      22, 22, 21
    R4_S_ADD_CO_CI_U32   23, 23, R_IMM(0)
%assign _s (_s + 1)
%endrep
    R4_S_ADD_CO_U32      37, 37, R_IMM(1)
    R4_S_CMP_LT_U32      37, 38
    R4_S_CBRANCH_SCC1    .m5_skip_ring
    R4_S_SUB_CO_U32      37, 37, 38
.m5_skip_ring:

    R4_S_ADD_CO_U32      4, 4, 21
    R4_S_ADD_CO_CI_U32   5, 5, R_IMM(0)
    R4_S_ADD_CO_U32      6, 6, 21
    R4_S_ADD_CO_CI_U32   7, 7, R_IMM(0)
    R4_S_ADD_CO_U32      8, 8, 21
    R4_S_ADD_CO_CI_U32   9, 9, R_IMM(0)
    R4_S_ADD_CO_U32      25, 25, R_IMM(1)
    R4_S_CMP_LT_U32      25, 14
    R4_S_CBRANCH_SCC1    .m5_tok

    ; Write back updated 9-slot state in-place when ring_base == 0
    R4_S_CMP_EQ_U32      36, R_IMM(0)
    R4_S_CBRANCH_SCC0    .done
    R4_S_MOV_B32         22, 10
    R4_S_MOV_B32         23, 11
%assign _s 0
%rep 9
    R4_GLOBAL_STORE_B32  2, (4 + _s), 22, 0
    R4_S_ADD_CO_U32      22, 22, 21
    R4_S_ADD_CO_CI_U32   23, 23, R_IMM(0)
%assign _s (_s + 1)
%endrep
    R4_S_BRANCH          .done

; ============================================================================
; mode 6: rmsnorm (tgid = b, over D elems [2560 or 10240], w_bf16[D])
; ============================================================================
.mode6_rmsnorm:
    R4_S_LSHL_B32        21, 15, R_IMM(2)           ; D * 4
    R4_S_MUL_I32         22, 2, 21
    R4_S_MUL_HI_U32      23, 2, 21
    R4_S_ADD_CO_U32      4, 4, 22
    R4_S_ADD_CO_CI_U32   5, 5, 23                   ; out[b]
    R4_S_ADD_CO_U32      6, 6, 22
    R4_S_ADD_CO_CI_U32   7, 7, 23                   ; in[b]

    R4_S_MOV_B32_LIT     24, 256
    R4_V_MOV_B32_E32     1, R_IMM(0)
    R4_V_MOV_B32_E32     2, R_VSRC(0)
.m6_ss:
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 2
    R4_GLOBAL_LOAD_B32   4, 3, 6, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_FMAC_F32_E32    1, R_VSRC(4), 4
    R4_V_ADD_NC_U32_E32  2, 24, 2
    R4_V_CMP_GT_U32_E32  15, 2
    R4_S_CBRANCH_VCCNZ   .m6_ss

    LDS_SUM_256          1, 5
    R4_V_CVT_F32_U32_E32 6, 15                      ; f32(D)
    R4_V_RCP_F32_E32     6, R_VSRC(6)               ; 1/D
    R4_V_MUL_F32_E32     5, R_VSRC(5), 6
    R4_V_ADD_F32_LIT     5, 0x358637BD, 5           ; + 1e-6
    R4_V_RSQ_F32_E32     5, R_VSRC(5)

    R4_V_MOV_B32_E32     2, R_VSRC(0)
.m6_out:
    R4_V_LSHLREV_B32_E32 3, R_IMM(2), 2
    R4_V_LSHLREV_B32_E32 6, R_IMM(1), 2
    R4_GLOBAL_LOAD_B32   4, 3, 6, 0
    R4_GLOBAL_LOAD_U16   7, 6, 8, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_LSHLREV_B32_E32 7, R_IMM(16), 7
    R4_V_MUL_F32_E32     4, R_VSRC(4), 5
    R4_V_MUL_F32_E32     4, R_VSRC(4), 7
    R4_GLOBAL_STORE_B32  3, 4, 4, 0
    R4_V_ADD_NC_U32_E32  2, 24, 2
    R4_V_CMP_GT_U32_E32  15, 2
    R4_S_CBRANCH_VCCNZ   .m6_out
    R4_S_BRANCH          .done

; ============================================================================
; mode 7: mtp_combine (tgid = b*40 + c*10 + blk, 256 elems/WG)
; ============================================================================
.mode7_mtp_combine:
    R4_S_MOV_B32_LIT     22, 0xCCCCCCCD
    R4_S_MUL_HI_U32      20, 2, 22
    R4_S_LSHR_B32        20, 20, R_IMM(3)           ; bc = tgid / 10
    R4_S_MUL_I32         21, 20, R_IMM(10)
    R4_S_SUB_CO_U32      21, 2, 21                  ; blk (0..9)
    R4_S_LSHR_B32        22, 20, R_IMM(2)           ; b = bc >> 2

    R4_S_MOV_B32_LIT     25, 10240
    R4_S_MUL_I32         26, 20, 25
    R4_S_MUL_HI_U32      27, 20, 25
    R4_S_ADD_CO_U32      4, 4, 26
    R4_S_ADD_CO_CI_U32   5, 5, 27                   ; out_xhc[b,c]
    R4_S_ADD_CO_U32      6, 6, 26
    R4_S_ADD_CO_CI_U32   7, 7, 27                   ; fc_hid[b,c]
    R4_S_MUL_I32         26, 22, 25
    R4_S_MUL_HI_U32      27, 22, 25
    R4_S_ADD_CO_U32      8, 8, 26
    R4_S_ADD_CO_CI_U32   9, 9, 27                   ; fc_emb[b]

    R4_S_LSHL_B32        23, 21, R_IMM(8)
    R4_V_ADD_NC_U32_E32  1, 23, 0
    R4_V_LSHLREV_B32_E32 2, R_IMM(2), 1
    R4_GLOBAL_LOAD_B32   4, 2, 6, 0
    R4_GLOBAL_LOAD_B32   5, 2, 8, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_ADD_F32_E32     4, R_VSRC(4), 5
    R4_GLOBAL_STORE_B32  2, 4, 4, 0

.done:
    R4_S_ENDPGM
