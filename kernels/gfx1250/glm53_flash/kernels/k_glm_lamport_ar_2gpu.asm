; ============================================================================
; glm53_flash/kernels/k_glm_lamport_ar_2gpu.asm - gfx1250-strict
;   1-Hop Zero-Host-Sync 2-GPU FP32 Lamport AllReduce + Shared Expert Add
;
; Computes out[i] = local_in[i] + peer_in[i] + shared_in[i] for i = 0..4095
; across GPUs 0 & 1 with ZERO host synchronization!
;
; 3-slot rotating inbox per GPU (each inbox = 3 * 16384 = 49152 B P2P HBM4):
;   slot_off = slot * 16384 (slot << 14)
;   sentinel = 0x80000000 (-0.0f; sanitized to +0.0f before push)
;
; Kernarg (56B):
;   +0x00: u64 out_ptr      (f32[4096])
;   +0x08: u64 local_in     (f32[4096])
;   +0x10: u64 shared_in    (f32[4096])
;   +0x18: u64 my_inbox     (P2P VA of my 3-slot inbox)
;   +0x20: u64 peer_inbox   (P2P VA of peer's 3-slot inbox)
;   +0x28: u32 cur_slot     (0..2)
;   +0x2C: u32 clr_slot     ((cur_slot + 2) % 3)
;   +0x30: u32 N            (4096)
;   +0x34: u32 _pad
; Launch: block_x = 64, grid_x = (4096 / 256) * 64 = 1024, lds_bytes = 0
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

%define LAMP_MEM_MOD 0x003C0000         ; TH_BYPASS(3) | SCOPE_SYS(3)

%macro G1250_GLOBAL_LOAD_B128_SYS 4
    dd (0xEE05C000 | ((%3) & 0x7F))
    dd (LAMP_MEM_MOD | ((%1) & 0xFF))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%2) & 0xFF))
%endmacro

%macro G1250_GLOBAL_STORE_B128_SYS 4
    dd (0xEE074000 | ((%3) & 0x7F))
    dd (LAMP_MEM_MOD | (((%2) & 0xFF) << 23))
    dd ((((%4) & 0xFFFFFF) << 8) | ((%1) & 0xFF))
%endmacro

GFX1250_KERNEL_DESC 256, 56, 0, 20, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid (0..15)
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=out, s[6:7]=local, s[8:9]=shared, s[10:11]=my_ib
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=peer_ib, s14=cur, s15=clr, s16=N
    R4_S_WAIT_KMCNT      0

    ; byte_off = (tgid * 64 + tid) * 16 = (tgid << 10) + (tid << 4)
    R4_S_LSHL_B32        18, 2, R_IMM(10)
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0
    R4_V_ADD_NC_U32_E32  1, 18, 1                   ; v1 = byte_off (0..16368)

    ; Load local_in -> v[4:7], shared_in -> v[8:11]
    R4_GLOBAL_LOAD_B128  4, 1, 6, 0
    R4_GLOBAL_LOAD_B128  8, 1, 8, 0
    R4_S_MOV_B32_LIT     19, 0x80000000             ; -0.0f sentinel
    R4_S_WAIT_LOADCNT    0

    ; Sanitize -0.0f -> +0.0f in v[4:7]
    %assign _k 0
    %rep 4
    R4_V_CMP_NE_U32_E32  19, (4 + _k)
    R4_V_CNDMASK_B32_E32 (4 + _k), R_IMM(0), (4 + _k)
    %assign _k _k + 1
    %endrep

    ; Push v[4:7] to peer_inbox[cur_slot]
    R4_S_LSHL_B32        20, 14, R_IMM(14)          ; cur_slot * 16384
    R4_V_ADD_NC_U32_E32  2, 20, 1                   ; v2 = cur_slot_off + byte_off
    G1250_GLOBAL_STORE_B128_SYS 2, 4, 12, 0
    R4_S_WAIT_STORECNT   0

    ; Poll my_inbox[cur_slot] until none of 4 dwords == 0x80000000
.poll:
    G1250_GLOBAL_LOAD_B128_SYS 12, 2, 10, 0
    R4_S_WAIT_LOADCNT    0
    R4_V_CMP_EQ_U32_E32  19, 12
    R4_S_MOV_B32         21, S_VCC_LO
    R4_V_CMP_EQ_U32_E32  19, 13
    R4_S_OR_B32          21, 21, S_VCC_LO
    R4_V_CMP_EQ_U32_E32  19, 14
    R4_S_OR_B32          21, 21, S_VCC_LO
    R4_V_CMP_EQ_U32_E32  19, 15
    R4_S_OR_B32          21, 21, S_VCC_LO
    R4_S_CMP_EQ_U32      21, R_IMM(0)
    R4_S_CBRANCH_SCC0    .poll

    ; Sum: out = local (v4..7) + peer (v12..15) + shared (v8..11)
    %assign _k 0
    %rep 4
    R4_V_ADD_F32_E32     (4 + _k), R_VSRC(4 + _k), (12 + _k)
    R4_V_ADD_F32_E32     (4 + _k), R_VSRC(4 + _k), (8 + _k)
    %assign _k _k + 1
    %endrep
    R4_GLOBAL_STORE_B32  1, 4, 4, 0
    R4_GLOBAL_STORE_B32  1, 5, 4, 4
    R4_GLOBAL_STORE_B32  1, 6, 4, 8
    R4_GLOBAL_STORE_B32  1, 7, 4, 12

    ; Clear my_inbox[clr_slot] back to 0x80000000 sentinel
    R4_S_LSHL_B32        20, 15, R_IMM(14)          ; clr_slot * 16384
    R4_V_ADD_NC_U32_E32  3, 20, 1
    R4_V_MOV_B32_E32     12, 19
    R4_V_MOV_B32_E32     13, 19
    R4_V_MOV_B32_E32     14, 19
    R4_V_MOV_B32_E32     15, 19
    G1250_GLOBAL_STORE_B128_SYS 3, 12, 10, 0
    R4_S_WAIT_STORECNT   0
    R4_S_ENDPGM
