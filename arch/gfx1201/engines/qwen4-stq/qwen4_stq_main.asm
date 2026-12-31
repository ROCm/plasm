; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen4-stq/qwen4_stq_main.asm
; Zero-Libc CLI Entrypoint & MTP Speculative Decode Driver for Qwen4-35B-A3B STQ
; ============================================================================

bits 64
default rel

%include "kfd_consts.inc"
%include "qwen4_stq_consts.inc"
%include "ws_bridge.inc"

extern kfd_init
extern kfd_print_str
extern kfd_print_hex64
extern ws_parse_env
extern ws_parse_arg
extern ws_resolve_opts
extern qwen4_stq_load_model
extern qwen4_stq_tok_load
extern qwen4_stq_ctx_init
extern qwen4_stq_reset_state
extern qwen4_stq_prefill_init
extern qwen4_stq_prefill_chunk
extern qwen4_stq_prefill_super
extern qwen4_stq_forward_b1
extern qwen4_stq_mtp_step
extern qwen4_stq_verify_b4
extern qwen4_stq_commit_slot
extern qwen4_stq_prof_mark
extern qwen4_stq_prof_acc
extern qwen4_stq_ws_get_stats
extern qwen4_stq_ws_fini
extern tok_encode_raw
extern tok_encode_chat_prompt
extern tok_print

extern g_state
extern g_tok_hist_ptr
extern g_has_mtp
extern g_has_ple
extern g_vram_weights_bytes
extern g_total_gpu_bytes
extern g_ctx_max_seq
extern g_tok_im_end
extern g_profile
extern g_prof_ns
extern g_ws_opts
extern g_ws_no_promote
extern g_ws_explicit_mode
extern g_ws_active
extern g_ws_mode
extern g_ws_pool_a_bytes
extern g_ws_pool_b_bytes

%define MAX_PROMPT_FILE_BYTES   (16 * 1024 * 1024)

section .rodata
s_opt_model:        db '--model',0
s_opt_prompt:       db '--prompt',0
s_opt_pfile:        db '--prompt-file',0
s_opt_pids:         db '--prompt-ids',0
s_opt_chat:         db '--chat',0
s_opt_maxtok:       db '--max-tokens',0
s_opt_maxseq:       db '--max-seq',0
s_opt_mtp:          db '--mtp',0
s_opt_nomtp:        db '--no-mtp',0
s_opt_mtpdepth:     db '--mtp-depth',0
s_opt_nopf:         db '--no-prefill',0
s_opt_noscr:        db '--no-head-screen',0
s_opt_printids:     db '--print-ids',0
s_opt_igeos:        db '--ignore-eos',0
s_opt_prof:         db '--profile',0
s_opt_smode:        db '--stream-mode',0
s_opt_sprom:        db '--stream-promote',0
s_val_auto:         db 'auto',0
s_val_2hop:         db '2hop',0
s_val_zero:         db '0',0
s_opt_help:         db '--help',0
s_opt_h:            db '-h',0

s_def_prompt:       db 'The capital of France is',0
s_proc_status:      db '/proc/self/status',0
s_vmhwm:            db 'VmHWM:',0

m_usage:
    db 'Usage: plasm-qwen4-stq --model <dir> [options]',10
    db '  --prompt <text>       Input prompt string',10
    db '  --prompt-file <path>  Read prompt text from file',10
    db '  --prompt-ids <a,b,..> Raw comma-separated token IDs',10
    db '  --chat                Wrap prompt in Qwen4 chat template',10
    db '  --max-tokens <N>      Max generated tokens (default 64)',10
    db '  --max-seq <N>         Context length (default 32768)',10
    db '  --mtp / --no-mtp      Enable/disable MTP speculative decode',10
    db '  --mtp-depth <1..3>    Draft tokens per verify round (default 3)',10
    db '  --no-prefill          Sequential B=1 prompt ingestion',10
    db '  --no-head-screen      Full-vocab STQ lm_head (no 2-bit screen)',10
    db '  --print-ids           Print [id] before each token',10
    db '  --ignore-eos          Do not stop early on EOS / im_end',10
    db '  --stream-vram-gb <N>  Pool A VRAM cache budget in GiB (gfx1201)',10
    db '  --stream-ram-gb <N>   Pool B RAM/Unified cache budget in GiB',10
    db '  --stream-mode <M>     auto | ram | 2hop | ssd | unified',10
    db '  --stream-odirect      Enable O_DIRECT for SSD reads',10
    db '  --stream-promote <N>  0=no Pool A promote, >=1 LFU threshold',10,0

m_err_model:        db '[QWEN4-STQ] ERROR: --model <dir> is required',10,0
m_err_kfd:          db '[QWEN4-STQ] ERROR: kfd_init failed',10,0
m_err_pfile:        db '[QWEN4-STQ] ERROR: cannot open --prompt-file',10,0
m_err_empty:        db '[QWEN4-STQ] ERROR: empty prompt',10,0
m_err_seq:          db '[QWEN4-STQ] ERROR: prompt + max_tokens exceeds --max-seq',10,0

m_st_hdr:           db 10,'[QWEN4-STQ] STATS ',0
m_st_ptok:          db 'prompt_tok=',0
m_st_gtok:          db ' gen_tok=',0
m_st_pf:            db ' prefill_tok_s=',0
m_st_dec:           db ' decode_tok_s=',0
m_st_ttft:          db ' ttft_s=',0
m_st_wall:          db ' wall_s=',0
m_st_hit:           db ' spec_hit_pct=',0
m_st_dash:          db '-',0
m_st_drf:           db ' (acc=',0
m_st_sl:            db '/',0
m_st_rp:            db ')',0
m_st_gpu:           db ' gpu_mib=',0
m_st_rss:           db ' host_hwm_mib=',0
m_st_nl:            db 10,0
m_ws_hdr:           db '[QWEN4-STQ] STREAM mode=',0
m_ws_pa:            db ' pool_a_mib=',0
m_ws_pb:            db ' pool_b_mib=',0
m_ws_vh:            db ' vram_hit=',0
m_ws_vm:            db ' vram_miss=',0
m_ws_vp:            db ' vram_hit_pct=',0
m_ws_hh:            db ' host_hit=',0
m_ws_hm:            db ' host_miss=',0
m_ws_hp:            db ' host_hit_pct=',0
m_ws_dg:            db ' direct_gtt=',0
m_ws_h2d:           db ' h2d=',0
m_ws_ve:            db ' vram_evict=',0
m_ws_he:            db ' host_evict=',0
m_ws_sr:            db ' ssd_rd=',0
m_ws_sg:            db ' ssd_gib=',0
m_ws_ur:            db ' uring=',0
m_br_l:             db '[',0
m_br_r:             db ']',0

m_pr_pf_hdr:        db '[QWEN4-STQ] PROF_PF_MS ',0
m_pr_dec_hdr:       db '[QWEN4-STQ] PROF_DEC_MS ',0
m_pr_0:             db 'embed=',0
m_pr_1:             db ' ple_io=',0
m_pr_2:             db ' ple_gpu=',0
m_pr_3:             db ' hc=',0
m_pr_4:             db ' gdn_proj=',0
m_pr_5:             db ' gdn_core=',0
m_pr_6:             db ' qsa_proj=',0
m_pr_7:             db ' qsa_core=',0
m_pr_8:             db ' rtr_prep=',0
m_pr_9:             db ' moe_gu=',0
m_pr_10:            db ' moe_dn=',0
m_pr_11:            db ' shexp=',0
m_pr_12:            db ' mtp=',0
m_pr_13:            db ' lm_head=',0
m_pr_22:            db ' rtr_sh=',0
m_pr_26:            db ' mtp_step=',0
m_pr_27:            db ' commit=',0

align 8
prof_names:
    dq m_pr_0, m_pr_1, m_pr_2, m_pr_3, m_pr_4, m_pr_5, m_pr_6, m_pr_7
    dq m_pr_8, m_pr_9, m_pr_10, m_pr_11, m_pr_12, m_pr_13
    dq m_pr_0, m_pr_1, m_pr_2, m_pr_3, m_pr_4, m_pr_5, m_pr_6, m_pr_7
    dq m_pr_22, m_pr_9, m_pr_10, m_pr_13, m_pr_26, m_pr_27

section .bss
align 16
opt_model:          resq 1
opt_prompt:         resq 1
opt_pfile:          resq 1
opt_pids:           resq 1
opt_chat:           resd 1
opt_max_tok:        resd 1
opt_max_seq:        resd 1
global g_opt_mtp
g_opt_mtp:
opt_mtp:            resd 1
opt_mtp_depth:      resd 1
opt_no_pf:          resd 1
opt_head_screen:    resd 1
opt_print_ids:      resd 1
opt_ignore_eos:     resd 1

tok_hist:           resq 1
n_prompt:           resd 1
n_gen:              resd 1
mtp_drafted:        resq 1
mtp_accepted:       resq 1
h_mtp_ptr:          resq 1

batch_toks:         resd 4
vfy_preds:          resd 4

ts_start:           resq 2
ts_first:           resq 2
ts_end:             resq 2

num_buf:            resb 64
proc_buf:           resb 8192
ws_stats_buf:       resb WsStats_size

section .text
global _start

; --- Tiny zero-libc string/number helpers ---
str_eq:                             ; rdi, rsi -> eax (1 eq, 0 ne)
    xor eax, eax
.lp:
    mov cl, [rdi]
    mov dl, [rsi]
    cmp cl, dl
    jne .ret
    test cl, cl
    jz .eq
    inc rdi
    inc rsi
    jmp .lp
.eq:
    mov eax, 1
.ret:
    ret

parse_u32:                          ; rdi = str -> eax
    xor eax, eax
.lp:
    movzx ecx, byte [rdi]
    sub ecx, '0'
    cmp ecx, 9
    ja .ret
    imul eax, eax, 10
    add eax, ecx
    inc rdi
    jmp .lp
.ret:
    ret

; print_str_fd(edi=fd, rsi=cstr)
print_str_fd:
    push rdi
    mov rdx, rsi
.len:
    cmp byte [rdx], 0
    je .go
    inc rdx
    jmp .len
.go:
    sub rdx, rsi
    pop rdi
    test rdx, rdx
    jz .ret
    mov eax, SYS_write
    syscall
.ret:
    ret

print_stderr:                       ; rdi = cstr
    mov rsi, rdi
    mov edi, 2
    jmp print_str_fd

print_u64_fd:                       ; edi=fd, rsi=val
    push rbx
    push r12
    mov r12d, edi
    mov rax, rsi
    lea rbx, [num_buf + 63]
    mov byte [rbx], 0
    mov rcx, 10
.lp:
    xor edx, edx
    div rcx
    add dl, '0'
    dec rbx
    mov [rbx], dl
    test rax, rax
    jnz .lp
    mov edi, r12d
    mov rsi, rbx
    call print_str_fd
    pop r12
    pop rbx
    ret

; print_fixed2_fd(edi=fd, rsi=val_times_100): prints X.YY
print_fixed2_fd:
    push rbx
    push r12
    mov r12d, edi
    mov rax, rsi
    xor edx, edx
    mov rcx, 100
    div rcx                         ; rax = int, rdx = frac (0..99)
    push rdx
    mov edi, r12d
    mov rsi, rax
    call print_u64_fd
    mov byte [num_buf], '.'
    pop rax
    xor edx, edx
    mov rcx, 10
    div rcx
    add al, '0'
    add dl, '0'
    mov [num_buf + 1], al
    mov [num_buf + 2], dl
    mov byte [num_buf + 3], 0
    mov edi, r12d
    lea rsi, [num_buf]
    call print_str_fd
    pop r12
    pop rbx
    ret

; print_fixed3_fd(edi=fd, rsi=val_times_1000): prints X.YYY
print_fixed3_fd:
    push rbx
    push r12
    mov r12d, edi
    mov rax, rsi
    xor edx, edx
    mov rcx, 1000
    div rcx
    push rdx
    mov edi, r12d
    mov rsi, rax
    call print_u64_fd
    mov byte [num_buf], '.'
    pop rax
    xor edx, edx
    mov rcx, 100
    div rcx
    add al, '0'
    mov [num_buf + 1], al
    mov rax, rdx
    xor edx, edx
    mov rcx, 10
    div rcx
    add al, '0'
    add dl, '0'
    mov [num_buf + 2], al
    mov [num_buf + 3], dl
    mov byte [num_buf + 4], 0
    mov edi, r12d
    lea rsi, [num_buf]
    call print_str_fd
    pop r12
    pop rbx
    ret

; ts_diff_ns(rdi = &ts_b, rsi = &ts_a) -> rax (ns >= 1)
ts_diff_ns:
    mov rax, [rdi + 0]
    sub rax, [rsi + 0]
    imul rax, rax, 1000000000
    add rax, [rdi + 8]
    sub rax, [rsi + 8]
    cmp rax, 1
    jge .ok
    mov eax, 1
.ok:
    ret

; read_vmhwm_mib() -> rax (MiB)
read_vmhwm_mib:
    push rbx
    mov eax, SYS_openat
    mov edi, AT_FDCWD
    lea rsi, [s_proc_status]
    xor edx, edx
    xor r10d, r10d
    syscall
    test rax, rax
    js .zero
    mov rbx, rax
    mov edi, ebx
    lea rsi, [proc_buf]
    mov edx, 8191
    mov eax, SYS_read
    syscall
    push rax
    mov edi, ebx
    mov eax, SYS_close
    syscall
    pop rax
    test rax, rax
    jle .zero
    mov byte [proc_buf + rax], 0

    lea rsi, [proc_buf]
.scan:
    cmp byte [rsi], 0
    je .zero
    cmp dword [rsi], 'VmHW'
    jne .next
    cmp word [rsi + 4], 'M:'
    jne .next
    add rsi, 6
.skip_ws:
    mov al, [rsi]
    cmp al, ' '
    je .ws_inc
    cmp al, 9
    je .ws_inc
    mov rdi, rsi
    call parse_u32                  ; KiB
    shr rax, 10                     ; MiB
    pop rbx
    ret
.ws_inc:
    inc rsi
    jmp .skip_ws
.next:
    inc rsi
    jmp .scan
.zero:
    xor eax, eax
    pop rbx
    ret

; emit_token(edi = tok_id)
emit_token:
    push rbx
    mov ebx, edi
    cmp dword [opt_print_ids], 0
    je .no_id
    mov edi, 1
    lea rsi, [m_br_l]
    call print_str_fd
    mov edi, 1
    mov esi, ebx
    call print_u64_fd
    mov edi, 1
    lea rsi, [m_br_r]
    call print_str_fd
.no_id:
    mov edi, ebx
    call tok_print
    pop rbx
    ret

; is_stop_tok(edi = tok_id) -> eax (1 if EOS/im_end and !ignore_eos)
is_stop_tok:
    xor eax, eax
    cmp dword [opt_ignore_eos], 0
    jne .ret
    cmp edi, Q4_EOS_ID
    je .yes
    cmp edi, Q4_PLE_EOS_ID
    je .yes
    cmp edi, [g_tok_im_end]
    je .yes
    ret
.yes:
    mov eax, 1
.ret:
    ret

; ============================================================================
; _start
; ============================================================================
_start:
    mov r12, [rsp]                  ; argc
    lea r13, [rsp + 8]              ; argv
    and rsp, -16

    ; Default options
    mov qword [opt_model], 0
    lea rax, [s_def_prompt]
    mov [opt_prompt], rax
    mov qword [opt_pfile], 0
    mov qword [opt_pids], 0
    mov dword [opt_chat], 0
    mov dword [opt_max_tok], 64
    mov dword [opt_max_seq], QSA_DEFAULT_MAX_SEQ
    mov dword [opt_mtp], 1
    mov dword [opt_mtp_depth], 3
    mov dword [opt_no_pf], 0
    mov dword [opt_head_screen], 1
    mov dword [opt_print_ids], 0
    mov dword [opt_ignore_eos], 0
    mov dword [g_profile], 0
    mov dword [g_ws_no_promote], 0
    mov dword [g_ws_explicit_mode], 0

    ; Parse PLASM_STREAM_* environment variables
    lea rdi, [g_ws_opts]
%ifdef GFX1151
    mov esi, 1
%else
    xor esi, esi
%endif
    call ws_parse_env
    cmp dword [g_ws_opts + WsCliOpts.mode], 0
    je .env_mode_auto
    mov dword [g_ws_explicit_mode], 1
.env_mode_auto:

    ; Parse argv[1..argc-1]
    mov rbx, 1
.arg_lp:
    cmp rbx, r12
    jae .args_done
    mov r14, [r13 + rbx * 8]

    ; Handle --stream-mode auto|2hop and --stream-promote 0 before ws_parse_arg
    mov rdi, r14
    lea rsi, [s_opt_smode]
    call str_eq
    test eax, eax
    jz .chk_sprom_ext
    lea rax, [rbx + 1]
    cmp rax, r12
    jae .args_done
    mov r15, [r13 + rax * 8]
    mov rdi, r15
    lea rsi, [s_val_auto]
    call str_eq
    test eax, eax
    jz .chk_smode_2hop
    mov dword [g_ws_opts + WsCliOpts.mode], 0
    mov dword [g_ws_explicit_mode], 0
    add rbx, 2
    jmp .arg_lp
.chk_smode_2hop:
    mov rdi, r15
    lea rsi, [s_val_2hop]
    call str_eq
    test eax, eax
    jz .try_ws_arg_explicit
    mov dword [g_ws_opts + WsCliOpts.mode], WS_MODE_SSD_TO_RAM_TO_VRAM
    mov dword [g_ws_explicit_mode], 1
    add rbx, 2
    jmp .arg_lp
.try_ws_arg_explicit:
    mov dword [g_ws_explicit_mode], 1
    jmp .try_ws_arg

.chk_sprom_ext:
    mov rdi, r14
    lea rsi, [s_opt_sprom]
    call str_eq
    test eax, eax
    jz .try_ws_arg
    lea rax, [rbx + 1]
    cmp rax, r12
    jae .args_done
    mov rdi, [r13 + rax * 8]
    lea rsi, [s_val_zero]
    call str_eq
    test eax, eax
    jz .sprom_nz
    mov dword [g_ws_no_promote], 1
    add rbx, 2
    jmp .arg_lp
.sprom_nz:
    mov dword [g_ws_no_promote], 0

.try_ws_arg:
    lea rdi, [g_ws_opts]
    mov rsi, r14
    xor edx, edx
    lea rax, [rbx + 1]
    cmp rax, r12
    jae .ws_no_nx
    mov rdx, [r13 + rax * 8]
.ws_no_nx:
    call ws_parse_arg
    test eax, eax
    jz .chk_own_args
    add rbx, rax
    jmp .arg_lp

.chk_own_args:

    mov rdi, r14
    lea rsi, [s_opt_help]
    call str_eq
    test eax, eax
    jnz .show_help
    mov rdi, r14
    lea rsi, [s_opt_h]
    call str_eq
    test eax, eax
    jnz .show_help

    mov rdi, r14
    lea rsi, [s_opt_model]
    call str_eq
    test eax, eax
    jz .chk_prompt
    inc rbx
    cmp rbx, r12
    jae .args_done
    mov rax, [r13 + rbx * 8]
    mov [opt_model], rax
    jmp .arg_next

.chk_prompt:
    mov rdi, r14
    lea rsi, [s_opt_prompt]
    call str_eq
    test eax, eax
    jz .chk_pfile
    inc rbx
    cmp rbx, r12
    jae .args_done
    mov rax, [r13 + rbx * 8]
    mov [opt_prompt], rax
    jmp .arg_next

.chk_pfile:
    mov rdi, r14
    lea rsi, [s_opt_pfile]
    call str_eq
    test eax, eax
    jz .chk_pids
    inc rbx
    cmp rbx, r12
    jae .args_done
    mov rax, [r13 + rbx * 8]
    mov [opt_pfile], rax
    jmp .arg_next

.chk_pids:
    mov rdi, r14
    lea rsi, [s_opt_pids]
    call str_eq
    test eax, eax
    jz .chk_chat
    inc rbx
    cmp rbx, r12
    jae .args_done
    mov rax, [r13 + rbx * 8]
    mov [opt_pids], rax
    jmp .arg_next

.chk_chat:
    mov rdi, r14
    lea rsi, [s_opt_chat]
    call str_eq
    test eax, eax
    jz .chk_maxtok
    mov dword [opt_chat], 1
    jmp .arg_next

.chk_maxtok:
    mov rdi, r14
    lea rsi, [s_opt_maxtok]
    call str_eq
    test eax, eax
    jz .chk_maxseq
    inc rbx
    cmp rbx, r12
    jae .args_done
    mov rdi, [r13 + rbx * 8]
    call parse_u32
    mov [opt_max_tok], eax
    jmp .arg_next

.chk_maxseq:
    mov rdi, r14
    lea rsi, [s_opt_maxseq]
    call str_eq
    test eax, eax
    jz .chk_mtp
    inc rbx
    cmp rbx, r12
    jae .args_done
    mov rdi, [r13 + rbx * 8]
    call parse_u32
    mov [opt_max_seq], eax
    jmp .arg_next

.chk_mtp:
    mov rdi, r14
    lea rsi, [s_opt_mtp]
    call str_eq
    test eax, eax
    jz .chk_nomtp
    mov dword [opt_mtp], 1
    jmp .arg_next

.chk_nomtp:
    mov rdi, r14
    lea rsi, [s_opt_nomtp]
    call str_eq
    test eax, eax
    jz .chk_mtpdepth
    mov dword [opt_mtp], 0
    jmp .arg_next

.chk_mtpdepth:
    mov rdi, r14
    lea rsi, [s_opt_mtpdepth]
    call str_eq
    test eax, eax
    jz .chk_nopf
    inc rbx
    cmp rbx, r12
    jae .args_done
    mov rdi, [r13 + rbx * 8]
    call parse_u32
    cmp eax, 1
    jae .d_lo
    mov eax, 1
.d_lo:
    cmp eax, 3
    jbe .d_hi
    mov eax, 3
.d_hi:
    mov [opt_mtp_depth], eax
    jmp .arg_next

.chk_nopf:
    mov rdi, r14
    lea rsi, [s_opt_nopf]
    call str_eq
    test eax, eax
    jz .chk_noscr
    mov dword [opt_no_pf], 1
    jmp .arg_next

.chk_noscr:
    mov rdi, r14
    lea rsi, [s_opt_noscr]
    call str_eq
    test eax, eax
    jz .chk_printids
    mov dword [opt_head_screen], 0
    jmp .arg_next

.chk_printids:
    mov rdi, r14
    lea rsi, [s_opt_printids]
    call str_eq
    test eax, eax
    jz .chk_igeos
    mov dword [opt_print_ids], 1
    jmp .arg_next

.chk_igeos:
    mov rdi, r14
    lea rsi, [s_opt_igeos]
    call str_eq
    test eax, eax
    jz .chk_prof
    mov dword [opt_ignore_eos], 1
    jmp .arg_next

.chk_prof:
    mov rdi, r14
    lea rsi, [s_opt_prof]
    call str_eq
    test eax, eax
    jz .arg_next
    mov dword [g_profile], 1

.arg_next:
    inc rbx
    jmp .arg_lp

.show_help:
    lea rdi, [m_usage]
    call print_stderr
    xor edi, edi
    mov eax, SYS_exit_group
    syscall

.args_done:
    cmp qword [opt_model], 0
    jne .have_model
    lea rdi, [m_err_model]
    call print_stderr
    lea rdi, [m_usage]
    call print_stderr
    mov edi, 1
    mov eax, SYS_exit_group
    syscall

.have_model:
    ; Resolve 3-mode weight streaming options (strict 2-hop on discrete gfx1201,
    ; unified SSD->Pool B on gfx1151, bypass when no streaming flag is set)
    mov eax, [g_ws_opts + WsCliOpts.mode]
    mov ecx, [g_ws_opts + WsCliOpts.vram_gb]
    mov edx, [g_ws_opts + WsCliOpts.ram_gb]
    mov r8d, [g_ws_opts + WsCliOpts.use_ssd]
    mov r9d, eax
    or r9d, ecx
    or r9d, edx
    or r9d, r8d
    jz .ws_opts_done

    cmp dword [g_ws_opts + WsCliOpts.is_unified], 0
    jne .ws_res_uni
    ; Discrete gfx1201: enforce strict 2-hop when RAM budget or SSD is requested
    test eax, eax
    jnz .ws_disc_mode_ok
    test edx, edx
    jnz .ws_disc_2hop
    test r8d, r8d
    jnz .ws_disc_2hop
    mov dword [g_ws_opts + WsCliOpts.mode], WS_MODE_RAM_TO_VRAM
    jmp .ws_do_resolve
.ws_disc_2hop:
    mov dword [g_ws_opts + WsCliOpts.mode], WS_MODE_SSD_TO_RAM_TO_VRAM
    mov dword [g_ws_opts + WsCliOpts.use_ssd], 1
    jmp .ws_do_resolve
.ws_disc_mode_ok:
    cmp eax, WS_MODE_SSD_TO_UNIFIED
    jne .ws_do_resolve
    mov dword [g_ws_opts + WsCliOpts.mode], WS_MODE_SSD_TO_RAM_TO_VRAM
    mov dword [g_ws_opts + WsCliOpts.use_ssd], 1
    jmp .ws_do_resolve

.ws_res_uni:
    ; Unified APU (gfx1151): always WS_MODE_SSD_TO_UNIFIED (Pool A bypassed)
    test edx, edx
    jnz .ws_uni_ram_ok
    test ecx, ecx
    jz .ws_uni_ram_ok
    mov [g_ws_opts + WsCliOpts.ram_gb], ecx
.ws_uni_ram_ok:
    mov dword [g_ws_opts + WsCliOpts.mode], WS_MODE_SSD_TO_UNIFIED
    mov dword [g_ws_opts + WsCliOpts.vram_gb], 0
    mov dword [g_ws_opts + WsCliOpts.use_ssd], 1

.ws_do_resolve:
    lea rdi, [g_ws_opts]
    call ws_resolve_opts
.ws_opts_done:

    ; 1. Initialize KFD GPU runtime
    call kfd_init
    test eax, eax
    jz .kfd_ok
    lea rdi, [m_err_kfd]
    call print_stderr
    mov edi, 1
    mov eax, SYS_exit_group
    syscall
.kfd_ok:

    ; 2. Load STQ model weights + PLE shards + tokenizer.json
    mov rdi, [opt_model]
    call qwen4_stq_load_model

    mov rdi, [opt_model]
    call qwen4_stq_tok_load

    ; Disable MTP automatically if pack has no MTP layer
    cmp dword [g_has_mtp], 0
    jne .mtp_ok
    mov dword [opt_mtp], 0
.mtp_ok:

    ; 3. Initialize GPU runtime context, 2-bit head shadow, and prefill BOs (before timing)
    mov edi, [opt_max_seq]
    mov esi, [opt_head_screen]
    call qwen4_stq_ctx_init

    cmp dword [opt_no_pf], 0
    jne .skip_pf_init
    call qwen4_stq_prefill_init
.skip_pf_init:
    call qwen4_stq_reset_state

    ; Allocate tok_hist array (max_seq + 65536 u32s)
    mov eax, [g_ctx_max_seq]
    add eax, 65536
    shl rax, 2
    add rax, 4095
    and rax, -4096
    xor edi, edi
    mov rsi, rax
    mov edx, PROT_READ | PROT_WRITE
    mov r10d, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE
    mov r8, -1
    xor r9d, r9d
    mov eax, SYS_mmap
    syscall
    cmp rax, -4096
    jae .fail_exit
    mov [tok_hist], rax
    mov [g_tok_hist_ptr], rax

    ; 4. Tokenize prompt (or parse --prompt-ids / --prompt-file)
    cmp qword [opt_pids], 0
    jne .parse_ids

    cmp qword [opt_pfile], 0
    je .encode_str
    ; Read prompt file into anonymous mmap buffer
    mov eax, SYS_openat
    mov edi, AT_FDCWD
    mov rsi, [opt_pfile]
    xor edx, edx
    xor r10d, r10d
    syscall
    test rax, rax
    js .err_pfile
    mov rbx, rax
    xor edi, edi
    mov rsi, MAX_PROMPT_FILE_BYTES
    mov edx, PROT_READ | PROT_WRITE
    mov r10d, MAP_PRIVATE | MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, SYS_mmap
    syscall
    cmp rax, -4096
    jae .fail_exit
    mov r14, rax
    xor r15, r15
.rf_lp:
    mov rdx, MAX_PROMPT_FILE_BYTES - 1
    sub rdx, r15
    jle .rf_done
    mov edi, ebx
    lea rsi, [r14 + r15]
    mov eax, SYS_read
    syscall
    test rax, rax
    jle .rf_done
    add r15, rax
    jmp .rf_lp
.rf_done:
    mov byte [r14 + r15], 0
    mov edi, ebx
    mov eax, SYS_close
    syscall
    mov [opt_prompt], r14

.encode_str:
    mov rdi, [opt_prompt]
    mov rsi, [tok_hist]
    cmp dword [opt_chat], 0
    jne .enc_chat
    call tok_encode_raw
    jmp .enc_done
.enc_chat:
    call tok_encode_chat_prompt
.enc_done:
    mov [n_prompt], eax
    jmp .validate_prompt

.parse_ids:
    mov rsi, [opt_pids]
    mov rdi, [tok_hist]
    xor ecx, ecx
.pid_lp:
    mov al, [rsi]
    test al, al
    jz .pid_done
    cmp al, ','
    je .pid_sep
    cmp al, ' '
    je .pid_sep
    xor edx, edx
.pid_num:
    movzx eax, byte [rsi]
    sub eax, '0'
    cmp eax, 9
    ja .pid_store
    imul edx, edx, 10
    add edx, eax
    inc rsi
    jmp .pid_num
.pid_store:
    mov [rdi + rcx * 4], edx
    inc ecx
    jmp .pid_lp
.pid_sep:
    inc rsi
    jmp .pid_lp
.pid_done:
    mov [n_prompt], ecx

.validate_prompt:
    mov eax, [n_prompt]
    test eax, eax
    jz .err_empty
    add eax, [opt_max_tok]
    add eax, 8
    cmp eax, [g_ctx_max_seq]
    ja .err_seq

    ; ========================================================================
    ; 5. TIMED INFERENCE WINDOW (TTFT starts strictly AFTER model load & tok)
    ; ========================================================================
    mov edi, CLOCK_MONOTONIC
    lea rsi, [ts_start]
    mov eax, SYS_clock_gettime
    syscall

    cmp dword [opt_no_pf], 0
    jne .seq_prefill

    ; Dispatch prompt prefill (see qwen4_stq_prefill.asm)
    xor r12d, r12d                  ; pos0
    mov r13d, [n_prompt]
    xor r15d, r15d                  ; first generated token
    cmp dword [g_ws_active], 0
    je .pf_lp
    cmp r13d, PF_C
    jbe .pf_lp

.pf_sup_lp:
    cmp r12d, r13d
    jae .pf_done
    mov esi, r13d
    sub esi, r12d
    cmp esi, WS_PF_SUPER_MAX_TOKS
    jbe .pf_s_ok
    mov esi, WS_PF_SUPER_MAX_TOKS
.pf_s_ok:
    mov rdi, [tok_hist]
    mov edx, r12d
    mov ecx, r13d
    push rsi
    call qwen4_stq_prefill_super
    pop rsi
    mov r15d, eax
    add r12d, esi
    jmp .pf_sup_lp

.pf_lp:
    cmp r12d, r13d
    jae .pf_done
    mov esi, r13d
    sub esi, r12d
    cmp esi, PF_C
    jbe .pf_c_ok
    mov esi, PF_C
.pf_c_ok:
    mov rdi, [tok_hist]
    mov edx, r12d
    mov ecx, r13d
    push rsi
    call qwen4_stq_prefill_chunk
    pop rsi
    mov r15d, eax
    add r12d, esi
    jmp .pf_lp

.seq_prefill:
    xor r12d, r12d
    mov r13d, [n_prompt]
    xor r15d, r15d
.sp_lp:
    cmp r12d, r13d
    jae .pf_done
    ; If MTP enabled and pos > 0, populate blk.40 KV at pos-1 using ACT_H_MTP
    cmp dword [opt_mtp], 0
    je .sp_no_mtp
    test r12d, r12d
    jz .sp_no_mtp
    mov rax, [tok_hist]
    mov edi, [rax + r12 * 4]
    lea esi, [r12d - 1]
    mov rdx, [g_state]
    add rdx, ACT_H_MTP
    xor ecx, ecx
    call qwen4_stq_mtp_step
.sp_no_mtp:
    mov rax, [tok_hist]
    mov edi, [rax + r12 * 4]
    mov esi, r12d
    xor edx, edx
    lea ecx, [r12d + 1]
    cmp ecx, r13d
    sete dl
    call qwen4_stq_forward_b1
    mov r15d, eax
    inc r12d
    jmp .sp_lp

.pf_done:
    ; Record first-token timestamp (TTFT)
    mov edi, CLOCK_MONOTONIC
    lea rsi, [ts_first]
    mov eax, SYS_clock_gettime
    syscall

    ; Emit first generated token (r15d)
    mov dword [n_gen], 0
    cmp dword [opt_max_tok], 0
    je .gen_done

    mov edi, r15d
    call is_stop_tok
    test eax, eax
    jnz .gen_done

    mov edi, r15d
    call emit_token
    mov dword [n_gen], 1

    mov r14d, [n_prompt]            ; current position for r15d
    mov rax, [tok_hist]
    mov [rax + r14 * 4], r15d

    mov rax, [g_state]
    add rax, ACT_H_MTP
    mov [h_mtp_ptr], rax

    ; ========================================================================
    ; 6. DECODE LOOP (MTP speculative B=2..4 OR plain B=1)
    ; ========================================================================
    mov qword [mtp_drafted], 0
    mov qword [mtp_accepted], 0

.dec_lp:
    mov eax, [n_gen]
    cmp eax, [opt_max_tok]
    jae .gen_done

    cmp dword [opt_mtp], 0
    je .dec_b1

    ; --- MTP Speculative Round ---
    mov [batch_toks + 0], r15d
    mov r12d, [opt_mtp_depth]       ; D in 1..3
    ; Clamp D so we don't exceed max_seq - 4
    mov eax, [g_ctx_max_seq]
    sub eax, 4
    sub eax, r14d
    cmp eax, 1
    jl .dec_b1
    cmp r12d, eax
    cmova r12d, eax

    ; Draft d_1 .. d_D
    xor r13d, r13d                  ; d_idx = 0..D-1
.drf_lp:
    cmp r13d, r12d
    jae .drf_done
    mov edi, [batch_toks + r13 * 4]
    lea esi, [r14d + r13d - 1]
    test r13d, r13d
    jnz .drf_h_mtp
    mov rdx, [h_mtp_ptr]
    jmp .drf_go
.drf_h_mtp:
    mov rdx, [g_state]
    add rdx, ACT_H_MTP
.drf_go:
    cmp dword [g_profile], 0
    je .drf_no_pm
    push rdi
    push rsi
    push rdx
    call qwen4_stq_prof_mark
    pop rdx
    pop rsi
    pop rdi
.drf_no_pm:
    mov ecx, 1
    call qwen4_stq_mtp_step
    cmp dword [g_profile], 0
    je .drf_no_pa
    push rax
    mov edi, PROF_DEC_MTP_STEP
    xor esi, esi
    call qwen4_stq_prof_acc
    pop rax
.drf_no_pa:
    mov [batch_toks + r13 * 4 + 4], eax
    mov rcx, [tok_hist]
    lea edx, [r14d + r13d + 1]
    mov [rcx + rdx * 4], eax
    inc r13d
    jmp .drf_lp

.drf_done:
    mov eax, r12d
    add [mtp_drafted], rax

    ; Verify [t_0, d_1..d_D] in one batched pass (n_tok = D + 1)
    lea rdi, [batch_toks]
    mov esi, r14d
    lea edx, [r12d + 1]
    lea rcx, [vfy_preds]
    call qwen4_stq_verify_b4

    ; Count accepted drafts k (0..D) in ebx
    xor ebx, ebx
.acc_lp:
    cmp ebx, r12d
    jae .acc_done
    mov eax, [vfy_preds + rbx * 4]
    cmp eax, [batch_toks + rbx * 4 + 4]
    jne .acc_done
    inc ebx
    jmp .acc_lp
.acc_done:
    mov eax, ebx
    add [mtp_accepted], rax

    ; Commit recurrent state slot for k accepted drafts
    cmp dword [g_profile], 0
    je .cm_no_pm
    call qwen4_stq_prof_mark
.cm_no_pm:
    mov edi, ebx
    call qwen4_stq_commit_slot
    cmp dword [g_profile], 0
    je .cm_no_pa
    mov edi, PROF_DEC_COMMIT
    xor esi, esi
    call qwen4_stq_prof_acc
.cm_no_pa:

    ; Emit accepted draft tokens d_1 .. d_k
    xor r13d, r13d
.em_acc:
    cmp r13d, ebx
    jae .em_bonus
    mov eax, [batch_toks + r13 * 4 + 4]
    mov edi, eax
    call is_stop_tok
    test eax, eax
    jnz .gen_done
    mov edi, [batch_toks + r13 * 4 + 4]
    call emit_token
    inc dword [n_gen]
    mov eax, [n_gen]
    cmp eax, [opt_max_tok]
    jae .gen_done
    inc r13d
    jmp .em_acc

.em_bonus:
    ; Bonus token r15d = vfy_preds[k]
    mov r15d, [vfy_preds + rbx * 4]
    mov edi, r15d
    call is_stop_tok
    test eax, eax
    jnz .gen_done
    mov edi, r15d
    call emit_token
    inc dword [n_gen]
    mov eax, [n_gen]
    cmp eax, [opt_max_tok]
    jae .gen_done

    ; If k == D, populate blk.40 KV at r14d + D - 1 with (d_D, ACT_H_TRUNK[D-1], do_lm_head=0)
    cmp ebx, r12d
    jne .skip_kv_catchup
    mov edi, [batch_toks + r12 * 4]
    lea esi, [r14d + r12d - 1]
    mov eax, r12d
    dec eax
    shl rax, 15
    add rax, [g_state]
    add rax, ACT_H_TRUNK
    mov rdx, rax
    cmp dword [g_profile], 0
    je .cu_no_pm
    push rdi
    push rsi
    push rdx
    call qwen4_stq_prof_mark
    pop rdx
    pop rsi
    pop rdi
.cu_no_pm:
    xor ecx, ecx
    call qwen4_stq_mtp_step
    cmp dword [g_profile], 0
    je .skip_kv_catchup
    mov edi, PROF_DEC_MTP_STEP
    xor esi, esi
    call qwen4_stq_prof_acc
.skip_kv_catchup:
    ; Next round's Draft 1 uses exact trunk hidden state ACT_H_TRUNK[k]
    mov rax, rbx
    shl rax, 15
    add rax, [g_state]
    add rax, ACT_H_TRUNK
    mov [h_mtp_ptr], rax

    lea r14d, [r14d + ebx + 1]
    mov rax, [tok_hist]
    mov [rax + r14 * 4], r15d
    jmp .dec_lp

.dec_b1:
    ; Plain B=1 decode step
    mov edi, r15d
    mov esi, r14d
    mov edx, 1
    call qwen4_stq_forward_b1
    mov r15d, eax
    mov edi, r15d
    call is_stop_tok
    test eax, eax
    jnz .gen_done
    mov edi, r15d
    call emit_token
    inc dword [n_gen]
    inc r14d
    mov rax, [tok_hist]
    mov [rax + r14 * 4], r15d
    jmp .dec_lp

.gen_done:
    mov edi, CLOCK_MONOTONIC
    lea rsi, [ts_end]
    mov eax, SYS_clock_gettime
    syscall

    ; ========================================================================
    ; 7. Print 6-column benchmark summary to stderr
    ; ========================================================================
    lea rdi, [m_st_hdr]
    call print_stderr
    lea rdi, [m_st_ptok]
    call print_stderr
    mov edi, 2
    mov esi, [n_prompt]
    call print_u64_fd

    lea rdi, [m_st_gtok]
    call print_stderr
    mov edi, 2
    mov esi, [n_gen]
    call print_u64_fd

    ; ttft_ns -> r12, decode_ns -> r13, wall_ns -> r14
    lea rdi, [ts_first]
    lea rsi, [ts_start]
    call ts_diff_ns
    mov r12, rax

    lea rdi, [ts_end]
    lea rsi, [ts_first]
    call ts_diff_ns
    mov r13, rax

    lea rdi, [ts_end]
    lea rsi, [ts_start]
    call ts_diff_ns
    mov r14, rax

    ; prefill_tok_s * 100 = n_prompt * 1e11 / ttft_ns
    lea rdi, [m_st_pf]
    call print_stderr
    mov eax, [n_prompt]
    mov rcx, 100000000000
    mul rcx
    div r12
    mov edi, 2
    mov rsi, rax
    call print_fixed2_fd

    ; decode_tok_s * 100 = (n_gen - 1) * 1e11 / decode_ns (decode window only)
    lea rdi, [m_st_dec]
    call print_stderr
    mov eax, [n_gen]
    cmp eax, 1
    jbe .dec_zero
    dec eax
    mov rcx, 100000000000
    mul rcx
    div r13
    jmp .dec_pr
.dec_zero:
    xor eax, eax
.dec_pr:
    mov edi, 2
    mov rsi, rax
    call print_fixed2_fd

    ; ttft_s (3 decimals = ttft_ns / 1e6)
    lea rdi, [m_st_ttft]
    call print_stderr
    mov rax, r12
    xor edx, edx
    mov rcx, 1000000
    div rcx
    mov edi, 2
    mov rsi, rax
    call print_fixed3_fd

    ; wall_s (3 decimals = wall_ns / 1e6)
    lea rdi, [m_st_wall]
    call print_stderr
    mov rax, r14
    xor edx, edx
    mov rcx, 1000000
    div rcx
    mov edi, 2
    mov rsi, rax
    call print_fixed3_fd

    ; spec_hit_pct
    lea rdi, [m_st_hit]
    call print_stderr
    cmp qword [mtp_drafted], 0
    je .no_hit
    mov rax, [mtp_accepted]
    imul rax, rax, 10000
    xor edx, edx
    div qword [mtp_drafted]
    mov edi, 2
    mov rsi, rax
    call print_fixed2_fd
    lea rdi, [m_st_drf]
    call print_stderr
    mov edi, 2
    mov rsi, [mtp_accepted]
    call print_u64_fd
    lea rdi, [m_st_sl]
    call print_stderr
    mov edi, 2
    mov rsi, [mtp_drafted]
    call print_u64_fd
    lea rdi, [m_st_rp]
    call print_stderr
    jmp .pr_mem
.no_hit:
    lea rdi, [m_st_dash]
    call print_stderr

.pr_mem:
    lea rdi, [m_st_gpu]
    call print_stderr
    mov rax, [g_total_gpu_bytes]
    shr rax, 20
    mov edi, 2
    mov rsi, rax
    call print_u64_fd

    lea rdi, [m_st_rss]
    call print_stderr
    call read_vmhwm_mib
    mov edi, 2
    mov rsi, rax
    call print_u64_fd

    lea rdi, [m_st_nl]
    call print_stderr

    cmp dword [g_ws_active], 0
    je .ws_st_done
    lea rdi, [ws_stats_buf]
    call qwen4_stq_ws_get_stats

    lea rdi, [m_ws_hdr]
    call print_stderr
    mov edi, 2
    mov esi, [g_ws_mode]
    call print_u64_fd

    lea rdi, [m_ws_pa]
    call print_stderr
    mov rax, [g_ws_pool_a_bytes]
    shr rax, 20
    mov edi, 2
    mov rsi, rax
    call print_u64_fd

    lea rdi, [m_ws_pb]
    call print_stderr
    mov rax, [g_ws_pool_b_bytes]
    shr rax, 20
    mov edi, 2
    mov rsi, rax
    call print_u64_fd

    lea rdi, [m_ws_vh]
    call print_stderr
    mov edi, 2
    mov rsi, [ws_stats_buf + WsStats.vram_hits]
    call print_u64_fd

    lea rdi, [m_ws_vm]
    call print_stderr
    mov edi, 2
    mov rsi, [ws_stats_buf + WsStats.vram_misses]
    call print_u64_fd

    lea rdi, [m_ws_vp]
    call print_stderr
    mov rax, [ws_stats_buf + WsStats.vram_hits]
    mov rcx, rax
    add rcx, [ws_stats_buf + WsStats.vram_misses]
    test rcx, rcx
    jz .ws_vp_zero
    imul rax, rax, 10000
    xor edx, edx
    div rcx
    jmp .ws_vp_pr
.ws_vp_zero:
    xor eax, eax
.ws_vp_pr:
    mov edi, 2
    mov rsi, rax
    call print_fixed2_fd

    lea rdi, [m_ws_hh]
    call print_stderr
    mov edi, 2
    mov rsi, [ws_stats_buf + WsStats.host_hits]
    call print_u64_fd

    lea rdi, [m_ws_hm]
    call print_stderr
    mov edi, 2
    mov rsi, [ws_stats_buf + WsStats.host_misses]
    call print_u64_fd

    lea rdi, [m_ws_hp]
    call print_stderr
    mov rax, [ws_stats_buf + WsStats.host_hits]
    mov rcx, rax
    add rcx, [ws_stats_buf + WsStats.host_misses]
    test rcx, rcx
    jz .ws_hp_zero
    imul rax, rax, 10000
    xor edx, edx
    div rcx
    jmp .ws_hp_pr
.ws_hp_zero:
    xor eax, eax
.ws_hp_pr:
    mov edi, 2
    mov rsi, rax
    call print_fixed2_fd

    lea rdi, [m_ws_dg]
    call print_stderr
    mov edi, 2
    mov rsi, [ws_stats_buf + WsStats.direct_gtt_reads]
    call print_u64_fd

    lea rdi, [m_ws_h2d]
    call print_stderr
    mov edi, 2
    mov rsi, [ws_stats_buf + WsStats.h2d_copies]
    call print_u64_fd

    lea rdi, [m_ws_ve]
    call print_stderr
    mov edi, 2
    mov rsi, [ws_stats_buf + WsStats.vram_evictions]
    call print_u64_fd

    lea rdi, [m_ws_he]
    call print_stderr
    mov edi, 2
    mov rsi, [ws_stats_buf + WsStats.host_evictions]
    call print_u64_fd

    lea rdi, [m_ws_sr]
    call print_stderr
    mov edi, 2
    mov rsi, [ws_stats_buf + WsStats.ssd_reads]
    call print_u64_fd

    lea rdi, [m_ws_sg]
    call print_stderr
    mov rax, [ws_stats_buf + WsStats.ssd_bytes]
    imul rax, rax, 1000
    shr rax, 30
    mov edi, 2
    mov rsi, rax
    call print_fixed3_fd

    lea rdi, [m_ws_ur]
    call print_stderr
    mov edi, 2
    mov rsi, [ws_stats_buf + WsStats.uring_active]
    call print_u64_fd

    lea rdi, [m_st_nl]
    call print_stderr
.ws_st_done:

    cmp dword [g_profile], 0
    je .prof_done
    lea rdi, [m_pr_pf_hdr]
    call print_stderr
    xor r12d, r12d
.pr_pf_lp:
    lea rax, [prof_names]
    mov rdi, [rax + r12 * 8]
    call print_stderr
    lea rax, [g_prof_ns]
    mov rax, [rax + r12 * 8]
    xor edx, edx
    mov rcx, 10000
    div rcx                         ; ms * 100
    mov edi, 2
    mov rsi, rax
    call print_fixed2_fd
    inc r12d
    cmp r12d, 14
    jb .pr_pf_lp
    lea rdi, [m_st_nl]
    call print_stderr

    lea rdi, [m_pr_dec_hdr]
    call print_stderr
    mov r12d, 14
.pr_dec_lp:
    lea rax, [prof_names]
    mov rdi, [rax + r12 * 8]
    call print_stderr
    lea rax, [g_prof_ns]
    mov rax, [rax + r12 * 8]
    xor edx, edx
    mov rcx, 10000
    div rcx
    mov edi, 2
    mov rsi, rax
    call print_fixed2_fd
    inc r12d
    cmp r12d, PROF_COUNT
    jb .pr_dec_lp
    lea rdi, [m_st_nl]
    call print_stderr
.prof_done:
    call qwen4_stq_ws_fini

    xor edi, edi
    mov eax, SYS_exit_group
    syscall

.err_pfile:
    lea rdi, [m_err_pfile]
    call print_stderr
    jmp .fail_exit
.err_empty:
    lea rdi, [m_err_empty]
    call print_stderr
    jmp .fail_exit
.err_seq:
    lea rdi, [m_err_seq]
    call print_stderr
.fail_exit:
    mov edi, 1
    mov eax, SYS_exit_group
    syscall
