; ============================================================================
; minimax_m31/kernels/k_lamport_ar_8gpu_res.asm
; Zero-Barrier 8-GPU Lamport Push-Memory AllReduce (F32 Wire) + Residual Add
; Target: gfx1250, Wave32
;
; Computes: out_f32[i] = res_f32[i] + sum_{r=0..7} in_local_f32_r[i]
; Exact F32 precision (ZERO BF16 wire rounding loss) using 3-slot Lamport
; inbox ring in XGMI P2P VRAM (kfd_mgpu_alloc_vram_p2p), pre-initialized to
; SENT = 0x80000000 (-0.0f).
;
; 1 WG = 64 threads, each thread processes 4 F32s (16B via B128 SYS bypass).
; 256 F32/WG -> 6144 = 24 WGs (grid_x = (N / 256) * 64).
;
; Kernarg (104B):
;   +0x00: u64 out_f32        (f32[N], local VRAM)
;   +0x08: u64 res_f32        (f32[N], local VRAM; may alias out_f32)
;   +0x10: u64 in_local_f32   (f32[N], local VRAM)
;   +0x18: u64 inbox_p0       (GPU 0 3-slot Lamport inbox base, P2P VRAM)
;   +0x20: u64 inbox_p1
;   +0x28: u64 inbox_p2
;   +0x30: u64 inbox_p3
;   +0x38: u64 inbox_p4
;   +0x40: u64 inbox_p5
;   +0x48: u64 inbox_p6
;   +0x50: u64 inbox_p7
;   +0x58: u32 N              (multiple of 256, e.g. 6144)
;   +0x5C: u32 my_rank        (0..7)
;   +0x60: u32 cur_slot_bytes ((call_idx % 3) * 8 * N * 4)
;   +0x64: u32 clr_slot_bytes (((call_idx + 2) % 3) * 8 * N * 4)
; Launch: block_x = 64, grid_x = (N / 256) * 64, lds_bytes = 0, vgprs = 24
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

; GFX1250 coherent system-bypass global_load_b128 / global_store_b128
; Verified for gfx1250 ISA encoding
%macro G1250_GLOBAL_LOAD_B128_SYS 4     ; vdst4, vaddr, saddr, offset
    dd (0xEE05C000 | ((%3) & 0x7F))
    dd (0x003C0000 | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endmacro

%macro G1250_GLOBAL_STORE_B128_SYS 4    ; vaddr, vdata4, saddr, offset
    dd (0xEE074000 | ((%3) & 0x7F))
    dd (0x003C0000 | (((%2) & 0xFF) << 23))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

GFX1250_KERNEL_DESC 256, 104, 0, 24, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid

    ; Load kernargs:
    ; s[4:5]=out, s[6:7]=res, s[8:9]=in_local, s[10:11]=p0
    ; s[12:13]=p1, s[14:15]=p2, s[16:17]=p3, s[18:19]=p4
    ; s[20:21]=p5, s[22:23]=p6, s[24:25]=p7, s26=N, s27=my_rank
    ; s28=cur_slot_bytes, s29=clr_slot_bytes
    R4_S_LOAD_B256       4,  0, 0                   ; +0x00..+0x1F
    R4_S_LOAD_B256       12, 0, 32                  ; +0x20..+0x3F
    R4_S_LOAD_B256       20, 0, 64                  ; +0x40..+0x5F
    R4_S_LOAD_B64        28, 0, 96                  ; +0x60..+0x67
    R4_S_WAIT_KMCNT      0

    ; Bounds check: tgid * 256 < N
    R4_S_LSHL_B32        35, 2, R_IMM(8)
    R4_S_CMP_LT_U32      35, 26
    R4_S_CBRANCH_SCC1    .in_bounds
    R4_S_ENDPGM
.in_bounds:

    ; Select own local inbox pointer: s[30:31] = *(u64 *)(kernarg + 24 + my_rank * 8)
    R4_S_LSHL_B32        35, 27, R_IMM(3)
    R4_S_ADD_CO_U32      35, 35, R_IMM(24)
    R4_S_ADD_CO_U32      36, 0, 35
    R4_S_ADD_CO_CI_U32   37, 1, R_IMM(0)
    R4_S_LOAD_B64        30, 36, 0                  ; s[30:31] = my_inbox

    ; Per-thread F32 byte offset: (tgid * 64 + tid) * 16 = (tgid << 10) + (tid << 4)
    R4_S_LSHL_B32        38, 2, R_IMM(10)           ; tgid * 1024 B
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; tid * 16 B
    R4_V_ADD_NC_U32_E32  1, 38, 1                   ; v1 = f32_byte_off

    ; Load 4 local partials -> v[4:7] and 4 residuals -> v[8:11]
    R4_GLOBAL_LOAD_B128  4, 1, 8, 0                 ; v[4:7] = in_local
    R4_GLOBAL_LOAD_B128  8, 1, 6, 0                 ; v[8:11] = res (acc init!)

    ; msg_bytes = N * 4; push_off = cur_slot_bytes + my_rank * msg_bytes + f32_byte_off
    R4_S_LSHL_B32        33, 26, R_IMM(2)           ; s33 = msg_bytes = N * 4
    R4_S_MUL_I32         35, 27, 33                 ; my_rank * msg_bytes
    R4_S_ADD_CO_U32      35, 28, 35                 ; cur_slot_bytes + my_rank * msg_bytes
    R4_V_ADD_NC_U32_E32  2, 35, 1                   ; v2 = push_byte_off

    R4_S_MOV_B32_LIT     32, 0x80000000             ; s32 = SENT (-0.0f)
    R4_S_WAIT_LOADCNT    0

    ; ------------------------------------------------------------------------
    ; Phase 1: Sanitize -0.0f -> +0.0f on v[4:7], push B128 to ALL 8 peer inboxes
    ; ------------------------------------------------------------------------
    R4_V_CMP_NE_U32_E32  32, 4
    R4_V_CNDMASK_B32_E32 4, R_IMM(0), 4
    R4_V_CMP_NE_U32_E32  32, 5
    R4_V_CNDMASK_B32_E32 5, R_IMM(0), 5
    R4_V_CMP_NE_U32_E32  32, 6
    R4_V_CNDMASK_B32_E32 6, R_IMM(0), 6
    R4_V_CMP_NE_U32_E32  32, 7
    R4_V_CNDMASK_B32_E32 7, R_IMM(0), 7

    G1250_GLOBAL_STORE_B128_SYS 2, 4, 10, 0         ; inbox_p0
    G1250_GLOBAL_STORE_B128_SYS 2, 4, 12, 0         ; inbox_p1
    G1250_GLOBAL_STORE_B128_SYS 2, 4, 14, 0         ; inbox_p2
    G1250_GLOBAL_STORE_B128_SYS 2, 4, 16, 0         ; inbox_p3
    G1250_GLOBAL_STORE_B128_SYS 2, 4, 18, 0         ; inbox_p4
    G1250_GLOBAL_STORE_B128_SYS 2, 4, 20, 0         ; inbox_p5
    G1250_GLOBAL_STORE_B128_SYS 2, 4, 22, 0         ; inbox_p6
    G1250_GLOBAL_STORE_B128_SYS 2, 4, 24, 0         ; inbox_p7

    ; ------------------------------------------------------------------------
    ; Phase 2: Spin-wait on OWN local inbox for src_r = 0..7 and accumulate into v[8:11]
    ; ------------------------------------------------------------------------
    R4_S_WAIT_KMCNT      0                          ; ensure s[30:31] = my_inbox is valid
    R4_V_ADD_NC_U32_E32  3, 28, 1                   ; v3 = cur_slot_bytes + f32_byte_off
    R4_S_MOV_B32         35, R_IMM(8)               ; s35 = 8 ranks

.rank_lp:
.spin_load:
    G1250_GLOBAL_LOAD_B128_SYS 12, 3, 30, 0         ; v[12:15] = my_inbox[v3]
    R4_S_WAIT_LOADCNT    0
    R4_V_CMP_EQ_U32_E32  32, 12
    R4_S_CBRANCH_VCCNZ   .spin_delay
    R4_V_CMP_EQ_U32_E32  32, 13
    R4_S_CBRANCH_VCCNZ   .spin_delay
    R4_V_CMP_EQ_U32_E32  32, 14
    R4_S_CBRANCH_VCCNZ   .spin_delay
    R4_V_CMP_EQ_U32_E32  32, 15
    R4_S_CBRANCH_VCCZ    .got_rank
.spin_delay:
    R4_S_NOP             15
    R4_S_BRANCH          .spin_load
.got_rank:
    R4_V_ADD_F32_E32     8,  R_VSRC(8),  12
    R4_V_ADD_F32_E32     9,  R_VSRC(9),  13
    R4_V_ADD_F32_E32     10, R_VSRC(10), 14
    R4_V_ADD_F32_E32     11, R_VSRC(11), 15
    R4_V_ADD_NC_U32_E32  3, 33, 3                   ; v3 += msg_bytes
    R4_S_SUB_CO_U32      35, 35, R_IMM(1)
    R4_S_CMP_EQ_U32      35, R_IMM(0)
    R4_S_CBRANCH_SCC0    .rank_lp

    ; ------------------------------------------------------------------------
    ; Phase 3: Write reduced F32 + residual to out_f32, clear (c + 2) % 3 slot
    ; ------------------------------------------------------------------------
    R4_GLOBAL_STORE_B32  1, 8,  4, 0
    R4_GLOBAL_STORE_B32  1, 9,  4, 4
    R4_GLOBAL_STORE_B32  1, 10, 4, 8
    R4_GLOBAL_STORE_B32  1, 11, 4, 12

    R4_V_ADD_NC_U32_E32  2, 29, 1                   ; v2 = clr_slot_bytes + f32_byte_off
    R4_V_MOV_B32_E32     16, 32                     ; v[16:19] = {SENT, SENT, SENT, SENT}
    R4_V_MOV_B32_E32     17, 32
    R4_V_MOV_B32_E32     18, 32
    R4_V_MOV_B32_E32     19, 32
    R4_S_MOV_B32         35, R_IMM(8)
.clr_lp:
    G1250_GLOBAL_STORE_B128_SYS 2, 16, 30, 0
    R4_V_ADD_NC_U32_E32  2, 33, 2                   ; v2 += msg_bytes
    R4_S_SUB_CO_U32      35, 35, R_IMM(1)
    R4_S_CMP_EQ_U32      35, R_IMM(0)
    R4_S_CBRANCH_SCC0    .clr_lp

    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
