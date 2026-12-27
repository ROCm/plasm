; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; qwen4/exl3_host.inc - EXL3 weights for the gfx950 DFlash2 engine (make DF2=1 EXL3=i8 or fp16),
; included by main.asm. Every launch reads the record of layer r14d in exl3_recs; rbx = g_state.
; The 8-row kernels do both halves of the B = 8 verify (half 1 at + ACT_H1_OFF): launch them in
; half 0. Launches do not overlap here, so products that can run together share one launch.
; ============================================================================
section .rodata
%ifdef EXL3_FP16                    ; 4.36 bpw, FP16 trellis
INCBIN_K bk_exl3_mv6_b8, "build/k_exl3_k8_b8.bin"
INCBIN_K bk_exl3_mv4_b1, "build/k_exl3_k8_b1.bin"
INCBIN_K bk_exl3_mv6_b1, "build/k_exl3_k8_b1.bin"
INCBIN_K bk_exl3_gu,     "build/k_exl3_moe_gu_k4_b8.bin"
INCBIN_K bk_exl3_dn,     "build/k_exl3_moe_dn_k4_b8.bin"
INCBIN_K bk_exl3_gu5,    "build/k_exl3_moe_gu_k5_b8.bin"
INCBIN_K bk_exl3_dn5,    "build/k_exl3_moe_dn_k5_b8.bin"
INCBIN_K bk_exl3_qz,     "build/k_exl3_qz_b8.bin"
INCBIN_K bk_exl3_qkv,    "build/k_exl3_qkv_b8.bin"
INCBIN_K bk_exl3_ngo,    "build/k_exl3_gate_out_b8.bin"
%else
INCBIN_K bk_exl3_mv6_b8, "build/k_exl3_i8_k6_b8.bin"
INCBIN_K bk_exl3_mv4_b1, "build/k_exl3_i8_k4_b1.bin"
INCBIN_K bk_exl3_mv6_b1, "build/k_exl3_i8_k6_b1.bin"
INCBIN_K bk_exl3_gu,     "build/k_exl3_i8_moe_gu_b8.bin"
INCBIN_K bk_exl3_dn,     "build/k_exl3_i8_moe_dn_b8.bin"
INCBIN_K bk_exl3_qz,     "build/k_exl3_i8_qz_b8.bin"
INCBIN_K bk_exl3_qkv,    "build/k_exl3_i8_qkv_b8.bin"
INCBIN_K bk_exl3_ngo,    "build/k_exl3_i8_gate_out_b8.bin"
%endif

%define EXL3K_MV6_B8 0
%define EXL3K_MV4_B1 1
%define EXL3K_MV6_B1 2
%define EXL3K_QZ     3
%define EXL3K_QKV    4
%define EXL3K_NGO    5
%define EXL3K_GU     6
%define EXL3K_DN     7
%define EXL3K_GU5    8                ; FP16: layers whose experts have 5 bits
%define EXL3K_DN5    9
%define EXL3_NK      10
%define EXL3_SLOTL   17
%define EXL3_SLOT    (1 << EXL3_SLOTL)  ; code bytes per kernel
%ifdef EXL3_FP16
%define EXL3_LDS_MV  12944
%define EXL3_LDS_GU  25872
%define EXL3_LDS_DN  12944
%else
%define EXL3_LDS_MV  10832
%define EXL3_LDS_GU  21648
%define EXL3_LDS_DN  10832
%endif
%define EXL3_AREA    0x1200000        ; exchange area per launch site: counters, partial sums from + 0x10000
%define EXL3_NAREA   5                ; 0..2 dense products, 3 gate/up, 4 down
%define EXL3_REC     384              ; bytes per layer record
; record offsets of {trellis, suh, svh}
%define EXL3R_MQ  0x30                ; GDN qkv / attention q
%define EXL3R_MK  0x48                ; GDN z / attention k
%define EXL3R_MV  0x60                ; attention v
%define EXL3R_MO  0x78                ; GDN out / attention out
%define EXL3R_SHG 0xC8                ; shared expert gate; up follows
%define EXL3R_SHD 0xF8
%define EXL3R_EG  0x110               ; experts gate; up follows
%define EXL3R_ED  0x140

section .bss
g_exl3_code:  resq 1
g_exl3_ws:    resq 1

section .text
; -> rax = 0: failed
exl3_init:
    push rbx
    mov rdi,EXL3_NK*EXL3_SLOT
    mov rsi,(KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_EXECUTABLE)
    call kfd_alloc
    test rax,rax
    jz .ret
    mov [g_exl3_code],rax
    mov rbx,rax
    mov rdi,rax
    call kfd_prof_mark              ; PLASM_PROF: base of the EXL3 kernels
%macro EXL3_LD 2
    times ((%2_SZ) <= EXL3_SLOT) - 1 nop     ; stops the build if a kernel outgrows its slot
    lea rdi,[rbx+(%1)*EXL3_SLOT]
    lea rsi,[%2]
    mov ecx,%2_SZ
    rep movsb
%endmacro
    EXL3_LD EXL3K_MV6_B8, bk_exl3_mv6_b8
    EXL3_LD EXL3K_MV4_B1, bk_exl3_mv4_b1
    EXL3_LD EXL3K_MV6_B1, bk_exl3_mv6_b1
    EXL3_LD EXL3K_QZ,     bk_exl3_qz
    EXL3_LD EXL3K_QKV,    bk_exl3_qkv
    EXL3_LD EXL3K_NGO,    bk_exl3_ngo
    EXL3_LD EXL3K_GU,     bk_exl3_gu
    EXL3_LD EXL3K_DN,     bk_exl3_dn
%ifdef EXL3_FP16
    EXL3_LD EXL3K_GU5,    bk_exl3_gu5
    EXL3_LD EXL3K_DN5,    bk_exl3_dn5
%endif
    mov rdi,EXL3_NAREA*EXL3_AREA
    mov rsi,KFD_ALLOC_VRAM_PUBLIC
    call kfd_alloc
    test rax,rax
    jz .ret
    mov [g_exl3_ws],rax
    mov rbx,rax
    mov edx,EXL3_NAREA
.z: mov rdi,rbx                     ; the kernels leave their counters at 0
    xor eax,eax
    mov ecx,0x10000/8
    rep stosq
    add rbx,EXL3_AREA
    dec edx
    jnz .z
    mov rax,[g_exl3_ws]
.ret:
    pop rbx
    ret

; rdi = address of the record of layer r14d
%macro EXL3_RECP 0
    mov edi,r14d
    imul edi,edi,EXL3_REC
    lea r11,[exl3_recs]
    add rdi,r11
%endmacro
; kernarg [r8+%1] = quadword %2 of the record at rdi
%macro EXL3_Q 2
    mov r11,[rdi+(%2)]
    mov [r8+(%1)],r11
%endmacro
%macro EXL3_TVU 2                     ; trellis, svh, suh
    EXL3_Q (%1), (%2)
    EXL3_Q (%1)+8, (%2)+16
    EXL3_Q (%1)+16, (%2)+8
%endmacro
%macro EXL3_TUV 2                     ; trellis, suh, svh
    EXL3_Q (%1), (%2)
    EXL3_Q (%1)+8, (%2)+8
    EXL3_Q (%1)+16, (%2)+16
%endmacro
%macro EXL3_A 2                       ; kernarg [r8+%1] = g_state + %2
    lea r11,[rbx+(%2)]
    mov [r8+(%1)],r11
%endmacro
%macro EXL3_WS 3                      ; kernarg [r8+%1] = partial sums, [r8+%2] = counters of area %3
    mov r11,[g_exl3_ws]
    add r11,(%3)*EXL3_AREA
    mov [r8+(%2)],r11
    add r11,0x10000
    mov [r8+(%1)],r11
%endmacro
%macro EXL3_GO 4                      ; kernel, workgroups, LDS bytes, barrier; kernarg r8
    mov rdi,[g_exl3_code]
    add rdi,(%1)*EXL3_SLOT
    mov rsi,r8
    mov edx,(%2)*256
    mov ecx,256
    mov r8d,(%3)
    mov r9d,(%4)
    sub rsp,8
    call kfd_enqueue
    lea rsp,[rsp+8]
%endmacro

; Dense product y = W x. rdi = y, esi = record offset, rdx = x, ecx = N, r8d = K, r9d = barrier,
; eax = y stride, r10d = x stride, r11d = kernel | area << 8
exl3_mv:
    push rbx
    push r12
    mov r12d,r11d
    ALLOC_KA rbx
    mov [rbx+0x00],rdi
    mov [rbx+0x10],rdx
    EXL3_RECP
    mov esi,esi
    add rdi,rsi
    mov rdx,[rdi]
    mov [rbx+0x08],rdx              ; trellis
    mov rdx,[rdi+16]
    mov [rbx+0x18],rdx              ; svh
    mov rdx,[rdi+8]
    mov [rbx+0x20],rdx              ; suh
    mov edx,r12d
    shr edx,8
    imul rdx,rdx,EXL3_AREA
    add rdx,[g_exl3_ws]
    mov [rbx+0x30],rdx              ; counters
    add rdx,0x10000
    mov [rbx+0x28],rdx              ; partial sums
    shr ecx,7
    mov [rbx+0x38],ecx              ; column blocks
    mov [rbx+0x3C],r8d
    mov [rbx+0x40],eax
    mov [rbx+0x44],r10d
    mov dword [rbx+0x48],ACT_H1_OFF
    cmp ecx,8
    jae .g
    mov ecx,8
.g: imul ecx,r8d                    ; max(N / 128, 8) * K / 256 workgroups of 256
    mov edx,ecx
    movzx edi,r12b
    shl edi,EXL3_SLOTL
    add rdi,[g_exl3_code]
    mov rsi,rbx
    mov ecx,256
    mov r8d,EXL3_LDS_MV
    pop r12
    pop rbx
    jmp kfd_enqueue

%macro EXL3_MV 10                     ; y, record offset, x, N, K, barrier, y stride, x stride, kernel, area
    lea rdi,[rbx+(%1)]
    mov esi,(%2)
    lea rdx,[rbx+(%3)]
    mov ecx,(%4)
    mov r8d,(%5)
    mov r9d,(%6)
    mov eax,(%7)
    mov r10d,(%8)
    mov r11d,(%9) | ((%10) << 8)
    call exl3_mv
%endmacro

; GDN: q k v, z and beta/alpha of 8 rows -> ACT_QKVZ, ACT_BA
exl3_qz:
    ALLOC_KA r8
    EXL3_RECP
    EXL3_A 0x00, ACT_CUR
    EXL3_A 0x08, ACT_QKVZ
    EXL3_TVU 0x10, EXL3R_MQ
    EXL3_TVU 0x28, EXL3R_MK
    EXL3_Q 0x40, 0x90                 ; beta/alpha, Q8_0
    EXL3_A 0x48, ACT_BA
    EXL3_WS 0x50, 0x58, 0
    mov dword [r8+0x60],ACT_H1_OFF
    EXL3_GO EXL3K_QZ, 832, EXL3_LDS_MV, 1
    ret

; GDN: RMSNorm(out) * sigmoid(z), then the output product, 8 rows -> ACT_BLOCK_OUT
exl3_ngo:
    ALLOC_KA r8
    EXL3_RECP
    EXL3_A 0x00, ACT_BLOCK_OUT
    EXL3_Q 0x08, EXL3R_MO
    EXL3_A 0x10, ACT_QKV_CONV
    EXL3_A 0x18, ACT_QKVZ+32768
    EXL3_Q 0x20, 0xB0                 ; ssm_norm
    EXL3_Q 0x28, EXL3R_MO+16
    EXL3_Q 0x30, EXL3R_MO+8
    EXL3_WS 0x38, 0x40, 1
    mov dword [r8+0x48],ACT_H1_OFF
    EXL3_GO EXL3K_NGO, 256, EXL3_LDS_MV, 1
    ret

; Attention: q, k and v of 8 rows
exl3_qkv:
    ALLOC_KA r8
    EXL3_RECP
    EXL3_A 0x00, ACT_CUR
    EXL3_A 0x08, ACT_ATTN_QFULL
    EXL3_TVU 0x10, EXL3R_MQ
    EXL3_A 0x28, ACT_ATTN_K
    EXL3_TVU 0x30, EXL3R_MK
    EXL3_A 0x48, ACT_ATTN_V
    EXL3_TVU 0x50, EXL3R_MV
    EXL3_WS 0x68, 0x70, 0
    mov dword [r8+0x78],ACT_H1_OFF
    EXL3_GO EXL3K_QKV, 576, EXL3_LDS_MV, 1
    ret

; Experts + shared expert of layer r14d for ecx tokens, after the router's top 8:
; gate/up/SwiGLU of all -> ACT_EXP_GATE, ACT_SHEXP_G; then down of all, weighted and summed (the shared
; expert times sigmoid(ACT_SHEXP_GATE)) -> ACT_MOE_OUT: the HC combine gets no separate shared expert
exl3_moe:
    push r12
    mov r12d,ecx
    ALLOC_KA r8
    add qword [g_ka_ptr],KSLOT_KERNARG_STRIDE     ; 152 bytes: two slots
    EXL3_RECP
    EXL3_A 0x00, ACT_EXP_GATE
%macro EXL3_GUP 2                     ; trellises, then suh, svh of gate and of up
    EXL3_Q (%1), (%2)
    EXL3_Q (%1)+8, (%2)+24
    EXL3_Q (%1)+16, (%2)+8
    EXL3_Q (%1)+24, (%2)+16
    EXL3_Q (%1)+32, (%2)+32
    EXL3_Q (%1)+40, (%2)+40
%endmacro
    EXL3_GUP 0x08, EXL3R_EG
    EXL3_A 0x38, ACT_CUR
    EXL3_A 0x40, ACT_TOPK_IDS
    EXL3_WS 0x48, 0x50, 3
    EXL3_A 0x58, ACT_SHEXP_G
    EXL3_GUP 0x60, EXL3R_SHG
    mov [r8+0x90],r12d
    mov dword [r8+0x94],ACT_H1_OFF
    lea edx,[r12d*8+1]
    lea edx,[rdx*4+7]
    and edx,-8                      ; list entries * 4 column blocks, rounded up to the 8 XCDs
    shl edx,3+8                     ; * 8 splits * 256
%ifdef EXL3_FP16
    mov eax,[rdi+0x160]             ; bits per expert weight of this layer
%endif
    mov rdi,[g_exl3_code]
    add rdi,EXL3K_GU*EXL3_SLOT
%ifdef EXL3_FP16
    lea rcx,[rdi+(EXL3K_GU5-EXL3K_GU)*EXL3_SLOT]
    cmp eax,5
    cmove rdi,rcx
%endif
    mov rsi,r8
    mov ecx,256
    mov r8d,EXL3_LDS_GU
    mov r9d,1
    call kfd_enqueue

    ALLOC_KA r8
    EXL3_RECP
    EXL3_A 0x00, ACT_MOE_OUT
    EXL3_TUV 0x08, EXL3R_ED
    EXL3_A 0x20, ACT_EXP_GATE
    EXL3_A 0x28, ACT_TOPK_W
    EXL3_A 0x30, ACT_TOPK_IDS
    EXL3_WS 0x38, 0x40, 4
    EXL3_A 0x48, ACT_SHEXP_G
    EXL3_TUV 0x50, EXL3R_SHD
    EXL3_A 0x68, ACT_SHEXP_GATE
    mov [r8+0x70],r12d
    mov dword [r8+0x74],ACT_H1_OFF
    mov edx,r12d
    shl edx,16
    add edx,32*256                  ; 16 column blocks * (16 half experts per token + 2) workgroups
    pop r12
%ifdef EXL3_FP16
    mov eax,[rdi+0x160]
%endif
    mov rdi,[g_exl3_code]
    add rdi,EXL3K_DN*EXL3_SLOT
%ifdef EXL3_FP16
    lea rcx,[rdi+(EXL3K_DN5-EXL3K_DN)*EXL3_SLOT]
    cmp eax,5
    cmove rdi,rcx
%endif
    mov rsi,r8
    mov ecx,256
    mov r8d,EXL3_LDS_DN
    mov r9d,1
    jmp kfd_enqueue
