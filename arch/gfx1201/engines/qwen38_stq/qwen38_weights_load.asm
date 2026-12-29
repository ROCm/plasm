; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen38_stq/qwen38_weights_load.asm
; Zero-Libc Qwen3.8-Flash-Next-Sushi-STQ GPU Weight Loader & 2-Pool WsEngine.
;
; Loads all resident globals, 48 trunk layers, routed suh/svh scales, PLE,
; and optional MTP-1 into KFD GPU memory. For the 24,576 routed experts:
;   - Strix Halo (gfx1151, 128 GB unified, !force_stream): 100% RESIDENT
;     exact-packed contiguous allocation (~29.27 GiB, zero slot waste).
;   - 1x R9700 (gfx1201, 32 GB VRAM): 2-hop WsEngine streaming
;     (SSD -> Pool B System RAM/GTT -> Pool A VRAM via serving/weight_stream.asm,
;     no direct SSD -> VRAM).
;
; Exports (x86-64 System V ABI, zero libc):
;   q38_weights_load(w, cfg, kfd_copy_ctx) -> i32 (0 ok, <0 err)
;   q38_weights_unload(w)
;   q38_weights_prefetch_batch(w, rec_ids, count, flags) -> i32
;   q38_weights_resolve_batch(w, rec_ids, count, flags, out_vas) -> i32
;   q38_weights_unpin_batch(w, rec_ids, count)
;   q38_weights_get_stats(w, out_ws_stats) -> i32
; ============================================================================

bits 64
default rel

%include "qwen38_pack.inc"

%define WL_KFD_MEM_VRAM         0x00000001
%define WL_KFD_MEM_GTT          0x00000002
%define WL_KFD_MEM_COHERENT     0x04000000
%define WL_KFD_MEM_NO_SUBST     0x10000000
%define WL_KFD_MEM_PUBLIC       0x20000000
%define WL_KFD_MEM_WRITABLE     0x80000000

%define WL_KFD_VRAM_PUBLIC      (WL_KFD_MEM_VRAM | WL_KFD_MEM_WRITABLE | WL_KFD_MEM_PUBLIC | WL_KFD_MEM_NO_SUBST)
%define WL_KFD_GTT_CACHED       (WL_KFD_MEM_GTT | WL_KFD_MEM_WRITABLE | WL_KFD_MEM_PUBLIC | WL_KFD_MEM_COHERENT)
%ifdef GFX1151
%define WL_KFD_WEIGHT_FLAGS     WL_KFD_GTT_CACHED
%define WL_KFD_POOL_B_FLAGS     WL_KFD_GTT_CACHED
%else
%define WL_KFD_WEIGHT_FLAGS     WL_KFD_VRAM_PUBLIC
; Drop COHERENT on gfx1201 Pool B GTT so GPU reads use MTYPE_NC (L2/MALL cached PCIe bursts)
%define WL_KFD_POOL_B_FLAGS     (WL_KFD_MEM_GTT | WL_KFD_MEM_WRITABLE | WL_KFD_MEM_PUBLIC)
%endif

%define WL_DEFAULT_POOL_A       (19 * 1024 * 1024 * 1024)
%define WL_DEFAULT_POOL_B       (8 * 1024 * 1024 * 1024)
%define WL_STAGE_BYTES          (2 * 1024 * 1024)
%define WL_ALIGN_TENSOR         256

extern kfd_alloc
extern ws_alloc_contig
%ifndef GFX1151
extern kfd_hdp_flush
%endif
extern q38_pack_scan_dir
extern q38_ple_open
extern q38_ple_close
extern q38_ple_set_params
extern ws_meta_size
extern ws_init
extern ws_destroy
extern ws_set_rec
extern ws_set_rec_file
extern ws_preload_host
extern ws_prefetch_batch
extern ws_wait_batch
extern ws_unpin_batch
extern ws_get_stats
extern ws_kfd_copy_submit
extern ws_kfd_copy_done
extern ws_kfd_copy_flush

section .bss
align 16
wl_open_shard_idx:      resd 1
wl_open_shard_fd:       resd 1
wl_stage_buf:           resq 1

section .rodata
align 16
f64_ln2_inv:            dq 0x3FF71547652B82FE   ; 1/ln(2)
f64_ln2:                dq 0x3FE62E42FEFA39EF   ; ln(2)
f64_one:                dq 0x3FF0000000000000   ; 1.0
f64_c2:                 dq 0x3FE0000000000000   ; 1/2
f64_c3:                 dq 0x3FC5555555555555   ; 1/6
f64_c4:                 dq 0x3FA5555555555555   ; 1/24
f64_c5:                 dq 0x3F81111111111111   ; 1/120
f64_c6:                 dq 0x3F56C16C16C16C17   ; 1/720
f64_c7:                 dq 0x3F2A01A01A01A01A   ; 1/5040
f32_sign_mask:          dd 0x80000000, 0, 0, 0

section .text
global q38_weights_load
global q38_weights_unload
global q38_weights_prefetch_batch
global q38_weights_resolve_batch
global q38_weights_unpin_batch
global q38_weights_get_stats

; ============================================================================
; Internal: wl_pread_exact(fd [edi], dst [rsi], len [rdx], off [rcx]) -> i32
; ============================================================================
wl_pread_exact:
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
; Internal: wl_get_shard_fd(idx [rdi], shard_idx [esi]) -> eax (fd or <0)
; Single-entry open fd cache (keeps fd count minimal across 202 shards).
; ============================================================================
wl_get_shard_fd:
    cmp [wl_open_shard_idx], esi
    jne .reopen
    mov eax, [wl_open_shard_fd]
    test eax, eax
    jns .ret
.reopen:
    push rbx
    push r12
    mov rbx, rdi
    mov r12d, esi
    mov edi, [wl_open_shard_fd]
    test edi, edi
    js .no_close
    mov eax, Q38_SYS_close
    syscall
    mov dword [wl_open_shard_fd], -1
    mov dword [wl_open_shard_idx], -1
.no_close:
    imul rax, r12, Q38_SHARD_PATH_MAX
    lea rdi, [rbx + Q38PackIndex.shard_paths + rax]
    mov eax, Q38_SYS_open
    xor esi, esi                    ; O_RDONLY
    xor edx, edx
    syscall
    test rax, rax
    js .err
    mov [wl_open_shard_fd], eax
    mov [wl_open_shard_idx], r12d
    pop r12
    pop rbx
.ret:
    ret
.err:
    mov eax, Q38_ERR_OPEN
    pop r12
    pop rbx
    ret

wl_close_shard_cache:
    mov edi, [wl_open_shard_fd]
    test edi, edi
    js .done
    mov eax, Q38_SYS_close
    syscall
    mov dword [wl_open_shard_fd], -1
    mov dword [wl_open_shard_idx], -1
.done:
    ret

; ============================================================================
; Internal: wl_upload_ref(idx [rdi], ref [rsi], dst_va_ptr [rdx], cur_va_ptr [rcx]) -> i32
; Copies ref->nbytes from shard into *cur_va_ptr (via wl_stage_buf -> VRAM/GTT),
; stores start VA into *dst_va_ptr, advances *cur_va_ptr aligned to 256 bytes.
; If ref->nbytes == 0: sets *dst_va_ptr = 0 and returns 0.
; ============================================================================
wl_upload_ref:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi                    ; idx
    mov r12, rsi                    ; ref
    mov r13, rdx                    ; dst_va_ptr
    mov r14, rcx                    ; cur_va_ptr

    mov r15, [r12 + Q38TensorRef.nbytes]
    test r15, r15
    jnz .have_bytes
    mov qword [r13], 0
    xor eax, eax
    jmp .ret

.have_bytes:
    mov esi, [r12 + Q38TensorRef.shard_idx]
    mov rdi, rbx
    call wl_get_shard_fd
    test eax, eax
    js .ret
    mov ebp, eax                    ; fd

    mov rax, [r14]                  ; dst GPU VA
    mov [r13], rax
    mov r8, rax                     ; cur_dst
    mov r9, [r12 + Q38TensorRef.file_off] ; cur_foff
    mov r10, r15                    ; rem

.chunk_lp:
    test r10, r10
    jz .adv_cur
    mov r11, WL_STAGE_BYTES
    cmp r10, r11
    jae .c_ok
    mov r11, r10
.c_ok:
    push r8
    push r9
    push r10
    push r11
    mov edi, ebp
    mov rsi, [wl_stage_buf]
    mov rdx, r11
    mov rcx, r9
    call wl_pread_exact
    pop r11
    pop r10
    pop r9
    pop r8
    test eax, eax
    js .ret

    ; Copy stage_buf -> GPU VA (rep movsb / movsq)
    mov rdi, r8
    mov rsi, [wl_stage_buf]
    mov rcx, r11
    shr rcx, 3
    rep movsq
    mov rcx, r11
    and rcx, 7
    rep movsb

    add r8, r11
    add r9, r11
    sub r10, r11
    jmp .chunk_lp

.adv_cur:
    mov rax, [r14]
    add rax, r15
    add rax, (WL_ALIGN_TENSOR - 1)
    and rax, ~(WL_ALIGN_TENSOR - 1)
    mov [r14], rax
    xor eax, eax

.ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; Internal: wl_upload_q8(idx [rdi], ref [rsi], gpu [rdx], cur_va_ptr [rcx]) -> i32
; Uploads Q38Q8Ref -> Q38Q8Lin and derives gs = (wcols * 4) / scols
; ============================================================================
wl_upload_q8:
    push rbx
    push r12
    push r13
    push r14
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov r14, rcx

    lea rsi, [r12 + Q38Q8Ref.w]
    lea rdx, [r13 + Q38Q8Lin.w_va]
    mov rcx, r14
    call wl_upload_ref
    test eax, eax
    js .ret

    mov rdi, rbx
    lea rsi, [r12 + Q38Q8Ref.sc]
    lea rdx, [r13 + Q38Q8Lin.sc_va]
    mov rcx, r14
    call wl_upload_ref
    test eax, eax
    js .ret

    mov rdi, rbx
    lea rsi, [r12 + Q38Q8Ref.bi]
    lea rdx, [r13 + Q38Q8Lin.bi_va]
    mov rcx, r14
    call wl_upload_ref
    test eax, eax
    js .ret

    ; Compute gs = (w.meta * 4) / sc.meta (default 64 if 0)
    mov eax, [r12 + Q38Q8Ref.w + Q38TensorRef.meta]
    mov ecx, [r12 + Q38Q8Ref.sc + Q38TensorRef.meta]
    test ecx, ecx
    jz .def_gs
    shl eax, 2
    xor edx, edx
    div ecx
    mov [r13 + Q38Q8Lin.gs], eax
    jmp .ok
.def_gs:
    mov dword [r13 + Q38Q8Lin.gs], 64
.ok:
    xor eax, eax
.ret:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: wl_upload_stq(idx [rdi], ref [rsi], gpu [rdx], cur_va_ptr [rcx]) -> i32
; ============================================================================
wl_upload_stq:
    push rbx
    push r12
    push r13
    push r14
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov r14, rcx

    lea rsi, [r12 + Q38StqRef.trellis]
    lea rdx, [r13 + Q38StqLin.trellis_va]
    mov rcx, r14
    call wl_upload_ref
    test eax, eax
    js .ret

    mov rdi, rbx
    lea rsi, [r12 + Q38StqRef.suh]
    lea rdx, [r13 + Q38StqLin.suh_va]
    mov rcx, r14
    call wl_upload_ref
    test eax, eax
    js .ret

    mov rdi, rbx
    lea rsi, [r12 + Q38StqRef.svh]
    lea rdx, [r13 + Q38StqLin.svh_va]
    mov rcx, r14
    call wl_upload_ref
    test eax, eax
    js .ret

    mov eax, [r12 + Q38StqRef.trellis + Q38TensorRef.meta]
    mov ecx, eax
    and ecx, 0xFFFF
    mov [r13 + Q38StqLin.n_rate], ecx
    shr eax, 16
    and eax, 1
    mov [r13 + Q38StqLin.tile_order], eax
    xor eax, eax
.ret:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: wl_upload_hc(idx [rdi], ref [rsi], gpu [rdx], cur_va_ptr [rcx]) -> i32
; ============================================================================
wl_upload_hc:
    push rbx
    push r12
    push r13
    push r14
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov r14, rcx

    lea rsi, [r12 + Q38HcRef.norm]
    lea rdx, [r13 + Q38HcGpu.norm_va]
    mov rcx, r14
    call wl_upload_ref
    test eax, eax
    js .ret

    mov rdi, rbx
    lea rsi, [r12 + Q38HcRef.inject]
    lea rdx, [r13 + Q38HcGpu.inject_va]
    mov rcx, r14
    call wl_upload_ref
    test eax, eax
    js .ret

    mov rdi, rbx
    lea rsi, [r12 + Q38HcRef.down]
    lea rdx, [r13 + Q38HcGpu.down]
    mov rcx, r14
    call wl_upload_q8
    test eax, eax
    js .ret

    mov rdi, rbx
    lea rsi, [r12 + Q38HcRef.up]
    lea rdx, [r13 + Q38HcGpu.up]
    mov rcx, r14
    call wl_upload_q8
.ret:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: wl_upload_neg_exp_a(idx [rdi], ref [rsi], dst_va_ptr [rdx], cur_va_ptr [rcx]) -> i32
; Reads 48 BF16 A_log values, computes f32 -exp(A_log[i]) using x87 f2xm1/fscale,
; stores 48 f32s (192 B, aligned 256 B) into GPU memory
; ============================================================================
wl_upload_neg_exp_a:
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 128                    ; [rsp+0]=bf16[48] (96B), [rsp+96]=tmp_f32(4), [rsp+104]=cw(4)
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov r14, rcx

    mov esi, [r12 + Q38TensorRef.shard_idx]
    mov rdi, rbx
    call wl_get_shard_fd
    test eax, eax
    js .ret
    mov edi, eax
    lea rsi, [rsp + 0]
    mov rdx, [r12 + Q38TensorRef.nbytes]
    cmp rdx, 96
    jbe .len_ok
    mov edx, 96
.len_ok:
    mov rcx, [r12 + Q38TensorRef.file_off]
    call wl_pread_exact
    test eax, eax
    js .ret

    mov r8, [r14]                   ; dst GPU VA
    mov [r13], r8
    xor ecx, ecx                    ; i = 0..47
.lp:
    movzx eax, word [rsp + rcx*2]
    shl eax, 16
    movd xmm0, eax
    cvtss2sd xmm0, xmm0             ; x (f64)
    ; k = round_to_nearest(x / ln2), r = x - k * ln2 in [-ln2/2, ln2/2]
    movsd xmm1, xmm0
    mulsd xmm1, [f64_ln2_inv]
    cvtsd2si eax, xmm1              ; k (i32)
    cvtsi2sd xmm2, eax
    mulsd xmm2, [f64_ln2]
    subsd xmm0, xmm2                ; r (f64)
    ; Horner degree-7 exp(r) = 1 + r*(1 + r*(c2 + r*(c3 + r*(c4 + r*(c5 + r*(c6 + r*c7))))))
    movsd xmm1, [f64_c7]
    mulsd xmm1, xmm0
    addsd xmm1, [f64_c6]
    mulsd xmm1, xmm0
    addsd xmm1, [f64_c5]
    mulsd xmm1, xmm0
    addsd xmm1, [f64_c4]
    mulsd xmm1, xmm0
    addsd xmm1, [f64_c3]
    mulsd xmm1, xmm0
    addsd xmm1, [f64_c2]
    mulsd xmm1, xmm0
    addsd xmm1, [f64_one]
    mulsd xmm1, xmm0
    addsd xmm1, [f64_one]
    ; Multiply by 2^k in f64: bit-construct 2^k = ((k + 1023) << 52)
    add eax, 1023
    movsxd rdx, eax
    shl rdx, 52
    movq xmm2, rdx
    mulsd xmm1, xmm2                ; exp(x) (f64)
    cvtsd2ss xmm1, xmm1             ; exp(x) (f32)
    movd eax, xmm1
    xor eax, 0x80000000             ; -exp(x)
    mov [r8 + rcx*4], eax
    inc ecx
    cmp ecx, Q38_GDN_HV
    jb .lp

    add r8, 256
    mov [r14], r8
    xor eax, eax
.ret:
    add rsp, 128
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Internal: wl_upload_exp_scales(idx [rdi], lref [rsi], lgpu [rdx], cur_va_ptr [rcx]) -> i32
; Concatenates g0..g3 suh/svh scales contiguously into [512, dim] fp16 per proj.
; ============================================================================
wl_upload_exp_scales:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32
    ; [rsp+0]=lgpu, [rsp+8]=cur_va_ptr, [rsp+16]=proj, [rsp+24]=is_svh
    mov rbx, rdi                    ; idx
    mov r12, rsi                    ; lref
    mov [rsp + 0], rdx
    mov [rsp + 8], rcx

    ; 6 scale arrays: (proj=0..2) x (0=suh, 1=svh)
    xor r13d, r13d                  ; s_idx = 0..5
.s_lp:
    mov eax, r13d
    shr eax, 1                      ; proj = 0,1,2
    mov [rsp + 16], eax
    mov ecx, r13d
    and ecx, 1                      ; is_svh = 0,1
    mov [rsp + 24], ecx

    ; Record base VA in lgpu.exp_g_suh_va + s_idx*8
    mov r8, [rsp + 8]
    mov r9, [r8]                    ; base VA
    mov rdx, [rsp + 0]
    mov [rdx + Q38LayerGpu.exp_g_suh_va + r13*8], r9

    ; Concatenate groups g = 0..3
    xor r14d, r14d                  ; g = 0..3
.g_lp:
    mov eax, [r12 + Q38LayerRef.exp_grp_cnt + r14*4]
    test eax, eax
    jz .g_nx
    imul eax, r14d, 3
    add eax, [rsp + 16]
    imul rax, rax, Q38StqRef_size
    lea rsi, [r12 + Q38LayerRef.exp_grp + rax + Q38StqRef.suh]
    cmp dword [rsp + 24], 0
    je .got_ref
    lea rsi, [r12 + Q38LayerRef.exp_grp + rax + Q38StqRef.svh]
.got_ref:
    mov r15, [rsi + Q38TensorRef.nbytes]
    test r15, r15
    jz .g_nx
    push rsi
    mov edi, [rsi + Q38TensorRef.shard_idx]
    mov esi, edi
    mov rdi, rbx
    call wl_get_shard_fd
    pop rsi
    test eax, eax
    js .ret
    mov ebp, eax                    ; fd

    mov r8, [rsp + 8]
    mov r9, [r8]                    ; dst VA (unaligned concat across groups)
    mov r10, [rsi + Q38TensorRef.file_off]
    mov r11, r15                    ; rem
.sc_chk:
    test r11, r11
    jz .sc_adv
    mov rcx, WL_STAGE_BYTES
    cmp r11, rcx
    jae .sc_c
    mov rcx, r11
.sc_c:
    push r9
    push r10
    push r11
    push rcx
    mov edi, ebp
    mov rsi, [wl_stage_buf]
    mov rdx, rcx
    mov rcx, r10
    call wl_pread_exact
    pop rcx
    pop r11
    pop r10
    pop r9
    test eax, eax
    js .ret
    mov rdi, r9
    mov rsi, [wl_stage_buf]
    push rcx
    shr rcx, 3
    rep movsq
    pop rcx
    push rcx
    and rcx, 7
    rep movsb
    pop rcx
    add r9, rcx
    add r10, rcx
    sub r11, rcx
    jmp .sc_chk
.sc_adv:
    mov r8, [rsp + 8]
    mov [r8], r9
.g_nx:
    inc r14d
    cmp r14d, Q38_MAX_EXP_GROUPS
    jb .g_lp

    ; Align *cur_va_ptr to 256 after finishing all 512 experts' scales
    mov r8, [rsp + 8]
    mov rax, [r8]
    add rax, (WL_ALIGN_TENSOR - 1)
    and rax, ~(WL_ALIGN_TENSOR - 1)
    mov [r8], rax

    inc r13d
    cmp r13d, 6
    jb .s_lp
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
; q38_weights_load(w [rdi], cfg [rsi], kfd_copy_ctx [rdx]) -> i32
; ============================================================================
q38_weights_load:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 704
    ; [rsp+0]   idx_ptr (8)
    ; [rsp+8]   idx_mmap_sz (8)
    ; [rsp+16]  cur_va (8)
    ; [rsp+24]  kfd_copy_ctx (8)
    ; [rsp+32]  layer_shards[48] (192B) -> +32..+223
    ; [rsp+224] ws_cfg (144B) -> +224..+367
    ; [rsp+384] ple_mult[3] (24B)
    ; [rsp+416] ple_voc[16] (128B)
    ; [rsp+544] ple_off[16] (128B)
    ; [rsp+672] trunk_alloc_sz (8)

    mov rbx, rdi                    ; w (Q38Weights*)
    mov r12, rsi                    ; cfg (Q38InitCfg*)
    mov [rsp + 24], rdx             ; kfd_copy_ctx

    mov dword [wl_open_shard_idx], -1
    mov dword [wl_open_shard_fd], -1

    ; Zero Q38Weights and init layer_fds to -1
    mov rdi, rbx
    xor eax, eax
    mov rcx, Q38Weights_size
    rep stosb
    xor ecx, ecx
.z_fds:
    mov dword [rbx + Q38Weights.layer_fds + rcx*4], -1
    inc ecx
    cmp ecx, Q38_N_LAYERS
    jb .z_fds

    ; Allocate 2 MiB host staging buffer
    xor edi, edi
    mov rsi, WL_STAGE_BYTES
    mov edx, Q38_PROT_READ | Q38_PROT_WRITE
    mov r10d, Q38_MAP_PRIVATE | Q38_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, Q38_SYS_mmap
    syscall
    cmp rax, -4095
    jae .err_mmap
    mov [wl_stage_buf], rax

    ; Allocate Q38PackIndex temporary host buffer
    mov rax, Q38PackIndex_size
    add rax, 4095
    and rax, ~4095
    mov [rsp + 8], rax
    xor edi, edi
    mov rsi, rax
    mov edx, Q38_PROT_READ | Q38_PROT_WRITE
    mov r10d, Q38_MAP_PRIVATE | Q38_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, Q38_SYS_mmap
    syscall
    cmp rax, -4095
    jae .err_mmap
    mov [rsp + 0], rax
    mov r13, rax                    ; r13 = idx

    ; Allocate persistent ws_descs (24576 * 64 = 1.5 MiB) + exp_meta (24576 * 16 = 384 KiB) + exp_res_va (192 KiB)
    xor edi, edi
    mov rsi, (Q38_TOTAL_EXPERT_RECS * WsRecDesc_size)
    mov edx, Q38_PROT_READ | Q38_PROT_WRITE
    mov r10d, Q38_MAP_PRIVATE | Q38_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, Q38_SYS_mmap
    syscall
    cmp rax, -4095
    jae .err_mmap
    mov [rbx + Q38Weights.ws_descs_ptr], rax

    xor edi, edi
    mov rsi, (Q38_TOTAL_EXPERT_RECS * Q38ExpMeta_size)
    mov edx, Q38_PROT_READ | Q38_PROT_WRITE
    mov r10d, Q38_MAP_PRIVATE | Q38_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, Q38_SYS_mmap
    syscall
    cmp rax, -4095
    jae .err_mmap
    mov [rbx + Q38Weights.exp_meta_ptr], rax

    xor edi, edi
    mov rsi, (Q38_TOTAL_EXPERT_RECS * 8)
    mov edx, Q38_PROT_READ | Q38_PROT_WRITE
    mov r10d, Q38_MAP_PRIVATE | Q38_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, Q38_SYS_mmap
    syscall
    cmp rax, -4095
    jae .err_mmap
    mov [rbx + Q38Weights.exp_res_va_ptr], rax

    ; Scan pack directory
    mov rdi, r13
    mov rsi, [r12 + Q38InitCfg.pack_dir]
    mov rdx, [rbx + Q38Weights.ws_descs_ptr]
    mov rcx, [rbx + Q38Weights.exp_meta_ptr]
    lea r8, [rsp + 32]              ; layer_shards[48]
    call q38_pack_scan_dir
    test eax, eax
    js .fail_cleanup

    mov rax, [r13 + Q38PackIndex.max_slot_bytes]
    mov [rbx + Q38Weights.max_slot_bytes], rax
    mov rax, [r13 + Q38PackIndex.total_exp_bytes]
    mov [rbx + Q38Weights.total_exp_bytes], rax

    ; Allocate ONE contiguous GPU arena for ALL resident weights (trunk + globals + scales + PLE + MTP):
    ; Conservative exact upper bound:
    ;   embed(640M) + lm_head(650M) + 48 layers trunk(2.8G) + 48 layers scales(720M) + PLE(40M) + MTP(1.2G) = ~6.2 GiB.
    ; Compute actual tight upper bound: 6.5 GiB if MTP present else 5.2 GiB (or 6.8 GiB safe).
    ; Even better: sum exact bytes + 64 MiB alignment slack
    mov r14, (64 * 1024 * 1024)     ; slack
    ; Add embed + final_mixer + lm_head + ple + mtp + 48*layers
    mov rax, (5400 * 1024 * 1024)
    add r14, rax                    ; 5.4 GiB covers 2bpw/2.75bpw/4bpw trunk + embed + lm_head + scales
    cmp dword [r13 + Q38PackIndex.mtp + Q38MtpRef.present], 0
    je .no_mtp_sz
    cmp dword [r12 + Q38InitCfg.no_mtp], 0
    jne .no_mtp_sz
    add r14, (1400 * 1024 * 1024)   ; +1.4 GiB for MTP-1 (incl. 512 SPEC1 n=64 routed experts)
.no_mtp_sz:
    ; Align to 2 MiB
    add r14, 0x1FFFFF
    and r14, ~0x1FFFFF

    mov [rsp + 672], r14            ; trunk_alloc_sz
    mov rdi, r14
    mov esi, WL_KFD_WEIGHT_FLAGS
    call ws_alloc_contig
    test rax, rax
    jz .err_kfd
    mov [rsp + 16], rax             ; cur_va
    mov r15, rax                    ; arena_base

    ; 1. Upload globals: embed, final_mixer, lm_head
    mov rdi, r13
    lea rsi, [r13 + Q38PackIndex.embed]
    lea rdx, [rbx + Q38Weights.embed]
    lea rcx, [rsp + 16]
    call wl_upload_q8
    test eax, eax
    js .fail_cleanup

    mov rdi, r13
    lea rsi, [r13 + Q38PackIndex.final_mixer]
    lea rdx, [rbx + Q38Weights.final_mixer]
    lea rcx, [rsp + 16]
    call wl_upload_hc
    test eax, eax
    js .fail_cleanup

    mov rdi, r13
    lea rsi, [r13 + Q38PackIndex.lm_head]
    lea rdx, [rbx + Q38Weights.lm_head]
    lea rcx, [rsp + 16]
    call wl_upload_stq
    test eax, eax
    js .fail_cleanup

    ; 2. Upload PLE weights (if present and !no_ple)
    cmp dword [r13 + Q38PackIndex.ple + Q38PleRef.present], 0
    je .skip_ple
    cmp dword [r12 + Q38InitCfg.no_ple], 0
    jne .skip_ple

    mov rdi, r13
    lea rsi, [r13 + Q38PackIndex.ple + Q38PleRef.key_proj]
    lea rdx, [rbx + Q38Weights.ple + Q38PleGpu.key_proj]
    lea rcx, [rsp + 16]
    call wl_upload_q8
    test eax, eax
    js .fail_cleanup

    mov rdi, r13
    lea rsi, [r13 + Q38PackIndex.ple + Q38PleRef.val_proj]
    lea rdx, [rbx + Q38Weights.ple + Q38PleGpu.val_proj]
    lea rcx, [rsp + 16]
    call wl_upload_q8
    test eax, eax
    js .fail_cleanup

    mov rdi, r13
    lea rsi, [r13 + Q38PackIndex.ple + Q38PleRef.conv_w]
    lea rdx, [rbx + Q38Weights.ple + Q38PleGpu.conv_w_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup

    mov rdi, r13
    lea rsi, [r13 + Q38PackIndex.ple + Q38PleRef.norm_conv]
    lea rdx, [rbx + Q38Weights.ple + Q38PleGpu.norm_conv_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup

    mov rdi, r13
    lea rsi, [r13 + Q38PackIndex.ple + Q38PleRef.norm_key]
    lea rdx, [rbx + Q38Weights.ple + Q38PleGpu.norm_key_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup

    mov rdi, r13
    lea rsi, [r13 + Q38PackIndex.ple + Q38PleRef.norm_query]
    lea rdx, [rbx + Q38Weights.ple + Q38PleGpu.norm_query_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup

    ; Open ngram_table.bin & load hash parameters from safetensors
    lea rdi, [rbx + Q38Weights.ple_table]
    mov rsi, [r12 + Q38InitCfg.pack_dir]
    mov edx, [r12 + Q38InitCfg.ple_cache_rows]
    call q38_ple_open
    test eax, eax
    js .skip_ple                    ; graceful if ngram_table.bin absent

    ; Read layer_multipliers[3], ngram_heads_vocab_sizes[16], ngram_heads_offsets[16]
    mov esi, [r13 + Q38PackIndex.ple + Q38PleRef.layer_mult + Q38TensorRef.shard_idx]
    mov rdi, r13
    call wl_get_shard_fd
    test eax, eax
    js .fail_cleanup
    mov edi, eax
    lea rsi, [rsp + 384]
    mov edx, 24
    mov rcx, [r13 + Q38PackIndex.ple + Q38PleRef.layer_mult + Q38TensorRef.file_off]
    call wl_pread_exact
    test eax, eax
    js .fail_cleanup

    mov esi, [r13 + Q38PackIndex.ple + Q38PleRef.head_voc + Q38TensorRef.shard_idx]
    mov rdi, r13
    call wl_get_shard_fd
    test eax, eax
    js .fail_cleanup
    mov edi, eax
    lea rsi, [rsp + 416]
    mov edx, 128
    mov rcx, [r13 + Q38PackIndex.ple + Q38PleRef.head_voc + Q38TensorRef.file_off]
    call wl_pread_exact
    test eax, eax
    js .fail_cleanup

    mov esi, [r13 + Q38PackIndex.ple + Q38PleRef.head_offs + Q38TensorRef.shard_idx]
    mov rdi, r13
    call wl_get_shard_fd
    test eax, eax
    js .fail_cleanup
    mov edi, eax
    lea rsi, [rsp + 544]
    mov edx, 128
    mov rcx, [r13 + Q38PackIndex.ple + Q38PleRef.head_offs + Q38TensorRef.file_off]
    call wl_pread_exact
    test eax, eax
    js .fail_cleanup

    lea rdi, [rbx + Q38Weights.ple_table]
    lea rsi, [rsp + 384]
    lea rdx, [rsp + 416]
    lea rcx, [rsp + 544]
    call q38_ple_set_params
    mov dword [rbx + Q38Weights.ple + Q38PleGpu.present], 1
.skip_ple:

    ; 3. Upload all 48 layers' resident trunk + scales
    xor ebp, ebp                    ; L = 0..47
    xor r8d, r8d                    ; gdn_idx
    xor r9d, r9d                    ; attn_idx
.layer_lp:
    cmp ebp, Q38_N_LAYERS
    jae .layers_done
    push r8
    push r9

    imul rax, rbp, Q38LayerRef_size
    lea r14, [r13 + Q38PackIndex.layers + rax] ; lref
    imul rax, rbp, Q38LayerGpu_size
    lea r15, [rbx + Q38Weights.layers + rax]   ; lgpu

    ; HC attn + mlp
    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.hc_attn]
    lea rdx, [r15 + Q38LayerGpu.hc_attn]
    lea rcx, [rsp + 32]             ; &cur_va (+16 for 2 pushes)
    call wl_upload_hc
    test eax, eax
    js .layer_err

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.hc_mlp]
    lea rdx, [r15 + Q38LayerGpu.hc_mlp]
    lea rcx, [rsp + 32]
    call wl_upload_hc
    test eax, eax
    js .layer_err

    ; Shared expert STQ + router BF16 + sh_gate_w BF16
    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.sh_gate]
    lea rdx, [r15 + Q38LayerGpu.sh_gate]
    lea rcx, [rsp + 32]
    call wl_upload_stq
    test eax, eax
    js .layer_err

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.sh_up]
    lea rdx, [r15 + Q38LayerGpu.sh_up]
    lea rcx, [rsp + 32]
    call wl_upload_stq
    test eax, eax
    js .layer_err

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.sh_down]
    lea rdx, [r15 + Q38LayerGpu.sh_down]
    lea rcx, [rsp + 32]
    call wl_upload_stq
    test eax, eax
    js .layer_err

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.router_w]
    lea rdx, [r15 + Q38LayerGpu.router_w_va]
    lea rcx, [rsp + 32]
    call wl_upload_ref
    test eax, eax
    js .layer_err

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.sh_gate_w]
    lea rdx, [r15 + Q38LayerGpu.sh_gate_w_va]
    lea rcx, [rsp + 32]
    call wl_upload_ref
    test eax, eax
    js .layer_err

    ; Routed expert suh/svh scales (concatenated g0..g3 -> [512, dim] fp16)
    mov rdi, r13
    mov rsi, r14
    mov rdx, r15
    lea rcx, [rsp + 32]
    call wl_upload_exp_scales
    test eax, eax
    js .layer_err

    ; Metadata
    mov eax, [r13 + Q38PackIndex.exp_fmt]
    mov [r15 + Q38LayerGpu.exp_fmt], eax
    mov eax, [r13 + Q38PackIndex.exp_win_flags]
    mov [r15 + Q38LayerGpu.exp_win_flags], eax
    mov eax, [r14 + Q38LayerRef.exp_grp + Q38StqRef.trellis + Q38TensorRef.meta]
    shr eax, 16
    and eax, 1
    mov [r15 + Q38LayerGpu.exp_tile_order], eax

    ; Token mixer: Full Attn if (L & 3) == 3, else GDN
    mov eax, ebp
    and eax, 3
    cmp eax, 3
    je .is_full_layer

    ; --- GDN layer ---
    mov dword [r15 + Q38LayerGpu.is_full_attn], 0
    mov rax, [rsp + 8]              ; saved r8 = gdn_idx
    mov [r15 + Q38LayerGpu.state_idx], eax
    inc qword [rsp + 8]

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.lin0]
    lea rdx, [r15 + Q38LayerGpu.lin0]
    lea rcx, [rsp + 32]
    call wl_upload_stq
    test eax, eax
    js .layer_err

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.lin1]
    lea rdx, [r15 + Q38LayerGpu.lin1]
    lea rcx, [rsp + 32]
    call wl_upload_stq
    test eax, eax
    js .layer_err

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.lin2]
    lea rdx, [r15 + Q38LayerGpu.lin2]
    lea rcx, [rsp + 32]
    call wl_upload_stq
    test eax, eax
    js .layer_err

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.gdn_a]
    lea rdx, [r15 + Q38LayerGpu.gdn_a]
    lea rcx, [rsp + 32]
    call wl_upload_q8
    test eax, eax
    js .layer_err

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.gdn_b]
    lea rdx, [r15 + Q38LayerGpu.gdn_b]
    lea rcx, [rsp + 32]
    call wl_upload_q8
    test eax, eax
    js .layer_err

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.p0]
    lea rdx, [r15 + Q38LayerGpu.p0_va]
    lea rcx, [rsp + 32]
    call wl_upload_ref
    test eax, eax
    js .layer_err

    ; Precompute f32 -exp(A_log[48]) -> p1_va
    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.p1]
    lea rdx, [r15 + Q38LayerGpu.p1_va]
    lea rcx, [rsp + 32]
    call wl_upload_neg_exp_a
    test eax, eax
    js .layer_err

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.p2]
    lea rdx, [r15 + Q38LayerGpu.p2_va]
    lea rcx, [rsp + 32]
    call wl_upload_ref
    test eax, eax
    js .layer_err

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.p3]
    lea rdx, [r15 + Q38LayerGpu.p3_va]
    lea rcx, [rsp + 32]
    call wl_upload_ref
    test eax, eax
    js .layer_err
    jmp .layer_next

    ; --- Full Attn + QSA layer ---
.is_full_layer:
    mov dword [r15 + Q38LayerGpu.is_full_attn], 1
    mov rax, [rsp + 0]              ; saved r9 = attn_idx
    mov [r15 + Q38LayerGpu.state_idx], eax
    inc qword [rsp + 0]

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.lin0]
    lea rdx, [r15 + Q38LayerGpu.lin0]
    lea rcx, [rsp + 32]
    call wl_upload_stq
    test eax, eax
    js .layer_err
    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.lin1]
    lea rdx, [r15 + Q38LayerGpu.lin1]
    lea rcx, [rsp + 32]
    call wl_upload_stq
    test eax, eax
    js .layer_err
    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.lin2]
    lea rdx, [r15 + Q38LayerGpu.lin2]
    lea rcx, [rsp + 32]
    call wl_upload_stq
    test eax, eax
    js .layer_err
    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.lin3]
    lea rdx, [r15 + Q38LayerGpu.lin3]
    lea rcx, [rsp + 32]
    call wl_upload_stq
    test eax, eax
    js .layer_err
    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.lin4]
    lea rdx, [r15 + Q38LayerGpu.lin4]
    lea rcx, [rsp + 32]
    call wl_upload_stq
    test eax, eax
    js .layer_err

    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.p0]
    lea rdx, [r15 + Q38LayerGpu.p0_va]
    lea rcx, [rsp + 32]
    call wl_upload_ref
    test eax, eax
    js .layer_err
    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.p1]
    lea rdx, [r15 + Q38LayerGpu.p1_va]
    lea rcx, [rsp + 32]
    call wl_upload_ref
    test eax, eax
    js .layer_err
    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.p2]
    lea rdx, [r15 + Q38LayerGpu.p2_va]
    lea rcx, [rsp + 32]
    call wl_upload_ref
    test eax, eax
    js .layer_err
    mov rdi, r13
    lea rsi, [r14 + Q38LayerRef.p3]
    lea rdx, [r15 + Q38LayerGpu.p3_va]
    lea rcx, [rsp + 32]
    call wl_upload_ref
    test eax, eax
    js .layer_err

.layer_next:
    pop r9
    pop r8
    inc ebp
    jmp .layer_lp

.layer_err:
    pop r9
    pop r8
    jmp .fail_cleanup

.layers_done:
    ; 4. Upload optional MTP-1 weights (if present and !no_mtp)
    cmp dword [r13 + Q38PackIndex.mtp + Q38MtpRef.present], 0
    je .skip_mtp
    cmp dword [r12 + Q38InitCfg.no_mtp], 0
    jne .skip_mtp

    lea r14, [r13 + Q38PackIndex.mtp]
    lea r15, [rbx + Q38Weights.mtp]
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.pre_norm_emb]
    lea rdx, [r15 + Q38MtpGpu.pre_norm_emb_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.pre_norm_hid]
    lea rdx, [r15 + Q38MtpGpu.pre_norm_hid_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.fc_emb]
    lea rdx, [r15 + Q38MtpGpu.fc_emb]
    lea rcx, [rsp + 16]
    call wl_upload_q8
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.fc_hid]
    lea rdx, [r15 + Q38MtpGpu.fc_hid]
    lea rcx, [rsp + 16]
    call wl_upload_q8
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.hc_attn]
    lea rdx, [r15 + Q38MtpGpu.hc_attn]
    lea rcx, [rsp + 16]
    call wl_upload_hc
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.hc_mlp]
    lea rdx, [r15 + Q38MtpGpu.hc_mlp]
    lea rcx, [rsp + 16]
    call wl_upload_hc
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.mixer]
    lea rdx, [r15 + Q38MtpGpu.mixer]
    lea rcx, [rsp + 16]
    call wl_upload_hc
    test eax, eax
    js .fail_cleanup

    ; MTP full attn Q8 + norms
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.q_proj]
    lea rdx, [r15 + Q38MtpGpu.q_proj]
    lea rcx, [rsp + 16]
    call wl_upload_q8
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.k_proj]
    lea rdx, [r15 + Q38MtpGpu.k_proj]
    lea rcx, [rsp + 16]
    call wl_upload_q8
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.v_proj]
    lea rdx, [r15 + Q38MtpGpu.v_proj]
    lea rcx, [rsp + 16]
    call wl_upload_q8
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.o_proj]
    lea rdx, [r15 + Q38MtpGpu.o_proj]
    lea rcx, [rsp + 16]
    call wl_upload_q8
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.idx_qk]
    lea rdx, [r15 + Q38MtpGpu.idx_qk]
    lea rcx, [rsp + 16]
    call wl_upload_q8
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.q_norm]
    lea rdx, [r15 + Q38MtpGpu.q_norm_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.k_norm]
    lea rdx, [r15 + Q38MtpGpu.k_norm_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.idx_q_norm]
    lea rdx, [r15 + Q38MtpGpu.idx_q_norm_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.idx_k_norm]
    lea rdx, [r15 + Q38MtpGpu.idx_k_norm_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup

    ; MTP MoE router + shared + routed SPEC1 n=64 resident
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.router_w]
    lea rdx, [r15 + Q38MtpGpu.router_w_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.sh_gate_w]
    lea rdx, [r15 + Q38MtpGpu.sh_gate_w_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.sh_gate]
    lea rdx, [r15 + Q38MtpGpu.sh_gate]
    lea rcx, [rsp + 16]
    call wl_upload_q8
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.sh_up]
    lea rdx, [r15 + Q38MtpGpu.sh_up]
    lea rcx, [rsp + 16]
    call wl_upload_q8
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.sh_down]
    lea rdx, [r15 + Q38MtpGpu.sh_down]
    lea rcx, [rsp + 16]
    call wl_upload_q8
    test eax, eax
    js .fail_cleanup

    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.exp_gate + Q38StqRef.trellis]
    lea rdx, [r15 + Q38MtpGpu.exp_g_trellis_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.exp_up + Q38StqRef.trellis]
    lea rdx, [r15 + Q38MtpGpu.exp_u_trellis_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.exp_down + Q38StqRef.trellis]
    lea rdx, [r15 + Q38MtpGpu.exp_d_trellis_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup

    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.exp_gate + Q38StqRef.suh]
    lea rdx, [r15 + Q38MtpGpu.exp_g_suh_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.exp_gate + Q38StqRef.svh]
    lea rdx, [r15 + Q38MtpGpu.exp_g_svh_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.exp_up + Q38StqRef.suh]
    lea rdx, [r15 + Q38MtpGpu.exp_u_suh_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.exp_up + Q38StqRef.svh]
    lea rdx, [r15 + Q38MtpGpu.exp_u_svh_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.exp_down + Q38StqRef.suh]
    lea rdx, [r15 + Q38MtpGpu.exp_d_suh_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup
    mov rdi, r13
    lea rsi, [r14 + Q38MtpRef.exp_down + Q38StqRef.svh]
    lea rdx, [r15 + Q38MtpGpu.exp_d_svh_va]
    lea rcx, [rsp + 16]
    call wl_upload_ref
    test eax, eax
    js .fail_cleanup

    mov eax, [r14 + Q38MtpRef.exp_gate + Q38StqRef.trellis + Q38TensorRef.meta]
    and eax, 0xFFFF
    mov [r15 + Q38MtpGpu.exp_n_rate], eax
    mov rax, [r14 + Q38MtpRef.exp_gate + Q38StqRef.trellis + Q38TensorRef.nbytes]
    shr rax, 9                      ; / 512 experts
    mov [r15 + Q38MtpGpu.exp_tile_bytes_g], rax
    mov rax, [r14 + Q38MtpRef.exp_down + Q38StqRef.trellis + Q38TensorRef.nbytes]
    shr rax, 9
    mov [r15 + Q38MtpGpu.exp_tile_bytes_d], rax
    mov dword [r15 + Q38MtpGpu.present], 1
.skip_mtp:

    call wl_close_shard_cache

    ; Record resident trunk GPU bytes allocated
    mov rax, [rsp + 672]
    mov [rbx + Q38Weights.resident_gpu_bytes], rax

    ; 5. Routed Experts: decide 100% RESIDENT (Strix Halo unified, !force_stream) vs 2-HOP WsEngine (gfx1201)
    cmp dword [r12 + Q38InitCfg.is_unified], 0
    je .setup_ws_2hop
    cmp dword [r12 + Q38InitCfg.force_stream], 0
    jne .setup_ws_2hop
    cmp dword [r12 + Q38InitCfg.ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .setup_ws_2hop

    ; --- 100% RESIDENT ROUTED EXPERTS (Strix Halo 128 GB unified: ~29.27 GiB exact) ---
    mov rdi, [rbx + Q38Weights.total_exp_bytes]
    add rdi, 0x1FFFFF
    and rdi, ~0x1FFFFF
    push rdi
    mov esi, WL_KFD_WEIGHT_FLAGS
    call ws_alloc_contig
    pop rcx
    test rax, rax
    jz .err_kfd
    mov r14, rax                    ; cur_exp_va
    add [rbx + Q38Weights.resident_gpu_bytes], rcx

    ; Stream all 48 layers x 512 experts directly into contiguous resident memory
    xor ebp, ebp                    ; L = 0..47
.res_l:
    cmp ebp, Q38_N_LAYERS
    jae .res_done
    mov esi, [rsp + 32 + rbp*4]     ; shard_idx for layer L
    mov rdi, r13
    call wl_get_shard_fd
    test eax, eax
    js .fail_cleanup
    mov r15d, eax                   ; fd

    xor r8d, r8d                    ; e = 0..511
.res_e:
    cmp r8d, Q38_N_EXPERTS
    jae .res_l_nx
    mov eax, ebp
    shl eax, 9
    add eax, r8d                    ; rec_id
    mov r9, [rbx + Q38Weights.exp_res_va_ptr]
    mov [r9 + rax*8], r14           ; exp_res_va[rec_id] = cur_exp_va

    shl rax, 6
    add rax, [rbx + Q38Weights.ws_descs_ptr] ; WsRecDesc*
    mov r10, rax

    ; Load 3 segments (gate, up, dn) into r14 + seg_dst_off[s]
    xor r9d, r9d                    ; s = 0..2
.res_s:
    mov r11d, [r10 + WsRecDesc.seg_len + r9*4]
    test r11d, r11d
    jz .res_s_nx
    mov eax, [r10 + WsRecDesc.seg_dst_off + r9*4]
    lea rsi, [r14 + rax]            ; dst GPU VA (unified CPU-writable directly)
    mov rcx, [r10 + WsRecDesc.seg_off + r9*8]
    push r8
    push r9
    push r10
    mov edi, r15d
    mov rdx, r11
    call wl_pread_exact
    pop r10
    pop r9
    pop r8
    test eax, eax
    js .fail_cleanup
.res_s_nx:
    inc r9d
    cmp r9d, 3
    jb .res_s

    ; Advance r14 by align256(seg_dst_off[2] + seg_len[2])
    mov eax, [r10 + WsRecDesc.seg_dst_off + 8]
    add eax, [r10 + WsRecDesc.seg_len + 8]
    add eax, 255
    and eax, ~255
    add r14, rax

    inc r8d
    jmp .res_e

.res_l_nx:
    inc ebp
    jmp .res_l

.res_done:
    call wl_close_shard_cache
    mov dword [rbx + Q38Weights.resident_experts], 1
    jmp .load_success

    ; ========================================================================
    ; STRICT 2-HOP WsEngine STREAMING PATH (1x R9700 32 GB: SSD -> Pool B -> Pool A)
    ; ========================================================================
.setup_ws_2hop:
    call wl_close_shard_cache

    ; Determine WsEngine mode:
    ;   Discrete gfx1201: always WS_MODE_RAM_TO_VRAM (1) or WS_MODE_SSD_TO_RAM_TO_VRAM (2)
    ;   Unified gfx1151 : WS_MODE_SSD_TO_UNIFIED (3)
    mov eax, [r12 + Q38InitCfg.ws_mode]
    test eax, eax
    jnz .ws_mode_set
    cmp dword [r12 + Q38InitCfg.is_unified], 0
    jne .ws_def_uni
    mov eax, WS_MODE_SSD_TO_RAM_TO_VRAM
    jmp .ws_mode_set
.ws_def_uni:
    mov eax, WS_MODE_SSD_TO_UNIFIED
.ws_mode_set:
    mov [rbx + Q38Weights.ws_mode], eax

    ; Open all 48 layer-*.safetensors fds
    xor ebp, ebp
.open_l_fds:
    cmp ebp, Q38_N_LAYERS
    jae .l_fds_done
    mov eax, [rsp + 32 + rbp*4]     ; shard_idx
    imul rax, rax, Q38_SHARD_PATH_MAX
    lea rdi, [r13 + Q38PackIndex.shard_paths + rax]
    mov esi, Q38_O_RDONLY
    cmp dword [r12 + Q38InitCfg.use_odirect], 0
    je .no_odir
    or esi, Q38_O_DIRECT
.no_odir:
    xor edx, edx
    mov eax, Q38_SYS_open
    syscall
    test rax, rax
    jns .fd_ok
    ; Fallback without O_DIRECT if filesystem rejects it
    mov eax, [rsp + 32 + rbp*4]
    imul rax, rax, Q38_SHARD_PATH_MAX
    lea rdi, [r13 + Q38PackIndex.shard_paths + rax]
    mov esi, Q38_O_RDONLY
    xor edx, edx
    mov eax, Q38_SYS_open
    syscall
    test rax, rax
    js .err_open
.fd_ok:
    mov [rbx + Q38Weights.layer_fds + rbp*4], eax
    inc ebp
    jmp .open_l_fds
.l_fds_done:
    mov dword [rbx + Q38Weights.n_layer_fds], Q38_N_LAYERS

    ; Resolve Pool A (VRAM) & Pool B (RAM/GTT) budgets & slot counts
    mov r14, [rbx + Q38Weights.max_slot_bytes]  ; slot_bytes (4096-aligned, ~1.5 MiB)
    mov rax, [r12 + Q38InitCfg.pool_b_bytes]
    test rax, rax
    jnz .pb_ok
    mov rax, WL_DEFAULT_POOL_B
.pb_ok:
    xor edx, edx
    div r14
    mov r8d, eax                    ; pool_b_slots
    imul rax, r14
    mov [rbx + Q38Weights.ws_pool_b_bytes], rax

    ; Pool A (0 if unified)
    xor r9d, r9d                    ; pool_a_slots = 0
    mov qword [rbx + Q38Weights.ws_pool_a_bytes], 0
    cmp dword [rbx + Q38Weights.ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .pa_done
    mov rax, [r12 + Q38InitCfg.pool_a_bytes]
    test rax, rax
    jnz .pa_ok
    mov rax, WL_DEFAULT_POOL_A
.pa_ok:
    xor edx, edx
    div r14
    mov r9d, eax                    ; pool_a_slots
    imul rax, r14
    mov [rbx + Q38Weights.ws_pool_a_bytes], rax
.pa_done:

    ; Allocate Pool B (GTT / Unified) and Pool A (VRAM)
    push r8
    push r9
    mov rdi, [rbx + Q38Weights.ws_pool_b_bytes]
    mov esi, WL_KFD_POOL_B_FLAGS
    call ws_alloc_contig
    pop r9
    pop r8
    test rax, rax
    jz .err_kfd
    mov [rbx + Q38Weights.ws_pool_b_va], rax

    mov qword [rbx + Q38Weights.ws_pool_a_va], 0
    test r9d, r9d
    jz .pa_alloc_done
    push r8
    push r9
    mov rdi, [rbx + Q38Weights.ws_pool_a_bytes]
    mov esi, WL_KFD_VRAM_PUBLIC
    call ws_alloc_contig
    pop r9
    pop r8
    test rax, rax
    jz .err_kfd
    mov [rbx + Q38Weights.ws_pool_a_va], rax
.pa_alloc_done:

    ; Allocate WsEngine (4096 B) + WsEngine metadata buffer in one mmap
    push r8
    push r9
    mov edi, Q38_TOTAL_EXPERT_RECS
    mov esi, r8d                    ; n_host_slots (Pool B)
    mov edx, r9d                    ; n_vram_slots (Pool A)
    call ws_meta_size
    add rax, 4095
    and rax, ~4095
    add rax, 4096                   ; +4 KiB for WsEngine struct at base
    mov [rbx + Q38Weights.ws_meta_bytes], rax
    xor edi, edi
    mov rsi, rax
    mov edx, Q38_PROT_READ | Q38_PROT_WRITE
    mov r10d, Q38_MAP_PRIVATE | Q38_MAP_ANONYMOUS
    mov r8, -1
    xor r9d, r9d
    mov eax, Q38_SYS_mmap
    syscall
    pop r9
    pop r8
    cmp rax, -4095
    jae .err_mmap
    mov [rbx + Q38Weights.ws_ptr], rax

    ; Populate WsConfig at [rsp + 224]
    lea rdi, [rsp + 224]
    xor eax, eax
    mov ecx, WsConfig_size
    rep stosb
    lea r10, [rsp + 224]
    mov eax, [rbx + Q38Weights.ws_mode]
    mov [r10 + WsConfig.mode], eax
    mov dword [r10 + WsConfig.n_records], Q38_TOTAL_EXPERT_RECS
    mov [r10 + WsConfig.slot_bytes], r14
    mov [r10 + WsConfig.n_vram_slots], r9d
    mov [r10 + WsConfig.n_host_slots], r8d
    mov rax, [rbx + Q38Weights.ws_pool_a_va]
    mov [r10 + WsConfig.vram_arena_gpu], rax
    mov rax, [rbx + Q38Weights.ws_pool_b_va]
    mov [r10 + WsConfig.host_arena_cpu], rax
    mov [r10 + WsConfig.host_arena_gpu], rax
    mov rax, [rbx + Q38Weights.ws_ptr]
    add rax, 4096
    mov [r10 + WsConfig.meta_mem], rax
    mov rax, [rbx + Q38Weights.ws_meta_bytes]
    sub rax, 4096
    mov [r10 + WsConfig.meta_bytes], rax
    mov dword [r10 + WsConfig.ssd_fd], -1
    mov dword [r10 + WsConfig.use_uring], 1
    lea rax, [rbx + Q38Weights.layer_fds]
    mov [r10 + WsConfig.file_fds], rax
    mov dword [r10 + WsConfig.num_files], Q38_N_LAYERS
    mov eax, [r12 + Q38InitCfg.promote_thresh]
    test eax, eax
    jnz .pt_ok
    mov eax, 2
.pt_ok:
    mov [r10 + WsConfig.promote_thresh], eax
    ; Always bounce O_DIRECT through MAP_ANONYMOUS for KFD GTT (VM_PFNMAP)
    cmp dword [r12 + Q38InitCfg.use_odirect], 0
    je .cfg_copy
    mov dword [r10 + WsConfig.cfg_flags], (WS_CFG_ODIRECT | WS_CFG_ODIRECT_BOUNCE)
.cfg_copy:
    ; Wire async GPU copy queue callbacks (for Pool B -> Pool A 2-hop transfers)
    mov rax, [rsp + 24]             ; kfd_copy_ctx
    test rax, rax
    jz .do_ws_init
    mov [r10 + WsConfig.copy_ctx], rax
    lea rax, [ws_kfd_copy_submit]
    mov [r10 + WsConfig.copy_submit], rax
    lea rax, [ws_kfd_copy_done]
    mov [r10 + WsConfig.copy_done], rax
    lea rax, [ws_kfd_copy_flush]
    mov [r10 + WsConfig.copy_flush], rax

.do_ws_init:
    mov rdi, [rbx + Q38Weights.ws_ptr]
    mov rsi, r10
    call ws_init
    test eax, eax
    js .err_ws

    ; Register all 24,576 records with ws_set_rec + ws_set_rec_file
    xor ebp, ebp                    ; rec_id = 0..24575
.reg_rec:
    cmp ebp, Q38_TOTAL_EXPERT_RECS
    jae .reg_done
    mov rax, rbp
    shl rax, 6
    add rax, [rbx + Q38Weights.ws_descs_ptr]
    mov rdi, [rbx + Q38Weights.ws_ptr]
    mov esi, ebp
    mov rdx, rax
    xor ecx, ecx
    call ws_set_rec
    mov rdi, [rbx + Q38Weights.ws_ptr]
    mov esi, ebp
    mov edx, ebp
    shr edx, 9                      ; file_idx = layer L (0..47)
    call ws_set_rec_file
    inc ebp
    jmp .reg_rec
.reg_done:

    ; If WS_MODE_RAM_TO_VRAM (mode 1), preload all records into Pool B RAM
    cmp dword [rbx + Q38Weights.ws_mode], WS_MODE_RAM_TO_VRAM
    jne .ws_ready
    mov rdi, [rbx + Q38Weights.ws_ptr]
    call ws_preload_host
    test eax, eax
    js .err_ws
.ws_ready:
    mov dword [rbx + Q38Weights.ws_active], 1

.load_success:
%ifndef GFX1151
    call kfd_hdp_flush
%endif
    ; Free temporary Q38PackIndex and wl_stage_buf
    mov rdi, [rsp + 0]
    mov rsi, [rsp + 8]
    mov eax, Q38_SYS_munmap
    syscall
    mov rdi, [wl_stage_buf]
    mov rsi, WL_STAGE_BYTES
    mov eax, Q38_SYS_munmap
    syscall
    mov qword [wl_stage_buf], 0
    xor eax, eax
    jmp .ret

.err_open:
    mov eax, Q38_ERR_OPEN
    jmp .fail_cleanup
.err_mmap:
    mov eax, Q38_ERR_MMAP
    jmp .fail_cleanup
.err_kfd:
    mov eax, Q38_ERR_KFD
    jmp .fail_cleanup
.err_ws:
    mov eax, Q38_ERR_WS
.fail_cleanup:
    push rax
    call wl_close_shard_cache
    mov rdi, [rsp + 8]
    test rdi, rdi
    jz .fc_st
    mov rsi, [rsp + 16]
    mov eax, Q38_SYS_munmap
    syscall
.fc_st:
    mov rdi, [wl_stage_buf]
    test rdi, rdi
    jz .fc_pop
    mov rsi, WL_STAGE_BYTES
    mov eax, Q38_SYS_munmap
    syscall
    mov qword [wl_stage_buf], 0
.fc_pop:
    pop rax
.ret:
    add rsp, 704
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; q38_weights_unload(w [rdi])
; ============================================================================
q38_weights_unload:
    push rbx
    push r12
    mov rbx, rdi
    cmp dword [rbx + Q38Weights.ws_active], 0
    je .no_ws
    mov rdi, [rbx + Q38Weights.ws_ptr]
    call ws_destroy
    mov rdi, [rbx + Q38Weights.ws_ptr]
    mov rsi, [rbx + Q38Weights.ws_meta_bytes]
    mov eax, Q38_SYS_munmap
    syscall
    mov dword [rbx + Q38Weights.ws_active], 0
.no_ws:
    xor r12d, r12d
.cl_fds:
    cmp r12d, Q38_N_LAYERS
    jae .cl_ple
    mov edi, [rbx + Q38Weights.layer_fds + r12*4]
    test edi, edi
    js .cl_nx
    mov eax, Q38_SYS_close
    syscall
    mov dword [rbx + Q38Weights.layer_fds + r12*4], -1
.cl_nx:
    inc r12d
    jmp .cl_fds
.cl_ple:
    lea rdi, [rbx + Q38Weights.ple_table]
    call q38_ple_close
    pop r12
    pop rbx
    ret

; ============================================================================
; Expert Batch Resolution API (transparently handles Resident OR 2-Hop WsEngine)
; ============================================================================
q38_weights_prefetch_batch:
    cmp dword [rdi + Q38Weights.ws_active], 0
    je .pf_noop
    mov rdi, [rdi + Q38Weights.ws_ptr]
    jmp ws_prefetch_batch
.pf_noop:
    xor eax, eax
    ret

q38_weights_resolve_batch:
    ; (w [rdi], rec_ids [rsi], count [edx], flags [ecx], out_vas [r8]) -> i32
    cmp dword [rdi + Q38Weights.ws_active], 0
    jne .res_ws
    ; Resident fast path: out_vas[i] = exp_res_va[rec_ids[i]]
    mov r9, [rdi + Q38Weights.exp_res_va_ptr]
    xor eax, eax
.res_lp:
    cmp eax, edx
    jae .res_ok
    mov r10d, [rsi + rax*4]
    mov r11, [r9 + r10*8]
    mov [r8 + rax*8], r11
    inc eax
    jmp .res_lp
.res_ok:
    xor eax, eax
    ret
.res_ws:
    mov rdi, [rdi + Q38Weights.ws_ptr]
    jmp ws_wait_batch

q38_weights_unpin_batch:
    cmp dword [rdi + Q38Weights.ws_active], 0
    je .up_noop
    mov rdi, [rdi + Q38Weights.ws_ptr]
    jmp ws_unpin_batch
.up_noop:
    ret

q38_weights_get_stats:
    cmp dword [rdi + Q38Weights.ws_active], 0
    je .st_zero
    mov rdi, [rdi + Q38Weights.ws_ptr]
    call ws_get_stats
    mov eax, 1
    ret
.st_zero:
    xor eax, eax
    ret
