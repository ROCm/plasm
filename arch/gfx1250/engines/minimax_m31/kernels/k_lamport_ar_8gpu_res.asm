; ============================================================================
; minimax_m31/kernels/k_lamport_ar_8gpu_res.asm
; Zero-Barrier TP4/TP8 Lamport Push-Memory AllReduce (F32 Wire) + Residual Add
; Target: gfx1250, Wave32
;
; Computes: out_f32[i] = res_f32[i] + sum_{rank} in_local_r[i]
; Exact F32 precision (ZERO BF16 wire rounding loss) using 3-slot Lamport
; inbox ring in XGMI P2P VRAM (kfd_mgpu_alloc_vram_p2p), pre-initialized to
; SENT = 0x80000000 (-0.0f).
;
; 1 WG = 64 threads, each thread processes 4 F32s (16B via B128 SYS bypass).
; 256 F32/WG -> 6144 = 24 WGs (grid_x = (N / 256) * 64).
;
; Kernarg (112B SPX, 104B DPX):
;   +0x00: u64 out_f32        (f32[N], local VRAM)
;   +0x08: u64 res_f32        (f32[N], local VRAM; may alias out_f32)
;   +0x10: u64 in_local       (act[N], local VRAM)
;   +0x18: u64 inbox_p0       (GPU 0 3-slot Lamport inbox base, P2P VRAM)
;   +0x20: u64 inbox_p1
;   +0x28: u64 inbox_p2
;   +0x30: u64 inbox_p3
;   +0x38: u64 inbox_p4 (p4..p7 unused on TP4)
;   +0x40: u64 inbox_p5
;   +0x48: u64 inbox_p6
;   +0x50: u64 inbox_p7
;   +0x58: u32 N              (multiple of 256, e.g. 6144)
;   +0x5C: u32 my_rank        (0..MM_TP_SIZE-1)
;   +0x60: u32 cur_slot_bytes ((call_idx % 3) * MM_TP_SIZE * N * 4)
;   +0x64: u32 clr_slot_bytes (((call_idx + 2) % 3) * MM_TP_SIZE * N * 4)
;   +0x68: u64 timeout record in coherent host memory (SPX only)
; Launch: block_x = 64, grid_x = (N / 256) * 64, lds_bytes = 0, vgprs = 32
; ============================================================================
bits 64
%include "gfx1250_strict.inc"
%include "kernels/prefill.inc"
%include "minimax_parallel.inc"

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

%ifdef MM_SPX_TP4
GFX1250_KERNEL_DESC 256, 112, 0, 32, 0, 0x80
%else
GFX1250_KERNEL_DESC 256, 104, 0, 32, 0, 0x80
%endif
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
%ifdef MM_PREFILL
    ; All rows form a single contiguous reduction. Slot sizes on the
    ; host reserve the full batch for both prefill and decode.
    R4_S_LSHL_B32 26, 26, R_IMM(MM_ROW_BITS)
%endif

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
    ; Only the local projection is packed. The residual and peer sums stay FP32.
%ifdef MM_BF16_ACT
    R4_V_LSHRREV_B32_E32 2, R_IMM(1), 1
    ACT_LOAD4 4, 2, 8, 0
%else
    ACT_LOAD4 4, 1, 8, 0
%endif
    R4_GLOBAL_LOAD_B128  8, 1, 6, 0                 ; v[8:11] = res (acc init!)

    ; msg_bytes = N * 4; push_off = cur_slot_bytes + my_rank * msg_bytes + f32_byte_off
    R4_S_LSHL_B32        33, 26, R_IMM(2)           ; s33 = msg_bytes = N * 4
    R4_S_MUL_I32         35, 27, 33                 ; my_rank * msg_bytes
    R4_S_ADD_CO_U32      35, 28, 35                 ; cur_slot_bytes + my_rank * msg_bytes
    R4_V_ADD_NC_U32_E32  2, 35, 1                   ; v2 = push_byte_off

    R4_S_MOV_B32_LIT     32, 0x80000000             ; s32 = SENT (-0.0f)
    R4_S_WAIT_LOADCNT    0
    ACT_WIDEN4 4

    ; ------------------------------------------------------------------------
    ; Phase 1: Sanitize -0.0f -> +0.0f on v[4:7], push B128 to all peer inboxes
    ; ------------------------------------------------------------------------
    R4_V_CMP_NE_U32_E32  32, 4
    R4_V_CNDMASK_B32_E32 4, R_IMM(0), 4
    R4_V_CMP_NE_U32_E32  32, 5
    R4_V_CNDMASK_B32_E32 5, R_IMM(0), 5
    R4_V_CMP_NE_U32_E32  32, 6
    R4_V_CNDMASK_B32_E32 6, R_IMM(0), 6
    R4_V_CMP_NE_U32_E32  32, 7
    R4_V_CNDMASK_B32_E32 7, R_IMM(0), 7

    %assign peer 0
    %rep MM_TP_SIZE
        G1250_GLOBAL_STORE_B128_SYS 2, 4, (10 + 2*peer), 0
        %assign peer peer+1
    %endrep

    ; ------------------------------------------------------------------------
    ; Clear the previous slot while waiting for the current round. No
    ; sender can reuse it until this rank has participated in the next
    ; reduction. Each replay has 120 calls, a multiple of three.
    R4_S_WAIT_KMCNT      0
    R4_V_ADD_NC_U32_E32  2, 29, 1
    %assign j 0
    %rep 4
        R4_V_MOV_B32_E32 28+j, 32
        %assign j j+1
    %endrep
    %rep MM_TP_SIZE
        G1250_GLOBAL_STORE_B128_SYS 2, 28, 30, 0
        R4_V_ADD_NC_U32_E32 2, 33, 2
    %endrep

    ; Fetch four rank contributions together. Poll every word because
    ; peer writes need not become visible across a full vector at once.
    R4_V_ADD_NC_U32_E32 3, 28, 1
    %assign batch 0
    %rep MM_TP_SIZE / 4
        %assign j 0
        %rep 4
            R4_V_MOV_B32_E32 4+j, R_VSRC(3)
            R4_V_ADD_NC_U32_E32 3, 33, 3
            %assign j j+1
        %endrep
        %assign batch batch+1
%ifdef MM_SPX_TP4
        ; Bound peer skew in poll iterations. A missing peer must report
        ; an error and release the queue even if no further writes arrive.
        R4_S_MOV_B32_LIT 39, 98304
%endif
        .poll %+ batch:
%ifdef MM_SPX_TP4
        R4_S_SUB_CO_U32 39, 39, R_IMM(1)
        R4_S_CMP_EQ_U32 39, R_IMM(0)
        R4_S_CBRANCH_SCC1 .timed_out
%endif
        %assign j 0
        %rep 4
            G1250_GLOBAL_LOAD_B128_SYS (12+4*j), (4+j), 30, 0
            %assign j j+1
        %endrep
        R4_S_WAIT_LOADCNT 0
        %assign j 0
        %rep 16
            R4_V_CMP_EQ_U32_E32 32, 12+j
            R4_S_CBRANCH_VCCNZ .poll %+ batch
            %assign j j+1
        %endrep
        %assign j 0
        %rep 16
            R4_V_ADD_F32_E32 (8 + (j % 4)), R_VSRC(8 + (j % 4)), 12+j
            %assign j j+1
        %endrep
    %endrep
    R4_GLOBAL_STORE_B32  1, 8,  4, 0
    R4_GLOBAL_STORE_B32  1, 9,  4, 4
    R4_GLOBAL_STORE_B32  1, 10, 4, 8
    R4_GLOBAL_STORE_B32  1, 11, 4, 12
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM

%ifdef MM_SPX_TP4
.timed_out:
    ; Host rejects this replay before returning any output. Finishing the
    ; wave lets the remaining dispatches drain and the queue be destroyed.
    R4_S_LOAD_B64 40, 0, 104
    R4_V_MOV_B32_E32 2, R_IMM(0)
    R4_V_MOV_B32_E32 3, R_IMM(1)
    R4_S_WAIT_KMCNT 0
    R4_GLOBAL_STORE_B32 2, 3, 40, 0
    R4_S_WAIT_STORECNT 0
    R4_S_ENDPGM
%endif
