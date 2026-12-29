; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_ar_pair.asm - RDNA4 (gfx1201) Single-Wave
;   P2P-Push Lamport AllReduce (H=3072 or Coalesced Pair H=3840=3072+768)
;
; Reuses the exact same race-free 4-slot P2P-Push Lamport protocol as
; k_m5_ar_wide_write.asm (0 PCIe reads, 0 PCIe polls, 0 PCIe clears):
;   - Supports TP=1 (pass-through) and TP=2 (P2P VRAM push, GTT fallback).
;   - Supports both bit-exact FP32 wire (flags&4 == 0, b128) and 11-bit-mantissa
;     FP16 wire (flags&4 != 0, b64: 6 or 7.5 KiB one-way).
;
; Kernarg (64 bytes):
;   +0x00: u64 out         (local f32[H], may equal part)
;   +0x08: u64 part        (local f32[H])
;   +0x10: u64 peer_inbox  (peer P2P VRAM or GTT inbox, 4 * 64 KiB)
;   +0x18: u64 own_inbox   (own local VRAM or GTT inbox, 4 * 64 KiB)
;   +0x20: u64 status      (coherent GTT u32[8])
;   +0x28: u32 n           (1 or 2)
;   +0x2C: u32 call        (monotonic >= 0, shared with k_ar_wide_write)
;   +0x30: u32 timeout     (100 MHz ticks, 0 => 200000000)
;   +0x34: u32 flags       (bit 2 = fp16_wire)
;   +0x38: u32 H           (3072 or 3840; multiple of 128)
;   +0x3C: u32 reserved
; Launch: block_x = 32, grid_x = (H / 128) * 32 (768 or 960), lds_bytes = 0
; VGPRs: 32 (v0..v31)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"

RDNA4_KERNEL_DESC 256, 64, 0, 32, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32                2, S_TTMP9          ; s2 = wg_id
    R4_COLL_S_GET_REALTIME      20                  ; s[20:21] = start tick
    R4_S_LOAD_B256              4, 0, 0             ; s[4:5]=out, s[6:7]=part, s[8:9]=peer_inbox, s[10:11]=own_inbox
    R4_S_LOAD_B256              12, 0, 32           ; s[12:13]=status, s14=n, s15=call, s16=timeout, s17=flags, s18=H
    R4_S_WAIT_KMCNT             0

    R4_S_MOV_B32                29, 17              ; s29 = flags
    R4_S_LSHL_B32               24, 2, R_IMM(5)
    R4_V_ADD_NC_U32_E32         1, 24, 0
    R4_V_LSHLREV_B32_E32        1, R_IMM(4), 1      ; v1 = byte_off = (wg*32 + lane)*16

    R4_GLOBAL_LOAD_B128         4, 1, 6, 0          ; own part[byte_off]

    R4_S_CMP_EQ_U32             14, R_IMM(1)
    R4_S_CBRANCH_SCC1           .tp1

    R4_S_CMP_EQ_U32             16, R_IMM(0)
    R4_S_CBRANCH_SCC0           .to_ok
    R4_S_MOV_B32_LIT            16, 200000000
.to_ok:
    R4_S_AND_B32                19, 15, R_IMM(3)
    R4_S_LSHL_B32               19, 19, R_IMM(16)   ; s19 = (call & 3) * 65536

    R4_COLL_S_BITCMP1_B32       29, R_IMM(2)        ; fp16_wire?
    R4_S_CBRANCH_SCC1           .push_fp16

    ; --- FP32 P2P-Push Lamport ---
    R4_S_MOV_B32_LIT            3, 0x80000000
    R4_S_LSHL_B32               24, 2, R_IMM(9)     ; wg_id * 512
    R4_S_ADD_CO_U32             24, 19, 24
    R4_V_LSHLREV_B32_E32        3, R_IMM(4), 0      ; lane * 16
    R4_V_ADD_NC_U32_E32         2, 24, 3
    R4_S_WAIT_LOADCNT           0
%assign _e 0
%rep 4
    R4_V_CMP_NE_U32_E32         3, (4 + _e)
    R4_V_CNDMASK_B32_E32        (4 + _e), R_IMM(0), (4 + _e)
%assign _e (_e + 1)
%endrep
    R4_COLL_GLOBAL_STORE_B128   2, 4, 8, 0, R4_COLL_SYS_BYPASS

.poll_f32:
    R4_COLL_GLOBAL_LOAD_B128_SYS 16, 2, 10, 0
    R4_S_WAIT_LOADCNT           0
    R4_S_MOV_B32                28, R_IMM(0)
%assign _e 0
%rep 4
    R4_V_CMP_EQ_U32_E32         3, (16 + _e)
    R4_S_OR_B32                 28, 28, S_VCC_LO
%assign _e (_e + 1)
%endrep
    R4_S_CMP_EQ_U32             28, R_IMM(0)
    R4_S_CBRANCH_SCC0           .miss_f32
%assign _e 0
%rep 4
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (16 + _e)
    R4_V_MOV_B32_E32            (16 + _e), 3
%assign _e (_e + 1)
%endrep
    R4_COLL_GLOBAL_STORE_B128   2, 16, 10, 0, R4_COLL_SYS_BYPASS
    R4_S_BRANCH                 .store_out

    ; --- FP16 P2P-Push Lamport ---
.push_fp16:
    R4_S_MOV_B32_LIT            3, 0x80008000
    R4_S_MOV_B32_LIT            25, 0x05040100
    R4_S_LSHL_B32               24, 2, R_IMM(8)     ; wg_id * 256
    R4_S_ADD_CO_U32             24, 19, 24
    R4_V_LSHLREV_B32_E32        3, R_IMM(3), 0      ; lane * 8
    R4_V_ADD_NC_U32_E32         2, 24, 3
    R4_S_WAIT_LOADCNT           0
    R4_V_CVT_F16_F32_E32        20, R_VSRC(4)
    R4_V_CVT_F16_F32_E32        21, R_VSRC(5)
    R4_V_PERM_B32               16, R_VSRC(21), R_VSRC(20), 25
    R4_V_CMP_NE_U32_E32         3, 16
    R4_V_CNDMASK_B32_E32        16, R_IMM(0), 16
    R4_V_CVT_F32_F16_E32        4, R_VSRC(20)
    R4_V_CVT_F32_F16_E32        5, R_VSRC(21)
    R4_V_CVT_F16_F32_E32        20, R_VSRC(6)
    R4_V_CVT_F16_F32_E32        21, R_VSRC(7)
    R4_V_PERM_B32               17, R_VSRC(21), R_VSRC(20), 25
    R4_V_CMP_NE_U32_E32         3, 17
    R4_V_CNDMASK_B32_E32        17, R_IMM(0), 17
    R4_V_CVT_F32_F16_E32        6, R_VSRC(20)
    R4_V_CVT_F32_F16_E32        7, R_VSRC(21)
    R4_COLL_GLOBAL_STORE_B64    2, 16, 8, 0, R4_COLL_SYS_BYPASS

.poll_f16:
    R4_COLL_GLOBAL_LOAD_B64_SYS 16, 2, 10, 0
    R4_S_WAIT_LOADCNT           0
    R4_V_CMP_EQ_U32_E32         3, 16
    R4_S_MOV_B32                28, S_VCC_LO
    R4_V_CMP_EQ_U32_E32         3, 17
    R4_S_OR_B32                 28, 28, S_VCC_LO
    R4_S_CMP_EQ_U32             28, R_IMM(0)
    R4_S_CBRANCH_SCC0           .miss_f16

    R4_V_LSHRREV_B32_E32        21, R_IMM(16), 16
    R4_V_CVT_F32_F16_E32        20, R_VSRC(16)
    R4_V_CVT_F32_F16_E32        21, R_VSRC(21)
    R4_V_ADD_F32_E32            4, R_VSRC(4), 20
    R4_V_ADD_F32_E32            5, R_VSRC(5), 21
    R4_V_LSHRREV_B32_E32        21, R_IMM(16), 17
    R4_V_CVT_F32_F16_E32        20, R_VSRC(17)
    R4_V_CVT_F32_F16_E32        21, R_VSRC(21)
    R4_V_ADD_F32_E32            6, R_VSRC(6), 20
    R4_V_ADD_F32_E32            7, R_VSRC(7), 21
    R4_V_MOV_B32_E32            16, 3
    R4_V_MOV_B32_E32            17, 3
    R4_COLL_GLOBAL_STORE_B64    2, 16, 10, 0, R4_COLL_SYS_BYPASS
    R4_S_BRANCH                 .store_out

.tp1:
    R4_S_WAIT_LOADCNT           0
.store_out:
    R4_COLL_S_BITCMP1_B32       29, R_IMM(1)        ; flags & 2 = accumulate into out
    R4_S_CBRANCH_SCC0           .store_ow
    R4_GLOBAL_LOAD_B128         16, 1, 4, 0
    R4_S_WAIT_LOADCNT           0
%assign _e 0
%rep 4
    R4_V_ADD_F32_E32            (4 + _e), R_VSRC(4 + _e), (16 + _e)
%assign _e (_e + 1)
%endrep
.store_ow:
    R4_COLL_GLOBAL_STORE_B128   1, 4, 4, 0
    R4_S_WAIT_STORECNT          0
    R4_S_ENDPGM

.miss_f32:
    R4_V_MOV_B32_E32            24, R_IMM(0)
    R4_COLL_GLOBAL_LOAD_B32_SYS 25, 24, 12, 0
    R4_COLL_S_GET_REALTIME      22
    R4_S_WAIT_KMCNT             0
    R4_S_SUB_CO_U32             24, 22, 20
    R4_COLL_S_SUB_CO_CI_U32     25, 23, 21
    R4_S_WAIT_LOADCNT           0
    R4_V_CMP_NE_U32_E32         R_IMM(0), 25
    R4_S_CBRANCH_VCCNZ          .done
    R4_S_CMP_EQ_U32             25, R_IMM(0)
    R4_S_CBRANCH_SCC0           .timeout
    R4_S_CMP_GE_U32             24, 16
    R4_S_CBRANCH_SCC1           .timeout
    R4_COLL_S_SLEEP             1
    R4_S_BRANCH                 .poll_f32

.miss_f16:
    R4_V_MOV_B32_E32            24, R_IMM(0)
    R4_COLL_GLOBAL_LOAD_B32_SYS 25, 24, 12, 0
    R4_COLL_S_GET_REALTIME      22
    R4_S_WAIT_KMCNT             0
    R4_S_SUB_CO_U32             24, 22, 20
    R4_COLL_S_SUB_CO_CI_U32     25, 23, 21
    R4_S_WAIT_LOADCNT           0
    R4_V_CMP_NE_U32_E32         R_IMM(0), 25
    R4_S_CBRANCH_VCCNZ          .done
    R4_S_CMP_EQ_U32             25, R_IMM(0)
    R4_S_CBRANCH_SCC0           .timeout
    R4_S_CMP_GE_U32             24, 16
    R4_S_CBRANCH_SCC1           .timeout
    R4_COLL_S_SLEEP             1
    R4_S_BRANCH                 .poll_f16

.timeout:
    R4_S_MOV_B32                S_EXEC_LO, R_IMM(1)
    R4_V_MOV_B32_E32            26, R_IMM(1)
    R4_V_MOV_B32_E32            27, R_IMM(0)
    R4_COLL_GLOBAL_ATOMIC_CMPSWAP_B32_SYS 25, 24, 26, 12, 0
    R4_S_WAIT_LOADCNT           0
    R4_V_CMP_NE_U32_E32         R_IMM(0), 25
    R4_S_CBRANCH_VCCNZ          .done
    R4_V_MOV_B32_E32            5, 14
    R4_V_MOV_B32_E32            6, 15
    R4_V_MOV_B32_E32            7, 28
    R4_V_MOV_B32_E32            8, 19
    R4_V_MOV_B32_E32            9, 2
    R4_V_MOV_B32_E32            10, 24
    R4_V_MOV_B32_E32            11, R_IMM(0)
    R4_COLL_GLOBAL_STORE_B32_SYS 24, 5, 12, 4
    R4_COLL_GLOBAL_STORE_B64    24, 6, 12, 8, R4_COLL_SYS_BYPASS
    R4_COLL_GLOBAL_STORE_B128   24, 8, 12, 16, R4_COLL_SYS_BYPASS
.done:
    R4_S_WAIT_STORECNT          0
    R4_S_ENDPGM
