; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen4-stq/qwen4_stq_tok_json.asm
; Zero-Libc HuggingFace tokenizer.json -> gg_meta Bridge for tokenizer_qwen4.asm
;
; Parses <model_dir>/tokenizer.json (added_tokens, model.vocab, model.merges)
; into three GGUF-formatted in-memory metadata arrays and exports gg_meta()
; so arch/gfx1201/engines/qwen4/tokenizer_qwen4.asm runs unmodified with
; exact Qwen4 Unicode pre-tokenization, BPE merges, and chat template.
;
; Exports:
;   qwen4_stq_tok_load(rdi = model_dir) -> eax (0 ok)
;   gg_meta(rdi = key_cstr) -> rax (ptr to GGUF array header or 0)
; ============================================================================

bits 64
default rel

%include "qwen4_stq_consts.inc"

extern kfd_print_str
extern kfd_print_hex64
extern tok_init

%define TJ_MAX_VOCAB            262144
%define TJ_STR_POOL_SZ          (16 * 1024 * 1024)  ; 16 MiB unescaped strings
%define TJ_GG_TOK_SZ            (16 * 1024 * 1024)  ; 16 MiB GGUF tokens array
%define TJ_GG_TYP_SZ            (2 * 1024 * 1024)   ; 2 MiB GGUF token_type array
%define TJ_GG_MRG_SZ            (16 * 1024 * 1024)  ; 16 MiB GGUF merges array
%define TJ_TOTAL_ARENA          (TJ_STR_POOL_SZ + TJ_GG_TOK_SZ + TJ_GG_TYP_SZ + TJ_GG_MRG_SZ + TJ_MAX_VOCAB * 16)

section .rodata
s_tok_file:         db 'tokenizer.json',0
s_k_added:          db 'added_tokens',0
s_k_model:          db 'model',0
s_k_vocab:          db 'vocab',0
s_k_merges:         db 'merges',0
s_k_id:             db 'id',0
s_k_content:        db 'content',0
s_gg_tokens:        db 'tokenizer.ggml.tokens',0
s_gg_types:         db 'tokenizer.ggml.token_type',0
s_gg_merges:        db 'tokenizer.ggml.merges',0
m_tj_err:           db '[QWEN4-STQ] FATAL tokenizer.json error code=0x',0
m_tj_nl:            db 10,0

section .bss
align 16
tj_arena:           resq 1
tj_str_cur:         resq 1
tj_str_end:         resq 1
tj_id_ptr:          resq 1          ; u64[TJ_MAX_VOCAB]
tj_id_len:          resq 1          ; u32[TJ_MAX_VOCAB]
tj_id_typ:          resq 1          ; u32[TJ_MAX_VOCAB]
tj_gg_tok:          resq 1          ; GGUF tokens array
tj_gg_typ:          resq 1          ; GGUF token_type array
tj_gg_mrg:          resq 1          ; GGUF merges array
tj_max_id:          resd 1
tj_n_merges:        resd 1
tj_mrg_cur:         resq 1
tj_path:            resb 1024
tj_stat:            resb 144
tj_tmp_a:           resb 4096
tj_tmp_b:           resb 4096

section .text
global qwen4_stq_tok_load
global gg_meta

tj_fatal:
    push rdi
    lea rdi, [m_tj_err]
    call kfd_print_str
    pop rdi
    call kfd_print_hex64
    lea rdi, [m_tj_nl]
    call kfd_print_str
    mov edi, 1
    mov eax, SYS_exit_group
    syscall

; ============================================================================
; gg_meta(rdi = key_cstr) -> rax (ptr to GGUF array header, or 0)
; ============================================================================
gg_meta:
    push rdi
    lea rsi, [s_gg_tokens]
    call cstr_eq
    pop rdi
    test eax, eax
    jnz .ret_tok
    push rdi
    lea rsi, [s_gg_types]
    call cstr_eq
    pop rdi
    test eax, eax
    jnz .ret_typ
    lea rsi, [s_gg_merges]
    call cstr_eq
    test eax, eax
    jnz .ret_mrg
    xor eax, eax
    ret
.ret_tok:
    mov rax, [tj_gg_tok]
    ret
.ret_typ:
    mov rax, [tj_gg_typ]
    ret
.ret_mrg:
    mov rax, [tj_gg_mrg]
    ret

cstr_eq:
    xor ecx, ecx
.lp:
    mov al, [rdi + rcx]
    cmp al, [rsi + rcx]
    jne .no
    test al, al
    jz .yes
    inc rcx
    jmp .lp
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; slice_eq(rdi=s, rsi=len, rdx=cstr) -> eax
tj_slice_eq:
    xor ecx, ecx
.lp:
    cmp rcx, rsi
    je .end
    mov al, [rdx + rcx]
    test al, al
    jz .no
    cmp al, [rdi + rcx]
    jne .no
    inc rcx
    jmp .lp
.end:
    cmp byte [rdx + rcx], 0
    jne .no
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; ============================================================================
; JSON helpers with full \uXXXX + UTF-16 surrogate pair unescaping
; ============================================================================
tj_ws:
    mov rax, rdi
.lp:
    cmp rax, rsi
    jae .done
    movzx ecx, byte [rax]
    cmp cl, ' '
    je .nx
    cmp cl, 9
    je .nx
    cmp cl, 10
    je .nx
    cmp cl, 13
    je .nx
    ret
.nx:
    inc rax
    jmp .lp
.done:
    ret

; tj_hex4(rdi=p, rsi=end) -> eax (0..0xFFFF or -1)
tj_hex4:
    lea rax, [rdi + 4]
    cmp rax, rsi
    ja .bad
    xor eax, eax
    xor ecx, ecx
.lp:
    movzx edx, byte [rdi + rcx]
    cmp dl, '0'
    jb .bad
    cmp dl, '9'
    jbe .dig
    cmp dl, 'A'
    jb .bad
    cmp dl, 'F'
    jbe .up
    cmp dl, 'a'
    jb .bad
    cmp dl, 'f'
    ja .bad
    sub edx, ('a' - 10)
    jmp .acc
.up:
    sub edx, ('A' - 10)
    jmp .acc
.dig:
    sub edx, '0'
.acc:
    shl eax, 4
    or eax, edx
    inc ecx
    cmp ecx, 4
    jb .lp
    ret
.bad:
    mov eax, -1
    ret

; tj_emit_utf8(edi=cp, rsi=dst, rdx=cur, rcx=cap) -> rax (new cur or -1)
tj_emit_utf8:
    cmp edi, 0x80
    jae .u2
    lea rax, [rdx + 1]
    cmp rax, rcx
    ja .full
    mov [rsi + rdx], dil
    ret
.u2:
    cmp edi, 0x800
    jae .u3
    lea rax, [rdx + 2]
    cmp rax, rcx
    ja .full
    mov r8d, edi
    shr r8d, 6
    or r8d, 0xC0
    mov [rsi + rdx], r8b
    mov r8d, edi
    and r8d, 0x3F
    or r8d, 0x80
    mov [rsi + rdx + 1], r8b
    ret
.u3:
    cmp edi, 0x10000
    jae .u4
    lea rax, [rdx + 3]
    cmp rax, rcx
    ja .full
    mov r8d, edi
    shr r8d, 12
    or r8d, 0xE0
    mov [rsi + rdx], r8b
    mov r8d, edi
    shr r8d, 6
    and r8d, 0x3F
    or r8d, 0x80
    mov [rsi + rdx + 1], r8b
    mov r8d, edi
    and r8d, 0x3F
    or r8d, 0x80
    mov [rsi + rdx + 2], r8b
    ret
.u4:
    lea rax, [rdx + 4]
    cmp rax, rcx
    ja .full
    mov r8d, edi
    shr r8d, 18
    or r8d, 0xF0
    mov [rsi + rdx], r8b
    mov r8d, edi
    shr r8d, 12
    and r8d, 0x3F
    or r8d, 0x80
    mov [rsi + rdx + 1], r8b
    mov r8d, edi
    shr r8d, 6
    and r8d, 0x3F
    or r8d, 0x80
    mov [rsi + rdx + 2], r8b
    mov r8d, edi
    and r8d, 0x3F
    or r8d, 0x80
    mov [rsi + rdx + 3], r8b
    ret
.full:
    mov rax, -1
    ret

; tj_parse_str_unesc(rdi=p, rsi=end, rdx=dst, rcx=cap, r8=out_len) -> rax=next_p (0 err)
tj_parse_str_unesc:
    push rbx
    push r12
    push r13
    push r14
    push r15
    cmp rdi, rsi
    jae .err
    cmp byte [rdi], '"'
    jne .err
    lea rbx, [rdi + 1]              ; p
    mov r12, rsi                    ; end
    mov r13, rdx                    ; dst
    mov r14, rcx                    ; cap
    xor r15d, r15d                  ; out_len
    push r8                         ; [rsp] = &out_len

.lp:
    cmp rbx, r12
    jae .err_pop
    movzx eax, byte [rbx]
    cmp al, '"'
    je .done
    cmp al, '\'
    je .esc
    cmp r15, r14
    jae .err_pop
    mov [r13 + r15], al
    inc r15
    inc rbx
    jmp .lp

.esc:
    inc rbx
    cmp rbx, r12
    jae .err_pop
    movzx eax, byte [rbx]
    inc rbx
    cmp al, '"'
    je .put_ch
    cmp al, '\'
    je .put_ch
    cmp al, '/'
    je .put_ch
    cmp al, 'n'
    je .ch_n
    cmp al, 'r'
    je .ch_r
    cmp al, 't'
    je .ch_t
    cmp al, 'b'
    je .ch_b
    cmp al, 'f'
    je .ch_f
    cmp al, 'u'
    je .ch_u
    jmp .put_ch
.ch_n:
    mov al, 10
    jmp .put_ch
.ch_r:
    mov al, 13
    jmp .put_ch
.ch_t:
    mov al, 9
    jmp .put_ch
.ch_b:
    mov al, 8
    jmp .put_ch
.ch_f:
    mov al, 12
.put_ch:
    cmp r15, r14
    jae .err_pop
    mov [r13 + r15], al
    inc r15
    jmp .lp

.ch_u:
    mov rdi, rbx
    mov rsi, r12
    call tj_hex4
    test eax, eax
    js .err_pop
    add rbx, 4
    ; Check high surrogate (0xD800..0xDBFF)
    cmp eax, 0xD800
    jb .emit_cp
    cmp eax, 0xDBFF
    ja .emit_cp
    ; Expect \uXXXX low surrogate
    lea rcx, [rbx + 6]
    cmp rcx, r12
    ja .emit_cp
    cmp byte [rbx], '\'
    jne .emit_cp
    cmp byte [rbx + 1], 'u'
    jne .emit_cp
    push rax
    lea rdi, [rbx + 2]
    mov rsi, r12
    call tj_hex4
    pop rcx                         ; high surrogate
    cmp eax, 0xDC00
    jb .sur_fallback
    cmp eax, 0xDFFF
    ja .sur_fallback
    add rbx, 6
    sub ecx, 0xD800
    shl ecx, 10
    sub eax, 0xDC00
    add eax, ecx
    add eax, 0x10000
    jmp .emit_cp
.sur_fallback:
    mov eax, ecx
.emit_cp:
    mov edi, eax
    mov rsi, r13
    mov rdx, r15
    mov rcx, r14
    call tj_emit_utf8
    test rax, rax
    js .err_pop
    mov r15, rax
    jmp .lp

.done:
    pop r8
    mov [r8], r15
    lea rax, [rbx + 1]
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.err_pop:
    pop r8
.err:
    xor eax, eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; tj_parse_u64(rdi=p, rsi=end, rdx=out) -> rax=next_p (0 err)
tj_parse_u64:
    cmp rdi, rsi
    jae .err
    movzx eax, byte [rdi]
    sub eax, '0'
    cmp eax, 9
    ja .err
    xor r8d, r8d
.lp:
    cmp rdi, rsi
    jae .ok
    movzx eax, byte [rdi]
    sub eax, '0'
    cmp eax, 9
    ja .ok
    imul r8, r8, 10
    add r8, rax
    inc rdi
    jmp .lp
.ok:
    mov [rdx], r8
    mov rax, rdi
    ret
.err:
    xor eax, eax
    ret

; tj_skip_val(rdi=p, rsi=end) -> rax=next_p (0 err)
tj_skip_val:
    cmp rdi, rsi
    jae .err
    movzx eax, byte [rdi]
    cmp al, '"'
    je .str
    cmp al, '{'
    je .nest
    cmp al, '['
    je .nest
.prim:
    cmp rdi, rsi
    jae .ok
    movzx eax, byte [rdi]
    cmp al, ','
    je .ok
    cmp al, '}'
    je .ok
    cmp al, ']'
    je .ok
    cmp al, ' '
    je .ok
    cmp al, 9
    je .ok
    cmp al, 10
    je .ok
    cmp al, 13
    je .ok
    inc rdi
    jmp .prim
.str:
    inc rdi
.slp:
    cmp rdi, rsi
    jae .err
    movzx eax, byte [rdi]
    cmp al, '"'
    je .send
    cmp al, '\'
    jne .snx
    add rdi, 2
    cmp rdi, rsi
    ja .err
    jmp .slp
.snx:
    inc rdi
    jmp .slp
.send:
    inc rdi
    mov rax, rdi
    ret
.nest:
    xor ecx, ecx
.nlp:
    cmp rdi, rsi
    jae .err
    movzx eax, byte [rdi]
    cmp al, '"'
    jne .nq
    inc rdi
.qlp:
    cmp rdi, rsi
    jae .err
    movzx eax, byte [rdi]
    cmp al, '"'
    je .qend
    cmp al, '\'
    jne .qnx
    add rdi, 2
    cmp rdi, rsi
    ja .err
    jmp .qlp
.qnx:
    inc rdi
    jmp .qlp
.qend:
    inc rdi
    jmp .nlp
.nq:
    cmp al, '{'
    je .incd
    cmp al, '['
    je .incd
    cmp al, '}'
    je .decd
    cmp al, ']'
    je .decd
    inc rdi
    jmp .nlp
.incd:
    inc ecx
    inc rdi
    jmp .nlp
.decd:
    dec ecx
    inc rdi
    test ecx, ecx
    jnz .nlp
.ok:
    mov rax, rdi
    ret
.err:
    xor eax, eax
    ret

; ============================================================================
; Pool allocator for unescaped token strings: tj_pool_dup(rdi=src, rsi=len) -> rax
; ============================================================================
tj_pool_dup:
    mov rax, [tj_str_cur]
    lea rdx, [rax + rsi]
    cmp rdx, [tj_str_end]
    ja .oom
    mov [tj_str_cur], rdx
    push rax
    mov rcx, rsi
    mov rsi, rdi
    mov rdi, rax
    rep movsb
    pop rax
    ret
.oom:
    mov rdi, 0x5201
    jmp tj_fatal

; Check if token string (rdi=ptr, rsi=len) is valid angle-bracket special (<...>)
tj_is_angle_special:
    cmp rsi, 3
    jb .no
    cmp byte [rdi], '<'
    jne .no
    cmp byte [rdi + rsi - 1], '>'
    jne .no
    mov rcx, 1
    lea rdx, [rsi - 1]
.lp:
    cmp rcx, rdx
    jae .yes
    mov al, [rdi + rcx]
    cmp al, '<'
    je .no
    cmp al, '>'
    je .no
    inc rcx
    jmp .lp
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

; Record token (edi=id, rsi=str_ptr, rdx=str_len, ecx=is_added)
tj_record_tok:
    cmp edi, TJ_MAX_VOCAB
    jae .ret
    push rbx
    push r12
    push r13
    push r14
    mov ebx, edi
    mov r12, rsi
    mov r13, rdx
    mov r14d, ecx

    mov rdi, r12
    mov rsi, r13
    call tj_pool_dup                ; rax = pool ptr

    mov r8, [tj_id_ptr]
    mov [r8 + rbx * 8], rax
    mov r8, [tj_id_len]
    mov [r8 + rbx * 4], r13d
    mov r8, [tj_id_typ]
    mov dword [r8 + rbx * 4], 1     ; NORMAL
    test r14d, r14d
    jz .upd_max
    mov rdi, rax
    mov rsi, r13
    call tj_is_angle_special
    test eax, eax
    jz .upd_max
    mov r8, [tj_id_typ]
    mov dword [r8 + rbx * 4], 3     ; CONTROL / SPECIAL
.upd_max:
    cmp ebx, [tj_max_id]
    jb .done
    lea eax, [ebx + 1]
    mov [tj_max_id], eax
.done:
    pop r14
    pop r13
    pop r12
    pop rbx
.ret:
    ret

; ============================================================================
; Parse "added_tokens": [ { "id": N, "content": "..." }, ... ]
; rdi = p (at '['), rsi = end -> rax = next_p (0 err)
; ============================================================================
tj_parse_added:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32                     ; [rsp+0]=tmp_len, [rsp+8]=cur_id, [rsp+16]=content_len
    mov rbx, rdi
    mov r12, rsi
    cmp rbx, r12
    jae .err
    cmp byte [rbx], '['
    jne .err
    inc rbx
.arr_lp:
    mov rdi, rbx
    mov rsi, r12
    call tj_ws
    mov rbx, rax
    cmp rbx, r12
    jae .err
    cmp byte [rbx], ']'
    je .arr_end
    cmp byte [rbx], ','
    jne .obj
    inc rbx
    jmp .arr_lp
.obj:
    cmp byte [rbx], '{'
    jne .err
    inc rbx
    mov qword [rsp + 8], -1         ; cur_id = -1
    mov qword [rsp + 16], 0         ; content_len = 0
.obj_lp:
    mov rdi, rbx
    mov rsi, r12
    call tj_ws
    mov rbx, rax
    cmp rbx, r12
    jae .err
    cmp byte [rbx], '}'
    je .obj_end
    cmp byte [rbx], ','
    jne .okey
    inc rbx
    jmp .obj_lp
.okey:
    mov rdi, rbx
    mov rsi, r12
    lea rdx, [tj_tmp_a]
    mov ecx, 4096
    lea r8, [rsp + 0]
    call tj_parse_str_unesc
    test rax, rax
    jz .err
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    call tj_ws
    mov rbx, rax
    cmp rbx, r12
    jae .err
    cmp byte [rbx], ':'
    jne .err
    inc rbx
    mov rdi, rbx
    mov rsi, r12
    call tj_ws
    mov rbx, rax

    ; Match "id"
    lea rdi, [tj_tmp_a]
    mov rsi, [rsp + 0]
    lea rdx, [s_k_id]
    call tj_slice_eq
    test eax, eax
    jnz .do_id

    ; Match "content"
    lea rdi, [tj_tmp_a]
    mov rsi, [rsp + 0]
    lea rdx, [s_k_content]
    call tj_slice_eq
    test eax, eax
    jnz .do_content

    ; Skip other fields
    mov rdi, rbx
    mov rsi, r12
    call tj_skip_val
    test rax, rax
    jz .err
    mov rbx, rax
    jmp .obj_lp

.do_id:
    mov rdi, rbx
    mov rsi, r12
    lea rdx, [rsp + 8]
    call tj_parse_u64
    test rax, rax
    jz .err
    mov rbx, rax
    jmp .obj_lp

.do_content:
    mov rdi, rbx
    mov rsi, r12
    lea rdx, [tj_tmp_b]
    mov ecx, 4096
    lea r8, [rsp + 16]
    call tj_parse_str_unesc
    test rax, rax
    jz .err
    mov rbx, rax
    jmp .obj_lp

.obj_end:
    inc rbx
    mov rdi, [rsp + 8]
    test rdi, rdi
    js .arr_lp
    lea rsi, [tj_tmp_b]
    mov rdx, [rsp + 16]
    mov ecx, 1                      ; is_added = 1
    call tj_record_tok
    jmp .arr_lp

.arr_end:
    lea rax, [rbx + 1]
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.err:
    xor eax, eax
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Parse "vocab": { "tok_str": id, ... }
; ============================================================================
tj_parse_vocab:
    push rbx
    push r12
    sub rsp, 24                     ; [rsp+0]=len, [rsp+8]=id
    mov rbx, rdi
    mov r12, rsi
    cmp rbx, r12
    jae .err
    cmp byte [rbx], '{'
    jne .err
    inc rbx
.lp:
    mov rdi, rbx
    mov rsi, r12
    call tj_ws
    mov rbx, rax
    cmp rbx, r12
    jae .err
    cmp byte [rbx], '}'
    je .done
    cmp byte [rbx], ','
    jne .kv
    inc rbx
    jmp .lp
.kv:
    mov rdi, rbx
    mov rsi, r12
    lea rdx, [tj_tmp_a]
    mov ecx, 4096
    lea r8, [rsp + 0]
    call tj_parse_str_unesc
    test rax, rax
    jz .err
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    call tj_ws
    mov rbx, rax
    cmp rbx, r12
    jae .err
    cmp byte [rbx], ':'
    jne .err
    inc rbx
    mov rdi, rbx
    mov rsi, r12
    call tj_ws
    mov rdi, rax
    mov rsi, r12
    lea rdx, [rsp + 8]
    call tj_parse_u64
    test rax, rax
    jz .err
    mov rbx, rax

    mov edi, [rsp + 8]
    lea rsi, [tj_tmp_a]
    mov rdx, [rsp + 0]
    xor ecx, ecx                    ; is_added = 0
    call tj_record_tok
    jmp .lp
.done:
    lea rax, [rbx + 1]
    add rsp, 24
    pop r12
    pop rbx
    ret
.err:
    xor eax, eax
    add rsp, 24
    pop r12
    pop rbx
    ret

; ============================================================================
; Parse "merges": [ "a b", ... ] OR [ ["a", "b"], ... ]
; Writes directly into tj_gg_mrg buffer starting at +16.
; ============================================================================
tj_parse_merges:
    push rbx
    push r12
    push r13
    sub rsp, 24                     ; [rsp+0]=len_a, [rsp+8]=len_b
    mov rbx, rdi
    mov r12, rsi
    cmp rbx, r12
    jae .err
    cmp byte [rbx], '['
    jne .err
    inc rbx
    mov r13, [tj_gg_mrg]
    add r13, 16                     ; cursor after {vt, elem_type, count}
    mov dword [tj_n_merges], 0
.lp:
    mov rdi, rbx
    mov rsi, r12
    call tj_ws
    mov rbx, rax
    cmp rbx, r12
    jae .err
    cmp byte [rbx], ']'
    je .done
    cmp byte [rbx], ','
    jne .item
    inc rbx
    jmp .lp
.item:
    cmp byte [rbx], '"'
    je .str_mrg
    cmp byte [rbx], '['
    je .arr_mrg
    jmp .err

.str_mrg:
    mov rdi, rbx
    mov rsi, r12
    lea rdx, [tj_tmp_a]
    mov ecx, 4096
    lea r8, [rsp + 0]
    call tj_parse_str_unesc
    test rax, rax
    jz .err
    mov rbx, rax
    mov rcx, [rsp + 0]
    mov [r13], rcx                  ; GGUF string len
    add r13, 8
    mov rdi, r13
    lea rsi, [tj_tmp_a]
    rep movsb
    mov r13, rdi
    inc dword [tj_n_merges]
    jmp .lp

.arr_mrg:
    inc rbx
    mov rdi, rbx
    mov rsi, r12
    call tj_ws
    mov rdi, rax
    mov rsi, r12
    lea rdx, [tj_tmp_a]
    mov ecx, 4096
    lea r8, [rsp + 0]
    call tj_parse_str_unesc
    test rax, rax
    jz .err
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    call tj_ws
    cmp rax, r12
    jae .err
    cmp byte [rax], ','
    jne .err
    inc rax
    mov rdi, rax
    mov rsi, r12
    call tj_ws
    mov rdi, rax
    mov rsi, r12
    lea rdx, [tj_tmp_b]
    mov ecx, 4096
    lea r8, [rsp + 8]
    call tj_parse_str_unesc
    test rax, rax
    jz .err
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    call tj_ws
    cmp rax, r12
    jae .err
    cmp byte [rax], ']'
    jne .err
    lea rbx, [rax + 1]

    ; Write len_a + 1 + len_b, a + ' ' + b
    mov rcx, [rsp + 0]
    add rcx, [rsp + 8]
    inc rcx
    mov [r13], rcx
    add r13, 8
    mov rdi, r13
    lea rsi, [tj_tmp_a]
    mov rcx, [rsp + 0]
    rep movsb
    mov byte [rdi], ' '
    inc rdi
    lea rsi, [tj_tmp_b]
    mov rcx, [rsp + 8]
    rep movsb
    mov r13, rdi
    inc dword [tj_n_merges]
    jmp .lp

.done:
    mov rdx, [tj_gg_mrg]
    mov dword [rdx + 0], 9          ; GGUF_TYPE_ARRAY
    mov dword [rdx + 4], 8          ; GGUF_TYPE_STRING
    mov eax, [tj_n_merges]
    mov [rdx + 8], rax
    lea rax, [rbx + 1]
    add rsp, 24
    pop r13
    pop r12
    pop rbx
    ret
.err:
    xor eax, eax
    add rsp, 24
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Parse "model": { ..., "vocab": {...}, "merges": [...] }
; ============================================================================
tj_parse_model:
    push rbx
    push r12
    sub rsp, 24                     ; [rsp+0]=klen
    mov rbx, rdi
    mov r12, rsi
    cmp rbx, r12
    jae .err
    cmp byte [rbx], '{'
    jne .err
    inc rbx
.lp:
    mov rdi, rbx
    mov rsi, r12
    call tj_ws
    mov rbx, rax
    cmp rbx, r12
    jae .err
    cmp byte [rbx], '}'
    je .done
    cmp byte [rbx], ','
    jne .key
    inc rbx
    jmp .lp
.key:
    mov rdi, rbx
    mov rsi, r12
    lea rdx, [tj_tmp_a]
    mov ecx, 4096
    lea r8, [rsp + 0]
    call tj_parse_str_unesc
    test rax, rax
    jz .err
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r12
    call tj_ws
    mov rbx, rax
    cmp rbx, r12
    jae .err
    cmp byte [rbx], ':'
    jne .err
    inc rbx
    mov rdi, rbx
    mov rsi, r12
    call tj_ws
    mov rbx, rax

    lea rdi, [tj_tmp_a]
    mov rsi, [rsp + 0]
    lea rdx, [s_k_vocab]
    call tj_slice_eq
    test eax, eax
    jnz .do_vocab

    lea rdi, [tj_tmp_a]
    mov rsi, [rsp + 0]
    lea rdx, [s_k_merges]
    call tj_slice_eq
    test eax, eax
    jnz .do_merges

    mov rdi, rbx
    mov rsi, r12
    call tj_skip_val
    test rax, rax
    jz .err
    mov rbx, rax
    jmp .lp

.do_vocab:
    mov rdi, rbx
    mov rsi, r12
    call tj_parse_vocab
    test rax, rax
    jz .err
    mov rbx, rax
    jmp .lp

.do_merges:
    mov rdi, rbx
    mov rsi, r12
    call tj_parse_merges
    test rax, rax
    jz .err
    mov rbx, rax
    jmp .lp

.done:
    lea rax, [rbx + 1]
    add rsp, 24
    pop r12
    pop rbx
    ret
.err:
    xor eax, eax
    add rsp, 24
    pop r12
    pop rbx
    ret

; ============================================================================
; qwen4_stq_tok_load(rdi = model_dir) -> eax (0 ok)
; ============================================================================
qwen4_stq_tok_load:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24                     ; [rsp+0]=klen, [rsp+8]=file_base, [rsp+16]=file_size

    ; 1. Build "<model_dir>/tokenizer.json"
    lea rcx, [tj_path]
.cp1:
    mov al, [rdi]
    test al, al
    jz .sep
    mov [rcx], al
    inc rdi
    inc rcx
    jmp .cp1
.sep:
    cmp byte [rcx - 1], '/'
    je .cp2
    mov byte [rcx], '/'
    inc rcx
.cp2:
    lea rsi, [s_tok_file]
.cp2_lp:
    mov al, [rsi]
    mov [rcx], al
    test al, al
    jz .open_f
    inc rsi
    inc rcx
    jmp .cp2_lp

.open_f:
    mov edi, AT_FDCWD
    lea rsi, [tj_path]
    mov edx, O_RDONLY
    xor r10d, r10d
    mov eax, SYS_openat
    syscall
    test rax, rax
    js .err_open
    mov r12, rax

    mov edi, r12d
    lea rsi, [tj_stat]
    mov eax, SYS_fstat
    syscall
    test rax, rax
    js .err_open
    mov r13, [tj_stat + 48]         ; file_size
    mov [rsp + 16], r13

    xor edi, edi
    mov rsi, r13
    mov edx, PROT_READ
    mov r10d, MAP_PRIVATE
    mov r8d, r12d
    xor r9d, r9d
    mov eax, SYS_mmap
    syscall
    test rax, rax
    js .err_open
    mov [rsp + 8], rax
    mov rbx, rax                    ; p
    lea r14, [rax + r13]            ; end

    mov edi, r12d
    mov eax, SYS_close
    syscall

    ; 2. Allocate anonymous arena for string pool + GGUF arrays + id tables
    xor edi, edi
    mov rsi, TJ_TOTAL_ARENA
    mov edx, PROT_READ | PROT_WRITE
    mov r10d, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE
    mov r8, -1
    xor r9d, r9d
    mov eax, SYS_mmap
    syscall
    cmp rax, -4096
    jae .err_mem
    mov [tj_arena], rax
    mov [tj_str_cur], rax
    lea rdx, [rax + TJ_STR_POOL_SZ]
    mov [tj_str_end], rdx
    mov [tj_gg_tok], rdx
    add rdx, TJ_GG_TOK_SZ
    mov [tj_gg_typ], rdx
    add rdx, TJ_GG_TYP_SZ
    mov [tj_gg_mrg], rdx
    add rdx, TJ_GG_MRG_SZ
    mov [tj_id_ptr], rdx
    add rdx, TJ_MAX_VOCAB * 8
    mov [tj_id_len], rdx
    add rdx, TJ_MAX_VOCAB * 4
    mov [tj_id_typ], rdx
    mov dword [tj_max_id], 0

    ; 3. Parse top-level JSON object of tokenizer.json
    mov rdi, rbx
    mov rsi, r14
    call tj_ws
    mov rbx, rax
    cmp rbx, r14
    jae .err_json
    cmp byte [rbx], '{'
    jne .err_json
    inc rbx
.top_lp:
    mov rdi, rbx
    mov rsi, r14
    call tj_ws
    mov rbx, rax
    cmp rbx, r14
    jae .err_json
    cmp byte [rbx], '}'
    je .parsed_ok
    cmp byte [rbx], ','
    jne .tkey
    inc rbx
    jmp .top_lp
.tkey:
    mov rdi, rbx
    mov rsi, r14
    lea rdx, [tj_tmp_a]
    mov ecx, 4096
    lea r8, [rsp + 0]
    call tj_parse_str_unesc
    test rax, rax
    jz .err_json
    mov rbx, rax
    mov rdi, rbx
    mov rsi, r14
    call tj_ws
    mov rbx, rax
    cmp rbx, r14
    jae .err_json
    cmp byte [rbx], ':'
    jne .err_json
    inc rbx
    mov rdi, rbx
    mov rsi, r14
    call tj_ws
    mov rbx, rax

    lea rdi, [tj_tmp_a]
    mov rsi, [rsp + 0]
    lea rdx, [s_k_added]
    call tj_slice_eq
    test eax, eax
    jnz .do_added

    lea rdi, [tj_tmp_a]
    mov rsi, [rsp + 0]
    lea rdx, [s_k_model]
    call tj_slice_eq
    test eax, eax
    jnz .do_model

    mov rdi, rbx
    mov rsi, r14
    call tj_skip_val
    test rax, rax
    jz .err_json
    mov rbx, rax
    jmp .top_lp

.do_added:
    mov rdi, rbx
    mov rsi, r14
    call tj_parse_added
    test rax, rax
    jz .err_json
    mov rbx, rax
    jmp .top_lp

.do_model:
    mov rdi, rbx
    mov rsi, r14
    call tj_parse_model
    test rax, rax
    jz .err_json
    mov rbx, rax
    jmp .top_lp

.parsed_ok:
    ; Unmap tokenizer.json file
    mov rdi, [rsp + 8]
    mov rsi, [rsp + 16]
    mov eax, SYS_munmap
    syscall

    ; 4. Materialize GGUF tokens & token_type arrays in ID order [0 .. tj_max_id-1]
    mov r12d, [tj_max_id]
    test r12d, r12d
    jz .err_json

    mov r13, [tj_gg_tok]
    mov dword [r13 + 0], 9          ; GGUF_TYPE_ARRAY
    mov dword [r13 + 4], 8          ; GGUF_TYPE_STRING
    mov [r13 + 8], r12
    add r13, 16

    mov r14, [tj_gg_typ]
    mov dword [r14 + 0], 9
    mov dword [r14 + 4], 4          ; GGUF_TYPE_UINT32
    mov [r14 + 8], r12
    add r14, 16

    xor ebx, ebx
.mat_lp:
    cmp ebx, r12d
    jae .mat_done
    mov r8, [tj_id_ptr]
    mov rsi, [r8 + rbx * 8]
    mov r8, [tj_id_len]
    mov ecx, [r8 + rbx * 4]
    mov r8, [tj_id_typ]
    mov eax, [r8 + rbx * 4]
    test eax, eax
    jnz .typ_ok
    mov eax, 1                      ; default NORMAL for any gap
.typ_ok:
    mov [r14 + rbx * 4], eax
    mov [r13], rcx
    add r13, 8
    test ecx, ecx
    jz .mat_nx
    mov rdi, r13
    rep movsb
    mov r13, rdi
.mat_nx:
    inc ebx
    jmp .mat_lp

.mat_done:
    ; 5. Initialize tokenizer_qwen4.asm via gg_meta()
    call tok_init

    xor eax, eax
    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.err_open:
    mov rdi, 0x5210
    jmp tj_fatal
.err_mem:
    mov rdi, 0x5211
    jmp tj_fatal
.err_json:
    mov rdi, 0x5212
    jmp tj_fatal
