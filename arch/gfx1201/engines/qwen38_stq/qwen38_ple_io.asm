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
; q38_ple_close(tbl [rdi])
; ============================================================================
q38_ple_close:
    push rbx
    mov rbx, rdi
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
; Internal: ple_load_dequant_row(tbl [rdi], row_id [rsi], dst_f32 [rdx]) -> i32
; Fetches 160-dim row (RowCache hit or 3 preads + 4-bit gs=32 affine dequant).
; ============================================================================
ple_load_dequant_row:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 128                    ; [rsp+0]=w_buf(80), [rsp+80]=sc_buf(10), [rsp+96]=bi_buf(10)

    mov rbx, rdi                    ; tbl
    mov r12, rsi                    ; row_id
    mov r13, rdx                    ; dst_f32

    ; Cache lookup: slot = (row_id * 0x9E3779B97F4A7C15 >> 32) & cache_mask
    mov rax, 0x9E3779B97F4A7C15
    imul rax, r12
    shr rax, 32
    and rax, [rbx + Q38PleTable.cache_mask]
    mov r14, rax                    ; slot

    mov rcx, [rbx + Q38PleTable.cache_keys]
    cmp [rcx + r14*8], r12
    jne .cache_miss

    ; Cache hit: copy 160 floats (640 bytes)
    inc qword [rbx + Q38PleTable.hits]
    mov rsi, r14
    imul rsi, rsi, 640
    add rsi, [rbx + Q38PleTable.cache_vals]
    mov rdi, r13
    mov ecx, 80
    rep movsq
    xor eax, eax
    jmp .ret

.cache_miss:
    inc qword [rbx + Q38PleTable.misses]
    mov r15d, [rbx + Q38PleTable.fd]

    ; 1. pread 80B weight
    mov rcx, r12
    imul rcx, rcx, 80
    add rcx, [rbx + Q38PleTable.w_off]
    mov edi, r15d
    lea rsi, [rsp + 0]
    mov edx, 80
    call ple_pread_exact
    test eax, eax
    js .ret

    ; 2. pread 10B scales
    mov rcx, r12
    imul rcx, rcx, 10
    add rcx, [rbx + Q38PleTable.s_off]
    mov edi, r15d
    lea rsi, [rsp + 80]
    mov edx, 10
    call ple_pread_exact
    test eax, eax
    js .ret

    ; 3. pread 10B biases
    mov rcx, r12
    imul rcx, rcx, 10
    add rcx, [rbx + Q38PleTable.b_off]
    mov edi, r15d
    lea rsi, [rsp + 96]
    mov edx, 10
    call ple_pread_exact
    test eax, eax
    js .ret

    ; Dequantize 5 groups x 32 elems (4-bit affine, 16 bytes/group -> 32 f32s)
    ; Write directly into RowCache slot, then copy to dst_f32
    mov rbp, r14
    imul rbp, rbp, 640
    add rbp, [rbx + Q38PleTable.cache_vals] ; cache slot f32[160]

    xor r8d, r8d                    ; g = 0..4
.grp_lp:
    ; Load bf16 scale -> xmm0, bf16 bias -> xmm1
    movzx eax, word [rsp + 80 + r8*2]
    shl eax, 16
    movd xmm0, eax
    movzx eax, word [rsp + 96 + r8*2]
    shl eax, 16
    movd xmm1, eax

    ; 16 bytes per group (32 nibbles): low nibble = even elem, high nibble = odd elem
    mov r9, r8
    shl r9, 4                       ; byte_base = g * 16
    lea r9, [rsp + r9]
    mov r10, r8
    shl r10, 5                      ; elem_base = g * 32
    xor ecx, ecx                    ; b = 0..15
.byte_lp:
    movzx eax, byte [r9 + rcx]
    mov edx, eax
    and eax, 0x0F                   ; q0
    shr edx, 4                      ; q1
    cvtsi2ss xmm2, eax
    mulss xmm2, xmm0
    addss xmm2, xmm1
    movss [rbp + r10*4], xmm2
    cvtsi2ss xmm3, edx
    mulss xmm3, xmm0
    addss xmm3, xmm1
    movss [rbp + r10*4 + 4], xmm3
    add r10, 2
    inc ecx
    cmp ecx, 16
    jb .byte_lp

    inc r8d
    cmp r8d, 5
    jb .grp_lp

    ; Commit cache key & copy to dst_f32
    mov rcx, [rbx + Q38PleTable.cache_keys]
    mov [rcx + r14*8], r12
    mov rsi, rbp
    mov rdi, r13
    mov ecx, 80
    rep movsq
    xor eax, eax

.ret:
    add rsp, 128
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
; pos0 .. pos0 + n_toks - 1 using full token history hist_u32[0 .. pos0+n_toks-1],
; fetches & dequantizes all 16 * 160 = 2560 floats per token into out_f32[n_toks, 2560].
; ============================================================================
q38_ple_gather_f32:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 40
    ; Locals:
    ;   [rsp+0]  qword out_f32
    ;   [rsp+8]  dword pos0
    ;   [rsp+12] dword n_toks
    ;   [rsp+16] qword last_eos (signed i64, init -1)
    ;   [rsp+24] qword t_end
    mov rbx, rdi                    ; tbl
    mov r12, rsi                    ; hist_u32
    mov [rsp + 0], r8
    mov [rsp + 8], edx
    mov [rsp + 12], ecx
    mov qword [rsp + 16], -1
    mov eax, edx
    add eax, ecx
    mov [rsp + 24], rax             ; t_end = pos0 + n_toks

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

.tok_loop:
    cmp r13, [rsp + 24]
    jae .ok

    ; seg_pos = t - (last_eos + 1)
    mov r15, r13
    sub r15, [rsp + 16]
    dec r15                         ; r15 = seg_pos

    ; mixed0 = tok(t) * mult[0]
    mov eax, [r12 + r13*4]          ; zero-extended u64
    imul rax, [rbx + Q38PleTable.multipliers + 0]
    mov rbp, rax                    ; rbp = mixed

    ; n = 2 (pos = 1): heads 0..7
    mov eax, r14d                   ; default = eos
    cmp r15, 1
    jl .use_s1
    test r13, r13
    jz .use_s1
    mov eax, [r12 + r13*4 - 4]
.use_s1:
    imul rax, [rbx + Q38PleTable.multipliers + 8]
    xor rbp, rax                    ; mixed for 2-gram

    ; Compute & fetch heads 0..7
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
    ; dst = out_f32 + ((t - pos0) * 2560 + h * 160) * 4
    mov r9, r13
    mov eax, [rsp + 8]
    sub r9, rax
    imul r9, r9, 10240
    mov r10, r8
    imul r10, r10, 640
    add r9, r10
    add r9, [rsp + 0]

    push r8
    mov rdi, rbx
    mov rsi, rdx
    mov rdx, r9
    call ple_load_dequant_row
    pop r8
    test eax, eax
    js .ret
    inc r8d
    cmp r8d, 8
    jb .h2_lp

    ; n = 3 (pos = 2): heads 8..15
    mov eax, r14d
    cmp r15, 2
    jl .use_s2
    cmp r13, 2
    jb .use_s2
    mov eax, [r12 + r13*4 - 8]
.use_s2:
    imul rax, [rbx + Q38PleTable.multipliers + 16]
    xor rbp, rax                    ; mixed for 3-gram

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
    mov r10, r8
    imul r10, r10, 640
    add r9, r10
    add r9, [rsp + 0]

    push r8
    mov rdi, rbx
    mov rsi, rdx
    mov rdx, r9
    call ple_load_dequant_row
    pop r8
    test eax, eax
    js .ret
    inc r8d
    cmp r8d, 16
    jb .h3_lp

    ; Update last_eos if hist[t] == eos
    mov eax, [r12 + r13*4]
    cmp eax, r14d
    jne .tok_nx
    mov [rsp + 16], r13
.tok_nx:
    inc r13
    jmp .tok_loop

.ok:
    xor eax, eax
.ret:
    add rsp, 40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
