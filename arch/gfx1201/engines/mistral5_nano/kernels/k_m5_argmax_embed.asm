; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/kernels/k_m5_argmax_embed.asm - RDNA4 (gfx1201) Zero-Host-Sync
;   Cross-GPU Argmax Resolver + Int8W32 Token Embedding (+ Fused init_wide)
;
; Resolves cross-GPU argmax and embeds the winning token on-GPU across MTP
; drafts d0 -> d1 -> d2 -> B=4 trunk verify.
;   - mode=0 (flags & 1 == 0): polls GTT argmax_slot[0] (+ [64] if tp==2) until
;     idx != 0xFFFFFFFF, resolves global winning token ID (tie -> GPU0), writes
;     win_id to draft_toks_gtt (wg0/rank0), and dequantizes tok_embeddings[win_id].
;   - mode=1 (flags & 1 != 0): reads tok_id directly from draft_toks_gtt.
;   - Writes emb[0..3071] to dst_f32 (if non-null) AND broadcasts to all 3 wide
;     streams of streams_row[0..2, 0..3071] (if flags & 2).
;
; Kernarg (80 bytes):
;   +0x00: u64 dst_f32        (optional f32[3072], e.g. ACT_MTP_EMB, or 0)
;   +0x08: u64 tok_i8         (int8[262144, 3072] in local VRAM)
;   +0x10: u64 tok_scales     (fp16[262144, 96] in local VRAM)
;   +0x18: u64 argmax_slot    (coherent GTT {f32 val, u32 idx} at +0 and +64)
;   +0x20: u64 draft_toks_gtt (coherent GTT u32* for this token slot)
;   +0x28: u64 streams_row    (optional ACT_S_STREAMS + row*36864, or 0)
;   +0x30: u32 tp             (1 or 2)
;   +0x34: u32 rank           (0 or 1)
;   +0x38: u32 flags          (bit0: 1=read draft_toks_gtt, bit1: 1=write streams_row,
;                              bit2: 1=resolve argmax to draft_toks_gtt only, skip embed)
;   +0x3C: u32 reserved
;   +0x40: u64 status         (coherent GTT AR status u32*, or 0)
;   +0x48: u32 timeout        (realtime ticks, 0 => 200000000)
;   +0x4C: u32 reserved2
; Launch: block_x = 32 (1 Wave32 per 32-elem group), grid_x = 96 * 32, lds = 0
; VGPRs: 16 (v0..v15)
; ============================================================================
bits 64
%include "rdna4_gfx12.inc"
%include "exl3_isa.inc"

RDNA4_KERNEL_DESC 256, 80, 0, 16, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32                2, S_TTMP9          ; s2 = g (0..95)
    R4_COLL_S_GET_REALTIME      24                  ; s[24:25] = start tick
    R4_S_LOAD_B256              4, 0, 0             ; s[4:5]=dst, s[6:7]=tok_i8, s[8:9]=tok_sc, s[10:11]=argmax_slot
    R4_S_LOAD_B256              12, 0, 32           ; s[12:13]=draft_gtt, s[14:15]=streams_row, s16=tp, s17=rank, s18=flags
    R4_S_LOAD_B64               26, 0, 64           ; s[26:27]=status
    R4_S_LOAD_B32               28, 0, 72           ; s28=timeout
    R4_S_WAIT_KMCNT             0

    R4_S_MOV_B32                29, 18              ; s29 = flags
    R4_S_CMP_EQ_U32             28, R_IMM(0)
    R4_S_CBRANCH_SCC0           .to_ok
    R4_S_MOV_B32_LIT            28, 200000000
.to_ok:
    R4_V_MOV_B32_E32            1, R_IMM(0)         ; v1 = 0 offset for scalar-like GTT loads

    ; Branch on mode: bit 0 == 1 -> read tok_id directly from draft_toks_gtt
    R4_COLL_S_BITCMP1_B32       29, R_IMM(0)
    R4_S_CBRANCH_SCC1           .mode_direct

    ; --- Mode 0: Poll argmax_slot until both GPUs have published (idx != 0xFFFFFFFF) ---
    R4_S_MOV_B32                20, R_NEG(1)
.poll_am:
    R4_S_MOV_B32                S_EXEC_LO, R_IMM(1) ; lane 0 only
    R4_COLL_GLOBAL_LOAD_B64_SYS 4, 1, 10, 0         ; {v4=val0, v5=idx0}
    R4_S_CMP_EQ_U32             16, R_IMM(2)
    R4_S_CBRANCH_SCC0           .poll_w1
    R4_COLL_GLOBAL_LOAD_B64_SYS 6, 1, 10, 64        ; {v6=val1, v7=idx1}
.poll_w1:
    R4_S_WAIT_LOADCNT           0
    R4_V_READFIRSTLANE_B32      21, 5               ; s21 = idx0
    R4_S_MOV_B32                S_EXEC_LO, R_NEG(1)
    R4_S_CMP_EQ_U32             21, 20
    R4_S_CBRANCH_SCC1           .poll_sleep
    R4_S_CMP_EQ_U32             16, R_IMM(2)
    R4_S_CBRANCH_SCC0           .am_ready
    R4_V_READFIRSTLANE_B32      22, 7               ; s22 = idx1
    R4_S_CMP_EQ_U32             22, 20
    R4_S_CBRANCH_SCC0           .am_ready
.poll_sleep:
    ; Check GTT_AR_STATUS != 0 and s_get_realtime timeout so peer failure never hangs GPU
    R4_S_OR_B32                 21, 26, 27
    R4_S_CMP_EQ_U32             21, R_IMM(0)
    R4_S_CBRANCH_SCC1           .chk_rt
    R4_S_MOV_B32                S_EXEC_LO, R_IMM(1)
    R4_COLL_GLOBAL_LOAD_B32_SYS 10, 1, 26, 0
    R4_S_WAIT_LOADCNT           0
    R4_V_READFIRSTLANE_B32      21, 10
    R4_S_MOV_B32                S_EXEC_LO, R_NEG(1)
    R4_S_CMP_EQ_U32             21, R_IMM(0)
    R4_S_CBRANCH_SCC0           .done
.chk_rt:
    R4_COLL_S_GET_REALTIME      30
    R4_S_WAIT_KMCNT             0
    R4_S_SUB_CO_U32             32, 30, 24
    R4_COLL_S_SUB_CO_CI_U32     33, 31, 25
    R4_S_CMP_EQ_U32             33, R_IMM(0)
    R4_S_CBRANCH_SCC0           .set_to
    R4_S_CMP_LT_U32             32, 28
    R4_S_CBRANCH_SCC0           .set_to
    R4_COLL_S_SLEEP             1
    R4_S_BRANCH                 .poll_am
.set_to:
    R4_S_OR_B32                 21, 26, 27
    R4_S_CMP_EQ_U32             21, R_IMM(0)
    R4_S_CBRANCH_SCC1           .done
    R4_S_MOV_B32                S_EXEC_LO, R_IMM(1)
    R4_V_MOV_B32_E32            10, R_IMM(1)
    R4_COLL_GLOBAL_STORE_B32_SYS 1, 10, 26, 0
    R4_S_MOV_B32                S_EXEC_LO, R_NEG(1)
    R4_S_BRANCH                 .done

.am_ready:
    ; Resolve global winner in lane 0 -> s19 = win_id (tie goes to GPU0: val1 > val0)
    R4_S_CMP_EQ_U32             16, R_IMM(2)
    R4_S_CBRANCH_SCC0           .win_r0
    R4_V_CMP_GT_F32_E32         R_VSRC(6), 4        ; vcc = (val1 > val0)
    R4_V_CNDMASK_B32_E32        5, R_VSRC(5), 7     ; v5 = win_id
.win_r0:
    R4_V_READFIRSTLANE_B32      19, 5               ; s19 = win_id

    ; WG 0, rank 0, lane 0 stores win_id to draft_toks_gtt (SYS_BYPASS)
    R4_S_OR_B32                 21, 2, 17           ; wg_id | rank
    R4_S_CMP_EQ_U32             21, R_IMM(0)
    R4_S_CBRANCH_SCC0           .got_tok
    R4_S_MOV_B32                S_EXEC_LO, R_IMM(1)
    R4_COLL_GLOBAL_STORE_B32_SYS 1, 5, 12, 0
    R4_S_MOV_B32                S_EXEC_LO, R_NEG(1)
    R4_S_BRANCH                 .got_tok

.mode_direct:
    R4_S_MOV_B32                S_EXEC_LO, R_IMM(1)
    R4_COLL_GLOBAL_LOAD_B32_SYS 5, 1, 12, 0
    R4_S_WAIT_LOADCNT           0
    R4_V_READFIRSTLANE_B32      19, 5               ; s19 = tok_id
    R4_S_MOV_B32                S_EXEC_LO, R_NEG(1)

.got_tok:
    ; Skip Int8W32 embed when flags bit 2 is set (STQ uses k_fast6_g1_dequant_rows)
    R4_COLL_S_BITCMP1_B32       29, R_IMM(2)
    R4_S_CBRANCH_SCC1           .done

    ; Advance tok_i8 (s[6:7]) += tok_id * 3072 + g * 32
    R4_S_MOV_B32_LIT            20, 3072
    R4_S_MUL_I32                21, 19, 20
    R4_S_LSHL_B32               22, 2, R_IMM(5)     ; g * 32
    R4_S_ADD_CO_U32             21, 21, 22
    R4_S_ADD_CO_U32             6, 6, 21
    R4_S_ADD_CO_CI_U32          7, 7, R_IMM(0)

    ; Advance tok_scales (s[8:9]) += tok_id * 192 + g * 2
    R4_S_MOV_B32_LIT            20, 192
    R4_S_MUL_I32                21, 19, 20
    R4_S_LSHL_B32               22, 2, R_IMM(1)     ; g * 2
    R4_S_ADD_CO_U32             21, 21, 22
    R4_S_ADD_CO_U32             8, 8, 21
    R4_S_ADD_CO_CI_U32          9, 9, R_IMM(0)

    ; Load aligned u32 word at (lane & ~3) + u16 fp16 scale at +0
    R4_V_AND_B32_E32            2, R_IMM(28), 0     ; lane & ~3 (0,4,8,...,28)
    R4_GLOBAL_LOAD_B32          8, 2, 6, 0          ; 4 x int8
    R4_GLOBAL_LOAD_U16          9, 1, 8, 0          ; fp16 scale (broadcast across wave)
    R4_S_WAIT_LOADCNT           0

    ; Extract signed byte (lane & 3) * 8 -> f32 * f16_to_f32(scale)
    R4_V_AND_B32_E32            3, R_IMM(3), 0
    R4_V_LSHLREV_B32_E32        3, R_IMM(3), 3      ; bit_off = (lane & 3) * 8
    R4_V_BFE_I32                8, R_VSRC(8), R_VSRC(3), R_IMM(8)
    R4_V_CVT_F32_I32_E32        8, R_VSRC(8)
    R4_V_CVT_F32_F16_E32        9, R_VSRC(9)
    R4_V_MUL_F32_E32            8, R_VSRC(8), 9     ; v8 = emb[g*32 + lane]

    ; Compute output byte offset v3 = (g * 32 + lane) * 4
    R4_S_LSHL_B32               22, 2, R_IMM(5)
    R4_V_ADD_NC_U32_E32         3, 22, 0
    R4_V_LSHLREV_B32_E32        3, R_IMM(2), 3

    ; Store to dst_f32 if non-null
    R4_S_OR_B32                 21, 4, 5
    R4_S_CMP_EQ_U32             21, R_IMM(0)
    R4_S_CBRANCH_SCC1           .chk_streams
    R4_GLOBAL_STORE_B32         3, 8, 4, 0

.chk_streams:
    ; Broadcast to all 3 streams of streams_row if flags & 2
    R4_COLL_S_BITCMP1_B32       29, R_IMM(1)
    R4_S_CBRANCH_SCC0           .done
    R4_GLOBAL_STORE_B32         3, 8, 14, 0
    R4_GLOBAL_STORE_B32         3, 8, 14, 12288
    R4_GLOBAL_STORE_B32         3, 8, 14, 24576

.done:
    R4_S_WAIT_STORECNT          0
    R4_S_ENDPGM
