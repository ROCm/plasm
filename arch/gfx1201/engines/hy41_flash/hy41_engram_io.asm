; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/hy41_flash/hy41_engram_io.asm
; Zero-Libc Hy4.1-Flash SSD Engram Reader: 3-Gram PCG64 Hash, 8-Way RowCache,
; and Direct O_DIRECT / pread64 Reader for sym_i8_row (U8 [rows, 98]).
;
; Matches Sushi src/engram.zig (NumPy PCG64 SeedSequence multipliers with
; 1-based hash_ids [2, 12, 22, 32], explicit primes from config.json,
; max_ngram=3 -> 16 heads = 8x2-gram + 8x3-gram, sym_i8_row 98B/row).
;
; Exports (x86-64 System V ABI, zero libc):
;   hy41_engram_hash_init(Hy41EngramHash *h, const i32 *lookup, u32 lookup_len,
;                         const u64 *primes_4x16, const u64 *rows_4) -> i32
;   hy41_engram_hash_batch(const Hy41EngramHash *h, const i32 *lookup,
;                          const u32 *hist, u32 hist_len,
;                          const u32 *toks, u32 n_toks,
;                          u32 mod_idx, u32 *out_row_ids, f32 *out_live)
;   hy41_engram_table_open(Hy41EngramTable *tab, const char *path,
;                          u64 data_off, u64 n_rows, u32 cache_rows,
;                          u32 use_odirect) -> i32
;   hy41_engram_table_close(Hy41EngramTable *tab)
;   hy41_engram_table_read_rows(Hy41EngramTable *tab, const u32 *row_ids,
;                               u32 count, u8 *out_raw_98) -> i32
; ============================================================================

bits 64
default rel

%include "hy41_consts.inc"

%define PCG_MULT_HI     0x2360ED051FC65DA4
%define PCG_MULT_LO     0x4385DF649FCCF645
%define SS_INIT_A       0x43B0D7E5
%define SS_MULT_A       0x931E8875
%define SS_INIT_B       0x8B51F9DD
%define SS_MULT_B       0x58F38DED
%define SS_MIX_A        0xCA01F9DD
%define SS_MIX_B        0x4973F715
%define INT64_MAX_VAL   0x7FFFFFFFFFFFFFFF

section .rodata
align 16
hy41_engram_hash_ids:
    dd 2, 12, 22, 32

section .text

global hy41_engram_hash_init
global hy41_engram_hash_batch
global hy41_engram_table_open
global hy41_engram_table_close
global hy41_engram_table_read_rows

; ============================================================================
; Internal: numpy_rng_init(u64 *rng [rdi], u32 seed [esi])
; Exact match to NumPy default_rng(seed) SeedSequence -> PCG64.
; ============================================================================
numpy_rng_init:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 64                     ; [0..15]=pool[4], [16..47]=words[8]
    mov rbx, rdi
    mov r12d, esi
    mov r13d, SS_INIT_A

    xor ecx, ecx
.p0:
    cmp ecx, 4
    jae .mix_o
    xor eax, eax
    test ecx, ecx
    cmovz eax, r12d
    xor eax, r13d
    imul r13d, r13d, SS_MULT_A
    imul eax, r13d
    mov edx, eax
    shr edx, 16
    xor eax, edx
    mov [rsp + rcx*4], eax
    inc ecx
    jmp .p0

.mix_o:
    xor ecx, ecx
.mo_lp:
    cmp ecx, 4
    jae .gen
    xor edx, edx
.mi_lp:
    cmp edx, 4
    jae .mo_nx
    cmp ecx, edx
    je .mi_nx
    mov eax, [rsp + rcx*4]
    xor eax, r13d
    imul r13d, r13d, SS_MULT_A
    imul eax, r13d
    mov r8d, eax
    shr r8d, 16
    xor eax, r8d
    mov r9d, [rsp + rdx*4]
    imul r9d, r9d, SS_MIX_A
    imul eax, eax, SS_MIX_B
    sub r9d, eax
    mov r8d, r9d
    shr r8d, 16
    xor r9d, r8d
    mov [rsp + rdx*4], r9d
.mi_nx:
    inc edx
    jmp .mi_lp
.mo_nx:
    inc ecx
    jmp .mo_lp

.gen:
    mov r14d, SS_INIT_B
    xor ecx, ecx
.gen_lp:
    cmp ecx, 8
    jae .pack
    mov edx, ecx
    and edx, 3
    mov eax, [rsp + rdx*4]
    xor eax, r14d
    imul r14d, r14d, SS_MULT_B
    imul eax, r14d
    mov r8d, eax
    shr r8d, 16
    xor eax, r8d
    mov [rsp + 16 + rcx*4], eax
    inc ecx
    jmp .gen_lp

.pack:
    ; u[0]=words[0..1] (state_hi), u[1]=words[2..3] (state_lo),
    ; u[2]=words[4..5] (seq_hi),   u[3]=words[6..7] (seq_lo)
    ; inc = (((u[2]<<64) | u[3]) << 1) | 1
    mov r8, [rsp + 16 + 24]         ; u[3] (low 64 bits of inc before shift)
    mov r9, [rsp + 16 + 16]         ; u[2] (high 64 bits of inc before shift)
    shld r9, r8, 1
    shl r8, 1
    or r8, 1
    mov [rbx + 16], r8              ; inc_lo
    mov [rbx + 24], r9              ; inc_hi

    ; state = 0; step() => state = inc; state += (u[0]<<64) | u[1]
    mov r10, [rsp + 16 + 8]         ; u[1] (init_state_lo)
    mov r11, [rsp + 16 + 0]         ; u[0] (init_state_hi)
    add r8, r10
    adc r9, r11

    ; Second step: state = state * MULT + inc
    mov rax, r8
    mov r10, PCG_MULT_LO
    mul r10
    mov r11, PCG_MULT_HI
    imul r8, r11
    add rdx, r8
    imul r9, r10
    add rdx, r9
    add rax, [rbx + 16]
    adc rdx, [rbx + 24]
    mov [rbx + 0], rax
    mov [rbx + 8], rdx

    add rsp, 64
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; Internal: numpy_rng_next64(u64 *rng [rdi]) -> rax (advance first, then XSL-RR)
numpy_rng_next64:
    mov r8, [rdi + 0]
    mov r9, [rdi + 8]
    mov rax, r8
    mov r10, PCG_MULT_LO
    mul r10
    mov r11, PCG_MULT_HI
    imul r8, r11
    add rdx, r8
    imul r9, r10
    add rdx, r9
    add rax, [rdi + 16]
    adc rdx, [rdi + 24]
    mov [rdi + 0], rax
    mov [rdi + 8], rdx
    mov r8, rdx
    xor rax, rdx
    shr r8, 58
    mov ecx, r8d
    ror rax, cl
    ret

; Internal: numpy_rng_below(u64 *rng [rdi], u64 n [rsi]) -> rax in [0, n)
; NumPy's 64-bit Lemire rejection draw (for n > 2^32).
numpy_rng_below:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov r12, rsi

    mov rdi, rbx
    call numpy_rng_next64
    mul r12
    mov r13, rax
    mov r14, rdx
    cmp r13, r12
    jae .done

    mov rax, r12
    neg rax
    xor edx, edx
    div r12
    mov r15, rdx

.rej:
    cmp r13, r15
    jae .done
    mov rdi, rbx
    call numpy_rng_next64
    mul r12
    mov r13, rax
    mov r14, rdx
    jmp .rej

.done:
    mov rax, r14
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; i32 hy41_engram_hash_init(Hy41EngramHash *h [rdi], const i32 *lookup [rsi],
;                           u32 lookup_len [edx], const u64 *primes [rcx],
;                           const u64 *rows_4 [r8])
; ============================================================================
hy41_engram_hash_init:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 48                     ; [0..31] = rng[4]
    mov rbx, rdi                    ; h
    mov r12, rcx                    ; primes_4x16
    mov r13, r8                     ; rows_4

    ; Compute comp_vocab = max(lookup[0..lookup_len-1]) + 1, and pad_comp = lookup[120002]
    test edx, edx
    jz .err
    mov [rbx + Hy41EngramHash.lookup_len], edx
    xor eax, eax                    ; max_c = 0
    xor ecx, ecx
.mx_lp:
    cmp ecx, edx
    jae .mx_done
    mov r9d, [rsi + rcx*4]
    test r9d, r9d
    js .mx_nx
    cmp r9d, eax
    cmova eax, r9d
.mx_nx:
    inc ecx
    jmp .mx_lp
.mx_done:
    inc eax                         ; comp_vocab = max_c + 1
    mov [rbx + Hy41EngramHash.comp_vocab], eax
    mov r9d, HY41_ENGRAM_PAD_ID
    cmp r9d, edx
    jae .err
    mov r9d, [rsi + r9*4]
    mov [rbx + Hy41EngramHash.pad_comp], r9d

    ; bound = (INT64_MAX / comp_vocab) / 2
    mov rax, INT64_MAX_VAL
    xor edx, edx
    mov ecx, [rbx + Hy41EngramHash.comp_vocab]
    div rcx
    shr rax, 1
    mov r14, rax                    ; r14 = bound

    ; Init 4 modules (l = 0..3)
    xor r15d, r15d
.mod_lp:
    cmp r15d, 4
    jae .ok
    lea r9, [hy41_engram_hash_ids]
    mov esi, [r9 + r15*4]           ; hash_id = 2, 12, 22, 32
    imul esi, esi, 10007            ; layer_seed = 0 + 10007 * hash_id
    lea rdi, [rsp]
    call numpy_rng_init

    ; 3 odd multipliers (k = 0..2)
    xor ecx, ecx
.mlt_lp:
    cmp ecx, 3
    jae .prm_go
    push rcx
    lea rdi, [rsp + 8]
    mov rsi, r14
    call numpy_rng_below
    pop rcx
    shl rax, 1
    or rax, 1
    mov rdx, r15
    imul rdx, rdx, 3
    add rdx, rcx
    mov [rbx + Hy41EngramHash.mult + rdx*8], rax
    inc ecx
    jmp .mlt_lp

.prm_go:
    ; Copy 16 explicit primes & compute prefix offsets
    xor ecx, ecx
    xor r8d, r8d                    ; running offset
.prm_lp:
    cmp ecx, 16
    jae .prm_chk
    mov rdx, r15
    shl rdx, 4
    add rdx, rcx
    mov rax, [r12 + rdx*8]
    cmp rax, 2
    jb .err
    mov [rbx + Hy41EngramHash.primes + rdx*8], rax
    mov [rbx + Hy41EngramHash.offsets + rdx*8], r8
    add r8, rax
    inc ecx
    jmp .prm_lp

.prm_chk:
    mov [rbx + Hy41EngramHash.rows + r15*8], r8
    test r13, r13
    jz .mod_nx
    mov rax, [r13 + r15*8]
    test rax, rax
    jz .mod_nx
    cmp r8, rax
    jne .err
.mod_nx:
    inc r15d
    jmp .mod_lp

.ok:
    xor eax, eax
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.err:
    mov eax, HY41_ERR_ENGRAM
    add rsp, 48
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: compress_tok(lookup [rsi], lookup_len [edx], pad_comp [r8d], tok [ecx])
; -> eax (compressed id, or HY41_ENGRAM_DEAD_ID if dead/out-of-range)
; ============================================================================
compress_tok:
    cmp ecx, HY41_ENGRAM_PAD_ID
    je .dead
    cmp ecx, edx
    jae .dead
    mov eax, [rsi + rcx*4]
    test eax, eax
    js .dead
    ret
.dead:
    mov eax, HY41_ENGRAM_DEAD_ID
    ret

; ============================================================================
; void hy41_engram_hash_batch(
;   const Hy41EngramHash *h [rdi], const i32 *lookup [rsi],
;   const u32 *hist [rdx], u32 hist_len [ecx],
;   const u32 *toks [r8], u32 n_toks [r9d],
;   u32 mod_idx [rsp+8], u32 *out_row_ids [rsp+16], f32 *out_live [rsp+24])
; ============================================================================
hy41_engram_hash_batch:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    ; 6 pushes = 48B; return addr = 8B -> stack args at [rsp+56], [rsp+64], [rsp+72]
    mov rbx, rdi                    ; h
    mov r12, rsi                    ; lookup
    mov r13, rdx                    ; hist
    mov r14d, ecx                   ; hist_len
    mov r15, r8                     ; toks
    mov ebp, r9d                    ; n_toks

    sub rsp, 56                     ; align 16 & locals
    ; Stack args now at +56+56 = +112, +120, +128
    mov eax, [rsp + 112]            ; mod_idx
    mov [rsp + 0], eax
    mov rax, [rsp + 120]            ; out_row_ids
    mov [rsp + 8], rax
    mov rax, [rsp + 128]            ; out_live
    mov [rsp + 16], rax

    ; Preload module's 3 multipliers into [rsp+24..47]
    mov eax, [rsp + 0]
    imul eax, eax, 3
    mov rcx, [rbx + Hy41EngramHash.mult + rax*8]
    mov [rsp + 24], rcx
    mov rcx, [rbx + Hy41EngramHash.mult + rax*8 + 8]
    mov [rsp + 32], rcx
    mov rcx, [rbx + Hy41EngramHash.mult + rax*8 + 16]
    mov [rsp + 40], rcx

    xor r10d, r10d                  ; t = 0..n_toks-1
.t_lp:
    cmp r10d, ebp
    jae .done

    ; Fetch raw tokens at t, t-1, t-2 (falling back to hist[hist_len-1], hist[hist_len-2], or PAD)
    mov ecx, [r15 + r10*4]          ; tok0
    mov edx, [rbx + Hy41EngramHash.lookup_len]
    mov r8d, [rbx + Hy41EngramHash.pad_comp]
    mov rsi, r12
    call compress_tok
    mov r11d, eax                   ; c0

    ; live[t] = (c0 == DEAD) ? 0.0f : 1.0f
    mov rax, [rsp + 16]
    test rax, rax
    jz .no_live
    mov ecx, 0x3F800000             ; 1.0f
    xor r9d, r9d                    ; 0.0f
    cmp r11d, HY41_ENGRAM_DEAD_ID
    cmove ecx, r9d
    mov [rax + r10*4], ecx
.no_live:

    ; tok_m1
    cmp r10d, 1
    jae .m1_toks
    test r14d, r14d
    jz .m1_pad
    mov eax, r14d
    dec eax
    mov ecx, [r13 + rax*4]
    jmp .m1_cmp
.m1_toks:
    lea eax, [r10 - 1]
    mov ecx, [r15 + rax*4]
.m1_cmp:
    call compress_tok
    mov r9d, eax                    ; c1
    jmp .get_m2
.m1_pad:
    mov r9d, r8d                    ; pad_comp

.get_m2:
    cmp r10d, 2
    jae .m2_toks
    mov eax, r10d
    add eax, r14d
    cmp eax, 2
    jb .m2_pad
    sub eax, 2
    mov ecx, [r13 + rax*4]
    jmp .m2_cmp
.m2_toks:
    lea eax, [r10 - 2]
    mov ecx, [r15 + rax*4]
.m2_cmp:
    call compress_tok               ; eax = c2
    jmp .apply_dead
.m2_pad:
    mov eax, r8d

.apply_dead:
    ; If c0 == DEAD: all-pad (c0=c1=c2=pad_comp)
    ; If c1 == DEAD: 2-gram and 3-gram reach dead -> c1=c2=pad_comp?
    ; Match Sushi: if c0==DEAD -> all pad; else if c1==DEAD -> 2g&3g all pad; else if c2==DEAD -> 3g all pad.
    mov ecx, r8d                    ; pad_comp
    cmp r11d, HY41_ENGRAM_DEAD_ID
    jne .c0_ok
    mov r11d, ecx
    mov r9d, ecx
    mov eax, ecx
    jmp .hash_go
.c0_ok:
    cmp r9d, HY41_ENGRAM_DEAD_ID
    jne .c1_ok
    ; 2-gram and 3-gram both reach DEAD -> hash as all-pad
    mov r11d, ecx
    mov r9d, ecx
    mov eax, ecx
    jmp .hash_go
.c1_ok:
    ; Compute 2-gram rolling hash (always live if c0, c1 live)
    ; And for 3-gram: if c2==DEAD, use all-pad hash for 3-gram heads.
.hash_go:
    ; Save c2 in r8d (dead flag preserved.), compute rolling2 = (c0*m0) ^ (c1*m1)
    mov r8d, eax                    ; c2 (may be DEAD)
    mov eax, r11d
    imul rax, [rsp + 24]            ; c0 * m0
    mov ecx, r9d
    imul rcx, [rsp + 32]            ; c1 * m1
    xor rax, rcx                    ; r_2g in rax
    mov r11, rax                    ; save r_2g in r11

    ; Compute r_3g: if c2 == DEAD -> (pad*m0)^(pad*m1)^(pad*m2), else r_2g ^ (c2*m2)
    cmp r8d, HY41_ENGRAM_DEAD_ID
    jne .r3_live
    mov eax, [rbx + Hy41EngramHash.pad_comp]
    mov rcx, rax
    imul rax, [rsp + 24]
    mov rdx, rcx
    imul rdx, [rsp + 32]
    xor rax, rdx
    imul rcx, [rsp + 40]
    xor rax, rcx
    mov r9, rax                     ; r_3g
    jmp .emit_cols
.r3_live:
    mov eax, r8d
    imul rax, [rsp + 40]
    xor rax, r11
    mov r9, rax                     ; r_3g

.emit_cols:
    ; Base index into primes/offsets = mod_idx * 16
    mov eax, [rsp + 0]
    shl eax, 4
    lea rcx, [rbx + Hy41EngramHash.primes + rax*8]
    lea rsi, [rbx + Hy41EngramHash.offsets + rax*8]
    mov rdi, [rsp + 8]              ; out_row_ids
    mov rax, r10
    shl rax, 4                      ; t * 16
    lea rdi, [rdi + rax*4]          ; &out_row_ids[t * 16]

    ; 8 x 2-gram heads (hd = 0..7)
    xor r8d, r8d
.h2_lp:
    mov rax, r11
    xor edx, edx
    div qword [rcx + r8*8]
    add rdx, [rsi + r8*8]
    mov [rdi + r8*4], edx
    inc r8d
    cmp r8d, 8
    jb .h2_lp

    ; 8 x 3-gram heads (hd = 8..15)
.h3_lp:
    mov rax, r9
    xor edx, edx
    div qword [rcx + r8*8]
    add rdx, [rsi + r8*8]
    mov [rdi + r8*4], edx
    inc r8d
    cmp r8d, 16
    jb .h3_lp

    inc r10d
    jmp .t_lp

.done:
    add rsp, 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; i32 hy41_engram_table_open(Hy41EngramTable *tab [rdi], const char *path [rsi],
;                            u64 data_off [rdx], u64 n_rows [rcx],
;                            u32 cache_rows [r8d], u32 use_odirect [r9d])
; ============================================================================
hy41_engram_table_open:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov r12, rdx                    ; data_off
    mov r13, rcx                    ; n_rows
    mov r14d, r8d                   ; cache_rows
    mov r15d, r9d                   ; use_odirect

    ; Zero struct
    xor eax, eax
    mov ecx, Hy41EngramTable_size
    rep stosb
    mov dword [rbx + Hy41EngramTable.fd], -1
    mov [rbx + Hy41EngramTable.data_off], r12
    mov [rbx + Hy41EngramTable.n_rows], r13

    ; Open shard file (try O_DIRECT if requested, fall back to buffered)
    mov rdi, rsi
    mov esi, HY41_O_RDONLY
    test r15d, r15d
    jz .do_open
    or esi, HY41_O_DIRECT
.do_open:
    xor edx, edx
    mov eax, HY41_SYS_open
    syscall
    test eax, eax
    jns .opened
    test r15d, r15d
    jz .err_open
    xor r15d, r15d
    ; retry without O_DIRECT
    mov esi, HY41_O_RDONLY
    xor edx, edx
    mov eax, HY41_SYS_open
    syscall
    test eax, eax
    js .err_open
.opened:
    mov [rbx + Hy41EngramTable.fd], eax
    mov [rbx + Hy41EngramTable.use_odirect], r15d

    ; Round cache_rows down to power-of-2 sets * 8 ways (min 1024 sets = 8192 rows)
    test r14d, r14d
    jnz .have_cr
    mov r14d, 65536
.have_cr:
    shr r14d, 3                     ; sets
    cmp r14d, 1024
    jae .p2
    mov r14d, 1024
.p2:
    mov eax, 1024
.p2_lp:
    lea ecx, [rax * 2]
    cmp ecx, r14d
    ja .p2_done
    mov eax, ecx
    jmp .p2_lp
.p2_done:
    mov [rbx + Hy41EngramTable.cache_sets], eax
    dec eax
    mov [rbx + Hy41EngramTable.cache_mask], eax

    ; Allocate RowCache + 8192 B aligned bounce buffer in one mmap:
    ;   tags: sets*8*4, ages: sets*8*4, data: sets*8*98, bounce: 8192
    mov eax, [rbx + Hy41EngramTable.cache_sets]
    shl rax, 3                      ; total_slots = sets * 8
    mov r12, rax
    shl rax, 2                      ; tags bytes
    mov r13, rax                    ; tags_sz = ages_sz
    imul r14, r12, HY41_ENGRAM_ROW_BYTES ; data_sz
    lea rsi, [r13 + r13]
    add rsi, r14
    add rsi, 8192 + 4095
    and rsi, ~4095                  ; page aligned
    mov [rbx + Hy41EngramTable.cache_mem_sz], rsi

    xor edi, edi
    mov edx, HY41_PROT_READ | HY41_PROT_WRITE
    mov r10d, HY41_MAP_PRIVATE | HY41_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, HY41_SYS_mmap
    syscall
    test rax, rax
    js .err_mmap

    mov [rbx + Hy41EngramTable.cache_mem], rax
    mov [rbx + Hy41EngramTable.bounce_buf], rax ; page-aligned.
    add rax, 8192
    mov [rbx + Hy41EngramTable.cache_tags], rax
    add rax, r13
    mov [rbx + Hy41EngramTable.cache_ages], rax
    add rax, r13
    mov [rbx + Hy41EngramTable.cache_data], rax

    ; Fill tags with HY41_ENGRAM_CACHE_EMPTY (0xFFFFFFFF)
    mov rdi, [rbx + Hy41EngramTable.cache_tags]
    mov rcx, r12
    mov eax, HY41_ENGRAM_CACHE_EMPTY
    rep stosd

    xor eax, eax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.err_mmap:
    mov edi, [rbx + Hy41EngramTable.fd]
    mov eax, HY41_SYS_close
    syscall
    mov dword [rbx + Hy41EngramTable.fd], -1
.err_open:
    mov eax, HY41_ERR_ENGRAM
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; void hy41_engram_table_close(Hy41EngramTable *tab [rdi])
; ============================================================================
hy41_engram_table_close:
    push rbx
    mov rbx, rdi
    mov edi, [rbx + Hy41EngramTable.fd]
    test edi, edi
    js .no_fd
    mov eax, HY41_SYS_close
    syscall
    mov dword [rbx + Hy41EngramTable.fd], -1
.no_fd:
    mov rdi, [rbx + Hy41EngramTable.cache_mem]
    test rdi, rdi
    jz .done
    mov rsi, [rbx + Hy41EngramTable.cache_mem_sz]
    mov eax, HY41_SYS_munmap
    syscall
    mov qword [rbx + Hy41EngramTable.cache_mem], 0
.done:
    pop rbx
    ret

; ============================================================================
; i32 hy41_engram_table_read_rows(Hy41EngramTable *tab [rdi],
;                                 const u32 *row_ids [rsi],
;                                 u32 count [edx], u8 *out_raw_98 [rcx])
; Reads `count` 98-byte rows (using 8-way RowCache; misses fetched via pread64
; with 4K-aligned O_DIRECT bounce when use_odirect=1).
; ============================================================================
hy41_engram_table_read_rows:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24
    mov rbx, rdi                    ; tab
    mov r12, rsi                    ; row_ids
    mov r13d, edx                   ; count
    mov r14, rcx                    ; out_raw_98

    xor r15d, r15d                  ; i = 0..count-1
.row_lp:
    cmp r15d, r13d
    jae .ok
    mov ebp, [r12 + r15*4]          ; row_id
    ; Compute cache set: hash = (row_id * 0x9E3779B1) >> 16 & mask
    mov eax, ebp
    imul eax, eax, 0x9E3779B1
    shr eax, 16
    and eax, [rbx + Hy41EngramTable.cache_mask]
    shl eax, 3                      ; base_slot = set * 8

    mov r8, [rbx + Hy41EngramTable.cache_tags]
    xor ecx, ecx
.probe_lp:
    cmp ecx, 8
    jae .miss
    lea edx, [eax + ecx]
    cmp [r8 + rdx*4], ebp
    je .hit
    inc ecx
    jmp .probe_lp

.hit:
    inc qword [rbx + Hy41EngramTable.hits]
    ; Update age tick
    mov r9d, [rbx + Hy41EngramTable.cache_tick]
    inc r9d
    and r9d, HY41_ENGRAM_AGE_TICK_MASK
    mov [rbx + Hy41EngramTable.cache_tick], r9d
    mov r10, [rbx + Hy41EngramTable.cache_ages]
    mov [r10 + rdx*4], r9d
    ; Copy 98 bytes from cache_data[slot * 98] -> out_raw_98[i * 98]
    imul rsi, rdx, HY41_ENGRAM_ROW_BYTES
    add rsi, [rbx + Hy41EngramTable.cache_data]
    imul rdi, r15, HY41_ENGRAM_ROW_BYTES
    add rdi, r14
    mov ecx, 12                     ; 12 * 8 = 96 bytes
    rep movsq
    movsw                           ; + 2 bytes = 98 bytes
    inc r15d
    jmp .row_lp

.miss:
    inc qword [rbx + Hy41EngramTable.misses]
    inc qword [rbx + Hy41EngramTable.ssd_reads]
    ; Save base_slot in [rsp+0]
    mov [rsp + 0], eax

    ; File byte offset = data_off + row_id * 98
    mov eax, ebp
    imul rax, rax, HY41_ENGRAM_ROW_BYTES
    add rax, [rbx + Hy41EngramTable.data_off]
    mov r10, rax                    ; exact file_off

    cmp dword [rbx + Hy41EngramTable.use_odirect], 0
    jne .read_direct

    ; Buffered pread64 of 98 bytes directly into bounce_buf
    mov edi, [rbx + Hy41EngramTable.fd]
    mov rsi, [rbx + Hy41EngramTable.bounce_buf]
    mov edx, HY41_ENGRAM_ROW_BYTES
    mov eax, HY41_SYS_pread64
    syscall
    cmp rax, HY41_ENGRAM_ROW_BYTES
    jne .err_io
    mov rsi, [rbx + Hy41EngramTable.bounce_buf]
    jmp .insert_cache

.read_direct:
    ; Align file_off down to 4096; read 4096 (or 8192 if crossing page boundary)
    mov rcx, r10
    and rcx, 4095                   ; pad_in_page
    mov [rsp + 8], rcx
    and r10, ~4095                  ; aligned_off
    mov edx, 4096
    lea rax, [rcx + HY41_ENGRAM_ROW_BYTES]
    cmp rax, 4096
    jbe .rd_len_ok
    mov edx, 8192
.rd_len_ok:
    mov edi, [rbx + Hy41EngramTable.fd]
    mov rsi, [rbx + Hy41EngramTable.bounce_buf]
    mov eax, HY41_SYS_pread64
    syscall
    test rax, rax
    js .err_io
    mov rsi, [rbx + Hy41EngramTable.bounce_buf]
    add rsi, [rsp + 8]              ; exact 98B start

.insert_cache:
    ; Pick victim way (empty first, else oldest age) in [base_slot..base_slot+7]
    mov eax, [rsp + 0]              ; base_slot
    mov r8, [rbx + Hy41EngramTable.cache_tags]
    mov r9, [rbx + Hy41EngramTable.cache_ages]
    mov edx, eax                    ; victim = base_slot
    mov r10d, 0xFFFFFFFF            ; min_age
    xor ecx, ecx
.vic_lp:
    cmp ecx, 8
    jae .vic_ok
    lea r11d, [eax + ecx]
    cmp dword [r8 + r11*4], HY41_ENGRAM_CACHE_EMPTY
    je .vic_empty
    mov r11d, [r9 + r11*4]
    cmp r11d, r10d
    jae .vic_nx
    mov r10d, r11d
    lea edx, [eax + ecx]
.vic_nx:
    inc ecx
    jmp .vic_lp
.vic_empty:
    lea edx, [eax + ecx]
.vic_ok:
    ; Store tag & tick
    mov [r8 + rdx*4], ebp
    mov r10d, [rbx + Hy41EngramTable.cache_tick]
    inc r10d
    and r10d, HY41_ENGRAM_AGE_TICK_MASK
    mov [rbx + Hy41EngramTable.cache_tick], r10d
    mov [r9 + rdx*4], r10d

    ; Copy 98B -> cache_data[victim * 98] AND -> out_raw_98[i * 98]
    mov r11, rsi                    ; save src
    imul rdi, rdx, HY41_ENGRAM_ROW_BYTES
    add rdi, [rbx + Hy41EngramTable.cache_data]
    mov ecx, 12
    rep movsq
    movsw

    mov rsi, r11
    imul rdi, r15, HY41_ENGRAM_ROW_BYTES
    add rdi, r14
    mov ecx, 12
    rep movsq
    movsw

    inc r15d
    jmp .row_lp

.ok:
    xor eax, eax
    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.err_io:
    mov eax, HY41_ERR_READ
    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
