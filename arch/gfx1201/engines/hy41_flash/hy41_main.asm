; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/hy41_flash/hy41_main.asm
; Zero-Libc Static ELF64 CLI for Hy4.1-Flash STQ Streaming Engine
; (gfx1201 1x/2x R9700 + gfx1151 Strix Halo).
;
; Reports all 6 standard LLM benchmark columns:
;   Prefill tok/s, Decode tok/s, TTFT (s), Wall time (s),
;   Spec-decode hit rate (%), Peak memory (GiB)
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"
%include "ws_bridge.inc"
%include "hy41_engine.inc"

%define MAIN_MAX_PROMPT_TOKS    32768
%define MAIN_DEFAULT_MAX_TOKS   64
%define HY41_BOS_ID             120000
%define HY41_EOS_ID             120025

extern kfd_init
%ifndef GFX1151
extern kfd_mgpu2_init
%endif
extern kfd_fini
extern ws_parse_env
extern ws_parse_arg
extern ws_resolve_opts
extern ws_print_banner
extern ws_get_stats
extern dsv41_tok_init
extern dsv41_tok_fini
extern dsv41_tok_encode
extern dsv41_tok_decode
extern hy41_ctx_init
extern hy41_ctx_fini
extern hy41_step_batch
extern hy41_dfly_draft
extern hy41_rollback_pos
extern g_hy41_prof

section .rodata

s_default_model:    db '/home/davidtai/plasm-work/models/Hy4.1-Flash-Sushi-STQ-2.25bpw',0
s_default_prompt:   db 'The capital of France is',0
s_proc_status:      db '/proc/self/status',0
s_vmhwm_key:        db 'VmHWM:',0

; Hy4.1 chat wrapper strings (fullwidth U+FF5C = EF BD 9C; exact chat_template.jinja no_think)
s_chat_pre:
    db '<',0xEF,0xBD,0x9C,'hy_start:opensource',0xEF,0xBD,0x9C,'>system'
    db '<',0xEF,0xBD,0x9C,'hy_middle:opensource',0xEF,0xBD,0x9C,'>'
    db '<',0xEF,0xBD,0x9C,'reasoning_mode:opensource',0xEF,0xBD,0x9C,'>reasoning_effort:no_think'
    db '<',0xEF,0xBD,0x9C,'hy_end:opensource',0xEF,0xBD,0x9C,'>'
    db '<',0xEF,0xBD,0x9C,'hy_start:opensource',0xEF,0xBD,0x9C,'>user'
    db '<',0xEF,0xBD,0x9C,'hy_middle:opensource',0xEF,0xBD,0x9C,'>',0
s_chat_post:
    db '<',0xEF,0xBD,0x9C,'hy_end:opensource',0xEF,0xBD,0x9C,'>'
    db '<',0xEF,0xBD,0x9C,'hy_start:opensource',0xEF,0xBD,0x9C,'>assistant'
    db '<',0xEF,0xBD,0x9C,'hy_middle:opensource',0xEF,0xBD,0x9C,'>'
    db '<think:opensource></think:opensource>',0
s_hy_end_str:
    db '<',0xEF,0xBD,0x9C,'hy_end:opensource',0xEF,0xBD,0x9C,'>',0
%define HY_END_STR_LEN          25

s_opt_model:        db '--model',0
s_opt_prompt:       db '--prompt',0
s_opt_prompt_file:  db '--prompt-file',0
s_opt_max_tokens:   db '--max-tokens',0
s_opt_max_seq:      db '--max-seq',0
s_opt_pf_chunk:     db '--pf-chunk',0
s_opt_smoke_layers: db '--smoke-layers',0
s_opt_no_engram:    db '--no-engram',0
s_opt_chat:         db '--chat',0
s_opt_debug:        db '--debug-stats',0
s_opt_pp2:          db '--pp2',0
s_opt_pp2_split:    db '--pp2-split',0
s_opt_vram1_gb:     db '--stream-vram1-gb',0
s_opt_raw_ids:      db '--dump-ids',0
s_opt_profile:      db '--profile',0
s_opt_dfly:         db '--dfly',0
s_opt_dfly_draft:   db '--dfly-draft',0
s_opt_help:         db '--help',0
s_opt_h:            db '-h',0

s_usage:
    db 'Usage: plasm-hy41 [--model <dir>] [--prompt <text>|--prompt-file <path>]',10
    db '                  [--max-tokens <N>] [--max-seq <N>] [--pf-chunk <1..256>]',10
    db '                  [--smoke-layers <N>] [--chat] [--no-engram] [--dump-ids]',10
    db '                  [--pp2] [--pp2-split <L>] [--stream-vram1-gb <G>]',10
    db '                  [--stream-mode <ram|ssd|unified>] [--stream-vram-gb <G>]',10
    db '                  [--stream-ram-gb <G>] [--stream-odirect] [--stream-promote <N>]',10,0

s_err_kfd:          db 'ERROR: kfd_init failed: ',0
s_err_pp2:          db 'ERROR: --pp2 requires 2 gfx1201 GPUs, kfd_mgpu2_init returned: ',0
s_err_tok:          db 'ERROR: tokenizer init failed: ',0
s_err_ctx:          db 'ERROR: hy41_ctx_init failed: ',0
s_err_enc:          db 'ERROR: tokenize failed',10,0
s_err_step:         db 'ERROR: hy41_step_batch failed: ',0
s_err_pfile:        db 'ERROR: failed to read --prompt-file',10,0

s_hdr_info:         db '[HY41] trunk_n=',0
s_hdr_layers:       db ' layers=',0
s_hdr_prompt:       db ' prompt_toks=',0
s_hdr_maxtok:       db ' max_tokens=',0
s_hdr_pfc:          db ' pf_chunk=',0
s_hdr_eng:          db ' engram_mask=',0
s_hdr_pp2:          db ' pp2=',0
s_hdr_dfly:         db ' dfly=',0
s_hdr_out:          db '--- OUTPUT ---',10,0
s_hdr_bench:        db 10,'--- BENCHMARK ---',10,0

s_m_prefill:        db 'Prefill tok/s:            ',0
s_m_decode:         db 'Decode tok/s:             ',0
s_m_ttft:           db 'TTFT (s):                 ',0
s_m_wall:           db 'Wall time (s):            ',0
s_m_spec_pfx:       db 'Spec-decode hit rate (%): ',0
s_m_spec_dash:      db '-',10,0
s_m_spec_open:      db '% (',0
s_m_spec_slash:     db '/',0
s_m_spec_close:     db ')',10,0
s_m_mem:            db 'Peak memory (GiB):        ',0
s_m_mem_gpu:        db ' (GPU=',0
s_m_mem_host:       db ' GiB, Host VmHWM=',0
s_m_mem_end:        db ' GiB)',10,0
s_m_toks:           db 'Tokens:                   prompt=',0
s_m_gen:            db ' generated=',0
s_m_ids_hdr:        db 'Generated IDs:            ',0
s_st_pool_a:        db '[STREAM] Pool A (VRAM):   hits=',0
s_st_pool_b:        db '[STREAM] Pool B (RAM):    hits=',0
s_st_miss:          db ' misses=',0
s_st_evict:         db ' evictions=',0
s_st_ssd:           db '[STREAM] SSD I/O:         reads=',0
s_st_eng_pfx:       db '[ENGRAM] Total:           hits=',0
s_st_eng_ssd:       db ' ssd_reads=',0
s_prof_hdr:         db 10,'--- PROFILE (ms, sync-isolated) ---',10,0
s_prof_pf_calls:    db 'PF chunks=',0
s_prof_dec_calls:   db '  DEC steps=',0
s_prof_col:         db 'Phase                PF_ms     DEC_ms   DEC_ms/tok',10,0
s_prof_sep:         db '   ',0
s_p0:               db 'embed         ',0
s_p1:               db 'engram_io     ',0
s_p2:               db 'engram_gpu    ',0
s_p3:               db 'ihc           ',0
s_p4:               db 'mla_stq       ',0
s_p5:               db 'mla_kva       ',0
s_p6:               db 'mla_absorb    ',0
s_p7:               db 'mla_attn      ',0
s_p8:               db 'indexer       ',0
s_p9:               db 'dense_ffn     ',0
s_p10:              db 'router_sh     ',0
s_p11:              db 'moe_ws_host   ',0
s_p12:              db 'moe_routed    ',0
s_p13:              db 'lm_head       ',0
align 8
prof_names:
    dq s_p0, s_p1, s_p2, s_p3, s_p4, s_p5, s_p6
    dq s_p7, s_p8, s_p9, s_p10, s_p11, s_p12, s_p13
s_dot:              db '.',0
s_sp:               db ' ',0
s_neg:              db '-',0
s_nl:               db 10,0

section .bss
alignb 16
g_ws_opts:          resb WsCliOpts_size
g_cfg:              resb Hy41InitCfg_size
g_ctx:              resb Hy41Ctx_size
g_ws_stats:         resb WsStats_size
g_prompt_ids:       resd MAIN_MAX_PROMPT_TOKS
g_gen_ids:          resd 4096
g_pfile_buf:        resb (256 * 1024)
g_chat_buf:         resb (260 * 1024)
g_dec_buf:          resb 512
g_proc_buf:         resb 8192
g_dfly_block:       resd 16
g_dfly_acc_slot:    resd 1
g_spec_drafted:     resq 1
g_spec_accepted:    resq 1
g_spec_steps:       resq 1

section .text
global _start

; --- Basic zero-libc helpers ---
m_now_ns:
    sub rsp, 24
    mov edi, HY41_CLOCK_MONOTONIC
    lea rsi, [rsp]
    mov eax, HY41_SYS_clock_gettime
    syscall
    mov rax, [rsp]
    imul rax, rax, 1000000000
    add rax, [rsp + 8]
    add rsp, 24
    ret

m_write_all:
    push rbx
    push r12
    mov rbx, rdi
    mov r12, rsi
.lp:
    test r12, r12
    jz .done
    mov edi, 1
    mov rsi, rbx
    mov rdx, r12
    mov eax, HY41_SYS_write
    syscall
    cmp rax, -HY41_EINTR
    je .lp
    test rax, rax
    jle .done
    add rbx, rax
    sub r12, rax
    jmp .lp
.done:
    pop r12
    pop rbx
    ret

m_print:
    xor ecx, ecx
.len:
    cmp byte [rdi + rcx], 0
    je .go
    inc rcx
    jmp .len
.go:
    mov rsi, rcx
    jmp m_write_all

m_streq:
.lp:
    mov al, [rdi]
    cmp al, [rsi]
    jne .no
    test al, al
    jz .yes
    inc rdi
    inc rsi
    jmp .lp
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

m_parse_u64:
    xor eax, eax
.lp:
    movzx ecx, byte [rdi]
    sub ecx, '0'
    cmp ecx, 9
    ja .done
    imul rax, rax, 10
    add rax, rcx
    inc rdi
    jmp .lp
.done:
    ret

m_print_u64:
    sub rsp, 40
    lea rcx, [rsp + 32]
    mov rax, rdi
    mov r8d, 10
    test rax, rax
    jnz .lp
    dec rcx
    mov byte [rcx], '0'
    jmp .out
.lp:
    test rax, rax
    jz .out
    xor edx, edx
    div r8
    add dl, '0'
    dec rcx
    mov [rcx], dl
    jmp .lp
.out:
    mov rdi, rcx
    lea rsi, [rsp + 32]
    sub rsi, rcx
    call m_write_all
    add rsp, 40
    ret

m_print_i64:
    test rdi, rdi
    jns m_print_u64
    push rdi
    lea rdi, [s_neg]
    call m_print
    pop rdi
    neg rdi
    jmp m_print_u64

; m_print_fixed2(val_x100 [rdi]) -> prints "<int>.<02d>"
m_print_fixed2:
    push rbx
    mov rax, rdi
    xor edx, edx
    mov ecx, 100
    div rcx
    mov rbx, rdx                    ; frac 0..99
    mov rdi, rax
    call m_print_u64
    lea rdi, [s_dot]
    call m_print
    mov rax, rbx
    xor edx, edx
    mov ecx, 10
    div rcx
    sub rsp, 16
    add al, '0'
    add dl, '0'
    mov [rsp], al
    mov [rsp + 1], dl
    lea rdi, [rsp]
    mov esi, 2
    call m_write_all
    add rsp, 16
    pop rbx
    ret

; m_read_vmhwm_kib() -> rax (KiB from /proc/self/status, or 0)
m_read_vmhwm_kib:
    push rbx
    lea rdi, [s_proc_status]
    xor esi, esi
    xor edx, edx
    mov eax, HY41_SYS_open
    syscall
    test eax, eax
    js .z
    mov ebx, eax
    mov edi, ebx
    lea rsi, [g_proc_buf]
    mov edx, 8191
    mov eax, HY41_SYS_read
    syscall
    push rax
    mov edi, ebx
    mov eax, HY41_SYS_close
    syscall
    pop rcx
    test rcx, rcx
    jle .z
    lea rdi, [g_proc_buf]
    mov byte [rdi + rcx], 0
    lea r8, [rdi + rcx]
.find:
    cmp rdi, r8
    jae .z
    cmp dword [rdi], 'VmHW'
    jne .nx
    cmp word [rdi + 4], 'M:'
    je .hit
.nx:
    inc rdi
    jmp .find
.hit:
    add rdi, 6
.ws:
    cmp rdi, r8
    jae .z
    movzx eax, byte [rdi]
    cmp al, '0'
    jb .ws_nx
    cmp al, '9'
    jbe .num
.ws_nx:
    inc rdi
    jmp .ws
.num:
    call m_parse_u64
    pop rbx
    ret
.z:
    xor eax, eax
    pop rbx
    ret

; ============================================================================
; Entry Point: _start
; ============================================================================
_start:
    mov r12, [rsp]                  ; argc
    lea r13, [rsp + 8]              ; argv
    and rsp, ~15
    sub rsp, 128
    ; Locals: [0]=model_dir [8]=prompt [16]=prompt_file [24]=max_tokens
    ;   [28]=chat_mode [32]=dump_ids [36]=hy_end_tok [40]=t_req_start
    ;   [48]=t_first_tok [56]=t_last_tok [64]=prompt_len [68]=gen_cnt
    ;   [72]=cur_pos [76]=next_tok

    lea rax, [s_default_model]
    mov [rsp + 0], rax
    lea rax, [s_default_prompt]
    mov [rsp + 8], rax
    mov qword [rsp + 16], 0
    mov dword [rsp + 24], MAIN_DEFAULT_MAX_TOKS
    mov dword [rsp + 28], 0
    mov dword [rsp + 32], 0
    mov dword [rsp + 36], -1

    ; Parse env streaming options
    lea rdi, [g_ws_opts]
%ifdef GFX1151
    mov esi, 1
%else
    xor esi, esi
%endif
    call ws_parse_env

    ; Parse CLI args i = 1 .. argc-1
    mov ebx, 1
.arg_lp:
    cmp rbx, r12
    jae .args_done
    mov r14, [r13 + rbx*8]          ; arg
    xor r15d, r15d
    lea rax, [rbx + 1]
    cmp rax, r12
    jae .try_ws
    mov r15, [r13 + rax*8]          ; next_arg

.try_ws:
    lea rdi, [g_ws_opts]
    mov rsi, r14
    mov rdx, r15
    call ws_parse_arg
    test eax, eax
    jz .chk_own
    add rbx, rax
    jmp .arg_lp

.chk_own:
    mov rdi, r14
    lea rsi, [s_opt_help]
    call m_streq
    test eax, eax
    jnz .show_help
    mov rdi, r14
    lea rsi, [s_opt_h]
    call m_streq
    test eax, eax
    jnz .show_help

    %macro OPT_STR 2
        mov rdi, r14
        lea rsi, [%1]
        call m_streq
        test eax, eax
        jz %%no
        test r15, r15
        jz .show_help
        mov [rsp + %2], r15
        add rbx, 2
        jmp .arg_lp
    %%no:
    %endmacro

    %macro OPT_U32 2
        mov rdi, r14
        lea rsi, [%1]
        call m_streq
        test eax, eax
        jz %%no
        test r15, r15
        jz .show_help
        mov rdi, r15
        call m_parse_u64
        mov %2, eax
        add rbx, 2
        jmp .arg_lp
    %%no:
    %endmacro

    OPT_STR s_opt_model,        0
    OPT_STR s_opt_prompt,       8
    OPT_STR s_opt_prompt_file,  16
    OPT_U32 s_opt_max_tokens,   [rsp + 24]
    OPT_U32 s_opt_max_seq,      [g_cfg + Hy41InitCfg.max_seq]
    OPT_U32 s_opt_pf_chunk,     [g_cfg + Hy41InitCfg.pf_chunk]
    OPT_U32 s_opt_smoke_layers, [g_cfg + Hy41InitCfg.smoke_layers]
    OPT_U32 s_opt_pp2_split,    [g_cfg + Hy41InitCfg.split_layer]
    OPT_U32 s_opt_dfly_draft,   [g_cfg + Hy41InitCfg.dfly_max_draft]

    mov rdi, r14
    lea rsi, [s_opt_vram1_gb]
    call m_streq
    test eax, eax
    jz .chk_flags
    test r15, r15
    jz .show_help
    mov rdi, r15
    call m_parse_u64
    shl rax, 30
    mov [g_cfg + Hy41InitCfg.pool_a1_bytes], rax
    add rbx, 2
    jmp .arg_lp

.chk_flags:
    %macro OPT_FLAG 2
        mov rdi, r14
        lea rsi, [%1]
        call m_streq
        test eax, eax
        jz %%no
        mov dword %2, 1
        inc rbx
        jmp .arg_lp
    %%no:
    %endmacro

    OPT_FLAG s_opt_no_engram,   [g_cfg + Hy41InitCfg.no_engram]
    OPT_FLAG s_opt_chat,        [rsp + 28]
    OPT_FLAG s_opt_debug,       [g_cfg + Hy41InitCfg.debug_stats]
    OPT_FLAG s_opt_pp2,         [g_cfg + Hy41InitCfg.pp2]
    OPT_FLAG s_opt_raw_ids,     [rsp + 32]
    OPT_FLAG s_opt_profile,     [g_hy41_prof + Hy41Prof.enabled]
    OPT_FLAG s_opt_dfly,        [g_cfg + Hy41InitCfg.use_dfly]

    inc rbx
    jmp .arg_lp

.show_help:
    lea rdi, [s_usage]
    call m_print
    xor edi, edi
    mov eax, HY41_SYS_exit_group
    syscall

.args_done:
    ; Preserve whether user explicitly passed --stream-vram-gb so ws_resolve_opts
    ; does not shrink discrete Pool A from 22 GiB down to 6-8 GiB.
    mov ebx, [g_ws_opts + WsCliOpts.vram_gb]
    lea rdi, [g_ws_opts]
    call ws_resolve_opts

    ; Populate Hy41InitCfg from g_ws_opts + CLI
    mov rax, [rsp + 0]
    mov [g_cfg + Hy41InitCfg.pack_dir], rax
    mov eax, [g_ws_opts + WsCliOpts.mode]
    mov [g_cfg + Hy41InitCfg.ws_mode], eax
%ifdef GFX1151
    mov dword [g_cfg + Hy41InitCfg.is_unified], 1
%else
    mov dword [g_cfg + Hy41InitCfg.is_unified], 0
%endif
    mov eax, ebx                    ; only override Pool A if explicitly passed
    test eax, eax
    jz .no_vg
    shl rax, 30
    mov [g_cfg + Hy41InitCfg.pool_a_bytes], rax
.no_vg:
    mov eax, [g_ws_opts + WsCliOpts.ram_gb]
    test eax, eax
    jz .no_rg
    shl rax, 30
    mov [g_cfg + Hy41InitCfg.pool_b_bytes], rax
.no_rg:
    mov eax, [g_ws_opts + WsCliOpts.promote_thresh]
    mov [g_cfg + Hy41InitCfg.promote_thresh], eax
    mov eax, [g_ws_opts + WsCliOpts.use_odirect]
    test eax, eax
    jns .od_ok
    xor eax, eax
.od_ok:
    mov [g_cfg + Hy41InitCfg.use_odirect], eax

    ; Optional --prompt-file read
    mov rdi, [rsp + 16]
    test rdi, rdi
    jz .init_kfd
    xor esi, esi
    xor edx, edx
    mov eax, HY41_SYS_open
    syscall
    test eax, eax
    js .fail_pfile
    mov ebx, eax
    mov edi, ebx
    lea rsi, [g_pfile_buf]
    mov edx, (256 * 1024 - 1)
    mov eax, HY41_SYS_read
    syscall
    push rax
    mov edi, ebx
    mov eax, HY41_SYS_close
    syscall
    pop rcx
    test rcx, rcx
    js .fail_pfile
    lea rax, [g_pfile_buf]
    mov byte [rax + rcx], 0
    mov [rsp + 8], rax

.init_kfd:
%ifndef GFX1151
    cmp dword [g_cfg + Hy41InitCfg.pp2], 0
    je .kfd_single
    mov edi, 2
    call kfd_mgpu2_init
    cmp eax, 2
    je .init_tok
    push rax
    lea rdi, [s_err_pp2]
    call m_print
    pop rdi
    call m_print_i64
    lea rdi, [s_nl]
    call m_print
    jmp .fail_exit
.kfd_single:
%endif
    call kfd_init
    test rax, rax
    jns .init_tok
    push rax
    lea rdi, [s_err_kfd]
    call m_print
    pop rdi
    call m_print_i64
    lea rdi, [s_nl]
    call m_print
    jmp .fail_exit

.init_tok:
    mov rdi, [rsp + 0]
    call dsv41_tok_init
    test eax, eax
    jns .init_ctx
    push rax
    lea rdi, [s_err_tok]
    call m_print
    pop rdi
    call m_print_i64
    lea rdi, [s_nl]
    call m_print
    jmp .fail_kfd

.init_ctx:
    ; Look up <|hy_end|> token id for --chat stop detection
    lea rdi, [s_hy_end_str]
    mov esi, HY_END_STR_LEN
    lea rdx, [g_prompt_ids]
    mov ecx, 4
    call dsv41_tok_encode
    cmp rax, 1
    jne .no_hyend
    mov eax, [g_prompt_ids]
    mov [rsp + 36], eax
.no_hyend:

    lea rdi, [g_ctx]
    lea rsi, [g_cfg]
    call hy41_ctx_init
    test eax, eax
    jns .tokenize
    push rax
    lea rdi, [s_err_ctx]
    call m_print
    pop rdi
    call m_print_i64
    lea rdi, [s_nl]
    call m_print
    jmp .fail_tok

.tokenize:
    ; Build prompt text (optionally wrapped in Hy4.1 chat template)
    mov r14, [rsp + 8]
    cmp dword [rsp + 28], 0
    je .do_enc
    lea rdi, [g_chat_buf]
    lea rsi, [s_chat_pre]
.cp_pre:
    mov al, [rsi]
    test al, al
    jz .cp_body
    mov [rdi], al
    inc rsi
    inc rdi
    jmp .cp_pre
.cp_body:
    mov rsi, r14
.cp_b:
    mov al, [rsi]
    test al, al
    jz .cp_post
    mov [rdi], al
    inc rsi
    inc rdi
    jmp .cp_b
.cp_post:
    lea rsi, [s_chat_post]
.cp_po:
    mov al, [rsi]
    mov [rdi], al
    test al, al
    jz .chat_ok
    inc rsi
    inc rdi
    jmp .cp_po
.chat_ok:
    lea r14, [g_chat_buf]

.do_enc:
    ; Compute prompt byte len
    xor esi, esi
.plen:
    cmp byte [r14 + rsi], 0
    je .plen_ok
    inc rsi
    jmp .plen
.plen_ok:
    ; In --chat mode the template already starts with hy_start_token (BOS=120000).
    cmp dword [rsp + 28], 0
    jne .enc_no_bos
    mov dword [g_prompt_ids], HY41_BOS_ID
    mov rdi, r14
    lea rdx, [g_prompt_ids + 4]
    mov ecx, (MAIN_MAX_PROMPT_TOKS - 1)
    call dsv41_tok_encode
    test rax, rax
    js .fail_enc
    inc eax                         ; include BOS
    mov [rsp + 64], eax             ; prompt_len
    jmp .enc_done
.enc_no_bos:
    mov rdi, r14
    lea rdx, [g_prompt_ids]
    mov ecx, MAIN_MAX_PROMPT_TOKS
    call dsv41_tok_encode
    test rax, rax
    js .fail_enc
    mov [rsp + 64], eax
.enc_done:

    ; Print header banner
    lea rdi, [s_hdr_info]
    call m_print
    mov edi, [g_ctx + Hy41Ctx.trunk_n]
    call m_print_u64
    lea rdi, [s_hdr_layers]
    call m_print
    mov edi, [g_ctx + Hy41Ctx.n_layers]
    call m_print_u64
    lea rdi, [s_hdr_prompt]
    call m_print
    mov edi, [rsp + 64]
    call m_print_u64
    lea rdi, [s_hdr_maxtok]
    call m_print
    mov edi, [rsp + 24]
    call m_print_u64
    lea rdi, [s_hdr_pfc]
    call m_print
    mov edi, [g_ctx + Hy41Ctx.pf_chunk]
    call m_print_u64
    lea rdi, [s_hdr_eng]
    call m_print
    mov edi, [g_ctx + Hy41Ctx.engram_active_mask]
    call m_print_u64
    lea rdi, [s_hdr_pp2]
    call m_print
    mov edi, [g_ctx + Hy41Ctx.pp2]
    call m_print_u64
    lea rdi, [s_hdr_dfly]
    call m_print
    mov edi, [g_ctx + Hy41Ctx.dfly_active]
    call m_print_u64
    lea rdi, [s_nl]
    call m_print

    cmp dword [g_ctx + Hy41Ctx.ws_active], 0
    je .start_out
    lea rdi, [g_ctx + Hy41Ctx.ws]
    call ws_print_banner

.start_out:
    lea rdi, [s_hdr_out]
    call m_print

    ; === REQUEST TIMING START (excludes model load.) ===
    call m_now_ns
    mov [rsp + 40], rax             ; t_req_start

    ; --- Prefill prompt in chunks of pf_chunk (last chunk has want_logits = 1) ---
    xor ebx, ebx                    ; cur_pos = 0
    mov r14d, [rsp + 64]            ; prompt_len
.pf_lp:
    cmp ebx, r14d
    jae .pf_done
    mov edx, r14d
    sub edx, ebx                    ; rem
    mov ecx, [g_ctx + Hy41Ctx.pf_chunk]
    cmp edx, ecx
    jbe .pf_sz_ok
    mov edx, ecx
.pf_sz_ok:
    xor r8d, r8d                    ; want_logits = 0
    lea eax, [ebx + edx]
    cmp eax, r14d
    jne .pf_call
    mov r8d, 1                      ; last chunk produces first generated token.
.pf_call:
    push rdx
    lea rdi, [g_ctx]
    lea rax, [g_prompt_ids]
    lea rsi, [rax + rbx*4]
    mov ecx, ebx                    ; pos0
    call hy41_step_batch
    pop rdx
    test eax, eax
    js .fail_step
    mov [rsp + 76], eax             ; next_tok (valid on last chunk)
    add ebx, edx
    jmp .pf_lp

.pf_done:
    mov [rsp + 72], ebx             ; cur_pos = prompt_len
    call m_now_ns
    mov [rsp + 48], rax             ; t_first_tok
    mov [rsp + 56], rax             ; t_last_tok (updated each decode step)
    mov dword [rsp + 68], 0         ; gen_cnt = 0
    mov dword [g_dfly_acc_slot], 0
    mov qword [g_spec_drafted], 0
    mov qword [g_spec_accepted], 0
    mov qword [g_spec_steps], 0

    ; --- Decode loop ---
.dec_lp:
    mov eax, [rsp + 68]
    cmp eax, [rsp + 24]             ; gen_cnt >= max_tokens?
    jae .gen_done
    mov ecx, [rsp + 76]             ; cur_tok
    ; Record & print token
    cmp eax, 4096
    jae .no_rec
    lea rdx, [g_gen_ids]
    mov [rdx + rax*4], ecx
.no_rec:
    inc dword [rsp + 68]

    ; Stop on EOS (120025) or <|hy_end|> in chat mode
    cmp ecx, HY41_EOS_ID
    je .gen_done
    cmp dword [rsp + 28], 0
    je .do_print_tok
    cmp ecx, [rsp + 36]
    je .gen_done

.do_print_tok:
    mov edi, ecx
    lea rsi, [g_dec_buf]
    mov edx, 512
    call dsv41_tok_decode
    test rax, rax
    jle .chk_more
    lea rdi, [g_dec_buf]
    mov rsi, rax
    call m_write_all

.chk_more:
    mov eax, [rsp + 68]
    cmp eax, [rsp + 24]
    jae .gen_done

    ; Use DFly2.1 speculative decode when active and >= 2 tokens remain
    cmp dword [g_ctx + Hy41Ctx.dfly_active], 0
    je .step_b1
    mov edx, [rsp + 24]
    sub edx, eax                    ; rem tokens needed (>= 1)
    cmp edx, 2
    jb .step_b1

    ; n_draft = min(dfly_max_draft, rem - 1)
    dec edx                         ; rem - 1 >= 1
    mov ecx, [g_ctx + Hy41Ctx.dfly_max_draft]
    cmp edx, ecx
    jbe .df_nd_ok
    mov edx, ecx
.df_nd_ok:
    mov r14d, edx                   ; r14d = n_draft (1..7)

    ; 1. Draft n_draft tokens -> g_dfly_block[0]=cur_tok, g_dfly_block[1..n_draft]
    lea rdi, [g_ctx]
    mov esi, [rsp + 76]             ; t1 = cur_tok
    mov edx, [rsp + 72]             ; cur_pos
    mov ecx, [g_dfly_acc_slot]      ; acc_slot
    mov r8d, r14d                   ; n_draft
    lea r9, [g_dfly_block]
    call hy41_dfly_draft
    test eax, eax
    js .fail_step

    ; 2. Target batched verify: B = n_draft + 1, want_logits = 2
    lea rdi, [g_ctx]
    lea rsi, [g_dfly_block]
    lea edx, [r14d + 1]             ; B = n_draft + 1
    mov ecx, [rsp + 72]             ; cur_pos
    mov r8d, 2                      ; want_logits = 2
    call hy41_step_batch
    test eax, eax
    js .fail_step

    ; 3. Exact greedy acceptance: count acc in 0..n_draft
    mov r12, [g_ctx + Hy41Ctx.dfly_out_ids_va] ; verify_ids[0..n_draft]
    lea r13, [g_dfly_block]
    xor ebx, ebx                    ; acc = 0
.df_acc_lp:
    cmp ebx, r14d
    jae .df_acc_done
    mov eax, [r12 + rbx*4]          ; verify_ids[acc]
    cmp eax, [r13 + rbx*4 + 4]      ; == draft[acc]?
    jne .df_acc_done
    inc ebx
    jmp .df_acc_lp
.df_acc_done:
    add [g_spec_drafted], r14
    add [g_spec_accepted], rbx
    inc qword [g_spec_steps]

    ; Advance cur_pos by acc + 1 and roll back indexer pooled counts
    lea eax, [ebx + 1]
    add [rsp + 72], eax
    mov [g_dfly_acc_slot], ebx      ; handover slot for next draft.
    lea rdi, [g_ctx]
    mov esi, [rsp + 72]
    call hy41_rollback_pos

    call m_now_ns
    mov [rsp + 56], rax             ; t_last_tok

    ; Emit verify_ids[0..acc-1] (accepted drafts), then set cur_tok = verify_ids[acc] (bonus)
    ; and let .dec_lp emit bonus token.
    xor r15d, r15d
.df_emit_lp:
    cmp r15d, ebx
    jae .df_bonus
    mov eax, [rsp + 68]
    cmp eax, [rsp + 24]
    jae .gen_done
    mov ecx, [r12 + r15*4]
    cmp eax, 4096
    jae .df_no_rec
    lea rdx, [g_gen_ids]
    mov [rdx + rax*4], ecx
.df_no_rec:
    inc dword [rsp + 68]
    cmp ecx, HY41_EOS_ID
    je .gen_done
    cmp dword [rsp + 28], 0
    je .df_pr
    cmp ecx, [rsp + 36]
    je .gen_done
.df_pr:
    mov edi, ecx
    lea rsi, [g_dec_buf]
    mov edx, 512
    call dsv41_tok_decode
    test rax, rax
    jle .df_em_nx
    lea rdi, [g_dec_buf]
    mov rsi, rax
    call m_write_all
.df_em_nx:
    inc r15d
    jmp .df_emit_lp

.df_bonus:
    mov eax, [r12 + rbx*4]          ; bonus token = verify_ids[acc]
    mov [rsp + 76], eax
    jmp .dec_lp

.step_b1:
    ; Step next token (B = 1, want_logits = 1)
    lea rdi, [g_ctx]
    lea rsi, [rsp + 76]             ; &cur_tok
    mov edx, 1
    mov ecx, [rsp + 72]             ; cur_pos
    mov r8d, 1
    call hy41_step_batch
    test eax, eax
    js .fail_step
    mov [rsp + 76], eax
    inc dword [rsp + 72]
    mov dword [g_dfly_acc_slot], 0
    call m_now_ns
    mov [rsp + 56], rax             ; t_last_tok
    jmp .dec_lp

.gen_done:
    ; Optional --dump-ids
    cmp dword [rsp + 32], 0
    je .print_bench
    lea rdi, [s_nl]
    call m_print
    lea rdi, [s_m_ids_hdr]
    call m_print
    xor ebx, ebx
.id_lp:
    cmp ebx, [rsp + 68]
    jae .print_bench
    lea rax, [g_gen_ids]
    mov edi, [rax + rbx*4]
    call m_print_u64
    lea rdi, [s_sp]
    call m_print
    inc ebx
    jmp .id_lp

.print_bench:
    lea rdi, [s_hdr_bench]
    call m_print

    ; ttft_ns = t_first_tok - t_req_start; wall_ns = t_last_tok - t_req_start; dec_ns = t_last_tok - t_first_tok
    mov r12, [rsp + 48]
    sub r12, [rsp + 40]             ; ttft_ns
    test r12, r12
    jnz .tt_ok
    mov r12, 1
.tt_ok:
    mov r13, [rsp + 56]
    sub r13, [rsp + 40]             ; wall_ns
    mov r14, [rsp + 56]
    sub r14, [rsp + 48]             ; dec_ns

    ; 1. Prefill tok/s = prompt_toks * 1e11 / ttft_ns (x100)
    lea rdi, [s_m_prefill]
    call m_print
    mov eax, [rsp + 64]
    mov rcx, 100000000000
    mul rcx
    div r12
    mov rdi, rax
    call m_print_fixed2
    lea rdi, [s_nl]
    call m_print

    ; 2. Decode tok/s = (gen_cnt - 1) * 1e11 / dec_ns (x100)
    lea rdi, [s_m_decode]
    call m_print
    mov eax, [rsp + 68]
    cmp eax, 1
    jbe .dec_zero
    test r14, r14
    jz .dec_zero
    dec eax
    mov rcx, 100000000000
    mul rcx
    div r14
    mov rdi, rax
    call m_print_fixed2
    jmp .dec_nl
.dec_zero:
    xor edi, edi
    call m_print_fixed2
.dec_nl:
    lea rdi, [s_nl]
    call m_print

    ; 3. TTFT (s) = ttft_ns / 1e7 (x100)
    lea rdi, [s_m_ttft]
    call m_print
    mov rax, r12
    xor edx, edx
    mov rcx, 10000000
    div rcx
    mov rdi, rax
    call m_print_fixed2
    lea rdi, [s_nl]
    call m_print

    ; 4. Wall time (s) = wall_ns / 1e7 (x100)
    lea rdi, [s_m_wall]
    call m_print
    mov rax, r13
    xor edx, edx
    mov rcx, 10000000
    div rcx
    mov rdi, rax
    call m_print_fixed2
    lea rdi, [s_nl]
    call m_print

    ; 5. Spec-decode hit rate (%)
    lea rdi, [s_m_spec_pfx]
    call m_print
    mov rcx, [g_spec_drafted]
    test rcx, rcx
    jz .spec_none
    mov rax, [g_spec_accepted]
    imul rax, rax, 10000
    xor edx, edx
    div rcx
    mov rdi, rax
    call m_print_fixed2
    lea rdi, [s_m_spec_open]
    call m_print
    mov rdi, [g_spec_accepted]
    call m_print_u64
    lea rdi, [s_m_spec_slash]
    call m_print
    mov rdi, [g_spec_drafted]
    call m_print_u64
    lea rdi, [s_m_spec_close]
    call m_print
    jmp .spec_done
.spec_none:
    lea rdi, [s_m_spec_dash]
    call m_print
.spec_done:

    ; 6. Peak memory (GiB)
    call m_read_vmhwm_kib           ; rax = host KiB
    imul rax, rax, 100
    shr rax, 20                     ; host_gib_x100 = KiB * 100 / 1048576
    mov r15, rax
    mov rax, [g_ctx + Hy41Ctx.total_gpu_bytes]
    imul rax, rax, 100
    shr rax, 30                     ; gpu_gib_x100
    mov rbx, rax
    lea rdi, [s_m_mem]
    call m_print
    mov rdi, rbx
    call m_print_fixed2
    lea rdi, [s_m_mem_gpu]
    call m_print
    mov rdi, rbx
    call m_print_fixed2
    lea rdi, [s_m_mem_host]
    call m_print
    mov rdi, r15
    call m_print_fixed2
    lea rdi, [s_m_mem_end]
    call m_print

    ; Token counts
    lea rdi, [s_m_toks]
    call m_print
    mov edi, [rsp + 64]
    call m_print_u64
    lea rdi, [s_m_gen]
    call m_print
    mov edi, [rsp + 68]
    call m_print_u64
    lea rdi, [s_nl]
    call m_print

    ; Stream & Engram stats
    cmp dword [g_ctx + Hy41Ctx.ws_active], 0
    je .pr_eng
    lea rdi, [g_ctx + Hy41Ctx.ws]
    lea rsi, [g_ws_stats]
    call ws_get_stats
    lea rdi, [s_st_pool_a]
    call m_print
    mov rdi, [g_ws_stats + WsStats.vram_hits]
    call m_print_u64
    lea rdi, [s_st_miss]
    call m_print
    mov rdi, [g_ws_stats + WsStats.vram_misses]
    call m_print_u64
    lea rdi, [s_st_evict]
    call m_print
    mov rdi, [g_ws_stats + WsStats.vram_evictions]
    call m_print_u64
    lea rdi, [s_nl]
    call m_print

    lea rdi, [s_st_pool_b]
    call m_print
    mov rdi, [g_ws_stats + WsStats.host_hits]
    call m_print_u64
    lea rdi, [s_st_miss]
    call m_print
    mov rdi, [g_ws_stats + WsStats.host_misses]
    call m_print_u64
    lea rdi, [s_st_evict]
    call m_print
    mov rdi, [g_ws_stats + WsStats.host_evictions]
    call m_print_u64
    lea rdi, [s_nl]
    call m_print

    lea rdi, [s_st_ssd]
    call m_print
    mov rdi, [g_ws_stats + WsStats.ssd_reads]
    call m_print_u64
    lea rdi, [s_nl]
    call m_print

.pr_eng:
    cmp dword [g_ctx + Hy41Ctx.engram_active_mask], 0
    je .pr_prof
    xor r12d, r12d
    xor r13d, r13d
    xor ecx, ecx
.es_lp:
    cmp ecx, 4
    jae .es_pr
    imul rax, rcx, Hy41EngramTable_size
    add r12, [g_ctx + Hy41Ctx.engram_tables + rax + Hy41EngramTable.hits]
    add r13, [g_ctx + Hy41Ctx.engram_tables + rax + Hy41EngramTable.ssd_reads]
    inc ecx
    jmp .es_lp
.es_pr:
    lea rdi, [s_st_eng_pfx]
    call m_print
    mov rdi, r12
    call m_print_u64
    lea rdi, [s_st_eng_ssd]
    call m_print
    mov rdi, r13
    call m_print_u64
    lea rdi, [s_nl]
    call m_print

.pr_prof:
    cmp dword [g_hy41_prof + Hy41Prof.enabled], 0
    je .cleanup_ok
    lea rdi, [s_prof_hdr]
    call m_print
    lea rdi, [s_prof_pf_calls]
    call m_print
    mov edi, [g_hy41_prof + Hy41Prof.pf_calls]
    call m_print_u64
    lea rdi, [s_prof_dec_calls]
    call m_print
    mov edi, [g_hy41_prof + Hy41Prof.dec_calls]
    call m_print_u64
    lea rdi, [s_nl]
    call m_print
    lea rdi, [s_prof_col]
    call m_print

    xor ebx, ebx
.pr_p_lp:
    cmp ebx, HY41_PROF_N_PHASES
    jae .cleanup_ok
    lea rax, [prof_names]
    mov rdi, [rax + rbx*8]
    call m_print
    lea rdi, [s_prof_sep]
    call m_print
    mov rax, [g_hy41_prof + Hy41Prof.pf_ns + rbx*8]
    xor edx, edx
    mov rcx, 10000                  ; ns -> ms*100
    div rcx
    mov rdi, rax
    call m_print_fixed2
    lea rdi, [s_prof_sep]
    call m_print
    mov rax, [g_hy41_prof + Hy41Prof.dec_ns + rbx*8]
    xor edx, edx
    mov rcx, 10000
    div rcx
    mov rdi, rax
    call m_print_fixed2
    lea rdi, [s_prof_sep]
    call m_print
    mov r12d, [g_hy41_prof + Hy41Prof.dec_calls]
    test r12d, r12d
    jz .pr_p_z
    mov rax, [g_hy41_prof + Hy41Prof.dec_ns + rbx*8]
    xor edx, edx
    div r12
    xor edx, edx
    mov rcx, 10000
    div rcx
    mov rdi, rax
    call m_print_fixed2
    jmp .pr_p_nl
.pr_p_z:
    xor edi, edi
    call m_print_fixed2
.pr_p_nl:
    lea rdi, [s_nl]
    call m_print
    inc ebx
    jmp .pr_p_lp

.cleanup_ok:
    lea rdi, [g_ctx]
    call hy41_ctx_fini
    call dsv41_tok_fini
    call kfd_fini
    xor edi, edi
    mov eax, HY41_SYS_exit_group
    syscall

.fail_pfile:
    lea rdi, [s_err_pfile]
    call m_print
    jmp .fail_exit
.fail_enc:
    lea rdi, [s_err_enc]
    call m_print
    jmp .fail_ctx
.fail_step:
    push rax
    lea rdi, [s_err_step]
    call m_print
    pop rdi
    call m_print_i64
    lea rdi, [s_nl]
    call m_print
.fail_ctx:
    lea rdi, [g_ctx]
    call hy41_ctx_fini
.fail_tok:
    call dsv41_tok_fini
.fail_kfd:
    call kfd_fini
.fail_exit:
    mov edi, 1
    mov eax, HY41_SYS_exit_group
    syscall

section .note.GNU-stack noalloc noexec nowrite progbits
