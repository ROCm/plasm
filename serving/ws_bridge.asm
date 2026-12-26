; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; serving/ws_bridge.asm
; Shared Zero-Libc Engine Bridge for 2-Pool Weight Streaming:
;   - ws_parse_env(WsCliOpts *opts, u32 is_unified)
;   - ws_parse_arg(WsCliOpts *opts, const char *arg, const char *next_arg) -> i32
;       Returns 0 (not a stream flag), 1 (consumed 1 arg), 2 (consumed 2 args)
;   - ws_resolve_opts(WsCliOpts *opts)
;       Resolves final mode (1=RAM->VRAM, 2=SSD->RAM->VRAM, 3=SSD->Unified)
;   - ws_alloc_contig(u64 total_bytes, u32 kfd_flags) -> u64 base_va (0 on fail)
;       Allocates multi-GiB contiguous KFD VRAM or cached GTT in 1 GiB chunks
;   - ws_print_banner(const WsEngine *ws)
;   - ws_print_stats(const WsEngine *ws)
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"
%include "ws_bridge.inc"

extern kfd_alloc
extern kfd_get_device_info
extern kfd_print_str
extern kfd_print_hex64

section .rodata
s_env_path:         db '/proc/self/environ',0
s_env_mode:         db 'PLASM_STREAM_MODE=',0
s_env_vram:         db 'PLASM_STREAM_VRAM_GB=',0
s_env_ram:          db 'PLASM_STREAM_RAM_GB=',0
s_env_ssd:          db 'PLASM_STREAM_SSD=',0
s_env_odirect:      db 'PLASM_STREAM_ODIRECT=',0
s_env_bank:         db 'PLASM_STREAM_BANK=',0
s_env_prom:         db 'PLASM_STREAM_PROMOTE=',0

s_opt_mode:         db '--stream-mode',0
s_opt_vram:         db '--stream-vram-gb',0
s_opt_ram:          db '--stream-ram-gb',0
s_opt_ssd:          db '--stream-ssd',0
s_opt_odirect:      db '--stream-odirect',0
s_opt_bank:         db '--stream-bank',0
s_opt_prom:         db '--stream-promote',0

s_val_ram:          db 'ram',0
s_val_ssd:          db 'ssd',0
s_val_unified:      db 'unified',0

s_b_m1:             db '[STREAM] Mode 1: System RAM (Pool B GTT) -> GPU VRAM (Pool A)',10,0
s_b_m2:             db '[STREAM] Mode 2: SSD -> System RAM (Pool B GTT) -> GPU VRAM (Pool A)',10,0
s_b_m3:             db '[STREAM] Mode 3: SSD -> Unified RAM (Pool B GTT; Pool A bypassed)',10,0
s_st_hdr:           db '[STREAM] stats vram_hit=',0
s_st_vm:            db ' vram_miss=',0
s_st_hh:            db ' host_hit=',0
s_st_hm:            db ' host_miss=',0
s_st_h2d:           db ' h2d=',0
s_st_ssd:           db ' ssd_rd=',0
s_st_nl:            db 10,0

section .bss
alignb 16
ws_env_buf:         resb 16384
ws_bank_buf:        resb 512

section .text

global ws_parse_env
global ws_parse_arg
global ws_resolve_opts
global ws_alloc_contig
global ws_print_banner
global ws_print_stats

; Internal: str_eq(rdi, rsi) -> eax (1 eq, 0 ne)
ws_str_eq:
.lp:
    mov al, [rdi]
    cmp al, [rsi]
    jne .ne
    test al, al
    jz .eq
    inc rdi
    inc rsi
    jmp .lp
.eq:
    mov eax, 1
    ret
.ne:
    xor eax, eax
    ret

; Internal: parse_u32(rdi = zstr) -> eax (val), edx = 1 if valid u32 else 0
; Rejects empty strings, non-digit trailing chars, and values > 0xFFFFFFFF.
ws_parse_u32:
    xor eax, eax
    xor edx, edx
    test rdi, rdi
    jz .done
    movzx ecx, byte [rdi]
    sub ecx, '0'
    cmp ecx, 9
    ja .done
    xor r8d, r8d                    ; 64-bit accumulator
.lp:
    movzx ecx, byte [rdi]
    test ecx, ecx
    jz .valid
    sub ecx, '0'
    cmp ecx, 9
    ja .invalid
    imul r8, r8, 10
    add r8, rcx
    mov r9, 0xFFFFFFFF
    cmp r8, r9
    ja .invalid
    inc rdi
    jmp .lp
.valid:
    mov eax, r8d
    mov edx, 1
    ret
.invalid:
    xor eax, eax
    xor edx, edx
.done:
    ret

; Internal: parse_mode_str(rdi = zstr) -> eax (0..3)
ws_parse_mode_str:
    push rbx
    mov rbx, rdi
    lea rsi, [s_val_ram]
    call ws_str_eq
    test eax, eax
    jnz .m1
    mov rdi, rbx
    lea rsi, [s_val_ssd]
    call ws_str_eq
    test eax, eax
    jnz .m2
    mov rdi, rbx
    lea rsi, [s_val_unified]
    call ws_str_eq
    test eax, eax
    jnz .m3
    mov rdi, rbx
    call ws_parse_u32
    pop rbx
    ret
.m1:
    mov eax, WS_MODE_RAM_TO_VRAM
    pop rbx
    ret
.m2:
    mov eax, WS_MODE_SSD_TO_RAM_TO_VRAM
    pop rbx
    ret
.m3:
    mov eax, WS_MODE_SSD_TO_UNIFIED
    pop rbx
    ret

; Internal: find_env(rdi = key_with_eq, rsi = buf, rdx = len) -> rax = val_ptr or 0
ws_find_env:
    push rbx
    push r12
    mov r8, rsi                     ; cur
    lea r9, [rsi + rdx]             ; end
.scan:
    cmp r8, r9
    jae .not_found
    mov r10, rdi                    ; key
    mov r11, r8                     ; entry
.cmp:
    mov al, [r10]
    test al, al
    jz .matched
    cmp r11, r9
    jae .not_found
    cmp al, [r11]
    jne .skip
    inc r10
    inc r11
    jmp .cmp
.matched:
    mov rax, r11
    pop r12
    pop rbx
    ret
.skip:
    cmp r8, r9
    jae .not_found
    cmp byte [r8], 0
    inc r8
    jne .skip
    jmp .scan
.not_found:
    xor eax, eax
    pop r12
    pop rbx
    ret

; ============================================================================
; void ws_parse_env(WsCliOpts *opts [rdi], u32 is_unified [esi])
; Initializes opts to defaults and reads PLASM_STREAM_* from /proc/self/environ.
; ============================================================================
ws_parse_env:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12d, esi

    ; Zero WsCliOpts; use_odirect = -1 (unset/auto) so PLASM_STREAM_ODIRECT=0 is distinguishable
    xor eax, eax
    mov ecx, WsCliOpts_size / 8
    rep stosq
    mov [rbx + WsCliOpts.is_unified], r12d
    mov dword [rbx + WsCliOpts.promote_thresh], 2
    mov dword [rbx + WsCliOpts.use_odirect], -1

    ; Read /proc/self/environ in a loop (retrying EINTR and short reads)
    mov eax, SYS_openat
    mov edi, AT_FDCWD
    lea rsi, [s_env_path]
    mov edx, O_RDONLY
    xor r10d, r10d
    syscall
    test eax, eax
    js .env_done
    mov r12d, eax                   ; fd
    xor r13d, r13d                  ; total bytes read
.env_rd_lp:
    mov edx, 16383
    sub edx, r13d
    jle .env_rd_done
    mov edi, r12d
    lea rsi, [ws_env_buf + r13]
    mov eax, SYS_read
    syscall
    cmp rax, -4                     ; EINTR
    je .env_rd_lp
    test rax, rax
    jle .env_rd_done
    add r13, rax
    jmp .env_rd_lp
.env_rd_done:
    mov edi, r12d
    mov eax, SYS_close
    syscall
    test r13, r13
    jle .env_done
    mov byte [ws_env_buf + r13], 0

    lea rdi, [s_env_mode]
    lea rsi, [ws_env_buf]
    mov rdx, r13
    call ws_find_env
    test rax, rax
    jz .e_vram
    mov rdi, rax
    call ws_parse_mode_str
    mov [rbx + WsCliOpts.mode], eax

.e_vram:
    lea rdi, [s_env_vram]
    lea rsi, [ws_env_buf]
    mov rdx, r13
    call ws_find_env
    test rax, rax
    jz .e_ram
    mov rdi, rax
    call ws_parse_u32
    test edx, edx
    jz .e_ram
    mov [rbx + WsCliOpts.vram_gb], eax

.e_ram:
    lea rdi, [s_env_ram]
    lea rsi, [ws_env_buf]
    mov rdx, r13
    call ws_find_env
    test rax, rax
    jz .e_ssd
    mov rdi, rax
    call ws_parse_u32
    test edx, edx
    jz .e_ssd
    mov [rbx + WsCliOpts.ram_gb], eax

.e_ssd:
    lea rdi, [s_env_ssd]
    lea rsi, [ws_env_buf]
    mov rdx, r13
    call ws_find_env
    test rax, rax
    jz .e_odirect
    mov rdi, rax
    call ws_parse_u32
    test edx, edx
    jz .e_odirect
    mov [rbx + WsCliOpts.use_ssd], eax

.e_odirect:
    lea rdi, [s_env_odirect]
    lea rsi, [ws_env_buf]
    mov rdx, r13
    call ws_find_env
    test rax, rax
    jz .e_prom
    mov rdi, rax
    call ws_parse_u32
    test edx, edx
    jz .e_prom
    mov [rbx + WsCliOpts.use_odirect], eax

.e_prom:
    lea rdi, [s_env_prom]
    lea rsi, [ws_env_buf]
    mov rdx, r13
    call ws_find_env
    test rax, rax
    jz .e_bank
    mov rdi, rax
    call ws_parse_u32
    test edx, edx
    jz .e_bank
    test eax, eax
    jz .e_bank
    mov [rbx + WsCliOpts.promote_thresh], eax

.e_bank:
    lea rdi, [s_env_bank]
    lea rsi, [ws_env_buf]
    mov rdx, r13
    call ws_find_env
    test rax, rax
    jz .env_done
    ; Copy bank path into ws_bank_buf
    lea rdi, [ws_bank_buf]
    mov rsi, rax
    xor ecx, ecx
.cp_b:
    mov al, [rsi + rcx]
    mov [rdi + rcx], al
    test al, al
    jz .cp_bd
    inc ecx
    cmp ecx, 511
    jb .cp_b
    mov byte [rdi + 511], 0
.cp_bd:
    lea rax, [ws_bank_buf]
    mov [rbx + WsCliOpts.bank_path], rax

.env_done:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; i32 ws_parse_arg(WsCliOpts *opts [rdi], const char *arg [rsi], const char *next [rdx])
; Returns 0 (not recognized), 1 (consumed arg), or 2 (consumed arg + next).
; ============================================================================
ws_parse_arg:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx

    mov rdi, r12
    lea rsi, [s_opt_ssd]
    call ws_str_eq
    test eax, eax
    jz .chk_odirect
    mov dword [rbx + WsCliOpts.use_ssd], 1
    mov eax, 1
    jmp .ret

.chk_odirect:
    mov rdi, r12
    lea rsi, [s_opt_odirect]
    call ws_str_eq
    test eax, eax
    jz .chk_mode
    mov dword [rbx + WsCliOpts.use_odirect], 1
    mov eax, 1
    jmp .ret

.chk_mode:
    mov rdi, r12
    lea rsi, [s_opt_mode]
    call ws_str_eq
    test eax, eax
    jz .chk_vram
    test r13, r13
    jz .not_ours
    mov rdi, r13
    call ws_parse_mode_str
    mov [rbx + WsCliOpts.mode], eax
    mov eax, 2
    jmp .ret

.chk_vram:
    mov rdi, r12
    lea rsi, [s_opt_vram]
    call ws_str_eq
    test eax, eax
    jz .chk_ram
    test r13, r13
    jz .not_ours
    mov rdi, r13
    call ws_parse_u32
    test edx, edx
    jz .vram_done
    mov [rbx + WsCliOpts.vram_gb], eax
.vram_done:
    mov eax, 2
    jmp .ret

.chk_ram:
    mov rdi, r12
    lea rsi, [s_opt_ram]
    call ws_str_eq
    test eax, eax
    jz .chk_prom
    test r13, r13
    jz .not_ours
    mov rdi, r13
    call ws_parse_u32
    test edx, edx
    jz .ram_done
    mov [rbx + WsCliOpts.ram_gb], eax
.ram_done:
    mov eax, 2
    jmp .ret

.chk_prom:
    mov rdi, r12
    lea rsi, [s_opt_prom]
    call ws_str_eq
    test eax, eax
    jz .chk_bank
    test r13, r13
    jz .not_ours
    mov rdi, r13
    call ws_parse_u32
    test edx, edx
    jz .p_done
    test eax, eax
    jz .p_done
    mov [rbx + WsCliOpts.promote_thresh], eax
.p_done:
    mov eax, 2
    jmp .ret

.chk_bank:
    mov rdi, r12
    lea rsi, [s_opt_bank]
    call ws_str_eq
    test eax, eax
    jz .not_ours
    test r13, r13
    jz .not_ours
    mov [rbx + WsCliOpts.bank_path], r13
    mov dword [rbx + WsCliOpts.use_ssd], 1
    mov eax, 2
    jmp .ret

.not_ours:
    xor eax, eax
.ret:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; void ws_resolve_opts(WsCliOpts *opts [rdi])
; Infers mode from flags if not explicitly set, and resolves byte budgets.
; ============================================================================
ws_resolve_opts:
    mov eax, [rdi + WsCliOpts.mode]
    test eax, eax
    jnz .have_mode
    ; Infer mode if any streaming flag was specified
    mov ecx, [rdi + WsCliOpts.vram_gb]
    mov edx, [rdi + WsCliOpts.ram_gb]
    mov r8d, [rdi + WsCliOpts.use_ssd]
    or ecx, edx
    or ecx, r8d
    jz .done                        ; streaming OFF
    cmp dword [rdi + WsCliOpts.is_unified], 0
    jne .infer_unified
    test r8d, r8d
    jnz .infer_m2
    mov dword [rdi + WsCliOpts.mode], WS_MODE_RAM_TO_VRAM
    jmp .have_mode
.infer_m2:
    cmp dword [rdi + WsCliOpts.vram_gb], 0
    je .infer_unified
    mov dword [rdi + WsCliOpts.mode], WS_MODE_SSD_TO_RAM_TO_VRAM
    jmp .have_mode
.infer_unified:
    mov dword [rdi + WsCliOpts.mode], WS_MODE_SSD_TO_UNIFIED

.have_mode:
    mov eax, [rdi + WsCliOpts.mode]
    cmp eax, WS_MODE_SSD_TO_UNIFIED
    jne .not_uni
    mov dword [rdi + WsCliOpts.vram_gb], 0
    mov dword [rdi + WsCliOpts.use_ssd], 1
    cmp dword [rdi + WsCliOpts.ram_gb], 0
    jne .calc_bytes
    mov dword [rdi + WsCliOpts.ram_gb], 8       ; default 8 GiB Unified RAM pool
    jmp .calc_bytes
.not_uni:
    cmp eax, WS_MODE_SSD_TO_RAM_TO_VRAM
    jne .m1_defs
    mov dword [rdi + WsCliOpts.use_ssd], 1
    cmp dword [rdi + WsCliOpts.vram_gb], 0
    jne .m2_r
    mov dword [rdi + WsCliOpts.vram_gb], 6      ; default 6 GiB VRAM Pool A
.m2_r:
    cmp dword [rdi + WsCliOpts.ram_gb], 0
    jne .calc_bytes
    mov dword [rdi + WsCliOpts.ram_gb], 8       ; default 8 GiB RAM Pool B
    jmp .calc_bytes
.m1_defs:
    cmp dword [rdi + WsCliOpts.vram_gb], 0
    jne .calc_bytes
    mov dword [rdi + WsCliOpts.vram_gb], 8      ; default 8 GiB VRAM Pool A

.calc_bytes:
    mov eax, [rdi + WsCliOpts.vram_gb]
    shl rax, 30
    mov [rdi + WsCliOpts.vram_bytes], rax
    mov eax, [rdi + WsCliOpts.ram_gb]
    shl rax, 30
    mov [rdi + WsCliOpts.ram_bytes], rax
.done:
    ret

; ============================================================================
; u64 ws_alloc_contig(u64 total_bytes [rdi], u32 kfd_flags [esi])
; Allocates total_bytes in contiguous 1 GiB KFD chunks (64 KiB aligned tail).
; Rolls back all allocated chunks if any chunk fails or is non-contiguous.
; Returns base GPU/CPU VA, or 0 on failure.
; ============================================================================
%define WS_AC_MAX_CHUNKS        256
ws_alloc_contig:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    ; Stack: [0..31]=ioctl buf, [32]=fd_kfd, [36]=gpu_id, [40]=n_chunks,
    ;        [48..48+256*24-1]=chunks[i]{va, size, handle}
    sub rsp, 48 + WS_AC_MAX_CHUNKS * 24 + 8
    mov r12, rdi
    add r12, 0xFFFF
    and r12, -0x10000               ; 64 KiB aligned remaining bytes
    test r12, r12
    jz .ac_fail_early
    mov r13d, esi                   ; kfd_flags
    xor r14d, r14d                  ; base_va
    xor r15d, r15d                  ; expected next_va
    mov qword [rsp + 40], 0         ; n_chunks = 0

.ac_loop:
    mov rbp, [rsp + 40]
    cmp rbp, WS_AC_MAX_CHUNKS
    jae .ac_rollback
    mov rdi, 0x40000000             ; 1 GiB chunk
    cmp r12, rdi
    cmovb rdi, r12
    mov rbx, rdi
    mov esi, r13d
    call kfd_alloc                  ; rax = va, rdx = handle
    test rax, rax
    jz .ac_rollback
    ; Record chunk before contiguity check so non-contiguous chunk is rolled back too
    imul rcx, rbp, 24
    mov [rsp + 48 + rcx + 0], rax
    mov [rsp + 48 + rcx + 8], rbx
    mov [rsp + 48 + rcx + 16], rdx
    inc qword [rsp + 40]
    test r14, r14
    jnz .ac_chk
    mov r14, rax
    mov r15, rax
    jmp .ac_next
.ac_chk:
    cmp rax, r15
    jne .ac_rollback
.ac_next:
    add r15, rbx
    sub r12, rbx
    jnz .ac_loop
    mov rax, r14
    jmp .ac_ret

.ac_rollback:
    mov rbp, [rsp + 40]
    test rbp, rbp
    jz .ac_fail_early
    lea rdi, [rsp + 32]             ; &fd_kfd
    lea rsi, [rsp + 36]             ; &gpu_id
    call kfd_get_device_info
    mov r14d, [rsp + 32]            ; fd_kfd
    test r14d, r14d
    js .ac_fail_early
.ac_rb_lp:
    dec rbp
    imul rcx, rbp, 24
    mov rbx, [rsp + 48 + rcx + 16]  ; handle
    test rbx, rbx
    jz .ac_rb_nx
    ; Unmap from GPU
    mov [rsp + 0], rbx
    lea rax, [rsp + 36]
    mov [rsp + 8], rax              ; &gpu_id
    mov dword [rsp + 16], 1
    mov dword [rsp + 20], 0
    mov edi, r14d
    mov esi, AMDKFD_IOC_UNMAP_MEMORY_FROM_GPU
    mov rdx, rsp
    mov eax, SYS_ioctl
    syscall
    ; Unmap CPU mapping if KFD_MEM_PUBLIC
    test r13d, KFD_MEM_PUBLIC
    jz .ac_rb_free
    imul rcx, rbp, 24
    mov rdi, [rsp + 48 + rcx + 0]
    mov rsi, [rsp + 48 + rcx + 8]
    mov eax, SYS_munmap
    syscall
.ac_rb_free:
    mov [rsp + 0], rbx
    mov edi, r14d
    mov esi, AMDKFD_IOC_FREE_MEMORY_OF_GPU
    mov rdx, rsp
    mov eax, SYS_ioctl
    syscall
.ac_rb_nx:
    test rbp, rbp
    jnz .ac_rb_lp

.ac_fail_early:
    xor eax, eax
.ac_ret:
    add rsp, 48 + WS_AC_MAX_CHUNKS * 24 + 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; void ws_print_banner(const WsEngine *ws [rdi])
; ============================================================================
ws_print_banner:
    mov eax, [rdi + WsEngine.mode]
    cmp eax, WS_MODE_RAM_TO_VRAM
    je .b1
    cmp eax, WS_MODE_SSD_TO_RAM_TO_VRAM
    je .b2
    cmp eax, WS_MODE_SSD_TO_UNIFIED
    je .b3
    ret
.b1:
    lea rdi, [s_b_m1]
    jmp kfd_print_str
.b2:
    lea rdi, [s_b_m2]
    jmp kfd_print_str
.b3:
    lea rdi, [s_b_m3]
    jmp kfd_print_str

; ============================================================================
; void ws_print_stats(const WsEngine *ws [rdi])
; ============================================================================
ws_print_stats:
    push rbx
    mov rbx, rdi
    lea rdi, [s_st_hdr]
    call kfd_print_str
    mov rdi, [rbx + WsEngine.stats + WsStats.vram_hits]
    call kfd_print_hex64
    lea rdi, [s_st_vm]
    call kfd_print_str
    mov rdi, [rbx + WsEngine.stats + WsStats.vram_misses]
    call kfd_print_hex64
    lea rdi, [s_st_hh]
    call kfd_print_str
    mov rdi, [rbx + WsEngine.stats + WsStats.host_hits]
    call kfd_print_hex64
    lea rdi, [s_st_hm]
    call kfd_print_str
    mov rdi, [rbx + WsEngine.stats + WsStats.host_misses]
    call kfd_print_hex64
    lea rdi, [s_st_h2d]
    call kfd_print_str
    mov rdi, [rbx + WsEngine.stats + WsStats.h2d_copies]
    call kfd_print_hex64
    lea rdi, [s_st_ssd]
    call kfd_print_str
    mov rdi, [rbx + WsEngine.stats + WsStats.ssd_reads]
    call kfd_print_hex64
    lea rdi, [s_st_nl]
    call kfd_print_str
    pop rbx
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
