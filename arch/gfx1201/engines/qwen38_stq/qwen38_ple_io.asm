; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen38_stq/qwen38_ple_io.asm
; Zero-Libc Host-Side PLE N-Gram Table (ngram_table.bin) Reader & RowCache.
;
; Implements Qwen3.8-Flash-Next (qwen4_exp) 3-gram x 8-head (= 16 heads x 160)
; PLE embedding lookup directly from disk via pread64 + host RowCache (0 GiB VRAM).
; Format: ngram_table.bin is a safetensors file containing:
;   weight : U32[R, 20]  (4-bit packed, 80 bytes/row)
;   scales : BF16[R, 5]  (gs=32, 10 bytes/row)
;   biases : BF16[R, 5]  (gs=32, 10 bytes/row)
;
; Exports (x86-64 System V ABI, zero libc):
;   q38_ple_open(tbl, pack_dir, cache_rows) -> i32 (0 ok, <0 err)
;   q38_ple_close(tbl)
;   q38_ple_set_params(tbl, mult3, vocab16, off16)
;   q38_ple_gather_f32(tbl, hist_u32, pos0, n_toks, out_f32) -> i32
; ============================================================================

bits 64
default rel

%include "qwen38_consts.inc"

%define PLE_URING_ENTRIES       256
%define PLE_WAVE_MAX            64
%define PLE_BATCH_BUF_SZ        0x20000     ; 128 KiB
%define PLE_OFF_ROW_ID          0x00000     ; u64[4096] (32 KiB)
%define PLE_OFF_OUT_PTR         0x08000     ; u64[4096] (32 KiB)
%define PLE_OFF_MISS_IDX        0x10000     ; u32[4096] (16 KiB)
%define PLE_OFF_UNIQ_ROW        0x14000     ; u64[64]   (512 B)
%define PLE_OFF_UNIQ_SLOT       0x14200     ; u64[64]   (512 B)
%define PLE_OFF_RAW_IO          0x14400     ; 64 * 128B (8 KiB)

section .rodata
s_ngram_file:       db '/ngram_table.bin',0
s_key_weight:       db '"weight"',0
s_key_scales:       db '"scales"',0
s_key_biases:       db '"biases"',0
s_key_data_off:     db '"data_offsets"',0
s_key_shape:        db '"shape"',0

section .text
global q38_ple_open
global q38_ple_close
global q38_ple_set_params
global q38_ple_gather_f32

; ============================================================================
; Internal: ple_find_substr(hay [rdi], hlen [rsi], needle [rdx], nlen [rcx]) -> rax (ptr or 0)
; ============================================================================
ple_find_substr:
    cmp rsi, rcx
    jb .not_found
    sub rsi, rcx
    xor r8d, r8d
.outer:
    xor r9d, r9d
.inner:
    cmp r9, rcx
    je .found
    mov al, [rdi + r8]
    add r8, r9
    mov al, [rdi + r8]
    sub r8, r9
    cmp al, [rdx + r9]
    jne .next
    inc r9
    jmp .inner
.next:
    inc r8
    cmp r8, rsi
    jbe .outer
.not_found:
    xor eax, eax
    ret
.found:
    lea rax, [rdi + r8]
    ret

; ============================================================================
; Internal: ple_parse_u64(p [rdi], end [rsi], out_next [rdx]) -> rax
; ============================================================================
ple_parse_u64:
    xor eax, eax
.skip:
    cmp rdi, rsi
    jae .done
    movzx ecx, byte [rdi]
    cmp cl, '0'
    jb .adv
    cmp cl, '9'
    jbe .digits
.adv:
    inc rdi
    jmp .skip
.digits:
    cmp rdi, rsi
    jae .done
    movzx ecx, byte [rdi]
    sub ecx, '0'
    cmp ecx, 9
    ja .done
    imul rax, rax, 10
    add rax, rcx
    inc rdi
    jmp .digits
.done:
    test rdx, rdx
    jz .ret
    mov [rdx], rdi
.ret:
    ret

; ============================================================================
; Internal: ple_find_tensor_off(hdr [rdi], hlen [rsi], key [rdx], klen [rcx], out_rows [r8]) -> rax (rel off or -1)
; ============================================================================
ple_find_tensor_off:
    push rbx
    push r12
    push r13
    push r14
    mov r12, rdi
    lea r13, [rdi + rsi]
    mov r14, r8

    call ple_find_substr
    test rax, rax
    jz .fail
    mov rbx, rax

    ; Optional: parse first dim of "shape":[rows,...]
    test r14, r14
    jz .skip_shape
    mov rdi, rbx
    mov rsi, r13
    sub rsi, rbx
    lea rdx, [s_key_shape]
    mov ecx, 7
    call ple_find_substr
    test rax, rax
    jz .skip_shape
    lea rdi, [rax + 7]
    mov rsi, r13
    xor edx, edx
    call ple_parse_u64
    mov [r14], rax
.skip_shape:
    ; Find "data_offsets":[off0,off1]
    mov rdi, rbx
    mov rsi, r13
    sub rsi, rbx
    lea rdx, [s_key_data_off]
    mov ecx, 14
    call ple_find_substr
    test rax, rax
    jz .fail
    lea rdi, [rax + 14]
    mov rsi, r13
    xor edx, edx
    call ple_parse_u64
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.fail:
    mov rax, -1
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: ple_pread_exact(fd [edi], buf [rsi], len [rdx], off [rcx]) -> i32
; ============================================================================
ple_pread_exact:
    push rbx
    push r12
    push r13
    push r14
    mov ebx, edi
    mov r12, rsi
    mov r13, rdx
    mov r14, rcx
.lp:
    test r13, r13
    jz .ok
    mov eax, Q38_SYS_pread64
    mov edi, ebx
    mov rsi, r12
    mov rdx, r13
    mov r10, r14
    syscall
    cmp rax, 0
    jg .adv
    je .err
    cmp rax, -Q38_EINTR
    je .lp
.err:
    mov eax, Q38_ERR_READ
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.adv:
    add r12, rax
    add r14, rax
    sub r13, rax
    jmp .lp
.ok:
    xor eax, eax
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; q38_ple_set_params(tbl [rdi], mult3 [rsi], vocab16 [rdx], off16 [rcx])
; ============================================================================
q38_ple_set_params:
    mov rax, [rsi + 0]
    mov [rdi + Q38PleTable.multipliers + 0], rax
    mov rax, [rsi + 8]
    mov [rdi + Q38PleTable.multipliers + 8], rax
    mov rax, [rsi + 16]
    mov [rdi + Q38PleTable.multipliers + 16], rax
    xor r8d, r8d
.cp_lp:
    mov rax, [rdx + r8*8]
    mov [rdi + Q38PleTable.vocab + r8*8], rax
    mov rax, [rcx + r8*8]
    mov [rdi + Q38PleTable.offsets + r8*8], rax
    inc r8d
    cmp r8d, 16
    jb .cp_lp
    ret

; ============================================================================
; q38_ple_open(tbl [rdi], pack_dir [rsi], cache_rows [edx]) -> i32 (0 ok, <0 err)
; ============================================================================
q38_ple_open:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 4648                   ; [rsp+0]=path(512), [rsp+512]=hdr_len(8), [rsp+520]=hdr_buf(4096)

    mov rbx, rdi                    ; tbl
    mov r12, rsi                    ; pack_dir
    mov r13d, edx                   ; cache_rows

    ; Zero tbl
    mov rdi, rbx
    xor eax, eax
    mov ecx, Q38PleTable_size
    rep stosb
    mov dword [rbx + Q38PleTable.fd], -1
    mov dword [rbx + Q38PleTable.uring_fd], -1
    mov dword [rbx + Q38PleTable.eos_id], Q38_BOS_ID

    ; Build "<pack_dir>/ngram_table.bin"
    lea rdi, [rsp]
    mov rsi, r12
    xor ecx, ecx
.cp_dir:
    mov al, [rsi + rcx]
    test al, al
    jz .cp_suf
    cmp ecx, 480
    jae .err_open
    mov [rdi + rcx], al
    inc ecx
    jmp .cp_dir
.cp_suf:
    lea rsi, [s_ngram_file]
    xor edx, edx
.cp_s2:
    mov al, [rsi + rdx]
    mov [rdi + rcx], al
    inc ecx
    inc edx
    test al, al
    jnz .cp_s2

    ; Open ngram_table.bin
    mov eax, Q38_SYS_open
    lea rdi, [rsp]
    xor esi, esi                    ; O_RDONLY
    xor edx, edx
    syscall
    test rax, rax
    js .err_open
    mov [rbx + Q38PleTable.fd], eax
    mov r14d, eax

    ; Read 8-byte safetensors header length
    mov edi, r14d
    lea rsi, [rsp + 512]
    mov edx, 8
    xor ecx, ecx
    call ple_pread_exact
    test eax, eax
    js .fail_close

    mov r15, [rsp + 512]            ; hdr_len
    cmp r15, 16
    jb .fail_parse
    cmp r15, 4095
    ja .fail_parse

    ; Read JSON header
    mov edi, r14d
    lea rsi, [rsp + 520]
    mov rdx, r15
    mov ecx, 8
    call ple_pread_exact
    test eax, eax
    js .fail_close
    mov byte [rsp + 520 + r15], 0

    lea rbp, [r15 + 8]              ; data_base = 8 + hdr_len

    ; Locate "weight", "scales", "biases"
    lea rdi, [rsp + 520]
    mov rsi, r15
    lea rdx, [s_key_weight]
    mov ecx, 8
    lea r8, [rbx + Q38PleTable.rows]
    call ple_find_tensor_off
    test rax, rax
    js .fail_parse
    add rax, rbp
    mov [rbx + Q38PleTable.w_off], rax

    lea rdi, [rsp + 520]
    mov rsi, r15
    lea rdx, [s_key_scales]
    mov ecx, 8
    xor r8d, r8d
    call ple_find_tensor_off
    test rax, rax
    js .fail_parse
    add rax, rbp
    mov [rbx + Q38PleTable.s_off], rax

    lea rdi, [rsp + 520]
    mov rsi, r15
    lea rdx, [s_key_biases]
    mov ecx, 8
    xor r8d, r8d
    call ple_find_tensor_off
    test rax, rax
    js .fail_parse
    add rax, rbp
    mov [rbx + Q38PleTable.b_off], rax

    ; Allocate direct-mapped host RowCache (power of 2, default 65536 rows = 40.5 MiB)
    test r13d, r13d
    jnz .cap_ok
    mov r13d, 65536
.cap_ok:
    ; Round down to power of 2
    mov eax, 1
.pow2_lp:
    mov ecx, eax
    shl ecx, 1
    jz .pow2_done
    cmp ecx, r13d
    ja .pow2_done
    mov eax, ecx
    jmp .pow2_lp
.pow2_done:
    mov r13d, eax
    dec eax
    mov [rbx + Q38PleTable.cache_mask], rax

    ; Total cache mmap: keys u64[cap] + vals f32[cap * 160] = cap * (8 + 640) = cap * 648
    mov rax, r13
    imul rax, rax, 648
    add rax, 4095
    and rax, ~4095
    mov [rbx + Q38PleTable.cache_bytes], rax

    mov rsi, rax
    xor edi, edi
    mov edx, Q38_PROT_READ | Q38_PROT_WRITE
    mov r10d, Q38_MAP_PRIVATE | Q38_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, Q38_SYS_mmap
    syscall
    cmp rax, -4095
    jae .fail_close

    mov [rbx + Q38PleTable.cache_keys], rax
    mov rdx, r13
    shl rdx, 3
    add rdx, rax
    mov [rbx + Q38PleTable.cache_vals], rdx

    ; Fill keys with 0xFFFFFFFFFFFFFFFF (empty sentinel)
    mov rdi, rax
    mov rax, -1
    mov rcx, r13
    rep stosq

    ; Allocate 128 KiB host batch buffer for batched io_uring PLE reads
    xor edi, edi
    mov rsi, PLE_BATCH_BUF_SZ
    mov edx, Q38_PROT_READ | Q38_PROT_WRITE
    mov r10d, Q38_MAP_PRIVATE | Q38_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, Q38_SYS_mmap
    syscall
    cmp rax, -4095
    jae .fail_close
    mov [rbx + Q38PleTable.batch_buf], rax
    mov qword [rbx + Q38PleTable.batch_buf_sz], PLE_BATCH_BUF_SZ

    ; Initialize io_uring (256 entries, best-effort with pread64 fallback)
    mov rdi, rbx
    call ple_uring_init

    mov dword [rbx + Q38PleTable.present], 1
    xor eax, eax
    jmp .ret

.fail_parse:
    mov eax, Q38_ERR_PARSE
    jmp .do_close
.fail_close:
    mov eax, Q38_ERR_READ
.do_close:
    push rax
    mov edi, [rbx + Q38PleTable.fd]
    mov eax, Q38_SYS_close
    syscall
    mov dword [rbx + Q38PleTable.fd], -1
    pop rax
    jmp .ret
.err_open:
    mov eax, Q38_ERR_OPEN
.ret:
    add rsp, 4648
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; Internal: ple_uring_init(tbl [rdi]) - sets up 256-entry io_uring (best effort)
; ============================================================================
ple_uring_init:
    push rbx
    push r12
    push r13
    sub rsp, 128                    ; struct io_uring_params (120 bytes)
    mov rbx, rdi
    mov dword [rbx + Q38PleTable.uring_fd], -1

    ; Zero io_uring_params
    mov rdi, rsp
    xor eax, eax
    mov ecx, 16
    rep stosq

    mov eax, WS_SYS_io_uring_setup
    mov edi, PLE_URING_ENTRIES
    mov rsi, rsp
    syscall
    test rax, rax
    js .fail
    mov r12d, eax
    mov [rbx + Q38PleTable.uring_fd], r12d

    ; sring_sz = sq_off.array + sq_entries * 4
    mov eax, [rsp + 0x40]
    mov ecx, [rsp + 0x00]
    shl rcx, 2
    add rax, rcx
    mov r13, rax

    ; cring_sz = cq_off.cqes + cq_entries * 16
    mov eax, [rsp + 0x64]
    mov ecx, [rsp + 0x04]
    shl rcx, 4
    add rax, rcx
    test dword [rsp + 0x14], 1      ; IORING_FEAT_SINGLE_MMAP
    jz .dual_sz
    cmp rax, r13
    cmova r13, rax
.dual_sz:
    mov [rbx + Q38PleTable.uring_sq_ring_sz], r13

    mov eax, WS_SYS_mmap
    xor edi, edi
    mov rsi, r13
    mov edx, WS_PROT_READ | WS_PROT_WRITE
    mov r10d, WS_MAP_SHARED | WS_MAP_POPULATE
    mov r8d, r12d
    mov r9, IORING_OFF_SQ_RING
    syscall
    cmp rax, -4095
    jae .fail_close
    mov [rbx + Q38PleTable.uring_sq_ring], rax
    mov rcx, rax

    mov eax, [rsp + 0x28]
    lea rdx, [rcx + rax]
    mov [rbx + Q38PleTable.uring_sq_head], rdx
    mov eax, [rsp + 0x2C]
    lea rdx, [rcx + rax]
    mov [rbx + Q38PleTable.uring_sq_tail], rdx
    mov eax, [rsp + 0x30]
    mov edx, [rcx + rax]
    mov [rbx + Q38PleTable.uring_sq_mask], edx
    mov eax, [rsp + 0x40]
    lea rdx, [rcx + rax]
    mov [rbx + Q38PleTable.uring_sq_array], rdx

    test dword [rsp + 0x14], 1
    jnz .cq_shared
    mov eax, [rsp + 0x64]
    mov r8d, [rsp + 0x04]
    shl r8, 4
    add rax, r8
    mov [rbx + Q38PleTable.uring_cq_ring_sz], rax
    mov rsi, rax
    mov eax, WS_SYS_mmap
    xor edi, edi
    mov edx, WS_PROT_READ | WS_PROT_WRITE
    mov r10d, WS_MAP_SHARED | WS_MAP_POPULATE
    mov r8d, r12d
    mov r9, IORING_OFF_CQ_RING
    syscall
    cmp rax, -4095
    jae .fail_close
    mov [rbx + Q38PleTable.uring_cq_ring], rax
    mov rcx, rax
    jmp .cq_ptrs
.cq_shared:
    mov qword [rbx + Q38PleTable.uring_cq_ring], 0
    mov qword [rbx + Q38PleTable.uring_cq_ring_sz], 0
    mov rcx, [rbx + Q38PleTable.uring_sq_ring]

.cq_ptrs:
    mov eax, [rsp + 0x50]
    lea rdx, [rcx + rax]
    mov [rbx + Q38PleTable.uring_cq_head], rdx
    mov eax, [rsp + 0x54]
    lea rdx, [rcx + rax]
    mov [rbx + Q38PleTable.uring_cq_tail], rdx
    mov eax, [rsp + 0x58]
    mov edx, [rcx + rax]
    mov [rbx + Q38PleTable.uring_cq_mask], edx
    mov eax, [rsp + 0x64]
    lea rdx, [rcx + rax]
    mov [rbx + Q38PleTable.uring_cqes], rdx

    mov esi, [rsp + 0x00]
    shl rsi, 6
    mov [rbx + Q38PleTable.uring_sqes_sz], rsi
    mov eax, WS_SYS_mmap
    xor edi, edi
    mov edx, WS_PROT_READ | WS_PROT_WRITE
    mov r10d, WS_MAP_SHARED | WS_MAP_POPULATE
    mov r8d, r12d
    mov r9, IORING_OFF_SQES
    syscall
    cmp rax, -4095
    jae .fail_close
    mov [rbx + Q38PleTable.uring_sqes], rax
    jmp .done

.fail_close:
    mov rdi, rbx
    call ple_uring_fini
.fail:
    mov dword [rbx + Q38PleTable.uring_fd], -1
.done:
    add rsp, 128
    pop r13
    pop r12
    pop rbx
    ret

ple_uring_fini:
    push rbx
    mov rbx, rdi
    mov rdi, [rbx + Q38PleTable.uring_sqes]
    test rdi, rdi
    jz .no_sqes
    mov rsi, [rbx + Q38PleTable.uring_sqes_sz]
    mov eax, Q38_SYS_munmap
    syscall
    mov qword [rbx + Q38PleTable.uring_sqes], 0
.no_sqes:
    mov rdi, [rbx + Q38PleTable.uring_cq_ring]
    test rdi, rdi
    jz .no_cq
    mov rsi, [rbx + Q38PleTable.uring_cq_ring_sz]
    mov eax, Q38_SYS_munmap
    syscall
    mov qword [rbx + Q38PleTable.uring_cq_ring], 0
.no_cq:
    mov rdi, [rbx + Q38PleTable.uring_sq_ring]
    test rdi, rdi
    jz .no_sq
    mov rsi, [rbx + Q38PleTable.uring_sq_ring_sz]
    mov eax, Q38_SYS_munmap
    syscall
    mov qword [rbx + Q38PleTable.uring_sq_ring], 0
.no_sq:
    mov edi, [rbx + Q38PleTable.uring_fd]
    test edi, edi
    js .done
    mov eax, Q38_SYS_close
    syscall
    mov dword [rbx + Q38PleTable.uring_fd], -1
.done:
    pop rbx
    ret

; ============================================================================
; q38_ple_close(tbl [rdi])
; ============================================================================
q38_ple_close:
    push rbx
    mov rbx, rdi
    call ple_uring_fini
    mov rdi, [rbx + Q38PleTable.batch_buf]
    test rdi, rdi
    jz .no_bb
    mov rsi, [rbx + Q38PleTable.batch_buf_sz]
    mov eax, Q38_SYS_munmap
    syscall
    mov qword [rbx + Q38PleTable.batch_buf], 0
.no_bb:
    mov eax, [rbx + Q38PleTable.fd]
    test eax, eax
    js .no_fd
    mov edi, eax
    mov eax, Q38_SYS_close
    syscall
    mov dword [rbx + Q38PleTable.fd], -1
.no_fd:
    mov rdi, [rbx + Q38PleTable.cache_keys]
    test rdi, rdi
    jz .done
    mov rsi, [rbx + Q38PleTable.cache_bytes]
    mov eax, Q38_SYS_munmap
    syscall
    mov qword [rbx + Q38PleTable.cache_keys], 0
    mov qword [rbx + Q38PleTable.cache_vals], 0
.done:
    mov dword [rbx + Q38PleTable.present], 0
    pop rbx
    ret

; ============================================================================
; Internal: ple_dequant_raw(raw_128 [rdi], dst_f32 [rsi])
; Dequantizes 5 groups x 32 elems (4-bit affine) from raw_128 (+0 w80, +80 sc10, +96 bi10)
; into dst_f32[160].
; ============================================================================
ple_dequant_raw:
    xor r8d, r8d                    ; g = 0..4
.grp_lp:
    movzx eax, word [rdi + 80 + r8*2]
    shl eax, 16
    movd xmm0, eax
    movzx eax, word [rdi + 96 + r8*2]
    shl eax, 16
    movd xmm1, eax

    mov r9, r8
    shl r9, 4
    add r9, rdi
    mov r10, r8
    shl r10, 5
    xor ecx, ecx
.byte_lp:
    movzx eax, byte [r9 + rcx]
    mov edx, eax
    and eax, 0x0F
    shr edx, 4
    cvtsi2ss xmm2, eax
    mulss xmm2, xmm0
    addss xmm2, xmm1
    movss [rsi + r10*4], xmm2
    cvtsi2ss xmm3, edx
    mulss xmm3, xmm0
    addss xmm3, xmm1
    movss [rsi + r10*4 + 4], xmm3
    add r10, 2
    inc ecx
    cmp ecx, 16
    jb .byte_lp

    inc r8d
    cmp r8d, 5
    jb .grp_lp
    ret

; ============================================================================
; Internal: ple_uring_push_read(tbl [rdi], buf [rsi], len [edx], off [rcx], udata [r8])
; Enqueues one IORING_OP_READ SQE into tbl's io_uring submission queue.
; ============================================================================
ple_uring_push_read:
    mov r9, [rdi + Q38PleTable.uring_sq_tail]
    mov eax, [r9]
    mov r10d, eax
    and r10d, [rdi + Q38PleTable.uring_sq_mask]
    mov r11, [rdi + Q38PleTable.uring_sq_array]
    mov [r11 + r10*4], r10d
    mov r11, r10
    shl r11, 6
    add r11, [rdi + Q38PleTable.uring_sqes]
    ; Zero 64-byte SQE
    mov qword [r11 + 0x00], 0
    mov qword [r11 + 0x08], 0
    mov qword [r11 + 0x10], 0
    mov qword [r11 + 0x18], 0
    mov qword [r11 + 0x20], 0
    mov qword [r11 + 0x28], 0
    mov qword [r11 + 0x30], 0
    mov qword [r11 + 0x38], 0
    ; Fill IORING_OP_READ
    mov byte [r11 + 0x00], IORING_OP_READ
    mov r10d, [rdi + Q38PleTable.fd]
    mov [r11 + 0x04], r10d
    mov [r11 + 0x08], rcx           ; off
    mov [r11 + 0x10], rsi           ; addr
    mov [r11 + 0x18], edx           ; len
    mov [r11 + 0x20], r8            ; user_data
    sfence
    inc eax
    mov [r9], eax
    ret

; ============================================================================
; Internal: ple_flush_wave(tbl [rdi], n_wave [esi], wave_start [edx], wave_end [ecx]) -> i32
; Submits 3 * n_wave reads via io_uring (or pread64 fallback), dequantizes each
; unique row into RowCache, and copies to every matching miss in [wave_start..wave_end).
; ============================================================================
ple_flush_wave:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32
    ; [rsp+0]=n_wave, [rsp+4]=wave_start, [rsp+8]=wave_end
    mov rbx, rdi                    ; tbl
    mov [rsp + 0], esi
    mov [rsp + 4], edx
    mov [rsp + 8], ecx
    mov r12, [rbx + Q38PleTable.batch_buf]

    cmp dword [rbx + Q38PleTable.uring_fd], 0
    jl .fallback_pread

    ; Enqueue 3 * n_wave IORING_OP_READ SQEs (udata = (k << 2) | seg)
    xor r13d, r13d                  ; k = 0..n_wave-1
.sq_lp:
    cmp r13d, [rsp + 0]
    jae .sq_submit
    mov r14, [r12 + PLE_OFF_UNIQ_ROW + r13*8] ; row_id
    mov r15, r13
    shl r15, 7
    lea r15, [r12 + PLE_OFF_RAW_IO + r15]     ; raw_128[k]

    ; seg 0: weight (80B)
    mov rdi, rbx
    mov rsi, r15
    mov edx, 80
    imul rcx, r14, 80
    add rcx, [rbx + Q38PleTable.w_off]
    mov r8, r13
    shl r8, 2
    call ple_uring_push_read

    ; seg 1: scales (10B)
    mov rdi, rbx
    lea rsi, [r15 + 80]
    mov edx, 10
    imul rcx, r14, 10
    add rcx, [rbx + Q38PleTable.s_off]
    mov r8, r13
    shl r8, 2
    or r8, 1
    call ple_uring_push_read

    ; seg 2: biases (10B)
    mov rdi, rbx
    lea rsi, [r15 + 96]
    mov edx, 10
    imul rcx, r14, 10
    add rcx, [rbx + Q38PleTable.b_off]
    mov r8, r13
    shl r8, 2
    or r8, 2
    call ple_uring_push_read

    inc r13d
    jmp .sq_lp

.sq_submit:
    mov r13d, [rsp + 0]
    imul r13d, r13d, 3              ; total_sqes = 3 * n_wave
    mov r14d, r13d                  ; to_submit
    xor r15d, r15d                  ; reaped = 0
.enter_lp:
    mov edx, r13d
    sub edx, r15d                   ; min_complete = remaining
    jz .dequant_all
    mov eax, WS_SYS_io_uring_enter
    mov edi, [rbx + Q38PleTable.uring_fd]
    mov esi, r14d                   ; to_submit (only non-zero on first call)
    mov r10d, IORING_ENTER_GETEVENTS
    xor r8d, r8d
    xor r9d, r9d
    syscall
    cmp rax, -Q38_EINTR
    je .enter_lp
    test rax, rax
    js .fallback_pread
    xor r14d, r14d                  ; submitted

    ; Drain available CQEs
    mov r8, [rbx + Q38PleTable.uring_cq_head]
    mov r9, [rbx + Q38PleTable.uring_cq_tail]
    mov ecx, [r8]
    mov edx, [r9]
    lfence
.cqe_lp:
    cmp ecx, edx
    je .cqe_done
    mov eax, ecx
    and eax, [rbx + Q38PleTable.uring_cq_mask]
    shl rax, 4
    add rax, [rbx + Q38PleTable.uring_cqes]
    mov r10, [rax + 0x00]           ; udata = (k << 2) | seg
    mov r11d, [rax + 0x08]          ; res
    ; Expected length: seg==0 -> 80, else 10
    mov esi, 10
    test r10d, 3
    jnz .exp_ok
    mov esi, 80
.exp_ok:
    cmp r11d, esi
    je .cqe_nx
    ; Short read or error: finish this segment synchronously with ple_pread_exact
    push rcx
    push rdx
    push r8
    push r9
    mov r11, r10
    shr r11, 2                      ; k
    mov rbp, [r12 + PLE_OFF_UNIQ_ROW + r11*8]
    shl r11, 7
    lea r11, [r12 + PLE_OFF_RAW_IO + r11]
    and r10d, 3                     ; seg
    cmp r10d, 0
    je .fix_s0
    cmp r10d, 1
    je .fix_s1
    ; seg 2
    lea rsi, [r11 + 96]
    mov edx, 10
    imul rcx, rbp, 10
    add rcx, [rbx + Q38PleTable.b_off]
    jmp .do_fix
.fix_s1:
    lea rsi, [r11 + 80]
    mov edx, 10
    imul rcx, rbp, 10
    add rcx, [rbx + Q38PleTable.s_off]
    jmp .do_fix
.fix_s0:
    mov rsi, r11
    mov edx, 80
    imul rcx, rbp, 80
    add rcx, [rbx + Q38PleTable.w_off]
.do_fix:
    mov edi, [rbx + Q38PleTable.fd]
    call ple_pread_exact
    pop r9
    pop r8
    pop rdx
    pop rcx
    test eax, eax
    js .ret
.cqe_nx:
    inc ecx
    inc r15d
    jmp .cqe_lp
.cqe_done:
    sfence
    mov [r8], ecx
    jmp .enter_lp

.fallback_pread:
    xor r13d, r13d
.fb_lp:
    cmp r13d, [rsp + 0]
    jae .dequant_all
    mov r14, [r12 + PLE_OFF_UNIQ_ROW + r13*8]
    mov r15, r13
    shl r15, 7
    lea r15, [r12 + PLE_OFF_RAW_IO + r15]
    mov edi, [rbx + Q38PleTable.fd]
    mov rsi, r15
    mov edx, 80
    imul rcx, r14, 80
    add rcx, [rbx + Q38PleTable.w_off]
    call ple_pread_exact
    test eax, eax
    js .ret
    mov edi, [rbx + Q38PleTable.fd]
    lea rsi, [r15 + 80]
    mov edx, 10
    imul rcx, r14, 10
    add rcx, [rbx + Q38PleTable.s_off]
    call ple_pread_exact
    test eax, eax
    js .ret
    mov edi, [rbx + Q38PleTable.fd]
    lea rsi, [r15 + 96]
    mov edx, 10
    imul rcx, r14, 10
    add rcx, [rbx + Q38PleTable.b_off]
    call ple_pread_exact
    test eax, eax
    js .ret
    inc r13d
    jmp .fb_lp

.dequant_all:
    ; Dequantize each unique row k -> RowCache slot, then scatter to all matching misses in [wave_start..wave_end)
    xor r13d, r13d                  ; k = 0..n_wave-1
.dq_lp:
    cmp r13d, [rsp + 0]
    jae .ok
    mov r14, [r12 + PLE_OFF_UNIQ_ROW + r13*8]  ; row_id
    mov r15, [r12 + PLE_OFF_UNIQ_SLOT + r13*8] ; slot
    imul rbp, r15, 640
    add rbp, [rbx + Q38PleTable.cache_vals]    ; cache_val_ptr

    mov rdi, r13
    shl rdi, 7
    lea rdi, [r12 + PLE_OFF_RAW_IO + rdi]
    mov rsi, rbp
    call ple_dequant_raw

    ; Commit cache key
    mov rax, [rbx + Q38PleTable.cache_keys]
    mov [rax + r15*8], r14

    ; Copy cache_val_ptr -> every matching miss in [wave_start..wave_end)
    mov r8d, [rsp + 4]              ; j = wave_start
    mov r9d, [rsp + 8]              ; wave_end
.sc_lp:
    cmp r8d, r9d
    jae .dq_nx
    mov eax, [r12 + PLE_OFF_MISS_IDX + r8*4]
    cmp [r12 + PLE_OFF_ROW_ID + rax*8], r14
    jne .sc_nx
    mov rdi, [r12 + PLE_OFF_OUT_PTR + rax*8]
    mov rsi, rbp
    mov ecx, 80
    rep movsq
.sc_nx:
    inc r8d
    jmp .sc_lp
.dq_nx:
    inc r13d
    jmp .dq_lp

.ok:
    xor eax, eax
.ret:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; q38_ple_gather_f32(tbl [rdi], hist_u32 [rsi], pos0 [edx], n_toks [ecx], out_f32 [r8]) -> i32
; Computes exact Qwen3.8 3-gram x 8-head (= 16 heads) hashed row IDs for positions
; pos0 .. pos0 + n_toks - 1, serves RowCache hits immediately, and batches all
; misses into QD=192 io_uring waves (up to 64 unique rows x 3 reads per enter).
; ============================================================================
q38_ple_gather_f32:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48
    ; Locals:
    ;   [rsp+0]  qword out_f32
    ;   [rsp+8]  dword pos0
    ;   [rsp+12] dword n_toks
    ;   [rsp+16] qword last_eos (signed i64, init -1)
    ;   [rsp+24] qword t_end
    ;   [rsp+32] dword n_req
    ;   [rsp+36] dword n_miss
    mov rbx, rdi                    ; tbl
    mov r12, rsi                    ; hist_u32
    mov [rsp + 0], r8
    mov [rsp + 8], edx
    mov [rsp + 12], ecx
    mov qword [rsp + 16], -1
    mov eax, edx
    add eax, ecx
    mov [rsp + 24], rax             ; t_end = pos0 + n_toks
    mov dword [rsp + 32], 0         ; n_req = 0
    mov dword [rsp + 36], 0         ; n_miss = 0

    ; Scan t = 0 .. pos0-1 to track last_eos accurately
    xor r13d, r13d                  ; t = 0
    mov r14d, [rbx + Q38PleTable.eos_id]
.scan_pre:
    cmp r13d, [rsp + 8]
    jae .tok_loop
    mov eax, [r12 + r13*4]
    cmp eax, r14d
    jne .scan_nx
    mov [rsp + 16], r13
.scan_nx:
    inc r13
    jmp .scan_pre

    ; Pass 1: compute all 16 * n_toks (row_id, out_ptr), serve RowCache hits, queue misses
.tok_loop:
    cmp r13, [rsp + 24]
    jae .process_misses

    mov r15, r13
    sub r15, [rsp + 16]
    dec r15                         ; seg_pos

    mov eax, [r12 + r13*4]
    imul rax, [rbx + Q38PleTable.multipliers + 0]
    mov rbp, rax

    ; n = 2: heads 0..7
    mov eax, r14d
    cmp r15, 1
    jl .use_s1
    test r13, r13
    jz .use_s1
    mov eax, [r12 + r13*4 - 4]
.use_s1:
    imul rax, [rbx + Q38PleTable.multipliers + 8]
    xor rbp, rax

    mov r8d, 0                      ; h = 0..7
.h2_lp:
    mov rax, rbp
    mov rcx, [rbx + Q38PleTable.vocab + r8*8]
    cqo
    idiv rcx
    test rdx, rdx
    jns .h2_pos
    add rdx, rcx
.h2_pos:
    add rdx, [rbx + Q38PleTable.offsets + r8*8] ; row_id
    mov r9, r13
    mov eax, [rsp + 8]
    sub r9, rax
    imul r9, r9, 10240
    imul r10, r8, 640
    add r9, r10
    add r9, [rsp + 0]               ; out_ptr

    ; Probe RowCache
    mov rax, 0x9E3779B97F4A7C15
    imul rax, rdx
    shr rax, 32
    and rax, [rbx + Q38PleTable.cache_mask]
    mov r10, [rbx + Q38PleTable.cache_keys]
    cmp [r10 + rax*8], rdx
    jne .h2_miss
    inc qword [rbx + Q38PleTable.hits]
    imul rsi, rax, 640
    add rsi, [rbx + Q38PleTable.cache_vals]
    mov rdi, r9
    mov ecx, 80
    rep movsq
    jmp .h2_nx
.h2_miss:
    mov r10, [rbx + Q38PleTable.batch_buf]
    mov r11d, [rsp + 32]            ; req_i
    mov [r10 + PLE_OFF_ROW_ID + r11*8], rdx
    mov [r10 + PLE_OFF_OUT_PTR + r11*8], r9
    mov eax, [rsp + 36]             ; miss_i
    mov [r10 + PLE_OFF_MISS_IDX + rax*4], r11d
    inc dword [rsp + 32]
    inc dword [rsp + 36]
.h2_nx:
    inc r8d
    cmp r8d, 8
    jb .h2_lp

    ; n = 3: heads 8..15
    mov eax, r14d
    cmp r15, 2
    jl .use_s2
    cmp r13, 2
    jb .use_s2
    mov eax, [r12 + r13*4 - 8]
.use_s2:
    imul rax, [rbx + Q38PleTable.multipliers + 16]
    xor rbp, rax

    mov r8d, 8                      ; h = 8..15
.h3_lp:
    mov rax, rbp
    mov rcx, [rbx + Q38PleTable.vocab + r8*8]
    cqo
    idiv rcx
    test rdx, rdx
    jns .h3_pos
    add rdx, rcx
.h3_pos:
    add rdx, [rbx + Q38PleTable.offsets + r8*8]
    mov r9, r13
    mov eax, [rsp + 8]
    sub r9, rax
    imul r9, r9, 10240
    imul r10, r8, 640
    add r9, r10
    add r9, [rsp + 0]

    mov rax, 0x9E3779B97F4A7C15
    imul rax, rdx
    shr rax, 32
    and rax, [rbx + Q38PleTable.cache_mask]
    mov r10, [rbx + Q38PleTable.cache_keys]
    cmp [r10 + rax*8], rdx
    jne .h3_miss
    inc qword [rbx + Q38PleTable.hits]
    imul rsi, rax, 640
    add rsi, [rbx + Q38PleTable.cache_vals]
    mov rdi, r9
    mov ecx, 80
    rep movsq
    jmp .h3_nx
.h3_miss:
    mov r10, [rbx + Q38PleTable.batch_buf]
    mov r11d, [rsp + 32]
    mov [r10 + PLE_OFF_ROW_ID + r11*8], rdx
    mov [r10 + PLE_OFF_OUT_PTR + r11*8], r9
    mov eax, [rsp + 36]
    mov [r10 + PLE_OFF_MISS_IDX + rax*4], r11d
    inc dword [rsp + 32]
    inc dword [rsp + 36]
.h3_nx:
    inc r8d
    cmp r8d, 16
    jb .h3_lp

    mov eax, [r12 + r13*4]
    cmp eax, r14d
    jne .tok_nx
    mov [rsp + 16], r13
.tok_nx:
    inc r13
    jmp .tok_loop

    ; Pass 2: drain misses in deduplicated waves of up to PLE_WAVE_MAX (64) unique rows
.process_misses:
    mov r12, [rbx + Q38PleTable.batch_buf]
    xor r13d, r13d                  ; wave_start = 0
    mov r14d, [rsp + 36]            ; n_miss
.wave_outer:
    cmp r13d, r14d
    jae .ok
    mov r15d, r13d                  ; pos = wave_start
    xor ebp, ebp                    ; n_wave = 0
.wave_collect:
    cmp r15d, r14d
    jae .wave_do_flush
    mov eax, [r12 + PLE_OFF_MISS_IDX + r15*4]
    mov rdx, [r12 + PLE_OFF_ROW_ID + rax*8] ; row_id
    ; Re-check RowCache (may have been populated by an earlier wave.)
    mov r8, 0x9E3779B97F4A7C15
    imul r8, rdx
    shr r8, 32
    and r8, [rbx + Q38PleTable.cache_mask]
    mov r9, [rbx + Q38PleTable.cache_keys]
    cmp [r9 + r8*8], rdx
    jne .chk_dup
    ; Hit from earlier wave -> copy immediately and mark skipped (row_id = -1)
    inc qword [rbx + Q38PleTable.hits]
    mov rdi, [r12 + PLE_OFF_OUT_PTR + rax*8]
    imul rsi, r8, 640
    add rsi, [rbx + Q38PleTable.cache_vals]
    mov ecx, 80
    rep movsq
    mov qword [r12 + PLE_OFF_ROW_ID + rax*8], -1
    inc r15d
    jmp .wave_collect

.chk_dup:
    ; Check if row_id already in uniq_row[0..n_wave-1]
    xor ecx, ecx
.dup_lp:
    cmp ecx, ebp
    jae .add_uniq
    cmp [r12 + PLE_OFF_UNIQ_ROW + rcx*8], rdx
    je .dup_found
    inc ecx
    jmp .dup_lp
.dup_found:
    inc r15d
    jmp .wave_collect

.add_uniq:
    cmp ebp, PLE_WAVE_MAX
    jae .wave_do_flush
    mov [r12 + PLE_OFF_UNIQ_ROW + rbp*8], rdx
    mov [r12 + PLE_OFF_UNIQ_SLOT + rbp*8], r8
    inc ebp
    inc qword [rbx + Q38PleTable.misses]
    inc r15d
    jmp .wave_collect

.wave_do_flush:
    test ebp, ebp
    jz .wave_adv
    mov rdi, rbx
    mov esi, ebp                    ; n_wave
    mov edx, r13d                   ; wave_start
    mov ecx, r15d                   ; wave_end
    call ple_flush_wave
    test eax, eax
    js .ret
.wave_adv:
    mov r13d, r15d
    jmp .wave_outer

.ok:
    xor eax, eax
.ret:
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
