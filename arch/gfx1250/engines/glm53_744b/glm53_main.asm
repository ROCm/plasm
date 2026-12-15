; ============================================================================
; arch/gfx1250/engines/glm53_744b/glm53_main.asm
; Zero-libc 8x gfx1250 DPX TP8/EP8 Inference Engine for GLM-5.3 744B
; (amd/GLM-5.3-Quark-MXFP4-AttnFP8: GlmMoeDsaForCausalLM)
;
; CLI Usage:
;   ./glm53_744b_kfd [model_dir] [max_gen=16] [prompt_id_0] [prompt_id_1] ...
;   Default model_dir: ./models/glm-5.3-744b
;   Default prompt:    154820 (BOS/PAD) or user-provided token IDs
; ============================================================================
bits 64
default rel

%include "kfd_consts.inc"
%include "glm53_consts.inc"

extern kfd_mgpu_init
extern kfd_mgpu_alloc_vram
extern kfd_mgpu_alloc_shared
extern kfd_mgpu_enqueue
extern kfd_mgpu_kick_all
extern kfd_mgpu_sync_all
extern kfd_mgpu_fini

extern glm_load_model
extern glm_get_layer
extern g_glm_embed_w
extern g_glm_final_norm
extern g_glm_lm_head
extern g_glm_vram_per_gpu

%define SYS_clock_gettime   228
%define CLOCK_MONOTONIC     1
%define GLM_MAX_PROMPT      256

; Embedded kernel IDs (14 total)
%define KID_EMBED           0
%define KID_RMSNORM         1
%define KID_GEMV_FP8        2
%define KID_GEMV_BF16       3
%define KID_GEMV_MXFP4      4
%define KID_MLA_ROPE_KV     5
%define KID_MLA_DECODE      6
%define KID_ROUTER          7
%define KID_MOE_GU_SWIGLU   8
%define KID_MOE_DN_ACCUM    9
%define KID_SWIGLU          10
%define KID_RES_ADD         11
%define KID_ALLREDUCE_8GPU  12
%define KID_LM_ARGMAX       13
%define KID_COUNT           14

global _start

section .rodata
msg_banner:     db '[GLM53] GLM-5.3 744B (Quark MXFP4 + AttnFP8) 8x gfx1250 DPX TP8/EP8',10,0
msg_init_ok:    db '[GLM53] 8x DPX KFD + 14 kernels initialized (+4096B exec guard)',10,0
msg_init_err:   db '[GLM53] ERR: kfd_mgpu_init(8) failed',10,0
msg_load_err:   db '[GLM53] ERR: glm_load_model failed',10,0
msg_load_ok:    db '[GLM53] All 141 shards loaded! Allocating KV cache + workspaces...',10,0
msg_ready:      db '[GLM53] Ready! Running prefill + greedy decode...',10,0
msg_vram_1:     db '[GLM53] GPU',0
msg_vram_2:     db ' weights_MiB=',0
msg_tok_pfx:    db 'TOK ',0
msg_sp:         db ' ',0
msg_nl:         db 10,0
msg_done_1:     db 'DONE gen=',0
msg_done_2:     db ' ms=',0
def_model_dir:  db './models/glm-5.3-744b',0

%macro EMBED_BIN 2
align 16
%1:
    incbin %2
%1_end:
%endmacro

EMBED_BIN bin_embed,        "build/k_glm_embed_lookup.bin"
EMBED_BIN bin_rmsnorm,      "build/k_glm_rmsnorm_bf16.bin"
EMBED_BIN bin_gemv_fp8,     "build/k_glm_gemv_fp8.bin"
EMBED_BIN bin_gemv_bf16,    "build/k_glm_gemv_bf16.bin"
EMBED_BIN bin_gemv_mxfp4,   "build/k_gemv_mxfp4.bin"
EMBED_BIN bin_mla_rope_kv,  "build/k_glm_mla_rope_kv.bin"
EMBED_BIN bin_mla_decode,   "build/k_glm_mla_decode.bin"
EMBED_BIN bin_router,       "build/k_ergo_router.bin"
EMBED_BIN bin_moe_gu,       "build/k_glm_moe_gu_swiglu_mxfp4.bin"
EMBED_BIN bin_moe_dn,       "build/k_glm_moe_dn_accum_mxfp4.bin"
EMBED_BIN bin_swiglu,       "build/k_glm_swiglu.bin"
EMBED_BIN bin_res_add,      "build/k_glm_res_add.bin"
EMBED_BIN bin_ar8,          "build/k_allreduce_8gpu.bin"
EMBED_BIN bin_argmax,       "build/k_glm_lmhead_argmax.bin"

align 8
kernel_table:
    dq bin_embed,        bin_embed_end        - bin_embed
    dq bin_rmsnorm,      bin_rmsnorm_end      - bin_rmsnorm
    dq bin_gemv_fp8,     bin_gemv_fp8_end     - bin_gemv_fp8
    dq bin_gemv_bf16,    bin_gemv_bf16_end    - bin_gemv_bf16
    dq bin_gemv_mxfp4,   bin_gemv_mxfp4_end   - bin_gemv_mxfp4
    dq bin_mla_rope_kv,  bin_mla_rope_kv_end  - bin_mla_rope_kv
    dq bin_mla_decode,   bin_mla_decode_end   - bin_mla_decode
    dq bin_router,       bin_router_end       - bin_router
    dq bin_moe_gu,       bin_moe_gu_end       - bin_moe_gu
    dq bin_moe_dn,       bin_moe_dn_end       - bin_moe_dn
    dq bin_swiglu,       bin_swiglu_end       - bin_swiglu
    dq bin_res_add,      bin_res_add_end      - bin_res_add
    dq bin_ar8,          bin_ar8_end          - bin_ar8
    dq bin_argmax,       bin_argmax_end       - bin_argmax

section .bss
alignb 8
g_kdesc:        resq KID_COUNT
g_gpu:          resb (GLM_TP_SIZE * GlmGpuState_size)
g_ka_base:      resq GLM_TP_SIZE
g_ka_off:       resq GLM_TP_SIZE

g_model_dir:    resq 1
g_max_gen:      resd 1
g_n_prompt:     resd 1
g_prompt_ids:   resd GLM_MAX_PROMPT

alignb 8
g_ts0:          resq 2
g_ts1:          resq 2
g_num_buf:      resb 32

section .text

puts:
    push    rsi
    push    rdx
    mov     rsi, rdi
    xor     rdx, rdx
.lp:
    cmp     byte [rsi + rdx], 0
    je      .wr
    inc     rdx
    jmp     .lp
.wr:
    mov     eax, SYS_write
    mov     edi, 1
    syscall
    pop     rdx
    pop     rsi
    ret

put_u64:
    push    rbx
    push    rcx
    push    rdx
    lea     rbx, [g_num_buf + 31]
    mov     byte [rbx], 0
    mov     rax, rdi
    test    rax, rax
    jnz     .lp
    dec     rbx
    mov     byte [rbx], '0'
    jmp     .pr
.lp:
    xor     edx, edx
    mov     rcx, 10
    div     rcx
    add     dl, '0'
    dec     rbx
    mov     [rbx], dl
    test    rax, rax
    jnz     .lp
.pr:
    mov     rdi, rbx
    call    puts
    pop     rdx
    pop     rcx
    pop     rbx
    ret

atoi_u32:
    xor     eax, eax
.lp:
    movzx   edx, byte [rdi]
    cmp     dl, '0'
    jb      .ret
    cmp     dl, '9'
    ja      .ret
    imul    eax, eax, 10
    sub     edx, '0'
    add     eax, edx
    inc     rdi
    jmp     .lp
.ret:
    ret

gpu_state:
    mov     eax, edi
    imul    eax, GlmGpuState_size
    lea     rcx, [g_gpu]
    add     rax, rcx
    ret

alloc_ka:
    ; edi = gpu (0..7) -> rax = kernarg VA (128B slot in 512 KiB ring)
    mov     r8d, edi
    lea     rcx, [g_ka_base]
    mov     rcx, [rcx + r8*8]
    lea     rdx, [g_ka_off]
    mov     r9, [rdx + r8*8]
    lea     rax, [rcx + r9]
    add     r9, 128
    and     r9, 0x7FFFF
    mov     [rdx + r8*8], r9
    ret

load_all_kernels:
    push    rbx
    push    r12
    push    r13
    xor     ebx, ebx
.lp:
    lea     r12, [kernel_table]
    mov     rax, rbx
    shl     rax, 4
    mov     r13, [r12 + rax]
    mov     rdi, [r12 + rax + 8]
    push    rdi
    add     rdi, 4096                       ; +4096B executable guard padding
    call    kfd_mgpu_alloc_shared
    pop     rcx
    lea     rdx, [g_kdesc]
    mov     [rdx + rbx*8], rax
    mov     rdi, rax
    mov     rsi, r13
    rep     movsb
    inc     ebx
    cmp     ebx, KID_COUNT
    jl      .lp
    pop     r13
    pop     r12
    pop     rbx
    ret

alloc_workspaces:
    push    rbx
    push    r12
    push    r13
    xor     ebx, ebx
.gpu_lp:
    mov     edi, ebx
    call    gpu_state
    mov     r12, rax

    lea     rcx, [g_glm_embed_w]
    mov     rax, [rcx + rbx*8]
    mov     [r12 + GlmGpuState.embed_w], rax
    lea     rcx, [g_glm_final_norm]
    mov     rax, [rcx + rbx*8]
    mov     [r12 + GlmGpuState.final_norm], rax
    lea     rcx, [g_glm_lm_head]
    mov     rax, [rcx + rbx*8]
    mov     [r12 + GlmGpuState.lm_head], rax

%macro ALLOC_HBM 2
    mov     edi, ebx
    mov     rsi, %2
    mov     edx, KFD_ALLOC_VRAM_PUBLIC
    call    kfd_mgpu_alloc_vram
    mov     [r12 + GlmGpuState.%1], rax
%endmacro

    ALLOC_HBM res_f32,           (GLM_HIDDEN * 4)
    ALLOC_HBM norm_f32,          (GLM_HIDDEN * 4)
    ALLOC_HBM q_a_f32,           (GLM_Q_LORA_RANK * 4)
    ALLOC_HBM q_a_norm_f32,      (GLM_Q_LORA_RANK * 4)
    ALLOC_HBM q_b_f32,           (GLM_Q_B_PER_GPU * 4)
    ALLOC_HBM kv_a_f32,          (GLM_KV_A_DIM * 4)
    ALLOC_HBM c_kv_f32,          (GLM_KV_LORA_RANK * 4)
    ALLOC_HBM kv_b_f32,          (GLM_KV_B_PER_GPU * 4)
    ALLOC_HBM attn_out_f32,      (GLM_Q_B_PER_GPU * 4)
    ALLOC_HBM mlp_gate_f32,      (GLM_DENSE_INTER_PER_GPU * 4)
    ALLOC_HBM mlp_up_f32,        (GLM_DENSE_INTER_PER_GPU * 4)
    ALLOC_HBM router_logits_f32, (GLM_N_EXPERT * 4)
    ALLOC_HBM local_ids_i32,     64
    ALLOC_HBM local_w_f32,       64
    ALLOC_HBM exp_h_f32,         (GLM_N_EXPERT_USED * GLM_MOE_INTER * 4)
    ALLOC_HBM logits_f32,        (GLM_VOCAB_PER_GPU * 4)
    ALLOC_HBM ar_out,            (GLM_HIDDEN * 4)

    ; Shared coherent GTT buffers (AllReduce partials, argmax, kernarg ring)
    mov     rdi, (GLM_HIDDEN * 4)
    call    kfd_mgpu_alloc_shared
    mov     [r12 + GlmGpuState.ar_partial], rax

    mov     rdi, 4096
    call    kfd_mgpu_alloc_shared
    mov     [r12 + GlmGpuState.argmax_val], rax
    add     rax, 64
    mov     [r12 + GlmGpuState.argmax_idx], rax

    mov     rdi, 524288                     ; 512 KiB kernarg ring
    call    kfd_mgpu_alloc_shared
    lea     rcx, [g_ka_base]
    mov     [rcx + rbx*8], rax
    lea     rcx, [g_ka_off]
    mov     qword [rcx + rbx*8], 0

    ; Per-layer KV cache: F32 [GLM_MAX_SEQ, 8, 256] = 16 MiB/layer K + 16 MiB/layer V
    xor     r13d, r13d
.kv_lp:
    mov     edi, ebx
    mov     rsi, (GLM_MAX_SEQ * GLM_HEADS_PER_GPU * GLM_QK_HEAD_DIM * 4)
    mov     edx, KFD_ALLOC_VRAM_PUBLIC
    call    kfd_mgpu_alloc_vram
    push    rax
    mov     edi, ebx
    mov     rsi, (GLM_MAX_SEQ * GLM_HEADS_PER_GPU * GLM_V_HEAD_DIM * 4)
    mov     edx, KFD_ALLOC_VRAM_PUBLIC
    call    kfd_mgpu_alloc_vram
    push    rax
    mov     edi, ebx
    mov     esi, r13d
    call    glm_get_layer
    pop     rcx
    mov     [rax + GlmLayer.kv_cache_v], rcx
    pop     rcx
    mov     [rax + GlmLayer.kv_cache_k], rcx
    inc     r13d
    cmp     r13d, GLM_N_LAYER
    jl      .kv_lp

    inc     ebx
    cmp     ebx, GLM_TP_SIZE
    jl      .gpu_lp

    pop     r13
    pop     r12
    pop     rbx
    ret

; Helper macro to enqueue kernel on GPU ebx:
; ENQ kid, ka_reg, gx, bx, lds
%macro ENQ 5
    mov     edi, ebx
    lea     rax, [g_kdesc]
    mov     rsi, [rax + (%1)*8]
    mov     rdx, %2
    mov     ecx, %3
    mov     r8d, %4
    mov     r9d, %5
    call    kfd_mgpu_enqueue
%endmacro

; 8-GPU AllReduce of g_gpu[0..7].ar_partial -> each GPU's ar_out, then res_f32 += ar_out
; Synchronizes all 8 GPUs before and after AllReduce via kfd_mgpu_kick_all + sync_all.
do_allreduce_and_add:
    push    rbx
    push    r12
    push    r13
    call    kfd_mgpu_kick_all
    call    kfd_mgpu_sync_all

    xor     ebx, ebx
.ar_lp:
    mov     edi, ebx
    call    gpu_state
    mov     r12, rax
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax

    mov     rax, [r12 + GlmGpuState.ar_out]
    mov     [r13 + 0x00], rax
    ; Fill p0..p7 from g_gpu[0..7].ar_partial
    xor     ecx, ecx
.p_lp:
    push    rcx
    mov     edi, ecx
    call    gpu_state
    mov     rax, [rax + GlmGpuState.ar_partial]
    pop     rcx
    mov     [r13 + 0x08 + rcx*8], rax
    inc     ecx
    cmp     ecx, 8
    jl      .p_lp
    mov     dword [r13 + 0x48], GLM_HIDDEN
    mov     dword [r13 + 0x4C], 0
    ENQ     KID_ALLREDUCE_8GPU, r13, ((GLM_HIDDEN / 256) * 64), 64, 0

    ; res_f32 += ar_out
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.res_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r12 + GlmGpuState.ar_out]
    mov     [r13 + 0x08], rax
    mov     dword [r13 + 0x10], GLM_HIDDEN
    mov     dword [r13 + 0x14], 0
    ENQ     KID_RES_ADD, r13, ((GLM_HIDDEN / 256) * 64), 64, 0

    inc     ebx
    cmp     ebx, GLM_TP_SIZE
    jl      .ar_lp

    call    kfd_mgpu_kick_all
    call    kfd_mgpu_sync_all
    pop     r13
    pop     r12
    pop     rbx
    ret

; glm_forward_token(edi=token_id, esi=pos) -> eax=next_token_id
glm_forward_token:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 24
    mov     [rsp + 0], edi                  ; token_id
    mov     [rsp + 4], esi                  ; pos

    ; 1. Embedding lookup on all 8 GPUs
    xor     ebx, ebx
.emb_lp:
    mov     edi, ebx
    call    gpu_state
    mov     r12, rax
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.res_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r12 + GlmGpuState.embed_w]
    mov     [r13 + 0x08], rax
    mov     eax, [rsp + 0]
    mov     [r13 + 0x10], eax
    mov     dword [r13 + 0x14], GLM_HIDDEN
    ENQ     KID_EMBED, r13, ((GLM_HIDDEN / 256) * 64), 64, 0
    inc     ebx
    cmp     ebx, GLM_TP_SIZE
    jl      .emb_lp

    ; 2. 78 Transformer Layers
    xor     ebp, ebp                        ; layer = 0..77
.layer_lp:
    ; --- Phase A: MLA Attention on all 8 GPUs ---
    xor     ebx, ebx
.attn_lp:
    mov     edi, ebx
    call    gpu_state
    mov     r12, rax
    mov     edi, ebx
    mov     esi, ebp
    call    glm_get_layer
    mov     r14, rax                        ; GlmLayer*

    ; input_layernorm: res_f32 -> norm_f32 (dim=6144)
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.norm_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r12 + GlmGpuState.res_f32]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.input_norm]
    mov     [r13 + 0x10], rax
    mov     dword [r13 + 0x18], GLM_HIDDEN
    mov     dword [r13 + 0x1C], GLM_RMS_EPS_F32
    ENQ     KID_RMSNORM, r13, 128, 128, 16

    ; q_a_proj (FP8 [2048, 6144]): norm_f32 -> q_a_f32
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.q_a_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r14 + GlmLayer.q_a_w]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.q_a_s]
    mov     [r13 + 0x10], rax
    mov     rax, [r12 + GlmGpuState.norm_f32]
    mov     [r13 + 0x18], rax
    mov     dword [r13 + 0x20], GLM_Q_LORA_RANK
    mov     dword [r13 + 0x24], GLM_HIDDEN
    ENQ     KID_GEMV_FP8, r13, (GLM_Q_LORA_RANK * 32), 32, 512

    ; q_a_layernorm (dim=2048): q_a_f32 -> q_a_norm_f32
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.q_a_norm_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r12 + GlmGpuState.q_a_f32]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.q_a_norm]
    mov     [r13 + 0x10], rax
    mov     dword [r13 + 0x18], GLM_Q_LORA_RANK
    mov     dword [r13 + 0x1C], GLM_RMS_EPS_F32
    ENQ     KID_RMSNORM, r13, 128, 128, 16

    ; q_b_proj (FP8 [2048, 2048] TP8): q_a_norm_f32 -> q_b_f32
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.q_b_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r14 + GlmLayer.q_b_w]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.q_b_s]
    mov     [r13 + 0x10], rax
    mov     rax, [r12 + GlmGpuState.q_a_norm_f32]
    mov     [r13 + 0x18], rax
    mov     dword [r13 + 0x20], GLM_Q_B_PER_GPU
    mov     dword [r13 + 0x24], GLM_Q_LORA_RANK
    ENQ     KID_GEMV_FP8, r13, (GLM_Q_B_PER_GPU * 32), 32, 512

    ; kv_a_proj_with_mqa (FP8 [576, 6144]): norm_f32 -> kv_a_f32
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.kv_a_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r14 + GlmLayer.kv_a_w]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.kv_a_s]
    mov     [r13 + 0x10], rax
    mov     rax, [r12 + GlmGpuState.norm_f32]
    mov     [r13 + 0x18], rax
    mov     dword [r13 + 0x20], GLM_KV_A_DIM
    mov     dword [r13 + 0x24], GLM_HIDDEN
    ENQ     KID_GEMV_FP8, r13, (GLM_KV_A_DIM * 32), 32, 512

    ; kv_a_layernorm (dim=512): kv_a_f32[0..511] -> c_kv_f32
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.c_kv_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r12 + GlmGpuState.kv_a_f32]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.kv_a_norm]
    mov     [r13 + 0x10], rax
    mov     dword [r13 + 0x18], GLM_KV_LORA_RANK
    mov     dword [r13 + 0x1C], GLM_RMS_EPS_F32
    ENQ     KID_RMSNORM, r13, 128, 128, 16

    ; kv_b_proj (FP8 [3584, 512] TP8): c_kv_f32 -> kv_b_f32
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.kv_b_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r14 + GlmLayer.kv_b_w]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.kv_b_s]
    mov     [r13 + 0x10], rax
    mov     rax, [r12 + GlmGpuState.c_kv_f32]
    mov     [r13 + 0x18], rax
    mov     dword [r13 + 0x20], GLM_KV_B_PER_GPU
    mov     dword [r13 + 0x24], GLM_KV_LORA_RANK
    ENQ     KID_GEMV_FP8, r13, (GLM_KV_B_PER_GPU * 32), 32, 512

    ; MLA interleaved RoPE + KV cache write
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.q_b_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r12 + GlmGpuState.kv_a_f32]
    mov     [r13 + 0x08], rax
    mov     rax, [r12 + GlmGpuState.kv_b_f32]
    mov     [r13 + 0x10], rax
    mov     rax, [r14 + GlmLayer.kv_cache_k]
    mov     [r13 + 0x18], rax
    mov     rax, [r14 + GlmLayer.kv_cache_v]
    mov     [r13 + 0x20], rax
    mov     eax, [rsp + 4]                  ; pos
    mov     [r13 + 0x28], eax
    mov     dword [r13 + 0x2C], GLM_HEADS_PER_GPU
    ENQ     KID_MLA_ROPE_KV, r13, (GLM_HEADS_PER_GPU * 64), 64, 0

    ; MLA causal decode attention
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.attn_out_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r12 + GlmGpuState.q_b_f32]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.kv_cache_k]
    mov     [r13 + 0x10], rax
    mov     rax, [r14 + GlmLayer.kv_cache_v]
    mov     [r13 + 0x18], rax
    mov     eax, [rsp + 4]
    mov     [r13 + 0x20], eax
    mov     dword [r13 + 0x24], GLM_HEADS_PER_GPU
    ENQ     KID_MLA_DECODE, r13, (GLM_HEADS_PER_GPU * 256), 256, 32

    ; o_proj (FP8 [6144, 2048] TP8 col-sharded): attn_out_f32 -> ar_partial
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.ar_partial]
    mov     [r13 + 0x00], rax
    mov     rax, [r14 + GlmLayer.o_w]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.o_s]
    mov     [r13 + 0x10], rax
    mov     rax, [r12 + GlmGpuState.attn_out_f32]
    mov     [r13 + 0x18], rax
    mov     dword [r13 + 0x20], GLM_HIDDEN
    mov     dword [r13 + 0x24], GLM_Q_B_PER_GPU
    ENQ     KID_GEMV_FP8, r13, (GLM_HIDDEN * 32), 32, 512

    inc     ebx
    cmp     ebx, GLM_TP_SIZE
    jl      .attn_lp

    ; 8-GPU AllReduce o_proj + residual add
    call    do_allreduce_and_add

    ; --- Phase B: FFN (Dense MXFP4 for L0..2, MoE + Shared MXFP4 for L3..77) ---
    xor     ebx, ebx
.ffn_lp:
    mov     edi, ebx
    call    gpu_state
    mov     r12, rax
    mov     edi, ebx
    mov     esi, ebp
    call    glm_get_layer
    mov     r14, rax

    ; post_attention_layernorm: res_f32 -> norm_f32
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.norm_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r12 + GlmGpuState.res_f32]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.post_attn_norm]
    mov     [r13 + 0x10], rax
    mov     dword [r13 + 0x18], GLM_HIDDEN
    mov     dword [r13 + 0x1C], GLM_RMS_EPS_F32
    ENQ     KID_RMSNORM, r13, 128, 128, 16

    ; Dense (L0..2) vs MoE (L3..77)
    cmp     dword [r14 + GlmLayer.is_dense], 0
    je      .do_moe_ffn

    ; --- Dense SwiGLU MXFP4 (TP8: inter_local = 1536) ---
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.mlp_gate_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r14 + GlmLayer.mlp_gate_w]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.mlp_gate_s]
    mov     [r13 + 0x10], rax
    mov     rax, [r12 + GlmGpuState.norm_f32]
    mov     [r13 + 0x18], rax
    mov     dword [r13 + 0x20], GLM_DENSE_INTER_PER_GPU
    mov     dword [r13 + 0x24], GLM_HIDDEN
    ENQ     KID_GEMV_MXFP4, r13, (GLM_DENSE_INTER_PER_GPU * 32), 32, 32

    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.mlp_up_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r14 + GlmLayer.mlp_up_w]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.mlp_up_s]
    mov     [r13 + 0x10], rax
    mov     rax, [r12 + GlmGpuState.norm_f32]
    mov     [r13 + 0x18], rax
    mov     dword [r13 + 0x20], GLM_DENSE_INTER_PER_GPU
    mov     dword [r13 + 0x24], GLM_HIDDEN
    ENQ     KID_GEMV_MXFP4, r13, (GLM_DENSE_INTER_PER_GPU * 32), 32, 32

    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.mlp_gate_f32]
    mov     [r13 + 0x00], rax
    mov     [r13 + 0x08], rax
    mov     rax, [r12 + GlmGpuState.mlp_up_f32]
    mov     [r13 + 0x10], rax
    mov     dword [r13 + 0x18], GLM_DENSE_INTER_PER_GPU
    mov     dword [r13 + 0x1C], 0
    ENQ     KID_SWIGLU, r13, GLM_DENSE_INTER_PER_GPU, 64, 0

    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.ar_partial]
    mov     [r13 + 0x00], rax
    mov     rax, [r14 + GlmLayer.mlp_dn_w]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.mlp_dn_s]
    mov     [r13 + 0x10], rax
    mov     rax, [r12 + GlmGpuState.mlp_gate_f32]
    mov     [r13 + 0x18], rax
    mov     dword [r13 + 0x20], GLM_HIDDEN
    mov     dword [r13 + 0x24], GLM_DENSE_INTER_PER_GPU
    ENQ     KID_GEMV_MXFP4, r13, (GLM_HIDDEN * 32), 32, 32
    jmp     .ffn_next

.do_moe_ffn:
    ; 1. Shared expert (TP8: inter_local = 256) -> ar_partial
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.mlp_gate_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r14 + GlmLayer.mlp_gate_w]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.mlp_gate_s]
    mov     [r13 + 0x10], rax
    mov     rax, [r12 + GlmGpuState.norm_f32]
    mov     [r13 + 0x18], rax
    mov     dword [r13 + 0x20], GLM_SHARED_INTER_PER_GPU
    mov     dword [r13 + 0x24], GLM_HIDDEN
    ENQ     KID_GEMV_MXFP4, r13, (GLM_SHARED_INTER_PER_GPU * 32), 32, 32

    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.mlp_up_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r14 + GlmLayer.mlp_up_w]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.mlp_up_s]
    mov     [r13 + 0x10], rax
    mov     rax, [r12 + GlmGpuState.norm_f32]
    mov     [r13 + 0x18], rax
    mov     dword [r13 + 0x20], GLM_SHARED_INTER_PER_GPU
    mov     dword [r13 + 0x24], GLM_HIDDEN
    ENQ     KID_GEMV_MXFP4, r13, (GLM_SHARED_INTER_PER_GPU * 32), 32, 32

    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.mlp_gate_f32]
    mov     [r13 + 0x00], rax
    mov     [r13 + 0x08], rax
    mov     rax, [r12 + GlmGpuState.mlp_up_f32]
    mov     [r13 + 0x10], rax
    mov     dword [r13 + 0x18], GLM_SHARED_INTER_PER_GPU
    mov     dword [r13 + 0x1C], 0
    ENQ     KID_SWIGLU, r13, GLM_SHARED_INTER_PER_GPU, 64, 0

    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.ar_partial]
    mov     [r13 + 0x00], rax
    mov     rax, [r14 + GlmLayer.mlp_dn_w]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.mlp_dn_s]
    mov     [r13 + 0x10], rax
    mov     rax, [r12 + GlmGpuState.mlp_gate_f32]
    mov     [r13 + 0x18], rax
    mov     dword [r13 + 0x20], GLM_HIDDEN
    mov     dword [r13 + 0x24], GLM_SHARED_INTER_PER_GPU
    ENQ     KID_GEMV_MXFP4, r13, (GLM_HIDDEN * 32), 32, 32

    ; 2. Router GEMV (BF16 [256, 6144]): norm_f32 -> router_logits_f32
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.router_logits_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r14 + GlmLayer.gate_w]
    mov     [r13 + 0x08], rax
    mov     rax, [r12 + GlmGpuState.norm_f32]
    mov     [r13 + 0x10], rax
    mov     dword [r13 + 0x18], GLM_N_EXPERT
    mov     dword [r13 + 0x1C], GLM_HIDDEN
    ENQ     KID_GEMV_BF16, r13, (GLM_N_EXPERT * 16), 32, 0

    ; 3. Router Top-8 Sigmoid + Bias + EP8 local mask (routed_scale = 2.5f)
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.local_ids_i32]
    mov     [r13 + 0x00], rax
    mov     rax, [r12 + GlmGpuState.local_w_f32]
    mov     [r13 + 0x08], rax
    mov     rax, [r12 + GlmGpuState.router_logits_f32]
    mov     [r13 + 0x10], rax
    mov     [r13 + 0x18], ebx               ; ep_rank (0..7)
    mov     dword [r13 + 0x1C], GLM_EXPERTS_PER_GPU
    mov     dword [r13 + 0x20], GLM_ROUTED_SCALE_F32
    mov     dword [r13 + 0x24], 1           ; B = 1
    mov     rax, [r14 + GlmLayer.gate_bias]
    mov     [r13 + 0x28], rax
    ENQ     KID_ROUTER, r13, 32, 32, 0

    ; 4. Routed experts Gate + Up + SwiGLU (MXFP4)
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.exp_h_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r14 + GlmLayer.exp_gate_w]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.exp_gate_s]
    mov     [r13 + 0x10], rax
    mov     rax, [r14 + GlmLayer.exp_up_w]
    mov     [r13 + 0x18], rax
    mov     rax, [r14 + GlmLayer.exp_up_s]
    mov     [r13 + 0x20], rax
    mov     rax, [r12 + GlmGpuState.norm_f32]
    mov     [r13 + 0x28], rax
    mov     rax, [r12 + GlmGpuState.local_ids_i32]
    mov     [r13 + 0x30], rax
    ENQ     KID_MOE_GU_SWIGLU, r13, (GLM_N_EXPERT_USED * GLM_MOE_INTER * 32), 32, 32

    ; 5. Routed experts Down + weighted accumulate into ar_partial
    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.ar_partial]
    mov     [r13 + 0x00], rax
    mov     rax, [r14 + GlmLayer.exp_dn_w]
    mov     [r13 + 0x08], rax
    mov     rax, [r14 + GlmLayer.exp_dn_s]
    mov     [r13 + 0x10], rax
    mov     rax, [r12 + GlmGpuState.exp_h_f32]
    mov     [r13 + 0x18], rax
    mov     rax, [r12 + GlmGpuState.local_ids_i32]
    mov     [r13 + 0x20], rax
    mov     rax, [r12 + GlmGpuState.local_w_f32]
    mov     [r13 + 0x28], rax
    ENQ     KID_MOE_DN_ACCUM, r13, (GLM_HIDDEN * 32), 32, 32

.ffn_next:
    inc     ebx
    cmp     ebx, GLM_TP_SIZE
    jl      .ffn_lp

    ; 8-GPU AllReduce FFN + residual add
    call    do_allreduce_and_add

    inc     ebp
    cmp     ebp, GLM_N_LAYER
    jl      .layer_lp

    ; 3. Final RMSNorm + TP8 LM Head + Local Argmax on all 8 GPUs
    xor     ebx, ebx
.lm_lp:
    mov     edi, ebx
    call    gpu_state
    mov     r12, rax

    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.norm_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r12 + GlmGpuState.res_f32]
    mov     [r13 + 0x08], rax
    mov     rax, [r12 + GlmGpuState.final_norm]
    mov     [r13 + 0x10], rax
    mov     dword [r13 + 0x18], GLM_HIDDEN
    mov     dword [r13 + 0x1C], GLM_RMS_EPS_F32
    ENQ     KID_RMSNORM, r13, 128, 128, 16

    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.logits_f32]
    mov     [r13 + 0x00], rax
    mov     rax, [r12 + GlmGpuState.lm_head]
    mov     [r13 + 0x08], rax
    mov     rax, [r12 + GlmGpuState.norm_f32]
    mov     [r13 + 0x10], rax
    mov     dword [r13 + 0x18], GLM_VOCAB_PER_GPU
    mov     dword [r13 + 0x1C], GLM_HIDDEN
    ENQ     KID_GEMV_BF16, r13, (GLM_VOCAB_PER_GPU * 16), 32, 0

    mov     edi, ebx
    call    alloc_ka
    mov     r13, rax
    mov     rax, [r12 + GlmGpuState.argmax_val]
    mov     [r13 + 0x00], rax
    mov     rax, [r12 + GlmGpuState.argmax_idx]
    mov     [r13 + 0x08], rax
    mov     rax, [r12 + GlmGpuState.logits_f32]
    mov     [r13 + 0x10], rax
    mov     dword [r13 + 0x18], GLM_VOCAB_PER_GPU
    mov     eax, ebx
    imul    eax, GLM_VOCAB_PER_GPU
    mov     [r13 + 0x1C], eax
    ENQ     KID_LM_ARGMAX, r13, 32, 32, 0

    inc     ebx
    cmp     ebx, GLM_TP_SIZE
    jl      .lm_lp

    call    kfd_mgpu_kick_all
    call    kfd_mgpu_sync_all

    ; Host-side reduction across 8 GPUs' (argmax_val, argmax_idx)
    mov     edi, 0
    call    gpu_state
    mov     rax, [rax + GlmGpuState.argmax_val]
    movss   xmm0, [rax]
    mov     edi, 0
    call    gpu_state
    mov     rax, [rax + GlmGpuState.argmax_idx]
    mov     r15d, [rax]

    mov     ebx, 1
.red_lp:
    mov     edi, ebx
    call    gpu_state
    mov     r12, rax
    mov     rax, [r12 + GlmGpuState.argmax_val]
    movss   xmm1, [rax]
    ucomiss xmm1, xmm0
    jbe     .red_next
    movaps  xmm0, xmm1
    mov     rax, [r12 + GlmGpuState.argmax_idx]
    mov     r15d, [rax]
.red_next:
    inc     ebx
    cmp     ebx, GLM_TP_SIZE
    jl      .red_lp

    mov     eax, r15d
    add     rsp, 24
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

_start:
    ; Parse argv: [0]=prog [1]=model_dir [2]=max_gen [3..]=prompt token IDs
    mov     r12, [rsp]                      ; argc
    lea     r13, [rsp + 8]                  ; argv
    and     rsp, -16

    lea     rax, [def_model_dir]
    mov     [g_model_dir], rax
    mov     dword [g_max_gen], 16
    mov     dword [g_n_prompt], 0

    cmp     r12, 2
    jl      .args_done
    mov     rax, [r13 + 8]
    mov     [g_model_dir], rax
    cmp     r12, 3
    jl      .args_done
    mov     rdi, [r13 + 16]
    call    atoi_u32
    mov     [g_max_gen], eax

    mov     rbx, 3
.p_arg_lp:
    cmp     rbx, r12
    jge     .args_done
    mov     eax, [g_n_prompt]
    cmp     eax, GLM_MAX_PROMPT
    jge     .args_done
    mov     rdi, [r13 + rbx*8]
    call    atoi_u32
    mov     ecx, [g_n_prompt]
    lea     rdx, [g_prompt_ids]
    mov     [rdx + rcx*4], eax
    inc     ecx
    mov     [g_n_prompt], ecx
    inc     rbx
    jmp     .p_arg_lp

.args_done:
    cmp     dword [g_n_prompt], 0
    jne     .has_prompt
    mov     dword [g_prompt_ids], GLM_PAD_ID
    mov     dword [g_n_prompt], 1
.has_prompt:

    lea     rdi, [msg_banner]
    call    puts

    mov     edi, GLM_TP_SIZE
    call    kfd_mgpu_init
    test    eax, eax
    js      .init_fail

    call    load_all_kernels
    lea     rdi, [msg_init_ok]
    call    puts

    mov     rdi, [g_model_dir]
    call    glm_load_model
    test    rax, rax
    js      .load_fail

    ; Print per-GPU VRAM usage
    xor     ebx, ebx
.vram_lp:
    lea     rdi, [msg_vram_1]
    call    puts
    mov     rdi, rbx
    call    put_u64
    lea     rdi, [msg_vram_2]
    call    puts
    lea     rcx, [g_glm_vram_per_gpu]
    mov     rdi, [rcx + rbx*8]
    shr     rdi, 20
    call    put_u64
    lea     rdi, [msg_nl]
    call    puts
    inc     ebx
    cmp     ebx, GLM_TP_SIZE
    jl      .vram_lp

    lea     rdi, [msg_load_ok]
    call    puts
    call    alloc_workspaces
    lea     rdi, [msg_ready]
    call    puts

    ; Prefill prompt tokens (0 .. n_prompt - 1)
    xor     ebx, ebx                        ; pos
    xor     r14d, r14d                      ; next_tok
.pf_lp:
    lea     rdx, [g_prompt_ids]
    mov     edi, [rdx + rbx*4]
    mov     esi, ebx
    call    glm_forward_token
    mov     r14d, eax
    inc     ebx
    cmp     ebx, [g_n_prompt]
    jl      .pf_lp

    ; Start decode timer
    mov     eax, SYS_clock_gettime
    mov     edi, CLOCK_MONOTONIC
    lea     rsi, [g_ts0]
    syscall

    ; Greedy decode loop (max_gen tokens)
    xor     r15d, r15d                      ; gen_idx = 0
.gen_lp:
    cmp     r15d, [g_max_gen]
    jge     .gen_done

    ; Print "TOK <gen_idx> <token_id>\n"
    lea     rdi, [msg_tok_pfx]
    call    puts
    mov     edi, r15d
    call    put_u64
    lea     rdi, [msg_sp]
    call    puts
    mov     edi, r14d
    call    put_u64
    lea     rdi, [msg_nl]
    call    puts

    inc     r15d
    cmp     r15d, [g_max_gen]
    jge     .gen_done

    mov     edi, r14d
    mov     esi, ebx
    call    glm_forward_token
    mov     r14d, eax
    inc     ebx
    jmp     .gen_lp

.gen_done:
    mov     eax, SYS_clock_gettime
    mov     edi, CLOCK_MONOTONIC
    lea     rsi, [g_ts1]
    syscall

    ; Elapsed ms
    mov     r8, 1000000
    mov     r9, [g_ts1]
    sub     r9, [g_ts0]
    imul    r9, r9, 1000
    mov     rax, [g_ts1 + 8]
    sub     rax, [g_ts0 + 8]
    cqo
    idiv    r8
    add     r9, rax

    lea     rdi, [msg_done_1]
    call    puts
    mov     edi, r15d
    call    put_u64
    lea     rdi, [msg_done_2]
    call    puts
    mov     rdi, r9
    call    put_u64
    lea     rdi, [msg_nl]
    call    puts

    call    kfd_mgpu_fini
    mov     eax, SYS_exit
    xor     edi, edi
    syscall

.init_fail:
    lea     rdi, [msg_init_err]
    call    puts
    mov     eax, SYS_exit
    mov     edi, 1
    syscall

.load_fail:
    lea     rdi, [msg_load_err]
    call    puts
    call    kfd_mgpu_fini
    mov     eax, SYS_exit
    mov     edi, 2
    syscall
