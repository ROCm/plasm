; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen38_stq/qwen38_main.asm
; Zero-Libc Static ELF64 CLI for Qwen3.8-Flash-Next-Sushi-STQ
; (gfx1201 R9700 2-hop WsEngine + gfx1151 Strix Halo 100% resident).
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"
%include "ws_bridge.inc"
%include "qwen38_engine.inc"

%define MAIN_MAX_PROMPT_TOKS    32768
%define MAIN_DEFAULT_MAX_TOKS   64

extern kfd_init
extern kfd_fini
extern ws_parse_env
extern ws_parse_arg
extern ws_resolve_opts
extern ws_print_banner
extern dsv41_tok_init
extern dsv41_tok_fini
extern dsv41_tok_encode
extern dsv41_tok_decode
extern q38_ctx_init
extern q38_ctx_fini
extern q38_forward_batch
extern q38_forward_verify
extern q38_prefill_prompt
extern q38_ring_commit
extern q38_mtp_draft
extern q38_prof_reset
extern q38_weights_get_stats

section .rodata

s_default_model:    db '/home/davidtai/plasm-work/models/Qwen3.8-Flash-Next-Sushi-STQ-2bpw',0
s_default_prompt:   db 'The capital of France is',0
s_nl:               db 10,0
s_proc_status:      db '/proc/self/status',0
s_vmhwm_key:        db 'VmHWM:',0

s_opt_model:        db '--model',0
s_opt_prompt:       db '--prompt',0
s_opt_prompt_file:  db '--prompt-file',0
s_opt_max_tokens:   db '--max-tokens',0
s_opt_max_seq:      db '--max-seq',0
s_opt_pf_chunk:     db '--pf-chunk',0
s_opt_no_ple:       db '--no-ple',0
s_opt_no_mtp:       db '--no-mtp',0
s_opt_mtp:          db '--mtp',0
s_opt_mtp_depth:    db '--mtp-depth',0
s_opt_no_hscr:      db '--no-head-screen',0
s_opt_smoke:        db '--smoke-layers',0
s_opt_chat:         db '--chat',0
s_opt_debug:        db '--debug-stats',0
s_opt_force_stream: db '--force-stream',0
s_opt_help:         db '--help',0
s_opt_h:            db '-h',0

s_chat_pre:         db '<|im_start|>user',10
s_chat_pre_len      equ $ - s_chat_pre
s_chat_suf:         db '<|im_end|>',10,'<|im_start|>assistant',10,'<think>',10,10,'</think>',10,10
s_chat_suf_len      equ $ - s_chat_suf

s_usage:
    db 'Usage: plasm-qwen38-stq [--model <dir>] [--prompt <text>|--prompt-file <path>]',10
    db '                        [--max-tokens <N>] [--max-seq <N>] [--pf-chunk <N>]',10
    db '                        [--chat] [--no-ple] [--mtp|--no-mtp] [--no-head-screen]',10
    db '                        [--smoke-layers <N>] [--force-stream] [--debug-stats]',10
    db '                        [--stream-mode <ram|ssd|unified>] [--stream-vram-gb <G>]',10
    db '                        [--stream-ram-gb <G>] [--stream-odirect] [--stream-promote <N>]',10,0

s_err_kfd:          db 'ERROR: kfd_init failed: ',0
s_err_tok:          db 'ERROR: tokenizer init failed: ',0
s_err_ctx:          db 'ERROR: q38_ctx_init failed: ',0
s_err_enc:          db 'ERROR: tokenize failed',10,0
s_err_fwd:          db 'ERROR: forward failed: ',0
s_err_pfile:        db 'ERROR: failed to read --prompt-file',10,0

s_hdr_q38:          db '[QWEN38-STQ] prompt_toks=',0
s_hdr_maxtok:       db ' max_tokens=',0
s_hdr_maxseq:       db ' max_seq=',0
s_hdr_pfc:          db ' pf_chunk=',0
s_hdr_ple:          db ' ple=',0
s_hdr_mtp:          db ' mtp=',0
s_hdr_res:          db ' resident=',0
s_hdr_hscr:         db ' head_screen=',0

s_stat_pfx:         db 10,'[QWEN38-STQ] prefill_toks=',0
s_stat_gen:         db ' gen_toks=',0
s_stat_ttft:        db ' ttft_ms=',0
s_stat_wall:        db ' wall_ms=',0
s_stat_pf_tps:      db ' prefill_tps=',0
s_stat_dec_tps:     db ' decode_tps=',0
s_stat_gpu_mib:     db ' gpu_mib=',0
s_stat_rss_mib:     db ' rss_hwm_mib=',0
s_stat_ws:          db '[QWEN38-STQ] ws vram_hits=',0
s_stat_wsm:         db ' vram_misses=',0
s_stat_h2d:         db ' h2d_copies=',0
s_stat_ssd:         db ' ssd_reads=',0
s_stat_ple:         db '[QWEN38-STQ] ple hits=',0
s_stat_plem:        db ' misses=',0
s_stat_mtp:         db '[QWEN38-STQ] mtp drafts=',0
s_stat_mtpa:        db ' accepts=',0
s_prof_pf:          db '[QWEN38-STQ] prof_pf_ms:',0
s_prof_dec:         db '[QWEN38-STQ] prof_dec_ms:',0
s_pb0:              db ' ple_io=',0
s_pb1:              db ' ple_gpu=',0
s_pb2:              db ' hc=',0
s_pb3:              db ' gdn_lin=',0
s_pb4:              db ' gdn_core=',0
s_pb5:              db ' attn_lin=',0
s_pb6:              db ' attn_core=',0
s_pb7:              db ' rtr_sh=',0
s_pb8:              db ' moe_ws=',0
s_pb9:              db ' moe_gpu=',0
s_pb10:             db ' lm_head=',0
s_pb11:             db ' embed=',0

section .bss
align 16
g_ctx:              resb Q38Ctx_size
g_cfg:              resb Q38InitCfg_size
g_ws_opts:          resb WsCliOpts_size
g_ws_stats:         resb WsStats_size
g_prompt_ids:       resd MAIN_MAX_PROMPT_TOKS
g_prompt_buf:       resb (256 * 1024)
g_chat_buf:         resb (256 * 1024 + 128)
g_dec_buf:          resb 4096
g_verify_ids:       resd 8
g_pred_ids:         resd 8
g_num_buf:          resb 64
g_proc_buf:         resb 4096

section .text
global _start

; ============================================================================
; Zero-libc print & parse helpers
; ============================================================================
m_now_ns:
    sub rsp, 24
    mov edi, Q38_CLOCK_MONOTONIC
    lea rsi, [rsp]
    mov eax, Q38_SYS_clock_gettime
    syscall
    mov rax, [rsp]
    imul rax, rax, 1000000000
    add rax, [rsp + 8]
    add rsp, 24
    ret

m_write_fd:
    ; (fd [edi], buf [rsi], len [rdx])
    push rbx
    push r12
    push r13
    mov ebx, edi
    mov r12, rsi
    mov r13, rdx
.lp:
    test r13, r13
    jz .done
    mov eax, Q38_SYS_write
    mov edi, ebx
    mov rsi, r12
    mov rdx, r13
    syscall
    cmp rax, 0
    jg .adv
    cmp rax, -Q38_EINTR
    je .lp
    jmp .done
.adv:
    add r12, rax
    sub r13, rax
    jmp .lp
.done:
    pop r13
    pop r12
    pop rbx
    ret

m_strlen:
    xor rax, rax
.lp:
    cmp byte [rdi + rax], 0
    je .done
    inc rax
    jmp .lp
.done:
    ret

m_print_fd:
    ; (fd [edi], zstr [rsi])
    push rdi
    push rsi
    mov rdi, rsi
    call m_strlen
    mov rdx, rax
    pop rsi
    pop rdi
    jmp m_write_fd

m_print_err:
    mov rsi, rdi
    mov edi, 2
    jmp m_print_fd

m_print_i64_fd:
    ; (fd [edi], val [rsi])
    push rbx
    push r12
    mov ebx, edi
    mov rax, rsi
    lea r12, [g_num_buf + 63]
    mov byte [r12], 0
    xor r8d, r8d                    ; neg
    test rax, rax
    jns .pos
    mov r8d, 1
    neg rax
.pos:
    mov rcx, 10
.dig:
    xor edx, edx
    div rcx
    add dl, '0'
    dec r12
    mov [r12], dl
    test rax, rax
    jnz .dig
    test r8d, r8d
    jz .out
    dec r12
    mov byte [r12], '-'
.out:
    lea rdx, [g_num_buf + 63]
    sub rdx, r12
    mov edi, ebx
    mov rsi, r12
    call m_write_fd
    pop r12
    pop rbx
    ret

m_print_tenths_fd:
    ; (fd [edi], val_x10 [rsi]) -> prints "val/10.val%10"
    push rbx
    push r12
    mov ebx, edi
    mov rax, rsi
    xor edx, edx
    mov rcx, 10
    div rcx
    mov r12, rdx                    ; tenths
    mov edi, ebx
    mov rsi, rax
    call m_print_i64_fd
    mov byte [g_num_buf], '.'
    add r12b, '0'
    mov [g_num_buf + 1], r12b
    mov edi, ebx
    lea rsi, [g_num_buf]
    mov edx, 2
    call m_write_fd
    pop r12
    pop rbx
    ret

m_streq:
    xor ecx, ecx
.lp:
    mov al, [rdi + rcx]
    cmp al, [rsi + rcx]
    jne .no
    test al, al
    jz .yes
    inc ecx
    jmp .lp
.yes:
    mov eax, 1
    ret
.no:
    xor eax, eax
    ret

m_parse_u64:
    xor rax, rax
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

; Read VmHWM (MiB) from /proc/self/status -> rax
m_read_vmhwm_mib:
    push rbx
    mov eax, Q38_SYS_open
    lea rdi, [s_proc_status]
    xor esi, esi
    xor edx, edx
    syscall
    test rax, rax
    js .zero
    mov ebx, eax
    mov eax, Q38_SYS_read
    mov edi, ebx
    lea rsi, [g_proc_buf]
    mov edx, 4095
    syscall
    push rax
    mov eax, Q38_SYS_close
    mov edi, ebx
    syscall
    pop rcx
    cmp rcx, 10
    jl .zero
    mov byte [g_proc_buf + rcx], 0
    ; Scan for "VmHWM:"
    xor r8d, r8d
.scan:
    cmp r8, rcx
    jae .zero
    cmp byte [g_proc_buf + r8 + 0], 'V'
    jne .nx
    cmp byte [g_proc_buf + r8 + 1], 'm'
    jne .nx
    cmp byte [g_proc_buf + r8 + 2], 'H'
    jne .nx
    cmp byte [g_proc_buf + r8 + 3], 'W'
    jne .nx
    cmp byte [g_proc_buf + r8 + 4], 'M'
    jne .nx
    cmp byte [g_proc_buf + r8 + 5], ':'
    jne .nx
    lea rdi, [g_proc_buf + r8 + 6]
.sp:
    mov al, [rdi]
    cmp al, ' '
    je .sp_nx
    cmp al, 9
    je .sp_nx
    jmp .parse_kb
.sp_nx:
    inc rdi
    jmp .sp
.parse_kb:
    call m_parse_u64
    shr rax, 10                     ; KiB -> MiB
    pop rbx
    ret
.nx:
    inc r8
    jmp .scan
.zero:
    xor eax, eax
    pop rbx
    ret

; ============================================================================
; _start: Linux ELF64 entry point (zero libc)
; ============================================================================
_start:
    ; Stack: [rsp]=argc, [rsp+8]=argv[0], ...
    mov r12, [rsp]                  ; argc
    lea r13, [rsp + 8]              ; argv
    and rsp, ~15
    sub rsp, 128
    ; Locals: [0]=model_dir [8]=prompt [16]=prompt_file [24]=max_tokens [28]=use_chat
    ; [32]=use_mtp_eval [40]=t_start [48]=t_first [56]=t_end [64]=n_prompt [68]=n_gen
    ; [72]=cur_pos [76]=next_tok

    ; Defaults
    lea rax, [s_default_model]
    mov [rsp + 0], rax
    lea rax, [s_default_prompt]
    mov [rsp + 8], rax
    mov qword [rsp + 16], 0
    mov dword [rsp + 24], MAIN_DEFAULT_MAX_TOKS
    mov dword [rsp + 28], 0
    mov dword [rsp + 32], 0

    ; Zero g_cfg & g_ws_opts
    lea rdi, [g_cfg]
    xor eax, eax
    mov ecx, Q38InitCfg_size
    rep stosb
    lea rdi, [g_ws_opts]
    xor eax, eax
    mov ecx, WsCliOpts_size
    rep stosb
    mov dword [g_ws_opts + WsCliOpts.use_odirect], -1
%ifdef GFX1151
    mov dword [g_ws_opts + WsCliOpts.is_unified], 1
    mov dword [g_cfg + Q38InitCfg.is_unified], 1
%else
    mov dword [g_ws_opts + WsCliOpts.is_unified], 0
    mov dword [g_cfg + Q38InitCfg.is_unified], 0
%endif

    ; Parse PLASM_STREAM_* env vars
    lea rdi, [g_ws_opts]
    call ws_parse_env

    ; Parse CLI args (i = 1..argc-1)
    mov r14, 1
.arg_lp:
    cmp r14, r12
    jae .args_done
    mov r15, [r13 + r14*8]          ; argv[i]

    ; Try ws_parse_arg first
    lea rdi, [g_ws_opts]
    mov rsi, r15
    xor edx, edx
    lea rax, [r14 + 1]
    cmp rax, r12
    jae .ws_no_nx
    mov rdx, [r13 + rax*8]
.ws_no_nx:
    call ws_parse_arg
    test eax, eax
    jz .chk_own
    add r14, rax
    jmp .arg_lp

.chk_own:
    mov rdi, r15
    lea rsi, [s_opt_help]
    call m_streq
    test eax, eax
    jnz .show_help
    mov rdi, r15
    lea rsi, [s_opt_h]
    call m_streq
    test eax, eax
    jnz .show_help

    mov rdi, r15
    lea rsi, [s_opt_model]
    call m_streq
    test eax, eax
    jz .c_prompt
    inc r14
    cmp r14, r12
    jae .args_done
    mov rax, [r13 + r14*8]
    mov [rsp + 0], rax
    inc r14
    jmp .arg_lp

.c_prompt:
    mov rdi, r15
    lea rsi, [s_opt_prompt]
    call m_streq
    test eax, eax
    jz .c_pfile
    inc r14
    cmp r14, r12
    jae .args_done
    mov rax, [r13 + r14*8]
    mov [rsp + 8], rax
    inc r14
    jmp .arg_lp

.c_pfile:
    mov rdi, r15
    lea rsi, [s_opt_prompt_file]
    call m_streq
    test eax, eax
    jz .c_maxtok
    inc r14
    cmp r14, r12
    jae .args_done
    mov rax, [r13 + r14*8]
    mov [rsp + 16], rax
    inc r14
    jmp .arg_lp

.c_maxtok:
    mov rdi, r15
    lea rsi, [s_opt_max_tokens]
    call m_streq
    test eax, eax
    jz .c_maxseq
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14*8]
    call m_parse_u64
    mov [rsp + 24], eax
    inc r14
    jmp .arg_lp

.c_maxseq:
    mov rdi, r15
    lea rsi, [s_opt_max_seq]
    call m_streq
    test eax, eax
    jz .c_pfc
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14*8]
    call m_parse_u64
    mov [g_cfg + Q38InitCfg.max_seq], eax
    inc r14
    jmp .arg_lp

.c_pfc:
    mov rdi, r15
    lea rsi, [s_opt_pf_chunk]
    call m_streq
    test eax, eax
    jz .c_nople
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14*8]
    call m_parse_u64
    mov [g_cfg + Q38InitCfg.pf_chunk], eax
    inc r14
    jmp .arg_lp

.c_nople:
    mov rdi, r15
    lea rsi, [s_opt_no_ple]
    call m_streq
    test eax, eax
    jz .c_nomtp
    mov dword [g_cfg + Q38InitCfg.no_ple], 1
    inc r14
    jmp .arg_lp

.c_nomtp:
    mov rdi, r15
    lea rsi, [s_opt_no_mtp]
    call m_streq
    test eax, eax
    jz .c_mtp
    mov dword [g_cfg + Q38InitCfg.no_mtp], 1
    inc r14
    jmp .arg_lp

.c_mtp:
    mov rdi, r15
    lea rsi, [s_opt_mtp]
    call m_streq
    test eax, eax
    jz .c_mtp_d
    mov dword [rsp + 32], 1
    cmp dword [g_cfg + Q38InitCfg.mtp_depth], 0
    jne .mtp_d_set
    mov dword [g_cfg + Q38InitCfg.mtp_depth], 1
.mtp_d_set:
    inc r14
    jmp .arg_lp

.c_mtp_d:
    mov rdi, r15
    lea rsi, [s_opt_mtp_depth]
    call m_streq
    test eax, eax
    jz .c_nohscr
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14*8]
    call m_parse_u64
    mov [g_cfg + Q38InitCfg.mtp_depth], eax
    test eax, eax
    jz .mtp_d_off
    mov dword [rsp + 32], 1
    jmp .mtp_d_nx
.mtp_d_off:
    mov dword [rsp + 32], 0
.mtp_d_nx:
    inc r14
    jmp .arg_lp

.c_nohscr:
    mov rdi, r15
    lea rsi, [s_opt_no_hscr]
    call m_streq
    test eax, eax
    jz .c_smoke
    mov dword [g_cfg + Q38InitCfg.no_head_screen], 1
    inc r14
    jmp .arg_lp

.c_smoke:
    mov rdi, r15
    lea rsi, [s_opt_smoke]
    call m_streq
    test eax, eax
    jz .c_chat
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14*8]
    call m_parse_u64
    mov [g_cfg + Q38InitCfg.smoke_layers], eax
    inc r14
    jmp .arg_lp

.c_chat:
    mov rdi, r15
    lea rsi, [s_opt_chat]
    call m_streq
    test eax, eax
    jz .c_dbg
    mov dword [rsp + 28], 1
    inc r14
    jmp .arg_lp

.c_dbg:
    mov rdi, r15
    lea rsi, [s_opt_debug]
    call m_streq
    test eax, eax
    jz .c_fstr
    mov dword [g_cfg + Q38InitCfg.debug_stats], 1
    inc r14
    jmp .arg_lp

.c_fstr:
    mov rdi, r15
    lea rsi, [s_opt_force_stream]
    call m_streq
    test eax, eax
    jz .arg_skip
    mov dword [g_cfg + Q38InitCfg.force_stream], 1
    inc r14
    jmp .arg_lp

.arg_skip:
    inc r14
    jmp .arg_lp

.show_help:
    lea rdi, [s_usage]
    call m_print_err
    mov eax, Q38_SYS_exit
    xor edi, edi
    syscall

.args_done:
    ; Resolve WsCliOpts -> Q38InitCfg
    lea rdi, [g_ws_opts]
    mov rsi, (30 * 1024 * 1024 * 1024) ; ~30 GiB routed experts
    call ws_resolve_opts

    mov rax, [rsp + 0]
    mov [g_cfg + Q38InitCfg.pack_dir], rax
    mov eax, [g_ws_opts + WsCliOpts.mode]
    mov [g_cfg + Q38InitCfg.ws_mode], eax
    mov rax, [g_ws_opts + WsCliOpts.vram_bytes]
    mov [g_cfg + Q38InitCfg.pool_a_bytes], rax
    mov rax, [g_ws_opts + WsCliOpts.ram_bytes]
    mov [g_cfg + Q38InitCfg.pool_b_bytes], rax
    mov eax, [g_ws_opts + WsCliOpts.promote_thresh]
    mov [g_cfg + Q38InitCfg.promote_thresh], eax
    mov eax, [g_ws_opts + WsCliOpts.use_odirect]
    cmp eax, -1
    jne .od_ok
    xor eax, eax
.od_ok:
    mov [g_cfg + Q38InitCfg.use_odirect], eax

    ; 1. Read optional --prompt-file
    mov rdi, [rsp + 16]
    test rdi, rdi
    jz .got_prompt
    mov eax, Q38_SYS_open
    xor esi, esi
    xor edx, edx
    syscall
    test rax, rax
    js .fail_pfile
    mov ebx, eax
    mov eax, Q38_SYS_read
    mov edi, ebx
    lea rsi, [g_prompt_buf]
    mov edx, (256 * 1024 - 1)
    syscall
    push rax
    mov eax, Q38_SYS_close
    mov edi, ebx
    syscall
    pop rax
    test rax, rax
    js .fail_pfile
    mov byte [g_prompt_buf + rax], 0
    lea rax, [g_prompt_buf]
    mov [rsp + 8], rax
.got_prompt:

    ; Wrap with chat template if --chat
    mov rsi, [rsp + 8]
    mov rdi, rsi
    call m_strlen
    mov r15, rax                    ; prompt_len
    cmp dword [rsp + 28], 0
    je .prompt_ready
    lea rdi, [g_chat_buf]
    lea rsi, [s_chat_pre]
    mov rcx, s_chat_pre_len
    rep movsb
    mov rsi, [rsp + 8]
    mov rcx, r15
    rep movsb
    lea rsi, [s_chat_suf]
    mov rcx, s_chat_suf_len
    rep movsb
    mov byte [rdi], 0
    lea rax, [g_chat_buf]
    mov [rsp + 8], rax
    add r15, (s_chat_pre_len + s_chat_suf_len)
.prompt_ready:

    ; 2. Initialize KFD runtime
    call kfd_init
    test rax, rax
    js .fail_kfd

    ; 3. Initialize HuggingFace tokenizer.json
    mov rdi, [rsp + 0]
    call dsv41_tok_init
    test eax, eax
    js .fail_tok

    ; 4. Tokenize prompt
    mov rdi, [rsp + 8]
    mov rsi, r15
    lea rdx, [g_prompt_ids]
    mov ecx, MAIN_MAX_PROMPT_TOKS
    call dsv41_tok_encode
    test rax, rax
    jle .fail_enc
    mov [rsp + 64], eax             ; n_prompt

    ; 5. Initialize Q38Ctx (loads weights + 2-hop WsEngine or 100% resident)
    lea rdi, [g_ctx]
    lea rsi, [g_cfg]
    call q38_ctx_init
    test eax, eax
    js .fail_ctx

    ; Print concise startup header to stderr
    lea rdi, [s_hdr_q38]
    call m_print_err
    mov edi, 2
    mov esi, [rsp + 64]
    call m_print_i64_fd
    lea rdi, [s_hdr_maxtok]
    call m_print_err
    mov edi, 2
    mov esi, [rsp + 24]
    call m_print_i64_fd
    lea rdi, [s_hdr_maxseq]
    call m_print_err
    mov edi, 2
    mov esi, [g_ctx + Q38Ctx.max_seq]
    call m_print_i64_fd
    lea rdi, [s_hdr_pfc]
    call m_print_err
    mov edi, 2
    mov esi, [g_ctx + Q38Ctx.pf_chunk]
    call m_print_i64_fd
    lea rdi, [s_hdr_ple]
    call m_print_err
    mov edi, 2
    mov esi, [g_ctx + Q38Ctx.ple_active]
    call m_print_i64_fd
    lea rdi, [s_hdr_mtp]
    call m_print_err
    mov edi, 2
    mov esi, [g_ctx + Q38Ctx.mtp_active]
    call m_print_i64_fd
    lea rdi, [s_hdr_res]
    call m_print_err
    mov edi, 2
    mov esi, [g_ctx + Q38Ctx.weights + Q38Weights.resident_experts]
    call m_print_i64_fd
    lea rdi, [s_hdr_hscr]
    call m_print_err
    mov edi, 2
    mov esi, [g_ctx + Q38Ctx.head_screen_active]
    call m_print_i64_fd
    lea rdi, [s_nl]
    call m_print_err

    ; ========================================================================
    ; 6. Prefill (Layer-Major for n_prompt > pf_chunk, exact logits on final token)
    ; ========================================================================
    lea rdi, [g_ctx]
    call q38_prof_reset
    call m_now_ns
    mov [rsp + 40], rax             ; t_start_ns

    lea rdi, [g_ctx]
    lea rsi, [g_prompt_ids]
    mov edx, [rsp + 64]             ; n_prompt
    call q38_prefill_prompt
    test rax, rax
    js .fail_fwd
    mov [rsp + 76], eax             ; next_tok
    mov eax, [rsp + 64]
    mov [rsp + 72], eax             ; cur_pos = n_prompt

    call m_now_ns
    mov [rsp + 48], rax             ; t_first_ns (TTFT)
    mov dword [rsp + 68], 0         ; n_gen = 0
    cmp dword [g_ctx + Q38Ctx.debug_stats], 0
    je .after_pf_prof
    lea rdi, [s_prof_pf]
    call m_print_prof
    lea rdi, [g_ctx]
    call q38_prof_reset
.after_pf_prof:

    ; ========================================================================
    ; 7. Decode loop (greedy, with TRUE speculative MTP-1..3 verification!)
    ;    [rsp+76] = pending/last token, r15d = xhc_slot_idx (0 initially)
    ; ========================================================================
    xor r15d, r15d                  ; xhc_slot = 0 after prefill
    ; Emit first generated token from prefill (if max_tokens > 0)
    mov eax, [rsp + 68]
    cmp eax, [rsp + 24]
    jae .dec_done
    mov ebx, [rsp + 76]
    inc dword [rsp + 68]
    mov edi, ebx
    lea rsi, [g_dec_buf]
    mov edx, 4096
    call dsv41_tok_decode
    test rax, rax
    jle .first_eos
    mov edi, 1
    lea rsi, [g_dec_buf]
    mov rdx, rax
    call m_write_fd
.first_eos:
    cmp ebx, Q38_EOS_ID
    je .dec_done
    cmp ebx, Q38_BOS_ID
    je .dec_done

.dec_loop:
    mov eax, [rsp + 68]
    cmp eax, [rsp + 24]             ; n_gen >= max_tokens?
    jae .dec_done

    ; Check if TRUE speculative MTP verify should run:
    ; requires --mtp ([rsp+32] != 0), ctx.mtp_active != 0, ctx.mtp_depth > 0,
    ; and at least 2 tokens remaining before max_tokens & max_seq.
    cmp dword [rsp + 32], 0
    je .dec_b1
    cmp dword [g_ctx + Q38Ctx.mtp_active], 0
    je .dec_b1
    mov r14d, [g_ctx + Q38Ctx.mtp_depth] ; K = mtp_depth (1..3)
    test r14d, r14d
    jz .dec_b1

    ; Clamp K <= (max_tokens - n_gen - 1) and K <= (max_seq - cur_pos - 1)
    mov eax, [rsp + 24]
    sub eax, [rsp + 68]
    dec eax                         ; max_drafts_by_gen = rem_gen - 1
    jle .dec_b1
    cmp r14d, eax
    cmova r14d, eax
    mov eax, [g_ctx + Q38Ctx.max_seq]
    sub eax, [rsp + 72]
    dec eax                         ; max_drafts_by_seq = rem_seq - 1
    jle .dec_b1
    cmp r14d, eax
    cmova r14d, eax

    ; Build verify_ids[0] = last_tok (ebx) and draft K tokens d_0..d_{K-1}
    mov [g_verify_ids + 0], ebx
    xor r12d, r12d                  ; j = 0..K-1
    mov r13d, ebx                   ; prev_tok for draft
    mov ecx, r15d                   ; xhc_slot for j==0
.draft_lp:
    cmp r12d, r14d
    jae .draft_done
    push rcx
    lea rdi, [g_ctx]
    mov esi, r13d
    mov edx, [rsp + 72 + 8]         ; cur_pos (+8 for push)
    add edx, r12d                   ; pos = cur_pos + j
    ; ecx = xhc_slot (r15d for j==0, 7 for j>=1)
    call q38_mtp_draft
    pop rcx
    test rax, rax
    js .dec_b1
    mov [g_verify_ids + 4 + r12*4], eax
    mov r13d, eax
    mov ecx, 7                      ; chain slot for subsequent drafts
    inc r12d
    jmp .draft_lp
.draft_done:

    ; Run batched speculative verification B = K + 1 tokens in ONE forward pass!
    lea rdi, [g_ctx]
    lea rsi, [g_verify_ids]
    lea edx, [r14d + 1]             ; B = K + 1
    mov ecx, [rsp + 72]             ; pos0 = cur_pos
    lea r8, [g_pred_ids]
    call q38_forward_verify
    test eax, eax
    js .fail_fwd

    ; Count consecutive accepted drafts a in 0..K
    xor r12d, r12d                  ; a = 0
.cmp_lp:
    cmp r12d, r14d
    jae .cmp_done
    mov eax, [g_pred_ids + r12*4]
    cmp eax, [g_verify_ids + 4 + r12*4]
    jne .cmp_done
    inc r12d
    jmp .cmp_lp
.cmp_done:
    ; Update MTP telemetry (drafts += K, accepts += a)
    mov eax, r14d
    add [g_ctx + Q38Ctx.mtp_drafts], rax
    mov eax, r12d
    add [g_ctx + Q38Ctx.mtp_accepts], rax

    ; O(1) zero-copy state ring commit/rollback
    lea rdi, [g_ctx]
    mov esi, r12d                   ; a
    call q38_ring_commit

    ; Advance cur_pos += (a + 1), xhc_slot = a
    lea eax, [r12d + 1]
    add [rsp + 72], eax
    mov r15d, r12d                  ; xhc_slot = a

    ; Emit tokens pred_ids[0 .. a] (which are d_0..d_{a-1} + bonus pred_ids[a])!
    xor r13d, r13d                  ; k = 0..a
.emit_lp:
    cmp r13d, r12d
    ja .emit_done
    mov eax, [rsp + 68]
    cmp eax, [rsp + 24]
    jae .dec_done
    mov ebx, [g_pred_ids + r13*4]
    inc dword [rsp + 68]

    mov edi, ebx
    lea rsi, [g_dec_buf]
    mov edx, 4096
    call dsv41_tok_decode
    test rax, rax
    jle .emit_eos
    mov edi, 1
    lea rsi, [g_dec_buf]
    mov rdx, rax
    call m_write_fd
.emit_eos:
    cmp ebx, Q38_EOS_ID
    je .dec_done
    cmp ebx, Q38_BOS_ID
    je .dec_done
    inc r13d
    jmp .emit_lp
.emit_done:
    ; ebx holds pred_ids[a] (the new last_tok!)
    mov [rsp + 76], ebx
    jmp .dec_loop

    ; --- Standard B=1 decode step (--no-mtp or final single token) ---
.dec_b1:
    mov [g_prompt_ids], ebx
    lea rdi, [g_ctx]
    lea rsi, [g_prompt_ids]
    mov edx, 1
    mov ecx, [rsp + 72]
    mov r8d, 1
    call q38_forward_batch
    test rax, rax
    js .fail_fwd
    mov ebx, eax
    mov [rsp + 76], ebx
    inc dword [rsp + 72]
    xor r15d, r15d                  ; xhc_slot = 0

    inc dword [rsp + 68]
    mov edi, ebx
    lea rsi, [g_dec_buf]
    mov edx, 4096
    call dsv41_tok_decode
    test rax, rax
    jle .b1_eos
    mov edi, 1
    lea rsi, [g_dec_buf]
    mov rdx, rax
    call m_write_fd
.b1_eos:
    cmp ebx, Q38_EOS_ID
    je .dec_done
    cmp ebx, Q38_BOS_ID
    je .dec_done
    jmp .dec_loop

.dec_done:
    call m_now_ns
    mov [rsp + 56], rax             ; t_end_ns
    cmp dword [g_ctx + Q38Ctx.debug_stats], 0
    je .after_dec_prof
    lea rdi, [s_prof_dec]
    call m_print_prof
.after_dec_prof:

    ; ========================================================================
    ; 8. Print 6-column benchmark summary to stderr
    ; ========================================================================
    ; ttft_ns = t_first - t_start; wall_ns = t_end - t_start; dec_ns = t_end - t_first
    mov r12, [rsp + 48]
    sub r12, [rsp + 40]             ; ttft_ns
    test r12, r12
    jnz .ttft_nz
    mov r12, 1
.ttft_nz:
    mov r13, [rsp + 56]
    sub r13, [rsp + 40]             ; wall_ns
    mov r14, [rsp + 56]
    sub r14, [rsp + 48]             ; dec_ns

    lea rdi, [s_stat_pfx]
    call m_print_err
    mov edi, 2
    mov esi, [rsp + 64]
    call m_print_i64_fd

    lea rdi, [s_stat_gen]
    call m_print_err
    mov edi, 2
    mov esi, [rsp + 68]
    call m_print_i64_fd

    ; ttft_ms (tenths) = ttft_ns / 100000
    lea rdi, [s_stat_ttft]
    call m_print_err
    mov rax, r12
    xor edx, edx
    mov rcx, 100000
    div rcx
    mov edi, 2
    mov rsi, rax
    call m_print_tenths_fd

    ; wall_ms (tenths) = wall_ns / 100000
    lea rdi, [s_stat_wall]
    call m_print_err
    mov rax, r13
    xor edx, edx
    mov rcx, 100000
    div rcx
    mov edi, 2
    mov rsi, rax
    call m_print_tenths_fd

    ; prefill_tps (tenths) = n_prompt * 1e10 / ttft_ns
    lea rdi, [s_stat_pf_tps]
    call m_print_err
    mov eax, [rsp + 64]
    mov rcx, 10000000000
    mul rcx
    div r12
    mov edi, 2
    mov rsi, rax
    call m_print_tenths_fd

    ; decode_tps (tenths) = (n_gen - 1) * 1e10 / dec_ns
    lea rdi, [s_stat_dec_tps]
    call m_print_err
    mov eax, [rsp + 68]
    cmp eax, 1
    jbe .dec_zero
    test r14, r14
    jz .dec_zero
    dec eax
    mov rcx, 10000000000
    mul rcx
    div r14
    jmp .dec_pr
.dec_zero:
    xor eax, eax
.dec_pr:
    mov edi, 2
    mov rsi, rax
    call m_print_tenths_fd

    ; GPU MiB & RSS HWM MiB
    lea rdi, [s_stat_gpu_mib]
    call m_print_err
    mov rsi, [g_ctx + Q38Ctx.ctx_gpu_bytes]
    shr rsi, 20
    mov edi, 2
    call m_print_i64_fd

    lea rdi, [s_stat_rss_mib]
    call m_print_err
    call m_read_vmhwm_mib
    mov edi, 2
    mov rsi, rax
    call m_print_i64_fd
    lea rdi, [s_nl]
    call m_print_err

    ; Optional WsEngine stats
    lea rdi, [g_ctx + Q38Ctx.weights]
    lea rsi, [g_ws_stats]
    call q38_weights_get_stats
    test eax, eax
    jz .chk_ple_st
    lea rdi, [s_stat_ws]
    call m_print_err
    mov edi, 2
    mov rsi, [g_ws_stats + WsStats.vram_hits]
    call m_print_i64_fd
    lea rdi, [s_stat_wsm]
    call m_print_err
    mov edi, 2
    mov rsi, [g_ws_stats + WsStats.vram_misses]
    call m_print_i64_fd
    lea rdi, [s_stat_h2d]
    call m_print_err
    mov edi, 2
    mov rsi, [g_ws_stats + WsStats.h2d_copies]
    call m_print_i64_fd
    lea rdi, [s_stat_ssd]
    call m_print_err
    mov edi, 2
    mov rsi, [g_ws_stats + WsStats.ssd_reads]
    call m_print_i64_fd
    lea rdi, [s_nl]
    call m_print_err

.chk_ple_st:
    cmp dword [g_ctx + Q38Ctx.ple_active], 0
    je .chk_mtp_st
    lea rdi, [s_stat_ple]
    call m_print_err
    mov edi, 2
    mov rsi, [g_ctx + Q38Ctx.weights + Q38Weights.ple_table + Q38PleTable.hits]
    call m_print_i64_fd
    lea rdi, [s_stat_plem]
    call m_print_err
    mov edi, 2
    mov rsi, [g_ctx + Q38Ctx.weights + Q38Weights.ple_table + Q38PleTable.misses]
    call m_print_i64_fd
    lea rdi, [s_nl]
    call m_print_err

.chk_mtp_st:
    mov rsi, [g_ctx + Q38Ctx.mtp_drafts]
    test rsi, rsi
    jz .cleanup
    lea rdi, [s_stat_mtp]
    call m_print_err
    mov edi, 2
    mov rsi, [g_ctx + Q38Ctx.mtp_drafts]
    call m_print_i64_fd
    lea rdi, [s_stat_mtpa]
    call m_print_err
    mov edi, 2
    mov rsi, [g_ctx + Q38Ctx.mtp_accepts]
    call m_print_i64_fd
    lea rdi, [s_nl]
    call m_print_err

.cleanup:
    lea rdi, [g_ctx]
    call q38_ctx_fini
    call dsv41_tok_fini
    call kfd_fini
    mov eax, Q38_SYS_exit
    xor edi, edi
    syscall

.fail_pfile:
    lea rdi, [s_err_pfile]
    call m_print_err
    jmp .die
.fail_kfd:
    push rax
    lea rdi, [s_err_kfd]
    call m_print_err
    pop rsi
    mov edi, 2
    call m_print_i64_fd
    lea rdi, [s_nl]
    call m_print_err
    jmp .die
.fail_tok:
    push rax
    lea rdi, [s_err_tok]
    call m_print_err
    pop rsi
    mov edi, 2
    call m_print_i64_fd
    lea rdi, [s_nl]
    call m_print_err
    jmp .die
.fail_enc:
    lea rdi, [s_err_enc]
    call m_print_err
    jmp .die
.fail_ctx:
    push rax
    lea rdi, [s_err_ctx]
    call m_print_err
    pop rsi
    mov edi, 2
    call m_print_i64_fd
    lea rdi, [s_nl]
    call m_print_err
    jmp .die
.fail_fwd:
    push rax
    lea rdi, [s_err_fwd]
    call m_print_err
    pop rsi
    mov edi, 2
    call m_print_i64_fd
    lea rdi, [s_nl]
    call m_print_err
.die:
    mov eax, Q38_SYS_exit
    mov edi, 1
    syscall

; m_print_prof(label [rdi]) - prints g_ctx.prof_ns[0..11] in tenths of ms
m_print_prof:
    push rbx
    push r12
    call m_print_err
%macro PR_PB 2
    lea rdi, [%1]
    call m_print_err
    mov rax, [g_ctx + Q38Ctx.prof_ns + (%2)*8]
    xor edx, edx
    mov rcx, 100000
    div rcx
    mov edi, 2
    mov rsi, rax
    call m_print_tenths_fd
%endmacro
    PR_PB s_pb0,  0
    PR_PB s_pb1,  1
    PR_PB s_pb2,  2
    PR_PB s_pb3,  3
    PR_PB s_pb4,  4
    PR_PB s_pb5,  5
    PR_PB s_pb6,  6
    PR_PB s_pb7,  7
    PR_PB s_pb8,  8
    PR_PB s_pb9,  9
    PR_PB s_pb10, 10
    PR_PB s_pb11, 11
    lea rdi, [s_nl]
    call m_print_err
    pop r12
    pop rbx
    ret
