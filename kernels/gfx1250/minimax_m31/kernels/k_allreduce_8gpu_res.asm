; ============================================================================
; minimax_m31/kernels/k_allreduce_8gpu_res.asm - gfx1250 8-GPU AllReduce + Residual Add
;
; Computes: out[i] = res[i] + p0[i] + p1[i] + p2[i] + p3[i] + p4[i] + p5[i] + p6[i] + p7[i]
; (If out == res, does in-place residual update!)
; 1 WG = 64 threads, each thread processes 4 F32s (256 F32/WG; 6144 = 24 WGs).
;
; Kernarg (88B):
;   +0x00: u64 out_ptr (f32[N])
;   +0x08: u64 res_ptr (f32[N])
;   +0x10: u64 p0_ptr  (f32[N])
;   +0x18: u64 p1_ptr
;   +0x20: u64 p2_ptr
;   +0x28: u64 p3_ptr
;   +0x30: u64 p4_ptr
;   +0x38: u64 p5_ptr
;   +0x40: u64 p6_ptr
;   +0x48: u64 p7_ptr
;   +0x50: u32 N (6144, multiple of 256)
;   +0x54: u32 _pad
; Launch: block_x = 64, grid_x = (N / 256) * 64, lds_bytes = 0
; ============================================================================
bits 64
%include "gfx1250_strict.inc"

GFX1250_KERNEL_DESC 256, 88, 0, 28, 0, 0x80
times (256 - 64) db 0

    R4_S_MOV_B32         2, S_TTMP9                 ; s2 = tgid
    R4_S_LOAD_B256       4,  0, 0                   ; s[4:5]=out, s[6:7]=res, s[8:9]=p0, s[10:11]=p1
    R4_S_LOAD_B256       12, 0, 32                  ; s[12:13]=p2, s[14:15]=p3, s[16:17]=p4, s[18:19]=p5
    R4_S_LOAD_B128       20, 0, 64                  ; s[20:21]=p6, s[22:23]=p7
    R4_S_LOAD_B32        24, 0, 80                  ; s24=N
    R4_S_WAIT_KMCNT      0

    R4_S_LSHL_B32        25, 2, R_IMM(8)
    R4_S_CMP_LT_U32      25, 24
    R4_S_CBRANCH_SCC1    .ok
    R4_S_ENDPGM
.ok:

    R4_S_LSHL_B32        26, 2, R_IMM(10)           ; tgid * 1024 B
    R4_V_LSHLREV_B32_E32 1, R_IMM(4), 0             ; tid * 16 B
    R4_V_ADD_NC_U32_E32  1, 26, 1                   ; v1 = byte offset

    ; Batch 1: res + p0 + p1 + p2
    R4_GLOBAL_LOAD_B128  4,  1, 6,  0               ; res
    R4_GLOBAL_LOAD_B128  8,  1, 8,  0               ; p0
    R4_GLOBAL_LOAD_B128  12, 1, 10, 0               ; p1
    R4_GLOBAL_LOAD_B128  16, 1, 12, 0               ; p2
    R4_S_WAIT_LOADCNT    0

    R4_V_ADD_F32_E32     4,  R_VSRC(4),  8
    R4_V_ADD_F32_E32     5,  R_VSRC(5),  9
    R4_V_ADD_F32_E32     6,  R_VSRC(6),  10
    R4_V_ADD_F32_E32     7,  R_VSRC(7),  11
    R4_V_ADD_F32_E32     12, R_VSRC(12), 16
    R4_V_ADD_F32_E32     13, R_VSRC(13), 17
    R4_V_ADD_F32_E32     14, R_VSRC(14), 18
    R4_V_ADD_F32_E32     15, R_VSRC(15), 19
    R4_V_ADD_F32_E32     4,  R_VSRC(4),  12
    R4_V_ADD_F32_E32     5,  R_VSRC(5),  13
    R4_V_ADD_F32_E32     6,  R_VSRC(6),  14
    R4_V_ADD_F32_E32     7,  R_VSRC(7),  15

    ; Batch 2: p3 + p4 + p5 + p6
    R4_GLOBAL_LOAD_B128  8,  1, 14, 0               ; p3
    R4_GLOBAL_LOAD_B128  12, 1, 16, 0               ; p4
    R4_GLOBAL_LOAD_B128  16, 1, 18, 0               ; p5
    R4_GLOBAL_LOAD_B128  20, 1, 20, 0               ; p6
    R4_S_WAIT_LOADCNT    0

    R4_V_ADD_F32_E32     8,  R_VSRC(8),  12
    R4_V_ADD_F32_E32     9,  R_VSRC(9),  13
    R4_V_ADD_F32_E32     10, R_VSRC(10), 14
    R4_V_ADD_F32_E32     11, R_VSRC(11), 15
    R4_V_ADD_F32_E32     16, R_VSRC(16), 20
    R4_V_ADD_F32_E32     17, R_VSRC(17), 21
    R4_V_ADD_F32_E32     18, R_VSRC(18), 22
    R4_V_ADD_F32_E32     19, R_VSRC(19), 23
    R4_V_ADD_F32_E32     8,  R_VSRC(8),  16
    R4_V_ADD_F32_E32     9,  R_VSRC(9),  17
    R4_V_ADD_F32_E32     10, R_VSRC(10), 18
    R4_V_ADD_F32_E32     11, R_VSRC(11), 19

    ; Batch 3: p7
    R4_GLOBAL_LOAD_B128  12, 1, 22, 0               ; p7
    R4_S_WAIT_LOADCNT    0

    R4_V_ADD_F32_E32     4, R_VSRC(4), 8
    R4_V_ADD_F32_E32     5, R_VSRC(5), 9
    R4_V_ADD_F32_E32     6, R_VSRC(6), 10
    R4_V_ADD_F32_E32     7, R_VSRC(7), 11
    R4_V_ADD_F32_E32     4, R_VSRC(4), 12
    R4_V_ADD_F32_E32     5, R_VSRC(5), 13
    R4_V_ADD_F32_E32     6, R_VSRC(6), 14
    R4_V_ADD_F32_E32     7, R_VSRC(7), 15

    R4_GLOBAL_STORE_B32  1, 4, 4, 0
    R4_GLOBAL_STORE_B32  1, 5, 4, 4
    R4_GLOBAL_STORE_B32  1, 6, 4, 8
    R4_GLOBAL_STORE_B32  1, 7, 4, 12
    R4_S_ENDPGM
