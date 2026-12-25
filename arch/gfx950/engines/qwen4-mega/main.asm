; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ============================================================================
; arch/gfx950/engines/qwen4-mega/main.asm - Qwen4-35B-A3B in one persistent kernel
;
; One launch of 256 workgroups answers the request: prompt, DFlash2 drafts, verification and
; token choice all run inside kernels/k_qwen4_mega.asm. The host copies the packed weights
; (pack_qwen4_mega.py) to VRAM, completes the kernel's argument block and prints the tokens as
; the kernel stores them in host memory.
;
; qwen4_mega [--model-dir DIR] [--max-tokens N] [--ignore-eos] [prompt]
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"

extern kfd_init
extern kfd_alloc
extern kfd_enqueue
extern kfd_kick
extern kfd_sync
extern kfd_fini
extern kfd_print_str
extern qwen4_load_models
extern mmap_ro_file
extern alloc_vram_chunks
extern tok_init
extern tok_encode_chat_prompt
extern tok_print

%define MAX_SEQ         2048            ; prompt + answer
%define WORKGROUPS      256
%define WG_SIZE         256
%define LDS_BYTES       130048
%define IM_END          248046
%define END_OF_TEXT     248044
%define HOST_BYTES      0x10000         ; host memory: tokens, then the kernel arguments
%define HOST_KERNARG    0x8000
%define ERR_BYTES       (WORKGROUPS * 4 * 16)
%define TIMEOUT_NS      5000000000      ; without a new token
%define PAGE_2M         0x200000

struc Pack                              ; header of the packed file (pack_qwen4_mega.py)
    .magic:     resq 1
    .bytes:     resq 1
    .state:     resq 1                  ; bytes of the kernel's buffers
    .args:      resq 1                  ; argument block
    .in_file:   resq 1                  ; u32 [n_file]: its pointers to tensors
    .n_file:    resq 1
    .in_state:  resq 1                  ; u32 [n_state]: its pointers to buffers
    .n_state:   resq 1
    .host:      resq 1                  ; its pointer to the tokens in host memory
    .request:   resq 1                  ; its Request
    .prompt:    resq 1                  ; buffers: prompt tokens,
    .pass:      resq 1                  ; first pass,
    .err:       resq 1                  ; workgroups that gave up waiting,
    .out:       resq 1                  ; results
endstruc

struc Request
    .n_prompt:  resd 1
    .max_tokens:resd 1
    .fixed:     resd 2
    .stop:      resd 2
endstruc

section .rodata
rel_gguf:       db 'qwen4-35b-a3b/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf',0
rel_pack:       db 'qwen4-35b-a3b/qwen4_mega.bin',0
s_max_tokens:   db '--max-tokens',0
s_ignore_eos:   db '--ignore-eos',0
def_prompt:     db 'Explain in two short sentences what a GPU is.',0
m_loading:      db 'Copying the weights to VRAM...',10,0
m_output:       db '--- Output ---',10,0
m_output_end:   db 10,'--------------',10,0
m_isl:          db 'Summary: ISL ',0
m_osl:          db '  OSL ',0
m_ttft:         db '  TTFT (ms): ',0
m_decode:       db '  Decode time (ms): ',0
m_speed:        db '  Speed (tok/s x100): ',0
m_passes:       db '  Verify passes: ',0
m_nl:           db 10,0
e_value:        db 'ERROR: option without a value.',10,0
e_number:       db 'ERROR: --max-tokens expects an integer in 1..2048.',10,0
e_length:       db 'ERROR: prompt and --max-tokens exceed 2048 tokens.',10,0
e_gpu:          db 'ERROR: no gfx950 GPU, or its queue could not be created.',10,0
e_memory:       db 'ERROR: out of GPU memory.',10,0
e_pack:         db 'ERROR: qwen4_mega.bin is not a complete packed file.',10,0
e_stuck:        db 10,'ERROR: no token for 5 s.',10,0
e_gave_up:      db 10,'ERROR: a workgroup gave up waiting.',10,0

align 64
kernel:         incbin "build/k_qwen4_mega.bin"
KERNEL_BYTES    equ $ - kernel

section .data
max_tokens:     dd 80
stop_tokens:    dd IM_END, END_OF_TEXT

section .bss
alignb 16
path:           resb 512
ids:            resd 0x20000 + 64       ; an argument has at most 128 KiB; plus the chat template
code_va:        resq 1
t_start:        resq 1
t_first:        resq 1
t_last:         resq 1
ts:             resq 2
dec_buf:        resb 32

section .text
%include "model_paths.inc"

; now() -> rax = CLOCK_MONOTONIC in ns
now:
    mov edi,CLOCK_MONOTONIC
    lea rsi,[ts]
    mov eax,SYS_clock_gettime
    syscall
    imul rax,[ts],1000000000
    add rax,[ts+8]
    ret

; die(rdi = message)
die:
    call kfd_print_str
    mov edi,1
    mov eax,SYS_exit
    syscall

; alloc(rdi = bytes, rsi = flags) -> rax = address
alloc:
    call kfd_alloc
    test rax,rax
    jz .fail
    ret
.fail:
    lea rdi,[e_memory]
    jmp die

; print_u64(rdi = value)
print_u64:
    lea rsi,[dec_buf+31]
    mov byte [rsi],0
    mov rax,rdi
    mov ecx,10
.digit:
    xor edx,edx
    div rcx
    add dl,'0'
    dec rsi
    mov [rsi],dl
    test rax,rax
    jnz .digit
    mov rdi,rsi
    jmp kfd_print_str

%macro PRINT 1
    lea rdi,[%1]
    call kfd_print_str
%endmacro

%macro PRINT_VALUE 2                    ; label, value
    PRINT %1
    mov rdi,%2
    call print_u64
%endmacro

%macro UNLESS_OPTION 2                  ; argument r15 is not string %1: go to %2
    mov rdi,r15
    lea rsi,[%1]
    call mp_str_eq
    test eax,eax
    jz %2
%endmacro

%macro RELOCATE 3                       ; pointers of list %1 (count %2) in the VRAM copy r14: file value + %3
    mov rsi,[rbx+%1]
    add rsi,rbx
    mov rcx,[rbx+%2]
%%next:
    mov eax,[rsi+rcx*4-4]
    mov rdx,[rbx+rax]
    add rdx,%3
    mov [r14+rax],rdx
    dec rcx
    jnz %%next
%endmacro

global _start
_start:
    mov r13,[rsp]                       ; argc
    lea rbp,[rsp+8]                     ; argv
    lea r12,[def_prompt]
    mov r14d,1
.arg:
    cmp r14,r13
    jae .args_done
    mov r15,[rbp+r14*8]
    inc r14
    UNLESS_OPTION mp_s_opt_model_dir, .not_dir
    call .value
    mov rdi,rax
    call mp_set_model_dir
    jmp .arg
.not_dir:
    UNLESS_OPTION s_ignore_eos, .not_eos
    mov qword [stop_tokens],-1
    jmp .arg
.not_eos:
    UNLESS_OPTION s_max_tokens, .is_prompt
    call .value
    mov rsi,rax
    xor eax,eax
.digit:
    movzx ecx,byte [rsi]
    inc rsi
    sub ecx,'0'
    cmp ecx,9
    ja .digits_end
    imul eax,eax,10
    add eax,ecx
    cmp eax,MAX_SEQ
    jbe .digit
.bad_number:
    lea rdi,[e_number]
    jmp die
.digits_end:
    cmp ecx,-'0'                        ; stopped at the NUL
    jne .bad_number
    test eax,eax
    jz .bad_number
    mov [max_tokens],eax
    jmp .arg
.is_prompt:
    mov r12,r15
    jmp .arg
.value:                                 ; -> rax = the option's value
    mov rax,[rbp+r14*8]
    inc r14
    test rax,rax
    lea rdi,[e_value]
    jz die
    ret

.args_done:
    lea rdi,[path]
    lea rsi,[rel_gguf]
    call mp_resolve_path
    mov rdi,rax
    call qwen4_load_models              ; metadata only (META_ONLY)
    call tok_init
    mov rdi,r12
    lea rsi,[ids]
    call tok_encode_chat_prompt
    mov r13,rax                         ; r13 = prompt tokens
    mov eax,[max_tokens]
    add rax,r13
    cmp rax,MAX_SEQ
    lea rdi,[e_length]
    ja die

    call kfd_init
    test rax,rax
    lea rdi,[e_gpu]
    js die
    mov edi,HOST_BYTES
    mov rsi,KFD_ALLOC_GTT_COHERENT
    call alloc
    mov rbp,rax                         ; rbp = host memory
    mov rdi,rax
    xor eax,eax
    mov ecx,HOST_BYTES / 8
    rep stosq
    lea rax,[rbp+HOST_BYTES]            ; the code's buffer ends on a 2 MiB boundary: large pages for
    lea rdi,[rax+KERNEL_BYTES+PAGE_2M-1]  ; the buffers behind it
    and rdi,-PAGE_2M
    sub rdi,rax
    mov rsi,KFD_ALLOC_VRAM_PUBLIC | KFD_MEM_EXECUTABLE
    call alloc
    mov [code_va],rax
    mov rdi,rax
    lea rsi,[kernel]
    mov ecx,KERNEL_BYTES
    rep movsb

    PRINT m_loading
    lea rdi,[path]
    lea rsi,[rel_pack]
    call mp_resolve_path
    mov rdi,rax
    call mmap_ro_file
    mov rbx,rax                         ; rbx = packed file
    lea rdi,[e_pack]
    cmp rdx,Pack_size
    jb die
    mov rcx,'Q4MEGA01'
    cmp [rbx+Pack.magic],rcx
    jne die
    cmp [rbx+Pack.bytes],rdx
    jne die
    mov rdi,rdx
    mov rsi,rbx
    call alloc_vram_chunks
    mov r14,rax                         ; r14 = its copy in VRAM
    mov rdi,[rbx+Pack.state]
    mov rsi,KFD_ALLOC_VRAM_PUBLIC
    call alloc
    mov r15,rax                         ; r15 = the kernel's buffers, zeroed
    mov rdi,rax
    xor eax,eax
    mov rcx,[rbx+Pack.state]
    shr rcx,3
    rep stosq
    RELOCATE Pack.in_file, Pack.n_file, r14
    RELOCATE Pack.in_state, Pack.n_state, r15

    ; the request
    mov rdx,[rbx+Pack.host]
    mov [r14+rdx],rbp
    mov rdx,[rbx+Pack.request]
    add rdx,r14
    mov [rdx+Request.n_prompt],r13d
    mov eax,[max_tokens]
    mov [rdx+Request.max_tokens],eax
    mov rax,[stop_tokens]
    mov [rdx+Request.stop],rax
    lea rsi,[ids]
    mov rdi,[rbx+Pack.prompt]
    add rdi,r15
    mov ecx,r13d
    rep movsd

    ; its first pass, as 2 x + 1: position, rows to commit, valid rows, flags (2: the prompt ends
    ; here), 8 tokens, the two tokens before them
    mov rdi,[rbx+Pack.pass]
    add rdi,r15
    mov eax,1
    stosd
    stosd
    mov ecx,8
    cmp r13d,ecx
    cmovb ecx,r13d
    lea eax,[rcx*2+1]
    stosd
    xor eax,eax
    cmp ecx,r13d
    sete al
    lea eax,[rax*4+1]
    stosd
    lea rsi,[ids]
    lea edx,[r13-1]                     ; rows behind the prompt repeat its last token
    xor ecx,ecx
.row:
    mov eax,ecx
    cmp eax,edx
    cmova eax,edx
    mov eax,[rsi+rax*4]
    lea eax,[rax*2+1]
    stosd
    inc ecx
    cmp ecx,8
    jb .row
    mov eax,END_OF_TEXT * 2 + 1
    stosd
    stosd
    mov eax,1
    stosd
    stosd

    mov rax,[rbx+Pack.args]
    add rax,r14
    mov [rbp+HOST_KERNARG],rax
    PRINT m_output
    call now
    mov [t_start],rax
    mov [t_last],rax
    mov rdi,[code_va]
    lea rsi,[rbp+HOST_KERNARG]
    mov edx,WORKGROUPS * WG_SIZE
    mov ecx,WG_SIZE
    mov r8d,LDS_BYTES
    mov r9d,2
    call kfd_enqueue
    call kfd_kick

    ; host memory holds token + 1 for every token so far
    xor r12d,r12d                       ; r12 = tokens
.wait:
    xor ecx,ecx
.poll:
    mov eax,[rbp+r12*4]
    test eax,eax
    jnz .token
    pause
    inc ecx
    test ecx,0xFFFFF
    jnz .poll
    call now
    sub rax,[t_last]
    mov rcx,TIMEOUT_NS
    cmp rax,rcx
    jb .wait
.stuck:
    lea rdi,[e_stuck]
    jmp die
.token:
    push rax
    call now
    pop rdi
    mov [t_last],rax
    test r12d,r12d
    jnz .later
    mov [t_first],rax
.later:
    inc r12d
    dec edi
    cmp edi,[stop_tokens]
    je .end
    cmp edi,[stop_tokens+4]
    je .end
    call tok_print
    cmp r12d,[max_tokens]
    jb .wait
.end:
    call kfd_sync
    test rax,rax
    js .stuck
    mov rsi,[rbx+Pack.err]
    add rsi,r15
    mov ecx,ERR_BYTES / 8
    lea rdi,[e_gave_up]
.err:
    cmp qword [rsi+rcx*8-8],0
    jne die
    dec ecx
    jnz .err

    PRINT m_output_end
    PRINT_VALUE m_isl, r13
    PRINT_VALUE m_osl, r12
    mov rax,[t_first]
    sub rax,[t_start]
    xor edx,edx
    mov ecx,1000000
    div rcx
    mov r14,rax
    PRINT_VALUE m_ttft, r14
    mov r13,[t_last]
    sub r13,[t_first]
    mov rax,r13
    xor edx,edx
    mov ecx,1000000
    div rcx
    mov r14,rax
    PRINT_VALUE m_decode, r14
    mov rax,r12                         ; all tokens, as the other engines count
    mov rcx,100000000000
    mul rcx
    cmp r13,1
    adc r13,0                           ; one token: no time passed
    div r13
    mov r14,rax
    PRINT_VALUE m_speed, r14
    mov rax,[rbx+Pack.out]
    mov r14d,[r15+rax+4]                ; passes that chose tokens; the first one ends the prompt
    dec r14d
    PRINT_VALUE m_passes, r14
    PRINT m_nl
    call kfd_fini
    xor edi,edi
    mov eax,SYS_exit
    syscall
